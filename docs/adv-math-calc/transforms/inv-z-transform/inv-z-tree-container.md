# INVERSE Z-TRANSFORM TREE CONTAINER — `InvZTransformTree` (`$std::tree::inv_z_transform`) : A FROZEN, ASYNC-ACCESSIBLE CONTOUR / RESIDUE / LAURENT TREE OVER `inv-z-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::inv_z_transform` of the **`std-graph-tree`** package (`$default` scope), inverse counterpart to `$std::tree::z_transform`.
- **NOTE**: Its leaves are **exactly the 843 entries** of [`inv-z-transforms.md`](./inv-z-transforms.md) (627 table rows + 216 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a z-domain transform `X(z)` and annular ROC `r_1 < |z| < r_2`, what is the sequence `x[n]` via partial fractions, Cauchy residues, Laurent power-series expansion, or IDTFT?"*

```mermaid
flowchart LR
    CAT["inv-z-transforms.md<br/>(843 entries)"] --> BLD["InvZTransformTreeBuilder"] --> VIZT[".vizt (mmap, CRC32C)"] --> TREE["InvZTransformTree"] --> EMIT["InvZEmitter / ResidueLaurent"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **3 Parts**, **12 Chapters**, **32 Groups**, **843 Leaves** (216 rules + 627 rows), **48 branch records**.
- Total Hot Index (Tier 0): **16320 B (~15.9 KiB)**; Cold (Tier 4): 13488 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: InvZKind : u8 { StructuralRule = 0, PartialFraction = 1, LaurentSeries = 2, MatrixResolvent = 3, NumericIFFT = 4 }
$struct: InvZLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: InvZBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: InvZLeafCold { u32 expr_str_off; u32 izt_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, CAUCHY/ROC EMISSION & `.vizt` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`InvZEpochGuard`); `.vizt` magic `"VIZT"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8189..E8196`)
```vetra
$struct: $state_iztree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_iztree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_iztree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_iztree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_iztree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_iztree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_iztree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "inv_z_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_iztree_empty;
    $transition: ($from <- &$state_iztree_empty,          $to <- &$state_iztree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_iztree_ingesting; }
    $transition: ($from <- &$state_iztree_ingesting,      $to <- &$state_iztree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_iztree_canonicalizing; }
    $transition: ($from <- &$state_iztree_canonicalizing, $to <- &$state_iztree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_iztree_phf_building; }
    $transition: ($from <- &$state_iztree_phf_building,   $to <- &$state_iztree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_iztree_frozen_ready; }
    $transition: ($from <- &$state_iztree_empty,          $to <- &$state_iztree_mmap_readonly,  $guard <- (vizt_opened == true))            { $current_state <- &$state_iztree_mmap_readonly; }
    $transition: ($from <- &$state_iztree_mmap_readonly,  $to <- &$state_iztree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_iztree_corrupted; }
}
$struct: InvZRuleNotFound        { u32 code <- 8189u; str error_id <- "E8189"; str head; str message; }
$struct: InvZROCMissing          { u32 code <- 8190u; str error_id <- "E8190"; u32 leaf; str message; }
$struct: InvZCatalogCorruptError { u32 code <- 8196u; str error_id <- "E8196"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, InvZKind },
    $struct: { InvZLeafHot, InvZBranchRecord, InvZLeafCold,
               $state_iztree_empty, $state_iztree_ingesting, $state_iztree_canonicalizing, $state_iztree_phf_building, $state_iztree_frozen_ready, $state_iztree_mmap_readonly, $state_iztree_corrupted,
               InvZRuleNotFound, InvZROCMissing, InvZCatalogCorruptError },
    $stmac:  { inv_z_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`z-transforms.md`](../z-tranform/z-transforms.md), [`inv-z-transforms.md`](./inv-z-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations & Contour Inversion** | 0 | 42 | 42 |
| P01.C01 | Core Inverse Z-Transform Rules | 0 | 17 | 17 |
| P01.C02 | Inverse Z-Transforms Table | 17 | 42 | 25 |
| **P02** | **INVERTED Z-TRANSFORM CATALOG COVERAGE** | 42 | 409 | 367 |
| P02.C01 | Inverted Catalog Pairs (from z-transforms.md) | 42 | 409 | 367 |
| **P03** | **EXTENDED INVERSE Z-TRANSFORM HANDBOOK: INVERSION METHODS, ROC FAMILIES, PAIRS, NUMERICS, ASYMPTOTICS, COMBINATORICS AND ESTIMATION** | 409 | 843 | 434 |
| P03.C01 | Inversion Integral, Contour and Residue Methods (Extended) | 409 | 433 | 24 |
| P03.C02 | Power-Series, Long-Division and Recurrence Expansions | 433 | 456 | 23 |
| P03.C03 | Partial-Fraction Expansion Tables (z-form and z**(-1)-form, every case) | 456 | 484 | 28 |
| P03.C04 | ROC-Dependent Inverses (One Rational X(z), Several Sequences) | 484 | 498 | 14 |
| P03.C05 | Extended Inverse Z-Transform Pair Tables (ROC assumption selects the sequence) | 498 | 733 | 235 |
| P03.C06 | Numerical Inversion of Z-Transforms (FFT on a Circle, Abate-Whitt, Error Bounds, Aliasing) | 733 | 753 | 20 |
| P03.C07 | Asymptotics of Coefficients (Singularity Analysis, Darboux, Flajolet-Odlyzko, Saddle Point) | 753 | 782 | 29 |
| P03.C08 | Combinatorial Classes and Standard Constructions (Inverse Direction: from the Transform to the Counting Sequence) | 782 | 806 | 24 |
| P03.C09 | Transfer Functions to Impulse Responses, Inverse Filtering, Equalization, Factorization, Parametric Estimation and Realization | 806 | 843 | 37 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `inv-z-transforms.md`, 915 lines, SHA-256 `561b877ed37b022733e9fcd9bcd5dc2aa63150de6a7f3e4ee88737b4ae8ea732` |
| Table rows parsed | 627 |
| Rule lines parsed | 216 |
| **Leaves emitted below** | **843** |
| Source pipe-lines accounted for | 655 = 627 rows + 22 group rows + 3 header rows + 3 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 843 of 843 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations & Contour Inversion  (leaves 0..41)


#### P01.C01 Core Inverse Z-Transform Rules  (leaves 0..16, 17 leaves)

*Source note*: Convention: Contour Inversion Z**(-1){X(z)}[n] = x[n] = (1/(2*pi*i)) * oint_C X(z) * z**(n - 1) dz, where C is a counterclockwise closed contour inside the annular ROC r_1 < |z| < r_2 enclosing the origin. ROC |z| > R gives a causal (right-sided) sequence; ROC |z| < R gives an anti-causal (left-sided) sequence.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `e9efae60` | `Rule` | `Linearity: Z**(-1){a*X(z) + b*Y(z)}[n]` | `a*x[n] + b*y[n]` |
| 1 | `fcd0b09c` | `Rule` | `Contour Integral Inversion: Z**(-1){X(z)}[n]` | `(1/(2*pi*i)) * oint_C X(z) * z**(n - 1) dz (C inside ROC)` |
| 2 | `a929f0de` | `Rule` | `Cauchy Residue Inversion (n >= 0): Z**(-1){X(z)}[n]` | `sum_(z_k inside C) Res(X(z) * z**(n - 1), z = z_k)` |
| 3 | `9070a7d7` | `Rule` | `Cauchy Residue Inversion (n < 0, outside poles): Z**(-1){X(z)}[n]` | `-sum_(z_k outside C) Res(X(z) * z**(n - 1), z = z_k)` |
| 4 | `d1879cb6` | `Rule` | `Power Series / Laurent Expansion: X(z) = sum_(n=-inf..inf) x[n] * z**(-n) on ROC` | `coefficient of z**(-n) is x[n]` |
| 5 | `6dd9ac6d` | `Rule` | `Time Shift (Delay): Z**(-1){z**(-k) * X(z)}[n]` | `x[n - k]` |
| 6 | `176e9f1f` | `Rule` | `z-Scaling (Exponential Modulation): Z**(-1){X(z / a)}[n]` | `a**n * x[n]` |
| 7 | `a5e88962` | `Rule` | `z-Reversal (Time Reversal): Z**(-1){X(1 / z)}[n]` | `x[-n]` |
| 8 | `456ab2dd` | `Rule` | `z-Differentiation: Z**(-1){-z * dX(z)/dz}[n]` | `n * x[n]` |
| 9 | `d9c82317` | `Rule` | `z-Product (Time Convolution): Z**(-1){X(z) * Y(z)}[n]` | `(x * y)[n] = sum_(k=-inf..inf) x[k] * y[n - k]` |
| 10 | `2f0ddd98` | `Rule` | `Partial Fractions (Simple Pole, causal \|z\| > \|a\|): Z**(-1){A / (1 - a*z**(-1))}[n]` | `A * a**n * u[n]` |
| 11 | `d8287b0f` | `Rule` | `Partial Fractions (Simple Pole, anti-causal \|z\| < \|a\|): Z**(-1){A / (1 - a*z**(-1))}[n]` | `-A * a**n * u[-n - 1]` |
| 12 | `9f006661` | `Rule` | `Partial Fractions (Repeated Pole order k, \|z\| > \|a\|): Z**(-1){A / (1 - a*z**(-1))**k}[n]` | `A * C(n + k - 1, k - 1) * a**n * u[n]` |
| 13 | `5572ed1e` | `Rule` | `Partial Fractions (Complex Conjugate Poles, \|z\| > r): Z**(-1){(1 - r*cos(w0)*z**(-1)) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2))}[n]` | `r**n * cos(w0*n) * u[n]` |
| 14 | `0ddbf13d` | `Rule` | `Partial Fractions (Complex Conjugate Sine, \|z\| > r): Z**(-1){(r*sin(w0)*z**(-1)) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2))}[n]` | `r**n * sin(w0*n) * u[n]` |
| 15 | `fcc64689` | `Rule` | `Improper Rational (long division): polynomial part sum_(k=0..M) b_k*z**(-k)` | `sum_(k=0..M) b_k * delta[n - k]` |
| 16 | `f897c8cd` | `Rule` | `DTFT Inversion Specialization (\|z\|=1 in ROC): x[n]` | `(1/(2*pi)) * integral(-pi..pi) X(e**(i*w)) * e**(i*w*n) dw` |


#### P01.C02 Inverse Z-Transforms Table  (leaves 17..41, 25 leaves)

| ord | key | kind | expression | inverse z-transform x[n] |
|---:|:---|:---|:---|:---|
| | | | **Impulses, steps, powers, and poles** | |
| 17 | `340ca71c` | `Row` | `1` | `delta[n]` |
| 18 | `71ff947d` | `Row` | `z**(-k) (k >= 0)` | `delta[n - k]` |
| 19 | `99ee3280` | `Row` | `z**k (k > 0)` | `delta[n + k]` |
| 20 | `53732db6` | `Row` | `1 / (1 - z**(-1)) = z / (z - 1) (\|z\| > 1)` | `u[n]` |
| 21 | `91621c79` | `Row` | `1 / (1 - z**(-1)) (\|z\| < 1)` | `-u[-n - 1]` |
| 22 | `ca852dbd` | `Row` | `(1 - z**(-N)) / (1 - z**(-1))` | `u[n] - u[n - N] (rectangular pulse 0..N-1)` |
| 23 | `5756e384` | `Row` | `z**(-1) / (1 - z**(-1))**2 = z / (z - 1)**2 (\|z\| > 1)` | `n * u[n]` |
| 24 | `5c99ab2f` | `Row` | `z*(z + 1) / (z - 1)**3 (\|z\| > 1)` | `n**2 * u[n]` |
| 25 | `b3e3ff9d` | `Row` | `1 / (1 - a*z**(-1)) = z / (z - a) (\|z\| > \|a\|)` | `a**n * u[n]` |
| 26 | `38ec75b2` | `Row` | `1 / (1 - a*z**(-1)) (\|z\| < \|a\|)` | `-a**n * u[-n - 1]` |
| 27 | `aee30711` | `Row` | `a*z**(-1) / (1 - a*z**(-1))**2 = a*z / (z - a)**2 (\|z\| > \|a\|)` | `n * a**n * u[n]` |
| 28 | `b58fed13` | `Row` | `1 / (1 - a*z**(-1))**k (\|z\| > \|a\|)` | `C(n + k - 1, k - 1) * a**n * u[n]` |
| 29 | `aca2c1db` | `Row` | `(1 - a**2) / ((1 - a*z**(-1))*(1 - a*z)) (\|a\| < \|z\| < 1/\|a\|)` | `a**\|n\|` |
| | | | **Exponentials, logarithms, and trig** | |
| 30 | `df8140e0` | `Row` | `e**(a / z) (\|z\| > 0)` | `a**n / n! * u[n]` |
| 31 | `1b07d232` | `Row` | `-ln(1 - z**(-1)) = ln(z / (z - 1)) (\|z\| > 1)` | `1 / n * u[n - 1]` |
| 32 | `aa3de3a4` | `Row` | `ln(z / (z - a)) (\|z\| > \|a\|)` | `a**n / n * u[n - 1]` |
| 33 | `ebb34f09` | `Row` | `(1 - cos(w0)*z**(-1)) / (1 - 2*cos(w0)*z**(-1) + z**(-2)) (\|z\| > 1)` | `cos(w0*n) * u[n]` |
| 34 | `4ccf8c11` | `Row` | `sin(w0)*z**(-1) / (1 - 2*cos(w0)*z**(-1) + z**(-2)) (\|z\| > 1)` | `sin(w0*n) * u[n]` |
| 35 | `ab657810` | `Row` | `(1 - r*cos(w0)*z**(-1)) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)) (\|z\| > \|r\|)` | `r**n * cos(w0*n) * u[n]` |
| 36 | `af6cfdc8` | `Row` | `r*sin(w0)*z**(-1) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)) (\|z\| > \|r\|)` | `r**n * sin(w0*n) * u[n]` |
| | | | **Matrix, Generating Function, and Special Sequences** | |
| 37 | `50dff8bc` | `Row` | `z * (z*I - A)**(-1) (\|z\| > rho(A))` | `A**n * u[n] (matrix power)` |
| 38 | `8a74ed3e` | `Row` | `C * (z*I - A)**(-1) * B + D` | `C * A**(n-1) * B * u[n - 1] + D * delta[n] (LTI impulse response)` |
| 39 | `1d09096c` | `Row` | `z / (z**2 - z - 1) (\|z\| > phi)` | `F_n * u[n] (Fibonacci)` |
| 40 | `b4caf6b3` | `Row` | `e**((a/2)*(z + 1/z)) (\|z\| > 0)` | `I_n(a) (Modified Bessel)` |
| 41 | `1e881f0d` | `Row` | `(1 + z**(-1))**N` | `C(N, n) * u[n]` |


### Part P02 — INVERTED Z-TRANSFORM CATALOG COVERAGE  (leaves 42..408)


#### P02.C01 Inverted Catalog Pairs (from z-transforms.md)  (leaves 42..408, 367 leaves)

| ord | key | kind | expression | inverse z-transform x[n] |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 42 | `777a8011` | `Row` | `1, all z in C` | `delta[n]` |
| 43 | `b806dfc2` | `Row` | `z**(-k),` | `delta[n - k] (k >= 0)` |
| 44 | `766dcf8a` | `Row` | `z**k,` | `delta[n + k] (k > 0)` |
| 45 | `695d0840` | `Row` | `1 / (1 - z**(-1)) = z / (z - 1),` | `u[n] (unit step, n >= 0)` |
| 46 | `17a105c5` | `Row` | `1 / (1 - z**(-1)),` | `-u[-n - 1] (anti-causal step)` |
| 47 | `60a6bb43` | `Row` | `(1 - z**(-N)) / (1 - z**(-1)),` | `u[n] - u[n - N] (rectangular pulse 0..N-1)` |
| 48 | `35ddaf0e` | `Row` | `z**(-1) / (1 - z**(-1))**2 = z / (z - 1)**2,` | `n * u[n] (unit ramp)` |
| 49 | `86a7dc85` | `Row` | `z*(z + 1) / (z - 1)**3,` | `n**2 * u[n]` |
| 50 | `39b31e36` | `Row` | `(-z * d/dz)**k (z / (z - 1)),` | `n**k * u[n]` |
| 51 | `bb56c1c8` | `Row` | `1 / (1 - a*z**(-1))**k = z**k / (z - a)**k,` | `C(n + k - 1, k - 1) * a**n * u[n]` |
| 52 | `314900f3` | `Row` | `(1 + z**(-1))**N,` | `C(N, n) * u[n]` |
| 53 | `35d0cef5` | `Row` | `1 / (1 - a*z**(-1)) = z / (z - a),` | `a**n * u[n]` |
| 54 | `67e1f40c` | `Row` | `1 / (1 - a*z**(-1)),` | `-a**n * u[-n - 1]` |
| 55 | `21d30d69` | `Row` | `a*z**(-1) / (1 - a*z**(-1))**2 = a*z / (z - a)**2,` | `n * a**n * u[n]` |
| 56 | `eb0c3431` | `Row` | `n` | `a**` |
| 57 | `1b3956c3` | `Row` | `e**(a / z),` | `a**n / n! * u[n]` |
| 58 | `33f888dc` | `Row` | `-ln(1 - z**(-1)) = ln(z / (z - 1)),` | `1 / n * u[n - 1]` |
| 59 | `106a46ac` | `Row` | `ln(z / (z - a)),` | `a**n / n * u[n - 1]` |
| 60 | `5b9efcff` | `Row` | `-ln(1 - z**(-1)) / (1 - z**(-1)),` | `H_n * u[n - 1] (harmonic numbers)` |
| 61 | `d4d06acf` | `Row` | `(1 - cos(w0)*z**(-1)) / (1 - 2*cos(w0)*z**(-1) + z**(-2)),` | `cos(w0*n) * u[n]` |
| 62 | `39d3f967` | `Row` | `sin(w0)*z**(-1) / (1 - 2*cos(w0)*z**(-1) + z**(-2)),` | `sin(w0*n) * u[n]` |
| 63 | `6aea3a71` | `Row` | `(1 - r*cos(w0)*z**(-1)) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)),` | `r**n * cos(w0*n) * u[n]` |
| 64 | `5d617679` | `Row` | `r*sin(w0)*z**(-1) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)),` | `r**n * sin(w0*n) * u[n]` |
| 65 | `bfe3266b` | `Row` | `(1 - cosh(a)*z**(-1)) / (1 - 2*cosh(a)*z**(-1) + z**(-2)),` | `cosh(a*n) * u[n]` |
| 66 | `69861f5b` | `Row` | `sinh(a)*z**(-1) / (1 - 2*cosh(a)*z**(-1) + z**(-2)),` | `sinh(a*n) * u[n]` |
| 67 | `37b79ce6` | `Row` | `z / (z**2 - z - 1),` | `F_n * u[n] (Fibonacci)` |
| 68 | `e7c36899` | `Row` | `(1 - sqrt(1 - 4/z)) / (2/z),` | `C_n * u[n] (Catalan numbers)` |
| 69 | `44c8d8d0` | `Row` | `z / sqrt(z**2 - 2*x*z + 1),` | `P_n(x) * u[n] (Legendre)` |
| 70 | `3c37a60e` | `Row` | `z*(z - x) / (z**2 - 2*x*z + 1),` | `T_n(x) * u[n] (Chebyshev 1st kind)` |
| 71 | `895864c2` | `Row` | `z**2 / (z**2 - 2*x*z + 1),` | `U_n(x) * u[n] (Chebyshev 2nd kind)` |
| 72 | `0ccc28e5` | `Row` | `(z / (z - 1)) * e**(-x / (z - 1)),` | `L_n(x) * u[n] (Laguerre)` |
| 73 | `af187a00` | `Row` | `e**((a/2)*(z + 1/z)),` | `I_n(a) (Modified Bessel, bilateral)` |
| 74 | `4307be98` | `Row` | `e**(lambda * (z**(-1) - 1)),` | `Poisson(lambda) PMF (z -> 1/z for PGF)` |
| 75 | `fa44de32` | `Row` | `(1 - p + p*z**(-1))**N,` | `Binomial(N, p) PMF` |
| 76 | `aebc82ac` | `Row` | `p*z**(-1) / (1 - (1 - p)*z**(-1)),` | `Geometric(p) PMF (support >= 1)` |
| 77 | `0ba9edc4` | `Row` | `(p / (1 - (1 - p)*z**(-1)))**r,` | `NegativeBinomial(r, p) PMF` |
| 78 | `e215bc41` | `Row` | `T * z / (z - 1)**2,` | `ReLU(n*T) * u[n]` |
| 79 | `cdc5f06e` | `Row` | `z * (z*I - A)**(-1),` | `A**n * u[n] (matrix)` |
| 80 | `1bbdcd55` | `Row` | `z / (z + 1),` | `(-1)**n * u[n]` |
| 81 | `01fa648e` | `Row` | `-z / (z + 1)**2,` | `n * (-1)**n * u[n]` |
| 82 | `e1d1a8ea` | `Row` | `z / ((z - a)*(z - b)),` | `(a**n - b**n) / (a - b) * u[n]` |
| 83 | `da98c003` | `Row` | `z**2 / (z**2 + 1),` | `cos(pi*n/2) * u[n]` |
| 84 | `3a6591f3` | `Row` | `z / (z**2 + 1),` | `sin(pi*n/2) * u[n]` |
| 85 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `ReLU (=ReLUActivation): max(0,z); z=ai*x+bi` |
| 86 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi` |
| 87 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi` |
| 88 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi` |
| 89 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi` |
| 90 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `NLReLU: log(a*max(0,z)+1); z=ai*x+bi` |
| 91 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi` |
| 92 | `8d871166` | `Row` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC` | `MinSin: sin(z) if z>=0 else z; z=ai*x+bi` |
| 93 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `VLU: max(0,z)+a*sin(b*z); z=ai*x+bi` |
| 94 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `SoftModT: z*tanh(z/a); z=ai*x+bi` |
| 95 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `SigLU: z if z>=0 else tanh(z); z=ai*x+bi` |
| 96 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi` |
| 97 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `REU: z if z>=0 else a*z*exp(z); z=ai*x+bi` |
| 98 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi` |
| 99 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi` |
| 100 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `OAF: max(0,z)+z*sigma(z); z=ai*x+bi` |
| 101 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi` |
| 102 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `RePU: z**p if z>=0 else 0; z=ai*x+bi` |
| 103 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage)` |
| 104 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta)` |
| 105 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `GainSigmoidActivation: gain/(1+alpha*exp(-beta*x))` |
| 106 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `Tanh / TanhActivation: gain*tanh(a*x+b)` |
| 107 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ArcTanActivation: gain*atan(a*x+b)` |
| 108 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SigmoidAlgebraic: sigma(t)` |
| 109 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` |
| 110 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SRSActivation: x/(x/a+exp(-x/b))` |
| 111 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a` |
| 112 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1)` |
| 113 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SincSigmoid: sin(sigma(x))/sigma(x)` |
| 114 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SigmoidGumbelActivation: sigma(x)*exp(-exp(-x))` |
| 115 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x))` |
| 116 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x)))` |
| 117 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `LogLogActivation / Gompertz: exp(-exp(-x))` |
| 118 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `CLogLogActivation: 1-exp(-exp(-x))` |
| 119 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `CLogLogMActivation: 1-sc*exp(-pw*exp(-x))` |
| 120 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SechSigActivation: (x+1/cosh(x))*sigma(x)` |
| 121 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `PSechSigActivation: (x+a/cosh(x+a))*sigma(x)` |
| 122 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `TanhSigActivation: (x+tanh(x))*sigma(x)` |
| 123 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `PTanhSigActivation: (x+a*tanh(x+a))*sigma(x)` |
| 124 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3)` |
| 125 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `RootSigActivation: a*x/(1+sqrt(1+(a*x)**2))` |
| 126 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `VariantRootSigActivation: x/(abs(x)+a)` |
| 127 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `StretchedExponential: exp(-abs(x)**beta)` |
| 128 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `BetaSoftplus: log(1+exp(bb*x))/bb` |
| 129 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `AlgebraicSigmoid: x/sqrt(1+x**2)` |
| 130 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `S3: sigma(x) if x<0 else x/(1+abs(x))` |
| 131 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x)` |
| 132 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta)` |
| 133 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `GainSILUActivation: x*gain/(1+alpha*exp(-beta*x))` |
| 134 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `GELU / GELUActivation (erf): x*Phi(u)` |
| 135 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3)))` |
| 136 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `GELUActivation (sigmoid approx): x*sigma(1.702*x)` |
| 137 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2)))` |
| 138 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b` |
| 139 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b` |
| 140 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b` |
| 141 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` |
| 142 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b` |
| 143 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b` |
| 144 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b` |
| 145 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b` |
| 146 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `LogishActivation: z*log(1+sigma(z)); z=a*x+b` |
| 147 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b` |
| 148 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b` |
| 149 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SelfArctanActivation: z*atan(z); z=a*x+b` |
| 150 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b` |
| 151 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `PhishActivation: z*tanh(z*Phi(z)); z=a*x+b` |
| 152 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b` |
| 153 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `TSReLUActivation: z*tanh(sigma(z)); z=a*x+b` |
| 154 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b` |
| 155 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `LogSigmoidActivation: log(sigma(z)); z=a*x+b` |
| 156 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b` |
| 157 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b` |
| 158 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b` |
| 159 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `TSiLUActivation: tanh(z*sigma(z)); z=a*x+b` |
| 160 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ASiLUActivation: atan(z*sigma(z)); z=a*x+b` |
| 161 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SwATActivation: z*sigma(atan(z)); z=a*x+b` |
| 162 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `RSechActivation: z/cosh(z); z=a*x+b` |
| 163 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `LiSHTActivation: z*tanh(z); z=a*x+b` |
| 164 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b` |
| 165 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SmishActivation: a*zz*tanh(log(1+sigma(b*zz)))` |
| 166 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `MishActivation: z*tanh(log(1+exp(z))); z=a*x+b` |
| 167 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `TanhExpActivation: z*tanh(exp(z)); z=a*x+b` |
| 168 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SerfActivation: z*erf(log(1+exp(z))); z=a*x+b` |
| 169 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b` |
| 170 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b` |
| 171 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b` |
| 172 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `MaxSig: max(x, sigma(x))` |
| 173 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ThLU: x if x >= 0 else tanh(x/2)` |
| 174 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x))` |
| 175 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326` |
| 176 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1` |
| 177 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1` |
| 178 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1` |
| 179 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x)` |
| 180 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1)` |
| 181 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `LSReLU: x/(1+\` |
| 182 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \` |
| 183 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0` |
| 184 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `IpLU: x for x >= 0 else 1/(1+\` |
| 185 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `PoLU: x for x >= 0 else (1-x)**(-a)` |
| 186 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k)` |
| 187 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k)` |
| 188 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map` |
| 189 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k)` |
| 190 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x)` |
| 191 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\` |
| 192 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1` |
| 193 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection)` |
| 194 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10)` |
| 195 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SoftPlus: ln(1 + e**x)` |
| 196 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `Exponential: e**(-x)` |
| 197 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `ETanh: a*e**x*tanh(x)` |
| 198 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `Symexp: sign(x)*(e**\` |
| 199 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `LAF: 1 + sign(x)*ln(\` |
| 200 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `LogCosh: ln(cosh(x))` |
| 201 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `GudermannianFunction: (2/pi)*atan(sinh(x))` |
| 202 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `Arctid: atan(x)**2 - x` |
| 203 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `CombHSine: sinh(a*x) + asinh(a*x)` |
| 204 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\` |
| 205 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `HyperSinh: sinh(x)/3 for x > 0 else x**3/4` |
| 206 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x` |
| 207 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `HybridReLUSigmoid: relu(x) + x*sigma(x)` |
| 208 | `8d871166` | `Row` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC` | `Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha` |
| 209 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1)` |
| 210 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `PUAF: \` |
| 211 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a)` |
| 212 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4)` |
| 213 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \` |
| 214 | `ceedf9f5` | `Row` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC` | `Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i` |
| 215 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `Wave: (1 - x**2)*e**(-a*x**2)` |
| 216 | `ceedf9f5` | `Row` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC` | `NCU: x - x**3` |
| 217 | `ceedf9f5` | `Row` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC` | `SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3` |
| 218 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x)` |
| 219 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `Logit: ln(x/(1-x))` |
| 220 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta` |
| 221 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0` |
| 222 | `8d871166` | `Row` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC` | `Sinc: sin(pi*x)/(pi*x), f(0)=1` |
| 223 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `MexicanHatTanh: tanh(x)*cos(omega*x)` |
| 224 | `8d871166` | `Row` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC` | `WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t)` |
| 225 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u}` |
| 226 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e]` |
| 227 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e]` |
| 228 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1)` |
| 229 | `8d871166` | `Row` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC` | `ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim)` |
| 230 | `8d871166` | `Row` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC` | `ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim)` |
| 231 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `ECTR: mode regular: max(tanh(ln(\` |
| 232 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w)` |
| 233 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `kWTA: x_i if i in topk(x, k, dim) else 0` |
| 234 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim)` |
| 235 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i` |
| 236 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i` |
| 237 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \ |
| 238 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function)` |
| 239 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed` |
| 240 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6)` |
| 241 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6)` |
| 242 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6)` |
| 243 | `2f54a783` | `Row` | `fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC` | `FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k` |
| 244 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z))` |
| 245 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z)` |
| 246 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0)` |
| 247 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z)` |
| 248 | `2f54a783` | `Row` | `fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC` | `FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2)))` |
| 249 | `2f54a783` | `Row` | `fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC` | `FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z)` |
| 250 | `2f54a783` | `Row` | `fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC` | `FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1)` |
| 251 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale` |
| 252 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element` |
| 253 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5` |
| 254 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5` |
| 255 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element` |
| 256 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused` |
| 257 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d` |
| 258 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f` |
| 259 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i)` |
| 260 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call)` |
| 261 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU)` |
| 262 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s` |
| 263 | `8d871166` | `Row` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC` | `Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j` |
| 264 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1)` |
| 265 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0)` |
| 266 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N)` |
| 267 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0)` |
| 268 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a` |
| 269 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i` |
| 270 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i` |
| 271 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization)` |
| 272 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i` |
| 273 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i` |
| 274 | `8d871166` | `Row` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC` | `RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j` |
| 275 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i |
| 276 | `ceedf9f5` | `Row` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC` | `ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i` |
| 277 | `ceedf9f5` | `Row` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC` | `LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i` |
| 278 | `ceedf9f5` | `Row` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC` | `HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i` |
| 279 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i` |
| 280 | `8d871166` | `Row` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC` | `FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency)` |
| 281 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i` |
| 282 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i))` |
| 283 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b` |
| 284 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator)` |
| 285 | `ceedf9f5` | `Row` | `rational Z-transform in z**(-1) with poles at z=1 (order deg+1), ROC` | `OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i)` |
| 286 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU)` |
| 287 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate)` |
| 288 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `PGELU: y = x*Phi(x/a), per-element a` |
| 289 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `GEU: y = Phi(x/a), per-element a (Gaussian error unit)` |
| 290 | `2f54a783` | `Row` | `fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC` | `SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents` |
| 291 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j` |
| 292 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s` |
| 293 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i` |
| 294 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s` |
| 295 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases)` |
| 296 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element)` |
| 297 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF)` |
| 298 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned` |
| 299 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params` |
| 300 | `2f54a783` | `Row` | `fractional difference Z-transform (1 - z**(-1))**alpha * X_base(z), ROC` | `MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d` |
| 301 | `8d871166` | `Row` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC` | `ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered)` |
| 302 | `8d871166` | `Row` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC` | `AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi` |
| 303 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l` |
| 304 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t` |
| 305 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear` |
| 306 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant)` |
| 307 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0)` |
| 308 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16` |
| 309 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU)` |
| 310 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m)` |
| 311 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel` |
| 312 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2` |
| 313 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `ErfReLU: x if x>=0 else a*erf(x)` |
| 314 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed` |
| 315 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `PVLU: relu(x) + a*sin(b*x)` |
| 316 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar` |
| 317 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar` |
| 318 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code)` |
| 319 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned` |
| 320 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned` |
| 321 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned` |
| 322 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x)` |
| 323 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent)` |
| 324 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `RePSHU: 2*x - RePSKU(x) if x>=b else 0` |
| 325 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned` |
| 326 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside` |
| 327 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5]` |
| 328 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1)` |
| 329 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ReBLU: BLU(x) if x>0 else 0` |
| 330 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed` |
| 331 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x` |
| 332 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s)` |
| 333 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar` |
| 334 | `8d871166` | `Row` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC` | `SAVEInspiredSin: a*sin(b*x+c)` |
| 335 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SAVEInspiredExp: a*e**(b*x)` |
| 336 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `SAVEInspiredPow: a*x**(1-b)` |
| 337 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `SAVEInspiredPowReLU: a*relu(x)**b` |
| 338 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SAVEInspiredExpSig: e**x/(1+e**(-a*x))` |
| 339 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d))` |
| 340 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations` |
| 341 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `SAVEInspiredReluFunc: relu(f_1(x)*f_2(x))` |
| 342 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2` |
| 343 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ASSF: sigma(a*x)` |
| 344 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped)` |
| 345 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1` |
| 346 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8` |
| 347 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1` |
| 348 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `PSF: sigma(x)**m` |
| 349 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8` |
| 350 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x)` |
| 351 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim` |
| 352 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `GLSoftmax: softmax(LNORM(x)) over dim` |
| 353 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim` |
| 354 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `GPSoftmax: softmax(PNORM(x)) over dim` |
| 355 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8)` |
| 356 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus)` |
| 357 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus)` |
| 358 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus)` |
| 359 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned` |
| 360 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned` |
| 361 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned` |
| 362 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned` |
| 363 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed` |
| 364 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps)` |
| 365 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps)` |
| 366 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps)` |
| 367 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `AdaptiveSwish: x*sigma(a*x) (uses ASSF)` |
| 368 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x` |
| 369 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x` |
| 370 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned` |
| 371 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6)` |
| 372 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SinLU: (x + a*sin(b*x))*sigma(x)` |
| 373 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ErfAct: x*erf(a*e**(b*x))` |
| 374 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded)` |
| 375 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `Swim: 0.5*x*(1 + a*x/sqrt(1+x**2))` |
| 376 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase` |
| 377 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned` |
| 378 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `zReLU: z if 0<=arg(z)<=pi/2 else 0` |
| 379 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ComplexSigmoid: 1/(1+e**(-z)) (holomorphic)` |
| 380 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `ComplexTanh: sinh(z)/cosh(z) (holomorphic)` |
| 381 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ComplexSiLU: z*sigma(z) (holomorphic)` |
| 382 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold)` |
| 383 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus)` |
| 384 | `ef367946` | `Row` | `sampled causal Z-transform via 1/(1-z**(-1)) - 2*sum_(k>=1) (-1)**(k-1)/(1 - e**(-2*k*T)*z**(-1)), ROC` | `ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option)` |
| 385 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ComplexSoftsign: z/(1+abs(z))` |
| 386 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b)` |
| 387 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log)` |
| 388 | `8d871166` | `Row` | `rational Z-transform sum of (1 - cos(w_k*T)*z**(-1))/(1 - 2*cos(w_k*T)*z**(-1) + z**(-2)), ROC` | `ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire)` |
| 389 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept)` |
| 390 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0)` |
| 391 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k` |
| 392 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out)` |
| 393 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f)` |
| 394 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `GLUActivation: f1(x1)*f2(x2)` |
| 395 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `GTUActivation: tanh(x1)*sigma(x2)` |
| 396 | `f3e8a60c` | `Row` | `sampled causal piecewise-linear Z-transform (rational poles at z=1: c1*z/(z-1)**2 + c0*z/(z-1)), ROC` | `ReGLUActivation: x1*relu(x2)` |
| 397 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable)` |
| 398 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable)` |
| 399 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `EGLUActivation: x1*e**(-x2**2)` |
| 400 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `LiGLUActivation: x1*x2 (bilinear)` |
| 401 | `03f9d747` | `Row` | `sampled causal Z-transform sum_(n>=0) f(n*T)*z**(-n) (Lerch transcendent / polylog series, ROC` | `SEGLUActivation: sigma(x1)*e**(x2)` |
| 402 | `6ecdf118` | `Row` | `sampled causal Z-transform Z_+{f(n*T)*u[n]}(z) = sum_(n=0..inf) f(n*T)*z**(-n) (Chirp-Z / FFT evaluation), ROC` | `CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k` |
| 403 | `9feaaf4e` | `Row` | `sum_(k=0..M) b_k * z**(-k)` | `FIR polynomial sum_(k=0..M) b_k * delta[n - k]` |
| 404 | `6faf6700` | `Row` | `B(z) / A(z) = (sum b_k z**(-k)) / (1 + sum a_k z**(-k))` | `IIR rational filter` |
| 405 | `8a74ed3e` | `Row` | `C * (z*I - A)**(-1) * B + D` | `Discrete-time state-space (A, B, C, D)` |
| 406 | `93c57247` | `Row` | `symbol X(e**(i*w)) = sum a_k * e**(-i*k*w) (Z-transform on` | `Toeplitz operator T(a)` |
| 407 | `74b7edd1` | `Row` | `Theta(z) / Phi(z)` | `ARMA(p, q) innovation filter` |
| 408 | `610f39e0` | `Row` | `S_yy(z) = sigma_e**2 * H(z) * H(1/z)` | `Kalman steady-state spectral factorization` |


### Part P03 — EXTENDED INVERSE Z-TRANSFORM HANDBOOK: INVERSION METHODS, ROC FAMILIES, PAIRS, NUMERICS, ASYMPTOTICS, COMBINATORICS AND ESTIMATION  (leaves 409..842)


#### P03.C01 Inversion Integral, Contour and Residue Methods (Extended)  (leaves 409..432, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 409 | `cc382bbb` | `Rule` | `Inversion Integral Over a Circle` | `x[n] = (1/(2*pi))*integral(-pi..pi) X(r*e**(i*theta))*(r*e**(i*theta))**n dtheta for any r inside the ROC (the circle \|z\| = r, positively oriented)` |
| 410 | `fe9dd98b` | `Rule` | `Why the Circle Must Lie in the ROC` | `X(z) is the Laurent series sum x[n]*z**(-n) only inside the annulus; the Cauchy integral formula for Laurent coefficients (1/(2*pi*i))*oint X(z)*z**(n - 1) dz returns x[n] only for contours inside it, and a different annulus returns a different sequence` |
| 411 | `78ea679f` | `Rule` | `Uniqueness Check by Orthogonality` | `(1/(2*pi*i))*oint z**(m - n - 1) dz = delta[m - n] on a circle around the origin, which is why termwise integration of the Laurent series isolates x[n]` |
| 412 | `a33c542c` | `Rule` | `Residue Theorem Form (Causal, ROC \|z\| > R)` | `x[n] = sum over all poles p_k of X(z)*z**(n - 1) of Res_(z = p_k) [X(z)*z**(n - 1)] (all poles lie inside the contour, including those at z = 0 for n < 1)` |
| 413 | `0c59293d` | `Rule` | `Residue Theorem Form (Anti-Causal, ROC \|z\| < r)` | `x[n] = -sum over all poles of X(z)*z**(n - 1) outside the contour (including a possible pole at z = inf) of Res[X(z)*z**(n - 1)]` |
| 414 | `d5e8cf33` | `Rule` | `Residue Theorem Form (Two-Sided Annulus)` | `x[n] = sum over poles inside the contour of Res for n of both signs; equivalently minus the sum over poles outside the contour; the two sums agree because the total sum of residues (including z = inf) of a rational function is zero` |
| 415 | `8893c55a` | `Rule` | `Residue at a Simple Pole` | `Res_(z = p)[X(z)*z**(n - 1)] = lim_(z->p) (z - p)*X(z)*z**(n - 1) = p**(n - 1)*lim (z - p)*X(z)` |
| 416 | `c8591072` | `Rule` | `Residue at a Pole of Order m` | `Res_(z = p)[X(z)*z**(n - 1)] = (1/(m - 1)!)*d**(m - 1)/dz**(m - 1) [(z - p)**m*X(z)*z**(n - 1)] at z = p` |
| 417 | `94d1a39c` | `Rule` | `Pole at z = 0 of X(z)*z**(n - 1)` | `the factor z**(n - 1) has a pole of order 1 - n at the origin for n <= 0 (order m + 1 - n if X(z) has a pole of order m there); its residue must be included for those n` |
| 418 | `557ff02c` | `Rule` | `Residue at z = 0 for Negative or Small n` | `for X(z) = P(z)/Q(z) analytic at 0, Res_(z = 0)[X(z)*z**(n - 1)] = (1/(-n)!)*d**(-n)X/dz**(-n)(0) when n <= 0 (the Taylor coefficient of X at z = 0)` |
| 419 | `223f017f` | `Rule` | `Residue at z = inf: Res_(z = inf) f(z) = -Res_(w = 0) [f(1/w)/w**2]; for X(z)*z**(n - 1) with X(z) ~ c*z**m as z` | `inf the residue at infinity is nonzero only when n - 1 + m >= -1` |
| 420 | `d475e0b2` | `Rule` | `Sum of All Residues` | `for a rational function f(z), sum over finite poles of Res + Res_(z = inf) = 0, so an inversion can use whichever side has fewer poles` |
| 421 | `07b092cb` | `Rule` | `Choosing Inside Versus Outside Poles` | `the result can be computed either from the residues at the poles inside the contour or as minus the residues at those outside (including z = inf); pick the set with fewer or simpler poles` |
| 422 | `eee6d7c6` | `Rule` | `Causality From Residues` | `if X(z) is rational and proper (deg numerator <= deg denominator in z) with ROC \|z\| > R, then for n < 0 the function X(z)*z**(n - 1) = O(1/z**2) at infinity, the residues at all finite poles sum to zero, and x[n] = 0` |
| 423 | `ad3ef39a` | `Rule` | `First Nonzero Sample (Causal Rational)` | `for X(z) = B(z)/A(z) with polynomials in z of degrees M <= N and leading coefficients b_M and a_N, the first nonzero sample is x[N - M] = b_M/a_N (ROC \|z\| > R)` |
| 424 | `c468c6fb` | `Rule` | `Contour Integral by the Argument Principle (Counting Poles)` | `the number of poles minus zeros of X inside a contour C equals (1/(2*pi*i))*oint X'(z)/X(z) dz (used to locate the ROC boundary numerically)` |
| 425 | `827a66d0` | `Rule` | `Inverse of z**(-k) Delays by Residues` | `X(z) = z**(-k)*Y(z): x[n] = y[n - k] (the residue at z = 0 of z**(n - 1 - k)*Y(z) shifts the index)` |
| 426 | `3fc1b599` | `Rule` | `Inverse via Differentiation in z` | `if X(z) = -z*dY/dz then x[n] = n*y[n]; inversely y[n] = x[n]/n for n != 0 (y[0] fixed by Y(inf) or Y(0))` |
| 427 | `6a7f6138` | `Rule` | `Inverse via Integration in z` | `Y(z) = integral(z..inf) X(v)/v dv <-> y[n] = x[n]/n (n >= 1), Y(z) = z*integral(z..inf) X(v)*v**(-2) dv <-> y[n] = x[n]/(n + 1)` |
| 428 | `b5180aa1` | `Rule` | `Inverse of X(z**M) (Upsampling)` | `y[n] = x[n/M] if M divides n, else 0; ROC \|z\| in r_1**(1/M)..r_2**(1/M)` |
| 429 | `a68a3524` | `Rule` | `Inverse of the M-fold Polyphase Component` | `Z**(-1){(1/M)*sum_(k=0..M-1) X(W_M**k*z)}[n] = x[n] if M divides n, else 0` |
| 430 | `84852598` | `Rule` | `Inverse of X(-z)` | `(-1)**n*x[n]; Inverse of X(e**(i*w0)*z): e**(-i*w0*n)*x[n]; Inverse of X(1/z): x[-n]` |
| 431 | `642b7cc2` | `Rule` | `Inverse of Products of Transforms With Different ROCs` | `if X(z)*Y(z) is taken on the intersection of the ROCs the inverse is the convolution x * y; if the intersection is empty the convolution sum diverges (no z-transform)` |
| 432 | `61fbdc73` | `Rule` | `Inverse of Conjugate-Symmetric Transforms` | `X(z*) = X*(z) implies real x[n]; X(1/z) = X(z) implies even x[n]; X(1/z) = -X(z) implies odd x[n]` |


#### P03.C02 Power-Series, Long-Division and Recurrence Expansions  (leaves 433..455, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 433 | `d5626dd8` | `Rule` | `Long Division Principle (Causal)` | `expand X(z) = B(z**(-1))/A(z**(-1)) in powers of z**(-1) by polynomial long division with ascending powers; the quotient coefficients are x[0], x[1], x[2], ... (ROC \|z\| > R)` |
| 434 | `e5ba4c41` | `Rule` | `Long Division Principle (Anti-Causal)` | `expand X(z) in ascending powers of z (divide numerator and denominator written in ascending powers of z); the coefficient of z**m is x[-m] (ROC \|z\| < r)` |
| 435 | `2a7da2f1` | `Rule` | `Recursion for Quotient Coefficients` | `for A(w) = 1 + a_1*w + ... + a_N*w**N and B(w) = b_0 + ... + b_M*w**M (w = z**(-1)): x[n] = b_n - sum_(k=1..min(n, N)) a_k*x[n - k] with b_n = 0 for n > M` |
| 436 | `8c466a3a` | `Rule` | `Matrix Form of the Recursion` | `x = T(A)**(-1)*b with T(A) the lower-triangular Toeplitz matrix of A (first column (1, a_1, ..., a_N, 0, ...)); the inverse of a lower-triangular Toeplitz matrix is again lower-triangular Toeplitz` |
| 437 | `3cddde6c` | `Rule` | `Expansion in Both Directions for a Two-Sided ROC` | `split X(z) into a part analytic outside the inner circle (expand in z**(-1)) and a part analytic inside the outer circle (expand in z); partial fractions provide the split` |
| 438 | `e62f4279` | `Rule` | `Binomial Series` | `(1 + u)**s = sum_(n>=0) C(s, n)*u**n for \|u\| < 1, with C(s, n) = s*(s - 1)*...*(s - n + 1)/n!; with u = c*z**(-1) it inverts (1 + c*z**(-1))**s, \|z\| > \|c\|` |
| 439 | `05b84cc6` | `Rule` | `Negative Binomial Series` | `(1 - u)**(-s) = sum_(n>=0) (s)_n*u**n/n!, (s)_n = s*(s + 1)*...*(s + n - 1) = Gamma(s + n)/Gamma(s); inverts (1 - a*z**(-1))**(-s) to Gamma(n + s)*a**n/(Gamma(s)*n!)` |
| 440 | `9446c5e1` | `Rule` | `Logarithmic Series` | `-ln(1 - u) = sum_(n>=1) u**n/n; ln(1 + u) = sum_(n>=1) (-1)**(n + 1)*u**n/n (inverts -ln(1 - a*z**(-1)) to a**n/n*u[n - 1])` |
| 441 | `9d033535` | `Rule` | `Exponential Series` | `e**u = sum u**n/n!; inverts e**(a/z) to a**n/n!*u[n] (ROC \|z\| > 0, essential singularity at z = 0)` |
| 442 | `cc5864a4` | `Rule` | `Square-Root Series` | `sqrt(1 - 4*u) = 1 - 2*sum_(n>=1) C_(n - 1)*u**n with Catalan numbers C_k; sqrt(1 - u) inverts to C(1/2, n)*(-1)**n` |
| 443 | `0a2c3d22` | `Rule` | `Reciprocal Square Root` | `(1 - 4*u)**(-1/2) = sum C(2*n, n)*u**n; (1 - 2*x*u + u**2)**(-1/2) = sum P_n(x)*u**n (Legendre generating function)` |
| 444 | `013b79d0` | `Rule` | `Lagrange-Type Generating Functions` | `(1 - 2*x*u + u**2)**(-1) = sum U_n(x)*u**n (Chebyshev second kind); (1 - x*u)/(1 - 2*x*u + u**2) = sum T_n(x)*u**n (first kind)` |
| 445 | `0667cde1` | `Rule` | `Arctangent and Related Series` | `arctan(u) = sum (-1)**k*u**(2k + 1)/(2k + 1); arctanh(u) = sum u**(2k + 1)/(2k + 1); inverts X(z) = arctan(1/z) to (-1)**k/(2k + 1) at n = 2k + 1` |
| 446 | `d158fa15` | `Rule` | `Secant and Tangent` | `sec(u) = sum E_(2k)*u**(2k)/(2k)! and tan(u) = sum T_(2k+1)*u**(2k + 1)/(2k + 1)! (Euler zigzag numbers 1, 1, 2, 5, 16, 61, 272, ...), radius pi/2 in u (ROC \|z\| > 2/pi for u = 1/z)` |
| 447 | `258c343a` | `Rule` | `Bernoulli Series` | `u/(e**u - 1) = sum B_n*u**n/n! (B_1 = -1/2); inverts X(z) = (1/z)/(e**(1/z) - 1) to B_n/n! (ROC \|z\| > 1/(2*pi))` |
| 448 | `c994ef99` | `Rule` | `Product of Series (Convolution)` | `X(z)*Y(z) inverts to (x * y)[n] = sum_k x[k]*y[n - k]; for causal sequences the sum runs over 0 <= k <= n` |
| 449 | `55ed169b` | `Rule` | `Power of a Series` | `X(z)**m inverts to the m-fold convolution power; by the Miller recursion, if X = sum x_n*w**n (x_0 != 0), then the coefficients c_n of X**m satisfy c_0 = x_0**m, c_n = (1/(n*x_0))*sum_(k=1..n) (m*k - n + k)*x_k*c_(n - k)` |
| 450 | `e2bb2472` | `Rule` | `Reciprocal of a Series` | `1/X inverts to the convolution inverse c_n = -(1/x_0)*sum_(k=1..n) x_k*c_(n - k), c_0 = 1/x_0 (x_0 != 0)` |
| 451 | `8a93ad99` | `Rule` | `Composition` | `X(Y(z)) for Y(inf) = 0 expands via Faa di Bruno; e**(X) inverts to the exponential (Bell) polynomial combination; useful for exp, 1/(1 - X), ln(1 - X)` |
| 452 | `363dac9d` | `Rule` | `Derivative of a Series` | `d/dz of sum x[n]*z**(-n) inverts to -sum n*x[n]*z**(-n - 1), i.e. dX/dz <-> -(n - 1)*x[n - 1]` |
| 453 | `17c812d1` | `Rule` | `Hadamard Product Inversion` | `the series sum x[n]*y[n]*z**(-n) is the termwise product; obtained from X and Y by (1/(2*pi*i))*oint X(v)*Y(z/v) dv/v` |
| 454 | `50bc82f4` | `Rule` | `Difference Equation From a Rational X(z)` | `X(z) = B(z**(-1))/A(z**(-1)) is the z-transform of the solution of A * x = B * delta, i.e. x[n] = -sum_(k=1..N) a_k*x[n - k] + b_n; the first N values (0..N - 1) act as initial conditions` |
| 455 | `59e6b6e5` | `Rule` | `Truncation Error of Series Inversion` | `the first L values from long division are exact; they are the quickest way to inspect an unknown sequence (e.g. 1/(1 - z**(-1) - z**(-2)) gives 1, 1, 2, 3, 5, 8, ...)` |


#### P03.C03 Partial-Fraction Expansion Tables (z-form and z**(-1)-form, every case)  (leaves 456..483, 28 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 456 | `c40c229e` | `Rule` | `Two Equivalent Expansion Conventions` | `(A) expand X(z)/z in partial fractions in z, then multiply by z (basis terms z/(z - p)); (B) expand X(z) in partial fractions in z**(-1) (basis terms 1/(1 - p*z**(-1))); both give the same x[n] and both require the correct ROC to choose causal or anti-causal terms` |
| 457 | `2221ce9e` | `Rule` | `Pitfall 1 (Wrong Basis)` | `1/(z - a) is NOT z/(z - a); z/(z - a) <-> a**n*u[n] while 1/(z - a) = z**(-1)*z/(z - a) <-> a**(n - 1)*u[n - 1] (a delay by one sample)` |
| 458 | `e48337d0` | `Rule` | `Pitfall 2 (Forgetting the Division by z)` | `the constants in A/(z - p) obtained from X(z) directly are not the weights of z/(z - p); use X(z)/z when the basis is z/(z - p), otherwise the coefficients are off by a factor p**(-1) and a delay` |
| 459 | `b06ede4d` | `Rule` | `Pitfall 3 (ROC Ignored)` | `z/(z - a) is a**n*u[n] for \|z\| > \|a\| but -a**n*u[-n - 1] for \|z\| < \|a\|; a pole inside the ROC annulus boundary side decides the term, not the pole's magnitude alone` |
| 460 | `804363f9` | `Rule` | `Pitfall 4 (Improper Fractions)` | `if deg numerator >= deg denominator (in z for the z-form) first divide: the polynomial part gives finitely many delta terms, not a pole term; in the z**(-1) form the same happens when the numerator degree in z**(-1) is >= the denominator degree` |
| 461 | `75810d98` | `Rule` | `Pitfall 5 (Poles at the Origin)` | `factors z**k in the denominator (or numerator) of X(z) are delays or advances, not poles of the sequence; pull them out before expanding: X(z) = z**(-k)*Y(z) <-> x[n] = y[n - k]` |
| 462 | `b5ff670b` | `Rule` | `Case 1 (Distinct Real Poles, z**(-1) Form): X(z) = sum_k A_k/(1 - p_k*z**(-1)), A_k = [(1 - p_k*z**(-1))*X(z)] at z = p_k` | `x[n] = sum_k A_k*p_k**n*u[n] (ROC \|z\| > max \|p_k\|)` |
| 463 | `bcb30e76` | `Rule` | `Case 1 (Distinct Real Poles, z Form): X(z)/z = sum_k C_k/(z - p_k), C_k = [(z - p_k)*X(z)/z] at z = p_k` | `X(z) = sum C_k*z/(z - p_k), x[n] = sum C_k*p_k**n*u[n] (plus C_0*delta[n] if X(z)/z has a pole at 0: C_0 = X(0))` |
| 464 | `120c7733` | `Rule` | `Case 2 (Repeated Real Pole of Order m, z**(-1) Form)` | `sum_(j=1..m) A_j/(1 - p*z**(-1))**j <-> sum_(j=1..m) A_j*C(n + j - 1, j - 1)*p**n*u[n] (ROC \|z\| > \|p\|); the weights A_j follow from matching coefficients or from the derivative formula of the z form below` |
| 465 | `01dae09c` | `Rule` | `Case 2 (Repeated Real Pole of Order m, z Form)` | `X(z)/z = sum_(j=1..m) C_j/(z - p)**j + (other poles); z/(z - p)**j <-> C(n, j - 1)*p**(n - j + 1)*u[n] (for j = 1: p**n; j = 2: n*p**(n - 1); j = 3: n*(n - 1)*p**(n - 2)/2)` |
| 466 | `97563bb4` | `Rule` | `Repeated Pole Coefficient Formula` | `for X(z)/z = F(z)/(z - p)**m with F analytic at p, C_j = (1/(m - j)!)*F**(m - j)(p) (j = 1..m), where F^(k) is the k-th derivative` |
| 467 | `6b59e82c` | `Rule` | `Case 3 (Complex-Conjugate Poles p = r*e**(+-i*w0), Real Coefficients)` | `A/(1 - p*z**(-1)) + conj(A)/(1 - conj(p)*z**(-1)) <-> 2*\|A\|*r**n*cos(w0*n + arg A)*u[n] (ROC \|z\| > r)` |
| 468 | `cad4eca2` | `Rule` | `Case 3 (Conjugate Pair as a Real Quadratic)` | `(b_0 + b_1*z**(-1))/(1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)) <-> r**n*(b_0*cos(w0*n) + ((b_1 + b_0*r*cos(w0))/(r*sin(w0)))*sin(w0*n))*u[n]` |
| 469 | `ff22157b` | `Rule` | `Case 3 (z Form With Conjugate Pair)` | `z*(z*cos(phi) - r*cos(w0 - phi))/(z**2 - 2*r*cos(w0)*z + r**2) <-> r**n*cos(w0*n + phi)*u[n]` |
| 470 | `b70fdcd9` | `Rule` | `Case 4 (Irreducible Quadratic Factor)` | `a quadratic z**2 + b*z + c with b**2 < 4*c has poles r*e**(+-i*w0) with r = sqrt(c), cos(w0) = -b/(2*sqrt(c)); its numerator linear term is matched to the cos and sin responses above` |
| 471 | `e5a32bd8` | `Rule` | `Case 5 (Improper X(z))` | `X(z) = Q(z) + R(z)/D(z) with Q a polynomial in z (advances) or in z**(-1) (delays): the polynomial part inverts to deltas, R/D to the pole terms` |
| 472 | `ee9f9175` | `Rule` | `Case 6 (Pole at the Origin Plus Others)` | `X(z) = c/z**k + sum A_i/(1 - p_i*z**(-1)) <-> c*delta[n - k] + sum A_i*p_i**n*u[n]` |
| 473 | `6bedaac3` | `Rule` | `Case 7 (Pole at z = 1, Integrator)` | `A/(1 - z**(-1)) <-> A*u[n] (ROC \|z\| > 1) or -A*u[-n - 1] (\|z\| < 1); double pole at 1: A/(1 - z**(-1))**2 <-> A*(n + 1)*u[n]` |
| 474 | `e2083dae` | `Rule` | `Case 8 (Poles on the Unit Circle, p = e**(+-i*w0))` | `A/(1 - e**(i*w0)*z**(-1)) + conj(A)/(1 - e**(-i*w0)*z**(-1)) <-> 2*\|A\|*cos(w0*n + arg A)*u[n] (ROC \|z\| > 1; not absolutely summable, the DTFT exists only as a distribution)` |
| 475 | `3c6c651c` | `Rule` | `Case 9 (Pole at -1)` | `A/(1 + z**(-1)) <-> A*(-1)**n*u[n]; A/(1 + z**(-1))**2 <-> A*(n + 1)*(-1)**n*u[n]` |
| 476 | `23f06098` | `Rule` | `Case 10 (Poles of Equal Magnitude, Different ROC Sides)` | `splits into causal terms for the poles on the inner side and anti-causal terms for those on the outer side relative to the chosen annulus` |
| 477 | `a3c8b614` | `Rule` | `Case 11 (Real Pole Outside the Unit Circle, Stable Choice): 1/(1 - a*z**(-1)) with \|a\| > 1 and ROC containing the unit circle (\|z\| < \|a\|) inverts to -a**n*u[-n - 1] = -sum_(m>=1) a**(-m)*delta[n + m] (decaying for n` | `-inf)` |
| 478 | `9016a53e` | `Rule` | `Cover-Up Method (Heaviside) for Simple Poles` | `A_k = lim_(z->p_k) (z - p_k)*X(z)/z for the z form, or (1 - p_k*z**(-1))*X(z)\|_(z = p_k) for the z**(-1) form` |
| 479 | `b0ae6485` | `Rule` | `Matching Coefficients Method` | `clear denominators and equate coefficients of equal powers of z (or z**(-1)); a linear system of size equal to the denominator degree` |
| 480 | `0a73e74c` | `Rule` | `Heaviside With Complex Poles` | `compute the coefficient A at the complex pole p with the same cover-up formula; the conjugate pole has coefficient A*` |
| 481 | `aa74e7f8` | `Rule` | `Verification By Initial and Final Values` | `x[0] = lim_(z->inf) X(z) and lim_(n->inf) x[n] = lim_(z->1) (1 - z**(-1))*X(z) (if all poles of (1 - z**(-1))*X(z) are inside the unit circle) give two quick checks of any PFE result` |
| 482 | `f56fd2c2` | `Rule` | `Verification By Sum` | `sum_n x[n] = X(1) when z = 1 lies in the ROC; sum_n (-1)**n*x[n] = X(-1); weighted sums sum n*x[n] = -X'(1)` |
| 483 | `10285e96` | `Rule` | `Exponential Mode Counting` | `the number of exponential modes (counting multiplicity) of the sequence equals the number of poles of X(z) in the finite plane excluding z = 0` |


#### P03.C04 ROC-Dependent Inverses (One Rational X(z), Several Sequences)  (leaves 484..497, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 484 | `fc047d0f` | `Rule` | `Rule of Annuli` | `poles of X(z) with distinct magnitudes divide the plane into rings; the chosen ring fixes, for each pole, whether it contributes a causal term (pole inside the inner boundary) or an anti-causal term (pole outside the outer boundary)` |
| 485 | `64d7c6ed` | `Rule` | `Causal Term From a Pole Inside the ROC's Inner Boundary: the pole magnitude is smaller than every \|z\| in the ROC` | `A*p**n*u[n]` |
| 486 | `161cbeff` | `Rule` | `Anti-Causal Term From a Pole Outside the Outer Boundary: the pole magnitude is larger than every \|z\| in the ROC` | `-A*p**n*u[-n - 1]` |
| 487 | `dbd704fe` | `Rule` | `Counting Sequences` | `a rational X(z) with k distinct pole magnitudes has k + 1 possible ROCs (k - 1 annuli plus the interior disc and the exterior); exactly one of them contains the unit circle (if no pole is on it), and that sequence is the stable one` |
| 488 | `202e1420` | `Rule` | `Stable Inverse Selection` | `take the ROC containing \|z\| = 1: poles inside the unit circle give causal terms, poles outside give anti-causal terms (always decaying exponentials)` |
| 489 | `4f4160ce` | `Rule` | `Causal Choice Is Unstable If Some Pole Is Outside the Unit Circle` | `x[n] = A*p**n*u[n] with \|p\| > 1 grows; the stable inverse of the same X(z) is two-sided` |
| 490 | `12131b9b` | `Rule` | `Single Pole Family: 1/(1 - a*z**(-1)): \|z\| > \|a\|` | `a**n*u[n]; \|z\| < \|a\| -> -a**n*u[-n - 1]` |
| 491 | `253e9944` | `Rule` | `Two Real Poles Family` | `1/((1 - a*z**(-1))*(1 - b*z**(-1))) with \|a\| < \|b\|: causal for \|z\| > \|b\| (a**(n+1) - b**(n+1))/(a - b)*u[n]; two-sided for \|a\| < \|z\| < \|b\| (a**(n+1)*u[n] + b**(n+1)*u[-n - 1])/(a - b); anti-causal for \|z\| < \|a\| -(a**(n+1) - b**(n+1))/(a - b)*u[-n - 1]` |
| 492 | `c128218e` | `Rule` | `Three Poles Family` | `three simple poles with magnitudes r_1 < r_2 < r_3 give four sequences (causal, two two-sided, anti-causal); the pole terms switch from causal to anti-causal one pole at a time as the annulus moves inward` |
| 493 | `cc80f0f7` | `Rule` | `Poles of Equal Magnitude` | `poles p and -p (or conjugates) switch together; a ROC cannot separate them` |
| 494 | `500884c8` | `Rule` | `Boundary Cases` | `on the circle \|z\| = \|p\| the series generally diverges; the inverse is defined only for the open annuli (the boundary needs distribution theory, e.g. u[n] <-> 1/(1 - e**(-i*w)) + pi*delta(w))` |
| 495 | `1696e40a` | `Rule` | `Zeros Do Not Affect the ROC` | `only poles bound the ROC; a zero that cancels a pole enlarges it (the cancelled pole disappears from the sequence)` |
| 496 | `bccdc2b7` | `Rule` | `ROC Equal to the Whole Extended Plane` | `X(z) analytic at z = 0, z = inf and every finite z must be a constant, so the only such sequence is c*delta[n]; any other finite-length sequence excludes z = 0 and/or z = inf` |
| 497 | `005197d1` | `Rule` | `Left-Sided and Right-Sided Components of a Two-Sided Inverse` | `x[n] = x_R[n]*u[n] + x_L[n]*u[-n - 1]; the transforms of the two parts are analytic outside and inside, respectively, and X(z) = X_R(z) + X_L(z)` |


#### P03.C05 Extended Inverse Z-Transform Pair Tables (ROC assumption selects the sequence)  (leaves 498..732, 235 leaves)

| ord | key | kind | expression | inverse z-transform x[n] |
|---:|:---|:---|:---|:---|
| | | | **Shifted, reflected and windowed steps and impulses (inverse direction)** | |
| 498 | `3faf9401` | `Row` | `z**(-3)/(1 - z**(-1)) = z**(-2)/(z - 1), ROC: \|z\| > 1` | `u[n - k] (k >= 0, shown for k = 3)` |
| 499 | `ed8ef817` | `Row` | `z**2/(1 - z**(-1)) = z**3/(z - 1), ROC: \|z\| > 1 (two-sided support n >= -2, so z = inf excluded)` | `u[n + k] (k > 0, shown for k = 2)` |
| 500 | `7c2baef7` | `Row` | `1/(1 - z), ROC: \|z\| < 1` | `u[-n] (reflected step, n <= 0)` |
| 501 | `4237d41e` | `Row` | `z/(1 - z) = -1/(1 - z**(-1)), ROC: \|z\| < 1` | `u[-n - 1] (n <= -1)` |
| 502 | `2f4f95c5` | `Row` | `(z**(-2) - z**(-7))/(1 - z**(-1)), ROC: z != 0 (finite duration)` | `u[n - N1] - u[n - N2] (0 <= N1 < N2, shown N1 = 2, N2 = 7)` |
| 503 | `5e97545f` | `Row` | `z**3 + z**(-3), ROC: 0 < \|z\| < inf` | `delta[n - k] + delta[n + k] (shown k = 3)` |
| 504 | `d1cec908` | `Row` | `1 - z**(-1), ROC: \|z\| > 0` | `delta[n] - delta[n - 1] (first difference of impulse)` |
| 505 | `85ceb96f` | `Row` | `z**3*(1 - z**(-7))/(1 - z**(-1)) = z**3 + z**2 + z + 1 + z**(-1) + z**(-2) + z**(-3), ROC: 0 < \|z\| < inf` | `x[n] = 1 for \|n\| <= M (symmetric rectangle, shown M = 3)` |
| 506 | `42864134` | `Row` | `(1/4)*(1 - z**4)*(1 - z**(-4))/((1 - z)*(1 - z**(-1))), ROC: 0 < \|z\| < inf` | `1 - \|n\|/N for \|n\| <= N (Bartlett/triangular, shown N = 4)` |
| 507 | `45d30ea9` | `Row` | `z**(-1)*(1 - 5*z**(-4) + 4*z**(-5))/(1 - z**(-1))**2, ROC: z != 0 (finite duration)` | `x[n] = n for 0 <= n <= N-1 (shown N = 5)` |
| 508 | `2498d22b` | `Row` | `(1 - 0.6**6*z**(-6))/(1 - 0.6*z**(-1)), ROC: z != 0 (finite duration)` | `x[n] = a**n for 0 <= n <= N-1 (shown a = 0.6, N = 6)` |
| 509 | `022b74b9` | `Row` | `(1 - z**(-4))/(1 + z**(-1)), ROC: z != 0` | `(-1)**n * (u[n] - u[n - N]) (alternating pulse, shown N = 4)` |
| | | | **Powers, polynomial sequences and binomial coefficients (inverse direction)** | |
| 510 | `cbc52567` | `Row` | `z**2/(z - 1)**2 = 1/(1 - z**(-1))**2, ROC: \|z\| > 1` | `(n + 1) * u[n]` |
| 511 | `400409f8` | `Row` | `z*(z**2 + 4*z + 1)/(z - 1)**4, ROC: \|z\| > 1` | `n**3 * u[n]` |
| 512 | `00075fc1` | `Row` | `z*(z**3 + 11*z**2 + 11*z + 1)/(z - 1)**5, ROC: \|z\| > 1` | `n**4 * u[n]` |
| 513 | `c0912941` | `Row` | `z*(z**4 + 26*z**3 + 66*z**2 + 26*z + 1)/(z - 1)**6, ROC: \|z\| > 1` | `n**5 * u[n]` |
| 514 | `2207043c` | `Row` | `z*(z**5 + 57*z**4 + 302*z**3 + 302*z**2 + 57*z + 1)/(z - 1)**7 = sum_(j=0..k-1) A(k,j)*z**(j+1)/(z - 1)**(k+1), ROC: \|z\| > 1` | `n**k * u[n] (Eulerian form, k >= 1; A(k,j) Eulerian numbers, shown k = 6)` |
| 515 | `831ddc78` | `Row` | `z/(z - 1)**3 = z**(-2)/(1 - z**(-1))**3, ROC: \|z\| > 1` | `C(n, k) * u[n] (k = 2: n(n-1)/2)` |
| 516 | `ec492854` | `Row` | `z/(z - 1)**(k + 1) = z**(-k)/(1 - z**(-1))**(k + 1) (shown k = 3), ROC: \|z\| > 1` | `C(n, k) * u[n] (general k >= 0)` |
| 517 | `a277902f` | `Row` | `z**2/(z - 1)**3, ROC: \|z\| > 1` | `C(n + 1, 2) * u[n] = n(n + 1)/2 * u[n] (triangular numbers)` |
| 518 | `2fdc0bdd` | `Row` | `z**4/(z - 1)**4 = 1/(1 - z**(-1))**4, ROC: \|z\| > 1` | `C(n + 3, 3) * u[n] (tetrahedral numbers)` |
| 519 | `e748645b` | `Row` | `z**2*(z + 1)/(z - 1)**4, ROC: \|z\| > 1` | `n(n + 1)(2n + 1)/6 * u[n] (sum of squares 0..n)` |
| 520 | `c1df0813` | `Row` | `z**2*(z**2 + 4*z + 1)/(z - 1)**5, ROC: \|z\| > 1` | `(n(n + 1)/2)**2 * u[n] (sum of cubes 0..n)` |
| 521 | `0e96ae19` | `Row` | `z*(z + 1)/(z - 1)**2, ROC: \|z\| > 1` | `(2n + 1) * u[n] (odd numbers)` |
| 522 | `a453bdbb` | `Row` | `1/(z - 1)**2, ROC: \|z\| > 1` | `(n - 1) * u[n - 1] (delayed ramp)` |
| 523 | `b4cde19e` | `Row` | `6*z/(z - 1)**4, ROC: \|z\| > 1` | `n(n - 1)(n - 2) * u[n]` |
| 524 | `4d04d5c5` | `Row` | `z/(z - a)**3 = z**(-2)/(1 - a*z**(-1))**3, ROC: \|z\| > \|a\|` | `C(n, k) * a**(n - k) * u[n] (shown k = 2, a = 0.6)` |
| 525 | `0cb98cff` | `Row` | `-z*(z - 1)/(z + 1)**3, ROC: \|z\| > 1` | `(-1)**n * n**2 * u[n]` |
| 526 | `bfa2fc06` | `Row` | `3*z/(z - 1) + 2*z/(z - 1)**2 + z/(z - 1)**3, ROC: \|z\| > 1` | `Newton basis expansion: p(n) = 3 + 2n + C(n,2) shown for n**2/2 + 3n/2 + 3` |
| 527 | `0ba51096` | `Row` | `z/(z - 2), ROC: \|z\| > 2` | `x[n] = 2**n * u[n]` |
| 528 | `224a0bc2` | `Row` | `z/(z - 1/2) = 1/(1 - 0.5*z**(-1)), ROC: \|z\| > 1/2` | `x[n] = (1/2)**n * u[n]` |
| 529 | `127a5864` | `Row` | `z/(z + 1/2), ROC: \|z\| > 1/2` | `x[n] = (-1/2)**n * u[n]` |
| 530 | `8a48c874` | `Row` | `z/(z - 3), ROC: \|z\| > 3` | `x[n] = 3**n * u[n]` |
| | | | **Exponential, binomial and shifted-exponential variants (inverse direction)** | |
| 531 | `abffcaa7` | `Row` | `1/(z - a) = z**(-1)/(1 - a*z**(-1)), ROC: \|z\| > \|a\|` | `a**(n - 1) * u[n - 1]` |
| 532 | `1a5661e1` | `Row` | `a/(z - a), ROC: \|z\| > \|a\|` | `a**n * u[n - 1]` |
| 533 | `25b6e0e5` | `Row` | `a*z/(z - a), ROC: \|z\| > \|a\|` | `a**(n + 1) * u[n]` |
| 534 | `a5c1e5fe` | `Row` | `z**(-3)*z/(z - a) = z**(-2)/(z - a), ROC: \|z\| > \|a\|` | `a**(n - k) * u[n - k] (shown k = 3)` |
| 535 | `84152fec` | `Row` | `z/(z - a)**2, ROC: \|z\| > \|a\|` | `n * a**(n - 1) * u[n]` |
| 536 | `68d371ee` | `Row` | `z**2/(z - a)**2 = 1/(1 - a*z**(-1))**2, ROC: \|z\| > \|a\|` | `(n + 1) * a**n * u[n]` |
| 537 | `a995022f` | `Row` | `z**3/(z - a)**3 = 1/(1 - a*z**(-1))**3, ROC: \|z\| > \|a\|` | `(n + 1)(n + 2)/2 * a**n * u[n]` |
| 538 | `9b116b89` | `Row` | `z**5/(z - a)**5 = 1/(1 - a*z**(-1))**5, ROC: \|z\| > \|a\|` | `C(n + k, k) * a**n * u[n] (shown k = 4)` |
| 539 | `ca763da5` | `Row` | `a*z*(z + a)/(z - a)**3, ROC: \|z\| > \|a\|` | `n**2 * a**n * u[n]` |
| 540 | `b9f3869e` | `Row` | `a*z*(z**2 + 4*a*z + a**2)/(z - a)**4, ROC: \|z\| > \|a\|` | `n**3 * a**n * u[n]` |
| 541 | `2937179d` | `Row` | `a*z*(z**3 + 11*a*z**2 + 11*a**2*z + a**3)/(z - a)**5, ROC: \|z\| > \|a\|` | `n**4 * a**n * u[n]` |
| 542 | `b32b6745` | `Row` | `z**2/((z - a)*(z - b)) = 1/((1 - a*z**(-1))*(1 - b*z**(-1))), ROC: \|z\| > max(\|a\|, \|b\|)` | `(a**(n+1) - b**(n+1))/(a - b) * u[n] (a != b)` |
| 543 | `f0ef13fc` | `Row` | `z**2/(z - a)**2, ROC: \|z\| > \|a\|` | `(n + 1)*a**n * u[n] = limit b -> a of the previous entry` |
| 544 | `f7980d12` | `Row` | `z*(2*z - a - b)/((z - a)*(z - b)), ROC: \|z\| > max(\|a\|, \|b\|)` | `a**n * u[n] + b**n * u[n] (sum of two causal exponentials)` |
| 545 | `927124fd` | `Row` | `a/(a - z) = 1/(1 - z/a), ROC: \|z\| < \|a\|` | `a**n * u[-n] (n <= 0)` |
| 546 | `0558fc10` | `Row` | `z/(z - 1/a), ROC: \|z\| > 1/\|a\|` | `(1/a)**n * u[n] = a**(-n) * u[n] (a != 0)` |
| 547 | `73f39830` | `Row` | `z*(a - b)/((z - a)*(z - b)) = z*1.4/((z - 0.6)*(z + 0.8)), ROC: \|a\| < \|z\| < \|b\|, i.e. 0.6 < \|z\| < 0.8` | `a**n * u[n] + b**n * u[-n - 1] (\|a\| < \|b\|, two-sided; shown a = 0.6, b = -0.8)` |
| | | | **Sinusoids, damped sinusoids and hyperbolic sequences (extended) (inverse direction)** | |
| 548 | `9bfd97f8` | `Row` | `z*(z*cos(phi) - cos(w0 - phi))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1` | `cos(w0*n + phi) * u[n]` |
| 549 | `01ed0db4` | `Row` | `z*(z*sin(phi) + sin(w0 - phi))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1` | `sin(w0*n + phi) * u[n]` |
| 550 | `cefce46a` | `Row` | `z/(z - e**(i*w0)) = 1/(1 - e**(i*w0)*z**(-1)), ROC: \|z\| > 1` | `e**(i*w0*n) * u[n] (complex exponential)` |
| 551 | `2048e0f5` | `Row` | `z*(z - cos(w0))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1` | `cos(w0*n) * u[n] (standard form in z)` |
| 552 | `09389cea` | `Row` | `z*sin(w0)/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1` | `sin(w0*n) * u[n] (standard form in z)` |
| 553 | `acfa4dfb` | `Row` | `-z*sin(w0)/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| > 1` | `cos(w0*n + phi) * u[n] at phi = pi/2 (equals -sin(w0*n)*u[n])` |
| 554 | `d437583b` | `Row` | `z*(z - 1/2)/(z**2 - z + 1), ROC: \|z\| > 1` | `cos(pi*n/3) * u[n]` |
| 555 | `33025fd5` | `Row` | `(sqrt(3)/2)*z/(z**2 - z + 1), ROC: \|z\| > 1` | `sin(pi*n/3) * u[n]` |
| 556 | `3af049dc` | `Row` | `z*(z - sqrt(2)/2)/(z**2 - sqrt(2)*z + 1), ROC: \|z\| > 1` | `cos(pi*n/4) * u[n]` |
| 557 | `3c8df097` | `Row` | `(sqrt(2)/2)*z/(z**2 - sqrt(2)*z + 1), ROC: \|z\| > 1` | `sin(pi*n/4) * u[n]` |
| 558 | `04e70a3e` | `Row` | `z*(z - sqrt(3)/2)/(z**2 - sqrt(3)*z + 1), ROC: \|z\| > 1` | `cos(pi*n/6) * u[n]` |
| 559 | `9a4b4e7c` | `Row` | `(1/2)*z/(z**2 - sqrt(3)*z + 1), ROC: \|z\| > 1` | `sin(pi*n/6) * u[n]` |
| 560 | `f5a5a707` | `Row` | `z*(z + 1/2)/(z**2 + z + 1), ROC: \|z\| > 1` | `cos(2*pi*n/3) * u[n]` |
| 561 | `a9560ae3` | `Row` | `(sqrt(3)/2)*z/(z**2 + z + 1), ROC: \|z\| > 1` | `sin(2*pi*n/3) * u[n]` |
| 562 | `2f79839c` | `Row` | `z/(2*(z - 1)) + z*(z - cos(2*w0))/(2*(z**2 - 2*cos(2*w0)*z + 1)), ROC: \|z\| > 1` | `cos(w0*n)**2 * u[n]` |
| 563 | `47a28a26` | `Row` | `z/(2*(z - 1)) - z*(z - cos(2*w0))/(2*(z**2 - 2*cos(2*w0)*z + 1)), ROC: \|z\| > 1` | `sin(w0*n)**2 * u[n]` |
| 564 | `54d10000` | `Row` | `(1/2)*[Z{sin((w0 + w1)*n)u[n]} + Z{sin((w0 - w1)*n)u[n]}], ROC: \|z\| > 1` | `sin(w0*n)*cos(w1*n) * u[n] (w1 = 0.5, product-to-sum)` |
| 565 | `35f6b113` | `Row` | `z*(cos(w0)*z**2 - 2*z + cos(w0))/(z**2 - 2*cos(w0)*z + 1)**2, ROC: \|z\| > 1` | `n*cos(w0*n) * u[n]` |
| 566 | `81af3bc7` | `Row` | `sin(w0)*z*(z**2 - 1)/(z**2 - 2*cos(w0)*z + 1)**2, ROC: \|z\| > 1` | `n*sin(w0*n) * u[n]` |
| 567 | `b0d4e911` | `Row` | `z*(z - r*cos(w0))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r` | `r**n * cos(w0*n) * u[n] (standard form in z)` |
| 568 | `8be272c4` | `Row` | `r*sin(w0)*z/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r` | `r**n * sin(w0*n) * u[n] (standard form in z)` |
| 569 | `834f29a2` | `Row` | `z*(z*cos(phi) - r*cos(w0 - phi))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r` | `r**n * cos(w0*n + phi) * u[n]` |
| 570 | `07ef1fc2` | `Row` | `z*(z*sin(phi) + r*sin(w0 - phi))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| > r` | `r**n * sin(w0*n + phi) * u[n]` |
| 571 | `4cf653fa` | `Row` | `(1/2)*[p*z/(z - p)**2 + conj(p)*z/(z - conj(p))**2] with p = r*e**(i*w0), ROC: \|z\| > r` | `n*r**n*cos(w0*n) * u[n]` |
| 572 | `462c7204` | `Row` | `(1/(2*i))*[p*z/(z - p)**2 - conj(p)*z/(z - conj(p))**2] with p = r*e**(i*w0), ROC: \|z\| > r` | `n*r**n*sin(w0*n) * u[n]` |
| 573 | `343ecb80` | `Row` | `z*(z - cosh(b))/(z**2 - 2*cosh(b)*z + 1), ROC: \|z\| > e**(\|b\|)` | `cosh(b*n) * u[n] (b real)` |
| 574 | `9c4a9493` | `Row` | `sinh(b)*z/(z**2 - 2*cosh(b)*z + 1), ROC: \|z\| > e**(\|b\|)` | `sinh(b*n) * u[n] (b real)` |
| 575 | `462db6d5` | `Row` | `z*(z - a*cosh(b))/(z**2 - 2*a*cosh(b)*z + a**2), ROC: \|z\| > \|a\|*e**(\|b\|)` | `a**n * cosh(b*n) * u[n]` |
| 576 | `66602b62` | `Row` | `a*sinh(b)*z/(z**2 - 2*a*cosh(b)*z + a**2), ROC: \|z\| > \|a\|*e**(\|b\|)` | `a**n * sinh(b*n) * u[n]` |
| 577 | `2ac97719` | `Row` | `z*(z + cos(w0))/(z**2 + 2*cos(w0)*z + 1), ROC: \|z\| > 1` | `cos(w0*n) * (-1)**n * u[n] = cos((w0 + pi)*n) * u[n]` |
| 578 | `a0d052b3` | `Row` | `z*(z - r*cos(w0))/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| < r` | `-r**n * cos(w0*n) * u[-n - 1] (anti-causal)` |
| 579 | `83dde8fe` | `Row` | `r*sin(w0)*z/(z**2 - 2*r*cos(w0)*z + r**2), ROC: \|z\| < r` | `-r**n * sin(w0*n) * u[-n - 1] (anti-causal)` |
| 580 | `822197fc` | `Row` | `sin(w0)*z/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| < 1` | `-sin(w0*n) * u[-n - 1] (anti-causal sinusoid)` |
| 581 | `144450e3` | `Row` | `z*(z - cos(w0))/(z**2 - 2*cos(w0)*z + 1), ROC: \|z\| < 1` | `-cos(w0*n) * u[-n - 1] (anti-causal cosinusoid)` |
| | | | **Two-sided and anti-causal counterparts with their ROC (inverse direction)** | |
| 582 | `f840e5a9` | `Row` | `a*z/(z - a)**2, ROC: \|z\| < \|a\|` | `-n*a**n * u[-n - 1] (anti-causal ramp-exponential)` |
| 583 | `bc98f222` | `Row` | `z**2/(z - a)**2, ROC: \|z\| < \|a\|` | `-(n + 1)*a**n * u[-n - 1] (anti-causal, double pole)` |
| 584 | `fde166d0` | `Row` | `z**3/(z - a)**3, ROC: \|z\| < \|a\|` | `-C(n + 2, 2)*a**n * u[-n - 3] (anti-causal, triple pole)` |
| 585 | `e01b4e62` | `Row` | `z/(z - 1)**2, ROC: \|z\| < 1` | `-n * u[-n - 1] (anti-causal ramp)` |
| 586 | `3345a7a0` | `Row` | `z*(z + 1)/(z - 1)**3, ROC: \|z\| < 1` | `-n**2 * u[-n - 1]` |
| 587 | `715c768e` | `Row` | `z/((z - a)*(z - b)), ROC: \|z\| < min(\|a\|, \|b\|)` | `-(a**n - b**n)/(a - b) * u[-n - 1] (anti-causal, \|z\| < min(\|a\|,\|b\|))` |
| 588 | `ace43e70` | `Row` | `1/(1 - a*z) = (1/a)/((1/a) - z), ROC: \|z\| < 1/\|a\| (requires \|a\| < 1 for the unit circle to lie inside)` | `x[n] = a**n for n >= 0 and 0 for n < 0 reflected: a**(-n) * u[-n]` |
| 589 | `a42c67d7` | `Row` | `1/(1 - a*z**(-1)) + a*z/(1 - a*z), ROC: \|a\| < \|z\| < 1/\|a\|` | `a**\|n\| (two-sided, \|a\| < 1), alternate form` |
| 590 | `66c5dc83` | `Row` | `C(z) + C(1/z) - 1 with C(z) = (1 - b*cos(w0)*z**(-1))/(1 - 2*b*cos(w0)*z**(-1) + b**2*z**(-2)), ROC: \|b\| < \|z\| < 1/\|b\|` | `b**\|n\| * cos(w0*n) (two-sided, \|b\| < 1)` |
| 591 | `6edab005` | `Row` | `-(3/2)*z/((z - 1/2)*(z - 2)), ROC: 1/2 < \|z\| < 2` | `Two-sided sequence: (1/2)**n for n >= 0 and 2**n for n < 0, i.e. 2**(-\|n\|)` |
| | | | **Special integer sequences: Fibonacci family, Catalan family, partitions, divisors, Stirling numbers (inverse direction)** | |
| 592 | `4462a1fa` | `Row` | `z**2/(z**2 - z - 1), ROC: \|z\| > (1 + sqrt(5))/2` | `F_(n+1) * u[n] (shifted Fibonacci)` |
| 593 | `b33ec8f5` | `Row` | `1/(z**2 - z - 1) = z**(-1) * Z{F_n u[n]}, ROC: \|z\| > (1 + sqrt(5))/2` | `F_(n-1) * u[n - 1] (delayed Fibonacci)` |
| 594 | `8580f809` | `Row` | `z*(2*z - 1)/(z**2 - z - 1), ROC: \|z\| > (1 + sqrt(5))/2` | `L_n * u[n] (Lucas numbers, L_0 = 2, L_1 = 1)` |
| 595 | `a7411177` | `Row` | `z/(z**2 - 2*z - 1), ROC: \|z\| > 1 + sqrt(2)` | `P_n * u[n] (Pell numbers 0, 1, 2, 5, 12, ...)` |
| 596 | `3ee679ab` | `Row` | `z/((z - 2)*(z + 1)) = z/(z**2 - z - 2), ROC: \|z\| > 2` | `J_n = (2**n - (-1)**n)/3 * u[n] (Jacobsthal numbers)` |
| 597 | `7b4559f5` | `Row` | `z/(z**3 - z**2 - z - 1), ROC: \|z\| > 1.8392867552 (real root of z**3 = z**2 + z + 1)` | `T_n * u[n] (Tribonacci 0, 0, 1, 1, 2, 4, 7, ...)` |
| 598 | `b4c08356` | `Row` | `z*(z - 1)/((z + 1)*(z**2 - 3*z + 1)), ROC: \|z\| > (3 + sqrt(5))/2` | `F_n**2 * u[n] (squared Fibonacci)` |
| 599 | `57f6c7a9` | `Row` | `z**2/((z + 1)*(z**2 - 3*z + 1)), ROC: \|z\| > (3 + sqrt(5))/2` | `F_n * F_(n+1) * u[n]` |
| 600 | `f4d284ac` | `Row` | `z**2/((z - 1)*(z**2 - z - 1)), ROC: \|z\| > (1 + sqrt(5))/2` | `sum_(k=0..n) F_k * u[n] = (F_(n+2) - 1) * u[n]` |
| 601 | `c6d34109` | `Row` | `z*(1 - sqrt(1 - 4/z))/2, ROC: \|z\| > 4` | `C_n * u[n] (Catalan numbers) equivalent form` |
| 602 | `d4cdb457` | `Row` | `1/sqrt(1 - 4*z**(-1)) = sqrt(z/(z - 4)), ROC: \|z\| > 4 (principal branch, tends to 1 as z -> inf)` | `comb(2n, n) * u[n] (central binomial coefficients)` |
| 603 | `5b5c0531` | `Row` | `(z**2/2)*(1 - 1/z - sqrt(1 - 2/z - 3/z**2)), ROC: \|z\| > 3` | `M_n * u[n] (Motzkin numbers 1, 1, 2, 4, 9, 21, ...)` |
| 604 | `4ab341b1` | `Row` | `(z/2)*(1 - 1/z - sqrt(1 - 6/z + 1/z**2)), ROC: \|z\| > 3 + 2*sqrt(2)` | `S_n * u[n] (large Schroeder numbers 1, 2, 6, 22, 90, ...)` |
| 605 | `dc98d93f` | `Row` | `1/sqrt(1 - 6*z**(-1) + z**(-2)), ROC: \|z\| > 3 + 2*sqrt(2)` | `D(n,n) * u[n] (central Delannoy numbers 1, 3, 13, 63, ...)` |
| 606 | `35ab6191` | `Row` | `z**(-1)/(e**(z**(-1)) - 1), ROC: \|z\| > 1/(2*pi) (nearest singularity of t/(e**t - 1) at t = +-2*pi*i)` | `(B_n/n!) * u[n] (Bernoulli numbers, B_1 = -1/2)` |
| 607 | `4bcf8cc3` | `Row` | `z*e**(-1/z)/(z - 1), ROC: \|z\| > 1` | `(D_n/n!) * u[n] (derangements, D_n = subfactorial)` |
| 608 | `c0f607df` | `Row` | `prod_(k=1..inf) 1/(1 - z**(-k)), ROC: \|z\| > 1` | `p(n) * u[n] (integer partitions 1, 1, 2, 3, 5, 7, 11, ...)` |
| 609 | `f99cb549` | `Row` | `sum_(k=1..inf) z**(-k)/(1 - z**(-k)), ROC: \|z\| > 1` | `d(n) * u[n - 1] (number of divisors, Lambert series)` |
| 610 | `c5c09af0` | `Row` | `z**(-2)/((1 - z**(-1))*(1 - 2*z**(-1))) = 1/((z - 1)*(z - 2)), ROC: \|z\| > 2` | `S(n, 2) * u[n] (Stirling numbers of the second kind, fixed k = 2)` |
| 611 | `ab0f9d56` | `Row` | `z**(-3)/((1 - z**(-1))*(1 - 2*z**(-1))*(1 - 3*z**(-1))) = 1/((z - 1)*(z - 2)*(z - 3)), ROC: \|z\| > 3` | `S(n, 3) * u[n] (Stirling numbers of the second kind, fixed k = 3)` |
| 612 | `36830ec2` | `Row` | `prod_(j=1..k) 1/(z - j) (shown k = 4, \|z\| > 4), ROC: \|z\| > k` | `S(n, k) * u[n] (general fixed k >= 0)` |
| | | | **Logarithmic, harmonic, factorial and special-function sequences (extended) (inverse direction)** | |
| 613 | `6ff0a2b1` | `Row` | `z*ln(z/(z - 1)) = -z*ln(1 - z**(-1)), ROC: \|z\| > 1` | `1/(n + 1) * u[n]` |
| 614 | `d7a9de9e` | `Row` | `(z/a)*ln(z/(z - a)), ROC: \|z\| > \|a\|` | `a**n/(n + 1) * u[n]` |
| 615 | `3f001182` | `Row` | `z*ln(1 + z**(-1)), ROC: \|z\| > 1` | `(-1)**n/(n + 1) * u[n]` |
| 616 | `dfc402c2` | `Row` | `ln(1 + z**(-1)), ROC: \|z\| > 1` | `(-1)**(n + 1)/n * u[n - 1]` |
| 617 | `86a26239` | `Row` | `1 + (z - 1)*ln(1 - z**(-1)), ROC: \|z\| > 1` | `1/(n*(n + 1)) * u[n - 1]` |
| 618 | `ec2db3cc` | `Row` | `sqrt(z)*artanh(1/sqrt(z)) = (sqrt(z)/2)*ln((sqrt(z) + 1)/(sqrt(z) - 1)), ROC: \|z\| > 1 (real z > 1 shown; analytic for \|z\| > 1 with principal sqrt)` | `1/(2n + 1) * u[n]` |
| 619 | `9e4ffd65` | `Row` | `Li_2(1/z) (dilogarithm), ROC: \|z\| > 1 (also converges on \|z\| = 1)` | `1/n**2 * u[n - 1]` |
| 620 | `cbdd093e` | `Row` | `Li_s(1/z) (polylogarithm), ROC: \|z\| > 1` | `n**(-s) * u[n - 1] (s a complex constant)` |
| 621 | `4b6cfd6c` | `Row` | `Li_s(a/z), ROC: \|z\| > \|a\|` | `a**n/n**s * u[n - 1] (shown s = 2)` |
| 622 | `71f76fae` | `Row` | `(a/z)*e**(a/z), ROC: \|z\| > 0` | `n * a**n/n! * u[n] = a**n/(n - 1)! * u[n - 1]` |
| 623 | `6f0839c9` | `Row` | `cosh(z**(-1/2)), ROC: \|z\| > 0` | `1/(2n)! * u[n]` |
| 624 | `25868935` | `Row` | `sqrt(z)*sinh(z**(-1/2)), ROC: \|z\| > 0` | `1/(2n + 1)! * u[n]` |
| 625 | `b62a0b49` | `Row` | `cos(z**(-1/2)), ROC: \|z\| > 0` | `(-1)**n/(2n)! * u[n]` |
| 626 | `e985554d` | `Row` | `sqrt(z)*sin(z**(-1/2)), ROC: \|z\| > 0` | `(-1)**n/(2n + 1)! * u[n]` |
| 627 | `b035109c` | `Row` | `z*e**(1/z)/(z - 1), ROC: \|z\| > 1` | `sum_(k=0..n) 1/k! * u[n] (partial sums of e)` |
| 628 | `b4b89dfa` | `Row` | `(1 - a*z**(-1))**(-s), ROC: \|z\| > \|a\|` | `(s)_n/n! * a**n * u[n] (s real, (s)_n = Gamma(s + n)/Gamma(s) rising factorial; shown s = 1.5)` |
| 629 | `0f8584bf` | `Row` | `(1 + z**(-1))**s, ROC: \|z\| > 1` | `C(s, n) * u[n] (generalized binomial coefficients, s real non-integer; shown s = 2.5)` |
| 630 | `a599daa4` | `Row` | `prod_(m=1..inf) (1 - q**(2*m))*(1 + q**(2*m - 1)*z)*(1 + q**(2*m - 1)*z**(-1)) (Jacobi triple product), ROC: 0 < \|z\| < inf` | `q**(n**2) (two-sided Gaussian sequence, \|q\| < 1; Jacobi theta function)` |
| 631 | `6c9d0279` | `Row` | `z/(z - 1) + z*ln(1 - z**(-1)), ROC: \|z\| > 1` | `n/(n + 1) * u[n] = u[n] - u[n]/(n + 1)` |
| | | | **Window sequences (finite duration, z != 0) (inverse direction)** | |
| 632 | `62ae42c6` | `Row` | `(1 - z**(-N))/(1 - z**(-1)) = sum_(n=0..N-1) z**(-n), ROC: z != 0` | `rectangular window w[n] = 1, 0 <= n <= N - 1` |
| 633 | `54bd8cdc` | `Row` | `(1 - z**(-N))*[0.5/(1 - z**(-1)) - 0.25/(1 - e**(i*theta)*z**(-1)) - 0.25/(1 - e**(-i*theta)*z**(-1))], theta = 2*pi/N, ROC: z != 0` | `periodic Hann window w[n] = 0.5 - 0.5*cos(2*pi*n/N), 0 <= n <= N - 1 (shown N = 8)` |
| 634 | `07cc4604` | `Row` | `(1 - z**(-N))*[0.54/(1 - z**(-1)) - 0.23/(1 - e**(i*theta)*z**(-1)) - 0.23/(1 - e**(-i*theta)*z**(-1))], theta = 2*pi/N, ROC: z != 0` | `Hamming window w[n] = 0.54 - 0.46*cos(2*pi*n/N), 0 <= n <= N - 1 (periodic form; symmetric form uses N - 1 in the denominator, shown N = 8)` |
| 635 | `1070228d` | `Row` | `(1 - z**(-N))*[0.42/(1 - z**(-1)) - 0.25*S_1(z) + 0.04*S_2(z)], S_k(z) = 1/(1 - e**(i*k*theta)*z**(-1)) + 1/(1 - e**(-i*k*theta)*z**(-1)), theta = 2*pi/N, ROC: z != 0` | `Blackman window w[n] = 0.42 - 0.5*cos(2*pi*n/N) + 0.08*cos(4*pi*n/N), 0 <= n <= N - 1 (shown N = 8)` |
| 636 | `1a78a8b2` | `Row` | `(1 - z**(-N))*[a_0/(1 - z**(-1)) + sum_(k=1..K) (a_k/2)*S_k(z)], ROC: z != 0` | `general cosine-sum window w[n] = sum_(k=0..K) a_k*cos(2*pi*k*n/N), 0 <= n <= N - 1 (shown K = 3, a = 0.35875, -0.48829, 0.14128, -0.01168: Blackman-Harris 4-term, N = 6)` |
| 637 | `81d12e29` | `Row` | `z**(-3)*(1/3)*(1 - z**3)*(1 - z**(-3))/((1 - z)*(1 - z**(-1))), ROC: z != 0` | `triangular (Bartlett) causal window w[n] = 1 - \|n - M\|/M for 0 <= n <= 2M (shown M = 3)` |
| 638 | `76cdf6e2` | `Row` | `W(z/a) with W the periodic Hann transform above, ROC: z != 0` | `Hann-windowed exponential w[n]*a**n, w periodic Hann (shown N = 8, a = 0.6)` |
| | | | **Periodic sequences, combs and alternating sequences (inverse direction)** | |
| 639 | `16783730` | `Row` | `X_1(z)/(1 - z**(-N)), X_1(z) = sum_(n=0..N-1) x[n]*z**(-n) = (z**(-1) + 2*z**(-2) + 3*z**(-3))/(1 - z**(-4)), ROC: \|z\| > 1` | `x[n] = x[n + N] for n >= 0 (causal periodic; period 4 with first period (0, 1, 2, 3), i.e. n mod 4)` |
| 640 | `8ea8c912` | `Row` | `1/(1 - z**(-N)) = z**N/(z**N - 1), ROC: \|z\| > 1` | `sum_(k=0..inf) delta[n - k*N] (causal Kronecker comb of period N, shown N = 5)` |
| 641 | `3679a677` | `Row` | `1/((1 - z**(-1))*(1 + z**(-N))) = (1 - z**(-N))/((1 - z**(-1))*(1 - z**(-2*N))), ROC: \|z\| > 1` | `square wave: 1 for n mod 2N < N, 0 otherwise, n >= 0 (shown N = 3)` |
| 642 | `bc5540b6` | `Row` | `1/(1 - z**(-2)) = z**2/(z**2 - 1), ROC: \|z\| > 1` | `(1 + (-1)**n)/2 * u[n] (indicator of even n)` |
| 643 | `31d08f46` | `Row` | `z**(-1)/(1 - z**(-2)) = z/(z**2 - 1), ROC: \|z\| > 1` | `(1 - (-1)**n)/2 * u[n] (indicator of odd n)` |
| 644 | `77b1ea92` | `Row` | `1/(1 + a*z**(-1)) = z/(z + a), ROC: \|z\| > \|a\|` | `(-1)**n * x[n] (alternating-sign modulation) for x[n] = a**n * u[n]` |
| 645 | `1438a850` | `Row` | `z**(-1)/(1 - z**(-3)), ROC: \|z\| > 1` | `x[n] = 1 if n mod 3 == 1 else 0 (n >= 0)` |
| 646 | `5323a200` | `Row` | `(1 + a*z**(-1) + a**2*z**(-2))/(1 - z**(-3)), ROC: \|z\| > 1` | `geometric sawtooth x[n] = a**(n mod 3), n >= 0` |
| 647 | `09c99849` | `Row` | `(1/2)*[a*z/(z - a)**2 - a*z/(z + a)**2] = 2*a**2*z**(-2)/(1 - a**2*z**(-2))**2, ROC: \|z\| > \|a\|` | `n*a**n*(1 + (-1)**n)/2 * u[n] (n*a**n on even n only)` |
| | | | **Sampled-continuous equivalences: samples x[n] = x_c(n*T) of standard x_c(t) (T sampling period) (inverse direction)** | |
| 648 | `9e4083ca` | `Row` | `z/(z - e**(-a*T)), ROC: \|z\| > e**(-a*T)` | `x_c(t) = e**(-a*t)*u(t), x[n] = e**(-a*n*T)*u[n]` |
| 649 | `fd7f4412` | `Row` | `T*z/(z - 1)**2, ROC: \|z\| > 1` | `x_c(t) = t*u(t), x[n] = n*T*u[n]` |
| 650 | `8a6389f3` | `Row` | `T**2*z*(z + 1)/(2*(z - 1)**3), ROC: \|z\| > 1` | `x_c(t) = t**2*u(t)/2, x[n] = (n*T)**2/2 * u[n]` |
| 651 | `65e873e4` | `Row` | `T*e**(-a*T)*z/(z - e**(-a*T))**2, ROC: \|z\| > e**(-a*T)` | `x_c(t) = t*e**(-a*t)*u(t)` |
| 652 | `851180e1` | `Row` | `z*(z - cos(W*T))/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1` | `x_c(t) = cos(W*t)*u(t)` |
| 653 | `e97bc684` | `Row` | `sin(W*T)*z/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1` | `x_c(t) = sin(W*t)*u(t)` |
| 654 | `4e76d53f` | `Row` | `z*(z - e**(-a*T)*cos(W*T))/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T)` | `x_c(t) = e**(-a*t)*cos(W*t)*u(t)` |
| 655 | `3caf283e` | `Row` | `e**(-a*T)*sin(W*T)*z/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T)` | `x_c(t) = e**(-a*t)*sin(W*t)*u(t)` |
| 656 | `bed1b4b2` | `Row` | `z*(z - cosh(b*T))/(z**2 - 2*cosh(b*T)*z + 1), ROC: \|z\| > e**(\|b\|*T)` | `x_c(t) = cosh(b*t)*u(t) (b real)` |
| 657 | `602b9822` | `Row` | `z*(1 - e**(-a*T))/((z - 1)*(z - e**(-a*T))), ROC: \|z\| > 1` | `x_c(t) = (1 - e**(-a*t))*u(t) (step response of a/(s + a))` |
| 658 | `80d1fc9c` | `Row` | `(1/W**2)*[z/(z - 1) - z*(z - cos(W*T))/(z**2 - 2*cos(W*T)*z + 1)], ROC: \|z\| > 1` | `x_c(t) = (1 - cos(W*t))/W**2 (step response of 1/(s**2 + W**2))` |
| 659 | `94611823` | `Row` | `(1/a)*T*z/(z - 1)**2 - (1/a**2)*z*(1 - e**(-a*T))/((z - 1)*(z - e**(-a*T))), ROC: \|z\| > 1` | `x_c(t) = t*u(t)/a - (1 - e**(-a*t))/a**2 (step response of 1/(s*(s + a)))` |
| | | | **Impulse-invariance equivalents H(z) = Z{T*h_c(n*T)} of H_c(s) (T sampling period) (inverse direction)** | |
| 660 | `9366e98c` | `Row` | `T/(1 - e**(-a*T)*z**(-1)) = T*z/(z - e**(-a*T)), ROC: \|z\| > e**(-a*T)` | `H_c(s) = 1/(s + a) (h_c = e**(-a*t))` |
| 661 | `bdc18f14` | `Row` | `T**2*e**(-a*T)*z/(z - e**(-a*T))**2, ROC: \|z\| > e**(-a*T)` | `H_c(s) = 1/(s + a)**2 (h_c = t*e**(-a*t))` |
| 662 | `2add57d6` | `Row` | `T*sin(W*T)*z/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1` | `H_c(s) = W/(s**2 + W**2) (h_c = sin(W*t))` |
| 663 | `b951d87b` | `Row` | `T*z*(z - cos(W*T))/(z**2 - 2*cos(W*T)*z + 1), ROC: \|z\| > 1` | `H_c(s) = s/(s**2 + W**2) (h_c = cos(W*t))` |
| 664 | `eec86358` | `Row` | `T*e**(-a*T)*sin(W*T)*z/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T)` | `H_c(s) = W/((s + a)**2 + W**2) (h_c = e**(-a*t)*sin(W*t))` |
| 665 | `a0323f51` | `Row` | `T*z*(z - e**(-a*T)*cos(W*T))/(z**2 - 2*e**(-a*T)*cos(W*T)*z + e**(-2*a*T)), ROC: \|z\| > e**(-a*T)` | `H_c(s) = (s + a)/((s + a)**2 + W**2) (h_c = e**(-a*t)*cos(W*t))` |
| 666 | `24690b0a` | `Row` | `T*z/(z - 1), ROC: \|z\| > 1` | `H_c(s) = 1/s (h_c = u(t), sampled with h_c(0) = 1)` |
| 667 | `28116f07` | `Row` | `(T/a)*z*(1 - e**(-a*T))/((z - 1)*(z - e**(-a*T))), ROC: \|z\| > 1` | `H_c(s) = 1/(s*(s + a)) (h_c = (1 - e**(-a*t))/a)` |
| 668 | `6af145e4` | `Row` | `T*(z/(z - e**(-a*T)) - z/(z - e**(-b*T)))/(b - a), ROC: \|z\| > max(e**(-a*T), e**(-b*T))` | `H_c(s) = 1/((s + a)*(s + b)) (h_c = (e**(-a*t) - e**(-b*t))/(b - a), a != b; shown a = 1.2, b = 3.1)` |
| | | | **Probability mass functions as Z-transforms (Z{p_k}(z) = G_X(1/z), G_X(s) = E[s**X]) (inverse direction)** | |
| 669 | `c0fa8e47` | `Row` | `1 - p + p*z**(-1), ROC: z != 0` | `Bernoulli(p): p_0 = 1 - p, p_1 = p` |
| 670 | `c1fb8a70` | `Row` | `(1 - p + p*z**(-1))**N, ROC: z != 0` | `Binomial(N, p): p_k = C(N,k)*p**k*(1 - p)**(N - k) (shown N = 6)` |
| 671 | `1f9bcbba` | `Row` | `e**(lambda*(z**(-1) - 1)), ROC: z != 0` | `Poisson(lambda): p_k = e**(-lambda)*lambda**k/k!` |
| 672 | `952c39fe` | `Row` | `p/(1 - (1 - p)*z**(-1)) = p*z/(z - (1 - p)), ROC: \|z\| > 1 - p` | `Geometric(p) on {0, 1, 2, ...}: p_k = p*(1 - p)**k` |
| 673 | `1746edc3` | `Row` | `p*z**(-1)/(1 - (1 - p)*z**(-1)) = p/(z - (1 - p)), ROC: \|z\| > 1 - p` | `Geometric(p) on {1, 2, ...}: p_k = p*(1 - p)**(k - 1)` |
| 674 | `bb07772c` | `Row` | `(p/(1 - (1 - p)*z**(-1)))**r, ROC: \|z\| > 1 - p` | `NegativeBinomial(r, p) counting failures: p_k = C(k + r - 1, k)*p**r*(1 - p)**k (shown r = 3)` |
| 675 | `f6802079` | `Row` | `(p*z**(-1)/(1 - (1 - p)*z**(-1)))**r, ROC: \|z\| > 1 - p` | `NegativeBinomial(r, p) counting trials: p_k = C(k - 1, r - 1)*p**r*(1 - p)**(k - r), k >= r (shown r = 3)` |
| 676 | `be603f50` | `Row` | `(1 - z**(-N))/(N*(1 - z**(-1))), ROC: z != 0` | `Discrete uniform on {0, ..., N - 1}: p_k = 1/N (shown N = 6)` |
| 677 | `787adae9` | `Row` | `(z**(-2) - z**(-6))/(4*(1 - z**(-1))), ROC: z != 0` | `Discrete uniform on {a, ..., b}: p_k = 1/(b - a + 1) (shown a = 2, b = 5)` |
| 678 | `7ac24642` | `Row` | `ln(1 - q*z**(-1))/ln(1 - q), ROC: \|z\| > q` | `Logarithmic(q): p_k = -q**k/(k*ln(1 - q)), k >= 1 (shown q = 0.3)` |
| 679 | `a951b1b4` | `Row` | `(e**(lambda/z) - 1)/(e**lambda - 1), ROC: z != 0` | `Zero-truncated Poisson(lambda): p_k = lambda**k*e**(-lambda)/(k!*(1 - e**(-lambda))), k >= 1` |
| 680 | `0bce7361` | `Row` | `z**(-1)*e**(lambda*(z**(-1) - 1)), ROC: z != 0` | `Shifted Poisson: p_k = e**(-lambda)*lambda**(k - 1)/(k - 1)!, k >= 1` |
| | | | **Random-process sequences: autocorrelation sequences and power spectral densities (S_xx(z) = Z{R_xx[k]}) (inverse direction)** | |
| 681 | `b3576de1` | `Row` | `sigma**2/((1 - a*z**(-1))*(1 - a*z)), ROC: \|a\| < \|z\| < 1/\|a\|` | `AR(1) process x[n] = a*x[n - 1] + e[n] (var e = sigma**2, \|a\| < 1): R_xx[k] = sigma**2*a**\|k\|/(1 - a**2)` |
| 682 | `e58505b8` | `Row` | `sigma**2*(1 + theta*z**(-1))*(1 + theta*z) = sigma**2*(theta*z + 1 + theta**2 + theta*z**(-1)), ROC: 0 < \|z\| < inf` | `MA(1) process x[n] = e[n] + theta*e[n - 1]: R_xx[0] = (1 + theta**2)*sigma**2, R_xx[+-1] = theta*sigma**2 (theta = 0.6)` |
| | | | **Same X(z), different ROC, different sequence (worked families) (inverse direction)** | |
| 683 | `1cc613c6` | `Row` | `z/((z - 1)*(z - 2)) = z**(-1)/((1 - z**(-1))*(1 - 2*z**(-1))), ROC: \|z\| > 2 (causal)` | `(2**n - 1)*u[n]` |
| 684 | `333725d4` | `Row` | `z/((z - 1)*(z - 2)) = z**(-1)/((1 - z**(-1))*(1 - 2*z**(-1))), ROC: 1 < \|z\| < 2 (two-sided)` | `-u[n] - 2**n*u[-n - 1]` |
| 685 | `2c74e8ce` | `Row` | `z/((z - 1)*(z - 2)) = z**(-1)/((1 - z**(-1))*(1 - 2*z**(-1))), ROC: \|z\| < 1 (anti-causal)` | `(1 - 2**n)*u[-n - 1]` |
| 686 | `47ca77f6` | `Row` | `1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))) = z**2/((z - 1/2)*(z - 2)), ROC: \|z\| > 2 (causal)` | `(-(1/3)*(1/2)**n + (4/3)*2**n)*u[n]` |
| 687 | `4c2cb8f7` | `Row` | `1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))) = z**2/((z - 1/2)*(z - 2)), ROC: 1/2 < \|z\| < 2 (two-sided)` | `-(1/3)*(1/2)**n*u[n] - (4/3)*2**n*u[-n - 1]` |
| 688 | `7107f6dd` | `Row` | `1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))) = z**2/((z - 1/2)*(z - 2)), ROC: \|z\| < 1/2 (anti-causal)` | `((1/3)*(1/2)**n - (4/3)*2**n)*u[-n - 1]` |
| 689 | `b7e929d6` | `Row` | `1/(1 - z**(-2)) = z**2/(z**2 - 1), ROC: \|z\| > 1 (causal)` | `(1 + (-1)**n)/2 * u[n]  (indicator of even n >= 0)` |
| 690 | `0e3c5e91` | `Row` | `1/(1 - z**(-2)) = z**2/(z**2 - 1), ROC: \|z\| < 1 (anti-causal)` | `-(1 + (-1)**n)/2 * u[-n - 1]  (minus indicator of even n <= -2)` |
| 691 | `6dea9255` | `Row` | `z/(z**2 + z + 1) = z**(-1)/(1 + z**(-1) + z**(-2)), ROC: \|z\| > 1 (causal; poles e**(+-2*pi*i/3))` | `(2/sqrt(3))*sin(2*pi*n/3)*u[n]` |
| 692 | `8025d460` | `Row` | `z/(z**2 + z + 1) = z**(-1)/(1 + z**(-1) + z**(-2)), ROC: \|z\| < 1 (anti-causal)` | `-(2/sqrt(3))*sin(2*pi*n/3)*u[-n - 1]` |
| 693 | `7a180556` | `Row` | `z/(z**2 - 2*z + 2) (poles 1 +- i, radius sqrt(2), angle pi/4), ROC: \|z\| > sqrt(2) (causal)` | `2**(n/2)*sin(pi*n/4)*u[n]` |
| 694 | `b70012d5` | `Row` | `z/(z**2 - 2*z + 2) (poles 1 +- i, radius sqrt(2), angle pi/4), ROC: \|z\| < sqrt(2) (anti-causal)` | `-2**(n/2)*sin(pi*n/4)*u[-n - 1]` |
| 695 | `86855e6a` | `Row` | `z**3/((z - 1/2)**2*(z - 1/4)) (repeated + simple pole, X(z)/z = 1/(z - 1/4) + 1/(z - 1/2)**2), ROC: \|z\| > 1/2 (causal)` | `(4**(-n) + n*2**(1 - n))*u[n]` |
| 696 | `efc06100` | `Row` | `(z**2 + 1)/(z - 1/2) (improper: z + 1/2 + (5/4)/(z - 1/2)), ROC: \|z\| > 1/2, z = inf excluded (non-causal, one advance)` | `delta[n + 1] + (1/2)*delta[n] + (5/4)*(1/2)**(n - 1)*u[n - 1]` |
| 697 | `c353d72a` | `Row` | `(1 - 0.5*z**(-1))/(1 - 0.5*z**(-1)) (pole-zero cancellation) = 1, ROC: all z in C (the ROC is larger than for the uncancelled pole)` | `delta[n]` |
| 698 | `3196999e` | `Row` | `(1 - 0.25*z**(-2))/(1 - 0.5*z**(-1)) = 1 + 0.5*z**(-1), ROC: \|z\| > 0` | `delta[n] + (1/2)*delta[n - 1] (cancellation of pole at z = 1/2 by a zero)` |
| 699 | `185741a8` | `Row` | `4/3 * (3/4)/((1 - 0.5*z**(-1))*(1 - 0.5*z)) = 1/((1 - 0.5*z**(-1))*(1 - 0.5*z)), ROC: 1/2 < \|z\| < 2` | `(4/3)*(1/2)**\|n\|` |
| | | | **Partial fractions in the z form (X(z)/z expanded) versus the z**(-1) form: worked examples with pitfalls** | |
| 700 | `53b01ddc` | `Row` | `1/((z - 1/2)*(z - 1/3)) = 6/(z - 1/2) - 6/(z - 1/3), ROC: \|z\| > 1/2 (causal)` | `6*((1/2)**(n - 1) - (1/3)**(n - 1))*u[n - 1] (pitfall: 1/(z - a) <-> a**(n - 1)*u[n - 1], NOT a**n*u[n])` |
| 701 | `a40b16be` | `Row` | `z**2/((z - 1/2)*(z - 1/3)) = 3*z/(z - 1/2) - 2*z/(z - 1/3), ROC: \|z\| > 1/2 (causal)` | `(3*(1/2)**n - 2*(1/3)**n)*u[n] (expand X(z)/z, then multiply by z)` |
| 702 | `da28f05b` | `Row` | `1/((1 - 0.5*z**(-1))*(1 - (1/3)*z**(-1))) = 3/(1 - 0.5*z**(-1)) - 2/(1 - (1/3)*z**(-1)), ROC: \|z\| > 1/2 (causal)` | `(3*(1/2)**n - 2*(1/3)**n)*u[n] (same sequence from the z**(-1) form)` |
| 703 | `f5a714d0` | `Row` | `z/((z - 1)*(z - 1/2)**2) = 4*z/(z - 1) - 4*z/(z - 1/2) - 2*z/(z - 1/2)**2, ROC: \|z\| > 1` | `(4 - (4 + 4*n)*(1/2)**n)*u[n] (repeated pole: X(z)/z = 4/(z - 1) - 4/(z - 1/2) - 2/(z - 1/2)**2)` |
| 704 | `87ef8f70` | `Row` | `1/((1 - z**(-1))*(1 - z**(-1) + 0.5*z**(-2))) = 2/(1 - z**(-1)) + (-1 + z**(-1))/(1 - z**(-1) + 0.5*z**(-2)), ROC: \|z\| > 1` | `(2 - 2**(-n/2)*(cos(pi*n/4) - sin(pi*n/4)))*u[n] (complex-conjugate pair 1/2 +- i/2, radius 1/sqrt(2), angle pi/4)` |
| 705 | `bb8fde8b` | `Row` | `z**3/(z - 1/2) = z**2 + z/2 + 1/4 + (1/8)/(z - 1/2), ROC: \|z\| > 1/2 (non-causal: two advances)` | `delta[n + 2] + (1/2)*delta[n + 1] + (1/4)*delta[n] + (1/8)*(1/2)**(n - 1)*u[n - 1] (improper: long division by z - 1/2)` |
| 706 | `f6b95c2a` | `Row` | `1/(z**2*(z - 1/2)) = z**(-3)/(1 - 0.5*z**(-1)), ROC: \|z\| > 1/2` | `(1/2)**(n - 3)*u[n - 3] (residues at the pole z = 0 cancel for n = 0, 1, 2)` |
| | | | **Inverse of classic ROC families with symbolic poles a, b (\|a\| < \|b\|)** | |
| 707 | `5943c1da` | `Row` | `z**2/((z - a)*(z - b)) = 1/((1 - a*z**(-1))*(1 - b*z**(-1))), ROC: \|z\| > \|b\| (causal, \|b\| > \|a\|)` | `(a**(n + 1) - b**(n + 1))/(a - b)*u[n]` |
| 708 | `be92753c` | `Row` | `z**2/((z - a)*(z - b)), ROC: \|a\| < \|z\| < \|b\| (two-sided)` | `a**(n + 1)/(a - b)*u[n] + b**(n + 1)/(a - b)*u[-n - 1]` |
| 709 | `7b7b901e` | `Row` | `z**2/((z - a)*(z - b)), ROC: \|z\| < \|a\| (anti-causal)` | `-(a**(n + 1) - b**(n + 1))/(a - b)*u[-n - 1]` |
| | | | **Inverses of standard digital filters (transfer function to impulse response)** | |
| 710 | `aaa789bd` | `Row` | `1/(1 - 2*R*cos(w0)*z**(-1) + R**2*z**(-2)), ROC: \|z\| > R` | `R**n*sin((n + 1)*w0)/sin(w0)*u[n] (resonator impulse response; shown R = 0.8, w0 = 0.9)` |
| 711 | `da00c0d0` | `Row` | `(1 - z**(-1))/(1 - R*z**(-1)), ROC: \|z\| > R` | `delta[n] + (R - 1)*R**(n - 1)*u[n - 1] (DC blocker, shown R = 0.9)` |
| 712 | `ee4cda7a` | `Row` | `(z**(-1) - a)/(1 - a*z**(-1)), ROC: \|z\| > \|a\|` | `-a*delta[n] + (1 - a**2)*a**(n - 1)*u[n - 1] (first-order all-pass, shown a = 0.6)` |
| 713 | `37e3f357` | `Row` | `1/(1 - g*z**(-D)), ROC: \|z\| > \\|g\\|**(1/D)` | `sum_(k>=0) g**k*delta[n - k*D] (feedback comb, shown g = 0.7, D = 3)` |
| 714 | `8e6ad6dd` | `Row` | `((1 - z**(-3))/(1 - z**(-1)))**2 = (1 + z**(-1) + z**(-2))**2, ROC: z != 0` | `1, 2, 3, 2, 1 at n = 0..4 (CIC with R*M = 3, N = 2 stages: triangular response)` |
| 715 | `554642d8` | `Row` | `(1 - z**(-4))/(4*(1 - z**(-1))), ROC: z != 0` | `1/M for 0 <= n < M (moving average, shown M = 4)` |
| 716 | `a39ed75d` | `Row` | `alpha/(1 - (1 - alpha)*z**(-1)), ROC: \|z\| > 1 - alpha` | `alpha*(1 - alpha)**n*u[n] (exponential smoothing, shown alpha = 0.3)` |
| | | | **Deconvolution, inverse filtering and minimum-phase factorization examples** | |
| 717 | `95967a4a` | `Row` | `1/(1 - 0.5*z**(-1)), ROC: \|z\| > 1/2` | `(1/2)**n*u[n] (inverse filter of H(z) = 1 - 0.5*z**(-1), minimum phase, causal stable)` |
| 718 | `f950c0de` | `Row` | `1/(1 - 2*z**(-1)), ROC: \|z\| < 2 (contains the unit circle)` | `-2**n*u[-n - 1] (inverse filter of H(z) = 1 - 2*z**(-1), zero outside the unit circle: stable inverse is anti-causal)` |
| | | | **Inverse z-transforms of non-rational functions (logarithm, square root, exponential, fractional powers, inverse trigonometric)** | |
| 719 | `0e06c324` | `Row` | `sqrt(1 - z**(-1)), ROC: \|z\| > 1` | `C(1/2, n)*(-1)**n = -C(2n, n)/((2n - 1)*4**n) (n >= 0)` |
| 720 | `6a3b1c6b` | `Row` | `(1 - a*z**(-1))**(-1/2), ROC: \|z\| > \|a\|` | `C(2n, n)*(a/4)**n*u[n] (shown a = 0.6)` |
| 721 | `9cd85f6c` | `Row` | `(1 + a*z**(-1))**s, ROC: \|z\| > \|a\| (finite polynomial if s is a non-negative integer)` | `C(s, n)*a**n (shown s = 3/2, a = 0.6)` |
| 722 | `648300d0` | `Row` | `1/sqrt(z**2 - 1) = z**(-1)*(1 - z**(-2))**(-1/2), ROC: \|z\| > 1` | `C(2k, k)/4**k at n = 2k + 1, 0 at even n` |
| 723 | `75d0d851` | `Row` | `ln(1 - z**(-2)), ROC: \|z\| > 1` | `-1/k at n = 2k (k >= 1), 0 otherwise` |
| 724 | `e1784ca6` | `Row` | `arctan(1/z), ROC: \|z\| > 1` | `(-1)**k/(2k + 1) at n = 2k + 1, 0 at even n` |
| 725 | `b8f83a9e` | `Row` | `arctanh(1/z) = (1/2)*ln((z + 1)/(z - 1)), ROC: \|z\| > 1` | `1/(2k + 1) at n = 2k + 1, 0 at even n` |
| 726 | `71cd0f61` | `Row` | `e**(a/z + b/z**2), ROC: \|z\| > 0` | `sum_(k=0..floor(n/2)) a**(n - 2k)*b**k/((n - 2k)!*k!) (shown a = 0.6, b = 0.5)` |
| 727 | `cdc1438f` | `Row` | `exp(e**(1/z) - 1), ROC: \|z\| > 0` | `B_n/n! (Bell numbers divided by n!, B_0 = 1)` |
| 728 | `f4fc477c` | `Row` | `1/cos(1/z) = sec(1/z), ROC: \|z\| > 2/pi` | `s_k at n = 2k, where sec(t) = sum s_k*t**(2k) (s_0 = 1, s_1 = 1/2, s_2 = 5/24, s_3 = 61/720), 0 at odd n` |
| 729 | `f6ea87a7` | `Row` | `cosh(z**(-1)) = (e**(1/z) + e**(-1/z))/2, ROC: \|z\| > 0` | `1/(2k)! at n = 2k, 0 at odd n` |
| 730 | `82019e71` | `Row` | `z*ln(1 + a*z**(-1))/a, ROC: \|z\| > \|a\|` | `(-1)**n*a**n*u[n]/(n + 1) (shown a = 0.6)` |
| 731 | `a7bc2cf9` | `Row` | `2*z*ln(z/(z - 1/2)), ROC: \|z\| > 1/2` | `(1/2)**n/(n + 1)*u[n]` |
| 732 | `4a58e1e4` | `Row` | `Li_(-1)(a/z) = (a/z)/(1 - a/z)**2 = a*z/(z - a)**2, ROC: \|z\| > \|a\|` | `n*a**n*u[n] (polylogarithm form: n**k*a**n has transform Li_(-k)(a/z))` |


#### P03.C06 Numerical Inversion of Z-Transforms (FFT on a Circle, Abate-Whitt, Error Bounds, Aliasing)  (leaves 733..752, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 733 | `63fea2e5` | `Rule` | `Inverse DFT on a Circle (Trapezoidal Rule)` | `choose a radius r inside the ROC and M points; x~[n] = r**n*(1/M)*sum_(k=0..M-1) X(r*e**(i*2*pi*k/M))*e**(i*2*pi*k*n/M), n = 0..M - 1 (one FFT of length M)` |
| 734 | `cde4da55` | `Rule` | `Aliasing Error of the Circle Rule` | `x~[n] = sum_(m=-inf..inf) x[n + m*M]*r**(-m*M); for a causal sequence the error is e[n] = sum_(m>=1) x[n + m*M]*r**(-m*M)` |
| 735 | `4d6a006c` | `Rule` | `Aliasing Bound (Causal, Exponential Order)` | `if \|x[l]\| <= C*R**l and r > R then \|e[n]\| <= C*R**n*(R/r)**M/(1 - (R/r)**M); the error decays geometrically in M, so larger r or larger M helps` |
| 736 | `c6a3e98b` | `Rule` | `Aliasing Bound for the Circle \|z\| = 1` | `if r = 1 lies in the ROC and \|x[l]\| decays like rho**\|l\| the error is O(rho**M); sequences with slowly decaying tails (polynomial decay) need M much larger than the support of interest` |
| 737 | `afb73c25` | `Rule` | `Two-Sided Sequences` | `the same formula returns the periodized sequence x_M[n] = sum_m x[n + m*M]*r**(-m*M); for n in the window -M/2..M/2 - 1 read negative indices as n - M` |
| 738 | `b7772f97` | `Rule` | `Round-Off Amplification` | `the computed value carries an absolute error of about eps*r**n*max_k \|X(r*e**(i*theta_k))\| (eps machine precision); for r > 1 the error is amplified by r**n, for r < 1 the aliasing term r**(-M) grows; the optimum r balances the two (r**(2*M) ~ 1/eps scaling)` |
| 739 | `7a7f3f95` | `Rule` | `Choice of Radius` | `the aliasing error shrinks like (R/r)**M as r grows above R while the round-off amplification grows like r**n, so r is chosen slightly above R (or r = 1 when the unit circle lies in the ROC) and M is increased until the result stabilizes` |
| 740 | `0ac8e99e` | `Rule` | `Zero-Padding and Resolution` | `using M > n_max + 1 points only reduces aliasing; the values for n >= M are not recovered (they alias onto n mod M)` |
| 741 | `b834edba` | `Rule` | `Abate-Whitt Fourier-Series Method (Generating Functions)` | `for A(w) = sum a_n*w**n and 0 < rho < radius of convergence, a_n ~ (1/(2*n*rho**n))*[A(rho) + (-1)**n*A(-rho) + 2*sum_(j=1..n-1) (-1)**j*Re A(rho*e**(i*pi*j/n))] using 2*n trapezoid points with w = 1/z` |
| 742 | `1432c96d` | `Rule` | `Abate-Whitt Aliasing Error` | `the error of the 2*n-point rule is e_a = sum_(k>=1) a_(n + 2*n*k)*rho**(2*n*k); if \|a_l\| <= C*R**(-l) then \|e_a\| <= C*R**(-n)*(rho/R)**(2*n)/(1 - (rho/R)**(2*n))` |
| 743 | `05e5a069` | `Rule` | `Abate-Whitt Scaling and Round-Off` | `choosing rho/R = 10**(-gamma/(2*n)) makes the relative aliasing error about 10**(-gamma) while dividing by rho**n amplifies round-off by about 10**(gamma/2), so gamma is chosen near half the working digits` |
| 744 | `9edbc58e` | `Rule` | `Cauchy Integral by Gauss-Legendre or Clenshaw-Curtis on the Circle` | `smooth periodic integrand, exponential convergence of the trapezoid rule; no gain from higher-order rules on a full circle` |
| 745 | `46cd385f` | `Rule` | `Numerical Inversion of Laplace Transforms via z (Link)` | `the Laplace transform inversion by the Fourier-series (Dubner-Abate/Crump) method evaluates the Z-transform of the sampled inverse: f(t_n) ~ (e**(a*t_n)/T)*[F(a)/2 + sum_(k>=1) Re(F(a + i*k*pi/T)*e**(i*k*pi*t_n/T))] with aliasing error sum_j f(t_n + 2*j*T)*e**(-2*a*j*T)` |
| 746 | `1c30f3df` | `Rule` | `Talbot Contour and Weeks Method (Related Laplace Inversion)` | `Talbot deforms the Bromwich contour to a cotangent-type curve for exponential convergence; Weeks expands in Laguerre functions` |
| 747 | `c6195657` | `Rule` | `Inverse by Evaluating at Roots of Unity When X Is a Polynomial` | `for a finite sequence of length N, X(e**(i*2*pi*k/N)) for k = 0..N - 1 determines x[n] exactly (IDFT, no aliasing)` |
| 748 | `e444bcbf` | `Rule` | `Inverse of a Rational X(z) by Filtering` | `run the difference equation A * x = B * delta for n samples (O(n*N) operations); numerically stable for stable poles, unstable if a pole is outside the unit circle and the causal ROC is selected` |
| 749 | `9dc80c3c` | `Rule` | `Stability of Recursive Inversion` | `for ROC \|z\| > R the forward recursion is numerically stable only if all poles have \|p\| <= 1; for a two-sided stable inverse run the causal recursion for the poles inside the unit circle and the backward recursion for those outside` |
| 750 | `4cd5a68a` | `Rule` | `Truncation of Infinite Impulse Responses` | `for a stable causal h[n] with poles of maximum modulus rho, truncating at L samples gives the tail error sum_(n>L) \|h[n]\| ~ C*rho**L/(1 - rho); choose L ~ ln(eps)/ln(rho)` |
| 751 | `cfd98c1a` | `Rule` | `Pade Approximation From the Series` | `matching x[0..p + q] to a rational X(z) = B/A of degree (q, p) (the Pade table, solved by a Toeplitz system for the denominator); exact if x[n] is generated by a rational transform of that degree` |
| 752 | `49e7415e` | `Rule` | `Poles on the Unit Circle in Numerical Inversion` | `for poles exactly on \|z\| = 1 the circle rule must use a radius slightly off the circle (r > 1 for the causal inverse) to avoid evaluating X at a pole` |


#### P03.C07 Asymptotics of Coefficients (Singularity Analysis, Darboux, Flajolet-Odlyzko, Saddle Point)  (leaves 753..781, 29 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 753 | `8b8c209d` | `Rule` | `Exponential Growth Rate` | `for A(w) = sum a_n*w**n with radius of convergence R, limsup \|a_n\|**(1/n) = 1/R (Cauchy-Hadamard); the dominant singularities lie on \|w\| = R` |
| 754 | `851870bb` | `Rule` | `Pringsheim's Theorem` | `if a_n >= 0 then w = R (positive real axis) is a singularity of A(w), so the growth rate is controlled by the smallest positive singularity` |
| 755 | `0733b6e1` | `Rule` | `Simple Pole Asymptotics` | `if A(w) has a simple pole at w = zeta (dominant) with A(w) ~ c/(1 - w/zeta), then a_n ~ c*zeta**(-n); exponentially small remainder if other singularities are farther` |
| 756 | `9ab03524` | `Rule` | `Pole of Order m: A(w) ~ c/(1 - w/zeta)**m` | `a_n ~ c*n**(m - 1)*zeta**(-n)/(m - 1)!` |
| 757 | `c285fcfa` | `Rule` | `Rational Z-Transform` | `x[n] for X(z) rational is a sum of terms polynomial(n)*p**n; the asymptotics are dominated by the pole of largest modulus with highest multiplicity: x[n] ~ c*n**(m - 1)*p**n/(m - 1)!` |
| 758 | `9fa77fd2` | `Rule` | `Dominant Complex Poles` | `a conjugate pair r*e**(+-i*w0) of largest modulus gives oscillating asymptotics x[n] ~ 2*\|c\|*r**n*cos(w0*n + arg c) (times n**(m - 1)/(m - 1)!); several dominant poles of equal modulus give a periodic pattern` |
| 759 | `4f6898ca` | `Rule` | `Algebraic Singularity (Darboux)` | `if A(w) = (1 - w/zeta)**(-alpha)*g(w) with g analytic in \|w\| < \|zeta\| + eps, g(zeta) != 0 and alpha not in {0, -1, -2, ...} then a_n ~ g(zeta)*zeta**(-n)*n**(alpha - 1)/Gamma(alpha)` |
| 760 | `c94fcf95` | `Rule` | `Binomial Coefficient Asymptotics` | `[w**n](1 - w)**(-alpha) = C(n + alpha - 1, n) ~ n**(alpha - 1)/Gamma(alpha) (alpha not a non-positive integer); full expansion n**(alpha - 1)/Gamma(alpha)*(1 + alpha*(alpha - 1)/(2*n) + ...)` |
| 761 | `65f63b60` | `Rule` | `Square-Root Singularity` | `[w**n](1 - w/zeta)**(1/2) ~ -zeta**(-n)/(2*sqrt(pi)*n**(3/2)) (alpha = -1/2)` |
| 762 | `eec27469` | `Rule` | `Flajolet-Odlyzko Transfer Theorem (Delta-Domain): if A is analytic in a Delta-domain (a disc of radius larger than \|zeta\| minus a wedge at zeta) and A(w) = O((1 - w/zeta)**(-alpha)) as w` | `zeta in Delta, then [w**n]A = O(zeta**(-n)*n**(alpha - 1)); the same with o or ~ replacing O when A(w) = o(...) or A(w) ~ ...` |
| 763 | `1a115622` | `Rule` | `Transfer With Logarithms` | `[w**n](1 - w)**(-alpha)*(1/w*ln(1/(1 - w)))**beta ~ n**(alpha - 1)/Gamma(alpha)*(ln n)**beta for alpha not a non-positive integer (and beta any real constant)` |
| 764 | `6f88389a` | `Rule` | `Transfer for Integer Alpha With Logarithm` | `[w**n]ln(1/(1 - w)) = 1/n; [w**n](1/(1 - w))*ln(1/(1 - w)) = H_n ~ ln n + gamma` |
| 765 | `5720e991` | `Rule` | `Scaling Rule for Singularities at zeta` | `replace w by w/zeta (so [w**n]A(w) = zeta**(-n)*[u**n]A(zeta*u)); several singularities on the circle contribute additive terms each of the form above with their own zeta_j**(-n)` |
| 766 | `b77612b1` | `Rule` | `Catalan Numbers` | `C_n = C(2*n, n)/(n + 1) ~ 4**n/(sqrt(pi)*n**(3/2)) (from the square-root singularity of (1 - sqrt(1 - 4*w))/(2*w) at w = 1/4)` |
| 767 | `1266fcd1` | `Rule` | `Central Binomial Coefficients` | `C(2*n, n) ~ 4**n/sqrt(pi*n) (from (1 - 4*w)**(-1/2))` |
| 768 | `f503a2d7` | `Rule` | `Motzkin Numbers` | `M_n ~ (3*sqrt(3)/(2*sqrt(pi)))*3**n/n**(3/2) (singularity at w = 1/3)` |
| 769 | `4fdcc0c6` | `Rule` | `Schroeder Numbers` | `large Schroeder S_n grow like (3 + 2*sqrt(2))**n times n**(-3/2) (square-root singularity at w = 3 - 2*sqrt(2) of sqrt(1 - 6*w + w**2))` |
| 770 | `f3f4eda3` | `Rule` | `Fibonacci` | `F_n = (phi**n - (-1/phi)**n)/sqrt(5) ~ phi**n/sqrt(5) (simple pole of w/(1 - w - w**2) at w = 1/phi), error term exponentially smaller` |
| 771 | `3061af6a` | `Rule` | `Partition Numbers (Hardy-Ramanujan)` | `p(n) ~ e**(pi*sqrt(2*n/3))/(4*n*sqrt(3)); the OGF prod 1/(1 - w**k) has the unit circle as natural boundary (circle method / modular transformation, not a Delta-domain argument)` |
| 772 | `4ba6f54b` | `Rule` | `Saddle-Point Method (General)` | `[w**n]A(w) = (1/(2*pi*i))*oint A(w)*w**(-n - 1) dw; with the saddle w_0 > 0 solving w_0*A'(w_0)/A(w_0) = n, a_n ~ A(w_0)*w_0**(-n)/sqrt(2*pi*b(w_0)) with b(w) = w*d/dw[w*A'(w)/A(w)] (Hayman admissible A, aperiodic)` |
| 773 | `1db1f541` | `Rule` | `Saddle Point for the Exponential` | `[w**n]e**w = 1/n! ~ e**n/(sqrt(2*pi*n)*n**n) (saddle w_0 = n; Stirling's formula)` |
| 774 | `a7514adb` | `Rule` | `Saddle Point for Involutions` | `[w**n]e**(w + w**2/2) = I_n/n! with I_n ~ (1/sqrt(2))*(n/e)**(n/2)*e**(sqrt(n) - 1/4)` |
| 775 | `295fc570` | `Rule` | `Saddle Point for Bell Numbers` | `B_n/n! = [w**n]e**(e**w - 1) with saddle at w_0*e**(w_0) = n; ln B_n = n*(ln n - ln ln n - 1 + o(1))` |
| 776 | `245c0b8c` | `Rule` | `Hayman Admissibility` | `entire functions e**(P(w)) with P a nonconstant polynomial with nonnegative coefficients (and products of admissible functions) satisfy the Gaussian saddle-point approximation with relative error o(1)` |
| 777 | `855a358a` | `Rule` | `Large Powers` | `[w**n] g(w)*h(w)**n ~ g(w_0)*(h(w_0)/w_0)**n/sqrt(2*pi*n*w_0**2*phi''(w_0)) with phi(w) = ln(h(w)/w) and w_0 the positive root of w*h'(w) = h(w) (h with nonnegative coefficients); h = (1 + w)**2, g = 1, w_0 = 1 gives C(2*n, n) ~ 4**n/sqrt(pi*n)` |
| 778 | `88ba8e5e` | `Rule` | `Central Limit From PGF` | `a sum of n iid variables has PMF [w**k]G(w)**n; the saddle-point/local limit theorem gives the Gaussian approximation with mean n*mu and variance n*sigma**2` |
| 779 | `d24c47d7` | `Rule` | `Meromorphic Functions` | `for a meromorphic A with poles zeta_1, zeta_2, ... the expansion a_n = sum_j Res-terms (polynomial in n)*zeta_j**(-n) is convergent when the contour at infinity is controlled (exponentially small error after the first few poles)` |
| 780 | `68b47788` | `Rule` | `Z-Domain Reading` | `for nonnegative x[n] with X(z) = A(1/z) the largest pole modulus R (on the positive real axis by Pringsheim) gives the growth rate, and x[n] ~ c*R**n*n**(alpha - 1) when A has an algebraic singularity of type (1 - R/z)**(-alpha) there` |
| 781 | `77c89beb` | `Rule` | `Periodic Fluctuations` | `when singularities zeta*e**(2*pi*i*k/d) of equal modulus occur, the leading term is multiplied by a d-periodic factor (e.g. even/odd index behaviour of x[n] = (1 + (-1)**n)/2)` |


#### P03.C08 Combinatorial Classes and Standard Constructions (Inverse Direction: from the Transform to the Counting Sequence)  (leaves 782..805, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 782 | `e5424035` | `Rule` | `Sequence Construction` | `SEQ(A) has OGF 1/(1 - A(w)) (A(0) = 0); coefficient extraction by the reciprocal-series recursion c_n = sum_(k=1..n) a_k*c_(n - k)` |
| 783 | `bec10f72` | `Rule` | `Cycle Construction (Labelled)` | `CYC(A) has EGF ln(1/(1 - A(t))); Set Construction (Labelled): SET(A) has EGF e**(A(t)); Product (Labelled): EGF product (binomial convolution of the counts)` |
| 784 | `3aa2dc34` | `Rule` | `Multiset Construction (Unlabelled)` | `MSET(A) has OGF exp(sum_(k>=1) A(w**k)/k) = prod_(n>=1) (1 - w**n)**(-a_n) (Euler transform); Powerset PSET(A): exp(sum_(k>=1) (-1)**(k - 1)*A(w**k)/k) = prod (1 + w**n)**(a_n)` |
| 785 | `ad9db577` | `Rule` | `Cycle Construction (Unlabelled)` | `CYC(A) has OGF sum_(k>=1) (phi(k)/k)*ln(1/(1 - A(w**k))) (phi Euler's totient)` |
| 786 | `22318e5d` | `Rule` | `Plane Binary Trees` | `B = w*(1 + B)**2 gives B_n = C_n (Catalan numbers 1, 2, 5, 14, ... for n = 1, 2, 3, 4, ...) with 1 + B = (1 - sqrt(1 - 4*w))/(2*w)` |
| 787 | `6fca704c` | `Rule` | `Plane General Trees` | `T = w/(1 - T) gives T_n = C_(n - 1) (Catalan) with OGF (1 - sqrt(1 - 4*w))/2` |
| 788 | `2d10eaa3` | `Rule` | `Dyck Paths and Ballot Sequences` | `counted by C_n with OGF C(w) satisfying C = 1 + w*C**2` |
| 789 | `f81d1f31` | `Rule` | `Motzkin Paths` | `M(w) = 1 + w*M + w**2*M**2, M_n = 1, 1, 2, 4, 9, 21, 51, 127, ...` |
| 790 | `8ae2653c` | `Rule` | `Schroeder Paths` | `S(w) = 1 + w*S + w*S**2, S_n = 1, 2, 6, 22, 90, 394, ...` |
| 791 | `bcda052a` | `Rule` | `Rooted Labelled Trees (Cayley)` | `T(w) = w*e**T(w), n**(n - 1) trees on n labelled vertices with EGF T; unrooted: n**(n - 2)` |
| 792 | `21bf74e6` | `Rule` | `Integer Compositions with Parts in a Set P` | `OGF 1/(1 - sum_(p in P) w**p); for parts {1, 2} Fibonacci F_(n+1), for parts {1, 2, 3} Tribonacci` |
| 793 | `088cff0c` | `Rule` | `Compositions With Allowed Parts {1, 3, 4}` | `OGF 1/(1 - w - w**3 - w**4), recurrence c_n = c_(n - 1) + c_(n - 3) + c_(n - 4)` |
| 794 | `e9387155` | `Rule` | `Binary Words Avoiding a Pattern` | `avoiding 11: (1 + w)/(1 - w - w**2); avoiding 111: (1 + w + w**2)/(1 - w - w**2 - w**3) (Tribonacci-type)` |
| 795 | `9f336fc6` | `Rule` | `Autocorrelation Method (Guibas-Odlyzko)` | `the OGF of binary words avoiding a pattern p of length k with autocorrelation polynomial c(w) is c(w)/(w**k + (1 - 2*w)*c(w))` |
| 796 | `f011620e` | `Rule` | `Integer Partitions` | `OGF prod_(k>=1) 1/(1 - w**k); parts of size at most m: prod_(k=1..m) 1/(1 - w**k) (rational, quasi-polynomial coefficients of degree m - 1)` |
| 797 | `42285e7e` | `Rule` | `Partitions Into Distinct Parts and Odd Parts` | `prod (1 + w**k) = prod 1/(1 - w**(2*k - 1)) (Euler's identity, coefficients 1, 1, 1, 2, 2, 3, 4, 5, 6, 8, ...)` |
| 798 | `59ef597c` | `Rule` | `Set Partitions` | `Bell numbers B_n/n! = [t**n] e**(e**t - 1); exact values by Dobinski's formula B_n = (1/e)*sum_(k>=0) k**n/k!` |
| 799 | `9f2c1e13` | `Rule` | `Permutations by Cycle Type and Fixed Points` | `derangements D_n = n!*sum_(k=0..n) (-1)**k/k! (from EGF e**(-t)/(1 - t)); permutations with all cycles of length <= m: EGF exp(sum_(j<=m) t**j/j)` |
| 800 | `07335d1c` | `Rule` | `Lattice Paths With Steps in a Set` | `for steps (1, 0), (0, 1), (1, 1) the Delannoy numbers; the generating function 1/(1 - x - y - x*y) gives D(m, n) = sum_k C(m, k)*C(n, k)*2**k` |
| 801 | `53ddb603` | `Rule` | `Walks on the Integers With Steps +-1 Returning to 0` | `C(2*n, n) paths of length 2*n (OGF 1/sqrt(1 - 4*w)); staying nonnegative: C_n (Dyck)` |
| 802 | `81dd5ba8` | `Rule` | `Counting Walks in a Graph` | `the number of walks of length n between vertices i and j is [A**n]_(ij), with OGF [(I - w*A)**(-1)]_(ij) (= z-transform of A**n in w = 1/z); the growth rate is the spectral radius of the adjacency matrix` |
| 803 | `17a445b4` | `Rule` | `Exponential Formula and Connected Structures` | `if connected labelled structures have EGF C(t) then all structures have EGF e**(C(t)); inverse: C(t) = ln of the full EGF (log of an EGF is the generating function of connected components)` |
| 804 | `98479b0e` | `Rule` | `Euler Transform Recursion` | `with c_k = sum_(d divides k) d*a_d the coefficients b_n of prod (1 - w**n)**(-a_n) satisfy n*b_n = sum_(k=1..n) c_k*b_(n - k); solving c_n = n*b_n - sum_(k=1..n-1) c_k*b_(n - k) and then Mobius inversion a_n = (1/n)*sum_(d divides n) mu(n/d)*c_d recovers the counts a_n from b_n` |
| 805 | `cafbfd66` | `Rule` | `Mobius and Dirichlet Links` | `sum_(n>=1) x[n]*w**n/(1 - w**n) = sum_(m>=1) (sum_(d\|m) x[d])*w**m (Lambert series), inverted by Mobius inversion x[m] = sum_(d\|m) mu(m/d)*y[d]` |


#### P03.C09 Transfer Functions to Impulse Responses, Inverse Filtering, Equalization, Factorization, Parametric Estimation and Realization  (leaves 806..842, 37 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 806 | `fb808b26` | `Rule` | `Zero-Forcing Equalizer` | `W(z) = 1/H(z); causal stable iff H is minimum phase (zeros inside the unit circle); for zeros outside, the stable inverse is anti-causal (implement with delay and truncation)` |
| 807 | `5f0138ec` | `Rule` | `Noise Enhancement of the Zero-Forcing Equalizer` | `output noise power sigma**2*(1/(2*pi))*integral \|1/H(e**(i*w))\|**2 dw, large where H has near-zeros on the unit circle` |
| 808 | `f65ad405` | `Rule` | `MMSE (Wiener) Linear Equalizer: W(e**(i*w)) = H*(e**(i*w))/(\|H(e**(i*w))\|**2 + sigma_n**2/sigma_x**2) for white input of power sigma_x**2 and white noise sigma_n**2; reduces to the zero-forcing inverse as sigma_n**2` | `0` |
| 809 | `ba8f4b4e` | `Rule` | `MMSE Equalizer z-Domain Form` | `W(z) = S_xx(z)*H*(1/z*)/(S_xx(z)*H(z)*H*(1/z*) + S_nn(z)) (non-causal; the causal part is obtained by Wiener-Hopf spectral factorization)` |
| 810 | `3eb10575` | `Rule` | `Wiener-Hopf Causal Solution` | `W(z) = (1/Phi^+(z))*[S_xd(z)/Phi^-(z)]_+ with S_yy(z) = Phi^+(z)*Phi^-(z), Phi^+ minimum phase, Phi^-(z) = Phi^+*(1/z*), and [.]_+ the causal part (inverse z-transform, keep n >= 0)` |
| 811 | `1621f6a3` | `Rule` | `Decision-Feedback Equalizer` | `feedforward filter F(z) and feedback filter 1 - B(z) with B(z) causal monic; the minimum MSE uses the spectral factorization of S_yy + noise; the feedback part cancels postcursor ISI without noise enhancement` |
| 812 | `928c6524` | `Rule` | `Minimum-Phase Factorization of a Polynomial` | `for H(z) = G*prod(1 - c_k*z**(-1)) with some \|c_k\| > 1, replace each such zero c_k by 1/conj(c_k) and compensate with an all-pass section: H = H_min*H_ap; example 1 - 2*z**(-1) = [2*(1 - 0.5*z**(-1))]*[(0.5 - z**(-1))/(1 - 0.5*z**(-1))]` |
| 813 | `f9cdcb2d` | `Rule` | `Spectral Factorization of a Laurent Polynomial` | `S(z) = sum_(k=-M..M) r[k]*z**(-k) with r[-k] = r[k] and S(e**(i*w)) > 0 factors as S(z) = g**2*B(z)*B(1/z) with B monic minimum phase; roots come in reciprocal pairs (z_0, 1/z_0) and B takes those inside the unit circle` |
| 814 | `5207a5f5` | `Rule` | `Example of Spectral Factorization` | `S(z) = 5 + 2*z + 2*z**(-1) = 4*(1 + 0.5*z**(-1))*(1 + 0.5*z) (roots -2 and -1/2); minimum-phase factor 2*(1 + 0.5*z**(-1)), innovation variance 4 for the monic form 1 + 0.5*z**(-1)` |
| 815 | `bccb8e8a` | `Rule` | `Cepstral (Homomorphic) Spectral Factorization` | `from c[n] = IDFT log S(e**(i*w)): causal part c_+[n] = c[0]/2*delta[n] + c[n]*u[n - 1], log Phi^+(z) = sum c_+[n]*z**(-n), Phi^+(z) = exp(...); numerically via FFT (Kolmogorov factorization)` |
| 816 | `931a2045` | `Rule` | `Kolmogorov-Szego Formula` | `the one-step prediction error variance of a stationary Gaussian process is sigma_e**2 = exp((1/(2*pi))*integral(-pi..pi) ln S(e**(i*w)) dw) (geometric mean of the spectrum)` |
| 817 | `012f8452` | `Rule` | `Wold Decomposition` | `a purely nondeterministic stationary sequence is x[n] = sum_(k>=0) h[k]*e[n - k] with e white and H(z) = Phi^+(z) minimum phase monic` |
| 818 | `7e69f7c2` | `Rule` | `Inverse of ARMA Models (Invertibility)` | `the ARMA(p, q) process A(z)*x = B(z)*e has the inverse filter e = (A(z)/B(z))*x causal stable iff the zeros of B(z) lie inside the unit circle (invertible); the Z-transform of the pi-weights is A(z)/B(z)` |
| 819 | `91ed6fef` | `Rule` | `AR and MA Coefficient Sequences from Rational Transforms` | `psi-weights (MA infinity) = Z**(-1){B(z)/A(z)}, pi-weights (AR infinity) = Z**(-1){A(z)/B(z)}; long division of the two series gives each` |
| 820 | `893e0c44` | `Rule` | `Prony's Method (Inverse Problem)` | `given x[0..2p - 1] find x[n] = sum_(k=1..p) c_k*z_k**n: solve the linear-prediction equations sum_(j=0..p) a_j*x[n - j] = 0 (n = p..2p - 1), take the roots z_k of sum a_j*z**(p - j), then the Vandermonde system for c_k (exactly the partial-fraction data of the rational X(z))` |
| 821 | `2ab4f628` | `Rule` | `Prony With Noise (Least Squares, Total Least Squares)` | `overdetermined linear prediction with SVD truncation (Kumaresan-Tufts), Hankel low-rank approximation (Cadzow) before root finding` |
| 822 | `df955d70` | `Rule` | `Pade / ARMA Parameter Estimation From Z-Transform Data` | `given x[0..p + q], solve the Toeplitz system for the denominator a from the equations for n = q + 1..q + p, then b_n = sum_j a_j*x[n - j] for n = 0..q (numerator)` |
| 823 | `b784b66b` | `Rule` | `Yule-Walker Inverse` | `AR coefficients from r[0..p]: solve the Toeplitz system R*a = -r[1..p], variance r[0] + sum a_k*r[k]; Levinson-Durbin gives reflection coefficients with \|k_m\| < 1 iff the sequence r is positive definite` |
| 824 | `a851eb4e` | `Rule` | `Hankel Matrix and Ho-Kalman Realization` | `from Markov parameters h[1], h[2], ... (h[k] = C*A**(k - 1)*B) build H = [h[i + j - 1]] (i, j = 1..N); rank n = McMillan degree; SVD H = U*S*V^T, then A = S**(-1/2)*U^T*H_shift*V*S**(-1/2) (H_shift = [h[i + j]]), B = first m columns of S**(1/2)*V^T, C = first p rows of U*S**(1/2)` |
| 825 | `61d2f930` | `Rule` | `Eigensystem Realization Algorithm (ERA)` | `Ho-Kalman applied to noisy impulse-response data with SVD truncation; model order from the singular-value gap` |
| 826 | `fd5e51e3` | `Rule` | `Kung's Method / SVD Realization` | `the same factorization with the shifted Hankel matrix; poles are eigenvalues of A, and the discrete-time poles map to continuous poles by s = ln(z)/T` |
| 827 | `95887125` | `Rule` | `State-Space Canonical Forms from H(z)` | `controllable canonical form (companion A, B = e_n), observable form (transpose), diagonal/Jordan form from the partial-fraction expansion (modal form), cascade of first- and second-order sections; all realize the same impulse response` |
| 828 | `8e917809` | `Rule` | `Realization From the Impulse Response of a Rational System` | `the impulse response h[n] = C*A**(n - 1)*B (n >= 1), h[0] = D, so the Z-transform of h is C*(z*I - A)**(-1)*B + D (inverse problem: Hankel factorization above)` |
| 829 | `bece26d7` | `Rule` | `Inverse System Realization (State-Space)` | `for D invertible the inverse of (A, B, C, D) is (A - B*D**(-1)*C, B*D**(-1), -D**(-1)*C, D**(-1)); its poles are the zeros of the original system, stable iff the original is minimum phase` |
| 830 | `4d820cce` | `Rule` | `Left and Right Inverses of FIR Matrices` | `a polyphase FIR matrix E(z) has an FIR inverse iff det E(z) is a monomial c*z**(-k) (unimodular), as in lifting-based perfect-reconstruction filter banks` |
| 831 | `2992a308` | `Rule` | `Bezout Identity for Perfect Reconstruction` | `FIR synthesis filters G_0, G_1 with G_0*H_0 + G_1*H_1 = z**(-d) exist iff the polynomials H_0, H_1 have no common zero (Bezout); solved by the extended Euclidean algorithm` |
| 832 | `211d4240` | `Rule` | `Deconvolution by Long Division` | `the exact inverse of a finite sequence h under convolution is the series 1/H(z); for H(z) = 1 + 0.5*z**(-1) it is (-0.5)**n*u[n] (ROC \|z\| > 1/2)` |
| 833 | `1bf85f31` | `Rule` | `Regularized (Tikhonov) Deconvolution` | `x^ = argmin \|\|y - h*x\|\|**2 + lambda*\|\|x\|\|**2 has frequency response H*/(\|H\|**2 + lambda) (the MMSE equalizer with lambda = sigma_n**2/sigma_x**2)` |
| 834 | `250f10c3` | `Rule` | `Richardson-Lucy and Iterative Deconvolution` | `x^(k+1) = x^(k)*(h~ * (y/(h * x^(k)))) with h~[n] = h[-n] (the adjoint filter H(1/z)); the fixed point maximizes the Poisson likelihood` |
| 835 | `6b7c3dac` | `Rule` | `Blind Deconvolution Ambiguities` | `from the output alone H(z) is determined only up to a scale and a delay and, for second-order statistics, only up to the all-pass factor (minimum phase factorization is unique)` |
| 836 | `6092b168` | `Rule` | `Inverse Sampling and Reconstruction Links` | `Shannon reconstruction x_c(t) = sum_n x[n]*sinc((t - n*T)/T) for band-limited x_c; the DTFT X(e**(i*w)) = (1/T)*sum_k X_c(i*(w + 2*pi*k)/T) is inverted to X_c(i*W) = T*X(e**(i*W*T)) on \|W\| < pi/T` |
| 837 | `c422856f` | `Rule` | `Impulse-Invariance Inverse (Digital to Analog)` | `a pole p_k of H(z) maps back to the analog pole s_k = ln(p_k)/T + i*2*pi*m/T (the choice of m is the aliasing ambiguity; principal branch m = 0), residues A_k = r_k/T for H(z) = sum r_k/(1 - p_k*z**(-1))` |
| 838 | `27ba221a` | `Rule` | `ZOH Inverse (Digital to Analog State-Space)` | `A = (1/T)*ln(A_d) (principal matrix logarithm, requires no eigenvalue of A_d on the closed negative real axis), B = A*(A_d - I)**(-1)*B_d, C = C_d, D = D_d` |
| 839 | `7130651f` | `Rule` | `Bilinear Inverse (Digital to Analog State-Space)` | `A = (2/T)*(A_d - I)*(A_d + I)**(-1) (requires -1 not an eigenvalue of A_d); transfer function inverse s = (2/T)*(z - 1)/(z + 1)` |
| 840 | `38b9dba6` | `Rule` | `Inverse Pole Mapping and Aliasing` | `z = e**(s*T) is many-to-one, so the inverse s = ln(z)/T is multivalued with spacing 2*pi*i/T; only the primary strip \|Im s\| < pi/T is unambiguous (Nyquist sampling theorem)` |
| 841 | `ac016f1e` | `Rule` | `Matrix Logarithm Branch Problem` | `eigenvalues of A_d on the negative real axis correspond to oscillation at exactly half the sampling frequency and have no real-matrix logarithm in general; the continuous-time equivalent is not unique` |
| 842 | `0fc24927` | `Rule` | `Discrete-to-Continuous Sequence Interpolation by the Inverse Transform` | `given X(z) of samples of a causal exponentially decaying x_c(t) = sum A_k*e**(s_k*t), the Z-transform is sum A_k/(1 - e**(s_k*T)*z**(-1)); inversion yields back the exponentials' samples exactly` |


# 17. REGENERATION
Rebuild `.vizt` from `inv-z-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
