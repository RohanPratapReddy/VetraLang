# LAPLACE TREE CONTAINER — `LaplaceTree` (`$std::tree::laplace`) : A FROZEN, ASYNC-ACCESSIBLE LAPLACE-RULE TREE OVER THE ENTIRE `laplace-transforms.md` CATALOG

- **NOTE**: New **sub-namespace member** `$std::tree::laplace` of the **`std-graph-tree`** package (`$default` scope), supersetting `$std::tree::fourier` via `B{f}(i*w) = F{f}(w)` and adding explicit Region of Convergence (ROC) tracking.
- **NOTE**: Its leaves are **exactly the 1230 entries** of [`laplace-transforms.md`](./laplace-transforms.md) (778 table rows + 452 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a causal or bilateral time/space expression head, what is its Laplace transform `F(s)`, what is its Region of Convergence `Re(s) > sigma_0` (or strip `sigma_1 < Re(s) < sigma_2`), how do initial conditions enter (`f(0-)`, `f'(0-)`), and does `s = i*w` specialize directly to the Fourier transform?"*

```mermaid
flowchart LR
    CAT["laplace-transforms.md<br/>(1230 entries)"] --> BLD["LaplaceTreeBuilder"] --> VLT[".vlt (mmap, CRC32C)"] --> TREE["LaplaceTree"] --> EMIT["LaplaceEmitter / ODE-PDE Solver"]
```

# 2. SUB-NAMESPACE ARCHITECTURE
| Symbol | Kind | Role | Key Time | Key Space |
| :--- | :--- | :--- | :--- | :--- |
| **`LaplaceTree`** | frozen container | Immutable Laplace-rule tree | `O(1)` lookup | `O(N)` |
| **`LaplaceTreeBuilder`** | builder | Parse, hash-cons, build PHF, emit `.vlt` | `O(N + T)` | `O(N + T)` |
| **`LaplaceTreeView`** | zero-copy view | mmap'd `.vlt` | `O(1)` open | `O(1)` resident |

# 3. TAXONOMY
4 levels below root: **11 Parts**, **39 Chapters**, **99 Groups**, **1230 Leaves** (452 rules + 778 rows), **150 total branch records**.

# 4. DATA MODEL (`$enum`, `$struct`)
```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: LaplaceKind : u8 { StructuralRule = 0, RationalPoleZero = 1, DelayExp = 2, SpecialFunc = 3, MatrixResolvent = 4, FractionalPower = 5, BilateralROC = 6, NumericQuad = 7 }
$struct: LaplaceLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: LaplaceBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: LaplaceLeafCold { u32 expr_str_off; u32 lt_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 5. MEMORY BUDGET (*computed*)
- `LaplaceLeafHot[]`: `1230 * 8 B` = 9840 B
- `LaplaceBranchRecord[]` + `Meta`: `150 * 24 B` = 3600 B
- `LaplaceHeadIndex` (PHF): `1537 * 8 B` = 12296 B
- **Total Hot Index (Tier 0)**: **25736 B (~25.1 KiB)**; Cold (Tier 4): 19680 B

# 6. CONTAINER API
```vetra
$struct: LaplaceLookupKey { u32 key32; u8 shape; }
$struct: LaplaceRuleRef   { u32 leaf_id; u16 branch_id; u16 prog_id; u8 kind; u8 cost; }
$class: LaplaceTree {
    $fn: "lookup"(&$self, &LaplaceLookupKey k) -> Option[LaplaceRuleRef];
    $fn: "lookup_slice"(&$self, u16 branch_id) -> Slice[LaplaceLeafHot];
}
```

# 7–11. LOOKUP, ROC GUARDS, ODE/PDE SOLVER & ASYNC
- `O(1)` CHD PHF point lookup; `O(1)` subtree slices; wait-free EBR readers (`LaplaceEpochGuard`).
- **ROC & Fourier Superset**: Validates `Re(s) > sigma_0`; if `0` is in the ROC, `s = i*w` specializes directly to `FourierTree`.

# 12. FILE FORMAT `.vlt`
Magic `"VLT1"`, 64B-aligned sections, embedded SHA-256 of `laplace-transforms.md`, CRC32C header verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8165..E8176`)
```vetra
$struct: $state_ltree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_ltree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_ltree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_ltree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_ltree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_ltree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_ltree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "laplace_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_ltree_empty;
    $transition: ($from <- &$state_ltree_empty,          $to <- &$state_ltree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_ltree_ingesting; }
    $transition: ($from <- &$state_ltree_ingesting,      $to <- &$state_ltree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_ltree_canonicalizing; }
    $transition: ($from <- &$state_ltree_canonicalizing, $to <- &$state_ltree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_ltree_phf_building; }
    $transition: ($from <- &$state_ltree_phf_building,   $to <- &$state_ltree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_ltree_frozen_ready; }
    $transition: ($from <- &$state_ltree_empty,          $to <- &$state_ltree_mmap_readonly,  $guard <- (vlt_opened == true))             { $current_state <- &$state_ltree_mmap_readonly; }
    $transition: ($from <- &$state_ltree_mmap_readonly,  $to <- &$state_ltree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_ltree_corrupted; }
}
$struct: LaplaceRuleNotFound        { u32 code <- 8165u; str error_id <- "E8165"; str head; str message; }
$struct: LaplaceROCViolation        { u32 code <- 8166u; str error_id <- "E8166"; u32 leaf; str roc_note; str message; }
$struct: LaplaceNotExpOrder         { u32 code <- 8170u; str error_id <- "E8170"; u32 leaf; str growth_note; str message; }
$struct: LaplaceCatalogCorruptError { u32 code <- 8172u; str error_id <- "E8172"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, LaplaceKind },
    $struct: { LaplaceLeafHot, LaplaceBranchRecord, LaplaceLeafCold, LaplaceLookupKey, LaplaceRuleRef,
               $state_ltree_empty, $state_ltree_ingesting, $state_ltree_canonicalizing, $state_ltree_phf_building, $state_ltree_frozen_ready, $state_ltree_mmap_readonly, $state_ltree_corrupted,
               LaplaceRuleNotFound, LaplaceROCViolation, LaplaceNotExpOrder, LaplaceCatalogCorruptError },
    $obj:    { LaplaceTree },
    $stmac:  { laplace_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`derivatives.md`](../grad/derivatives.md), [`integrals.md`](../integral/integrals.md), [`fourier-transforms.md`](../fourier/fourier-transforms.md), [`laplace-transforms.md`](./laplace-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations** | 0 | 81 | 81 |
| P01.C01 | Core Laplace Rules | 0 | 18 | 18 |
| P01.C02 | Laplace Transforms Table | 18 | 77 | 59 |
| P01.C03 | Higher-order patterns (nth derivative / nth power) | 77 | 81 | 4 |
| **P02** | **ADVANCED** | 81 | 104 | 23 |
| P02.C01 | Advanced Laplace Rules | 81 | 92 | 11 |
| P02.C02 | Activation, Loss, Probability, Special, and Matrix Laplace Pairs | 92 | 104 | 12 |
| **P03** | **LAPLACE TRANSFORM CALCULATOR COVERAGE** | 104 | 122 | 18 |
| P03.C01 | Core Laplace Calculator Rules | 104 | 112 | 8 |
| P03.C02 | Additional Calculator Pairs | 112 | 122 | 10 |
| **P04** | **SENTINEL ACTIVATION LIBRARY (deep_learning/activations)** | 122 | 440 | 318 |
| P04.C01 | Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid families (base activations and costly variants) | 122 | 209 | 87 |
| P04.C02 | Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased families | 209 | 272 | 63 |
| P04.C03 | Activations: Adaptive: complex, EIS, fractional, locally-adaptive, misc, mixture, neuron-adaptive, piecewise (spline, rational, Fourier, Chebyshev, lookup) | 272 | 346 | 74 |
| P04.C04 | Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / SquareRoot / WeightedSigmoid, Complex, Convolution, Gated Linear Units | 346 | 440 | 94 |
| **P05** | **POLYNOMIAL, ALGEBRAIC, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND** | 440 | 450 | 10 |
| P05.C01 | Advanced Domain Laplace Transforms | 440 | 450 | 10 |
| **P06** | **EXTENDED LAPLACE PAIR TABLES (NUMERICALLY CHECKED)** | 450 | 726 | 276 |
| P06.C01 | Extended Laplace Pair Table | 450 | 726 | 276 |
| **P07** | **LAPLACE FOUNDATIONS, EXISTENCE, UNIQUENESS, AND TAUBERIAN THEORY** | 726 | 827 | 101 |
| P07.C01 | Definitions, Convergence, and Analyticity | 726 | 787 | 61 |
| P07.C02 | Properties And Operational Rules (Extended) | 787 | 827 | 40 |
| **P08** | **LAPLACE SOLUTION OF ODE, PDE, INTEGRAL, DELAY, AND FRACTIONAL PROBLEMS** | 827 | 887 | 60 |
| P08.C01 | Worked Families For Ordinary And Integro-Differential Equations | 827 | 866 | 39 |
| P08.C02 | Worked Families For Partial Differential Equations (Laplace In Time) | 866 | 887 | 21 |
| **P09** | **TRANSFER FUNCTIONS, CONTROL, CIRCUITS, AND STOCHASTIC SYSTEMS** | 887 | 991 | 104 |
| P09.C01 | Transfer Functions, Stability, And Control Rules | 887 | 938 | 51 |
| P09.C02 | Laplace Circuit Analysis And Common Filters | 938 | 967 | 29 |
| P09.C03 | Stochastic Systems, Queues, Renewal, And Phase-Type Transforms | 967 | 991 | 24 |
| **P10** | **TAUBERIAN THEORY, ASYMPTOTICS, NUMERICS, AND MACHINE-LEARNING BRIDGES** | 991 | 1042 | 51 |
| P10.C01 | Abelian And Tauberian Theorems, Asymptotics, And Numerical Aspects Of The Forward Transform | 991 | 1022 | 31 |
| P10.C02 | Machine Learning And Signal Processing Bridges | 1022 | 1042 | 20 |
| **P11** | **FALLBACK AND APPROXIMATION METHODS: LAPLACE** | 1042 | 1230 | 188 |
| P11.C01 | Fallback Diagnosis - Which Forward-Laplace Method Applies (statements marked unchecked are standard textbook results) | 1042 | 1048 | 6 |
| P11.C02 | Exact Extensions That Stay Symbolic (Laplace Transform) | 1048 | 1061 | 13 |
| P11.C03 | Numerical Laplace Integral Quadrature | 1061 | 1076 | 15 |
| P11.C04 | Transform of Tabulated Or Noisy Data | 1076 | 1089 | 13 |
| P11.C05 | Series, Asymptotic And Extrapolation Methods (Forward Transform) | 1089 | 1102 | 13 |
| P11.C06 | Pade, Rational And Sum-Of-Exponentials Approximation | 1102 | 1116 | 14 |
| P11.C07 | Fractional-Order And Irrational Transfer Functions | 1116 | 1127 | 11 |
| P11.C08 | Region Of Convergence And Abscissa Estimation | 1127 | 1135 | 8 |
| P11.C09 | Multidimensional, Sparse And Stochastic Methods | 1135 | 1146 | 11 |
| P11.C10 | Special-Function, Product And Convolution Cases | 1146 | 1156 | 10 |
| P11.C11 | Certification And Error Control For Forward Transforms | 1156 | 1163 | 7 |
| P11.C12 | Software-Independent Standard Routines And Known Failures | 1163 | 1171 | 8 |
| P11.C13 | Quadrature On Special Weights And Half-Line Reformulations (Forward Transform) | 1171 | 1183 | 12 |
| P11.C14 | Series Resummation, Borel And Matching For Transform Asymptotics | 1183 | 1195 | 12 |
| P11.C15 | Transform By Differential Equations, Matrices And Operators | 1195 | 1207 | 12 |
| P11.C16 | Method Selection By Function Class And Precision Law Summary (Forward Transform) | 1207 | 1219 | 12 |
| P11.C17 | Laplace Transform Validation Anchors And Cost Laws | 1219 | 1230 | 11 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `laplace-transforms.md`, 1458 lines, SHA-256 `38afe961fbe79369066f1cc62c500f24f8dead7ceb1155986538a96b6f0febb3` |
| Table rows parsed | 778 |
| Rule lines parsed | 452 |
| **Leaves emitted below** | **1230** |
| Source pipe-lines accounted for | 873 = 778 rows + 452 rule rows + 13 header rows + 13 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1230 of 1230 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations  (leaves 0..80)


#### P01.C01 Core Laplace Rules  (leaves 0..17, 18 leaves)

> Scope: Unilateral causal and bilateral Laplace transforms (with ROC) for all 318 Sentinel activation families from derivatives.md / integrals.md / fourier-transforms.md.

*Source note*: Conventions: Unilateral L{f(t)}(s) = F(s) = integral(0-..inf) f(t)*e**(-s*t) dt (ROC: Re(s) > sigma_0); Bilateral B{f(t)}(s) = integral(-inf..inf) f(t)*e**(-s*t) dt (ROC: sigma_1 < Re(s) < sigma_2). Superset of Fourier: B{f(t)}(i*w) = F{f(t)}(w) when 0 is in the ROC.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `c8c4526b` | `Rule` | `Linearity: L{a*f(t) + b*g(t)}(s)` | `a*F(s) + b*G(s), ROC >= ROC(f) intersect ROC(g)` |
| 1 | `c0d8aca5` | `Rule` | `Fourier Specialization (Bilateral): B{f(t)}(s = i*w)` | `F{f(t)}(w) (when i*w axis lies in ROC)` |
| 2 | `f373f1de` | `Rule` | `Time Shifting (Causal, a >= 0): L{f(t - a) * H(t - a)}(s)` | `e**(-a*s) * F(s)` |
| 3 | `88721c6c` | `Rule` | `Frequency Shifting (s-Shift): L{e**(a*t) * f(t)}(s)` | `F(s - a), ROC: Re(s) > sigma_0 + Re(a)` |
| 4 | `5e358e61` | `Rule` | `Time Scaling (a > 0): L{f(a*t)}(s)` | `(1 / a) * F(s / a), ROC: Re(s) > a * sigma_0` |
| 5 | `02469da6` | `Rule` | `First Derivative: L{f'(t)}(s)` | `s * F(s) - f(0-)` |
| 6 | `83ddbfa5` | `Rule` | `Second Derivative: L{f''(t)}(s)` | `s**2 * F(s) - s * f(0-) - f'(0-)` |
| 7 | `975b199e` | `Rule` | `nth Derivative: L{f^(n)(t)}(s)` | `s**n * F(s) - sum_(k=0..n-1) s**(n-1-k) * f^(k)(0-)` |
| 8 | `afa83f88` | `Rule` | `s-Domain Differentiation (t multiplication): L{t * f(t)}(s)` | `-F'(s)` |
| 9 | `35c62e3b` | `Rule` | `nth s-Domain Differentiation: L{t**n * f(t)}(s)` | `(-1)**n * F^(n)(s)` |
| 10 | `fb18a31b` | `Rule` | `Time Integration: L{integral(0-..t) f(tau) dtau}(s)` | `F(s) / s` |
| 11 | `cabdc9b3` | `Rule` | `s-Domain Integration (t division): L{f(t) / t}(s)` | `integral(s..inf) F(u) du` |
| 12 | `c5ec2daf` | `Rule` | `Time Convolution: L{(f * g)(t)}(s)` | `F(s) * G(s)` |
| 13 | `46bdcfc1` | `Rule` | `s-Domain Convolution (Time Product): L{f(t) * g(t)}(s)` | `(1/(2*pi*i)) * integral(c-i*inf..c+i*inf) F(u)*G(s - u) du` |
| 14 | `d1dd4c0b` | `Rule` | `Periodic Function (period T > 0): L{f(t)}(s)` | `(1 / (1 - e**(-s*T))) * integral(0..T) f(t)*e**(-s*t) dt` |
| 15 | `1786555f` | `Rule` | `Initial Value Theorem: lim_(t->0+) f(t)` | `lim_(s->inf) s * F(s)` |
| 16 | `58f90b5d` | `Rule` | `Final Value Theorem: lim_(t->inf) f(t)` | `lim_(s->0) s * F(s) (poles of s*F(s) in open LHP)` |
| 17 | `7eb9fd7f` | `Rule` | `Exponential Order Existence: \|f(t)\| <= M*e**(sigma_0*t) for t >= 0` | `L{f}(s) converges absolutely for Re(s) > sigma_0` |


#### P01.C02 Laplace Transforms Table  (leaves 18..76, 59 leaves)

| ord | key | kind | expression | laplace transform F(s) and ROC |
|---:|:---|:---|:---|:---|
| | | | **Constants, impulses, steps, and powers** | |
| 18 | `d0c0a32c` | `Row` | `delta(t)` | `1, all s in C` |
| 19 | `7ad77d63` | `Row` | `delta(t - a) (a >= 0)` | `e**(-a*s), all s in C` |
| 20 | `c1694a51` | `Row` | `delta^(n)(t)` | `s**n, all s in C` |
| 21 | `5976f65b` | `Row` | `1 = H(t) (unit step)` | `1 / s, Re(s) > 0` |
| 22 | `d5d67da1` | `Row` | `H(t - a) (a >= 0)` | `e**(-a*s) / s, Re(s) > 0` |
| 23 | `bb0dde26` | `Row` | `t (unit ramp)` | `1 / s**2, Re(s) > 0` |
| 24 | `42ad7c91` | `Row` | `t**n (n >= 0 integer)` | `n! / s**(n+1), Re(s) > 0` |
| 25 | `caf8fc0a` | `Row` | `t**p (p > -1 real)` | `Gamma(p + 1) / s**(p+1), Re(s) > 0` |
| 26 | `d9c1d1ca` | `Row` | `1 / sqrt(t)` | `sqrt(pi / s), Re(s) > 0` |
| 27 | `eba5591e` | `Row` | `sqrt(t)` | `sqrt(pi) / (2 * s**(3/2)), Re(s) > 0` |
| 28 | `a535581f` | `Row` | `rect((t - T/2) / T) (pulse on [0, T])` | `(1 - e**(-s*T)) / s, all s` |
| 29 | `fae8a9fe` | `Row` | `Square wave (period T, +-1)` | `(1 / s) * tanh(s*T / 4), Re(s) > 0` |
| 30 | `3d9d013d` | `Row` | `Sawtooth wave (period T, t/T mod 1)` | `1/(T*s**2) - e**(-s*T)/(s*(1 - e**(-s*T))), Re(s) > 0` |
| | | | **Exponentials** | |
| 31 | `a74179b0` | `Row` | `e**(a*t)` | `1 / (s - a), Re(s) > Re(a)` |
| 32 | `5a304d7b` | `Row` | `e**(-a*t)` | `1 / (s + a), Re(s) > -Re(a)` |
| 33 | `1d62dc4a` | `Row` | `t * e**(a*t)` | `1 / (s - a)**2, Re(s) > Re(a)` |
| 34 | `6d73c1d6` | `Row` | `t**n * e**(a*t)` | `n! / (s - a)**(n+1), Re(s) > Re(a)` |
| 35 | `5ce835b8` | `Row` | `t**p * e**(-a*t) (p > -1)` | `Gamma(p + 1) / (s + a)**(p+1), Re(s) > -Re(a)` |
| 36 | `c2a5f12e` | `Row` | `e**(-a*t**2) (causal, a > 0)` | `(1/2)*sqrt(pi/a)*e**(s**2/(4*a))*erfc(s/(2*sqrt(a))), all s` |
| 37 | `8d29d633` | `Row` | `e**(-a*t**2) (bilateral, a > 0)` | `sqrt(pi/a) * e**(s**2 / (4*a)), all s` |
| 38 | `948515fd` | `Row` | `e**(-a*\|t\|) (bilateral, a > 0)` | `2*a / (a**2 - s**2), -a < Re(s) < a` |
| 39 | `18363dba` | `Row` | `(e**(a*t) - e**(b*t)) / (a - b)` | `1 / ((s - a)*(s - b)), Re(s) > max(Re(a), Re(b))` |
| | | | **Logarithms** | |
| 40 | `a127e4ce` | `Row` | `ln(t)` | `-(ln(s) + gamma_E) / s, Re(s) > 0` |
| 41 | `22350080` | `Row` | `ln(t)**2` | `((ln(s) + gamma_E)**2 + pi**2/6) / s, Re(s) > 0` |
| 42 | `58c85038` | `Row` | `t**n * ln(t)` | `(n! / s**(n+1)) * (H_n - gamma_E - ln(s)), Re(s) > 0` |
| 43 | `6742a056` | `Row` | `ln(1 + t/a) (a > 0)` | `e**(a*s) * E_1(a*s) / s, Re(s) > 0` |
| | | | **Trigonometric** | |
| 44 | `364fcb5d` | `Row` | `sin(w*t)` | `w / (s**2 + w**2), Re(s) > 0` |
| 45 | `62335772` | `Row` | `cos(w*t)` | `s / (s**2 + w**2), Re(s) > 0` |
| 46 | `b2b8b00b` | `Row` | `e**(-a*t) * sin(w*t)` | `w / ((s + a)**2 + w**2), Re(s) > -Re(a)` |
| 47 | `f62db6cc` | `Row` | `e**(-a*t) * cos(w*t)` | `(s + a) / ((s + a)**2 + w**2), Re(s) > -Re(a)` |
| 48 | `e605e703` | `Row` | `t * sin(w*t)` | `2*w*s / (s**2 + w**2)**2, Re(s) > 0` |
| 49 | `24128974` | `Row` | `t * cos(w*t)` | `(s**2 - w**2) / (s**2 + w**2)**2, Re(s) > 0` |
| 50 | `5c920f26` | `Row` | `sin(w*t) / t` | `atan(w / s), Re(s) > 0` |
| 51 | `81f6d00d` | `Row` | `sin(w*t)**2` | `2*w**2 / (s * (s**2 + 4*w**2)), Re(s) > 0` |
| 52 | `7e6dd5dc` | `Row` | `cos(w*t)**2` | `(s**2 + 2*w**2) / (s * (s**2 + 4*w**2)), Re(s) > 0` |
| | | | **Hyperbolic** | |
| 53 | `e8463991` | `Row` | `sinh(a*t)` | `a / (s**2 - a**2), Re(s) > \|Re(a)\|` |
| 54 | `bd102690` | `Row` | `cosh(a*t)` | `s / (s**2 - a**2), Re(s) > \|Re(a)\|` |
| 55 | `f668617c` | `Row` | `e**(-b*t) * sinh(a*t)` | `a / ((s + b)**2 - a**2), Re(s) > \|Re(a)\| - Re(b)` |
| 56 | `87d5d389` | `Row` | `e**(-b*t) * cosh(a*t)` | `(s + b) / ((s + b)**2 - a**2), Re(s) > \|Re(a)\| - Re(b)` |
| 57 | `5be47564` | `Row` | `tanh(a*t)` | `(1/(2*a))*(psi((s+2*a)/(4*a)) - psi(s/(4*a))) - 1/s, Re(s) > 0` |
| 58 | `96a3707a` | `Row` | `sech(a*t)` | `(1/(2*a))*(psi((s+3*a)/(4*a)) - psi((s+a)/(4*a))), Re(s) > -a` |
| | | | **Absolute value, sign, rounding** | |
| 59 | `1f330364` | `Row` | `\|t\| (causal = t)` | `1 / s**2, Re(s) > 0; bilateral: 2 / s**2 does not converge globally (split +-t)` |
| 60 | `d8dd16f5` | `Row` | `sign(t) (causal = 1)` | `1 / s, Re(s) > 0; bilateral: 2/s on imaginary axis P.V.` |
| 61 | `3507b578` | `Row` | `floor(t)` | `e**(-s) / (s * (1 - e**(-s))), Re(s) > 0` |
| 62 | `7c2e0acf` | `Row` | `ceil(t)` | `1 / (s * (1 - e**(-s))), Re(s) > 0` |
| 63 | `5d7bf7c9` | `Row` | `frac(t) = t - floor(t)` | `1/s**2 - e**(-s)/(s*(1 - e**(-s))), Re(s) > 0` |
| | | | **Special functions** | |
| 64 | `ee456b01` | `Row` | `J_0(a*t) (Bessel 1st kind)` | `1 / sqrt(s**2 + a**2), Re(s) > \|Im(a)\|` |
| 65 | `de70d98c` | `Row` | `J_n(a*t) (n >= 0)` | `(sqrt(s**2 + a**2) - s)**n / (a**n * sqrt(s**2 + a**2)), Re(s) > \|Im(a)\|` |
| 66 | `e5e45c49` | `Row` | `I_0(a*t) (Modified Bessel)` | `1 / sqrt(s**2 - a**2), Re(s) > \|Re(a)\|` |
| 67 | `845018fb` | `Row` | `I_n(a*t) (n >= 0)` | `(s - sqrt(s**2 - a**2))**n / (a**n * sqrt(s**2 - a**2)), Re(s) > \|Re(a)\|` |
| 68 | `9fc50f5f` | `Row` | `K_0(a*t)` | `acosh(s / a) / sqrt(s**2 - a**2) (s > a > 0)` |
| 69 | `229a4a24` | `Row` | `erf(a*t)` | `(1 / s) * e**(s**2 / (4*a**2)) * erfc(s / (2*a)), Re(s) > 0` |
| 70 | `ad75af71` | `Row` | `erf(sqrt(a*t))` | `sqrt(a) / (s * sqrt(s + a)), Re(s) > 0` |
| 71 | `57e38699` | `Row` | `erfc(a / (2*sqrt(t))) (a >= 0)` | `(1 / s) * e**(-a * sqrt(s)), Re(s) > 0` |
| 72 | `d3ae751c` | `Row` | `Si(t)` | `(1 / s) * atan(1 / s), Re(s) > 0` |
| 73 | `5407f30c` | `Row` | `Ci(t)` | `-ln(1 + s**2) / (2 * s), Re(s) > 0` |
| 74 | `447403cc` | `Row` | `Ei(-a*t) (a > 0)` | `-ln(1 + s/a) / s, Re(s) > 0` |
| 75 | `3bbe53af` | `Row` | `L_n(t) (Laguerre polynomial)` | `(s - 1)**n / s**(n+1), Re(s) > 0` |
| 76 | `40814542` | `Row` | `E_alpha(-a*t**alpha) (Mittag-Leffler)` | `s**(alpha - 1) / (s**alpha + a), Re(s) > \|a\|**(1/alpha)` |


#### P01.C03 Higher-order patterns (nth derivative / nth power)  (leaves 77..80, 4 leaves)

| ord | key | kind | expression | laplace transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 77 | `648792b9` | `Row` | `f^(n)(t)` | `s**n * F(s) - sum_(k=0..n-1) s**(n-1-k) * f^(k)(0-)` |
| 78 | `af7c1f62` | `Row` | `t**n * f(t)` | `(-1)**n * F^(n)(s)` |
| 79 | `6d73c1d6` | `Row` | `t**n * e**(a*t)` | `n! / (s - a)**(n+1)` |
| 80 | `9a35c399` | `Row` | `L_n(t)` | `(s - 1)**n / s**(n+1)` |


### Part P02 — ADVANCED  (leaves 81..103)


#### P02.C01 Advanced Laplace Rules  (leaves 81..91, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 81 | `b4bfadf9` | `Rule` | `Bilateral Laplace & Fourier Superset: B{f(t)}(s)` | `integral(-inf..inf) f(t)*e**(-s*t) dt; B{f}(i*w) = F{f}(w)` |
| 82 | `91576f2d` | `Rule` | `Multidimensional Laplace: L_n{f(x)}(s)` | `integral_(R_+**n) f(x) * e**(-s . x) d^n x` |
| 83 | `19ff94d6` | `Rule` | `Matrix Exponential Resolvent: L{e**(t*A)}(s)` | `(s*I - A)**(-1), Re(s) > max Re(lambda_i(A))` |
| 84 | `8e57cc62` | `Rule` | `LTI State-Space Transfer Matrix: L{C*e**(t*A)*B + D*delta(t)}(s)` | `C * (s*I - A)**(-1) * B + D` |
| 85 | `d43d5036` | `Rule` | `Riemann-Liouville Fractional Derivative: L{D**alpha f(t)}(s)` | `s**alpha * F(s) - sum_(k=0..m-1) s**k * (D**(alpha-1-k) f)(0+)` |
| 86 | `2079139e` | `Rule` | `Caputo Fractional Derivative: L{C_D**alpha f(t)}(s)` | `s**alpha * F(s) - sum_(k=0..m-1) s**(alpha-1-k) * f^(k)(0+)` |
| 87 | `53e3e7c8` | `Rule` | `Riemann-Liouville Fractional Integral: L{I**alpha f(t)}(s)` | `s**(-alpha) * F(s)` |
| 88 | `e88fa2e4` | `Rule` | `Moment Generating Function Relation: M_X(t) = E[e**(t*X)]` | `B{f_X}(-t) = L{f_X}(-t) (for X >= 0)` |
| 89 | `efd34090` | `Rule` | `Abel Integral Equation Solution: integral(0..t) f(tau)/(t - tau)**alpha dtau = g(t)` | `F(s) = G(s) * s**(1-alpha) / Gamma(1-alpha)` |
| 90 | `06bd8f93` | `Rule` | `Heat Equation (PDE -> ODE in x): du/dt = k*u_xx` | `s*U(x, s) - u(x, 0) = k * U_xx(x, s)` |
| 91 | `22c0bb56` | `Rule` | `Wave Equation (PDE -> ODE in x): u_tt = c**2*u_xx` | `s**2*U(x, s) - s*u(x,0) - u_t(x,0) = c**2 * U_xx(x, s)` |


#### P02.C02 Activation, Loss, Probability, Special, and Matrix Laplace Pairs  (leaves 92..103, 12 leaves)

| ord | key | kind | expression | laplace transform F(s) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 92 | `a6238080` | `Row` | `ReLU(t) = max(0, t) (causal)` | `1 / s**2, Re(s) > 0` |
| 93 | `77fad50b` | `Row` | `sigmoid s(t) (causal)` | `sum_(n=0..inf) (-1)**n / (s + n) = (1/(2*s)) + ... (digamma form), Re(s) > 0` |
| 94 | `9acd09a9` | `Row` | `Softplus(t) = ln(1 + e**t) (causal)` | `1/s**2 + sum_(n=1..inf) (-1)**(n-1) / (n*(s + n)), Re(s) > 0` |
| 95 | `2421d23d` | `Row` | `ELU(t) (causal = t)` | `1 / s**2, Re(s) > 0` |
| 96 | `fbb8673c` | `Row` | `Exponential(lambda) PDF` | `lambda / (s + lambda), Re(s) > -lambda` |
| 97 | `b3587c9f` | `Row` | `Gamma(alpha, beta) PDF` | `(beta / (s + beta))**alpha, Re(s) > -beta` |
| 98 | `ce83c01b` | `Row` | `Normal(mu, sigma) PDF (bilateral)` | `e**(-mu*s + (1/2)*sigma**2*s**2), all s` |
| 99 | `1d2e1f4b` | `Row` | `Poisson(lambda) PMF (discrete)` | `e**(lambda * (e**(-s) - 1)), all s` |
| 100 | `3a424d86` | `Row` | `Uniform(a, b) PDF (0 <= a < b)` | `(e**(-a*s) - e**(-b*s)) / (s*(b - a)), all s` |
| 101 | `18f7693a` | `Row` | `Levy subordinator X_t (Laplace exponent Psi)` | `E[e**(-s*X_t)] = e**(-t * Psi(s)), Re(s) >= 0` |
| 102 | `3b72d68b` | `Row` | `e**(t*A) (matrix exponential)` | `(s*I - A)**(-1), Re(s) > alpha(A)` |
| 103 | `5790fa77` | `Row` | `cos(t*A) / sin(t*A) (matrix)` | `s*(s**2*I + A**2)**(-1) / A*(s**2*I + A**2)**(-1)` |


### Part P03 — LAPLACE TRANSFORM CALCULATOR COVERAGE  (leaves 104..121)


#### P03.C01 Core Laplace Calculator Rules  (leaves 104..111, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 104 | `68885d3f` | `Rule` | `Linearity: L{a*f + b*g}` | `a*L{f} + b*L{g}` |
| 105 | `981bf8dd` | `Rule` | `First Shift: L{e**(a*t)*f(t)}` | `F(s - a)` |
| 106 | `6ce2187f` | `Rule` | `Second Shift: L{f(t-a)*H(t-a)}` | `e**(-a*s)*F(s)` |
| 107 | `1c24104e` | `Rule` | `Derivative: L{f^(n)(t)}` | `s**n*F(s) - sum s**(n-1-k)*f^(k)(0-)` |
| 108 | `78de82bb` | `Rule` | `Integral: L{integral(0..t) f(u) du}` | `F(s) / s` |
| 109 | `32eb8da7` | `Rule` | `t**n Multiplier: L{t**n * f(t)}` | `(-1)**n * d^n/ds^n F(s)` |
| 110 | `b13b7177` | `Rule` | `1/t Divisor: L{f(t) / t}` | `integral(s..inf) F(u) du` |
| 111 | `ab950848` | `Rule` | `Convolution: L{f * g}` | `F(s) * G(s)` |


#### P03.C02 Additional Calculator Pairs  (leaves 112..121, 10 leaves)

| ord | key | kind | expression | laplace transform F(s) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 112 | `7ec3f56b` | `Row` | `1 / sqrt(pi*t)` | `1 / sqrt(s), Re(s) > 0` |
| 113 | `5421491a` | `Row` | `2 * sqrt(t / pi)` | `1 / s**(3/2), Re(s) > 0` |
| 114 | `3c757fd4` | `Row` | `e**(-a**2 / (4*t)) / sqrt(pi*t)` | `e**(-a*sqrt(s)) / sqrt(s), a >= 0` |
| 115 | `bd3d41e1` | `Row` | `a * e**(-a**2 / (4*t)) / (2*sqrt(pi)*t**(3/2))` | `e**(-a*sqrt(s)), a > 0` |
| 116 | `4a560688` | `Row` | `sin(a*sqrt(t))` | `sqrt(pi)*a / (2*s**(3/2)) * e**(-a**2 / (4*s))` |
| 117 | `b2ba0d3e` | `Row` | `cos(a*sqrt(t)) / sqrt(pi*t)` | `e**(-a**2 / (4*s)) / sqrt(s)` |
| 118 | `bbedeae1` | `Row` | `t**(n - 1/2)` | `Gamma(n + 1/2) / s**(n + 1/2)` |
| 119 | `b7cebf2a` | `Row` | `sinh(a*t) / t` | `(1/2) * ln((s + a) / (s - a)), Re(s) > \|a\|` |
| 120 | `47208d9d` | `Row` | `(e**(a*t) - e**(b*t)) / t` | `ln((s - b) / (s - a)), Re(s) > max(a, b)` |
| 121 | `974f8129` | `Row` | `(cos(a*t) - cos(b*t)) / t` | `(1/2) * ln((s**2 + b**2) / (s**2 + a**2)), Re(s) > 0` |


### Part P04 — SENTINEL ACTIVATION LIBRARY (deep_learning/activations)  (leaves 122..439)


#### P04.C01 Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid families (base activations and costly variants)  (leaves 122..208, 87 leaves)

| ord | key | kind | expression | laplace transform F(s) and ROC |
|---:|:---|:---|:---|:---|
| | | | **ReLU family (z = ai*x+bi; derivatives are wrt x; Parametric* variants identical with per-channel ai,bi)** | |
| 122 | `c50324ea` | `Row` | `ReLU (=ReLUActivation): max(0,z); z=ai*x+bi` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ReLU` |
| 123 | `6fa8574d` | `Row` | `ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ELU` |
| 124 | `ab080964` | `Row` | `SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SLU` |
| 125 | `e3ea7aa0` | `Row` | `ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ReSP` |
| 126 | `7ccd9557` | `Row` | `PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PReNU` |
| 127 | `55d1a66e` | `Row` | `NLReLU: log(a*max(0,z)+1); z=ai*x+bi` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for NLReLU` |
| 128 | `327f9f23` | `Row` | `SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SineReLU` |
| 129 | `99606f23` | `Row` | `MinSin: sin(z) if z>=0 else z; z=ai*x+bi` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for MinSin` |
| 130 | `ce8d6934` | `Row` | `VLU: max(0,z)+a*sin(b*z); z=ai*x+bi` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for VLU` |
| 131 | `7887d6f5` | `Row` | `SoftModT: z*tanh(z/a); z=ai*x+bi` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for SoftModT` |
| 132 | `f810f3f4` | `Row` | `SigLU: z if z>=0 else tanh(z); z=ai*x+bi` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for SigLU` |
| 133 | `8577f267` | `Row` | `SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SaRa` |
| 134 | `88edda0f` | `Row` | `REU: z if z>=0 else a*z*exp(z); z=ai*x+bi` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for REU` |
| 135 | `303c089d` | `Row` | `ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ADA` |
| 136 | `42d6b672` | `Row` | `LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LADA` |
| 137 | `6a20bd3b` | `Row` | `OAF: max(0,z)+z*sigma(z); z=ai*x+bi` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for OAF` |
| 138 | `8bd6dbbf` | `Row` | `FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FlattedTSwish` |
| 139 | `3df478e2` | `Row` | `RePU: z**p if z>=0 else 0; z=ai*x+bi` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePU` |
| 140 | `39d65668` | `Row` | `LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LogLU` |
| | | | **Sigmoid family** | |
| 141 | `b487bf3e` | `Row` | `Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for Sigmoid` |
| 142 | `0f5533c4` | `Row` | `GainSigmoidActivation: gain/(1+alpha*exp(-beta*x))` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GainSigmoidActivation` |
| 143 | `b6cbe483` | `Row` | `Tanh / TanhActivation: gain*tanh(a*x+b)` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for Tanh` |
| 144 | `e7c6f520` | `Row` | `ArcTanActivation: gain*atan(a*x+b)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ArcTanActivation` |
| 145 | `fbb9d173` | `Row` | `SigmoidAlgebraic: sigma(t)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SigmoidAlgebraic` |
| 146 | `4684012b` | `Row` | `TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TripleStateSigmoidActivation` |
| 147 | `946149a6` | `Row` | `SRSActivation: x/(x/a+exp(-x/b))` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SRSActivation` |
| 148 | `6072473f` | `Row` | `SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SCActivation` |
| 149 | `4da73a96` | `Row` | `HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for HexpoActivation` |
| 150 | `f8e7f1a6` | `Row` | `SincSigmoid: sin(sigma(x))/sigma(x)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SincSigmoid` |
| 151 | `480e38c3` | `Row` | `SigmoidGumbelActivation: sigma(x)*exp(-exp(-x))` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SigmoidGumbelActivation` |
| 152 | `2c919d0e` | `Row` | `NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x))` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for NewSigmoidActivation` |
| 153 | `d71081c3` | `Row` | `RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x)))` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RootASigmoidActivation` |
| 154 | `ade36a50` | `Row` | `LogLogActivation / Gompertz: exp(-exp(-x))` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LogLogActivation` |
| 155 | `f40d3b4c` | `Row` | `CLogLogActivation: 1-exp(-exp(-x))` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for CLogLogActivation` |
| 156 | `c4d8e356` | `Row` | `CLogLogMActivation: 1-sc*exp(-pw*exp(-x))` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for CLogLogMActivation` |
| 157 | `fb9d21cd` | `Row` | `SechSigActivation: (x+1/cosh(x))*sigma(x)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SechSigActivation` |
| 158 | `4f20a033` | `Row` | `PSechSigActivation: (x+a/cosh(x+a))*sigma(x)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PSechSigActivation` |
| 159 | `b462c1d3` | `Row` | `TanhSigActivation: (x+tanh(x))*sigma(x)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TanhSigActivation` |
| 160 | `6d3bb0bc` | `Row` | `PTanhSigActivation: (x+a*tanh(x+a))*sigma(x)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PTanhSigActivation` |
| 161 | `bacee60b` | `Row` | `MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MSAF` |
| 162 | `9b2c6ff8` | `Row` | `RootSigActivation: a*x/(1+sqrt(1+(a*x)**2))` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RootSigActivation` |
| 163 | `01c90c94` | `Row` | `VariantRootSigActivation: x/(abs(x)+a)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for VariantRootSigActivation` |
| 164 | `b8d7db2c` | `Row` | `StretchedExponential: exp(-abs(x)**beta)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for StretchedExponential` |
| 165 | `3dcfa161` | `Row` | `BetaSoftplus: log(1+exp(bb*x))/bb` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for BetaSoftplus` |
| 166 | `434f0353` | `Row` | `AlgebraicSigmoid: x/sqrt(1+x**2)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for AlgebraicSigmoid` |
| 167 | `53a704ec` | `Row` | `S3: sigma(x) if x<0 else x/(1+abs(x))` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for S3` |
| 168 | `34e62113` | `Row` | `S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for S4` |
| | | | **Weighted sigmoid family (z = a*x+b; derivatives wrt x)** | |
| 169 | `cd833ab6` | `Row` | `SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SILU` |
| 170 | `5d77c771` | `Row` | `GainSILUActivation: x*gain/(1+alpha*exp(-beta*x))` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for GainSILUActivation` |
| 171 | `e498aae9` | `Row` | `GELU / GELUActivation (erf): x*Phi(u)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GELU` |
| 172 | `9bf1270f` | `Row` | `GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3)))` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for GELUActivation` |
| 173 | `a30c225d` | `Row` | `GELUActivation (sigmoid approx): x*sigma(1.702*x)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GELUActivation` |
| 174 | `a8e959b9` | `Row` | `SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2)))` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SGELUActivation` |
| 175 | `1ae350e0` | `Row` | `CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for CaLUActivation` |
| 176 | `9b803142` | `Row` | `LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LaLUActivation` |
| 177 | `1b1121af` | `Row` | `CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for CoLUActivation` |
| 178 | `249a122f` | `Row` | `TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TripleStateSwishActivation` |
| 179 | `e2327bbc` | `Row` | `GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GeneralizedSwishActivation` |
| 180 | `f3914cb5` | `Row` | `ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ExponentialSwishActivation` |
| 181 | `7887e1b3` | `Row` | `DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for DerivativeSigmoidActivation` |
| 182 | `42a5cb23` | `Row` | `GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for GiSHActivation` |
| 183 | `bef8f88c` | `Row` | `LogishActivation: z*log(1+sigma(z)); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for LogishActivation` |
| 184 | `6bdf9173` | `Row` | `LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LogLogishActivation` |
| 185 | `b545fe9b` | `Row` | `ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ExpExpishActivation` |
| 186 | `e7a7a499` | `Row` | `SelfArctanActivation: z*atan(z); z=a*x+b` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SelfArctanActivation` |
| 187 | `2a2506ff` | `Row` | `PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PLogishActivation` |
| 188 | `7414b825` | `Row` | `PhishActivation: z*tanh(z*Phi(z)); z=a*x+b` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for PhishActivation` |
| 189 | `f30370d6` | `Row` | `SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SuishActivation` |
| 190 | `e160a41a` | `Row` | `TSReLUActivation: z*tanh(sigma(z)); z=a*x+b` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for TSReLUActivation` |
| 191 | `3b3f2bf3` | `Row` | `TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for TBSReLUActivation` |
| 192 | `b7c61748` | `Row` | `LogSigmoidActivation: log(sigma(z)); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for LogSigmoidActivation` |
| 193 | `d38fa248` | `Row` | `dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for dSiLUActivation` |
| 194 | `1763f46d` | `Row` | `DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for DoubleSiLUActivation` |
| 195 | `88fe3eb6` | `Row` | `MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MSiLUActivation` |
| 196 | `43b8d0b4` | `Row` | `TSiLUActivation: tanh(z*sigma(z)); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TSiLUActivation` |
| 197 | `d6dc3af6` | `Row` | `ASiLUActivation: atan(z*sigma(z)); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ASiLUActivation` |
| 198 | `2f5a287f` | `Row` | `SwATActivation: z*sigma(atan(z)); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SwATActivation` |
| 199 | `89973ba7` | `Row` | `RSechActivation: z/cosh(z); z=a*x+b` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for RSechActivation` |
| 200 | `587b5377` | `Row` | `LiSHTActivation: z*tanh(z); z=a*x+b` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for LiSHTActivation` |
| 201 | `936839e5` | `Row` | `SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SoftPlusActivation` |
| 202 | `2b48317f` | `Row` | `SmishActivation: a*zz*tanh(log(1+sigma(b*zz)))` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SmishActivation` |
| 203 | `6290bbe1` | `Row` | `MishActivation: z*tanh(log(1+exp(z))); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MishActivation` |
| 204 | `93fa341d` | `Row` | `TanhExpActivation: z*tanh(exp(z)); z=a*x+b` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhExpActivation` |
| 205 | `e1d4818c` | `Row` | `SerfActivation: z*erf(log(1+exp(z))); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SerfActivation` |
| 206 | `3f194fcf` | `Row` | `EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EANAFActivation` |
| 207 | `09c883d9` | `Row` | `SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SinSigActivation` |
| 208 | `6346050e` | `Row` | `SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SiELUActivation` |


#### P04.C02 Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased families  (leaves 209..271, 63 leaves)

| ord | key | kind | expression | laplace transform F(s) and ROC |
|---:|:---|:---|:---|:---|
| | | | **MaxSig family (x := ai*x+bi pre-affine; d/dx_in = ai * d/dx)** | |
| 209 | `6ba1bd3b` | `Row` | `MaxSig: max(x, sigma(x))` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MaxSig` |
| 210 | `f8c54598` | `Row` | `ThLU: x if x >= 0 else tanh(x/2)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ThLU` |
| 211 | `f79882cd` | `Row` | `DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x))` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for DiffELU` |
| 212 | `67089433` | `Row` | `SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SELU` |
| 213 | `bdc43086` | `Row` | `RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RSigELU` |
| 214 | `88ff18f7` | `Row` | `RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RSigELUD` |
| 215 | `126fa2c3` | `Row` | `HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for HardReLUE` |
| 216 | `204cada7` | `Row` | `ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ELiSH` |
| 217 | `19ae4ffa` | `Row` | `HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for HardELiSH` |
| 218 | `5cd5e651` | `Row` | `LSReLU: x/(1+\|x\|) for x <= 0; x for 0 < x < b; log(a*x+1) + \|log(a*b+1) - b\| for x >= b` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for LSReLU` |
| 219 | `56014e4f` | `Row` | `EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \|a\|**x))` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for EACU` |
| 220 | `32b5ab62` | `Row` | `LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for LReLU` |
| 221 | `28ae7d4c` | `Row` | `IpLU: x for x >= 0 else 1/(1+\|x\|**a)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for IpLU` |
| 222 | `dafabffa` | `Row` | `PoLU: x for x >= 0 else (1-x)**(-a)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PoLU` |
| | | | **Softmax family (Jacobians; p = softmax output over dim; s = support indicator)** | |
| 223 | `a2624c0a` | `Row` | `SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SoftmaxActivation` |
| 224 | `74c429c8` | `Row` | `BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for BetaSoftmaxActivation` |
| 225 | `8a487082` | `Row` | `SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SoftMax2d` |
| 226 | `773c1b36` | `Row` | `SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SoftMin` |
| 227 | `249b0490` | `Row` | `LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LogSumExp` |
| 228 | `51df8f45` | `Row` | `Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\|S\|, S = {i: 1 + k*x_(k) > sum_{j<=k} x_(j)}` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Sparsemax` |
| 229 | `04e185ec` | `Row` | `Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Entmax1_5` |
| 230 | `844e5414` | `Row` | `EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for EntmaxBisect` |
| | | | **Square-based family** | |
| 231 | `2c9b7f6f` | `Row` | `SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SQMAX` |
| | | | **Misc: exp/log/special/pow** | |
| 232 | `b5c61947` | `Row` | `SoftPlus: ln(1 + e**x)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SoftPlus` |
| 233 | `3d83777d` | `Row` | `Exponential: e**(-x)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for Exponential` |
| 234 | `efa9cd71` | `Row` | `ETanh: a*e**x*tanh(x)` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ETanh` |
| 235 | `3995cc7b` | `Row` | `Symexp: sign(x)*(e**\|x\| - 1)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Symexp` |
| 236 | `5b07592d` | `Row` | `LAF: 1 + sign(x)*ln(\|x\|)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LAF` |
| 237 | `f3cd4cdb` | `Row` | `LogCosh: ln(cosh(x))` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for LogCosh` |
| 238 | `103642a3` | `Row` | `GudermannianFunction: (2/pi)*atan(sinh(x))` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GudermannianFunction` |
| 239 | `09448a76` | `Row` | `Arctid: atan(x)**2 - x` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Arctid` |
| 240 | `05b2ae1d` | `Row` | `CombHSine: sinh(a*x) + asinh(a*x)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for CombHSine` |
| 241 | `1fb47ce1` | `Row` | `ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\|x\|)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ModifiedArcSinh` |
| 242 | `a06f3132` | `Row` | `HyperSinh: sinh(x)/3 for x > 0 else x**3/4` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for HyperSinh` |
| 243 | `d1da9e33` | `Row` | `HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for HcLSH` |
| 244 | `455e2c79` | `Row` | `HybridReLUSigmoid: relu(x) + x*sigma(x)` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for HybridReLUSigmoid` |
| 245 | `d92156c1` | `Row` | `Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for Snake` |
| 246 | `799dffc6` | `Row` | `SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SBAF` |
| 247 | `23cf9004` | `Row` | `PUAF: \|x\|**a for x > c; \|x\|**a*g(x) for -c <= x <= c, g = (c+x)**b/((c+x)**b + (c-x)**b); 0 for x < -c` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PUAF` |
| 248 | `981e844e` | `Row` | `ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ArandaOrdaz` |
| 249 | `2a20a05f` | `Row` | `PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for PMAF` |
| 250 | `5992204b` | `Row` | `PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \|x\| > a else exp(-(x/b)**2)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for PRBF` |
| 251 | `cdb5b8aa` | `Row` | `Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for Polyexp` |
| 252 | `df187fa1` | `Row` | `Wave: (1 - x**2)*e**(-a*x**2)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for Wave` |
| 253 | `68d1225b` | `Row` | `NCU: x - x**3` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for NCU` |
| 254 | `c810ee7f` | `Row` | `SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for SPOCU` |
| | | | **Misc: probability / inverse special functions** | |
| 255 | `0d92a0fb` | `Row` | `Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for Probit` |
| 256 | `6e66d835` | `Row` | `Logit: ln(x/(1-x))` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Logit` |
| | | | **Misc: sigmoid/softplus-based** | |
| 257 | `ed360f3b` | `Row` | `SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SmoothHardTanh` |
| 258 | `e4f21795` | `Row` | `NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for NIPUNA` |
| | | | **Misc: trig / Sinc / wavelets / RBF** | |
| 259 | `40af62ce` | `Row` | `Sinc: sin(pi*x)/(pi*x), f(0)=1` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for Sinc` |
| 260 | `4cb1584f` | `Row` | `MexicanHatTanh: tanh(x)*cos(omega*x)` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for MexicanHatTanh` |
| 261 | `61892c5a` | `Row` | `WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t)` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for WaveletActivation` |
| 262 | `0166e819` | `Row` | `UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u}` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for UniversalQuantumActivation` |
| 263 | `ce136f3d` | `Row` | `MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e]` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MultiQuadratic` |
| 264 | `7ae7df3b` | `Row` | `InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e]` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for InverseMultiQuadratic` |
| | | | **Misc: chaotic maps** | |
| 265 | `63ca6734` | `Row` | `ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ChaoticActivations` |
| 266 | `8b5cf819` | `Row` | `ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim)` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ChaoticActivations` |
| 267 | `59d2413a` | `Row` | `ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim)` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ChaoticActivations` |
| 268 | `5fd8b70b` | `Row` | `ECTR: mode regular: max(tanh(ln(\|x\|+eps)), relu(x)) = x for x > 0; (x**2-1)/(x**2+1) for x < -1; 0 for -1 <= x <= 0; mode lstm: a*(tanh(x**2) + relu(x))` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ECTR` |
| | | | **Misc: KDAC / kWTA / reductions** | |
| 269 | `c90e243c` | `Row` | `KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w)` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for KDAC` |
| 270 | `14a946ca` | `Row` | `kWTA: x_i if i in topk(x, k, dim) else 0` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for kWTA` |
| 271 | `5a781962` | `Row` | `VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for VBAF` |


#### P04.C03 Activations: Adaptive: complex, EIS, fractional, locally-adaptive, misc, mixture, neuron-adaptive, piecewise (spline, rational, Fourier, Chebyshev, lookup)  (leaves 272..345, 74 leaves)

| ord | key | kind | expression | laplace transform F(s) and ROC |
|---:|:---|:---|:---|:---|
| | | | **Adaptive/ComplexActivations: sums of learned units, maxout-style, kernel** | |
| 272 | `1923aa5e` | `Row` | `VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for VAFSplineInterpolationAF` |
| 273 | `f41fd9b5` | `Row` | `DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for DY_ReLU` |
| 274 | `11a1c5af` | `Row` | RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \|\|x-b\|\|_2 over dim (keepdim); step: y = 1[a*x+b<=0]; mod: y = sqrt(r**2 + b**2), r = \|\|x-a\|\|_2 | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RandNNAcT` |
| 275 | `3b1742d1` | `Row` | `KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for KernelAcT` |
| | | | **Adaptive/EIS: exponential-integral-style rational/softplus family** | |
| 276 | `b8b253da` | `Row` | `EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for EIS_General` |
| 277 | `4b310d2f` | `Row` | `EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for EIS1` |
| 278 | `ede7f93b` | `Row` | `EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for EIS2` |
| 279 | `be690ed2` | `Row` | `EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EIS3` |
| | | | **Adaptive/FractionallyAdaptive: Grunwald-Letnikov fractional derivatives (Gamma-weighted)** | |
| 280 | `ddd05a12` | `Row` | `FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k` | `fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalAdaptiveAF` |
| 281 | `cf1cd1a1` | `Row` | `FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z))` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalSoftPlus` |
| 282 | `f830e659` | `Row` | `FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z)` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for FractionalTanh` |
| 283 | `df43e4ee` | `Row` | `FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalSILU1` |
| 284 | `aa94f7ff` | `Row` | `FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalSILU2` |
| 285 | `0dae45df` | `Row` | `FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2)))` | `fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalGELU1` |
| 286 | `f31cd6ff` | `Row` | `FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z)` | `fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalGELU2` |
| 287 | `f6df012e` | `Row` | `FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1)` | `fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalELU` |
| 288 | `1028f0f3` | `Row` | `FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalALU` |
| 289 | `86eb9338` | `Row` | `FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FractionalReLU` |
| 290 | `07260ada` | `Row` | `FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FractionalLReLU` |
| 291 | `18247cbf` | `Row` | `FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FractionalPReLU` |
| 292 | `ad416c79` | `Row` | `ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ApproxFractionalALU` |
| | | | **Adaptive/LocallyAdaptive: base wrapper** | |
| 293 | `8edd042c` | `Row` | `LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for LAAF` |
| | | | **Adaptive/NeuronAdaptive: multi-term per-element learned** | |
| 294 | `0ae4d30d` | `Row` | `NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for NeuronAdaptiveAF` |
| 295 | `39afee57` | `Row` | `SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SpecialNAF` |
| | | | **Adaptive/Piecewise: piecewise-linear, lookup tables, maxout** | |
| 296 | `45efac17` | `Row` | `MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MTLU` |
| 297 | `d8dd46a2` | `Row` | `CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for CPN` |
| 298 | `377bf2e1` | `Row` | `Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for Variant_CPN` |
| 299 | `ea70af05` | `Row` | `LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LuTU` |
| 300 | `f3454a7e` | `Row` | `Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for Variant_LuTU` |
| 301 | `576bb78f` | `Row` | `Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Maxout` |
| 302 | `3c760189` | `Row` | `Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Maxout_` |
| | | | **Adaptive/Mixture: ensembles of base activations f_i (frozen), N terms** | |
| 303 | `546ea3e7` | `Row` | `ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ABU` |
| 304 | `fe58b5a5` | `Row` | `MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MoGU_` |
| 305 | `2a957a21` | `Row` | `MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MinMaxABU` |
| 306 | `dd842d87` | `Row` | `TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for TCA` |
| 307 | `4230835d` | `Row` | `TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for TCAv2` |
| 308 | `208d7ec4` | `Row` | `APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for APAF` |
| 309 | `62f9e234` | `Row` | `GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GABU` |
| 310 | `48273a63` | `Row` | `DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for DeepKroneckerNN` |
| 311 | `d1e45d95` | `Row` | `RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for RowdyAF` |
| 312 | `ca39ccaf` | `Row` | SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SLAF` |
| 313 | `0ffc5359` | `Row` | `ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for ChPAF` |
| 314 | `ec6903cd` | `Row` | `LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for LPAF` |
| 315 | `01e33bf2` | `Row` | `HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for HPAF` |
| 316 | `c7ddfd28` | `Row` | `MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for MoGU` |
| 317 | `61969e89` | `Row` | `FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency)` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for FourierSeries` |
| 318 | `6b8e05fb` | `Row` | `PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PAU` |
| 319 | `6592f41d` | `Row` | `SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i))` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SafePAU` |
| 320 | `98b4e0f6` | `Row` | `RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RPAU` |
| 321 | `cfd9fb2f` | `Row` | `ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ERA` |
| 322 | `1562d25f` | `Row` | `OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i)` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for OPAU` |
| 323 | `bee24fb8` | `Row` | `SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SafeOPAU` |
| | | | **Adaptive/Misc: special-function, spline, RBF, kernel and iterative units** | |
| 324 | `f733301b` | `Row` | `ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ARBF` |
| 325 | `41cae831` | `Row` | `PGELU: y = x*Phi(x/a), per-element a` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PGELU` |
| 326 | `33a11211` | `Row` | `GEU: y = Phi(x/a), per-element a (Gaussian error unit)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for GEU` |
| 327 | `368a4100` | `Row` | `SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents` | `fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for SGT` |
| 328 | `93f254c4` | `Row` | `MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for MeLU` |
| 329 | `c4068a19` | `Row` | `APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for APLU` |
| 330 | `b3ab6dca` | `Row` | `APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for APALU` |
| 331 | `087d130a` | `Row` | `SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SPLASH` |
| 332 | `513c7cbb` | `Row` | `MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases)` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for MBA` |
| 333 | `bc570e4e` | `Row` | `SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element)` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SIAF` |
| 334 | `5bc7e6c3` | `Row` | `SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SplineInterpolationAF` |
| 335 | `7517709a` | `Row` | `TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TruG` |
| 336 | `90b8f9b4` | `Row` | `ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ARiA` |
| 337 | `9ac927c8` | `Row` | `MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d` | `fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for MWF` |
| 338 | `0dd16f4d` | `Row` | `ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered)` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ExpCos` |
| 339 | `1450737a` | `Row` | `AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for AdaptiveGabor` |
| 340 | `de083375` | `Row` | `IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for IterativeRefractoryReLU` |
| 341 | `605b3ee3` | `Row` | `RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for RefractoryReLU` |
| 342 | `2e17e1e2` | `Row` | `OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for OGAB` |
| 343 | `a674e759` | `Row` | `RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant)` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for RationalTanh5_4` |
| 344 | `7088d0de` | `Row` | `AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for AdACT` |
| 345 | `b5dccec1` | `Row` | `MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for MetaACON` |


#### P04.C04 Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / SquareRoot / WeightedSigmoid, Complex, Convolution, Gated Linear Units  (leaves 346..439, 94 leaves)

| ord | key | kind | expression | laplace transform F(s) and ROC |
|---:|:---|:---|:---|:---|
| | | | **Adaptive/Relu** | |
| 346 | `48f4ad4c` | `Row` | `PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU)` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for PReLU` |
| 347 | `1c7ba8dc` | `Row` | `FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m)` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FunPReLU` |
| 348 | `bd1568c5` | `Row` | `SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SAU` |
| 349 | `eb9fb6e7` | `Row` | `SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SMU` |
| 350 | `9b3292dc` | `Row` | `ErfReLU: x if x>=0 else a*erf(x)` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ErfReLU` |
| 351 | `95e91b2b` | `Row` | `RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RMAF` |
| 352 | `3ad9c402` | `Row` | `PVLU: relu(x) + a*sin(b*x)` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for PVLU` |
| 353 | `6626e7f6` | `Row` | `HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for HexaReLU` |
| 354 | `4b64d5da` | `Row` | `NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for NParameterSplineReLU` |
| 355 | `34f3685c` | `Row` | `SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SoftExponential` |
| 356 | `4743d635` | `Row` | `PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PDELU` |
| 357 | `3c068c4c` | `Row` | `EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EDELU` |
| 358 | `fb12342c` | `Row` | `PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for PELU` |
| 359 | `9b138e0f` | `Row` | `AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x)` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for AdaptiveCombinationReLU` |
| 360 | `6492c43e` | `Row` | `RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePSKU` |
| 361 | `75370517` | `Row` | `RePSHU: 2*x - RePSKU(x) if x>=b else 0` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePSHU` |
| 362 | `40e047c7` | `Row` | `RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePSU` |
| 363 | `b6191f68` | `Row` | `PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PFPLUS` |
| 364 | `4942b1c1` | `Row` | `ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5]` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ReLTanh` |
| 365 | `4c65b799` | `Row` | `BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for BLU` |
| 366 | `3eafb4e7` | `Row` | `ReBLU: BLU(x) if x>0 else 0` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ReBLU` |
| 367 | `f7d774cf` | `Row` | `AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for AOAF` |
| 368 | `ace4850d` | `Row` | `DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for DReLU` |
| 369 | `6414dbf5` | `Row` | `ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s)` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ChaoticReLU` |
| 370 | `a7f5858a` | `Row` | `AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for AELU` |
| | | | **Adaptive/SAVEInspiredActivations** | |
| 371 | `76540b7a` | `Row` | `SAVEInspiredSin: a*sin(b*x+c)` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for SAVEInspiredSin` |
| 372 | `7824bb18` | `Row` | `SAVEInspiredExp: a*e**(b*x)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SAVEInspiredExp` |
| 373 | `2fddb97e` | `Row` | `SAVEInspiredPow: a*x**(1-b)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SAVEInspiredPow` |
| 374 | `0654913a` | `Row` | `SAVEInspiredPowReLU: a*relu(x)**b` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredPowReLU` |
| 375 | `02684b69` | `Row` | `SAVEInspiredExpSig: e**x/(1+e**(-a*x))` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SAVEInspiredExpSig` |
| 376 | `804b5b16` | `Row` | `SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d))` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredLinDiv` |
| 377 | `87c57db3` | `Row` | `SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredFuncReLU` |
| 378 | `98223b50` | `Row` | `SAVEInspiredReluFunc: relu(f_1(x)*f_2(x))` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredReluFunc` |
| | | | **Adaptive/Sigmoid** | |
| 379 | `38cfe177` | `Row` | `AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for AdaptiveSigmoid` |
| 380 | `5dc437cf` | `Row` | `ASSF: sigma(a*x)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ASSF` |
| 381 | `c1817123` | `Row` | `TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped)` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhSoft` |
| 382 | `c88e7eb1` | `Row` | `TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TanhSoft1` |
| 383 | `d52765f6` | `Row` | `TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhSoft2` |
| 384 | `129b0277` | `Row` | `TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhSoft3` |
| 385 | `be025651` | `Row` | `PSF: sigma(x)**m` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PSF` |
| 386 | `25e672df` | `Row` | `GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GRA` |
| | | | **Adaptive/Softmax** | |
| 387 | `4db7f5a4` | `Row` | `TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for TunedSoftmax` |
| 388 | `2687b7c1` | `Row` | `LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LNORM` |
| 389 | `eca7303c` | `Row` | `GLSoftmax: softmax(LNORM(x)) over dim` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GLSoftmax` |
| 390 | `f080347f` | `Row` | `PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PNORM` |
| 391 | `2a92e0e4` | `Row` | `GPSoftmax: softmax(PNORM(x)) over dim` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GPSoftmax` |
| 392 | `2ef8cef5` | `Row` | `FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for FunctionalSoftMax` |
| | | | **Adaptive/SquareRoot** | |
| 393 | `add10158` | `Row` | `MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MSRF` |
| 394 | `f24d2f15` | `Row` | `StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for StepPlus` |
| 395 | `18e1d21b` | `Row` | `BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for BipolarPlus` |
| 396 | `c6b733d8` | `Row` | `SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SReLUPlus` |
| 397 | `36c5a6bf` | `Row` | `TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for TSAFPlus` |
| 398 | `1bc69050` | `Row` | `HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for HardShrinkPlus` |
| 399 | `d2ab82f9` | `Row` | `MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MeLUPlus` |
| 400 | `65f42911` | `Row` | `ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ELUPlus` |
| 401 | `e9d6b35d` | `Row` | `SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps)` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SignReLU` |
| 402 | `40cb2185` | `Row` | `SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps)` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SignReLUPlus` |
| 403 | `27a92e69` | `Row` | `MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MishPlus` |
| | | | **Adaptive/WeightedSigmoid** | |
| 404 | `62c8a9d8` | `Row` | `AdaptiveSwish: x*sigma(a*x) (uses ASSF)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for AdaptiveSwish` |
| 405 | `32921c6c` | `Row` | `ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ACON_B` |
| 406 | `e0f05695` | `Row` | `ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ACORN_C` |
| 407 | `ed5a6b44` | `Row` | `PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PATS` |
| 408 | `ab38bbf6` | `Row` | `AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for AQuLU` |
| 409 | `a0135082` | `Row` | `SinLU: (x + a*sin(b*x))*sigma(x)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SinLU` |
| 410 | `be8b568f` | `Row` | `ErfAct: x*erf(a*e**(b*x))` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ErfAct` |
| 411 | `75f23e79` | `Row` | `PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for PSerf` |
| 412 | `7acdeb6a` | `Row` | `Swim: 0.5*x*(1 + a*x/sqrt(1+x**2))` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Swim` |
| | | | **Complex** | |
| 413 | `b65d40d6` | `Row` | `ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ComplexActivation` |
| 414 | `e2e25b99` | `Row` | `ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ModReLU` |
| 415 | `54602546` | `Row` | `zReLU: z if 0<=arg(z)<=pi/2 else 0` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for zReLU` |
| 416 | `0fd8b3cc` | `Row` | `ComplexSigmoid: 1/(1+e**(-z)) (holomorphic)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexSigmoid` |
| 417 | `db66d0cb` | `Row` | `ComplexTanh: sinh(z)/cosh(z) (holomorphic)` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ComplexTanh` |
| 418 | `ebf85b27` | `Row` | `ComplexSiLU: z*sigma(z) (holomorphic)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexSiLU` |
| 419 | `0c810d14` | `Row` | `ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexSoftplus` |
| 420 | `2673051e` | `Row` | `ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexMish` |
| 421 | `1e6767a3` | `Row` | `ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option)` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ComplexGELU` |
| 422 | `b37f8e0b` | `Row` | `ComplexSoftsign: z/(1+abs(z))` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ComplexSoftsign` |
| 423 | `a3c16639` | `Row` | `ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexGLU` |
| 424 | `de458c87` | `Row` | `ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexLogSigmoid` |
| 425 | `0d24aa47` | `Row` | `ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire)` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ComplexSinc` |
| 426 | `667084ca` | `Row` | `ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ComplexSoftmax` |
| 427 | `2513842e` | `Row` | `ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ComplexLogSoftmax` |
| 428 | `57e4e393` | `Row` | `ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ComplexCustomStringActivationLayer` |
| | | | **ConvolutionActivations** | |
| 429 | `24bf4a25` | `Row` | `ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ConvolutionActivation` |
| | | | **GatedLinearUnits** | |
| 430 | `da28baa9` | `Row` | `GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GatedLinearUnits` |
| 431 | `54ec00ad` | `Row` | `GLUActivation: f1(x1)*f2(x2)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GLUActivation` |
| 432 | `81bff786` | `Row` | `GTUActivation: tanh(x1)*sigma(x2)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GTUActivation` |
| 433 | `5d57f164` | `Row` | `ReGLUActivation: x1*relu(x2)` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ReGLUActivation` |
| 434 | `9c28e371` | `Row` | `GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GEGLUActivation` |
| 435 | `787cb36c` | `Row` | `SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SwiGLUActivation` |
| 436 | `744c595a` | `Row` | `EGLUActivation: x1*e**(-x2**2)` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EGLUActivation` |
| 437 | `06716918` | `Row` | `LiGLUActivation: x1*x2 (bilinear)` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LiGLUActivation` |
| 438 | `dc3de436` | `Row` | `SEGLUActivation: sigma(x1)*e**(x2)` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SEGLUActivation` |
| 439 | `7ce07ea3` | `Row` | `CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for CustomStringActivationLayer` |


### Part P05 — POLYNOMIAL, ALGEBRAIC, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND  (leaves 440..449)


#### P05.C01 Advanced Domain Laplace Transforms  (leaves 440..449, 10 leaves)

| ord | key | kind | expression | laplace transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 440 | `9560ee4a` | `Row` | `Polynomial sum_(k=0..n) a_k * t**k` | `sum_(k=0..n) a_k * k! / s**(k+1), Re(s) > 0` |
| 441 | `d03dbd70` | `Row` | `Laguerre L_n(t)` | `(s - 1)**n / s**(n+1), Re(s) > 0` |
| 442 | `9cd9ea5e` | `Row` | `Bessel J_n(a*t)` | `(sqrt(s**2 + a**2) - s)**n / (a**n * sqrt(s**2 + a**2))` |
| 443 | `c0922a8e` | `Row` | `Matrix exponential e**(t*A)` | `(s*I - A)**(-1), Re(s) > max Re(lambda(A))` |
| 444 | `62aa0e69` | `Row` | `LTI system y(t) = integral(0..t) C*e**((t-tau)*A)*B*u(tau) dtau` | `Y(s) = C*(s*I - A)**(-1)*B * U(s)` |
| 445 | `5ed97be4` | `Row` | `Dirichlet series sum a_n * n**(-s) (t = ln n)` | `discrete bilateral Laplace-Mellin transform of sum a_n * delta(t - ln n)` |
| 446 | `ed744080` | `Row` | `Sampled signal sum x[n]*delta(t - n*T)` | `Z-transform X(z) evaluated at z = e**(s*T)` |
| 447 | `a0e57044` | `Row` | `Time-scale Laplace transform L_T{f}(s)` | `integral(0..inf) f(t) * e_(-s)(sigma(t), 0) Delta t` |
| 448 | `3efb2e71` | `Row` | `Brownian motion W_t (bilateral/MGF)` | `E[e**(-s*W_t)] = e**((1/2)*t*s**2)` |
| 449 | `49e77ff6` | `Row` | `Levy-Khintchine Laplace exponent` | `E[e**(-s*X_t)] = e**(-t * (a*s + integral(0..inf) (1 - e**(-s*x)) nu(dx)))` |


### Part P06 — EXTENDED LAPLACE PAIR TABLES (NUMERICALLY CHECKED)  (leaves 450..725)


#### P06.C01 Extended Laplace Pair Table  (leaves 450..725, 276 leaves)

| ord | key | kind | expression | laplace transform F(s) and ROC |
|---:|:---|:---|:---|:---|
| | | | **Powers, polynomials, and shifted powers** | |
| 450 | `764ad2f3` | `Row` | `t**2` | `2/s**3, Re(s) > 0` |
| 451 | `754ad160` | `Row` | `t**3` | `6/s**4, Re(s) > 0` |
| 452 | `9aaba479` | `Row` | `t**n / n!` | `1/s**(n+1), Re(s) > 0 (n integer >= 0)` |
| 453 | `f2d22d1d` | `Row` | `t**(n - 1) / (n - 1)!` | `1/s**n, Re(s) > 0 (n integer >= 1)` |
| 454 | `a0e37ae1` | `Row` | `t**(p - 1) / Gamma(p)` | `s**(-p), Re(s) > 0 (p > 0)` |
| 455 | `82da9649` | `Row` | `t**(1/3)` | `Gamma(4/3) / s**(4/3), Re(s) > 0` |
| 456 | `22a11e80` | `Row` | `t**(-1/3)` | `Gamma(2/3) / s**(2/3), Re(s) > 0` |
| 457 | `4e9f252d` | `Row` | `t**(-1/2)` | `sqrt(pi/s), Re(s) > 0` |
| 458 | `f519c126` | `Row` | `t**(3/2)` | `3*sqrt(pi)/(4*s**(5/2)), Re(s) > 0` |
| 459 | `914eb9b8` | `Row` | `t**(5/2)` | `15*sqrt(pi)/(8*s**(7/2)), Re(s) > 0` |
| 460 | `4aa39c0f` | `Row` | `t**(-1/4)` | `Gamma(3/4) / s**(3/4), Re(s) > 0` |
| 461 | `fc7f6206` | `Row` | `(t + a)**2` | `2/s**3 + 2*a/s**2 + a**2/s, Re(s) > 0 (a real)` |
| 462 | `ebea824f` | `Row` | `(t - a)**2 * H(t - a)` | `2*e**(-a*s)/s**3, Re(s) > 0 (a >= 0)` |
| 463 | `46d8e70d` | `Row` | `(t - a) * H(t - a)` | `e**(-a*s)/s**2, Re(s) > 0 (a >= 0)` |
| 464 | `67bd9e6b` | `Row` | `(t - a)**n / n! * H(t - a)` | `e**(-a*s)/s**(n+1), Re(s) > 0 (a >= 0, n integer >= 0)` |
| 465 | `f64d2c57` | `Row` | `(t - a)**(p - 1) / Gamma(p) * H(t - a)` | `e**(-a*s) * s**(-p), Re(s) > 0 (a >= 0, p > 0)` |
| 466 | `6185d306` | `Row` | `t * H(t - a)` | `e**(-a*s) * (a/s + 1/s**2), Re(s) > 0 (a >= 0)` |
| 467 | `da5b82c1` | `Row` | `H(t - a) - H(t - b)` | `(e**(-a*s) - e**(-b*s))/s, all s (0 <= a < b)` |
| 468 | `1fbb512b` | `Row` | `t**2 + 3*t + 5` | `2/s**3 + 3/s**2 + 5/s, Re(s) > 0` |
| 469 | `f56506d1` | `Row` | `(1 + t)**3` | `1/s + 3/s**2 + 6/s**3 + 6/s**4, Re(s) > 0` |
| 470 | `8a2d4216` | `Row` | `t**2 * H(t - a)` | `e**(-a*s) * (a**2/s + 2*a/s**2 + 2/s**3), Re(s) > 0 (a >= 0)` |
| | | | **Exponential combinations and complex exponentials** | |
| 471 | `b35b2601` | `Row` | `1 - e**(-a*t)` | `a/(s*(s + a)), Re(s) > max(0, -a)` |
| 472 | `df4fbbf6` | `Row` | `(1 - e**(-a*t))/a` | `1/(s*(s + a)), Re(s) > max(0, -a)` |
| 473 | `fe0998a2` | `Row` | `e**(a*t) - 1` | `a/(s*(s - a)), Re(s) > max(0, a)` |
| 474 | `77c14139` | `Row` | `e**(-a*t) - e**(-b*t)` | `(b - a)/((s + a)*(s + b)), Re(s) > -min(a, b)` |
| 475 | `ec5a8c12` | `Row` | `(e**(-a*t) - e**(-b*t))/(b - a)` | `1/((s + a)*(s + b)), Re(s) > -min(a, b) (a != b)` |
| 476 | `03e055c9` | `Row` | `(b*e**(-b*t) - a*e**(-a*t))/(b - a)` | `s/((s + a)*(s + b)), Re(s) > -min(a, b) (a != b)` |
| 477 | `d6306ce0` | `Row` | `t**2 * e**(-a*t) / 2` | `1/(s + a)**3, Re(s) > -a` |
| 478 | `802d5a02` | `Row` | `(1 - e**(-a*t)*(1 + a*t))/a**2` | `1/(s*(s + a)**2), Re(s) > max(0, -a)` |
| 479 | `fd32ee42` | `Row` | `(a*t - 1 + e**(-a*t))/a**2` | `1/(s**2*(s + a)), Re(s) > max(0, -a)` |
| 480 | `726467b7` | `Row` | `e**(-a*t)*(1 - a*t)` | `s/(s + a)**2, Re(s) > -a` |
| 481 | `d83acbb6` | `Row` | `e**(a*t)*(1 + a*t)` | `s/(s - a)**2, Re(s) > a` |
| 482 | `650eb2cc` | `Row` | `e**(-a*t)/((b - a)*(c - a)) + e**(-b*t)/((a - b)*(c - b)) + e**(-c*t)/((a - c)*(b - c))` | `1/((s + a)*(s + b)*(s + c)), Re(s) > -min(a, b, c) (a, b, c distinct)` |
| 483 | `89c29a1d` | `Row` | `e**(i*w*t)` | `1/(s - i*w), Re(s) > 0 (w real)` |
| 484 | `f1123154` | `Row` | `e**((a + i*w)*t)` | `1/(s - a - i*w), Re(s) > a` |
| 485 | `73083957` | `Row` | `t*e**(i*w*t)` | `1/(s - i*w)**2, Re(s) > 0` |
| 486 | `2ce1d18b` | `Row` | `t**n * e**(i*w*t)` | `n!/(s - i*w)**(n+1), Re(s) > 0 (n integer >= 0)` |
| 487 | `d311ca00` | `Row` | `e**(a*t) * (e**(b*t) - 1)/b` | `1/((s - a)*(s - a - b)), Re(s) > max(a, a + b) (b != 0)` |
| | | | **Trigonometric products, powers, and phase shifts** | |
| 488 | `34eb29c9` | `Row` | `sin(w*t + phi)` | `(s*sin(phi) + w*cos(phi))/(s**2 + w**2), Re(s) > 0` |
| 489 | `5e2a2caa` | `Row` | `cos(w*t + phi)` | `(s*cos(phi) - w*sin(phi))/(s**2 + w**2), Re(s) > 0` |
| 490 | `0d59bea2` | `Row` | `sin(w*t)*cos(w*t)` | `w/(s**2 + 4*w**2), Re(s) > 0` |
| 491 | `f10a8842` | `Row` | `sin(a*t)*sin(b*t)` | `2*a*b*s/((s**2 + (a + b)**2)*(s**2 + (a - b)**2)), Re(s) > 0` |
| 492 | `79c743c4` | `Row` | `cos(a*t)*cos(b*t)` | `s*(s**2 + a**2 + b**2)/((s**2 + (a + b)**2)*(s**2 + (a - b)**2)), Re(s) > 0` |
| 493 | `f531c37d` | `Row` | `sin(a*t)*cos(b*t)` | `a*(s**2 + a**2 - b**2)/((s**2 + (a + b)**2)*(s**2 + (a - b)**2)), Re(s) > 0` |
| 494 | `80f6ce7a` | `Row` | `sin(w*t)**3` | `6*w**3/((s**2 + w**2)*(s**2 + 9*w**2)), Re(s) > 0` |
| 495 | `7f6dd76f` | `Row` | `cos(w*t)**3` | `s*(s**2 + 7*w**2)/((s**2 + w**2)*(s**2 + 9*w**2)), Re(s) > 0` |
| 496 | `7bf6c69b` | `Row` | `sin(w*t)**4` | `24*w**4/(s*(s**2 + 4*w**2)*(s**2 + 16*w**2)), Re(s) > 0` |
| 497 | `7c6dd2b6` | `Row` | `cos(w*t)**4` | `3/(8*s) + s/(2*(s**2 + 4*w**2)) + s/(8*(s**2 + 16*w**2)), Re(s) > 0` |
| 498 | `0c485713` | `Row` | `t**2 * sin(w*t)` | `2*w*(3*s**2 - w**2)/(s**2 + w**2)**3, Re(s) > 0` |
| 499 | `1decd644` | `Row` | `t**2 * cos(w*t)` | `2*s*(s**2 - 3*w**2)/(s**2 + w**2)**3, Re(s) > 0` |
| 500 | `c48e6692` | `Row` | `t**3 * sin(w*t)` | `24*w*s*(s**2 - w**2)/(s**2 + w**2)**4, Re(s) > 0` |
| 501 | `67573f29` | `Row` | `t**3 * cos(w*t)` | `6*(s**4 - 6*s**2*w**2 + w**4)/(s**2 + w**2)**4, Re(s) > 0` |
| 502 | `086761dc` | `Row` | `t*sin(w*t)/(2*w)` | `s/(s**2 + w**2)**2, Re(s) > 0` |
| 503 | `91a915ec` | `Row` | `(sin(w*t) + w*t*cos(w*t))/(2*w)` | `s**2/(s**2 + w**2)**2, Re(s) > 0` |
| 504 | `cb62deee` | `Row` | `(cos(a*t) - cos(b*t))/(b**2 - a**2)` | `s/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b)` |
| 505 | `34cb4bb3` | `Row` | `(sin(a*t)/a - sin(b*t)/b)/(b**2 - a**2)` | `1/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b)` |
| 506 | `7a48366c` | `Row` | `1 - cos(w*t)` | `w**2/(s*(s**2 + w**2)), Re(s) > 0` |
| 507 | `f597e2d7` | `Row` | `(1 - cos(w*t))/w**2` | `1/(s*(s**2 + w**2)), Re(s) > 0` |
| 508 | `6d138103` | `Row` | `(w*t - sin(w*t))/w**3` | `1/(s**2*(s**2 + w**2)), Re(s) > 0` |
| 509 | `06a55db9` | `Row` | `sin(w*(t - T)) * H(t - T)` | `w*e**(-T*s)/(s**2 + w**2), Re(s) > 0 (T >= 0)` |
| 510 | `e659a401` | `Row` | `sin(w*t) * H(t - T)` | `e**(-T*s)*(w*cos(w*T) + s*sin(w*T))/(s**2 + w**2), Re(s) > 0 (T >= 0)` |
| 511 | `c9d3a68c` | `Row` | `cos(w*t) * H(t - T)` | `e**(-T*s)*(s*cos(w*T) - w*sin(w*T))/(s**2 + w**2), Re(s) > 0 (T >= 0)` |
| 512 | `9e0e446b` | `Row` | `sin(w*t)/sqrt(t)` | `sqrt(pi)*sqrt(sqrt(s**2 + w**2) - s)/(sqrt(2)*sqrt(s**2 + w**2)), Re(s) > 0` |
| 513 | `e1ca3dbc` | `Row` | `cos(w*t)/sqrt(t)` | `sqrt(pi)*sqrt(sqrt(s**2 + w**2) + s)/(sqrt(2)*sqrt(s**2 + w**2)), Re(s) > 0` |
| 514 | `6d305e59` | `Row` | `sin(a*t)*sin(b*t)/t` | `(1/4)*ln(((s**2 + (a + b)**2)/(s**2 + (a - b)**2))), Re(s) > 0` |
| 515 | `4722a846` | `Row` | `sin(a*t)*cos(b*t)/t` | `(1/2)*(atan((a + b)/s) + atan((a - b)/s)), Re(s) > 0` |
| 516 | `05b03bf6` | `Row` | `sin(w*t)**2/t` | `(1/4)*ln(1 + 4*w**2/s**2), Re(s) > 0` |
| 517 | `bd189c32` | `Row` | `(1 - cos(w*t))/t` | `(1/2)*ln(1 + w**2/s**2), Re(s) > 0` |
| 518 | `cdfdaac0` | `Row` | `sin(w*t)/(w*t)` | `atan(w/s)/w, Re(s) > 0` |
| | | | **Damped oscillations and second-order responses** | |
| 519 | `3596f5f5` | `Row` | `e**(-a*t)*t*sin(w*t)` | `2*w*(s + a)/((s + a)**2 + w**2)**2, Re(s) > -a` |
| 520 | `7229e4ba` | `Row` | `e**(-a*t)*t*cos(w*t)` | `((s + a)**2 - w**2)/((s + a)**2 + w**2)**2, Re(s) > -a` |
| 521 | `c876f7f5` | `Row` | `e**(-a*t)*t**2*sin(w*t)` | `2*w*(3*(s + a)**2 - w**2)/((s + a)**2 + w**2)**3, Re(s) > -a` |
| 522 | `116ee4be` | `Row` | `1 - e**(-a*t)*(cos(w*t) + (a/w)*sin(w*t))` | `(a**2 + w**2)/(s*((s + a)**2 + w**2)), Re(s) > max(0, -a)` |
| 523 | `900fb023` | `Row` | `e**(-a*t)*sin(w*t + phi)` | `((s + a)*sin(phi) + w*cos(phi))/((s + a)**2 + w**2), Re(s) > -a` |
| 524 | `6a05c983` | `Row` | `e**(-zeta*wn*t) * sin(wn*sqrt(1 - zeta**2)*t) * wn/sqrt(1 - zeta**2)` | `wn**2/(s**2 + 2*zeta*wn*s + wn**2), Re(s) > -zeta*wn (0 < zeta < 1)` |
| 525 | `7d58ae74` | `Row` | `1 - e**(-zeta*wn*t)*(cos(wn*sqrt(1 - zeta**2)*t) + zeta/sqrt(1 - zeta**2)*sin(wn*sqrt(1 - zeta**2)*t))` | `wn**2/(s*(s**2 + 2*zeta*wn*s + wn**2)), Re(s) > 0 (0 < zeta < 1; unit-step response of an underdamped 2nd-order system)` |
| 526 | `2c2783ec` | `Row` | `(1 - (1 + wn*t)*e**(-wn*t))` | `wn**2/(s*(s + wn)**2), Re(s) > 0 (critically damped step response)` |
| 527 | `e8f5ac70` | `Row` | `wn**2*t*e**(-wn*t)` | `wn**2/(s + wn)**2, Re(s) > -wn (critically damped impulse response)` |
| 528 | `50f5238d` | `Row` | `wn/sqrt(zeta**2 - 1) * e**(-zeta*wn*t) * sinh(wn*sqrt(zeta**2 - 1)*t)` | `wn**2/(s**2 + 2*zeta*wn*s + wn**2), Re(s) > -zeta*wn + wn*sqrt(zeta**2 - 1) (zeta > 1, overdamped)` |
| | | | **Hyperbolic products and powers** | |
| 529 | `c72b33f1` | `Row` | `sinh(a*t)*sin(w*t)` | `2*a*w*s/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a` |
| 530 | `5699c299` | `Row` | `cosh(a*t)*cos(w*t)` | `s*(s**2 - a**2 + w**2)/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a` |
| 531 | `7f9f5216` | `Row` | `sinh(a*t)*cos(w*t)` | `a*(s**2 - a**2 - w**2)/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a` |
| 532 | `a4e8c242` | `Row` | `cosh(a*t)*sin(w*t)` | `w*(s**2 + a**2 + w**2)/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a` |
| 533 | `9f45f47b` | `Row` | `sin(a*t)*sinh(a*t)` | `2*a**2*s/(s**4 + 4*a**4), Re(s) > a` |
| 534 | `5a9a63ed` | `Row` | `cos(a*t)*cosh(a*t)` | `s**3/(s**4 + 4*a**4), Re(s) > a` |
| 535 | `166f8506` | `Row` | `sin(a*t)*cosh(a*t)` | `a*(s**2 + 2*a**2)/(s**4 + 4*a**4), Re(s) > a` |
| 536 | `ac4420e0` | `Row` | `cos(a*t)*sinh(a*t)` | `a*(s**2 - 2*a**2)/(s**4 + 4*a**4), Re(s) > a` |
| 537 | `bc21d57a` | `Row` | `cosh(a*t)**2` | `(s**2 - 2*a**2)/(s*(s**2 - 4*a**2)), Re(s) > 2*a (a > 0)` |
| 538 | `1cbc4219` | `Row` | `sinh(a*t)**2` | `2*a**2/(s*(s**2 - 4*a**2)), Re(s) > 2*a (a > 0)` |
| 539 | `009145cf` | `Row` | `t*sinh(a*t)` | `2*a*s/(s**2 - a**2)**2, Re(s) > a (a > 0)` |
| 540 | `5a6bdd5a` | `Row` | `t*cosh(a*t)` | `(s**2 + a**2)/(s**2 - a**2)**2, Re(s) > a (a > 0)` |
| 541 | `8faa8a26` | `Row` | `(sinh(a*t) - sin(a*t))/2` | `a**3/(s**4 - a**4), Re(s) > a (a > 0)` |
| 542 | `1dd05b74` | `Row` | `(sinh(a*t) + sin(a*t))/2` | `a*s**2/(s**4 - a**4), Re(s) > a (a > 0)` |
| 543 | `6f09317e` | `Row` | `(cosh(a*t) - cos(a*t))/2` | `a**2*s/(s**4 - a**4), Re(s) > a (a > 0)` |
| 544 | `4e0d10b8` | `Row` | `(cosh(a*t) + cos(a*t))/2` | `s**3/(s**4 - a**4), Re(s) > a (a > 0)` |
| 545 | `64bcf830` | `Row` | `sinh(a*t)/a - t` | `a**2/(s**2*(s**2 - a**2)), Re(s) > a (a > 0)` |
| 546 | `81374fb7` | `Row` | `(cosh(a*t) - 1)/a**2` | `1/(s*(s**2 - a**2)), Re(s) > a (a > 0)` |
| 547 | `92041ddf` | `Row` | `(sinh(a*t) - a*t)/a**3` | `1/(s**2*(s**2 - a**2)), Re(s) > a (a > 0)` |
| | | | **Square-root arguments, exponentials of 1/t, and error functions** | |
| 548 | `8e12119a` | `Row` | `e**(-a/t)/sqrt(t)` | `sqrt(pi/s)*e**(-2*sqrt(a*s)), Re(s) > 0 (a >= 0)` |
| 549 | `e85d9a6a` | `Row` | `e**(-a/t)/t**(3/2)` | `sqrt(pi/a)*e**(-2*sqrt(a*s)), Re(s) > 0 (a > 0)` |
| 550 | `7a52514c` | `Row` | `e**(-a/t)` | `2*sqrt(a/s)*K_1(2*sqrt(a*s)), Re(s) > 0 (a > 0; K_1 modified Bessel)` |
| 551 | `1d436477` | `Row` | `sqrt(t)*e**(-a/t)` | `(sqrt(pi)/(2*s**(3/2)))*(1 + 2*sqrt(a*s))*e**(-2*sqrt(a*s)), Re(s) > 0 (a >= 0)` |
| 552 | `8294adcb` | `Row` | `erf(a*sqrt(t))` | `a/(s*sqrt(s + a**2)), Re(s) > 0 (a > 0)` |
| 553 | `78bd40bc` | `Row` | `erfc(a*sqrt(t))` | `1/s - a/(s*sqrt(s + a**2)), Re(s) > 0 (a > 0)` |
| 554 | `e6321ff3` | `Row` | `erf(a/(2*sqrt(t)))` | `(1 - e**(-a*sqrt(s)))/s, Re(s) > 0 (a >= 0)` |
| 555 | `e1fecc95` | `Row` | `e**(a**2*t)*erfc(a*sqrt(t))` | `1/(sqrt(s)*(sqrt(s) + a)), Re(s) > 0 (a >= 0)` |
| 556 | `2099e410` | `Row` | `e**(a**2*t)*erf(a*sqrt(t))` | `a/(sqrt(s)*(s - a**2)), Re(s) > a**2 (a > 0)` |
| 557 | `d0f98b01` | `Row` | `1/sqrt(pi*t) - a*e**(a**2*t)*erfc(a*sqrt(t))` | `1/(sqrt(s) + a), Re(s) > 0 (a >= 0)` |
| 558 | `4ad60116` | `Row` | `1/sqrt(pi*t) + a*e**(a**2*t)*erf(a*sqrt(t))` | `sqrt(s)/(s - a**2), Re(s) > a**2 (a > 0)` |
| 559 | `d3b99668` | `Row` | `erfc(a/(2*sqrt(t)))` | `e**(-a*sqrt(s))/s, Re(s) > 0 (a >= 0)` |
| 560 | `acfbe737` | `Row` | `2*sqrt(t/pi)*e**(-a**2/(4*t)) - a*erfc(a/(2*sqrt(t)))` | `e**(-a*sqrt(s))/s**(3/2), Re(s) > 0 (a >= 0)` |
| 561 | `3c757fd4` | `Row` | `e**(-a**2/(4*t))/sqrt(pi*t)` | `e**(-a*sqrt(s))/sqrt(s), Re(s) > 0 (a >= 0)` |
| 562 | `acfc4b5d` | `Row` | `e**(-t**2/(4*a))` | `sqrt(pi*a)*e**(a*s**2)*erfc(s*sqrt(a)), all s (a > 0)` |
| 563 | `31970826` | `Row` | `e**(a*t) * erf(sqrt(a*t))` | `sqrt(a)/(sqrt(s)*(s - a)), Re(s) > a (a > 0)` |
| 564 | `fefc7617` | `Row` | `erf(sqrt(a*t))/sqrt(t)` | `2*atan(sqrt(a/s))/sqrt(pi*s), Re(s) > 0 (a > 0)` |
| | | | **Bessel functions of the first and second kind** | |
| 565 | `374f0cd7` | `Row` | `J_0(2*sqrt(a*t))` | `e**(-a/s)/s, Re(s) > 0 (a real)` |
| 566 | `c0330bfc` | `Row` | `I_0(2*sqrt(a*t))` | `e**(a/s)/s, Re(s) > 0 (a real)` |
| 567 | `6f81ab99` | `Row` | `J_0(2*sqrt(a*t))/sqrt(t)` | `sqrt(pi/s)*e**(-a/(2*s))*I_0(a/(2*s)), Re(s) > 0` |
| 568 | `574254a0` | `Row` | `t**(nu/2)*J_nu(2*sqrt(t))` | `s**(-nu - 1)*e**(-1/s), Re(s) > 0 (nu > -1)` |
| 569 | `d424ddc9` | `Row` | `t**(nu/2)*I_nu(2*sqrt(t))` | `s**(-nu - 1)*e**(1/s), Re(s) > 0 (nu > -1)` |
| 570 | `7d9dd009` | `Row` | `J_nu(a*t)` | `a**(-nu)*(sqrt(s**2 + a**2) - s)**nu/sqrt(s**2 + a**2), Re(s) > 0 (nu > -1, a > 0)` |
| 571 | `46e0ec0c` | `Row` | `I_nu(a*t)` | `a**(-nu)*(s - sqrt(s**2 - a**2))**nu/sqrt(s**2 - a**2), Re(s) > a (nu > -1, a > 0)` |
| 572 | `7eb361fe` | `Row` | `t**nu*J_nu(a*t)` | `2**nu*Gamma(nu + 1/2)*a**nu/(sqrt(pi)*(s**2 + a**2)**(nu + 1/2)), Re(s) > 0 (nu > -1/2, a > 0)` |
| 573 | `19b841f7` | `Row` | `t**nu*I_nu(a*t)` | `2**nu*Gamma(nu + 1/2)*a**nu/(sqrt(pi)*(s**2 - a**2)**(nu + 1/2)), Re(s) > a (nu > -1/2, a > 0)` |
| 574 | `546524d0` | `Row` | `t*J_0(a*t)` | `s/(s**2 + a**2)**(3/2), Re(s) > 0 (a > 0)` |
| 575 | `c0940773` | `Row` | `t*I_0(a*t)` | `s/(s**2 - a**2)**(3/2), Re(s) > a (a > 0)` |
| 576 | `6ee2c727` | `Row` | `J_1(a*t)` | `(sqrt(s**2 + a**2) - s)/(a*sqrt(s**2 + a**2)), Re(s) > 0 (a > 0)` |
| 577 | `7a3c30e0` | `Row` | `a*J_1(a*t)` | `1 - s/sqrt(s**2 + a**2), Re(s) > 0 (a > 0)` |
| 578 | `9fedf684` | `Row` | `J_1(a*t)/t` | `(sqrt(s**2 + a**2) - s)/a, Re(s) > 0 (a > 0)` |
| 579 | `d3383652` | `Row` | `J_nu(a*t)/t` | `(sqrt(s**2 + a**2) - s)**nu/(nu*a**nu), Re(s) > 0 (nu > 0, a > 0)` |
| 580 | `d1152d51` | `Row` | `(J_0(a*t) - J_0(b*t))/t` | `ln(((s + sqrt(s**2 + b**2)))/((s + sqrt(s**2 + a**2)))), Re(s) > 0 (a, b > 0)` |
| 581 | `bf1c03e1` | `Row` | `e**(-b*t)*J_0(a*t)` | `1/sqrt((s + b)**2 + a**2), Re(s) > -b (a > 0)` |
| 582 | `023a3d7a` | `Row` | `e**(-b*t)*I_0(a*t)` | `1/sqrt((s + b)**2 - a**2), Re(s) > a - b (a > 0)` |
| 583 | `9fa24ce0` | `Row` | `e**(-b*t)*J_nu(a*t)` | `a**(-nu)*(sqrt((s + b)**2 + a**2) - (s + b))**nu/sqrt((s + b)**2 + a**2), Re(s) > -b (nu > -1, a > 0)` |
| 584 | `f3522bd0` | `Row` | `J_0(a*t)**2` | `(2/(pi*sqrt(s**2 + 4*a**2)))*K(2*a/sqrt(s**2 + 4*a**2)), Re(s) > 0 (K complete elliptic integral of the first kind, modulus convention)` |
| 585 | `72463ad2` | `Row` | `J_0(a*sqrt(t**2 + 2*b*t))` | `e**(b*(s - sqrt(s**2 + a**2)))/sqrt(s**2 + a**2), Re(s) > 0 (a > 0, b >= 0)` |
| 586 | `9d80835b` | `Row` | `integral(0..t) J_0(a*u) du` | `1/(s*sqrt(s**2 + a**2)), Re(s) > 0 (a > 0)` |
| 587 | `e1a2d4ca` | `Row` | `a*t*J_1(a*t)` | `a**2/(s**2 + a**2)**(3/2), Re(s) > 0 (a > 0)` |
| 588 | `9fc50f5f` | `Row` | `K_0(a*t)` | `acosh(s/a)/sqrt(s**2 - a**2), Re(s) > -a (a > 0; principal branch, equals arccos(s/a)/sqrt(a**2 - s**2) for -a < s < a)` |
| | | | **Special functions: Si, Ci, Ei, E1, Dawson, Fresnel-type** | |
| 589 | `62b6c293` | `Row` | `Si(a*t)` | `atan(a/s)/s, Re(s) > 0 (a > 0)` |
| 590 | `f80f74c3` | `Row` | `Ci(a*t)` | `-ln(1 + s**2/a**2)/(2*s), Re(s) > 0 (a > 0)` |
| 591 | `f4e20925` | `Row` | `E1(a*t)` | `ln(1 + s/a)/s, Re(s) > 0 (a > 0; E1(x) = integral(x..inf) e**(-u)/u du)` |
| 592 | `31edbf94` | `Row` | `e**(a*t)*E1(a*t)` | `ln(s/a)/(s - a), Re(s) > 0 (a > 0)` |
| 593 | `1a18bf50` | `Row` | `Ei(-a*t)` | `-ln(1 + s/a)/s, Re(s) > 0 (a > 0)` |
| 594 | `2d98e6d9` | `Row` | `sin(t)/t * e**(-a*t)` | `atan(1/(s + a)), Re(s) > -a` |
| 595 | `d44faaa5` | `Row` | `(1 - e**(-a*t))/t` | `ln(1 + a/s), Re(s) > max(0, -a) (a > -s)` |
| 596 | `492f5bdd` | `Row` | `(e**(-a*t) - e**(-b*t))/t` | `ln((s + b)/(s + a)), Re(s) > -min(a, b)` |
| 597 | `576bc890` | `Row` | `(1 - cosh(a*t))/t` | `(1/2)*ln(1 - a**2/s**2), Re(s) > a (a > 0)` |
| | | | **Orthogonal polynomials** | |
| 598 | `89e0b97b` | `Row` | `L_0(t)` | `1/s, Re(s) > 0` |
| 599 | `46310d76` | `Row` | `L_1(t)` | `(s - 1)/s**2, Re(s) > 0` |
| 600 | `9a35c399` | `Row` | `L_n(t)` | `(s - 1)**n/s**(n + 1), Re(s) > 0 (Laguerre polynomial, n integer >= 0)` |
| 601 | `6b38f402` | `Row` | `L_n(a*t)` | `(s - a)**n/s**(n + 1), Re(s) > 0 (a > 0)` |
| 602 | `59d37195` | `Row` | `e**(-b*t)*L_n(a*t)` | `(s + b - a)**n/(s + b)**(n + 1), Re(s) > -b` |
| | | | **Mittag-Leffler, Prabhakar, and fractional-order kernels** | |
| 603 | `4f381116` | `Row` | `t**(beta - 1)*E_(alpha,beta)(-a*t**alpha)` | `s**(alpha - beta)/(s**alpha + a), Re(s) > a**(1/alpha) (alpha > 0, beta > 0, a > 0; E_(alpha,beta) two-parameter Mittag-Leffler)` |
| 604 | `8e38f2a8` | `Row` | `t**(alpha - 1)*E_(alpha,alpha)(-a*t**alpha)` | `1/(s**alpha + a), Re(s) > a**(1/alpha) (alpha > 0, a > 0)` |
| 605 | `ff1c77fe` | `Row` | `1 - E_(alpha,1)(-a*t**alpha)` | `a/(s*(s**alpha + a)), Re(s) > a**(1/alpha) (alpha > 0, a > 0)` |
| 606 | `dd6b293b` | `Row` | `t**(beta - 1)*E_(alpha,beta)(w*t**alpha)` | `s**(alpha - beta)/(s**alpha - w), Re(s) > abs(w)**(1/alpha) (alpha, beta > 0, w real)` |
| 607 | `69749d50` | `Row` | `t**(beta - 1)*E^gam_(alpha,beta)(w*t**alpha)` | `s**(alpha*gam - beta)/(s**alpha - w)**gam, Re(s) > abs(w)**(1/alpha) (Prabhakar kernel, alpha, beta, gam > 0; E^gam_(alpha,beta)(z) = sum_(k>=0) (gam)_k z**k/(k! Gamma(alpha*k + beta)))` |
| 608 | `85a87141` | `Row` | `t**(nu/2)*J_nu(2*sqrt(a*t))` | `a**(nu/2)*s**(-nu - 1)*e**(-a/s), Re(s) > 0 (nu > -1, a > 0)` |
| 609 | `376ee20c` | `Row` | `t**(nu/2)*I_nu(2*sqrt(a*t))` | `a**(nu/2)*s**(-nu - 1)*e**(a/s), Re(s) > 0 (nu > -1, a > 0)` |
| | | | **Hypergeometric and theta-function transforms** | |
| 610 | `05171b06` | `Row` | `t**(beta - 1)*1F1(alpha; beta; k*t)` | `Gamma(beta)*s**(-beta)*(1 - k/s)**(-alpha), Re(s) > max(0, k) (beta > 0; 1F1 confluent hypergeometric)` |
| 611 | `6cf5efa3` | `Row` | `t**(beta - 1)*0F1(; beta; k*t)` | `Gamma(beta)*s**(-beta)*e**(k/s), Re(s) > 0 (beta > 0; 0F1(;beta;z) = Gamma(beta)*z**((1-beta)/2)*I_(beta-1)(2*sqrt(z)))` |
| 612 | `474e09ef` | `Row` | `t**(gam - 1)*1F1(alpha; beta; k*t)` | `Gamma(gam)*s**(-gam)*2F1(alpha, gam; beta; k/s), Re(s) > max(0, k) (gam > 0; 2F1 Gauss hypergeometric, \|k/s\| < 1)` |
| 613 | `8fbf1285` | `Row` | `sum_(n=-inf..inf) e**(-pi*n**2*t) = theta_3(0; e**(-pi*t))` | `sqrt(pi/s)*coth(sqrt(pi*s)), Re(s) > 0 (Jacobi theta; uses sum_(n in Z) 1/(n**2 + x**2) = pi*coth(pi*x)/x)` |
| 614 | `1bcdaf46` | `Row` | `sum_(n=1..inf) e**(-n**2*t)` | `(pi*coth(pi*sqrt(s))/sqrt(s) - 1/s)/2, Re(s) > -1` |
| | | | **Periodic waves, staircases, and finite pulses** | |
| 615 | `c356e778` | `Row` | `max(sin(w*t), 0) (half-wave rectified sine)` | `w/((s**2 + w**2)*(1 - e**(-pi*s/w))), Re(s) > 0 (w > 0)` |
| 616 | `54fac432` | `Row` | `abs(sin(w*t)) (full-wave rectified sine)` | `w*coth(pi*s/(2*w))/(s**2 + w**2), Re(s) > 0 (w > 0)` |
| 617 | `6879a3d5` | `Row` | `Triangle wave (slope +-1, period 2a, f = t on [0, a], 2*a - t on [a, 2*a])` | `tanh(a*s/2)/s**2, Re(s) > 0 (a > 0)` |
| 618 | `99d82179` | `Row` | `Sawtooth reset ramp f = t mod a` | `1/s**2 - a*e**(-a*s)/(s*(1 - e**(-a*s))), Re(s) > 0 (a > 0)` |
| 619 | `a035c8c5` | `Row` | `Square wave (+1, -1, half-period a) = (-1)**floor(t/a)` | `tanh(a*s/2)/s, Re(s) > 0 (a > 0)` |
| 620 | `7e9e82e0` | `Row` | `Unipolar square wave (1 on [0, a), 0 on [a, 2a), period 2a)` | `1/(s*(1 + e**(-a*s))), Re(s) > 0 (a > 0)` |
| 621 | `9ccd237c` | `Row` | `Pulse train (height 1, width d, period T, 0 < d < T)` | `(1 - e**(-b*s))/(s*(1 - e**(-T*s))), Re(s) > 0 (here d = b = 0.7, T = 1.5)` |
| 622 | `ef744d27` | `Row` | `Staircase floor(t/a)` | `1/(s*(e**(a*s) - 1)), Re(s) > 0 (a > 0)` |
| 623 | `16225842` | `Row` | `Staircase ceil(t/a)` | `1/(s*(1 - e**(-a*s))), Re(s) > 0 (a > 0)` |
| 624 | `bf5bb748` | `Row` | `sum_(n=0..inf) b**n * H(t - n)` | `1/(s*(1 - b*e**(-s))), Re(s) > max(0, ln(abs(b))) (geometric staircase)` |
| 625 | `c228e708` | `Row` | `Gate sine (sin(w*t) on [0, pi/w], 0 elsewhere)` | `w*(1 + e**(-pi*s/w))/(s**2 + w**2), all s (w > 0)` |
| 626 | `8fcee0b3` | `Row` | `Triangular pulse (t on [0, a], 2*a - t on [a, 2*a], 0 after)` | `(1 - e**(-a*s))**2/s**2, all s (a > 0)` |
| 627 | `bb8c06c5` | `Row` | `Saturating ramp min(t, a)` | `(1 - e**(-a*s))/s**2, Re(s) > 0 (a > 0)` |
| 628 | `4c03e098` | `Row` | `Falling ramp pulse (1 - t/a on [0, a], 0 after)` | `1/s - (1 - e**(-a*s))/(a*s**2), all s (a > 0)` |
| 629 | `4f3adfad` | `Row` | `Rising ramp pulse (t/a on [0, a], 0 after)` | `(1 - e**(-a*s))/(a*s**2) - e**(-a*s)/s, all s (a > 0)` |
| 630 | `5eb48d65` | `Row` | `Exponential pulse e**(-b*t) on [0, T]` | `(1 - e**(-(s + b)*T))/(s + b), all s (s != -b; T > 0)` |
| 631 | `1cc917ef` | `Row` | `Raised-cosine pulse (1 - cos(2*pi*t/T))/2 on [0, T]` | `(2*pi**2/T**2)*(1 - e**(-s*T))/(s*(s**2 + 4*pi**2/T**2)), all s (T > 0)` |
| | | | **Logarithms, reciprocals, and rational-in-t functions** | |
| 632 | `70d6ffc2` | `Row` | `t**p*ln(t)` | `Gamma(p + 1)*(psi(p + 1) - ln(s))/s**(p + 1), Re(s) > 0 (p > -1; psi digamma)` |
| 633 | `02b0670e` | `Row` | `t**(-1/2)*ln(t)` | `-sqrt(pi/s)*(gamma_E + 2*ln(2) + ln(s)), Re(s) > 0` |
| 634 | `f99d0be4` | `Row` | `e**(-a*t)*ln(t)` | `-(gamma_E + ln(s + a))/(s + a), Re(s) > -a` |
| 635 | `8d83613c` | `Row` | `t*ln(t)` | `(1 - gamma_E - ln(s))/s**2, Re(s) > 0` |
| 636 | `222b49d1` | `Row` | `ln(a*t)` | `-(gamma_E + ln(s/a))/s, Re(s) > 0 (a > 0)` |
| 637 | `90f83928` | `Row` | `1/(t + a)` | `e**(a*s)*E1(a*s), Re(s) > 0 (a > 0)` |
| 638 | `d22094e2` | `Row` | `1/(t + a)**2` | `1/a - s*e**(a*s)*E1(a*s), Re(s) > 0 (a > 0)` |
| 639 | `cd91d502` | `Row` | `1/sqrt(t + a)` | `sqrt(pi/s)*e**(a*s)*erfc(sqrt(a*s)), Re(s) > 0 (a > 0)` |
| 640 | `6a1974d0` | `Row` | `1/(t**2 + a**2)` | `(Ci(a*s)*sin(a*s) - si(a*s)*cos(a*s))/a, Re(s) > 0 (a > 0; si(x) = Si(x) - pi/2)` |
| 641 | `337c1fd3` | `Row` | `t/(t**2 + a**2)` | `-Ci(a*s)*cos(a*s) - si(a*s)*sin(a*s), Re(s) > 0 (a > 0; si(x) = Si(x) - pi/2)` |
| 642 | `bf4a7416` | `Row` | `ln(t**2 + a**2)` | `(2/s)*(ln(a) - cos(a*s)*Ci(a*s) - sin(a*s)*si(a*s)), Re(s) > 0 (a > 0; si(x) = Si(x) - pi/2)` |
| 643 | `471638d9` | `Row` | `1/(1 + e**t)` | `(psi((s + 2)/2) - psi((s + 1)/2))/2, Re(s) > -1` |
| 644 | `8b2c30e1` | `Row` | `1/(1 + e**(-t))` | `(psi((s + 1)/2) - psi(s/2))/2, Re(s) > 0` |
| 645 | `2c752136` | `Row` | `t/(e**t - 1)` | `psi_1(s + 1), Re(s) > -1 (psi1 = trigamma function)` |
| | | | **Square-root arguments (continued)** | |
| 646 | `097d2fc4` | `Row` | `cosh(2*sqrt(a*t))/sqrt(pi*t)` | `e**(a/s)/sqrt(s), Re(s) > 0 (a > 0)` |
| 647 | `83b9fc44` | `Row` | `cos(2*sqrt(a*t))/sqrt(pi*t)` | `e**(-a/s)/sqrt(s), Re(s) > 0 (a > 0)` |
| 648 | `ebfb6d4e` | `Row` | `sinh(2*sqrt(a*t))/sqrt(pi*a)` | `e**(a/s)/s**(3/2), Re(s) > 0 (a > 0)` |
| 649 | `bc48c3b2` | `Row` | `sinh(a*sqrt(t))` | `sqrt(pi)*a*e**(a**2/(4*s))/(2*s**(3/2)), Re(s) > 0 (a real)` |
| 650 | `7db3cdac` | `Row` | `e**(-a*sqrt(t))` | `1/s - a*sqrt(pi)*e**(a**2/(4*s))*erfc(a/(2*sqrt(s)))/(2*s**(3/2)), Re(s) > 0 (a >= 0)` |
| 651 | `3095e575` | `Row` | `J_0(a*sqrt(t))` | `e**(-a**2/(4*s))/s, Re(s) > 0 (a real)` |
| 652 | `7cb9136e` | `Row` | `I_0(a*sqrt(t))` | `e**(a**2/(4*s))/s, Re(s) > 0 (a real)` |
| 653 | `f01cb837` | `Row` | `t*e**(-a*t**2)` | `1/(2*a) - (s/(4*a))*sqrt(pi/a)*e**(s**2/(4*a))*erfc(s/(2*sqrt(a))), all s (a > 0)` |
| | | | **Probability densities and Laplace-Stieltjes transforms (E[e**(-s*X)] = integral f_X(t) e**(-s*t) dt)** | |
| 654 | `5b9113ce` | `Row` | `Erlang(k, lam) PDF lam**k*t**(k-1)*e**(-lam*t)/(k-1)!` | `(lam/(s + lam))**k, Re(s) > -lam (k integer >= 1)` |
| 655 | `bf4df4d2` | `Row` | `Hypoexponential (two stages, rates a != b) PDF a*b*(e**(-a*t) - e**(-b*t))/(b - a)` | `a*b/((s + a)*(s + b)), Re(s) > -min(a, b)` |
| 656 | `a5f9e1f1` | `Row` | `Hyperexponential (two phases) PDF q*a*e**(-a*t) + (1 - q)*b*e**(-b*t)` | `q*a/(s + a) + (1 - q)*b/(s + b), Re(s) > -min(a, b) (0 <= q <= 1)` |
| 657 | `86ea288d` | `Row` | `Chi-square(k) PDF t**(k/2 - 1)*e**(-t/2)/(2**(k/2)*Gamma(k/2))` | `(1 + 2*s)**(-k/2), Re(s) > -1/2 (k > 0)` |
| 658 | `6ca39bd1` | `Row` | `Inverse Gaussian(mu, lam) PDF sqrt(lam/(2*pi*t**3))*e**(-lam*(t - mu)**2/(2*mu**2*t))` | `e**((lam/mu)*(1 - sqrt(1 + 2*mu**2*s/lam))), Re(s) > -lam/(2*mu**2) (mu, lam > 0)` |
| 659 | `91a14108` | `Row` | `Levy(c) PDF sqrt(c/(2*pi))*t**(-3/2)*e**(-c/(2*t))` | `e**(-sqrt(2*c*s)), Re(s) >= 0 (c > 0; stable law of index 1/2)` |
| 660 | `4fa35fd2` | `Row` | `Beta(alpha, beta) PDF t**(alpha - 1)*(1 - t)**(beta - 1)/B(alpha, beta) on (0, 1)` | `1F1(alpha; alpha + beta; -s), all s` |
| 661 | `68232e3b` | `Row` | `M/M/1 busy period density (arrival lam, service mu) e**(-(lam + mu)*t)*I_1(2*sqrt(lam*mu)*t)/(t*sqrt(lam/mu))` | `(s + lam + mu - sqrt((s + lam + mu)**2 - 4*lam*mu))/(2*lam), Re(s) > -(sqrt(lam) - sqrt(mu))**2 (busy-period LST B(s); checked numerically with lam = 0.7, mu = 1.3)` |
| 662 | `732edd89` | `Row` | `M/M/1 sojourn-time density (mu - lam)*e**(-(mu - lam)*t)` | `(mu - lam)/(s + mu - lam), Re(s) > -(mu - lam) (lam < mu; checked with mu = 1.3, lam = 0.7)` |
| 663 | `6766c072` | `Row` | `Shifted exponential PDF lam*e**(-lam*(t - d))*H(t - d)` | `lam*e**(-d*s)/(s + lam), Re(s) > -lam (shift d >= 0; checked with d = 0.9)` |
| 664 | `5194047e` | `Row` | `Gamma(2, 1/b) PDF t*e**(-t/b)/b**2` | `1/(1 + b*s)**2, Re(s) > -1/b` |
| 665 | `defba4f8` | `Row` | `Mixture of Erlang-1 and Erlang-2 (weights q, 1 - q, rate lam)` | `q*lam/(s + lam) + (1 - q)*lam**2/(s + lam)**2, Re(s) > -lam` |
| 666 | `dd79868f` | `Row` | `Uniform(0, 1) PDF` | `(1 - e**(-s))/s, all s` |
| 667 | `5878c47f` | `Row` | `Triangular(0, c, 2c) PDF` | `((1 - e**(-c*s))/(c*s))**2, all s (c > 0; equals the LST of the sum of two independent Uniform(0, c))` |
| | | | **Additional inversions of special-function and hyperbolic-type transforms** | |
| 668 | `a1100c97` | `Row` | `I_nu(a*t)/t` | `(s - sqrt(s**2 - a**2))**nu/(nu*a**nu), Re(s) > a (nu > 0, a > 0)` |
| 669 | `b990590b` | `Row` | `a*J_1(a*t)/t` | `sqrt(s**2 + a**2) - s, Re(s) > 0 (a > 0)` |
| 670 | `7fb6f715` | `Row` | `Ein(a*t) = gamma_E + ln(a*t) + E1(a*t)` | `ln(1 + a/s)/s, Re(s) > 0 (a > 0; Ein(x) = integral(0..x) (1 - e**(-u))/u du)` |
| 671 | `70c8551f` | `Row` | `2*(cos(b*t) - cos(a*t))/t` | `ln((s**2 + a**2)/(s**2 + b**2)), Re(s) > 0 (a, b real)` |
| 672 | `76c5c452` | `Row` | `2*floor((t/a + 1)/2)` | `1/(s*sinh(a*s)), Re(s) > 0 (a > 0; 1/sinh(a*s) = 2*sum_(n>=0) e**(-(2*n+1)*a*s))` |
| 673 | `dfc0f48e` | `Row` | `2*(floor((t/a + 1)/2) % 2)` | `1/(s*cosh(a*s)), Re(s) > 0 (a > 0; equals 2 on (a, 3*a), 0 on (3*a, 5*a), 2 on (5*a, 7*a), ...)` |
| 674 | `4c967aae` | `Row` | `e**(a*b + b**2*t)*erfc(a/(2*sqrt(t)) + b*sqrt(t))` | `e**(-a*sqrt(s))/(sqrt(s)*(sqrt(s) + b)), Re(s) > 0 (a >= 0, b >= 0)` |
| 675 | `19dccd50` | `Row` | `e**(-a**2/(4*t))/sqrt(pi*t) - b*e**(a*b + b**2*t)*erfc(a/(2*sqrt(t)) + b*sqrt(t))` | `e**(-a*sqrt(s))/(sqrt(s) + b), Re(s) > 0 (a >= 0, b >= 0)` |
| 676 | `b5785c68` | `Row` | `t**(mu + nu - 1)*e**(-a*t)*1F1(nu; mu + nu; (a - b)*t)/Gamma(mu + nu)` | `(s + a)**(-mu)*(s + b)**(-nu), Re(s) > -min(a, b) (mu, nu > 0)` |
| 677 | `01a1e03f` | `Row` | `e**(-(a + b)*t/2)*I_0((a - b)*t/2)` | `1/sqrt((s + a)*(s + b)), Re(s) > -min(a, b)` |
| | | | **Partial fractions with distinct real poles** | |
| 678 | `bcb91dc7` | `Row` | `((c - a)*e**(-a*t) - (c - b)*e**(-b*t))/(b - a)` | `(s + c)/((s + a)*(s + b)), Re(s) > -min(a, b) (a != b)` |
| 679 | `42abe18d` | `Row` | `-a*e**(-a*t)/((b - a)*(c - a)) - b*e**(-b*t)/((a - b)*(c - b)) - c*e**(-c*t)/((a - c)*(b - c))` | `s/((s + a)*(s + b)*(s + c)), Re(s) > -min(a, b, c) (a, b, c distinct)` |
| 680 | `2bcf2022` | `Row` | `a**2*e**(-a*t)/((b - a)*(c - a)) + b**2*e**(-b*t)/((a - b)*(c - b)) + c**2*e**(-c*t)/((a - c)*(b - c))` | `s**2/((s + a)*(s + b)*(s + c)), Re(s) > -min(a, b, c) (a, b, c distinct)` |
| 681 | `8bb99a01` | `Row` | `1/(a*b) + e**(-a*t)/(a*(a - b)) + e**(-b*t)/(b*(b - a))` | `1/(s*(s + a)*(s + b)), Re(s) > max(0, -a, -b) (a != b, a, b != 0)` |
| 682 | `7e84c400` | `Row` | `1/(a*b*c) - e**(-a*t)/(a*(b - a)*(c - a)) - e**(-b*t)/(b*(a - b)*(c - b)) - e**(-c*t)/(c*(a - c)*(b - c))` | `1/(s*(s + a)*(s + b)*(s + c)), Re(s) > 0 (a, b, c distinct and positive)` |
| | | | **Partial fractions with repeated real poles** | |
| 683 | `92e3b2ce` | `Row` | `e**(-b*t)/(b - a)**2 + e**(-a*t)*(t/(b - a) - 1/(b - a)**2)` | `1/((s + a)**2*(s + b)), Re(s) > -min(a, b) (a != b)` |
| 684 | `b2a06f78` | `Row` | `e**(-a*t)*((1 - a*t)/(b - a) + a/(b - a)**2) - b*e**(-b*t)/(a - b)**2` | `s/((s + a)**2*(s + b)), Re(s) > -min(a, b) (a != b)` |
| 685 | `d7c43028` | `Row` | `(a**2*t**2/2 - a*t + 1 - e**(-a*t))/a**3` | `1/(s**3*(s + a)), Re(s) > max(0, -a)` |
| 686 | `dee7f5db` | `Row` | `(1 - e**(-a*t)*(1 + a*t + (a*t)**2/2))/a**3` | `1/(s*(s + a)**3), Re(s) > max(0, -a)` |
| 687 | `f4505b4d` | `Row` | `e**(-a*t)*(1 - 2*a*t + (a*t)**2/2)` | `s**2/(s + a)**3, Re(s) > -a` |
| 688 | `914cddd9` | `Row` | `e**(-a*t)*(t - a*t**2/2)` | `s/(s + a)**3, Re(s) > -a` |
| 689 | `898ad5db` | `Row` | `t**3*e**(-a*t)/6` | `1/(s + a)**4, Re(s) > -a` |
| | | | **Partial fractions with irreducible quadratic factors** | |
| 690 | `dc749918` | `Row` | `e**(-p*t)*sin(sqrt(q - p**2)*t)/sqrt(q - p**2)` | `1/(s**2 + 2*p*s + q), Re(s) > -p (q > p**2; poles -p +- i*sqrt(q - p**2))` |
| 691 | `c88bd5d4` | `Row` | `e**(-p*t)*sinh(sqrt(p**2 - q)*t)/sqrt(p**2 - q)` | `1/(s**2 + 2*p*s + q), Re(s) > -p + sqrt(p**2 - q) (p**2 > q, two real poles)` |
| 692 | `8cb73560` | `Row` | `t*e**(-p*t)` | `1/(s**2 + 2*p*s + p**2), Re(s) > -p (p**2 = q, double real pole)` |
| 693 | `0bb9764f` | `Row` | `e**(-p*t)*(2*cos(sqrt(q - p**2)*t) + ((3 - 2*p)/sqrt(q - p**2))*sin(sqrt(q - p**2)*t))` | `(2*s + 3)/(s**2 + 2*p*s + q), Re(s) > -p (A*s + B form with A = 2, B = 3; q > p**2)` |
| 694 | `e88770d6` | `Row` | `(e**(-a*t) - cos(w*t) + (a/w)*sin(w*t))/(a**2 + w**2)` | `1/((s + a)*(s**2 + w**2)), Re(s) > max(0, -a)` |
| 695 | `d4088750` | `Row` | `(-a*e**(-a*t) + a*cos(w*t) + w*sin(w*t))/(a**2 + w**2)` | `s/((s + a)*(s**2 + w**2)), Re(s) > max(0, -a)` |
| 696 | `4a1835a9` | `Row` | `(a*sin(a*t) - b*sin(b*t))/(a**2 - b**2)` | `s**2/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b)` |
| 697 | `34cb4bb3` | `Row` | `(sin(a*t)/a - sin(b*t)/b)/(b**2 - a**2)` | `1/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b, a, b > 0)` |
| 698 | `f597e2d7` | `Row` | `(1 - cos(w*t))/w**2` | `1/(s*(s**2 + w**2)), Re(s) > 0` |
| 699 | `113ffcef` | `Row` | `(sin(w*t) - w*t*cos(w*t))/(2*w**3)` | `1/(s**2 + w**2)**2, Re(s) > 0` |
| 700 | `7e4a85e5` | `Row` | `(3*sin(w*t) - 3*w*t*cos(w*t) - w**2*t**2*sin(w*t))/(8*w**5)` | `1/(s**2 + w**2)**3, Re(s) > 0` |
| | | | **Rational functions with exponential delays** | |
| 701 | `05d2606f` | `Row` | `e**(-a*(t - T))*H(t - T)` | `e**(-T*s)/(s + a), Re(s) > -a (T >= 0)` |
| 702 | `bbea1290` | `Row` | `(1 - e**(-a*(t - T)))/a*H(t - T)` | `e**(-T*s)/(s*(s + a)), Re(s) > max(0, -a) (T >= 0)` |
| 703 | `4539de9f` | `Row` | `sin(w*(t - T))/w*H(t - T)` | `e**(-T*s)/(s**2 + w**2), Re(s) > 0 (T >= 0)` |
| 704 | `29883e83` | `Row` | `sum_(n=0..floor(t/T)) 1 = floor(t/T) + 1` | `1/(s*(1 - e**(-s*T))), Re(s) > 0 (T > 0; staircase)` |
| 705 | `a0655057` | `Row` | `sum_(n=0..floor(t/T)) e**(-a*(t - n*T))` | `1/((s + a)*(1 - e**(-s*T))), Re(s) > 0 (T > 0)` |
| 706 | `46edd05e` | `Row` | `sum_(k=0..floor(t/a)) (-b)**k*(t - k*a)**k/k!` | `1/(s + b*e**(-a*s)), Re(s) > s_0 where s_0 is the largest real part of the roots of s + b*e**(-a*s) = 0 (delay-differential resolvent)` |
| 707 | `1f991160` | `Row` | `sum_(k=0..floor(t)) (t - k)**k*e**(-(t - k))/k!` | `1/(s + 1 - e**(-s)), Re(s) > 0 (resolvent of y' + y = y(t - 1))` |
| 708 | `d4b08418` | `Row` | `J_0(a*(t - T))*H(t - T)` | `e**(-T*s)/sqrt(s**2 + a**2), Re(s) > 0 (T >= 0)` |
| | | | **Branch-cut and fractional-power functions** | |
| 709 | `5b99ad8a` | `Row` | `e**(-a*t)/sqrt(pi*t)` | `1/sqrt(s + a), Re(s) > -a` |
| 710 | `ab8ae4b5` | `Row` | `e**(-a*t/2)*I_0(a*t/2)` | `1/sqrt(s*(s + a)), Re(s) > 0 (a > 0)` |
| 711 | `7074a385` | `Row` | `(e**(-b*t) - e**(-a*t))/(2*sqrt(pi)*t**(3/2))` | `sqrt(s + a) - sqrt(s + b), Re(s) > -min(a, b)` |
| 712 | `faabb393` | `Row` | `sqrt(a/t)*J_1(2*sqrt(a*t))` | `1 - e**(-a/s), Re(s) > 0 (a > 0; so L**(-1){e**(-a/s)} = delta(t) - sqrt(a/t)*J_1(2*sqrt(a*t)))` |
| 713 | `104e1b77` | `Row` | `t**p*E_(1,p + 1)(a*t)` | `s**(-p)/(s - a), Re(s) > max(0, a) (p > -1; E_(1,p+1) Mittag-Leffler)` |
| 714 | `078e4c11` | `Row` | `t*J_1(a*t)/a` | `1/(s**2 + a**2)**(3/2), Re(s) > 0 (a > 0)` |
| | | | **System responses (time-domain inverses of standard transfer functions)** | |
| 715 | `74cf6231` | `Row` | `1 - e**(-t/tau)` | `1/(s*(tau*s + 1)), Re(s) > 0 (tau > 0; first-order step response)` |
| 716 | `58daceaf` | `Row` | `t - tau*(1 - e**(-t/tau))` | `1/(s**2*(tau*s + 1)), Re(s) > 0 (tau > 0; first-order ramp response)` |
| 717 | `e7e38f82` | `Row` | `e**(-t/tau)/tau` | `1/(tau*s + 1), Re(s) > -1/tau (tau > 0; first-order impulse response)` |
| 718 | `86d472b8` | `Row` | `t**(n - 1)*e**(-t/tau)/((n - 1)!*tau**n)` | `1/(tau*s + 1)**n, Re(s) > -1/tau (n identical lags in series, n integer >= 1)` |
| 719 | `51fc7a66` | `Row` | `1 - (tau*e**(-t/tau) - 0.4*e**(-t/0.4))/(tau - 0.4)` | `1/(s*(tau*s + 1)*(0.4*s + 1)), Re(s) > 0 (two distinct lags, tau != 0.4; step response)` |
| 720 | `6d59a58f` | `Row` | `1 + (a - 1)*e**(-t/T)` | `(1 + a*T*s)/(s*(1 + T*s)), Re(s) > 0 (lead or lag compensator step response; initial value a, final value 1)` |
| 721 | `5dfd8473` | `Row` | `1 - 2*e**(-t/T)` | `(1 - T*s)/(s*(1 + T*s)), Re(s) > 0 (non-minimum-phase step response: starts at -1, ends at +1)` |
| 722 | `242ad7cb` | `Row` | `1 - 2*e**(-2*t/T)` | `(1 - T*s/2)/(s*(1 + T*s/2)), Re(s) > 0 (step response of the first-order Pade approximation of a delay T; undershoot -1 at t = 0+)` |
| 723 | `f22c950c` | `Row` | `e**(-zeta*wn*t)*(cos(wn*sqrt(1 - zeta**2)*t) - zeta/sqrt(1 - zeta**2)*sin(wn*sqrt(1 - zeta**2)*t))` | `s/(s**2 + 2*zeta*wn*s + wn**2), Re(s) > -zeta*wn (0 < zeta < 1; band-pass numerator s)` |
| 724 | `5e696dcd` | `Row` | `(w*e**(-a*t) - w*cos(w*t) + a*sin(w*t))/(a**2 + w**2)` | `w/((s + a)*(s**2 + w**2)), Re(s) > max(0, -a) (first-order system driven by sin(w*t): transient e**(-a*t) plus steady state)` |
| 725 | `af37664d` | `Row` | `K*(1 - e**(-t/tau))` | `K/(s*(tau*s + 1)), Re(s) > 0 (DC-motor speed step response with gain K)` |


### Part P07 — LAPLACE FOUNDATIONS, EXISTENCE, UNIQUENESS, AND TAUBERIAN THEORY  (leaves 726..826)


#### P07.C01 Definitions, Convergence, and Analyticity  (leaves 726..786, 61 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 726 | `79172f72` | `Rule` | `One-Sided Laplace Definition` | `L{f}(s) = integral(0-..inf) f(t)*e**(-s*t) dt = lim_(R->inf) integral(0-..R) f(t)*e**(-s*t) dt, s = sigma + i*w (lower limit 0- keeps impulses at the origin)` |
| 727 | `29a91610` | `Rule` | `Two-Sided Laplace Definition` | `B{f}(s) = integral(-inf..inf) f(t)*e**(-s*t) dt = L{f(t)*H(t)}(s) + L{f(-t)*H(t)}(-s), defined only on a vertical strip sigma_1 < Re(s) < sigma_2 (the strip may be empty)` |
| 728 | `126d787a` | `Rule` | `Abscissa Of Convergence` | `sigma_c = inf{Re(s): integral(0..inf) f(t)*e**(-s*t) dt converges}; the integral converges for Re(s) > sigma_c and diverges for Re(s) < sigma_c (behaviour on the line Re(s) = sigma_c varies)` |
| 729 | `38084a31` | `Rule` | `Abscissa Of Absolute Convergence` | `sigma_a = inf{Re(s): integral(0..inf) abs(f(t))*e**(-Re(s)*t) dt < inf}; always sigma_c <= sigma_a` |
| 730 | `e658f458` | `Rule` | `Nonnegative Functions` | `if f(t) >= 0 then sigma_c = sigma_a and F(sigma) is real, positive, decreasing and convex for real sigma > sigma_c` |
| 731 | `f66e624c` | `Rule` | `Landau Pringsheim Theorem` | `if f(t) >= 0 and sigma_c is finite then s = sigma_c is a singular point of F(s) (F cannot be continued analytically to a neighbourhood of sigma_c)` |
| 732 | `085bacfe` | `Rule` | `Existence Theorem: f piecewise continuous on every [0, R] with abs(f(t)) <= M*e**(sigma_0*t) for t >= T` | `L{f}(s) exists (absolutely) for Re(s) > sigma_0` |
| 733 | `5fc798c1` | `Rule` | `Exponential Order Definition` | `f is of exponential order sigma_0 if limsup_(t->inf) ln(abs(f(t)))/t = sigma_0 (inf of admissible growth rates); then sigma_a <= sigma_0` |
| 734 | `4cdbce50` | `Rule` | `Sufficient But Not Necessary` | `exponential order is sufficient not necessary: f(t) = 2*t*e**(t**2)*cos(e**(t**2)) = d/dt sin(e**(t**2)) is not of exponential order, yet L{f}(s) = s*L{sin(e**(t**2))}(s) - sin(1) exists for Re(s) > 0` |
| 735 | `591f7d9a` | `Rule` | `Non-Existence Examples` | `e**(t**2), e**(e**t) and 1/t have no Laplace transform (divergent for every real s, or non-integrable at t = 0); t**(-1/2) and ln(t) do have one` |
| 736 | `c5c26ffa` | `Rule` | `Analyticity` | `F(s) is holomorphic in the open half-plane Re(s) > sigma_c and F^(n)(s) = integral(0..inf) (-t)**n * f(t) * e**(-s*t) dt for Re(s) > sigma_c` |
| 737 | `e17d55b6` | `Rule` | `Decay At Infinity: if f is locally integrable and the integral converges absolutely at some s_0 then F(s)` | `0 as Re(s) -> +inf uniformly in Im(s) (fails for f = delta(t), where F = 1)` |
| 738 | `d21de9ed` | `Rule` | `Boundedness On Vertical Lines` | `for Re(s) = sigma > sigma_a, abs(F(sigma + i*w)) <= integral(0..inf) abs(f(t))*e**(-sigma*t) dt = F_abs(sigma)` |
| 739 | `161c9656` | `Rule` | `Riemann Lebesgue For Laplace: if integral(0..inf) abs(f(t))*e**(-sigma*t) dt < inf then F(sigma + i*w)` | `0 as abs(w) -> inf (no decay in w if f has a delta component)` |
| 740 | `efdb415a` | `Rule` | `Uniqueness Theorem (Lerch)` | `if f, g are locally integrable of exponential order and L{f}(s_n) = L{g}(s_n) at s_n = s_0 + n*h (n = 0, 1, 2, ..., h > 0) then f = g almost everywhere on [0, inf); if f, g are continuous, f = g everywhere` |
| 741 | `97e65d97` | `Rule` | `Identity Theorem For Transforms: F holomorphic on Re(s) > sigma_c; F = G on a set with an accumulation point in the half-plane` | `F = G on the half-plane, so values on any real interval determine the transform` |
| 742 | `063855cd` | `Rule` | `Null Functions` | `f = g almost everywhere (e.g. differing at countably many points) gives the same Laplace transform; uniqueness is only modulo null functions` |
| 743 | `29e367b2` | `Rule` | `Real Line Determination` | `knowing L{f}(s) for all real s > sigma_0 determines f (a.e.) because F extends holomorphically to Re(s) > sigma_0 and Bromwich inversion applies` |
| 744 | `d798a402` | `Rule` | `Initial Value Theorem Conditions` | `if f is continuous at 0+ with f(0+) finite and f' has a Laplace transform then f(0+) = lim_(s->inf, s real) s*F(s); if f contains delta(t) the limit is infinite` |
| 745 | `70f4138c` | `Rule` | `Initial Value Of Derivative` | `f'(0+) = lim_(s->inf) s*(s*F(s) - f(0+)) provided f' is of exponential order and f'(0+) exists` |
| 746 | `cf6a6859` | `Rule` | `Initial Value Singular Behaviour: if f(t) ~ c*t**p as t` | `0+ (p > -1) then F(s) ~ c*Gamma(p + 1)/s**(p+1) as s -> +inf (Watson/Abelian form of the initial value theorem)` |
| 747 | `8fbcd7ae` | `Rule` | `Final Value Theorem Conditions` | `if s*F(s) is analytic on Re(s) >= 0 (all poles of F in the open left half-plane except at most a simple pole at s = 0) then lim_(t->inf) f(t) = lim_(s->0+) s*F(s)` |
| 748 | `eebe3459` | `Rule` | `Final Value Failure Imaginary Poles: f(t) = sin(t) has s*F(s) = s/(s**2 + 1)` | `0 as s -> 0 but sin(t) has no limit as t -> inf (poles on the imaginary axis violate the hypothesis)` |
| 749 | `d8a0f08a` | `Rule` | `Final Value Failure Right Poles: f(t) = e**t has s*F(s) = s/(s - 1)` | `0 as s -> 0+ yet f(t) -> inf (pole in the right half-plane)` |
| 750 | `505172e8` | `Rule` | `Abelian Final Value` | `if lim_(t->inf) f(t) = L exists then lim_(s->0+) s*F(s) = L (Abelian direction; the converse needs a Tauberian condition)` |
| 751 | `b5d0cadf` | `Rule` | `Cesaro Mean Version: if (1/T)*integral(0..T) f(t) dt` | `L as T -> inf then s*F(s) -> L as s -> 0+ (Abelian theorem for mean values)` |
| 752 | `dd9581c8` | `Rule` | `Value At Zero Of Integral` | `lim_(s->0+) F(s) = integral(0..inf) f(t) dt whenever the improper integral converges (Abel's theorem for Laplace integrals)` |
| 753 | `bdbc97a6` | `Rule` | `Moments From Transform` | `integral(0..inf) t**n * f(t) dt = (-1)**n * F^(n)(0) when the moment exists and F is n times differentiable at 0 from the right` |
| 754 | `a69269f2` | `Rule` | `Bilateral ROC Is A Strip` | `the region of convergence of B{f} is a vertical strip (possibly a half-plane, the whole plane, or empty) and contains no singularity of B{f}` |
| 755 | `685b7e71` | `Rule` | `Bilateral Right-Sided Signal: f(t) = 0 for t < t_0` | `ROC is a right half-plane Re(s) > sigma_1 (or empty)` |
| 756 | `db8b2d38` | `Rule` | `Bilateral Left-Sided Signal: f(t) = 0 for t > t_0` | `ROC is a left half-plane Re(s) < sigma_2 (or empty)` |
| 757 | `b5219694` | `Rule` | `Bilateral Finite Duration: f supported on [t_1, t_2] and integrable` | `B{f}(s) is entire (ROC = whole plane)` |
| 758 | `32c03864` | `Rule` | `Bilateral Needs ROC` | `the pair (B{f}(s), ROC) determines f: e**(-t)*H(t) and -e**(-t)*H(-t) both have B = 1/(s + 1), with ROC Re(s) > -1 and Re(s) < -1 respectively` |
| 759 | `42cb399b` | `Rule` | `Bilateral Strip Example` | `B{e**(-abs(t))}(s) = 1/(1 + s) + 1/(1 - s) = 2/(1 - s**2) for -1 < Re(s) < 1 (right-sided part needs Re(s) > -1, left-sided part needs Re(s) < 1)` |
| 760 | `96301e9f` | `Rule` | `Stable Causal Systems` | `for a causal f with sigma_a < 0 the Fourier transform equals F(i*w); if sigma_a = 0 only a generalised (distributional) Fourier transform exists, e.g. F{H(t)}(w) = pi*delta(w) + 1/(i*w) while L{H}(s) = 1/s` |
| 761 | `9f26060a` | `Rule` | `Laplace To Fourier Rule` | `F{f}(w) = L{f}(s = i*w) exactly when f is causal, absolutely integrable (sigma_a < 0); otherwise one takes the boundary value lim_(sigma->0+) L{f}(sigma + i*w) in the sense of distributions` |
| 762 | `111cf4d6` | `Rule` | `Mellin Via Bilateral Laplace` | `M{f}(z) = integral(0..inf) t**(z-1) f(t) dt = B{f(e**(-x))}(z)` |
| 763 | `3ee66ce1` | `Rule` | `Laplace Of Composition With Exponential` | `L{f(e**(-t))}(s) = integral(0..1) u**(s-1) f(u) du, the Mellin transform restricted to (0, 1)` |
| 764 | `70211f2e` | `Rule` | `Mellin Transform Of A Laplace Transform` | `integral(0..inf) s**(z-1) F(s) ds = Gamma(z) * integral(0..inf) t**(-z) f(t) dt = Gamma(z) * M{f}(1 - z), 0 < Re(z) < 1 (when both integrals converge)` |
| 765 | `1e58c42a` | `Rule` | `Parseval Goldstein` | `integral(0..inf) F(s) g(s) ds = integral(0..inf) f(t) G(t) dt for f, g with transforms F, G (Fubini on e**(-s*t))` |
| 766 | `bc33414a` | `Rule` | `Stieltjes As Iterated Laplace` | `S{f}(x) = integral(0..inf) f(t)/(x + t) dt = L{L{f}}(x), because 1/(x + t) = integral(0..inf) e**(-u*(x + t)) du` |
| 767 | `38592a7c` | `Rule` | `Hankel Link` | `integral(0..inf) e**(-s*r) J_0(k*r) dr = 1/sqrt(s**2 + k**2) and integral(0..inf) e**(-s*r) J_0(k*r) r dr = s/(s**2 + k**2)**(3/2) (Laplace in the radial variable of the Hankel kernel)` |
| 768 | `5d6d2da7` | `Rule` | `Borel Transform Link` | `a formal series sum_(n>=0) a_n z**n has Borel sum (1/z) * integral(0..inf) e**(-t/z) * B(t) dt with B(t) = sum_(n>=0) a_n t**n/n! (a Laplace transform of the Borel transform B)` |
| 769 | `8a85f2bc` | `Rule` | `Z-Transform Link` | `L{sum_(n>=0) x[n]*delta(t - n*T)}(s) = sum_(n>=0) x[n]*e**(-n*s*T) = X(z)\|_(z = e**(s*T)), mapping the left half s-plane to the unit disc abs(z) < 1` |
| 770 | `58d91db9` | `Rule` | `Pole Map s To z` | `a continuous pole at s = p becomes the discrete pole z = e**(p*T) under impulse-invariant sampling; stability (Re(p) < 0) <-> abs(z) < 1` |
| 771 | `4499f6e3` | `Rule` | `Carlson Theorem` | `if g is holomorphic for Re(z) >= 0, abs(g(z)) <= C*e**(tau*abs(z)) and abs(g(i*y)) <= C*e**(c*abs(y)) with c < pi, and g(n) = 0 for n = 0, 1, 2, ..., then g == 0 (the uniqueness principle behind continuation of Mellin and Laplace interpolation)` |
| 772 | `9f2a9d96` | `Rule` | `Laplace Stieltjes Transform` | `for a function A of bounded variation, L-S{A}(s) = integral(0-..inf) e**(-s*t) dA(t); L-S of a positive measure mu on [0, inf) is the Laplace transform of mu` |
| 773 | `4d9c91d3` | `Rule` | `Laplace Transform Of A Measure` | `(L mu)(s) = integral(0..inf) e**(-s*t) mu(dt), finite for Re(s) > sigma_c(mu); L mu determines mu uniquely (the measure version of Lerch's theorem)` |
| 774 | `d0426c3a` | `Rule` | `Completely Monotone Function` | `phi on (0, inf) with (-1)**n * phi^(n)(s) >= 0 for all n >= 0 and s > 0` |
| 775 | `e6031b16` | `Rule` | `Bernstein Widder Theorem` | `phi is completely monotone on (0, inf) iff phi(s) = integral(0..inf) e**(-s*t) mu(dt) for a unique positive measure mu on [0, inf); phi(0+) = mu([0, inf))` |
| 776 | `bdd88fbc` | `Rule` | `Hausdorff Bernstein Widder Link` | `moments m_n = integral(0..1) x**n nu(dx) with x = e**(-t) give m_n = (L mu)(n); completely monotone sequences correspond to Laplace transforms of measures at the integers` |
| 777 | `68f04a25` | `Rule` | `Bernstein Function` | `phi(s) = a + b*s + integral(0..inf) (1 - e**(-s*t)) nu(dt) with a, b >= 0 and a Levy measure nu with integral min(1, t) nu(dt) < inf (Levy-Khintchine form); phi' is completely monotone` |
| 778 | `9b389b7f` | `Rule` | `Composition Rule` | `if f is completely monotone and phi is a Bernstein function then f(phi(s)) is completely monotone; the exponential e**(-t*phi(s)) is the Laplace transform of a subordinator` |
| 779 | `e36cbd46` | `Rule` | `Stieltjes Function` | `S(s) = a/s + b + integral(0..inf) mu(dt)/(s + t); holomorphic on C minus (-inf, 0], maps the upper half-plane to the lower half-plane, and is completely monotone on (0, inf)` |
| 780 | `f655794a` | `Rule` | `Stieltjes Function Characterisation` | `S is a Stieltjes function iff S is holomorphic on C minus (-inf, 0], Im(S(s)) <= 0 for Im(s) > 0, and S(s) >= 0 for s > 0; equivalently S is the iterated Laplace transform L{L{mu}} of a positive measure, i.e. the Laplace transform of a completely monotone function` |
| 781 | `43d37370` | `Rule` | `Logarithmically Convex Property` | `for f >= 0, ln F(sigma) is a convex function of real sigma > sigma_c (Cauchy-Schwarz), hence F(sigma)*F(sigma') >= F((sigma + sigma')/2)**2` |
| 782 | `fa759845` | `Rule` | `Moment Generating Function Relation` | `M_X(u) = E[e**(u*X)] = L-S{P(X <= t)}(-u); for X >= 0 the Laplace-Stieltjes transform E[e**(-s*X)] is finite for all Re(s) >= 0` |
| 783 | `1778cf7a` | `Rule` | `Cumulant Generating Function` | `K(u) = ln M_X(u); the n-th cumulant is kappa_n = (-1)**n * d^n/ds^n ln E[e**(-s*X)] at s = 0` |
| 784 | `6614d8c1` | `Rule` | `Moments From LST` | `E[X**n] = (-1)**n * d^n/ds^n E[e**(-s*X)] at s = 0 (when finite); E[X] = -F'(0), Var(X) = (ln F)''(0)` |
| 785 | `8cc276c9` | `Rule` | `Laplace Of Sum Of Independent Variables` | `E[e**(-s*(X + Y))] = E[e**(-s*X)] * E[e**(-s*Y)] (product of LSTs); the PDF of X + Y is the convolution of the PDFs` |
| 786 | `77598719` | `Rule` | `Random Sum Of Variables` | `S = X_1 + ... + X_N with N independent of the iid X_i and LST phi(s): E[e**(-s*S)] = G_N(phi(s)), G_N the probability generating function of N` |


#### P07.C02 Properties And Operational Rules (Extended)  (leaves 787..826, 40 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 787 | `02b6592e` | `Rule` | `Scaling With Shift` | `L{f(a*t - b)*H(a*t - b)}(s) = (1/a) * e**(-b*s/a) * F(s/a) (a > 0, b >= 0)` |
| 788 | `b035d853` | `Rule` | `Non-Causal Shift To The Left` | `L{f(t + a)}(s) = e**(a*s) * (F(s) - integral(0..a) f(t)*e**(-s*t) dt) (a > 0)` |
| 789 | `5d9c3ca5` | `Rule` | `Complex Frequency Shift` | `L{e**(-i*w*t) * f(t)}(s) = F(s + i*w); L{e**((a + i*w)*t) * f(t)}(s) = F(s - a - i*w)` |
| 790 | `7c729dfa` | `Rule` | `Modulation Theorem Cosine` | `L{f(t)*cos(w*t)}(s) = (F(s - i*w) + F(s + i*w))/2` |
| 791 | `1a24f0c0` | `Rule` | `Modulation Theorem Sine` | `L{f(t)*sin(w*t)}(s) = (F(s - i*w) - F(s + i*w))/(2*i)` |
| 792 | `ba7ad138` | `Rule` | `Hyperbolic Modulation` | `L{f(t)*cosh(a*t)}(s) = (F(s - a) + F(s + a))/2 and L{f(t)*sinh(a*t)}(s) = (F(s - a) - F(s + a))/2` |
| 793 | `291dc17e` | `Rule` | `Derivative With Jump Discontinuities` | `classical derivative of f with jumps at t_k > 0: L{f'}(s) = s*F(s) - f(0+) - sum_k (f(t_k+) - f(t_k-))*e**(-s*t_k); the distributional derivative adds sum_k (jump_k)*delta(t - t_k) and gives s*F(s) - f(0-)` |
| 794 | `67bec609` | `Rule` | `Derivative Of Delayed Function` | `L{f'(t - a)*H(t - a)}(s) = e**(-a*s) * (s*F(s) - f(0+)) (a >= 0)` |
| 795 | `43ef6a4a` | `Rule` | `Derivatives Of Delta` | `L{delta^(n)(t - a)}(s) = s**n * e**(-a*s) (a >= 0, n >= 0)` |
| 796 | `f7a9c80b` | `Rule` | `Repeated Integration` | `L{integral(0..t) (t - u)**(n-1)/(n-1)! f(u) du}(s) = F(s)/s**n (Cauchy formula for the n-fold integral)` |
| 797 | `7ee4db60` | `Rule` | `Repeated s-Integration (Division By t^n)` | `L{f(t)/t**n}(s) = (1/(n-1)!) * integral(s..inf) (u - s)**(n-1) F(u) du when f(t)/t**n is integrable at 0` |
| 798 | `8524e672` | `Rule` | `Division By t Condition` | `L{f(t)/t}(s) = integral(s..inf) F(u) du requires lim_(t->0+) f(t)/t to be finite (e.g. sin(t)/t); otherwise the integral diverges` |
| 799 | `ee1dc315` | `Rule` | `Parameter Differentiation` | `L{d/da f(t, a)}(s) = d/da L{f(t, a)}(s) (Leibniz rule; e.g. d/da of 1/(s + a) = -1/(s + a)**2 gives L{t*e**(-a*t)} = 1/(s + a)**2)` |
| 800 | `24bf5c15` | `Rule` | `Convolution Theorem Conditions` | `if integral(0..inf) abs(f)*e**(-sigma*t) dt and the same for g converge for sigma > sigma_0, then f*g has the same property and L{f*g} = F*G on Re(s) > sigma_0` |
| 801 | `31c05b26` | `Rule` | `Convolution Of Powers` | `t**(a-1) * t**(b-1) = B(a, b) * t**(a+b-1) (a, b > 0), matching Gamma(a)*Gamma(b)/s**(a+b) = B(a, b)*Gamma(a+b)/s**(a+b)` |
| 802 | `885896b1` | `Rule` | `Duhamel Formula` | `L{d/dt integral(0..t) f(t - u) g(u) du}(s) = s*F(s)*G(s); the response to input g of a system with step response f(t) is f(0)*g(t) + integral(0..t) f'(t - u) g(u) du` |
| 803 | `f18da201` | `Rule` | `Complex Convolution Conditions` | `L{f*g}(s) = (1/(2*pi*i)) integral(c-i*inf..c+i*inf) F(u) G(s - u) du with sigma_f < c < Re(s) - sigma_g` |
| 804 | `80df84f1` | `Rule` | `Plancherel Form` | `integral(0..inf) abs(f(t))**2 * e**(-2*sigma*t) dt = (1/(2*pi)) * integral(-inf..inf) abs(F(sigma + i*w))**2 dw (sigma > sigma_c)` |
| 805 | `5cb704ed` | `Rule` | `Antiperiodic Function: f(t + T) = -f(t)` | `L{f}(s) = (1/(1 + e**(-s*T))) * integral(0..T) f(t)*e**(-s*t) dt` |
| 806 | `0b1705d8` | `Rule` | `Periodic Extension Of Window` | `if g is supported on [0, T] and f = sum_(n>=0) g(t - n*T) then L{f}(s) = L{g}(s)/(1 - e**(-s*T))` |
| 807 | `7c460e39` | `Rule` | `Periodic Function Times Exponential` | `if f has period T then L{e**(-a*t) f(t)}(s) = (1/(1 - e**(-(s+a)*T))) * integral(0..T) f(t)*e**(-(s+a)*t) dt` |
| 808 | `d28f18ae` | `Rule` | `Transform Of Integral Of Periodic Function` | `if f is T-periodic with zero mean then the antiderivative g(t) = integral(0..t) f is T-periodic and L{g} = F(s)/s` |
| 809 | `0963fdd6` | `Rule` | `Fractional Integral` | `L{I**alpha f}(s) = F(s)/s**alpha for alpha > 0, where I**alpha f(t) = (1/Gamma(alpha)) integral(0..t) (t - u)**(alpha-1) f(u) du` |
| 810 | `03b92f46` | `Rule` | `Fractional Derivative Of A Power` | `D**alpha t**p = Gamma(p + 1) * t**(p - alpha)/Gamma(p + 1 - alpha) (p > -1, Riemann-Liouville), consistent with s**alpha * Gamma(p + 1)/s**(p+1)` |
| 811 | `9fe72971` | `Rule` | `Riemann Liouville Derivative Low Order` | `for 0 < alpha < 1, L{D**alpha f}(s) = s**alpha * F(s) - (I**(1-alpha) f)(0+); the Caputo form is s**alpha * F(s) - s**(alpha - 1) * f(0+)` |
| 812 | `4046421b` | `Rule` | `Caputo Relaxation Equation: C_D**alpha y = -lambda*y (0 < alpha <= 1), y(0) = y_0` | `Y(s) = y_0 * s**(alpha - 1)/(s**alpha + lambda), y(t) = y_0 * E_alpha(-lambda*t**alpha)` |
| 813 | `19d8ffbf` | `Rule` | `Delay Differential Equation Characteristic Equation: y'(t) = -b*y(t - a)` | `s + b*e**(-a*s) = 0, solved by s_k = W_k(-a*b)/a (Lambert W branches); the DDE has infinitely many roots` |
| 814 | `6357b57b` | `Rule` | `Delay Equation Laplace Solution` | `y' = -b*y(t - a) with history y = phi on [-a, 0]: Y(s) = (phi(0) - b*e**(-a*s) * integral(-a..0) phi(u)*e**(-s*u) du)/(s + b*e**(-a*s))` |
| 815 | `5e6c5e3d` | `Rule` | `Stability Of The Delay Equation` | `y' = -b*y(t - a) (b > 0) is asymptotically stable iff a*b < pi/2 (Hayes), with purely imaginary roots at a*b = pi/2` |
| 816 | `e46b35b1` | `Rule` | `Lambert W Transform Note` | `W(t) grows like ln(t) - ln(ln(t)) so its Laplace transform exists for Re(s) > 0 but has no elementary closed form (series via Lagrange inversion: W(x) = sum_(n>=1) (-n)**(n-1) x**n/n!, abs(x) < 1/e)` |
| 817 | `14b299b1` | `Rule` | `Dirac Comb` | `L{sum_(n>=0) delta(t - n*T)}(s) = 1/(1 - e**(-s*T)), Re(s) > 0 (T > 0)` |
| 818 | `00581694` | `Rule` | `Alternating Dirac Comb` | `L{sum_(n>=0) (-1)**n * delta(t - n*T)}(s) = 1/(1 + e**(-s*T)), Re(s) > 0` |
| 819 | `3d0d07d6` | `Rule` | `Weighted Dirac Comb` | `L{sum_(n>=0) c**n * delta(t - n*T)}(s) = 1/(1 - c*e**(-s*T)), Re(s) > ln(abs(c))/T` |
| 820 | `6026013d` | `Rule` | `Comb Derivative` | `L{sum_(n>=0) delta'(t - n*T)}(s) = s/(1 - e**(-s*T)), Re(s) > 0` |
| 821 | `93680d85` | `Rule` | `Two-Sided Dirac Comb` | `B{sum_(n in Z) delta(t - n*T)}(s) = sum_(n in Z) e**(-n*s*T), which converges nowhere in the s-plane; only on s = i*w as the distribution (2*pi/T) sum_k delta(w - 2*pi*k/T)` |
| 822 | `2a9ce579` | `Rule` | `Laplace Of The Gamma Function Kernel` | `L{t**(p-1) * e**(-t)}(s) = Gamma(p)/(s + 1)**p, and at s = 0 this is the Euler integral Gamma(p)` |
| 823 | `d7007e1a` | `Rule` | `Euler Beta From Convolution` | `L{integral(0..t) u**(a-1) (t - u)**(b-1) du} = Gamma(a)*Gamma(b)/s**(a+b), hence the integral equals B(a, b)*t**(a+b-1)` |
| 824 | `1b5957dc` | `Rule` | `Hurwitz Zeta Integral` | `L{t**(p-1)/(1 - e**(-t))}(s) = Gamma(p)*zeta(p, s) for Re(s) > 0, p > 1 (Hurwitz zeta); the Riemann zeta is the case s = 1: zeta(p) = (1/Gamma(p)) integral(0..inf) t**(p-1)/(e**t - 1) dt` |
| 825 | `d8dd57ae` | `Rule` | `Digamma Integral Representation` | `psi(s) = ln(s) + integral(0..inf) (1/t - 1/(1 - e**(-t))) e**(-s*t) dt, Re(s) > 0` |
| 826 | `415bda49` | `Rule` | `Gamma Function Laplace Bridge` | `Gamma(s) = integral(0..inf) t**(s-1) e**(-t) dt is the Mellin transform of e**(-t) and also the value at u = 1 of the Laplace transform of t**(s-1)` |


### Part P08 — LAPLACE SOLUTION OF ODE, PDE, INTEGRAL, DELAY, AND FRACTIONAL PROBLEMS  (leaves 827..886)


#### P08.C01 Worked Families For Ordinary And Integro-Differential Equations  (leaves 827..865, 39 leaves)

| ord | key | kind | expression | Laplace-domain solution and inverse |
|---:|:---|:---|:---|:---|
| | | | **First- and second-order linear ODE** | |
| 827 | `53619439` | `Row` | `y' + a*y = f(t), y(0) = y_0` | `Y(s) = (y_0 + F(s))/(s + a); y(t) = y_0*e**(-a*t) + integral(0..t) e**(-a*(t-u)) f(u) du` |
| 828 | `e9e59123` | `Row` | `y' + a*y = H(t), y(0) = 0` | `Y(s) = 1/(s*(s + a)); y(t) = (1 - e**(-a*t))/a` |
| 829 | `831dcd38` | `Row` | `y' - a*y = e**(b*t), y(0) = 0 (b != a)` | `Y(s) = 1/((s - a)*(s - b)); y(t) = (e**(a*t) - e**(b*t))/(a - b)` |
| 830 | `963caf55` | `Row` | `y'' + w**2*y = f(t), y(0) = y_0, y'(0) = v_0` | `Y(s) = (s*y_0 + v_0 + F(s))/(s**2 + w**2); y(t) = y_0*cos(w*t) + (v_0/w)*sin(w*t) + (1/w)*integral(0..t) sin(w*(t-u)) f(u) du` |
| 831 | `52d0fcd5` | `Row` | `y'' - a**2*y = f(t), y(0) = y_0, y'(0) = v_0` | `Y(s) = (s*y_0 + v_0 + F(s))/(s**2 - a**2); y(t) = y_0*cosh(a*t) + (v_0/a)*sinh(a*t) + (1/a)*integral(0..t) sinh(a*(t-u)) f(u) du` |
| 832 | `8a50ddad` | `Row` | `y'' + 2*a*y' + (a**2 + w**2)*y = 0, y(0) = y_0, y'(0) = v_0` | `Y(s) = ((s + 2*a)*y_0 + v_0)/((s + a)**2 + w**2); y(t) = e**(-a*t)*(y_0*cos(w*t) + ((v_0 + a*y_0)/w)*sin(w*t))` |
| 833 | `5702078d` | `Row` | `y'' + w**2*y = cos(w*t), y(0) = y'(0) = 0 (resonance)` | `Y(s) = s/(s**2 + w**2)**2; y(t) = t*sin(w*t)/(2*w), amplitude grows linearly` |
| 834 | `efb9b22a` | `Row` | `y'' + w**2*y = sin(w*t), y(0) = y'(0) = 0 (resonance)` | `Y(s) = w/(s**2 + w**2)**2; y(t) = (sin(w*t) - w*t*cos(w*t))/(2*w**2)` |
| 835 | `a2c46b7a` | `Row` | `y'' + w_0**2*y = cos(w*t), y(0) = y'(0) = 0 (w != w_0, beats)` | `Y(s) = s/((s**2 + w_0**2)*(s**2 + w**2)); y(t) = (cos(w*t) - cos(w_0*t))/(w_0**2 - w**2)` |
| 836 | `f48288dd` | `Row` | `y'' + 2*zeta*w_n*y' + w_n**2*y = w_n**2*H(t), zero IC (0 < zeta < 1)` | `Y(s) = w_n**2/(s*(s**2 + 2*zeta*w_n*s + w_n**2)); y(t) = 1 - e**(-zeta*w_n*t)*(cos(w_d*t) + (zeta*w_n/w_d)*sin(w_d*t)), w_d = w_n*sqrt(1 - zeta**2)` |
| 837 | `662672db` | `Row` | `y''' - y = 0, y(0) = 1, y'(0) = y''(0) = 0` | `Y(s) = s**2/(s**3 - 1); y(t) = (1/3)*(e**t + 2*e**(-t/2)*cos(sqrt(3)*t/2))` |
| 838 | `281f1288` | `Row` | `y'''' - y = 0, y(0) = 1, y'(0) = y''(0) = y'''(0) = 0` | `Y(s) = s**3/(s**4 - 1); y(t) = (cosh(t) + cos(t))/2` |
| 839 | `394a2bc1` | `Row` | `y'' + y = delta(t - a), zero IC (a >= 0)` | `Y(s) = e**(-a*s)/(s**2 + 1); y(t) = sin(t - a)*H(t - a)` |
| 840 | `79b1d272` | `Row` | `y'' + y = H(t - a) - H(t - b), zero IC (0 <= a < b)` | `Y(s) = (e**(-a*s) - e**(-b*s))/(s*(s**2 + 1)); y(t) = (1 - cos(t - a))*H(t - a) - (1 - cos(t - b))*H(t - b)` |
| 841 | `905f0d2c` | `Row` | `y' + y = sum_(n>=0) delta(t - n), y(0-) = 0` | `Y(s) = 1/((s + 1)*(1 - e**(-s))); y(t) = sum_(n=0..floor(t)) e**(-(t - n)) = (1 - e**(-(floor(t) + 1)))/(1 - e**(-1))*e**(-(t - floor(t)))` |
| 842 | `7d4854b0` | `Row` | `y' + y = sin(t), y(0) = 0` | `Y(s) = 1/((s + 1)*(s**2 + 1)); y(t) = (e**(-t) + sin(t) - cos(t))/2` |
| 843 | `8c523b86` | `Row` | `y'' + 3*y' + 2*y = e**(-t), zero IC` | `Y(s) = 1/((s + 1)**2*(s + 2)); y(t) = (t - 1)*e**(-t) + e**(-2*t)` |
| | | | **Variable coefficients** | |
| 844 | `992bd140` | `Row` | `t*y'' + y' + t*y = 0, y(0) = 1 (Bessel of order 0)` | `-(s**2 + 1)*Y' - s*Y = 0, Y(s) = 1/sqrt(s**2 + 1); y(t) = J_0(t)` |
| 845 | `42f39683` | `Row` | `t*y'' + (1 - t)*y' + n*y = 0, y(0) = 1 (Laguerre)` | `y(t) = L_n(t), Y(s) = (s - 1)**n/s**(n+1), n integer >= 0` |
| 846 | `f008e2dc` | `Row` | `t*y'' + 2*y' + t*y = 0, y(0) = y_0 (spherical Bessel j_0)` | `-(s**2 + 1)*Y' - y_0 = 0, Y(s) = y_0*atan(1/s); y(t) = y_0*sin(t)/t` |
| 847 | `30ed528f` | `Row` | `y'' - t*y = 0 (Airy equation)` | `s**2*Y(s) - s*y(0) - y'(0) + Y'(s) = 0, first-order in s; Y(s) = e**(-s**3/3)*(C + integral (s*y(0) + y'(0))*e**(s**3/3) ds)` |
| 848 | `17cbc3b8` | `Row` | `y'' + t*y' + y = 0` | `Transform: s**2*Y - s*y(0) - y'(0) - (s*Y)' + Y = 0 (reduces to first order), e.g. y = e**(-t**2/2) solves it` |
| | | | **Systems, convolution and integral equations** | |
| 849 | `a789b741` | `Row` | `x' = A*x + B*u, x(0) = x_0` | `X(s) = (s*I - A)**(-1)*(x_0 + B*U(s)); x(t) = e**(t*A)*x_0 + integral(0..t) e**((t-u)*A) B u(u) du` |
| 850 | `1073d4a5` | `Row` | `x' = A*x, A = [[0, 1], [-w**2, 0]]` | `e**(t*A) = L**(-1){(s*I - A)**(-1)} = [[cos(w*t), sin(w*t)/w], [-w*sin(w*t), cos(w*t)]]` |
| 851 | `1c696477` | `Row` | `x' = A*x, A = [[a, 1], [0, a]] (Jordan block)` | `(s*I - A)**(-1) = [[1/(s - a), 1/(s - a)**2], [0, 1/(s - a)]]; e**(t*A) = e**(a*t)*[[1, t], [0, 1]]` |
| 852 | `a390abd4` | `Row` | `Volterra equation of the second kind y(t) = f(t) + integral(0..t) k(t - u) y(u) du` | `Y(s) = F(s)/(1 - K(s)); resolvent kernel r with R(s) = K(s)/(1 - K(s)) and y = f + r*f` |
| 853 | `01eb720e` | `Row` | `y(t) = 1 + integral(0..t) sin(t - u) y(u) du` | `Y(s) = (s**2 + 1)/s**3; y(t) = 1 + t**2/2` |
| 854 | `795c3887` | `Row` | `Volterra equation of the first kind integral(0..t) k(t - u) y(u) du = f(t)` | `Y(s) = F(s)/K(s) (ill-posed when K(s) decays at infinity)` |
| 855 | `11ec2ac0` | `Row` | `Abel equation integral(0..t) y(u)/sqrt(t - u) du = f(t)` | `Y(s) = sqrt(s)*F(s)/sqrt(pi); y(t) = (1/pi) d/dt integral(0..t) f(u)/sqrt(t - u) du` |
| 856 | `59b7bde6` | `Row` | `Generalised Abel integral(0..t) y(u)/(t - u)**alpha du = f(t), 0 < alpha < 1` | `Y(s) = s**(1 - alpha)*F(s)/Gamma(1 - alpha); y(t) = (sin(pi*alpha)/pi) d/dt integral(0..t) f(u)/(t - u)**(1-alpha) du` |
| 857 | `7b3784ff` | `Row` | `y' + a*y + b*integral(0..t) y(u) du = f(t), y(0) = y_0` | `Y(s) = s*(y_0 + F(s))/(s**2 + a*s + b)` |
| 858 | `009040ba` | `Row` | `Integro-differential y'(t) = -y(t) + integral(0..t) e**(-2*(t - u)) y(u) du, y(0) = 1` | `Y(s) = 1/(s + 1 - 1/(s + 2)) = (s + 2)/(s**2 + 3*s + 1)` |
| 859 | `21fa2e49` | `Row` | `Renewal equation m(t) = G(t) + integral(0..t) m(t - u) dG(u)` | `M*(s) = G*(s)/(1 - G*(s)) (G* = Laplace-Stieltjes transform)` |
| 860 | `d17ef290` | `Row` | `Volterra with power kernel y(t) = 1 - integral(0..t) y(u)/sqrt(t - u) du` | `Y(s) = 1/(s + sqrt(pi)*sqrt(s))` |
| | | | **Delay, neutral and fractional ODE** | |
| 861 | `52304b35` | `Row` | `y'(t) + y(t) = y(t - 1) + delta(t), y = 0 for t < 0` | `Y(s) = 1/(s + 1 - e**(-s)); y(t) = sum_(k=0..floor(t)) (t - k)**k*e**(-(t - k))/k!` |
| 862 | `ef83a05e` | `Row` | `Caputo fractional relaxation C_D**alpha y + lambda*y = f, 0 < alpha <= 1` | `Y(s) = (s**(alpha-1)*y_0 + F(s))/(s**alpha + lambda); y = y_0*E_alpha(-lambda*t**alpha) + integral(0..t) (t-u)**(alpha-1)*E_(alpha,alpha)(-lambda*(t-u)**alpha) f(u) du` |
| 863 | `06cfa92c` | `Row` | `Fractional oscillator C_D**alpha y + lambda*y = 0, 1 < alpha < 2, y(0) = y_0, y'(0) = v_0` | `Y(s) = (s**(alpha-1)*y_0 + s**(alpha-2)*v_0)/(s**alpha + lambda); y = y_0*E_alpha(-lambda*t**alpha) + v_0*t*E_(alpha,2)(-lambda*t**alpha)` |
| 864 | `7f80e7eb` | `Row` | `Bagley-Torvik type a*y'' + b*C_D**(3/2) y + c*y = f(t), zero IC` | `Y(s) = F(s)/(a*s**2 + b*s**(3/2) + c)` |
| 865 | `02b58880` | `Row` | `Fractional relaxation of order beta in the memory kernel y' = -integral(0..t) (t - u)**(beta-1)/Gamma(beta) y(u) du (0 < beta < 1)` | `s*Y - y_0 = -s**(-beta)*Y; Y(s) = y_0*s**(beta)/(s**(beta + 1) + 1)` |


#### P08.C02 Worked Families For Partial Differential Equations (Laplace In Time)  (leaves 866..886, 21 leaves)

| ord | key | kind | expression | Laplace-domain solution U(x, s) and inverse |
|---:|:---|:---|:---|:---|
| | | | **Heat and diffusion** | |
| 866 | `5acb6dc3` | `Row` | `u_t = k*u_xx, x > 0, u(0, t) = u_0, u(x, 0) = 0` | `U = u_0*e**(-x*sqrt(s/k))/s; u = u_0*erfc(x/(2*sqrt(k*t)))` |
| 867 | `5d15ec7b` | `Row` | `u_t = k*u_xx, x > 0, u(0, t) = g(t), u(x, 0) = 0` | `U = G(s)*e**(-x*sqrt(s/k)); u = integral(0..t) g(tau)*x*e**(-x**2/(4*k*(t - tau)))/(2*sqrt(pi*k)*(t - tau)**(3/2)) dtau` |
| 868 | `e14c1daa` | `Row` | `u_t = k*u_xx, x > 0, u_x(0, t) = -q (constant flux), u(x, 0) = 0` | `U = q*sqrt(k)*e**(-x*sqrt(s/k))/s**(3/2); u = q*(2*sqrt(k*t/pi)*e**(-x**2/(4*k*t)) - x*erfc(x/(2*sqrt(k*t))))` |
| 869 | `5096a82b` | `Row` | `u_t = k*u_xx, x > 0, u(0, t) = 0, u(x, 0) = u_0` | `U = (u_0/s)*(1 - e**(-x*sqrt(s/k))); u = u_0*erf(x/(2*sqrt(k*t)))` |
| 870 | `7160d1b8` | `Row` | `u_t = k*u_xx - lambda*u, x > 0, u(0, t) = u_0, u(x, 0) = 0` | `U = u_0*e**(-x*sqrt((s + lambda)/k))/s (shift s -> s + lambda in the kernel)` |
| 871 | `563224ae` | `Row` | `u_t + v*u_x = k*u_xx (advection-diffusion), x > 0, u(0, t) = u_0, u(x, 0) = 0` | `U = (u_0/s)*e**(x*(v - sqrt(v**2 + 4*k*s))/(2*k))` |
| 872 | `2dde14dc` | `Row` | `u_t = k*u_xx, 0 < x < L, u(0, t) = u(L, t) = 0, u(x, 0) = u_0` | `U = (u_0/s)*(1 - (sinh(q*(L - x)) + sinh(q*x))/sinh(q*L)), q = sqrt(s/k); u = (4*u_0/pi)*sum_(n odd) sin(n*pi*x/L)*e**(-k*n**2*pi**2*t/L**2)/n` |
| 873 | `4c3bb6c5` | `Row` | `u_t = k*u_xx, 0 < x < L, u(0, t) = u_1, u(L, t) = u_2, u(x, 0) = 0` | `U = (u_1*sinh(q*(L - x)) + u_2*sinh(q*x))/(s*sinh(q*L)), q = sqrt(s/k)` |
| 874 | `ff439f50` | `Row` | `Cylinder u_t = k*(u_rr + u_r/r), r < a, u(a, t) = 0, u(r, 0) = u_0` | `U = (u_0/s)*(1 - I_0(r*q)/I_0(a*q)), q = sqrt(s/k); u = 2*u_0*sum_(n>=1) J_0(j_n*r/a)*e**(-k*j_n**2*t/a**2)/(j_n*J_1(j_n)), j_n zeros of J_0` |
| 875 | `5d22223b` | `Row` | `Sphere u_t = k*(u_rr + 2*u_r/r), r < a, u(a, t) = 0, u(r, 0) = u_0` | `U = (u_0/s)*(1 - a*sinh(q*r)/(r*sinh(q*a))), q = sqrt(s/k); u = (2*a*u_0/(pi*r))*sum_(n>=1) ((-1)**(n+1)/n)*sin(n*pi*r/a)*e**(-k*n**2*pi**2*t/a**2)` |
| 876 | `77015851` | `Row` | `Infinite line u_t = k*u_xx, u(x, 0) = delta(x)` | `U = e**(-abs(x)*sqrt(s/k))/(2*sqrt(k*s)); u = e**(-x**2/(4*k*t))/sqrt(4*pi*k*t)` |
| 877 | `50fc9215` | `Row` | `Time-fractional diffusion D_t**alpha u = D*u_xx (Caputo, 0 < alpha <= 1), u(x, 0) = delta(x)` | `U = s**(alpha/2 - 1)*e**(-abs(x)*s**(alpha/2)/sqrt(D))/(2*sqrt(D)) (Mainardi M-Wright function in x)` |
| | | | **Waves, strings, and telegraph equations** | |
| 878 | `1a4b9e91` | `Row` | `u_tt = c**2*u_xx, x > 0, u(0, t) = g(t), u(x, 0) = u_t(x, 0) = 0` | `U = G(s)*e**(-x*s/c); u = g(t - x/c)*H(t - x/c)` |
| 879 | `4e993346` | `Row` | `u_tt = c**2*u_xx, 0 < x < L, u(0, t) = 0, u(L, t) = g(t), zero ICs` | `U = G(s)*sinh(s*x/c)/sinh(s*L/c) = G(s)*sum_(k>=0) (e**(-s*((2*k+1)*L - x)/c) - e**(-s*((2*k+1)*L + x)/c))` |
| 880 | `128c6323` | `Row` | `u_tt = c**2*u_xx, u(x, 0) = f(x), u_t(x, 0) = g(x) on the line` | `U = (1/(2*c*s))*integral(-inf..inf) (s*f(xi) + g(xi))*e**(-abs(x - xi)*s/c) d xi; u = (f(x - c*t) + f(x + c*t))/2 + (1/(2*c))*integral(x-c*t..x+c*t) g` |
| 881 | `354827bd` | `Row` | `Distortionless line u_tt + 2*a*u_t + a**2*u = c**2*u_xx, x > 0, u(0, t) = g(t)` | `U = G(s)*e**(-(s + a)*x/c); u = e**(-a*x/c)*g(t - x/c)*H(t - x/c)` |
| 882 | `e7464523` | `Row` | `Telegraph u_tt + 2*a*u_t = c**2*u_xx, x > 0, u(0, t) = delta(t)` | `U = e**(-(x/c)*sqrt(s**2 + 2*a*s)); u = e**(-a*t)*(delta(t - x/c) + (a*x/c)*I_1(a*sqrt(t**2 - x**2/c**2))/sqrt(t**2 - x**2/c**2)*H(t - x/c))` |
| 883 | `d1c160ef` | `Row` | `Kernel identity L{a*k*I_1(a*sqrt(t**2 - k**2))/sqrt(t**2 - k**2)*H(t - k)}(s)` | `e**(-k*sqrt(s**2 - a**2)) - e**(-k*s), Re(s) > a (k > 0)` |
| 884 | `9ae39391` | `Row` | `Klein-Gordon u_tt - c**2*u_xx + m**2*u = 0, x > 0, u(0, t) = g(t)` | `U = G(s)*e**(-(x/c)*sqrt(s**2 + m**2)); kernel delta(t - x/c) - (m*x/c)*J_1(m*sqrt(t**2 - x**2/c**2))/sqrt(t**2 - x**2/c**2)*H(t - x/c)` |
| 885 | `f7662c63` | `Row` | `Longitudinal impact on a semi-infinite bar: u_tt = c**2*u_xx, u_x(0, t) = -P/(E*A)*H(t)` | `U = (c*P/(E*A))*e**(-x*s/c)/s**2; u = (c*P/(E*A))*(t - x/c)*H(t - x/c)` |
| | | | **Elliptic and mixed problems (Laplace in t, transform in x or r)** | |
| 886 | `ae45e2f8` | `Row` | `Heat equation u_t = k*u_xx with u(x, 0) = u_0 (Laplace in t only)` | `Laplace in t converts u_t to s*U, leaving the Helmholtz equation U_xx - (s/k)*U = -u_0/k; modified Bessel I_nu, K_nu in radial geometry` |


### Part P09 — TRANSFER FUNCTIONS, CONTROL, CIRCUITS, AND STOCHASTIC SYSTEMS  (leaves 887..990)


#### P09.C01 Transfer Functions, Stability, And Control Rules  (leaves 887..937, 51 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 887 | `5a8795eb` | `Rule` | `Transfer Function Definition` | `G(s) = Y(s)/U(s) with zero initial conditions; for x' = A*x + B*u, y = C*x + D*u, G(s) = C*(s*I - A)**(-1)*B + D and the impulse response is g(t) = C*e**(t*A)*B*H(t) + D*delta(t)` |
| 888 | `4c3d847c` | `Rule` | `Poles And Zeros` | `poles are the roots of the denominator of G (eigenvalues of A for a minimal realisation), zeros are the roots of the numerator (invariant zeros of (A, B, C, D))` |
| 889 | `97fb8e8e` | `Rule` | `BIBO Stability` | `a proper rational G is BIBO stable iff all poles lie in the open left half-plane iff g is absolutely integrable (g in L1)` |
| 890 | `a7de885b` | `Rule` | `Internal Stability` | `x' = A*x is asymptotically stable iff Re(lambda_i(A)) < 0 for all i, equivalently the resolvent (s*I - A)**(-1) is analytic on Re(s) >= 0` |
| 891 | `5fa1d4a5` | `Rule` | `Marginal Stability` | `simple poles on the imaginary axis (no right-half-plane poles) give bounded but non-decaying impulse response (e.g. 1/(s**2 + w**2)); repeated imaginary poles give unbounded response (e.g. 1/(s**2 + w**2)**2)` |
| 892 | `52391c74` | `Rule` | `Routh Hurwitz Quadratic` | `s**2 + a_1*s + a_0 has both roots in the open LHP iff a_1 > 0 and a_0 > 0` |
| 893 | `58912d10` | `Rule` | `Routh Hurwitz Cubic` | `s**3 + a_2*s**2 + a_1*s + a_0 is Hurwitz iff a_2, a_1, a_0 > 0 and a_2*a_1 > a_0` |
| 894 | `44194c21` | `Rule` | `Routh Hurwitz Quartic` | `s**4 + a_3*s**3 + a_2*s**2 + a_1*s + a_0 is Hurwitz iff all a_i > 0, a_3*a_2 > a_1 and a_3*a_2*a_1 > a_1**2 + a_3**2*a_0` |
| 895 | `fe6448a0` | `Rule` | `Routh Array Rule` | `the number of sign changes in the first column of the Routh array equals the number of roots in the open right half-plane (regular case, no zero in the first column)` |
| 896 | `5a8e40b2` | `Rule` | `Hurwitz Determinants` | `p(s) = a_0*s**n + a_1*s**(n-1) + ... with a_0 > 0 is Hurwitz iff all leading principal minors Delta_1, ..., Delta_n of the Hurwitz matrix are positive` |
| 897 | `82aaf541` | `Rule` | `Necessary Condition` | `a Hurwitz polynomial has all coefficients of the same sign and none vanishing (necessary, sufficient only for degree <= 2)` |
| 898 | `e68f46fd` | `Rule` | `Nyquist Criterion` | `with P open-loop poles in the open RHP and N clockwise encirclements of -1 by L(i*w), -inf < w < inf (with indentations), the number of closed-loop RHP poles is Z = N + P; stable iff N = -P` |
| 899 | `4cdece25` | `Rule` | `Bode Gain Phase Relation` | `for a minimum-phase G, phase(w_0) = (1/pi) * integral(-inf..inf) (d ln abs(G)/du) * ln(coth(abs(u)/2)) du with u = ln(w/w_0), so the phase is determined by the gain slope (about -90 degrees per -20 dB/decade)` |
| 900 | `b7da341f` | `Rule` | `Kramers Kronig Relations` | `for causal stable G, Re G(w_0) = G(inf) + (2/pi) * P integral(0..inf) w*Im G(w)/(w**2 - w_0**2) dw and Im G(w_0) = -(2*w_0/pi) * P integral(0..inf) (Re G(w) - G(inf))/(w**2 - w_0**2) dw` |
| 901 | `6b00217b` | `Rule` | `Minimum Phase System` | `all poles and zeros in the open LHP; G(s) minimum phase iff g and its inverse system are both causal and stable; all-pass factors (s - z)/(s + z) add phase lag without changing magnitude` |
| 902 | `83194245` | `Rule` | `Gain And Phase Margins` | `gain margin GM = 1/abs(L(i*w_pc)) at arg L(i*w_pc) = -pi; phase margin PM = pi + arg L(i*w_gc) at abs(L(i*w_gc)) = 1` |
| 903 | `80093125` | `Rule` | `Sensitivity Functions` | `S = 1/(1 + L), T = L/(1 + L), S + T = 1 (L = loop transfer function); S is the transfer from reference/disturbance to error` |
| 904 | `5fea6064` | `Rule` | `Bode Sensitivity Integral` | `if L has relative degree >= 2 and unstable poles p_k then integral(0..inf) ln abs(S(i*w)) dw = pi * sum_k Re(p_k) (equal to 0 for open-loop stable systems; waterbed effect)` |
| 905 | `d5a72453` | `Rule` | `Steady State Error Constants` | `unity feedback e_ss = lim_(s->0) s*R(s)/(1 + L(s)); step 1/(1 + K_p), K_p = L(0); ramp 1/K_v, K_v = lim s*L(s); parabola 1/K_a, K_a = lim s**2*L(s)` |
| 906 | `8284e134` | `Rule` | `System Type` | `type n = number of free integrators in L(s); type 0 has finite step error, type 1 zero step and finite ramp error, type 2 zero ramp and finite parabola error` |
| 907 | `896e40c9` | `Rule` | `Root Locus Angle Condition` | `s is on the locus of 1 + K*G(s) = 0 (K > 0) iff arg G(s) = (2*k + 1)*pi; breakaway points satisfy dK/ds = 0` |
| 908 | `5e170f54` | `Rule` | `Root Locus Asymptotes` | `for n poles and m zeros there are n - m asymptotes at angles (2*k + 1)*pi/(n - m) meeting at the centroid (sum poles - sum zeros)/(n - m)` |
| 909 | `2e038f18` | `Rule` | `Lead Compensator` | `C(s) = K*(1 + a*T*s)/(1 + T*s), a > 1; maximum phase lead phi_m = asin((a - 1)/(a + 1)) at w_m = 1/(T*sqrt(a))` |
| 910 | `8aca4e7c` | `Rule` | `Lag Compensator` | `C(s) = K*(1 + a*T*s)/(1 + T*s), 0 < a < 1; raises low-frequency gain by 1/a with little phase loss near crossover` |
| 911 | `459c3d9b` | `Rule` | `PID Controller Ideal` | `C(s) = K_p + K_i/s + K_d*s = K_p*(1 + 1/(T_i*s) + T_d*s); with derivative filter C(s) = K_p + K_i/s + K_d*s/(1 + T_f*s)` |
| 912 | `a6308d62` | `Rule` | `Ziegler Nichols Ultimate Gain Rules` | `with ultimate gain K_u and period P_u: P: K_p = 0.5*K_u; PI: K_p = 0.45*K_u, T_i = P_u/1.2; PID: K_p = 0.6*K_u, T_i = P_u/2, T_d = P_u/8` |
| 913 | `af9b46a7` | `Rule` | `Closed Loop With Unity Feedback` | `T(s) = C*G/(1 + C*G); characteristic equation 1 + C(s)*G(s) = 0` |
| 914 | `4011633a` | `Rule` | `First Order Step Response` | `G = K/(tau*s + 1): y(t) = K*(1 - e**(-t/tau)); 10-90 percent rise time tau*ln(9) = 2.197*tau; 2 percent settling time tau*ln(50) = 3.912*tau` |
| 915 | `7f10ae7e` | `Rule` | `Second Order Step Metrics` | `G = w_n**2/(s**2 + 2*zeta*w_n*s + w_n**2), 0 < zeta < 1: overshoot exp(-pi*zeta/sqrt(1 - zeta**2)), peak time pi/(w_n*sqrt(1 - zeta**2)), 2 percent settling about 4/(zeta*w_n)` |
| 916 | `b989fba4` | `Rule` | `Second Order Frequency Response` | `resonant peak M_r = 1/(2*zeta*sqrt(1 - zeta**2)) at w_r = w_n*sqrt(1 - 2*zeta**2) for zeta < 1/sqrt(2); phase margin of the loop w_n**2/(s*(s + 2*zeta*w_n)) is atan(2*zeta/sqrt(sqrt(1 + 4*zeta**4) - 2*zeta**2)), about 100*zeta degrees for zeta < 0.6` |
| 917 | `df06e066` | `Rule` | `Dominant Pole Approximation (rule of thumb)` | `the pole pair closest to the imaginary axis dominates the transient if other poles lie at least five times farther left` |
| 918 | `80bc26c0` | `Rule` | `Time Delay Transfer Function` | `pure delay G(s) = e**(-s*T), abs(G(i*w)) = 1, phase -w*T (linear, unbounded), irrational so not realisable by a finite state-space model` |
| 919 | `838c76ce` | `Rule` | `Pade Approximation First Order` | `e**(-s*T) ~ (1 - s*T/2)/(1 + s*T/2), error O((s*T)**3), introduces a right-half-plane zero at s = 2/T` |
| 920 | `36e746dc` | `Rule` | `Pade Approximation Second Order` | `e**(-s*T) ~ (1 - s*T/2 + (s*T)**2/12)/(1 + s*T/2 + (s*T)**2/12)` |
| 921 | `3ed96b80` | `Rule` | `Pade Approximation General` | `[n/n] Pade of e**(-x) is sum_(k=0..n) (-1)**k * c_k * x**k / sum_(k=0..n) c_k * x**k with c_k = (2*n - k)!*n!/((2*n)!*k!*(n - k)!)` |
| 922 | `2e8b4d8c` | `Rule` | `Smith Predictor` | `for plant G*e**(-s*T) the predictor loop has characteristic equation 1 + C*G = 0 (delay removed from the loop) when the model is exact` |
| 923 | `76da3a44` | `Rule` | `Resolvent Series` | `(s*I - A)**(-1) = sum_(k>=0) A**k/s**(k+1) for abs(s) > spectral radius of A` |
| 924 | `282387c5` | `Rule` | `Markov Parameters` | `G(s) = D + sum_(k>=0) C*A**k*B/s**(k+1), so C*A**k*B is the k-th Markov parameter (g(t) = sum C*A**k*B*t**k/k!)` |
| 925 | `9233d822` | `Rule` | `Characteristic Polynomial` | `det(s*I - A) = s**n + c_(n-1)*s**(n-1) + ... + c_0 with c_(n-1) = -trace(A), c_0 = (-1)**n*det(A)` |
| 926 | `d973b2d2` | `Rule` | `Faddeev LeVerrier` | `(s*I - A)**(-1) = (sum_(k=0..n-1) s**(n-1-k)*B_k)/det(s*I - A) with B_0 = I and B_k = A*B_(k-1) + c_(n-k)*I` |
| 927 | `9782d874` | `Rule` | `Controllability` | `(A, B) controllable iff rank [B, A*B, ..., A**(n-1)*B] = n iff rank [s*I - A, B] = n for every eigenvalue s of A (PBH test)` |
| 928 | `eebbad26` | `Rule` | `Observability` | `(A, C) observable iff rank [C; C*A; ...; C*A**(n-1)] = n iff rank [s*I - A; C] = n for every eigenvalue s of A` |
| 929 | `4e163b51` | `Rule` | `Minimal Realisation` | `(A, B, C) is minimal iff controllable and observable iff the degree of G equals n (no pole-zero cancellation in C*(s*I - A)**(-1)*B)` |
| 930 | `cf321833` | `Rule` | `Ackermann Formula` | `for single-input (A, B) controllable, state feedback u = -K*x with K = [0, ..., 0, 1] * [B, A*B, ..., A**(n-1)*B]**(-1) * phi(A) places closed-loop poles at the roots of phi` |
| 931 | `90a82547` | `Rule` | `Lyapunov Equation` | `A is Hurwitz iff for every Q > 0 the equation A^T*P + P*A = -Q has a unique solution P > 0, given by P = integral(0..inf) e**(t*A^T)*Q*e**(t*A) dt` |
| 932 | `ab31371d` | `Rule` | `Controllability Gramian` | `W_c = integral(0..inf) e**(t*A)*B*B^T*e**(t*A^T) dt solves A*W_c + W_c*A^T + B*B^T = 0 for Hurwitz A` |
| 933 | `cf5b84fd` | `Rule` | `H2 Norm` | `norm(G)_2**2 = (1/(2*pi)) integral(-inf..inf) trace(G(i*w)^H*G(i*w)) dw = trace(C*W_c*C^T) for strictly proper stable G` |
| 934 | `531916ea` | `Rule` | `H Infinity Norm: norm(G)_inf = sup_w sigma_max(G(i*w)); equals the L2` | `L2 induced norm of the system` |
| 935 | `4e51014f` | `Rule` | `LQR Riccati Equation` | `minimising integral(x^T*Q*x + u^T*R*u) dt gives u = -K*x with K = R**(-1)*B^T*P and A^T*P + P*A - P*B*R**(-1)*B^T*P + Q = 0` |
| 936 | `84bb113e` | `Rule` | `Kalman Bucy Filter` | `dual Riccati A*P + P*A^T - P*C^T*V**(-1)*C*P + W = 0 with gain L = P*C^T*V**(-1)` |
| 937 | `aea00a9d` | `Rule` | `Parametrisation Of Stabilising Controllers` | `all stabilising controllers of a stable plant G are C = Q/(1 - G*Q) with Q stable (Youla-Kucera parametrisation)` |


#### P09.C02 Laplace Circuit Analysis And Common Filters  (leaves 938..966, 29 leaves)

| ord | key | kind | expression | s-domain model or response |
|---:|:---|:---|:---|:---|
| | | | **Impedances and initial-condition sources** | |
| 938 | `8f8c08d4` | `Row` | `Resistor R` | `V(s) = R*I(s), impedance R` |
| 939 | `e9c8faf2` | `Row` | `Inductor L with i(0-)` | `V(s) = s*L*I(s) - L*i(0-); impedance s*L in series with a source L*i(0-) opposing the current, or in parallel with a current source i(0-)/s` |
| 940 | `049b2710` | `Row` | `Capacitor C with v(0-)` | `V(s) = I(s)/(s*C) + v(0-)/s; impedance 1/(s*C) in series with a source v(0-)/s, or in parallel with a current source C*v(0-)` |
| 941 | `8e098da0` | `Row` | `Mutual inductance M` | `V_1 = s*L_1*I_1 + s*M*I_2 - L_1*i_1(0-) - M*i_2(0-) (and symmetric for V_2)` |
| 942 | `d748ba15` | `Row` | `Ideal transformer turns ratio n:1` | `V_1 = n*V_2, I_1 = -I_2/n, impedance reflected by n**2` |
| 943 | `58c14f08` | `Row` | `Thevenin equivalent in the s-domain` | `Z_th(s) = V_oc(s)/I_sc(s); transfer functions are the same linear algebra as resistive networks with impedances` |
| | | | **RLC responses** | |
| 944 | `c9d147fd` | `Row` | `Series RC step response v_C(t)` | `V_C(s) = V/(s*(1 + R*C*s)); v_C(t) = V*(1 - e**(-t/(R*C)))` |
| 945 | `5e401b49` | `Row` | `Series RL step response i(t)` | `I(s) = V/(s*(R + s*L)); i(t) = (V/R)*(1 - e**(-R*t/L))` |
| 946 | `d18dad84` | `Row` | `Series RLC, v_C/v_in` | `H(s) = 1/(L*C*s**2 + R*C*s + 1); w_0 = 1/sqrt(L*C), zeta = (R/2)*sqrt(C/L), Q = (1/R)*sqrt(L/C) = 1/(2*zeta)` |
| 947 | `3781210f` | `Row` | `Series RLC step current (zero IC)` | `I(s) = V/(L*(s**2 + (R/L)*s + 1/(L*C))); for R = 0, i(t) = V*sqrt(C/L)*sin(t/sqrt(L*C))` |
| 948 | `e8253056` | `Row` | `Series RLC step voltage across C, R = 0` | `v_C(t) = V*(1 - cos(t/sqrt(L*C)))` |
| 949 | `802c59d9` | `Row` | `Series RLC damping classes` | `R**2 < 4*L/C underdamped (complex poles), R**2 = 4*L/C critical (double pole at -R/(2*L)), R**2 > 4*L/C overdamped (real poles)` |
| 950 | `c61822ab` | `Row` | `Parallel RLC, v/i_in` | `Z(s) = s/(C*s**2 + s/R + 1/L); zeta = (1/(2*R))*sqrt(L/C)` |
| 951 | `041aa2fb` | `Row` | `LC tank, impulse current I_0*delta(t)` | `V(s) = I_0*s/(C*(s**2 + 1/(L*C))); v(t) = (I_0/C)*cos(t/sqrt(L*C))` |
| 952 | `b2f75771` | `Row` | `RC lowpass` | `H(s) = 1/(1 + s*R*C), corner w_c = 1/(R*C), step response 1 - e**(-t/(R*C))` |
| 953 | `a24f46a5` | `Row` | `CR highpass` | `H(s) = s*R*C/(1 + s*R*C), impulse response delta(t) - e**(-t/(R*C))/(R*C)` |
| 954 | `dc787b75` | `Row` | `Lossless transmission line, length l, speed v, load Z_L` | `Z_in(s) = Z_0*(Z_L + Z_0*tanh(s*tau))/(Z_0 + Z_L*tanh(s*tau)), tau = l/v` |
| 955 | `e934bf48` | `Row` | `Charged capacitor into resistor` | `I(s) = v_0/(R*(s + 1/(R*C))); i(t) = (v_0/R)*e**(-t/(R*C))` |
| | | | **Op-amp stages** | |
| 956 | `75e8dd6a` | `Row` | `Inverting integrator` | `H(s) = -1/(R*C*s)` |
| 957 | `7ec58071` | `Row` | `Differentiator` | `H(s) = -R*C*s` |
| 958 | `99d5c419` | `Row` | `Inverting first-order lowpass` | `H(s) = -(R_f/R_i)/(1 + s*R_f*C)` |
| 959 | `2e49eb90` | `Row` | `Sallen-Key lowpass (unity gain)` | `H(s) = 1/(R_1*R_2*C_1*C_2*s**2 + C_2*(R_1 + R_2)*s + 1)` |
| | | | **Standard filter prototypes** | |
| 960 | `3a563b94` | `Row` | `Butterworth order n (cutoff w_c = 1)` | `abs(H(i*w))**2 = 1/(1 + w**(2*n)); poles s_k = exp(i*pi*(2*k + n - 1)/(2*n)), k = 1..n` |
| 961 | `b59e2d86` | `Row` | `Butterworth n = 2` | `H(s) = 1/(s**2 + sqrt(2)*s + 1)` |
| 962 | `b69e2f19` | `Row` | `Butterworth n = 3` | `H(s) = 1/((s + 1)*(s**2 + s + 1))` |
| 963 | `b95d8777` | `Row` | `Chebyshev type I` | `abs(H(i*w))**2 = 1/(1 + eps**2*T_n(w)**2), T_n Chebyshev polynomial; ripple in the passband` |
| 964 | `7d440a05` | `Row` | `Bessel (maximally flat delay) n = 2` | `H(s) = 3/(s**2 + 3*s + 3) (normalised to unit low-frequency delay)` |
| 965 | `48469b2b` | `Row` | `Notch filter` | `H(s) = (s**2 + w_0**2)/(s**2 + (w_0/Q)*s + w_0**2)` |
| 966 | `2533620a` | `Row` | `Second-order bandpass` | `H(s) = (w_0/Q)*s/(s**2 + (w_0/Q)*s + w_0**2), peak gain 1 at w_0` |


#### P09.C03 Stochastic Systems, Queues, Renewal, And Phase-Type Transforms  (leaves 967..990, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 967 | `723a05dc` | `Rule` | `Compound Poisson Process` | `S_t = sum_(i=1..N_t) X_i with rate lambda, jump LST phi(s): E[e**(-s*S_t)] = exp(lambda*t*(phi(s) - 1)); with Exp(beta) jumps this is exp(-lambda*t*s/(s + beta))` |
| 968 | `5f4b6694` | `Rule` | `Poisson Process Arrival Times` | `the n-th arrival time of a rate-lambda process has LST (lambda/(s + lambda))**n (Erlang)` |
| 969 | `24d829d5` | `Rule` | `Renewal Function Transform` | `for inter-arrival LST F*(s), the renewal function m(t) = E[N(t)] has L{m}(s) = F*(s)/(s*(1 - F*(s))) and the renewal density has transform F*(s)/(1 - F*(s))` |
| 970 | `11766b5f` | `Rule` | `Renewal Theorem Via Tauberian: s` | `0+ behaviour L{m}(s) ~ 1/(mu*s**2) (mu = mean inter-arrival time) gives m(t) ~ t/mu (elementary renewal theorem)` |
| 971 | `c7d032af` | `Rule` | `Residual Life LST` | `for renewal process with inter-arrival LST F*(s) and mean mu, the stationary residual lifetime has LST (1 - F*(s))/(mu*s)` |
| 972 | `d2fecaa2` | `Rule` | `M/G/1 Pollaczek Khinchine` | `waiting-time LST in queue W_q*(s) = (1 - rho)*s/(s - lambda + lambda*B*(s)), rho = lambda*E[B], B*(s) the service-time LST` |
| 973 | `3407ce15` | `Rule` | `M/M/1 Waiting Time LST` | `W_q*(s) = (1 - rho)*(s + mu)/(s + mu - lambda), rho = lambda/mu < 1; sojourn time T*(s) = (mu - lambda)/(s + mu - lambda), i.e. exponential(mu - lambda)` |
| 974 | `9057c233` | `Rule` | `M/M/1 Busy Period LST` | `B*(s) = (s + lambda + mu - sqrt((s + lambda + mu)**2 - 4*lambda*mu))/(2*lambda), satisfying the Takacs fixed point B*(s) = mu/(s + lambda + mu - lambda*B*(s)) for exponential service` |
| 975 | `4fa5e089` | `Rule` | `M/G/1 Busy Period Functional Equation` | `B*(s) = S*(s + lambda - lambda*B*(s)) (Takacs), S* the service-time LST; mean busy period E[S]/(1 - rho)` |
| 976 | `cad66a2e` | `Rule` | `M/G/1 Queue Length PGF` | `P(z) = (1 - rho)*(1 - z)*S*(lambda*(1 - z))/(S*(lambda*(1 - z)) - z) (embedded chain at departures)` |
| 977 | `63b478db` | `Rule` | `Phase-Type Distribution PH(alpha, S)` | `CDF 1 - alpha*e**(t*S)*1, PDF alpha*e**(t*S)*s_0 with s_0 = -S*1, and LST alpha*(s*I - S)**(-1)*s_0 + (1 - alpha*1) (matrix-exponential distribution)` |
| 978 | `9b52bbec` | `Rule` | `Phase-Type Moments` | `E[X**n] = (-1)**n*n!*alpha*S**(-n)*1; the Erlang(k, lambda) case has S = -lambda*I + lambda*superdiagonal, alpha = (1, 0, ..., 0)` |
| 979 | `e5994d9a` | `Rule` | `Rational LST Class` | `distributions with rational LST (matrix-exponential class) include phase-type, hyperexponential, Erlang, Coxian, and mixtures; the LST determines the law (Lerch)` |
| 980 | `b75b134d` | `Rule` | `Mixture Of Distributions` | `E[e**(-s*X)] = sum_i p_i*phi_i(s) for a mixture, and the product of LSTs for a convolution (independent sum)` |
| 981 | `afcd0b20` | `Rule` | `Geometric Sum Of Exponentials` | `S = X_1 + ... + X_N with N ~ Geometric(p) on {1, 2, ...} and X_i ~ Exp(lambda): LST p*lambda/(s + p*lambda), so S ~ Exp(p*lambda)` |
| 982 | `ba2dc113` | `Rule` | `Binomial Count` | `N ~ Binomial(n, p): E[e**(-s*N)] = (1 - p + p*e**(-s))**n` |
| 983 | `e5829346` | `Rule` | `Negative Binomial Count` | `N ~ NegBin(r, p) (failures before r-th success): E[e**(-s*N)] = (p/(1 - (1 - p)*e**(-s)))**r` |
| 984 | `0bf1f635` | `Rule` | `Geometric Count` | `N ~ Geometric(p) on {0, 1, ...}: E[e**(-s*N)] = p/(1 - (1 - p)*e**(-s))` |
| 985 | `7a3d6c73` | `Rule` | `Poisson Count` | `N ~ Poisson(lambda): E[e**(-s*N)] = exp(lambda*(e**(-s) - 1)); mixed Poisson with random rate Lambda has LST L_Lambda(1 - e**(-s))` |
| 986 | `6f0cb75c` | `Rule` | `Cauchy Distribution Note` | `the two-sided transform of the Cauchy density 1/(pi*(1 + t**2)) diverges for every real s != 0 (no exponential moments); only the characteristic function e**(-abs(w)) exists` |
| 987 | `58c5d11a` | `Rule` | `Lognormal Note` | `E[e**(-s*X)] exists for Re(s) >= 0 for X lognormal but has no elementary closed form, and the moment generating function E[e**(u*X)] is infinite for every u > 0` |
| 988 | `45452f1d` | `Rule` | `Pareto LST` | `for density alpha*x_m**alpha*t**(-alpha-1) on t >= x_m, E[e**(-s*T)] = alpha*(x_m*s)**alpha*Gamma(-alpha, x_m*s) (upper incomplete gamma)` |
| 989 | `d795a373` | `Rule` | `Positive Stable Law` | `for 0 < alpha < 1 there is a distribution on [0, inf) with E[e**(-s*X)] = exp(-c*s**alpha) (c > 0); alpha = 1/2 is the Levy law and alpha = 1 degenerate` |
| 990 | `50404d67` | `Rule` | `Laplace Distribution Disambiguation` | `the Laplace (double exponential) density e**(-abs(x - mu)/b)/(2*b) has bilateral transform e**(-mu*s)/(1 - b**2*s**2) for abs(Re(s)) < 1/b and characteristic function e**(i*mu*w)/(1 + b**2*w**2)` |


### Part P10 — TAUBERIAN THEORY, ASYMPTOTICS, NUMERICS, AND MACHINE-LEARNING BRIDGES  (leaves 991..1041)


#### P10.C01 Abelian And Tauberian Theorems, Asymptotics, And Numerical Aspects Of The Forward Transform  (leaves 991..1021, 31 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 991 | `db5a8196` | `Rule` | `Abelian Theorem Large t: if f(t) ~ c*t**rho as t` | `inf (rho > -1) then F(s) ~ c*Gamma(rho + 1)/s**(rho + 1) as s -> 0+` |
| 992 | `2fe84a5a` | `Rule` | `Abelian Theorem Small t: if f(t) ~ c*t**rho as t` | `0+ (rho > -1) then F(s) ~ c*Gamma(rho + 1)/s**(rho + 1) as s -> +inf` |
| 993 | `5403b548` | `Rule` | `Hardy Littlewood Karamata Tauberian Theorem: if f >= 0 (or U(t) = integral(0..t) f is nondecreasing) and F(s) ~ c*s**(-rho) as s` | `0+ with rho > 0, then integral(0..t) f(u) du ~ c*t**rho/Gamma(rho + 1) as t -> inf` |
| 994 | `1ce72c50` | `Rule` | `Karamata With Slowly Varying Function: for a positive measure dU with Laplace transform finite for s > 0 and rho >= 0, L{dU}(s) ~ s**(-rho)*ell(1/s) as s` | `0+ iff U(t) ~ t**rho*ell(t)/Gamma(rho + 1) as t -> inf (ell slowly varying); same equivalence for s -> inf and t -> 0+` |
| 995 | `8d23ac07` | `Rule` | `Monotone Density Corollary` | `if additionally f is eventually monotone and F(s) ~ c*s**(-rho) with rho > 0 then f(t) ~ c*t**(rho - 1)/Gamma(rho) (monotone density theorem)` |
| 996 | `cb7cebc5` | `Rule` | `Tauber Original Theorem: if sum a_n*x**n` | `A as x -> 1- and n*a_n -> 0 then sum a_n converges to A` |
| 997 | `7fc42a64` | `Rule` | `Hardy Littlewood Tauberian For Series: a_n >= 0 and sum_(n>=0) a_n*e**(-n*s) ~ c/s**rho as s` | `0+ (rho > 0) implies sum_(n<=N) a_n ~ c*N**rho/Gamma(rho + 1)` |
| 998 | `669b5985` | `Rule` | `Hardy Littlewood One-Sided Tauberian: if sum a_n*x**n` | `A as x -> 1- and n*a_n >= -K then sum a_n converges to A` |
| 999 | `ca536d41` | `Rule` | `Littlewood Tauberian Theorem: if sum a_n*x**n` | `A as x -> 1- and a_n = O(1/n) then sum a_n converges to A` |
| 1000 | `b7a90837` | `Rule` | `Wiener Tauberian Theorem: if k in L1(R) has nowhere vanishing Fourier transform and f in L-inf with (k*f)(x)` | `c*integral(k) as x -> inf then (h*f)(x) -> c*integral(h) for every h in L1(R)` |
| 1001 | `a2486fe2` | `Rule` | `Wiener Ikehara Theorem` | `if a_n >= 0 and sum a_n*n**(-s) converges for Re(s) > 1 and F(s) - c/(s - 1) extends continuously to Re(s) >= 1, then sum_(n<=x) a_n ~ c*x (implies the prime number theorem)` |
| 1002 | `047684b2` | `Rule` | `Watson Lemma: if f(t) ~ sum_(n>=0) a_n*t**(lambda_n) as t` | `0+ with -1 < lambda_0 < lambda_1 < ... then F(s) ~ sum_(n>=0) a_n*Gamma(lambda_n + 1)/s**(lambda_n + 1) as s -> +inf (abs(arg(s)) < pi/2)` |
| 1003 | `6a2913b3` | `Rule` | `Watson Lemma Example: integral(0..inf) e**(-s*t)/(1 + t) dt = e**s*E_1(s) ~ sum_(n>=0) (-1)**n*n!/s**(n+1) as s` | `+inf (divergent asymptotic series)` |
| 1004 | `66e3cf1d` | `Rule` | `Watson Lemma Example Two: L{J_0(t)}(s) = 1/sqrt(s**2 + 1) ~ 1/s - 1/(2*s**3) + 3/(8*s**5) - ... as s` | `inf, matching J_0(t) = 1 - t**2/4 + t**4/64 - ...` |
| 1005 | `898523b3` | `Rule` | `Large t From Singularities` | `the dominant singularity of F at s = s_0 with F(s) ~ A*(s - s_0)**(-beta) gives f(t) ~ A*t**(beta - 1)*e**(s_0*t)/Gamma(beta) (Darboux-type transfer for inverse Laplace)` |
| 1006 | `d61c2d8a` | `Rule` | `Laplace Method For Integrals: integral e**(M*phi(x)) g(x) dx over a neighbourhood of an interior maximum x_0 of phi (phi''(x_0) < 0, g(x_0) != 0) ~ g(x_0)*e**(M*phi(x_0))*sqrt(2*pi/(M*abs(phi''(x_0)))) as M` | `inf (Laplace's asymptotic method, a different topic from the Laplace transform)` |
| 1007 | `757d05cf` | `Rule` | `Laplace Approximation (Different Topic)` | `in Bayesian inference the posterior is approximated by N(theta_MAP, H**(-1)) with H the Hessian of -ln posterior at the mode, and the evidence by (2*pi)**(d/2)*det(H)**(-1/2)*p(D, theta_MAP) (Laplace's method, not the Laplace transform)` |
| 1008 | `53c4e021` | `Rule` | `Laplace Smoothing Disambiguation` | `additive (Laplace) smoothing (n_i + alpha)/(N + alpha*d) of counts is a probability estimator, not an integral transform` |
| 1009 | `1b8cc765` | `Rule` | `Laplace Operator Disambiguation` | `the Laplacian Delta = sum d**2/dx_i**2, the graph Laplacian L = D - A and the Laplace-Beltrami operator are differential or matrix operators, not the integral transform of this catalog` |
| 1010 | `f8b198a8` | `Rule` | `Laplace Kernel Disambiguation` | `the Laplace kernel k(x, y) = exp(-norm(x - y)/sigma) is a positive-definite kernel whose Fourier spectral density is multivariate Cauchy/Student; it is a positive-definite kernel, not itself a Laplace transform` |
| 1011 | `716cce96` | `Rule` | `Laplace Features Of Positive Definite Kernels` | `a function of the form k(tau) = integral(0..inf) e**(-s*tau) mu(ds) (completely monotone) defines a positive-definite kernel on R**d through k(norm(x - y)) when mu is a positive measure (Schoenberg's theorem; sqrt is a Bernstein function so psi(sqrt(t)) stays completely monotone), covering exp(-a*tau) and (1 + tau)**(-p), p > 0` |
| 1012 | `89b71235` | `Rule` | `Numerical Evaluation Gauss Laguerre` | `L{f}(s) = integral(0..inf) f(t)*e**(-s*t) dt = (1/s) integral(0..inf) f(u/s)*e**(-u) du ~ (1/s) sum_(j=1..N) w_j*f(x_j/s) with Gauss-Laguerre nodes x_j and weights w_j` |
| 1013 | `32b8daa8` | `Rule` | `Numerical Evaluation Trapezoid On Imaginary Axis` | `for a Fourier-type evaluation, L{f}(sigma + i*w) = integral(0..inf) (f(t)*e**(-sigma*t))*e**(-i*w*t) dt computed by FFT of the damped function on a uniform grid` |
| 1014 | `2a73767a` | `Rule` | `Discrete Time Approximation` | `for piecewise constant f_k on [k*h, (k+1)*h) the transform is ((1 - e**(-s*h))/s) * sum_k f_k*e**(-s*k*h), a Z-transform at z = e**(s*h) times a zero-order hold factor` |
| 1015 | `b37c0f6d` | `Rule` | `Sampled Data Relation` | `the Laplace transform of the sampled signal sum f(n*T)*delta(t - n*T) is F*(s) = (1/T) sum_(k in Z) F(s + i*k*2*pi/T) + f(0+)/2 (Poisson summation; aliasing)` |
| 1016 | `9f65dbd8` | `Rule` | `Zero Order Hold` | `the ZOH of period T has transfer function (1 - e**(-s*T))/s; discretisation of G(s) with ZOH: G_d(z) = (1 - z**(-1))*Z{G(s)/s}` |
| 1017 | `3751dfe8` | `Rule` | `Bilinear Tustin Map` | `s = (2/T)*(z - 1)/(z + 1) maps the open left half-plane onto abs(z) < 1; frequency warping w_a = (2/T)*tan(w_d*T/2)` |
| 1018 | `123dbdea` | `Rule` | `Impulse Invariance Map` | `z = e**(s*T) maps a strip of width 2*pi/T onto the z-plane and preserves stability, but aliases the frequency response` |
| 1019 | `fc817657` | `Rule` | `Matched Z Map` | `poles and zeros are mapped by z = e**(s*T), gain matched at a chosen frequency` |
| 1020 | `5eab1343` | `Rule` | `Prony Exponential Fitting` | `a signal sum_(k=1..K) c_k*e**(s_k*t) has Laplace transform sum c_k/(s - s_k); identifying (c_k, s_k) from samples (Prony, matrix pencil, ESPRIT) is the discrete inverse-Laplace problem and is ill-conditioned for close exponents` |
| 1021 | `5a0629af` | `Rule` | `Moment Matching Reduction` | `expanding G(s) = sum_(k>=0) m_k*s**k at s = 0 (moments m_k = (-1)**k*integral t**k g(t) dt/k!) and matching q moments by a [q-1/q] Pade approximant gives a reduced model of order q (Pade via Lanczos/Krylov, PVL)` |


#### P10.C02 Machine Learning And Signal Processing Bridges  (leaves 1022..1041, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1022 | `4a448a1b` | `Rule` | `State Space Sequence Model Kernel` | `x' = A*x + B*u, y = C*x has transfer function H(s) = C*(s*I - A)**(-1)*B and convolution kernel K(t) = C*e**(t*A)*B*H(t), so y = K*u (basis of S4, S4D, S5 and related long-convolution models)` |
| 1023 | `0da2b146` | `Rule` | `Diagonal SSM Kernel` | `A = diag(lambda_n), K(t) = sum_n C_n*B_n*e**(lambda_n*t), H(s) = sum_n C_n*B_n/(s - lambda_n); stability requires Re(lambda_n) < 0 (S4D / S5 initialisations with Re(lambda_n) = -1/2 and Im(lambda_n) = pi*n)` |
| 1024 | `82022b0d` | `Rule` | `Discretisation Of SSM Zero Order Hold` | `with step Delta, A_bar = e**(Delta*A), B_bar = A**(-1)*(A_bar - I)*B, kernel K_bar_k = C*A_bar**k*B_bar (the Z-transform of K_bar is C*(z*I - A_bar)**(-1)*B_bar)` |
| 1025 | `5b27438e` | `Rule` | `Discretisation Of SSM Bilinear` | `A_bar = (I - Delta*A/2)**(-1)*(I + Delta*A/2), B_bar = (I - Delta*A/2)**(-1)*Delta*B (Tustin; the discretisation used in S4)` |
| 1026 | `3861dbd5` | `Rule` | `SSM Kernel Via Generating Function` | `the truncated generating function sum_(k=0..L-1) K_bar_k*z**k can be evaluated at the L-th roots of unity and inverted by an inverse FFT (S4 uses a Cauchy-kernel/Woodbury evaluation of this resolvent for diagonal-plus-low-rank A)` |
| 1027 | `b6cb3416` | `Rule` | `HiPPO Legendre Matrix` | `HiPPO-LegS has A_nk = -sqrt(2*n + 1)*sqrt(2*k + 1) for n > k, A_nn = -(n + 1), A_nk = 0 for n < k, so the state x(t) holds the Legendre coefficients of the input history; the continuous system x' = A*x/t + B*u/t is time-scaled, a Laplace-type scale-invariant ODE` |
| 1028 | `80c2d0d2` | `Rule` | `Linear Recurrent Unit Pole` | `h_(k+1) = lambda*h_k + B*u_k with lambda = exp(-exp(nu) + i*theta) is the sampled pole z = e**(s*Delta) for s = -exp(nu)/Delta + i*theta/Delta (decay and rotation parameterise s)` |
| 1029 | `3e15c65b` | `Rule` | `Exponentially Decaying Positional Encodings` | `replacing e**(i*w*n) by (gamma*e**(i*theta))**n = e**(s*n) with s = ln(gamma) + i*theta gives relative-position encodings with decay (xPos, RetNet decay); s = i*w recovers the sinusoidal (Fourier) encoding` |
| 1030 | `4bfbf52f` | `Rule` | `Sinusoidal Encoding As Imaginary-Axis Laplace Features` | `PE(pos, 2*i) = sin(pos*w_i), PE(pos, 2*i + 1) = cos(pos*w_i) with w_i = 10000**(-2*i/d) are samples of e**(i*w_i*pos), i.e. L-kernel evaluated on the imaginary axis; inner products depend only on position difference` |
| 1031 | `6ffc1d06` | `Rule` | `Completely Monotone Temporal Kernels` | `a decay kernel k(tau) = sum_j c_j*e**(-s_j*tau) with c_j >= 0, s_j > 0 is completely monotone (Bernstein); mixtures of exponential features approximate power-law memory k(tau) = tau**(-p) = (1/Gamma(p)) integral(0..inf) s**(p-1)*e**(-s*tau) ds` |
| 1032 | `b7eda0fa` | `Rule` | `Neural ODE Linearisation` | `h' = W*h gives h(t) = e**(t*W)*h(0) and resolvent (s*I - W)**(-1); stability iff Re(lambda_i(W)) < 0; near a fixed point h* the Jacobian J = d f/d h at h* controls local stability the same way` |
| 1033 | `5c7da3cf` | `Rule` | `Linear RNN Spectral View` | `h_(k+1) = W*h_k + U*x_k has transfer function (z*I - W)**(-1)*U (Z-transform) and is stable iff the spectral radius of W is below 1, the discrete image of the left half-plane condition` |
| 1034 | `c5856cc6` | `Rule` | `Gradient Vanishing And Poles` | `for the linear system x' = A*x, the Jacobian of x(T) wrt x(0) is e**(T*A) with singular values e**(T*Re(lambda_i)) for normal A, so Re(lambda) < 0 gives vanishing and Re(lambda) > 0 exploding gradients` |
| 1035 | `d9f12e96` | `Rule` | `Laplace Domain PINN` | `for a linear time-dependent PDE the transform removes the time derivative, e.g. u_t = k*u_xx becomes s*U - u_0 = k*U_xx; a network U_theta(x, s) is trained on residuals for sampled s and the solution recovered by numerical inversion (Talbot, Stehfest)` |
| 1036 | `1599f9c6` | `Rule` | `Laplace Transform Of Training Dynamics` | `gradient flow theta' = -H*(theta - theta*) with a symmetric positive semidefinite Hessian H has L{theta - theta*}(s) = (s*I + H)**(-1)*(theta_0 - theta*), so each mode decays as e**(-lambda_i*t)` |
| 1037 | `9f203659` | `Rule` | `Linear Filter Of Optimiser` | `momentum SGD on a quadratic with step h and momentum beta has the z-domain characteristic polynomial z**2 - (1 + beta - h*lambda)*z + beta, stable iff 0 < h*lambda < 2*(1 + beta) and abs(beta) < 1` |
| 1038 | `7e58b266` | `Rule` | `Exponential Moving Average Transfer` | `y_k = (1 - beta)*x_k + beta*y_(k-1) has H(z) = (1 - beta)/(1 - beta*z**(-1)), the discrete counterpart of the first-order lowpass 1/(tau*s + 1) with beta = e**(-h/tau)` |
| 1039 | `2f206790` | `Rule` | `Moment Generating Functions In ML` | `for X >= 0 the LST E[e**(-s*X)] gives Chernoff bounds P(X >= a) <= inf_(u>0) e**(-u*a)*E[e**(u*X)]` |
| 1040 | `62ec6517` | `Rule` | `Laplace Transform Of The Softmax Normalisation` | `for logits z the partition function sum_i e**(z_i) is the bilateral transform of the empirical measure sum_i delta(t - z_i) at s = -1 (log-sum-exp is the log of a two-sided Laplace transform)` |
| 1041 | `b18f4e6a` | `Rule` | `Laplace Mechanism Disambiguation` | `the Laplace mechanism of differential privacy adds Laplace(0, Delta_1/epsilon) noise (a probability distribution, density e**(-abs(x)/b)/(2*b)), not an integral transform of the data` |


### Part P11 — FALLBACK AND APPROXIMATION METHODS: LAPLACE  (leaves 1042..1229)


#### P11.C01 Fallback Diagnosis - Which Forward-Laplace Method Applies (statements marked unchecked are standard textbook results)  (leaves 1042..1047, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1042 | `c591358f` | `Rule` | `Forward Laplace fallback ladder: Use this order when F(s)=integral_0^inf e^(-st) f(t) dt has no table row or rule match: 1 piecewise exponential-polynomial f` | `exact finite integrals per piece (shift and delay rules); 2 periodic f -> one-period integral over (1-e^(-sT)); 3 f given by a differential equation or series -> term-by-term (Watson) or ODE for F; 4 f smooth, nonoscillatory, decaying -> Gauss-Laguerre or double-exponential quadrature; 5 f oscillatory (cos or sin of omega t) -> Filon-type, Levin or Ooura-Mori; 6 f sampled or noisy -> exact piecewise integration, FFT or NUFFT, or exponential fit; 7 only s large or s small needed -> Watson, Laplace method, Tauberian estimates; 8 a rational or low-order surrogate needed -> Pade, Krylov moment matching, sum of exponentials; 9 irrational or fractional symbol -> Oustaloup or CRONE rational fit; 10 certified result -> interval quadrature with a rigorous tail bound.` |
| 1043 | `fa617de8` | `Rule` | `Decision feature table for the forward transform` | `decay rate of f (exponential rate a gives abscissa a), endpoint behaviour at t=0 (t^p with p non-integer ruins polynomial rules), oscillation frequency omega relative to Im s, singularities of f at finite t>0 (split the interval), dimension d, noise level, and whether s is real, complex, or a whole vertical line.` |
| 1044 | `969560c4` | `Rule` | `Closed-form-failure signs for the forward transform` | `integrand with t^p log t or non-integer p mixed with transcendental factors, f containing special functions of non-matching argument (Bessel of t^2, erf of sqrt t products), f(t) given only by data or by ODE solve, f with growth faster than any exponential (no abscissa, transform does not exist), and f with infinitely many delta or jump terms.` |
| 1045 | `34280287` | `Rule` | `Cost model for a forward Laplace value` | `one Gauss-Laguerre rule of n nodes costs n evaluations of f per real s; the same nodes scaled by 1/s serve every s, so a vertical line of M abscissas costs n*M complex multiplies after n evaluations of f; an FFT-based line costs O(N log N) for N samples; an adaptive Gauss-Kronrod run costs 15 to 21 evaluations per accepted subinterval.` |
| 1046 | `a9e3cad8` | `Rule` | `Precision rule for the forward transform` | `the truncation error of a half-line integral cut at T is at most max\|f\| e^(-(Re s - a)T)/(Re s - a), so choose T = (ln(1/tol)+ln max\|f\|)/(Re s - a); near the abscissa a the cut must grow without bound, so shift: transform e^(-ct) f(t) with c chosen to flatten growth.` |
| 1047 | `15f1abf6` | `Rule` | `Two-method check for the forward transform` | `evaluate F(s) by two unrelated rules (for example Gauss-Laguerre n and 2n, or Gauss-Laguerre against double-exponential), accept when agreement is within tolerance at three values of s spread over the target region, and compare the Tauberian limits s F(s) at s large and small with f(0+) and f(infinity) when known.` |


#### P11.C02 Exact Extensions That Stay Symbolic (Laplace Transform)  (leaves 1048..1060, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1048 | `e528a469` | `Rule` | `Piecewise exponential-polynomial integration` | `f given piecewise as sum of c t^k e^(bt) on [t_j,t_(j+1)] has F(s) = sum of exact incomplete-gamma-free terms (finite sums k!/(s-b)^(k+1) e^(-(s-b)t) times a degree-k polynomial in t), cost O(K*deg) per piece; no quadrature needed and exact in any precision.` |
| 1049 | `76c23cdd` | `Rule` | `Periodic function reduction` | `f(t+T)=f(t) gives F(s) = (1/(1-e^(-sT))) integral_0^T e^(-st) f(t) dt, converting the half line to one finite integral; poles at s = 2 pi i k/T explain the slow oscillatory tails and set the abscissa 0.` |
| 1050 | `c6e892a8` | `Rule` | `Delta and derivative-of-delta bookkeeping` | `with lower limit 0- one has L{delta^(n)}(s)=s^n, L{f'}=sF-f(0-), and a jump J at t0 contributes J e^(-s t0)/s; failing to carry the 0- convention is the commonest source of a wrong initial-value term.` |
| 1051 | `90a67b50` | `Rule` | `Mellin-Barnes representation of F` | `when f has Mellin transform M[f](z), then the Laplace transform has Mellin transform Gamma(z) M[f](1-z), so F(s) = (1/(2 pi i)) integral Gamma(z) M[f](1-z) s^(-z) dz, and closing the contour to the left or right gives convergent residue series for small or large s (checked for f=e^(-t): residues of Gamma give 1/s).` |
| 1052 | `25bd9c98` | `Rule` | `Meijer G passage` | `L{ t^(b-1) G^(m,n)_(p,q)(w t \| a ; b_j) }(s) = s^(-b) G^(m,n+1)_(p+1,q)(w/s \| 1-b, a ; b_j), valid for Re s large; a Meijer G or Fox H integrand therefore has a Meijer G or Fox H transform, with parameter list shifted by one slot (standard result, not machine-checked here).` |
| 1053 | `6926de67` | `Rule` | `Ramanujan master theorem route` | `if f(t) = sum_k (-1)^k phi(k) t^k / k! then M[f](z) = Gamma(z) phi(-z); chained with the Mellin-Barnes entry it transforms any series whose coefficients extend analytically in k (growth below exp(pi*abs(k)) required).` |
| 1054 | `d70ad755` | `Rule` | `Mittag-Leffler pairs` | `L{t^(b-1) E_(a,b)(-lam t^a)} = s^(a-b)/(s^a + lam) for Re s > lam^(1/a), which turns fractional-order relaxation kernels and stretched Cole-Cole responses into exact algebraic symbols even though f(t) itself needs a series.` |
| 1055 | `dcca8b35` | `Rule` | `Convolution and product via Parseval` | `L{f g}(s) = (1/(2 pi i)) integral over Re z = c of F(z) G(s-z) dz with c in the abscissa strip of F and Re s - c in that of G; evaluate by closing the contour when one factor is rational, otherwise by trapezoid on the vertical line (exponential accuracy for analytic F).` |
| 1056 | `4cfd9d82` | `Rule` | `Differentiation in s` | `L{t^n f} = (-1)^n F^(n)(s) lets a product with a power of t be reduced to a derivative of a known simpler transform; for non-integer power use the Riemann-Liouville integral of F (Erdelyi-Kober form).` |
| 1057 | `31002814` | `Rule` | `Stieltjes-integral reformulation` | `Laplace transform of a Stieltjes function f(t)=integral_0^inf e^(-tu) rho(u) du is F(s)=integral rho(u)/(s+u) du, a Stieltjes transform, so Pade convergence and Gauss quadrature in the measure rho apply (see the Stieltjes chapter below).` |
| 1058 | `f5d34300` | `Rule` | `Inverse-power kernel by a Laplace integral` | `t^(-a)=(1/Gamma(a)) integral_0^inf u^(a-1) e^(-tu) du reduces a power-law kernel to a superposition of exponentials, the key step of sum-of-exponentials fitting and of Lubich-style fast convolution (see Sum-of-exponentials chapter).` |
| 1059 | `99d9b092` | `Rule` | `Differential-equation route for F: if f is holonomic (satisfies a linear ODE with polynomial coefficients of degree d and order r) then F is holonomic in s with an ODE of order at most d and degree at most r, obtainable by the algebraic Laplace-Fourier map t` | `-d/ds, d/dt -> s; solve with Frobenius at s=infinity (Watson series) when no closed form exists.` |
| 1060 | `1822d1dd` | `Rule` | `Transformation to a table case by scaling or shift` | `e^(-ct) f(t) replaces s by s+c, f(t/a) gives a F(as), and f(t-a)u(t-a) gives e^(-as)F(s); a numerical failure at the abscissa is often cured by one such shift before applying any quadrature.` |


#### P11.C03 Numerical Laplace Integral Quadrature  (leaves 1061..1075, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1061 | `b95fd78e` | `Rule` | `Gauss-Laguerre rule for the Laplace integral` | `with x = s t, F(s) = (1/s) integral e^(-x) f(x/s) dx ~ (1/s) sum_(i=1)^n w_i f(x_i/s), nodes x_i the roots of the Laguerre polynomial L_n, w_i = x_i/((n+1)^2 L_(n+1)(x_i)^2); exact for f polynomial of degree 2n-1 and error (n!)^2 f^(2n)(xi)/(2n)! s^(-1) scaling; excellent when f is entire of low order, useless when f has a finite-t singularity or grows like e^(at) with a close to s.` |
| 1062 | `b9858ef2` | `Rule` | `Gauss-Laguerre failure modes` | `node range grows like 4n so x_i/s reaches 4n/s and f must be accurate there; weights underflow in double precision near n about 170 (use scaled weights w_i e^(x_i)); f with endpoint power t^p, p non-integer, converges only like n^(-p-1) (algebraic), so switch to generalized Gauss-Laguerre with weight x^p e^(-x).` |
| 1063 | `4e21da1a` | `Rule` | `Generalized Gauss-Laguerre rule` | `weight x^alpha e^(-x), alpha > -1, absorbs a known endpoint power t^alpha, restores exponential convergence for g(t)=t^alpha h(t) with h analytic, nodes by Golub-Welsch eigenproblem of the Jacobi matrix with diagonal 2k+alpha+1 and off-diagonal sqrt(k(k+alpha)), cost O(n^2) for the eigenvalue solve and O(n) per evaluation of F.` |
| 1064 | `7d46ed6d` | `Rule` | `Scaling and shift for Gauss-Laguerre` | `replace f(t) by e^(-ct) f(t) with c = s_real/2 so the effective weight e^(-(s-c)t) matches the decay of the transformed integrand; an n=20 rule then typically reaches 1e-12 for entire f with growth rate below s/2 (unchecked rule of thumb).` |
| 1065 | `4cd8b266` | `Rule` | `Double-exponential quadrature on the half line (Takahasi-Mori)` | `substitute t = exp(u - exp(-u)) for integrands decaying exponentially (Laplace case) and trapezoid in u with step h; error behaves like exp(-c N/ln N) for N nodes if f is analytic in a sector around the positive axis, handling endpoint singularities t^p log t without any special treatment, cost 60 to 150 evaluations for double precision.` |
| 1066 | `c309cbbb` | `Rule` | `Ooura-Mori double-exponential for oscillatory Laplace integrals` | `for integrands e^(-st) g(t) e^(i w t) use t = (pi/w) u / (1 - exp(-2u - alpha(1-e^(-u)) - beta(e^u - 1))) with alpha, beta of order 1 tied to the decay rate, so nodes cluster near zeros of the oscillation and the trapezoid sum converges like exp(-c N/ln N) independent of w; fails when g has singularities on the positive axis.` |
| 1067 | `1ee58e99` | `Rule` | `Sinc quadrature on a half line` | `substitute t = exp(u) and apply the trapezoid in u with step h = pi sqrt(2/(a N)) for f analytic in a strip of width a; error is exp(-pi sqrt(2 a N)) (single exponential, slower than double exponential), robust for algebraic endpoint singularities and for integrands with unknown but smooth log-variable behaviour.` |
| 1068 | `98fdfb93` | `Rule` | `Filon-type quadrature for oscillatory Laplace integrals` | `for integrands with e^(i w t) factor, interpolate the smooth part f by a quadratic on each panel of width h and integrate against e^(-(s-i w)t) exactly; error is O(h^4 f'''' ) uniformly in w (Filon-Simpson), so panels need not resolve the oscillation, only f; stability requires w h not near multiples of 2 pi in the textbook trigonometric form (use the series form for small w h).` |
| 1069 | `a30e6e74` | `Rule` | `Filon-Clenshaw-Curtis and Levin collocation` | `use Chebyshev interpolation of f on panels with modified moments of e^(-(s-i w)t) from a three-term recurrence (Filon-Clenshaw-Curtis), or solve the Levin ODE p' + (i w - s) p = f by collocation; cost O(m) per panel with m collocation points, error decreasing like m^(-2) (Levin) to exponentially (Chebyshev) and in both cases improving rather than degrading with w.` |
| 1070 | `f37708f7` | `Rule` | `Adaptive Gauss-Kronrod on a half line with singular endpoint` | `map [0,inf) by t = x/(1-x) (quadrature of QUADPACK QAGI type) and bisect with a 15-point Kronrod rule, estimating error by the Gauss-Kronrod difference to the power 1.5, and apply the Wynn epsilon algorithm to subinterval sums (QAGS-style) when an endpoint singularity t^p appears; see Gauss-Kronrod rule (NUM).` |
| 1071 | `52424d8c` | `Rule` | `Tail splitting for the Laplace half line` | `split the integral at T chosen from the decay rate, integrate [0,T] by a panel rule and the remainder by an asymptotic expansion f ~ c t^p e^(at) (incomplete gamma function exact integral), reducing the truncation error from algebraic to a controlled term when decay is slow (abscissa close to Re s).` |
| 1072 | `91d5232a` | `Rule` | `Summation of alternating oscillatory tails` | `when e^(-st) f(t) decays slowly with sign alternation, integrate between zeros of the oscillation and accelerate the alternating series of partial integrals with the Euler transform or Wynn epsilon (Longman method); gain is typically 6 to 10 digits from 15 terms.` |
| 1073 | `a5c0ae7d` | `Rule` | `Laguerre-function expansion of f` | `write f(t) = sum_n a_n e^(-t/2) L_n(t), then F(s) = sum_n a_n (s-1/2)^n/(s+1/2)^(n+1); the coefficients are the Taylor coefficients in w=(s-1/2)/(s+1/2) of F, so a spectrum on a data set is a Cauchy-FFT problem and the map sends the half plane Re s > 1/2 to the unit disc (Weeks setting, see Weeks method in the inverse catalog).` |
| 1074 | `8b8a551a` | `Rule` | `Chebyshev expansion on a truncated interval` | `approximate e^(-st) f(t) on [0,T] by Chebyshev interpolation (chebfun-style adaptive degree), integrate exactly with Clenshaw-Curtis weights; geometric convergence rate rho^(-m) with rho set by the nearest singularity of f in the complex t plane; cost m evaluations and O(m log m) with the FFT, error estimate from the coefficient tail.` |
| 1075 | `717bc0b0` | `Rule` | `Contour integration in t for analytic f` | `rotate the ray [0,inf) to e^(i theta) [0,inf) when f is analytic in the sector, so e^(-st) oscillation is converted to decay (valid if Re(s e^(i theta)) > 0 and f has no singularities in the wedge); for f = exp(i t^2) this converts a conditionally convergent integral into a Gaussian and removes the failure of direct quadrature.` |


#### P11.C04 Transform of Tabulated Or Noisy Data  (leaves 1076..1088, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1076 | `d4b4f948` | `Rule` | `Exact piecewise-linear transform of samples` | `for samples f_k at t_k with linear interpolation, F(s) = sum_k f_k w_k(s) where the weights are the exact integrals of hat functions times e^(-st), equal to (e^(-s t_(k-1)) - 2 e^(-s t_k) + e^(-s t_(k+1)))/(h s^2) for uniform grid; error O(h^2 f'' /s) and the weights remain accurate when s h is not small, unlike the naive rectangle rule that loses all accuracy once \|s\| h approaches 1.` |
| 1077 | `322e15b6` | `Rule` | `Cubic-spline or Hermite exact weights` | `replacing linear by cubic interpolation gives O(h^4) with weights from the exact integral of each cubic times e^(-st) (a closed form with powers s^(-1) through s^(-4)); cancellation makes the closed form lose digits for \|s\| h < 0.1, where the Taylor series form of the weights must be used instead (unchecked switch value).` |
| 1078 | `eb018bde` | `Rule` | `FFT evaluation of F along a vertical line` | `sample g(t)=e^(-sigma t) f(t) at N points of spacing h and compute F(sigma + i w_m) at w_m = 2 pi m/(N h) by FFT, with Filon-type end corrections; valid for \|w\| below pi/h (Nyquist), cost O(N log N); aliasing error is the transform of g beyond the Nyquist band and decays only like the smoothness of g (jump at t=0 gives 1/w tails), see FFT Fallback part (fallback) in the DFT and FFT catalogs.` |
| 1079 | `d1b2ba5f` | `Rule` | `Nonuniform data via NUFFT` | `for irregularly timed samples, F(sigma + i w_m) = sum_j f_j e^(-sigma t_j) e^(-i w_m t_j) is a type-1 nonuniform transform evaluated by NUFFT (Dutt-Rokhlin, Greengard-Lee) at cost O(N log N + M log(1/eps)), against O(N M) direct; spreading kernels of width 12 to 16 reach 1e-12.` |
| 1080 | `056d15c8` | `Rule` | `Truncated record correction` | `a record ending at T omits integral_T^inf, bounded by max\|f\| e^(-(sigma-a)T)/(sigma-a); append an exponential tail f ~ c e^(-lambda t) fitted to the last decade of data and add c e^(-(s+lambda)T)/(s+lambda), which converts an O(e^(-sigma T)) truncation error into the tail-fit error.` |
| 1081 | `96586d50` | `Rule` | `Noise amplification in forward transform of data` | `for white noise of variance v the transform variance is v h sum_k e^(-2 sigma t_k) = v h/(1-e^(-2 sigma h)) which is bounded, so the forward transform is a well-conditioned smoother (contrast with inversion, see inv-laplace noisy-data chapter); large sigma weights only early samples and sigma small averages long records.` |
| 1082 | `d4354740` | `Rule` | `Prony and matrix-pencil exponential fitting of data` | `model f(t_k) = sum_(j=1)^p c_j z_j^k, solve the Hankel linear prediction system for the polynomial whose roots are z_j (Prony), or the generalized eigenproblem of two shifted Hankel matrices (matrix pencil), and then F(s) = sum_j c_j h/(1 - z_j e^(-sh)) exactly; cost O(p^3 + N p^2); noise makes Prony biased, so use the pencil or total least squares with SVD truncation at the noise floor.` |
| 1083 | `742341b4` | `Rule` | `Adamyan-Arov-Krein and Beylkin-Monzon compression of exponential sums` | `from a sum of M exponentials with M large, the Hankel singular values sigma_k of the sample matrix give the best p-term approximation within sigma_(p+1) in the 2-norm; the compressed model gives a low-order rational F(s) with p poles and certified uniform error, cost O(M^3) or O(M^2 log M) with Lanczos.` |
| 1084 | `eb42f953` | `Rule` | `Rational fit of tabulated F(s) values` | `AAA, vector fitting and Loewner interpolation recover a rational function from samples of F on the imaginary axis; see AAA algorithm (functional-approx) and the Rational fit then residues chapter in the inverse catalog; pole stability constraint Re p < 0 is enforced by flipping unstable poles, which preserves magnitude.` |
| 1085 | `a8bcf2bc` | `Rule` | `Chebyshev-Laguerre expansion of measured f` | `compute a_n by Gauss-Laguerre quadrature of e^(-t/2) f(t) L_n(t) and sum rational terms for F; spectral accuracy for smooth f and automatic Parseval error estimate sum_(n>N) a_n^2 (valid in the weighted L2 sense only); breaks for f with finite-t jumps, where coefficients decay as n^(-1/2).` |
| 1086 | `166b14c8` | `Rule` | `Derivative data without differencing` | `to obtain L{f'} = s F - f(0-) from noisy samples, transform the samples first and apply the rule in the s domain, whose noise gain is bounded as shown above, whereas differencing the samples before the transform amplifies noise by 1/h.` |
| 1087 | `c18302f6` | `Rule` | `Smoothing-spline or Savitzky-Golay prefilter before quadrature` | `a local polynomial fit of order p and window m reduces white noise variance by about (p+1)/m while keeping moments up to order p exact, so low-order Laplace moments (which control F near s large and small) are preserved to O(h^(p+1)).` |
| 1088 | `8e7404ea` | `Rule` | `Moment-based approach for small s` | `F(s) = sum_(k=0)^K (-s)^k m_k/k! with m_k = integral t^k f dt computed from data by Gauss quadrature; geometric convergence needs s below the Cauchy radius (distance to the nearest singularity of F), and noise in high-order moments grows like T^k, so use K <= radius*T-based cap.` |


#### P11.C05 Series, Asymptotic And Extrapolation Methods (Forward Transform)  (leaves 1089..1101, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1089 | `cab19452` | `Rule` | `Watson lemma for large s: if f(t) ~ sum_(n>=0) a_n t^((n+lam)/mu - 1) as t` | `0+ and f is of exponential order, then F(s) ~ sum_n a_n Gamma((n+lam)/mu) s^(-(n+lam)/mu) as s -> inf in the sector \|arg s\| < pi/2; the series is asymptotic, divergent in general, with error of order of the first omitted term when s is large (DLMF 2.3(ii)).` |
| 1090 | `71820388` | `Rule` | `Watson lemma optimal truncation and Borel summation` | `for f with a convergent small-t series of finite radius R the Watson series has terms a_n n!/s^(n+1) ~ n!/(R s)^n, so the smallest term at n about R s has size e^(-R s); error floor e^(-R s) is exponentially small, and Borel-Laplace resummation recovers more accuracy at moderate s (use Pade-Borel).` |
| 1091 | `592535e1` | `Rule` | `Laplace method for large-parameter integrals` | `for integrals integral_a^b g(t) e^(-s phi(t)) dt with phi having a single interior minimum at t0 (phi'(t0)=0, phi''(t0)>0) the leading term is g(t0) sqrt(2 pi/(s phi''(t0))) e^(-s phi(t0)), with relative error O(1/s); an endpoint minimum with phi'(a) > 0 gives g(a) e^(-s phi(a))/(s phi'(a)).` |
| 1092 | `509277f8` | `Rule` | `Higher-order Laplace method coefficients` | `the relative correction at order 1/s involves g'', phi''', phi'''' at t0; the standard form is 1 + (1/s)( g''/(2 g phi'') - g' phi'''/(2 g phi''^2) - phi''''/(8 phi''^2) + 5 phi'''^2/(24 phi''^3) ) (unchecked here), and two to three terms usually reach 1e-6 for s above 20.` |
| 1093 | `3fdf06c6` | `Rule` | `Steepest descent for oscillatory and complex s` | `when s or phi is complex, deform the path in t to a path of steepest descent of Re(s phi), where the integrand is non-oscillatory and positive in modulus; saddle points are zeros of phi', and Stokes lines mark where the dominant saddle changes (DLMF 2.4 and 2.7).` |
| 1094 | `adc19361` | `Rule` | `Small-s expansion from the Cauchy radius` | `F(s) near s=0 is analytic only if f decays exponentially; otherwise, for algebraic decay f ~ c t^(-q), the small-s expansion contains the non-analytic term c Gamma(1-q) s^(q-1) alongside integer powers, and its presence tells which fractional power of s survives (Mellin transform singular-expansion method).` |
| 1095 | `336c852e` | `Rule` | `Initial-value Tauberian estimate` | `if f has a limit at 0+ then f(0+) = lim_(s->inf) s F(s), and more generally f ~ a t^(p) at 0 gives F ~ a Gamma(p+1) s^(-p-1) (Abelian direction, exact); with only F available, the reverse direction needs a monotonicity or one-sided bound on f (Hardy-Littlewood, Karamata).` |
| 1096 | `b6ac10e1` | `Rule` | `Final-value estimate and its failure: f(infinity) = lim_(s->0) s F(s) holds only if every pole of sF has Re < 0 (or a simple pole at the origin); for F = 1/(s^2+1) the limit s F` | `0 exists although sin t has no limit, so always inspect the pole set before trusting a final value.` |
| 1097 | `22cfd39c` | `Rule` | `Karamata Tauberian theorem: for nonnegative f with F(s) ~ s^(-rho) L(1/s) as s` | `0+ (L slowly varying, rho >= 0), the integral of f up to t is ~ t^rho L(t)/Gamma(rho+1) as t -> inf; with f eventually monotone one may differentiate and get f ~ t^(rho-1) L(t)/Gamma(rho) (the key tool for heavy tails and renewal asymptotics).` |
| 1098 | `235c8b3f` | `Rule` | `Complete monotonicity test (Bernstein)` | `F is the Laplace transform of a nonnegative measure iff (-1)^k F^(k)(s) >= 0 for all k and s>0; checking the first 10 derivatives by finite differences at three points is a necessary screen before attempting a positive-measure fit or a Stieltjes representation.` |
| 1099 | `a2c1211d` | `Rule` | `Richardson extrapolation on step size for quadrature of the Laplace integral` | `with trapezoid on exact panels of step h the error expansion has only even powers when f is smooth and decays, so Romberg tableau lifts order 2 to 4, 6, 8 at one extra column per halving; not valid when f has endpoint singularities t^p (error powers h^(p+1) then appear).` |
| 1100 | `4fed817a` | `Rule` | `Wynn epsilon and Levin u on partial integrals` | `apply the epsilon algorithm to the sequence S_n = integral_0^(t_n) e^(-st) f(t) dt for slowly convergent tails (f ~ t^(-q) e^(i w t)); Levin u transform uses remainder estimate (n+1) a_n and is stable for logarithmic sequences where epsilon fails (see Wynn epsilon algorithm, Levin transforms in the sequences and series catalogs).` |
| 1101 | `0a39beb1` | `Rule` | `Abscissa-aware shift of Watson series` | `for f(t)=e^(at) g(t) with g having a small-t series, the Watson series is for G(s-a); expanding in 1/(s-a) rather than 1/s yields the correct large-s radius, and the tell-tale of omitting this is a series whose terms start to grow already at n of order a/s.` |


#### P11.C06 Pade, Rational And Sum-Of-Exponentials Approximation  (leaves 1102..1115, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1102 | `866795e0` | `Rule` | `Pade approximation of F at s = infinity` | `from the Taylor coefficients of f at 0, F(s) = sum_n f^(n)(0)/s^(n+1) is a series in 1/s; the diagonal [m/m] Pade approximant in 1/s matches 2m coefficients, usually has all poles in the left half plane for completely monotone f, and gives f back as a sum of m exponentials (Laplace-Pade method).` |
| 1103 | `5d7e8f14` | `Rule` | `Pade approximation of F at s = 0` | `moment matching F(s) = sum (-s)^k m_k/k! gives a rational model reproducing the first 2m moments; poles may lie in the right half plane even if the true system is stable, so check stability and remove or reflect unstable poles (AWE failure mode, loss of passivity).` |
| 1104 | `2dd61136` | `Rule` | `Asymptotic waveform evaluation and Pade via Lanczos` | `for transfer function H(s) = c^T (s E - A)^(-1) b of order n, the Lanczos process with block start vectors b and c generates a tridiagonal T_m with H_m(s) matching 2m moments of H, stable where explicit moment Pade (AWE) loses accuracy beyond m about 8 in double precision (PVL, Feldmann-Freund).` |
| 1105 | `d9f9fd2a` | `Rule` | `Arnoldi and PRIMA passive reduction` | `two-sided congruence projection onto the Krylov space K_m((A^(-1)E),A^(-1)b) gives a reduced model that matches m moments and preserves passivity for RLC systems (Odabasioglu-Celik-Pileggi); cost m sparse solves, memory m n; error is not bounded a priori, check by comparing Bode plots of two orders.` |
| 1106 | `189d25d8` | `Rule` | `Balanced truncation error bound` | `for stable systems the H-infinity error of the order-m reduced model satisfies \|\|H - H_m\|\| <= 2 sum_(k>m) sigma_k with sigma_k the Hankel singular values, cost O(n^3) dense (square-root algorithm) or low-rank ADI Gramians for sparse systems.` |
| 1107 | `8303d83a` | `Rule` | `Iterative rational Krylov algorithm (IRKA)` | `finds the H2-optimal reduced model by iterating interpolation points to the mirror images of the current reduced poles (sigma_i <- -lambda_i(A_m)); convergence is typically 5 to 20 sweeps, with local optimality conditions H(-lambda_i)=H_m(-lambda_i) and H'(-lambda_i)=H_m'(-lambda_i).` |
| 1108 | `a67574e6` | `Rule` | `Sum-of-exponentials approximation of a completely monotone kernel` | `for f(t)=integral e^(-tu) rho(u) du fit f(t) on [delta,1] by sum_(j=1)^p c_j e^(-u_j t) with nodes from trapezoid in u = e^x (Beylkin-Monzon) or optimal nodes (Braess-Hackbusch for 1/t, error decays geometrically in p); typical p of 20 to 40 gives 1e-10 over four decades, and p grows only like log(1/eps) log(1/delta).` |
| 1109 | `7f26e95f` | `Rule` | `Laplace transform of sum-of-exponentials fit` | `since L{e^(-u t)} = 1/(s+u), the fit yields an immediately usable rational approximation of F with real negative simple poles (a Stieltjes-type structure that guarantees positivity and passivity), and the residue positivity c_j > 0 is a certificate when the fit is by nonnegative least squares.` |
| 1110 | `cb66afe9` | `Rule` | `Pade delay approximation e^(-s tau)` | `the diagonal [n/n] Pade of e^(-x) has error (n!)^2 x^(2n+1)/((2n)!(2n+1)!) (1/12 x^3 for n=1), is all-pass (unit modulus on the imaginary axis), and needs n of order \|w\|tau/2 + log(1/eps) to represent frequencies up to w; failure: n=1 or 2 gives phase error above 10 degrees past w tau about 2.` |
| 1111 | `37ddfcc9` | `Rule` | `Delay with Thiran or rational-in-time approximations` | `for fixed bandwidth w_max use the Pade pair with the right half plane zeros (non-minimum phase) kept, or Thiran all-pass sections in discrete time; never approximate a delay by a low-order minimum-phase rational, since the right-half-plane zero pairs are essential to the phase.` |
| 1112 | `c2e56aa9` | `Rule` | `Time-delay transfer functions with neutral parts` | `for F(s) = N(s)/(D(s) + sum e^(-s tau_k) D_k(s)) use root tracking of the quasi-polynomial by Chebyshev interpolation on pseudo-spectral discretization (Breda-Maset-Vermiglio) with spectral accuracy and about 20 to 40 collocation points per delay.` |
| 1113 | `49b76226` | `Rule` | `Rational approximation of irrational symbols by Zolotarev or AAA` | `sqrt(s) and log s on a frequency band [wa,wb] are approximated by degree-n rational functions with error decaying like exp(-c n/ln(wb/wa)) with c of order pi^2 (unchecked, Zolotarev theory); AAA over a logarithmic grid gives near-optimal poles automatically.` |
| 1114 | `1b27b52b` | `Rule` | `Hankel and Loewner realization from samples of F` | `arrange samples F(i w_k) in a Loewner matrix with left and right interpolation points, the SVD rank gives the order, and the realization is exact at all data points (Mayo-Antoulas); advantages over fits: no iteration, certificates by singular value gap.` |
| 1115 | `c279aac9` | `Rule` | `Stieltjes continued fraction for completely monotone F` | `F(s) equals the Stieltjes continued fraction with positive coefficients c_k (c0/(s+) then c1/(1+) then c2/(s+) alternating, truncated at any depth) and its convergents yield monotone convergents bracketing F(s) from above and below, so each pair of convergents is a rigorous two-sided enclosure for s>0 (Stieltjes-Pade theory); use as a certified fallback when moments are known exactly.` |


#### P11.C07 Fractional-Order And Irrational Transfer Functions  (leaves 1116..1126, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1116 | `4d48320a` | `Rule` | `Oustaloup recursive approximation of s^alpha` | `for band [wb,wh] and order 2N+1, s^alpha ~ K prod_(k=-N)^N (s + w'_k)/(s + w_k) with w'_k = wb (wh/wb)^((k+N+(1-alpha)/2)/(2N+1)), w_k = wb (wh/wb)^((k+N+(1+alpha)/2)/(2N+1)), K = wh^alpha; ripple of the gain error about 1 dB with N=2 per decade for \|alpha\| < 1; fails outside the band (slope reverts to 0 or integer order) and for alpha near an integer where poles and zeros cancel.` |
| 1117 | `6a4d81d3` | `Rule` | `Modified Oustaloup with band-edge correction` | `multiply the Oustaloup product by the factor (d s^2 + b wh s)/(d (1-alpha) s^2 + b wh s + d alpha) with common defaults b=10 and d=9, which removes the large gain ripple at the band edges and improves the in-band phase fit at the cost of a slightly higher order (default values are the widely used choice, not machine-checked here).` |
| 1118 | `eb8d0dc3` | `Rule` | `Matsuda-Fujii continued fraction of s^alpha` | `fit a continued fraction to samples \|(j w)^alpha\| at logarithmically spaced w; the result is a rational approximation of order 2 to 8 with real poles and zeros, exact at the sample points and requiring no band optimisation; weak when alpha<0 near -1 where the sample gain slope forces poles to cluster.` |
| 1119 | `2852b09b` | `Rule` | `CRONE approximation` | `approximate a fractional-order or complex-order symbol over a band by a recursive distribution of real (or complex-conjugate) poles and zeros with common geometric ratio rho = (wh/wb)^(1/N); the benefit is phase flatness (iso-damping, gain-insensitive overshoot), at the price of an order of about 4 to 5 per decade of frequency.` |
| 1120 | `3b121f19` | `Rule` | `Carlson-Halijak and Halley iteration for s^(1/q)` | `rational iteration G_(i+1) = G_i ((q-m) G_i^2 + (q+m) F)/((q+m) G_i^2 + (q-m) F) approximates F^(m/q) with cubic convergence; the sqrt case is the Halley recursion y(y^2+3F)/(3y^2+F); each pass doubles or triples the degree of the rational function, so at most 3 passes before model reduction is needed.` |
| 1121 | `3b47ede2` | `Rule` | `Continued fraction expansion of sqrt(1+x) for diffusive symbols` | `sqrt(s+1) and sqrt(s) have continued fractions with real negative poles interlacing zeros, and truncation at order n agrees with the function to O(x^(n+1/2)); applied to RC line transfer functions this reproduces the Foster ladder structure and is passive by construction.` |
| 1122 | `2de3bba2` | `Rule` | `Diffusive representation of irrational operators` | `write F(s) = integral_0^inf mu(u)/(s+u) du (for example s^(-1/2) has mu(u) = u^(-1/2)/pi), discretise by Gauss-Jacobi or log-spaced trapezoid in u, giving a sum of first-order lags with positive weights (stable and passive); error exp(-c sqrt n) for sinc spacing, and the low-frequency end needs u down to 1/T.` |
| 1123 | `54883731` | `Rule` | `Weighted-least-squares fit of F over a band` | `minimise sum_k w_k \|F(i w_k) - R(i w_k)\|^2 with R rational using Sanathanan-Koerner iteration or vector fitting (Gustavsen-Semlyen); convergence in 3 to 10 iterations, stability enforced by pole flipping, failure when starting poles are poorly spaced (use logarithmic start).` |
| 1124 | `8e487e04` | `Rule` | `Mittag-Leffler function numerical evaluation` | `E_(a,b)(z) for \|z\| moderate is summed by Taylor, for large \|z\| by the asymptotic exponential series or by a numerically inverted Laplace transform (Garrappa 2015 uses Talbot on the Laplace form), matching what a fractional-order system simulation needs; cost 40 to 100 terms or 32 contour nodes (unchecked).` |
| 1125 | `5bc70746` | `Rule` | `Grunwald-Letnikov and Lubich fractional memory` | `the time-domain fractional operator s^alpha is the generating-function convolution sum_k (-1)^k C(alpha,k) f(t-kh)/h^alpha with O(h) accuracy, or order p by Lubich weights from the generating function (delta(z))^alpha; memory cost O(n) per step is cut to O(log n) with sum-of-exponentials quadrature of the history (Lopez-Fernandez-Palencia-Schaedle), see inverse catalog Lubich chapter.` |
| 1126 | `7938b906` | `Rule` | `Frequency-domain check of a fractional fit` | `compare \|R(i w)\| and arg R(i w) with w^alpha and alpha pi/2 over the band on 20 points per decade; accept when gain error < 0.5 dB and phase error < 2 degrees (engineering acceptance, adjust per application); report out-of-band behaviour explicitly since the rational model has integer slope there.` |


#### P11.C08 Region Of Convergence And Abscissa Estimation  (leaves 1127..1134, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1127 | `0906bba5` | `Rule` | `Abscissa from the growth of data` | `sigma_c = limsup_(t->inf) ln\|integral_0^t f\| / t for non-absolutely convergent cases, and sigma_a = limsup ln\|f(t)\|/t for absolute convergence; estimate from a log-linear fit of the envelope of f on the last decade of the record and report the interval of the two.` |
| 1128 | `e866b281` | `Rule` | `Landau-Pringsheim principle` | `for nonnegative f the real point sigma_c is a singularity of F(s); locating it by Pade approximant poles of F around a real expansion point gives sigma_c without ever evaluating the integral near divergence, and a pole of the Pade approximant that is real and nearest to the right identifies the abscissa.` |
| 1129 | `d8d06ae0` | `Rule` | `Ratio of moments estimator` | `for nonnegative f with exponential tail e^(-sigma t), the ratio m_(k+1)/(k m_k) of moments tends to 1/sigma_c, so a plot of that ratio against k gives the abscissa with error 1/k; the estimate breaks for tails dominated by sub-exponential factors t^p.` |
| 1130 | `2ecfb483` | `Rule` | `Strip of analyticity for two-sided transforms` | `for bilateral Laplace integrals the strip a < Re s < b comes from both tails, e.g. f=e^(-t^2) has the entire plane and f=1/(1+t^2) the strip \|Re s\| < 0 only; determine each edge by a one-sided growth fit, and check that the integrals converge at an interior point before use.` |
| 1131 | `efea170e` | `Rule` | `Numerical test for existence of the transform at a point` | `evaluate the truncated integral at T, 2T, 4T; if the values do not stabilise and the increments do not drop at least geometrically, the point lies left of the abscissa and the integral is invalid (not merely hard), a case where all quadrature fails by definition.` |
| 1132 | `6a6ff97c` | `Rule` | `Exponential order from Phragmen-Lindelof` | `if F is analytic in a half plane and bounded there by C/(1+\|s\|^2) then f exists and is continuous of exponential order below the half-plane edge; use to certify the abscissa by bounding F on a vertical line, a common check for transfer functions from circuit simulators.` |
| 1133 | `98d3c35a` | `Rule` | `Relationship of poles and abscissa for rational F` | `the abscissa is the maximum real part among poles, with a pole of order m at a giving f ~ t^(m-1) e^(at); numerical pole location by companion eigenvalues is ill-conditioned for multiple poles, with errors of order eps^(1/m).` |
| 1134 | `e49621e9` | `Rule` | `Bromwich line placement rule` | `the Bromwich line Re s = c must satisfy c > sigma_c with margin; an estimated abscissa with uncertainty delta needs c = sigma_c + max(delta, 1/T) for target time horizon T, a rule used by all inversion algorithms in the inverse catalog (see ROC diagnostics there).` |


#### P11.C09 Multidimensional, Sparse And Stochastic Methods  (leaves 1135..1145, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1135 | `349a31df` | `Rule` | `Tensor-product Gauss-Laguerre for multivariate Laplace transform` | `F(s_1 through s_d) = prod_k (1/s_k) times the sum over index tuples of the products of weights w_(i_k) times f(x_(i_1)/s_1 through x_(i_d)/s_d); cost n^d evaluations, error stays at the one-dimensional level for functions analytic in each variable, impractical beyond d about 5.` |
| 1136 | `8a44853e` | `Rule` | `Smolyak sparse-grid Laplace quadrature` | `combine nested or Gauss-Laguerre rules with Smolyak level l, reducing cost from n^d to O(n (log n)^(d-1)) for functions of bounded mixed derivatives; error O(n^(-r) (log n)^((d-1)(r+1))), losing efficiency when variables are strongly coupled (anisotropic grids help).` |
| 1137 | `36d608eb` | `Rule` | `Quasi-Monte Carlo for random Laplace functionals` | `for E[e^(-s X)] with X=g(U), U uniform in [0,1]^d, a rank-1 lattice rule with n points (component-by-component constructed, product weights) gives error O(n^(-1+delta)) for functions of bounded mixed variation, versus n^(-1/2) for plain Monte Carlo, cost n evaluations; failure when g is unbounded or the integrand has kinks near boundaries.` |
| 1138 | `89b66632` | `Rule` | `Exponential tilting importance sampling` | `for E[e^(-sX)] with X heavy-tailed or rare-event dominated, sample under the tilted measure q_theta(x) proportional to e^(-theta x) p(x) with theta solving the saddle equation; reduces variance by orders of magnitude for s large (Siegmund, Cramer family), diagnostic is the effective sample size above 100.` |
| 1139 | `faf06928` | `Rule` | `Laplace transform of the lognormal distribution` | `no closed form exists; integral exp(-s e^(mu + sigma z)) phi(z) dz is evaluated by Gauss-Hermite after shifting the Gaussian to the saddle z0 where s sigma e^(mu+sigma z0) = -z0 type balance (Asmussen-Jensen-Rojas-Nieto approach), or by Talbot-type contour on the analytic continuation, accuracy 1e-12 with 30 nodes (statement unchecked).` |
| 1140 | `bf5f3587` | `Rule` | `Choudhury-Lucantoni-Whitt multi-dimensional transform inversion pair` | `the d-dimensional forward transform of a probability density along d vertical lines is evaluated via d nested Euler summations with error control by two-level comparison; cost M^d terms (M about 2 times 20), which sets the practical dimension limit near 3 to 4.` |
| 1141 | `d84faa38` | `Rule` | `Fast sparse-matrix Laplace transforms of Markov and phase-type models` | `for phase-type distribution with generator T and initial vector a, F(s) = a (sI - T)^(-1) t0 is evaluated by one sparse solve per s (or one Krylov process serving all s via shift invariance: K_m(T,t0) is independent of s), cost m matrix-vector products for all s on a line.` |
| 1142 | `d3f79aff` | `Rule` | `Krylov subspace method for resolvent b^T (sI - A)^(-1) c` | `build the Lanczos tridiagonal T_m once and evaluate e1^T (sI - T_m)^(-1) e1 for all s at O(m) each, accuracy governed by Gauss-quadrature theory: the error equals the error of an m-node Gauss rule for the spectral measure, exponentially small when s is far from the spectrum.` |
| 1143 | `ddb3306b` | `Rule` | `Randomised moment estimates in high dimension` | `Hutchinson trace estimators with Rademacher vectors approximate trace of (sI - A)^(-1) with variance \|\|resolvent\|\|_F^2, cost p solves for p probes, relative error about 1/sqrt(p) (Hutch++ attains O(1/p) with low-rank deflation).` |
| 1144 | `d1ba3bb4` | `Rule` | `Renewal and queueing transforms with intractable integrals` | `for G/G/1 waiting-time transforms from Pollaczek-Khinchine one solves the Wiener-Hopf factorization numerically by evaluating a contour integral (Abate-Whitt via Spitzer identity) with exponential accuracy, avoiding any need for closed-form service-time transforms.` |
| 1145 | `1ecee33c` | `Rule` | `Stochastic computation of Laplace transform of path functionals` | `E exp(-s integral_0^T V(X_t) dt) is the Feynman-Kac transform solving a PDE; either solve the PDE in s (elliptic problem for resolvent) or simulate paths with control variates, giving cost trade-off 1/eps^2 paths versus 1/eps^(d/2) mesh points.` |


#### P11.C10 Special-Function, Product And Convolution Cases  (leaves 1146..1155, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1146 | `796d0583` | `Rule` | `Laplace transform of a Bessel-family argument t^2` | `L{J_0(a t^2)} has no elementary closed form; use the Mellin-Barnes route F(s) = sum_k (-1)^k (a/2)^(2k) (4k)!/((k!)^2 s^(4k+1)) as an asymptotic Watson series for s large, accurate when a/s^2 small (divergent series, optimum at k about s^2/(4a)).` |
| 1147 | `7306bd8e` | `Rule` | `Erfc and incomplete-gamma products` | `L{erfc(a/(2 sqrt t))} = e^(-a sqrt s)/s is tabulated, while L{erf(sqrt t) t^p} for non-integer p requires hypergeometric 2F1 forms; evaluate with series for \|s\|>1 or by Gauss-Jacobi quadrature in the substituted variable u = sqrt(t).` |
| 1148 | `5c95b2e5` | `Rule` | `Laplace transform of a product f(t) g(t) by exponential-sum surrogate` | `approximate g by a sum of m exponentials and use L{f e^(-u_j t)}(s) = F(s+u_j) so the transform becomes a short sum over a known F; failure when g has oscillation without matching complex u_j, so use a complex exponential fit.` |
| 1149 | `cc153208` | `Rule` | `Laplace transform of the convolution of two data-only functions` | `L{f*g}=F G, so transform each by exact piecewise methods and multiply, avoiding the O(N^2) convolution in the time domain and the aliasing of FFT convolution.` |
| 1150 | `c1511342` | `Rule` | `Laplace transform of f(t)/t and of integrals in t` | `L{f/t} = integral_s^inf F(u) du requires the tail of F to be integrable; if F ~ c/s the integral diverges (f(0) nonzero), a diagnostic of a non-existent transform; compute by integrating F on [s, s+L] and adding the Watson tail.` |
| 1151 | `39476fbf` | `Rule` | `Fox H function route` | `L{ t^(b-1) H^(m,n)_(p,q)(w t^k) } is again a Fox H function with the extra parameter pair (1-b,k) in the numerator list, so fractional-power arguments (stretched exponentials, Mittag-Leffler products) have closed forms in terms of H; numerical evaluation by the Mellin-Barnes integral with Talbot-type contour (Garrappa-Gorenflo style).` |
| 1152 | `b6f3b980` | `Rule` | `Random-sum compound transforms` | `for compound Poisson sums the transform is exp(lambda (phi(s)-1)) with phi the jump transform; when phi has no closed form evaluate phi by quadrature, and use the exp-form to preserve a certified positive-real bound on exponent via interval arithmetic.` |
| 1153 | `bb2c549b` | `Rule` | `Laplace transform of a delayed argument composite f(t-g(t))` | `no rule applies; discretise on a grid and apply exact piecewise weights, or expand g to first order in a time-varying delay and use variable-delay Pade chains (Pade chains of delay length above 10 are ill-conditioned).` |
| 1154 | `7fc8e284` | `Rule` | `Stieltjes function transform of power times log` | `L{t^p ln t} = (Gamma'(p+1) - Gamma(p+1) ln s)/s^(p+1), so any log factors reduce to derivatives of the Gamma function with respect to the exponent; for powers of log use higher derivatives obtained by Taylor jets (complex-step or Faa di Bruno), see derivative catalog jet entries.` |
| 1155 | `1b302d81` | `Rule` | `Compositional rules for subordinated processes` | `if f(t) = integral_0^inf g(u) h(t,u) du the Laplace transform commutes with the subordination, F(s) = integral g(u) H(s,u) du; for Levy subordinators H = e^(-u psi(s)) with psi the Laplace exponent so F(s) = G-hat(psi(s)), a one-line closed form that needs no numerical transform at all.` |


#### P11.C11 Certification And Error Control For Forward Transforms  (leaves 1156..1162, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1156 | `d24ff430` | `Rule` | `Interval arithmetic for the Laplace integral` | `bound the tail by the monotone envelope M e^(-(Re s - a)T)/(Re s - a) and the finite part by validated Gauss-Legendre with an interval remainder from the 2n-th derivative bound, producing a guaranteed enclosure of F(s); cost about 5 to 10 times the unvalidated rule.` |
| 1157 | `1e942c3a` | `Rule` | `Residual check against a known neighbour` | `verify L{f'} = sF - f(0) numerically to the tolerance for the computed F, which independently tests the integrand evaluation and the quadrature rule, with failure of the identity at a given s revealing endpoint or discontinuity mistakes.` |
| 1158 | `c7327c8b` | `Rule` | `A posteriori estimate for adaptive Laplace quadrature` | `the local error estimate is \|G_n - K_(2n+1)\|^(3/2) scaled by the global tolerance factor, accepting a panel when local error is below tol * (panel length / total length); monitor rejected panel count, which above 30% signals a singularity.` |
| 1159 | `9f708058` | `Rule` | `Convergence monitoring of Gauss-Laguerre` | `compare n and 2n results and use the change as a pessimistic error estimate; for non-nested rules each doubling costs full evaluation, so prefer Gauss-Kronrod-Patterson extensions when rules need adaptive nesting (see Patterson rule, NUM).` |
| 1160 | `06dc0d7d` | `Rule` | `Backward error viewpoint for sampled transforms` | `the computed F is the exact transform of a perturbed f with relative perturbation at most the quadrature error divided by the L1 weight, so a transform computed to 1e-10 is acceptable as data for downstream inversion only if the inversion amplification (see inv catalog) times 1e-10 is within the accuracy goal.` |
| 1161 | `b545e556` | `Rule` | `Cross-validation by two unrelated routes` | `compare the Gauss-Laguerre value with a double-exponential value on s in {0.5,2,8} and the Watson large-s series at s=50; disagreement beyond 1e-8 at any point triggers a diagnostic message, typically a mislocated singularity or a mistaken abscissa.` |
| 1162 | `2d297da2` | `Rule` | `Condition number of the forward transform` | `perturbation delta f of relative size e in L1 norm weighted by e^(-sigma t) changes F by at most e times the weighted norm, so the forward map is well-conditioned in the weighted L1 norm, whereas as a map from F-values back to f it is exponentially ill-conditioned (see inverse catalog ill-posedness).` |


#### P11.C12 Software-Independent Standard Routines And Known Failures  (leaves 1163..1170, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1163 | `269693f0` | `Rule` | `QUADPACK QAGI pattern for half lines` | `variable change t = (1-x)/x, 15-point Gauss-Kronrod on panels, Wynn epsilon over panel sums; known failure on oscillatory integrands e^(-st) cos(w t) with w much larger than s, where the epsilon extrapolation gives false confidence; QAWF-type Fourier integrals use integration between zeros plus epsilon.` |
| 1164 | `c05f8b74` | `Rule` | `QUADPACK QAWC and QAWS analogues for singular weights` | `when f has Cauchy-type or algebraic-logarithmic endpoint weights t^p ln t, product integration with modified Chebyshev moments handles them in O(n) per panel without loss; verify by comparing with the double-exponential result.` |
| 1165 | `203a4c1e` | `Rule` | `Double-exponential half-line rule counts` | `a rule with step h=1/8 and about 60 to 80 nodes reaches 1e-10 for e^(-t) type decay; if the integrand decays only algebraically use the variant t = exp(pi/2 sinh u) (the algebraic-decay form) which needs 100 to 200 nodes; failure for oscillatory tails of constant amplitude.` |
| 1166 | `39b36152` | `Rule` | `Counter-example for Gauss-Laguerre` | `f(t) = 1/(1+t^2) at s=1 has poles at t = +-i, so the n-point rule converges only algebraically (error well above 1e-6 for n=20, unchecked numerically) while a double-exponential rule reaches 1e-12 near 60 nodes; analyticity on the half line is not enough, f must be entire or of low growth order.` |
| 1167 | `3a948103` | `Rule` | `Counter-example for the final value theorem: F=1/(s^2+1) gives s F` | `0 as s -> 0 while sin t has no limit, and F=1/(s(s-1)) gives s F -> -1 while f grows like e^t; the theorem needs every pole of sF in the open left half plane, which one pole computation verifies before use.` |
| 1168 | `0be6148e` | `Rule` | `FFT-based transform pitfalls` | `window leakage from truncation (jump at T) gives 1/w tails in F; apply a smooth taper such as sin^2 on the last 10% of the record or subtract the exponential tail model first, accepting bias O(taper width) in the low-frequency part.` |
| 1169 | `88dfd4bf` | `Rule` | `Arbitrary-precision requirement for series methods` | `Watson-type and moment series involve cancellations of size e^(R s) or T^k/k!, so evaluate with working precision of at least digits(goal) + 0.43 R s digits, a rule that is exactly what multiprecision libraries use to give certified values.` |
| 1170 | `9adfc12f` | `Rule` | `Method selection summary for the forward transform: smooth decaying nonoscillatory` | `Gauss-Laguerre n=20 to 40 after scaling; endpoint singular -> generalized Gauss-Laguerre or double-exponential; oscillatory -> Filon or Ooura-Mori; data only -> exact piecewise weights or NUFFT; large s only -> Watson; rational surrogate wanted -> Pade or sum-of-exponentials; irrational symbol -> Oustaloup or diffusive representation; high dimension -> sparse grid or QMC; certified -> interval Gauss with tail bound.` |


#### P11.C13 Quadrature On Special Weights And Half-Line Reformulations (Forward Transform)  (leaves 1171..1182, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1171 | `f438df9a` | `Rule` | `Gauss-Jacobi on a compactified half line` | `substitute u = e^(-t) to map [0,inf) to (0,1] giving F(s) = integral_0^1 u^(s-1) f(-ln u) du, an integral with algebraic endpoint weight u^(s-1) that Gauss-Jacobi with beta = s-1 integrates exactly for polynomial f(-ln u); good for integer s and f polynomial in t, breaks when f(-ln u) has a logarithmic singularity at u=0 (then converges like n^(-2) only).` |
| 1172 | `59317f3f` | `Rule` | `Generalized Gauss-Laguerre via Golub-Welsch cost` | `forming the n by n Jacobi matrix and solving the symmetric tridiagonal eigenproblem costs O(n^2), and weights come from the first components of the eigenvectors squared times mu_0 = Gamma(alpha+1); for n above 100 use the Glaser-Liu-Rokhlin O(n) asymptotic node computation to avoid accumulation of eigenvalue errors.` |
| 1173 | `8d4bdfe7` | `Rule` | `Gauss-Radau on the half line for a known value at the origin` | `fix a node at t=0 (Radau-Laguerre) when f(0+) is known and endpoint accuracy is needed, exact to degree 2n-2, error constant slightly larger than Gauss-Laguerre but removes the dependence on how well the polynomial fits f near the origin.` |
| 1174 | `daf62848` | `Rule` | `Stieltjes-Wigert and Pollaczek type weights for lognormal-like f` | `when f(t) = e^(-(ln t)^2/(2 v)) type, the natural orthogonal polynomials are Stieltjes-Wigert (indeterminate moment problem), so polynomial quadrature in t is non-convergent; transform in ln t and apply Gauss-Hermite or trapezoid, converging geometrically in the log variable.` |
| 1175 | `5af6d49c` | `Rule` | `Trapezoid in the log variable for decaying algebraic-singular f` | `with t = e^x the integral becomes integral e^(x) e^(-s e^x) f(e^x) dx whose integrand has double-exponential decay on the right and e^x on the left, so a truncated trapezoid with 70 to 100 nodes at h=0.25 reaches 1e-10 for algebraic endpoint power behaviour (unchecked count).` |
| 1176 | `829b4ba5` | `Rule` | `Hybrid rule for t^p singular and exponential tail` | `split at t=T0, use generalized Gauss-Laguerre with weight t^p below T0 scaled to the unit interval (Gauss-Jacobi) and Gauss-Laguerre on the tail; the cut location T0 balances n_J and n_L and is typically 2 to 3 mean decay lengths.` |
| 1177 | `0c1f7f35` | `Rule` | `Quadrature with a known jump discontinuity set` | `for f with J jumps at ordered times t_1 through t_J integrate each smooth piece by its own rule (a jump anywhere inside a Gauss panel reduces its convergence to O(n^(-1))), and locate jumps by sorting zero crossings of an indicator or by differencing the data; the Gibbs effect of a missed jump limits accuracy to the jump size over n.` |
| 1178 | `2a343b6a` | `Rule` | `Integration by parts for weakly singular tails` | `raising the power of 1/s via L{f} = f(0)/s + L{f'}/s repeatedly produces an expansion with remainder integral of f^(k) e^(-st)/s^k, valid when f is differentiable k times and gives an error bound \|remainder\| <= sup\|f^(k)\|/s^(k+1) (for f^(k) bounded on [0,inf)) usable as a certified truncation for s large.` |
| 1179 | `36c2cdf6` | `Rule` | `Exponentially weighted Chebyshev-Laguerre mapped quadrature` | `transform t = L (1+y)/(1-y) to the open interval (-1,1) and apply Gauss-Jacobi or Chebyshev on y with map parameter L tuned so the integrand's decay length equals L (Boyd rational Chebyshev TB_n functions), convergence geometric for f analytic in a half plane.` |
| 1180 | `1b8c96e9` | `Rule` | `Clenshaw-Curtis on the mapped half line` | `with t = L(1+y)/(1-y), the nested Clenshaw-Curtis points allow reuse of data by doubling n (cost n+1 new evaluations at each doubling) and an integrated error estimate from coefficient decay; its main limitation is the endpoint y=1 where e^(-st) has an essential-singularity-like cutoff.` |
| 1181 | `76ec0525` | `Rule` | `Adaptive Patterson nested Gauss rule` | `Gauss-Kronrod-Patterson extensions 1-3-7-15-31-63-127-255 points reuse every earlier node, offering degree-of-exactness up to 382 at 255 points and a built-in sequence of error estimates for smooth panels (see Patterson rule in the NUM part).` |
| 1182 | `dda3cce0` | `Rule` | `Multiple s values at once` | `for a family of M Laplace parameters with a common integrand f, use one common set of nodes in t (a quadrature adapted to the worst s) and apply M weight vectors; total cost n evaluations of f plus nM exponentials, which is the main saving over restarting quadrature for each s.` |


#### P11.C14 Series Resummation, Borel And Matching For Transform Asymptotics  (leaves 1183..1194, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1183 | `4949fd36` | `Rule` | `Borel-Laplace summation of a divergent Watson series` | `replace a_n n!/s^(n+1) by the Borel transform B(z) = sum a_n z^n, continue analytically (with Pade) beyond its radius, and recover F by integral_0^inf e^(-s z) B(z) dz along a direction avoiding Stokes rays; accuracy improves from e^(-R s) floor to 1e-10 at small s, failure on the Stokes line where the sum is ambiguous.` |
| 1184 | `4fa10158` | `Rule` | `Pade-Borel and conformal-map Borel for resummation` | `map the Borel plane to the unit disc to move singularities away from the integration path (conformal Borel) and resum by Pade; the cost is a handful of rational evaluations plus one quadrature, giving gains of 4 to 8 digits over optimal truncation for factorially divergent series.` |
| 1185 | `ba705dd3` | `Rule` | `Hyperasymptotic (Berry-Howls) improvement` | `after truncating at the smallest term the remainder is itself a Stieltjes-type integral expressible as a late-term series with smooth Stokes multiplier (terminant); one hyperasymptotic stage reduces the error from e^(-R s) to e^(-2 R s) (standard idea of exponentially improved asymptotics, unchecked).` |
| 1186 | `255ed0ec` | `Rule` | `Smoothing across Stokes lines` | `the Stokes multiplier jumps from 0 to 1 across the Stokes ray in the sense of erfc(sigma), with width sqrt(s); apply Berry smoothing of the multiplier by an error function of width sqrt(s) in the angle, to avoid a discontinuity in the evaluated transform when s crosses the ray.` |
| 1187 | `3e5781d7` | `Rule` | `Matched asymptotics for the transform of a boundary-layer f` | `when f has two scales t ~ eps and t ~ 1, compute F by an inner Watson series (large s) and an outer small-s expansion and join at s about 1/sqrt(eps) using an additive composite, error O(eps) in the overlap, valid for f = g(t) + h(t/eps).` |
| 1188 | `c94258d6` | `Rule` | `Differential-equation based transform of an asymptotic series` | `L{f} satisfies the transformed ODE; find the formal solution at s = infinity (Frobenius with power s^(-nu)) which reproduces the Watson series coefficients in O(n) operations without any integration, preferable when f(t) is only known through an ODE.` |
| 1189 | `1339b269` | `Rule` | `Euler transform for slowly convergent alternating Watson sums` | `replace sum (-1)^k a_k by iterated averages of partial sums (Euler-van Wijngaarden), cutting N terms to about 10 for 10 digits when a_k is smooth and positive; fails when a_k is oscillatory or has logarithmic decay (use Levin u).` |
| 1190 | `7cbbff38` | `Rule` | `Laplace method in several dimensions` | `for integral over R^d of g e^(-s phi), the leading term is g(x0) (2 pi/s)^(d/2) det(Hess phi(x0))^(-1/2) e^(-s phi(x0)), degenerate Hessians (det small) need the Pearcey-type uniform expansion; cost one Newton solve for x0 and one Hessian.` |
| 1191 | `69c53032` | `Rule` | `Uniform asymptotics for coalescing saddles` | `when two critical points merge, replace the Gaussian by an Airy function (Chester-Friedman-Ursell cubic map) so that the expansion remains accurate through the transition, with relative error O(1/s) uniformly (DLMF 2.8).` |
| 1192 | `493cf0cb` | `Rule` | `Asymptotic expansions with algebraic-logarithmic terms` | `for f ~ t^p ln t near 0 the Watson series acquires ln s terms with coefficients from derivatives of the Gamma function; the check is a numeric Richardson estimate of s^(p+1) F(s) against the closed form at s = 10, 20, 40.` |
| 1193 | `41447909` | `Rule` | `Moment-generating function Cramer series` | `for f a probability density, ln F(-s) expansion in cumulants gives a convergent series only within the Cauchy radius of F at the origin; outside, use the saddle-point approximation of the density and Lugannani-Rice formula for tail probabilities (error O(1/n)).` |
| 1194 | `97ba7ab0` | `Rule` | `Spot-checked numerical anchors for the forward transform` | `at s=1 the transform of e^(-t) is 1/2, of cos t is 1/2, and of 1/sqrt(pi t) is 1, so any new quadrature rule is tested first on these three at s in {0.5,1,4}, where the endpoint singular case must converge at the rate predicted for its reformulation.` |


#### P11.C15 Transform By Differential Equations, Matrices And Operators  (leaves 1195..1206, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1195 | `1f02cbbf` | `Rule` | `State augmentation for transforms of ODE solutions` | `when f(t) is the output of x' = A x + g, y = c^T x, the transform is F(s) = c^T (sI - A)^(-1) (x0 + G(s)) and needs no time-domain solve; for nonlinear x' = N(x) augment with the quadrature state q' = e^(-st) f(t), so F(s) = q(infinity) is obtained from one ODE integration to T (with embedded RK pair, FSAL, dense output) at the cost of one solve per s.` |
| 1196 | `940229ea` | `Rule` | `Matrix function Laplace transform` | `L{e^(At)} = (sI - A)^(-1) and L{f(A t)} for entire f is a rational-in-A series; evaluate by Krylov projection of the resolvent (m about 20 to 60) or by contour quadrature of the resolvent on a Hankel contour with 16 to 32 shifted solves, cost m sparse solves, exponential accuracy in the number of nodes.` |
| 1197 | `b4277baa` | `Rule` | `Laplace transform of an operator semigroup` | `for a generator A of a C0-semigroup the Hille-Yosida identity (sI-A)^(-1) = L{T(t)} holds for Re s above the growth bound, so resolvent bounds \|\|(sI-A)^(-1)\|\| <= M/(Re s - w)^k certify the abscissa; non-normal A gives transient growth where the resolvent norm greatly exceeds 1/dist(s,spectrum).` |
| 1198 | `d99dec13` | `Rule` | `Pseudospectral bound for a non-normal system` | `\|\|(sI-A)^(-1)\|\| large on a set near the imaginary axis signals that the abscissa from eigenvalues underestimates transient behaviour; compute the epsilon-pseudospectrum by shifted solves on a grid, with cost one SVD estimate or inverse Lanczos per grid point.` |
| 1199 | `6cf4dc4a` | `Rule` | `Evaluation of F(s) from a PDE` | `for time-dependent PDE u_t = L u with source, the transform U(s,x) solves the elliptic problem (s - L) U = u0 + S, so one spatial discretisation solve per s replaces time stepping; cost is that of a Helmholtz solve with complex shift, for which multigrid or shifted-Laplacian preconditioners keep iteration count independent of mesh size.` |
| 1200 | `f0ae6f6c` | `Rule` | `Transform of a delay differential system` | `for x'(t) = A x(t) + B x(t-tau) the symbol is (sI - A - B e^(-s tau))^(-1); solve through the characteristic matrix with one dense solve per s, and locate the rightmost characteristic root by pseudo-spectral discretisation to read off the abscissa.` |
| 1201 | `1ffc72c0` | `Rule` | `Boundary integral representation of resolvents` | `for exterior Helmholtz and heat problems the Laplace-domain Green function has a closed form; evaluate the layer potentials with fast multipole or fast direct solvers for complex wavenumber, costing O(N log N) per s (see senior PDE catalogs for the integral-equation formulations).` |
| 1202 | `35a6fc88` | `Rule` | `Fast Laplace transform of piecewise-polynomial data by Taylor-jet differentiation` | `when f is given by a short Taylor expansion at each knot, F(s) is a sum over panels of e^(-s t_j) times sums of jet coefficients f_j^(k)/k! times I_k(s,h), where I_k = integral_0^h t^k e^(-st) dt is a lower incomplete gamma function; stable evaluation uses the recurrence in k with starting error e^(-s h) and downward stabilisation for \|s\| h < 1.` |
| 1203 | `10c5fc07` | `Rule` | `Transform of a Green's function expansion by eigenfunctions` | `u(x,t) = sum a_k phi_k(x) e^(-lam_k t) has U(s,x) = sum a_k phi_k(x)/(s+lam_k) with the sum accelerated by the Mittag-Leffler pole-sum rule or by Euler-Maclaurin of the spectral density; truncation at lam_K needs the Weyl-law count K ~ (lam_K)^(d/2).` |
| 1204 | `efde44da` | `Rule` | `Symbolic checking by a second table route` | `compute the same F(s) by rules (shift, scale, derivative, integration) from a related catalog pair and compare numerically at three complex s on a line; the check detects incorrect branch of fractional powers (s^(1/2) principal branch cut along the negative real axis) which is the most common slip.` |
| 1205 | `a862a508` | `Rule` | `Branch conventions for irrational symbols` | `all functions of s (sqrt(s), log s, s^alpha) use the principal branch with cut on (-inf,0]; for inversion the Hankel or Talbot contour must not cross the cut, so a Bromwich-type contour wraps around the origin (see inverse catalog branch cut chapter).` |
| 1206 | `f66f8202` | `Rule` | `Complex-step and jet differentiation of F with respect to s` | `derivatives F^(k)(s) needed for moments and for t^k f transforms are obtained by Cauchy integral on a small circle (trapezoid with 16 to 32 points, exponential accuracy) rather than by finite differences, which lose 8 digits at the second derivative.` |


#### P11.C16 Method Selection By Function Class And Precision Law Summary (Forward Transform)  (leaves 1207..1218, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1207 | `6250d9d0` | `Rule` | `Entire f of low order and decaying` | `Gauss-Laguerre, error super-geometric in n (order-1 growth n=15 reaches double precision); cost n; precision need: none beyond double.` |
| 1208 | `49940d5d` | `Rule` | `f with endpoint power and exponential decay` | `generalized Gauss-Laguerre or Gauss-Jacobi on the compactified variable; algebraic singularities cost no accuracy; verify by n to 2n comparison.` |
| 1209 | `aad5b6f3` | `Rule` | `f oscillatory with frequency much greater than the decay rate` | `Filon, Levin, Ooura-Mori; cost independent of frequency; failure when oscillation phase is nonlinear without stationary phase handling (use Bleistein-Handelsman or Iserles-Norsett).` |
| 1210 | `0afc05e7` | `Rule` | `f algebraic decay (t^(-q), 1 < q < 2)` | `quadrature on [0,T] plus asymptotic tail with c t^(-q) integral; the tail estimate has relative error O(1/T); the abscissa is 0 and the transform is non-analytic at the origin.` |
| 1211 | `6d63ddd1` | `Rule` | `f entire of exponential type larger than the Laplace line` | `the integral diverges; shift the line right until convergent; no numerical quadrature repairs divergence, only analytic continuation of F by Pade from a convergent region.` |
| 1212 | `6ffd6646` | `Rule` | `f known by series only (small t)` | `Watson for large s, then Pade or Borel for moderate s, then two-sided check against quadrature on [0,T] with the tail estimate.` |
| 1213 | `5d246175` | `Rule` | `f a data record` | `exact piecewise weights, NUFFT for irregular, Prony or pencil if an exponential structure is suspected, always with a tail model.` |
| 1214 | `20f5066a` | `Rule` | `Heavy tailed probability density` | `no abscissa to the left of 0; F is not analytic at s=0 and moments are infinite; Karamata and Tauberian estimates relate tail index to the singular expansion (s^alpha with 0<alpha<1 means tail t^(-alpha-1)).` |
| 1215 | `f3846ab1` | `Rule` | `Transform of a sum of N components` | `linearity applied block-wise with block diagonal summation; to keep cost O(N + n M) evaluate each family by its own best rule and add; do not merge into one quadrature, since the worst component sets the node count.` |
| 1216 | `64f3a539` | `Rule` | `Transform of a periodic-modulated decay f(t) = e^(-at) p(t)` | `expand p in Fourier series and use shift rule per harmonic, F(s) = sum c_k/(s+a - i k w); truncation at \|k\| <= K where \|c_K\| < tol, giving a rational surrogate with 2K+1 poles on a vertical line.` |
| 1217 | `c2d254a5` | `Rule` | `Precision law of the finite-difference check at the abscissa` | `when s approaches the abscissa a with Re s - a = d the quadrature needs T of order ln(1/tol)/d, hence n of order T for Gauss-Laguerre; below d of 1e-3 the work grows like 1e3 and a shift-and-analytic-continuation strategy is cheaper.` |
| 1218 | `11377119` | `Rule` | `Number of terms in a Laplace-domain rational surrogate` | `expect p of 8 to 12 poles for 1e-6 in a 3-decade band for a smooth transfer function, p of 40 for 1e-10 over 8 decades with logarithmic spacing; larger p demands multiprecision or barycentric forms to avoid ill-conditioned partial fractions.` |


#### P11.C17 Laplace Transform Validation Anchors And Cost Laws  (leaves 1219..1229, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1219 | `6adbd7cc` | `Rule` | `Known-pair test suite for any new transform routine` | `e^(-t), t^(1/2) (F = sqrt(pi)/(2 s^(3/2))), sin(t)/t (F = arctan(1/s)), J0(t) (F = 1/sqrt(s^2+1)), and erfc(1/(2 sqrt t)) (F = e^(-sqrt s)/s); a routine that passes the first three but fails J0 usually mishandles complex or branch arguments.` |
| 1220 | `8e685070` | `Rule` | `Order law for Gauss-Laguerre versus double-exponential` | `for entire f Gauss-Laguerre error decreases faster than any geometric rate, while double-exponential decays like exp(-c N/ln N) and sinc like exp(-c sqrt N); at equal node count of 60 the typical ranking for entire smooth f is Gauss-Laguerre best, for endpoint singular f double-exponential best.` |
| 1221 | `c39be071` | `Rule` | `Cost law for NUFFT line evaluation versus direct` | `N samples and M frequencies cost O(N M) direct and O(N log N + M log(1/eps)) fast, break-even near N M about 1e5 in practice (platform dependent, unchecked).` |
| 1222 | `8186fa25` | `Rule` | `Dependence of FFT-based transform accuracy on the shift sigma` | `the aliasing error scales like e^(-sigma T)-type tail at the right end and e^(sigma T) amplification of noise at the left in the inverse direction; in the forward direction pick sigma at least a few multiples of the decay rate so the record decays by 1e-12 by T.` |
| 1223 | `c4ada6f1` | `Rule` | `Sampling-theorem condition for FFT transform` | `F(sigma + i w) for \|w\| up to W requires sample spacing h <= pi/W; for a signal with content beyond W the transform near W is contaminated by folded content with magnitude of the tail of F above W, estimated by the decay of the last 10% of spectral values.` |
| 1224 | `bbca2d7d` | `Rule` | `Complexity of rational surrogate construction` | `vector fitting costs O(N p^2) per iteration (N samples, p poles), AAA costs O(N p^3) total, Loewner costs O(N^3) in the worst case with randomised SVD reducing to O(N k^2); choose AAA when F is smooth with few features and vector fitting for multi-port data.` |
| 1225 | `1ece8c37` | `Rule` | `Test of positivity and passivity of a fitted F` | `check Re F(i w) >= 0 on a fine grid or Hamiltonian eigenvalues for positive-real certificates, and the fitted poles in the left half plane; non-passive fits cause blow-ups in later transient simulation, so enforcement (Gustavsen-Semlyen perturbation) is part of the method.` |
| 1226 | `91861867` | `Rule` | `Reporting convention for numerical forward transforms` | `always return F, the abscissa estimate used, the tail bound, and the two-method difference, so downstream inversion knows the usable accuracy; entries without these are untrusted.` |
| 1227 | `98eeedd4` | `Rule` | `Precision floor of numerical forward transforms` | `absolute error is at least eps_machine * integral e^(-sigma t) \|f\| dt because of rounding in the sum, not smaller than 1e-16 times the L1 norm; for F with small values compared to its L1 norm (strong cancellation in oscillatory f) the relative error is eps times that ratio.` |
| 1228 | `f0c61faf` | `Rule` | `Relation to discrete catalogs` | `the discrete counterpart (Z-transform via e^(sT) = z, sampled-data and starred transform, bilinear map s = (2/T)(z-1)/(z+1)) is treated in the discrete-laplace catalog; this part gives the continuous fallbacks and refers to its chapters for the sampled-data aliasing law F*(s) = (1/T) sum_k F(s + i 2 pi k/T).` |
| 1229 | `342080fb` | `Rule` | `Link to Fourier fallbacks` | `the forward Laplace transform on the line Re s = sigma is the Fourier transform of e^(-sigma t) f(t), so the entries of FB_fourier (oscillatory quadrature, Filon, NUFFT, windowing and aliasing laws) apply with the damping shift; this catalog adds only the abscissa handling and the half-line reformulations.` |


# 17. REGENERATION
Rebuild `.vlt` from `laplace-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
