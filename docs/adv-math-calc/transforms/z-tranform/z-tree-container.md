# Z-TRANSFORM TREE CONTAINER — `ZTransformTree` (`$std::tree::z_transform`) : A FROZEN, ASYNC-ACCESSIBLE Z-TRANSFORM RULE TREE OVER `z-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::z_transform` of the **`std-graph-tree`** package (`$default` scope), discrete counterpart to `$std::tree::laplace` (`z = e**(s*T)`).
- **NOTE**: Its leaves are **exactly the 1296 entries** of [`z-transforms.md`](./z-transforms.md) (587 table rows + 709 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a discrete-time sequence `x[n]` (or sampled `f(n*T)`), what is its Z-transform `X(z)`, what is its annular Region of Convergence `r_1 < |z| < r_2`, and does the unit circle `|z| = 1` lie in the ROC (DTFT / BIBO stability)?"*

```mermaid
flowchart LR
    CAT["z-transforms.md<br/>(1296 entries)"] --> BLD["ZTransformTreeBuilder"] --> VZT[".vzt (mmap, CRC32C)"] --> TREE["ZTransformTree"] --> EMIT["ZTransformEmitter / IIR-FIR Solver"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **7 Parts**, **37 Chapters**, **79 Groups**, **1296 Leaves** (709 rules + 587 rows), **124 branch records**.
- Total Hot Index (Tier 0): **26304 B (~25.7 KiB)**; Cold (Tier 4): 20736 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: ZTransformKind : u8 { StructuralRule = 0, RationalPoleZero = 1, FiniteFIR = 2, GeneratingFunc = 3, MatrixResolvent = 4, ChirpZNumeric = 5 }
$struct: ZLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: ZBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: ZLeafCold { u32 expr_str_off; u32 zt_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, ROC / UNIT-CIRCLE STABILITY & `.vzt` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`ZEpochGuard`); `.vzt` magic `"VZT1"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8181..E8188`)
```vetra
$struct: $state_ztree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_ztree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_ztree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_ztree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_ztree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_ztree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_ztree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "z_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_ztree_empty;
    $transition: ($from <- &$state_ztree_empty,          $to <- &$state_ztree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_ztree_ingesting; }
    $transition: ($from <- &$state_ztree_ingesting,      $to <- &$state_ztree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_ztree_canonicalizing; }
    $transition: ($from <- &$state_ztree_canonicalizing, $to <- &$state_ztree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_ztree_phf_building; }
    $transition: ($from <- &$state_ztree_phf_building,   $to <- &$state_ztree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_ztree_frozen_ready; }
    $transition: ($from <- &$state_ztree_empty,          $to <- &$state_ztree_mmap_readonly,  $guard <- (vzt_opened == true))             { $current_state <- &$state_ztree_mmap_readonly; }
    $transition: ($from <- &$state_ztree_mmap_readonly,  $to <- &$state_ztree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_ztree_corrupted; }
}
$struct: ZRuleNotFound        { u32 code <- 8181u; str error_id <- "E8181"; str head; str message; }
$struct: ZROCViolation        { u32 code <- 8182u; str error_id <- "E8182"; u32 leaf; str roc_note; str message; }
$struct: ZCatalogCorruptError { u32 code <- 8188u; str error_id <- "E8188"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, ZTransformKind },
    $struct: { ZLeafHot, ZBranchRecord, ZLeafCold,
               $state_ztree_empty, $state_ztree_ingesting, $state_ztree_canonicalizing, $state_ztree_phf_building, $state_ztree_frozen_ready, $state_ztree_mmap_readonly, $state_ztree_corrupted,
               ZRuleNotFound, ZROCViolation, ZCatalogCorruptError },
    $stmac:  { z_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`laplace-transforms.md`](../laplacian/laplace-transforms.md), [`z-transforms.md`](./z-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations** | 0 | 51 | 51 |
| P01.C01 | Core Z-Transform Rules | 0 | 19 | 19 |
| P01.C02 | Z-Transforms Table | 19 | 51 | 32 |
| **P02** | **ADVANCED** | 51 | 64 | 13 |
| P02.C01 | Advanced Z-Transform Rules | 51 | 58 | 7 |
| P02.C02 | Probability, Activation, and Matrix Z-Transforms | 58 | 64 | 6 |
| **P03** | **Z-TRANSFORM CALCULATOR COVERAGE** | 64 | 75 | 11 |
| P03.C01 | Core Z-Transform Calculator Rules | 64 | 70 | 6 |
| P03.C02 | Rational & Sampled Pairs | 70 | 75 | 5 |
| **P04** | **SENTINEL ACTIVATION LIBRARY (deep_learning/activations)** | 75 | 393 | 318 |
| P04.C01 | Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid families (base activations and costly variants) | 75 | 162 | 87 |
| P04.C02 | Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased families | 162 | 225 | 63 |
| P04.C03 | Activations: Adaptive: complex, EIS, fractional, locally-adaptive, misc, mixture, neuron-adaptive, piecewise (spline, rational, Fourier, Chebyshev, lookup) | 225 | 299 | 74 |
| P04.C04 | Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / SquareRoot / WeightedSigmoid, Complex, Convolution, Gated Linear Units | 299 | 393 | 94 |
| **P05** | **POLYNOMIAL, ALGEBRAIC, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND** | 393 | 399 | 6 |
| P05.C01 | Advanced Domain Z-Transforms | 393 | 399 | 6 |
| **P06** | **EXTENDED Z-TRANSFORM HANDBOOK: THEORY, PAIRS, SYSTEMS, ALGORITHMS, STOCHASTIC, MULTIDIMENSIONAL AND ML** | 399 | 1118 | 719 |
| P06.C01 | Z-Transform Definitions, Existence and ROC Theory (Extended) | 399 | 445 | 46 |
| P06.C02 | Z-Transform Properties and Theorems (Extended) | 445 | 494 | 49 |
| P06.C03 | Z-Transform Relations to Laplace, DTFT, DFT, Generating Functions and Other Transforms | 494 | 519 | 25 |
| P06.C04 | Extended Z-Transform Pair Tables (each pair states its ROC) | 519 | 739 | 220 |
| P06.C05 | Rational Systems: Transfer Function, Stability, Difference Equations and Structures | 739 | 817 | 78 |
| P06.C06 | Digital Filter Design | 817 | 859 | 42 |
| P06.C07 | Multirate Systems, Sampled-Data Systems and Digital Control | 859 | 922 | 63 |
| P06.C08 | Algorithms Built on the Z-Transform: Goertzel, Chirp Z-Transform, DFT, Spectral Estimation | 922 | 948 | 26 |
| P06.C09 | Probability Generating Functions, Random Sequences, Markov Chains, Queues and Renewal Sequences | 948 | 990 | 42 |
| P06.C10 | Combinatorial Generating Functions and Linear Recurrences (Z-Transform Dictionary w = 1/z) | 990 | 1026 | 36 |
| P06.C11 | Multidimensional Z-Transform | 1026 | 1053 | 27 |
| P06.C12 | Machine-Learning and Optimization Links (Sequences, Recurrences and Z-Transform Poles) | 1053 | 1118 | 65 |
| **P07** | **FALLBACK AND APPROXIMATION METHODS: Z TRANSFORM** | 1118 | 1296 | 178 |
| P07.C01 | Z Fallback Diagnosis And Method Selection (checked items marked checked, others are standard results) | 1118 | 1124 | 6 |
| P07.C02 | Truncated And Windowed Z-Sum Evaluation | 1124 | 1136 | 12 |
| P07.C03 | ROC Detection And Convergence Radius Estimation | 1136 | 1149 | 13 |
| P07.C04 | Prony, Steiglitz-McBride And Exponential Fitting To Get Rational Models | 1149 | 1165 | 16 |
| P07.C05 | Pade And Rational Approximation Of X(z) | 1165 | 1180 | 15 |
| P07.C06 | Two-Sided And Bilateral Sequences | 1180 | 1189 | 9 |
| P07.C07 | Sampled-Data Relations And Their Error Laws | 1189 | 1206 | 17 |
| P07.C08 | Multirate, Polyphase And Filter-Bank Fallbacks | 1206 | 1216 | 10 |
| P07.C09 | Lattice, Ladder And Numerical Structures With Quantisation Failure Modes | 1216 | 1234 | 18 |
| P07.C10 | Stability Tests For Z Polynomials | 1234 | 1252 | 18 |
| P07.C11 | Spectral Estimation And Contour Evaluation With Chirp And Goertzel Methods | 1252 | 1264 | 12 |
| P07.C12 | Multidimensional Z Transform Fallbacks | 1264 | 1274 | 10 |
| P07.C13 | Validation Anchors, Cost Laws And Software-Independent Standard Routines (Z Transform) | 1274 | 1290 | 16 |
| P07.C14 | Z Cross References And Sibling Catalog Pointers | 1290 | 1296 | 6 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `z-transforms.md`, 1484 lines, SHA-256 `d73ab56e0cbe638ca3e6cebd6a8a80f528241b585c0067b927ce5e021d05be2c` |
| Table rows parsed | 587 |
| Rule lines parsed | 709 |
| **Leaves emitted below** | **1296** |
| Source pipe-lines accounted for | 653 = 587 rows + 709 rule rows + 9 header rows + 9 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1296 of 1296 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations  (leaves 0..50)


#### P01.C01 Core Z-Transform Rules  (leaves 0..18, 19 leaves)

> Scope: Sampled causal Z-transforms Z_+{f(n*T)*u[n]}(z) for all 318 Sentinel activation families from derivatives.md / integrals.md / fourier-transforms.md / laplace-transforms.md.

*Source note*: Conventions: Bilateral Z{x[n]}(z) = X(z) = sum_(n=-inf..inf) x[n]*z**(-n) (ROC: r_1 < |z| < r_2); Unilateral Z_+{x[n]}(z) = sum_(n=0..inf) x[n]*z**(-n) (ROC: |z| > R). Laplace-to-Z sampling: z = e**(s*T); DTFT specialization: z = e**(i*w) on unit circle |z| = 1.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `2ad04716` | `Rule` | `Linearity: Z{a*x[n] + b*y[n]}(z)` | `a*X(z) + b*Y(z), ROC >= ROC(x) intersect ROC(y)` |
| 1 | `12510ab6` | `Rule` | `DTFT Specialization: X(z = e**(i*w))` | `DTFT{x[n]}(w) (when unit circle \|z\| = 1 lies in ROC)` |
| 2 | `eebfd912` | `Rule` | `Laplace Sampling Relation: Z{x(n*T)}(z)` | `L{sum x(n*T)*delta(t - n*T)}(s) with z = e**(s*T)` |
| 3 | `9e43530b` | `Rule` | `Time Delay (Bilateral): Z{x[n - k]}(z)` | `z**(-k) * X(z)` |
| 4 | `a5b163e5` | `Rule` | `Time Delay (Unilateral, k > 0): Z_+{x[n - k]}(z)` | `z**(-k)*X_+(z) + sum_(m=1..k) x[-m]*z**(m - k)` |
| 5 | `3ac49cb8` | `Rule` | `Time Advance (Unilateral, k > 0): Z_+{x[n + k]}(z)` | `z**k * X_+(z) - sum_(m=0..k-1) x[m] * z**(k - m)` |
| 6 | `86773bb8` | `Rule` | `Scaling in z-Domain: Z{a**n * x[n]}(z)` | `X(z / a), ROC: \|a\|*r_1 < \|z\| < \|a\|*r_2` |
| 7 | `cee1ee94` | `Rule` | `Time Reversal: Z{x[-n]}(z)` | `X(1 / z), ROC: 1/r_2 < \|z\| < 1/r_1` |
| 8 | `76f6f783` | `Rule` | `Complex Conjugation: Z{x*[n]}(z)` | `X*(z*)` |
| 9 | `a9a9be35` | `Rule` | `z-Domain Differentiation (n multiplication): Z{n * x[n]}(z)` | `-z * dX(z)/dz` |
| 10 | `fb2b1f51` | `Rule` | `nth z-Domain Differentiation: Z{n**k * x[n]}(z)` | `(-z * d/dz)**k X(z)` |
| 11 | `a8e41319` | `Rule` | `Accumulation (Discrete Integral): Z{sum_(k=-inf..n) x[k]}(z)` | `X(z) / (1 - z**(-1))` |
| 12 | `374237fe` | `Rule` | `Forward Difference: Z_+{Delta x[n]}(z)` | `(z - 1)*X_+(z) - z*x[0]` |
| 13 | `a337b81e` | `Rule` | `Backward Difference: Z{nabla x[n]}(z)` | `(1 - z**(-1)) * X(z)` |
| 14 | `0cec4044` | `Rule` | `Convolution in Time: Z{(x * y)[n]}(z)` | `X(z) * Y(z)` |
| 15 | `59020a69` | `Rule` | `Multiplication in Time: Z{x[n] * y[n]}(z)` | `(1/(2*pi*i)) * oint_C X(v)*Y(z/v) * v**(-1) dv` |
| 16 | `44133544` | `Rule` | `Initial Value Theorem (causal): x[0]` | `lim_(z->inf) X(z)` |
| 17 | `1f72141e` | `Rule` | `Final Value Theorem (causal): lim_(n->inf) x[n]` | `lim_(z->1) (1 - z**(-1)) * X(z) (poles of (1-z**(-1))*X(z) inside \|z\| < 1)` |
| 18 | `ab311d5b` | `Rule` | `Parseval's Theorem: sum_(n=-inf..inf) x[n]*y*[n]` | `(1/(2*pi*i)) * oint_C X(v)*Y*(1/v*) * v**(-1) dv` |


#### P01.C02 Z-Transforms Table  (leaves 19..50, 32 leaves)

| ord | key | kind | expression | z-transform X(z) and ROC |
|---:|:---|:---|:---|:---|
| | | | **Impulses, steps, powers, and factorials** | |
| 19 | `4ee08dc7` | `Row` | `delta[n]` | `1, all z in C` |
| 20 | `0ec2a37c` | `Row` | `delta[n - k] (k >= 0)` | `z**(-k), \|z\| > 0` |
| 21 | `f52bc9ed` | `Row` | `delta[n + k] (k > 0)` | `z**k, \|z\| < inf` |
| 22 | `916a9158` | `Row` | `u[n] (unit step, n >= 0)` | `1 / (1 - z**(-1)) = z / (z - 1), \|z\| > 1` |
| 23 | `2a076bcb` | `Row` | `-u[-n - 1] (anti-causal step)` | `1 / (1 - z**(-1)), \|z\| < 1` |
| 24 | `3dc66dbb` | `Row` | `u[n] - u[n - N] (rectangular pulse 0..N-1)` | `(1 - z**(-N)) / (1 - z**(-1)), \|z\| > 0` |
| 25 | `8be26ddd` | `Row` | `n * u[n] (unit ramp)` | `z**(-1) / (1 - z**(-1))**2 = z / (z - 1)**2, \|z\| > 1` |
| 26 | `1351b97c` | `Row` | `n**2 * u[n]` | `z*(z + 1) / (z - 1)**3, \|z\| > 1` |
| 27 | `8ef8d8b5` | `Row` | `n**k * u[n]` | `(-z * d/dz)**k (z / (z - 1)), \|z\| > 1` |
| 28 | `4c8a6a7e` | `Row` | `C(n + k - 1, k - 1) * a**n * u[n]` | `1 / (1 - a*z**(-1))**k = z**k / (z - a)**k, \|z\| > \|a\|` |
| 29 | `fecbf068` | `Row` | `C(N, n) * u[n]` | `(1 + z**(-1))**N, \|z\| > 0` |
| | | | **Exponentials and logarithms** | |
| 30 | `e65451c9` | `Row` | `a**n * u[n]` | `1 / (1 - a*z**(-1)) = z / (z - a), \|z\| > \|a\|` |
| 31 | `bffd55e5` | `Row` | `-a**n * u[-n - 1]` | `1 / (1 - a*z**(-1)), \|z\| < \|a\|` |
| 32 | `cfde7acd` | `Row` | `n * a**n * u[n]` | `a*z**(-1) / (1 - a*z**(-1))**2 = a*z / (z - a)**2, \|z\| > \|a\|` |
| 33 | `0e7caaf5` | `Row` | `a**\|n\| (\|a\| < 1)` | `(1 - a**2) / ((1 - a*z**(-1))*(1 - a*z)), \|a\| < \|z\| < 1/\|a\|` |
| 34 | `123272e5` | `Row` | `a**n / n! * u[n]` | `e**(a / z), \|z\| > 0` |
| 35 | `dfc9ee32` | `Row` | `1 / n * u[n - 1]` | `-ln(1 - z**(-1)) = ln(z / (z - 1)), \|z\| > 1` |
| 36 | `0fa04b68` | `Row` | `a**n / n * u[n - 1]` | `ln(z / (z - a)), \|z\| > \|a\|` |
| 37 | `b2ffc57b` | `Row` | `H_n * u[n - 1] (harmonic numbers)` | `-ln(1 - z**(-1)) / (1 - z**(-1)), \|z\| > 1` |
| | | | **Trigonometric and hyperbolic** | |
| 38 | `c4894649` | `Row` | `cos(w0*n) * u[n]` | `(1 - cos(w0)*z**(-1)) / (1 - 2*cos(w0)*z**(-1) + z**(-2)), \|z\| > 1` |
| 39 | `60191c7e` | `Row` | `sin(w0*n) * u[n]` | `sin(w0)*z**(-1) / (1 - 2*cos(w0)*z**(-1) + z**(-2)), \|z\| > 1` |
| 40 | `6c6ddcb5` | `Row` | `r**n * cos(w0*n) * u[n]` | `(1 - r*cos(w0)*z**(-1)) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)), \|z\| > \|r\|` |
| 41 | `95142aca` | `Row` | `r**n * sin(w0*n) * u[n]` | `r*sin(w0)*z**(-1) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)), \|z\| > \|r\|` |
| 42 | `632d5e4d` | `Row` | `cosh(a*n) * u[n]` | `(1 - cosh(a)*z**(-1)) / (1 - 2*cosh(a)*z**(-1) + z**(-2)), \|z\| > e**(\|a\|)` |
| 43 | `8a559b72` | `Row` | `sinh(a*n) * u[n]` | `sinh(a)*z**(-1) / (1 - 2*cosh(a)*z**(-1) + z**(-2)), \|z\| > e**(\|a\|)` |
| | | | **Special discrete sequences and generating functions** | |
| 44 | `1423d64a` | `Row` | `F_n * u[n] (Fibonacci)` | `z / (z**2 - z - 1), \|z\| > (1 + sqrt(5))/2` |
| 45 | `8caa0625` | `Row` | `C_n * u[n] (Catalan numbers)` | `(1 - sqrt(1 - 4/z)) / (2/z), \|z\| > 4` |
| 46 | `fbd20cd3` | `Row` | `P_n(x) * u[n] (Legendre)` | `z / sqrt(z**2 - 2*x*z + 1) (branch with sqrt ~ z as z -> inf; \|x\| <= 1), \|z\| > 1` |
| 47 | `f39fb33a` | `Row` | `T_n(x) * u[n] (Chebyshev 1st kind)` | `z*(z - x) / (z**2 - 2*x*z + 1), \|z\| > 1` |
| 48 | `fd159d29` | `Row` | `U_n(x) * u[n] (Chebyshev 2nd kind)` | `z**2 / (z**2 - 2*x*z + 1), \|z\| > 1` |
| 49 | `e8b9b6a4` | `Row` | `L_n(x) * u[n] (Laguerre)` | `(z / (z - 1)) * e**(-x / (z - 1)), \|z\| > 1` |
| 50 | `a6fbf785` | `Row` | `I_n(a) (Modified Bessel, bilateral)` | `e**((a/2)*(z + 1/z)), \|z\| > 0` |


### Part P02 — ADVANCED  (leaves 51..63)


#### P02.C01 Advanced Z-Transform Rules  (leaves 51..57, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 51 | `f053ae70` | `Rule` | `Multidimensional Z-Transform: Z_d{x[n_1..n_d]}(z_1..z_d)` | `sum x[n_1..n_d] * prod_k z_k**(-n_k)` |
| 52 | `cdbee763` | `Rule` | `Matrix Power Sequence: Z_+{A**n * u[n]}(z)` | `(I - z**(-1)*A)**(-1) = z*(z*I - A)**(-1), \|z\| > rho(A)` |
| 53 | `86c6d97a` | `Rule` | `Discrete LTI Transfer Matrix: H(z)` | `C * (z*I - A)**(-1) * B + D` |
| 54 | `c371d36e` | `Rule` | `Bilinear (Tustin) s-to-z Map: s` | `(2/T) * (1 - z**(-1)) / (1 + z**(-1))` |
| 55 | `a9f7b3b5` | `Rule` | `Probability Generating Function: G_X(z) = E[z**X]` | `Z_+{p_k}(1 / z)` |
| 56 | `42aa470d` | `Rule` | `Discrete Fractional Difference: Z{Delta**alpha x[n]}(z)` | `(1 - z**(-1))**alpha * X(z)` |
| 57 | `5a002cd3` | `Rule` | `Chirp Z-Transform (Bluestein): X(z_k) = sum x[n]*A**(-n)*W**(n*k)` | `O(N log N) via FFT` |


#### P02.C02 Probability, Activation, and Matrix Z-Transforms  (leaves 58..63, 6 leaves)

| ord | key | kind | expression | z-transform X(z) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 58 | `b7a833dd` | `Row` | `Poisson(lambda) PMF (z -> 1/z for PGF)` | `e**(lambda * (z**(-1) - 1)), \|z\| > 0` |
| 59 | `2a102ddc` | `Row` | `Binomial(N, p) PMF` | `(1 - p + p*z**(-1))**N, \|z\| > 0` |
| 60 | `d57d9078` | `Row` | `Geometric(p) PMF (support >= 1)` | `p*z**(-1) / (1 - (1 - p)*z**(-1)), \|z\| > 1 - p` |
| 61 | `0ebb100b` | `Row` | `NegativeBinomial(r, p) PMF` | `(p / (1 - (1 - p)*z**(-1)))**r, \|z\| > 1 - p` |
| 62 | `392121b5` | `Row` | `ReLU(n*T) * u[n]` | `T * z / (z - 1)**2, \|z\| > 1` |
| 63 | `a8853b2d` | `Row` | `A**n * u[n] (matrix)` | `z * (z*I - A)**(-1), \|z\| > rho(A)` |


### Part P03 — Z-TRANSFORM CALCULATOR COVERAGE  (leaves 64..74)


#### P03.C01 Core Z-Transform Calculator Rules  (leaves 64..69, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 64 | `221d18a1` | `Rule` | `Linearity: Z{a*x + b*y}` | `a*Z{x} + b*Z{y}` |
| 65 | `0769001f` | `Rule` | `Delay: Z{x[n-k]*u[n-k]}` | `z**(-k)*X(z)` |
| 66 | `003d0f6f` | `Rule` | `Advance: Z_+{x[n+1]}` | `z*X(z) - z*x[0]` |
| 67 | `f7a85d2c` | `Rule` | `Damping: Z{a**n * x[n]}` | `X(z / a)` |
| 68 | `8bb81fef` | `Rule` | `n-Multiplier: Z{n * x[n]}` | `-z * dX/dz` |
| 69 | `6835302e` | `Rule` | `Convolution: Z{x * y}` | `X(z) * Y(z)` |


#### P03.C02 Rational & Sampled Pairs  (leaves 70..74, 5 leaves)

| ord | key | kind | expression | z-transform X(z) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 70 | `0fd2ad29` | `Row` | `(-1)**n * u[n]` | `z / (z + 1), \|z\| > 1` |
| 71 | `3ee33f5d` | `Row` | `n * (-1)**n * u[n]` | `-z / (z + 1)**2, \|z\| > 1` |
| 72 | `9c410ab1` | `Row` | `(a**n - b**n) / (a - b) * u[n]` | `z / ((z - a)*(z - b)), \|z\| > max(\|a\|, \|b\|)` |
| 73 | `acd450ac` | `Row` | `cos(pi*n/2) * u[n]` | `z**2 / (z**2 + 1), \|z\| > 1` |
| 74 | `91763527` | `Row` | `sin(pi*n/2) * u[n]` | `z / (z**2 + 1), \|z\| > 1` |


### Part P04 — SENTINEL ACTIVATION LIBRARY (deep_learning/activations)  (leaves 75..392)


#### P04.C01 Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid families (base activations and costly variants)  (leaves 75..161, 87 leaves)

| ord | key | kind | expression | sampled z-transform X(z) and ROC |
|---:|:---|:---|:---|:---|
| | | | **ReLU family (z = ai*x+bi; derivatives are wrt x; Parametric* variants identical with per-channel ai,bi)** | |
| 75 | `c50324ea` | `Row` | `ReLU (=ReLUActivation): max(0,z); z=ai*x+bi` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ReLU` |
| 76 | `6fa8574d` | `Row` | `ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ELU` |
| 77 | `ab080964` | `Row` | `SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SLU` |
| 78 | `e3ea7aa0` | `Row` | `ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ReSP` |
| 79 | `7ccd9557` | `Row` | `PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PReNU` |
| 80 | `55d1a66e` | `Row` | `NLReLU: log(a*max(0,z)+1); z=ai*x+bi` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for NLReLU` |
| 81 | `327f9f23` | `Row` | `SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SineReLU` |
| 82 | `99606f23` | `Row` | `MinSin: sin(z) if z>=0 else z; z=ai*x+bi` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for MinSin` |
| 83 | `ce8d6934` | `Row` | `VLU: max(0,z)+a*sin(b*z); z=ai*x+bi` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for VLU` |
| 84 | `7887d6f5` | `Row` | `SoftModT: z*tanh(z/a); z=ai*x+bi` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for SoftModT` |
| 85 | `f810f3f4` | `Row` | `SigLU: z if z>=0 else tanh(z); z=ai*x+bi` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for SigLU` |
| 86 | `8577f267` | `Row` | `SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SaRa` |
| 87 | `88edda0f` | `Row` | `REU: z if z>=0 else a*z*exp(z); z=ai*x+bi` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for REU` |
| 88 | `303c089d` | `Row` | `ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ADA` |
| 89 | `42d6b672` | `Row` | `LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LADA` |
| 90 | `6a20bd3b` | `Row` | `OAF: max(0,z)+z*sigma(z); z=ai*x+bi` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for OAF` |
| 91 | `8bd6dbbf` | `Row` | `FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FlattedTSwish` |
| 92 | `3df478e2` | `Row` | `RePU: z**p if z>=0 else 0; z=ai*x+bi` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RePU` |
| 93 | `39d65668` | `Row` | `LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LogLU` |
| | | | **Sigmoid family** | |
| 94 | `b487bf3e` | `Row` | `Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for Sigmoid` |
| 95 | `0f5533c4` | `Row` | `GainSigmoidActivation: gain/(1+alpha*exp(-beta*x))` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GainSigmoidActivation` |
| 96 | `b6cbe483` | `Row` | `Tanh / TanhActivation: gain*tanh(a*x+b)` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for Tanh` |
| 97 | `e7c6f520` | `Row` | `ArcTanActivation: gain*atan(a*x+b)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ArcTanActivation` |
| 98 | `fbb9d173` | `Row` | `SigmoidAlgebraic: sigma(t)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SigmoidAlgebraic` |
| 99 | `4684012b` | `Row` | `TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TripleStateSigmoidActivation` |
| 100 | `946149a6` | `Row` | `SRSActivation: x/(x/a+exp(-x/b))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SRSActivation` |
| 101 | `6072473f` | `Row` | `SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SCActivation` |
| 102 | `4da73a96` | `Row` | `HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for HexpoActivation` |
| 103 | `f8e7f1a6` | `Row` | `SincSigmoid: sin(sigma(x))/sigma(x)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SincSigmoid` |
| 104 | `480e38c3` | `Row` | `SigmoidGumbelActivation: sigma(x)*exp(-exp(-x))` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SigmoidGumbelActivation` |
| 105 | `2c919d0e` | `Row` | `NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x))` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for NewSigmoidActivation` |
| 106 | `d71081c3` | `Row` | `RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x)))` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RootASigmoidActivation` |
| 107 | `ade36a50` | `Row` | `LogLogActivation / Gompertz: exp(-exp(-x))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LogLogActivation` |
| 108 | `f40d3b4c` | `Row` | `CLogLogActivation: 1-exp(-exp(-x))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CLogLogActivation` |
| 109 | `c4d8e356` | `Row` | `CLogLogMActivation: 1-sc*exp(-pw*exp(-x))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CLogLogMActivation` |
| 110 | `fb9d21cd` | `Row` | `SechSigActivation: (x+1/cosh(x))*sigma(x)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SechSigActivation` |
| 111 | `4f20a033` | `Row` | `PSechSigActivation: (x+a/cosh(x+a))*sigma(x)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PSechSigActivation` |
| 112 | `b462c1d3` | `Row` | `TanhSigActivation: (x+tanh(x))*sigma(x)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TanhSigActivation` |
| 113 | `6d3bb0bc` | `Row` | `PTanhSigActivation: (x+a*tanh(x+a))*sigma(x)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PTanhSigActivation` |
| 114 | `bacee60b` | `Row` | `MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for MSAF` |
| 115 | `9b2c6ff8` | `Row` | `RootSigActivation: a*x/(1+sqrt(1+(a*x)**2))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RootSigActivation` |
| 116 | `01c90c94` | `Row` | `VariantRootSigActivation: x/(abs(x)+a)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for VariantRootSigActivation` |
| 117 | `b8d7db2c` | `Row` | `StretchedExponential: exp(-abs(x)**beta)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for StretchedExponential` |
| 118 | `3dcfa161` | `Row` | `BetaSoftplus: log(1+exp(bb*x))/bb` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for BetaSoftplus` |
| 119 | `434f0353` | `Row` | `AlgebraicSigmoid: x/sqrt(1+x**2)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for AlgebraicSigmoid` |
| 120 | `53a704ec` | `Row` | `S3: sigma(x) if x<0 else x/(1+abs(x))` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for S3` |
| 121 | `34e62113` | `Row` | `S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for S4` |
| | | | **Weighted sigmoid family (z = a*x+b; derivatives wrt x)** | |
| 122 | `cd833ab6` | `Row` | `SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SILU` |
| 123 | `5d77c771` | `Row` | `GainSILUActivation: x*gain/(1+alpha*exp(-beta*x))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GainSILUActivation` |
| 124 | `e498aae9` | `Row` | `GELU / GELUActivation (erf): x*Phi(u)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GELU` |
| 125 | `9bf1270f` | `Row` | `GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3)))` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for GELUActivation` |
| 126 | `a30c225d` | `Row` | `GELUActivation (sigmoid approx): x*sigma(1.702*x)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GELUActivation` |
| 127 | `a8e959b9` | `Row` | `SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2)))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SGELUActivation` |
| 128 | `1ae350e0` | `Row` | `CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CaLUActivation` |
| 129 | `9b803142` | `Row` | `LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LaLUActivation` |
| 130 | `1b1121af` | `Row` | `CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CoLUActivation` |
| 131 | `249a122f` | `Row` | `TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TripleStateSwishActivation` |
| 132 | `e2327bbc` | `Row` | `GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GeneralizedSwishActivation` |
| 133 | `f3914cb5` | `Row` | `ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ExponentialSwishActivation` |
| 134 | `7887e1b3` | `Row` | `DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for DerivativeSigmoidActivation` |
| 135 | `42a5cb23` | `Row` | `GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GiSHActivation` |
| 136 | `bef8f88c` | `Row` | `LogishActivation: z*log(1+sigma(z)); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for LogishActivation` |
| 137 | `6bdf9173` | `Row` | `LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LogLogishActivation` |
| 138 | `b545fe9b` | `Row` | `ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ExpExpishActivation` |
| 139 | `e7a7a499` | `Row` | `SelfArctanActivation: z*atan(z); z=a*x+b` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SelfArctanActivation` |
| 140 | `2a2506ff` | `Row` | `PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PLogishActivation` |
| 141 | `7414b825` | `Row` | `PhishActivation: z*tanh(z*Phi(z)); z=a*x+b` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for PhishActivation` |
| 142 | `f30370d6` | `Row` | `SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SuishActivation` |
| 143 | `e160a41a` | `Row` | `TSReLUActivation: z*tanh(sigma(z)); z=a*x+b` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for TSReLUActivation` |
| 144 | `3b3f2bf3` | `Row` | `TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for TBSReLUActivation` |
| 145 | `b7c61748` | `Row` | `LogSigmoidActivation: log(sigma(z)); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for LogSigmoidActivation` |
| 146 | `d38fa248` | `Row` | `dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for dSiLUActivation` |
| 147 | `1763f46d` | `Row` | `DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for DoubleSiLUActivation` |
| 148 | `88fe3eb6` | `Row` | `MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for MSiLUActivation` |
| 149 | `43b8d0b4` | `Row` | `TSiLUActivation: tanh(z*sigma(z)); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TSiLUActivation` |
| 150 | `d6dc3af6` | `Row` | `ASiLUActivation: atan(z*sigma(z)); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ASiLUActivation` |
| 151 | `2f5a287f` | `Row` | `SwATActivation: z*sigma(atan(z)); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SwATActivation` |
| 152 | `89973ba7` | `Row` | `RSechActivation: z/cosh(z); z=a*x+b` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for RSechActivation` |
| 153 | `587b5377` | `Row` | `LiSHTActivation: z*tanh(z); z=a*x+b` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for LiSHTActivation` |
| 154 | `936839e5` | `Row` | `SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SoftPlusActivation` |
| 155 | `2b48317f` | `Row` | `SmishActivation: a*zz*tanh(log(1+sigma(b*zz)))` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SmishActivation` |
| 156 | `6290bbe1` | `Row` | `MishActivation: z*tanh(log(1+exp(z))); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for MishActivation` |
| 157 | `93fa341d` | `Row` | `TanhExpActivation: z*tanh(exp(z)); z=a*x+b` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for TanhExpActivation` |
| 158 | `e1d4818c` | `Row` | `SerfActivation: z*erf(log(1+exp(z))); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SerfActivation` |
| 159 | `3f194fcf` | `Row` | `EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EANAFActivation` |
| 160 | `09c883d9` | `Row` | `SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SinSigActivation` |
| 161 | `6346050e` | `Row` | `SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SiELUActivation` |


#### P04.C02 Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased families  (leaves 162..224, 63 leaves)

| ord | key | kind | expression | sampled z-transform X(z) and ROC |
|---:|:---|:---|:---|:---|
| | | | **MaxSig family (x := ai*x+bi pre-affine; d/dx_in = ai * d/dx)** | |
| 162 | `6ba1bd3b` | `Row` | `MaxSig: max(x, sigma(x))` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for MaxSig` |
| 163 | `f8c54598` | `Row` | `ThLU: x if x >= 0 else tanh(x/2)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ThLU` |
| 164 | `f79882cd` | `Row` | `DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for DiffELU` |
| 165 | `67089433` | `Row` | `SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SELU` |
| 166 | `bdc43086` | `Row` | `RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RSigELU` |
| 167 | `88ff18f7` | `Row` | `RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RSigELUD` |
| 168 | `126fa2c3` | `Row` | `HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for HardReLUE` |
| 169 | `204cada7` | `Row` | `ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ELiSH` |
| 170 | `19ae4ffa` | `Row` | `HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for HardELiSH` |
| 171 | `5cd5e651` | `Row` | `LSReLU: x/(1+\|x\|) for x <= 0; x for 0 < x < b; log(a*x+1) + \|log(a*b+1) - b\| for x >= b` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for LSReLU` |
| 172 | `56014e4f` | `Row` | `EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \|a\|**x))` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for EACU` |
| 173 | `32b5ab62` | `Row` | `LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for LReLU` |
| 174 | `28ae7d4c` | `Row` | `IpLU: x for x >= 0 else 1/(1+\|x\|**a)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for IpLU` |
| 175 | `dafabffa` | `Row` | `PoLU: x for x >= 0 else (1-x)**(-a)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PoLU` |
| | | | **Softmax family (Jacobians; p = softmax output over dim; s = support indicator)** | |
| 176 | `a2624c0a` | `Row` | `SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SoftmaxActivation` |
| 177 | `74c429c8` | `Row` | `BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for BetaSoftmaxActivation` |
| 178 | `8a487082` | `Row` | `SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SoftMax2d` |
| 179 | `773c1b36` | `Row` | `SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SoftMin` |
| 180 | `249b0490` | `Row` | `LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LogSumExp` |
| 181 | `51df8f45` | `Row` | `Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\|S\|, S = {i: 1 + k*x_(k) > sum_{j<=k} x_(j)}` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Sparsemax` |
| 182 | `04e185ec` | `Row` | `Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Entmax1_5` |
| 183 | `844e5414` | `Row` | `EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EntmaxBisect` |
| | | | **Square-based family** | |
| 184 | `2c9b7f6f` | `Row` | `SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SQMAX` |
| | | | **Misc: exp/log/special/pow** | |
| 185 | `b5c61947` | `Row` | `SoftPlus: ln(1 + e**x)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SoftPlus` |
| 186 | `3d83777d` | `Row` | `Exponential: e**(-x)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Exponential` |
| 187 | `efa9cd71` | `Row` | `ETanh: a*e**x*tanh(x)` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ETanh` |
| 188 | `3995cc7b` | `Row` | `Symexp: sign(x)*(e**\|x\| - 1)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Symexp` |
| 189 | `5b07592d` | `Row` | `LAF: 1 + sign(x)*ln(\|x\|)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LAF` |
| 190 | `f3cd4cdb` | `Row` | `LogCosh: ln(cosh(x))` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for LogCosh` |
| 191 | `103642a3` | `Row` | `GudermannianFunction: (2/pi)*atan(sinh(x))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GudermannianFunction` |
| 192 | `09448a76` | `Row` | `Arctid: atan(x)**2 - x` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Arctid` |
| 193 | `05b2ae1d` | `Row` | `CombHSine: sinh(a*x) + asinh(a*x)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CombHSine` |
| 194 | `1fb47ce1` | `Row` | `ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\|x\|)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ModifiedArcSinh` |
| 195 | `a06f3132` | `Row` | `HyperSinh: sinh(x)/3 for x > 0 else x**3/4` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for HyperSinh` |
| 196 | `d1da9e33` | `Row` | `HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for HcLSH` |
| 197 | `455e2c79` | `Row` | `HybridReLUSigmoid: relu(x) + x*sigma(x)` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for HybridReLUSigmoid` |
| 198 | `d92156c1` | `Row` | `Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for Snake` |
| 199 | `799dffc6` | `Row` | `SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SBAF` |
| 200 | `23cf9004` | `Row` | `PUAF: \|x\|**a for x > c; \|x\|**a*g(x) for -c <= x <= c, g = (c+x)**b/((c+x)**b + (c-x)**b); 0 for x < -c` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PUAF` |
| 201 | `981e844e` | `Row` | `ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ArandaOrdaz` |
| 202 | `2a20a05f` | `Row` | `PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PMAF` |
| 203 | `5992204b` | `Row` | `PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \|x\| > a else exp(-(x/b)**2)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PRBF` |
| 204 | `cdb5b8aa` | `Row` | `Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for Polyexp` |
| 205 | `df187fa1` | `Row` | `Wave: (1 - x**2)*e**(-a*x**2)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Wave` |
| 206 | `68d1225b` | `Row` | `NCU: x - x**3` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for NCU` |
| 207 | `c810ee7f` | `Row` | `SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for SPOCU` |
| | | | **Misc: probability / inverse special functions** | |
| 208 | `0d92a0fb` | `Row` | `Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Probit` |
| 209 | `6e66d835` | `Row` | `Logit: ln(x/(1-x))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Logit` |
| | | | **Misc: sigmoid/softplus-based** | |
| 210 | `ed360f3b` | `Row` | `SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SmoothHardTanh` |
| 211 | `e4f21795` | `Row` | `NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for NIPUNA` |
| | | | **Misc: trig / Sinc / wavelets / RBF** | |
| 212 | `40af62ce` | `Row` | `Sinc: sin(pi*x)/(pi*x), f(0)=1` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for Sinc` |
| 213 | `4cb1584f` | `Row` | `MexicanHatTanh: tanh(x)*cos(omega*x)` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for MexicanHatTanh` |
| 214 | `61892c5a` | `Row` | `WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t)` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for WaveletActivation` |
| 215 | `0166e819` | `Row` | `UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u}` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for UniversalQuantumActivation` |
| 216 | `ce136f3d` | `Row` | `MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e]` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MultiQuadratic` |
| 217 | `7ae7df3b` | `Row` | `InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e]` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for InverseMultiQuadratic` |
| | | | **Misc: chaotic maps** | |
| 218 | `63ca6734` | `Row` | `ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ChaoticActivations` |
| 219 | `8b5cf819` | `Row` | `ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim)` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for ChaoticActivations` |
| 220 | `59d2413a` | `Row` | `ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim)` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for ChaoticActivations` |
| 221 | `5fd8b70b` | `Row` | `ECTR: mode regular: max(tanh(ln(\|x\|+eps)), relu(x)) = x for x > 0; (x**2-1)/(x**2+1) for x < -1; 0 for -1 <= x <= 0; mode lstm: a*(tanh(x**2) + relu(x))` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ECTR` |
| | | | **Misc: KDAC / kWTA / reductions** | |
| 222 | `c90e243c` | `Row` | `KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w)` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for KDAC` |
| 223 | `14a946ca` | `Row` | `kWTA: x_i if i in topk(x, k, dim) else 0` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for kWTA` |
| 224 | `5a781962` | `Row` | `VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for VBAF` |


#### P04.C03 Activations: Adaptive: complex, EIS, fractional, locally-adaptive, misc, mixture, neuron-adaptive, piecewise (spline, rational, Fourier, Chebyshev, lookup)  (leaves 225..298, 74 leaves)

| ord | key | kind | expression | sampled z-transform X(z) and ROC |
|---:|:---|:---|:---|:---|
| | | | **Adaptive/ComplexActivations: sums of learned units, maxout-style, kernel** | |
| 225 | `1923aa5e` | `Row` | `VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for VAFSplineInterpolationAF` |
| 226 | `f41fd9b5` | `Row` | `DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for DY_ReLU` |
| 227 | `11a1c5af` | `Row` | RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \|\|x-b\|\|_2 over dim (keepdim); step: y = 1[a*x+b<=0]; mod: y = sqrt(r**2 + b**2), r = \|\|x-a\|\|_2 | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RandNNAcT` |
| 228 | `3b1742d1` | `Row` | `KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for KernelAcT` |
| | | | **Adaptive/EIS: exponential-integral-style rational/softplus family** | |
| 229 | `b8b253da` | `Row` | `EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for EIS_General` |
| 230 | `4b310d2f` | `Row` | `EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for EIS1` |
| 231 | `ede7f93b` | `Row` | `EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for EIS2` |
| 232 | `be690ed2` | `Row` | `EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EIS3` |
| | | | **Adaptive/FractionallyAdaptive: Grunwald-Letnikov fractional derivatives (Gamma-weighted)** | |
| 233 | `ddd05a12` | `Row` | `FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k` | `fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for FractionalAdaptiveAF` |
| 234 | `cf1cd1a1` | `Row` | `FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z))` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for FractionalSoftPlus` |
| 235 | `f830e659` | `Row` | `FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z)` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for FractionalTanh` |
| 236 | `df43e4ee` | `Row` | `FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for FractionalSILU1` |
| 237 | `aa94f7ff` | `Row` | `FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for FractionalSILU2` |
| 238 | `0dae45df` | `Row` | `FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2)))` | `fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for FractionalGELU1` |
| 239 | `f31cd6ff` | `Row` | `FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z)` | `fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for FractionalGELU2` |
| 240 | `f6df012e` | `Row` | `FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1)` | `fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for FractionalELU` |
| 241 | `1028f0f3` | `Row` | `FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for FractionalALU` |
| 242 | `86eb9338` | `Row` | `FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FractionalReLU` |
| 243 | `07260ada` | `Row` | `FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FractionalLReLU` |
| 244 | `18247cbf` | `Row` | `FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FractionalPReLU` |
| 245 | `ad416c79` | `Row` | `ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ApproxFractionalALU` |
| | | | **Adaptive/LocallyAdaptive: base wrapper** | |
| 246 | `8edd042c` | `Row` | `LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for LAAF` |
| | | | **Adaptive/NeuronAdaptive: multi-term per-element learned** | |
| 247 | `0ae4d30d` | `Row` | `NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for NeuronAdaptiveAF` |
| 248 | `39afee57` | `Row` | `SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SpecialNAF` |
| | | | **Adaptive/Piecewise: piecewise-linear, lookup tables, maxout** | |
| 249 | `45efac17` | `Row` | `MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MTLU` |
| 250 | `d8dd46a2` | `Row` | `CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for CPN` |
| 251 | `377bf2e1` | `Row` | `Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for Variant_CPN` |
| 252 | `ea70af05` | `Row` | `LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LuTU` |
| 253 | `f3454a7e` | `Row` | `Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for Variant_LuTU` |
| 254 | `576bb78f` | `Row` | `Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Maxout` |
| 255 | `3c760189` | `Row` | `Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Maxout_` |
| | | | **Adaptive/Mixture: ensembles of base activations f_i (frozen), N terms** | |
| 256 | `546ea3e7` | `Row` | `ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ABU` |
| 257 | `fe58b5a5` | `Row` | `MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MoGU_` |
| 258 | `2a957a21` | `Row` | `MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MinMaxABU` |
| 259 | `dd842d87` | `Row` | `TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for TCA` |
| 260 | `4230835d` | `Row` | `TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for TCAv2` |
| 261 | `208d7ec4` | `Row` | `APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for APAF` |
| 262 | `62f9e234` | `Row` | `GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GABU` |
| 263 | `48273a63` | `Row` | `DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for DeepKroneckerNN` |
| 264 | `d1e45d95` | `Row` | `RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for RowdyAF` |
| 265 | `ca39ccaf` | `Row` | SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SLAF` |
| 266 | `0ffc5359` | `Row` | `ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for ChPAF` |
| 267 | `ec6903cd` | `Row` | `LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for LPAF` |
| 268 | `01e33bf2` | `Row` | `HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for HPAF` |
| 269 | `c7ddfd28` | `Row` | `MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MoGU` |
| 270 | `61969e89` | `Row` | `FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency)` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for FourierSeries` |
| 271 | `6b8e05fb` | `Row` | `PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PAU` |
| 272 | `6592f41d` | `Row` | `SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SafePAU` |
| 273 | `98b4e0f6` | `Row` | `RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RPAU` |
| 274 | `cfd9fb2f` | `Row` | `ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ERA` |
| 275 | `1562d25f` | `Row` | `OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i)` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC \|z\| > 1 for OPAU` |
| 276 | `bee24fb8` | `Row` | `SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SafeOPAU` |
| | | | **Adaptive/Misc: special-function, spline, RBF, kernel and iterative units** | |
| 277 | `f733301b` | `Row` | `ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ARBF` |
| 278 | `41cae831` | `Row` | `PGELU: y = x*Phi(x/a), per-element a` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PGELU` |
| 279 | `33a11211` | `Row` | `GEU: y = Phi(x/a), per-element a (Gaussian error unit)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GEU` |
| 280 | `368a4100` | `Row` | `SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents` | `fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for SGT` |
| 281 | `93f254c4` | `Row` | `MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for MeLU` |
| 282 | `c4068a19` | `Row` | `APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for APLU` |
| 283 | `b3ab6dca` | `Row` | `APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for APALU` |
| 284 | `087d130a` | `Row` | `SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SPLASH` |
| 285 | `513c7cbb` | `Row` | `MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases)` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for MBA` |
| 286 | `bc570e4e` | `Row` | `SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element)` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SIAF` |
| 287 | `5bc7e6c3` | `Row` | `SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SplineInterpolationAF` |
| 288 | `7517709a` | `Row` | `TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TruG` |
| 289 | `90b8f9b4` | `Row` | `ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ARiA` |
| 290 | `9ac927c8` | `Row` | `MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d` | `fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC \|z\| > 1 for MWF` |
| 291 | `0dd16f4d` | `Row` | `ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered)` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for ExpCos` |
| 292 | `1450737a` | `Row` | `AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for AdaptiveGabor` |
| 293 | `de083375` | `Row` | `IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for IterativeRefractoryReLU` |
| 294 | `605b3ee3` | `Row` | `RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for RefractoryReLU` |
| 295 | `2e17e1e2` | `Row` | `OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for OGAB` |
| 296 | `a674e759` | `Row` | `RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant)` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for RationalTanh5_4` |
| 297 | `7088d0de` | `Row` | `AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for AdACT` |
| 298 | `b5dccec1` | `Row` | `MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for MetaACON` |


#### P04.C04 Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / SquareRoot / WeightedSigmoid, Complex, Convolution, Gated Linear Units  (leaves 299..392, 94 leaves)

| ord | key | kind | expression | sampled z-transform X(z) and ROC |
|---:|:---|:---|:---|:---|
| | | | **Adaptive/Relu** | |
| 299 | `48f4ad4c` | `Row` | `PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU)` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for PReLU` |
| 300 | `1c7ba8dc` | `Row` | `FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m)` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for FunPReLU` |
| 301 | `bd1568c5` | `Row` | `SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SAU` |
| 302 | `eb9fb6e7` | `Row` | `SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SMU` |
| 303 | `9b3292dc` | `Row` | `ErfReLU: x if x>=0 else a*erf(x)` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ErfReLU` |
| 304 | `95e91b2b` | `Row` | `RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for RMAF` |
| 305 | `3ad9c402` | `Row` | `PVLU: relu(x) + a*sin(b*x)` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for PVLU` |
| 306 | `6626e7f6` | `Row` | `HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for HexaReLU` |
| 307 | `4b64d5da` | `Row` | `NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for NParameterSplineReLU` |
| 308 | `34f3685c` | `Row` | `SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SoftExponential` |
| 309 | `4743d635` | `Row` | `PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PDELU` |
| 310 | `3c068c4c` | `Row` | `EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EDELU` |
| 311 | `fb12342c` | `Row` | `PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for PELU` |
| 312 | `9b138e0f` | `Row` | `AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x)` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for AdaptiveCombinationReLU` |
| 313 | `6492c43e` | `Row` | `RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RePSKU` |
| 314 | `75370517` | `Row` | `RePSHU: 2*x - RePSKU(x) if x>=b else 0` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RePSHU` |
| 315 | `40e047c7` | `Row` | `RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for RePSU` |
| 316 | `b6191f68` | `Row` | `PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PFPLUS` |
| 317 | `4942b1c1` | `Row` | `ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5]` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ReLTanh` |
| 318 | `4c65b799` | `Row` | `BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for BLU` |
| 319 | `3eafb4e7` | `Row` | `ReBLU: BLU(x) if x>0 else 0` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ReBLU` |
| 320 | `f7d774cf` | `Row` | `AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for AOAF` |
| 321 | `ace4850d` | `Row` | `DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for DReLU` |
| 322 | `6414dbf5` | `Row` | `ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s)` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ChaoticReLU` |
| 323 | `a7f5858a` | `Row` | `AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for AELU` |
| | | | **Adaptive/SAVEInspiredActivations** | |
| 324 | `76540b7a` | `Row` | `SAVEInspiredSin: a*sin(b*x+c)` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for SAVEInspiredSin` |
| 325 | `7824bb18` | `Row` | `SAVEInspiredExp: a*e**(b*x)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SAVEInspiredExp` |
| 326 | `2fddb97e` | `Row` | `SAVEInspiredPow: a*x**(1-b)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for SAVEInspiredPow` |
| 327 | `0654913a` | `Row` | `SAVEInspiredPowReLU: a*relu(x)**b` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SAVEInspiredPowReLU` |
| 328 | `02684b69` | `Row` | `SAVEInspiredExpSig: e**x/(1+e**(-a*x))` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SAVEInspiredExpSig` |
| 329 | `804b5b16` | `Row` | `SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d))` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SAVEInspiredLinDiv` |
| 330 | `87c57db3` | `Row` | `SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SAVEInspiredFuncReLU` |
| 331 | `98223b50` | `Row` | `SAVEInspiredReluFunc: relu(f_1(x)*f_2(x))` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SAVEInspiredReluFunc` |
| | | | **Adaptive/Sigmoid** | |
| 332 | `38cfe177` | `Row` | `AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for AdaptiveSigmoid` |
| 333 | `5dc437cf` | `Row` | `ASSF: sigma(a*x)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ASSF` |
| 334 | `c1817123` | `Row` | `TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped)` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for TanhSoft` |
| 335 | `c88e7eb1` | `Row` | `TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for TanhSoft1` |
| 336 | `d52765f6` | `Row` | `TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for TanhSoft2` |
| 337 | `129b0277` | `Row` | `TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for TanhSoft3` |
| 338 | `be025651` | `Row` | `PSF: sigma(x)**m` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PSF` |
| 339 | `25e672df` | `Row` | `GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GRA` |
| | | | **Adaptive/Softmax** | |
| 340 | `4db7f5a4` | `Row` | `TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for TunedSoftmax` |
| 341 | `2687b7c1` | `Row` | `LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LNORM` |
| 342 | `eca7303c` | `Row` | `GLSoftmax: softmax(LNORM(x)) over dim` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GLSoftmax` |
| 343 | `f080347f` | `Row` | `PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PNORM` |
| 344 | `2a92e0e4` | `Row` | `GPSoftmax: softmax(PNORM(x)) over dim` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GPSoftmax` |
| 345 | `2ef8cef5` | `Row` | `FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for FunctionalSoftMax` |
| | | | **Adaptive/SquareRoot** | |
| 346 | `add10158` | `Row` | `MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MSRF` |
| 347 | `f24d2f15` | `Row` | `StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for StepPlus` |
| 348 | `18e1d21b` | `Row` | `BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for BipolarPlus` |
| 349 | `c6b733d8` | `Row` | `SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SReLUPlus` |
| 350 | `36c5a6bf` | `Row` | `TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for TSAFPlus` |
| 351 | `1bc69050` | `Row` | `HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for HardShrinkPlus` |
| 352 | `d2ab82f9` | `Row` | `MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MeLUPlus` |
| 353 | `65f42911` | `Row` | `ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ELUPlus` |
| 354 | `e9d6b35d` | `Row` | `SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps)` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SignReLU` |
| 355 | `40cb2185` | `Row` | `SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps)` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for SignReLUPlus` |
| 356 | `27a92e69` | `Row` | `MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for MishPlus` |
| | | | **Adaptive/WeightedSigmoid** | |
| 357 | `62c8a9d8` | `Row` | `AdaptiveSwish: x*sigma(a*x) (uses ASSF)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for AdaptiveSwish` |
| 358 | `32921c6c` | `Row` | `ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ACON_B` |
| 359 | `e0f05695` | `Row` | `ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ACORN_C` |
| 360 | `ed5a6b44` | `Row` | `PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for PATS` |
| 361 | `ab38bbf6` | `Row` | `AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for AQuLU` |
| 362 | `a0135082` | `Row` | `SinLU: (x + a*sin(b*x))*sigma(x)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SinLU` |
| 363 | `be8b568f` | `Row` | `ErfAct: x*erf(a*e**(b*x))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ErfAct` |
| 364 | `75f23e79` | `Row` | `PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for PSerf` |
| 365 | `7acdeb6a` | `Row` | `Swim: 0.5*x*(1 + a*x/sqrt(1+x**2))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for Swim` |
| | | | **Complex** | |
| 366 | `b65d40d6` | `Row` | `ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexActivation` |
| 367 | `e2e25b99` | `Row` | `ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ModReLU` |
| 368 | `54602546` | `Row` | `zReLU: z if 0<=arg(z)<=pi/2 else 0` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for zReLU` |
| 369 | `0fd8b3cc` | `Row` | `ComplexSigmoid: 1/(1+e**(-z)) (holomorphic)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexSigmoid` |
| 370 | `db66d0cb` | `Row` | `ComplexTanh: sinh(z)/cosh(z) (holomorphic)` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ComplexTanh` |
| 371 | `ebf85b27` | `Row` | `ComplexSiLU: z*sigma(z) (holomorphic)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexSiLU` |
| 372 | `0c810d14` | `Row` | `ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexSoftplus` |
| 373 | `2673051e` | `Row` | `ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexMish` |
| 374 | `1e6767a3` | `Row` | `ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option)` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC \|z\| > 1 for ComplexGELU` |
| 375 | `b37f8e0b` | `Row` | `ComplexSoftsign: z/(1+abs(z))` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexSoftsign` |
| 376 | `a3c16639` | `Row` | `ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexGLU` |
| 377 | `de458c87` | `Row` | `ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for ComplexLogSigmoid` |
| 378 | `0d24aa47` | `Row` | `ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire)` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC \|z\| > 1 for ComplexSinc` |
| 379 | `667084ca` | `Row` | `ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexSoftmax` |
| 380 | `2513842e` | `Row` | `ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexLogSoftmax` |
| 381 | `57e4e393` | `Row` | `ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ComplexCustomStringActivationLayer` |
| | | | **ConvolutionActivations** | |
| 382 | `24bf4a25` | `Row` | `ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for ConvolutionActivation` |
| | | | **GatedLinearUnits** | |
| 383 | `da28baa9` | `Row` | `GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GatedLinearUnits` |
| 384 | `54ec00ad` | `Row` | `GLUActivation: f1(x1)*f2(x2)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GLUActivation` |
| 385 | `81bff786` | `Row` | `GTUActivation: tanh(x1)*sigma(x2)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for GTUActivation` |
| 386 | `5d57f164` | `Row` | `ReGLUActivation: x1*relu(x2)` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC \|z\| > 1 for ReGLUActivation` |
| 387 | `9c28e371` | `Row` | `GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for GEGLUActivation` |
| 388 | `787cb36c` | `Row` | `SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SwiGLUActivation` |
| 389 | `744c595a` | `Row` | `EGLUActivation: x1*e**(-x2**2)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for EGLUActivation` |
| 390 | `06716918` | `Row` | `LiGLUActivation: x1*x2 (bilinear)` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for LiGLUActivation` |
| 391 | `dc3de436` | `Row` | `SEGLUActivation: sigma(x1)*e**(x2)` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC \|z\| > 1) for SEGLUActivation` |
| 392 | `7ce07ea3` | `Row` | `CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC \|z\| > R for CustomStringActivationLayer` |


### Part P05 — POLYNOMIAL, ALGEBRAIC, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND  (leaves 393..398)


#### P05.C01 Advanced Domain Z-Transforms  (leaves 393..398, 6 leaves)

| ord | key | kind | expression | z-transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 393 | `f27d946e` | `Row` | `FIR polynomial sum_(k=0..M) b_k * delta[n - k]` | `sum_(k=0..M) b_k * z**(-k)` |
| 394 | `4edd20a3` | `Row` | `IIR rational filter` | `B(z) / A(z) = (sum b_k z**(-k)) / (1 + sum a_k z**(-k))` |
| 395 | `c4f48df1` | `Row` | `Discrete-time state-space (A, B, C, D)` | `C * (z*I - A)**(-1) * B + D` |
| 396 | `a4e1c2b2` | `Row` | `Toeplitz operator T(a)` | `symbol X(e**(i*w)) = sum a_k * e**(-i*k*w) (Z-transform on \|z\|=1)` |
| 397 | `ba5d7537` | `Row` | `ARMA(p, q) innovation filter` | `Theta(z) / Phi(z)` |
| 398 | `0cedd244` | `Row` | `Kalman steady-state spectral factorization` | `S_yy(z) = sigma_e**2 * H(z) * H(1/z)` |


### Part P06 — EXTENDED Z-TRANSFORM HANDBOOK: THEORY, PAIRS, SYSTEMS, ALGORITHMS, STOCHASTIC, MULTIDIMENSIONAL AND ML  (leaves 399..1117)


#### P06.C01 Z-Transform Definitions, Existence and ROC Theory (Extended)  (leaves 399..444, 46 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 399 | `84117509` | `Rule` | `Two-Sided Z-Transform Definition` | `X(z) = sum_(n=-inf..inf) x[n]*z**(-n), defined at those z in C where the series converges absolutely (a Laurent series in z)` |
| 400 | `5124812f` | `Rule` | `One-Sided (Unilateral) Z-Transform Definition` | `X_+(z) = sum_(n=0..inf) x[n]*z**(-n) = two-sided transform of x[n]*u[n]; ROC is an exterior \|z\| > R_+ (including z = inf)` |
| 401 | `b2dd5d61` | `Rule` | `Unilateral Equals Bilateral For Causal Sequences: x[n] = 0 for n < 0` | `X_+(z) = X(z) with the same ROC` |
| 402 | `e2ba3c60` | `Rule` | `Laurent Splitting of the Two-Sided Transform` | `X(z) = X_c(z) + X_a(z), X_c(z) = sum_(n=0..inf) x[n]*z**(-n) converges for \|z\| > R_c, X_a(z) = sum_(n=-inf..-1) x[n]*z**(-n) converges for \|z\| < R_a; ROC = {R_c < \|z\| < R_a} (empty if R_c >= R_a)` |
| 403 | `35a82700` | `Rule` | `Cauchy-Hadamard Radii of Convergence` | `R_c = limsup_(n->inf) \|x[n]\|**(1/n), 1/R_a = limsup_(n->inf) \|x[-n]\|**(1/n)` |
| 404 | `ed6724e2` | `Rule` | `ROC Is an Annulus` | `ROC = {z: r_1 < \|z\| < r_2}, 0 <= r_1 < r_2 <= inf, or empty; behavior on the boundary circles must be checked separately` |
| 405 | `7b8cf688` | `Rule` | `ROC Contains No Poles` | `X(z) is analytic (holomorphic) inside the ROC, so no pole of X(z) lies in the ROC; for rational X(z) the ROC boundaries are pole magnitudes` |
| 406 | `7650df32` | `Rule` | `Number of Possible ROCs of a Rational X(z)` | `a rational X(z) whose poles have k distinct magnitudes admits k + 1 annular regions (including the interior disc and the exterior region), each giving a different sequence` |
| 407 | `330454ee` | `Rule` | `Right-Sided Sequence ROC: x[n] = 0 for n < N_1` | `ROC = {\|z\| > r_1}; includes z = inf iff N_1 >= 0` |
| 408 | `4d5bedd8` | `Rule` | `Left-Sided Sequence ROC: x[n] = 0 for n > N_2` | `ROC = {\|z\| < r_2}; includes z = 0 iff N_2 <= 0` |
| 409 | `1440aa55` | `Rule` | `Causal Sequence ROC: x[n] = 0 for n < 0` | `ROC = {\|z\| > r_1} including z = inf, and x[0] = X(inf)` |
| 410 | `a23f249a` | `Rule` | `Anti-Causal Sequence ROC: x[n] = 0 for n > 0` | `ROC = {\|z\| < r_2} including z = 0, and x[0] = X(0)` |
| 411 | `27807bab` | `Rule` | `Finite-Duration Sequence ROC: x[n] = 0 outside N_1 <= n <= N_2` | `ROC is the whole plane except z = 0 (excluded iff N_2 > 0) and z = inf (excluded iff N_1 < 0)` |
| 412 | `1324f545` | `Rule` | `Two-Sided Infinite Sequence ROC: x[n] nonzero for arbitrarily large positive and negative n` | `ROC is an annulus r_1 < \|z\| < r_2 (possibly empty, e.g. for x[n] = 1 for all n, which has no ordinary z-transform)` |
| 413 | `dc9eaf94` | `Rule` | `Absolute Summability and the Unit Circle: sum \|x[n]\| < inf` | `the series converges absolutely on \|z\| = 1 and X(e**(i*w)) is the DTFT; for rational X(z) the unit circle lies in the ROC iff the sequence is absolutely summable` |
| 414 | `3bb75a6e` | `Rule` | `BIBO Stability via ROC` | `an LTI system with impulse response h[n] is BIBO stable iff sum \|h[n]\| < inf; for a rational H(z) this holds iff the ROC contains the unit circle` |
| 415 | `fca9bf6d` | `Rule` | `Causal Stable Rational Systems` | `a causal rational H(z) is BIBO stable iff all poles satisfy \|p\| < 1 (poles strictly inside the unit circle)` |
| 416 | `31034316` | `Rule` | `Anti-Causal Stable Rational Systems` | `an anti-causal rational H(z) is stable iff all poles satisfy \|p\| > 1` |
| 417 | `2fdd0e4c` | `Rule` | `ROC of a Sum` | `ROC{a*x[n] + b*y[n]} contains ROC(x) intersect ROC(y); it can be larger when poles cancel (a*X(z) + b*Y(z) may have fewer poles)` |
| 418 | `16ea2a51` | `Rule` | `ROC of a Convolution` | `ROC{x * y} contains ROC(x) intersect ROC(y); pole-zero cancellation can enlarge it` |
| 419 | `fa5d6d9b` | `Rule` | `ROC of a Product x[n]*y[n]` | `contains r_1x*r_1y < \|z\| < r_2x*r_2y when both ROCs are annuli` |
| 420 | `a679433c` | `Rule` | `ROC of a Time Shift` | `unchanged except that z = 0 and z = inf may be added or removed` |
| 421 | `929804e9` | `Rule` | `ROC of a**n*x[n]` | `\|a\|*r_1 < \|z\| < \|a\|*r_2 (annulus scaled by \|a\|)` |
| 422 | `0e83fd1e` | `Rule` | `ROC of Time Reversal x[-n]` | `1/r_2 < \|z\| < 1/r_1` |
| 423 | `90549b8f` | `Rule` | `ROC of n*x[n] and of x[n]/n` | `the same annulus as for x[n] (differentiation and integration in z preserve the ROC)` |
| 424 | `ca49adb7` | `Rule` | `ROC of Accumulation sum_(k<=n) x[k]` | `contains ROC(x) intersect {\|z\| > 1}` |
| 425 | `c21e36e0` | `Rule` | `ROC of Upsampling x[n/L] (zero stuffing)` | `r_1**(1/L) < \|z\| < r_2**(1/L)` |
| 426 | `e108ed58` | `Rule` | `ROC of Downsampling x[M*n]` | `r_1**M < \|z\| < r_2**M` |
| 427 | `6bafbda6` | `Rule` | `ROC of Complex Conjugate x*[n]` | `the same as ROC(x)` |
| 428 | `83cd206b` | `Rule` | `Uniqueness Theorem` | `X(z) together with its ROC determines x[n] uniquely (Laurent coefficients of a function analytic in an annulus are unique); the same algebraic X(z) with different ROCs gives different sequences` |
| 429 | `160e68ec` | `Rule` | `Existence Condition (Exponential Order)` | `if \|x[n]\| <= M*R**n for n >= 0 then X_+(z) converges absolutely for \|z\| > R; sequences growing faster than any exponential (e.g. n!) have no ordinary z-transform` |
| 430 | `de9ace7e` | `Rule` | `Analyticity and Termwise Differentiation` | `X(z) is holomorphic in the interior of the ROC and may be differentiated term by term there` |
| 431 | `80cbdb3a` | `Rule` | `Pole at z = inf` | `X(z) has a pole of order m at z = inf iff x[n] = 0 for n < -m and x[-m] != 0 (non-causal advance terms z**m)` |
| 432 | `7180b761` | `Rule` | `Pole at z = 0` | `X(z) has a pole of order m at z = 0 iff x[n] = 0 for n > m and x[m] != 0 (delay terms z**(-m)); FIR sequences have only poles at z = 0 and z = inf` |
| 433 | `944a084d` | `Rule` | `Zeros and Poles Counting` | `a nonzero rational X(z) = K*z**(-k)*prod(1 - c_j*z**(-1))/prod(1 - d_j*z**(-1)) has equally many zeros and poles on the extended plane C union {inf}` |
| 434 | `6c023b59` | `Rule` | `Real Sequences` | `x[n] real <-> X(z*) = X*(z); poles and zeros occur in complex-conjugate pairs` |
| 435 | `dfb7b15d` | `Rule` | `Even Sequences` | `x[n] = x[-n] <-> X(z) = X(1/z); poles and zeros occur in reciprocal pairs (z_0, 1/z_0)` |
| 436 | `e023a3d4` | `Rule` | `Odd Sequences` | `x[n] = -x[-n] <-> X(1/z) = -X(z)` |
| 437 | `165cf254` | `Rule` | `Conjugate-Reversal Symmetry` | `x*[-n] <-> X*(1/z*), ROC 1/r_2 < \|z\| < 1/r_1` |
| 438 | `352126a3` | `Rule` | `Even and Odd Parts` | `Z{(x[n] + x[-n])/2} = (X(z) + X(1/z))/2 and Z{(x[n] - x[-n])/2} = (X(z) - X(1/z))/2 on the symmetric annulus` |
| 439 | `3ffffb5f` | `Rule` | `Real and Imaginary Part of a Sequence` | `Z{Re x[n]} = (X(z) + X*(z*))/2, Z{i*Im x[n]} = (X(z) - X*(z*))/2` |
| 440 | `02a6bfbc` | `Rule` | `Z-Transform in the Variable w = 1/z` | `X(z) = sum_n x[n]*w**n; for a causal sequence this is a power series in w and x[n] = (1/n!)*d**n X(1/w)/dw**n at w = 0` |
| 441 | `f6c50556` | `Rule` | `Inversion Integral (reference)` | `x[n] = (1/(2*pi*i))*oint_C X(z)*z**(n - 1) dz, C a positively oriented circle inside the ROC (see the inverse catalog for methods)` |
| 442 | `8a7d2582` | `Rule` | `Z-Transform Evaluated at z = 1 and z = -1` | `X(1) = sum_n x[n] and X(-1) = sum_n (-1)**n*x[n] whenever 1 and -1 lie in the ROC (or by Abel summation at the boundary)` |
| 443 | `044224ca` | `Rule` | `Sum of Even-Indexed and Odd-Indexed Terms` | `sum_k x[2k] = (X(1) + X(-1))/2 and sum_k x[2k + 1] = (X(1) - X(-1))/2 when both z = 1 and z = -1 lie in the ROC` |
| 444 | `97161ff2` | `Rule` | `Value at the Origin of the Unit Circle` | `x[0] = (1/(2*pi)) * integral(-pi..pi) X(e**(i*w)) dw when the unit circle lies in the ROC` |


#### P06.C02 Z-Transform Properties and Theorems (Extended)  (leaves 445..493, 49 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 445 | `844c47df` | `Rule` | `Time Delay (Unilateral, k = 1): Z_+{x[n - 1]}(z)` | `z**(-1)*X_+(z) + x[-1]` |
| 446 | `f4ab2a41` | `Rule` | `Time Delay (Unilateral, k = 2): Z_+{x[n - 2]}(z)` | `z**(-2)*X_+(z) + x[-2] + x[-1]*z**(-1)` |
| 447 | `ada6a8fa` | `Rule` | `Time Advance (Unilateral, k = 1): Z_+{x[n + 1]}(z)` | `z*X_+(z) - z*x[0]` |
| 448 | `8cf9cec4` | `Rule` | `Time Advance (Unilateral, k = 2): Z_+{x[n + 2]}(z)` | `z**2*X_+(z) - z**2*x[0] - z*x[1]` |
| 449 | `27733bcc` | `Rule` | `Delay of a Causal Sequence (Unilateral): x[n] = 0 for n < 0` | `Z_+{x[n - k]} = z**(-k)*X_+(z) for every k >= 0 (no initial-condition terms)` |
| 450 | `798c232b` | `Rule` | `Bilateral Time Advance: Z{x[n + k]}(z)` | `z**k*X(z), ROC unchanged except possibly z = 0 and z = inf` |
| 451 | `33a87780` | `Rule` | `Linearity With Differing ROC` | `ROC{a*x + b*y} contains the intersection of the ROCs and can be larger; example a**n*u[n] - a**n*u[n - 1] = delta[n]: z/(z - a) - a/(z - a) = 1, ROC enlarges from \|z\| > \|a\| to all z` |
| 452 | `1fcb7e8c` | `Rule` | `Scaling by Complex a**n (Frequency Rotation): Z{e**(i*w0*n)*x[n]}(z)` | `X(e**(-i*w0)*z) (rotation of the z-plane by w0)` |
| 453 | `0d7e8735` | `Rule` | `Modulation by cos(w0*n): Z{cos(w0*n)*x[n]}(z)` | `(X(e**(i*w0)*z) + X(e**(-i*w0)*z))/2` |
| 454 | `2fcdd0a1` | `Rule` | `Modulation by sin(w0*n): Z{sin(w0*n)*x[n]}(z)` | `(X(e**(-i*w0)*z) - X(e**(i*w0)*z))/(2*i)` |
| 455 | `7203cf81` | `Rule` | `Alternating Sign: Z{(-1)**n*x[n]}(z)` | `X(-z), ROC rotated by pi (same annulus)` |
| 456 | `26cbda64` | `Rule` | `Time Reversal Combined With Shift: Z{x[k - n]}(z)` | `z**(-k)*X(1/z), ROC 1/r_2 < \|z\| < 1/r_1` |
| 457 | `6e195562` | `Rule` | `Division by n (x[0] = 0 or index n >= 1): Z{x[n]/n}(z)` | `integral(z..inf) X(v)/v dv (path inside the ROC; Y(inf) = 0)` |
| 458 | `27669519` | `Rule` | `Division by n + k (causal x, k > 0): Z{x[n]/(n + k)}(z)` | `z**k * integral(z..inf) X(v)*v**(-k - 1) dv` |
| 459 | `19457bc2` | `Rule` | `Division by n + 1 (causal x): Z{x[n]/(n + 1)}(z)` | `z * integral(z..inf) X(v)*v**(-2) dv (example: x = u[n] gives z*ln(z/(z - 1)))` |
| 460 | `dbca3977` | `Rule` | `Second Falling Factorial: Z{n*(n - 1)*x[n]}(z)` | `z**2*X''(z) + 2*z*X'(z)` |
| 461 | `417f1d08` | `Rule` | `Falling Factorial Rule: Z{n*(n - 1)*...*(n - k + 1)*x[n]}(z)` | `w**k * d**k X(1/w)/dw**k evaluated at w = 1/z (k-th factorial-moment operator)` |
| 462 | `3679c69f` | `Rule` | `k-th Backward Difference: Z{nabla**k x[n]}(z)` | `(1 - z**(-1))**k * X(z)` |
| 463 | `570868bb` | `Rule` | `k-th Forward Difference (Unilateral): Z_+{Delta**k x[n]}(z)` | `(z - 1)**k * X_+(z) - z*sum_(j=0..k-1) (z - 1)**(k - 1 - j)*(Delta**j x)[0]` |
| 464 | `a219c946` | `Rule` | `Binomial Transform Rule` | `b[n] = sum_(k=0..n) C(n,k)*a[k] <-> B(w) = (1/(1 - w))*A(w/(1 - w)) for A(w) = sum a[n]*w**n, B(w) = sum b[n]*w**n, w = 1/z` |
| 465 | `b5e4dd08` | `Rule` | `Inverse Binomial Transform Rule` | `a[n] = sum_(k=0..n) (-1)**(n - k)*C(n,k)*b[k] <-> A(w) = (1/(1 + w))*B(w/(1 + w)), w = 1/z` |
| 466 | `19ee86e1` | `Rule` | `Correlation Theorem` | `r_xy[l] = sum_n x[n]*y*[n - l] <-> R_xy(z) = X(z)*Y*(1/z*), ROC contains ROC(x) intersect {z: 1/z* in ROC(y)}` |
| 467 | `e61bf80a` | `Rule` | `Autocorrelation Theorem` | `r_xx[l] = sum_n x[n]*x*[n - l] <-> R_xx(z) = X(z)*X*(1/z*); on \|z\| = 1: R_xx(e**(i*w)) = \|X(e**(i*w))\|**2 >= 0` |
| 468 | `31a89c4f` | `Rule` | `Parseval on the Unit Circle` | `sum_n \|x[n]\|**2 = (1/(2*pi)) * integral(-pi..pi) \|X(e**(i*w))\|**2 dw (x in l**2)` |
| 469 | `95291863` | `Rule` | `Generalized Parseval` | `sum_n x[n]*y*[n] = (1/(2*pi)) * integral(-pi..pi) X(e**(i*w))*Y*(e**(i*w)) dw` |
| 470 | `15413480` | `Rule` | `Complex Convolution on the Unit Circle: Z{x[n]*y[n]} at z = e**(i*w)` | `(1/(2*pi)) * integral(-pi..pi) X(e**(i*theta))*Y(e**(i*(w - theta))) dtheta (periodic convolution of DTFTs)` |
| 471 | `b927c64d` | `Rule` | `Upsampling (Zero Stuffing, Expander)` | `x_up[n] = x[n/L] if L divides n else 0 <-> X(z**L)` |
| 472 | `72c19855` | `Rule` | `Downsampling (Decimator)` | `y[n] = x[M*n] <-> Y(z) = (1/M)*sum_(k=0..M-1) X(e**(-i*2*pi*k/M)*z**(1/M))` |
| 473 | `39bb844c` | `Rule` | `Downsampling After Upsampling: (down M)(up M) = identity: x[n]` | `x_up[M*n] = x[n]` |
| 474 | `0e4eccc9` | `Rule` | `Zero-Order-Hold Interpolation by L` | `x_zoh[n] = x[floor(n/L)] <-> X(z**L)*(1 - z**(-L))/(1 - z**(-1))` |
| 475 | `13c6b065` | `Rule` | `Linear Interpolation by L (triangular kernel of width 2L - 1)` | `<-> X(z**L)*(1/L)*(1 - z**L)*(1 - z**(-L))/((1 - z)*(1 - z**(-1))) (non-causal, advance by L - 1)` |
| 476 | `2a0d565c` | `Rule` | `Even and Odd Polyphase Components` | `x[n] = x_e + x_o, X(z) = X_0(z**2) + z**(-1)*X_1(z**2), X_0 = Z{x[2n]}, X_1 = Z{x[2n + 1]}` |
| 477 | `c74c7673` | `Rule` | `M-Component Polyphase` | `X(z) = sum_(k=0..M-1) z**(-k)*X_k(z**M), X_k(z) = Z{x[M*n + k]}` |
| 478 | `22826b96` | `Rule` | `Roots-of-Unity Filter` | `sum_(k=0..M-1) X(W**k*z) = M * sum_n x[M*n]*z**(-M*n), W = e**(-i*2*pi/M) (selects every M-th sample)` |
| 479 | `0fa229db` | `Rule` | `Time Expansion With Offset: Z{x[n/L - m]}` | `z**(-L*m)*X(z**L)` |
| 480 | `c780cf5a` | `Rule` | `Initial Value Theorem Higher Orders (causal)` | `x[1] = lim_(z->inf) z*(X(z) - x[0]), x[k] = lim_(z->inf) z**k*(X(z) - sum_(m=0..k-1) x[m]*z**(-m))` |
| 481 | `e9075351` | `Rule` | `Initial Value Theorem for Right-Sided With Advance: x[n] = 0 for n < -m` | `x[-m] = lim_(z->inf) z**(-m)*X(z)` |
| 482 | `8fbcd7ae` | `Rule` | `Final Value Theorem Conditions` | `lim_(n->inf) x[n] exists (finite) iff (1 - z**(-1))*X(z) has all poles strictly inside the unit circle; then the limit is lim_(z->1) (1 - z**(-1))*X(z)` |
| 483 | `ef89563e` | `Rule` | `Final Value Theorem Counterexample` | `x[n] = (-1)**n*u[n], (1 - z**(-1))*z/(z + 1) = (z - 1)/(z + 1) has a pole on \|z\| = 1 so the theorem does not apply (x[n] has no limit even though the formula returns 0)` |
| 484 | `1018133a` | `Rule` | `Final Value of a Step Response: s[n]` | `H(1) as n -> inf for a causal stable rational H(z) (DC gain)` |
| 485 | `2a1fe9ba` | `Rule` | `Abel Limit Theorem` | `if sum x[n] converges then sum_n x[n] = lim_(r->1-) sum x[n]*r**n, i.e. X(1) = lim_(z->1+) X(z) along real z > 1` |
| 486 | `0615c214` | `Rule` | `Tauberian Direction (Karamata): if x[n] >= 0 and X(z) ~ 1/(1 - z**(-1)) as z` | `1+ (real), then sum_(k<=n) x[k] ~ n as n -> inf` |
| 487 | `cc92c952` | `Rule` | `Z-Transform of Product With a Polynomial Sequence: Z{p(n)*x[n]}(z)` | `p(-z*d/dz) X(z) for every polynomial p` |
| 488 | `6f8bb70b` | `Rule` | `Accumulation Dual (Division by 1 - z**(-1)): Z{sum_(k=-inf..n) x[k]}(z)` | `X(z)/(1 - z**(-1)), ROC contains ROC(x) intersect {\|z\| > 1}` |
| 489 | `104a222f` | `Rule` | `Summation of Series via Z-Transform` | `sum_(k=0..n) k*a**k = Z**(-1){a*z**2/((z - a)**2*(z - 1))}, ROC \|z\| > max(1, \|a\|)` |
| 490 | `8904fe9c` | `Rule` | `Z-Transform of Convolution Powers: Z{x*x*...*x (m factors)}(z)` | `X(z)**m, ROC contains ROC(x)` |
| 491 | `ede68c5a` | `Rule` | `Z-Transform of Autoconvolution Inverse (Sequence Inverse)` | `the sequence x**(-1) with (x * x**(-1))[n] = delta[n] has transform 1/X(z) on a region where X(z) != 0; it exists as causal sequence iff x[0] != 0 (for causal x)` |
| 492 | `b1c27453` | `Rule` | `Z-Transform Is Analytic in Parameter` | `for x[n] = f(n; theta) smooth in theta and uniformly dominated, d/dtheta X(z; theta) = Z{d f/d theta}(z)` |
| 493 | `97583290` | `Rule` | `Hankel and Toeplitz Link` | `the Toeplitz matrix T with entries T_(jk) = x[j - k] has symbol X(e**(i*w)) (Z-transform on \|z\| = 1); the Hankel matrix H_(jk) = x[j + k + 1] has finite rank r iff the causal part of X(z) is rational of degree r (Kronecker theorem)` |


#### P06.C03 Z-Transform Relations to Laplace, DTFT, DFT, Generating Functions and Other Transforms  (leaves 494..518, 25 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 494 | `30e93ebe` | `Rule` | `Laplace Transform of the Sampled Signal: x_s(t) = sum_n x_c(n*T)*delta(t - n*T)` | `L{x_s}(s) = sum_n x_c(n*T)*e**(-s*n*T) = X(z) at z = e**(s*T)` |
| 495 | `8fb6be1c` | `Rule` | `Poisson Summation Link (Aliasing)` | `X(e**(s*T)) = (1/T)*sum_(k=-inf..inf) X_c(s - i*2*pi*k/T) (impulse sampling; the n = 0 sample is weighted x_c(0)/2 at a jump discontinuity)` |
| 496 | `c80211a9` | `Rule` | `s-Plane to z-Plane Map` | `z = e**(s*T) maps the left half-plane Re(s) < 0 to the unit disc \|z\| < 1, the axis Re(s) = 0 to \|z\| = 1, the right half-plane to \|z\| > 1; the map is 2*pi*i/T-periodic in s, so every horizontal strip of height 2*pi/T covers the z-plane once` |
| 497 | `387d76ea` | `Rule` | `Pole Mapping Under Sampling` | `a continuous pole p of H_c(s) maps to the discrete pole e**(p*T) (impulse invariance, step invariance, matched-Z)` |
| 498 | `813dc355` | `Rule` | `Constant Damping and Frequency Loci` | `poles z = e**(-zeta*w_n*T)*e**(+-i*w_n*T*sqrt(1 - zeta**2)): constant zeta gives logarithmic spirals, constant w_n gives curves in the unit disc; time constant tau gives \|z\| = e**(-T/tau)` |
| 499 | `380fbf54` | `Rule` | `DTFT as Z-Transform on the Unit Circle` | `X(e**(i*w)) = sum_n x[n]*e**(-i*w*n), 2*pi-periodic in w, defined (absolutely) when the unit circle lies in the ROC` |
| 500 | `b7483de9` | `Rule` | `DTFT of Non-Summable Sequences (Distributions): u[n]` | `1/(1 - e**(-i*w)) + pi*sum_k delta(w - 2*pi*k); 1 -> 2*pi*sum_k delta(w - 2*pi*k); e**(i*w0*n) -> 2*pi*sum_k delta(w - w0 - 2*pi*k) (no ordinary z-transform ROC, defined only as distributions on \|z\| = 1)` |
| 501 | `b917e2f1` | `Rule` | `Inverse DTFT` | `x[n] = (1/(2*pi)) * integral(-pi..pi) X(e**(i*w))*e**(i*w*n) dw` |
| 502 | `e2c7323f` | `Rule` | `DFT as Samples of the Z-Transform` | `for x[n] supported on 0 <= n <= N - 1, X[k] = X(z)\|_(z = e**(i*2*pi*k/N)), k = 0..N-1 (N equally spaced points on the unit circle)` |
| 503 | `b072e64c` | `Rule` | `DFT of Samples on a Circle of Radius r` | `X(r*e**(i*2*pi*k/N)) = DFT{x[n]*r**(-n)}[k]; r < 1 or r > 1 can be used for sequences not absolutely summable on the unit circle` |
| 504 | `563dc050` | `Rule` | `Frequency Sampling and Time Aliasing` | `sampling X(e**(i*w)) at w_k = 2*pi*k/N yields the DFT of the N-periodic summation x_N[n] = sum_(m=-inf..inf) x[n + m*N]` |
| 505 | `ca73502b` | `Rule` | `Reconstruction of X(z) From Its DFT (Finite x)` | `X(z) = ((1 - z**(-N))/N) * sum_(k=0..N-1) X[k]/(1 - e**(i*2*pi*k/N)*z**(-1)) (frequency-sampling interpolation)` |
| 506 | `67e63d29` | `Rule` | `Generating Function Dictionary` | `ordinary generating function A(t) = sum_(n>=0) a_n*t**n <-> Z_+{a}(z) = A(1/z); the ROC \|z\| > R corresponds to the disc of convergence \|t\| < 1/R` |
| 507 | `52494d18` | `Rule` | `Exponential Generating Function Link` | `E(t) = sum_(n>=0) a_n*t**n/n! gives Z_+{a_n/n!}(z) = E(1/z) and the Borel/Laplace relation A(t) = integral(0..inf) e**(-u)*E(t*u) du (formal, when convergent)` |
| 508 | `b8360fb2` | `Rule` | `Fourier Series Link` | `a 2*pi-periodic function F(theta) = sum_n c_n*e**(i*n*theta) is the Z-transform sum_n c_n*z**(-n) on z = e**(-i*theta); Fourier coefficients are the sequence values c_n = x[n]` |
| 509 | `3e9a9b0b` | `Rule` | `Laurent Series Link` | `x[n] = coefficient of z**(-n) of the Laurent expansion of X(z) in the annulus of convergence (Cauchy integral formula for Laurent coefficients)` |
| 510 | `86c5b399` | `Rule` | `Taylor Series Link (Causal Sequences)` | `X(1/w) = sum_(n>=0) x[n]*w**n is the Taylor series at w = 0; x[n] = X(1/w)^(n)(0)/n!; the radius of convergence in w is 1/R_c` |
| 511 | `099a39ba` | `Rule` | `Mellin Transform Link (Ramanujan Master Theorem)` | `if f(t) = sum_(k>=0) phi(k)*(-t)**k/k! then integral(0..inf) t**(s - 1)*f(t) dt = Gamma(s)*phi(-s) under growth conditions (reads coefficients of a power series as a Mellin transform)` |
| 512 | `711a8fee` | `Rule` | `Mellin Convolution and Hadamard Product` | `the Hadamard (termwise) product of power series corresponds to (1/(2*pi*i))*oint A(t/v)*B(v) dv/v, i.e. the z-domain complex convolution of x[n]*y[n]` |
| 513 | `793e28da` | `Rule` | `Z-Transform as Laplace-Stieltjes Transform` | `X(e**s) = integral(0..inf) e**(-s*t) dF(t) with F(t) = sum_(n<=t) x[n] (a purely atomic measure on the integers)` |
| 514 | `fe614d6f` | `Rule` | `Laplace Transform of the Piecewise-Constant (Zero-Order-Hold) Signal: x_h(t) = x[floor(t/T)]` | `L{x_h}(s) = ((1 - e**(-s*T))/s)*X(e**(s*T))` |
| 515 | `b8c5b24e` | `Rule` | `Laplace Transform of the Linearly Interpolated Signal (First-Order Hold, Non-Causal)` | `L(s) = ((1 - e**(-s*T))**2/(T*s**2))*e**(s*T)*X(e**(s*T))` |
| 516 | `8fd0612b` | `Rule` | `Hilbert Transform Pair for Causal Sequences` | `for x[n] real and causal with X(e**(i*w)) = X_R(w) + i*X_I(w): x[n] = 2*x_e[n]*u[n] - x_e[0]*delta[n] and X_I is the (discrete) Hilbert transform of X_R (discrete Kramers-Kronig)` |
| 517 | `70e777b4` | `Rule` | `Z-Transform and Dirichlet Series` | `sum_(n>=1) x[n]*n**(-s) is the Dirichlet series and sum_(n>=1) x[n]*e**(-t*n) is the Laplace-Stieltjes form of the same atomic measure (x[n] = 1 gives zeta(s) and 1/(e**t - 1))` |
| 518 | `b1c85b0b` | `Rule` | `Z-Transform and Newton Series` | `sequences x[n] = sum_(k>=0) c_k*C(n,k) (Newton series, c_k = Delta**k x[0]) have X_+(z) = sum_k c_k*z/(z - 1)**(k + 1), ROC \|z\| > 1 for polynomial case` |


#### P06.C04 Extended Z-Transform Pair Tables (each pair states its ROC)  (leaves 519..738, 220 leaves)

| ord | key | kind | expression | z-transform X(z) and ROC |
|---:|:---|:---|:---|:---|
| | | | **Shifted, reflected and windowed steps and impulses** | |
| 519 | `4e18dacc` | `Row` | `u[n - k] (k >= 0, shown for k = 3)` | `z**(-3)/(1 - z**(-1)) = z**(-2)/(z - 1), ROC: \|z\| > 1` |
| 520 | `95f5ed22` | `Row` | `u[n + k] (k > 0, shown for k = 2)` | `z**2/(1 - z**(-1)) = z**3/(z - 1), ROC: \|z\| > 1 (two-sided support n >= -2, so z = inf excluded)` |
| 521 | `9f3fe239` | `Row` | `u[-n] (reflected step, n <= 0)` | `1/(1 - z), ROC: \|z\| < 1` |
| 522 | `6bc82923` | `Row` | `u[-n - 1] (n <= -1)` | `z/(1 - z) = -1/(1 - z**(-1)), ROC: \|z\| < 1` |
| 523 | `151b9c49` | `Row` | `u[n - N1] - u[n - N2] (0 <= N1 < N2, shown N1 = 2, N2 = 7)` | `(z**(-2) - z**(-7))/(1 - z**(-1)), ROC: z != 0 (finite duration)` |
| 524 | `a6293e4d` | `Row` | `delta[n - k] + delta[n + k] (shown k = 3)` | `z**3 + z**(-3), ROC: 0 < \|z\| < inf` |
| 525 | `6782242c` | `Row` | `delta[n] - delta[n - 1] (first difference of impulse)` | `1 - z**(-1), ROC: \|z\| > 0` |
| 526 | `f10ce255` | `Row` | `x[n] = 1 for \|n\| <= M (symmetric rectangle, shown M = 3)` | `z**3*(1 - z**(-7))/(1 - z**(-1)) = z**3 + z**2 + z + 1 + z**(-1) + z**(-2) + z**(-3), ROC: 0 < \|z\| < inf` |
| 527 | `ecec4787` | `Row` | `1 - \|n\|/N for \|n\| <= N (Bartlett/triangular, shown N = 4)` | `(1/4)*(1 - z**4)*(1 - z**(-4))/((1 - z)*(1 - z**(-1))), ROC: 0 < \|z\| < inf` |
| 528 | `0802b679` | `Row` | `x[n] = n for 0 <= n <= N-1 (shown N = 5)` | `z**(-1)*(1 - 5*z**(-4) + 4*z**(-5))/(1 - z**(-1))**2, ROC: z != 0 (finite duration)` |
| 529 | `4c920fa9` | `Row` | `x[n] = a**n for 0 <= n <= N-1 (shown a = 0.6, N = 6)` | `(1 - 0.6**6*z**(-6))/(1 - 0.6*z**(-1)), ROC: z != 0 (finite duration)` |
| 530 | `d697f4ec` | `Row` | `(-1)**n * (u[n] - u[n - N]) (alternating pulse, shown N = 4)` | `(1 - z**(-4))/(1 + z**(-1)), ROC: z != 0` |
| 531 | `03d7f04a` | `Row` | `u[n] - 2*u[n - 1] + u[n - 2] (second difference of step) = delta[n] - delta[n - 1]` | `1 - z**(-1), ROC: \|z\| > 0` |
| | | | **Powers, polynomial sequences and binomial coefficients** | |
| 532 | `5bbf4015` | `Row` | `(n + 1) * u[n]` | `z**2/(z - 1)**2 = 1/(1 - z**(-1))**2, ROC: \|z\| > 1` |
| 533 | `97f1f19d` | `Row` | `n**3 * u[n]` | `z*(z**2 + 4*z + 1)/(z - 1)**4, ROC: \|z\| > 1` |
| 534 | `fb550a0a` | `Row` | `n**4 * u[n]` | `z*(z**3 + 11*z**2 + 11*z + 1)/(z - 1)**5, ROC: \|z\| > 1` |
| 535 | `468c3b93` | `Row` | `n**5 * u[n]` | `z*(z**4 + 26*z**3 + 66*z**2 + 26*z + 1)/(z - 1)**6, ROC: \|z\| > 1` |
| 536 | `e1a5016c` | `Row` | `n**k * u[n] (Eulerian form, k >= 1; A(k,j) Eulerian numbers, shown k = 6)` | `z*(z**5 + 57*z**4 + 302*z**3 + 302*z**2 + 57*z + 1)/(z - 1)**7 = sum_(j=0..k-1) A(k,j)*z**(j+1)/(z - 1)**(k+1), ROC: \|z\| > 1` |
| 537 | `734edb54` | `Row` | `C(n, k) * u[n] (k = 2: n(n-1)/2)` | `z/(z - 1)**3 = z**(-2)/(1 - z**(-1))**3, ROC: \|z\| > 1` |
| 538 | `5a443a76` | `Row` | `C(n, k) * u[n] (general k >= 0)` | `z/(z - 1)**(k + 1) = z**(-k)/(1 - z**(-1))**(k + 1) (shown k = 3), ROC: \|z\| > 1` |
| 539 | `8b59b7fc` | `Row` | `C(n + 1, 2) * u[n] = n(n + 1)/2 * u[n] (triangular numbers)` | `z**2/(z - 1)**3, ROC: \|z\| > 1` |
| 540 | `e3717d28` | `Row` | `C(n + 3, 3) * u[n] (tetrahedral numbers)` | `z**4/(z - 1)**4 = 1/(1 - z**(-1))**4, ROC: \|z\| > 1` |
| 541 | `1b0d6228` | `Row` | `n(n + 1)(2n + 1)/6 * u[n] (sum of squares 0..n)` | `z**2*(z + 1)/(z - 1)**4, ROC: \|z\| > 1` |
| 542 | `34d0c020` | `Row` | `(n(n + 1)/2)**2 * u[n] (sum of cubes 0..n)` | `z**2*(z**2 + 4*z + 1)/(z - 1)**5, ROC: \|z\| > 1` |
| 543 | `3fae7ae5` | `Row` | `(2n + 1) * u[n] (odd numbers)` | `z*(z + 1)/(z - 1)**2, ROC: \|z\| > 1` |
| 544 | `fa48ebda` | `Row` | `(n - 1) * u[n - 1] (delayed ramp)` | `1/(z - 1)**2, ROC: \|z\| > 1` |
| 545 | `b82197cf` | `Row` | `n(n - 1)(n - 2) * u[n]` | `6*z/(z - 1)**4, ROC: \|z\| > 1` |
| 546 | `eef05113` | `Row` | `C(n, k) * a**(n - k) * u[n] (shown k = 2, a = 0.6)` | `z/(z - a)**3 = z**(-2)/(1 - a*z**(-1))**3, ROC: \|z\| > \|a\|` |
| 547 | `fe729003` | `Row` | `(-1)**n * n**2 * u[n]` | `-z*(z - 1)/(z + 1)**3, ROC: \|z\| > 1` |
| 548 | `4bf2b766` | `Row` | `Newton basis expansion: p(n) = 3 + 2n + C(n,2) shown for n**2/2 + 3n/2 + 3` | `3*z/(z - 1) + 2*z/(z - 1)**2 + z/(z - 1)**3, ROC: \|z\| > 1` |
| 549 | `46f55427` | `Row` | `x[n] = 2**n * u[n]` | `z/(z - 2), ROC: \|z\| > 2` |
| 550 | `66cc1cb4` | `Row` | `x[n] = (1/2)**n * u[n]` | `z/(z - 1/2) = 1/(1 - 0.5*z**(-1)), ROC: \|z\| > 1/2` |
| 551 | `e8cb5013` | `Row` | `x[n] = (-1/2)**n * u[n]` | `z/(z + 1/2), ROC: \|z\| > 1/2` |
| 552 | `5069bc3c` | `Row` | `x[n] = 3**n * u[n]` | `z/(z - 3), ROC: \|z\| > 3` |
| | | | **Exponential, binomial and shifted-exponential variants** | |
| 553 | `c5a47c14` | `Row` | `a**(n - 1) * u[n - 1]` | `1/(z - a) = z**(-1)/(1 - a*z**(-1)), ROC: \|z\| > \|a\|` |
| 554 | `7612995f` | `Row` | `a**n * u[n - 1]` | `a/(z - a), ROC: \|z\| > \|a\|` |
| 555 | `b562c940` | `Row` | `a**(n + 1) * u[n]` | `a*z/(z - a), ROC: \|z\| > \|a\|` |
| 556 | `66be7fd1` | `Row` | `a**(n - k) * u[n - k] (shown k = 3)` | `z**(-3)*z/(z - a) = z**(-2)/(z - a), ROC: \|z\| > \|a\|` |
| 557 | `01383456` | `Row` | `n * a**(n - 1) * u[n]` | `z/(z - a)**2, ROC: \|z\| > \|a\|` |
| 558 | `5d276496` | `Row` | `(n + 1) * a**n * u[n]` | `z**2/(z - a)**2 = 1/(1 - a*z**(-1))**2, ROC: \|z\| > \|a\|` |
| 559 | `788e7f0d` | `Row` | `(n + 1)(n + 2)/2 * a**n * u[n]` | `z**3/(z - a)**3 = 1/(1 - a*z**(-1))**3, ROC: \|z\| > \|a\|` |
| 560 | `6f57378c` | `Row` | `C(n + k, k) * a**n * u[n] (shown k = 4)` | `z**5/(z - a)**5 = 1/(1 - a*z**(-1))**5, ROC: \|z\| > \|a\|` |
| 561 | `160e8995` | `Row` | `n**2 * a**n * u[n]` | `a*z*(z + a)/(z - a)**3, ROC: \|z\| > \|a\|` |
| 562 | `1535760e` | `Row` | `n**3 * a**n * u[n]` | `a*z*(z**2 + 4*a*z + a**2)/(z - a)**4, ROC: \|z\| > \|a\|` |
| 563 | `ed1b7d67` | `Row` | `n**4 * a**n * u[n]` | `a*z*(z**3 + 11*a*z**2 + 11*a**2*z + a**3)/(z - a)**5, ROC: \|z\| > \|a\|` |
| 564 | `87375ddf` | `Row` | `(a**(n+1) - b**(n+1))/(a - b) * u[n] (a != b)` | `z**2/((z - a)*(z - b)) = 1/((1 - a*z**(-1))*(1 - b*z**(-1))), ROC: \|z\| > max(\|a\|, \|b\|)` |
| 565 | `4667644f` | `Row` | `(n + 1)*a**n * u[n] = limit b -> a of the previous entry` | `z**2/(z - a)**2, ROC: \|z\| > \|a\|` |
| 566 | `8f457b8d` | `Row` | `a**n * u[n] + b**n * u[n] (sum of two causal exponentials)` | `z*(2*z - a - b)/((z - a)*(z - b)), ROC: \|z\| > max(\|a\|, \|b\|)` |
| 567 | `0613e6b4` | `Row` | `a**n * u[-n] (n <= 0)` | `a/(a - z) = 1/(1 - z/a), ROC: \|z\| < \|a\|` |
| 568 | `9a59f679` | `Row` | `(1/a)**n * u[n] = a**(-n) * u[n] (a != 0)` | `z/(z - 1/a), ROC: \|z\| > 1/\|a\|` |
| 569 | `4f4f74f8` | `Row` | `a**n * u[n] + b**n * u[-n - 1] (\|a\| < \|b\|, two-sided; shown a = 0.6, b = -0.8)` | `z*(a - b)/((z - a)*(z - b)) = z*1.4/((z - 0.6)*(z + 0.8)), ROC: \|a\| < \|z\| < \|b\|, i.e. 0.6 < \|z\| < 0.8` |
| | | | **Sinusoids, damped sinusoids and hyperbolic sequences (extended)** | |
| 570 | `f67dec51` | `Row` | `cos(w0*n + phi) * u[n]` | `z*(z*cos(phi) - cos(w0 - phi))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1` |
| 571 | `c7815916` | `Row` | `sin(w0*n + phi) * u[n]` | `z*(z*sin(phi) + sin(w0 - phi))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1` |
| 572 | `f8809578` | `Row` | `e**(i*w0*n) * u[n] (complex exponential)` | `z/(z - e**(i*w0)) = 1/(1 - e**(i*w0)*z**(-1)), ROC: \|z\| > 1` |
| 573 | `462316de` | `Row` | `cos(w0*n) * u[n] (standard form in z)` | `z*(z - cos(w0))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1` |
| 574 | `fc42cd33` | `Row` | `sin(w0*n) * u[n] (standard form in z)` | `z*sin(w0)/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1` |
| 575 | `522a84fa` | `Row` | `cos(w0*n + phi) * u[n] at phi = pi/2 (equals -sin(w0*n)*u[n])` | `-z*sin(w0)/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1` |
| 576 | `48b105b3` | `Row` | `cos(pi*n/3) * u[n]` | `z*(z - 1/2)/(z**2 - z + 1), ROC: \|z\| > 1` |
| 577 | `41eb1780` | `Row` | `sin(pi*n/3) * u[n]` | `(sqrt(3)/2)*z/(z**2 - z + 1), ROC: \|z\| > 1` |
| 578 | `7965a6de` | `Row` | `cos(pi*n/4) * u[n]` | `z*(z - sqrt(2)/2)/(z**2 - sqrt(2)*z + 1), ROC: \|z\| > 1` |
| 579 | `992bf9b9` | `Row` | `sin(pi*n/4) * u[n]` | `(sqrt(2)/2)*z/(z**2 - sqrt(2)*z + 1), ROC: \|z\| > 1` |
| 580 | `f1551b78` | `Row` | `cos(pi*n/6) * u[n]` | `z*(z - sqrt(3)/2)/(z**2 - sqrt(3)*z + 1), ROC: \|z\| > 1` |
| 581 | `178f9cbb` | `Row` | `sin(pi*n/6) * u[n]` | `(1/2)*z/(z**2 - sqrt(3)*z + 1), ROC: \|z\| > 1` |
| 582 | `7d824d1f` | `Row` | `cos(2*pi*n/3) * u[n]` | `z*(z + 1/2)/(z**2 + z + 1), ROC: \|z\| > 1` |
| 583 | `4cd22498` | `Row` | `sin(2*pi*n/3) * u[n]` | `(sqrt(3)/2)*z/(z**2 + z + 1), ROC: \|z\| > 1` |
| 584 | `e7d53603` | `Row` | `cos(w0*n)**2 * u[n]` | `z/(2*(z - 1)) + z*(z - cos(2*w0))/(2*(z**2 - 2*cos(2*w0)*z + 1)), ROC: \|z\| > 1` |
| 585 | `23239f0e` | `Row` | `sin(w0*n)**2 * u[n]` | `z/(2*(z - 1)) - z*(z - cos(2*w0))/(2*(z**2 - 2*cos(2*w0)*z + 1)), ROC: \|z\| > 1` |
| 586 | `a4092d90` | `Row` | `sin(w0*n)*cos(w1*n) * u[n] (w1 = 0.5, product-to-sum)` | `(1/2)*[Z{sin((w0 + w1)*n)u[n]} + Z{sin((w0 - w1)*n)u[n]}], ROC: \|z\| > 1` |
| 587 | `887bcb75` | `Row` | `n*cos(w0*n) * u[n]` | `z*(cos(w0)*z**2 - 2*z + cos(w0))/(z**2 - 2*cos(w0)*z + 1)**2, ROC: \|z\| > 1` |
| 588 | `403f978a` | `Row` | `n*sin(w0*n) * u[n]` | `sin(w0)*z*(z**2 - 1)/(z**2 - 2*cos(w0)*z + 1)**2, ROC: \|z\| > 1` |
| 589 | `837fd0f2` | `Row` | `r**n * cos(w0*n) * u[n] (standard form in z)` | `z*(z - r*cos(w0))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r` |
| 590 | `833c80a7` | `Row` | `r**n * sin(w0*n) * u[n] (standard form in z)` | `r*sin(w0)*z/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r` |
| 591 | `1d95053d` | `Row` | `r**n * cos(w0*n + phi) * u[n]` | `z*(z*cos(phi) - r*cos(w0 - phi))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r` |
| 592 | `11d783d2` | `Row` | `r**n * sin(w0*n + phi) * u[n]` | `z*(z*sin(phi) + r*sin(w0 - phi))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r` |
| 593 | `59866ff1` | `Row` | `n*r**n*cos(w0*n) * u[n]` | `(1/2)*[p*z/(z - p)**2 + conj(p)*z/(z - conj(p))**2] with p = r*e**(i*w0), ROC: \|z\| > r` |
| 594 | `a47a5a36` | `Row` | `n*r**n*sin(w0*n) * u[n]` | `(1/(2*i))*[p*z/(z - p)**2 - conj(p)*z/(z - conj(p))**2] with p = r*e**(i*w0), ROC: \|z\| > r` |
| 595 | `0f02a0d9` | `Row` | `cosh(b*n) * u[n] (b real)` | `z*(z - cosh(b))/(z**2 - 2*cosh(b)*z + 1), ROC: \|z\| > e**(\|b\|)` |
| 596 | `8d543594` | `Row` | `sinh(b*n) * u[n] (b real)` | `sinh(b)*z/(z**2 - 2*cosh(b)*z + 1), ROC: \|z\| > e**(\|b\|)` |
| 597 | `3b226849` | `Row` | `a**n * cosh(b*n) * u[n]` | `z*(z - a*cosh(b))/(z**2 - 2*a*cosh(b)*z + a**2), ROC: \|z\| > \|a\|*e**(\|b\|)` |
| 598 | `3d8bfab6` | `Row` | `a**n * sinh(b*n) * u[n]` | `a*sinh(b)*z/(z**2 - 2*a*cosh(b)*z + a**2), ROC: \|z\| > \|a\|*e**(\|b\|)` |
| 599 | `756f5adb` | `Row` | `(a**n + b**n)/2 * u[n] = even-weighted exponentials` | `z*(2*z - a - b)/(2*(z - a)*(z - b)), ROC: \|z\| > max(\|a\|, \|b\|)` |
| 600 | `cabb6a46` | `Row` | `cos(w0*n) * (-1)**n * u[n] = cos((w0 + pi)*n) * u[n]` | `z*(z + cos(w0))/(z**2 + 2*cos(w0)*z + 1), ROC: \|z\| > 1` |
| 601 | `9d87c9da` | `Row` | `-r**n * cos(w0*n) * u[-n - 1] (anti-causal)` | `z*(z - r*cos(w0))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| < r` |
| 602 | `fe226955` | `Row` | `-r**n * sin(w0*n) * u[-n - 1] (anti-causal)` | `r*sin(w0)*z/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| < r` |
| 603 | `6a0032d5` | `Row` | `-sin(w0*n) * u[-n - 1] (anti-causal sinusoid)` | `sin(w0)*z/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| < 1` |
| 604 | `686215ec` | `Row` | `-cos(w0*n) * u[-n - 1] (anti-causal cosinusoid)` | `z*(z - cos(w0))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| < 1` |
| | | | **Two-sided and anti-causal counterparts with their ROC** | |
| 605 | `4803e7a8` | `Row` | `-n*a**n * u[-n - 1] (anti-causal ramp-exponential)` | `a*z/(z - a)**2, ROC: \|z\| < \|a\|` |
| 606 | `665ecb50` | `Row` | `-(n + 1)*a**n * u[-n - 1] (anti-causal, double pole)` | `z**2/(z - a)**2, ROC: \|z\| < \|a\|` |
| 607 | `749965c7` | `Row` | `-C(n + 2, 2)*a**n * u[-n - 3] (anti-causal, triple pole)` | `z**3/(z - a)**3, ROC: \|z\| < \|a\|` |
| 608 | `9a110f05` | `Row` | `-n * u[-n - 1] (anti-causal ramp)` | `z/(z - 1)**2, ROC: \|z\| < 1` |
| 609 | `cee76856` | `Row` | `-n**2 * u[-n - 1]` | `z*(z + 1)/(z - 1)**3, ROC: \|z\| < 1` |
| 610 | `bad88b10` | `Row` | `-(a**n - b**n)/(a - b) * u[-n - 1] (anti-causal, \|z\| < min(\|a\|,\|b\|))` | `z/((z - a)*(z - b)), ROC: \|z\| < min(\|a\|, \|b\|)` |
| 611 | `a4a35bda` | `Row` | `x[n] = a**n for n >= 0 and 0 for n < 0 reflected: a**(-n) * u[-n]` | `1/(1 - a*z) = (1/a)/((1/a) - z), ROC: \|z\| < 1/\|a\| (requires \|a\| < 1 for the unit circle to lie inside)` |
| 612 | `99891903` | `Row` | `a**\|n\| (two-sided, \|a\| < 1), alternate form` | `1/(1 - a*z**(-1)) + a*z/(1 - a*z), ROC: \|a\| < \|z\| < 1/\|a\|` |
| 613 | `0209ca58` | `Row` | `b**\|n\| * cos(w0*n) (two-sided, \|b\| < 1)` | `C(z) + C(1/z) - 1 with C(z) = (1 - b*cos(w0)*z**(-1))/(1 - 2*b*cos(w0)*z**(-1) + b**2*z**(-2)), ROC: \|b\| < \|z\| < 1/\|b\|` |
| 614 | `2220014b` | `Row` | `Two-sided sequence: (1/2)**n for n >= 0 and 2**n for n < 0, i.e. 2**(-\|n\|)` | `-(3/2)*z/((z - 1/2)*(z - 2)), ROC: 1/2 < \|z\| < 2` |
| | | | **Special integer sequences: Fibonacci family, Catalan family, partitions, divisors, Stirling numbers** | |
| 615 | `0e90d49c` | `Row` | `F_(n+1) * u[n] (shifted Fibonacci)` | `z**2/(z**2 - z - 1), ROC: \|z\| > (1 + sqrt(5))/2` |
| 616 | `989d60f3` | `Row` | `F_(n-1) * u[n - 1] (delayed Fibonacci)` | `1/(z**2 - z - 1) = z**(-1) * Z{F_n u[n]}, ROC: \|z\| > (1 + sqrt(5))/2` |
| 617 | `bef9ac52` | `Row` | `L_n * u[n] (Lucas numbers, L_0 = 2, L_1 = 1)` | `z*(2*z - 1)/(z**2 - z - 1), ROC: \|z\| > (1 + sqrt(5))/2` |
| 618 | `1c32c9ac` | `Row` | `P_n * u[n] (Pell numbers 0, 1, 2, 5, 12, ...)` | `z/(z**2 - 2*z - 1), ROC: \|z\| > 1 + sqrt(2)` |
| 619 | `bf404bd3` | `Row` | `J_n = (2**n - (-1)**n)/3 * u[n] (Jacobsthal numbers)` | `z/((z - 2)*(z + 1)) = z/(z**2 - z - 2), ROC: \|z\| > 2` |
| 620 | `5f83b827` | `Row` | `T_n * u[n] (Tribonacci 0, 0, 1, 1, 2, 4, 7, ...)` | `z/(z**3 - z**2 - z - 1), ROC: \|z\| > 1.8392867552 (real root of z**3 = z**2 + z + 1)` |
| 621 | `31f6f2e3` | `Row` | `F_n**2 * u[n] (squared Fibonacci)` | `z*(z - 1)/((z + 1)*(z**2 - 3*z + 1)), ROC: \|z\| > (3 + sqrt(5))/2` |
| 622 | `49614931` | `Row` | `F_n * F_(n+1) * u[n]` | `z**2/((z + 1)*(z**2 - 3*z + 1)), ROC: \|z\| > (3 + sqrt(5))/2` |
| 623 | `76aae939` | `Row` | `sum_(k=0..n) F_k * u[n] = (F_(n+2) - 1) * u[n]` | `z**2/((z - 1)*(z**2 - z - 1)), ROC: \|z\| > (1 + sqrt(5))/2` |
| 624 | `32a50d97` | `Row` | `C_n * u[n] (Catalan numbers) equivalent form` | `z*(1 - sqrt(1 - 4/z))/2, ROC: \|z\| > 4` |
| 625 | `af659e49` | `Row` | `comb(2n, n) * u[n] (central binomial coefficients)` | `1/sqrt(1 - 4*z**(-1)) = sqrt(z/(z - 4)), ROC: \|z\| > 4 (principal branch, tends to 1 as z -> inf)` |
| 626 | `8a6525f9` | `Row` | `M_n * u[n] (Motzkin numbers 1, 1, 2, 4, 9, 21, ...)` | `(z**2/2)*(1 - 1/z - sqrt(1 - 2/z - 3/z**2)), ROC: \|z\| > 3` |
| 627 | `c9b02479` | `Row` | `S_n * u[n] (large Schroeder numbers 1, 2, 6, 22, 90, ...)` | `(z/2)*(1 - 1/z - sqrt(1 - 6/z + 1/z**2)), ROC: \|z\| > 3 + 2*sqrt(2)` |
| 628 | `f4bb9c3c` | `Row` | `D(n,n) * u[n] (central Delannoy numbers 1, 3, 13, 63, ...)` | `1/sqrt(1 - 6*z**(-1) + z**(-2)), ROC: \|z\| > 3 + 2*sqrt(2)` |
| 629 | `636e2af7` | `Row` | `(B_n/n!) * u[n] (Bernoulli numbers, B_1 = -1/2)` | `z**(-1)/(e**(z**(-1)) - 1), ROC: \|z\| > 1/(2*pi) (nearest singularity of t/(e**t - 1) at t = +-2*pi*i)` |
| 630 | `77b6a4e3` | `Row` | `(D_n/n!) * u[n] (derangements, D_n = subfactorial)` | `z*e**(-1/z)/(z - 1), ROC: \|z\| > 1` |
| 631 | `5f2c9454` | `Row` | `p(n) * u[n] (integer partitions 1, 1, 2, 3, 5, 7, 11, ...)` | `prod_(k=1..inf) 1/(1 - z**(-k)), ROC: \|z\| > 1` |
| 632 | `ec95c30b` | `Row` | `d(n) * u[n - 1] (number of divisors, Lambert series)` | `sum_(k=1..inf) z**(-k)/(1 - z**(-k)), ROC: \|z\| > 1` |
| 633 | `eb64f83f` | `Row` | `S(n, 2) * u[n] (Stirling numbers of the second kind, fixed k = 2)` | `z**(-2)/((1 - z**(-1))*(1 - 2*z**(-1))) = 1/((z - 1)*(z - 2)), ROC: \|z\| > 2` |
| 634 | `8b05d483` | `Row` | `S(n, 3) * u[n] (Stirling numbers of the second kind, fixed k = 3)` | `z**(-3)/((1 - z**(-1))*(1 - 2*z**(-1))*(1 - 3*z**(-1))) = 1/((z - 1)*(z - 2)*(z - 3)), ROC: \|z\| > 3` |
| 635 | `f27dd55a` | `Row` | `S(n, k) * u[n] (general fixed k >= 0)` | `prod_(j=1..k) 1/(z - j) (shown k = 4, \|z\| > 4), ROC: \|z\| > k` |
| | | | **Logarithmic, harmonic, factorial and special-function sequences (extended)** | |
| 636 | `c2de5009` | `Row` | `1/(n + 1) * u[n]` | `z*ln(z/(z - 1)) = -z*ln(1 - z**(-1)), ROC: \|z\| > 1` |
| 637 | `5d64070b` | `Row` | `a**n/(n + 1) * u[n]` | `(z/a)*ln(z/(z - a)), ROC: \|z\| > \|a\|` |
| 638 | `38bcb16b` | `Row` | `(-1)**n/(n + 1) * u[n]` | `z*ln(1 + z**(-1)), ROC: \|z\| > 1` |
| 639 | `891cf8b5` | `Row` | `(-1)**(n + 1)/n * u[n - 1]` | `ln(1 + z**(-1)), ROC: \|z\| > 1` |
| 640 | `cfa904dc` | `Row` | `1/(n*(n + 1)) * u[n - 1]` | `1 + (z - 1)*ln(1 - z**(-1)), ROC: \|z\| > 1` |
| 641 | `5cc33869` | `Row` | `1/(2n + 1) * u[n]` | `sqrt(z)*artanh(1/sqrt(z)) = (sqrt(z)/2)*ln((sqrt(z) + 1)/(sqrt(z) - 1)), ROC: \|z\| > 1 (real z > 1 shown; analytic for \|z\| > 1 with principal sqrt)` |
| 642 | `5bff4872` | `Row` | `1/n**2 * u[n - 1]` | `Li_2(1/z) (dilogarithm), ROC: \|z\| > 1 (also converges on \|z\| = 1)` |
| 643 | `1c65434e` | `Row` | `n**(-s) * u[n - 1] (s a complex constant)` | `Li_s(1/z) (polylogarithm), ROC: \|z\| > 1` |
| 644 | `a97c6f3d` | `Row` | `a**n/n**s * u[n - 1] (shown s = 2)` | `Li_s(a/z), ROC: \|z\| > \|a\|` |
| 645 | `b9fe237b` | `Row` | `n * a**n/n! * u[n] = a**n/(n - 1)! * u[n - 1]` | `(a/z)*e**(a/z), ROC: \|z\| > 0` |
| 646 | `54b962a4` | `Row` | `1/(2n)! * u[n]` | `cosh(z**(-1/2)), ROC: \|z\| > 0` |
| 647 | `4b561a2c` | `Row` | `1/(2n + 1)! * u[n]` | `sqrt(z)*sinh(z**(-1/2)), ROC: \|z\| > 0` |
| 648 | `3e1b4f9e` | `Row` | `(-1)**n/(2n)! * u[n]` | `cos(z**(-1/2)), ROC: \|z\| > 0` |
| 649 | `0bf6b35a` | `Row` | `(-1)**n/(2n + 1)! * u[n]` | `sqrt(z)*sin(z**(-1/2)), ROC: \|z\| > 0` |
| 650 | `30668b59` | `Row` | `sum_(k=0..n) 1/k! * u[n] (partial sums of e)` | `z*e**(1/z)/(z - 1), ROC: \|z\| > 1` |
| 651 | `40f73d51` | `Row` | `(s)_n/n! * a**n * u[n] (s real, (s)_n = Gamma(s + n)/Gamma(s) rising factorial; shown s = 1.5)` | `(1 - a*z**(-1))**(-s), ROC: \|z\| > \|a\|` |
| 652 | `940fafa1` | `Row` | `C(s, n) * u[n] (generalized binomial coefficients, s real non-integer; shown s = 2.5)` | `(1 + z**(-1))**s, ROC: \|z\| > 1` |
| 653 | `d3024d55` | `Row` | `q**(n**2) (two-sided Gaussian sequence, \|q\| < 1; Jacobi theta function)` | `prod_(m=1..inf) (1 - q**(2*m))*(1 + q**(2*m - 1)*z)*(1 + q**(2*m - 1)*z**(-1)) (Jacobi triple product), ROC: 0 < \|z\| < inf` |
| 654 | `fd203fb8` | `Row` | `n/(n + 1) * u[n] = u[n] - u[n]/(n + 1)` | `z/(z - 1) + z*ln(1 - z**(-1)), ROC: \|z\| > 1` |
| | | | **Window sequences (finite duration, z != 0)** | |
| 655 | `3559edf2` | `Row` | `rectangular window w[n] = 1, 0 <= n <= N - 1` | `(1 - z**(-N))/(1 - z**(-1)) = sum_(n=0..N-1) z**(-n), ROC: z != 0` |
| 656 | `456d0a83` | `Row` | `periodic Hann window w[n] = 0.5 - 0.5*cos(2*pi*n/N), 0 <= n <= N - 1 (shown N = 8)` | `(1 - z**(-N))*[0.5/(1 - z**(-1)) - 0.25/(1 - e**(i*theta)*z**(-1)) - 0.25/(1 - e**(-i*theta)*z**(-1))], theta = 2*pi/N, ROC: z != 0` |
| 657 | `a7435486` | `Row` | `Hamming window w[n] = 0.54 - 0.46*cos(2*pi*n/N), 0 <= n <= N - 1 (periodic form; symmetric form uses N - 1 in the denominator, shown N = 8)` | `(1 - z**(-N))*[0.54/(1 - z**(-1)) - 0.23/(1 - e**(i*theta)*z**(-1)) - 0.23/(1 - e**(-i*theta)*z**(-1))], theta = 2*pi/N, ROC: z != 0` |
| 658 | `c6b20acc` | `Row` | `Blackman window w[n] = 0.42 - 0.5*cos(2*pi*n/N) + 0.08*cos(4*pi*n/N), 0 <= n <= N - 1 (shown N = 8)` | `(1 - z**(-N))*[0.42/(1 - z**(-1)) - 0.25*S_1(z) + 0.04*S_2(z)], S_k(z) = 1/(1 - e**(i*k*theta)*z**(-1)) + 1/(1 - e**(-i*k*theta)*z**(-1)), theta = 2*pi/N, ROC: z != 0` |
| 659 | `44cd0635` | `Row` | `general cosine-sum window w[n] = sum_(k=0..K) a_k*cos(2*pi*k*n/N), 0 <= n <= N - 1 (shown K = 3, a = 0.35875, -0.48829, 0.14128, -0.01168: Blackman-Harris 4-term, N = 6)` | `(1 - z**(-N))*[a_0/(1 - z**(-1)) + sum_(k=1..K) (a_k/2)*S_k(z)], ROC: z != 0` |
| 660 | `c542bc4b` | `Row` | `triangular (Bartlett) causal window w[n] = 1 - \|n - M\|/M for 0 <= n <= 2M (shown M = 3)` | `z**(-3)*(1/3)*(1 - z**3)*(1 - z**(-3))/((1 - z)*(1 - z**(-1))), ROC: z != 0` |
| 661 | `fbfe9fff` | `Row` | `Hann-windowed exponential w[n]*a**n, w periodic Hann (shown N = 8, a = 0.6)` | `W(z/a) with W the periodic Hann transform above, ROC: z != 0` |
| | | | **Periodic sequences, combs and alternating sequences** | |
| 662 | `a186d958` | `Row` | `x[n] = x[n + N] for n >= 0 (causal periodic; period 4 with first period (0, 1, 2, 3), i.e. n mod 4)` | `X_1(z)/(1 - z**(-N)), X_1(z) = sum_(n=0..N-1) x[n]*z**(-n) = (z**(-1) + 2*z**(-2) + 3*z**(-3))/(1 - z**(-4)), ROC: \|z\| > 1` |
| 663 | `e4114de3` | `Row` | `sum_(k=0..inf) delta[n - k*N] (causal Kronecker comb of period N, shown N = 5)` | `1/(1 - z**(-N)) = z**N/(z**N - 1), ROC: \|z\| > 1` |
| 664 | `a02b673e` | `Row` | `square wave: 1 for n mod 2N < N, 0 otherwise, n >= 0 (shown N = 3)` | `1/((1 - z**(-1))*(1 + z**(-N))) = (1 - z**(-N))/((1 - z**(-1))*(1 - z**(-2*N))), ROC: \|z\| > 1` |
| 665 | `cf6368f0` | `Row` | `(1 + (-1)**n)/2 * u[n] (indicator of even n)` | `1/(1 - z**(-2)) = z**2/(z**2 - 1), ROC: \|z\| > 1` |
| 666 | `5b2d2b79` | `Row` | `(1 - (-1)**n)/2 * u[n] (indicator of odd n)` | `z**(-1)/(1 - z**(-2)) = z/(z**2 - 1), ROC: \|z\| > 1` |
| 667 | `3dc584c6` | `Row` | `(-1)**n * x[n] (alternating-sign modulation) for x[n] = a**n * u[n]` | `1/(1 + a*z**(-1)) = z/(z + a), ROC: \|z\| > \|a\|` |
| 668 | `e3afe97b` | `Row` | `x[n] = 1 if n mod 3 == 1 else 0 (n >= 0)` | `z**(-1)/(1 - z**(-3)), ROC: \|z\| > 1` |
| 669 | `8a94f0d6` | `Row` | `geometric sawtooth x[n] = a**(n mod 3), n >= 0` | `(1 + a*z**(-1) + a**2*z**(-2))/(1 - z**(-3)), ROC: \|z\| > 1` |
| 670 | `a87c4399` | `Row` | `n*a**n*(1 + (-1)**n)/2 * u[n] (n*a**n on even n only)` | `(1/2)*[a*z/(z - a)**2 - a*z/(z + a)**2] = 2*a**2*z**(-2)/(1 - a**2*z**(-2))**2, ROC: \|z\| > \|a\|` |
| | | | **Sampled-continuous equivalences: samples x[n] = x_c(n*T) of standard x_c(t) (T sampling period)** | |
| 671 | `9ac0fe63` | `Row` | `x_c(t) = e**(-a*t)*u(t), x[n] = e**(-a*n*T)*u[n]` | `z/(z - e**(-a*T)), ROC: \|z\| > e**(-a*T)` |
| 672 | `44e9e623` | `Row` | `x_c(t) = t*u(t), x[n] = n*T*u[n]` | `T*z/(z - 1)**2, ROC: \|z\| > 1` |
| 673 | `3bf0b05a` | `Row` | `x_c(t) = t**2*u(t)/2, x[n] = (n*T)**2/2 * u[n]` | `T**2*z*(z + 1)/(2*(z - 1)**3), ROC: \|z\| > 1` |
| 674 | `0ee077fd` | `Row` | `x_c(t) = t*e**(-a*t)*u(t)` | `T*e**(-a*T)*z/(z - e**(-a*T))**2, ROC: \|z\| > e**(-a*T)` |
| 675 | `05e278a0` | `Row` | `x_c(t) = cos(W*t)*u(t)` | `z*(z - cos(W*T))/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1` |
| 676 | `d70480b5` | `Row` | `x_c(t) = sin(W*t)*u(t)` | `sin(W*T)*z/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1` |
| 677 | `a285af52` | `Row` | `x_c(t) = e**(-a*t)*cos(W*t)*u(t)` | `z*(z - e**(-a*T)*cos(W*T))/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T)` |
| 678 | `248f4203` | `Row` | `x_c(t) = e**(-a*t)*sin(W*t)*u(t)` | `e**(-a*T)*sin(W*T)*z/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T)` |
| 679 | `93e42894` | `Row` | `x_c(t) = cosh(b*t)*u(t) (b real)` | `z*(z - cosh(b*T))/(z**2 - 2*cosh(b*T)*z + 1), ROC: \|z\| > e**(\|b\|*T)` |
| 680 | `da5ddd7b` | `Row` | `x_c(t) = (1 - e**(-a*t))*u(t) (step response of a/(s + a))` | `z*(1 - e**(-a*T))/((z - 1)*(z - e**(-a*T))), ROC: \|z\| > 1` |
| 681 | `8c983872` | `Row` | `x_c(t) = (1 - cos(W*t))/W**2 (step response of 1/(s**2 + W**2))` | `(1/W**2)*[z/(z - 1) - z*(z - cos(W*T))/(z**2 - 2*cos(W*T)*z + 1)], ROC: \|z\| > 1` |
| 682 | `770e8a38` | `Row` | `x_c(t) = t*u(t)/a - (1 - e**(-a*t))/a**2 (step response of 1/(s*(s + a)))` | `(1/a)*T*z/(z - 1)**2 - (1/a**2)*z*(1 - e**(-a*T))/((z - 1)*(z - e**(-a*T))), ROC: \|z\| > 1` |
| | | | **Zero-order-hold (step-invariant) equivalents G(z) = (1 - z**(-1)) * Z{step response of G(s)}** | |
| 683 | `2fb080d6` | `Row` | `G(s) = 1/s (integrator)` | `T/(z - 1), ROC: \|z\| > 1` |
| 684 | `78ab25d3` | `Row` | `G(s) = 1/s**2 (double integrator)` | `T**2*(z + 1)/(2*(z - 1)**2), ROC: \|z\| > 1` |
| 685 | `97adbcb7` | `Row` | `G(s) = 1/s**3` | `T**3*(z**2 + 4*z + 1)/(6*(z - 1)**3), ROC: \|z\| > 1` |
| 686 | `d840e4ce` | `Row` | `G(s) = 1/(s + a), a != 0` | `(1 - e**(-a*T))/(a*(z - e**(-a*T))), ROC: \|z\| > e**(-a*T)` |
| 687 | `bca32ea7` | `Row` | `G(s) = a/(s + a)` | `(1 - e**(-a*T))/(z - e**(-a*T)), ROC: \|z\| > e**(-a*T)` |
| 688 | `c9e874b6` | `Row` | `G(s) = 1/(s*(s + a)) (ZOH, unsimplified form)` | `(1/a)*T/(z - 1) - (1/a**2)*(1 - e**(-a*T))/(z - e**(-a*T)), ROC: \|z\| > 1` |
| 689 | `aae1cc59` | `Row` | `G(s) = 1/(s**2 + W**2)` | `(1 - cos(W*T))*(z + 1)/(W**2*(z**2 - 2*cos(W*T)*z + 1)), ROC: \|z\| > 1` |
| 690 | `8490cedb` | `Row` | `G(s) = W/(s**2 + W**2)` | `(1 - cos(W*T))*(z + 1)/(W*(z**2 - 2*cos(W*T)*z + 1)), ROC: \|z\| > 1` |
| 691 | `5d6eacd3` | `Row` | `G(s) = 1/(s*(s**2 + W**2))` | `(1 - z**(-1))*(T*z/(z - 1)**2 - (sin(W*T)/W)*z/(z**2 - 2*cos(W*T)*z + 1))/W**2, ROC: \|z\| > 1` |
| 692 | `91e55d3f` | `Row` | `G(s) = 1/(s + a)**2` | `((1 - e**(-a*T))*(z - e**(-a*T)) - a*T*e**(-a*T)*(z - 1))/(a**2*(z - e**(-a*T))**2), ROC: \|z\| > e**(-a*T)` |
| | | | **Impulse-invariance equivalents H(z) = Z{T*h_c(n*T)} of H_c(s) (T sampling period)** | |
| 693 | `9ae47550` | `Row` | `H_c(s) = 1/(s + a) (h_c = e**(-a*t))` | `T/(1 - e**(-a*T)*z**(-1)) = T*z/(z - e**(-a*T)), ROC: \|z\| > e**(-a*T)` |
| 694 | `3840ad7c` | `Row` | `H_c(s) = 1/(s + a)**2 (h_c = t*e**(-a*t))` | `T**2*e**(-a*T)*z/(z - e**(-a*T))**2, ROC: \|z\| > e**(-a*T)` |
| 695 | `77336de2` | `Row` | `H_c(s) = W/(s**2 + W**2) (h_c = sin(W*t))` | `T*sin(W*T)*z/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1` |
| 696 | `a60b1907` | `Row` | `H_c(s) = s/(s**2 + W**2) (h_c = cos(W*t))` | `T*z*(z - cos(W*T))/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1` |
| 697 | `25c0bd63` | `Row` | `H_c(s) = W/((s + a)**2 + W**2) (h_c = e**(-a*t)*sin(W*t))` | `T*e**(-a*T)*sin(W*T)*z/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T)` |
| 698 | `c16f9887` | `Row` | `H_c(s) = (s + a)/((s + a)**2 + W**2) (h_c = e**(-a*t)*cos(W*t))` | `T*z*(z - e**(-a*T)*cos(W*T))/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T)` |
| 699 | `c7a06a0a` | `Row` | `H_c(s) = 1/s (h_c = u(t), sampled with h_c(0) = 1)` | `T*z/(z - 1), ROC: \|z\| > 1` |
| 700 | `fabc1e51` | `Row` | `H_c(s) = 1/(s*(s + a)) (h_c = (1 - e**(-a*t))/a)` | `(T/a)*z*(1 - e**(-a*T))/((z - 1)*(z - e**(-a*T))), ROC: \|z\| > 1` |
| 701 | `67bccf06` | `Row` | `H_c(s) = 1/((s + a)*(s + b)) (h_c = (e**(-a*t) - e**(-b*t))/(b - a), a != b; shown a = 1.2, b = 3.1)` | `T*(z/(z - e**(-a*T)) - z/(z - e**(-b*T)))/(b - a), ROC: \|z\| > max(e**(-a*T), e**(-b*T))` |
| | | | **Probability mass functions as Z-transforms (Z{p_k}(z) = G_X(1/z), G_X(s) = E[s**X])** | |
| 702 | `48f4cd61` | `Row` | `Bernoulli(p): p_0 = 1 - p, p_1 = p` | `1 - p + p*z**(-1), ROC: z != 0` |
| 703 | `5a2b0a65` | `Row` | `Binomial(N, p): p_k = C(N,k)*p**k*(1 - p)**(N - k) (shown N = 6)` | `(1 - p + p*z**(-1))**N, ROC: z != 0` |
| 704 | `e7cd77da` | `Row` | `Poisson(lambda): p_k = e**(-lambda)*lambda**k/k!` | `e**(lambda*(z**(-1) - 1)), ROC: z != 0` |
| 705 | `e607032e` | `Row` | `Geometric(p) on {0, 1, 2, ...}: p_k = p*(1 - p)**k` | `p/(1 - (1 - p)*z**(-1)) = p*z/(z - (1 - p)), ROC: \|z\| > 1 - p` |
| 706 | `1d3de7ed` | `Row` | `Geometric(p) on {1, 2, ...}: p_k = p*(1 - p)**(k - 1)` | `p*z**(-1)/(1 - (1 - p)*z**(-1)) = p/(z - (1 - p)), ROC: \|z\| > 1 - p` |
| 707 | `24337bf0` | `Row` | `NegativeBinomial(r, p) counting failures: p_k = C(k + r - 1, k)*p**r*(1 - p)**k (shown r = 3)` | `(p/(1 - (1 - p)*z**(-1)))**r, ROC: \|z\| > 1 - p` |
| 708 | `56d6118c` | `Row` | `NegativeBinomial(r, p) counting trials: p_k = C(k - 1, r - 1)*p**r*(1 - p)**(k - r), k >= r (shown r = 3)` | `(p*z**(-1)/(1 - (1 - p)*z**(-1)))**r, ROC: \|z\| > 1 - p` |
| 709 | `c01f4dff` | `Row` | `Discrete uniform on {0, ..., N - 1}: p_k = 1/N (shown N = 6)` | `(1 - z**(-N))/(N*(1 - z**(-1))), ROC: z != 0` |
| 710 | `5080ccbe` | `Row` | `Discrete uniform on {a, ..., b}: p_k = 1/(b - a + 1) (shown a = 2, b = 5)` | `(z**(-2) - z**(-6))/(4*(1 - z**(-1))), ROC: z != 0` |
| 711 | `fff56beb` | `Row` | `Logarithmic(q): p_k = -q**k/(k*ln(1 - q)), k >= 1 (shown q = 0.3)` | `ln(1 - q*z**(-1))/ln(1 - q), ROC: \|z\| > q` |
| 712 | `a5b938ee` | `Row` | `Zero-truncated Poisson(lambda): p_k = lambda**k*e**(-lambda)/(k!*(1 - e**(-lambda))), k >= 1` | `(e**(lambda/z) - 1)/(e**lambda - 1), ROC: z != 0` |
| 713 | `cd0bf5d8` | `Row` | `Shifted Poisson: p_k = e**(-lambda)*lambda**(k - 1)/(k - 1)!, k >= 1` | `z**(-1)*e**(lambda*(z**(-1) - 1)), ROC: z != 0` |
| 714 | `b1e48e3f` | `Row` | `Poisson(lambda) thinned with retention probability p (binomial thinning) is Poisson(lambda*p)` | `e**(lambda*p*(z**(-1) - 1)), ROC: z != 0` |
| 715 | `db598332` | `Row` | `Poisson(lambda) delayed by 2 slots` | `z**(-2)*e**(lambda*(z**(-1) - 1)), ROC: z != 0` |
| 716 | `14ec583f` | `Row` | `sum of independent Binomial(N1, p) and Binomial(N2, p) is Binomial(N1 + N2, p) (N1 = 2, N2 = 4)` | `(1 - p + p*z**(-1))**2 * (1 - p + p*z**(-1))**4, ROC: z != 0` |
| | | | **Random-process sequences: autocorrelation sequences and power spectral densities (S_xx(z) = Z{R_xx[k]})** | |
| 717 | `5ea5c1ab` | `Row` | `white noise: R_xx[k] = sigma**2 * delta[k]` | `sigma**2, ROC: all z in C` |
| 718 | `5ef06bff` | `Row` | `AR(1) process x[n] = a*x[n - 1] + e[n] (var e = sigma**2, \|a\| < 1): R_xx[k] = sigma**2*a**\|k\|/(1 - a**2)` | `sigma**2/((1 - a*z**(-1))*(1 - a*z)), ROC: \|a\| < \|z\| < 1/\|a\|` |
| 719 | `61447f70` | `Row` | `MA(1) process x[n] = e[n] + theta*e[n - 1]: R_xx[0] = (1 + theta**2)*sigma**2, R_xx[+-1] = theta*sigma**2 (theta = 0.6)` | `sigma**2*(1 + theta*z**(-1))*(1 + theta*z) = sigma**2*(theta*z + 1 + theta**2 + theta*z**(-1)), ROC: 0 < \|z\| < inf` |
| 720 | `c4aae75b` | `Row` | `sampled random telegraph / first-order Gauss-Markov: R_xx(tau) = sigma**2*e**(-2*lambda*\|tau\|) sampled at T gives rho**\|k\| with rho = e**(-2*lambda*T)` | `sigma**2*(1 - rho**2)/((1 - rho*z**(-1))*(1 - rho*z)) (since Z{rho**\|k\|} = (1 - rho**2)/((1 - rho*z**(-1))*(1 - rho*z))), ROC: \|rho\| < \|z\| < 1/\|rho\|` |
| 721 | `98e32cd0` | `Row` | `Bernoulli(p) i.i.d. process: R[k] = p**2 + p*(1 - p)*delta[k]` | `fluctuation part C[k] = p*(1 - p)*delta[k] -> p*(1 - p) (flat PSD); the constant mean part p**2 has no ordinary z-transform (periodized 2*pi*p**2*delta(w) on \|z\| = 1 only), ROC: C: all z; mean part: distribution on \|z\| = 1` |
| | | | **Same X(z), different ROC, different sequence (worked families)** | |
| 722 | `058e809f` | `Row` | `(2**n - 1)*u[n]` | `z/((z - 1)*(z - 2)) = z**(-1)/((1 - z**(-1))*(1 - 2*z**(-1))), ROC: \|z\| > 2 (causal)` |
| 723 | `b41161d2` | `Row` | `-u[n] - 2**n*u[-n - 1]` | `z/((z - 1)*(z - 2)) = z**(-1)/((1 - z**(-1))*(1 - 2*z**(-1))), ROC: 1 < \|z\| < 2 (two-sided)` |
| 724 | `96aca642` | `Row` | `(1 - 2**n)*u[-n - 1]` | `z/((z - 1)*(z - 2)) = z**(-1)/((1 - z**(-1))*(1 - 2*z**(-1))), ROC: \|z\| < 1 (anti-causal)` |
| 725 | `713eebfd` | `Row` | `(-(1/3)*(1/2)**n + (4/3)*2**n)*u[n]` | `1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))) = z**2/((z - 1/2)*(z - 2)), ROC: \|z\| > 2 (causal)` |
| 726 | `d5909e0e` | `Row` | `-(1/3)*(1/2)**n*u[n] - (4/3)*2**n*u[-n - 1]` | `1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))) = z**2/((z - 1/2)*(z - 2)), ROC: 1/2 < \|z\| < 2 (two-sided)` |
| 727 | `837f4777` | `Row` | `((1/3)*(1/2)**n - (4/3)*2**n)*u[-n - 1]` | `1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))) = z**2/((z - 1/2)*(z - 2)), ROC: \|z\| < 1/2 (anti-causal)` |
| 728 | `1b5f8f73` | `Row` | `(1 + (-1)**n)/2 * u[n]  (indicator of even n >= 0)` | `1/(1 - z**(-2)) = z**2/(z**2 - 1), ROC: \|z\| > 1 (causal)` |
| 729 | `89f7fb48` | `Row` | `-(1 + (-1)**n)/2 * u[-n - 1]  (minus indicator of even n <= -2)` | `1/(1 - z**(-2)) = z**2/(z**2 - 1), ROC: \|z\| < 1 (anti-causal)` |
| 730 | `ae0735d0` | `Row` | `(2/sqrt(3))*sin(2*pi*n/3)*u[n]` | `z/(z**2 + z + 1) = z**(-1)/(1 + z**(-1) + z**(-2)), ROC: \|z\| > 1 (causal; poles e**(+-2*pi*i/3))` |
| 731 | `5a520944` | `Row` | `-(2/sqrt(3))*sin(2*pi*n/3)*u[-n - 1]` | `z/(z**2 + z + 1) = z**(-1)/(1 + z**(-1) + z**(-2)), ROC: \|z\| < 1 (anti-causal)` |
| 732 | `5c0d95f5` | `Row` | `2**(n/2)*sin(pi*n/4)*u[n]` | `z/(z**2 - 2*z + 2) (poles 1 +- i, radius sqrt(2), angle pi/4), ROC: \|z\| > sqrt(2) (causal)` |
| 733 | `d4ea8665` | `Row` | `-2**(n/2)*sin(pi*n/4)*u[-n - 1]` | `z/(z**2 - 2*z + 2) (poles 1 +- i, radius sqrt(2), angle pi/4), ROC: \|z\| < sqrt(2) (anti-causal)` |
| 734 | `57458f8b` | `Row` | `(4**(-n) + n*2**(1 - n))*u[n]` | `z**3/((z - 1/2)**2*(z - 1/4)) (repeated + simple pole, X(z)/z = 1/(z - 1/4) + 1/(z - 1/2)**2), ROC: \|z\| > 1/2 (causal)` |
| 735 | `186d9224` | `Row` | `delta[n + 1] + (1/2)*delta[n] + (5/4)*(1/2)**(n - 1)*u[n - 1]` | `(z**2 + 1)/(z - 1/2) (improper: z + 1/2 + (5/4)/(z - 1/2)), ROC: \|z\| > 1/2, z = inf excluded (non-causal, one advance)` |
| 736 | `4ee08dc7` | `Row` | `delta[n]` | `(1 - 0.5*z**(-1))/(1 - 0.5*z**(-1)) (pole-zero cancellation) = 1, ROC: all z in C (the ROC is larger than for the uncancelled pole)` |
| 737 | `44769666` | `Row` | `delta[n] + (1/2)*delta[n - 1] (cancellation of pole at z = 1/2 by a zero)` | `(1 - 0.25*z**(-2))/(1 - 0.5*z**(-1)) = 1 + 0.5*z**(-1), ROC: \|z\| > 0` |
| 738 | `687df941` | `Row` | `(4/3)*(1/2)**\|n\|` | `4/3 * (3/4)/((1 - 0.5*z**(-1))*(1 - 0.5*z)) = 1/((1 - 0.5*z**(-1))*(1 - 0.5*z)), ROC: 1/2 < \|z\| < 2` |


#### P06.C05 Rational Systems: Transfer Function, Stability, Difference Equations and Structures  (leaves 739..816, 78 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 739 | `84d86f67` | `Rule` | `Difference Equation and Transfer Function: y[n] + sum_(k=1..N) a_k*y[n - k] = sum_(k=0..M) b_k*x[n - k]` | `H(z) = Y(z)/X(z) = (sum_(k=0..M) b_k*z**(-k))/(1 + sum_(k=1..N) a_k*z**(-k)) (initial rest)` |
| 740 | `6646fa06` | `Rule` | `Alternative Sign Convention` | `y[n] = sum_(k=0..M) b_k*x[n - k] - sum_(k=1..N) a_k*y[n - k] is the same system; MATLAB/SciPy filter(b, a, x) uses a_0 = 1 and the transfer function B(z)/A(z) in powers of z**(-1)` |
| 741 | `7759c4dc` | `Rule` | `Poles and Zeros` | `H(z) = z**(N - M)*(sum_(k=0..M) b_k*z**(M - k))/(z**N + sum_(k=1..N) a_k*z**(N - k)); zeros are the roots of the numerator polynomial, poles the roots of the denominator polynomial, plus N - M extra zeros at z = 0 if N > M or M - N extra poles at z = 0 if M > N` |
| 742 | `ae342213` | `Rule` | `Impulse Response` | `h[n] = Z**(-1){H(z)}; for distinct poles p_k, h[n] = sum_k A_k*p_k**n*u[n] (plus FIR terms delta[n - j] when M >= N), A_k = lim_(z->p_k) (1 - p_k*z**(-1))*H(z)` |
| 743 | `7e8ab6dc` | `Rule` | `Step Response` | `s[n] = sum_(k=-inf..n) h[k] <-> S(z) = H(z)/(1 - z**(-1)); steady state s[inf] = H(1) for stable H` |
| 744 | `bbed538a` | `Rule` | `Frequency Response` | `H(e**(i*w)) = \|H\|*e**(i*arg H); magnitude response \|H(e**(i*w))\|, phase response arg H, group delay tau_g(w) = -d arg H(e**(i*w))/dw` |
| 745 | `3e03c3dd` | `Rule` | `Geometric Pole-Zero Formula` | `\|H(e**(i*w))\| = \|b_0\|*prod_k \|e**(i*w) - z_k\| / prod_k \|e**(i*w) - p_k\| (distances from the point e**(i*w) on the unit circle to zeros and poles)` |
| 746 | `73bbc8d9` | `Rule` | `Sinusoidal Steady State: x[n] = cos(w0*n + phi)` | `y[n] = \|H(e**(i*w0))\|*cos(w0*n + phi + arg H(e**(i*w0))) after transients (stable system)` |
| 747 | `5693382a` | `Rule` | `DC Gain and Nyquist Gain` | `H(1) = sum h[n] (DC), H(-1) = sum (-1)**n*h[n] (Nyquist frequency w = pi)` |
| 748 | `f2e6ef2f` | `Rule` | `Second-Order Stability Triangle` | `poles of z**2 + a_1*z + a_2 lie strictly inside the unit circle iff \|a_2\| < 1 and \|a_1\| < 1 + a_2` |
| 749 | `ebfcfc5f` | `Rule` | `Jury Condition (Quadratic)` | `D(z) = z**2 + a_1*z + a_2 is Schur stable iff D(1) = 1 + a_1 + a_2 > 0, D(-1) = 1 - a_1 + a_2 > 0 and \|a_2\| < 1` |
| 750 | `e9a8d633` | `Rule` | `Jury Condition (Cubic)` | `D(z) = z**3 + a_1*z**2 + a_2*z + a_3 is Schur stable iff D(1) > 0, D(-1) < 0, \|a_3\| < 1 and \|1 - a_3**2\| > \|a_2 - a_3*a_1\|` |
| 751 | `b712de7c` | `Rule` | `Jury Test (General)` | `for D(z) = a_0*z**n + ... + a_n with a_0 > 0 the necessary conditions are D(1) > 0, (-1)**n*D(-1) > 0 and \|a_n\| < a_0; the Jury table rows b_k = a_0*a_k - a_n*a_(n - k) (k = 0..n-1), c_k, ... must satisfy \|b_0\| > \|b_(n-1)\|, \|c_0\| > \|c_(n-2)\|, ... continuing until a row with three entries remains (all inequalities together are necessary and sufficient)` |
| 752 | `2ed31da3` | `Rule` | `Schur-Cohn Test (Step-Down)` | `for A_n(z) = 1 + sum a_k*z**(-k), set k_n = a_n and a_j^(m-1) = (a_j^(m) - k_m*a_(m-j)^(m))/(1 - k_m**2); all roots lie in \|z\| < 1 iff \|k_m\| < 1 for m = n, n-1, ..., 1` |
| 753 | `617dfaf3` | `Rule` | `Schur-Cohn Equivalent (Reflection Coefficients)` | `A stable minimum-phase polynomial A(z) corresponds one-to-one to a sequence of reflection (PARCOR) coefficients k_1..k_n in (-1, 1)` |
| 754 | `2a1cec89` | `Rule` | `Routh via Bilinear Transform` | `substitute z = (1 + w)/(1 - w) (so \|z\| < 1 <-> Re(w) < 0) in D(z), multiply by (1 - w)**n and apply the Routh-Hurwitz array to the result` |
| 755 | `cb78b142` | `Rule` | `Lyapunov Stability (Discrete)` | `x[k + 1] = A*x[k] is asymptotically stable iff for some (every) Q = Q^T > 0 the Stein equation A^T*P*A - P = -Q has a unique solution P = P^T > 0; equivalently rho(A) < 1` |
| 756 | `58154c8b` | `Rule` | `Lyapunov Series Solution` | `P = sum_(k=0..inf) (A^T)**k * Q * A**k when rho(A) < 1` |
| 757 | `19772e46` | `Rule` | `Eigenvalue Criterion: x[k + 1] = A*x[k] with A in R**(n x n): A**k` | `0 iff rho(A) < 1; bounded iff rho(A) <= 1 and unit-modulus eigenvalues are semisimple (simple Jordan blocks)` |
| 758 | `5fa1d4a5` | `Rule` | `Marginal Stability` | `poles on the unit circle that are simple give bounded impulse response but not BIBO stability (bounded input can excite resonance, e.g. 1/(1 - z**(-1)) accumulator)` |
| 759 | `36d30c7f` | `Rule` | `Homogeneous Solution (Distinct Roots)` | `y_h[n] = sum_k c_k*p_k**n for distinct characteristic roots p_k of z**N + a_1*z**(N - 1) + ... + a_N = 0` |
| 760 | `c18bf311` | `Rule` | `Homogeneous Solution (Repeated Root of Multiplicity m)` | `terms (c_0 + c_1*n + ... + c_(m-1)*n**(m - 1))*p**n` |
| 761 | `8227fab7` | `Rule` | `Homogeneous Solution (Complex Pair p = r*e**(+-i*w))` | `r**n*(c_1*cos(w*n) + c_2*sin(w*n))` |
| 762 | `f834dd8f` | `Rule` | `Homogeneous Solution (Root at Zero)` | `a root p = 0 contributes only a finite transient (terms vanish after the multiplicity-th step)` |
| 763 | `6c86dd32` | `Rule` | `Particular Solution by Undetermined Coefficients` | `forcing x[n] = c**n requires y_p = K*c**n with K = B(c)/A(c) when c is not a characteristic root; if c is a characteristic root of multiplicity m use K*n**m*c**n (resonance)` |
| 764 | `7dd48a57` | `Rule` | `Unilateral Solution With Initial Conditions (Second Order): y[n] + a_1*y[n - 1] + a_2*y[n - 2] = x[n], n >= 0` | `Y_+(z) = (X_+(z) - a_1*y[-1] - a_2*y[-2] - a_2*y[-1]*z**(-1))/(1 + a_1*z**(-1) + a_2*z**(-2))` |
| 765 | `992cece8` | `Rule` | `Unilateral Solution With Initial Conditions (First Order): y[n] - a*y[n - 1] = x[n], n >= 0` | `Y_+(z) = (X_+(z) + a*y[-1])/(1 - a*z**(-1))` |
| 766 | `049a393a` | `Rule` | `Zero-Input and Zero-State Response` | `Y_+(z) = (initial-condition polynomial)/A(z) + (B(z)/A(z))*X_+(z); the first term is the zero-input response, the second the zero-state response` |
| 767 | `2b84db5d` | `Rule` | `Natural and Forced Response` | `natural response = terms with the poles of H(z); forced response = terms with the poles of X(z) (poles cancelling give a disappearing natural mode)` |
| 768 | `4492e156` | `Rule` | `Fibonacci Recurrence via Z: F[n] = F[n - 1] + F[n - 2], F[0] = 0, F[1] = 1` | `F(z) = z**(-1)/(1 - z**(-1) - z**(-2)) = z/(z**2 - z - 1), F[n] = (phi**n - (-1/phi)**n)/sqrt(5), phi = (1 + sqrt(5))/2` |
| 769 | `2e004b4d` | `Rule` | `Growth Recursion (Compound Interest): y[n] = (1 + r)*y[n - 1] + x[n]` | `H(z) = 1/(1 - (1 + r)*z**(-1)), pole at 1 + r (not BIBO stable for r > 0)` |
| 770 | `5e70c778` | `Rule` | `Moving Average: y[n] = (1/M)*sum_(k=0..M-1) x[n - k]` | `H(z) = (1 - z**(-M))/(M*(1 - z**(-1))), zeros at the M-th roots of unity except z = 1` |
| 771 | `c68bbc9e` | `Rule` | `Accumulator (Discrete Integrator): y[n] = y[n - 1] + x[n]` | `H(z) = 1/(1 - z**(-1)) = z/(z - 1), pole at z = 1` |
| 772 | `9569c8cd` | `Rule` | `Trapezoidal Integrator: y[n] = y[n - 1] + (T/2)*(x[n] + x[n - 1])` | `H(z) = (T/2)*(1 + z**(-1))/(1 - z**(-1)) (bilinear image of 1/s)` |
| 773 | `2d583cb5` | `Rule` | `Backward-Difference Differentiator: y[n] = (x[n] - x[n - 1])/T` | `H(z) = (1 - z**(-1))/T, \|H(e**(i*w))\| = (2/T)*\|sin(w/2)\|` |
| 774 | `68c19a18` | `Rule` | `Central-Difference Differentiator: y[n] = (x[n + 1] - x[n - 1])/(2*T)` | `H(z) = (z - z**(-1))/(2*T), H(e**(i*w)) = i*sin(w)/T` |
| 775 | `227ab79d` | `Rule` | `Leaky Integrator / Exponential Smoothing: y[n] = (1 - alpha)*y[n - 1] + alpha*x[n]` | `H(z) = alpha/(1 - (1 - alpha)*z**(-1)), pole 1 - alpha, DC gain 1, 3 dB cutoff cos(w_c) = 1 - alpha**2/(2*(1 - alpha))` |
| 776 | `b5b7b7bc` | `Rule` | `Feedforward Comb: y[n] = x[n] + g*x[n - D]` | `H(z) = 1 + g*z**(-D), zeros at z = (-g)**(1/D)*e**(i*2*pi*k/D)` |
| 777 | `26e66044` | `Rule` | `Feedback (IIR) Comb: y[n] = x[n] + g*y[n - D]` | `H(z) = 1/(1 - g*z**(-D)), poles at \|g\|**(1/D)*e**(i*2*pi*k/D) (stable iff \|g\| < 1)` |
| 778 | `38525ada` | `Rule` | `DC Blocker` | `H(z) = (1 - z**(-1))/(1 - R*z**(-1)), 0 < R < 1 (R near 1), zero at DC and pole at R` |
| 779 | `71bdaa0b` | `Rule` | `Notch Filter` | `H(z) = (1 - 2*cos(w0)*z**(-1) + z**(-2))/(1 - 2*R*cos(w0)*z**(-1) + R**2*z**(-2)) with zeros on the unit circle at e**(+-i*w0) and poles at R*e**(+-i*w0)` |
| 780 | `ed714218` | `Rule` | `Resonator` | `H(z) = 1/(1 - 2*R*cos(w0)*z**(-1) + R**2*z**(-2)), peak near w0 for R close to 1` |
| 781 | `53d1692f` | `Rule` | `First-Order All-Pass` | `H(z) = (z**(-1) - a*)/(1 - a*z**(-1)), \|a\| < 1, \|H(e**(i*w))\| = 1 for all w; pole at a, zero at 1/a*` |
| 782 | `adfbe9cc` | `Rule` | `General All-Pass` | `H_ap(z) = z**(-N)*A*(1/z*)/A(z) = prod_k (z**(-1) - p_k*)/(1 - p_k*z**(-1)) for A(z) = prod (1 - p_k*z**(-1)); \|H_ap\| = 1 on \|z\| = 1` |
| 783 | `c990843b` | `Rule` | `All-Pass Properties` | `poles and zeros are reflections about the unit circle; \|H_ap\| < 1 for \|z\| > 1 and > 1 for \|z\| < 1 when stable; phase is strictly decreasing and group delay positive; a cascade of all-pass sections is all-pass` |
| 784 | `c77fc48c` | `Rule` | `Minimum-Phase System` | `all poles and zeros inside \|z\| < 1 (stable causal with stable causal inverse); among systems with the same \|H(e**(i*w))\| it has the smallest group delay and the most energy concentrated near n = 0` |
| 785 | `976424c2` | `Rule` | `Maximum-Phase System` | `all zeros outside \|z\| = 1 (FIR: time-reverse of a minimum-phase FIR)` |
| 786 | `1e18de04` | `Rule` | `Minimum-Phase / All-Pass Decomposition` | `H(z) = H_min(z)*H_ap(z), where H_min has every zero of H reflected inside the unit circle and H_ap collects the reflected zeros` |
| 787 | `0ea25e7e` | `Rule` | `Magnitude-Equivalent Systems` | `reflecting a zero z_0 to 1/z_0* multiplies \|H(e**(i*w))\| by the constant \|z_0\| (changes only the phase and energy delay)` |
| 788 | `0d2fc295` | `Rule` | `Linear-Phase FIR Symmetry` | `h[n] = h[M - n] (symmetric) or h[n] = -h[M - n] (antisymmetric) give H(e**(i*w)) = e**(-i*w*M/2)*A(w) (symmetric) or i*e**(-i*w*M/2)*A(w) (antisymmetric) with real amplitude A(w)` |
| 789 | `923889f1` | `Rule` | `Linear-Phase Type I` | `symmetric, M even; A(w) = h[M/2] + 2*sum_(k=1..M/2) h[M/2 - k]*cos(k*w); no forced zeros` |
| 790 | `e700cca8` | `Rule` | `Linear-Phase Type II` | `symmetric, M odd; A(w) = 2*sum_(k=1..(M+1)/2) h[(M+1)/2 - k]*cos(w*(k - 1/2)); forced zero at z = -1 (cannot be a highpass)` |
| 791 | `87428633` | `Rule` | `Linear-Phase Type III` | `antisymmetric, M even; A(w) = 2*sum_(k=1..M/2) h[M/2 - k]*sin(k*w); forced zeros at z = 1 and z = -1 (Hilbert transformers, differentiators)` |
| 792 | `d600b1e5` | `Rule` | `Linear-Phase Type IV` | `antisymmetric, M odd; A(w) = 2*sum_(k=1..(M+1)/2) h[(M+1)/2 - k]*sin(w*(k - 1/2)); forced zero at z = 1 (cannot be a lowpass)` |
| 793 | `958df450` | `Rule` | `Linear-Phase Zero Constellations` | `zeros of a linear-phase FIR occur in reciprocal and conjugate sets (z_0, 1/z_0, z_0*, 1/z_0*); real zeros off the unit circle come in pairs (r, 1/r), zeros on the unit circle may be single` |
| 794 | `64af83cb` | `Rule` | `Constant Group Delay` | `linear-phase FIR of length M + 1 has group delay M/2 samples (integer for M even, half-integer for M odd)` |
| 795 | `e718f837` | `Rule` | `Generalized Linear Phase` | `H(e**(i*w)) = A(w)*e**(i*(beta - alpha*w)) with alpha = M/2 and beta = 0 or pi/2 (types I-IV), constant group delay alpha` |
| 796 | `c7bb1529` | `Rule` | `Direct Form I` | `separate delay line for the feedforward (b_k) and feedback (a_k) parts: M + N delays` |
| 797 | `48965549` | `Rule` | `Direct Form II (Canonical)` | `shared delay line w[n] = x[n] - sum a_k*w[n - k], y[n] = sum b_k*w[n - k]: max(M, N) delays` |
| 798 | `761d484c` | `Rule` | `Transposed Direct Forms` | `reversing all branches of a signal-flow graph and swapping input and output preserves the transfer function; transposed DF-II has state updates s_k[n + 1] = b_k*x[n] - a_k*y[n] + s_(k+1)[n]` |
| 799 | `364ce577` | `Rule` | `Cascade Form` | `H(z) = G*prod_(j=1..J) (1 + b_(1j)*z**(-1) + b_(2j)*z**(-2))/(1 + a_(1j)*z**(-1) + a_(2j)*z**(-2)) (second-order sections, SOS); pairing poles with nearest zeros and ordering by pole radius reduces overflow and noise` |
| 800 | `974af204` | `Rule` | `Parallel Form` | `H(z) = c + sum_k (r_k)/(1 - p_k*z**(-1)) (real-coefficient sections combine conjugate pairs); partial-fraction implementation` |
| 801 | `b7c4129f` | `Rule` | `Lattice FIR Structure` | `A_m(z) = A_(m-1)(z) + k_m*z**(-m)*A_(m-1)(1/z) (step-up recursion) with reflection coefficients k_m; the all-pole lattice implements 1/A_n(z) and is stable iff \|k_m\| < 1` |
| 802 | `659f444b` | `Rule` | `Lattice-Ladder (Gray-Markel) IIR` | `all-pole lattice with tap weights c_m on the backward signals realizes a general rational H(z) = B(z)/A(z)` |
| 803 | `799b01da` | `Rule` | `Frequency-Sampling Structure` | `FIR H(z) = ((1 - z**(-N))/N)*sum_(k=0..N-1) H[k]/(1 - e**(i*2*pi*k/N)*z**(-1)) (comb in series with parallel resonators; poles cancelled by comb zeros exactly in theory)` |
| 804 | `b75a3f28` | `Rule` | `State-Space Realization: x[n + 1] = A*x[n] + B*u[n], y[n] = C*x[n] + D*u[n]` | `H(z) = C*(z*I - A)**(-1)*B + D; the realization is not unique (similarity transformations T: (T**(-1)*A*T, T**(-1)*B, C*T, D))` |
| 805 | `154ddd8a` | `Rule` | `Controllable Canonical Form` | `for H(z) = (b_1*z**(n-1) + ... + b_n)/(z**n + a_1*z**(n-1) + ... + a_n): A = companion matrix with last row (-a_n, ..., -a_1) (first rows shifted identity), B = e_n, C = (b_n, ..., b_1)` |
| 806 | `49b6673c` | `Rule` | `Observable Canonical Form` | `the transpose (A^T, C^T, B^T, D) realizes the same transfer function` |
| 807 | `edc2bba6` | `Rule` | `Coefficient Quantization Sensitivity` | `pole movement dp_k/da_j = -p_k**(N - j)/prod_(l != k) (p_k - p_l), large when poles cluster; hence high-order direct forms are replaced by cascade or parallel forms` |
| 808 | `d81ce8ea` | `Rule` | `Roundoff Noise in Direct Form` | `noise power gain sum_n h_e[n]**2 where h_e is the impulse response from each rounding point to the output` |
| 809 | `6417541b` | `Rule` | `Limit Cycles` | `zero-input oscillations caused by quantization in recursive filters (granular and overflow types); saturation arithmetic removes overflow oscillations in second-order sections that satisfy the Ebert-Mazo-Taylor condition` |
| 810 | `b5caa4e5` | `Rule` | `Frequency Response of FIR Moving Average` | `H(e**(i*w)) = e**(-i*w*(M - 1)/2)*sin(M*w/2)/(M*sin(w/2)) (Dirichlet kernel), nulls at w = 2*pi*k/M` |
| 811 | `283ce31b` | `Rule` | `Group Delay Formula` | `tau_g(w) = Re(sum_n n*h[n]*e**(-i*w*n)/H(e**(i*w))); for a rational H(z) = K*prod(z - z_k)/prod(z - p_k) with N_z zeros and N_p poles (origin included), tau_g(w) = (N_p - N_z)/2 + (1/2)*[sum_k (1 - \|p_k\|**2)/\|e**(i*w) - p_k\|**2 - sum_k (1 - \|z_k\|**2)/\|e**(i*w) - z_k\|**2]` |
| 812 | `b2c8d307` | `Rule` | `Group Delay of a First-Order All-Pass` | `tau_g(w) = (1 - a**2)/(1 + a**2 - 2*a*cos(w)) for H(z) = (z**(-1) - a)/(1 - a*z**(-1)), real a` |
| 813 | `4bb5ba94` | `Rule` | `Bounded-Real and Positive-Real` | `H(z) is bounded-real (\|H\| <= 1 on \|z\| >= 1) iff passive/contractive; the discrete bounded-real lemma gives an LMI in the state-space (A, B, C, D) realization` |
| 814 | `22b333d6` | `Rule` | `Energy and H2 Norm` | `\|\|H\|\|_2**2 = sum_n \|h[n]\|**2 = (1/(2*pi))*integral(-pi..pi) \|H(e**(i*w))\|**2 dw = trace(D*D^T + C*P*C^T) with P solving A*P*A^T - P = -B*B^T (stable A)` |
| 815 | `818480d0` | `Rule` | `H-infinity Norm` | `\|\|H\|\|_inf = sup_w \|H(e**(i*w))\|; submultiplicative under cascade and equals the l2-induced gain` |
| 816 | `3642a253` | `Rule` | `Spectral Factorization of a Rational Spectrum` | `S(z) = sigma**2*B(z)*B(1/z)/(A(z)*A(1/z)) with B, A minimum-phase (zeros and poles inside the unit circle); the factor sigma**2*B(z)/A(z) is the innovations (whitening) filter` |


#### P06.C06 Digital Filter Design  (leaves 817..858, 42 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 817 | `28eac0e4` | `Rule` | `Impulse Invariance` | `h[n] = T*h_c(n*T); for H_c(s) = sum_k A_k/(s - p_k): H(z) = sum_k A_k*T/(1 - e**(p_k*T)*z**(-1)); poles map by z_k = e**(p_k*T), zeros do not map by the same rule` |
| 818 | `c4c91b88` | `Rule` | `Impulse Invariance Aliasing` | `H(e**(i*w)) = sum_(k=-inf..inf) H_c(i*(w + 2*pi*k)/T); the design is only suitable for band-limited (lowpass, bandpass) responses, not for highpass` |
| 819 | `c5c48459` | `Rule` | `Step Invariance (ZOH Equivalent)` | `H(z) = (1 - z**(-1))*sum over the poles p of H_c(s)/s of Res_(s = p)[(H_c(s)/s)/(1 - e**(s*T)*z**(-1))] (equivalently (1 - z**(-1))*Z{step response of H_c sampled at n*T})` |
| 820 | `9975d9bb` | `Rule` | `Bilinear Transform` | `s = (2/T)*(1 - z**(-1))/(1 + z**(-1)), z = (1 + s*T/2)/(1 - s*T/2); maps Re(s) < 0 to \|z\| < 1 and the axis s = i*W to the unit circle exactly once (no aliasing)` |
| 821 | `34bf4945` | `Rule` | `Bilinear Frequency Warping` | `W = (2/T)*tan(w/2), w = 2*arctan(W*T/2) (digital w in (-pi, pi) <-> analog W in (-inf, inf)); low frequencies map nearly linearly (W*T ~ w)` |
| 822 | `5d0eccb4` | `Rule` | `Bilinear Prewarping` | `to place the analog critical frequency W_c at the digital w_c, design with W_c' = (2/T)*tan(w_c/2); equivalently use s = (W_c/tan(w_c/2))*(1 - z**(-1))/(1 + z**(-1))` |
| 823 | `09f837c5` | `Rule` | `Bilinear` | `Analog Zeros at Infinity: analog zeros at s = inf map to z = -1 (Nyquist), giving factors (1 + z**(-1)) in the numerator` |
| 824 | `f204b4e2` | `Rule` | `Bilinear Order Counting` | `an N-th order analog all-pole lowpass becomes an N-th order digital filter with N zeros at z = -1` |
| 825 | `0a192be6` | `Rule` | `Backward Euler (Backward Difference) Map` | `s = (1 - z**(-1))/T, z = 1/(1 - s*T); maps the left half-plane into the disc \|z - 1/2\| < 1/2 (stable but poles squeezed toward the origin); the axis s = i*W maps to the circle \|z - 1/2\| = 1/2` |
| 826 | `badacf2a` | `Rule` | `Forward Euler (Forward Difference) Map` | `s = (z - 1)/T, z = 1 + s*T; maps the left half-plane to Re(z) < 1, so stable analog poles can map outside the unit circle (stability not preserved)` |
| 827 | `65e601b5` | `Rule` | `Matched-Z Method` | `poles and finite zeros s = q map to z = e**(q*T); zeros at s = inf are placed at z = -1 (or omitted), and the gain is matched at a reference frequency (usually DC)` |
| 828 | `b69a33e2` | `Rule` | `First-Order Lowpass via Bilinear (Prewarped)` | `K = tan(w_c/2): H(z) = K*(1 + z**(-1))/((1 + K) + (K - 1)*z**(-1)), DC gain 1, \|H(e**(i*w_c))\|**2 = 1/2` |
| 829 | `a9f7fa68` | `Rule` | `Second-Order Butterworth Lowpass via Bilinear (Prewarped)` | `K = tan(w_c/2): H(z) = K**2*(1 + z**(-1))**2/((1 + sqrt(2)*K + K**2) + 2*(K**2 - 1)*z**(-1) + (1 - sqrt(2)*K + K**2)*z**(-2)), DC gain 1, \|H(e**(i*w_c))\|**2 = 1/2` |
| 830 | `117ad9d1` | `Rule` | `Butterworth Analog Prototype` | `\|H_c(i*W)\|**2 = 1/(1 + (W/W_c)**(2*N)); poles s_k = W_c*e**(i*pi*(2*k + N - 1)/(2*N)), k = 1..N (left half-plane), maximally flat at W = 0` |
| 831 | `83f434c3` | `Rule` | `Butterworth Order` | `N >= log((10**(A_s/10) - 1)/(10**(A_p/10) - 1))/(2*log(W_s/W_p)) for passband attenuation A_p dB at W_p and stopband attenuation A_s dB at W_s` |
| 832 | `cb586ed7` | `Rule` | `Chebyshev Type I` | `\|H_c(i*W)\|**2 = 1/(1 + eps**2*T_N(W/W_p)**2), equiripple passband, monotone stopband; N >= arccosh(sqrt((10**(A_s/10) - 1)/(10**(A_p/10) - 1)))/arccosh(W_s/W_p), eps = sqrt(10**(A_p/10) - 1)` |
| 833 | `1ffa081c` | `Rule` | `Chebyshev Type II (Inverse Chebyshev)` | `\|H_c(i*W)\|**2 = 1/(1 + 1/(eps**2*T_N(W_s/W)**2)), monotone passband, equiripple stopband, finite zeros on the imaginary axis` |
| 834 | `b8d77872` | `Rule` | `Elliptic (Cauer)` | `\|H_c(i*W)\|**2 = 1/(1 + eps**2*R_N(xi, W/W_p)**2) with R_N an elliptic rational function; equiripple in both bands, minimum order for given specifications, transition steepest` |
| 835 | `737c805b` | `Rule` | `Bessel Prototype` | `H_c(s) = theta_N(0)/theta_N(s/W_0) with reverse Bessel polynomial theta_N; maximally flat group delay at W = 0 (the bilinear transform does not preserve the flat delay)` |
| 836 | `3eb7a118` | `Rule` | `Lowpass-to-Lowpass Digital Transformation: Z**(-1)` | `(z**(-1) - alpha)/(1 - alpha*z**(-1)) with alpha = sin((w_p - w_c)/2)/sin((w_p + w_c)/2) maps a prototype lowpass of cutoff w_p to cutoff w_c (all-pass substitution)` |
| 837 | `017c937c` | `Rule` | `Lowpass-to-Highpass Digital Transformation: Z**(-1)` | `-(z**(-1) + alpha)/(1 + alpha*z**(-1)) with alpha = -cos((w_p + w_c)/2)/cos((w_p - w_c)/2) (prototype cutoff w_p, highpass cutoff w_c)` |
| 838 | `2e0e42bc` | `Rule` | `Lowpass-to-Bandpass and Bandstop Digital Transformations: Z**(-1)` | `second-order all-pass in z**(-1) (Constantinides), with parameters from the band edges w_1, w_2: alpha = cos((w_2 + w_1)/2)/cos((w_2 - w_1)/2)` |
| 839 | `552441d0` | `Rule` | `Window Method (FIR)` | `h[n] = h_d[n]*w[n], h_d[n] = sin(w_c*(n - M/2))/(pi*(n - M/2)) for the ideal linear-phase lowpass of cutoff w_c, w[n] a window of length M + 1; the frequency response is the periodic convolution of the ideal response with W(e**(i*w))` |
| 840 | `6e876ce3` | `Rule` | `Gibbs Phenomenon` | `truncating the ideal response with a rectangular window leaves a peak overshoot of about 8.95 percent of the jump, independent of M` |
| 841 | `e8034ada` | `Rule` | `Window Properties (approx., M + 1 taps)` | `rectangular peak sidelobe -13 dB, minimum stopband attenuation 21 dB; Hann -31 dB / 44 dB; Hamming -41 dB / 53 dB; Blackman -57 dB / 74 dB; transition width about 1.8*pi/M, 6.2*pi/M, 6.6*pi/M, 11*pi/M respectively` |
| 842 | `e2b90c56` | `Rule` | `Kaiser Window` | `w[n] = I_0(beta*sqrt(1 - ((n - M/2)/(M/2))**2))/I_0(beta), 0 <= n <= M; beta = 0.1102*(A - 8.7) for A > 50, 0.5842*(A - 21)**0.4 + 0.07886*(A - 21) for 21 <= A <= 50, 0 for A < 21` |
| 843 | `ed837d7c` | `Rule` | `Kaiser Order Estimate` | `M ~ (A - 8)/(2.285*Delta_w) for stopband attenuation A dB and transition width Delta_w (rad/sample)` |
| 844 | `23089600` | `Rule` | `Parks-McClellan (Remez) Equiripple Design` | `minimizes the weighted Chebyshev error max \|W(w)*(A(w) - D(w))\| over the bands; by the alternation theorem the optimum amplitude (r + 1 cosine/sine coefficients) has at least r + 2 extremal frequencies of alternating error sign` |
| 845 | `f04110ba` | `Rule` | `Kaiser FIR Order Estimate (Equiripple)` | `M ~ (-10*log10(delta_1*delta_2) - 13)/(14.6*Delta_f) with Delta_f = Delta_w/(2*pi) (passband ripple delta_1, stopband ripple delta_2)` |
| 846 | `e92ec576` | `Rule` | `Least-Squares FIR Design` | `minimize integral W(w)*\|A(w) - D(w)\|**2 dw; closed-form (weighted normal equations, Toeplitz plus Hankel structure); optimal in energy but not equiripple` |
| 847 | `ddf216ec` | `Rule` | `Frequency-Sampling FIR Design` | `choose H[k] on the grid w_k = 2*pi*k/N (with linear-phase constraints), h[n] = (1/N)*sum H[k]*e**(i*2*pi*k*n/N); transition samples reduce stopband ripple` |
| 848 | `c7ecf107` | `Rule` | `Ideal Hilbert Transformer` | `h[n] = 2/(pi*n) for n odd, 0 for n even (equivalently (2/(pi*n))*sin**2(pi*n/2)), H(e**(i*w)) = -i*sgn(w) on (-pi, pi); realized by type III or IV FIR` |
| 849 | `07017c4e` | `Rule` | `Ideal Digital Differentiator` | `H(e**(i*w)) = i*w on (-pi, pi), h[n] = cos(pi*n)/n for n != 0 and h[0] = 0` |
| 850 | `77e87548` | `Rule` | `Ideal Fractional Delay` | `H(e**(i*w)) = e**(-i*w*D), h[n] = sinc(n - D) = sin(pi*(n - D))/(pi*(n - D)); FIR approximations use windowing or Lagrange interpolation; IIR approximation: Thiran all-pass` |
| 851 | `802f0be0` | `Rule` | `Thiran All-Pass Fractional Delay` | `H(z) = z**(-N)*A(1/z)/A(z), A(z) = 1 + sum_(k=1..N) a_k*z**(-k), a_k = (-1)**k*C(N,k)*prod_(n=0..N) (D - N + n)/(D - N + k + n); maximally flat group delay equal to D at w = 0; stable for D > N - 1` |
| 852 | `1623752f` | `Rule` | `Thiran First Order` | `a_1 = -(D - 1)/(D + 1), H(z) = (a_1 + z**(-1))/(1 + a_1*z**(-1)), group delay at w = 0 equal to D` |
| 853 | `ae6e1bcb` | `Rule` | `Raised-Cosine / Nyquist Pulse Condition` | `p[n] with sum_k P(e**(i*(w - 2*pi*k/M))) = const (Nyquist(M) filter) <-> p[M*n] = delta[n] (zero ISI at the symbol rate)` |
| 854 | `436b1df0` | `Rule` | `Digital Resonator Design (Pole Placement)` | `poles at r*e**(+-i*w0) with r = 1 - B/2 (B the 3 dB bandwidth in rad/sample, approximate for small B)` |
| 855 | `967ffcf8` | `Rule` | `Notch Bandwidth Design` | `zeros at e**(+-i*w0), poles at r*e**(+-i*w0), r ~ 1 - B/2; the 3 dB notch width is approximately B` |
| 856 | `24cf7080` | `Rule` | `Peaking and Shelving Filters (Audio EQ Biquads)` | `H(z) = (b_0 + b_1*z**(-1) + b_2*z**(-2))/(a_0 + a_1*z**(-1) + a_2*z**(-2)) derived from analog prototypes by bilinear transform with prewarping at the center frequency` |
| 857 | `c5120275` | `Rule` | `Zero-Phase Filtering` | `forward-backward filtering y = reverse(filter(h, reverse(filter(h, x)))) has frequency response \|H(e**(i*w))\|**2 (zero phase, squared magnitude, doubled order effective), requires non-causal batch processing` |
| 858 | `c22f376c` | `Rule` | `Spectral Transformations Preserve Stability: any substitution Z**(-1)` | `all-pass function maps the unit disc to itself and preserves stability; non-all-pass substitutions generally do not` |


#### P06.C07 Multirate Systems, Sampled-Data Systems and Digital Control  (leaves 859..921, 63 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 859 | `6ce387bb` | `Rule` | `Noble Identity for Decimation` | `(down M) following a filter H(z**M) equals the filter H(z) following (down M); filtering by H(z**M) before decimation costs M times more than H(z) after` |
| 860 | `86b7b1b6` | `Rule` | `Noble Identity for Interpolation` | `a filter H(z) preceding an expander (up L) equals the expander followed by the filter H(z**L)` |
| 861 | `5b1e962c` | `Rule` | `Type I Polyphase Decomposition` | `H(z) = sum_(k=0..M-1) z**(-k)*E_k(z**M), E_k(z) = sum_n h[M*n + k]*z**(-n)` |
| 862 | `edeea2e3` | `Rule` | `Type II Polyphase Decomposition` | `H(z) = sum_(k=0..M-1) z**(-(M - 1 - k))*R_k(z**M), R_k = E_(M-1-k)` |
| 863 | `96ce3028` | `Rule` | `Polyphase Decimator` | `y[m] = sum_k (E_k * x_k)[m] with x_k[m] = x[M*m - k]; every branch runs at the low rate, cutting computation by about M` |
| 864 | `f9723773` | `Rule` | `Polyphase Interpolator` | `the L polyphase components of the interpolation filter run at the low rate and their outputs are interleaved (commutator)` |
| 865 | `a88bb92f` | `Rule` | `Sample-Rate Conversion by L/M` | `expander (up L), lowpass filter H(z) of gain L and cutoff min(pi/L, pi/M), decimator (down M); output Y(z) = (1/M)*sum_(k=0..M-1) G(W_M**k*z**(1/M)) with G(z) = H(z)*X(z**L), W_M = e**(-i*2*pi/M)` |
| 866 | `2264bdcf` | `Rule` | `Spectrum After Expansion: x_up[n] = x[n/L]` | `X_up(e**(i*w)) = X(e**(i*w*L)): L compressed images of the baseband in (-pi, pi)` |
| 867 | `823483ae` | `Rule` | `Spectrum After Decimation: y[n] = x[M*n]` | `Y(e**(i*w)) = (1/M)*sum_(k=0..M-1) X(e**(i*(w - 2*pi*k)/M)): aliasing unless X is band-limited to \|w\| < pi/M` |
| 868 | `0bbf70a2` | `Rule` | `CIC (Cascaded Integrator-Comb) Filter` | `H(z) = ((1 - z**(-R*M))/(1 - z**(-1)))**N (decimation factor R, differential delay M, N stages); multiplier-free, DC gain (R*M)**N` |
| 869 | `eb76fd27` | `Rule` | `CIC Frequency Response` | `\|H(e**(i*w))\| = \|sin(w*R*M/2)/sin(w/2)\|**N, nulls at w = 2*pi*k/(R*M) (the aliasing bands folded onto the baseband after decimation by R)` |
| 870 | `5c1da32b` | `Rule` | `CIC Register Growth (Hogenauer)` | `output word length B_in + ceil(N*log2(R*M)) bits; integrators may overflow harmlessly in two's-complement arithmetic because the combined result is modulo-consistent` |
| 871 | `e999f58c` | `Rule` | `Half-Band Filter: h[2*n] = 0 for n != 0 and h[0] = 1/2` | `H(z) + H(-z) = 1; for zero-phase half-band A(w) + A(pi - w) = 1, so passband and stopband edges are symmetric about pi/2 and the stopband and passband ripples are equal` |
| 872 | `ee31eaa3` | `Rule` | `Nyquist (L-th Band) Filter` | `h[L*n] = delta[n] (up to scale) <-> sum_(k=0..L-1) H(W_L**k*z) = L, W_L = e**(-i*2*pi/L)` |
| 873 | `a0cda931` | `Rule` | `Two-Channel Filter Bank (Analysis/Synthesis)` | `output = (1/2)*[H_0(z)*G_0(z) + H_1(z)*G_1(z)]*X(z) + (1/2)*[H_0(-z)*G_0(z) + H_1(-z)*G_1(z)]*X(-z) (distortion transfer T(z) plus aliasing term)` |
| 874 | `13fe931e` | `Rule` | `Alias Cancellation Conditions` | `G_0(z) = H_1(-z) and G_1(z) = -H_0(-z) remove the X(-z) term identically` |
| 875 | `6ef1090f` | `Rule` | `Perfect Reconstruction Condition` | `T(z) = (1/2)*[H_0(z)*H_1(-z) - H_1(z)*H_0(-z)] = c*z**(-d) (pure delay) after alias cancellation` |
| 876 | `df4d8eb8` | `Rule` | `QMF (Quadrature Mirror) Filters` | `H_1(z) = H_0(-z), G_0 = H_0(z), G_1 = -H_0(-z); alias-free, T(z) = (1/2)*(H_0(z)**2 - H_0(-z)**2), exact PR only for trivial (two-tap) FIR cases` |
| 877 | `d91ad010` | `Rule` | `Conjugate Quadrature (Orthogonal PR) Filters` | `H_1(z) = -z**(-(L - 1))*H_0(-1/z), G_0(z) = z**(-(L - 1))*H_0(1/z), G_1(z) = z**(-(L - 1))*H_1(1/z) (L even); PR iff \|H_0(e**(i*w))\|**2 + \|H_0(e**(i*(w + pi)))\|**2 = 2 (power complementary)` |
| 878 | `1af6996d` | `Rule` | `Haar Filter Bank Example` | `H_0(z) = (1 + z**(-1))/sqrt(2), H_1(z) = (1 - z**(-1))/sqrt(2); \|H_0\|**2 + \|H_1\|**2 = 2 on the unit circle and the bank reconstructs with delay 1` |
| 879 | `5e13807e` | `Rule` | `Polyphase Matrix Form of PR` | `E(z) the 2x2 analysis polyphase matrix, R(z) the synthesis matrix: R(z)*E(z) = z**(-d)*I is PR; paraunitary E(z) (E~(z)*E(z) = I) gives orthogonal banks, lossless lattices parametrize them` |
| 880 | `caaabccb` | `Rule` | `Lifting Scheme` | `any two-channel PR FIR filter bank factors into lifting steps (predict P, update U): s = x_even + U(d), d = x_odd - P(x_even) (inverse trivially by reversing signs)` |
| 881 | `2ccf7e12` | `Rule` | `Zero-Order-Hold Equivalent (Step-Invariant)` | `G(z) = (1 - z**(-1))*Z{G(s)/s} = ((z - 1)/z)*Z{L**(-1){G(s)/s}(t = n*T)}; exact for piecewise-constant inputs` |
| 882 | `687823f0` | `Rule` | `ZOH State-Space Equivalent` | `x[n + 1] = A_d*x[n] + B_d*u[n], A_d = e**(A*T), B_d = integral(0..T) e**(A*tau) dtau * B, C_d = C, D_d = D; G(z) = C*(z*I - A_d)**(-1)*B_d + D` |
| 883 | `dbe84d7b` | `Rule` | `Matrix Exponential Block Trick` | `exp([[A, B], [0, 0]]*T) = [[A_d, B_d], [0, I]] (computes A_d and B_d simultaneously)` |
| 884 | `7f26fba4` | `Rule` | `ZOH Equivalent For Invertible A` | `B_d = A**(-1)*(A_d - I)*B` |
| 885 | `bd297111` | `Rule` | `Tustin (Bilinear) State-Space Equivalent` | `A_d = (I - h*A/2)**(-1)*(I + h*A/2), B_d = sqrt(h)*(I - h*A/2)**(-1)*B, C_d = sqrt(h)*C*(I - h*A/2)**(-1), D_d = D + (h/2)*C*(I - h*A/2)**(-1)*B` |
| 886 | `868fec2d` | `Rule` | `First-Order Hold Equivalent (Triangle Hold)` | `G(z) = ((z - 1)**2/(T*z))*Z{G(s)/s**2}, predictive (non-causal) or delayed variants` |
| 887 | `616c04a6` | `Rule` | `Sampled-Data Poles Under ZOH: the poles of G(z) are e**(p*T) for the poles p of G(s); the zeros of G(z) do not map by e**(q*T) in general (sampling zeros appear for relative degree >= 2 and tend to the zeros of the ZOH polynomial as T` | `0)` |
| 888 | `3334fa58` | `Rule` | `Sampling Zeros (Astrom-Hagander-Sternby): for G(s) of relative degree r, as T` | `0 the extra discrete zeros approach the roots of the Euler-Frobenius-type polynomial: r = 2: z = -1; r = 3: z = -2 +- sqrt(3) (one outside the unit circle)` |
| 889 | `6458a2d1` | `Rule` | `Modified Z-Transform` | `F(z, m) = sum_(n>=0) f((n + m)*T)*z**(-n), 0 <= m < 1; example f(t) = e**(-a*t): F(z, m) = e**(-a*m*T)*z/(z - e**(-a*T))` |
| 890 | `79aa251a` | `Rule` | `Delayed Sampling With Fractional Delay` | `for a delay tau = (l + theta)*T with 0 < theta < 1, Z{f(n*T - tau)}(z) = z**(-(l + 1))*F(z, 1 - theta); an integer delay d contributes z**(-d) (poles at the origin)` |
| 891 | `086724df` | `Rule` | `Delay Systems in Closed Loop` | `a plant G(z)*z**(-d) has characteristic polynomial A(z)*z**d + K*B(z); each unit of delay adds a pole at the origin and tightens the stability margin` |
| 892 | `fe7a72e1` | `Rule` | `Pulse Transfer Function of Cascaded Sampled Elements` | `G_1(z)*G_2(z) if a sampler separates them; Z{G_1(s)*G_2(s)} (a single transform of the product) if not` |
| 893 | `3574b973` | `Rule` | `Closed-Loop Sampled Transfer Function` | `T(z) = C(z)*G(z)/(1 + C(z)*G(z)) for unity feedback with sampler and ZOH inside the loop` |
| 894 | `6bb03640` | `Rule` | `Discrete PID (Positional Form)` | `u[n] = K_p*e[n] + K_i*T*sum_(k=0..n) e[k] + (K_d/T)*(e[n] - e[n - 1]); C(z) = K_p + K_i*T*z/(z - 1) + (K_d/T)*(z - 1)/z (backward-rectangle integral and backward difference)` |
| 895 | `7d5c3a1b` | `Rule` | `Discrete PID (Velocity Form)` | `u[n] - u[n - 1] = K_p*(e[n] - e[n - 1]) + K_i*T*e[n] + (K_d/T)*(e[n] - 2*e[n - 1] + e[n - 2]) (incremental, anti-windup friendly)` |
| 896 | `858d0cd8` | `Rule` | `Discrete PID With Tustin Integral` | `C(z) = K_p + K_i*(T/2)*(z + 1)/(z - 1) + (K_d/T)*(z - 1)/z (the derivative may be low-pass filtered by a first-order section with pole at e**(-T/T_f))` |
| 897 | `5789ea83` | `Rule` | `Deadbeat State Feedback` | `choose K so that A - B*K is nilpotent ((A - B*K)**n = 0), characteristic polynomial z**n; the state reaches zero in at most n steps for controllable (A, B)` |
| 898 | `b51d08df` | `Rule` | `Ackermann's Formula (Pole Placement)` | `K = [0 ... 0 1]*C_ctrb**(-1)*phi(A) with phi the desired characteristic polynomial and C_ctrb the controllability matrix` |
| 899 | `5112d12a` | `Rule` | `Output Deadbeat (Finite Settling) Design` | `choose the closed-loop transfer function M(z) = z**(-d)*(polynomial in z**(-1)) with d >= delay of G; controller D(z) = M(z)/(G(z)*(1 - M(z))); unstable poles and zeros of G must be kept in M (not cancelled)` |
| 900 | `34e8caed` | `Rule` | `Controllability Matrix` | `C = [B, A*B, ..., A**(n-1)*B] has rank n iff the pair (A, B) is controllable (every state reachable in n steps)` |
| 901 | `cfd2b223` | `Rule` | `Observability Matrix` | `O = [C; C*A; ...; C*A**(n-1)] has rank n iff (A, C) is observable (state recoverable from n outputs)` |
| 902 | `2f7d478d` | `Rule` | `PBH Test` | `(A, B) controllable iff rank [lambda*I - A, B] = n for every eigenvalue lambda of A; (A, C) observable iff rank [lambda*I - A; C] = n` |
| 903 | `d5ad8fd9` | `Rule` | `Gramians (Discrete)` | `W_c = sum_(k>=0) A**k*B*B^T*(A^T)**k solves A*W_c*A^T - W_c = -B*B^T; W_o = sum_(k>=0) (A^T)**k*C^T*C*A**k solves A^T*W_o*A - W_o = -C^T*C (stable A)` |
| 904 | `b77e2264` | `Rule` | `Minimal Realization` | `(A, B, C, D) is minimal iff controllable and observable iff C*(z*I - A)**(-1)*B has no pole-zero cancellation in the representation; the McMillan degree equals the dimension n` |
| 905 | `a96ce114` | `Rule` | `Kalman Decomposition` | `any realization splits into controllable-observable, controllable-unobservable, uncontrollable-observable and uncontrollable-unobservable parts; the transfer function only sees the first` |
| 906 | `d510c589` | `Rule` | `Discrete LQR (Algebraic Riccati)` | `u = -K*x with K = (R + B^T*P*B)**(-1)*B^T*P*A and P = A^T*P*A - A^T*P*B*(R + B^T*P*B)**(-1)*B^T*P*A + Q (DARE)` |
| 907 | `9fad8dfc` | `Rule` | `Discrete Kalman Filter` | `predict x^- = A*x + B*u, P^- = A*P*A^T + Q_w; update K = P^-*C^T*(C*P^-*C^T + R_v)**(-1), x = x^- + K*(y - C*x^-), P = (I - K*C)*P^-; steady-state P^- solves the dual DARE` |
| 908 | `0ac99d6e` | `Rule` | `Innovations Representation` | `the steady-state Kalman filter in predicted-state form whitens y: y[n] = H_i(z)*e[n] with H_i(z) = I + C*(z*I - A)**(-1)*A*K (K the steady-state filter gain), so S_yy(z) = H_i(z)*S_e*H_i(1/z)^T (minimum-phase factorization)` |
| 909 | `b84b569e` | `Rule` | `Root Locus (Discrete) Rules` | `the locus of 1 + K*G(z) = 0 follows the same angle and magnitude rules as in the s-plane (n - m asymptotes with centroid (sum p - sum z)/(n - m), angles (2*k + 1)*pi/(n - m), real-axis segments left of an odd number of real poles/zeros, breakaway where dK/dz = 0) but the stability boundary is the unit circle` |
| 910 | `dc8482e9` | `Rule` | `Critical Gain via Jury` | `the maximum stable gain K_max is the smallest K > 0 at which 1 + K*G(z) acquires a root on \|z\| = 1 (at z = 1, z = -1 or a complex pair) and equals the first violated Jury inequality` |
| 911 | `82d65353` | `Rule` | `Nyquist Criterion (Discrete)` | `N encirclements of -1 by G(e**(i*w)) (w from 0 to 2*pi) satisfy Z = N + P where P counts open-loop poles with \|z\| > 1 and Z closed-loop poles outside the unit circle` |
| 912 | `93f05f1d` | `Rule` | `Discrete Bode Plots by w-Transform` | `z = (1 + w*T/2)/(1 - w*T/2), w = i*v, v = (2/T)*tan(w_d*T/2); standard analog Bode design in the w-plane followed by mapping back` |
| 913 | `1b3c5d19` | `Rule` | `Sampling-Period Rules` | `a common choice is T between 0.1/w_b and 0.5/w_b for a dominant closed-loop bandwidth w_b (roughly 10 to 20 samples per rise time); anti-aliasing filtering must attenuate content above pi/T` |
| 914 | `fa784665` | `Rule` | `Zero-Order-Hold Phase Lag` | `the ZOH contributes approximately a delay of T/2 (frequency response e**(-i*w*T/2)*sinc(w*T/2)), reducing phase margin by w_c*T/2 radians at crossover` |
| 915 | `b9eff9ba` | `Rule` | `Smith Predictor (Discrete)` | `C_s(z) = C(z)/(1 + C(z)*G_0(z)*(1 - z**(-d))) for plant G_0(z)*z**(-d); removes the delay from the characteristic equation for a perfect plant model` |
| 916 | `480aa428` | `Rule` | `Internal Model Control (Discrete)` | `Q(z) approximates the plant inverse with a low-pass filter; C(z) = Q(z)/(1 - Q(z)*G_m(z)); right-half-plane (outside-unit-circle) zeros and delays must be factored out before inversion` |
| 917 | `583433ab` | `Rule` | `Dahlin's Controller` | `closed loop (1 - e**(-T/tau))*z**(-d - 1)/(1 - e**(-T/tau)*z**(-1)) for a first-order specification; ringing poles of D(z) appear when G has zeros near z = -1` |
| 918 | `7683939f` | `Rule` | `Ripple-Free Deadbeat Condition` | `intersample ripple vanishes iff the control signal u[n] settles to a constant in finite time, which requires the closed-loop numerator to contain the plant zeros (and an integrator in C or G for a nonzero steady-state input)` |
| 919 | `65a77051` | `Rule` | `Digital PLL Linear Model` | `loop filter F(z) = K_p + K_i/(1 - z**(-1)) and numerically controlled oscillator N(z) = z**(-1)/(1 - z**(-1)) with phase-detector gain K_d give open loop L(z) = K_d*F(z)*N(z) and closed-loop phase transfer H(z) = L(z)/(1 + L(z)) (type-2 loop, zero steady-state frequency error)` |
| 920 | `8ae11183` | `Rule` | `Time-Varying and Periodic Systems` | `for N-periodic A[n], the lifted (monodromy) matrix Phi = A[N - 1]*...*A[0] determines stability (spectral radius < 1)` |
| 921 | `4f050b05` | `Rule` | `Linear Switched Systems` | `a family of stable A_i need not be stable under arbitrary switching; a common quadratic Lyapunov function P (A_i^T*P*A_i - P < 0 for all i) guarantees stability` |


#### P06.C08 Algorithms Built on the Z-Transform: Goertzel, Chirp Z-Transform, DFT, Spectral Estimation  (leaves 922..947, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 922 | `7ed807f7` | `Rule` | `DFT From the Z-Transform` | `X[k] = X(e**(i*2*pi*k/N)) (N samples on the unit circle); the FFT factors z**N - 1 = (z**(N/2) - 1)*(z**(N/2) + 1) recursively (decimation in time and frequency)` |
| 923 | `47e58840` | `Rule` | `Goertzel Algorithm` | `s[n] = x[n] + 2*cos(2*pi*k/N)*s[n - 1] - s[n - 2] for n = 0..N - 1, then one more step with x[N] = 0, X[k] = s[N] - e**(-i*2*pi*k/N)*s[N - 1]; the resonator 1/(1 - 2*cos(2*pi*k/N)*z**(-1) + z**(-2)) needs 1 real multiply per sample` |
| 924 | `a1e9c8b0` | `Rule` | `Goertzel Transfer Function` | `H_k(z) = (1 - e**(-i*2*pi*k/N)*z**(-1))/(1 - 2*cos(2*pi*k/N)*z**(-1) + z**(-2)) = 1/(1 - e**(i*2*pi*k/N)*z**(-1)); the output at time N equals X[k]` |
| 925 | `e82e1dca` | `Rule` | `Generalized Goertzel (Non-Integer Frequency)` | `the same recursion with cos(w) in place of cos(2*pi*k/N) evaluates X(e**(i*w)) at one arbitrary w` |
| 926 | `9326f61c` | `Rule` | `Chirp Z-Transform (CZT)` | `X_k = sum_(n=0..N-1) x[n]*A**(-n)*W**(n*k), k = 0..M-1, evaluates X(z) on the spiral z_k = A*W**(-k); A = A_0*e**(i*theta_0), W = W_0*e**(-i*phi_0)` |
| 927 | `3b52f2ce` | `Rule` | `Bluestein Identity: n*k = (n**2 + k**2 - (k - n)**2)/2` | `X_k = W**(k**2/2)*sum_n [x[n]*A**(-n)*W**(n**2/2)]*W**(-(k - n)**2/2): one convolution with a chirp, computed by FFT of length >= N + M - 1 (O((N + M)*log(N + M)))` |
| 928 | `02b051d4` | `Rule` | `CZT Uses` | `zoom FFT (narrow-band analysis), evaluation of X(z) off the unit circle (pole/root finding), arbitrary-length DFT (prime N) through Bluestein, Fractional Fourier transform with A = 1, W = e**(-i*2*pi*alpha/N)` |
| 929 | `f47acd4d` | `Rule` | `Sliding DFT` | `S_k[n] = sum_(m=0..N-1) x[n - m]*e**(i*2*pi*k*m/N) obeys S_k[n] = e**(i*2*pi*k/N)*S_k[n - 1] + x[n] - x[n - N] (comb 1 - z**(-N) followed by the resonator 1/(1 - e**(i*2*pi*k/N)*z**(-1)))` |
| 930 | `e5d590fd` | `Rule` | `Zero-Padding Interpretation` | `padding x[n] with zeros to length L > N samples the same X(e**(i*w)) at L points (interpolation of the DTFT, not new information)` |
| 931 | `4526f080` | `Rule` | `Frequency Resolution and Windowing` | `the DTFT of the windowed finite record is X(e**(i*w)) convolved with W(e**(i*w)); mainlobe width sets resolution (about 4*pi/N for rectangular, wider for tapered windows)` |
| 932 | `279ab48a` | `Rule` | `Periodogram` | `P(w) = (1/N)*\|sum_(n=0..N-1) x[n]*e**(-i*w*n)\|**2 = sum_(k=-(N-1)..N-1) r^[k]*e**(-i*w*k) with biased autocorrelation estimate r^[k]; asymptotically unbiased, not consistent (variance ~ S(w)**2)` |
| 933 | `3be43a47` | `Rule` | `Welch / Bartlett Averaging` | `average K windowed periodograms of (overlapping) segments: variance reduced by about 1/K at the cost of frequency resolution` |
| 934 | `f5517a73` | `Rule` | `Blackman-Tukey Estimator` | `P_BT(w) = sum_(k=-M..M) w_l[k]*r^[k]*e**(-i*w*k), lag window w_l of length 2*M + 1 (smoothed periodogram)` |
| 935 | `73af9c58` | `Rule` | `Yule-Walker Equations` | `for AR(p) x[n] + sum_(k=1..p) a_k*x[n - k] = e[n]: r[m] + sum_k a_k*r[m - k] = sigma**2*delta[m] (m >= 0); S_xx(z) = sigma**2/(A(z)*A(1/z))` |
| 936 | `d8528f9c` | `Rule` | `Levinson-Durbin Recursion` | `k_m = -(r[m] + sum_(j=1..m-1) a_j^(m-1)*r[m - j])/E_(m-1), a_j^(m) = a_j^(m-1) + k_m*a_(m-j)^(m-1), a_m^(m) = k_m, E_m = (1 - k_m**2)*E_(m-1); \|k_m\| < 1 for every positive-definite Toeplitz r (stable AR polynomial)` |
| 937 | `40a0c99a` | `Rule` | `Maximum-Entropy Spectrum` | `among all spectra consistent with the autocorrelations r[0..p] the AR(p) spectrum S(w) = E_p/\|A_p(e**(i*w))\|**2 maximizes the entropy rate` |
| 938 | `c6e48178` | `Rule` | `Burg's Method` | `estimates reflection coefficients by minimizing the sum of forward and backward prediction error powers; guaranteed \|k_m\| <= 1 (stable model)` |
| 939 | `a3dedf9b` | `Rule` | `ARMA Spectrum` | `S_xx(z) = sigma**2*B(z)*B(1/z)/(A(z)*A(1/z)); parameter estimation by the modified Yule-Walker, Durbin or Prony methods` |
| 940 | `bb1df742` | `Rule` | `Prony's Method` | `model x[n] = sum_(k=1..p) c_k*z_k**n; the z_k are roots of the linear-prediction polynomial 1 + sum a_j*z**(-j) fitted so that x[n] + sum a_j*x[n - j] = 0 (n >= p) and the c_k follow from a Vandermonde solve; equivalent to a rational X(z) of degree p` |
| 941 | `cdfca58d` | `Rule` | `Matrix Pencil / ESPRIT / MUSIC Link` | `the poles z_k = e**(i*w_k - d_k) of x[n] = sum c_k*z_k**n are eigenvalues of the shift-invariance relation of the Hankel matrix of x; signal subspace dimension p` |
| 942 | `902f5964` | `Rule` | `Wiener Filter (Noncausal)` | `H(z) = S_xd(z)/S_xx(z); causal Wiener-Hopf solution H(z) = (1/S_xx^+(z))*[S_xd(z)/S_xx^-(z)]_+ with the spectral factorization S_xx = S_xx^+*S_xx^-` |
| 943 | `17dc1442` | `Rule` | `Complex Cepstrum` | `x^[n] = (1/(2*pi*i))*oint log X(z)*z**(n - 1) dz (log X(z) analytic on the unit circle); real cepstrum c[n] = (1/(2*pi))*integral log\|X(e**(i*w))\|*e**(i*w*n) dw = (x^[n] + x^[-n])/2` |
| 944 | `60ffad62` | `Rule` | `Minimum-Phase Reconstruction from the Magnitude` | `for minimum-phase x, x^[n] = 2*c[n] for n > 0, x^[0] = c[0], x^[n] = 0 for n < 0 (folding the real cepstrum)` |
| 945 | `e01c2e61` | `Rule` | `Cepstral Recursion` | `for causal minimum-phase x with x[0] = 1: x^[n] = x[n] - sum_(k=1..n-1) (k/n)*x^[k]*x[n - k], n >= 1` |
| 946 | `a88583bd` | `Rule` | `Homomorphic Deconvolution` | `convolution x = s * h becomes addition of cepstra x^ = s^ + h^; liftering separates the slowly varying part (vocal tract) from the pitch excitation` |
| 947 | `8d0f87e3` | `Rule` | `Hilbert Transform and Analytic Signal` | `z_a[n] = x[n] + i*H{x}[n] has one-sided spectrum Z_a(e**(i*w)) = 2*X(e**(i*w)) for 0 < w < pi, 0 for -pi < w < 0 (Z transform on the unit circle; computed by the type III/IV FIR or FFT)` |


#### P06.C09 Probability Generating Functions, Random Sequences, Markov Chains, Queues and Renewal Sequences  (leaves 948..989, 42 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 948 | `c0f252ab` | `Rule` | `PGF Definition` | `G_X(s) = E[s**X] = sum_(k>=0) p_k*s**k for a nonnegative-integer random variable X; Z_+{p_k}(z) = G_X(1/z), ROC \|z\| > 1 at least (absolute convergence for \|s\| <= 1)` |
| 949 | `0ce125de` | `Rule` | `Normalization and Probabilities` | `G_X(1) = 1 and p_k = G_X^(k)(0)/k!` |
| 950 | `ad585823` | `Rule` | `Mean via Derivative at 1` | `E[X] = G_X'(1)` |
| 951 | `c4d5f3d5` | `Rule` | `Factorial Moments` | `E[X*(X - 1)*...*(X - k + 1)] = G_X^(k)(1) (k-th derivative at s = 1, finite iff the moment exists)` |
| 952 | `708df0de` | `Rule` | `Variance` | `Var(X) = G_X''(1) + G_X'(1) - G_X'(1)**2` |
| 953 | `1778cf7a` | `Rule` | `Cumulant Generating Function` | `K_X(t) = ln G_X(e**t); the mean, variance, ... are its derivatives at t = 0` |
| 954 | `50205436` | `Rule` | `Sum of Independent Variables` | `G_(X+Y)(s) = G_X(s)*G_Y(s); the PMF of X + Y is the convolution p_X * p_Y (Z-transform product)` |
| 955 | `82aab481` | `Rule` | `Sum of n Independent Identical Copies` | `G(s)**n; Binomial(N, p) is the N-fold product of Bernoulli(p)` |
| 956 | `d5761037` | `Rule` | `Random Sum (Compound Distribution)` | `S = X_1 + ... + X_N with N independent of the iid X_i: G_S(s) = G_N(G_X(s)); E[S] = E[N]*E[X], Var(S) = E[N]*Var(X) + Var(N)*E[X]**2` |
| 957 | `edb81612` | `Rule` | `Poisson Binomial (Heterogeneous Bernoullis)` | `G(s) = prod_(i=1..n) (1 - p_i + p_i*s)` |
| 958 | `8ffa9d24` | `Rule` | `Thinning` | `retaining each point of X independently with probability p: G_thin(s) = G_X(1 - p + p*s); Poisson(lambda) thins to Poisson(lambda*p)` |
| 959 | `1ce00d9f` | `Rule` | `Tail Sums` | `sum_(k>=0) P(X > k)*s**k = (1 - G_X(s))/(1 - s) and E[X] = sum_(k>=0) P(X > k)` |
| 960 | `f185f2a9` | `Rule` | `Moments of Standard Laws From PGFs` | `Bernoulli(p): mean p, variance p*(1 - p); Binomial(N, p): mean N*p, variance N*p*(1 - p); Poisson(lambda): mean lambda, variance lambda; Geometric (support 0, 1, ...): mean (1 - p)/p, variance (1 - p)/p**2; NegativeBinomial(r, p) (failures): mean r*(1 - p)/p, variance r*(1 - p)/p**2` |
| 961 | `1bf1d5c5` | `Rule` | `Poisson Limit of the Binomial: (1 - p + p*s)**N with N*p` | `lambda tends to e**(lambda*(s - 1)) (PGF convergence implies convergence in distribution)` |
| 962 | `10c4220a` | `Rule` | `Continuity Theorem for PGFs: G_(X_n)(s)` | `G(s) for all s in [0, 1] (G a PGF) iff X_n -> X in distribution` |
| 963 | `c0b04682` | `Rule` | `Galton-Watson Branching Process` | `Z_(n+1) = sum_(i=1..Z_n) xi_i with offspring PGF f(s): G_n(s) = f(G_(n-1)(s)) (n-fold composition), E[Z_n] = m**n with m = f'(1); extinction probability is the smallest root of s = f(s) in [0, 1] (equal to 1 iff m <= 1)` |
| 964 | `83562f24` | `Rule` | `Discrete-Time Markov Chain Distributions` | `pi_(n+1) = pi_n*P; Z_+{pi_n}(z) = pi_0*(I - z**(-1)*P)**(-1) = z*pi_0*(z*I - P)**(-1), ROC \|z\| > 1; Z_+{P**n}(z) = z*(z*I - P)**(-1)` |
| 965 | `5b185527` | `Rule` | `Stationary Distribution via the Pole at z = 1: for an irreducible aperiodic finite chain z = 1 is a simple pole of z*(z*I - P)**(-1) with rank-one residue 1*pi, so P**n` | `1*pi (every row converges to the stationary distribution pi, pi*P = pi)` |
| 966 | `3ae751e2` | `Rule` | `Two-State Chain` | `P = [[1 - p, p], [q, 1 - q]] has eigenvalues 1 and 1 - p - q; P**n = (1/(p + q))*[[q, p], [q, p]] + ((1 - p - q)**n/(p + q))*[[p, -p], [-q, q]]; stationary distribution (q, p)/(p + q)` |
| 967 | `4467d0b9` | `Rule` | `Absorbing Chain` | `P = [[Q, R], [0, I]] gives fundamental matrix N = (I - Q)**(-1) = sum Q**n (expected visits), absorption probabilities B = N*R, mean absorption time N*1; N is the Z-transform of Q**n at z = 1 (z*(z*I - Q)**(-1) at z = 1 gives (I - Q)**(-1))` |
| 968 | `5ada1c26` | `Rule` | `Spectral Gap and Mixing` | `the second-largest eigenvalue modulus \|lambda_2\| < 1 governs the geometric rate of convergence \|\|pi_n - pi\|\| = O(\|lambda_2\|**n)` |
| 969 | `b6f8e80c` | `Rule` | `First-Passage Generating Function` | `f_ij(s) = sum_n P(first hit j at time n \| start i)*s**n; the transition generating function P_ij(s) = sum_n p_ij^(n)*s**n satisfies P_ij(s) = delta_ij + f_ij(s)*P_jj(s)` |
| 970 | `de1e39b2` | `Rule` | `Renewal Sequence` | `u_n = P(renewal at time n), u_0 = 1, u_n = sum_(k=1..n) f_k*u_(n-k); U(s) = 1/(1 - F(s)); the state is recurrent iff F(1) = 1 iff U(1) = infinity` |
| 971 | `53b3c04c` | `Rule` | `Renewal Theorem (Erdos-Feller-Pollard): for an aperiodic recurrent renewal sequence u_n` | `1/mu with mu = F'(1) = sum k*f_k (u_n -> 0 if mu = infinity)` |
| 972 | `fe1bb526` | `Rule` | `Simple Random Walk (up probability p, down q = 1 - p)` | `return-to-origin probabilities u_(2n) = C(2n, n)*(p*q)**n, U(s) = 1/sqrt(1 - 4*p*q*s**2); first return F(s) = 1 - sqrt(1 - 4*p*q*s**2); recurrent iff p = q = 1/2 (F(1) = 1 - \|p - q\|)` |
| 973 | `bf5fece1` | `Rule` | `First Passage to +1 (Simple Random Walk)` | `F_1(s) = (1 - sqrt(1 - 4*p*q*s**2))/(2*q*s), satisfying F_1 = p*s + q*s*F_1**2; hitting probability min(1, p/q)` |
| 974 | `e23c2839` | `Rule` | `M/M/1 Stationary Number In System` | `PGF Pi(z) = (1 - rho)/(1 - rho*z), rho = lambda/mu < 1: geometric distribution P(N = n) = (1 - rho)*rho**n, mean rho/(1 - rho), variance rho/(1 - rho)**2` |
| 975 | `ce7993c3` | `Rule` | `M/G/1 Pollaczek-Khinchine Transform` | `PGF of the number in system at departures Pi(z) = (1 - rho)*(1 - z)*A(z)/(A(z) - z) with A(z) = B~(lambda*(1 - z)) the PGF of arrivals during one service (B~ the service-time Laplace transform), rho = A'(1) < 1` |
| 976 | `727b5cb6` | `Rule` | `M/G/1 Mean Queue Length` | `E[N] = rho + (lambda**2*E[S**2])/(2*(1 - rho)) (Pollaczek-Khinchine mean formula; S service time)` |
| 977 | `5f0c480c` | `Rule` | `Birth-Death Chain Stationary Law` | `pi_n = pi_0*prod_(k=1..n) (lambda_(k-1)/mu_k) (detailed balance); normalizing sum gives the generating function of the stationary distribution (zeta-type partition function)` |
| 978 | `9b4d19de` | `Rule` | `Lindley Recursion` | `W_(n+1) = max(0, W_n + X_n); the stationary waiting time is W = max_(n>=0) S_n (maximum of the random walk S_n = X_0 + ... + X_(n-1)), whose transform is given by Spitzer's identity` |
| 979 | `5a6cbdad` | `Rule` | `Poisson Process Counting Sequence` | `P(N_t = k) = e**(-lambda*t)*(lambda*t)**k/k!, PGF e**(lambda*t*(s - 1)); inter-arrival times exponential; after sampling at step T the increments are iid Poisson(lambda*T)` |
| 980 | `75a9e7a8` | `Rule` | `Compound Poisson PGF` | `S_t = sum_(i=1..N_t) X_i: G_S(s) = exp(lambda*t*(G_X(s) - 1)) (Panjer recursion for p_k: k*g_k = lambda*t*sum_(j=1..k) j*f_j*g_(k-j))` |
| 981 | `b24814e7` | `Rule` | `Panjer Recursion` | `if the claim-count PMF satisfies q_k = (a + b/k)*q_(k-1) (Poisson a = 0, b = lambda; Binomial; NegBinomial) then the compound PMF obeys g_k = (1/(1 - a*f_0))*sum_(j=1..k) (a + b*j/k)*f_j*g_(k-j)` |
| 982 | `f1575377` | `Rule` | `Autocorrelation of an i.i.d. Sequence` | `R[k] = sigma**2*delta[k] + mu**2 (all k): the covariance part has the flat PSD sigma**2 (white), the mean part contributes 2*pi*mu**2*delta(w) on the unit circle` |
| 983 | `040b2c1f` | `Rule` | `Power Spectral Density (Wiener-Khinchin, Discrete)` | `S_xx(e**(i*w)) = sum_k R_xx[k]*e**(-i*w*k) = Z{R_xx}\|_(z = e**(i*w)); R_xx[k] = (1/(2*pi))*integral S_xx(e**(i*w))*e**(i*w*k) dw; variance R_xx[0] = (1/(2*pi))*integral S_xx dw` |
| 984 | `3eaf4220` | `Rule` | `Filtering a Wide-Sense-Stationary Sequence` | `S_yy(z) = H(z)*H*(1/z*)*S_xx(z); cross-spectrum S_yx(z) = H(z)*S_xx(z); output variance = (sigma**2/(2*pi))*integral \|H\|**2 dw for white input` |
| 985 | `aa971ce3` | `Rule` | `Poisson Counting Autocovariance` | `Cov(N_n, N_m) = lambda*T*min(n, m) (independent increments, variance grows linearly so no stationary spectrum)` |
| 986 | `4a6a0a68` | `Rule` | `Bernoulli Process` | `X_n iid Bernoulli(p): partial sums Binomial(n, p); PGF of S_n = (1 - p + p*s)**n; generating function of success times is geometric` |
| 987 | `a56d6036` | `Rule` | `Random Telegraph Signal (Sampled): switching rate lambda, R(k*T) = e**(-2*lambda*\|k\|*T)` | `geometric autocorrelation rho**\|k\|, rho = e**(-2*lambda*T), S(z) = (1 - rho**2)/((1 - rho*z**(-1))*(1 - rho*z))` |
| 988 | `9a9a7c18` | `Rule` | `Ornstein-Uhlenbeck / AR(1) Exact Discretization` | `dx = -theta*x dt + sigma dW sampled at T is AR(1) with coefficient e**(-theta*T) and innovation variance sigma**2*(1 - e**(-2*theta*T))/(2*theta)` |
| 989 | `848896bc` | `Rule` | `Spectral Factorization of an Autocorrelation Z-Transform` | `any rational S(z) = S(1/z) >= 0 on \|z\| = 1 factors as S(z) = sigma**2*H(z)*H(1/z) with H minimum-phase monic (Wold decomposition; innovations filter)` |


#### P06.C10 Combinatorial Generating Functions and Linear Recurrences (Z-Transform Dictionary w = 1/z)  (leaves 990..1025, 36 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 990 | `3e5b87cc` | `Rule` | `OGF Sum and Scaling` | `[w**n] (A + c*B) = a_n + c*b_n; shifting [w**n] w**k*A(w) = a_(n-k)` |
| 991 | `d4aaa596` | `Rule` | `OGF Product` | `[w**n] A(w)*B(w) = sum_(k=0..n) a_k*b_(n-k) (convolution; the Z-transform convolution theorem)` |
| 992 | `e9a415cb` | `Rule` | `OGF Reciprocal` | `if a_0 != 0, 1/A(w) = sum c_n*w**n with c_0 = 1/a_0, c_n = -(1/a_0)*sum_(k=1..n) a_k*c_(n-k)` |
| 993 | `baf5fb38` | `Rule` | `OGF Power` | `[w**n] A(w)**m by J.C.P. Miller recursion: c_0 = a_0**m, c_n = (1/(n*a_0))*sum_(k=1..n) (m*k - n + k)*a_k*c_(n-k) (for A = sum a_n*w**n, a_0 != 0, C = A**m)` |
| 994 | `6416cacb` | `Rule` | `OGF Derivative and Integral` | `w*A'(w) <-> n*a_n; integral(0..w) A(t) dt <-> a_(n-1)/n; (A(w) - a_0)/w <-> a_(n+1)` |
| 995 | `6e8fd33f` | `Rule` | `OGF Composition` | `A(B(w)) with B(0) = 0 composes sequences; exp(B(w)) = sum_n (w**n/n!)*Y_n(1!*b_1, 2!*b_2, ..., n!*b_n) with Y_n the complete Bell polynomials` |
| 996 | `b6a74e77` | `Rule` | `Exponential Generating Function Product` | `if A(t) = sum a_n*t**n/n!, B(t) = sum b_n*t**n/n!, then A*B = sum (sum_k C(n,k)*a_k*b_(n-k))*t**n/n! (binomial convolution)` |
| 997 | `0394b101` | `Rule` | `Multisection (Downsampling)` | `sum_n a_(M*n + r)*w**(M*n + r) = (1/M)*sum_(j=0..M-1) W_M**(-j*r)*A(W_M**j*w), W_M = e**(2*pi*i/M)` |
| 998 | `4aac0ff0` | `Rule` | `Hadamard Product` | `sum a_n*b_n*w**n = (1/(2*pi*i))*oint A(v)*B(w/v)*dv/v (the complex-convolution property of the Z-transform)` |
| 999 | `2a238b91` | `Rule` | `Rational OGF and Linear Recurrence` | `A(w) = P(w)/Q(w) with Q(0) = 1, deg Q = d, deg P < d <-> a_n = -sum_(k=1..d) q_k*a_(n-k) for n >= deg P + 1 (constant-coefficient linear recurrence of order d)` |
| 1000 | `60707241` | `Rule` | `Kronecker's Theorem` | `a sequence satisfies a linear recurrence with constant coefficients iff its OGF is rational iff the Hankel matrices (a_(i+j))_(i,j>=0) have finite rank (equal to the minimal recurrence order)` |
| 1001 | `80084939` | `Rule` | `Berlekamp-Massey` | `finds the shortest linear recurrence generating a finite prefix a_0..a_(2*d - 1) in O(d**2) operations (equivalently the minimal rational Z-transform / Pade approximant)` |
| 1002 | `a504e085` | `Rule` | `Cayley-Hamilton and Companion Matrix` | `a_n = e_1^T*C**n*a_init where C is the companion matrix of the characteristic polynomial; C**n is the inverse Z-transform of z*(z*I - C)**(-1)` |
| 1003 | `2e38708f` | `Rule` | `Closed-Form Solution of a Linear Recurrence (All Root Cases)` | `characteristic roots r_j with multiplicities m_j give a_n = sum_j p_j(n)*r_j**n with deg p_j = m_j - 1 (distinct real: constants; repeated: polynomial in n; complex pair r*e**(+-i*theta): r**n*(alpha*cos(n*theta) + beta*sin(n*theta)); root 0: finite transient)` |
| 1004 | `a4650427` | `Rule` | `Inhomogeneous Recurrence With Polynomial or Exponential Forcing` | `a_n - r*a_(n-1) = f(n): particular solution has the same form as f (polynomial of degree deg f if r != 1, degree deg f + 1 if r = 1; c**n gives K*c**n if c != r and K*n*c**n if c = r)` |
| 1005 | `05bebce2` | `Rule` | `Binet-Type Formula (Order 2, Distinct Roots)` | `a_n = (a_1 - r_2*a_0)/(r_1 - r_2)*r_1**n + (r_1*a_0 - a_1)/(r_1 - r_2)*r_2**n for a_n = (r_1 + r_2)*a_(n-1) - r_1*r_2*a_(n-2)` |
| 1006 | `53e3bd54` | `Rule` | `Order 2, Double Root` | `a_n = (a_0 + n*(a_1/r - a_0))*r**n for a_n = 2*r*a_(n-1) - r**2*a_(n-2), r != 0` |
| 1007 | `8c30ae37` | `Rule` | `Cyclic Recurrences and Roots of Unity` | `a_n = a_(n-N) has OGF P(w)/(1 - w**N) and period N (see the periodic-sequence pairs)` |
| 1008 | `28e14ad7` | `Rule` | `Catalan Numbers via Lagrange Inversion` | `A = C - 1 satisfies A = w*(1 + A)**2, so [w**n] A = (1/n)*[u**(n-1)] (1 + u)**(2*n) = C(2*n, n - 1)/n = C_n = C(2*n, n)/(n + 1)` |
| 1009 | `f9cc0bef` | `Rule` | `Lagrange Inversion Theorem` | `if T(w) = w*phi(T(w)) with phi(0) != 0 then [w**n] H(T(w)) = (1/n)*[u**(n-1)] H'(u)*phi(u)**n for n >= 1` |
| 1010 | `d0379566` | `Rule` | `Cayley Tree Function` | `T(w) = w*e**T(w) = sum_(n>=1) n**(n-1)*w**n/n! (rooted labeled trees), radius of convergence 1/e` |
| 1011 | `5d20c9ff` | `Rule` | `Catalan OGF` | `C(w) = (1 - sqrt(1 - 4*w))/(2*w) satisfies C = 1 + w*C**2; the Z-transform of C_n is C(1/z) = (z/2)*(1 - sqrt(1 - 4/z)), \|z\| > 4; S-fraction C(w) = 1/(1 - w/(1 - w/(1 - ...)))` |
| 1012 | `47e54d49` | `Rule` | `Motzkin OGF` | `M(w) = (1 - w - sqrt(1 - 2*w - 3*w**2))/(2*w**2), M = 1 + w*M + w**2*M**2; M_n = sum_k C(n, 2*k)*C_k` |
| 1013 | `735ca4d9` | `Rule` | `Large Schroeder OGF` | `S(w) = (1 - w - sqrt(1 - 6*w + w**2))/(2*w), S = 1 + w*S + w*S**2; S_n = 1, 2, 6, 22, 90, 394, ...; small Schroeder s_n = S_n/2 (n >= 1) = 1, 3, 11, 45, 197, ...` |
| 1014 | `b8c2ec10` | `Rule` | `Narayana Numbers` | `N(n, k) = (1/n)*C(n, k)*C(n, k - 1), sum_(k=1..n) N(n, k) = C_n; bivariate OGF sum_(n>=1) sum_k N(n,k)*t**k*w**n satisfies G = w*(1 + G)*(t + G)` |
| 1015 | `b7a0c56d` | `Rule` | `Delannoy Numbers` | `sum_(m,n>=0) D(m, n)*x**m*y**n = 1/(1 - x - y - x*y); central D(n, n) has OGF 1/sqrt(1 - 6*w + w**2)` |
| 1016 | `08020234` | `Rule` | `Binomial Coefficient OGFs` | `sum_(n>=k) C(n, k)*w**n = w**k/(1 - w)**(k + 1); sum_k C(n, k)*y**k = (1 + y)**n; sum_(m,n) C(m + n, m)*x**m*y**n = 1/(1 - x - y)` |
| 1017 | `6e64cda3` | `Rule` | `Central Binomial and Related` | `sum C(2*n, n)*w**n = 1/sqrt(1 - 4*w); sum C(2*n, n)*w**n/(n + 1) = (1 - sqrt(1 - 4*w))/(2*w); sum C(2*n + 1, n)*w**n = (1/(2*w))*(1/sqrt(1 - 4*w) - 1)` |
| 1018 | `bb7043c5` | `Rule` | `Partition Numbers` | `sum p(n)*w**n = prod_(k>=1) 1/(1 - w**k); distinct parts prod (1 + w**k); parts at most m: prod_(k=1..m) 1/(1 - w**k); Euler's pentagonal theorem prod (1 - w**k) = sum_(k=-inf..inf) (-1)**k*w**(k*(3*k - 1)/2)` |
| 1019 | `df9a6163` | `Rule` | `Compositions of n` | `sum 2**(n - 1)*w**n = w/(1 - 2*w) (all compositions); compositions into k parts: (w/(1 - w))**k, coefficient C(n - 1, k - 1)` |
| 1020 | `52e25ff4` | `Rule` | `Binary Strings Avoiding Two Consecutive Ones` | `(1 + w)/(1 - w - w**2), counts F_(n+2) (Fibonacci)` |
| 1021 | `09f83f5c` | `Rule` | `Bell Numbers and Stirling Numbers (Exponential Generating Functions)` | `sum B_n*t**n/n! = e**(e**t - 1); sum S(n, k)*t**n/n! = (e**t - 1)**k/k!; sum c(n, k)*t**n/n! = (-ln(1 - t))**k/k! (unsigned Stirling numbers of the first kind)` |
| 1022 | `da52033e` | `Rule` | `Derangements and Involutions (EGF)` | `sum D_n*t**n/n! = e**(-t)/(1 - t); involutions e**(t + t**2/2)` |
| 1023 | `c07996ac` | `Rule` | `Eulerian Numbers` | `A(n, m) (permutations of n elements with m descents): sum_(n>=0) sum_m A(n, m)*t**m*w**n/n! = (t - 1)/(t - e**((t - 1)*w)); they supply the numerators in the Z-transform of n**k*u[n] (see the Eulerian form)` |
| 1024 | `31e3b9c5` | `Rule` | `Binomial Transform of a Sequence` | `b_n = sum_(k=0..n) C(n, k)*a_k <-> B(w) = (1/(1 - w))*A(w/(1 - w)); the inverse is a_n = sum_k (-1)**(n - k)*C(n, k)*b_k <-> A(w) = (1/(1 + w))*B(w/(1 + w))` |
| 1025 | `adc3a8e0` | `Rule` | `J-Fraction (Jacobi Continued Fraction)` | `A(w) = a_0/(1 - b_0*w - lambda_1*w**2/(1 - b_1*w - lambda_2*w**2/(1 - ...))) with orthogonal-polynomial recurrence coefficients; Motzkin: M(w) = 1/(1 - w - w**2/(1 - w - w**2/(1 - ...))), i.e. M = 1/(1 - w - w**2*M)` |


#### P06.C11 Multidimensional Z-Transform  (leaves 1026..1052, 27 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1026 | `5f9ea14d` | `Rule` | `Two-Dimensional Z-Transform Definition` | `X(z_1, z_2) = sum_(n_1=-inf..inf) sum_(n_2=-inf..inf) x[n_1, n_2]*z_1**(-n_1)*z_2**(-n_2); N-dimensional: X(z_1..z_N) = sum x[n_1..n_N]*prod_k z_k**(-n_k)` |
| 1027 | `b908033c` | `Rule` | `2-D ROC` | `a set of pairs (z_1, z_2) described by (\|z_1\|, \|z_2\|); in log coordinates (ln\|z_1\|, ln\|z_2\|) the ROC is a convex region (Reinhardt domain, logarithmically convex)` |
| 1028 | `aea686ca` | `Rule` | `Separable Sequences` | `x[n_1, n_2] = x_1[n_1]*x_2[n_2] <-> X(z_1, z_2) = X_1(z_1)*X_2(z_2), ROC = ROC_1 x ROC_2 (product of annuli)` |
| 1029 | `9962e296` | `Rule` | `Quarter-Plane (First-Quadrant) Support: x[n_1, n_2] = 0 unless n_1 >= 0, n_2 >= 0` | `ROC is (\|z_1\|, \|z_2\|) in an upper-right orthant region (exterior in both variables)` |
| 1030 | `72555a59` | `Rule` | `2-D Shift Property` | `x[n_1 - k_1, n_2 - k_2] <-> z_1**(-k_1)*z_2**(-k_2)*X(z_1, z_2)` |
| 1031 | `5510566a` | `Rule` | `2-D Convolution Theorem` | `(x ** y)[n_1, n_2] <-> X(z_1, z_2)*Y(z_1, z_2)` |
| 1032 | `5655ea84` | `Rule` | `2-D Scaling and Modulation` | `a**n_1*b**n_2*x[n_1, n_2] <-> X(z_1/a, z_2/b); (-1)**(n_1 + n_2)*x <-> X(-z_1, -z_2)` |
| 1033 | `47185f21` | `Rule` | `2-D Differentiation` | `n_1*x[n_1, n_2] <-> -z_1*dX/dz_1; n_2*x <-> -z_2*dX/dz_2` |
| 1034 | `17f8b0ed` | `Rule` | `2-D Time Reversal and Transposition` | `x[-n_1, -n_2] <-> X(1/z_1, 1/z_2); x[n_2, n_1] <-> X(z_2, z_1)` |
| 1035 | `adba369a` | `Rule` | `2-D Impulse and Step` | `delta[n_1 - a, n_2 - b] <-> z_1**(-a)*z_2**(-b) (all z_1, z_2 != 0 if a, b >= 0); u[n_1]*u[n_2] <-> 1/((1 - z_1**(-1))*(1 - z_2**(-1))), \|z_1\| > 1, \|z_2\| > 1` |
| 1036 | `1941b15b` | `Rule` | `2-D Exponential` | `a**n_1*b**n_2*u[n_1]*u[n_2] <-> 1/((1 - a*z_1**(-1))*(1 - b*z_2**(-1))), \|z_1\| > \|a\|, \|z_2\| > \|b\|` |
| 1037 | `2893919a` | `Rule` | `Non-Separable Binomial Sequence` | `x[n_1, n_2] = C(n_1 + n_2, n_1)*p**n_1*q**n_2 (n_1, n_2 >= 0) <-> 1/(1 - p*z_1**(-1) - q*z_2**(-1)), ROC \|p/z_1\| + \|q/z_2\| < 1` |
| 1038 | `9a26130e` | `Rule` | `Finite Support 2-D Sequences` | `polynomial in z_1**(-1), z_2**(-1) (and z_1, z_2 if non-causal); ROC z_1, z_2 != 0 (and != inf as applicable)` |
| 1039 | `a8d952ac` | `Rule` | `2-D DTFT and 2-D DFT` | `X(e**(i*w_1), e**(i*w_2)) is the Z-transform on the torus \|z_1\| = \|z_2\| = 1; X[k_1, k_2] = X(e**(i*2*pi*k_1/N_1), e**(i*2*pi*k_2/N_2)) for x supported on 0..N_1 - 1, 0..N_2 - 1` |
| 1040 | `78d64ef9` | `Rule` | `Row-Column Separability of the DFT` | `the 2-D DFT is a 1-D DFT along each row followed by a 1-D DFT along each column (cost N**2*log N for an N x N image)` |
| 1041 | `de022369` | `Rule` | `2-D Rational Transfer Function` | `H(z_1, z_2) = B(z_1, z_2)/A(z_1, z_2) with B, A polynomials in z_1**(-1), z_2**(-1); recursive computation is along a quarter-plane or nonsymmetric half-plane support` |
| 1042 | `e27466de` | `Rule` | `2-D Stability (Shanks-Treitel-Justice)` | `a first-quadrant recursive filter H = 1/A(z_1, z_2), A = sum_(n_1,n_2>=0) a[n_1,n_2]*z_1**(-n_1)*z_2**(-n_2) with a[0, 0] = 1, is BIBO stable iff A(z_1, z_2) != 0 for all \|z_1\| >= 1, \|z_2\| >= 1 (no zeros in the closed exterior polydisc)` |
| 1043 | `361b5d3d` | `Rule` | `Huang's Reduction` | `the 2-D stability test reduces to (i) A(z_1, z_2) != 0 on \|z_1\| = 1, \|z_2\| >= 1 (equivalently 1-D conditions for each z_1 on the unit circle) and (ii) A(z_1, z_2) != 0 for \|z_1\| >= 1, z_2 = inf (the 1-D polynomial in z_1 formed from the n_2 = 0 coefficients has all roots inside the unit circle)` |
| 1044 | `97a18f09` | `Rule` | `Failure of the Fundamental Theorem of Algebra in 2-D` | `a generic bivariate polynomial does not factor into lower-degree factors; zeros form continuous surfaces; stability of a cascade is not decided by factor-by-factor tests` |
| 1045 | `9ec2bb6c` | `Rule` | `McClellan Transformation: a 1-D zero-phase filter A(w) = sum_k a_k*cos(k*w) becomes a 2-D zero-phase filter by cos(w)` | `F(w_1, w_2) = (-1 + cos(w_1) + cos(w_2) + cos(w_1)*cos(w_2))/2 (circularly nearly symmetric), A(F(w_1, w_2)) = sum_k a_k*T_k(F(w_1, w_2)), T_k Chebyshev polynomials` |
| 1046 | `aa21219c` | `Rule` | `5-Point Laplacian in the 2-D Z-Domain` | `kernel with z_1, z_1**(-1), z_2, z_2**(-1) at the four neighbors and -4 at center: H(z_1, z_2) = z_1 + z_1**(-1) + z_2 + z_2**(-1) - 4, frequency response 2*cos(w_1) + 2*cos(w_2) - 4` |
| 1047 | `aea276e9` | `Rule` | `Separable Image Kernels` | `Sobel (x-direction) = [1, 2, 1]^T*[1, 0, -1] <-> (1 + 2*z_2**(-1) + z_2**(-2))*(1 - z_1**(-2)); box filter of size M x M <-> ((1 - z_1**(-M))/(1 - z_1**(-1)))*((1 - z_2**(-M))/(1 - z_2**(-1)))/M**2` |
| 1048 | `be6139cf` | `Rule` | `N-D Convolution as Polynomial Product` | `multivariate polynomial multiplication; evaluated at product-grid roots of unity it is the N-D FFT convolution (Kronecker substitution reduces N-D to 1-D)` |
| 1049 | `2ed7ef65` | `Rule` | `N-D Multivariate Generating Function Identity` | `sum_(m_1..m_N >= 0) multinomial(m_1 + ... + m_N; m_1, ..., m_N)*prod x_k**m_k = 1/(1 - x_1 - ... - x_N)` |
| 1050 | `019de418` | `Rule` | `Fornasini-Marchesini and Roesser State-Space Models` | `Roesser: [x^h[i + 1, j]; x^v[i, j + 1]] = [[A_1, A_2], [A_3, A_4]]*[x^h; x^v] + [B_1; B_2]*u; transfer function H(z_1, z_2) = C*(diag(z_1*I, z_2*I) - A)**(-1)*B + D; stability iff det(diag(z_1*I, z_2*I) - A) != 0 on \|z_1\| >= 1, \|z_2\| >= 1` |
| 1051 | `ded72ce3` | `Rule` | `Quadrant Filter vs Nonsymmetric Half-Plane Support` | `a first-quadrant filter H(z_1, z_2) = B/A with A having support in the first quadrant is causal in the raster-scan order; half-plane filters (support n_2 > 0 or n_2 = 0, n_1 >= 0) offer extra flexibility in spectral factorization of 2-D spectra` |
| 1052 | `4bed3655` | `Rule` | `2-D Spectral Factorization` | `a 2-D nonnegative spectrum S(w_1, w_2) = \|H(e**(i*w_1), e**(i*w_2))\|**2 admits a half-plane factorization (via the 1-D cepstrum along n_1 per n_2) but generally not a finite-order rational one` |


#### P06.C12 Machine-Learning and Optimization Links (Sequences, Recurrences and Z-Transform Poles)  (leaves 1053..1117, 65 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1053 | `33f1c71c` | `Rule` | `Exponential Moving Average (EMA): y[n] = (1 - alpha)*y[n - 1] + alpha*x[n] = beta*y[n - 1] + (1 - beta)*x[n] (beta = 1 - alpha)` | `H(z) = (1 - beta)/(1 - beta*z**(-1)), pole at beta, impulse response (1 - beta)*beta**n*u[n], DC gain 1` |
| 1054 | `1c650cec` | `Rule` | `EMA Time Constant and Window` | `tau = -1/ln(beta) ~ 1/(1 - beta) samples; effective averaging window 1/(1 - beta); weight of the sample k steps back is (1 - beta)*beta**k` |
| 1055 | `af3b2753` | `Rule` | `EMA Frequency Response` | `\|H(e**(i*w))\|**2 = (1 - beta)**2/(1 - 2*beta*cos(w) + beta**2), a first-order low-pass with 3 dB cutoff cos(w_c) = (4*beta - 1 - beta**2)/(2*beta), w_c ~ 1 - beta for beta near 1` |
| 1056 | `ff5cb977` | `Rule` | `EMA Bias Correction` | `starting from y[-1] = 0 gives E[y[n]] = (1 - beta**(n + 1))*mu for a constant-mean input; dividing by 1 - beta**(n + 1) removes the initialization bias (used in Adam, written with step t = n + 1)` |
| 1057 | `d1a16427` | `Rule` | `EMA Noise Variance` | `for iid input with variance sigma**2, Var(y) = sigma**2*(1 - beta)/(1 + beta) (the power gain sum h[n]**2 = (1 - beta)**2/(1 - beta**2))` |
| 1058 | `b343a422` | `Rule` | `Heavy-Ball (Polyak) Momentum: v[n] = beta*v[n - 1] + g[n], theta[n + 1] = theta[n] - eta*v[n]` | `V(z)/G(z) = 1/(1 - beta*z**(-1)), pole beta, DC gain 1/(1 - beta) (effective learning rate eta/(1 - beta))` |
| 1059 | `0123e2ce` | `Rule` | `Momentum on Quadratics (Characteristic Roots)` | `for g = lambda*theta the heavy-ball iteration has characteristic polynomial z**2 - (1 + beta - eta*lambda)*z + beta; stable iff \|beta\| < 1 and 0 < eta*lambda < 2*(1 + beta); complex roots of modulus sqrt(beta) when (1 + beta - eta*lambda)**2 < 4*beta` |
| 1060 | `b4d75120` | `Rule` | `Optimal Heavy-Ball Parameters (Quadratics, Polyak)` | `eta = 4/(sqrt(L) + sqrt(mu))**2, beta = ((sqrt(L) - sqrt(mu))/(sqrt(L) + sqrt(mu)))**2 with spectrum in [mu, L]; asymptotic rate (sqrt(kappa) - 1)/(sqrt(kappa) + 1) per step, kappa = L/mu` |
| 1061 | `5a9fa419` | `Rule` | `Nesterov Momentum (PyTorch Form): v[n] = beta*v[n - 1] + g[n], d[n] = g[n] + beta*v[n]` | `D(z)/G(z) = (1 + beta - beta*z**(-1))/(1 - beta*z**(-1)) (a zero at beta/(1 + beta) added to the momentum pole)` |
| 1062 | `27dfcff4` | `Rule` | `Momentum Noise Gain` | `for iid gradient noise of variance sigma**2 the velocity v has variance sigma**2/(1 - beta**2); with the (1 - beta) normalization of the filter the variance is sigma**2*(1 - beta)/(1 + beta)` |
| 1063 | `1d4d2e44` | `Rule` | `Adam First Moment` | `m[n] = beta_1*m[n - 1] + (1 - beta_1)*g[n]: low-pass with pole beta_1 (default 0.9, window about 10 steps); bias-corrected m^[n] = m[n]/(1 - beta_1**n)` |
| 1064 | `38d16592` | `Rule` | `Adam Second Moment` | `v[n] = beta_2*v[n - 1] + (1 - beta_2)*g[n]**2: low-pass on the squared gradient with pole beta_2 (default 0.999, window about 1000 steps); bias-corrected v^[n] = v[n]/(1 - beta_2**n)` |
| 1065 | `39f9907b` | `Rule` | `Adam Update` | `theta[n] = theta[n - 1] - eta*m^[n]/(sqrt(v^[n]) + eps); a ratio of two EMA filters of g and g**2 (adaptive normalization by the running RMS)` |
| 1066 | `ca19599c` | `Rule` | `RMSProp` | `v[n] = rho*v[n - 1] + (1 - rho)*g[n]**2, update eta*g/(sqrt(v) + eps): the same single-pole filter as Adam's second moment with pole rho` |
| 1067 | `404344c7` | `Rule` | `Adagrad Accumulator` | `G[n] = G[n - 1] + g[n]**2, H(z) = 1/(1 - z**(-1)) (integrator, pole at z = 1 = no forgetting); effective step eta/sqrt(G[n])` |
| 1068 | `b4319186` | `Rule` | `Weight EMA / Polyak-Ruppert Averaging` | `theta_ema[n] = beta*theta_ema[n - 1] + (1 - beta)*theta[n] is the EMA low-pass of the weight trajectory (decay beta ~ 0.999 to 0.9999); uniform averaging is the boxcar filter (1/N)*sum z**(-k)` |
| 1069 | `53595845` | `Rule` | `Lookahead / Slow-Weights` | `every k steps phi <- phi + alpha*(theta_k - phi): an EMA of the fast weights sampled at period k with effective pole (1 - alpha)` |
| 1070 | `5002be3a` | `Rule` | `Gradient Clipping and Momentum` | `clipping is nonlinear; the linear-filter view applies to the unclipped regime` |
| 1071 | `7f5d0a6f` | `Rule` | `Learning-Rate Schedule - Constant: eta[n] = eta_0*u[n]` | `eta_0*z/(z - 1), \|z\| > 1` |
| 1072 | `a18b515c` | `Rule` | `Learning-Rate Schedule - Linear Warmup Then Constant: eta[n] = eta_max*min(n/N_w, 1) = (eta_max/N_w)*(n*u[n] - (n - N_w)*u[n - N_w])` | `(eta_max/N_w)*z**(-1)*(1 - z**(-N_w))/(1 - z**(-1))**2, \|z\| > 1` |
| 1073 | `1d39e143` | `Rule` | `Learning-Rate Schedule - Exponential Decay: eta[n] = eta_0*gamma**n*u[n]` | `eta_0/(1 - gamma*z**(-1)), \|z\| > \|gamma\|` |
| 1074 | `41c2ed65` | `Rule` | `Learning-Rate Schedule - Step Decay: eta[n] = eta_0*gamma**floor(n/S)*u[n]` | `eta_0*(1 - z**(-S))/((1 - z**(-1))*(1 - gamma*z**(-S))), \|z\| > 1 for \|gamma\| < 1` |
| 1075 | `a80206c6` | `Rule` | `Learning-Rate Schedule - Linear Decay to Zero: eta[n] = eta_0*(1 - n/T) for 0 <= n <= T and 0 afterwards = eta_0*(u[n] - (n*u[n] - (n - T)*u[n - T])/T)` | `eta_0*(1/(1 - z**(-1)) - z**(-1)*(1 - z**(-T))/(T*(1 - z**(-1))**2)), \|z\| > 1 (finite duration, polynomial in z**(-1))` |
| 1076 | `daa0a807` | `Rule` | `Learning-Rate Schedule - Cosine Decay` | `eta[n] = eta_min + (eta_max - eta_min)*(1 + cos(pi*n/T))/2 for 0 <= n <= T: finite duration, X(z) = sum_(n=0..T) eta[n]*z**(-n), a polynomial in z**(-1) of degree T (the cosine part by two geometric series with ratios e**(+-i*pi/T)*z**(-1))` |
| 1077 | `6f495555` | `Rule` | `Learning-Rate Schedule - Inverse Square Root (Transformer / Noam): eta[n] = eta_0/sqrt(n + 1)` | `eta_0*z*Li_(1/2)(1/z) (polylogarithm), \|z\| > 1; Noam: eta[n] = d**(-1/2)*min(n**(-1/2), n*N_w**(-3/2))` |
| 1078 | `1c4e047c` | `Rule` | `Learning-Rate Schedule - Polynomial Decay` | `eta[n] = eta_0*(1 - n/T)**p, 0 <= n <= T: finite-duration polynomial-in-n sequence, transform sum eta[n]*z**(-n) (a polynomial in z**(-1))` |
| 1079 | `2c94ca4a` | `Rule` | `Learning-Rate Schedule - Cyclical (Triangular) and Sawtooth` | `periodic with period P: Z = X_1(z)/(1 - z**(-P)) with X_1 the transform of one period` |
| 1080 | `d4a225da` | `Rule` | `Learning-Rate Schedule - Cosine With Warm Restarts` | `sum of shifted raised-cosine pieces; transform = X_1(z)/(1 - z**(-T)) for equal-length cycles` |
| 1081 | `79ef51d2` | `Rule` | `Recurrence-to-Convolution Duality` | `y[n] = a*y[n - 1] + b*x[n] <=> y = h * x with kernel h[n] = b*a**n*u[n]; the recurrent form costs O(L) sequentially (or O(L) work, O(log L) depth by parallel scan), the convolutional form O(L*log L) by FFT` |
| 1082 | `0e3dfd42` | `Rule` | `Parallel Scan for Linear Recurrences` | `h[n] = A_n*h[n - 1] + b_n composes by the associative operator (A_2, b_2) o (A_1, b_1) = (A_2*A_1, A_2*b_1 + b_2), enabling O(log L) depth` |
| 1083 | `b8fee3c8` | `Rule` | `Linear State-Space Layer (Continuous to Discrete): x'(t) = A*x + B*u, y = C*x` | `ZOH discretization x[n] = A_d*x[n - 1] + B_d*u[n], A_d = e**(A*Delta), B_d = A**(-1)*(A_d - I)*B (A invertible), y[n] = C*x[n]` |
| 1084 | `edf2d417` | `Rule` | `Bilinear Discretization (S4)` | `A_d = (I - Delta*A/2)**(-1)*(I + Delta*A/2), B_d = (I - Delta*A/2)**(-1)*Delta*B (the S4 convention) with the same C` |
| 1085 | `7ec9c7c1` | `Rule` | `SSM Convolution Kernel` | `K[n] = C*A_d**n*B_d (n = 0..L - 1), y = K * u; transfer function H(z) = C*(z*I - A_d)**(-1)*B_d + D with poles = eigenvalues of A_d = e**(Delta*lambda_i(A)) (inside the unit circle iff Re(lambda_i) < 0)` |
| 1086 | `02d8ad46` | `Rule` | `SSM Truncated Generating Function (S4)` | `K^(z) = sum_(l=0..L-1) K[l]*z**l = C*(I - (A_d*z)**L)*(I - A_d*z)**(-1)*B_d; evaluated at the L-th roots of unity it equals the DFT of the kernel and is computed through a Cauchy kernel (S4) instead of explicit matrix powers` |
| 1087 | `7d7ab976` | `Rule` | `Diagonal SSM (S4D / S5)` | `with A = diag(lambda_1..lambda_N) the kernel is K[n] = sum_i c_i*b_i*(e**(Delta*lambda_i))**n (a sum of N decaying complex exponentials, a Vandermonde matrix times coefficients); S5 uses the parallel scan on the diagonal recurrence` |
| 1088 | `bfaf425f` | `Rule` | `HiPPO-LegS and Stability` | `HiPPO matrices have eigenvalues with Re < 0 so all discrete poles satisfy \|e**(Delta*lambda)\| < 1; the Delta parameter sets each pole radius and hence the memory timescale 1/(Delta*\|Re(lambda)\|)` |
| 1089 | `33980769` | `Rule` | `Selective SSM (Mamba) Discretization` | `A_d[n] = e**(Delta[n]*A), B_d[n] = (Delta[n]*A)**(-1)*(e**(Delta[n]*A) - I)*Delta[n]*B[n] ~ Delta[n]*B[n] (Euler approximation used in practice); time-varying, so there is no convolution form and the scan is used` |
| 1090 | `80329ed0` | `Rule` | `Mamba-2 / SSD Semiseparable Form` | `with scalar decay a_t per head, y = M*x with M_(ij) = C_i**T*B_j*prod_(k=j+1..i) a_k for i >= j (a 1-semiseparable mask times a low-rank matrix); equals causal linear attention with a decay mask` |
| 1091 | `ec6e3a9c` | `Rule` | `Linear Recurrent Unit (LRU)` | `h[n] = lambda*h[n - 1] + gamma*B*x[n] with diagonal complex lambda = e**(-e**nu + i*theta) (so \|lambda\| < 1 by construction) and gamma = sqrt(1 - \|lambda\|**2) (variance-preserving normalization for white input)` |
| 1092 | `e362c054` | `Rule` | `LRU Stability Parameterization` | `\|lambda\| = e**(-e**nu) in (0, 1); radius concentrated in a ring [r_min, r_max] at initialization to set the memory range; the phase theta in [0, 2*pi) sets oscillation frequency` |
| 1093 | `4cc86e6e` | `Rule` | `RWKV Time-Mixing (WKV)` | `wkv[n] = (sum_(i<n) e**(-(n - 1 - i)*w + k_i)*v_i + e**(u + k_n)*v_n)/(sum_(i<n) e**(-(n - 1 - i)*w + k_i) + e**(u + k_n)); the exponentially weighted numerator and denominator are single-pole filters with pole e**(-w) and the current token receives a bonus u` |
| 1094 | `f9dfb22f` | `Rule` | `RetNet Retention` | `S_n = gamma*S_(n - 1) + K_n**T*V_n, y_n = Q_n*S_n (decay pole gamma in (0, 1), per-head); the parallel form multiplies the attention matrix by the decay mask D_(nm) = gamma**(n - m) for n >= m` |
| 1095 | `1abf1894` | `Rule` | `Linear Attention as an Integrator` | `S_n = S_(n - 1) + phi(k_n)*v_n**T, z_n = z_(n - 1) + phi(k_n), y_n = phi(q_n)**T*S_n/(phi(q_n)**T*z_n): a recurrence with pole at z = 1 (no forgetting); decay gates (GLA, Mamba-2) move the pole inside the unit circle` |
| 1096 | `9f6b8239` | `Rule` | `Leaky-Integrator RNN Cell` | `h[n] = (1 - a)*h[n - 1] + a*tanh(W*x[n]) (leak a in (0, 1]): exponential smoothing of the activations with pole 1 - a (liquid / echo-state style)` |
| 1097 | `9631af15` | `Rule` | `Gated Recurrence as a Time-Varying Pole` | `LSTM cell c[n] = f[n]*c[n - 1] + i[n]*g[n]; GRU h[n] = (1 - z[n])*h[n - 1] + z[n]*h_tilde[n]; the forget/update gate plays the role of the pole location (instantaneous pole in [0, 1])` |
| 1098 | `045ec01c` | `Rule` | `Vanishing and Exploding Gradients` | `backpropagation through the linear recurrence h[n] = lambda*h[n - 1] + x[n] gives dh[n]/dh[n - k] = lambda**k (impulse response h[k] = lambda**k); \|lambda\| < 1 decays, \|lambda\| > 1 explodes; for the matrix case the singular values of A**k govern the rate` |
| 1099 | `bb50bd8e` | `Rule` | `Backprop Through Time as the Adjoint System` | `for a linear filter y = h * x the gradient with respect to the input is the correlation with the kernel: dL/dx[n] = sum_k h[k]*dL/dy[n + k], i.e. the anti-causal system H(1/z) (adjoint)` |
| 1100 | `47cfbee2` | `Rule` | `Residual Connection as a Transfer Function` | `y = x + F(x) for a linear F has H(z) = 1 + F(z); a stack of L residual blocks multiplies as prod_l (1 + F_l(z)) (an unrolled Euler step of an ODE when F is small)` |
| 1101 | `e938a6a9` | `Rule` | `Causal 1-D Convolution Layer as an FIR Filter` | `y[n] = sum_(k=0..K-1) w[k]*x[n - k] <-> H(z) = sum_(k=0..K-1) w[k]*z**(-k); left padding with K - 1 zeros makes it causal` |
| 1102 | `4d0c7d04` | `Rule` | `Dilated Convolution` | `dilation d replaces z by z**d: H(z**d) (the kernel upsampled with zeros); receptive field (K - 1)*d + 1; stacked dilations 1, 2, 4, ... give exponential receptive-field growth (WaveNet)` |
| 1103 | `038b7fd3` | `Rule` | `Strided Convolution and Pooling` | `stride s equals filtering followed by the decimator (down s), producing aliasing unless the kernel is low-pass (anti-aliased pooling uses a blur filter before the decimator)` |
| 1104 | `085c0ef6` | `Rule` | `Transposed Convolution` | `expander (up s) followed by an FIR filter (zero-stuffing then filtering); checkerboard artifacts correspond to the polyphase components of the kernel having unequal sums` |
| 1105 | `a2fa8a79` | `Rule` | `Receptive Field and Effective Kernel of a Stack` | `the composition of L convolution layers (without nonlinearity) has the polynomial product H(z) = prod_l H_l(z**(d_l)) with kernel length 1 + sum_l (K_l - 1)*d_l*(stride products)` |
| 1106 | `6361639d` | `Rule` | `Sinusoidal Positional Encoding` | `PE(pos, 2*i) = sin(pos*omega_i), PE(pos, 2*i + 1) = cos(pos*omega_i), omega_i = 10000**(-2*i/d): pure sinusoids with Z-transform z*sin(omega_i)/(z**2 - 2*cos(omega_i)*z + 1); a shift by k positions is a rotation by the angle k*omega_i (time-shift property)` |
| 1107 | `7060eabb` | `Rule` | `Rotary Position Embedding (RoPE)` | `rotates the pair (q_(2i), q_(2i+1)) by the angle pos*omega_i; the inner product <R_m q, R_n k> depends only on m - n, a convolutional (Toeplitz) structure with the Fourier modes e**(i*omega_i*(m - n))` |
| 1108 | `b9b69286` | `Rule` | `Cumulative Sum Layer` | `y[n] = sum_(k<=n) x[k] <-> H(z) = 1/(1 - z**(-1)); first-difference layer y[n] = x[n] - x[n - 1] <-> 1 - z**(-1) (inverse pair)` |
| 1109 | `90bd10f9` | `Rule` | `ALiBi / Exponential Decay Bias` | `attention bias -m*(n - k) (linear in distance) equals exponential weights e**(-m*(n - k)), an EMA-type kernel with pole e**(-m) on the key-position axis` |
| 1110 | `ff4b28ab` | `Rule` | `Hawkes Process (Discrete)` | `intensity lambda[n] = mu + sum_(k>=1) phi[k]*N[n - k]; mean rate E[N] = mu/(1 - Phi(1)) with Phi(1) = sum phi[k] < 1 (stationarity); the Z-transform of the kernel phi controls the spectrum S(z) = mu/(1 - Phi(1))*1/\|1 - Phi(z)\|**2 on \|z\| = 1` |
| 1111 | `cab359c5` | `Rule` | `Batch Statistics as EMA` | `BatchNorm running mean/variance m <- (1 - momentum)*m + momentum*batch_stat is an EMA with pole 1 - momentum (PyTorch momentum 0.1 gives window about 10 batches)` |
| 1112 | `144891bd` | `Rule` | `Sliding Window Averages` | `SMA of length W is the boxcar FIR (1 - z**(-W))/(W*(1 - z**(-1))); EMA with beta = 1 - 2/(W + 1) has comparable lag (about (W - 1)/2 samples)` |
| 1113 | `9e9d31df` | `Rule` | `Group Delay of EMA` | `for pole beta the group delay at DC is beta/(1 - beta) samples; boxcar of length W has (W - 1)/2` |
| 1114 | `165f05fa` | `Rule` | `Online Variance (Welford) Recurrence: mean_n = mean_(n-1) + (x_n - mean_(n-1))/n is the EMA with time-varying gain 1/n (pole (n - 1)/n` | `1, i.e. an integrator in the limit)` |
| 1115 | `b567b7b2` | `Rule` | `Discrete Diffusion / Linear Gaussian Forward Process` | `x_t = sqrt(1 - beta_t)*x_(t-1) + sqrt(beta_t)*eps is a time-varying first-order recursion; for constant beta the pole is sqrt(1 - beta) and the marginal variance tends to 1` |
| 1116 | `82d8a546` | `Rule` | `Learning-Rate Warmup as Filtering Lag` | `a linear warmup of N_w steps is the transform of a ramp; the delayed start corresponds to a group delay of N_w/2 steps relative to a step input` |
| 1117 | `625e0f9e` | `Rule` | `Loss-Curve Smoothing` | `plotting an EMA of the loss with smoothing weight beta introduces a lag of beta/(1 - beta) steps; zero-phase (forward-backward) EMA removes the lag` |


### Part P07 — FALLBACK AND APPROXIMATION METHODS: Z TRANSFORM  (leaves 1118..1295)


#### P07.C01 Z Fallback Diagnosis And Method Selection (checked items marked checked, others are standard results)  (leaves 1118..1123, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1118 | `8eacf8c8` | `Rule` | `Z fallback ladder: Use when X(z)=sum_n x[n] z^(-n) has no table row or property match. 1 x[n] is a finite sequence` | `exact polynomial in 1/z. 2 x[n] is a sum of c n^k a^n -> table plus shift and differentiation rules. 3 x[n] is a sampled analytic signal -> sampled-data map from the Laplace catalog (impulse, step, matched, bilinear). 4 x[n] from a recurrence -> rational by the difference-equation catalog. 5 only samples of X on circles needed -> truncated sum with FFT or chirp evaluation. 6 a rational model of finite order wanted from data -> Prony, Steiglitz-McBride, Pade, vector fitting, AAA. 7 stability question -> Jury or Schur-Cohn on the denominator, never root-finding of a high-degree monomial-basis polynomial alone. 8 implementation in fixed point -> second-order sections, lattice, scaling analysis.` |
| 1119 | `da775004` | `Rule` | `Z decision features` | `finite or infinite support, causal or two-sided, growth radius R of \|x[n]\|^(1/n), noise level, required dynamic range in dB, order of a rational model, closeness of poles to the unit circle (distance 1-\|p\| sets conditioning), dimension d, and whether only a value, only a stability verdict, or a whole model is required.` |
| 1120 | `82044da1` | `Rule` | `Cost model for a Z evaluation` | `one Horner pass costs N complex multiply-adds per point z, so M points cost N*M; an FFT on a circle of radius r with M points costs O(M log M) after N<=M input scalings x[n] r^(-n); Bluestein chirp evaluation of M arbitrary points on an arc costs O((N+M) log(N+M)) with three FFTs of size L>=N+M-1; Goertzel gives one point at N real multiplies per sample plus a final complex step.` |
| 1121 | `ce574e7e` | `Rule` | `Closed-form-failure signs for Z sums` | `terms with n^p, p non-integer, log n, n!, binomial(n,n/2) type central terms, products of exponentials of n^2 (theta type), data given only as samples, x[n] defined by a non-linear recurrence, or a two-sided sequence whose two halves have disjoint radii (no ROC).` |
| 1122 | `b39b866e` | `Rule` | `Two-method check for Z values` | `evaluate X(z) by the truncated sum and by the rational surrogate (or by two different truncation lengths N and 2N); accept when the difference is under tolerance at three points spread over the ROC, one near the inner boundary. Checked, N=16 FFT inversion errors in the inverse part agree with the next aliased term to 20 percent.` |
| 1123 | `861e13ad` | `Rule` | `Z method ranking by dynamic range` | `for 60 dB or less use FFT on the unit circle after a mild exponential window; for 100 dB or more use circle radius r<1 inside the ROC with scaling r^(-n) in extended precision; for 200 dB or more use arbitrary-precision rational arithmetic or interval truncation with a tail bound.` |


#### P07.C02 Truncated And Windowed Z-Sum Evaluation  (leaves 1124..1135, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1124 | `6d295c9e` | `Rule` | `Truncation tail bound for causal x` | `if \|x[n]\|<=C rho^n for n>=N and \|z\|>rho then \|X(z)-sum_(n<N) x[n]z^(-n)\| <= C (rho/\|z\|)^N /(1-rho/\|z\|); choose N = ceil(ln(C/(tol(1-rho/\|z\|)))/ln(\|z\|/rho)). Checked on x[n]=0.9^n: tail at \|z\|=1, N=100 equals 0.9^100/(0.1)=2.7e-4 times 1.0 as stated.` |
| 1125 | `c1fd1aa9` | `Rule` | `Required length near the ROC boundary` | `N grows like ln(1/tol)/ln(\|z\|/rho) ~ ln(1/tol)/(\|z\|/rho-1); at \|z\|=1.01 rho for 1e-12 accuracy N is about 2800; use a convergence accelerator (Wynn epsilon, Pade of the partial sums in 1/z) or move to a rational surrogate instead of lengthening N.` |
| 1126 | `67502841` | `Rule` | `Cesaro and Fejer window evaluation on the unit circle` | `weighting x[n] by (1-\|n\|/N) turns the partial sum into the Fejer mean, non-negative kernel, no Gibbs overshoot, error O(1/N) for jump-type spectra versus ringing of 9 percent of the jump for the rectangular truncation; use when X(e^jw) has a discontinuity (ideal filters).` |
| 1127 | `9702f09a` | `Rule` | `Smooth taper (Kaiser, Gaussian, exponential) truncation` | `window w[n] with sidelobe level S dB makes the leakage error floor S below the main lobe at the cost of main-lobe width 2 beta/N type broadening; Kaiser beta=0.1102(A-8.7) for A>50 dB (standard Kaiser design formula, unchecked here).` |
| 1128 | `a35f4d96` | `Rule` | `Exponential weighting as radius shift` | `replacing x[n] by x[n]r^(-n) evaluates X on \|z\|=r; for 1/z pole radius p the unit-circle sum diverges when r<p, so shift r>p and divide the result of the later inverse by r^n; conditioning cost is the amplification r^(-n) for noise and round-off, up to r^(-N) at the last sample.` |
| 1129 | `f456598d` | `Rule` | `Aliasing error of an M-point FFT evaluation of a length-N sequence` | `the M samples X(r e^(2 pi j k/M)) are exact DFT values of the M-periodised sequence sum_m x[n+mM] r^(-mM); when N<=M there is no aliasing, otherwise the error is the first alias term x[n+M] r^(-M) (checked in the inverse-Z part).` |
| 1130 | `7bd8320e` | `Rule` | `Zero-padding for dense plotting of X(e^jw)` | `padding to M>=8N gives smooth interpolation (Dirichlet kernel) but adds no information; frequency resolution of the true spectrum stays 2 pi/N; peaks located by parabolic interpolation on log-magnitude have error O((1/M)^2) in the bin-fraction for a locally quadratic peak.` |
| 1131 | `1e6fd3c1` | `Rule` | `Horner versus power-table evaluation` | `Horner in 1/z has backward error bounded by gamma_(2N) sum \|x[n]\|\|z\|^(-n), stable when \|z\|>=1; for \|z\|<1 the terms grow and the rescaled Horner in z (reverse polynomial) is the stable direction; choose the direction so the largest partial term is first.` |
| 1132 | `60fdea3a` | `Rule` | `Compensated Horner (error-free transformations)` | `evaluates polynomials near multiple roots with result as accurate as 2x working precision, relative error u + gamma_(2N)^2 cond(p,z), cost about 11 N flops; use for Z polynomials with clustered roots near the unit circle.` |
| 1133 | `24167693` | `Rule` | `Clenshaw-type evaluation in a Chebyshev or Faber basis` | `for X analytic in an annulus the Laurent series converges geometrically, and a Chebyshev-Fourier expansion on a circle of radius r evaluated by Clenshaw avoids the r^(-n) amplification of the monomial form; cost 2N per point.` |
| 1134 | `f78d6b7f` | `Rule` | `Sample-and-hold of the sum on a Cauchy contour` | `evaluating X on several circles r_1,r_2 and checking that the Laurent coefficients computed from each agree is a direct test that both circles lie in the ROC (see ROC detection chapter).` |
| 1135 | `20f898c7` | `Rule` | `Kahan-Babuska-Neumaier summation for the Z sum` | `reduces the summation error from O(N u) to O(u + N u^2) sum\|x[n]\|\|z\|^(-n); essential for N>1e6 samples with alternating signs near z=-1.` |


#### P07.C03 ROC Detection And Convergence Radius Estimation  (leaves 1136..1148, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1136 | `2f42fd9b` | `Rule` | `Cauchy-Hadamard numerical estimate` | `R = limsup \|x[n]\|^(1/n); estimate from the tail by R_hat = max over n in [N/2,N] of \|x[n]\|^(1/n); converges only like (C^(1/n)) = exp(ln C/n), so the relative bias is ln C/(N ln R); error O(1/N) for pure geometric tail and O(ln N/N) for polynomially corrected tails n^k a^n.` |
| 1137 | `75205cb6` | `Rule` | `Ratio test estimate` | `R_hat = lim \|x[n]/x[n+1]\|; exact in the limit for a unique dominant pole, error O(1/n) for n^k a^n (ratio is a(1+k/n)), and fails (oscillates or has no limit) when complex conjugate poles share the radius; use the second-order version below.` |
| 1138 | `ae033517` | `Rule` | `Second-order ratio test for conjugate poles` | `with s_n=x[n+1]/x[n] and the Hankel determinant x[n]^2 - x[n-1]x[n+1] one obtains p^2 from x[n+1]x[n-1]-x[n]^2 over x[n]x[n-2]-x[n-1]^2 in the pure damped sinusoid case; gives the radius to near machine precision for exact rank-2 data (standard Prony reduction, unchecked numerically).` |
| 1139 | `9ea36993` | `Rule` | `Domb-Sykes plot for the singularity of the generating function` | `plot x[n]/x[n-1] against 1/n; the intercept at 1/n=0 is 1/R and the slope gives the singularity exponent: x[n]~n^(g-1) R^(-n) gives ratio R^(-1)(1+(g-1)/n); error O(1/n^2) after linear extrapolation, a Richardson step in 1/n.` |
| 1140 | `e36d7e81` | `Rule` | `Richardson on ratios` | `with r_n = x[n]/x[n-1] and r_n = r(1+c/n+d/n^2) the combination n r_n - (n-1) r_(n-1) cancels c and has error O(1/n^2); repeat once more for O(1/n^3) (Levin-type sequence transformations for general behaviour).` |
| 1141 | `a349aea7` | `Rule` | `Pade-Hermite detection of singularities of X(1/z)` | `form Pade [L/M] approximants of X at z=inf using the first L+M+1 samples; zeros of the denominator track the nearest singularities; stable ones (persisting across (L,M) changes) are poles, spurious pole-zero pairs (Froissart doublets) appear with noise and are removed by tolerance on residue size relative to nearest zero distance.` |
| 1142 | `507ae679` | `Rule` | `Froissart doublet filter` | `a Pade pole q_k and zero within distance eps_d of each other with residue \|r_k\|<eps_r max\|r\| is noise; remove by SVD-truncated Hankel (tolerance sigma_(k+1)/sigma_1) before extraction; standard in AAA and Hankel-SVD rational methods.` |
| 1143 | `d8ba55a3` | `Rule` | `Hankel rank test for a rational sequence` | `the Hankel matrix H_(ij)=x[i+j] of a sequence with McMillan degree n has rank exactly n; numerical rank by SVD with threshold tol sigma_1 detects the degree; the singular-value gap sigma_n/sigma_(n+1) measures identifiability and must exceed noise to signal ratio.` |
| 1144 | `a82af647` | `Rule` | `Two-sided ROC from both tails` | `split x into causal part x_+ (n>=0) and anticausal part x_- (n<0); radii R_+ = limsup \|x_+[n]\|^(1/n), R_- = liminf \|x_-[-n]\|^(-1/n); ROC is R_+<\|z\|<R_-, empty when R_+>=R_-, which is the detection of a non-existent two-sided Z transform; check by fitting each tail separately.` |
| 1145 | `876a62aa` | `Rule` | `Unit-circle membership test` | `stable (BIBO) sequence iff sum\|x[n]\|<inf iff ROC contains \|z\|=1; numerical diagnostic is the monotone partial sum of \|x[n]\| over doubling blocks; geometric growth of blocks by a factor <1 indicates convergence, a factor >=1 divergence.` |
| 1146 | `42ab04a9` | `Rule` | `Growth rate from the log-slope` | `fit ln\|x[n]\| against n by least squares over a window where no zero crossings occur; slope gives ln R^(-1); use the envelope (Hilbert magnitude or local maxima) for oscillating tails; standard error of slope ~ sigma/(N^(3/2)) for N points with log-noise sigma.` |
| 1147 | `30ce61e9` | `Rule` | `ROC under operations` | `rule table is exact (x[n-k] keeps the ROC except 0 or inf, a^n x[n] scales by \|a\|, x[-n] inverts, convolution intersects, multiplication in n gives the product-ROC annulus R1 S1 < \|z\| < R2 S2); use these to predict the ROC before any numerical evaluation and compare with the measured radius as a diagnostic.` |
| 1148 | `e45631e0` | `Rule` | `Rational ROC from poles` | `the ROC of a rational X(z) is bounded by pole moduli only; distinct annuli give distinct sequences of the same X(z); numerical stability diagnostic is the minimum pole modulus gap, since two poles at nearly equal modulus make the annulus thin and the two-sided inverse sensitive.` |


#### P07.C04 Prony, Steiglitz-McBride And Exponential Fitting To Get Rational Models  (leaves 1149..1164, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1149 | `972527b2` | `Rule` | `Prony method (least squares)` | `for x[n] = sum over k=1 to p of c_k z_k^n solve the linear prediction x[n] = -(a_1 x[n-1] + a_2 x[n-2] + up to a_p x[n-p]) for n=p to N-1 by least squares, the roots of the polynomial z^p + a_1 z^(p-1) + up to a_p give the z_k, then solve the Vandermonde system for c_k; cost O(N p^2 + p^3); exact for noiseless exponentials (checked: poles 0.9 and 0.5 recovered to 5e-14 from 8 samples).` |
| 1150 | `55513114` | `Rule` | `Prony noise sensitivity` | `the estimator is biased in noise because the regression matrix contains noisy x; checked with Gaussian noise of standard deviation 1e-2 on a two-pole signal of amplitude 2 and 1: pole 0.5 moved to 0.504 (0.8 percent), pole 0.9 to 0.9024; with 1e-6 noise the errors were 3e-6 and 2e-7; error grows like the inverse of the Vandermonde conditioning of the true poles.` |
| 1151 | `d09359da` | `Rule` | `Total least squares Prony (Kumaresan-Tufts SVD)` | `replace the least-squares solve by a rank-p truncated SVD of the (N-L)xL+1 Hankel matrix with L about N/3 to 2N/3 (forward-backward prediction), then roots of the polynomial built from the signal subspace; reduces bias to O(noise^2) and attains the Cramer-Rao bound at high signal-to-noise ratio; cost O(N L^2).` |
| 1152 | `4befec78` | `Rule` | `Matrix pencil method (Hua-Sarkar)` | `from Hankel matrices Y1, Y2 (shifted by one column) the poles are the generalised eigenvalues of Y2 - lambda Y1 after SVD projection to rank p; no polynomial rooting, more robust than Prony for noisy data, variance close to the Cramer-Rao bound for SNR above the threshold; cost O(N L^2).` |
| 1153 | `b824ce96` | `Rule` | `ESPRIT for damped exponentials` | `signal subspace U of the Hankel matrix, rotation Psi = (U_up)^+ U_down, poles = eig(Psi); invariance holds exactly for noiseless data; sensitivity is governed by the condition number of the pole Vandermonde and by the gap sigma_p/sigma_(p+1).` |
| 1154 | `087d02a3` | `Rule` | `Model-order selection` | `choose p from the singular value gap or from the criteria AIC = N ln(residual variance) + 2 (2p) and MDL = N ln(residual variance) + (2p) ln N; both are standard; AIC overfits for small N, MDL is consistent for large N.` |
| 1155 | `09f108cc` | `Rule` | `Steiglitz-McBride iteration` | `fit y[n] to B(z)/A(z) by repeating (a) filter input u and output y by 1/A_(i-1)(z), (b) solve linear least squares for B_i and A_i on the filtered data; at a fixed point the gradient of the true output-error criterion vanishes only when data are noise-free, otherwise the estimate is biased unless the model is correct and noise is white at the output; cost O(N (p+q)^2) per iteration.` |
| 1156 | `50d2b3bc` | `Rule` | `Steiglitz-McBride stationary points` | `for exact rational data of matching order the iteration converges to the true model in one step when started with A_0=1 only if the data are impulse responses of an all-pole system; in general convergence needs 3 to 10 iterations and may stall at a local minimum for poles near the unit circle; monitor the change of the denominator and stop below 1e-8.` |
| 1157 | `37cda779` | `Rule` | `Output-error Gauss-Newton refinement` | `after Steiglitz-McBride start, minimise sum (y[n]-B/A u[n])^2 by Gauss-Newton with the exact sensitivity filters (1/A)u shifted for each coefficient; quadratic convergence near the optimum, cost O(N (p+q)) per iteration; guard with Levenberg-Marquardt and a stability projection (reflect poles outside the unit circle).` |
| 1158 | `acb46f9a` | `Rule` | `Instrumental-variable (refined IV) for noisy outputs` | `regress on delayed-input instruments uncorrelated with output noise, giving consistent estimates for white and coloured output noise; variance larger than the maximum likelihood estimate by a factor that depends on pole proximity, about a factor 2 to 5 typical.` |
| 1159 | `beed5b69` | `Rule` | `Kalman and extended-Kalman recursive fitting` | `treat the unknown parameters (poles, residues) as state with random walk, linearise the measurement x[n]=sum c_k z_k^n; recursion cost O(p^2) per sample and tracks time-varying poles; fails with divergence when the initial covariance underestimates the pole error; use an unscented or square-root form for stability.` |
| 1160 | `60c4f432` | `Rule` | `Variable projection for sums of exponentials` | `eliminate the linear residues c by projection and optimise only the p nonlinear poles with Gauss-Newton (Golub-Pereyra Kaufman form); reduced problem has fewer local minima and the Kaufman Jacobian saves a factor 2 in cost; standard for exponential fitting with p up to 20.` |
| 1161 | `ab0c0fea` | `Rule` | `Exponential-sum compression of kernels (Beylkin-Monzon)` | `approximate a smooth positive sequence x[n] by sum c_k z_k^n with p ~ O(log(1/eps)) terms found by Hankel SVD on a suitable grid; cost O(N p) per use of recurrence evaluation instead of O(N) kernel storage; relative accuracy eps in the whole range, poles real and positive for completely monotone kernels.` |
| 1162 | `4c6d3d7d` | `Rule` | `Conditioning of exponential fitting` | `the Vandermonde matrix of p poles on the unit circle with minimum separation delta has condition number about 1+2pi/(N delta) for N>1/delta (Moitra bound, standard); resolution below 1/N in angle is possible only with noise-to-signal below (delta N)^(-2p) type limits (super-resolution cliff).` |
| 1163 | `ea38a990` | `Rule` | `Harmonic inversion by filter diagonalisation` | `diagonalise the Hankel pair (U0,U1) of the Krylov matrices from the signal over a window of the Fourier spectrum; yields frequencies and damping with accuracy far beyond the Fourier resolution when the model is exact; cost O(M^3) with M the number of poles in the window.` |
| 1164 | `881ac93f` | `Rule` | `Whitened SVD denoising (Cadzow)` | `iteratively project the Hankel matrix onto rank-p then average anti-diagonals; converges linearly to a rank-p Hankel matrix in noise below SNR threshold; each iteration costs one truncated SVD, O(L N p) with randomised SVD; common pre-step before Prony.` |


#### P07.C05 Pade And Rational Approximation Of X(z)  (leaves 1165..1179, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1165 | `fd7467b2` | `Rule` | `Pade [L/M] from series coefficients` | `with X(z)=sum_(n>=0) x[n] w^n, w=1/z, choose denominator q_0=1 by solving the Toeplitz system sum_(m=1..M) q_m x[k-m] = -x[k], k=L+1..L+M, numerator by convolution; cost O(M^3) (or O(M^2) Levinson-Durbin); exact when the sequence is rational with degree at most (L,M).` |
| 1166 | `c0582a0a` | `Rule` | `Pade conditioning` | `coefficient Toeplitz condition number grows like exp(c M) for poles near \|w\|=1; use the SVD-regularised variant (Gonnet-Guettel-Trefethen robust Pade) to remove Froissart doublets; checked sequence 2*0.9^n+0.5^n is recovered exactly with M=2.` |
| 1167 | `148b671a` | `Rule` | `Pade-Borel and Pade-Laplace for divergent sequence sums` | `for x[n] with factorial growth the Z sum diverges for every z; Borel sum with Pade of the Borel transform gives a finite value; error bounded by the Pade convergence only under Stieltjes or Hamburger moment conditions; otherwise the result is a heuristic.` |
| 1168 | `e55b64b5` | `Rule` | `Levy linearised rational fit on frequency data` | `minimise sum \|D(w_k) H_k - N(w_k)\|^2 over polynomial coefficients; linear least squares, cost O(K (p+q)^2); biased toward high frequencies because of the weight \|D\|; correct by iteration.` |
| 1169 | `fe463f66` | `Rule` | `Sanathanan-Koerner iteration` | `weight the Levy residual by 1/\|D_(i-1)(w_k)\| and repeat; converges to the weighted nonlinear least squares solution when it converges; typical 5 to 15 iterations; failure by stagnation when pole-zero cancellations occur; use orthogonal vector bases (Forsythe, Chebyshev, partial-fraction) to avoid ill-conditioning.` |
| 1170 | `f19e53bc` | `Rule` | `Vector fitting (Gustavsen-Semlyen)` | `iterate relocation of poles by solving sigma(s)H(s) = N(s) with sigma and N in the partial-fraction basis with the current poles; the new poles are zeros of sigma (eigenvalues of A - b c^T/d); cost O(K p^2) per iteration with QR; handles thousands of frequencies and p up to hundreds; enforce passivity or stability after fitting; for the Z plane apply to w=e^(jw) and reflect unstable poles.` |
| 1171 | `c745b512` | `Rule` | `Barycentric rational interpolation (AAA, Nakatsukasa-Sete-Trefethen)` | `greedy selection of support points to minimise the residual over a sample set, representation r(z)=sum w_j f_j/(z-z_j) over sum w_j/(z-z_j), weights from the smallest right singular vector; cost O(M m^3) for m terms and M samples; machine-precision accuracy typical, poles may include spurious Froissart pairs removed by cleanup.` |
| 1172 | `e6c06bbe` | `Rule` | `Loewner-matrix interpolation (Mayo-Antoulas)` | `build Loewner and shifted Loewner matrices from left and right interpolation data; the rank of the Loewner matrix gives the McMillan degree and the descriptor realisation (E,A,B,C) interpolates exactly; cost O(k^3) via SVD; handles MIMO tangential data and noise via truncation.` |
| 1173 | `332bb908` | `Rule` | `Rational Krylov and moment matching` | `matching the first 2m moments of H about w=0 by Lanczos on (A,b,c) yields the m-th Pade approximant implicitly (PVL), stable for the Arnoldi (one-sided) variant that matches m moments; no explicit moment computation, avoiding the exponentially bad moment conditioning.` |
| 1174 | `ab451861` | `Rule` | `Optimal Hankel norm approximation (AAK)` | `for stable H of McMillan degree n the best approximation of degree k in Hankel norm has error exactly sigma_(k+1); the H-infinity error is bounded by the sum of the remaining singular values; cost O(n^3); realises a state-space reduction with a rigorous bound.` |
| 1175 | `c48aae88` | `Rule` | `Balanced truncation error law` | `truncating a stable system at order r gives the H-infinity error at most 2 sum_(k>r) sigma_k and at least sigma_(r+1); cost O(n^3) dense or O(n r^2) with low-rank ADI Gramians for large n; discrete form uses the Stein equation A P A^T - P + B B^T = 0.` |
| 1176 | `8891abde` | `Rule` | `Thiran fractional-delay all-pass for non-integer d` | `D(1/z) = sum over k=0 to N of (-1)^k C(N,k) prod over n=0 to N of (d-N+n)/(d-N+k+n) z^(-k) with H(z) = z^(-N) D(z)/D(1/z) as the all-pass (denominator D, reversed numerator); maximally flat group delay equal to d at w=0, always stable for d>N-1; phase error O(w^(2N+1)).` |
| 1177 | `29934f2c` | `Rule` | `Allpass and Laguerre expansion for sequences with slow decay` | `expand X(z) in Laguerre functions with pole a (\|a\|<1); the coefficient sequence decays geometrically at rate ((p-a)/(1-a p)) for pole p, so a well-chosen a gives a short model; optimal a minimises the sum of the squared coefficients (Fu-Dumont rule).` |
| 1178 | `57284f91` | `Rule` | `Orthonormal basis functions (Kautz, GOBF)` | `choose a set of fixed poles as a basis of the model space and fit linear coefficients; convergence rate set by max_k \|(p-a_k)/(1-a_k p)\| for a pole p; reduces the nonlinear fit to one linear least squares; sensitivity to pole choice small when a_k is within the pole cluster.` |
| 1179 | `363764be` | `Rule` | `Rational approximation of irrational transfer functions` | `the discrete fractional operator (1-z^(-1))^alpha approximated by Oustaloup-type zero-pole recursion or Pade of the binomial series, error ripple below 1 dB over the chosen band with 5 poles per decade; outside the band the slope is lost.` |


#### P07.C06 Two-Sided And Bilateral Sequences  (leaves 1180..1188, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1180 | `e220ad01` | `Rule` | `Bilateral splitting` | `X(z)=X_+(z)+X_-(z) with X_+ analytic outside radius R_+ and X_- analytic inside R_-; evaluate X_+ by the causal sum in 1/z and X_- by the anticausal sum in z, each with its own truncation bound; the ROC is the annulus and the evaluation must lie inside it.` |
| 1181 | `e8358196` | `Rule` | `Annulus Laurent coefficient via two circles` | `for a function known on \|z\|=r_1 and \|z\|=r_2 both in the ROC, the coefficient x[n] is the same on both within the aliasing errors; their difference is a built-in error estimator (r_1^n times DFT_1 versus r_2^n times DFT_2).` |
| 1182 | `ad8e6cee` | `Rule` | `Two-sided sequences with different ROC` | `the same rational X(z) has distinct sequences for each annulus; always attach the ROC or the causality condition; failure mode is treating unit-circle evaluation as legitimate when the circle is not in the annulus (the DTFT then does not exist).` |
| 1183 | `12099269` | `Rule` | `Time-reversal and causality fix: for an anticausal-only sequence substitute z` | `1/z and treat as causal; cost zero; check by comparing ROC reciprocals (R -> 1/R).` |
| 1184 | `267114f8` | `Rule` | `Hilbert-transform pair between real and imaginary parts` | `for a causal sequence the DTFT real and imaginary parts are discrete Hilbert pairs; used to reconstruct a missing phase or a missing symmetric part with FFT of cost O(N log N) and aliasing error from the spectral truncation.` |
| 1185 | `627e187f` | `Rule` | `Wiener-Hopf (spectral) factorisation of a two-sided sequence` | `S(z) = G(z) G(1/z) with G minimum phase, computed by the cepstral method (log, causal fold, exp) at cost O(N log N) or by the Bauer or Schur algorithm; failure when S has zeros on the unit circle (spectrum not strictly positive).` |
| 1186 | `73739f9c` | `Rule` | `Autocorrelation to minimum-phase factor by Levinson-Durbin` | `reflection coefficients k_m with \|k_m\|<1 iff the autocorrelation sequence is positive definite; cost O(p^2), numerically stable in the lattice form, gives the all-pole spectral factor 1/A(z).` |
| 1187 | `2ad4f283` | `Rule` | `Cepstral minimum-phase reconstruction` | `c_hat[n] = 2 c[n] for n>0, c[0] for n=0, 0 for n<0, then H=exp(FFT(c_hat)); aliasing error r^(-M) for a minimum-phase decay rate r and M-point FFT; use at least 8 times the effective length.` |
| 1188 | `4e886be1` | `Rule` | `Fast two-sided evaluation` | `the bilateral transform of a sequence with finite support [-A,B] equals z^A times a polynomial of degree A+B in 1/z, evaluated with one Horner pass of length A+B+1; the single-sided truncation is exact.` |


#### P07.C07 Sampled-Data Relations And Their Error Laws  (leaves 1189..1205, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1189 | `ebfa7c2a` | `Rule` | `Impulse invariance map` | `H(z) = T sum_k c_k/(1-e^(p_k T) z^(-1)) from H(s) = sum_k c_k/(s-p_k); the digital response is the aliased sum H(e^(jwT)) = sum over integers m of H_c(j(w+2 pi m/T)); the error equals the first alias H_c(j(w-2 pi/T)) and is bounded by the stop-band level at fs/2, not improvable by increasing order; reject for high-pass or band-reject prototypes.` |
| 1190 | `68b40046` | `Rule` | `Impulse invariance DC gain correction` | `DC gain of the mapped filter is T sum c_k/(1-e^(p_k T)) not H(0); scale by the ratio H_c(0) to H_d(1); the rule is exact when the half-sample term x(0) of the response is not double counted: for a system with a jump at t=0 subtract c/2 sum_k.` |
| 1191 | `da2680eb` | `Rule` | `Step invariance (zero-order-hold equivalent)` | `H_zoh(z) = (1-z^(-1)) Z{H(s)/s sampled}; exact at the sample instants for piecewise-constant input; magnitude error from the hold is the sinc factor sin(wT/2)/(wT/2), phase lag wT/2; error O(wT)^2 in magnitude, one half-sample delay in phase.` |
| 1192 | `27fb5095` | `Rule` | `First-order-hold (triangle) equivalent` | `H_foh(z) = ((z-1)^2/(T z)) Z{H(s)/s^2}; non-causal when implemented as a ramp interpolation of the next sample, causal predictive FOH adds a one-sample delay; magnitude error O((wT)^2) instead of the hold phase lag; use when the signal is smooth and the lag matters.` |
| 1193 | `1fd28795` | `Rule` | `Matched-Z method` | `map each s-plane pole and zero to z=e^(sT); gain matched at a chosen frequency (DC by default); exact for the pole locations but zeros at infinity map to z=-1 only if added by hand, otherwise the magnitude collapses at the Nyquist; frequency-response error of the order (wT)^2 for the first-order case; unsafe for sampling interval T comparable to the fastest time constant.` |
| 1194 | `3c41546f` | `Rule` | `Matched-Z correction zeros` | `for a relative degree r of the analogue system insert r-1 zeros at z=-1 and fix the gain; this restores the Nyquist behaviour of the match; zeros at e^(sT) of nonminimum-phase zeros remain nonminimum-phase and give a poor map for stiff dynamics.` |
| 1195 | `cda0c11b` | `Rule` | `Bilinear transform` | `s=(2/T)(z-1)/(z+1); maps the left half plane exactly onto the unit disc, so stability is preserved for every T; no aliasing, but frequency warping w_a = (2/T) tan(w_d T/2); checked at w_d T = 2: w_a T = 3.115, so a 1.557 times stretch; relation w_d = (2/T) arctan(w_a T/2) compresses the band.` |
| 1196 | `4d2fa0a4` | `Rule` | `Prewarping rule: to place a digital critical frequency w_c exactly use the replacement s` | `w_c/tan(w_c T/2) (z-1)/(z+1); one frequency is exact, others are warped by w_a(w_d) with local ratio 1/(1-(w_d T)^2/12) near zero (relative error O((wT)^2/12) for small w).` |
| 1197 | `01477da4` | `Rule` | `Bilinear accuracy law` | `the map equals the (1,1) Pade approximant of e^(sT) ~ (1+sT/2)/(1-sT/2); its relative error is (sT)^3/12 at leading order, so integration is trapezoidal with local error O(T^3); with truncated frequency band wT<0.3 the magnitude error is below 1 percent for typical low-pass.` |
| 1198 | `50cebd64` | `Rule` | `Bilinear for state-space systems` | `the discrete system A_d=(I-A T/2)^(-1)(I+A T/2), B_d=sqrt(T)(I-A T/2)^(-1)B, C_d=sqrt(T) C (I-A T/2)^(-1), D_d=D+C (I-A T/2)^(-1) B T/2 preserves the controllability gramian structure up to scaling and the Hankel singular values; cost O(n^3).` |
| 1199 | `1ac24b31` | `Rule` | `Exact discretisation by the matrix exponential` | `A_d=e^(A T), B_d=integral_0^T e^(A tau) dtau B computed by the block exponential [[A,B],[0,0]] T (Van Loan); for zero-order hold this is exact at the samples; uses scaling and squaring with Pade order 13 (about 2 n^3 times (s+7) flops) and stays accurate unless \|\|A T\|\| is huge.` |
| 1200 | `e603a41e` | `Rule` | `Forward and backward difference maps (Euler)` | `s=(1-z^(-1))/T maps the left half plane to a disc centred at 1/2 and does not preserve stability for T>2 Re(-1/p); backward map s=(z-1)/(Tz) preserves stability but is dissipative: poles are pulled inside, error O(T) in the pole location; use only for crude control prototypes.` |
| 1201 | `5a948d39` | `Rule` | `Higher-order integrator maps (Al-Alaoui, Simpson mix, Tick)` | `s=(1/T) times the weighted mixture of forward and bilinear rules, relative magnitude error O((wT)^3) with weight 0.75 trapezoid + 0.25 backward; useful when a differentiator is needed and the bilinear map warps too much.` |
| 1202 | `614f1dac` | `Rule` | `Pole-zero invariance versus frequency response matching` | `give the three controlling facts for each digital design map: stability (preserved for impulse, bilinear, matched, ZOH with stable analogue plant), response match (exact on the frequency axis only for bilinear after prewarping), time response match (exact at samples for ZOH and impulse input).` |
| 1203 | `5adf99ec` | `Rule` | `Aliasing error bound for sampled spectra` | `\|H_d(e^(jwT)) - H_c(jw)/T\| <= (1/T) sum_(m not 0) \|H_c(j(w+2 pi m/T))\|; for a rolloff of order n in the stop band this is O((wT/(2 pi))^n) beyond the pass band; use an anti-alias filter of order at least ceil(log(10^(A/20))/log(fs/f_pass-1)) for attenuation A dB.` |
| 1204 | `c8e1b367` | `Rule` | `Multi-rate mapping for sampled-data systems with non-uniform time grids` | `lift the input over a period of N sub-steps to a block system (lifting, Bamieh-Pearson); stability equals the eigenvalues of the monodromy matrix inside the disc; cost O(n^3 N); needed when T varies periodically.` |
| 1205 | `045a1f9c` | `Rule` | `Delay in sampled-data models` | `the continuous delay tau = (d + eps) T with 0<=eps<1 yields an augmented state of d+1 sample delays and the modified Z (advanced) transform factor e^(-eps sT) mapped through the zero-order hold; exact at the samples for ZOH inputs (Franklin-Powell-Workman modified Z).` |


#### P07.C08 Multirate, Polyphase And Filter-Bank Fallbacks  (leaves 1206..1215, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1206 | `90665469` | `Rule` | `Noble identities` | `(down-sample by M after filter H(z^M)) equals (filter H(z) after down-sample by M) and the dual for up-sampling; used to move filters across rate changers and cut cost by the factor M.` |
| 1207 | `bcb2c649` | `Rule` | `Polyphase decomposition` | `H(z)=sum_(m=0..M-1) z^(-m) E_m(z^M); a decimator by M with an FIR of length L costs L/M multiply-adds per output sample instead of L; a CIC or half-band stage in the chain costs 1 add per sample per stage and has no multiplier.` |
| 1208 | `4192f59f` | `Rule` | `Cascaded integrator-comb (CIC) filter of order K, rate change R and differential delay D` | `H(z) = ((1-z^(-RD))/(1-z^(-1)))^K; DC gain (RD)^K needs K log2(RD) extra bits (Hogenauer register pruning bounds the safe truncation per stage); the pass-band droop is the K-th power of sin(w RD/2)/(RD sin(w/2)) and is compensated by a short inverse-sinc FIR.` |
| 1209 | `9405c4a5` | `Rule` | `Multistage decimation design` | `factor M = M_1 M_2 and so on with the transition-band specification relaxed in each stage; the cost-minimising factorisation puts the largest rate change first (about 8 to 16 for typical input), total cost below the single-stage design by factors 10 to 100.` |
| 1210 | `629d56b7` | `Rule` | `Half-band filters` | `every other coefficient is zero except the centre, so only about N/4 distinct multipliers are needed; allows rate change by 2; design by Remez with the half-band constraint, symmetric stop and pass band ripple.` |
| 1211 | `30bbed9e` | `Rule` | `Perfect-reconstruction filter banks` | `PR iff the polyphase matrix E(z) is a paraunitary or unimodular matrix function; the lattice factorisation product of orthogonal rotations and delays realises every length-2K paraunitary two-channel bank (Vaidyanathan), always PR even after coefficient quantisation.` |
| 1212 | `79f203ee` | `Rule` | `Multirate system aliasing diagnosis` | `after down-sample by M the spectrum overlaps copies at 2 pi k/M; a filter of stopband attenuation A dB reduces the alias power to 10^(-A/10) relative; verify by measuring the in-band error of a tone placed in the first alias band.` |
| 1213 | `b03c5304` | `Rule` | `Fractional delay by Farrow structure` | `output y = sum_m C_m(z) mu^m with mu in [0,1) and a bank of fixed FIR sub-filters; polynomial order M gives error O(f^(M+1)) low-pass and run-time cost M multiply-adds per tap; used with continuously variable delay without redesign.` |
| 1214 | `0bc4dfbe` | `Rule` | `Sample-rate conversion by rational ratio L/M` | `up-sample by L, filter at cutoff pi/max(L,M), down-sample by M; the polyphase implementation costs (filter length)/L multiply-adds per output sample; an irrational ratio uses Farrow interpolation.` |
| 1215 | `85c52179` | `Rule` | `Lagrange and spline interpolators for resampling` | `Lagrange of order N has error O(f^(N+1)) at low frequency but passband droop and image leakage, spline-based B-spline filter with prefilter has L2 error O(h^(n+1)) for B-spline order n; the prefilter is an IIR recursive filter of cost O(1) per sample with poles z=-0.268 for cubic.` |


#### P07.C09 Lattice, Ladder And Numerical Structures With Quantisation Failure Modes  (leaves 1216..1233, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1216 | `3cd8d0d0` | `Rule` | `Direct-form sensitivity law` | `pole displacement under coefficient perturbation da_k is dp_i = - p_i^(N-k) da_k / prod_(j not i)(p_i - p_j); sensitivity grows exponentially with the number of clustered poles N, so direct form of order above 4 or 6 fails at 16-bit coefficients for narrow band filters; use cascades or parallel sums.` |
| 1217 | `bab6b5d5` | `Rule` | `Cascade of second-order sections` | `pair each pole with the nearest zero, order the sections by increasing peak gain (Jackson, Schuessler rules), scale each section by the L-infinity or L2 norm of its predecessor to avoid overflow while keeping noise low; quantisation noise at the output is minimised with ordering that puts the highest-Q poles first (rule of thumb, case dependent).` |
| 1218 | `e1dc76bb` | `Rule` | `Parallel-form sections` | `sum of second-order sections with independent coefficient sensitivities, no zero sensitivity coupling, noise scales with the sum of the section noise gains; best for sharp resonators but poor for stop band depth since zero positions depend on the sum of all sections.` |
| 1219 | `5d2599bd` | `Rule` | `Coupled-form (Gold-Rader) resonator` | `state update with sin and cos coefficients (r cos theta, r sin theta) gives pole radius r exactly independent of angle quantisation and uniform pole grid; uses 4 multiplications instead of 2 but removes the bunching of poles near z=1 that appears in the direct form.` |
| 1220 | `3a22afa6` | `Rule` | `Normalised lattice and wave digital filters` | `the lattice with reflection coefficients \|k\|<1 is stable by construction and has bounded internal gain; the normalised form has orthogonal sections giving L2 gain 1 and a roundoff noise gain near the minimum at the cost of 4 multiplications per section.` |
| 1221 | `65613024` | `Rule` | `Lattice-ladder conversion` | `from A(z) by the step-down (Levinson) recursion k_m = a_m^(m), a_j^(m-1) = (a_j^(m) - k_m a_(m-j)^(m))/(1-k_m^2); fails numerically when \|k_m\| nears 1 (pole near the unit circle), loss of digits about -log10(1-\|k_m\|^2).` |
| 1222 | `dd33f44b` | `Rule` | `State-space balanced realisations` | `realisation with Gramians equal to diag(sigma) minimises the L2 scaling and roundoff noise; for fixed-point use the input-normal or Hankel-balanced forms; the noise gain is bounded by the sum of Hankel singular values (Mullis-Roberts).` |
| 1223 | `63e3d317` | `Rule` | `Optimal state-space realisation by Hwang-Mullis-Roberts` | `minimises roundoff noise under the L2-scaling constraint, with cost O(n^3) for the design; noise power reduced by a factor up to 100 relative to direct form for narrow-band elliptical filters.` |
| 1224 | `c153f26f` | `Rule` | `Error-feedback quantisation` | `feed the quantisation error e[n] back through a filter F(z) so that the noise transfer function is (1 - F(z))(chosen zeros at the pass band); reduces in-band noise power at the expense of out-of-band noise, typically used in sigma-delta and in high-Q IIR; stability bound limits the feedback gains.` |
| 1225 | `11db0eaa` | `Rule` | `Fixed-point scaling rules` | `L1 norm bound for no overflow for any bounded input, scale = 1/\|\|h\|\|_1; L2 bound for white-like inputs (common compromise, overflow occasionally); L-infinity for sinusoids; choose by the signal type and a probability budget for overflow.` |
| 1226 | `8190bb45` | `Rule` | `Limit cycles - zero-input` | `granular limit cycles in the recursion y[n]=Q(a_1 y[n-1]+a_2 y[n-2]) have amplitude bound \|y\|<=0.5 LSB/(1-\|a_1\|-\|a_2\|) for rounding (Parker-Hess bound), amplitude O(1/(1-rho)) for pole radius rho; eliminated by magnitude truncation in the state (passive) form for second-order sections.` |
| 1227 | `d8b57ff8` | `Rule` | `Limit cycles - overflow` | `with two's complement wrap-around, second-order sections can oscillate over the whole dynamic range; saturation arithmetic removes these overflow oscillations for every initial state when the section coefficients satisfy \|a_2\|<=1 and \|a_1\|<=1-a_2 (Ebert-Mazo-Taylor type condition, standard, unchecked); use saturation in all sections.` |
| 1228 | `10668176` | `Rule` | `Dead-band effect for first-order sections` | `y=Q(a y), rounding, the dead band is \|y\| <= 0.5/(1-\|a\|) LSB; the dead band spans larger amplitudes near \|a\|=1 and the output is stuck at nonzero; remedy: dither, magnitude truncation, or increase of wordlength by the required log2 of the dead band.` |
| 1229 | `bee95e28` | `Rule` | `Dithered quantisation` | `adding triangular-PDF dither of one LSB peak removes limit cycles and makes the quantisation error uncorrelated with the signal, at the cost of noise variance 1/4 LSB^2 versus 1/12 LSB^2 for plain rounding (4.8 dB more).` |
| 1230 | `abc31f66` | `Rule` | `Roundoff noise gain of a section` | `the output noise variance equals sigma_e^2 times the sum of h_e[n]^2 over the noise-to-output path; for a high-Q direct-form II section the gain grows like 1/(1-rho^2) for pole radius rho (standard, unchecked); transposed direct form II with a double-length accumulator moves the quantisation to a single point.` |
| 1231 | `492d65df` | `Rule` | `Floating-point filters` | `relative error u per operation, forward error bound kappa_total n u for stable forms; denormal slowdown (factor 50 to 100) is avoided by adding a tiny DC offset or flush-to-zero; the pole radius quantisation near 1 is relative so the effective radius resolution 1-rho ~ u.` |
| 1232 | `f2f86d26` | `Rule` | `Pole clustering failure mode` | `eigenvalue sensitivity to perturbation of a polynomial coefficient of magnitude eps is about eps^(1/m) for an m-fold cluster; for m=6 in double precision about 1e-3 absolute; this is why monomial-basis rooting fails for high-order IIR and why cascade or state-space eigenvalue computations are used instead.` |
| 1233 | `8788f774` | `Rule` | `Transposition and structure equivalence` | `all linear structures with the same transfer function are related by a similarity transform; numerical differences are only in the scaling, noise gain and sensitivity; design the realisation first (Hankel-balanced) and the structure second.` |


#### P07.C10 Stability Tests For Z Polynomials  (leaves 1234..1251, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1234 | `c9e7ab14` | `Rule` | `Jury test for a polynomial of degree n with a_0>0` | `necessary conditions P(1)>0, (-1)^n P(-1)>0, \|a_n\|<a_0, then n-2 further inequalities \|b_0\|>\|b_(n-1)\| from the Jury table whose rows are 2x2 determinants of the previous row and its reverse; all conditions hold iff all roots lie inside the unit disc; cost O(n^2) multiplications, no root-finding; checked for degree 2 on a 61 by 61 coefficient grid: zero mismatches against roots.` |
| 1235 | `07a63637` | `Rule` | `Jury table row recurrence` | `row_(k+1)[j] = det([[row_k[0], row_k[n-k-j]],[row_k[n-k], row_k[j]]]) and the test requires \|row_k[0]\| > \|row_k[n-k]\| at each stage; row elements shrink in magnitude near the stability boundary and a rounding error larger than the leading element means the verdict is unreliable (failure mode near the unit circle).` |
| 1236 | `b22c5d0c` | `Rule` | `Schur-Cohn test via reflection coefficients` | `backward Levinson recursion with k_m = a_m^(m)/a_0^(m) requires \|k_m\|<1 for all m; same cost O(n^2) as Jury, numerically more stable because each step is an orthogonal-type rotation of the polynomial; k_m signs and magnitudes serve as diagnostics of how many roots lie outside (number of sign changes of 1-\|k\|^2).` |
| 1237 | `9be8dd1b` | `Rule` | `Root count outside the disc` | `with the Schur-Cohn leading minors D_1 to D_n, the number of roots outside the unit circle equals the number of sign changes in the sequence 1, D_1, D_2, up to D_n (counted by the standard inertia rule); cost O(n^3) with determinants or O(n^2) with the reflection recursion.` |
| 1238 | `325bd2d7` | `Rule` | `Schur-Cohn-Fujiwara Bezout matrix test` | `the Bezoutian of p(z) and its reversal has positive definite form iff all roots inside the disc; Cholesky costs n^3/3 and fails (non-positive pivot) at the first instability; the pivot sequence is a quantitative margin measure.` |
| 1239 | `3e8e6f74` | `Rule` | `Lyapunov criterion` | `matrix A is Schur stable iff for every Q>0 the Stein equation A^T P A - P = -Q has a unique P>0; solution by Bartels-Stewart in O(n^3) or by the doubling algorithm P_(k+1)=P_k + A_k^T P_k A_k, A_(k+1)=A_k^2 with quadratic convergence; failure when rho(A) near 1 (the doubling needs about log2(1/(1-rho)) steps).` |
| 1240 | `fb9dbd62` | `Rule` | `Stability by eigenvalues of the companion or state matrix` | `use balanced QR eigenvalue computation of the companion matrix (cost 10 n^3 flops) with checking of the largest modulus; the computed eigenvalues are exact for a perturbed matrix of relative size u times norm, so a modulus 1 - 1e-12 is not trustworthy in double precision.` |
| 1241 | `9e60ae32` | `Rule` | `Unit-circle crossing diagnostics` | `p(e^(jw)) = 0 for real w happens when the real and imaginary parts of e^(-j n w/2) p(e^(jw)) both vanish; the number of crossings found by Sturm sequence on the pair of real polynomials (symmetric and antisymmetric parts) gives the exact number of unit-circle roots; used by Schur-Cohn with parameter dependence (stability margin).` |
| 1242 | `208f7731` | `Rule` | `Argument principle count` | `the number of roots inside the unit disc equals the winding number of p(e^(jw)) around 0 divided by 2 pi; evaluating p on M points with M>6 n gives a correct count if the phase increment per step stays below pi, which fails for roots within distance 2 pi/M of the circle; refine locally by adaptive subdivision.` |
| 1243 | `d85260ac` | `Rule` | `Robust stability - Kharitonov for discrete time` | `Kharitonov's four polynomials apply to the continuous-time case; for the discrete case use the bilinear transform to the left half plane, the interval polynomial family becomes a polytopic family, and the Edge theorem (Bartlett-Hollot-Lin) checks only the edges of the polytope: check each of the edges (2^n x n) by a one-parameter Schur-Cohn sweep.` |
| 1244 | `64fadef1` | `Rule` | `Robust stability - the Tsypkin-Polyak plot` | `for the interval family check the polynomial frequency-response set; stability iff the plot of the complex-valued function of w for the four extreme polynomials does not touch the origin and the angle is monotone; cost one frequency sweep of K points times 4 polynomials.` |
| 1245 | `a9fddd32` | `Rule` | `Mu analysis and structured singular value for uncertain discrete systems` | `stability iff the peak over w of mu(M(e^(jw))) < 1 on the unit circle; upper bound via D-scaling by LMI or by the iterative D-K fit; the grid resolution needed is about the inverse of the resonance width (1-rho) to avoid missing a peak.` |
| 1246 | `15a98e75` | `Rule` | `Gershgorin and spectral radius bounds` | `rho(A) <= \|\|A\|\|_inf and the Gelfand formula rho(A) = lim \|\|A^k\|\|^(1/k); the convergence is slow O(ln(c)/k); the sufficient test \|\|A^k\|\| < 1 for a small k (power-norm test) certifies Schur stability without any eigenvalue computation and is robust to roundoff.` |
| 1247 | `104f1b3c` | `Rule` | `Stability margin as a pseudo-spectral radius` | `the epsilon-pseudospectral radius rho_eps(A) = max{\|z\| : sigma_min(zI-A) <= eps}; for a non-normal A it exceeds the spectral radius by up to eps times the condition number of the eigenvector matrix; computed by the criss-cross algorithm with cost O(n^3) per iteration and quadratic convergence; use when transient growth matters.` |
| 1248 | `407880da` | `Rule` | `Transient growth bound for non-normal systems` | `\|\|A^k\|\| <= kappa(V) rho^k for a diagonalisable A; the Kreiss constant K(A) = sup_(\|z\|>1) (\|z\|-1)\|\|(zI-A)^(-1)\|\| gives the sharp bound K <= sup_k \|\|A^k\|\| <= e n K (Kreiss matrix theorem); diagnose transient overshoot before accepting an asymptotically stable realisation.` |
| 1249 | `53f73023` | `Rule` | `Sturm-sequence real root count on [-1,1] after the Mobius map` | `map the disc condition to real-line root counts using the Joukowski substitution x = (z + 1/z)/2 for self-reciprocal polynomials; only half-degree real polynomial remains; exact integer arithmetic gives certified stability in rational coefficients.` |
| 1250 | `0fb8c3d5` | `Rule` | `Monotonic parameter sweep of stability boundaries (D-decomposition)` | `the boundary in parameter space is the image of the unit circle: solve p(e^(jw), k)=0 for k real or complex; plot the curve, count roots inside by the Neimark-Sacker type parametrised crossing; cost one 1D sweep for each parameter.` |
| 1251 | `04250bc5` | `Rule` | `Certified stability by interval arithmetic` | `apply the Jury inequalities with interval coefficients; any interval containing zero for a leading determinant means no verdict; for exact coefficient families the result is a proof; cost O(n^2) interval operations.` |


#### P07.C11 Spectral Estimation And Contour Evaluation With Chirp And Goertzel Methods  (leaves 1252..1263, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1252 | `a5f9cb99` | `Rule` | `Goertzel recursion` | `s[n] = x[n] + 2 cos(w) s[n-1] - s[n-2], one-point DFT at w after N samples X(e^jw) = s[N-1] - e^(-jw) s[N-2]; cost N real multiplies per frequency versus N log N for the full FFT, wins when fewer than about log2 N frequencies are needed.` |
| 1253 | `e91fa53a` | `Rule` | `Goertzel stability` | `the double pole on the unit circle makes the recursion marginally stable; the rounding error grows like N^(3/2) u in the worst case (linear plus the resonance gain); the second-order recursion at w near 0 or pi suffers cancellation and the Reinsch (modified Goertzel) form removes it (reduces the error to O(N u)); use extended accumulators for N>1e5.` |
| 1254 | `114c639e` | `Rule` | `Sliding DFT and generalised Goertzel on non-integer frequencies` | `X_k[n+1] = e^(j w_k) (X_k[n] + x[n+N] - x[n]) updates one bin in O(1) per sample; error accumulates linearly with the number of updates, so reset or damp with a factor r<1 (r^N sets the memory); the damped version corresponds to evaluation on circle radius r.` |
| 1255 | `f934bef2` | `Rule` | `Chirp-z transform evaluation` | `X(z_k) = sum x[n] A^(-n) W^(nk) with z_k = A W^(-k); Bluestein identity nk = (n^2 + k^2 - (k-n)^2)/2 turns it into one convolution computed by FFT of size L >= N + M - 1 (power of two or fast size); cost three FFTs; arcs of angle wide as 2 pi evaluate at any spacing; accuracy O(u log L) relative to the peak magnitude.` |
| 1256 | `21229723` | `Rule` | `Chirp-z accuracy failure modes` | `W^(n^2/2) with large n loses angle accuracy because n^2 u rad is lost: compute the phase as pi (n^2 mod 2 M)/M in integers first to avoid error growth, the error then stays O(u) (standard practice, checked in principle); \|W\|>1 chirp magnification gives the dynamic range loss of \|W\|^(N^2/2).` |
| 1257 | `6c5948e9` | `Rule` | `Zoom FFT on a band` | `to evaluate X on [w_1,w_2] with M points one can either decimate by modulation plus low-pass plus decimation (cost O(N log N)) or use the chirp-z; chirp-z is exact on the band; the zoom by decimation has an alias floor set by the low-pass stop band.` |
| 1258 | `7ee9038c` | `Rule` | `Contour evaluation of X at points on the arc for root finding` | `the zeros of a polynomial in z that lie near a circle can be located by sampling log\|p\| and arg p on the circle with the chirp-z and refining with Newton; cost O(n log n) per arc; used to locate poles near the unit circle.` |
| 1259 | `e950fc8a` | `Rule` | `Pole location by a spiral chirp sampling` | `choosing r_k = r_0 g^k a spiral with growth g crossing the ROC boundary reveals the divergence of the sum at the boundary as a sharp growth in \|X\|; the pole radius is the radius where \|X\| doubles within 1 percent step; accuracy O(step).` |
| 1260 | `35f0f585` | `Rule` | `Spectral estimation lines by periodogram versus parametric methods` | `the periodogram variance is the spectrum squared and does not decrease with N (inconsistent); Welch averaging of K segments reduces variance by K and costs K FFTs of size N/K; frequency resolution loss factor K; use a multitaper (Slepian, K=2NW-1 tapers) for a bias-variance optimum.` |
| 1261 | `05d7eb57` | `Rule` | `Parametric Yule-Walker AR spectrum` | `solve the Toeplitz Yule-Walker system of order p by Levinson (O(p^2)), spectrum sigma^2/\|A(e^jw)\|^2; biased for sharp peaks with short data; Burg's method estimates reflection coefficients directly from data (min forward/backward error), always stable (\|k\|<1) and has better resolution for short records; cost O(N p).` |
| 1262 | `2cbccdc4` | `Rule` | `Capon and MUSIC pseudospectra` | `MUSIC uses the noise subspace of the covariance matrix, peak location accuracy beyond the Fourier resolution for sinusoids in white noise, cost O(L^3) for the eigen-decomposition; fails (merged peaks) when sinusoids are closer than about 2 pi/N or when noise is coloured.` |
| 1263 | `381f2e63` | `Rule` | `Spectral leakage and bias` | `sidelobe fall-off of the window sets the dynamic range; the Hann window decays 18 dB per octave with first sidelobe -31 dB, Blackman-Harris -92 dB, Dolph-Chebyshev with chosen constant sidelobe; resolution (3 dB main lobe) 0.89 to 1.9 bins; choose window by the amplitude ratio of the strongest and weakest component.` |


#### P07.C12 Multidimensional Z Transform Fallbacks  (leaves 1264..1273, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1264 | `07211942` | `Rule` | `Separable evaluation` | `for X(z1,z2) = sum x[n1,n2] z1^(-n1) z2^(-n2) evaluate along n1 by Horner or FFT for every n2 then along n2; cost O(N1 N2 (log N1 + log N2)) with FFT versus O(N1^2 N2^2) direct; exact for any array x.` |
| 1265 | `8caa4271` | `Rule` | `Multidimensional ROC and stability` | `the ROC is a log-convex Reinhardt domain; stability (BIBO) requires the unit torus inside it; for first-quadrant sequences it is B(z1,z2)=0 free over the closed torus and also on the closed polydisc \|z1\|>=1, \|z2\|>=1 (Huang, Shanks et al.).` |
| 1266 | `d49122f8` | `Rule` | `Two-dimensional stability test (Huang-Anderson-Jury)` | `B(z1,z2) has no zeros in the closed exterior polydisc iff (1) B(z1,infinity) has no zeros with \|z1\|>=1 and (2) B(z1,z2) has no zeros with \|z1\|>=1 for every \|z2\|=1; the practical test counts, on a fine grid of z2 on the unit circle, the roots in z1 outside the disc; reliable only to the grid resolution (failure when the zero set approaches the torus tangentially).` |
| 1267 | `dea787e6` | `Rule` | `Fast 2D stability tests by Schur-Cohn with polynomial entries` | `replace scalar Schur-Cohn by the Schur-Cohn matrix in z2 evaluated by Sturm sequence on the real trigonometric polynomial det over the unit circle; exact in integers, cost O(n^6) naive but about O(n^4) with Bezoutian reuse.` |
| 1268 | `2a938f5b` | `Rule` | `Two-dimensional Pade and rational fitting` | `Chisholm and Levin approximants use the product Pade and fit by nonlinear least squares; approximants of the total-degree type need exponentially many coefficients in dimension d (curse of dimensionality) and are used up to d=3.` |
| 1269 | `73788edc` | `Rule` | `Tensor-train and low-rank separable approximation of a multidimensional Z sum` | `X(z1,z2,z3) is approximated by a sum over r=1 to R of products of one-variable functions X_i^r(z_i), with TT rank R by SVD on unfoldings, storage O(d N R^2), evaluation cost O(d N R^2); good when x has fast decaying singular values (smooth sequences); fails for local singularities.` |
| 1270 | `25d5f5cc` | `Rule` | `Multidimensional Cauchy inversion by FFT` | `d-dimensional DFT on tori of radii r_i with aliasing term sum over (m not 0) x[n+M m] r^(-M m); error product of per-axis geometric factors, cost O(M^d d log M); choose each r_i inside its own ROC projection.` |
| 1271 | `66d7e079` | `Rule` | `Multidimensional recursion and wavefront causality` | `for a two-dimensional recursive filter the output is computed in raster scan if the support is a quadrant, in a wedge or half-plane for the others (non-symmetric half-plane filters); the nonsymmetric half-plane order permits a causal recursion with stable computation and is less restricted than the quadrant.` |
| 1272 | `50e51472` | `Rule` | `McClellan transformation: maps a 1D zero-phase filter H(cos w) to 2D by substituting cos w` | `sum_(m,n) t[m,n] cos(m w1) cos(n w2); preserves the equiripple property; cost per output sample equals the number of terms in the Chebyshev expansion times the transformation kernel size, typically 9 for the 3x3 kernel.` |
| 1273 | `5294921a` | `Rule` | `Spectral factorisation in 2D` | `no finite-order polynomial factorisation exists in general (Bernstein, a 2D polynomial is generically irreducible); approximate with cepstral factorisation on quarter planes, aliasing error geometric in the FFT size; the exact finite factorisation exists only for separable cases.` |


#### P07.C13 Validation Anchors, Cost Laws And Software-Independent Standard Routines (Z Transform)  (leaves 1274..1289, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1274 | `7d88ee5d` | `Rule` | `Anchor - geometric sequence` | `x[n]=0.9^n, n>=0 gives X=1/(1-0.9/z); truncation at N=100 and z=1 leaves a tail 0.9^100/0.1 = 2.66e-4 (checked by formula); use as the first diagnostic of any truncated evaluator.` |
| 1275 | `e70d868f` | `Rule` | `Anchor - aliasing by FFT inversion` | `for X=1/((1-0.5/z)(1-0.9/z)), N=16 samples, r=1, x[5] error 0.302 with predicted leading alias 0.246, N=32 error 0.047 versus 0.0456, N=16 r=1.2 error 0.01345 versus 0.01332 (all checked in pure Python).` |
| 1276 | `02ba586f` | `Rule` | `Anchor - bilinear warping` | `at w_d T = 2 the analogue prewarp w_a T = 2 tan(1) = 3.115 (checked), which is 55.7 percent more than the digital value, and the compression of an analogue band of 0 to infinity into 0 to pi is exact.` |
| 1277 | `8f0b86ec` | `Rule` | `Anchor - Prony recovery` | `samples of 2 (0.9)^n + (0.5)^n for n=0..7 give the recurrence poles 0.9 and 0.5 within 5e-14 (checked), and 1e-2 Gaussian noise moves the smaller pole by 0.8 percent (checked).` |
| 1278 | `ade7279e` | `Rule` | `Anchor - Jury versus roots` | `the quadratic z^2 + a1 z + a2 is stable iff \|a2\|<1 and \|a1\|<1+a2; checked on all grid points a1,a2 in [-3,3] step 0.1 with zero disagreement against root moduli (points with a root modulus within 1e-9 of 1 excluded).` |
| 1279 | `072f6a7c` | `Rule` | `Anchor - unstable forward recursion` | `x[n+1]=2.5 x[n]-x[n-1] with x[0]=1, x[1]=0.5 has the exact solution 0.5^n but a 1e-12 perturbation of x[1] grows to 1.47 at n=40 (checked), the dominant root 2 amplifies by 2^n.` |
| 1280 | `d5740dd5` | `Rule` | `Cost law summary for Z evaluation` | `Horner O(N M), Goertzel O(N) per frequency, FFT O(M log M) on a circle, chirp-z O((N+M) log(N+M)) on an arc, Prony O(N p^2), matrix pencil and ESPRIT O(N L^2), Pade O(M^2) by Levinson, vector fitting O(K p^2) per iteration, AAA O(M m^3), Jury O(n^2), Lyapunov O(n^3).` |
| 1281 | `e844c542` | `Rule` | `Standard routine - Levinson-Durbin` | `order recursion for Toeplitz systems; each step computes k_m = -(r[m] + sum a_j r[m-j])/E_(m-1) and E_m = E_(m-1)(1-k_m^2); O(p^2) flops; stable in the sense of the Cybenko analysis when the matrix is well conditioned, loses digits like cond(T) otherwise.` |
| 1282 | `062089c3` | `Rule` | `Standard routine - companion-matrix root finder` | `balanced Hessenberg QR on the companion matrix gives all roots at O(n^3) cost with backward error O(u \|\|p\|\|); for a polynomial with coefficient range above 1e10 first scale z by the geometric mean of the extreme roots, estimated by the Newton polygon.` |
| 1283 | `14f93e6c` | `Rule` | `Standard routine - Parks-McClellan (Remez exchange) and least squares FIR design` | `referenced to the digital-filter-design part of the Z catalog by name; the Z fallback selects it when the specified magnitude has no rational form; error equiripple, order estimate N ~ (-10 log10(d1 d2) - 13)/(14.6 df) (Kaiser formula, standard, unchecked).` |
| 1284 | `e1e7b9cd` | `Rule` | `Known failure - unit-circle evaluation of a pole outside` | `when the true ROC excludes the unit circle the truncated unit-circle sum diverges or oscillates with a 1/r^N growth; the symptom is a partial sum growing geometrically with N; the cure is the shift to r inside the ROC.` |
| 1285 | `dbc7a822` | `Rule` | `Known failure - high-order direct-form IIR` | `the pole sensitivity law above makes a 10th order narrow-band filter in double precision give pole errors of 1e-3 or worse and instability; the cure is cascaded second-order sections computed by the factorisation of poles in extended precision.` |
| 1286 | `8163ec42` | `Rule` | `Known failure - Pade of noisy data` | `the denominator of a [L/M] Pade of noisy samples shows Froissart pairs and spurious poles inside the disc; the signature is poles whose residues are below the noise level; the cure is SVD regularisation or total least squares.` |
| 1287 | `42a0bb02` | `Rule` | `Known failure - bilinear map at high frequency` | `a sharp analogue peak at w_a with w_a T>3 is warped into a digital peak at 2 arctan(w_a T/2)/T < pi/T so that fine details are compressed and the quality factor changes; the cure is prewarping at the peak or oversampling by 2 to 4.` |
| 1288 | `5a7c9508` | `Rule` | `Known failure - chirp-z phase loss` | `using W^(n^2/2) in floating point with n up to 1e6 loses 12 digits of phase; the cure is exact integer reduction of n^2 modulo 2M before forming the angle.` |
| 1289 | `8caf5ba4` | `Rule` | `Known failure - Jury on near-unstable polynomials` | `when the leading Jury row element has a magnitude within rounding error of the last element the verdict is not reliable; cross-check with the Schur-Cohn reflection coefficients and with pseudospectra (rho_eps with eps = u \|\|p\|\|).` |


#### P07.C14 Z Cross References And Sibling Catalog Pointers  (leaves 1290..1295, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1290 | `62eec6ff` | `Rule` | `Z solution of recurrences and difference equations` | `see the difference-equations catalog under adv-math-calc/discrete/calculus/difference-equations (Z-transform solution of linear recurrences, characteristic roots, forced response) and the discrete-summation catalog; not duplicated here.` |
| 1291 | `6c422e2c` | `Rule` | `DTFT, sampling and DFT fallbacks` | `see the dtft-and-sampling, dft-transforms and fft-algorithms catalogs under adv-math-calc/discrete/transformations (periodised spectra, leakage, zero-padding, Bluestein and Rader prime-length FFT, sliding DFT); this part adds only the Z-plane contour aspects.` |
| 1292 | `7a441070` | `Rule` | `Discrete Laplace transform relation` | `see the discrete-laplace-transforms catalog; the map z=e^(sT) used in sampled-data design above is stated there as an identity.` |
| 1293 | `7d099f3f` | `Rule` | `Laplace-domain fallbacks` | `for inverse of sampled analogue systems and Pade, Krylov or sum-of-exponentials fits in the s-plane see the Laplace fallback part; this part concerns the z-plane analogues only.` |
| 1294 | `d69c241a` | `Rule` | `Generating-function asymptotics` | `Darboux, singularity analysis and saddle-point estimates for the coefficients of a series in 1/z are in the discrete limits-and-asymptotics catalog and the inverse-Z fallback part; this part concerns evaluation and stability, not coefficient asymptotics.` |
| 1295 | `0caf3351` | `Rule` | `Functional approximation pointers` | `polynomial, rational (Remez, Pade), spline and neural approximants of the underlying function are in the functional-approx catalog under adv-math-calc/math/functional-approx; entries here only state how to use them on Z-plane data.` |


# 17. REGENERATION
Rebuild `.vzt` from `z-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
