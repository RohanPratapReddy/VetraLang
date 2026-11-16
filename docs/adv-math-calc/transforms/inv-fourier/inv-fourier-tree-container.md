# INVERSE FOURIER TREE CONTAINER — `InvFourierTree` (`$std::tree::inv_fourier`) : A FROZEN, ASYNC-ACCESSIBLE INVERSE-FOURIER & DIRICHLET-CONVERGENCE TREE OVER `inv-fourier-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::inv_fourier` of the **`std-graph-tree`** package (`$default` scope), complementing `$std::tree::grad`, `$std::tree::integral`, and `$std::tree::fourier`.
- **NOTE**: Its leaves are **exactly the 1290 entries** of [`inv-fourier-transforms.md`](./inv-fourier-transforms.md) (995 table rows + 295 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a spectrum `F(w)` (or `F(k)`), what is its time/space-domain signal `f(t)`, what Dirichlet/Dini/Jordan convergence conditions apply at discontinuities, what Gibbs overshoot or Fejér Cesàro windowing applies, and does a closed form or IFFT/quadrature fallback apply?"*

```mermaid
flowchart LR
    CAT["inv-fourier-transforms.md<br/>(1290 entries)"] --> BLD["InvFourierTreeBuilder"] --> VIFT[".vift (mmap, CRC32C)"] --> TREE["InvFourierTree"] --> EMIT["InvFourierEmitter / IFFTFallback"]
```

# 2. SUB-NAMESPACE ARCHITECTURE
| Symbol | Kind | Role | Key Time | Key Space |
| :--- | :--- | :--- | :--- | :--- |
| **`InvFourierTree`** | frozen container | Immutable inverse-Fourier & Dirichlet-rule tree | `O(1)` lookup | `O(N)` |
| **`InvFourierTreeBuilder`** | builder | Parse, hash-cons, build PHF, emit `.vift` | `O(N + T)` | `O(N + T)` |
| **`InvFourierTreeView`** | zero-copy view | mmap'd `.vift` | `O(1)` open | `O(1)` resident |

# 3. TAXONOMY
4 levels below root: **7 Parts**, **36 Chapters**, **41 Groups**, **1290 Leaves** (295 rules + 995 rows), **85 total branch records**.

# 4. DATA MODEL (`$enum`, `$struct`)
```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: InvFourierKind : u8 { StructuralRule = 0, ClosedForm = 1, DirichletKernel = 2, TemperedDist = 3, SamplingRecon = 4, SpectralPDE = 5, DiscreteIDFT = 6, NumericIFFT = 7 }
$struct: InvFourierLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: InvFourierBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: InvFourierLeafCold { u32 expr_str_off; u32 ift_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 5. MEMORY BUDGET (*computed*)
- `InvFourierLeafHot[]`: `1290 * 8 B` = 10320 B
- `InvFourierBranchRecord[]` + `Meta`: `85 * 24 B` = 2040 B
- `InvFourierHeadIndex` (PHF): `1612 * 8 B` = 12896 B
- **Total Hot Index (Tier 0)**: **25256 B (~24.7 KiB)**; Cold (Tier 4): 20640 B

# 6. CONTAINER API
```vetra
$struct: InvFourierLookupKey { u32 key32; u8 shape; }
$struct: InvFourierRuleRef   { u32 leaf_id; u16 branch_id; u16 prog_id; u8 kind; u8 cost; }
$class: InvFourierTree {
    $fn: "lookup"(&$self, &InvFourierLookupKey k) -> Option[InvFourierRuleRef];
    $fn: "lookup_slice"(&$self, u16 branch_id) -> Slice[InvFourierLeafHot];
}
```

# 7–11. LOOKUP, BYTECODE, DIRICHLET/GIBBS EMISSION & ASYNC
- `O(1)` CHD PHF point lookup; `O(1)` subtree slices; wait-free EBR readers (`InvFourierEpochGuard`); COW writer (`InvFourierTreeCow`).
- **Dirichlet & Gibbs policy**: At jump discontinuities, `InvFourierEmitter` evaluates midpoint `(f(t+)+f(t-))/2`; for truncated bandlimited inversion, applies Fejér/Lanczos $\sigma$-windowing to suppress the ~8.95% Wilbraham-Gibbs overshoot.

# 12. FILE FORMAT `.vift`
Magic `"VIFT"`, 64B-aligned sections, embedded SHA-256 of `inv-fourier-transforms.md`, CRC32C header verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8153..E8164`)
```vetra
$struct: $state_iftree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_iftree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_iftree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_iftree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_iftree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_iftree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_iftree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "inv_fourier_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_iftree_empty;
    $transition: ($from <- &$state_iftree_empty,          $to <- &$state_iftree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_iftree_ingesting; }
    $transition: ($from <- &$state_iftree_ingesting,      $to <- &$state_iftree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_iftree_canonicalizing; }
    $transition: ($from <- &$state_iftree_canonicalizing, $to <- &$state_iftree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_iftree_phf_building; }
    $transition: ($from <- &$state_iftree_phf_building,   $to <- &$state_iftree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_iftree_frozen_ready; }
    $transition: ($from <- &$state_iftree_empty,          $to <- &$state_iftree_mmap_readonly,  $guard <- (vift_opened == true))            { $current_state <- &$state_iftree_mmap_readonly; }
    $transition: ($from <- &$state_iftree_mmap_readonly,  $to <- &$state_iftree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_iftree_corrupted; }
}
$struct: InvFourierRuleNotFound        { u32 code <- 8153u; str error_id <- "E8153"; str head; str message; }
$struct: InvFourierDirichletViolation  { u32 code <- 8154u; str error_id <- "E8154"; u32 leaf; str detail; str message; }
$struct: InvFourierGibbsWarning        { u32 code <- 8155u; str error_id <- "E8155"; u32 leaf; f64 overshoot; str message; }
$struct: InvFourierCatalogCorruptError { u32 code <- 8160u; str error_id <- "E8160"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, InvFourierKind },
    $struct: { InvFourierLeafHot, InvFourierBranchRecord, InvFourierLeafCold, InvFourierLookupKey, InvFourierRuleRef,
               $state_iftree_empty, $state_iftree_ingesting, $state_iftree_canonicalizing, $state_iftree_phf_building, $state_iftree_frozen_ready, $state_iftree_mmap_readonly, $state_iftree_corrupted,
               InvFourierRuleNotFound, InvFourierDirichletViolation, InvFourierGibbsWarning, InvFourierCatalogCorruptError },
    $obj:    { InvFourierTree },
    $stmac:  { inv_fourier_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`derivatives.md`](../grad/derivatives.md), [`integrals.md`](../integral/integrals.md), [`fourier-transforms.md`](../fourier/fourier-transforms.md), [`inv-fourier-transforms.md`](./inv-fourier-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations & Dirichlet Convergence** | 0 | 89 | 89 |
| P01.C01 | Core Inverse & Dirichlet Rules | 0 | 29 | 29 |
| P01.C02 | Inverse Fourier Transforms & Special Signals Table | 29 | 84 | 55 |
| P01.C03 | Higher-order patterns (inverse nth-order frequency rules) | 84 | 89 | 5 |
| **P02** | **ADVANCED** | 89 | 124 | 35 |
| P02.C01 | Advanced Inverse Fourier Rules | 89 | 104 | 15 |
| P02.C02 | Activation, Loss, Probability, Special, and Vector/Matrix Inverse Spectra | 104 | 124 | 20 |
| **P03** | **INVERSE FOURIER CALCULATOR COVERAGE** | 124 | 631 | 507 |
| P03.C01 | Inverted Catalog Pairs (from fourier-transforms.md) | 124 | 631 | 507 |
| **P04** | **SENTINEL ACTIVATION LIBRARY (INVERSE SPECTRA)** | 631 | 635 | 4 |
| P04.C01 | Activation Inverse Rules | 631 | 635 | 4 |
| **P05** | **POLYNOMIAL, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND** | 635 | 646 | 11 |
| P05.C01 | Inverse Spectral Transforms across Advanced Domains | 635 | 646 | 11 |
| **P06** | **INVERSION THEORY, RECOVERY AND INVERSE PROBLEMS (EXTENDED)** | 646 | 1109 | 463 |
| P06.C01 | Core Rules | 646 | 694 | 48 |
| P06.C02 | Contour and residue inversion (rules) | 694 | 716 | 22 |
| P06.C03 | Rational and meromorphic spectra, F(w) -> f(t) (convention A; a, b, w0 > 0 unless noted) | 716 | 786 | 70 |
| P06.C04 | Branch-cut and fractional spectra (causal inverses, t > 0 unless noted) | 786 | 805 | 19 |
| P06.C05 | Inverse transforms of products, shifts and spectral operations (convention A, f = F**(-1)F, g = F**(-1)G) | 805 | 841 | 36 |
| P06.C06 | Inverse transforms of generalized functions (distributions) in the frequency variable | 841 | 875 | 34 |
| P06.C07 | Inverse DTFT, DFT and FFT algorithms | 875 | 906 | 31 |
| P06.C08 | Inverse of time-frequency, wavelet and linear canonical transforms | 906 | 935 | 29 |
| P06.C09 | Phase retrieval, minimum phase and spectral factorization | 935 | 964 | 29 |
| P06.C10 | Deconvolution and linear inverse filters (model y = h * x + n, Y = H X + N in frequency) | 964 | 992 | 28 |
| P06.C11 | Tomography, Radon inversion and filtered back-projection filters (ordinary frequency nu used for the ramp filter, convention B unless stated; g_theta(s) = R f(theta, s)) | 992 | 1017 | 25 |
| P06.C12 | Super-resolution, line spectra recovery and band-limited extrapolation | 1017 | 1037 | 20 |
| P06.C13 | Inverse NUFFT and recovery from irregular Fourier data | 1037 | 1048 | 11 |
| P06.C14 | Numerical inversion and probabilistic inversion | 1048 | 1075 | 27 |
| P06.C15 | Multidimensional and radial inversion formulas (R**n, f(x) = (2*pi)**(-n) integral F(k) e**(i*k.x) d**n k, kappa = \|k\|, r = \|x\|) | 1075 | 1109 | 34 |
| **P07** | **FALLBACK AND APPROXIMATION METHODS: INVERSE FOURIER** | 1109 | 1290 | 181 |
| P07.C01 | Inverse Fallback Diagnosis - Choosing a Method When No Inverse Row Applies | 1109 | 1117 | 8 |
| P07.C02 | Numerical Inversion of Sampled Spectra (Inverse FFT, Phase, Interpolation) | 1117 | 1131 | 14 |
| P07.C03 | Oscillatory Integral Inversion and Contour Methods | 1131 | 1146 | 15 |
| P07.C04 | Deconvolution and Regularized Inverse Problems | 1146 | 1160 | 14 |
| P07.C05 | Phase Retrieval (Magnitude-Only Fourier Data) | 1160 | 1174 | 14 |
| P07.C06 | Missing, Band-Limited and Irregular Sample Reconstruction | 1174 | 1187 | 13 |
| P07.C07 | Heavy-Tailed, Slowly Decaying and Singular Spectra | 1187 | 1200 | 13 |
| P07.C08 | Characteristic-Function Inversion (Probability and Statistics) | 1200 | 1212 | 12 |
| P07.C09 | Stability, Conditioning and Error Budget of Inverse Computation | 1212 | 1226 | 14 |
| P07.C10 | Inverse in Higher Dimension, Radial Symmetry and Tomography | 1226 | 1239 | 13 |
| P07.C11 | Inverse of Special Spectrum Classes (Closed Fallbacks) | 1239 | 1256 | 17 |
| P07.C12 | Software-Independent Algorithms and Diagnostics for the Inverse | 1256 | 1264 | 8 |
| P07.C13 | Fourier Series Inverse: Coefficients to Function and Approximation Theory | 1264 | 1290 | 26 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `inv-fourier-transforms.md`, 1453 lines, SHA-256 `ffa46861b30483ddacdcee722929c47d0dd655ebf843a08cb7eec741e4613765` |
| Table rows parsed | 995 |
| Rule lines parsed | 295 |
| **Leaves emitted below** | **1290** |
| Source pipe-lines accounted for | 1040 = 995 rows + 295 rule rows + 19 header rows + 19 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1290 of 1290 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations & Dirichlet Convergence  (leaves 0..88)


#### P01.C01 Core Inverse & Dirichlet Rules  (leaves 0..28, 29 leaves)

> Scope: extended handbook coverage of Fourier inversion: formulas in every normalization with conditions (L**1, L**2, pointwise, summability, distributions, measures), contour and residue inversion with Jordan's lemma, partial fractions and table lookup, inverses of products and fractional/branch-cut spectra, inverse of generalized functions, inverse DTFT/DFT/FFT and fast algorithms, inverse STFT/wavelet/Wigner/Zak/LCT, phase retrieval (Gerchberg-Saxton, Fienup, minimum phase, uniqueness), deconvolution (Wiener, Tikhonov, iterative), ill-posed inverse problems and regularization, tomography (Radon, central slice, filtered back-projection filters), inverse NUFFT, super-resolution, Prony/matrix pencil, band-limited extrapolation, multidimensional and radial inversion, numerical inversion (characteristic functions, Laplace, option pricing) and imaging/ML reconstruction. Default convention A: f(t) = (1/(2*pi)) integral F(w) e**(i*w*t) dw with F(w) = integral f(t) e**(-i*w*t) dt; spectrum columns are written in w.

*Source note*: Convention: F**(-1){F(w)}(t) = f(t) = (1/(2*pi)) * integral(-inf..inf) F(w) * e**(i*w*t) dw, inverse to F(w) = integral(-inf..inf) f(t) * e**(-i*w*t) dt. (Ordinary frequency f = w/(2*pi): f(t) = integral F_f(f)*e**(2*pi*i*f*t) df; unitary: 1/sqrt(2*pi)).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `748b5b15` | `Rule` | `Linearity: F**(-1){a*F(w) + b*G(w)}(t)` | `a*f(t) + b*g(t)` |
| 1 | `b5823ebd` | `Rule` | `Frequency Shift (Time Modulation): F**(-1){F(w - w0)}(t)` | `e**(i*w0*t) * f(t)` |
| 2 | `60f45902` | `Rule` | `Time Shift (Phase Slope): F**(-1){e**(-i*w*t0) * F(w)}(t)` | `f(t - t0)` |
| 3 | `75d10bb1` | `Rule` | `Frequency Scaling (a != 0): F**(-1){F(a*w)}(t)` | `(1 / \|a\|) * f(t / a)` |
| 4 | `c816fc46` | `Rule` | `Frequency Reversal: F**(-1){F(-w)}(t)` | `f(-t)` |
| 5 | `f7fa250a` | `Rule` | `Complex Conjugation: F**(-1){F*(w)}(t)` | `f*(-t)` |
| 6 | `11ca3c16` | `Rule` | `Hermitian Symmetry (real f(t)): F(-w) = F*(w)` | `F**(-1){F(w)}(t) is real-valued` |
| 7 | `5f9911ec` | `Rule` | `Even-Real Symmetry: F(w) real & even` | `f(t) real & even` |
| 8 | `39399e34` | `Rule` | `Odd-Imaginary Symmetry: F(w) pure imaginary & odd` | `f(t) real & odd` |
| 9 | `efbafdfa` | `Rule` | `Duality (Inverse): F**(-1){f(w)}(t)` | `(1/(2*pi)) * F(-t)` |
| 10 | `63dccc1e` | `Rule` | `i*w Multiplication (Time Differentiation): F**(-1){i*w * F(w)}(t)` | `f'(t)` |
| 11 | `4c3b1e5d` | `Rule` | `(i*w)**n Multiplication: F**(-1){(i*w)**n * F(w)}(t)` | `f^(n)(t)` |
| 12 | `1a7ba53f` | `Rule` | `Frequency Differentiation: F**(-1){F'(w)}(t)` | `-i*t * f(t)` |
| 13 | `7496b2dd` | `Rule` | `nth Frequency Differentiation: F**(-1){F^(n)(w)}(t)` | `(-i*t)**n * f(t)` |
| 14 | `635beb3a` | `Rule` | `Division by i*w (Time Integration): F**(-1){F(w)/(i*w) + pi*F(0)*delta(w)}(t)` | `integral(-inf..t) f(tau) dtau` |
| 15 | `d84fee6b` | `Rule` | `Frequency Product (Time Convolution): F**(-1){F(w) * G(w)}(t)` | `(f * g)(t) = integral(-inf..inf) f(tau)*g(t - tau) dtau` |
| 16 | `22168a88` | `Rule` | `Frequency Convolution (Time Product): F**(-1){(F * G)(w)}(t)` | `2*pi * f(t) * g(t)` |
| 17 | `1af5a01b` | `Rule` | `Fourier Inversion Theorem (L**1): f in L**1 and F in L**1` | `f(t) = (1/(2*pi)) * integral(-inf..inf) F(w)*e**(i*w*t) dw a.e.` |
| 18 | `c3178ead` | `Rule` | `Plancherel L**2 Inversion: f_R(t) = (1/(2*pi)) * integral(-R..R) F(w)*e**(i*w*t) dw` | `f(t) in L**2 as R -> inf` |
| 19 | `28184d3a` | `Rule` | `Dirichlet Condition 1 (Absolute Integrability)` | `integral(-inf..inf) \|f(t)\| dt < inf (or periodic on [-T/2, T/2]: integral \|f(t)\| dt < inf)` |
| 20 | `e70df091` | `Rule` | `Dirichlet Condition 2 (Bounded Variation)` | `f(t) has a finite number of local extrema on any bounded interval` |
| 21 | `1107a1f3` | `Rule` | `Dirichlet Condition 3 (Finite Discontinuities)` | `f(t) has at most finitely many jump discontinuities on any bounded interval` |
| 22 | `37868c8a` | `Rule` | `Dirichlet Pointwise Convergence Theorem` | `under Dirichlet conditions, F**(-1){F(w)}(t) converges to (1/2)*(f(t+) + f(t-)) at every t (and f(t) where continuous)` |
| 23 | `a5b6189f` | `Rule` | `Dini's Convergence Test: integral(0..delta) \|(f(t+u) + f(t-u) - 2*S)/u\| du < inf` | `Fourier integral/series at t converges to S` |
| 24 | `30a59cc8` | `Rule` | `Jordan's Convergence Test: f of bounded variation in a neighborhood of t` | `converges to (1/2)*(f(t+) + f(t-))` |
| 25 | `6cd35887` | `Rule` | `Riemann-Lebesgue Lemma: f in L**1(R)` | `F(w) -> 0 as \|w\| -> inf` |
| 26 | `19edea14` | `Rule` | `Gibbs Phenomenon (Jump Discontinuity)` | `truncated inversion at jump Delta_f overshoots by (1/pi)*Si(pi) - 1/2 ≈ 0.08949 * Delta_f (~8.95% of jump)` |
| 27 | `b42edd00` | `Rule` | `Cesaro / Fejer Mean Inversion (eliminates Gibbs)` | `lim_(R->inf) (1/(2*pi)) * integral(-R..R) (1 - \|w\|/R) * F(w) * e**(i*w*t) dw = (1/2)*(f(t+) + f(t-)) >= 0 when f >= 0` |
| 28 | `ea00f644` | `Rule` | `Whittaker-Shannon Sampling Reconstruction: bandlimited F(w) = 0 for \|w\| > pi*f_s` | `f(t) = sum_(n=-inf..inf) f(n*T_s) * sinc((t - n*T_s)/T_s)` |


#### P01.C02 Inverse Fourier Transforms & Special Signals Table  (leaves 29..83, 55 leaves)

| ord | key | kind | expression | inverse fourier transform f(t) / property |
|---:|:---|:---|:---|:---|
| | | | **Dirichlet, Fejer, and Special Signals** | |
| 29 | `d34fc4af` | `Row` | `Dirichlet kernel D_N(t) = sum_(k=-N..N) e**(i*k*t)` | `sin((N + 1/2)*t) / sin(t/2); F**(-1) of discrete boxcar [-N..N]` |
| 30 | `e550f0ff` | `Row` | `Continuous Dirichlet kernel (1/(2*pi)) * integral(-W..W) e**(i*w*t) dw` | `W / pi * sin(W*t) / (W*t) = (W / pi) * sinc_norm(W*t / pi)` |
| 31 | `e9f4f5e0` | `Row` | `Fejer kernel F_N(t) = (1/N) * sum_(n=0..N-1) D_n(t)` | `(1/N) * (sin(N*t/2) / sin(t/2))**2 >= 0 (non-negative Cesaro kernel)` |
| 32 | `74eab55d` | `Row` | `Continuous Fejer kernel (1/(2*pi)) * integral(-W..W) (1 - \|w\|/W)*e**(i*w*t) dw` | `(W / (2*pi)) * (sin(W*t/2) / (W*t/2))**2 >= 0` |
| 33 | `9cfd2137` | `Row` | `Poisson kernel P_r(t) = sum_(n=-inf..inf) r**\|n\| * e**(i*n*t) (0 <= r < 1)` | `(1 - r**2) / (1 - 2*r*cos(t) + r**2)` |
| 34 | `78c6f48b` | `Row` | `Lanczos sigma-factor (Gibbs damping): sinc(w / W)` | `smooths step-response overshoot via windowing` |
| 35 | `1855e1fc` | `Row` | `Raised-cosine spectrum (roll-off beta)` | `sinc(t/T) * cos(pi*beta*t/T) / (1 - (2*beta*t/T)**2)` |
| 36 | `2199a26d` | `Row` | `Ideal low-pass filter H_LP(w) = rect(w / (2*W))` | `(W / pi) * sin(W*t) / (W*t)` |
| 37 | `ae0cf6a1` | `Row` | `Ideal high-pass filter H_HP(w) = 1 - rect(w / (2*W))` | `delta(t) - (W / pi) * sin(W*t) / (W*t)` |
| 38 | `e9076824` | `Row` | `Ideal band-pass filter rect((w-w0)/(2W)) + rect((w+w0)/(2W))` | `(2*W / pi) * cos(w0*t) * sin(W*t) / (W*t)` |
| 39 | `0193df78` | `Row` | `Ideal Hilbert transformer -i * sign(w)` | `1 / (pi * t) (P.V.)` |
| 40 | `465f0076` | `Row` | `Analytic signal filter 2 * H(w) (1 + sign(w))` | `delta(t) + i / (pi * t)` |
| 41 | `cc82c96d` | `Row` | `Gaussian window e**(-a*w**2) (a > 0)` | `(1 / (2*sqrt(pi*a))) * e**(-t**2 / (4*a))` |
| 42 | `bdc622aa` | `Row` | `Blackman / Hann / Hamming spectral window` | `linear combination of shifted Dirichlet/sinc kernels` |
| | | | **Constants, impulses, and powers (exact opposites of Fourier table)** | |
| 43 | `0316388a` | `Row` | `2*pi * delta(w)` | `1` |
| 44 | `340ca71c` | `Row` | `1` | `delta(t)` |
| 45 | `7e528c2c` | `Row` | `e**(-i*w*t0)` | `delta(t - t0)` |
| 46 | `9591dae7` | `Row` | `i*w` | `delta'(t)` |
| 47 | `5619fb8a` | `Row` | `(i*w)**n` | `delta^(n)(t)` |
| 48 | `f071aaa8` | `Row` | `2*pi*i * delta'(w)` | `t` |
| 49 | `dcc50940` | `Row` | `2*pi * i**n * delta^(n)(w)` | `t**n` |
| 50 | `aebbf546` | `Row` | `1/(i*w) + pi*delta(w)` | `H(t) (Heaviside step)` |
| 51 | `5d89e70c` | `Row` | `2 / (i*w) (P.V.)` | `sign(t)` |
| 52 | `c875b841` | `Row` | `-i*pi * sign(w)` | `1 / t (P.V.)` |
| 53 | `4c96070c` | `Row` | `-pi * \|w\|` | `1 / t**2` |
| 54 | `d2306d3e` | `Row` | `-2 / w**2` | `\|t\|` |
| 55 | `bd68a15b` | `Row` | `sqrt(2*pi / \|w\|)` | `1 / sqrt(\|t\|)` |
| 56 | `22a4158a` | `Row` | `T * sin(w*T/2) / (w*T/2)` | `rect(t / T)` |
| 57 | `9fb2c007` | `Row` | `T * (sin(w*T/2) / (w*T/2))**2` | `tri(t / T)` |
| 58 | `5fac976f` | `Row` | `(2*pi/T) * sum_k delta(w - 2*pi*k/T)` | `III_T(t) = sum_n delta(t - n*T) (Dirac comb)` |
| | | | **Exponentials and rationals** | |
| 59 | `e3185d38` | `Row` | `2*pi * delta(w - w0)` | `e**(i*w0*t)` |
| 60 | `efedcf4a` | `Row` | `1 / (a + i*w) (Re(a) > 0)` | `e**(-a*t) * H(t)` |
| 61 | `41a04b00` | `Row` | `1 / (a - i*w) (Re(a) > 0)` | `e**(a*t) * H(-t)` |
| 62 | `b2b55193` | `Row` | `2*a / (a**2 + w**2) (Re(a) > 0)` | `e**(-a*\|t\|)` |
| 63 | `58908538` | `Row` | `1 / (a + i*w)**2 (Re(a) > 0)` | `t * e**(-a*t) * H(t)` |
| 64 | `43185cc1` | `Row` | `n! / (a + i*w)**(n+1) (Re(a) > 0)` | `t**n * e**(-a*t) * H(t)` |
| 65 | `aeb78954` | `Row` | `sqrt(pi / a) * e**(-w**2 / (4*a))` | `e**(-a*t**2)` |
| 66 | `8eebe33e` | `Row` | `e**(-w**2 / 2)` | `(1 / sqrt(2*pi)) * e**(-t**2 / 2)` |
| 67 | `14f52606` | `Row` | `(pi / a) * e**(-a*\|w\|) (a > 0)` | `1 / (t**2 + a**2)` |
| 68 | `3cc3a0a0` | `Row` | `-i*pi * sign(w) * e**(-a*\|w\|) (a > 0)` | `t / (t**2 + a**2)` |
| 69 | `158190d5` | `Row` | `2*pi * e**(a*w) * H(-w) (a > 0)` | `1 / (a + i*t)` |
| 70 | `efccfe99` | `Row` | `(pi / (2*a**3)) * (1 + a*\|w\|) * e**(-a*\|w\|)` | `1 / (t**2 + a**2)**2` |
| | | | **Trigonometric, Hyperbolic, and Special** | |
| 71 | `4dfec964` | `Row` | `pi * (delta(w - w0) + delta(w + w0))` | `cos(w0*t)` |
| 72 | `710693cc` | `Row` | `-i*pi * (delta(w - w0) - delta(w + w0))` | `sin(w0*t)` |
| 73 | `58176dcb` | `Row` | `pi * rect(w / (2*a)) (a > 0)` | `sin(a*t) / t` |
| 74 | `07bccd55` | `Row` | `pi * a * tri(w / (2*a)) (a > 0)` | `(sin(a*t) / t)**2` |
| 75 | `04f3d1a0` | `Row` | `(pi / a) * sech(pi*w / (2*a))` | `sech(a*t)` |
| 76 | `f2419e0d` | `Row` | `(pi*w / a**2) * csch(pi*w / (2*a))` | `sech(a*t)**2` |
| 77 | `d36ef86e` | `Row` | `-(i*pi / a) * csch(pi*w / (2*a))` | `tanh(a*t)` |
| 78 | `2bfd0326` | `Row` | `-(i*pi / a) * tanh(pi*w / (2*a))` | `csch(a*t)` |
| 79 | `069e657d` | `Row` | `2 * rect(w/(2*a)) / sqrt(a**2 - w**2)` | `J_0(a*t)` |
| 80 | `9ca81bef` | `Row` | `pi / sqrt(w**2 + a**2)` | `K_0(a*\|t\|)` |
| 81 | `dd341a25` | `Row` | `(2 / (i*w)) * e**(-w**2 / (4*a**2))` | `erf(a*t)` |
| 82 | `e616827a` | `Row` | `e**(i * w**3 / 3)` | `Ai(t) (Airy function)` |
| 83 | `e65a27f6` | `Row` | `-(i*pi / w) * rect(w / (2*a))` | `Si(a*t)` |


#### P01.C03 Higher-order patterns (inverse nth-order frequency rules)  (leaves 84..88, 5 leaves)

| ord | key | kind | expression | inverse fourier transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 84 | `1402ae16` | `Row` | `(i*w)**n * F(w)` | `f^(n)(t)` |
| 85 | `5cec9c7a` | `Row` | `F^(n)(w)` | `(-i*t)**n * f(t)` |
| 86 | `7cd5a36c` | `Row` | `sqrt(2*pi) * (-i)**n * H_n(w) * e**(-w**2/2)` | `H_n(t) * e**(-t**2/2)` |
| 87 | `27e3cb29` | `Row` | `n! / (a + i*w)**(n+1)` | `t**n * e**(-a*t) * H(t)` |
| 88 | `5619fb8a` | `Row` | `(i*w)**n` | `delta^(n)(t)` |


### Part P02 — ADVANCED  (leaves 89..123)


#### P02.C01 Advanced Inverse Fourier Rules  (leaves 89..103, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 89 | `eed24189` | `Rule` | `nD Inverse Fourier Transform: F**(-1){F(k)}(x)` | `(1/(2*pi)**n) * integral_(R**n) F(k) * e**(i * k . x) d^n k` |
| 90 | `ddf28dc9` | `Rule` | `Inverse Gradient Symbol: F**(-1){i*k * F(k)}(x)` | `grad f(x)` |
| 91 | `c52f58ed` | `Rule` | `Inverse Divergence Symbol: F**(-1){i*k . V_hat(k)}(x)` | `div V(x)` |
| 92 | `9194f52d` | `Rule` | `Inverse Curl Symbol (3D): F**(-1){i*k x V_hat(k)}(x)` | `curl V(x)` |
| 93 | `bc1a5d6a` | `Rule` | `Inverse Laplacian Symbol: F**(-1){-\|\|k\|\|**2 * F(k)}(x)` | `Laplacian f(x)` |
| 94 | `442dcb26` | `Rule` | `Inverse Riesz Potential (0 < alpha < n): F**(-1){\|\|k\|\|**(-alpha) * F(k)}(x)` | `c_(n,alpha) * integral f(y)/\|\|x-y\|\|**(n-alpha) d^n y` |
| 95 | `ec22a718` | `Rule` | `Inverse Hilbert Transform: F**(-1){-i*sign(w) * F(w)}(t)` | `H[f](t) = (1/pi) * P.V. integral f(tau)/(t - tau) dtau` |
| 96 | `71eff448` | `Rule` | `Kramers-Kronig Causal Reconstruction` | `Re F(w) = (1/pi)*P.V. integral Im F(u)/(w-u) du (for causal f(t) = 0, t < 0, F analytic in Im w < 0)` |
| 97 | `5fa20b6a` | `Rule` | `Inverse Radon (Filtered Backprojection): f(x)` | `(1/2) * (2*pi)**(1-n) * integral_(S**(n-1)) F_1D**(-1){\|w\|**(n-1) * F_1D{R f(theta, .)}(w)}(x . theta) dtheta (theta over the full sphere; n = 2 gives 1/(4*pi) over the full circle, 1/(2*pi) over half of it)` |
| 98 | `5dfdde62` | `Rule` | `Inverse Fractional FT: FrFT_(-alpha){FrFT_alpha{f}}` | `f` |
| 99 | `249d2f1a` | `Rule` | `Inverse STFT (Overlap-Add / Griffin-Lim): f(t)` | `(1 / \|\|g\|\|_2**2) * iint STFT(tau, w) * g(t - tau) * e**(i*w*t) dw dtau / (2*pi)` |
| 100 | `72247336` | `Rule` | `Inverse CWT (Calderon Admissibility): f(t)` | `(1 / C_psi) * iint W_psi f(a, b) * psi_ab(t) da db / a**2` |
| 101 | `a300e565` | `Rule` | `Inverse DTFT: x[n]` | `(1/(2*pi)) * integral(-pi..pi) X(e**(i*w)) * e**(i*w*n) dw` |
| 102 | `1945b921` | `Rule` | `Inverse DFT (IDFT / IFFT): x[n]` | `(1/N) * sum_(k=0..N-1) X[k] * e**(2*pi*i*k*n/N)` |
| 103 | `132e7eec` | `Rule` | `Perron Inverse Mellin (Dirichlet series): sum_(n<=x) a_n` | `(1/(2*pi*i)) * integral(c-i*inf..c+i*inf) F(s)*x**s/s ds` |


#### P02.C02 Activation, Loss, Probability, Special, and Vector/Matrix Inverse Spectra  (leaves 104..123, 20 leaves)

| ord | key | kind | expression | inverse fourier transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 104 | `77f5904f` | `Row` | `pi*delta(w) - i*pi*csch(pi*w)` | `sigmoid s(x) = 1/(1 + e**(-x))` |
| 105 | `5b3cc322` | `Row` | `(pi*w) * csch(pi*w)` | `s(x) * (1 - s(x))` |
| 106 | `98be3b77` | `Row` | `-i*pi * csch(pi*w / 2)` | `tanh(x)` |
| 107 | `8e53e61d` | `Row` | `(pi*w) * csch(pi*w / 2)` | `sech(x)**2` |
| 108 | `c90b7e49` | `Row` | `-1/w**2 + i*pi*delta'(w)` | `ReLU(x) = max(0, x)` |
| 109 | `fcc371f3` | `Row` | `-pi/(w*sinh(pi*w)) + i*pi*delta'(w)` | `Softplus(x) = ln(1 + e**x)` |
| 110 | `d0ff2c44` | `Row` | `e**(-i*mu*w - (1/2)*sigma**2*w**2)` | `Normal(mu, sigma) PDF` |
| 111 | `9ef4da08` | `Row` | `lambda / (lambda + i*w)` | `Exponential(lambda) PDF = lambda*e**(-lambda*t)*H(t)` |
| 112 | `c2260e8b` | `Row` | `(1 + i*w/beta)**(-alpha)` | `Gamma(alpha, beta) PDF` |
| 113 | `d2b63013` | `Row` | `e**(-i*x0*w - gamma*\|w\|)` | `Cauchy(x0, gamma) PDF` |
| 114 | `49bebe79` | `Row` | `e**(-i*mu*w) / (1 + b**2*w**2)` | `Laplace(mu, b) PDF` |
| 115 | `3b287c09` | `Row` | `(e**(-i*w*a) - e**(-i*w*b)) / (i*w*(b-a))` | `Uniform(a, b) PDF` |
| 116 | `518f92ac` | `Row` | `e**(-\|c*w\|**alpha)` | `Symmetric alpha-Stable PDF` |
| 117 | `77a5046e` | `Row` | `4*pi / \|\|k\|\|**2 (3D)` | `1 / \|\|x\|\| (Newtonian potential)` |
| 118 | `8f110485` | `Row` | `4*pi / (\|\|k\|\|**2 + m**2) (3D)` | `e**(-m*\|\|x\|\|) / \|\|x\|\| (Yukawa potential)` |
| 119 | `7aa1d60b` | `Row` | `(i*w*I - A)**(-1) (Hurwitz A)` | `e**(t*A) * H(t) (matrix exponential)` |
| 120 | `58ba0ead` | `Row` | `2 * (-i)**n * j_n(w)` | `P_n(t) * rect(t / 2)` |
| 121 | `b3fabdcc` | `Row` | `pi * (-i)**n * J_n(w)` | `T_n(t) / sqrt(1 - t**2) * rect(t / 2)` |
| 122 | `10090a0b` | `Row` | `(i*w - 1/2)**n / (i*w + 1/2)**(n+1)` | `L_n(t) * e**(-t/2) * H(t)` |
| 123 | `07aee550` | `Row` | `Gamma(alpha) * (i*w)**(-alpha)` | `t**(alpha-1) * H(t)` |


### Part P03 — INVERSE FOURIER CALCULATOR COVERAGE  (leaves 124..630)


#### P03.C01 Inverted Catalog Pairs (from fourier-transforms.md)  (leaves 124..630, 507 leaves)

| ord | key | kind | expression | inverse fourier transform f(t) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 124 | `0316388a` | `Row` | `2*pi * delta(w)` | `1 (constant)` |
| 125 | `60fb27b3` | `Row` | `2*pi*C * delta(w)` | `C (constant)` |
| 126 | `340ca71c` | `Row` | `1` | `delta(t)` |
| 127 | `7e528c2c` | `Row` | `e**(-i*w*t0)` | `delta(t - t0)` |
| 128 | `9591dae7` | `Row` | `i*w` | `delta'(t)` |
| 129 | `5619fb8a` | `Row` | `(i*w)**n` | `delta^(n)(t)` |
| 130 | `f071aaa8` | `Row` | `2*pi*i * delta'(w)` | `t` |
| 131 | `dcc50940` | `Row` | `2*pi * i**n * delta^(n)(w)` | `t**n (n >= 0 integer)` |
| 132 | `aebbf546` | `Row` | `1/(i*w) + pi*delta(w)` | `H(t) (Heaviside step)` |
| 133 | `10a35441` | `Row` | `2 / (i*w) = -2*i / w (P.V.)` | `sign(t)` |
| 134 | `c875b841` | `Row` | `-i*pi * sign(w)` | `1 / t (P.V.)` |
| 135 | `4bacfa2b` | `Row` | `-pi *` | `1 / t**2` |
| 136 | `f10c3da3` | `Row` | `t` |  |
| 137 | `f10c3da3` | `Row` | `t` | `1 / sqrt(` |
| 138 | `f10c3da3` | `Row` | `t` | `rect(t / T) (1 for` |
| 139 | `f10c3da3` | `Row` | `t` | `tri(t / T) (1-` |
| 140 | `5fac976f` | `Row` | `(2*pi/T) * sum_k delta(w - 2*pi*k/T)` | `III_T(t) = sum_n delta(t - n*T) (Dirac comb)` |
| 141 | `e3185d38` | `Row` | `2*pi * delta(w - w0)` | `e**(i*w0*t)` |
| 142 | `450141b4` | `Row` | `1 / (a + i*w)` | `e**(-a*t) * H(t) (Re(a) > 0)` |
| 143 | `42bf610e` | `Row` | `1 / (a - i*w)` | `e**(a*t) * H(-t) (Re(a) > 0)` |
| 144 | `f10c3da3` | `Row` | `t` | `e**(-a*` |
| 145 | `e5cb55a6` | `Row` | `1 / (a + i*w)**2` | `t * e**(-a*t) * H(t) (Re(a) > 0)` |
| 146 | `27e3cb29` | `Row` | `n! / (a + i*w)**(n+1)` | `t**n * e**(-a*t) * H(t) (Re(a) > 0)` |
| 147 | `aeb78954` | `Row` | `sqrt(pi / a) * e**(-w**2 / (4*a))` | `e**(-a*t**2) (Re(a) > 0)` |
| 148 | `b374973a` | `Row` | `sqrt(2*pi) * e**(-w**2 / 2) (Gaussian eigenfunction)` | `e**(-t**2 / 2)` |
| 149 | `157d68f5` | `Row` | `-i*w*sqrt(pi) / (2*a**(3/2)) * e**(-w**2 / (4*a))` | `t * e**(-a*t**2) (Re(a) > 0)` |
| 150 | `7cf42cc4` | `Row` | `sqrt(pi / a) * e**(i*pi/4) * e**(-i*w**2 / (4*a))` | `e**(i*a*t**2) (chirp, a > 0)` |
| 151 | `dd5e97d5` | `Row` | `w0 / ((a + i*w)**2 + w0**2)` | `e**(-a*t) * sin(w0*t) * H(t)` |
| 152 | `04889c17` | `Row` | `(a + i*w) / ((a + i*w)**2 + w0**2)` | `e**(-a*t) * cos(w0*t) * H(t)` |
| 153 | `e487c7d2` | `Row` | `(pi / a) * e**(-a*` | `1 / (t**2 + a**2) (a > 0)` |
| 154 | `73c67ce8` | `Row` | `-i*pi * sign(w) * e**(-a*` | `t / (t**2 + a**2) (a > 0)` |
| 155 | `64e95353` | `Row` | `2*pi * e**(a*w) * H(-w)` | `1 / (a + i*t) (a > 0)` |
| 156 | `a14c548b` | `Row` | `2*pi * e**(-a*w) * H(w)` | `1 / (a - i*t) (a > 0)` |
| 157 | `a32d9f7c` | `Row` | `(pi / (2*a**3)) * (1 + a*` | `1 / (t**2 + a**2)**2 (a > 0)` |
| 158 | `f10c3da3` | `Row` | `t` | `ln(` |
| 159 | `c460bdee` | `Row` | `-2*pi * e**(-a*` | `ln(t**2 + a**2) (a > 0)` |
| 160 | `4dfec964` | `Row` | `pi * (delta(w - w0) + delta(w + w0))` | `cos(w0*t)` |
| 161 | `710693cc` | `Row` | `-i*pi * (delta(w - w0) - delta(w + w0))` | `sin(w0*t)` |
| 162 | `9f40e3f9` | `Row` | `pi/2*(delta(w-w0)+delta(w+w0)) + i*w / (w0**2 - w**2)` | `cos(w0*t) * H(t)` |
| 163 | `c8f105d2` | `Row` | `pi/(2*i)*(delta(w-w0)-delta(w+w0)) + w0 / (w0**2 - w**2)` | `sin(w0*t) * H(t)` |
| 164 | `58176dcb` | `Row` | `pi * rect(w / (2*a)) (a > 0)` | `sin(a*t) / t` |
| 165 | `07bccd55` | `Row` | `pi * a * tri(w / (2*a)) (a > 0)` | `(sin(a*t) / t)**2` |
| 166 | `436ad0b5` | `Row` | `sqrt(pi / (2*a)) * (cos(w**2/(4*a)) + sin(w**2/(4*a)))` | `cos(a*t**2) (a > 0)` |
| 167 | `87d5415f` | `Row` | `sqrt(pi / (2*a)) * (cos(w**2/(4*a)) - sin(w**2/(4*a)))` | `sin(a*t**2) (a > 0)` |
| 168 | `e3c5829a` | `Row` | `-i*pi * e**(-` | `atan(a*t) (a > 0)` |
| 169 | `fc726dc4` | `Row` | `-i*pi * (1 - e**(-` | `atan(1 / t)` |
| 170 | `04f3d1a0` | `Row` | `(pi / a) * sech(pi*w / (2*a))` | `sech(a*t) (a > 0)` |
| 171 | `f2419e0d` | `Row` | `(pi*w / a**2) * csch(pi*w / (2*a))` | `sech(a*t)**2 (a > 0)` |
| 172 | `2bfd0326` | `Row` | `-(i*pi / a) * tanh(pi*w / (2*a))` | `csch(a*t) (a > 0, P.V.)` |
| 173 | `d36ef86e` | `Row` | `-(i*pi / a) * csch(pi*w / (2*a))` | `tanh(a*t) (a > 0, P.V.)` |
| 174 | `ad933f69` | `Row` | `-(i*pi / a) * coth(pi*w / (2*a))` | `coth(a*t) (a > 0, P.V.)` |
| 175 | `c2f808e1` | `Row` | `2 / (i*w)` | `sign(t)` |
| 176 | `394f792b` | `Row` | `-sum_(k != 0) (i / k) * delta(w - 2*pi*k)` | `floor(t) - t + 1/2 (sawtooth)` |
| 177 | `96b61450` | `Row` | `sum_(k != 0) (i / k) * delta(w - 2*pi*k)` | `frac(t) - 1/2` |
| 178 | `6caa650d` | `Row` | `2 / sqrt(a**2 - w**2) * rect(w / (2*a))` | `J_0(a*t) (a > 0)` |
| 179 | `60801363` | `Row` | `2*(-i)**n * T_n(w/a) / sqrt(a**2 - w**2) * rect(w / (2*a))` | `J_n(a*t) (a > 0, n >= 0)` |
| 180 | `f10c3da3` | `Row` | `t` | `K_0(a*` |
| 181 | `7663e308` | `Row` | `(2 / (i*w)) * e**(-w**2 / (4*a**2)) (P.V.)` | `erf(a*t) (a > 0)` |
| 182 | `e616827a` | `Row` | `e**(i * w**3 / 3)` | `Ai(t) (Airy)` |
| 183 | `e65a27f6` | `Row` | `-(i*pi / w) * rect(w / (2*a))` | `Si(a*t) (a > 0)` |
| 184 | `f10c3da3` | `Row` | `t` | `Ci(a*` |
| 185 | `1402ae16` | `Row` | `(i*w)**n * F(w)` | `f^(n)(t)` |
| 186 | `f63e2e7b` | `Row` | `i**n * F^(n)(w)` | `t**n * f(t)` |
| 187 | `5cec9c7a` | `Row` | `F^(n)(w)` | `(-i*t)**n * f(t)` |
| 188 | `7cd5a36c` | `Row` | `sqrt(2*pi) * (-i)**n * H_n(w) * e**(-w**2/2)` | `H_n(t) * e**(-t**2/2) (Hermite-Gaussian)` |
| 189 | `27e3cb29` | `Row` | `n! / (a + i*w)**(n+1)` | `t**n * e**(-a*t) * H(t)` |
| 190 | `77f5904f` | `Row` | `pi*delta(w) - i*pi * csch(pi*w)` | `sigmoid s(x) = 1/(1+e**(-x))` |
| 191 | `5b3cc322` | `Row` | `(pi*w) * csch(pi*w)` | `s(x) * (1 - s(x)) = s'(x)` |
| 192 | `98be3b77` | `Row` | `-i*pi * csch(pi*w / 2)` | `tanh(x)` |
| 193 | `8e53e61d` | `Row` | `(pi*w) * csch(pi*w / 2)` | `sech(x)**2 = tanh'(x)` |
| 194 | `c90b7e49` | `Row` | `-1/w**2 + i*pi*delta'(w)` | `ReLU(x) = max(0, x)` |
| 195 | `aebbf546` | `Row` | `1/(i*w) + pi*delta(w)` | `H(x) (Heaviside step, ReLU')` |
| 196 | `dd8d501a` | `Row` | `-(1 - a)/w**2 + (1 + a)*i*pi*delta'(w)` | `LeakyReLU(x) = x if x>0 else a*x` |
| 197 | `8d0b65da` | `Row` | `-pi / (w * sinh(pi*w)) + i*pi*delta'(w) (distribution)` | `Softplus(x) = ln(1 + e**x)` |
| 198 | `b8eaf959` | `Row` | `-e**(-w**2/2) * (1 + w**2) / w**2 + i*pi*delta'(w)` | `GELU(x) = x * Phi(x)` |
| 199 | `e36be019` | `Row` | `i*pi*delta'(w) - pi**2 * coth(pi*w)*csch(pi*w)` | `SiLU / Swish(x) = x * s(x)` |
| 200 | `cf9d8478` | `Row` | `sqrt(pi) * e**(-w**2 / 4)` | `Gaussian(x) = e**(-x**2)` |
| 201 | `32cbcd15` | `Row` | `pi * rect(w / 2)` | `Sinc(x) = sin(x) / x` |
| 202 | `83b617d2` | `Row` | `-i*pi * (delta(w - 1) - delta(w + 1))` | `Sinusoid(x) = sin(x)` |
| 203 | `ec2448ba` | `Row` | `pi * (delta(w - 1) + delta(w + 1))` | `Cosine(x) = cos(x)` |
| 204 | `fd0c5087` | `Row` | `x` | `Absolute(x) =` |
| 205 | `fd0c5087` | `Row` | `x` | `Softsign(x) = x / (1 +` |
| 206 | `2657af46` | `Row` | `y_hat(t) - y(t)` | `MSE(y_hat, y) = integral` |
| 207 | `811c9dc5` | `Row` |  | `L2 Sobolev loss` |
| 208 | `811c9dc5` | `Row` |  | `Spectral Convergence Loss` |
| 209 | `7dd4e88d` | `Row` | `integral` | `Characteristic Function MMD Loss` |
| 210 | `78354015` | `Row` | `-2*i * sin(w*d) / w**2` | `Huber'(x, d) (clipped linear)` |
| 211 | `d0ff2c44` | `Row` | `e**(-i*mu*w - (1/2)*sigma**2*w**2)` | `Normal(mu, sigma) PDF` |
| 212 | `9ef4da08` | `Row` | `lambda / (lambda + i*w)` | `Exponential(lambda) PDF` |
| 213 | `c2260e8b` | `Row` | `(1 + i*w/beta)**(-alpha)` | `Gamma(alpha, beta) PDF` |
| 214 | `b6a7fb8c` | `Row` | `(1 + 2*i*w)**(-k/2)` | `Chi-squared(k) PDF` |
| 215 | `6493ea67` | `Row` | `e**(-i*x0*w - gamma*` | `Cauchy(x0, gamma) PDF` |
| 216 | `49bebe79` | `Row` | `e**(-i*mu*w) / (1 + b**2*w**2)` | `Laplace(mu, b) PDF` |
| 217 | `3b287c09` | `Row` | `(e**(-i*w*a) - e**(-i*w*b)) / (i*w*(b - a))` | `Uniform(a, b) PDF` |
| 218 | `2ec7ab5d` | `Row` | `(sin(w*a/2) / (w*a/2))**2` | `Triangular(-a, a) PDF` |
| 219 | `ee11cee0` | `Row` | `e**(lambda * (e**(-i*w) - 1))` | `Poisson(lambda) PMF` |
| 220 | `0d45764a` | `Row` | `(1 - p + p*e**(-i*w))**n` | `Binomial(n, p) PMF` |
| 221 | `55052419` | `Row` | `p / (1 - (1-p)*e**(-i*w))` | `Geometric(p) PMF` |
| 222 | `8ad93703` | `Row` | `e**(-` | `Alpha-Stable(alpha, c) symmetric` |
| 223 | `49eaf8f8` | `Row` | `1F1(a; a+b; -i*w)` | `Beta(a, b) PDF` |
| 224 | `c2f89462` | `Row` | `(K_(nu/2)(sqrt(nu)*` | `Student-t(nu) PDF` |
| 225 | `069e657d` | `Row` | `2 * rect(w/(2*a)) / sqrt(a**2 - w**2)` | `J_0(a*t) (a > 0)` |
| 226 | `8055f8ab` | `Row` | `2*(-i)**n * T_n(w/a) * rect(w/(2*a)) / sqrt(a**2 - w**2)` | `J_n(a*t) (a > 0)` |
| 227 | `87a31fd8` | `Row` | `(pi / a) * rect(w / (2*a))` | `j_0(a*t) = sin(a*t)/(a*t)` |
| 228 | `cd3a1aa2` | `Row` | `(pi / a) * (-i)**n * P_n(w/a) * rect(w / (2*a))` | `j_n(a*t) (spherical Bessel)` |
| 229 | `58ba0ead` | `Row` | `2 * (-i)**n * j_n(w)` | `P_n(t) * rect(t/2) (Legendre)` |
| 230 | `b3fabdcc` | `Row` | `pi * (-i)**n * J_n(w)` | `T_n(t) / sqrt(1-t**2) * rect(t/2) (Chebyshev)` |
| 231 | `10090a0b` | `Row` | `(i*w - 1/2)**n / (i*w + 1/2)**(n+1)` | `L_n(t) * e**(-t/2) * H(t) (Laguerre)` |
| 232 | `dd341a25` | `Row` | `(2/(i*w)) * e**(-w**2 / (4*a**2))` | `erf(a*t)` |
| 233 | `07aee550` | `Row` | `Gamma(alpha) * (i*w)**(-alpha)` | `t**(alpha-1) * H(t) (0 < Re(alpha) < 1)` |
| 234 | `e65a27f6` | `Row` | `-(i*pi / w) * rect(w / (2*a))` | `Si(a*t)` |
| 235 | `90d064d6` | `Row` | `(1/2)*sqrt(pi/a)*(e**(-(w-b)**2/(4*a)) + e**(-(w+b)**2/(4*a)))` | `e**(-a*t**2) * cos(b*t)` |
| 236 | `4343afd1` | `Row` | `i * k * F(k)` | `grad f(x)` |
| 237 | `8c81f68b` | `Row` | `i * k . V_hat(k)` | `div V(x)` |
| 238 | `3088d291` | `Row` | `i * k x V_hat(k)` | `curl V(x) (R**3)` |
| 239 | `280c9438` | `Row` | `-` | `Laplacian f(x)` |
| 240 | `811c9dc5` | `Row` |  | `1 /` |
| 241 | `811c9dc5` | `Row` |  | `e**(-m*` |
| 242 | `085e7943` | `Row` | `V_hat_long = (k . V_hat)*k /` | `Helmholtz decomposition in k-space` |
| 243 | `82976246` | `Row` | `(i*w*I - A)**(-1) (for Hurwitz A)` | `e**(t*A) * H(t) (matrix exponential)` |
| 244 | `0316388a` | `Row` | `2*pi * delta(w)` | `1` |
| 245 | `dcc50940` | `Row` | `2*pi * i**n * delta^(n)(w)` | `t**n` |
| 246 | `aebbf546` | `Row` | `1/(i*w) + pi*delta(w)` | `H(t)` |
| 247 | `22a4158a` | `Row` | `T * sin(w*T/2) / (w*T/2)` | `rect(t / T)` |
| 248 | `9fb2c007` | `Row` | `T * (sin(w*T/2) / (w*T/2))**2` | `tri(t / T)` |
| 249 | `e487c7d2` | `Row` | `(pi / a) * e**(-a*` | `1 / (t**2 + a**2)` |
| 250 | `73c67ce8` | `Row` | `-i*pi * sign(w) * e**(-a*` | `t / (t**2 + a**2)` |
| 251 | `c875b841` | `Row` | `-i*pi * sign(w)` | `1 / t` |
| 252 | `450141b4` | `Row` | `1 / (a + i*w)` | `e**(-a*t) * H(t)` |
| 253 | `aeb78954` | `Row` | `sqrt(pi/a) * e**(-w**2 / (4*a))` | `e**(-a*t**2)` |
| 254 | `6d498a51` | `Row` | `pi * rect(w / (2*a))` | `sin(a*t) / t` |
| 255 | `83f9dcd3` | `Row` | `pi * a * tri(w / (2*a))` | `(sin(a*t) / t)**2` |
| 256 | `436ad0b5` | `Row` | `sqrt(pi/(2*a)) * (cos(w**2/(4*a)) + sin(w**2/(4*a)))` | `cos(a*t**2)` |
| 257 | `87d5415f` | `Row` | `sqrt(pi/(2*a)) * (cos(w**2/(4*a)) - sin(w**2/(4*a)))` | `sin(a*t**2)` |
| 258 | `e3c5829a` | `Row` | `-i*pi * e**(-` | `atan(a*t)` |
| 259 | `04f3d1a0` | `Row` | `(pi / a) * sech(pi*w / (2*a))` | `sech(a*t)` |
| 260 | `f2419e0d` | `Row` | `(pi*w / a**2) * csch(pi*w / (2*a))` | `sech(a*t)**2` |
| 261 | `d36ef86e` | `Row` | `-(i*pi / a) * csch(pi*w / (2*a))` | `tanh(a*t)` |
| 262 | `2bfd0326` | `Row` | `-(i*pi / a) * tanh(pi*w / (2*a))` | `csch(a*t)` |
| 263 | `ad933f69` | `Row` | `-(i*pi / a) * coth(pi*w / (2*a))` | `coth(a*t)` |
| 264 | `28f31914` | `Row` | `-(2*i / w) * K_0(` | `asinh(t) (tempered dist.)` |
| 265 | `dd341a25` | `Row` | `(2 / (i*w)) * e**(-w**2 / (4*a**2))` | `erf(a*t)` |
| 266 | `14ae7845` | `Row` | `2*pi*delta(w) - (2 / (i*w)) * e**(-w**2 / (4*a**2))` | `erfc(a*t)` |
| 267 | `99bdb8b7` | `Row` | `-i * sqrt(pi/a) * e**(-w**2/(4*a)) * erfi(b*w / (2*sqrt(a*(a+b**2))))` | `e**(-a*t**2) * erf(b*t)` |
| 268 | `74a502b8` | `Row` | `2 * K_0(a*` | `1 / sqrt(t**2 + a**2)` |
| 269 | `e67c8798` | `Row` | `pi * J_0(a*w)` | `1 / sqrt(a**2 - t**2) * rect(t / (2*a))` |
| 270 | `83e26b47` | `Row` | `(1/` | `ReLU (=ReLUActivation): max(0,z); z=ai*x+bi` |
| 271 | `83e26b47` | `Row` | `(1/` | `ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi` |
| 272 | `1e881c21` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SLU)` | `SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi` |
| 273 | `f74ba1b5` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ReSP)` | `ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi` |
| 274 | `8fb380a9` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PReNU` | `PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi` |
| 275 | `0e082bcc` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for NLReLU` | `NLReLU: log(a*max(0,z)+1); z=ai*x+bi` |
| 276 | `be91c673` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SineReLU` | `SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi` |
| 277 | `9eb8f48a` | `Row` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for MinSin` | `MinSin: sin(z) if z>=0 else z; z=ai*x+bi` |
| 278 | `08fc18f5` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for VLU` | `VLU: max(0,z)+a*sin(b*z); z=ai*x+bi` |
| 279 | `5c2d3289` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for SoftModT)` | `SoftModT: z*tanh(z/a); z=ai*x+bi` |
| 280 | `748574cb` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for SigLU)` | `SigLU: z if z>=0 else tanh(z); z=ai*x+bi` |
| 281 | `247fa8d4` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SaRa` | `SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi` |
| 282 | `2cef443b` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for REU` | `REU: z if z>=0 else a*z*exp(z); z=ai*x+bi` |
| 283 | `1bd326af` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ADA` | `ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi` |
| 284 | `110d0e61` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LADA` | `LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi` |
| 285 | `cfc9e719` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for OAF)` | `OAF: max(0,z)+z*sigma(z); z=ai*x+bi` |
| 286 | `f0b208f9` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FlattedTSwish)` | `FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi` |
| 287 | `deffc7e9` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePU` | `RePU: z**p if z>=0 else 0; z=ai*x+bi` |
| 288 | `739175db` | `Row` | `-2*i * (Ci(` | `LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage)` |
| 289 | `ea61986c` | `Row` | `gain * e**(-i*w*alpha) * (pi*delta(w) - i*pi*beta*csch(pi*beta*w))` | `Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta)` |
| 290 | `27e2b44c` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GainSigmoidActivation)` | `GainSigmoidActivation: gain/(1+alpha*exp(-beta*x))` |
| 291 | `f6c732cd` | `Row` | `(gain/` | `Tanh / TanhActivation: gain*tanh(a*x+b)` |
| 292 | `f6c732cd` | `Row` | `(gain/` | `ArcTanActivation: gain*atan(a*x+b)` |
| 293 | `79fbdb3f` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SigmoidAlgebraic)` | `SigmoidAlgebraic: sigma(t)` |
| 294 | `80750fca` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TripleStateSigmoidActivation)` | `TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` |
| 295 | `5b0690fd` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SRSActivation` | `SRSActivation: x/(x/a+exp(-x/b))` |
| 296 | `49b1c809` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SCActivation)` | `SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a` |
| 297 | `395da5df` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for HexpoActivation` | `HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1)` |
| 298 | `79c982a4` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SincSigmoid)` | `SincSigmoid: sin(sigma(x))/sigma(x)` |
| 299 | `06dacc01` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SigmoidGumbelActivation)` | `SigmoidGumbelActivation: sigma(x)*exp(-exp(-x))` |
| 300 | `dad1a011` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for NewSigmoidActivation)` | `NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x))` |
| 301 | `e01db8d4` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RootASigmoidActivation)` | `RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x)))` |
| 302 | `ce279ab1` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LogLogActivation` | `LogLogActivation / Gompertz: exp(-exp(-x))` |
| 303 | `a16994de` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for CLogLogActivation` | `CLogLogActivation: 1-exp(-exp(-x))` |
| 304 | `1fd12cc1` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for CLogLogMActivation` | `CLogLogMActivation: 1-sc*exp(-pw*exp(-x))` |
| 305 | `44700517` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SechSigActivation)` | `SechSigActivation: (x+1/cosh(x))*sigma(x)` |
| 306 | `f718a66f` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PSechSigActivation)` | `PSechSigActivation: (x+a/cosh(x+a))*sigma(x)` |
| 307 | `a99d2ef1` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TanhSigActivation)` | `TanhSigActivation: (x+tanh(x))*sigma(x)` |
| 308 | `6fbdd1d9` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PTanhSigActivation)` | `PTanhSigActivation: (x+a*tanh(x+a))*sigma(x)` |
| 309 | `3fc8d572` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MSAF)` | `MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3)` |
| 310 | `99bb1550` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RootSigActivation` | `RootSigActivation: a*x/(1+sqrt(1+(a*x)**2))` |
| 311 | `8840bb39` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for VariantRootSigActivation` | `VariantRootSigActivation: x/(abs(x)+a)` |
| 312 | `0fc228aa` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for StretchedExponential)` | `StretchedExponential: exp(-abs(x)**beta)` |
| 313 | `ed60f655` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for BetaSoftplus)` | `BetaSoftplus: log(1+exp(bb*x))/bb` |
| 314 | `deb9e49f` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AlgebraicSigmoid)` | `AlgebraicSigmoid: x/sqrt(1+x**2)` |
| 315 | `d19532a9` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for S3)` | `S3: sigma(x) if x<0 else x/(1+abs(x))` |
| 316 | `51893036` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for S4)` | `S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x)` |
| 317 | `33762772` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SILU)` | `SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta)` |
| 318 | `3b9ff299` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for GainSILUActivation` | `GainSILUActivation: x*gain/(1+alpha*exp(-beta*x))` |
| 319 | `42169198` | `Row` | `-e**(-w**2/2)*(1 + w**2)/w**2 + i*pi*delta'(w) (tempered distribution)` | `GELU / GELUActivation (erf): x*Phi(u)` |
| 320 | `356d00f0` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for GELUActivation)` | `GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3)))` |
| 321 | `a9496c32` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GELUActivation)` | `GELUActivation (sigmoid approx): x*sigma(1.702*x)` |
| 322 | `b5fda97d` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SGELUActivation` | `SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2)))` |
| 323 | `6237d528` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for CaLUActivation` | `CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b` |
| 324 | `a9d7184d` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LaLUActivation` | `LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b` |
| 325 | `c794a2f8` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for CoLUActivation` | `CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b` |
| 326 | `b160a64c` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TripleStateSwishActivation)` | `TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` |
| 327 | `5be3fb33` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GeneralizedSwishActivation)` | `GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b` |
| 328 | `7d738c2a` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ExponentialSwishActivation)` | `ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b` |
| 329 | `2344409e` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for DerivativeSigmoidActivation)` | `DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b` |
| 330 | `deb67e32` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for GiSHActivation` | `GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b` |
| 331 | `056a298d` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for LogishActivation)` | `LogishActivation: z*log(1+sigma(z)); z=a*x+b` |
| 332 | `418b01a3` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LogLogishActivation` | `LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b` |
| 333 | `bd47cead` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ExpExpishActivation` | `ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b` |
| 334 | `9b67597e` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SelfArctanActivation` | `SelfArctanActivation: z*atan(z); z=a*x+b` |
| 335 | `d02f1435` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PLogishActivation)` | `PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b` |
| 336 | `37b1dff1` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for PhishActivation)` | `PhishActivation: z*tanh(z*Phi(z)); z=a*x+b` |
| 337 | `23d0ea43` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SuishActivation` | `SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b` |
| 338 | `874d5b8a` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TSReLUActivation)` | `TSReLUActivation: z*tanh(sigma(z)); z=a*x+b` |
| 339 | `d84966e2` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for TBSReLUActivation)` | `TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b` |
| 340 | `488dbc4d` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for LogSigmoidActivation)` | `LogSigmoidActivation: log(sigma(z)); z=a*x+b` |
| 341 | `fb4e063e` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for dSiLUActivation)` | `dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b` |
| 342 | `caed0451` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for DoubleSiLUActivation)` | `DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b` |
| 343 | `2569b4fb` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MSiLUActivation)` | `MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b` |
| 344 | `51a9224e` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TSiLUActivation)` | `TSiLUActivation: tanh(z*sigma(z)); z=a*x+b` |
| 345 | `b20046ef` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ASiLUActivation)` | `ASiLUActivation: atan(z*sigma(z)); z=a*x+b` |
| 346 | `6e327f0e` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SwATActivation)` | `SwATActivation: z*sigma(atan(z)); z=a*x+b` |
| 347 | `3c38bc7a` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for RSechActivation)` | `RSechActivation: z/cosh(z); z=a*x+b` |
| 348 | `bfea9dc1` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for LiSHTActivation)` | `LiSHTActivation: z*tanh(z); z=a*x+b` |
| 349 | `fceb31e7` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SoftPlusActivation)` | `SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b` |
| 350 | `2a9a64ab` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SmishActivation)` | `SmishActivation: a*zz*tanh(log(1+sigma(b*zz)))` |
| 351 | `1919e374` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MishActivation)` | `MishActivation: z*tanh(log(1+exp(z))); z=a*x+b` |
| 352 | `7d237b6d` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhExpActivation)` | `TanhExpActivation: z*tanh(exp(z)); z=a*x+b` |
| 353 | `ec4a43f3` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SerfActivation)` | `SerfActivation: z*erf(log(1+exp(z))); z=a*x+b` |
| 354 | `9e161700` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EANAFActivation` | `EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b` |
| 355 | `522742a2` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SinSigActivation)` | `SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b` |
| 356 | `9e8fc8bb` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SiELUActivation)` | `SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b` |
| 357 | `c3864b3e` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MaxSig)` | `MaxSig: max(x, sigma(x))` |
| 358 | `5514a2fe` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ThLU)` | `ThLU: x if x >= 0 else tanh(x/2)` |
| 359 | `5dfd67de` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for DiffELU` | `DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x))` |
| 360 | `e644ae84` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SELU` | `SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326` |
| 361 | `52ae224c` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RSigELU)` | `RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1` |
| 362 | `8a1a6d46` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RSigELUD)` | `RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1` |
| 363 | `416665b2` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for HardReLUE` | `HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1` |
| 364 | `8ebf6aea` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ELiSH)` | `ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x)` |
| 365 | `bbc00541` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for HardELiSH` | `HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1)` |
| 366 | `366eb96b` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for LSReLU` | `LSReLU: x/(1+\` |
| 367 | `816976a3` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for EACU)` | `EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \` |
| 368 | `dbcd5e32` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for LReLU` | `LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0` |
| 369 | `ec75f345` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for IpLU` | `IpLU: x for x >= 0 else 1/(1+\` |
| 370 | `db4c123d` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PoLU` | `PoLU: x for x >= 0 else (1-x)**(-a)` |
| 371 | `eac655c7` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for SoftmaxActivation` | `SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k)` |
| 372 | `37227a4d` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for BetaSoftmaxActivation` | `BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k)` |
| 373 | `ee2ee7a1` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for SoftMax2d` | `SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map` |
| 374 | `aafd8359` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for SoftMin` | `SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k)` |
| 375 | `54a52b49` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for LogSumExp` | `LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x)` |
| 376 | `fa396897` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Sparsemax` | `Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\` |
| 377 | `adca4b39` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Entmax1_5` | `Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1` |
| 378 | `b2d4a964` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for EntmaxBisect` | `EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection)` |
| 379 | `d187247b` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SQMAX` | `SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10)` |
| 380 | `28ee269f` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SoftPlus)` | `SoftPlus: ln(1 + e**x)` |
| 381 | `cff427ac` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for Exponential` | `Exponential: e**(-x)` |
| 382 | `fcabff5b` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for ETanh)` | `ETanh: a*e**x*tanh(x)` |
| 383 | `14bda425` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Symexp` | `Symexp: sign(x)*(e**\` |
| 384 | `3c2e0336` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for LAF` | `LAF: 1 + sign(x)*ln(\` |
| 385 | `d6171010` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for LogCosh)` | `LogCosh: ln(cosh(x))` |
| 386 | `fe87b8cc` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GudermannianFunction` | `GudermannianFunction: (2/pi)*atan(sinh(x))` |
| 387 | `4ea68c16` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Arctid` | `Arctid: atan(x)**2 - x` |
| 388 | `d8e90ac7` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for CombHSine` | `CombHSine: sinh(a*x) + asinh(a*x)` |
| 389 | `f27d2796` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ModifiedArcSinh` | `ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\` |
| 390 | `20235dd9` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for HyperSinh` | `HyperSinh: sinh(x)/3 for x > 0 else x**3/4` |
| 391 | `b524ae19` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for HcLSH)` | `HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x` |
| 392 | `1923301f` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for HybridReLUSigmoid)` | `HybridReLUSigmoid: relu(x) + x*sigma(x)` |
| 393 | `8a3baf94` | `Row` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for Snake` | `Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha` |
| 394 | `a3ed4849` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SBAF` | `SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1)` |
| 395 | `4a6a41ab` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PUAF` | `PUAF: \` |
| 396 | `d05c53be` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ArandaOrdaz` | `ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a)` |
| 397 | `ebdfc72d` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for PMAF` | `PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4)` |
| 398 | `442136d7` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for PRBF` | `PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \` |
| 399 | `0d24ab59` | `Row` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for Polyexp` | `Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i` |
| 400 | `84a3ae70` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for Wave` | `Wave: (1 - x**2)*e**(-a*x**2)` |
| 401 | `c2061bd2` | `Row` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for NCU` | `NCU: x - x**3` |
| 402 | `41382a60` | `Row` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for SPOCU` | `SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3` |
| 403 | `4c8f3777` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for Probit` | `Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x)` |
| 404 | `f612f33e` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Logit` | `Logit: ln(x/(1-x))` |
| 405 | `e825e889` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SmoothHardTanh)` | `SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta` |
| 406 | `c85b74b6` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for NIPUNA)` | `NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0` |
| 407 | `32cbcd15` | `Row` | `pi * rect(w / 2)` | `Sinc: sin(pi*x)/(pi*x), f(0)=1` |
| 408 | `425c7968` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for MexicanHatTanh)` | `MexicanHatTanh: tanh(x)*cos(omega*x)` |
| 409 | `2b30dc8a` | `Row` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for WaveletActivation` | `WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t)` |
| 410 | `aeb044a7` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for UniversalQuantumActivation)` | `UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u}` |
| 411 | `f3864802` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MultiQuadratic` | `MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e]` |
| 412 | `9fb9091c` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for InverseMultiQuadratic` | `InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e]` |
| 413 | `101a864d` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ChaoticActivations)` | `ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1)` |
| 414 | `3255ce96` | `Row` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ChaoticActivations` | `ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim)` |
| 415 | `3255ce96` | `Row` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ChaoticActivations` | `ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim)` |
| 416 | `f582304b` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for ECTR)` | `ECTR: mode regular: max(tanh(ln(\` |
| 417 | `437338b4` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for KDAC)` | `KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w)` |
| 418 | `caa9455e` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for kWTA` | `kWTA: x_i if i in topk(x, k, dim) else 0` |
| 419 | `fc94b76c` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for VBAF` | `VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim)` |
| 420 | `d4fe18e0` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for VAFSplineInterpolationAF)` | `VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i` |
| 421 | `f8ca6a76` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for DY_ReLU` | `DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i` |
| 422 | `1e9270f8` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RandNNAcT)` | RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \ |
| 423 | `cbb87128` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for KernelAcT` | `KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function)` |
| 424 | `1a6523a3` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for EIS_General)` | `EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed` |
| 425 | `a06e22e9` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for EIS1)` | `EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6)` |
| 426 | `886bbe8a` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for EIS2)` | `EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6)` |
| 427 | `f266bd8d` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EIS3` | `EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6)` |
| 428 | `65f5e86f` | `Row` | `fractional-order symbol (i*w)**alpha * F_base(w) for FractionalAdaptiveAF` | `FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k` |
| 429 | `5bfc1046` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalSoftPlus)` | `FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z))` |
| 430 | `a4ea470b` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for FractionalTanh)` | `FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z)` |
| 431 | `701c0236` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalSILU1)` | `FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0)` |
| 432 | `581e1b05` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalSILU2)` | `FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z)` |
| 433 | `a15d6384` | `Row` | `fractional-order symbol (i*w)**alpha * F_base(w) for FractionalGELU1` | `FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2)))` |
| 434 | `a45d683d` | `Row` | `fractional-order symbol (i*w)**alpha * F_base(w) for FractionalGELU2` | `FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z)` |
| 435 | `36424cde` | `Row` | `fractional-order symbol (i*w)**alpha * F_base(w) for FractionalELU` | `FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1)` |
| 436 | `9aa56730` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalALU)` | `FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale` |
| 437 | `dac3fe61` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FractionalReLU` | `FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element` |
| 438 | `27fc22cf` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FractionalLReLU` | `FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5` |
| 439 | `89be143b` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FractionalPReLU` | `FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5` |
| 440 | `37dd5d0c` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ApproxFractionalALU)` | `ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element` |
| 441 | `df788dbb` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for LAAF)` | `LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused` |
| 442 | `1a6d1855` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for NeuronAdaptiveAF)` | `NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d` |
| 443 | `5c58c9fb` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SpecialNAF)` | `SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f` |
| 444 | `55678015` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MTLU` | `MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i)` |
| 445 | `bce547b6` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for CPN)` | `CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call)` |
| 446 | `f25e05d0` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for Variant_CPN)` | `Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU)` |
| 447 | `364f56f8` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for LuTU` | `LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s` |
| 448 | `e61f536e` | `Row` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for Variant_LuTU` | `Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j` |
| 449 | `0432197d` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Maxout` | `Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1)` |
| 450 | `bcdd9086` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Maxout_` | `Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0)` |
| 451 | `74b2839b` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ABU` | `ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N)` |
| 452 | `ce075668` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MoGU_` | `MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0)` |
| 453 | `7d440fc1` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for MinMaxABU` | `MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a` |
| 454 | `b97084f7` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for TCA` | `TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i` |
| 455 | `82ef4cdd` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for TCAv2` | `TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i` |
| 456 | `38e3450d` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for APAF` | `APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization)` |
| 457 | `b0013270` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GABU)` | `GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i` |
| 458 | `2caa9db5` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for DeepKroneckerNN` | `DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i` |
| 459 | `ca395a3c` | `Row` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for RowdyAF` | `RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j` |
| 460 | `93b3d7eb` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SLAF` | SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i |
| 461 | `4c9d4c32` | `Row` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for ChPAF` | `ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i` |
| 462 | `b47ab31b` | `Row` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for LPAF` | `LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i` |
| 463 | `87321fef` | `Row` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for HPAF` | `HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i` |
| 464 | `06d7331d` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for MoGU` | `MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i` |
| 465 | `d2e92025` | `Row` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for FourierSeries` | `FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency)` |
| 466 | `aec98bb7` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PAU` | `PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i` |
| 467 | `7f8bcb9c` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SafePAU` | `SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i))` |
| 468 | `0fb25277` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RPAU` | `RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b` |
| 469 | `02e862d3` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ERA` | `ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator)` |
| 470 | `60a0049d` | `Row` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for OPAU` | `OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i)` |
| 471 | `7e4e3ac7` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SafeOPAU` | `SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU)` |
| 472 | `dae90816` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ARBF` | `ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate)` |
| 473 | `58659522` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PGELU` | `PGELU: y = x*Phi(x/a), per-element a` |
| 474 | `a53db238` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for GEU` | `GEU: y = Phi(x/a), per-element a (Gaussian error unit)` |
| 475 | `8fec9519` | `Row` | `fractional-order symbol (i*w)**alpha * F_base(w) for SGT` | `SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents` |
| 476 | `3d8064c9` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for MeLU` | `MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j` |
| 477 | `c3ec1726` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for APLU` | `APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s` |
| 478 | `1442cd43` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for APALU` | `APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i` |
| 479 | `a5d65137` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SPLASH` | `SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s` |
| 480 | `9bb5d3d2` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for MBA` | `MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases)` |
| 481 | `270f1867` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SIAF` | `SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element)` |
| 482 | `d4d0c6bd` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SplineInterpolationAF)` | `SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF)` |
| 483 | `3a35df01` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TruG)` | `TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned` |
| 484 | `de2bf2bc` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ARiA` | `ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params` |
| 485 | `579c5b19` | `Row` | `fractional-order symbol (i*w)**alpha * F_base(w) for MWF` | `MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d` |
| 486 | `439e1aa2` | `Row` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ExpCos` | `ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered)` |
| 487 | `f0e202d5` | `Row` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for AdaptiveGabor` | `AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi` |
| 488 | `878212ec` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for IterativeRefractoryReLU` | `IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l` |
| 489 | `c51b65bf` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for RefractoryReLU` | `RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t` |
| 490 | `115e47de` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for OGAB` | `OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear` |
| 491 | `ff12117a` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for RationalTanh5_4)` | `RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant)` |
| 492 | `efacd6d2` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for AdACT` | `AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0)` |
| 493 | `420de38f` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MetaACON)` | `MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16` |
| 494 | `067b0f36` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for PReLU` | `PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU)` |
| 495 | `a94dd355` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FunPReLU` | `FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m)` |
| 496 | `80036698` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SAU` | `SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel` |
| 497 | `bfe5b644` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SMU` | `SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2` |
| 498 | `fac0c1c5` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ErfReLU` | `ErfReLU: x if x>=0 else a*erf(x)` |
| 499 | `19891205` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RMAF)` | `RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed` |
| 500 | `ad1f0775` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for PVLU` | `PVLU: relu(x) + a*sin(b*x)` |
| 501 | `6ef55612` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for HexaReLU` | `HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar` |
| 502 | `465acde2` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for NParameterSplineReLU` | `NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar` |
| 503 | `a0923de2` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SoftExponential` | `SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code)` |
| 504 | `fb424ac1` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PDELU` | `PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned` |
| 505 | `fd27f3f4` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EDELU` | `EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned` |
| 506 | `af1e241c` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for PELU` | `PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned` |
| 507 | `6bfe5e1e` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AdaptiveCombinationReLU)` | `AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x)` |
| 508 | `2b51401b` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePSKU` | `RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent)` |
| 509 | `1b57e2b0` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePSHU` | `RePSHU: 2*x - RePSKU(x) if x>=b else 0` |
| 510 | `8cad1eae` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePSU` | `RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned` |
| 511 | `92f23edd` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PFPLUS` | `PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside` |
| 512 | `a8972197` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for ReLTanh)` | `ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5]` |
| 513 | `46b14a68` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for BLU` | `BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1)` |
| 514 | `6d434e53` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ReBLU` | `ReBLU: BLU(x) if x>0 else 0` |
| 515 | `0b54ce83` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for AOAF` | `AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed` |
| 516 | `4adc47fa` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for DReLU` | `DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x` |
| 517 | `9054d5f3` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ChaoticReLU` | `ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s)` |
| 518 | `60db1b18` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AELU)` | `AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar` |
| 519 | `6a45ab0b` | `Row` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for SAVEInspiredSin` | `SAVEInspiredSin: a*sin(b*x+c)` |
| 520 | `65d03a9d` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SAVEInspiredExp` | `SAVEInspiredExp: a*e**(b*x)` |
| 521 | `124d67ce` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SAVEInspiredPow` | `SAVEInspiredPow: a*x**(1-b)` |
| 522 | `2f916d31` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredPowReLU` | `SAVEInspiredPowReLU: a*relu(x)**b` |
| 523 | `478f6632` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SAVEInspiredExpSig)` | `SAVEInspiredExpSig: e**x/(1+e**(-a*x))` |
| 524 | `6abc7f71` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredLinDiv` | `SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d))` |
| 525 | `0e93313f` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredFuncReLU` | `SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations` |
| 526 | `1ba2e3bf` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredReluFunc` | `SAVEInspiredReluFunc: relu(f_1(x)*f_2(x))` |
| 527 | `e8332109` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AdaptiveSigmoid)` | `AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2` |
| 528 | `b3cf6228` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ASSF)` | `ASSF: sigma(a*x)` |
| 529 | `c6b8f7a6` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhSoft)` | `TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped)` |
| 530 | `75d3e28f` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TanhSoft1)` | `TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1` |
| 531 | `fc66fdf6` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhSoft2)` | `TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8` |
| 532 | `d86486b3` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhSoft3)` | `TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1` |
| 533 | `f3ceabd0` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PSF)` | `PSF: sigma(x)**m` |
| 534 | `5eb09e01` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GRA` | `GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8` |
| 535 | `6c93ee0f` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for TunedSoftmax` | `TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x)` |
| 536 | `822dea17` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for LNORM` | `LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim` |
| 537 | `204a2d96` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for GLSoftmax` | `GLSoftmax: softmax(LNORM(x)) over dim` |
| 538 | `3520e72b` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PNORM` | `PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim` |
| 539 | `55a771c2` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for GPSoftmax` | `GPSoftmax: softmax(PNORM(x)) over dim` |
| 540 | `7f66e9ec` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for FunctionalSoftMax` | `FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8)` |
| 541 | `f3c32ff7` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MSRF` | `MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus)` |
| 542 | `03102271` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for StepPlus` | `StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus)` |
| 543 | `273de092` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for BipolarPlus` | `BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus)` |
| 544 | `bbcd614b` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SReLUPlus` | `SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned` |
| 545 | `de55ac3d` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for TSAFPlus` | `TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned` |
| 546 | `08cdfe83` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for HardShrinkPlus` | `HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned` |
| 547 | `6f8efcb6` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MeLUPlus` | `MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned` |
| 548 | `d0288c5d` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ELUPlus` | `ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed` |
| 549 | `0a7433bf` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SignReLU` | `SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps)` |
| 550 | `d3b62823` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SignReLUPlus` | `SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps)` |
| 551 | `0125c676` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MishPlus` | `MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps)` |
| 552 | `d7ea9f47` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AdaptiveSwish)` | `AdaptiveSwish: x*sigma(a*x) (uses ASSF)` |
| 553 | `8ab13c17` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ACON_B)` | `ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x` |
| 554 | `28a8ad22` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ACORN_C)` | `ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x` |
| 555 | `f6f1510d` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PATS)` | `PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned` |
| 556 | `d7577863` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for AQuLU` | `AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6)` |
| 557 | `ad1dd348` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SinLU)` | `SinLU: (x + a*sin(b*x))*sigma(x)` |
| 558 | `e49885b8` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ErfAct` | `ErfAct: x*erf(a*e**(b*x))` |
| 559 | `1247560b` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for PSerf` | `PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded)` |
| 560 | `579a30eb` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Swim` | `Swim: 0.5*x*(1 + a*x/sqrt(1+x**2))` |
| 561 | `e3b037ed` | `Row` | `2D complex-plane / Wirtinger Fourier transform F(k_x, k_y) for ComplexActivation` | `ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase` |
| 562 | `fde4a182` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ModReLU` | `ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned` |
| 563 | `75bb1710` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for zReLU` | `zReLU: z if 0<=arg(z)<=pi/2 else 0` |
| 564 | `94dfe34b` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexSigmoid)` | `ComplexSigmoid: 1/(1+e**(-z)) (holomorphic)` |
| 565 | `680dab42` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for ComplexTanh)` | `ComplexTanh: sinh(z)/cosh(z) (holomorphic)` |
| 566 | `ed21afae` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexSiLU)` | `ComplexSiLU: z*sigma(z) (holomorphic)` |
| 567 | `261edb83` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexSoftplus)` | `ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold)` |
| 568 | `89767e80` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexMish)` | `ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus)` |
| 569 | `76947868` | `Row` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for ComplexGELU)` | `ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option)` |
| 570 | `05891304` | `Row` | `2D complex-plane / Wirtinger Fourier transform F(k_x, k_y) for ComplexSoftsign` | `ComplexSoftsign: z/(1+abs(z))` |
| 571 | `61dc58f9` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexGLU)` | `ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b)` |
| 572 | `6c131ef9` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexLogSigmoid)` | `ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log)` |
| 573 | `f2fe4f7b` | `Row` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ComplexSinc` | `ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire)` |
| 574 | `7c4e9e6d` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for ComplexSoftmax` | `ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept)` |
| 575 | `75484a11` | `Row` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for ComplexLogSoftmax` | `ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0)` |
| 576 | `058b0910` | `Row` | `2D complex-plane / Wirtinger Fourier transform F(k_x, k_y) for ComplexCustomStringActivationLayer` | `ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k` |
| 577 | `76703683` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ConvolutionActivation` | `ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out)` |
| 578 | `30c60b20` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GatedLinearUnits` | `GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f)` |
| 579 | `4cef9a7f` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GLUActivation` | `GLUActivation: f1(x1)*f2(x2)` |
| 580 | `70c610ad` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GTUActivation)` | `GTUActivation: tanh(x1)*sigma(x2)` |
| 581 | `dc0b0985` | `Row` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ReGLUActivation` | `ReGLUActivation: x1*relu(x2)` |
| 582 | `bfdd0b87` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GEGLUActivation` | `GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable)` |
| 583 | `4e4d2098` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SwiGLUActivation)` | `SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable)` |
| 584 | `e3ada266` | `Row` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EGLUActivation` | `EGLUActivation: x1*e**(-x2**2)` |
| 585 | `7b0bb45e` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for LiGLUActivation` | `LiGLUActivation: x1*x2 (bilinear)` |
| 586 | `2b20dff1` | `Row` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SEGLUActivation)` | `SEGLUActivation: sigma(x1)*e**(x2)` |
| 587 | `1d010f52` | `Row` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for CustomStringActivationLayer` | `CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k` |
| 588 | `e49e3b52` | `Row` | `2*pi * sum_(k=0..n) a_k * i**k * delta^(k)(w)` | `sum_(k=0..n) a_k * t**k (on R)` |
| 589 | `b6ddea57` | `Row` | `2 * i**n * d^n/dw^n (sin(w)/w)` | `t**n * rect(t / 2)` |
| 590 | `5a8e2947` | `Row` | `2 * (-i)**n * j_n(w) (spherical Bessel)` | `Legendre P_n(t) * rect(t / 2)` |
| 591 | `b3fabdcc` | `Row` | `pi * (-i)**n * J_n(w)` | `Chebyshev T_n(t) / sqrt(1-t**2) * rect(t / 2)` |
| 592 | `7cd5a36c` | `Row` | `sqrt(2*pi) * (-i)**n * H_n(w) * e**(-w**2 / 2)` | `Hermite H_n(t) * e**(-t**2 / 2)` |
| 593 | `10090a0b` | `Row` | `(i*w - 1/2)**n / (i*w + 1/2)**(n+1)` | `Laguerre L_n(t) * e**(-t/2) * H(t)` |
| 594 | `981ec255` | `Row` | `IFFT(FFT(p) * FFT(q)) in O(N log N)` | `Polynomial multiplication p(t)*q(t) via FFT` |
| 595 | `7ce9fa51` | `Row` | `U(k) = rho_hat(k) /` | `Poisson equation Laplacian u = -rho` |
| 596 | `e36da3c2` | `Row` | `U(k) = F(k) / (` | `Helmholtz equation (Laplacian + k0**2) u = -f` |
| 597 | `2ee9eb22` | `Row` | `U(t, k) = U(0, k) * e**(-alpha *` | `Heat equation du/dt = alpha * Laplacian u` |
| 598 | `756a4204` | `Row` | `U(t, k) = U(0,k)*cos(c*` | `Wave equation d2u/dt2 = c**2 * Laplacian u` |
| 599 | `6e5b5a4b` | `Row` | `U(t, k) = U(0, k) * e**(-i *` | `Schrodinger i*du/dt = -(1/2)*Laplacian u` |
| 600 | `5c18cb04` | `Row` | `F_1D{R f(theta, .)}(w) = F_nD(w * theta)` | `Radon Transform R f(theta, s) (Fourier Slice)` |
| 601 | `922564d2` | `Row` | `F: S(R**n) -> S(R**n) is a topological isomorphism` | `Schwartz space S(R**n)` |
| 602 | `316ba4ca` | `Row` | `F: L**2 -> L**2 is unitary up to (2*pi)**(n/2)` | `L**2(R**n) (Plancherel)` |
| 603 | `fbe6b138` | `Row` | `<F{T}, phi> = <T, F{phi}>` | `Tempered distributions S'(R**n)` |
| 604 | `97df6bf2` | `Row` | `f in H**s <=> (1 +` | `Sobolev space H**s(R**n)` |
| 605 | `c875b841` | `Row` | `-i*pi * sign(w)` | `P.V.(1 / x)` |
| 606 | `fd0c5087` | `Row` | `x` |  |
| 607 | `90be776b` | `Row` | `X_hat[k_1..k_r] = sum x[n_1..n_r] * prod_m e**(-2*pi*i*k_m*n_m/N_m)` | `nD Tensor FFT over axes (d_1..d_r)` |
| 608 | `382216ff` | `Row` | `commutes with FFT along other modes` | `Mode-m Tensor-Matrix product + FFT` |
| 609 | `befa36e8` | `Row` | `spectral expansion f = sum_j <f, phi_j> * phi_j, Laplacian phi_j = -lambda_j * phi_j` | `Covariant Laplacian on compact manifold M` |
| 610 | `ff61ecb7` | `Row` | `C = F* * diag(FFT(c)) * F (diagonalized by DFT matrix F)` | `Circulant matrix C(c)` |
| 611 | `c4a4cbef` | `Row` | `diagonalized by 2D DFT` | `Block-circulant BCCB matrix` |
| 612 | `90adc325` | `Row` | `embed in 2N circulant -> O(N log N) via FFT` | `Toeplitz matrix-vector product T*v` |
| 613 | `e001f6cc` | `Row` | `(i*w*I - A)**(-1) (resolvent for Hurwitz A)` | `e**(t*A) * H(t)` |
| 614 | `f2639d78` | `Row` | `H(i*w) = C * (i*w*I - A)**(-1) * B + D` | `LTI system y = C * e**(t*A) * B * H(t) + D*delta(t)` |
| 615 | `2c8eb8b1` | `Row` | `2D DFT I_hat(u, v) = sum_x sum_y I(x,y)*e**(-2*pi*i*(u*x/M + v*y/N))` | `2D Image / Kernel I(x, y)` |
| 616 | `b887373c` | `Row` | `f_hat(k) = sum_(n=0..N-1) f(n) * e**(-2*pi*i*k*n/N)` | `Finite Fourier Transform on Z/N Z` |
| 617 | `e744c1bd` | `Row` | `sum_(n=0..p-1) e**(2*pi*i*a*n**2/p)` | `Quadratic Gauss sum g(a; p)` |
| 618 | `34eee1a9` | `Row` | `sum_(1<=a<=q, gcd(a,q)=1) e**(2*pi*i*a*n/q)` | `Ramanujan sum c_q(n)` |
| 619 | `823ccb59` | `Row` | `tau(chi) = sum_(a=1..q) chi(a) * e**(2*pi*i*a/q)` | `Gauss sum of Dirichlet character chi` |
| 620 | `7fa192ff` | `Row` | `sum_n e**(-pi*t*n**2) = (1/sqrt(t)) * sum_k e**(-pi*k**2/t)` | `Theta function modularity (Poisson summation)` |
| 621 | `9e10862f` | `Row` | `M[f](s) = integral(0..inf) x**(s-1)*f(x) dx = F{f(e**u)}(i*s)` | `Mellin-Fourier transform on R_+^*` |
| 622 | `92034693` | `Row` | `X(e**(i*w)) = sum_(n=-inf..inf) x[n] * e**(-i*w*n)` | `DTFT of x[n]` |
| 623 | `149abfba` | `Row` | `e**(-i*w*n0)` | `DTFT of delta[n - n0]` |
| 624 | `e40c292c` | `Row` | `a` | `DTFT of a**n * u[n] (` |
| 625 | `f73bc211` | `Row` | `e**(-i*w*(N-1)/2) * sin(w*N/2) / sin(w/2)` | `DTFT of rect_N[n] (0 <= n < N)` |
| 626 | `c2c28664` | `Row` | `X(z)` | `Z-Transform on unit circle z = e**(i*w)` |
| 627 | `7d53bb85` | `Row` | `f_hat(u) = sum_(x in F_2**n) f(x) * (-1)**(u . x)` | `Walsh-Hadamard Transform on F_2**n` |
| 628 | `a9cc3c5b` | `Row` | `X_t = integral(-inf..inf) e**(i*w*t) dZ(w), E[` | `Stationary process X_t (Cramer spectral rep.)` |
| 629 | `8fe274af` | `Row` | `E[e**(i*w*X_t)] = e**(t * psi(w)) (Levy-Khintchine formula)` | `Levy process characteristic exponent` |
| 630 | `091fc5a2` | `Row` | `spectral density S(w) ~` | `Fractional Brownian Motion H in (0,1)` |


### Part P04 — SENTINEL ACTIVATION LIBRARY (INVERSE SPECTRA)  (leaves 631..634)


#### P04.C01 Activation Inverse Rules  (leaves 631..634, 4 leaves)

| ord | key | kind | expression | inverse fourier transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 631 | `8f79f911` | `Row` | `Tempered spectrum F{ReLU_family}(w)` | `exact piecewise linear/ReLU activation (Cesaro-regularized at kink z=0)` |
| 632 | `c8df2ef9` | `Row` | `Tempered spectrum F{Sigmoid_family}(w)` | `exact smooth sigmoid/tanh/softplus activation via contour/residue poles at w = i*n` |
| 633 | `f6485bf0` | `Row` | `Bandlimited activation spectrum F(w)*rect(w/(2*W))` | `Gibbs-oscillating approximation; Fejer window (1-\|w\|/W) restores positivity/monotonicity` |
| 634 | `6f66b079` | `Row` | `Windowed STFT/FFT activation spectrum` | `overlap-add IFFT reconstruction with O(N log N) complexity` |


### Part P05 — POLYNOMIAL, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND  (leaves 635..645)


#### P05.C01 Inverse Spectral Transforms across Advanced Domains  (leaves 635..645, 11 leaves)

| ord | key | kind | expression | inverse fourier transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 635 | `92dae1fc` | `Row` | `IFFT(FFT(p) * FFT(q))` | `exact polynomial product p(t) * q(t) in O(N log N)` |
| 636 | `72c9aaf2` | `Row` | `U(k) = rho_hat(k) / \|\|k\|\|**2 (3D)` | `Poisson solution u(x) = (1/(4*pi)) * iiint rho(y)/\|\|x-y\|\| d^3 y` |
| 637 | `1647bb44` | `Row` | `U(t, k) = U(0, k) * e**(-alpha*\|\|k\|\|**2*t)` | `Heat kernel convolution u(t, x) = (4*pi*alpha*t)**(-n/2) * integral e**(-\|\|x-y\|\|**2/(4*alpha*t)) u_0(y) d^n y` |
| 638 | `dc994f48` | `Row` | `U(t, k) = U(0, k) * e**(-i*\|\|k\|\|**2*t/2)` | `Schrodinger free propagator evolution` |
| 639 | `14375b40` | `Row` | `IFFT_nD(X_hat)` | `exact nD tensor x[n_1..n_r]` |
| 640 | `cf616f8c` | `Row` | `F* * diag(lambda) * F` | `circulant matrix C(IFFT(lambda))` |
| 641 | `f2639d78` | `Row` | `H(i*w) = C * (i*w*I - A)**(-1) * B + D` | `LTI impulse response h(t) = C * e**(t*A) * B * H(t) + D * delta(t)` |
| 642 | `183cff78` | `Row` | `IDFT on Z/N Z: (1/N) sum f_hat(k)*e**(2*pi*i*k*n/N)` | `f(n) (exact discrete Dirichlet inversion)` |
| 643 | `f8840013` | `Row` | `IDTFT: (1/(2*pi)) * integral(-pi..pi) X(e**(i*w)) * e**(i*w*n) dw` | `x[n] (converges under discrete Dirichlet conditions; Gibbs ~8.95% at spectral edges)` |
| 644 | `5a718b77` | `Row` | `Inverse Walsh-Hadamard on F_2**n` | `(1/2**n) * sum_(u in F_2**n) f_hat(u) * (-1)**(u . x)` |
| 645 | `dd822191` | `Row` | `Cramer spectral integral` | `X_t = integral(-inf..inf) e**(i*w*t) dZ(w)` |


### Part P06 — INVERSION THEORY, RECOVERY AND INVERSE PROBLEMS (EXTENDED)  (leaves 646..1108)


#### P06.C01 Core Rules  (leaves 646..693, 48 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 646 | `97372061` | `Rule` | `Inversion in convention A` | `f(t) = (1/(2*pi)) * integral(-inf..inf) F(w) * e**(i*w*t) dw` |
| 647 | `9b7938b3` | `Rule` | `Inversion in convention B (ordinary frequency)` | `f(t) = integral F_B(xi) * e**(2*pi*i*xi*t) dxi, F_B(xi) = F_A(2*pi*xi); to invert a convention-A spectrum written in xi substitute w = 2*pi*xi and multiply dw by 2*pi` |
| 648 | `3c7e1222` | `Rule` | `Inversion in convention C (unitary)` | `f(t) = (1/sqrt(2*pi)) * integral F_C(w) e**(i*w*t) dw, F_C = F_A/sqrt(2*pi)` |
| 649 | `a83c38d0` | `Rule` | `Inversion in convention D (plus sign in forward kernel, physics)` | `f(t) = (1/(2*pi)) * integral F_D(w) e**(-i*w*t) dw; the pair f(t) <-> F_A(w) reads f(t) <-> F_A(-w)` |
| 650 | `5a1624fd` | `Rule` | `Inverse as adjoint and unitary map` | `F**(-1) = F* / (2*pi) in convention A; F_C**(-1) = F_C* (unitary) and F_C**(-1) f(t) = (F_C f)(-t); F**(-1) f = (1/(2*pi)) * conj(F{conj(f)})` |
| 651 | `550294e7` | `Rule` | `Inverse by reflection` | `F**(-1){F}(t) = (1/(2*pi)) * F{F}(-t) = (1/(2*pi)) * F{F(-.)}(t): any forward routine inverts a spectrum by evaluating at -t and dividing by 2*pi` |
| 652 | `977b249d` | `Rule` | `Inverse by conjugation` | `F**(-1){F}(t) = (1/(2*pi)) * conj(F{conj(F)}(t)): conjugate the spectrum, apply the forward transform, conjugate and scale` |
| 653 | `919b3919` | `Rule` | `Inversion theorem (L**1 pair): f in L**1 and F in L**1` | `f(t) = (1/(2*pi)) integral F e**(i*w*t) dw for almost every t, and at every t where f is continuous (f equals a continuous function a.e.)` |
| 654 | `abee35f1` | `Rule` | `Inversion of the Fourier transform of an L**1 function without F in L**1` | `only symmetric limits exist in general: f(t) = lim_(R->inf) (1/(2*pi)) integral(-R..R) F(w) e**(i*w*t) dw at points of smoothness (Dirichlet-Jordan)` |
| 655 | `36ad1883` | `Rule` | `Plancherel inversion (L**2): for f in L**2 the truncated inverse f_R(t) = (1/(2*pi)) integral(-R..R) F e**(i*w*t) dw converges to f in L**2 as R` | `inf (limit in the mean), and \|\|f_R - f\|\|_2**2 = (1/(2*pi)) integral(\|w\| > R) \|F\|**2 dw` |
| 656 | `3cbfaa69` | `Rule` | `Carleson inversion theorem` | `for f in L**p(R), 1 < p <= 2, the symmetric partial inverse integrals converge to f almost everywhere (Carleson-Hunt, L**2 case Carleson 1966)` |
| 657 | `f4e9b6c9` | `Rule` | `Dirichlet kernel representation` | `f_R(t) = (f * D_R)(t) with D_R(t) = sin(R*t)/(pi*t) (convention A); integral D_R = 1 but \|\|D_R\|\|_1 = infinity (growth like (4/pi**2)*ln(R*L) on (-L, L)), the source of Gibbs and of the failure of L**1 inversion` |
| 658 | `f5cc1156` | `Rule` | `Lebesgue constants for the Fourier integral` | `\|\|D_R\|\|_(L**1(-L, L)) ~ (4/pi**2)*ln(R*L) + O(1), so partial inverse integrals are not uniformly bounded on continuous functions (du Bois-Reymond type divergence at a point exists)` |
| 659 | `2ba04118` | `Rule` | `Riemann localization principle` | `convergence of the inversion integral at t depends only on the values of f in an arbitrarily small neighbourhood of t` |
| 660 | `2bdf39e0` | `Rule` | `Dini inversion test` | `if integral(0..delta) \|f(t + u) + f(t - u) - 2*s\|/u du < inf then the partial inverse integral at t converges to s` |
| 661 | `b48fdefb` | `Rule` | `Jordan inversion test: f in L**1 of bounded variation near t` | `partial inverse integral converges to (f(t+) + f(t-))/2` |
| 662 | `84acaff5` | `Rule` | `Lipschitz / Holder inversion test: f in L**1 and \|f(t + u) - f(t)\| <= C*\|u\|**a (0 < a <= 1) near t` | `partial inverse integral converges to f(t)` |
| 663 | `f61b6e11` | `Rule` | `Fourier integral theorem` | `f(t) = (1/(2*pi)) integral(-inf..inf) dw e**(i*w*t) integral(-inf..inf) f(s) e**(-i*w*s) ds for piecewise smooth f in L**1, with (f(t+) + f(t-))/2 at jumps` |
| 664 | `1c37ef23` | `Rule` | `Cosine and sine Fourier integral theorems` | `f(t) = (2/pi) integral(0..inf) cos(w*t) dw integral(0..inf) f(s) cos(w*s) ds (even extension), analogously for sine (odd extension), mean of limits at jumps` |
| 665 | `f2c6891e` | `Rule` | `Cesaro (Fejer) summability of the inversion integral: sigma_R f(t) = (1/(2*pi)) integral(-R..R) (1 - \|w\|/R) F(w) e**(i*w*t) dw = (f * K_R)(t), K_R(t) = (1 - cos(R*t))/(pi*R*t**2) >= 0, integral K_R = 1; sigma_R f` | `f in L**p (1 <= p < inf) and uniformly for f in C_0, to the mean (f(t+) + f(t-))/2 at jumps` |
| 666 | `6c961d46` | `Rule` | `Abel-Poisson summability of the inversion integral: A_y f(t) = (1/(2*pi)) integral e**(-y*\|w\|) F(w) e**(i*w*t) dw = (P_y * f)(t) with Poisson kernel P_y(t) = y/(pi*(t**2 + y**2)); A_y f` | `f as y -> 0+ at Lebesgue points, in L**p, and harmonic in the upper half plane` |
| 667 | `6d1ec0d2` | `Rule` | `Gauss-Weierstrass summability of the inversion integral: W_s f(t) = (1/(2*pi)) integral e**(-s*w**2) F(w) e**(i*w*t) dw = (G_s * f)(t) with G_s(t) = e**(-t**2/(4*s))/(2*sqrt(pi*s)); W_s f` | `f as s -> 0+ (solution of the heat equation u_s = u_tt with u(0) = f)` |
| 668 | `f5720f69` | `Rule` | `Riesz means of order delta: R_R**delta f(t) = (1/(2*pi)) integral(-R..R) (1 - \|w\|/R)**delta F(w) e**(i*w*t) dw; positive kernel for delta >= 1; delta = 1 is Cesaro, delta` | `0 is the sharp truncation` |
| 669 | `d02534ff` | `Rule` | `Lanczos sigma-smoothed inversion` | `multiply F(w) by sinc(w/R) = sin(w/R)/(w/R) on \|w\| < R; this replaces the sharp truncation (Gibbs overshoot about 9 percent of the jump) by a smoother cutoff with much smaller ringing, at the price of a wider transition` |
| 670 | `4fcbecb7` | `Rule` | `Smooth cutoff inversion` | `replacing the sharp window by a Schwartz cutoff chi(w/R) (chi = 1 near 0) gives the approximate identity R*(F**(-1)chi)(R*t) with integrable kernel and no Gibbs phenomenon` |
| 671 | `8581db8d` | `Rule` | `Inversion in S and S'` | `F is a topological isomorphism of S(R**n) with inverse (2*pi)**(-n) times the transform with the opposite sign; on S' inversion is defined by <F**(-1)T, phi> = <T, F**(-1)phi>` |
| 672 | `aa0ac210` | `Rule` | `Inversion for compactly supported distributions` | `F{u} = entire function; the inverse integral converges only in the sense of distributions (Paley-Wiener-Schwartz)` |
| 673 | `ce043adc` | `Rule` | `Fourier-Stieltjes inversion (measures)` | `for a finite complex Borel measure mu with mu_hat(w) = integral e**(-i*w*t) dmu(t): mu((a, b)) + (mu({a}) + mu({b}))/2 = lim_(T->inf) (1/(2*pi)) integral(-T..T) (e**(i*w*b) - e**(i*w*a))/(i*w) * mu_hat(w) dw` |
| 674 | `15cc4e54` | `Rule` | `Atoms from the transform` | `mu({t}) = lim_(T->inf) (1/(2*T)) integral(-T..T) mu_hat(w) e**(i*w*t) dw (Wiener theorem)` |
| 675 | `2f83a59f` | `Rule` | `Bochner inversion` | `positive-definite continuous phi(t) = integral e**(i*w*t) dmu(w) with unique finite measure mu >= 0; mu is recovered by Levy's formula applied to phi` |
| 676 | `4c5aea16` | `Rule` | `Inversion on the circle (Fourier series)` | `f(t) = sum_k c_k e**(i*k*t) in L**2; Dirichlet-Jordan pointwise; Fejer uniform for continuous f; Carleson a.e. for f in L**2` |
| 677 | `3ea5ead9` | `Rule` | `Inversion of the Fourier transform of a radial function (n dimensions)` | `g(r) = (2*pi)**(-n/2) * r**(1 - n/2) * integral(0..inf) F(kappa) J_(n/2 - 1)(kappa*r) kappa**(n/2) dkappa (the Hankel transform is its own inverse up to the factor (2*pi)**(-n))` |
| 678 | `35683e4f` | `Rule` | `Inversion on R**n` | `f(x) = (2*pi)**(-n) * integral F(k) e**(i*k.x) d**n k; polar form (2*pi)**(-n) * integral_(S**(n-1)) integral(0..inf) F(kappa*omega) e**(i*kappa*omega.x) kappa**(n-1) dkappa d omega` |
| 679 | `226e4674` | `Rule` | `Inversion via heat/Poisson semigroup (approximate identity)` | `f = lim_(eps->0) F**(-1)[e**(-eps*\|k\|**a) F] with a = 2 (Gauss-Weierstrass) or a = 1 (Abel-Poisson), valid in L**p, p < inf` |
| 680 | `88837f44` | `Rule` | `Uniqueness of the inversion` | `if F = 0 for f in L**1 then f = 0 a.e.; the Fourier transform is injective on L**1, L**2, S', measures; it is not surjective onto C_0` |
| 681 | `f2c4012b` | `Rule` | `Range characterization` | `the image of L**1 in C_0 is a proper dense subspace (open mapping); no simple description of F(L**1), but Hardy-space and Paley-Wiener descriptions exist for subclasses` |
| 682 | `4ad02316` | `Rule` | `Lack of surjectivity example` | `F(w) = tanh(w)/ln(e + \|w\|) is odd, continuous and tends to 0, yet it is not the transform of any L**1 function because for odd transforms of L**1 functions integral(1..inf) F(w)/w dw must converge, while here it diverges like integral dw/(w*ln w)` |
| 683 | `9f9e5c76` | `Rule` | `Riemann-Lebesgue consequence for inversion: if F in L**1 then f is continuous and f(t)` | `0 as \|t\| -> inf` |
| 684 | `a54c2465` | `Rule` | `Decay-smoothness duality for inversion` | `F in C**m with F, F', ..., F**(m) in L**1 implies \|f(t)\| <= C/(1 + \|t\|)**m; F with exponential decay e**(-a*\|w\|) implies f analytic in the strip \|Im t\| < a` |
| 685 | `843576c0` | `Rule` | `Support from analytic continuation` | `F entire of exponential type tau with L**2 restriction to R implies f supported in [-tau, tau] (Paley-Wiener)` |
| 686 | `43eebb79` | `Rule` | `Causality from analyticity` | `F analytic and L**2-bounded in Im w < 0 iff f(t) = 0 for t < 0 (Hardy space H**2 of the lower half plane in convention A)` |
| 687 | `84b9cbf1` | `Rule` | `Time-limited and band-limited signals` | `no nonzero f has both f and F compactly supported (corollary of Paley-Wiener); inversion of a band-limited F yields an entire function of exponential type` |
| 688 | `5cefecbf` | `Rule` | `Wiener lemma on the line` | `if F = c + F{g} with g in L**1, c != 0 and F(w) != 0 for every real w then 1/F = 1/c + F{h} with h in L**1; deconvolution by f is then stable in L**1` |
| 689 | `2ba4aacb` | `Rule` | `Gelfand inversion on L**1` | `F is injective on L**1 because the Gelfand transform of the semisimple Banach algebra L**1(R) is the Fourier transform` |
| 690 | `f72c84a9` | `Rule` | `Hausdorff-Young inversion: G in L**q(R), 1 <= q <= 2, 1/p + 1/q = 1` | `\|\|F**(-1)G\|\|_p <= (2*pi)**(-1/q) * \|\|G\|\|_q in convention A (norm 1 in convention B); no such bound for q > 2` |
| 691 | `07e7e2d3` | `Rule` | `Inversion with a Bessel potential` | `f = G_s * g where F{g} = (1 + w**2)**(s/2) F{f}: gains/loses s derivatives; f in H**s iff (1 + w**2)**(s/2) F in L**2` |
| 692 | `09352eec` | `Rule` | `Inversion and differentiation` | `f(t)^(n) = (1/(2*pi)) integral (i*w)**n F(w) e**(i*w*t) dw if \|w\|**n F in L**1; smoothness of f equals decay of F` |
| 693 | `2e659773` | `Rule` | `Inversion and integration` | `if F(0) = 0 and F(w)/w in L**1 then (1/(2*pi)) integral F(w)/(i*w) e**(i*w*t) dw = integral(-inf..t) f(s) ds (antiderivative vanishing at -inf)` |


#### P06.C02 Contour and residue inversion (rules)  (leaves 694..715, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 694 | `401f08a6` | `Rule` | `Closing-contour rule for t > 0` | `e**(i*w*t) decays for Im w > 0, so close the inversion contour in the upper half plane: f(t) = i * sum of Res_(w_k in Im w > 0) [F(w) e**(i*w*t)] (counterclockwise orientation gives 2*pi*i, times 1/(2*pi))` |
| 695 | `541aaaf4` | `Rule` | `Closing-contour rule for t < 0` | `e**(i*w*t) decays for Im w < 0, so close in the lower half plane: f(t) = -i * sum of Res_(w_k in Im w < 0) [F(w) e**(i*w*t)] (clockwise orientation)` |
| 696 | `f2e795a6` | `Rule` | `Jordan's lemma: if F is analytic in Im w >= 0 outside finitely many poles and F(w)` | `0 uniformly as \|w\| -> inf in the closed upper half plane, then for t > 0 the integral over the large semicircle C_R of F(w) e**(i*w*t) dw tends to 0 as R -> inf (bound pi/t * max_(C_R) \|F\|)` |
| 697 | `f28a86cb` | `Rule` | `Jordan's lemma for the lower half plane` | `the same for t < 0 with F decaying in Im w <= 0` |
| 698 | `1c6e8b04` | `Rule` | `Causality in this convention` | `F(w) = 1/(a + i*w) (a > 0) has its pole at w = i*a in the upper half plane; for t > 0 closing upward gives f(t) = e**(-a*t), for t < 0 closing downward encloses no pole so f(t) = 0; causal signals have spectra analytic in Im w < 0 with all singularities in Im w >= 0` |
| 699 | `d29cfa63` | `Rule` | `Simple pole contribution` | `if F has a simple pole at w_k with residue r_k = lim (w - w_k) F(w), then the contribution to f(t) for t > 0 (pole in Im w > 0) is i * r_k * e**(i*w_k*t)` |
| 700 | `99cb3a39` | `Rule` | `Pole of order m` | `contribution i * (1/(m-1)!) * d**(m-1)/dw**(m-1) [ (w - w_k)**m F(w) e**(i*w*t) ] at w = w_k (t > 0, Im w_k > 0)` |
| 701 | `68234b39` | `Rule` | `Real poles on the axis: principal value plus half residues: P.V. integral = 2*pi*i * (sum of residues in the open upper half plane) + pi*i * (sum of residues on the real axis) for t > 0; the prescription w` | `w -+ i*0 selects causal or anticausal parts` |
| 702 | `6f1bfaf8` | `Rule` | `Indented contour` | `a simple pole on the real axis contributes half of a full residue (semicircular indentation, pi*i*Res); the choice of indentation above or below defines the boundary value 1/(w -+ i*0)` |
| 703 | `31bb81b0` | `Rule` | `Branch cuts` | `for F(w) with branch points on the positive imaginary axis (for example (i*w)**(-alpha), e**(-a*sqrt(i*w))) deform the contour around the cut (Hankel-type contour); the inversion integral becomes a real Laplace-type integral of the discontinuity of F across the cut times e**(-s*t)` |
| 704 | `c441042a` | `Rule` | `Link with the Laplace transform` | `if L(s) = integral(0..inf) f(t) e**(-s*t) dt converges for Re s > sigma0 with sigma0 < 0 then F(w) = L(i*w) and f(t) = (1/(2*pi*i)) * integral(c - i*inf..c + i*inf) L(s) e**(s*t) ds for every c > sigma0 (Bromwich); the Fourier inversion is the case c = 0` |
| 705 | `25d0f86b` | `Rule` | `Residue theorem for rational F(w) = P(w)/Q(w): if deg Q >= deg P + 1 (so F` | `0) then f(t) = i * sum_(Im w_k > 0) Res [F e**(i*w*t)] for t > 0 and f(t) = -i * sum_(Im w_k < 0) Res [F e**(i*w*t)] for t < 0; if deg Q = deg P a delta term c*delta(t) (c = lim F(w) as w -> inf) is added` |
| 706 | `f77098d6` | `Rule` | `Partial fractions inversion` | `write F(w) = c + sum_k sum_(j=1..m_k) A_(k,j)/(a_k + i*w)**j with Re a_k > 0 (causal) then f(t) = c*delta(t) + sum_k sum_j A_(k,j) t**(j-1) e**(-a_k t)/(j-1)! for t > 0` |
| 707 | `a12de993` | `Rule` | `Partial fractions in the variable s = i*w` | `any proper rational F(w) = P(i*w)/Q(i*w) with poles s_k of Q: f(t) = sum_k Res_(s = s_k)[P(s)/Q(s) * e**(s*t)] H(t) when Re s_k < 0 for all k (stable causal system)` |
| 708 | `b5686aa8` | `Rule` | `Heaviside cover-up for simple poles` | `residue at s_k of P(s)/Q(s) equals P(s_k)/Q'(s_k), so f(t) = sum_k P(s_k)/Q'(s_k) * e**(s_k*t) * H(t)` |
| 709 | `47fcd761` | `Rule` | `Mixed-time functions (poles on both sides): for F(w) = sum of terms with poles in Im w > 0 (decaying for t > 0 from e**(i*w_k*t)) and Im w < 0 (for t < 0): the inverse is two-sided with different analytic forms on t > 0 and t < 0 (example: 1/(w**2 + a**2)` | `e**(-a*\|t\|)/(2*a))` |
| 710 | `2f7d5d0b` | `Rule` | `Delay factor` | `e**(-i*w*T)*F(w) (T > 0) inverts to f(t - T); in the contour argument the exponent is e**(i*w*(t - T)), so the closing direction switches at t = T instead of t = 0` |
| 711 | `1b242377` | `Rule` | `Convergence on the real axis` | `for F = O(1/\|w\|) the inverse converges conditionally (Dirichlet); F = O(1/w**2) gives absolute convergence and continuous f; faster decay gives smoother f` |
| 712 | `2a75dee3` | `Rule` | `Asymptotics of f(t) as t -> inf from singularities of F` | `a pole at w = i*a gives e**(-a*t); a branch point at w = i*a with F ~ (w - i*a)**(beta) gives t**(-beta - 1)*e**(-a*t) (Darboux/Watson lemma); an algebraic singularity on the real axis gives power-law decay` |
| 713 | `761e13b1` | `Rule` | `Asymptotics of f(t) from the behaviour of F near w = 0: F(w) ~ c*(i*w)**(-alpha) gives f ~ c*t**(alpha - 1)/Gamma(alpha) as t` | `inf (Tauberian)` |
| 714 | `bf7b8a6a` | `Rule` | `Stationary phase for oscillatory spectra` | `F(w) = A(w) e**(i*phi(w)): f(t) ~ A(w_s) sqrt(2*pi/(\|phi''(w_s)\|)) e**(i*(phi(w_s) + w_s*t +- pi/4))/(2*pi) at the stationary point phi'(w_s) = -t` |
| 715 | `c2011782` | `Rule` | `Saddle point for dispersive waves (inverse transform of e**(i*(k*x - omega(k)*t)))` | `u(x, t) = (1/(2*pi)) integral U0(k) e**(i*(k*x - omega(k)*t)) dk ~ stationary at the group velocity x/t = omega'(k)` |


#### P06.C03 Rational and meromorphic spectra, F(w) -> f(t) (convention A; a, b, w0 > 0 unless noted)  (leaves 716..785, 70 leaves)

| ord | key | kind | expression | inverse transform f(t) |
|---:|:---|:---|:---|:---|
| | | | **Even rational spectra (two-sided exponentials and polynomials times them)** | |
| 716 | `4900fb27` | `Row` | `1/(w**2 + a**2)` | `e**(-a*\|t\|)/(2*a)` |
| 717 | `d84118cf` | `Row` | `1/(w**2 + a**2)**2` | `(1 + a*\|t\|)*e**(-a*\|t\|)/(4*a**3)` |
| 718 | `d741173c` | `Row` | `1/(w**2 + a**2)**3` | `(3 + 3*a*\|t\| + a**2*t**2)*e**(-a*\|t\|)/(16*a**5)` |
| 719 | `105ba772` | `Row` | `1/(w**2 + a**2)**n (n >= 1)` | `e**(-a*\|t\|)/(2**(2*n - 1) * (n-1)! * a**(2*n - 1)) * sum_(k=0..n-1) ((2*n - 2 - k)!/(k!*(n - 1 - k)!)) * (2*a*\|t\|)**k` |
| 720 | `b87990e3` | `Row` | `w**2/(w**2 + a**2)**2` | `(1 - a*\|t\|)*e**(-a*\|t\|)/(4*a)` |
| 721 | `aa711613` | `Row` | `w**2/(w**2 + a**2)` | `delta(t) - (a/2)*e**(-a*\|t\|)` |
| 722 | `b9b81565` | `Row` | `(w**2 + b**2)/(w**2 + a**2)` | `delta(t) + ((b**2 - a**2)/(2*a))*e**(-a*\|t\|)` |
| 723 | `fccbdf61` | `Row` | `1/((w**2 + a**2)*(w**2 + b**2)) (a != b)` | `(e**(-a*\|t\|)/a - e**(-b*\|t\|)/b) / (2*(b**2 - a**2))` |
| 724 | `75de744f` | `Row` | `1/(w**4 + a**4)` | `e**(-a*\|t\|/sqrt(2)) * (cos(a*t/sqrt(2)) + sin(a*\|t\|/sqrt(2))) / (2*sqrt(2)*a**3)` |
| 725 | `575527fb` | `Row` | `w**2/(w**4 + a**4)` | `e**(-a*\|t\|/sqrt(2)) * (cos(a*t/sqrt(2)) - sin(a*\|t\|/sqrt(2))) / (2*sqrt(2)*a)` |
| 726 | `1b6880f4` | `Row` | `1/(w**4 + 4*b**4)` | `e**(-b*\|t\|) * (cos(b*t) + sin(b*\|t\|)) / (8*b**3)` |
| 727 | `4a574807` | `Row` | `1/(w**2 + a**2) times cos(a0*w)` | `(e**(-a*\|t - a0\|) + e**(-a*\|t + a0\|))/(4*a)` |
| 728 | `9730ab61` | `Row` | `PV 1/(w0**2 - w**2)` | `sin(w0*\|t\|)/(2*w0)` |
| 729 | `7610c130` | `Row` | `w/(w**2 + a**2) (P.V.)` | `(i/2)*sign(t)*e**(-a*\|t\|)` |
| 730 | `7c3895e0` | `Row` | `w/(w**2 + a**2)**2 (P.V.)` | `(i/(4*a))*t*e**(-a*\|t\|)` |
| | | | **Causal rational spectra (poles in Im w > 0 in the variable w, i.e. s = i*w in the left half plane)** | |
| 731 | `5133e5c3` | `Row` | `1/((a + i*w)*(b + i*w)) (a != b)` | `(e**(-a*t) - e**(-b*t)) * H(t) / (b - a)` |
| 732 | `7b736867` | `Row` | `1/(a + i*w)**n (n >= 1)` | `t**(n-1) * e**(-a*t) * H(t) / (n-1)!` |
| 733 | `a3eee4c1` | `Row` | `1/(a - i*w)**n (n >= 1)` | `(-t)**(n-1) * e**(a*t) * H(-t) / (n-1)!` |
| 734 | `d9c152e8` | `Row` | `1/((a + i*w)**2 + b**2)` | `e**(-a*t) * sin(b*t) * H(t) / b` |
| 735 | `b81e2fdf` | `Row` | `i*w/((a + i*w)**2 + b**2)` | `e**(-a*t) * (cos(b*t) - (a/b)*sin(b*t)) * H(t)` |
| 736 | `bdc34026` | `Row` | `1/(w0**2 - w**2 + 2*i*zeta*w0*w), 0 < zeta < 1 (damped oscillator)` | `e**(-zeta*w0*t) * sin(w_d*t) * H(t) / w_d, w_d = w0*sqrt(1 - zeta**2)` |
| 737 | `5af8dcdb` | `Row` | `1/(w0**2 - w**2 + 2*i*w0*w) (critical damping, zeta = 1)` | `t * e**(-w0*t) * H(t)` |
| 738 | `4964415c` | `Row` | `1/(w0**2 - w**2 + 2*i*zeta*w0*w), zeta > 1 (overdamped)` | `e**(-zeta*w0*t) * sinh(w0*sqrt(zeta**2 - 1)*t) * H(t) / (w0*sqrt(zeta**2 - 1))` |
| 739 | `ef7a4308` | `Row` | `1/(1 + i*w*tau) (Debye relaxation, RC low-pass)` | `e**(-t/tau) * H(t) / tau` |
| 740 | `be973383` | `Row` | `1/((i*w)**2/w_c**2 + sqrt(2)*i*w/w_c + 1) (2nd-order Butterworth low-pass)` | `sqrt(2)*w_c * e**(-w_c*t/sqrt(2)) * sin(w_c*t/sqrt(2)) * H(t)` |
| 741 | `aa218510` | `Row` | `(a - i*w)/(a + i*w) (all-pass)` | `-delta(t) + 2*a*e**(-a*t)*H(t)` |
| 742 | `46d88b6b` | `Row` | `(a + i*w)/(b + i*w)` | `delta(t) + (a - b)*e**(-b*t)*H(t)` |
| 743 | `c5e8bc07` | `Row` | `i*w/(a + i*w)` | `delta(t) - a*e**(-a*t)*H(t)` |
| 744 | `2ee11d1d` | `Row` | `1/((i*w + 0)*(a + i*w))` | `(1 - e**(-a*t)) * H(t) / a (step response of a first-order low-pass)` |
| 745 | `8cffd0d5` | `Row` | `1/(i*w + 0)**n` | `t**(n-1) * H(t) / (n-1)!` |
| 746 | `09871ad9` | `Row` | `1/(i*w + 0)` | `H(t) (equals 1/(i*w) + pi*delta(w) in the distributional sense)` |
| 747 | `dd5e97d5` | `Row` | `w0/((a + i*w)**2 + w0**2)` | `e**(-a*t) * sin(w0*t) * H(t)` |
| 748 | `8bda77e8` | `Row` | `1/(1 + (i*w)**2) with w replaced by w - i*0 (undamped oscillator, causal prescription)` | `sin(t) * H(t)` |
| 749 | `9192a4e2` | `Row` | `e**(-i*w*T)/(a + i*w)` | `e**(-a*(t - T)) * H(t - T)` |
| | | | **Gaussian, exponential and hyperbolic spectra** | |
| 750 | `b0225960` | `Row` | `e**(-w**2/(2*sigma**2))` | `sigma * e**(-sigma**2*t**2/2) / sqrt(2*pi)` |
| 751 | `30521a2f` | `Row` | `w**2 * e**(-a*w**2)` | `(1/(2*sqrt(pi*a))) * (1/(2*a) - t**2/(4*a**2)) * e**(-t**2/(4*a))` |
| 752 | `de1597c8` | `Row` | `e**(-a*\|w\|)` | `a/(pi*(a**2 + t**2))` |
| 753 | `c803fd29` | `Row` | `sign(w)*e**(-a*\|w\|)` | `i*t/(pi*(a**2 + t**2))` |
| 754 | `fef2e85b` | `Row` | `\|w\|*e**(-a*\|w\|)` | `(a**2 - t**2)/(pi*(a**2 + t**2)**2)` |
| 755 | `f5d32f57` | `Row` | `e**(-a*\|w\|) * cos(b*w)` | `(a/(2*pi)) * (1/(a**2 + (t + b)**2) + 1/(a**2 + (t - b)**2))` |
| 756 | `5cc6ca28` | `Row` | `H(w) * e**(-a*w)` | `1/(2*pi*(a - i*t))` |
| 757 | `1d223834` | `Row` | `H(-w) * e**(a*w)` | `1/(2*pi*(a + i*t))` |
| 758 | `c30f4704` | `Row` | `e**(i*a*w**2)` | `e**(i*pi/4) * e**(-i*t**2/(4*a)) / (2*sqrt(pi*a))` |
| 759 | `79a319d9` | `Row` | `e**(-i*a*w**2)` | `e**(-i*pi/4) * e**(i*t**2/(4*a)) / (2*sqrt(pi*a))` |
| 760 | `7974fb42` | `Row` | `sech(w)` | `(1/2)*sech(pi*t/2)` |
| 761 | `27961426` | `Row` | `sech(pi*w/(2*a))` | `(a/pi)*sech(a*t)` |
| 762 | `da2149ec` | `Row` | `sech(w)**2` | `t/(2*sinh(pi*t/2))` |
| 763 | `cb481a93` | `Row` | `pi*w/sinh(pi*w)` | `1/(4*cosh(t/2)**2) (logistic density)` |
| 764 | `e500a5f9` | `Row` | `(pi*w/a**2) / sinh(pi*w/(2*a))` | `sech(a*t)**2` |
| 765 | `297931e7` | `Row` | `1/cosh(w) combined with e**(i*w*T)` | `(1/2)*sech(pi*(t + T)/2)` |
| 766 | `5af3a646` | `Row` | `e**(-\|w\|**alpha), 0 < alpha <= 2` | `symmetric alpha-stable density: alpha = 1 gives 1/(pi*(1 + t**2)); alpha = 2 gives e**(-t**2/4)/(2*sqrt(pi)); otherwise (1/pi)*integral(0..inf) e**(-u**alpha) cos(u*t) du` |
| 767 | `ff9d0ada` | `Row` | `e**(-\|w\|**alpha) for alpha > 2` | `not a positive-definite spectrum: the inverse takes negative values (not a probability density)` |
| 768 | `dd2ba948` | `Row` | `(1 + w**2)**(-s) (s > 0)` | `(1/(sqrt(pi)*Gamma(s))) * (\|t\|/2)**(s - 1/2) * K_(s-1/2)(\|t\|) (Matern / Bessel kernel)` |
| 769 | `056017c8` | `Row` | `(1 + w**2)**(-1) , (1 + w**2)**(-3/2)` | `e**(-\|t\|)/2 ; \|t\|*K_1(\|t\|)/pi` |
| 770 | `29f0c72d` | `Row` | `1/sqrt(a**2 + w**2)` | `K_0(a*\|t\|)/pi` |
| 771 | `7306d06c` | `Row` | `K_0(a*\|w\|)` | `1/(2*sqrt(t**2 + a**2))` |
| 772 | `8f122a2d` | `Row` | `J_0(a*w)` | `rect(t/(2*a)) / (pi*sqrt(a**2 - t**2))` |
| 773 | `307074f1` | `Row` | `J_1(w)/w` | `sqrt(1 - t**2) * rect(t/2) / pi` |
| 774 | `2a79e3b2` | `Row` | `sin(a*w)/w` | `(1/2)*rect(t/(2*a))` |
| 775 | `14cd861f` | `Row` | `(sin(a*w)/w)**2` | `(a/2) * tri(t/(2*a))` |
| 776 | `410a6fce` | `Row` | `(1 - cos(a*w))/w**2` | `(1/2)*max(a - \|t\|, 0)` |
| 777 | `d6d1942c` | `Row` | `(1 - cos(a*w))/w` | `(i/2)*sign(t)*rect(t/(2*a)) (P.V.)` |
| 778 | `71ba246b` | `Row` | `cos(a*w)` | `(delta(t - a) + delta(t + a))/2` |
| 779 | `44f13b04` | `Row` | `sin(a*w)` | `(delta(t + a) - delta(t - a))/(2*i)` |
| 780 | `9514d4f3` | `Row` | `w*e**(-w**2/2)` | `i*t*e**(-t**2/2)/sqrt(2*pi)` |
| 781 | `e3b5a6ed` | `Row` | `H_n(w)*e**(-w**2/2) (physicists' Hermite, n >= 0)` | `i**n * H_n(t) * e**(-t**2/2) / sqrt(2*pi)` |
| 782 | `0ba25054` | `Row` | `log: ln(w**2 + a**2) (t != 0)` | `-e**(-a*\|t\|)/\|t\|` |
| 783 | `021555c1` | `Row` | `ln\|w\| (finite part)` | `-1/(2*\|t\|) - gamma_E*delta(t)` |
| 784 | `c7d5025d` | `Row` | `atan(w)` | `i*e**(-\|t\|)/(2*t) (P.V.)` |
| 785 | `f72d2934` | `Row` | `Voigt spectrum e**(-sigma**2*w**2/2 - gamma*\|w\|)` | `Re[w_F((t + i*gamma)/(sigma*sqrt(2)))] / (sigma*sqrt(2*pi)), w_F the Faddeeva function e**(-z**2)*erfc(-i*z) (Voigt profile)` |


#### P06.C04 Branch-cut and fractional spectra (causal inverses, t > 0 unless noted)  (leaves 786..804, 19 leaves)

| ord | key | kind | expression | inverse transform f(t) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 786 | `cd72117a` | `Row` | `(i*w + 0)**(-alpha) (alpha > 0)` | `t**(alpha - 1) * H(t) / Gamma(alpha) (Riemann-Liouville integral kernel)` |
| 787 | `9c760e1f` | `Row` | `(a + i*w)**(-nu) (Re nu > 0, a > 0)` | `t**(nu - 1) * e**(-a*t) * H(t) / Gamma(nu)` |
| 788 | `d2e99eb4` | `Row` | `(i*w)**alpha (alpha not a nonnegative integer; fractional derivative)` | `t**(-alpha - 1) * H(t) / Gamma(-alpha) (Hadamard finite part)` |
| 789 | `57de311b` | `Row` | `1/sqrt(i*w + 0)` | `H(t)/sqrt(pi*t)` |
| 790 | `45cd1faa` | `Row` | `sqrt(i*w)` | `-H(t) / (2*sqrt(pi)*t**(3/2)) (finite part)` |
| 791 | `a6a188e8` | `Row` | `e**(-a*sqrt(i*w)) (a > 0)` | `a * e**(-a**2/(4*t)) * H(t) / (2*sqrt(pi)*t**(3/2)) (Levy-Smirnov density)` |
| 792 | `3face306` | `Row` | `e**(-a*sqrt(i*w))/sqrt(i*w)` | `e**(-a**2/(4*t)) * H(t) / sqrt(pi*t)` |
| 793 | `db5c2659` | `Row` | `e**(-a*sqrt(b + i*w))` | `a * e**(-b*t - a**2/(4*t)) * H(t) / (2*sqrt(pi)*t**(3/2))` |
| 794 | `937597d5` | `Row` | `1/(1 + (i*w)**alpha), 0 < alpha <= 1` | `t**(alpha - 1) * E_(alpha, alpha)(-t**alpha) * H(t) (Mittag-Leffler function E_(a, b)(z) = sum_k z**k/Gamma(a*k + b))` |
| 795 | `5a89b29e` | `Row` | `1/((i*w)**alpha + b)` | `t**(alpha - 1) * E_(alpha, alpha)(-b*t**alpha) * H(t)` |
| 796 | `7fc8d782` | `Row` | `(i*w)**(alpha - beta)/((i*w)**alpha + b)` | `t**(beta - 1) * E_(alpha, beta)(-b*t**alpha) * H(t)` |
| 797 | `dc267452` | `Row` | `1/(1 + (i*w*tau)**alpha) (Cole-Cole relaxation)` | `t**(alpha - 1) * E_(alpha, alpha)(-(t/tau)**alpha) * H(t) / tau**alpha` |
| 798 | `55524d09` | `Row` | `1/(1 + i*w)**(1/2)` | `H(t) * e**(-t) / sqrt(pi*t)` |
| 799 | `b60794c5` | `Row` | `(1 - e**(-i*w*T))/(i*w)` | `rect((t - T/2)/T) (boxcar of width T starting at 0)` |
| 800 | `a4109686` | `Row` | `(1 - e**(-i*w*T))**2/(i*w + 0)**2` | `triangular pulse: t on [0, T], 2*T - t on [T, 2*T], 0 elsewhere (equals t*H(t) - 2*(t - T)*H(t - T) + (t - 2*T)*H(t - 2*T), peak T at t = T)` |
| 801 | `f9d8a436` | `Row` | `e**(-i*w*T)*(1 + i*w*tau)**(-1)` | `e**(-(t - T)/tau) * H(t - T)/tau (delayed first-order lag)` |
| 802 | `c667b896` | `Row` | `Bessel low-pass filter H(s) = 3/(s**2 + 3*s + 3) at s = i*w` | `(2*sqrt(3)) * e**(-3*t/2) * sin(sqrt(3)*t/2) * H(t)` |
| 803 | `58d3cc89` | `Row` | `e**(i*w)*E_1(i*w) (E_1 exponential integral, boundary value on Re s = 0 of e**s*E_1(s))` | `H(t)/(1 + t) (since integral(0..inf) e**(-s*t)/(1 + t) dt = e**s*E_1(s))` |
| 804 | `e4b01d6a` | `Row` | `ln(1 + i*w)` | `-e**(-t)*H(t)/t (finite part at t = 0; from L{(e**(-b*t) - e**(-a*t))/t} = ln((s + a)/(s + b)))` |


#### P06.C05 Inverse transforms of products, shifts and spectral operations (convention A, f = F**(-1)F, g = F**(-1)G)  (leaves 805..840, 36 leaves)

| ord | key | kind | expression | inverse transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 805 | `53c35b54` | `Row` | `F(w)*G(w)` | `(f * g)(t) = integral f(s) g(t - s) ds` |
| 806 | `1b41cb20` | `Row` | `(F conv G)(w) = integral F(u) G(w - u) du` | `2*pi * f(t) * g(t)` |
| 807 | `30053636` | `Row` | `F(a*w) (a != 0)` | `f(t/a)/\|a\|` |
| 808 | `29e55077` | `Row` | `F(w - w0)` | `e**(i*w0*t) * f(t)` |
| 809 | `1fdfc9de` | `Row` | `e**(-i*w*T) * F(w)` | `f(t - T)` |
| 810 | `9ab6262e` | `Row` | `F'(w)` | `-i*t*f(t)` |
| 811 | `4c52b98e` | `Row` | `F**(n)(w)` | `(-i*t)**n * f(t)` |
| 812 | `7a4cbcfc` | `Row` | `i*w*F(w), (i*w)**n * F(w)` | `f'(t), f**(n)(t)` |
| 813 | `c72f1cea` | `Row` | `F(w)/(i*w + 0)` | `integral(-inf..t) f(s) ds (running integral, boundary value from Im w < 0)` |
| 814 | `8107d18c` | `Row` | `w**2*F(w)` | `-f''(t)` |
| 815 | `14970b98` | `Row` | `F(w)/(w**2 + a**2)` | `(f * e**(-a*\|.\|)/(2*a))(t): solution u of -u'' + a**2*u = f` |
| 816 | `e5d8352f` | `Row` | `F(w)/(a + i*w)` | `(f * e**(-a*t)*H(t))(t) = integral(-inf..t) e**(-a*(t - s)) f(s) ds (first-order causal lag)` |
| 817 | `1c7ddd6b` | `Row` | `F(w) * (1 - e**(-i*w*T))` | `f(t) - f(t - T) (backward difference)` |
| 818 | `e1790f74` | `Row` | `F(w) * (e**(i*w*T) - e**(-i*w*T))/(2*i) = F(w)*sin(w*T)` | `(f(t + T) - f(t - T))/(2*i)` |
| 819 | `868b47de` | `Row` | `F(w) * sin(w*T/2)/(w*T/2)` | `(1/T) * integral(t - T/2..t + T/2) f(s) ds (moving average of width T)` |
| 820 | `77563d0a` | `Row` | `F(w) * e**(-s*w**2) (s > 0)` | `(f * G_s)(t), G_s(t) = e**(-t**2/(4*s))/(2*sqrt(pi*s)) (heat semigroup, Gaussian smoothing)` |
| 821 | `ef097dd2` | `Row` | `F(w) * e**(-y*\|w\|) (y > 0)` | `(f * P_y)(t), P_y(t) = y/(pi*(t**2 + y**2)) (Poisson integral, harmonic extension)` |
| 822 | `4eda3d4e` | `Row` | `F(w) * sign(w)` | `i*H[f](t), H the Hilbert transform (1/pi) P.V. integral f(s)/(t - s) ds` |
| 823 | `db985c59` | `Row` | `F(w) * (-i*sign(w))` | `H[f](t)` |
| 824 | `f19ff630` | `Row` | `F(w) * \|w\|` | `H[f'](t) = (-Laplacian)**(1/2) f (half-derivative, Dirichlet-to-Neumann map)` |
| 825 | `c12d016b` | `Row` | `F(w) * H(w) (one-sided spectrum)` | `(f(t) + i*H[f](t))/2 (analytic signal divided by 2)` |
| 826 | `d57e0373` | `Row` | `F(w) * 2*H(w)` | `f(t) + i*H[f](t) (analytic signal)` |
| 827 | `9e578e67` | `Row` | `F(w) * (1 + w**2)**(-s/2)` | `(G_s * f)(t) with the Bessel kernel G_s (Bessel potential, s > 0)` |
| 828 | `2cf96d76` | `Row` | `F(w) * \|w\|**(-alpha) (0 < alpha < 1)` | `(1/(2*Gamma(alpha)*cos(pi*alpha/2))) * integral f(s) \|t - s\|**(alpha - 1) ds (Riesz potential in 1D)` |
| 829 | `39969197` | `Row` | `F(w) * (a + i*w)**(-nu)` | `(f * t**(nu - 1) e**(-a*t) H(t)/Gamma(nu))(t)` |
| 830 | `5e44ce4a` | `Row` | `F(-w)` | `f(-t)` |
| 831 | `bc537b66` | `Row` | `conj(F(w))` | `conj(f(-t))` |
| 832 | `2720ba2d` | `Row` | `conj(F(-w))` | `conj(f(t))` |
| 833 | `90ce03a8` | `Row` | `F(w) real and even` | `f real and even` |
| 834 | `ddb63d09` | `Row` | `F(w) real and odd` | `f purely imaginary and odd` |
| 835 | `195890e1` | `Row` | `F(w) purely imaginary and odd` | `f real and odd` |
| 836 | `c6e23662` | `Row` | `F(w) Hermitian (F(-w) = conj(F(w)))` | `f real` |
| 837 | `c99362a2` | `Row` | `sum_k F(w - k*w0) (periodized spectrum)` | `(2*pi/w0) * f(t) * sum_n delta(t - 2*pi*n/w0) (ideal sampling of f in time with spacing 2*pi/w0)` |
| 838 | `502ccf46` | `Row` | `F(w) * sum_k delta(w - k*w0) (spectrum sampling)` | `(1/w0) * sum_n f(t + 2*pi*n/w0) (periodization of f with period 2*pi/w0, by Poisson summation)` |
| 839 | `e53c4aab` | `Row` | `mean value and area` | `integral F(w) dw = 2*pi*f(0); F(0) = integral f(t) dt; integral \|F\|**2 dw = 2*pi * integral \|f\|**2 dt` |
| 840 | `e3abef80` | `Row` | `interpolation property` | `F(w) = 0 for \|w\| > W implies f is entire of exponential type W and f(t) = sum_n f(n*pi/W) * sin(W*t - n*pi)/(W*t - n*pi)` |


#### P06.C06 Inverse transforms of generalized functions (distributions) in the frequency variable  (leaves 841..874, 34 leaves)

| ord | key | kind | expression | inverse transform f(t) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 841 | `70b95047` | `Row` | `delta(w)` | `1/(2*pi)` |
| 842 | `dd558c0f` | `Row` | `delta(w - w0)` | `e**(i*w0*t)/(2*pi)` |
| 843 | `b4130d46` | `Row` | `delta**(n)(w)` | `(-i*t)**n/(2*pi)` |
| 844 | `3efd5f63` | `Row` | `delta(w**2 - a**2) (a > 0)` | `cos(a*t)/(2*pi*a)` |
| 845 | `8b47b41c` | `Row` | `w**n` | `(-i)**n * delta**(n)(t)` |
| 846 | `2635257d` | `Row` | `sum_k delta(w - k*w0) (frequency comb)` | `(1/w0) * sum_n delta(t - 2*pi*n/w0) (time comb of spacing 2*pi/w0)` |
| 847 | `ec0e1b30` | `Row` | `sum_k c_k * delta(w - k*w0)` | `(1/(2*pi)) * sum_k c_k * e**(i*k*w0*t) (periodic function, Fourier series with coefficients c_k/(2*pi))` |
| 848 | `d45cd684` | `Row` | `P.V. 1/w` | `(i/2)*sign(t)` |
| 849 | `9bdbfd71` | `Row` | `P.V. 1/(w - w0)` | `(i/2)*sign(t)*e**(i*w0*t)` |
| 850 | `96ab04e7` | `Row` | `1/(w - i*0)` | `i*H(t)` |
| 851 | `589d00e5` | `Row` | `1/(w + i*0)` | `-i*H(-t)` |
| 852 | `c88fe2df` | `Row` | `1/(w - w0 - i*0)` | `i*H(t)*e**(i*w0*t)` |
| 853 | `0d0ca8dd` | `Row` | `1/(w - w0 + i*0)` | `-i*H(-t)*e**(i*w0*t)` |
| 854 | `f46385eb` | `Row` | `1/(w - i*0)**n` | `i**n * t**(n-1) * H(t)/(n-1)!` |
| 855 | `5bca3f61` | `Row` | `1/(w + i*0)**n` | `(-i)**n * (-t)**(n-1) * H(-t)/(n-1)!` |
| 856 | `a6062a1c` | `Row` | `H(w) (frequency step)` | `delta(t)/2 + i/(2*pi*t) (P.V.)` |
| 857 | `a8ceca40` | `Row` | `sign(w)` | `i/(pi*t) (P.V.)` |
| 858 | `facb38e6` | `Row` | `\|w\|` | `-1/(pi*t**2) (finite part)` |
| 859 | `ea672f96` | `Row` | `\|w\|**s (s not an even integer, s != -1, -3, ...)` | `-sin(pi*s/2)*Gamma(s + 1)*\|t\|**(-s - 1)/pi` |
| 860 | `e581e84e` | `Row` | `\|w\|**(-a) (0 < a < 1)` | `sin(pi*a/2)*Gamma(1 - a)*\|t\|**(a - 1)/pi` |
| 861 | `76173e84` | `Row` | `Pf 1/\|w\|` | `-(gamma_E + ln\|t\|)/pi` |
| 862 | `dfc53034` | `Row` | `w_+**lam = w**lam*H(w) (lam != -1, -2, ...)` | `Gamma(lam + 1) * \|t\|**(-lam - 1) * e**(i*pi*(lam + 1)*sign(t)/2) / (2*pi)` |
| 863 | `0f210040` | `Row` | `w**n * H(w) (n integer >= 0)` | `n! * (-i*t + 0)**(-n-1)/(2*pi)` |
| 864 | `3e9d325f` | `Row` | `1/(w**2 - a**2 - i*0) (outgoing, a > 0)` | `i*e**(i*a*\|t\|)/(2*a)` |
| 865 | `2688ac80` | `Row` | `1/(w**2 - a**2 + i*0) (incoming)` | `-i*e**(-i*a*\|t\|)/(2*a)` |
| 866 | `5078f3ad` | `Row` | `P.V. 1/(w**2 - a**2) (a > 0)` | `-sin(a*\|t\|)/(2*a) (standing-wave Green function; average of the outgoing and incoming ones)` |
| 867 | `3c848760` | `Row` | `e**(i*a*w) , e**(-i*a*w)` | `delta(t + a) , delta(t - a)` |
| 868 | `c30f4704` | `Row` | `e**(i*a*w**2)` | `e**(i*pi/4) * e**(-i*t**2/(4*a))/(2*sqrt(pi*a))` |
| 869 | `fba38632` | `Row` | `sin(a*w)/(pi*w) (a > 0)` | `rect(t/(2*a))/(2*pi)` |
| 870 | `89316f9f` | `Row` | `polynomial P(w)` | `P(-i*d/dt) delta(t) (finite-order differential operator applied to delta)` |
| 871 | `af48a465` | `Row` | `rational R(w) with poles on the real axis` | `sum of principal-value terms plus delta/step terms: poles at real w_k contribute (i/2)*sign(t)*Res*e**(i*w_k*t) (P.V.) plus cos/sin standing waves; boundary values select causal (w - i*0) or anticausal (w + i*0)` |
| 872 | `e741e9b8` | `Row` | `bounded measure dmu(w)` | `(1/(2*pi)) * integral e**(i*w*t) dmu(w) (positive-definite function if mu >= 0)` |
| 873 | `abb389e7` | `Row` | `tempered distribution u in S'` | `f = F**(-1)u defined by <f, phi> = <u, F**(-1)phi>; growth of u at infinity limits smoothness of f` |
| 874 | `e98aa758` | `Row` | `u with compact support in w` | `f is an entire function of exponential type with at most polynomial growth on R` |


#### P06.C07 Inverse DTFT, DFT and FFT algorithms  (leaves 875..905, 31 leaves)

| ord | key | kind | expression | formula / algorithm |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 875 | `e79d8351` | `Row` | `inverse DTFT` | `x[n] = (1/(2*pi)) * integral(-pi..pi) X(e**(i*w)) e**(i*w*n) dw; X in L**2(-pi, pi) iff x in l**2; X continuous (absolutely summable x) iff x in l**1 is sufficient` |
| 876 | `f27761f8` | `Row` | `inverse DTFT of the ideal low-pass` | `X = 1 on \|w\| < w_c (period 2*pi) -> x[n] = sin(w_c*n)/(pi*n) (n != 0), x[0] = w_c/pi` |
| 877 | `85d2bc2e` | `Row` | `inverse DTFT of the ideal high-pass` | `X = 1 on w_c < \|w\| <= pi -> x[n] = delta[n] - sin(w_c*n)/(pi*n)` |
| 878 | `885aec8f` | `Row` | `inverse DTFT of the ideal band-pass` | `X = 1 on w_1 < \|w\| < w_2 -> x[n] = (sin(w_2*n) - sin(w_1*n))/(pi*n)` |
| 879 | `9ff11173` | `Row` | `inverse DTFT of the ideal differentiator i*w on (-pi, pi)` | `x[n] = cos(pi*n)/n = (-1)**n/n for n != 0, x[0] = 0` |
| 880 | `27c2a4be` | `Row` | `inverse DTFT of the ideal Hilbert transformer -i*sign(w)` | `x[n] = (1 - cos(pi*n))/(pi*n) = 2/(pi*n) for odd n, 0 for even n` |
| 881 | `82dbc6f6` | `Row` | `inverse DTFT of a rational spectrum` | `partial fractions in z**(-1) = e**(-i*w): 1/(1 - a*z**(-1)) -> a**n*u[n] (\|a\| < 1), then shifts; poles outside the unit circle give anticausal terms -a**n*u[-n-1]` |
| 882 | `a0db7834` | `Row` | `inverse z-transform on the unit circle` | `x[n] = (1/(2*pi*i)) * contour integral X(z) z**(n-1) dz over \|z\| = 1 (region of convergence must contain the unit circle for the DTFT to exist)` |
| 883 | `cbfdde59` | `Row` | `inverse DFT (IDFT)` | `x[n] = (1/N) * sum_(k=0..N-1) X[k] * e**(2*pi*i*k*n/N), n = 0..N-1` |
| 884 | `76f370a6` | `Row` | `IDFT via the forward DFT (conjugation)` | `x = conj(DFT(conj(X)))/N` |
| 885 | `a0fc0375` | `Row` | `IDFT via the forward DFT (swap trick)` | `x = swap(DFT(swap(X)))/N, swap exchanges real and imaginary parts (no extra memory)` |
| 886 | `07e02be1` | `Row` | `IDFT via the forward DFT (index reversal)` | `x[n] = DFT(X)[(-n) mod N]/N` |
| 887 | `3c2ea7f4` | `Row` | `unitary scaling` | `with the factor 1/sqrt(N) in both directions the DFT matrix is unitary: F**(-1) = F^H` |
| 888 | `4038ed85` | `Row` | `IDFT of a conjugate-symmetric spectrum` | `X[N - k] = conj(X[k]) iff x real; a real-output inverse FFT (complex-to-real, c2r) needs only N/2 + 1 bins and half the work` |
| 889 | `49f2bb09` | `Row` | `c2r packing` | `with real x: Z[k] = (X[k] + conj(X[N/2 - k]))/2 + (i/2)*e**(2*pi*i*k/N)*(X[k] - conj(X[N/2 - k])) for k = 0..N/2 - 1; then IDFT_(N/2)(Z)[n] = x[2*n] + i*x[2*n + 1] (the half-length IDFT carries its own 1/(N/2) factor)` |
| 890 | `25013127` | `Row` | `time aliasing from frequency sampling` | `IDFT of X[k] = X(e**(2*pi*i*k/N)) (N samples of the DTFT) gives x_p[n] = sum_r x[n + r*N], the periodic aliasing of x; exact recovery iff x is supported on N consecutive samples` |
| 891 | `06a2a339` | `Row` | `frequency-sampling filter design` | `desired response H_d(w) sampled at w_k = 2*pi*k/N (linear phase e**(-i*pi*k*(N-1)/N)); h[n] = IDFT; transition samples optimized to reduce ripple` |
| 892 | `2fac454a` | `Row` | `window method for FIR design` | `h[n] = h_d[n] * w[n] with h_d the (shifted) ideal impulse response and w a window (Kaiser, Hamming, ...): the inverse DTFT of the ideal response truncated by w` |
| 893 | `3cfab34d` | `Row` | `zero-padded spectrum and time interpolation` | `padding the DFT spectrum with zeros in the middle (splitting the Nyquist bin) and inverting yields band-limited interpolation of x by the padding factor` |
| 894 | `7a53816e` | `Row` | `IDFT of the DFT of a zero-padded sequence` | `recovers the zeros: IDFT_M(DFT_M(x padded)) = x padded; IDFT_N of N of the M spectral samples gives only the aliased sequence` |
| 895 | `e1dd7137` | `Row` | `IDCT` | `x = DCT-III(X) scaled: for orthonormal DCT-II the inverse is the transpose (orthogonal matrix); unnormalized DCT-II inverse is (2/N) * DCT-III with the 1/2 weight on the zeroth coefficient` |
| 896 | `b5a3ca54` | `Row` | `IDST, IDHT, IWHT` | `IDHT = DHT/N (the Hartley transform is its own inverse up to 1/N); inverse WHT = WHT/N; inverse DST-II = scaled DST-III` |
| 897 | `1576dea9` | `Row` | `IMDCT with time-domain aliasing cancellation` | `y[n] = sum_k X[k] cos((pi/N)*(n + 1/2 + N/2)*(k + 1/2)), windowed and overlap-added with 50 percent overlap: aliasing terms cancel when w[n]**2 + w[n + N]**2 = 1 (Princen-Bradley)` |
| 898 | `fbb8c0a1` | `Row` | `inverse 2D DFT` | `x[m, n] = (1/(M*N)) sum_(u, v) X[u, v] e**(2*pi*i*(u*m/M + v*n/N)): row-column IFFTs` |
| 899 | `7b40828b` | `Row` | `circulant system C*x = b` | `x = IDFT(DFT(b)/DFT(c)) when all DFT(c) are nonzero: O(N log N) solve` |
| 900 | `8bf267da` | `Row` | `Toeplitz system via circulant embedding / preconditioning` | `embed in a 2N circulant for products; solve T*x = b by preconditioned conjugate gradient with a circulant preconditioner (Strang or T. Chan), O(N log N) per iteration with superlinear convergence for Wiener-class symbols` |
| 901 | `6c3774e1` | `Row` | `inverse of a Toeplitz matrix` | `Gohberg-Semencul formula: T**(-1) expressed with two triangular Toeplitz matrices built from the first and last columns of T**(-1): products in O(N log N)` |
| 902 | `3db40f36` | `Row` | `numerical error of the IFFT` | `same as the forward FFT: relative rms error O(eps*sqrt(log N)); round trip IFFT(FFT(x)) = x up to this error` |
| 903 | `61524bfd` | `Row` | `inverse FFT counts` | `an N-point IFFT costs the same as an FFT (plus N scalings by 1/N, usually folded into the last stage or into the filter spectrum)` |
| 904 | `a7606baa` | `Row` | `conditioning of partial inverse DFT` | `recovering a sequence supported on T from a block of consecutive frequencies Omega is governed by the discrete prolate spheroidal (Slepian) operator: about \|T\|*\|Omega\|/N eigenvalues are near 1 and the rest decay exponentially, so the inverse problem is severely ill-conditioned beyond that number of degrees of freedom` |
| 905 | `daeba1ed` | `Row` | `recovery from erased samples (Donoho-Stark)` | `if the DFT of x is supported on a set Omega and a set E of samples is erased, x is uniquely determined by the remaining samples whenever \|E\|*\|Omega\| < N (since \|\|P_E P_Omega\|\|**2 <= \|E\|*\|Omega\|/N < 1)` |


#### P06.C08 Inverse of time-frequency, wavelet and linear canonical transforms  (leaves 906..934, 29 leaves)

| ord | key | kind | expression | inversion formula |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 906 | `d5e7eaa1` | `Row` | `inverse STFT, continuous` | `f(s) = (1/(2*pi*\|\|g\|\|_2**2)) * double integral V_g f(t, w) g(s - t) e**(i*w*s) dw dt, with V_g f(t, w) = integral f(u) conj(g(u - t)) e**(-i*w*u) du` |
| 907 | `794f7282` | `Row` | `inverse STFT, discrete overlap-add` | `x[n] = sum_m w_s[n - m*R] * IDFT(X_m)[n - m*R] / sum_m w_a[n - m*R] * w_s[n - m*R]; perfect reconstruction needs the denominator to be a nonzero constant (NOLA/COLA conditions)` |
| 908 | `43af9dbe` | `Row` | `COLA condition (analysis window only)` | `sum_m w[n - m*R] = constant for all n (R the hop): rectangular R = N, Hann R = N/2 or N/4, Hamming R = N/2 or N/4` |
| 909 | `32ef67d4` | `Row` | `NOLA (nonzero overlap-add) condition for analysis and synthesis windows` | `sum_m w_a[n - m*R]*w_s[n - m*R] != 0 for all n: guarantees stable weighted-overlap-add reconstruction` |
| 910 | `6f4cdbf6` | `Row` | `Griffin-Lim inverse STFT from magnitude` | `iterate X_(k+1) = STFT(ISTFT(\|X\| * e**(i*arg X_k))): monotonically decreases the inconsistency \|\|\|X\| - \|STFT(x)\|\|; converges to a local optimum, phase accurate up to sign/shift ambiguities` |
| 911 | `1b0a90ec` | `Row` | `STFT consistency` | `an array X is the STFT of some signal iff X = STFT(ISTFT(X)) (reproducing kernel equation: X(t, w) = (1/(2*pi*\|\|g\|\|**2)) double integral X(t', w') K(t, w; t', w') dt' dw')` |
| 912 | `b757354e` | `Row` | `Gabor expansion inversion` | `f = sum_(m, n) <f, g_(m,n)> * gamma_(m,n) with gamma = dual window (S**(-1) g) for a Gabor frame; Wexler-Raz biorthogonality <gamma, g_(m/b, n/a)> = a*b*delta` |
| 913 | `22d7c80c` | `Row` | `Zak transform inversion` | `f(t) = (1/sqrt(a)) * integral(0..1) Z_a f(t, w) dw (with Z_a f(t, w) = sqrt(a) sum_k f(t + k*a) e**(-2*pi*i*k*w))` |
| 914 | `ce17d85e` | `Row` | `inverse Wigner distribution (up to a phase)` | `f(t) * conj(f(0)) = (1/(2*pi)) * integral W_f(t/2, w) e**(i*w*t) dw: a signal is determined by its Wigner distribution up to a constant phase factor` |
| 915 | `71f85a14` | `Row` | `inverse ambiguity function` | `W_f is the symplectic 2D Fourier transform of A_f: W_f(t, w) = (1/(2*pi)) double integral A_f(tau, nu) e**(i*(nu*t - w*tau)) dtau dnu` |
| 916 | `aef22d2f` | `Row` | `inverse Cohen-class distribution` | `not unique in general: for kernel phi with zeros the signal cannot be recovered; with phi never zero f is recovered up to a phase from the 2D inverse transform of C_f/phi` |
| 917 | `accffa8a` | `Row` | `inverse CWT (Calderon)` | `f(t) = (1/C_psi) * double integral W_psi f(a, b) * \|a\|**(-1/2) * psi((t - b)/a) da db/a**2 (C_psi = integral \|Psi(w)\|**2/\|w\| dw)` |
| 918 | `505feb02` | `Row` | `inverse discrete wavelet transform` | `x = sum_k c_(J,k) phi_(J,k) + sum_(j <= J, k) d_(j,k) psi_(j,k): synthesis with the reconstruction filters; perfect reconstruction iff H(w)*conj(H~(w)) + H(w + pi)*conj(H~(w + pi)) = 2 (biorthogonal conditions)` |
| 919 | `d6f66748` | `Row` | `inverse fractional Fourier transform` | `F_(-alpha) F_alpha = I: the inverse is the fractional transform of angle -alpha (kernel the complex conjugate)` |
| 920 | `410d6f64` | `Row` | `inverse linear canonical transform` | `for (a, b; c, d) the inverse LCT has parameter matrix (d, -b; -c, a)` |
| 921 | `48a716bd` | `Row` | `inverse Hilbert transform` | `H**(-1) = -H on L**2 (zero-mean for L**p, p < inf): f = -H[H[f]]` |
| 922 | `4883e7c4` | `Row` | `inverse Hartley transform` | `f(t) = (1/(2*pi)) * integral H(w) cas(w*t) dw (self-inverse up to 2*pi)` |
| 923 | `5b9cc16e` | `Row` | `inverse Mellin transform` | `f(x) = (1/(2*pi*i)) * integral(c - i*inf..c + i*inf) M(s) x**(-s) ds (Fourier inversion in the variable log x)` |
| 924 | `e32ef362` | `Row` | `inverse Hankel transform` | `f(r) = integral(0..inf) F(kappa) J_nu(kappa*r) kappa dkappa (self-reciprocal pair H_nu H_nu = I)` |
| 925 | `79764918` | `Row` | `inverse Fourier-Bessel / Hankel for radial functions in R**n` | `g(r) = (2*pi)**(-n/2) * r**(1 - n/2) * integral F(kappa) J_(n/2 - 1)(kappa*r) kappa**(n/2) dkappa` |
| 926 | `56e9d17b` | `Row` | `inverse Abel transform` | `if g(y) = 2 * integral(y..inf) f(r) r dr/sqrt(r**2 - y**2) then f(r) = -(1/pi) * integral(r..inf) g'(y) dy/sqrt(y**2 - r**2)` |
| 927 | `9377793a` | `Row` | `Abel-Fourier-Hankel cycle` | `for radial f in R**2 the 1D Fourier transform of its Abel transform (line-integral projection) equals the 2D transform: F_1[A f](k) = 2*pi * integral(0..inf) f(r) J_0(k*r) r dr (central slice theorem); inversion by the Hankel transform followed by the inverse Abel formula` |
| 928 | `11250b66` | `Row` | `inverse Radon transform (parallel beam, 2D)` | `f(x, y) = (1/(4*pi**2)) integral(0..pi) integral(-inf..inf) \|w\| * G(theta, w) e**(i*w*(x*cos(theta) + y*sin(theta))) dw dtheta, G(theta, w) = F_1{R f(theta, .)}(w)` |
| 929 | `729a106e` | `Row` | `inverse Radon, Hilbert form (2D)` | `f(x) = (1/(2*pi)) * integral(0..pi) H[d/ds R f(theta, s)](x.theta) dtheta (Radon inversion via the Hilbert transform of the derivative of the projection)` |
| 930 | `92296468` | `Row` | `inverse Radon in R**n` | `f(x) = (1/2) * (2*pi)**(1 - n) * integral_(S**(n-1)) F_1**(-1){\|w\|**(n-1) F_1{R f(theta, .)}(w)}(x.theta) d theta; local (differential operator) for odd n, nonlocal (Hilbert transform) for even n` |
| 931 | `8397c848` | `Row` | `inverse quantum Fourier transform` | `QFT**(-1) = QFT^dagger: run the QFT circuit in reverse with conjugated phase gates (O(n**2) gates)` |
| 932 | `620307af` | `Row` | `inverse Fourier transform on a finite abelian group` | `f(g) = (1/\|G\|) * sum_(chi in G^) f^(chi) chi(g)` |
| 933 | `bba0497c` | `Row` | `inverse Fourier transform on a nonabelian finite group` | `f(g) = (1/\|G\|) * sum_rho d_rho * tr(rho(g**(-1)) f^(rho))` |
| 934 | `70149ac3` | `Row` | `inverse spherical harmonic transform` | `f(theta, phi) = sum_(l, m) f_lm Y_lm(theta, phi), f_lm = integral f conj(Y_lm) d Omega; fast algorithms O(L**2 log**2 L)` |


#### P06.C09 Phase retrieval, minimum phase and spectral factorization  (leaves 935..963, 29 leaves)

| ord | key | kind | expression | formula / algorithm |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 935 | `7a15ad13` | `Row` | `phase retrieval problem` | `recover f (or x) from \|F\| alone (plus constraints such as support, positivity, known intensity in another plane); the autocorrelation f star f = IFT(\|F\|**2) is always available (Patterson function)` |
| 936 | `9f362ebf` | `Row` | `trivial ambiguities` | `f(t) -> e**(i*phi)*f(t), f(t) -> f(t - t0), f(t) -> conj(f(-t)) all have the same Fourier magnitude (global phase, translation, conjugate-flip); solutions are unique only modulo these` |
| 937 | `79d097ad` | `Row` | `one-dimensional non-uniqueness` | `a finite sequence of length N has a polynomial z-transform with N - 1 zeros; reflecting any subset of zeros z_k -> 1/conj(z_k) keeps \|F\| (up to a constant factor), giving up to 2**(N - 1) zero-reflection choices (some related by the trivial ambiguities) with the same magnitude` |
| 938 | `a1aa3659` | `Row` | `two-dimensional uniqueness (Bruck-Sodin, Hayes)` | `a 2D (or higher) finitely supported signal whose z-transform is irreducible over the complex polynomials is uniquely determined by \|F\| up to the trivial ambiguities; irreducible polynomials are generic, so almost all 2D signals are unique` |
| 939 | `45f31b13` | `Row` | `oversampling condition` | `sampling \|F\| at least twice per dimension (oversampling ratio > 2 in each dimension, i.e. autocorrelation support covered) is needed to capture the autocorrelation; the number of intensity data must exceed the number of unknowns (in 2D about twice as many)` |
| 940 | `06ab8b2b` | `Row` | `Gerchberg-Saxton algorithm` | `iterate: F_k = FFT(g_k); G_k = \|F_known\| * F_k/\|F_k\|; g'_k = IFFT(G_k); g_(k+1) = P_support(g'_k) (or replace the magnitude by the known object-plane magnitude); the error \|\|\|F_k\| - \|F\|\|_2 is non-increasing` |
| 941 | `3243cd14` | `Row` | `error reduction (Fienup)` | `same as Gerchberg-Saxton with a support/positivity constraint in object space: g_(k+1) = P_S P_M g_k; equivalent to alternating projections onto the Fourier-magnitude set M and the object constraint set S; monotone but stagnates in local minima` |
| 942 | `e485cdb4` | `Row` | `hybrid input-output (HIO)` | `g_(k+1)(t) = g'_k(t) if t satisfies the object constraints, g_k(t) - beta*g'_k(t) otherwise (beta ~ 0.5 to 1); escapes stagnation, not monotone` |
| 943 | `3c6d7894` | `Row` | `difference map (Elser)` | `x_(k+1) = x_k + beta*(P_A(f_B(x_k)) - P_B(f_A(x_k))) with f_A(x) = P_A(x) - (P_A(x) - x)/beta and f_B(x) = P_B(x) + (P_B(x) - x)/beta; fixed points give solutions of the intersection problem; beta = 1 reduces to Douglas-Rachford` |
| 944 | `11b76fcd` | `Row` | `relaxed averaged alternating reflections (RAAR)` | `x_(k+1) = beta*(x_k + R_S R_M x_k)/2 + (1 - beta)*P_M x_k with reflections R = 2P - I; more robust than HIO in the presence of noise` |
| 945 | `2c77e81a` | `Row` | `Douglas-Rachford splitting for phase retrieval` | `x_(k+1) = (x_k + R_S R_M x_k)/2; converges for convex sets, serves as a heuristic for the nonconvex magnitude constraint` |
| 946 | `f277c79a` | `Row` | `charge flipping (Oszlanyi-Suto)` | `flip the sign of electron density below a threshold delta, Fourier transform, keep the calculated phases with the observed amplitudes (zero for unobserved reflections), inverse transform, repeat; ab initio crystal structure solution without prior phases` |
| 947 | `e91fa844` | `Row` | `shrinkwrap` | `HIO or RAAR with the support updated periodically by thresholding a Gaussian-blurred current estimate (self-consistent support)` |
| 948 | `26d1289a` | `Row` | `Wirtinger flow` | `minimize f(z) = (1/(2m)) sum_r (\|a_r^H z\|**2 - y_r)**2 by gradient descent from a spectral initialization; converges linearly to the global solution for Gaussian measurements with m >= C*n*log n samples (Candes-Li-Soltanolkotabi)` |
| 949 | `3438346d` | `Row` | `PhaseLift` | `lift to the rank-one matrix X = x*x^H, solve min trace(X) s.t. \|a_r^H X a_r\| = y_r, X >= 0 (semidefinite program): exact recovery for m >= C*n random Gaussian measurements (Candes-Strohmer-Voroninski)` |
| 950 | `155156f8` | `Row` | `PhaseCut` | `semidefinite relaxation min over unit-modulus phases u of u^H M u with M = diag(b)(I - A A^+)diag(b) for measurements b = \|A x\| (Waldspurger-d'Aspremont-Mallat)` |
| 951 | `2d4183a7` | `Row` | `ptychography (PIE, ePIE)` | `scanning a localized probe with overlapping illuminated regions (overlap about 60 to 70 percent) gives redundant Fourier-magnitude data; update object O_(k+1) = O_k + alpha*conj(P)*(psi' - psi)/max\|P\|**2 and the probe analogously; uniqueness follows from the overlap` |
| 952 | `39cce539` | `Row` | `Fourier ptychography` | `LED-array illumination shifts the object spectrum in the pupil; synthetic aperture NA_total = NA_objective + NA_illumination; phase retrieval by sequential or alternating projections combining low-resolution intensity images` |
| 953 | `7082fd17` | `Row` | `holography and phase from two planes` | `off-axis hologram resolves phase by the carrier frequency; two or more intensity planes (Gerchberg-Saxton, Fienup) or the transport-of-intensity equation k*dI/dz = -div(I*grad phi) recover phase` |
| 954 | `48b6d502` | `Row` | `transport-of-intensity equation` | `k * dI/dz = -div(I * grad(phi)) for paraxial fields of intensity I and phase phi; for nearly uniform I = I0: Laplacian(phi) = -k*(dI/dz)/I0, solved by FFT as phi = (k/I0) * F**(-1)[F{dI/dz}/\|w\|**2] (zero frequency excluded)` |
| 955 | `153316e5` | `Row` | `Hilbert transform relation for minimum phase` | `for F analytic and zero-free in Im w < 0 (causal minimum-phase, convention A) with ln F of controlled growth: arg F(w) = -H[ln\|F\|](w) with H the Hilbert transform in the variable w (check: F = 1/(a + i*w) gives ln\|F\| = -ln(a**2 + w**2)/2 and arg F = -atan(w/a)); the magnitude determines the minimum-phase phase uniquely` |
| 956 | `4bb3f9cc` | `Row` | `cepstrum` | `c[n] = IDFT(log \|X[k]\|) (real cepstrum); complex cepstrum c^[n] = IDFT(log X[k]) with unwrapped phase` |
| 957 | `7a21c4e2` | `Row` | `minimum-phase reconstruction from the magnitude` | `fold the real cepstrum: c_min[0] = c[0], c_min[n] = 2*c[n] for 0 < n < N/2, c_min[N/2] = c[N/2], c_min[n] = 0 for n > N/2; then X_min = exp(DFT(c_min)); the result has the prescribed magnitude and zeros inside the unit circle` |
| 958 | `f875e2fd` | `Row` | `homomorphic deconvolution` | `log of the spectrum turns convolution into addition: x1 * x2 -> c^1 + c^2; separate in the quefrency domain, exponentiate back` |
| 959 | `914b5d0f` | `Row` | `Fejer-Riesz theorem` | `a trigonometric polynomial r(w) = sum_(k=-n..n) r_k e**(i*k*w) >= 0 on the circle can be written r(w) = \|p(e**(i*w))\|**2 with a polynomial p of degree n (zeros of p can be chosen in the closed unit disc: minimum phase factor)` |
| 960 | `012464f2` | `Row` | `Kolmogorov-Szego spectral factorization` | `a spectral density S(w) with integral ln S(w) dw > -inf factors as S = \|H(e**(i*w))\|**2 with H analytic and zero-free in the unit disc (outer function): H = exp((1/(4*pi)) integral (e**(i*w) + z)/(e**(i*w) - z) ln S(w) dw)` |
| 961 | `dcaf91dc` | `Row` | `Szego-Kolmogorov prediction error` | `minimal one-step prediction error variance sigma_p**2 = exp((1/(2*pi)) integral(-pi..pi) ln S(w) dw)` |
| 962 | `7fc0fbc4` | `Row` | `Wiener-Hopf factorization` | `S(w) = S_+(w)*S_-(w) with S_+ analytic in the upper half plane (causal) and S_- = conj(S_+); causal Wiener filter H = (1/S_+) * [S_xd/S_-]_+ where [.]_+ is the causal projection (partial fractions, causal part)` |
| 963 | `78a25023` | `Row` | `uniqueness of the phase from analyticity` | `an entire function of exponential type with zeros reflected across the real axis has the same magnitude on R: uniqueness in the Paley-Wiener class requires extra information (Walther 1963)` |


#### P06.C10 Deconvolution and linear inverse filters (model y = h * x + n, Y = H X + N in frequency)  (leaves 964..991, 28 leaves)

| ord | key | kind | expression | formula |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 964 | `651d95c0` | `Row` | `naive inverse filter` | `X_hat(w) = Y(w)/H(w): noise amplified by 1/\|H\|; undefined at zeros of H; unstable for band-limited or decaying H` |
| 965 | `eb3737c7` | `Row` | `noise amplification of the inverse filter` | `E\|X_hat - X\|**2 = integral S_n(w)/\|H(w)\|**2 dw/(2*pi): diverges when \|H\| decays at the rate of the noise-free signal spectrum` |
| 966 | `c2e8a436` | `Row` | `Wiener deconvolution filter` | `G(w) = conj(H(w))/(\|H(w)\|**2 + S_n(w)/S_x(w)); X_hat = G*Y minimizes E\|x - x_hat\|**2 over linear shift-invariant filters` |
| 967 | `1230d7c9` | `Row` | `Wiener filter with constant noise-to-signal ratio` | `G = conj(H)/(\|H\|**2 + K), K = sigma_n**2/sigma_x**2 (the common regularized inverse filter)` |
| 968 | `9a93476e` | `Row` | `minimum mean-square error of the Wiener filter` | `MSE = (1/(2*pi)) * integral S_x*S_n/(\|H\|**2*S_x + S_n) dw` |
| 969 | `de9e827c` | `Row` | `Wiener denoising (H = 1)` | `G = S_x/(S_x + S_n): attenuates frequencies where the signal-to-noise ratio is low` |
| 970 | `a2294b66` | `Row` | `orthogonality principle` | `the error x - x_hat is uncorrelated with the data y for the Wiener solution: S_(xy) = G * S_yy` |
| 971 | `57c40de1` | `Row` | `Tikhonov regularization` | `X_lambda = argmin \|\|h*x - y\|\|**2 + lambda*\|\|L x\|\|**2 -> X_lambda(w) = conj(H)*Y/(\|H\|**2 + lambda*\|L(w)\|**2); L = I gives the Wiener filter with K = lambda, L = derivative gives \|L\|**2 = w**2` |
| 972 | `b2c2e075` | `Row` | `Tikhonov with smoothness penalty` | `X_lambda = conj(H)*Y/(\|H\|**2 + lambda*(1 + w**2)**s): filters out high frequencies faster than white-noise Wiener; Sobolev regularization` |
| 973 | `15564373` | `Row` | `truncated spectral inverse` | `X_hat = Y/H for \|H(w)\| > eps, 0 otherwise (spectral cutoff = truncated SVD in the Fourier domain)` |
| 974 | `7b703484` | `Row` | `Landweber iteration` | `x_(k+1) = x_k + tau*h^* * (y - h * x_k), 0 < tau < 2/max\|H\|**2: spectrum X_k = (1 - (1 - tau*\|H\|**2)**k) * Y/H, a polynomial spectral filter; k acts as regularization parameter` |
| 975 | `3bebb166` | `Row` | `Van Cittert iteration` | `x_(k+1) = x_k + (y - h * x_k): the case tau = 1 with H real in [0, 1]` |
| 976 | `b0da6766` | `Row` | `conjugate gradients on the normal equations (CGLS)` | `regularization by early stopping: iterate k plays the role of lambda; each iteration costs two FFT convolutions` |
| 977 | `3c97b9de` | `Row` | `Richardson-Lucy (Poisson noise)` | `x_(k+1) = x_k * [ h^~ * (y/(h * x_k)) ] (elementwise, h^~(t) = h(-t)): preserves positivity and total flux, increases the Poisson likelihood monotonically; amplifies noise at large k` |
| 978 | `930a3940` | `Row` | `Morozov discrepancy principle` | `choose lambda so that \|\|h * x_lambda - y\|\| = delta (noise level): for Tikhonov regularization with source condition x in range((K*K)**mu), 0 < mu <= 1, the error is O(delta**(2*mu/(2*mu + 1)))` |
| 979 | `6a434062` | `Row` | `L-curve and GCV` | `L-curve: corner of the log-log plot of \|\|x_lambda\|\| versus \|\|h * x_lambda - y\|\|; generalized cross-validation GCV(lambda) = \|\|(I - A_lambda) y\|\|**2/(trace(I - A_lambda))**2 minimized over lambda` |
| 980 | `6ba14d8d` | `Row` | `Picard condition` | `the problem K x = y with singular system (sigma_k, u_k, v_k) has a solution in L**2 iff sum_k \|<y, u_k>\|**2/sigma_k**2 < inf; noisy coefficients violate it beyond the noise floor` |
| 981 | `cb0ed7cd` | `Row` | `Fourier singular values of convolution` | `for K = h * (periodic), singular values are \|H(w_k)\|, singular functions e**(i*w_k*t): the Tikhonov filter factors are \|H\|**2/(\|H\|**2 + lambda)` |
| 982 | `38c811e4` | `Row` | `Hadamard well-posedness` | `existence, uniqueness, continuous dependence on data; Fourier-multiplier inverses 1/H with \|H\| -> 0 at inf violate the third condition` |
| 983 | `6a238f32` | `Row` | `degree of ill-posedness` | `symbol decaying like \|w\|**(-a) (a > 0) gives a mildly ill-posed problem (Radon a = 1/2, integration a = 1, Abel a = 1/2); symbol e**(-c*\|w\|**p) (heat equation backward, Laplace inversion, Gaussian blur) gives a severely ill-posed problem` |
| 984 | `fb5c58e8` | `Row` | `blur transfer functions` | `Gaussian blur e**(-sigma**2*\|k\|**2/2); motion blur of length L: sinc(w*L/2)*e**(-i*w*L/2) (zeros at w = 2*pi*n/L: information lost); defocus (pillbox of radius R): 2*J_1(\|k\|*R)/(\|k\|*R) (zeros at roots of J_1)` |
| 985 | `9df1338c` | `Row` | `blind deconvolution ambiguities` | `y = h * x is invariant under x -> a*x(. - s), h -> h(. + s)/a and under mixing of common factors in the z-transform; uniqueness needs priors (sparsity, positivity, minimum support, low rank)` |
| 986 | `4d09d471` | `Row` | `matched filter` | `the linear filter maximizing the output SNR at time T for known signal s in noise of spectrum S_n is H(w) = c * conj(S(w)) * e**(-i*w*T)/S_n(w); output SNR = (1/(2*pi)) integral \|S\|**2/S_n dw` |
| 987 | `2603c9a4` | `Row` | `inverse filtering of the backward heat equation` | `u(0) = F**(-1)[e**(D*k**2*t) U(t)]: noise amplified by e**(D*k**2*t); truncating at \|k\| <= k_c = sqrt(ln(1/delta)/(D*t)) bounds the amplification by 1/delta and gives only logarithmic stability: error ~ (ln(1/delta))**(-p/2) for solutions bounded in H**p` |
| 988 | `86b61e5d` | `Row` | `deconvolution with total variation (Rudin-Osher-Fatemi)` | `min_x \|\|h * x - y\|\|**2/2 + lambda*TV(x): edge-preserving; solved by primal-dual splitting using FFT for the convolution step` |
| 989 | `fb581aba` | `Row` | `plug-and-play and unrolled FFT solvers` | `ADMM or half-quadratic splitting alternate an FFT-domain Wiener-type solve X = F**(-1)[(conj(H)Y + rho*Z_hat)/(\|H\|**2 + rho)] with a denoiser step (learned prior)` |
| 990 | `119a83c1` | `Row` | `Wiener-Hopf causal deconvolution` | `for causal H the optimal causal estimator uses the spectral factorization of \|H\|**2*S_x + S_n and the causal projection of the cross-spectrum` |
| 991 | `84b4fa42` | `Row` | `Kalman-Bucy as the recursive Wiener filter` | `for rational spectra the causal Wiener filter equals the steady-state Kalman filter (algebraic Riccati equation)` |


#### P06.C11 Tomography, Radon inversion and filtered back-projection filters (ordinary frequency nu used for the ramp filter, convention B unless stated; g_theta(s) = R f(theta, s))  (leaves 992..1016, 25 leaves)

| ord | key | kind | expression | formula |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 992 | `5d2b0ca6` | `Row` | `Radon transform (2D)` | `R f(theta, s) = integral f(s*cos(theta) - u*sin(theta), s*sin(theta) + u*cos(theta)) du = line integral along the line x.theta = s` |
| 993 | `e9c272d0` | `Row` | `central slice theorem` | `F_1{R f(theta, .)}(w) = F_2{f}(w*cos(theta), w*sin(theta)) (1D transform of a projection equals the 2D transform along a line through the origin at angle theta)` |
| 994 | `cd570d70` | `Row` | `direct Fourier reconstruction` | `interpolate the polar samples F_2{f}(w*theta) to a Cartesian grid (gridding or the pseudo-polar FFT) and apply the 2D inverse FFT` |
| 995 | `2d26e9b8` | `Row` | `back-projection operator` | `(R# g)(x) = integral(0..pi) g(theta, x.theta) dtheta (adjoint of R); R# R f = f * (1/\|x\|) in 2D (blurring kernel 2/\|x\| over theta in [0, 2*pi), 1/\|x\| over [0, pi))` |
| 996 | `cba534f2` | `Row` | `filtered back-projection (parallel beam)` | `f(x, y) = integral(0..pi) Q_theta(x*cos(theta) + y*sin(theta)) dtheta, Q_theta(s) = integral S_theta(nu) \|nu\| e**(2*pi*i*nu*s) dnu with S_theta = F{g_theta} (Kak-Slaney form)` |
| 997 | `1abd0814` | `Row` | `FBP as filtering of projections` | `Q_theta = g_theta * h with the ramp-filter kernel h = F**(-1){\|nu\|} = -1/(2*pi**2*s**2) (finite part); then back-project` |
| 998 | `0e085528` | `Row` | `ramp filter in angular frequency` | `H(w) = \|w\|/(4*pi**2) in convention A with f = integral_0^pi integral G \|w\| e**(i*w*s) dw dtheta/(4*pi**2)` |
| 999 | `21a686ef` | `Row` | `Ram-Lak (ramp) filter` | `H(nu) = \|nu\| for \|nu\| <= 1/(2*tau) (sampling interval tau): kernel h[0] = 1/(4*tau**2), h[n] = 0 (n even, n != 0), h[n] = -1/(pi**2*n**2*tau**2) (n odd)` |
| 1000 | `2a8ba77b` | `Row` | `Shepp-Logan filter` | `H(nu) = \|nu\| * sin(pi*nu*tau)/(pi*nu*tau): kernel h[n] = -2/(pi**2*tau**2*(4*n**2 - 1)) for all integer n (h[0] = 2/(pi**2*tau**2))` |
| 1001 | `210c8cdc` | `Row` | `cosine filter` | `H(nu) = \|nu\| * cos(pi*nu*tau) for \|nu\| <= 1/(2*tau)` |
| 1002 | `5591a4e1` | `Row` | `generalized Hamming / Hann filters` | `H(nu) = \|nu\| * (alpha + (1 - alpha)*cos(2*pi*nu*tau)) with alpha = 0.54 (Hamming) or 0.5 (Hann) for \|nu\| <= 1/(2*tau)` |
| 1003 | `8c6e7643` | `Row` | `Butterworth filter` | `H(nu) = \|nu\| / (1 + (\|nu\|/nu_c)**(2*n)) with cutoff nu_c and order n` |
| 1004 | `a8d9f0fe` | `Row` | `effect of the window on resolution and noise` | `the apodized ramp suppresses high-frequency noise (noise variance amplified by \|nu\|**2 in the plain ramp) at the cost of resolution; Ram-Lak has the highest resolution and noise, Hann the lowest` |
| 1005 | `bb38b28b` | `Row` | `sampling requirement` | `for an object of diameter D resolved to detector spacing tau: number of projections over 180 degrees N_theta ~ (pi/2) * N_detector (= pi*D/(2*tau)); fewer views give streak artifacts` |
| 1006 | `0c9f50a9` | `Row` | `fan-beam FBP (equiangular, source distance D)` | `weight each projection by D*cos(gamma), convolve with g(gamma) = (1/2)*(gamma/sin(gamma))**2 * h(gamma), back-project with the weight 1/L(x, beta)**2 (L the source-to-pixel distance)` |
| 1007 | `069484b6` | `Row` | `Helgason-Ludwig range conditions` | `g(theta, s) = R f(theta, s) for f in S iff g is even (g(theta + pi, -s) = g(theta, s)), rapidly decaying, and each moment integral s**k g(theta, s) ds is a homogeneous polynomial of degree k in (cos(theta), sin(theta))` |
| 1008 | `7639bce4` | `Row` | `ill-posedness of the Radon inversion` | `R is smoothing of order (n - 1)/2 in Sobolev scales: \|\|R f\|\|_(H**(s + (n-1)/2)) ~ \|\|f\|\|_(H**s); the inversion amplifies noise by \|w\|**((n-1)/2) (the ramp filter); mildly ill-posed` |
| 1009 | `36ad9201` | `Row` | `limited-angle tomography` | `with angular range < pi (missing wedge), F_2{f} is unknown in a double cone: stable reconstruction impossible; streaks along missing directions; singularities with normals in the missing range are invisible (microlocal analysis)` |
| 1010 | `2dba804c` | `Row` | `interior and truncated problems` | `exact interior (region-of-interest) reconstruction is non-unique without extra knowledge (Natterer; Kudo et al.); lambda-tomography recovers edges via (-Laplacian)**(1/2) R# R f` |
| 1011 | `20c07a85` | `Row` | `Tuy data sufficiency (cone-beam)` | `exact 3D reconstruction needs every plane through the object to meet the source orbit; Grangeat/Katsevich formulas, Feldkamp-Davis-Kress approximation for circular orbits` |
| 1012 | `d1601f85` | `Row` | `Radon transform in 3D (plane integrals)` | `f(x) = -(1/(8*pi**2)) * Laplacian_x integral_(S**2) R f(theta, x.theta) d theta (local inversion; contrast with the nonlocal 2D formula)` |
| 1013 | `bf3d1e36` | `Row` | `iterative tomography` | `ART (Kaczmarz): x_(k+1) = x_k + lambda*(y_i - a_i.x_k) a_i/\|\|a_i\|\|**2; SIRT: x_(k+1) = x_k + C*A^T*R*(y - A*x_k); MLEM (Poisson, PET): x_(k+1) = x_k * A^T(y/(A*x_k)) / (A^T*1); OSEM for acceleration` |
| 1014 | `9a12bc58` | `Row` | `attenuated Radon transform (SPECT)` | `inversion by Novikov's explicit formula (2002) for the attenuation a(x) known` |
| 1015 | `6fa2e4e8` | `Row` | `diffraction tomography` | `Fourier diffraction theorem: the 1D Fourier transform of the scattered field measured on a line gives the 3D object spectrum on a semicircle (2D) or spherical cap (3D) of radius k0 (Ewald sphere): O(k0*(s_hat - s_hat_0))` |
| 1016 | `703f863e` | `Row` | `X-ray CT reconstruction quality` | `cupping/beam hardening: polychromatic beams break the linearity of the Radon model; Hounsfield unit HU = 1000*(mu - mu_water)/mu_water` |


#### P06.C12 Super-resolution, line spectra recovery and band-limited extrapolation  (leaves 1017..1036, 20 leaves)

| ord | key | kind | expression | formula / result |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1017 | `01317162` | `Row` | `Prony's method` | `K exponentials x[n] = sum_k c_k z_k**n are determined by 2K samples: solve the Hankel system for the annihilating polynomial p(z) = prod (z - z_k) = sum a_j z**j (a_K = 1), find its roots z_k, then solve the Vandermonde system for c_k` |
| 1018 | `8330c761` | `Row` | `annihilating filter` | `the filter a with sum_j a_j x[n + j] = 0 for all n annihilates the K-term exponential sum; its roots are the nodes z_k = e**(i*w_k) (frequencies)` |
| 1019 | `d241a99d` | `Row` | `matrix pencil (Hua-Sarkar)` | `Y0 = [x[i + j]], Y1 = [x[i + j + 1]] (Hankel, size L x (N - L)): the signal poles z_k are the nonzero generalized eigenvalues of Y1 - z*Y0 (rank K); more robust than Prony in noise` |
| 1020 | `31e91f29` | `Row` | `ESPRIT for line spectra` | `rotational invariance of the signal subspace: Psi = (U_1^H U_1)**(-1) U_1^H U_2 with U_1, U_2 the first/last rows of the signal subspace basis; z_k = eigenvalues of Psi` |
| 1021 | `2855b463` | `Row` | `MUSIC for line spectra` | `pseudo-spectrum 1/\|\|P_noise e(w)\|\|**2 on a frequency grid; peaks at the true frequencies` |
| 1022 | `8a84eede` | `Row` | `Vandermonde conditioning (Moitra 2015)` | `for M consecutive samples and nodes e**(2*pi*i*theta_k) with wrap-around separation Delta = min \|theta_j - theta_k\| (in cycles) and M > 1/Delta + 1: M - 1/Delta - 1 <= sigma_min**2 and sigma_max**2 <= M + 1/Delta - 1; below the Rayleigh limit Delta < 1/M the condition number grows exponentially in the size of the clusters` |
| 1023 | `0027b0ce` | `Row` | `super-resolution factor (SRF)` | `SRF = (Rayleigh length)/(minimum separation); for s sources clustered within a Rayleigh cell the minimax error in recovering them from noisy band-limited data scales like noise * SRF**(2*s - 1) (Demanet-Nguyen): polynomial degradation with exponent 2*s - 1` |
| 1024 | `b0eaa5e6` | `Row` | `Candes-Fernandez-Granda minimal separation` | `for a measure sum_k c_k delta(t - t_k) on the circle [0, 1) observed through the Fourier coefficients at integer frequencies \|k\| <= f_c, total-variation norm minimization recovers it exactly if min_(j != k) \|t_j - t_k\| >= 2/f_c (improved by Fernandez-Granda to about 1.26/f_c)` |
| 1025 | `6bb8a88c` | `Row` | `dual certificate and atomic norm` | `exact recovery by min \|\|mu\|\|_TV s.t. F_n mu = y holds iff a dual trigonometric polynomial q(t) with \|q\| <= 1, q(t_k) = sign(c_k) exists; equivalent to a semidefinite program via the Carathéodory-Toeplitz lemma (Tang-Bhaskar-Shah-Recht)` |
| 1026 | `267cc39d` | `Row` | `Carathéodory-Toeplitz` | `a positive semidefinite Toeplitz matrix of rank r < n has a unique Vandermonde decomposition sum_(k=1..r) p_k*v(w_k)*v(w_k)^H with distinct nodes w_k` |
| 1027 | `374f4767` | `Row` | `Cadzow denoising` | `alternately project a noisy data vector onto Hankel-structured matrices and onto rank K by SVD; restores the low-rank line-spectrum structure` |
| 1028 | `99eafbb4` | `Row` | `sparse spike deconvolution` | `min \|\|x\|\|_1 s.t. \|\|h * x - y\|\|_2 <= eps; stable if the spikes are separated by more than the resolution cell of h (Rayleigh length); Beurling LASSO in the measure space` |
| 1029 | `1441862e` | `Row` | `Papoulis-Gerchberg extrapolation` | `band-limited f with spectrum in [-W, W] known on [-T, T]: iterate f_(k+1) = P_T[f_0] + (1 - P_T) P_W f_k (P_W = band-limiting by FFT, P_T = restoring the known data); converges to the unique band-limited extrapolation in the noiseless case` |
| 1030 | `9c41e2b6` | `Row` | `analytic continuation and extrapolation instability` | `a band-limited f is entire, so its values on [-T, T] determine it everywhere, but with data noise of level delta the extrapolation error grows exponentially with the distance (like delta*e**(c*W*\|t\|)) beyond [-T, T]: logarithmic stability, only a bounded distance is recoverable` |
| 1031 | `a4ff5ac9` | `Row` | `Slepian prolate expansion` | `band-limited f is expanded in prolate spheroidal wave functions psi_n, orthogonal on both R and [-T, T]; from data on [-T, T] the coefficients are c_n = (1/lambda_n(c)) integral(-T..T) f psi_n with lambda_n(c) falling super-exponentially for n > 2*c/pi (c = W*T): truncating the expansion regularizes the extrapolation` |
| 1032 | `ef060432` | `Row` | `missing samples in band-limited signals` | `a bandlimited signal sampled above Nyquist with a missing set of samples is recoverable if the density of the remaining samples exceeds the Nyquist density (Beurling); iterative Marvasti/Papoulis-Gerchberg-type solver with the sinc-kernel projections` |
| 1033 | `15195efe` | `Row` | `spectral extrapolation by linear prediction (AR / maximum entropy)` | `Burg's maximum-entropy spectrum matches the first p + 1 autocorrelation lags and maximizes the entropy rate integral ln S dw: extends the autocorrelation sequence beyond the measured lags by r[m] = -sum a_k r[m - k]` |
| 1034 | `b0568cf1` | `Row` | `Fourier ptychography and synthetic aperture` | `stitching shifted pupil regions in the Fourier plane extends the cutoff from NA_obj/lambda to (NA_obj + NA_illum)/lambda; resolution gain by phase retrieval` |
| 1035 | `dda721c9` | `Row` | `structured illumination microscopy` | `frequency mixing moves high-frequency object information into the passband: O_hat(k - k_pattern) recovered by 3 phases per orientation; resolution improves by a factor of up to 2` |
| 1036 | `6fd53042` | `Row` | `stimulated emission depletion and localization microscopy` | `non-linear and sparsity-based ways around the diffraction limit; localization precision sigma ~ s/sqrt(N) for N detected photons (PSF width s)` |


#### P06.C13 Inverse NUFFT and recovery from irregular Fourier data  (leaves 1037..1047, 11 leaves)

| ord | key | kind | expression | formula / algorithm |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1037 | `91753ff5` | `Row` | `forward and adjoint NUFFT` | `A x = (sum_n x_n e**(-i*w_j*n))_j for nonuniform w_j; adjoint A^H y = (sum_j y_j e**(i*w_j*n))_n; A^H A is a Toeplitz matrix with entries sum_j e**(i*w_j*(n - m))` |
| 1038 | `d89e0228` | `Row` | `adjoint is not the inverse` | `A^H A = Toeplitz of the point density of the samples; direct adjoint reconstruction produces blurring unless the samples are density compensated: A^H W y with weights W` |
| 1039 | `9d8a9389` | `Row` | `density compensation (Jackson, Pipe-Menon, Voronoi)` | `weights w_j proportional to the area of the Voronoi cell of sample j, or Pipe-Menon iteration w <- w/(C*w) with C the convolution (gridding) operator; makes A^H W A approximately the identity` |
| 1040 | `16bbd604` | `Row` | `least-squares inverse NUFFT` | `x = argmin \|\|A x - y\|\|_W**2 solved by conjugate gradients on A^H W A (Toeplitz: each iteration two FFTs of length 2N via circulant embedding, no gridding)` |
| 1041 | `fe8ee771` | `Row` | `iterative inversion of nonuniform samples (Feichtinger-Groechenig)` | `Voronoi-weighted iteration x_(k+1) = x_k + P(y - A x_k) converges for sampling sets with density above the Nyquist density and bounded gaps (Beurling density)` |
| 1042 | `15d4324a` | `Row` | `Kadec and Beurling sampling criteria` | `for PW_W (spectrum in [-W, W]) sample points t_n with \|t_n - n*pi/W\| <= L < pi/(4*W) give a Riesz basis of exponentials (Kadec 1/4); a separated set with lower uniform Beurling density larger than W/pi (for example all gaps smaller than pi/W) is a set of stable sampling` |
| 1043 | `a0a9d6b1` | `Row` | `recovery from polar Fourier samples` | `pseudo-polar FFT (Averbuch et al.) is an exactly invertible, fast approximation of the polar transform; used in rotation-invariant reconstruction (MRI radial, CT)` |
| 1044 | `f38b141e` | `Row` | `radial MRI and spiral MRI` | `k-space trajectories k(t) = (gamma/2*pi) integral G dt; reconstruct by gridding (NUFFT adjoint) with density compensation followed by 2D IFFT; undersampling produces streaks rather than coherent aliasing, favourable to compressed sensing` |
| 1045 | `043ff71b` | `Row` | `type 1 and type 2 inverse problems` | `inverse type 1 (nonuniform points to uniform modes) is solved by CG on the type 2/type 1 composition; computing cost O(N log N + M log(1/eps)) per iteration` |
| 1046 | `41f1b96f` | `Row` | `Lagrange interpolation for nonuniform samples` | `f(t) = sum_n f(t_n) * G(t)/(G'(t_n)*(t - t_n)) with G(t) = prod (1 - t/t_k) (entire function of exponential type); stable only for regular enough t_n` |
| 1047 | `23930796` | `Row` | `sampling with unknown locations` | `recovery of K Diracs from 2K Fourier coefficients (finite rate of innovation) by annihilating filters; noise robustness limited by the Cramer-Rao bound` |


#### P06.C14 Numerical inversion and probabilistic inversion  (leaves 1048..1074, 27 leaves)

| ord | key | kind | expression | formula / algorithm |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1048 | `4f5802ba` | `Row` | `trapezoidal inversion of a spectrum` | `f(x) ~ (dw/(2*pi)) * sum_k F(k*dw) e**(i*k*dw*x) = periodization of f with period 2*pi/dw (aliasing error: sum over images f(x + 2*pi*m/dw)); choose dw < 2*pi/(support length)` |
| 1049 | `bfafe9e4` | `Row` | `FFT grid relations` | `with N points, spectral spacing dw and time spacing dt: dt*dw = 2*pi/N; truncation at \|w\| <= N*dw/2 gives time resolution 2*pi/(N*dw) = dt` |
| 1050 | `0cbe84c6` | `Row` | `truncation error and windowing of the spectrum` | `truncating F at W gives Dirichlet ringing (Gibbs, 9 percent overshoot at jumps of f); taper F with a window (Hann, Gaussian) or use Fejer/Cesaro means` |
| 1051 | `60cb1285` | `Row` | `Filon-type quadrature for oscillatory inverse integrals` | `integral F(w) e**(i*w*t) dw with F interpolated by piecewise polynomials and the exponential integrated exactly: error independent of t*dw (unlike plain Simpson)` |
| 1052 | `031349bc` | `Row` | `characteristic function to density (lattice case)` | `for integer-valued X: P(X = k) = (1/(2*pi)) * integral(-pi..pi) phi(w) e**(-i*w*k) dw ~ (1/N) sum_(j=0..N-1) phi(2*pi*j/N) e**(-2*pi*i*j*k/N): an N-point IFFT of samples of phi (with aliasing P(X = k mod N))` |
| 1053 | `1cb674de` | `Row` | `distribution of a sum of independent integer variables` | `phi_S = prod phi_(X_i): IFFT of the product of FFTs of the probability vectors gives the convolution; compound Poisson: IFFT[exp(lambda*(phi_Y(w) - 1))]` |
| 1054 | `41fb35b9` | `Row` | `Gil-Pelaez with numerical integration` | `F(x) = 1/2 - (1/pi) integral(0..inf) Im(e**(-i*w*x) phi(w))/w dw; the integrand is regular at 0 (limit E[X] - x) and decays with phi; use adaptive Gauss-Kronrod` |
| 1055 | `cd20fe84` | `Row` | `Carr-Madan FFT option pricing` | `call value C(k) = (e**(-alpha*k)/pi) integral(0..inf) e**(-i*v*k) psi(v) dv with psi(v) = e**(-r*T) phi_T(v - (alpha + 1)*i) / (alpha**2 + alpha - v**2 + i*(2*alpha + 1)*v), k = ln K, damping alpha > 0 with E[S_T**(alpha + 1)] < inf; evaluated on a log-strike grid by FFT` |
| 1056 | `1be8b46b` | `Row` | `COS method (Fang-Oosterlee)` | `density f(x) ~ sum'_(k=0..N-1) A_k cos(k*pi*(x - a)/(b - a)), A_k = (2/(b - a)) * Re(phi(k*pi/(b - a)) * e**(-i*k*pi*a/(b - a))) (first term halved), with [a, b] covering the effective support; exponential convergence for smooth densities` |
| 1057 | `17e5b3c7` | `Row` | `deconvolution kernel density estimator` | `for Y = X + eps with known error characteristic function phi_eps: f_hat_X(x) = (1/(2*pi)) integral e**(-i*w*x) phi_Y_hat(w) K_hat(h*w)/phi_eps(w) dw (Stefanski-Carroll, Fan); rates: ordinary smooth eps give polynomial rates in n, Gaussian eps give only (log n)**(-s/2)` |
| 1058 | `6207c23f` | `Row` | `Durbin / Crump / Dubner-Abate Laplace inversion` | `f(t) ~ (e**(a*t)/T) * [Re(F(a))/2 + sum_(k>=1) Re(F(a + i*k*pi/T) e**(i*k*pi*t/T))] for 0 < t < 2*T: Fourier series on [0, 2*T] with the contour shift a (error e**(-2*a*T) related to aliasing); accelerate with epsilon-algorithm (Crump) or Euler summation (Abate-Whitt)` |
| 1059 | `b2d8b781` | `Row` | `Talbot contour (numerical Laplace/Fourier-Laplace inversion)` | `deform the Bromwich line to a curve wrapping the negative real axis and apply the trapezoidal rule in the contour parameter: geometric (exponential) convergence in the number of nodes with a fixed contour shape; suited to F(s) analytic away from the negative real axis (Weideman-Trefethen)` |
| 1060 | `2072dce3` | `Row` | `inverse FFT for series of distributions with atoms` | `atoms produce non-decaying phi (Gibbs, slow convergence); remove atoms analytically (subtract their contribution e**(i*w*x_j)) before inversion` |
| 1061 | `16c82a7d` | `Row` | `SAR image formation` | `the range-compressed phase history is a (2D) Fourier transform of the ground reflectivity on an annulus sector; polar format algorithm or Stolt-interpolated omega-k algorithm followed by a 2D IFFT` |
| 1062 | `d5e7e7ef` | `Row` | `pulse compression (radar)` | `inverse transform of S(w)*conj(S_ref(w)): matched filtering of a linear FM chirp of bandwidth B and duration T gives a sinc-shaped peak of width 1/B (compression ratio T*B)` |
| 1063 | `95c273b6` | `Row` | `FTIR spectroscopy` | `interferogram I(x) = integral B(nu) cos(2*pi*nu*x) dnu (path difference x); spectrum B(nu) = 2 integral(0..L) I(x) cos(2*pi*nu*x) dx; resolution about 1/L (L maximal path difference), apodization to suppress sinc leakage, Mertz phase correction for asymmetric interferograms` |
| 1064 | `822623d4` | `Row` | `NMR spectrum from FID` | `S(w) = integral(0..T) s(t) e**(-i*w*t) dt (complex FFT of the quadrature FID); apodization with e**(-lb*pi*t) (Lorentzian broadening) or a Gaussian; zero filling; phase correction phi0 + phi1*w` |
| 1065 | `93b88026` | `Row` | `MRI image reconstruction` | `fully sampled Cartesian k-space: image = IFFT2 of the complex k-space (centre of k-space carries contrast, periphery carries detail); undersampled: zero-filled IFFT has the aliasing point-spread function IFFT2(mask)` |
| 1066 | `a54c5222` | `Row` | `compressed-sensing MRI` | `min_x \|\|F_u x - y\|\|_2**2/2 + lambda*\|\|Psi x\|\|_1 with F_u the undersampled Fourier operator and Psi a wavelet/TV sparsifying transform; solved by proximal gradient (ISTA/FISTA) with IFFT/FFT per iteration` |
| 1067 | `34222e1f` | `Row` | `data consistency in learned MRI reconstruction` | `x_(k+1) = F**(-1)[ M * y + (1 - M) * F(x_net) ] replaces the sampled k-space entries by the acquired values (for noise-free data); unrolled networks (VarNet, MoDL) alternate denoiser and data-consistency (conjugate gradient) layers` |
| 1068 | `4088c9fb` | `Row` | `holographic reconstruction` | `back-propagate the complex hologram field by the angular spectrum transfer function with z -> -z (or the conjugate): U_0 = F**(-1)[F{U_z} * H**(-1)], with evanescent components cut off` |
| 1069 | `064dfb39` | `Row` | `vocoders and neural audio inversion` | `the inverse STFT (overlap-add of IFFT frames) reconstructs waveforms from magnitude-phase spectrograms; mel spectrograms are inverted by the mel pseudo-inverse followed by Griffin-Lim or a neural vocoder (HiFi-GAN, iSTFTNet)` |
| 1070 | `2d5fd047` | `Row` | `inverse FNO / spectral layers` | `a Fourier neural operator layer applies FFT, multiplication by a learned truncated complex weight on the lowest modes, and IFFT; the IFFT output is real by Hermitian symmetry of the retained modes` |
| 1071 | `77566d58` | `Row` | `inverse of random Fourier features` | `the kernel k(x - y) is recovered as E[z(x).z(y)] by Bochner's theorem; given a kernel the spectral density is its inverse Fourier transform p(w) = (2*pi)**(-d) integral k(delta) e**(-i*w.delta) d delta` |
| 1072 | `6f39ed45` | `Row` | `Fourier-domain filtering design: impulse response from frequency response` | `h(t) = F**(-1){H(w)}; causal realizability requires the Paley-Wiener condition integral \|ln\|H(w)\|\|/(1 + w**2) dw < inf; zero-phase FIR from a sampled magnitude by IDFT` |
| 1073 | `1663c42f` | `Row` | `quantum momentum to position representation` | `psi(x) = (2*pi*hbar)**(-1/2) integral psi_tilde(p) e**(i*p*x/hbar) dp` |
| 1074 | `1e889e4c` | `Row` | `crystallography: electron density from structure factors` | `rho(x) = (1/V) sum_(hkl) F(hkl) e**(-2*pi*i*(h*x + k*y + l*z)); with phases unknown use direct methods or the charge-flipping algorithm; a Fourier synthesis with calculated phases and observed amplitudes (F_obs, phi_calc) gives the electron-density map; difference maps (F_obs - F_calc) e**(i*phi_calc)` |


#### P06.C15 Multidimensional and radial inversion formulas (R**n, f(x) = (2*pi)**(-n) integral F(k) e**(i*k.x) d**n k, kappa = \|k\|, r = \|x\|)  (leaves 1075..1108, 34 leaves)

| ord | key | kind | expression | inverse transform f(x) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1075 | `5331c860` | `Row` | `e**(-\|k\|**2/(4*a)) (a > 0)` | `(a/pi)**(n/2) * e**(-a*r**2) (inverse of the transform (pi/a)**(n/2) e**(-kappa**2/(4*a)) of e**(-a*r**2), divided by (pi/a)**(n/2))` |
| 1076 | `8eed947d` | `Row` | `e**(-t*\|k\|**2) (t > 0, heat semigroup)` | `(4*pi*t)**(-n/2) * e**(-r**2/(4*t)) (heat kernel)` |
| 1077 | `29ee94e4` | `Row` | `e**(-t*\|k\|) (t > 0, Poisson semigroup)` | `Gamma((n + 1)/2)/pi**((n + 1)/2) * t/(r**2 + t**2)**((n + 1)/2) (Poisson kernel of the half space)` |
| 1078 | `544ff4c3` | `Row` | `e**(-t*\|k\|**alpha) (0 < alpha <= 2)` | `density of the rotationally symmetric alpha-stable law in R**n (heat kernel of (-Laplacian)**(alpha/2)); positive, with tails ~ t*r**(-n-alpha) for alpha < 2` |
| 1079 | `c7affa3b` | `Row` | `(1 + \|k\|**2)**(-alpha/2) (alpha > 0)` | `Bessel kernel G_alpha(x) = (1/Gamma(alpha/2)) integral(0..inf) s**(alpha/2 - 1) e**(-s) (4*pi*s)**(-n/2) e**(-r**2/(4*s)) ds, positive and integrable with integral 1` |
| 1080 | `c08c22a7` | `Row` | `1/(\|k\|**2 + m**2) in R**3` | `e**(-m*r)/(4*pi*r) (Yukawa)` |
| 1081 | `bf8c2114` | `Row` | `1/(\|k\|**2 + m**2) in R**2` | `K_0(m*r)/(2*pi)` |
| 1082 | `c28c25cd` | `Row` | `1/(\|k\|**2 + m**2) in R**1` | `e**(-m*\|x\|)/(2*m)` |
| 1083 | `b0374464` | `Row` | `1/\|k\|**2 in R**3` | `1/(4*pi*r) (Newtonian kernel)` |
| 1084 | `38f2043c` | `Row` | `1/\|k\|**2 in R**n (n >= 3)` | `Gamma(n/2 - 1)/(4*pi**(n/2)) * r**(2 - n) = r**(2 - n)/((n - 2)*omega_(n-1)), omega_(n-1) = 2*pi**(n/2)/Gamma(n/2)` |
| 1085 | `9734eac7` | `Row` | `1/\|k\|**alpha (0 < alpha < n)` | `Gamma((n - alpha)/2)/(pi**(n/2) * 2**alpha * Gamma(alpha/2)) * r**(alpha - n) (Riesz potential kernel)` |
| 1086 | `defa77e4` | `Row` | `\|k\|**alpha (alpha > -n, alpha not an even nonnegative integer)` | `2**alpha * Gamma((n + alpha)/2)/(pi**(n/2) * Gamma(-alpha/2)) * r**(-n - alpha) (finite part)` |
| 1087 | `a81abbc1` | `Row` | `1/(\|k\|**2 - m**2 - i*0) in R**3` | `e**(i*m*r)/(4*pi*r) (outgoing Helmholtz Green function)` |
| 1088 | `a71aba2e` | `Row` | `1/(\|k\|**2 - m**2 - i*0) in R**2` | `(i/4) * H_0**(1)(m*r)` |
| 1089 | `a61ab89b` | `Row` | `1/(\|k\|**2 - m**2 - i*0) in R**1` | `i*e**(i*m*\|x\|)/(2*m)` |
| 1090 | `699f1cac` | `Row` | `e**(-i*t*\|k\|**2) in R**n (free Schrodinger)` | `(4*pi*i*t)**(-n/2) * e**(i*r**2/(4*t)) (principal branch of the root, distributional)` |
| 1091 | `1b8c348e` | `Row` | `sin(c*t*\|k\|)/(c*\|k\|) in R**3` | `delta(r - c*t)/(4*pi*c**2*t) (Kirchhoff kernel: sharp spherical wavefront, Huygens principle); the kernel cos(c*t*\|k\|) inverts to its time derivative d/dt [delta(r - c*t)/(4*pi*c**2*t)]` |
| 1092 | `1c8c3621` | `Row` | `sin(c*t*\|k\|)/(c*\|k\|) in R**2` | `1/(2*pi*c*sqrt(c**2*t**2 - r**2)) for r < c*t, 0 for r > c*t (Poisson, no sharp Huygens)` |
| 1093 | `2b4d041d` | `Row` | `(2*pi*R/kappa)**(n/2) * J_(n/2)(R*kappa) (transform of the ball indicator)` | `1 for r < R, 0 for r > R (the inverse integral converges conditionally; spherical partial sums can diverge for n >= 2, Fefferman)` |
| 1094 | `0820c189` | `Row` | `sigma_hat(k) = (2*pi)**(n/2) * J_(n/2 - 1)(kappa)/kappa**(n/2 - 1) (transform of the unit-sphere surface measure sigma)` | `sigma(x) = surface measure of the unit sphere S**(n-1) (singular measure; the inverse integral converges only in the sense of distributions)` |
| 1095 | `fec8e222` | `Row` | `e**(-kappa) in R**n` | `Poisson kernel c_n/(1 + r**2)**((n + 1)/2), c_n = Gamma((n + 1)/2)/pi**((n + 1)/2)` |
| 1096 | `b6f48825` | `Row` | `polynomial times Gaussian P_l(k) e**(-a*kappa**2) (P_l harmonic homogeneous of degree l)` | `i**l * (4*pi*a)**(-n/2) * (1/(2*a))**l * P_l(x) * e**(-r**2/(4*a))` |
| 1097 | `f5db9bed` | `Row` | `radial F(kappa) (Hankel inversion, n = 3)` | `f(r) = (1/(2*pi**2*r)) * integral(0..inf) F(kappa) * kappa * sin(kappa*r) dkappa` |
| 1098 | `c9dd9540` | `Row` | `radial F(kappa) (Hankel inversion, n = 2)` | `f(r) = (1/(2*pi)) * integral(0..inf) F(kappa) * J_0(kappa*r) * kappa dkappa` |
| 1099 | `69d6425b` | `Row` | `radial F(kappa) (Hankel inversion, n = 1)` | `f(x) = (1/pi) * integral(0..inf) F(kappa) cos(kappa*x) dkappa` |
| 1100 | `d36a01ea` | `Row` | `polar-coordinate inversion in R**2` | `f(r, theta) = (1/(2*pi)) * sum_(m = -inf..inf) i**m e**(i*m*theta) * integral(0..inf) F_m(kappa) J_m(kappa*r) kappa dkappa, where F(kappa, phi) = sum_m F_m(kappa) e**(i*m*phi) (angular Fourier series in the frequency plane)` |
| 1101 | `5ab74349` | `Row` | `Funk-Hecke / spherical harmonic expansion of F(k) in R**3` | `F(k) = sum_(l, m) F_lm(kappa) Y_lm(k_hat) -> f(x) = (1/(2*pi**2)) * sum_(l, m) i**l Y_lm(x_hat) integral(0..inf) F_lm(kappa) j_l(kappa*r) kappa**2 dkappa` |
| 1102 | `244efffe` | `Row` | `partial Fourier inversion (one variable)` | `for F(k_1, ..., k_n) invert only in k_j: g(x_j, k_rest) = (1/(2*pi)) integral F e**(i*k_j*x_j) dk_j (used for Fourier transforms in time of PDE solutions)` |
| 1103 | `5d212fa3` | `Row` | `separable spectra F(k) = prod_j F_j(k_j)` | `f(x) = prod_j f_j(x_j) with f_j = F**(-1)F_j` |
| 1104 | `ed91699e` | `Row` | `anisotropic scaling F(A**T k) (A invertible)` | `f(A**(-1) x)/\|det A\| (affine change of variables)` |
| 1105 | `e5a394ff` | `Row` | `Fourier slice inversion in R**n` | `f(x) = (2*pi)**(-n) integral_(S**(n-1)) integral(0..inf) G(theta, w) e**(i*w*theta.x) w**(n-1) dw d theta with G(theta, w) = F_1{R f(theta, .)}(w): reconstruction from projections` |
| 1106 | `bc2c426a` | `Row` | `inverse transform on the torus T**n` | `f(x) = sum_(k in Z**n) c_k e**(i*k.x); partial sums over cubes converge in L**p (1 < p < inf) and a.e. for L**2 (Fefferman, Carleson-Hunt in each variable), while spherical sums can fail` |
| 1107 | `cf89e735` | `Row` | `inverse transform on a lattice L with dual lattice L*` | `f(x) = (1/vol(R**n/L*)) * sum_(k in L*) c_k e**(i*k.x) for L-periodic f (Fourier series on R**n/L)` |
| 1108 | `19ad2722` | `Row` | `inverse transform on the sphere S**(n-1)` | `f = sum_l sum_m f_lm Y_lm with Gegenbauer addition theorem: projection onto degree-l harmonics Z_l f(x) = (dim H_l/\|S**(n-1)\|) integral f(y) C_l^((n-2)/2)(x.y)/C_l^((n-2)/2)(1) dy` |


### Part P07 — FALLBACK AND APPROXIMATION METHODS: INVERSE FOURIER  (leaves 1109..1289)


#### P07.C01 Inverse Fallback Diagnosis - Choosing a Method When No Inverse Row Applies  (leaves 1109..1116, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1109 | `0ade2968` | `Rule` | `Inverse diagnosis step 1 reduction first` | `f(x) = (1/(2*pi)) integral F(w) e**(i*w*x) dw; try the table of inverse pairs, partial fractions of rational F (residues in the upper half-plane for x>0 and lower for x<0 by Jordan's lemma), shift/scale/modulation rules, convolution theorem, and the Laplace-line identity F(w) = L(i*w) before any numerics; fall back only when F is not a finite combination of known rows.` |
| 1110 | `42f6e274` | `Rule` | `Inverse diagnosis step 2 what is known about F` | `closed form (quadrature of the inverse integral), samples on a regular grid (inverse FFT with correct phase), samples on an irregular grid (NUFFT inverse, CG), magnitude only (phase retrieval), noisy or attenuated (regularized inverse), only a finite number of Fourier coefficients (partial-sum acceleration, reprojection), only moments or a characteristic function (Gil-Pelaez, COS, Abate-Whitt).` |
| 1111 | `1bd4e60a` | `Rule` | `Inverse diagnosis step 3 well-posedness test` | `the inverse transform is unitary and perfectly conditioned on L2 but inversion of a sampled, truncated or attenuated F is ill posed: the condition number of the missing-band or blurred problem is 1/min\|H(w)\| over the band used; compute it (or the singular values of the sampling operator) before choosing a regularizer.` |
| 1112 | `8e198644` | `Rule` | `Inverse diagnosis step 4 decay of F tells the smoothness of f` | `F in L1 gives continuous f, F ~ 1/w gives a jump in f, F ~ exp(-s*\|w\|) gives f analytic in a strip of width s, compact F gives entire f of exponential type; the decay of the tail determines the truncation level Wc in the inverse integral and the sampling interval needed to avoid aliasing in x.` |
| 1113 | `245f10db` | `Rule` | `Inverse diagnosis step 5 asymptotic regime` | `large x behavior of f is controlled by the singularities of F (poles, branch points, algebraic singularities; Darboux/Lighthill transfer) and small x by the large-w behavior of F; use the singularity of F nearest the real axis for the asymptotic tail and the quadrature for the middle range.` |
| 1114 | `f07d9a75` | `Rule` | `Inverse diagnosis step 6 conditioning of the data` | `if the spectrum is measured with relative error delta, the recovered f has errors amplified by up to 1/min\|H\| on the band; the achievable accuracy is bounded below by delta*max(1/\|H\|) unless a prior on f (positivity, support, sparsity, smoothness) is imposed.` |
| 1115 | `a47c0784` | `Rule` | `Inverse fallback accuracy ladder` | `closed-form residues > Poisson-corrected inverse FFT on analytic F > Filon-Levin-steepest descent on the oscillatory inverse integral > regularized iterative inversion with a prior > phase retrieval heuristics; every step down loses a guarantee, so state the prior used with the result.` |
| 1116 | `a656bbc9` | `Rule` | `Inverse round-trip test set` | `(a) forward-transform the recovered f and compare with the data in the weighted norm, (b) residual whiteness, (c) Parseval ratio, (d) stability under 1 percent data perturbation, (e) positivity and support constraints satisfied, (f) agreement of two independent algorithms.` |


#### P07.C02 Numerical Inversion of Sampled Spectra (Inverse FFT, Phase, Interpolation)  (leaves 1117..1130, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1117 | `e3314cb5` | `Rule` | `Inverse FFT frequency grid` | `for F sampled at w_k = w_0 + k*dw (k=0..N-1) the inverse sum f(x_j) = (dw/(2*pi)) sum_k F(w_k)*e**(i*w_k*x_j) with x_j = j*dx and dx*dw = 2*pi/N uses one inverse FFT after the phase factor e**(i*w_0*x_j); wrong arrangement of negative frequencies (fftshift mismatch) multiplies f by (-1)**j and is the most common error; the window in x has length 2*pi/dw.` |
| 1118 | `75025f14` | `Rule` | `Inverse FFT periodization law` | `sampling F with spacing dw forces f to be periodic with period 2*pi/dw so the computed f equals the periodic sum sum_m f(x + 2*pi*m/dw); the time aliasing error is the tail of f beyond half the period; choose dw so that \|f(x)\| < tol for \|x\| >= pi/dw (e.g. for a pulse of width a, dw < pi/(10*a)).` |
| 1119 | `182e72ae` | `Rule` | `Inverse FFT truncation law` | `cutting F at \|w\| <= Wc (rectangular) convolves f with sin(Wc*x)/(pi*x), producing Gibbs ripple of 9 percent of any jump in f and error O(F(Wc)/Wc) for smooth tails; replace the cut by a smooth taper of F (Hann, Kaiser, exponential filter) to trade ripple for resolution (width of the main lobe 4*pi/Wc for the rectangular, twice for Hann).` |
| 1120 | `5435e86c` | `Rule` | `Phase conventions for the inverse: the sign of the exponent, the 1/(2*pi) versus 1/sqrt(2*pi) factor and the origin of x must match the forward convention; a mismatch yields a reflected (x` | `-x) or complex-conjugated output; test with the inverse of a known pair (Gaussian: F = sqrt(2*pi)*exp(-w**2/2) gives f = exp(-x**2/2)).` |
| 1121 | `a34fdf73` | `Rule` | `Hermitian completion for real f` | `when only w >= 0 samples are given and f is real, set F(-w) = conj(F(w)), and fix the Nyquist and zero bins to be real; omitting the Nyquist bin treatment leaves an imaginary residual of order the Nyquist amplitude and the output has a spurious imaginary part.` |
| 1122 | `8d13e21b` | `Rule` | `Interpolation of f by zero-padding the spectrum` | `padding F with zeros to M > N bins before the inverse FFT gives the band-limited (Dirichlet or sinc) interpolation of f on a grid M/N times finer; exact for f periodic and band limited with the Nyquist bin split half-and-half between +-N/2; for non-band-limited f the interpolant shows Gibbs ringing near jumps (use a tapered spectrum).` |
| 1123 | `d11b7c25` | `Rule` | `Even-odd and cosine inverse for symmetric data` | `if F is real and even then f is real and even and the DCT-I is the exact discrete inverse with N log N cost and half the storage; the DCT-II/III pair is its midpoint-sampled variant that avoids the spurious end jump of periodic extension.` |
| 1124 | `8d068024` | `Rule` | `Spectral accuracy of the inverse trapezoid` | `for F analytic in the strip \|Im w\| < s the sum with step dw has error exp(-2*pi*s/dx) in the sense of the Poisson formula applied in the opposite direction; this is why smooth spectra need few samples; discontinuity of F or its derivatives at w=Wc slows it to O(dw**(k+1)).` |
| 1125 | `dab5303b` | `Rule` | `Inverse FFT with zoom (chirp-z) to evaluate f on a short x-interval at high density` | `x_j = x_0 + j*dx with dx unrelated to 2*pi/(N*dw) uses Bluestein's algorithm (3 FFTs of length >= N+J-1) and costs O((N+J) log(N+J)); applicable when the region of interest is much shorter than the periodic window.` |
| 1126 | `57cf8520` | `Rule` | `Oversampling and apodization on the inverse side` | `the tapering function in w must be accompanied by the deapodization (division by its x-domain transform) if the amplitude of f must be preserved (as in gridding); the taper's x-domain transform is the spread kernel and the deapodization correction is the reciprocal of that, which diverges at the edge of the field of view, so image edges lose reliability.` |
| 1127 | `d70520df` | `Rule` | `Large dynamic range inversion` | `high dynamic range in f requires low sidelobe tapers of F (Blackman-Harris -92 dB, Kaiser beta 9 or more) and zero padding by at least 2; the leakage floor of the inverse then sits at about 1e-5 of the peak; compare the tapered result with a different taper to confirm the faint features.` |
| 1128 | `5ef6ed23` | `Rule` | `Inverse FFT of a spectrum with a pole near the real axis` | `slowly decaying f (poles of F at distance s from the axis give e**(-s*\|x\|)) needs window 2*pi/dw >> 1/s; the periodized tail adds sum_m e**(-s*\|x+m*P\|), a geometric series; correct analytically by subtracting the pole part, whose inverse is known, and inverting the smooth remainder.` |
| 1129 | `17f5e0cb` | `Rule` | `Inverse transform of a causal spectrum (analytic in a half-plane)` | `f(x) = 0 for x<0 is a diagnostic; its violation in the inverse FFT measures leakage and aliasing (energy at x<0 above tol signals insufficient padding or an inaccurate F); the Kramers-Kronig relations between Re F and Im F give a consistency check and a repair tool.` |
| 1130 | `5f4d3472` | `Rule` | `Inverse of a spectrum known on a band only` | `set the unmeasured part to zero (minimum norm, equals the band-limited estimate with sinc ringing), or extrapolate by prior-driven methods (Papoulis-Gerchberg, below); the ringing width 2*pi/(band width) is the intrinsic resolution and cannot be beaten by padding.` |


#### P07.C03 Oscillatory Integral Inversion and Contour Methods  (leaves 1131..1145, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1131 | `62f3ffb0` | `Rule` | `Inverse integral by Filon-type panels` | `for F known in closed form but not elementary, f(x) = (1/(2*pi)) sum_panels integral F(w)*e**(i*w*x) dw with F interpolated by polynomials (Chebyshev) per panel and the exact moments of e**(i*w*x); for fixed x the cost is O(n) per panel and accuracy independent of x (see Filon methods in the FOURIER part); recompute moments for every x, reuse the interpolation.` |
| 1132 | `3acbcfb7` | `Rule` | `Inverse integral by Levin and Olver for non-polynomial oscillators` | `for the phase e**(i*w*x + i*g(w)) with g smooth use the Levin collocation on w; stationary points of the phase x + g'(w) = 0 give the dominant contribution sqrt(2*pi/\|g''\|); a failure near the coalescence of stationary points (caustics) requires the Airy uniform expansion.` |
| 1133 | `3c2e296f` | `Rule` | `Steepest descent inversion (Bromwich-style deformation)` | `f(x) = (1/(2*pi)) integral F(w)e**(i*w*x) dw with F analytic in a strip; deform the line into the upper half-plane for x>0 to the path where Im(w*x) is large so the integrand decays exponentially; the contour passes poles (residues added) and branch cuts (cut integrals added); numerical cost O(1) points per path via Gauss-Laguerre and error decreasing with x.` |
| 1134 | `36acdd39` | `Rule` | `Branch-cut inversion` | `for F(w) with a branch point at w=i*a the cut is taken along the imaginary axis from i*a to i*inf; f(x) = residues + (1/(2*pi*i)) integral(a..inf) [F(i*t+0) - F(i*t-0)] e**(-t*x)*i dt, evaluated by Gauss-Laguerre in t; example: F(w)=(w**2+a**2)**(-1/2) has f(x) = (1/pi)*K_0(a*\|x\|); check by the closed form.` |
| 1135 | `f22632b8` | `Rule` | `Talbot-type contour for the inverse of the Laplace-line representation` | `for f supported on x>0 with F(w) = L(i*w) the optimal Talbot contour s(theta) = sigma + mu*theta*(cot(theta)+i*nu) with N nodes achieves error about 10**(-0.6*N) at x of order 1 (Weideman and Trefethen); cost N evaluations of F; fails for f oscillatory with frequency above N/x or F with singularities on the positive imaginary side (deform contour accordingly).` |
| 1136 | `29954094` | `Rule` | `Weeks method and Laguerre expansion for the inverse` | `expand f(x)*e**(-sigma*x) in Laguerre functions with coefficients obtained by FFT of F on a circle in the mapped s-plane; geometric convergence for analytic F with exponent set by the nearest singularity; cost O(N log N); parameters sigma and b tuned by the observed coefficient decay (Weideman 1999); fails when F has singularities of different types near the circle.` |
| 1137 | `cb998386` | `Rule` | `de Hoog-Knight-Stokes algorithm` | `trapezoid on a vertical Bromwich line with epsilon-algorithm accelerated continued-fraction (quotient-difference) summation of the Fourier series of the discretization; accuracy 1e-8 to 1e-12 for smooth f at moderate x with 2*M+1 evaluations of F where M is 20 to 40; the discretization error e**(-2*a*T) term (a shift to the right of all singularities, T the half period) is controlled by choosing a*T about 5 to 6.` |
| 1138 | `b25e51d9` | `Rule` | `Gaver-Stehfest with precision law` | `f(x) ~ (ln 2/x) sum_(k=1..N) V_k*F(k*ln 2/x) (real-axis samples, N even) has an error that is geometric but needs working precision of about 1.1*N digits since V_k grows like 10**(0.8*N); for N=14 double precision gives 5 to 6 digits, for N=30 use 40-digit arithmetic; fails for oscillatory f and for discontinuous f (rate becomes algebraic).` |
| 1139 | `f3b99377` | `Rule` | `Abate-Whitt Euler algorithm` | `trapezoid Bromwich with Euler summation of the alternating series; the number of terms is about 1.7*M + 1 evaluations with M=11 to 15 giving 7 to 10 digits for smooth f; parameter A=18.4 gives discretization error about e**(-A) = 1e-8; fails if f has singularities on the real axis within the shift; Euler summation is spoiled by non-alternating tails.` |
| 1140 | `9935e3e7` | `Rule` | `Abate-Whitt Gaver-Wynn-Rho` | `real-axis sampling combined with the Wynn rho algorithm acting on the Gaver functionals; error behaves as geometric in the number of terms with working precision needed about 2.1 digits per term; useful when F is available only for real arguments; fails when f oscillates.` |
| 1141 | `84c1884f` | `Rule` | `Fourier-series (Dubner-Abate, Crump) method for inversion of the Bromwich line` | `f(x) ~ (e**(a*x)/T)*[F(a)/2 + sum_(k=1..N) Re(F(a+i*k*pi/T)*e**(i*k*pi*x/T))] with the epsilon algorithm for the partial sums; the aliasing error is e**(-2*a*T) times f(2*T+x), so choose a*T about 5 to 6 and 2*T about 2 times the largest x of interest; failure for x near 2*T (aliasing blow-up).` |
| 1142 | `3ed3d2e7` | `Rule` | `Pole-and-residue inversion of rational F` | `f(x) = sum residues of F(w)e**(i*w*x) in the half-plane selected by the sign of x; compute poles by eigenvalues of a companion or by the Aberth iteration; cluster of near-multiple poles gives ill-conditioned partial fractions (use the Jordan-block or the matrix function approach: f(x) = c^T exp(i*x*A) b for a state-space realization (A,b,c) of F(w) = c^T (w*I-A)**(-1) b computed by the scaling-and-squaring Pade or a Krylov method).` |
| 1143 | `c68e4c83` | `Rule` | `State-space (Pade) realization for the inverse: represent F(w) as a rational function of type [m/n] by AAA or vector fitting and realize it by a state-space model, then f(x) = c^T e**(i*x*A) b evaluated in O(n**3) once and O(n**2) per point via diagonalization or Krylov exponential; approximation error equals the rational approximation error in the weighted L1 norm of F; poles must be stable (in the correct half plane) to keep f(x) decaying for x` | `inf.` |
| 1144 | `032fc8ae` | `Rule` | `Asymptotic inverse for large x by singularity transfer (Darboux, Flajolet-Odlyzko style)` | `a singularity of F at w0 = i*a of type (w-w0)**beta gives f(x) ~ C*x**(-beta-1)*e**(-a*x) with C = Gamma(beta+1)/(2*pi) times a unit-modulus phase factor depending on the side and the sign convention; use as a tail correction beyond the quadrature range; the series in descending powers of x has error O(x**(-beta-2)) relative; validated against the closed form of the Bessel K_0 example.` |
| 1145 | `85fbbbe4` | `Rule` | `Inverse transform via Mellin-Barnes` | `if F is a Meijer G function then f is a Meijer G function with inverted argument; the numerical evaluation uses the residue series (convergent for p<q) or Mellin-Barnes quadrature on a vertical line; analytic continuation across the sector boundary \|arg z\| = (m+n-(p+q)/2)*pi switches the representation; applied to inverse transforms of Bessel and hypergeometric spectra.` |


#### P07.C04 Deconvolution and Regularized Inverse Problems  (leaves 1146..1159, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1146 | `c2ecb7ac` | `Rule` | `Fourier deconvolution inverse filter` | `given y = h*x + n, X_hat = Y/H diverges where H is small and amplifies noise by 1/\|H\|; admissible only if min\|H\| over the band is well above the noise-to-signal ratio; first diagnostic: plot \|H\| and the noise floor of \|Y\| and mark the frequency where they cross, the cutoff beyond which a regularized inverse is needed.` |
| 1147 | `a9225334` | `Rule` | `Wiener deconvolution` | `X_hat = conj(H)*S_x/(\|H\|**2*S_x + S_n)*Y minimises mean squared error for known power spectral densities; for white noise and the prior spectrum S_x(w) the effective regularization is lambda(w) = S_n/S_x(w), strong at high frequencies where S_x is small; cost O(N log N); estimate S_x from the data by iteration (iterative Wiener, expectation-maximization), failing if S_x is mis-modelled at the resonances of H.` |
| 1148 | `9cc9a857` | `Rule` | `Tikhonov regularization (zero order, derivative order p)` | `X_hat = conj(H)*Y/(\|H\|**2 + lambda*\|w\|**(2*p)); the error splits into bias the factor lambda*\|w\|**(2p)/(\|H\|**2+lambda*\|w\|**(2p)) applied to X and a noise term, optimum lambda at balance; for source condition x = (H*H)**nu z the best rate is O(delta**(2*nu/(2*nu+1))) with nu <= 1 (saturation); choose lambda by discrepancy principle, L-curve (corner), GCV or Morozov; error estimate relative about delta**(2/3) for nu=1.` |
| 1149 | `0df79037` | `Rule` | `Truncated SVD in Fourier space (TSVD)` | `keep frequencies with \|H(w)\| >= tau and set others to zero; for convolution H diagonalizes the problem, so this is a band-limiting; bias equals the energy of x beyond the band, noise gain max over kept band 1/tau; choose tau by discrepancy or by the known noise-to-signal level; produces ringing of width 2*pi/Wc as the band edge is sharp (use smooth taper).` |
| 1150 | `7b703484` | `Rule` | `Landweber iteration` | `x_(k+1) = x_k + tau*A**H*(y - A*x_k) with 0 < tau < 2/\|A\|**2; in Fourier space the k-th iterate has filter 1-(1-tau*\|H\|**2)**k so early stopping regularizes; convergence rate for the iteration count k about 1/(tau*lambda_eff); slow (hundreds to thousands of iterations) but cost per iteration 2 FFTs; semi-convergence: the error first decreases then increases, stop by the discrepancy principle.` |
| 1151 | `5a24aa3e` | `Rule` | `Conjugate gradient (CGLS) for the inverse problem` | `Krylov method on the normal equations; converges in about sqrt(kappa) iterations, with iteration number as regularization parameter; superior to Landweber (a quadratic reduction of the iteration count compared with Landweber); stopping by the discrepancy principle; failure: loss of orthogonality only for hundreds of iterations (rarely relevant), non-symmetric preconditioning for H with zeros.` |
| 1152 | `5239f78c` | `Rule` | `Van Cittert and Jansson iteration (nonlinear constrained)` | `x_(k+1) = x_k + r(x_k)*(y - h*x_k) with the relaxation function r(x) = 1 - 2*\|x - 1/2\|/b enforcing 0 <= x <= 1; useful for spectroscopy; converges only if \|1 - H(w)\| < 1 for all w, i.e. H has positive real part; fails for band-limited H with zeros.` |
| 1153 | `c5894b93` | `Rule` | `Richardson-Lucy iteration` | `for Poisson noise, positivity: x_(k+1) = x_k * (h~ * (y/(h*x_k))) with h~ the adjoint kernel (flipped); preserves positivity and total flux; each iteration costs 2 FFT convolutions; it is the EM algorithm for the Poisson maximum likelihood, and the iterate amplifies noise as k increases (stop early or add total variation or Good roughness penalty); monotone increase of the likelihood.` |
| 1154 | `06c16307` | `Rule` | `Total variation deconvolution (Rudin-Osher-Fatemi) and ADMM` | `minimize 1/2*\|h*x - y\|**2 + lambda*TV(x) solved by ADMM or Chambolle-Pock primal-dual with FFT diagonalization of the data term; convergence O(1/k) ergodic (O(1/k**2) with acceleration for strongly convex part); suits piecewise constant f; produces staircasing on ramps (use TGV for piecewise affine).` |
| 1155 | `335208e3` | `Rule` | `Sparsity prior (l1) deconvolution` | `minimize 1/2*\|F_s x - y\|**2 + lambda*\|x\|_1 by FISTA with convergence rate O(1/k**2) in objective; the recovery guarantee for spikes needs a minimum separation about 2/(band length) (Candes-Fernandez-Granda) and a sampling condition; basis mismatch for off-grid spikes gives spurious neighboring atoms.` |
| 1156 | `fa2d2940` | `Rule` | `Blind deconvolution with Fourier phase constraints` | `when h is unknown, alternate between estimating x and h under positivity and support (APEX, NAS-RIF, maximum likelihood EM); non-uniqueness: scaling and shift ambiguities plus the one-dimensional case allows many solutions; require priors (sparsity, smoothness, parametric h) to remove them; failure: converges to the trivial delta-kernel solution without a constraint.` |
| 1157 | `3e35a1dc` | `Rule` | `Discrepancy principle and L-curve rules` | `choose lambda such that \|A x_lambda - y\| = tau_d*delta*sqrt(N) with tau_d = 1.1 to 1.5 (Morozov); the L-curve corner (maximum curvature of log residual versus log solution norm) can fail when the solution is too smooth (corner is not defined) or when noise is correlated; GCV minimizes sum \|y - A x_lambda\|**2/(N - trace(influence))**2 but may select lambda too small (undersmoothing) with probability about 5 to 10 percent for small N.` |
| 1158 | `3b52f713` | `Rule` | `Regularized inverse of the Fourier transform of a finite window (Fourier extension view)` | `to recover f on [-1,1] from its first N Fourier coefficients on [-T,T] with T>1, use the truncated SVD of the extension frame matrix; the achieved accuracy has plateau eps and rate exp(-c*N) with c = log(rho(T)) where rho(T) = T + sqrt(T**2-1) for analytic f in a suitable region; the stable approximation exists though the frame is not a basis (Adcock-Huybrechs).` |
| 1159 | `83c16d38` | `Rule` | `Inverse problems with a known support` | `for f supported in [-L,L] the Fourier transform F(w) is entire of exponential type, and the problem of continuing F beyond the measured band is severely ill posed (super-resolution factor SRF = Wc'/Wc gives noise amplification of order exp(c*SRF*Wc*L)); no regularizer defeats this beyond a modest SRF of 1.5 to 2 at practical SNR (Bertero-Boccacci).` |


#### P07.C05 Phase Retrieval (Magnitude-Only Fourier Data)  (leaves 1160..1173, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1160 | `ba24d4a8` | `Rule` | `Phase retrieval problem statement` | `find x from \|X(w)\| = \|F x\| with prior support S and (or) positivity; uniqueness holds up to global phase, translation and reflection (conjugate-flip) for d>=2 and generic finite support (Bruck-Sodin, Hayes) but fails in 1D (many solutions from factorization of the autocorrelation polynomial z-roots flipping, up to 2**(n-1) solutions for n coefficients).` |
| 1161 | `06ab8b2b` | `Rule` | `Gerchberg-Saxton algorithm` | `alternate projection between the Fourier magnitude constraint and the object-domain constraint (support/positivity or known magnitude): g_(k+1) = P_obj F**(-1) P_mag F g_k; error reduction property: the error decreases monotonically, cost 2 FFTs per iteration, convergence to a local minimum or a stagnation (twin image, stripes); spot check on a small real positive vector with known magnitude gives Fourier-magnitude residual at 1e-14 immediately, while the object itself is recovered only up to the ambiguities of the problem (residual alone is not proof).` |
| 1162 | `3448dcb8` | `Rule` | `Error reduction versus hybrid input-output (Fienup HIO)` | `HIO updates x_(k+1) = P_obj(x') on the constraint set and x_k - beta*x' outside it, with beta between 0.5 and 1.0 (0.9 typical); escapes the local minima of error reduction at the price of non-monotone error; typical use: 20 to 50 HIO steps followed by 5 to 10 error-reduction steps; stagnation stripes and twin-image trivial ambiguity flagged by the Fourier error plateau above noise.` |
| 1163 | `5d2ae830` | `Rule` | `Relaxed averaged alternating reflections (RAAR, Luke) and difference map (Elser)` | `x_(k+1) = (beta/2*(R_S R_M + I) + (1-beta)*P_M) x_k with beta about 0.8 to 0.95; fixed points correspond to solutions and the iteration is more robust than HIO in the presence of noise and inconsistent data; cost 2 FFTs per iteration; convergence is local with no global guarantee for the nonconvex problem.` |
| 1164 | `7f49ce89` | `Rule` | `Oversampling requirement` | `the autocorrelation of a support of size n in d dimensions has size 2n-1 per dimension so the Fourier data must be sampled at least twice per dimension (oversampling ratio 2**d in total) for uniqueness (Miao-Sayre oversampling); for ratios under 2**d iteration stagnates; practical oversampling 3 to 4 per dimension in x-ray coherent diffractive imaging.` |
| 1165 | `cc400783` | `Rule` | `Shrink-wrap support update` | `start with a loose support, repeatedly blur the current estimate with a Gaussian (sigma shrinking from 3 to 1.5 pixels) and threshold at 10 to 20 percent of the maximum to update S; converges for isolated objects; failure: shrinks into a part of the object or yields twin-image stagnation; diagnostics: support area stability and R-factor of the Fourier magnitude.` |
| 1166 | `e343afe4` | `Rule` | `PhaseLift (Candes-Strohmer-Voroninski)` | `lift to X = x x^H and solve the convex problem min trace(X) s.t. \|a_j^H x\|**2 = b_j, X>=0 (semidefinite relaxation); exact recovery with high probability for m about C*n Gaussian random measurements (m = O(n)), cost O(n**3) per interior step so it is limited to n of a few hundred; for structured (Fourier with masks) measurements use coded diffraction patterns with 4 to 6 masks.` |
| 1167 | `62335c4c` | `Rule` | `Wirtinger flow (Candes-Li-Soltanolkotabi)` | `minimize f(z) = (1/(2m)) sum (\|a_j^H z\|**2 - b_j)**2 by spectral initialization (leading eigenvector of sum b_j a_j a_j^H, scaled) followed by gradient steps with step mu about 0.2/\|z0\|**2 (or backtracking); linear convergence at rate about 1 - c/n for m of order n*log n Gaussian measurements; cost O(m*n) (two matrix-vector products) per step; failure: heavy-tailed or structured designs need truncated Wirtinger flow, Gauss-Newton or reshaped variants.` |
| 1168 | `3b68b998` | `Rule` | `Truncated Wirtinger flow and amplitude flow` | `discard gradient terms with large residual relative to the median (truncation threshold about 3 to 5 times the mean), or minimize the amplitude loss (sum (\|a_j^H z\| - sqrt(b_j))**2) whose gradient is better conditioned; gives sample complexity m about 4*n to 5*n and about 100 iterations at 1e-6 relative accuracy; the amplitude flow is more robust to noise but its initialization needs orthogonality-promoting selection.` |
| 1169 | `d96310eb` | `Rule` | `Alternating minimization with fresh samples (Netrapalli-Jain-Sanghavi)` | `for generic measurement matrices alternate between phase estimation and least squares; convergence rate geometric, requires resampling for theory, in practice reuse works; each iteration costs a least-squares solve (CG, O(m*n)).` |
| 1170 | `1606891a` | `Rule` | `Holographic and reference-based phase retrieval` | `if the reference is placed far enough from the object (separation at least the object size) the cross term in the autocorrelation is separable and the object follows from one inverse FFT of the Fourier magnitude squared (linear solution, no iteration), at the price of a lower effective oversampling; Fourier holography has resolution limited by the reference size; HERALDO generalizes to extended references with derivative operators.` |
| 1171 | `ef41125d` | `Rule` | `Ptychography (ePIE and Wirtinger variants)` | `measure overlapping Fourier magnitudes of the probe-times-object illumination at shifts r_j; uniqueness holds with at least 60 to 70 percent overlap; the extended PIE update O_new = O + alpha*conj(P)/max(\|P\|**2)*(psi_corrected - psi); convergence typically in 50 to 200 epochs; failure: probe-object ambiguity and periodic raster grid artifacts (use randomized scan positions).` |
| 1172 | `8daa9249` | `Rule` | `Phase retrieval failure modes and diagnostics` | `stagnation (flat Fourier error above noise), twin image (conjugate-flip competitor with equal Fourier magnitude), trivial ambiguities (global phase, shift), support mismatch (too tight support gives error floor), noise-limited residual about the noise level (Poisson noise gives variance proportional to \|X\|**2 so use the Poisson-likelihood amplitude weights); run 20 random starts and cluster the results; declare success when all agree up to ambiguities and the residual is at the noise level.` |
| 1173 | `9c699a98` | `Rule` | `Hilbert-phase relations as a constraint` | `if f is causal or minimum phase, the log-magnitude and the phase of F are a Hilbert pair, so the phase is uniquely recoverable from the magnitude by the cepstral method: phase = -H[ln\|F\|] (folded cepstrum, cost O(N log N)); fails for non-minimum-phase signals (zeros outside the unit disk) where the cepstral phase is the minimum phase equivalent with the same magnitude.` |


#### P07.C06 Missing, Band-Limited and Irregular Sample Reconstruction  (leaves 1174..1186, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1174 | `45901e81` | `Rule` | `Papoulis-Gerchberg algorithm` | `extrapolate a band-limited signal from a finite segment by alternating projections (replace known samples by data, band-limit in the Fourier domain); converges in the L2 norm for any band-limited f, rate geometric only when the fraction of unknown samples is small and the problem is regularized: the condition number is of order exp(c*N_unknown*bandwidth fraction) so noise limits the number of extra samples to a small multiple; accelerate by conjugate gradient (Papoulis-Gerchberg-Cadzow) or Chebyshev acceleration.` |
| 1175 | `42ae021f` | `Rule` | `Beurling-Malliavin and Landau density conditions` | `a set of sampling points Lambda is a set of uniqueness / sampling for PW_pi iff its lower Beurling density D-(Lambda) > 1 (necessary, Landau), and the Beurling-Malliavin theorem gives the radius of completeness of the exponentials e**(i*lambda*x); in practice Lambda with maximum gap delta < 1 (unit-bandwidth) gives a stable reconstruction with bounded frame ratio; the lower the density above 1, the larger the condition number of the frame operator.` |
| 1176 | `d207ccb2` | `Rule` | `Reconstruction from irregular samples (Feichtinger-Groechenig, Voronoi)` | `f = sum_k f(x_k)*e_k with e_k obtained by the iteration f_(n+1) = f_n + P(Q(f - f_n)) where Q is piecewise-constant (Voronoi) interpolation and P the projection onto PW; convergence rate delta*Omega/pi < 1 where delta is the largest gap and Omega the bandwidth; cost O(N log N) per iteration through the NUFFT.` |
| 1177 | `3b9ef6f2` | `Rule` | `Inverse NUFFT` | `solve F_nu c = f for coefficients c (uniform frequency modes) given non-uniform data points via CG on the normal equations F_nu**H W F_nu c = F_nu**H W y with the weight W (Voronoi or Pipe-Menon); each iteration costs one NUFFT of type 1 and one of type 2 (or one Toeplitz FFT pair); iteration count about sqrt(condition number) which grows like (1/(1-delta*Omega/pi))**2 as the maximal gap approaches the Nyquist spacing.` |
| 1178 | `8b901d2f` | `Rule` | `Toeplitz embedding for non-uniform sampling normal equations` | `the Gram matrix T_(jk) = sum_m W_m*e**(i*(j-k)*x_m) is Toeplitz, so T*c is computed by one FFT convolution of size 2N (build T once by a NUFFT type 1); cost per CG step O(N log N) independent of the number of samples M, and the preconditioner by a circulant (Strang, T. Chan) lowers iteration counts to a few dozen when the sampling is quasi-uniform.` |
| 1179 | `28a92020` | `Rule` | `Margolis-Eldar sampling and the weighted frames` | `the optimal reconstruction from irregular samples with weights w_k = (x_(k+1) - x_(k-1))/2 (trapezoid weights) is stable and the operator A**H W A has spectrum within [1-delta*Omega/pi, 1+delta*Omega/pi]**2-like bounds (Voronoi weights); with random jitter of order below 1/4 of the spacing (Kadec 1/4 theorem) exponentials remain a Riesz basis.` |
| 1180 | `22040c62` | `Rule` | `Sinc-regularized reconstruction (Strohmer)` | `for irregular samples use truncated, Gaussian-windowed or raised-cosine sinc kernel with oversampling q; geometric convergence in the number of kernel terms provided the oversampling exceeds 1 and the sample set has gap smaller than 1/q of the Nyquist; failure: gaps larger than the Nyquist limit break the guarantee and give peaks at the gaps.` |
| 1181 | `3baa36e1` | `Rule` | `Missing samples (gaps) in uniformly sampled data: fill by solving the least-squares problem for band-limited f in the unknown samples (equivalent to Papoulis-Gerchberg at the gaps) or by Lomb-Scargle-based or autoregressive (Burg-based) interpolation; for random missing fraction rho the reconstruction error scales like rho/(1-rho) times the noise in the in-band setting and diverges at rho` | `1 - (bandwidth fraction); the spectrum computed from gapped data has the window sidelobes of the sampling mask (use CLEAN).` |
| 1182 | `f5386452` | `Rule` | `Compressed sensing inversion with random Fourier samples` | `recover k-sparse f from m about C*k*log(N/k)-type random Fourier samples by basis pursuit denoising or iterative hard thresholding; the restricted isometry holds for m >= C*k*log**4(N) (rigorous) and in practice m about 2*k to 4*k log(N/k) suffices; failure: basis mismatch and clustered spikes; use debiasing least squares on the support after the l1 stage.` |
| 1183 | `f34b4ad0` | `Rule` | `Variable-density and structured Fourier sampling (MRI)` | `sample low frequencies densely and high frequencies sparsely with probability proportional to \|F(w)\|**p decay so that coherence is reduced; reconstruct by l1-wavelet or TV minimization with NUFFT; acceleration factor 2 to 6 in practice; failure: coherent aliasing from regular undersampling (use random or Poisson-disc patterns) and underestimation of high-frequency detail.` |
| 1184 | `8da5f558` | `Rule` | `Interpolation of missing spectral samples (inpainting in frequency)` | `fill missing bins using the support constraint in time (a compact f has smooth entire F) by the Papoulis-Gerchberg algorithm in the dual domain; gives accurate fill when the missing bins are few compared with the time-bandwidth product 2*L*Wc/pi; condition number exponential in the number of missing consecutive bins beyond that product.` |
| 1185 | `060ba17f` | `Rule` | `Bandlimited extrapolation and the Slepian prolate basis` | `the best estimate of f in L2 from noisy samples on [-T,T] with band [-W,W] expands in prolate spheroidal functions and truncates at the number of eigenvalues with lambda_k > noise-to-signal; the number of useful degrees of freedom is about 2*T*W/pi (Landau-Pollak 2WT + 1), additional super-resolution beyond that gains nothing but amplifies noise.` |
| 1186 | `ce0eb847` | `Rule` | `Irregular samples in frequency with unknown spacing (spectral fitting)` | `fit exponentials sum c_j*exp(i*w_j*x) with estimated w_j (ESPRIT, MUSIC, matrix pencil) when f is known to be a sum of a few complex exponentials; this reverses the data model and is exact in the noise-free limit, whereas the linear inversion in this section works on a grid; failure for model order mismatch.` |


#### P07.C07 Heavy-Tailed, Slowly Decaying and Singular Spectra  (leaves 1187..1199, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1187 | `ebe267ae` | `Rule` | `Slowly decaying spectrum F ~ c/w**p, p>1` | `the inverse integral truncated at Wc has error O(Wc**(1-p)) times oscillation; use a tail correction: add the analytical inverse of the asymptotic part (known inverses of w**(-p) combos: F(w) = 1/(i*w)**p gives f(x) = x**(p-1)/Gamma(p) for x>0 (causal power)), and invert the remainder F - c/(i*w)**p which decays faster.` |
| 1188 | `dfc55b90` | `Rule` | `Asymptotic series in x for the inverse via integration by parts of F (terms e**(i*w_j*x)/(i*x)**(k+1)) where w_j are the discontinuity locations of F and its derivatives` | `f(x) = (1/(2*pi)) sum_(k=0..m-1) sum_j [F**(k)](w_j)*(-1)**k*e**(i*w_j*x)/(i*x)**(k+1) + O(x**(-m-1)); for large x this beats the quadrature; error is determined by the first nonzero jump of F or its derivative at the band edges.` |
| 1189 | `f28b7828` | `Rule` | `Spectra with algebraic or logarithmic singularity at w0` | `F(w) ~ A*(w-w0)_+**a singularities give f(x) ~ A*Gamma(a+1)*e**(i*w0*x)*(i*x)**(-(a+1))/(2*pi) (with the orientation signs adjusted for the left and right sides), so algebraic singularities of F give algebraic tails of f; use as tail correction; log singularities differentiate the gamma factor with respect to a.` |
| 1190 | `a04fa30c` | `Rule` | `Spectrum with a finite jump at the band edge` | `F(w) = G(w)*1[\|w\|<Wc] with G continuous at Wc is inverted as the convolution of g with sin(Wc*x)/(pi*x), whose tail decays like 1/x with oscillation sin(Wc*x); the correction term for the jump is exact: (G(Wc)/(pi*x))*sin(Wc*x)-type, subtract it and invert the continuous remainder to speed convergence from O(1/x) to O(1/x**2) in the aliasing-free window.` |
| 1191 | `86a92a67` | `Rule` | `Euler-Maclaurin and corrected trapezoid for the inverse integral in w` | `for F smooth but cut at \|w\|=Wc the trapezoid in w has error terms (h**2/12)*(g'(Wc)-g'(-Wc)) with g = F*e**(i*w*x); use the Gregory correction or integrate by parts to include the endpoint derivative terms so that the discrete inverse FFT with a sharp cut becomes accurate to O(dw**4) or higher at no extra FFT cost.` |
| 1192 | `5c89f27b` | `Rule` | `Inverse transform of power-law spectra (fractional integrals)` | `f(x) = F**(-1)[ \|w\|**(-s) ] = c_s*\|x\|**(s-1) for 0<s<1 (Riesz potential), c_s = Gamma((1-s)/2)/(2**s*sqrt(pi)*Gamma(s/2)) in the convention (1/(2*pi)) integral; FFT inversion of such spectra requires the singular behaviour at w=0 to be integrated analytically (the integrable singularity gives O(dw**s) error otherwise).` |
| 1193 | `66941e39` | `Rule` | `Mittag-Leffler type spectra and fractional relaxation` | `F(w) = 1/(1+(i*w)**alpha) with 0<alpha<1 has inverse f(x) = x**(alpha-1)*E_(alpha,alpha)(-x**alpha) for x>0 (causal); evaluation by Mittag-Leffler algorithms (Garrappa, Pade-Taylor-asymptotic regions) or by the Talbot contour for the Laplace form; the FFT inverse has slow algebraic tail x**(-alpha-1) and needs tail correction.` |
| 1194 | `9a489bba` | `Rule` | `Inverse of a spectrum containing delta functions (line spectra)` | `F(w) = 2*pi*sum c_k*delta(w-w_k) gives f(x) = sum c_k*e**(i*w_k*x) exactly; in numerical representation the delta is a spike of area 2*pi*c_k that must be placed with the correct sub-bin interpolation; unequal bin placement leaks into the neighbor bins and the output is amplitude modulated unless the sample window contains an integer number of cycles.` |
| 1195 | `dfb8cde8` | `Rule` | `Spectra with exponentially small tail and large dynamic range` | `f is very smooth; the inverse FFT reaches machine precision at N points with N about (Wc*L)/pi, but the accuracy of small features of f is limited by the rounding noise eps*max\|F\|*sqrt(N); to retain relative accuracy at small values of f compute in extended precision or deflate the dominant part (subtract the dominant exponential).` |
| 1196 | `c4b8e9aa` | `Rule` | `Pole-subtraction inversion (rational plus smooth)` | `write F = sum r_k/(w-w_k) + smooth; invert the pole part exactly (r_k*(-i)*e**(i*w_k*x) with the sign of x choosing the half-plane) and the smooth remainder by the inverse FFT with a window; the speed gain is the removal of the e**(-s*\|x\|) tail that otherwise requires the large period; poles from AAA or vector fitting with relative error under 1e-6.` |
| 1197 | `c2b20729` | `Rule` | `Gibbs correction in the inverse partial sums` | `truncated Fourier series at N terms of a piecewise smooth f suffers overshoot of 9 percent of the jump; remedies: sigma factors (Lanczos), Fejer means, Jackson kernels, exponential filter with alpha=36 and p about 8, Gegenbauer reprojection (exponential accuracy given jump positions), Eckhoff polynomial corrections (algebraic gain), or Fourier-Pade rational reconstruction; use the filter order p proportional to the sqrt(N) for near-optimal bias-resolution trade.` |
| 1198 | `68c638e8` | `Rule` | `Partial-sum acceleration for Fourier series` | `Cesaro/Riesz means are O(1/N) for jumps; the Euler transformation or the Levin u transform on the partial sums at a fixed x accelerates alternating series by factors of 10**3 for smooth non-periodic f; the Pade (Fourier-Pade) and Richardson extrapolation in N (for coefficients with known asymptotic expansion c_k ~ sum a_j/k**j) correct the ends and the leading algebraic error to O(N**(-m-1)) with m corrections; Kantorovich-Krylov correction subtracts the jump polynomials (see Eckhoff).` |
| 1199 | `f0ab6a54` | `Rule` | `Trigonometric interpolation errors` | `for f with jump discontinuities the Fourier interpolation at N points has error O(1) near the jump and O(1/N) away (aliasing of the jump); for f in C**k the L-infinity error is O(N**(-k)); for analytic periodic f exp(-s*N); the Lebesgue constant is (2/pi) ln N + 1.27, which bounds the noise amplification of the interpolation operator.` |


#### P07.C08 Characteristic-Function Inversion (Probability and Statistics)  (leaves 1200..1211, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1200 | `2cdfa015` | `Rule` | `Gil-Pelaez formula` | `for a random variable with characteristic function phi(t), F(x) = 1/2 - (1/pi) integral(0..inf) Im(e**(-i*t*x)*phi(t))/t dt (valid at continuity points; at atoms the value is the midpoint); the density is f(x) = (1/pi) integral(0..inf) Re(e**(-i*t*x)*phi(t)) dt; checked: exponential(1) at x=1 gives 0.63212048 against 1-1/e = 0.63212056 (trapezoid, step 0.005, T=2000), error 7e-8 dominated by truncation of the 1/t tail.` |
| 1201 | `4bb88cdb` | `Rule` | `Gil-Pelaez numerics: the integrand is smooth at t` | `0 (limit x*something), has tail decay as that of phi times 1/t; truncation to T with error about \|phi(T)\|/T; for phi decaying slowly use the Filon rule, the Fourier-series (Abate-Whitt) or the COS method; trapezoid with step h converges exponentially as long as phi is analytic and the aliasing step 2*pi/h exceeds the support of the distribution mass (Waller-Turnbull-Hardin: rate controlled by the distribution tail beyond 2*pi/h - x).` |
| 1202 | `003e6a05` | `Rule` | `Davies and Imhof algorithms for quadratic forms` | `P(Q > x) = 1/2 + (1/pi) integral(0..inf) sin(theta(u))/(u*rho(u)) du with theta(u) = (1/2) sum atan(lambda_j*u) - x*u/2 and rho(u) = prod (1+lambda_j**2*u**2)**(1/4); the integrand decays like u**(-1-n/2) and trapezoid rule in u with a convergence factor gives error bounds 1e-8 for T chosen by the tail bound (Davies); failure: closely spaced eigenvalues are no problem but large number of degrees of freedom gives cancellation for small probabilities (use the saddlepoint approximation for tails).` |
| 1203 | `1be8b46b` | `Rule` | `COS method (Fang-Oosterlee)` | `f(x) ~ (2/(b-a)) sum' Re(phi(k*pi/(b-a))*e**(-i*k*pi*a/(b-a)))*cos(k*pi*(x-a)/(b-a)) with the interval [a,b] covering all but eps of the mass; error exponentially convergent in N for smooth densities, algebraic for densities with singular points, truncation error equal to the mass outside [a,b]; choose [a,b] from cumulants: [c1 - L*sqrt(c2 + sqrt(c4)), c1 + L*sqrt(c2 + sqrt(c4))], L = 8 to 10; cost O(N) per x or O(N log N) over a grid; failure: heavy tailed distributions where cumulants do not exist.` |
| 1204 | `80e13c1b` | `Rule` | `Abate-Whitt Fourier-series method for the cdf` | `P(X <= x) via the Poisson-summed trapezoid of the Gil-Pelaez integral with the Euler-summed alternating tail (Abate-Whitt 1992); distributions with atoms (lattice) need a Poisson-sum correction by the lattice step; error estimate by comparing two step sizes; reliability for lattice distributions depends on the step matching the lattice (use the discrete Fourier version: P(X=k) = (1/(2*pi)) integral over one period).` |
| 1205 | `07aa6feb` | `Rule` | `Lattice distributions and inverse DFT` | `if X takes values on a lattice with span d then phi is periodic with period 2*pi/d and P(X=k*d) = (d/(2*pi)) integral over one period phi(t) e**(-i*t*k*d) dt, evaluated exactly by an N-point inverse DFT when the support is within N lattice points (the aliasing error is the sum of probabilities beyond N, like the famous FFT convolution for compound Poisson sums with step N chosen so the tail is under 1e-12).` |
| 1206 | `67a2cdef` | `Rule` | `Cornish-Fisher and Edgeworth expansions (fallback for the quantile)` | `from the cumulants kappa_j expand the distribution function around the normal: F(x) = Phi(x) - phi(x)*[kappa_3/6*He_2(x) + (kappa_4/24*He_3(x) + kappa_3**2/72*He_5(x))] (one-term and two-term versions) with error O(n**(-1/2)) for the one-term expansion in the standardized sum; non-monotone for small n and negative density in the tails (use the saddlepoint or Gil-Pelaez instead).` |
| 1207 | `a1782d69` | `Rule` | `Saddlepoint approximation (Lugannani-Rice)` | `f(x) ~ exp(K(s)-s*x)/sqrt(2*pi*K''(s)) with K'(s) = x, tail P(X>x) ~ 1 - Phi(r) + phi(r)*(1/u - 1/r) where r = sgn(s) sqrt(2*(s*x-K(s))), u = s*sqrt(K''(s)); relative error O(1/n) uniformly in the large deviation range and about 0.1 to 1 percent for moderate n; requires the moment generating function and fails for lattice distributions (continuity correction) and near x = E[X] (limit formula).` |
| 1208 | `7c806707` | `Rule` | `Bohman and Esseen smoothing inequalities for error control` | `sup \|F_n - F\| <= (1/pi) integral(-T..T) \|phi_n(t)-phi(t)\|/\|t\| dt + C/T with C about 24*sup f/pi (Esseen); this gives a rigorous truncation level T in terms of the error and the density bound; use for validated inversion of characteristic functions or to bound Berry-Esseen type errors.` |
| 1209 | `b2428f88` | `Rule` | `Fast inversion by FFT for option pricing (Carr-Madan)` | `C(k) = (exp(-alpha*k)/pi) integral(0..inf) Re(e**(-i*v*k)*psi(v)) dv with damping alpha > 0 so that the modified payoff is integrable; the FFT with eta*lambda = 2*pi/N spacing couples the log-strike grid to the frequency grid; Simpson weights improve the accuracy to O(eta**4); failure: a poor alpha near the strip boundary (the characteristic function must exist at v - (alpha+1)i); the strike grid is rather coarse unless fractional FFT is used.` |
| 1210 | `9dcbaa44` | `Rule` | `Inversion of the characteristic function of heavy-tailed laws (stable)` | `phi(t)=exp(-\|c*t\|**alpha*(1 - i*beta*sign(t)*tan(pi*alpha/2))) is analytic in t only for alpha=1,2; the density by numerical integration has tail ~ x**(-1-alpha), computed by the integral representation of Nolan (using the Zolotarev form) with integrals over a finite interval and no oscillation; failure: direct FFT of phi has error from the non-smooth point at t=0 of order dt**alpha unless the singular part is integrated analytically.` |
| 1211 | `9139a429` | `Rule` | `Moment-based density inversion (fallback when only moments are known)` | `maximum entropy density f = exp(sum_j lambda_j*x**j) solved by Newton on the Lagrange multipliers (condition number grows like 10**(2*m) for m moments so m <= 8 in double), or orthogonal polynomial (Gram-Charlier) expansions; moment problem determinate only for Carleman-type growth (sum m_(2k)**(-1/(2k)) = infinity); failure: lognormal is indeterminate so moments do not define the law.` |


#### P07.C09 Stability, Conditioning and Error Budget of Inverse Computation  (leaves 1212..1225, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1212 | `e8c04f52` | `Rule` | `Condition of band-limited sampling inverse` | `for samples at uniform spacing the DFT matrix is unitary (condition 1); for irregular samples the frame ratio B/A of the sampling operator is the condition number (squared when forming normal equations), bounded by ((1+delta*Omega/pi)/(1-delta*Omega/pi))**2 with the Voronoi-weighted bound; track with CG iteration counts.` |
| 1213 | `611d694f` | `Rule` | `Condition of Fourier extension and super-resolution` | `condition numbers of the form exp(c*N) (extension from [-1,1] to [-T,T]) or SRF**(2*lambda-1) (clustered spikes) mean that double precision gives usable inversions only to modest N or SRF; truncated SVD with threshold at noise level is the standard stabilization; report the effective number of singular values retained.` |
| 1214 | `3903e6c3` | `Rule` | `Noise amplification rule` | `for the inverse filter G(w) = 1/H(w) the noise variance is amplified by integral \|G\|**2 S_n dw; for Tikhonov filters the maximum amplification is 1/(4*lambda) at \|H\|**2 = lambda; for TSVD the maximum is 1/tau**2; choose the regularization so the amplified noise is below the target error; report the effective noise gain.` |
| 1215 | `43253478` | `Rule` | `Aliasing and truncation in the inverse chain` | `the two sampling-induced errors (x-domain periodization with period 2*pi/dw, w-domain band cut at Wc) are each bounded by tails of f and F respectively; simultaneous control needs both tails below tol: choose Wc from the decay of F, dw from the decay of f; the product Wc/dw = N/2 determines the FFT size.` |
| 1216 | `39c6baec` | `Rule` | `Bandwidth selection by the noise floor` | `choose Wc as the frequency where \|F\| first meets the noise floor (estimated from the high-frequency plateau of \|Y\|**2); the cut-off is the point of optimal bias-variance trade for a deterministic prior; smoothing the cut with a Tukey window (cosine taper over 10 to 20 percent) reduces ringing without losing more than 20 percent of bandwidth.` |
| 1217 | `97d187d9` | `Rule` | `Backward-error view of inverse results` | `the recovered f is the exact inverse of a perturbed spectrum F + dF with \|dF\| <= data residual plus regularization bias; verify that the forward transform of f reproduces F within the noise level at all frequencies of the band; large residual at a subset of frequencies indicates a model mismatch (non-stationarity, nonlinearity) rather than a numerical error.` |
| 1218 | `1c168973` | `Rule` | `Precision requirements` | `inverse FFT accumulates rounding error O(sqrt(log N)*eps) rms per output; with spectra spanning more than 14 decades of dynamic range the small outputs are noise; use compensated summation or quad-double arithmetic only for validation and reference solutions; mixed-precision refinement does not apply directly (the problem is already well conditioned) except for regularized solves.` |
| 1219 | `10092c4c` | `Rule` | `Round-trip consistency across the pair: the forward (FOURIER part) and inverse (this part) approximations must use the same grid, window, padding and convention; document T, h, N, window, padding factor and normalization with every stored spectrum; a round trip x` | `F -> x with a taper in between returns the tapered x (convolved) and the taper is a deliberate low-pass, not an error.` |
| 1220 | `0217c557` | `Rule` | `Validation set for inversion software` | `(a) Gaussian pair, (b) one-sided exponential with its Lorentzian spectrum, (c) rectangle and sinc with the 9 percent Gibbs overshoot, (d) a sum of two close lines at 1.5 bins, (e) a causal exponentially damped sinusoid, (f) the characteristic function of the exponential law, (g) a deconvolution with known kernel and 1 percent noise; each has a closed-form answer and a measured error curve to compare.` |
| 1221 | `250bc4a2` | `Rule` | `Uncertainty relations for the inverse` | `the localization of f cannot be tighter than 1/(2*sigma_w) in rms width, so spectra with band-limited support produce reconstructions with a resolution of order 2*pi/band; resolution claims beyond that require priors (positivity, finite support, sparsity) and are model-dependent; report the prior used and its sensitivity.` |
| 1222 | `a85a4d61` | `Rule` | `Time-frequency inverse for non-stationary content` | `reconstruct a signal from its STFT magnitude with the Griffin-Lim algorithm (alternating projections between consistency and measured magnitude, local minimum only) or with Wirtinger/Gabor phase retrieval (robust for redundancy at least 4); for the STFT with a Gaussian window the phase is determined (up to global sign) by the zeros of the Bargmann transform; see transforms catalogs for STFT, wavelets and Wigner.` |
| 1223 | `95b5dc02` | `Rule` | `Inverse by neural or learned priors (plug-and-play)` | `replace the regularization in ADMM or FISTA by a denoiser D (PnP-ADMM, RED); convergence holds when D is nonexpansive (Lipschitz constant below 1 after spectral normalization); useful in MRI and CT with 2 to 8 times acceleration; failure: hallucinated features when the data fidelity does not constrain the null space (diagnose by the data-consistency residual and by multiple reconstructions with different priors).` |
| 1224 | `0baf995a` | `Rule` | `Inverse of the discrete transform` | `the pointers for DFT inverse of prime lengths, pruned output, sparse spectra and ABFT checksums are in the entries of the discrete/transformations parts (FFT, DFT, DTFT AND SAMPLING, NTT for exact modular inverses); this part treats the continuous inverse and the ill-posed sampled problems.` |
| 1225 | `ebf3133c` | `Rule` | `Stopping rules summary for iterative inverse methods` | `discrepancy (residual norm equals noise level times a factor 1.1), L-curve corner, GCV minimum, quasi-optimality (minimum of difference between successive iterates), and the relative change 1e-6 for noiseless problems; semi-convergence demands early stopping for Landweber, CG and Richardson-Lucy; always report the iteration number with the result.` |


#### P07.C10 Inverse in Higher Dimension, Radial Symmetry and Tomography  (leaves 1226..1238, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1226 | `e75eea5b` | `Rule` | `Radial inverse by Hankel reduction` | `for F(k) = F(\|k\|) in R**d, f(r) = (2*pi)**(-d/2)*r**(-(d/2-1)) * integral(0..inf) F(k)*J_(d/2-1)(k*r)*k**(d/2) dk (the same kernel as the forward, self-reciprocal pair); d=3 reduces to f(r) = (1/(2*pi**2*r)) integral F(k)*sin(k*r)*k dk; the numerical inversion by QDHT, FFTLog or Ogata quadrature (see the FOURIER part) with the same accuracy statements.` |
| 1227 | `0f2a4d1d` | `Rule` | `FFTLog inverse` | `the Hankel pair is its own inverse up to powers, so apply the same log-grid routine with the transposed bias exponent -q; the low-ringing condition must be chosen again for the reverse direction; round trip error about 1e-10 to 1e-13 for power-law-bounded smooth functions on 10 to 20 decades with N about 1024 to 4096, larger at the ends of the grid.` |
| 1228 | `4152aaa1` | `Rule` | `Quasi-discrete Hankel inverse` | `the QDHT matrix is its own inverse (Y**2 = I) so the inverse is the same O(N**2) product; exact unitarity makes the round trip exact up to rounding, and the accuracy relative to the continuous inverse depends only on the band-limit and the space-bandwidth product.` |
| 1229 | `049fad42` | `Rule` | `Multi-dimensional inverse FFT` | `tensor application with cost O(N**d log N); the periodization and truncation laws hold per axis; for anisotropic problems choose dw_i per axis; for d=2 and 3 memory is the limit: N=1024 in 3D double complex is 16 GB, so use slab decomposition or out-of-core as in the FFT part.` |
| 1230 | `bb2326a8` | `Rule` | `Filtered back-projection for the inverse Radon problem` | `f(x) = (1/2)(2*pi)**(-1) integral(0..pi) [ (R f)(theta,.) * q ](x.theta) dtheta with ramp filter \|w\| apodized by Shepp-Logan, Hann or cosine windows; discretization needs about pi*N/2 angles for N detector bins and N bins per diameter; ill-posedness is only of order 1/2 (Sobolev), noise amplification grows like \|w\|; apodization trades resolution for noise.` |
| 1231 | `6fe1d77d` | `Rule` | `Fourier slice (direct Fourier) tomography` | `place the 1D FFTs of the projections onto a polar grid in the 2D Fourier plane and invert by NUFFT type 1 with density compensation \|k\| (ramp) or by the pseudo-polar FFT; cost O(N**2 log N); accuracy limited by the kernel; avoids the interpolation errors of nearest-neighbour regridding that cause streak artifacts.` |
| 1232 | `14ce1521` | `Rule` | `Limited-angle tomography` | `missing angular wedge leaves a cone of unmeasured frequencies, so edges perpendicular to the missing directions are not recoverable; the problem is exponentially ill-posed beyond the visible region; remedies: total variation, dictionary, learned priors, SART or ART iterations with positivity; diagnostic: the visible-edge criterion of Quinto (edges orthogonal to an available ray direction are stable).` |
| 1233 | `31277b15` | `Rule` | `Tomographic reconstruction by ART and SART` | `Kaczmarz row-action iteration x <- x + lambda*(b_i - a_i.x)/\|a_i\|**2 * a_i with relaxation 0 < lambda < 2; converges to a least-squares solution for consistent systems (the minimum-norm one from x_0 = 0) with cyclic ordering; cost O(nnz) per sweep; randomized Kaczmarz (Strohmer-Vershynin) has expected error decay (1 - 1/kappa_F**2)**k with probability proportional to row norms.` |
| 1234 | `47223150` | `Rule` | `Spherical inverse transform` | `f(theta,phi) = sum_(l,m) f_lm Y_lm with fast algorithms of Driscoll-Healy (O(N**2 log**2 N) for N**2 samples, sampling with 2L points per angle for bandlimit L) or the NUFFT-based fast spherical transform; stable recurrences for normalized associated Legendre functions (Holmes-Featherstone style) for l above 2000; accuracy 1e-13 only if the recurrence is scaled to avoid underflow near the poles.` |
| 1235 | `07017583` | `Rule` | `Inverse by Fourier-Bessel series on a disk` | `f(r) = sum a_k*J_nu(j_(nu,k)*r/R) with a_k = 2/(R**2*J_(nu+1)(j_(nu,k))**2) integral f(r)*J_nu(j_(nu,k)*r/R)*r dr; truncation at N terms has error O(N**(-3/2)) for f with nonzero boundary value and exponential for f vanishing smoothly at r=R; Gibbs-like behaviour at the boundary and the center; accelerate by the Bessel-Dini variant for Robin conditions.` |
| 1236 | `df9041f7` | `Rule` | `Gridding inverse in radio interferometry and MRI (CLEAN and iterative reconstruction)` | `the dirty image I_D = F**H W V is the true image convolved with the dirty beam (PSF); deconvolution by Hogbom CLEAN, multi-scale CLEAN or l1 with wavelet dictionaries; the w-term (non-coplanar baselines) requires w-stacking or w-projection corrections with kernel size growing like the maximum w times the field of view squared.` |
| 1237 | `a7b494bc` | `Rule` | `Fourier-space interpolation (Lanczos, sinc with window) when the Fourier samples need rotating, scaling or shifting` | `a shift by a non-integer number of samples is the linear phase ramp e**(-i*w*delta) applied before the inverse FFT, exact for band-limited periodic data; rotation by shears (Paeth, three FFT shears) avoids interpolation error by exact phase multiplications; error from the band edge only.` |
| 1238 | `2704801b` | `Rule` | `Inverse of two-dimensional spectra with missing wedges (cryo-EM, MRI k-space holes)` | `fill holes by projection onto the support-compact image (alternating projections, POCS), by low-rank Hankel completion (ALOHA, structured low-rank) or by parallel-imaging constraints (GRAPPA with kernels learned from autocalibration lines, SENSE with sensitivity maps solved by CG); acceleration limited by the g-factor (noise amplification of the encoding matrix).` |


#### P07.C11 Inverse of Special Spectrum Classes (Closed Fallbacks)  (leaves 1239..1255, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1239 | `46af320a` | `Rule` | `Inverse of a rational spectrum F = P(w)/Q(w) with deg P < deg Q` | `f(x) = i*sum_(poles w_k in the upper half plane) Res(F*e**(i*w*x)) for x>0 (Jordan lemma) and -i*sum over the lower half plane for x<0; poles of order m give x**(m-1)*e**(i*w_k*x) terms; if deg P >= deg Q divide first and add derivatives of the delta function; numerical root finding for Q (companion eigenvalues) with multiple roots resolved by deflation.` |
| 1240 | `a2842d90` | `Rule` | `Inverse of a product of known spectra` | `F = F_1*F_2 gives the convolution f = f_1 * f_2, computed by direct FFT convolution (cost O(N log N)), exact when f_1, f_2 are compactly supported inside the window (pad by the sum of the supports); the output support is the sum of the supports, a check for window overflow.` |
| 1241 | `9cc8d463` | `Rule` | `Inverse of F(w) = G(w)*e**(i*w*tau) with a non-integer shift` | `f(x) = g(x+tau); evaluate by the shifted band-limited interpolation (phase ramp in w before the inverse FFT) or a cubic or Lanczos kernel with error depending on the oversampling; exact for periodic band-limited g; failure: Gibbs near jumps and Nyquist-bin handling for real signals.` |
| 1242 | `55dba173` | `Rule` | `Inverse of exponential-type spectra by the Paley-Wiener structure` | `if F is entire of exponential type tau and L2 on the real line then f has support in [-tau,tau] and f(x) vanishes beyond; a nonzero computed f outside the supposed support quantifies aliasing and error; use it to tune h, L and the filter.` |
| 1243 | `ab812a97` | `Rule` | `Inverse of a spectrum with branch points on the real axis (threshold behaviour)` | `F(w) ~ (w-w0)**a for w>w0 only; f has algebraic decay x**(-a-1) with oscillation e**(i*w0*x); the FFT will show a leakage-limited slowly decaying tail; add the analytic threshold tail from the singularity table and invert the remainder.` |
| 1244 | `3f7f8919` | `Rule` | `Inverse of spectra with rapid oscillation in w` | `F(w) = A(w)*e**(i*phi(w)) with phi' large corresponds to f centered at x = -phi'(w) (group delay) with width set by A; sampling in w requires dw < pi/(max group delay range) to avoid aliasing of f into the window; stationary-phase gives f(x) ~ A(w0)*sqrt(2*pi/\|phi''(w0)\|)*e**(i*(...)) at the w0 where phi'(w0) = -x; dispersion simulation relies on this.` |
| 1245 | `0c9399a1` | `Rule` | `Dispersive propagation inverse (wave packet)` | `f(x,t) = (1/(2*pi)) integral A(k)*e**(i*(k*x - omega(k)*t)) dk evaluated by the FFT in k per time, by stationary phase for large t (group velocity omega'(k0) = x/t) with the first correction O(1/t) relative, or by the split-step Fourier method for nonlinear equations; failure: omega'' = 0 (inflection) needs the Airy uniform expansion.` |
| 1246 | `81d5e566` | `Rule` | `Inverse of a spectrum defined by an ODE or recurrence: if F satisfies a linear ODE with polynomial coefficients then f satisfies a dual ODE with the roles of multiplication and differentiation exchanged (w` | `i*d/dx, d/dw -> -i*x); solve that ODE by series or a spectral collocation instead of the integral; applicable to holonomic F (Bessel, Airy, hypergeometric), where the transformed ODE may have lower order.` |
| 1247 | `a0ddbd57` | `Rule` | `Inverse transform of a Gaussian-mixture or Gaussian-regularized spectrum` | `F = sum a_j*exp(-b_j*w**2) gives f = sum a_j*sqrt(pi/b_j)/(2*pi)*exp(-x**2/(4*b_j)); sums of Gaussians fit to a spectrum with M about log(1/eps)*log(range) terms (Beylkin-Monzon) give an analytic inverse in O(M) per point with error eps; failure: non-positive weights for oscillating spectra require complex exponentials.` |
| 1248 | `00956e05` | `Rule` | `Inverse of a ratio spectrum (division in w)` | `F = A/B, B with zeros, is a deconvolution f_a = f_b * f; recover by the regularized division above or, if B has isolated zeros, by division with removal of the zeros via a polynomial factor (partial fractions in w); the result has f_b-related ringing at the frequencies of the zeros; condition number 1/min\|B\|.` |
| 1249 | `0ab413fa` | `Rule` | `Hilbert-pair inverse (analytic signal)` | `f_a(x) = f(x) + i*H f(x) has spectrum 2*F(w)*[w>0], so the inverse FFT of the one-sided spectrum gives the analytic signal, whose envelope and instantaneous frequency follow; failure: the envelope of a multi-component signal has no meaning; Bedrosian condition (the spectra of the amplitude and the carrier must not overlap) for the product rule H(a*cos) = a*sin.` |
| 1250 | `df30cdb1` | `Rule` | `Inverse of the Fourier transform of a distribution with compact support` | `F entire of exponential type; f is a distribution (finite sum of derivatives of delta for support at a point) and may not be a function; the sampled inverse of F(w) = w**n gives the n-th derivative of a sharp Dirichlet kernel with spike amplitude growing like N**n (never use for n>2 without band limiting).` |
| 1251 | `254aa6f2` | `Rule` | `Inverse of transform with a window and limited resolution` | `if the measured F is the transform of f multiplied by a window g (finite observation time), then the inverse gives g*f; recovering f outside the window is analytic continuation of an entire function and only the prior can supply it; inside the window divide by g only where g is bounded below by the noise ratio, otherwise taper.` |
| 1252 | `d33b14e1` | `Rule` | `Spectral factorization and minimum-phase inverse` | `given the power spectrum S(w) = \|F(w)\|**2 construct the causal minimum-phase f by the cepstral method (c = IFFT[ln S/2], fold, F = exp(FFT[folded c])), cost 3 FFTs, valid when S>0 and bounded away from zero; alternatively Wilson factorization or the Bauer method for matrix spectra; failure: S with zeros on the axis creates the infinite cepstrum (use a floor eps*max S).` |
| 1253 | `3817e1ac` | `Rule` | `Inverse of a spectrum from a Wiener-Khinchin relation` | `f(tau) = autocorrelation = IFFT[S]; the periodogram S is inconsistent (variance S**2 at every frequency) so the biased lag window estimate (Blackman-Tukey with Bartlett or Parzen lag windows of length M) trades a variance reduction of order M/N for the bias; guarantee of positive semidefiniteness of the estimated autocorrelation with a nonnegative lag-window transform.` |
| 1254 | `bf9c567f` | `Rule` | `Inverse of a bivariate transfer function and system identification` | `from measured frequency response H(w_k) fit a rational transfer function (vector fitting, Loewner framework, subspace methods) and compute the impulse response by the state-space exponentials; passivity and causality enforcement by perturbation (Gustavsen-Semlyen) are needed for stable time-domain simulations; failure: noisy data produce unstable poles.` |
| 1255 | `e4c56f82` | `Rule` | `Inverse transform of a bandlimited sparse spectrum via compressive sampling of time` | `recover k spikes in w from m random time samples by atomic norm minimization or Prony in the noise-free case (needs 2k samples); in noise, matrix pencil on a Hankel matrix of size about N/3 gives the frequency estimates with variance near the Cramer-Rao bound at SNR above a threshold (about 10 dB); below threshold outliers appear.` |


#### P07.C12 Software-Independent Algorithms and Diagnostics for the Inverse  (leaves 1256..1263, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1256 | `d512bdd2` | `Rule` | `Inverse FFT planning rule` | `use a real-to-complex inverse (c2r) for Hermitian spectra, batch transforms with unit stride, size selection by next fast length (primes 2,3,5,7), in-place when memory-bound; accuracy from correct twiddle factors; a length-N complex transform costs about 5*N*log2(N) flops (4*N*log2(N) split-radix variants) and a c2r about half of that.` |
| 1257 | `2eda92ee` | `Rule` | `Inverse integral library routine for oscillatory kernel (QAWO-like) used on the spectrum` | `evaluate integral(a..b) F(w)*cos(w*x) dw for many x with the Chebyshev-moment recurrence per panel; cost per x about the number of panels times the order (25), no dependence on x*(b-a) beyond the moment table depth; apply at each x separately or through the NUFFT type 2 for many x in one pass.` |
| 1258 | `803fc866` | `Rule` | `Inverse integral on a half line (QAWF-like)` | `integral(a..inf) F(w)*cos(w*x) dw by cycle integration plus the epsilon algorithm; for F with algebraic decay w**(-p) the convergence is geometric in the number of cycles; for x=0 the oscillation vanishes and ordinary quadrature applies; for small x the cycle length 2*pi/x is huge: switch to a direct quadrature with a convergence factor.` |
| 1259 | `e8e31f2c` | `Rule` | `Convergence-factor (Abel) numerics for the inverse of a non-integrable spectrum: f_eps(x) = (1/(2*pi)) integral F(w)*e**(-eps*\|w\|)*e**(i*w*x) dw and extrapolate eps` | `0 by Richardson in eps (f_eps = f + c1*eps + c2*eps**2 + c3*eps**3 + higher terms when F is regular), typically 3 values of eps with ratio 2 give the error O(eps**3); suitable for delta-type spectra; failure: terms like eps*log(eps) spoil the polynomial extrapolation.` |
| 1260 | `6dd557e3` | `Rule` | `Cross-check method triangle` | `invert by method A (quadrature), method B (FFT with padding) and method C (asymptotic or residue series) at three x values; agreement of at least two to tolerance accepts the result, a three-way disagreement indicates an implementation or conditioning error; a check at x=0 gives f(0) = (1/(2*pi)) integral F directly.` |
| 1261 | `461104cd` | `Rule` | `Smoothness certificate for reconstructed f` | `compute the decay of the spectrum of the recovered f beyond the band used; a flat high-frequency floor equal to the noise level shows the regularization did not leave artefacts; the slope of the decay agrees with the assumed smoothness class (e.g. -2 for a kink), otherwise the prior is incorrect.` |
| 1262 | `b1d2c14a` | `Rule` | `Uncertainty quantification of the inverse` | `Bayesian inversion with Gaussian prior and noise gives the posterior covariance (A**H A/sigma**2 + C_0**(-1))**(-1); for a Fourier forward operator the posterior is diagonal per frequency (cheap) and the pointwise credible band on f follows by an FFT of the covariance diagonal; non-Gaussian priors need MCMC (preconditioned Crank-Nicolson) with cost thousands of forward solves.` |
| 1263 | `03f920fc` | `Rule` | `Error budget table for inverse pipelines` | `(1) data noise times the noise gain, (2) regularization bias, (3) truncation of the spectrum, (4) aliasing from the period 2*pi/dw, (5) quadrature or NUFFT kernel error, (6) rounding about 1e-16*sqrt(log N); the sum in quadrature must be below the target and the largest term decides which parameter to refine first.` |


#### P07.C13 Fourier Series Inverse: Coefficients to Function and Approximation Theory  (leaves 1264..1289, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1264 | `09a5f417` | `Rule` | `Coefficient decay and convergence of the inverse series` | `for f periodic with m-1 continuous derivatives and f**(m) of bounded variation the coefficients satisfy \|c_k\| <= C/\|k\|**(m+1); the partial sum error is O(N**(-m)) uniformly; analytic f in a strip s gives c_k = O(exp(-s*\|k\|)) and error exp(-s*N); use the measured coefficient slope to choose N and the filter.` |
| 1265 | `b275fe00` | `Rule` | `Partial-sum evaluation by the Clenshaw summation` | `evaluate sum c_k*e**(i*k*x) for many x by the Goertzel/Clenshaw recurrence at O(N) per point and no trigonometric function calls, stable for \|x\| not near multiples of pi; for many points on a grid use the inverse FFT; for arbitrary points use NUFFT type 2 at cost O(N log N + M*w).` |
| 1266 | `84f5c3df` | `Rule` | `Dirichlet kernel and Lebesgue constant` | `the partial sum operator S_N has norm (4/pi**2)*ln N + O(1) on C(T) so data error is amplified by about 0.4*ln N; Fejer means have norm 1; the best approximation error is within a factor 1+L_N of the partial-sum error, which is why filters help for rough f but never for analytic f.` |
| 1267 | `a72165d8` | `Rule` | `Fourier-series method for the inversion of the periodic problem with unknown period` | `if the period P of f is estimated imprecisely (error dP) the series wraps by phase error 2*pi*k*dP/P at harmonic k and the reconstruction error grows like k*dP/P; refine P by maximizing the energy of the highest harmonics or by the Lomb-Scargle peak refinement; precision requirement dP/P below 1/(2*pi*N).` |
| 1268 | `c2c119bb` | `Rule` | `Fourier coefficients from samples (aliasing law)` | `the DFT of N equispaced samples gives c_k + c_(k+N) + c_(k-N) + ...; for smooth f the error in the c_k for \|k\| < N/2 is of the size of the first neglected coefficient c_(N-k); hence only about 2/3 of the computed coefficients are accurate (the 2/3 rule: keep \|k\| <= N/3 for quadratically nonlinear products to avoid aliasing).` |
| 1269 | `0474ccf0` | `Rule` | `Dealiasing for nonlinear Fourier pseudo-spectral inverse` | `products of two fields with N modes need padding to 3N/2 (the 3/2 rule) or truncation at 2N/3 so that quadratic aliasing falls outside the retained band; cubic products need 2N padding; cost factor 2.25 in 2D versus plain; the phase-shift method removes the first aliasing at the cost of two transforms per product.` |
| 1270 | `596574c3` | `Rule` | `Spectral differentiation as an inverse` | `the derivative of the series is sum i*k*c_k*e**(i*k*x); for non-smooth data the high modes amplify noise by k, so differentiate with a filter exp(-alpha*(k/N)**p) or with Tikhonov in the coefficients (cutoff chosen where the noise floor is reached); error O(N**(1-m)) for f in C**m; the Nyquist mode of an even-order derivative needs special treatment (zero for odd derivatives).` |
| 1271 | `fbc555be` | `Rule` | `Non-periodic data` | `inverse by the Chebyshev (cosine) series instead of Fourier: with x = cos(theta) the Chebyshev coefficients are the cosine series and decay geometrically for analytic f without boundary conditions; the cost is again O(N log N) by DCT; this removes the end-point Gibbs problem altogether, at the price of the non-uniform clustered grid.` |
| 1272 | `65bf294f` | `Rule` | `Fourier extension inverse (recap for the inverse side)` | `to reconstruct a non-periodic f on [-1,1] from the Fourier coefficients on [-T,T] treat the frame by regularized least squares (TSVD threshold eps) and expect rate exp(-c*N) with c from the ellipse parameter; cost O(N**3) naive, O(N**2 log N) with fast solvers; the stable solution has a residual about eps even though the coefficients are large (ill-conditioned frame).` |
| 1273 | `590fca8a` | `Rule` | `Rational inverse of a Fourier series (Pade in z = e**(i*x))` | `the Fourier-Pade approximant [L/M] of the coefficient sequence reproduces piecewise analytic functions with exponential accuracy in the interior when the jump location are poles of the rational model; spurious poles (Froissart doublets) on the real axis are removed by SVD truncation of the Hankel matrix; error depends on the number of coefficients and noise level.` |
| 1274 | `8f4685d7` | `Rule` | `Resummation of divergent Fourier-type series (Borel, Euler, Abel): series sum c_k e**(i*k*x) that do not converge (e.g. c_k = 1) are summed to distributions by Abel (r**k factor, r` | `1), Cesaro or Borel; numerically evaluate with r = 1-1/N and Richardson in r; the sum 1/2 + sum cos(k*x) = pi*sum delta(x - 2*pi*m) in the sense of distributions; the finite sum shows Dirichlet kernel peaks of height N.` |
| 1275 | `bb2ecf8f` | `Rule` | `Inverse by quadrature for coefficients (Filon on the coefficient integral)` | `c_k = (1/(2*pi)) integral f(x)*e**(-i*k*x) dx for large k with f only piecewise smooth uses the asymptotic jump expansion plus Filon on the smooth pieces; far more accurate than FFT for k near or above N/2; cost O(N) per k.` |
| 1276 | `f25bc104` | `Rule` | `Convergence in distribution and the choice of the test function` | `for f a measure or a distribution the series converges weakly; the reconstruction of f at a point is meaningless but a smoothed version f*phi_eps (mollifier, Gaussian of width eps about 2*pi/N) is stable; decide the mollifier by the application (positivity requires nonnegative kernels).` |
| 1277 | `f77ecfc2` | `Rule` | `Inverse Fourier of a sampled and quantized spectrum` | `quantization noise of b bits adds white noise of variance (peak/2**b)**2/12 per bin and thus an error of about the same level (rms) in f; with N bins and a dynamic range of 2**b the smallest resolvable features have relative amplitude 2**(-b)*sqrt(N) because noise energies add; no regularization recovers beyond that without a prior.` |
| 1278 | `b3f24b46` | `Rule` | `Window-compensation (deapodization) for the inverse of tapered spectra` | `if the spectrum was multiplied by a taper t(w) to reduce ringing, the recovered f equals f convolved with the inverse transform of t; deconvolution by that kernel is a division in x of the transform of the taper only when the support of f is within the region where the taper's x-domain transform is nonzero; apply a final correction by 1/t_hat(x) bounded by the noise limit.` |
| 1279 | `703d35b1` | `Rule` | `Cost summary and selection` | `dense inverse DFT O(N*M); inverse FFT O(N log N) for uniform output; NUFFT O(N log N + M*w) for non-uniform; chirp-z zoom O((N+M) log(N+M)); Filon/Levin per point O(n); steepest descent per point O(n_g); for bulk work use FFT or NUFFT, for isolated high-accuracy points use contour methods.` |
| 1280 | `389d562c` | `Rule` | `Inverse DFT of an interpolated spectrum (spectral resampling)` | `to change the frequency grid before inversion use sinc interpolation in the transform domain only when f has compact support inside the window (then F is band-limited in the dual sense and the interpolation is exact up to the aliasing of the padding); otherwise resample f, not F.` |
| 1281 | `751f62e5` | `Rule` | `Stationary phase for the inverse of an oscillating spectrum with time-varying content` | `use the window length at which the instantaneous frequency changes by less than one bin, T about 1/sqrt(\|d omega/dt\|), and the overlap-add inverse STFT with synthesis window satisfying sum_n w(t-n*H)**2 = const (COLA for Hann at 50 or 75 percent overlap); reconstruction error 1e-15 for consistent data.` |
| 1282 | `f266dde2` | `Rule` | `Inverse of the amplitude spectrum with known sign (zero-phase)` | `if F is real and nonnegative the inverse is real, even and peaks at x=0; an unknown linear phase (group delay) is recovered from the cross correlation with a reference; a common error is to apply fftshift after taking the magnitude, which imposes a phase (-1)**k and moves f by N/2 samples.` |
| 1283 | `88f0c986` | `Rule` | `Time-domain aliasing detection` | `place a known marker (a tone burst or a delta) far from the signal, invert, and verify the marker is not folded into the support; shifting the window by half a period and comparing the result detects wrap-around errors with cost one extra inverse FFT.` |
| 1284 | `d1121dc4` | `Rule` | `Resolution-limited restoration measure` | `the effective impulse response of the restoration pipeline is the inverse transform of (regularized filter times H); its width gives the achieved resolution, its sidelobes the ringing; report both next to the residual (resolution-noise trade curve).` |
| 1285 | `c0e7d9d5` | `Rule` | `Fractional inverse (inverse fractional Fourier of order alpha)` | `F_alpha has inverse F_(-alpha) with the same fast chirp algorithm of cost O(N log N); chirp-sampled signals recover at the sampling condition of at least twice the time-bandwidth product in the rotated domain; failure: undersampled chirps alias into a different order.` |
| 1286 | `8ca759ca` | `Rule` | `Inverse using the Poisson formula for periodic sums of the spectrum` | `the sum over lattice points sum_m F(w + m*dw) equals the Fourier series of f sampled at spacing 2*pi/dw, so the aliased inverse of a sampled F is a periodic sum of f; this is the exact relation to use when an analytic expression for the aliased time function is wanted.` |
| 1287 | `6225b70c` | `Rule` | `Verification of conservation laws after inversion` | `total energy by Parseval (relative error should be under 1e-14 for exact data), the mean f(0-bin)=F(0)/N, the first moment from the derivative of F at w=0, and positivity if known; failures of any one pinpoint which stage lost accuracy (scaling, window, aliasing).` |
| 1288 | `197c8fd9` | `Rule` | `Inversion of the transform measured on a logarithmic frequency grid` | `resample to a uniform grid by cubic or by sinc interpolation in log-frequency (valid for smooth spectra), or use Mellin-based inversion; direct trapezoid on the log grid with Jacobian weights w_k*d ln w gives error O(h**2) and cannot represent f at fine x scales beyond the highest frequency; low frequencies below the first sample are lost (DC offset).` |
| 1289 | `cd491b1f` | `Rule` | `Safe default pipeline for inverse of data` | `detrend, window, pad to 2 times the length, inverse transform with Hermitian completion, apply deapodization, inspect the residual spectrum, compare with a second window; the typical error floor is the leakage level of the window and the noise-to-signal ratio in the band.` |


# 17. REGENERATION
Rebuild `.vift` from `inv-fourier-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
