# INVERSE Z-TRANSFORM TREE CONTAINER — `InvZTransformTree` (`$std::tree::inv_z_transform`) : A FROZEN, ASYNC-ACCESSIBLE CONTOUR / RESIDUE / LAURENT TREE OVER `inv-z-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::inv_z_transform` of the **`std-graph-tree`** package (`$default` scope), inverse counterpart to `$std::tree::z_transform`.
- **NOTE**: Its leaves are **exactly the 1002 entries** of [`inv-z-transforms.md`](./inv-z-transforms.md) (627 table rows + 375 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a z-domain transform `X(z)` and annular ROC `r_1 < |z| < r_2`, what is the sequence `x[n]` via partial fractions, Cauchy residues, Laurent power-series expansion, or IDTFT?"*

```mermaid
flowchart LR
    CAT["inv-z-transforms.md<br/>(1002 entries)"] --> BLD["InvZTransformTreeBuilder"] --> VIZT[".vizt (mmap, CRC32C)"] --> TREE["InvZTransformTree"] --> EMIT["InvZEmitter / ResidueLaurent"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **4 Parts**, **25 Chapters**, **45 Groups**, **1002 Leaves** (375 rules + 627 rows), **75 branch records**.
- Total Hot Index (Tier 0): **19832 B (~19.4 KiB)**; Cold (Tier 4): 16032 B.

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
| **P04** | **FALLBACK AND APPROXIMATION METHODS: INVERSE Z TRANSFORM** | 843 | 1002 | 159 |
| P04.C01 | Inverse Z Fallback Diagnosis And Method Selection (checked items marked checked, others are standard results) | 843 | 849 | 6 |
| P04.C02 | Power-Series Long Division And Recurrence Inversion | 849 | 863 | 14 |
| P04.C03 | Numerical Contour Inversion On Circles With FFT | 863 | 877 | 14 |
| P04.C04 | Lanczos, Abate-Whitt And Weeks Analogues For Z | 877 | 887 | 10 |
| P04.C05 | Partial Fractions With Clustered Poles And Their Alternatives | 887 | 901 | 14 |
| P04.C06 | Rational Reduction, Pade And State-Space Realisation Before Inversion | 901 | 913 | 12 |
| P04.C07 | FFT-Based Deconvolution, Cepstrum And Homomorphic Methods | 913 | 928 | 15 |
| P04.C08 | Inverse Of Long, Noisy Or Sampled Data And Truncation Estimates | 928 | 942 | 14 |
| P04.C09 | Asymptotics, Singularity Analysis And Tail Laws | 942 | 955 | 13 |
| P04.C10 | Validated Numerics, Round-Trip Checks And Certification | 955 | 966 | 11 |
| P04.C11 | Standard Routines And Known Failure Cases (Inverse Z) | 966 | 978 | 12 |
| P04.C12 | Inverse Z Cross References And Sibling Catalog Pointers | 978 | 985 | 7 |
| P04.C13 | Further Inverse Z Methods For Special Structure And High Performance | 985 | 1002 | 17 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `inv-z-transforms.md`, 1102 lines, SHA-256 `f3669f893d7b123b5e3861e6b9912e7160d55e5862052904e9c543cc6b343506` |
| Table rows parsed | 627 |
| Rule lines parsed | 375 |
| **Leaves emitted below** | **1002** |
| Source pipe-lines accounted for | 655 = 627 rows + 375 rule rows + 3 header rows + 3 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1002 of 1002 |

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
| 20 | `d6d2ef3a` | `Row` | `1 / (1 - z**(-1)) = z / (z - 1) (\|z\| > 1)` | `u[n]` |
| 21 | `81c412b9` | `Row` | `1 / (1 - z**(-1)) (\|z\| < 1)` | `-u[-n - 1]` |
| 22 | `ca852dbd` | `Row` | `(1 - z**(-N)) / (1 - z**(-1))` | `u[n] - u[n - N] (rectangular pulse 0..N-1)` |
| 23 | `b34c0be0` | `Row` | `z**(-1) / (1 - z**(-1))**2 = z / (z - 1)**2 (\|z\| > 1)` | `n * u[n]` |
| 24 | `6bacd06f` | `Row` | `z*(z + 1) / (z - 1)**3 (\|z\| > 1)` | `n**2 * u[n]` |
| 25 | `a88657e7` | `Row` | `1 / (1 - a*z**(-1)) = z / (z - a) (\|z\| > \|a\|)` | `a**n * u[n]` |
| 26 | `cf0faedc` | `Row` | `1 / (1 - a*z**(-1)) (\|z\| < \|a\|)` | `-a**n * u[-n - 1]` |
| 27 | `5be089eb` | `Row` | `a*z**(-1) / (1 - a*z**(-1))**2 = a*z / (z - a)**2 (\|z\| > \|a\|)` | `n * a**n * u[n]` |
| 28 | `5655df2d` | `Row` | `1 / (1 - a*z**(-1))**k (\|z\| > \|a\|)` | `C(n + k - 1, k - 1) * a**n * u[n]` |
| 29 | `eb6b675b` | `Row` | `(1 - a**2) / ((1 - a*z**(-1))*(1 - a*z)) (\|a\| < \|z\| < 1/\|a\|)` | `a**\|n\|` |
| | | | **Exponentials, logarithms, and trig** | |
| 30 | `372ef6a0` | `Row` | `e**(a / z) (\|z\| > 0)` | `a**n / n! * u[n]` |
| 31 | `a7cf8fb6` | `Row` | `-ln(1 - z**(-1)) = ln(z / (z - 1)) (\|z\| > 1)` | `1 / n * u[n - 1]` |
| 32 | `c795e97e` | `Row` | `ln(z / (z - a)) (\|z\| > \|a\|)` | `a**n / n * u[n - 1]` |
| 33 | `efed8a79` | `Row` | `(1 - cos(w0)*z**(-1)) / (1 - 2*cos(w0)*z**(-1) + z**(-2)) (\|z\| > 1)` | `cos(w0*n) * u[n]` |
| 34 | `da1daa81` | `Row` | `sin(w0)*z**(-1) / (1 - 2*cos(w0)*z**(-1) + z**(-2)) (\|z\| > 1)` | `sin(w0*n) * u[n]` |
| 35 | `3edfe140` | `Row` | `(1 - r*cos(w0)*z**(-1)) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)) (\|z\| > \|r\|)` | `r**n * cos(w0*n) * u[n]` |
| 36 | `4aa76778` | `Row` | `r*sin(w0)*z**(-1) / (1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)) (\|z\| > \|r\|)` | `r**n * sin(w0*n) * u[n]` |
| | | | **Matrix, Generating Function, and Special Sequences** | |
| 37 | `ed1e8908` | `Row` | `z * (z*I - A)**(-1) (\|z\| > rho(A))` | `A**n * u[n] (matrix power)` |
| 38 | `8a74ed3e` | `Row` | `C * (z*I - A)**(-1) * B + D` | `C * A**(n-1) * B * u[n - 1] + D * delta[n] (LTI impulse response)` |
| 39 | `f343e508` | `Row` | `z / (z**2 - z - 1) (\|z\| > phi)` | `F_n * u[n] (Fibonacci)` |
| 40 | `5427e137` | `Row` | `e**((a/2)*(z + 1/z)) (\|z\| > 0)` | `I_n(a) (Modified Bessel)` |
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


### Part P04 — FALLBACK AND APPROXIMATION METHODS: INVERSE Z TRANSFORM  (leaves 843..1001)


#### P04.C01 Inverse Z Fallback Diagnosis And Method Selection (checked items marked checked, others are standard results)  (leaves 843..848, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 843 | `92d5c986` | `Rule` | `Inverse Z fallback ladder: Use when x[n] = (1/(2 pi j)) closed integral of X(z) z^(n-1) dz has no table row and partial fractions are unavailable or ill-conditioned. 1 X rational with well-separated simple poles` | `residues. 2 X rational with clustered or repeated poles, or high degree -> state-space or companion-matrix powers, never explicit residues. 3 only the first N samples wanted -> power-series long division or the recurrence. 4 X known only through values (numerical, noisy, irrational) -> Cauchy contour inversion by FFT on a circle of radius r in the ROC. 5 far-tail n large -> singularity analysis (Darboux, Flajolet-Odlyzko, saddle point). 6 X given by data samples of x already -> deconvolution, cepstrum, Wiener-Hopf factors. 7 certified result -> interval arithmetic on the contour sum or exact rational recursion.` |
| 844 | `8d3a380e` | `Rule` | `Inverse Z decision features` | `rational or not, degree and clustering of poles (minimum separation delta, maximum multiplicity m), distance of the nearest singularity to the unit circle, causal versus two-sided ROC, number of samples wanted N, dynamic range of x[n] over the range, noise in X, and whether the answer is wanted as values, a closed form or an asymptotic law.` |
| 845 | `4f131192` | `Rule` | `Cost model for inverse Z` | `one length-M FFT on a circle costs O(M log M) and returns M coefficients; long division costs O(N p) for a degree-p denominator and N outputs; state-space powers cost O(N n^2) by recursion or O(n^3 + N n^2) with a stored decomposition; Ho-Kalman costs O(L^2 K) for an SVD of an L by K Hankel matrix; residue methods cost O(p^2) to O(p^3) for root finding plus O(N p) for evaluation.` |
| 846 | `7982144a` | `Rule` | `Closed-form-failure signs for inverse Z` | `nonrational X (square roots, logs, fractional powers of 1/z), repeated poles of multiplicity above 4 in double precision, poles within 1e-4 of each other, residue sizes differing by more than 1e8 across poles, denominators of degree above 20 in monomial basis, and X known only on a grid.` |
| 847 | `263d00e0` | `Rule` | `Two-method check for inverse Z` | `compute x[0..N-1] by the FFT-circle method with two radii r_1,r_2 or two sizes M and 2M and by the recurrence; accept when the agreement is within tolerance for n up to the largest index required; the forward Z transform of the result (round-trip) must match X at three test points in the ROC.` |
| 848 | `ca5393a4` | `Rule` | `Precision law summary for inverse Z` | `the FFT-circle error is about u r^(-n) max\|X\| \|ROC-amplification\| plus the aliasing r^(-M) x[n+M]; the recurrence error grows like \|max pole\|^n relative growth of rounding perturbations when the pole outside the ROC side dominates; state-space powers lose cond(V) digits for eigenvector matrix V.` |


#### P04.C02 Power-Series Long Division And Recurrence Inversion  (leaves 849..862, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 849 | `10d3d6e3` | `Rule` | `Long division of N(w)/D(w), w=1/z, D(0)=1` | `x[n] = b[n] - sum over m=1 to p of d[m] x[n-m], with b[n]=0 for n>deg N and x[n]=0 for n<0; cost O(N p) flops for N outputs; exact in integer or rational arithmetic when coefficients are integers (D(0)=1 keeps the divisions out); verifies a closed-form residue result at the first terms.` |
| 850 | `af3873bd` | `Rule` | `Forward recursion stability` | `errors of the recurrence evolve with the characteristic roots of D, so the numerical error grows like rho_max^n/\|x[n]\| relative, where rho_max is the largest root modulus; stable when the true x[n] is dominated by the same root (causal ROC outside the largest pole), unstable when the sequence is a subdominant solution; checked: x[n+1]=2.5x[n]-x[n-1] started from x=1, 0.5 (true 0.5^n) with 1e-12 perturbation gives 1.47 at n=40.` |
| 851 | `868ba028` | `Rule` | `Backward recursion for anticausal sequences` | `if the ROC is inside the smallest pole, run the recurrence in decreasing n from the high-order coefficients; error amplifies with the smallest root modulus in reverse, so the direction must match the ROC.` |
| 852 | `4f14c8df` | `Rule` | `Miller backward recurrence for the minimal solution` | `to compute a subdominant sequence start from far index with arbitrary values and recur backward, then normalise by a known value (the ratio of the minimal to the dominant solution decays like (rho_min/rho_max)^n); error at index n is about (rho_min/rho_max)^(N-n) of the starting error, so N-n of 40 gives full double precision for ratio 0.3; standard for Bessel-type recurrences and rational x[n] with two real poles.` |
| 853 | `ee007cd2` | `Rule` | `Olver's algorithm for inhomogeneous recurrences` | `solve the tridiagonal-like boundary value problem in a window with end conditions at index N and a normalisation, using Gaussian elimination in O(N) with a stopping rule that tracks the pivot growth; stable for minimal solutions where forward recursion fails.` |
| 854 | `93f5d028` | `Rule` | `Recurrence from holonomic (D-finite) generating function` | `if X satisfies a linear ODE with polynomial coefficients in z, the coefficients satisfy a P-recursive recurrence with polynomial coefficients in n of order equal to the ODE degree; evaluate x[n] in O(N) operations over the integers or rationals; or by binary splitting in O(M(N) log N) bit operations for huge n (M the multiplication cost).` |
| 855 | `f66b8af4` | `Rule` | `Binary splitting for the n-th coefficient of a P-recursive sequence` | `write x[n] as an entry of a product of N polynomial matrices and multiply in a balanced tree; cost O(M(n log n) log n) bit operations versus O(n^2 log n) for the sequential form; used when n exceeds 1e4 and exact digits are wanted.` |
| 856 | `65ee959b` | `Rule` | `Newton iteration for power-series inverse and exponential` | `1/D(w) mod w^N by the iteration g <- g(2 - D g) doubling the number of correct terms each step, cost O(M(N)) total with fast multiplication; exp and log of series by the same scheme; gives x[n] for a rational X with huge N without sequential recursion.` |
| 857 | `d89dd2ca` | `Rule` | `Fast series division by FFT multiplication` | `for N above about 1000 the division N(w)/D(w) of truncated series is done by Newton inversion and FFT multiplication with cost O(N log N); the rounding error is the FFT error O(u log N) times max\|x\| and is not safe when coefficients span more than 1e8 in magnitude (use number-theoretic transforms with exact integers).` |
| 858 | `2a6364ee` | `Rule` | `Number-theoretic transform exact division` | `for integer coefficients below a bound B the result mod a prime P>2B*N is exact; chinese remainder with several primes gives exact big results; cost O(N log N) per prime.` |
| 859 | `31dab2c0` | `Rule` | `Linear recurrence jump by polynomial arithmetic (Fiduccia)` | `x[n] equals the linear combination of x[0..p-1] with the coefficients of w^n mod the characteristic polynomial; computed by repeated squaring modulo D, cost O(M(p) log n); gives a single far coefficient without computing the earlier ones.` |
| 860 | `db1b9381` | `Rule` | `Kitamasa and Bostan-Mori algorithm` | `x[n] = [w^n] N(w)/D(w) obtained by the recursion N(w)D(-w) over D(w)D(-w) halving the index at each step; cost O(M(p) log n) and constant memory O(p); handles n up to 1e18 modulo a prime.` |
| 861 | `ae18b319` | `Rule` | `Matrix-power evaluation of recurrence` | `x[n] = c^T A^n b with companion A; repeated squaring costs O(p^3 log n) for a dense A, O(p^2 log n) with a companion exploiting structure; floating-point rounding errors grow like cond of the power map, so use exact arithmetic when n is large.` |
| 862 | `7fa828e5` | `Rule` | `Truncation of the long division tail` | `for a rational X with pole radius rho the remainder after N terms of the series decays like rho^N; choose N to reach tolerance eps as N = ceil(ln(eps/C)/ln(rho)); for rho 0.99 and eps 1e-10 this is 2300 samples.` |


#### P04.C03 Numerical Contour Inversion On Circles With FFT  (leaves 863..876, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 863 | `56f74d6f` | `Rule` | `Cauchy circle inversion` | `x[n] = r^(-n)(1/M) sum over k=0 to M-1 of X(r e^(2 pi j k/M)) e^(2 pi j k n/M) is the M-point inverse DFT of the samples on \|z\|=r; exact up to aliasing x_hat[n] = sum over integers m of x[n+mM] r^(-mM) r^(0); cost O(M log M) per circle.` |
| 864 | `0a47125c` | `Rule` | `Aliasing error law of the circle method` | `for causal x with \|x[n]\| <= C rho^n, the error at index n<M is about x[n+M] r^(-M) of order C (rho/r)^M rho^n; requires r>rho; checked: X=1/((1-0.5/z)(1-0.9/z)), n=5: M=16, r=1 error 0.302 versus leading alias 0.246; M=32 error 0.0472 versus 0.0456; M=16, r=1.2 error 0.01345 versus 0.01332.` |
| 865 | `4db87a75` | `Rule` | `Choice of radius` | `total error budget is aliasing (rho/r)^M plus roundoff amplification u r^(-n); with target eps for all n<N set r = rho eps^(-1/M) so that (rho/r)^M = eps, valid when u r^(-N) stays below eps; for r=1 and rho=0.9 this needs M >= ln(1/eps)/ln(1/0.9), about 87 for eps 1e-4.` |
| 866 | `12a5ec12` | `Rule` | `Roundoff amplification` | `the error in x[n] from rounding of X samples is about u max\|X\| r^(-n) times (log M factor); relative error grows like r^(-n) when r<1 (small radius) and shrinks for r>1; choose r>=1 when the ROC permits, otherwise accept the loss of n log10(1/r) digits and compensate by extended precision.` |
| 867 | `211ec102` | `Rule` | `Contour radius near a pole` | `when the nearest pole has modulus rho close to the circle, the samples of X vary like 1/(r-rho) and the trapezoid error is only (rho/r)^M; M must satisfy M >= ln(1/eps)/(1-rho/r) approximately, so a pole at relative gap 0.01 and eps 1e-8 needs M about 1840 (checked arithmetic: 18.4/0.01).` |
| 868 | `af3f0632` | `Rule` | `Two-radius error estimator` | `compute x_hat from circles r_1 and r_2 both in the ROC; the difference at index n is about x[n+M](r_1^(-M) - r_2^(-M)) and serves as a computable aliasing bound without knowing x[n+M]; cost doubles.` |
| 869 | `fd40c27b` | `Rule` | `Richardson on M for aliasing` | `x_hat_M[n] - x_hat_(2M)[n] approximates the alias x[n+M] r^(-M); subtract to obtain the next-order accuracy, since the alias of the 2M version is the next term; cost 1.5 times.` |
| 870 | `acd56dc5` | `Rule` | `Contour inversion for two-sided sequences` | `the same sum on \|z\|=r gives x[n] for -M/2<n<M/2 with alias from both sides; the radius must lie in the annulus; the error is the largest of the two alias tails (rho_+/r)^(M/2) and (r/rho_-)^(M/2).` |
| 871 | `4d646150` | `Rule` | `Complex-conjugate symmetry saving` | `for real x the samples at r e^(-j w) are conjugates, so only M/2+1 evaluations of X are needed and a real-input FFT of half cost computes x; cost saving factor 2.` |
| 872 | `6d90f384` | `Rule` | `Trapezoidal rule exponential convergence` | `for X analytic in an annulus rho<\|z\|<R the circle trapezoid with M points has relative error O((r_1/r_2)^M) in the annulus, which is geometrically convergent and spectral; the saturation level is the roundoff floor u max\|X\|/\|x[n]\| and cannot be improved by increasing M.` |
| 873 | `2361452f` | `Rule` | `Adaptive circle radius for each index n` | `choose r_n minimising r^(-n) max over \|z\|=r of \|X\|, the saddle radius where r d/dr ln M(r) = n, with M(r) the maximum modulus estimated from the circle samples; gives relative error O(u) uniformly in n and avoids amplification; cost one circle per index range.` |
| 874 | `3d95cafb` | `Rule` | `Cauchy estimate for coefficients at large n` | `\|x[n]\| <= r^(-n) max over the circle of \|X\|; the sharpest bound over r is attained at the saddle r_n where r d/dr ln M(r) = n; use this as an a priori bound for sizing the dynamic range before inverting.` |
| 875 | `2b0e055b` | `Rule` | `Numerical Laurent expansion about an essential or branch singularity` | `for X with a branch cut inside the unit disc choose r larger than the singularities; coefficients are then exact up to aliasing; for singularities at radius larger than r they appear in the anticausal part and the result is the Laurent series of the other annulus.` |
| 876 | `51f34817` | `Rule` | `Talbot-type contour for the Z side` | `when X has branch cuts across the unit circle deform the contour by the Laplace Talbot map mapped through z = e^(sT); convergence is about 1.3 digits per node as in the Laplace Talbot method (see the Laplace inverse fallback part); not checked for Z.` |


#### P04.C04 Lanczos, Abate-Whitt And Weeks Analogues For Z  (leaves 877..886, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 877 | `e61ad26c` | `Rule` | `Lanczos or Fourier-series method for the Z side` | `since z = e^(sT) maps the Laplace Bromwich strip to circles, the Abate-Whitt Fourier series method (trapezoid on the Bromwich line, Euler summation of the alternating tail) becomes the circle trapezoid above; the Euler acceleration step corresponds to summing aliased terms with an alternating sign and halves the error per extra term.` |
| 878 | `f2016870` | `Rule` | `Euler summation of the alias series` | `alias terms x[n+mM] r^(-mM) alternate in sign if the circle is replaced by shifting the sampling grid by half a sample (points r e^(2 pi j (k+1/2)/M)) which yields (-1)^m factors; using the binomial Euler average of the first K partial sums accelerates the alias bound from (rho/r)^M to about 2^(-K) times the first term (standard Abate-Whitt device, unchecked for Z).` |
| 879 | `de644a79` | `Rule` | `Weeks-type expansion in Laguerre functions` | `expand x[n] = sum over k of a_k l_k[n] in the discrete Laguerre basis with parameter a and get a_k by FFT of X on the circle through the all-pass map; convergence geometric with rate set by the distance of the nearest singularity in the mapped plane; cost O(M log M); the parameter a is chosen by Weideman's rule to balance truncation and roundoff.` |
| 880 | `44aef349` | `Rule` | `Generalised Laguerre to Z by bilinear map` | `the substitution z = (1+s)/(1-s) turns the unit disc into the left half plane so that the Laplace Weeks method applies; sensitivity of the Weeks coefficients is at the roundoff u times the integrand peak; method fails for sequences with sinusoidal components near the unit circle because the Laguerre expansion converges algebraically.` |
| 881 | `195ec890` | `Rule` | `Pade acceleration of the alias sum` | `treat the sequence of circle-inversion estimates for different M as a sequence and apply the epsilon algorithm; the error contracts for analytic X; practical gain of 3 to 6 digits for r close to rho.` |
| 882 | `0e88a30c` | `Rule` | `Talbot, Stehfest and Gaver analogues are Laplace methods` | `the Gaver-Stehfest value needs about 2.2 M digits of working precision for M terms and is for Laplace only; for sequences the analogue is the exact FFT method because the Z contour is compact: no counterpart of Stehfest is needed; failure note only.` |
| 883 | `ca04aa72` | `Rule` | `Hankel contour for the exponential tail of sequences` | `for x[n] decaying like n^(-a) rho^n the loop integral around the branch cut returns the algebraic prefactor; implemented with Gauss-Laguerre quadrature of the discontinuity across the cut; the error is exponentially small in the number of nodes for analytic cut data (see the singularity analysis part).` |
| 884 | `7946d006` | `Rule` | `Inverse Z from samples of X with random locations` | `when X is only known at scattered points inside the ROC, fit Laurent coefficients by least squares on the monomial basis or by a rational fit (AAA) and then invert the rational surrogate; ill conditioned for non-circular sampling, use a Faber or Chebyshev basis on the sampling region.` |
| 885 | `69a4688f` | `Rule` | `Inverse by regularised Fourier on a noisy circle` | `noise epsilon in X gives noise epsilon r^(-n) in x[n]; Tikhonov truncation of the FFT index (cut the highest frequencies in x) or low-pass in n restores stability; trade bias h^2 for variance epsilon^2 r^(-2n)/M.` |
| 886 | `1e1eeaa0` | `Rule` | `Bromwich-like contour for the Z domain` | `for functions with branch cuts on the negative real axis use the circle of radius larger than the cut endpoint and add the cut integral separately; numerically separates the oscillatory term and the monotone term and removes the dominant error.` |


#### P04.C05 Partial Fractions With Clustered Poles And Their Alternatives  (leaves 887..900, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 887 | `8e4166b9` | `Rule` | `Residue conditioning` | `for simple poles p_i the residue is N(p_i)/D'(p_i) with D'(p_i)=product over j not i of (p_i-p_j); condition number of the residue scales like 1/min separation to the power (cluster size - 1); with 6 poles within 1e-2 the residue amplitude is about 1e10 and cancellations lose 10 digits.` |
| 888 | `f60686fb` | `Rule` | `Repeated-pole formulas` | `a pole of multiplicity m yields terms binomial(n+k,k) p^n with coefficients from derivatives of order up to m-1; the derivative evaluation is unstable for m>4 in double precision (numerical differentiation of a high-order quotient); use exact arithmetic or the state-space route.` |
| 889 | `89ba51e6` | `Rule` | `Splitting into clusters` | `group poles into clusters of radius below delta, compute the cluster as a lumped block with the matrix function f(A_c)=A_c^n of the small block; error O(delta^m) removed by evaluating the block Jordan or Schur form; cost O(sum m_c^3).` |
| 890 | `b38d2312` | `Rule` | `Companion-matrix power` | `x[n] = c^T C^n e_1 with the companion C of the denominator; stable only for normal-like C; the companion matrix is highly non-normal and sensitive (pseudospectrum large), so forward errors grow like kappa(V) rho^n for the eigenvector matrix V; fine for small n or when pole separation is large.` |
| 891 | `e99f2bae` | `Rule` | `Schur-form matrix function` | `compute the Schur form A = Q T Q^* with a reordering into clusters (Bartels-Stewart, Parlett recurrence with block Sylvester solves) and evaluate A^n by the Schur-Parlett algorithm; backward stable for blocked clusters of controlled size; cost O(n^3) once, O(n^2) per power.` |
| 892 | `10cfacd0` | `Rule` | `Krylov evaluation of A^n b` | `Arnoldi or Lanczos with m steps gives A^n b ~ V_m (H_m)^n e_1 \|\|b\|\|; the error is bounded by the best polynomial approximation of t^n on the spectrum of A, geometric with rate set by the numerical range; cost O(m nnz(A) + m^2 n) for sparse A of size n; useful when A is large and sparse or the transfer function comes from a network.` |
| 893 | `a4016d42` | `Rule` | `Chebyshev polynomial evaluation of the n-th power` | `when the spectrum of A lies in [a,b] (real) use A^n = sum of the Chebyshev expansion of t^n, which converges in about sqrt(n) terms by the nature of the Chebyshev series of t^n (n-th power approximation error geometric after m>sqrt(n)); matrix-vector cost O(sqrt(n) nnz).` |
| 894 | `acdee290` | `Rule` | `Contour integral matrix function` | `A^n b = (1/(2 pi j)) closed integral of z^n (zI-A)^(-1) b dz on a circle of radius r around the spectrum by trapezoid with M points, one sparse solve per point; error geometric in M; parallel in M; this is the circle method in state-space form and avoids eigenvalues entirely (see Contour methods for matrix functions in the matrix catalog).` |
| 895 | `5d13e238` | `Rule` | `Rational Krylov for A^n` | `use shift and invert (A - sigma I)^(-1) with poles distributed in the complement of the spectrum; convergence rate set by the logarithmic capacity of the spectrum and poles (Zolotarev numbers), much faster than polynomial Krylov for clustered spectrum; cost one sparse factorisation per shift.` |
| 896 | `366bcb0e` | `Rule` | `Explicit partial fractions via the Lagrange-Hermite formula` | `x[n] = sum over poles of the polynomial in n times p^n; for distinct poles the unique stable evaluation uses barycentric weights computed through log-sum-exp to avoid overflow (weights w_i = 1/prod (p_i-p_j) computed in the log domain); useful when p up to 100 and separation exceeds 1e-2.` |
| 897 | `9895c962` | `Rule` | `Stable computation of x[n] for complex conjugate pairs` | `use the real second-order form 2 \|c\| rho^n cos(n theta + phi) with c = residue; avoid separate complex conjugate evaluations; saves a factor 2 and keeps x real exactly.` |
| 898 | `d0c93532` | `Rule` | `Alternatives to rooting for the denominator` | `the Schur or lattice parametrisation of D by reflection coefficients is perfectly conditioned (\|k\|<1); the recursion for x[n] in the lattice form avoids root finding; failure when poles are cluster-near the unit circle (k near 1).` |
| 899 | `4522ffae` | `Rule` | `Aberth-Ehrlich and MPSolve polynomial rooting as the explicit residue prerequisite` | `cubic convergence per root with a posteriori inclusion discs (Gerschgorin type), cost O(p^2) per sweep and O(p) sweeps; certified inclusion radii give the residue error bound \|r_i\| <= \|N\|/(prod \|p_i-p_j\|) times radius ratio; use when explicit poles are needed to 1e-12 for clustered cases.` |
| 900 | `861721c3` | `Rule` | `Diagnosis by pseudospectral radius` | `if the eps pseudospectral radius with eps=u \|\|D\|\| exceeds the unit circle, the roots computed in double precision cannot certify causality or stability; the residue-based inverse is then unreliable and only matrix-power or exact arithmetic results should be trusted.` |


#### P04.C06 Rational Reduction, Pade And State-Space Realisation Before Inversion  (leaves 901..912, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 901 | `27dbf96f` | `Rule` | `Pade reduction of X(w)` | `replace X by its [L/M] approximant with L+M+1 matched coefficients; the first L+M+1 values of x are reproduced exactly and later ones by the model; cost O(M^2) by Levinson; error in x[n] after the matched range is governed by the next Pade residual; fails with Froissart doublets in noise (see the Z part).` |
| 902 | `59fb0f20` | `Rule` | `Ho-Kalman realisation from impulse response data` | `from the Hankel matrix H with entries x[i+j+1] of size L by K compute the SVD H = U S V^T and truncate to rank n; then A = S_n^(-1/2) U_n^T H_shift V_n S_n^(-1/2) with H_shift the Hankel matrix of x[i+j+2], B the first columns of S_n^(1/2) V_n^T and C the first rows of U_n S_n^(1/2); recovers an order-n realisation exactly for noiseless rank-n data; cost O(L K min(L,K)).` |
| 903 | `620de8c9` | `Rule` | `Eigensystem Realisation Algorithm (ERA, Juang-Pappa)` | `the Ho-Kalman algorithm with the SVD truncation for noisy data and with the choice of L and K about N/2; error in the poles is O(noise/sigma_n) times condition number of the realisation; diagnostics are the Hankel singular values and the residual of the reconstructed impulse response.` |
| 904 | `f8c16a95` | `Rule` | `Silverman realisation` | `for a rank-factorised Hankel matrix via row-reduction and permutation to find the minimal order realisation from exact data, cost O(n^3) but numerically fragile with noise; prefer SVD forms for numerical data.` |
| 905 | `3652321d` | `Rule` | `Balanced truncation after realisation` | `compute the controllability and observability Gramians by Stein equations A P A^T - P + B B^T=0, then balance and truncate; Hankel singular values sigma_i give an a priori H-infinity error bound 2 sum_(k>r) sigma_k; cost O(n^3); needed to reduce a high-order realisation before computing the impulse response by matrix powers.` |
| 906 | `5efb1736` | `Rule` | `Impulse response from state space` | `x[n] = C A^(n-1) B for n>=1 and D for n=0; recursion s_(k+1)=A s_k costs n^2 per step (or n for banded and diagonal blocks); for a diagonalised system x[n] = sum c_i v_i^T b p_i^n costs n per sample; use the block diagonal Schur (real) form for stability and cost 2n per step.` |
| 907 | `8c293c7d` | `Rule` | `Doubling and squaring for far indices` | `compute A^(2^k) by repeated squaring and apply to the state vector; cost O(n^3 log n) for index n, with growth of rounding error like log n u kappa; apply when n above 1e5 for a stable A; for A with spectral radius near 1 prefer exact arithmetic or extended precision.` |
| 908 | `4483c9f4` | `Rule` | `Subspace identification (N4SID, MOESP)` | `estimate realisation directly from input-output data through the projection of block Hankel matrices; each SVD costs O(L^2 N); results are consistent under white noise; failure when the excitation is not persistently exciting of sufficient order.` |
| 909 | `43a8eed1` | `Rule` | `Matrix-valued X(z)` | `Ho-Kalman works for MIMO with block Hankel matrices; the minimal order is the McMillan degree; cost O(mL pK min(mL,pK)) for m inputs and p outputs.` |
| 910 | `fc70b8e9` | `Rule` | `Minimum-phase and all-pass factorisation before inversion` | `if X = X_min X_ap the inverse transform is the convolution of the two component sequences; the all-pass part has unit modulus on the unit circle and acts as a pure delay-dispersion; the min-phase factor from the cepstrum.` |
| 911 | `1cac2a9b` | `Rule` | `Truncation to FIR by Hankel-norm optimality` | `the best FIR of order N for an IIR x[n] in the l2 sense is the truncation itself; for the best H-infinity FIR approximation solve a Nehari problem (cost O(n^3)) for the error equal to the Hankel singular value of the tail.` |
| 912 | `bf85cf08` | `Rule` | `Conversion of a rational X(z) to a sum of exponentials with accuracy control` | `if a pole is clustered with a zero the residue is small and the term can be dropped with error \|r_i\| \|p_i\|^n/(1-\|p_i\|); drop a pole-zero pair when \|p_i - z_j\| < 1e-8 times the pole scale.` |


#### P04.C07 FFT-Based Deconvolution, Cepstrum And Homomorphic Methods  (leaves 913..927, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 913 | `4ace7913` | `Rule` | `Frequency-domain deconvolution` | `for y = h * x recover x = IFFT(FFT(y)/FFT(h)) with M>=len(y); noise blowup where \|H(e^jw)\| is small; Wiener regularisation X_hat = conj(H) Y/(\|H\|^2 + lambda) with lambda = noise-to-signal ratio, bias-variance trade-off; cost O(M log M); circular wrap-around is the aliasing error and is removed by padding to len(x)+len(h)-1.` |
| 914 | `6b49bf97` | `Rule` | `Inverse of a causal minimum-phase filter by recursion` | `1/H(z) is causal and stable iff H is minimum phase; the inverse coefficients follow from the recursion g[0]=1/h[0], g[n] = -(1/h[0]) sum over m=1 to n of h[m] g[n-m]; cost O(N p); fails (growing g) when H has a zero outside the unit circle.` |
| 915 | `06ffba49` | `Rule` | `Inverse of a non-minimum-phase filter` | `split into minimum phase and maximum-phase factors; the minimum-phase part is inverted causally, the maximum-phase part anticausally (stable noncausal inverse); realised by a finite delay D and FIR truncation with error geometric in D, rate max(\|zeros inside\|,1/\|zeros outside\|)^D.` |
| 916 | `1e092922` | `Rule` | `Complex cepstrum` | `c[n] = IFFT(log X(e^jw)) with log = ln\|X\| + j arg, arg unwrapped; the sequence x is recovered by x = IFFT(exp(FFT(c))); aliasing error from the finite FFT is the cepstral tail beyond M/2, which decays like pole and zero radii^n/n.` |
| 917 | `164684c9` | `Rule` | `Phase unwrapping failure modes` | `the unwrapped phase is wrong when the phase step between samples exceeds pi (zeros near the unit circle, sharp transitions); the symptom is a spurious linear-phase term that must be removed by estimating the delay n_0 = -arg X(e^(j pi))/pi; improve by an adaptive unwrapper (Tribolet) with step halving until the increment is below pi, cost growing with the density of zeros near the circle.` |
| 918 | `f66712ae` | `Rule` | `Zeros on the unit circle` | `log\|X\| diverges and the cepstrum is undefined; the cure is the exponential weighting x[n] r^n (shifting the zero off the circle) with r=0.995 to 0.9999, error amplification r^(-n) in the inverse; the practical cepstral deconvolution uses r close to 1 and a delay estimate.` |
| 919 | `83c82faf` | `Rule` | `Real cepstrum minimum-phase construction` | `c_hat[n] = c[n] for n=0, 2c[n] for 0<n<M/2, 0 for n>M/2, then H_min = exp(FFT(c_hat)); the magnitude is exactly \|X\|, the phase is the minimum phase one; aliasing error r^(-M) as stated; cost 4 FFTs.` |
| 920 | `48ce4080` | `Rule` | `Homomorphic deconvolution of convolution of two signals` | `cepstrum of the product is the sum of the cepstra, so separation by liftering (a window in the quefrency domain) removes one factor; success when the two cepstra have disjoint support in quefrency (for example the vocal tract versus the pitch pulses).` |
| 921 | `b3ac6572` | `Rule` | `Blind deconvolution by cepstral zero-padding` | `use the fact that the complex cepstrum of a short FIR h has a decay 1/n, hence is separable from long signals; error of the separation proportional to the overlap of supports.` |
| 922 | `db05a5d7` | `Rule` | `Deconvolution by Toeplitz solve` | `the convolution matrix is Toeplitz and the problem T x = y solved by Levinson (O(N^2)) or by the preconditioned conjugate gradient with circulant preconditioner (O(N log N) per iteration, rapid convergence for smooth symbols); the condition number of T is bounded by max\|H\|/min\|H\| of the symbol.` |
| 923 | `9754b7bd` | `Rule` | `Tikhonov and truncated SVD regularisation of inverse convolution` | `x_lambda = (T^T T + lambda I)^(-1) T^T y, bias grows with lambda and variance is noise^2 times the sum of sigma_k^2/(sigma_k^2+lambda)^2; choose lambda by the discrepancy principle, the L-curve or generalised cross-validation; cost one FFT in the circulant case.` |
| 924 | `c19b27e4` | `Rule` | `Sparse deconvolution (L1, matching pursuit, iterative shrinkage)` | `minimise \|\|y - h*x\|\|^2 + lambda \|\|x\|\|_1 by ISTA with step 1/L and L = max\|H\|^2 (convergence rate O(1/k)), FISTA accelerates to O(1/k^2); each iteration costs two FFTs; recovers spikes when the support separation exceeds the Rayleigh limit and the relative noise is small (spike-train recovery guarantee of Candes-Fernandez-Granda, minimum separation 2/N, standard, unchecked here).` |
| 925 | `ebcc2cc9` | `Rule` | `Prony-based inverse for spike trains` | `recover x[n] = sum c_k delta[n - n_k] from 2K Fourier samples by annihilating filters (Prony); exact in the noiseless case with cost O(K^3); condition improves with the separation in the exponent; noise breaks the method when the separation is below 1/N.` |
| 926 | `ff24df86` | `Rule` | `Wiener-Hopf deconvolution with causality constraint` | `the optimal causal filter has the transfer function [S_xy/G_-]_+ /G_+ where G_+ is the spectral factor of the observations; cost O(N log N) with cepstral factors; error equals the integral of the strictly anticausal part, unreducible.` |
| 927 | `bbfd786b` | `Rule` | `Homomorphic phase recovery for min-phase check` | `test whether the signal is minimum phase by the identity c[n]=0 for n<0 up to tolerance of the complex cepstrum; an alternative numeric test is the Hilbert relation between log\|X\| and arg X (both computed by FFT) with the aliasing floor given above.` |


#### P04.C08 Inverse Of Long, Noisy Or Sampled Data And Truncation Estimates  (leaves 928..941, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 928 | `2e5a2cbb` | `Rule` | `Noise amplification law` | `if the samples of X on \|z\|=r contain independent noise of standard deviation s, the coefficient x[n] has noise s r^(-n)/sqrt(M) per index; the signal-to-noise ratio of x[n] drops like r^n \|x[n]\|/s, so small circles destroy the tail; use the larger radius allowed by the ROC to preserve SNR.` |
| 929 | `8d97accd` | `Rule` | `Data windowing for inverse of long sequences` | `a sequence longer than M is recovered in blocks using overlap-add of the circle method with block size M and overlap L (L>=filter memory); aliasing control is the same as above with the block length; cost O((N/(M-L)) M log M).` |
| 930 | `ecd2b357` | `Rule` | `Truncation tail estimate for inverse sums` | `the neglected part of the sum over n>=N of x[n] z^(-n) is bounded by \|x[N]\| \|z\|^(-N)/(1-rho/\|z\|) for geometric decay; compare the last few terms with the geometric extrapolation (ratio test) to certify the choice of N.` |
| 931 | `cde5988f` | `Rule` | `Tail extrapolation by an AR model` | `fit an AR model of order p to the last N/2 samples (Burg or covariance method) and extend the sequence; the error of the prediction grows like the largest root modulus; for decaying sequences it provides a stable extension and avoids the Gibbs ripple of truncation.` |
| 932 | `a310f7e2` | `Rule` | `Truncated-sequence spectrum correction` | `the Fourier transform of the truncated sequence is the true one convolved with the Dirichlet kernel; apply a window or extrapolate to reduce the leakage by the factors in the windowing entries of the Z part.` |
| 933 | `d6335bc1` | `Rule` | `Estimating the asymptotic tail from the first coefficients` | `fit a model x[n] ~ C n^(a) rho^n (1 + b/n) to the last few samples by least squares in log; parameters from the Domb-Sykes plot (see the Z part); error O(1/n^2) after the Richardson step; use when the sequence is known up to n=100 and values up to 1e4 are wanted.` |
| 934 | `2daca9eb` | `Rule` | `Generating function extrapolation by Pade-Hermite` | `use the first N terms to build a [N/2/N/2] approximant of X, then compute x[n] for n>N from its rational recurrence; the extrapolated terms are accurate when the singular structure is polar and have errors growing like the neglected branch cut mass.` |
| 935 | `68815133` | `Rule` | `Differential approximants for singular series` | `X satisfies a linear ODE with polynomial coefficients of order K and degree d fitted to N terms, giving a P-recursive recurrence for the later coefficients and the critical exponent at the nearest singularity; recovers algebraic singularities (Guttmann, standard in series analysis).` |
| 936 | `c8abe251` | `Rule` | `Noisy sparse sequences` | `if x has few nonzero elements (compressed sensing) with N below the Nyquist count, use L1 minimisation on the partial FFT data (restricted isometry property needs about s log(N/s) samples for s spikes), recovery stable with error O(noise) times a constant; failure when the support is not random or the noise is large.` |
| 937 | `137a9174` | `Rule` | `Low-rank recovery of Hankel structured sequences` | `a sequence of rank r (sum of r exponentials) can be recovered from O(r log^2 N) random samples by nuclear-norm minimisation on the Hankel matrix; solved by ADMM with an SVD per iteration; or by Cadzow alternating projections with cost O(N r L) per iteration; failure when poles are closer than 1/N.` |
| 938 | `de9084c4` | `Rule` | `Missing-data interpolation by Prony or Pade` | `given samples with gaps, fit the exponential model on contiguous segments (or by the matrix pencil with a gap-aware Hankel completion) then evaluate in the gaps; error proportional to noise times the model conditioning; fails when a gap exceeds the model memory p.` |
| 939 | `f8423caa` | `Rule` | `Kalman smoothing for streaming inverse Z` | `with a state-space model fit the sequence with a fixed-interval smoother; cost O(N n^3) in the generic form and O(N n^2) with sequential processing; the covariance output provides the uncertainty of every x[n].` |
| 940 | `9b3b580a` | `Rule` | `Inverse Z for probability generating functions` | `x[n] = Pr(N=n) is non-negative and sums to 1; use the circle method at r=1 (PGF analytic on the closed disc) with M=2^k >= max support; negativity of an inverted value below -u certifies numerical error; mass-preserving renormalisation sum x = X(1) = 1; cost O(M log M).` |
| 941 | `0dc4a4df` | `Rule` | `Probability tails by the saddle-point radius` | `choose the radius as the saddle of ln X(r) - n ln r (equal to the mean matched exponential tilting) to reduce the relative error of the tail probability; the tilted circle makes the integrand roughly constant in phase and gives about u relative accuracy uniformly (Daniels, Abate-Whitt, standard).` |


#### P04.C09 Asymptotics, Singularity Analysis And Tail Laws  (leaves 942..954, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 942 | `3bfc270f` | `Rule` | `Darboux method` | `if X(w) = (1-w/w_0)^(-a) g(w) with g analytic in a larger disc then x[n] ~ g(w_0) n^(a-1) w_0^(-n)/Gamma(a) (1+ O(1/n)); the same with several singularities on the radius of convergence adds sinusoidal oscillations of n; valid for a not a non-positive integer; see discrete limits-and-asymptotics.` |
| 943 | `4760e9ac` | `Rule` | `Flajolet-Odlyzko transfer theorem` | `for delta-domain analytic X with local expansion X ~ (1-w/w_0)^(-a) the coefficients satisfy x[n] ~ w_0^(-n) n^(a-1)/Gamma(a) with relative error O(1/n); applies to logarithmic factors with terms n^(a-1)(ln n)^b; failure when a Delta-domain does not exist (natural boundary).` |
| 944 | `b6bde726` | `Rule` | `Saddle point method for entire or fast-growing X` | `x[n] ~ X(r_n) r_n^(-n)/sqrt(2 pi b(r_n)) with r_n the root of r X'(r)/X(r)=n and b the second derivative of the log; error O(1/n) for admissible (Hayman) functions; fails when the saddle is not unique (multiple saddles on the circle give oscillations).` |
| 945 | `d12a7eec` | `Rule` | `Hayman admissibility` | `if X is of Hayman class the above expansions hold with relative error O(n^(-1/2)) in the Gaussian form; checked class includes exp, products and compositions; the diagnostic is the minimum of the modulus on the circle only at the real axis.` |
| 946 | `6fbc5086` | `Rule` | `Meinardus theorem for partitions-type X(w) = prod (1-w^k)^(-a_k)` | `asymptotics from the Dirichlet series of the exponents; the classical Hardy-Ramanujan p(n) ~ exp(pi sqrt(2n/3))/(4 n sqrt 3) follows (standard, unchecked).` |
| 947 | `df711f87` | `Rule` | `Circle method (Hardy-Littlewood-Ramanujan)` | `near-root-of-unity major arcs on \|z\|=r produce the main terms and the minor arcs bound the rest; used for coefficients of modular-type generating functions; gives the exact formula for partitions (Rademacher), with error that shrinks as O(n^(-1/4)) truncated after N terms; use when X is modular.` |
| 948 | `268ea5e1` | `Rule` | `Rational X asymptotics` | `x[n] = sum over dominant poles of polynomial times p^n; the error after keeping the K largest poles is O(\|p_(K+1)\|^n); the diagnosis of dominance ratio rho_2/rho_1 decides when the asymptotic is accurate: n>ln(1/eps)/ln(rho_1/rho_2).` |
| 949 | `c0b3be0d` | `Rule` | `Mellin-Perron and Mellin transform for sums over multiplicative structure` | `for sequences from Dirichlet generating functions use Perron's formula and a rectangle contour; error from the truncation of the height T is O(x ln x/T); standard in number-theoretic coefficient extraction.` |
| 950 | `f42baff7` | `Rule` | `Tauberian theorems` | `if x[n]>=0 and X(w) ~ (1-w)^(-a) as w approaches 1 from below then the partial sums behave like n^a/Gamma(a+1) (Hardy-Littlewood-Karamata); the conclusion is only about averages, not about x[n] itself unless the monotonicity condition holds.` |
| 951 | `922c0e94` | `Rule` | `Ratio and root diagnostics for the dominant singularity` | `when asymptotic estimates are used with numerical coefficients compare x[n+1]/x[n] with rho^(-1)(1+(a-1)/n); mismatch above 5 percent at n=100 signals the wrong exponent or a nearby second singularity.` |
| 952 | `6eca560a` | `Rule` | `Inverse Z of delayed and shifted data` | `x[n-d] is the same inverse with an index shift; fractional delay maps to sinc interpolation of the integer-delay sequence with error decaying like 1/n for the ideal sinc (use windowed sinc or Thiran allpass to limit the tail).` |
| 953 | `ea6d78ce` | `Rule` | `Matrix asymptotics` | `A^n ~ lambda^n (right eigenvector)(left eigenvector)^T/(left^T right) for a simple dominant eigenvalue; relative error O((\|lambda_2\|/\|lambda\|)^n) and a transient growth bounded by the Kreiss constant for non-normal A; Jordan blocks give polynomial prefactors n^(m-1) lambda^n/(m-1)!.` |
| 954 | `9ce14ab3` | `Rule` | `Warning on circular asymptotics` | `Darboux or Flajolet-Odlyzko estimates are in the exponent n, not uniform in x; checked numerically by comparison with the exact coefficient and the first correction O(1/n) before use.` |


#### P04.C10 Validated Numerics, Round-Trip Checks And Certification  (leaves 955..965, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 955 | `334d6f53` | `Rule` | `Round-trip check` | `the forward Z transform of the computed x[0..N-1] evaluated at three points \|z\|>rho must equal X(z) to within the tail bound plus the roundoff; a failure above 1e-8 relative localises a defective index range by comparing partial sums.` |
| 956 | `3ed5f4b3` | `Rule` | `Interval Cauchy contour` | `evaluating X on the contour with interval arithmetic and summing with the rigorous aliasing bound C (rho/r)^M yields a certified enclosure of x[n]; the cost is a factor 5 to 20 over floating point and the width of the enclosure is dominated by the dependency problem (use Taylor models for the sum).` |
| 957 | `a3d082e2` | `Rule` | `Arb ball arithmetic style rigour` | `x[n] by the balanced residue sum with mid-radius balls tracks error bounds automatically; the failure mode is overestimation in cancellation, controlled by raising the working precision by the log10 of the largest residue.` |
| 958 | `3e1a5f8a` | `Rule` | `Exact rational recursion` | `for integer polynomial N and D with D(0)=1 the coefficients x[n] are integers and the recurrence is exact; growth of the integer size is about n log2(rho) bits; check floating-point results against exact values at n=10, 100, 1000.` |
| 959 | `b7dce1f9` | `Rule` | `A posteriori residual for rational inverses` | `substitute x into D(w) X_hat(w) - N(w) and examine the coefficients to order N; the residual is zero to roundoff when the recursion is correct; the residual sequence is an exact backward error for the computed result.` |
| 960 | `e4d57a93` | `Rule` | `Backward error of the circle method` | `the computed x_hat is the exact inverse of a perturbed X with relative perturbation O(u log M); the forward error is cond times this where cond = r^(-n) max\|X\|/\|x[n]\| as given above; report both.` |
| 961 | `46148a44` | `Rule` | `Condition number of inversion at index n` | `kappa_n = max_(\|z\|=r) \|X\| r^(-n)/\|x[n]\|, minimised over r in the ROC (Cauchy bound); a value above 1/u means the entry cannot be computed to any digit with that radius; exploit the freedom of r or use extended precision.` |
| 962 | `7e935ccd` | `Rule` | `Comparison of two independent methods` | `circle FFT at r=rho(1+delta) versus the recurrence/Fiduccia power at the same index, agreement within tolerance at n=N/4, N/2, N and a randomly chosen index; disagreement indicates the wrong ROC (the recurrence assumes causality).` |
| 963 | `2c3fae76` | `Rule` | `Regression anchors` | `x[n] = (0.9^(n+1) - 0.5^(n+1))/0.4 for X = 1/((1-0.5/z)(1-0.9/z)) gives x[5] = (0.531441 - 0.015625)/0.4 = 1.28954, matching the recursion x[n] = 1.4 x[n-1] - 0.45 x[n-2] with x[0]=1, x[1]=1.4.` |
| 964 | `f1c2cc04` | `Rule` | `Stability anchors for recurrences` | `the recursion x[n]=1.4x[n-1]-0.45x[n-2] has characteristic roots 0.9 and 0.5 and is stable forward for the dominant solution; the same recursion run backward blows up at rate 1/0.5 per step for the minimal-solution content.` |
| 965 | `67eb4099` | `Rule` | `Unit tests for the contour method` | `use a pure delay X=z^(-k) (circle returns a one-hot x with error u), X=1/(1-a/z) (geometric, the alias law above), a two-sided annulus sequence, and a pole at 0.99 (checks that M must grow like 1/(1-rho)).` |


#### P04.C11 Standard Routines And Known Failure Cases (Inverse Z)  (leaves 966..977, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 966 | `95646bab` | `Rule` | `Routine - FFT circle inversion` | `sample X at M points of radius r, inverse FFT, scale by r^(-n); parameters M and r chosen from the aliasing and amplification laws above; error estimators the two-radius difference and Richardson on M; known failure when the ROC is unknown or when X has a pole on the circle.` |
| 967 | `f1a61954` | `Rule` | `Routine - polynomial long division with exact arithmetic` | `use for rational X with integer coefficients and moderate N; known failure when the number of digits grows beyond memory for N above 1e5.` |
| 968 | `b92a1154` | `Rule` | `Routine - state-space power with Schur form` | `use for high degree or clustered poles; backward stable; known failure when A has eigenvalues on the unit circle with Jordan blocks (polynomial growth, sensitivity to perturbation like eps^(1/m)).` |
| 969 | `1beb4e1c` | `Rule` | `Routine - residue method with certified roots` | `Aberth-Ehrlich (MPSolve) roots with inclusion discs then residues by the barycentric form; known failure for multiplicity above 4 in double precision.` |
| 970 | `0b31c9a7` | `Rule` | `Routine - cepstral deconvolution` | `log of FFT, unwrap, fold, exp; known failure with zeros on or very near the unit circle and with phase wrapping errors.` |
| 971 | `d3044b0c` | `Rule` | `Routine - Ho-Kalman or ERA realisation` | `SVD of the Hankel matrix; known failure when the Hankel singular value gap is smaller than the noise.` |
| 972 | `9b5b178c` | `Rule` | `Routine - Levinson-Durbin for AR extension` | `O(p^2); known failure when the autocorrelation matrix is nearly singular (poles on the circle).` |
| 973 | `43f2d96e` | `Rule` | `Counterexample - zero crossing of the unit circle` | `X = 1/(1 - z^(-1)) has a pole on the unit circle and no unit-circle inverse by FFT (aliasing does not decay, alias error r^(-M) with r=1 stays 1); the cure is r=1.01 and the removal of the geometric factor.` |
| 974 | `4767dc08` | `Rule` | `Counterexample - clustered poles` | `six poles within 1e-2 of 0.95 give residues of size 1e10 and a loss of 10 digits; the state-space Schur block form recovers 14 digits because it never forms residues.` |
| 975 | `b37cf789` | `Rule` | `Counterexample - non-minimum-phase deconvolution` | `the causal recursion for 1/H with a zero at 1.1 diverges as 1.1^n; the cure is the two-sided split with a truncated anticausal part.` |
| 976 | `63777689` | `Rule` | `Counterexample - wrong ROC` | `the same X=1/(1-0.9/z) inverts to 0.9^n u[n] for \|z\|>0.9 and to -0.9^n u[-n-1] for \|z\|<0.9; an FFT-circle with r=0.5 returns the second answer only if aliasing is accounted for as anticausal, otherwise the output is the causal one wrapped incorrectly; always attach the ROC.` |
| 977 | `d5887165` | `Rule` | `Counterexample - M too small for a pole near the circle` | `with rho=0.99, r=1, M=64 the aliasing 0.99^64=0.53 of the value; no useful digit; the law M ~ ln(1/eps)/(1-rho/r) needs M about 1840 for eps 1e-8.` |


#### P04.C12 Inverse Z Cross References And Sibling Catalog Pointers  (leaves 978..984, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 978 | `8080dc66` | `Rule` | `Z solution of recurrences` | `see the difference-equations catalog under adv-math-calc/discrete/calculus/difference-equations and the discrete-summation catalog for the exact solution of linear and P-recursive recurrences; this part only adds numerical fallbacks.` |
| 979 | `51157fd9` | `Rule` | `DFT, DTFT and FFT fallbacks` | `see the dtft-and-sampling, dft-transforms and fft-algorithms catalogs under adv-math-calc/discrete/transformations for aliasing, zero-padding and prime-length FFTs used by the circle method; not duplicated.` |
| 980 | `2c739a82` | `Rule` | `Laplace inverse fallbacks` | `see the Laplace inverse fallback part for Talbot, Weeks, de Hoog, Stehfest and the precision laws, of which the circle method above is the Z analogue.` |
| 981 | `9881ce8f` | `Rule` | `Forward Z fallbacks` | `see the Z fallback part (truncated evaluation, Prony, Steiglitz-McBride, Jury, chirp-z, quantisation) for the forward direction and stability tests.` |
| 982 | `871a2b86` | `Rule` | `Asymptotics of coefficients` | `Darboux, singularity analysis and saddle point are stated here at entry level; the full catalogue is the discrete limits-and-asymptotics catalog.` |
| 983 | `82ae77d0` | `Rule` | `Partial fractions and residues` | `the exact decomposition rules and the residue theorem are in the partial-fractions and residues fallback parts and catalogs; this part states only the clustered-pole and conditioning cases.` |
| 984 | `2c998673` | `Rule` | `Functional approximation` | `polynomial, rational and spline approximants are in the functional-approx catalog under adv-math-calc/math/functional-approx; entries here use them by name only.` |


#### P04.C13 Further Inverse Z Methods For Special Structure And High Performance  (leaves 985..1001, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 985 | `4c564f14` | `Rule` | `Toeplitz-plus-Hankel and circulant embedding` | `x[n] for a rational symbol with banded structure can be recovered by embedding in a circulant of size M>=N+p and solving by FFT; cost O(M log M); the error is the wrap-around of the impulse response tail, geometric in M with the pole radius.` |
| 986 | `4f2223a6` | `Rule` | `Overlap-save inverse for streaming filters` | `realise the inverse of 1/D(z) as an IIR block recursion with block FFT, using the state-transfer matrix A^B for block size B; cost O(B log B + p^2) per block; stable for stable D and loses accuracy like cond of A^B for large B.` |
| 987 | `a4373cad` | `Rule` | `Parallel-prefix evaluation of recurrences` | `x[n] = a_n x[n-1] + b_n is a linear map composition; a parallel scan over 2x2 affine maps evaluates all n in O(N) work and O(log N) depth; rounding error grows like log N u times the condition of the products; the same applies for order p with p+1 by p+1 matrices.` |
| 988 | `b2bca339` | `Rule` | `Block-Toeplitz Levinson inverse for MIMO` | `matrix-valued recurrence with matrix reflection coefficients; cost O(m^3 p^2) for m channels and order p; fails when the matrix autocorrelation is singular (coincident poles across channels).` |
| 989 | `43fde0ee` | `Rule` | `Inverse by generating-function differentiation` | `x[n] = (1/n!) d^n/dw^n X(w) at w=0, evaluated by automatic Taylor arithmetic (jets) of order N at cost O(N^2) per forward pass, or O(N log N) with FFT-based series arithmetic; no contour and no roots; exact in exact arithmetic; error accumulates only by roundoff, relative growth about N u for rational X.` |
| 990 | `244146bb` | `Rule` | `Taylor-mode automatic differentiation for non-rational X` | `compose elementary series (exp, log, power, sqrt) by the Newton and recurrence formulas (for exp: n E[n] = sum over k of k X[k] E[n-k]); cost O(N^2) per composition in the naive form; verified behaviour is exact coefficients up to rounding for functions analytic at w=0.` |
| 991 | `5bdc9ce2` | `Rule` | `Lagrange inversion for compositional inverses` | `if X(w) = f(g(w)) with known series f,g and g(0)=0, g'(0) nonzero, then the coefficients of the compositional inverse follow from [w^n] g^(-1)(w) = (1/n)[t^(n-1)] (t/g(t))^n; cost O(N^2) via series powers; used for implicit generating functions and tree-type enumerations.` |
| 992 | `2dc1a3b3` | `Rule` | `Kernel summation by exponential splitting` | `a long-memory kernel x[n] ~ n^(-a) is approximated by a sum of K exponentials rho_k^n with K = O(log(1/eps) log N) so that convolution with x uses O(K) per sample recursion; accuracy eps uniformly on [1,N] (Beylkin-Monzon style, unchecked for this exact count).` |
| 993 | `ed3fa583` | `Rule` | `Rational reduction with a posteriori error` | `after balanced truncation to order r compute the l1 error bound of the impulse response as sum over n of \|x[n]-x_r[n]\| <= (the H-infinity bound) times sqrt(N) at worst for N samples; use the bound to choose r such that the tail error is below the target.` |
| 994 | `6f6011f1` | `Rule` | `Lattice inverse by Schur recursion` | `from the autocorrelation sequence recover reflection coefficients and the inverse filter; every step has \|k_m\|<1 for a valid positive definite sequence; a step with \|k_m\| at or above 1 gives a diagnostic of non-positive-definiteness (noise or truncation).` |
| 995 | `5fad2114` | `Rule` | `Variable-radius circle method for exponentially varying coefficients` | `split the index range into dyadic blocks [2^j, 2^(j+1)) and use a separate circle radius r_j (the saddle radius) for each block, cost O(M log M) per block; this keeps the relative error near u across the whole range even for coefficients varying by 100 orders of magnitude.` |
| 996 | `542d8b06` | `Rule` | `Exact big-number coefficient by modular FFT` | `for integer-coefficient rational X the n-th coefficient mod several primes by the Bostan-Mori recursion, combined by the Chinese remainder theorem; cost O(M(p) log n) per prime; needed when the coefficients exceed 2^53.` |
| 997 | `fe487674` | `Rule` | `Sensitivity of the inverse to coefficient perturbations` | `for X = N/D with root p_i the change of x[n] due to dD_k equals n p_i^(n-1) times the pole shift dp_i times residue; the relative error grows linearly in n times the pole shift, so a pole error of 1e-10 at n=1e4 gives a relative error 1e-6; use this as a diagnostic of the needed pole accuracy for a target n.` |
| 998 | `a7ec0c3f` | `Rule` | `Poles outside the unit circle with causal inverse` | `x[n] grows geometrically and the FFT circle with r>rho is the only choice; the dynamic range rho^n is the main difficulty and requires scaling or logarithmic representation of x[n] (store mantissa and exponent) to avoid overflow beyond n about 700/ln(rho) in double precision.` |
| 999 | `7dd8d20a` | `Rule` | `Logarithmic-scale evaluation of coefficients` | `compute ln\|x[n]\| directly from the saddle point formula or from log-sum-exp over residues in the complex logarithm form; avoids overflow and underflow; error in the log equals the relative error of x[n]; exact sign and phase are tracked separately.` |
| 1000 | `95d2cba3` | `Rule` | `Time-varying (periodically varying) systems` | `lift to a block system over the period P and invert the monodromy matrix function; the eigenvalues of the product of P transition matrices (Floquet multipliers) replace poles; cost O(P n^3); stable inverse only when the Floquet multipliers are inside the disc.` |
| 1001 | `740b6e59` | `Rule` | `Ensemble and uncertainty propagation` | `for coefficient uncertainty use polynomial chaos or Monte Carlo on the pole locations and propagate through the closed form or the recursion; the standard error decays like 1/sqrt(K) for K samples; stratify by pole region when the uncertainty set straddles the unit circle.` |


# 17. REGENERATION
Rebuild `.vizt` from `inv-z-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
