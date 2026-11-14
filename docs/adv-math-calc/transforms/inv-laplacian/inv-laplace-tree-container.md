# INVERSE LAPLACE TREE CONTAINER — `InvLaplaceTree` (`$std::tree::inv_laplace`) : A FROZEN, ASYNC-ACCESSIBLE BROMWICH / RESIDUE RULE TREE OVER `inv-laplace-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::inv_laplace` of the **`std-graph-tree`** package (`$default` scope), complementing `$std::tree::laplace` and `$std::tree::inv_fourier`.
- **NOTE**: Its leaves are **exactly the 920 entries** of [`inv-laplace-transforms.md`](./inv-laplace-transforms.md) (747 table rows + 173 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given an s-domain transform `F(s)` (and ROC), what is its time-domain signal `f(t)`, what partial-fraction / residue / branch-cut / Talbot-Bromwich method applies, and how does it handle causal vs bilateral ROC strips?"*

```mermaid
flowchart LR
    CAT["inv-laplace-transforms.md<br/>(920 entries)"] --> BLD["InvLaplaceTreeBuilder"] --> VILT[".vilt (mmap, CRC32C)"] --> TREE["InvLaplaceTree"] --> EMIT["InvLaplaceEmitter / TalbotBromwich"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **7 Parts**, **10 Chapters**, **37 Groups**, **920 Leaves** (173 rules + 747 rows), **55 branch records**.
- Total Hot Index (Tier 0): **17880 B (~17.5 KiB)**; Cold (Tier 4): 14720 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: InvLaplaceKind : u8 { StructuralRule = 0, PartialFraction = 1, DelayShift = 2, BranchCutSpecial = 3, MatrixResolvent = 4, TalbotNumeric = 5 }
$struct: InvLaplaceLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: InvLaplaceBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: InvLaplaceLeafCold { u32 expr_str_off; u32 ilt_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, BROMWICH/TALBOT EMISSION & `.vilt` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`InvLaplaceEpochGuard`); `.vilt` magic `"VILT"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8173..E8180`)
```vetra
$struct: $state_iltree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_iltree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_iltree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_iltree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_iltree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_iltree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_iltree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "inv_laplace_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_iltree_empty;
    $transition: ($from <- &$state_iltree_empty,          $to <- &$state_iltree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_iltree_ingesting; }
    $transition: ($from <- &$state_iltree_ingesting,      $to <- &$state_iltree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_iltree_canonicalizing; }
    $transition: ($from <- &$state_iltree_canonicalizing, $to <- &$state_iltree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_iltree_phf_building; }
    $transition: ($from <- &$state_iltree_phf_building,   $to <- &$state_iltree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_iltree_frozen_ready; }
    $transition: ($from <- &$state_iltree_empty,          $to <- &$state_iltree_mmap_readonly,  $guard <- (vilt_opened == true))            { $current_state <- &$state_iltree_mmap_readonly; }
    $transition: ($from <- &$state_iltree_mmap_readonly,  $to <- &$state_iltree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_iltree_corrupted; }
}
$struct: InvLaplaceRuleNotFound        { u32 code <- 8173u; str error_id <- "E8173"; str head; str message; }
$struct: InvLaplaceROCMissing          { u32 code <- 8174u; str error_id <- "E8174"; u32 leaf; str message; }
$struct: InvLaplaceCatalogCorruptError { u32 code <- 8180u; str error_id <- "E8180"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, InvLaplaceKind },
    $struct: { InvLaplaceLeafHot, InvLaplaceBranchRecord, InvLaplaceLeafCold,
               $state_iltree_empty, $state_iltree_ingesting, $state_iltree_canonicalizing, $state_iltree_phf_building, $state_iltree_frozen_ready, $state_iltree_mmap_readonly, $state_iltree_corrupted,
               InvLaplaceRuleNotFound, InvLaplaceROCMissing, InvLaplaceCatalogCorruptError },
    $stmac:  { inv_laplace_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`derivatives.md`](../grad/derivatives.md), [`integrals.md`](../integral/integrals.md), [`fourier-transforms.md`](../fourier/fourier-transforms.md), [`laplace-transforms.md`](../laplacian/laplace-transforms.md), [`inv-laplace-transforms.md`](./inv-laplace-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations & Bromwich Inversion** | 0 | 66 | 66 |
| P01.C01 | Core Inverse Laplace Rules | 0 | 18 | 18 |
| P01.C02 | Inverse Laplace Transforms Table | 18 | 66 | 48 |
| **P02** | **ADVANCED** | 66 | 485 | 419 |
| P02.C01 | Advanced Inverse Laplace & Numerical Bromwich Rules | 66 | 72 | 6 |
| P02.C02 | Inverted Catalog Pairs (all F(s) -> f(t) from laplace-transforms.md) | 72 | 485 | 413 |
| **P03** | **PDE, MATRIX, AND STOCHASTIC INVERSE LAPLACE** | 485 | 491 | 6 |
| P03.C01 | Domain-Specific Inverse Laplace Table | 485 | 491 | 6 |
| **P04** | **BROMWICH INVERSION THEORY, CONDITIONS, AND RESIDUE METHODS** | 491 | 543 | 52 |
| P04.C01 | Bromwich Integral Conditions And Contour Deformation | 491 | 543 | 52 |
| **P05** | **EXTENDED INVERSE LAPLACE PAIR TABLES (NUMERICALLY CHECKED)** | 543 | 823 | 280 |
| P05.C01 | Extended Inverse Laplace Pair Table | 543 | 823 | 280 |
| **P06** | **NUMERICAL INVERSION OF THE LAPLACE TRANSFORM** | 823 | 887 | 64 |
| P06.C01 | Numerical Inversion Algorithms, Parameters, and Error Behaviour | 823 | 861 | 38 |
| P06.C02 | Inverse Problems, Regularisation, And Completely Monotone Recognition | 861 | 887 | 26 |
| **P07** | **INVERSION RECIPES, DISTRIBUTIONAL INVERSES, AND CHANGE-OF-VARIABLE RULES** | 887 | 920 | 33 |
| P07.C01 | Residue Recipes, Distributional Inverses, And Variable Substitutions | 887 | 920 | 33 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `inv-laplace-transforms.md`, 1001 lines, SHA-256 `a29820b0addd9c873624129a52c10a2e3faed78e4201aa720da561bb7f5173ec` |
| Table rows parsed | 747 |
| Rule lines parsed | 173 |
| **Leaves emitted below** | **920** |
| Source pipe-lines accounted for | 784 = 747 rows + 173 rule rows + 4 header rows + 4 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 920 of 920 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations & Bromwich Inversion  (leaves 0..65)


#### P01.C01 Core Inverse Laplace Rules  (leaves 0..17, 18 leaves)

*Source note*: Convention: Bromwich Inversion L**(-1){F(s)}(t) = f(t) = (1/(2*pi*i)) * integral(c - i*inf..c + i*inf) F(s) * e**(s*t) ds, where c > sigma_0 lies in the ROC. For t < 0 (unilateral), f(t) = 0; for bilateral, ROC strip sigma_1 < c < sigma_2 determines causal (right-sided) vs anti-causal (left-sided) parts.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `70ac5d57` | `Rule` | `Linearity: L**(-1){a*F(s) + b*G(s)}(t)` | `a*f(t) + b*g(t)` |
| 1 | `ac762abc` | `Rule` | `Bromwich Contour Integral: L**(-1){F(s)}(t)` | `(1/(2*pi*i)) * lim_(T->inf) integral(c-i*T..c+i*T) F(s)*e**(s*t) ds (c > sigma_0)` |
| 2 | `5b1e009a` | `Rule` | `Cauchy Residue Inversion (meromorphic F(s)): L**(-1){F(s)}(t)` | `sum_(k) Res(F(s)*e**(s*t), s = s_k) * H(t)` |
| 3 | `03d8dfa6` | `Rule` | `First Shift (s-Shift -> Exponential Modulation): L**(-1){F(s - a)}(t)` | `e**(a*t) * f(t)` |
| 4 | `06bab659` | `Rule` | `Second Shift (Exponential Delay -> Time Shift): L**(-1){e**(-a*s) * F(s)}(t)` | `f(t - a) * H(t - a) (a >= 0)` |
| 5 | `042a58e0` | `Rule` | `Time Scaling: L**(-1){F(a*s)}(t)` | `(1/a) * f(t / a) (a > 0)` |
| 6 | `849e236c` | `Rule` | `s-Multiplication (Time Differentiation): L**(-1){s*F(s) - f(0-)}(t)` | `f'(t)` |
| 7 | `e2e3cef4` | `Rule` | `s-Division (Time Integration): L**(-1){F(s) / s}(t)` | `integral(0-..t) f(tau) dtau` |
| 8 | `efe6865f` | `Rule` | `s-Differentiation: L**(-1){F^(n)(s)}(t)` | `(-t)**n * f(t)` |
| 9 | `808ed6a9` | `Rule` | `s-Integration: L**(-1){integral(s..inf) F(u) du}(t)` | `f(t) / t` |
| 10 | `d115bef1` | `Rule` | `Product in s (Time Convolution): L**(-1){F(s) * G(s)}(t)` | `(f * g)(t) = integral(0..t) f(tau)*g(t - tau) dtau` |
| 11 | `7a1f5525` | `Rule` | `Partial Fractions (Simple Real Pole): L**(-1){A / (s - r)}(t)` | `A * e**(r*t) * H(t)` |
| 12 | `cc2aabab` | `Rule` | `Partial Fractions (Repeated Pole order m): L**(-1){A / (s - r)**m}(t)` | `A * t**(m-1) / (m-1)! * e**(r*t) * H(t)` |
| 13 | `afe3f6f7` | `Rule` | `Partial Fractions (Complex Conjugate Poles): L**(-1){(A*s + B) / ((s + a)**2 + w**2)}(t)` | `e**(-a*t) * (A*cos(w*t) + ((B - A*a)/w)*sin(w*t)) * H(t)` |
| 14 | `6245e1a1` | `Rule` | `Improper Rational (deg P >= deg Q): polynomial division P(s)/Q(s) = sum c_k*s**k + R(s)/Q(s)` | `sum c_k*delta^(k)(t) + L**(-1){R(s)/Q(s)}(t)` |
| 15 | `f5a4a537` | `Rule` | `Post-Widder Real Inversion Formula: f(t)` | `lim_(k->inf) ((-1)**k / k!) * (k / t)**(k+1) * F^(k)(k / t)` |
| 16 | `deaf57ff` | `Rule` | `Lerch's Uniqueness Theorem: L{f} = L{g} on Re(s) > sigma_0` | `f(t) = g(t) almost everywhere for t >= 0` |
| 17 | `d30dabc5` | `Rule` | `Fourier Inversion Specialization` | `when c = 0 is in ROC, Bromwich integral reduces to (1/(2*pi)) * integral(-inf..inf) F(i*w)*e**(i*w*t) dw` |


#### P01.C02 Inverse Laplace Transforms Table  (leaves 18..65, 48 leaves)

| ord | key | kind | expression | inverse laplace transform f(t) |
|---:|:---|:---|:---|:---|
| | | | **Constants, poles, powers, and delays** | |
| 18 | `340ca71c` | `Row` | `1` | `delta(t)` |
| 19 | `f7099755` | `Row` | `e**(-a*s) (a >= 0)` | `delta(t - a)` |
| 20 | `fb10c170` | `Row` | `s**n (n >= 0 integer)` | `delta^(n)(t)` |
| 21 | `76b1e10a` | `Row` | `1 / s (Re(s) > 0)` | `1 = H(t)` |
| 22 | `6d0d6432` | `Row` | `e**(-a*s) / s (Re(s) > 0)` | `H(t - a)` |
| 23 | `544a8b44` | `Row` | `1 / s**2 (Re(s) > 0)` | `t * H(t)` |
| 24 | `0fc6eea6` | `Row` | `1 / s**(n+1) (n >= 0 integer, Re(s) > 0)` | `t**n / n! * H(t)` |
| 25 | `4ad3d25c` | `Row` | `1 / s**p (p > 0 real, Re(s) > 0)` | `t**(p - 1) / Gamma(p) * H(t)` |
| 26 | `9456254b` | `Row` | `1 / sqrt(s) (Re(s) > 0)` | `1 / sqrt(pi * t) * H(t)` |
| 27 | `25e3b33b` | `Row` | `1 / s**(3/2) (Re(s) > 0)` | `2 * sqrt(t / pi) * H(t)` |
| 28 | `a7239d8e` | `Row` | `(1 - e**(-s*T)) / s` | `rect((t - T/2) / T) (pulse on [0, T])` |
| 29 | `92859d35` | `Row` | `(1 / s) * tanh(s*T / 4)` | `Square wave (period T, +-1)` |
| | | | **Exponentials and rational poles** | |
| 30 | `209ae128` | `Row` | `1 / (s - a) (Re(s) > Re(a))` | `e**(a*t) * H(t)` |
| 31 | `a390e83a` | `Row` | `1 / (s - a) (Re(s) < Re(a), bilateral)` | `-e**(a*t) * H(-t)` |
| 32 | `dc579431` | `Row` | `1 / (s + a) (Re(s) > -Re(a))` | `e**(-a*t) * H(t)` |
| 33 | `54dd24d0` | `Row` | `1 / (s - a)**2 (Re(s) > Re(a))` | `t * e**(a*t) * H(t)` |
| 34 | `2e4b7f11` | `Row` | `1 / (s - a)**(n+1) (Re(s) > Re(a))` | `t**n / n! * e**(a*t) * H(t)` |
| 35 | `bf5861aa` | `Row` | `1 / (s + a)**p (p > 0)` | `t**(p-1) * e**(-a*t) / Gamma(p) * H(t)` |
| 36 | `60c2fa7b` | `Row` | `1 / ((s - a)*(s - b)) (a != b)` | `(e**(a*t) - e**(b*t)) / (a - b) * H(t)` |
| 37 | `9c960661` | `Row` | `s / ((s - a)*(s - b)) (a != b)` | `(a*e**(a*t) - b*e**(b*t)) / (a - b) * H(t)` |
| 38 | `5176c088` | `Row` | `2*a / (a**2 - s**2) (-a < Re(s) < a, bilateral)` | `e**(-a*\|t\|)` |
| 39 | `9b86d104` | `Row` | `sqrt(pi/a) * e**(s**2 / (4*a)) (bilateral)` | `e**(-a*t**2)` |
| | | | **Logarithms and branch cuts** | |
| 40 | `addfcc5e` | `Row` | `-ln(s) / s - gamma_E / s` | `ln(t) * H(t)` |
| 41 | `289abb7a` | `Row` | `ln((s + a) / (s + b))` | `(e**(-b*t) - e**(-a*t)) / t * H(t)` |
| 42 | `05a25d00` | `Row` | `ln((s**2 + a**2) / s**2)` | `2 * (1 - cos(a*t)) / t * H(t)` |
| 43 | `71c7ae1a` | `Row` | `ln((s + a) / (s - a)) (Re(s) > \|a\|)` | `2 * sinh(a*t) / t * H(t)` |
| | | | **Trigonometric and damped oscillatory** | |
| 44 | `1b419e25` | `Row` | `1 / (s**2 + w**2)` | `sin(w*t) / w * H(t)` |
| 45 | `6b676b2b` | `Row` | `s / (s**2 + w**2)` | `cos(w*t) * H(t)` |
| 46 | `e6a6f1ee` | `Row` | `1 / ((s + a)**2 + w**2)` | `e**(-a*t) * sin(w*t) / w * H(t)` |
| 47 | `fb221369` | `Row` | `(s + a) / ((s + a)**2 + w**2)` | `e**(-a*t) * cos(w*t) * H(t)` |
| 48 | `b19833f6` | `Row` | `2*w*s / (s**2 + w**2)**2` | `t * sin(w*t) * H(t)` |
| 49 | `4afed028` | `Row` | `(s**2 - w**2) / (s**2 + w**2)**2` | `t * cos(w*t) * H(t)` |
| 50 | `6f785665` | `Row` | `1 / (s**2 + w**2)**2` | `(sin(w*t) - w*t*cos(w*t)) / (2*w**3) * H(t)` |
| 51 | `99028db3` | `Row` | `atan(w / s)` | `sin(w*t) / t * H(t)` |
| | | | **Hyperbolic** | |
| 52 | `2656d4a6` | `Row` | `1 / (s**2 - a**2) (Re(s) > \|a\|)` | `sinh(a*t) / a * H(t)` |
| 53 | `b3369ad4` | `Row` | `s / (s**2 - a**2) (Re(s) > \|a\|)` | `cosh(a*t) * H(t)` |
| 54 | `1c81d583` | `Row` | `1 / ((s + b)**2 - a**2)` | `e**(-b*t) * sinh(a*t) / a * H(t)` |
| 55 | `f6aa5c3b` | `Row` | `(s + b) / ((s + b)**2 - a**2)` | `e**(-b*t) * cosh(a*t) * H(t)` |
| | | | **Special functions and diffusion kernels** | |
| 56 | `d07bd069` | `Row` | `1 / sqrt(s**2 + a**2)` | `J_0(a*t) * H(t)` |
| 57 | `578c0dd1` | `Row` | `(sqrt(s**2 + a**2) - s)**n / sqrt(s**2 + a**2)` | `a**n * J_n(a*t) * H(t)` |
| 58 | `e3955f60` | `Row` | `1 / sqrt(s**2 - a**2) (Re(s) > \|a\|)` | `I_0(a*t) * H(t)` |
| 59 | `9efa141b` | `Row` | `e**(-a * sqrt(s)) (a > 0)` | `a * e**(-a**2 / (4*t)) / (2*sqrt(pi)*t**(3/2)) * H(t)` |
| 60 | `ae62f45a` | `Row` | `e**(-a * sqrt(s)) / s (a >= 0)` | `erfc(a / (2*sqrt(t))) * H(t)` |
| 61 | `716e0a89` | `Row` | `e**(-a * sqrt(s)) / sqrt(s) (a >= 0)` | `e**(-a**2 / (4*t)) / sqrt(pi*t) * H(t)` |
| 62 | `3c11c77a` | `Row` | `e**(s**2 / (4*a**2)) * erfc(s / (2*a)) / s` | `erf(a*t) * H(t)` |
| 63 | `ad716a8a` | `Row` | `s**(alpha - 1) / (s**alpha + a)` | `E_alpha(-a * t**alpha) * H(t) (Mittag-Leffler)` |
| 64 | `f34a7d60` | `Row` | `(s - 1)**n / s**(n+1)` | `L_n(t) * H(t) (Laguerre polynomial)` |
| 65 | `97b66687` | `Row` | `atan(1/s) / s` | `Si(t) * H(t)` |


### Part P02 — ADVANCED  (leaves 66..484)


#### P02.C01 Advanced Inverse Laplace & Numerical Bromwich Rules  (leaves 66..71, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 66 | `7e5ddbc5` | `Rule` | `Matrix Resolvent Inversion: L**(-1){(s*I - A)**(-1)}(t)` | `e**(t*A) * H(t) (via spectral / Cayley-Hamilton / Pade)` |
| 67 | `b0b28529` | `Rule` | `LTI Transfer Matrix Inversion: L**(-1){C*(s*I - A)**(-1)*B + D}(t)` | `C * e**(t*A) * B * H(t) + D * delta(t)` |
| 68 | `1b077f96` | `Rule` | `Fractional Power Inversion (alpha > 0): L**(-1){s**(-alpha) * F(s)}(t)` | `I**alpha f(t) = (1/Gamma(alpha)) * integral(0..t) (t - tau)**(alpha-1) * f(tau) dtau` |
| 69 | `e6da1d6f` | `Rule` | `Talbot Contour Deformation` | `deform Bromwich line Re(s)=c into parabolic/cotangent contour wrapping negative real axis for O(e**(-alpha*N)) convergence` |
| 70 | `b4e68a6e` | `Rule` | `Gaver-Stehfest Real-Axis Algorithm` | `f(t) ≈ (ln(2)/t) * sum_(k=1..2M) V_k * F(k*ln(2)/t)` |
| 71 | `9b7f785f` | `Rule` | `Fourier-Series (Weeks / Dubner-Abate) Inversion` | `f(t) ≈ (e**(c*t)/T) * (F(c)/2 + sum_(k=1..N) Re(F(c + i*k*pi/T)*e**(i*k*pi*t/T)))` |


#### P02.C02 Inverted Catalog Pairs (all F(s) -> f(t) from laplace-transforms.md)  (leaves 72..484, 413 leaves)

| ord | key | kind | expression | inverse laplace transform f(t) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 72 | `165c7404` | `Row` | `1, all s in C` | `delta(t)` |
| 73 | `b6d65e6c` | `Row` | `e**(-a*s), all s in C` | `delta(t - a) (a >= 0)` |
| 74 | `1657d780` | `Row` | `s**n, all s in C` | `delta^(n)(t)` |
| 75 | `58d4fce3` | `Row` | `1 / s, Re(s) > 0` | `1 = H(t) (unit step)` |
| 76 | `4409c54b` | `Row` | `e**(-a*s) / s, Re(s) > 0` | `H(t - a) (a >= 0)` |
| 77 | `7b035ff9` | `Row` | `1 / s**2, Re(s) > 0` | `t (unit ramp)` |
| 78 | `89e318da` | `Row` | `n! / s**(n+1), Re(s) > 0` | `t**n (n >= 0 integer)` |
| 79 | `f208cacf` | `Row` | `Gamma(p + 1) / s**(p+1), Re(s) > 0` | `t**p (p > -1 real)` |
| 80 | `9bcaed02` | `Row` | `sqrt(pi / s), Re(s) > 0` | `1 / sqrt(t)` |
| 81 | `3a6c9dc4` | `Row` | `sqrt(pi) / (2 * s**(3/2)), Re(s) > 0` | `sqrt(t)` |
| 82 | `22c4fd42` | `Row` | `(1 - e**(-s*T)) / s, all s` | `rect((t - T/2) / T) (pulse on [0, T])` |
| 83 | `55d5343c` | `Row` | `(1 / s) * tanh(s*T / 4), Re(s) > 0` | `Square wave (period T, +-1)` |
| 84 | `2ec8c8e5` | `Row` | `1/(T*s**2) - e**(-s*T)/(s*(1 - e**(-s*T))), Re(s) > 0` | `Sawtooth wave (period T, t/T mod 1)` |
| 85 | `4b5f378d` | `Row` | `1 / (s - a), Re(s) > Re(a)` | `e**(a*t)` |
| 86 | `e066fd8e` | `Row` | `1 / (s + a), Re(s) > -Re(a)` | `e**(-a*t)` |
| 87 | `d5985e35` | `Row` | `1 / (s - a)**2, Re(s) > Re(a)` | `t * e**(a*t)` |
| 88 | `a7678622` | `Row` | `n! / (s - a)**(n+1), Re(s) > Re(a)` | `t**n * e**(a*t)` |
| 89 | `4f694af4` | `Row` | `Gamma(p + 1) / (s + a)**(p+1), Re(s) > -Re(a)` | `t**p * e**(-a*t) (p > -1)` |
| 90 | `3f440ac6` | `Row` | `(1/2)*sqrt(pi/a)*e**(s**2/(4*a))*erfc(s/(2*sqrt(a))), all s` | `e**(-a*t**2) (causal, a > 0)` |
| 91 | `aadb9e83` | `Row` | `sqrt(pi/a) * e**(s**2 / (4*a)), all s` | `e**(-a*t**2) (bilateral, a > 0)` |
| 92 | `dc1c944d` | `Row` | `2*a / (a**2 - s**2), -a < Re(s) < a` | `e**(-a*\|t\|) (bilateral, a > 0)` |
| 93 | `0b0fae86` | `Row` | `1 / ((s - a)*(s - b)), Re(s) > max(Re(a), Re(b))` | `(e**(a*t) - e**(b*t)) / (a - b)` |
| 94 | `1e720ed8` | `Row` | `-(ln(s) + gamma_E) / s, Re(s) > 0` | `ln(t)` |
| 95 | `9700b5a3` | `Row` | `((ln(s) + gamma_E)**2 + pi**2/6) / s, Re(s) > 0` | `ln(t)**2` |
| 96 | `0ff868ce` | `Row` | `(n! / s**(n+1)) * (H_n - gamma_E - ln(s)), Re(s) > 0` | `t**n * ln(t)` |
| 97 | `487dcf42` | `Row` | `e**(a*s) * E_1(a*s) / s, Re(s) > 0` | `ln(1 + t/a) (a > 0)` |
| 98 | `96630e02` | `Row` | `w / (s**2 + w**2), Re(s) > 0` | `sin(w*t)` |
| 99 | `d4cdb286` | `Row` | `s / (s**2 + w**2), Re(s) > 0` | `cos(w*t)` |
| 100 | `58f4773b` | `Row` | `w / ((s + a)**2 + w**2), Re(s) > -Re(a)` | `e**(-a*t) * sin(w*t)` |
| 101 | `67cd8198` | `Row` | `(s + a) / ((s + a)**2 + w**2), Re(s) > -Re(a)` | `e**(-a*t) * cos(w*t)` |
| 102 | `699e434b` | `Row` | `2*w*s / (s**2 + w**2)**2, Re(s) > 0` | `t * sin(w*t)` |
| 103 | `b76628c1` | `Row` | `(s**2 - w**2) / (s**2 + w**2)**2, Re(s) > 0` | `t * cos(w*t)` |
| 104 | `1c1cf84e` | `Row` | `atan(w / s), Re(s) > 0` | `sin(w*t) / t` |
| 105 | `c0e226a4` | `Row` | `2*w**2 / (s * (s**2 + 4*w**2)), Re(s) > 0` | `sin(w*t)**2` |
| 106 | `719674f5` | `Row` | `(s**2 + 2*w**2) / (s * (s**2 + 4*w**2)), Re(s) > 0` | `cos(w*t)**2` |
| 107 | `474afbc4` | `Row` | `a / (s**2 - a**2), Re(s) >` | `sinh(a*t)` |
| 108 | `2774dd92` | `Row` | `s / (s**2 - a**2), Re(s) >` | `cosh(a*t)` |
| 109 | `3399180a` | `Row` | `a / ((s + b)**2 - a**2), Re(s) >` | `e**(-b*t) * sinh(a*t)` |
| 110 | `f89c41a2` | `Row` | `(s + b) / ((s + b)**2 - a**2), Re(s) >` | `e**(-b*t) * cosh(a*t)` |
| 111 | `cf7bac2e` | `Row` | `(1/(2*a))*(psi((s+2*a)/(4*a)) - psi(s/(4*a))) - 1/s, Re(s) > 0` | `tanh(a*t)` |
| 112 | `6455a00e` | `Row` | `(1/(2*a))*(psi((s+3*a)/(4*a)) - psi((s+a)/(4*a))), Re(s) > -a` | `sech(a*t)` |
| 113 | `f10c3da3` | `Row` | `t` |  |
| 114 | `c423d023` | `Row` | `1 / s, Re(s) > 0; bilateral: 2/s on imaginary axis P.V.` | `sign(t) (causal = 1)` |
| 115 | `76a812ac` | `Row` | `e**(-s) / (s * (1 - e**(-s))), Re(s) > 0` | `floor(t)` |
| 116 | `469cd49f` | `Row` | `1 / (s * (1 - e**(-s))), Re(s) > 0` | `ceil(t)` |
| 117 | `f10444d2` | `Row` | `1/s**2 - e**(-s)/(s*(1 - e**(-s))), Re(s) > 0` | `frac(t) = t - floor(t)` |
| 118 | `6a929ce8` | `Row` | `1 / sqrt(s**2 + a**2), Re(s) >` | `J_0(a*t) (Bessel 1st kind)` |
| 119 | `b8c904ee` | `Row` | `(sqrt(s**2 + a**2) - s)**n / (a**n * sqrt(s**2 + a**2)), Re(s) >` | `J_n(a*t) (n >= 0)` |
| 120 | `a787e696` | `Row` | `1 / sqrt(s**2 - a**2), Re(s) >` | `I_0(a*t) (Modified Bessel)` |
| 121 | `9ae92016` | `Row` | `(s - sqrt(s**2 - a**2))**n / (a**n * sqrt(s**2 - a**2)), Re(s) >` | `I_n(a*t) (n >= 0)` |
| 122 | `00ea7eed` | `Row` | `acosh(s / a) / sqrt(s**2 - a**2) (s > a > 0)` | `K_0(a*t)` |
| 123 | `612e21db` | `Row` | `(1 / s) * e**(s**2 / (4*a**2)) * erfc(s / (2*a)), Re(s) > 0` | `erf(a*t)` |
| 124 | `2f36d441` | `Row` | `sqrt(a) / (s * sqrt(s + a)), Re(s) > 0` | `erf(sqrt(a*t))` |
| 125 | `b10cbe5a` | `Row` | `(1 / s) * e**(-a * sqrt(s)), Re(s) > 0` | `erfc(a / (2*sqrt(t))) (a >= 0)` |
| 126 | `5f83054a` | `Row` | `(1 / s) * atan(1 / s), Re(s) > 0` | `Si(t)` |
| 127 | `c0b2c5a0` | `Row` | `-ln(1 + s**2) / (2 * s), Re(s) > 0` | `Ci(t)` |
| 128 | `6855a0b1` | `Row` | `-ln(1 + s/a) / s, Re(s) > 0` | `Ei(-a*t) (a > 0)` |
| 129 | `afaa6b99` | `Row` | `(s - 1)**n / s**(n+1), Re(s) > 0` | `L_n(t) (Laguerre polynomial)` |
| 130 | `04f0e4ed` | `Row` | `s**(alpha - 1) / (s**alpha + a), Re(s) >` | `E_alpha(-a*t**alpha) (Mittag-Leffler)` |
| 131 | `3886e06c` | `Row` | `s**n * F(s) - sum_(k=0..n-1) s**(n-1-k) * f^(k)(0-)` | `f^(n)(t)` |
| 132 | `bd415b97` | `Row` | `(-1)**n * F^(n)(s)` | `t**n * f(t)` |
| 133 | `58a4c66e` | `Row` | `n! / (s - a)**(n+1)` | `t**n * e**(a*t)` |
| 134 | `f34a7d60` | `Row` | `(s - 1)**n / s**(n+1)` | `L_n(t)` |
| 135 | `7b035ff9` | `Row` | `1 / s**2, Re(s) > 0` | `ReLU(t) = max(0, t) (causal)` |
| 136 | `6e66586a` | `Row` | `sum_(n=0..inf) (-1)**n / (s + n) = (1/(2*s)) + ... (digamma form), Re(s) > 0` | `sigmoid s(t) (causal)` |
| 137 | `ed54e3b5` | `Row` | `1/s**2 + sum_(n=1..inf) (-1)**(n-1) / (n*(s + n)), Re(s) > 0` | `Softplus(t) = ln(1 + e**t) (causal)` |
| 138 | `7b035ff9` | `Row` | `1 / s**2, Re(s) > 0` | `ELU(t) (causal = t)` |
| 139 | `e317b4ee` | `Row` | `lambda / (s + lambda), Re(s) > -lambda` | `Exponential(lambda) PDF` |
| 140 | `3073dd00` | `Row` | `(beta / (s + beta))**alpha, Re(s) > -beta` | `Gamma(alpha, beta) PDF` |
| 141 | `de0fdb55` | `Row` | `e**(-mu*s + (1/2)*sigma**2*s**2), all s` | `Normal(mu, sigma) PDF (bilateral)` |
| 142 | `093f67c5` | `Row` | `e**(lambda * (e**(-s) - 1)), all s` | `Poisson(lambda) PMF (discrete)` |
| 143 | `5d36170e` | `Row` | `(e**(-a*s) - e**(-b*s)) / (s*(b - a)), all s` | `Uniform(a, b) PDF (0 <= a < b)` |
| 144 | `db6d8bbb` | `Row` | `E[e**(-s*X_t)] = e**(-t * Psi(s)), Re(s) >= 0` | `Levy subordinator X_t (Laplace exponent Psi)` |
| 145 | `984d8720` | `Row` | `(s*I - A)**(-1), Re(s) > alpha(A)` | `e**(t*A) (matrix exponential)` |
| 146 | `ef035f22` | `Row` | `s*(s**2*I + A**2)**(-1) / A*(s**2*I + A**2)**(-1)` | `cos(t*A) / sin(t*A) (matrix)` |
| 147 | `fb31424c` | `Row` | `1 / sqrt(s), Re(s) > 0` | `1 / sqrt(pi*t)` |
| 148 | `fb455a1c` | `Row` | `1 / s**(3/2), Re(s) > 0` | `2 * sqrt(t / pi)` |
| 149 | `f4209b86` | `Row` | `e**(-a*sqrt(s)) / sqrt(s), a >= 0` | `e**(-a**2 / (4*t)) / sqrt(pi*t)` |
| 150 | `6aca8ecc` | `Row` | `e**(-a*sqrt(s)), a > 0` | `a * e**(-a**2 / (4*t)) / (2*sqrt(pi)*t**(3/2))` |
| 151 | `449e7535` | `Row` | `sqrt(pi)*a / (2*s**(3/2)) * e**(-a**2 / (4*s))` | `sin(a*sqrt(t))` |
| 152 | `430dde7d` | `Row` | `e**(-a**2 / (4*s)) / sqrt(s)` | `cos(a*sqrt(t)) / sqrt(pi*t)` |
| 153 | `c9216b84` | `Row` | `Gamma(n + 1/2) / s**(n + 1/2)` | `t**(n - 1/2)` |
| 154 | `f0ab12cd` | `Row` | `(1/2) * ln((s + a) / (s - a)), Re(s) >` | `sinh(a*t) / t` |
| 155 | `646beb1b` | `Row` | `ln((s - b) / (s - a)), Re(s) > max(a, b)` | `(e**(a*t) - e**(b*t)) / t` |
| 156 | `098e6b7a` | `Row` | `(1/2) * ln((s**2 + b**2) / (s**2 + a**2)), Re(s) > 0` | `(cos(a*t) - cos(b*t)) / t` |
| 157 | `d47ddae0` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ReLU` | `ReLU (=ReLUActivation): max(0,z); z=ai*x+bi` |
| 158 | `5c2a4c0a` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ELU` | `ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi` |
| 159 | `8a3847b6` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SLU` | `SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi` |
| 160 | `120472b2` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ReSP` | `ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi` |
| 161 | `cda4de65` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PReNU` | `PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi` |
| 162 | `d882e262` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for NLReLU` | `NLReLU: log(a*max(0,z)+1); z=ai*x+bi` |
| 163 | `c4cc163d` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SineReLU` | `SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi` |
| 164 | `00f6227b` | `Row` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for MinSin` | `MinSin: sin(z) if z>=0 else z; z=ai*x+bi` |
| 165 | `45729c73` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for VLU` | `VLU: max(0,z)+a*sin(b*z); z=ai*x+bi` |
| 166 | `4ca48625` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for SoftModT` | `SoftModT: z*tanh(z/a); z=ai*x+bi` |
| 167 | `4156476d` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for SigLU` | `SigLU: z if z>=0 else tanh(z); z=ai*x+bi` |
| 168 | `3cfb6d17` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SaRa` | `SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi` |
| 169 | `d4afd29e` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for REU` | `REU: z if z>=0 else a*z*exp(z); z=ai*x+bi` |
| 170 | `edcd8fc2` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ADA` | `ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi` |
| 171 | `5b7f0bfa` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LADA` | `LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi` |
| 172 | `2c045c08` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for OAF` | `OAF: max(0,z)+z*sigma(z); z=ai*x+bi` |
| 173 | `ba7ef540` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FlattedTSwish` | `FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi` |
| 174 | `c57daec5` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePU` | `RePU: z**p if z>=0 else 0; z=ai*x+bi` |
| 175 | `127b00a4` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LogLU` | `LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage)` |
| 176 | `7f75b7b8` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for Sigmoid` | `Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta)` |
| 177 | `9f58d2a9` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GainSigmoidActivation` | `GainSigmoidActivation: gain/(1+alpha*exp(-beta*x))` |
| 178 | `6c0dc750` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for Tanh` | `Tanh / TanhActivation: gain*tanh(a*x+b)` |
| 179 | `5580c154` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ArcTanActivation` | `ArcTanActivation: gain*atan(a*x+b)` |
| 180 | `c770a7f0` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SigmoidAlgebraic` | `SigmoidAlgebraic: sigma(t)` |
| 181 | `479db4bb` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TripleStateSigmoidActivation` | `TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` |
| 182 | `08424a40` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SRSActivation` | `SRSActivation: x/(x/a+exp(-x/b))` |
| 183 | `b57d49ee` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SCActivation` | `SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a` |
| 184 | `154209da` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for HexpoActivation` | `HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1)` |
| 185 | `a2117991` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SincSigmoid` | `SincSigmoid: sin(sigma(x))/sigma(x)` |
| 186 | `1a897876` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SigmoidGumbelActivation` | `SigmoidGumbelActivation: sigma(x)*exp(-exp(-x))` |
| 187 | `65b6f22e` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for NewSigmoidActivation` | `NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x))` |
| 188 | `0f3ddb61` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RootASigmoidActivation` | `RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x)))` |
| 189 | `55dbcd7a` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LogLogActivation` | `LogLogActivation / Gompertz: exp(-exp(-x))` |
| 190 | `6fd8832b` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for CLogLogActivation` | `CLogLogActivation: 1-exp(-exp(-x))` |
| 191 | `ac1fd6da` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for CLogLogMActivation` | `CLogLogMActivation: 1-sc*exp(-pw*exp(-x))` |
| 192 | `0e2b4330` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SechSigActivation` | `SechSigActivation: (x+1/cosh(x))*sigma(x)` |
| 193 | `4774f970` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PSechSigActivation` | `PSechSigActivation: (x+a/cosh(x+a))*sigma(x)` |
| 194 | `ff83a5e6` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TanhSigActivation` | `TanhSigActivation: (x+tanh(x))*sigma(x)` |
| 195 | `78168726` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PTanhSigActivation` | `PTanhSigActivation: (x+a*tanh(x+a))*sigma(x)` |
| 196 | `7904662b` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MSAF` | `MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3)` |
| 197 | `36900a5c` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RootSigActivation` | `RootSigActivation: a*x/(1+sqrt(1+(a*x)**2))` |
| 198 | `cba2c885` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for VariantRootSigActivation` | `VariantRootSigActivation: x/(abs(x)+a)` |
| 199 | `f0b07de3` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for StretchedExponential` | `StretchedExponential: exp(-abs(x)**beta)` |
| 200 | `0c4427a2` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for BetaSoftplus` | `BetaSoftplus: log(1+exp(bb*x))/bb` |
| 201 | `c4572f80` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for AlgebraicSigmoid` | `AlgebraicSigmoid: x/sqrt(1+x**2)` |
| 202 | `c9076686` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for S3` | `S3: sigma(x) if x<0 else x/(1+abs(x))` |
| 203 | `cc076b3f` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for S4` | `S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x)` |
| 204 | `262fe49b` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SILU` | `SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta)` |
| 205 | `573b3c5e` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for GainSILUActivation` | `GainSILUActivation: x*gain/(1+alpha*exp(-beta*x))` |
| 206 | `d91b977c` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GELU` | `GELU / GELUActivation (erf): x*Phi(u)` |
| 207 | `eb0d31e6` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for GELUActivation` | `GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3)))` |
| 208 | `b04a7d53` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GELUActivation` | `GELUActivation (sigmoid approx): x*sigma(1.702*x)` |
| 209 | `d7e82700` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SGELUActivation` | `SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2)))` |
| 210 | `15c707ac` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for CaLUActivation` | `CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b` |
| 211 | `9ab0e0de` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LaLUActivation` | `LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b` |
| 212 | `44ec4187` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for CoLUActivation` | `CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b` |
| 213 | `45bf1c99` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TripleStateSwishActivation` | `TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` |
| 214 | `b0ee83ac` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GeneralizedSwishActivation` | `GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b` |
| 215 | `28f1890b` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ExponentialSwishActivation` | `ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b` |
| 216 | `681023ef` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for DerivativeSigmoidActivation` | `DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b` |
| 217 | `711948d1` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for GiSHActivation` | `GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b` |
| 218 | `ccb34e92` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for LogishActivation` | `LogishActivation: z*log(1+sigma(z)); z=a*x+b` |
| 219 | `46e8e112` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LogLogishActivation` | `LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b` |
| 220 | `76c3c318` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ExpExpishActivation` | `ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b` |
| 221 | `c3d545aa` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SelfArctanActivation` | `SelfArctanActivation: z*atan(z); z=a*x+b` |
| 222 | `e9acdad2` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PLogishActivation` | `PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b` |
| 223 | `2374ae57` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for PhishActivation` | `PhishActivation: z*tanh(z*Phi(z)); z=a*x+b` |
| 224 | `42cb418a` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SuishActivation` | `SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b` |
| 225 | `dbbade51` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for TSReLUActivation` | `TSReLUActivation: z*tanh(sigma(z)); z=a*x+b` |
| 226 | `41a173c3` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for TBSReLUActivation` | `TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b` |
| 227 | `4390e282` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for LogSigmoidActivation` | `LogSigmoidActivation: log(sigma(z)); z=a*x+b` |
| 228 | `f83625c7` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for dSiLUActivation` | `dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b` |
| 229 | `86b4b08e` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for DoubleSiLUActivation` | `DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b` |
| 230 | `d5459114` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MSiLUActivation` | `MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b` |
| 231 | `758e9797` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TSiLUActivation` | `TSiLUActivation: tanh(z*sigma(z)); z=a*x+b` |
| 232 | `c5178978` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ASiLUActivation` | `ASiLUActivation: atan(z*sigma(z)); z=a*x+b` |
| 233 | `a0c42d17` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SwATActivation` | `SwATActivation: z*sigma(atan(z)); z=a*x+b` |
| 234 | `7c0ee176` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for RSechActivation` | `RSechActivation: z/cosh(z); z=a*x+b` |
| 235 | `8aba8fcb` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for LiSHTActivation` | `LiSHTActivation: z*tanh(z); z=a*x+b` |
| 236 | `eb189020` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SoftPlusActivation` | `SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b` |
| 237 | `81750a24` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SmishActivation` | `SmishActivation: a*zz*tanh(log(1+sigma(b*zz)))` |
| 238 | `4a6585f1` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MishActivation` | `MishActivation: z*tanh(log(1+exp(z))); z=a*x+b` |
| 239 | `09ec8f2f` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhExpActivation` | `TanhExpActivation: z*tanh(exp(z)); z=a*x+b` |
| 240 | `c5d492cc` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SerfActivation` | `SerfActivation: z*erf(log(1+exp(z))); z=a*x+b` |
| 241 | `617128b9` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EANAFActivation` | `EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b` |
| 242 | `91d434b3` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SinSigActivation` | `SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b` |
| 243 | `11b8c064` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SiELUActivation` | `SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b` |
| 244 | `8fd70cff` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for MaxSig` | `MaxSig: max(x, sigma(x))` |
| 245 | `f0801b17` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ThLU` | `ThLU: x if x >= 0 else tanh(x/2)` |
| 246 | `58fcfeb7` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for DiffELU` | `DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x))` |
| 247 | `548df308` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SELU` | `SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326` |
| 248 | `d27e0751` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RSigELU` | `RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1` |
| 249 | `7165260f` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RSigELUD` | `RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1` |
| 250 | `65646c94` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for HardReLUE` | `HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1` |
| 251 | `2ca5772b` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ELiSH` | `ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x)` |
| 252 | `dfdd90ad` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for HardELiSH` | `HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1)` |
| 253 | `376bc509` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for LSReLU` | `LSReLU: x/(1+\` |
| 254 | `dfaa739f` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for EACU` | `EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \` |
| 255 | `b61d1d68` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for LReLU` | `LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0` |
| 256 | `c245f901` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for IpLU` | `IpLU: x for x >= 0 else 1/(1+\` |
| 257 | `c1b4de61` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PoLU` | `PoLU: x for x >= 0 else (1-x)**(-a)` |
| 258 | `eee27578` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SoftmaxActivation` | `SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k)` |
| 259 | `5f026eae` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for BetaSoftmaxActivation` | `BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k)` |
| 260 | `7027531d` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SoftMax2d` | `SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map` |
| 261 | `11344492` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SoftMin` | `SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k)` |
| 262 | `a8714cba` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for LogSumExp` | `LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x)` |
| 263 | `3f06c36b` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Sparsemax` | `Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\` |
| 264 | `2cc24f0d` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Entmax1_5` | `Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1` |
| 265 | `e863f220` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for EntmaxBisect` | `EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection)` |
| 266 | `9d0cc507` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SQMAX` | `SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10)` |
| 267 | `bd499fc0` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SoftPlus` | `SoftPlus: ln(1 + e**x)` |
| 268 | `b9588929` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for Exponential` | `Exponential: e**(-x)` |
| 269 | `0a7d2d99` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ETanh` | `ETanh: a*e**x*tanh(x)` |
| 270 | `45753731` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Symexp` | `Symexp: sign(x)*(e**\` |
| 271 | `a5b417fa` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LAF` | `LAF: 1 + sign(x)*ln(\` |
| 272 | `cd043990` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for LogCosh` | `LogCosh: ln(cosh(x))` |
| 273 | `f6c2ad08` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GudermannianFunction` | `GudermannianFunction: (2/pi)*atan(sinh(x))` |
| 274 | `0263c522` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Arctid` | `Arctid: atan(x)**2 - x` |
| 275 | `c12be90b` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for CombHSine` | `CombHSine: sinh(a*x) + asinh(a*x)` |
| 276 | `9f321592` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ModifiedArcSinh` | `ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\` |
| 277 | `3284c7fd` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for HyperSinh` | `HyperSinh: sinh(x)/3 for x > 0 else x**3/4` |
| 278 | `4987da43` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for HcLSH` | `HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x` |
| 279 | `039e2bda` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for HybridReLUSigmoid` | `HybridReLUSigmoid: relu(x) + x*sigma(x)` |
| 280 | `6ebfef93` | `Row` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for Snake` | `Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha` |
| 281 | `66b62b1d` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SBAF` | `SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1)` |
| 282 | `2c818fc7` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PUAF` | `PUAF: \` |
| 283 | `1cff408f` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ArandaOrdaz` | `ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a)` |
| 284 | `d9f965c2` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for PMAF` | `PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4)` |
| 285 | `7e1d1c54` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for PRBF` | `PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \` |
| 286 | `b912433c` | `Row` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for Polyexp` | `Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i` |
| 287 | `9e0cf553` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for Wave` | `Wave: (1 - x**2)*e**(-a*x**2)` |
| 288 | `1f8b1ccb` | `Row` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for NCU` | `NCU: x - x**3` |
| 289 | `77fcabbd` | `Row` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for SPOCU` | `SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3` |
| 290 | `5a80ebb4` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for Probit` | `Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x)` |
| 291 | `25322872` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Logit` | `Logit: ln(x/(1-x))` |
| 292 | `26c760ce` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SmoothHardTanh` | `SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta` |
| 293 | `f15ecc0f` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for NIPUNA` | `NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0` |
| 294 | `017f5652` | `Row` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for Sinc` | `Sinc: sin(pi*x)/(pi*x), f(0)=1` |
| 295 | `b8e6031e` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for MexicanHatTanh` | `MexicanHatTanh: tanh(x)*cos(omega*x)` |
| 296 | `26b77491` | `Row` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for WaveletActivation` | `WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t)` |
| 297 | `30a38cc0` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for UniversalQuantumActivation` | `UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u}` |
| 298 | `f640e636` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MultiQuadratic` | `MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e]` |
| 299 | `089593b8` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for InverseMultiQuadratic` | `InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e]` |
| 300 | `6e25b3fa` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ChaoticActivations` | `ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1)` |
| 301 | `b6fb9b53` | `Row` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ChaoticActivations` | `ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim)` |
| 302 | `b6fb9b53` | `Row` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ChaoticActivations` | `ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim)` |
| 303 | `019eb5ff` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ECTR` | `ECTR: mode regular: max(tanh(ln(\` |
| 304 | `a2d3fcf6` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for KDAC` | `KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w)` |
| 305 | `438de51a` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for kWTA` | `kWTA: x_i if i in topk(x, k, dim) else 0` |
| 306 | `15ec0808` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for VBAF` | `VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim)` |
| 307 | `d576cffb` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for VAFSplineInterpolationAF` | `VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i` |
| 308 | `b0331310` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for DY_ReLU` | `DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i` |
| 309 | `e92341fd` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RandNNAcT` | RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \ |
| 310 | `f054bbe9` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for KernelAcT` | `KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function)` |
| 311 | `a309f344` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for EIS_General` | `EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed` |
| 312 | `a8e3c93e` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for EIS1` | `EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6)` |
| 313 | `a7e3c7ab` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for EIS2` | `EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6)` |
| 314 | `0f874f42` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EIS3` | `EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6)` |
| 315 | `4ff30df2` | `Row` | `fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalAdaptiveAF` | `FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k` |
| 316 | `679532d7` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalSoftPlus` | `FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z))` |
| 317 | `2888b223` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for FractionalTanh` | `FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z)` |
| 318 | `8db3a887` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalSILU1` | `FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0)` |
| 319 | `8eb3aa1a` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalSILU2` | `FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z)` |
| 320 | `a449b5cf` | `Row` | `fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalGELU1` | `FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2)))` |
| 321 | `a549b762` | `Row` | `fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalGELU2` | `FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z)` |
| 322 | `b4919261` | `Row` | `fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for FractionalELU` | `FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1)` |
| 323 | `34cf4505` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for FractionalALU` | `FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale` |
| 324 | `0a901247` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FractionalReLU` | `FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element` |
| 325 | `60ad25b9` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FractionalLReLU` | `FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5` |
| 326 | `acbd732d` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FractionalPReLU` | `FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5` |
| 327 | `564d9931` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ApproxFractionalALU` | `ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element` |
| 328 | `1ce34be6` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for LAAF` | `LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused` |
| 329 | `24898b2a` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for NeuronAdaptiveAF` | `NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d` |
| 330 | `2b5ea8cc` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SpecialNAF` | `SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f` |
| 331 | `2c4df3f1` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MTLU` | `MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i)` |
| 332 | `0e702ff7` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for CPN` | `CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call)` |
| 333 | `fb851a45` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for Variant_CPN` | `Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU)` |
| 334 | `92e042ef` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LuTU` | `LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s` |
| 335 | `f3707e93` | `Row` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for Variant_LuTU` | `Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j` |
| 336 | `930c5609` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Maxout` | `Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1)` |
| 337 | `d26be962` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Maxout_` | `Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0)` |
| 338 | `43d89de7` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ABU` | `ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N)` |
| 339 | `cc917da4` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MoGU_` | `MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0)` |
| 340 | `968650c5` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MinMaxABU` | `MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a` |
| 341 | `fe0a10e6` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for TCA` | `TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i` |
| 342 | `512522a6` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for TCAv2` | `TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i` |
| 343 | `88f46171` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for APAF` | `APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization)` |
| 344 | `3e7df045` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GABU` | `GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i` |
| 345 | `5518cf71` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for DeepKroneckerNN` | `DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i` |
| 346 | `5479754b` | `Row` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for RowdyAF` | `RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j` |
| 347 | `61c18967` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SLAF` | SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i |
| 348 | `9f39ace7` | `Row` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for ChPAF` | `ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i` |
| 349 | `4fcbf0ac` | `Row` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for LPAF` | `LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i` |
| 350 | `1284d750` | `Row` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for HPAF` | `HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i` |
| 351 | `79ee1992` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for MoGU` | `MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i` |
| 352 | `fb5103a2` | `Row` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for FourierSeries` | `FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency)` |
| 353 | `111859f3` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PAU` | `PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i` |
| 354 | `4cce49a8` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SafePAU` | `SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i))` |
| 355 | `86e2e31b` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RPAU` | `RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b` |
| 356 | `9328234f` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ERA` | `ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator)` |
| 357 | `91229fd6` | `Row` | `finite rational polynomial in 1/s (sum k!*a_k / s**(k+1)), ROC Re(s) > 0 for OPAU` | `OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i)` |
| 358 | `38491b63` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SafeOPAU` | `SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU)` |
| 359 | `4401c56d` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ARBF` | `ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate)` |
| 360 | `445301f6` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PGELU` | `PGELU: y = x*Phi(x/a), per-element a` |
| 361 | `8383c2d1` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for GEU` | `GEU: y = Phi(x/a), per-element a (Gaussian error unit)` |
| 362 | `bbe8a41a` | `Row` | `fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for SGT` | `SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents` |
| 363 | `0ff0e63f` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for MeLU` | `MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j` |
| 364 | `aec6f2c4` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for APLU` | `APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s` |
| 365 | `a62fb665` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for APALU` | `APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i` |
| 366 | `cc05dff5` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SPLASH` | `SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s` |
| 367 | `22166e38` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for MBA` | `MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases)` |
| 368 | `ec8e041d` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SIAF` | `SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element)` |
| 369 | `699a47ca` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SplineInterpolationAF` | `SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF)` |
| 370 | `3220c7f6` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TruG` | `TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned` |
| 371 | `3d5ca53b` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ARiA` | `ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params` |
| 372 | `0c3af6d2` | `Row` | `fractional-order Laplace s**alpha * F_base(s) - initial-value terms, ROC Re(s) > 0 for MWF` | `MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d` |
| 373 | `4f10bbf3` | `Row` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ExpCos` | `ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered)` |
| 374 | `124f6386` | `Row` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for AdaptiveGabor` | `AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi` |
| 375 | `4bf0feaa` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for IterativeRefractoryReLU` | `IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l` |
| 376 | `c60321e1` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for RefractoryReLU` | `RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t` |
| 377 | `053d523a` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for OGAB` | `OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear` |
| 378 | `4d58be26` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for RationalTanh5_4` | `RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant)` |
| 379 | `90b951b6` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for AdACT` | `AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0)` |
| 380 | `2b696bb2` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for MetaACON` | `MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16` |
| 381 | `4f0c67e4` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for PReLU` | `PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU)` |
| 382 | `f828035f` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for FunPReLU` | `FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m)` |
| 383 | `3187aa99` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SAU` | `SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel` |
| 384 | `01a5741d` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SMU` | `SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2` |
| 385 | `321afdc3` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ErfReLU` | `ErfReLU: x if x>=0 else a*erf(x)` |
| 386 | `603b947a` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for RMAF` | `RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed` |
| 387 | `5fefa37f` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for PVLU` | `PVLU: relu(x) + a*sin(b*x)` |
| 388 | `0f93900c` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for HexaReLU` | `HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar` |
| 389 | `84552170` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for NParameterSplineReLU` | `NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar` |
| 390 | `a89e8386` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SoftExponential` | `SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code)` |
| 391 | `8ac10555` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PDELU` | `PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned` |
| 392 | `f332a65d` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EDELU` | `EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned` |
| 393 | `ac605e7a` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for PELU` | `PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned` |
| 394 | `ea9c5699` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for AdaptiveCombinationReLU` | `AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x)` |
| 395 | `1a65e327` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePSKU` | `RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent)` |
| 396 | `0a6e18bc` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePSHU` | `RePSHU: 2*x - RePSKU(x) if x>=b else 0` |
| 397 | `78cac872` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for RePSU` | `RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned` |
| 398 | `a4a6b4f1` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PFPLUS` | `PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside` |
| 399 | `af7ef95d` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ReLTanh` | `ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5]` |
| 400 | `c700938c` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for BLU` | `BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1)` |
| 401 | `a974fdbf` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ReBLU` | `ReBLU: BLU(x) if x>0 else 0` |
| 402 | `f3fd8731` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for AOAF` | `AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed` |
| 403 | `877f5380` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for DReLU` | `DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x` |
| 404 | `64bd6975` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ChaoticReLU` | `ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s)` |
| 405 | `b016a9e3` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for AELU` | `AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar` |
| 406 | `ad550fa4` | `Row` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for SAVEInspiredSin` | `SAVEInspiredSin: a*sin(b*x+c)` |
| 407 | `bd1cbdd4` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for SAVEInspiredExp` | `SAVEInspiredExp: a*e**(b*x)` |
| 408 | `de98539a` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for SAVEInspiredPow` | `SAVEInspiredPow: a*x**(1-b)` |
| 409 | `5d24af7b` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredPowReLU` | `SAVEInspiredPowReLU: a*relu(x)**b` |
| 410 | `f25f7e23` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SAVEInspiredExpSig` | `SAVEInspiredExpSig: e**x/(1+e**(-a*x))` |
| 411 | `5565e1ab` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredLinDiv` | `SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d))` |
| 412 | `8ca35081` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredFuncReLU` | `SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations` |
| 413 | `6737fea1` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SAVEInspiredReluFunc` | `SAVEInspiredReluFunc: relu(f_1(x)*f_2(x))` |
| 414 | `20224c4e` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for AdaptiveSigmoid` | `AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2` |
| 415 | `46d8cb35` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ASSF` | `ASSF: sigma(a*x)` |
| 416 | `cca131a8` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhSoft` | `TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped)` |
| 417 | `a858cb18` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for TanhSoft1` | `TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1` |
| 418 | `bbc1156e` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhSoft2` | `TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8` |
| 419 | `bcc11701` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for TanhSoft3` | `TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1` |
| 420 | `1108fd35` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PSF` | `PSF: sigma(x)**m` |
| 421 | `aea1dadd` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GRA` | `GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8` |
| 422 | `1fe71e23` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for TunedSoftmax` | `TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x)` |
| 423 | `1f6074ab` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LNORM` | `LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim` |
| 424 | `4e0accfa` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GLSoftmax` | `GLSoftmax: softmax(LNORM(x)) over dim` |
| 425 | `20d229d7` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for PNORM` | `PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim` |
| 426 | `dc2ac0de` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GPSoftmax` | `GPSoftmax: softmax(PNORM(x)) over dim` |
| 427 | `cd1a2788` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for FunctionalSoftMax` | `FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8)` |
| 428 | `31cad3c3` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MSRF` | `MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus)` |
| 429 | `9584e58d` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for StepPlus` | `StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus)` |
| 430 | `facd6a36` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for BipolarPlus` | `BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus)` |
| 431 | `606b2ca1` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SReLUPlus` | `SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned` |
| 432 | `143b32b9` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for TSAFPlus` | `TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned` |
| 433 | `7f113b2f` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for HardShrinkPlus` | `HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned` |
| 434 | `326a6ba2` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MeLUPlus` | `MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned` |
| 435 | `94434a69` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ELUPlus` | `ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed` |
| 436 | `87167ccd` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SignReLU` | `SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps)` |
| 437 | `da6356cd` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for SignReLUPlus` | `SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps)` |
| 438 | `9163630a` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for MishPlus` | `MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps)` |
| 439 | `3b288640` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for AdaptiveSwish` | `AdaptiveSwish: x*sigma(a*x) (uses ASSF)` |
| 440 | `622dec58` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ACON_B` | `ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x` |
| 441 | `ab2062db` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ACORN_C` | `ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x` |
| 442 | `fb981a4a` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for PATS` | `PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned` |
| 443 | `911da46f` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for AQuLU` | `AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6)` |
| 444 | `f94abe5d` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SinLU` | `SinLU: (x + a*sin(b*x))*sigma(x)` |
| 445 | `19ef673f` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ErfAct` | `ErfAct: x*erf(a*e**(b*x))` |
| 446 | `68c15206` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for PSerf` | `PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded)` |
| 447 | `a07a0cf7` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for Swim` | `Swim: 0.5*x*(1 + a*x/sqrt(1+x**2))` |
| 448 | `dd047d7a` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ComplexActivation` | `ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase` |
| 449 | `907e7e8c` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ModReLU` | `ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned` |
| 450 | `7c14238a` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for zReLU` | `zReLU: z if 0<=arg(z)<=pi/2 else 0` |
| 451 | `44cdbefc` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexSigmoid` | `ComplexSigmoid: 1/(1+e**(-z)) (holomorphic)` |
| 452 | `ad94972e` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ComplexTanh` | `ComplexTanh: sinh(z)/cosh(z) (holomorphic)` |
| 453 | `b0c82167` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexSiLU` | `ComplexSiLU: z*sigma(z) (holomorphic)` |
| 454 | `0c71d4a4` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexSoftplus` | `ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold)` |
| 455 | `c4bcaa65` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexMish` | `ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus)` |
| 456 | `2b9b6244` | `Row` | `causal Laplace via (psi((s+2)/4) - psi(s/4))/2 - 1/s, ROC Re(s) > 0 for ComplexGELU` | `ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option)` |
| 457 | `80a8511b` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for ComplexSoftsign` | `ComplexSoftsign: z/(1+abs(z))` |
| 458 | `9afcdf4e` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexGLU` | `ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b)` |
| 459 | `d6c287d6` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for ComplexLogSigmoid` | `ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log)` |
| 460 | `bc5771f8` | `Row` | `rational s/(s**2+w**2) and w/(s**2+w**2) terms, ROC Re(s) > 0 for ComplexSinc` | `ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire)` |
| 461 | `63491959` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ComplexSoftmax` | `ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept)` |
| 462 | `7885933d` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ComplexLogSoftmax` | `ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0)` |
| 463 | `e1f26f30` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ComplexCustomStringActivationLayer` | `ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k` |
| 464 | `ee564417` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for ConvolutionActivation` | `ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out)` |
| 465 | `ffed530c` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GatedLinearUnits` | `GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f)` |
| 466 | `48cbd423` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GLUActivation` | `GLUActivation: f1(x1)*f2(x2)` |
| 467 | `db8c57fa` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for GTUActivation` | `GTUActivation: tanh(x1)*sigma(x2)` |
| 468 | `939966b7` | `Row` | `causal piecewise-polynomial Laplace: sum e**(-s*t_k)*(c0/s + c1/s**2 + ...), ROC Re(s) > 0 for ReGLUActivation` | `ReGLUActivation: x1*relu(x2)` |
| 469 | `9102751b` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for GEGLUActivation` | `GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable)` |
| 470 | `97ac5535` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SwiGLUActivation` | `SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable)` |
| 471 | `d5005211` | `Row` | `erfc/exponential-shifted rational or Gaussian-erfc Laplace transform, ROC Re(s) > sigma_0 for EGLUActivation` | `EGLUActivation: x1*e**(-x2**2)` |
| 472 | `c0aa6d8a` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for LiGLUActivation` | `LiGLUActivation: x1*x2 (bilinear)` |
| 473 | `fae9dd9e` | `Row` | `causal Laplace via geometric series in e**(-x) (digamma/polygamma/Hurwitz zeta in s, ROC Re(s) > 0); bilateral strip 0 < Re(s) < 1 for SEGLUActivation` | `SEGLUActivation: sigma(x1)*e**(x2)` |
| 474 | `bac7a916` | `Row` | `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t)*e**(-s*t) dt (Gauss-Laguerre quadrature if non-elementary), ROC Re(s) > sigma_0 for CustomStringActivationLayer` | `CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k` |
| 475 | `611f1af4` | `Row` | `sum_(k=0..n) a_k * k! / s**(k+1), Re(s) > 0` | `Polynomial sum_(k=0..n) a_k * t**k` |
| 476 | `afaa6b99` | `Row` | `(s - 1)**n / s**(n+1), Re(s) > 0` | `Laguerre L_n(t)` |
| 477 | `1359b107` | `Row` | `(sqrt(s**2 + a**2) - s)**n / (a**n * sqrt(s**2 + a**2))` | `Bessel J_n(a*t)` |
| 478 | `33573759` | `Row` | `(s*I - A)**(-1), Re(s) > max Re(lambda(A))` | `Matrix exponential e**(t*A)` |
| 479 | `5e578715` | `Row` | `Y(s) = C*(s*I - A)**(-1)*B * U(s)` | `LTI system y(t) = integral(0..t) C*e**((t-tau)*A)*B*u(tau) dtau` |
| 480 | `87c3a574` | `Row` | `discrete bilateral Laplace-Mellin transform of sum a_n * delta(t - ln n)` | `Dirichlet series sum a_n * n**(-s) (t = ln n)` |
| 481 | `02defc71` | `Row` | `Z-transform X(z) evaluated at z = e**(s*T)` | `Sampled signal sum x[n]*delta(t - n*T)` |
| 482 | `180b7c24` | `Row` | `integral(0..inf) f(t) * e_(-s)(sigma(t), 0) Delta t` | `Time-scale Laplace transform L_T{f}(s)` |
| 483 | `dbb48b25` | `Row` | `E[e**(-s*W_t)] = e**((1/2)*t*s**2)` | `Brownian motion W_t (bilateral/MGF)` |
| 484 | `41566d42` | `Row` | `E[e**(-s*X_t)] = e**(-t * (a*s + integral(0..inf) (1 - e**(-s*x)) nu(dx)))` | `Levy-Khintchine Laplace exponent` |


### Part P03 — PDE, MATRIX, AND STOCHASTIC INVERSE LAPLACE  (leaves 485..490)


#### P03.C01 Domain-Specific Inverse Laplace Table  (leaves 485..490, 6 leaves)

| ord | key | kind | expression | inverse laplace transform f(t) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 485 | `9bc05051` | `Row` | `e**(-x * sqrt(s / alpha)) / s (Heat PDE, x > 0)` | `erfc(x / (2 * sqrt(alpha * t))) * H(t)` |
| 486 | `6892836a` | `Row` | `e**(-x * sqrt(s**2 + a**2) / c) (Wave/Telegrapher)` | `shifted delta + Bessel I_1 kernel for t > x/c` |
| 487 | `16e673e8` | `Row` | `s*(s**2*I + A**2)**(-1) (matrix)` | `cos(t * A) * H(t)` |
| 488 | `6a89c56e` | `Row` | `A*(s**2*I + A**2)**(-1) (matrix)` | `sin(t * A) * H(t)` |
| 489 | `08a42368` | `Row` | `(beta / (s + beta))**alpha` | `Gamma(alpha, beta) PDF` |
| 490 | `d74a1d7f` | `Row` | `e**(-t * Psi(s)) (Levy subordinator)` | `transition density p_t(x) on [0, inf)` |


### Part P04 — BROMWICH INVERSION THEORY, CONDITIONS, AND RESIDUE METHODS  (leaves 491..542)


#### P04.C01 Bromwich Integral Conditions And Contour Deformation  (leaves 491..542, 52 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 491 | `4b717f41` | `Rule` | `Bromwich Inversion Theorem` | `if f is of exponential order sigma_0 with F = L{f} and f is of bounded variation near t, then for every c > sigma_0, (1/(2*pi*i)) * PV integral(c-i*inf..c+i*inf) F(s)*e**(s*t) ds = (f(t+) + f(t-))/2 for t > 0, = f(0+)/2 at t = 0, and = 0 for t < 0` |
| 492 | `94a29b13` | `Rule` | `Independence Of c` | `the Bromwich value does not depend on c in (sigma_0, inf) because F is analytic in Re(s) > sigma_0 and F(s)*e**(s*t) decays on the horizontal segments joining two vertical lines (Cauchy)` |
| 493 | `9c93cc14` | `Rule` | `Absolute Convergence Condition: if integral(-inf..inf) abs(F(c + i*w)) dw < inf then f(t) = (e**(c*t)/(2*pi)) integral F(c + i*w)*e**(i*w*t) dw is continuous and abs(f(t)) <= C*e**(c*t); F = O(abs(s)**(-2)) as abs(s)` | `inf suffices` |
| 494 | `e03d8547` | `Rule` | `Conditional Convergence: if only F(s) = O(1/abs(s)) the integral converges as a principal value (Dirichlet-Jordan) with f(0+)/2 at the jump at t = 0; a limit F(s)` | `f(0+)/s corresponds to a jump of f at 0` |
| 495 | `05dba4e1` | `Rule` | `Necessary Conditions On F: if F is the transform of a locally integrable function of exponential order then F is analytic in a right half-plane and F(sigma)` | `0 as sigma -> +inf; F(s) = 1, s, e**s, sqrt(s) are therefore not transforms of ordinary functions` |
| 496 | `04caf75a` | `Rule` | `Impulsive Part From Behaviour At Infinity: F(s)` | `c != 0 as s -> inf means f contains c*delta(t); F(s) ~ c*s**n gives c*delta^(n)(t) (strictly proper rational F gives a locally integrable f)` |
| 497 | `11d88668` | `Rule` | `Causality Of The Inverse` | `the unilateral inverse is zero for t < 0; the bilateral inverse depends on the ROC strip (poles left of the strip give causal parts, poles right of the strip give anti-causal parts)` |
| 498 | `3cf3977b` | `Rule` | `Bilateral Inversion By ROC` | `for rational B(s) the inverse is sum over poles left of the ROC of e**(p*t)*H(t) terms (residues, causal) minus residues of poles right of the ROC times e**(p*t)*H(-t); e.g. 1/((s + 1)*(s - 1)) has three inverses for Re(s) > 1, -1 < Re(s) < 1, Re(s) < -1` |
| 499 | `4222d832` | `Rule` | `Bilateral Inversion Example` | `1/((s + 1)*(s - 1)) on -1 < Re(s) < 1 is -(1/2)*e**(-abs(t)); on Re(s) > 1 it is sinh(t)*H(t); on Re(s) < -1 it is -sinh(t)*H(-t)` |
| 500 | `4486607d` | `Rule` | `Jordan Lemma Condition: if F(s)` | `0 uniformly on the arc C_R = {abs(s - c) = R, Re(s) <= c} (for example abs(F) <= M/R**k, k > 0) then integral over C_R of F(s)*e**(s*t) ds -> 0 for t > 0` |
| 501 | `0777b754` | `Rule` | `Closing To The Left: for t > 0, if F is meromorphic with F` | `0 on large left arcs, f(t) = sum over all poles s_k of Res(F(s)*e**(s*t), s_k); for t < 0 close to the right and obtain 0 (no singularities right of the line)` |
| 502 | `540377ae` | `Rule` | `Closing For Entire Exponentials` | `for factors e**(-a*s) (a > 0) the left arc estimate holds only for t > a; for t < a one closes to the right and the inverse vanishes (second shifting theorem derived from the Bromwich integral)` |
| 503 | `ecc5df5a` | `Rule` | `Residue At A Simple Pole` | `Res(F(s)*e**(s*t), s_0) = lim_(s->s_0) (s - s_0)*F(s)*e**(s_0*t); for F = P/Q with Q(s_0) = 0 != Q'(s_0) this is P(s_0)*e**(s_0*t)/Q'(s_0)` |
| 504 | `e6a857d2` | `Rule` | `Residue At A Pole Of Order m` | `Res(F(s)*e**(s*t), s_0) = (1/(m-1)!) * lim_(s->s_0) d**(m-1)/ds**(m-1) [(s - s_0)**m * F(s) * e**(s*t)]` |
| 505 | `a6d82d3c` | `Rule` | `Heaviside Expansion Theorem` | `F = P/Q with deg P < deg Q and distinct simple roots s_k of Q gives f(t) = sum_k P(s_k)*e**(s_k*t)/Q'(s_k) * H(t)` |
| 506 | `e01b803a` | `Rule` | `Heaviside Expansion Zero Root` | `if Q(s) = s*R(s) the pole at 0 contributes the constant P(0)/R(0) (the final value when all other poles are in the open LHP)` |
| 507 | `704984c6` | `Rule` | `Heaviside Cover-Up Rule` | `the coefficient of 1/(s - s_k) in the partial fraction expansion of a simple pole is lim_(s->s_k) (s - s_k)*F(s) (cover the factor and evaluate)` |
| 508 | `0b6cb508` | `Rule` | `Heaviside Repeated Poles` | `for a pole of order m at s_k, F = sum_(j=1..m) A_(k,j)/(s - s_k)**j + ..., A_(k,j) = (1/(m-j)!) d**(m-j)/ds**(m-j) [(s - s_k)**m * F(s)] at s_k, and f = sum A_(k,j)*t**(j-1)*e**(s_k*t)/(j-1)!` |
| 509 | `2bc9007d` | `Rule` | `Complex Conjugate Pole Pair` | `if F has real coefficients and a simple pole at p = alpha + i*beta with residue coefficient A, the pair contributes 2*e**(alpha*t)*(Re(A)*cos(beta*t) - Im(A)*sin(beta*t))` |
| 510 | `4c868b6b` | `Rule` | `Real Symmetry` | `F(conj(s)) = conj(F(s)) iff f is real-valued` |
| 511 | `35dcaa80` | `Rule` | `Partial Fraction Existence` | `every proper rational function is a unique sum of terms A/(s - p)**j (complex poles p) or, over the reals, terms A/(s - p)**j and (B*s + C)/(s**2 + b*s + c)**j with b**2 < 4*c` |
| 512 | `6b6ee814` | `Rule` | `Quadratic Factor Inverse: (B*s + C)/((s + a)**2 + w**2)` | `e**(-a*t)*(B*cos(w*t) + ((C - a*B)/w)*sin(w*t))*H(t) (w > 0)` |
| 513 | `3cccb8cf` | `Rule` | `Repeated Quadratic Factor: 1/((s + a)**2 + w**2)**2` | `e**(-a*t)*(sin(w*t) - w*t*cos(w*t))/(2*w**3)*H(t)` |
| 514 | `5c21e407` | `Rule` | `Table Of Cases` | `distinct real poles give sums of e**(-a_k*t); a repeated real pole of order m gives t**(j-1)*e**(-a*t) for j <= m; complex pairs give damped sinusoids; repeated complex pairs give t**(j-1)*e**(-a*t)*(cos, sin)(w*t)` |
| 515 | `1bbe4080` | `Rule` | `Convolution Method` | `L**(-1){F(s)*G(s)} = (f * g)(t) = integral(0..t) f(u)*g(t - u) du; useful when F or G is not rational, e.g. L**(-1){1/(s*sqrt(s))} = 1 * (1/sqrt(pi*t)) = 2*sqrt(t/pi)` |
| 516 | `70020771` | `Rule` | `Series Inversion` | `if F(s) = sum_(n>=0) a_n/s**(n+1) converges for abs(s) > R then f(t) = sum_(n>=0) a_n*t**n/n! is entire of exponential type at most R` |
| 517 | `a1395400` | `Rule` | `Series Inversion Fractional Powers` | `F(s) = sum_n a_n*s**(-nu_n) with nu_n > 0 gives f(t) = sum_n a_n*t**(nu_n - 1)/Gamma(nu_n), when the series converges suitably` |
| 518 | `14ef556a` | `Rule` | `Large s To Small t: if F(s) ~ sum_n a_n/s**(lambda_n + 1) as s` | `inf (lambda_n increasing, > -1) then f(t) ~ sum_n a_n*t**(lambda_n)/Gamma(lambda_n + 1) as t -> 0+ (inverse Watson lemma; requires regularity of f)` |
| 519 | `3ce61e0e` | `Rule` | `Small s To Large t: if F(s) ~ c*s**(-rho) as s` | `0+ with rho > 0 and f eventually monotone then f(t) ~ c*t**(rho - 1)/Gamma(rho) as t -> inf (Karamata, monotone density)` |
| 520 | `14c4ca12` | `Rule` | `Rightmost Singularity Dominates: if F has its rightmost singularity at s_0 with F(s) ~ A*(s - s_0)**(-beta) then f(t) ~ A*t**(beta - 1)*e**(s_0*t)/Gamma(beta) as t` | `inf (beta not in -N)` |
| 521 | `3a902fac` | `Rule` | `Hankel Contour Formula` | `1/Gamma(z) = (1/(2*pi*i)) integral over the Hankel contour (from -inf below the cut, around 0, back to -inf above) of e**u*u**(-z) du, giving L**(-1){s**(-z)} = t**(z-1)/Gamma(z) for all complex z` |
| 522 | `21abdca4` | `Rule` | `Branch Cut Inversion: for F with a branch cut on (-inf, 0] and no other singularities, f(t) = (1/(2*pi*i)) integral(0..inf) [F(r*e**(-i*pi)) - F(r*e**(i*pi))]*e**(-r*t) dr, provided the small circle around 0 contributes nothing (s*F(s)` | `0 as s -> 0)` |
| 523 | `77774525` | `Rule` | `Branch Cut Real Form` | `if F(conj(s)) = conj(F(s)) then f(t) = (1/pi) integral(0..inf) Im(F(r*e**(-i*pi)))*e**(-r*t) dr (cut contribution), plus residues of poles off the cut` |
| 524 | `b8d6a263` | `Rule` | `Branch Cut Example` | `F(s) = 1/sqrt(s): F(r*e**(-i*pi)) = i/sqrt(r), so f(t) = (1/pi) integral(0..inf) r**(-1/2)*e**(-r*t) dr = 1/sqrt(pi*t)` |
| 525 | `4a78fca3` | `Rule` | `Branch Cut Example Log` | `F(s) = ln(s)/s with cut on (-inf, 0]: contributions from the cut and the pole at 0 combine to -(ln(t) + gamma_E)*H(t)` |
| 526 | `da897d47` | `Rule` | `Stieltjes Inversion Formula: if F(s) = integral(0..inf) mu(dx)/(s + x) then mu has density (1/pi)*Im F(-x - i*eps) as eps` | `0+, and L**(-1){F}(t) = integral(0..inf) e**(-x*t) mu(dx)` |
| 527 | `818349f1` | `Rule` | `Essential Singularity At 0` | `F(s) = e**(a/s) has f(t) = delta(t) + sqrt(a/t)*I_1(2*sqrt(a*t)); the residue of e**(a/s)*e**(s*t) at the essential singularity s = 0 is sum_(k>=0) a**(k+1)*t**k/(k!*(k+1)!)` |
| 528 | `5504e8cf` | `Rule` | `Essential Singularity Oscillatory` | `F(s) = e**(-a/s) has f(t) = delta(t) - sqrt(a/t)*J_1(2*sqrt(a*t)); F(s) = e**(-a/s)/s has f(t) = J_0(2*sqrt(a*t))` |
| 529 | `d46525f3` | `Rule` | `Essential Singularity At Infinity: F(s) = e**(-a*sqrt(s)) is analytic off the cut with F` | `0 along the right axis but not on the left arc, so the Bromwich integral is deformed to the Hankel contour wrapping the negative real axis` |
| 530 | `3a41145c` | `Rule` | `Infinitely Many Poles` | `F(s) = 1/(s*cosh(a*sqrt(s))) is meromorphic in s with poles s = 0 and s_n = -((2*n + 1)*pi/(2*a))**2; its inverse is a sum of exponentials (large-time series) equal to 2*sum (-1)**n*erfc((2*n + 1)*a/(2*sqrt(t))) (small-time series)` |
| 531 | `016b3af8` | `Rule` | `Delay Factor Inversion Window` | `F(s) = e**(-a*s)/(s + b) has inverse 0 for t < a and e**(-b*(t - a)) for t > a; the infinite sum of left-arc contributions is invalid for t < a` |
| 532 | `392bd8f7` | `Rule` | `Mittag-Leffler Residue Form` | `for F(s) = s**(alpha - 1)/(s**alpha + a) with 0 < alpha < 2 the inverse is E_alpha(-a*t**alpha) = (1/alpha)*sum over roots s_k = a**(1/alpha)*e**(i*pi*(2*k + 1)/alpha), abs(arg) < pi, of e**(s_k*t), plus the Hankel branch-cut integral (sin(alpha*pi)/pi) integral(0..inf) r**(alpha-1)*e**(-r*t)*a/(r**(2*alpha) + 2*a*r**alpha*cos(alpha*pi) + a**2) dr` |
| 533 | `d8dcbd38` | `Rule` | `Initial And Final Values In The Inverse` | `lim_(t->0+) f(t) = lim_(s->inf) s*F(s) and lim_(t->inf) f(t) = lim_(s->0) s*F(s) (when the conditions of the corresponding theorems hold) serve as consistency checks on any inverse` |
| 534 | `16eb5025` | `Rule` | `Parseval Check` | `integral(0..inf) abs(f(t))**2 dt = (1/(2*pi)) integral(-inf..inf) abs(F(i*w))**2 dw when F is analytic in Re(s) >= 0 (f in L2); useful to test a computed inverse` |
| 535 | `06ad618f` | `Rule` | `Moment Check` | `integral(0..inf) f(t) dt = F(0) and integral(0..inf) t*f(t) dt = -F'(0), when these converge` |
| 536 | `f1c325f0` | `Rule` | `Inverse Of Derivative And Integral` | `L**(-1){s*F(s) - f(0-)} = f'(t) and L**(-1){F(s)/s} = integral(0-..t) f(u) du; L**(-1){F'(s)} = -t*f(t); L**(-1){F(s)/s**n} = repeated integral` |
| 537 | `2c39353b` | `Rule` | `Inverse Of A Product With Exponential` | `L**(-1){e**(-a*s)*F(s)} = f(t - a)*H(t - a) for a >= 0; for a < 0 the factor e**(-a*s) is a time advance and F must decay faster than any exponential for causality to be restored` |
| 538 | `a915c8cd` | `Rule` | `Variable Coefficient ODE Reduction` | `a polynomial coefficient t**m turns into an m-th derivative in s (L{t**m*y} = (-1)**m*Y^(m)), so the order of the equation in s equals the degree of the coefficients; e.g. t*y'' + y' + t*y = 0 gives (s**2 + 1)*Y' + s*Y = 0, Y = 1/sqrt(s**2 + 1), y = J_0(t)` |
| 539 | `707b652a` | `Rule` | `Matrix Resolvent Contour Formula` | `e**(t*A) = (1/(2*pi*i)) integral over a contour enclosing the spectrum of e**(t*s)*(s*I - A)**(-1) ds (Dunford-Taylor); equal to the Bromwich inverse of the resolvent` |
| 540 | `dbdbdafb` | `Rule` | `Matrix Function From Spectrum` | `for diagonalisable A = V*Lambda*V**(-1), L**(-1){(s*I - A)**(-1)} = V*e**(t*Lambda)*V**(-1); for a Jordan block of size m at lambda the entries are t**(j)*e**(lambda*t)/j!, j < m` |
| 541 | `d54b55c3` | `Rule` | `Cayley Hamilton Route` | `e**(t*A) = sum_(k=0..n-1) c_k(t)*A**k with c_k determined from e**(lambda*t) and its derivatives at the eigenvalues (Lagrange-Sylvester interpolation)` |
| 542 | `c503a53f` | `Rule` | `Transfer Function Realisation` | `given a strictly proper rational G(s) = N(s)/D(s), the impulse response g = L**(-1){G} is sum of modes e**(p_k*t) (times polynomials for repeated poles); a minimal state-space model has dimension deg D` |


### Part P05 — EXTENDED INVERSE LAPLACE PAIR TABLES (NUMERICALLY CHECKED)  (leaves 543..822)


#### P05.C01 Extended Inverse Laplace Pair Table  (leaves 543..822, 280 leaves)

| ord | key | kind | expression | inverse laplace transform f(t) |
|---:|:---|:---|:---|:---|
| | | | **Partial fractions with distinct real poles** | |
| 543 | `5efc9d54` | `Row` | `(s + c)/((s + a)*(s + b)), Re(s) > -min(a, b) (a != b)` | `((c - a)*e**(-a*t) - (c - b)*e**(-b*t))/(b - a) (t > 0; zero for t < 0)` |
| 544 | `2e0bcaff` | `Row` | `s/((s + a)*(s + b)*(s + c)), Re(s) > -min(a, b, c) (a, b, c distinct)` | `-a*e**(-a*t)/((b - a)*(c - a)) - b*e**(-b*t)/((a - b)*(c - b)) - c*e**(-c*t)/((a - c)*(b - c)) (t > 0; zero for t < 0)` |
| 545 | `ae9cafc5` | `Row` | `s**2/((s + a)*(s + b)*(s + c)), Re(s) > -min(a, b, c) (a, b, c distinct)` | `a**2*e**(-a*t)/((b - a)*(c - a)) + b**2*e**(-b*t)/((a - b)*(c - b)) + c**2*e**(-c*t)/((a - c)*(b - c)) (t > 0; zero for t < 0)` |
| 546 | `3cef94b0` | `Row` | `1/(s*(s + a)*(s + b)), Re(s) > max(0, -a, -b) (a != b, a, b != 0)` | `1/(a*b) + e**(-a*t)/(a*(a - b)) + e**(-b*t)/(b*(b - a)) (t > 0; zero for t < 0)` |
| 547 | `ad5046da` | `Row` | `1/(s*(s + a)*(s + b)*(s + c)), Re(s) > 0 (a, b, c distinct and positive)` | `1/(a*b*c) - e**(-a*t)/(a*(b - a)*(c - a)) - e**(-b*t)/(b*(a - b)*(c - b)) - e**(-c*t)/(c*(a - c)*(b - c)) (t > 0; zero for t < 0)` |
| | | | **Partial fractions with repeated real poles** | |
| 548 | `e93ca941` | `Row` | `1/((s + a)**2*(s + b)), Re(s) > -min(a, b) (a != b)` | `e**(-b*t)/(b - a)**2 + e**(-a*t)*(t/(b - a) - 1/(b - a)**2) (t > 0; zero for t < 0)` |
| 549 | `31ad9373` | `Row` | `s/((s + a)**2*(s + b)), Re(s) > -min(a, b) (a != b)` | `e**(-a*t)*((1 - a*t)/(b - a) + a/(b - a)**2) - b*e**(-b*t)/(a - b)**2 (t > 0; zero for t < 0)` |
| 550 | `b5887ef4` | `Row` | `1/(s**3*(s + a)), Re(s) > max(0, -a)` | `(a**2*t**2/2 - a*t + 1 - e**(-a*t))/a**3 (t > 0; zero for t < 0)` |
| 551 | `bf074ff8` | `Row` | `1/(s*(s + a)**3), Re(s) > max(0, -a)` | `(1 - e**(-a*t)*(1 + a*t + (a*t)**2/2))/a**3 (t > 0; zero for t < 0)` |
| 552 | `42f6c4b9` | `Row` | `s**2/(s + a)**3, Re(s) > -a` | `e**(-a*t)*(1 - 2*a*t + (a*t)**2/2) (t > 0; zero for t < 0)` |
| 553 | `11f49183` | `Row` | `s/(s + a)**3, Re(s) > -a` | `e**(-a*t)*(t - a*t**2/2) (t > 0; zero for t < 0)` |
| 554 | `76b88016` | `Row` | `1/(s + a)**4, Re(s) > -a` | `t**3*e**(-a*t)/6 (t > 0; zero for t < 0)` |
| | | | **Partial fractions with irreducible quadratic factors** | |
| 555 | `5865d654` | `Row` | `1/(s**2 + 2*p*s + q), Re(s) > -p (q > p**2; poles -p +- i*sqrt(q - p**2))` | `e**(-p*t)*sin(sqrt(q - p**2)*t)/sqrt(q - p**2) (t > 0; zero for t < 0)` |
| 556 | `0d3bdbd6` | `Row` | `1/(s**2 + 2*p*s + q), Re(s) > -p + sqrt(p**2 - q) (p**2 > q, two real poles)` | `e**(-p*t)*sinh(sqrt(p**2 - q)*t)/sqrt(p**2 - q) (t > 0; zero for t < 0)` |
| 557 | `e9327058` | `Row` | `1/(s**2 + 2*p*s + p**2), Re(s) > -p (p**2 = q, double real pole)` | `t*e**(-p*t) (t > 0; zero for t < 0)` |
| 558 | `4629bd48` | `Row` | `(2*s + 3)/(s**2 + 2*p*s + q), Re(s) > -p (A*s + B form with A = 2, B = 3; q > p**2)` | `e**(-p*t)*(2*cos(sqrt(q - p**2)*t) + ((3 - 2*p)/sqrt(q - p**2))*sin(sqrt(q - p**2)*t)) (t > 0; zero for t < 0)` |
| 559 | `afdb2422` | `Row` | `1/((s + a)*(s**2 + w**2)), Re(s) > max(0, -a)` | `(e**(-a*t) - cos(w*t) + (a/w)*sin(w*t))/(a**2 + w**2) (t > 0; zero for t < 0)` |
| 560 | `89f7c838` | `Row` | `s/((s + a)*(s**2 + w**2)), Re(s) > max(0, -a)` | `(-a*e**(-a*t) + a*cos(w*t) + w*sin(w*t))/(a**2 + w**2) (t > 0; zero for t < 0)` |
| 561 | `cc3c7d64` | `Row` | `s**2/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b)` | `(a*sin(a*t) - b*sin(b*t))/(a**2 - b**2) (t > 0; zero for t < 0)` |
| 562 | `e3fe19c1` | `Row` | `1/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b, a, b > 0)` | `(sin(a*t)/a - sin(b*t)/b)/(b**2 - a**2) (t > 0; zero for t < 0)` |
| 563 | `efd71982` | `Row` | `1/(s*(s**2 + w**2)), Re(s) > 0` | `(1 - cos(w*t))/w**2 (t > 0; zero for t < 0)` |
| 564 | `50c8b7ec` | `Row` | `1/(s**2 + w**2)**2, Re(s) > 0` | `(sin(w*t) - w*t*cos(w*t))/(2*w**3) (t > 0; zero for t < 0)` |
| 565 | `af9bc50f` | `Row` | `1/(s**2 + w**2)**3, Re(s) > 0` | `(3*sin(w*t) - 3*w*t*cos(w*t) - w**2*t**2*sin(w*t))/(8*w**5) (t > 0; zero for t < 0)` |
| | | | **Rational functions with exponential delays** | |
| 566 | `76d2442d` | `Row` | `e**(-T*s)/(s + a), Re(s) > -a (T >= 0)` | `e**(-a*(t - T))*H(t - T) (t > 0; zero for t < 0)` |
| 567 | `d84b6144` | `Row` | `e**(-T*s)/(s*(s + a)), Re(s) > max(0, -a) (T >= 0)` | `(1 - e**(-a*(t - T)))/a*H(t - T) (t > 0; zero for t < 0)` |
| 568 | `f73b382f` | `Row` | `e**(-T*s)/(s**2 + w**2), Re(s) > 0 (T >= 0)` | `sin(w*(t - T))/w*H(t - T) (t > 0; zero for t < 0)` |
| 569 | `393d7df8` | `Row` | `1/(s*(1 - e**(-s*T))), Re(s) > 0 (T > 0; staircase)` | `sum_(n=0..floor(t/T)) 1 = floor(t/T) + 1 (t > 0; zero for t < 0)` |
| 570 | `c11c8cb7` | `Row` | `1/((s + a)*(1 - e**(-s*T))), Re(s) > 0 (T > 0)` | `sum_(n=0..floor(t/T)) e**(-a*(t - n*T)) (t > 0; zero for t < 0)` |
| 571 | `53b88f85` | `Row` | `1/(s + b*e**(-a*s)), Re(s) > s_0 where s_0 is the largest real part of the roots of s + b*e**(-a*s) = 0 (delay-differential resolvent)` | `sum_(k=0..floor(t/a)) (-b)**k*(t - k*a)**k/k! (t > 0; zero for t < 0)` |
| 572 | `c8e388b0` | `Row` | `1/(s + 1 - e**(-s)), Re(s) > 0 (resolvent of y' + y = y(t - 1))` | `sum_(k=0..floor(t)) (t - k)**k*e**(-(t - k))/k! (t > 0; zero for t < 0)` |
| 573 | `fdd7e25b` | `Row` | `e**(-T*s)/sqrt(s**2 + a**2), Re(s) > 0 (T >= 0)` | `J_0(a*(t - T))*H(t - T) (t > 0; zero for t < 0)` |
| | | | **Branch-cut and fractional-power functions** | |
| 574 | `7804337a` | `Row` | `1/sqrt(s + a), Re(s) > -a` | `e**(-a*t)/sqrt(pi*t) (t > 0; zero for t < 0)` |
| 575 | `fe51d5ba` | `Row` | `1/sqrt(s*(s + a)), Re(s) > 0 (a > 0)` | `e**(-a*t/2)*I_0(a*t/2) (t > 0; zero for t < 0)` |
| 576 | `c3b76413` | `Row` | `sqrt(s + a) - sqrt(s + b), Re(s) > -min(a, b)` | `(e**(-b*t) - e**(-a*t))/(2*sqrt(pi)*t**(3/2)) (t > 0; zero for t < 0)` |
| 577 | `5e999dc9` | `Row` | `1 - e**(-a/s), Re(s) > 0 (a > 0; so L**(-1){e**(-a/s)} = delta(t) - sqrt(a/t)*J_1(2*sqrt(a*t)))` | `sqrt(a/t)*J_1(2*sqrt(a*t)) (t > 0; zero for t < 0)` |
| 578 | `b6ba2801` | `Row` | `s**(-p)/(s - a), Re(s) > max(0, a) (p > -1; E_(1,p+1) Mittag-Leffler)` | `t**p*E_(1,p + 1)(a*t) (t > 0; zero for t < 0)` |
| 579 | `e5ab069d` | `Row` | `1/(s**2 + a**2)**(3/2), Re(s) > 0 (a > 0)` | `t*J_1(a*t)/a (t > 0; zero for t < 0)` |
| | | | **Series inversions of hyperbolic-argument functions (residues and Hankel/branch forms)** | |
| 580 | `e49bb10b` | `Row` | `1/(s*cosh(a*sqrt(s))), Re(s) > -pi**2/(4*a**2) (residues at s = 0 and s_n = -((2*n + 1)*pi/(2*a))**2)` | `1 - (4/pi)*sum_(n=0..inf) ((-1)**n/(2*n + 1))*e**(-(2*n + 1)**2*pi**2*t/(4*a**2)) (t > 0; zero for t < 0)` |
| 581 | `6f68649d` | `Row` | `1/(s*cosh(a*sqrt(s))), Re(s) > -pi**2/(4*a**2) (small-time series from 1/cosh(a*sqrt(s)) = 2*sum_(n>=0) (-1)**n*e**(-(2*n+1)*a*sqrt(s)))` | `2*sum_(n=0..inf) (-1)**n*erfc((2*n + 1)*a/(2*sqrt(t))) (t > 0; zero for t < 0)` |
| 582 | `cf2770fb` | `Row` | `sinh(x*sqrt(s))/(s*sinh(a*sqrt(s))), Re(s) > -pi**2 (slab with u(0) = 0, u(a) = 1; checked with x = 0.4, a = 1)` | `x/a + (2/pi)*sum_(n=1..inf) ((-1)**n/n)*sin(n*pi*x/a)*e**(-n**2*pi**2*t/a**2) (t > 0; zero for t < 0)` |
| 583 | `b91ecce5` | `Row` | `cosh(x*sqrt(s))/(s*cosh(a*sqrt(s))), Re(s) > -pi**2/4 (u_x(0) = 0, u(a) = 1; checked with x = 0.4, a = 1)` | `1 + (4/pi)*sum_(n=0..inf) ((-1)**(n+1)/(2*n + 1))*cos((2*n + 1)*pi*x/(2*a))*e**(-(2*n + 1)**2*pi**2*t/(4*a**2)) (t > 0; zero for t < 0)` |
| | | | **System responses (time-domain inverses of standard transfer functions)** | |
| 584 | `4ff58e40` | `Row` | `1/(s*(tau*s + 1)), Re(s) > 0 (tau > 0; first-order step response)` | `1 - e**(-t/tau) (t > 0; zero for t < 0)` |
| 585 | `8c31aba4` | `Row` | `1/(s**2*(tau*s + 1)), Re(s) > 0 (tau > 0; first-order ramp response)` | `t - tau*(1 - e**(-t/tau)) (t > 0; zero for t < 0)` |
| 586 | `9de01f26` | `Row` | `1/(tau*s + 1), Re(s) > -1/tau (tau > 0; first-order impulse response)` | `e**(-t/tau)/tau (t > 0; zero for t < 0)` |
| 587 | `67cc5cb4` | `Row` | `1/(tau*s + 1)**n, Re(s) > -1/tau (n identical lags in series, n integer >= 1)` | `t**(n - 1)*e**(-t/tau)/((n - 1)!*tau**n) (t > 0; zero for t < 0)` |
| 588 | `ae587eda` | `Row` | `1/(s*(tau*s + 1)*(0.4*s + 1)), Re(s) > 0 (two distinct lags, tau != 0.4; step response)` | `1 - (tau*e**(-t/tau) - 0.4*e**(-t/0.4))/(tau - 0.4) (t > 0; zero for t < 0)` |
| 589 | `412005f7` | `Row` | `(1 + a*T*s)/(s*(1 + T*s)), Re(s) > 0 (lead or lag compensator step response; initial value a, final value 1)` | `1 + (a - 1)*e**(-t/T) (t > 0; zero for t < 0)` |
| 590 | `1c4f4646` | `Row` | `(1 - T*s)/(s*(1 + T*s)), Re(s) > 0 (non-minimum-phase step response: starts at -1, ends at +1)` | `1 - 2*e**(-t/T) (t > 0; zero for t < 0)` |
| 591 | `0f7b364b` | `Row` | `(1 - T*s/2)/(s*(1 + T*s/2)), Re(s) > 0 (step response of the first-order Pade approximation of a delay T; undershoot -1 at t = 0+)` | `1 - 2*e**(-2*t/T) (t > 0; zero for t < 0)` |
| 592 | `72bb7661` | `Row` | `s/(s**2 + 2*zeta*wn*s + wn**2), Re(s) > -zeta*wn (0 < zeta < 1; band-pass numerator s)` | `e**(-zeta*wn*t)*(cos(wn*sqrt(1 - zeta**2)*t) - zeta/sqrt(1 - zeta**2)*sin(wn*sqrt(1 - zeta**2)*t)) (t > 0; zero for t < 0)` |
| 593 | `e8a9ac9d` | `Row` | `w/((s + a)*(s**2 + w**2)), Re(s) > max(0, -a) (first-order system driven by sin(w*t): transient e**(-a*t) plus steady state)` | `(w*e**(-a*t) - w*cos(w*t) + a*sin(w*t))/(a**2 + w**2) (t > 0; zero for t < 0)` |
| 594 | `0d9e3444` | `Row` | `K/(s*(tau*s + 1)), Re(s) > 0 (DC-motor speed step response with gain K)` | `K*(1 - e**(-t/tau)) (t > 0; zero for t < 0)` |
| | | | **Additional inversions of special-function and hyperbolic-type transforms** | |
| 595 | `05013345` | `Row` | `(s - sqrt(s**2 - a**2))**nu/(nu*a**nu), Re(s) > a (nu > 0, a > 0)` | `I_nu(a*t)/t (t > 0; zero for t < 0)` |
| 596 | `47c9ddcc` | `Row` | `sqrt(s**2 + a**2) - s, Re(s) > 0 (a > 0)` | `a*J_1(a*t)/t (t > 0; zero for t < 0)` |
| 597 | `65c2668e` | `Row` | `ln(1 + a/s)/s, Re(s) > 0 (a > 0; Ein(x) = integral(0..x) (1 - e**(-u))/u du)` | `Ein(a*t) = gamma_E + ln(a*t) + E1(a*t) (t > 0; zero for t < 0)` |
| 598 | `8968a09f` | `Row` | `ln((s**2 + a**2)/(s**2 + b**2)), Re(s) > 0 (a, b real)` | `2*(cos(b*t) - cos(a*t))/t (t > 0; zero for t < 0)` |
| 599 | `4cdf997a` | `Row` | `1/(s*sinh(a*s)), Re(s) > 0 (a > 0; 1/sinh(a*s) = 2*sum_(n>=0) e**(-(2*n+1)*a*s))` | `2*floor((t/a + 1)/2) (t > 0; zero for t < 0)` |
| 600 | `dfd0b60f` | `Row` | `1/(s*cosh(a*s)), Re(s) > 0 (a > 0; equals 2 on (a, 3*a), 0 on (3*a, 5*a), 2 on (5*a, 7*a), ...)` | `2*(floor((t/a + 1)/2) % 2) (t > 0; zero for t < 0)` |
| 601 | `f5596f14` | `Row` | `e**(-a*sqrt(s))/(sqrt(s)*(sqrt(s) + b)), Re(s) > 0 (a >= 0, b >= 0)` | `e**(a*b + b**2*t)*erfc(a/(2*sqrt(t)) + b*sqrt(t)) (t > 0; zero for t < 0)` |
| 602 | `8dbf9e6d` | `Row` | `e**(-a*sqrt(s))/(sqrt(s) + b), Re(s) > 0 (a >= 0, b >= 0)` | `e**(-a**2/(4*t))/sqrt(pi*t) - b*e**(a*b + b**2*t)*erfc(a/(2*sqrt(t)) + b*sqrt(t)) (t > 0; zero for t < 0)` |
| 603 | `696a7e35` | `Row` | `(s + a)**(-mu)*(s + b)**(-nu), Re(s) > -min(a, b) (mu, nu > 0)` | `t**(mu + nu - 1)*e**(-a*t)*1F1(nu; mu + nu; (a - b)*t)/Gamma(mu + nu) (t > 0; zero for t < 0)` |
| 604 | `1076ddaf` | `Row` | `1/sqrt((s + a)*(s + b)), Re(s) > -min(a, b)` | `e**(-(a + b)*t/2)*I_0((a - b)*t/2) (t > 0; zero for t < 0)` |
| | | | **Powers, polynomials, and shifted powers** | |
| 605 | `8e4b5ffd` | `Row` | `2/s**3, Re(s) > 0` | `t**2 (t > 0; zero for t < 0)` |
| 606 | `82e108bc` | `Row` | `6/s**4, Re(s) > 0` | `t**3 (t > 0; zero for t < 0)` |
| 607 | `3764ed2c` | `Row` | `1/s**(n+1), Re(s) > 0 (n integer >= 0)` | `t**n / n! (t > 0; zero for t < 0)` |
| 608 | `e6a66804` | `Row` | `1/s**n, Re(s) > 0 (n integer >= 1)` | `t**(n - 1) / (n - 1)! (t > 0; zero for t < 0)` |
| 609 | `e3f0fed0` | `Row` | `s**(-p), Re(s) > 0 (p > 0)` | `t**(p - 1) / Gamma(p) (t > 0; zero for t < 0)` |
| 610 | `715585b3` | `Row` | `Gamma(4/3) / s**(4/3), Re(s) > 0` | `t**(1/3) (t > 0; zero for t < 0)` |
| 611 | `4b58a46f` | `Row` | `Gamma(2/3) / s**(2/3), Re(s) > 0` | `t**(-1/3) (t > 0; zero for t < 0)` |
| 612 | `9bcaed02` | `Row` | `sqrt(pi/s), Re(s) > 0` | `t**(-1/2) (t > 0; zero for t < 0)` |
| 613 | `4928122f` | `Row` | `3*sqrt(pi)/(4*s**(5/2)), Re(s) > 0` | `t**(3/2) (t > 0; zero for t < 0)` |
| 614 | `7038f9b4` | `Row` | `15*sqrt(pi)/(8*s**(7/2)), Re(s) > 0` | `t**(5/2) (t > 0; zero for t < 0)` |
| 615 | `e3dadc5b` | `Row` | `Gamma(3/4) / s**(3/4), Re(s) > 0` | `t**(-1/4) (t > 0; zero for t < 0)` |
| 616 | `c221ecb9` | `Row` | `2/s**3 + 2*a/s**2 + a**2/s, Re(s) > 0 (a real)` | `(t + a)**2 (t > 0; zero for t < 0)` |
| 617 | `1ce9b693` | `Row` | `2*e**(-a*s)/s**3, Re(s) > 0 (a >= 0)` | `(t - a)**2 * H(t - a) (t > 0; zero for t < 0)` |
| 618 | `04a398c4` | `Row` | `e**(-a*s)/s**2, Re(s) > 0 (a >= 0)` | `(t - a) * H(t - a) (t > 0; zero for t < 0)` |
| 619 | `1638d0c2` | `Row` | `e**(-a*s)/s**(n+1), Re(s) > 0 (a >= 0, n integer >= 0)` | `(t - a)**n / n! * H(t - a) (t > 0; zero for t < 0)` |
| 620 | `1e2d0535` | `Row` | `e**(-a*s) * s**(-p), Re(s) > 0 (a >= 0, p > 0)` | `(t - a)**(p - 1) / Gamma(p) * H(t - a) (t > 0; zero for t < 0)` |
| 621 | `89c519e4` | `Row` | `e**(-a*s) * (a/s + 1/s**2), Re(s) > 0 (a >= 0)` | `t * H(t - a) (t > 0; zero for t < 0)` |
| 622 | `49bc5b63` | `Row` | `(e**(-a*s) - e**(-b*s))/s, all s (0 <= a < b)` | `H(t - a) - H(t - b) (t > 0; zero for t < 0)` |
| 623 | `d5e83979` | `Row` | `2/s**3 + 3/s**2 + 5/s, Re(s) > 0` | `t**2 + 3*t + 5 (t > 0; zero for t < 0)` |
| 624 | `93225ac4` | `Row` | `1/s + 3/s**2 + 6/s**3 + 6/s**4, Re(s) > 0` | `(1 + t)**3 (t > 0; zero for t < 0)` |
| 625 | `a87b1df6` | `Row` | `e**(-a*s) * (a**2/s + 2*a/s**2 + 2/s**3), Re(s) > 0 (a >= 0)` | `t**2 * H(t - a) (t > 0; zero for t < 0)` |
| | | | **Exponential combinations and complex exponentials** | |
| 626 | `3faea34f` | `Row` | `a/(s*(s + a)), Re(s) > max(0, -a)` | `1 - e**(-a*t) (t > 0; zero for t < 0)` |
| 627 | `9fcf509f` | `Row` | `1/(s*(s + a)), Re(s) > max(0, -a)` | `(1 - e**(-a*t))/a (t > 0; zero for t < 0)` |
| 628 | `59ccfdc6` | `Row` | `a/(s*(s - a)), Re(s) > max(0, a)` | `e**(a*t) - 1 (t > 0; zero for t < 0)` |
| 629 | `6e7888fd` | `Row` | `(b - a)/((s + a)*(s + b)), Re(s) > -min(a, b)` | `e**(-a*t) - e**(-b*t) (t > 0; zero for t < 0)` |
| 630 | `3060eaf9` | `Row` | `1/((s + a)*(s + b)), Re(s) > -min(a, b) (a != b)` | `(e**(-a*t) - e**(-b*t))/(b - a) (t > 0; zero for t < 0)` |
| 631 | `56071c4b` | `Row` | `s/((s + a)*(s + b)), Re(s) > -min(a, b) (a != b)` | `(b*e**(-b*t) - a*e**(-a*t))/(b - a) (t > 0; zero for t < 0)` |
| 632 | `6b846849` | `Row` | `1/(s + a)**3, Re(s) > -a` | `t**2 * e**(-a*t) / 2 (t > 0; zero for t < 0)` |
| 633 | `a14c5209` | `Row` | `1/(s*(s + a)**2), Re(s) > max(0, -a)` | `(1 - e**(-a*t)*(1 + a*t))/a**2 (t > 0; zero for t < 0)` |
| 634 | `1d4fd5d5` | `Row` | `1/(s**2*(s + a)), Re(s) > max(0, -a)` | `(a*t - 1 + e**(-a*t))/a**2 (t > 0; zero for t < 0)` |
| 635 | `79db10f6` | `Row` | `s/(s + a)**2, Re(s) > -a` | `e**(-a*t)*(1 - a*t) (t > 0; zero for t < 0)` |
| 636 | `3463c49d` | `Row` | `s/(s - a)**2, Re(s) > a` | `e**(a*t)*(1 + a*t) (t > 0; zero for t < 0)` |
| 637 | `e3a95d35` | `Row` | `1/((s + a)*(s + b)*(s + c)), Re(s) > -min(a, b, c) (a, b, c distinct)` | `e**(-a*t)/((b - a)*(c - a)) + e**(-b*t)/((a - b)*(c - b)) + e**(-c*t)/((a - c)*(b - c)) (t > 0; zero for t < 0)` |
| 638 | `639436af` | `Row` | `1/(s - i*w), Re(s) > 0 (w real)` | `e**(i*w*t) (t > 0; zero for t < 0)` |
| 639 | `8e52c04c` | `Row` | `1/(s - a - i*w), Re(s) > a` | `e**((a + i*w)*t) (t > 0; zero for t < 0)` |
| 640 | `95e20fab` | `Row` | `1/(s - i*w)**2, Re(s) > 0` | `t*e**(i*w*t) (t > 0; zero for t < 0)` |
| 641 | `2163c9ee` | `Row` | `n!/(s - i*w)**(n+1), Re(s) > 0 (n integer >= 0)` | `t**n * e**(i*w*t) (t > 0; zero for t < 0)` |
| 642 | `d28d7ee5` | `Row` | `1/((s - a)*(s - a - b)), Re(s) > max(a, a + b) (b != 0)` | `e**(a*t) * (e**(b*t) - 1)/b (t > 0; zero for t < 0)` |
| | | | **Trigonometric products, powers, and phase shifts** | |
| 643 | `3675394c` | `Row` | `(s*sin(phi) + w*cos(phi))/(s**2 + w**2), Re(s) > 0` | `sin(w*t + phi) (t > 0; zero for t < 0)` |
| 644 | `c3627fb4` | `Row` | `(s*cos(phi) - w*sin(phi))/(s**2 + w**2), Re(s) > 0` | `cos(w*t + phi) (t > 0; zero for t < 0)` |
| 645 | `ee531230` | `Row` | `w/(s**2 + 4*w**2), Re(s) > 0` | `sin(w*t)*cos(w*t) (t > 0; zero for t < 0)` |
| 646 | `ee1972e6` | `Row` | `2*a*b*s/((s**2 + (a + b)**2)*(s**2 + (a - b)**2)), Re(s) > 0` | `sin(a*t)*sin(b*t) (t > 0; zero for t < 0)` |
| 647 | `559c3338` | `Row` | `s*(s**2 + a**2 + b**2)/((s**2 + (a + b)**2)*(s**2 + (a - b)**2)), Re(s) > 0` | `cos(a*t)*cos(b*t) (t > 0; zero for t < 0)` |
| 648 | `d8ac2e6c` | `Row` | `a*(s**2 + a**2 - b**2)/((s**2 + (a + b)**2)*(s**2 + (a - b)**2)), Re(s) > 0` | `sin(a*t)*cos(b*t) (t > 0; zero for t < 0)` |
| 649 | `64aa6fbf` | `Row` | `6*w**3/((s**2 + w**2)*(s**2 + 9*w**2)), Re(s) > 0` | `sin(w*t)**3 (t > 0; zero for t < 0)` |
| 650 | `442cecbd` | `Row` | `s*(s**2 + 7*w**2)/((s**2 + w**2)*(s**2 + 9*w**2)), Re(s) > 0` | `cos(w*t)**3 (t > 0; zero for t < 0)` |
| 651 | `ec9450ef` | `Row` | `24*w**4/(s*(s**2 + 4*w**2)*(s**2 + 16*w**2)), Re(s) > 0` | `sin(w*t)**4 (t > 0; zero for t < 0)` |
| 652 | `3a6c44a1` | `Row` | `3/(8*s) + s/(2*(s**2 + 4*w**2)) + s/(8*(s**2 + 16*w**2)), Re(s) > 0` | `cos(w*t)**4 (t > 0; zero for t < 0)` |
| 653 | `7f87b210` | `Row` | `2*w*(3*s**2 - w**2)/(s**2 + w**2)**3, Re(s) > 0` | `t**2 * sin(w*t) (t > 0; zero for t < 0)` |
| 654 | `4a498e32` | `Row` | `2*s*(s**2 - 3*w**2)/(s**2 + w**2)**3, Re(s) > 0` | `t**2 * cos(w*t) (t > 0; zero for t < 0)` |
| 655 | `fae042b9` | `Row` | `24*w*s*(s**2 - w**2)/(s**2 + w**2)**4, Re(s) > 0` | `t**3 * sin(w*t) (t > 0; zero for t < 0)` |
| 656 | `6dcb683a` | `Row` | `6*(s**4 - 6*s**2*w**2 + w**4)/(s**2 + w**2)**4, Re(s) > 0` | `t**3 * cos(w*t) (t > 0; zero for t < 0)` |
| 657 | `95d9f086` | `Row` | `s/(s**2 + w**2)**2, Re(s) > 0` | `t*sin(w*t)/(2*w) (t > 0; zero for t < 0)` |
| 658 | `fc35827c` | `Row` | `s**2/(s**2 + w**2)**2, Re(s) > 0` | `(sin(w*t) + w*t*cos(w*t))/(2*w) (t > 0; zero for t < 0)` |
| 659 | `a666b09e` | `Row` | `s/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b)` | `(cos(a*t) - cos(b*t))/(b**2 - a**2) (t > 0; zero for t < 0)` |
| 660 | `91144174` | `Row` | `1/((s**2 + a**2)*(s**2 + b**2)), Re(s) > 0 (a != b)` | `(sin(a*t)/a - sin(b*t)/b)/(b**2 - a**2) (t > 0; zero for t < 0)` |
| 661 | `dee4e9f6` | `Row` | `w**2/(s*(s**2 + w**2)), Re(s) > 0` | `1 - cos(w*t) (t > 0; zero for t < 0)` |
| 662 | `efd71982` | `Row` | `1/(s*(s**2 + w**2)), Re(s) > 0` | `(1 - cos(w*t))/w**2 (t > 0; zero for t < 0)` |
| 663 | `460bd23c` | `Row` | `1/(s**2*(s**2 + w**2)), Re(s) > 0` | `(w*t - sin(w*t))/w**3 (t > 0; zero for t < 0)` |
| 664 | `68393e68` | `Row` | `w*e**(-T*s)/(s**2 + w**2), Re(s) > 0 (T >= 0)` | `sin(w*(t - T)) * H(t - T) (t > 0; zero for t < 0)` |
| 665 | `33a84454` | `Row` | `e**(-T*s)*(w*cos(w*T) + s*sin(w*T))/(s**2 + w**2), Re(s) > 0 (T >= 0)` | `sin(w*t) * H(t - T) (t > 0; zero for t < 0)` |
| 666 | `61f15fd6` | `Row` | `e**(-T*s)*(s*cos(w*T) - w*sin(w*T))/(s**2 + w**2), Re(s) > 0 (T >= 0)` | `cos(w*t) * H(t - T) (t > 0; zero for t < 0)` |
| 667 | `d5e81dac` | `Row` | `sqrt(pi)*sqrt(sqrt(s**2 + w**2) - s)/(sqrt(2)*sqrt(s**2 + w**2)), Re(s) > 0` | `sin(w*t)/sqrt(t) (t > 0; zero for t < 0)` |
| 668 | `5e2ea0d2` | `Row` | `sqrt(pi)*sqrt(sqrt(s**2 + w**2) + s)/(sqrt(2)*sqrt(s**2 + w**2)), Re(s) > 0` | `cos(w*t)/sqrt(t) (t > 0; zero for t < 0)` |
| 669 | `90b201ea` | `Row` | `(1/4)*ln(((s**2 + (a + b)**2)/(s**2 + (a - b)**2))), Re(s) > 0` | `sin(a*t)*sin(b*t)/t (t > 0; zero for t < 0)` |
| 670 | `ba39790d` | `Row` | `(1/2)*(atan((a + b)/s) + atan((a - b)/s)), Re(s) > 0` | `sin(a*t)*cos(b*t)/t (t > 0; zero for t < 0)` |
| 671 | `af1ed611` | `Row` | `(1/4)*ln(1 + 4*w**2/s**2), Re(s) > 0` | `sin(w*t)**2/t (t > 0; zero for t < 0)` |
| 672 | `0800bc3d` | `Row` | `(1/2)*ln(1 + w**2/s**2), Re(s) > 0` | `(1 - cos(w*t))/t (t > 0; zero for t < 0)` |
| 673 | `98d678b8` | `Row` | `atan(w/s)/w, Re(s) > 0` | `sin(w*t)/(w*t) (t > 0; zero for t < 0)` |
| | | | **Damped oscillations and second-order responses** | |
| 674 | `28a0fbe5` | `Row` | `2*w*(s + a)/((s + a)**2 + w**2)**2, Re(s) > -a` | `e**(-a*t)*t*sin(w*t) (t > 0; zero for t < 0)` |
| 675 | `d00c1579` | `Row` | `((s + a)**2 - w**2)/((s + a)**2 + w**2)**2, Re(s) > -a` | `e**(-a*t)*t*cos(w*t) (t > 0; zero for t < 0)` |
| 676 | `560a2c1a` | `Row` | `2*w*(3*(s + a)**2 - w**2)/((s + a)**2 + w**2)**3, Re(s) > -a` | `e**(-a*t)*t**2*sin(w*t) (t > 0; zero for t < 0)` |
| 677 | `4c101673` | `Row` | `(a**2 + w**2)/(s*((s + a)**2 + w**2)), Re(s) > max(0, -a)` | `1 - e**(-a*t)*(cos(w*t) + (a/w)*sin(w*t)) (t > 0; zero for t < 0)` |
| 678 | `8b27ee32` | `Row` | `((s + a)*sin(phi) + w*cos(phi))/((s + a)**2 + w**2), Re(s) > -a` | `e**(-a*t)*sin(w*t + phi) (t > 0; zero for t < 0)` |
| 679 | `df6255c5` | `Row` | `wn**2/(s**2 + 2*zeta*wn*s + wn**2), Re(s) > -zeta*wn (0 < zeta < 1)` | `e**(-zeta*wn*t) * sin(wn*sqrt(1 - zeta**2)*t) * wn/sqrt(1 - zeta**2) (t > 0; zero for t < 0)` |
| 680 | `554c185f` | `Row` | `wn**2/(s*(s**2 + 2*zeta*wn*s + wn**2)), Re(s) > 0 (0 < zeta < 1; unit-step response of an underdamped 2nd-order system)` | `1 - e**(-zeta*wn*t)*(cos(wn*sqrt(1 - zeta**2)*t) + zeta/sqrt(1 - zeta**2)*sin(wn*sqrt(1 - zeta**2)*t)) (t > 0; zero for t < 0)` |
| 681 | `5bb1fcbd` | `Row` | `wn**2/(s*(s + wn)**2), Re(s) > 0 (critically damped step response)` | `(1 - (1 + wn*t)*e**(-wn*t)) (t > 0; zero for t < 0)` |
| 682 | `507c2964` | `Row` | `wn**2/(s + wn)**2, Re(s) > -wn (critically damped impulse response)` | `wn**2*t*e**(-wn*t) (t > 0; zero for t < 0)` |
| 683 | `7f68723d` | `Row` | `wn**2/(s**2 + 2*zeta*wn*s + wn**2), Re(s) > -zeta*wn + wn*sqrt(zeta**2 - 1) (zeta > 1, overdamped)` | `wn/sqrt(zeta**2 - 1) * e**(-zeta*wn*t) * sinh(wn*sqrt(zeta**2 - 1)*t) (t > 0; zero for t < 0)` |
| | | | **Hyperbolic products and powers** | |
| 684 | `fb00eefa` | `Row` | `2*a*w*s/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a` | `sinh(a*t)*sin(w*t) (t > 0; zero for t < 0)` |
| 685 | `30ce51fe` | `Row` | `s*(s**2 - a**2 + w**2)/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a` | `cosh(a*t)*cos(w*t) (t > 0; zero for t < 0)` |
| 686 | `5a872cda` | `Row` | `a*(s**2 - a**2 - w**2)/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a` | `sinh(a*t)*cos(w*t) (t > 0; zero for t < 0)` |
| 687 | `52da4314` | `Row` | `w*(s**2 + a**2 + w**2)/(((s - a)**2 + w**2)*((s + a)**2 + w**2)), Re(s) > a` | `cosh(a*t)*sin(w*t) (t > 0; zero for t < 0)` |
| 688 | `1f5512c2` | `Row` | `2*a**2*s/(s**4 + 4*a**4), Re(s) > a` | `sin(a*t)*sinh(a*t) (t > 0; zero for t < 0)` |
| 689 | `cf408900` | `Row` | `s**3/(s**4 + 4*a**4), Re(s) > a` | `cos(a*t)*cosh(a*t) (t > 0; zero for t < 0)` |
| 690 | `5573bb95` | `Row` | `a*(s**2 + 2*a**2)/(s**4 + 4*a**4), Re(s) > a` | `sin(a*t)*cosh(a*t) (t > 0; zero for t < 0)` |
| 691 | `2652664b` | `Row` | `a*(s**2 - 2*a**2)/(s**4 + 4*a**4), Re(s) > a` | `cos(a*t)*sinh(a*t) (t > 0; zero for t < 0)` |
| 692 | `b6fba57e` | `Row` | `(s**2 - 2*a**2)/(s*(s**2 - 4*a**2)), Re(s) > 2*a (a > 0)` | `cosh(a*t)**2 (t > 0; zero for t < 0)` |
| 693 | `4972aa4f` | `Row` | `2*a**2/(s*(s**2 - 4*a**2)), Re(s) > 2*a (a > 0)` | `sinh(a*t)**2 (t > 0; zero for t < 0)` |
| 694 | `42758e9a` | `Row` | `2*a*s/(s**2 - a**2)**2, Re(s) > a (a > 0)` | `t*sinh(a*t) (t > 0; zero for t < 0)` |
| 695 | `04b1e456` | `Row` | `(s**2 + a**2)/(s**2 - a**2)**2, Re(s) > a (a > 0)` | `t*cosh(a*t) (t > 0; zero for t < 0)` |
| 696 | `b39ec6f2` | `Row` | `a**3/(s**4 - a**4), Re(s) > a (a > 0)` | `(sinh(a*t) - sin(a*t))/2 (t > 0; zero for t < 0)` |
| 697 | `75a16c08` | `Row` | `a*s**2/(s**4 - a**4), Re(s) > a (a > 0)` | `(sinh(a*t) + sin(a*t))/2 (t > 0; zero for t < 0)` |
| 698 | `1e2675c6` | `Row` | `a**2*s/(s**4 - a**4), Re(s) > a (a > 0)` | `(cosh(a*t) - cos(a*t))/2 (t > 0; zero for t < 0)` |
| 699 | `cab5bedc` | `Row` | `s**3/(s**4 - a**4), Re(s) > a (a > 0)` | `(cosh(a*t) + cos(a*t))/2 (t > 0; zero for t < 0)` |
| 700 | `e75f1d1b` | `Row` | `a**2/(s**2*(s**2 - a**2)), Re(s) > a (a > 0)` | `sinh(a*t)/a - t (t > 0; zero for t < 0)` |
| 701 | `76ce76a3` | `Row` | `1/(s*(s**2 - a**2)), Re(s) > a (a > 0)` | `(cosh(a*t) - 1)/a**2 (t > 0; zero for t < 0)` |
| 702 | `e9159ce5` | `Row` | `1/(s**2*(s**2 - a**2)), Re(s) > a (a > 0)` | `(sinh(a*t) - a*t)/a**3 (t > 0; zero for t < 0)` |
| | | | **Square-root arguments, exponentials of 1/t, and error functions** | |
| 703 | `25db0f99` | `Row` | `sqrt(pi/s)*e**(-2*sqrt(a*s)), Re(s) > 0 (a >= 0)` | `e**(-a/t)/sqrt(t) (t > 0; zero for t < 0)` |
| 704 | `5a390ffe` | `Row` | `sqrt(pi/a)*e**(-2*sqrt(a*s)), Re(s) > 0 (a > 0)` | `e**(-a/t)/t**(3/2) (t > 0; zero for t < 0)` |
| 705 | `dafbdbe4` | `Row` | `2*sqrt(a/s)*K_1(2*sqrt(a*s)), Re(s) > 0 (a > 0; K_1 modified Bessel)` | `e**(-a/t) (t > 0; zero for t < 0)` |
| 706 | `aa916c0e` | `Row` | `(sqrt(pi)/(2*s**(3/2)))*(1 + 2*sqrt(a*s))*e**(-2*sqrt(a*s)), Re(s) > 0 (a >= 0)` | `sqrt(t)*e**(-a/t) (t > 0; zero for t < 0)` |
| 707 | `9f899f12` | `Row` | `a/(s*sqrt(s + a**2)), Re(s) > 0 (a > 0)` | `erf(a*sqrt(t)) (t > 0; zero for t < 0)` |
| 708 | `3b2f3aae` | `Row` | `1/s - a/(s*sqrt(s + a**2)), Re(s) > 0 (a > 0)` | `erfc(a*sqrt(t)) (t > 0; zero for t < 0)` |
| 709 | `6972bc76` | `Row` | `(1 - e**(-a*sqrt(s)))/s, Re(s) > 0 (a >= 0)` | `erf(a/(2*sqrt(t))) (t > 0; zero for t < 0)` |
| 710 | `ae00b007` | `Row` | `1/(sqrt(s)*(sqrt(s) + a)), Re(s) > 0 (a >= 0)` | `e**(a**2*t)*erfc(a*sqrt(t)) (t > 0; zero for t < 0)` |
| 711 | `96cd1720` | `Row` | `a/(sqrt(s)*(s - a**2)), Re(s) > a**2 (a > 0)` | `e**(a**2*t)*erf(a*sqrt(t)) (t > 0; zero for t < 0)` |
| 712 | `4cebf416` | `Row` | `1/(sqrt(s) + a), Re(s) > 0 (a >= 0)` | `1/sqrt(pi*t) - a*e**(a**2*t)*erfc(a*sqrt(t)) (t > 0; zero for t < 0)` |
| 713 | `1180fb48` | `Row` | `sqrt(s)/(s - a**2), Re(s) > a**2 (a > 0)` | `1/sqrt(pi*t) + a*e**(a**2*t)*erf(a*sqrt(t)) (t > 0; zero for t < 0)` |
| 714 | `00b4ab8b` | `Row` | `e**(-a*sqrt(s))/s, Re(s) > 0 (a >= 0)` | `erfc(a/(2*sqrt(t))) (t > 0; zero for t < 0)` |
| 715 | `3526a592` | `Row` | `e**(-a*sqrt(s))/s**(3/2), Re(s) > 0 (a >= 0)` | `2*sqrt(t/pi)*e**(-a**2/(4*t)) - a*erfc(a/(2*sqrt(t))) (t > 0; zero for t < 0)` |
| 716 | `266c6444` | `Row` | `e**(-a*sqrt(s))/sqrt(s), Re(s) > 0 (a >= 0)` | `e**(-a**2/(4*t))/sqrt(pi*t) (t > 0; zero for t < 0)` |
| 717 | `c7c40a16` | `Row` | `sqrt(pi*a)*e**(a*s**2)*erfc(s*sqrt(a)), all s (a > 0)` | `e**(-t**2/(4*a)) (t > 0; zero for t < 0)` |
| 718 | `478d7cb9` | `Row` | `sqrt(a)/(sqrt(s)*(s - a)), Re(s) > a (a > 0)` | `e**(a*t) * erf(sqrt(a*t)) (t > 0; zero for t < 0)` |
| 719 | `9f93c17f` | `Row` | `2*atan(sqrt(a/s))/sqrt(pi*s), Re(s) > 0 (a > 0)` | `erf(sqrt(a*t))/sqrt(t) (t > 0; zero for t < 0)` |
| | | | **Bessel functions of the first and second kind** | |
| 720 | `bf1f735e` | `Row` | `e**(-a/s)/s, Re(s) > 0 (a real)` | `J_0(2*sqrt(a*t)) (t > 0; zero for t < 0)` |
| 721 | `11a53e73` | `Row` | `e**(a/s)/s, Re(s) > 0 (a real)` | `I_0(2*sqrt(a*t)) (t > 0; zero for t < 0)` |
| 722 | `de569df2` | `Row` | `sqrt(pi/s)*e**(-a/(2*s))*I_0(a/(2*s)), Re(s) > 0` | `J_0(2*sqrt(a*t))/sqrt(t) (t > 0; zero for t < 0)` |
| 723 | `820674fc` | `Row` | `s**(-nu - 1)*e**(-1/s), Re(s) > 0 (nu > -1)` | `t**(nu/2)*J_nu(2*sqrt(t)) (t > 0; zero for t < 0)` |
| 724 | `8bdf04f1` | `Row` | `s**(-nu - 1)*e**(1/s), Re(s) > 0 (nu > -1)` | `t**(nu/2)*I_nu(2*sqrt(t)) (t > 0; zero for t < 0)` |
| 725 | `b2e7dd94` | `Row` | `a**(-nu)*(sqrt(s**2 + a**2) - s)**nu/sqrt(s**2 + a**2), Re(s) > 0 (nu > -1, a > 0)` | `J_nu(a*t) (t > 0; zero for t < 0)` |
| 726 | `f8552ebd` | `Row` | `a**(-nu)*(s - sqrt(s**2 - a**2))**nu/sqrt(s**2 - a**2), Re(s) > a (nu > -1, a > 0)` | `I_nu(a*t) (t > 0; zero for t < 0)` |
| 727 | `56812bae` | `Row` | `2**nu*Gamma(nu + 1/2)*a**nu/(sqrt(pi)*(s**2 + a**2)**(nu + 1/2)), Re(s) > 0 (nu > -1/2, a > 0)` | `t**nu*J_nu(a*t) (t > 0; zero for t < 0)` |
| 728 | `e886a305` | `Row` | `2**nu*Gamma(nu + 1/2)*a**nu/(sqrt(pi)*(s**2 - a**2)**(nu + 1/2)), Re(s) > a (nu > -1/2, a > 0)` | `t**nu*I_nu(a*t) (t > 0; zero for t < 0)` |
| 729 | `156d7093` | `Row` | `s/(s**2 + a**2)**(3/2), Re(s) > 0 (a > 0)` | `t*J_0(a*t) (t > 0; zero for t < 0)` |
| 730 | `d77fca9c` | `Row` | `s/(s**2 - a**2)**(3/2), Re(s) > a (a > 0)` | `t*I_0(a*t) (t > 0; zero for t < 0)` |
| 731 | `0529b5a2` | `Row` | `(sqrt(s**2 + a**2) - s)/(a*sqrt(s**2 + a**2)), Re(s) > 0 (a > 0)` | `J_1(a*t) (t > 0; zero for t < 0)` |
| 732 | `3e501960` | `Row` | `1 - s/sqrt(s**2 + a**2), Re(s) > 0 (a > 0)` | `a*J_1(a*t) (t > 0; zero for t < 0)` |
| 733 | `6ae4bdbd` | `Row` | `(sqrt(s**2 + a**2) - s)/a, Re(s) > 0 (a > 0)` | `J_1(a*t)/t (t > 0; zero for t < 0)` |
| 734 | `c69dc848` | `Row` | `(sqrt(s**2 + a**2) - s)**nu/(nu*a**nu), Re(s) > 0 (nu > 0, a > 0)` | `J_nu(a*t)/t (t > 0; zero for t < 0)` |
| 735 | `aa504629` | `Row` | `ln(((s + sqrt(s**2 + b**2)))/((s + sqrt(s**2 + a**2)))), Re(s) > 0 (a, b > 0)` | `(J_0(a*t) - J_0(b*t))/t (t > 0; zero for t < 0)` |
| 736 | `14e3fa4f` | `Row` | `1/sqrt((s + b)**2 + a**2), Re(s) > -b (a > 0)` | `e**(-b*t)*J_0(a*t) (t > 0; zero for t < 0)` |
| 737 | `86a9ef18` | `Row` | `1/sqrt((s + b)**2 - a**2), Re(s) > a - b (a > 0)` | `e**(-b*t)*I_0(a*t) (t > 0; zero for t < 0)` |
| 738 | `f25866d5` | `Row` | `a**(-nu)*(sqrt((s + b)**2 + a**2) - (s + b))**nu/sqrt((s + b)**2 + a**2), Re(s) > -b (nu > -1, a > 0)` | `e**(-b*t)*J_nu(a*t) (t > 0; zero for t < 0)` |
| 739 | `6b52c697` | `Row` | `(2/(pi*sqrt(s**2 + 4*a**2)))*K(2*a/sqrt(s**2 + 4*a**2)), Re(s) > 0 (K complete elliptic integral of the first kind, modulus convention)` | `J_0(a*t)**2 (t > 0; zero for t < 0)` |
| 740 | `359b1fcd` | `Row` | `e**(b*(s - sqrt(s**2 + a**2)))/sqrt(s**2 + a**2), Re(s) > 0 (a > 0, b >= 0)` | `J_0(a*sqrt(t**2 + 2*b*t)) (t > 0; zero for t < 0)` |
| 741 | `a8b167f2` | `Row` | `1/(s*sqrt(s**2 + a**2)), Re(s) > 0 (a > 0)` | `integral(0..t) J_0(a*u) du (t > 0; zero for t < 0)` |
| 742 | `1b14662f` | `Row` | `a**2/(s**2 + a**2)**(3/2), Re(s) > 0 (a > 0)` | `a*t*J_1(a*t) (t > 0; zero for t < 0)` |
| 743 | `43a5f496` | `Row` | `acosh(s/a)/sqrt(s**2 - a**2), Re(s) > -a (a > 0; principal branch, equals arccos(s/a)/sqrt(a**2 - s**2) for -a < s < a)` | `K_0(a*t) (t > 0; zero for t < 0)` |
| | | | **Special functions: Si, Ci, Ei, E1, Dawson, Fresnel-type** | |
| 744 | `c3f6227e` | `Row` | `atan(a/s)/s, Re(s) > 0 (a > 0)` | `Si(a*t) (t > 0; zero for t < 0)` |
| 745 | `e9f309b8` | `Row` | `-ln(1 + s**2/a**2)/(2*s), Re(s) > 0 (a > 0)` | `Ci(a*t) (t > 0; zero for t < 0)` |
| 746 | `f2feffea` | `Row` | `ln(1 + s/a)/s, Re(s) > 0 (a > 0; E1(x) = integral(x..inf) e**(-u)/u du)` | `E1(a*t) (t > 0; zero for t < 0)` |
| 747 | `e976349f` | `Row` | `ln(s/a)/(s - a), Re(s) > 0 (a > 0)` | `e**(a*t)*E1(a*t) (t > 0; zero for t < 0)` |
| 748 | `20a9f4ab` | `Row` | `-ln(1 + s/a)/s, Re(s) > 0 (a > 0)` | `Ei(-a*t) (t > 0; zero for t < 0)` |
| 749 | `a811da77` | `Row` | `atan(1/(s + a)), Re(s) > -a` | `sin(t)/t * e**(-a*t) (t > 0; zero for t < 0)` |
| 750 | `7d7333e5` | `Row` | `ln(1 + a/s), Re(s) > max(0, -a) (a > -s)` | `(1 - e**(-a*t))/t (t > 0; zero for t < 0)` |
| 751 | `18ff9cec` | `Row` | `ln((s + b)/(s + a)), Re(s) > -min(a, b)` | `(e**(-a*t) - e**(-b*t))/t (t > 0; zero for t < 0)` |
| 752 | `0374d1ca` | `Row` | `(1/2)*ln(1 - a**2/s**2), Re(s) > a (a > 0)` | `(1 - cosh(a*t))/t (t > 0; zero for t < 0)` |
| | | | **Orthogonal polynomials** | |
| 753 | `58d4fce3` | `Row` | `1/s, Re(s) > 0` | `L_0(t) (t > 0; zero for t < 0)` |
| 754 | `89e175aa` | `Row` | `(s - 1)/s**2, Re(s) > 0` | `L_1(t) (t > 0; zero for t < 0)` |
| 755 | `ef447b36` | `Row` | `(s - 1)**n/s**(n + 1), Re(s) > 0 (Laguerre polynomial, n integer >= 0)` | `L_n(t) (t > 0; zero for t < 0)` |
| 756 | `7efe2783` | `Row` | `(s - a)**n/s**(n + 1), Re(s) > 0 (a > 0)` | `L_n(a*t) (t > 0; zero for t < 0)` |
| 757 | `09c066cf` | `Row` | `(s + b - a)**n/(s + b)**(n + 1), Re(s) > -b` | `e**(-b*t)*L_n(a*t) (t > 0; zero for t < 0)` |
| | | | **Mittag-Leffler, Prabhakar, and fractional-order kernels** | |
| 758 | `d8603ed3` | `Row` | `s**(alpha - beta)/(s**alpha + a), Re(s) > a**(1/alpha) (alpha > 0, beta > 0, a > 0; E_(alpha,beta) two-parameter Mittag-Leffler)` | `t**(beta - 1)*E_(alpha,beta)(-a*t**alpha) (t > 0; zero for t < 0)` |
| 759 | `fe39b5fe` | `Row` | `1/(s**alpha + a), Re(s) > a**(1/alpha) (alpha > 0, a > 0)` | `t**(alpha - 1)*E_(alpha,alpha)(-a*t**alpha) (t > 0; zero for t < 0)` |
| 760 | `6431b536` | `Row` | `a/(s*(s**alpha + a)), Re(s) > a**(1/alpha) (alpha > 0, a > 0)` | `1 - E_(alpha,1)(-a*t**alpha) (t > 0; zero for t < 0)` |
| 761 | `6833c81b` | `Row` | `s**(alpha - beta)/(s**alpha - w), Re(s) > abs(w)**(1/alpha) (alpha, beta > 0, w real)` | `t**(beta - 1)*E_(alpha,beta)(w*t**alpha) (t > 0; zero for t < 0)` |
| 762 | `080487f9` | `Row` | `s**(alpha*gam - beta)/(s**alpha - w)**gam, Re(s) > abs(w)**(1/alpha) (Prabhakar kernel, alpha, beta, gam > 0; E^gam_(alpha,beta)(z) = sum_(k>=0) (gam)_k z**k/(k! Gamma(alpha*k + beta)))` | `t**(beta - 1)*E^gam_(alpha,beta)(w*t**alpha) (t > 0; zero for t < 0)` |
| 763 | `da43e2f5` | `Row` | `a**(nu/2)*s**(-nu - 1)*e**(-a/s), Re(s) > 0 (nu > -1, a > 0)` | `t**(nu/2)*J_nu(2*sqrt(a*t)) (t > 0; zero for t < 0)` |
| 764 | `f3506f38` | `Row` | `a**(nu/2)*s**(-nu - 1)*e**(a/s), Re(s) > 0 (nu > -1, a > 0)` | `t**(nu/2)*I_nu(2*sqrt(a*t)) (t > 0; zero for t < 0)` |
| | | | **Hypergeometric and theta-function transforms** | |
| 765 | `2ed23340` | `Row` | `Gamma(beta)*s**(-beta)*(1 - k/s)**(-alpha), Re(s) > max(0, k) (beta > 0; 1F1 confluent hypergeometric)` | `t**(beta - 1)*1F1(alpha; beta; k*t) (t > 0; zero for t < 0)` |
| 766 | `38c62111` | `Row` | `Gamma(beta)*s**(-beta)*e**(k/s), Re(s) > 0 (beta > 0; 0F1(;beta;z) = Gamma(beta)*z**((1-beta)/2)*I_(beta-1)(2*sqrt(z)))` | `t**(beta - 1)*0F1(; beta; k*t) (t > 0; zero for t < 0)` |
| 767 | `e4577777` | `Row` | `Gamma(gam)*s**(-gam)*2F1(alpha, gam; beta; k/s), Re(s) > max(0, k) (gam > 0; 2F1 Gauss hypergeometric, \|k/s\| < 1)` | `t**(gam - 1)*1F1(alpha; beta; k*t) (t > 0; zero for t < 0)` |
| 768 | `2b90fdd7` | `Row` | `sqrt(pi/s)*coth(sqrt(pi*s)), Re(s) > 0 (Jacobi theta; uses sum_(n in Z) 1/(n**2 + x**2) = pi*coth(pi*x)/x)` | `sum_(n=-inf..inf) e**(-pi*n**2*t) = theta_3(0; e**(-pi*t)) (t > 0; zero for t < 0)` |
| 769 | `67e750dc` | `Row` | `(pi*coth(pi*sqrt(s))/sqrt(s) - 1/s)/2, Re(s) > -1` | `sum_(n=1..inf) e**(-n**2*t) (t > 0; zero for t < 0)` |
| | | | **Periodic waves, staircases, and finite pulses** | |
| 770 | `7004f4c3` | `Row` | `w/((s**2 + w**2)*(1 - e**(-pi*s/w))), Re(s) > 0 (w > 0)` | `max(sin(w*t), 0) (half-wave rectified sine)` |
| 771 | `b32f6fde` | `Row` | `w*coth(pi*s/(2*w))/(s**2 + w**2), Re(s) > 0 (w > 0)` | `abs(sin(w*t)) (full-wave rectified sine)` |
| 772 | `2c9aa153` | `Row` | `tanh(a*s/2)/s**2, Re(s) > 0 (a > 0)` | `Triangle wave (slope +-1, period 2a, f = t on [0, a], 2*a - t on [a, 2*a])` |
| 773 | `72a6f309` | `Row` | `1/s**2 - a*e**(-a*s)/(s*(1 - e**(-a*s))), Re(s) > 0 (a > 0)` | `Sawtooth reset ramp f = t mod a (t > 0; zero for t < 0)` |
| 774 | `a0b645a5` | `Row` | `tanh(a*s/2)/s, Re(s) > 0 (a > 0)` | `Square wave (+1, -1, half-period a) = (-1)**floor(t/a)` |
| 775 | `10ee8146` | `Row` | `1/(s*(1 + e**(-a*s))), Re(s) > 0 (a > 0)` | `Unipolar square wave (1 on [0, a), 0 on [a, 2a), period 2a)` |
| 776 | `8e020cfa` | `Row` | `(1 - e**(-b*s))/(s*(1 - e**(-T*s))), Re(s) > 0 (here d = b = 0.7, T = 1.5)` | `Pulse train (height 1, width d, period T, 0 < d < T)` |
| 777 | `e0cd3e13` | `Row` | `1/(s*(e**(a*s) - 1)), Re(s) > 0 (a > 0)` | `Staircase floor(t/a)` |
| 778 | `f364581c` | `Row` | `1/(s*(1 - e**(-a*s))), Re(s) > 0 (a > 0)` | `Staircase ceil(t/a)` |
| 779 | `2a048cad` | `Row` | `1/(s*(1 - b*e**(-s))), Re(s) > max(0, ln(abs(b))) (geometric staircase)` | `sum_(n=0..inf) b**n * H(t - n) (t > 0; zero for t < 0)` |
| 780 | `f2f238f7` | `Row` | `w*(1 + e**(-pi*s/w))/(s**2 + w**2), all s (w > 0)` | `Gate sine (sin(w*t) on [0, pi/w], 0 elsewhere) (t > 0; zero for t < 0)` |
| 781 | `9aed783d` | `Row` | `(1 - e**(-a*s))**2/s**2, all s (a > 0)` | `Triangular pulse (t on [0, a], 2*a - t on [a, 2*a], 0 after)` |
| 782 | `db2fccec` | `Row` | `(1 - e**(-a*s))/s**2, Re(s) > 0 (a > 0)` | `Saturating ramp min(t, a) (t > 0; zero for t < 0)` |
| 783 | `14bcfbe1` | `Row` | `1/s - (1 - e**(-a*s))/(a*s**2), all s (a > 0)` | `Falling ramp pulse (1 - t/a on [0, a], 0 after)` |
| 784 | `561fc6ad` | `Row` | `(1 - e**(-a*s))/(a*s**2) - e**(-a*s)/s, all s (a > 0)` | `Rising ramp pulse (t/a on [0, a], 0 after)` |
| 785 | `2811ec12` | `Row` | `(1 - e**(-(s + b)*T))/(s + b), all s (s != -b; T > 0)` | `Exponential pulse e**(-b*t) on [0, T]` |
| 786 | `7ee7a072` | `Row` | `(2*pi**2/T**2)*(1 - e**(-s*T))/(s*(s**2 + 4*pi**2/T**2)), all s (T > 0)` | `Raised-cosine pulse (1 - cos(2*pi*t/T))/2 on [0, T]` |
| | | | **Logarithms, reciprocals, and rational-in-t functions** | |
| 787 | `28f9654e` | `Row` | `Gamma(p + 1)*(psi(p + 1) - ln(s))/s**(p + 1), Re(s) > 0 (p > -1; psi digamma)` | `t**p*ln(t) (t > 0; zero for t < 0)` |
| 788 | `86224f9a` | `Row` | `-sqrt(pi/s)*(gamma_E + 2*ln(2) + ln(s)), Re(s) > 0` | `t**(-1/2)*ln(t) (t > 0; zero for t < 0)` |
| 789 | `de61ff61` | `Row` | `-(gamma_E + ln(s + a))/(s + a), Re(s) > -a` | `e**(-a*t)*ln(t) (t > 0; zero for t < 0)` |
| 790 | `23b69ad1` | `Row` | `(1 - gamma_E - ln(s))/s**2, Re(s) > 0` | `t*ln(t) (t > 0; zero for t < 0)` |
| 791 | `a7f2943c` | `Row` | `-(gamma_E + ln(s/a))/s, Re(s) > 0 (a > 0)` | `ln(a*t) (t > 0; zero for t < 0)` |
| 792 | `aebbb4b3` | `Row` | `e**(a*s)*E1(a*s), Re(s) > 0 (a > 0)` | `1/(t + a) (t > 0; zero for t < 0)` |
| 793 | `e7ddf3ba` | `Row` | `1/a - s*e**(a*s)*E1(a*s), Re(s) > 0 (a > 0)` | `1/(t + a)**2 (t > 0; zero for t < 0)` |
| 794 | `882931f6` | `Row` | `sqrt(pi/s)*e**(a*s)*erfc(sqrt(a*s)), Re(s) > 0 (a > 0)` | `1/sqrt(t + a) (t > 0; zero for t < 0)` |
| 795 | `dca683d2` | `Row` | `(Ci(a*s)*sin(a*s) - si(a*s)*cos(a*s))/a, Re(s) > 0 (a > 0; si(x) = Si(x) - pi/2)` | `1/(t**2 + a**2) (t > 0; zero for t < 0)` |
| 796 | `4da700ec` | `Row` | `-Ci(a*s)*cos(a*s) - si(a*s)*sin(a*s), Re(s) > 0 (a > 0; si(x) = Si(x) - pi/2)` | `t/(t**2 + a**2) (t > 0; zero for t < 0)` |
| 797 | `41d8adda` | `Row` | `(2/s)*(ln(a) - cos(a*s)*Ci(a*s) - sin(a*s)*si(a*s)), Re(s) > 0 (a > 0; si(x) = Si(x) - pi/2)` | `ln(t**2 + a**2) (t > 0; zero for t < 0)` |
| 798 | `fb94a66a` | `Row` | `(psi((s + 2)/2) - psi((s + 1)/2))/2, Re(s) > -1` | `1/(1 + e**t) (t > 0; zero for t < 0)` |
| 799 | `e160a518` | `Row` | `(psi((s + 1)/2) - psi(s/2))/2, Re(s) > 0` | `1/(1 + e**(-t)) (t > 0; zero for t < 0)` |
| 800 | `4dc7ad91` | `Row` | `psi_1(s + 1), Re(s) > -1 (psi1 = trigamma function)` | `t/(e**t - 1) (t > 0; zero for t < 0)` |
| | | | **Square-root arguments (continued)** | |
| 801 | `631a20ac` | `Row` | `e**(a/s)/sqrt(s), Re(s) > 0 (a > 0)` | `cosh(2*sqrt(a*t))/sqrt(pi*t) (t > 0; zero for t < 0)` |
| 802 | `bb0870b1` | `Row` | `e**(-a/s)/sqrt(s), Re(s) > 0 (a > 0)` | `cos(2*sqrt(a*t))/sqrt(pi*t) (t > 0; zero for t < 0)` |
| 803 | `5960a7c4` | `Row` | `e**(a/s)/s**(3/2), Re(s) > 0 (a > 0)` | `sinh(2*sqrt(a*t))/sqrt(pi*a) (t > 0; zero for t < 0)` |
| 804 | `8e0c094b` | `Row` | `sqrt(pi)*a*e**(a**2/(4*s))/(2*s**(3/2)), Re(s) > 0 (a real)` | `sinh(a*sqrt(t)) (t > 0; zero for t < 0)` |
| 805 | `14d36de6` | `Row` | `1/s - a*sqrt(pi)*e**(a**2/(4*s))*erfc(a/(2*sqrt(s)))/(2*s**(3/2)), Re(s) > 0 (a >= 0)` | `e**(-a*sqrt(t)) (t > 0; zero for t < 0)` |
| 806 | `1cb58257` | `Row` | `e**(-a**2/(4*s))/s, Re(s) > 0 (a real)` | `J_0(a*sqrt(t)) (t > 0; zero for t < 0)` |
| 807 | `cff8c1b4` | `Row` | `e**(a**2/(4*s))/s, Re(s) > 0 (a real)` | `I_0(a*sqrt(t)) (t > 0; zero for t < 0)` |
| 808 | `21b1256b` | `Row` | `1/(2*a) - (s/(4*a))*sqrt(pi/a)*e**(s**2/(4*a))*erfc(s/(2*sqrt(a))), all s (a > 0)` | `t*e**(-a*t**2) (t > 0; zero for t < 0)` |
| | | | **Probability densities and Laplace-Stieltjes transforms (E[e**(-s*X)] = integral f_X(t) e**(-s*t) dt)** | |
| 809 | `b45121b5` | `Row` | `(lam/(s + lam))**k, Re(s) > -lam (k integer >= 1)` | `Erlang(k, lam) PDF lam**k*t**(k-1)*e**(-lam*t)/(k-1)!` |
| 810 | `3fa859f9` | `Row` | `a*b/((s + a)*(s + b)), Re(s) > -min(a, b)` | `Hypoexponential (two stages, rates a != b) PDF a*b*(e**(-a*t) - e**(-b*t))/(b - a)` |
| 811 | `97fac9fa` | `Row` | `q*a/(s + a) + (1 - q)*b/(s + b), Re(s) > -min(a, b) (0 <= q <= 1)` | `Hyperexponential (two phases) PDF q*a*e**(-a*t) + (1 - q)*b*e**(-b*t)` |
| 812 | `1cedf009` | `Row` | `(1 + 2*s)**(-k/2), Re(s) > -1/2 (k > 0)` | `Chi-square(k) PDF t**(k/2 - 1)*e**(-t/2)/(2**(k/2)*Gamma(k/2))` |
| 813 | `59b7c7a2` | `Row` | `e**((lam/mu)*(1 - sqrt(1 + 2*mu**2*s/lam))), Re(s) > -lam/(2*mu**2) (mu, lam > 0)` | `Inverse Gaussian(mu, lam) PDF sqrt(lam/(2*pi*t**3))*e**(-lam*(t - mu)**2/(2*mu**2*t))` |
| 814 | `4dcf2b72` | `Row` | `e**(-sqrt(2*c*s)), Re(s) >= 0 (c > 0; stable law of index 1/2)` | `Levy(c) PDF sqrt(c/(2*pi))*t**(-3/2)*e**(-c/(2*t))` |
| 815 | `d47689fb` | `Row` | `1F1(alpha; alpha + beta; -s), all s` | `Beta(alpha, beta) PDF t**(alpha - 1)*(1 - t)**(beta - 1)/B(alpha, beta) on (0, 1)` |
| 816 | `f46dee31` | `Row` | `(s + lam + mu - sqrt((s + lam + mu)**2 - 4*lam*mu))/(2*lam), Re(s) > -(sqrt(lam) - sqrt(mu))**2 (busy-period LST B(s); checked numerically with lam = 0.7, mu = 1.3)` | `M/M/1 busy period density (arrival lam, service mu) e**(-(lam + mu)*t)*I_1(2*sqrt(lam*mu)*t)/(t*sqrt(lam/mu)) (t > 0; zero for t < 0)` |
| 817 | `d82738c6` | `Row` | `(mu - lam)/(s + mu - lam), Re(s) > -(mu - lam) (lam < mu; checked with mu = 1.3, lam = 0.7)` | `M/M/1 sojourn-time density (mu - lam)*e**(-(mu - lam)*t) (t > 0; zero for t < 0)` |
| 818 | `463ebb7d` | `Row` | `lam*e**(-d*s)/(s + lam), Re(s) > -lam (shift d >= 0; checked with d = 0.9)` | `Shifted exponential PDF lam*e**(-lam*(t - d))*H(t - d)` |
| 819 | `0fa6711d` | `Row` | `1/(1 + b*s)**2, Re(s) > -1/b` | `Gamma(2, 1/b) PDF t*e**(-t/b)/b**2` |
| 820 | `d674b401` | `Row` | `q*lam/(s + lam) + (1 - q)*lam**2/(s + lam)**2, Re(s) > -lam` | `Mixture of Erlang-1 and Erlang-2 (weights q, 1 - q, rate lam) (t > 0; zero for t < 0)` |
| 821 | `4447d834` | `Row` | `(1 - e**(-s))/s, all s` | `Uniform(0, 1) PDF` |
| 822 | `2958fbea` | `Row` | `((1 - e**(-c*s))/(c*s))**2, all s (c > 0; equals the LST of the sum of two independent Uniform(0, c))` | `Triangular(0, c, 2c) PDF` |


### Part P06 — NUMERICAL INVERSION OF THE LAPLACE TRANSFORM  (leaves 823..886)


#### P06.C01 Numerical Inversion Algorithms, Parameters, and Error Behaviour  (leaves 823..860, 38 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 823 | `1dfaba81` | `Rule` | `Numerical Inversion Problem` | `given samples or a program for F(s) in a half-plane, approximate f(t) at chosen t > 0; the difficulty is that real-axis data determine f only through an ill-posed operation, so complex samples (Talbot, Fourier-series, Euler, de Hoog) or exact arithmetic (Stehfest, Post-Widder) are required` |
| 824 | `aeaece86` | `Rule` | `Post Widder Formula: f(t) = lim_(k->inf) ((-1)**k/k!) * (k/t)**(k+1) * F^(k)(k/t), valid at continuity points of f; for F = 1/(s + 1) the k-th approximant is (1 + t/k)**(-(k+1))` | `e**(-t)` |
| 825 | `23046f6e` | `Rule` | `Post Widder Error` | `the k-th approximant f_k(t) = f(t) + c_1(t)/k + c_2(t)/k**2 + ... for smooth f, so convergence is only O(1/k) (logarithmic in work)` |
| 826 | `5fce70ea` | `Rule` | `Post Widder Extrapolation (Salzer)` | `f(t) ~ sum_(j=1..n) ((-1)**(n-j)*j**n/(j!*(n-j)!)) * f_j(t) with f_j the Post-Widder approximants, which removes the first n-1 error terms of the 1/k expansion (for F = 1/(s + 1), t = 1, n = 6 it gives 0.367872 versus e**(-1) = 0.367879)` |
| 827 | `a3b3de7e` | `Rule` | `Post Widder Practical Limit` | `it needs high-order derivatives of F, which are numerically unstable in floating point; use symbolic derivatives or multiprecision arithmetic` |
| 828 | `f833d364` | `Rule` | `Gaver Functionals: f_n(t) = (n*ln(2)/t)*binomial(2*n, n)*sum_(k=0..n) (-1)**k*binomial(n, k)*F((n + k)*ln(2)/t)` | `f(t) as n -> inf, again with an O(1/n) error expansion` |
| 829 | `0fd18337` | `Rule` | `Gaver Stehfest Algorithm` | `f(t) ~ (ln(2)/t) * sum_(k=1..N) V_k*F(k*ln(2)/t) with N even and V_k = (-1)**(k + N/2) * sum_(j=floor((k+1)/2)..min(k, N/2)) j**(N/2)*(2*j)!/((N/2 - j)!*j!*(j - 1)!*(k - j)!*(2*j - k)!)` |
| 830 | `fcbb9fa0` | `Rule` | `Stehfest Weights N = 12` | `V_1..V_12 = -1/60, 961/60, -1247, 82663/3, -1579685/6, 13241387/10, -58375583/15, 21159859/3, -16010673/2, 11105661/2, -10777536/5, 1796256/5 (sum of V_k is 0)` |
| 831 | `2066d29c` | `Rule` | `Stehfest Properties` | `uses only real values of F (N evaluations), works well for smooth non-oscillatory f; error grows for oscillatory f such as sin(t) (N = 12 gives 0.0320 at t = 3 versus sin(3) = 0.1411) and for discontinuous f` |
| 832 | `3fb16e12` | `Rule` | `Stehfest Precision Requirement` | `the weights alternate in sign with maximal magnitude about 10**(0.6*N) (8.0e6 for N = 12), so roughly 0.6*N digits are lost to cancellation and the working precision must exceed the target accuracy by that amount; in double precision the useful range is N around 10 to 16` |
| 833 | `c419e346` | `Rule` | `Stehfest Is Salzer Acceleration Of Gaver` | `the V_k come from Salzer's Richardson-type extrapolation of Gaver's sequence, which improves the O(1/n) convergence dramatically for smooth f (Gaver n = 10 gives 0.348 for e**(-1) = 0.368, Stehfest N = 12 gives 0.36788)` |
| 834 | `133e4462` | `Rule` | `Fixed Talbot Method` | `f(t) ~ (2/(5*t)) * sum_(k=0..M-1) Re[gamma_k*F(delta_k/t)] with delta_0 = 2*M/5, delta_k = (2*k*pi/5)*(cot(k*pi/M) + i), gamma_0 = e**(delta_0)/2, gamma_k = (1 + i*(k*pi/M)*(1 + cot(k*pi/M)**2) - i*cot(k*pi/M))*e**(delta_k)` |
| 835 | `1c3a6ec6` | `Rule` | `Talbot Accuracy` | `the fixed Talbot formula gains about 0.6*M correct digits using M complex evaluations of F, provided the working precision is at least about M digits; for F = 1/(s + 1) and M = 24 the error at t = 1 is below 1e-12` |
| 836 | `b09b7b82` | `Rule` | `Talbot Original Contour` | `s(theta) = r*theta*(cot(theta) + i), -pi < theta < pi, with r = 2*M/(5*t); the contour starts and ends in the left half-plane, wraps the negative real axis and keeps abs(e**(s*t)) small away from the singularities` |
| 837 | `3569489b` | `Rule` | `Talbot Requirements` | `F must be analytic outside a neighbourhood of the negative real axis (poles, branch cuts on the negative axis); it handles sqrt(s), ln(s), s**alpha and delays e**(-a*s) for t > a poorly or only with modified contours` |
| 838 | `53c2825c` | `Rule` | `Talbot Deformed Contours` | `Bromwich line deformed to a Hankel-type contour (parabola, hyperbola or cotangent) lets the integrand decay like e**(-c*abs(theta)) so a trapezoid or midpoint rule converges geometrically in the number of nodes` |
| 839 | `f6b18eab` | `Rule` | `Fourier Series Dubner Abate` | `f(t) ~ (e**(c*t)/T) * (F(c)/2 + sum_(k=1..N) Re[F(c + i*k*pi/T)*e**(i*k*pi*t/T)]) for 0 < t < 2*T; trapezoid rule on the Bromwich line with step pi/T` |
| 840 | `dac9ec3b` | `Rule` | `Fourier Series Discretisation Error` | `the periodisation (aliasing) error is sum_(k>=1) e**(-2*k*c*T)*(f(2*k*T + t) + e**(2*c*t)*f(2*k*T - t)); with c = A/(2*t), T = t it is about e**(-A) times the size of f (A = 18.4 gives about 1e-8)` |
| 841 | `363b2f22` | `Rule` | `Euler Algorithm Abate Whitt` | `f(t) ~ sum_(k=0..m) binomial(m, k)*2**(-m)*s_(n + k)(t) with s_n(t) = (e**(A/2)/(2*t))*Re F(A/(2*t)) + (e**(A/2)/t) * sum_(k=1..n) (-1)**k*Re F((A + 2*k*pi*i)/(2*t)); standard values A = 18.4, n = 15, m = 11 (27 complex evaluations of F per t)` |
| 842 | `007cd5e1` | `Rule` | `Euler Algorithm Check` | `for F = 1/(s + 1) and F = 1/(s**2 + 1) with A = 18.4, n = 15, m = 11 the values at t = 0.5, 1, 3 agree with e**(-t) and sin(t) to about 1e-8` |
| 843 | `8fe5fe4d` | `Rule` | `Euler Summation` | `repeated averaging (binomial weights) of the partial sums of an alternating series accelerates convergence; it is the acceleration used in the Euler algorithm and in Crump's epsilon-algorithm variants` |
| 844 | `67dc2057` | `Rule` | `Epsilon And QD Acceleration` | `Crump and de Hoog accelerate the Fourier series with the epsilon algorithm or the quotient-difference (continued fraction) algorithm; de Hoog-Knight-Stokes uses 2*M + 1 terms with parameters T about 2*t_max and c slightly above the abscissa of convergence` |
| 845 | `5c8f041e` | `Rule` | `De Hoog Algorithm` | `for time 0 < t < 2*T evaluate F(c + i*k*pi/T), k = 0..2*M, build the continued-fraction coefficients by the qd algorithm, and evaluate the Pade-type approximant at z = e**(i*pi*t/T); robust for oscillatory and discontinuous f` |
| 846 | `11750d77` | `Rule` | `Weeks Method` | `expand f(t) = e**(sigma*t) * sum_(n>=0) a_n*e**(-b*t)*L_n(2*b*t) with Laguerre polynomials; since L{e**(-b*t)*L_n(2*b*t)}(s) = (s - b)**n/(s + b)**(n+1), the a_n are Taylor coefficients of a Moebius-transformed F, computed by FFT on a circle` |
| 847 | `e6d6f2aa` | `Rule` | `Weeks Parameters` | `sigma must exceed the abscissa of convergence and b controls the Laguerre scale; optimal (sigma, b) can be found by minimising a bound on the truncation error (Weideman); effective for smooth f` |
| 848 | `1599c524` | `Rule` | `Bromwich Quadrature With Midpoint Rule` | `for the Talbot contour s(theta) the integrand is analytic and periodic in theta, so the midpoint rule on N points has error O(e**(-c*N)) (geometric)` |
| 849 | `20ec7acc` | `Rule` | `Choice Of c` | `for Fourier-series methods take c about sigma_0 + (ln(1/eps))/(2*T) to balance discretisation error e**(-2*c*T) against growth e**(c*t) of the integrand and loss of precision` |
| 850 | `42a3d349` | `Rule` | `Cost Comparison` | `Stehfest N real evaluations of F per t; Talbot M complex evaluations per t; Euler 27 complex evaluations per t; de Hoog 2*M + 1 complex evaluations shared over all t in (0, 2*T) (so cheap for many t)` |
| 851 | `17fe088a` | `Rule` | `Applicability Summary` | `Stehfest for smooth monotone f and real F; Talbot for F analytic off the negative axis; Euler and de Hoog for general F including oscillation; Weeks for smooth f; Post-Widder only in exact arithmetic` |
| 852 | `54597f8a` | `Rule` | `Inversion Of Rational Functions With Delays` | `for F(s) = R(s)*e**(-a*s) invert R and shift by a; for F = N(s)/(D(s) + M(s)*e**(-a*s)) expand in the geometric series sum_k (-M*e**(-a*s)/D)**k and shift term by term (valid where abs(M*e**(-a*s)/D) < 1)` |
| 853 | `6e2668e6` | `Rule` | `Numerical Inversion Of Sqrt Type Functions` | `for F containing sqrt(s) or s**alpha use a Talbot or Hankel contour wrapping the cut; fixed Talbot in double precision gives about 11 to 12 digits for e**(-sqrt(s)) at t = 1 (error 5e-12 at M = 16, 2e-13 at M = 24 against e**(-1/4)/(2*sqrt(pi)))` |
| 854 | `b96126d2` | `Rule` | `Numerical Inversion Of Bessel Type Functions` | `F(s) = 1/sqrt(s**2 + 1) has poles at s = +-i, so Bromwich needs c > 0; Euler and de Hoog handle it; Stehfest converges slowly because J_0 oscillates` |
| 855 | `99e590bc` | `Rule` | `Detecting Discontinuities` | `at a jump f(t_0) the Fourier-series methods converge to (f(t_0+) + f(t_0-))/2 with Gibbs oscillations of about 9 percent; Talbot loses accuracy near t = a for delays e**(-a*s)` |
| 856 | `22e425da` | `Rule` | `Error Estimation` | `run the algorithm with two parameter sets (M and M + 4, or A and A + 2) and compare; agreement to d digits indicates about d correct digits unless the discretisation and rounding errors cancel by accident` |
| 857 | `f8aa5873` | `Rule` | `Vector And Matrix Inversion` | `for F matrix valued (resolvent (s*I - A)**(-1)) invert entrywise; for e**(t*A) the Talbot contour gives geometric convergence in the number of linear solves (Schmelzer-Trefethen)` |
| 858 | `cf4bfe71` | `Rule` | `Laguerre And Chebyshev Spectral Inversion` | `expansion in Laguerre functions e**(-t/2)*L_n(t) gives L{e**(-t/2)*L_n(t)}(s) = (s - 1/2)**n/(s + 1/2)**(n+1); coefficient recovery needs F on the unit-circle image of the Moebius map` |
| 859 | `eee35673` | `Rule` | `Padé Inversion` | `replace F by a rational Pade approximant at a chosen expansion point and invert exactly by partial fractions; accurate near the expansion regime in t, may introduce spurious poles` |
| 860 | `8b56751d` | `Rule` | `Prony And Exponential Sum Inversion` | `approximate f by sum_j c_j*e**(-lambda_j*t) with K terms from samples; its transform sum c_j/(s + lambda_j) has K poles, and conditioning worsens rapidly with K (Laplace exponential-sum fitting)` |


#### P06.C02 Inverse Problems, Regularisation, And Completely Monotone Recognition  (leaves 861..886, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 861 | `627ef00c` | `Rule` | `Hadamard Ill-Posedness: the map f` | `F = L{f} is injective but not boundedly invertible; f_n(t) = sin(n*t) has transform n/(s**2 + n**2) with sup norm 1/n -> 0 while f_n stays of norm 1, so arbitrarily small data errors produce arbitrarily large errors in f` |
| 862 | `f1327407` | `Rule` | `Compact Operator View` | `for data on a finite interval s in [s_1, s_2] with s_1 > 0, K f(s) = integral(0..inf) e**(-s*t) f(t) dt from L2(0, inf) to L2(s_1, s_2) is Hilbert-Schmidt (integral of 1/(2*s) ds < inf), hence compact with exponentially decaying singular values and the inverse problem is severely ill-posed` |
| 863 | `f18dc42d` | `Rule` | `Picard Condition` | `a solution of K f = F exists in L2 iff sum_n abs(<F, u_n>)**2/sigma_n**2 < inf for the singular system (sigma_n, u_n, v_n) of K` |
| 864 | `d07c4654` | `Rule` | `Tikhonov Regularisation` | `f_alpha = argmin_f \|\|K f - F_delta\|\|**2 + alpha*\|\|f\|\|**2 = (K*K + alpha*I)**(-1) K* F_delta; filter factors sigma_n**2/(sigma_n**2 + alpha)` |
| 865 | `dac886c0` | `Rule` | `Tikhonov With Smoothness` | `replace \|\|f\|\|**2 by \|\|f''\|\|**2 or \|\|L f\|\|**2 to damp oscillations; with a nonnegativity constraint f >= 0 this is the NNLS formulation used in CONTIN-type programs` |
| 866 | `d2399104` | `Rule` | `Truncated SVD` | `f_k = sum_(n<=k) <F_delta, u_n>/sigma_n * v_n with truncation level k chosen from the noise level` |
| 867 | `b4a86d38` | `Rule` | `Discrepancy Principle` | `choose alpha so that \|\|K f_alpha - F_delta\|\| = delta (noise level), giving convergence rate O(delta**(2*mu/(2*mu + 1))) under source conditions` |
| 868 | `dac624a2` | `Rule` | `L-Curve And GCV` | `other parameter choices: corner of the log-log curve (\|\|K f_alpha - F_delta\|\|, \|\|f_alpha\|\|), or minimiser of the generalised cross-validation functional` |
| 869 | `df0660a3` | `Rule` | `Maximum Entropy Inversion` | `maximise S[f] = -integral f(t)*ln(f(t)/m(t)) dt subject to integral e**(-s_j*t) f(t) dt = F_j (j = 1..J); the solution is f(t) = m(t)*exp(-sum_j lambda_j*e**(-s_j*t)) with Lagrange multipliers lambda_j` |
| 870 | `d72cd8ad` | `Rule` | `Exponential Sum Fitting Conditioning` | `Laplace data at integer s_j correspond (x = e**(-t)) to Hausdorff moments, with Hilbert-matrix conditioning growing like 10**(1.5*J) in the number J of data` |
| 871 | `0bd76b9d` | `Rule` | `Relaxation Spectrum Example` | `stress relaxation G(t) = integral H(tau)*e**(-t/tau) d ln(tau) is a Laplace transform in 1/tau, and spectral recovery (CONTIN, Tikhonov, MaxEnt) is the inverse Laplace problem; similar problems occur in NMR T2 relaxometry and dynamic light scattering g1(tau) = integral G(Gamma)*e**(-Gamma*tau) dGamma` |
| 872 | `09e33412` | `Rule` | `Euclidean Correlator Example` | `lattice-field correlators C(tau) = integral rho(omega)*e**(-omega*tau) d omega with rho >= 0 are Laplace transforms of spectral densities; extracting rho(omega) is the inverse Laplace problem` |
| 873 | `2b17e2ff` | `Rule` | `Stieltjes Continued Fraction Link` | `a Stieltjes function F(s) = integral mu(dx)/(s + x) with a determinate moment problem has a J-fraction expansion F(s) = m_0/(s - b_0 - a_1**2/(s - b_1 - ...)) whose convergents are the diagonal Pade approximants of F and converge for s off the support of mu` |
| 874 | `0dc7aeae` | `Rule` | `Completely Monotone Test` | `F is the Laplace transform of a positive function or measure iff F is completely monotone on (0, inf) (Bernstein-Widder); f(t) = sin(t) fails since F = 1/(s**2 + 1) has F'' = (6*s**2 - 2)/(s**2 + 1)**3 which changes sign` |
| 875 | `c9e016a1` | `Rule` | `Completely Monotone Examples` | `1/(s + a)**p (p > 0, a >= 0), e**(-a*sqrt(s)), ln(1 + 1/s), e**(-t*phi(s)) with phi Bernstein, 1/phi(s) with phi Bernstein; each is the transform of a nonnegative measure` |
| 876 | `5cc66235` | `Rule` | `Bernstein Function Reciprocal` | `if phi is a nonzero Bernstein function then 1/phi is completely monotone, i.e. L{U}(s) = 1/phi(s) for the potential measure U of the subordinator with Laplace exponent phi` |
| 877 | `fe858b81` | `Rule` | `Complete Bernstein Functions` | `phi is complete Bernstein iff phi(s)/s is Stieltjes; examples s**alpha (0 < alpha <= 1), ln(1 + s), s/(s + a); their reciprocals are Stieltjes functions` |
| 878 | `1ed2c008` | `Rule` | `Subordinator Transition Density` | `e**(-t*phi(s)) = integral e**(-s*x) p_t(dx) with p_t a probability measure on [0, inf); phi(s) = s**alpha (0 < alpha < 1) gives the one-sided alpha-stable law whose density is obtained by the Hankel/branch-cut formula` |
| 879 | `cd641208` | `Rule` | `Inverse Of Laplace Exponent s**alpha` | `L**(-1){e**(-t*s**alpha)}(x) = (1/pi) sum_(k>=1) ((-1)**(k+1)/k!) * Gamma(alpha*k + 1)*sin(pi*alpha*k)*t**k/x**(alpha*k + 1) (Pollard series for 0 < alpha < 1, x > 0)` |
| 880 | `5218b801` | `Rule` | `Inverse Of Linear Combination Of Powers` | `L**(-1){1/(s**alpha + a)} = t**(alpha - 1)*E_(alpha,alpha)(-a*t**alpha) (completely monotone for 0 < alpha <= 1); the same function is the relaxation kernel of fractional models` |
| 881 | `6040ceef` | `Rule` | `Network Of Exponential Kernels` | `a nonnegative sum of exponentials K(t) = sum_j c_j*e**(-lambda_j*t) has rational (Stieltjes-type) transform sum_j c_j/(s + lambda_j), is completely monotone, and K(abs(t - t')) is a positive-definite kernel on R (each e**(-lambda*abs(tau)) is, and positive-definite kernels are closed under nonnegative mixtures); mixtures approximate power-law memory` |
| 882 | `327615b2` | `Rule` | `State Space Kernel Inversion` | `for H(s) = C*(s*I - A)**(-1)*B the kernel is K(t) = L**(-1){H}(t) = C*e**(t*A)*B; with diagonal A the modal form K(t) = sum_n C_n*B_n*e**(lambda_n*t) is what S4D and S5 evaluate (Vandermonde structure e**(lambda_n*t_k))` |
| 883 | `d00886d1` | `Rule` | `Transfer Function Fitting` | `given a measured kernel K(t) or frequency samples H(i*w), rational approximation (Vector Fitting, AAA, Loewner, balanced truncation) yields a low-order H whose inverse transform is a sum of modes; this is the system-identification route to long-convolution layers` |
| 884 | `12d8d2da` | `Rule` | `Matrix Exponential For Neural ODEs` | `for h' = W*h, h(t) = e**(t*W)*h(0) = L**(-1){(s*I - W)**(-1)}*h(0); Talbot or scaling-and-squaring Pade evaluates it, and eigenvalues of W with Re(lambda) > 0 imply exponential growth of the hidden state` |
| 885 | `32056fe3` | `Rule` | `Fractional Neural Dynamics` | `Caputo fractional neural ODE C_D**alpha h = W*h has solution h(t) = E_alpha(t**alpha*W)*h(0) = L**(-1){s**(alpha - 1)*(s**alpha*I - W)**(-1)}*h(0); power-law memory replaces exponential decay` |
| 886 | `e8b0afa3` | `Rule` | `Laplace Domain Learning` | `methods that learn the Laplace-domain operator (neural operators acting on F(s)) must invert numerically; Stehfest is unstable under network noise, Talbot and de Hoog are preferred, and errors in F amplify according to the ill-posedness above` |


### Part P07 — INVERSION RECIPES, DISTRIBUTIONAL INVERSES, AND CHANGE-OF-VARIABLE RULES  (leaves 887..919)


#### P07.C01 Residue Recipes, Distributional Inverses, And Variable Substitutions  (leaves 887..919, 33 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 887 | `ea7237ee` | `Rule` | `Residue Of Sine Transform` | `w/(s**2 + w**2) has simple poles at s = +-i*w with residues e**(+-i*w*t)/(+-2*i), summing to sin(w*t)` |
| 888 | `668f4d8b` | `Rule` | `Residue Of Damped Sine Transform` | `1/((s + a)**2 + w**2) has poles -a +- i*w with residues e**((-a +- i*w)*t)/(+-2*i*w), summing to e**(-a*t)*sin(w*t)/w` |
| 889 | `1d86d8c0` | `Rule` | `Residue At Double Pole` | `Res(e**(s*t)/(s + a)**2, s = -a) = t*e**(-a*t); at a triple pole t**2*e**(-a*t)/2` |
| 890 | `9dc7a14e` | `Rule` | `Residue At Origin Of 1 Over s^n` | `Res(e**(s*t)/s**n, s = 0) = t**(n-1)/(n-1)!` |
| 891 | `77dfd3fd` | `Rule` | `Residue Leibniz Form` | `if F(s) = G(s)/(s - p)**m with G analytic at p then the residue of F*e**(s*t) at p equals e**(p*t) * sum_(j=0..m-1) (G^(j)(p)/j!) * t**(m-1-j)/(m-1-j)!` |
| 892 | `9055dc12` | `Rule` | `Zero Pole Cancellation: a numerator zero at a pole removes that mode, e.g. (s + 1)/((s + 1)*(s + 2)) = 1/(s + 2)` | `e**(-2*t); in state-space terms an uncontrollable or unobservable mode` |
| 893 | `79b0d3c8` | `Rule` | `Pole Location Dictionary` | `pole at s = 0 gives a constant or ramp term; real negative pole decays; real positive pole grows e**(p*t); imaginary pair gives undamped oscillation; complex pair with Re < 0 damped oscillation, with Re > 0 growing oscillation` |
| 894 | `44f1335f` | `Rule` | `Scale And Shift Substitution` | `L**(-1){F(a*s + b)}(t) = (1/a)*e**(-b*t/a)*f(t/a) (a > 0)` |
| 895 | `4496738d` | `Rule` | `Inverse Of F(sqrt(s))` | `if F(p) = integral(0..inf) e**(-p*u) phi(u) du then L**(-1){F(sqrt(s))}(t) = (1/(2*sqrt(pi)*t**(3/2))) integral(0..inf) u*e**(-u**2/(4*t))*phi(u) du (example: F(p) = 1/p, phi = 1 gives 1/sqrt(pi*t))` |
| 896 | `96443feb` | `Rule` | `Inverse Of F(s)/s**n By Repeated Integration` | `L**(-1){F(s)/s**n}(t) = integral(0..t) (t - u)**(n-1)/(n-1)! f(u) du` |
| 897 | `a570de91` | `Rule` | `Inverse Of s**n F(s)` | `L**(-1){s**n*F(s)} = f^(n)(t)*H(t) + sum_(k=0..n-1) f^(k)(0+)*delta^(n-1-k)(t) (classical derivative for t > 0 plus the impulses produced by the initial values; distributional derivative of f*H)` |
| 898 | `f5dc3907` | `Rule` | `Inverse Of Exponential In 1/s` | `L**(-1){e**(-a/s)} = delta(t) - sqrt(a/t)*J_1(2*sqrt(a*t)) and L**(-1){e**(a/s)} = delta(t) + sqrt(a/t)*I_1(2*sqrt(a*t))` |
| 899 | `5a780d96` | `Rule` | `Inverse Of Hyperbolic Functions Of s: 1/cosh(s) = 2*sum_(n>=0) (-1)**n*e**(-(2*n + 1)*s)` | `2*sum (-1)**n*delta(t - (2*n + 1)); 1/sinh(s) -> 2*sum_(n>=0) delta(t - (2*n + 1)); coth(s) -> delta(t) + 2*sum_(n>=1) delta(t - 2*n)` |
| 900 | `54e7459e` | `Rule` | `Inverse Of Geometric Series In Delays: 1/(1 + e**(-s)) = sum_(n>=0) (-1)**n*e**(-n*s)` | `sum_(n>=0) (-1)**n*delta(t - n) (alternating comb); e**(-s)/(1 - e**(-s)) -> sum_(n>=1) delta(t - n)` |
| 901 | `9c93e145` | `Rule` | `Inverse Of Fractional Power s**alpha` | `L**(-1){s**alpha} = t**(-alpha-1)/Gamma(-alpha) in the sense of Hadamard finite part (alpha not in N), the kernel of the fractional derivative of order alpha` |
| 902 | `7eb98607` | `Rule` | `Inverse Of A Product Of Powers` | `L**(-1){(s + a)**(-mu)*(s + b)**(-nu)} = (t**(mu+nu-1)*e**(-a*t)/Gamma(mu + nu)) * 1F1(nu; mu + nu; (a - b)*t) for mu, nu > 0; for mu = nu = 1/2 this is e**(-(a+b)*t/2)*I_0((a - b)*t/2)` |
| 903 | `2b298d47` | `Rule` | `Inverse Of Reciprocal Of A Laplace Exponent` | `if phi is Bernstein then L**(-1){1/phi(s)} is the potential measure U of the subordinator (U(dx) = integral(0..inf) P(X_t in dx) dt)` |
| 904 | `6d1187cd` | `Rule` | `Inverse Of Rational Function With Equal Degrees` | `F(s) = (b_n*s**n + ...)/(s**n + ...) = b_n + (strictly proper part), so f(t) = b_n*delta(t) + L**(-1){strictly proper part}` |
| 905 | `b009714d` | `Rule` | `Inverse Of Matrix Fraction` | `L**(-1){N(s)*D(s)**(-1)} for polynomial matrices is C*e**(t*A)*B for any minimal realisation (A, B, C) of the proper part` |
| 906 | `3e4f7ec0` | `Rule` | `Inverse Of Integral Of Transform Over s` | `L**(-1){integral(s..inf) F(u) du} = f(t)/t whenever f(t)/t is locally integrable at 0 (f(0+) = 0 or f(t) = O(t))` |
| 907 | `32405b58` | `Rule` | `Distributional Inverse At t = 0` | `the inverse of F(s) = s**n/(s + a) is delta^(n-1)(t) - a*delta^(n-2)(t) + ... + (-a)**(n-1)*delta(t) + (-a)**n*e**(-a*t)*H(t) (polynomial division)` |
| 908 | `9f1b3939` | `Rule` | `Inverse Of Proper Rational By Polynomial Division: s**2/(s + a) = s - a + a**2/(s + a)` | `delta'(t) - a*delta(t) + a**2*e**(-a*t)*H(t)` |
| 909 | `866d9036` | `Rule` | `Table Of Initial Value Checks` | `for strictly proper F(s) = P/Q with deg Q - deg P = r, f(0+) = 0 for r >= 2, f(0+) = lead coefficient ratio for r = 1, and f^(r-1)(0+) = b_m/a_n` |
| 910 | `7815bb7d` | `Rule` | `Relative Degree And Smoothness: if F(s) = O(s**(-r)) as s` | `inf then f*H is r - 2 times continuously differentiable and its derivative of order r - 1 has a jump of size lim_(s->inf) s**r*F(s) at t = 0 (r = 1: f jumps, r = 2: f continuous with a kink)` |
| 911 | `f3866841` | `Rule` | `Initial Slope From Transfer Function` | `g'(0+) = lim_(s->inf) s*(s*G(s) - g(0+)) for the impulse response of a proper system without direct term` |
| 912 | `815f831f` | `Rule` | `Inverse Laplace Of Series Resolvent` | `L**(-1){sum_k A**k/s**(k+1)} = sum_k A**k*t**k/k! = e**(t*A) for all A (entire in t)` |
| 913 | `3ca19f94` | `Rule` | `Stability From Inverse: for a proper rational F, f is absolutely integrable iff f` | `0 iff all poles lie in the open left half-plane; poles on the imaginary axis give bounded (simple) or unbounded (repeated) non-decaying terms, and poles in the right half-plane give exponential growth` |
| 914 | `365a89d0` | `Rule` | `Paley Wiener Theorem` | `f in L2(0, inf) iff F is analytic on Re(s) > 0 with sup_(sigma>0) integral abs(F(sigma + i*w))**2 dw < inf (F in H2 of the right half-plane); then norm(f)_2**2 = (1/(2*pi)) integral abs(F(i*w))**2 dw` |
| 915 | `aed1bec8` | `Rule` | `Paley Wiener Compact Support` | `f in L2 with support in [0, T] iff F is entire, square integrable on the imaginary axis, and abs(F(s)) <= C*e**(T*max(0, -Re(s))) (entire function of exponential type T)` |
| 916 | `cb409efe` | `Rule` | `Compact Support Growth Bound` | `for f supported on [0, T], F is entire and abs(F(s)) <= (integral abs(f)) * e**(T*max(0, -Re(s))); the Bromwich integral gives the same f for every real c` |
| 917 | `7411eabe` | `Rule` | `Titchmarsh Convolution Theorem` | `if f and g are locally integrable on [0, inf) and f * g = 0 on [0, T] then there are a, b >= 0 with a + b >= T, f = 0 on [0, a), g = 0 on [0, b); consequence for inverse: supports add under products of transforms` |
| 918 | `0a33e5ef` | `Rule` | `Operational Calculus Of Mikusinski` | `the convolution ring of causal locally integrable functions has no zero divisors (Titchmarsh theorem), so its field of fractions of convolution quotients contains the differentiation operator s as 1/(H(t)), giving a rigorous algebraic inverse Laplace calculus for rational and exponential operators` |
| 919 | `886ec635` | `Rule` | `Heaviside Operational Calculus Example` | `with p = d/dt, 1/(p + a) acts on an input u as convolution with e**(-a*t)*H(t); applied to the impulse it returns e**(-a*t)*H(t) = L**(-1){1/(s + a)}; (p**2 + w**2)**(-1) applied to the impulse gives sin(w*t)*H(t)/w and applied to the unit step gives (1 - cos(w*t))*H(t)/w**2` |


# 17. REGENERATION
Rebuild `.vilt` from `inv-laplace-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
