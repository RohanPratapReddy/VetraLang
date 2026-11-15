# LIMIT TREE CONTAINER — `LimitTree` (`$std::tree::limit`) : A FROZEN, ASYNC-ACCESSIBLE LIMIT-EVALUATION & ASYMPTOTIC TREE OVER `limits.md`

- **NOTE**: New **sub-namespace member** `$std::tree::limit` of the **`std-graph-tree`** package (`$default` scope), rounding out the `adv-math-calc` tree suite.
- **NOTE**: Its leaves are **exactly the 1984 entries** of [`limits.md`](./limits.md) (1212 table rows + 772 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given an expression and limit point (finite, one-sided, `+-inf`, multivariable, complex, distributional, or stochastic), what is the limit, what indeterminate form reduction (L'Hôpital, Taylor, Squeeze, DCT/MCT, Sokhotski-Plemelj) applies, or does it diverge / oscillate (DNE)?"*

```mermaid
flowchart LR
    CAT["limits.md<br/>(1984 entries)"] --> BLD["LimitTreeBuilder"] --> VLIM[".vlim (mmap, CRC32C)"] --> TREE["LimitTree"] --> EMIT["LimitEmitter / GruntzAsymptotic"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **12 Parts**, **48 Chapters**, **101 Groups**, **1984 Leaves** (772 rules + 1212 rows), **162 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **32686 B (~31.9 KiB)**; Cold (Tier 4) = 16N: 31744 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: LimitKind : u8 { LimitLaw = 0, IndeterminateLH = 1, Squeeze = 2, OneSidedJump = 3, InfiniteAsymptotic = 4, MultivariablePath = 5, MeasureDCT = 6, DistributionalDelta = 7, StochasticMode = 8 }
$struct: LimitLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: LimitBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: LimitLeafCold { u32 expr_str_off; u32 lim_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, GRUNTZ/L'HOPITAL EMISSION & `.vlim` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`LimitEpochGuard`); `.vlim` magic `"VLIM"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8221..E8228`)
```vetra
$struct: $state_limtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_limtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_limtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_limtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_limtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_limtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_limtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "limit_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_limtree_empty;
    $transition: ($from <- &$state_limtree_empty,          $to <- &$state_limtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_limtree_ingesting; }
    $transition: ($from <- &$state_limtree_ingesting,      $to <- &$state_limtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_limtree_canonicalizing; }
    $transition: ($from <- &$state_limtree_canonicalizing, $to <- &$state_limtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_limtree_phf_building; }
    $transition: ($from <- &$state_limtree_phf_building,   $to <- &$state_limtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_limtree_frozen_ready; }
    $transition: ($from <- &$state_limtree_empty,          $to <- &$state_limtree_mmap_readonly,  $guard <- (vlim_opened == true))            { $current_state <- &$state_limtree_mmap_readonly; }
    $transition: ($from <- &$state_limtree_mmap_readonly,  $to <- &$state_limtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_limtree_corrupted; }
}
$struct: LimitRuleNotFound        { u32 code <- 8221u; str error_id <- "E8221"; str head; str message; }
$struct: LimitDoesNotExist        { u32 code <- 8222u; str error_id <- "E8222"; u32 leaf; str reason; str message; }
$struct: LimitCatalogCorruptError { u32 code <- 8228u; str error_id <- "E8228"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, LimitKind },
    $struct: { LimitLeafHot, LimitBranchRecord, LimitLeafCold,
               $state_limtree_empty, $state_limtree_ingesting, $state_limtree_canonicalizing, $state_limtree_phf_building, $state_limtree_frozen_ready, $state_limtree_mmap_readonly, $state_limtree_corrupted,
               LimitRuleNotFound, LimitDoesNotExist, LimitCatalogCorruptError },
    $stmac:  { limit_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`sequences.md`](../sequences/sequences.md), [`series.md`](../series/series.md), [`limits.md`](./limits.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations (Epsilon-Delta, L'Hopital, Indeterminate Forms)** | 0 | 60 | 60 |
| P01.C01 | Core Limit Laws & Indeterminate Rules | 0 | 14 | 14 |
| P01.C02 | Limits Table | 14 | 60 | 46 |
| **P02** | **MULTIVARIABLE, COMPLEX, MEASURE, DISTRIBUTIONAL, AND STOCHASTIC LIMITS** | 60 | 80 | 20 |
| P02.C01 | Advanced Limit Theorems | 60 | 68 | 8 |
| P02.C02 | Advanced Limits Table | 68 | 80 | 12 |
| **P03** | **FOUNDATIONS: DEFINITIONS, LIMIT LAWS, AND FAILURE CASES** | 80 | 248 | 168 |
| P03.C01 | Epsilon-Delta, Epsilon-N, and Epsilon-M Variants | 80 | 111 | 31 |
| P03.C02 | Limit Laws and Their Failure Cases | 111 | 140 | 29 |
| P03.C03 | Failure Cases of Limit Laws and Standard Counterexamples | 140 | 168 | 28 |
| P03.C04 | Continuity, Uniform Continuity, Squeeze, Monotone Limits, and Mean-Value Links | 168 | 204 | 36 |
| P03.C05 | L'Hopital, Taylor, Asymptotic, and Hierarchy Rules | 204 | 248 | 44 |
| **P04** | **EXTENDED STANDARD LIMITS TABLES** | 248 | 839 | 591 |
| P04.C01 | Standard Limits (Algebraic, Rational, and Radical) | 248 | 307 | 59 |
| P04.C02 | Standard Limits (Roots, Powers, and Factorials of n) | 307 | 388 | 81 |
| P04.C03 | Standard Limits (Exponential and Logarithm, All Bases) | 388 | 496 | 108 |
| P04.C04 | Standard Limits (Trigonometric and Inverse Trigonometric) | 496 | 592 | 96 |
| P04.C05 | Standard Limits (Hyperbolic, Inverse Hyperbolic, and Growth Hierarchy) | 592 | 656 | 64 |
| P04.C06 | Standard Limits (Stirling, Harmonic, Gamma_E, Wallis, and Product Forms) | 656 | 724 | 68 |
| P04.C07 | Standard Limits (Gamma, Beta, Zeta, Error Function, Bessel, Airy, Lambert W, Elliptic) | 724 | 812 | 88 |
| P04.C08 | Dirichlet, Fresnel, Frullani, and Oscillatory-Integral Limits | 812 | 839 | 27 |
| **P05** | **INDETERMINATE FORMS AND WORKED REDUCTIONS** | 839 | 925 | 86 |
| P05.C01 | Indeterminate Forms and Determinate Forms | 839 | 854 | 15 |
| P05.C02 | Indeterminate Forms with Worked Reductions | 854 | 925 | 71 |
| **P06** | **MULTIVARIABLE AND COMPLEX LIMITS** | 925 | 1068 | 143 |
| P06.C01 | Multivariable Limit Theory | 925 | 941 | 16 |
| P06.C02 | Multivariable Limits Table | 941 | 982 | 41 |
| P06.C03 | Complex Limit Theory | 982 | 1009 | 27 |
| P06.C04 | Complex Limits Table | 1009 | 1068 | 59 |
| **P07** | **LIMITS OF INTEGRALS, SUMS, AND SERIES** | 1068 | 1183 | 115 |
| P07.C01 | Interchange, Asymptotic, and Summability Theorems | 1068 | 1119 | 51 |
| P07.C02 | Limits of Integrals and Sums Table | 1119 | 1183 | 64 |
| **P08** | **DISTRIBUTIONAL LIMITS AND NASCENT DELTA FAMILIES** | 1183 | 1237 | 54 |
| P08.C01 | Distributional Convergence Rules | 1183 | 1207 | 24 |
| P08.C02 | Nascent Delta Families Table | 1207 | 1237 | 30 |
| **P09** | **TOPOLOGICAL, ORDER-THEORETIC, AND CATEGORICAL LIMITS** | 1237 | 1341 | 104 |
| P09.C01 | Topological and Categorical Limit Rules | 1237 | 1300 | 63 |
| P09.C02 | Topological and Categorical Limits Table | 1300 | 1341 | 41 |
| **P10** | **PROBABILISTIC AND STATISTICAL LIMITS** | 1341 | 1464 | 123 |
| P10.C01 | Convergence Modes and Limit Theorems | 1341 | 1410 | 69 |
| P10.C02 | Probabilistic Limits Table | 1410 | 1464 | 54 |
| **P11** | **NUMERICAL ANALYSIS AND MACHINE-LEARNING LIMITS** | 1464 | 1652 | 188 |
| P11.C01 | Numerical and Machine-Learning Limit Rules | 1464 | 1536 | 72 |
| P11.C02 | Numerics and Machine-Learning Limits Table | 1536 | 1652 | 116 |
| **P12** | **FALLBACK AND APPROXIMATION METHODS: LIMITS** | 1652 | 1984 | 332 |
| P12.C01 | Fallback Diagnosis - Which Method Fills Which Rung of the Limit Ladder (numbers checked in pure Python) | 1652 | 1668 | 16 |
| P12.C02 | Asymptotic Scales, Hardy Fields, and the Gruntz Algorithm | 1668 | 1693 | 25 |
| P12.C03 | Power-Series, Laurent, Puiseux Expansion Limits With Order Tracking | 1693 | 1710 | 17 |
| P12.C04 | Extrapolation and Convergence Acceleration of Sequences (Linear Error Models) | 1710 | 1750 | 40 |
| P12.C05 | Summation of Divergent Series, Resummation, and Tauberian Conditions | 1750 | 1788 | 38 |
| P12.C06 | High-Precision Numerical Limits and Approach-Type Detection | 1788 | 1811 | 23 |
| P12.C07 | Rigorous Limit Methods: Interval Arithmetic, Taylor Models, Certificates | 1811 | 1829 | 18 |
| P12.C08 | Multivariable Limits: Blow-Up, Weighted Polar, Newton Polygon, Lojasiewicz, Semialgebraic Methods | 1829 | 1854 | 25 |
| P12.C09 | Parametric Families, Uniformity, and Checkable Interchange Criteria | 1854 | 1876 | 22 |
| P12.C10 | Stochastic and Statistical Limits (Definition-Level Criteria and Checkable Conditions) | 1876 | 1900 | 24 |
| P12.C11 | Limits of Sequences From Recurrences: Convergence Order, Linearisation, Perron, Birkhoff-Adams, Continued Fractions | 1900 | 1921 | 21 |
| P12.C12 | Limits of Matrix Sequences and Products: Spectral Radius, Lyapunov Exponents, Splitting | 1921 | 1934 | 13 |
| P12.C13 | Limits Through Transforms: Mellin, Laplace, Post-Widder, Final Value, Abelian Transfer | 1934 | 1941 | 7 |
| P12.C14 | Failure Cases and Counterexamples of Each Fallback Method (measured unless marked standard) | 1941 | 1969 | 28 |
| P12.C15 | Method Cost and Selection Summary | 1969 | 1984 | 15 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `limits.md`, 2268 lines, SHA-256 `c85053f403d6bccb0ef4daeaa29d480bff32ab8af3495c524e1741d66c723624` |
| Table rows parsed | 1212 |
| Rule lines parsed | 772 |
| **Leaves emitted below** | **1984** |
| Source pipe-lines accounted for | 1329 = 1212 rows + 772 rule rows + 22 header rows + 22 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1984 of 1984 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations (Epsilon-Delta, L'Hopital, Indeterminate Forms)  (leaves 0..59)


#### P01.C01 Core Limit Laws & Indeterminate Rules  (leaves 0..13, 14 leaves)

> Scope: Exhaustive catalog of mathematical limits: epsilon-delta/epsilon-N/epsilon-M definitions for finite, infinite, one-sided and unbounded limits; every limit law with its failure cases; continuity and uniform continuity; squeeze, comparison and monotone limits; L'Hopital variants and counterexamples; Taylor/little-o method; asymptotic equivalence, Landau symbols, Hardy fields and Gruntz comparability; exhaustive tables of standard limits (algebraic, radical, exponential/logarithmic of every base, trigonometric, hyperbolic and inverse functions, growth hierarchy, powers and roots of n, factorial and Stirling forms, harmonic numbers and gamma_E, Wallis, e-type limits, infinite products, Gamma/Beta/zeta/erf/Bessel/Airy/Lambert W/elliptic/exponential-integral limits, Dirichlet/Fresnel/Frullani integrals); indeterminate forms with worked reductions; multivariable (path, polar, iterated, directional, Frechet) and complex limits (Riemann sphere, poles, essential singularities, Picard, Abel); limits of integrals and sums (DCT/MCT/Fatou, Riemann sums, Laplace's method, stationary phase, Watson, Riemann-Lebesgue, Abel/Tauberian theorems, summability); distributional and nascent-delta limits with Sokhotski-Plemelj; topological, order-theoretic and categorical limits (limsup/liminf, inverse/direct limits, pullbacks/pushouts, products/coproducts, ultralimits, Gromov-Hausdorff, Gamma-convergence); probabilistic limits (all convergence modes, LLN, CLT, Slutsky, continuous mapping, Portmanteau, Glivenko-Cantelli, delta method, extreme values); and numerics/machine-learning limits (machine epsilon, finite differences, iteration orders, softmax temperature, activation saturation, step sizes, gradient flow, large-width/NTK/mean-field limits, random-matrix laws, Lipschitz constants).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `fd77a10f` | `Rule` | `Epsilon-Delta Definition` | `lim_(x->a) f(x) = L <=> forall eps>0 exists delta>0: 0 < \|x - a\| < delta => \|f(x) - L\| < eps` |
| 1 | `1ba6beb0` | `Rule` | `Uniqueness of Limit: if lim_(x->a) f(x) = L_1 and L_2` | `L_1 = L_2` |
| 2 | `b6c8892a` | `Rule` | `Sum / Difference Law: lim (f(x) +- g(x))` | `lim f(x) +- lim g(x) (when both finite)` |
| 3 | `ae75c7f1` | `Rule` | `Product / Constant Multiple Law: lim (f(x) * g(x))` | `(lim f(x)) * (lim g(x))` |
| 4 | `239cea81` | `Rule` | `Quotient Law: lim (f(x) / g(x))` | `(lim f(x)) / (lim g(x)), provided lim g(x) != 0` |
| 5 | `aba20f32` | `Rule` | `Composition (Continuity) Law: lim_(x->a) g(x) = L and f continuous at L` | `lim_(x->a) f(g(x)) = f(L)` |
| 6 | `3238670e` | `Rule` | `One-Sided Criterion` | `lim_(x->a) f(x) = L <=> lim_(x->a-) f(x) = L and lim_(x->a+) f(x) = L` |
| 7 | `7e2217ea` | `Rule` | `Squeeze (Sandwich) Theorem: g(x) <= f(x) <= h(x) near a and lim g = lim h = L` | `lim f(x) = L` |
| 8 | `9df7bd97` | `Rule` | `L'Hopital's Rule (0/0 or inf/inf): lim f(x)/g(x)` | `lim f'(x)/g'(x) (when g'(x) != 0 near a and RHS exists)` |
| 9 | `cea94318` | `Rule` | `Exponential-Log Indeterminate Reduction (1**inf, 0**0, inf**0): lim f(x)**g(x)` | `e**(lim g(x) * ln(f(x)))` |
| 10 | `c5ce46d5` | `Rule` | `Zero-Times-Infinity Reduction (0 * inf): lim f(x)*g(x)` | `lim f(x) / (1 / g(x)) (0/0 or inf/inf)` |
| 11 | `acf54764` | `Rule` | `Infinity-Minus-Infinity Reduction (inf - inf)` | `combine into single fraction or rationalize conjugates before L'Hopital/Taylor` |
| 12 | `ce92bf19` | `Rule` | `Taylor / Little-o Expansion Method` | `expand numerator & denominator to first non-vanishing order around a` |
| 13 | `8c5648c2` | `Rule` | `Rational Dominance at Infinity: lim_(x->+-inf) (a_m*x**m + ...)/(b_n*x**n + ...)` | `0 (m < n), a_m/b_n (m = n), +-inf (m > n)` |


#### P01.C02 Limits Table  (leaves 14..59, 46 leaves)

| ord | key | kind | expression | limit |
|---:|:---|:---|:---|:---|
| | | | **Algebraic and Rational** | |
| 14 | `9cbac3a8` | `Row` | `lim_(x->a) C` | `C` |
| 15 | `67ba7039` | `Row` | `lim_(x->a) x` | `a` |
| 16 | `a70c7106` | `Row` | `lim_(x->a) (x**n - a**n) / (x - a)` | `n * a**(n - 1)` |
| 17 | `e162a212` | `Row` | `lim_(h->0) (sqrt(x + h) - sqrt(x)) / h` | `1 / (2 * sqrt(x)) (x > 0)` |
| 18 | `f19f6e65` | `Row` | `lim_(x->inf) (sqrt(x**2 + a*x + b) - x)` | `a / 2` |
| 19 | `0b4e2db6` | `Row` | `lim_(x->-inf) (sqrt(x**2 + a*x + b) + x)` | `-a / 2` |
| 20 | `9074b25d` | `Row` | `lim_(x->0) \|x\| / x` | `DNE (left -1, right +1)` |
| 21 | `76f524e9` | `Row` | `lim_(x->0+) 1 / x` | `+inf` |
| 22 | `693d0be7` | `Row` | `lim_(x->0-) 1 / x` | `-inf` |
| | | | **Exponentials and Logarithms** | |
| 23 | `096c659e` | `Row` | `lim_(x->inf) (1 + 1/x)**x` | `e` |
| 24 | `c23a6110` | `Row` | `lim_(x->0) (1 + x)**(1/x)` | `e` |
| 25 | `243fb69d` | `Row` | `lim_(x->inf) (1 + a/x)**(b*x)` | `e**(a * b)` |
| 26 | `03c110a3` | `Row` | `lim_(x->0) (e**x - 1) / x` | `1` |
| 27 | `fe4b4fc9` | `Row` | `lim_(x->0) (a**x - 1) / x (a > 0)` | `ln(a)` |
| 28 | `b19dbae6` | `Row` | `lim_(x->0) (e**x - 1 - x) / x**2` | `1 / 2` |
| 29 | `c852dc0c` | `Row` | `lim_(x->0) ln(1 + x) / x` | `1` |
| 30 | `9492027d` | `Row` | `lim_(x->0+) x**p * ln(x) (p > 0)` | `0` |
| 31 | `e3becf6d` | `Row` | `lim_(x->inf) (ln(x))**p / x**q (q > 0)` | `0` |
| 32 | `63535fbf` | `Row` | `lim_(x->inf) x**p / e**(q*x) (q > 0)` | `0` |
| 33 | `0a06980b` | `Row` | `lim_(x->0+) x**x` | `1` |
| 34 | `bb750153` | `Row` | `lim_(x->0+) 0**x` | `0` |
| 35 | `cef1328c` | `Row` | `lim_(x->inf) x**(1/x)` | `1` |
| | | | **Trigonometric and Inverse Trigonometric** | |
| 36 | `bd6246a8` | `Row` | `lim_(x->0) sin(x) / x` | `1` |
| 37 | `59b6db30` | `Row` | `lim_(x->0) sin(a*x) / (b*x)` | `a / b` |
| 38 | `ba70246e` | `Row` | `lim_(x->0) (1 - cos(x)) / x` | `0` |
| 39 | `ff8eb0a0` | `Row` | `lim_(x->0) (1 - cos(x)) / x**2` | `1 / 2` |
| 40 | `1a582147` | `Row` | `lim_(x->0) tan(x) / x` | `1` |
| 41 | `2435f253` | `Row` | `lim_(x->0) (tan(x) - sin(x)) / x**3` | `1 / 2` |
| 42 | `d561b98b` | `Row` | `lim_(x->0) sin(1 / x)` | `DNE (oscillates in [-1, 1])` |
| 43 | `9546d4e9` | `Row` | `lim_(x->0) x * sin(1 / x)` | `0 (Squeeze)` |
| 44 | `f535b893` | `Row` | `lim_(x->0) asin(x) / x` | `1` |
| 45 | `2f2c6dac` | `Row` | `lim_(x->0) atan(x) / x` | `1` |
| 46 | `fc97fe69` | `Row` | `lim_(x->+inf) atan(x)` | `pi / 2` |
| 47 | `144afb2f` | `Row` | `lim_(x->-inf) atan(x)` | `-pi / 2` |
| | | | **Hyperbolic, Activations, and Special Functions** | |
| 48 | `21dcdf88` | `Row` | `lim_(x->0) sinh(x) / x` | `1` |
| 49 | `4af6113a` | `Row` | `lim_(x->0) (cosh(x) - 1) / x**2` | `1 / 2` |
| 50 | `5e81cf14` | `Row` | `lim_(x->+inf) tanh(x)` | `1` |
| 51 | `cfdb54ba` | `Row` | `lim_(x->-inf) tanh(x)` | `-1` |
| 52 | `e673cccf` | `Row` | `lim_(x->+inf) sigmoid(x)` | `1` |
| 53 | `c44cd381` | `Row` | `lim_(x->-inf) sigmoid(x)` | `0` |
| 54 | `f3f18190` | `Row` | `lim_(x->+inf) softplus(x) / x` | `1` |
| 55 | `0f85c69a` | `Row` | `lim_(x->+inf) erf(x)` | `1` |
| 56 | `f9bd3af0` | `Row` | `lim_(x->-inf) erf(x)` | `-1` |
| 57 | `bd544c9d` | `Row` | `lim_(x->0+) x * Gamma(x)` | `1` |
| 58 | `9ea5ec36` | `Row` | `lim_(x->0+) Gamma(x) - 1/x` | `-gamma_E` |
| 59 | `4577bf02` | `Row` | `lim_(x->inf) Si(x)` | `pi / 2` |


### Part P02 — MULTIVARIABLE, COMPLEX, MEASURE, DISTRIBUTIONAL, AND STOCHASTIC LIMITS  (leaves 60..79)


#### P02.C01 Advanced Limit Theorems  (leaves 60..67, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 60 | `58ffdcb6` | `Rule` | `Multivariable Path-Independence` | `lim_(x->a) f(x) = L requires identical limit along all paths; differing path limits => DNE` |
| 61 | `fde00e60` | `Rule` | `Iterated vs Simultaneous Limit` | `lim_x lim_y f(x,y) and lim_y lim_x f(x,y) may exist and differ, or exist when lim_((x,y)->(0,0)) DNE` |
| 62 | `181fb7ba` | `Rule` | `Casorati-Weierstrass (Essential Singularity)` | `near essential singularity z_0, f(D\{z_0}) is dense in C (Picard: omits at most 1 value)` |
| 63 | `85a8d7d0` | `Rule` | `Monotone Convergence Theorem (MCT): 0 <= f_n increasing to f` | `lim integral f_n d mu = integral f d mu` |
| 64 | `46bd713a` | `Rule` | `Dominated Convergence Theorem (DCT): f_n` | `f a.e. and \|f_n\| <= g in L**1 -> lim integral f_n d mu = integral f d mu` |
| 65 | `e1d30c76` | `Rule` | `Fatou's Lemma: f_n >= 0` | `integral (liminf f_n) d mu <= liminf integral f_n d mu` |
| 66 | `2d784eef` | `Rule` | `Uniform Convergence Interchange: f_n` | `f uniformly on [a,b] -> lim integral(a..b) f_n = integral(a..b) lim f_n` |
| 67 | `3a447956` | `Rule` | `Sokhotski-Plemelj Formula: lim_(eps->0+) 1 / (x +- i*eps)` | `P.V.(1/x) -+ i*pi*delta(x)` |


#### P02.C02 Advanced Limits Table  (leaves 68..79, 12 leaves)

| ord | key | kind | expression | result / condition |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 68 | `553c49c2` | `Row` | `lim_((x,y)->(0,0)) x*y / (x**2 + y**2)` | `DNE (value m/(1+m**2) along y = m*x)` |
| 69 | `198be63a` | `Row` | `lim_((x,y)->(0,0)) x**2*y / (x**2 + y**2)` | `0 (\|.\| <= r*\|cos**2*sin\| <= r -> 0)` |
| 70 | `16a81bb6` | `Row` | `lim_(eps->0+) (1/pi) * eps / (x**2 + eps**2)` | `delta(x) (Poisson/Cauchy nascent delta)` |
| 71 | `f553efd7` | `Row` | `lim_(eps->0+) (1/sqrt(4*pi*eps)) * e**(-x**2/(4*eps))` | `delta(x) (heat-kernel nascent delta)` |
| 72 | `d9092d7b` | `Row` | `lim_(W->inf) sin(W*x) / (pi*x)` | `delta(x) (Dirichlet nascent delta)` |
| 73 | `79c71971` | `Row` | `Set-theoretic limsup A_n / liminf A_n` | `limsup = intersection_(N) union_(n>=N) A_n (i.o.); liminf = union_(N) intersection_(n>=N) A_n (a.a.)` |
| 74 | `fa4745c5` | `Row` | `Projective / Inverse limit lim_<- A_i` | `subobject of prod A_i compatible with transition morphisms` |
| 75 | `76b8bbba` | `Row` | `Inductive / Direct limit lim_-> A_i` | `quotient of disjoint union A_i by equivalence under morphisms` |
| 76 | `2b68c20f` | `Row` | `Almost sure convergence X_n -> X a.s.` | `P(lim X_n = X) = 1` |
| 77 | `d299abdb` | `Row` | `Convergence in probability X_n ->_P X` | `forall eps>0, lim P(\|X_n - X\| > eps) = 0` |
| 78 | `06514e1f` | `Row` | `Convergence in L**p: X_n ->_(L**p) X` | `lim E[\|X_n - X\|**p] = 0` |
| 79 | `67833d68` | `Row` | `Convergence in distribution X_n ->_d X` | `lim F_n(x) = F(x) at continuity points <=> phi_n(t) -> phi(t) (Levy)` |


### Part P03 — FOUNDATIONS: DEFINITIONS, LIMIT LAWS, AND FAILURE CASES  (leaves 80..247)


#### P03.C01 Epsilon-Delta, Epsilon-N, and Epsilon-M Variants  (leaves 80..110, 31 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 80 | `9c24c004` | `Rule` | `Epsilon-N Definition (Sequences)` | `lim_(n->inf) a_n = L <=> forall eps>0 exists N: n >= N => \|a_n - L\| < eps` |
| 81 | `8f4a7f17` | `Rule` | `Epsilon-M Definition (Limit at +inf)` | `lim_(x->+inf) f(x) = L <=> forall eps>0 exists M: x > M => \|f(x) - L\| < eps` |
| 82 | `3de42ecd` | `Rule` | `Epsilon-M Definition (Limit at -inf)` | `lim_(x->-inf) f(x) = L <=> forall eps>0 exists M: x < -M => \|f(x) - L\| < eps` |
| 83 | `ef71a759` | `Rule` | `Right-Hand Limit Definition` | `lim_(x->a+) f(x) = L <=> forall eps>0 exists delta>0: a < x < a + delta => \|f(x) - L\| < eps` |
| 84 | `fa335368` | `Rule` | `Left-Hand Limit Definition` | `lim_(x->a-) f(x) = L <=> forall eps>0 exists delta>0: a - delta < x < a => \|f(x) - L\| < eps` |
| 85 | `80b3eeb8` | `Rule` | `Infinite Limit at a Finite Point (+inf)` | `lim_(x->a) f(x) = +inf <=> forall K exists delta>0: 0 < \|x - a\| < delta => f(x) > K` |
| 86 | `f48de2b6` | `Rule` | `Infinite Limit at a Finite Point (-inf)` | `lim_(x->a) f(x) = -inf <=> forall K exists delta>0: 0 < \|x - a\| < delta => f(x) < K` |
| 87 | `1a4bddbc` | `Rule` | `Infinite Limit at Infinity (+inf, +inf)` | `lim_(x->+inf) f(x) = +inf <=> forall K exists M: x > M => f(x) > K` |
| 88 | `6fd0350f` | `Rule` | `Infinite Limit at Infinity (-inf at +inf)` | `lim_(x->+inf) f(x) = -inf <=> forall K exists M: x > M => f(x) < K` |
| 89 | `b0d0d065` | `Rule` | `Divergent Sequence to Infinity: a_n` | `+inf <=> forall K exists N: n >= N => a_n > K (a_n -> inf in modulus: \|a_n\| -> inf, no sign)` |
| 90 | `6641df53` | `Rule` | `One-Sided Infinite Limit Definition` | `lim_(x->a+) f(x) = +inf <=> forall K exists delta>0: a < x < a + delta => f(x) > K` |
| 91 | `d5c593a8` | `Rule` | `Vertical Asymptote Criterion` | `x = a is a vertical asymptote of f if some one-sided limit at a is +inf or -inf` |
| 92 | `dcd54caa` | `Rule` | `Horizontal Asymptote Criterion` | `y = L is a horizontal asymptote if lim_(x->+inf) f(x) = L or lim_(x->-inf) f(x) = L` |
| 93 | `d1ff4feb` | `Rule` | `Oblique Asymptote Criterion` | `y = m*x + c is an asymptote at +inf iff m = lim f(x)/x and c = lim (f(x) - m*x) both exist finite` |
| 94 | `f4264ee9` | `Rule` | `Topological (Neighbourhood) Definition` | `lim_(x->a) f(x) = L <=> for every neighbourhood V of L there is a deleted neighbourhood U of a with f(U cap dom f) in V (a must be a limit point of dom f)` |
| 95 | `b08cadb5` | `Rule` | `Extended-Real Neighbourhoods` | `neighbourhoods of +inf are (K, +inf], of -inf are [-inf, K); with them every monotone sequence has a limit in [-inf, +inf]` |
| 96 | `1a15c96d` | `Rule` | `Limit Point Requirement` | `lim_(x->a) f(x) is defined only if a is a limit point of dom f; the value f(a) (even its existence) never affects the limit` |
| 97 | `c43d62fd` | `Rule` | `Heine (Sequential) Criterion: lim_(x->a) f(x) = L <=> for every sequence x_n in dom f \ {a} with x_n` | `a, f(x_n) -> L` |
| 98 | `f25e81c1` | `Rule` | `Heine Criterion for Non-Existence: two sequences x_n, y_n` | `a (x_n, y_n != a) with f(x_n) -> L_1 != L_2 (or one diverging) => lim_(x->a) f(x) DNE` |
| 99 | `50ff416d` | `Rule` | `Cauchy Criterion for Functions` | `finite lim_(x->a) f(x) exists <=> forall eps>0 exists delta>0: 0 < \|x - a\| < delta and 0 < \|y - a\| < delta => \|f(x) - f(y)\| < eps` |
| 100 | `32818a50` | `Rule` | `Cauchy Criterion at Infinity` | `finite lim_(x->+inf) f(x) exists <=> forall eps>0 exists M: x, y > M => \|f(x) - f(y)\| < eps` |
| 101 | `a07d12a9` | `Rule` | `Uniqueness in Hausdorff Spaces` | `limits of nets/filters are unique in a Hausdorff target space; in non-Hausdorff spaces (e.g. indiscrete) a sequence can converge to every point` |
| 102 | `5f490c16` | `Rule` | `Local Boundedness` | `lim_(x->a) f(x) = L finite => f is bounded on some deleted neighbourhood of a` |
| 103 | `59c2e5eb` | `Rule` | `Local Sign Preservation` | `lim_(x->a) f(x) = L > 0 => f(x) > L/2 > 0 on some deleted neighbourhood of a` |
| 104 | `ff04985f` | `Rule` | `Order Preservation (non-strict)` | `f <= g near a and both limits exist => lim f <= lim g (strict f < g only gives lim f <= lim g, e.g. 0 < x**2 but lim_(x->0) x**2 = 0)` |
| 105 | `ef0b8e9b` | `Rule` | `Absolute Value Law` | `lim f = L => lim \|f\| = \|L\|; the converse holds only when L = 0 (lim \|f\| = 0 <=> lim f = 0)` |
| 106 | `4b8915c0` | `Rule` | `Shifted Zero-Limit Form` | `lim_(x->a) f(x) = L <=> lim_(x->a) (f(x) - L) = 0` |
| 107 | `b6745aa5` | `Rule` | `Translation Reduction` | `lim_(x->a) f(x) = lim_(h->0) f(a + h)` |
| 108 | `01e85a3f` | `Rule` | `Inversion Reduction` | `lim_(x->0+) f(x) = lim_(t->+inf) f(1/t); lim_(x->0-) f(x) = lim_(t->-inf) f(1/t)` |
| 109 | `07c84ccf` | `Rule` | `Limit Equals "Divergence to Infinity" Convention` | `lim f = +inf means divergence in R with a specific behaviour; the limit does not exist as a real number` |
| 110 | `ab5ba3ad` | `Rule` | `Subsequence Limit Principle: lim_(x->a) f(x) = L => lim f(x_n) = L along every sequence x_n` | `a, x_n != a (necessary direction of Heine)` |


#### P03.C02 Limit Laws and Their Failure Cases  (leaves 111..139, 29 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 111 | `c1a9dc80` | `Rule` | `Sum Law with Infinite Limits: f` | `L finite, g -> +-inf => f + g -> +-inf; f -> +inf, g -> +inf => f + g -> +inf; f -> +inf, g -> -inf is the indeterminate form inf - inf` |
| 112 | `c31f01b4` | `Rule` | `Product Law with Infinite Limits: f` | `L != 0, g -> +-inf => f*g -> sign(L)*(+-inf); f -> +-inf, g -> +-inf => +-inf by sign rule; f -> 0, g -> inf is indeterminate (0*inf)` |
| 113 | `abe33088` | `Rule` | `Quotient Law with Infinite Limits: f` | `L finite, g -> +-inf => f/g -> 0; f -> L != 0, g -> 0 with g of one sign near a => f/g -> +-inf; 0/0 and inf/inf indeterminate` |
| 114 | `cef6856f` | `Rule` | `Reciprocal Law: f` | `L != 0 => 1/f -> 1/L; f -> 0 and f > 0 near a => 1/f -> +inf; f -> 0 and f < 0 => 1/f -> -inf; \|f\| -> 0 => \|1/f\| -> +inf` |
| 115 | `d2334ace` | `Rule` | `Integer Power Law: f` | `L => f**n -> L**n for integer n >= 1 (and n <= -1 if L != 0)` |
| 116 | `c246b61f` | `Rule` | `Root Law: f` | `L and f >= 0 near a => f**(1/n) -> L**(1/n); for odd n the sign restriction is not needed` |
| 117 | `f1b305ef` | `Rule` | `Bounded-Times-Null Law: g bounded near a and f` | `0 => f*g -> 0 (even if lim g does not exist)` |
| 118 | `28854fd4` | `Rule` | `Power-Exponential Law: f` | `A > 0 and g -> B finite => f**g -> A**B; any other combination of (A, B) in {(0,0), (1,+-inf), (+inf,0)} is an indeterminate form` |
| 119 | `40ce0017` | `Rule` | `Squared Limit Law: f**2` | `L**2 does not imply f -> L (counter: a_n = (-1)**n has a_n**2 = 1 -> 1) but f**2 -> 0 <=> f -> 0` |
| 120 | `73ff977b` | `Rule` | `Sum Law Failure (neither limit exists): f = sin(1/x), g = -sin(1/x) near 0 => f + g = 0` | `0 although neither lim f nor lim g exists` |
| 121 | `18763cd6` | `Rule` | `Product Law Failure (neither limit exists): f = g = sign(sin(1/x)) has no limit at 0 but f*g = 1` | `1 wherever sin(1/x) != 0; f = sin(1/x), g = sin(1/x) gives f*g = sin**2(1/x) with no limit` |
| 122 | `83af5952` | `Rule` | `Quotient Law Failure (0/0): f = x**2, g = x => f/g` | `0; f = x, g = x**2 => f/g DNE (+-inf); f = x, g = x => 1: the value of lim f/g is not determined by lim f = lim g = 0` |
| 123 | `4b1359c5` | `Rule` | `Composition Failure Without Continuity` | `g(x) = 0, f(y) = 0 (y != 0), f(0) = 1 => lim_(x->0) f(g(x)) = 1 but lim_(y->0) f(y) = 0` |
| 124 | `3aad55d7` | `Rule` | `Composition Law (Substitution, general)` | `lim_(x->a) g(x) = b with g(x) != b near a, and lim_(y->b) f(y) = L => lim_(x->a) f(g(x)) = L (the condition g != b can be replaced by continuity of f at b)` |
| 125 | `6a4ff7d2` | `Rule` | `Change-of-Variable Rule` | `lim_(x->a) f(x) = lim_(t->b) f(phi(t)) when phi is a continuous bijection near b with phi(b) = a, phi(t) != a for t != b` |
| 126 | `627d971e` | `Rule` | `Max/Min Law` | `lim max(f, g) = max(lim f, lim g) and lim min(f, g) = min(lim f, lim g) (both finite, continuity of max/min)` |
| 127 | `27e231fb` | `Rule` | `Floor Function One-Sided Limits` | `lim_(x->n-) floor(x) = n - 1, lim_(x->n+) floor(x) = n (n integer); lim_(x->n) floor(x) DNE` |
| 128 | `b2499196` | `Rule` | `Limit of Monotone Function` | `f monotone on (a, b) => lim_(x->a+) f(x) and lim_(x->b-) f(x) exist in [-inf, +inf] (equal to inf or sup)` |
| 129 | `938d1cc3` | `Rule` | `Limit of Inverse Function` | `f continuous strictly monotone on an interval => f**(-1) continuous and lim_(y->f(a)) f**(-1)(y) = a` |
| 130 | `4b5d9177` | `Rule` | `Periodic Function Limit` | `f periodic (period T > 0) and lim_(x->+inf) f(x) = L exists => f is constant = L` |
| 131 | `c37b822d` | `Rule` | `Limit of Derivative at Infinity: f` | `L finite and f' -> M (exists) as x -> +inf => M = 0` |
| 132 | `f19a1006` | `Rule` | `Derivative-Limit Theorem (Slope): f continuous at a, differentiable near a, f'(x)` | `M as x -> a => f'(a) exists and equals M` |
| 133 | `9098d749` | `Rule` | `Mean-Slope Limit` | `lim_(x->+inf) f'(x) = M (finite or +-inf) => lim_(x->+inf) f(x)/x = M` |
| 134 | `9637d089` | `Rule` | `Difference Limit Implies Slope` | `lim_(x->+inf) (f(x + 1) - f(x)) = M => lim_(x->+inf) f(x)/x = M (f locally bounded)` |
| 135 | `af39b838` | `Rule` | `Cesaro Mean for Functions: f locally integrable and f(x)` | `L as x -> +inf => (1/x) * integral(0..x) f(t) dt -> L` |
| 136 | `e6b80ada` | `Rule` | `Barbalat's Lemma` | `f uniformly continuous on [0, inf) and integral(0..inf) f(t) dt converges => lim_(t->+inf) f(t) = 0` |
| 137 | `15ba1bfb` | `Rule` | `Limit of Integrable Monotone Function: f >= 0 decreasing and integral(1..inf) f converges => x*f(x)` | `0 as x -> +inf` |
| 138 | `d835820b` | `Rule` | `Convex Function at Infinity` | `f convex on R and bounded above => f constant; f convex => lim_(x->+inf) f(x)/x exists in (-inf, +inf]` |
| 139 | `e89f6242` | `Rule` | `Intermediate-Value Limit Bridge` | `f continuous on [a, b), f(a) < 0 < lim_(x->b-) f(x) => f has a zero in (a, b)` |


#### P03.C03 Failure Cases of Limit Laws and Standard Counterexamples  (leaves 140..167, 28 leaves)

| ord | key | kind | expression | result / what it shows |
|---:|:---|:---|:---|:---|
| | | | **Counterexamples to naive limit manipulation** | |
| 140 | `60775be9` | `Row` | `lim_(x->0) sin(1/x) + (-sin(1/x))` | `0 (sum has a limit although neither summand does)` |
| 141 | `08cd3951` | `Row` | `lim_(x->0) sin(1/x) * x` | `0 (bounded times null; product law not needed)` |
| 142 | `787a7975` | `Row` | `lim_(x->0) f(g(x)), g(x) = 0, f(0) = 1, f(y) = 0 else` | `1 (while lim_(y->0) f(y) = 0: composition needs continuity)` |
| 143 | `039508c5` | `Row` | `lim_(x->0) x * floor(1/x)` | `1 (squeeze: 1 - x < x*floor(1/x) <= 1)` |
| 144 | `754dce8f` | `Row` | `lim_(x->0) floor(1/x) / (1/x)` | `1 (floor(t)/t -> 1 as t -> +-inf)` |
| 145 | `9e9035f5` | `Row` | `lim_(x->0) x**2 * sin(1/x**2)` | `0 (bounded times null)` |
| 146 | `65345355` | `Row` | `lim_(x->0) (x**2 * sin(1/x**2))' (derivative)` | `DNE (derivative exists everywhere but is unbounded near 0: limit of derivative need not equal derivative)` |
| 147 | `7bd7a009` | `Row` | `lim_(x->0) x**2 * sin(1/x) derivative at 0` | `f'(0) = 0 although f'(x) = 2x*sin(1/x) - cos(1/x) has no limit at 0` |
| 148 | `7e9bf2fd` | `Row` | `lim_(x->0) x / \|x\|` | `DNE (left -1, right +1)` |
| 149 | `d0195c34` | `Row` | `lim_(x->0) 1 / x**2` | `+inf (both sides agree)` |
| 150 | `2531519a` | `Row` | `lim_(x->0) 1 / x` | `DNE in R (left -inf, right +inf; only one-point-compactified limit infinity exists)` |
| 151 | `f1da71da` | `Row` | `lim_(x->0) 1 / \|x\|` | `+inf` |
| 152 | `eedfc938` | `Row` | `lim_(x->0) sin(x) / \|x\|` | `DNE (left -1, right +1)` |
| 153 | `c7e6c048` | `Row` | `lim_(x->0) cos(1/x)` | `DNE (oscillates between -1 and 1)` |
| 154 | `baa25dca` | `Row` | `lim_(x->0) x * cos(1/x)` | `0 (squeeze \|x\|)` |
| 155 | `acc4d8cb` | `Row` | `lim_(x->0) sin(1/x) / (1/x)` | `0 (x*sin(1/x))` |
| 156 | `960dc525` | `Row` | `lim_(x->+inf) sin(x)` | `DNE (periodic non-constant)` |
| 157 | `29a0a1b2` | `Row` | `lim_(x->+inf) sin(x) / x` | `0 (squeeze 1/x)` |
| 158 | `b928ed13` | `Row` | `lim_(x->+inf) x * sin(x)` | `DNE (unbounded oscillation, neither +inf nor -inf)` |
| 159 | `1dd0dc98` | `Row` | `lim_(x->+inf) (x + sin(x)) / x` | `1` |
| 160 | `f522246c` | `Row` | `lim_(x->+inf) x + sin(x)` | `+inf (x - 1 <= x + sin(x))` |
| 161 | `4e4ba4d8` | `Row` | `lim_(x->+inf) (2*x + sin(x)) / (x - cos(x))` | `2` |
| 162 | `647719ee` | `Row` | `lim_(x->+inf) (x + sin(x)) / (x + cos(x))` | `1` |
| 163 | `5f7b15b6` | `Row` | `lim_(x->+inf) (sin(x) + 2) / (cos(x) + 2)` | `DNE (periodic non-constant)` |
| 164 | `1ad74380` | `Row` | `lim_(x->+inf) (1 + 1/x)**x * sin(x)` | `DNE (e times sin(x))` |
| 165 | `f807e016` | `Row` | `lim_(n->inf) (-1)**n` | `DNE (subsequential limits -1 and +1)` |
| 166 | `cc884a4f` | `Row` | `lim_(n->inf) (-1)**n / n` | `0` |
| 167 | `b8a6988a` | `Row` | `lim_(n->inf) sin(n)` | `DNE (n mod 2*pi dense in the circle: every value in [-1, 1] is a subsequential limit)` |


#### P03.C04 Continuity, Uniform Continuity, Squeeze, Monotone Limits, and Mean-Value Links  (leaves 168..203, 36 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 168 | `f86fe325` | `Rule` | `Continuity via Limits` | `f is continuous at a (a in dom f, a limit point) <=> lim_(x->a) f(x) = f(a)` |
| 169 | `516441c8` | `Rule` | `Continuity Epsilon-Delta` | `f continuous at a <=> forall eps>0 exists delta>0: \|x - a\| < delta => \|f(x) - f(a)\| < eps` |
| 170 | `af8946e8` | `Rule` | `Removable Discontinuity` | `lim_(x->a) f(x) = L exists finite but f(a) != L or f(a) undefined; redefining f(a) = L repairs continuity` |
| 171 | `e7a3ae79` | `Rule` | `Jump Discontinuity` | `both one-sided limits exist finite and differ; jump = f(a+) - f(a-)` |
| 172 | `b9701100` | `Rule` | `Infinite / Essential (Second-Kind) Discontinuity` | `at least one one-sided limit is infinite or does not exist` |
| 173 | `9f809b3f` | `Rule` | `Monotone Functions` | `a monotone function has only jump discontinuities, at most countably many` |
| 174 | `7717b2b8` | `Rule` | `Continuity of Composition` | `g continuous at a and f continuous at g(a) => f o g continuous at a` |
| 175 | `11da1ee1` | `Rule` | `Sequential Continuity: f continuous at a <=> x_n` | `a implies f(x_n) -> f(a) (metric spaces)` |
| 176 | `82849778` | `Rule` | `Uniform Continuity Definition` | `forall eps>0 exists delta>0: for all x, y: \|x - y\| < delta => \|f(x) - f(y)\| < eps (delta independent of the point)` |
| 177 | `ec6e51c8` | `Rule` | `Heine-Cantor Theorem` | `f continuous on a compact metric space => f uniformly continuous` |
| 178 | `b9034cb3` | `Rule` | `Uniform Continuity and Limits at Endpoints` | `f continuous on (a, b) bounded interval is uniformly continuous <=> lim_(x->a+) f and lim_(x->b-) f exist finite` |
| 179 | `a73cec91` | `Rule` | `Uniform Continuity on Unbounded Interval` | `f continuous on [0, inf) with finite lim_(x->inf) f(x) => f uniformly continuous` |
| 180 | `3c9e2d14` | `Rule` | `Lipschitz Implies Uniform Continuity` | `\|f(x) - f(y)\| <= K*\|x - y\| => uniformly continuous with delta = eps/K; the converse fails (sqrt(x) on [0, 1])` |
| 181 | `75cc1385` | `Rule` | `Uniformly Continuous Extension: f uniformly continuous on dense D of a metric space into a complete space => unique continuous extension to the closure, f(x) = lim f(d_n) for d_n` | `x` |
| 182 | `0a7356c1` | `Rule` | `Uniformly Continuous Functions Are Linearly Bounded` | `f uniformly continuous on R => \|f(x)\| <= A + B*\|x\|` |
| 183 | `18d0c8aa` | `Rule` | `Failure of Uniform Continuity` | `1/x on (0, 1], x**2 on R, sin(x**2) on R and sin(1/x) on (0, 1] are continuous but not uniformly continuous` |
| 184 | `216e2fdd` | `Rule` | `Squeeze Theorem (Sequences): b_n <= a_n <= c_n for n >= N and b_n` | `L, c_n -> L => a_n -> L` |
| 185 | `72486c63` | `Rule` | `Squeeze for Infinite Limits: f >= g near a and g` | `+inf => f -> +inf; f <= g and g -> -inf => f -> -inf` |
| 186 | `fcd5628c` | `Rule` | `Squeeze at Zero (Absolute Version): \|f(x) - L\| <= g(x) and g(x)` | `0 => f(x) -> L` |
| 187 | `40aba282` | `Rule` | `Comparison Test for Limits (Order Limits)` | `f <= g near a with limits F, G => F <= G` |
| 188 | `3c1f0a39` | `Rule` | `Monotone Convergence for Sequences: a_n increasing and bounded above => a_n` | `sup a_n; decreasing and bounded below => a_n -> inf a_n; unbounded monotone => +-inf` |
| 189 | `6aa2e8c4` | `Rule` | `Monotone Limit of Functions at Infinity` | `f increasing on [a, inf) => lim_(x->+inf) f(x) = sup f in (-inf, +inf]` |
| 190 | `398e7085` | `Rule` | `Nested Interval Property: nested closed bounded intervals [a_n, b_n] with b_n - a_n` | `0 shrink to a single point c = lim a_n = lim b_n` |
| 191 | `41e249fa` | `Rule` | `Bolzano-Weierstrass for Sequences` | `bounded sequence has a convergent subsequence (existence of limit points, not of the limit)` |
| 192 | `462abbd6` | `Rule` | `Fixed-Point Limit Rule: x_(n+1) = g(x_n), g continuous, x_n` | `L => L = g(L)` |
| 193 | `1e21832c` | `Rule` | `Recursion Limit Technique` | `if a_(n+1) = g(a_n) is monotone and bounded then its limit is a fixed point of g (solve L = g(L), select the root consistent with monotonicity)` |
| 194 | `fec3fc5c` | `Rule` | `Mean Value Limit Form (Cauchy)` | `lim_(x->a) (f(x) - f(a))/(g(x) - g(a)) = lim_(c->a) f'(c)/g'(c) when the latter exists (Cauchy MVT: f'(c)/g'(c) = (f(x) - f(a))/(g(x) - g(a)) for some c between a and x)` |
| 195 | `e5a6f263` | `Rule` | `Derivative as Limit` | `f'(a) = lim_(h->0) (f(a + h) - f(a))/h = lim_(x->a) (f(x) - f(a))/(x - a)` |
| 196 | `70b99349` | `Rule` | `Symmetric Derivative` | `lim_(h->0) (f(a + h) - f(a - h))/(2*h) = f'(a) when f is differentiable at a; the symmetric limit can exist without differentiability (f = \|x\| at 0 gives 0)` |
| 197 | `c64cf00b` | `Rule` | `Second Derivative as Limit` | `f''(a) = lim_(h->0) (f(a + h) - 2*f(a) + f(a - h))/h**2 when f''(a) exists; the converse fails (f = x*\|x\| has symmetric second difference 0 at a = 0 but f''(0) does not exist)` |
| 198 | `e781913d` | `Rule` | `Higher-Order Taylor Limit (Peano)` | `f n times differentiable at a => f(x) = sum_(k=0..n) f^(k)(a)*(x - a)**k/k! + o((x - a)**n)` |
| 199 | `8082a509` | `Rule` | `Limit Definition of Integral (Riemann)` | `integral(a..b) f(x) dx = lim_(\|P\|->0) sum f(t_i)*(x_i - x_(i-1)) for f Riemann integrable` |
| 200 | `076bf7f7` | `Rule` | `Limit Definition of Exponential` | `e**x = lim_(n->inf) (1 + x/n)**n for all real (and complex) x` |
| 201 | `0340f7ae` | `Rule` | `Limit Definition of ln` | `ln(x) = lim_(n->inf) n*(x**(1/n) - 1) = lim_(h->0) (x**h - 1)/h for x > 0` |
| 202 | `417a18c9` | `Rule` | `Limit Definition of Power` | `x**a = lim_(n->inf) (1 + a*ln(x)/n)**n for x > 0, all real a` |
| 203 | `2728232f` | `Rule` | `Limit Definition of e` | `e = lim_(n->inf) (1 + 1/n)**n = lim_(n->inf) sum_(k=0..n) 1/k! = lim_(n->inf) n/(n!)**(1/n)` |


#### P03.C05 L'Hopital, Taylor, Asymptotic, and Hierarchy Rules  (leaves 204..247, 44 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 204 | `3355ef69` | `Rule` | `L'Hopital Rule (0/0, finite point): f, g differentiable near a (a excluded), f, g` | `0, g' != 0 near a, lim f'/g' = L (finite or +-inf) => lim f/g = L` |
| 205 | `1c2079fa` | `Rule` | `L'Hopital Rule (inf/inf): g` | `+-inf (f need not tend to infinity), g' != 0 near a, lim f'/g' = L (finite or +-inf) => lim f/g = L` |
| 206 | `e63d4ecd` | `Rule` | `L'Hopital at Infinity: same statements for x` | `+-inf with f, g differentiable on a neighbourhood of infinity` |
| 207 | `defced66` | `Rule` | `L'Hopital One-Sided Version: valid for x` | `a+ and x -> a- separately, with hypotheses on the one-sided interval` |
| 208 | `a65028a4` | `Rule` | `L'Hopital Converse Failure: lim f/g can exist while lim f'/g' DNE: f = x**2*sin(1/x), g = x at 0 gives f/g` | `0 but f'/g' = 2x*sin(1/x) - cos(1/x) has no limit` |
| 209 | `f44c20a6` | `Rule` | `L'Hopital Cycling Failure` | `lim_(x->+inf) sinh(x)/cosh(x) = 1 but differentiating swaps sinh and cosh forever without resolving the limit; divide by e**x instead` |
| 210 | `5f187054` | `Rule` | `L'Hopital Failure (g' vanishing): f = x + sin(x)*cos(x), g = e**(sin x)*f: f'/g'` | `0 as x -> +inf (where defined) but f/g = e**(-sin x) has no limit; the hypothesis g' != 0 near the point is essential` |
| 211 | `f5e2dd14` | `Rule` | `L'Hopital Requires Indeterminate Form` | `(1 + x)/x at 0 is not 0/0; formal differentiation gives 1/1 = 1 whereas the true behaviour is +-inf (no limit in R)` |
| 212 | `8480df45` | `Rule` | `Repeated L'Hopital` | `applicable as long as each intermediate quotient is again 0/0 or inf/inf and conditions hold; the n-fold quotient f^(n)/g^(n) gives the answer when it exists` |
| 213 | `d8ebfa7c` | `Rule` | `Cauchy Mean Value Theorem` | `f, g continuous on [a, b], differentiable on (a, b), g' != 0 => exists c: (f(b) - f(a))/(g(b) - g(a)) = f'(c)/g'(c) (the proof tool for L'Hopital)` |
| 214 | `2a6ac82d` | `Rule` | `Stolz-Cesaro Analogue of L'Hopital: lim a_n/b_n = lim (a_(n+1) - a_n)/(b_(n+1) - b_n) for strictly monotone b_n` | `inf (or a_n, b_n -> 0 with b_n strictly decreasing)` |
| 215 | `ce1b5d8c` | `Rule` | `Taylor Method for Quotients` | `f = A*(x - a)**p + o((x - a)**p), g = B*(x - a)**q + o((x - a)**q), A, B != 0 => lim f/g = 0 (p > q), A/B (p = q), +-inf (p < q)` |
| 216 | `1ed49219` | `Rule` | `Taylor Method for Compositions` | `substitute the expansion of the inner function into the outer; keep terms through the first order that survives the cancellation` |
| 217 | `149c1ff0` | `Rule` | `Little-o Calculus (Algebra of o)` | `o(x**m) + o(x**n) = o(x**min(m, n)); x**m * o(x**n) = o(x**(m + n)); o(x**n)**k = o(x**(nk)); o(x**n) in o(x**m) for n > m` |
| 218 | `a780e66b` | `Rule` | `Big-O Algebra` | `O(f) + O(g) = O(max(\|f\|, \|g\|)); O(f)*O(g) = O(f*g); o(f)*O(g) = o(f*g); O(f) is closed under bounded multiples` |
| 219 | `32fc9a7c` | `Rule` | `Landau Theta, Omega Definitions: f = Theta(g) <=> c\|g\| <= \|f\| <= C\|g\| near the point; f = Omega(g) <=> \|f\| >= c\|g\|; f = O(g) <=> \|f\| <= C\|g\|; f = o(g) <=> f/g` | `0` |
| 220 | `dc0085be` | `Rule` | `Limit Characterisation of Landau Classes` | `lim \|f/g\| < inf => f = O(g); lim f/g = 0 => f = o(g); 0 < lim \|f/g\| < inf => f = Theta(g) (converse implications need limsup/liminf)` |
| 221 | `05b1f599` | `Rule` | `Limsup/Liminf Characterisation` | `f = O(g) <=> limsup \|f/g\| < inf; f = Omega(g) <=> liminf \|f/g\| > 0 (g != 0 near the point)` |
| 222 | `b43bece5` | `Rule` | `Asymptotic Equivalence Definition` | `f ~ g <=> lim f/g = 1; equivalent to f = g*(1 + o(1)) and to f - g = o(g)` |
| 223 | `124ba0ab` | `Rule` | `Equivalence Relation Property: ~ is reflexive, symmetric, transitive; f ~ g and f` | `L != 0, inf => g -> L (same limit); equivalence does not preserve differences (x + 1 ~ x but (x + 1) - x = 1 != 0)` |
| 224 | `466da823` | `Rule` | `Multiplicative Replacement Rule` | `lim f*g = lim f_1*g_1 if f ~ f_1 and g ~ g_1 (if either limit exists); the same holds for quotients and for powers f**c with constant c` |
| 225 | `6739fadf` | `Rule` | `Additive Replacement Failure` | `replacing summands by equivalents inside a difference is invalid: tan x ~ x and sin x ~ x, yet tan x - sin x ~ x**3/2 (not 0 at that order)` |
| 226 | `966cb048` | `Rule` | `Equivalence of Exponentials: f ~ g does not imply e**f ~ e**g; it holds iff f - g` | `0` |
| 227 | `44eca424` | `Rule` | `Equivalence of Logarithms: f ~ g and f` | `L in [0, +inf] with L != 1 => ln f ~ ln g; fails for L = 1 (1 + x ~ 1 + 2*x at 0 but ln(1 + x) ~ x while ln(1 + 2*x) ~ 2*x)` |
| 228 | `0b54624f` | `Rule` | `Equivalence under Composition: f ~ g as y` | `b and phi(x) -> b => f(phi(x)) ~ g(phi(x))` |
| 229 | `9ca71d34` | `Rule` | `Standard Equivalents at 0` | `sin x ~ x, tan x ~ x, arcsin x ~ x, arctan x ~ x, sinh x ~ x, tanh x ~ x, ln(1 + x) ~ x, e**x - 1 ~ x, 1 - cos x ~ x**2/2, (1 + x)**a - 1 ~ a*x (a != 0), a**x - 1 ~ x*ln(a) (a > 0, a != 1)` |
| 230 | `d2fa9948` | `Rule` | `Standard Equivalents at +inf` | `sqrt(x**2 + 1) ~ x, ln(x + 1) ~ ln x, x**2 + x ~ x**2, e**x + x**100 ~ e**x, Gamma(x + 1) ~ sqrt(2*pi*x)*(x/e)**x` |
| 231 | `44726844` | `Rule` | `Hardy Field Definition` | `a field of germs at +inf of real functions closed under differentiation; every element is eventually of constant sign, and ultimately monotone` |
| 232 | `ad272cd0` | `Rule` | `Hardy Field Limit Theorem` | `every f in a Hardy field has lim_(x->+inf) f(x) in [-inf, +inf] (limits exist, no oscillation)` |
| 233 | `f93463d2` | `Rule` | `Hardy Field Examples` | `germs at +inf of rational functions; of logarithmico-exponential (L) functions built from R and x by +, -, *, /, exp, log (Hardy's L-functions form a Hardy field)` |
| 234 | `3447c3d5` | `Rule` | `Hardy's L-Functions Theorem` | `for f, g in the L-class the ratio f/g is eventually monotone and has a limit in [-inf, +inf]; hence L-functions are totally ordered by growth at +inf` |
| 235 | `873f86e7` | `Rule` | `Comparability Class (Gruntz): f and g are comparable if lim_(x->+inf) \|log f\|/\|log g\| is finite nonzero (same exponential scale); f >> g if f/g` | `inf` |
| 236 | `e36e49da` | `Rule` | `Gruntz Algorithm Steps: (1) compute the mrv set of the expression at +inf, (2) rewrite all mrv members as powers of one representative w` | `0+, (3) expand in w with coefficients from lower comparability classes (recursively), (4) the leading term decides: exponent of w, sign and limit of its coefficient` |
| 237 | `296443db` | `Rule` | `Mrv Set (Gruntz)` | `the set of subexpressions of maximal comparability class among all exp/log subexpressions; limit determined by the leading term of the asymptotic expansion in the mrv variable` |
| 238 | `cbd19d16` | `Rule` | `Comparability Hierarchy: ln ln x << (ln x)**a << x**b << c**x << x**x << e**(x**2) << e**(e**x) as x` | `+inf (a > 0, b > 0, c > 1; strict, each is o of the next)` |
| 239 | `f282f835` | `Rule` | `Scale of Comparison` | `a totally ordered family (phi_a) with phi_a = o(phi_b) for a < b; asymptotic expansions are series in a scale; power-log scale: x**a*(ln x)**b with lexicographic order` |
| 240 | `c6742389` | `Rule` | `Asymptotic Series` | `sum a_n*phi_n(x) with phi_(n+1) = o(phi_n) is an asymptotic expansion of f if f - sum_(k<n) a_k*phi_k = O(phi_n) for each n (no convergence implied)` |
| 241 | `3fdbdfba` | `Rule` | `Uniqueness of Asymptotic Expansion` | `coefficients a_n of an asymptotic expansion of f in a fixed scale are unique; a function can have several expansions in different scales` |
| 242 | `ec89d3cc` | `Rule` | `Asymptotic Integration/Differentiation` | `asymptotic series can be integrated term by term; term-by-term differentiation requires f' to have an asymptotic expansion` |
| 243 | `35ed2dae` | `Rule` | `Dominant Balance Method` | `determine the asymptotic behaviour of a solution of an equation by balancing the two largest terms and checking the rest are smaller` |
| 244 | `f63e8f47` | `Rule` | `Order Relation Transitivity` | `f = o(g), g = O(h) => f = o(h); f = O(g), g = o(h) => f = o(h); f = O(g), g = O(h) => f = O(h)` |
| 245 | `d969e79c` | `Rule` | `Bachmann-Landau Mixed Rule` | `f ~ g <=> f = g + o(g); f = Theta(g) does not imply f ~ g` |
| 246 | `a48b7306` | `Rule` | `Big-O Negation Pitfall` | `f = O(g) says nothing about the behaviour of f - g or about the existence of the limit f/g` |
| 247 | `0129c581` | `Rule` | `Factorial Position in the Hierarchy: c**n << n! << n**n for fixed c > 1 as n` | `inf, and n! ~ sqrt(2*pi*n)*(n/e)**n` |


### Part P04 — EXTENDED STANDARD LIMITS TABLES  (leaves 248..838)


#### P04.C01 Standard Limits (Algebraic, Rational, and Radical)  (leaves 248..306, 59 leaves)

| ord | key | kind | expression | limit (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Polynomial and rational at a point** | |
| 248 | `c186e4f2` | `Row` | `lim_(x->1) (x**n - 1) / (x - 1)` | `n (n a positive integer; any real n also gives n)` |
| 249 | `4aff03cc` | `Row` | `lim_(x->a) (x**m - a**m) / (x**n - a**n)` | `(m / n) * a**(m - n) (a != 0, n != 0)` |
| 250 | `a448437b` | `Row` | `lim_(x->1) (x**m - 1) / (x**n - 1)` | `m / n (n != 0)` |
| 251 | `bae2e0bb` | `Row` | `lim_(x->2) (x**2 - 4) / (x - 2)` | `4` |
| 252 | `62b54322` | `Row` | `lim_(x->-1) (x**3 + 1) / (x + 1)` | `3` |
| 253 | `e9a8ea75` | `Row` | `lim_(x->3) (x**2 - 9) / (x**2 - 5*x + 6)` | `6` |
| 254 | `22436765` | `Row` | `lim_(x->1) (x**3 - 1) / (x**2 - 1)` | `3 / 2` |
| 255 | `7a3a3af0` | `Row` | `lim_(x->1) (x**n - 1 - n*(x - 1)) / (x - 1)**2` | `n*(n - 1) / 2 (n a positive integer)` |
| 256 | `48d6c296` | `Row` | `lim_(x->1) (x + x**2 + ... + x**n - n) / (x - 1)` | `n*(n + 1) / 2` |
| 257 | `3a34b8aa` | `Row` | `lim_(x->0) ((1 + x)**a - 1) / x` | `a (a real)` |
| 258 | `f3af4288` | `Row` | `lim_(x->0) ((1 + x)**a - 1 - a*x) / x**2` | `a*(a - 1) / 2` |
| 259 | `24f7e5c4` | `Row` | `lim_(x->0) ((1 + x)**a - (1 + x)**b) / x` | `a - b` |
| 260 | `74dfb662` | `Row` | `lim_(x->0) ((1 + a*x)**m - (1 + b*x)**m) / x` | `m*(a - b)` |
| 261 | `f8e62336` | `Row` | `lim_(x->0) (1/x - 1/(x*(1 + x)))` | `1` |
| 262 | `613852b6` | `Row` | `lim_(x->0) (1/x - 1/(e**x - 1))` | `1 / 2` |
| 263 | `b0270e15` | `Row` | `lim_(x->0) (1/sin(x) - 1/x)` | `0` |
| 264 | `8a70542f` | `Row` | `lim_(x->0) (1/x - cot(x))` | `0` |
| 265 | `4c5f3e3b` | `Row` | `lim_(x->0) (1/sin(x)**2 - 1/x**2)` | `1 / 3` |
| 266 | `555badbf` | `Row` | `lim_(x->0) (1/x**2 - cot(x)**2)` | `2 / 3` |
| | | | **Rational functions at infinity** | |
| 267 | `4b5d18da` | `Row` | `lim_(x->+-inf) (a*x + b) / (c*x + d)` | `a / c (c != 0)` |
| 268 | `c3fe4b5b` | `Row` | `lim_(x->+-inf) (3*x**2 + 2*x) / (5*x**2 - 1)` | `3 / 5` |
| 269 | `7c02191c` | `Row` | `lim_(x->+-inf) (x**2 + 1) / (x**2 - 1)` | `1` |
| 270 | `a1715913` | `Row` | `lim_(x->+inf) (x**3 + x) / (2*x**2)` | `+inf` |
| 271 | `9ef0b36d` | `Row` | `lim_(x->-inf) (x**3 + x) / (2*x**2)` | `-inf` |
| 272 | `4a036c2e` | `Row` | `lim_(x->+-inf) x**2 / (x**3 + 1)` | `0` |
| 273 | `682859e3` | `Row` | `lim_(x->+inf) ((x**2 + 1)/(x + 1) - x)` | `-1` |
| 274 | `57145c43` | `Row` | `lim_(x->+inf) P(x) (polynomial of degree d >= 1, leading coefficient a)` | `+inf if a > 0; -inf if a < 0` |
| 275 | `1ab9cb79` | `Row` | `lim_(x->-inf) P(x) (polynomial of degree d >= 1, leading coefficient a)` | `sign(a) * (-1)**d * inf` |
| 276 | `02068b73` | `Row` | `lim_(x->0+) x**p` | `0 (p > 0); 1 (p = 0); +inf (p < 0)` |
| 277 | `b0f026f0` | `Row` | `lim_(x->+inf) x**p` | `+inf (p > 0); 1 (p = 0); 0 (p < 0)` |
| | | | **Radicals and roots at a point** | |
| 278 | `93ed7ebf` | `Row` | `lim_(x->0) (sqrt(1 + x) - 1) / x` | `1 / 2` |
| 279 | `fce1ecf3` | `Row` | `lim_(x->0) (sqrt(1 + x) - sqrt(1 - x)) / x` | `1` |
| 280 | `467277e6` | `Row` | `lim_(x->0) (cbrt(1 + x) - 1) / x` | `1 / 3` |
| 281 | `c3e43dbc` | `Row` | `lim_(x->0) ((1 + x)**(1/n) - 1) / x` | `1 / n (n != 0)` |
| 282 | `142dd41f` | `Row` | `lim_(x->0) (sqrt(1 + x) - 1 - x/2) / x**2` | `-1 / 8` |
| 283 | `89366782` | `Row` | `lim_(x->0) (sqrt(1 + x) + sqrt(1 - x) - 2) / x**2` | `-1 / 4` |
| 284 | `8a0f1cc5` | `Row` | `lim_(x->0) (sqrt(1 + x**2) - 1) / x**2` | `1 / 2` |
| 285 | `3e57af3f` | `Row` | `lim_(x->0) (1 - sqrt(1 - x**2)) / x**2` | `1 / 2` |
| 286 | `c9892c60` | `Row` | `lim_(x->4) (sqrt(x) - 2) / (x - 4)` | `1 / 4` |
| 287 | `7acfffe0` | `Row` | `lim_(x->a) (sqrt(x) - sqrt(a)) / (x - a)` | `1 / (2*sqrt(a)) (a > 0)` |
| 288 | `4c60bdc4` | `Row` | `lim_(x->a) (x**(1/n) - a**(1/n)) / (x - a)` | `a**(1/n - 1) / n (a > 0)` |
| 289 | `36a71d13` | `Row` | `lim_(x->0) (sqrt(a + x) - sqrt(a - x)) / x` | `1 / sqrt(a) (a > 0)` |
| 290 | `0af5598f` | `Row` | `lim_(x->0) (cbrt(1 + x) - cbrt(1 - x)) / x` | `2 / 3` |
| 291 | `fff35713` | `Row` | `lim_(x->0) (sqrt(1 + tan(x)) - sqrt(1 + sin(x))) / x**3` | `1 / 4` |
| | | | **Radicals at infinity** | |
| 292 | `5c200ea2` | `Row` | `lim_(x->+inf) (sqrt(x**2 + x) - x)` | `1 / 2` |
| 293 | `69dcb8e7` | `Row` | `lim_(x->+inf) x * (sqrt(x**2 + 1) - x)` | `1 / 2` |
| 294 | `04bbf0c4` | `Row` | `lim_(x->+inf) (sqrt(x + 1) - sqrt(x))` | `0` |
| 295 | `53c390db` | `Row` | `lim_(x->+inf) sqrt(x) * (sqrt(x + 1) - sqrt(x))` | `1 / 2` |
| 296 | `f83649c6` | `Row` | `lim_(x->+inf) (sqrt(x**2 + 2*x + 3) - sqrt(x**2 - x + 1))` | `3 / 2` |
| 297 | `0aea517a` | `Row` | `lim_(x->+inf) (sqrt(x + sqrt(x)) - sqrt(x))` | `1 / 2` |
| 298 | `5facd57c` | `Row` | `lim_(x->+inf) (sqrt(x + sqrt(x + sqrt(x))) - sqrt(x))` | `1 / 2` |
| 299 | `4e3b040e` | `Row` | `lim_(x->+inf) (cbrt(x**3 + x**2) - x)` | `1 / 3` |
| 300 | `11770052` | `Row` | `lim_(x->+inf) ((x**n + a*x**(n - 1) + ...)**(1/n) - x)` | `a / n (n >= 1 integer, lower-order terms arbitrary)` |
| 301 | `623f8010` | `Row` | `lim_(x->+inf) sqrt(x**2 + 1) / x` | `1` |
| 302 | `de5ebd0a` | `Row` | `lim_(x->-inf) sqrt(x**2 + 1) / x` | `-1` |
| 303 | `2162e144` | `Row` | `lim_(x->+-inf) (x**2 + 1)**(1/2) / \|x\|` | `1` |
| 304 | `8c227090` | `Row` | `lim_(x->+inf) (sqrt(x**2 + 1) + x) / x` | `2` |
| 305 | `01a0ba88` | `Row` | `lim_(x->+inf) (cbrt(x + 1) - cbrt(x))` | `0` |
| 306 | `bb591b41` | `Row` | `lim_(x->+inf) x**(2/3) * (cbrt(x + 1) - cbrt(x))` | `1 / 3` |


#### P04.C02 Standard Limits (Roots, Powers, and Factorials of n)  (leaves 307..387, 81 leaves)

| ord | key | kind | expression | limit (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Roots and powers of n** | |
| 307 | `ae27b86e` | `Row` | `lim n**(1/n)` | `1` |
| 308 | `d15bf931` | `Row` | `lim a**(1/n)` | `1 (a > 0)` |
| 309 | `86f9867a` | `Row` | `lim (ln(n))**(1/n)` | `1` |
| 310 | `ab015034` | `Row` | `lim (n**k)**(1/n)` | `1 (k fixed real)` |
| 311 | `ed95ca31` | `Row` | `lim (a**n + b**n)**(1/n)` | `max(a, b) (a, b >= 0)` |
| 312 | `e1ffd013` | `Row` | `lim (a_1**n + ... + a_k**n)**(1/n)` | `max(a_1, ..., a_k) (a_i >= 0)` |
| 313 | `3e3f7171` | `Row` | `lim (n + 1)**(1/n) - n**(1/n)` | `0` |
| 314 | `152c78bd` | `Row` | `lim n**(1/ln(n))` | `e` |
| 315 | `ea58f56d` | `Row` | `lim n * (n**(1/n) - 1) / ln(n)` | `1` |
| 316 | `72ddca54` | `Row` | `lim n * (a**(1/n) - 1)` | `ln(a) (a > 0)` |
| 317 | `76dd7b6a` | `Row` | `lim n**2 * (a**(1/n) - a**(1/(n + 1)))` | `ln(a) (a > 0)` |
| 318 | `ac791893` | `Row` | `lim n * (sqrt(1 + 1/n) - 1)` | `1 / 2` |
| 319 | `25303396` | `Row` | `lim n * (cbrt(n + 1) - cbrt(n)) / n**(1/3)` | `1 / 3` |
| 320 | `c842020b` | `Row` | `lim (n!)**(1/n) / n` | `1 / e` |
| 321 | `32dabf57` | `Row` | `lim n / (n!)**(1/n)` | `e` |
| 322 | `dcfb0d05` | `Row` | `lim (n**n / n!)**(1/n)` | `e` |
| 323 | `3a3c3b57` | `Row` | `lim (binomial(2n, n))**(1/n)` | `4` |
| 324 | `87f4e6ab` | `Row` | `lim (binomial(n, floor(n/2)))**(1/n)` | `2` |
| 325 | `c9e38c52` | `Row` | `lim (n!)**(1/n)` | `+inf` |
| 326 | `d2c0acda` | `Row` | `lim (2n)! / (n!)**2 / 4**n * sqrt(n)` | `1 / sqrt(pi)` |
| 327 | `24c41be4` | `Row` | `lim (a_n)**(1/n) = lim a_(n+1) / a_n` | `when the latter limit exists (a_n > 0)` |
| | | | **Growth of geometric, polynomial, factorial** | |
| 328 | `f17eaee8` | `Row` | `lim n**k / a**n` | `0 (a > 1, k real)` |
| 329 | `c58f83fa` | `Row` | `lim a**n / n!` | `0 (a real)` |
| 330 | `122426c6` | `Row` | `lim n! / a**n` | `+inf (a real)` |
| 331 | `882f0709` | `Row` | `lim n! / n**n` | `0` |
| 332 | `947f868f` | `Row` | `lim n**n / n!` | `+inf` |
| 333 | `f137370a` | `Row` | `lim n! * e**n / n**n / sqrt(n)` | `sqrt(2*pi)` |
| 334 | `790f2d76` | `Row` | `lim q**n` | `0 (\|q\| < 1); 1 (q = 1); +inf (q > 1); DNE (q <= -1)` |
| 335 | `7b62ef4f` | `Row` | `lim n**k * q**n` | `0 (\|q\| < 1)` |
| 336 | `2554a0a8` | `Row` | `lim (1/n!) * sum_(k=0..n) k!` | `1` |
| 337 | `7e69aad1` | `Row` | `lim n! / (n + 1)!` | `0` |
| 338 | `7e31e36f` | `Row` | `lim (n + 1)**k / n**k` | `1` |
| 339 | `f460dbc8` | `Row` | `lim (2**n + 3**n) / (3**n + 4**n)` | `0` |
| 340 | `91bcfd78` | `Row` | `lim (2**n + 3**n) / (3**n - 2**n)` | `1` |
| 341 | `65cd936c` | `Row` | `lim (n**2 + 2**n) / (3**n + n**3)` | `0` |
| 342 | `01b403f2` | `Row` | `lim ln(n!) / (n * ln(n))` | `1` |
| 343 | `7de2696d` | `Row` | `lim (ln(n!) - n*ln(n) + n) / ln(n)` | `1 / 2` |
| 344 | `86435501` | `Row` | `lim n**(ln n) / 2**n` | `0` |
| 345 | `77f0169e` | `Row` | `lim n**(ln n) / n**k` | `+inf (k fixed)` |
| 346 | `4268be4a` | `Row` | `lim (ln n)**n / n**(ln n)` | `+inf` |
| 347 | `a69c33e4` | `Row` | `lim n**(ln ln n) / n**k` | `+inf (k fixed)` |
| 348 | `a8da01d3` | `Row` | `lim (ln n)**(ln n) / n**k` | `+inf (k fixed)` |
| 349 | `0cf24462` | `Row` | `lim n / 2**n` | `0` |
| 350 | `1787b8d5` | `Row` | `lim sqrt(n) * q**n` | `0 (\|q\| < 1)` |
| | | | **e-type sequence limits** | |
| 351 | `bdb985f4` | `Row` | `lim (1 + 1/n)**n` | `e` |
| 352 | `081cd81e` | `Row` | `lim (1 - 1/n)**n` | `1 / e` |
| 353 | `32d9176f` | `Row` | `lim (1 + x/n)**n` | `e**x` |
| 354 | `4c20d8ab` | `Row` | `lim (1 + 1/n)**(n + 1)` | `e` |
| 355 | `57df3bcf` | `Row` | `lim (1 + 1/n)**(2*n)` | `e**2` |
| 356 | `29c0b87f` | `Row` | `lim (1 + 1/(2*n))**n` | `sqrt(e)` |
| 357 | `7cd4e24d` | `Row` | `lim (1 + 2/n)**n` | `e**2` |
| 358 | `5e59c5ff` | `Row` | `lim ((n + 1)/(n - 1))**n` | `e**2` |
| 359 | `35414baa` | `Row` | `lim (n/(n + 1))**n` | `1 / e` |
| 360 | `d5da8792` | `Row` | `lim ((n + a)/(n + b))**n` | `e**(a - b)` |
| 361 | `ad2ce386` | `Row` | `lim (1 - 1/n**2)**n` | `1` |
| 362 | `c442e1c4` | `Row` | `lim (1 + 1/n**2)**n` | `1` |
| 363 | `0e87e305` | `Row` | `lim (1 + 1/sqrt(n))**n` | `+inf` |
| 364 | `ed3f0061` | `Row` | `lim (1 + 1/n)**(n**2) / e**n` | `e**(-1/2)` |
| 365 | `53653db7` | `Row` | `lim n * (e - (1 + 1/n)**n)` | `e / 2` |
| 366 | `cb44b09f` | `Row` | `lim (1 + 1/n)**n * (1 + 1/n)` | `e` |
| 367 | `b74e4ef9` | `Row` | `lim (cos(1/n))**(n**2)` | `e**(-1/2)` |
| 368 | `c5d18abc` | `Row` | `lim (n * sin(1/n))**(n**2)` | `e**(-1/6)` |
| 369 | `04188567` | `Row` | `lim (1 + sin(1/n))**n` | `e` |
| 370 | `66486e87` | `Row` | `lim (1 + 1/n + 1/n**2)**n` | `e` |
| 371 | `78656578` | `Row` | `lim (1 + a/n + b/n**2)**n` | `e**a` |
| 372 | `62d7f431` | `Row` | `lim (n * tan(1/n))**(n**2)` | `e**(1/3)` |
| 373 | `8476516e` | `Row` | `lim (1 + 1/n)**(n**2) * e**(-n)` | `e**(-1/2)` |
| 374 | `280c85ad` | `Row` | `lim (sum_(k=0..n) 1/k!)` | `e` |
| 375 | `4a900e7c` | `Row` | `lim n * n! * (e - sum_(k=0..n) 1/k!)` | `1` |
| 376 | `b12a429f` | `Row` | `lim sin(2*pi*e*n!)` | `0 (e*n! = integer + 1/(n+1) + o(1/n))` |
| 377 | `f41abffb` | `Row` | `lim n * sin(2*pi*e*n!)` | `2*pi` |
| 378 | `501e61fe` | `Row` | `lim n * sin(1/n)` | `1` |
| 379 | `f01f73c4` | `Row` | `lim n * sin(pi/n)` | `pi` |
| 380 | `b06c0c45` | `Row` | `lim n * tan(1/n)` | `1` |
| 381 | `ec4d4860` | `Row` | `lim n**2 * (1 - cos(1/n))` | `1 / 2` |
| 382 | `8b1654fe` | `Row` | `lim sin(pi*sqrt(n**2 + 1))` | `0` |
| 383 | `56728307` | `Row` | `lim sin(pi*sqrt(n**2 + n))` | `DNE (equals (-1)**n * cos(pi/(8*n) + ...), subsequential limits -1 and 1)` |
| 384 | `d7bd1e6a` | `Row` | `lim cos(pi*n)` | `DNE (= (-1)**n)` |
| 385 | `42de7460` | `Row` | `lim sqrt(n**2 + n) - n` | `1 / 2` |
| 386 | `618be2cc` | `Row` | `lim n - sqrt(n**2 - n)` | `1 / 2` |
| 387 | `d9b000f8` | `Row` | `lim (n**2 + n)**(1/2) - (n**2 - n)**(1/2)` | `1` |


#### P04.C03 Standard Limits (Exponential and Logarithm, All Bases)  (leaves 388..495, 108 leaves)

| ord | key | kind | expression | limit (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Exponential limits at 0** | |
| 388 | `804626b7` | `Row` | `lim_(x->0) (a**x - 1) / x` | `ln(a) (a > 0)` |
| 389 | `8ee53e30` | `Row` | `lim_(x->0) (a**x - b**x) / x` | `ln(a / b) (a, b > 0)` |
| 390 | `c29f0486` | `Row` | `lim_(x->0) (a**x - 1) / (b**x - 1)` | `ln(a) / ln(b) (a > 0, b > 0, b != 1)` |
| 391 | `44c3d830` | `Row` | `lim_(x->0) (e**(a*x) - e**(b*x)) / x` | `a - b` |
| 392 | `4e2a00bb` | `Row` | `lim_(x->0) (e**x - e**(-x)) / x` | `2` |
| 393 | `b19dbae6` | `Row` | `lim_(x->0) (e**x - 1 - x) / x**2` | `1 / 2` |
| 394 | `6c350edd` | `Row` | `lim_(x->0) (e**x - 1 - x - x**2/2) / x**3` | `1 / 6` |
| 395 | `ecada6a2` | `Row` | `lim_(x->0) (e**x - sum_(k=0..n) x**k/k!) / x**(n+1)` | `1 / (n + 1)!` |
| 396 | `a2e0824c` | `Row` | `lim_(x->0) (e**x - cos(x)) / x` | `1` |
| 397 | `4d000508` | `Row` | `lim_(x->0) (e**x - e**(sin x)) / (x - sin x)` | `1` |
| 398 | `d8d69c0b` | `Row` | `lim_(x->0) (e**(tan x) - e**(sin x)) / (tan x - sin x)` | `1` |
| 399 | `009c0904` | `Row` | `lim_(x->0) (e**(x**2) - 1) / x**2` | `1` |
| 400 | `49df05ca` | `Row` | `lim_(x->0) (e**(3*x) - 1) / sin(2*x)` | `3 / 2` |
| 401 | `99dfe030` | `Row` | `lim_(x->0) (e**x - 1) / sin(x)` | `1` |
| 402 | `535ed718` | `Row` | `lim_(x->0) (2**x - 3**x) / x` | `ln(2/3)` |
| 403 | `e8bfb90e` | `Row` | `lim_(x->0) (cosh(x) - e**(x**2/2)) / x**4` | `-1 / 12` |
| 404 | `21201e91` | `Row` | `lim_(x->0) (e**(x) - (1 + x)) / (x * sin x)` | `1 / 2` |
| 405 | `fc814b50` | `Row` | `lim_(x->0) (x * e**x - sin x) / x**2` | `1` |
| 406 | `441cec4f` | `Row` | `lim_(x->0-) e**(1/x)` | `0` |
| 407 | `4ecea1d2` | `Row` | `lim_(x->0) e**(-1/x**2) / x**n` | `0 (all n: every derivative of e**(-1/x**2) at 0 equals 0)` |
| 408 | `6df875cc` | `Row` | `lim_(x->+inf) e**x / x**n` | `+inf (all n)` |
| 409 | `4337c8d1` | `Row` | `lim_(x->-inf) e**x * \|x\|**n` | `0 (all n)` |
| | | | **Logarithm limits** | |
| 410 | `c852dc0c` | `Row` | `lim_(x->0) ln(1 + x) / x` | `1` |
| 411 | `875d9de8` | `Row` | `lim_(x->0) (ln(1 + x) - x) / x**2` | `-1 / 2` |
| 412 | `2974c9a9` | `Row` | `lim_(x->0) (ln(1 + x) - x + x**2/2) / x**3` | `1 / 3` |
| 413 | `3f703c24` | `Row` | `lim_(x->0) log_a(1 + x) / x` | `1 / ln(a) (a > 0, a != 1)` |
| 414 | `e082ed14` | `Row` | `lim_(x->0) ln(cos(x)) / x**2` | `-1 / 2` |
| 415 | `a0cdc4f2` | `Row` | `lim_(x->0) ln(1 + sin x) / x` | `1` |
| 416 | `f910a1dd` | `Row` | `lim_(x->0) ln(1 + x)/ sin(x)` | `1` |
| 417 | `05d60906` | `Row` | `lim_(x->1) ln(x) / (x - 1)` | `1` |
| 418 | `a7d7b5ed` | `Row` | `lim_(x->1) ln(x) / (x**a - 1)` | `1 / a (a != 0)` |
| 419 | `550d9ea3` | `Row` | `lim_(x->1) (x**a - 1) / (x**b - 1)` | `a / b (b != 0)` |
| 420 | `0f19a04a` | `Row` | `lim_(x->1) (ln(x) - x + 1) / (x - 1)**2` | `-1 / 2` |
| 421 | `d8970143` | `Row` | `lim_(x->0) (ln(1 + x) - ln(1 - x)) / x` | `2` |
| 422 | `263cc29f` | `Row` | `lim_(x->0) ln((1 + x)/(1 - x)) / x` | `2` |
| 423 | `a7c17622` | `Row` | `lim_(x->0) (ln(1 + x) - sin x) / x**2` | `-1 / 2` |
| 424 | `4981a740` | `Row` | `lim_(x->0+) x**p * ln(x)` | `0 (p > 0)` |
| 425 | `6f07167f` | `Row` | `lim_(x->0+) x**p * \|ln(x)\|**q` | `0 (p > 0, q real)` |
| 426 | `bf509f38` | `Row` | `lim_(x->0+) ln(x)` | `-inf` |
| 427 | `71e848f2` | `Row` | `lim_(x->0+) ln(x) / ln(sin x)` | `1` |
| 428 | `7d44017e` | `Row` | `lim_(x->0+) ln(sin x) / ln(x)` | `1` |
| 429 | `d2e60f55` | `Row` | `lim_(x->0+) ln(x) * ln(1 - x)` | `0` |
| 430 | `cc6190f0` | `Row` | `lim_(x->0+) x * ln(x)**2` | `0` |
| 431 | `56b40d6b` | `Row` | `lim_(x->0+) 1 / (x * ln(x))` | `-inf (x*ln(x) -> 0 through negative values)` |
| 432 | `ed9556f1` | `Row` | `lim_(x->+inf) ln(x)` | `+inf` |
| 433 | `78832b7c` | `Row` | `lim_(x->+inf) (ln(x + 1) - ln(x))` | `0` |
| 434 | `24493972` | `Row` | `lim_(x->+inf) x * (ln(x + 1) - ln(x))` | `1` |
| 435 | `97d2b787` | `Row` | `lim_(x->+inf) ln(x) / ln(x + 1)` | `1` |
| 436 | `e1f60dc8` | `Row` | `lim_(x->+inf) ln(ln(x)) / ln(x)` | `0` |
| 437 | `9f21b566` | `Row` | `lim_(x->+inf) (ln(x))**p / x**q` | `0 (q > 0)` |
| 438 | `28b16518` | `Row` | `lim_(x->+inf) log_a(x) / log_b(x)` | `ln(b) / ln(a) (a, b > 0, != 1)` |
| 439 | `ec4b0e85` | `Row` | `lim_(x->+inf) ln(1 + e**x) / x` | `1` |
| 440 | `1612aaaa` | `Row` | `lim_(x->+inf) (ln(1 + e**x) - x)` | `0` |
| 441 | `871c9df0` | `Row` | `lim_(x->-inf) ln(1 + e**x)` | `0` |
| 442 | `65765bc0` | `Row` | `lim_(x->+inf) x**(1/ln(x))` | `e` |
| 443 | `b6fe4f73` | `Row` | `lim_(x->+inf) (ln(x))**(1/x)` | `1` |
| 444 | `1eef4f60` | `Row` | `lim_(x->+inf) (ln(1 + x**2)) / ln(x)` | `2` |
| 445 | `3844beda` | `Row` | `lim_(x->+inf) ln(x**a + 1) / ln(x)` | `a (a > 0)` |
| | | | **Power-exponential forms (0**0, inf**0, 1**inf)** | |
| 446 | `0a06980b` | `Row` | `lim_(x->0+) x**x` | `1` |
| 447 | `717f653a` | `Row` | `lim_(x->0+) (1/x)**x` | `1` |
| 448 | `4128de18` | `Row` | `lim_(x->0+) x**(1/x)` | `0` |
| 449 | `29f639dc` | `Row` | `lim_(x->0+) x**(sin x)` | `1` |
| 450 | `f13b9cde` | `Row` | `lim_(x->0+) (sin x)**x` | `1` |
| 451 | `d1d03e5e` | `Row` | `lim_(x->0+) (sin x)**(tan x)` | `1` |
| 452 | `e369e292` | `Row` | `lim_(x->0+) (tan x)**(sin x)` | `1` |
| 453 | `7dd89a4e` | `Row` | `lim_(x->0+) x**(x**x)` | `0` |
| 454 | `ae532ef3` | `Row` | `lim_(x->0+) x**(1/ln(x))` | `e` |
| 455 | `15aa94cc` | `Row` | `lim_(x->0+) (x**x)**x` | `1` |
| 456 | `7a8ffca8` | `Row` | `lim_(x->0+) x**(x**2)` | `1` |
| 457 | `d36a2aa4` | `Row` | `lim_(x->0+) (-ln(x))**x` | `1` |
| 458 | `3d50b961` | `Row` | `lim_(x->0+) (1 + x)**(1/x)` | `e` |
| 459 | `9f8ce9fa` | `Row` | `lim_(x->0) (1 + a*x)**(b/x)` | `e**(a*b)` |
| 460 | `7a9a2c86` | `Row` | `lim_(x->0) (1 + sin x)**(1/x)` | `e` |
| 461 | `bcf3e18f` | `Row` | `lim_(x->0) (1 + tan x)**(1/sin x)` | `e` |
| 462 | `6e8165cb` | `Row` | `lim_(x->0) (cos x)**(1/x**2)` | `e**(-1/2)` |
| 463 | `205c52e5` | `Row` | `lim_(x->0) (cos x)**(1/x)` | `1` |
| 464 | `c3303e7d` | `Row` | `lim_(x->0) (cosh x)**(1/x**2)` | `e**(1/2)` |
| 465 | `9707da6e` | `Row` | `lim_(x->0) (sin(x)/x)**(1/x**2)` | `e**(-1/6)` |
| 466 | `689dc0cc` | `Row` | `lim_(x->0) (sin(x)/x)**(3/x**2)` | `e**(-1/2)` |
| 467 | `96c718e8` | `Row` | `lim_(x->0) (x/sin(x))**(1/x**2)` | `e**(1/6)` |
| 468 | `2b127d17` | `Row` | `lim_(x->0) (tan(x)/x)**(1/x**2)` | `e**(1/3)` |
| 469 | `6f6b17cd` | `Row` | `lim_(x->0) ((e**x - 1)/x)**(1/x)` | `sqrt(e)` |
| 470 | `26a34fdd` | `Row` | `lim_(x->0) ((1 + x)/(1 - x))**(1/x)` | `e**2` |
| 471 | `06a8b2ec` | `Row` | `lim_(x->0) ((1 + a*x)/(1 + b*x))**(1/x)` | `e**(a - b)` |
| 472 | `5bc2d706` | `Row` | `lim_(x->0) (e**x + x)**(1/x)` | `e**2` |
| 473 | `9b3bece2` | `Row` | `lim_(x->0) ((a**x + b**x)/2)**(1/x)` | `sqrt(a*b) (a, b > 0)` |
| 474 | `d6e99833` | `Row` | `lim_(x->0) ((a**x + b**x + c**x)/3)**(1/x)` | `(a*b*c)**(1/3) (a, b, c > 0)` |
| 475 | `3a488bb6` | `Row` | `lim_(x->0) (1 + x**2)**(1/x)` | `1` |
| 476 | `70516246` | `Row` | `lim_(x->0) ((1 + x)**(1/x) - e) / x` | `-e / 2` |
| 477 | `4f195589` | `Row` | `lim_(x->+inf) (1 + 1/x)**x` | `e` |
| 478 | `8ff00bbf` | `Row` | `lim_(x->-inf) (1 + 1/x)**x` | `e` |
| 479 | `91b1adf6` | `Row` | `lim_(x->+inf) (1 + a/x)**(b*x)` | `e**(a*b)` |
| 480 | `08b49abb` | `Row` | `lim_(x->+inf) (1 - 1/x)**x` | `1 / e` |
| 481 | `3f7733bd` | `Row` | `lim_(x->+inf) (x/(x + 1))**x` | `1 / e` |
| 482 | `d7270bdc` | `Row` | `lim_(x->+inf) ((x + 1)/(x - 1))**x` | `e**2` |
| 483 | `4bbb7a1e` | `Row` | `lim_(x->+inf) (1 + 1/x)**(x**2)` | `+inf` |
| 484 | `3ed5dd83` | `Row` | `lim_(x->+inf) (1 + 1/x**2)**x` | `1` |
| 485 | `d693ac59` | `Row` | `lim_(x->+inf) ((x**2 + 1)/(x**2 - 1))**(x**2)` | `e**2` |
| 486 | `3fbd5084` | `Row` | `lim_(x->+inf) (cos(1/x))**(x**2)` | `e**(-1/2)` |
| 487 | `94b57820` | `Row` | `lim_(x->+inf) (1 + sin(1/x))**x` | `e` |
| 488 | `173e3ef0` | `Row` | `lim_(x->+inf) (x**(1/x) - 1) * x / ln(x)` | `1` |
| 489 | `27fce1a7` | `Row` | `lim_(x->+inf) (e**x + 1)**(1/x)` | `e` |
| 490 | `889758d1` | `Row` | `lim_(x->-inf) (e**x + 1)**(1/x)` | `1` |
| 491 | `179eef8e` | `Row` | `lim_(x->+inf) (x**a + 1)**(1/ln(x))` | `e**a (a > 0)` |
| 492 | `ec960c8f` | `Row` | `lim_(x->+inf) x**(1/x)` | `1` |
| 493 | `351d3b26` | `Row` | `lim_(x->+inf) (a**x + b**x)**(1/x)` | `max(a, b) (a, b > 0)` |
| 494 | `8c9ef460` | `Row` | `lim_(x->-inf) (a**x + b**x)**(1/x)` | `min(a, b) (a, b > 0)` |
| 495 | `6da3d855` | `Row` | `lim_(x->+inf) (x + 1)**(1/ln(x))` | `e` |


#### P04.C04 Standard Limits (Trigonometric and Inverse Trigonometric)  (leaves 496..591, 96 leaves)

| ord | key | kind | expression | limit (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Sine, tangent, and secant-type limits at 0** | |
| 496 | `93c96033` | `Row` | `lim_(x->0) sin(a*x) / x` | `a` |
| 497 | `d5e298c8` | `Row` | `lim_(x->0) sin(a*x) / sin(b*x)` | `a / b (b != 0)` |
| 498 | `a8df89fe` | `Row` | `lim_(x->0) tan(a*x) / tan(b*x)` | `a / b (b != 0)` |
| 499 | `9982419b` | `Row` | `lim_(x->0) sin(a*x) / tan(b*x)` | `a / b (b != 0)` |
| 500 | `91eda22e` | `Row` | `lim_(x->0) (x - sin x) / x**3` | `1 / 6` |
| 501 | `c6561acb` | `Row` | `lim_(x->0) (tan x - x) / x**3` | `1 / 3` |
| 502 | `5581a892` | `Row` | `lim_(x->0) (x - sin x) / (x - tan x)` | `-1 / 2` |
| 503 | `9b201285` | `Row` | `lim_(x->0) (sin x - x cos x) / x**3` | `1 / 3` |
| 504 | `e21fcd05` | `Row` | `lim_(x->0) (tan x - sin x) / x**3` | `1 / 2` |
| 505 | `9a0268de` | `Row` | `lim_(x->0) (tan x - sin x) / sin(x)**3` | `1 / 2` |
| 506 | `4f5b6ed6` | `Row` | `lim_(x->0) (sin(tan x) - tan(sin x)) / x**7` | `1 / 30` |
| 507 | `5a7b615f` | `Row` | `lim_(x->0+) (x - sin x) / x**5` | `+inf (x - sin x ~ x**3/6; the two-sided limit DNE: -inf from the left)` |
| 508 | `39b31f09` | `Row` | `lim_(x->0) (sin x - x + x**3/6) / x**5` | `1 / 120` |
| 509 | `4ab640e1` | `Row` | `lim_(x->0) (tan x - x - x**3/3) / x**5` | `2 / 15` |
| 510 | `ddcf46a6` | `Row` | `lim_(x->0) x / sin(x)` | `1` |
| 511 | `144a7019` | `Row` | `lim_(x->0) x * cot(x)` | `1` |
| 512 | `42064651` | `Row` | `lim_(x->0) (1 - x * cot(x)) / x**2` | `1 / 3` |
| 513 | `1a6804ea` | `Row` | `lim_(x->0) x * csc(x)` | `1` |
| 514 | `7a099fe2` | `Row` | `lim_(x->0) sin(x**2) / x` | `0` |
| 515 | `c8cbf414` | `Row` | `lim_(x->0) sin(x**2) / (1 - cos x)` | `2` |
| 516 | `3c584e1e` | `Row` | `lim_(x->0) sin(sin x) / x` | `1` |
| 517 | `90604d23` | `Row` | `lim_(x->0) sin(pi*x) / x` | `pi` |
| 518 | `89dd33e9` | `Row` | `lim_(x->1) sin(pi*x) / (1 - x)` | `pi` |
| 519 | `47bedabb` | `Row` | `lim_(x->0+) sin(x) / sqrt(1 - cos x)` | `sqrt(2)` |
| 520 | `a9d37945` | `Row` | `lim_(x->0-) sin(x) / sqrt(1 - cos x)` | `-sqrt(2)` |
| 521 | `eedfc938` | `Row` | `lim_(x->0) sin(x) / \|x\|` | `DNE (left -1, right +1)` |
| 522 | `58a6cba6` | `Row` | `lim_(x->0) (sin x)**2 / x**2` | `1` |
| | | | **Cosine limits at 0** | |
| 523 | `c8ee1f9b` | `Row` | `lim_(x->0) (1 - cos x) / x**2` | `1 / 2` |
| 524 | `d124cb12` | `Row` | `lim_(x->0) (1 - cos(a*x)) / (1 - cos(b*x))` | `a**2 / b**2 (b != 0)` |
| 525 | `b8765a5a` | `Row` | `lim_(x->0) (cos(a*x) - cos(b*x)) / x**2` | `(b**2 - a**2) / 2` |
| 526 | `8df203db` | `Row` | `lim_(x->0) (1 - cos x) / x` | `0` |
| 527 | `2cd11418` | `Row` | `lim_(x->0) (1 - cos x) / sin(x)` | `0` |
| 528 | `6826f507` | `Row` | `lim_(x->0) (1 - cos x) / tan(x)**2` | `1 / 2` |
| 529 | `ee31f0f5` | `Row` | `lim_(x->0) (cos x - 1 + x**2/2) / x**4` | `1 / 24` |
| 530 | `d8ec45f0` | `Row` | `lim_(x->0) (cos x - e**(-x**2/2)) / x**4` | `-1 / 12` |
| 531 | `0ef1118c` | `Row` | `lim_(x->0) (1 - cos(x) * cos(2*x)) / x**2` | `5 / 2` |
| 532 | `408aa161` | `Row` | `lim_(x->0) (1 - cos(x) * cos(2*x) * cos(3*x)) / x**2` | `7` |
| 533 | `f931dfee` | `Row` | `lim_(x->0) (1 - cos(x)**n) / x**2` | `n / 2 (n a positive integer)` |
| 534 | `eb61dd84` | `Row` | `lim_(x->0) (1 - sqrt(cos x)) / x**2` | `1 / 4` |
| 535 | `3c963745` | `Row` | `lim_(x->0) (1 - cos(x)**(1/n)) / x**2` | `1 / (2*n) (n > 0)` |
| 536 | `2541efaf` | `Row` | `lim_(x->0) (cos(x) - cos(3*x)) / (1 - cos(2*x))` | `2` |
| 537 | `33b67b95` | `Row` | `lim_(x->0) (1 - cos(1 - cos x)) / x**4` | `1 / 8` |
| | | | **Shifted-point trigonometric limits** | |
| 538 | `afd6d530` | `Row` | `lim_(x->a) (sin x - sin a) / (x - a)` | `cos(a)` |
| 539 | `58de5f6a` | `Row` | `lim_(x->a) (cos x - cos a) / (x - a)` | `-sin(a)` |
| 540 | `92262382` | `Row` | `lim_(x->a) (tan x - tan a) / (x - a)` | `sec(a)**2 (cos a != 0)` |
| 541 | `094feb95` | `Row` | `lim_(h->0) (sin(x + h) - sin(x - h)) / h` | `2*cos(x)` |
| 542 | `6a4ffba5` | `Row` | `lim_(h->0) (sin(x + h) - 2*sin(x) + sin(x - h)) / h**2` | `-sin(x)` |
| 543 | `970e0b00` | `Row` | `lim_(x->pi/2) (pi/2 - x) * tan(x)` | `1` |
| 544 | `aba732d7` | `Row` | `lim_(x->pi/2) cos(x) / (pi/2 - x)` | `1` |
| 545 | `71587d4e` | `Row` | `lim_(x->pi/2) (1 - sin x) / (pi/2 - x)**2` | `1 / 2` |
| 546 | `44b1652c` | `Row` | `lim_(x->pi/2) (sec x - tan x)` | `0` |
| 547 | `f9915a37` | `Row` | `lim_(x->pi/2-) tan(x)` | `+inf` |
| 548 | `0b3cea0d` | `Row` | `lim_(x->pi/2+) tan(x)` | `-inf` |
| 549 | `5952b784` | `Row` | `lim_(x->pi) sin(x) / (pi - x)` | `1` |
| 550 | `c0116083` | `Row` | `lim_(x->pi) (1 + cos x) / (pi - x)**2` | `1 / 2` |
| 551 | `6227edea` | `Row` | `lim_(x->pi/4) (sin x - cos x) / (x - pi/4)` | `sqrt(2)` |
| 552 | `2b8181ed` | `Row` | `lim_(x->pi/4) (tan x - 1) / (x - pi/4)` | `2` |
| 553 | `b930f1aa` | `Row` | `lim_(x->pi/4) (sqrt(2)*cos x - 1) / (1 - tan x)` | `1 / 2` |
| 554 | `2a070ed9` | `Row` | `lim_(x->pi/6) (2*sin x - 1) / (6*x - pi)` | `sqrt(3) / 6` |
| 555 | `aeea6b52` | `Row` | `lim_(x->pi/3) (1 - 2*cos x) / (pi - 3*x)` | `-sqrt(3) / 3` |
| 556 | `489ccf72` | `Row` | `lim_(x->0) tan(pi/4 + x)**(1/x)` | `e**2` |
| | | | **Trigonometric limits at infinity and for sequences** | |
| 557 | `29a0a1b2` | `Row` | `lim_(x->+inf) sin(x) / x` | `0` |
| 558 | `60ba91c7` | `Row` | `lim_(x->+inf) x * sin(1/x)` | `1` |
| 559 | `e7e197d5` | `Row` | `lim_(x->+inf) x**2 * sin(1/x)` | `+inf` |
| 560 | `3d8e4ee9` | `Row` | `lim_(x->+inf) x * (1 - cos(1/x))` | `0` |
| 561 | `fc621dcb` | `Row` | `lim_(x->+inf) x**2 * (1 - cos(1/x))` | `1 / 2` |
| 562 | `bf1ac034` | `Row` | `lim_(x->+inf) x * tan(1/x)` | `1` |
| 563 | `b4264f10` | `Row` | `lim_(x->+inf) (sin(x) + cos(x)) / x` | `0` |
| 564 | `11f46e66` | `Row` | `lim_(x->+inf) cos(1/x)` | `1` |
| 565 | `77c7fec7` | `Row` | `lim_(x->+inf) sin(sqrt(x + 1)) - sin(sqrt(x))` | `0` |
| 566 | `7e33cf89` | `Row` | `lim_(x->+inf) cos(sqrt(x + 1)) - cos(sqrt(x))` | `0` |
| 567 | `c6bad0a9` | `Row` | `lim_(x->+inf) (1/x) * integral(0..x) sin(t)**2 dt` | `1 / 2` |
| | | | **Inverse trigonometric limits** | |
| 568 | `f535b893` | `Row` | `lim_(x->0) asin(x) / x` | `1` |
| 569 | `081d9177` | `Row` | `lim_(x->0) acos(x)` | `pi / 2` |
| 570 | `3355d504` | `Row` | `lim_(x->0) atan(a*x) / (b*x)` | `a / b (b != 0)` |
| 571 | `f889a5df` | `Row` | `lim_(x->0) (asin x - x) / x**3` | `1 / 6` |
| 572 | `af38fdac` | `Row` | `lim_(x->0) (x - atan x) / x**3` | `1 / 3` |
| 573 | `177dae76` | `Row` | `lim_(x->0) (atan x - x + x**3/3) / x**5` | `1 / 5` |
| 574 | `7d73fb6d` | `Row` | `lim_(x->0) (asin x - atan x) / x**3` | `1 / 2` |
| 575 | `7cd32ec9` | `Row` | `lim_(x->0) (asin x - sin x) / x**3` | `1 / 3` |
| 576 | `0a6fc5c9` | `Row` | `lim_(x->0) (tan x - atan x) / x**3` | `2 / 3` |
| 577 | `6b69fa96` | `Row` | `lim_(x->0) asin(x) / atan(x)` | `1` |
| 578 | `2bbad6fd` | `Row` | `lim_(x->0) atan(x) / sin(x)` | `1` |
| 579 | `128ec86e` | `Row` | `lim_(x->1-) acos(x) / sqrt(2 * (1 - x))` | `1` |
| 580 | `6fd289c4` | `Row` | `lim_(x->-1+) acos(x)` | `pi` |
| 581 | `4c44cef8` | `Row` | `lim_(x->1-) asin(x)` | `pi / 2` |
| 582 | `d783a1d8` | `Row` | `lim_(x->0+) atan(1/x)` | `pi / 2` |
| 583 | `f5926bc2` | `Row` | `lim_(x->0-) atan(1/x)` | `-pi / 2` |
| 584 | `cc61131f` | `Row` | `lim_(x->0) atan(1/x)` | `DNE (left -pi/2, right +pi/2)` |
| 585 | `ec03f3a2` | `Row` | `lim_(x->+inf) x * (pi/2 - atan x)` | `1` |
| 586 | `7c371d43` | `Row` | `lim_(x->+-inf) atan(x) / x` | `0` |
| 587 | `b29fe8ac` | `Row` | `lim_(x->+inf) (atan(x + 1) - atan(x))` | `0` |
| 588 | `ca395cec` | `Row` | `lim_(x->+inf) x**2 * (atan(x + 1) - atan(x))` | `1` |
| 589 | `ab09145a` | `Row` | `lim_(x->+inf) acot(x)` | `0` |
| 590 | `8e9ee82b` | `Row` | `lim_(x->+inf) asec(x)` | `pi / 2` |
| 591 | `a9b02f61` | `Row` | `lim_(x->+inf) acsc(x)` | `0` |


#### P04.C05 Standard Limits (Hyperbolic, Inverse Hyperbolic, and Growth Hierarchy)  (leaves 592..655, 64 leaves)

| ord | key | kind | expression | limit (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Hyperbolic limits** | |
| 592 | `a4b85fb9` | `Row` | `lim_(x->0) tanh(x) / x` | `1` |
| 593 | `d6fdeb60` | `Row` | `lim_(x->0) (sinh x - x) / x**3` | `1 / 6` |
| 594 | `40137e8d` | `Row` | `lim_(x->0) (x - tanh x) / x**3` | `1 / 3` |
| 595 | `b9dbbf5f` | `Row` | `lim_(x->0) (cosh x - cos x) / x**2` | `1` |
| 596 | `596144ac` | `Row` | `lim_(x->0) (sinh x - sin x) / x**3` | `1 / 3` |
| 597 | `12933c94` | `Row` | `lim_(x->0) (cosh(a*x) - 1) / (cosh(b*x) - 1)` | `a**2 / b**2 (b != 0)` |
| 598 | `9360359d` | `Row` | `lim_(x->0) (cosh x - 1 - x**2/2) / x**4` | `1 / 24` |
| 599 | `0a0c755d` | `Row` | `lim_(x->0) x * coth(x)` | `1` |
| 600 | `bbec4648` | `Row` | `lim_(x->0+) coth(x)` | `+inf` |
| 601 | `6102ba82` | `Row` | `lim_(x->0-) coth(x)` | `-inf` |
| 602 | `6ddd5daf` | `Row` | `lim_(x->+inf) sinh(x) / e**x` | `1 / 2` |
| 603 | `095d16f0` | `Row` | `lim_(x->+inf) cosh(x) / e**x` | `1 / 2` |
| 604 | `d7d83a26` | `Row` | `lim_(x->+inf) cosh(x) / sinh(x)` | `1` |
| 605 | `51317ee4` | `Row` | `lim_(x->+-inf) coth(x)` | `+-1` |
| 606 | `6fc017a6` | `Row` | `lim_(x->+inf) sech(x)` | `0` |
| 607 | `01016f38` | `Row` | `lim_(x->+inf) e**(2*x) * (1 - tanh x)` | `2` |
| 608 | `bcf8f89d` | `Row` | `lim_(x->+inf) (cosh x)**(1/x)` | `e` |
| 609 | `f406ab5c` | `Row` | `lim_(x->+inf) (sinh x)**(1/x)` | `e` |
| 610 | `03ca46bc` | `Row` | `lim_(x->+inf) (ln(cosh x) - x)` | `-ln(2)` |
| 611 | `8b871ccd` | `Row` | `lim_(x->+inf) (ln(2 * sinh x) - x)` | `0` |
| 612 | `18ae0237` | `Row` | `lim_(x->+inf) (cosh(x) - sinh(x))` | `0` |
| 613 | `53fb7dd2` | `Row` | `lim_(x->+inf) (cosh(x + a) / cosh(x))` | `e**a` |
| | | | **Inverse hyperbolic limits** | |
| 614 | `e3de945d` | `Row` | `lim_(x->0) asinh(x) / x` | `1` |
| 615 | `e802d464` | `Row` | `lim_(x->0) atanh(x) / x` | `1` |
| 616 | `0e20913b` | `Row` | `lim_(x->0) (x - asinh x) / x**3` | `1 / 6` |
| 617 | `ac262fc4` | `Row` | `lim_(x->0) (atanh x - x) / x**3` | `1 / 3` |
| 618 | `37c0164f` | `Row` | `lim_(x->1-) atanh(x)` | `+inf` |
| 619 | `9000eaae` | `Row` | `lim_(x->1-) atanh(x) / ln(1/(1 - x))` | `1 / 2` |
| 620 | `2de28868` | `Row` | `lim_(x->1+) acosh(x) / sqrt(2*(x - 1))` | `1` |
| 621 | `9394578a` | `Row` | `lim_(x->+inf) asinh(x) / ln(x)` | `1` |
| 622 | `be8a87f7` | `Row` | `lim_(x->+inf) (asinh(x) - ln(2*x))` | `0` |
| 623 | `e23dc0e4` | `Row` | `lim_(x->+inf) (acosh(x) - ln(2*x))` | `0` |
| 624 | `1f0c7d6b` | `Row` | `lim_(x->-inf) (asinh(x) + ln(2*\|x\|))` | `0` |
| 625 | `141bc78c` | `Row` | `lim_(x->+inf) acoth(x)` | `0` |
| 626 | `7abafa2f` | `Row` | `lim_(x->0+) asech(x) - ln(2/x)` | `0` |
| 627 | `524d5449` | `Row` | `lim_(x->0+) acsch(x) - ln(2/x)` | `0` |
| | | | **Growth-rate hierarchy (x -> +inf, a, b, c > 0, d > 1)** | |
| 628 | `e7e891a8` | `Row` | `lim (ln x)**a / x**b` | `0` |
| 629 | `305db484` | `Row` | `lim x**b / (ln x)**a` | `+inf` |
| 630 | `b8dff1c7` | `Row` | `lim x**a / d**x` | `0` |
| 631 | `0a227455` | `Row` | `lim d**x / x**a` | `+inf` |
| 632 | `3eb97e08` | `Row` | `lim d**x / x! (x integer)` | `0` |
| 633 | `9ebe0f9b` | `Row` | `lim x! / x**x` | `0` |
| 634 | `0468a4fc` | `Row` | `lim x**x / e**(x**2)` | `0` |
| 635 | `7d34f573` | `Row` | `lim e**(c*x) / e**(x**2)` | `0` |
| 636 | `55fa78b5` | `Row` | `lim e**(x**2) / e**(e**x)` | `0` |
| 637 | `e4334c49` | `Row` | `lim x / ln(x)` | `+inf` |
| 638 | `17f02875` | `Row` | `lim ln(ln x) / (ln x)**a` | `0` |
| 639 | `279b0dbe` | `Row` | `lim ln(x) / ln(ln x)` | `+inf` |
| 640 | `733ad916` | `Row` | `lim x**(ln x) / e**(x**a)` | `0` |
| 641 | `1e988e3c` | `Row` | `lim x**(ln x) / x**c` | `+inf` |
| 642 | `ab98fcf9` | `Row` | `lim (ln x)**(ln x) / x**c` | `+inf` |
| 643 | `3d8968d4` | `Row` | `lim e**(sqrt(ln x)) / x**a` | `0` |
| 644 | `571f88fb` | `Row` | `lim e**(sqrt(ln x)) / (ln x)**a` | `+inf` |
| 645 | `e0e5126e` | `Row` | `lim e**(sqrt(x)) / x**a` | `+inf` |
| 646 | `f9fba1ee` | `Row` | `lim e**(sqrt(x)) / e**(c*x)` | `0` |
| 647 | `dd22806a` | `Row` | `lim 2**(2**n) / 3**n` | `+inf` |
| 648 | `26156d1a` | `Row` | `lim x**x / d**x` | `+inf` |
| 649 | `dc801f4c` | `Row` | `lim (x + 1)! / x! / x` | `1` |
| 650 | `400a6dad` | `Row` | `lim log_2(x)**2 / sqrt(x)` | `0` |
| 651 | `4e1a1a6c` | `Row` | `lim sqrt(ln x) / ln(ln x)` | `+inf` |
| 652 | `0fe49019` | `Row` | `lim (ln x)**a * x**(-b)` | `0` |
| 653 | `84b2bc9a` | `Row` | `lim x * e**(-x)` | `0` |
| 654 | `ede3d6c9` | `Row` | `lim x**2 * e**(-sqrt(x))` | `0` |
| 655 | `58d68961` | `Row` | `lim ln(x**a + 1) / ln(x**b + 1)` | `a / b` |


#### P04.C06 Standard Limits (Stirling, Harmonic, Gamma_E, Wallis, and Product Forms)  (leaves 656..723, 68 leaves)

| ord | key | kind | expression | limit (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Stirling and factorial asymptotics** | |
| 656 | `7fb8bfe1` | `Row` | `lim n! / (sqrt(2*pi*n) * (n/e)**n)` | `1` |
| 657 | `1ceb20ff` | `Row` | `lim (ln(n!) - n*ln(n) + n - (1/2)*ln(2*pi*n))` | `0` |
| 658 | `6a7795eb` | `Row` | `lim n * (ln(n!) - n*ln(n) + n - (1/2)*ln(2*pi*n))` | `1 / 12` |
| 659 | `a8c2e7df` | `Row` | `lim (n**n * e**(-n) * sqrt(2*pi*n)) / n!` | `1` |
| 660 | `f74cf8fb` | `Row` | `lim_(x->+inf) Gamma(x + 1) / (sqrt(2*pi*x) * (x/e)**x)` | `1` |
| 661 | `82bae114` | `Row` | `lim_(x->+inf) ln(Gamma(x)) / (x * ln(x))` | `1` |
| 662 | `ac5ddf17` | `Row` | `lim_(x->+inf) Gamma(x + a) / (Gamma(x) * x**a)` | `1 (a real)` |
| 663 | `22753436` | `Row` | `lim_(x->+inf) Gamma(x + 1/2) / (Gamma(x) * sqrt(x))` | `1` |
| 664 | `28dd0220` | `Row` | `lim binomial(2n, n) * sqrt(pi*n) / 4**n` | `1` |
| 665 | `13afbf9c` | `Row` | `lim binomial(2n, n) / 4**n` | `0 (but sqrt(n) * binomial(2n, n)/4**n -> 1/sqrt(pi))` |
| 666 | `cc194269` | `Row` | `lim (2n)! / (2**(2n) * (n!)**2 * sqrt(n))` | `1 / sqrt(pi)` |
| 667 | `1254fe5a` | `Row` | `lim (2**(2n) * (n!)**2) / ((2n)! * sqrt(n))` | `sqrt(pi)` |
| 668 | `1e40e02b` | `Row` | `lim (2n - 1)!! / (2n)!! * sqrt(n)` | `1 / sqrt(pi)` |
| 669 | `6e72cc76` | `Row` | `lim ((2n)!! / (2n - 1)!!)**2 / n` | `pi` |
| 670 | `04a40889` | `Row` | `lim (2n)!! / (2n + 1)!! * sqrt(n)` | `sqrt(pi) / 2` |
| 671 | `4931059c` | `Row` | `lim binomial(n, k) / n**k` | `1 / k! (k fixed)` |
| 672 | `648b42b2` | `Row` | `lim binomial(n + k, k) / n**k` | `1 / k! (k fixed)` |
| 673 | `fab901d2` | `Row` | `lim binomial(n, n/2) * sqrt(n) / 2**n` | `sqrt(2/pi) (n even)` |
| 674 | `57e28fc7` | `Row` | `lim n!/(n**(n + 1/2) * e**(-n))` | `sqrt(2*pi)` |
| | | | **Wallis product forms** | |
| 675 | `e1a82dde` | `Row` | `lim prod_(k=1..n) (4*k**2) / (4*k**2 - 1)` | `pi / 2` |
| 676 | `2812b471` | `Row` | `lim prod_(k=1..n) (2k)(2k)/((2k - 1)(2k + 1))` | `pi / 2` |
| 677 | `dfc8d2d0` | `Row` | `lim_(n->inf) integral(0..pi/2) sin(x)**(2n) dx / integral(0..pi/2) sin(x)**(2n+1) dx` | `1 (basis of the Wallis product)` |
| 678 | `c662cfec` | `Row` | `lim sqrt(n) * integral(0..pi/2) sin(x)**n dx` | `sqrt(pi/2)` |
| 679 | `42ac54af` | `Row` | `lim sqrt(n) * integral(0..1) (1 - x**2)**n dx` | `sqrt(pi) / 2` |
| 680 | `b41431cf` | `Row` | `lim sqrt(n) * integral(0..1) (1 + x**2)**(-n) dx` | `sqrt(pi) / 2` |
| | | | **Harmonic numbers and Euler's constant** | |
| 681 | `ac7c3ee1` | `Row` | `lim (H_n - ln(n))` | `gamma_E = 0.5772156649...` |
| 682 | `ff300e72` | `Row` | `lim H_n / ln(n)` | `1` |
| 683 | `b5f50a39` | `Row` | `lim n * (H_n - ln(n) - gamma_E)` | `1 / 2` |
| 684 | `38c01db0` | `Row` | `lim (H_(2n) - H_n)` | `ln(2)` |
| 685 | `7b2927de` | `Row` | `lim sum_(k=1..n) 1/(n + k)` | `ln(2)` |
| 686 | `e2e2a3cd` | `Row` | `lim sum_(k=n+1..n**2) 1/k - ln(n)` | `0` |
| 687 | `72de5b0f` | `Row` | `lim sum_(k=1..n) n / (n**2 + k**2)` | `pi / 4` |
| 688 | `444c3600` | `Row` | `lim sum_(k=1..n) k / (n**2 + k**2)` | `ln(2) / 2` |
| 689 | `dde910b0` | `Row` | `lim sum_(k=1..n) 1 / sqrt(n**2 + k)` | `1` |
| 690 | `010f8cd9` | `Row` | `lim sum_(k=1..n) k / n**2` | `1 / 2` |
| 691 | `6f3d21d4` | `Row` | `lim sum_(k=1..n) k**a / n**(a + 1)` | `1 / (a + 1) (a > -1)` |
| 692 | `af389ac8` | `Row` | `lim sum_(k=1..n) sin(k*pi/n) / n` | `2 / pi` |
| 693 | `85a3f29b` | `Row` | `lim sum_(k=1..n) 1 / (k * (k + 1))` | `1` |
| 694 | `70ff52fc` | `Row` | `lim sum_(k=1..n) 1 / (k * (k + 1) * (k + 2))` | `1 / 4` |
| 695 | `f895cfea` | `Row` | `lim sum_(k=1..n) 1 / k**2` | `pi**2 / 6` |
| 696 | `b570ed4a` | `Row` | `lim sum_(k=1..n) (-1)**(k-1) / k` | `ln(2)` |
| 697 | `6a15cd73` | `Row` | `lim (sum_(k=1..n) 1/(2*k - 1) - (1/2)*ln(n))` | `ln(2) + gamma_E / 2` |
| 698 | `516607eb` | `Row` | `lim (sum_(k=1..n) ln(k) / k - (ln n)**2 / 2)` | `gamma_1 = -0.0728158... (first Stieltjes constant)` |
| 699 | `92bfb1dd` | `Row` | `lim_(s->1+) (zeta(s) - 1/(s - 1))` | `gamma_E` |
| 700 | `4bce1a44` | `Row` | `lim_(s->1) (s - 1) * zeta(s)` | `1` |
| 701 | `9015b9c9` | `Row` | `lim_(x->0) (psi(x) + 1/x)` | `-gamma_E (psi = digamma)` |
| 702 | `f97db416` | `Row` | `lim_(x->+inf) (psi(x) - ln(x))` | `0` |
| 703 | `4c75daf2` | `Row` | `lim_(x->+inf) x * psi'(x)` | `1` |
| 704 | `3cc9fff0` | `Row` | `lim_(x->+inf) (ln(x) - psi(x)) * x` | `1 / 2` |
| | | | **Infinite products** | |
| 705 | `a8dd20ab` | `Row` | `lim prod_(k=1..n) (1 + 1/k**2)` | `sinh(pi) / pi = 3.676078...` |
| 706 | `668f52ec` | `Row` | `lim prod_(k=2..n) (1 - 1/k**2)` | `1 / 2` |
| 707 | `61da47f4` | `Row` | `lim prod_(k=1..n) (1 - 1/(4*k**2))` | `2 / pi` |
| 708 | `00d3a2e4` | `Row` | `lim prod_(k=1..n) (1 - x**2/(k**2 * pi**2))` | `sin(x) / x` |
| 709 | `9d2b7aa3` | `Row` | `lim prod_(k=1..n) cos(x / 2**k)` | `sin(x) / x (x != 0)` |
| 710 | `efddd40d` | `Row` | `lim prod_(k=0..n) (1 + x**(2**k))` | `1 / (1 - x) (\|x\| < 1)` |
| 711 | `8e699e5c` | `Row` | `lim prod_(k=2..n) (1 - 1/k)` | `0 (equals 1/n)` |
| 712 | `608426c5` | `Row` | `lim prod_(k=1..n) (1 + 1/k)` | `+inf (equals n + 1)` |
| 713 | `158255b3` | `Row` | `lim prod_(k=2..n) (k**3 - 1) / (k**3 + 1)` | `2 / 3` |
| 714 | `6ae45556` | `Row` | `lim prod_(k=1..n) (1 + k/n**2)` | `e**(1/2)` |
| 715 | `114bdad1` | `Row` | `lim prod_(k=1..n) (1 + k**2/n**3)` | `e**(1/3)` |
| 716 | `a52d182d` | `Row` | `lim (prod_(k=1..n) (n + k))**(1/n) / n` | `4 / e` |
| 717 | `b9ee8c64` | `Row` | `lim (prod_(k=1..n) (1 + k/n))**(1/n)` | `4 / e` |
| 718 | `8009e841` | `Row` | `lim (prod_(k=1..n) k**k)**(1/n**2) / sqrt(n)` | `e**(-1/4)` |
| 719 | `131d91d6` | `Row` | `lim_(n->inf) prod_(p <= n, p prime) (1 - 1/p) * ln(n)` | `e**(-gamma_E) (Mertens' third theorem)` |
| 720 | `f32a9ccc` | `Row` | `lim_(n->inf) (sum_(p <= n, p prime) 1/p - ln(ln(n)))` | `M = 0.2614972... (Meissel-Mertens constant)` |
| 721 | `09c0cd42` | `Row` | `lim_(x->+inf) pi(x) * ln(x) / x` | `1 (prime number theorem)` |
| 722 | `e42775e3` | `Row` | `lim_(n->inf) p_n / (n * ln(n))` | `1 (p_n = nth prime)` |
| 723 | `d2de4328` | `Row` | `lim_(x->+inf) (1/x) * sum_(n <= x) mu(n)` | `0 (equivalent to the prime number theorem)` |


#### P04.C07 Standard Limits (Gamma, Beta, Zeta, Error Function, Bessel, Airy, Lambert W, Elliptic)  (leaves 724..811, 88 leaves)

| ord | key | kind | expression | limit (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Gamma and Beta function limits** | |
| 724 | `bd544c9d` | `Row` | `lim_(x->0+) x * Gamma(x)` | `1` |
| 725 | `d2ea2ba3` | `Row` | `lim_(x->0+) Gamma(x)` | `+inf` |
| 726 | `16d5d415` | `Row` | `lim_(x->0-) Gamma(x)` | `-inf` |
| 727 | `c419fcdf` | `Row` | `lim_(x->-n) (x + n) * Gamma(x)` | `(-1)**n / n! (n = 0, 1, 2, ...)` |
| 728 | `f56dec1c` | `Row` | `lim_(x->+inf) Gamma(x)` | `+inf` |
| 729 | `ab18c4e6` | `Row` | `lim_(x->+inf) Gamma(x + 1) / Gamma(x) / x` | `1` |
| 730 | `517a5877` | `Row` | `lim_(x->0+) (Gamma(x) - 1/x)` | `-gamma_E` |
| 731 | `4c49c1d4` | `Row` | `lim_(x->0) (Gamma(1 + x) - 1) / x` | `-gamma_E` |
| 732 | `41442222` | `Row` | `lim_(x->0) (Gamma(1 + x) * Gamma(1 - x) - 1) / x**2` | `pi**2 / 6` |
| 733 | `eee164f6` | `Row` | `lim_(x->0) Gamma(1 + x) * Gamma(1 - x)` | `1` |
| 734 | `7fa61a4b` | `Row` | `lim_(x->1) Gamma(x)` | `1` |
| 735 | `01683ca0` | `Row` | `lim_(x->+inf) Gamma(x + a) / Gamma(x + b) / x**(a - b)` | `1` |
| 736 | `97c28667` | `Row` | `lim_(x->+inf) B(x, y) * x**y / Gamma(y)` | `1 (y > 0 fixed)` |
| 737 | `48ed37f9` | `Row` | `lim_(x->0+) x * B(x, y)` | `1 (y > 0)` |
| 738 | `a3e1cf9d` | `Row` | `lim_(x->+inf) binomial(x, k) / x**k * k!` | `1 (k fixed)` |
| 739 | `c6655f94` | `Row` | `lim_(n->inf) n**x * B(n, x)` | `Gamma(x) (x > 0)` |
| 740 | `ac764669` | `Row` | `lim_(n->inf) n! * n**x / (x * (x + 1) * ... * (x + n))` | `Gamma(x) (Gauss product, x not 0, -1, -2, ...)` |
| 741 | `c7f347bd` | `Row` | `lim_(n->inf) (1 - t/n)**n for t < n integrated: integral(0..n) (1 - t/n)**n * t**(x-1) dt` | `Gamma(x) (Re x > 0)` |
| 742 | `e30ee5cc` | `Row` | `lim_(x->+inf) ln(Gamma(x + 1)) - x*ln(x) + x` | `+inf (grows like (1/2) * ln(2*pi*x))` |
| | | | **Riemann zeta, eta, and L-functions** | |
| 743 | `a8888a9b` | `Row` | `lim_(s->1+) zeta(s)` | `+inf` |
| 744 | `4bce1a44` | `Row` | `lim_(s->1) (s - 1) * zeta(s)` | `1` |
| 745 | `f0d80a8f` | `Row` | `lim_(s->+inf) zeta(s)` | `1` |
| 746 | `07ed283d` | `Row` | `lim_(s->+inf) 2**s * (zeta(s) - 1)` | `1` |
| 747 | `e5b52ab5` | `Row` | `lim_(sigma->+inf) zeta(sigma + i*t)` | `1 (uniformly in t)` |
| 748 | `0f1d6eca` | `Row` | `lim_(s->1) eta(s)` | `ln(2) (eta = Dirichlet eta, eta(s) = (1 - 2**(1 - s)) * zeta(s))` |
| 749 | `492747ff` | `Row` | `lim_(s->1) (1 - 2**(1 - s)) * zeta(s)` | `ln(2)` |
| 750 | `323d82cf` | `Row` | `lim_(s->+inf) eta(s)` | `1` |
| 751 | `87ed0210` | `Row` | `lim_(s->1+) (s - 1) * L(s, chi_0)` | `phi(q) / q (chi_0 principal character mod q)` |
| 752 | `6e2c9e2d` | `Row` | `lim_(s->1) L(s, chi_4)` | `pi / 4 (chi_4 non-principal mod 4)` |
| 753 | `331aa6a1` | `Row` | `lim_(s->1+) (s - 1) * sum_(n >= 1) 1/n**s` | `1` |
| 754 | `90880a2f` | `Row` | `lim_(x->+inf) (sum_(n=1..x) 1/n**s - x**(1-s)/(1 - s))` | `zeta(s) (s > 0, s != 1)` |
| | | | **Error function and relatives** | |
| 755 | `a51066b5` | `Row` | `lim_(x->+-inf) erf(x)` | `+-1` |
| 756 | `8a1a388b` | `Row` | `lim_(x->0) erf(x) / x` | `2 / sqrt(pi)` |
| 757 | `a49886ad` | `Row` | `lim_(x->+inf) x * e**(x**2) * erfc(x)` | `1 / sqrt(pi)` |
| 758 | `7b6da4fa` | `Row` | `lim_(x->+inf) erfc(x) / (e**(-x**2) / (x*sqrt(pi)))` | `1` |
| 759 | `04fa7418` | `Row` | `lim_(x->+inf) (1 - Phi(x)) / (phi(x) / x)` | `1 (Mills ratio; Phi, phi standard normal cdf, pdf)` |
| 760 | `ebe14785` | `Row` | `lim_(x->+inf) 2 * x * D(x)` | `1 (D = Dawson function, D(x) ~ 1/(2*x))` |
| 761 | `e947b932` | `Row` | `lim_(x->0) D(x) / x` | `1` |
| 762 | `fe6d7391` | `Row` | `lim_(x->+inf) integral(x..inf) e**(-t**2) dt * 2*x * e**(x**2)` | `1` |
| 763 | `8420b6db` | `Row` | `lim_(x->0) (erf(x) - 2*x/sqrt(pi)) / x**3` | `-2 / (3*sqrt(pi))` |
| 764 | `09263eb9` | `Row` | `lim_(y->1-) erfinv(y)` | `+inf` |
| | | | **Bessel and related** | |
| 765 | `01224a45` | `Row` | `lim_(x->0) J_nu(x) / x**nu` | `1 / (2**nu * Gamma(nu + 1)) (nu > -1, not a negative integer)` |
| 766 | `4716b49e` | `Row` | `lim_(x->0) J_0(x)` | `1` |
| 767 | `782a0132` | `Row` | `lim_(x->0) (1 - J_0(x)) / x**2` | `1 / 4` |
| 768 | `c4c23e01` | `Row` | `lim_(x->+inf) J_nu(x)` | `0 (J_nu(x) = sqrt(2/(pi*x)) * cos(x - nu*pi/2 - pi/4) + O(x**(-3/2)))` |
| 769 | `042278d6` | `Row` | `lim_(x->+inf) sqrt(x) * J_nu(x)` | `DNE (oscillates with amplitude sqrt(2/pi))` |
| 770 | `8d8566ad` | `Row` | `lim_(x->+inf) sqrt(2*pi*x) * e**(-x) * I_nu(x)` | `1` |
| 771 | `dcd6323e` | `Row` | `lim_(x->+inf) sqrt(2*x/pi) * e**x * K_nu(x)` | `1` |
| 772 | `1ef85b1c` | `Row` | `lim_(x->0) I_nu(x) / x**nu` | `1 / (2**nu * Gamma(nu + 1)) (nu > -1)` |
| 773 | `a98ce30c` | `Row` | `lim_(x->0+) K_nu(x) * x**nu` | `2**(nu - 1) * Gamma(nu) (nu > 0)` |
| 774 | `3ed6d3dc` | `Row` | `lim_(x->0+) K_0(x) / (-ln(x))` | `1` |
| 775 | `24acdf6a` | `Row` | `lim_(x->0+) Y_0(x) / ln(x)` | `2 / pi` |
| 776 | `8a9c81ca` | `Row` | `lim_(x->0+) Y_nu(x) * x**nu` | `-Gamma(nu) * 2**nu / pi (nu > 0)` |
| 777 | `8feddb2d` | `Row` | `lim_(nu->+inf) J_nu(x) * sqrt(2*pi*nu) * (2*nu/(e*x))**nu` | `1 (x > 0 fixed)` |
| 778 | `2315bb75` | `Row` | `lim_(n->inf) J_n(n * sech(alpha)) * sqrt(2*pi*n*tanh(alpha)) * e**(n*(alpha - tanh(alpha)))` | `1 (alpha > 0, Debye)` |
| | | | **Airy functions** | |
| 779 | `37f72891` | `Row` | `lim_(x->+inf) Ai(x)` | `0` |
| 780 | `23e576f5` | `Row` | `lim_(x->+inf) Ai(x) / (e**(-(2/3)*x**(3/2)) / (2*sqrt(pi)*x**(1/4)))` | `1` |
| 781 | `52d817ad` | `Row` | `lim_(x->+inf) Bi(x) / (e**((2/3)*x**(3/2)) / (sqrt(pi)*x**(1/4)))` | `1` |
| 782 | `0795cb0e` | `Row` | `lim_(x->+inf) Ai(-x)` | `0 (Ai(-x) ~ sin((2/3)*x**(3/2) + pi/4) / (sqrt(pi) * x**(1/4)))` |
| 783 | `1cc8874c` | `Row` | `lim_(x->-inf) Ai(x) * \|x\|**(1/4)` | `DNE (oscillates, amplitude 1/sqrt(pi))` |
| 784 | `14b8cc36` | `Row` | `lim_(x->-inf) Bi(x)` | `0` |
| | | | **Lambert W** | |
| 785 | `38277e2a` | `Row` | `lim_(x->+inf) W(x) / ln(x)` | `1 (principal branch W_0)` |
| 786 | `db06bdb0` | `Row` | `lim_(x->+inf) (W(x) - ln(x) + ln(ln(x)))` | `0` |
| 787 | `35b23cb8` | `Row` | `lim_(x->+inf) W(x)` | `+inf` |
| 788 | `85db3bc1` | `Row` | `lim_(x->0) W(x) / x` | `1` |
| 789 | `db681dca` | `Row` | `lim_(x->-1/e+) W_0(x)` | `-1` |
| 790 | `bedb1479` | `Row` | `lim_(x->-1/e+) (W_0(x) + 1) / sqrt(2*(1 + e*x))` | `1` |
| 791 | `c621d85d` | `Row` | `lim_(x->0-) W_(-1)(x)` | `-inf` |
| 792 | `ec305774` | `Row` | `lim_(x->0-) W_(-1)(x) / ln(-x)` | `1` |
| | | | **Elliptic integrals** | |
| 793 | `9f938bc0` | `Row` | `lim_(k->0) K(k)` | `pi / 2` |
| 794 | `1a3d860a` | `Row` | `lim_(k->0) (K(k) - pi/2) / k**2` | `pi / 8` |
| 795 | `687039d8` | `Row` | `lim_(k->0) (E(k) - pi/2) / k**2` | `-pi / 8` |
| 796 | `aa4002dc` | `Row` | `lim_(k->1-) E(k)` | `1` |
| 797 | `e0f24aae` | `Row` | `lim_(k->1-) K(k)` | `+inf` |
| 798 | `9ff33854` | `Row` | `lim_(k->1-) (K(k) - ln(4 / sqrt(1 - k**2)))` | `0` |
| 799 | `abffd60a` | `Row` | `lim_(k->1-) K(k) / ln(1 / sqrt(1 - k**2))` | `1` |
| | | | **Exponential integral, logarithmic integral, sine and cosine integrals** | |
| 800 | `e3afe26c` | `Row` | `lim_(x->0+) (E_1(x) + ln(x))` | `-gamma_E` |
| 801 | `2fb74639` | `Row` | `lim_(x->0+) (Ei(x) - ln(x))` | `gamma_E` |
| 802 | `0d06defd` | `Row` | `lim_(x->+inf) x * e**x * E_1(x)` | `1` |
| 803 | `05f018e6` | `Row` | `lim_(x->+inf) li(x) * ln(x) / x` | `1` |
| 804 | `82a8c12b` | `Row` | `lim_(x->0+) (Ci(x) - ln(x))` | `gamma_E` |
| 805 | `49b04e57` | `Row` | `lim_(x->+inf) Ci(x)` | `0` |
| 806 | `90e24a7e` | `Row` | `lim_(x->0) Si(x) / x` | `1` |
| 807 | `fdbd3847` | `Row` | `lim_(x->+inf) Si(x)` | `pi / 2` |
| 808 | `0d7b53ad` | `Row` | `lim_(x->-inf) Si(x)` | `-pi / 2` |
| 809 | `3b686751` | `Row` | `lim_(x->+inf) x * (pi/2 - Si(x))` | `DNE (equals cos(x) + O(1/x): oscillates in [-1, 1])` |
| 810 | `792d3f4d` | `Row` | `lim_(x->+inf) x * Ci(x)` | `DNE (equals sin(x) + O(1/x))` |
| 811 | `c53d8cae` | `Row` | `lim_(x->+inf) Shi(x) / (e**x / (2*x))` | `1` |


#### P04.C08 Dirichlet, Fresnel, Frullani, and Oscillatory-Integral Limits  (leaves 812..838, 27 leaves)

| ord | key | kind | expression | limit (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 812 | `cbc8045d` | `Row` | `lim_(R->+inf) integral(0..R) sin(x)/x dx` | `pi / 2` |
| 813 | `06bcbfe2` | `Row` | `lim_(R->+inf) integral(-R..R) sin(x)/x dx` | `pi` |
| 814 | `bc15a7c0` | `Row` | `lim_(lambda->+inf) integral(0..a) sin(lambda*x)/x dx` | `pi / 2 (a > 0)` |
| 815 | `bc15a7c0` | `Row` | `lim_(lambda->+inf) integral(0..a) sin(lambda*x)/x dx` | `-pi / 2 (a < 0, i.e. odd in a)` |
| 816 | `221e74f0` | `Row` | `lim_(R->+inf) integral(0..R) (1 - cos x)/x**2 dx` | `pi / 2` |
| 817 | `77d7e6cb` | `Row` | `lim_(R->+inf) integral(0..R) sin(x)**2 / x**2 dx` | `pi / 2` |
| 818 | `76c88bc0` | `Row` | `lim_(R->+inf) integral(0..R) sin(x)**3 / x dx` | `pi / 4` |
| 819 | `6d36ee9a` | `Row` | `lim_(R->+inf) integral(0..R) sin(a*x) / x dx` | `(pi/2) * sign(a)` |
| 820 | `df680d3a` | `Row` | `lim_(R->+inf) integral(0..R) sin(x**2) dx` | `(1/2) * sqrt(pi/2)` |
| 821 | `0e03a90f` | `Row` | `lim_(R->+inf) integral(0..R) cos(x**2) dx` | `(1/2) * sqrt(pi/2)` |
| 822 | `99884e32` | `Row` | `lim_(R->+inf) integral(0..R) sin(pi*t**2/2) dt` | `1 / 2 (Fresnel S(inf))` |
| 823 | `3eccc461` | `Row` | `lim_(R->+inf) integral(0..R) cos(pi*t**2/2) dt` | `1 / 2 (Fresnel C(inf))` |
| 824 | `8fe4f388` | `Row` | `lim_(R->+inf) integral(0..R) sin(x)/sqrt(x) dx` | `sqrt(pi/2)` |
| 825 | `ff019cab` | `Row` | `lim_(R->+inf) integral(0..R) cos(x)/sqrt(x) dx` | `sqrt(pi/2)` |
| 826 | `80c51dcf` | `Row` | `lim_(R->+inf) integral(0..R) sin(x)/x**p dx` | `Gamma(1 - p)*cos(pi*p/2) (0 < p < 2, p != 1; equals pi/2 at p = 1)` |
| 827 | `2d3ce968` | `Row` | `lim_(R->+inf) integral(0..R) x*sin(x)/(1 + x**2) dx` | `pi / (2*e)` |
| 828 | `0be9d1a3` | `Row` | `lim_(R->+inf) integral(0..R) cos(x)/(1 + x**2) dx` | `pi / (2*e)` |
| 829 | `4e3def36` | `Row` | `lim_(R->+inf) integral(1..R) sin(x)/x dx` | `pi/2 - Si(1)` |
| 830 | `06f4f65f` | `Row` | `lim_(R->+inf) integral(0..R) sin(x)*e**(-a*x)/x dx` | `atan(1/a) (a > 0; equals pi/2 - atan(a))` |
| 831 | `998f9129` | `Row` | `lim_(R->+inf) integral(0..R) (f(a*x) - f(b*x))/x dx` | `(f(0) - f(+inf)) * ln(b/a) (Frullani: f continuous, f(+inf) exists, a, b > 0)` |
| 832 | `635047ab` | `Row` | `lim_(R->+inf) integral(0..R) (e**(-a*x) - e**(-b*x))/x dx` | `ln(b/a) (a, b > 0)` |
| 833 | `8f974547` | `Row` | `lim_(R->+inf) integral(0..R) (cos(a*x) - cos(b*x))/x dx` | `ln(b/a) (a, b > 0; the integrand is bounded at 0)` |
| 834 | `887670c6` | `Row` | `lim_(lambda->+inf) integral(a..b) f(x)*sin(lambda*x) dx` | `0 (Riemann-Lebesgue, f in L**1)` |
| 835 | `3ab579e4` | `Row` | `lim_(n->inf) integral(-pi..pi) f(x)*cos(n*x) dx` | `0 (Riemann-Lebesgue)` |
| 836 | `fe11bf17` | `Row` | `integral(0..pi) sin((n + 1/2)*t) / sin(t/2) dt` | `pi (for every integer n >= 0; D_n(t) = 1 + 2*sum_(k=1..n) cos(k*t))` |
| 837 | `58ca4b7e` | `Row` | `lim_(n->inf) integral(-pi..pi) D_n(t) f(x - t) dt / (2*pi)` | `f(x) (D_n Dirichlet kernel; at points of Dini continuity)` |
| 838 | `b9518fdc` | `Row` | `lim_(n->inf) integral(-pi..pi) F_n(t) f(x - t) dt / (2*pi)` | `f(x) (F_n Fejer kernel, f continuous at x; uniformly if f continuous periodic)` |


### Part P05 — INDETERMINATE FORMS AND WORKED REDUCTIONS  (leaves 839..924)


#### P05.C01 Indeterminate Forms and Determinate Forms  (leaves 839..853, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 839 | `d861b650` | `Rule` | `Seven Indeterminate Forms` | `0/0, inf/inf, 0*inf, inf - inf, 1**inf, 0**0, inf**0 (the value of the limit of f/g, f*g, f - g, f**g is not determined by the limits of f and g alone)` |
| 840 | `1e316b8a` | `Rule` | `Determinate Forms: inf + inf = inf, inf * inf = inf, 0 + 0 = 0, 0**inf = 0 (base` | `0+), inf**inf = inf, c/0+- (c != 0) = +-inf (by sign), c/inf = 0, 0**(positive) = 0, (+inf)**(negative) = 0` |
| 841 | `f60cd057` | `Rule` | `Form 0/0 Reduction` | `factor and cancel, rationalize, use standard limits, L'Hopital, or Taylor series` |
| 842 | `2787081f` | `Rule` | `Form inf/inf Reduction` | `divide numerator and denominator by the dominant term, or apply L'Hopital, or compare growth rates` |
| 843 | `eceec431` | `Rule` | `Form 0*inf Reduction` | `write f*g = f/(1/g) (0/0) or g/(1/f) (inf/inf); choose the arrangement whose derivative is simpler` |
| 844 | `adeb001d` | `Rule` | `Form inf - inf Reduction` | `combine over a common denominator, multiply by the conjugate, or factor the dominant term out (x - sqrt(x**2 + x) = x*(1 - sqrt(1 + 1/x)))` |
| 845 | `a9a23ed8` | `Rule` | `Form 1**inf Reduction: f**g = exp(g*ln f); since ln f ~ f - 1 when f` | `1, lim f**g = exp(lim g*(f - 1)) whenever that limit exists` |
| 846 | `bbdd3012` | `Rule` | `Form 0**0 Reduction: f**g = exp(g*ln f); with f` | `0+ and g -> 0 reduce g*ln f to a quotient g/(1/ln f)` |
| 847 | `61848721` | `Rule` | `Form inf**0 Reduction: f**g = exp(g*ln f); with f` | `inf and g -> 0 reduce g*ln f to ln f/(1/g)` |
| 848 | `80079a34` | `Rule` | `Rule of 1**inf (Exponential Shortcut): lim f(x)**g(x) = e**(lim g(x)*(f(x) - 1)) when f` | `1, g -> +-inf and the limit of g*(f - 1) exists` |
| 849 | `a0f2ea31` | `Rule` | `Taylor Reduction Principle` | `every indeterminate form built from analytic functions at a finite point reduces to the leading coefficients after expanding each function to the first non-cancelling order` |
| 850 | `3787a05d` | `Rule` | `Substitution for One-Sided Limits` | `lim_(x->+inf) f(x) = lim_(t->0+) f(1/t); lim_(x->0+) f(x) = lim_(t->+inf) f(1/t)` |
| 851 | `7577dc85` | `Rule` | `Conjugate Multiplication Rule` | `sqrt(A) - sqrt(B) = (A - B)/(sqrt(A) + sqrt(B)); cbrt(A) - cbrt(B) = (A - B)/(cbrt(A)**2 + cbrt(A)*cbrt(B) + cbrt(B)**2)` |
| 852 | `180a19bf` | `Rule` | `Dominant-Term Rule: for x` | `+inf factor the fastest-growing term out of every sum, keeping remaining terms in the form 1 + o(1)` |
| 853 | `656e3e10` | `Rule` | `Zero Times Bounded: f` | `0 and g bounded => f*g -> 0; infinity times an oscillating bounded factor is not determined (x*sin x has no limit at +inf)` |


#### P05.C02 Indeterminate Forms with Worked Reductions  (leaves 854..924, 71 leaves)

| ord | key | kind | expression | reduction and value |
|---:|:---|:---|:---|:---|
| | | | **0/0** | |
| 854 | `9c68238a` | `Row` | `lim_(x->0) sin(x)/x (0/0)` | `standard limit 1` |
| 855 | `c984655f` | `Row` | `lim_(x->0) (e**x - 1)/x (0/0)` | `derivative of e**x at 0 equals 1` |
| 856 | `f3a13537` | `Row` | `lim_(x->0) (1 - cos x)/x**2 (0/0)` | `half-angle: 2*sin(x/2)**2/x**2 = (1/2)*(sin(x/2)/(x/2))**2 -> 1/2` |
| 857 | `0d2c0d7b` | `Row` | `lim_(x->1) (x**3 - 1)/(x - 1) (0/0)` | `factor: x**2 + x + 1 -> 3` |
| 858 | `d8b1e52b` | `Row` | `lim_(x->0) (sqrt(1 + x) - 1)/x (0/0)` | `conjugate: 1/(sqrt(1 + x) + 1) -> 1/2` |
| 859 | `044688b8` | `Row` | `lim_(x->0) (x - sin x)/x**3 (0/0)` | `Taylor: sin x = x - x**3/6 + ... -> 1/6; or L'Hopital 3 times` |
| 860 | `a44a5a70` | `Row` | `lim_(x->0) (e**x - 1 - x)/x**2 (0/0)` | `L'Hopital twice: e**x/2 -> 1/2` |
| 861 | `2c1d521c` | `Row` | `lim_(x->0) (tan x - x)/(x - sin x) (0/0)` | `Taylor: (x**3/3)/(x**3/6) = 2` |
| 862 | `5c04e03b` | `Row` | `lim_(x->0) (x*cos x - sin x)/x**3 (0/0)` | `Taylor: (x - x**3/2 - x + x**3/6)/x**3 = -1/3` |
| 863 | `62845df2` | `Row` | `lim_(x->0) (a**x - b**x)/x (0/0)` | `ln(a) - ln(b) (derivative at 0)` |
| 864 | `96ce594a` | `Row` | `lim_(x->0) (ln(1 + x) - x)/x**2 (0/0)` | `L'Hopital: (1/(1 + x) - 1)/(2x) -> -1/2` |
| 865 | `830f4131` | `Row` | `lim_(x->0) (sin(x) - x)/(cos(x) - 1) (0/0)` | `(-x**3/6)/(-x**2/2) -> 0` |
| 866 | `880efb4f` | `Row` | `lim_(x->0) (sqrt(1 + x) - sqrt(1 - x))/x (0/0)` | `conjugate: 2/(sqrt(1 + x) + sqrt(1 - x)) -> 1` |
| 867 | `31abd9ac` | `Row` | `lim_(x->0) tan(5x)/sin(3x) (0/0)` | `(5x)/(3x) -> 5/3` |
| 868 | `99a64a0b` | `Row` | `lim_(x->0) (e**(x) - e**(-x) - 2x)/(x - sin x) (0/0)` | `(x**3/3)/(x**3/6) -> 2` |
| 869 | `abc20569` | `Row` | `lim_(x->0) (cos x - 1 + x**2/2)/x**4 (0/0)` | `Taylor: 1/24` |
| 870 | `2d1d78f1` | `Row` | `lim_(x->0) (arctan x - arcsin x)/x**3 (0/0)` | `Taylor: (-x**3/3 - x**3/6)/x**3 = -1/2` |
| | | | **inf/inf** | |
| 871 | `665f3fba` | `Row` | `lim_(x->+inf) (3x**2 + 1)/(x**2 - 5) (inf/inf)` | `divide by x**2 -> 3` |
| 872 | `85c63798` | `Row` | `lim_(x->+inf) ln(x)/x (inf/inf)` | `L'Hopital: (1/x)/1 -> 0` |
| 873 | `8433eb52` | `Row` | `lim_(x->+inf) e**x/x**2 (inf/inf)` | `L'Hopital twice: e**x/2 -> +inf` |
| 874 | `f18347ea` | `Row` | `lim_(x->+inf) x/e**x (inf/inf)` | `L'Hopital: 1/e**x -> 0` |
| 875 | `7230d3e3` | `Row` | `lim_(x->+inf) (2**x + 3**x)/(3**x - 2**x) (inf/inf)` | `divide by 3**x -> 1` |
| 876 | `00649d99` | `Row` | `lim_(x->+inf) sqrt(x**2 + 1)/(2x + 1) (inf/inf)` | `divide by x -> 1/2` |
| 877 | `c92ac6b8` | `Row` | `lim_(x->+inf) (x + sin x)/(x - cos x) (inf/inf)` | `divide by x -> 1 (L'Hopital inapplicable: ratio of derivatives oscillates)` |
| 878 | `6b3e7bc1` | `Row` | `lim_(x->+inf) ln(x**2 + 1)/ln(x) (inf/inf)` | `ln(x**2(1 + x**(-2)))/ln x -> 2` |
| 879 | `d6d95103` | `Row` | `lim_(x->+inf) x**x/e**(x*ln x) (inf/inf)` | `identical -> 1` |
| 880 | `9cb169b7` | `Row` | `lim_(n->inf) (1 + 2 + ... + n)/n**2 (inf/inf)` | `n(n + 1)/(2n**2) -> 1/2` |
| 881 | `75bc2780` | `Row` | `lim_(n->inf) (1**2 + 2**2 + ... + n**2)/n**3 (inf/inf)` | `n(n + 1)(2n + 1)/(6n**3) -> 1/3` |
| | | | **0*inf** | |
| 882 | `bcbfcaba` | `Row` | `lim_(x->0+) x*ln(x) (0*inf)` | `ln(x)/(1/x) is -inf/inf: L'Hopital (1/x)/(-1/x**2) = -x -> 0` |
| 883 | `5cb21cc9` | `Row` | `lim_(x->+inf) x*sin(1/x) (inf*0)` | `sin(t)/t with t = 1/x -> 1` |
| 884 | `75beb92b` | `Row` | `lim_(x->pi/2-) (pi/2 - x)*tan(x) (0*inf)` | `= (pi/2 - x)*sin x/cos x -> 1` |
| 885 | `6618366d` | `Row` | `lim_(x->0+) sqrt(x)*ln(x) (0*inf)` | `-> 0` |
| 886 | `57c2506a` | `Row` | `lim_(x->1) (1 - x)*tan(pi*x/2) (0*inf)` | `t = 1 - x: t*cot(pi*t/2) -> 2/pi` |
| 887 | `2610ac9b` | `Row` | `lim_(x->+inf) x*(e**(1/x) - 1) (inf*0)` | `(e**t - 1)/t with t = 1/x -> 1` |
| 888 | `08095935` | `Row` | `lim_(x->0+) x*e**(1/x) (0*inf)` | `e**(1/x)/(1/x) -> +inf (exponential beats power)` |
| 889 | `36c41d07` | `Row` | `lim_(x->0) x*cot(x) (0*inf)` | `x/tan x -> 1` |
| | | | **inf - inf** | |
| 890 | `5fd7bc5e` | `Row` | `lim_(x->+inf) (sqrt(x**2 + x) - x) (inf - inf)` | `conjugate: x/(sqrt(x**2 + x) + x) -> 1/2` |
| 891 | `eef06a72` | `Row` | `lim_(x->0+) (1/x - 1/ln(1 + x)) (inf - inf)` | `common denominator: (ln(1 + x) - x)/(x ln(1 + x)) -> -1/2` |
| 892 | `96147894` | `Row` | `lim_(x->0) (1/sin x - 1/x) (inf - inf)` | `(x - sin x)/(x sin x) -> 0` |
| 893 | `77adb3f2` | `Row` | `lim_(x->0) (1/x - 1/(e**x - 1)) (inf - inf)` | `(e**x - 1 - x)/(x(e**x - 1)) -> 1/2` |
| 894 | `ab6036dc` | `Row` | `lim_(x->1) (1/ln x - 1/(x - 1)) (inf - inf)` | `(x - 1 - ln x)/((x - 1) ln x) -> 1/2` |
| 895 | `a40a70a2` | `Row` | `lim_(x->+inf) (x - ln x) (inf - inf)` | `x(1 - ln(x)/x) -> +inf` |
| 896 | `ae0499f2` | `Row` | `lim_(x->+inf) (e**x - x**100) (inf - inf)` | `e**x(1 - x**100/e**x) -> +inf` |
| 897 | `611f4ea5` | `Row` | `lim_(x->+inf) (x - sqrt(x)) (inf - inf)` | `sqrt(x)(sqrt(x) - 1) -> +inf` |
| 898 | `1bfd921c` | `Row` | `lim_(x->+inf) (ln(x + 1) - ln(x)) (inf - inf)` | `ln(1 + 1/x) -> 0` |
| 899 | `ca4ae7b4` | `Row` | `lim_(x->pi/2) (tan x - sec x) (inf - inf)` | `(sin x - 1)/cos x -> 0` |
| 900 | `1f330554` | `Row` | `lim_(x->0) (cot x - 1/x) (inf - inf)` | `-> 0` |
| 901 | `e3e2b931` | `Row` | `lim_(x->0) (1/x**2 - 1/sin(x)**2) (inf - inf)` | `(sin(x)**2 - x**2)/(x**2 sin(x)**2) -> -1/3` |
| 902 | `e2fcca66` | `Row` | `lim_(x->+inf) (x*e**(1/x) - x - 1) (inf - inf)` | `x(e**(1/x) - 1) - 1 -> 0` |
| | | | **1**inf** | |
| 903 | `6140d660` | `Row` | `lim_(x->+inf) (1 + 1/x)**x (1**inf)` | `exp(x*ln(1 + 1/x)) -> e` |
| 904 | `08758dc9` | `Row` | `lim_(x->0) (1 + x)**(1/x) (1**inf)` | `exp(ln(1 + x)/x) -> e` |
| 905 | `204708ba` | `Row` | `lim_(x->0) (cos x)**(1/x**2) (1**inf)` | `exp(ln(cos x)/x**2) -> e**(-1/2)` |
| 906 | `52f917aa` | `Row` | `lim_(x->0) (sin x/x)**(1/x**2) (1**inf)` | `exp(ln(sin x/x)/x**2) -> e**(-1/6)` |
| 907 | `8cd1c9f6` | `Row` | `lim_(x->1) x**(1/(1 - x)) (1**inf)` | `exp(ln(x)/(1 - x)) -> e**(-1)` |
| 908 | `1c3576b0` | `Row` | `lim_(x->+inf) (1 + a/x)**x (1**inf)` | `e**a` |
| 909 | `0882fbab` | `Row` | `lim_(x->0) ((a**x + b**x)/2)**(1/x) (1**inf)` | `exp(lim ln((a**x + b**x)/2)/x) = exp((ln a + ln b)/2) = sqrt(a*b)` |
| 910 | `5615b14f` | `Row` | `lim_(x->0) (1 + x**2)**(1/x**2) (1**inf)` | `e` |
| 911 | `12373811` | `Row` | `lim_(x->+inf) (1 + 1/x)**(x**2) (1**inf form)` | `exp(x**2 ln(1 + 1/x)) = exp(x - 1/2 + ...) -> +inf (not e: exponent*(f - 1) -> inf)` |
| | | | **0**0 and inf**0** | |
| 912 | `46cdf048` | `Row` | `lim_(x->0+) x**x (0**0)` | `exp(x ln x) -> e**0 = 1` |
| 913 | `83ed9315` | `Row` | `lim_(x->0+) x**(1/ln x) (0**0)` | `exp(1) = e` |
| 914 | `52fb4a55` | `Row` | `lim_(x->0+) (sin x)**x (0**0)` | `exp(x ln sin x) -> 1` |
| 915 | `8f4e2e3b` | `Row` | `lim_(x->0+) (1/x)**(sin x) (inf**0)` | `exp(-sin x ln x) -> 1` |
| 916 | `9d9b836f` | `Row` | `lim_(x->+inf) x**(1/x) (inf**0)` | `exp(ln x/x) -> 1` |
| 917 | `9c8d225c` | `Row` | `lim_(x->+inf) (ln x)**(1/x) (inf**0)` | `exp(ln ln x/x) -> 1` |
| 918 | `16238ae0` | `Row` | `lim_(x->+inf) (x + 1)**(1/ln x) (inf**0)` | `exp(ln(x + 1)/ln x) -> e` |
| 919 | `0965d9fb` | `Row` | `lim_(x->0+) (cot x)**(sin x) (inf**0)` | `exp(sin x ln cot x) -> 1` |
| 920 | `48085eb5` | `Row` | `lim_(x->pi/2-) (tan x)**(cos x) (inf**0)` | `exp(cos x ln tan x) -> 1` |
| 921 | `6e0733f3` | `Row` | `lim_(x->0+) (ln(1/x))**x (inf**0)` | `exp(x ln ln(1/x)) -> 1` |
| 922 | `a03eeb78` | `Row` | `lim_(x->0+) x**(x**x) (0**1)` | `x**1 -> 0 (not indeterminate after x**x -> 1)` |
| 923 | `aebbf648` | `Row` | `lim_(x->+inf) (e**x + x)**(1/x) (inf**0)` | `exp(ln(e**x + x)/x) -> e` |
| 924 | `9db7124e` | `Row` | `lim_(x->+inf) (x**2 + 1)**(1/ln x) (inf**0)` | `e**2` |


### Part P06 — MULTIVARIABLE AND COMPLEX LIMITS  (leaves 925..1067)


#### P06.C01 Multivariable Limit Theory  (leaves 925..940, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 925 | `13956087` | `Rule` | `Multivariable Epsilon-Delta` | `lim_(x->a) f(x) = L (x, a in R**n) <=> forall eps>0 exists delta>0: 0 < \|x - a\| < delta => \|f(x) - L\| < eps (Euclidean norm; any norm on R**n gives the same notion)` |
| 926 | `7558f0fe` | `Rule` | `Path Test` | `if two paths (or one path with different limits) to a give different limits of f, then lim_(x->a) f(x) DNE; agreeing path limits do not prove existence` |
| 927 | `4a570200` | `Rule` | `Polar Coordinate Test (R**2): lim_((x,y)->(0,0)) f = L <=> sup over theta of \|f(r cos theta, r sin theta) - L\|` | `0 as r -> 0+ (uniformity in theta is essential)` |
| 928 | `5ce36f56` | `Rule` | `Squeeze in Several Variables: \|f(x) - L\| <= g(\|x - a\|) with g(r)` | `0 as r -> 0+ => lim f = L` |
| 929 | `48c8ec97` | `Rule` | `Iterated Limits` | `lim_(x->a) lim_(y->b) f(x, y) and the reverse order may both exist and differ, or exist while the double limit DNE` |
| 930 | `2b488667` | `Rule` | `Moore-Osgood Theorem` | `if lim_((x,y)->(a,b)) f exists and the inner limits exist, then both iterated limits exist and equal the double limit; if lim_(y->b) f(x,y) exists uniformly in x and lim_(x->a) f(x,y) exists for each y, iterated and double limits agree` |
| 931 | `5a6e50d5` | `Rule` | `Directional Limits: the limit along the ray t` | `0+ in direction u is lim_(t->0+) f(a + t u); existence in every direction does not imply existence of the multivariable limit` |
| 932 | `e8bd865b` | `Rule` | `Curve-Family Failure` | `f has limit L along every line through a but not along the parabola y = x**2 (f = x**2*y/(x**4 + y**2) at 0: every line gives 0, y = x**2 gives 1/2)` |
| 933 | `e2b670fc` | `Rule` | `Frechet Differentiability via Limits` | `f is differentiable at a <=> lim_(h->0) \|f(a + h) - f(a) - Df(a) h\| / \|h\| = 0` |
| 934 | `43cdaf20` | `Rule` | `Gateaux vs Frechet` | `Gateaux (directional) limit lim_(t->0) (f(a + t v) - f(a))/t for all v does not imply Frechet differentiability; linear in v + local boundedness near a for Lipschitz maps gives Frechet` |
| 935 | `ecfcc9c7` | `Rule` | `Partial Derivatives as One-Variable Limits` | `df/dx at (a,b) = lim_(h->0) (f(a + h, b) - f(a, b))/h` |
| 936 | `b2b9d06e` | `Rule` | `Existence of Partials Without Continuity` | `f = x*y/(x**2 + y**2) (f(0,0) = 0) has both partials 0 at the origin but is discontinuous there` |
| 937 | `ddfdd0f4` | `Rule` | `Continuity of Multivariable Functions` | `f continuous at a <=> lim_(x->a) f(x) = f(a); composition and sums, products, quotients (denominator != 0) preserve continuity` |
| 938 | `cc93e02a` | `Rule` | `Limits Along Curves Parametrized` | `lim_(t->0) f(gamma(t)) for every continuous curve gamma through a with gamma(t) != a must equal L (Heine form)` |
| 939 | `4d0b1bd9` | `Rule` | `Limits in Metric and Topological Spaces` | `lim_(x->a) f(x) = L <=> for each neighbourhood V of L exists a neighbourhood U of a with f(U \ {a}) in V; compactness of the codomain gives limit points but not limits` |
| 940 | `09e1799d` | `Rule` | `Squeeze with Homogeneous Functions` | `if f(x) = P(x)/Q(x) with P, Q homogeneous of degrees p, q then \|f\| <= C \|x\|**(p - q): limit 0 at the origin if p > q; no limit unless P/Q constant if p = q; infinity-type if p < q (when Q has no zero on the unit sphere)` |


#### P06.C02 Multivariable Limits Table  (leaves 941..981, 41 leaves)

| ord | key | kind | expression | limit (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Limits that exist** | |
| 941 | `198be63a` | `Row` | `lim_((x,y)->(0,0)) x**2*y/(x**2 + y**2)` | `0 (polar: r*cos(t)**2*sin(t))` |
| 942 | `014e8c74` | `Row` | `lim_((x,y)->(0,0)) x*y/sqrt(x**2 + y**2)` | `0 (\|.\| <= r/2)` |
| 943 | `3912d1e4` | `Row` | `lim_((x,y)->(0,0)) x**3/(x**2 + y**2)` | `0 (\|.\| <= r)` |
| 944 | `7b1c9689` | `Row` | `lim_((x,y)->(0,0)) (x**2 - y**2)/(x**2 + y**2) * x*y` | `0 (\|.\| <= r**2/2)` |
| 945 | `a1170fb6` | `Row` | `lim_((x,y)->(0,0)) (x**2 + y**2) * sin(1/(x**2 + y**2))` | `0 (bounded times null)` |
| 946 | `f4e0c178` | `Row` | `lim_((x,y)->(0,0)) sin(x**2 + y**2)/(x**2 + y**2)` | `1` |
| 947 | `f71ddf2c` | `Row` | `lim_((x,y)->(0,0)) (1 - cos(x**2 + y**2))/(x**2 + y**2)**2` | `1 / 2` |
| 948 | `81a2f2f0` | `Row` | `lim_((x,y)->(0,0)) (e**(x*y) - 1)/(x*y)` | `1 (x*y != 0)` |
| 949 | `dd0285c3` | `Row` | `lim_((x,y)->(0,0)) sin(x*y)/y` | `0` |
| 950 | `e83cdbac` | `Row` | `lim_((x,y)->(0,0)) sin(x*y)/(x*y)` | `1 (x*y != 0)` |
| 951 | `5acd57a1` | `Row` | `lim_((x,y)->(0,0)) (x**2*y**2)/(x**2 + y**2)` | `0` |
| 952 | `2f125c94` | `Row` | `lim_((x,y)->(0,0)) (x**4 + y**4)/(x**2 + y**2)` | `0` |
| 953 | `10a354f9` | `Row` | `lim_((x,y)->(0,0)) (x**2 + y**2)/(sqrt(x**2 + y**2 + 1) - 1)` | `2` |
| 954 | `2c85ab72` | `Row` | `lim_((x,y)->(0,0)) ln(1 + x**2 + y**2)/(x**2 + y**2)` | `1` |
| 955 | `fd0e2442` | `Row` | `lim_((x,y)->(0,0)) atan(x**2 + y**2)/(x**2 + y**2)` | `1` |
| 956 | `6067bf13` | `Row` | `lim_((x,y)->(1,2)) (x**2 + y**2 - x*y)` | `3 (continuous polynomial)` |
| 957 | `85ff69a5` | `Row` | `lim_((x,y,z)->(0,0,0)) x*y*z/(x**2 + y**2 + z**2)` | `0 (spherical coordinates: \|.\| <= r)` |
| 958 | `037b91bd` | `Row` | `lim_((x,y,z)->(0,0,0)) (x**2 + y**2 + z**2) * ln(x**2 + y**2 + z**2)` | `0` |
| 959 | `795bcfc7` | `Row` | `lim_((x,y)->(0,0)) (x**2 + y**2)**(x**2 + y**2)` | `1` |
| 960 | `27baf4f2` | `Row` | `lim_((x,y)->(0,0)) \|x\|**\|y\|` | `DNE (along y = 0 it is 1 for x != 0; along x = 0 it is 0 for y != 0)` |
| | | | **Limits that do not exist** | |
| 961 | `553c49c2` | `Row` | `lim_((x,y)->(0,0)) x*y/(x**2 + y**2)` | `DNE (value m/(1 + m**2) along y = m*x)` |
| 962 | `0c776b56` | `Row` | `lim_((x,y)->(0,0)) (x**2 - y**2)/(x**2 + y**2)` | `DNE (value (1 - m**2)/(1 + m**2) along y = m*x)` |
| 963 | `ae8fe17b` | `Row` | `lim_((x,y)->(0,0)) x/(x**2 + y**2)` | `DNE (along y = 0 it is 1/x, unbounded with sign change; along x = 0 it is 0)` |
| 964 | `53b7bc33` | `Row` | `lim_((x,y)->(0,0)) x**2/(x**2 + y**2)` | `DNE (1 along y = 0, 0 along x = 0)` |
| 965 | `0ed1c596` | `Row` | `lim_((x,y)->(0,0)) x*y**2/(x**2 + y**4)` | `DNE (0 along every line, 1/2 along x = y**2)` |
| 966 | `dd8d8bcc` | `Row` | `lim_((x,y)->(0,0)) x**2*y/(x**4 + y**2)` | `DNE (0 along every line, 1/2 along y = x**2)` |
| 967 | `5bb607d1` | `Row` | `lim_((x,y)->(0,0)) x**3*y/(x**6 + y**2)` | `DNE (0 along every line, 1/2 along y = x**3)` |
| 968 | `93d8425e` | `Row` | `lim_((x,y)->(0,0)) (x + y)/(x - y)` | `DNE (value (1 + m)/(1 - m) along y = m*x)` |
| 969 | `ab8127c4` | `Row` | `lim_((x,y)->(0,0)) 1/(x**2 + y**2)` | `+inf (infinite limits are allowed in the extended sense)` |
| 970 | `b35ec9ab` | `Row` | `lim_((x,y)->(0,0)) 1/(x*y)` | `DNE (+inf for x*y > 0 side, -inf for x*y < 0 side)` |
| 971 | `6713d211` | `Row` | `lim_((x,y)->(0,0)) sin(1/(x**2 + y**2))` | `DNE (oscillates along any ray)` |
| | | | **Iterated limits** | |
| 972 | `c7d3ea9f` | `Row` | `lim_(x->0) lim_(y->0) x*y/(x**2 + y**2)` | `0 (inner limit 0 for x != 0)` |
| 973 | `94c072a3` | `Row` | `lim_(y->0) lim_(x->0) (x**2 - y**2)/(x**2 + y**2)` | `-1` |
| 974 | `f8faa20b` | `Row` | `lim_(x->0) lim_(y->0) (x**2 - y**2)/(x**2 + y**2)` | `+1` |
| 975 | `638b7d06` | `Row` | `lim_(x->0) lim_(y->0) x**2*y**2/(x**2*y**2 + (x - y)**2)` | `0 (inner limit y -> 0 gives 0 for x != 0; reverse order also 0), yet the double limit DNE (value 1 along y = x)` |
| 976 | `2e06c781` | `Row` | `lim_(m->inf) lim_(n->inf) m/(m + n)` | `0` |
| 977 | `356434d5` | `Row` | `lim_(n->inf) lim_(m->inf) m/(m + n)` | `1` |
| 978 | `27cc95ea` | `Row` | `lim_(m->inf) lim_(n->inf) cos(m! * pi * x)**(2n)` | `1 if x rational, 0 if irrational (Dirichlet function as iterated limit; no continuity)` |
| | | | **Frechet and directional limits** | |
| 979 | `15752e32` | `Row` | `lim_(h->0) \|\|f(a + h) - f(a) - Df(a) h\|\|/\|\|h\|\|` | `0 (definition of the Frechet derivative)` |
| 980 | `6db3d7c4` | `Row` | `lim_(t->0) (f(a + t v) - f(a))/t` | `D_v f(a) (directional derivative, Gateaux if linear in v)` |
| 981 | `b47e5344` | `Row` | `lim_((x,y)->(0,0)) x**2*y/(x**4 + y**2) along y = m*x` | `0 (every line gives 0; the double limit still DNE)` |


#### P06.C03 Complex Limit Theory  (leaves 982..1008, 27 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 982 | `7be00723` | `Rule` | `Complex Limit Definition` | `lim_(z->z_0) f(z) = L <=> forall eps>0 exists delta>0: 0 < \|z - z_0\| < delta => \|f(z) - L\| < eps (the limit must be independent of the direction of approach in the plane)` |
| 983 | `35be895e` | `Rule` | `Complex Limit via Real and Imaginary Parts` | `lim f = L <=> lim Re f = Re L and lim Im f = Im L (as functions of two real variables)` |
| 984 | `c6709905` | `Rule` | `Limit at Infinity (Riemann Sphere)` | `lim_(z->inf) f(z) = L <=> forall eps exists R: \|z\| > R => \|f(z) - L\| < eps; equivalent to lim_(w->0) f(1/w) = L` |
| 985 | `f9bf32e3` | `Rule` | `Infinite Limit in C: lim_(z->z_0) f(z) = inf <=> \|f(z)\|` | `+inf (there is a single complex infinity, not +inf and -inf)` |
| 986 | `5e4aad54` | `Rule` | `Chordal Metric` | `d(z, w) = 2\|z - w\|/(sqrt(1 + \|z\|**2) sqrt(1 + \|w\|**2)), d(z, inf) = 2/sqrt(1 + \|z\|**2); convergence in d equals convergence on the Riemann sphere` |
| 987 | `6add9e99` | `Rule` | `Cauchy-Riemann Condition for Differentiability` | `f = u + i v is complex-differentiable at z_0 <=> u, v real-differentiable there and u_x = v_y, u_y = -v_x` |
| 988 | `d5e8586a` | `Rule` | `Limit and Analyticity` | `f analytic on a punctured disc: the singularity at z_0 is removable (limit exists finite), a pole (limit inf), or essential (no limit in the extended plane)` |
| 989 | `6a97eb5f` | `Rule` | `Riemann Removable Singularity Theorem` | `f analytic on 0 < \|z - z_0\| < r and bounded near z_0 => lim_(z->z_0) f(z) exists finite and f extends analytically` |
| 990 | `673b6a4a` | `Rule` | `Pole Characterization` | `f has a pole of order m at z_0 <=> lim_(z->z_0) (z - z_0)**m f(z) exists finite nonzero (and m is minimal)` |
| 991 | `ec44e4e5` | `Rule` | `Residue as Limit` | `Res(f, z_0) = lim_(z->z_0) (z - z_0) f(z) (simple pole); Res = (1/(m-1)!) lim d**(m-1)/dz**(m-1) [(z - z_0)**m f(z)] (pole of order m)` |
| 992 | `79ee6f10` | `Rule` | `Casorati-Weierstrass Theorem` | `at an essential singularity z_0, for every w in C, r > 0, eps > 0 there is z with 0 < \|z - z_0\| < r and \|f(z) - w\| < eps (image of every punctured neighbourhood is dense)` |
| 993 | `2dbc1f7d` | `Rule` | `Great Picard Theorem` | `at an essential singularity z_0, f takes every complex value, with at most one exception, infinitely often in every punctured neighbourhood of z_0` |
| 994 | `778daf3c` | `Rule` | `Little Picard Theorem` | `a non-constant entire function omits at most one complex value` |
| 995 | `f4ff6dd2` | `Rule` | `Entire Function Limit at Infinity` | `an entire function with finite limit at infinity (lim_(z->inf) f(z) = L) is constant (Liouville); a polynomial of degree d >= 1 has lim_(z->inf) f(z) = inf` |
| 996 | `257e049f` | `Rule` | `Meromorphic at Infinity` | `f has a removable singularity, pole, or essential singularity at inf according to g(w) = f(1/w) at w = 0; rational functions are exactly meromorphic functions on the Riemann sphere` |
| 997 | `db110ece` | `Rule` | `Schwarz Lemma and Limits: f: D` | `D analytic, f(0) = 0 => \|f(z)\| <= \|z\|, \|f'(0)\| <= 1; equality means rotation` |
| 998 | `a0fa9187` | `Rule` | `Hurwitz Theorem: f_n analytic on a domain, f_n` | `f locally uniformly, f not identically 0 => zeros of f are limits of zeros of f_n (counted with multiplicity in small discs)` |
| 999 | `bcc23d03` | `Rule` | `Weierstrass Convergence Theorem: locally uniform limit of analytic functions is analytic, and f_n^(k)` | `f^(k) locally uniformly` |
| 1000 | `cebaf940` | `Rule` | `Montel's Theorem` | `a locally uniformly bounded family of analytic functions is normal (every sequence has a locally uniformly convergent subsequence)` |
| 1001 | `d6225011` | `Rule` | `Vitali-Porter Theorem` | `f_n locally bounded and f_n(z) converges on a set with a limit point in the domain => f_n converges locally uniformly` |
| 1002 | `dd51290a` | `Rule` | `Radius of Convergence via Limits (Cauchy-Hadamard)` | `1/R = limsup_(n->inf) \|a_n\|**(1/n); if lim \|a_(n+1)/a_n\| exists then R = lim \|a_n/a_(n+1)\|` |
| 1003 | `d53f7d18` | `Rule` | `Abel's Theorem (Radial Limit)` | `sum a_n converges with sum S and radius of convergence 1 => lim_(r->1-) sum a_n r**n = S (nontangential approach in a Stolz angle)` |
| 1004 | `f67f8a7e` | `Rule` | `Abel Without Converse: lim_(r->1-) sum a_n r**n can exist while sum a_n diverges (sum (-1)**n r**n` | `1/2); converse holds under Tauber's condition n*a_n -> 0` |
| 1005 | `ab4d6573` | `Rule` | `Argument Principle Limit Form` | `(1/(2*pi*i)) integral over gamma f'/f dz = Z - P (zeros minus poles inside); Rouche's theorem compares f and f + g when \|g\| < \|f\| on the contour` |
| 1006 | `38d62a99` | `Rule` | `Complex Exponential Limit` | `lim_(n->inf) (1 + z/n)**n = e**z for all complex z` |
| 1007 | `c90050c9` | `Rule` | `Principal Branch Discontinuity: Log(z) = ln\|z\| + i Arg(z) has lim_(z->-x, Im z` | `0+-) Log(z) = ln(x) +- i*pi (x > 0): jump across the negative real axis` |
| 1008 | `d2a6e11f` | `Rule` | `Stokes Phenomenon: the asymptotic expansion of an analytic function at infinity changes coefficient across Stokes rays; the limit along different directions can differ (e**(-z) as z` | `inf in Re z > 0 vs Re z < 0)` |


#### P06.C04 Complex Limits Table  (leaves 1009..1067, 59 leaves)

| ord | key | kind | expression | limit (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Elementary complex limits** | |
| 1009 | `d045bc33` | `Row` | `lim_(z->z_0) z` | `z_0` |
| 1010 | `3526ed49` | `Row` | `lim_(z->0) z**2/z` | `0` |
| 1011 | `74a3be42` | `Row` | `lim_(z->0) conj(z)/z` | `DNE (e**(-2*i*theta) along the ray arg z = theta)` |
| 1012 | `4414fb62` | `Row` | `lim_(z->0) z/conj(z)` | `DNE (e**(2*i*theta))` |
| 1013 | `a2770cc7` | `Row` | `lim_(z->0) Re(z)/\|z\|` | `DNE (cos(theta) along each ray)` |
| 1014 | `14809f29` | `Row` | `lim_(z->0) Re(z)**2/\|z\|` | `0` |
| 1015 | `2aaec966` | `Row` | `lim_(z->0) z * conj(z)/\|z\|` | `0` |
| 1016 | `7189e122` | `Row` | `lim_(z->0) sin(z)/z` | `1` |
| 1017 | `e37ed39d` | `Row` | `lim_(z->0) (e**z - 1)/z` | `1` |
| 1018 | `574bd2e9` | `Row` | `lim_(z->0) (cos z - 1)/z**2` | `-1 / 2` |
| 1019 | `4458af86` | `Row` | `lim_(z->0) log(1 + z)/z` | `1 (principal branch)` |
| 1020 | `8e1cb82e` | `Row` | `lim_(z->0) (1 + z)**(1/z)` | `e (principal branch)` |
| 1021 | `649aabd2` | `Row` | `lim_(z->i) (z**2 + 1)/(z - i)` | `2*i` |
| 1022 | `f485e348` | `Row` | `lim_(z->1) (z**n - 1)/(z - 1)` | `n` |
| 1023 | `38943c88` | `Row` | `lim_(z->z_0) (f(z) - f(z_0))/(z - z_0)` | `f'(z_0) (the complex derivative; independent of direction)` |
| 1024 | `53a76f8f` | `Row` | `lim_(z->0) (e**(1/z))` | `DNE (essential singularity: 0 along the negative real axis, +inf along the positive real axis, bounded along the imaginary axis)` |
| 1025 | `c02e52eb` | `Row` | `lim_(z->0) sin(1/z)` | `DNE (essential singularity: unbounded along the imaginary axis)` |
| 1026 | `a8d09797` | `Row` | `lim_(z->0) z * sin(1/z)` | `DNE for complex z (along z = i*y it equals y*sinh(1/y) -> +inf; along the real axis it tends to 0)` |
| 1027 | `58511c5a` | `Row` | `lim_(z->0) z**2 * e**(1/z)` | `DNE (essential singularity)` |
| 1028 | `8233db47` | `Row` | `lim_(z->0) z * e**(-1/z**2)` | `DNE (essential singularity: 0 along the real axis, +inf along z = i*y since -1/z**2 = 1/y**2)` |
| 1029 | `36ac22da` | `Row` | `lim_(z->inf) e**z` | `DNE (essential singularity at infinity)` |
| 1030 | `1ab09231` | `Row` | `lim_(z->inf) 1/z` | `0` |
| 1031 | `78070563` | `Row` | `lim_(z->inf) z/(z + 1)` | `1` |
| 1032 | `ae2c9e20` | `Row` | `lim_(z->inf) (a*z + b)/(c*z + d)` | `a/c (Mobius map, c != 0)` |
| 1033 | `5a341aa6` | `Row` | `lim_(z->-d/c) (a*z + b)/(c*z + d)` | `inf (ad - bc != 0, pole of the Mobius map)` |
| 1034 | `22432dd5` | `Row` | `lim_(n->inf) (1 + z/n)**n` | `e**z` |
| 1035 | `cb59b286` | `Row` | `lim_(n->inf) (1 + i*x/n)**n` | `e**(i*x) = cos x + i*sin x (x real)` |
| 1036 | `95fb05ed` | `Row` | `lim_(n->inf) z**n` | `0 if \|z\| < 1; 1 if z = 1; DNE if \|z\| = 1, z != 1; inf if \|z\| > 1` |
| | | | **Poles, residues, zeros** | |
| 1037 | `340b9109` | `Row` | `lim_(z->0) z * (1/z)` | `1 (residue of 1/z)` |
| 1038 | `4272c8a7` | `Row` | `lim_(z->0) z * cot(z)` | `1 (cot z has residue 1 at 0)` |
| 1039 | `68453eab` | `Row` | `lim_(z->k*pi) (z - k*pi) * cot(z)` | `1 (k integer)` |
| 1040 | `a538680c` | `Row` | `lim_(z->k*pi) (z - k*pi)/sin(z)` | `(-1)**k` |
| 1041 | `8cc9db80` | `Row` | `lim_(z->0) z**2/sin(z)**2` | `1` |
| 1042 | `1a598c94` | `Row` | `lim_(z->0) (1/z - cot z)` | `0` |
| 1043 | `39d52705` | `Row` | `lim_(z->-n) (z + n) * Gamma(z)` | `(-1)**n / n! (n = 0, 1, 2, ...)` |
| 1044 | `d4af62c9` | `Row` | `lim_(z->1) (z - 1) * zeta(z)` | `1 (zeta has a simple pole at 1 with residue 1)` |
| 1045 | `1f7dbc67` | `Row` | `lim_(z->0) (z * e**z)/(e**z - 1)` | `1` |
| 1046 | `4ba7ea6b` | `Row` | `lim_(z->2*pi*i*k) (z - 2*pi*i*k)/(e**z - 1)` | `1 (k integer)` |
| 1047 | `aaff90e6` | `Row` | `lim_(z->e**(i*theta)) (z**n - 1)/(z - e**(i*theta))` | `n * e**(i*(n - 1)*theta) when e**(i*n*theta) = 1` |
| 1048 | `4c0a1d0c` | `Row` | `lim_(z->inf) z * (e**(1/z) - 1)` | `1` |
| 1049 | `9d040469` | `Row` | `lim_(z->inf) z**2 * (e**(1/z) - 1 - 1/z)` | `1 / 2` |
| 1050 | `a8d2a1f2` | `Row` | `lim_(z->0) (e**z - 1 - z)/z**2` | `1 / 2` |
| 1051 | `29372208` | `Row` | `lim_(z->0) (sin z - z)/z**3` | `-1 / 6` |
| 1052 | `7d0138bb` | `Row` | `lim_(z->0) (tan z - z)/z**3` | `1 / 3` |
| 1053 | `ed2beafb` | `Row` | `lim_(z->0) (cosh z - 1)/z**2` | `1 / 2` |
| 1054 | `d74e17ad` | `Row` | `lim_(z->0) (sqrt(1 + z) - 1)/z` | `1 / 2 (principal branch)` |
| 1055 | `d11eb755` | `Row` | `lim_(z->pi*i) (e**z + 1)/(z - pi*i)` | `-1` |
| 1056 | `8f67942c` | `Row` | `lim_(z->i) (z**2 + 1)/(z**4 - 1)` | `-1 / 2 (cancel z**2 + 1: 1/(z**2 - 1))` |
| | | | **Series, radial, and branch limits** | |
| 1057 | `67c407be` | `Row` | `lim_(r->1-) sum_(n=0..inf) (-1)**n r**n` | `1 / 2 (Abel sum of Grandi's series)` |
| 1058 | `1cd3139f` | `Row` | `lim_(r->1-) sum_(n=1..inf) (-1)**(n-1) r**n / n` | `ln(2)` |
| 1059 | `0ecc0483` | `Row` | `lim_(r->1-) sum_(n=0..inf) (-1)**n r**(2n+1)/(2n + 1)` | `pi / 4` |
| 1060 | `25b2f77c` | `Row` | `lim_(r->1-) (1 - r) * sum_(n=0..inf) a_n r**n` | `L if a_n -> L (Abel summability of convergent sequences)` |
| 1061 | `214f2b44` | `Row` | `lim_(z->1, z in unit disc) (1 - z) * sum_(n>=0) z**n` | `1` |
| 1062 | `f2948ec3` | `Row` | `lim_(y->0+) Log(-x + i*y)` | `ln(x) + i*pi (x > 0)` |
| 1063 | `95937ed5` | `Row` | `lim_(y->0+) Log(-x - i*y)` | `ln(x) - i*pi (x > 0)` |
| 1064 | `433f1fa3` | `Row` | `lim_(y->0+) sqrt(-x + i*y)` | `i*sqrt(x) (principal branch, x > 0)` |
| 1065 | `663d4635` | `Row` | `lim_(y->0+) sqrt(-x - i*y)` | `-i*sqrt(x) (principal branch, x > 0)` |
| 1066 | `8a1fd37a` | `Row` | `lim_(y->0+) 1/(x + i*y)` | `P.V. 1/x - i*pi*delta(x) (distributional)` |
| 1067 | `39fabd21` | `Row` | `lim_(y->0+) Im(1/(x - i*y))/pi` | `delta(x) (Poisson kernel limit)` |


### Part P07 — LIMITS OF INTEGRALS, SUMS, AND SERIES  (leaves 1068..1182)


#### P07.C01 Interchange, Asymptotic, and Summability Theorems  (leaves 1068..1118, 51 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1068 | `6206f8b2` | `Rule` | `Dominated Convergence Theorem: f_n` | `f a.e., \|f_n\| <= g, g in L**1 => integral \|f_n - f\| -> 0 and lim integral f_n = integral f` |
| 1069 | `5f3fdc39` | `Rule` | `Monotone Convergence Theorem (Increasing): 0 <= f_n increasing, f_n` | `f a.e. => lim integral f_n = integral f (value may be +inf)` |
| 1070 | `785724a8` | `Rule` | `Monotone Convergence (Decreasing, Finite Integral)` | `f_n >= 0 decreasing to f a.e. with integral f_1 < inf => lim integral f_n = integral f` |
| 1071 | `12e928bc` | `Rule` | `Fatou's Lemma (General Form): f_n >= 0 measurable => integral liminf f_n <= liminf integral f_n; strict inequality is possible (f_n = n * 1_[0, 1/n]` | `0 a.e., integral = 1)` |
| 1072 | `dda69190` | `Rule` | `Reverse Fatou Lemma` | `f_n <= g with g in L**1 => limsup integral f_n <= integral limsup f_n` |
| 1073 | `21dbac1c` | `Rule` | `Generalized Dominated Convergence: f_n` | `f a.e., \|f_n\| <= g_n, g_n -> g a.e., integral g_n -> integral g < inf => integral f_n -> integral f` |
| 1074 | `654cc106` | `Rule` | `Vitali Convergence Theorem: f_n` | `f a.e. on a finite measure space, (f_n) uniformly integrable <=> f_n -> f in L**1` |
| 1075 | `6576ea02` | `Rule` | `Scheffe's Lemma: f_n >= 0, f_n` | `f a.e., integral f_n -> integral f < inf => \|f_n - f\|_1 -> 0` |
| 1076 | `a22e035e` | `Rule` | `Brezis-Lieb Lemma: f_n` | `f a.e., sup \|f_n\|_p < inf (0 < p < inf) => lim (\|f_n\|_p**p - \|f_n - f\|_p**p) = \|f\|_p**p` |
| 1077 | `9c17099f` | `Rule` | `Counterexample to Interchange (Escape to Infinity): f_n = 1_[n, n+1]` | `0 pointwise, integral f_n = 1 (no integrable dominating function)` |
| 1078 | `31066130` | `Rule` | `Counterexample to Interchange (Concentration): f_n = n * 1_[0, 1/n]` | `0 a.e., integral = 1 for all n (not uniformly integrable)` |
| 1079 | `3bb63fa0` | `Rule` | `Counterexample to Interchange (Riemann): f_n = n*x*(1 - x**2)**n on [0, 1]` | `0 pointwise, integral f_n = n/(2n + 2) -> 1/2` |
| 1080 | `555d485f` | `Rule` | `Uniform Convergence Interchange (Integrals): f_n` | `f uniformly on [a, b] (Riemann integrable f_n) => lim integral(a..b) f_n = integral(a..b) f` |
| 1081 | `227fc517` | `Rule` | `Differentiation Interchange: f_n differentiable, f_n'` | `g uniformly, f_n(x_0) converges => f_n -> f uniformly with f' = g` |
| 1082 | `2d45aa31` | `Rule` | `Interchange of Limit and Sum (Tannery's Theorem): \|a_k(n)\| <= M_k with sum M_k < inf and a_k(n)` | `a_k as n -> inf => lim_(n) sum_k a_k(n) = sum_k a_k` |
| 1083 | `4d4597ba` | `Rule` | `Weierstrass M-Test and Limits` | `\|f_k(x)\| <= M_k, sum M_k < inf => sum f_k converges uniformly; limits of the summands (continuity) pass to the sum` |
| 1084 | `f641e663` | `Rule` | `Dini's Theorem` | `f_n continuous, monotone in n, converging pointwise to a continuous f on a compact set => the convergence is uniform` |
| 1085 | `f08067e2` | `Rule` | `Arzela-Ascoli Theorem` | `an equicontinuous, uniformly bounded sequence of functions on a compact metric space has a uniformly convergent subsequence` |
| 1086 | `9e8c3857` | `Rule` | `Leibniz Integral Rule (Parameter Differentiation)` | `d/dt integral(a(t)..b(t)) f(x,t) dx = f(b,t) b' - f(a,t) a' + integral(a..b) df/dt dx (f, df/dt continuous)` |
| 1087 | `3272ef25` | `Rule` | `Continuity of Parametric Integrals` | `F(t) = integral f(x, t) dx is continuous at t_0 if f(x, .) is continuous at t_0 a.e. and \|f(x, t)\| <= g(x) in L**1` |
| 1088 | `e9321f0d` | `Rule` | `Riemann Sums as Limits` | `lim_(n->inf) (1/n) sum_(k=1..n) f(k/n) = integral(0..1) f(x) dx for f Riemann integrable on [0, 1]` |
| 1089 | `e2cd81c9` | `Rule` | `General Riemann Sum Limit` | `lim_(\|P\|->0) sum f(t_i) (x_i - x_(i-1)) = integral(a..b) f for Riemann integrable f, all tags t_i` |
| 1090 | `7799b97a` | `Rule` | `Darboux Sums` | `lower sum L(P) increases, upper sum U(P) decreases under refinement; f integrable <=> inf U - sup L = 0` |
| 1091 | `985931fe` | `Rule` | `Riemann-Lebesgue Lemma` | `f in L**1(R) => lim_(\|xi\|->inf) integral f(x) e**(-i*xi*x) dx = 0` |
| 1092 | `ee9f7c78` | `Rule` | `Riemann-Lebesgue (Fourier Coefficients): f in L**1(T) => c_n(f)` | `0 as \|n\| -> inf` |
| 1093 | `02ed7aa8` | `Rule` | `Laplace's Method (Interior Maximum): integral(a..b) e**(M*phi(x)) g(x) dx ~ g(x_0) * sqrt(2*pi/(M*\|phi''(x_0)\|)) * e**(M*phi(x_0)) as M` | `inf (phi has unique non-degenerate maximum at x_0 in (a, b), g(x_0) != 0, g continuous)` |
| 1094 | `a92ac68e` | `Rule` | `Laplace's Method (Endpoint Maximum)` | `integral(a..b) e**(M*phi(x)) g(x) dx ~ g(a) * e**(M*phi(a)) / (M*\|phi'(a)\|) if the maximum is at x = a with phi'(a) < 0` |
| 1095 | `758c409f` | `Rule` | `Laplace Method with Cubic or Higher Degeneracy` | `phi(x) = phi(x_0) - c*(x - x_0)**(2k) => integral ~ g(x_0) * 2*Gamma(1/(2k)) / (2k*(M*c)**(1/(2k))) * e**(M*phi(x_0))` |
| 1096 | `cce02277` | `Rule` | `Stationary Phase: integral g(x) e**(i*lambda*phi(x)) dx ~ g(x_0) * sqrt(2*pi/(lambda*\|phi''(x_0)\|)) * e**(i*lambda*phi(x_0) + i*(pi/4)*sign(phi''(x_0))) at a non-degenerate stationary point as lambda` | `inf` |
| 1097 | `5598119a` | `Rule` | `Method of Steepest Descent` | `deform the contour through the saddle point z_0 of phi (phi'(z_0) = 0) along the path of steepest descent of Re phi` |
| 1098 | `13d88b70` | `Rule` | `Watson's Lemma: integral(0..T) t**(alpha) f(t) e**(-x*t) dt with f(t) ~ sum_(n) a_n t**(n*beta) as t` | `0+ => asymptotic series sum_(n) a_n * Gamma(alpha + n*beta + 1) / x**(alpha + n*beta + 1) as x -> +inf (alpha > -1)` |
| 1099 | `15bc1dc7` | `Rule` | `Abel's Theorem (Series)` | `sum a_n converges => lim_(x->1-) sum a_n x**n = sum a_n (power series radius 1)` |
| 1100 | `4fc029b7` | `Rule` | `Tauber's Theorem: lim_(x->1-) sum a_n x**n = S and n*a_n` | `0 => sum a_n = S` |
| 1101 | `842767e9` | `Rule` | `Hardy-Littlewood Tauberian Theorem: a_n >= 0, sum a_n x**n ~ 1/(1 - x) as x` | `1- => sum_(k<=n) a_k ~ n` |
| 1102 | `7c292bd2` | `Rule` | `Karamata Tauberian Theorem: a_n >= 0, sum a_n e**(-s*n) ~ C * s**(-rho) as s` | `0+ => sum_(k<=n) a_k ~ C*n**rho/Gamma(rho + 1) (rho >= 0)` |
| 1103 | `e8a17a37` | `Rule` | `Wiener-Ikehara Theorem` | `a_n >= 0, F(s) = sum a_n/n**s converges for Re s > 1 and extends continuously to Re s >= 1 except for a simple pole at s = 1 with residue c => sum_(n<=x) a_n ~ c*x` |
| 1104 | `12faf9ab` | `Rule` | `Cesaro Summability: s_n = sum_(k<=n) a_k, sigma_n = (s_0 + ... + s_n)/(n+1)` | `S => (C,1)-sum = S; convergent series are Cesaro summable to the same value (regularity)` |
| 1105 | `59726a84` | `Rule` | `Abel-Cesaro Hierarchy` | `convergent => Cesaro (C,1) summable => Abel summable, with the same value; none of the reverse implications holds in general` |
| 1106 | `fcacc6db` | `Rule` | `Borel Summability` | `sum a_n is Borel summable if lim_(x->inf) e**(-x) sum_(n) s_n x**n/n! exists (s_n = partial sums), and equals that limit` |
| 1107 | `b70ce1e1` | `Rule` | `Euler Transform and Binomial Means: lim_(n->inf) 2**(-n) sum_(k=0..n) C(n,k) s_k = S for convergent s_n` | `S (Euler (E,1) mean is regular)` |
| 1108 | `7a27c171` | `Rule` | `Silverman-Toeplitz Theorem: the matrix summation method (t_(nk)) is regular (maps convergent sequences to convergent with same limit) <=> sum_k \|t_(nk)\| bounded, t_(nk)` | `0 for each k, sum_k t_(nk) -> 1` |
| 1109 | `d4b39290` | `Rule` | `Euler-Maclaurin Limit Form: sum_(k=a..b) f(k) = integral(a..b) f + (f(a) + f(b))/2 + sum_(j=1..m) B_(2j)/(2j)! (f^(2j-1)(b) - f^(2j-1)(a)) + R_m (asymptotic limit relation as b` | `inf)` |
| 1110 | `fa535c58` | `Rule` | `Integral Comparison Constant` | `lim_(N->inf) (sum_(k=1..N) f(k) - integral(1..N) f) exists for f positive decreasing and gives e.g. gamma_E for f = 1/x` |
| 1111 | `e4c8077c` | `Rule` | `Convolution Approximation (Approximate Identity): phi_eps(x) = eps**(-n) phi(x/eps), phi >= 0, integral phi = 1 => phi_eps * f` | `f in L**p (1 <= p < inf) and uniformly for f uniformly continuous bounded` |
| 1112 | `a0ade624` | `Rule` | `Lebesgue Differentiation Theorem` | `f in L**1_loc(R**n) => lim_(r->0) (1/\|B_r(x)\|) integral over B_r(x) f = f(x) for a.e. x` |
| 1113 | `ce0a8d21` | `Rule` | `Fundamental Theorem Limit Form` | `F(x) = integral(a..x) f, f continuous at x_0 => F'(x_0) = lim_(h->0) (1/h) integral(x_0..x_0+h) f = f(x_0)` |
| 1114 | `6e7a65a6` | `Rule` | `Mollifier Limit: f_eps = rho_eps * f is smooth, f_eps` | `f in L**p, uniformly on compacts if f is continuous` |
| 1115 | `4e736b4f` | `Rule` | `Law of Small Numbers (Poisson Limit of Binomial): n*p_n` | `lambda => C(n,k) p_n**k (1 - p_n)**(n-k) -> e**(-lambda) lambda**k / k!` |
| 1116 | `6c725582` | `Rule` | `Mean Value Limit of Integrals` | `lim_(n->inf) integral(0..1) x**n f(x) dx = 0 for bounded f; lim_(n->inf) n * integral(0..1) x**n f(x) dx = f(1) for f continuous at 1` |
| 1117 | `a132d7c0` | `Rule` | `Dirac Approximation by x**n` | `(n + 1) * x**n on [0, 1] approximates delta at x = 1: lim_(n->inf) (n + 1) integral(0..1) x**n f(x) dx = f(1) for f continuous at 1` |
| 1118 | `5cb8021f` | `Rule` | `Integral Mean Limit` | `lim_(p->inf) (integral \|f\|**p dmu)**(1/p) = ess sup \|f\| (finite measure, f in L**inf); lim_(p->0+) ((1/mu(X)) integral \|f\|**p)**(1/p) = exp((1/mu(X)) integral ln\|f\|) (geometric mean)` |


#### P07.C02 Limits of Integrals and Sums Table  (leaves 1119..1182, 64 leaves)

| ord | key | kind | expression | limit (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Riemann sums and Cesaro-type sums** | |
| 1119 | `b30fe55e` | `Row` | `lim_(n->inf) (1/n) * sum_(k=1..n) k/n` | `1 / 2` |
| 1120 | `b4885e99` | `Row` | `lim_(n->inf) (1/n) * sum_(k=1..n) (k/n)**2` | `1 / 3` |
| 1121 | `32ee4b27` | `Row` | `lim_(n->inf) (1/n) * sum_(k=1..n) sqrt(k/n)` | `2 / 3` |
| 1122 | `d14fe274` | `Row` | `lim_(n->inf) (1/n) * sum_(k=1..n) e**(k/n)` | `e - 1` |
| 1123 | `e8e833c5` | `Row` | `lim_(n->inf) (1/n) * sum_(k=1..n) 1/(1 + k/n)` | `ln(2)` |
| 1124 | `88b78b88` | `Row` | `lim_(n->inf) (1/n) * sum_(k=1..n) sin(pi*k/n)` | `2 / pi` |
| 1125 | `24ce8e00` | `Row` | `lim_(n->inf) (1/n) * sum_(k=1..n) 1/(1 + (k/n)**2)` | `pi / 4` |
| 1126 | `a1573728` | `Row` | `lim_(n->inf) sum_(k=1..n) 1/sqrt(n**2 + k**2)` | `ln(1 + sqrt(2)) = asinh(1)` |
| 1127 | `b8e9f00f` | `Row` | `lim_(n->inf) sum_(k=1..n) n/(n**2 + k**2)` | `pi / 4` |
| 1128 | `8a57cb00` | `Row` | `lim_(n->inf) sum_(k=1..n) k/(n**2 + k**2)` | `ln(2) / 2` |
| 1129 | `3a98a4de` | `Row` | `lim_(n->inf) sum_(k=1..n) 1/(n + k)` | `ln(2)` |
| 1130 | `38a1fc08` | `Row` | `lim_(n->inf) sum_(k=1..n) k**p / n**(p + 1)` | `1 / (p + 1) (p > -1)` |
| 1131 | `84e401f3` | `Row` | `lim_(n->inf) (1/n) * sum_(k=1..n) ln(k/n)` | `-1` |
| 1132 | `52bea70b` | `Row` | `lim_(n->inf) (n!)**(1/n) / n` | `1 / e (via (1/n) * sum ln(k/n) -> -1)` |
| 1133 | `00f9cb9a` | `Row` | `lim_(n->inf) (1/n) * sum_(k=0..n-1) (k/n)**p` | `1 / (p + 1) (p > -1)` |
| 1134 | `f2ee5c9e` | `Row` | `lim_(n->inf) (1/n**2) * sum_(k=1..n) k * sin(k/n)` | `sin(1) - cos(1)` |
| 1135 | `4ed9536d` | `Row` | `lim_(n->inf) (1/n) * sum_(k=1..n) f(a + k*(b - a)/n) * (b - a)` | `integral(a..b) f(x) dx (f Riemann integrable)` |
| 1136 | `db3f5503` | `Row` | `lim_(n->inf) (1/n) * sum_(k=1..n) cos(k*pi/n)**2` | `1 / 2` |
| 1137 | `28e78b03` | `Row` | `lim_(n->inf) (1/n) * sum_(k=1..n) f(k*alpha mod 1)` | `integral(0..1) f (alpha irrational, f Riemann integrable: Weyl equidistribution)` |
| 1138 | `29c65d33` | `Row` | `lim_(N->inf) (1/N) sum_(n=1..N) a_n` | `L if a_n -> L (Cesaro)` |
| 1139 | `64b8a236` | `Row` | `lim_(n->inf) (a_1 * a_2 * ... * a_n)**(1/n)` | `L if a_n -> L > 0 (geometric Cesaro mean)` |
| 1140 | `7b3c5598` | `Row` | `lim_(n->inf) n / (1/a_1 + ... + 1/a_n)` | `L if a_n -> L > 0 (harmonic Cesaro mean)` |
| 1141 | `351cf5a4` | `Row` | `lim_(n->inf) (a_1 + ... + a_n)/n - (a_1 * ... * a_n)**(1/n)` | `0 if a_n converges to a positive limit` |
| | | | **Integrals depending on a parameter (limits)** | |
| 1142 | `f52cdda9` | `Row` | `lim_(n->inf) integral(0..1) x**n dx` | `0` |
| 1143 | `97ccc2f5` | `Row` | `lim_(n->inf) n * integral(0..1) x**n dx` | `1` |
| 1144 | `abec4bf8` | `Row` | `lim_(n->inf) integral(0..1) n * x**n * f(x) dx` | `f(1) (f continuous at 1)` |
| 1145 | `12ace348` | `Row` | `lim_(n->inf) integral(0..1) x**n * sin(x) dx` | `0` |
| 1146 | `52022f8f` | `Row` | `lim_(n->inf) integral(0..pi/2) sin(x)**n dx` | `0` |
| 1147 | `e76456ec` | `Row` | `lim_(n->inf) sqrt(n) * integral(0..pi/2) sin(x)**n dx` | `sqrt(pi / 2)` |
| 1148 | `a38f221f` | `Row` | `lim_(n->inf) integral(0..inf) e**(-n*x) f(x) dx * n` | `f(0) (f continuous at 0, bounded by polynomial growth)` |
| 1149 | `8c657be7` | `Row` | `lim_(n->inf) n * integral(0..1) (1 - x)**n f(x) dx` | `f(0) (f continuous at 0)` |
| 1150 | `5ab63dfd` | `Row` | `lim_(n->inf) integral(0..1) (1 + x/n)**n dx` | `e - 1` |
| 1151 | `20bbe818` | `Row` | `lim_(n->inf) integral(0..n) (1 - x/n)**n dx` | `1` |
| 1152 | `8b7f77fe` | `Row` | `lim_(n->inf) integral(0..n) (1 - x/n)**n x**(s-1) dx` | `Gamma(s) (Re s > 0)` |
| 1153 | `92252a6f` | `Row` | `lim_(n->inf) integral(0..1) n*x**(n-1) * f(x) dx` | `f(1) (f continuous at 1)` |
| 1154 | `63c03dfa` | `Row` | `lim_(n->inf) integral(0..1) sin(n*x) dx` | `0` |
| 1155 | `c7ddc6d0` | `Row` | `lim_(n->inf) integral(0..2*pi) f(x)*cos(n*x) dx` | `0 (f in L**1)` |
| 1156 | `f0561b8a` | `Row` | `lim_(n->inf) integral(0..1) \|sin(n*x)\| dx` | `2 / pi (weak limit of \|sin(n x)\| is its mean 2/pi)` |
| 1157 | `dcafd3c5` | `Row` | `lim_(n->inf) integral(0..1) f(x) * \|sin(n*x)\| dx` | `(2/pi) * integral(0..1) f (f in L**1)` |
| 1158 | `759fa115` | `Row` | `lim_(n->inf) integral(0..1) f(x) * sin(n*x)**2 dx` | `(1/2) * integral(0..1) f` |
| 1159 | `604bc024` | `Row` | `lim_(n->inf) integral(0..1) f(x) * g(n*x) dx` | `(integral(0..1) g) * integral(0..1) f (g 1-periodic integrable, f in L**1)` |
| 1160 | `3e67f4cd` | `Row` | `lim_(n->inf) integral(0..1) n * x**n dx` | `1` |
| 1161 | `2c1b420f` | `Row` | `lim_(n->inf) integral(0..inf) sin(x)/x * e**(-x/n) dx` | `pi / 2` |
| 1162 | `37bb69d2` | `Row` | `lim_(n->inf) integral(-inf..inf) e**(-x**2) * cos(n*x) dx` | `0 (equals sqrt(pi) * e**(-n**2/4))` |
| 1163 | `64fb2f0d` | `Row` | `lim_(n->inf) integral(-inf..inf) (1 + x**2/n)**(-(n+1)/2) dx` | `sqrt(2*pi) (Student-t kernel -> Gaussian kernel e**(-x**2/2))` |
| 1164 | `f36d6805` | `Row` | `lim_(n->inf) integral(0..inf) x**n e**(-x) dx / (n! )` | `1` |
| 1165 | `e4c22464` | `Row` | `lim_(t->0+) integral(0..inf) e**(-t*x) sin(x)/x dx` | `pi / 2` |
| 1166 | `3983adb9` | `Row` | `lim_(t->0+) integral(0..inf) e**(-t*x**2) dx * sqrt(t)` | `sqrt(pi) / 2` |
| 1167 | `6ff8390e` | `Row` | `lim_(a->0+) integral(-inf..inf) a/(pi*(x**2 + a**2)) f(x) dx` | `f(0) (f bounded continuous at 0: Poisson kernel)` |
| | | | **Laplace's method asymptotics (M -> +inf)** | |
| 1168 | `cf70312c` | `Row` | `integral(-inf..inf) e**(-M*x**2/2) dx` | `sqrt(2*pi/M) (exact)` |
| 1169 | `4c9d65fd` | `Row` | `integral(0..inf) e**(-M*x) g(x) dx` | `g(0)/M + g'(0)/M**2 + ... (Watson, g smooth at 0)` |
| 1170 | `450dc887` | `Row` | `integral(0..1) x**M dx = 1/(M + 1)` | `~ 1/M` |
| 1171 | `cd55086f` | `Row` | `integral(0..1) e**(-M*x**2) dx` | `~ (1/2) * sqrt(pi/M)` |
| 1172 | `66631dbd` | `Row` | `integral(0..pi/2) e**(-M*sin(x)**2) dx` | `~ (1/2) * sqrt(pi/M)` |
| 1173 | `044f4c68` | `Row` | `integral(0..pi) e**(M*cos(x)) dx` | `~ e**M * sqrt(pi/(2*M))` |
| 1174 | `071231ec` | `Row` | `integral(0..2*pi) e**(M*cos(x)) dx = 2*pi*I_0(M)` | `~ e**M * sqrt(2*pi/M)` |
| 1175 | `dbdf7e75` | `Row` | `integral(0..inf) x**M * e**(-x) dx = Gamma(M + 1)` | `~ sqrt(2*pi*M) * (M/e)**M (Stirling via Laplace)` |
| 1176 | `c882c4e7` | `Row` | `integral(0..1) (1 - x**2)**M dx` | `~ sqrt(pi/(4*M))` |
| 1177 | `60a9e2e1` | `Row` | `integral(-inf..inf) e**(-M*x**4) dx` | `2*Gamma(5/4) * M**(-1/4) = Gamma(1/4) * M**(-1/4) / 2 (exact)` |
| 1178 | `b091f423` | `Row` | `integral(0..inf) e**(-M*(x + 1/x)) dx/x = 2*K_0(2*M)` | `~ sqrt(pi/M) * e**(-2*M) (equivalently K_0(2M) ~ sqrt(pi/(4*M)) e**(-2M))` |
| 1179 | `d59023a6` | `Row` | `integral(0..inf) e**(-M*sinh(x)) dx` | `~ 1/M` |
| 1180 | `988272d9` | `Row` | `integral(0..1) t**(a - 1) * (1 - t)**(b - 1) * e**(-M*t) dt` | `~ Gamma(a) / M**a (a > 0)` |
| 1181 | `69a41bcf` | `Row` | `integral(-inf..inf) e**(i*M*x**2) dx` | `sqrt(pi/M) * e**(i*pi/4) (Fresnel, exact)` |
| 1182 | `a280eade` | `Row` | `integral(-inf..inf) e**(i*M*(x**3/3 - x)) dx` | `2*pi * M**(-1/3) * Ai(-M**(2/3)) (exact scaling identity; decays like M**(-1/2) with oscillation)` |


### Part P08 — DISTRIBUTIONAL LIMITS AND NASCENT DELTA FAMILIES  (leaves 1183..1236)


#### P08.C01 Distributional Convergence Rules  (leaves 1183..1206, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1183 | `31e96e92` | `Rule` | `Weak-* Convergence of Distributions: T_n` | `T in D'(R**d) <=> T_n(phi) -> T(phi) for every test function phi in C_c**inf` |
| 1184 | `29b69e94` | `Rule` | `Nascent Delta Criterion: phi_eps >= 0, integral phi_eps = 1, mass outside every fixed ball` | `0 as eps -> 0+ => phi_eps -> delta in D' and phi_eps * f -> f for f bounded continuous` |
| 1185 | `ef5735f0` | `Rule` | `Approximate Identity Theorem: phi_eps = eps**(-d) phi(x/eps), phi in L**1, integral phi = 1 => phi_eps * f` | `f in L**p (1 <= p < inf) and locally uniformly for continuous f` |
| 1186 | `1141f943` | `Rule` | `Scaling of Delta` | `delta(a*x) = delta(x)/\|a\| (a != 0); delta(g(x)) = sum over simple zeros x_i of delta(x - x_i)/\|g'(x_i)\|` |
| 1187 | `a04bba8f` | `Rule` | `Derivative of Heaviside` | `H'(x) = delta(x) in D'; derivative of sign(x) is 2*delta(x); derivative of \|x\| is sign(x)` |
| 1188 | `382c36fe` | `Rule` | `Sokhotski-Plemelj Formula (Distributions)` | `lim_(eps->0+) 1/(x +- i*eps) = P.V. 1/x -+ i*pi*delta(x) in D'(R)` |
| 1189 | `5035392e` | `Rule` | `Sokhotski-Plemelj for Contour Integrals` | `lim_(z->t+-) (1/(2*pi*i)) integral_C f(s)/(s - z) ds = +-(1/2) f(t) + (1/(2*pi*i)) P.V. integral_C f(s)/(s - t) ds (f Holder continuous)` |
| 1190 | `fbfa4a1c` | `Rule` | `Principal Value Distribution` | `P.V.(1/x)(phi) = lim_(eps->0+) integral over \|x\| > eps of phi(x)/x dx = integral(0..inf) (phi(x) - phi(-x))/x dx` |
| 1191 | `d4fc9a88` | `Rule` | `Finite Part (Hadamard)` | `F.P.(1/x**2)(phi) = lim_(eps->0+) (integral over \|x\| > eps phi(x)/x**2 dx - 2*phi(0)/eps); equals -(P.V. 1/x)' in D'` |
| 1192 | `80f6432e` | `Rule` | `Fourier Transform Limits of Delta` | `F[delta] = 1; F[1] = 2*pi*delta; F[e**(i*a*x)] = 2*pi*delta(xi - a) (convention integral f e**(-i*xi*x) dx)` |
| 1193 | `e477e461` | `Rule` | `Poisson Summation Distribution` | `sum_(n in Z) delta(x - n) = sum_(k in Z) e**(2*pi*i*k*x) in D'(R) (Dirac comb is self-dual under the Fourier transform)` |
| 1194 | `cc9d25e8` | `Rule` | `Fourier Series Converges in D': for f in L**1(T) the partial sums S_N f` | `f in D'(T) and Fejer means sigma_N f -> f in L**1` |
| 1195 | `650c0157` | `Rule` | `Oscillatory Limits in D': e**(i*n*x)` | `0 in D' as n -> inf (Riemann-Lebesgue); sin(n*x)/x -> pi*delta(x)` |
| 1196 | `b120dbb9` | `Rule` | `Weak Limits of Oscillating Functions: sin(n*x)**2` | `1/2, cos(n*x) -> 0, \|sin(n*x)\| -> 2/pi in the weak-* sense; a weak limit of a nonlinear function is not the function of the weak limit` |
| 1197 | `c8ca3907` | `Rule` | `Compensated Compactness Limit: weak limits commute with products only under extra structure (div-curl lemma): u_n` | `u, v_n -> v weakly with div u_n, curl v_n compact in H**(-1) => u_n . v_n -> u . v in D'` |
| 1198 | `0a8762a1` | `Rule` | `Heat Kernel Limit: G_t(x) = (4*pi*t)**(-d/2) e**(-\|x\|**2/(4t))` | `delta in D' as t -> 0+; u = G_t * f solves u_t = Laplacian u, u(t) -> f` |
| 1199 | `559ddbdd` | `Rule` | `Poisson Kernel Limit: P_y(x) = y/(pi*(x**2 + y**2))` | `delta in D'(R) as y -> 0+; harmonic extension u(x, y) = P_y * f -> f as y -> 0+` |
| 1200 | `630db534` | `Rule` | `Schrodinger / Free Evolution Limit: e**(i*t*Laplacian) f` | `f as t -> 0 in L**2; its kernel is not an approximate identity (oscillatory, not positive)` |
| 1201 | `a5312ef6` | `Rule` | `Gaussian Limit of Large Variance: N(0, sigma**2) density` | `0 locally uniformly as sigma -> inf (not a delta); as sigma -> 0 it -> delta` |
| 1202 | `8900d923` | `Rule` | `Distributional Limit of Power Functions: x_+**s/Gamma(s + 1)` | `delta(x) as s -> -1 (analytic continuation in s of the homogeneous distribution)` |
| 1203 | `f6a2ff5e` | `Rule` | `Regularization of Powers` | `x_+**a has poles at a = -1, -2, ... with residue delta^(k-1)(x)/(k-1)! at a = -k` |
| 1204 | `f51e3c03` | `Rule` | `Weak Convergence of Measures: mu_n` | `mu weakly <=> integral f dmu_n -> integral f dmu for all bounded continuous f (vague: f in C_c; narrow = weak for probability measures)` |
| 1205 | `72788d7b` | `Rule` | `Prokhorov's Theorem` | `a family of probability measures on a Polish space is relatively weakly compact <=> it is tight` |
| 1206 | `d70752ea` | `Rule` | `Schwartz Kernel and Limits: a sequence of continuous linear maps T_n: D` | `D' converging pointwise has a continuous limit (Banach-Steinhaus for barrelled spaces)` |


#### P08.C02 Nascent Delta Families Table  (leaves 1207..1236, 30 leaves)

| ord | key | kind | expression | limit as eps -> 0+ (or parameter limit) |
|---:|:---|:---|:---|:---|
| | | | **Standard nascent deltas on R** | |
| 1207 | `6117226e` | `Row` | `(1/pi) * eps / (x**2 + eps**2)` | `delta(x) (Poisson / Cauchy kernel)` |
| 1208 | `c4dd732f` | `Row` | `(1/sqrt(4*pi*eps)) * e**(-x**2/(4*eps))` | `delta(x) (heat kernel, variance 2*eps)` |
| 1209 | `991d50a2` | `Row` | `(1/(eps*sqrt(2*pi))) * e**(-x**2/(2*eps**2))` | `delta(x) (Gaussian, standard deviation eps)` |
| 1210 | `7be2dcc8` | `Row` | `(1/(2*eps)) * 1_(\|x\| < eps)` | `delta(x) (box kernel)` |
| 1211 | `79505da4` | `Row` | `(1/eps) * max(0, 1 - \|x\|/eps)` | `delta(x) (triangle / hat kernel)` |
| 1212 | `06a0b9f1` | `Row` | `(1/(2*eps)) * e**(-\|x\|/eps)` | `delta(x) (Laplace kernel)` |
| 1213 | `95cb74ec` | `Row` | `sin(x/eps)/(pi*x)` | `delta(x) (Dirichlet / sinc kernel, not positive)` |
| 1214 | `4577a234` | `Row` | `(1/(2*pi*eps)) * (sin(x/(2*eps))/(x/(2*eps)))**2` | `delta(x) (Fejer-type kernel on R, mass 1)` |
| 1215 | `576d93eb` | `Row` | `(1/(4*eps)) * sech(x/(2*eps))**2` | `delta(x) (logistic kernel, integral 1)` |
| 1216 | `0636d20c` | `Row` | `1/(eps*(e**(x/eps) + 2 + e**(-x/eps)))` | `delta(x) (same as logistic)` |
| 1217 | `a4e86dfe` | `Row` | `eps**(-1) * phi(x/eps), phi >= 0, integral phi = 1` | `delta(x) (any rescaled bump)` |
| 1218 | `3f84455d` | `Row` | `(n/sqrt(pi)) * e**(-n**2*x**2) (n -> inf)` | `delta(x)` |
| 1219 | `9348e870` | `Row` | `(n/2) * e**(-n*\|x\|)` | `delta(x) (n -> inf)` |
| 1220 | `238ca923` | `Row` | `n / (pi * (1 + n**2*x**2))` | `delta(x) (n -> inf)` |
| 1221 | `3ca77491` | `Row` | `(1 - cos(n*x))/(pi*n*x**2)` | `delta(x) (n -> inf, Fejer on R)` |
| 1222 | `db62d3cd` | `Row` | `(n + 1) * x**n 1_[0,1]` | `delta(x - 1) (n -> inf)` |
| 1223 | `d8b6008a` | `Row` | `n * 1_[0, 1/n](x)` | `delta(x) in D'(R) (one-sided box, mass 1)` |
| | | | **Nascent deltas on the circle and half-line** | |
| 1224 | `f674ff91` | `Row` | `P_r(theta) = (1 - r**2)/(1 - 2*r*cos(theta) + r**2) / (2*pi)` | `delta_periodic(theta) as r -> 1- (Poisson kernel of the disc)` |
| 1225 | `8d8877b4` | `Row` | `F_N(theta) = (1/N) * (sin(N*theta/2)/sin(theta/2))**2 / (2*pi)` | `delta_periodic(theta) as N -> inf (Fejer kernel, positive)` |
| 1226 | `12847e4e` | `Row` | `D_N(theta) = sin((N + 1/2)*theta)/(2*pi*sin(theta/2))` | `delta_periodic(theta) in D' as N -> inf (Dirichlet kernel, not an approximate identity in L**1)` |
| 1227 | `575155aa` | `Row` | `sum_(n in Z) e**(-n**2*t) * e**(i*n*x) / (2*pi)` | `delta_periodic(x) as t -> 0+ (periodic heat kernel)` |
| | | | **Nascent derivatives and powers** | |
| 1228 | `370879c2` | `Row` | `d/dx of (1/pi)*eps/(x**2 + eps**2)` | `delta'(x) as eps -> 0+ (derivative of a nascent delta)` |
| 1229 | `61435942` | `Row` | `x/(x**2 + eps**2)` | `P.V. 1/x as eps -> 0+` |
| 1230 | `bcf5cac7` | `Row` | `Re 1/(x + i*eps)` | `P.V. 1/x as eps -> 0+` |
| 1231 | `691000ee` | `Row` | `Im 1/(x - i*eps) / pi` | `delta(x) as eps -> 0+` |
| 1232 | `28557535` | `Row` | `(1/(2*pi*i)) * (1/(x - i*eps) - 1/(x + i*eps))` | `delta(x) as eps -> 0+` |
| 1233 | `78ea9caa` | `Row` | `(eps/2) * \|x\|**(eps - 1) * 1_(\|x\| < 1)` | `delta(x) as eps -> 0+ (mass exactly 1 on (-1, 1))` |
| 1234 | `c20ca076` | `Row` | `(x**2 + eps**2)**(-1) * eps/pi` | `delta(x) (same as Poisson)` |
| 1235 | `199a1654` | `Row` | `x_+**s / Gamma(s + 1)` | `delta(x) as s -> -1` |
| 1236 | `1f6070b3` | `Row` | `ln(x**2 + eps**2)` | `ln\|x\|**2 in D' as eps -> 0+ (locally integrable limit)` |


### Part P09 — TOPOLOGICAL, ORDER-THEORETIC, AND CATEGORICAL LIMITS  (leaves 1237..1340)


#### P09.C01 Topological and Categorical Limit Rules  (leaves 1237..1299, 63 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1237 | `eb0f7b8a` | `Rule` | `Limsup and Liminf of Real Sequences` | `limsup a_n = inf_N sup_(n>=N) a_n = lim_N sup_(n>=N) a_n; liminf a_n = sup_N inf_(n>=N) a_n; both exist in [-inf, +inf]` |
| 1238 | `e3e30b0d` | `Rule` | `Limsup/Liminf Characterisation of Convergence` | `lim a_n exists in [-inf, +inf] <=> limsup a_n = liminf a_n; limsup is the largest and liminf the smallest subsequential limit` |
| 1239 | `b23178cf` | `Rule` | `Limsup Arithmetic` | `limsup (a_n + b_n) <= limsup a_n + limsup b_n; liminf (a_n + b_n) >= liminf a_n + liminf b_n; limsup (-a_n) = -liminf a_n (whenever sums are defined)` |
| 1240 | `95678902` | `Rule` | `Limsup of Products` | `a_n, b_n >= 0 => limsup (a_n * b_n) <= (limsup a_n)(limsup b_n) (not both 0 and inf); equality if one sequence converges to a positive limit` |
| 1241 | `eb1429c6` | `Rule` | `Limsup Ratio-Root Inequality` | `liminf \|a_(n+1)/a_n\| <= liminf \|a_n\|**(1/n) <= limsup \|a_n\|**(1/n) <= limsup \|a_(n+1)/a_n\|` |
| 1242 | `082604ed` | `Rule` | `Limsup and Liminf of Functions` | `limsup_(x->a) f(x) = lim_(r->0+) sup_(0<\|x-a\|<r) f(x); f has a limit at a <=> limsup = liminf` |
| 1243 | `89edca5d` | `Rule` | `Upper and Lower Semicontinuity` | `f is upper semicontinuous at a <=> limsup_(x->a) f(x) <= f(a); lower semicontinuous <=> liminf >= f(a); continuous <=> both` |
| 1244 | `9253240d` | `Rule` | `Set-Theoretic Limsup and Liminf` | `limsup A_n = intersection_N union_(n>=N) A_n (infinitely often); liminf A_n = union_N intersection_(n>=N) A_n (eventually always); liminf A_n subset limsup A_n` |
| 1245 | `9d18ff76` | `Rule` | `Set Limits and Indicators` | `1_(limsup A_n) = limsup 1_(A_n), 1_(liminf A_n) = liminf 1_(A_n); lim A_n exists iff 1_(A_n) converges pointwise` |
| 1246 | `a59e6e9e` | `Rule` | `Continuity of Measure` | `A_n increasing => mu(union A_n) = lim mu(A_n); A_n decreasing with mu(A_1) < inf => mu(intersection A_n) = lim mu(A_n)` |
| 1247 | `82ba24c6` | `Rule` | `Fatou for Sets` | `mu(liminf A_n) <= liminf mu(A_n); mu(limsup A_n) >= limsup mu(A_n) if mu(union A_n) < inf` |
| 1248 | `b4edae3b` | `Rule` | `Borel-Cantelli Lemma 1` | `sum P(A_n) < inf => P(limsup A_n) = 0` |
| 1249 | `b5edafce` | `Rule` | `Borel-Cantelli Lemma 2` | `A_n independent and sum P(A_n) = inf => P(limsup A_n) = 1` |
| 1250 | `340bbe83` | `Rule` | `Kolmogorov Zero-One Law` | `tail events of independent random variables have probability 0 or 1` |
| 1251 | `8ee721c1` | `Rule` | `Net and Filter Convergence: x_alpha` | `x in a topological space <=> every neighbourhood of x contains the net eventually; filter F -> x <=> F contains the neighbourhood filter of x` |
| 1252 | `a9f02b9f` | `Rule` | `Compactness via Limits` | `a space is compact <=> every net has a convergent subnet <=> every ultrafilter converges; in metric spaces <=> every sequence has a convergent subsequence` |
| 1253 | `e7d4c39e` | `Rule` | `Cluster Points` | `x is a cluster point of a sequence if every neighbourhood of x contains infinitely many terms; limit points of subsequences = cluster points in first countable spaces` |
| 1254 | `cc15bcf3` | `Rule` | `Hausdorff Characterisation` | `X is Hausdorff <=> every net (filter) converges to at most one point` |
| 1255 | `ecf1003e` | `Rule` | `Closure via Limits` | `x in closure(A) <=> there is a net in A converging to x (a sequence suffices in first countable spaces)` |
| 1256 | `1f2e3b52` | `Rule` | `Product Topology Convergence` | `a net in prod X_i converges <=> every coordinate net converges (convergence in the product topology is coordinatewise)` |
| 1257 | `e64d56c6` | `Rule` | `Pointwise Convergence Topology: f_n` | `f in R**X pointwise <=> convergence in the product topology; not metrizable for uncountable X` |
| 1258 | `4c56d2ec` | `Rule` | `Uniform Convergence Metric` | `d(f, g) = sup \|f - g\|; the uniform limit of continuous functions is continuous` |
| 1259 | `81b7d745` | `Rule` | `Compact-Open Topology: f_n` | `f in C(X, Y) (X locally compact Hausdorff) <=> uniform convergence on compacta` |
| 1260 | `2ef053d4` | `Rule` | `Order Topology Limits (Complete Lattice)` | `in a complete lattice limsup x_n = inf_N sup_(n>=N) x_n, liminf = sup_N inf_(n>=N) x_n; monotone sequences converge to sup (inf)` |
| 1261 | `1b29193c` | `Rule` | `Categorical Limit Definition: lim F for F: J` | `C is an object L with a cone (L -> F(j))_j universal among cones; unique up to unique isomorphism` |
| 1262 | `c2af855a` | `Rule` | `Categorical Colimit Definition: colim F is an object with a cocone (F(j)` | `C)_j universal among cocones` |
| 1263 | `13969caf` | `Rule` | `Product as Limit` | `the limit of a discrete diagram is the product prod_i X_i with its projections; the colimit is the coproduct (disjoint union / direct sum)` |
| 1264 | `808baa62` | `Rule` | `Terminal and Initial Objects` | `terminal object = limit of the empty diagram; initial object = colimit of the empty diagram` |
| 1265 | `5257707a` | `Rule` | `Equalizer as Limit: lim of the parallel pair f, g: X` | `Y is {x : f(x) = g(x)}; coequalizer = Y / (f(x) ~ g(x))` |
| 1266 | `c41c7513` | `Rule` | `Pullback as Limit: X x_Z Y = {(x, y) : f(x) = g(y)} is the limit of X` | `Z <- Y; in Set, Top, Grp, Ring, Mod` |
| 1267 | `041302b3` | `Rule` | `Pushout as Colimit: X +_Z Y is the colimit of X <- Z` | `Y; amalgamated sum in Grp (free product with amalgamation), gluing in Top` |
| 1268 | `ef3d9ede` | `Rule` | `Inverse (Projective) Limit` | `lim_<- A_i = {(a_i) in prod A_i : phi_ij(a_i) = a_j for i >= j} for an inverse system over a directed set` |
| 1269 | `7b25821d` | `Rule` | `Direct (Inductive) Limit` | `lim_-> A_i = (disjoint union A_i)/~ for a directed system; a_i ~ a_j <=> phi_(i k)(a_i) = phi_(j k)(a_j) for some k` |
| 1270 | `199612fa` | `Rule` | `Completeness Theorem for Categories` | `a category has all small limits <=> it has all products and equalizers; Set, Top, Grp, Ring, Mod_R, CRing, Cat have all small limits and colimits` |
| 1271 | `e95713c3` | `Rule` | `Limits Commute with Limits` | `right adjoints preserve limits (RAPL); left adjoints preserve colimits; Hom(X, -) preserves limits` |
| 1272 | `d0821fcf` | `Rule` | `Filtered Colimits Commute with Finite Limits` | `in Set (and in module categories) filtered colimits are exact: lim_-> commutes with finite limits` |
| 1273 | `d885d96e` | `Rule` | `Adjoint Functor Theorem (Freyd)` | `a functor between complete categories (small hom-sets, solution set condition) has a left adjoint <=> it preserves all small limits` |
| 1274 | `709cd683` | `Rule` | `Cofinality` | `a cofinal functor between directed sets does not change the colimit/limit; lim_-> over a directed set with a cofinal sequence is a sequential colimit` |
| 1275 | `30b53035` | `Rule` | `Mittag-Leffler Condition` | `a countable inverse system of abelian groups satisfying Mittag-Leffler has lim^1 = 0; surjective transition maps imply Mittag-Leffler` |
| 1276 | `a2dfb235` | `Rule` | `Profinite Group Limit` | `Z_hat = lim_<- Z/nZ; Z_p = lim_<- Z/p**n Z; Galois group of an infinite extension = lim_<- Gal(L_i/K) over finite subextensions` |
| 1277 | `03a39e1f` | `Rule` | `p-adic Integers as Limits: Z_p = lim_<- Z/p**n; a sequence a_n in Z_p converges iff v_p(a_(n+1) - a_n)` | `inf` |
| 1278 | `61ae356f` | `Rule` | `Cantor Space as Limit` | `{0,1}**N = lim_<- {0,1}**n; compact totally disconnected metrizable` |
| 1279 | `74573ead` | `Rule` | `Stone-Cech Compactification` | `beta X = the Hausdorff compactification characterized by the universal property for maps into compact Hausdorff spaces; points = ultrafilters on a discrete X` |
| 1280 | `ad20951e` | `Rule` | `Ultrafilter Limit (Ultralimit)` | `lim_(n->U) x_n = x if {n : d(x_n, x) < eps} in U for every eps > 0; every sequence in a compact Hausdorff space has an ultralimit` |
| 1281 | `a60c15fc` | `Rule` | `Ultraproduct Limit (Los)` | `prod X_n / U is the ultraproduct; a first-order sentence holds in the ultraproduct <=> it holds in U-almost all factors` |
| 1282 | `d0079746` | `Rule` | `Ultralimit of Metric Spaces` | `lim_U (X_n, d_n, p_n) = {(x_n) with d_n(x_n, p_n) bounded}/~ with d = lim_U d_n; asymptotic cones are ultralimits of rescalings (X, d/n, p)` |
| 1283 | `8cdd8cdc` | `Rule` | `Gromov-Hausdorff Distance: d_GH(X, Y) = inf over metric embeddings into Z of d_H(X, Y) in Z; X_n` | `X in d_GH defines convergence of compact metric spaces; the space of compact metric spaces mod isometry is complete` |
| 1284 | `a76a92e4` | `Rule` | `Gromov Precompactness Theorem` | `a family of compact metric spaces is d_GH-precompact <=> uniformly bounded diameter and uniformly totally bounded (covering numbers N(eps) <= N_0(eps))` |
| 1285 | `25def878` | `Rule` | `Hausdorff Metric Convergence: A_n` | `A in the Hausdorff metric on compact subsets <=> limsup A_n = liminf A_n = A (Kuratowski convergence for compact sets in a compact space)` |
| 1286 | `66c61c08` | `Rule` | `Kuratowski Convergence of Sets: A_n` | `A in the Kuratowski sense <=> limsup A_n = liminf A_n = A, with limsup = {x : every neighbourhood meets A_n infinitely often}, liminf = {x : every neighbourhood meets A_n eventually}` |
| 1287 | `229ea724` | `Rule` | `Mosco and Gamma Convergence: F_n Gamma-converges to F if (liminf inequality) x_n` | `x => F(x) <= liminf F_n(x_n) and (recovery sequence) exists x_n -> x with limsup F_n(x_n) <= F(x); minimizers converge to minimizers under equicoercivity` |
| 1288 | `a88678d8` | `Rule` | `Fundamental Theorem of Gamma-Convergence: F_n Gamma-> F and equicoercive => min F_n` | `min F and cluster points of minimizers of F_n are minimizers of F` |
| 1289 | `74b4e063` | `Rule` | `Weak Topology Limits: x_n` | `x weakly in a Banach space <=> f(x_n) -> f(x) for all f in the dual; weak limits are norm-lsc: \|x\| <= liminf \|x_n\|` |
| 1290 | `95d6ea42` | `Rule` | `Banach-Alaoglu` | `the closed unit ball of the dual is weak-* compact; in a separable space it is sequentially weak-* compact` |
| 1291 | `a9aa907f` | `Rule` | `Radon-Riesz Property: in L**p (1 < p < inf) f_n` | `f weakly and \|f_n\|_p -> \|f\|_p => f_n -> f in norm` |
| 1292 | `780c1ad2` | `Rule` | `Direct Limit of Groups` | `lim_-> Z/p**n Z (via multiplication by p) = Z(p**inf) = Z[1/p]/Z, the Prufer group` |
| 1293 | `e0838d94` | `Rule` | `Colimit of Spaces` | `S**inf = colim S**n is contractible; CP**inf = colim CP**n = BU(1) = K(Z, 2)` |
| 1294 | `6d89b78d` | `Rule` | `Homotopy Limits and Colimits` | `hocolim and holim are derived functors of colim and lim for diagrams of spaces; telescopes realize sequential hocolims` |
| 1295 | `d2660c28` | `Rule` | `Inverse Limits of Compact Spaces` | `an inverse limit of non-empty compact Hausdorff spaces is non-empty and compact Hausdorff` |
| 1296 | `e4c07d81` | `Rule` | `Cantor Intersection Theorem` | `nested non-empty compact sets have non-empty intersection` |
| 1297 | `0c579dfd` | `Rule` | `Baire Category Limit` | `a pointwise limit of continuous functions on a complete metric space is continuous on a dense G_delta (Baire class 1 functions)` |
| 1298 | `5c905840` | `Rule` | `Egorov's Theorem: f_n` | `f a.e. on a finite measure space => for every eps > 0 there is a set of measure < eps outside which f_n -> f uniformly` |
| 1299 | `4d386fc6` | `Rule` | `Lusin's Theorem` | `a measurable function on a finite measure space equals a continuous function off a set of measure < eps` |


#### P09.C02 Topological and Categorical Limits Table  (leaves 1300..1340, 41 leaves)

| ord | key | kind | expression | description of the limit |
|---:|:---|:---|:---|:---|
| | | | **Sequences and sets** | |
| 1300 | `a7020a07` | `Row` | `limsup of a_n = (-1)**n*(1 + 1/n)` | `1 (liminf = -1)` |
| 1301 | `0f4da3c4` | `Row` | `limsup of a_n = sin(n)` | `1 (liminf = -1: n mod 2*pi dense)` |
| 1302 | `db7fdf00` | `Row` | `limsup of a_n = n*(-1)**n` | `+inf (liminf = -inf)` |
| 1303 | `e9c74657` | `Row` | `limsup / liminf of a_n = (1 + (-1)**n)*n` | `limsup = +inf, liminf = 0` |
| 1304 | `e6000dd8` | `Row` | `limsup of A_n = (0, 1/n) subset R` | `empty set (each x > 0 leaves eventually); liminf also empty` |
| 1305 | `ffdf2272` | `Row` | `limsup / liminf of A_n = [0, 1] (n even), [1, 2] (n odd)` | `limsup A_n = [0, 2], liminf A_n = {1}` |
| 1306 | `868d3f1a` | `Row` | `lim of A_n = (-1/n, 1)` | `[0, 1) (the sets decrease in n; intersection)` |
| 1307 | `e3371f15` | `Row` | `limsup of A_n = {x in R**d : \|x\| = 1 + (-1)**n/n}` | `liminf = limsup = unit sphere` |
| 1308 | `67800106` | `Row` | `lim of the sets [0, 1 + 1/n]` | `[0, 1] (decreasing: intersection)` |
| 1309 | `6a2e28e8` | `Row` | `lim of the sets [0, 1 - 1/n]` | `[0, 1) (increasing: union)` |
| 1310 | `22d9a7b2` | `Row` | `lim of the sets (n, inf)` | `empty set (decreasing intersection)` |
| | | | **Inverse and direct limits** | |
| 1311 | `b093d19b` | `Row` | `lim_<- Z/p**n Z (maps reduction mod p**n)` | `Z_p (p-adic integers)` |
| 1312 | `735801ea` | `Row` | `lim_<- Z/nZ (n ordered by divisibility)` | `Z_hat (profinite completion of Z)` |
| 1313 | `6b2117a6` | `Row` | `lim_<- (R**n with projections R**(n+1) -> R**n)` | `R**N (product topology; sequences)` |
| 1314 | `87269fa6` | `Row` | `lim_<- (A/I**n A)` | `I-adic completion of A` |
| 1315 | `3ef93912` | `Row` | `lim_-> (Z --p--> Z --p--> Z ...)` | `Z[1/p]` |
| 1316 | `85995a5e` | `Row` | `lim_-> (Z/p --p--> Z/p**2 --p--> Z/p**3 ...)` | `Z(p**inf) = Z[1/p]/Z (Prufer group)` |
| 1317 | `6350a245` | `Row` | `lim_-> (S**n subset S**(n+1))` | `S**inf (contractible CW complex)` |
| 1318 | `3ddf9d39` | `Row` | `lim_-> (GL_n(R) subset GL_(n+1)(R))` | `GL(R) (stable general linear group)` |
| 1319 | `f27a45e9` | `Row` | `lim_-> (Q-vector spaces V_n subset V_(n+1))` | `the union, an infinite-dimensional space` |
| 1320 | `41457948` | `Row` | `lim_-> (K_n finite extensions, K_n subset K_(n+1))` | `the union field (algebraic closure when exhausting all finite extensions)` |
| | | | **Products, pullbacks, and general limits** | |
| 1321 | `2c1468a2` | `Row` | `limit of a discrete diagram {X_i}` | `product prod X_i with projections` |
| 1322 | `b90d07b8` | `Row` | `colimit of a discrete diagram {X_i}` | `coproduct: disjoint union (Set, Top), direct sum (Ab, Mod), free product (Grp), tensor product (CRing)` |
| 1323 | `669d223e` | `Row` | `limit of the empty diagram` | `terminal object (point in Set/Top; trivial group; zero object in Ab)` |
| 1324 | `9ca3db88` | `Row` | `colimit of the empty diagram` | `initial object (empty set; trivial group in Grp)` |
| 1325 | `6eb2f503` | `Row` | `limit of X -> Z <- Y (pullback)` | `X x_Z Y = {(x, y) : f(x) = g(y)}` |
| 1326 | `bbef8b61` | `Row` | `colimit of X <- Z -> Y (pushout)` | `X +_Z Y: Set quotient of X + Y by f(z) ~ g(z); amalgamated free product in Grp` |
| 1327 | `265ea773` | `Row` | `equalizer of f, g: X -> Y` | `{x in X : f(x) = g(x)} (kernel when Y is a group and g = 0)` |
| 1328 | `2061eab1` | `Row` | `coequalizer of f, g: X -> Y` | `Y / ~ generated by f(x) ~ g(x) (cokernel when g = 0)` |
| 1329 | `398ea086` | `Row` | `kernel as a limit` | `pullback of f: X -> Y along 0: 1 -> Y` |
| 1330 | `785c98af` | `Row` | `intersection of subobjects` | `pullback A x_X B` |
| 1331 | `3818dbab` | `Row` | `preimage f**(-1)(B)` | `pullback of B -> Y along f: X -> Y` |
| 1332 | `121a919e` | `Row` | `fibre product of schemes X x_S Y` | `pullback in the category of S-schemes` |
| | | | **Ultralimits and metric limits** | |
| 1333 | `5c73a0b9` | `Row` | `ultralimit of (-1)**n along a non-principal ultrafilter U` | `+1 or -1 depending on whether the even integers belong to U` |
| 1334 | `f2913acf` | `Row` | `ultralimit of bounded real sequence along U` | `exists and is a cluster point of the sequence` |
| 1335 | `87daecad` | `Row` | `Gromov-Hausdorff limit of the circles S**1_(1/n) of length 1/n` | `a point` |
| 1336 | `bd20ef2f` | `Row` | `Gromov-Hausdorff limit of the tori T**2 with sides (1, 1/n)` | `the circle of length 1` |
| 1337 | `98037a76` | `Row` | `Gromov-Hausdorff limit of the grids (1/n)*Z**d cap [0, 1]**d` | `the cube [0, 1]**d (with the metric induced by the norm used on Z**d)` |
| 1338 | `babc2dc8` | `Row` | `Gromov-Hausdorff limit of (Z, d/n)` | `R (asymptotic cone of Z)` |
| 1339 | `6640e87b` | `Row` | `asymptotic cone of Z**d (word metric from the standard generators)` | `(R**d, l**1 norm)` |
| 1340 | `b6447bbd` | `Row` | `asymptotic cone of a hyperbolic group` | `a real tree` |


### Part P10 — PROBABILISTIC AND STATISTICAL LIMITS  (leaves 1341..1463)


#### P10.C01 Convergence Modes and Limit Theorems  (leaves 1341..1409, 69 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1341 | `7b05f798` | `Rule` | `Almost Sure Convergence: X_n` | `X a.s. <=> P(lim X_n = X) = 1 <=> for every eps > 0, P(sup_(m>=n) \|X_m - X\| > eps) -> 0` |
| 1342 | `c5858985` | `Rule` | `Convergence in Probability: X_n ->_P X <=> for every eps > 0, P(\|X_n - X\| > eps)` | `0` |
| 1343 | `c72c6609` | `Rule` | `Convergence in L**p: X_n ->_(L**p) X <=> E\|X_n - X\|**p` | `0 (p >= 1 gives a norm; L**p convergence implies convergence in probability)` |
| 1344 | `7c7f1935` | `Rule` | `Convergence in Distribution: X_n ->_d X <=> F_n(x)` | `F(x) at every continuity point x of F <=> E f(X_n) -> E f(X) for every bounded continuous f` |
| 1345 | `497c6459` | `Rule` | `Implication Chain` | `a.s. convergence => convergence in probability => convergence in distribution; L**p convergence => convergence in probability; L**q => L**p for q > p (finite measure)` |
| 1346 | `b07dd431` | `Rule` | `Convergence in Distribution to a Constant` | `X_n ->_d c <=> X_n ->_P c (the only case where the weakest mode implies the stronger one)` |
| 1347 | `156886ce` | `Rule` | `Partial Converse (Subsequence): X_n ->_P X => some subsequence X_(n_k)` | `X a.s.` |
| 1348 | `dea300e8` | `Rule` | `Uniform Integrability and Vitali: X_n ->_P X and (X_n) uniformly integrable <=> X_n` | `X in L**1; implies E X_n -> E X` |
| 1349 | `29d2967e` | `Rule` | `Dominated Convergence (Probabilistic): X_n` | `X a.s. and \|X_n\| <= Y with E Y < inf => E X_n -> E X` |
| 1350 | `ff872173` | `Rule` | `Counterexample a.s. versus L**1: X_n = n * 1_(U < 1/n) (U uniform on (0,1))` | `0 pointwise (every outcome U > 0) hence a.s. and in probability, but E X_n = 1 for all n` |
| 1351 | `814c27d1` | `Rule` | `Counterexample in Probability versus a.s.: typewriter sequence 1_(I_n), I_n sliding dyadic intervals of length 2**(-k), P(I_n)` | `0 gives convergence in probability and in L**p, but X_n(w) = 1 infinitely often for every w` |
| 1352 | `73b97d66` | `Rule` | `Counterexample Distribution versus Probability` | `X_n = (-1)**n * X for symmetric X has the same law as X, so converges in distribution but not in probability unless X = 0 a.s.` |
| 1353 | `2a7aebc6` | `Rule` | `Portmanteau Theorem: X_n ->_d X <=> E f(X_n)` | `E f(X) for f bounded Lipschitz <=> limsup P(X_n in F) <= P(X in F) for closed F <=> liminf P(X_n in G) >= P(X in G) for open G <=> P(X_n in A) -> P(X in A) for P(X in boundary A) = 0` |
| 1354 | `f40585aa` | `Rule` | `Levy Continuity Theorem: X_n ->_d X <=> phi_n(t)` | `phi(t) for all t, where phi is a characteristic function; if phi_n(t) -> g(t) pointwise and g is continuous at 0 then g is a characteristic function and X_n ->_d` |
| 1355 | `9fa71794` | `Rule` | `Continuous Mapping Theorem` | `X_n ->_d X and g continuous on a set of P_X-probability 1 => g(X_n) ->_d g(X); same for ->_P and ->_(a.s.)` |
| 1356 | `ac35c01e` | `Rule` | `Slutsky's Theorem` | `X_n ->_d X and Y_n ->_P c (constant) => X_n + Y_n ->_d X + c, X_n * Y_n ->_d c*X, X_n/Y_n ->_d X/c (c != 0)` |
| 1357 | `59f0b710` | `Rule` | `Skorokhod Representation Theorem: X_n ->_d X on a Polish space => there exist Y_n =_d X_n, Y =_d X on a common probability space with Y_n` | `Y a.s.` |
| 1358 | `6be15c55` | `Rule` | `Prokhorov Theorem` | `tightness <=> relative sequential compactness in weak convergence (Polish spaces); Helly selection: every sequence of distribution functions has a vaguely convergent subsequence` |
| 1359 | `318d6d89` | `Rule` | `Scheffe Theorem (Densities): f_n` | `f a.e. (densities) => \|f_n - f\|_1 -> 0, hence total variation convergence and convergence in distribution` |
| 1360 | `0d0f6896` | `Rule` | `Weak Law of Large Numbers (Khinchin)` | `X_i iid with E\|X_1\| < inf => (1/n) sum_(i=1..n) X_i ->_P E X_1` |
| 1361 | `22dc49c1` | `Rule` | `Strong Law of Large Numbers (Kolmogorov): X_i iid, E\|X_1\| < inf <=> (1/n) sum X_i` | `E X_1 a.s.; if E\|X_1\| = inf the averages diverge a.s. (limsup \|S_n\|/n = inf)` |
| 1362 | `b6e74670` | `Rule` | `SLLN Under Finite Variance: X_i independent with sum Var(X_i)/i**2 < inf => (1/n) sum (X_i - E X_i)` | `0 a.s. (Kolmogorov)` |
| 1363 | `166721bc` | `Rule` | `Chebyshev Weak Law: X_i uncorrelated with Var(X_i) <= C => (1/n) sum (X_i - E X_i)` | `0 in L**2 and in probability at rate O(n**(-1/2))` |
| 1364 | `6c68cbef` | `Rule` | `Etemadi SLLN` | `pairwise independent identically distributed X_i with E\|X_1\| < inf => SLLN` |
| 1365 | `5573e3ea` | `Rule` | `Glivenko-Cantelli Theorem: F_n(x) = (1/n) sum 1_(X_i <= x) empirical cdf of iid sample => sup_x \|F_n(x) - F(x)\|` | `0 a.s.` |
| 1366 | `67201ffb` | `Rule` | `Dvoretzky-Kiefer-Wolfowitz Inequality` | `P(sup_x \|F_n(x) - F(x)\| > eps) <= 2*e**(-2*n*eps**2) for all n, eps > 0` |
| 1367 | `bbc620e5` | `Rule` | `Donsker Theorem` | `sqrt(n)*(F_n - F) converges weakly in D[-inf, inf] to F(.) composed with a Brownian bridge B(F(x))` |
| 1368 | `4d463401` | `Rule` | `Central Limit Theorem (Lindeberg-Levy)` | `X_i iid, mean mu, variance sigma**2 in (0, inf) => sqrt(n)*(X_bar_n - mu)/sigma ->_d N(0, 1)` |
| 1369 | `aacd4a32` | `Rule` | `Lindeberg-Feller CLT: independent X_ni with sum Var = s_n**2, Lindeberg condition (1/s_n**2) sum E[(X_i - mu_i)**2 1_(\|X_i - mu_i\| > eps*s_n)]` | `0 => (S_n - E S_n)/s_n ->_d N(0, 1); conversely Lindeberg is necessary when max Var/s_n**2 -> 0` |
| 1370 | `bf8ec5d6` | `Rule` | `Lyapunov CLT: sum E\|X_i - mu_i\|**(2+delta)/s_n**(2+delta)` | `0 for some delta > 0 => CLT holds (implies Lindeberg)` |
| 1371 | `c28df0f3` | `Rule` | `Berry-Esseen Theorem` | `X_i iid with E\|X_1 - mu\|**3 = rho < inf => sup_x \|P((S_n - n*mu)/(sigma*sqrt(n)) <= x) - Phi(x)\| <= C*rho/(sigma**3*sqrt(n)) with C <= 0.4748` |
| 1372 | `a3a61137` | `Rule` | `Multivariate CLT` | `X_i iid in R**d, mean mu, covariance Sigma => sqrt(n)*(X_bar_n - mu) ->_d N(0, Sigma)` |
| 1373 | `59b92478` | `Rule` | `Cramer-Wold Device` | `X_n ->_d X in R**d <=> t . X_n ->_d t . X for all t in R**d` |
| 1374 | `e2620404` | `Rule` | `Delta Method` | `sqrt(n)*(T_n - theta) ->_d N(0, sigma**2) and g differentiable at theta with g'(theta) != 0 => sqrt(n)*(g(T_n) - g(theta)) ->_d N(0, g'(theta)**2*sigma**2)` |
| 1375 | `0811cf23` | `Rule` | `Second-Order Delta Method` | `g'(theta) = 0, g''(theta) != 0 => n*(g(T_n) - g(theta)) ->_d (sigma**2*g''(theta)/2) * chi**2_1` |
| 1376 | `5c48beb1` | `Rule` | `Multivariate Delta Method` | `sqrt(n)*(T_n - theta) ->_d N(0, Sigma) and g differentiable => sqrt(n)*(g(T_n) - g(theta)) ->_d N(0, Dg Sigma Dg**T)` |
| 1377 | `8c3f70b6` | `Rule` | `Law of the Iterated Logarithm (Hartman-Wintner)` | `X_i iid, mean 0, variance sigma**2 => limsup S_n/sqrt(2*n*ln(ln n)) = sigma a.s., liminf = -sigma` |
| 1378 | `2d0047d4` | `Rule` | `Strassen Functional LIL` | `the paths S_(floor(nt))/sqrt(2n ln ln n) are a.s. relatively compact in C[0,1] with limit set the Strassen ball {f : f(0) = 0, integral f'**2 <= 1}` |
| 1379 | `4d90f4ad` | `Rule` | `Poisson Limit Theorem: S_n ~ Binomial(n, p_n), n*p_n` | `lambda => S_n ->_d Poisson(lambda)` |
| 1380 | `59f07621` | `Rule` | `De Moivre-Laplace Theorem: Binomial(n, p) standardised` | `N(0, 1); P(S_n = k) ~ (1/sqrt(2*pi*n*p*q)) e**(-(k - n*p)**2/(2*n*p*q)) (local limit)` |
| 1381 | `86930fd8` | `Rule` | `Local Limit Theorem (Gnedenko): X_i iid lattice, span h, finite variance => sup_k \|sqrt(n)*sigma*P(S_n = k) / h - phi((k - n*mu)/(sigma*sqrt(n)))\|` | `0` |
| 1382 | `d9be24d4` | `Rule` | `Law of Rare Events (Le Cam)` | `total variation distance between a sum of independent Bernoulli(p_i) and Poisson(sum p_i) is at most sum p_i**2` |
| 1383 | `bfc05d77` | `Rule` | `Stable Laws` | `if (S_n - b_n)/a_n converges to a non-degenerate law, the limit is stable with index alpha in (0, 2]; domain of attraction of alpha < 2 requires regularly varying tails of index -alpha` |
| 1384 | `b8e155c4` | `Rule` | `Extreme Value Theory (Fisher-Tippett-Gnedenko)` | `(M_n - b_n)/a_n ->_d G, a non-degenerate limit, implies G is Gumbel, Frechet, or Weibull (generalized extreme value)` |
| 1385 | `9784c9b1` | `Rule` | `Gumbel Limit for Exponentials` | `M_n = max of n iid Exp(1) => M_n - ln(n) ->_d Gumbel with cdf e**(-e**(-x))` |
| 1386 | `de428deb` | `Rule` | `Frechet and Weibull Limits` | `Pareto tails 1 - F(x) ~ x**(-alpha): M_n/n**(1/alpha) ->_d Frechet(alpha); bounded support with tail (1 - x)**alpha: n**(1/alpha)*(M_n - 1) ->_d reversed Weibull` |
| 1387 | `e2de25bc` | `Rule` | `Maximum of Normals` | `M_n of n iid N(0, 1): a_n*(M_n - b_n) ->_d Gumbel with a_n = sqrt(2 ln n), b_n = sqrt(2 ln n) - (ln ln n + ln(4*pi))/(2*sqrt(2 ln n))` |
| 1388 | `bf5cd750` | `Rule` | `Glivenko-Cantelli for Quantiles: sample quantile F_n**(-1)(p)` | `F**(-1)(p) a.s. at continuity points of the inverse; sqrt(n)(F_n**(-1)(p) - F**(-1)(p)) ->_d N(0, p(1-p)/f(F**(-1)(p))**2)` |
| 1389 | `f2c52b64` | `Rule` | `Martingale Convergence Theorem (Doob): L**1-bounded martingale M_n` | `M_inf a.s. with E\|M_inf\| < inf; uniformly integrable <=> convergence in L**1; L**p-bounded (p > 1) => convergence in L**p` |
| 1390 | `e506e14e` | `Rule` | `Martingale CLT: martingale difference array with conditional variance sum` | `sigma**2 in probability and Lindeberg-type condition => sum -> N(0, sigma**2)` |
| 1391 | `f0be3a23` | `Rule` | `Azuma-Hoeffding Concentration` | `bounded differences \|M_k - M_(k-1)\| <= c_k => P(\|M_n - M_0\| >= t) <= 2*exp(-t**2/(2*sum c_k**2))` |
| 1392 | `214ed76c` | `Rule` | `Ergodic Theorem (Birkhoff): T measure-preserving, f in L**1 => (1/n) sum_(k<n) f(T**k x)` | `E[f \| I] a.e. and in L**1; limit = integral f dmu for ergodic T` |
| 1393 | `e41f531f` | `Rule` | `Von Neumann Mean Ergodic Theorem: U unitary on a Hilbert space => (1/n) sum_(k<n) U**k x` | `P x (orthogonal projection on the fixed space) in norm` |
| 1394 | `18b033b6` | `Rule` | `Markov Chain Convergence Theorem: irreducible aperiodic positive recurrent chain => \|P**n(x, .) - pi\|_TV` | `0 for every initial x; ergodic theorem (1/n) sum f(X_k) -> pi(f) a.s.` |
| 1395 | `8185f78a` | `Rule` | `Perron-Frobenius Limit: stochastic matrix P irreducible and aperiodic => P**n` | `1 pi (rank-one limit, each row pi) with geometric rate \|lambda_2\|**n` |
| 1396 | `4dfef8e6` | `Rule` | `Mixing Time Bound` | `for a reversible ergodic chain with spectral gap gamma and minimum stationary mass pi_min, t_mix(eps) <= (1/gamma)*ln(1/(eps*pi_min))` |
| 1397 | `eeb2b62f` | `Rule` | `Random Walk Recurrence (Polya)` | `simple random walk on Z**d is recurrent for d <= 2 and transient for d >= 3; P(return) = 1 for d = 1, 2 and ~ 0.3405 for d = 3` |
| 1398 | `0690a7e5` | `Rule` | `Donsker Invariance Principle` | `S_(floor(nt))/(sigma*sqrt(n)) ->_d Brownian motion in C[0, 1] (or D[0, 1])` |
| 1399 | `42d0965a` | `Rule` | `Renewal Theorem: iid interarrival times with mean mu => N(t)/t` | `1/mu a.s. and E N(t)/t -> 1/mu (elementary renewal theorem); (Blackwell) E[N(t, t+h]] -> h/mu for non-lattice F` |
| 1400 | `b7fce39b` | `Rule` | `Cramer's Large Deviation Theorem` | `P(X_bar_n >= a) = e**(-n*I(a) + o(n)) for a > mu, with rate function I(a) = sup_t (t*a - ln E e**(t*X)) (Legendre transform of the cumulant generating function)` |
| 1401 | `5055e4df` | `Rule` | `Varadhan's Lemma and Laplace Principle` | `lim (1/n) ln E e**(n*F(X_n)) = sup_x (F(x) - I(x)) when X_n satisfies a large-deviation principle with rate I` |
| 1402 | `694f11f4` | `Rule` | `Wasserstein Convergence: W_p(mu_n, mu)` | `0 <=> mu_n -> mu weakly and integral \|x\|**p dmu_n -> integral \|x\|**p dmu (finite p-th moments)` |
| 1403 | `05bafec5` | `Rule` | `Total Variation vs Weak Convergence: TV convergence => weak convergence; the converse fails (delta_(1/n)` | `delta_0 weakly with TV distance 1)` |
| 1404 | `49a66ebc` | `Rule` | `Convergence of Moments: X_n ->_d X and sup_n E\|X_n\|**(p + delta) < inf for some delta > 0 => E X_n**p` | `E X**p; without uniform integrability moments may fail to converge` |
| 1405 | `c53a080e` | `Rule` | `Hoeffding-Type Law` | `X_i independent in [a_i, b_i] => P(S_n - E S_n >= t) <= exp(-2*t**2/sum (b_i - a_i)**2)` |
| 1406 | `d615b132` | `Rule` | `Convergence of Empirical Measures: mu_n = (1/n) sum delta_(X_i)` | `mu weakly a.s. (Varadarajan); sup over a Glivenko-Cantelli class of \|mu_n(f) - mu(f)\| -> 0 a.s.` |
| 1407 | `963b8c61` | `Rule` | `Mean Squared Error Decomposition and Consistency: an estimator theta_n is consistent if theta_n ->_P theta; MSE = Var + bias**2` | `0 implies consistency` |
| 1408 | `9cb91d80` | `Rule` | `Asymptotic Normality of MLE` | `under regularity, sqrt(n)(theta_hat - theta_0) ->_d N(0, I(theta_0)**(-1)) (I = Fisher information)` |
| 1409 | `390845fe` | `Rule` | `Wilks' Theorem` | `-2*ln(likelihood ratio) ->_d chi**2_k under H_0 with k restricted parameters` |


#### P10.C02 Probabilistic Limits Table  (leaves 1410..1463, 54 leaves)

| ord | key | kind | expression | limit and conditions |
|---:|:---|:---|:---|:---|
| | | | **Elementary probabilistic limits** | |
| 1410 | `11c6a71e` | `Row` | `lim_(n->inf) (1 - 1/n)**n` | `1/e (probability that a random permutation-like event avoids all n trials)` |
| 1411 | `09715893` | `Row` | `lim_(n->inf) P(no fixed point of a random permutation of n)` | `1/e (derangements: !n/n! -> 1/e)` |
| 1412 | `dcca9e43` | `Row` | `lim_(n->inf) (1 - 1/n)**(n*t)` | `e**(-t)` |
| 1413 | `53e7927c` | `Row` | `lim_(n->inf) P(X_n = k), X_n ~ Binomial(n, lambda/n)` | `e**(-lambda) * lambda**k / k!` |
| 1414 | `243590ff` | `Row` | `lim_(n->inf) P(no success in n independent trials with p = c/n)` | `e**(-c)` |
| 1415 | `6aaa2520` | `Row` | `lim_(n->inf) P(gap > t/n between consecutive uniform order statistics)` | `e**(-t)` |
| 1416 | `225a87b6` | `Row` | `lim_(n->inf) n * min(U_1, ..., U_n) in distribution` | `Exp(1) (P(n*min > t) = (1 - t/n)**n -> e**(-t))` |
| 1417 | `b25200d1` | `Row` | `lim_(n->inf) max(U_1, ..., U_n)` | `1 (almost surely and in L**p)` |
| 1418 | `a03252b5` | `Row` | `lim_(n->inf) n * (1 - max(U_1, ..., U_n)) in distribution` | `Exp(1)` |
| 1419 | `5c081d15` | `Row` | `lim_(n->inf) max(E_1, ..., E_n) - ln(n) in distribution (E_i iid Exp(1))` | `Gumbel (cdf e**(-e**(-x)))` |
| 1420 | `bbab84ed` | `Row` | `lim_(n->inf) max(X_1, ..., X_n)/n for iid standard Cauchy` | `in distribution: 1/(pi*E) with E ~ Exp(1) (Frechet(1) law, cdf e**(-1/(pi*x)) for x > 0)` |
| 1421 | `7c5e5663` | `Row` | `lim_(n->inf) (1/n) * sum_(k=1..n) 1/k` | `0` |
| 1422 | `59c5b717` | `Row` | `lim_(n->inf) E[max of n standard normals]/sqrt(2*ln(n))` | `1` |
| 1423 | `6433b1c2` | `Row` | `lim_(n->inf) (1/n) sum_(i=1..n) X_i` | `E X (a.s., SLLN)` |
| 1424 | `9c49fa66` | `Row` | `lim_(n->inf) S_n/sqrt(n) for iid mean-zero variance sigma**2` | `N(0, sigma**2) in distribution` |
| 1425 | `8b201f19` | `Row` | `lim_(n->inf) sqrt(n) * (X_bar_n - mu)` | `N(0, sigma**2) in distribution` |
| 1426 | `a4180216` | `Row` | `lim_(n->inf) (1/n) * sum_(i=1..n) X_i**2` | `E X**2 (a.s., SLLN applied to X_i**2)` |
| 1427 | `81d9b541` | `Row` | `lim_(n->inf) S_n**2/n for iid N(0, 1)` | `chi**2_1 in distribution` |
| 1428 | `3c3887eb` | `Row` | `lim_(n->inf) (1/n) * ln(prod_(i=1..n) X_i)` | `E ln X (a.s., X_i > 0, E\|ln X\| < inf)` |
| 1429 | `d743c38a` | `Row` | `lim_(n->inf) (X_1 * ... * X_n)**(1/n)` | `exp(E ln X) (geometric mean, SLLN)` |
| 1430 | `ecbb1139` | `Row` | `lim_(n->inf) E\|X_bar_n - mu\| * sqrt(n)` | `sigma*sqrt(2/pi)` |
| 1431 | `c9f98586` | `Row` | `lim_(n->inf) P(\|S_n\| <= sqrt(n))` | `2*Phi(1) - 1 = 0.6827` |
| 1432 | `b70a8226` | `Row` | `lim_(n->inf) P(S_n = 0) for simple random walk, n even` | `0 (equals C(n, n/2)/2**n ~ sqrt(2/(pi*n)))` |
| 1433 | `8d287a81` | `Row` | `lim_(n->inf) sqrt(n) * P(S_(2n) = 0)` | `1/sqrt(pi) (simple random walk: P(S_(2n) = 0) = C(2n, n)/4**n)` |
| 1434 | `89e0740d` | `Row` | `lim_(n->inf) P(Binomial(2n, 1/2) = n) * sqrt(pi*n)` | `1` |
| 1435 | `04fecce7` | `Row` | `lim_(n->inf) P(S_n/sqrt(n) <= x)` | `Phi(x) uniformly in x (Polya)` |
| | | | **Convergence modes: examples** | |
| 1436 | `94ab8cf2` | `Row` | `X_n = X + 1/n` | `converges to X surely (everywhere), a.s., in probability, L**p, distribution` |
| 1437 | `9e4fb90b` | `Row` | `X_n = n * 1_(U < 1/n) (U ~ Uniform(0, 1))` | `X_n -> 0 a.s. and in probability, not in L**1 (E X_n = 1)` |
| 1438 | `be156937` | `Row` | `X_n = 1_(U < 1/n)` | `X_n -> 0 a.s., in probability, in L**p for all p (E X_n**p = 1/n)` |
| 1439 | `2af6b3ba` | `Row` | `X_n = (-1)**n * Z, Z ~ N(0, 1)` | `X_n ->_d N(0, 1) but does not converge in probability` |
| 1440 | `e0c6b295` | `Row` | `X_n = Z for all n (fixed Z ~ N(0,1)); X = -Z` | `X_n ->_d X (same law) but not in probability` |
| 1441 | `125816f8` | `Row` | `X_n = 1_(I_n)(U), I_n the typewriter intervals` | `converges to 0 in probability and in L**p, but not a.s. (limsup = 1 for every outcome)` |
| 1442 | `5e00a839` | `Row` | `X_n = n**2 * 1_(U < 1/n**2)` | `X_n -> 0 a.s. (Borel-Cantelli), but E X_n = 1 (not uniformly integrable)` |
| 1443 | `55e5ca21` | `Row` | `X_n = n * 1_(U < 1/n**2)` | `converges to 0 a.s. and in L**1 (E X_n = 1/n)` |
| 1444 | `dd5ef243` | `Row` | `X_n ~ N(0, 1/n)` | `X_n -> 0 in probability, L**2, and distribution; not a.s. unless coupled` |
| 1445 | `44dbbfde` | `Row` | `X_n = (1/n) * sum_(i=1..n) Z_i, Z_i iid N(0, 1)` | `X_n -> 0 a.s. and in L**2 (variance 1/n)` |
| 1446 | `0b1f390d` | `Row` | `X_n ~ Uniform(0, 1/n)` | `X_n ->_d delta_0` |
| 1447 | `42eb98f2` | `Row` | `X_n ~ Exponential(rate n)` | `X_n ->_P 0 and L**p (E X_n**p = Gamma(p+1)/n**p)` |
| 1448 | `b0d99d9e` | `Row` | `X_n ~ Binomial(n, lambda/n)` | `X_n ->_d Poisson(lambda)` |
| 1449 | `0b9843ea` | `Row` | `X_n ~ Uniform{1/n, 2/n, ..., 1}` | `X_n ->_d Uniform(0, 1)` |
| 1450 | `88128dcc` | `Row` | `X_n ~ Uniform{0, 1, ..., n-1}/n` | `X_n ->_d Uniform(0, 1)` |
| 1451 | `1c704ef7` | `Row` | `X_n ~ N(mu_n, sigma_n**2), mu_n -> mu, sigma_n -> sigma >= 0` | `->_d N(mu, sigma**2) (delta_mu if sigma = 0)` |
| 1452 | `c905df8b` | `Row` | `X_n ~ N(0, n)` | `no limit in distribution (mass escapes to infinity; not tight)` |
| 1453 | `eaa73d1b` | `Row` | `X_n ~ Cauchy` | `F_n identical: ->_d Cauchy; X_bar_n of Cauchy samples has the same law as X_1 (no LLN)` |
| 1454 | `90cc6684` | `Row` | `X_n = student t with n degrees of freedom` | `->_d N(0, 1)` |
| 1455 | `b48e8bc1` | `Row` | `X_n = chi**2_n/n` | `->_P 1, and sqrt(n)*(chi**2_n/n - 1) ->_d N(0, 2)` |
| 1456 | `8ca02cf0` | `Row` | `X_n = (chi**2_n - n)/sqrt(2*n)` | `->_d N(0, 1)` |
| 1457 | `318ba90b` | `Row` | `X_n = Gamma(n, 1)/n` | `->_P 1 and a.s. under natural coupling (SLLN for exponentials)` |
| 1458 | `40fd9885` | `Row` | `X_n = (1/n) * Poisson(n * lambda)` | `->_P lambda` |
| 1459 | `d6361742` | `Row` | `X_n ~ Beta(a*n, b*n)` | `->_P a/(a + b)` |
| 1460 | `f19ffcce` | `Row` | `X_n ~ Beta(a, n) times n` | `->_d Gamma(a, 1)` |
| 1461 | `74f6fe04` | `Row` | `X_n ~ Geometric(p_n = lambda/n) divided by n` | `->_d Exponential(lambda)` |
| 1462 | `d8f1ceb4` | `Row` | `X_n = sup_x \|F_n(x) - F(x)\|` | `-> 0 a.s. (Glivenko-Cantelli), sqrt(n)*X_n ->_d Kolmogorov distribution (sup of Brownian bridge)` |
| 1463 | `20caa7ff` | `Row` | `P(sqrt(n)*sup_x \|F_n(x) - F(x)\| <= t)` | `-> 1 - 2*sum_(k=1..inf) (-1)**(k-1) e**(-2*k**2*t**2) (Kolmogorov distribution, F continuous)` |


### Part P11 — NUMERICAL ANALYSIS AND MACHINE-LEARNING LIMITS  (leaves 1464..1651)


#### P11.C01 Numerical and Machine-Learning Limit Rules  (leaves 1464..1535, 72 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1464 | `f09132d1` | `Rule` | `Machine Epsilon Definition` | `eps_mach = inf{eps > 0 : fl(1 + eps) > 1} = 2**(-p + 1) for a binary format with p significand bits (unit roundoff u = eps_mach/2 under round-to-nearest)` |
| 1465 | `217f9179` | `Rule` | `IEEE Machine Epsilons` | `float16 2**(-10) = 9.77e-4; bfloat16 2**(-7) = 7.81e-3; float32 2**(-23) = 1.19e-7; float64 2**(-52) = 2.22e-16` |
| 1466 | `5632e0e7` | `Rule` | `Catastrophic Cancellation Limit: fl(a - b) has relative error up to eps_mach*(\|a\| + \|b\|)/\|a - b\|` | `inf as a -> b; reformulate (e.g. expm1, log1p, hypot) to avoid it` |
| 1467 | `c55b41f4` | `Rule` | `Stable Limit Evaluations` | `(1 - cos x)/x**2 is computed as 2*(sin(x/2)/x)**2, (e**x - 1)/x as expm1(x)/x, ln(1 + x) as log1p(x), sqrt(x**2 + y**2) as hypot(x, y)` |
| 1468 | `f6cc0ba4` | `Rule` | `Finite Difference Limit` | `f'(x) = lim_(h->0) (f(x + h) - f(x))/h; truncation error O(h), roundoff error O(eps_mach/h); optimal h ~ sqrt(eps_mach) (forward), ~ eps_mach**(1/3) (central)` |
| 1469 | `bfa40035` | `Rule` | `Central Difference Error` | `(f(x + h) - f(x - h))/(2h) = f'(x) + h**2 f'''(x)/6 + O(h**4); total error minimised at h ~ (3*eps_mach*\|f/f'''\|)**(1/3)` |
| 1470 | `86dae085` | `Rule` | `Complex-Step Derivative` | `f'(x) = lim_(h->0) Im f(x + i*h)/h with error O(h**2) and no cancellation (f real-analytic)` |
| 1471 | `5a68d371` | `Rule` | `Richardson Extrapolation Limit` | `A(h) = A + c_1 h**p + c_2 h**(2p) + ... => (2**p A(h/2) - A(h))/(2**p - 1) = A + O(h**(2p)); iterating gives Romberg integration` |
| 1472 | `c5d98840` | `Rule` | `Convergence Order Definition: x_n` | `x* with order q and rate C if lim \|x_(n+1) - x*\|/\|x_n - x*\|**q = C in (0, inf); q = 1 with C < 1 is linear, q = 1 with C = 0 superlinear, q = 2 quadratic` |
| 1473 | `855811d3` | `Rule` | `Quotient Convergence Factors` | `Q-linear, Q-superlinear, Q-quadratic convergence use the ratio of consecutive errors; R-order uses a majorising sequence` |
| 1474 | `4c1e5ff8` | `Rule` | `Newton Iteration Limit` | `f(x*) = 0, f'(x*) != 0, f in C**2 => lim e_(n+1)/e_n**2 = f''(x*)/(2 f'(x*)) (quadratic); multiple root of multiplicity m => linear with ratio (m - 1)/m` |
| 1475 | `3f3d4cb1` | `Rule` | `Secant Method Limit` | `e_(n+1) ~ C e_n e_(n-1) with C = f''/(2f'), order phi = (1 + sqrt(5))/2` |
| 1476 | `b0cfaf41` | `Rule` | `Gradient Descent on a Strongly Convex Quadratic: x_(k+1) = x_k - eta*grad f(x_k), f = (1/2) x**T A x - b**T x => x_k` | `A**(-1) b iff 0 < eta < 2/lambda_max, with rate max(\|1 - eta lambda_min\|, \|1 - eta lambda_max\|); optimal eta = 2/(lambda_min + lambda_max) gives (kappa - 1)/(kappa + 1)` |
| 1477 | `74f29abb` | `Rule` | `Gradient Flow Limit: x'(t) = -grad f(x(t)) => f(x(t)) nonincreasing and x(t) converges to a critical point for analytic f (Lojasiewicz); for strongly convex f, x(t)` | `argmin exponentially fast` |
| 1478 | `d0903d3e` | `Rule` | `Gradient Descent to Gradient Flow: with step eta, x_(floor(t/eta))` | `x(t) uniformly on [0, T] as eta -> 0 for f with Lipschitz gradient` |
| 1479 | `a72c888f` | `Rule` | `Learning-Rate Schedule Limits: eta_t = eta_0/(1 + t/T)` | `0 with sum eta_t = inf (harmonic), sum eta_t**2 < inf; constant eta_t does not -> 0 and leaves a noise floor of order eta` |
| 1480 | `3e6bd28c` | `Rule` | `Robbins-Monro Conditions` | `sum eta_t = inf and sum eta_t**2 < inf => stochastic approximation x_(t+1) = x_t - eta_t (g(x_t) + noise) converges a.s. to the root under standard conditions` |
| 1481 | `0e3bda88` | `Rule` | `Polyak-Ruppert Averaging` | `x_bar_T = (1/T) sum x_t with eta_t ~ t**(-alpha), alpha in (1/2, 1) => sqrt(T)(x_bar_T - x*) ->_d N(0, H**(-1) Sigma H**(-1)) (asymptotically optimal)` |
| 1482 | `15449a85` | `Rule` | `SGD Noise Floor` | `constant step eta on a mu-strongly convex L-smooth objective with gradient noise sigma**2: limsup E\|x_t - x*\|**2 = O(eta*sigma**2/mu)` |
| 1483 | `aebcf773` | `Rule` | `EMA Limit: m_t = beta*m_(t-1) + (1 - beta)*g_t with m_0 = 0 => m_t = (1 - beta) sum_(k=1..t) beta**(t-k) g_k; if g_t` | `g then m_t -> g; if g_t = g constant then m_t = (1 - beta**t) g` |
| 1484 | `83af8c70` | `Rule` | `Momentum Limit (Heavy Ball): v_(t+1) = beta v_t + g_t, x_(t+1) = x_t - eta v_(t+1): constant gradient gives v_t` | `g/(1 - beta), effective step eta/(1 - beta)` |
| 1485 | `6c1ee4bf` | `Rule` | `Adam Bias Correction: m_hat_t = m_t/(1 - beta_1**t), v_hat_t = v_t/(1 - beta_2**t); the factors 1/(1 - beta**t)` | `1 as t -> inf, and for t = 1 equal 1/(1 - beta)` |
| 1486 | `8c624eb7` | `Rule` | `Adam Update Magnitude Limit: with constant gradient g, m_hat_t` | `g, v_hat_t -> g**2, so the update eta*m_hat_t/(sqrt(v_hat_t) + eps) -> eta*sign(g) for \|g\| >> eps and -> eta*g/eps as g -> 0` |
| 1487 | `c63fea78` | `Rule` | `Adam Epsilon Limits: as eps` | `0 Adam becomes sign-like (RMSprop-like normalised); as eps -> inf Adam becomes SGD with momentum with step eta/eps` |
| 1488 | `240b07d5` | `Rule` | `RMSprop Limit: v_t = rho v_(t-1) + (1 - rho) g_t**2` | `E g**2 for stationary g; the step eta g/sqrt(v_t + eps) is bounded by eta/sqrt(1 - rho) per coordinate` |
| 1489 | `bcb50138` | `Rule` | `Softmax Temperature Limits: softmax(z/T)_i = e**(z_i/T)/sum_j e**(z_j/T)` | `one-hot on argmax (T -> 0+, unique maximum) and -> uniform 1/n (T -> +inf)` |
| 1490 | `4397d0ea` | `Rule` | `Softmax Negative Temperature: T` | `0- concentrates on argmin` |
| 1491 | `3b646269` | `Rule` | `Log-Sum-Exp Limit: T*ln(sum_j e**(z_j/T))` | `max_j z_j as T -> 0+; and -> +inf (like T ln n) as T -> inf; max z <= LSE_T(z) <= max z + T ln n` |
| 1492 | `27c69d70` | `Rule` | `Softmax Gradient at Extreme Logits: d softmax_i/d z_j = softmax_i (delta_ij - softmax_j)` | `0 as the output saturates (vanishing gradient)` |
| 1493 | `33392976` | `Rule` | `Sigmoid Saturation: sigma(x) = 1/(1 + e**(-x))` | `1 (x -> +inf), 0 (x -> -inf), sigma'(x) = sigma(x)(1 - sigma(x)) -> 0 exponentially` |
| 1494 | `9ed8863e` | `Rule` | `Tanh Saturation: tanh(x)` | `+-1, tanh'(x) = 1 - tanh(x)**2 -> 0` |
| 1495 | `b785831a` | `Rule` | `ReLU Family Limits: ReLU(x) = max(0, x); leaky ReLU max(alpha x, x)` | `ReLU as alpha -> 0; softplus(beta x)/beta -> ReLU(x) as beta -> inf` |
| 1496 | `5c546f2d` | `Rule` | `GELU Limits: GELU(x) = x Phi(x)` | `x as x -> +inf, -> 0 as x -> -inf; GELU(x)/x -> 1/2 near 0 (derivative at 0 is 1/2)` |
| 1497 | `bbbc6553` | `Rule` | `Swish Limits: x sigma(beta x)` | `ReLU(x) as beta -> inf and -> x/2 as beta -> 0` |
| 1498 | `cb517e20` | `Rule` | `Lipschitz Constants of Activations` | `sigma' <= 1/4, tanh' <= 1, ReLU' in {0, 1}, softplus' = sigma <= 1; composition Lipschitz constant <= product of layer norms` |
| 1499 | `b42d719d` | `Rule` | `Lipschitz Constant Characterisation` | `L(f) = sup_(x != y) \|f(x) - f(y)\|/\|x - y\|; for differentiable f on a convex domain L(f) = sup_x \|Df(x)\|_op, and L(f o g) <= L(f) L(g)` |
| 1500 | `19b5ebe0` | `Rule` | `Vanishing/Exploding Gradient Limit: product of per-layer Jacobians with spectral norm < 1` | `0 and > 1 -> inf exponentially in depth; critical initialization keeps the norm at O(1)` |
| 1501 | `f260cdfc` | `Rule` | `Large-Width Limit (Neal): a single-hidden-layer network with iid weights and 1/sqrt(width) output scaling converges to a Gaussian process as width` | `inf (CLT)` |
| 1502 | `14e7ac76` | `Rule` | `Neural Tangent Kernel (Jacot et al.)` | `in the infinite-width limit with NTK parametrization the kernel Theta_t(x, x') = grad f(x) . grad f(x') is deterministic and constant during training: f_t follows kernel gradient flow` |
| 1503 | `f44d55f8` | `Rule` | `Lazy (Linearized) Training: f(x; w) ~ f(x; w_0) + grad_w f(x; w_0) . (w - w_0) holds as width` | `inf; features do not move (relative weight change -> 0)` |
| 1504 | `319d2aeb` | `Rule` | `Mean-Field Limit (Mei-Montanari-Nguyen, Chizat-Bach)` | `a two-layer net with 1/width scaling has empirical measure of neurons mu_t converging to the Wasserstein gradient flow of the energy functional on measures` |
| 1505 | `71a30b6a` | `Rule` | `muP / Maximal-Update Parametrization: scaling rules for width` | `inf in which feature learning is preserved and hyperparameters transfer across widths` |
| 1506 | `364b0db7` | `Rule` | `Infinite-Depth Limit: residual networks with branch scaling 1/sqrt(L) converge to neural SDEs / ODEs (neural ODE) as depth L` | `inf` |
| 1507 | `8a536dcf` | `Rule` | `Infinite-Width Deep Networks (NNGP)` | `K**(l+1)(x, x') = sigma_w**2 E_(f ~ N(0, K**l)) [phi(f(x)) phi(f(x'))] + sigma_b**2, with deterministic kernel recursion` |
| 1508 | `bc215e4d` | `Rule` | `Edge of Chaos: the correlation map c` | `c**(l+1) has fixed point 1; chi_1 = sigma_w**2 E[phi'(z)**2] = 1 separates the ordered (chi_1 < 1) and chaotic (chi_1 > 1) phases` |
| 1509 | `6b775864` | `Rule` | `Batch Normalisation Limit: normalising by (sigma**2 + eps)**(1/2): eps` | `0 gives exact standardisation (undefined when sigma -> 0); eps -> inf scales the input by 1/sqrt(eps)` |
| 1510 | `a02f699b` | `Rule` | `Layer-Norm Scale Invariance` | `LN(c x) = LN(x) for c > 0; gradient w.r.t. the pre-norm weights scales as 1/\|w\|` |
| 1511 | `648796c6` | `Rule` | `Cross-Entropy Saturation: -ln(softmax_y(z))` | `0 as z_y - max_(j != y) z_j -> +inf and grows linearly (like the margin) as the margin -> -inf` |
| 1512 | `97281b50` | `Rule` | `Label Smoothing Limit: eps` | `0 recovers the one-hot target; eps -> 1 gives the uniform target` |
| 1513 | `81af3014` | `Rule` | `Weight Decay Limit: L2 regularisation lambda\|w\|**2: as lambda` | `inf minimiser -> 0, as lambda -> 0+ -> the minimum-norm minimiser among empirical-risk minimisers (ridge-less limit)` |
| 1514 | `76de5fa3` | `Rule` | `Ridge Regression Limits: w_lambda = (X**T X + lambda I)**(-1) X**T y` | `pseudoinverse solution X**+ y as lambda -> 0+; -> (1/lambda) X**T y as lambda -> inf` |
| 1515 | `06e2df99` | `Rule` | `Implicit Bias of Gradient Descent: GD on separable logistic regression: w_t/\|w_t\|` | `max-margin SVM direction as t -> inf; GD on underdetermined least squares from zero init converges to the minimum-norm interpolant` |
| 1516 | `62ad8dea` | `Rule` | `Double Descent Limit: proportional asymptotics n, d` | `inf with d/n -> gamma: ridgeless test risk peaks at gamma = 1 and then decreases` |
| 1517 | `d5a31573` | `Rule` | `Marchenko-Pastur Law: eigenvalue distribution of (1/n) X X**T for X (p x n) iid entries variance 1, p/n` | `gamma in (0, inf) converges to MP law with support [(1 - sqrt(gamma))**2, (1 + sqrt(gamma))**2] (plus atom at 0 if gamma > 1)` |
| 1518 | `9c83b5db` | `Rule` | `Wigner Semicircle Law` | `eigenvalue distribution of W/sqrt(n) (W symmetric, iid entries variance 1) converges to the semicircle on [-2, 2]` |
| 1519 | `efde3786` | `Rule` | `Tracy-Widom Limit` | `for Wigner matrices W (symmetric, iid entries mean 0 variance 1) n**(2/3) * (lambda_max(W/sqrt(n)) - 2) ->_d TW_beta (beta = 1 for GOE, 2 for GUE)` |
| 1520 | `a3ae5d34` | `Rule` | `Law of Large Numbers for Minibatch Gradients: (1/B) sum_(i<=B) grad l_i` | `E grad l as B -> inf; noise covariance scales as 1/B` |
| 1521 | `0f30b273` | `Rule` | `Linear Scaling Rule` | `scaling the batch size by k and the learning rate by k keeps the SDE limit of SGD invariant for small eta (eta/B fixed)` |
| 1522 | `122f9416` | `Rule` | `SDE Limit of SGD: dX = -grad f(X) dt + sqrt(eta/B * Sigma(X)) dW as eta` | `0 with fixed eta/B (weak approximation of order 1)` |
| 1523 | `0b822a07` | `Rule` | `Langevin Limit: dX = -grad f(X) dt + sqrt(2T) dW has stationary density proportional to e**(-f/T); as T` | `0 mass concentrates on argmin f (Laplace method)` |
| 1524 | `35c1a1f9` | `Rule` | `Simulated Annealing Limit` | `with T_k >= c/ln(k + 2) and c large the chain converges in probability to the global minimiser set (Hajek)` |
| 1525 | `4fa3906c` | `Rule` | `Hamiltonian / Leapfrog Limit: leapfrog step size h` | `0 with fixed trajectory length approximates the exact Hamiltonian flow with error O(h**2); energy error stays bounded (symplectic)` |
| 1526 | `0916291e` | `Rule` | `Euler Method Convergence: y_(n+1) = y_n + h f(t_n, y_n) converges to the ODE solution as h` | `0 with global error O(h) (f Lipschitz)` |
| 1527 | `35621d9b` | `Rule` | `Stiffness Limit: for y' = -lambda y explicit Euler is stable only for h < 2/lambda; implicit Euler y_(n+1) = y_n/(1 + h lambda)` | `0 for every h > 0 (A-stable)` |
| 1528 | `a0c364dd` | `Rule` | `Compound-Interest Limit and Discretisation: (1 + r/n)**(n t)` | `e**(r t) as n -> inf (continuous compounding)` |
| 1529 | `a73e515d` | `Rule` | `Quadrature Convergence Limits: composite trapezoid error` | `0 as O(h**2); Simpson O(h**4); Gauss-Legendre with n nodes exact for degree 2n - 1 and converges geometrically for analytic integrands` |
| 1530 | `3136d56a` | `Rule` | `Interpolation Limit (Runge): equispaced polynomial interpolation of 1/(1 + 25 x**2) on [-1, 1] diverges as n` | `inf near the endpoints; Chebyshev nodes converge` |
| 1531 | `175d4b1e` | `Rule` | `Lebesgue Constant: equispaced nodes Lambda_n ~ 2**(n+1)/(e n ln n)` | `inf exponentially; Chebyshev nodes Lambda_n ~ (2/pi) ln n + 0.9625...` |
| 1532 | `42838f7a` | `Rule` | `Weierstrass Approximation Limit: for f continuous on [a, b] the Bernstein polynomials B_n f(x) = sum_k f(k/n) C(n,k) x**k (1 - x)**(n-k)` | `f uniformly` |
| 1533 | `31e5ceec` | `Rule` | `Power Method Limit: x_k = A**k x_0/\|A**k x_0\|` | `dominant eigenvector, with rate \|lambda_2/lambda_1\|**k if lambda_1 is simple dominant and x_0 has a nonzero component` |
| 1534 | `753ef163` | `Rule` | `Condition Number Limit: kappa(A) = sigma_max/sigma_min` | `inf as A -> singular; relative perturbation error in the solution of Ax = b is bounded by kappa(A) times relative data error` |
| 1535 | `00224282` | `Rule` | `Krylov / CG Limit` | `conjugate gradients on an SPD system converges in at most n steps in exact arithmetic with error bound ((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k` |


#### P11.C02 Numerics and Machine-Learning Limits Table  (leaves 1536..1651, 116 leaves)

| ord | key | kind | expression | limit (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Machine arithmetic and numerical differentiation** | |
| 1536 | `809cdfc6` | `Row` | `lim_(h->0) (f(x + h) - f(x))/h (exact arithmetic)` | `f'(x)` |
| 1537 | `b6fb9e62` | `Row` | `lim_(h->0) (f(x + h) - f(x - h))/(2*h)` | `f'(x) (central difference, error ~ h**2*f'''/6)` |
| 1538 | `145c7d29` | `Row` | `lim_(h->0) (f(x + h) - 2*f(x) + f(x - h))/h**2` | `f''(x) (error ~ h**2*f''''/12)` |
| 1539 | `77fbee98` | `Row` | `lim_(h->0) Im f(x + i*h)/h` | `f'(x) (complex step, real-analytic f)` |
| 1540 | `1f43beda` | `Row` | `lim_(h->0) (-f(x + 2h) + 8f(x + h) - 8f(x - h) + f(x - 2h))/(12h)` | `f'(x) (five-point stencil, error O(h**4))` |
| 1541 | `ee228571` | `Row` | `lim_(h->0) (3f(x) - 4f(x - h) + f(x - 2h))/(2h)` | `f'(x) (backward second-order formula)` |
| 1542 | `d98e8e00` | `Row` | `lim_(n->inf) (1 + 1/n)**n computed in floating point` | `1 (for n >= 2**53 the sum 1 + 1/n rounds to 1: the numerical limit differs from e)` |
| 1543 | `ab84e841` | `Row` | `lim_(x->0) fl((1 - cos x)/x**2) in floating point` | `0 once x**2 < eps_mach-level (true limit 1/2; the naive formula suffers cancellation)` |
| 1544 | `f8da6905` | `Row` | `lim_(x->0) expm1(x)/x` | `1` |
| 1545 | `21b75b4b` | `Row` | `lim_(x->0) log1p(x)/x` | `1` |
| 1546 | `a3ac15a6` | `Row` | `lim_(x->0) (sqrt(1 + x) - 1)/x computed as x/(x*(sqrt(1 + x) + 1))` | `1/2 (stable form)` |
| 1547 | `bffa75d1` | `Row` | `lim_(x->inf) sqrt(x**2 + 1) - x computed as 1/(sqrt(x**2 + 1) + x)` | `0 (stable form)` |
| 1548 | `3e1e9adf` | `Row` | `lim_(n->inf) eps_mach (float32)` | `2**(-23) = 1.1920929e-07 (constant, not a limit)` |
| 1549 | `43117fe0` | `Row` | `lim_(p->inf) 2**(1 - p)` | `0 (machine epsilon of a p-bit significand)` |
| 1550 | `2d5d914d` | `Row` | `lim_(k->inf) fl(sum_(j=1..k) 1/j) in float32` | `stagnates near 15.4 (the term 1/k drops below eps_mach times the sum)` |
| 1551 | `a823c734` | `Row` | `lim_(n->inf) (1 + x/n)**n via (1 + x/n) in floating point` | `e**x only while n < 1/eps_mach; fails beyond` |
| | | | **Sequences of iterates** | |
| 1552 | `79861b48` | `Row` | `lim_(n->inf) x_n, x_(n+1) = (x_n + 2/x_n)/2, x_0 = 1` | `sqrt(2) (Babylonian, quadratic)` |
| 1553 | `c66b8bc6` | `Row` | `lim_(n->inf) x_n, x_(n+1) = cos(x_n)` | `0.7390851332... (Dottie number, unique fixed point of cos)` |
| 1554 | `90bfa9f2` | `Row` | `lim_(n->inf) x_n, x_(n+1) = sqrt(2 + x_n), x_0 = 0` | `2` |
| 1555 | `d4e28b01` | `Row` | `lim_(n->inf) x_n, x_(n+1) = 1 + 1/x_n, x_0 = 1` | `(1 + sqrt(5))/2 (ratios of Fibonacci numbers)` |
| 1556 | `ac71c69e` | `Row` | `lim_(n->inf) x_n, x_(n+1) = x_n**2, \|x_0\| < 1` | `0 (doubly exponential)` |
| 1557 | `81ba20e3` | `Row` | `lim_(n->inf) x_n, x_(n+1) = 1/(2 - x_n), x_0 in [0, 1)` | `1 (monotone, slow: e_n ~ 1/n)` |
| 1558 | `08c11c66` | `Row` | `lim_(n->inf) x_n, x_(n+1) = ln(1 + x_n), x_0 > 0` | `0 (sub-linear: n*x_n -> 2)` |
| 1559 | `b8093293` | `Row` | `lim_(n->inf) x_n, x_(n+1) = sin(x_n), x_0 in (0, pi)` | `0 (sqrt(n/3)*x_n -> 1)` |
| 1560 | `dc6e87ff` | `Row` | `lim_(n->inf) a_n, AGM a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n)` | `M(a_0, b_0), the common limit (quadratic convergence)` |
| 1561 | `7e2ba8d0` | `Row` | `lim_(n->inf) p_n/q_n of the continued fraction [a_0; a_1, a_2, ...]` | `the value of the continued fraction (convergents)` |
| 1562 | `042fd55d` | `Row` | `lim_(n->inf) x_n, Newton on f(x) = x**2 - a, x_0 > 0` | `sqrt(a)` |
| 1563 | `77b4ceef` | `Row` | `lim_(n->inf) x_n, Newton on f(x) = x**3 - 2*x + 2, x_0 = 0` | `no limit (2-cycle 0, 1)` |
| 1564 | `3edc1210` | `Row` | `lim_(n->inf) x_n, x_(n+1) = r*x_n*(1 - x_n), 0 < r <= 1` | `0` |
| 1565 | `89c924d4` | `Row` | `lim_(n->inf) x_n, x_(n+1) = r*x_n*(1 - x_n), 1 < r < 3` | `1 - 1/r (attracting fixed point)` |
| 1566 | `43ecb382` | `Row` | `lim_(n->inf) x_n, x_(n+1) = r*x_n*(1 - x_n), r = 3.2` | `attracting period-2 orbit (no limit, two subsequential limits)` |
| 1567 | `f22a113b` | `Row` | `lim_(k->inf) (r_k - r_(k-1))/(r_(k+1) - r_k), r_k period-doubling thresholds of the logistic map` | `delta = 4.669201609... (Feigenbaum)` |
| | | | **Optimization and learning dynamics** | |
| 1568 | `96232785` | `Row` | `lim_(t->inf) x_t, GD on f = (1/2)*lambda*x**2 with eta < 2/lambda` | `0 (rate \|1 - eta*lambda\|)` |
| 1569 | `eaeec99d` | `Row` | `lim_(t->inf) x_t, GD on f = (1/2)*lambda*x**2 with eta = 2/lambda, x_0 != 0` | `DNE (x_t = (-1)**t*x_0)` |
| 1570 | `5951b88b` | `Row` | `lim_(t->inf) x_t, GD on f = (1/2)*lambda*x**2 with eta > 2/lambda` | `inf in modulus (divergence)` |
| 1571 | `b2efcf4e` | `Row` | `lim_(eta->0, t = k*eta fixed) x_k` | `x(t) (Euler scheme of gradient flow)` |
| 1572 | `6bd0ece2` | `Row` | `lim_(t->inf) x(t) of x' = -x` | `0` |
| 1573 | `12578f25` | `Row` | `lim_(t->inf) f(x(t)) for gradient flow of a bounded-below f` | `exists (nonincreasing, bounded) and grad f(x(t)) -> 0 along the flow` |
| 1574 | `0dfef8c7` | `Row` | `lim_(t->inf) \|w_t\|, GD on separable logistic loss` | `+inf (log t growth)` |
| 1575 | `6c10671e` | `Row` | `lim_(t->inf) w_t/\|w_t\|, GD on separable logistic loss` | `max-margin (hard-margin SVM) direction` |
| 1576 | `f56d5fad` | `Row` | `lim_(t->inf) 1/t * sum_(s<=t) 1/s` | `0 (harmonic partial sums grow like ln t, divided by t)` |
| 1577 | `b88bfb1d` | `Row` | `lim_(T->inf) sum_(t<=T) 1/t` | `+inf (Robbins-Monro first condition)` |
| 1578 | `257c0d4d` | `Row` | `lim_(T->inf) sum_(t<=T) 1/t**2` | `pi**2/6 (second condition satisfied)` |
| 1579 | `9353a78d` | `Row` | `lim_(T->inf) sum_(t<=T) t**(-alpha)` | `+inf iff alpha <= 1; converges iff alpha > 1` |
| 1580 | `55409c58` | `Row` | `lim_(T->inf) sum_(t<=T) (1 - beta)*beta**(T - t)` | `1 (EMA weights sum to 1 - beta**T -> 1)` |
| 1581 | `dbc53cf6` | `Row` | `lim_(t->inf) 1/(1 - beta**t)` | `1 (Adam bias-correction factor, 0 < beta < 1)` |
| 1582 | `c5378e1c` | `Row` | `lim_(t->inf) (1 - beta**t)/(1 - beta)` | `1/(1 - beta) (geometric sum; effective window length)` |
| 1583 | `37e56b7c` | `Row` | `lim_(beta->1-) (1 - beta) * sum_(k>=0) beta**k a_k` | `lim a_k if it exists (Abel mean; EMA of a convergent sequence)` |
| 1584 | `c0bb7e3a` | `Row` | `lim_(t->inf) m_t, m_t = beta*m_(t-1) + (1 - beta)*g` | `g (constant input, 0 < beta < 1, m_0 arbitrary)` |
| 1585 | `b6b2ea3c` | `Row` | `lim_(t->inf) v_t = rho v_(t-1) + (1 - rho)*g**2` | `g**2 (constant g)` |
| 1586 | `8b425a52` | `Row` | `eta_T of the cosine schedule eta_t = (eta_0/2)*(1 + cos(pi*t/T))` | `0 (final value; eta_0 at t = 0)` |
| 1587 | `0918abeb` | `Row` | `lim_(t->inf) eta_0*gamma**t (exponential decay, 0 < gamma < 1)` | `0 (sum eta_t < inf: Robbins-Monro first condition fails)` |
| 1588 | `97dc65f0` | `Row` | `lim_(t->inf) eta_0/sqrt(t)` | `0 (sum diverges, sum of squares diverges logarithmically: second condition fails)` |
| 1589 | `2b28a14a` | `Row` | `lim_(t->inf) sqrt(t) * (x_bar_t - x*) in distribution (Polyak-Ruppert)` | `N(0, H**(-1) Sigma H**(-1))` |
| 1590 | `41046949` | `Row` | `lim_(warmup length -> 0) linear warmup eta_t = eta_max*min(1, t/T_w)` | `constant eta_max schedule` |
| | | | **Activations, softmax, and normalisation** | |
| 1591 | `30a987e5` | `Row` | `lim_(x->+inf) sigma(x) = 1/(1 + e**(-x))` | `1` |
| 1592 | `570fab40` | `Row` | `lim_(x->-inf) sigma(x)` | `0` |
| 1593 | `4ef6bbd4` | `Row` | `lim_(x->+-inf) sigma'(x) = sigma(x)*(1 - sigma(x))` | `0 (sigma' ~ e**(-\|x\|))` |
| 1594 | `69e933b4` | `Row` | `lim_(x->0) sigma(x)` | `1/2` |
| 1595 | `85b4f95e` | `Row` | `lim_(x->+-inf) tanh'(x)` | `0` |
| 1596 | `3c3c3f5e` | `Row` | `lim_(x->+inf) ReLU(x)/x` | `1` |
| 1597 | `b28cf52f` | `Row` | `lim_(x->-inf) ReLU(x)` | `0` |
| 1598 | `bfd49cb5` | `Row` | `lim_(alpha->0) max(alpha*x, x)` | `ReLU(x) (leaky ReLU)` |
| 1599 | `13b149e3` | `Row` | `lim_(beta->inf) (1/beta)*ln(1 + e**(beta*x))` | `max(0, x) (softplus with sharpness beta)` |
| 1600 | `1aa377e4` | `Row` | `lim_(beta->0+) (1/beta)*ln(1 + e**(beta*x)) - ln(2)/beta` | `x/2` |
| 1601 | `e8511867` | `Row` | `lim_(x->+inf) ln(1 + e**x) - x` | `0` |
| 1602 | `871c9df0` | `Row` | `lim_(x->-inf) ln(1 + e**x)` | `0 (like e**x)` |
| 1603 | `b7fad10f` | `Row` | `lim_(x->+inf) GELU(x) - x` | `0` |
| 1604 | `dfc5faf0` | `Row` | `lim_(x->-inf) GELU(x)` | `0` |
| 1605 | `c953b32d` | `Row` | `lim_(x->+inf) x*sigma(x) - x` | `0 (swish)` |
| 1606 | `3eddad55` | `Row` | `lim_(beta->inf) x*sigma(beta*x)` | `max(0, x) (swish with sharpness beta)` |
| 1607 | `ec7f1d24` | `Row` | `lim_(x->-inf) ELU(x) = alpha*(e**x - 1)` | `-alpha` |
| 1608 | `d92c9e7d` | `Row` | `lim_(x->+inf) softsign(x) = x/(1 + \|x\|)` | `1` |
| 1609 | `832e0ff1` | `Row` | `lim_(T->0+) softmax(z/T)_i` | `1 if z_i = max z (unique), 0 otherwise (argmax one-hot)` |
| 1610 | `c1c00f3b` | `Row` | `lim_(T->0+) softmax(z/T)_i with k tied maxima` | `1/k on the tied indices, 0 elsewhere` |
| 1611 | `634657be` | `Row` | `lim_(T->+inf) softmax(z/T)_i` | `1/n (uniform)` |
| 1612 | `44a11ba6` | `Row` | `lim_(T->0+) T*ln(sum_j e**(z_j/T))` | `max_j z_j` |
| 1613 | `a45d91da` | `Row` | `lim_(T->+inf) (T*ln(sum_j e**(z_j/T)) - T*ln(n))` | `mean(z) (first-order expansion: LSE_T = T ln n + mean(z) + O(1/T))` |
| 1614 | `8838414e` | `Row` | `lim_(T->0+) -T*ln(sum_j e**(-z_j/T))` | `min_j z_j (soft-min)` |
| 1615 | `7cea09dd` | `Row` | `lim_(z_y - max_(j != y) z_j -> +inf) -ln softmax_y(z)` | `0` |
| 1616 | `321ff695` | `Row` | `lim_(margin -> -inf) -ln softmax_y(z) / \|margin\|` | `1 (linear growth)` |
| 1617 | `6ceaf328` | `Row` | `lim_(x->+inf) sigma(x)**n` | `1` |
| 1618 | `85a4cdd3` | `Row` | `lim_(n->inf) sigma(n*x)` | `1_(x > 0) + (1/2)*1_(x = 0) (Heaviside as sigmoid sharpness -> inf)` |
| 1619 | `ca457adb` | `Row` | `lim_(n->inf) (1/2)*(1 + tanh(n*x))` | `H(x) for x != 0 (Heaviside limit)` |
| 1620 | `ac82d19c` | `Row` | `lim_(n->inf) n*sigma'(n*x)` | `delta(x) in D' (sigma' is a bump with integral 1)` |
| 1621 | `27a7f3fb` | `Row` | `lim_(n->inf) sqrt(x**2 + 1/n**2)` | `\|x\| (smooth absolute value)` |
| 1622 | `8442cb7e` | `Row` | `lim_(p->inf) (sum_i \|x_i\|**p)**(1/p)` | `max_i \|x_i\| (l**p norm tends to l**inf)` |
| 1623 | `41077dea` | `Row` | `lim_(p->0+) sum_i \|x_i\|**p` | `number of nonzero entries (l**0 pseudo-norm)` |
| 1624 | `7c3037cf` | `Row` | `lim_(p->1+) \|x\|_p` | `\|x\|_1` |
| 1625 | `d024e4f3` | `Row` | `lim_(eps->0) x/sqrt(x**2 + eps**2)` | `sign(x) for x != 0` |
| 1626 | `bddf68ab` | `Row` | `lim_(eps->0) (x - mean)/sqrt(var + eps)` | `standardised value (batch/layer norm), undefined at var = 0 as eps -> 0` |
| 1627 | `560ce16e` | `Row` | `lim_(sigma->0) E[phi(x + sigma*Z)]` | `phi(x) (randomised smoothing of a continuous phi)` |
| 1628 | `5086e066` | `Row` | `lim_(p->0) dropout rescaled x*mask/(1 - p)` | `x (identity)` |
| | | | **Width, depth, and kernel limits** | |
| 1629 | `d3f15080` | `Row` | `lim_(m->inf) (1/sqrt(m)) * sum_(i=1..m) a_i*phi(w_i . x), iid a_i, w_i` | `Gaussian process N(0, K(x, x')) with K = E[a**2]*E[phi(w . x) phi(w . x')] (Neal)` |
| 1630 | `74413eb8` | `Row` | `lim_(m->inf) Theta_m(x, x') (empirical NTK of width m)` | `deterministic limit Theta_inf(x, x') (NTK parametrization)` |
| 1631 | `d414e5c0` | `Row` | `lim_(m->inf) \|\|w_t - w_0\|\|/\|\|w_0\|\|` | `0 (lazy training; relative weight movement O(1/sqrt(m)))` |
| 1632 | `121f4568` | `Row` | `lim_(m->inf) (1/m) sum_(i=1..m) delta_(theta_i(t))` | `mu_t, solution of the mean-field (Wasserstein) gradient flow` |
| 1633 | `57461323` | `Row` | `lim_(L->inf) h_L, h_(l+1) = h_l + (1/L)*f(h_l, l/L)` | `solution of the neural ODE h'(s) = f(h(s), s) at s = 1` |
| 1634 | `da5b3b20` | `Row` | `lim_(L->inf) h_L, h_(l+1) = h_l + (1/sqrt(L))*f(h_l)*xi_l (iid noise)` | `solution of an SDE (neural SDE)` |
| 1635 | `264c454f` | `Row` | `lim_(l->inf) q_l, q_(l+1) = sigma_w**2*E[phi(sqrt(q_l)*z)**2] + sigma_b**2` | `a fixed point q* of the variance map when the iteration converges (z ~ N(0, 1))` |
| 1636 | `fe16845e` | `Row` | `lim_(l->inf) c_l, correlation map of a deep tanh network at chi_1 < 1` | `1 (ordered phase: inputs become perfectly correlated)` |
| 1637 | `289e01b5` | `Row` | `lim_(l->inf) c_l, correlation map at chi_1 > 1` | `c* < 1 (chaotic phase)` |
| 1638 | `96fde0bb` | `Row` | `lim_(n->inf) (1/n) X X**T eigenvalue distribution (p/n -> gamma)` | `Marchenko-Pastur law with ratio gamma` |
| 1639 | `648e5d9c` | `Row` | `lim_(n->inf) eigenvalue distribution of W/sqrt(n)` | `semicircle law on [-2, 2], density sqrt(4 - x**2)/(2*pi)` |
| 1640 | `4c60b959` | `Row` | `lim_(n->inf) lambda_max(W/sqrt(n))` | `2 (a.s.)` |
| 1641 | `223b2514` | `Row` | `lim_(n->inf) lambda_max((1/n) X X**T), p/n -> gamma` | `(1 + sqrt(gamma))**2 (a.s., Bai-Yin)` |
| 1642 | `a303b7e9` | `Row` | `lim_(n->inf) lambda_min((1/n) X X**T), p/n -> gamma < 1` | `(1 - sqrt(gamma))**2 (a.s., Bai-Yin)` |
| 1643 | `d7242822` | `Row` | `lim_(n->inf) lambda_max(W/sqrt(n)) fluctuation n**(2/3)*(lambda_max - 2)` | `Tracy-Widom law` |
| 1644 | `72505b2e` | `Row` | `lim_(lambda->0+) (X**T X + lambda I)**(-1) X**T y` | `X**+ y (Moore-Penrose pseudoinverse solution; minimum-norm least squares)` |
| 1645 | `0a586178` | `Row` | `lim_(lambda->+inf) lambda*(X**T X + lambda I)**(-1) X**T y` | `X**T y` |
| 1646 | `7c212545` | `Row` | `lim_(k->inf) x_k, power iteration x_(k+1) = A x_k/\|A x_k\|` | `dominant eigenvector (direction), \|lambda_2/lambda_1\|**k rate` |
| 1647 | `f3b05fe5` | `Row` | `limsup_(k->inf) (\|e_k\|_A/\|e_0\|_A)**(1/k) for conjugate gradients on an SPD system` | `<= (sqrt(kappa) - 1)/(sqrt(kappa) + 1)` |
| 1648 | `f9ed4503` | `Row` | `lim_(h->0) global error of the Euler method on y' = f(t, y)` | `0 (O(h) for Lipschitz f)` |
| 1649 | `0d6408ac` | `Row` | `lim_(n->inf) B_n f(x) (Bernstein polynomial)` | `f(x) uniformly on [0, 1] for continuous f` |
| 1650 | `85635975` | `Row` | `lim_(n->inf) max_x \|f(x) - p_n(x)\| (Chebyshev interpolation, analytic f)` | `0 geometrically fast` |
| 1651 | `0ebb1329` | `Row` | `lim_(n->inf) max_x \|1/(1 + 25 x**2) - p_n(x)\| (equispaced interpolation, Runge)` | `+inf` |


### Part P12 — FALLBACK AND APPROXIMATION METHODS: LIMITS  (leaves 1652..1983)


#### P12.C01 Fallback Diagnosis - Which Method Fills Which Rung of the Limit Ladder (numbers checked in pure Python)  (leaves 1652..1667, 16 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Classify the object first** | |
| 1652 | `48d591de` | `Row` | `Sequence or function, point or infinity` | `sequence a_n -> use the sequence ladder (ratio/recurrence/Richardson/Levin); f(x) at x -> +inf with exp/log building blocks -> Hardy-field/Gruntz ladder; f(x) at finite a with analytic pieces -> series/Puiseux ladder; several variables -> blow-up/path ladder` |
| 1653 | `02c8d66e` | `Row` | `Convergence-type probe from three samples` | `with d_n = s_(n+1) - s_n the ratio r_n = d_n/d_(n-1) -> q with abs(q) < 1 means linear (use Aitken/Wynn epsilon, E(q) exact for one geometric mode); r_n -> 1 with n*(1 - r_n) -> p + 1 means algebraic s_n - S ~ c*n**(-p) (use Richardson in 1/n or Levin u, Wynn rho); r_n -> 1 slower than that (r_n = 1 - 1/(n ln n)) means logarithmic/sub-algebraic (only Levin-type with extra structure or analytic reformulation); r_n -> -q means alternating geometric (use Levin t, CVZ or Euler transform); r_n erratic means several modes or noise (use Levin u/v or Pade with a larger window)` |
| 1654 | `61f8830e` | `Row` | `Exponent estimator for s_n - S ~ c*n**(-p)` | `p ~ log2((s_n - s_(n/2))/(s_(2n) - s_n)): measured 0.4996, 0.9995, 1.9992 for true p = 0.5, 1, 2 at n = 2000 on partial sums of k**(-1-p); the estimate feeds the exponent list of generalised Richardson` |
| 1655 | `cadfd286` | `Row` | `Geometric-ratio estimator` | `q ~ (s_n - s_(n-1))/(s_(n-1) - s_(n-2)): 0.700000000003 for s_n = 1 - 0.7**n after 30 terms (exact for a single geometric mode, so Aitken is then exact)` |
| 1656 | `e0fbdd7f` | `Row` | `Cancellation probe for symbolic limits` | `evaluate the expression at x = 10, 30, 40 in float64 and in 120-digit decimal: e**x*(e**(1/x - e**(-x)) - e**(1/x)) gives -1.105145 (both), -1.03457 against -1.033895, then 0 against -1.025315 at x = 40; a disagreement beyond 1e-6 relative marks the expression as exp-log with cancellation, so go to Gruntz/series with order tracking, not to float sampling` |
| 1657 | `a66411bf` | `Row` | `Growth probe by log-ratio` | `for exp-log f, g -> inf compare ln f/ln g at x = 1e2, 1e6, 1e12, 1e30: ln(x)**2/sqrt(x) = 2.12, 0.191, 7.6e-4, 4.8e-12, so x**(ln x) is of lower growth class than e**(sqrt x) (comparability class by lim ln f/ln g = 0)` |
| 1658 | `42a48c01` | `Row` | `Oscillation/essential-singularity probe` | `sample along 8 rays z = r*e**(i*theta) in the complex plane: exp(1/z) at r = 1e-3 has ln abs = +1000, 0, -1000, -707 at theta = 0, pi/2, pi, 3*pi/4; different ray limits (inf, bounded, 0) prove that no limit exists and select the one-sided or sectorial formulation` |
| | | | **Selection table: feature -> method (fills the rung)** | |
| 1659 | `1ac42411` | `Row` | `exp-log expression at +inf, indeterminate after algebra` | `Gruntz mrv algorithm; series in the mrv representative w with coefficients from lower classes; zero-test oracle needed for cancellation` |
| 1660 | `60e7e1c1` | `Row` | `analytic at a, 0/0` | `Taylor/Puiseux with order tracking; if leading terms cancel to depth m increase the order until a nonzero coefficient appears (terminates for analytic non-null functions)` |
| 1661 | `acc507cc` | `Row` | `sequence with a convergent slowly varying tail` | `Richardson with the measured exponent list; if exponents unknown use Levin u with beta = 1 or the Wynn rho algorithm` |
| 1662 | `9a032b1e` | `Row` | `alternating or complex-ratio sequence` | `Wynn epsilon, Levin t (omega_n = a_n), Cohen-Villegas-Zagier (alternating, certified rate 5.828**(-n))` |
| 1663 | `2cdcc0fe` | `Row` | `logarithmic convergence r_n -> 1` | `Levin u, Wynn rho (needs x_n = n or n + beta), Brezinski theta, Euler-Maclaurin tail; Aitken only halves the error gain per step` |
| 1664 | `4f8b6605` | `Row` | `divergent series or asymptotic series with a finite wanted value` | `Pade/Borel/conformal map when the Borel transform is analytic along the positive axis; Levin u on the partial sums when terms are factorially growing and alternating` |
| 1665 | `c30b96f6` | `Row` | `integral or sum with parameter` | `dominated/monotone convergence check first; Laplace/Watson/steepest descent if a maximiser or endpoint dominates; Tauberian theorem when only a transform is known` |
| 1666 | `524c0d76` | `Row` | `multivariable` | `restrict to curves y = k*x**m (Newton polygon of the denominator), then blow-up with weighted polar coordinates; Lojasiewicz exponent for rigorous bounds` |
| 1667 | `e89046c9` | `Row` | `rigorous value or inequality needed` | `Taylor model or interval enclosure with explicit remainder; epsilon-N certificate by solving the inequality for N; flag float results as estimates` |


#### P12.C02 Asymptotic Scales, Hardy Fields, and the Gruntz Algorithm  (leaves 1668..1692, 25 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1668 | `9c66477d` | `Rule` | `Hardy Field Germ Properties` | `a Hardy field is a field H of germs at +inf of real functions closed under differentiation; every element is eventually strictly positive, strictly negative or zero, and every element has a limit in R u {-inf, +inf} at +inf (Rosenlicht, Bourbaki), so limits of elements never oscillate` |
| 1669 | `902720cf` | `Rule` | `Hardy Logarithmico-Exponential Class` | `functions built from x and real constants by +, -, *, /, exp, log (and algebraic operations) form a Hardy field (Hardy 1910), hence every such limit at +inf exists in the extended reals; this is the class on which Gruntz-type algorithms are complete up to the zero-equivalence oracle` |
| 1670 | `3bffac53` | `Rule` | `Hardy Field Order` | `f < g iff g - f is eventually positive; f is dominated by g (f << g) iff lim f/g = 0; Hardy-field ordering is total, so the leading term of an expression is always well defined` |
| 1671 | `ffafdab5` | `Rule` | `Comparability Class: for f, g` | `+-inf in a Hardy field, f ~ g (same comparability class) iff lim ln abs(f)/ln abs(g) is finite and nonzero; x**a (a > 0) are all one class, e**x**k another, e**e**x higher; ln x is lower than every x**a` |
| 1672 | `aa53638a` | `Rule` | `Asymptotic Scale Definition: a family phi_n with phi_(n+1) = o(phi_n) as x` | `a is a scale; f ~ sum a_n phi_n means f - sum_(n<N) a_n phi_n = O(phi_N) for every N; the coefficients are unique for a given scale` |
| 1673 | `16f4b957` | `Rule` | `Standard Scale for Exp-Log Limits` | `x, ln x, ln ln x, ... nested powers x**a (ln x)**b (ln ln x)**c ...; one factor from each level gives a totally ordered monomial group, and any exp-log germ has a leading monomial in it after extracting e**(g) factors` |
| 1674 | `d6bc846b` | `Rule` | `MRV Set (Gruntz): the most rapidly varying subexpressions of an exp-log expression e at +inf: the members of the highest comparability class among the subterms f with f` | `+-inf of the form x or e**g (g -> +-inf); computed recursively by max of the sets of children, with exp(g) joining the set of g only when g -> +-inf` |
| 1675 | `c02d02aa` | `Rule` | `MRV Recursion Rules: mrv(constant) = empty, mrv(x) = {x}, mrv(f + g) = mrv(f * g) = max(mrv f, mrv g), mrv(f**c) = mrv(ln f) = mrv(f), mrv(e**f) = max({e**f}, mrv f) if f` | `+-inf else mrv(f); max of two sets is the one of higher class, their union if the classes coincide` |
| 1676 | `460cf70c` | `Rule` | `MRV Level Raise: if x itself lies in the mrv set, replace the variable by x = e**y (y` | `+inf) and rewrite the expression; this strictly lowers the tower height of every remaining subexpression (the measure used for termination)` |
| 1677 | `145c8ef9` | `Rule` | `MRV Rewrite With Representative: choose w in the mrv set with w` | `0+ (w = e**(-h) with h a mrv-class function, replacing elements of the set by 1/w if they tend to +inf); each f = e**g in the set equals A(x) * w**c with c rational (comparable classes give c = lim g/h) and A(x) = e**(g - c*h) of lower class` |
| 1678 | `c9a772be` | `Rule` | `Gruntz Series Step` | `after substitution the expression is a power series in w whose coefficients lie in the lower classes (and are expanded recursively); the limit is determined by the leading term c(x) w**e: e > 0 gives 0, e < 0 gives sign(lim c)*inf, e = 0 gives lim c(x) by recursion on a lower class` |
| 1679 | `be494499` | `Rule` | `Gruntz Worked Example` | `lim e**x*(e**(1/x - e**(-x)) - e**(1/x)) = -1: mrv set {e**x, e**(-x)}, w = e**(-x), e**(-e**(-x)) = 1 - w + w**2/2 - ..., the expression is e**(1/x)*(-1 + w/2 - ...) so the limit is lim -e**(1/x) = -1 (verified in 120 digits: -1.105146, -1.033895, -1.025315 at x = 10, 30, 40, approaching -1 like -e**(1/x); float64 at x = 40 returns 0)` |
| 1680 | `e091eb61` | `Rule` | `Gruntz Cancellation Problem` | `the leading coefficient may be identically zero (e**(x + e**(-x)) - e**x - 1: with w = e**(-x), e**x*(e**w - 1) = 1 + w/2 + w**2/6 + ..., the constant terms cancel and the limit 0 needs the next term w/2), so the algorithm must keep computing series terms; the number of terms needed is not bounded a priori and a zero-equivalence test for constants and lower-class functions is required at each step (Richardson 1968: zero-testing is undecidable for classes containing abs and sin; for exp-log constants completeness relies on a Schanuel-type conjecture)` |
| 1681 | `f22d66ef` | `Rule` | `Zero Equivalence Oracle` | `exp-log constants are tested by high-precision numerical evaluation (increase the precision until the value is provably nonzero or exceeds a heuristic bound) or by Schanuel's conjecture; an implementation that uses floating evaluation only must tag the result as a conjectured zero` |
| 1682 | `2edb3c8f` | `Rule` | `Gruntz Termination Measure` | `every recursive call (mrv level raise, coefficient limit) works on a subexpression of strictly lower exp-log nesting, which bounds the recursion depth by the nesting depth of the input (the series length at each level is the open part: see the cancellation problem)` |
| 1683 | `67d680db` | `Rule` | `Shackell Nested Expansions` | `an alternative to mrv series for exp-log functions: write f in a nested form (iterated exp and log of expansions in x) and compute the leading term by exp-log arithmetic; the limit follows from the leading term, with the same zero-test requirement` |
| 1684 | `7c8f3ed5` | `Rule` | `Transseries Definition` | `formal well-based sums of c_m * m (c_m real, m monomials of a totally ordered group generated by x, ln x, e**x, ...) with the operations exp and log defined termwise; the field R((x**-1))^LE of logarithmic-exponential transseries is closed under differentiation, composition and contains every exp-log germ; ordering by the sign of the leading coefficient` |
| 1685 | `7bb6f871` | `Rule` | `Transseries Limit Rule` | `lim_(x->+inf) T(x) for a transseries T equals the coefficient of the monomial 1 when every monomial larger than 1 has zero coefficient, 0 when all monomials are smaller than 1, and sign(c)*inf for the leading monomial c*m with m > 1; this is the same decision as the leading-exponent test of the Gruntz series step` |
| 1686 | `f02b200a` | `Rule` | `Grid-Based Versus Well-Based Transseries` | `grid-based series have exponents drawn from a finitely generated grid and are closed under the operations needed for solving algebraic and differential equations (Ecalle, van der Hoeven); well-based allows a transfinite support (needed for infinitely many iterated logarithm levels)` |
| 1687 | `19609bef` | `Rule` | `Hardy Field Closure Under Integration and Exponentials` | `if g in a Hardy field H then an antiderivative y of g and e**g extend H to a Hardy field (Bourbaki, Singer), so limits at +inf of integrals of exp-log germs and of exponentials of Hardy germs exist in the extended reals` |
| 1688 | `60ca29ce` | `Rule` | `Rosenlicht Rank` | `the rank of a Hardy field (number of nontrivial comparability classes in its value group) of an exp-log extension of R(x) is finite (Rosenlicht 1983), which bounds the number of comparability levels the Gruntz recursion can meet` |
| 1689 | `97ae2226` | `Rule` | `Landau Symbols for Limits` | `f = O(g) iff lim sup abs(f/g) < inf; f = o(g) iff lim f/g = 0; f ~ g iff lim f/g = 1; f = Theta(g) iff both bounded; f ~ g is not stable under exp (x + 1 ~ x but e**(x + 1) is not ~ e**x), a rule that must be refused before substituting an asymptotic equivalent in an exponent` |
| 1690 | `b5994de3` | `Rule` | `Asymptotic Equivalence Substitution Rule` | `replacing a factor or a divisor by an equivalent is allowed for products, quotients, powers with fixed exponent and for composition with a function f with f(c*y) ~ c**k f(y) (regularly varying), never for sums (cancellation) or arguments of exp or of a function of exponential type` |
| 1691 | `809ed800` | `Rule` | `Regular Variation (Karamata): a positive measurable L slowly varying means L(c*x)/L(x)` | `1 for each c > 0; f regularly varying of index rho means f(c*x)/f(x) -> c**rho; the uniform convergence theorem gives uniformity on compact c-sets; used to justify limits through composition and in Tauberian theorems` |
| 1692 | `f2b8ef1b` | `Rule` | `Asymptotic Expansion Operations` | `asymptotic series in a common scale can be added, multiplied, and (when the scale is closed) divided and composed; differentiation needs the extra hypothesis that f' has an expansion (counterexample f = e**(-x) sin(e**x)); integration term by term is always valid` |


#### P12.C03 Power-Series, Laurent, Puiseux Expansion Limits With Order Tracking  (leaves 1693..1709, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1693 | `75244cc8` | `Rule` | `Order-Doubling Contract for 0/0` | `to decide lim f/g at a with unknown vanishing orders, expand numerator and denominator to the same truncation order m (m = 2, 4, 8, ...); the first coefficients f_a, g_b with a, b <= m that are nonzero decide: a = b gives f_a/g_b, a > b gives 0, a < b gives signed infinity by the side; if no nonzero coefficient appears up to m double m (terminates for analytic functions not identically zero, total cost within a factor 2 of the optimal order)` |
| 1694 | `c36910e8` | `Rule` | `Truncation Error Bookkeeping` | `carry each series as polynomial plus an explicit O(z**m) tag; sum keeps min(m_f, m_g); product of series with leading orders a, b and tags m_f, m_g has tag min(a + m_g, b + m_f); quotient f/g with ord g = b has tag m_f - b (relative loss b); so a result at relative order r needs inputs to order r + (total cancelled order)` |
| 1695 | `44f96109` | `Rule` | `Cancellation Depth Rule` | `a difference f - g whose leading terms cancel to order c loses c orders of relative accuracy; to obtain the limit of (e**x - 1 - x)/x**2 expand e**x to order 3 (not 2); plain float evaluation at x = 1e-6 returns 0.4996 and at 1e-8 returns -0.61 (true 0.5)` |
| 1696 | `6b19dbb5` | `Rule` | `Composition Order Rule` | `for f(g(z)) with ord g = r >= 1 the inner series is needed to order m and the outer to ceil(m/r); if g(0) != 0 re-expand f about g(0) (a shift): this fixes the classical error of expanding at the wrong point` |
| 1697 | `0ea96f12` | `Rule` | `Series Reversion for Inverse Limits` | `the inverse w = f**(-1)(z) of f(w) = z + c_2 z**2 + ... is computed by Lagrange inversion [z**n] f**(-1) = (1/n)[w**(n-1)] (w/f(w))**n; gives limits of x_n defined implicitly; Lambert W: W(z) = sum_(n>=1) (-n)**(n-1) z**n/n!, radius 1/e` |
| 1698 | `4a93a7b2` | `Rule` | `Laurent Pole Order Rule` | `for f meromorphic at a with f = sum_(k>=-p) c_k (z - a)**k, lim (z - a)**p f(z) = c_(-p) and the limit of (z - a)**q f is 0 for q > p and infinite for q < p; p is found by order tracking as ord(denominator) - ord(numerator)` |
| 1699 | `21678b28` | `Rule` | `Puiseux Theorem` | `the roots y(x) of P(x, y) = 0 (P polynomial, a_n(x) not identically zero) near x = 0 are convergent Puiseux series sum_(k>=k0) c_k x**(k/N), N <= degree in y; so every algebraic function has a limit (finite or infinite) at every point and along every side` |
| 1700 | `de3e2c95` | `Rule` | `Newton Polygon Method` | `plot the points (i, ord_x a_i(x)) for P = sum a_i(x) y**i, take the lower convex hull; each edge of slope -m (m rational) carries as many roots y ~ c x**m as the edge length and the leading coefficients c are the nonzero roots of the edge's characteristic polynomial; recurse after substituting y = c x**m + y1; verified for y**3 + x y - x**2: edges (0,2)-(1,1) slope -1 (one root ~ x) and (1,1)-(3,0) slope -1/2 (two roots ~ x**(1/2)); roots at x = 1e-4 and 1e-8 have measured exponents 0.5, 0.5, 1.0` |
| 1701 | `fe23cbbe` | `Rule` | `Newton-Puiseux Termination` | `recursion on an edge stops when the characteristic polynomial has a simple root (Hensel lifting then gives all further terms by Newton iteration) or after the ramification index is determined; the cost for degree d and truncation N is polynomial in d and N (quasi-linear with fast Newton lifting)` |
| 1702 | `a7461667` | `Rule` | `Limit of Implicit Function at a Singular Point` | `y(x) defined by F(x, y) = 0 with F_y(x0, y0) = 0 has a Puiseux expansion by the Newton polygon of F at (x0, y0); the exponent of the first correction determines whether y is differentiable, a cusp or a branch point at x0` |
| 1703 | `8fe98431` | `Rule` | `Asymptotic Expansion at Infinity by Inversion: substitute x = 1/t and expand in t (Laurent/Puiseux); for radicals use sqrt(x**2 + a x + b) = x*sqrt(1 + a/x + b/x**2) and the binomial series so that cancellations (sqrt(x**2 + x) - x` | `1/2) become visible at order 1/x` |
| 1704 | `cb921056` | `Rule` | `Generalized Binomial Series Limit Rule` | `(1 + u)**alpha = sum C(alpha, k) u**k for abs(u) < 1; with u = a/x + O(x**-2) the limit of x**k((1 + a/x)**alpha - sum_(j<k) C(alpha, j)(a/x)**j) is C(alpha, k) a**k` |
| 1705 | `df75b172` | `Rule` | `Pade Approximant Limit at Infinity` | `for a [L/M] approximant p/q of f the value at x = infinity is p_L/q_M if L = M, 0 if L < M, infinity if L > M; so poles and the limit at infinity of a function known only through its Taylor coefficients at 0 are estimated from diagonal approximants` |
| 1706 | `b51794d6` | `Rule` | `Stieltjes Bracketing` | `if f(x) = integral dmu(t)/(1 + x t) with mu a positive measure on [0, inf), the [n-1/n] Pade approximants are increasing lower bounds and the [n/n] approximants decreasing upper bounds for f(x), x > 0 (Baker; ln(1 + x)/x at x = 1: [0/1] = 0.6667 <= ln 2 = 0.6931 <= [1/1] = 0.7), which gives a rigorous two-sided estimate of limits such as f at infinity or sums of Stieltjes series` |
| 1707 | `20b0edbd` | `Rule` | `Pade Error Law for Branch Points` | `for f with a single branch cut the diagonal Pade error decays geometrically in n at the rate set by the conformal radius of the cut-plane; ln(1 + x) at x = 1 has error ratios 0.0304, 0.0299, 0.0298, 0.0297 between successive diagonals n = 2..6 against (3 - 2 sqrt 2)**2 = 0.0294 (checked in exact rational arithmetic)` |
| 1708 | `b14ec62f` | `Rule` | `Pade Solution by Hankel System` | `coefficients q_1..q_M of the denominator solve the Hankel system sum_(j=1..M) c_(L+i-j) q_j = -c_(L+i), i = 1..M; ill-conditioned for large M so use Levinson/continued-fraction (qd) or SVD-based robust Pade; Froissart doublets (pole-zero pairs at noise level) signal that the degree exceeds the data accuracy` |
| 1709 | `a952876c` | `Rule` | `Pade-Type and Multipoint Approximants` | `when the singularity locations are known prescribe the denominator (Pade-type) or interpolate at several points (Thiele continued fractions, AAA algorithm: barycentric rational approximation on a point set with greedily chosen support points, typically near machine precision for functions analytic except for algebraic singularities)` |


#### P12.C04 Extrapolation and Convergence Acceleration of Sequences (Linear Error Models)  (leaves 1710..1749, 40 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1710 | `8059d3b5` | `Rule` | `Generalised Richardson (Neville in h**p_j)` | `if A(h) = A + c_1 h**p_1 + c_2 h**p_2 + ... with known exponents p_1 < p_2 < ... and h_i = h_0 q**(-i), the tableau T(i, 0) = A(h_i), T(i, k) = (r_k T(i+1, k-1) - T(i, k-1))/(r_k - 1) with r_k = q**(p_k) removes h**p_1..h**p_k; error of T(0, k) is O(h_0**p_(k+1))` |
| 1711 | `2616d96e` | `Rule` | `Richardson Verified Runs` | `(1 + 1/n)**n with n = 8, 16, ..., 512 and exponents 1..6: errors 1.5e-1, 8.2e-3, 2.4e-4, 3.5e-6, 2.7e-8, 1.0e-10, 2.0e-13 along the diagonal; sum_(k<=n) k**(-3/2) with n = 4..128 and the exponent list 1/2, 3/2, 5/2, 7/2, 9/2 (the 7/2 term is absent, which is harmless): error 8.8e-10 against raw 1.8e-1, while the wrong integer list 1..5 stalls at 8.1e-2` |
| 1712 | `ccbb2509` | `Rule` | `Exponent List Determination` | `take p_j from the structure of the problem (Euler-Maclaurin gives even powers h**2j for smooth periodic or interior errors; an endpoint singularity x**a g(x) adds h**(a + 1 + j), j = 0, 1, ..., with coefficients zeta(-a - j) g**(j)(0)/j! (Navot); a partial sum of k**(-s) has remainder exponents 1 - s, -s, -s - 1, -s - 3, ... by Euler-Maclaurin), else estimate p_1 by log2 of ratios of differences and peel off the leading term to get p_2` |
| 1713 | `eaa8db23` | `Rule` | `Richardson Stability` | `the data amplification is the sum of absolute Neville weights; for q = 2 and exponents 1, 2, ..., k it is 5.000, 7.286, 8.002, 8.192 for k = 2, 4, 6, 8 (bounded, tends to about 8.2) and for Romberg exponents 2, 4, ..., 2k it is 1.889, 1.964, 1.969, 1.969 (essentially 2), so roundoff is not amplified for geometric steps with q >= 2; q close to 1 destroys this (amplification grows with k)` |
| 1714 | `49dc7b1f` | `Rule` | `Richardson Step-Ratio Choice` | `q = 2 minimises evaluations per level; q = 1 + small makes the weights oscillate and amplify noise; Bulirsch sequence h = h0/2, h0/3, h0/4, h0/6, h0/8, ... is chosen when each evaluation is expensive and the exponent list is polynomial in h**2` |
| 1715 | `1a2ad562` | `Rule` | `Romberg With Singular Exponents` | `trapezoid for integral(0..1) sqrt(x) dx has errors c h**(3/2) + d h**2 + ...; plain Romberg (exponents 2, 4, 6, 8, 10) reaches only 3.8e-4 after 6 levels (trapezoid 1.1e-3), the list from the Navot expansion 1.5, 2, 4, 6, 8 (the singular endpoint x = 0 gives 1.5, the smooth endpoint x = 1 gives the even powers) reaches 1.1e-11 (list 1.5, 2, 3, 4, 5: 5.0e-10); for e**x on [0,1] Romberg gives 8.2e-19 with the even list (trapezoid 1.4e-4)` |
| 1716 | `12c84df4` | `Rule` | `Rational Extrapolation (Bulirsch-Stoer)` | `when A(h) has a pole or singularity near h = 0 on the real axis, replace polynomial in h**2 by Thiele rational interpolation in h**2 and evaluate at 0; effective for modified-midpoint/Gragg extrapolation of ODE flows and for functions with nearby complex poles` |
| 1717 | `bc138e63` | `Rule` | `Gragg-Bulirsch-Stoer Error Structure` | `the modified-midpoint rule with a final smoothing step has an error expansion in even powers h**2, h**4, ..., which is the reason extrapolation in h**2 yields order 2k after k stages in extrapolation integrators` |
| 1718 | `3edf6f8d` | `Rule` | `Aitken Delta-Squared: t_n = s_n - (s_(n+1) - s_n)**2/(s_(n+2) - 2 s_(n+1) + s_n); exact for s_n = S + a q**n (q != 1); for linear convergence with ratio q the error ratio (t_n - S)/(s_n - S)` | `0; limit-preserving and cost 3 terms per output` |
| 1719 | `e0e9c78e` | `Rule` | `Aitken on Algebraic Convergence: for s_n - S = c n**(-p) one has (t_n - S)/(s_n - S)` | `1/(p + 1), so each Aitken sweep gains only the constant factor 1/(p + 1): partial sums of 1/k**2 (p = 1) give error ratios 0.513 per sweep (0.0247 raw, 0.0127 once, 0.0065 twice after 40 terms)` |
| 1720 | `8d52eff4` | `Rule` | `Aitken on Alternating Series` | `Leibniz series 4*sum (-1)**k/(2k+1) with 14 terms: raw error 7.1e-2, one Aitken sweep 1.1e-4 (iterating the Shanks transformation three times on A_0..A_6 already gives six digits, Bender-Orszag/Van Dyke)` |
| 1721 | `8f1974d0` | `Rule` | `Aitken Failure on Several Modes` | `s_n = 1 + 0.9**n cos(n) + 0.5*(-0.5)**n is not one geometric mode; after 60 terms raw error 1.5e-3 and Aitken error 2.3e-2 (worse; maximum over the last 20 outputs 1.6e-1); the denominator Delta**2 s_n passes near zero, producing spurious amplification; use epsilon of higher order or Levin` |
| 1722 | `742e608d` | `Rule` | `Aitken Guarded Form` | `compute t_n = s_(n+2) - (Delta s_(n+1))**2/Delta**2 s_n and reject outputs where abs(Delta**2 s_n) < tol*abs(Delta s_n) (use the last accepted value); avoids division by zero when the sequence is already converged` |
| 1723 | `f17f2602` | `Rule` | `Wynn Epsilon Algorithm` | `eps_(-1)^(n) = 0, eps_0^(n) = s_n, eps_(k+1)^(n) = eps_(k-1)^(n+1) + 1/(eps_k^(n+1) - eps_k^(n)); even columns eps_(2k)^(n) are the Shanks transforms e_k(s_n) = H_(k+1)(s_n)/H_k(Delta**2 s_n) (Hankel determinants), exact for s_n = S + sum_(j=1..k) a_j q_j**n with distinct q_j != 1` |
| 1724 | `49742902` | `Rule` | `Wynn Epsilon Verified Run` | `Leibniz series 14 terms: even columns 2, 4, 6, 8 give errors 1.1e-4, 9.8e-7, 2.7e-8, 1.9e-9 (raw 7.1e-2); for a power series partial sums eps_(2k)^(n) equals the Pade approximant [n + k/k] (DLMF 3.9.11), so it also evaluates analytic continuations` |
| 1725 | `bd1fd9bb` | `Rule` | `Epsilon Algorithm on Logarithmic Convergence` | `no real gain; on partial sums of 1/k**2 with 60 terms raw error 1.65e-2, columns 2, 4, 8, 12 give 8.4e-3, 5.7e-3, 3.5e-3, 2.6e-3 (the exact-model assumption of geometric modes is violated); use the rho algorithm or Levin u instead` |
| 1726 | `f6bebc03` | `Rule` | `Epsilon Algorithm Numerical Stability` | `the recursion divides by differences that shrink as the column index grows, so roundoff is amplified column by column; apply Wynn's singular rule when two neighbouring entries coincide, use two to four times the working precision of the data, and use the qd algorithm when only Pade approximants of a series are wanted` |
| 1727 | `8e2622b5` | `Rule` | `Wynn Rho Algorithm` | `rho_(-1)^(n) = 0, rho_0^(n) = s_n, rho_(k+1)^(n) = rho_(k-1)^(n+1) + (x_(n+k+1) - x_n)/(rho_k^(n+1) - rho_k^(n)) with x_n = n (or n + beta); Thiele reciprocal-difference rational extrapolation; exact in column 2 for s_n = S + a/(n + b) (checked), designed for logarithmic convergence` |
| 1728 | `25f24b69` | `Rule` | `Rho Verified Run` | `partial sums of 1/k**2 using only 20 terms: even columns 2, 4, 6, 8 give errors 1.1e-5, 1.0e-8, 2.5e-11, 1.4e-13 (raw error at 20 terms 4.9e-2); with x_n = n + beta the optimal beta can be tuned on the estimated singular exponent` |
| 1729 | `b17d7da6` | `Rule` | `Levin Transformation` | `L(k, n) = sum_(j=0..k) (-1)**j C(k, j) (beta + n + j)**(k-1)/(beta + n + k)**(k-1) * s_(n+j)/omega_(n+j) divided by the same sum with 1/omega_(n+j); exact for s_n = S + omega_n sum_(j<k) c_j (beta + n)**(-j); beta = 1 is the standard choice` |
| 1730 | `7e13d591` | `Rule` | `Levin Remainder Estimates` | `t uses omega_n = a_n (alternating), u uses omega_n = (beta + n) a_n (logarithmic and mixed), v uses omega_n = a_n a_(n+1)/(a_n - a_(n+1)) (hybrid), Weniger's t-tilde variant uses omega_n = a_(n+1); the choice encodes the leading behaviour of the remainder s_n - S ~ omega_n` |
| 1731 | `b17c3c09` | `Rule` | `Levin Verified Runs` | `40 partial sums of 1/k**2: u with k = 2, 4, 6, 8, 10 gives errors 2.0e-2, 3.1e-5, 1.1e-6, 2.6e-8, 3.0e-10; v gives 9.0e-4 .. 3.4e-10; t fails (1.5e-2 at k = 10); Leibniz series: t with k = 2, 4, 8, 12 gives 3.2e-4, 2.7e-6, 9.5e-13, 2.2e-16 and u gives 7.6e-3, 8.9e-6, 9.0e-11, 1.7e-16` |
| 1732 | `742e81d1` | `Rule` | `Levin on Divergent Series` | `the Euler series sum (-1)**k k! (value 0.59634736232319407 = Borel sum) with 17 terms: u with k = 4, 8, 12, 16 gives errors 9.8e-4, 1.3e-6, 1.8e-8, 2.5e-10 (t: 2.1e-4, 2.0e-6, 1.1e-8); Levin sums factorially divergent alternating series without knowing the Borel transform` |
| 1733 | `c4fb3eab` | `Rule` | `Weniger Transformation` | `replaces the powers in the Levin coefficients by Pochhammer symbols c_(j,k,n) = (beta + n + j)_(k-1)/(beta + n + k)_(k-1) (DLMF 3.9.16); exact for inverse factorial series remainders and highly effective for series that are Stieltjes or factorially divergent` |
| 1734 | `9d2d92af` | `Rule` | `Brezinski Theta Algorithm` | `theta_(-1)^(n) = 0, theta_0^(n) = s_n, theta_(2k+1)^(n) = theta_(2k-1)^(n+1) + 1/Delta theta_(2k)^(n), theta_(2k+2)^(n) = theta_(2k)^(n+1) + Delta theta_(2k)^(n+1) * Delta theta_(2k+1)^(n+1)/Delta**2 theta_(2k+1)^(n); verified on partial sums of 1/k**2 (30 terms): even levels 2, 4, 6, 10 give errors 1.2e-3, 6.7e-5, 7.7e-6, 3.7e-7 (raw 3.3e-2) but no gain on the alternating Leibniz series` |
| 1735 | `ba0c8408` | `Rule` | `E-Algorithm (Havie-Brezinski)` | `for the model s_n = T + sum_(i=1..k) c_i g_i(n) the value T = E_k^(n) is the first component of the (k + 1)x(k + 1) linear system for j = 0..k; recursion E_k^(n) = E_(k-1)^(n) - Delta E_(k-1)^(n) g_(k,k-1)^(n)/Delta g_(k,k-1)^(n), g_(k,i)^(n) = g_(k-1,i)^(n) - Delta g_(k-1,i)^(n) g_(k,k-1)^(n)/Delta g_(k,k-1)^(n); contains Richardson (g_i = h_n**p_i), Levin, epsilon (g_i = Delta s_(n+i-1)) as special cases` |
| 1736 | `4a752285` | `Rule` | `E-Algorithm Verified Run` | `partial sums of 1/k**2 with g_i(n) = (n + 1)**(-i): k = 2, 4, 6, 8 give errors 4.8e-4, 9.2e-7, 3.4e-9, 9.0e-12 (direct linear-system solution of the same model)` |
| 1737 | `1126579a` | `Rule` | `Euler Transformation of Alternating Series` | `sum (-1)**k a_k = sum (-1)**k Delta**k a_0/2**(k+1) (DLMF 3.9.2) with Delta**k a_0 = sum_m (-1)**m C(k, m) a_(k-m); effective when a_k is a smooth positive decreasing sequence (differences shrink rapidly), e.g. ln 2 = sum 1/(j 2**j) and pi/4 = (1/2) sum j!/(3*5*...*(2j+1)) (DLMF 3.9.5-3.9.6)` |
| 1738 | `ee3eddca` | `Rule` | `van Wijngaarden Implementation` | `apply repeated averaging of the partial-sum table instead of forming differences; stable (all weights positive) and the form used in Numerical Recipes for alternating series; do not use it when the terms a_k oscillate in size` |
| 1739 | `18451405` | `Rule` | `Cohen-Villegas-Zagier Acceleration` | `for sum (-1)**k a_k with a_k = integral(0..1) x**k dmu(x) (moment sequence): d = ((3 + sqrt 8)**n + (3 + sqrt 8)**(-n))/2, b = -1, c = -d, s = 0; for k = 0..n-1: c = b - c, s += c a_k, b = (k + n)(k - n) b/((k + 1/2)(k + 1)); result s/d with error at most about (3 + sqrt 8)**(-n) = 5.828**(-n) times the series' first-term scale; n terms give about 0.77 n decimal digits` |
| 1740 | `ae383a08` | `Rule` | `CVZ Verified Runs` | `pi = 4 sum (-1)**k/(2k+1): n = 5, 10, 20 give errors 6.1e-6, 2.2e-10, 1.2e-18 (ratio per added term consistent with 5.828); ln 2 with n = 10, 20: 3.4e-10, 1.8e-18; faster variants of Cohen et al. reach 17.93**(-n) for more setup` |
| 1741 | `74623110` | `Rule` | `Euler-Maclaurin Tail for Slowly Convergent Series` | `sum_(k>=N) f(k) = integral(N..inf) f + f(N)/2 - sum_(j=1..J) B_(2j) f**(2j-1)(N)/(2j)! + R_J; the sum of the first N - 1 terms plus this tail gives zeta(2) with N = 10 and J = 5 to 2.4e-14 (exact rational arithmetic); the remainder is bounded by the first omitted term when f**(2j) has constant sign` |
| 1742 | `e7e41b83` | `Rule` | `Euler-Maclaurin Optimal N` | `the terms B_(2j)/(2j)! f**(2j-1)(N) decrease for 2j < 2 pi N and then grow factorially; choose N so that the smallest term, of size about exp(-2 pi N), is below tolerance (N >= 0.37 * digits), then increase J until the term stops decreasing` |
| 1743 | `7a55d8a5` | `Rule` | `Kummer Transformation` | `sum a_k = sum c_k + sum (a_k - c_k) with c_k ~ a_k known in closed form (c_k = 1/(k(k + 1)) telescopes); the second series converges faster by one power of k per subtraction; a pre-processing step that makes Richardson/Levin exponents integral` |
| 1744 | `44a23982` | `Rule` | `Drummond Transformation` | `D = Delta**k (s_n/omega_n)/Delta**k (1/omega_n) with omega_n = a_(n+1); degenerate when 1/omega_n is a polynomial of degree below k (for partial sums of 1/k**2 the denominator vanishes at k = 3, division by zero observed), and for k = 2 the error on 1/k**2 is only 6.0e-3; the Levin coefficients (beta + n + j)**(k-1) remove this degeneracy` |
| 1745 | `31bae23f` | `Rule` | `Shanks-Pade Link for Power Series` | `the partial sums s_n of f(z) = sum a_j z**j give eps_(2k)^(n)(z) = [n + k/k]_f(z); use z beyond the radius of convergence to continue analytically and to estimate the limit f(z) at points where the series diverges` |
| 1746 | `cbb29327` | `Rule` | `Vector Epsilon and Polynomial Extrapolation` | `for vector sequences x_(n+1) = G x_n + b, MPE (minimal polynomial) and RRE (reduced rank) take x* ~ sum gamma_i x_i with sum gamma_i = 1 and gamma chosen to minimise or null the combination of u_i = x_(i+1) - x_i; with k equal to the degree of the minimal polynomial of G on the residual they are exact (checked: 3 x 3 rational system, MPE k = 3 returns the exact fixed point while the plain iterate 5 has error 0.80); equivalent to Arnoldi/GMRES on the linear map` |
| 1747 | `c77b62f3` | `Rule` | `Anderson Acceleration of Fixed-Point Limits` | `x_(n+1) = sum_(i=0..m) alpha_i g(x_(n-m+i)) with sum alpha_i = 1 chosen to minimise the norm of sum alpha_i (g(x_i) - x_i) over the last m + 1 iterates; for linear g it is equivalent to GMRES, for nonlinear g it is a quasi-Newton secant method; typical depth m = 5 to 10, regularise the small least-squares problem, safeguard with a residual-decrease test` |
| 1748 | `27282e8a` | `Rule` | `Delahaye-Germain-Bonne Impossibility` | `no universal limit-preserving transformation accelerates every logarithmically convergent sequence (the class of monotone logarithmic sequences is not accelerable), so choose a method adapted to the assumed remainder structure and verify by comparing two transformations` |
| 1749 | `e9ea1ae0` | `Rule` | `Acceleration Verification Rule` | `accept an extrapolated limit only if two methods of different type (Richardson with measured exponent and Levin u, or epsilon and Levin t) agree to the stated digits and the estimated error between consecutive columns decreases; a single method's agreement with itself is not evidence` |


#### P12.C05 Summation of Divergent Series, Resummation, and Tauberian Conditions  (leaves 1750..1787, 38 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1750 | `c996a380` | `Rule` | `Regular Summation Method (Silverman-Toeplitz): a matrix method s_n` | `sigma_n = sum_k a_(nk) s_k preserves every convergent limit iff sum_k a_(nk) -> 1, a_(nk) -> 0 for each k, and sum_k abs(a_(nk)) <= C; a regular method gives a value only a Tauberian condition can upgrade to ordinary convergence` |
| 1751 | `bbf9e793` | `Rule` | `Cesaro Means (C,k)` | `sigma_n^(k) = sum_(j<=n) C(n - j + k - 1, k - 1) s_j/C(n + k, k); (C,k) implies (C,k+1) with the same value; Grandi's series 1 - 1 + 1 - ... has (C,1) value 1/2 (checked: 0.5 at 2000 terms); 1 - 2 + 3 - 4 + ... is not (C,1) summable (means oscillate between 0 and 1/2) but is (C,2) summable to 1/4 (0.2506 at 4000 terms)` |
| 1752 | `fceca3e3` | `Rule` | `Holder Means Equivalence (Knopp-Schnee)` | `the Holder means (H,k) and Cesaro means (C,k) are equivalent for every integer k, so the iterated arithmetic mean (H,k) may replace the closed-weight form` |
| 1753 | `7a78186a` | `Rule` | `Abel Summation` | `sum a_n = lim_(r->1-) sum a_n r**n when the limit exists; regular (Abel theorem); strictly stronger than every (C,k) (Frobenius: (C,k)-summable implies Abel-summable with the same value); 1 - 2 + 3 - ... gives 1/4 (0.24931, 0.249994, 0.2499999 at r = 0.9, 0.99, 0.999)` |
| 1754 | `202d1ccb` | `Rule` | `Frobenius Chain` | `convergent subset (C,1) subset (C,2) subset ... subset Abel with the same values wherever defined; every inclusion is strict` |
| 1755 | `12a932cc` | `Rule` | `Euler Summation (E,y)` | `sum a_j = sum_i (1 + y)**(-i-1) sum_(j<=i) C(i, j) y**(j+1) a_j; reduces to the original series when it converges; composition law (E,y1)(E,y2) = (E,y1 y2/(1 + y1 + y2)); for geometric z**j with z = -2 and y = 1/2 the transformed series has ratio (1 + y z)/(1 + y) = 0 and returns 1/3 exactly (checked); strictly weaker than Borel summation` |
| 1756 | `f7812d6e` | `Rule` | `Euler Series Summation Region` | `(E,y) sums the geometric series 1/(1 - z) in the disc where (1 + y z)/(1 + y) has modulus < 1, i.e. in the disc of centre -1/y through z = 1 (radius 1 + 1/y), which for y > 0 reaches z = -1 - 2/y on the negative axis; larger y reaches further left` |
| 1757 | `24bb0097` | `Rule` | `Nörlund Means (N, p_n): sigma_n = (1/P_n) sum_(k=0..n) p_(n-k) s_k with P_n = p_0 + ... + p_n; regular iff p_n/P_n` | `0 (and P_n -> infinity); includes Cesaro (p_n = C(n + k - 1, k - 1)) and Euler-type means` |
| 1758 | `d43630ac` | `Rule` | `Riesz Means (R, lambda_n, k): sum_(lambda_n < x) (1 - lambda_n/x)**k a_n as x` | `inf; with lambda_n = ln n it sums Dirichlet series beyond the abscissa and is the natural method for the partial-sum asymptotics of arithmetic functions` |
| 1759 | `a87e8213` | `Rule` | `Smoothed Sum Constant Term` | `for a cutoff function eta with eta(0) = 1 smooth rapidly decaying, sum n eta(n/N) = C_eta N**2 - 1/12 + O(N**(-A)); the constant -1/12 is independent of eta and equals zeta(-1); the Abel-regularised version sum n e**(-eps n) = e**eps/(e**eps - 1)**2 = 1/eps**2 - 1/12 + eps**2/240 + ... (checked at eps = 0.2, 0.1, 0.05: constant -0.08317, -0.08329, -0.08332)` |
| 1760 | `d7d9d017` | `Rule` | `Zeta Regularisation of Limits` | `for a divergent sum sum n**(-s) with s outside the convergence half plane the value is the analytic continuation zeta(s); it agrees with the smoothed-sum constant term when no pole intervenes; it is a regularisation value and not a limit of partial sums` |
| 1761 | `9fdc2eb2` | `Rule` | `Borel Exponential (Weak) Summation` | `sum a_k z**k is weakly Borel summable to a(z) if lim_(t->inf) e**(-t) sum_(n>=0) (t**n/n!) A_n(z) = a(z) with A_n the partial sums; regular; sums geometric series for Re z < 1` |
| 1762 | `81af8084` | `Rule` | `Borel Integral Summation` | `with the Borel transform B(t) = sum a_k t**k/k! the Borel sum is integral(0..inf) e**(-t) B(t z) dt when B extends analytically along the ray and grows at most exponentially; the weak and integral methods agree where both apply; a_k = (-1)**k k! gives the Euler integral integral(0..inf) e**(-t)/(1 + z t) dt` |
| 1763 | `0c6b0bcc` | `Rule` | `Borel Sum of the Euler Series` | `sum (-1)**k k! x**k has Borel sum integral(0..inf) e**(-t)/(1 + x t) dt = 0.9156333406 at x = 0.1 (Simpson, 4000 panels) and 0.59634736232319407 at x = 1 (Gompertz constant e*E1(1)); the series has zero radius of convergence` |
| 1764 | `fff1163a` | `Rule` | `Optimal Truncation` | `for a Gevrey-1 asymptotic series with terms a_k x**k = k! x**k the smallest term occurs at k about 1/x and has size about sqrt(2 pi/x) e**(-1/x); truncating there gives an error of order that size (measured at x = 0.1: best k = 9, error 1.77e-4, smallest term 3.63e-4); the error floor is exponentially small but not zero` |
| 1765 | `6d1ff2a9` | `Rule` | `Watson Lemma Check` | `integral(0..inf) e**(-x t)/(1 + t) dt ~ sum (-1)**k k!/x**(k+1); at x = 10 the truncation errors for n = 0, 2, 4, 6, 8, 10, 12, 14 terms are 8.4e-3, 4.4e-4, 7.7e-5, 2.9e-5, 1.9e-5, 1.9e-5, 2.7e-5, 5.1e-5; minimum near n = 9, equal to about half the smallest term sqrt(2 pi/x) e**(-x) = 3.6e-5` |
| 1766 | `76453124` | `Rule` | `Watson Theorem for Borel Summability` | `if f is analytic in the sector abs(arg z) < pi/2 + eps, abs(z) < R and f - sum_(k<n) a_k z**k = O(sigma**n n! abs(z)**n) uniformly in the sector, then f is the Borel sum of its series; the Nevanlinna-Sokal strengthening needs only analyticity in the disc Re(1/z) > 1/R with the same remainder bound` |
| 1767 | `c0b50cfb` | `Rule` | `Gevrey Classification` | `a formal series sum a_k z**k is Gevrey of order s if abs(a_k) <= C sigma**k (k!)**s; order s goes with k-summability, k = 1/s (s = 1 is Borel summability, 1-summable); several levels give multisummability; solutions of ODE at an irregular singularity are Gevrey and multisummable (Ramis-Sibuya, Braaksma, Balser)` |
| 1768 | `574ff9b6` | `Rule` | `Stokes Ray and Lateral Borel Sums` | `if the Borel transform has a singularity on the positive axis at t = A then along the direction arg z = 0 the Laplace integral is ambiguous and the two lateral Borel sums differ by an exponentially small term of size e**(-A/z) times the singularity's strength (Stokes phenomenon); the median sum averages the two when the problem is real` |
| 1769 | `8ec24793` | `Rule` | `Mittag-Leffler Summation` | `replace k! by Gamma(1 + alpha k): B_alpha y(t) = sum y_k t**k/Gamma(1 + alpha k) and the sum is lim_(alpha->0) B_alpha y(z) when it exists, or the integral integral(0..inf) e**(-t) B_alpha y(t**alpha z) dt; alpha = 1 is Borel summation; sums series that are Gevrey of order 1/alpha in sectors` |
| 1770 | `3313486d` | `Rule` | `Pade-Borel Summation` | `approximate the Borel transform B(t) = sum a_k t**k/k! by a [L/M] Pade approximant and apply the Laplace integral to it; extends the Borel sum to the whole positive axis when B has poles only off the axis; a_k = (-1)**k k! returns the exact Euler function because B(t) = 1/(1 + t) is its own approximant` |
| 1771 | `d867a532` | `Rule` | `Direct Pade Summation of Stieltjes Series` | `when the series is a Stieltjes series (moments mu_k = integral t**k dmu, Carleman condition sum mu_k**(-1/(2k)) = inf holds for mu_k = k!) the diagonal Pade approximants converge for all x > 0 to the Stieltjes function; measured for x = 0.1: errors 2.9e-5, 8.3e-8 for [2/2], [4/4]; for x = 1: errors 6.4e-3, 4.7e-4, 5.9e-5, 9.9e-6 for [3/3], [6/6], [9/9], [12/12] (slow compared with Levin u: 2.5e-10 with 17 terms)` |
| 1772 | `5daaade6` | `Rule` | `Conformal Mapping Resummation` | `if f(z) = sum a_n z**n has its singularities on a cut C, map z = Phi(w) with Phi(0) = 0 conformal from the unit disc onto the plane minus C, re-expand g(w) = f(Phi(w)) in w and evaluate at w = Phi**(-1)(z); the series in w converges inside the disc, i.e. at every point of the cut plane; Phi(w) = 4 w/(1 - w)**2 maps the disc onto the plane minus (-inf, -1]` |
| 1773 | `a8056232` | `Rule` | `Conformal Mapping Verified` | `ln(1 + z) at z = 3 (outside the disc of convergence 1): with z = 4w/(1 - w)**2 one has ln(1 + z) = 2 ln((1 + w)/(1 - w)) and w = 1/3; the first terms give errors 2.9e-4, 2.1e-7, 2.1e-12, 3.0e-21 for k = 2, 5, 10, 19 (rate 9**(-k)), where the original series diverges` |
| 1774 | `b3dc70d5` | `Rule` | `Borel-Plane Conformal Mapping` | `for a series whose Borel transform has a cut along (-inf, -a] and (a, inf) (renormalon-type), map the Borel plane onto a disc, re-expand in the new variable and Laplace-transform numerically; improved maps (Jentschura-Soff 2000; Caprini-Fischer for QCD series) use the known positions of the first singularities and gain several orders in practice; the Laplace integral must be done along the positive axis where the series in w converges` |
| 1775 | `b7712400` | `Rule` | `Borel-Leroy and Order-Dependent Mapping` | `Borel transform with k! replaced by Gamma(k + b + 1) shifts the behaviour of the leading Borel singularity and improves Pade-Borel convergence when a_k ~ Gamma(k + b + 1) A**(-k); b is estimated from the ratio a_(k+1)/(k a_k) tending to 1/A and the correction term (b + 1)/k` |
| 1776 | `56af1162` | `Rule` | `Resurgence and Alien Derivatives` | `Ecalle's theory attaches to a Gevrey series a family of lateral sums related by Stokes automorphisms generated by alien derivatives; the large-order behaviour of the coefficients is controlled by the Borel singularities; used to predict exponentially small corrections and to define unique real sums by median summation` |
| 1777 | `bca40599` | `Rule` | `Hyperasymptotic Re-expansion` | `after optimal truncation the remainder is itself a Borel/Laplace integral that can be expanded in terms of the next singularity (Berry-Howls, Dingle terminant), reducing the error from e**(-A/x) to e**(-2A/x) and so on; requires the Borel singularity data` |
| 1778 | `53dee585` | `Rule` | `Tauber Theorem Family (Abel to convergence)` | `sum a_n is Abel summable to S and a_n = o(1/n) (Tauber), or O(1/n) (Littlewood), or one-sidedly a_n >= -C/n (Hardy-Littlewood) implies sum a_n = S; examples where the condition fails: a_n = (-1)**n gives the Abel sum 1/2 without convergence` |
| 1779 | `9aad6e17` | `Rule` | `Tauber Condition for Cesaro: (C,1) summable to S and n a_n` | `0 or n a_n bounded implies convergence to S (Hardy); (C,k) summability plus n a_n = O(1) implies convergence; slow oscillation of s_n (s_m - s_n -> 0 uniformly for m/n -> 1) is the sharp condition for Abel or Cesaro summability to imply convergence (Schmidt)` |
| 1780 | `d84cd9ea` | `Rule` | `Wiener-Ikehara Tauberian Theorem` | `a_n >= 0, the Dirichlet series sum a_n n**(-s) converges for Re s > 1 and extends continuously to Re s >= 1 except for a simple pole at s = 1 with residue c, then sum_(n<=x) a_n ~ c x; gives the prime number theorem from zeta(s) having no zeros on Re s = 1` |
| 1781 | `d86e8d3b` | `Rule` | `Wiener Tauberian Theorem: if f is bounded on R and for one kernel K in L**1 with nowhere vanishing Fourier transform K_hat the convolution (K * f)(x)` | `a integral(K) as x -> inf then (K' * f)(x) -> a integral(K') for every K' in L**1; the same statement holds for sequences and yields the Tauberian theorems of Tauber, Hardy and Littlewood as special cases` |
| 1782 | `8a9d79ce` | `Rule` | `Karamata Slow-Variation Reduction: a measurable function L is slowly varying iff L(x) = c(x) exp(integral(1..x) eps(t)/t dt) with c(x)` | `c > 0 and eps(t) -> 0 (representation theorem); regular variation of index rho and the uniform convergence theorem convert Tauberian problems to elementary Mellin-type limits` |
| 1783 | `0510033f` | `Rule` | `Quantitative Tauberian Remainders` | `rates (Ingham, Korevaar) need extra analytic hypotheses such as continuation across the line Re s = 1 with growth bounds; without them convergence can be arbitrarily slow, so every numerical Tauberian extrapolation needs an independent error estimate` |
| 1784 | `8648476c` | `Rule` | `Gibbs-Fejer Limit` | `the Fourier partial sums of a unit square wave overshoot the jump by the factor (2/pi) Si(pi) = 1.178980 (checked: 1.17981, 1.178988, 1.178980 for N = 10, 100, 1000 terms) and do not converge uniformly; Fejer's (C,1) means converge uniformly to a continuous function and never overshoot` |
| 1785 | `802138b6` | `Rule` | `Fourier Series Pointwise Limit Rules` | `the partial sums converge to (f(x+) + f(x-))/2 for f of bounded variation (Dirichlet-Jordan), to f(x) where f is Dini-continuous, and (C,1) means converge to the symmetric limit at every point of existence (Fejer-Lebesgue); the sum may diverge for continuous f at a point (Du Bois-Reymond) and converge a.e. for f in L**2 (Carleson) while some f in L**1 has partial sums diverging everywhere (Kolmogorov)` |
| 1786 | `a1fa59f3` | `Rule` | `Abel-Poisson Summation: sum_n c_n r**abs(n) e**(i n x) = P_r * f(x) converges to f(x) at every Lebesgue point and uniformly for continuous f as r` | `1-; the Poisson kernel is a positive approximate identity, hence no overshoot` |
| 1787 | `667b3f8f` | `Rule` | `Lacunary Tauber Theorem` | `for sum a_k x**(n_k) with n_(k+1)/n_k >= q > 1, existence of lim_(x->1-) sum a_k x**(n_k) implies that sum a_k converges (Hardy-Littlewood gap theorem), so Abel summability and convergence coincide for lacunary series` |


#### P12.C06 High-Precision Numerical Limits and Approach-Type Detection  (leaves 1788..1810, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1788 | `6ccaca9f` | `Rule` | `Digit-Loss Budget` | `sampling f at distance h from a point where numerator and denominator cancel to order c loses about c*log10(1/h) digits; precision p = target digits + guard (10) + c*log10(1/h_max); measured for (e**x - 1 - x)/x**2 in float64: 0.500017 (x = 1e-4, loses 8 of 16 digits), 0.499962 (1e-6), -0.607747 (1e-8, all digits lost)` |
| 1789 | `0885ba48` | `Rule` | `Stable Reformulations Before Sampling` | `(1 - cos x)/x**2 as 2 sin**2(x/2)/x**2 (naive at x = 1e-4, 1e-6, 1e-8: 0.49999999696, 0.50004445, 0.0; stable: 0.4999999995833, 0.49999999999996, 0.5), (e**x - 1 - x)/x**2 as (expm1(x) - x)/x**2 (0.500017, 0.500000, 0.500000 at the same x), ln(1 + x) by log1p, sqrt(x**2 + y**2) by hypot, differences of close squares by (a - b)(a + b)` |
| 1790 | `1588b71f` | `Rule` | `Geometric Sampling Ladder` | `sample at h_k = h_0 q**(-k) with q = 2 (or 4 for fast decay); the sequence A(h_k) is then a linear-error sequence in q**(-p k) so Aitken, Richardson (exponent p = estimated) and Levin apply directly; arithmetic ladders h_k = h_0/k give algebraic error only and need Richardson in h with nodes 1/k` |
| 1791 | `30771f10` | `Rule` | `Three-Point Exponent-and-Limit Fit` | `from s_k = A(h_0/2**k), k = 0, 1, 2 with model L + c h**p: p = log2((s_0 - s_1)/(s_1 - s_2)) and L = s_2 - (s_1 - s_2)/(2**p - 1); exact for a single power term (checked algebraically), the cost is 3 samples and the result is a fit, not a proof` |
| 1792 | `8138890e` | `Rule` | `Estimating p From Noisy Data` | `use the local slope p_k = log(d_k/d_(k+1))/ln q with d_k = s_k - s_(k+1) and require p_k to settle (variation below 5 percent over three levels); a drifting p_k means mixed terms or logarithmic factors, a decaying p_k means sub-algebraic (logarithmic) convergence` |
| 1793 | `72b3681d` | `Rule` | `Detecting Logarithmic Approach` | `if the doubling estimate p_k tends to 0 like 2/ln n the sequence behaves like 1/ln n (a pure power law keeps p_k constant); Richardson with h = 1/n at n = 16..2048 and exponents 1..7 reaches 0.112 for s_n = 1/ln n (raw 0.131, true limit 0) and Aitken on n = 2..59 only moves 0.245 to 0.206: no extrapolator of this family succeeds, so change variable (u = ln n) before extrapolating` |
| 1794 | `f2a957ea` | `Rule` | `Detecting Exponential Versus Algebraic: compare the second differences of ln d_k against k and against ln k; exponential decay gives constant ln(d_(k+1)/d_k) = ln r, algebraic gives ln(d_(k+1)/d_k)` | `0 like -(p + 1)/k; the geometric-ratio estimator returned 0.700000000003 for 0.7**k after 30 terms` |
| 1795 | `df87aa84` | `Rule` | `Ratio Method for Coefficient Singularities (Domb-Sykes): for f(x) = sum a_n x**n with a dominant singularity c (1 - x/rho)**(-gamma) one has a_(n+1)/a_n = (1/rho)(1 + (gamma - 1)/(n + 1)) + O(n**(-2)); a linear fit of the ratios against 1/n gives intercept 1/rho and slope (gamma - 1)/rho; exact data (1 - x/2)**(-3/2) with n = 40 and 59: intercept 0.500000, slope 0.250000` | `gamma = 1.5000` |
| 1796 | `f7978c56` | `Rule` | `Neville Extension of Domb-Sykes` | `apply Richardson in 1/n to the ratios (exponents 1, 2, ...) to remove the O(n**(-2)) term; for a competing singularity at -rho the ratios oscillate with (-1)**n and the even/odd subsequences must be separated first` |
| 1797 | `aa3fa0d9` | `Rule` | `Darboux Transfer` | `if f(z) = c (1 - z/rho)**(-alpha) + (less singular terms) is the only dominant singularity on abs(z) = rho (all others strictly farther, f analytic in a Delta-domain) then a_n ~ c rho**(-n) n**(alpha - 1)/Gamma(alpha) (Flajolet-Odlyzko transfer for alpha not in 0, -1, -2, ...); for logarithmic terms (1 - z/rho)**(-alpha) (ln(1/(1 - z/rho)))**beta the factor (ln n)**beta enters` |
| 1798 | `506d4df0` | `Rule` | `Saddle-Point Coefficient Asymptotics` | `for entire f with positive coefficients and Hayman-admissibility a_n ~ f(r_n)/(r_n**n sqrt(2 pi b(r_n))) with r_n the saddle a(r) = n and b(r) = r a'(r); e**z gives 1/n! ~ e**n/(n**n sqrt(2 pi n)) (Stirling)` |
| 1799 | `03305fe4` | `Rule` | `Circle-Mean Limit at a Removable Singularity` | `for f analytic in 0 < abs(z) < rho with a removable singularity, lim_(z->0) f = (1/N) sum_(k<N) f(r e**(2 pi i k/N)) with error about (r/rho)**N (trapezoid rule on the circle is exact for z**m, 0 < m < N); no cancellation because the samples are far from the singular point; checked for (e**z - 1 - z)/z**2 at r = 0.5 and 1.0, N = 16..64: errors 1e-17 to 3e-17` |
| 1800 | `d4eeedc3` | `Rule` | `Taylor Coefficients From Circle Samples` | `c_n = (1/(N r**n)) sum_k f(r e**(2 pi i k/N)) e**(-2 pi i n k/N) + aliasing c_(n+N) r**N (FFT); the first coefficient of (e**z - 1 - z)/z**2 recovered as 0.16666666666666655 against 1/6 at r = 0.5, N = 32; gives the order of vanishing and the leading coefficient robustly for 0/0 limits` |
| 1801 | `e01b6747` | `Rule` | `Directional Sampling in the Complex Plane: sample on at least 8 rays plus the circle abs(z) = r for r = 2**(-k); a limit exists only if all ray limits agree; use the argument principle (winding number of f on small circles) to detect poles or branch points and the ratio max/min of abs(f) on the circle to detect essential singularities (grows without bound as r` | `0)` |
| 1802 | `09aaa1d3` | `Rule` | `Multiprecision Evaluation Strategy (Ziv)` | `evaluate at precision p producing a ball (value, radius), test whether the target accuracy is met, else double p and repeat; total cost is within a constant factor of the final evaluation; for limits sample at points at distance h = 2**(-p/c) so that cancellation is absorbed by the guard digits` |
| 1803 | `078fd150` | `Rule` | `Error-Free Transformations for Double-Double` | `TwoSum(a, b): s = a + b, bb = s - a, e = (a - (s - bb)) + (b - bb) gives s + e = a + b exactly (verified on 1000 random pairs with exact rational arithmetic); with fused multiply-add TwoProduct gives p + e = a*b exactly; double-double (about 32 digits, 106 bits) costs 10 to 20 flops per operation` |
| 1804 | `d784a344` | `Rule` | `Compensated Horner and Summation` | `Horner evaluation of a polynomial near a multiple root with the error-free transformation (Graillat-Langlois-Louvet) has relative error u + O(u**2 cond(p, x)), i.e. as if computed in twice the working precision; Kahan/Neumaier compensated or Ogita-Rump-Oishi accurate summation (Sum2) are the standard preprocessing for summing terms before extrapolation` |
| 1805 | `b3aa2d34` | `Rule` | `Log-Domain Evaluation of Large Sequences` | `evaluate a_n = n!/(n**n e**(-n)) or binomial-type terms through lgamma and Stirling series with Bernoulli corrections (relative error O(n**(-2K - 1))) and exponentiate the difference, never the product of huge numbers` |
| 1806 | `489b528e` | `Rule` | `Limits of Sequences With Factorial Structure` | `ratio a_(n+1)/a_n computed exactly by hypergeometric term ratios gives the limit through the Gauss/Raabe tests with exact rational arithmetic, followed by Richardson in 1/n on Raabe's quantity n(a_n/a_(n+1) - 1)` |
| 1807 | `3d261f2f` | `Rule` | `Raabe-Gauss Estimate of Exponents` | `for positive terms with a_(n+1)/a_n = 1 - beta/n + O(n**(-2)) the sequence a_n ~ C n**(-beta); the quantity n(1 - a_(n+1)/a_n) tends to beta with O(1/n) error and Richardson in 1/n gives beta to many digits` |
| 1808 | `9bfadf6f` | `Rule` | `Stable Evaluation of Expressions With Cancellation Near a Limit Point` | `use series for abs(x) < r0 and closed form for abs(x) >= r0 with r0 chosen so truncation error (series with K terms) equals roundoff of the closed form; for (e**x - 1 - x)/x**2 at x = 0.1 with 8 terms the series has relative error below 1e-16 and is preferred below that radius` |
| 1809 | `12021930` | `Rule` | `Arbitrary-Precision Limit Procedure` | `evaluate A(h_k) for k = 0..K at precision p, apply Richardson with the estimated exponent list and Levin u/Wynn rho as an independent method, compare, and return the common digits; failure to agree to the requested digits returns an estimate flagged not certified (no digit reported without cross-validation)` |
| 1810 | `1bec9de8` | `Rule` | `Noise Floor Detection` | `if A(h) is computed with roundoff u*M the extrapolated tableau stops improving at errors of order u*M*amplification (see the Richardson amplification table); stop when the next column does not improve by a factor 2 and report the minimum-difference entry as the estimate and that difference as its error scale` |


#### P12.C07 Rigorous Limit Methods: Interval Arithmetic, Taylor Models, Certificates  (leaves 1811..1828, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1811 | `5b6cd038` | `Rule` | `Interval Enclosure Principle` | `an interval extension F of f satisfies f(X) subset F(X); with outward directed rounding the result is a certified enclosure; dependency problem: F(X) overestimates the range when X occurs several times (x - x gives [-w, w]); the centred form and the mean-value form reduce overestimation to quadratic order in the width` |
| 1812 | `bba6d0a5` | `Rule` | `Taylor Model Arithmetic (Berz-Makino)` | `a Taylor model is a pair (P, I) with P a polynomial of order n and I a remainder interval such that f(x) - P(x) in I for all x in the domain; sum, product, composition and elementary functions have rules that keep the remainder bound of order width**(n+1); for a removable singularity divide the factor (x - a)**m out of P exactly and bound the Lagrange remainder interval, then the enclosure of lim_(x->a) f is the value of the quotient model at a` |
| 1813 | `ee742d8c` | `Rule` | `Removable-Singularity Enclosure` | `for g(x) = (e**x - 1 - x)/x**2 on (0, d], d <= 1 one has g(x) = sum_(k>=0) x**k/(k + 2)! in [1/2, 1/2 + d e**d/6] (the tail sum_(k>=1) x**k/(k + 2)! <= (e**x - 1)/6 <= x e**x/6), a rigorous enclosure whose width tends to 0 with d; certifies the limit 1/2 with certificate width d e**d/6` |
| 1814 | `fd44b60a` | `Rule` | `Epsilon-N Certificate for Sequences` | `for a_n = (3 n + 1)/(2 n + 5) the error is 13/(2(2 n + 5)) so N(eps) = floor((13/eps - 10)/4) + 1: N = 3248 for eps = 1e-3 (error 9.998e-4 at N, 1.0002e-3 at N - 1, checked in exact rationals); a certificate generator solves abs(a_n - L) < eps for n symbolically (monotone majorant) or by interval bisection on n` |
| 1815 | `88088171` | `Rule` | `Epsilon-Delta Certificate by Modulus` | `if abs(f(x) - L) <= K abs(x - a)**alpha on 0 < abs(x - a) < r (K from interval bounds on the derivative or a Taylor remainder) then delta(eps) = min(r, (eps/K)**(1/alpha)); the certificate is the triple (L, K, alpha, r) checkable by one interval evaluation` |
| 1816 | `0c8a61a0` | `Rule` | `Cauchy Criterion Certificate: if abs(a_m - a_n) <= b_n for all m > n with b_n` | `0 then the limit lies in [a_n - b_n, a_n + b_n]; for alternating series with decreasing terms the tail is bounded by the first omitted term, for sum 1/k**2 one has S_N + 1/(N + 1) < zeta(2) < S_N + 1/N` |
| 1817 | `6c858eca` | `Rule` | `Contraction Certificate: if g maps an interval I into itself with abs(g'(x)) <= q < 1 on I then x_n` | `x* (unique fixed point) and abs(x_n - x*) <= q/(1 - q) abs(x_n - x_(n-1)); for g(x) = sqrt(2 + x) on [1, 2] q = 0.2887 and after 6 steps the bound 3.26e-4 encloses the actual error 2.68e-4` |
| 1818 | `c3b0d91d` | `Rule` | `Monotone-Bounded Certificate` | `a_(n+1) = g(a_n) with g increasing and a_0 <= g(a_0) <= B, g(B) <= B gives an increasing bounded sequence with limit the smallest fixed point in [a_0, B]; the rate is g'(x*); for sqrt(2 + a) the error ratio tends to g'(2) = 1/4 (measured 0.2500000092)` |
| 1819 | `113aeb40` | `Rule` | `Squeeze Automation` | `given f search for g <= f <= h with common limit by interval enclosure on shrinking neighbourhoods X_k = (a, a + 2**(-k)): the lower and upper endpoints give g_k and h_k and the squeeze closes when h_k - g_k <= 2**(-k m) for some m; if widths do not shrink the limit may not exist or the enclosure is too coarse (use a Taylor model of higher order)` |
| 1820 | `61910ffc` | `Rule` | `Interval Newton and Krawczyk for Implicit Limits: for the root x*(t) of F(x, t) = 0 as t` | `t0, the Krawczyk operator K(X) = c - Y F(c) + (I - Y F'(X))(X - c) proves existence and uniqueness of a root in X when K(X) is in the interior of X, giving rigorous enclosures of lim x*(t) when t0 is a regular point` |
| 1821 | `494f8d90` | `Rule` | `Ball Arithmetic (Midpoint-Radius)` | `represent numbers as (m, r) with exact m and radius r bounding rounding and truncation errors (Arb/Johansson style); cost about 2 to 4 times floating point, rigorous for elementary and special functions, and used for zero tests in exp-log limits by increasing precision until a ball excludes zero` |
| 1822 | `6bc07863` | `Rule` | `Zero Test With Balls` | `decide whether a limit coefficient c is zero by evaluating c as a ball at precision p, 2p, 4p: if some ball excludes 0 then c != 0 (certified); if radii shrink and all contain 0 then c = 0 is conjectured (certified only with an algebraic zero-bound or Schanuel-type argument)` |
| 1823 | `9f30794a` | `Rule` | `Tail Bound by Cauchy Estimates` | `for a series sum c_n z**n whose coefficients satisfy abs(c_n) <= M r**(-n) (from a bound of f on abs(z) = r) the truncation after N terms at abs(z) = s < r has error <= M (s/r)**N/(1 - s/r), giving the number of terms required for a given enclosure width` |
| 1824 | `82094332` | `Rule` | `Certified Euler-Maclaurin` | `when f**(2j) has constant sign on [N, inf) the Euler-Maclaurin remainder lies between 0 and the first omitted term so partial sums plus the tail give certified two-sided bounds; tested by an interval evaluation of f**(2J) on the range` |
| 1825 | `1488c520` | `Rule` | `Dominated Convergence Certificate` | `for a family f_n(x) = f(x, n) compute an interval enclosure G(x) = sup_n abs(f_n(x)) as a function of x by interval arithmetic over the parameter range, check integrability of G by an analytic bound (power-law tail, integrable singularity), and the exchange limit/integral is then certified; failure of integrability of G proves nothing (the exchange may still hold by uniform integrability)` |
| 1826 | `55b879ff` | `Rule` | `Uniform Integrability Certificate` | `sup_n integral abs(f_n)**p < inf for some p > 1 gives uniform integrability and, with convergence in measure, convergence of the integrals (Vitali); the p-norm bound is computed by quadrature with certified error or by a pointwise bound` |
| 1827 | `c8c6d8a3` | `Rule` | `Floating-Point Verified Summation` | `verified bounds on sum of floating numbers via Sum2-type error-free transforms with a rigorous error bound (Rump-Ogita-Oishi) give guaranteed enclosures of partial sums needed in a Cauchy certificate` |
| 1828 | `30d60eb1` | `Rule` | `Certification of Gruntz Output by Sampling` | `the symbolic limit L of an exp-log expression is cross-validated by 120-digit decimal evaluation at x = 1e2, 1e3, 1e4 with Richardson in 1/x or w = e**(-x); a mismatch beyond the Richardson error flags a missing cancellation step in the symbolic result` |


#### P12.C08 Multivariable Limits: Blow-Up, Weighted Polar, Newton Polygon, Lojasiewicz, Semialgebraic Methods  (leaves 1829..1853, 25 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1829 | `4b1c4b35` | `Rule` | `Curve Selection Lemma (Milnor): if 0 lies in the closure of a semialgebraic (or subanalytic) set A there is an analytic (Nash) arc gamma: [0, eps)` | `R**n with gamma(0) = 0 and gamma((0, eps)) in A; applied to A = {x: abs(f(x) - L) >= eps0} it proves that a semialgebraic f has limit L at 0 iff f has limit L along every analytic arc, so the arcs x = t**a, y = c t**b + higher terms suffice` |
| 1830 | `c220e9ff` | `Rule` | `Arc Substitution Method` | `substitute x = t**a, y = c t**b (+ correction terms) into the rational function and read the leading Puiseux term in t; the set of all arc limits is the cluster set; the exponent pairs (a, b) and the leading constants c are enumerated from the Newton polygon of numerator and denominator` |
| 1831 | `64f5f761` | `Rule` | `Path Families Are Not Enough` | `f = x**2 y/(x**4 + y**2) tends to 0 along every line y = m x (values 1e-6, 2e-7, -3.3e-7 at x = 1e-6 for m = 1, 5, -3) but along y = k x**2 equals k/(1 + k**2) (0.4000, 0.5000, 0.4000 for k = 0.5, 1, 2), so the limit does not exist; a test must include the curves y = k x**m with m taken from the Newton polygon` |
| 1832 | `a34b5350` | `Rule` | `Weighted Homogeneity Criterion: for a, b >= 0, p, q > 0, abs(x)**a abs(y)**b/(abs(x)**(2p) + abs(y)**(2q))` | `0 at the origin iff a/(2p) + b/(2q) > 1; equality gives a bounded nonzero cluster set; x**2 y/(x**4 + y**2) has 2/4 + 1/2 = 1 (no limit, cluster set [-1/2, 1/2]), x**3 y/(x**4 + y**2) has 5/4 > 1 (limit 0)` |
| 1833 | `8b00d13e` | `Rule` | `Weighted Polar Coordinates: x = r**p cos(theta), y = r**q sin(theta) with weights from the Newton polygon edge of the denominator; the denominator becomes r**d times a positive function on the circle, the limit is the uniform limit in theta of the transformed function as r` | `0 (sup over theta of abs(f - L) -> 0); the cluster set is the image of the circle at r = 0` |
| 1834 | `72965efe` | `Rule` | `Polar Test and Its Verified Table: sup over theta of abs(cos**a sin**b) r**(a + b - 2c) for x**a y**b/(x**2 + y**2)**c at r = 1e-3: 0.25 for (2,2,2) (no limit), 1.86e-4 for (3,2,2), 3.85e-4 for (2,1,1) (both` | `0), 0.5 for (1,1,1) (no limit); the limit is 0 iff a + b > 2c (for a, b >= 0 integers with c > 0)` |
| 1835 | `1925add3` | `Rule` | `Young-Type Squeeze Bounds` | `abs(x)**a abs(y)**b <= (x**2 + y**2)**((a + b)/2) and, weighted, abs(x)**a abs(y)**b <= (abs(x)**(2p) + abs(y)**(2q))**(a/(2p) + b/(2q)) (generalised AM-GM); with these a limit 0 is proved in one inequality, no case analysis in paths` |
| 1836 | `8de8dc6c` | `Rule` | `Point Blow-Up Charts: x = u, y = u v and x = u v, y = v (two charts cover the exceptional line); f lifts to f(u, u v); the limit at the origin exists iff the lifted function tends to the same value as u` | `0 uniformly in v on every compact v-set and in the other chart for v -> 0; repeat blow-ups at base points of the remaining indeterminacy` |
| 1837 | `0890bde7` | `Rule` | `Resolution of Indeterminacy in Dimension 2` | `for f = P/Q with P, Q analytic and no common factor a finite sequence of point blow-ups makes the pull-back of the ideal (P, Q) principal (Hironaka, trivial for surfaces); then f becomes a ratio of a monomial and a unit on every chart, so every limit along each exceptional divisor is read from exponents` |
| 1838 | `57f37615` | `Rule` | `Cluster Set Connectedness` | `for continuous f on a punctured ball in dimension >= 2 the cluster set at 0 (intersection over r of the closure of f on the punctured ball of radius r) is compact and connected, hence a closed interval; a function cannot have exactly two cluster values (example xy/(x**2 + y**2) has the full interval [-1/2, 1/2])` |
| 1839 | `3c339b0c` | `Rule` | `Iterated Versus Double Limits` | `xy/(x**2 + y**2) has both iterated limits equal to 0 (values 1.0e-6 at (1e-3, 1e-9) and (1e-9, 1e-3)) while along y = x the value is 1/2, so the double limit does not exist; x sin(1/y) + y sin(1/x) has double limit 0 although no iterated limit exists; the double limit and an iterated limit agree if the double limit and the inner limits exist (Moore-Osgood)` |
| 1840 | `68425800` | `Rule` | `Moore-Osgood Interchange: if f_n(x)` | `g(x) uniformly in x and each f_n(x) -> a_n as x -> x0 then (a_n) converges, g(x) -> lim a_n as x -> x0; the uniformity cannot be dropped (f_n(x) = x**n, x -> 1-, n -> inf)` |
| 1841 | `8b11087a` | `Rule` | `Lojasiewicz Inequality` | `for f real analytic on U, K subset U compact, Z = f**(-1)(0) there are c > 0 and alpha > 0 with abs(f(x)) >= c dist(x, Z)**alpha on K (semialgebraic version with rational alpha); converts the limit of g/f at a point of Z into the verification abs(g) = O(dist**beta) with beta > alpha; example f = x**2 + y**2, Z = {0}, alpha = 2` |
| 1842 | `08eb78da` | `Rule` | `Lojasiewicz Gradient Inequality` | `near a critical point p of a real analytic f there exist theta in [1/2, 1) and c > 0 with abs(f(x) - f(p))**theta <= c norm(grad f(x)); consequences: finite length of gradient-flow trajectories and convergence of gradient descent and gradient flow to a single critical point (limit exists), with f - f* decaying like e**(-ct) for theta = 1/2 (Polyak-Lojasiewicz) and like t**(-1/(2 theta - 1)) for theta in (1/2, 1)` |
| 1843 | `bc268c1f` | `Rule` | `Polyak-Lojasiewicz Linear Rate` | `if norm(grad f)**2 >= 2 mu (f - f*) and grad f is L-Lipschitz then gradient descent with step 1/L satisfies f(x_k) - f* <= (1 - mu/L)**k (f(x_0) - f*) without convexity` |
| 1844 | `39838c3a` | `Rule` | `Semialgebraic Closure` | `limits of semialgebraic functions along semialgebraic parameters are semialgebraic (Tarski-Seidenberg), so the set of limit values and the exponent of convergence are algebraic numbers computable by quantifier elimination or by cylindrical decomposition` |
| 1845 | `f3906085` | `Rule` | `Limit at Infinity in Several Variables: compactify with x = 1/s, y = 1/t or use the spherical transform (x, y) = R(cos, sin) with R` | `inf and weights from the Newton polygon at infinity; for polynomial ratios P/Q the degree comparison along each ray and along the curves y = k x**m decides` |
| 1846 | `6892e69a` | `Rule` | `Newton Polyhedron for Rational Functions` | `with Q = sum q_(ij) x**i y**j the edges of the lower convex hull of {(i, j)} give the quasi-homogeneous weights; if every edge polynomial is positive definite (no zero on the torus) then Q ~ r**d on the corresponding weighted circle and the limit is decided by the exponent of the numerator against d` |
| 1847 | `630f84e3` | `Rule` | `Degenerate Edge Polynomials` | `when the edge polynomial of the denominator has real zeros (x**2 - y**2 on the line y = x) the denominator vanishes on a curve; the limit is infinite or nonexistent unless the numerator vanishes there to a higher weighted order; subdivide by adding the curve to the base of the blow-up` |
| 1848 | `abfdcd5d` | `Rule` | `Hartogs-Type Statement for Holomorphic Functions` | `f holomorphic on a punctured neighbourhood of 0 in C**n with n >= 2 extends holomorphically over 0, so no limit problem arises; for meromorphic quotients P/Q the indeterminacy locus has codimension 2 and the limit depends on the direction exactly as in the real blow-up` |
| 1849 | `ee54f738` | `Rule` | `Limits Along Curves of Multi-Branch Functions` | `for f(x, y) = g(y/x**m) with a continuous g the limit along y = k x**m equals g(k) and the cluster set is the range of g on the closure of R u {+-inf}; limit exists iff g is constant` |
| 1850 | `7cf6b0d5` | `Rule` | `Continuity by Separate Variables Fails` | `separately continuous functions need not be jointly continuous (xy/(x**2 + y**2) with f(0, 0) = 0); a separately continuous function that is Lipschitz in one variable uniformly is jointly continuous; Baire class one and G-delta set of continuity points otherwise (Namioka)` |
| 1851 | `1ac504d0` | `Rule` | `Uniform Directional Limit` | `lim_(r->0) f(r u) = L(u) uniformly in the unit direction u is equivalent to existence of the limit L(u) = L constant; non-uniformity is the typical source of failure: 2 x y**2/(x**2 + y**4) has directional limit 0 everywhere but equals 1 along x = y**2` |
| 1852 | `4f3a84df` | `Rule` | `Multivariable Squeeze via Radial Majorant: find M(r) = sup over the sphere of radius r of abs(f - L); the limit exists iff M(r)` | `0, and M can be bounded by Lagrange multipliers or by a one-variable calculus problem in theta; for homogeneous numerator and denominator of degrees m, n, M(r) = r**(m - n) max over theta` |
| 1853 | `09abd5fb` | `Rule` | `Limits of Gradient-Type Quotients` | `for smooth F with F(0) = 0 and nondegenerate Hessian the limit of F(x)/norm(x)**2 along directions u is u**T H u/2 and the limit exists iff H is a multiple of the identity; Morse lemma justifies quasi-homogeneous coordinates near nondegenerate critical points` |


#### P12.C09 Parametric Families, Uniformity, and Checkable Interchange Criteria  (leaves 1854..1875, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1854 | `2e23f30f` | `Rule` | `Dini Theorem Check` | `increasing (or decreasing) continuous f_n on a compact set converging pointwise to a continuous f converge uniformly; verify monotonicity in n and continuity of the limit; x**n on [0, 1] fails (limit discontinuous), x**n on [0, 1/2] succeeds with sup error 2**(-n)` |
| 1855 | `4f2462a6` | `Rule` | `Arzela-Ascoli Check` | `a uniformly bounded equicontinuous family on a compact set has a uniformly convergent subsequence; checkable by a uniform Lipschitz or Holder bound sup norm(f_n') < inf; the full sequence converges iff the subsequential limits agree (identified by pointwise limit on a dense set)` |
| 1856 | `1d83f68c` | `Rule` | `Tannery Theorem: lim_(n->inf) sum_k a_k(n) = sum_k lim_n a_k(n) if abs(a_k(n)) <= M_k for all n and sum M_k < inf (discrete dominated convergence); (1 + 1/n)**n = sum_(k<=n) C(n, k) n**(-k)` | `sum 1/k! = e since C(n, k) n**(-k) <= 1/k!` |
| 1857 | `3a15a8de` | `Rule` | `Weierstrass M-Test for Parametric Limits` | `sup_x abs(f_k(x)) <= M_k with sum M_k < inf gives uniform convergence of sum f_k, continuity of the sum and termwise passage to limits in x; fails to apply to conditionally convergent families (use Abel/Dirichlet test with uniform bounds instead)` |
| 1858 | `da7c49eb` | `Rule` | `Dirichlet-Abel Uniform Tests` | `sum a_k(x) b_k(x) converges uniformly if the partial sums of a_k are uniformly bounded and b_k(x) decreases to 0 uniformly (Dirichlet), or sum a_k converges uniformly and b_k is uniformly bounded monotone in k (Abel); used for the limit of Fourier-type series with parameter` |
| 1859 | `561b6217` | `Rule` | `Generalised Dominated Convergence (Pratt): f_n` | `f and g_n -> g a.e., abs(f_n) <= g_n, integral g_n -> integral g < inf imply integral f_n -> integral f; applies when no single dominating function exists but dominating integrals converge` |
| 1860 | `84bdd480` | `Rule` | `Scheffe Lemma: f_n` | `f a.e., f_n >= 0 and integral f_n -> integral f < inf imply integral abs(f_n - f) -> 0; used to upgrade convergence of densities or to show total-variation convergence from pointwise density convergence` |
| 1861 | `9a412e80` | `Rule` | `Vitali Criterion as Interchange Certificate: on a finite measure space f_n` | `f in measure and the family uniformly integrable (sup_n integral over E abs(f_n) < eps when mu(E) < delta, plus bounded L**1 norm) iff f_n -> f in L**1; on infinite measure add tightness (a set of finite measure carrying all but eps of the mass uniformly)` |
| 1862 | `f58acc05` | `Rule` | `Uniform Integrability Criteria` | `sup_n integral abs(f_n)**p < inf for some p > 1 suffices; de la Vallee-Poussin: UI iff there is a convex superlinear Phi with sup integral Phi(abs(f_n)) < inf (Phi(t) = t ln t works for sequences bounded in L ln L); Dunford-Pettis: UI iff relatively weakly compact in L**1` |
| 1863 | `3e103774` | `Rule` | `Egorov Theorem: on a finite measure space a.e. convergence f_n` | `f implies for every eps > 0 a set E with mu(E) < eps on whose complement f_n -> f uniformly; the exceptional set cannot be dropped (f_n = x**n on [0, 1]: uniform off any [1 - eps, 1]); the theorem is false on infinite measure (1_[n, n+1])` |
| 1864 | `15b218f9` | `Rule` | `Escape to Infinity Counterexample` | `f_n = 1_[n, n+1] converges to 0 pointwise and uniformly on compact sets while integral f_n = 1; no integrable dominant exists and the family is not tight; likewise f_n = n 1_(0, 1/n) (concentration) violates uniform integrability though integral f_n = 1` |
| 1865 | `ade147cb` | `Rule` | `Typewriter Sequence` | `f_n = indicator of the dyadic interval [j 2**(-k), (j + 1) 2**(-k)) with n = 2**k + j converges to 0 in L**p and in measure but at no point of [0, 1)(it equals 1 infinitely often); a subsequence converges a.e. (every sequence converging in measure has an a.e. convergent subsequence)` |
| 1866 | `190266ee` | `Rule` | `Monotone and Fatou Checks: for 0 <= f_n increasing integral f_n` | `integral lim f_n without further conditions; for decreasing f_n need integral f_1 < inf; Fatou: integral liminf f_n <= liminf integral f_n for f_n >= 0 (a bound, strict for f_n = n 1_(0, 1/n)); reverse Fatou with an integrable majorant` |
| 1867 | `fb344e2e` | `Rule` | `Differentiation Under the Integral Limit` | `d/dt integral f(x, t) dx = integral partial_t f dx if abs(partial_t f(x, t)) <= g(x) integrable uniformly for t near t0; the difference quotients converge by the mean-value theorem and dominated convergence` |
| 1868 | `2776d685` | `Rule` | `Parametric Integral Continuity` | `F(t) = integral f(x, t) dx is continuous at t0 if f(x, .) is continuous at t0 for a.e. x and abs(f(x, t)) <= g(x) integrable (dominated convergence); counterexample f(x, t) = t e**(-t x) on (0, inf): F(t) = 1 for t > 0 and F(0) = 0, no integrable dominant near t = 0` |
| 1869 | `cb3a200c` | `Rule` | `Laplace Method Leading Term` | `integral g(x) e**(-n phi(x)) dx ~ g(x0) sqrt(2 pi/(n phi''(x0))) e**(-n phi(x0)) for an interior unique minimum with phi''(x0) > 0 and g(x0) != 0; Gamma(n + 1) with x = n t gives Stirling sqrt(2 pi n)(n/e)**n` |
| 1870 | `0853dac3` | `Rule` | `Laplace Second Term` | `relative correction (1/n)[g2/(2 phi2) - g1 phi3/(2 phi2**2) - g0 phi4/(8 phi2**2) + 5 g0 phi3**2/(24 phi2**3)]/g0 with phi_k = phi**(k)(x0), g_k = g**(k)(x0); checked on phi = x**2/2 + x**3/6 + x**4/24, g = 1 + x + x**2: I/lead - 1 = 0.011948, 0.002934, 0.000730 for n = 50, 200, 800 against the predicted 0.011667, 0.002917, 0.000729; for g = 1 and phi = t - ln t - 1 the bracket equals 1/12 (Stirling)` |
| 1871 | `45c755f2` | `Rule` | `Laplace Endpoint Formula` | `if the minimum is at an endpoint with phi(x) ~ phi(a) + c (x - a)**m and g(a) != 0 then integral(a..b) g e**(-n phi) dx ~ g(a) Gamma(1 + 1/m) (c n)**(-1/m) e**(-n phi(a)); interior and boundary cases differ by the power n**(-1/2) versus n**(-1/m)` |
| 1872 | `dd91babb` | `Rule` | `Varadhan Lemma (Laplace Principle)` | `lim_(n->inf) (1/n) ln integral e**(n f(x)) dx = sup f for continuous f with unique or isolated maximum and integrable tails; the log-sum-exp limit and the temperature limit of Gibbs measures are discrete versions` |
| 1873 | `6f86d546` | `Rule` | `Stationary Phase Leading Term With Phase Factor` | `integral g(x) e**(i lambda phi(x)) dx ~ g(x0) sqrt(2 pi/(lambda abs(phi''(x0)))) e**(i lambda phi(x0) + i pi sign(phi'')/4) for a nondegenerate stationary point; with phi = x**2 the exact value sqrt(pi/lambda) e**(i pi/4) shows the phase factor` |
| 1874 | `4413a1e8` | `Rule` | `Van der Corput Lemma` | `if abs(phi**(k)) >= 1 on [a, b] (k >= 2, or k = 1 with phi' monotone) then abs(integral e**(i lambda phi)) <= c_k lambda**(-1/k) with c_k = 5*2**(k-1) - 2; the exponent 1/k is sharp for phi = x**k and bounds oscillatory limits without computing the integral` |
| 1875 | `626ce5b9` | `Rule` | `Steepest Descent Contour Procedure` | `deform the contour through the saddle along the path of constant imaginary part where Re phi decreases fastest; leading term is the Gaussian integral at each relevant saddle with the Stokes lines marking where a saddle starts to contribute; the endpoint contributions and the deformed contour must be justified by analyticity and decay on arcs` |


#### P12.C10 Stochastic and Statistical Limits (Definition-Level Criteria and Checkable Conditions)  (leaves 1876..1899, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1876 | `80bbc5a2` | `Rule` | `Borel-Cantelli Criterion for Almost Sure Limits: sum_n P(abs(X_n - X) > eps) < inf for every eps > 0 implies X_n` | `X a.s.; for independent events the converse holds (second Borel-Cantelli); convergence in probability fast enough (rate summable) therefore upgrades to a.s.` |
| 1877 | `e44b884b` | `Rule` | `Subsequence Characterisation: X_n` | `X in probability iff every subsequence has a further subsequence converging a.s.; so a limit statement in probability is proved by producing a.s. limits of sub-subsequences, and refuted by two subsequences with different a.s. limits` |
| 1878 | `e344dfe1` | `Rule` | `Levy Continuity Test for Distribution Limits: X_n` | `X in distribution iff phi_n(t) -> phi(t) for every t, where the limit phi of the characteristic functions is continuous at 0 (then phi is the characteristic function of the limit law); the continuity-at-0 requirement excludes escaping mass (X_n = n gives phi_n(t) = e**(i n t), no limit)` |
| 1879 | `bbf2eff7` | `Rule` | `Portmanteau Equivalences: weak convergence iff E h(X_n)` | `E h(X) for bounded Lipschitz h, iff limsup P(X_n in F) <= P(X in F) for closed F, iff P(X_n in A) -> P(X in A) for continuity sets A; the Lipschitz form is the one checkable by coupling` |
| 1880 | `aca8b0e7` | `Rule` | `Tightness and Prokhorov` | `a family of laws on a Polish space is relatively weakly compact iff tight (for every eps a compact set carrying 1 - eps of the mass uniformly); a tight sequence with a unique subsequential limit converges; on R tightness follows from sup E abs(X_n)**p < inf` |
| 1881 | `de31349b` | `Rule` | `Continuous Mapping and Slutsky: X_n` | `X in distribution and g continuous a.e. under the law of X give g(X_n) -> g(X); X_n -> X and Y_n -> c (constant) in probability give X_n + Y_n -> X + c, X_n Y_n -> c X, X_n/Y_n -> X/c (c != 0)` |
| 1882 | `9920272b` | `Rule` | `Delta Method With Degenerate Derivative: sqrt(n)(T_n - theta)` | `N(0, sigma**2) and g differentiable at theta with g'(theta) != 0 give sqrt(n)(g(T_n) - g(theta)) -> N(0, g'(theta)**2 sigma**2); if g'(theta) = 0 and g''(theta) != 0 then n(g(T_n) - g(theta)) -> g''(theta) sigma**2 chi_1**2/2` |
| 1883 | `957ead78` | `Rule` | `Skorokhod Representation: if X_n` | `X in distribution on a separable space there are copies Y_n, Y on one probability space with Y_n -> Y almost surely; reduces distributional limits of continuous functionals to pathwise limits` |
| 1884 | `374ef2c7` | `Rule` | `Lindeberg-Feller Theorem: for independent X_k with mean mu_k and variance sigma_k**2, s_n**2 = sum sigma_k**2, the Lindeberg condition (1/s_n**2) sum E[(X_k - mu_k)**2 1(abs(X_k - mu_k) > eps s_n)]` | `0 for every eps > 0 implies sum (X_k - mu_k)/s_n -> N(0, 1); conversely the CLT together with max sigma_k/s_n -> 0 forces Lindeberg (Feller)` |
| 1885 | `b4d44e22` | `Rule` | `Characteristic Function Proof Template: use abs(e**(i x) - sum_(j<m) (i x)**j/j!) <= min(abs(x)**m/m!, 2 abs(x)**(m - 1)/(m - 1)!) to split the truncated and the tail part, obtain prod phi_k(t/s_n)` | `e**(-t**2/2), and apply Levy continuity; this is the checkable form of the Lindeberg argument` |
| 1886 | `89f5976b` | `Rule` | `Berry-Esseen Bound` | `iid with third absolute moment rho and variance sigma**2 give sup_x abs(F_n(x) - Phi(x)) <= C rho/(sigma**3 sqrt(n)) with C < 0.48 (Shevtsova's constant 0.4748 for the iid case); gives a finite-n error for a CLT limit and shows the rate n**(-1/2) is sharp` |
| 1887 | `32a9fda1` | `Rule` | `Edgeworth Expansion` | `for non-lattice iid with Cramer's condition F_n(x) = Phi(x) - phi(x)[kappa_3 (x**2 - 1)/(6 sigma**3 sqrt(n)) + O(1/n)]; the first correction is skewness times the Hermite polynomial H_2; for lattice laws a continuity-correction term of order n**(-1/2) appears` |
| 1888 | `15dc8440` | `Rule` | `Strong Law Criteria: Kolmogorov: sum Var(X_n)/n**2 < inf for independent X_n implies (1/n) sum (X_k - E X_k)` | `0 a.s.; iid with E abs(X) < inf (Kolmogorov, Etemadi for pairwise independence) gives the a.s. limit E X; Marcinkiewicz-Zygmund: n**(-1/p) sum (X_k - c) -> 0 a.s. (1 <= p < 2) iff E abs(X)**p < inf` |
| 1889 | `cdf30352` | `Rule` | `Law of the Iterated Logarithm` | `iid with variance sigma**2 satisfy limsup (S_n - n mu)/sqrt(2 n ln ln n) = sigma a.s. (Hartman-Wintner); gives the exact almost-sure envelope, the cluster set of S_n/sqrt(2 n ln ln n) is [-sigma, sigma]` |
| 1890 | `12a4d062` | `Rule` | `Martingale Convergence` | `a martingale with sup E abs(M_n) < inf converges a.s.; uniform integrability upgrades to L**1, sup E M_n**2 < inf to L**2; Doob's maximal inequality P(max abs(M_k) >= lambda) <= E abs(M_n)/lambda controls the limit` |
| 1891 | `31a5b607` | `Rule` | `Martingale Array CLT Conditions: for a martingale difference array with conditional Lindeberg condition and sum E[X_(nk)**2 \| F_(n,k-1)]` | `sigma**2 in probability the sum converges to N(0, sigma**2) (McLeish); the conditional variance condition replaces the independence hypothesis` |
| 1892 | `840e82cf` | `Rule` | `Donsker Functional CLT and Tightness` | `the scaled random walk converges in C[0, 1] to Brownian motion; tightness follows from the Kolmogorov-Chentsov moment criterion E abs(X_t - X_s)**a <= C abs(t - s)**(1 + b) (a, b > 0) uniformly in n, plus convergence of finite-dimensional laws` |
| 1893 | `91bc7322` | `Rule` | `Poisson Limit and Le Cam Bound` | `sum of independent Bernoulli(p_i) has total-variation distance to Poisson(lambda = sum p_i) at most sum p_i**2 (Le Cam), and at most (1 - e**(-lambda)) sum p_i**2/lambda by the Chen-Stein method; gives rates for the law of rare events` |
| 1894 | `4f29b4bc` | `Rule` | `Large Deviations Limit (Cramer)` | `lim (1/n) ln P(S_n/n >= a) = -I(a) for a > mean with I(a) = sup_t (t a - ln E e**(t X)) when the moment generating function is finite near 0; for Bernoulli(1/2) and a = 3/4 I = ln 2 + (3/4) ln(3/4) + (1/4) ln(1/4) = 0.1308` |
| 1895 | `fccf4a11` | `Rule` | `Extreme Value Normalisation: iid maxima M_n have a nondegenerate limit (M_n - b_n)/a_n only in the three Fisher-Tippett-Gnedenko families (Gumbel, Frechet, Weibull); exponential: M_n - ln n` | `Gumbel; normal: a_n = 1/sqrt(2 ln n), b_n = sqrt(2 ln n) - (ln ln n + ln 4 pi)/(2 sqrt(2 ln n)); the convergence is logarithmically slow` |
| 1896 | `0113f446` | `Rule` | `Stable Domain of Attraction` | `normalised sums of iid with regularly varying tails of index alpha in (0, 2) converge with norming n**(1/alpha) to a stable law (generalised CLT); the limit law is Gaussian iff the truncated second moment is slowly varying` |
| 1897 | `5424f660` | `Rule` | `Birkhoff Ergodic Limit` | `for a measure-preserving T and f in L**1 the averages (1/n) sum f(T**k x) converge a.s. and in L**1 to E[f \| invariant sigma-algebra]; ergodicity makes the limit the constant E f; for Markov chains Harris recurrence gives the same for MCMC averages with asymptotic variance given by the Poisson equation` |
| 1898 | `9b3c0ac8` | `Rule` | `Doeblin Minorisation` | `if P(x, .) >= delta nu(.) for all x then norm(P**n(x, .) - pi)_TV <= (1 - delta)**n, a checkable one-step condition for the limit to stationarity with explicit geometric rate; drift-and-minorisation (Meyn-Tweedie) extends it to unbounded state spaces` |
| 1899 | `de36f3d2` | `Rule` | `Monte Carlo Estimator Limit: the sample mean of iid draws with variance sigma**2 has sqrt(n)(mean - mu)` | `N(0, sigma**2) so the interval mean +- z sigma_hat/sqrt(n) has asymptotic coverage; number of samples n = (z sigma/eps)**2; heavy tails with infinite variance give stable-law fluctuations instead (use median-of-means or truncation)` |


#### P12.C11 Limits of Sequences From Recurrences: Convergence Order, Linearisation, Perron, Birkhoff-Adams, Continued Fractions  (leaves 1900..1920, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1900 | `22c38ad0` | `Rule` | `Asymptotic Error Constant Rule: for x_(n+1) = g(x_n) with g'(x*) = ... = g**(p-1)(x*) = 0 and g**(p)(x*) != 0 one has (x_(n+1) - x*)/(x_n - x*)**p` | `g**(p)(x*)/p!; for p = 1 the ratio tends to g'(x*) (linear, needs abs(g'(x*)) < 1): x = cos x has ratio -0.6736120454 against -sin(x*) = -0.6736120292 after 40 steps` |
| 1901 | `85e942cf` | `Rule` | `Newton and Halley Constants: Newton for f(x) = 0 has e_(n+1)/e_n**2` | `f''/(2 f'), for x**2 - 2 equal 1/(2 sqrt 2) = 0.35355339 (measured 0.33333, 0.35294, 0.353553); Halley has e_(n+1)/e_n**3 -> f''**2/(4 f'**2) - f'''/(6 f') which is 1/8 for x**2 - 2 (measured 0.12311558, 0.12499995)` |
| 1902 | `87d2f21d` | `Rule` | `Steffensen Method` | `x_(n+1) = x_n - (g(x_n) - x_n)**2/(g(g(x_n)) - 2 g(x_n) + x_n), Aitken applied to the iteration; quadratic convergence whenever g'(x*) != 1 without derivatives; cos: errors 7.7e-3, 8.8e-6, 1.1e-11 from x_0 = 0.5; guard the denominator (zero at convergence)` |
| 1903 | `e55f77a8` | `Rule` | `Linearisation and Spectral Radius` | `x_(n+1) = g(x_n) converges to the fixed point x* locally iff the spectral radius of Dg(x*) is below 1 (below 1 sufficient and, for hyperbolic points, the rate is that radius; Ostrowski); Dg with radius exactly 1 needs the center-manifold or higher-order terms (x - x**2 gives sublinear x_n ~ 1/n)` |
| 1904 | `85a8c571` | `Rule` | `Kantorovich and Smale Convergence Conditions` | `Newton for F with F'(x_0) invertible converges quadratically if beta eta L <= 1/2 where beta bounds the inverse norm, eta the first step and L the Lipschitz constant of F'; Smale: alpha = beta(f, x)*gamma(f, x) < (13 - 3 sqrt 17)/4 = 0.157671 certifies quadratic convergence from x (approximate-zero criterion)` |
| 1905 | `9d6a1e0f` | `Rule` | `Banach A-Priori and A-Posteriori Bounds` | `for contraction ratio q on a complete set abs(x_n - x*) <= q**n/(1 - q) abs(x_1 - x_0) and <= q/(1 - q) abs(x_n - x_(n-1)); used as the stopping rule and as a certificate of the limit (see contraction certificate)` |
| 1906 | `f761807b` | `Rule` | `Poincare-Perron Theorem: if y_(n+k) + a_1(n) y_(n+k-1) + ... + a_k(n) y_n = 0 with a_j(n)` | `a_j and the roots of the characteristic polynomial lambda**k + a_1 lambda**(k-1) + ... + a_k have distinct moduli then every solution (nonzero eventually) has y_(n+1)/y_n -> one of the roots (Poincare 1885); Perron's refinement requires a_k(n) != 0 and gives all root moduli attained by independent solutions` |
| 1907 | `ad696143` | `Rule` | `Poincare-Perron Verified` | `y_(n+2) = 2 y_(n+1) + (1 + 1/n) y_n has characteristic roots 1 +- sqrt 2 and the ratio of consecutive terms tends to 1 + sqrt 2 = 2.41421356 (2.41510128 at n = 400, difference 8.9e-4)` |
| 1908 | `e99ee863` | `Rule` | `Birkhoff-Adams Asymptotics` | `with a_j(n) having expansions in 1/n the solutions have the form y_n ~ lambda**n n**beta sum_j c_j n**(-j) (possibly with fractional powers and logarithms for repeated roots); beta follows from the first-order coefficients: for y_(n+2) = 2 y_(n+1) + (1 + c/n) y_n one finds beta = c/(2 t (t - 1)), t = 1 + sqrt 2` |
| 1909 | `d6d4b4b3` | `Rule` | `Birkhoff-Adams Verified` | `for c = 1 the predicted beta = 0.146447 and the measured (y_(n+1)/y_n - t) n/t = 0.14708 at n = 400 (error O(1/n)); so the limit of the ratio is t and the correction is t beta/n` |
| 1910 | `cd800942` | `Rule` | `Discrete Liouville-Green (WKB for Recurrences)` | `for y_(n+1) = a_n y_n - b_n y_(n-1) with slowly varying a_n, b_n the ratio y_(n+1)/y_n follows the local root lambda_n of lambda**2 - a_n lambda + b_n = 0 with relative error O(1/n) when roots are separated; the dominant or recessive solution is the product of local roots times a slowly varying amplitude (Wimp, Olver); turning points where the roots coalesce need Airy-type uniform expansions` |
| 1911 | `02a16e6d` | `Rule` | `Minimal Solution and Pincherle Theorem: a three-term recurrence has a minimal solution (y_n/z_n` | `0 for every other solution z) iff the associated continued fraction converges, and then the ratio y_(n+1)/y_n equals the continued fraction tail; the minimal solution is the one to compute in the stable direction` |
| 1912 | `0d73e56b` | `Rule` | `Miller Backward Recurrence` | `start at N beyond the turning point with arbitrary values (0, 1e-30), recur downwards and normalise with a known sum; the error is damped by the ratio of minimal to dominant solution at each step; J_0(1) from N = 30 using J_0 + 2 sum J_(2k) = 1 gives 0.7651976865579666 (exact to double precision), while the forward recurrence from exact J_0(1), J_1(1) reaches 5.2e13 at n = 25 against the true 1.5e-26 scale` |
| 1913 | `d5909738` | `Rule` | `Continued Fraction Convergence Tests` | `K(a_n/b_n) converges if abs(b_n) >= abs(a_n) + 1 (Sleszynski-Pringsheim), if abs(a_n) <= 1/4 with b_n = 1 (Worpitzky, limit in the disc abs(w) <= 1/2), for positive terms K(1/b_n) iff sum b_n = inf (Stern-Stolz); modified Lentz evaluates the fraction forward with relative stopping rule and no overflow` |
| 1914 | `03a46320` | `Rule` | `Continued Fraction Tail Acceleration` | `the convergents f_n = A_n/B_n with A_n = b_n A_(n-1) + a_n A_(n-2) (same for B_n) converge to f with error governed by the tail ratio; replacing the tail by its limiting value t (the fixed point of w = a/(b + w)) in the last step gives the modified approximants (Thron-Waadeland), which converge faster than the classical convergents whenever the tail converges; the even and odd convergents of a Stieltjes fraction bracket the limit` |
| 1915 | `9587fa88` | `Rule` | `Linear Recurrence With Constant Coefficients: x_(n+k) = sum c_j x_(n+k-j) with companion matrix C has x_n` | `limit L iff all roots have modulus < 1 except possibly a simple root 1 and then L is computed from the left eigenvector; the rate is the second-largest modulus raised to n` |
| 1916 | `9071968e` | `Rule` | `Affine Stochastic Recurrence (Kesten-Vervaat)` | `X_(n+1) = A_n X_n + B_n with iid (A_n, B_n), E ln abs(A) < 0 and E ln^+ abs(B) < inf has a unique stationary law and X_n converges in distribution to sum B_k prod_(j<k) A_j; if E ln abs(A) > 0 the iterates diverge; heavy tails of the stationary law follow from E abs(A)**kappa = 1 (Kesten)` |
| 1917 | `980665dd` | `Rule` | `Subadditive Limit (Fekete)` | `if a_(m+n) <= a_m + a_n then lim a_n/n exists and equals inf a_n/n (possibly -inf); gives the existence of the growth constant of self-avoiding walks, spectral radius limits and topological entropy; the convergence rate is not controlled without extra structure` |
| 1918 | `929f71e5` | `Rule` | `Superadditive and Kingman Limit` | `for a subadditive process X_(m,n) stationary ergodic with E X_(0,1)**+ < inf, X_(0,n)/n converges a.s. and in L**1 to the constant lim E X_(0,n)/n (Kingman), the tool behind Lyapunov exponent existence for random matrix products` |
| 1919 | `4b5f0149` | `Rule` | `Increment Recursion Limit` | `for a_(n+1) = a_n + f(a_n) with f positive decreasing to 0 integrate da/f(a) = n + c, then a_n ~ F**(-1)(n); example a_(n+1) = a_n + 1/a_n gives a_n**2 ~ 2n and a_n = sqrt(2n)(1 + O(ln n/n))` |
| 1920 | `45167cef` | `Rule` | `Logistic and Quadratic Maps Limit Behaviour` | `x_(n+1) = r x_n (1 - x_n) has the limit 1 - 1/r for 1 < r < 3, a period-2 cycle (limit cycle, no limit of x_n) for 3 < r < 1 + sqrt 6 = 3.449, and chaos at the Feigenbaum accumulation point r_inf = 3.5699...; the existence of the limit is the spectral-radius condition abs(r(1 - 2 x*)) = abs(2 - r) < 1` |


#### P12.C12 Limits of Matrix Sequences and Products: Spectral Radius, Lyapunov Exponents, Splitting  (leaves 1921..1933, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1921 | `2a0a6d26` | `Rule` | `Gelfand Formula` | `rho(A) = lim_(n->inf) norm(A**n)**(1/n) for every operator norm; convergence is slow for non-normal A (a Jordan block of size m gives norm(A**n)**(1/n) = rho (n**(m-1))**(1/n), error about (m - 1) ln n/n); the ratio norm(A**(n+1))/norm(A**n) is a faster estimator only when the dominant eigenvalue is simple` |
| 1922 | `b26eb265` | `Rule` | `Powers of a Matrix Converge` | `A**n converges iff rho(A) < 1 (limit 0) or rho(A) = 1 with 1 the only eigenvalue of modulus one and semisimple (limit the spectral projector onto the eigenvalue 1); with a Jordan block of size m the transient grows like n**(m-1) rho**n` |
| 1923 | `676d4f8f` | `Rule` | `Kreiss Matrix Theorem` | `sup_n norm(A**n) <= e n K(A) with K(A) = sup_(abs(z) > 1) (abs(z) - 1) norm((z I - A)**(-1)) and >= K(A); bounds the transient growth of non-normal matrix powers that precedes the limit 0 although rho(A) < 1` |
| 1924 | `0583aede` | `Rule` | `Power Iteration Rate: x_k = A**k x_0/norm(A**k x_0)` | `dominant eigenvector with error abs(lambda_2/lambda_1)**k; the Rayleigh quotient of a symmetric matrix converges with rate abs(lambda_2/lambda_1)**(2k); Aitken or Anderson acceleration of the eigenvector sequence is exact for a single subdominant mode` |
| 1925 | `d6f7a3b8` | `Rule` | `Lie-Trotter Product Limit: (e**(A/n) e**(B/n))**n` | `e**(A + B) with error norm = O(norm([A, B])/n) (first-order); Strang splitting e**(A/(2n)) e**(B/n) e**(A/(2n)) has error O(1/n**2); checked for A = [[0,1],[0,0]], B = [[0,0],[1,0]]: Trotter errors 5.91e-2, 5.88e-3, 5.88e-4 and Strang errors 2.11e-3, 2.11e-5, 2.11e-7 for n = 10, 100, 1000; Richardson in 1/n eliminates the leading term of Trotter` |
| 1926 | `b1e9601d` | `Rule` | `Matrix Exponential Limit: (I + A/n)**n` | `e**A with error at most norm(A)**2 e**(norm(A))/(2 n); the backward Euler form (I - A/n)**(-n) also converges with error O(1/n) of opposite sign, so their mean gives O(1/n**2)` |
| 1927 | `516d8533` | `Rule` | `Lyapunov Exponent Definition` | `lambda = lim (1/n) ln norm(A_n ... A_1 v); for iid products Furstenberg-Kesten gives existence a.s. as the limit of (1/n) E ln norm(A_n ... A_1) and Furstenberg proves lambda_1 > 0 for non-compact irreducible strongly irreducible products; Oseledets gives the full spectrum with invariant filtrations for ergodic cocycles` |
| 1928 | `7bdf3258` | `Rule` | `QR Method for Lyapunov Spectra (Benettin)` | `advance Q_k by the Jacobian, factor Q_(k+1) R_k = A_k Q_k and sum ln abs(diag R_k)/n; never form the product (overflow); for the Fibonacci matrix [[1,1],[1,0]] the renormalised vector recursion gives 0.48118 after 5000 steps against ln((1 + sqrt 5)/2) = 0.48121 (error O(1/n)) while the naive integer product overflows` |
| 1929 | `cca1d535` | `Rule` | `Joint Spectral Radius` | `rho_hat(M) = lim_(k->inf) max over products of length k of norm(A_(i_1) ... A_(i_k))**(1/k) = lim sup of rho(product)**(1/k) bounds: max rho(product)**(1/k) <= rho_hat <= max norm(product)**(1/k); determining whether rho_hat <= 1 is undecidable in general (Blondel-Tsitsiklis), so use extremal norms and polytope norms for certified bounds` |
| 1930 | `4a182e4a` | `Rule` | `Stochastic Matrix Powers and Mixing: P**n` | `1 pi**T with total-variation rate abs(lambda_2)**n for reversible chains (spectral gap), mixing time t_mix(eps) <= ln(1/(eps pi_min))/(1 - abs(lambda_2)); Perron-Frobenius ensures a unique positive limit for primitive matrices` |
| 1931 | `af7a92a0` | `Rule` | `Resolvent Contour Representation` | `A**n = (1/(2 pi i)) integral z**n (z I - A)**(-1) dz over a contour enclosing the spectrum; the limit of A**n/rho**n is read from the residues at the dominant poles, and the contour bound gives pseudospectral error estimates` |
| 1932 | `1998421b` | `Rule` | `Limit of Matrix Continued Products (Infinite Products of Matrices)` | `prod_(k>=1)(I + A_k) converges if sum norm(A_k) < inf (to an invertible matrix when each I + A_k is invertible); the limit of ordered products of contractions with joint spectral radius < 1 is 0 at rate (rho_hat + eps)**n` |
| 1933 | `a357a5ce` | `Rule` | `Riccati Recursion Fixed Point` | `X_(k+1) = Q + A**T X_k A - A**T X_k B (R + B**T X_k B)**(-1) B**T X_k A converges to the stabilising solution of the algebraic Riccati equation under stabilisability and detectability, quadratically for the doubling algorithm (structured doubling) and linearly with rate rho(A_cl)**2 for the plain iteration` |


#### P12.C13 Limits Through Transforms: Mellin, Laplace, Post-Widder, Final Value, Abelian Transfer  (leaves 1934..1940, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1934 | `5fca11d8` | `Rule` | `Final and Initial Value Theorems` | `if f has a limit at +inf then lim_(s->0+) s F(s) = lim_(t->inf) f(t) (Abelian direction, requires s F(s) analytic in Re s >= 0 except at 0 for the Laplace of a bounded function); lim_(s->inf) s F(s) = f(0+); the converse (limit of s F(s) implies limit of f) needs a Tauberian condition such as f monotone or slowly decreasing` |
| 1935 | `7be01de0` | `Rule` | `Abelian Transfer for Laplace Transforms: f(t) ~ c t**alpha as t` | `0+ (alpha > -1) implies F(s) ~ c Gamma(alpha + 1) s**(-alpha - 1) as s -> inf; f(t) ~ c t**alpha as t -> inf with alpha > -1 implies F(s) ~ c Gamma(alpha + 1) s**(-alpha - 1) as s -> 0+; the Tauberian converse holds for monotone f (Karamata-Hardy-Littlewood)` |
| 1936 | `3b37713b` | `Rule` | `Mellin Transform Asymptotics: f(x) = (1/(2 pi i)) integral M(s) x**(-s) ds with M meromorphic beyond the fundamental strip: each pole s_0 of M contributes Res(M(s) x**(-s)) to the expansion as x` | `0+ (poles to the left) or x -> inf (poles to the right); a double pole produces a term with ln x; the method turns exact functional equations into asymptotic series with controlled error after shifting the contour` |
| 1937 | `c41bd8eb` | `Rule` | `Mellin Verified (Harmonic Sum): sum_(k>=1) e**(-k**2 x) has M(s) = Gamma(s) zeta(2 s) with poles at s = 1/2 and s = 0 giving (1/2) sqrt(pi/x) - 1/2 + O(x**infinity) as x` | `0+: checked 0.7533141373 against the sum 0.7533141440 at x = 0.5 and equality to 10 digits at x = 0.1 and 0.02 (exponentially small difference by the Poisson summation formula)` |
| 1938 | `b7ba0438` | `Rule` | `Flajolet-Odlyzko Singularity Analysis` | `for f analytic in a Delta-domain at its dominant singularity z = 1 with f(z) = O((1 - z)**(-alpha)) a_n = O(n**(alpha - 1)) and f(z) ~ (1 - z)**(-alpha) gives a_n ~ n**(alpha - 1)/Gamma(alpha); transfer holds for the full asymptotic expansion in the scale (1 - z)**(-alpha) (ln 1/(1 - z))**beta` |
| 1939 | `026dd740` | `Rule` | `Post-Widder Inversion as a Limit` | `f(t) = lim_(n->inf) ((-1)**n/n!) (n/t)**(n + 1) F**(n)(n/t); convergence is O(1/n) with an asymptotic expansion in 1/n so Richardson with exponents 1, 2, 3, ... applies: for F(s) = 1/(s + 1) at t = 1 the terms (1 + 1/n)**(-(n + 1)) with n = 8..128 have error 1.4e-3 and after four Richardson levels 8.6e-10 against e**(-1)` |
| 1940 | `0a737bcd` | `Rule` | `Fourier-Transform Limit and Riemann-Lebesgue: F(omega)` | `0 as omega -> +-inf for f in L**1; for f of bounded variation F = O(1/omega); for f with k integrable derivatives F = o(omega**(-k)); the decay rate is the smoothness certificate and fits the singularity exponent of f (x**a abs singularity gives omega**(-a - 1))` |


#### P12.C14 Failure Cases and Counterexamples of Each Fallback Method (measured unless marked standard)  (leaves 1941..1968, 28 leaves)

| ord | key | kind | expression | failure case and effect |
|---:|:---|:---|:---|:---|
| | | | **Extrapolation and acceleration** | |
| 1941 | `fb6f2b9d` | `Row` | `Aitken delta-squared` | `s_n = 1 + 0.9**n cos(n) + 0.5*(-0.5)**n (two modes): raw error 1.5e-3, Aitken error 2.3e-2 after 60 terms; guard Delta**2 s_n and prefer Wynn epsilon of higher order or Levin` |
| 1942 | `a44986c3` | `Row` | `Aitken on algebraic tails` | `s_n - S = c n**(-p): each sweep multiplies the error by only 1/(p + 1) (1/2 for the 1/k**2 partial sums: 0.0247, 0.0127, 0.0065)` |
| 1943 | `32e532cf` | `Row` | `Richardson with wrong exponents` | `partial sums of k**(-3/2) with n = 4..128: true half-integer list gives 8.8e-10, integer list 1..5 stalls at 8.1e-2 (raw 1.8e-1)` |
| 1944 | `23679c79` | `Row` | `Richardson on logarithmic convergence` | `s_n = 1/ln n with n = 16..2048 and exponents 1..7: best 0.112 against true limit 0 (raw 0.131); change variable u = ln n first` |
| 1945 | `535d57be` | `Row` | `Richardson without a smooth error expansion` | `A(h) = sin(1/h) has no limit; the tableau returns spurious values of both signs because the model h**p is false; check that p-estimates settle before trusting the table` |
| 1946 | `322b7d8d` | `Row` | `Wynn epsilon on algebraic or logarithmic convergence` | `partial sums of 1/k**2, 60 terms: raw 1.65e-2, even columns 2, 4, 8, 12: 8.4e-3, 5.7e-3, 3.5e-3, 2.6e-3 (nearly no gain); use rho, Levin u or theta` |
| 1947 | `b0491a6b` | `Row` | `Wynn rho on alternating series` | `the model s_n = S + rational(n) is false for (-1)**n behaviour; use epsilon or Levin t there` |
| 1948 | `4cefe4c0` | `Row` | `Levin t on monotone algebraic series` | `partial sums of 1/k**2: error 1.5e-2 at k = 10 while Levin u reaches 3.0e-10 (omega_n must match the remainder: a_n versus (n + 1) a_n)` |
| 1949 | `b9d96d62` | `Row` | `Drummond transformation` | `for omega_n = a_(n+1) = 1/(n + 2)**2 the denominator Delta**3 (1/omega_n) is exactly zero: division by zero at k = 3, error 6.0e-3 at k = 2` |
| 1950 | `8d4ff905` | `Row` | `Brezinski theta on alternating series` | `Leibniz series, 14 terms: no gain (error 0.16 at level 2 against raw 0.07) in this implementation, while it accelerates 1/k**2 (1.2e-3 at level 2); choose by convergence type` |
| 1951 | `721d99ed` | `Row` | `Cohen-Villegas-Zagier` | `guarantee only for moment sequences a_k = integral x**k dmu; for a_k with sign changes or oscillating size the 5.828**(-n) rate is not guaranteed (standard)` |
| 1952 | `12af72e1` | `Row` | `Euler-Maclaurin tail` | `the series in Bernoulli numbers is asymptotic: terms grow beyond 2j about 2 pi N; at N = 10 the terms stop decreasing near j = 30 (smallest term about e**(-2 pi N) = 5e-28)` |
| 1953 | `8e9d0c92` | `Row` | `Vector extrapolation (MPE, RRE)` | `breaks down if the Gram matrix of differences is singular (the sequence already satisfies a lower-degree recurrence) and amplifies noise for k beyond the number of active modes; restart cycles of length 5 to 10` |
| | | | **Divergent-series summation** | |
| 1954 | `7a81a3d6` | `Row` | `Borel summation with positive-axis singularity` | `for sum k! x**k the Borel integral integral(0..inf) e**(-t)/(1 - x t) dt has a pole at t = 1/x; the lateral sums differ by 2 pi e**(-1/x)/x in modulus, so no unique real value (median sum or resurgence needed)` |
| 1955 | `370209c2` | `Row` | `Abel sum without Tauber condition` | `a_n = (-1)**n n: Abel sum -1/4 although the series diverges and n a_n is unbounded; Abel value is not a limit of partial sums` |
| 1956 | `5f2fd904` | `Row` | `Cesaro (C,1) on faster growth` | `1 - 2 + 3 - 4 + ...: (C,1) means oscillate between 0 and 1/2 (0.0 and 0.50013 at n = 4000, 3999) while (C,2) gives 0.2506 -> 1/4` |
| 1957 | `78c15713` | `Row` | `Pade summation of Stieltjes series` | `convergent but slow: Euler series at x = 1 gives 6.4e-3, 4.7e-4, 5.9e-5, 9.9e-6 for [3/3], [6/6], [9/9], [12/12]; Levin u with 17 terms reaches 2.5e-10` |
| 1958 | `86439390` | `Row` | `Pade with Froissart doublets` | `noise-level data or degree above the true rational degree produces pole-zero pairs with tiny residue; remove pairs with residue/distance below the data accuracy (standard)` |
| 1959 | `b4148f1a` | `Row` | `Optimal truncation` | `error floor sqrt(2 pi/x) e**(-1/x) for the Euler series (x = 0.1: best error 1.77e-4); it cannot be reduced without extra structure (Borel sum, hyperasymptotics)` |
| | | | **Symbolic and asymptotic methods** | |
| 1960 | `56835efd` | `Row` | `Float sampling for exp-log limits` | `e**x (e**(1/x - e**(-x)) - e**(1/x)) in float64 at x = 40 returns 0 while the value is -1.025315 (limit -1); use Gruntz or 120-digit decimals` |
| 1961 | `f7bfce9e` | `Row` | `Equivalence substitution` | `x + 1 ~ x but e**(x + 1)/e**x = e, not 1; replacing equivalents in exponents or in sums with cancellation gives wrong limits` |
| 1962 | `079ab39a` | `Row` | `Laplace method at a degenerate maximum` | `phi = x**4 at the minimum has phi'' = 0: integral e**(-n x**4) dx = (Gamma(1/4)/2) n**(-1/4) = 1.8128 n**(-1/4), not the Gaussian n**(-1/2) formula; the exponent 1/m of the first nonzero derivative decides` |
| 1963 | `5a74ebc0` | `Row` | `Stirling/Laplace for small n` | `relative error -1/(12 n): -1.65e-2, -8.3e-3, -4.2e-3 at n = 5, 10, 20; apply the 1/(12 n) correction before comparing with exact values` |
| | | | **Multivariable and recurrences** | |
| 1964 | `1e501bf3` | `Row` | `Line or ray tests` | `x**2 y/(x**4 + y**2) is 0 on every line and 1/2 on y = x**2; polar test with constant sup (xy/(x**2 + y**2): 0.5) proves non-existence only together with two paths of different limits` |
| 1965 | `49806e6a` | `Row` | `Fixed-point iteration at g'(x*) = 1 or -1` | `linear rate degenerates to sublinear (x - x**2 gives x_n ~ 1/n); Steffensen's denominator tends to 0 and the method needs g'(x*) != 1` |
| 1966 | `0772856e` | `Row` | `Forward recurrence for minimal solutions` | `J_n(1) from exact J_0, J_1: 5.2e13 at n = 25 against 1.5e-26; use Miller backward recurrence` |
| 1967 | `a24f398d` | `Row` | `Interval arithmetic dependency` | `x - x on [0, 1] encloses [-1, 1] (true value 0); use centred forms or Taylor models to get quadratic-order overestimation` |
| 1968 | `e2160d6d` | `Row` | `Weak convergence without tightness` | `X_n = n has characteristic functions e**(i n t) with no pointwise limit; X_n = n 1(U < 1/n) converges to 0 in distribution and probability but E X_n = 1 (not uniformly integrable)` |


#### P12.C15 Method Cost and Selection Summary  (leaves 1969..1983, 15 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **Cost per output value (n = window size)** | |
| 1969 | `4ecd5f26` | `Row` | `Aitken, Levin t/u/v of order k` | `Aitken O(1) per output with 3 terms; Levin of order k O(k) per output with k + 1 terms; both need the partial sums only (Levin also the terms)` |
| 1970 | `52bbbff9` | `Row` | `Wynn epsilon and rho, theta` | `O(N**2) operations for a table of N terms; storing only the last diagonal gives O(N) memory; rho and epsilon share the same recursion cost` |
| 1971 | `113b0a14` | `Row` | `E-algorithm` | `O(N**2) for the recursion with k functions g_i each costing O(N) to evaluate; the direct linear solve costs O(k**3) per output` |
| 1972 | `bd801f36` | `Row` | `Richardson tableau` | `O(K**2) combinations for K levels, K evaluations of A(h); error after K levels O(h_0**p_K)` |
| 1973 | `721d99ed` | `Row` | `Cohen-Villegas-Zagier` | `O(n) terms and O(n) flops for 0.77 n digits (about 1.3 terms per digit)` |
| 1974 | `f0f6102f` | `Row` | `Pade from N coefficients` | `O(N**3) by Hankel solve, O(N**2) by the epsilon algorithm or Levinson recursion; evaluation O(N)` |
| 1975 | `aed952aa` | `Row` | `Borel-Pade or conformal map` | `series reexpansion O(N**2); Laplace integral by Gauss-Laguerre or tanh-sinh` |
| 1976 | `12af72e1` | `Row` | `Euler-Maclaurin tail` | `N terms plus J derivative evaluations of f at N; digits about 2.7 N (see optimal-N rule)` |
| | | | **When to use which (diagnosis by convergence type)** | |
| 1977 | `8f5d82de` | `Row` | `linear convergence, ratio q known roughly` | `Aitken, epsilon column 2 to 6; exact for one geometric mode` |
| 1978 | `fc51399c` | `Row` | `algebraic convergence n**(-p), p unknown` | `Richardson with exponent from log2 ratio, then Levin u or rho cross-check` |
| 1979 | `b81a1416` | `Row` | `alternating` | `Levin t, epsilon, CVZ if moment sequence, Euler transform (van Wijngaarden)` |
| 1980 | `fa1d36da` | `Row` | `factorial divergence` | `Levin u or Weniger, Pade-Borel, conformal Borel; check Stokes direction` |
| 1981 | `94d4c864` | `Row` | `logarithmic ln n` | `change variable; no generic accelerator exists (Delahaye-Germain-Bonne)` |
| 1982 | `524c0d76` | `Row` | `multivariable` | `Newton-polygon arcs, weighted polar, blow-up; semialgebraic curve selection` |
| 1983 | `473aea71` | `Row` | `rigorous` | `Taylor model or interval enclosure with explicit remainder; Cauchy/contraction/monotone certificates` |


# 17. REGENERATION
Rebuild `.vlim` from `limits.md` whenever the embedded SHA-256 (§16.3) changes.
