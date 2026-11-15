# DISCRETE LAPLACE TRANSFORM TREE CONTAINER — `DlaplaceTree` (`$std::tree::dlaplace`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `discrete-laplace-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::dlaplace` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 790 entries** of [`discrete-laplace-transforms.md`](./discrete-laplace-transforms.md) (417 table rows + 373 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16241..E16248` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a sequence, lattice or time-scale function and a discrete Laplace convention, what is its transform pair, property, region of convergence, inversion or difference-equation solution, and which advanced method applies when no table entry matches?"*

```mermaid
flowchart LR
    CAT["discrete-laplace-transforms.md<br/>(790 entries)"] --> BLD["DlaplaceTreeBuilder"] --> V[".vdlaplace (mmap, CRC32C)"] --> TREE["DlaplaceTree"] --> EMIT["DlaplaceEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **22 Parts**, **66 Chapters**, **107 Groups**, **790 Leaves** (373 rules + 417 rows), **196 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **15120 B (~14.8 KiB)**; Cold (Tier 4) = 16N: 12640 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: DlaplaceLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: DlaplaceBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: DlaplaceLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vdlaplace` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`DlaplaceEpochGuard`); `.vdlaplace` magic `"VDLAPLACE"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16241..E16248`)
```vetra
$struct: $state_dlaplacetree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_dlaplacetree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_dlaplacetree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_dlaplacetree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_dlaplacetree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_dlaplacetree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_dlaplacetree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "dlaplace_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dlaplacetree_empty;
    $transition: ($from <- &$state_dlaplacetree_empty,          $to <- &$state_dlaplacetree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_dlaplacetree_ingesting; }
    $transition: ($from <- &$state_dlaplacetree_ingesting,      $to <- &$state_dlaplacetree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_dlaplacetree_canonicalizing; }
    $transition: ($from <- &$state_dlaplacetree_canonicalizing, $to <- &$state_dlaplacetree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_dlaplacetree_phf_building; }
    $transition: ($from <- &$state_dlaplacetree_phf_building,   $to <- &$state_dlaplacetree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_dlaplacetree_frozen_ready; }
    $transition: ($from <- &$state_dlaplacetree_empty,          $to <- &$state_dlaplacetree_mmap_readonly,  $guard <- (vdlaplace_opened == true))            { $current_state <- &$state_dlaplacetree_mmap_readonly; }
    $transition: ($from <- &$state_dlaplacetree_mmap_readonly,  $to <- &$state_dlaplacetree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_dlaplacetree_corrupted; }
}
$struct: DlaplaceRuleNotFound        { u32 code <- 16241u; str error_id <- "E16241"; str head; str message; }
$struct: DlaplaceOutsideValidity     { u32 code <- 16242u; str error_id <- "E16242"; u32 leaf; str validity_note; str message; }
$struct: DlaplaceCatalogCorruptError { u32 code <- 16248u; str error_id <- "E16248"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { DlaplaceLeafHot, DlaplaceBranchRecord, DlaplaceLeafCold,
               $state_dlaplacetree_empty, $state_dlaplacetree_ingesting, $state_dlaplacetree_canonicalizing, $state_dlaplacetree_phf_building, $state_dlaplacetree_frozen_ready, $state_dlaplacetree_mmap_readonly, $state_dlaplacetree_corrupted,
               DlaplaceRuleNotFound, DlaplaceOutsideValidity, DlaplaceCatalogCorruptError },
    $stmac:  { dlaplace_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`discrete-laplace-transforms.md`](./discrete-laplace-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **DEFINITIONS AND CONVENTIONS OF DISCRETE LAPLACE TRANSFORMS** | 0 | 34 | 34 |
| P01.C01 | Sum-form lattice Laplace transform on the time scale hZ | 0 | 11 | 11 |
| P01.C02 | Delta (forward-difference) Laplace transform on hZ and general time scales | 11 | 21 | 10 |
| P01.C03 | Nabla Laplace transform and the Atici-Eloe form on N_a | 21 | 26 | 5 |
| P01.C04 | Related lattice forms: q-lattice, Laplace-Stieltjes, generating-function and probability forms | 26 | 32 | 6 |
| P01.C05 | Inversion integral on the primary strip (exact statement) | 32 | 34 | 2 |
| **P02** | **PAIRS OF THE SUM-FORM LATTICE LAPLACE TRANSFORM L_h** | 34 | 135 | 101 |
| P02.C01 | Impulses, steps, geometric and exponential sequences (z = e**(s*h), w = e**(-s*h), t = n*h) | 34 | 81 | 47 |
| P02.C02 | Trigonometric and hyperbolic sequences (t = n*h, theta = Omega*h, w = e**(-s*h)) | 81 | 102 | 21 |
| P02.C03 | Periodic sequences, impulse trains and rational recurrences (w = e**(-s*h)) | 102 | 118 | 16 |
| P02.C04 | Special-function and orthogonal-polynomial sequences | 118 | 135 | 17 |
| **P03** | **PAIRS OF THE DELTA AND NABLA LAPLACE TRANSFORMS ON hZ AND OF THE q-LATTICE** | 135 | 180 | 45 |
| P03.C01 | Delta Laplace transform on hZ: the time-scale table (z = 1 + s*h, t = n*h, e_lambda(t,0) = (1 + h*lambda)**n) | 135 | 163 | 28 |
| P03.C02 | Nabla Laplace transform on hZ: pairs (x = 1 - s*h, t = n*h, nabla exponential (1 - h*lambda)**(-n)) | 163 | 175 | 12 |
| P03.C03 | q-lattice and arbitrary discrete time scales (generic Laplace transform with e_(ominus z)(sigma(t), t0)) | 175 | 180 | 5 |
| **P04** | **REGIONS OF CONVERGENCE, STRIPS, POLES AND ALIASING** | 180 | 211 | 31 |
| P04.C01 | Convergence abscissae and regions of convergence of the lattice transforms | 180 | 195 | 15 |
| P04.C02 | Poles on the lattice, residues and the periodic pole pattern | 195 | 211 | 16 |
| **P05** | **PROPERTIES AND THEOREMS OF THE LATTICE LAPLACE TRANSFORMS** | 211 | 268 | 57 |
| P05.C01 | Sum-form transform L_h: algebraic properties (F = L_h{f}, G = L_h{g}, z = e**(s*h), w = 1/z) | 211 | 248 | 37 |
| P05.C02 | Delta transform on hZ: operational rules (F = L_Delta{f}, z = 1 + s*h) | 248 | 260 | 12 |
| P05.C03 | Nabla transform on hZ: operational rules (N = N_h{f}, x = 1 - s*h) | 260 | 268 | 8 |
| **P06** | **RELATION TO THE CONTINUOUS LAPLACE TRANSFORM: LIMIT h -> 0, EULER-MACLAURIN, POISSON SUMMATION AND ALIASING** | 268 | 299 | 31 |
| P06.C01 | Exact closed forms and Bernoulli expansions for the exponential (beta = s + alpha, Re(beta) > 0) | 268 | 273 | 5 |
| P06.C02 | Poisson summation, aliasing and exactness for band-limited signals | 273 | 277 | 4 |
| P06.C03 | Euler-Maclaurin expansion of the lattice transform (g(t) = f(t)*e**(-s*t), Re(s) large) | 277 | 289 | 12 |
| P06.C04 | Limits of the delta and nabla transforms and the Hilger maps | 289 | 294 | 5 |
| P06.C05 | Exponential function and Taylor/Hilger limits h -> 0 of time-scale objects | 294 | 299 | 5 |
| **P07** | **INVERSION OF DISCRETE LAPLACE TRANSFORMS** | 299 | 325 | 26 |
| P07.C01 | Series expansion and recursion (w = e**(-s*h)) | 299 | 302 | 3 |
| P07.C02 | Partial fractions and the residue sum over the primary strip | 302 | 308 | 6 |
| P07.C03 | Contour integrals: circle formula and the trapezoid (FFT) method | 308 | 315 | 7 |
| P07.C04 | Two-sided inversion and region of convergence selection | 315 | 319 | 4 |
| P07.C05 | Inversion from real-axis data and special inversion rules | 319 | 325 | 6 |
| **P08** | **SOLVING DIFFERENCE AND DYNAMIC EQUATIONS BY THE LATTICE LAPLACE TRANSFORM** | 325 | 354 | 29 |
| P08.C01 | First-order delta equations y^Delta = lambda*y + f(t) on hZ (y_(n+1) = (1 + h*lambda)*y_n + h*f(n*h)) | 325 | 341 | 16 |
| P08.C02 | Nabla equations, q-lattice equations and matrix systems | 341 | 354 | 13 |
| **P09** | **SYSTEMS, TRANSFER FUNCTIONS AND STABILITY CRITERIA IN THE s-, z- AND DELTA-PLANES** | 354 | 379 | 25 |
| P09.C01 | Transfer functions on lattices and frequency responses | 354 | 358 | 4 |
| P09.C02 | Stability tests for polynomials in z: Schur-Cohn, Jury and Routh-Hurwitz via the bilinear map | 358 | 370 | 12 |
| P09.C03 | State feedback, observers and sampled-data control on the lattice | 370 | 379 | 9 |
| **P10** | **ADDITIONAL PAIRS OF THE SUM-FORM TRANSFORM: PRODUCTS, CUMULATIVE SUMS, WINDOWS, q-SERIES AND SPECIAL NUMBERS** | 379 | 416 | 37 |
| P10.C01 | Polynomial-exponential products and cumulative sums (w = e**(-s*h), t = n*h) | 379 | 416 | 37 |
| **P11** | **DISCRETE FRACTIONAL LAPLACE TRANSFORMS: GRUNWALD-LETNIKOV, RIEMANN-LIOUVILLE AND NABLA FRACTIONAL SUMS** | 416 | 438 | 22 |
| P11.C01 | Grunwald-Letnikov weights, fractional differences and sums on the lattice hZ | 416 | 435 | 19 |
| P11.C02 | Fractional Laplace-type transforms on time scales and generalised exponential functions | 435 | 438 | 3 |
| **P12** | **DISCRETISATION MAPS BETWEEN THE s-PLANE AND THE z-PLANE** | 438 | 468 | 30 |
| P12.C01 | Substitution maps s -> z (rational approximations of z = e**(s*h)) | 438 | 468 | 30 |
| **P13** | **LAPLACE-STIELTJES, GENERATING-FUNCTION AND PROBABILITY-GENERATING FORMS ON LATTICES** | 468 | 495 | 27 |
| P13.C01 | Laplace-Stieltjes transforms of lattice random variables (X = h*N, P(N = n) = p_n) | 468 | 486 | 18 |
| P13.C02 | Discretisation of continuous laws and discrete-time queues, branching and renewal | 486 | 495 | 9 |
| **P14** | **USES IN SIGNAL PROCESSING AND CONTROL: LATTICE TRANSFORMS OF STANDARD SYSTEMS** | 495 | 513 | 18 |
| P14.C01 | Standard digital systems read as lattice transfer functions (z = e**(s*h)) | 495 | 513 | 18 |
| **P15** | **SAMPLED CONTINUOUS FUNCTIONS (ALIASING SUMS) AND TWO-SIDED LATTICE PAIRS** | 513 | 533 | 20 |
| P15.C01 | Aliasing sums: L_h{f}(s) = sum_k F_c(s + 2*pi*i*k/h) + h*f(0+)/2 for causal f (symmetric summation) | 513 | 522 | 9 |
| P15.C02 | Two-sided lattice pairs (bilateral Z-transform in the variable s; strip stated; w = e**(-s*h), z = 1/w) | 522 | 533 | 11 |
| **P16** | **CALCULUS ON hZ USED BY THE DELTA AND NABLA TRANSFORMS** | 533 | 553 | 20 |
| P16.C01 | Derivative rules on hZ (sigma(t) = t + h, rho(t) = t - h) | 533 | 539 | 6 |
| P16.C02 | Exponential function, trigonometric functions and sums on hZ | 539 | 549 | 10 |
| P16.C03 | Operator relations behind the transform rules | 549 | 553 | 4 |
| **P17** | **FURTHER DELTA, NABLA AND q-LATTICE PAIRS AND IDENTITIES** | 553 | 596 | 43 |
| P17.C01 | More delta-transform pairs on hZ (z = 1 + s*h, x[n] = f(n*h); L_Delta{f} = (h/z)*X(z)) | 553 | 572 | 19 |
| P17.C02 | More nabla-transform pairs on hZ (x = 1 - s*h; N_h{f} = h*sum_(n>=1) f(n*h)*x**(n-1)) | 572 | 585 | 13 |
| P17.C03 | q-lattice calculus (Jackson derivative D_q, q-numbers, Gauss binomials) | 585 | 596 | 11 |
| **P18** | **DICTIONARY BETWEEN Z-TRANSFORM STATEMENTS AND LATTICE LAPLACE STATEMENTS; INTERPOLATION TRANSFORMS; EVALUATION OF F ON FREQUENCY GRIDS** | 596 | 631 | 35 |
| P18.C01 | Dictionary: Z-domain operation <-> lattice-Laplace operation (z = e**(s*h), X(z) = F(s)/h) | 596 | 623 | 27 |
| P18.C02 | Evaluating F on frequency grids: DFT/FFT relations and exact aliasing statements | 623 | 631 | 8 |
| **P19** | **MULTIDIMENSIONAL, MATRIX-VALUED AND DIRICHLET-SERIES FORMS** | 631 | 653 | 22 |
| P19.C01 | Two-dimensional lattice Laplace transform on h1*N0 x h2*N0 (w1 = e**(-s1*h1), w2 = e**(-s2*h2)) | 631 | 646 | 15 |
| P19.C02 | Matrix-valued sequences and the resolvent | 646 | 650 | 4 |
| P19.C03 | Relation to general Dirichlet series | 650 | 653 | 3 |
| **P20** | **SEQUENCE TRANSFORMATIONS AS OPERATIONS ON THE LATTICE TRANSFORM** | 653 | 668 | 15 |
| P20.C01 | Binomial, Euler, Stirling and Hadamard-type transformations (A(w) = sum a_n*w**n, F = h*A(w), w = e**(-s*h)) | 653 | 668 | 15 |
| **P21** | **INVERSE TABLES AND SUPPLEMENTARY THEOREMS FOR THE LATTICE TRANSFORMS** | 668 | 713 | 45 |
| P21.C01 | Inverse delta-transform table on hZ (F(s) -> f(t) = f(n*h), z = 1 + s*h, e_lambda(t,0) = (1 + h*lambda)**n) | 668 | 685 | 17 |
| P21.C02 | Inverse nabla and sum-form tables (selection) | 685 | 697 | 12 |
| P21.C03 | Supplementary theorems on regions of convergence, Abel summation and repeated sums | 697 | 704 | 7 |
| P21.C04 | Supplementary sum-form pairs (w = e**(-s*h)) | 704 | 713 | 9 |
| **P22** | **FALLBACK AND APPROXIMATION METHODS: DISCRETE LAPLACE TRANSFORMS** | 713 | 790 | 77 |
| P22.C01 | Diagnosis: deciding that no table pair applies and choosing the fallback | 713 | 723 | 10 |
| P22.C02 | Exact extensions that still stay symbolic | 723 | 729 | 6 |
| P22.C03 | Numerical recovery of sequences and poles from transform data | 729 | 744 | 15 |
| P22.C04 | Fast and long-memory evaluation of fractional lattice operators | 744 | 750 | 6 |
| P22.C05 | Time-scale discretisation error control and structure preservation | 750 | 758 | 8 |
| P22.C06 | Certification and error control | 758 | 765 | 7 |
| P22.C07 | Structured algorithms, model reduction and rational surrogates for lattice transfer data | 765 | 779 | 14 |
| P22.C08 | Divergent, singular and boundary cases of the lattice transform | 779 | 784 | 5 |
| P22.C09 | Non-uniform sampling, streaming and super-resolution | 784 | 790 | 6 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `discrete-laplace-transforms.md`, 1164 lines, SHA-256 `e0ab2b002feed56ad5198d3fc869bc45a0dabab5cfc31ae8bf39e4b1471f28fe` |
| Table rows parsed | 417 |
| Rule lines parsed | 373 |
| **Leaves emitted below** | **790** |
| Source pipe-lines accounted for | 525 = 417 rows + 373 rule rows + 23 header rows + 23 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 790 of 790 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — DEFINITIONS AND CONVENTIONS OF DISCRETE LAPLACE TRANSFORMS  (leaves 0..33)


#### P01.C01 Sum-form lattice Laplace transform on the time scale hZ  (leaves 0..10, 11 leaves)

> Scope: Discrete Laplace transforms on lattices and time scales and the correspondences to the Z-transform and the continuous Laplace transform: the sum-form transform L_h{f}(s) = h*sum f(n*h)*e**(-s*n*h) (z = e**(s*h), periodicity 2*pi*i/h, primary strip, aliasing), two-sided versions, the delta and nabla Laplace transforms on hZ and on general discrete time scales (time-scale exponential e_lambda(t,0), circle plus/minus, Hilger maps, Hilger delta), q-lattice and Hahn calculus; regions of convergence, abscissae, pole lattices and residues; pair tables for exponentials, falling and rising factorials with Stirling and Eulerian forms, polynomials, binomials, trigonometric and hyperbolic sequences, periodic sequences and impulse trains, Bessel, orthogonal-polynomial, Fibonacci/Lucas, harmonic, number-theoretic, partition, q-series and window sequences, sampled continuous functions through aliasing sums, two-sided pairs and inverse tables; all properties and theorems (linearity, shifts with initial-term corrections, scaling by integer factors, multiplication by n and t, differences and sums, convolution, complex convolution, Parseval, initial and final value, Tauberian and Abelian statements, Paley-Wiener, 2D and matrix-valued forms); the limit h -> 0 (Euler-Maclaurin, Bernoulli and zeta expansions, Poisson summation, Richardson/Romberg, errors of the delta and nabla transforms); inversion (series, recursion, partial fractions and primary-strip residues, circle/FFT trapezoid with aliasing bounds, delta and nabla contour formulas, two-sided inversion); solving difference and dynamic equations with checked worked solutions, state-space and resolvent forms, transfer functions, Jury/Schur-Cohn/Routh-Hurwitz and Hilger-disc stability criteria, control and signal-processing uses; discrete fractional (Grunwald-Letnikov, Riemann-Liouville, Caputo, nabla Atici-Eloe) transforms with Mittag-Leffler type sequences; Laplace-Stieltjes, generating-function and probability-generating forms; discretisation maps between s and z (forward/backward Euler, Tustin with prewarping, theta and Pade maps, impulse-, step-, ramp-invariant, matched-Z, state-space forms); sequence transformations; and a part of fallback and approximation methods (numerical and algebraic recovery of sequences and poles: Berlekamp-Massey, Hankel/Loewner rank tests, Pade, Prony, matrix pencil, AAA, qd, contour moments, Wynn epsilon, FFT/CZT/NUFFT evaluation, fractional fast convolution, Navot-Lyness extrapolation, structure-preserving and delta-form discretisations, certification).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `65e2b112` | `Rule` | `Sum-form lattice Laplace transform: L_h{f}(s)` | `h*sum_(n=0..inf) f(n*h)*e**(-s*n*h), step h > 0, s complex, f defined on the lattice h*N0 = {0, h, 2h, ...}; the factor h makes it the left-endpoint Riemann sum of integral(0..inf) f(t)*e**(-s*t) dt` |
| 1 | `ba94f356` | `Rule` | `Substitution z = e**(s*h)` | `L_h{f}(s) = h*X(z) with x[n] = f(n*h), X(z) = sum_(n=0..inf) x[n]*z**(-n), z = e**(s*h) (exact, term by term; the unilateral Z-transform of the samples evaluated on the exponential map)` |
| 2 | `2038aa4a` | `Rule` | `Inverse substitution` | `X(z) = (1/h)*L_h{f}(Log(z)/h) for z != 0; every branch of the logarithm gives the same value because L_h is 2*pi*i/h periodic` |
| 3 | `1661a0bc` | `Rule` | `Periodicity in s` | `L_h{f}(s + 2*pi*i*k/h) = L_h{f}(s) for every integer k (e**(-2*pi*i*k*n) = 1); every lattice transform is an entire-strip repetition of its values on one strip of height 2*pi/h` |
| 4 | `29a75e05` | `Rule` | `Primary strip` | `S_h = {s : -pi/h < Im(s) <= pi/h}; z = e**(s*h) maps S_h one-to-one onto C minus {0}, and maps the left half-plane part Re(s) < 0 onto the open unit disc 0 < \|z\| < 1` |
| 5 | `a4e488eb` | `Rule` | `Aliasing of the s-plane` | `two Laplace variables s1, s2 with s1 - s2 = 2*pi*i*k/h (k integer) are indistinguishable on the lattice: e**(-s1*n*h) = e**(-s2*n*h) for all integer n; frequencies Omega and Omega + 2*pi*k/h alias` |
| 6 | `e59e3386` | `Rule` | `Nyquist line of the lattice` | `Im(s) = +-pi/h maps to z = e**(sigma*h)*(-1) on the negative real z-axis; the stability boundary Re(s) = 0 maps to the unit circle \|z\| = 1 traversed once per strip of height 2*pi/h` |
| 7 | `5aeb4e65` | `Rule` | `Impulse-train interpretation` | `L_h{f}(s) = integral(0..inf) e**(-s*t) * [h * sum_(n>=0) f(n*h)*delta(t - n*h)] dt, the ordinary Laplace transform of the sampled impulse train with area h*f(n*h) per impulse (without the weight h the ordinary Laplace transform of sum f(n*h)*delta(t-n*h) equals X(e**(s*h)))` |
| 8 | `d357a516` | `Rule` | `Lattice with offset` | `L_(h,a){f}(s) = h*sum_(n=0..inf) f(a + n*h)*e**(-s*(a + n*h)) = h*e**(-s*a)*sum_(n>=0) f(a + n*h)*e**(-s*n*h) (grid a + h*N0, a real); a shift of the grid origin multiplies by e**(-s*a)` |
| 9 | `493d4109` | `Rule` | `Two-sided lattice Laplace transform: L_h^(II){f}(s)` | `h*sum_(n=-inf..inf) f(n*h)*e**(-s*n*h) = h*X_II(e**(s*h)) with X_II the bilateral Z-transform; converges in a vertical strip sigma_1 < Re(s) < sigma_2 (possibly empty) that repeats identically along Im(s)` |
| 10 | `606fb940` | `Rule` | `Unilateral versus two-sided` | `L_h{f} = L_h^(II){f*u} with u(n*h) = 1 for n >= 0, 0 for n < 0; for a causal f both agree and their common ROC is a right half-plane Re(s) > sigma_a` |


#### P01.C02 Delta (forward-difference) Laplace transform on hZ and general time scales  (leaves 11..20, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 11 | `26eaa5b1` | `Rule` | `Time scale hZ operators` | `sigma(t) = t + h (forward jump), rho(t) = t - h (backward jump), mu(t) = h (graininess); f^Delta(t) = (f(t + h) - f(t))/h (delta derivative), f^nabla(t) = (f(t) - f(t - h))/h (nabla derivative)` |
| 12 | `28c214f6` | `Rule` | `Delta and nabla integrals on hZ` | `integral_a^b f(t) Delta t = h*sum_(t=a, a+h, ..., b-h) f(t); integral_a^b f(t) nabla t = h*sum_(t=a+h, ..., b) f(t); the fundamental theorem is F(b) - F(a) with F^Delta = f respectively F^nabla = f` |
| 13 | `290cc44f` | `Rule` | `Delta Laplace transform on hZ: L_Delta{f}(s)` | `h*sum_(n=0..inf) f(n*h)/(1 + s*h)**(n + 1), regressive when 1 + s*h != 0; this is integral_0^inf f(t)*e_(ominus s)(sigma(t), 0) Delta t with e_(ominus s)(sigma(n*h), 0) = (1 + s*h)**(-(n+1))` |
| 14 | `19fba8ba` | `Rule` | `Delta transform as Z-transform` | `L_Delta{f}(s) = (h/(1 + s*h))*X(1 + s*h) with X the unilateral Z-transform of x[n] = f(n*h); equivalently L_Delta{f}(s) = L_h{f}(s*)/(1 + s*h) with s* = Log(1 + s*h)/h` |
| 15 | `65d18c6d` | `Rule` | `Circle-minus operation` | `z ominus w = (z - w)/(1 + mu*w) on a time scale with graininess mu; ominus z = -z/(1 + mu*z); on hZ (1 + h*(ominus z)) = 1/(1 + h*z)` |
| 16 | `d9dd853a` | `Rule` | `Time scale exponential on hZ: e_lambda(t, 0) = (1 + h*lambda)**(t/h) for t in h*N0 (regressive: 1 + h*lambda != 0); the unique solution of y^Delta = lambda*y, y(0) = 1; as h` | `0, e_lambda(t,0) -> e**(lambda*t)` |
| 17 | `d7076d3a` | `Rule` | `Cylinder transformation` | `e_lambda(t, s) = exp(integral_s^t xi_(mu(tau))(lambda) Delta tau) with xi_mu(z) = Log(1 + mu*z)/mu for mu > 0 and xi_0(z) = z; on hZ xi_h(lambda) = Log(1 + h*lambda)/h so e_lambda(n*h, 0) = exp(n*Log(1 + h*lambda))` |
| 18 | `95408905` | `Rule` | `Laplace transform on a general time scale (Bohner-Peterson, Davis-Gravagne-Jackson-Marks-Ramos form)` | `L{f}(z) = integral_0^inf f(t)*e_(ominus z)(sigma(t), 0) Delta t over a time scale with 0 in T and sup T = inf; on a purely discrete scale with points t_0 = 0 < t_1 < ... and mu_j = t_(j+1) - t_j it reads sum_(k>=0) mu_k*f(t_k)*prod_(j=0..k) 1/(1 + mu_j*z)` |
| 19 | `08dca600` | `Rule` | `Universality of the time-scale table` | `on every discrete time scale with t_0 = 0 and graininess bounded below, L{1}(z) = 1/z and L{e_lambda(., 0)}(z) = 1/(z - lambda) for z in the region where prod 1/\|1 + mu_j*z\| decays geometrically; the table of the continuous Laplace transform carries over with e_lambda in place of e**(lambda*t)` |
| 20 | `6c8684b7` | `Rule` | `Hilger delta function: delta_a^H(t) = 1/mu(a) if t = a, 0 otherwise (unifies Dirac delta for mu = 0 and Kronecker delta for mu = 1); L{delta_0^H}(z) = 1/(1 + mu(0)*z) = e_(ominus z)(sigma(0), 0), which equals 1/(1 + h*z) on hZ and tends to 1 as h` | `0` |


#### P01.C03 Nabla Laplace transform and the Atici-Eloe form on N_a  (leaves 21..25, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 21 | `fa992c3f` | `Rule` | `Nabla Laplace transform on hZ: N_h{f}(s)` | `h*sum_(n=1..inf) f(n*h)*(1 - s*h)**(n - 1) (converges for \|1 - s*h\| < 1/limsup \|f(n*h)\|**(1/n)); for h = 1 and f on N_0 = {0,1,2,..} this is the Atici-Eloe transform sum_(k=1..inf) (1 - s)**(k-1)*f(k)` |
| 22 | `3c0a16ce` | `Rule` | `Nabla transform as Z-transform` | `N_h{f}(s) = (h/(1 - s*h))*(X(z) - x[0]) with z = 1/(1 - s*h), x[n] = f(n*h); the nabla transform is the Z-transform of the samples after dropping the n = 0 term, mapped by z = 1/(1 - s*h)` |
| 23 | `a9441bbc` | `Rule` | `Nabla exponential: e^_lambda(t, 0) = (1 - h*lambda)**(-t/h) on hZ (1 - h*lambda != 0): the solution of y^nabla = lambda*y, y(0) = 1; limit h` | `0 gives e**(lambda*t)` |
| 24 | `3d72981a` | `Rule` | `Nabla Laplace on N_a (general base point)` | `N_a{f}(s) = sum_(k=1..inf) (1 - s)**(k-1)*f(a + k) for f defined on N_a = {a, a+1, ...}, the Atici-Eloe nabla transform; the value f(a) is not seen by the transform` |
| 25 | `4072c617` | `Rule` | `Delta and nabla transforms are two parametrisations of one object` | `for the same sequence x[n], L_Delta uses z = 1 + s*h (shifted left, causal part kept at n >= 0) and N_h uses z = 1/(1 - s*h) with the n = 0 sample dropped; both give a Mobius image of the Z-transform of x, so they differ from L_h by a Mobius map of the s-plane (not the exponential map)` |


#### P01.C04 Related lattice forms: q-lattice, Laplace-Stieltjes, generating-function and probability forms  (leaves 26..31, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 26 | `3e044aaf` | `Rule` | `Laplace-Stieltjes form of a lattice transform` | `for g(t) = h*sum_(nh <= t) f(n*h) (a right-continuous step function with jumps h*f(n*h) at t = n*h), L*{g}(s) = integral e**(-s*t) dg(t) = L_h{f}(s)` |
| 27 | `11b217f6` | `Rule` | `Generating-function form` | `L_h{f}(s) = h*G(e**(-s*h)) with G(w) = sum_(n>=0) f(n*h)*w**n the ordinary generating function; the Laplace variable enters only through w = e**(-s*h) and \|w\| < 1 corresponds to Re(s) > 0` |
| 28 | `cc298dde` | `Rule` | `Laplace-Stieltjes transform of a lattice random variable` | `N integer-valued with P(N = n) = p_n: E[e**(-s*N)] = sum_(n>=0) p_n*e**(-s*n) = P(e**(-s)) = L_1{p}(s) with h = 1 (probability generating function evaluated at w = e**(-s)); Poisson(lambda): exp(lambda*(e**(-s) - 1)), all s` |
| 29 | `dddd9ec0` | `Rule` | `q-lattice time scale` | `T = q**N0 = {1, q, q**2, ...} (q > 1): sigma(t) = q*t, mu(t) = (q - 1)*t, f^Delta(t) = (f(q*t) - f(t))/((q - 1)*t) (Jackson q-derivative D_q), integral_1^(q**m) f(t) Delta t = (q - 1)*sum_(k=0..m-1) q**k*f(q**k); for 0 < q < 1 the scale is q**N0 with jumps toward 0 (backward)` |
| 30 | `36ce1c2f` | `Rule` | `Laplace transform on the q-lattice` | `L{f}(z) = sum_(k>=0) (q - 1)*q**k*f(q**k)*prod_(j=0..k) 1/(1 + (q - 1)*q**j*z) on T = q**N0 starting at t_0 = 1 (q > 1); L{1}(z) = 1/z, L{e_lambda(., 1)}(z) = 1/(z - lambda), z outside the closed set where some 1 + mu_j*z = 0` |
| 31 | `949a3ab7` | `Rule` | `Hahn difference and mixed lattices: D_(q,omega) f(x) = (f(q*x + omega) - f(x))/((q - 1)*x + omega) (Hahn); omega` | `0 gives the Jackson derivative, q -> 1 gives the forward difference with step omega; its lattice is x_k = q**k*x_0 + omega*[k]_q with [k]_q = (q**k - 1)/(q - 1)` |


#### P01.C05 Inversion integral on the primary strip (exact statement)  (leaves 32..33, 2 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 32 | `c00dc103` | `Rule` | `Inversion over the primary strip` | `f(n*h) = (1/(2*pi*i))*integral_(c - i*pi/h)^(c + i*pi/h) L_h{f}(s)*e**(s*n*h) ds for n >= 0, c > sigma_a (the h factors cancel: dz = h*z ds); the result is the same for any segment of length 2*pi/h` |
| 33 | `daa03ac4` | `Rule` | `Inversion as a Fourier coefficient` | `writing s = c + i*Omega: f(n*h)*e**(-c*n*h) = (h/(2*pi))*integral_(-pi/h)^(pi/h) (L_h{f}(c + i*Omega)/h)*e**(i*Omega*n*h) dOmega, the n-th Fourier coefficient of the 2*pi/h periodic function L_h{f}(c + i*Omega)/h` |


### Part P02 — PAIRS OF THE SUM-FORM LATTICE LAPLACE TRANSFORM L_h  (leaves 34..134)


#### P02.C01 Impulses, steps, geometric and exponential sequences (z = e**(s*h), w = e**(-s*h), t = n*h)  (leaves 34..80, 47 leaves)

| ord | key | kind | expression | L_h{f}(s) = h*sum f(n*h)*e**(-s*n*h) and region of convergence |
|---:|:---|:---|:---|:---|
| | | | **Impulses, steps and rectangular pulses** | |
| 34 | `b7881a25` | `Row` | `delta[n] (1 at n = 0, 0 otherwise)` | `h, all s` |
| 35 | `7eb3742c` | `Row` | `delta[n - k] (k >= 0 integer)` | `h*e**(-k*s*h), all s` |
| 36 | `375875d7` | `Row` | `u[n] = 1 for n >= 0 (step on the lattice)` | `h/(1 - e**(-s*h)) = h*z/(z - 1) = (h/2)*(1 + coth(s*h/2)), Re(s) > 0` |
| 37 | `13e83e82` | `Row` | `u[n] - u[n - N0] (rectangular pulse n = 0..N0-1; here N0 = 6)` | `h*(1 - e**(-N0*s*h))/(1 - e**(-s*h)), all s` |
| 38 | `d42158e8` | `Row` | `u[n - k] (delayed step, k >= 0; here k = 4)` | `h*e**(-k*s*h)/(1 - e**(-s*h)), Re(s) > 0` |
| 39 | `47fc53f2` | `Row` | `(-1)**n` | `h/(1 + e**(-s*h)) = h*z/(z + 1), Re(s) > 0 (poles at s = i*pi*(2k+1)/h)` |
| 40 | `7f48570b` | `Row` | `1 for even n, 0 for odd n` | `h/(1 - e**(-2*s*h)), Re(s) > 0` |
| 41 | `9ce3fcf1` | `Row` | `1 for odd n, 0 for even n` | `h*e**(-s*h)/(1 - e**(-2*s*h)), Re(s) > 0` |
| | | | **Geometric and exponential sequences** | |
| 42 | `7b92dd62` | `Row` | `a**n (a complex)` | `h*z/(z - a) = h/(1 - a*e**(-s*h)), Re(s) > ln(\\|a\\|)/h` |
| 43 | `bbbb2ff0` | `Row` | `e**(-alpha*t), t = n*h (alpha complex)` | `h/(1 - e**(-(s + alpha)*h)), Re(s) > -Re(alpha)` |
| 44 | `438592ae` | `Row` | `e**(lambda*t), t = n*h (lambda complex, here lambda = 0.4 + 0.9i)` | `h/(1 - e**(-(s - lambda)*h)), Re(s) > Re(lambda); for h*lambda -> 0 tends to 1/(s - lambda)` |
| 45 | `e2a74b96` | `Row` | `a**(n-1) for n >= 1 (delayed geometric)` | `h/(z - a) = h*e**(-s*h)/(1 - a*e**(-s*h)), Re(s) > ln(\\|a\\|)/h` |
| 46 | `7e8b7056` | `Row` | `n*a**n` | `h*a*z/(z - a)**2, Re(s) > ln(\\|a\\|)/h` |
| 47 | `c0d71542` | `Row` | `n*a**(n-1) (n >= 1)` | `h*z/(z - a)**2 = h*w/(1 - a*w)**2` |
| 48 | `c3d214db` | `Row` | `(n + 1)*a**n` | `h*z**2/(z - a)**2 = h/(1 - a*w)**2` |
| 49 | `af484a0e` | `Row` | `n**2*a**n` | `h*a*z*(z + a)/(z - a)**3 = h*a*w*(1 + a*w)/(1 - a*w)**3` |
| 50 | `a92e39ac` | `Row` | `binom(n + k, k)*a**n (k >= 0; here k = 3)` | `h*z**(k+1)/(z - a)**(k+1) = h/(1 - a*w)**(k+1)` |
| 51 | `158b0b75` | `Row` | `binom(n, k)*a**(n-k) (k >= 0; here k = 3)` | `h*z/(z - a)**(k+1) = h*w**k/(1 - a*w)**(k+1)` |
| 52 | `a815fa16` | `Row` | `a**n/n! (n >= 0)` | `h*exp(a*e**(-s*h)), all s (entire in s)` |
| 53 | `21d014b3` | `Row` | `a**n/(n!)**2` | `h*I_0(2*sqrt(a*e**(-s*h))), all s (I_0 modified Bessel function)` |
| | | | **Polynomial sequences in n and in t = n*h** | |
| 54 | `eb0c3431` | `Row` | `n` | `h*z/(z - 1)**2 = h*w/(1 - w)**2, Re(s) > 0` |
| 55 | `20744b05` | `Row` | `t = n*h (ramp)` | `h**2*z/(z - 1)**2 = h**2*e**(-s*h)/(1 - e**(-s*h))**2, Re(s) > 0; tends to 1/s**2 as h -> 0` |
| 56 | `cdabf1b9` | `Row` | `n**2` | `h*z*(z + 1)/(z - 1)**3 = h*w*(1 + w)/(1 - w)**3` |
| 57 | `ccabf026` | `Row` | `n**3` | `h*z*(z**2 + 4*z + 1)/(z - 1)**4 = h*w*(1 + 4*w + w**2)/(1 - w)**4` |
| 58 | `cfabf4df` | `Row` | `n**4` | `h*w*(1 + 11*w + 11*w**2 + w**3)/(1 - w)**5 (Eulerian numbers 1, 11, 11, 1)` |
| 59 | `63641321` | `Row` | `t**2 = (n*h)**2` | `h**3*w*(1 + w)/(1 - w)**3, Re(s) > 0` |
| 60 | `8fb45e7b` | `Row` | `n**k, k = 5 (Eulerian polynomial form)` | `h*w*A_5(w)/(1 - w)**6 with A_5(w) = 1 + 26*w + 66*w**2 + 26*w**3 + w**4` |
| 61 | `1e2e1009` | `Row` | `n**k, k >= 1 (Eulerian numbers A(k,m))` | `h*w*sum_(m=0..k-1) A(k,m)*w**m/(1 - w)**(k+1), Re(s) > 0 (A(k,m) = number of permutations of k with m ascents; checked k = 1..7)` |
| 62 | `9d90d6fd` | `Row` | `n**k, k >= 1 (Stirling numbers of the second kind S(k,j))` | `h*z*sum_(j=1..k) j!*S(k,j)/(z - 1)**(j+1), Re(s) > 0, from n**k = sum_j S(k,j)*n**(falling j); checked k = 1..7` |
| 63 | `613658b7` | `Row` | `n*(n-1)*...*(n-k+1) = n^(falling k), k >= 0` | `h*k!*z/(z - 1)**(k+1) = h*k!*w**k/(1 - w)**(k+1), Re(s) > 0; the falling factorial is the lattice analogue of t**k` |
| 64 | `8fdb31f2` | `Row` | `t^(falling k, step h) = t*(t - h)*...*(t - (k-1)*h), t = n*h` | `h**(k+1)*k!*z/(z - 1)**(k+1), Re(s) > 0; as h -> 0 tends to k!/s**(k+1)` |
| 65 | `8cbb78bf` | `Row` | `binom(n, k) (k = 4)` | `h*z/(z - 1)**(k+1) = h*w**k/(1 - w)**(k+1), Re(s) > 0` |
| 66 | `1928b6ae` | `Row` | `binom(N0, n) (finite binomial row, N0 = 7)` | `h*(1 + e**(-s*h))**N0, all s` |
| 67 | `a70b245c` | `Row` | `binom(n + r - 1, n) = rising factorial r^(n)/n! (r = 3)` | `h*(1 - w)**(-r) = h*(z/(z - 1))**r, Re(s) > 0` |
| 68 | `81e94505` | `Row` | `Gamma(n + nu)/(Gamma(nu)*n!) (nu = 0.7, real non-integer)` | `h*(1 - w)**(-nu) = h*(z/(z - 1))**nu (principal branch), Re(s) > 0` |
| 69 | `473cc096` | `Row` | `binom(2n, n) (central binomial)` | `h/sqrt(1 - 4*w), Re(s) > ln(4)/h` |
| 70 | `09430198` | `Row` | `Catalan C_n = binom(2n, n)/(n + 1)` | `h*(1 - sqrt(1 - 4*w))/(2*w), Re(s) > ln(4)/h` |
| 71 | `66d0426b` | `Row` | `binom(2n, n)*a**n (a complex, \\|4a\\| < \\|z\\|)` | `h/sqrt(1 - 4*a*w)` |
| 72 | `b5c8e1b2` | `Row` | `1/(n + 1) (n >= 0)` | `h*(-ln(1 - w))/w = h*z*ln(z/(z - 1)), Re(s) > 0` |
| | | | **Sequences with Gamma-function and polylogarithm forms** | |
| 73 | `36a7d354` | `Row` | `1/n**2 (n >= 1)` | `h*Li_2(e**(-s*h)), Re(s) >= 0 (polylogarithm; converges absolutely on Re(s) = 0)` |
| 74 | `3fd77ece` | `Row` | `1/n**p (n >= 1, p real)` | `h*Li_p(e**(-s*h)), Re(s) > 0 (also Re(s) = 0 if p > 1)` |
| 75 | `e16ed414` | `Row` | `1/n (n >= 1)` | `-h*ln(1 - e**(-s*h)), Re(s) > 0 (principal log; conditionally convergent on Re(s) = 0, s not in 2*pi*i*Z/h)` |
| 76 | `816f83c3` | `Row` | `1/(n + c)**p (n >= 0, c > 0; Hurwitz-Lerch Phi)` | `h*Phi(e**(-s*h), p, c) with Phi(w,p,c) = sum_(n>=0) w**n/(n + c)**p, Re(s) > 0; here p = 2, c = 1.5` |
| 77 | `94410e46` | `Row` | `H_n = sum_(k=1..n) 1/k (harmonic numbers)` | `-h*ln(1 - w)/(1 - w) = h*z*ln(z/(z - 1))/(z - 1)` |
| 78 | `d3d4a201` | `Row` | `H_n**(2) = sum_(k=1..n) 1/k**2` | `h*Li_2(w)/(1 - w), Re(s) > 0` |
| 79 | `9475be04` | `Row` | `H_n/(n + 1)` | `h*(ln(1 - w))**2/(2*w), Re(s) > 0` |
| 80 | `5d9ff936` | `Row` | `n*H_n` | `h*w*(1 - ln(1 - w))/(1 - w)**2, Re(s) > 0` |


#### P02.C02 Trigonometric and hyperbolic sequences (t = n*h, theta = Omega*h, w = e**(-s*h))  (leaves 81..101, 21 leaves)

| ord | key | kind | expression | L_h{f}(s) and region of convergence |
|---:|:---|:---|:---|:---|
| | | | **Pure oscillations** | |
| 81 | `253d6ed8` | `Row` | `cos(Omega*t)` | `h*(1 - cos(Omega*h)*w)/(1 - 2*cos(Omega*h)*w + w**2), Re(s) > 0; poles at s = +-i*Omega + 2*pi*i*k/h` |
| 82 | `f6bcee0b` | `Row` | `sin(Omega*t)` | `h*sin(Omega*h)*w/(1 - 2*cos(Omega*h)*w + w**2), Re(s) > 0` |
| 83 | `1ea7b686` | `Row` | `cos(theta*n) (theta real)` | `h*(1 - cos(theta)*w)/(1 - 2*cos(theta)*w + w**2) = h*z*(z - cos(theta))/(z**2 - 2*z*cos(theta) + 1)` |
| 84 | `7bbe6d3c` | `Row` | `sin(theta*n)` | `h*z*sin(theta)/(z**2 - 2*z*cos(theta) + 1)` |
| 85 | `be127846` | `Row` | `cos(pi*n) = (-1)**n` | `h*z/(z + 1)` |
| 86 | `72a2ce26` | `Row` | `cos(pi*n/2) (period 4: 1, 0, -1, 0)` | `h/(1 + w**2) = h*z**2/(z**2 + 1), Re(s) > 0; poles at s = +-i*pi/(2*h)` |
| 87 | `83e1ca9f` | `Row` | `sin(pi*n/2) (period 4: 0, 1, 0, -1)` | `h*w/(1 + w**2) = h*z/(z**2 + 1)` |
| 88 | `538b4f5d` | `Row` | `cos(2*pi*n/3) (period 3)` | `h*(1 + w/2)/(1 + w + w**2)` |
| 89 | `46fe9bd9` | `Row` | `cos**2(theta*n)` | `(h/2)*(1/(1 - w) + (1 - cos(2*theta)*w)/(1 - 2*cos(2*theta)*w + w**2))` |
| 90 | `4ecb6ecc` | `Row` | `sin**2(theta*n)` | `(h/2)*(1/(1 - w) - (1 - cos(2*theta)*w)/(1 - 2*cos(2*theta)*w + w**2))` |
| 91 | `68145b6c` | `Row` | `sin(a*n)*cos(b*n) (here a = 0.9, b = 0.4)` | `(1/2)*[L{sin((a+b)n)} + L{sin((a-b)n)}] with each term h*sin(c)*w/(1 - 2*cos(c)*w + w**2)` |
| | | | **Damped oscillations and hyperbolic sequences** | |
| 92 | `b28f5575` | `Row` | `e**(-alpha*t)*cos(Omega*t)` | `h*(1 - r*cos(Omega*h)*w)/(1 - 2*r*cos(Omega*h)*w + r**2*w**2) with r = e**(-alpha*h), Re(s) > -alpha` |
| 93 | `e0253ada` | `Row` | `e**(-alpha*t)*sin(Omega*t)` | `h*r*sin(Omega*h)*w/(1 - 2*r*cos(Omega*h)*w + r**2*w**2), r = e**(-alpha*h)` |
| 94 | `863adb98` | `Row` | `r**n*cos(theta*n) (0 < r)` | `h*(1 - r*cos(theta)*w)/(1 - 2*r*cos(theta)*w + r**2*w**2), Re(s) > ln(r)/h` |
| 95 | `fdf28230` | `Row` | `r**n*sin(theta*n)` | `h*r*sin(theta)*w/(1 - 2*r*cos(theta)*w + r**2*w**2)` |
| 96 | `18d9b067` | `Row` | `cosh(beta*t) (here beta = 0.6)` | `h*(1 - cosh(beta*h)*w)/(1 - 2*cosh(beta*h)*w + w**2), Re(s) > beta` |
| 97 | `5f36fa58` | `Row` | `sinh(beta*t) (here beta = 0.6)` | `h*sinh(beta*h)*w/(1 - 2*cosh(beta*h)*w + w**2), Re(s) > beta` |
| 98 | `7039f5cf` | `Row` | `n*cos(theta*n)` | `h*w*((1 + w**2)*cos(theta) - 2*w)/(1 - 2*w*cos(theta) + w**2)**2` |
| 99 | `3174eaf0` | `Row` | `n*sin(theta*n)` | `h*w*(1 - w**2)*sin(theta)/(1 - 2*w*cos(theta) + w**2)**2` |
| 100 | `37385234` | `Row` | `sin(theta*n)/n (n >= 1)` | `h*arctan(w*sin(theta)/(1 - w*cos(theta))) = (h/(2*i))*(ln(1 - w*e**(-i*theta)) - ln(1 - w*e**(i*theta))), Re(s) > 0 (principal logarithms)` |
| 101 | `9c71201b` | `Row` | `cos(theta*n)/n (n >= 1)` | `-(h/2)*ln(1 - 2*w*cos(theta) + w**2), Re(s) > 0` |


#### P02.C03 Periodic sequences, impulse trains and rational recurrences (w = e**(-s*h))  (leaves 102..117, 16 leaves)

| ord | key | kind | expression | L_h{f}(s) and region of convergence |
|---:|:---|:---|:---|:---|
| | | | **Periodic sequences with period N0** | |
| 102 | `c8c90ba3` | `Row` | `x[n + N0] = x[n], one period x[0..N0-1] (general periodic sequence)` | `h*sum_(m=0..N0-1) x[m]*w**m/(1 - w**N0), Re(s) > 0; poles at the N0 points s = 2*pi*i*k/(N0*h) per primary strip (where x has the corresponding DFT coefficient)` |
| 103 | `1cfe58d2` | `Row` | `impulse train delta_N0[n] = 1 if N0 divides n (here N0 = 4)` | `h/(1 - e**(-N0*s*h)), Re(s) > 0; simple poles at s = 2*pi*i*k/(N0*h), residue 1/N0 each` |
| 104 | `94974764` | `Row` | `weighted impulse train a**(n/N0) if N0 divides n (here N0 = 3, a = 0.8)` | `h/(1 - a*e**(-N0*s*h)), Re(s) > ln(a)/(N0*h)` |
| 105 | `ba690ba8` | `Row` | `square wave +1 for n mod 2*M < M, -1 otherwise (here M = 3)` | `h*(1 - w**M)/((1 + w**M)*(1 - w))` |
| 106 | `b44219c6` | `Row` | `sawtooth x[n] = n mod N0 (here N0 = 5)` | `h*w*(1 - N0*w**(N0-1) + (N0 - 1)*w**N0)/((1 - w)**2*(1 - w**N0))` |
| 107 | `8d40e893` | `Row` | `triangular wave 0, 1, 2, 1 repeated (period 4)` | `h*w*(1 + w)/((1 - w)*(1 + w**2)), Re(s) > 0` |
| 108 | `4fa54396` | `Row` | `Residues of a periodic sequence at the lattice poles` | `Res_(s = s_k) L_h{x}(s) = X[k]/N0 at s_k = 2*pi*i*k/(N0*h), X[k] = sum_(m=0..N0-1) x[m]*e**(-2*pi*i*k*m/N0) the DFT coefficient; so the line Re(s) = 0 carries exactly the DFT lines of the period` |
| | | | **Linear recurrences with constant coefficients (Fibonacci family)** | |
| 109 | `f39f2269` | `Row` | `Fibonacci F_n (F_0 = 0, F_1 = 1)` | `h*w/(1 - w - w**2) = h*z/(z**2 - z - 1), Re(s) > ln(phi)/h, phi = (1 + sqrt(5))/2` |
| 110 | `fb732729` | `Row` | `Lucas L_n (L_0 = 2, L_1 = 1)` | `h*(2 - w)/(1 - w - w**2), Re(s) > ln(phi)/h` |
| 111 | `bfad4e6b` | `Row` | `F_(n+1)` | `h/(1 - w - w**2)` |
| 112 | `3ccb8da6` | `Row` | `F_n**2` | `h*w*(1 - w)/((1 + w)*(1 - 3*w + w**2)), Re(s) > 2*ln(phi)/h` |
| 113 | `2e713705` | `Row` | `F_(2n)` | `h*w/(1 - 3*w + w**2)` |
| 114 | `f499d64e` | `Row` | `F_n*r**n` | `h*r*w/(1 - r*w - r**2*w**2) (r = 0.6)` |
| 115 | `9d5e08bb` | `Row` | `Pell numbers P_n (0, 1, 2, 5, 12, ...)` | `h*w/(1 - 2*w - w**2), Re(s) > ln(1 + sqrt(2))/h` |
| 116 | `c7e52933` | `Row` | `Jacobsthal J_n = (2**n - (-1)**n)/3` | `h*w/((1 + w)*(1 - 2*w)), Re(s) > ln(2)/h` |
| 117 | `1dc34bba` | `Row` | `Tribonacci T_n (0, 0, 1, 1, 2, 4, 7, ...)` | `h*w**2/(1 - w - w**2 - w**3), Re(s) > ln(1.8393)/h (dominant root of x**3 = x**2 + x + 1)` |


#### P02.C04 Special-function and orthogonal-polynomial sequences  (leaves 118..134, 17 leaves)

| ord | key | kind | expression | L_h{f}(s) and region of convergence |
|---:|:---|:---|:---|:---|
| | | | **Generating functions of classical orthogonal polynomials (x real parameter, w = e**(-s*h))** | |
| 118 | `d3abf199` | `Row` | `Legendre P_n(x)` | `h/sqrt(1 - 2*x*w + w**2), Re(s) > 0 for -1 <= x <= 1` |
| 119 | `04e40d60` | `Row` | `Chebyshev T_n(x)` | `h*(1 - x*w)/(1 - 2*x*w + w**2), Re(s) > 0 for \\|x\\| <= 1` |
| 120 | `34323c2d` | `Row` | `Chebyshev U_n(x)` | `h/(1 - 2*x*w + w**2), Re(s) > 0 for \\|x\\| <= 1` |
| 121 | `d85bdf1c` | `Row` | `Laguerre L_n(x)` | `h*exp(-x*w/(1 - w))/(1 - w), Re(s) > 0, x real` |
| 122 | `6e51b150` | `Row` | `H_n(x)/n! (Hermite)` | `h*exp(2*x*w - w**2), all s` |
| 123 | `eb3f772f` | `Row` | `J_n(x), n in Z (two-sided; Jacobi-Anger generating function; J_(-n) = (-1)**n*J_n)` | `L_h^(II){J_n(x)}(s) = h*exp((x/2)*(w - 1/w)), all s (w = e**(-s*h), x complex fixed); entire in w except the essential singularities w = 0 and w = inf` |
| 124 | `c768d44a` | `Row` | `I_n(x), n in Z (modified Bessel, I_(-n) = I_n)` | `L_h^(II){I_n(x)}(s) = h*exp((x/2)*(w + 1/w)), all s` |
| | | | **Number-theoretic and combinatorial sequences** | |
| 125 | `81ecceec` | `Row` | `d(n) = number of divisors of n (n >= 1, d(0) := 0): Lambert series` | `h*sum_(k>=1) w**k/(1 - w**k), Re(s) > 0` |
| 126 | `9b2e1d02` | `Row` | `Lambert series of Euler phi` | `sum_(k>=1) phi(k)*w**k/(1 - w**k) = w/(1 - w)**2, so with the lattice weight h: h*sum_(k>=1) phi(k)*w**k/(1 - w**k) = h*w/(1 - w)**2 = L_h{n}(s)` |
| 127 | `1b23cc0d` | `Row` | `Lambert series of the Moebius function` | `sum_(n>=1) mu(n)*w**n/(1 - w**n) = w, hence h*sum_(n>=1) mu(n)*w**n/(1 - w**n) = h*e**(-s*h) = L_h{delta[n-1]}(s), Re(s) > 0` |
| 128 | `eb2edc8a` | `Row` | `partition numbers p(n) (1, 1, 2, 3, 5, 7, 11, ...)` | `h*prod_(k>=1) 1/(1 - w**k), Re(s) > 0 (Euler)` |
| 129 | `993ddad8` | `Row` | `partitions of n into parts of size at most m (m = 4 shown)` | `h*prod_(k=1..m) 1/(1 - w**k), Re(s) > 0; quasi-polynomial in n of degree m - 1` |
| 130 | `7fe0ccd2` | `Row` | `Bernoulli numbers B_n/n!` | `h*w/(e**w - 1) with w = e**(-s*h), convergent for \\|w\\| < 2*pi (B_1 = -1/2), i.e. Re(s) > -ln(2*pi)/h` |
| 131 | `0f906ed2` | `Row` | `Poisson probabilities lambda**n*e**(-lambda)/n! (as a sequence in n with step h)` | `h*exp(lambda*(w - 1)), all s` |
| 132 | `390398b0` | `Row` | `geometric probabilities (1 - p)*p**n (0 < p < 1; here p = 0.35)` | `h*(1 - p)/(1 - p*w), Re(s) > ln(p)/h` |
| 133 | `bf28c15b` | `Row` | `negative binomial binom(n + r - 1, n)*p**r*q**n (r = 3, p = 0.4, q = 0.6)` | `h*(p/(1 - q*w))**r, Re(s) > ln(q)/h` |
| 134 | `8054945d` | `Row` | `binomial probabilities binom(N0, n)*p**n*q**(N0 - n) (N0 = 9, p = 0.3)` | `h*(q + p*w)**N0, all s` |


### Part P03 — PAIRS OF THE DELTA AND NABLA LAPLACE TRANSFORMS ON hZ AND OF THE q-LATTICE  (leaves 135..179)


#### P03.C01 Delta Laplace transform on hZ: the time-scale table (z = 1 + s*h, t = n*h, e_lambda(t,0) = (1 + h*lambda)**n)  (leaves 135..162, 28 leaves)

| ord | key | kind | expression | L_Delta{f}(s) = h*sum f(n*h)*(1 + s*h)**(-(n+1)) and region of convergence |
|---:|:---|:---|:---|:---|
| | | | **Constants, Hilger delta and delta-exponentials** | |
| 135 | `e2210143` | `Row` | `1 (constant)` | `1/s, \\|1 + s*h\\| > 1 (the disc of the complement of the circle centred at -1/h of radius 1/h)` |
| 136 | `2198cf58` | `Row` | `Hilger delta delta_0^H (value 1/h at t = 0, else 0)` | `1/(1 + s*h), s != -1/h; tends to 1 as h -> 0` |
| 137 | `6b600a7b` | `Row` | `Kronecker delta f(0) = 1, f(n*h) = 0 for n >= 1` | `h/(1 + s*h), s != -1/h` |
| 138 | `3650f77a` | `Row` | `delta[n - m] (1 at t = m*h, m >= 0; here m = 3)` | `h/(1 + s*h)**(m+1), s != -1/h` |
| 139 | `e170547a` | `Row` | `e_lambda(t, 0) = (1 + h*lambda)**(t/h)` | `1/(s - lambda), \\|1 + s*h\\| > \\|1 + h*lambda\\|` |
| 140 | `edfe7c62` | `Row` | `e_lambda(sigma(t), 0) = (1 + h*lambda)*e_lambda(t, 0)` | `(1 + h*lambda)/(s - lambda)` |
| 141 | `c051a6d0` | `Row` | `a**n (a complex, a != 1 + h*s)` | `h/(1 + s*h - a), \\|1 + s*h\\| > \\|a\\|` |
| 142 | `9c44c196` | `Row` | `e_(ominus lambda)(t, 0) = (1 + h*lambda)**(-n)` | `(1 + h*lambda)/(s*(1 + h*lambda) + lambda), \\|1 + s*h\\| > 1/\\|1 + h*lambda\\|` |
| | | | **Falling factorial monomials, ramps and Stirling expansions** | |
| 143 | `f10c3da3` | `Row` | `t` | `1/s**2, \\|1 + s*h\\| > 1 (identical to the continuous table)` |
| 144 | `764ad2f3` | `Row` | `t**2` | `(2 + h*s)/s**3, \\|1 + s*h\\| > 1; tends to 2/s**3 as h -> 0` |
| 145 | `754ad160` | `Row` | `t**3` | `(6 + 6*h*s + h**2*s**2)/s**4, \\|1 + s*h\\| > 1` |
| 146 | `d60c3b90` | `Row` | `t^(falling k, step h) = t*(t - h)*...*(t - (k-1)*h) (k >= 0)` | `k!/s**(k+1), \\|1 + s*h\\| > 1; the same as the table of t**k in the continuous case (checked k = 0..7)` |
| 147 | `319f5c70` | `Row` | `generalised monomial h_k(t, 0) = h**k*binom(t/h, k) = t^(falling k)/k! (k >= 0; h_(k+1)^Delta = h_k)` | `1/s**(k+1), \\|1 + s*h\\| > 1 (checked k = 0..7)` |
| 148 | `ba8bea57` | `Row` | `t**k = sum_j S(k,j)*h**(k-j)*t^(falling j) (k >= 1)` | `L_Delta{t**k}(s) = sum_(j=1..k) S(k,j)*h**(k-j)*j!/s**(j+1), \\|1 + s*h\\| > 1 (S Stirling numbers of the second kind; checked k = 1..7)` |
| 149 | `077f632b` | `Row` | `t*e_lambda(t, 0)` | `(1 + h*lambda)/(s - lambda)**2, \\|1 + s*h\\| > \\|1 + h*lambda\\|` |
| 150 | `ae879ef3` | `Row` | `h_k(t,0)*e_lambda(t,0)/(1 + h*lambda)**k = h**k*binom(n, k)*(1 + h*lambda)**(n - k) (k >= 0)` | `1/(s - lambda)**(k+1), \\|1 + s*h\\| > \\|1 + h*lambda\\|; for k = 0 equals the exponential entry` |
| | | | **Time-scale trigonometric and hyperbolic functions on hZ** | |
| 151 | `979bc37d` | `Row` | `cos_lambda(t) = (e_(i*lambda) + e_(-i*lambda))/2 = Re[(1 + i*h*lambda)**n] for real lambda` | `s/(s**2 + lambda**2), \\|1 + s*h\\| > sqrt(1 + h**2*lambda**2)` |
| 152 | `f9e31ccd` | `Row` | `sin_lambda(t) = (e_(i*lambda) - e_(-i*lambda))/(2*i)` | `lambda/(s**2 + lambda**2), \\|1 + s*h\\| > sqrt(1 + h**2*lambda**2)` |
| 153 | `35c19061` | `Row` | `cosh_lambda(t) = (e_lambda + e_(-lambda))/2 (lambda real)` | `s/(s**2 - lambda**2), \\|1 + s*h\\| > 1 + h*\\|lambda\\|` |
| 154 | `618f19bc` | `Row` | `sinh_lambda(t) = (e_lambda - e_(-lambda))/2` | `lambda/(s**2 - lambda**2), \\|1 + s*h\\| > 1 + h*\\|lambda\\|` |
| 155 | `d3ce1b65` | `Row` | `e_alpha(t,0)*cos_beta-type damped oscillation: (1 + h*alpha)**n*cos(n*phi)` | `h*(z - a*cos(phi))/(z**2 - 2*a*z*cos(phi) + a**2) with z = 1 + s*h, a = 1 + h*alpha` |
| | | | **Sequences in n on the lattice (x[n] = f(n*h), z = 1 + s*h)** | |
| 156 | `281c4efb` | `Row` | `cos(theta*n)` | `h*(z - cos(theta))/(z**2 - 2*z*cos(theta) + 1)` |
| 157 | `7bbe6d3c` | `Row` | `sin(theta*n)` | `h*sin(theta)/(z**2 - 2*z*cos(theta) + 1)` |
| 158 | `eb0c3431` | `Row` | `n` | `h/(z - 1)**2 = 1/(h*s**2)` |
| 159 | `47fc53f2` | `Row` | `(-1)**n` | `h/(z + 1) = h/(2 + s*h), \\|1 + s*h\\| > 1` |
| 160 | `7feae30a` | `Row` | `Fibonacci F_n` | `h/(z**2 - z - 1), \\|z\\| > phi` |
| 161 | `c75de1a6` | `Row` | `binom(N0, n) (N0 = 5)` | `h*(1 + 1/z)**N0/z = h*(z + 1)**N0/z**(N0+1)` |
| 162 | `6944ee41` | `Row` | `periodic x[n + N0] = x[n] (N0 = 3, one period 1, -2, 0.5)` | `h*sum_(m=0..N0-1) x[m]*z**(N0-m)/(z*(z**N0 - 1)), \\|z\\| > 1` |


#### P03.C02 Nabla Laplace transform on hZ: pairs (x = 1 - s*h, t = n*h, nabla exponential (1 - h*lambda)**(-n))  (leaves 163..174, 12 leaves)

| ord | key | kind | expression | N_h{f}(s) = h*sum_(n>=1) f(n*h)*(1 - s*h)**(n-1) and region of convergence |
|---:|:---|:---|:---|:---|
| | | | **Exponentials, constants and rising factorial monomials** | |
| 163 | `e2210143` | `Row` | `1 (constant)` | `1/s, \\|1 - s*h\\| < 1` |
| 164 | `718e737b` | `Row` | `delta[n - m] (1 at t = m*h, m >= 1; here m = 3)` | `h*(1 - s*h)**(m-1), all s` |
| 165 | `48e388fb` | `Row` | `delta[n] (the sample at t = 0)` | `0 (the nabla transform does not see f(0))` |
| 166 | `aee3f0ea` | `Row` | `nabla exponential e^_lambda(t, 0) = (1 - h*lambda)**(-t/h)` | `1/(s - lambda), \\|1 - s*h\\| < \\|1 - h*lambda\\|` |
| 167 | `c0c1964c` | `Row` | `a**n (complex a)` | `h*a/(1 - a*(1 - s*h)), \\|a*(1 - s*h)\\| < 1` |
| 168 | `f10c3da3` | `Row` | `t` | `1/s**2, \\|1 - s*h\\| < 1` |
| 169 | `764ad2f3` | `Row` | `t**2` | `(2 - h*s)/s**3, \\|1 - s*h\\| < 1` |
| 170 | `23c49b47` | `Row` | `t^(rising k, step h) = t*(t + h)*...*(t + (k-1)*h) (k >= 0)` | `k!/s**(k+1), \\|1 - s*h\\| < 1 (nabla Taylor monomial; the table of t**k is again the continuous one; checked k = 0..7)` |
| 171 | `cd402a8f` | `Row` | `nabla monomial h^_k(t, 0) = h**k*binom(t/h + k - 1, k) = t^(rising k)/k! (k >= 0)` | `1/s**(k+1), \\|1 - s*h\\| < 1 (checked k = 0..7)` |
| | | | **Trigonometric and hyperbolic functions (nabla exponentials)** | |
| 172 | `2e5dabd6` | `Row` | `cos^_lambda(t) = (e^_(i*lambda) + e^_(-i*lambda))/2` | `s/(s**2 + lambda**2), \\|1 - s*h\\| < sqrt(1 + h**2*lambda**2)` |
| 173 | `11b96c6d` | `Row` | `sin^_lambda(t) = (e^_(i*lambda) - e^_(-i*lambda))/(2*i)` | `lambda/(s**2 + lambda**2)` |
| 174 | `a044074a` | `Row` | `cosh^_lambda(t) = (e^_lambda + e^_(-lambda))/2 (\\|lambda\\|*h < 1)` | `s/(s**2 - lambda**2)` |


#### P03.C03 q-lattice and arbitrary discrete time scales (generic Laplace transform with e_(ominus z)(sigma(t), t0))  (leaves 175..179, 5 leaves)

| ord | key | kind | expression | L{f}(z) = sum_k mu_k*f(t_k)*prod_(j<=k) 1/(1 + mu_j*z) and region of convergence |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 175 | `8e654517` | `Row` | `generalised monomial h_k(t, t0) on any discrete time scale (h_0 = 1, h_(k+1)(t, t0) = integral_(t0)^t h_k(tau, t0) Delta tau; here random graininess in [0.4, 1.6])` | `L{h_k(., t0)}(z) = 1/z**(k+1) for z with sum of the products decaying (checked k = 0..4 on a random time scale)` |
| 176 | `4dc2533c` | `Row` | `generalised monomial h_k(t, 1) on the q-lattice q**N0 (q = 2: h_1 = t - 1, h_2 = (t - 1)*(t - q)/(1 + q))` | `L{h_k(., 1)}(z) = 1/z**(k+1), z outside the set where some 1 + (q - 1)*q**j*z = 0 (checked k = 0..4, q = 2)` |
| 177 | `37804178` | `Row` | `q-exponential e_lambda(t, 1) = prod_(j<k) (1 + (q - 1)*q**j*lambda) at t = q**k (q > 1)` | `L{e_lambda(., 1)}(z) = 1/(z - lambda), same as on R; checked for q = 2, lambda = 0.5, z = 3 + i` |
| 178 | `c85f645a` | `Row` | `f(t) = t on the q-lattice (q > 1, t0 = 1)` | `L{t}(z) = 1/z + 1/z**2 because t = h_1(t, 1) + 1; contrast L{t} = 1/z**2 on 0-based scales` |
| 179 | `ae2a9afe` | `Row` | `uniform scale as a special case of the generic formula` | `with mu_j = h: L{1}(z) = h*sum_(k>=0) (1 + h*z)**(-(k+1)) = 1/z, the delta table of this chapter` |


### Part P04 — REGIONS OF CONVERGENCE, STRIPS, POLES AND ALIASING  (leaves 180..210)


#### P04.C01 Convergence abscissae and regions of convergence of the lattice transforms  (leaves 180..194, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 180 | `f1d24591` | `Rule` | `Abscissa of absolute convergence` | `sigma_a = (1/h)*limsup_(n->inf) (1/n)*ln\\|f(n*h)\\| in [-inf, +inf]; L_h{f}(s) converges absolutely for Re(s) > sigma_a and diverges for Re(s) < sigma_a (Cauchy-Hadamard in w = e**(-s*h), radius of convergence R = e**(sigma_a*h) in z)` |
| 181 | `79c2dc35` | `Rule` | `Conditional and absolute abscissae coincide` | `for the lattice transform (a power series in w = e**(-s*h)) the abscissa of conditional convergence equals sigma_a, since a power series converges absolutely inside its disc of convergence and diverges outside; only boundary points Re(s) = sigma_a can differ` |
| 182 | `d31dfff0` | `Rule` | `Truncation error bound` | `if \\|f(n*h)\\| <= M*rho**n for n >= 0 and rho*e**(-Re(s)*h) < 1, then \\|L_h{f}(s) - h*sum_(n=0..N) f(n*h)*e**(-s*n*h)\\| <= h*M*q**(N+1)/(1 - q) with q = rho*e**(-Re(s)*h)` |
| 183 | `46b9924b` | `Rule` | `Right half-plane form of the region: the region Re(s) > sigma_a is invariant under s` | `s + 2*pi*i/h, so it is the full preimage of the exterior \|z\| > e**(sigma_a*h); the primary strip is needed only to make the map s -> z injective for inversion` |
| 184 | `c4af6b97` | `Rule` | `Entire lattice transforms` | `if limsup \\|f(n*h)\\|**(1/n) = 0 (e.g. a**n/n!, finitely supported sequences) then sigma_a = -inf and L_h{f} is entire in s (periodic with period 2*pi*i/h)` |
| 185 | `a52a6df3` | `Rule` | `Divergent transform` | `if limsup \\|f(n*h)\\|**(1/n) = inf (e.g. n!) then L_h{f}(s) converges for no s; only a formal power series in w exists` |
| 186 | `01b08f4b` | `Rule` | `Boundary behaviour 1/(n+1)` | `x_n = 1/(n + 1): sigma_a = 0; on the line Re(s) = 0 the series converges conditionally at every s not in 2*pi*i*Z/h and diverges at s in 2*pi*i*Z/h (harmonic series); closed form -h*ln(1 - w)/w` |
| 187 | `73e07bcb` | `Rule` | `Boundary behaviour 1/(n+1)**2` | `x_n = 1/(n+1)**2: absolutely convergent on the whole closed half-plane Re(s) >= 0; value h*Li_2(w)/w, continuous up to the boundary line` |
| 188 | `5067eafc` | `Rule` | `Boundary behaviour of u[n] and (-1)**n` | `x_n = 1: poles at s = 2*pi*i*k/h on Re(s) = 0, series diverges on the whole line (terms do not tend to 0); (-1)**n: pole at s = i*pi*(2k+1)/h; neither has a point of convergence on Re(s) = 0` |
| 189 | `e5e05e41` | `Rule` | `Two-sided region` | `L_h^(II){f}(s) converges absolutely in the strip sigma_1 < Re(s) < sigma_2 with sigma_1 = (1/h)*limsup_(n->+inf) (1/n)*ln\\|f(n*h)\\| and sigma_2 = -(1/h)*limsup_(n->+inf) (1/n)*ln\\|f(-n*h)\\|; the strip is empty when sigma_1 >= sigma_2 and then the two-sided transform does not exist for any s` |
| 190 | `76517b5a` | `Rule` | `Two-sided exponential a**abs(n)` | `L_h^(II){a**abs(n)}(s) = h*(1 - a**2)/((1 - a*w)*(1 - a/w)) = h*(1 - a**2)/(1 - a*(w + 1/w) + a**2), strip -ln(1/a)/h < Re(s) < ln(1/a)/h (0 < a < 1)` |
| 191 | `e15eeef5` | `Rule` | `Left-sided sequence` | `f(n*h) = -a**n for n <= -1, 0 otherwise: L_h^(II){f}(s) = h/(1 - a*w) = h*z/(z - a), the same expression as for the right-sided a**n u[n] but with ROC Re(s) < ln(\\|a\\|)/h; the ROC, not the formula, selects the sequence` |
| 192 | `26e533cb` | `Rule` | `Uniqueness theorem` | `if two sequences have lattice transforms agreeing on an open set inside a common ROC then the sequences coincide; the coefficients are x_n = (1/n!)*d**n/dw**n (L_h{f}/h) at w = 0` |
| 193 | `a6a69bdc` | `Rule` | `Behaviour at Re(s) -> +inf: uniformly in Im(s): L_h{f}(s)` | `h*f(0) as Re(s) -> +inf, and L_h{f}(s) - h*f(0) ~ h*f(h)*e**(-s*h); this gives the initial value x_0 and the first sample` |
| 194 | `7e768989` | `Rule` | `Sup-norm bound inside the ROC` | `\\|L_h{f}(s)\\| <= h*M/(1 - rho*e**(-Re(s)*h)) when \\|f(n*h)\\| <= M*rho**n and Re(s) > ln(rho)/h; so L_h{f} is bounded on every half-plane Re(s) >= sigma_a + eps` |


#### P04.C02 Poles on the lattice, residues and the periodic pole pattern  (leaves 195..210, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 195 | `b38d8fc4` | `Rule` | `Pole lattice of a geometric term` | `F(s) = h/(1 - a*e**(-s*h)) has simple poles exactly at s_k = (Log(a) + 2*pi*i*k)/h, k integer, every residue equal to 1 (independent of h and a), pole spacing 2*pi/h along the imaginary direction` |
| 196 | `3e5a1420` | `Rule` | `Double pole of n*a**n` | `L_h{n*a**n}(s) = h*a*w/(1 - a*w)**2 has double poles at s_k = (Log(a) + 2*pi*i*k)/h with leading coefficient 1/h in 1/(s - s_k)**2 (leading singular part 1/(h*(s - s_k)**2))` |
| 197 | `a080bcea` | `Rule` | `Pole map between planes` | `a pole of X(z) at z = p != 0 corresponds to the infinite set s_k = (Log(p) + 2*pi*i*k)/h of poles of L_h{f}; a pole at z = 0 or a zero of X at z = inf has no s-plane image (finite sequences give entire F)` |
| 198 | `736ede3b` | `Rule` | `Zeros are periodic as well` | `every zero of X(z) at z = c != 0 produces zeros s = (Log(c) + 2*pi*i*k)/h of L_h{f}; the number of zeros and poles per primary strip equals the number in the z-plane (counting multiplicity)` |
| 199 | `0a91cd72` | `Rule` | `Primary strip pole count` | `a proper rational X with N distinct nonzero poles gives exactly N poles of L_h{f} in the strip -pi/h < Im(s) <= pi/h; the stable condition Re(s_k) < 0 is equivalent to \\|p_k\\| < 1` |
| 200 | `df157ce8` | `Rule` | `Stability in the sum-form s-plane` | `a causal sequence with rational transform is bounded (resp. summable) iff all poles s_k of L_h{f} satisfy Re(s_k) <= 0 with simple poles on the axis (resp. Re(s_k) < 0): the same left half-plane test as in continuous time but applied to the lattice poles s_k = Log(p_k)/h (principal values suffice)` |
| 201 | `62a2b941` | `Rule` | `Mapping of a pole pair` | `p = r*e**(+-i*theta) maps to s = (ln(r) +- i*theta)/h + 2*pi*i*k/h: damping alpha = -ln(r)/h, frequency Omega = theta/h (mod 2*pi/h); the damping ratio is zeta = -ln(r)/sqrt(ln(r)**2 + theta**2)` |
| 202 | `8c79fa16` | `Rule` | `Delta-plane stability region: e_lambda(t, 0) = (1 + h*lambda)**n` | `0 iff \\|1 + h*lambda\\| < 1: the open disc of radius 1/h centred at -1/h (Hilger stability region S_h); bounded iff the closed disc with simple boundary points; as h -> 0 the disc tends to the left half-plane Re(lambda) < 0` |
| 203 | `26ff5282` | `Rule` | `Nabla-plane stability region: e^_lambda(t, 0) = (1 - h*lambda)**(-n)` | `0 iff \\|1 - h*lambda\\| > 1: the exterior of the disc of radius 1/h centred at +1/h; as h -> 0 it tends to the left half-plane` |
| 204 | `4a61a3a8` | `Rule` | `Hilger real and imaginary parts` | `for z with 1 + h*z != 0: Re_h(z) = (\\|1 + h*z\\| - 1)/h and Im_h(z) = Arg(1 + h*z)/h (principal argument, \\|Im_h\\| <= pi/h); e_z(t,0) = (\\|1 + h*z\\|**n)*exp(i*n*h*Im_h(z)), so decay is governed by Re_h(z) < 0 and oscillation frequency by Im_h(z)` |
| 205 | `a817a205` | `Rule` | `Hilger circle: the set {z : 1 + h*z has modulus 1} = {z : \\|1 + h*z\\| = 1} is the circle through 0 of radius 1/h centred at -1/h (the Hilger imaginary circle); it replaces the imaginary axis of the s-plane for the delta transform and is the image of the unit circle under z` | `(z - 1)/h` |
| 206 | `eae0144e` | `Rule` | `Regions of convergence of the delta transform` | `L_Delta{f}(s) converges for \\|1 + s*h\\| > R where R = limsup \\|f(n*h)\\|**(1/n): the exterior of the disc with centre -1/h and radius R/h; for R <= 1 it contains the closed right half-plane Re(s) >= 0 except possibly boundary points of the Hilger circle` |
| 207 | `dec901f2` | `Rule` | `Regions of convergence of the nabla transform` | `N_h{f}(s) converges for \\|1 - s*h\\| < 1/R where R = limsup \\|f(n*h)\\|**(1/n): the open disc with centre 1/h and radius 1/(R*h); for R < 1 this disc contains the origin (for R < 1, \\|1 - 0\\| = 1 < 1/R)` |
| 208 | `1b5688a8` | `Rule` | `Limit h -> 0 of the regions: the delta ROC for R = 1 is the exterior of the disc of radius 1/h centred at -1/h and the nabla ROC for R = 1 is the interior of the disc of radius 1/h centred at +1/h; both families of discs exhaust the open half-planes Re(s) > 0 (delta) and Re(s) > 0 (nabla, disc centre moving to +inf) as h` | `0, recovering the abscissa condition Re(s) > sigma_a of the continuous transform` |
| 209 | `51dd826c` | `Rule` | `Aliasing statement for poles` | `two poles of a lattice transform at s_1 and s_2 = s_1 + 2*pi*i*m/h are the same z-pole and cannot be distinguished from sampled data; a continuous-time pair at s = +-i*Omega with Omega > pi/h folds to the frequency Omega - 2*pi*round(Omega*h/(2*pi))/h in the primary strip` |
| 210 | `63afae7f` | `Rule` | `Alias frequency formula` | `samples of cos(Omega*t) at t = n*h equal samples of cos(Omega_a*t) with Omega_a = Omega - (2*pi/h)*round(Omega*h/(2*pi)), \\|Omega_a\\| <= pi/h (checked h = 0.5, Omega = 7.3)` |


### Part P05 — PROPERTIES AND THEOREMS OF THE LATTICE LAPLACE TRANSFORMS  (leaves 211..267)


#### P05.C01 Sum-form transform L_h: algebraic properties (F = L_h{f}, G = L_h{g}, z = e**(s*h), w = 1/z)  (leaves 211..247, 37 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 211 | `b110859c` | `Rule` | `Linearity` | `L_h{a*f + b*g}(s) = a*F(s) + b*G(s) on the intersection of the regions of convergence` |
| 212 | `5b9fa521` | `Rule` | `Delay (causal shift by k samples)` | `L_h{f(t - k*h)*u(t - k*h)}(s) = e**(-k*s*h)*F(s), k >= 0 integer; the region of convergence is unchanged` |
| 213 | `6af52a0a` | `Rule` | `Advance (shift to the left) with initial terms` | `L_h{f(t + k*h)}(s) = e**(k*s*h)*(F(s) - h*sum_(m=0..k-1) f(m*h)*e**(-m*s*h)), k >= 0 integer: the lost samples enter as a correction` |
| 214 | `01f24c13` | `Rule` | `Two-sided shift` | `L_h^(II){f(t - k*h)}(s) = e**(-k*s*h)*F^(II)(s) for every integer k (no correction terms; the strip is unchanged)` |
| 215 | `d3679c88` | `Rule` | `Frequency shift (damping)` | `L_h{e**(-alpha*t)*f(t)}(s) = F(s + alpha), alpha complex, region Re(s) > sigma_a - Re(alpha)` |
| 216 | `d1e473f8` | `Rule` | `Geometric modulation` | `L_h{a**n*f(n*h)}(s) = F(s - Log(a)/h) = h*X(z/a), a != 0, region Re(s) > sigma_a + ln(\\|a\\|)/h` |
| 217 | `da9cc688` | `Rule` | `Alternating modulation` | `L_h{(-1)**n*f(n*h)}(s) = F(s + i*pi/h) = F(s - i*pi/h) (shift by half a period of the strip), region unchanged` |
| 218 | `3a4a1278` | `Rule` | `Modulation by e**(i*Omega*t)` | `L_h{e**(i*Omega*t)*f(t)}(s) = F(s - i*Omega); if Omega*h = 2*pi*k the modulation is invisible on the lattice and the transform is unchanged` |
| 219 | `f3f8fc6d` | `Rule` | `Aliasing invariance of the modulation` | `for Omega = 2*pi*k/h (k integer) e**(i*Omega*n*h) = 1, so L_h{e**(i*Omega*t)*f(t)} = L_h{f}` |
| 220 | `b3a4e196` | `Rule` | `Complex conjugation` | `L_h{conj(f)}(s) = conj(F(conj(s))); for real f: F(conj(s)) = conj(F(s)), so zeros and poles are symmetric about the real axis` |
| 221 | `5149d2ee` | `Rule` | `Multiplication by t` | `L_h{t*f(t)}(s) = -dF/ds (equivalently L_h{n*f} = -(1/h)*dF/ds, z-domain: -z*dX/dz)` |
| 222 | `2d585020` | `Rule` | `Multiplication by t**2` | `L_h{t**2*f(t)}(s) = d**2F/ds**2; in general L_h{t**k*f(t)}(s) = (-1)**k*F^(k)(s)` |
| 223 | `3749aa00` | `Rule` | `Multiplication by n` | `L_h{n*f(n*h)}(s) = -(1/h)*dF/ds = w*d(F)/dw (since n*w**n = w*d(w**n)/dw, w = e**(-s*h))` |
| 224 | `0498d70c` | `Rule` | `Forward difference k-th order with initial terms` | `L_h{Delta_h**k f}(s) = ((e**(s*h) - 1)/h)**k*F(s) - e**(s*h)*sum_(j=0..k-1) ((e**(s*h) - 1)/h)**(k-1-j)*(Delta_h**j f)(0), (Delta_h f)(t) = (f(t+h) - f(t))/h; checked k = 1..4` |
| 225 | `50b8e99f` | `Rule` | `Backward difference` | `L_h{nabla_h f}(s) = ((1 - e**(-s*h))/h)*F(s) for causal f (f(-h) = 0, so the sample f(0)/h at t = 0 is included), nabla_h f(t) = (f(t) - f(t-h))/h; k-th order: ((1 - e**(-s*h))/h)**k*F(s)` |
| 226 | `0cfed483` | `Rule` | `Backward difference of order k` | `L_h{nabla_h**k f}(s) = ((1 - e**(-s*h))/h)**k*F(s) for causal f; checked k = 3` |
| 227 | `a4d095fb` | `Rule` | `Accumulation (running sum)` | `L_h{y} = F(s)/(1 - e**(-s*h)) for y(n*h) = sum_(m=0..n) f(m*h), Re(s) > max(0, sigma_a)` |
| 228 | `1ed39be4` | `Rule` | `Delta integral (left Riemann sum): L_h{g}(s) = (h/(e**(s*h) - 1))*F(s) for g(n*h) = h*sum_(m=0..n-1) f(m*h) = integral_0^t f Delta tau; the factor h/(e**(s*h) - 1)` | `1/s as h -> 0` |
| 229 | `4e204175` | `Rule` | `Nabla integral (right Riemann sum): L_h{g}(s) = (h/(1 - e**(-s*h)))*F(s) for g(n*h) = h*sum_(m=0..n) f(m*h); h/(1 - e**(-s*h))` | `1/s as h -> 0` |
| 230 | `0c21b374` | `Rule` | `Weighted lattice convolution` | `(f * g)(n*h) = h*sum_(m=0..n) f(m*h)*g((n-m)*h) gives L_h{f*g}(s) = F(s)*G(s) exactly (the weight h makes the product rule exact); without the weight L_h{sum_m f(m*h)*g((n-m)*h)} = F(s)*G(s)/h` |
| 231 | `a0cf75c7` | `Rule` | `Convolution theorem for the two-sided transform` | `L_h^(II){f * g} = F^(II)*G^(II) on the intersection of the strips; the bilateral convolution h*sum_(m in Z) f(m*h)*g((n-m)*h) is the lattice analogue of integral f(tau)*g(t - tau) dtau` |
| 232 | `eada5f18` | `Rule` | `Product of sequences (complex convolution)` | `L_h{f*g}(s) = (1/(2*pi*i))*integral_(c - i*pi/h)^(c + i*pi/h) F(sigma)*G(s - sigma) d sigma for the pointwise product f(n*h)*g(n*h), with c in the ROC of F and Re(s) - c in the ROC of G; the integral runs over exactly one period` |
| 233 | `71910d6b` | `Rule` | `Parseval relation` | `h*sum_(n>=0) f(n*h)*conj(g(n*h)) = (1/(2*pi))*integral_(-pi/h)^(pi/h) F(i*Omega)*conj(G(i*Omega)) d Omega, valid when sigma_a < 0 for both f and g (iR inside the ROC); the h**2 of the two transforms cancels against 1/h**2 and the h of the sum` |
| 234 | `b7103b57` | `Rule` | `Energy form` | `h*sum_(n>=0) \\|f(n*h)\\|**2 = (1/(2*pi))*integral_(-pi/h)^(pi/h) \\|F(i*Omega)\\|**2 d Omega (special case g = f of the Parseval relation), the lattice analogue of Plancherel with the band limited to \\|Omega\\| <= pi/h` |
| 235 | `570373f0` | `Rule` | `Initial value theorem` | `f(0) = lim_(Re(s)->+inf) F(s)/h; f(h) = lim e**(s*h)*(F(s)/h - f(0)); valid for any transform in its ROC (no extra conditions)` |
| 236 | `a61ee521` | `Rule` | `Final value theorem: lim_(n->inf) f(n*h) = lim_(s->0) (1 - e**(-s*h))*F(s)/h = lim_(s->0) s*F(s) (s` | `0 from the right), valid if (1 - e**(-s*h))*F(s) is analytic for Re(s) > -eps (all poles of F except the pole at s = 0 lie in Re(s) < 0)` |
| 237 | `a8a3b105` | `Rule` | `Final value theorem failure: f(n*h) = (-1)**n has (1 - e**(-s*h))*F(s)/h = (1 - w)/(1 + w)` | `0 as s -> 0 although f has no limit (pole at s = i*pi/h on the axis); the theorem needs no pole on the axis other than s = 0` |
| 238 | `6fdc5313` | `Rule` | `Mean value and moments` | `F(0) = h*sum f(n*h) (if sigma_a < 0), -F'(0) = h*sum t_n*f(n*h) (first moment), and F^(k)(0) = (-1)**k*h*sum t_n**k*f(n*h); moments of a lattice distribution are derivatives of F at s = 0` |
| 239 | `0ead4b96` | `Rule` | `Periodic sequences` | `if f(t + N0*h) = f(t) for t in h*N0 then F(s) = (h*sum_(m=0..N0-1) f(m*h)*e**(-m*s*h))/(1 - e**(-N0*s*h)), Re(s) > 0 (period transform over one period times the factor 1/(1 - e**(-s*P)), P = N0*h)` |
| 240 | `d5ad94af` | `Rule` | `Downsampling by an integer M (aliasing sum)` | `for g(n) = f(n*M*h) on the coarser lattice of step M*h: L_(M*h){g}(s) = sum_(m=0..M-1) F(s + 2*pi*i*m/(M*h)); the M aliased copies replace the Z-transform sum (1/M)*sum X(z**(1/M)*e**(2*pi*i*m/M))` |
| 241 | `dcc8713d` | `Rule` | `Upsampling by an integer L` | `inserting L - 1 zeros between samples (new lattice step h/L): L_(h/L){f_up}(s) = F(s)/L, the same periodic function as F with period 2*pi*i/h in s (images repeat L times inside the new primary strip of height 2*pi*L/h)` |
| 242 | `567ae39e` | `Rule` | `Time reversal` | `L_h^(II){f(-t)}(s) = F^(II)(-s), strip -sigma_2 < Re(s) < -sigma_1; the causal pair f(t)u(t) <-> f(-t)u(-t) maps a right half-plane to a left half-plane` |
| 243 | `2168e3b5` | `Rule` | `Parameter differentiation` | `d/dp L_h{f(.; p)}(s) = L_h{d f(.; p)/dp}(s) for a parameter p when the termwise differentiated series converges uniformly (e.g. a**n: d/da gives n*a**(n-1))` |
| 244 | `cd4d434a` | `Rule` | `Real sequences symmetry of F on the strip` | `F(conj(s)) = conj(F(s)); also F(s + i*pi/h) is real for real s when f is real, and F(i*pi/h + Re(s)) = h*sum (-1)**n f(n*h) e**(-Re(s)*n*h)` |
| 245 | `b056bb8b` | `Rule` | `Even and odd two-sided sequences` | `f(-n*h) = f(n*h) implies F^(II)(-s) = F^(II)(s); f(-n*h) = -f(n*h) implies F^(II)(-s) = -F^(II)(s)` |
| 246 | `ea8ec1ca` | `Rule` | `Differentiation in s of the closed form (poles)` | `if F(s) = h/(1 - a*w) then -dF/ds = h**2*a*w/(1 - a*w)**2 = L_h{t*a**n}(s): the pair table is closed under differentiation (derivative of a pole of order m gives order m+1)` |
| 247 | `e473206f` | `Rule` | `Integration in s` | `L_h{f(t)/t}(s) = integral_s^(+inf) F(sigma) d sigma for t > 0 samples with f(0) = 0 along a path inside the ROC, because t*(f/t) = f; the lattice analogue of the continuous rule` |


#### P05.C02 Delta transform on hZ: operational rules (F = L_Delta{f}, z = 1 + s*h)  (leaves 248..259, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 248 | `954dbc32` | `Rule` | `Delta derivative rule` | `L_Delta{f^Delta}(s) = s*F(s) - f(0), f^Delta(t) = (f(t + h) - f(t))/h` |
| 249 | `7022ae26` | `Rule` | `Higher delta derivatives` | `L_Delta{f^(Delta**k)}(s) = s**k*F(s) - sum_(j=0..k-1) s**(k-1-j)*f^(Delta**j)(0), exactly the continuous formula (checked k = 1..4)` |
| 250 | `3d422007` | `Rule` | `Delta integral rule` | `L_Delta{integral_0^t f(tau) Delta tau}(s) = F(s)/s with integral_0^(n*h) f Delta tau = h*sum_(m=0..n-1) f(m*h)` |
| 251 | `b8a70565` | `Rule` | `Delta shift (forward jump)` | `L_Delta{f(sigma(t))}(s) = (1 + s*h)*F(s) - h*f(0), consistent with f^sigma = f + h*f^Delta` |
| 252 | `4dfbb1b4` | `Rule` | `Delta delay` | `L_Delta{f(t - k*h)*u(t - k*h)}(s) = (1 + s*h)**(-k)*F(s), k >= 0 integer` |
| 253 | `4b471121` | `Rule` | `Delta convolution` | `(f * g)(t) = integral_0^t f(tau)*g(t - sigma(tau)) Delta tau = h*sum_(m=0..n-1) f(m*h)*g((n-1-m)*h) gives L_Delta{f*g}(s) = F(s)*G(s); the other lattice convolution h*sum_(m=0..n) f(m*h)*g((n-m)*h) has transform (1 + s*h)*F(s)*G(s)` |
| 254 | `b53ab938` | `Rule` | `Delta convolution with the Z-type lattice sum` | `L_Delta{h*sum_(m=0..n) f(m*h)*g((n-m)*h)}(s) = (1 + s*h)*F(s)*G(s)` |
| 255 | `af441677` | `Rule` | `Multiplication by t (delta)` | `L_Delta{t*f(t)}(s) = -(1 + s*h)*dF/ds - h*F(s)` |
| 256 | `cfba1e17` | `Rule` | `Exponential modulation (delta)` | `L_Delta{e_lambda(t, 0)*f(t)}(s) = F(s ominus lambda)/(1 + h*lambda) with s ominus lambda = (s - lambda)/(1 + h*lambda)` |
| 257 | `9e790807` | `Rule` | `Initial value theorem (delta): f(0) = lim_(s->inf) s*F(s) (equivalently (1 + s*h)*F(s)/h` | `f(0))` |
| 258 | `40626b3c` | `Rule` | `Final value theorem for the delta transform` | `lim_(n->inf) f(n*h) = lim_(s->0) s*F(s) provided every pole of F other than s = 0 lies in the open Hilger disc {s : \\|1 + s*h\\| < 1}` |
| 259 | `9e1881ce` | `Rule` | `Delta transform of a product rule` | `L_Delta{f*g pointwise} has no simple product-form operational rule; use z = 1 + s*h and the Z-domain complex convolution (1/(2*pi*i))*oint X(v)*Y(z/v) dv/v` |


#### P05.C03 Nabla transform on hZ: operational rules (N = N_h{f}, x = 1 - s*h)  (leaves 260..267, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 260 | `81dbb446` | `Rule` | `Nabla derivative rule` | `N_h{f^nabla}(s) = s*N_h{f}(s) - f(0), f^nabla(t) = (f(t) - f(t - h))/h (the transform skips f(0), but the derivative rule re-introduces it)` |
| 261 | `6158296a` | `Rule` | `Higher nabla derivatives` | `N_h{f^(nabla**k)}(s) = s**k*N_h{f}(s) - sum_(j=0..k-1) s**(k-1-j)*f^(nabla**j)(0) with f^(nabla**j)(0) = (1/h**j)*sum_(r=0..j) (-1)**r*binom(j,r)*f(-r*h) (values of f at the negative lattice points are used; checked k = 1..3 with f extended analytically)` |
| 262 | `4d920943` | `Rule` | `Nabla integral rule` | `N_h{integral_0^t f(tau) nabla tau}(s) = N_h{f}(s)/s with integral_0^(n*h) f nabla tau = h*sum_(m=1..n) f(m*h)` |
| 263 | `4536b040` | `Rule` | `Nabla delay` | `N_h{f(t - h)}(s) = (1 - s*h)*N_h{f}(s) + h*f(0)` |
| 264 | `3950fcd5` | `Rule` | `Nabla advance` | `N_h{f(t + h)}(s) = (N_h{f}(s) - h*f(h))/(1 - s*h)` |
| 265 | `8cc8d276` | `Rule` | `Nabla exponential modulation` | `N_h{e^_lambda(t, 0)*f(t)}(s) = N_h{f}((s - lambda)/(1 - h*lambda))/(1 - h*lambda)` |
| 266 | `8c9473db` | `Rule` | `Nabla convolution theorem` | `for (f * g)(n*h) = h*sum_(m=1..n) f(m*h)*g((n+1-m)*h), n >= 1: N_h{f*g}(s) = N_h{f}(s)*N_h{g}(s) exactly; the variant h*sum_(m=1..n-1) f(m*h)*g((n-m)*h) has transform (1 - s*h)*N_h{f}*N_h{g}` |
| 267 | `9b8eb146` | `Rule` | `Nabla multiplication by t` | `N_h{t*f(t)}(s) = -(1 - s*h)*dN/ds + h*N_h{f}(s)` |


### Part P06 — RELATION TO THE CONTINUOUS LAPLACE TRANSFORM: LIMIT h -> 0, EULER-MACLAURIN, POISSON SUMMATION AND ALIASING  (leaves 268..298)


#### P06.C01 Exact closed forms and Bernoulli expansions for the exponential (beta = s + alpha, Re(beta) > 0)  (leaves 268..272, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 268 | `982519f8` | `Rule` | `Lattice transform of the exponential` | `L_h{e**(-alpha*t)}(s) = h/(1 - e**(-beta*h)) = (h/2)*(1 + coth(beta*h/2)) with beta = s + alpha; compare the continuous value 1/beta` |
| 269 | `0c2becc4` | `Rule` | `Bernoulli expansion` | `h/(1 - e**(-beta*h)) = 1/beta + h/2 + sum_(k>=1) B_(2k)*beta**(2*k-1)*h**(2*k)/(2*k)! = 1/beta + h/2 + beta*h**2/12 - beta**3*h**4/720 + beta**5*h**6/30240 - ..., converges for \\|beta*h\\| < 2*pi` |
| 270 | `6761767a` | `Rule` | `Partial fractions of coth` | `(h/2)*coth(beta*h/2) = sum_(k=-inf..inf) 1/(beta + 2*pi*i*k/h) (symmetric summation) = 1/beta + sum_(k>=1) 2*beta/(beta**2 + (2*pi*k/h)**2); hence L_h{e**(-alpha*t)}(s) = sum_k 1/(s + alpha + 2*pi*i*k/h) + h/2` |
| 271 | `b3dd4b9d` | `Rule` | `Aliasing sum for the exponential` | `with F_c(s) = 1/(s + alpha): L_h{f}(s) = sum_(k in Z) F_c(s + 2*pi*i*k/h) + h*f(0+)/2 (symmetric limit in k): every aliased copy of the pole adds a pole of residue 1 at s = -alpha - 2*pi*i*k/h` |
| 272 | `abfc5bae` | `Rule` | `Aliasing sum for t*e**(-alpha*t)` | `L_h{t*e**(-alpha*t)}(s) = h**2*e**(-beta*h)/(1 - e**(-beta*h))**2 = h**2/(4*sinh(beta*h/2)**2) = sum_(k in Z) 1/(beta + 2*pi*i*k/h)**2 (f(0) = 0 so no half-sample term)` |


#### P06.C02 Poisson summation, aliasing and exactness for band-limited signals  (leaves 273..276, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 273 | `9771cc05` | `Rule` | `Poisson summation formula (statement)` | `for g in the Schwartz class (or g in L1 with G in L1 and both of bounded variation and decay O(\\|x\\|**(-1-delta))): h*sum_(n in Z) g(n*h) = sum_(k in Z) G(2*pi*k/h) with G(Omega) = integral g(t)*e**(-i*Omega*t) dt; the sum over the lattice equals the sum of Fourier samples on the dual lattice 2*pi*Z/h` |
| 274 | `f385f2a3` | `Rule` | `Two-sided aliasing identity` | `L_h^(II){f}(s) = sum_(k in Z) F_c^(II)(s + 2*pi*i*k/h) for f continuous with f(t)*e**(-s*t) and its Fourier transform satisfying the Poisson hypotheses; checked for f = e**(-a*\\|t\\|), F_c^(II) = 2*a/(a**2 - s**2), \\|Re(s)\\| < a` |
| 275 | `263dd02a` | `Rule` | `Sampling theorem for the Fourier transform` | `if f has Fourier transform F_c(Omega) = 0 for \\|Omega\\| >= pi/h (band-limited) then h*sum_(n in Z) f(n*h)*e**(-i*Omega*n*h) = F_c(Omega) exactly for \\|Omega\\| < pi/h (no aliasing); checked f = (sin t/t)**2 (F_c = pi*(1 - \\|Omega\\|/2) on \\|Omega\\| <= 2) with h = pi/2` |
| 276 | `e4290885` | `Rule` | `Aliasing error of the lattice transform` | `the error L_h^(II){f}(i*Omega) - F_c(i*Omega) = sum_(k != 0) F_c(i*(Omega + 2*pi*k/h)) is bounded by sum_(k != 0) \\|F_c(i*(Omega + 2*pi*k/h))\\|, which decays like h**p if \\|F_c(i*Omega)\\| = O(\\|Omega\\|**(-p-1)); a function with jump at t = 0 gives p = 0 (rate O(h) after the half-sample correction)` |


#### P06.C03 Euler-Maclaurin expansion of the lattice transform (g(t) = f(t)*e**(-s*t), Re(s) large)  (leaves 277..288, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 277 | `a2280e5d` | `Rule` | `Euler-Maclaurin form: L_h{f}(s) = integral_0^inf f(t)*e**(-s*t) dt + (h/2)*f(0) - sum_(k=1..K) B_(2k)*h**(2*k)/(2*k)!*g^(2k-1)(0) + R_K, with g = f*e**(-s*t), B_2 = 1/6, B_4 = -1/30, B_6 = 1/42; valid for f in C**(2K) with g^(j)(t)` | `0 at infinity and integral \\|g^(2K)\\| < inf` |
| 278 | `038efc2e` | `Rule` | `Euler-Maclaurin remainder bound` | `\\|R_K\\| <= (2*zeta(2K)/(2*pi)**(2K))*h**(2K)*integral_0^inf \\|g^(2K)(t)\\| dt, and the first neglected term is of the same order: the expansion is asymptotic in h, with errors that alternate in sign for completely monotone g` |
| 279 | `f030e3ee` | `Rule` | `Second-order form` | `L_h{f}(s) = F_c(s) + (h/2)*f(0) + (h**2/12)*(s*f(0) - f(0+)') + O(h**4) where f(0+)' = f'(0); the O(h) term is the half-sample f(0)*h/2 and the first genuine discretisation error is (h**2/12)*(s*f(0) - f'(0)) (error ratio 16 per halving checked for e**(-0.2*t)*cos(1.1*t))` |
| 280 | `687965a4` | `Rule` | `Trapezoidal lattice transform` | `T_h{f}(s) = L_h{f}(s) - (h/2)*f(0) = h*(f(0)/2 + sum_(n>=1) f(n*h)*e**(-s*n*h)) has error (h**2/12)*(s*f(0) - f'(0)) + O(h**4) (second order; ratio 4 per halving checked); it equals the trapezoidal rule for the Laplace integral` |
| 281 | `7762e8d3` | `Rule` | `Romberg extrapolation of the lattice transform` | `R_h = (4*T_(h/2) - T_h)/3 removes the h**2 term and is fourth order O(h**4) (ratio 16 per halving checked); further columns remove h**4, h**6, ...; the expansion contains only even powers of h after the half-sample correction` |
| 282 | `ffa43d7f` | `Rule` | `Midpoint lattice transform` | `M_h{f}(s) = h*sum_(n>=0) f((n + 1/2)*h)*e**(-s*(n + 1/2)*h); for f = e**(-alpha*t): h/(2*sinh(beta*h/2)) = 1/beta - beta*h**2/24 + 7*beta**3*h**4/5760 - ..., error -(h**2/24)*(...) half the size and opposite sign of the trapezoidal error (midpoint rule: 2*midpoint + trapezoid = 3 * Simpson)` |
| 283 | `478dc580` | `Rule` | `Lattice transform of t**2` | `L_h{t**2}(s) = 2/s**3 - s*h**4/120 + O(h**6) (no h and h**2 terms because g(0) = g'(0) = 0 for g = t**2*e**(-s*t)); exact value h**3*w*(1 + w)/(1 - w)**3` |
| 284 | `9b1fa0df` | `Rule` | `Lattice transform of t**k and negative zeta values` | `L_h{t**k}(s) = k!/s**(k+1) + h**(k+1)*sum_(j>=0) zeta(-k-j)*(-s*h)**j/j! for integer k >= 1 and \\|s*h\\| < 2*pi, with zeta(-m) = -B_(m+1)/(m+1) (zero for even m >= 2): only every second power of h survives; for k = 0 use L_h{1} = 1/s + h/2 + ... (the n = 0 term adds h to -h/2); checked k = 1..4` |
| 285 | `025a4a09` | `Rule` | `Lattice transform of t**alpha (non-integer alpha > -1)` | `L_h{t**alpha}(s) = Gamma(alpha + 1)/s**(alpha + 1) + h**(alpha + 1)*sum_(j>=0) zeta(-alpha - j)*(-s*h)**j/j! (Lerch/polylogarithm expansion of Li_(-alpha)(e**(-s*h))); the leading error is the non-integer power h**(alpha + 1)*zeta(-alpha): the lattice transform of a non-smooth start converges only like h**(alpha+1) (checked alpha = 0.5, s = 1, h = 0.1)` |
| 286 | `ce5f985f` | `Rule` | `Rate of convergence by smoothness at t = 0` | `if f is smooth on [0, inf) and decays, the leading errors are (h/2)*f(0) (O(h)) then O(h**2) from f'(0) and s*f(0); if f(0) = 0 the rate is O(h**2), if also f'(0) = 0 and s-terms vanish O(h**4); if f(t) ~ t**alpha at 0 the rate is h**(alpha + 1) (see the entry with zeta values); a jump or kink always limits the order` |
| 287 | `39708e0e` | `Rule` | `Total variation bound` | `\\|h*sum_(n>=0) g(n*h) - integral_0^inf g(t) dt\\| <= h*TV(g, [0, inf)) for g of bounded variation (Riemann sum bound); with g = f*e**(-s*t), this bounds \\|L_h{f}(s) - F_c(s)\\| by h*TV(g) for every s in the common ROC` |
| 288 | `d47314e0` | `Rule` | `Convergence theorem as h -> 0: for f piecewise continuous on [0, inf) with \\|f(t)\\| <= M*e**(a*t): L_h{f}(s)` | `F_c(s) as h -> 0 for every Re(s) > a, uniformly on compact subsets of the half-plane (Riemann sums); the convergence of the ROC: sigma_a(h) = (1/h)*limsup ln\\|f(n*h)\\|/n tends to the growth abscissa of f` |


#### P06.C04 Limits of the delta and nabla transforms and the Hilger maps  (leaves 289..293, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 289 | `3d5582c4` | `Rule` | `Delta map between planes` | `s_* = Log(1 + h*s)/h = s - h*s**2/2 + h**2*s**3/3 - ... (Hilger to exponential map); inverse s = (e**(s_* h) - 1)/h = s_* + h*s_***2/2 + ...; L_Delta{f}(s) = L_h{f}(s_*)/(1 + s*h)` |
| 290 | `f8a0f170` | `Rule` | `Nabla map between planes` | `s_* = -Log(1 - h*s)/h = s + h*s**2/2 + h**2*s**3/3 + ...; with z = 1/(1 - s*h) = e**(s_* h); N_h{f}(s) = (h/(1 - s*h))*(X(z) - f(0))` |
| 291 | `be9b2f44` | `Rule` | `First-order error of the delta transform` | `L_Delta{e**(-alpha*t)}(s) = h/(1 + s*h - e**(-alpha*h)) = 1/(s + alpha) + h*alpha**2/(2*(s + alpha)**2) + O(h**2): first-order accurate, error h*alpha**2/(2*(s + alpha)**2)` |
| 292 | `5fbf40b0` | `Rule` | `First-order error of the nabla transform` | `N_h{e**(-alpha*t)}(s) = h*a/(1 - a*(1 - s*h)) with a = e**(-alpha*h): equals 1/(s + alpha) - h*alpha**2/(2*(s + alpha)**2) + O(h**2); the error is opposite in sign to the delta error` |
| 293 | `cf0965c5` | `Rule` | `Mean of delta and nabla transforms` | `(L_Delta{f}(s) + N_h{f}(s))/2 = F_c(s) + O(h**2) in the example f = e**(-alpha*t): the O(h) terms alpha**2*h/(2*(s + alpha)**2) and -alpha**2*h/(2*(s + alpha)**2) cancel (checked h = 0.02 and 0.01 against 1/(s + alpha)); this is the trapezoidal (bilinear) symmetrisation` |


#### P06.C05 Exponential function and Taylor/Hilger limits h -> 0 of time-scale objects  (leaves 294..298, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 294 | `8dfbce3c` | `Rule` | `Exponential limit: e_lambda(t, 0) = (1 + h*lambda)**(t/h)` | `e**(lambda*t) as h -> 0 (t = n*h fixed), with error ~ -(lambda**2*t*h/2)*e**(lambda*t); nabla: (1 - h*lambda)**(-t/h) -> e**(lambda*t) with error +(lambda**2*t*h/2)*e**(lambda*t)` |
| 295 | `c9470e44` | `Rule` | `Cylinder transformation limit: xi_h(lambda) = Log(1 + h*lambda)/h = lambda - h*lambda**2/2 + h**2*lambda**3/3 - ...` | `lambda as h -> 0; e_lambda(t, 0) = exp(t*xi_h(lambda)) on hZ` |
| 296 | `4c1c83a1` | `Rule` | `Generalised monomials converge to powers: h_k(t, 0) = t^(falling k, step h)/k!` | `t**k/k! as h -> 0; the delta-table pair h_k <-> 1/s**(k+1) becomes the continuous pair t**k/k! <-> 1/s**(k+1)` |
| 297 | `77e83208` | `Rule` | `Hilger delta limit: delta_0^H(t) = 1/h at t = 0` | `Dirac delta in the sense of distributions (integral of the discrete delta over [0, t) equals 1); L{delta_0^H}(z) = 1/(1 + h*z) -> 1 as h -> 0` |
| 298 | `ff577bbf` | `Rule` | `Dynamic equation limit: solutions of y^Delta = A*y with y(0) = y0 on hZ equal (1 + h*A)**n*y0 and converge to e**(A*t)*y0 on every compact interval as h` | `0 (forward Euler), with global error O(h)` |


### Part P07 — INVERSION OF DISCRETE LAPLACE TRANSFORMS  (leaves 299..324)


#### P07.C01 Series expansion and recursion (w = e**(-s*h))  (leaves 299..301, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 299 | `4484a050` | `Rule` | `Inversion by power series in w: f(n*h) = [w**n] (F/h) with F/h = sum_(n>=0) f(n*h)*w**n; the lattice transform is a power series in w = e**(-s*h) whose coefficients are the samples (analytic at w = 0, i.e. at Re(s)` | `+inf)` |
| 300 | `191893b5` | `Rule` | `Recursion for rational transforms` | `F(s) = h*B(w)/A(w) with A(w) = a_0 + a_1*w + ... + a_p*w**p (a_0 != 0), B(w) = b_0 + ... + b_q*w**q: f(n*h) = (b_n - sum_(k=1..min(n,p)) a_k*f((n-k)*h))/a_0 with b_n = 0 for n > q; the recurrence is the difference equation whose transform is F (example F = h*w*(1 - 0.3*w)/((1 - 0.5*w)*(1 - 0.8*w + 0.41*w**2)) checked)` |
| 301 | `8d2d9b97` | `Rule` | `Power series from the first terms: f(0) = F(inf)/h, f(h) = lim_(Re s` | `inf) e**(s*h)*(F(s)/h - f(0)), ..., each sample is obtained by successive limits; numerically unstable beyond a few terms, use the recursion or the circle formula` |


#### P07.C02 Partial fractions and the residue sum over the primary strip  (leaves 302..307, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 302 | `a4c561b8` | `Rule` | `Partial fractions with lattice poles` | `if X(z)/z = sum_k A_k/(z - p_k) (simple poles) then F(s) = h*X(e**(s*h)) = h*sum_k A_k*z/(z - p_k) and f(n*h) = sum_k A_k*p_k**n = sum_k A_k*e**(s_k*n*h) with s_k = Log(p_k)/h; here A_k = Res_(z = p_k) X(z)/z (example with poles 0.5 and 0.4 +- 0.5i checked against the recursion)` |
| 303 | `c1a89431` | `Rule` | `Residue sum over the primary strip: f(n*h) = sum_(poles s_k in -pi/h < Im(s) <= pi/h) Res_(s = s_k) [F(s)*e**(s*n*h)], n >= 0 (poles counted with multiplicity; the contour is closed to the left, the two horizontal sides at Im(s) = +-pi/h cancel by periodicity and the left side vanishes because e**(s*n*h)` | `0 for n >= 1; for n = 0 F must also vanish at Re(s) -> -inf relative to h*f(0))` |
| 304 | `6993bc72` | `Rule` | `Residue at a pole of order m` | `Res_(s = s_k) F(s)*e**(s*n*h) = (1/(m-1)!)*lim_(s->s_k) d**(m-1)/ds**(m-1) [(s - s_k)**m*F(s)*e**(s*n*h)]; the pair h*A*z/(z - p)**m ... gives polynomial-in-n factors n^(falling j)*p**(n-j)` |
| 305 | `cbd6e6e7` | `Rule` | `Double pole inversion` | `F(s) = h*a*w/(1 - a*w)**2 has double poles at s_k = (Log(a) + 2*pi*i*k)/h and the residue of F(s)*e**(s*n*h) at the primary pole equals n*a**n (checked n = 2, 5)` |
| 306 | `90cd82b1` | `Rule` | `Inversion of the geometric pole of order k` | `f(n*h) = binom(n + k - 1, k - 1)*a**n for F(s) = h/(1 - a*w)**k (Re(s) > ln(\\|a\\|)/h); for F(s) = h*w**j/(1 - a*w)**k the sequence is shifted by j samples` |
| 307 | `74135e04` | `Rule` | `Inversion of impulse-train type transforms` | `F(s) = h/(1 - e**(-N0*s*h)) <-> the period-N0 impulse train; F(s) = h*P(w)/(1 - w**N0) <-> the periodic extension of the sequence with generating polynomial P(w) = sum_(m<N0) x[m]*w**m` |


#### P07.C03 Contour integrals: circle formula and the trapezoid (FFT) method  (leaves 308..314, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 308 | `3ba1ca81` | `Rule` | `Circle formula` | `f(n*h) = (1/(2*pi))*integral_(-pi)^pi X(r*e**(i*theta))*r**n*e**(i*n*theta) d theta with r = e**(c*h) > max pole modulus, c = Re(s) on the Bromwich line (X = F(s)/h at s = c + i*theta/h); equals the primary-strip Bromwich integral` |
| 309 | `884301c2` | `Rule` | `Trapezoid (DFT) inversion and its aliasing error` | `x_n^(M) = (1/M)*sum_(j=0..M-1) X(r*e**(2*pi*i*j/M))*(r*e**(2*pi*i*j/M))**n = sum_(m>=0) x_(n+m*M)*r**(-m*M) for 0 <= n < M; the error x_n^(M) - x_n = sum_(m>=1) x_(n+m*M)*r**(-m*M) is bounded by K*rho**n*q/(1 - q) with q = (rho/r)**M if \\|x_k\\| <= K*rho**k (checked)` |
| 310 | `21f6a07d` | `Rule` | `Aliasing error bound check` | `for the sequence generated by the test transform (poles of modulus rho = 0.64) with r = 1.3 and M = 16 the DFT inversion error stays below K*rho**n*q/(1 - q), q = (rho/r)**M, K = sup \\|x_k\\|/rho**k` |
| 311 | `e879ddb5` | `Rule` | `Choice of the Bromwich abscissa c` | `r = e**(c*h) trades the aliasing error q = (rho/r)**M (decreases as r grows) against roundoff amplification: each evaluation of X carries a relative error eps and is multiplied by r**n for sample n; choose r just large enough that (rho/r)**M is about eps and then restrict to n << M, or use higher precision; c*h = ln(r) must exceed ln(rho) so the circle encloses all poles` |
| 312 | `d3fe1431` | `Rule` | `Inversion by sampling the Bromwich line (FFT form)` | `with s_j = c + 2*pi*i*j/(M*h): f(n*h) ~ (e**(c*n*h)/(M*h))*sum_(j=0..M-1) F(s_j)*e**(2*pi*i*j*n/M), n = 0..M-1; a single length-M FFT recovers M samples (the same as the circle trapezoid rule)` |
| 313 | `d189b02c` | `Rule` | `Inversion of the delta transform` | `f(n*h) = (1/(2*pi*i))*oint_(\\|1 + s*h\\| = R) F(s)*(1 + s*h)**n ds (counter-clockwise, R larger than the modulus of every pole) with F = L_Delta{f}; example F = 1/(s - lambda) gives (1 + h*lambda)**n (checked)` |
| 314 | `f55a2e08` | `Rule` | `Inversion of the nabla transform` | `f(n*h) = -(1/(2*pi*i))*oint_(\\|1 - s*h\\| = r) N_h{f}(s)*(1 - s*h)**(-n) ds (counter-clockwise in s around 1/h, r inside the disc of analyticity), n >= 1; checked for N = 1/(s - lambda) giving (1 - h*lambda)**(-n)` |


#### P07.C04 Two-sided inversion and region of convergence selection  (leaves 315..318, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 315 | `4939a287` | `Rule` | `Two-sided inversion over the strip` | `for any integer n: f(n*h) = (1/(2*pi*i))*integral_(c - i*pi/h)^(c + i*pi/h) F^(II)(s)*e**(s*n*h) ds with c inside the convergence strip; checked for a**abs(n)` |
| 316 | `4f7b9932` | `Rule` | `Residue sums for the two-sided case` | `n >= 0: f(n*h) = sum of residues of F*e**(s*n*h) at the poles to the left of Re(s) = c; n < 0: f(n*h) = -sum of residues at the poles to the right of Re(s) = c (primary-strip poles only); the ROC (the position of c) decides which poles are causal` |
| 317 | `dd6fe62d` | `Rule` | `One transform, several sequences` | `F(s) = h*z/(z - a) with ROC Re(s) > ln(\\|a\\|)/h gives a**n u[n]; with ROC Re(s) < ln(\\|a\\|)/h gives -a**n u[-n-1]; for X(z) with several poles of different moduli every annulus between poles gives a different two-sided sequence` |
| 318 | `271dc041` | `Rule` | `Annulus example (two poles)` | `X(z) = z/((z - 1/2)*(z - 2)): for \\|z\\| > 2 the sequence is (2/3)*(2**n - (1/2)**n) (n >= 0); for 1/2 < \\|z\\| < 2 it is -(2/3)*(1/2)**n for n >= 0 and -(2/3)*2**n for n < 0 (checked); for \\|z\\| < 1/2 it is -(2/3)*(2**n - (1/2)**n) for n < 0, and the three ROCs correspond to three vertical strips in the s-plane` |


#### P07.C05 Inversion from real-axis data and special inversion rules  (leaves 319..324, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 319 | `8ea0df65` | `Rule` | `Inversion of a periodic transform` | `if F is the transform of a periodic sequence then F*(1 - w**N0)/h is a polynomial of degree < N0 in w; its coefficients are one period of the sequence` |
| 320 | `2d005025` | `Rule` | `Inversion by convolution theorem` | `if F = G*H then f = g * h in the weighted lattice convolution f(n*h) = h*sum_(m=0..n) g(m*h)*h((n-m)*h); for the delta transform F = G*H gives f = g * h with the delta convolution h*sum_(m=0..n-1) g(m*h)*h((n-1-m)*h)` |
| 321 | `20a1d492` | `Rule` | `Inversion of F(s)/s-type factors` | `F(s)*h/(e**(s*h) - 1) is the transform of the Delta-integral h*sum_(m<n) f(m*h) (left sum); F(s)/(1 - e**(-s*h)) of the running sum sum_(m<=n) f(m*h): partial sums are recovered by dividing the factors back (differences)` |
| 322 | `31b5da35` | `Rule` | `Inversion of a derivative rule` | `if F(s) = (e**(s*h) - 1)*G(s)/h - f0*e**(s*h) (the forward-difference rule), then g is recovered by solving g(n*h) = (g((n+1)*h) - g(n*h))/h data: g((n+1)*h) = g(n*h) + h*f(n*h); the initial value comes from f0 = g(0)` |
| 323 | `c9b00e5e` | `Rule` | `Heaviside-style expansion for lattice poles` | `F(s) = P(w)/Q(w) with simple roots 1/p_k of Q: f(n*h) = h*sum_k (P(1/p_k)/(-p_k*Q'(1/p_k)))*p_k**n for deg P < deg Q (residue formula in the variable w); for deg P >= deg Q first divide polynomials, the quotient gives finitely many initial samples` |
| 324 | `c558e65a` | `Rule` | `Inverse of the lattice transform of an exponential polynomial` | `F(s) = sum_k P_k(n)-type partial fractions: a pole of order m at p gives p**n*Q(n) with Q a polynomial of degree m - 1 in n whose leading coefficient is A/((m-1)!*p**(m-1)) for F ~ A*h*z/(z - p)**m` |


### Part P08 — SOLVING DIFFERENCE AND DYNAMIC EQUATIONS BY THE LATTICE LAPLACE TRANSFORM  (leaves 325..353)


#### P08.C01 First-order delta equations y^Delta = lambda*y + f(t) on hZ (y_(n+1) = (1 + h*lambda)*y_n + h*f(n*h))  (leaves 325..340, 16 leaves)

| ord | key | kind | expression | transform steps and solution (checked against the recursion) |
|---:|:---|:---|:---|:---|
| | | | **Homogeneous and constant-forcing equations** | |
| 325 | `278dbf51` | `Row` | `y^Delta = lambda*y, y(0) = y0` | `(s - lambda)*Y = y0, Y = y0/(s - lambda), y(t) = y0*e_lambda(t, 0) = y0*(1 + h*lambda)**(t/h)` |
| 326 | `bd263db9` | `Row` | `y^Delta = lambda*y + c (constant c), y(0) = y0` | `Y = y0/(s - lambda) + c/(s*(s - lambda)); y(t) = (y0 + c/lambda)*e_lambda(t, 0) - c/lambda` |
| 327 | `e7cd3f4e` | `Row` | `y^Delta = lambda*y + t, y(0) = y0` | `Y = y0/(s - lambda) + 1/(s**2*(s - lambda)); y(t) = (y0 + 1/lambda**2)*e_lambda(t, 0) - t/lambda - 1/lambda**2` |
| 328 | `577f6496` | `Row` | `y^Delta = lambda*y + t**2, y(0) = y0 (lambda != 0)` | `particular solution A*t**2 + B*t + C0 with A = -1/lambda, B = 2*A/lambda, C0 = (h*A + B)/lambda; y(t) = (y0 - C0)*e_lambda(t, 0) + A*t**2 + B*t + C0` |
| 329 | `c2543f2f` | `Row` | `y^Delta = lambda*y + e_lambda(t, 0), y(0) = y0 (resonant forcing)` | `Y = y0/(s - lambda) + 1/(s - lambda)**2; y(t) = e_lambda(t, 0)*(y0 + t/(1 + h*lambda)) (uses L_Delta{t*e_lambda} = (1 + h*lambda)/(s - lambda)**2)` |
| 330 | `4557061d` | `Row` | `y^Delta = lambda*y + e_mu(t, 0), y(0) = y0 (mu != lambda)` | `Y = y0/(s - lambda) + 1/((s - lambda)*(s - mu)); y(t) = (y0 + 1/(lambda - mu))*e_lambda(t, 0) - e_mu(t, 0)/(lambda - mu)` |
| 331 | `6d1e7262` | `Row` | `y^Delta = lambda*y + e**(i*omega*t), y(0) = y0 (omega real)` | `particular solution P*e**(i*omega*t) with P = 1/((e**(i*omega*h) - 1)/h - lambda) (the forward-difference symbol replaces i*omega); y(t) = (y0 - P)*e_lambda(t, 0) + P*e**(i*omega*t); P -> 1/(i*omega - lambda) as h -> 0` |
| 332 | `64c99aaa` | `Row` | `y^Delta = lambda*y + u(t - 2*h) (unit step from t = 2*h), y(0) = 1 (lambda real, nonzero)` | `Y = 1/(s - lambda) + (1 + s*h)**(-2)/(s*(s - lambda)); for n >= 3: y_n = (1 + h*lambda)**n + (e_lambda(t - 2h,0) - 1)/lambda (delay rule plus the step response (e_lambda - 1)/lambda)` |
| | | | **Variation of constants and convolution form** | |
| 333 | `51372dda` | `Row` | `y^Delta = lambda*y + f(t), y(0) = y0 (general f)` | `y(t) = e_lambda(t, 0)*y0 + integral_0^t e_lambda(t, sigma(tau))*f(tau) Delta tau = y0*(1 + h*lambda)**n + h*sum_(m=0..n-1) (1 + h*lambda)**(n-1-m)*f(m*h); transform side: Y = (y0 + F)/(s - lambda) and the convolution theorem with the delta convolution` |
| 334 | `001c451a` | `Row` | `y_(n+1) = a*y_n + x_n (no step size), y_0 given` | `sum-form: z*(Y - y_0) = a*Y + X, Y = (z*y_0 + X)/(z - a); y_n = a**n*y_0 + sum_(m=0..n-1) a**(n-1-m)*x_m (discrete variation of constants)` |
| | | | **Second-order delta equations and the characteristic equation** | |
| 335 | `c865e7a8` | `Row` | `y^(DeltaDelta) - 3*y^Delta + 2*y = 0, y(0) = y0, y^Delta(0) = d0` | `(s**2 - 3*s + 2)*Y = (s - 3)*y0 + d0, Y = c1/(s - 1) + c2/(s - 2), c1 = (d0 - 2*y0)/(1 - 2), c2 = (d0 - y0)/(2 - 1); y = c1*e_1(t,0) + c2*e_2(t,0) (roots of the characteristic polynomial lambda**2 - 3*lambda + 2)` |
| 336 | `ccbb9bae` | `Row` | `y^(DeltaDelta) - 2*lambda*y^Delta + lambda**2*y = 0 (repeated root), y(0) = y0, y^Delta(0) = d0` | `Y = y0/(s - lambda) + (d0 - lambda*y0)/(s - lambda)**2; y(t) = (y0 + (d0 - lambda*y0)*t/(1 + h*lambda))*e_lambda(t, 0)` |
| 337 | `418351b8` | `Row` | `y^(DeltaDelta) + omega**2*y = 0 (harmonic oscillator, delta form), y(0) = y0, y^Delta(0) = d0` | `Y = (s*y0 + d0)/(s**2 + omega**2); y(t) = y0*cos_omega(t) + (d0/omega)*sin_omega(t) with cos_omega = Re[(1 + i*h*omega)**n], sin_omega = Im[(1 + i*h*omega)**n]; amplitude grows like (1 + h**2*omega**2)**(n/2) (forward Euler instability)` |
| 338 | `52623573` | `Row` | `y^(DeltaDelta) + 2*alpha*y^Delta + omega**2*y = 0 (damped oscillator)` | `characteristic roots lambda_(1,2) = -alpha +- sqrt(alpha**2 - omega**2); y = c1*e_(lambda_1)(t,0) + c2*e_(lambda_2)(t,0) with c1 = (d0 - lambda_2*y0)/(lambda_1 - lambda_2), c2 = y0 - c1; stable iff both \\|1 + h*lambda_j\\| < 1` |
| 339 | `9edfa9d4` | `Row` | `y_(n+2) = y_(n+1) + y_n, y_0 = 0, y_1 = 1 (sum-form: z**2*Y - z**2*y_0 - z*y_1 = z*Y - z*y_0 + Y)` | `Y(z) = z/(z**2 - z - 1), poles at z = phi, psi = (1 +- sqrt(5))/2, i.e. s_k = Log(phi)/h, Log(psi)/h + 2*pi*i*k/h; y_n = (phi**n - psi**n)/sqrt(5) (Binet)` |
| 340 | `19b5940a` | `Row` | `y_(n+2) - 1.5*y_(n+1) + 0.5*y_n = 1, y_0 = 0, y_1 = 1 (resonant forcing: the characteristic root z = 1 coincides with the step)` | `a double pole at z = 1 (one from the step, one from the characteristic polynomial) and a pole at z = 1/2: y_n = -2 + 2*(1/2)**n + 2*n` |


#### P08.C02 Nabla equations, q-lattice equations and matrix systems  (leaves 341..353, 13 leaves)

| ord | key | kind | expression | transform steps and solution (checked against the recursion) |
|---:|:---|:---|:---|:---|
| | | | **Nabla dynamic equations on hZ** | |
| 341 | `52d34bf8` | `Row` | `y^nabla = lambda*y, y(0) = y0 (y_n - y_(n-1) = h*lambda*y_n)` | `(s - lambda)*N_h{y} = y0, N_h{y} = y0/(s - lambda); y(t) = y0*(1 - h*lambda)**(-t/h) = y0*e^_lambda(t, 0); the scheme is backward Euler` |
| 342 | `28308e0d` | `Row` | `y^nabla = lambda*y + c (constant c), y(0) = y0` | `N_h{y}*(s - lambda) = y0 + c/s; y(t) = (y0 + c/lambda)*e^_lambda(t, 0) - c/lambda` |
| 343 | `c89afc3b` | `Row` | `y^nabla = lambda*y + t, y(0) = y0 (forcing t at t = n*h)` | `N_h{y}*(s - lambda) = y0 + 1/s**2; particular solution A*t + B with A = -1/lambda, B = A/lambda = -1/lambda**2; y = (y0 - B)*e^_lambda(t,0) + A*t + B` |
| 344 | `13fa4409` | `Row` | `y^(nablanabla) - (a + b)*y^nabla + a*b*y = 0, y(0) = y0, y^nabla(0) = d0` | `N_h{y} = ((s - (a+b))*y0 + d0)/((s - a)*(s - b)); y = c1*e^_a(t,0) + c2*e^_b(t,0), c1 = (d0 - b*y0)/(a - b), c2 = (a*y0 - d0)/(a - b); y^nabla(0) is the backward quotient (y(0) - y(-h))/h` |
| | | | **q-lattice (quantum calculus) equations** | |
| 345 | `ba817c27` | `Row` | `D_q y(t) = lambda*y(t) on t = q**k (q > 1), y(1) = 1 (Jackson derivative D_q y = (y(q*t) - y(t))/((q - 1)*t))` | `y(q**(k+1)) = (1 + (q - 1)*q**k*lambda)*y(q**k): y(q**k) = prod_(j<k) (1 + (q - 1)*q**j*lambda) = e_lambda(q**k, 1), transform 1/(z - lambda) (the q-exponential time-scale solution)` |
| 346 | `b8372b80` | `Row` | `D_q t**n = [n]_q*t**(n-1), [n]_q = (q**n - 1)/(q - 1) (any q != 1)` | `checked n = 2: D_q t**2 = (q + 1)*t; q -> 1 gives n*t**(n-1); the q-Taylor monomials t**n/[n]_q! play the role of t**n/n! in the q-Laplace pair table L{t**n/[n]_q!}(z) = 1/z**(n+1) on q**N0 when t**n is replaced by the generalised monomials h_n(t,1) (checked in the time-scale chapter)` |
| | | | **Matrix systems and resolvents** | |
| 347 | `c42429ec` | `Row` | `x^Delta = A*x + B*u, x(0) = x0 (state-space dynamic equation on hZ)` | `X(s) = (s*I - A)**(-1)*(x0 + B*U(s)) for the delta transform; the transition matrix is (I + h*A)**n = e_A(t, 0) with L_Delta{(I + h*A)**n} = (s*I - A)**(-1) (checked for the 2x2 matrix [[0, 1], [-2, -3]])` |
| 348 | `5da8fe7f` | `Row` | `x_(n+1) = Phi*x_n + Gamma*u_n, x_0 given (sum-form, z = e**(s*h))` | `L_h{x}(s) = h*(z*I - Phi)**(-1)*(z*x_0 + Gamma*U_h(s)/h) i.e. X(z) = (z*I - Phi)**(-1)*(z*x_0 + Gamma*U(z)); L_h{Phi**n}(s) = h*z*(z*I - Phi)**(-1) (checked for a 2x2 Phi)` |
| 349 | `9613e113` | `Row` | `exact sampled system of x' = A*x + B*u with zero-order hold input` | `x_(n+1) = Phi*x_n + Gamma*u_n with Phi = e**(A*h), Gamma = integral_0^h e**(A*tau) dtau*B = A**(-1)*(Phi - I)*B (A invertible); then the lattice transform of the state is h*(z*I - Phi)**(-1)*z*x_0 + (z*I - Phi)**(-1)*Gamma*U` |
| 350 | `f12ce5af` | `Row` | `transfer function of the sampled system on the lattice` | `H(z) = C*(z*I - Phi)**(-1)*Gamma + D with z = e**(s*h); as a function of s it is 2*pi*i/h periodic; the impulse response h_n = C*Phi**(n-1)*Gamma (n >= 1), h_0 = D (checked for x_(n+1) = 0.5*x_n + u_n)` |
| | | | **Volterra summation equations, renewal sequences and delay equations** | |
| 351 | `a38d6969` | `Row` | `Volterra summation equation y_n = f_n + sum_(m=0..n) k_(n-m)*y_m (convolution kernel, sum-form without weight h)` | `Y(w) = F(w)/(1 - K(w)) with F, K the generating functions in w = e**(-s*h); y follows by long division in w; solvable for every F iff 1 - k_0 != 0 (checked for k_n = 0.3*(1/2)**n, f_n = 1)` |
| 352 | `a5c32cb0` | `Row` | `renewal equation u_n = delta_n + sum_(k=1..n) f_k*u_(n-k) with f_k = (1 - p)*p**(k-1) (geometric inter-renewal law)` | `U(w) = 1/(1 - F(w)) with F(w) = (1 - p)*w/(1 - p*w): U = (1 - p*w)/(1 - w), u_0 = 1, u_n = 1 - p for n >= 1 (renewal density; the pole w = 1 gives the limit 1/mean lifetime = 1 - p)` |
| 353 | `c6ecb1d8` | `Row` | `delay difference equation y_(n+1) = a*y_n + b*y_(n-2) (state delay of two samples)` | `characteristic equation z**3 - a*z**2 - b = 0, F(s) = h*(initial polynomial)/(z**3 - a*z**2 - b); y_n = sum c_k*r_k**n over the three roots r_k; stable iff all roots lie inside the unit disc (checked a = 0.5, b = 0.2 against Durand-Kerner roots)` |


### Part P09 — SYSTEMS, TRANSFER FUNCTIONS AND STABILITY CRITERIA IN THE s-, z- AND DELTA-PLANES  (leaves 354..378)


#### P09.C01 Transfer functions on lattices and frequency responses  (leaves 354..357, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 354 | `91c50868` | `Rule` | `Transfer function on the lattice` | `for a causal LTI system with impulse response g_n (sampled at t = n*h) the transfer function is G(z) = sum_(n>=0) g_n*z**(-n) with z = e**(s*h), i.e. G_h(s) = sum_(n>=0) g_n*e**(-s*n*h) = L_h{g}(s)/h: the Z-transform of the impulse response read in the variable s` |
| 355 | `5ed8edb2` | `Rule` | `Input-output relation (unweighted convolution)` | `y_n = sum_(m=0..n) g_m*u_(n-m) gives Y(z) = G(z)*U(z) with z = e**(s*h); in lattice-transform notation L_h{y} = G_h(s)*L_h{u}(s) (checked for g_n = 0.5**(n-1) for n >= 1)` |
| 356 | `9c7389aa` | `Rule` | `Frequency response` | `steady-state response to e**(i*Omega*n*h) is G(e**(i*Omega*h))*e**(i*Omega*n*h): the sum-form transfer function evaluated at s = i*Omega, periodic in Omega with period 2*pi/h (aliasing of the frequency axis); magnitude and phase are the Bode data of the sampled system` |
| 357 | `8500d562` | `Rule` | `Tustin (bilinear) map of the stability region` | `s = (2/h)*(z - 1)/(z + 1) maps the open unit disc \\|z\\| < 1 onto the open left half-plane Re(s) < 0, the unit circle onto the imaginary axis and the exterior onto the right half-plane; inverse z = (1 + s*h/2)/(1 - s*h/2); frequency warping Omega_a = (2/h)*tan(Omega_d*h/2) (checked on random z)` |


#### P09.C02 Stability tests for polynomials in z: Schur-Cohn, Jury and Routh-Hurwitz via the bilinear map  (leaves 358..369, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 358 | `67c694ff` | `Rule` | `Jury test, degree 2` | `p(z) = z**2 + a1*z + a0 has both roots in \\|z\\| < 1 iff p(1) = 1 + a1 + a0 > 0, p(-1) = 1 - a1 + a0 > 0 and \\|a0\\| < 1 (the stability triangle); checked on 300 random polynomials` |
| 359 | `66c6936c` | `Rule` | `Jury test, degree 3` | `p(z) = z**3 + a2*z**2 + a1*z + a0 is Schur-stable iff p(1) > 0, p(-1) < 0, \\|a0\\| < 1 and \\|a0**2 - 1\\| > \\|a0*a2 - a1\\| (checked on 300 random cubics)` |
| 360 | `e0f551b4` | `Rule` | `Schur-Cohn / Levinson reflection test (any degree)` | `monic p(z) = z**n + a_1*z**(n-1) + ... + a_n is stable iff all reflection coefficients k_m (m = n, n-1, ..., 1) of the step-down recursion a_i^(m-1) = (a_i^(m) - k_m*a_(m-i)^(m))/(1 - k_m**2), k_m = a_m^(m), satisfy \\|k_m\\| < 1; this is the Jury test in lattice-filter form (checked on 200 random quartics)` |
| 361 | `865b1a98` | `Rule` | `Routh-Hurwitz through z = (1 + w)/(1 - w)` | `the polynomial q(w) = (1 - w)**n*p((1 + w)/(1 - w)) has exactly as many roots with Re(w) < 0 as p has in \\|z\\| < 1; hence p is Schur stable iff q passes the Routh-Hurwitz test (all first-column entries of the Routh array of q positive); checked for 200 random cubics` |
| 362 | `32324f0f` | `Rule` | `Routh-Hurwitz, degree 2` | `s**2 + a1*s + a0 is Hurwitz iff a1 > 0 and a0 > 0 (the delta/Hilger variant uses the same test on the characteristic polynomial in lambda, together with the disc condition)` |
| 363 | `31324d7c` | `Rule` | `Routh-Hurwitz, degree 3` | `s**3 + a2*s**2 + a1*s + a0 is Hurwitz iff a2 > 0, a0 > 0 and a2*a1 > a0 (checked on 300 random cubics)` |
| 364 | `30324be9` | `Rule` | `Routh-Hurwitz, degree 4` | `s**4 + a3*s**3 + a2*s**2 + a1*s + a0 is Hurwitz iff a3 > 0, a0 > 0, a3*a2 > a1 and a3*a2*a1 > a1**2 + a3**2*a0 (checked on 300 random quartics)` |
| 365 | `73c0762d` | `Rule` | `Routh array sign-change count` | `the number of sign changes in the first column of the Routh array equals the number of roots with positive real part (regular case: no zero in the first column; special cases need an epsilon or the auxiliary polynomial); checked for 200 random quartics with positive coefficients` |
| 366 | `79d57b88` | `Rule` | `Delta-domain stability, degree 2 (via z)` | `the roots of lambda**2 + a1*lambda + a0 lie in the Hilger disc \\|1 + h*lambda\\| < 1 iff the three Jury inequalities of z**2 + (h*a1 - 2)*z + (1 - h*a1 + h**2*a0) hold: h**2*a0 > 0, 4 - 2*h*a1 + h**2*a0 > 0 and \\|1 - h*a1 + h**2*a0\\| < 1 (checked on 300 random pairs)` |
| 367 | `4e95dd8a` | `Rule` | `Hilger step-size limit (forward Euler)` | `for a real eigenvalue lambda < 0 the equation y^Delta = lambda*y is stable iff h < 2/\\|lambda\\| (disc \\|1 + h*lambda\\| < 1); a complex pair -alpha +- i*beta needs h < 2*alpha/(alpha**2 + beta**2); purely imaginary eigenvalues are never stable for any h > 0` |
| 368 | `5ffba96c` | `Rule` | `Discrete Lyapunov equation` | `Phi is Schur stable iff for every Q > 0 the equation P - Phi**T*P*Phi = Q has a unique solution P = sum_(k>=0) (Phi**T)**k*Q*Phi**k > 0; V(x) = x**T*P*x decreases along x_(n+1) = Phi*x_n (checked on a 2x2 example)` |
| 369 | `5f71d812` | `Rule` | `Delta-domain Lyapunov equation: for x^Delta = A_d*x with A_d = (Phi - I)/h: A_d**T*P + P*A_d + h*A_d**T*P*A_d = -Q (equivalent to the discrete equation divided by h); as h` | `0 it becomes the continuous Lyapunov equation A**T*P + P*A = -Q` |


#### P09.C03 State feedback, observers and sampled-data control on the lattice  (leaves 370..378, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 370 | `ab31371d` | `Rule` | `Controllability Gramian` | `W_c = sum_(k>=0) Phi**k*Gamma*Gamma**T*(Phi**T)**k solves W_c - Phi*W_c*Phi**T = Gamma*Gamma**T and is positive definite iff (Phi, Gamma) is controllable (rank [Gamma, Phi*Gamma, ..., Phi**(n-1)*Gamma] = n); observability Gramian dually (checked the Stein equation on a 2x2 example)` |
| 371 | `e66856cc` | `Rule` | `Ackermann formula in the z-plane` | `K = [0 ... 0 1]*[Gamma, Phi*Gamma, ..., Phi**(n-1)*Gamma]**(-1)*p_d(Phi) places the eigenvalues of Phi - Gamma*K at the roots of the desired monic polynomial p_d(z) (single input, controllable pair); checked for the sampled double integrator Phi = [[1, h], [0, 1]], Gamma = [h**2/2, h]**T with h = 0.1 and p_d = z**2 - 1.6*z + 0.65` |
| 372 | `522ddc9c` | `Rule` | `Deadbeat control` | `choosing p_d(z) = z**n makes Phi - Gamma*K nilpotent: the state is driven to zero in at most n steps; for the double integrator K = [1/h**2, 3/(2*h)] gives (Phi - Gamma*K)**2 = 0 (checked)` |
| 373 | `a68a3579` | `Rule` | `Separation principle on the lattice` | `for x_(n+1) = Phi*x_n + Gamma*u_n, y_n = C*x_n, the closed loop with state feedback K and a Luenberger observer gain L has eigenvalues eig(Phi - Gamma*K) union eig(Phi - L*C) (the observer error e = x - x_hat obeys e_(n+1) = (Phi - L*C)*e_n and is decoupled from the controller poles)` |
| 374 | `cc562af0` | `Rule` | `Discrete PID transfer function` | `with the backward-sum integral and backward-difference derivative, u_n = Kp*e_n + Ki*h*sum_(m<=n) e_m + Kd*(e_n - e_(n-1))/h gives C(z) = Kp + Ki*h*z/(z - 1) + Kd*(z - 1)/(h*z); the forward-sum integral replaces z/(z - 1) by 1/(z - 1) (checked identity on random data)` |
| 375 | `62b91f44` | `Rule` | `Closed-loop transfer functions on the lattice` | `with loop gain L(z) = C(z)*G(z): T = L/(1 + L) (complementary), S = 1/(1 + L) (sensitivity), S + T = 1; the closed-loop characteristic polynomial is the numerator of 1 + L(z), stable iff its roots are inside the unit disc` |
| 376 | `7b42edaa` | `Rule` | `Nyquist criterion in the z-plane` | `Z = N + P where Z = number of closed-loop poles outside \\|z\\| = 1, P = number of open-loop poles outside the circle and N = number of clockwise encirclements of -1 by L(e**(i*theta)), theta in [0, 2*pi); for the s-plane image theta = Omega*h so one primary strip yields the whole contour` |
| 377 | `f6cac176` | `Rule` | `Sampling zero of the double integrator` | `ZOH discretisation of G(s) = 1/s**2: H(z) = (1 - z**(-1))*Z{(n*h)**2/2} = h**2*(z + 1)/(2*(z - 1)**2); the sampled system has a zero at z = -1 (sampling zero) although G has none (checked)` |
| 378 | `15b3996c` | `Rule` | `Sampling zeros of 1/s**3` | `ZOH: H(z) = h**3*(z**2 + 4*z + 1)/(6*(z - 1)**3), zeros at z = -2 +- sqrt(3) (one outside the unit disc: the sampled triple integrator is non-minimum phase for every h); in general the sampling zeros of 1/s**n are the roots of the Euler-Frobenius (Eulerian) polynomial of degree n - 1 (checked n = 3)` |


### Part P10 — ADDITIONAL PAIRS OF THE SUM-FORM TRANSFORM: PRODUCTS, CUMULATIVE SUMS, WINDOWS, q-SERIES AND SPECIAL NUMBERS  (leaves 379..415)


#### P10.C01 Polynomial-exponential products and cumulative sums (w = e**(-s*h), t = n*h)  (leaves 379..415, 37 leaves)

| ord | key | kind | expression | L_h{f}(s) = h*sum f(n*h)*e**(-s*n*h) and region of convergence |
|---:|:---|:---|:---|:---|
| | | | **Powers of t times exponentials (x = e**(-(s+alpha)*h), Re(s + alpha) > 0)** | |
| 379 | `db1aafbc` | `Row` | `t*e**(-alpha*t)` | `h**2*x/(1 - x)**2` |
| 380 | `3f7a164c` | `Row` | `t**2*e**(-alpha*t)` | `h**3*x*(1 + x)/(1 - x)**3` |
| 381 | `f5e8394f` | `Row` | `t**3*e**(-alpha*t)` | `h**4*x*(1 + 4*x + x**2)/(1 - x)**4` |
| 382 | `d2bffe4e` | `Row` | `t**4*e**(-alpha*t)` | `h**5*x*(1 + 11*x + 11*x**2 + x**3)/(1 - x)**5` |
| | | | **Exponentials times oscillations and ramps (u = a*w*e**(i*theta), v = a*w*e**(-i*theta))** | |
| 383 | `94016472` | `Row` | `n*a**n*cos(theta*n)` | `(h/2)*(u/(1 - u)**2 + v/(1 - v)**2)` |
| 384 | `7e838bf9` | `Row` | `n*a**n*sin(theta*n)` | `(h/(2*i))*(u/(1 - u)**2 - v/(1 - v)**2)` |
| 385 | `afac75ca` | `Row` | `n**2*a**n*cos(theta*n)` | `(h/2)*(u*(1 + u)/(1 - u)**3 + v*(1 + v)/(1 - v)**3)` |
| 386 | `3ba3d186` | `Row` | `a**n*cos(theta*n)/n (n >= 1)` | `-(h/2)*(ln(1 - u) + ln(1 - v)) = -(h/2)*ln(1 - 2*a*w*cos(theta) + a**2*w**2)` |
| | | | **Cumulative sums, floors and binomial families** | |
| 387 | `c9ecf78c` | `Row` | `sum_(k=0..n) k = n*(n+1)/2 (triangular numbers)` | `h*w/(1 - w)**3` |
| 388 | `2490716f` | `Row` | `sum_(k=0..n) k**2 = n*(n+1)*(2n+1)/6` | `h*w*(1 + w)/(1 - w)**4` |
| 389 | `0dcb7cfe` | `Row` | `sum_(k=0..n) k**3 = (n*(n+1)/2)**2` | `h*w*(1 + 4*w + w**2)/(1 - w)**5` |
| 390 | `21e5d63e` | `Row` | `binom(n + 2, 3) (tetrahedral numbers)` | `h*w/(1 - w)**4` |
| 391 | `15717a01` | `Row` | `floor(n/2)` | `h*w**2/((1 - w)*(1 - w**2))` |
| 392 | `0559cfd4` | `Row` | `floor(n/N0) (here N0 = 5)` | `h*w**N0/((1 - w)*(1 - w**N0))` |
| 393 | `d4073687` | `Row` | `(-1)**n*binom(n, k) (k = 3)` | `h*(-1)**k*w**k/(1 + w)**(k+1)` |
| 394 | `e99db713` | `Row` | `(a**(n+1) - b**(n+1))/(a - b) = sum_(k=0..n) a**k*b**(n-k) (a = 0.8, b = -0.5)` | `h/((1 - a*w)*(1 - b*w))` |
| 395 | `8c333662` | `Row` | `(a**n - b**n)/(a - b) (a = 0.8, b = -0.5)` | `h*w/((1 - a*w)*(1 - b*w))` |
| 396 | `61ff66f8` | `Row` | `n*a**n/n! = a**n/(n-1)! (n >= 1)` | `h*a*w*exp(a*w)` |
| 397 | `f9778d5f` | `Row` | `n**2/n!` | `h*w*(1 + w)*exp(w)` |
| 398 | `1af85389` | `Row` | `1/(n + 1)!` | `h*(e**w - 1)/w` |
| 399 | `a8c8e7b4` | `Row` | `(-1)**n/(n + 1)` | `h*ln(1 + w)/w` |
| 400 | `c7b067af` | `Row` | `1/((n + 1)*(n + 2))` | `h*((1 - w)*ln(1 - w) + w)/w**2` |
| 401 | `5f5133ca` | `Row` | `1/(2*n + 1)` | `h*artanh(sqrt(w))/sqrt(w), Re(s) > 0 (principal branches)` |
| | | | **Special numbers and exponential-generating forms** | |
| 402 | `a6c6874b` | `Row` | `Bell numbers B_n/n!` | `h*exp(e**w - 1) with w = e**(-s*h), all s (exponential generating function)` |
| 403 | `b09a01a3` | `Row` | `derangements d_n/n!` | `h*exp(-w)/(1 - w), Re(s) > 0 (d_n = (n-1)*(d_(n-1) + d_(n-2)), d_0 = 1, d_1 = 0; checked with 41 terms at \\|w\\| <= 0.55)` |
| 404 | `3f6fe222` | `Row` | `Stirling numbers of the second kind S(n, k), k fixed (here checked k = 3)` | `h*w**k/((1 - w)*(1 - 2*w)*...*(1 - k*w)), Re(s) > ln(k)/h (checked with \\|w\\| < 1/(2k))` |
| 405 | `147fc0b0` | `Row` | `unsigned Stirling numbers of the first kind c(n, k)/n!, k fixed (checked k = 2)` | `h*(-ln(1 - w))**k/k!, Re(s) > 0` |
| 406 | `ded0e6e6` | `Row` | `Mittag-Leffler sequence a**n/Gamma(alpha*n + 1) (alpha = 1/2, a = 0.9)` | `h*E_alpha(a*w), all s (E_alpha entire in w; E_1 = exp)` |
| 407 | `7cee1d29` | `Row` | `q-binomial sequence (a;q)_n/(q;q)_n (0 < q < 1)` | `h*(a*w;q)_inf/(w;q)_inf, Re(s) > 0 (q-binomial theorem; (x;q)_n = prod_(j<n) (1 - x*q**j))` |
| 408 | `4ecadae8` | `Row` | `Euler q-exponentials 1/(q;q)_n and q**(n*(n-1)/2)/(q;q)_n` | `h/(w;q)_inf (Re(s) > 0) and h*(-w;q)_inf (all s) for 0 < q < 1; q -> 1 limits are the Euler pair (1 - w)**(-1)-type and exp` |
| 409 | `4491526c` | `Row` | `Gaussian-type two-sided sequence q**(n**2), n in Z (0 < q < 1)` | `L_h^(II) = h*sum_n q**(n**2)*w**n = h*prod_(m>=1) (1 - q**(2m))*(1 + q**(2m-1)*w)*(1 + q**(2m-1)/w) (Jacobi triple product / theta function theta_3), all s; entire strip` |
| 410 | `2a89ac4f` | `Row` | `hypergeometric-term sequence (a)_n*(b)_n/((c)_n*n!)` | `h*2F1(a, b; c; w), \\|w\\| < 1, i.e. Re(s) > 0 (Pochhammer (x)_n = x*(x+1)*...*(x+n-1)); special case c = b gives h*(1 - w)**(-a) (checked)` |
| | | | **Finite windows and truncated sequences (N0 samples, n = 0..N0-1)** | |
| 411 | `7e5e4c02` | `Row` | `truncated geometric a**n for 0 <= n < N0 (here a = 0.7 + 0.2i, N0 = 6)` | `h*(1 - (a*w)**N0)/(1 - a*w), all s` |
| 412 | `d5833d26` | `Row` | `Bartlett (triangular) sequence 1, 2, ..., M, ..., 2, 1 of length 2*M - 1 (here M = 4)` | `h*((1 - w**M)/(1 - w))**2 (convolution of two rectangles of length M), all s` |
| 413 | `958fe8ed` | `Row` | `periodic Hann window 0.5 - 0.5*cos(2*pi*n/N0), 0 <= n < N0 (here N0 = 8)` | `h*(1 - w**N0)*(0.5/(1 - w) - 0.25/(1 - w*e**(i*theta0)) - 0.25/(1 - w*e**(-i*theta0))), theta0 = 2*pi/N0 (since e**(i*N0*theta0) = 1 the three geometric sums share the numerator 1 - w**N0)` |
| 414 | `999d826a` | `Row` | `periodic Hamming window 0.54 - 0.46*cos(2*pi*n/N0), 0 <= n < N0 (N0 = 8)` | `h*(1 - w**N0)*(0.54/(1 - w) - 0.23/(1 - w*e**(i*theta0)) - 0.23/(1 - w*e**(-i*theta0)))` |
| 415 | `95574a27` | `Row` | `complex exponential burst e**(i*theta*n), 0 <= n < N0 (N0 = 7, theta = 0.9)` | `h*(1 - (w*e**(i*theta))**N0)/(1 - w*e**(i*theta)) (Dirichlet-type sum), all s; zeros at w*e**(i*theta) = e**(2*pi*i*k/N0), k = 1..N0-1` |


### Part P11 — DISCRETE FRACTIONAL LAPLACE TRANSFORMS: GRUNWALD-LETNIKOV, RIEMANN-LIOUVILLE AND NABLA FRACTIONAL SUMS  (leaves 416..437)


#### P11.C01 Grunwald-Letnikov weights, fractional differences and sums on the lattice hZ  (leaves 416..434, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 416 | `073dee67` | `Rule` | `Grunwald-Letnikov weights` | `g_k(nu) = (-1)**k*binom(nu, k) = Gamma(k - nu)/(Gamma(-nu)*Gamma(k + 1)), recurrence g_0 = 1, g_k = g_(k-1)*(k - 1 - nu)/k; generating function sum_(k>=0) g_k(nu)*w**k = (1 - w)**nu for \\|w\\| < 1, any real nu` |
| 417 | `a78a17c7` | `Rule` | `Binomial kernel of the fractional sum` | `k_nu(n) = binom(n + nu - 1, n) = Gamma(n + nu)/(Gamma(nu)*Gamma(n + 1)) = (-1)**n*binom(-nu, n), sum_(n>=0) k_nu(n)*w**n = (1 - w)**(-nu), k_nu = g(-nu); for nu = 1 it is the step (running sum), for nu = 2 it equals n + 1` |
| 418 | `831a569c` | `Rule` | `Grunwald-Letnikov backward fractional difference (any real order): nabla_h^nu f(n*h) = h**(-nu)*sum_(k=0..n) (-1)**k*binom(nu, k)*f((n - k)*h) for causal f; L_h{nabla_h^nu f}(s) = ((1 - e**(-s*h))/h)**nu*L_h{f}(s) exactly (nu > 0 derivative, nu < 0 sum); as h` | `0 ((1 - e**(-s*h))/h)**nu -> s**nu (checked nu = 0.6 and nu = -0.7)` |
| 419 | `59430ce1` | `Rule` | `Semigroup property of the lattice fractional difference` | `nabla_h^mu nabla_h^nu f = nabla_h^(mu + nu) f for all real mu, nu (convolution of the weights g(mu) * g(nu) = g(mu + nu), since (1 - w)**mu*(1 - w)**nu = (1 - w)**(mu + nu)); nabla^1 is the ordinary backward difference and nabla^(-1) the running sum h*sum` |
| 420 | `141d2626` | `Rule` | `Fractional sum of the constant: I_h^nu 1 (n*h) = h**nu*sum_(m=0..n) binom(n - m + nu - 1, n - m) = h**nu*binom(n + nu, n) = h**nu*Gamma(n + nu + 1)/(Gamma(nu + 1)*Gamma(n + 1)) ~ (n*h)**nu/Gamma(nu + 1) as n` | `inf (the lattice analogue of t**nu/Gamma(nu + 1))` |
| 421 | `dc851e0d` | `Rule` | `Lattice transform of the discrete power function: L_h{h**nu*binom(n + nu, n)}(s) = h**(nu+1)*(1 - w)**(-nu-1) = (h/(1 - e**(-s*h)))**(nu+1) for Re(s) > 0, w = e**(-s*h); h/(1 - w)` | `1/s as h -> 0, so the limit is 1/s**(nu+1), the transform of t**nu/Gamma(nu+1)` |
| 422 | `a7fa923d` | `Rule` | `Nabla transform of the fractional rising power` | `N_h{t^(rising nu, step h)}(s) = Gamma(nu + 1)/s**(nu + 1) for nu > -1, where t^(rising nu, step h) = h**nu*Gamma(n + nu)/Gamma(n) at t = n*h (n >= 1) and \\|1 - s*h\\| < 1: the same as the continuous L{t**nu}(s) (checked nu = 0.6, complex s)` |
| 423 | `6e4990b1` | `Rule` | `Nabla fractional-sum kernel` | `N_h{h**(nu-1)*Gamma(n + nu - 1)/(Gamma(nu)*Gamma(n))}(s) = s**(-nu) for nu > 0 and \\|1 - s*h\\| < 1 (n >= 1, t = n*h); this kernel is h_hat_(nu-1)(t, 0) = t^(rising nu-1)/Gamma(nu), the nabla analogue of t**(nu-1)/Gamma(nu)` |
| 424 | `27b39735` | `Rule` | `Atici-Eloe nabla fractional sum theorem (h = 1, base point 0)` | `for (nabla_0^(-nu) f)(t) = (1/Gamma(nu))*sum_(u=1..t) (t - u + 1)^(rising nu-1)*f(u), where t^(rising m) = Gamma(t + m)/Gamma(t): N_0{nabla_0^(-nu) f}(s) = s**(-nu)*N_0{f}(s), s**(-nu) principal branch (checked nu = 0.55)` |
| 425 | `d4cf648a` | `Rule` | `Riemann-Liouville nabla derivative (order 0 < nu < 1, h = 1, base point 0)` | `nabla_0^nu f = nabla(nabla_0^(-(1-nu)) f): N_0{nabla_0^nu f}(s) = s**nu*N_0{f}(s) exactly, with no initial term because (nabla_0^(-(1-nu)) f)(0) = 0 (empty sum); checked nu = 0.6` |
| 426 | `bc28dd0c` | `Rule` | `Caputo nabla derivative (order 0 < nu < 1, h = 1, base point 0)` | `nabla_0^nu(C) f = nabla_0^(-(1-nu)) (nabla f): N_0{.}(s) = s**nu*N_0{f}(s) - s**(nu-1)*f(0); the initial value enters with the lower power s**(nu - 1) (checked nu = 0.6)` |
| 427 | `913e1242` | `Rule` | `Delta fractional sum theorem (Atici-Eloe)` | `for the delta fractional sum (Delta_a^(-nu) f)(t) = (1/Gamma(nu))*sum_(s=a)^(t-nu) (t - sigma(s))^(falling nu-1)*f(s), the base point shifts: L_(a+nu){Delta_a^(-nu) f}(s) = s**(-nu)*L_a{f}(s) with the delta transform L_a{f}(s) = sum_(k>=0) f(a + k)/(1 + s)**(k+1) and t^(falling m) = Gamma(t + 1)/Gamma(t + 1 - m) (textbook statement, h = 1; not machine-checked here)` |
| 428 | `e511f22a` | `Rule` | `Asymptotics of the Grunwald-Letnikov weights: g_k(nu) ~ k**(-nu-1)/Gamma(-nu) as k` | `inf (nu not a non-negative integer): the weights decay algebraically, so the memory of a fractional difference is long; for 0 < nu < 1 they are negative for k >= 1 and sum_(k>=0) g_k = 0 (checked nu = 0.6, 1.4, -0.7)` |
| 429 | `4fd62806` | `Rule` | `Sign pattern of the weights for 0 < nu < 1: g_0 = 1 and g_k < 0 for all k >= 1, sum_(k=0..K) g_k = -sum_(k>K) g_k` | `0 like K**(-nu)/Gamma(1 - nu); the fractional difference is an M-matrix type operator (positive diagonal, negative off-diagonals) which is the basis of its stability (checked nu = 0.6)` |
| 430 | `974219b4` | `Rule` | `Discrete Mittag-Leffler sequence: the solution of the forced GL equation nabla^nu y = lambda*y + delta[n] (h = 1, causal) has generating function sum y_n*w**n = 1/((1 - w)**nu - lambda) and equals y_n = sum_(k>=0) lambda**k*binom(n + nu*(k + 1) - 1, n) = sum_(k>=0) lambda**k*Gamma(n + nu*(k+1))/(Gamma(nu*(k+1))*Gamma(n + 1)) for \\|lambda\\| < 1; as h` | `0 with t = n*h it tends to t**(nu-1)*E_(nu,nu)(lambda*t**nu) (checked series against the recursion)` |
| 431 | `99c034c9` | `Rule` | `Continuous Mittag-Leffler limit pair: L{t**(beta-1)*E_(alpha,beta)(lambda*t**alpha)}(s) = s**(alpha-beta)/(s**alpha - lambda) for Re(s) > \\|lambda\\|**(1/alpha) (Re(alpha), Re(beta) > 0); the lattice transform of the discrete Mittag-Leffler sequence reproduces it for h` | `0 because ((1 - w)/h)**nu -> s**nu (textbook statement, cross-reference Laplace catalog)` |
| 432 | `2e0f007a` | `Rule` | `Two-parameter Mittag-Leffler generating pair` | `x_n = a**n/Gamma(alpha*n + beta) has L_h{x}(s) = h*E_(alpha,beta)(a*e**(-s*h)), Re(alpha) > 0, all s (E_(alpha,beta)(z) = sum_(k>=0) z**k/Gamma(alpha*k + beta) entire); alpha = 1, beta = 1 gives exp` |
| 433 | `d9d447ff` | `Rule` | `Stability of the implicit GL scheme for the fractional relaxation equation` | `nabla_h^nu y = -lambda*y (lambda > 0, 0 < nu < 1) discretised by the backward GL difference gives y_n = -(sum_(k>=1) g_k*y_(n-k))/(1 + lambda*h**nu): positive and monotonically decreasing for every h > 0 (unconditional stability since g_k < 0 and sum g_k = -1 + o(1)); checked lambda = 2, nu = 0.6, h = 1` |
| 434 | `93eb5341` | `Rule` | `Order of accuracy of the GL scheme` | `the backward GL difference approximates the Riemann-Liouville derivative with error O(h) for smooth f vanishing at 0; shifted GL formulas and the Lubich fractional linear multistep (convolution quadrature) weights, generated by (delta(w))**nu with delta the characteristic function of a stable method (delta(w) = sum_(j=1..p) (1 - w)**j/j gives order p up to 6), raise the order to p` |


#### P11.C02 Fractional Laplace-type transforms on time scales and generalised exponential functions  (leaves 435..437, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 435 | `41d95536` | `Rule` | `Symbols of fractional operators under the Hilger maps` | `delta and nabla transforms give the order-nu symbol s**nu (Atici-Eloe convention) while the sum-form backward GL operator has the symbol ((1 - e**(-s*h))/h)**nu; under the nabla map s_* = -Log(1 - s*h)/h the two coincide exactly, ((1 - e**(-s_* h))/h) = s, and under the delta map s_* = Log(1 + s*h)/h the forward symbol (e**(s_* h) - 1)/h = s is exact` |
| 436 | `7156fb44` | `Rule` | `Time-scale fractional integral` | `on a time scale T the Riemann-Liouville integral of order nu is I^nu f(t) = integral_0^t h_(nu-1)(t, sigma(tau))*f(tau) Delta tau with generalised monomials h_(nu-1); its Laplace transform is z**(-nu)*L{f}(z) (Bastos-Mozyrska-Torres, Davis et al. transform); on hZ the monomials h_(nu-1) are Gamma-quotients of falling factorials` |
| 437 | `a161a246` | `Rule` | `Fractional exponential on hZ` | `the solution of the delta fractional equation D**nu y = lambda*y has the transform s**(nu - 1)/(s**nu - lambda) (Caputo-type initial value), the discrete Mittag-Leffler function E_(nu,1) of the time-scale type; for nu = 1 it reduces to e_lambda(t, 0) with transform 1/(s - lambda)` |


### Part P12 — DISCRETISATION MAPS BETWEEN THE s-PLANE AND THE z-PLANE  (leaves 438..467)


#### P12.C01 Substitution maps s -> z (rational approximations of z = e**(s*h))  (leaves 438..467, 30 leaves)

| ord | key | kind | expression | formula, order and stability behaviour |
|---:|:---|:---|:---|:---|
| | | | **Euler, trapezoidal and theta maps** | |
| 438 | `511abb3e` | `Row` | `forward Euler (delta transform map)` | `s = (z - 1)/h, z = 1 + s*h; first order; maps the left half-plane onto the half-plane Re(z) < 1 so stability is lost (stable only inside the Hilger disc \\|1 + s*h\\| < 1); equals the delta transform variable` |
| 439 | `c8af8e28` | `Row` | `backward Euler (nabla transform map)` | `s = (z - 1)/(h*z), z = 1/(1 - s*h); first order; \\|z\\| < 1 iff \\|1 - s*h\\| > 1 (the exterior of the disc of radius 1/h about 1/h, which contains the whole left half-plane): A-stable and L-stable, but it also maps some unstable s-poles inside the unit disc (numerical damping)` |
| 440 | `256fe77f` | `Row` | `trapezoidal rule / Tustin / bilinear` | `s = (2/h)*(z - 1)/(z + 1), z = (1 + s*h/2)/(1 - s*h/2); second order, A-stable: Re(s) < 0 <=> \\|z\\| < 1 exactly, but not L-stable (z -> -1 as s -> -inf)` |
| 441 | `27b69aba` | `Row` | `theta method` | `s = (z - 1)/(h*(theta*z + 1 - theta)), z = (1 + (1 - theta)*h*s)/(1 - theta*h*s) for theta in [0, 1]; theta = 0 forward Euler, 1/2 Tustin, 1 backward Euler; A-stable iff theta >= 1/2; second order only for theta = 1/2 (checked A-stability for theta in {0.5, 0.6, 0.8, 1} and failure for theta = 0.3)` |
| 442 | `0d816b3a` | `Row` | `Al-Alaoui (mixed Euler-trapezoid) map` | `s = (8/(7*h))*(z - 1)/(z + 1/7), z = (8 + s*h)/(8 - 7*s*h) (the integrator 1/s -> (h/8)*(7*z + 1)/(z - 1) is the convex combination 1/4 trapezoidal + 3/4 backward-Euler rule, which improves the magnitude fit of the differentiator); maps Re(s) < 0 into the unit disc (checked)` |
| 443 | `e4509acc` | `Row` | `error of the map for a scalar pole (local expansion)` | `with x = p*h: exact e**x; forward 1 + x (R - e**x = -x**2/2), backward 1/(1 - x) (+x**2/2), Tustin (1 + x/2)/(1 - x/2) (+x**3/12), Pade [2/2] (1 + x/2 + x**2/12)/(1 - x/2 + x**2/12) (-x**5/720): global error orders 1, 1, 2, 4 for the discretised system` |
| 444 | `e8c7b5d7` | `Row` | `Pade map of e**x (diagonal)` | `the diagonal Pade approximant R_(m,m)(x) = P_m(x)/P_m(-x) with P_m(x) = sum_(j=0..m) ((2m - j)!*m!/((2m)!*j!*(m - j)!))*x**j is A-stable of order 2m with e**x - R_(m,m)(x) = (-1)**m*(m!)**2/((2m)!*(2m+1)!)*x**(2m+1) + ...; m = 1 is Tustin, m = 2 gives the fourth-order map above (checked for m = 1, 2, 3)` |
| | | | **Exact and signal-invariant maps** | |
| 445 | `7903710d` | `Row` | `exact (matched/pole-invariant) map` | `z = e**(s*h) for every pole and zero: stability preserved (Re(s) < 0 <=> \\|z\\| < 1); infinite many s-plane poles s_k = p + 2*pi*i*k/h fold onto one z-pole; used by matched-Z and impulse-invariant designs; not a rational function of s so it cannot map a rational H(s) to a rational H(z) without a design rule` |
| | | | **Impulse-invariant, step-invariant (ZOH) and ramp-invariant (FOH) designs** | |
| 446 | `7eb41864` | `Row` | `impulse invariance` | `H(z) = h*sum_k A_k/(1 - e**(p_k*h)*z**(-1)) for H_c(s) = sum_k A_k/(s - p_k) (simple poles), samples h[n] = h*h_c(n*h); poles z_k = e**(p_k*h); frequency response H(e**(i*Omega*h)) = sum_m H_c(i*Omega + 2*pi*i*m/h) + h*h_c(0+)/2 (aliasing sum); h*h_c(0+) = h*sum A_k term must be corrected by -h*sum(A_k)/2 when h_c jumps at 0 (checked series vs closed form)` |
| 447 | `fa3c912c` | `Row` | `corrected impulse invariance (jump at t = 0)` | `H(z) = h*sum_k A_k/(1 - e**(p_k*h)*z**(-1)) - (h/2)*sum_k A_k; then H(e**(i*Omega*h)) = sum_(m in Z) H_c(i*(Omega + 2*pi*m/h)) exactly (symmetric sum), the half-sample term cancels the jump asymmetry (checked for 1/(s + 1))` |
| 448 | `147323dc` | `Row` | `step invariance (ZOH) of G = 1/(s + a)` | `H(z) = (1 - z**(-1))*Z{L**(-1){G(s)/s}(n*h)} = (1 - e**(-a*h))/(a*(z - e**(-a*h))); DC gain H(1) = 1/a = G(0); same pole e**(-a*h) as impulse invariance but a different zero structure (checked)` |
| 449 | `ab69293d` | `Row` | `ramp invariance (triangle hold, FOH) of G = 1/(s + a)` | `H(z) = ((z - 1)**2/(h*z))*Z{L**(-1){G(s)/s**2}(n*h)} = ((g0 - g1) + g1*z)/(z - e**(-a*h)) with g0 = (1 - e**(-a*h))/a, g1 = 1/a - (1 - e**(-a*h))/(a**2*h); the input is the piecewise-linear interpolant (non-causal, uses u_(n+1)); checked against the closed form` |
| 450 | `7a6fd787` | `Row` | `the integrator 1/s under each rule` | `ZOH: h/(z - 1) (= forward Euler); FOH: h*(z + 1)/(2*(z - 1)) (= Tustin); corrected impulse invariance: h*z/(z - 1) - h/2 = h*(z + 1)/(2*(z - 1)) (= Tustin); uncorrected impulse invariance: h*z/(z - 1) (= backward Euler); checked` |
| 451 | `52c674f8` | `Row` | `frequency response of the zero-order hold` | `H_zoh(s) = (1 - e**(-s*h))/s, H_zoh(i*Omega) = h*sinc(Omega*h/(2*pi))*e**(-i*Omega*h/2) (sinc(x) = sin(pi*x)/(pi*x)): magnitude 2*sin(Omega*h/2)/Omega, a delay of h/2, droop 3.9 dB at the Nyquist frequency Omega = pi/h` |
| | | | **Matched-Z, pole-zero matching and prewarped Tustin** | |
| 452 | `c999ac76` | `Row` | `matched-Z (pole-zero matching) with DC gain match` | `H(z) = k_d*prod_i (1 - e**(xi_i*h)*z**(-1))/prod_j (1 - e**(p_j*h)*z**(-1)) for H(s) = k_a*prod (s - xi_i)/prod (s - p_j); k_d = H(0)*prod (1 - e**(p_j*h))/prod (1 - e**(xi_i*h)) forces H(z = 1) = H(s = 0); zeros at infinity may be placed at z = -1 (Nyquist) when the relative degree is positive; checked k_d for H(s) = 2*(s + 1)/((s + 2)*(s + 3)), h = 0.25` |
| 453 | `62ba052a` | `Row` | `Tustin with prewarping at omega_0` | `s = K*(z - 1)/(z + 1) with K = omega_0/tan(omega_0*h/2): then H_d(e**(i*omega_0*h)) = H_c(i*omega_0) exactly (magnitude and phase), and the frequency map is Omega_a = (omega_0/tan(omega_0*h/2))*tan(Omega_d*h/2); K -> 2/h as omega_0*h -> 0 (checked)` |
| 454 | `7414b082` | `Row` | `Tustin frequency warping` | `Omega_a = (2/h)*tan(Omega_d*h/2) maps Omega_d in (-pi/h, pi/h) one-to-one onto the whole real axis; Omega_d = (2/h)*arctan(Omega_a*h/2); the relative frequency error is (Omega_d*h)**2/12 for small Omega_d*h` |
| | | | **State-space discretisations (A, B, C, D) checked against the transfer function** | |
| 455 | `ac759802` | `Row` | `forward Euler state space` | `A_d = I + h*A, B_d = h*B, C_d = C, D_d = D; transfer function H_c((z - 1)/h) exactly (checked on a 2x2 system)` |
| 456 | `d6868bb8` | `Row` | `backward Euler state space` | `x_(k+1) = (I - h*A)**(-1)*(x_k + h*B*u_(k+1)): A_d = (I - h*A)**(-1), B_d = h*(I - h*A)**(-1)*B acting on u_(k+1) (transfer D + z*C*(z*I - A_d)**(-1)*B_d = H_c((z - 1)/(h*z))); a causal realisation shifts the input (checked)` |
| 457 | `e4ce46a8` | `Row` | `Tustin (bilinear) state space` | `A_d = (I - h*A/2)**(-1)*(I + h*A/2), B_d = sqrt(h)*(I - h*A/2)**(-1)*B, C_d = sqrt(h)*C*(I - h*A/2)**(-1), D_d = D + (h/2)*C*(I - h*A/2)**(-1)*B; transfer function exactly H_c((2/h)*(z - 1)/(z + 1)) (checked on a 2x2 system)` |
| 458 | `1f2efb90` | `Row` | `exact ZOH state space` | `A_d = e**(A*h), B_d = (integral_0^h e**(A*tau) dtau)*B = A**(-1)*(A_d - I)*B (A invertible), C_d = C, D_d = D: reproduces the sampled step response exactly, H_d(z) = (1 - z**(-1))*Z{step response of H_c} (checked on a 2x2 system)` |
| 459 | `76f66f40` | `Row` | `delta-operator form of the exact discretisation` | `A_delta = (e**(A*h) - I)/h, B_delta = A**(-1)*(e**(A*h) - I)*B/h with delta = (z - 1)/h: same transfer function as the ZOH state space, H(delta) = C*(delta*I - A_delta)**(-1)*B_delta + D, but A_delta -> A and B_delta -> B as h -> 0 (well conditioned for fast sampling, unlike A_d -> I) (checked)` |
| 460 | `9dcd518b` | `Row` | `Pade correspondence of the state matrix` | `Tustin A_d is the [1/1] Pade approximant of e**(A*h) (error O(h**3)), backward Euler the [0/1] and forward Euler the [1/0]; higher Pade [m/m] approximants give fourth, sixth, ... order discretisations at the cost of a linear solve with a degree-m polynomial in A*h (checked [1/1] error for the 2x2 example)` |
| 461 | `c418894f` | `Row` | `discretised process noise (Van Loan)` | `Q_d = integral_0^h e**(A*tau)*Q*e**(A**T*tau) dtau for x' = A*x + w with continuous white noise intensity Q; scalar case A = -a: Q_d = Q*(1 - e**(-2*a*h))/(2*a) (checked by quadrature); computed in one step as the blocks of exp([[-A, Q], [0, A**T]]*h)` |
| | | | **Stability preservation and A-/L-stability of the maps** | |
| 462 | `60889303` | `Row` | `A-stability and L-stability` | `a one-step map z = R(h*lambda) is A-stable if \\|R(x)\\| <= 1 for Re(x) <= 0, L-stable if also R(x) -> 0 as x -> -inf: backward Euler R = 1/(1 - x) is L-stable; Tustin R = (1 + x/2)/(1 - x/2) is A-stable with R(-inf) = -1 (undamped oscillation of stiff modes, "ringing"); forward Euler is not A-stable (needs \\|1 + x\\| <= 1)` |
| 463 | `07634076` | `Row` | `exact map preserves everything` | `z = e**(s*h) maps stable (Re(s) < 0), marginally stable and unstable poles to the corresponding disc regions with the same decay rates e**(Re(s)*h) per sample, hence preserves the damping ratio zeta of every mode (the other maps change it: Tustin damping of a mode with Omega*h not small differs)` |
| 464 | `f9eea693` | `Row` | `Tustin changes the frequency of a mode` | `a pole p = -alpha + i*Omega is mapped to z with phase 2*arctan(Omega*h/2)-type warping and modulus < 1, so the sampled frequency differs from Omega*h by about (Omega*h)**3/12 and the damping ratio is not preserved (checked for p = -0.5 + 5i, h = 0.2)` |
| | | | **Time-scale correspondences between the transforms** | |
| 465 | `45467862` | `Row` | `delta transform = forward-Euler z-transform` | `L_Delta{f}(s) = (h/z)*X(z) at z = 1 + s*h (the forward Euler map): the delta Laplace variable is the forward-Euler image of the Z variable, X(z)/z being the sampled-data resolvent kernel (checked)` |
| 466 | `e9ba5dd6` | `Row` | `nabla transform = backward-Euler z-transform` | `N_h{f}(s) = (h/(1 - s*h))*(X(z) - f(0)) at z = 1/(1 - s*h), i.e. s = (z - 1)/(h*z) (backward Euler) (checked)` |
| 467 | `0911e1db` | `Row` | `exact map versus the Euler maps` | `the sum-form transform uses z = e**(s*h) (exact), the delta transform z = 1 + s*h (forward Euler), the nabla transform z = 1/(1 - s*h) (backward Euler); Tustin z = (1 + s*h/2)/(1 - s*h/2) has no time-scale transform of its own; all four agree to first order z = 1 + s*h + O(h**2)` |


### Part P13 — LAPLACE-STIELTJES, GENERATING-FUNCTION AND PROBABILITY-GENERATING FORMS ON LATTICES  (leaves 468..494)


#### P13.C01 Laplace-Stieltjes transforms of lattice random variables (X = h*N, P(N = n) = p_n)  (leaves 468..485, 18 leaves)

| ord | key | kind | expression | E[e**(-s*h*N)] with w = e**(-s*h) and parameters |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 468 | `0d4aaec0` | `Rule` | `Definition` | `E[e**(-s*X)] = sum_(n>=0) p_n*e**(-s*n*h) = P(e**(-s*h)) (probability generating function at w = e**(-s*h)) = (1/h)*L_h{p}(s) for the lattice transform with weights p_n; defined and analytic for Re(s) > 0 and often for Re(s) > -rho, always \\|E[e**(-s*X)]\\| <= 1 on Re(s) >= 0` |
| 469 | `378ad41e` | `Rule` | `Sum of independent lattice variables` | `X1 + X2 (independent, same lattice step h): E[e**(-s*(X1+X2))] = E[e**(-s*X1)]*E[e**(-s*X2)]; the distribution of the sum is the discrete convolution p * q, the product of the generating functions` |
| 470 | `badc9f27` | `Rule` | `Moments from derivatives at s = 0` | `E[N] = -d/ds E[e**(-s*N)] at s = 0 = P'(1), E[N**2] = d**2/ds**2 E[e**(-s*N)] at s = 0, Var(N) = P''(1) + P'(1) - P'(1)**2 (w = e**(-s)); checked mean = variance = lambda for Poisson` |
| | | | **Standard lattice distributions** | |
| 471 | `ea4abcc2` | `Row` | `Poisson(lambda)` | `exp(lambda*(w - 1)), all s` |
| 472 | `28066126` | `Row` | `geometric on {0, 1, ...}: P(N = n) = (1 - p)*p**n` | `(1 - p)/(1 - p*w), Re(s*h) > ln(p)` |
| 473 | `aff0af55` | `Row` | `geometric on {1, 2, ...}: P(N = n) = (1 - p)*p**(n-1)` | `(1 - p)*w/(1 - p*w) (mean 1/(1 - p))` |
| 474 | `e7bf35e5` | `Row` | `binomial(N0, p)` | `(1 - p + p*w)**N0, all s` |
| 475 | `fa48fb0d` | `Row` | `negative binomial: P(N = n) = binom(n + r - 1, n)*p**r*q**n (q = 1 - p)` | `(p/(1 - q*w))**r` |
| 476 | `ecf57fa8` | `Row` | `logarithmic (log-series) distribution: P(N = n) = -q**n/(n*ln(1 - q)), n >= 1` | `ln(1 - q*w)/ln(1 - q)` |
| 477 | `a5aa3fa5` | `Row` | `discrete uniform on {0, ..., N0 - 1}` | `(1 - w**N0)/(N0*(1 - w)), all s` |
| 478 | `acc8cc62` | `Row` | `zeta (Zipf) distribution: P(N = n) = n**(-a)/zeta(a), n >= 1, a > 1` | `Li_a(w)/zeta(a), Re(s*h) >= 0` |
| 479 | `0c08feeb` | `Row` | `Skellam-type difference of two Poissons (two-sided): N = N1 - N2` | `exp(lambda_1*(w - 1) + lambda_2*(1/w - 1)), all s with w != 0; two-sided strip is the whole plane` |
| | | | **Compound, mixed and shifted laws** | |
| 480 | `11bda71c` | `Row` | `compound Poisson S = X_1 + ... + X_N (N Poisson(lambda), X_i iid with pgf Phi)` | `exp(lambda*(Phi(w) - 1)); the masses follow the Panjer recursion n*p_n = lambda*sum_(j=1..n) j*f_j*p_(n-j) (checked for geometric X)` |
| 481 | `fbbcb179` | `Row` | `random sum S = X_1 + ... + X_N with general N-pgf P_N and iid X-pgf Phi` | `P_N(Phi(w)) (composition of generating functions); mean E[N]*E[X], variance E[N]*Var(X) + Var(N)*E[X]**2` |
| 482 | `cf69ecb4` | `Row` | `mixture sum_j pi_j*(law j)` | `sum_j pi_j*E_j[e**(-s*X)] (linearity of the transform in the law)` |
| 483 | `a081988e` | `Row` | `shifted law N + k` | `w**k*P(w); the delay rule: L_h{p_(n-k)} = e**(-s*k*h)*L_h{p}` |
| 484 | `89f01c17` | `Row` | `thinned law (binomial thinning with probability p)` | `P(1 - p + p*w) (each unit retained independently); Poisson(lambda) thinned is Poisson(p*lambda)` |
| 485 | `75a22124` | `Row` | `size-biased and equilibrium (stationary-excess) laws` | `size-biased: w*P'(w)/P'(1); equilibrium law P(M = n) = P(N > n)/E[N]: generating function (1 - P(w))/(E[N]*(1 - w))` |


#### P13.C02 Discretisation of continuous laws and discrete-time queues, branching and renewal  (leaves 486..494, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 486 | `503d0a09` | `Rule` | `Lattice (floor) discretisation of an exponential: T ~ Exp(lambda), N = floor(T/h): P(N = n) = e**(-lambda*n*h)*(1 - e**(-lambda*h)) geometric with p = e**(-lambda*h); E[e**(-s*h*N)] = (1 - e**(-lambda*h))/(1 - e**(-(s + lambda)*h))` | `lambda/(s + lambda) as h -> 0 (checked)` |
| 487 | `2d3120f1` | `Rule` | `Ceiling discretisation` | `N = ceil(T/h): geometric on {1, 2, ...}: E[e**(-s*h*N)] = (1 - e**(-lambda*h))*e**(-s*h)/(1 - e**(-(s + lambda)*h)); the exact transform lies between the floor and ceiling versions (E[e**(-s*floor)] >= E[e**(-s*T)] >= E[e**(-s*ceil)] for real s >= 0)` |
| 488 | `c7b04431` | `Rule` | `M/M/1 stationary queue length` | `pi_n = (1 - rho)*rho**n (0 <= rho < 1) has transform (1 - rho)/(1 - rho*e**(-s)), mean rho/(1 - rho); the lattice step is one customer (checked mean)` |
| 489 | `bd62f602` | `Rule` | `Galton-Watson branching process` | `offspring pgf f(w) = sum p_k*w**k; Z_n has pgf f_n = f o f o ... o f (n times), f_(n+1) = f(f_n); extinction probability q = lim f_n(0) is the smallest non-negative root of f(q) = q (q = 1 iff mean offspring <= 1); Poisson(1.5) offspring gives q = 0.4175 (checked by iteration)` |
| 490 | `3ea5adf3` | `Rule` | `Discrete renewal sequence: u_n = P(renewal at time n) satisfies U(w) = 1/(1 - F(w)) with F the generating function of the inter-renewal law; the renewal theorem u_n` | `1/E[T] (aperiodic, E[T] < inf) is the final value theorem (1 - w)*U(w) -> 1/F'(1) as w -> 1 (checked U = 1/(1 - F))` |
| 491 | `a78ba60c` | `Rule` | `First-passage generating function of a simple random walk` | `steps +1 with probability p and -1 with probability q = 1 - p; the first-passage time to +1 has pgf G(w) = (1 - sqrt(1 - 4*p*q*w**2))/(2*q*w) solving G = p*w + q*w*G**2 (checked); P(ever hit +1) = G(1) = min(1, p/q)` |
| 492 | `c9664d8e` | `Rule` | `Discrete phase-type distribution` | `absorption time N >= 1 of a finite Markov chain with substochastic transient matrix T and exit vector t = (I - T)*1: P(N = n) = alpha*T**(n-1)*t, pgf alpha*(I - w*T)**(-1)*w*t, rational in w of degree <= dim T (checked on a 2-state example); the s-plane poles are Log(1/eig(T))/h-type lattice poles` |
| 493 | `8577948b` | `Rule` | `Probability generating function of a Markov chain hitting time` | `for a Markov chain with transition matrix P and a target set A, the generating functions h_i(w) = E_i[w**tau] of the hitting time tau satisfy the linear system h_i = w*sum_j P_ij*h_j for i outside A and h_i = 1 for i in A, rational in w; its solution is the lattice transform of the hitting-time law and the derivative at w = 1 gives the mean hitting times (first-step analysis)` |
| 494 | `96a27204` | `Rule` | `Tauberian behaviour of lattice probability transforms` | `for p_n >= 0 with sum p_n = 1: lim_(s->0+) (1 - E[e**(-s*N)])/s = E[N] (finite or infinite), and if p_n ~ n**(-a-1)*L(n) with 0 < a < 1 then 1 - E[e**(-s*N)] ~ Gamma(1 - a)*s**a*L(1/s)/a (Karamata, regularly varying tails)` |


### Part P14 — USES IN SIGNAL PROCESSING AND CONTROL: LATTICE TRANSFORMS OF STANDARD SYSTEMS  (leaves 495..512)


#### P14.C01 Standard digital systems read as lattice transfer functions (z = e**(s*h))  (leaves 495..512, 18 leaves)

| ord | key | kind | expression | impulse response, transfer function and the s-plane reading (checked) |
|---:|:---|:---|:---|:---|
| | | | **Averaging, integrating and comb systems** | |
| 495 | `b7fb8661` | `Row` | `moving average of length N0: y_n = (1/N0)*sum_(k=0..N0-1) u_(n-k)` | `H(z) = (1 - z**(-N0))/(N0*(1 - z**(-1))); zeros at z = e**(2*pi*i*k/N0), k = 1..N0-1, i.e. s = 2*pi*i*k/(N0*h) (and every translate by 2*pi*i/h); DC gain 1` |
| 496 | `e8d8d43e` | `Row` | `leaky integrator (one-pole low-pass) y_n = a*y_(n-1) + (1 - a)*u_n` | `H(z) = (1 - a)/(1 - a*z**(-1)), pole z = a, i.e. s = ln(a)/h; time constant tau = -h/ln(a); cut-off Omega_c = arccos((4*a - 1 - a**2)/(2*a))/h for the -3 dB point (0 < a < 1)` |
| 497 | `8f8b5d89` | `Row` | `accumulator (discrete integrator) y_n = y_(n-1) + u_n` | `H(z) = 1/(1 - z**(-1)) = z/(z - 1), pole at s = 0 (and 2*pi*i*k/h): marginally stable, unbounded for constant input; forward-Euler integrator is h/(z - 1)` |
| 498 | `f2924a5d` | `Row` | `first difference (backward) y_n = u_n - u_(n-1)` | `H(z) = 1 - z**(-1), frequency response 2*i*sin(Omega*h/2)*e**(-i*Omega*h/2): zero at s = 0, magnitude 2*sin(Omega*h/2) ~ Omega*h (differentiator for Omega*h << 1)` |
| 499 | `c145e8d0` | `Row` | `feedback comb y_n = u_n + a*y_(n-D)` | `H(z) = 1/(1 - a*z**(-D)), D poles at z**D = a, i.e. equally spaced s-poles s = (ln(a) + 2*pi*i*k)/(D*h) for k = 0..D-1 (repeated every 2*pi/h); resonant peaks at Omega = 2*pi*k/(D*h)` |
| 500 | `15f88b1f` | `Row` | `CIC filter of order Nst and rate change R: H(z) = ((1 - z**(-R))/(1 - z**(-1)))**Nst` | `impulse response = Nst-fold convolution of R ones; zeros of order Nst at z = e**(2*pi*i*k/R) (k = 1..R-1), DC gain R**Nst, bit growth Nst*log2(R) (checked convolution identity)` |
| | | | **Second-order sections, resonators and Goertzel** | |
| 501 | `13f2c989` | `Row` | `two-pole resonator y_n = 2*r*cos(theta)*y_(n-1) - r**2*y_(n-2) + u_n` | `H(z) = 1/(1 - 2*r*cos(theta)*z**(-1) + r**2*z**(-2)), impulse response r**n*sin((n + 1)*theta)/sin(theta); s-poles ln(r)/h +- i*theta/h (+ 2*pi*i*k/h); bandwidth (-3 dB) ~ -2*ln(r)/h for r near 1` |
| 502 | `d9890d89` | `Row` | `Goertzel recursion for the DFT bin k of N0 samples` | `s_n = u_n + 2*cos(2*pi*k/N0)*s_(n-1) - s_(n-2); X[k] = s_(N0-1)*e**(i*2*pi*k/N0) - s_(N0-2) up to a unimodular factor (here: \\|y\\| = \\|X[k]\\| checked); transfer 1/(1 - 2*cos(theta)*z**(-1) + z**(-2)) has poles on the unit circle exactly at the lattice frequencies s = +-i*2*pi*k/(N0*h)` |
| 503 | `7ae7b57a` | `Row` | `biquad y_n = b0*u_n + b1*u_(n-1) + b2*u_(n-2) - a1*y_(n-1) - a2*y_(n-2)` | `H(z) = (b0 + b1*z**(-1) + b2*z**(-2))/(1 + a1*z**(-1) + a2*z**(-2)); step response tends to H(1) = (b0 + b1 + b2)/(1 + a1 + a2) when stable (final value theorem; checked); stable iff 1 + a1 + a2 > 0, 1 - a1 + a2 > 0, \\|a2\\| < 1` |
| 504 | `6c61d124` | `Row` | `first-order all-pass H(z) = (z**(-1) - a)/(1 - a*z**(-1)) (real \\|a\\| < 1)` | `unit magnitude on \\|z\\| = 1, pole at a and zero at 1/a (reflection about the unit circle), phase 2*arctan-type delay; the s-plane pole s_p = ln(a)/h and zero s_z = -ln(a)/h are mirror images in the imaginary axis` |
| | | | **Analogue prototypes realised on the lattice** | |
| 505 | `cd741db0` | `Row` | `RC low-pass 1/(1 + R*C*s), exact ZOH discretisation` | `H(z) = (1 - a)/(z - a) with a = e**(-h/(R*C)); equals the leaky integrator above with the delay z**(-1) (checked); bilinear version (1 + z**(-1))/((1 + 2*R*C/h) + (1 - 2*R*C/h)*z**(-1))` |
| 506 | `39a63dd1` | `Row` | `second-order analogue prototype omega_0**2/(s**2 + 2*zeta*omega_0*s + omega_0**2): ZOH-equivalent poles` | `z-poles r*e**(+-i*theta) with r = e**(-zeta*omega_0*h), theta = omega_0*sqrt(1 - zeta**2)*h (exact map of the s-poles); zeros from the sampling formula (one sampling zero for relative degree 2)` |
| | | | **Control-oriented lattice facts** | |
| 507 | `829c95af` | `Row` | `scalar deadbeat controller` | `for x_(n+1) = a*x_n + b*u_n the feedback u_n = -(a/b)*x_n gives the closed-loop pole z = 0 (state zero after one step); in s-plane terms the pole is at Re(s) -> -inf` |
| 508 | `495a8526` | `Row` | `sample-time dependence of the sampled pole` | `the sampled pole of a continuous mode p is z = e**(p*h): as h -> 0, z -> 1 so the pole cluster near z = 1 produces ill-conditioning in the z-domain coefficients; the delta variable (z - 1)/h or the lattice variable s keeps pole locations O(1)` |
| 509 | `760865b5` | `Row` | `Shannon aliasing in sampled-data loops` | `a continuous disturbance at frequency Omega appears at the aliased frequency Omega - 2*pi*round(Omega*h/(2*pi))/h in the sampled loop; the lattice transfer function of the loop cannot attenuate it, so an analogue anti-aliasing filter with stop-band edge below 2*pi/h - Omega_max is required (cross-reference sampling theorem catalog)` |
| 510 | `af0d9246` | `Row` | `Sampling delay and ZOH delay of h/2` | `the ZOH contributes the phase -Omega*h/2 and a gain 2*sin(Omega*h/2)/(Omega*h); adding the one-sample computation delay z**(-1) gives total phase lag 1.5*Omega*h at low frequency: the loop crossover must satisfy Omega_c*h << 1 for the continuous-design margins to survive (rule of thumb h <= 0.1/Omega_c to 0.3/Omega_c)` |
| 511 | `1c9967ec` | `Row` | `pure delay of d samples` | `z**(-d) = e**(-s*d*h): the lattice transform has the exact delay symbol; unlike the continuous transfer e**(-s*tau) it is rational in z (delay is a finite-dimensional system), so the Smith predictor on the lattice uses z**(-d) exactly` |
| 512 | `572e9701` | `Row` | `Kalman filter steady state (scalar)` | `for x_(n+1) = a*x_n + w_n (variance q), y_n = x_n + v_n (variance r): the steady-state prediction variance P solves P = a**2*P*r/(P + r) + q and the gain K = P/(P + r); the estimator pole is a*(1 - K) (inside the unit disc for \\|a\\| <= 1 and q, r > 0; checked by iteration for a = 0.9, q = 0.2, r = 0.5)` |


### Part P15 — SAMPLED CONTINUOUS FUNCTIONS (ALIASING SUMS) AND TWO-SIDED LATTICE PAIRS  (leaves 513..532)


#### P15.C01 Aliasing sums: L_h{f}(s) = sum_k F_c(s + 2*pi*i*k/h) + h*f(0+)/2 for causal f (symmetric summation)  (leaves 513..521, 9 leaves)

| ord | key | kind | expression | lattice transform in closed form and its aliasing-sum representation (checked) |
|---:|:---|:---|:---|:---|
| | | | **Elementary exponentials and powers** | |
| 513 | `114d53b2` | `Row` | `e**(-a*t) <-> 1/(s + a)` | `h/(1 - e**(-(s + a)*h)) = sum_k 1/(s + a + 2*pi*i*k/h) + h/2` |
| 514 | `1e46c1ca` | `Row` | `t*e**(-a*t) <-> 1/(s + a)**2` | `h**2*x/(1 - x)**2 = h**2/(4*sinh((s + a)*h/2)**2) = sum_k 1/(s + a + 2*pi*i*k/h)**2, x = e**(-(s + a)*h)` |
| 515 | `834fe836` | `Row` | `t**2*e**(-a*t) <-> 2/(s + a)**3` | `h**3*x*(1 + x)/(1 - x)**3 = sum_k 2/(s + a + 2*pi*i*k/h)**3 (symmetric sum; Eulerian polynomial x*(1 + x) in cosech/coth form)` |
| 516 | `ad544a62` | `Row` | `t**3*e**(-a*t) <-> 6/(s + a)**4` | `h**4*x*(1 + 4*x + x**2)/(1 - x)**4 = sum_k 6/(s + a + 2*pi*i*k/h)**4` |
| | | | **Oscillations and damped oscillations** | |
| 517 | `3008f2df` | `Row` | `cos(Omega*t) <-> s/(s**2 + Omega**2)` | `h*(1 - cos(Omega*h)*w)/(1 - 2*cos(Omega*h)*w + w**2) = sum_k F_c(s + 2*pi*i*k/h) + h/2, w = e**(-s*h)` |
| 518 | `12d0987a` | `Row` | `sin(Omega*t) <-> Omega/(s**2 + Omega**2)` | `h*sin(Omega*h)*w/(1 - 2*cos(Omega*h)*w + w**2) = sum_k Omega/((s + 2*pi*i*k/h)**2 + Omega**2) (f(0) = 0)` |
| 519 | `7254973b` | `Row` | `e**(-a*t)*cos(Omega*t) <-> (s + a)/((s + a)**2 + Omega**2)` | `closed form from the damped cosine row; as an aliasing sum the poles of F_c at s = -a +- i*Omega each give a coth-type lattice sum` |
| 520 | `803ee1a1` | `Row` | `sinh(b*t) <-> b/(s**2 - b**2)` | `h*sinh(b*h)*w/(1 - 2*cosh(b*h)*w + w**2), Re(s) > b` |
| | | | **Bessel and special-function inputs** | |
| 521 | `98259166` | `Row` | `J_0(t) <-> 1/sqrt(s**2 + 1)` | `L_h{J_0}(s) = sum_k 1/sqrt((s + 2*pi*i*k/h)**2 + 1) + h/2 (principal branch with Re(sqrt) > 0 on the shifted lines), the lattice transform of the sampled Bessel function; checked by comparing 140 samples with the symmetric sum (K = 4000, tolerance 3e-4)` |


#### P15.C02 Two-sided lattice pairs (bilateral Z-transform in the variable s; strip stated; w = e**(-s*h), z = 1/w)  (leaves 522..532, 11 leaves)

| ord | key | kind | expression | L_h^(II){f}(s) = h*sum_(n in Z) f(n*h)*w**n and strip of convergence |
|---:|:---|:---|:---|:---|
| | | | **Exponentials, bilateral geometric and polynomial-modulated sequences** | |
| 522 | `95edd4e0` | `Row` | `a**abs(n) (0 < a < 1)` | `h*(1 - a**2)/((1 - a*w)*(1 - a/w)), strip ln(a)/h < Re(s) < -ln(a)/h` |
| 523 | `75e28157` | `Row` | `a**abs(n)*cos(theta*n)` | `(h/2)*[1/(1 - a*e**(i*theta)*w) + 1/(1 - a*e**(-i*theta)*w) + (a*e**(i*theta)/w)/(1 - a*e**(i*theta)/w) + (a*e**(-i*theta)/w)/(1 - a*e**(-i*theta)/w)], same strip as a**abs(n) (right part and left part summed separately)` |
| 524 | `29df3095` | `Row` | `n*a**abs(n)` | `h*a*(1 - a**2)*(w - 1/w)/((1 - a*w)**2*(1 - a/w)**2), same strip as a**abs(n) (odd sequence, F(-s) = -F(s) after the substitution w -> 1/w)` |
| 525 | `baf83351` | `Row` | `rectangular window 1 for abs(n) <= M (here M = 4)` | `h*(w**(-M) - w**(M+1))/(1 - w), all s w != 0 (Dirichlet form); on w = e**(-i*theta): h*sin((2M+1)*theta/2)/sin(theta/2)` |
| 526 | `a1c5495c` | `Row` | `triangular window (M - abs(n))/M for abs(n) < M (M = 4)` | `h*((1 - w**M)*(1 - w**(-M)))/(M*(1 - w)*(1 - 1/w)) (Fejer form), all s` |
| 527 | `d498d5d2` | `Row` | `delta[n - k] for every integer k` | `h*e**(-k*s*h), all s (two-sided shift, k negative gives an advance)` |
| 528 | `06ad6e76` | `Row` | `Poisson kernel P_r(theta) = sum_n r**abs(n)*e**(i*n*theta) on the unit circle` | `= (1 - r**2)/(1 - 2*r*cos(theta) + r**2) = L_h^(II){r**abs(n)}(s = i*theta/h)/h; positive kernel, mass 1 (checked as the a**abs(n) row on the unit circle)` |
| | | | **Sequences with algebraic decay and the s-plane strip** | |
| 529 | `bf45ace9` | `Row` | `1/(n**2 + c**2) (c > 0), on the line Re(s) = 0 (w = e**(-i*theta))` | `h*(pi/c)*cosh(c*(pi - theta))/sinh(c*pi) for 0 <= theta <= 2*pi (periodic extension in theta = Omega*h); the strip degenerates to the line Re(s) = 0 (algebraic decay), checked at theta = 1.3, c = 1.1` |
| 530 | `449c0566` | `Row` | `sin(theta_0*n)/(pi*n) (ideal low-pass impulse response, f(0) = theta_0/pi), on Re(s) = 0` | `L_h^(II) = h on \\|theta\\| < theta_0 and 0 on theta_0 < \\|theta\\| <= pi (theta = Omega*h, convergence in L2 only; Gibbs phenomenon for truncations); checked at theta = 0.4 < theta_0 = 1` |
| 531 | `dc00f620` | `Row` | `1 on the whole lattice (two-sided constant)` | `no strip of convergence: h*sum_n w**n converges for no w; as a distribution it equals h*2*pi*delta(theta) comb: L_h^(II){1}(i*Omega) = 2*pi*sum_k delta(Omega - 2*pi*k/h)` |
| 532 | `389fca68` | `Row` | `(-1)**n two-sided` | `distribution: 2*pi*sum_k delta(Omega - pi/h - 2*pi*k/h) (spectral line at the Nyquist frequency), no strip` |


### Part P16 — CALCULUS ON hZ USED BY THE DELTA AND NABLA TRANSFORMS  (leaves 533..552)


#### P16.C01 Derivative rules on hZ (sigma(t) = t + h, rho(t) = t - h)  (leaves 533..538, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 533 | `80105b33` | `Rule` | `Product rule (delta)` | `(f*g)^Delta = f^Delta*g + f^sigma*g^Delta = f*g^Delta + f^Delta*g^sigma, f^sigma(t) = f(t + h) = f + h*f^Delta` |
| 534 | `77a469b7` | `Rule` | `Quotient rule (delta)` | `(f/g)^Delta = (f^Delta*g - f*g^Delta)/(g*g^sigma) for g*g^sigma != 0` |
| 535 | `25d890a7` | `Rule` | `Product rule (nabla)` | `(f*g)^nabla = f^nabla*g + f^rho*g^nabla with f^rho(t) = f(t - h); also = f*g^nabla + f^nabla*g^rho` |
| 536 | `95d9c3d7` | `Rule` | `Delta-nabla relations` | `f^nabla(t) = f^Delta(rho(t)) = f^Delta(t - h) and f^Delta(t) = f^nabla(sigma(t)) = f^nabla(t + h); hence nabla and delta transforms of the same sequence are related by a one-sample shift of the derivative` |
| 537 | `90027af1` | `Rule` | `Leibniz formula (delta)` | `(f*g)^(Delta**n)(t) = sum_(k=0..n) binom(n, k)*f^(Delta**k)(t)*g^(Delta**(n-k))(t + k*h) (checked n = 3)` |
| 538 | `53fcfe3f` | `Rule` | `Explicit k-th difference quotient` | `f^(Delta**k)(t) = h**(-k)*sum_(j=0..k) (-1)**(k-j)*binom(k, j)*f(t + j*h); f^(nabla**k)(t) = h**(-k)*sum_(j=0..k) (-1)**j*binom(k, j)*f(t - j*h)` |


#### P16.C02 Exponential function, trigonometric functions and sums on hZ  (leaves 539..548, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 539 | `9f4036a7` | `Rule` | `Derivative of the exponential` | `e_lambda^Delta = lambda*e_lambda and e_lambda^sigma = (1 + h*lambda)*e_lambda on hZ` |
| 540 | `e951d5e6` | `Rule` | `Circle plus and circle minus` | `lambda oplus mu = lambda + mu + h*lambda*mu, ominus lambda = -lambda/(1 + h*lambda), lambda ominus mu = (lambda - mu)/(1 + h*mu); e_lambda*e_mu = e_(lambda oplus mu), 1/e_lambda = e_(ominus lambda), e_lambda/e_mu = e_(lambda ominus mu)` |
| 541 | `e55f44e0` | `Rule` | `Pythagorean identity on hZ: cos_lambda(t)**2 + sin_lambda(t)**2 = (1 + h**2*lambda**2)**(t/h) = e_(h*lambda**2)(t, 0) for real lambda (equal to 1 only in the limit h` | `0)` |
| 542 | `7682531c` | `Rule` | `Derivatives of cos_lambda and sin_lambda` | `cos_lambda^Delta = -lambda*sin_lambda and sin_lambda^Delta = lambda*cos_lambda exactly (cos_lambda = Re e_(i*lambda), sin_lambda = Im e_(i*lambda) for real lambda; take real and imaginary parts of e_(i*lambda)^Delta = i*lambda*e_(i*lambda))` |
| 543 | `b2700e8c` | `Rule` | `Sum of falling factorials` | `sum_(m=0..N-1) m^(falling k) = N^(falling k+1)/(k+1), i.e. integral_0^(N*h) t^(falling k, step h) Delta t = (N*h)^(falling k+1)/(k+1) (the exact analogue of integral t**k = t**(k+1)/(k+1)); checked k <= 4, N <= 7` |
| 544 | `5c4bc2de` | `Rule` | `Integral of the exponential` | `integral_0^t e_lambda(tau, 0) Delta tau = (e_lambda(t, 0) - 1)/lambda (lambda != 0) and integral_0^t e^_lambda(tau, 0) nabla tau = (e^_lambda(t, 0) - 1)/lambda for the nabla exponential (checked both on hZ)` |
| 545 | `13350641` | `Rule` | `Summation by parts` | `integral_a^b f^sigma*g^Delta Delta t = f(b)*g(b) - f(a)*g(a) - integral_a^b f^Delta*g Delta t, i.e. h*sum_(m) f(t_m + h)*g^Delta(t_m) = [f*g] - h*sum f^Delta(t_m)*g(t_m) (Abel summation)` |
| 546 | `32c6b682` | `Rule` | `Delta-Taylor (Newton forward-difference) formula` | `f(t) = sum_(k=0..t/h) h_k(t, 0)*f^(Delta**k)(0) with h_k(t, 0) = h**k*binom(t/h, k) (finite sum, exact for every f on the lattice; the Taylor series of the time-scale calculus)` |
| 547 | `b2a0348e` | `Rule` | `Discrete Gronwall inequality (delta)` | `if y(t) <= f + integral_0^t p(tau)*y(tau) Delta tau with p >= 0 then y(t) <= f*e_p(t, 0); on hZ with constant p: y_n <= f*(1 + h*p)**n, equality for the equality case (checked)` |
| 548 | `c2a12a5f` | `Rule` | `Bernoulli inequality on hZ` | `(1 + h*lambda)**n >= 1 + n*h*lambda for h*lambda >= -1 (e_lambda(t,0) >= 1 + lambda*t); e_lambda(t, 0) <= e**(lambda*t) for lambda >= 0 and the reverse for -1/h < lambda < 0` |


#### P16.C03 Operator relations behind the transform rules  (leaves 549..552, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 549 | `87f5cf14` | `Rule` | `Shift operator and exponential symbols` | `forward shift S f(t) = f(t + h) has the symbol e**(s*h) in the sum-form transform and 1 + s*h in the delta transform; Delta = (S - I)/h has symbol s in the delta transform and (e**(s*h) - 1)/h in the sum-form transform; the nabla operator nabla = (I - S**(-1))/h has symbol s in the nabla transform and (1 - e**(-s*h))/h in the sum-form transform` |
| 550 | `979fb13f` | `Rule` | `Newton series for the shift` | `S = e**(h*D) = I + h*Delta = (I - h*nabla)**(-1) with D the (formal) derivative: so Delta = (e**(h*D) - 1)/h, nabla = (1 - e**(-h*D))/h, D = (1/h)*Log(1 + h*Delta) = -(1/h)*Log(1 - h*nabla) (Hilger-map formulas for operators)` |
| 551 | `e19671d4` | `Rule` | `Mean value operator and centred difference` | `delta_h f(t) = (f(t + h/2) - f(t - h/2))/h has the sum-form symbol (2/h)*sinh(s*h/2) = s*(1 + (s*h)**2/24 + ...), the averaging operator mu f = (f(t + h/2) + f(t - h/2))/2 the symbol cosh(s*h/2); the bilinear variable (2/h)*tanh(s*h/2) = delta/mu` |
| 552 | `f9381b36` | `Rule` | `Stirling numbers as operator connection constants` | `x**k = sum_j S(k, j)*x^(falling j) and x^(falling k) = sum_j s(k, j)*x**j (signed Stirling numbers of the first kind s(k,j)); consequently (t*Delta)**k-type expressions convert power moments to falling-factorial moments, and the delta-transform of t**k is sum_j S(k,j)*h**(k-j)*j!/s**(j+1)` |


### Part P17 — FURTHER DELTA, NABLA AND q-LATTICE PAIRS AND IDENTITIES  (leaves 553..595)


#### P17.C01 More delta-transform pairs on hZ (z = 1 + s*h, x[n] = f(n*h); L_Delta{f} = (h/z)*X(z))  (leaves 553..571, 19 leaves)

| ord | key | kind | expression | L_Delta{f}(s) and region (\|z\| > R) |
|---:|:---|:---|:---|:---|
| | | | **Steps, windows and polynomial sequences** | |
| 553 | `bc2371b7` | `Row` | `u[n - k] (delayed step, k >= 0; here k = 3)` | `z**(-k)/s = h/(z**k*(z - 1)), \\|z\\| > 1` |
| 554 | `8c952711` | `Row` | `rectangular pulse u[n] - u[n - N0] (N0 = 5)` | `(1 - z**(-N0))/s` |
| 555 | `cdabf1b9` | `Row` | `n**2` | `h*(z + 1)/(z - 1)**3` |
| 556 | `ccabf026` | `Row` | `n**3` | `h*(z**2 + 4*z + 1)/(z - 1)**4` |
| 557 | `d64679f9` | `Row` | `binom(n, 2)` | `h/(z - 1)**3 = 1/(h**2*s**3)` |
| 558 | `7e8b7056` | `Row` | `n*a**n` | `h*a/(z - a)**2` |
| 559 | `c3d214db` | `Row` | `(n + 1)*a**n` | `h*z/(z - a)**2` |
| 560 | `b7f6d72e` | `Row` | `a**n*cos(theta*n)` | `h*(z - a*cos(theta))/(z**2 - 2*a*z*cos(theta) + a**2)` |
| 561 | `37f6f375` | `Row` | `a**n*sin(theta*n)` | `h*a*sin(theta)/(z**2 - 2*a*z*cos(theta) + a**2)` |
| 562 | `b8dbd52c` | `Row` | `Lucas L_n` | `h*(2*z - 1)/(z**2 - z - 1), \\|z\\| > phi` |
| 563 | `4532bf2b` | `Row` | `binom(2n, n)` | `h/(z*sqrt(1 - 4/z)), \\|z\\| > 4 (principal branch)` |
| 564 | `7fc8daa3` | `Row` | `Catalan C_n` | `h*(1 - sqrt(1 - 4/z))/2, \\|z\\| > 4` |
| 565 | `85698ea1` | `Row` | `harmonic numbers H_n` | `h*ln(z/(z - 1))/(z - 1), \\|z\\| > 1` |
| 566 | `8f06f7d2` | `Row` | `1/(n + 1)` | `h*ln(z/(z - 1)), \\|z\\| > 1` |
| 567 | `925bb9de` | `Row` | `a**n/n!` | `(h/z)*exp(a/z), all z != 0` |
| 568 | `d3abf199` | `Row` | `Legendre P_n(x)` | `h/(z*sqrt(1 - 2*x/z + 1/z**2)) (principal branch, \\|z\\| large)` |
| 569 | `04e40d60` | `Row` | `Chebyshev T_n(x)` | `h*(z - x)/(z**2 - 2*x*z + 1)` |
| 570 | `34323c2d` | `Row` | `Chebyshev U_n(x)` | `h*z/(z**2 - 2*x*z + 1)` |
| 571 | `6911a4dd` | `Row` | `Poisson(lambda) probabilities as a sequence` | `(h/z)*exp(lambda*(1/z - 1))` |


#### P17.C02 More nabla-transform pairs on hZ (x = 1 - s*h; N_h{f} = h*sum_(n>=1) f(n*h)*x**(n-1))  (leaves 572..584, 13 leaves)

| ord | key | kind | expression | N_h{f}(s) and region (\|x\|*R < 1) |
|---:|:---|:---|:---|:---|
| | | | **Powers, oscillations and sequences** | |
| 572 | `eb0c3431` | `Row` | `n` | `h/(1 - x)**2 = 1/(h*s**2)` |
| 573 | `cdabf1b9` | `Row` | `n**2` | `h*(1 + x)/(1 - x)**3` |
| 574 | `ccabf026` | `Row` | `n**3` | `h*(1 + 4*x + x**2)/(1 - x)**4` |
| 575 | `7e8b7056` | `Row` | `n*a**n` | `h*a/(1 - a*x)**2` |
| 576 | `281c4efb` | `Row` | `cos(theta*n)` | `h*(cos(theta) - x)/(1 - 2*x*cos(theta) + x**2)` |
| 577 | `7bbe6d3c` | `Row` | `sin(theta*n)` | `h*sin(theta)/(1 - 2*x*cos(theta) + x**2)` |
| 578 | `47fc53f2` | `Row` | `(-1)**n` | `-h/(1 + x)` |
| 579 | `7feae30a` | `Row` | `Fibonacci F_n` | `h/(1 - x - x**2), \\|x\\| < 1/phi` |
| 580 | `e16ed414` | `Row` | `1/n (n >= 1)` | `-h*ln(1 - x)/x` |
| 581 | `85698ea1` | `Row` | `harmonic numbers H_n` | `-h*ln(1 - x)/(x*(1 - x))` |
| 582 | `925bb9de` | `Row` | `a**n/n!` | `h*(exp(a*x) - 1)/x (n = 0 term excluded)` |
| 583 | `cd720443` | `Row` | `binom(N0, n) for 1 <= n <= N0 (N0 = 6)` | `h*((1 + x)**N0 - 1)/x` |
| 584 | `cb4020b9` | `Row` | `central binomial binom(2n, n)` | `h*(1/sqrt(1 - 4*x) - 1)/x` |


#### P17.C03 q-lattice calculus (Jackson derivative D_q, q-numbers, Gauss binomials)  (leaves 585..595, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 585 | `1eeaaa95` | `Rule` | `q-number and q-factorial: [n]_q = (q**n - 1)/(q - 1) = 1 + q + ... + q**(n-1), [n]_q! = [1]_q*[2]_q*...*[n]_q, [n]_q` | `n as q -> 1; Jackson derivative D_q f(x) = (f(q*x) - f(x))/((q - 1)*x) satisfies D_q x**n = [n]_q*x**(n-1)` |
| 586 | `d498aa5d` | `Rule` | `Gauss (q-binomial) coefficient` | `binom(n, k)_q = [n]_q!/([k]_q!*[n - k]_q!), binom(n, 0)_q = 1, Pascal rules binom(n, k)_q = binom(n-1, k-1)_q + q**k*binom(n-1, k)_q = q**(n-k)*binom(n-1, k-1)_q + binom(n-1, k)_q` |
| 587 | `000cb3b2` | `Rule` | `q-binomial theorem (finite form)` | `prod_(j=0..n-1) (1 + q**j*x) = sum_(k=0..n) q**(k*(k-1)/2)*binom(n, k)_q*x**k (Gauss/Rothe)` |
| 588 | `fc4eb44e` | `Rule` | `Jackson integral` | `integral_0^a f(x) d_q x = (1 - q)*a*sum_(k>=0) q**k*f(a*q**k) (0 < q < 1); integral_0^1 x**n d_q x = 1/[n+1]_q = (1 - q)/(1 - q**(n+1)); the fundamental theorem D_q integral_0^x f d_q t = f(x) holds` |
| 589 | `c4d3141f` | `Rule` | `q-exponentials` | `e_q(x) = sum_(n>=0) x**n/[n]_q! = 1/((1 - q)*x; q)_inf for \\|x\\| < 1/(1 - q), E_q(x) = sum_(n>=0) q**(n*(n-1)/2)*x**n/[n]_q! = (-(1 - q)*x; q)_inf (0 < q < 1), e_q(x)*E_q(-x) = 1 and D_q e_q(a*x) = a*e_q(a*x) (checked the inverse relation)` |
| 590 | `1f51035e` | `Rule` | `q-exponential eigenfunction` | `D_q e_q(a*x) = a*e_q(a*x) (checked: (e_q(a*q*x) - e_q(a*x))/((q - 1)*x) = a*e_q(a*x)); the time-scale exponential on q**N0 is the restriction e_a(q**k, 1) = prod_(j<k) (1 + (q - 1)*q**j*a)` |
| 591 | `7045c373` | `Rule` | `q-Gamma function: Gamma_q(x) = (q; q)_inf/(q**x; q)_inf*(1 - q)**(1 - x) (0 < q < 1) satisfies Gamma_q(x + 1) = [x]_q*Gamma_q(x), Gamma_q(n + 1) = [n]_q!, Gamma_q` | `Gamma as q -> 1- (checked)` |
| 592 | `ce1cda1e` | `Rule` | `q-Taylor formula (Jackson)` | `f(x) = sum_(n>=0) (D_q**n f)(0)*x**n/[n]_q! for f analytic at 0 and x small, replacing f**(n)(0)*x**n/n!; (D_q**n f)(0) = [n]_q!*f_n for f = sum f_n*x**n` |
| 593 | `928dad2c` | `Rule` | `q-product rule` | `D_q(f*g)(x) = D_q f(x)*g(x) + f(q*x)*D_q g(x) = f(x)*D_q g(x) + D_q f(x)*g(q*x); D_q(f/g) = (g*D_q f - f*D_q g)/(g*g(q*x)) (checked product rule)` |
| 594 | `6a72553e` | `Rule` | `Delta integral on q**N0 (q > 1)` | `integral_(q**0)^(q**m) f(t) Delta t = sum_(k=0..m-1) (q - 1)*q**k*f(q**k) (here f = 1/t gives m*(q - 1): logarithmic growth), the discrete analogue of integral dt/t = ln(t); for 0 < q < 1 the scale accumulates at 0 and the Jackson integral replaces it` |
| 595 | `cb839024` | `Rule` | `q-Laplace transform of t**2 on q**N0` | `L{t**2}(z) = 1/z + (q + 1)/z**2 + (q + 1)/z**3: from t**2 = 1 + (q + 1)*h_1(t, 1) + (q + 1)*h_2(t, 1) with h_1 = t - 1, h_2 = (t - 1)*(t - q)/(1 + q) (checked for q = 2, z = 3, which gives the coefficients 3 and 3)` |


### Part P18 — DICTIONARY BETWEEN Z-TRANSFORM STATEMENTS AND LATTICE LAPLACE STATEMENTS; INTERPOLATION TRANSFORMS; EVALUATION OF F ON FREQUENCY GRIDS  (leaves 596..630)


#### P18.C01 Dictionary: Z-domain operation <-> lattice-Laplace operation (z = e**(s*h), X(z) = F(s)/h)  (leaves 596..622, 27 leaves)

| ord | key | kind | expression | lattice Laplace statement |
|---:|:---|:---|:---|:---|
| | | | **Variable, region and singularity maps** | |
| 596 | `ff0c53ad` | `Row` | `z` | `e**(s*h) (exponential map; one-to-one on the primary strip)` |
| 597 | `21c5afbc` | `Row` | `annulus r_1 < \\|z\\| < r_2` | `strip ln(r_1)/h < Re(s) < ln(r_2)/h (repeated every 2*pi/h in Im(s))` |
| 598 | `46e07845` | `Row` | `unit circle \\|z\\| = 1` | `imaginary axis Re(s) = 0 traversed once per strip; frequency Omega = theta/h` |
| 599 | `96ee409b` | `Row` | `exterior \\|z\\| > R (causal ROC)` | `right half-plane Re(s) > ln(R)/h` |
| 600 | `54009c13` | `Row` | `z = 1` | `s = 2*pi*i*k/h (DC and its aliases); z = -1: s = i*pi*(2k + 1)/h (Nyquist)` |
| 601 | `7e821a68` | `Row` | `pole at p = r*e**(i*theta)` | `poles s_k = (ln(r) + i*(theta + 2*pi*k))/h, residue weights preserved (residue of F*e**(s*n*h) equals the Z residue)` |
| 602 | `c9cc6e68` | `Row` | `point at infinity z -> inf` | `Re(s) -> +inf (initial value theorem: f(0) = F(inf)/h)` |
| 603 | `7ed026e6` | `Row` | `z -> 1/z (time reversal)` | `s -> -s` |
| 604 | `bf3db1f9` | `Row` | `z -> conj(z)` | `s -> conj(s)` |
| 605 | `3685e33d` | `Row` | `z -> -z` | `s -> s + i*pi/h` |
| 606 | `a0aedbb4` | `Row` | `z -> z/a` | `s -> s - Log(a)/h` |
| 607 | `6fe75db2` | `Row` | `z -> z**M (upsampling by M)` | `step h -> h/M: L_(h/M){up} = F(s)/M, same function of s` |
| 608 | `733866be` | `Row` | `z -> z**(1/M), average over roots (downsampling by M)` | `L_(M*h){down}(s) = sum_(m=0..M-1) F(s + 2*pi*i*m/(M*h))` |
| | | | **Operations** | |
| 609 | `20b399cd` | `Row` | `z**(-k)*X(z) (delay)` | `e**(-k*s*h)*F(s)` |
| 610 | `51c70557` | `Row` | `-z*dX/dz (multiplication by n)` | `-(1/h)*dF/ds (multiplication by t is -dF/ds)` |
| 611 | `13f8badf` | `Row` | `X(z)*Y(z) (convolution)` | `F(s)*G(s)/h with the unweighted convolution, F(s)*G(s) with the h-weighted convolution` |
| 612 | `003e83af` | `Row` | `(1 - z**(-1))*X(z) (backward difference)` | `(1 - e**(-s*h))*F(s), or ((1 - e**(-s*h))/h)*F(s) for the difference quotient` |
| 613 | `d5d0e51d` | `Row` | `X(z)/(1 - z**(-1)) (accumulation)` | `F(s)/(1 - e**(-s*h))` |
| 614 | `8c4e65be` | `Row` | `(1/(2*pi*i))*oint X(v)*Y(z/v) dv/v (product)` | `(1/(2*pi*i))*integral over one strip of F(sigma)*G(s - sigma) d sigma` |
| 615 | `5539010a` | `Row` | `(1/(2*pi))*integral_(-pi)^pi X*conj(Y) d theta (Parseval)` | `(1/(2*pi))*integral_(-pi/h)^(pi/h) F(i*Omega)*conj(G(i*Omega)) d Omega = h*sum f*conj(g)` |
| 616 | `96affd18` | `Row` | `final value lim (1 - z**(-1))*X(z) at z -> 1` | `lim_(s->0) (1 - e**(-s*h))*F(s)/h = lim_(s->0) s*F(s)` |
| 617 | `d784daa2` | `Row` | `unilateral delay with initial values: z**(-k)*(X + sum_(m=1..k) x[-m]*z**m)` | `e**(-k*s*h)*(F + h*sum_(m=1..k) f(-m*h)*e**(m*s*h))` |
| | | | **Related integral transforms** | |
| 618 | `87695d95` | `Row` | `DTFT X(e**(i*theta))` | `F(i*Omega)/h with theta = Omega*h: the lattice transform on the imaginary axis is h times the DTFT` |
| 619 | `6e989e80` | `Row` | `DFT of length N0 of x[0..N0-1]: X[k] = X(z)\|(z = e**(2*pi*i*k/N0))` | `F(2*pi*i*k/(N0*h))/h = X[k] for a sequence supported on 0..N0-1 (s_k = 2*pi*i*k/(N0*h) on the imaginary axis)` |
| 620 | `61156989` | `Row` | `Laplace transform of the impulse-sampled signal sum f(n*h)*delta(t - n*h)` | `X(e**(s*h)) = F(s)/h` |
| 621 | `abd7b488` | `Row` | `Laplace transform of the zero-order-hold signal x_ZOH(t) = x[n] on [n*h, (n+1)*h)` | `((1 - e**(-s*h))/s)*X(e**(s*h)) = ((1 - e**(-s*h))/(s*h))*F(s) (exact; the factor tends to 1 as h -> 0)` |
| 622 | `a4452303` | `Row` | `Laplace transform of the causal piecewise-linear interpolant x_PL (hat functions, x_PL(0) = x[0])` | `F(s)*(1 - e**(-s*h))*(e**(s*h) - 1)/(s**2*h**2) - x[0]*(e**(s*h) - 1 - s*h)/(s**2*h) (the two-sided triangle kernel (e**(s*h/2) - e**(-s*h/2))**2/(s**2*h) minus the missing left half-hat of the first sample; checked by exact segment integration)` |


#### P18.C02 Evaluating F on frequency grids: DFT/FFT relations and exact aliasing statements  (leaves 623..630, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 623 | `952f1ebe` | `Rule` | `Frequency-grid evaluation (time aliasing)` | `for s_j = c + 2*pi*i*j/(M*h), j = 0..M-1: F(s_j)/h = sum_(m=0..M-1) y_m*e**(-2*pi*i*j*m/M) with y_m = sum_(k>=0) f((m + k*M)*h)*e**(-c*(m + k*M)*h) (the M-point DFT of the damped sequence folded modulo M); a sequence longer than M is aliased in time unless it has decayed, which is controlled by the damping c` |
| 624 | `3847d22b` | `Rule` | `Zero padding as interpolation of F` | `for a finitely supported sequence x[0..N0-1] the M-point DFT (M >= N0) of the zero-padded sequence equals F(2*pi*i*j/(M*h))/h on the finer grid; no aliasing occurs when M >= N0, and larger M only interpolates the same trigonometric polynomial in w (checked N0 = 8, M = 32)` |
| 625 | `ec0feeb0` | `Rule` | `Exponentially weighted Parseval relation` | `h*sum_(n>=0) \\|f(n*h)\\|**2*e**(-2*c*n*h) = (1/(2*pi))*integral_(-pi/h)^(pi/h) \\|F(c + i*Omega)\\|**2 d Omega for any c > sigma_a (shifting the line away from the imaginary axis), the lattice form of the Paley-Wiener/Plancherel identity for the Hardy space of the half-plane; checked numerically for c = 0.35` |
| 626 | `59a6ae2b` | `Rule` | `Paley-Wiener characterisation` | `a function F analytic in Re(s) > c with F(s + 2*pi*i/h) = F(s) and sup_(sigma > c) integral_(-pi/h)^(pi/h) \\|F(sigma + i*Omega)\\|**2 d Omega < inf is the lattice transform of a unique sequence f with h*sum \\|f(n*h)\\|**2*e**(-2*sigma*n*h) < inf (the lattice Hardy space of the half-plane; the periodic version of H**2)` |
| 627 | `d45dd24d` | `Rule` | `Wiener algebra statement: if f in l1 (h*sum \\|f(n*h)\\| < inf) then F is continuous and bounded on the closed half-plane Re(s) >= 0 and tends to h*f(0) as Re(s)` | `+inf; if F has no zero on Re(s) >= 0 including the periodic axis then 1/F is again the transform of an l1 sequence (Wiener-Levy), so inverse filters of stable minimum-phase systems stay stable` |
| 628 | `fd52b497` | `Rule` | `Hausdorff moment sequences` | `m_n = integral_0^1 u**n d mu(u) (mu >= 0 on [0,1]) has the lattice transform h*integral_0^1 d mu(u)/(1 - u*w), w = e**(-s*h): a Stieltjes transform of mu in the variable 1/w; for d mu = 2*u du: m_n = 2/(n + 2) and F = -2*h*(w + ln(1 - w))/w**2 (checked)` |
| 629 | `a44e779e` | `Rule` | `Karamata-Tauberian theorem for lattice transforms: for x_n >= 0: sum_(n>=0) x_n*e**(-s*n*h) ~ c*(s*h)**(-rho) as s` | `0+ (rho > 0) iff sum_(n<=N) x_n ~ c*N**rho/Gamma(rho + 1) as N -> inf (and x_n ~ c*n**(rho-1)/Gamma(rho) when x_n is eventually monotone); example x_n = n**(rho-1): L_h{f}(s) ~ h*Gamma(rho)/(s*h)**rho (checked rho = 1.5)` |
| 630 | `dbc8a2fc` | `Rule` | `Watson-type expansion at Re(s) -> +inf` | `F(s)/h = f(0) + f(h)*w + f(2*h)*w**2 + ... is an exact convergent expansion in w = e**(-s*h) (not merely asymptotic): truncating after K terms has error <= sum_(n>K) \\|f(n*h)\\|*\\|w\\|**n (checked)` |


### Part P19 — MULTIDIMENSIONAL, MATRIX-VALUED AND DIRICHLET-SERIES FORMS  (leaves 631..652)


#### P19.C01 Two-dimensional lattice Laplace transform on h1*N0 x h2*N0 (w1 = e**(-s1*h1), w2 = e**(-s2*h2))  (leaves 631..645, 15 leaves)

| ord | key | kind | expression | L_(h1,h2){f} and region |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 631 | `e89bf7d1` | `Rule` | `Definition (2D sum-form)` | `L_(h1,h2){f}(s1, s2) = h1*h2*sum_(n1>=0) sum_(n2>=0) f(n1*h1, n2*h2)*e**(-s1*n1*h1 - s2*n2*h2) = h1*h2*X(z1, z2) with z_j = e**(s_j*h_j); absolutely convergent in a product of half-planes Re(s1) > sigma_1, Re(s2) > sigma_2 for suitable (log-convex) ROC (Reinhardt domain in (w1, w2)); periodic with periods 2*pi*i/h_j in each variable` |
| 632 | `028bcfed` | `Rule` | `2D convolution theorem` | `(f * g)(n1, n2) = h1*h2*sum_(m1<=n1) sum_(m2<=n2) f(m1, m2)*g(n1 - m1, n2 - m2) has transform F(s1, s2)*G(s1, s2) exactly (checked)` |
| 633 | `31d7e6ed` | `Rule` | `2D delay and modulation` | `L{f(n1 - k1, n2 - k2)u u} = e**(-k1*s1*h1 - k2*s2*h2)*F(s1, s2); L{a**n1*b**n2*f} = F(s1 - Log(a)/h1, s2 - Log(b)/h2); L{n1*f} = -(1/h1)*dF/ds1, L{n1*n2*f} = (1/(h1*h2))*d**2F/(ds1 ds2)` |
| 634 | `6ca33782` | `Rule` | `2D inversion over a product of primary strips` | `f(n1*h1, n2*h2) = (1/(2*pi*i)**2)*integral integral F(s1, s2)*e**(s1*n1*h1 + s2*n2*h2) ds1 ds2 over Re(s_j) = c_j inside the ROC and Im(s_j) over one period 2*pi/h_j (checked for F = h1*h2/((1 - a*w1)*(1 - b*w2)) on the imaginary axes)` |
| 635 | `960f4f09` | `Rule` | `2D aliasing and sampling` | `a 2D continuous Laplace transform F_c(s1, s2) of a causal f_c satisfies L_(h1,h2){f_c}(s1, s2) = sum_(k1, k2 in Z) F_c(s1 + 2*pi*i*k1/h1, s2 + 2*pi*i*k2/h2) + boundary half-sample terms along the axes n1 = 0 and n2 = 0 (2D Poisson summation; the corner n1 = n2 = 0 carries weight 1/4)` |
| | | | **Separable and elementary two-index sequences** | |
| 636 | `2f15d6a2` | `Row` | `delta[n1]*delta[n2]` | `h1*h2, all (s1, s2)` |
| 637 | `f0ec2d8d` | `Row` | `f1(n1)*f2(n2) (separable)` | `F1(s1)*F2(s2) with F_j the one-dimensional transforms (any 1D pair multiplies); ROC is the product of the 1D regions` |
| 638 | `f2c5fd2d` | `Row` | `a**n1*b**n2` | `h1*h2/((1 - a*w1)*(1 - b*w2)), Re(s1) > ln(\\|a\\|)/h1, Re(s2) > ln(\\|b\\|)/h2` |
| 639 | `ccd596fb` | `Row` | `u[n1]*u[n2] (quadrant step)` | `h1*h2/((1 - w1)*(1 - w2)), Re(s1) > 0 and Re(s2) > 0` |
| 640 | `1d403046` | `Row` | `n1*n2` | `h1*h2*w1*w2/((1 - w1)**2*(1 - w2)**2)` |
| 641 | `b9811e09` | `Row` | `(-1)**(n1 + n2) (checkerboard)` | `h1*h2/((1 + w1)*(1 + w2)): poles at the mixed Nyquist corner s1 = i*pi/h1, s2 = i*pi/h2` |
| | | | **Non-separable sequences: functions of n1 + n2, binomial and lattice-path counts** | |
| 642 | `fe057b49` | `Row` | `binom(n1 + n2, n1) (Pascal lattice)` | `h1*h2/(1 - w1 - w2), region \\|w1\\| + \\|w2\\| < 1` |
| 643 | `9521f213` | `Row` | `Delannoy numbers D(n1, n2)` | `h1*h2/(1 - w1 - w2 - w1*w2), region of absolute convergence \\|w1\\| + \\|w2\\| + \\|w1*w2\\| < 1` |
| 644 | `de091593` | `Row` | `a**(n1 + n2) (diagonal-geometric, a function of n1 + n2)` | `h1*h2/((1 - a*w1)*(1 - a*w2)) (separable since a**(n1+n2) = a**n1*a**n2); the general function c_(n1+n2) has the transform h1*h2*(w1*C(w1) - w2*C(w2))/(w1 - w2) with C(w) = sum_m c_m*w**m (w1 != w2), because sum_(n1+n2=m) w1**n1*w2**n2 = (w1**(m+1) - w2**(m+1))/(w1 - w2)` |
| 645 | `5fb3059a` | `Row` | `c(n1 + n2) for a general sequence c (anti-diagonal constant)` | `h1*h2*(w1*C(w1) - w2*C(w2))/(w1 - w2), C(w) = sum_m c_m*w**m (checked c_m = 1/(m + 1)**2)` |


#### P19.C02 Matrix-valued sequences and the resolvent  (leaves 646..649, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 646 | `55fbd9f7` | `Rule` | `Neumann series (resolvent form)` | `L_h{A**n}(s) = h*(I - e**(-s*h)*A)**(-1) = h*z*(z*I - A)**(-1), z = e**(s*h), valid for Re(s) > ln(rho(A))/h (rho = spectral radius); poles at s_k = (Log(lambda_k) + 2*pi*i*m)/h for the eigenvalues lambda_k of A (checked 2x2)` |
| 647 | `bd042f38` | `Rule` | `Spectral decomposition of the transform` | `for diagonalisable A = sum_k lambda_k*P_k (spectral projectors): L_h{A**n}(s) = h*sum_k P_k/(1 - lambda_k*e**(-s*h)); for a Jordan block of size m at lambda the pole has order m with polynomial-in-n terms binom(n, j)*lambda**(n-j)*N**j` |
| 648 | `05dba8c1` | `Rule` | `Denominator of the resolvent` | `det(I - w*A) = prod_k (1 - lambda_k*w) = sum_j (-1)**j*c_j*w**j with c_j the elementary symmetric functions of the eigenvalues (sums of principal minors); the characteristic polynomial of A appears as w**n*det(w**(-1)*I - A) (checked for 2x2: 1 - tr(A)*w + det(A)*w**2)` |
| 649 | `1de15f40` | `Rule` | `Trace of the power series (zeta-function form)` | `sum_(n>=0) tr(A**n)*w**n = dim - w*(d/dw) ln det(I - w*A) = sum_k 1/(1 - lambda_k*w); the logarithmic derivative of the determinant is the lattice transform of the traces (Newton identities; checked 2x2)` |


#### P19.C03 Relation to general Dirichlet series  (leaves 650..652, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 650 | `0d9fe441` | `Rule` | `Lattice transform as a Dirichlet series` | `sum_n a_n*e**(-lambda_n*s) with exponents lambda_n = n*h is the lattice transform; for general increasing exponents lambda_n the abscissae of convergence and absolute convergence can differ (sigma_a - sigma_c <= limsup ln(n)/lambda_n), but for lambda_n = n*h this limit is 0, which is why sigma_c = sigma_a on the lattice` |
| 651 | `c56b10b4` | `Rule` | `Abscissa for general Dirichlet series` | `sigma_c = limsup_(n->inf) ln\\|a_1 + ... + a_n\\|/lambda_n when the partial sums diverge; sigma_a = limsup ln\\|a_n\\|/lambda_n when the series of moduli diverges at 0 (and similar variants when they converge); the lattice case reduces to the Cauchy-Hadamard formula` |
| 652 | `84b87dab` | `Rule` | `Ordinary Dirichlet series (n**(-s)) versus lattice series` | `the series sum_n a_n*n**(-s) = sum_n a_n*e**(-s*ln n) has exponents ln n (not a lattice); under u = e**(-s) it is a power series only for the geometric-lattice exponent set ln(q)*n: the substitution t = ln(x) turns the Mellin-lattice sum over x = q**n into a lattice transform with h = ln(q), which is the bridge to the q-lattice time scale` |


### Part P20 — SEQUENCE TRANSFORMATIONS AS OPERATIONS ON THE LATTICE TRANSFORM  (leaves 653..667)


#### P20.C01 Binomial, Euler, Stirling and Hadamard-type transformations (A(w) = sum a_n*w**n, F = h*A(w), w = e**(-s*h))  (leaves 653..667, 15 leaves)

| ord | key | kind | expression | effect on the lattice transform |
|---:|:---|:---|:---|:---|
| | | | **Binomial family** | |
| 653 | `d7727c19` | `Row` | `binomial transform b_n = sum_(k=0..n) binom(n, k)*a_k` | `B(w) = A(w/(1 - w))/(1 - w), i.e. F_b(s) = F(s*) /(1 - w) with e**(-s* h) = w/(1 - w); the s-plane variable undergoes a Mobius map of w` |
| 654 | `433d5221` | `Row` | `inverse binomial transform t_n = sum_k (-1)**(n-k)*binom(n, k)*a_k` | `T(w) = A(w/(1 + w))/(1 + w); (the two maps are mutually inverse: composing w -> w/(1 - w) and w -> w/(1 + w) gives the identity)` |
| 655 | `4b7ddd05` | `Row` | `alternating binomial transform s_n = sum_(k=0..n) (-1)**k*binom(n, k)*a_k (involution)` | `S(w) = A(-w/(1 - w))/(1 - w); applying it twice returns a (checked the formula)` |
| 656 | `554f60d4` | `Row` | `Euler transform of an alternating series sum (-1)**n*a_n` | `sum_n (-1)**n*a_n = sum_n (-1)**n*(Delta**n a)(0)/2**(n+1) (forward differences of a), i.e. A(-1) evaluated through the binomial map w -> w/(1 - w) at w = -1/2 (accelerates alternating series; checked for a finitely supported sequence)` |
| | | | **Partial sums, differences and Hadamard operations** | |
| 657 | `c646eabb` | `Row` | `partial sums c_n = sum_(k<=n) a_k` | `A(w)/(1 - w); the n-fold repeated partial sum gives A(w)/(1 - w)**n with coefficients sum_k binom(n - 1 + m, n - 1)*a_(...)` |
| 658 | `e05ed7f6` | `Row` | `backward difference d_n = a_n - a_(n-1) (a_(-1) = 0)` | `(1 - w)*A(w); the k-th difference gives (1 - w)**k*A(w), and the operator (1 - w) annihilates constants (final value theorem factor)` |
| 659 | `9c0ce9ee` | `Row` | `shift and multiplication by n: c_n = n*a_n` | `w*A'(w) (the derivative in the w-plane) = -(1/h)*dF/ds in the s-plane; (n*(n-1)*...*(n-k+1))*a_n gives w**k*A^(k)(w)` |
| 660 | `06ba3aee` | `Row` | `division by n + 1 and integration` | `a_n/(n + 1) <-> (1/w)*integral_0^w A(u) du; a_n/n (n >= 1) <-> integral_0^w (A(u) - a_0)/u du` |
| 661 | `549ff411` | `Row` | `Hadamard (pointwise) product c_n = a_n*b_n` | `C(w) = (1/(2*pi*i))*oint A(u)*B(w/u) du/u over a circle with \\|w\\|/R_B < \\|u\\| < R_A (the complex convolution theorem of the lattice transform, circle form); (checked with r = 0.7)` |
| 662 | `e2d4a84a` | `Row` | `Cauchy product c_n = sum_(k=0..n) a_k*b_(n-k)` | `C(w) = A(w)*B(w); the n-th power a^(*m) has transform A(w)**m (counting weighted paths, partitions, compositions)` |
| | | | **Number-theoretic and exponential-type transformations** | |
| 663 | `7888ba4f` | `Row` | `divisor-sum transform b_n = sum_(d divides n) a_d (n >= 1)` | `B(w) = sum_(k>=1) a_k*w**k/(1 - w**k) (Lambert series); inverse (Moebius): a_n = sum_(d divides n) mu(n/d)*b_d; (checked with finitely many nonzero a_k, \\|w\\| < 1)` |
| 664 | `06294b19` | `Row` | `Euler (multiplicative) transform: prod_(k>=1) (1 - w**k)**(-c_k) = sum b_n*w**n` | `n*b_n = sum_(k=1..n) d_k*b_(n-k) with d_k = sum_(j divides k) j*c_j; c_k = 1 gives the partition numbers p(n); c_k = k gives plane partitions (checked p(0..9))` |
| 665 | `f61368ca` | `Row` | `exponential formula: sum b_n*w**n/n! = exp(sum_(n>=1) c_n*w**n/n!)` | `sets partitioned into blocks: b_n = number of structures on n labelled points built from connected structures counted by c_n; c_n = 1 gives the Bell numbers 1, 1, 2, 5, 15, 52, 203, 877 (checked); the exponential-type lattice transform of b is exp of the transform of c` |
| 666 | `fb57f920` | `Row` | `Stirling transform of the second kind b_n = sum_k S(n, k)*a_k` | `exponential generating functions: B(x) = A(e**x - 1) (since (e**x - 1)**k/k! = sum_n S(n, k)*x**n/n!); the inverse uses signed Stirling numbers of the first kind and A(Log(1 + x))` |
| 667 | `9fe0d921` | `Row` | `Cesaro mean c_n = (a_0 + ... + a_n)/(n + 1)` | `C(w) = (1/w)*integral_0^w A(u)/(1 - u) du; the Cesaro means of a convergent sequence converge to the same limit (Abelian theorem: lim_(w->1) (1 - w)*A(w) = lim a_n when it exists)` |


### Part P21 — INVERSE TABLES AND SUPPLEMENTARY THEOREMS FOR THE LATTICE TRANSFORMS  (leaves 668..712)


#### P21.C01 Inverse delta-transform table on hZ (F(s) -> f(t) = f(n*h), z = 1 + s*h, e_lambda(t,0) = (1 + h*lambda)**n)  (leaves 668..684, 17 leaves)

| ord | key | kind | expression | f(t) on hZ, region of validity and remarks (each pair checked by forward transform) |
|---:|:---|:---|:---|:---|
| | | | **Rational functions of s** | |
| 668 | `3244ca4e` | `Row` | `1/s` | `1 (all t = n*h >= 0), \\|1 + s*h\\| > 1` |
| 669 | `a67b293b` | `Row` | `1/(s - lambda)` | `e_lambda(t, 0) = (1 + h*lambda)**(t/h)` |
| 670 | `0b24bd00` | `Row` | `1/s**2` | `t` |
| 671 | `23bdc8ca` | `Row` | `1/s**(k+1) (k = 3)` | `t^(falling 3, step h)/3! = t*(t - h)*(t - 2h)/6` |
| 672 | `b9705efb` | `Row` | `1/(s - lambda)**2` | `t*e_lambda(t, 0)/(1 + h*lambda)` |
| 673 | `4ac83a29` | `Row` | `1/((s - lambda)*(s - mu)), lambda != mu (mu = -0.3 + 0.5i)` | `(e_lambda(t, 0) - e_mu(t, 0))/(lambda - mu)` |
| 674 | `e1f232f9` | `Row` | `s/(s**2 + omega**2)` | `cos_omega(t) = Re (1 + i*h*omega)**n` |
| 675 | `260e9d03` | `Row` | `omega/(s**2 + omega**2)` | `sin_omega(t) = Im (1 + i*h*omega)**n` |
| 676 | `e800048f` | `Row` | `1/(s**2 + omega**2)` | `sin_omega(t)/omega` |
| 677 | `078a7132` | `Row` | `1/(s**2 - beta**2)` | `sinh_beta(t)/beta, sinh_beta = (e_beta - e_(-beta))/2` |
| 678 | `a2460bdb` | `Row` | `(s + a)/((s + a)**2 + omega**2) (omega real)` | `e_(ominus-type) damped cosine: ((1 + h*(-a + i*omega))**n + (1 + h*(-a - i*omega))**n)/2 (poles at -a +- i*omega)` |
| 679 | `e3111a82` | `Row` | `1/(s**2 + 2*zeta*omega*s + omega**2) (zeta < 1)` | `(e_(p+)(t,0) - e_(p-)(t,0))/(p+ - p-), p_(+-) = -zeta*omega +- i*omega*sqrt(1 - zeta**2)` |
| | | | **Shifted, delayed and special-function transforms** | |
| 680 | `6d4cef67` | `Row` | `(1 + s*h)**(-k)/s (here k = 2)` | `u(t - k*h) (delayed step on the lattice)` |
| 681 | `038f47fb` | `Row` | `((1 + s*h)**(-k) - (1 + s*h)**(-m))/s, m > k (here k = 1, m = 4)` | `rectangular pulse equal to 1 for k <= n < m` |
| 682 | `2107a04c` | `Row` | `h/(z**2 - z - 1)` | `Fibonacci F_n at t = n*h, \\|z\\| > phi` |
| 683 | `f5454e44` | `Row` | `(h/z)*(1 - 2*x/z + 1/z**2)**(-1/2) (principal branch, tends to h/z at infinity)` | `Legendre polynomials P_n(x)` |
| 684 | `af27d183` | `Row` | `(h/z)*exp(a/z)` | `a**n/n!` |


#### P21.C02 Inverse nabla and sum-form tables (selection)  (leaves 685..696, 12 leaves)

| ord | key | kind | expression | f at lattice points and region (each pair checked by forward transform) |
|---:|:---|:---|:---|:---|
| | | | **Nabla transform inverses (x = 1 - s*h)** | |
| 685 | `3244ca4e` | `Row` | `1/s` | `1 for n >= 1` |
| 686 | `a67b293b` | `Row` | `1/(s - lambda)` | `nabla exponential (1 - h*lambda)**(-n), n >= 1` |
| 687 | `0b24bd00` | `Row` | `1/s**2` | `t = n*h` |
| 688 | `e1f232f9` | `Row` | `s/(s**2 + omega**2)` | `cos^_omega = Re (1 - i*h*omega)**(-n)` |
| 689 | `cfe72a6f` | `Row` | `h*(1 - s*h)**(m-1)` | `delta[n - m] (a single sample at n = m >= 1), entire in s` |
| | | | **Sum-form inverses (w = e**(-s*h))** | |
| 690 | `4386e86a` | `Row` | `h/(1 - w)` | `u[n] = 1 for n >= 0 (Re(s) > 0)` |
| 691 | `7fff6abd` | `Row` | `h*w/(1 - w)**2` | `n (and (n h) after the factor h**2: h**2*w/(1 - w)**2 <-> t)` |
| 692 | `e08aa0c6` | `Row` | `h/(1 - w - w**2)` | `F_(n+1) (shifted Fibonacci)` |
| 693 | `0cdad872` | `Row` | `h*exp(w)` | `1/n! (entire in s)` |
| 694 | `8cbeefa8` | `Row` | `h*(1 - w**N0)/(1 - w)` | `rectangular pulse 1, 0 <= n < N0 (N0 = 5), all s` |
| 695 | `1744b0f3` | `Row` | `h*(1 + w)**N0` | `binom(N0, n) (finite binomial row, N0 = 6)` |
| 696 | `ec42c478` | `Row` | `h/(1 - w**N0)` | `periodic impulse train with period N0 (N0 = 3)` |


#### P21.C03 Supplementary theorems on regions of convergence, Abel summation and repeated sums  (leaves 697..703, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 697 | `bc283680` | `Rule` | `Abel theorem for the lattice transform: if sum_n a_n converges then lim_(s->0+) sum_n a_n*e**(-s*n*h) = sum_n a_n (radial limit w` | `1-); example a_n = (-1)**n/(n + 1): the transform tends to ln 2 (checked at s = 1e-4); the converse needs a Tauberian condition (a_n = O(1/n))` |
| 698 | `7a567f43` | `Rule` | `Dirichlet test on the boundary line` | `if the partial sums of a_n*e**(-i*Omega*n*h) are bounded and b_n decreases monotonically to 0 then sum a_n*b_n*e**(-i*Omega*n*h) converges; so sequences like 1/n**p (0 < p <= 1) have convergent transforms on Re(s) = 0 except at the aliases of s = 0, and the transform is continuous there` |
| 699 | `a9d2748a` | `Rule` | `Regions for sums and products` | `ROC(f + g) contains ROC(f) intersect ROC(g); ROC(f * g) contains the same intersection (convolution); ROC(f*g pointwise) in the sigma-direction is Re(s) > sigma_f + sigma_g (product of radii: R_f*R_g); ROC of t*f(t) equals ROC(f); ROC of the running sum is Re(s) > max(0, sigma_f)` |
| 700 | `26503b5b` | `Rule` | `Classification of ROC by sequence support: finite support: every s (the whole plane); right-sided: right half-plane Re(s) > sigma_1; left-sided: left half-plane Re(s) < sigma_2; two-sided: a vertical strip sigma_1 < Re(s) < sigma_2 (possibly empty); the half-plane / strip is always invariant under s` | `s + 2*pi*i/h` |
| 701 | `252d6b00` | `Rule` | `Empty region of convergence` | `x[n] = a**n*u[n] + b**n*u[-n-1] with \\|a\\| > \\|b\\| has the right part converging for Re(s) > ln\\|a\\|/h and the left part for Re(s) < ln\\|b\\|/h: the two half-planes are disjoint, so the two-sided transform exists nowhere (the Fourier transform does not exist either)` |
| 702 | `8c9f3bd2` | `Rule` | `Repeated running sums` | `applying the running sum k times multiplies the lattice transform by (1 - e**(-s*h))**(-k): coefficients binom(m + k - 1, k - 1) convolved with f (checked k = 3)` |
| 703 | `74666f2c` | `Rule` | `Repeated delta integrals` | `the k-fold iterated Delta integral integral_0^t ... integral_0^t_k f Delta tau has transform (h/(e**(s*h) - 1))**k*F(s), which is the lattice Cauchy formula integral_0^t h_(k-1)(t, sigma(tau))*f(tau) Delta tau with h_(k-1)(t, sigma(tau)) = h**(k-1)*binom((t - sigma(tau))/h, k - 1) (checked k = 2)` |


#### P21.C04 Supplementary sum-form pairs (w = e**(-s*h))  (leaves 704..712, 9 leaves)

| ord | key | kind | expression | L_h{f}(s) = h*sum f(n*h)*e**(-s*n*h) and region of convergence |
|---:|:---|:---|:---|:---|
| | | | **Alternating, rational and trigonometric extras** | |
| 704 | `bcb0eb66` | `Row` | `n*(-1)**n` | `-h*w/(1 + w)**2, Re(s) > 0` |
| 705 | `4132a41e` | `Row` | `n**2*(-1)**n` | `h*w*(w - 1)/(1 + w)**3` |
| 706 | `708ba997` | `Row` | `a**n/(n + 1) (a = 0.8)` | `-h*ln(1 - a*w)/(a*w), Re(s) > ln(a)/h` |
| 707 | `5a211685` | `Row` | `binom(n, 2)*a**(n-2) (n >= 2, a = 0.7)` | `h*w**2/(1 - a*w)**3` |
| 708 | `b627e279` | `Row` | `sin(theta*n)/sin(theta) = U_(n-1)(cos(theta)) (theta = 0.9, n >= 0, zero at n = 0)` | `h*w/(1 - 2*cos(theta)*w + w**2)` |
| 709 | `9baa43fc` | `Row` | `cos(theta*n) + sin(theta*n) (theta = 0.9)` | `h*(1 - cos(theta)*w + sin(theta)*w)/(1 - 2*cos(theta)*w + w**2)` |
| 710 | `1e9155f5` | `Row` | `cos(theta*n)**3 (theta = 0.7)` | `(h/4)*[3*L1(w) + L3(w)] with L_m(w) = (1 - cos(m*theta)*w)/(1 - 2*cos(m*theta)*w + w**2) (since cos**3 = (3*cos(theta*n) + cos(3*theta*n))/4)` |
| 711 | `d1f0a912` | `Row` | `2**(-n)*binom(n + 3, 3) (negative-binomial type)` | `h/(1 - w/2)**4, Re(s) > -ln(2)/h` |
| 712 | `2ddace3d` | `Row` | `delta[n] + 2*delta[n - 2] - 3*delta[n - 5] (finite impulse response)` | `h*(1 + 2*w**2 - 3*w**5), all s (a polynomial in w, zeros at the roots of 1 + 2*w**2 - 3*w**5)` |


### Part P22 — FALLBACK AND APPROXIMATION METHODS: DISCRETE LAPLACE TRANSFORMS  (leaves 713..789)


#### P22.C01 Diagnosis: deciding that no table pair applies and choosing the fallback  (leaves 713..722, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 713 | `f9543c6f` | `Rule` | `Decision ladder for an unknown sequence or transform: step 1: test rationality of the generating function (Hankel determinants or Berlekamp-Massey on 2d terms): rational` | `partial fractions or the recursion, exact; step 2: test D-finiteness by guessing a recurrence with polynomial coefficients -> holonomic ODE in w, singularity analysis; step 3: estimate the abscissa sigma_a and the singularity type from ratios x_(n+1)/x_n; step 4: if only transform data F(s_j) on a grid are given use contour/FFT inversion with radius control or rational fitting (AAA, Loewner, vector fitting); step 5: if the data are noisy use truncated-Hankel (Cadzow/HSVD) or regularised fitting; step 6: certify by recomputing the forward transform at independent points` |
| 714 | `4ed0682a` | `Rule` | `Rationality test by Hankel determinants (Kronecker)` | `the generating function sum x_n*w**n is rational of degree d (denominator degree d after cancellation) iff the Hankel determinants H_k = det[x_(i+j)]_(0<=i,j<k) satisfy H_d != 0 and H_k = 0 for all k > d; exact arithmetic over Q or a finite field avoids false zeros; checked on x_n = F_n + 2**(-n) (poles phi, psi, 2 in z: d = 3, H_3 != 0, H_4 = H_5 = 0)` |
| 715 | `d54adb3e` | `Rule` | `Berlekamp-Massey recurrence extraction` | `from 2*d consecutive terms of a sequence satisfying a linear recurrence of order d with constant coefficients the algorithm returns the minimal connection polynomial 1 + c_1*w + ... + c_d*w**d (the denominator of the lattice transform in w) in O(d**2) operations over any field; for F_n + 2**(-n) it returns 1 - (3/2)*w - (1/2)*w**2 + (1/2)*w**3 = (1 - w - w**2)*(1 - w/2) (checked); over floating point it is unstable, use exact or modular arithmetic` |
| 716 | `6669063c` | `Rule` | `Ratio test and Domb-Sykes plot` | `for X(w) with dominant singularity w = rho and X ~ K*(1 - w/rho)**(-alpha): x_n/x_(n-1) = (1/rho)*(1 + (alpha - 1)/n + O(1/n**2)); plotting the ratio against 1/n and extrapolating to n = inf gives 1/rho (hence sigma_a = -ln(rho)/h) and the slope (alpha - 1)/rho; for C(2n, n): 4*(1 - 1/(2n)) up to O(1/n**2) (checked n = 400)` |
| 717 | `c872e623` | `Rule` | `Domb-Sykes extrapolation numbers` | `linear extrapolation of r_n = x_n/x_(n-1) in 1/n from n = 100 and n = 200 for x_n = binom(2n, n) gives intercept 4.000 (1/rho) and slope -2.00 = (alpha - 1)/rho with alpha = 1/2 (checked to 5e-3); Richardson or Neville extrapolation in 1/n raises the accuracy further` |
| 718 | `9363bf00` | `Rule` | `Noisy sequence data` | `if x_n is observed with noise, rank decisions on Hankel matrices must use singular values: the numerical rank is the number of singular values above (noise level)*sqrt(N); Cadzow/HSVD alternates projection onto rank-d and averaging along anti-diagonals (Hankel structure) and converges to a low-rank Hankel denoised sequence; model order from the gap in the singular-value plot or from AIC/MDL` |
| 719 | `6f7de626` | `Rule` | `Choice between delta and sum-form variables` | `for step sizes with h*\\|lambda\\| << 1 the exact sampled poles z = e**(lambda*h) cluster near 1 and polynomial coefficients lose digits (conditioning like h**(-d)); working in the delta variable (z - 1)/h or in s itself restores O(1) conditioning (see the delta-form conditioning entry)` |
| 720 | `c30e34fb` | `Rule` | `Inversion method by index range` | `rational transform: O(N) recursion for all n; N <= M/2 samples wanted and sequence decays geometrically: one FFT of length M on a circle with radius from the radius-optimisation entry; n huge and one dominant singularity: singularity analysis or saddle point (O(1) per n); slow algebraic decay with several singularities on the same circle: add contributions per singularity (Darboux); data only on the imaginary axis: use a damping shift c > sigma_a first` |
| 721 | `4105c571` | `Rule` | `Aliasing indicator by doubling` | `computing the same samples with M and with 2*M points gives x^(M) and x^(2M); the aliasing error of the M-point version is about \\|x^(M) - x^(2M)\\| (the 2M-version error is smaller by the factor rho**M/r**M); a stagnating difference signals roundoff instead of aliasing (the radius r is too small)` |
| 722 | `11904dcd` | `Rule` | `Poles on or near the contour` | `poles with \\|p\\| close to 1 make circle inversion at r = 1 useless (the integrand is nearly singular): use r > max\\|p\\| and divide by r**n afterwards (damping), or deflate the offending poles by partial fractions first; the condition number of the n-th coefficient extraction is kappa_n(r) = max over \\|w\\| = r of \\|X(w)\\|*r**(-n)/\\|x_n\\| (see the certification chapter)` |


#### P22.C02 Exact extensions that still stay symbolic  (leaves 723..728, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 723 | `4b4b0b91` | `Rule` | `Lagrange inversion` | `if T(w) = w*phi(T(w)) with phi(0) != 0 then [w**n] T**k = (k/n)*[z**(n-k)] phi(z)**n for n >= 1, k >= 1: inverts compositional equations for generating functions (trees, lattice paths) without solving them; phi = (1 + z)**2 gives the Catalan numbers [w**n] T = binom(2n, n-1)/n (checked n <= 11)` |
| 724 | `c087e08c` | `Rule` | `Norlund-Rice integral for alternating binomial sums` | `sum_(k=0..n) (-1)**k*binom(n, k)*f(k) = ((-1)**n/(2*pi*i))*oint f(z)*n!/(z*(z - 1)*...*(z - n)) dz over a contour enclosing 0..n but no singularity of f (the residue of n!/(z*(z-1)*...*(z-n)) at k is (-1)**(n-k)*binom(n, k)); deforming it gives asymptotics of finite-difference (inverse binomial transform) sequences; example f(z) = 1/(z + 1): sum = 1/(n + 1) (checked n = 5, numerical contour integral)` |
| 725 | `5aac11de` | `Rule` | `D-finite (holonomic) sequences and the ODE in w` | `a sequence with a recurrence sum_(j=0..r) p_j(n)*a_(n+j) = 0 (polynomial p_j) has a generating function satisfying a linear ODE with polynomial coefficients; central binomial: (n + 1)*a_(n+1) = (4n + 2)*a_n <-> (1 - 4w)*A' = 2*A (checked the recurrence); the class contains rational, algebraic, hypergeometric and is closed under sum, product, Hadamard product with rational and diagonal extraction; recurrences are found by guessing with exact linear algebra from O(r*deg) terms` |
| 726 | `b97a8dcc` | `Rule` | `Algebraic generating functions` | `if P(w, X(w)) = 0 for a polynomial P (Catalan: C = 1 + w*C**2) the singularities are branch points at the roots of the discriminant and the leading coefficient; the s-plane lattice transform is algebraic in e**(-s*h) and has branch points at the corresponding lattice points s = (ln(1/rho) + 2*pi*i*k)/h (checked the Catalan equation)` |
| 727 | `eb86cf61` | `Rule` | `Hypergeometric terms` | `if x_(n+1)/x_n is a rational function of n then sum x_n*w**n is a generalised hypergeometric series pFq(w) (with the n! normalisation); Gosper's algorithm decides whether the partial sums sum_(k<=n) x_k are again hypergeometric (closed-form running sums), Zeilberger's creative telescoping gives recurrences for parametric sums` |
| 728 | `51475da6` | `Rule` | `Hadamard product of rational transforms` | `if the poles of X(z) are p_i and those of Y(z) are q_j then x_n*y_n has the transform with poles p_i*q_j (at most the product of the degrees); in the s-plane this is addition of the pole positions s_i + t_j; example F_n*r**n has poles r*phi and r*psi (checked)` |


#### P22.C03 Numerical recovery of sequences and poles from transform data  (leaves 729..743, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 729 | `24ce32fe` | `Rule` | `Radius selection for circle (FFT) inversion` | `for X analytic in \\|w\\| < R with samples of relative accuracy eps and M points on the circle of radius r, the coefficient a_n is obtained with error about (r/R)**M*(correction of order R**(-n)) from aliasing plus eps*max_(\\|w\\|=r) \\|X\\|*r**(-n) from roundoff; the minimum over r lies near r ~ R*eps**(1/(M+n)) for a pure pole singularity: for X = 1/(1 - w/2), M = 32, n = 10 the relative error is 2.3e-10 at r = 1, 6e-10 at r = 0.5, 5e-6 at r = 0.2 and 1e-4 at r = 1.5 (checked)` |
| 730 | `05a19a53` | `Rule` | `A posteriori aliasing estimate (doubling)` | `the difference between the M-point and 2M-point results estimates the M-point error to within a factor of two when aliasing dominates (checked for 1/(1 - w/2), r = 1.5, M = 32 vs 64); the cost is one extra FFT of length 2M, reusing the M samples at the even positions` |
| 731 | `01bdf981` | `Rule` | `Saddle-point (Hayman) coefficient asymptotics` | `for an admissible X (e.g. entire of fast growth) let r solve r*X'(r)/X(r) = n and b(r) = r*d/dr (r*X'(r)/X(r)); then x_n ~ X(r)/(r**n*sqrt(2*pi*b(r))): for X = e**w, r = n, b = n and the saddle-point value e**n/(n**n*sqrt(2*pi*n)) equals the exact 1/n! times (1 + 1/(12*n) + ...) (Stirling; checked n = 60); the radius r also serves as the optimal circle radius for numerical coefficient extraction when n is large` |
| 732 | `bfc5775d` | `Rule` | `Singularity analysis (Flajolet-Odlyzko transfer): if X(w) ~ K*(1 - w/rho)**(-alpha) as w` | `rho in a Delta-domain (analytic in a slit neighbourhood of the disc of radius rho) and alpha is not a non-positive integer then x_n ~ K*rho**(-n)*n**(alpha - 1)/Gamma(alpha)*(1 + O(1/n)); in s-plane variables rho = e**(-sigma_0*h) so x_n ~ K*e**(sigma_0*h*n)*n**(alpha - 1)/Gamma(alpha); checked for binom(2n, n) = 4**n/sqrt(pi*n)*(1 - 1/(8n) + ...), n = 400` |
| 733 | `8200fa42` | `Rule` | `Prony / linear-prediction pole recovery` | `for x_n = sum_(k=1..K) A_k*p_k**n solve the Hankel system sum_(j=0..K-1) c_j*x_(n+j) = -x_(n+K) (n = 0..K-1) and take the roots of z**K + c_(K-1)*z**(K-1) + ... + c_0 (the poles p_k = e**(s_k*h)); then A_k from the Vandermonde system; cost O(K**3); stable only for small K and low noise (the Hankel matrix has condition number growing exponentially in K): from 6 samples the poles 0.5 and 0.4 +- 0.5i of the test transform are recovered to 1e-10 (checked)` |
| 734 | `a2525e2a` | `Rule` | `Residues after the poles are known (Vandermonde solve) and deflation` | `with p_k known, solve sum_k A_k*p_k**n = x_n for n = 0..K-1 (a Vandermonde system, solved by Bjorck-Pereyra in O(K**2)); strong poles may be subtracted first (deflation) so that weaker poles are determined from the remainder x_n - sum A_k*p_k**n; the reconstruction is validated on the remaining samples (checked: 27 further samples reproduced to 1e-10)` |
| 735 | `189a1def` | `Rule` | `Pade approximant [L/M] of a lattice transform from its first L + M + 1 samples` | `q_0 = 1, sum_(j=1..M) q_j*x_(L+k-j) = -x_(L+k) (k = 1..M), p_i = sum_(j<=min(i, M)) q_j*x_(i-j) (i = 0..L): a rational function that reproduces the series to order L + M and extends the transform beyond its disc of convergence (and into the whole s-plane) when the data are rational of type (L, M): checked [2/3] against the exact transform at w = 0.9 + 0.2i (outside no pole, error 1e-9)` |
| 736 | `e0c88182` | `Rule` | `Wynn epsilon algorithm` | `eps_(-1)^(n) = 0, eps_0^(n) = S_n, eps_(k+1)^(n) = eps_(k-1)^(n+1) + 1/(eps_k^(n+1) - eps_k^(n)); the even columns eps_(2k)^(n) are the Pade approximants [n+k/k] of the series and accelerate slowly convergent or divergent (Abel-summable) sums, e.g. the boundary values F(i*Omega) of a lattice transform: for sum (-1)**n/(n + 1) the plain partial sum of 14 terms has error 3.4e-2 while the column eps_10 reaches 1e-8 (checked); cost O(N**2), cancellation near convergence limits the attainable accuracy` |
| 737 | `fffe1f13` | `Rule` | `Aitken delta-squared and Levin-type transformations: S_n` | `S_n - (S_(n+1) - S_n)**2/(S_(n+2) - 2*S_(n+1) + S_n) is exact for geometric tails (checked on sum 0.7**k); Levin u/t/v transformations use the remainder estimates (n + beta)*a_n, a_n, a_n*a_(n+1)/(a_n - a_(n+1)) and are the standard accelerators for logarithmically convergent series (zeta-type values of the lattice transform at s = 0)` |
| 738 | `a86c0fea` | `Rule` | `AAA rational approximation of transform data` | `given F(z_j) on a grid (e.g. the unit circle of the lattice transform or points on the imaginary axis) the AAA algorithm builds r(z) = sum_k w_k*f_k/(z - z_k) / sum_k w_k/(z - z_k) greedily: add the support point with the largest residual and take w as the smallest right singular vector of the Loewner matrix on the remaining points; poles are the eigenvalues of a generalised (m+1)x(m+1) problem; cost O(M*m**3), stops at tolerance 1e-13 relative; for the test transform z*(z - 0.3)/((z - 0.5)*(z**2 - 0.8*z + 0.41)) sampled at 200 points of the unit circle it stops with 4 support points and returns the poles 0.5, 0.4 +- 0.5i to 1e-10 (checked; Froissart doublets appear for noisy data and are removed by residue thresholds)` |
| 739 | `a5231204` | `Rule` | `Loewner framework (Mayo-Antoulas)` | `for samples (lambda_i, v_i) and (mu_j, w_j) of a rational function of degree d the Loewner matrix L_ij = (v_i - w_j)/(lambda_i - mu_j) has rank exactly d (when enough points are used), and the rational interpolant is read from its SVD (a barycentric/descriptor realisation); exact checks over Q: for r(x) = 1/(x-1) + 2/(x-2) + 3/(x-3) (d = 3) the 3x3 minor is nonzero and the 4x4 and 5x5 determinants vanish (checked with Fractions); data on the lattice circle or imaginary axis are used directly` |
| 740 | `4112ba71` | `Rule` | `Ho-Kalman / Kung realisation from impulse-response data` | `the Hankel matrix of Markov parameters [h_(i+j+1)] of a lattice system of order d has rank d; a minimal realisation (Phi, Gamma, C) follows from a rank-revealing factorisation (SVD) of a block-Hankel matrix and the shift structure (Kung: Phi = S_1**(+) S_2 with truncated singular vectors); exact check over Q for a 3-pole impulse response: H_3 != 0, H_4 = H_5 = 0` |
| 741 | `d9c1459d` | `Rule` | `Chirp z-transform for zoomed evaluation on an arc` | `X(z_k), z_k = A*W**(-k), k = 0..M-1, from N samples costs O((N + M)*log(N + M)) through Bluestein's identity n*k = (n**2 + k**2 - (k - n)**2)/2 (one convolution with the chirp W**(-m**2/2)); with z_k = r*e**(i*(theta_0 + k*d theta)) it zooms the lattice transform onto a frequency band Omega = theta/h, damping c = ln(r)/h; identity checked on a 7-sample example` |
| 742 | `1c6ca1c1` | `Rule` | `Quotient-difference (qd) algorithm for dominant poles: for x_n = sum A_k*p_k**n with \\|p_1\\| > \\|p_2\\| > ...: q_1^(n) = x_(n+1)/x_n, e_0 = 0, e_k^(n) = q_k^(n+1) - q_k^(n) + e_(k-1)^(n+1), q_(k+1)^(n) = q_k^(n+1)*e_k^(n+1)/e_k^(n) converge to p_1, p_2, ... as n` | `inf (Rutishauser; linear convergence with rate \\|p_(k+1)/p_k\\|); needs no linear solve but amplifies noise; checked for x_n = 3*2**n + 5*2**(-n) + 0.7*10**(-n): q_1 -> 2 (error < 1e-5 at n = 20), q_2 -> 0.5` |
| 743 | `c11a7415` | `Rule` | `Contour-moment (Sakurai-Sugiura / Beyn) isolation of poles in a region` | `moments mu_n = (1/(2*pi*i))*oint_Gamma X(z)*z**(n-1) dz over a circle Gamma equal the samples of the part of the sequence generated by the poles inside Gamma (partial-fraction piece), so the Hankel/Prony machinery applied to mu_n recovers only the poles inside Gamma: a spectral filter for clusters or for the slow modes; checked: on \\|z\\| = 0.55 only the pole 0.5 of the test transform is captured, mu_n = A_1*0.5**n to 1e-8 with A_1 = (p - 0.3)/(p**2 - 0.8*p + 0.41) at p = 0.5` |


#### P22.C04 Fast and long-memory evaluation of fractional lattice operators  (leaves 744..749, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 744 | `133c9ab2` | `Rule` | `FFT evaluation of fractional-difference weights` | `the weights g_k(nu) = [w**k](1 - w)**nu for k < N are obtained from M >= 2*N values of (1 - r*e**(2*pi*i*j/M))**nu by one length-M FFT and division by r**k; with r = eps**(1/(2*M)) the aliasing and roundoff errors are both about sqrt(eps) relative to the sup norm of the weights (Lubich/Hairer-Lubich-Schadle radius rule); checked nu = 0.6, N = 64, M = 256: weights agree with the recurrence to 1e-12 (absolute)` |
| 745 | `a034ab39` | `Rule` | `Short-memory principle (truncation of the GL sum)` | `for 0 < nu < 1 the weights satisfy sum_(k>L) \\|g_k\\| ~ L**(-nu)/(nu*\\|Gamma(-nu)\\|), so truncating the history to the last L samples of a bounded input perturbs the fractional difference by at most about M_f*h**(-nu)*L**(-nu)/(nu*\\|Gamma(-nu)\\|) (algebraic, slow: L must be huge for small tolerances; checked nu = 0.6, L = 200 within 15 percent)` |
| 746 | `681e58eb` | `Rule` | `Lubich convolution quadrature (generalised Grunwald-Letnikov)` | `if delta(zeta) is the characteristic function of a stable linear multistep method of order p (BDF1: 1 - zeta, BDF2: (1 - zeta) + (1 - zeta)**2/2, up to BDF6) then the weights omega_k = [zeta**k] (delta(zeta)/h)**nu give a convolution approximation of the fractional operator of order p for sufficiently smooth data vanishing at 0 (with correction terms for non-vanishing starting values), and the Laplace symbol s**nu is replaced by (delta(e**(-s*h))/h)**nu; the GL scheme is the case BDF1` |
| 747 | `c8d5d554` | `Rule` | `Fast convolution for long memory (Hairer-Lubich-Schadle)` | `the history sum y_n = sum_(k<=n) omega_(n-k)*f_k costs O(N**2) naively; splitting the index range into dyadic blocks and evaluating block convolutions by FFT gives O(N*log(N)**2) operations and O(N) memory (or O(N*log N) time with the online scheme); equivalently one evaluates the symbol (delta(zeta)/h)**nu on a contour by a quadrature (Talbot-type, N_q ~ log(1/tol) nodes) and propagates N_q exponentially decaying states` |
| 748 | `7fb072c6` | `Rule` | `Sum-of-exponentials kernel compression` | `the memory kernel k_nu(n) = n**(nu - 1)/Gamma(nu) on n in [1, N] is approximated to relative error tol by sum_(j=1..J) a_j*q_j**n with J = O(log(N)*log(1/tol)) terms (Jiang-Zhang-Zhang-Zhang 2017, Gauss-Laguerre/Gauss-Jacobi nodes in the Laplace representation n**(nu-1) = (1/Gamma(1 - nu))*integral_0^inf e**(-n*x)*x**(-nu) dx); each exponential term is a one-step recursion, so the fractional sum costs O(J) per step and O(J) memory` |
| 749 | `f4803801` | `Rule` | `Inversion of fractional-order transfer functions on the lattice` | `sequences with transform 1/((1 - w)**nu - lambda) (discrete Mittag-Leffler responses) are computed either by the recursion c_n = -(sum_(k>=1) g_k*c_(n-k))/(g_0 - lambda) in O(N**2) or from M-point FFT samples of the transform on a circle \\|w\\| = r < 1 (singularities where (1 - w)**nu = lambda lie at \\|w\\| >= 1 - \\|lambda\\|**(1/nu) for 0 < lambda < 1); agreement to 1e-9 checked for nu = 0.6, lambda = 0.3, M = 128, r = 0.5 (the nearest singularity is w = 1 - lambda**(1/nu) = 0.866)` |


#### P22.C05 Time-scale discretisation error control and structure preservation  (leaves 750..757, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 750 | `13b23be2` | `Rule` | `Step-size estimator for a first-order lattice transform` | `for an order-p approximation L_h = F + c*h**p + O(h**(p+1)) the difference of two resolutions satisfies \\|L_h - L_(h/2)\\| = (1 - 2**(-p))*\\|c\\|*h**p, so the error of the finer value is est/(2**p - 1) and the step for tolerance tol is h_new = h*(tol/err)**(1/p) times a safety factor 0.8-0.9; p = 1 (delta or nabla transform): the finer error equals the difference (checked for the delta transform of e**(-0.7*t): estimate/true = 1.0 within 25 percent at h = 0.02)` |
| 751 | `39c11744` | `Rule` | `Navot-Lyness extrapolation for a power-law start` | `if f(t) ~ t**alpha at t = 0 then L_h{f} = F + sum_(j>=0) c_j*h**(alpha + 1 + j) + (integer powers from the smooth part): Richardson with the exponent alpha + 1 (factor 2**(alpha+1) for halving) removes the leading non-integer term; for f = t**(1/2), s = 1: the raw error falls by 2**1.5 = 2.83 per halving and the extrapolated error by about 2**2.5 = 5.7 (checked); using the known zeta(-alpha - j) coefficients one can subtract the corrections exactly (see the zeta expansion)` |
| 752 | `c512155a` | `Rule` | `Structure preservation by Cayley-Tustin versus Euler maps` | `for x' = J*x with J skew-symmetric the Tustin map (I - h*J/2)**(-1)*(I + h*J/2) is orthogonal (norm conserved, quadratic invariants preserved, the implicit midpoint rule), forward Euler multiplies the norm by (1 + h**2*omega**2)**(1/2) per step and backward Euler divides by the same factor (checked for omega = 2, h = 0.3, n = 50); for Hamiltonian systems symplectic maps (Stormer-Verlet, Gauss collocation) keep energy errors bounded for exponentially long times (backward error analysis)` |
| 753 | `b28bbae6` | `Rule` | `Exponential-integrator (phi-function) form of the exact lattice discretisations` | `phi_1(x) = (e**x - 1)/x, phi_2(x) = (e**x - 1 - x)/x**2; for x' = A*x + B*u: ZOH gives x_(n+1) = e**(A*h)*x_n + h*phi_1(A*h)*B*u_n, the triangle hold (FOH) adds h*phi_2(A*h)*B*(u_(n+1) - u_n); the matrices e**(A*h), phi_1, phi_2 come from one exponential of the augmented matrix [[A, B, 0], [0, 0, I], [0, 0, 0]]*h (Van Loan/Sidje); scalar check: g0 = h*phi_1(-a*h), g1 = h*phi_2(-a*h) agree with the closed forms of the FOH state-space entry` |
| 754 | `677cab0b` | `Rule` | `Scaling and squaring with Pade for e**(A*h)` | `choose s with \|\|A*h\|\|/2**s <= theta_m, evaluate the diagonal Pade approximant r_(m,m) (m = 13 in double precision, theta_13 = 5.37) and square s times (Higham 2005, 2009); backward error <= eps in exact arithmetic with the stated thresholds theta_3 = 0.015, theta_5 = 0.25, theta_7 = 0.95, theta_9 = 2.1, theta_13 = 5.37 (values quoted from memory, not machine-checked here); overscaling is the main failure for non-normal A (Al-Mohy-Higham 2011 reduces it)` |
| 755 | `dfd20ba3` | `Rule` | `Delta-form conditioning for fast sampling` | `a pole at lambda gives z = e**(lambda*h) = 1 + lambda*h + ...; the z-polynomial coefficients differ from those of (z - 1)**d by O(h), so absolute errors eps in the coefficients become errors of size eps/h in lambda computed from z, and in the z-plane roots of multiple clusters amplify as eps**(1/d); with h = 1e-4 and the roots -1, -2 of lambda**2 + 3*lambda + 2 the quadratic formula in z loses 6 digits (error ~1e-12 versus 0 in the delta form; checked ratio > 100): use delta-operator or s-plane coefficients for fast sampling (Middleton-Goodwin)` |
| 756 | `7f5e34b5` | `Rule` | `L-stable maps for stiff modes: for modes with \\|lambda\\|*h >> 1 and Re(lambda) < 0 the update R(h*lambda) should vanish: backward Euler R = 1/(1 - x) and the Radau/BDF/ESDIRK families do, Tustin R` | `-1 gives sign-alternating undamped ringing, so for stiff lattice systems with step-size control combine an A-stable second-order map with an L-stable correction (TR-BDF2, with gamma = 2 - sqrt(2)) or use the exact exponential map when the stiff part is linear` |
| 757 | `830ce8ea` | `Rule` | `TR-BDF2 (composite L-stable second-order map): one trapezoidal substep to t + gamma*h followed by a BDF2 substep with gamma = 2 - sqrt(2) gives an A- and L-stable second-order one-step method with a single Jacobian matrix: R(x)` | `0 as x -> -inf while R(x) = e**x + O(x**3) (checked R(-1e8) = 0 to 1e-6, order at x = 1e-3, \\|R\\| < 1 on the negative axis)` |


#### P22.C06 Certification and error control  (leaves 758..764, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 758 | `d4f12a26` | `Rule` | `Condition number of circle coefficient extraction` | `kappa_n(r) = max_(\\|w\\| = r) \\|X(w)\\|*r**(-n)/\\|x_n\\| bounds the amplification of relative sample errors (eps) into the relative error of x_n: error <= eps*kappa_n(r) + aliasing; for X = 1/(1 - w/2), n = 10, r = 0.2: kappa = 1.1e10 and the observed relative error 5e-6 lies between 0.2 and 20 times eps*kappa (checked)` |
| 759 | `5f8d9206` | `Rule` | `Residual certification by forward recomputation` | `after recovering poles p_k and residues A_k, recompute F(s) = h*sum_k A_k/(1 - p_k*e**(-s*h)) at points not used in the fit (random points of the strip, and several on lines Re(s) = sigma_a + {0.1, 1, 10}) and require the relative residual below the target; a good fit on the fitting grid but a bad one at independent points signals overfitting (spurious Froissart doublets) (checked: reconstruction at 5 random points with 1e-10 agreement)` |
| 760 | `a616f644` | `Rule` | `Two-method comparison` | `compute each sample by two independent routes (recursion or partial fractions versus circle inversion with two radii, or exact rational arithmetic versus floating point) and accept only if they agree to the tolerance; agreement of two methods with different error mechanisms (aliasing versus roundoff versus truncation) is far stronger evidence than a single method with an internal estimate (checked: recursion and the 64-point circle inversion at r = 0.9 agree to 1e-8 on x_0, x_3, x_10, x_25)` |
| 761 | `5d723624` | `Rule` | `Sensitivity of clustered poles (Wilkinson)` | `a pole of multiplicity m splits like eps**(1/m) under a coefficient perturbation eps (a double pole perturbed by 1e-12 splits by 2e-6, checked), so Prony/Pade results near clusters are unreliable as individual poles but reliable as a group: report clusters with their centroid (the mean is perturbed by O(eps)) and use confluent (derivative) forms with polynomial-in-n factors n**j*p**n instead of separate close poles` |
| 762 | `01a0e554` | `Rule` | `Argument-principle certification of stability and pole counts` | `the number of zeros of a polynomial (or of poles minus zeros of a rational function) inside \\|z\\| < 1 equals the winding number of p(e**(i*theta)) about 0, computed from phase increments with a step guarantee \\|Delta arg\\| < pi (use an adaptive grid; refine where \\|p\\| is small); Rouche's theorem certifies a root count in a disc: if \\|g\\| < \\|p\\| on the circle then p + g has the same count (checked: z**3 - 0.9*z**2 + 0.5*z - 0.2 has 3 zeros in the unit disc by winding number)` |
| 763 | `4a8a2e7c` | `Rule` | `Rigorous enclosures by ball arithmetic` | `for validated results evaluate F(s) with interval/ball arithmetic (Arb-style) using the explicit tail bound h*M*q**(N+1)/(1 - q) of the truncation-error entry and certified root isolation (Krawczyk/interval Newton) for the poles of rational lattice transforms; a returned enclosure contains the true value, and failure to isolate a root is reported rather than hidden` |
| 764 | `0140b90d` | `Rule` | `Noise model and regularisation for inversion of measured transform data` | `when F(s_j) = F_true(s_j)*(1 + noise) with noise level delta the inversion from the unit-circle data is a well-posed Fourier-coefficient problem for the low-index samples (error ~ delta) but ill-posed for pole location: use Tikhonov/truncated-SVD on Hankel or Loewner matrices with the threshold tied to delta, or fit rational models by AAA with the stopping tolerance set to the noise (spurious poles then occur only with small residues)` |


#### P22.C07 Structured algorithms, model reduction and rational surrogates for lattice transfer data  (leaves 765..778, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 765 | `afb01c5e` | `Rule` | `Matrix-pencil (ESPRIT-type) pole recovery` | `with H_0 = [x_(i+j)] and H_1 = [x_(i+j+1)] (K x K Hankel matrices of a K-pole sequence) the poles are the generalised eigenvalues of the pencil (H_1, H_0): det(H_1 - z*H_0) = 0 exactly at z = p_k (checked over Q for poles 1/2, 1/3, -2/5 and non-vanishing at 1/7); with noise, replace H_0 and H_1 by the rank-K truncated SVD factors and solve the small eigenproblem (cost O(N*K**2), better conditioned than Prony polynomial rooting; total least squares variants reduce bias)` |
| 766 | `fbc89155` | `Rule` | `Balanced truncation of a lattice system` | `for stable (Phi, Gamma, C) with Gramians W_c = Phi*W_c*Phi**T + Gamma*Gamma**T, W_o = Phi**T*W_o*Phi + C**T*C the Hankel singular values are sigma_i = sqrt(eig(W_c*W_o)) and the largest equals the Hankel norm of the impulse response (the l2 operator norm of the Hankel matrix [h_(i+j+1)]; checked for a 2x2 system: sigma_1 from the Gramians equals the power-iteration value to 1e-6); truncating the balanced realisation to order r gives H_infinity error <= 2*(sigma_(r+1) + ... + sigma_n)` |
| 767 | `314e10d7` | `Rule` | `Moment matching by rational Krylov / Lanczos and IRKA` | `F(s) = C*(z*I - Phi)**(-1)*Gamma of a large system is matched at chosen interpolation points z_j (z = e**(s_j*h)) by projection onto rational Krylov subspaces span{(z_j*I - Phi)**(-1)*Gamma}; the Lanczos process on (Phi, Gamma, C) produces Pade approximants about z = infinity (Pade-via-Lanczos), and IRKA iterates interpolation points to the mirror images of the reduced poles to reach H2-optimality (Gugercin-Antoulas-Beattie); each step needs one sparse shifted solve per point` |
| 768 | `d4f67ee6` | `Rule` | `Vector fitting (Gustavsen-Semlyen) of lattice response data` | `iterate: for starting poles a_k solve the linearised problem sigma(z)*F(z) ~ r(z) with common-denominator basis 1/(z - a_k) in least squares, relocate the poles to the zeros of sigma (eigenvalues of A - b*c**T), repeat until the poles stop moving (usually 3-10 iterations); enforce stability by flipping unstable poles into the unit disc and use relaxed non-triviality constraints; the final residues come from one linear solve (rational surrogate for measured data on the unit circle, textbook description, not machine-checked here)` |
| 769 | `993b8e1b` | `Rule` | `Miller backward recurrence for minimal solutions (Bessel-type sequences)` | `sequences such as I_n(x) (decaying in n) are minimal solutions of the three-term recurrence I_(n-1) = I_(n+1) + (2n/x)*I_n: forward recursion amplifies roundoff like the dominant solution K_n and fails, while backward recursion from an arbitrary start at n = N_0 >> x, normalised by I_0 + 2*sum_(k>=1) I_k = e**x, is stable (checked x = 2.5, N_0 = 60: I_0..I_24 agree with the power series to 1e-11); the same applies to lattice transforms whose coefficient recurrences have a minimal solution (Gautschi, Olver)` |
| 770 | `a0c2219a` | `Rule` | `Abate-Whitt radius for probability generating functions` | `for a probability sequence (0 <= p_n <= 1) the M-point circle inversion at r = 10**(-gamma/M) has aliasing error sum_(m>=1) p_(n+m*M)*r**(m*M) <= r**M/(1 - r**M) ~ 10**(-gamma) and roundoff amplification r**(-n) <= 10**(gamma*n/M): choose M >= 2*n_max to keep the loss below gamma/2 digits (checked: geometric law q = 0.9, gamma = 8, M = 64, n = 0, 5, 20 within 2e-8)` |
| 771 | `be5412f9` | `Rule` | `Chernoff bound from the generating function` | `P(N >= n) <= inf_(w > 1) P(w)/w**n, with the infimum at the saddle point w* solving w*P'(w)/P(w) = n; for Poisson(5) and n = 12: the bound 0.03003 exceeds the exact tail 0.005453 by a factor 5.5 (sound but loose by the prefactor 1/sqrt(2*pi*n*sigma**2); the saddle-point (Lugannani-Rice) approximation below removes this factor); checked bound and tail values` |
| 772 | `4124d52c` | `Rule` | `Monte Carlo estimation of a lattice transform` | `E[w**N] is estimated from m iid samples with standard error sqrt((E[\\|w\\|**(2N)] - \\|E[w**N]\\|**2)/m), exact for Poisson(lambda): E[\\|w\\|**(2N)] = exp(lambda*(\\|w\\|**2 - 1)) (checked); the error is independent of dimension and decays like m**(-1/2): use control variates built from the known transform of a nearby law, antithetic or quasi-Monte-Carlo points for smooth integrands, and exponential tilting (importance sampling with the saddle parameter) for rare events` |
| 773 | `efd06f0a` | `Rule` | `Saddle-point (Lugannani-Rice) tail approximation for lattice laws` | `with K(t) = ln P(e**t), saddle t_hat: K'(t_hat) = n, P(N >= n) ~ 1 - Phi(r_hat) + phi(r_hat)*(1/u_hat - 1/r_hat) (r_hat = sign(t_hat)*sqrt(2*(t_hat*n - K(t_hat))), u_hat = (1 - e**(-t_hat))*sqrt(K''(t_hat)) with the lattice continuity correction), relative error O(1/n) uniformly in the tail (Daniels 1987; textbook statement, not machine-checked here)` |
| 774 | `c2842ef0` | `Rule` | `Rational surrogate for the fractional symbol s**nu (Oustaloup) and its lattice version` | `H(s) = K*prod_(k=-N..N) (s + omega_k')/(s + omega_k) with omega_k' = omega_b*(omega_h/omega_b)**((k + N + (1 - nu)/2)/(2N + 1)), omega_k = omega_b*(omega_h/omega_b)**((k + N + (1 + nu)/2)/(2N + 1)), K = omega_h**nu approximates s**nu in the band [omega_b, omega_h] with log-spaced poles and zeros; for nu = 0.5, N = 4, [0.01, 100] the magnitude error is below 0.05 dB on 0.1..10 rad/s (checked); mapping each pole/zero by the exact map z = e**(s*h) or by Tustin gives a finite-order lattice filter (stable and minimum phase because poles and zeros interlace on the negative real axis)` |
| 775 | `7ab3b9a7` | `Rule` | `Structured solvers for the Hankel and Toeplitz systems of Pade and Prony` | `the Hankel/Toeplitz systems of size K are solved in O(K**2) by Levinson-Durbin/Trench or Schur recursions and in O(K*log(K)**2) by superfast (Bitmead-Anderson, Gohberg-Semencul) algorithms; weak stability requires pivoting-free variants with look-ahead near singular leading minors; the Vandermonde systems for residues are solved in O(K**2) by Bjorck-Pereyra with accuracy independent of the Vandermonde condition number for positive ordered nodes` |
| 776 | `ebc02efd` | `Rule` | `Randomised low-rank Hankel compression` | `for a long sequence with N >> K poles, form the Hankel matrix implicitly (fast matrix-vector products by FFT convolution in O(N*log N)) and compute its rank-K sketch with a randomised range finder (Halko-Martinsson-Tropp: Y = H*Omega, QR, small SVD; oversampling 5-10, 1-2 power iterations): cost O(N*K*log N), error within a modest factor of the best rank-K approximation; the poles follow from the shift-invariance of the left singular vectors` |
| 777 | `fd4b1c74` | `Rule` | `Compensated summation and scaling for lattice sums` | `evaluating h*sum f(n*h)*w**n near \\|w\\| = 1 (slowly decaying or oscillatory terms) adds N roundoff errors of relative size eps: use Neumaier compensated summation or pairwise summation to reduce the growth from O(N*eps) to O(eps) or O(eps*log N); for products prod 1/(1 + mu_j*z) on time scales accumulate logarithms (sum of log\\|1 + mu_j*z\\| and arguments) to avoid underflow, and rescale the sequence by r**n so that no intermediate leaves the floating-point range` |
| 778 | `ca0709a1` | `Rule` | `Exponential tilting through the transform: the tilted law p_n*e**(t*n)/P(e**t) has generating function P(w*e**t)/P(e**t): the Laplace-variable shift s` | `s - t; Poisson(lambda) tilts to Poisson(lambda*e**t) (checked); sampling from the tilted law at the saddle value makes rare-event estimators have bounded relative error` |


#### P22.C08 Divergent, singular and boundary cases of the lattice transform  (leaves 779..783, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 779 | `98299777` | `Rule` | `Darboux method for several singularities on the circle: if X(w) = (1 - w)**(-1/2)*(1 + w)**(-1/2) = (1 - w**2)**(-1/2) has singularities at w = 1 and w = -1, the contributions add: x_n ~ (1 + (-1)**n)/sqrt(2*pi*n) (each point contributes K_j*(1 - w/rho_j)**(-alpha)` | `K_j*rho_j**(-n)*n**(alpha-1)/Gamma(alpha), with K_(+1) = K_(-1) = 2**(-1/2)); exact x_(2m) = binom(2m, m)/4**m (checked n = 400: relative error below 1/(4n)); in the s-plane the two points are s = 0 and s = i*pi/h on the same line Re(s) = 0` |
| 780 | `1da2034e` | `Rule` | `Estimating the abscissa from data` | `sigma_a*h = limsup (1/n)*ln\\|x_n\\|; numerically fit ln\\|x_n\\| = c_0 + n*ln(rho) + (alpha - 1)*ln(n) over a tail window by least squares (three parameters) rather than reading ln\\|x_n\\|/n, whose convergence is only O(ln(n)/n); for x_n = (n + 1)**3*0.7**n the slope over n in [300, 399] is ln(0.7) to 1e-2 (checked, two-parameter fit)` |
| 781 | `352658eb` | `Rule` | `Borel (Borel-Laplace) resummation when the region of convergence is empty` | `for x_n with factorial growth (sigma_a = +inf, e.g. x_n = (-1)**n*n!) the formal transform sum x_n*w**n is summed by A(w) = integral_0^inf e**(-t)*B(w*t) dt with B(u) = sum x_n*u**n/n! (here B(u) = 1/(1 + u)): for x = 0.1 the value is 0.9156 (checked), while the optimal truncation of the divergent series (smallest term n = 9..10, size 3.6e-4) agrees with it to within twice that smallest term; Pade-Borel approximants extend the summability beyond the Borel disc` |
| 782 | `21258e47` | `Rule` | `Summability methods for boundary values (Abel, Cesaro, Borel, Euler)` | `when sum x_n*e**(-i*Omega*n*h) diverges the boundary value of the transform is defined by Abel summation lim_(epsilon->0+) F(epsilon + i*Omega) (distributional limit; poles on the axis give delta and principal-value parts), Cesaro (C,1) means (1/N)*sum_(m<N) S_m (Fejer kernel: convergent for the Fourier series of an L1 function at Lebesgue points), or Euler transformations for alternating tails; Abel summability is implied by Cesaro summability, and Cesaro by convergence` |
| 783 | `2533d786` | `Rule` | `Analytic continuation of F outside the region of convergence` | `for rational F the closed form continues F to the whole s-plane (poles at s_k + 2*pi*i*m/h); for algebraic or D-finite F continue along paths by the ODE (Taylor steps of radius < distance to the nearest singularity, error control by majorants) or by Pade/AAA approximation on a region; numerical continuation from noisy data is ill-posed (Hadamard): stability needs a bound on the extent of the continuation and regularisation (Tikhonov, truncated SVD, or conformal-map-based Cauchy-problem solvers)` |


#### P22.C09 Non-uniform sampling, streaming and super-resolution  (leaves 784..789, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 784 | `1e446bed` | `Rule` | `NUFFT evaluation on non-uniform time scales` | `for samples at irregular times t_j (not a lattice) the sums sum_j f_j*e**(-s_k*t_j) are evaluated in O((N + M)*log(N + M) + (N + M)*w) by the non-uniform FFT: spread onto a fine uniform grid with an exponential-of-semicircle kernel exp(beta*(sqrt(1 - x**2) - 1)) of width w = ceil(log10(1/eps)) + 1 and beta ~ 2.3*w (upsampling factor 2), FFT, then deconvolve (Barnett-Magland-af Klinteberg FINUFFT; kernel constants quoted from memory, not machine-checked here); the direct sum is O(N*M)` |
| 785 | `cfa035b9` | `Rule` | `Streaming evaluation (sliding Goertzel / sliding DFT)` | `for a window of N samples sliding by one sample the bin X_k(n) = sum_(m=0..N-1) x_(n-m)*e**(-2*pi*i*k*m/N) obeys X_k(n+1) = e**(2*pi*i*k/N)*(X_k(n) + x_(n+1) - x_(n+1-N)): O(1) per bin per sample; the recursion has poles on the unit circle (marginal), so roundoff accumulates linearly: use damping factors r < 1 (r**N ~ 1e-3...1e-6 correction) or periodic re-initialisation; exact over the integers (Fraction or fixed-point with guard bits)` |
| 786 | `0acf390b` | `Rule` | `Super-resolution of poles from a short record (atomic-norm minimisation)` | `if the poles z_k = e**(i*theta_k) on the unit circle are separated by at least about 2/f_c in frequency cycles (f_c the cutoff, N = 2*f_c + 1 samples; Candes-Fernandez-Granda 2014, constants quoted from memory) then the noiseless sequence x_n = sum A_k*e**(i*n*theta_k) is recovered exactly by minimising the total variation (atomic) norm subject to the observed samples, a semidefinite program in the Toeplitz matrix of size N; below the separation Prony-type methods remain exact in the noiseless case but are exponentially ill-conditioned in the noise` |
| 787 | `c394bd18` | `Rule` | `Frequency-estimation accuracy bound (Cramer-Rao)` | `for a single complex exponential A*e**(i*(omega*n + phi)) observed for n = 0..N-1 in complex white noise of variance sigma**2 the variance of any unbiased frequency estimator satisfies var(omega) >= 6*sigma**2/(A**2*N*(N**2 - 1)), decaying like N**(-3); the Prony/matrix-pencil estimators reach the bound at high signal-to-noise ratio (textbook statement, constant quoted from memory)` |
| 788 | `379eae49` | `Rule` | `Interpolation of F on the axis by barycentric rational functions` | `for fast evaluation of a smooth 2*pi/h-periodic F on the imaginary axis between expensive evaluations use trigonometric interpolation (spectrally accurate if F(i*Omega) is analytic in a strip \\|Im(Omega)\\| < a: the error with M equispaced nodes per period decays like e**(-a*h*M/2)) or barycentric rational interpolation (Floater-Hormann blending degree d: pole-free, error O(h_node**(d+1))); near poles close to the axis the strip width a is small and the number of nodes must scale like 1/a` |
| 789 | `7116abd7` | `Rule` | `Cost summary of the recovery methods` | `recursion for a rational transform O(N*d); partial fractions O(d**2) after rooting; circle FFT O(M*log M) per M samples (plus M transform evaluations); Berlekamp-Massey O(d**2); Hankel-determinant rationality test O(d**3) (or O(d**2) by fast methods); Pade and Prony O(K**3) (O(K**2) with Levinson); matrix pencil and ESPRIT O(N*K**2) with SVD; AAA O(M*m**3); Loewner and balanced truncation O(n**3) with dense linear algebra; Chirp-z O((N + M)*log(N + M)); NUFFT O((N + M)*log + (N + M)*w); the transform evaluation itself F(s) = h*P(w)/Q(w) is O(d) per point by Horner` |


# 17. REGENERATION
Rebuild `.vdlaplace` from `discrete-laplace-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
