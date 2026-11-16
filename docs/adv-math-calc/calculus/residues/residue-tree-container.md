# RESIDUE TREE CONTAINER — `ResidueTree` (`$std::tree::residue`) : A FROZEN COMPLEX ANALYSIS, RESIDUE & CONTOUR INTEGRATION TREE OVER `residues.md`

- **NOTE**: New **sub-namespace member** `$std::tree::residue` of the **`std-graph-tree`** package (`$default` scope), part of the `adv-math-calc` tree suite.
- **NOTE**: Its leaves are **exactly the 979 entries** of [`residues.md`](./residues.md) (436 table rows + 543 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a meromorphic function, singularity, or real/complex contour integral (unit circle, semicircle, indented P.V., keyhole branch cut, rectangular, Hankel, or Bromwich), what is its residue, Laurent classification, and exact or asymptotic value?"*

```mermaid
flowchart LR
    CAT["residues.md<br/>(979 entries)"] --> BLD["ResidueTreeBuilder"] --> BIN[".vres (mmap, CRC32C)"] --> TREE["ResidueTree"] --> EMIT["ResidueEmitter / ContourEvaluator"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **10 Parts**, **31 Chapters**, **49 Groups**, **979 Leaves** (543 rules + 436 rows), **91 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **16306 B (~15.9 KiB)**; Cold (Tier 4) = 16N: 15664 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: ResidueKind : u8 { CauchyIntegral = 0, SingularityLaurent = 1, PoleResidueFormula = 2, JordanIndentation = 3, ContourEvaluation = 4, SeriesSummation = 5, RiemannSurfaceForm = 6, AsymptoticSaddle = 7 }
$struct: ResidueLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: ResidueBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: ResidueLeafCold { u32 lhs_str_off; u32 rhs_str_off; u32 source_line; u16 flags; u8 domain_tag; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, EMISSION & `.vres` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`ResidueEpochGuard`); `.vres` magic `"VRES"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8331..E8338`)
```vetra
$struct: $state_restree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_restree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_restree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_restree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_restree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_restree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_restree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "residue_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_restree_empty;
    $transition: ($from <- &$state_restree_empty,          $to <- &$state_restree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_restree_ingesting; }
    $transition: ($from <- &$state_restree_ingesting,      $to <- &$state_restree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_restree_canonicalizing; }
    $transition: ($from <- &$state_restree_canonicalizing, $to <- &$state_restree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_restree_phf_building; }
    $transition: ($from <- &$state_restree_phf_building,   $to <- &$state_restree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_restree_frozen_ready; }
    $transition: ($from <- &$state_restree_empty,          $to <- &$state_restree_mmap_readonly,  $guard <- (bin_opened == true))             { $current_state <- &$state_restree_mmap_readonly; }
    $transition: ($from <- &$state_restree_mmap_readonly,  $to <- &$state_restree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_restree_corrupted; }
}
$struct: ResidueRuleNotFound        { u32 code <- 8331u; str error_id <- "E8331"; str head; str message; }
$struct: ResidueDomainViolation     { u32 code <- 8332u; str error_id <- "E8332"; u32 leaf; str detail; str message; }
$struct: ResidueCatalogCorruptError { u32 code <- 8338u; str error_id <- "E8338"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, ResidueKind },
    $struct: { ResidueLeafHot, ResidueBranchRecord, ResidueLeafCold,
               $state_restree_empty, $state_restree_ingesting, $state_restree_canonicalizing, $state_restree_phf_building, $state_restree_frozen_ready, $state_restree_mmap_readonly, $state_restree_corrupted,
               ResidueRuleNotFound, ResidueDomainViolation, ResidueCatalogCorruptError },
    $stmac:  { residue_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`integrals.md`](../integral/integrals.md), [`inv-laplace-transforms.md`](../../transforms/inv-laplacian/inv-laplace-transforms.md), [`mellin-transforms.md`](../../transforms/mellin-transform/mellin-transforms.md), [`residues.md`](./residues.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations (Cauchy Theorems, Laurent Series, Residue Formulas, Jordan/Indentation & Contours)** | 0 | 28 | 28 |
| P01.C01 | Core Complex Integration & Residue Theorems | 0 | 11 | 11 |
| P01.C02 | Residues & Contour Integration Table | 11 | 28 | 17 |
| **P02** | **RIEMANN SURFACES, MITTAG-LEFFLER, SOKHOTSKI-PLEMELJ, STEEPEST DESCENT & MULTIVARIABLE RESIDUES** | 28 | 37 | 9 |
| P02.C01 | Advanced Complex & Asymptotic Theorems | 28 | 33 | 5 |
| P02.C02 | Advanced Residue & Asymptotic Table | 33 | 37 | 4 |
| **P03** | **FOUNDATIONS: CAUCHY THEORY, MODULUS PRINCIPLES, SINGULARITIES AND RESIDUE CALCULUS RULES** | 37 | 281 | 244 |
| P03.C01 | Core Rules | 37 | 87 | 50 |
| P03.C02 | Laurent and Taylor Expansion Table | 87 | 121 | 34 |
| P03.C03 | Residues of Standard Functions Table | 121 | 281 | 160 |
| **P04** | **ARGUMENT PRINCIPLE, ROUCHE, HURWITZ, LAGRANGE INVERSION, MITTAG-LEFFLER AND WEIERSTRASS** | 281 | 359 | 78 |
| P04.C01 | Core Rules | 281 | 320 | 39 |
| P04.C02 | Branch Cuts, Zero Counting, Lagrange Inversion and Inverse Transforms Table | 320 | 359 | 39 |
| **P05** | **CONTOUR INTEGRAL TECHNIQUES AND EVALUATION CATALOG** | 359 | 550 | 191 |
| P05.C01 | Core Rules | 359 | 406 | 47 |
| P05.C02 | Contour Integral Evaluation Catalog Table | 406 | 550 | 144 |
| **P06** | **TRANSFORMS BY RESIDUES, PRINCIPAL VALUES, HILBERT TRANSFORM, KRAMERS-KRONIG, SOKHOTSKI-PLEMELJ AND PERRON** | 550 | 609 | 59 |
| P06.C01 | Core Rules | 550 | 591 | 41 |
| P06.C02 | Hilbert and Dispersion Pairs Table | 591 | 609 | 18 |
| **P07** | **RIEMANN SURFACES, ABELIAN DIFFERENTIALS AND MULTIVARIABLE RESIDUES** | 609 | 652 | 43 |
| P07.C01 | Core Rules | 609 | 652 | 43 |
| **P08** | **ASYMPTOTICS: LAPLACE, WATSON, STATIONARY PHASE, STEEPEST DESCENT, STOKES PHENOMENON AND SINGULARITY ANALYSIS** | 652 | 703 | 51 |
| P08.C01 | Core Rules | 652 | 683 | 31 |
| P08.C02 | Asymptotic Methods Table | 683 | 703 | 20 |
| **P09** | **RESIDUES IN PHYSICS, ENGINEERING, SIGNAL PROCESSING AND PROBABILITY** | 703 | 738 | 35 |
| P09.C01 | Core Rules | 703 | 738 | 35 |
| **P10** | **NUMERICS: CONTOUR QUADRATURE, CAUCHY-INTEGRAL EIGENSOLVERS, RATIONAL APPROXIMATION AND ML/SIGNAL LINKS** | 738 | 979 | 241 |
| P10.C01 | Core Rules | 738 | 777 | 39 |
| P10.C02 | Diagnosis - Which Residue Fallback Applies (checked items marked chk) | 777 | 785 | 8 |
| P10.C03 | Trapezoid Contour Integral Residue Evaluation (chk = pure Python checks) | 785 | 807 | 22 |
| P10.C04 | FFT Laurent and Taylor Coefficient Extraction | 807 | 820 | 13 |
| P10.C05 | Delves-Lyness and Argument Principle Counting (pole and zero location) | 820 | 838 | 18 |
| P10.C06 | Pole and Residue Recovery from Samples (Rational Approximation) | 838 | 866 | 28 |
| P10.C07 | Contour Integral Eigenvalue and Resolvent Methods | 866 | 883 | 17 |
| P10.C08 | Steepest Descent and Saddle Point Numerics | 883 | 900 | 17 |
| P10.C09 | Talbot, Bromwich and Hankel Contours (inverse Laplace residue sums) | 900 | 913 | 13 |
| P10.C10 | Infinite Residue Sums, Mittag-Leffler and Acceleration | 913 | 930 | 17 |
| P10.C11 | Branch Cuts and Keyhole Contours | 930 | 942 | 12 |
| P10.C12 | Validated Enclosures and Rigorous Residues | 942 | 956 | 14 |
| P10.C13 | High-Order Poles Without Symbolic Differentiation | 956 | 968 | 12 |
| P10.C14 | Failure Modes and Diagnostic Table for Residue Fallbacks | 968 | 979 | 11 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `residues.md`, 1104 lines, SHA-256 `d9d795be501f6a724c09ea9cf2c1c13f0fa8ae66f3e8eafcf2529818cfb5fcbe` |
| Table rows parsed | 436 |
| Rule lines parsed | 543 |
| **Leaves emitted below** | **979** |
| Source pipe-lines accounted for | 477 = 436 rows + 543 rule rows + 8 header rows + 8 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 979 of 979 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations (Cauchy Theorems, Laurent Series, Residue Formulas, Jordan/Indentation & Contours)  (leaves 0..27)


#### P01.C01 Core Complex Integration & Residue Theorems  (leaves 0..10, 11 leaves)

> Scope: Exhaustive catalog of complex analysis residues and contour integration: Cauchy-Goursat theorem, integral and derivative formulas, Morera, Liouville, maximum modulus, Schwarz, identity and Picard theorems; Laurent series and singularity classification; residue formulas (simple, order-m, via Laurent, quotient P/Q, at infinity, logarithmic derivative, change of variables) and residues of rational, exponential, trigonometric, hyperbolic, Gamma, Beta, digamma, zeta, Bessel, theta and elliptic functions; Cauchy's Residue Theorem and its proof ideas; argument principle, Rouche, Hurwitz, Jensen, Lagrange inversion, Mittag-Leffler, Weierstrass and Hadamard factorization; a numerically checked contour integral evaluation catalog (trigonometric, rational, Fourier-type with Jordan's lemma, Gaussian, Fresnel, Dirichlet, Frullani, principal values, keyhole, logarithmic, branch cut on [-1, 1], hyperbolic and rectangle contours); sums and series by residues (zeta(2k), alternating, Lerch, Abel-Plana, Poisson); Bromwich, inverse Z, Fourier and Hilbert transforms, Kramers-Kronig, Sokhotski-Plemelj, Plemelj-Privalov, Riemann-Hilbert and Perron/circle-method links; Riemann surfaces, Abelian differentials and Riemann-Roch; multivariable (Grothendieck, Leray, Poincare, Euler-Jacobi) residues; Laplace, Watson, stationary phase, steepest descent, Stokes phenomenon, Airy and singularity-analysis asymptotics; residues in physics (Feynman propagators, Green's functions, scattering, Matsubara sums, Nyquist); numerics (contour quadrature, Talbot, Cauchy-integral eigensolvers FEAST/Beyn, AAA, vector fitting) and ML/signal links.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `2a39aac0` | `Rule` | `Cauchy's Integral Theorem` | `f holomorphic on simply connected D => oint_gamma f(z) dz = 0 for every closed contour gamma in D` |
| 1 | `32e84f27` | `Rule` | `Cauchy's Integral & Derivative Formula` | `f^(n)(z_0) = (n! / (2*pi*i)) * oint_gamma f(z) / (z - z_0)**(n+1) dz` |
| 2 | `c38c632a` | `Rule` | `Laurent Series & Singularity Classification` | `f(z) = sum_(-inf..inf) c_n*(z - z_0)**n; c_(-n)=0 (removable), c_(-m)!=0 finite (pole order m), infinitely many negative terms (essential)` |
| 3 | `50744c27` | `Rule` | `Cauchy's Residue Theorem` | `oint_gamma f(z) dz = 2*pi*i * sum_k Ind_gamma(z_k) * Res(f, z_k); Res(f, z_0) = c_(-1)` |
| 4 | `c138f610` | `Rule` | `Simple Pole Residue Formula` | `Res(f, z_0) = lim_(z->z_0) (z - z_0)*f(z); for P(z)/Q(z) with simple zero Q(z_0)=0, Q'(z_0)!=0 => P(z_0) / Q'(z_0)` |
| 5 | `5737f03a` | `Rule` | `Order-m Pole Residue Formula` | `Res(f, z_0) = (1 / (m - 1)!) * lim_(z->z_0) d^(m-1)/dz^(m-1) ((z - z_0)**m * f(z))` |
| 6 | `4527f7df` | `Rule` | `Residue at Infinity` | `Res(f, inf) = -Res((1/z**2)*f(1/z), 0); sum of all residues on Riemann sphere C_hat equals 0` |
| 7 | `93b1d319` | `Rule` | `Jordan's Lemma: for f(z)` | `0 uniformly on upper semicircle C_R and w > 0, lim_(R->inf) int_(C_R) f(z)*e**(i*w*z) dz = 0` |
| 8 | `45e6c8b7` | `Rule` | `Indented Semicircle (Fractional Residue Lemma)` | `small arc of angle theta around simple pole z_0 contributes i * theta * Res(f, z_0) (positive orientation)` |
| 9 | `90c6eb4e` | `Rule` | `Argument Principle & Rouche's Theorem` | `(1/(2*pi*i)) * oint (f'/f) dz = N - P (counted with multiplicity)` |
| 10 | `d0ad7ed2` | `Rule` | `Logarithmic Derivative Residue` | `Res(f'/f, z_0) = +m (zero of order m) or -m (pole of order m)` |


#### P01.C02 Residues & Contour Integration Table  (leaves 11..27, 17 leaves)

| ord | key | kind | expression | residue / contour evaluation |
|---:|:---|:---|:---|:---|
| | | | **Singularity & Residue Computations** | |
| 11 | `e6bc4de8` | `Row` | `Removable singularity (lim_(z->z_0) f(z) finite)` | `Res(f, z_0) = 0` |
| 12 | `ab893fee` | `Row` | `Simple pole 1 / (z - z_0)` | `Res = 1` |
| 13 | `912d1794` | `Row` | `Double pole g(z) / (z - z_0)**2` | `Res = g'(z_0)` |
| 14 | `d83b28e6` | `Row` | `Essential singularity e**(1/z) at z = 0` | `Res = 1 (from Laurent series 1 + 1/z + 1/(2!z**2) + ...)` |
| 15 | `65f9a50f` | `Row` | `csc(z) = 1 / sin(z) at z_k = k*pi` | `Res = (-1)**k` |
| 16 | `eb866416` | `Row` | `cot(z) at z_k = k*pi` | `Res = 1` |
| | | | **Canonical Real & Complex Contours** | |
| 17 | `d7aae5c9` | `Row` | `Unit circle trig int_(0..2*pi) R(cos t, sin t) dt` | `sub z = e**(i*t), cos t = (z + 1/z)/2, sin t = (z - 1/z)/(2*i), dt = dz/(i*z) => 2*pi*i * sum_(abs(z_k)<1) Res` |
| 18 | `d872b149` | `Row` | `Rational improper int_(-inf..inf) P(x)/Q(x) dx (deg Q >= deg P + 2)` | `2*pi*i * sum_(Im(z_k)>0) Res(P/Q, z_k)` |
| 19 | `29c36fc6` | `Row` | `Fourier integral int_(-inf..inf) f(x)*e**(i*w*x) dx (w > 0)` | `2*pi*i * sum_(Im(z_k)>0) Res(f(z)*e**(i*w*z), z_k) (Jordan's lemma)` |
| 20 | `87047e46` | `Row` | `Indented P.V. Dirichlet int_(-inf..inf) sin(x)/x dx` | `Im(P.V. int e**(i*z)/z dz) = pi (half-residue at z = 0)` |
| 21 | `a9c0ce7e` | `Row` | `Keyhole branch-cut int_(0..inf) x**(a-1)/(1 + x) dx (0 < a < 1)` | `2*pi*i * Res(-1) / (1 - e**(2*pi*i*a)) = pi / sin(pi*a)` |
| 22 | `5b3e9d8a` | `Row` | `Logarithmic branch-cut int_(0..inf) ln(x) / (x**2 + a**2) dx (a > 0)` | `pi * ln(a) / (2 * a) (keyhole or upper-semicircle with indentation)` |
| 23 | `d73854a4` | `Row` | `Rectangular shift int_(-inf..inf) e**(a*x) / (1 + e**x) dx (0 < a < 1)` | `pi / sin(pi*a) (rectangle Im(z) in [0, 2*pi])` |
| 24 | `e36d603c` | `Row` | `Hankel / Dogbone contour for Gamma(z)` | `1 / Gamma(z) = (1/(2*pi*i)) * int_H e**t * t**(-z) dt (analytic continuation to all C)` |
| | | | **Series Summation & Transform Inversion** | |
| 25 | `c8bfe16c` | `Row` | `Infinite sum sum_(-inf..inf) f(n) (f(n) = O(1/n**2))` | `-sum_(poles of f) Res(pi * cot(pi*z) * f(z), z_k)` |
| 26 | `6be18275` | `Row` | `Alternating sum sum_(-inf..inf) (-1)**n * f(n)` | `-sum_(poles of f) Res(pi * csc(pi*z) * f(z), z_k)` |
| 27 | `d9558f3c` | `Row` | `Inverse Laplace Bromwich integral` | `f(t) = sum_(poles) Res(e**(s*t) * F(s), s_k) (for t > 0, closing left)` |


### Part P02 — RIEMANN SURFACES, MITTAG-LEFFLER, SOKHOTSKI-PLEMELJ, STEEPEST DESCENT & MULTIVARIABLE RESIDUES  (leaves 28..36)


#### P02.C01 Advanced Complex & Asymptotic Theorems  (leaves 28..32, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 28 | `d1bdaabb` | `Rule` | `Mittag-Leffler Pole Expansion` | `meromorphic f(z) with simple poles a_n and residues b_n decomposes as f(z) = f(0) + sum b_n*(1/(z-a_n) + 1/a_n) + entire(z)` |
| 29 | `0f45b450` | `Rule` | `Compact Riemann Surface Residue Theorem` | `sum of residues of any meromorphic 1-form omega on compact Riemann surface M equals 0` |
| 30 | `d7dd3ea5` | `Rule` | `Method of Steepest Descent (Saddle-Point)` | `deform contour through saddle z_0 (phi'(z_0)=0) along constant-Im(phi) steepest path => sqrt(2*pi/(-lambda*phi''(z_0)))*g(z_0)*e**(lambda*phi(z_0))` |
| 31 | `efa0493d` | `Rule` | `Stationary Phase Approximation` | `int g(x)*e**(i*lambda*phi(x)) dx ~ sqrt(2*pi/(lambda*abs(phi''(x_0)))) * g(x_0) * e**(i*lambda*phi(x_0) + i*sgn(phi'')*pi/4)` |
| 32 | `a21f951f` | `Rule` | `Grothendieck / Multivariable Point Residue` | `Res_z((g dz_1 ^ ... ^ dz_n)/(f_1*...*f_n)) for isolated common zero of n holomorphic functions in C**n` |


#### P02.C02 Advanced Residue & Asymptotic Table  (leaves 33..36, 4 leaves)

| ord | key | kind | expression | formula / condition |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 33 | `387f3b9b` | `Row` | `Sokhotski-Plemelj boundary values on R` | `lim_(eps->0+) 1 / (x - x_0 +- i*eps) = P.V.(1/(x - x_0)) -+ i*pi*delta(x - x_0)` |
| 34 | `cd1ebaf3` | `Row` | `Stirling's asymptotic Gamma(z + 1) via saddle point` | `sqrt(2*pi*z) * (z / e)**z * (1 + 1/(12*z) + ...)` |
| 35 | `0a972252` | `Row` | `Airy function Ai(x) asymptotics via steepest descent` | `(1 / (2*sqrt(pi)*x**(1/4))) * e**(-(2/3)*x**(3/2)) (x -> +inf)` |
| 36 | `db0911e8` | `Row` | `Darboux / singularity analysis of Taylor coefficients` | `[z**n] f(z) ~ asymptotic from dominant singularity of f(z) on circle of convergence` |


### Part P03 — FOUNDATIONS: CAUCHY THEORY, MODULUS PRINCIPLES, SINGULARITIES AND RESIDUE CALCULUS RULES  (leaves 37..280)


#### P03.C01 Core Rules  (leaves 37..86, 50 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 37 | `6dbd1a75` | `Rule` | `Cauchy-Goursat Theorem (Triangle Form)` | `f holomorphic on open D and T a closed triangle in D => oint_(boundary of T) f(z) dz = 0 (basis of all Cauchy theory, no continuity of f' needed)` |
| 38 | `d597a2e1` | `Rule` | `Cauchy Integral Formula (Values)` | `f holomorphic on and inside a positively oriented simple closed contour gamma, z_0 inside => f(z_0) = (1/(2*pi*i)) * oint_gamma f(z)/(z - z_0) dz` |
| 39 | `e6f93775` | `Rule` | `Cauchy Estimates` | `f holomorphic on abs(z - z_0) <= R with abs(f) <= M on the circle => abs(f^(n)(z_0)) <= n! * M / R**n` |
| 40 | `3811f510` | `Rule` | `Mean Value Property` | `f holomorphic on closed disk => f(z_0) = (1/(2*pi)) * integral(0..2*pi) f(z_0 + r*e**(i*t)) dt (average over any circle in the disk)` |
| 41 | `0849b877` | `Rule` | `Cauchy Integral Formula for the Disk Complement` | `f holomorphic outside gamma and at infinity, z_0 outside => (1/(2*pi*i)) oint_gamma f(z)/(z - z_0) dz = -f(z_0) + f(inf) (gamma positively oriented)` |
| 42 | `ecf7945c` | `Rule` | `Winding Number` | `Ind_gamma(a) = (1/(2*pi*i)) * oint_gamma dz/(z - a) (integer; constant on components of C minus gamma; zero on the unbounded component)` |
| 43 | `9f72c201` | `Rule` | `Homology Form of Cauchy's Theorem` | `gamma null-homologous in D (Ind_gamma(a) = 0 for all a not in D) => oint_gamma f(z) dz = 0 for f holomorphic on D` |
| 44 | `7fcc7391` | `Rule` | `Morera's Theorem` | `f continuous on open D with oint_(boundary of T) f dz = 0 for every closed triangle T in D => f holomorphic on D (converse of Cauchy-Goursat)` |
| 45 | `9b541b6d` | `Rule` | `Morera Limit Corollary` | `locally uniform limit of holomorphic functions is holomorphic (Weierstrass), and derivatives converge locally uniformly` |
| 46 | `5826f340` | `Rule` | `Liouville's Theorem: bounded entire function is constant (Cauchy estimate with n = 1: abs(f'(z_0)) <= M/R` | `0)` |
| 47 | `2c9812d6` | `Rule` | `Generalized Liouville` | `entire f with abs(f(z)) <= C*(1 + abs(z))**n is a polynomial of degree <= n` |
| 48 | `bf4ac1b3` | `Rule` | `Fundamental Theorem of Algebra` | `every nonconstant polynomial has a root in C (apply Liouville to 1/p, or the argument principle on a large circle)` |
| 49 | `9f76d282` | `Rule` | `Maximum Modulus Principle` | `f holomorphic and nonconstant on a domain D => abs(f) has no local maximum in D; on bounded D with f continuous on the closure max abs(f) is attained on the boundary` |
| 50 | `9c4227b4` | `Rule` | `Minimum Modulus Principle` | `f holomorphic on D with no zeros and nonconstant => abs(f) has no local minimum in D` |
| 51 | `18dcffc1` | `Rule` | `Phragmen-Lindelof Principle` | `f holomorphic in a sector of opening pi/alpha, abs(f) <= 1 on the boundary and abs(f(z)) <= C*e**(abs(z)**beta) with beta < alpha => abs(f) <= 1 inside` |
| 52 | `fc6a0aaf` | `Rule` | `Schwarz Lemma` | `f holomorphic on the unit disk with f(0) = 0 and abs(f) <= 1 => abs(f(z)) <= abs(z) and abs(f'(0)) <= 1 (equality iff f is a rotation)` |
| 53 | `3f4a0ac7` | `Rule` | `Open Mapping Theorem` | `nonconstant holomorphic f maps open sets to open sets (local form w = z**m after a change of coordinates)` |
| 54 | `de85a72d` | `Rule` | `Identity Theorem` | `holomorphic f on a domain with zeros accumulating at a point of D is identically zero (zeros of nonzero f are isolated with finite order)` |
| 55 | `a5712feb` | `Rule` | `Laurent Coefficient Formula` | `c_n = (1/(2*pi*i)) * oint f(z)/(z - z_0)**(n+1) dz on a circle in the annulus r < abs(z - z_0) < R; expansion unique in each annulus` |
| 56 | `9ac87280` | `Rule` | `Principal Part` | `sum_(n<0) c_n*(z - z_0)**n; f minus principal part is holomorphic in the full disk; Res(f, z_0) = c_(-1)` |
| 57 | `110ec49f` | `Rule` | `Riemann Removable Singularity Theorem: f holomorphic and bounded on a punctured disk => singularity removable (f(z)*(z - z_0)` | `0 suffices)` |
| 58 | `b8ff1656` | `Rule` | `Pole Criterion: abs(f(z))` | `inf as z -> z_0 iff z_0 is a pole; order m = least integer with (z - z_0)**m * f(z) bounded` |
| 59 | `79ee6f10` | `Rule` | `Casorati-Weierstrass Theorem` | `near an essential singularity the image of every punctured neighborhood is dense in C` |
| 60 | `2dbc1f7d` | `Rule` | `Great Picard Theorem` | `near an essential singularity f takes every complex value infinitely often with at most one exception` |
| 61 | `29cd1049` | `Rule` | `Zero of Order m` | `f(z) = (z - z_0)**m * g(z), g(z_0) != 0; then 1/f has a pole of order m and f'/f = m/(z - z_0) + holomorphic` |
| 62 | `e1489b5e` | `Rule` | `Meromorphic Function` | `holomorphic except isolated poles; on the Riemann sphere a meromorphic function is rational; entire with a pole (or removable) at infinity is a polynomial` |
| 63 | `3ec42398` | `Rule` | `Isolated Singularity at Infinity` | `f(z) has the type (removable, pole of order m, essential) of f(1/w) at w = 0; Laurent expansion in abs(z) > R` |
| 64 | `70f01ead` | `Rule` | `Residue Linearity` | `Res(a*f + b*g, z_0) = a*Res(f, z_0) + b*Res(g, z_0)` |
| 65 | `c6563013` | `Rule` | `Residue of a Derivative` | `Res(f', z_0) = 0 for any f meromorphic at z_0 (the derivative has no 1/z term)` |
| 66 | `5552aa2a` | `Rule` | `Residue of Logarithmic Derivative Product` | `Res(g*f'/f, z_0) = ord_(z_0)(f) * g(z_0) for g holomorphic at z_0` |
| 67 | `cc4edc60` | `Rule` | `Residue Change of Variables` | `Res_(z=a)[ f(h(z)) * h'(z) ] = ord_a(h - h(a)) * Res_(w=h(a)) f(w) for h holomorphic and nonconstant near a` |
| 68 | `54510df8` | `Rule` | `Residue at a Pole of Order m (Derivative Form)` | `f(z) = g(z)/(z - a)**m with g holomorphic => Res(f, a) = g^(m-1)(a)/(m - 1)!` |
| 69 | `699fc559` | `Rule` | `Residue at a Double Pole` | `Res(g/(z - a)**2, a) = g'(a); for f with double pole use lim_(z->a) d/dz [ (z - a)**2 * f(z) ]` |
| 70 | `b1b3fb04` | `Rule` | `Residue at a Triple Pole` | `Res(g/(z - a)**3, a) = g''(a)/2` |
| 71 | `39ce2e04` | `Rule` | `Residue of g/f at a Simple Zero of f` | `Res(g/f, a) = g(a)/f'(a)` |
| 72 | `04ffb359` | `Rule` | `Residue of g/f at a Double Zero of f` | `Res(g/f, a) = 2*g'(a)/f''(a) - 2*g(a)*f'''(a)/(3*f''(a)**2)` |
| 73 | `7a9e3b8b` | `Rule` | `Residue of 1/f at a Double Zero of f` | `Res(1/f, a) = -2*f'''(a)/(3*f''(a)**2)` |
| 74 | `5a37fbc4` | `Rule` | `Residue of 1/f at a Triple Zero of f` | `with f = c_3*w**3 + c_4*w**4 + c_5*w**5 + ... (w = z - a, c_3 != 0), Res(1/f, a) = (c_4**2 - c_3*c_5)/c_3**3` |
| 75 | `c07fa198` | `Rule` | `Residue via Laurent Division` | `for f = A(z)/B(z) with B(z) = b_m*(z - a)**m + b_(m+1)*(z - a)**(m+1) + ... compute 1/B as a power series (long division) and multiply by A` |
| 76 | `4d98ca71` | `Rule` | `Quotient Rule for Simple Poles in Products` | `if f has a simple pole at a with residue r and g is holomorphic at a, then Res(f*g, a) = r*g(a)` |
| 77 | `7d9f865a` | `Rule` | `Product of Two Simple Poles at the Same Point` | `Res(f*g, a) with f = r_f/(z - a) + F, g = r_g/(z - a) + G equals r_f*G(a) + r_g*F(a)` |
| 78 | `4c88f6a3` | `Rule` | `Residue of a Rational Function (Partial Fractions)` | `R(z) = polynomial + sum_(a, k) A_(a,k)/(z - a)**k, Res(R, a) = A_(a,1)` |
| 79 | `85dad106` | `Rule` | `Sum of Finite Residues of a Rational Function` | `sum_a Res(P/Q, a) = lim_(z->inf) z*P(z)/Q(z) = (leading coefficient of P)/(leading coefficient of Q) when deg Q = deg P + 1, and 0 when deg Q >= deg P + 2` |
| 80 | `403579db` | `Rule` | `Residue Theorem Proof Idea` | `excise disjoint small circles around the poles, apply Cauchy's theorem on the multiply connected domain, and use oint (z - a)**n dz = 2*pi*i*delta_(n,-1)` |
| 81 | `7b90eb85` | `Rule` | `Residue Theorem on the Riemann Sphere` | `for f meromorphic on C_hat with finitely many poles, sum over all poles (including infinity) of Res(f dz) = 0` |
| 82 | `44a4dbf3` | `Rule` | `Residue at Infinity via Coefficients` | `for f(z) = sum_n c_n*z**n in abs(z) > R, Res(f, inf) = -c_(-1); the integral over a large positively oriented circle equals -2*pi*i*Res(f, inf)` |
| 83 | `c2607b74` | `Rule` | `Large Circle Integral` | `for f holomorphic outside a compact set, (1/(2*pi*i)) oint_(abs(z)=R) f dz = c_(-1) = -Res(f, inf) (R large)` |
| 84 | `b599c731` | `Rule` | `Residue of f(z) at Zero from Taylor Coefficient` | `Res(f(z)/z**(n+1), 0) = f^(n)(0)/n! = [z**n] f(z)` |
| 85 | `2437ed79` | `Rule` | `Residue Integration by Parts` | `for formal Laurent series Res(f*g') = -Res(f'*g) (follows from Res of a derivative = 0)` |
| 86 | `4f4456d5` | `Rule` | `Cauchy Principal Value of a Closed Contour with Pole on It` | `indenting by a small arc of angle theta gives Res contribution i*theta*Res (half-residue theta = pi)` |


#### P03.C02 Laurent and Taylor Expansion Table  (leaves 87..120, 34 leaves)

| ord | key | kind | expression | result and conditions |
|---:|:---|:---|:---|:---|
| | | | **Laurent and Taylor expansions at 0 (principal parts give residues)** | |
| 87 | `96378bce` | `Row` | `1/sin(z)` | `1/z + z/6 + 7*z**3/360 + 31*z**5/15120 + ... (0 < abs(z) < pi)` |
| 88 | `f79a17a6` | `Row` | `cot(z)` | `1/z - z/3 - z**3/45 - 2*z**5/945 - z**7/4725 - ... (0 < abs(z) < pi)` |
| 89 | `e98fed80` | `Row` | `1/sin(z)**2` | `1/z**2 + 1/3 + z**2/15 + 2*z**4/189 + ... (0 < abs(z) < pi)` |
| 90 | `4242afd5` | `Row` | `tan(z)` | `z + z**3/3 + 2*z**5/15 + 17*z**7/315 + ... (abs(z) < pi/2)` |
| 91 | `82a15bcf` | `Row` | `sec(z)` | `1 + z**2/2 + 5*z**4/24 + 61*z**6/720 + ... (abs(z) < pi/2); coefficients E_(2k)/(2k)! with \|E\|` |
| 92 | `ed7c6da3` | `Row` | `sech(z)` | `1 - z**2/2 + 5*z**4/24 - 61*z**6/720 + ... (abs(z) < pi/2); sum_n E_n*z**n/n!` |
| 93 | `71fe4d05` | `Row` | `1/(e**z - 1)` | `1/z - 1/2 + z/12 - z**3/720 + z**5/30240 - ... (0 < abs(z) < 2*pi); sum_n B_n*z**(n-1)/n!` |
| 94 | `85e69e76` | `Row` | `z/(e**z - 1)` | `sum_(n>=0) B_n*z**n/n! = 1 - z/2 + z**2/12 - z**4/720 + ... (abs(z) < 2*pi)` |
| 95 | `b91c3618` | `Row` | `coth(z)` | `1/z + z/3 - z**3/45 + 2*z**5/945 - ... (0 < abs(z) < pi)` |
| 96 | `aa10b940` | `Row` | `1/sinh(z)` | `1/z - z/6 + 7*z**3/360 - 31*z**5/15120 + ...` |
| 97 | `0f73fd79` | `Row` | `z/sin(z)` | `1 + z**2/6 + 7*z**4/360 + 31*z**6/15120 + ... (removable at 0)` |
| 98 | `ea515fd4` | `Row` | `1/(1 - cos(z))` | `2/z**2 + 1/6 + z**2/120 + ... (0 < abs(z) < 2*pi)` |
| 99 | `fbf4593c` | `Row` | `1/(z - sin(z))` | `6/z**3 + 3/(10*z) + 11*z/1400 + ... (punctured disk up to the nearest nonzero root of z = sin(z))` |
| 100 | `7bf4db4d` | `Row` | `e**(1/z)` | `sum_(n>=0) z**(-n)/n! (0 < abs(z) < inf): infinitely many negative powers` |
| 101 | `0f968d5f` | `Row` | `1/(1 - z)*e**(1/z) principal part check, 0 < abs(z) < 1` | `coefficient of z**(-n) is sum_(m>=n) 1/m!` |
| 102 | `1bde26c7` | `Row` | `Gamma(z)` | `1/z - gamma_E + (gamma_E**2/2 + pi**2/12)*z + ... (0 < abs(z) < 1)` |
| 103 | `4adc1947` | `Row` | `Gamma(z) near z = -n` | `(-1)**n/n! * (1/(z + n) + psi(n + 1) + O(z + n)), psi(n + 1) = -gamma_E + H_n` |
| 104 | `0d830163` | `Row` | `1/Gamma(z)` | `z + gamma_E*z**2 + (gamma_E**2/2 - pi**2/12)*z**3 + ... (entire)` |
| 105 | `a46f1709` | `Row` | `psi(z) = Gamma'(z)/Gamma(z)` | `-1/z - gamma_E + zeta(2)*z - zeta(3)*z**2 + ... (0 < abs(z) < 1)` |
| 106 | `f55b21d6` | `Row` | `ln(Gamma(1 + z))` | `-gamma_E*z + sum_(k>=2) (-1)**k*zeta(k)*z**k/k (abs(z) < 1)` |
| 107 | `c86940c3` | `Row` | `zeta(s) at s = 1` | `1/(s - 1) + gamma_E - gamma_1*(s - 1) + ... (Stieltjes constants gamma_n; gamma_1 = -0.0728158...)` |
| 108 | `0425f4e0` | `Row` | `1/cos(z) near z = pi/2` | `-1/(z - pi/2) - (z - pi/2)/6 - 7*(z - pi/2)**3/360 - ...` |
| 109 | `77332358` | `Row` | `pi*cot(pi*z)` | `1/z - 2*sum_(k>=1) zeta(2*k)*z**(2*k-1) (0 < abs(z) < 1)` |
| 110 | `a213d0c1` | `Row` | `pi/sin(pi*z)` | `1/z + 2*sum_(k>=1) (1 - 2**(1-2*k))*zeta(2*k)*z**(2*k-1) (0 < abs(z) < 1)` |
| 111 | `86c14caf` | `Row` | `pi**2/sin(pi*z)**2` | `1/z**2 + 2*sum_(k>=1) (2*k - 1)*zeta(2*k)*z**(2*k-2) = 1/z**2 + pi**2/3 + pi**4*z**2/15 + ...` |
| 112 | `a09c9161` | `Row` | `Weierstrass wp(z; g_2, g_3)` | `1/z**2 + g_2*z**2/20 + g_3*z**4/28 + g_2**2*z**6/1200 + ... (0 < abs(z) < smallest lattice vector)` |
| 113 | `f3cf26dc` | `Row` | `Weierstrass zeta_W(z)` | `1/z - g_2*z**3/60 - g_3*z**5/140 - ...` |
| 114 | `b165e437` | `Row` | `J_0(1/z)` | `sum_(k>=0) (-1)**k/(4**k*(k!)**2) * z**(-2*k) (essential singularity at 0)` |
| 115 | `f6e34932` | `Row` | `(1 + z)**a (binomial series)` | `sum_(n>=0) binom(a, n)*z**n (abs(z) < 1)` |
| 116 | `3519c9ec` | `Row` | `ln(1 + z)` | `sum_(n>=1) (-1)**(n+1)*z**n/n (abs(z) < 1)` |
| 117 | `36e1c983` | `Row` | `arctan(z)` | `z - z**3/3 + z**5/5 - ... (abs(z) < 1)` |
| 118 | `c19c2f96` | `Row` | `1/(1 - z - z**2) (Fibonacci)` | `sum_(n>=0) F_(n+1) z**n (abs(z) < 1/phi)` |
| 119 | `6e95ec02` | `Row` | `(1 - sqrt(1 - 4*z))/(2*z) (Catalan)` | `sum_(n>=0) C_n z**n, C_n = binom(2n, n)/(n + 1) (abs(z) < 1/4)` |
| 120 | `068450f8` | `Row` | `1/sqrt(1 - 4*z)` | `sum_(n>=0) binom(2n, n) z**n (abs(z) < 1/4)` |


#### P03.C03 Residues of Standard Functions Table  (leaves 121..280, 160 leaves)

| ord | key | kind | expression | result and conditions |
|---:|:---|:---|:---|:---|
| | | | **Residues of rational functions** | |
| 121 | `cb2caff9` | `Row` | `1/(z**2 + 1) at z = i` | `Res = 1/(2*i) = -i/2` |
| 122 | `4ec4f684` | `Row` | `1/(z**2 + 1) at z = -i` | `Res = -1/(2*i) = i/2` |
| 123 | `b717d974` | `Row` | `1/(z**2 + a**2) at z = i*a (a > 0)` | `Res = 1/(2*i*a)` |
| 124 | `dc180e01` | `Row` | `1/(z**2 - a**2) at z = +-a (a != 0)` | `Res = +-1/(2*a)` |
| 125 | `0d614179` | `Row` | `1/(z - a)**m at z = a (m >= 2)` | `Res = 0 (only m = 1 gives 1)` |
| 126 | `346ef55a` | `Row` | `1/((z - a)*(z - b)) at z = a (a != b)` | `Res = 1/(a - b)` |
| 127 | `44208433` | `Row` | `1/(z*(z - 1)) at z = 0 and at z = 1` | `Res = -1 and +1 (sum 0)` |
| 128 | `1ccfa0d7` | `Row` | `1/(z**2*(z - 1)) at z = 0` | `Res = -1 (Laurent -1/z**2 - 1/z - 1 - ...)` |
| 129 | `1bcf9f44` | `Row` | `1/(z**2*(z - 1)) at z = 1` | `Res = 1` |
| 130 | `73970195` | `Row` | `1/(z**n + 1) at z_k = e**(i*(2*k+1)*pi/n)` | `Res = -z_k/n` |
| 131 | `8858f962` | `Row` | `1/(z**n - 1) at z_k = e**(2*pi*i*k/n)` | `Res = z_k/n` |
| 132 | `bc124795` | `Row` | `1/(z**4 + 1) at z = e**(i*pi/4)` | `Res = -e**(i*pi/4)/4 = -(1 + i)/(4*sqrt(2))` |
| 133 | `d7c1bf0b` | `Row` | `1/(z**2 + 1)**2 at z = i` | `Res = -i/4` |
| 134 | `7b2f5636` | `Row` | `1/(z**2 + a**2)**2 at z = i*a` | `Res = -i/(4*a**3)` |
| 135 | `40ca33f6` | `Row` | `1/(z**2 + 1)**3 at z = i` | `Res = -3*i/16` |
| 136 | `9f48a64f` | `Row` | `1/(z**2 + a**2)**3 at z = i*a` | `Res = -3*i/(16*a**5)` |
| 137 | `29a32fc0` | `Row` | `z/(z**2 + 1)**2 at z = i` | `Res = 0 (double pole, g = z/(z + i)**2 has g'(i) = 0)` |
| 138 | `29e00870` | `Row` | `z**2/(z**2 + 1)**2 at z = i` | `Res = -i/4` |
| 139 | `96930f14` | `Row` | `z**2/(z**4 + 1) at z = e**(i*pi/4)` | `Res = z_k**2/(4*z_k**3) = 1/(4*z_k) = e**(-i*pi/4)/4` |
| 140 | `7af66403` | `Row` | `z/((z - 1)*(z - 2)*(z - 3)) at z = 2` | `Res = 2/((2 - 1)*(2 - 3)) = -2` |
| 141 | `5e687891` | `Row` | `P(z)/Q(z), simple zero z_0 of Q with distinct roots` | `Res = P(z_0)/Q'(z_0); for Q = prod (z - z_j): Res = P(z_0)/prod_(j != 0) (z_0 - z_j)` |
| 142 | `2ff194a6` | `Row` | `1/(z**3*(z + 1)) at z = 0` | `Res = 1 (from 1/z**3 * (1 - z + z**2 - ...))` |
| 143 | `9c952934` | `Row` | `1/(z**3*(z + 1)) at z = -1` | `Res = -1` |
| 144 | `e277df1d` | `Row` | `1/(z**2*(z**2 + 1)) at z = 0` | `Res = 0 (even function)` |
| 145 | `0aecf498` | `Row` | `1/(z*(z**2 + 1)) at z = 0, i, -i` | `Res = 1, -1/2, -1/2 (sum 0)` |
| 146 | `285a5b13` | `Row` | `z**2/((z - 1)**2*(z + 2)) at z = 1` | `Res = d/dz[z**2/(z + 2)] at 1 = (2*z*(z + 2) - z**2)/(z + 2)**2 = 5/9` |
| 147 | `d0c544ef` | `Row` | `1/(z**2 - 2*z + 2) at z = 1 + i` | `Res = 1/(2*i) = -i/2 (roots 1 +- i)` |
| 148 | `af440599` | `Row` | `1/(z**3 + 1) at z = -1` | `Res = 1/(3*z**2) = 1/3` |
| 149 | `0d34739b` | `Row` | `(z**2 + 1)/(z**3 - z) at z = 0, 1, -1` | `Res = -1, 1, 1 (partial fractions -1/z + 1/(z-1) + 1/(z+1))` |
| 150 | `bf57aefd` | `Row` | `1/(1 - z)**2 * 1/z at z = 1` | `Res = -1 (d/dz of 1/z at 1)` |
| | | | **Residues of exponential, trigonometric, hyperbolic functions (essential and pole cases)** | |
| 151 | `ea632a1d` | `Row` | `e**z / z at z = 0` | `Res = 1` |
| 152 | `1e60c030` | `Row` | `e**z / z**n at z = 0 (n >= 1)` | `Res = 1/(n - 1)!` |
| 153 | `3838e098` | `Row` | `e**(a*z) / z**n at z = 0 (n >= 1)` | `Res = a**(n-1)/(n - 1)!` |
| 154 | `fdb2becb` | `Row` | `e**(1/z) at z = 0` | `Res = 1` |
| 155 | `e959eddb` | `Row` | `e**(a/z) at z = 0` | `Res = a (all of Laurent: sum a**k / (k! z**k))` |
| 156 | `0d277271` | `Row` | `e**(1/z**2) at z = 0` | `Res = 0 (only even negative powers)` |
| 157 | `b57dc413` | `Row` | `z**n * e**(1/z) at z = 0 (n >= 0)` | `Res = 1/(n + 1)!` |
| 158 | `00e49b91` | `Row` | `e**(1/z)/(1 - z) at z = 0 (disk abs(z) < 1)` | `Res = e - 1 (sum_(m>=1) 1/m!)` |
| 159 | `673646f6` | `Row` | `e**(z + 1/z) at z = 0` | `Res = I_1(2) = 1.5906368546... (generating function of I_n)` |
| 160 | `c5d622ea` | `Row` | `sin(1/z) at z = 0` | `Res = 1` |
| 161 | `eca28bab` | `Row` | `cos(1/z) at z = 0` | `Res = 0` |
| 162 | `25d510fa` | `Row` | `z**2 * sin(1/z) at z = 0` | `Res = -1/6` |
| 163 | `e249aedc` | `Row` | `sin(1/z)/(1 - z) at z = 0 (disk abs(z) < 1)` | `Res = sum_(k>=0) (-1)**k/(2*k + 1)! = sin(1)` |
| 164 | `3efd2ff1` | `Row` | `cos(1/z)/(1 - z) at z = 0 (disk abs(z) < 1)` | `Res = sum_(k>=1) (-1)**k/(2*k)! = cos(1) - 1` |
| 165 | `dee32ca6` | `Row` | `e**(i*w*z)/(z**2 + 1) at z = i (w real)` | `Res = e**(-w)/(2*i)` |
| 166 | `936e80eb` | `Row` | `e**(i*w*z)/(z**2 + a**2) at z = i*a (a > 0)` | `Res = e**(-a*w)/(2*i*a)` |
| 167 | `cee0217b` | `Row` | `e**(z)/(z*(z - 1)) at z = 0 and z = 1` | `Res = -1 and e` |
| 168 | `2f1accf3` | `Row` | `e**z/(z**2 + 1) at z = i` | `Res = e**i/(2*i) = (sin 1 - i*cos 1)/2` |
| 169 | `ab5a99e4` | `Row` | `1/(z - sin(z)) at z = 0` | `Res = 3/10 (z - sin z = z**3/6 - z**5/120 + ...)` |
| 170 | `974a99b6` | `Row` | `1/(z**2*(e**z - 1)) at z = 0` | `Res = B_2/2! = 1/12` |
| 171 | `42d19e3c` | `Row` | `1/(e**z - 1) at z = 2*pi*i*k (k integer)` | `Res = 1` |
| 172 | `5e423f19` | `Row` | `1/(e**z + 1) at z = i*pi*(2*k + 1)` | `Res = -1` |
| 173 | `5bb2154c` | `Row` | `e**(a*z)/(1 + e**z) at z = i*pi (0 < a < 1)` | `Res = -e**(i*pi*a)` |
| 174 | `ab436573` | `Row` | `1/(e**z - 1)**2 at z = 0` | `Res = -1 (1/z**2 - 1/z + 5/12 - ...)` |
| 175 | `62283236` | `Row` | `z/(e**z - 1) at z = 0` | `removable: Res = 0, value 1` |
| 176 | `d0974836` | `Row` | `1/(z*(e**z - 1)) at z = 0` | `Res = B_1 = -1/2` |
| 177 | `d1cdf09b` | `Row` | `1/(z**3*(e**z - 1)) at z = 0` | `Res = B_3/3! = 0` |
| 178 | `f82713d8` | `Row` | `1/(z**4*(e**z - 1)) at z = 0` | `Res = B_4/4! = -1/720` |
| 179 | `127f9fe8` | `Row` | `e**(t*z)/(z**2*(e**z - 1)) at z = 0 (Bernoulli polynomial)` | `Res = B_2(t)/2! = (t**2 - t + 1/6)/2` |
| 180 | `ec763a41` | `Row` | `e**(t*z)/(z*(e**z - 1)) at z = 0` | `Res = B_1(t) = t - 1/2` |
| 181 | `02ef2ded` | `Row` | `tan(z) at z = (k + 1/2)*pi` | `Res = -1` |
| 182 | `07f7bb60` | `Row` | `cot(z) at z = k*pi (k integer)` | `Res = 1` |
| 183 | `b5c42227` | `Row` | `sec(z) at z = (k + 1/2)*pi` | `Res = (-1)**(k+1)` |
| 184 | `ec9dcbe6` | `Row` | `sec(z) at z = 3*pi/2 (k = 1)` | `Res = +1` |
| 185 | `42135fdf` | `Row` | `csc(z) at z = k*pi` | `Res = (-1)**k` |
| 186 | `e2ae5d94` | `Row` | `tanh(z) at z = i*pi*(k + 1/2)` | `Res = 1` |
| 187 | `f23debd7` | `Row` | `coth(z) at z = i*pi*k` | `Res = 1` |
| 188 | `1e560cbe` | `Row` | `csch(z) at z = i*pi*k` | `Res = (-1)**k` |
| 189 | `408fcd76` | `Row` | `sech(z) at z = i*pi*(k + 1/2)` | `Res = -i*(-1)**k` |
| 190 | `3fb07653` | `Row` | `pi*cot(pi*z) at z = n (integer)` | `Res = 1` |
| 191 | `a483edc9` | `Row` | `pi/sin(pi*z) at z = n` | `Res = (-1)**n` |
| 192 | `be49a534` | `Row` | `pi*tan(pi*z) at z = n + 1/2` | `Res = -1` |
| 193 | `ad44f72f` | `Row` | `pi/cos(pi*z) at z = n + 1/2` | `Res = (-1)**(n+1)` |
| 194 | `aa0390ab` | `Row` | `pi*cot(pi*z)/z**2 at z = 0` | `Res = -2*zeta(2) = -pi**2/3 (pi*cot(pi*z) = 1/z - 2*sum_(k>=1) zeta(2k)*z**(2k-1))` |
| 195 | `95175e3d` | `Row` | `pi*cot(pi*z)/z**(2k) at z = 0` | `Res = -2*zeta(2*k) (k >= 1)` |
| 196 | `2a00cf61` | `Row` | `cot(z)/z**2 at z = 0` | `Res = -1/3` |
| 197 | `08211171` | `Row` | `cot(z)/z at z = 0` | `Res = 0 (1/z**2 - 1/3 - ...)` |
| 198 | `b323c573` | `Row` | `cot(z)/z**4 at z = 0` | `Res = -1/45` |
| 199 | `46583245` | `Row` | `cot(z)/z**6 at z = 0` | `Res = -2/945` |
| 200 | `1efc920e` | `Row` | `1/sin(z)**2 at z = k*pi` | `Res = 0 (double pole with Laurent 1/(z - k*pi)**2 + 1/3 + ...)` |
| 201 | `80c53655` | `Row` | `1/(z*sin(z)) at z = 0` | `Res = 0 (1/z**2 + 1/6 + ...)` |
| 202 | `c664cbd5` | `Row` | `1/(z**2*sin(z)) at z = 0` | `Res = 1/6` |
| 203 | `39fa2bf7` | `Row` | `1/(z**4*sin(z)) at z = 0` | `Res = 7/360 (1/sin z = 1/z + z/6 + 7*z**3/360 + ...)` |
| 204 | `c5e1a402` | `Row` | `1/(z**5*sin(z)) at z = 0` | `Res = 0 (1/sin z is odd, so 1/(z**5 sin z) is even)` |
| 205 | `b065e7a0` | `Row` | `1/(z**3*sin(z)) at z = 0` | `Res = 0 (1/z**4 + 1/(6*z**2) + 7/360 + ...)` |
| 206 | `353b9621` | `Row` | `1/sin(z)**3 at z = 0` | `Res = 1/2 (1/z**3 + 1/(2z) + ...)` |
| 207 | `4ea4c3d3` | `Row` | `cos(z)/sin(z)**2 at z = 0` | `Res = 0 (cos/sin**2 = -d/dz(1/sin z) is a derivative, so no 1/z term)` |
| 208 | `f7fa8f2c` | `Row` | `1/(1 - cos(z)) at z = 0` | `Res = 0 (even function 2/z**2 + 1/6 + ...)` |
| 209 | `76a9772a` | `Row` | `1/(z*(1 - cos z)) at z = 0` | `Res = 1/6 (2/z**3 + 1/(6z) + ...)` |
| 210 | `98dc6aa8` | `Row` | `1/(z**2*cos(z)) at z = pi/2` | `Res = -1/(z**2*sin(z)) at pi/2 = -4/pi**2` |
| 211 | `cd5df66e` | `Row` | `tan(z)/z**2 at z = 0` | `Res = 1 (1/z + z/3 + ...)` |
| 212 | `e0f22f5c` | `Row` | `tan(z)/z**4 at z = 0` | `Res = 1/3` |
| 213 | `dfb72b47` | `Row` | `z/sin(z)**2 at z = 0` | `Res = 1 (z/sin**2 z = 1/z + z/3 + ...)` |
| 214 | `0d44f26b` | `Row` | `1/(sin(z)*cos(z)) at z = 0 (equals 2/sin(2z))` | `Res = 1` |
| 215 | `73d5eb1f` | `Row` | `sin(z)/z**4 at z = 0` | `Res = -1/6` |
| 216 | `5b3382cb` | `Row` | `cos(z)/z**3 at z = 0` | `Res = -1/2` |
| 217 | `a14e88bd` | `Row` | `sinh(z)/z**4 at z = 0` | `Res = 1/6` |
| 218 | `c35b979d` | `Row` | `sech(z)/z**3 at z = 0` | `Res = E_2/2! = -1/2 (sech z = 1 - z**2/2 + 5*z**4/24 - ...)` |
| 219 | `a6c28417` | `Row` | `sech(z)/z**5 at z = 0` | `Res = E_4/4! = 5/24` |
| 220 | `4f45e70d` | `Row` | `1/(z**2 + 1) * 1/(e**z + 1) at z = i` | `Res = 1/(2*i*(e**i + 1))` |
| | | | **Residues of Gamma, Beta, zeta, digamma and related special functions** | |
| 221 | `8b2da11b` | `Row` | `Gamma(z) at z = -n (n = 0, 1, 2, ...)` | `Res = (-1)**n/n!` |
| 222 | `d546ef7d` | `Row` | `Gamma(z) at z = 0` | `Res = 1` |
| 223 | `7eb22705` | `Row` | `Gamma(z) at z = -1` | `Res = -1` |
| 224 | `7cb223df` | `Row` | `Gamma(z) at z = -3` | `Res = -1/6` |
| 225 | `b5f427a2` | `Row` | `Gamma(z + a) at z = -a - n` | `Res = (-1)**n/n!` |
| 226 | `34e153e9` | `Row` | `Gamma(2*z) at z = -n/2` | `Res = (-1)**n/(2*n!)` |
| 227 | `25c0d214` | `Row` | `Gamma(z)*Gamma(1 - z) = pi/sin(pi*z) at z = n` | `Res = (-1)**n` |
| 228 | `db3c5eec` | `Row` | `Gamma(z)*Gamma(a - z) at z = -n (a not a nonpositive integer)` | `Res = (-1)**n*Gamma(a + n)/n!` |
| 229 | `2317ee0f` | `Row` | `Beta function B(z, a) = Gamma(z)*Gamma(a)/Gamma(z + a) at z = -n` | `Res = (-1)**n * (a - 1)*(a - 2)*...*(a - n)/n! = (-1)**n * binom(a - 1, n)` |
| 230 | `c95e8ef5` | `Row` | `Gamma(z)**2 at z = 0` | `Res = -2*gamma_E (Gamma = 1/z - gamma_E + ...)` |
| 231 | `339b867d` | `Row` | `Gamma(z)*x**(-z) at z = -n (x > 0)` | `Res = (-1)**n * x**n/n! (Mellin-Barnes residues)` |
| 232 | `c76f8500` | `Row` | `Gamma(z)*Gamma(a - z)*x**(-z) at z = -n` | `Res = (-1)**n*Gamma(a + n)*x**n/n!` |
| 233 | `926f3e61` | `Row` | `Gamma(z)/Gamma(z + a) at z = -n` | `Res = (-1)**n/(n!*Gamma(a - n)) (simple poles unless a - n in {0, -1, ...})` |
| 234 | `0d830163` | `Row` | `1/Gamma(z)` | `entire: no poles, zeros at 0, -1, -2, ... and Res = 0 everywhere` |
| 235 | `4a5eafa0` | `Row` | `digamma psi(z) = Gamma'(z)/Gamma(z) at z = -n` | `Res = -1 (n = 0, 1, 2, ...)` |
| 236 | `361e4b30` | `Row` | `trigamma psi'(z) at z = -n` | `Res = 0 (principal part 1/(z + n)**2 + regular)` |
| 237 | `0b8865e6` | `Row` | `psi(z)*Gamma(z) = Gamma'(z) at z = 0` | `Res = 0 (psi*Gamma = Gamma'; Laurent -1/z**2 + 0/z + ...)` |
| 238 | `ba0a54af` | `Row` | `Gamma'(z) at z = -n` | `Res = 0 (double pole, derivative of (-1)**n/(n!(z+n)))` |
| 239 | `c86940c3` | `Row` | `zeta(s) at s = 1` | `Res = 1 (zeta(s) = 1/(s - 1) + gamma_E + ...)` |
| 240 | `51212282` | `Row` | `zeta(s)*Gamma(s) at s = 1` | `Res = 1 (Gamma(1) = 1)` |
| 241 | `c30c16d0` | `Row` | `zeta(s)*Gamma(s) at s = -n` | `Res = (-1)**n*zeta(-n)/n! = B_(n+1)/(n + 1)! (with B_1 = -1/2): -1/2, 1/12, 0, -1/720, ...` |
| 242 | `8d17badb` | `Row` | `zeta'(s)/zeta(s) at s = 1` | `Res = -1 (simple pole of zeta gives log-derivative residue -1)` |
| 243 | `dfb6105d` | `Row` | `zeta'(s)/zeta(s) at a zero rho of multiplicity m` | `Res = +m (nontrivial zeros rho, trivial zeros -2*n with m = 1)` |
| 244 | `5b0c7233` | `Row` | `-zeta'(s)/zeta(s) * x**s/s at s = 1` | `Res = x (leading term of the explicit formula for psi(x) = sum_(n<=x) Lambda(n))` |
| 245 | `5a0c70a0` | `Row` | `-zeta'(s)/zeta(s) * x**s/s at s = 0` | `Res = -zeta'(0)/zeta(0) = -ln(2*pi)` |
| 246 | `20b74746` | `Row` | `-zeta'(s)/zeta(s) * x**s/s at s = rho (nontrivial zero)` | `Res = -x**rho/rho (zero of multiplicity m contributes -m*x**rho/rho)` |
| 247 | `5aa4abe5` | `Row` | `Gamma(s)*zeta(s)*x**(-s) at s = 1` | `Res = 1/x (the 1/(e**x - 1) ~ 1/x behavior)` |
| 248 | `c57b64da` | `Row` | `Gamma(s/2)*pi**(-s/2)*zeta(s) = Lambda(s) at s = 0, 1` | `Res = -1, +1 (simple poles; Lambda(s) = Lambda(1 - s))` |
| | | | **Residues of Bessel, theta and elliptic functions** | |
| 249 | `19af2dae` | `Row` | `J_0(z)/z at z = 0` | `Res = 1` |
| 250 | `58a0ccad` | `Row` | `J_1(z)/z**2 at z = 0` | `Res = 1/2` |
| 251 | `f673c5af` | `Row` | `J_n(z)/z**(n+1) at z = 0 (integer n >= 0)` | `Res = 1/(2**n*n!)` |
| 252 | `41132a51` | `Row` | `J_1(1/z) at z = 0 (essential)` | `Res = 1/2` |
| 253 | `ec63f134` | `Row` | `J_0(1/z) at z = 0 (essential)` | `Res = 0 (only even negative powers)` |
| 254 | `5628beb4` | `Row` | `e**((x/2)*(t - 1/t)) at t = 0 (generating function of J_n)` | `Res_(t=0) t**(-n-1)*e**((x/2)*(t - 1/t)) = J_n(x) (Schlaefli-Laurent)` |
| 255 | `5d588be9` | `Row` | `e**((x/2)*(t + 1/t)) at t = 0 (generating function of I_n)` | `Res_(t=0) t**(-n-1)*e**((x/2)*(t + 1/t)) = I_n(x)` |
| 256 | `383e1d81` | `Row` | `Hankel function H_n^(1)(z), Neumann Y_n(z) at z = 0` | `not an isolated singularity: logarithmic branch point (Y_0 ~ (2/pi)*ln(z/2)), no residue defined; use a cut` |
| 257 | `48b14215` | `Row` | `K_nu(z) at z = 0` | `branch point z**(-nu) / ln z (nu integer): residue undefined; K_nu is analytic on C minus (-inf, 0]` |
| 258 | `d48bb417` | `Row` | `Weierstrass wp(z) at z = 0` | `Res = 0 (double pole 1/z**2; wp(z) = 1/z**2 + g_2*z**2/20 + g_3*z**4/28 + ...)` |
| 259 | `a0127a74` | `Row` | `wp'(z) at z = 0` | `Res = 0 (triple pole -2/z**3)` |
| 260 | `b6962db8` | `Row` | `Weierstrass zeta zeta_W(z) at lattice points` | `Res = 1 (zeta_W' = -wp)` |
| 261 | `2b12cf01` | `Row` | `Jacobi sn(u, k) at u = i*K'` | `Res = 1/k (sn is odd; at 2K + iK' the residue is -1/k)` |
| 262 | `10dcc631` | `Row` | `Jacobi cn(u, k) at u = i*K'` | `Res = -i/k (at 2K + iK' the residue is +i/k)` |
| 263 | `2f14bbb0` | `Row` | `Jacobi dn(u, k) at u = i*K'` | `Res = -i (period 2K, so also -i at 2K + iK')` |
| 264 | `7ad70a30` | `Row` | `theta_1'(z)/theta_1(z) at zeros of theta_1 (z = m*pi + n*pi*tau)` | `Res = +1 (logarithmic derivative of an entire function with simple zeros)` |
| 265 | `6df928d4` | `Row` | `1/theta_1(z\|tau) at z = 0` | `Res = 1/theta_1'(0\|tau) = 1/(theta_2(0)*theta_3(0)*theta_4(0))` |
| 266 | `940a7dd1` | `Row` | `Sum of residues of an elliptic function in a period parallelogram` | `= 0 (consequence of the residue theorem and periodicity); hence order >= 2` |
| | | | **Residues at infinity and of logarithmic derivatives** | |
| 267 | `9ef6f481` | `Row` | `f(z) = z**n, n >= 0 at z = inf` | `Res(f, inf) = -Res(z**(-n-2), 0) = 0 for n != -1; Res(1/z, inf) = -1` |
| 268 | `414a83dc` | `Row` | `f(z) = 1/z at z = inf` | `Res = -1 (coefficient of 1/z is c_(-1); Res_inf = -c_(-1) of expansion at inf)` |
| 269 | `0631679f` | `Row` | `f(z) = z/(z**2 + 1) at inf` | `Res = -1 (z/(z**2+1) ~ 1/z)` |
| 270 | `a2340e8b` | `Row` | `f(z) = P(z)/Q(z), deg Q = deg P + 1` | `Res(f, inf) = -(leading coeff P)/(leading coeff Q) and sum of finite residues equals the same ratio` |
| 271 | `bf2d3dc8` | `Row` | `f(z) = P(z)/Q(z), deg Q >= deg P + 2` | `Res(f, inf) = 0 and the finite residues sum to 0` |
| 272 | `b99509be` | `Row` | `e**z at inf` | `essential singularity, Res = 0 (no 1/z term in z**n/n! expansion at inf: Res_inf = 0)` |
| 273 | `12857d74` | `Row` | `e**(1/z) at z = inf` | `regular at inf (value 1); Res(e**(1/z), inf) = -1 (coefficient of 1/z)` |
| 274 | `0523b834` | `Row` | `f(z) = z**k * e**(1/z) at inf` | `Res_inf = -1/(k + 1)! (the only finite singularity is 0 with Res_0 = 1/(k+1)!, and all residues sum to 0)` |
| 275 | `daa70321` | `Row` | `f'/f at a zero of order m` | `Res = m` |
| 276 | `98a026b1` | `Row` | `f'/f at a pole of order m` | `Res = -m` |
| 277 | `6ef38805` | `Row` | `g*f'/f at a zero or pole of f (g analytic)` | `Res = (ord_a f)*g(a)` |
| 278 | `ef6eeb28` | `Row` | `f'/f at infinity for polynomial of degree n` | `Res(f'/f, inf) = -n` |
| 279 | `abd4fe47` | `Row` | `z*f'/f at zero of order m (zero at a)` | `Res = m*a (sum of zeros: (1/(2*pi*i))*oint z*f'/f dz = sum of zeros - sum of poles inside)` |
| 280 | `0f9ddc89` | `Row` | `f(z) = (z - a)**m * h(z), h(a) != 0, h analytic` | `Res(f'/f, a) = m` |


### Part P04 — ARGUMENT PRINCIPLE, ROUCHE, HURWITZ, LAGRANGE INVERSION, MITTAG-LEFFLER AND WEIERSTRASS  (leaves 281..358)


#### P04.C01 Core Rules  (leaves 281..319, 39 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 281 | `a02a6c53` | `Rule` | `Argument Principle (General Form)` | `f meromorphic inside and on gamma (no zeros or poles on gamma), g holomorphic => (1/(2*pi*i)) oint_gamma g*f'/f dz = sum_(zeros a) m_a*g(a) - sum_(poles b) n_b*g(b) (multiplicity counted, times winding numbers)` |
| 282 | `60fda716` | `Rule` | `Argument Principle (Counting)` | `g = 1 => (1/(2*pi*i)) oint_gamma f'/f dz = Z - P; equals the winding number of the image curve f(gamma) around 0` |
| 283 | `39abbb96` | `Rule` | `Power Sums of Zeros` | `(1/(2*pi*i)) oint z**k * f'/f dz = sum of a_j**k over zeros minus the same over poles (Newton identities then recover the polynomial; basis of Delves-Lyness zero finders)` |
| 284 | `fd58e9f9` | `Rule` | `Rouche's Theorem` | `f, h holomorphic on and inside gamma with abs(h(z)) < abs(f(z)) on gamma => f and f + h have the same number of zeros inside gamma` |
| 285 | `27433ead` | `Rule` | `Symmetric Rouche (Dog-on-a-Leash)` | `abs(f - g) < abs(f) + abs(g) on gamma => f and g have the same number of zeros inside gamma` |
| 286 | `455e9207` | `Rule` | `Rouche Corollary (Winding Version)` | `f, g with abs(f - g) < abs(f) on gamma have equal winding numbers of f(gamma) and g(gamma) around 0` |
| 287 | `667ca11a` | `Rule` | `Hurwitz's Theorem (Zeros)` | `f_n holomorphic on D converging locally uniformly to f not identically zero => for every closed disk in D with f nonvanishing on its boundary, f_n has the same number of zeros there as f for large n` |
| 288 | `82b4f5fe` | `Rule` | `Hurwitz's Theorem (Nonvanishing): f_n nonvanishing and f_n` | `f locally uniformly on a domain => f is nonvanishing or identically zero` |
| 289 | `3e4c3456` | `Rule` | `Hurwitz's Theorem (Univalence): f_n univalent and f_n` | `f locally uniformly on a domain => f univalent or constant` |
| 290 | `78f1897f` | `Rule` | `Continuity of Roots` | `simple roots of an analytic family p(z, t) depend analytically on t; multiple roots split as Puiseux series in t**(1/m); argument principle on a small circle counts them` |
| 291 | `4a2ba648` | `Rule` | `Open Mapping via Argument Principle` | `for f(a) = w_0 and small circle gamma around a, the number of solutions of f = w with w near w_0 equals ord_a(f - w_0) (local degree)` |
| 292 | `a7e5e7b0` | `Rule` | `Jensen's Formula` | `f holomorphic on abs(z) <= r, f(0) != 0, zeros a_k in abs(z) < r => (1/(2*pi)) integral(0..2*pi) ln abs(f(r*e**(i*t))) dt = ln abs(f(0)) + sum_k ln(r/abs(a_k))` |
| 293 | `cf6c775b` | `Rule` | `Jensen Corollary (Zero Count Bound)` | `N(r) = number of zeros in abs(z) <= r satisfies N(r) <= (ln max_(abs(z)=e*r) abs(f) - ln abs(f(0))) (e = 2.718...) for entire f` |
| 294 | `f9cc0bef` | `Rule` | `Lagrange Inversion Theorem` | `w = z/phi(z) with phi holomorphic, phi(0) != 0 => inverse z(w) = sum_(n>=1) (w**n/n) * [z**(n-1)] phi(z)**n` |
| 295 | `b9c2443c` | `Rule` | `Lagrange-Burmann Formula` | `[w**n] H(z(w)) = (1/n) * [z**(n-1)] (H'(z) * phi(z)**n) for n >= 1, and H(0) for n = 0` |
| 296 | `817cb751` | `Rule` | `Lagrange Inversion in Residue Form` | `[w**n] z(w) = (1/n) * Res_(z=0) phi(z)**n / z**n = (1/(2*pi*i*n)) oint phi(z)**n/z**n dz` |
| 297 | `422d1524` | `Rule` | `Lagrange Inversion (Alternate Form)` | `if z = f^(-1)(w) with f(z) = z + O(z**2), then [w**n] z(w) = (1/n) * Res_(z=0) f(z)**(-n), n >= 1` |
| 298 | `7e69994a` | `Rule` | `Lagrange Inversion for Powers` | `[w**n] z(w)**k = (k/n) * [z**(n-k)] phi(z)**n for n >= k >= 1 (counts trees/forests)` |
| 299 | `13397b70` | `Rule` | `Mittag-Leffler Theorem` | `for discrete set {a_n} and prescribed principal parts P_n(1/(z - a_n)) there exists meromorphic f with exactly these principal parts; f = sum_n (P_n(z) - p_n(z)) + entire where p_n are Taylor polynomials making the series converge` |
| 300 | `e47e8a87` | `Rule` | `Mittag-Leffler Expansion (Simple Poles, Bounded Contours): if f has simple poles a_n with residues b_n and abs(f) <= M on circles C_(R_k) (R_k` | `inf) then f(z) = f(0) + sum_n b_n*(1/(z - a_n) + 1/a_n)` |
| 301 | `b832e176` | `Rule` | `Mittag-Leffler Expansion (Decaying Case): if f(z)` | `0 uniformly on circles C_(R_k) then f(z) = sum_n b_n/(z - a_n)` |
| 302 | `8046ec3c` | `Rule` | `Weierstrass Factorization Theorem` | `entire f with zeros a_n (multiplicity counted) and order m at 0 is f(z) = z**m * e**(g(z)) * prod_n E_(p_n)(z/a_n) with entire g and suitable integers p_n` |
| 303 | `5b6643ba` | `Rule` | `Weierstrass Elementary Factor` | `E_p(u) = (1 - u)*exp(u + u**2/2 + ... + u**p/p), E_0(u) = 1 - u; abs(1 - E_p(u)) <= abs(u)**(p+1) for abs(u) <= 1` |
| 304 | `b2725a0f` | `Rule` | `Weierstrass Existence Theorem` | `every discrete sequence of complex numbers (with repetitions) is the zero set of some entire function; every divisor on an open set U in C is principal` |
| 305 | `ac480d5e` | `Rule` | `Hadamard Factorization Theorem` | `entire f of finite order rho has genus at most rho; f(z) = z**m * e**(P(z)) * prod E_p(z/a_n) with deg P <= rho and p = floor(rho)` |
| 306 | `8ac06e5a` | `Rule` | `Hadamard Product for Sine` | `sin(pi*z) = pi*z*prod_(n>=1) (1 - z**2/n**2) (genus 0 in z**2, order 1)` |
| 307 | `ee33d094` | `Rule` | `Hadamard Product for Cosine` | `cos(pi*z) = prod_(n>=0) (1 - 4*z**2/(2*n + 1)**2)` |
| 308 | `0e5af4a4` | `Rule` | `Hadamard Product for 1/Gamma` | `1/Gamma(z) = z*e**(gamma_E*z)*prod_(n>=1) (1 + z/n)*e**(-z/n) (order 1, genus 1)` |
| 309 | `a6dec627` | `Rule` | `Hadamard Product for Sinh and Cosh` | `sinh(pi*z) = pi*z*prod (1 + z**2/n**2); cosh(pi*z) = prod_(n>=0) (1 + 4*z**2/(2*n + 1)**2)` |
| 310 | `a7b61314` | `Rule` | `Hadamard Product for the Entire xi Function` | `xi(s) = xi(0)*prod_rho (1 - s/rho) over nontrivial zeta zeros rho paired as rho and 1 - rho (order 1)` |
| 311 | `81967591` | `Rule` | `Order and Type of Entire Functions` | `order rho = limsup ln ln M(r)/ln r with M(r) = max_(abs(z)=r) abs(f); e**z has order 1, e**(z**n) order n, sin and cos order 1, 1/Gamma order 1, Mittag-Leffler E_a(z) has order 1/a` |
| 312 | `3f48fd2a` | `Rule` | `Borel-Caratheodory Inequality` | `max_(abs(z)=r) abs(f) <= (2*r/(R - r)) * max_(abs(z)=R) Re f + ((R + r)/(R - r)) * abs(f(0)) (r < R)` |
| 313 | `1ddefad4` | `Rule` | `Weierstrass Preparation Theorem` | `f holomorphic near 0 with f(0, ..., 0, z_n) of order m => f = unit * (z_n**m + a_1(z')*z_n**(m-1) + ... + a_m(z')) (one-variable root counting by argument principle)` |
| 314 | `57685d9d` | `Rule` | `Cauchy Transform of a Divisor (Logarithmic Derivative)` | `f meromorphic with divisor sum m_k*[a_k] has f'/f = sum m_k/(z - a_k) + entire when f is of finite order with Hadamard product` |
| 315 | `d68a6b8c` | `Rule` | `Zeros of Derivatives (Gauss-Lucas)` | `zeros of p' lie in the convex hull of the zeros of p (via p'/p = sum 1/(z - a_k) and a half-plane separation argument)` |
| 316 | `a5079a10` | `Rule` | `Enestroem-Kakeya Theorem` | `p(z) = a_0 + ... + a_n*z**n with 0 < a_0 <= a_1 <= ... <= a_n has all zeros in abs(z) <= 1; with a_0 >= ... >= a_n > 0 all zeros lie in abs(z) >= 1` |
| 317 | `e7fe3cc4` | `Rule` | `Routh-Hurwitz via Argument Principle` | `number of zeros of a real polynomial in Re(z) > 0 equals (n - net phase change of p(i*y) as y runs -inf..inf, divided by pi)/2 (Cauchy index form)` |
| 318 | `ce4797c8` | `Rule` | `Nyquist Stability Criterion` | `closed-loop system 1 + L(s) = 0 has Z = N + P right-half-plane poles, P = open-loop RHP poles, N = clockwise encirclements of -1 by L(i*w) along the Nyquist contour` |
| 319 | `85e3cf25` | `Rule` | `Zeros of Entire Functions of Exponential Type (Cartwright)` | `if f has exponential type and abs(f(x)) integrable on R then zeros have density determined by the indicator diagram` |


#### P04.C02 Branch Cuts, Zero Counting, Lagrange Inversion and Inverse Transforms Table  (leaves 320..358, 39 leaves)

| ord | key | kind | expression | result and conditions |
|---:|:---|:---|:---|:---|
| | | | **Branch cut on an interval and slit contours** | |
| 320 | `e3a425a8` | `Row` | `int_(-1..1) dx/((x + a)*sqrt(1 - x**2)) (a > 1)` | `pi/sqrt(a**2 - 1)` |
| 321 | `12153d19` | `Row` | `int_(-1..1) sqrt(1 - x**2)/(x + a) dx (a > 1)` | `pi*(a - sqrt(a**2 - 1))` |
| 322 | `15e7a299` | `Row` | `int_(-1..1) dx/((1 + x**2)*sqrt(1 - x**2))` | `pi/sqrt(2)` |
| 323 | `6ab8b3f0` | `Row` | `int_(-1..1) sqrt(1 - x**2)/(1 + x**2) dx` | `pi*(sqrt(2) - 1)` |
| 324 | `85847ec5` | `Row` | `int_(-1..1) dx/((x**2 + a**2)*sqrt(1 - x**2)) (a > 0)` | `pi/(a*sqrt(1 + a**2))` |
| 325 | `54a1bb41` | `Row` | `int_(0..1) x**(a-1)*(1 - x)**(-a)/(x + c) dx (0 < a < 1, c > 0)` | `pi*c**(a-1)/(sin(pi*a)*(1 + c)**a)` |
| 326 | `729bc34f` | `Row` | `Joukowski map z = (w + 1/w)/2` | `maps abs(w) > 1 conformally onto C minus [-1, 1]; sqrt(z**2 - 1) = (w - 1/w)/2 is single valued; int_(-1..1) f(x)/sqrt(1 - x**2) dx reduces to a circle integral in w` |
| 327 | `0a1c3f95` | `Row` | `Chebyshev weight integral int_(-1..1) T_n(x)/(sqrt(1 - x**2)*(x - a)) dx (a notin [-1, 1])` | `-pi*(a - sqrt(a**2 - 1))**n/sqrt(a**2 - 1) for a > 1` |
| | | | **Counting zeros: argument principle and Rouche** | |
| 328 | `ec9820ec` | `Row` | `p(z) = z**5 + 3*z + 1` | `1 zero in abs(z) < 1 (abs(3*z) = 3 > abs(z**5 + 1) <= 2 on the circle); all 5 zeros in abs(z) < 2` |
| 329 | `1474e4d7` | `Row` | `p(z) = z**4 - 5*z + 1` | `1 zero in abs(z) < 1 and 4 zeros in abs(z) < 2 (Rouche with 5*z, then with z**4)` |
| 330 | `c9f0e95b` | `Row` | `p(z) = z**7 - 2*z**5 + 6*z**3 - z + 1` | `3 zeros in abs(z) < 1 (abs(6*z**3) = 6 > 1 + 2 + 1 + 1 = 5)` |
| 331 | `9ae0f8ce` | `Row` | `p(z) = z**4 + 6*z + 3` | `1 zero in abs(z) < 1 and 3 zeros in 1 < abs(z) < 2 (abs(z**4) = 16 > 15 on abs(z) = 2)` |
| 332 | `1579c4d7` | `Row` | `Dominant leading coefficient abs(a_n) > sum_(k<n) abs(a_k)` | `all n zeros of a_n*z**n + ... + a_0 lie in abs(z) < 1 (Rouche with a_n*z**n); dually, dominant constant term abs(a_0) > sum_(k>0) abs(a_k) gives no zeros in abs(z) <= 1` |
| 333 | `db2350d9` | `Row` | `e**z = a*z**n (a > e, n >= 1)` | `exactly n roots in abs(z) < 1 (abs(a*z**n) = a > e >= abs(e**z) on the circle)` |
| 334 | `accea36d` | `Row` | `f(z) = z**n - 1 on abs(z) = 1` | `f has n zeros on the circle; (1/(2*pi*i))*oint z*f'/f dz over abs(z) = 2 equals sum of zeros = 0 (n >= 2)` |
| 335 | `c01de549` | `Row` | `p(z) = z**4 + z**3 + 1 (Rouche on abs(z) = 3/2)` | `all 4 zeros satisfy abs(z) < 3/2 (abs(z**4) = 5.06 > 3.375 + 1 on abs(z) = 1.5)` |
| | | | **Lagrange inversion examples** | |
| 336 | `73f67cf7` | `Row` | `Tree function T(x) = x*e**T(x)  (z = w/phi(z), phi(z) = e**z)` | `T(x) = sum_(n>=1) n**(n-1)*x**n/n! (radius 1/e); [x**n] T = (1/n)*[z**(n-1)] e**(n*z) = n**(n-1)/n!` |
| 337 | `2336a1a4` | `Row` | `Lambert W(x): W*e**W = x` | `W(x) = sum_(n>=1) (-n)**(n-1)*x**n/n! (abs(x) < 1/e)` |
| 338 | `8f0040ea` | `Row` | `Catalan generating function C = 1 + x*C**2` | `[x**n] C = (1/(n+1))*binom(2*n, n) (substitute z = C - 1, phi(z) = (1 + z)**2)` |
| 339 | `0a551d6b` | `Row` | `Ternary-tree series z = x*(1 + z)**3` | `[x**n] z = (1/n)*binom(3*n, n - 1) (1, 3, 12, 55, 273, ...) by Lagrange inversion with phi(z) = (1 + z)**3` |
| 340 | `c98b9684` | `Row` | `Generalized Lagrange (Burmann) formula` | `if w = z/phi(z), then [w**n] H(z(w)) = (1/n)*[z**(n-1)] (H'(z)*phi(z)**n) for n >= 1 (and H(0) for n = 0)` |
| 341 | `5225e3dd` | `Row` | `Lagrange inversion as a residue` | `[w**n] z(w) = (1/n)*Res_(z=0) phi(z)**n/z**n (n >= 1); alternative (1/(2*pi*i*n))*oint phi(z)**n/z**n dz` |
| 342 | `12721b0e` | `Row` | `Series reversion: w = z - z**2 gives z` | `z = w + w**2 + 2*w**3 + 5*w**4 + ... (Catalan numbers via phi(z) = 1/(1 - z))` |
| 343 | `48e8bcf5` | `Row` | `Series reversion of w = sin(z)` | `z = arcsin(w) = w + w**3/6 + 3*w**5/40 + ... (phi(z) = z/sin z)` |
| | | | **Inverse Laplace and inverse Z-transform by residues** | |
| 344 | `2f8b8e99` | `Row` | `L^(-1){1/(s*(s + 1))}(t)` | `Res at s = 0 and s = -1: 1 - e**(-t) (t > 0)` |
| 345 | `4e836723` | `Row` | `L^(-1){1/(s**2*(s + 1))}(t)` | `t - 1 + e**(-t) (t > 0)` |
| 346 | `00c49377` | `Row` | `L^(-1){1/(s**2 + a**2)**2}(t)` | `(sin(a*t) - a*t*cos(a*t))/(2*a**3) (t > 0)` |
| 347 | `07ff460d` | `Row` | `L^(-1){s/(s**2 + a**2)**2}(t)` | `t*sin(a*t)/(2*a) (t > 0)` |
| 348 | `d3980d0f` | `Row` | `L^(-1){1/((s + 1)*(s + 2)*(s + 3))}(t)` | `e**(-t)/2 - e**(-2*t) + e**(-3*t)/2 (t > 0)` |
| 349 | `3362b583` | `Row` | `L^(-1){1/(s**2 + 2*s + 5)}(t)` | `e**(-t)*sin(2*t)/2 (t > 0)` |
| 350 | `f46eaced` | `Row` | `L^(-1){1/(s - a)**n}(t)` | `t**(n-1)*e**(a*t)/(n - 1)! (pole of order n, derivative formula)` |
| 351 | `18285e14` | `Row` | `Heaviside expansion (simple poles)` | `L^(-1){P(s)/Q(s)}(t) = sum_k P(s_k)*e**(s_k*t)/Q'(s_k) (deg P < deg Q, Q with simple roots s_k)` |
| 352 | `4fdc8640` | `Row` | `Heaviside expansion (pole of order m at s_0)` | `contribution (1/(m - 1)!) d^(m-1)/ds^(m-1) [(s - s_0)**m * F(s) * e**(s*t)] at s = s_0 = e**(s_0*t) * polynomial in t of degree m - 1` |
| 353 | `8f3a259d` | `Row` | `Z^(-1){1/(1 - a*z**(-1))}[n] (abs(z) > abs(a))` | `a**n*u[n]; Res_(z=a) z**(n-1)*z/(z - a) = a**n` |
| 354 | `c429b10b` | `Row` | `Z^(-1){1/(1 - a*z**(-1))**2}[n] (abs(z) > abs(a))` | `(n + 1)*a**n*u[n]` |
| 355 | `7d43b6d0` | `Row` | `Z^(-1){z/(z - a)**2}[n]` | `n*a**(n-1)*u[n]` |
| 356 | `3b869fd2` | `Row` | `Z^(-1){z/((z - 1)*(z - 2))}[n] for the ROC abs(z) > 2` | `2**n - 1 for n >= 0 (residues at z = 1 and z = 2)` |
| 357 | `9a150b65` | `Row` | `Z^(-1){X(z)}[n] contour formula` | `x[n] = (1/(2*pi*i))*oint_C X(z)*z**(n-1) dz over a circle inside the ROC; for n >= 0 and X rational: sum of residues of X(z)*z**(n-1) at all poles inside C (including z = 0 for n small)` |
| 358 | `934d453d` | `Row` | `Z^(-1){1/(z - a)}[n] (abs(z) > abs(a))` | `a**(n-1)*u[n-1] (Res of z**(n-1)/(z - a) at a, and at 0 for n = 0 cancels)` |


### Part P05 — CONTOUR INTEGRAL TECHNIQUES AND EVALUATION CATALOG  (leaves 359..549)


#### P05.C01 Core Rules  (leaves 359..405, 47 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 359 | `fc27f386` | `Rule` | `Estimation (ML) Lemma` | `abs(int_C f dz) <= max_C abs(f) * length(C)` |
| 360 | `17a83132` | `Rule` | `Large Arc Lemma: if z*f(z)` | `A uniformly as abs(z) -> inf on the arc theta_1 <= arg z <= theta_2 then int_(C_R) f dz -> i*A*(theta_2 - theta_1); in particular z*f(z) -> 0 kills the arc integral` |
| 361 | `0da7824d` | `Rule` | `Small Arc Lemma: if (z - a)*f(z)` | `A uniformly as z -> a on the arc theta_1 <= arg(z - a) <= theta_2 then int_(c_eps) f dz -> i*A*(theta_2 - theta_1) as eps -> 0 (positive orientation)` |
| 362 | `0739710a` | `Rule` | `Jordan's Lemma (Sharp Form): f continuous on upper arc C_R with max abs(f) = M_R` | `0, w > 0 => abs(int_(C_R) f(z)*e**(i*w*z) dz) <= pi*M_R/w (uses sin(t) >= 2*t/pi on [0, pi/2])` |
| 363 | `c7ec4db3` | `Rule` | `Jordan's Lemma (Sectors and Other Half-Planes): for w < 0 close in the lower half-plane (clockwise, factor -2*pi*i); for e**(a*z) with Re(a*z)` | `-inf on the arc the same argument applies` |
| 364 | `1005387f` | `Rule` | `Rational Integrals over R (Existence)` | `P/Q with no real poles and deg Q >= deg P + 2 => int_(-inf..inf) P/Q dx = 2*pi*i * sum_(Im(z_k)>0) Res = -2*pi*i * sum_(Im(z_k)<0) Res` |
| 365 | `e314e7df` | `Rule` | `Fourier Integrals over R (Existence)` | `P/Q with no real poles and deg Q >= deg P + 1 => int_(-inf..inf) (P/Q)*e**(i*w*x) dx = 2*pi*i * sum_(Im>0) Res (w > 0), and = -2*pi*i * sum_(Im<0) Res (w < 0)` |
| 366 | `1695917f` | `Rule` | `Cosine and Sine Integrals` | `int f(x)*cos(w*x) dx = Re and int f(x)*sin(w*x) dx = Im of int f(x)*e**(i*w*x) dx for real-valued f (take real and imaginary parts after evaluation)` |
| 367 | `7743616f` | `Rule` | `Principal Value Definition` | `P.V. int_(-inf..inf) f dx = lim_(R->inf, eps->0+) (int_(-R)^(x_0-eps) + int_(x_0+eps)^R) f dx for a singular point x_0 on the axis` |
| 368 | `a56a0413` | `Rule` | `Principal Value with Real Simple Poles` | `f = P/Q with simple real poles x_j and deg Q >= deg P + 2 => P.V. int_(-inf..inf) f dx = 2*pi*i * sum_(Im>0) Res + pi*i * sum_(real x_j) Res` |
| 369 | `42049677` | `Rule` | `Principal Value Fourier Integrals` | `P.V. int_(-inf..inf) f(x)*e**(i*w*x) dx = 2*pi*i * sum_(Im>0) Res + pi*i * sum_(real) Res (w > 0, Jordan lemma, simple real poles)` |
| 370 | `5fe28a8e` | `Rule` | `Unit Circle Substitution` | `z = e**(i*t), dt = dz/(i*z), cos t = (z + 1/z)/2, sin t = (z - 1/z)/(2*i), cos(n*t) = (z**n + z**(-n))/2; poles inside abs(z) < 1 only` |
| 371 | `dd3847ed` | `Rule` | `Half-Range Trigonometric Integrals` | `for even integrands int_(0..pi) R(cos t) dt = (1/2) int_(0..2*pi) R(cos t) dt; for functions of tan(t/2) use u = tan(t/2) (Weierstrass substitution) instead` |
| 372 | `4975f363` | `Rule` | `Keyhole Contour (Power Kernel)` | `int_0^inf x**(a-1) R(x) dx = (2*pi*i/(1 - e**(2*pi*i*a))) * sum_k Res(z**(a-1) R(z), z_k) with arg z in (0, 2*pi), valid for 0 < Re(a) < order of decay of R and R without poles on [0, inf)` |
| 373 | `367fbbc4` | `Rule` | `Keyhole Contour (Logarithm Kernel I)` | `int_0^inf R(x) dx = -sum_k Res(R(z)*Log(z), z_k) with Log(z) = ln abs(z) + i*arg z, 0 < arg z < 2*pi (R real, decay O(1/x**2), no poles on [0, inf))` |
| 374 | `3863be77` | `Rule` | `Keyhole Contour (Logarithm Kernel II)` | `int_0^inf R(x)*ln(x) dx = -(1/2) Re sum_k Res(R(z)*Log(z)**2, z_k) (same conditions)` |
| 375 | `7e2ee0ee` | `Rule` | `Sector Contour (Wedge)` | `integrate over the boundary of 0 < arg z < 2*pi/n to get int_0^inf R(x**n) dx or int_0^inf dx/(1 + x**n) = (2*pi*i/(1 - e**(2*pi*i/n))) * Res(1/(1+z**n), e**(i*pi/n)) = (pi/n)/sin(pi/n)` |
| 376 | `f5f73d77` | `Rule` | `Sector Contour (Fresnel Type)` | `boundary of 0 < arg z < pi/4 with integrand e**(i*z**2) (or e**(-z**2) rotated); arc vanishes by Jordan-type estimate, ray gives e**(i*pi/4)*int_0^inf e**(-t**2) dt` |
| 377 | `d7ff3e55` | `Rule` | `Rectangular Contour (Periodic Kernels)` | `integrand with f(z + 2*pi*i) = c*f(z) (such as e**(a*z)/(1 + e**z)) integrated over the rectangle with sides Im z = 0 and Im z = 2*pi; (1 - c)*int = 2*pi*i * sum Res` |
| 378 | `3be6cfe4` | `Rule` | `Gaussian Shift Contour` | `integral of e**(-a*z**2) along Im z = c versus the real axis differs by zero (analytic, rectangular contour); gives the Fourier transform of a Gaussian` |
| 379 | `4b9ce42c` | `Rule` | `Joukowski Substitution` | `x = cos t turns sqrt(1 - x**2) integrals into trigonometric integrals int_(0..pi) over t, then z = e**(i*t) maps to the unit circle` |
| 380 | `10407359` | `Rule` | `Semicircle with Branch Point for Log Integrals` | `R real, even, O(1/x**2), no real poles => 2*int_0^inf R(x)*ln(x) dx + i*pi*int_0^inf R(x) dx = 2*pi*i * sum_(Im z_k>0) Res(R(z)*Log(z), z_k) with Log(z) = ln abs(z) + i*arg z, -pi/2 < arg z < 3*pi/2` |
| 381 | `8aa5342c` | `Rule` | `Dogbone Contour (Slit on [-1, 1])` | `sqrt(z**2 - 1) analytic on C minus [-1, 1] with boundary values +-i*sqrt(1 - x**2) on the two banks; integrals of f(x)*sqrt(1 - x**2) over [-1, 1] equal half the contour integral around the slit minus residues outside` |
| 382 | `ed0d7e91` | `Rule` | `Indentation Direction` | `an upper-half-plane indentation (clockwise small semicircle) around a simple real pole contributes -i*pi*Res, so P.V. int = 2*pi*i * sum_(Im>0) Res + i*pi * sum_(real) Res; a lower indentation (counterclockwise) includes the pole with +i*pi*Res and gives the same P.V.` |
| 383 | `4c104de8` | `Rule` | `Even Integrands on a Half-Line` | `for f even, int_0^inf f dx = (1/2) int_(-inf..inf) f dx; for f odd times sin(w*x) use the Fourier-type contour and take the imaginary part` |
| 384 | `ab4a2953` | `Rule` | `Hankel Loop Representation of Gamma` | `Gamma(z) = (1/(e**(2*pi*i*z) - 1)) * int_(+inf)^((0+)) e**(-t) * t**(z-1) dt (loop from +inf, circling 0 counterclockwise, back to +inf, arg t from 0 to 2*pi; valid for z not an integer)` |
| 385 | `8974ac0c` | `Rule` | `Summation Kernel pi*cot(pi*z) Bound` | `abs(cot(pi*z)) <= coth(pi/2) on the squares with vertices (N + 1/2)*(+-1 +- i), uniformly in N; simple poles at integers with residue 1/pi times pi = 1` |
| 386 | `2b86c7cb` | `Rule` | `Summation Kernel pi/sin(pi*z) Bound` | `abs(1/sin(pi*z)) is bounded by an absolute constant on the same squares, uniformly in N; residue of pi/sin(pi*z) at z = n is (-1)**n` |
| 387 | `82e35292` | `Rule` | `Indented Contour at a Branch Point` | `small circle of radius eps at z = 0 contributes O(eps**(Re(a))) for a power kernel z**(a-1) and vanishes when Re(a) > 0` |
| 388 | `fde168d6` | `Rule` | `Contour for Integrals with Log and Rational Kernel on R` | `int_(-inf..inf) ln(x**2 + a**2)/(x**2 + b**2) dx = (2*pi/b) ln(a + b) (a, b > 0), from upper semicircle with branch cuts from i*a upward` |
| 389 | `6cfabd07` | `Rule` | `Cauchy Principal Value Integrals with Power Kernels` | `P.V. int_0^inf x**(a-1)/(1 - x) dx = pi*cot(pi*a) (0 < a < 1) via the keyhole with indentations at z = 1` |
| 390 | `d83ad308` | `Rule` | `Integrals Around Poles on the Contour (Sokhotski Decomposition): int f(x)/(x - x_0 +- i*eps) dx` | `P.V. int f/(x - x_0) dx -+ i*pi*f(x_0) as eps -> 0+` |
| 391 | `19aff7af` | `Rule` | `Residue Method for Sums of Type sum f(n): integrate pi*cot(pi*z)*f(z) (or pi/sin(pi*z) for alternating, pi*tan(pi*z) for half-integers) over large circles C_N and show the integral` | `0` |
| 392 | `616fe235` | `Rule` | `Summation Kernel pi*tan(pi*z)` | `residue -1 at z = n + 1/2; sums over half-integers sum f(n + 1/2) = sum_poles Res(pi*tan(pi*z)*f(z))` |
| 393 | `1d064140` | `Rule` | `Summation Kernel pi/cos(pi*z)` | `residue (-1)**(n+1) at z = n + 1/2; alternating sums over half-integers (Leibniz series)` |
| 394 | `41d63fa3` | `Rule` | `Summation Theorem (Sum over Integers): f meromorphic on C with z*f(z)` | `0 on circles C_N => sum_(n in Z, n not a pole) f(n) = -sum_(poles a of f) Res(pi*cot(pi*z)*f(z), a)` |
| 395 | `8617b434` | `Rule` | `Summation Theorem (Alternating)` | `same hypotheses => sum_(n in Z) (-1)**n * f(n) = -sum_(poles a) Res(pi/sin(pi*z) * f(z), a)` |
| 396 | `51162575` | `Rule` | `Summation with Poles at Integers` | `f with poles at integers modifies the formula by using higher-order residues of pi*cot(pi*z)*f(z); principal parts of pi*cot(pi*z) at n give the 1/(z - n) + 0 + ... expansion` |
| 397 | `b409abca` | `Rule` | `Abel-Plana Formula` | `sum_(n=0..inf) f(n) = int_0^inf f(x) dx + f(0)/2 + i*int_0^inf (f(i*t) - f(-i*t))/(e**(2*pi*t) - 1) dt (f analytic in Re z >= 0 with growth bound)` |
| 398 | `4aec7574` | `Rule` | `Abel-Plana for Alternating Sums` | `sum_(n=0..inf) (-1)**n * f(n) = f(0)/2 + i*int_0^inf (f(i*t) - f(-i*t))/(2*sinh(pi*t)) dt` |
| 399 | `52f3963a` | `Rule` | `Euler-Maclaurin via Contours` | `sum_(n=a..b) f(n) = int_a^b f dx + (f(a) + f(b))/2 + sum_(k=1..m) B_(2k)/(2k)! * (f^(2k-1)(b) - f^(2k-1)(a)) + R_m (remainder expressed with periodized Bernoulli function)` |
| 400 | `870496f3` | `Rule` | `Poisson Summation via Residues` | `sum_(n in Z) f(n) = sum_(k in Z) f_hat(k) (f_hat(k) = int f(x)*e**(-2*pi*i*k*x) dx), equivalent to residues of pi*cot(pi*z)*f(z) on both half-planes` |
| 401 | `8dfae45b` | `Rule` | `Contour Integral for Sums over Roots` | `sum_k g(z_k) over roots of an analytic f inside gamma equals (1/(2*pi*i)) oint g*f'/f dz (argument principle with weights)` |
| 402 | `0247c567` | `Rule` | `Mellin-Barnes Bridge` | `(1/(2*pi*i)) int_(c-i*inf..c+i*inf) Gamma(s)*x**(-s) ds = e**(-x); closing left sums residues (-1)**n*x**n/n! at s = -n` |
| 403 | `8c111c94` | `Rule` | `Gamma Integrals by Residues` | `int_(-inf..inf) e**(i*w*t)/(cosh t)**s dt = 2**(s-1)*Gamma((s + i*w)/2)*Gamma((s - i*w)/2)/Gamma(s) (s > 0)` |
| 404 | `66b7b764` | `Rule` | `Beta Integral by Residues` | `int_(-inf..inf) e**(a*x)/(1 + e**x)**b dx = B(a, b - a) = Gamma(a)*Gamma(b - a)/Gamma(b) (0 < a < b)` |
| 405 | `74b362b0` | `Rule` | `Cauchy-Type Integral Equation Solved by Contours` | `P.V. int_(-1..1) phi(t)/(t - x) dt = f(x) has inversion phi(x) = -(1/(pi**2*sqrt(1 - x**2))) * P.V. int_(-1..1) sqrt(1 - t**2) f(t)/(t - x) dt + C/sqrt(1 - x**2) (airfoil equation)` |


#### P05.C02 Contour Integral Evaluation Catalog Table  (leaves 406..549, 144 leaves)

| ord | key | kind | expression | result and conditions |
|---:|:---|:---|:---|:---|
| | | | **Trigonometric integrals over [0, 2*pi] (unit-circle substitution)** | |
| 406 | `18dac00c` | `Row` | `int_(0..2*pi) dt/(a + b*cos(t)) (a > abs(b))` | `2*pi/sqrt(a**2 - b**2)` |
| 407 | `3944bf59` | `Row` | `int_(0..2*pi) dt/(a + b*sin(t)) (a > abs(b))` | `2*pi/sqrt(a**2 - b**2)` |
| 408 | `f8126834` | `Row` | `int_(0..2*pi) dt/(a + b*cos(t))**2 (a > abs(b))` | `2*pi*a/(a**2 - b**2)**(3/2)` |
| 409 | `185a0f43` | `Row` | `int_(0..2*pi) dt/(a + b*cos(t))**3 (a > abs(b))` | `pi*(2*a**2 + b**2)/(a**2 - b**2)**(5/2)` |
| 410 | `0438e0c3` | `Row` | `int_(0..2*pi) cos(n*t)/(a + b*cos(t)) dt (a > abs(b), n >= 0)` | `(2*pi/sqrt(a**2 - b**2)) * ((sqrt(a**2 - b**2) - a)/b)**n` |
| 411 | `ad25c3f3` | `Row` | `int_(0..2*pi) dt/(1 - 2*p*cos(t) + p**2) (abs(p) < 1)` | `2*pi/(1 - p**2)` |
| 412 | `7ff6ac0d` | `Row` | `int_(0..2*pi) dt/(1 - 2*p*cos(t) + p**2) (abs(p) > 1)` | `2*pi/(p**2 - 1)` |
| 413 | `e21eaec6` | `Row` | `int_(0..2*pi) cos(n*t)/(1 - 2*p*cos(t) + p**2) dt (abs(p) < 1, n >= 0)` | `2*pi*p**n/(1 - p**2)` |
| 414 | `cdd3e40b` | `Row` | `int_(0..2*pi) sin(n*t)*sin(t)/(1 - 2*p*cos(t) + p**2) dt (abs(p) < 1, n >= 1)` | `pi*(p**(n-1) - p**(n+1))/(1 - p**2) = pi*p**(n-1)` |
| 415 | `2612b567` | `Row` | `int_(0..2*pi) sin(t)**2/(a + b*cos(t)) dt (a > abs(b) > 0)` | `2*pi*(a - sqrt(a**2 - b**2))/b**2` |
| 416 | `3e0bfea4` | `Row` | `int_(0..2*pi) cos(t)/(a + b*cos(t)) dt (a > abs(b) > 0)` | `(2*pi/b) * (1 - a/sqrt(a**2 - b**2))` |
| 417 | `d0fe8c5c` | `Row` | `int_(0..2*pi) dt/(a + sin(t)**2) (a > 0)` | `2*pi/sqrt(a*(a + 1))` |
| 418 | `e8939c7e` | `Row` | `int_(0..2*pi) dt/(a**2*cos(t)**2 + b**2*sin(t)**2) (a, b > 0)` | `2*pi/(a*b)` |
| 419 | `eb0af11e` | `Row` | `int_(0..2*pi) cos(t)**(2*n) dt` | `2*pi*binom(2*n, n)/4**n = 2*pi*(2*n - 1)!!/(2*n)!!` |
| 420 | `080ac0ab` | `Row` | `int_(0..2*pi) e**(cos(t)) * cos(sin(t) - n*t) dt (n >= 0 integer)` | `2*pi/n!` |
| 421 | `2f8b1d14` | `Row` | `int_(0..2*pi) e**(a*cos(t)) cos(n*t) dt` | `2*pi*I_n(a)` |
| 422 | `bacc2bb8` | `Row` | `int_(0..2*pi) ln(a + b*cos(t)) dt (a >= abs(b) > 0)` | `2*pi*ln((a + sqrt(a**2 - b**2))/2)` |
| 423 | `144ca203` | `Row` | `int_(0..pi) ln(1 - 2*p*cos(t) + p**2) dt` | `0 for abs(p) <= 1; 2*pi*ln(abs(p)) for abs(p) >= 1` |
| 424 | `77026eb4` | `Row` | `int_(0..pi) ln(1 - 2*p*cos(t) + p**2) dt (abs(p) > 1, second case)` | `2*pi*ln(abs(p))` |
| 425 | `e1d2ed12` | `Row` | `int_(0..2*pi) dt/(5 - 4*cos(t)) (a = 5, b = 4)` | `2*pi/3` |
| | | | **Rational integrals over the real line (semicircle closed in the upper half-plane)** | |
| 426 | `6e56728b` | `Row` | `int_(-inf..inf) dx/(1 + x**2)` | `pi` |
| 427 | `c4673a0f` | `Row` | `int_(-inf..inf) dx/(x**2 + a**2) (a > 0)` | `pi/a` |
| 428 | `e33b9598` | `Row` | `int_(-inf..inf) dx/(1 + x**2)**(n+1)` | `pi*(2*n)!/(4**n*(n!)**2) = pi*binom(2*n, n)/4**n` |
| 429 | `b9f02b8f` | `Row` | `int_(-inf..inf) dx/(x**2 + a**2)**2 (a > 0)` | `pi/(2*a**3)` |
| 430 | `890e8316` | `Row` | `int_(-inf..inf) dx/(x**2 + a**2)**3 (a > 0)` | `3*pi/(8*a**5)` |
| 431 | `2679aeba` | `Row` | `int_(-inf..inf) dx/((x**2 + a**2)*(x**2 + b**2)) (a, b > 0)` | `pi/(a*b*(a + b))` |
| 432 | `407aea5c` | `Row` | `int_(-inf..inf) x**2 dx/((x**2 + a**2)*(x**2 + b**2)) (a, b > 0)` | `pi/(a + b)` |
| 433 | `1264ec41` | `Row` | `int_(-inf..inf) dx/(1 + x**4)` | `pi/sqrt(2)` |
| 434 | `29c1e737` | `Row` | `int_(-inf..inf) x**2 dx/(1 + x**4)` | `pi/sqrt(2)` |
| 435 | `4ce86167` | `Row` | `int_(-inf..inf) dx/(x**4 + a**4) (a > 0)` | `pi/(sqrt(2)*a**3)` |
| 436 | `f66042ff` | `Row` | `int_(-inf..inf) dx/(1 + x**6)` | `2*pi/3` |
| 437 | `a5c72799` | `Row` | `int_(-inf..inf) x**2 dx/(1 + x**6)` | `pi/3` |
| 438 | `2f83f3d3` | `Row` | `int_(0..inf) dx/(1 + x**n) (n > 1)` | `(pi/n)/sin(pi/n)` |
| 439 | `e9120a8a` | `Row` | `int_(0..inf) dx/(1 + x**2)**n (n >= 1)` | `(pi/2)*(2*n - 2)!/(2**(2*n - 2)*((n - 1)!)**2)` |
| 440 | `6feae2a6` | `Row` | `int_(-inf..inf) dx/(x**2 + b*x + c) (b**2 < 4*c)` | `2*pi/sqrt(4*c - b**2)` |
| 441 | `e58559af` | `Row` | `int_(-inf..inf) dx/(x**2 - 2*x + 2)` | `pi (shift x -> x + 1)` |
| 442 | `4ef8e140` | `Row` | `int_(-inf..inf) dx/(x**4 + x**2 + 1)` | `pi/sqrt(3)` |
| 443 | `77210f92` | `Row` | `int_(-inf..inf) (x**2 + 1)/(x**4 + 1) dx` | `pi*sqrt(2)` |
| 444 | `5dfe87f6` | `Row` | `int_(-inf..inf) x**2 dx/(x**2 + 1)**3` | `pi/8` |
| 445 | `7afb2009` | `Row` | `int_(-inf..inf) x**2 dx/(x**2 + a**2)**2 (a > 0)` | `pi/(2*a)` |
| | | | **Fourier-type integrals (Jordan lemma) and Laplace-type kernels** | |
| 446 | `8536d796` | `Row` | `int_(-inf..inf) cos(w*x)/(x**2 + a**2) dx (a > 0)` | `pi*e**(-a*abs(w))/a` |
| 447 | `3038d373` | `Row` | `int_(-inf..inf) e**(i*w*x)/(x**2 + a**2) dx (a > 0)` | `pi*e**(-a*abs(w))/a (real and even in w)` |
| 448 | `0a43dfb0` | `Row` | `int_(0..inf) cos(w*x)/(x**2 + a**2) dx (a > 0, w >= 0)` | `pi*e**(-a*w)/(2*a)` |
| 449 | `34bef3c4` | `Row` | `int_(-inf..inf) x*sin(w*x)/(x**2 + a**2)**2 dx (a > 0, w > 0)` | `pi*w*e**(-a*w)/(2*a)` |
| 450 | `353f07f8` | `Row` | `int_(-inf..inf) cos(w*x)/(x**2 + a**2)**2 dx (a > 0)` | `pi*(1 + a*abs(w))*e**(-a*abs(w))/(2*a**3)` |
| 451 | `36c1a8f2` | `Row` | `int_(-inf..inf) cos(w*x)/((x**2 + a**2)*(x**2 + b**2)) dx (a != b, a, b > 0)` | `(pi/(b**2 - a**2))*(e**(-a*abs(w))/a - e**(-b*abs(w))/b)` |
| 452 | `a32b4850` | `Row` | `int_(-inf..inf) cos(w*x)/(x**4 + 1) dx (w real)` | `(pi/sqrt(2))*e**(-abs(w)/sqrt(2))*(cos(w/sqrt(2)) + sin(abs(w)/sqrt(2)))` |
| 453 | `f0ebdcdc` | `Row` | `int_(-inf..inf) x*sin(w*x)/(x**2 + a**2) dx (a > 0, w > 0)` | `pi*e**(-a*w) (conditionally convergent; Jordan lemma)` |
| 454 | `1379f66d` | `Row` | `int_(-inf..inf) e**(i*w*x)/(x - z_0) dx (w > 0, Im(z_0) > 0)` | `2*pi*i*e**(i*w*z_0); equals 0 when Im(z_0) < 0` |
| 455 | `cac588d5` | `Row` | `int_(-inf..inf) e**(i*w*x)/(x - x_0 - i*eps) dx (w > 0)` | `2*pi*i*e**(i*w*x_0)*e**(-w*eps) (eps > 0), -> 2*pi*i*e**(i*w*x_0) as eps -> 0+` |
| 456 | `bf165f41` | `Row` | `int_(0..inf) sin(x)/(x*(x**2 + a**2)) dx (a > 0)` | `(pi/(2*a**2))*(1 - e**(-a))` |
| 457 | `ae29a338` | `Row` | `int_(0..inf) (1 - cos(w*x))/x**2 dx (w real)` | `pi*abs(w)/2 (via PV of e**(i*w*z) - 1)/z**2)` |
| 458 | `0b41e66d` | `Row` | `int_(-inf..inf) sin(x)**2/x**2 dx` | `pi (via (1 - e**(2*i*z))/z**2 indented contour)` |
| 459 | `c1909169` | `Row` | `int_(-inf..inf) sin(a*x)*sin(b*x)/x**2 dx (a, b > 0)` | `pi*min(a, b)` |
| 460 | `97d013c1` | `Row` | `int_(-inf..inf) (sin(x)/x)**3 dx` | `3*pi/4` |
| 461 | `9f944fac` | `Row` | `int_(-inf..inf) (sin(x)/x)**4 dx` | `2*pi/3` |
| | | | **Gaussian, Fresnel, Dirichlet and Frullani-type integrals by contour deformation** | |
| 462 | `ae2068b7` | `Row` | `int_(-inf..inf) e**(-a*x**2 + i*b*x) dx (Re(a) > 0)` | `sqrt(pi/a)*e**(-b**2/(4*a)) (shift x -> x + i*b/(2*a), rectangle contour)` |
| 463 | `6cf719d8` | `Row` | `int_(0..inf) e**(-x**2)*cos(2*b*x) dx` | `(sqrt(pi)/2)*e**(-b**2)` |
| 464 | `94b8b5f3` | `Row` | `int_(0..inf) cos(x**2) dx = int_(0..inf) sin(x**2) dx (Fresnel)` | `sqrt(pi/8) (sector of angle pi/4, integrand e**(i*z**2))` |
| 465 | `3413c368` | `Row` | `int_(0..inf) cos(a*x**2) dx (a > 0)` | `(1/2)*sqrt(pi/(2*a))` |
| 466 | `f3d18b4b` | `Row` | `int_(0..inf) sin(a*x**2) dx (a > 0)` | `(1/2)*sqrt(pi/(2*a))` |
| 467 | `8718b517` | `Row` | `int_(-inf..inf) e**(i*a*x**2) dx (a > 0)` | `sqrt(pi/a)*e**(i*pi/4)` |
| 468 | `312cfe3c` | `Row` | `int_(0..inf) sin(x)/x dx (Dirichlet)` | `pi/2 (indented contour for e**(i*z)/z, PV and half-residue)` |
| 469 | `aa1741a4` | `Row` | `int_(0..inf) sin(a*x)/x dx` | `(pi/2)*sgn(a)` |
| 470 | `0156d747` | `Row` | `int_(0..inf) x**(a-1)*e**(i*x) dx (0 < a < 1)` | `Gamma(a)*e**(i*pi*a/2) (rotate to positive imaginary axis)` |
| 471 | `49c77662` | `Row` | `int_(0..inf) x**(a-1)*cos(x) dx (0 < a < 1)` | `Gamma(a)*cos(pi*a/2)` |
| 472 | `46699c45` | `Row` | `int_(0..inf) x**(a-1)*sin(x) dx (-1 < a < 1)` | `Gamma(a)*sin(pi*a/2)` |
| 473 | `4ceadc3c` | `Row` | `int_(0..inf) (e**(-a*x) - e**(-b*x))/x dx (a, b > 0, Frullani)` | `ln(b/a)` |
| 474 | `b4414e1a` | `Row` | `int_(0..inf) (f(a*x) - f(b*x))/x dx (Frullani, f(0) and f(inf) finite)` | `(f(0) - f(inf))*ln(b/a)` |
| 475 | `9fffbb45` | `Row` | `int_(0..inf) (cos(a*x) - cos(b*x))/x dx (a, b > 0)` | `ln(b/a)` |
| 476 | `cf7b0680` | `Row` | `int_(0..inf) (e**(-a*x) - cos(b*x))/x dx (a, b > 0)` | `ln(b/a)` |
| 477 | `af764f50` | `Row` | `int_(0..inf) (e**(-x) - e**(-2*x))/x dx` | `ln(2)` |
| | | | **Branch-cut (keyhole) and logarithmic integrals** | |
| 478 | `fc5be550` | `Row` | `int_(0..inf) x**(a-1)/(1 + x) dx (0 < a < 1)` | `pi/sin(pi*a)` |
| 479 | `8e2ed9c3` | `Row` | `int_(0..inf) x**(a-1)/(x + c) dx (0 < a < 1, c > 0)` | `pi*c**(a-1)/sin(pi*a)` |
| 480 | `66635d11` | `Row` | `int_(0..inf) x**(a-1)/(1 + x**2) dx (0 < a < 2)` | `(pi/2)/sin(pi*a/2)` |
| 481 | `b8887fd9` | `Row` | `int_(0..inf) x**(a-1)/(1 + x**n) dx (0 < a < n)` | `(pi/n)/sin(pi*a/n)` |
| 482 | `0ec6be5b` | `Row` | `int_(0..inf) x**(a-1)/(1 + x)**b dx (0 < a < b)` | `B(a, b - a) = Gamma(a)*Gamma(b - a)/Gamma(b)` |
| 483 | `d49d82c9` | `Row` | `int_(0..inf) x**(a-1)/(x**2 + 2*x*cos(phi) + 1) dx (-pi < phi < pi, 0 < a < 2)` | `pi*sin((1 - a)*phi)/(sin(phi)*sin(pi*a))` |
| 484 | `d9003aa7` | `Row` | `int_(0..inf) x**(a-1)/(1 - x) dx (0 < a < 1, Cauchy PV)` | `pi*cot(pi*a)` |
| 485 | `9f62bc90` | `Row` | `int_(0..inf) x**(a-1)/(1 - x**2) dx (0 < a < 2, Cauchy PV)` | `(pi/2)*cot(pi*a/2) (0 < a < 2)` |
| 486 | `c7f94201` | `Row` | `int_(0..inf) x**(a-1)*ln(x)/(1 + x) dx (0 < a < 1)` | `-pi**2*cos(pi*a)/sin(pi*a)**2` |
| 487 | `28c1f3ee` | `Row` | `int_(0..inf) ln(x)/(x**2 + a**2) dx (a > 0)` | `pi*ln(a)/(2*a)` |
| 488 | `436d4d4a` | `Row` | `int_(0..inf) ln(x)/(x**2 + 1) dx` | `0 (x -> 1/x symmetry)` |
| 489 | `538bfcd4` | `Row` | `int_(0..inf) ln(x)/(x**2 - 1) dx` | `pi**2/4` |
| 490 | `36dcbe24` | `Row` | `int_(0..inf) ln(x)/(x**2 + 1)**2 dx` | `-pi/4` |
| 491 | `575f757c` | `Row` | `int_(0..inf) ln(x)/(x**n + 1) dx (n > 1)` | `-pi**2*cos(pi/n)/(n**2*sin(pi/n)**2)` |
| 492 | `214268cf` | `Row` | `int_(0..inf) ln(x)/(x**2 + x + 1) dx` | `0 (symmetry x -> 1/x)` |
| 493 | `fffdf47c` | `Row` | `int_(0..inf) ln(x)/(1 + x)**2 dx` | `0` |
| 494 | `963762bc` | `Row` | `int_(0..inf) ln(x)**2/(x**2 + 1) dx` | `pi**3/8` |
| 495 | `e8db2740` | `Row` | `int_(0..inf) ln(x)**2/(x**2 + a**2) dx (a > 0)` | `(pi/(2*a))*(ln(a)**2 + pi**2/4)` |
| 496 | `1767fc42` | `Row` | `int_(0..inf) ln(1 + x**2)/(1 + x**2) dx` | `pi*ln(2)` |
| 497 | `c7335f02` | `Row` | `int_(0..inf) ln(1 + x)/(1 + x**2) dx` | `pi*ln(2)/4 + G (Catalan)` |
| 498 | `ab99a98e` | `Row` | `int_(0..inf) ln(x)/(x**3 + 1) dx (check n = 3)` | `-2*pi**2/27` |
| 499 | `e9a49c5b` | `Row` | `int_(0..inf) ln(x**2 + a**2)/(x**2 + b**2) dx (a, b > 0)` | `(pi/b)*ln(a + b)` |
| 500 | `5c66d39d` | `Row` | `int_(0..inf) x**(a-1)/(e**x - 1) dx (a > 1)` | `Gamma(a)*zeta(a) (contour: Hankel loop)` |
| 501 | `c4f37fdb` | `Row` | `int_(0..pi/2) ln(sin(t)) dt = int_(0..pi/2) ln(cos(t)) dt` | `-(pi/2)*ln(2) (from int_(0..2*pi) ln(abs(1 - e**(i*t))) dt = 0)` |
| | | | **Hyperbolic kernels and rectangle contours** | |
| 502 | `e36377f8` | `Row` | `int_(-inf..inf) e**(a*x)/(1 + e**x) dx (0 < a < 1)` | `pi/sin(pi*a) (rectangle height 2*pi*i)` |
| 503 | `dd398452` | `Row` | `int_(-inf..inf) dx/cosh(x)` | `pi` |
| 504 | `91216436` | `Row` | `int_(-inf..inf) e**(i*w*x)/cosh(x) dx` | `pi/cosh(pi*w/2)` |
| 505 | `7e156f5e` | `Row` | `int_(-inf..inf) cos(w*x)/cosh(pi*x) dx` | `1/cosh(w/2)` |
| 506 | `ef12a8c8` | `Row` | `int_(-inf..inf) e**(i*w*x)/cosh(x)**2 dx` | `pi*w/sinh(pi*w/2)` |
| 507 | `64eb6f3c` | `Row` | `int_(-inf..inf) dx/cosh(x)**2` | `2` |
| 508 | `7c4038c5` | `Row` | `int_(0..inf) x/sinh(x) dx` | `pi**2/4` |
| 509 | `07d4f41e` | `Row` | `int_(0..inf) x/(e**x - 1) dx` | `pi**2/6 = zeta(2)` |
| 510 | `6c4b0c17` | `Row` | `int_(0..inf) x**3/(e**x - 1) dx` | `pi**4/15 = Gamma(4)*zeta(4)` |
| 511 | `515ce700` | `Row` | `int_(0..inf) x/(e**x + 1) dx` | `pi**2/12` |
| 512 | `be80a8aa` | `Row` | `int_(0..inf) x**2/cosh(x)**2 dx` | `pi**2/12` |
| 513 | `5804142e` | `Row` | `int_(-inf..inf) x*e**(a*x)/(1 + e**x) dx (0 < a < 1)` | `-pi**2*cos(pi*a)/sin(pi*a)**2` |
| | | | **Infinite sums and series by residues (pi*cot and pi*csc kernels)** | |
| 514 | `becfcf15` | `Row` | `sum_(n=-inf..inf) 1/(n**2 + a**2) (a > 0)` | `(pi/a)*coth(pi*a)` |
| 515 | `fc841ba0` | `Row` | `sum_(n=1..inf) 1/(n**2 + a**2) (a > 0)` | `(pi*a*coth(pi*a) - 1)/(2*a**2)` |
| 516 | `41e96f87` | `Row` | `sum_(n=-inf..inf) (-1)**n/(n**2 + a**2) (a > 0)` | `pi/(a*sinh(pi*a))` |
| 517 | `d34d9e60` | `Row` | `sum_(n=-inf..inf) 1/(n + a)**2 (a not integer)` | `pi**2/sin(pi*a)**2` |
| 518 | `24185e30` | `Row` | `sum_(n=-inf..inf) 1/(n + a) (symmetric limit, a not integer)` | `pi*cot(pi*a)` |
| 519 | `55e7ebf0` | `Row` | `sum_(n=-inf..inf) (-1)**n/(n + a) (symmetric limit)` | `pi/sin(pi*a)` |
| 520 | `230aeaff` | `Row` | `sum_(n=1..inf) 1/(n**2 - a**2) (a not integer)` | `1/(2*a**2) - pi*cot(pi*a)/(2*a)` |
| 521 | `ffa92369` | `Row` | `sum_(n=1..inf) (-1)**n/(n**2 - a**2) (a not integer)` | `1/(2*a**2) - pi/(2*a*sin(pi*a))` |
| 522 | `cf973d45` | `Row` | `sum_(n=-inf..inf) 1/(n**2 + a**2)**2 (a > 0)` | `pi*coth(pi*a)/(2*a**3) + pi**2/(2*a**2*sinh(pi*a)**2)` |
| 523 | `e2f99dcb` | `Row` | `sum_(n=1..inf) 1/(n**2*(n**2 + a**2)) (a > 0)` | `(1/a**2)*(pi**2/6 - (pi*a*coth(pi*a) - 1)/(2*a**2))` |
| 524 | `e198cba2` | `Row` | `sum_(n=-inf..inf) 1/(n**2 + n + 1)` | `(2*pi/sqrt(3))*tanh(pi*sqrt(3)/2)` |
| 525 | `03172366` | `Row` | `sum_(n=-inf..inf) 1/((n + a)**2 + b**2) (b > 0)` | `(pi/b)*sinh(2*pi*b)/(cosh(2*pi*b) - cos(2*pi*a))` |
| 526 | `1c42cac5` | `Row` | `sum_(n=1..inf) 1/n**2 = zeta(2)` | `pi**2/6` |
| 527 | `b3d557f5` | `Row` | `sum_(n=1..inf) 1/n**4 = zeta(4)` | `pi**4/90` |
| 528 | `f91d0a25` | `Row` | `sum_(n=1..inf) 1/n**6 = zeta(6)` | `pi**6/945` |
| 529 | `208177e5` | `Row` | `sum_(n=1..inf) 1/n**8 = zeta(8)` | `pi**8/9450` |
| 530 | `016b50cf` | `Row` | `sum_(n=1..inf) 1/n**10 = zeta(10)` | `pi**10/93555` |
| 531 | `e853b777` | `Row` | `sum_(n=1..inf) 1/n**12 = zeta(12)` | `691*pi**12/638512875` |
| 532 | `c9937b7e` | `Row` | `zeta(2*k) in closed form (k >= 1)` | `(-1)**(k+1)*B_(2k)*(2*pi)**(2*k)/(2*(2*k)!) (residue of pi*cot(pi*z)/z**(2k) at 0 equals -2*zeta(2k))` |
| 533 | `a5f19ff2` | `Row` | `sum_(n=1..inf) (-1)**(n+1)/n**2 = eta(2)` | `pi**2/12` |
| 534 | `f4cf9b5e` | `Row` | `sum_(n=1..inf) (-1)**(n+1)/n**4 = eta(4)` | `7*pi**4/720` |
| 535 | `a5cd7bd4` | `Row` | `sum_(n=1..inf) 1/(2*n - 1)**2` | `pi**2/8` |
| 536 | `a3cd78ae` | `Row` | `sum_(n=1..inf) 1/(2*n - 1)**4` | `pi**4/96` |
| 537 | `742b9105` | `Row` | `sum_(n=0..inf) (-1)**n/(2*n + 1) (Leibniz)` | `pi/4 (residue of pi*sec... kernel pi/cos(pi*z)/(2*z+1))` |
| 538 | `c5467470` | `Row` | `sum_(n=0..inf) (-1)**n/(2*n + 1)**3` | `pi**3/32` |
| 539 | `cb467de2` | `Row` | `sum_(n=0..inf) (-1)**n/(2*n + 1)**5` | `5*pi**5/1536` |
| 540 | `3d68da8a` | `Row` | `sum_(n=-inf..inf) 1/(n**2 + a**2) with a -> 0 on n != 0` | `sum_(n >= 1) 1/n**2 = pi**2/6 (limit of (pi*a*coth(pi*a) - 1)/(2*a**2))` |
| 541 | `14ef2464` | `Row` | `sum_(n=1..inf) 1/(n**2 + 1)` | `(pi*coth(pi) - 1)/2 = 1.0766740474...` |
| 542 | `c74a6ca9` | `Row` | `sum_(n=1..inf) 1/(n*(n + 1))` | `1 (telescoping; residues of pi*cot(pi*z)/(z*(z+1)))` |
| 543 | `ffa92369` | `Row` | `sum_(n=1..inf) (-1)**n/(n**2 - a**2) (a not integer)` | `1/(2*a**2) - pi/(2*a*sin(pi*a))` |
| 544 | `059fcf5a` | `Row` | `sum_(n=1..inf) 1/(n**2 + a**2)**2 (a > 0)` | `(1/2)*(pi*coth(pi*a)/(2*a**3) + pi**2/(2*a**2*sinh(pi*a)**2) - 1/a**4)` |
| 545 | `12592d51` | `Row` | `sum_(n=-inf..inf) 1/((n**2 + a**2)*(n**2 + b**2)) (a != b, a, b > 0)` | `(1/(b**2 - a**2))*(pi*coth(pi*a)/a - pi*coth(pi*b)/b)` |
| 546 | `488872ed` | `Row` | `sum_(n=-inf..inf) (-1)**n/(n + a)**2` | `pi**2*cos(pi*a)/sin(pi*a)**2` |
| 547 | `2833c776` | `Row` | `sum_(n=-inf..inf) 1/(n + a)**3 (symmetric)` | `pi**3*cos(pi*a)/sin(pi*a)**3` |
| 548 | `658e0924` | `Row` | `pi*cot(pi*z) (Mittag-Leffler partial fractions)` | `1/z + sum_(n=1..inf) 2*z/(z**2 - n**2) (z not an integer)` |
| 549 | `8a4ce337` | `Row` | `sum_(n=1..inf) cos(n*t)/(n**2 + a**2) (0 <= t <= 2*pi)` | `(pi/(2*a))*cosh(a*(pi - t))/sinh(pi*a) - 1/(2*a**2)` |


### Part P06 — TRANSFORMS BY RESIDUES, PRINCIPAL VALUES, HILBERT TRANSFORM, KRAMERS-KRONIG, SOKHOTSKI-PLEMELJ AND PERRON  (leaves 550..608)


#### P06.C01 Core Rules  (leaves 550..590, 41 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 550 | `498fd4e3` | `Rule` | `Bromwich Inversion Integral` | `f(t) = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) F(s)*e**(s*t) ds with c right of all singularities; close left for t > 0 (sum of residues) and right for t < 0 (zero for causal F)` |
| 551 | `47b1a5ea` | `Rule` | `Bromwich Closing Condition: F(s)` | `0 uniformly on the left arcs (Jordan-type, e**(s*t) bounded by e**(c*t) there) so the arc integral vanishes for t > 0; for e**(-s*T)*F(s) close left only when t > T` |
| 552 | `9efc1d62` | `Rule` | `Laplace Inversion with Branch Cut` | `F(s) = s**(-a) (a > 0) has a branch point at 0; deform the Bromwich line into a Hankel loop around the negative real axis to get L^(-1){s**(-a)}(t) = t**(a-1)/Gamma(a), in particular 1/sqrt(pi*t) for a = 1/2` |
| 553 | `8a077009` | `Rule` | `Laplace Inversion with Infinitely Many Poles` | `periodic structure of poles gives Fourier-series type answers (sum_k Res(F(s)*e**(s*t), s_k) converges conditionally; use symmetric partial sums)` |
| 554 | `f847b52d` | `Rule` | `Inverse Z-Transform by Residues` | `x[n] = (1/(2*pi*i)) oint X(z)*z**(n-1) dz over a circle in the ROC = sum of residues of X(z)*z**(n-1) inside; for n < 0 poles at z = 0 contribute` |
| 555 | `1ef9c307` | `Rule` | `Inverse Z-Transform (Anti-Causal Case)` | `ROC abs(z) < r: x[n] = -sum of residues of X(z)*z**(n-1) outside the circle (including infinity)` |
| 556 | `38ab865c` | `Rule` | `Inverse Fourier Transform by Residues` | `f(x) = (1/(2*pi)) int F(w)*e**(i*w*x) dw = i * sum_(Im(w_k)>0) Res(F(w)*e**(i*w*x)) for x > 0 and -i * sum_(Im<0) Res for x < 0 (Jordan lemma)` |
| 557 | `46bd4c01` | `Rule` | `Fourier Transform of a Rational Function` | `int_(-inf..inf) P(x)/Q(x) * e**(-i*w*x) dx with deg Q >= deg P + 1: close in the lower half-plane for w > 0 (factor -2*pi*i) and in the upper half-plane for w < 0` |
| 558 | `8391545f` | `Rule` | `Fourier Transform of the Lorentzian` | `int_(-inf..inf) e**(-i*w*x)/(x**2 + a**2) dx = pi*e**(-a*abs(w))/a (a > 0): two-sided exponential decays in w` |
| 559 | `bd4e0be3` | `Rule` | `Fourier Transform of the Poisson Kernel` | `int_(-inf..inf) (a/(pi*(x**2 + a**2))) * e**(-i*w*x) dx = e**(-a*abs(w)) (characteristic function of the Cauchy distribution)` |
| 560 | `f833c9cc` | `Rule` | `Laplace Transform of sin(t)/t` | `int_0^inf e**(-s*t)*sin(t)/t dt = arctan(1/s) (s > 0), equal to pi/2 - arctan(s)` |
| 561 | `c2111f12` | `Rule` | `Hilbert Transform Definition` | `(H f)(y) = (1/pi) P.V. int_(-inf..inf) f(x)/(y - x) dx; Fourier multiplier -i*sgn(w) (convention f_hat(w) = int f*e**(-i*w*x) dx), H**2 = -I, H unitary on L**2(R)` |
| 562 | `48fa3948` | `Rule` | `Hilbert Transform by Residues` | `f = Re(F) with F analytic in the upper half-plane and decaying => H f = Im F (analytic signal f + i*H f extends holomorphically to Im z > 0)` |
| 563 | `8baacf7a` | `Rule` | `Analytic Signal` | `f_a = f + i*H f has Fourier spectrum 2*f_hat(w) for w > 0 and 0 for w < 0 (positive-frequency part), the basis of instantaneous amplitude and phase` |
| 564 | `21e0665e` | `Rule` | `Hilbert Transform of Boundary Values` | `u + i*v holomorphic in the upper half-plane, bounded and decaying => v = H u and u = -H v + constant (Schwarz-Poisson relations)` |
| 565 | `46ecd5d3` | `Rule` | `Plemelj Formulae (Cauchy Integral)` | `F(z) = (1/(2*pi*i)) int_Gamma phi(t)/(t - z) dt with phi Holder on a smooth arc => F^+(t_0) - F^-(t_0) = phi(t_0), F^+(t_0) + F^-(t_0) = (1/(pi*i)) P.V. int_Gamma phi(t)/(t - t_0) dt (+ = left side of oriented Gamma)` |
| 566 | `da23da36` | `Rule` | `Sokhotski-Plemelj Distribution Identity` | `1/(x - x_0 +- i*0) = P.V. 1/(x - x_0) -+ i*pi*delta(x - x_0) as distributions on R` |
| 567 | `7b7e41cb` | `Rule` | `Sokhotski-Plemelj for Fourier` | `int_0^inf e**(i*w*x) dx = pi*delta(w) + i*P.V.(1/w) (Fourier transform of the Heaviside function H(x))` |
| 568 | `3462f652` | `Rule` | `Plemelj-Privalov Theorem` | `phi in C**(0, alpha) (Holder, 0 < alpha < 1) on a smooth contour => Cauchy integral F^+ and F^- are in C**(0, alpha) up to the contour and the singular integral operator S phi = (1/(pi*i)) P.V. int phi/(t - t_0) dt maps C**(0, alpha) to itself` |
| 569 | `4dfedf17` | `Rule` | `Plemelj-Privalov Endpoint Case` | `for alpha = 1 (Lipschitz) the Cauchy integral is only Holder of every order below 1 (logarithmic loss); for L**p, 1 < p < inf, the Cauchy singular operator is bounded (M. Riesz)` |
| 570 | `edce6e9d` | `Rule` | `Singular Integral Operator Involution` | `for S phi(t_0) = (1/(pi*i)) P.V. int_Gamma phi(t)/(t - t_0) dt on a smooth closed contour and Holder phi, S**2 = I (Plemelj formulas applied twice); the Poincare-Bertrand formula gives the order exchange of two P.V. integrals` |
| 571 | `290f25b2` | `Rule` | `Riemann-Hilbert Problem (Scalar, Additive): F^+(t) - F^-(t) = g(t) on Gamma with F` | `0 at infinity has the unique solution F(z) = (1/(2*pi*i)) int g(t)/(t - z) dt` |
| 572 | `15ff5ace` | `Rule` | `Riemann-Hilbert Problem (Scalar, Multiplicative): F^+ = G*F^- on a closed contour with G Holder, nonvanishing and of winding number 0, F` | `1 at infinity, has the solution F(z) = exp((1/(2*pi*i)) int ln G(t)/(t - z) dt) (Plemelj: the exponent jumps by ln G)` |
| 573 | `8854d664` | `Rule` | `Wiener-Hopf Factorization` | `K(w) = K^+(w)*K^-(w) with K^+ analytic and nonvanishing in Im w > 0, K^- in Im w < 0, obtained from ln K = (ln K)^+ + (ln K)^- by Cauchy integrals (Liouville then closes the argument)` |
| 574 | `b3bf9926` | `Rule` | `Kramers-Kronig Relations` | `chi analytic in Im w > 0 and decaying: Re chi(w) = (1/pi) P.V. int Im chi(w')/(w' - w) dw', Im chi(w) = -(1/pi) P.V. int Re chi(w')/(w' - w) dw' (causality of the response, e**(-i*w*t) convention)` |
| 575 | `1f9f3fa3` | `Rule` | `Kramers-Kronig on the Half-Line` | `for real response (chi(-w) = conj(chi(w))): Re chi(w) = (2/pi) P.V. int_0^inf w'*Im chi(w')/(w'**2 - w**2) dw', Im chi(w) = -(2*w/pi) P.V. int_0^inf Re chi(w')/(w'**2 - w**2) dw'` |
| 576 | `026c6fa0` | `Rule` | `Kramers-Kronig for the Refractive Index` | `n(w) - 1 = (c/pi) P.V. int_0^inf alpha(w')/(w'**2 - w**2) dw' (alpha = absorption coefficient)` |
| 577 | `a768bfe5` | `Rule` | `Dispersion Relation with One Subtraction` | `Re chi(w) = Re chi(w_0) + ((w - w_0)/pi) P.V. int Im chi(w')/((w' - w)*(w' - w_0)) dw' (improves convergence when chi does not decay)` |
| 578 | `5b7f15a2` | `Rule` | `Sum Rule (High-Frequency Limit): chi(w) ~ -A/w**2 as w` | `inf implies int_0^inf w'*Im chi(w') dw' = pi*A/2 (f-sum rule type, from the Kramers-Kronig integral at large w)` |
| 579 | `8b295998` | `Rule` | `Titchmarsh Theorem` | `for f in L**2(R) the following are equivalent: (a) f_hat(w) = 0 for w < 0; (b) f is the boundary value of a function in the Hardy class H**2 of the upper half-plane; (c) f and its Hilbert transform satisfy H f = -i f (or the Kramers-Kronig pair)` |
| 580 | `a37e7413` | `Rule` | `Paley-Wiener Theorem (Fourier Support)` | `f in L**2 has f_hat supported in [-a, a] iff f extends to an entire function of exponential type a with L**2 restriction to R; f_hat supported in [0, inf) iff f extends to H**2 of the upper half-plane` |
| 581 | `3339b69a` | `Rule` | `Poisson Integral Formula` | `u(x + i*y) = (1/pi) int y*f(t)/((x - t)**2 + y**2) dt harmonic extension of f to Im z > 0 (real part of Cauchy-type integral); for the unit disk u(r*e**(i*theta)) = (1/(2*pi)) int (1 - r**2)/(1 - 2*r*cos(theta - phi) + r**2) f(phi) dphi` |
| 582 | `dd866519` | `Rule` | `Schwarz Integral Formula` | `F(z) = (1/(2*pi*i)) int_0^(2*pi) ((e**(i*phi) + z)/(e**(i*phi) - z)) * u(phi) dphi + i*c holomorphic in the disk with Re F = u on the boundary` |
| 583 | `df333c77` | `Rule` | `Conjugate Function on the Circle` | `v(theta) = (1/(2*pi)) P.V. int u(phi)*cot((theta - phi)/2) dphi; for u = cos(n*theta) the conjugate is sin(n*theta)` |
| 584 | `ebe355dd` | `Rule` | `Perron's Formula` | `sum_(n<=x) a_n = (1/(2*pi*i)) int_(c-i*inf..c+i*inf) A(s)*x**s/s ds (A(s) = sum a_n*n**(-s), c > abscissa of absolute convergence, x not an integer; weight a_x/2 at integers); residues at poles of A(s)*x**s/s give main terms` |
| 585 | `0017dc63` | `Rule` | `Perron Formula for the Summatory Function of Primes` | `psi(x) = sum_(n<=x) Lambda(n) = x - sum_rho x**rho/rho - ln(2*pi) - (1/2)*ln(1 - x**(-2)) (explicit formula, residues of -zeta'/zeta(s)*x**s/s)` |
| 586 | `4aa69451` | `Rule` | `Perron Formula for the Divisor Function` | `sum_(n<=x) d(n) = x*ln(x) + (2*gamma_E - 1)*x + Delta(x) with Delta(x) = O(x**(1/3)) (double pole of zeta(s)**2*x**s/s at s = 1)` |
| 587 | `0a36224b` | `Rule` | `Prime Number Theorem via Residues` | `psi(x) ~ x (hence pi(x) ~ x/ln(x)) follows from the simple pole of zeta(s) at s = 1 (main term x in Perron's formula) and zeta(1 + i*t) != 0 for real t (Wiener-Ikehara or contour shifting)` |
| 588 | `d84cd9ea` | `Rule` | `Wiener-Ikehara Tauberian Theorem` | `if A(s) = int_1^inf f(x) x**(-s-1) dx with f nondecreasing and A(s) - c/(s - 1) extends continuously to Re s >= 1, then f(x) ~ c*x` |
| 589 | `da9c7f9a` | `Rule` | `Hardy-Littlewood Circle Method` | `coefficients a_n = (1/(2*pi*i)) oint F(z)/z**(n+1) dz split into major arcs near rational points e**(2*pi*i*h/k) where residue-like singular behavior dominates (Hardy-Ramanujan p(n) ~ e**(pi*sqrt(2*n/3))/(4*n*sqrt(3)))` |
| 590 | `26b92eec` | `Rule` | `Rademacher Series for Partitions` | `p(n) = (1/(pi*sqrt(2))) sum_(k>=1) A_k(n)*sqrt(k) d/dn [ sinh((pi/k)*sqrt((2/3)*(n - 1/24)))/sqrt(n - 1/24) ] (circle method with exact residue-type contributions)` |


#### P06.C02 Hilbert and Dispersion Pairs Table  (leaves 591..608, 18 leaves)

| ord | key | kind | expression | Hilbert transform (H f)(y) = (1/pi) P.V. int f(x)/(y - x) dx |
|---:|:---|:---|:---|:---|
| | | | **Hilbert transform pairs** | |
| 591 | `b642425f` | `Row` | `cos(x)` | `sin(y)` |
| 592 | `3e55e6c4` | `Row` | `sin(x)` | `-cos(y)` |
| 593 | `aa54e804` | `Row` | `e**(i*x)` | `-i*e**(i*y) (positive frequency is multiplied by -i)` |
| 594 | `5c65fa6c` | `Row` | `1/(1 + x**2)` | `y/(1 + y**2)` |
| 595 | `124d0649` | `Row` | `x/(1 + x**2)` | `-1/(1 + y**2)` |
| 596 | `4f936dd0` | `Row` | `a/(x**2 + a**2) (a > 0)` | `y/(y**2 + a**2)` |
| 597 | `47e27e4d` | `Row` | `x/(x**2 + a**2) (a > 0)` | `-a/(y**2 + a**2)` |
| 598 | `c91d10ab` | `Row` | `sin(x)/x` | `(1 - cos(y))/y` |
| 599 | `c8a28180` | `Row` | `delta(x)` | `1/(pi*y)` |
| 600 | `5e0495da` | `Row` | `1/x (P.V.)` | `-pi*delta(y)` |
| 601 | `0691ea25` | `Row` | `constant` | `0` |
| 602 | `eeffd0ba` | `Row` | `rect: 1 for abs(x) < 1, else 0` | `(1/pi)*ln(abs((y + 1)/(y - 1)))` |
| 603 | `05fe6c40` | `Row` | `e**(-x**2)` | `(2/sqrt(pi)) * D(y) with D the Dawson function e**(-y**2)*int_0^y e**(t**2) dt` |
| | | | **Dispersion relation pairs (Kramers-Kronig, e**(-i*w*t) convention)** | |
| 604 | `1120ec3d` | `Row` | `chi(w) = 1/(w_0**2 - w**2 - i*gamma*w) (damped oscillator)` | `analytic in Im w > 0 (poles at w = -i*gamma/2 +- sqrt(w_0**2 - gamma**2/4)), so Re chi and Im chi satisfy the K-K pair` |
| 605 | `6fc7e119` | `Row` | `chi(w) = 1/(w_0 - w - i*gamma) (Lorentz line)` | `Im chi = gamma/((w_0 - w)**2 + gamma**2) and Re chi = (w_0 - w)/((w_0 - w)**2 + gamma**2) form a Hilbert pair` |
| 606 | `df8829f2` | `Row` | `Drude conductivity sigma(w) = sigma_0/(1 - i*w*tau)` | `Re sigma = sigma_0/(1 + w**2*tau**2), Im sigma = sigma_0*w*tau/(1 + w**2*tau**2); K-K holds, with int_(-inf..inf) Re sigma dw = pi*sigma_0/tau` |
| 607 | `5afa42ef` | `Row` | `Debye relaxation epsilon(w) = epsilon_inf + (epsilon_s - epsilon_inf)/(1 - i*w*tau)` | `K-K pair between epsilon'(w) and epsilon''(w) = (epsilon_s - epsilon_inf)*w*tau/(1 + w**2*tau**2)` |
| 608 | `7ed9aed9` | `Row` | `Fourier transform of a causal function chi(t) = H(t)*e**(-gamma*t)*sin(w_0*t)/w_0` | `1/((w_0**2 + gamma**2) - w**2 - 2*i*gamma*w) with poles at w = -i*gamma +- w_0 (analytic in Im w > -gamma, e**(i*w*t) convention)` |


### Part P07 — RIEMANN SURFACES, ABELIAN DIFFERENTIALS AND MULTIVARIABLE RESIDUES  (leaves 609..651)


#### P07.C01 Core Rules  (leaves 609..651, 43 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 609 | `de3b0fcf` | `Rule` | `Residue of a Meromorphic 1-Form` | `Res_p(omega) = (1/(2*pi*i)) oint_(small loop around p) omega, independent of the local coordinate (f(z) dz transforms with the Jacobian)` |
| 610 | `e7246cc9` | `Rule` | `Residue Theorem on a Compact Riemann Surface (Detailed)` | `M compact, omega meromorphic 1-form => sum_(p in M) Res_p(omega) = 0 (Stokes on M minus small disks)` |
| 611 | `7a8c8755` | `Rule` | `No Single Simple Pole for a Differential` | `no meromorphic 1-form on a compact Riemann surface has exactly one simple pole and no other poles (the residue sum would be nonzero)` |
| 612 | `b1124cf2` | `Rule` | `Meromorphic Function with One Simple Pole` | `exists iff the surface has genus 0 (degree-one map to the sphere); on genus g >= 1 a function with a single pole has order >= 2 (Weierstrass gap sequence)` |
| 613 | `73d6329a` | `Rule` | `Degree of Divisor of a Function` | `for meromorphic f != 0 on compact M, deg(div f) = sum_p ord_p(f) = 0 (number of zeros equals number of poles; argument principle on M)` |
| 614 | `10576409` | `Rule` | `Residues of the Logarithmic Differential` | `Res_p(df/f) = ord_p(f), so sum_p ord_p(f) = 0 follows from the residue theorem` |
| 615 | `a84afe73` | `Rule` | `Degree of the Canonical Divisor` | `a meromorphic 1-form has deg(div omega) = 2*g - 2 (g = genus); the sphere has -2, the torus 0` |
| 616 | `b96155c4` | `Rule` | `Riemann-Roch Theorem` | `l(D) - l(K - D) = deg(D) - g + 1, with l(D) = dim of meromorphic functions f with div f + D >= 0 and K the canonical divisor` |
| 617 | `307303ac` | `Rule` | `Serre Duality (Residue Pairing): H**1(M, O(D)) and H**0(M, Omega(-D)) are dual under (class of (f_p), omega)` | `sum_p Res_p(f_p * omega) (adelic or principal-part representation)` |
| 618 | `af196cd9` | `Rule` | `Abelian Differentials of the First Kind` | `holomorphic 1-forms; dimension g; on the torus C/(Z + tau*Z) the form dz` |
| 619 | `539072d5` | `Rule` | `Abelian Differentials of the Second Kind` | `meromorphic 1-forms with all residues zero (principal parts have no 1/z terms); example wp(z) dz` |
| 620 | `32ea9ec2` | `Rule` | `Abelian Differentials of the Third Kind` | `meromorphic 1-forms with simple poles and nonzero residues; omega_(P,Q) has residues +1 at P and -1 at Q and zero a-periods (normalized)` |
| 621 | `cdb75247` | `Rule` | `Riemann Bilinear Relations (Holomorphic)` | `for closed 1-forms omega, eta on a genus g surface with canonical homology basis (a_i, b_i), int_M omega ^ eta = sum_i (int_(a_i) omega * int_(b_i) eta - int_(b_i) omega * int_(a_i) eta)` |
| 622 | `e882a244` | `Rule` | `Riemann Bilinear Relation (Second Kind)` | `holomorphic omega, second-kind eta, f local primitive of omega: sum_i (A_i(omega) B_i(eta) - B_i(omega) A_i(eta)) = 2*pi*i * sum_p Res_p(f * eta)` |
| 623 | `2aba5cd5` | `Rule` | `Period Matrix Positivity` | `normalized holomorphic forms with a-periods delta_ij have symmetric b-period matrix tau with Im tau positive definite (Riemann bilinear relations applied to omega ^ conj(omega))` |
| 624 | `6ce31b5b` | `Rule` | `Abel's Theorem` | `divisor D on a compact surface is principal iff deg D = 0 and its Abel-Jacobi image sum_i int_(P_0)^(P_i) omega_k = 0 in the Jacobian C**g / (Z**g + tau*Z**g)` |
| 625 | `a352c320` | `Rule` | `Residue Theorem for Elliptic Functions` | `sum of residues of an elliptic function over a period parallelogram is zero; order >= 2; sum of zeros minus sum of poles is a lattice point (Abel)` |
| 626 | `c6ef8ffa` | `Rule` | `Weierstrass Curve` | `(wp')**2 = 4*wp**3 - g_2*wp - g_3 and (x, y) = (wp(z), wp'(z)) uniformizes y**2 = 4*x**3 - g_2*x - g_3; dx/y = dz holomorphic of the first kind` |
| 627 | `b59500bf` | `Rule` | `Hyperelliptic Differentials` | `y**2 = P(x), deg P = 2g + 1 or 2g + 2 square-free: holomorphic differentials x**k dx/y, k = 0, ..., g - 1; x**k dx/y for k >= g have poles at infinity` |
| 628 | `9324c3e3` | `Rule` | `Residue at Infinity for Algebraic Functions` | `Res_inf (R(x, y) dx) computed in the local parameter t at the point(s) over x = inf (t = 1/x unramified, t = x**(-1/2) at a branch point)` |
| 629 | `9ebb9b74` | `Rule` | `Residue Theorem for Algebraic Function Integrals` | `sum over all points of the Riemann surface of R(x, sqrt(P(x))) dx of residues vanishes; for P of degree 2 this reduces to rational parametrizations` |
| 630 | `0e62aeb7` | `Rule` | `Branched Cover Residue Formula (Trace): for a finite holomorphic map pi: M` | `N of degree d and 1-form omega on M, Res_q(trace(omega)) = sum_(p in pi**(-1)(q)) Res_p(omega) (residues are compatible with traces)` |
| 631 | `9171d966` | `Rule` | `Poincare-Lelong Equation` | `(i/pi) partial partial-bar ln abs(f) = sum_a m_a*delta_a in C for meromorphic f (delta_a Dirac mass, m_a = order); residues of f'/f are the point masses` |
| 632 | `e953a667` | `Rule` | `Grothendieck Residue (Definition)` | `for f = (f_1, ..., f_n) with isolated common zero 0, Res_0 [g dz_1 ^ ... ^ dz_n / (f_1 ... f_n)] = (1/(2*pi*i)**n) int_Gamma g dz_1 ^ ... ^ dz_n/(f_1 ... f_n), Gamma = {abs(f_j) = eps_j} oriented by d(arg f_1) ^ ... ^ d(arg f_n) >= 0` |
| 633 | `84dd3a24` | `Rule` | `Grothendieck Residue (Simple Zero)` | `if the Jacobian J(0) = det(df_i/dz_j)(0) != 0 then Res_0 [g dz/(f_1 ... f_n)] = g(0)/J(0)` |
| 634 | `760b1818` | `Rule` | `Grothendieck Residue (Monomial Case)` | `Res_0 [g dz_1 ^ ... ^ dz_n / (z_1**(a_1) ... z_n**(a_n))] = coefficient of z_1**(a_1 - 1) ... z_n**(a_n - 1) in g` |
| 635 | `62aa44c1` | `Rule` | `Grothendieck Transformation Law` | `if g_i = sum_j A_ij*f_j with A holomorphic matrix, then Res_0 [h*det(A) dz/(g_1 ... g_n)] = Res_0 [h dz/(f_1 ... f_n)]` |
| 636 | `4c479e65` | `Rule` | `Local Duality (Residue Pairing): the pairing (g, h)` | `Res_0 [g*h dz/(f_1 ... f_n)] on the local algebra O_0/(f_1, ..., f_n) is nondegenerate (Gorenstein duality)` |
| 637 | `3b489e34` | `Rule` | `Jacobian Residue Equals Local Multiplicity` | `Res_0 [ J(z) dz/(f_1 ... f_n) ] = dim_C O_0/(f_1, ..., f_n) = local degree of f at 0` |
| 638 | `f46f9dbf` | `Rule` | `Euler-Jacobi Formula` | `f_1, ..., f_n polynomials of degrees d_i with no common zero at infinity, g polynomial of degree <= sum(d_i - 1) - 1 => sum over common zeros P of Res_P[g dz/(f_1 ... f_n)] = 0 (sum of g(P)/J(P) for simple zeros)` |
| 639 | `136d7a7a` | `Rule` | `Global Residue Theorem (Griffiths-Harris)` | `for compact complex manifold X, sections f_i of line bundles with isolated common zeros and appropriate degree conditions, the sum of local Grothendieck residues equals an intersection-theoretic number` |
| 640 | `192b460b` | `Rule` | `Poincare Residue (Hypersurface)` | `omega = g dz_1 ^ ... ^ dz_n/h with {h = 0} smooth and partial h/partial z_1 != 0: Res_(h=0) omega = g dz_2 ^ ... ^ dz_n/(partial h/partial z_1) restricted to {h = 0} (up to an orientation sign convention)` |
| 641 | `c91f7f05` | `Rule` | `Leray Residue Form` | `omega = (dh/h) ^ psi + theta with psi, theta holomorphic near the hypersurface => Res omega = psi restricted to {h = 0}, and oint_(tube over cycle gamma) omega = 2*pi*i * int_gamma Res omega` |
| 642 | `c898c40c` | `Rule` | `Leray Residue Theorem: the tube map tau: H_(k)(Z)` | `H_(k+1)(X minus Z) gives int_(tau(gamma)) omega = 2*pi*i * int_gamma Res omega` |
| 643 | `4bd541f6` | `Rule` | `Logarithmic Forms and Residue Sequence: 0` | `Omega**p_X -> Omega**p_X(log D) -> Omega**(p-1)_D -> 0 is exact for a smooth divisor D (residue map = Poincare residue)` |
| 644 | `eb45f548` | `Rule` | `Normal Crossings Residue` | `Res of (dz_1/z_1) ^ (dz_2/z_2) along {z_1 = z_2 = 0} equals 1 (iterated residue, order of iteration matters up to sign)` |
| 645 | `3a7f17dd` | `Rule` | `Iterated Residues` | `Res_(z_1=0) Res_(z_2=0) depends on the order when the polar divisor is not normal crossing; for F = 1/(z_1*(z_1 - z_2)) the order (z_1 first, then z_2) gives -1 while (z_2 first, then z_1) gives 0` |
| 646 | `727c5344` | `Rule` | `Multidimensional Cauchy Integral Formula (Polydisc)` | `f holomorphic on a neighborhood of the closed polydisc, f(z) = (1/(2*pi*i)**n) int_(torus) f(w)/((w_1 - z_1) ... (w_n - z_n)) dw` |
| 647 | `2524221d` | `Rule` | `Bochner-Martinelli Kernel` | `f(z) = int_(boundary of D) f(w) K(w, z) for holomorphic f on D in C**n, K(w, z) = (n-1)!/(2*pi*i)**n * sum_j (-1)**(j-1) (conj(w_j) - conj(z_j)) d(conj w) ^ dw / abs(w - z)**(2n)` |
| 648 | `56d278a8` | `Rule` | `Coleff-Herrera Residue Current` | `Res[1/(f_1 ... f_n)] = lim of the integral of phi * partial-bar(1/f_1) ^ ... ^ partial-bar(1/f_n) over a admissible tube, equals Grothendieck residue on test forms` |
| 649 | `55d900e3` | `Rule` | `Residue Calculus for Integrals over Tubes` | `int_(abs(z_1)=r_1, ..., abs(z_n)=r_n) F dz = (2*pi*i)**n * (coefficient extraction): [z_1**(-1) ... z_n**(-1)] of the Laurent expansion in the Reinhardt annulus` |
| 650 | `8ac4878e` | `Rule` | `Diagonal of a Rational Generating Function: for F(x, y) = sum f_(m,n) x**m y**n, sum_n f_(n,n) z**n = (1/(2*pi*i)) oint F(t, z/t) dt/t = sum of residues of F(t, z/t)/t at the poles t(z) with t(z)` | `0 as z -> 0 (algebraic function of z, MacMahon constant-term method)` |
| 651 | `51ecdb15` | `Rule` | `Coefficients of Rational Generating Functions` | `for n large enough that P(x)/(Q(x)*x**(n+1)) = O(x**(-2)) at infinity, [x**n] P(x)/Q(x) = -sum_(poles a != 0 of Q) Res(P(x)/(Q(x)*x**(n+1)), a) (total of all residues, including 0 and infinity, vanishes)` |


### Part P08 — ASYMPTOTICS: LAPLACE, WATSON, STATIONARY PHASE, STEEPEST DESCENT, STOKES PHENOMENON AND SINGULARITY ANALYSIS  (leaves 652..702)


#### P08.C01 Core Rules  (leaves 652..682, 31 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 652 | `9f972785` | `Rule` | `Laplace's Method (Interior Maximum): integral(a..b) g(x)*e**(lambda*phi(x)) dx ~ g(x_0)*e**(lambda*phi(x_0))*sqrt(2*pi/(lambda*abs(phi''(x_0)))) as lambda` | `+inf (phi has a unique interior maximum at x_0, phi''(x_0) < 0, g(x_0) != 0)` |
| 653 | `a92ac68e` | `Rule` | `Laplace's Method (Endpoint Maximum)` | `maximum at x = a with phi'(a) < 0 => integral(a..b) g*e**(lambda*phi) dx ~ g(a)*e**(lambda*phi(a))/(lambda*abs(phi'(a))); if phi'(a) = 0 then half of the interior Gaussian value` |
| 654 | `5ed49ea7` | `Rule` | `Watson's Lemma: f(t) = sum_(n>=0) a_n*t**((n + beta)/alpha - 1) near 0 (alpha, beta > 0), f of at most exponential growth => integral(0..inf) f(t)*e**(-lambda*t) dt ~ sum_n a_n*Gamma((n + beta)/alpha)/lambda**((n + beta)/alpha) as lambda` | `inf` |
| 655 | `35524065` | `Rule` | `Watson's Lemma (Integer Case): f(t) ~ sum a_n*t**(n + b) (b > -1) => int_0^inf f(t) e**(-s*t) dt ~ sum a_n * Gamma(n + b + 1)/s**(n + b + 1) as s` | `+inf` |
| 656 | `2bbb4719` | `Rule` | `Method of Stationary Phase (Interior)` | `int g(x)*e**(i*lambda*phi(x)) dx ~ g(x_0)*sqrt(2*pi/(lambda*abs(phi''(x_0))))*e**(i*lambda*phi(x_0) + i*(pi/4)*sgn(phi''(x_0))) at a nondegenerate stationary point` |
| 657 | `90168fb2` | `Rule` | `Method of Stationary Phase (Endpoint)` | `without interior stationary points int_a^b g(x)*e**(i*lambda*phi(x)) dx ~ [g(x)*e**(i*lambda*phi(x))/(i*lambda*phi'(x))] evaluated from a to b (leading term, phi' != 0 at the endpoints)` |
| 658 | `64a4f60f` | `Rule` | `Kelvin's Method of Stationary Phase Application` | `group velocity d w/d k arises as the stationary point of k*x - w(k)*t (waves at x/t = w'(k))` |
| 659 | `5598119a` | `Rule` | `Method of Steepest Descent` | `for int_C g(z)*e**(lambda*f(z)) dz deform C through saddles f'(z_0) = 0 along paths of constant Im f, leading term sqrt(2*pi/(-lambda*f''(z_0)))*g(z_0)*e**(lambda*f(z_0)) with the branch of sqrt chosen by the direction of the path` |
| 660 | `8dbf8c11` | `Rule` | `Saddle Point Direction` | `the steepest descent direction at z_0 is arg(z - z_0) = (pi - arg f''(z_0))/2 (mod pi); the two directions are opposite` |
| 661 | `c344674d` | `Rule` | `Lefschetz Thimble Decomposition` | `integration cycle = sum n_k*J_k over steepest descent cycles J_k of saddles z_k (Picard-Lefschetz, multiplicities n_k from intersections with ascent cycles)` |
| 662 | `a88e7155` | `Rule` | `Higher-Order Saddle Point Terms` | `int g*e**(lambda*f) dz ~ e**(lambda*f(z_0))*sqrt(2*pi/(-lambda*f''(z_0)))*(g(z_0) + c_1/lambda + c_2/lambda**2 + ...) with c_k polynomial in the Taylor coefficients of f and g at z_0 divided by powers of f''(z_0)` |
| 663 | `96911a0d` | `Rule` | `Coalescing Saddles (Airy Case)` | `two saddles with f(z) ~ -z**3/3 + t*z merge at t = 0 and the uniform approximation is an Airy function Ai(lambda**(2/3)*t)` |
| 664 | `46e7a5cd` | `Rule` | `Stokes Phenomenon` | `coefficient of a subdominant exponential in an asymptotic expansion jumps across a Stokes line (maximal dominance of the other exponential); smoothed by the error function with the Berry transition (Stokes multiplier switches on like (1/2)*(1 + erf(...)))` |
| 665 | `9b100f51` | `Rule` | `Airy Function Contour Representation` | `Ai(z) = (1/(2*pi*i)) int_(inf*e**(-i*pi/3))^(inf*e**(i*pi/3)) e**(t**3/3 - z*t) dt, also Ai(x) = (1/pi) int_0^inf cos(t**3/3 + x*t) dt` |
| 666 | `3c550a8d` | `Rule` | `Airy Asymptotics (Positive Axis): Ai(x) ~ e**(-zeta)/(2*sqrt(pi)*x**(1/4)) * sum_(k>=0) (-1)**k*u_k/zeta**k, Bi(x) ~ e**(zeta)/(sqrt(pi)*x**(1/4)) * sum u_k/zeta**k as x` | `+inf, zeta = (2/3)*x**(3/2), u_0 = 1, u_1 = 5/72` |
| 667 | `c5b0c793` | `Rule` | `Airy Asymptotics (Negative Axis): Ai(-x) ~ (1/(sqrt(pi)*x**(1/4))) * sin(zeta + pi/4), Bi(-x) ~ (1/(sqrt(pi)*x**(1/4))) * cos(zeta + pi/4) as x` | `+inf, zeta = (2/3)*x**(3/2)` |
| 668 | `8d3f51ba` | `Rule` | `Airy Stokes Lines` | `the expansion of Ai(z) in abs(arg z) < pi has Stokes lines at arg z = +-2*pi/3 (where the exponentially small e**(+zeta) switches on) and anti-Stokes lines at arg z = +-pi/3 (where the two exponentials have equal size)` |
| 669 | `79afc478` | `Rule` | `Stirling Series (Binet Form): ln Gamma(z) ~ (z - 1/2)*ln z - z + (1/2)*ln(2*pi) + sum_(k>=1) B_(2k)/(2*k*(2*k - 1)*z**(2*k-1)) as abs(z)` | `inf in abs(arg z) < pi` |
| 670 | `6818293b` | `Rule` | `Stirling Series for Factorials` | `n! ~ sqrt(2*pi*n)*(n/e)**n*(1 + 1/(12*n) + 1/(288*n**2) - 139/(51840*n**3) - ...)` |
| 671 | `f4e75094` | `Rule` | `Hankel Contour Method for Coefficients` | `[z**n] f(z) = (1/(2*pi*i)) int_H f(z) z**(-n-1) dz with H wrapping the dominant singularity; with f(z) = (1 - z/rho)**(-alpha) gives rho**(-n) n**(alpha-1)/Gamma(alpha)` |
| 672 | `acd1d41d` | `Rule` | `Darboux's Method` | `f(z) = (1 - z)**(-alpha)*g(z) with g analytic in a larger disk => [z**n] f ~ n**(alpha-1)/Gamma(alpha) * g(1) (1 + O(1/n)) for alpha not in {0, -1, -2, ...}` |
| 673 | `5c33dcac` | `Rule` | `Flajolet-Odlyzko Transfer Theorem` | `f(z) analytic in a Delta-domain at rho and f(z) = O(abs(1 - z/rho)**(-alpha) (ln(1/(1 - z/rho)))**beta) => [z**n] f(z) = O(rho**(-n)*n**(alpha-1)*(ln n)**beta); same with ~ for asymptotic equivalents` |
| 674 | `977c401f` | `Rule` | `Singularity Analysis (Square-Root Type)` | `[z**n] (1 - z)**(1/2) ~ -n**(-3/2)/(2*sqrt(pi)), [z**n] (1 - z)**(-1/2) ~ n**(-1/2)/sqrt(pi)` |
| 675 | `0123b264` | `Rule` | `Singularity Analysis (Logarithmic)` | `[z**n] ln(1/(1 - z)) = 1/n exactly; [z**n] (1 - z)**(-1) ln(1/(1 - z)) = H_n ~ ln(n) + gamma_E` |
| 676 | `e407edb1` | `Rule` | `Saddle-Point Method for Coefficients` | `[z**n] f(z) = (1/(2*pi*i)) oint f(z) z**(-n-1) dz ~ f(r)/(r**n*sqrt(2*pi*B(r))) with r the saddle (r*f'(r)/f(r) = n) and B(r) the variance parameter (admissible functions of Hayman)` |
| 677 | `7c6e4462` | `Rule` | `Hayman Admissibility Example` | `f(z) = e**z has saddle r = n, B = n and [z**n] e**z = 1/n! ~ e**n/(n**n*sqrt(2*pi*n)) (Stirling)` |
| 678 | `04fa76ea` | `Rule` | `Perron-Type Evaluation of Harmonic Sums: sum_(k>=0) a_k*f(k*x) as x` | `0 via Mellin transform and residues of F(s)*A(s)*x**(-s) (poles of F(s) and of the Dirichlet series A(s))` |
| 679 | `087707a9` | `Rule` | `Uniform Asymptotics (Bessel Large Order)` | `J_nu(nu*z) ~ e**(nu*(sqrt(1 - z**2) - ln((1 + sqrt(1 - z**2))/z)))/sqrt(2*pi*nu*sqrt(1 - z**2)) for 0 < z < 1 (Debye), via saddle of the Sommerfeld integral` |
| 680 | `68b4e4c0` | `Rule` | `Bessel Large-Argument Asymptotics: J_nu(x) ~ sqrt(2/(pi*x))*cos(x - nu*pi/2 - pi/4), Y_nu(x) ~ sqrt(2/(pi*x))*sin(x - nu*pi/2 - pi/4), H_nu^(1)(x) ~ sqrt(2/(pi*x))*e**(i*(x - nu*pi/2 - pi/4)) as x` | `+inf` |
| 681 | `858a2b74` | `Rule` | `Modified Bessel Large-Argument Asymptotics: I_nu(x) ~ e**x/sqrt(2*pi*x)*(1 - (4*nu**2 - 1)/(8*x) + ...), K_nu(x) ~ sqrt(pi/(2*x))*e**(-x)*(1 + (4*nu**2 - 1)/(8*x) + ...) as x` | `+inf` |
| 682 | `2028d10e` | `Rule` | `Legendre Large-Degree Asymptotics (Laplace-Heine): P_n(cos(theta)) ~ sqrt(2/(pi*n*sin(theta)))*cos((n + 1/2)*theta - pi/4) as n` | `inf, 0 < theta < pi (steepest descent on Laplace's integral)` |


#### P08.C02 Asymptotic Methods Table  (leaves 683..702, 20 leaves)

| ord | key | kind | expression | asymptotic result and conditions |
|---:|:---|:---|:---|:---|
| | | | **Laplace and Watson type integrals** | |
| 683 | `9069b9a0` | `Row` | `int_0^inf e**(-lambda*t)/(1 + t) dt` | `1/lambda - 1/lambda**2 + 2!/lambda**3 - 3!/lambda**4 + ... (lambda -> +inf, Watson)` |
| 684 | `0071c37b` | `Row` | `E_1(x) = int_x^inf e**(-t)/t dt` | `(e**(-x)/x)*(1 - 1/x + 2!/x**2 - 3!/x**3 + ...) (x -> +inf)` |
| 685 | `f3898c68` | `Row` | `erfc(x)` | `(e**(-x**2)/(x*sqrt(pi)))*(1 - 1/(2*x**2) + 3/(4*x**4) - 15/(8*x**6) + ...) (x -> +inf)` |
| 686 | `5a08ada8` | `Row` | `int_0^1 e**(-lambda*x**2) dx` | `(1/2)*sqrt(pi/lambda) + O(e**(-lambda)) (lambda -> +inf)` |
| 687 | `4ef879bd` | `Row` | `int_0^(pi/2) e**(-lambda*sin(t)) dt` | `1/lambda + 1/lambda**3 + 9/lambda**5 + ... (Watson with sin t = t - t**3/6 ...)` |
| 688 | `56e786b2` | `Row` | `int_0^inf t**(-1/2)*e**(-lambda*(t + 1/t)) dt` | `sqrt(pi/lambda)*e**(-2*lambda) (exact, a K_(1/2) integral)` |
| 689 | `948befa4` | `Row` | `Gamma(lambda + 1) = int_0^inf t**lambda e**(-t) dt` | `sqrt(2*pi*lambda)*(lambda/e)**lambda*(1 + 1/(12*lambda) + 1/(288*lambda**2) + ...)` |
| | | | **Coefficient asymptotics** | |
| 690 | `28ffe631` | `Row` | `binom(2*n, n)` | `4**n/sqrt(pi*n)*(1 - 1/(8*n) + 1/(128*n**2) + ...)` |
| 691 | `eeedbea0` | `Row` | `Catalan C_n = binom(2*n, n)/(n + 1)` | `4**n/(sqrt(pi)*n**(3/2))*(1 - 9/(8*n) + ...)` |
| 692 | `e2198af2` | `Row` | `p(n) (partitions)` | `e**(pi*sqrt(2*n/3))/(4*n*sqrt(3)) (Hardy-Ramanujan, 1918)` |
| 693 | `1c27a244` | `Row` | `[z**n] (1 - z)**(-alpha)` | `n**(alpha-1)/Gamma(alpha)*(1 + alpha*(alpha - 1)/(2*n) + ...)` |
| 694 | `3eee2de7` | `Row` | `Bernoulli B_(2n)` | `(-1)**(n+1)*2*(2*n)!/(2*pi)**(2*n) * zeta(2*n), so abs(B_(2n)) ~ 4*sqrt(pi*n)*(n/(pi*e))**(2*n)` |
| 695 | `d8d2bc9b` | `Row` | `[z**n] 1/(1 - z - z**2)` | `F_(n+1) ~ phi**(n+1)/sqrt(5) with phi = (1 + sqrt(5))/2 (simple pole nearest origin)` |
| | | | **Special functions** | |
| 696 | `60d3a7e9` | `Row` | `Ai(x), x -> +inf` | `e**(-(2/3)*x**(3/2))/(2*sqrt(pi)*x**(1/4))` |
| 697 | `3790b6d0` | `Row` | `Bi(x), x -> +inf` | `e**((2/3)*x**(3/2))/(sqrt(pi)*x**(1/4))` |
| 698 | `79968d0c` | `Row` | `Ai(-x), x -> +inf` | `sin((2/3)*x**(3/2) + pi/4)/(sqrt(pi)*x**(1/4))` |
| 699 | `264de4f1` | `Row` | `J_nu(x), x -> +inf` | `sqrt(2/(pi*x))*cos(x - nu*pi/2 - pi/4)` |
| 700 | `85e6586b` | `Row` | `Zeros of J_nu` | `j_(nu,k) ~ (k + nu/2 - 1/4)*pi - (4*nu**2 - 1)/(8*(k + nu/2 - 1/4)*pi) + ... (McMahon)` |
| 701 | `900bc422` | `Row` | `K_nu(x), x -> +inf` | `sqrt(pi/(2*x))*e**(-x)` |
| 702 | `e5fb4e2d` | `Row` | `Gamma(z) (Stirling), abs(z) -> inf` | `sqrt(2*pi/z)*(z/e)**z*(1 + 1/(12*z) + ...)` |


### Part P09 — RESIDUES IN PHYSICS, ENGINEERING, SIGNAL PROCESSING AND PROBABILITY  (leaves 703..737)


#### P09.C01 Core Rules  (leaves 703..737, 35 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 703 | `90b2282b` | `Rule` | `Feynman Propagator (Scalar Field)` | `D_F(x) = int d**4p/(2*pi)**4 * i*e**(-i*p.x)/(p**2 - m**2 + i*eps); the p**0 integral closes in the lower half-plane for t > 0 (pole p**0 = omega_p - i*eps) giving the positive-energy mode sum int d**3p/((2*pi)**3*2*omega_p) e**(-i*omega_p*t + i*p.x)` |
| 704 | `a95d5dfb` | `Rule` | `Feynman iepsilon Prescription: poles at p**0 = +-(omega_p - i*eps) put positive-energy poles below and negative-energy poles above the real axis; time ordering = Wick rotation p**0` | `i*p_E**0 allowed by the pole locations` |
| 705 | `706ea2b9` | `Rule` | `Retarded Green's Function` | `G_R(w) = 1/(w_0**2 - (w + i*eps)**2) has poles at w = +-w_0 - i*eps (lower half-plane): G_R(t) = H(t)*sin(w_0*t)/w_0 by closing in the lower half-plane for t > 0` |
| 706 | `99fcd124` | `Rule` | `Advanced Green's Function` | `G_A(w) = 1/(w_0**2 - (w - i*eps)**2) with poles at w = +-w_0 + i*eps (upper half-plane); G_A(t) = -H(-t)*sin(w_0*t)/w_0 and G_R - G_A = 2*pi*i*sgn(w)*delta(w**2 - w_0**2) (spectral function)` |
| 707 | `cdf5dc02` | `Rule` | `Causality and Analyticity` | `response function chi(t) = 0 for t < 0 and bounded <=> chi(w) analytic in Im w > 0 (Titchmarsh); poles in the lower half-plane encode damped modes (quasi-normal modes, resonances)` |
| 708 | `8fd67239` | `Rule` | `Helmholtz Green's Function (3D)` | `G(r) = e**(i*k*r)/(4*pi*r) = (1/(2*pi)**3) int e**(i*q.r)/(k**2 - q**2 + i*eps) d**3q; the radial q integral by residues at q = k + i*eps` |
| 709 | `9ca94f16` | `Rule` | `Helmholtz Green's Function (2D)` | `G(rho) = (i/4) H_0^(1)(k*rho); (1D): G(x) = (i/(2*k)) e**(i*k*abs(x)) (poles of 1/(k**2 - q**2 + i*eps) at q = +-(k + i*eps))` |
| 710 | `296230ac` | `Rule` | `Yukawa Potential by Residues` | `int d**3q/(2*pi)**3 e**(i*q.r)/(q**2 + mu**2) = e**(-mu*r)/(4*pi*r); the angular integral gives sin(q*r)/(q*r) and the radial integral closes in the upper half-plane at q = i*mu` |
| 711 | `2e34763e` | `Rule` | `Free Schrodinger Propagator` | `K(x, t) = int dk/(2*pi) e**(i*k*x - i*hbar*k**2*t/(2*m)) = sqrt(m/(2*pi*i*hbar*t)) e**(i*m*x**2/(2*hbar*t)) (Gaussian integral with Fresnel rotation)` |
| 712 | `f65924c2` | `Rule` | `Spectral Representation of the Resolvent` | `G(E) = (E - H)**(-1) = sum_n \|n><n\|/(E - E_n); Res_(E=E_n) G = \|n><n\| (spectral projector), and Tr Res = degeneracy` |
| 713 | `ff2a6f84` | `Rule` | `Lippmann-Schwinger Resolvents` | `G^+-(E) = (E - H +- i*eps)**(-1) boundary values; G^+ - G^- = -2*pi*i*delta(E - H) (Sokhotski-Plemelj), density of states rho(E) = -(1/pi) Im Tr G^+(E)` |
| 714 | `01ac940b` | `Rule` | `Local Density of States` | `rho_i(E) = -(1/pi) Im G^+_(ii)(E) = sum_n abs(<i\|n>)**2 delta(E - E_n)` |
| 715 | `355a78f7` | `Rule` | `Riesz Projection (Holomorphic Functional Calculus)` | `P = (1/(2*pi*i)) oint_gamma (z - A)**(-1) dz is the spectral projector onto the eigenspaces of A with eigenvalues inside gamma; f(A) = (1/(2*pi*i)) oint f(z) (z - A)**(-1) dz` |
| 716 | `0b2cb6aa` | `Rule` | `Dunford Integral and Jordan Blocks` | `for eigenvalue lambda with Jordan block J of size m, (1/(2*pi*i)) oint f(z) (z - J)**(-1) dz = sum_(k<m) f^(k)(lambda)/k! * N**k (N nilpotent shift); residues extract f and its derivatives` |
| 717 | `7126ba9a` | `Rule` | `Bound States and Poles of the S-matrix` | `bound states correspond to simple poles of S(k) on the positive imaginary k-axis (k = i*kappa); Jost function F(k) zeros there; resonances are poles in the lower half k-plane (Re k > 0, Im k < 0)` |
| 718 | `73ed58ea` | `Rule` | `Breit-Wigner Resonance` | `S(E) = (E - E_r - i*Gamma/2)/(E - E_r + i*Gamma/2); cross-section sigma ~ (Gamma/2)**2/((E - E_r)**2 + (Gamma/2)**2); pole at E_r - i*Gamma/2 with residue -i*Gamma (width Gamma = hbar/lifetime)` |
| 719 | `9e37ce75` | `Rule` | `Levinson's Theorem` | `delta_l(0) - delta_l(inf) = n_l*pi (number of bound states, via argument principle on the Jost function in Im k > 0)` |
| 720 | `70e29fa7` | `Rule` | `Field-Strength Renormalization (Kallen-Lehmann)` | `full propagator near the physical mass G(p) ~ i*Z/(p**2 - m**2 + i*eps), Z = residue = 1 - int rho_c(mu**2) dmu**2 with 0 <= Z <= 1 (rho_c = continuum spectral density); LSZ reduction multiplies each external leg by sqrt(Z)` |
| 721 | `6a0e222f` | `Rule` | `Matsubara Frequency Sums (Fermions)` | `T*sum_n g(i*omega_n) with omega_n = (2*n + 1)*pi*T equals +sum over poles z_k of g of Res(g(z)*n_F(z), z_k), n_F(z) = 1/(e**(z/T) + 1) (n_F has residue -T at i*omega_n); example T*sum_n 1/(omega_n**2 + e**2) = tanh(e/(2*T))/(2*e)` |
| 722 | `0397d368` | `Rule` | `Matsubara Frequency Sums (Bosons)` | `T*sum_n g(i*nu_n) with nu_n = 2*n*pi*T equals -sum over poles z_k of g of Res(g(z)*n_B(z), z_k), n_B(z) = 1/(e**(z/T) - 1) (residue +T at i*nu_n); example T*sum_n 1/(nu_n**2 + w**2) = coth(w/(2*T))/(2*w)` |
| 723 | `ffeab8d9` | `Rule` | `Thermal Green's Function Analytic Continuation: G(i*omega_n) = int dE A(E)/(i*omega_n - E) continued to G^R(E) = G(i*omega_n` | `E + i*eps), A(E) = -(1/pi) Im G^R(E) (spectral function)` |
| 724 | `bcdb54ca` | `Rule` | `Casimir Energy via Argument Principle` | `the zero-point energy sum (hbar/2) sum_n w_n = (hbar/(4*pi*i)) oint w * d ln F(w) over the mode condition F(w) = 0; rotating the contour to the imaginary axis w = i*xi gives E = (hbar/(2*pi)) int_0^inf ln F(i*xi) dxi (Lifshitz)` |
| 725 | `2562d284` | `Rule` | `Landau Damping (Vlasov Plasma)` | `dispersion eps(k, w) = 1 - (w_p**2/k**2) int (df/dv)/(v - w/k) dv with the Landau contour passing below the pole v = w/k for Im w > 0 and continuation; damping rate from the residue pi*i*f'(w/k)` |
| 726 | `0f5735e1` | `Rule` | `Nyquist Plot and Stability` | `closed-loop poles are zeros of 1 + L(s); Z = N + P with N clockwise encirclements of -1; encirclement count by the argument principle on the Nyquist contour (indented around poles on the imaginary axis)` |
| 727 | `7ad34f66` | `Rule` | `Transfer Function Pole-Residue Form` | `H(s) = sum_k r_k/(s - p_k) (+ direct term) => impulse response h(t) = sum_k r_k*e**(p_k*t) (t >= 0); r_k = lim (s - p_k) H(s); residues with complex-conjugate pairs give damped sinusoids` |
| 728 | `ffd1b480` | `Rule` | `Discrete-Time Pole-Residue Form` | `H(z) = sum_k r_k z/(z - p_k) => h[n] = sum_k r_k p_k**n (n >= 0); BIBO stability iff all abs(p_k) < 1` |
| 729 | `43c3bd2c` | `Rule` | `Bode Gain-Phase Relation` | `for minimum-phase H(s), ln abs(H(i*w)) and arg H(i*w) are Hilbert-transform pairs (Kramers-Kronig for ln H analytic in Re s > 0)` |
| 730 | `ff55cafb` | `Rule` | `Characteristic Function and Residues` | `phi(t) = E[e**(i*t*X)]; the density f(x) = (1/(2*pi)) int phi(t) e**(-i*t*x) dt by residues of rational phi; Cauchy distribution phi(t) = e**(-a*abs(t))` |
| 731 | `caa66a5b` | `Rule` | `Stieltjes Transform of the Cauchy Density` | `int a/(pi*(x**2 + a**2))/(z - x) dx = 1/(z + i*a) for Im z > 0 (close in the lower half x-plane, single pole x = -i*a)` |
| 732 | `d43bfbb6` | `Rule` | `Blasius Theorem` | `F_x - i*F_y = (i*rho/2) oint (dw/dz)**2 dz over the body contour with complex potential w(z); evaluated by residues (the integrand has a double pole at infinity)` |
| 733 | `f2cb9f71` | `Rule` | `Kutta-Joukowski Theorem` | `lift per unit span L = rho*U*Gamma (circulation Gamma = oint velocity.dl) from the residue of (dw/dz)**2 at infinity, dw/dz = U + Gamma/(2*pi*i*z) + ...` |
| 734 | `d78212df` | `Rule` | `Complex Velocity Circulation and Flux` | `oint (dw/dz) dz = Gamma + i*Q (circulation plus i times net source flux) = 2*pi*i*Res(dw/dz); point vortex w = (Gamma/(2*pi*i))*ln z, point source w = (Q/(2*pi))*ln z` |
| 735 | `8dac0a2b` | `Rule` | `Electrostatic Complex Potential` | `Phi + i*Psi analytic; line charge lambda at z_0 gives Phi = -(lambda/(2*pi*epsilon_0)) ln abs(z - z_0), residue of E = E_x - i*E_y at the charge = lambda/(2*pi*epsilon_0)` |
| 736 | `4a4a1aae` | `Rule` | `Wiener-Khinchin and Spectral Factorization` | `rational spectrum S(w) = sigma**2 * B(i*w)*B(-i*w)/(A(i*w)*A(-i*w)): factorization by splitting poles into upper and lower half-planes yields the causal minimum-phase filter` |
| 737 | `97676750` | `Rule` | `Prony and Matrix Pencil Methods` | `y(t) = sum_k r_k e**(s_k*t) estimated from samples by the zeros of the Prony polynomial (poles z_k = e**(s_k*T)), then residues r_k by linear least squares` |


### Part P10 — NUMERICS: CONTOUR QUADRATURE, CAUCHY-INTEGRAL EIGENSOLVERS, RATIONAL APPROXIMATION AND ML/SIGNAL LINKS  (leaves 738..978)


#### P10.C01 Core Rules  (leaves 738..776, 39 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 738 | `6270c977` | `Rule` | `Trapezoid Rule on a Circle (Spectral Accuracy)` | `for f analytic in an annulus around the circle abs(z - z_0) = r, (1/N) sum_(k=0..N-1) f(z_0 + r*w**k) with w = e**(2*pi*i/N) approximates the mean (1/(2*pi)) int f dt with error O(rho**(-N)), rho = ratio to the nearest singularity radius` |
| 739 | `22d3c661` | `Rule` | `Numerical Residue by Trapezoid` | `Res(f, z_0) ~ (1/N) sum_(k=0..N-1) (z_k - z_0) f(z_k), z_k = z_0 + r*e**(2*pi*i*k/N), accurate to machine precision once N exceeds the singularity distance ratio; radius r must exclude other poles` |
| 740 | `8b7d0d4b` | `Rule` | `Laurent Coefficients by FFT` | `c_n ~ (1/(N*r**n)) sum_(k=0..N-1) f(z_0 + r*w**k) * w**(-k*n); aliasing error from c_(n+N)*r**N and c_(n-N)*r**(-N)` |
| 741 | `5bc4075e` | `Rule` | `Taylor Coefficients by FFT (Lyness-Moler)` | `f^(n)(z_0)/n! ~ (1/(N*r**n)) sum_k f(z_0 + r*w**k) w**(-k*n), stable for analytic f since the transform is unitary up to scaling` |
| 742 | `f2895a34` | `Rule` | `Cauchy Integral Derivatives` | `f^(n)(z_0) ~ n!/(N*r**n) * sum_k f(z_0 + r*w**k)*w**(-k*n); error from n-dependent aliasing; r near the radius of convergence trades truncation error against roundoff` |
| 743 | `86dae085` | `Rule` | `Complex-Step Derivative` | `f'(x) ~ Im f(x + i*h)/h for real-analytic f, error O(h**2) and no subtractive cancellation (a special case of Cauchy integral differentiation)` |
| 744 | `a0e6df4f` | `Rule` | `Talbot Contour for Numerical Laplace Inversion` | `f(t) = (1/(2*pi*i)) int_B F(s) e**(s*t) ds with B the Talbot curve s(theta) = (N/t)(0.5017*theta*cot(0.6407*theta) - 0.6122 + 0.2645*i*theta), -pi < theta < pi (Weideman); the N-point trapezoid rule in theta converges geometrically in N` |
| 745 | `4f425094` | `Rule` | `Bromwich-Talbot Convergence` | `the deformed contour wraps the negative real axis (singularities of F) and is justified by Cauchy's theorem when F decays in the left half-plane; error governed by the distance of the nearest singularity of F to the contour` |
| 746 | `4e0a93e3` | `Rule` | `Matrix Functions by Contour Integrals` | `f(A) = (1/(2*pi*i)) oint_gamma f(z) (z*I - A)**(-1) dz approximated by sum_j w_j f(z_j) (z_j*I - A)**(-1) with conformal-map quadrature nodes (Hale-Higham-Trefethen); accuracy geometric in the number of nodes` |
| 747 | `1658a9f4` | `Rule` | `Rational Approximation of exp and Square Roots (Caratheodory-Fejer)` | `best rational approximants give pole-residue forms r(z) = sum w_j/(z - z_j) used in exponential integrators and fractional matrix powers` |
| 748 | `0ca37cbc` | `Rule` | `Spectral Projector by Quadrature (FEAST)` | `P = (1/(2*pi*i)) oint (z*I - A)**(-1) dz ~ sum_j w_j (z_j*I - A)**(-1) onto eigenvectors with eigenvalues inside gamma; FEAST iterates Rayleigh-Ritz on span(P*Y)` |
| 749 | `9820dbe5` | `Rule` | `Sakurai-Sugiura Method` | `moments mu_k = (1/(2*pi*i)) oint z**k*u* (z*I - A)**(-1) v dz yield the eigenvalues inside gamma as eigenvalues of a Hankel pencil H_1 - lambda*H_0 (block version for degenerate eigenvalues)` |
| 750 | `0ca07385` | `Rule` | `Beyn's Contour Integral Method (Nonlinear Eigenproblems)` | `for T(z)*x = 0, compute A_0 = (1/(2*pi*i)) oint T(z)**(-1) V dz and A_1 = (1/(2*pi*i)) oint z*T(z)**(-1) V dz; with the SVD A_0 = V_0 S W_0*, the eigenvalues inside gamma are those of V_0* A_1 W_0 S**(-1)` |
| 751 | `6aeb67d6` | `Rule` | `Delves-Lyness Zero Finding` | `count N = (1/(2*pi*i)) oint f'/f dz; power sums s_k = (1/(2*pi*i)) oint z**k f'/f dz for k = 1..N then Newton identities give the polynomial whose roots are the zeros inside gamma` |
| 752 | `250ba173` | `Rule` | `Winding-Number Zero Counting Numerically` | `unwrap the phase of f along the contour; N - P = (total phase change)/(2*pi), requiring sampling dense enough that consecutive phase increments are below pi` |
| 753 | `fdc7b2f0` | `Rule` | `Roots of Polynomials by Contour Integrals` | `split the plane by circles of radius r, count by argument principle, refine annuli by bisection of the radius (Schonhage splitting circle method)` |
| 754 | `163645d1` | `Rule` | `AAA Algorithm (Nakatsukasa-Sete-Trefethen)` | `barycentric rational r(z) = (sum_j w_j*f_j/(z - z_j))/(sum_j w_j/(z - z_j)); greedy support point selection with SVD for weights; poles from a generalized eigenvalue problem` |
| 755 | `39a239c3` | `Rule` | `AAA Residue Formula` | `pole p of r = n/d has Res(r, p) = n(p)/d'(p) with n(p) = sum_j w_j f_j/(p - z_j) and d'(p) = -sum_j w_j/(p - z_j)**2` |
| 756 | `29d37164` | `Rule` | `Froissart Doublets` | `spurious pole-zero pairs of Pade and AAA approximants with near-zero residue (the pole is cancelled by a nearby zero); remove poles whose residue is below the tolerance times the function norm` |
| 757 | `5a5580d4` | `Rule` | `Pade Approximants and Residues` | `[L/M] approximant of f at 0 matches L + M + 1 Taylor coefficients; Pade poles converge to the singularities (Montessus de Ballore for meromorphic f, Stahl for branch cuts)` |
| 758 | `cdfec51c` | `Rule` | `Vector Fitting (Gustavsen-Semlyen)` | `iteratively relocates poles to fit H(s) ~ sum r_k/(s - p_k) + d + s*e from frequency samples via a linearized problem with weights sigma(s) = 1 + sum c_k/(s - a_k); residues are recovered by linear least squares` |
| 759 | `da60ea8f` | `Rule` | `Loewner Framework` | `data-driven interpolation (s_i, H(s_i)) produces a descriptor realization whose poles and residues give H(s) = C (sE - A)**(-1) B; rational Krylov and AAA are special cases` |
| 760 | `deb009f2` | `Rule` | `Resolvent Trace and Eigenvalue Density` | `m(z) = (1/n) Tr (A - z)**(-1) has a simple pole at each eigenvalue lambda_j with residue -1/n; density by Stieltjes inversion rho(x) = (1/pi) Im m(x + i*0+)` |
| 761 | `ad2ff31a` | `Rule` | `Stieltjes Transform` | `s(z) = int dmu(x)/(x - z) for Im z != 0; inversion mu((a, b)) = lim_(eps->0+) (1/pi) int_a^b Im s(x + i*eps) dx (Sokhotski-Plemelj)` |
| 762 | `ddd4248b` | `Rule` | `Stieltjes Transform of the Semicircle Law (radius 2)` | `s(z) = (-z + sqrt(z**2 - 4))/2 with branch sqrt(z**2 - 4) ~ z at infinity; density rho(x) = sqrt(4 - x**2)/(2*pi)` |
| 763 | `91cf13c5` | `Rule` | `Stieltjes Transform of Marchenko-Pastur` | `for ratio c, s(z) solves c*z*s**2 + (z + c - 1)*s + 1 = 0 (right branch with s ~ -1/z); density sqrt((b - x)*(x - a))/(2*pi*c*x) on [a, b] = [(1 - sqrt(c))**2, (1 + sqrt(c))**2]` |
| 764 | `250269e3` | `Rule` | `R-Transform and Free Convolution` | `R_mu(w) = s^(-1)(-w) - 1/w for the Cauchy transform G = -s; R_(mu boxplus nu) = R_mu + R_nu (inversion of the Cauchy transform = contour inversion in the w-plane)` |
| 765 | `25044c07` | `Rule` | `Complex-Valued Neural Networks and Liouville` | `a bounded entire activation is constant (Liouville), so complex networks use split activations or non-holomorphic (modReLU, Wirtinger calculus) activations; singularities cannot be avoided by holomorphic bounded maps` |
| 766 | `e6349cb8` | `Rule` | `Rational Activation Functions` | `activation sigma(x) = P(x)/Q(x) (Pade-type, learned coefficients) has poles off the real axis; its pole-residue form sigma(x) = polynomial + sum r_k/(x - p_k) controls smoothness and growth (Boulle-Nakatsukasa-Townsend rational neural networks)` |
| 767 | `14eee21c` | `Rule` | `Cauchy Integral Differentiation in ML Pipelines` | `f'(x) = (1/(2*pi*i)) oint f(z)/(z - x)**2 dz gives numerically stable derivatives of black-box analytic maps (complex-step differentiation for gradients without cancellation)` |
| 768 | `d506d4e8` | `Rule` | `Spectral Graph Filters by Contour Integrals` | `g(L) = (1/(2*pi*i)) oint g(z) (z*I - L)**(-1) dz evaluated by solving shifted linear systems; rational (ARMA) graph filters = pole-residue graph filters` |
| 769 | `a365e2eb` | `Rule` | `Koopman and DMD Spectral Measures` | `resolvent (K - z)**(-1) boundary values and Poisson smoothing recover spectral measures (ResDMD); eigenvalues of the Koopman operator inside a contour via Cauchy projector` |
| 770 | `8aa5a1bc` | `Rule` | `Transfer Function Realization from Poles and Residues` | `SISO modal form A = diag(p_k), B = 1, C = (r_k) realizes H(s) = sum r_k/(s - p_k); balanced truncation and modal truncation keep dominant poles by residue magnitude` |
| 771 | `9a1873cb` | `Rule` | `Signal Sampling and Residues` | `sum over poles of the Z-transform (inverse Z by residues) gives exact finite-order recurrences x[n + m] + a_1 x[n + m - 1] + ... = 0 (linear recurrence solutions via partial fractions)` |
| 772 | `6c4cd318` | `Rule` | `Digital Filter Design by Residues` | `impulse invariance H(z) = sum r_k/(1 - e**(p_k*T)*z**(-1)) maps analog poles p_k and residues r_k to digital poles and residues` |
| 773 | `a55ace17` | `Rule` | `Saddlepoint Density Approximation` | `for cumulant generating function K(t), f(x) ~ e**(K(t_x) - t_x*x)/sqrt(2*pi*K''(t_x)) with K'(t_x) = x (steepest descent of the Fourier-Laplace inversion integral); Laplace approximation of posteriors is the same method at the mode` |
| 774 | `bb4f78e4` | `Rule` | `Lugannani-Rice Formula` | `tail probability P(X > x) ~ 1 - Phi(w) + phi(w)*(1/u - 1/w) with w = sign(t)*sqrt(2*(t*x - K(t))), u = t*sqrt(K''(t)), t the saddlepoint of K'(t) = x (saddlepoint method for CDFs)` |
| 775 | `80d81a90` | `Rule` | `Characteristic Function Inversion by Contours (Gil-Pelaez)` | `F(x) = 1/2 - (1/pi) int_0^inf Im(e**(-i*t*x)*phi(t))/t dt; residue evaluation for rational phi and numerical contour deformation (option pricing in Heston and affine models)` |
| 776 | `da2787ef` | `Rule` | `==== FALLBACK AND APPROXIMATION METHODS` | `RESIDUES ====` |


#### P10.C02 Diagnosis - Which Residue Fallback Applies (checked items marked chk)  (leaves 777..784, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 777 | `d37452d6` | `Rule` | `Residue fallback ladder: 1 simple pole of g/h with h'(a) known` | `g(a)/h'(a) (table); 2 pole of order m with g analytic -> Taylor jet of g to order m-1 (Leibniz or truncated power series) instead of m-1 symbolic derivatives; 3 essential singularity, infinitely many poles, or no usable formula -> numerical Cauchy coefficient a_(-1) = (1/(2 pi i)) closed integral f dz by trapezoid on a circle (FFT form); 4 pole positions unknown -> locate by argument-principle counting, Delves-Lyness moments, AAA or Pade, then extract residues; 5 samples only (no formula) -> AAA, vector fitting or Loewner; 6 operator-valued resolvent -> Beyn, FEAST or Sakurai-Sugiura; 7 integral with a large parameter -> steepest descent or saddle numerics; 8 infinite residue sum -> Mittag-Leffler truncation with acceleration; 9 rigorous answer needed -> interval Cauchy with Rouche count.` |
| 778 | `50a1e0ee` | `Rule` | `Decision feature table for residues` | `analytic annulus width ratio R/rho decides the trapezoid point count N (about ln(1/tol)/ln(R/r)); spread of \|f\| on the circle decides rounding amplification; cluster of poles with spacing d decides whether to integrate around the cluster (stable total residue) or around single poles (ill-conditioned); branch points on the contour force a keyhole or Hankel contour instead of a circle.` |
| 779 | `d555526d` | `Rule` | `Closed-form-failure signs` | `Laurent series with infinitely many negative powers (essential singularity, e.g. exp(1/z) has a_(-1)=1 though no pole), cut along the integration path, pole accumulation points (Picard), integrand with sqrt or log of the variable, and parameter-dependent pole sets with no solved equation (roots of transcendental D(z)=0).` |
| 780 | `bd89dd1c` | `Rule` | `Cost model for a residue` | `one trapezoid residue costs N evaluations of f (no derivative of f); a Laurent block of K coefficients costs one FFT of length N >= 2K costing O(N log N); an m-th order pole by Taylor jet costs O(m**2) per elementary operation of f; a contour eigen-solver costs K shifted solves of size n times the probing block width.` |
| 781 | `1ca2f1a9` | `Rule` | `Precision rule` | `a residue computed from samples on \|z\|=r has rounding error about eps*max(abs(f))*r on the circle, so choose r where max\|f\| is smallest relative to \|a_(-1)\| (saddle radius for entire f with essential singularity: r with r*f'(r)/f(r) = -1 balance), and verify by recomputing with N doubled (error square: geometric rate means the doubled-N difference estimates the old error).` |
| 782 | `d8c1eb52` | `Rule` | `Two-radius check` | `compute the residue on two radii r1,r2 inside the same annulus and compare; agreement to tolerance certifies no pole between them and bounds aliasing; disagreement of order 2 pi i signals a missed singularity (one pole of residue 1 changes the integral by 1).` |
| 783 | `31544156` | `Rule` | `Backward-error view` | `residue of f at a computed from a perturbed f is the exact residue of a nearby function; the quantity a_(-1) is a linear functional of f, so its relative error is bounded by eps*(integral of abs(f)\|dz\|/(2 pi))/\|a_(-1)\| (this is the condition number of the integral).` |
| 784 | `5b097a69` | `Rule` | `When not to use contours` | `f available only on a real line or with noise (use Pade, AAA or Prony with SVD truncation); f with essential singularity exactly on the contour (no annulus, no convergence); pole distance less than 1e-8 r (use local rational fit or change contour).` |


#### P10.C03 Trapezoid Contour Integral Residue Evaluation (chk = pure Python checks)  (leaves 785..806, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 785 | `5597e69b` | `Rule` | `Trapezoid rule on a circle (residue form)` | `for f analytic in annulus rho<\|z\|<R and rho<r<R, Res_(z=0) f = a_(-1) ~ (1/N) sum_(j=0..N-1) f(r w**j) r w**j with w=exp(2 pi i/N); this is the N-point rectangle rule of a periodic analytic integrand, no derivatives of f needed; chk N=8,16,32 on e**z/z**3 + 1/(z-2) gave errors 3.9e-3, 1.5e-5, 2.3e-10.` |
| 786 | `5a4adcad` | `Rule` | `Trapezoid error identity` | `the N-point estimate of a_k equals a_k + sum_(m!=0) a_(k+mN) r**(mN); for the residue (k=-1) error = a_(N-1) r**N + a_(-N-1) r**(-N) + higher aliases; the leading alias coefficient is the exact constant of the error (chk: 2**(-8)/(1-2**(-8)) matched for 1/(1-z/2), N=8).` |
| 787 | `cd525c0f` | `Rule` | `Exponential convergence law` | `error = O((r/R)**N + (rho/r)**N) with R the nearest singularity outside and rho the nearest inside; to reach tolerance tol use N = ceil(ln(1/tol)/ln(min(R/r, r/rho))); chk: pole at 2 and r=1 gives error ~ 0.5**N exactly.` |
| 788 | `396bd161` | `Rule` | `Optimal radius rule` | `with annulus rho<\|z\|<R the balanced circle r = sqrt(rho*R) gives error O((rho/R)**(N/2)), i.e. rate sqrt(rho/R) per node; centred disc (rho=0) allows r->R(1-delta) with N ~ ln(1/tol)/delta.` |
| 789 | `a0c34ea7` | `Rule` | `Strip form of the law (Trefethen-Weideman 2014)` | `for a 2pi-periodic integrand analytic and bounded by M in the strip \|Im t\|<a the N-point trapezoid error is at most 4 pi M/(e**(aN)-1) = O(M e**(-aN)); for the circle parametrisation a = ln(R/r), giving the same rate.` |
| 790 | `9717635b` | `Rule` | `Trapezoid vs Gauss on a circle` | `on a closed analytic curve the trapezoid rule is within a factor of about 2 in exponent of Gauss-Legendre (Gauss rate e**(-2aN) in the non-periodic setting but the periodic trapezoid already achieves e**(-aN) with equispaced nodes, so no Gauss rule is used on closed analytic loops).` |
| 791 | `cdbdbabc` | `Rule` | `Number of evaluations versus high-order Taylor` | `a_(-1) of an m-th order pole via circle needs N ~ 20 to 40 points for tol 1e-15 independent of m provided the circle is well inside the analyticity annulus; symbolic m-1 derivatives grows exponentially in expression size.` |
| 792 | `5ca7e1e9` | `Rule` | `Rounding amplification` | `with M(r)=max over circle of abs(f), the computed a_k has rounding error about eps*M(r)/r**k; for a_(-1) that is eps*M(r)*r; when f is large on the contour but a_(-1) small (cancellation), enlarge the relative accuracy by moving r to the minimum of M(r)*r**(-k) (log-convex in ln r by Hadamard three circles).` |
| 793 | `112ac210` | `Rule` | `Hadamard three-circles consequence: ln M(r) is a convex function of ln r, so the function r` | `M(r)/r**k has a single minimum and the optimal r is found by golden-section on ln r with 2 or 3 trial circles at cost 3N evaluations.` |
| 794 | `9bfb528d` | `Rule` | `Conformal and non-circular contours` | `for singularities in an elongated region use an ellipse or a conformally mapped circle z = phi(w), integral = trapezoid in w with extra factor phi'(w); the exponential rate is then governed by the Bernstein or Faber ellipse parameter.` |
| 795 | `4ab2863a` | `Rule` | `Close-pole failure` | `with pole at distance delta from the circle (delta<<r) the error is exp(-N delta/r) so N ~ (r/delta) ln(1/tol); remedy is to move the circle, subtract the pole analytically using a local pole fit, or apply a nonuniform periodic quadrature (Helsing-Ojala style near-singular integration).` |
| 796 | `7b342fb7` | `Rule` | `Residue at a pole located approximately` | `if the pole lies at a known approximate point a0 with error less than 0.5 of the nearest other singularity distance, centre the circle at a0 with radius such that the pole is inside; the residue estimate is insensitive to the centre but sensitive to the pole position relative to the circle only through (rho/r)**N.` |
| 797 | `fd238e6a` | `Rule` | `Non-simple or unknown order` | `the same integral returns the full coefficient a_(-1) for any pole order and any essential singularity inside the annulus-inner disc, as long as no other singularity lies inside the circle; to separate several poles inside use partial contours or moment methods.` |
| 798 | `6950ee7e` | `Rule` | `Integer rounding for logarithmic derivative` | `the integral (1/(2 pi i)) closed f'/f dz on the same trapezoid grid is the zero-minus-pole count and must be an integer; error larger than 0.1 flags too few points or a singularity near the contour (chk: 64 points gave 0.9999999999999999 for 2 zeros and 1 pole).` |
| 799 | `b5ec35eb` | `Rule` | `Lyness-Moler formula` | `the Taylor coefficient or derivative f**(k)(a)/k! ~ (1/(N h**k)) sum_j f(a + h w**j) w**(-jk), error a_(k+N) h**N + rounding eps*M(h)/h**k; chk: N=16,h=0.5 for exp at 0.3 gave 2.2e-16 against 2.2e-11 for a central difference with step 1e-5.` |
| 800 | `6fa74939` | `Rule` | `Lyness-Moler versus finite difference` | `the contour derivative has no cancellation of the form eps/h and order N, while the central difference has best error eps**(2/3) ~ 1e-11; the contour form needs complex-valued analytic f and 2N real function costs unless f is real on the real axis (then symmetry halves the nodes).` |
| 801 | `a06cd366` | `Rule` | `Lyness-Moler complex-step relation` | `the complex-step derivative Im f(x+ih)/h is the N=2 member of the same family restricted to real-analytic f; contour of N nodes extends it to higher derivatives (up to k about N/2) and to complex arguments.` |
| 802 | `8b204c32` | `Rule` | `Optimal h for contour derivatives` | `minimise a_(k+N) h**N + eps*M/h**k, giving h about (eps*M*k/(N*a_(k+N)))**(1/(N+k)); with N=32 the optimum is near the radius of convergence times 0.3 to 0.5 and the attained error is about eps.` |
| 803 | `a5484194` | `Rule` | `Rounding error cancellation between nodes in f''` | `residues a_(-1) of f/(z-a)**m reduce to a Taylor coefficient of g: Res = g**(m-1)(a)/(m-1)!, computed as the trapezoid mean of g(a+h w**j) w**(-j(m-1)) / h**(m-1); stable for m up to about 30 with h near the convergence radius half.` |
| 804 | `3c1d3992` | `Rule` | `Aliasing control by extended grid` | `compute the DFT with N and 2N points and take the difference; the difference of the two estimates equals the alias term of the smaller grid up to the next alias, giving a computable a posteriori bound.` |
| 805 | `4007f224` | `Rule` | `Complex-conjugate symmetry shortcut` | `if f(conj z)=conj f(z) and the contour is a circle centred on the real axis then only the upper half nodes are needed and a_(-1) is real: halves the cost (N/2+1 evaluations).` |
| 806 | `9eb8b795` | `Rule` | `Principal-value and indented contour residue contributions` | `a simple pole on the integration line contributes pi i Res (indent semicircle), a pole of order m>=2 has no principal value (use Hadamard finite part); numeric indentation by a small semicircle of radius eps has error O(eps) unless the semicircle integral is taken exactly.` |


#### P10.C04 FFT Laurent and Taylor Coefficient Extraction  (leaves 807..819, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 807 | `177e04e9` | `Rule` | `FFT Laurent block` | `with samples f_j = f(r w**j), j=0..N-1, the DFT c_k = (1/N) sum_j f_j w**(-jk) estimates r**k a_k, so a_k ~ c_k/r**k for k=-N/2..N/2-1 in one O(N log N) transform; one FFT returns the entire Laurent window around a_(-1), the principal part and the first Taylor terms.` |
| 808 | `5167f161` | `Rule` | `Aliasing error of the Laurent block` | `c_k/r**k = a_k + sum_(m!=0) a_(k+mN) r**(mN); error is smallest in the middle of the window (k near 0) and grows toward the window edges, so only use roughly the central half of the N coefficients when a_k decays only like rho**(-k).` |
| 809 | `6ada91bf` | `Rule` | `Coefficient decay diagnostic` | `plot log abs(a_k r**k) against k; straight slopes with ratio r/R on the right and rho/r on the left certify an annulus; a floor at eps*M(r) is the rounding limit and the coefficients below the floor are noise (chk with 1/(1-z/2): floor at 1e-16 only after k about 50).` |
| 810 | `20427933` | `Rule` | `Taylor coefficients of entire or meromorphic f by FFT` | `choose r about half the nearest singularity, N=64 to 256; the relative error of a_k is eps*M(r)/(r**k abs(a_k)) so high k fail when abs(a_k) r**k < eps*M(r); use two radii to cover low and high k.` |
| 811 | `54f8f9e6` | `Rule` | `Radius-dependent scaling` | `for entire f of order 1 the useful Taylor degree via FFT is bounded by about k <= r*(\|ln eps\|)/... (the Hayman saddle: a_k r**k peaks at k = r*f'(r)/f(r)); choose r so that this peak sits at the wanted k and the coefficient is then recovered to near full relative accuracy.` |
| 812 | `3f8b4b58` | `Rule` | `Hayman saddle radius rule` | `for a_k of f entire with positive coefficients, the radius r_k solving r f'(r)/f(r)=k minimises M(r)/r**k and gives a_k <= f(r_k)/r_k**k with a_k ~ f(r_k)/(r_k**k sqrt(2 pi b(r_k))), b = r (d/dr)(r f'/f), valid for Hayman-admissible f (exp, polynomials of exp, Bell-type generating functions).` |
| 813 | `61a47a83` | `Rule` | `Partial sum extraction of a_(-1) for Laurent with negative powers only` | `use r<<R and an FFT of modest size N=32; the aliasing error is the next negative coefficients a_(-1-N) r**(-N), so for exp(1/z) (a_(-1-N)=1/(N+1)!) N=16 gives 5e-15 at r=1.` |
| 814 | `dac3fe49` | `Rule` | `Real-line reduction by Chebyshev` | `if f is only known on [-1,1] and analytic in a Bernstein ellipse of parameter rho, the Chebyshev coefficients decay like rho**(-k); poles nearest the interval show up as geometric tail and the nearest pole is read from the decay rate and the oscillation phase.` |
| 815 | `d709b679` | `Rule` | `Singularity location from coefficient ratios (Domb-Sykes / ratio test): a_(k+1)/a_k` | `1/z_0 for nearest singularity z_0, error O(1/k) for algebraic branch, geometric for poles of fixed order; the plot of ratio against 1/k extrapolates z_0 and the exponent (slope gives -(1+alpha)) for local behaviour (z0-z)**alpha.` |
| 816 | `4760e9ac` | `Rule` | `Flajolet-Odlyzko transfer theorem` | `if f is analytic in a Delta-domain at its smallest singularity z_0 with f ~ (1-z/z_0)**(-alpha) then a_n ~ z_0**(-n) n**(alpha-1)/Gamma(alpha) (1+O(1/n)); gives coefficient asymptotics (hence residue-sum tails) for algebraic singularities that have no residue.` |
| 817 | `3bfc270f` | `Rule` | `Darboux method` | `a_n for f = g(z) (1-z/z_0)**(-alpha) with g analytic in a larger disc has full asymptotic expansion in n**(alpha-1-j); error of the m-term expansion is O(n**(alpha-m-1)) provided the singularity is unique on its circle.` |
| 818 | `87dd3d27` | `Rule` | `Saddle-point coefficient asymptotics for essential singularities (Flajolet-Sedgewick)` | `a_n = (1/(2 pi i)) closed f z**(-n-1) dz ~ f(r)/(r**n sqrt(2 pi b(r))) with r from r f'(r)/f(r)=n; checks entire functions such as exp(exp(z)-1) (Bell numbers) with relative error O(1/n); fails for functions with several comparable saddles (multiply by periodic factors).` |
| 819 | `96d37c3d` | `Rule` | `Cauchy coefficient estimate` | `for any r<R abs(a_k) <= M(r)/r**k; this is the cheapest rigorous bound for the size of a residue term or the tail of a Laurent series and is the basis of interval Cauchy methods.` |


#### P10.C05 Delves-Lyness and Argument Principle Counting (pole and zero location)  (leaves 820..837, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 820 | `46dd64e2` | `Rule` | `Delves-Lyness count` | `N_zeros - N_poles (multiplicity) inside a simple closed curve C = (1/(2 pi i)) closed f'/f dz = winding number of f(C) around 0; the trapezoid on a circle converges geometrically with the same (rho/R) law as for residues, and the integer rounding gives an exact count once error < 1/2.` |
| 821 | `2229bf30` | `Rule` | `Delves-Lyness moments` | `s_k = (1/(2 pi i)) closed z**k f'(z)/f(z) dz = sum zeros z_j**k - sum poles p_j**k (with multiplicity); for f analytic (no poles) the s_k are power sums of the zeros inside C (chk: zeros 0.3,-0.2 and pole 0.1 gave s_0=1, s_1=0, s_2=0.12 = 0.09+0.04-0.01).` |
| 822 | `8ba56eb6` | `Rule` | `Newton identities step` | `from the power sums s_1..s_N of N zeros the elementary symmetric functions follow by e_k = (1/k) sum_(i=1..k) (-1)**(i-1) e_(k-i) s_i; the zeros are the roots of x**N - e_1 x**(N-1) + e_2 x**(N-2) - ...; exact in exact arithmetic.` |
| 823 | `35a39e4e` | `Rule` | `Newton-identity ill-conditioning` | `the map from power sums to roots is exponentially ill-conditioned in N (condition ~ growth like 2**N or worse for clustered zeros), so Delves-Lyness is used with N <= 5 to 8 zeros per region and the region is subdivided when the count exceeds that threshold.` |
| 824 | `697393ac` | `Rule` | `Adaptive subdivision (Delves-Lyness strategy)` | `count zeros in a rectangle by the trapezoid on its boundary; if the count is above the threshold or the integer rounding error test fails, bisect the rectangle along the longer side and recurse; terminate at rectangles with 1 to 3 zeros and polish with Newton or Muller.` |
| 825 | `bceaff75` | `Rule` | `Argument-increment step control` | `sample the boundary adaptively so that consecutive values f(z_j), f(z_(j+1)) have arg change below pi/4 (use Im log(f(z_(j+1))/f(z_j))); if the change exceeds the limit halve the step, which guarantees an exact winding number even for rapidly varying f (Johnson, Henrici).` |
| 826 | `65facfb8` | `Rule` | `Failure of the argument principle` | `a zero or pole on or within about 1e-3 of the boundary spoils the count (arg jumps by pi), and a pole-zero near-cancellation with distance below the step makes the integrand f'/f nearly zero; remedy is to shift the contour and recompute.` |
| 827 | `cc3a178e` | `Rule` | `Kravanja-Van Barel method` | `from N moments mu_k = (1/(2 pi i)) closed z**k f'/f dz (k=0..2N-1, computed by the trapezoid rule with sufficient nodes) form the Hankel pencil and use formal orthogonal polynomials, or the generalized eigenvalue problem H_N^< - lambda H_N = 0, whose eigenvalues are the zeros inside C; avoids Newton identities and is the algorithmic base of ZEAL; cost O(M N) function-and-derivative evaluations plus O(N**3).` |
| 828 | `cf01ce99` | `Rule` | `Kravanja-Van Barel multiplicity handling` | `the Hankel determinant of order N is singular when N exceeds the number of distinct zeros; the rank of H_N (via SVD with threshold about 1e-8) gives the number of distinct zeros and a second set of moments with weights gives multiplicities.` |
| 829 | `5302cea6` | `Rule` | `Kravanja-Van Barel accuracy bounds: each computed zero is accurate to about the trapezoid error amplified by the condition number of the Hankel matrix; follow with 1 or 2 Newton steps (quadratic convergence) to remove the amplification, and with the circular-contour variant use the rescaling z` | `(z-c)/rho to keep zeros inside the unit disc.` |
| 830 | `fa07c1e7` | `Rule` | `Zero finding in a disc by moments with Newton polishing` | `recommended recipe is count (trapezoid, 32 to 128 points), moments (up to 2N), Hankel eigenvalues, Newton on f, confirm count by repeating the contour on a slightly larger circle (the count must not change).` |
| 831 | `5fd05a32` | `Rule` | `Counting poles of a function with essential singularity` | `if the integrand f'/f has the essential singularity inside C the integral loses meaning (infinite zeros or poles accumulate); a count that varies with N or with the radius is the diagnostic.` |
| 832 | `5c75795f` | `Rule` | `Rouche theorem numerics` | `if abs(f - g) < abs(g) on C then f and g have the same number of zeros inside; verify on a fine grid with interval arithmetic or Lipschitz bound (grid spacing h with Lipschitz constant L requires margin > L h/2), which converts a floating-point counting argument into a certificate.` |
| 833 | `318ea667` | `Rule` | `Turing's method for zeta-type counts` | `N(T) = (1/pi) arg Xi(1/2+iT) + 1 plus an upper bound on the arg error gives a rigorous count of zeros of the zeta function on the critical line up to height T when Gram points are used (Backlund bound); a standard fallback when the contour is a long rectangle and arg cannot be traced continuously.` |
| 834 | `fe6fb21d` | `Rule` | `Muller method for complex roots` | `quadratic interpolation through three iterates, convergence order about 1.84, no derivative needed, handles complex roots from real starting values; used to polish roots once the contour has isolated them.` |
| 835 | `28223b7f` | `Rule` | `Halley-style polishing from contour data` | `refine a pole or zero using Newton on f/f' (quadratic) or Halley (cubic) with f'' by the same Cauchy formula; for a multiple zero use Newton on f/f' (still quadratic) since f/f' has simple zeros at all roots and f'/f has simple poles with residue = multiplicity.` |
| 836 | `bd42672a` | `Rule` | `Chebyshev colleague-matrix zeros` | `for f analytic in a Bernstein ellipse of parameter rho, the zeros inside the ellipse are captured by the eigenvalues of the colleague matrix of the Chebyshev interpolant with error ~ rho**(-N); O(N**3) with balancing, standard in Chebfun for real and complex root finding.` |
| 837 | `64aee0d5` | `Rule` | `Subdivision for roots of the colleague matrix (Boyd)` | `split [-1,1] into pieces of about 50 nodes when degree exceeds about 100 to avoid loss of root accuracy; spurious roots outside the interval flagged by the Bernstein ellipse of the piece.` |


#### P10.C06 Pole and Residue Recovery from Samples (Rational Approximation)  (leaves 838..865, 28 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 838 | `c78f9698` | `Rule` | `AAA algorithm (Nakatsukasa-Sete-Trefethen 2018)` | `barycentric form r(z) = sum_j w_j f_j/(z-z_j) / sum_j w_j/(z-z_j) over m support points chosen greedily at the maximum residual on sample set Z (M points), weights as the right singular vector of smallest singular value of the Loewner matrix on the remaining points; cost O(M m**3), typical stopping tol 1e-13 relative to max abs f.` |
| 839 | `1642435f` | `Rule` | `AAA pole and residue extraction` | `poles are the m-1 finite eigenvalues of the (m+1)x(m+1) generalized arrowhead eigenproblem [0, w**T; 1, diag(z_j)] - lambda diag(0,1,...); residue at pole p is N(p)/D'(p) = sum w_j f_j/(p-z_j) / (-sum w_j/(p-z_j)**2); chk: 3 support points on f=1/(z-1)+2/(z-3) returned poles 1,3 with residues 1,2 to 1e-12.` |
| 840 | `e773f583` | `Rule` | `AAA recovery law` | `for f meromorphic with poles outside the sampled set the poles inside a few sample-set diameters are found accurately (typical 1e-8 to 1e-12) while poles far from the samples are inaccurate; accuracy of a pole falls as it moves away from Z.` |
| 841 | `e14a9654` | `Rule` | `Froissart doublets in AAA` | `pole-zero pairs with near-zero residue (abs residue < 1e-10 * max abs f) appear when the degree exceeds the true number of poles or when tol is below noise; the cleanup procedure removes the doublet, recomputes the weights on the reduced support set (least squares) and checks the error; do not interpret doublets as physical poles.` |
| 842 | `a1a3ebb4` | `Rule` | `AAA with noisy data` | `set tol to the noise level (about 3 to 10 sigma); the number of retained poles equals the number needed to fit to the noise and the near-pole residues degrade as noise/ distance; for poles close to real axis a set of samples on the real line alone suffices for the nearest poles only.` |
| 843 | `7e3338b9` | `Rule` | `AAA-Lawson` | `after AAA, a few Lawson iterations reweight the least squares to approximate minimax error; typically 10 to 20 iterations improve max error by factor 2 to 10 in the near-equioscillation regime; unstable when poles are very close to samples.` |
| 844 | `f2ae4f1e` | `Rule` | `AAA on a contour for nonlinear eigenvalue problems (Nakatsukasa-Sete-Trefethen; Lietaert-Meerbergen-Pérez-Michiels-Vandewalle 2022 AAA-NLEP)` | `sample the matrix function F(z) on a contour, fit scalar entries or a set function with a rational R(z), build a linearization, and solve the generalized eigenproblem; cost O(n**2) scalar AAA plus n m small.` |
| 845 | `dea8af55` | `Rule` | `Set-valued AAA (Lietaert et al.)` | `fit a vector or matrix valued f(z) = (f_1(z)..f_p(z)) with one common set of poles by taking the Loewner matrix of all components stacked; reduces residue extraction for p functions to one pole search plus p linear solves.` |
| 846 | `381772d3` | `Rule` | `Pade approximant [L/M] definition` | `for f = sum c_k z**k choose polynomials P_L, Q_M with f Q - P = O(z**(L+M+1)); Q solves a Toeplitz system of size M with entries c_(L-M+1..L+M); cost O(M**2) by Levinson or O(M log**2 M) fast Toeplitz; residues of the Pade poles are P(p)/Q'(p).` |
| 847 | `4b26fb93` | `Rule` | `de Montessus de Ballore theorem` | `if f is meromorphic in the disc \|z\|<R with exactly M poles (with multiplicity) then [L/M] with fixed M converges locally uniformly as L->inf to f in \|z\|<R minus poles, and Pade poles converge to f poles at rate (\|p_j\|/R)**L; practical consequence for residue recovery from Taylor data.` |
| 848 | `c7ccc524` | `Rule` | `Pade poles and residues convergence` | `residues at Pade poles converge with the same geometric factor as the poles; with L=M, the first few poles inside a disc of radius R/2 are accurate to digits log10(2)*M.` |
| 849 | `c691df48` | `Rule` | `Baker-Gammel-Wills failure` | `the Pade table for general meromorphic f does not converge uniformly outside poles (Lubinsky showed the Baker-Gammel-Wills conjecture false in general, true for a subsequence version) so uniform convergence cannot be assumed in non-meromorphic settings.` |
| 850 | `fc08105b` | `Rule` | `Froissart doublets in Pade` | `spurious pole-zero pairs of about the same location with tiny residue appear in the presence of rounding or noise; robust Pade by SVD (Gonnet-Guttel-Trefethen 2013) truncates singular values of the Toeplitz matrix below tol, deleting doublets.` |
| 851 | `c2d20c3e` | `Rule` | `Pade-Hermite and Hermite-Pade` | `given several functions f_1..f_n find polynomials p_0..p_n of degrees d_i with sum p_i f_i = O(z**(sum d_i+n)); includes simultaneous approximation (type II) and gives algebraic approximants for functions with branch points, replacing poles by algebraic roots with the branch point accuracy better than Pade.` |
| 852 | `be7163f9` | `Rule` | `Quadratic and Hermite-Pade for branch points` | `Shafer quadratic approximant solves P f**2 + Q f + R = 0 with polynomial P,Q,R; the branch points are the zeros of the discriminant Q**2 - 4PR and the approximant represents cuts that Pade replaces by chains of poles (cut simulated by pole accumulation along the cut).` |
| 853 | `137b0fa2` | `Rule` | `Stahl theorem for Pade of branch cuts` | `diagonal Pade poles accumulate on the unique minimal-capacity cut (the S-contour) of the function; poles of Pade approximants therefore indicate branch cut locations and a pole-line of equally spaced residues signals a cut, not true poles.` |
| 854 | `3945f555` | `Rule` | `Loewner framework (Mayo-Antoulas 2007)` | `from data (z_i, f_i) and (w_j, g_j) the Loewner matrix L_(ij) = (f_i - g_j)/(z_i - w_j) and shifted Loewner give a minimal rational realisation; rank of L (SVD gap) equals the McMillan degree; AAA is the Loewner approach with greedy interpolation points.` |
| 855 | `9fd8d85f` | `Rule` | `Loewner rank test for pole count` | `the singular value gap of L between sigma_n and sigma_(n+1) exceeding about 1e4 gives the number n of poles; noise raises the floor sigma_(n+1) ~ noise level.` |
| 856 | `365a0130` | `Rule` | `Vector fitting (Gustavsen-Semlyen 1999)` | `fit f(s) ~ sum r_k/(s-a_k) + d + s h by iteratively relocating poles: solve a linear least-squares problem for sigma(s) = 1 + sum c_k/(s-a_k) and new poles = zeros of sigma = eigenvalues of A - b c**T; converges in 3 to 10 iterations for smooth data and gives stable passive-enforceable models in circuit and EM data.` |
| 857 | `7ba3fcc4` | `Rule` | `Vector fitting relaxed and orthonormal variants` | `relaxed vector fitting allows d_sigma free (removes bias), orthonormal vector fitting uses an orthonormal rational basis to cure the ill-conditioning of the partial fraction basis when poles cluster; the condition number of the least squares problem is reduced from 1e12 to near 1e2 in clustered cases.` |
| 858 | `6e681897` | `Rule` | `Vector fitting stability enforcement: flip unstable poles s` | `-conj(s) after each iteration; the residue passivity is checked a posteriori by the Hamiltonian eigenvalue test of the model; failure is common with poles at nearly the same frequency.` |
| 859 | `62419c61` | `Rule` | `RKFIT (Berljafa-Guttel)` | `rational Krylov fitting for matrix-valued data F(A) b by orthonormal rational Krylov spaces with pole relocation; solves nonlinear least squares for the poles by iteration, using O(n m**2) work.` |
| 860 | `b7383764` | `Rule` | `Prony method` | `for f_n = sum_(j=1..M) c_j z_j**n the z_j are the roots of the polynomial whose coefficients solve the Hankel system H a = -h; the c_j then follow by Vandermonde solve; exact for noiseless data and extremely ill-conditioned if the z_j cluster or lie near the unit circle.` |
| 861 | `4c1c3185` | `Rule` | `Matrix pencil / ESPRIT (Hua-Sarkar)` | `form the rectangular Hankel matrix of 2M+ samples, SVD-truncate to rank M, and take the eigenvalues of the shifted pencil as the z_j; error roughly noise * sqrt(N)/(sigma_M) (Cramer-Rao-near) and much better than Prony in noise.` |
| 862 | `577b12be` | `Rule` | `Beylkin-Monzon exponential sum approximation` | `approximate f on N points by sum of M exponentials with prescribed accuracy via the Hankel matrix SVD with singular value threshold and a rootfinding of the singular vector polynomial; M scales like log(1/eps) for smooth f and gives a data-driven alternative to Pade for Laplace-type residue sums.` |
| 863 | `5c49aea5` | `Rule` | `Thiele continued fraction` | `rational interpolation of a function through sample points yields a continued fraction whose convergents are rational interpolants; the poles arise from inverse differences; unstable with noise (use barycentric forms with SVD weights).` |
| 864 | `16dc1bb0` | `Rule` | `Floater-Hormann barycentric rational interpolation` | `poles-free on a real interval, convergence O(h**(d+1)) in the equispaced case and a stable alternative when the target has no pole to recover, differing from AAA which intentionally places poles.` |
| 865 | `943c0678` | `Rule` | `Stable barycentric evaluation` | `use the second (true) barycentric formula with weights w_j and special handling of nodes; the evaluation is forward stable (Higham) and errors near a pole are bounded since w_j/(z-z_j) pairs cancel in the ratio.` |


#### P10.C07 Contour Integral Eigenvalue and Resolvent Methods  (leaves 866..882, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 866 | `6646051a` | `Rule` | `Beyn contour method (2012)` | `for a holomorphic matrix function T(z) with k eigenvalues inside C, form A_p = (1/(2 pi i)) closed z**p T(z)**(-1) V^ dz for p=0,1 with random n x l probe V^ (l >= k), compute SVD A_0 = V_0 Sigma_0 W_0^H, B = V_0^H A_1 W_0 Sigma_0**(-1) and take eig(B); convergence of the quadrature is exponential in the number of nodes K (error O(rho**(-K)) on Gauss or trapezoid) and the eigenvalue error is the quadrature error times the condition of the block.` |
| 867 | `e5334274` | `Rule` | `Beyn rank detection` | `the number of eigenvalues inside is the numerical rank of A_0 (SVD gap); choose l >= k (take l = 1.5 k or at least the largest geometric multiplicity) and rerun with larger l if the SVD shows no gap or the last singular value is not small; cost K shifted LU solves of size n with l right hand sides.` |
| 868 | `6d76a0b9` | `Rule` | `Beyn failure modes` | `eigenvalues close to the contour (error exp(-K delta/rho)), probe V^ nearly orthogonal to some invariant subspaces (lost eigenvalue), defective eigenvalues needing l larger than multiplicity, and ill-conditioned T(z) on the contour making the solves inaccurate.` |
| 869 | `b9d888f8` | `Rule` | `Beyn higher-moment variant` | `use A_0..A_(2p-1) and a block Hankel pencil to treat higher multiplicity or more eigenvalues than probe width (l p >= k), giving error reduction through block size at the cost of longer contour moment storage.` |
| 870 | `79b822fb` | `Rule` | `FEAST (Polizzi 2009)` | `compute the spectral projector P = (1/(2 pi i)) closed (zI - A)**(-1) dz by K quadrature nodes (Gauss-Legendre K = 8 to 16), apply to a subspace Y of m0 columns, Rayleigh-Ritz on the filtered subspace; each iteration contracts the subspace error by max over outside eigenvalues of abs(f(lambda_out))/abs(f(lambda_in)) with f the rational filter, typically 1e-3 to 1e-6 per iteration, and m0 >= 1.5 * (eigenvalue count) is standard.` |
| 871 | `a8ed5407` | `Rule` | `FEAST convergence law` | `subspace iteration with rational filter rho(lambda) = sum_j omega_j/(z_j - lambda); the error after l iterations is about (max_(out) abs rho / min_(in) abs rho)**l, so eigenvalues near the interval edge converge slowly and the number of nodes K controls the filter transition width.` |
| 872 | `a6fb56cc` | `Rule` | `FEAST non-Hermitian and nonlinear extensions` | `use a contour surrounding a complex region and left and right search spaces (non-Hermitian FEAST) or the nonlinear FEAST (Gavin-Miedlar-Polizzi) with contour integration of T(z)**(-1); rates are governed by the same filter ratio with an oblique projector.` |
| 873 | `7a720afe` | `Rule` | `FEAST failure modes` | `wrong m0 (too small loses eigenvalues, too large costs more), poles of the resolvent (eigenvalues) near quadrature nodes causing blowup of one term, and missed eigenvalues with eigenvector orthogonal to the random start; run two seeds and compare counts as diagnostic.` |
| 874 | `8d48319c` | `Rule` | `Sakurai-Sugiura (SS) method` | `block moments mu_k = U^H (1/(2 pi i)) closed z**k (zB - A)**(-1) V dz for k=0..2M-1, then solve a Hankel generalized eigenproblem built from block Hankel matrices H_M and H_M^<; the eigenvalues in C are the eigenvalues of the pencil; CIRR (Sakurai-Tadano 2007) replaces the Hankel pencil by Rayleigh-Ritz on the filtered block, stable and equivalent to FEAST in convergence.` |
| 875 | `bc81ef4c` | `Rule` | `SS parameter selection` | `number of right-hand sides L, moment degree M, nodes N satisfy L M >= (number of eigenvalues in C); stability requires N >= 16 to 32 and singular value truncation at 1e-12 relative; failure when LM is too small (some eigenvalues missed) or too large (spurious eigenvalues which a residual check removes).` |
| 876 | `f41ca405` | `Rule` | `Resolvent evaluation sharing` | `with the shifted systems (z_j I - A) x = v solved by shifted Krylov (multishift CG/GMRES) all K shifts share one Krylov space, giving O(m n) work for m iterations independent of K for the dominant part; relevant for large sparse A.` |
| 877 | `bd5d1ac3` | `Rule` | `Contour integral eigen-solver parallel structure` | `the K nodes are independent solves, giving trivial scalability (K-fold) plus parallel LU; the main cost is K LU factorisations of dimension n (sparse direct) and this beats shift-invert Lanczos when interior eigenvalue counts reach hundreds.` |
| 878 | `d47f16ac` | `Rule` | `Nonlinear eigenvalue problem (NEP) by AAA/CORK linearization` | `approximate T(z) by a rational function in a region, linearize by a companion-type pencil (CORK, Van Beeumen-Meerbergen-Michiels) of size n m and apply rational Krylov; contour methods avoid the linearization but need the solves.` |
| 879 | `1b4f7d8f` | `Rule` | `Pole search by residual inverse iteration and Newton on T` | `from the contour approximation of an eigenpair refine by Newton (quadratic) or residual inverse iteration (linear but cheap), checking that the refined eigenvalue stays in the contour.` |
| 880 | `b21a9b2c` | `Rule` | `Spectral projector from contour for matrix functions` | `f(A) = (1/(2 pi i)) closed f(z)(zI - A)**(-1) dz is evaluated by trapezoid on a circle or conformal contour; Hale-Higham-Trefethen (2008) for spectrum in [m,M] with a contour mapped by elliptic functions gives error about exp(-2 pi**2 K/(ln(M/m)+3)) with K nodes (textbook claim, not checked here), so condition number kappa=M/m costs only ln kappa in K.` |
| 881 | `986de6e2` | `Rule` | `Contour integral for the matrix sign, square root and exponential` | `Talbot or conformal-map contours give K=10 to 20 solves for 1e-10; compare with Zolotarev rational approximants (same exponential rate in ln kappa) which need K about log kappa log(1/eps).` |
| 882 | `2792834d` | `Rule` | `Eigenvalue counting by stochastic trace estimation` | `number of eigenvalues in C = trace of the projector P estimated by Hutchinson with p random vectors, relative error about 1/sqrt(p k); used to set the subspace size before FEAST (Di Napoli-Polizzi-Saad).` |


#### P10.C08 Steepest Descent and Saddle Point Numerics  (leaves 883..899, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 883 | `2e923a5f` | `Rule` | `Steepest descent for I(lambda) = integral g(z) e**(lambda f(z)) dz` | `deform the contour through saddles f'(z_0)=0 along paths where Im f is constant and Re f decreases fastest; leading term I ~ g(z_0) sqrt(2 pi/(-lambda f''(z_0))) e**(lambda f(z_0)) with relative error O(1/lambda), and the full expansion has coefficients from derivatives of g and f at z_0 (DLMF 2.4 and 2.3(iv)).` |
| 884 | `09356bfa` | `Rule` | `Next correction term of the saddle expansion` | `I = sqrt(2 pi/(-lambda f2)) e**(lambda f0) [g0 + (1/lambda)(-g2/(2 f2) + g1 f3/(2 f2**2) - ... )] with f_k = f**(k)(z_0)/k!; the exact coefficients are given by the Bleistein-Handelsman or Bender-Orszag Gaussian-moment formula of the inverse series; check by repeating with doubled lambda (error ratio 2**-2 or 2**-1 for even terms).` |
| 885 | `0a2949ec` | `Rule` | `Numerical steepest descent (Huybrechs-Vandewalle 2006)` | `evaluate each steepest path by Gauss-Laguerre with n nodes, converting the oscillatory integral into non-oscillatory exponential decay integrals; the error decreases with lambda like lambda**(-(2n+1)) for a non-stationary endpoint in the textbook analysis (not re-measured here), so cost decreases as lambda grows.` |
| 886 | `55dc5fef` | `Rule` | `Numerical steepest descent for stationary points of order r` | `Gauss-Laguerre on the half-path with variable change p = (z - z_0)**(r+1) has error O(lambda**(-(2n+1)/(r+1))); implementation needs the path found by Newton on f(z)=f(z_0) + i s and then Gauss rule nodes z_j via the same inverse.` |
| 887 | `53d97878` | `Rule` | `Steepest descent path computation` | `follow dz/ds = -conj(f'(z))/abs(f'(z)) (gradient flow of Re f) or solve f(z(s)) = f(z_0) - s by Newton from the previous point; risk: paths run to infinity in different valleys and a saddle connection (Stokes line) requires adding contributions of two saddles.` |
| 888 | `8fc4df19` | `Rule` | `Stokes phenomenon numerics` | `when the steepest path from one endpoint hits another saddle (Stokes line), the coefficient of the subdominant exponential jumps; the smooth transition is Berry's error function (smoothed Stokes) with width sqrt(lambda); resurgent numerics use the Borel plane singularities.` |
| 889 | `c3170443` | `Rule` | `Two coalescing saddles` | `uniform expansion via the Airy function (Chester-Friedman-Ursell) with canonical variable zeta**3/3 - zeta... valid through the coalescence, non-uniform saddle formula blows up as saddles approach with relative error O(1) at zero separation.` |
| 890 | `44cb7de0` | `Rule` | `Endpoint and algebraic-singularity contributions` | `add the endpoint term (Watson lemma) with relative order lambda**(-1/2) and branch point term for g with (z-a)**beta; the combined sum has error from truncation after the leading term of each.` |
| 891 | `3739c782` | `Rule` | `Laplace's method` | `for real I = integral g(t) e**(lambda f(t)) dt with a unique interior maximum f''<0: I ~ g(t_0) sqrt(2 pi/(lambda abs f''(t_0))) e**(lambda f(t_0)); first correction O(1/lambda); checks Stirling n! ~ sqrt(2 pi n) (n/e)**n with relative error 1/(12 n).` |
| 892 | `c40fbbc7` | `Rule` | `Watson lemma` | `integral from 0 to infinity of t**(alpha-1) sum a_k t**k e**(-lambda t) dt ~ sum a_k Gamma(alpha+k)/lambda**(alpha+k), Poincare-type asymptotic series, divergent in general; truncate at the smallest term with error comparable to that term (optimal truncation).` |
| 893 | `ed0584aa` | `Rule` | `Optimal truncation and Borel summation` | `for a factorially divergent series sum a_k/lambda**k with a_k ~ k! A**(-k) the best truncation index is k ~ A lambda and the accuracy is e**(-A lambda); Borel sum evaluated by Pade of the Borel transform (Borel-Pade) removes the exponential limit when the Borel transform is meromorphic and no singularity lies on the integration ray.` |
| 894 | `4bee1d26` | `Rule` | `Method of stationary phase` | `I = integral g e**(i lambda phi) dt ~ g(t_0) sqrt(2 pi/(lambda abs phi''(t_0))) e**(i lambda phi(t_0) + i pi/4 sign phi''(t_0)); relative error O(1/lambda); fails for degenerate stationary points (phi''=0 gives Airy-type lambda**(-1/3) scaling).` |
| 895 | `c5abffcc` | `Rule` | `Modified steepest descent for contour integrals over unbounded cuts` | `for Hankel loop integrals use the contour that wraps the cut and the saddles, with the cut contribution evaluated by Gauss-Laguerre or Gauss-Jacobi.` |
| 896 | `e008c690` | `Rule` | `Birkhoff-Olver exponentially improved remainder` | `after truncation near the smallest term the remainder is itself an integral equal to (smoothed) Stokes multiplier times an exponentially small series, giving error e**(-2 A lambda) from one extra Borel-type resummation (Berry-Howls hyperasymptotics, Olde Daalhuis-Olver).` |
| 897 | `5533ae62` | `Rule` | `Hyperasymptotic expansions` | `re-expand the remainder with the residue-type expansions at adjacent saddles (Berry-Howls); accuracy beyond optimal truncation, each level cuts the error to roughly the square root of the preceding exponent, evaluate for confluent hypergeometric as in DLMF 2.7.` |
| 898 | `41637114` | `Rule` | `Uniform asymptotics with a coalescing pole` | `for saddle near a pole, the leading term involves the complementary error function times the pole residue (Van der Waerden method), the non-uniform saddle plus pole formula with residue is inaccurate by O(1) when the saddle is near the pole.` |
| 899 | `56f2a99e` | `Rule` | `Pole contribution crossing a steepest descent path` | `when deforming the contour a pole crossed contributes (+-) 2 pi i Res(g e**(lambda f), pole) exactly and must be added (including the sign by orientation); omission produces an error of order the residue, an essentially exponential term, usually recognised by the failure of the saddle approximation to match the check integral.` |


#### P10.C09 Talbot, Bromwich and Hankel Contours (inverse Laplace residue sums)  (leaves 900..912, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 900 | `4394e04c` | `Rule` | `Bromwich integral and residue theorem` | `f(t) = (1/(2 pi i)) integral over Re s = c of F(s) e**(st) ds, closing left gives f(t) = sum Res(F(s)e**(st)) over all singularities of F; with infinitely many poles the sum is a convergent series for t>0 whose truncation error is the tail of the residue series.` |
| 901 | `cf6f0c84` | `Rule` | `Talbot contour (Talbot 1979)` | `deform the Bromwich line into a path s(theta) = sigma + mu theta (cot(alpha theta) + i nu) with the end bending into the left half plane where e**(st) decays; the trapezoid rule on theta converges geometrically, with N points error about exp(-1.3 N)-class rate (cited from Weideman; textbook claim, not checked).` |
| 902 | `9ba363d3` | `Rule` | `Fixed Talbot (Abate-Valko 2004)` | `f(t) ~ (r/M) [0.5 F(r) e**(rt) + sum_(k=1..M-1) Re( e**(t s_k) (1 + i sigma_k) F(s_k) ) ], with s_k = r k (cot(k pi/M) + i), r = 2M/(5t), sigma_k = k pi/M + (k pi/M cot(k pi/M) - 1) cot(k pi/M); precision about 0.6 M digits with M evaluations of F (using multiprecision of 1.1 M digits); fails for F with poles in right half plane and for non-analytic data.` |
| 903 | `e72c27ab` | `Rule` | `Weideman optimised Talbot contour` | `s(theta) = (N/t)(0.5017 theta cot(0.6407 theta) - 0.6122 + 0.2645 i theta), -pi<theta<pi, giving error roughly 1.3 times better exponent than the Abate-Valko choice and N=16 sufficient for 1e-10 for F analytic off the negative real axis (standard constants; not re-verified here).` |
| 904 | `633dc06d` | `Rule` | `Parabolic and hyperbolic contours (Weideman-Trefethen 2007)` | `z(theta) = N/t (0.1309 - 0.1194 theta**2 + 0.2500 i theta) for the parabola and z = N/t (1 + sin(0.6122 + 0.5017 theta... ) for the hyperbola; hyperbolic contours (Weideman-Trefethen) give rates up to about 3.2 per node in the weakly-sectorial singularity case; use when F has branch point on negative axis and singularities in a sector of angle.` |
| 905 | `cb619357` | `Rule` | `Weeks method` | `expand f in Laguerre functions via Cauchy integral of F on the circle; trapezoid on the circle with FFT gives Laguerre coefficients; accuracy exponentially in N when F is analytic outside a disc, needs optimum scaling b and sigma, error depends strongly on sigma (use Weideman 1999 parameter selection) and requires smooth f.` |
| 906 | `fae904e9` | `Rule` | `Crump and Durbin Fourier series inversion` | `f(t) ~ (e**(ct)/T)[Re F(c)/2 + sum Re(F(c+ik pi/T) e**(i k pi t/T))] with error about e**(-2cT) and acceleration by epsilon algorithm; for t < T/2 it is cheap but gives only 4 to 8 digits and the sum over poles convergence requires a Wynn epsilon.` |
| 907 | `9a4bb941` | `Rule` | `de Hoog-Knight-Stokes` | `Fourier series for the Bromwich integral with the quotient-difference (continued fraction) acceleration rather than epsilon; 2M+1 terms with M=20 usually gives 1e-8 for smooth f; fails near discontinuities of f (Gibbs-like ringing near t=T) and for F with unbounded growth in the right half plane.` |
| 908 | `0c7474c1` | `Rule` | `Stehfest with precision law` | `f(t) ~ (ln 2/t) sum_(k=1..2n) V_k F(k ln 2/t) with Salzer-type weights V_k; needs about 2.2 n digits of arithmetic and attains about 0.9 n digits (for smooth non-oscillatory f); fails for oscillatory f (use Talbot, de Hoog).` |
| 909 | `b260d6f5` | `Rule` | `Residue series truncation for inverse Laplace` | `for F with poles s_k=-a_k+-i b_k the residue sum sum e**(s_k t) r_k converges like e**(-a_k t) for t>0, so the tail after K poles is below e**(-a_(K+1) t) sum abs r_k and the series is useless near t=0 (slow); use the Talbot contour or Euler-Maclaurin at small t.` |
| 910 | `99ea65f7` | `Rule` | `Hankel contour for functions with branch point at 0` | `f(t) = (1/(2 pi i)) integral over a Hankel contour around the negative real axis; evaluate by splitting into cut-side integrals plus a circle; keyhole numerics need Gauss-Jacobi (alpha equal to singularity exponent) to avoid the endpoint singularity.` |
| 911 | `288a3bdc` | `Rule` | `Luke-type Weeks and Talbot for fractional functions` | `F(s) = s**(-alpha) etc. has no poles, only a branch cut; Talbot with s(theta) curving left of the cut yields 1e-12 with N=32 while residue methods are inapplicable.` |
| 912 | `4f89c79d` | `Rule` | `Inversion diagnostic` | `compute with two methods (Talbot N and de Hoog M) or with Talbot at N and 2N; agreement to 1e-8 certifies; discrepancy indicates singularities to the right or noise in F; the error of Talbot with noise delta in F is delta times the contour length factor about N.` |


#### P10.C10 Infinite Residue Sums, Mittag-Leffler and Acceleration  (leaves 913..929, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 913 | `bae28999` | `Rule` | `Mittag-Leffler expansion: for f meromorphic with poles a_k and residues r_k and suitable decay f(z) = f(0) + sum_k r_k (1/(z - a_k) + 1/a_k) (or without subtraction if f` | `0 along contours); truncation to the K nearest poles gives error bounded by sum_(k>K) abs(r_k) abs(z)/(abs(a_k) abs(z - a_k)).` |
| 914 | `293fe606` | `Rule` | `Truncation error law of residue sums` | `for poles a_k ~ k pi and abs(r_k) = O(1) the tail after K terms is O(1/K), the regularised form pairing (a_k, -a_k) gives O(1/K**2); the tail is accelerated by the Euler-Maclaurin tail or a Richardson step in 1/K, doubling the order.` |
| 915 | `7ab6cac7` | `Rule` | `Residue sum by pole pairs` | `combine conjugate pairs r_k/(z-a_k) + conj r_k/(z - conj a_k) to a real term to avoid cancellation and halve memory; for cot or Gamma-type poles use sum over n of 1/(z-n) paired as 2z/(z**2-n**2).` |
| 916 | `c7b04d16` | `Rule` | `Richardson on residue sums` | `if S_K = S + c K**(-p) + ... then 2**p S_(2K) - S_K over 2**p-1 removes the leading error; with unknown p estimate from three terms p ~ log2((S_K - S_(K/2))/(S_(2K)-S_K)) (Aitken style) and iterate for the Romberg-like table.` |
| 917 | `334f7734` | `Rule` | `Aitken delta-squared and Wynn epsilon for residue sums` | `Aitken works for geometric tails, the Wynn epsilon table gives Pade-equivalent acceleration with 2k+1 terms giving the [k/k] Pade at the series variable; fails for logarithmic convergence (sum of 1/k**s) where epsilon gives only slow gains (use Levin u or Richardson).` |
| 918 | `11f7c558` | `Rule` | `Levin transform u` | `S_n ~ S + omega_n sum_(j<k) c_j/(n+1)**j with omega_n = (n+1) a_n; accelerates logarithmically convergent sums (sum of residues r_k ~ k**-s) and alternating ones; sensitive to rounding at high order (amplification about 2**k).` |
| 919 | `67a8f0cd` | `Rule` | `Euler-Maclaurin tail for residue sums` | `sum_(k>=K) g(k) = integral from K to infinity of g + g(K)/2 - sum B_(2j)/(2j)! g**(2j-1)(K) with remainder O(g**(2p)(K)) when g is smooth; used where the residue magnitude r(k) is an analytic function of k; error per term decreases rapidly in K.` |
| 920 | `10f1986a` | `Rule` | `Abel-Plana formula` | `sum_(n>=0) f(n) = integral_0^inf f + f(0)/2 + i integral_0^inf (f(it) - f(-it))/(e**(2 pi t) - 1) dt for f analytic in Re z >= 0 with growth conditions, replacing a slowly convergent sum with an integral of rapidly decaying integrand.` |
| 921 | `1a69afb9` | `Rule` | `Residue theorem for sums` | `sum_n f(n) = -sum over poles a of f of Res(pi cot(pi z) f(z), z=a) when f decays faster than 1/z on large circles; for alternating sums replace cot by csc; for the cutoff version the arc contribution is bounded by ML lemma and must be added to the error budget.` |
| 922 | `98e1a517` | `Rule` | `Sommerfeld-Watson transformation` | `convert partial wave sum sum_l (2l+1) a_l P_l(cos theta) to a contour integral and sum over Regge poles lambda_k(E): series converges rapidly for large theta; truncation error bounded by the first neglected Regge pole residue; fails for theta near 0 (use direct sum).` |
| 923 | `b4000420` | `Rule` | `Poisson and Voronoi summation` | `sum_n f(n) = sum_k F(2 pi k); transforms a slowly decaying sum of residues into a rapidly converging dual; condition: f analytic in a strip of width a gives error e**(-2 pi a) per term on the dual side.` |
| 924 | `3ac4e581` | `Rule` | `Lindelof residue sums` | `for sums over lattice points of a function with known singularities use the integral over a circle of radius R and the residue of cot with the bound abs(cot(pi z)) < coth(pi/2) on squares; reduces to evaluation at the circle at cost O(N).` |
| 925 | `f0edaad2` | `Rule` | `Zeta-regularised and Ramanujan sums of residue series` | `for divergent sums of residues that arise as formal expansions (Casimir energies) sum a_n n**(-s) analytically continued; used with caution and checked by the Abel-Plana subtraction.` |
| 926 | `75faa511` | `Rule` | `Kramers-Kronig numerics` | `for causal response chi(omega) analytic in the upper half plane, Re chi(omega) = (1/pi) PV integral Im chi(omega')/(omega' - omega) d omega'; evaluated by subtraction of the singularity or Hilbert transform via FFT with O(N log N) cost; endpoint truncation tail needs extrapolation, error O(1/omega_max) unless the tail is modelled (sum rule).` |
| 927 | `516fc420` | `Rule` | `Principal value quadrature by singularity subtraction` | `PV integral from a to b of f(x)/(x-c) = integral (f(x)-f(c))/(x-c) dx + f(c) ln((b-c)/(c-a)) with the first integral smooth, exact quadrature rules (Gauss-Legendre) converge geometrically for analytic f.` |
| 928 | `a46043ac` | `Rule` | `Hunter-Okecha PV quadrature (subtraction form with Gauss-Legendre)` | `PV integral over [-1,1] of f(x)/(x-c) dx = integral of (f(x)-f(c))/(x-c) dx + f(c) ln((1-c)/(1+c)) for -1<c<1; apply the n-point Gauss-Legendre rule to the smooth first term, which is exact when f is a polynomial of degree at most 2n; error geometric in n for analytic f; the difference quotient is evaluated stably as a divided difference when x_j is within about 1e-8 of c, since the cancellation loses digits like eps/\|x_j-c\|.` |
| 929 | `8424fbcc` | `Rule` | `Hadamard finite-part and higher order poles on the path` | `finite-part integral of f/(x-c)**2 is defined by integration by parts or the Hadamard limit; numerical evaluation by Kolm-Rokhlin or Gauss with analytic subtraction; no principal value exists.` |


#### P10.C11 Branch Cuts and Keyhole Contours  (leaves 930..941, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 930 | `f5e69ff5` | `Rule` | `Keyhole contour for integrals of x**(a-1) R(x) over the positive axis: integral_0^inf x**(a-1) R(x) dx = (2 pi i/(1 - e**(2 pi i a))) sum Res(z**(a-1) R(z)) with z**(a-1) = exp((a-1) log z) on arg in (0, 2 pi); valid for 0<Re a<(pole order), R rational with no poles on the positive axis; the factor magnitude pi/sin(pi a) blows up as a` | `integer (use the limit via derivative).` |
| 931 | `7f38f39e` | `Rule` | `Numerical keyhole` | `evaluate the two lips and a small circle radius eps; the circle contributes O(eps**(Re a)) and the large arc O(R**(Re a - pole degree)); choose eps, R by tolerance; the lip integrals have endpoint singularities (x**(a-1)) treated by Gauss-Jacobi or the double exponential rule.` |
| 932 | `00ba581d` | `Rule` | `Double exponential (tanh-sinh) for endpoint singularities of cut integrals` | `error O(exp(-c N/ln N)) with N nodes, insensitive to integrable algebraic or logarithmic endpoint singularities; fails if singularities lie inside the interval or near the real axis (distance d: needs N ~ (pi/d)).` |
| 933 | `f2d1f03b` | `Rule` | `Gauss-Jacobi node approach` | `integral (1-x)**alpha (1+x)**beta f(x) dx with f analytic uses n-point Gauss-Jacobi with error O(rho**(-2n)); nodes via Golub-Welsch (O(n**2)) or Hale-Townsend (O(n)); the fallback when the branch power is known.` |
| 934 | `651970be` | `Rule` | `Hankel contour for Gamma` | `1/Gamma(z) = (1/(2 pi i)) integral over Hankel loop e**t t**(-z) dt valid for all z; trapezoid on a deformed Hankel loop (hyperbola or Talbot shape) converges geometrically and gives machine accuracy with 20 to 30 nodes for Re z moderate; fails for large abs(z) because of cancellation (use Stirling then).` |
| 935 | `32bcb222` | `Rule` | `Branch point as limit of poles: Pade poles accumulate on a cut; their residues approach the cut discontinuity density (Stahl); use to detect the cut and to evaluate the jump from pole positions and residues sum_k r_k/(z - p_k)` | `(1/(2 pi i)) integral jump/(s-z) ds.` |
| 936 | `3b9bb63d` | `Rule` | `Cut discontinuity from residues` | `for f with a cut on [a,b] the Cauchy integral f(z) = (1/(2 pi i)) integral_a^b [f(x+i0) - f(x-i0)]/(x - z) dx; compute by the trapezoid in conformal variable; endpoint singularities at branch points handled by Gauss-Jacobi.` |
| 937 | `0f6d0e11` | `Rule` | `Polylog and log-singular cuts` | `crossing the cut changes the branch by 2 pi i times the winding; always track the winding number during continuation (analytic continuation along the contour, not by principal branch) otherwise sign errors give errors of 2 pi i in integrals; diagnostic check by closing the contour.` |
| 938 | `5e5c69dc` | `Rule` | `Continuous logarithm tracking` | `compute log f along the contour by accumulating Im log(f_(j+1)/f_j) so that the branch is continuous; the step must keep each increment below pi (adaptive), identical to the argument-principle step control.` |
| 939 | `199ce3ba` | `Rule` | `Residue at a branch point and generalized residue` | `for f = g(z)(z-a)**beta with non-integer beta the contour integral around a is zero (small circle) if Re beta > -1; no residue exists; Puiseux series in (z-a)**(1/q) have coefficient of (z-a)**(-1) as a formal residue only for integer q cases; check by circle integral that is branch-dependent.` |
| 940 | `cacaf795` | `Rule` | `Contour deformation around cuts` | `when the integrand has cuts along the real axis the contour is pushed to the line with Im z = h and the integral evaluated by trapezoid for strip analytic f with error exp(-2 pi d/h') (Sinc quadrature with step h and strip half-width d gives exp(-2 pi d/h)).` |
| 941 | `f91bde72` | `Rule` | `Sinc quadrature for line integrals over analytic strips` | `trapezoid rule h sum_{k=-N..N} f(k h) with strip half-width d and decay \|f(x)\| <= exp(-alpha \|x\|); discretisation error O(exp(-2 pi d/h)) and truncation error O(exp(-alpha N h)); balancing them at h = sqrt(2 pi d/(alpha N)) gives error O(exp(-sqrt(2 pi d alpha N))); this is the real-line analogue of the circle trapezoid rule for periodic integrands; failure mode: a singularity inside the strip fixes d and caps the rate.` |


#### P10.C12 Validated Enclosures and Rigorous Residues  (leaves 942..955, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 942 | `ed805828` | `Rule` | `Interval Cauchy residue` | `a_(-1) = (1/(2 pi i)) closed f dz bounded by the trapezoid sum with quadrature error bound plus truncated Laurent coefficient bounds: abs(error) <= 2 M(r) (r/R)**N/(1-(r/R)**N) where M(r) is an interval-arithmetic bound of abs f on the circle.` |
| 943 | `d9bcf78f` | `Rule` | `Rigorous trapezoid error bound (Petras / Johansson)` | `for f analytic on the annulus 1/rho < \|z\| < rho with \|f\| <= M, the N-point trapezoid rule on the unit circle approximates the mean of f with error at most 2 M rho**(-N)/(1 - rho**(-N)); ball arithmetic (Arb) integrates f along a path by adaptive Gauss-Legendre with an analytic error bound and returns a ball containing the true integral with certified radius.` |
| 944 | `6d014972` | `Rule` | `Arb rigorous integration of holomorphic functions (Johansson 2017)` | `adaptive Gauss-Legendre with bisection and an a priori bound using the maximum on an ellipse around each interval; certified 100-digit contour integrals in seconds for functions with hundred-digit accuracy requirement; used to compute residues certified.` |
| 945 | `d30adcdc` | `Rule` | `Taylor models for the integrand bound` | `M(r) bound by Taylor models of f over a disc panel of the circle, with remainder interval, much tighter (order K**-1) than naive interval evaluation which has overestimation O(width); needed when f is large near cancellation.` |
| 946 | `daa0bed0` | `Rule` | `Rigorous pole location by interval Newton and Krawczyk` | `for f analytic in a box the Krawczyk operator K(X) = c - Y f(c) + (I - Y f'(X))(X - c) verifies existence and uniqueness of a zero if K(X) is in interior of X; works on complex plane as a 2D real system with complexified interval arithmetic.` |
| 947 | `df254bdb` | `Rule` | `Rigorous count by Rouche on a polygon` | `for contour C subdivided into panels, certify abs(f - g) < abs(g) by interval arithmetic on each panel; success gives the exact number of zeros inside C; for g = (z - c)**n it certifies n zeros in a disc around c (certified root clusters).` |
| 948 | `3d71683a` | `Rule` | `Validated eigenvalue enclosures from contour integrals` | `verified Beyn/FEAST uses a posteriori Bauer-Fike or Krawczyk residual bounds: for computed approximate eigenpair (lambda, x) with residual r = T(lambda) x the nearest eigenvalue is within norm(r) cond; combine with trace counting for completeness proof.` |
| 949 | `44417c7f` | `Rule` | `Validated residue by Rouche plus contour` | `certify that exactly one pole is in the disc by Rouche and then enclose the residue as the interval Cauchy integral; this gives a rigorous interval for g(a)/h'(a) independent of any closed form.` |
| 950 | `3468ff5c` | `Rule` | `Condition number of simple pole location: pole of g/h at a with h'(a)!=0 moves by delta h/h'(a) under perturbation delta h, so the conditioning is 1/abs(h'(a)); residue g(a)/h'(a) has relative condition abs(g'(a)/g(a)) abs(delta a)+abs(h''(a)/h'(a)) abs(delta a) + ..., so ill-conditioned for nearly coincident poles where h'(a)` | `0.` |
| 951 | `2f974545` | `Rule` | `Cluster conditioning and the total residue` | `m poles in a cluster of diameter d have residues of size about 1/d**(m-1) with cancellation to O(1) total; the individual residues have condition number about d**(-(m-1)) but the sum of residues in the cluster is the integral over a loop around the whole cluster and is well conditioned (chk: 1/(z**3 - 1e-9) cluster of three poles gave total residue 3e-17 from 32 circle samples, individual residues are 1e6 in size).` |
| 952 | `49d4982c` | `Rule` | `Multiple pole splitting under perturbation` | `an m-fold pole splits into m simple poles at distance about (eps)**(1/m) and residues of size eps**(-(m-1)/m); never compute the residue of a multiple pole by locating simple poles numerically: integrate around the whole cluster.` |
| 953 | `6b51392b` | `Rule` | `Partial fraction conditioning` | `converting a rational function to partial fractions from coefficients is exponentially ill-conditioned for degree above 20 with real poles (the Wilkinson effect); use poles from eigenvalues (balanced companion matrix, Aberth-Ehrlich, MPSolve) and residues from the formula r_k = p(a_k)/q'(a_k) with multiplicity, or the barycentric representation.` |
| 954 | `61baa152` | `Rule` | `Residue by derivative with complex arithmetic` | `Res = g(a)/h'(a) with h' by Lyness-Moler contour (no cancellation) or automatic differentiation (exact up to rounding); naive finite difference in h' loses eps**(1/2) of accuracy.` |
| 955 | `18b9ed02` | `Rule` | `Precision escalation` | `if two radii or two N disagree beyond tolerance repeat with doubled precision (double-double, quad, mpmath style) since the rounding amplification eps*M(r)/abs(a) is the only source of non-geometric error; a 2x precision increase reveals whether the answer was rounding-limited.` |


#### P10.C13 High-Order Poles Without Symbolic Differentiation  (leaves 956..967, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 956 | `de2453c2` | `Rule` | `Residue at an m-th order pole via Taylor jet` | `write f(z) = g(z)/(z-a)**m, compute the Taylor series of g at a to degree m-1 by truncated power series arithmetic (add, multiply by Cauchy product O(m**2), divide by recurrence O(m**2), exp, log, sin and cos by ODE recurrences O(m**2)) and read c_(m-1); cost O(m**2) per primitive operation versus exponential growth of symbolic differentiation.` |
| 957 | `51315f24` | `Rule` | `Truncated power series recurrence (Griewank-Walther)` | `for u = exp(v) u_k = (1/k) sum_(j=1..k) j v_j u_(k-j); for u = log v u_k = (v_k - (1/k) sum_(j=1..k-1) j u_j v_(k-j))/v_0; for u = v**p: k v_0 u_k = sum_(j=1..k) (p j - (k-j)) v_j u_(k-j); each costs O(k) per coefficient, O(m**2) for m coefficients.` |
| 958 | `dc24f455` | `Rule` | `Leibniz alternative` | `for f = g h with h simple (e.g. exp) (m-1)th derivative of g h at a is sum_(j) binomial(m-1,j) g**(j) h**(m-1-j); cost O(m) products once the derivative lists are known; numerically stable in the Taylor-coefficient form (no binomial growth) i.e. use c_k = sum g_j h_(k-j).` |
| 959 | `c11fd430` | `Rule` | `Faa di Bruno and Bell polynomial form` | `derivatives of composite g(u(z)) are given by Bell polynomials B_(n,k)(u',u'',...); costs exponential in n if enumerated and O(n**2) by the power-series recurrence (Taylor coefficient of g o u via Riordan arrays); avoid explicit Bell expansions beyond n about 10.` |
| 960 | `77961268` | `Rule` | `Series composition by Brent-Kung` | `Taylor coefficients of g(u(z)) of length m can be composed in O(m**(1.5) log m) ring operations (baby-step giant-step), or O(m log**2 m) by Kinoshita-Li (2024), which matters for very high-order poles (m >= 1000) in power series arithmetic.` |
| 961 | `08f86993` | `Rule` | `Residue by Lagrange inversion` | `if the pole structure comes from u(z) = z**m times analytic w(z) the residue of F(u(z)) reduces to a Lagrange-Burmann coefficient [t**(m-1)] ... computed by the Lagrange inversion formula n [z**n] H(z)**k... (see Lagrange inversion entries of the existing catalog); avoids derivative towers for composite essential or branch structures.` |
| 962 | `c788cc24` | `Rule` | `Complex-step and hyper-dual numbers` | `complex-step gives first derivatives to machine precision for real analytic f (no subtractive cancellation), hyper-dual numbers extend to second derivatives exactly; neither extends efficiently to order above 3 so Taylor jets or contour derivatives are used for high order poles.` |
| 963 | `28b1a84f` | `Rule` | `High-order numerical differentiation failure` | `central differences for the k-th derivative have optimal error about eps**(2/(k+2)) so order m=8 loses 80 percent of the digits; the Taylor jet or Lyness-Moler contour keeps full accuracy (error order eps).` |
| 964 | `6883caf4` | `Rule` | `Pole of unknown order` | `detect m by comparing the contour integrals of (z-a)**k f(z) for k=0,1,2..; the first k at which the circle integral of (z-a)**k f converges to zero (as N doubles) when k>=m, or by the Laurent block (FFT) negative-power coefficient pattern; the largest negative index with non-negligible coefficient is m.` |
| 965 | `af2b2237` | `Rule` | `Residue of products and quotients with many factors` | `use logarithmic derivative recurrence: if f has poles of order m_i at a_i then Res(f f'... ) but for sum-of-residue formulas use the identity Res_(z=a) f'/f = order (integer) and Res f g'/g = sum of m_i g(a_i) (Newton-type) for the moment formulation.` |
| 966 | `4ddcecc9` | `Rule` | `Residue at infinity and change of variable` | `Res_(z=inf) f = -Res_(w=0) w**(-2) f(1/w); the sum of all finite residues plus the residue at infinity is zero; use to replace a large circle computation by a small one when infinity is less singular (chk by trapezoid: both sides agree to 1e-16).` |
| 967 | `98a97347` | `Rule` | `Series acceleration by contour for polynomial denominators` | `for rational f = P/Q with deg Q = n the sum of residues of f z**k is a linear recurrence; evaluated by the Chebyshev-Prony fit of the sequence mu_k = sum_j r_j a_j**k with the Hankel pencil (see Prony method) when roots are known only through moments.` |


#### P10.C14 Failure Modes and Diagnostic Table for Residue Fallbacks  (leaves 968..978, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 968 | `09e36433` | `Rule` | `Failure catalogue of the trapezoid residue: (1) pole near circle` | `slow geometric decay, diagnose with N doubling; (2) missing singularity -> integral off by an integer multiple of residue, diagnose with two radii; (3) circle cuts a branch cut -> a step in log tracking, diagnose with the continuous log winding; (4) f large on circle -> rounding floor eps*M(r)*r; (5) f not analytic (noise, tables) -> error floor at noise, no exponential decay.` |
| 969 | `1e457eed` | `Rule` | `Failure catalogue of AAA and Pade` | `spurious poles (Froissart doublets) near sample region, missing poles beyond the sample hull, loss of accuracy at tol below eps scale, branch-cut simulation by pole chains (equally spaced residues on a curve), and unstable behaviour for noisy data without SVD truncation.` |
| 970 | `b61e1d41` | `Rule` | `Failure catalogue of Delves-Lyness` | `more than 8 zeros in one region (Newton identities blow up); zero or pole on the contour; multiple zeros and nearby zero-pole pairs (zero-pole cancellation) which the count sums to zero; function evaluated with absolute error larger than the distance to the nearest zero times the residue; remedy: subdivide, shift the contour, use Kravanja-Van Barel.` |
| 971 | `d2c89590` | `Rule` | `Failure catalogue of contour eigen-solvers` | `probe misses, closeness to contour, spurious eigenvalues from over-sized subspace (residual test T(lambda)x < tol removes them), eigenvalue counts that change with the quadrature (diagnostic), and the need for a doubled number of nodes to confirm.` |
| 972 | `2699f5cc` | `Rule` | `Failure catalogue of steepest descent` | `coalescing saddles (Airy), poles near the path (error function correction), Stokes lines (jump of subdominant terms), unbounded valley change (wrong saddle chosen) and infinite series divergence beyond optimal truncation.` |
| 973 | `fcb22fbc` | `Rule` | `Failure catalogue of residue sums` | `logarithmic convergence of the sum, oscillating series (Gibbs), accumulation of rounding in Wynn epsilon table (two to four extra digits lost per column) and poles of the summand coinciding with sample integers (cot poles).` |
| 974 | `8a011bf5` | `Rule` | `Selection table by data type: formula known and analytic annulus` | `trapezoid or Taylor jet; only samples on a curve -> AAA, Loewner, vector fitting; time series of exponentials -> Prony or matrix pencil; matrix function F(z) -> Beyn or FEAST; large parameter -> saddle; infinite sum -> Mittag-Leffler plus acceleration; rigorous result -> interval Cauchy plus Rouche.` |
| 975 | `46dfc611` | `Rule` | `Cross-method consistency test` | `compare the residue from the trapezoid (N), a Pade of Taylor data (L=M) and AAA on the same samples; three agreeing digits is the default acceptance and any pair disagreeing identifies which assumption (analyticity, rank, sample region) is violated.` |
| 976 | `7603c8d2` | `Rule` | `Diagnostic of residue magnitude versus noise` | `a residue r_k below noise level times the distance to the samples (about delta/ distance) is not resolved and should be declared absent; sorting residues by abs(r_k)/(distance to data hull) shows the gap between physical and spurious poles.` |
| 977 | `2e56f253` | `Rule` | `Method cost summary` | `trapezoid N evaluations (about 20 to 60 for 1e-15); FFT Laurent O(N log N); Taylor jet O(m**2); Delves-Lyness count N points per region plus O(N_zeros**3); AAA O(M m**3); Beyn K solves of size n; Talbot N=16 to 32 evaluations of F; saddle O(1) per saddle; Abel-Plana single integral.` |
| 978 | `0fb5568a` | `Rule` | `Sibling catalog pointers` | `for Gauss-Kronrod and double exponential rules see Gauss-Kronrod rule (NUM) in the derivatives catalog; for Laplace inversion tables see the Laplace transforms catalog; for Pade and rational approximation theory see the functional-approx catalog (rational and Pade entries); for FFT cost laws see the FFT fallback part.` |


# 17. REGENERATION
Rebuild `.vres` from `residues.md` whenever the embedded SHA-256 (§16.3) changes.
