# FOURIER TREE CONTAINER — `FourierTree` (`$std::tree::fourier`) : A FROZEN, ASYNC-ACCESSIBLE FOURIER-RULE TREE OVER THE ENTIRE `fourier-transforms.md` CATALOG

- **NOTE**: New **sub-namespace member** `$std::tree::fourier` of the **`std-graph-tree`** package ([`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md), `$default` scope). It follows the same container conventions as `$std::tree::grad` and `$std::tree::integral`, adding an **11th tree family: Fourier-transform rule trees**.
- **NOTE**: The tree is a **read-optimized, immutable, arena-packed index of Fourier transform rules and spectral pairs**. Its leaves are **exactly the 1693 entries** of [`fourier-transforms.md`](./fourier-transforms.md) (1350 table rows + 343 rule lines). Nothing in that file is omitted; the complete catalog is embedded in §16 and checked against the source by line (§16.3).
- **NOTE**: Consumers are the symbolic Fourier/spectral solver, `$std::signals`, `$std::advmath`, spectral PDE solvers, and documentation/query tooling.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`).
- **NOTE**: In the state machine (`$stmac`), every individual state is defined as an individual `$struct: $state_*`.
- **NOTE**: Numbers in §5 and §16 marked *computed* were produced by the generator from `fourier-transforms.md` (source SHA-256 in §16.3).

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK

## 1.1 What a Fourier Tree is
A **Fourier Tree** answers: *"given a time/space-domain expression head (and dimension/shape), what is its continuous/discrete/tempered Fourier transform `F(w)` (or `F(k)`), what are its convergence/strip-of-analyticity conditions, and should it emit a closed form, a distribution, or an FFT/quadrature fallback?"*

## 1.2 Design goals
- `O(1)` CHD perfect-hash point lookup; 8-byte hot leaves; branch-level metadata inheritance; `.vft` zero-copy mmap; wait-free epoch-reclaimed reads (`FourierEpochGuard`); exhaustive §16 coverage.

## 1.3 Position in the stack
```mermaid
flowchart LR
    CAT["fourier-transforms.md<br/>(1693 entries)"] --> BLD["FourierTreeBuilder"] --> VFT[".vft (mmap, CRC32C)"] --> TREE["FourierTree"] --> EMIT["FourierEmitter / FFTFallback"]
```

---

# 2. SUB-NAMESPACE ARCHITECTURE & ASYMPTOTIC COMPLEXITY OVERVIEW

| Symbol | Kind | Role | Key Time Complexity | Key Space |
| :--- | :--- | :--- | :--- | :--- |
| **`FourierTree`** | frozen container | Immutable Fourier-rule tree | `O(1)` lookup; `O(1)` subtree slice | `O(N)` |
| **`FourierTreeBuilder`** | builder | Parse, hash-cons, build PHF, emit `.vft` | `O(N + T)` | `O(N + T)` |
| **`FourierTreeView`** | zero-copy view | mmap'd `.vft` | `O(1)` open | `O(1)` resident |
| **`FourierAsyncService`** | async front | `$async` batch lookup & lazy compile | wait-free read | ring buffers |

---

# 3. THE TREE: TAXONOMY OF THE CATALOG

| Level | Name | Count (*computed*) |
| :-: | :--- | :-: |
| 0 | Root (`fourier`) | 1 |
| 1 | **Part** | 7 |
| 2 | **Chapter** | 65 |
| 3 | **Group** | 115 |
| 4 | **Leaf** (163 rules + 1350 rows) | 1693 |

Total branch records: **188**.

---

# 4. DATA MODEL: ENUMS & PACKED RECORDS

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: FourierKind : u8 {
    StructuralRule = 0, ClosedForm = 1, SpecialFunc = 2, TemperedDist = 3,
    MatrixSpectral = 4, TensorNDFFT = 5, DiscreteDFT = 6, NumericFFT = 7
}
$enum: CostClass : u8 { C0_Arith = 0, C1_Elementary = 1, C2_Special = 2, C3_Structured = 3, C4_Iterative = 4 }
$enum: CompilePolicy : u8 { EagerAtBuild = 0, LazyOnFirstUse = 1 }
$enum: ArgShape : u8 { Scalar = 0, UnaryFn = 1, BinaryFn = 2, VectorArg = 3, MatrixArg = 4, TensorArg = 5, NAry = 6 }
$struct: FourierLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: FourierBranchMeta { u8 fourier_kind; u8 cost_class; u8 compile_policy; u8 vmem_tier; u16 default_flags; u16 reserved; } # 8 bytes
$struct: FourierBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: FourierLeafCold { u32 expr_str_off; u32 ft_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

---

# 5. MEMORY LAYOUT, `$vmem` TIERS & BUDGET

| Component | Formula | Bytes (*computed*) |
| :--- | :--- | ---: |
| `FourierLeafHot[]` | `1693 * 8 B` | 13544 B |
| `FourierBranchRecord[]` | `188 * 16 B` | 3008 B |
| `FourierBranchMeta[]` | `188 * 8 B` | 1504 B |
| `FourierHeadIndex` (PHF) | `2116 slots * 8 B` | 16928 B |
| **Total Hot Index (Tier 0)** | **sum** | **34984 B (~34.2 KiB)** |
| `FourierLeafCold[]` (Tier 4) | `1693 * 16 B` | 27088 B |

---

# 6. CONTAINER CLASSES & API

```vetra
$struct: FourierLookupKey { u32 key32; u8 shape; }
$struct: FourierRuleRef   { u32 leaf_id; u16 branch_id; u16 prog_id; u8 kind; u8 cost; }
$class: FourierTree {
    $fn: "lookup"(&$self, &FourierLookupKey k) -> Option[FourierRuleRef];
    $fn: "lookup_slice"(&$self, u16 branch_id) -> Slice[FourierLeafHot];
}
$class: FourierTreeBuilder {
    $fn: "new"() -> FourierTreeBuilder;
    $fn: "ingest_markdown"(&$mut self, str path) -> Result[u32, str];
    $fn: "build_frozen"(&$mut self) -> Result[FourierTree, str];
    $fn: "write_vft"(&$self, str path) -> Result[u64, str];
}
$class: FourierTreeView {
    $fn: "open_mmap"(str path) -> Result[FourierTreeView, str];
    $fn: "lookup"(&$self, &FourierLookupKey k) -> Option[FourierRuleRef];
}
```

---

# 7. LOOKUP ALGORITHMS (FIVE ACCESS PATHS)
Point lookup via 32-bit FNV-1a + CHD perfect hash (`O(1)`, <= 2 probes); expression head + shape disambiguation; duplicate-key domain resolution; `O(1)` subtree slice `[leaf_lo, leaf_hi)`; cold radix prefix search; 8-wide SIMD batch lookup.

# 8. RULE PROGRAMS & HASH-CONSING
Stack VM ops (`TIME_SHIFT`, `FREQ_SHIFT`, `SCALE`, `DIFF_IW`, `CONV_MUL`, `DELTA`, `SINC`, `EXP`, `FFT_FALLBACK`) hash-consed across leaves.

# 9. FOURIER EMISSION, CONVENTIONS & DISTRIBUTIONS
Primary convention `integral f(t) e**(-i*w*t) dt` converts on the fly to ordinary frequency `f` (`w = 2*pi*f`) or unitary (`1/sqrt(2*pi)`); tempered distributions (`delta`, `delta'`, `P.V.(1/w)`) carry distribution flags; non-closed-form kernels route to FFT / oscillatory Gauss-Kronrod quadrature.

# 10. ASYNCHRONOUS ACCESS MODEL
Wait-free readers with `FourierEpochGuard` EBR; `$async` `$tc`-ordered batch lookup; single-writer path-copied `FourierTreeCow`.

# 11. `$std::signals` & SPECTRAL PDE INTEGRATION CONTRACT
`FourierEmitter` supplies symbolic spectra to `$std::signals` and k-space PDE operators (`grad -> i*k`, `Laplacian -> -||k||**2`).

# 12. FILE FORMAT `.vft` (ZERO-COPY, CRC-PROTECTED)
Magic `"VFT1"`, 64B-aligned sections, embedded SHA-256 of `fourier-transforms.md`, CRC32C verified in `O(1)` by `open_mmap`.

# 13. FORMAL STATE MACHINE (`$stmac`) & ERRORS (`E8141..E8152`)

```vetra
$struct: $state_ftree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_ftree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_ftree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_ftree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_ftree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_ftree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_ftree_cow_staging    { $id: 6; u32 base_epoch; u32 staged_leaves; }
$struct: $state_ftree_publishing     { $id: 7; u32 new_epoch; }
$struct: $state_ftree_reclaiming     { $id: 8; u64 reclaimed_versions; }
$struct: $state_ftree_corrupted      { $id: 9; str error_code; str detail; }

$stmac: ($name <- "fourier_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_ftree_empty;
    $transition: ($from <- &$state_ftree_empty,          $to <- &$state_ftree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_ftree_ingesting; }
    $transition: ($from <- &$state_ftree_ingesting,      $to <- &$state_ftree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_ftree_canonicalizing; }
    $transition: ($from <- &$state_ftree_canonicalizing, $to <- &$state_ftree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_ftree_phf_building; }
    $transition: ($from <- &$state_ftree_phf_building,   $to <- &$state_ftree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_ftree_frozen_ready; }
    $transition: ($from <- &$state_ftree_empty,          $to <- &$state_ftree_mmap_readonly,  $guard <- (vft_opened == true))             { $current_state <- &$state_ftree_mmap_readonly; }
    $transition: ($from <- &$state_ftree_mmap_readonly,  $to <- &$state_ftree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_ftree_corrupted; }
}

$struct: FourierRuleNotFound        { u32 code <- 8141u; str error_id <- "E8141"; str head; u8 shape; str message; }
$struct: FourierDomainViolation     { u32 code <- 8142u; str error_id <- "E8142"; u32 leaf; str guard_note; str message; }
$struct: FourierRuleCompileError    { u32 code <- 8143u; str error_id <- "E8143"; u32 leaf; str stage; str message; }
$struct: FourierTreeFormatError     { u32 code <- 8144u; str error_id <- "E8144"; str field; str message; }
$struct: FourierEpochStale          { u32 code <- 8145u; str error_id <- "E8145"; u32 base_epoch; u32 current_epoch; str message; }
$struct: FourierNonIntegrable       { u32 code <- 8146u; str error_id <- "E8146"; u32 leaf; str growth_note; str message; }
$struct: FourierHashBuildFailure    { u32 code <- 8147u; str error_id <- "E8147"; u32 attempts; u32 keys; str message; }
$struct: FourierCatalogCorruptError { u32 code <- 8148u; str error_id <- "E8148"; u32 section; u32 expected_crc; u32 actual_crc; str message; }
$struct: FourierCompileQueueFull    { u32 code <- 8149u; str error_id <- "E8149"; u32 capacity; str message; }
$struct: FourierShapeMismatch       { u32 code <- 8150u; str error_id <- "E8150"; u32 leaf; str expected_kind; str got; str message; }
$struct: FourierNoClosedForm        { u32 code <- 8151u; str error_id <- "E8151"; u32 leaf; str fallback_note; str message; }
$struct: FourierDuplicateRuleKey    { u32 code <- 8152u; str error_id <- "E8152"; u32 key32; u32 existing_leaf; str message; }
```

---

# 14. COMPLETE EXPORT DECLARATIONS (`$export`) & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { LeafKind, FourierKind, CostClass, CompilePolicy, ArgShape },
    $struct: { FourierLeafHot, FourierBranchRecord, FourierBranchMeta, FourierLeafCold, FourierLookupKey, FourierRuleRef,
               $state_ftree_empty, $state_ftree_ingesting, $state_ftree_canonicalizing, $state_ftree_phf_building, $state_ftree_frozen_ready,
               $state_ftree_mmap_readonly, $state_ftree_cow_staging, $state_ftree_publishing, $state_ftree_reclaiming, $state_ftree_corrupted,
               FourierRuleNotFound, FourierDomainViolation, FourierRuleCompileError, FourierTreeFormatError, FourierEpochStale, FourierNonIntegrable,
               FourierHashBuildFailure, FourierCatalogCorruptError, FourierCompileQueueFull, FourierShapeMismatch, FourierNoClosedForm, FourierDuplicateRuleKey },
    $obj:    { FourierTree, FourierTreeBuilder, FourierTreeView },
    $stmac:  { fourier_tree_lifecycle_fsm }
};
```

---

# 15. REFERENCE ADDENDUM: CONTRACTS, EDGE CASES, TESTS, PERFORMANCE
- Cross-links: [`derivatives.md`](../grad/derivatives.md), [`integrals.md`](../integral/integrals.md), [`fourier-transforms.md`](./fourier-transforms.md).

---

# 16. THE COMPLETE CATALOG TREE (EVERY `fourier-transforms.md` ENTRY AS A LEAF)

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves | fourier_kind | cost | compile | tier |
|:---|:---|---:|---:|---:|:---|:---|:---|:---|
| **P01** | **Foundations** | 0 | 89 | 89 |  |  |  |  |
| P01.C01 | Core rules | 0 | 20 | 20 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P01.C02 | Fourier Transforms Table | 20 | 83 | 63 | ClosedForm | C1_Elementary | EagerAtBuild | 0 |
| P01.C03 | Higher-order patterns (nth derivative / nth moment in Fourier domain) | 83 | 89 | 6 | ClosedForm | C1_Elementary | EagerAtBuild | 0 |
| **P02** | **ADVANCED** | 89 | 170 | 81 |  |  |  |  |
| P02.C01 | Advanced Fourier Rules | 89 | 113 | 24 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P02.C02 | Activation Functions (machine learning, tempered distribution / spectral forms) | 113 | 129 | 16 | TemperedDist | C2_Special | LazyOnFirstUse | 2 |
| P02.C03 | Softmax & Loss Functions (spectral domain) | 129 | 134 | 5 | TemperedDist | C2_Special | LazyOnFirstUse | 2 |
| P02.C04 | Statistics and Probability (Characteristic Functions phi_X(w) = F{f_X}(-w) = E[e**(i*w*X)]) | 134 | 148 | 14 | ClosedForm | C1_Elementary | EagerAtBuild | 0 |
| P02.C05 | Special Functions | 148 | 162 | 14 | SpecialFunc | C2_Special | LazyOnFirstUse | 2 |
| P02.C06 | Vector and Matrix Calculus (k-space / spectral forms) | 162 | 170 | 8 | MatrixSpectral | C3_Structured | LazyOnFirstUse | 2 |
| **P03** | **FOURIER TRANSFORM CALCULATOR COVERAGE** | 170 | 219 | 49 |  |  |  |  |
| P03.C01 | Core Fourier Rules (explicit forms) | 170 | 179 | 9 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P03.C02 | Basic and Algebraic | 179 | 191 | 12 | ClosedForm | C1_Elementary | EagerAtBuild | 0 |
| P03.C03 | Exponentials and Logarithms | 191 | 197 | 6 | ClosedForm | C1_Elementary | EagerAtBuild | 0 |
| P03.C04 | Trigonometry | 197 | 203 | 6 | ClosedForm | C1_Elementary | EagerAtBuild | 0 |
| P03.C05 | Inverse Trigonometry | 203 | 204 | 1 | ClosedForm | C1_Elementary | EagerAtBuild | 0 |
| P03.C06 | Hyperbolic | 204 | 209 | 5 | ClosedForm | C1_Elementary | EagerAtBuild | 0 |
| P03.C07 | Inverse Hyperbolic | 209 | 210 | 1 | ClosedForm | C1_Elementary | EagerAtBuild | 0 |
| P03.C08 | Error Functions | 210 | 213 | 3 | SpecialFunc | C2_Special | LazyOnFirstUse | 2 |
| P03.C09 | Gamma and Beta | 213 | 215 | 2 | SpecialFunc | C2_Special | LazyOnFirstUse | 2 |
| P03.C10 | Lambert W, Polygamma and Integral Functions | 215 | 219 | 4 | SpecialFunc | C2_Special | LazyOnFirstUse | 2 |
| **P04** | **SENTINEL ACTIVATION LIBRARY (deep_learning/activations)** | 219 | 537 | 318 |  |  |  |  |
| P04.C01 | Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid families (base activations and costly variants) | 219 | 306 | 87 | TemperedDist | C2_Special | LazyOnFirstUse | 2 |
| P04.C02 | Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased families | 306 | 369 | 63 | TemperedDist | C2_Special | LazyOnFirstUse | 2 |
| P04.C03 | Activations: Adaptive: complex, EIS, fractional, locally-adaptive, misc, mixture, neuron-adaptive, piecewise (spline, rational, Fourier, Chebyshev, lookup) | 369 | 443 | 74 | TemperedDist | C2_Special | LazyOnFirstUse | 2 |
| P04.C04 | Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / SquareRoot / WeightedSigmoid, Complex, Convolution, Gated Linear Units | 443 | 537 | 94 | TemperedDist | C2_Special | LazyOnFirstUse | 2 |
| **P05** | **POLYNOMIAL, ALGEBRAIC, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND** | 537 | 584 | 47 |  |  |  |  |
| P05.C01 | Polynomial Space | 537 | 544 | 7 | ClosedForm | C1_Elementary | EagerAtBuild | 0 |
| P05.C02 | Vector Space and Vector Calculus (Euclidean R**n unless noted) | 544 | 554 | 10 | MatrixSpectral | C3_Structured | LazyOnFirstUse | 2 |
| P05.C03 | Function Spaces and Tempered Distributions | 554 | 560 | 6 | TemperedDist | C3_Structured | LazyOnFirstUse | 4 |
| P05.C04 | Tensors (nD FFT and spectral tensor fields) | 560 | 563 | 3 | TensorNDFFT | C3_Structured | LazyOnFirstUse | 4 |
| P05.C05 | Matrices (circulant diagonalization, resolvents, spectral measures) | 563 | 569 | 6 | MatrixSpectral | C3_Structured | LazyOnFirstUse | 2 |
| P05.C06 | Number Theory and Discrete Structures | 569 | 575 | 6 | DiscreteDFT | C2_Special | LazyOnFirstUse | 4 |
| P05.C07 | Discrete, q-, Time-Scale and Stochastic Calculus | 575 | 584 | 9 | DiscreteDFT | C2_Special | LazyOnFirstUse | 4 |
| **P06** | **CONVENTIONS, THEOREMS AND PROPERTIES (EXTENDED)** | 584 | 1513 | 929 |  |  |  |  |
| P06.C01 | Core Rules | 584 | 694 | 110 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C02 | Corrected and extended one-dimensional pairs, algebraic and exponential families (convention A) | 694 | 730 | 36 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C03 | Gaussian family, chirps, Hermite and Mexican-hat pairs (convention A unless noted) | 730 | 747 | 17 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C04 | Time-limited, polynomial-window and pulse pairs (convention A) | 747 | 766 | 19 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C05 | Trigonometric, modulated and oscillatory pairs (convention A) | 766 | 786 | 20 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C06 | Window functions with spectral constants (periodic windows, N = 64, bins = 1/N cycles per sample; values computed numerically, 3 dB bandwidth and ENBW in DFT bins, sidelobe = highest sidelobe relative to the main lobe) | 786 | 824 | 38 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C07 | Bessel, Airy, Voigt and related special-function pairs (convention A) | 824 | 836 | 12 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C08 | Distributions, delta calculus and generalized functions (convention A) | 836 | 881 | 45 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C09 | Multidimensional and radial Fourier transforms (convention A in R**n with F(k) = integral f(x) e**(-i*k.x) d**n x, r = \|x\|, kappa = \|k\|) | 881 | 932 | 51 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C10 | Sine, cosine and Hartley transforms, Mellin and Laplace relations, Hilbert transform and analytic signal | 932 | 994 | 62 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C11 | Characteristic functions phi_X(w) = E[e**(i*w*X)] = F{f_X}(-w) of standard distributions (phi_X(w) uses e**(+i*w*x), the forward transform F{f_X}(w) is phi_X(-w)) | 994 | 1069 | 75 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C12 | Fourier series on the circle and torus (period 2*pi unless stated; c_k = (1/(2*pi)) integral(-pi..pi) f(t) e**(-i*k*t) dt, f ~ sum_k c_k e**(i*k*t)) | 1069 | 1147 | 78 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C13 | Discrete-time Fourier transform (DTFT, X(w) = sum_n x[n] e**(-i*w*n), 2*pi-periodic) | 1147 | 1184 | 37 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C14 | Discrete Fourier transform (DFT, X[k] = sum_(n=0..N-1) x[n] W**(k*n), W = e**(-2*pi*i/N)) pairs and properties | 1184 | 1224 | 40 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C15 | Fast Fourier transform algorithms and exact operation counts (N = transform length, complex data unless stated) | 1224 | 1261 | 37 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C16 | Poisson summation, sampling theory and compressed sensing | 1261 | 1292 | 31 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C17 | Time-frequency analysis (STFT, Gabor, Wigner, ambiguity, wavelets, fractional and linear canonical transforms, Zak transform, frames) | 1292 | 1329 | 37 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C18 | Fourier analysis on groups and Boolean functions | 1329 | 1357 | 28 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C19 | Spectral estimation (power spectral density of stationary signals) | 1357 | 1378 | 21 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C20 | Fourier methods for ODEs and PDEs with standard kernels (convention A, F(k) = integral f e**(-i*k*x) dx) | 1378 | 1412 | 34 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C21 | Optics, imaging and scattering | 1412 | 1456 | 44 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C22 | Quantum mechanics and field theory in momentum space | 1456 | 1478 | 22 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P06.C23 | Machine learning and signal-processing bridges | 1478 | 1513 | 35 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| **P07** | **FALLBACK AND APPROXIMATION METHODS: FOURIER** | 1513 | 1693 | 180 |  |  |  |  |
| P07.C01 | Fourier Fallback Diagnosis - Choosing a Method When No Catalog Row Applies | 1513 | 1521 | 8 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C02 | Oscillatory Quadrature of the Fourier Integral (Filon, Levin, Hermite-Filon) | 1521 | 1545 | 24 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C03 | FFT-Based Approximation of the Fourier Transform (Aliasing, Leakage, Windows) | 1545 | 1567 | 22 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C04 | Fractional, Chirp and Sinc-Interpolation Alternatives | 1567 | 1575 | 8 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C05 | Non-Uniform Sampling and Gridding | 1575 | 1589 | 14 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C06 | Asymptotic and Singularity-Based Approximations of F(w) for Large w | 1589 | 1599 | 10 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C07 | Rational, Exponential-Sum and Prony-Type Approximation | 1599 | 1612 | 13 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C08 | Distributional and Regularized Transforms | 1612 | 1620 | 8 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C09 | Noisy Data, Deconvolution and Spectral Estimation | 1620 | 1629 | 9 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C10 | Higher Dimension, Hankel Reduction and Radial Symmetry | 1629 | 1648 | 19 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C11 | Routine-Level Algorithms and Parameter Rules (Method Descriptions, Not Libraries) | 1648 | 1667 | 19 | StructuralRule | C0_Arith | EagerAtBuild | 0 |
| P07.C12 | Failure Counterexamples and Safe Reformulations for Fourier Evaluation | 1667 | 1693 | 26 | StructuralRule | C0_Arith | EagerAtBuild | 0 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `fourier-transforms.md`, 2077 lines, SHA-256 `a233d5867e2cb6d384255b4c168c51e1f54c0fd4285ba1f5f526d4bdf73432d0` |
| Table rows parsed | 1350 |
| Rule lines parsed | 343 |
| **Leaves emitted below** | **1693** |
| Source pipe-lines accounted for | 1511 = 1350 rows + 343 rule rows + 49 header rows + 49 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1693 of 1693 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations  (leaves 0..88)


#### P01.C01 Core rules  (leaves 0..19, 20 leaves)

> Scope: Fourier transforms (tempered-distribution, spectral, and windowed-FFT forms) of all 318 Sentinel activation families from derivatives.md and integrals.md.

*Source note*: Convention: F{f(t)}(w) = F(w) = integral(-inf..inf) f(t) * e**(-i*w*t) dt; Inverse: f(t) = (1/(2*pi)) * integral(-inf..inf) F(w) * e**(i*w*t) dw. (Ordinary frequency f = w/(2*pi): replace w -> 2*pi*f; unitary: multiply by 1/sqrt(2*pi)).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `e4fb9371` | `Rule` | `Linearity: F{a*f(t) + b*g(t)}(w)` | `a*F(w) + b*G(w)` |
| 1 | `e72fd38e` | `Rule` | `Time Shifting: F{f(t - t0)}(w)` | `e**(-i*w*t0) * F(w)` |
| 2 | `8aecaad5` | `Rule` | `Frequency Shifting (Modulation): F{e**(i*w0*t) * f(t)}(w)` | `F(w - w0)` |
| 3 | `649c37e3` | `Rule` | `Time Scaling (a != 0): F{f(a*t)}(w)` | `(1 / \|a\|) * F(w / a)` |
| 4 | `d0cab71e` | `Rule` | `Time Reversal: F{f(-t)}(w)` | `F(-w)` |
| 5 | `5daf361b` | `Rule` | `Complex Conjugation: F{f*(t)}(w)` | `F*(-w)` |
| 6 | `c94b8ea6` | `Rule` | `Duality: F{F(t)}(w)` | `2*pi * f(-w)` |
| 7 | `2e62b1e0` | `Rule` | `Time Differentiation (1st): F{f'(t)}(w)` | `i*w * F(w)` |
| 8 | `078cf082` | `Rule` | `Time Differentiation (nth): F{f^(n)(t)}(w)` | `(i*w)**n * F(w)` |
| 9 | `4a2cec0a` | `Rule` | `Frequency Differentiation (t multiplication): F{t * f(t)}(w)` | `i * F'(w)` |
| 10 | `ce826d48` | `Rule` | `Frequency Differentiation (nth): F{t**n * f(t)}(w)` | `i**n * F^(n)(w)` |
| 11 | `eefe9ad8` | `Rule` | `Time Integration: F{integral(-inf..t) f(tau) dtau}(w)` | `F(w) / (i*w) + pi * F(0) * delta(w)` |
| 12 | `7e199abe` | `Rule` | `Convolution in Time: F{(f * g)(t)}(w)` | `F(w) * G(w)` |
| 13 | `88e6898e` | `Rule` | `Multiplication in Time (Convolution in Freq): F{f(t) * g(t)}(w)` | `(1/(2*pi)) * (F * G)(w)` |
| 14 | `35a6386f` | `Rule` | `Parseval / Plancherel Theorem: integral(-inf..inf) \|f(t)\|**2 dt` | `(1/(2*pi)) * integral(-inf..inf) \|F(w)\|**2 dw` |
| 15 | `5a7680a0` | `Rule` | `Cross-Correlation: F{integral(-inf..inf) f*(tau)*g(tau+t) dtau}(w)` | `F*(w) * G(w)` |
| 16 | `60768d3c` | `Rule` | `Autocorrelation (Wiener-Khinchin): F{R_ff(t)}(w)` | `\|F(w)\|**2` |
| 17 | `7ef30721` | `Rule` | `Poisson Summation Formula: sum_(n=-inf..inf) f(n*T)` | `(1/T) * sum_(k=-inf..inf) F(2*pi*k/T)` |
| 18 | `ccd75a94` | `Rule` | `Cosine Modulation: F{f(t) * cos(w0*t)}(w)` | `(1/2) * (F(w - w0) + F(w + w0))` |
| 19 | `9b1bb80b` | `Rule` | `Sine Modulation: F{f(t) * sin(w0*t)}(w)` | `(1/(2*i)) * (F(w - w0) - F(w + w0))` |


#### P01.C02 Fourier Transforms Table  (leaves 20..82, 63 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **Constants, impulses, and powers** | |
| 20 | `e2210143` | `Row` | `1 (constant)` | `2*pi * delta(w)` |
| 21 | `006bc4ed` | `Row` | `C (constant)` | `2*pi*C * delta(w)` |
| 22 | `d0c0a32c` | `Row` | `delta(t)` | `1` |
| 23 | `f76a4377` | `Row` | `delta(t - t0)` | `e**(-i*w*t0)` |
| 24 | `2572b405` | `Row` | `delta'(t)` | `i*w` |
| 25 | `c1694a51` | `Row` | `delta^(n)(t)` | `(i*w)**n` |
| 26 | `f10c3da3` | `Row` | `t` | `2*pi*i * delta'(w)` |
| 27 | `42ad7c91` | `Row` | `t**n (n >= 0 integer)` | `2*pi * i**n * delta^(n)(w)` |
| 28 | `4ad1143b` | `Row` | `H(t) (Heaviside step)` | `1/(i*w) + pi*delta(w)` |
| 29 | `48c7775b` | `Row` | `sign(t)` | `2 / (i*w) = -2*i / w (P.V.)` |
| 30 | `8d123196` | `Row` | `1 / t (P.V.)` | `-i*pi * sign(w)` |
| 31 | `92d19d2f` | `Row` | `1 / t**2` | `-pi * \|w\|` |
| 32 | `8c4773a3` | `Row` | `\|t\|` | `-2 / w**2 (tempered distribution)` |
| 33 | `1cd0508a` | `Row` | `1 / sqrt(\|t\|)` | `sqrt(2*pi / \|w\|)` |
| 34 | `306e7d39` | `Row` | `\|t\|**(-a) (0 < a < 1)` | `2 * Gamma(1-a) * sin(pi*a/2) * \|w\|**(a-1)` |
| 35 | `673fe8a4` | `Row` | `rect(t / T) (1 for \|t\|<T/2, 0 else)` | `T * sin(w*T/2) / (w*T/2) = T * sinc_norm(w*T/(2*pi))` |
| 36 | `be77d8b3` | `Row` | `tri(t / T) (1-\|t\|/T for \|t\|<T)` | `T * (sin(w*T/2) / (w*T/2))**2` |
| 37 | `b094d95a` | `Row` | `III_T(t) = sum_n delta(t - n*T) (Dirac comb)` | `(2*pi/T) * sum_k delta(w - 2*pi*k/T)` |
| | | | **Exponentials** | |
| 38 | `dda1287d` | `Row` | `e**(i*w0*t)` | `2*pi * delta(w - w0)` |
| 39 | `b764c332` | `Row` | `e**(-a*t) * H(t) (Re(a) > 0)` | `1 / (a + i*w)` |
| 40 | `c72bb1c4` | `Row` | `e**(a*t) * H(-t) (Re(a) > 0)` | `1 / (a - i*w)` |
| 41 | `63ea4bc7` | `Row` | `e**(-a*\|t\|) (Re(a) > 0)` | `2*a / (a**2 + w**2)` |
| 42 | `971426bc` | `Row` | `t * e**(-a*t) * H(t) (Re(a) > 0)` | `1 / (a + i*w)**2` |
| 43 | `e2254be0` | `Row` | `t**n * e**(-a*t) * H(t) (Re(a) > 0)` | `n! / (a + i*w)**(n+1)` |
| 44 | `b7867801` | `Row` | `e**(-a*t**2) (Re(a) > 0)` | `sqrt(pi / a) * e**(-w**2 / (4*a))` |
| 45 | `301f4367` | `Row` | `e**(-t**2 / 2)` | `sqrt(2*pi) * e**(-w**2 / 2) (Gaussian eigenfunction)` |
| 46 | `7d1d545b` | `Row` | `t * e**(-a*t**2) (Re(a) > 0)` | `-i*w*sqrt(pi) / (2*a**(3/2)) * e**(-w**2 / (4*a))` |
| 47 | `fe0aebab` | `Row` | `e**(i*a*t**2) (chirp, a > 0)` | `sqrt(pi / a) * e**(i*pi/4) * e**(-i*w**2 / (4*a))` |
| 48 | `e4e124e8` | `Row` | `e**(-a*t) * sin(w0*t) * H(t)` | `w0 / ((a + i*w)**2 + w0**2)` |
| 49 | `4c5a984f` | `Row` | `e**(-a*t) * cos(w0*t) * H(t)` | `(a + i*w) / ((a + i*w)**2 + w0**2)` |
| | | | **Logarithms and rational forms** | |
| 50 | `cdd4c44c` | `Row` | `1 / (t**2 + a**2) (a > 0)` | `(pi / a) * e**(-a*\|w\|)` |
| 51 | `8d8ad655` | `Row` | `t / (t**2 + a**2) (a > 0)` | `-i*pi * sign(w) * e**(-a*\|w\|)` |
| 52 | `59c8ab61` | `Row` | `1 / (a + i*t) (a > 0)` | `2*pi * e**(a*w) * H(-w)` |
| 53 | `5762cd17` | `Row` | `1 / (a - i*t) (a > 0)` | `2*pi * e**(-a*w) * H(w)` |
| 54 | `a5eb20ce` | `Row` | `1 / (t**2 + a**2)**2 (a > 0)` | `(pi / (2*a**3)) * (1 + a*\|w\|) * e**(-a*\|w\|)` |
| 55 | `706a7d4e` | `Row` | `ln(\|t\|)` | `-pi / \|w\| - 2*pi*gamma_E * delta(w)` |
| 56 | `4ed36d2a` | `Row` | `ln(t**2 + a**2) (a > 0)` | `-2*pi * e**(-a*\|w\|) / \|w\| (for w != 0)` |
| | | | **Trigonometric** | |
| 57 | `dfa0ef1c` | `Row` | `cos(w0*t)` | `pi * (delta(w - w0) + delta(w + w0))` |
| 58 | `4dc93f3d` | `Row` | `sin(w0*t)` | `-i*pi * (delta(w - w0) - delta(w + w0))` |
| 59 | `22d16dd1` | `Row` | `cos(w0*t) * H(t)` | `pi/2*(delta(w-w0)+delta(w+w0)) + i*w / (w0**2 - w**2)` |
| 60 | `8266ac66` | `Row` | `sin(w0*t) * H(t)` | `pi/(2*i)*(delta(w-w0)-delta(w+w0)) + w0 / (w0**2 - w**2)` |
| 61 | `0382378c` | `Row` | `sin(a*t) / t` | `pi * rect(w / (2*a)) (a > 0)` |
| 62 | `9b163c75` | `Row` | `(sin(a*t) / t)**2` | `pi * a * tri(w / (2*a)) (a > 0)` |
| 63 | `dfe99464` | `Row` | `cos(a*t**2) (a > 0)` | `sqrt(pi / (2*a)) * (cos(w**2/(4*a)) + sin(w**2/(4*a)))` |
| 64 | `fa2739bf` | `Row` | `sin(a*t**2) (a > 0)` | `sqrt(pi / (2*a)) * (cos(w**2/(4*a)) - sin(w**2/(4*a)))` |
| | | | **Inverse trigonometric** | |
| 65 | `64997a8b` | `Row` | `atan(a*t) (a > 0)` | `-i*pi * e**(-\|w\|/a) / w (P.V.)` |
| 66 | `cd886eda` | `Row` | `atan(1 / t)` | `-i*pi * (1 - e**(-\|w\|)) / w (P.V.)` |
| | | | **Hyperbolic** | |
| 67 | `9343e40e` | `Row` | `sech(a*t) (a > 0)` | `(pi / a) * sech(pi*w / (2*a))` |
| 68 | `8de17540` | `Row` | `sech(a*t)**2 (a > 0)` | `(pi*w / a**2) * csch(pi*w / (2*a))` |
| 69 | `0c2a51b8` | `Row` | `csch(a*t) (a > 0, P.V.)` | `-(i*pi / a) * tanh(pi*w / (2*a))` |
| 70 | `416749a0` | `Row` | `tanh(a*t) (a > 0, P.V.)` | `-(i*pi / a) * csch(pi*w / (2*a))` |
| 71 | `088fefa5` | `Row` | `coth(a*t) (a > 0, P.V.)` | `-(i*pi / a) * coth(pi*w / (2*a))` |
| | | | **Absolute value, sign, rounding** | |
| 72 | `8c4773a3` | `Row` | `\|t\|` | `-2 / w**2` |
| 73 | `48c7775b` | `Row` | `sign(t)` | `2 / (i*w)` |
| 74 | `0aabc4d8` | `Row` | `floor(t) - t + 1/2 (sawtooth)` | `-sum_(k != 0) (i / k) * delta(w - 2*pi*k)` |
| 75 | `f9ea8373` | `Row` | `frac(t) - 1/2` | `sum_(k != 0) (i / k) * delta(w - 2*pi*k)` |
| | | | **Special functions** | |
| 76 | `d0cb39d2` | `Row` | `J_0(a*t) (a > 0)` | `2 / sqrt(a**2 - w**2) * rect(w / (2*a))` |
| 77 | `7d29bd51` | `Row` | `J_n(a*t) (a > 0, n >= 0)` | `2*(-i)**n * T_n(w/a) / sqrt(a**2 - w**2) * rect(w / (2*a))` |
| 78 | `1c29ec11` | `Row` | `K_0(a*\|t\|) (a > 0)` | `pi / sqrt(w**2 + a**2)` |
| 79 | `2fce8630` | `Row` | `erf(a*t) (a > 0)` | `(2 / (i*w)) * e**(-w**2 / (4*a**2)) (P.V.)` |
| 80 | `ec2761dc` | `Row` | `Ai(t) (Airy)` | `e**(i * w**3 / 3)` |
| 81 | `5f788615` | `Row` | `Si(a*t) (a > 0)` | `-(i*pi / w) * rect(w / (2*a))` |
| 82 | `bf938365` | `Row` | `Ci(a*\|t\|) (a > 0)` | `-pi / \|w\| * (1 - rect(w / (2*a)))` |


#### P01.C03 Higher-order patterns (nth derivative / nth moment in Fourier domain)  (leaves 83..88, 6 leaves)

| ord | key | kind | expression | fourier transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 83 | `648792b9` | `Row` | `f^(n)(t)` | `(i*w)**n * F(w)` |
| 84 | `af7c1f62` | `Row` | `t**n * f(t)` | `i**n * F^(n)(w)` |
| 85 | `65c911c3` | `Row` | `(-i*t)**n * f(t)` | `F^(n)(w)` |
| 86 | `c00f2a36` | `Row` | `H_n(t) * e**(-t**2/2) (Hermite-Gaussian)` | `sqrt(2*pi) * (-i)**n * H_n(w) * e**(-w**2/2)` |
| 87 | `3409752e` | `Row` | `t**n * e**(-a*t) * H(t)` | `n! / (a + i*w)**(n+1)` |
| 88 | `c1694a51` | `Row` | `delta^(n)(t)` | `(i*w)**n` |


### Part P02 — ADVANCED  (leaves 89..169)


#### P02.C01 Advanced Fourier Rules  (leaves 89..112, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 89 | `8e18a334` | `Rule` | `nD Fourier Transform: F{f(x)}(k)` | `integral_(R**n) f(x) * e**(-i * k . x) d^n x` |
| 90 | `e579b84c` | `Rule` | `nD Inverse Fourier Transform: f(x)` | `(1/(2*pi)**n) * integral_(R**n) F(k) * e**(i * k . x) d^n k` |
| 91 | `6450eadb` | `Rule` | `Affine Coordinate Transform (invertible A): F{f(A*x + b)}(k)` | `\|det A\|**(-1) * e**(i * k . (A**(-1)*b)) * F(A**(-T) * k)` |
| 92 | `fdee1b26` | `Rule` | `Gradient Symbol: F{grad f(x)}(k)` | `i * k * F(k)` |
| 93 | `848f81bf` | `Rule` | `Divergence Symbol: F{div V(x)}(k)` | `i * k . V_hat(k)` |
| 94 | `6a5ff9cc` | `Rule` | `Curl Symbol (3D): F{curl V(x)}(k)` | `i * k x V_hat(k)` |
| 95 | `cb1e6188` | `Rule` | `Laplacian Symbol: F{Laplacian f(x)}(k)` | `-\|\|k\|\|**2 * F(k)` |
| 96 | `f552a7ed` | `Rule` | `Biharmonic Symbol: F{Laplacian**2 f(x)}(k)` | `\|\|k\|\|**4 * F(k)` |
| 97 | `639a7cf5` | `Rule` | `Fractional Laplacian Symbol: F{(-Laplacian)**(alpha/2) f(x)}(k)` | `\|\|k\|\|**alpha * F(k)` |
| 98 | `c7e22d1a` | `Rule` | `Hilbert Transform Symbol: F{H[f](t)}(w)` | `-i * sign(w) * F(w)` |
| 99 | `c60cdf74` | `Rule` | `Riesz Transform Symbol: F{R_j[f](x)}(k)` | `-i * (k_j / \|\|k\|\|) * F(k)` |
| 100 | `e1f505a3` | `Rule` | `Radial / Hankel Transform (R**n, f(x)=g(\|\|x\|\|)): F(k)` | `(2*pi)**(n/2) * \|\|k\|\|**(1-n/2) * integral(0..inf) g(r) * J_(n/2-1)(\|\|k\|\|*r) * r**(n/2) dr` |
| 101 | `abc90c9a` | `Rule` | `Fourier Slice Theorem (Radon Transform R f): F_1D{R f(theta, s)}(w)` | `F_nD(w * theta)` |
| 102 | `1c86ce0b` | `Rule` | `Fractional Fourier Transform (angle alpha): FrFT_alpha{f}(u)` | `sqrt((1 - i*cot(alpha))/(2*pi)) * e**(i*u**2*cot(alpha)/2) * integral f(t)*e**(i*t**2*cot(alpha)/2 - i*u*t*csc(alpha)) dt` |
| 103 | `127107a6` | `Rule` | `Short-Time Fourier Transform (STFT): STFT{f}(tau, w)` | `integral(-inf..inf) f(t) * g*(t - tau) * e**(-i*w*t) dt` |
| 104 | `330cf9b3` | `Rule` | `Continuous Wavelet Transform (CWT): W_psi f(a, b)` | `(1/sqrt(\|a\|)) * integral f(t) * psi*((t - b)/a) dt` |
| 105 | `61ee6696` | `Rule` | `Discrete-Time Fourier Transform (DTFT): X(e**(i*w))` | `sum_(n=-inf..inf) x[n] * e**(-i*w*n)` |
| 106 | `9f114640` | `Rule` | `Discrete Fourier Transform (DFT, length N): X[k]` | `sum_(n=0..N-1) x[n] * e**(-2*pi*i*k*n/N)` |
| 107 | `4a5025cd` | `Rule` | `Inverse DFT (IDFT): x[n]` | `(1/N) * sum_(k=0..N-1) X[k] * e**(2*pi*i*k*n/N)` |
| 108 | `f65d73fa` | `Rule` | `Circular Convolution (DFT): DFT{x *_N y}[k]` | `X[k] * Y[k]` |
| 109 | `8dd91fa1` | `Rule` | `Paley-Wiener Theorem` | `f supported in [-R, R] <=> F(z) entire of exponential type <= R` |
| 110 | `d9b1c534` | `Rule` | `Bochner's Theorem` | `F(w) positive-definite & continuous <=> F(w) = F{mu}(w) for finite Borel measure mu >= 0` |
| 111 | `bf86a351` | `Rule` | `Sobolev Norm in k-Space: \|\|f\|\|_(H**s)**2` | `(1/(2*pi)**n) * integral_(R**n) (1 + \|\|k\|\|**2)**s * \|F(k)\|**2 d^n k` |
| 112 | `a5883c66` | `Rule` | `Wiener-Khinchin (Stationary Process): S_XX(w)` | `F{R_XX(tau)}(w) >= 0` |


#### P02.C02 Activation Functions (machine learning, tempered distribution / spectral forms)  (leaves 113..128, 16 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 113 | `82ddb140` | `Row` | `sigmoid s(x) = 1/(1+e**(-x))` | `pi*delta(w) - i*pi * csch(pi*w)` |
| 114 | `30a39114` | `Row` | `s(x) * (1 - s(x)) = s'(x)` | `(pi*w) * csch(pi*w)` |
| 115 | `07e35f5b` | `Row` | `tanh(x)` | `-i*pi * csch(pi*w / 2)` |
| 116 | `d7d0b481` | `Row` | `sech(x)**2 = tanh'(x)` | `(pi*w) * csch(pi*w / 2)` |
| 117 | `d76b12d0` | `Row` | `ReLU(x) = max(0, x)` | `-1/w**2 + i*pi*delta'(w)` |
| 118 | `3aac7106` | `Row` | `H(x) (Heaviside step, ReLU')` | `1/(i*w) + pi*delta(w)` |
| 119 | `eda57194` | `Row` | `LeakyReLU(x) = x if x>0 else a*x` | `-(1 - a)/w**2 + (1 + a)*i*pi*delta'(w)` |
| 120 | `c57aa92d` | `Row` | `Softplus(x) = ln(1 + e**x)` | `-pi / (w * sinh(pi*w)) + i*pi*delta'(w) (distribution)` |
| 121 | `91977a14` | `Row` | `GELU(x) = x * Phi(x)` | `-e**(-w**2/2) * (1 + w**2) / w**2 + i*pi*delta'(w)` |
| 122 | `d27fd4bf` | `Row` | `SiLU / Swish(x) = x * s(x)` | `i*pi*delta'(w) - pi**2 * coth(pi*w)*csch(pi*w)` |
| 123 | `3a028f09` | `Row` | `Gaussian(x) = e**(-x**2)` | `sqrt(pi) * e**(-w**2 / 4)` |
| 124 | `1d8d0a2a` | `Row` | `Sinc(x) = sin(x) / x` | `pi * rect(w / 2)` |
| 125 | `a815417c` | `Row` | `Sinusoid(x) = sin(x)` | `-i*pi * (delta(w - 1) - delta(w + 1))` |
| 126 | `2dddfaa2` | `Row` | `Cosine(x) = cos(x)` | `pi * (delta(w - 1) + delta(w + 1))` |
| 127 | `eec1349a` | `Row` | `Absolute(x) = \|x\|` | `-2 / w**2` |
| 128 | `ad9504a2` | `Row` | `Softsign(x) = x / (1 + \|x\|)` | `-2*i*sign(w) * (1/\|w\| - Ci(\|w\|)*sin(\|w\|) - (pi/2 - Si(\|w\|))*cos(w)) (P.V.)` |


#### P02.C03 Softmax & Loss Functions (spectral domain)  (leaves 129..133, 5 leaves)

| ord | key | kind | expression | fourier transform / spectral form |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 129 | `fc03da85` | `Row` | `MSE(y_hat, y) = integral \|y_hat(t) - y(t)\|**2 dt` | `(1/(2*pi)) * integral \|Y_hat(w) - Y(w)\|**2 dw (Parseval)` |
| 130 | `ee38c4db` | `Row` | `L2 Sobolev loss \|\|D**s(y_hat - y)\|\|**2` | `(1/(2*pi)) * integral \|w\|**(2*s) * \|Y_hat(w) - Y(w)\|**2 dw` |
| 131 | `bae9564d` | `Row` | `Spectral Convergence Loss` | `\|\| \|Y_hat(w)\| - \|Y(w)\| \|\|_F / \|\| \|Y(w)\| \|\|_F` |
| 132 | `b9dd7f75` | `Row` | `Characteristic Function MMD Loss` | `integral \|phi_P(w) - phi_Q(w)\|**2 * mu(dw)` |
| 133 | `023b6350` | `Row` | `Huber'(x, d) (clipped linear)` | `-2*i * sin(w*d) / w**2` |


#### P02.C04 Statistics and Probability (Characteristic Functions phi_X(w) = F{f_X}(-w) = E[e**(i*w*X)])  (leaves 134..147, 14 leaves)

| ord | key | kind | expression | fourier transform F(w) (use -w for phi_X) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 134 | `99de8364` | `Row` | `Normal(mu, sigma) PDF` | `e**(-i*mu*w - (1/2)*sigma**2*w**2)` |
| 135 | `fbb8673c` | `Row` | `Exponential(lambda) PDF` | `lambda / (lambda + i*w)` |
| 136 | `b3587c9f` | `Row` | `Gamma(alpha, beta) PDF` | `(1 + i*w/beta)**(-alpha)` |
| 137 | `0db958b3` | `Row` | `Chi-squared(k) PDF` | `(1 + 2*i*w)**(-k/2)` |
| 138 | `71be5bb0` | `Row` | `Cauchy(x0, gamma) PDF` | `e**(-i*x0*w - gamma*\|w\|)` |
| 139 | `0b99a63c` | `Row` | `Laplace(mu, b) PDF` | `e**(-i*mu*w) / (1 + b**2*w**2)` |
| 140 | `fe158639` | `Row` | `Uniform(a, b) PDF` | `(e**(-i*w*a) - e**(-i*w*b)) / (i*w*(b - a))` |
| 141 | `bef5eaa2` | `Row` | `Triangular(-a, a) PDF` | `(sin(w*a/2) / (w*a/2))**2` |
| 142 | `30598cc5` | `Row` | `Poisson(lambda) PMF` | `e**(lambda * (e**(-i*w) - 1))` |
| 143 | `f908bc3c` | `Row` | `Binomial(n, p) PMF` | `(1 - p + p*e**(-i*w))**n` |
| 144 | `30eea3c0` | `Row` | `Geometric(p) PMF` | `p / (1 - (1-p)*e**(-i*w))` |
| 145 | `1c0217c2` | `Row` | `Alpha-Stable(alpha, c) symmetric` | `e**(-\|c*w\|**alpha)` |
| 146 | `39252f45` | `Row` | `Beta(a, b) PDF` | `1F1(a; a+b; -i*w)` |
| 147 | `ad26cedd` | `Row` | `Student-t(nu) PDF` | `(K_(nu/2)(sqrt(nu)*\|w\|) * (sqrt(nu)*\|w\|)**(nu/2)) / (Gamma(nu/2) * 2**(nu/2 - 1))` |


#### P02.C05 Special Functions  (leaves 148..161, 14 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 148 | `d0cb39d2` | `Row` | `J_0(a*t) (a > 0)` | `2 * rect(w/(2*a)) / sqrt(a**2 - w**2)` |
| 149 | `7422cad8` | `Row` | `J_n(a*t) (a > 0)` | `2*(-i)**n * T_n(w/a) * rect(w/(2*a)) / sqrt(a**2 - w**2)` |
| 150 | `97d67cd8` | `Row` | `j_0(a*t) = sin(a*t)/(a*t)` | `(pi / a) * rect(w / (2*a))` |
| 151 | `ebb4d37c` | `Row` | `j_n(a*t) (spherical Bessel)` | `(pi / a) * (-i)**n * P_n(w/a) * rect(w / (2*a))` |
| 152 | `1c29ec11` | `Row` | `K_0(a*\|t\|) (a > 0)` | `pi / sqrt(w**2 + a**2)` |
| 153 | `ec2761dc` | `Row` | `Ai(t) (Airy)` | `e**(i * w**3 / 3)` |
| 154 | `c79114f2` | `Row` | `P_n(t) * rect(t/2) (Legendre)` | `2 * (-i)**n * j_n(w)` |
| 155 | `aa500f0f` | `Row` | `T_n(t) / sqrt(1-t**2) * rect(t/2) (Chebyshev)` | `pi * (-i)**n * J_n(w)` |
| 156 | `c00f2a36` | `Row` | `H_n(t) * e**(-t**2/2) (Hermite-Gaussian)` | `sqrt(2*pi) * (-i)**n * H_n(w) * e**(-w**2/2)` |
| 157 | `24234230` | `Row` | `L_n(t) * e**(-t/2) * H(t) (Laguerre)` | `(i*w - 1/2)**n / (i*w + 1/2)**(n+1)` |
| 158 | `229a4a24` | `Row` | `erf(a*t)` | `(2/(i*w)) * e**(-w**2 / (4*a**2))` |
| 159 | `c6d2f8b9` | `Row` | `t**(alpha-1) * H(t) (0 < Re(alpha) < 1)` | `Gamma(alpha) * (i*w)**(-alpha)` |
| 160 | `62b6c293` | `Row` | `Si(a*t)` | `-(i*pi / w) * rect(w / (2*a))` |
| 161 | `9049b973` | `Row` | `e**(-a*t**2) * cos(b*t)` | `(1/2)*sqrt(pi/a)*(e**(-(w-b)**2/(4*a)) + e**(-(w+b)**2/(4*a)))` |


#### P02.C06 Vector and Matrix Calculus (k-space / spectral forms)  (leaves 162..169, 8 leaves)

| ord | key | kind | expression | fourier transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 162 | `b693a4e4` | `Row` | `grad f(x)` | `i * k * F(k)` |
| 163 | `61625d79` | `Row` | `div V(x)` | `i * k . V_hat(k)` |
| 164 | `41f433f0` | `Row` | `curl V(x) (R**3)` | `i * k x V_hat(k)` |
| 165 | `99abd83b` | `Row` | `Laplacian f(x)` | `-\|\|k\|\|**2 * F(k)` |
| 166 | `17b39a89` | `Row` | `1 / \|\|x\|\| (3D Newtonian kernel)` | `4*pi / \|\|k\|\|**2` |
| 167 | `2d296f2b` | `Row` | `e**(-m*\|\|x\|\|) / \|\|x\|\| (3D Yukawa kernel)` | `4*pi / (\|\|k\|\|**2 + m**2)` |
| 168 | `0fbc2edc` | `Row` | `Helmholtz decomposition in k-space` | `V_hat_long = (k . V_hat)*k / \|\|k\|\|**2; V_hat_trans = V_hat - V_hat_long` |
| 169 | `f530ee8c` | `Row` | `e**(t*A) * H(t) (matrix exponential)` | `(i*w*I - A)**(-1) (for Hurwitz A)` |


### Part P03 — FOURIER TRANSFORM CALCULATOR COVERAGE  (leaves 170..218)


#### P03.C01 Core Fourier Rules (explicit forms)  (leaves 170..178, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 170 | `3d09adcf` | `Rule` | `Linearity: F{a*u(t) + b*v(t)}` | `a*U(w) + b*V(w)` |
| 171 | `3f730a41` | `Rule` | `Time Shift: F{u(t - t0)}` | `e**(-i*w*t0) * U(w)` |
| 172 | `f0fcd7f1` | `Rule` | `Frequency Shift: F{e**(i*w0*t) * u(t)}` | `U(w - w0)` |
| 173 | `9fb7acd9` | `Rule` | `Scaling: F{u(a*t)}` | `(1/\|a\|) * U(w/a)` |
| 174 | `c37aeacb` | `Rule` | `Derivative: F{u'(t)}` | `i*w * U(w)` |
| 175 | `52239911` | `Rule` | `nth Derivative: F{u^(n)(t)}` | `(i*w)**n * U(w)` |
| 176 | `e598585c` | `Rule` | `t-Multiplication: F{t * u(t)}` | `i * U'(w)` |
| 177 | `9ce79816` | `Rule` | `Convolution: F{(u * v)(t)}` | `U(w) * V(w)` |
| 178 | `c2c6ecff` | `Rule` | `Duality: F{U(t)}` | `2*pi * u(-w)` |


#### P03.C02 Basic and Algebraic  (leaves 179..190, 12 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 179 | `340ca71c` | `Row` | `1` | `2*pi * delta(w)` |
| 180 | `d0c0a32c` | `Row` | `delta(t)` | `1` |
| 181 | `f76a4377` | `Row` | `delta(t - t0)` | `e**(-i*w*t0)` |
| 182 | `d24b63c7` | `Row` | `t**n` | `2*pi * i**n * delta^(n)(w)` |
| 183 | `bc52be16` | `Row` | `H(t)` | `1/(i*w) + pi*delta(w)` |
| 184 | `48c7775b` | `Row` | `sign(t)` | `2 / (i*w)` |
| 185 | `e84539b3` | `Row` | `rect(t / T)` | `T * sin(w*T/2) / (w*T/2)` |
| 186 | `0abef530` | `Row` | `tri(t / T)` | `T * (sin(w*T/2) / (w*T/2))**2` |
| 187 | `6a1974d0` | `Row` | `1 / (t**2 + a**2)` | `(pi / a) * e**(-a*\|w\|)` |
| 188 | `337c1fd3` | `Row` | `t / (t**2 + a**2)` | `-i*pi * sign(w) * e**(-a*\|w\|)` |
| 189 | `3544cf07` | `Row` | `1 / t` | `-i*pi * sign(w)` |
| 190 | `c04b1b2d` | `Row` | `\|t\|**(-1/2)` | `sqrt(2*pi / \|w\|)` |


#### P03.C03 Exponentials and Logarithms  (leaves 191..196, 6 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 191 | `1dc2d09c` | `Row` | `e**(-a*t) * H(t)` | `1 / (a + i*w)` |
| 192 | `54085adb` | `Row` | `e**(-a*\|t\|)` | `2*a / (a**2 + w**2)` |
| 193 | `3409752e` | `Row` | `t**n * e**(-a*t) * H(t)` | `n! / (a + i*w)**(n+1)` |
| 194 | `15b26c69` | `Row` | `e**(-a*t**2)` | `sqrt(pi/a) * e**(-w**2 / (4*a))` |
| 195 | `dda1287d` | `Row` | `e**(i*w0*t)` | `2*pi * delta(w - w0)` |
| 196 | `706a7d4e` | `Row` | `ln(\|t\|)` | `-pi / \|w\| - 2*pi*gamma_E * delta(w)` |


#### P03.C04 Trigonometry  (leaves 197..202, 6 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 197 | `dfa0ef1c` | `Row` | `cos(w0*t)` | `pi * (delta(w - w0) + delta(w + w0))` |
| 198 | `4dc93f3d` | `Row` | `sin(w0*t)` | `-i*pi * (delta(w - w0) - delta(w + w0))` |
| 199 | `0382378c` | `Row` | `sin(a*t) / t` | `pi * rect(w / (2*a))` |
| 200 | `9b163c75` | `Row` | `(sin(a*t) / t)**2` | `pi * a * tri(w / (2*a))` |
| 201 | `3e2a0f88` | `Row` | `cos(a*t**2)` | `sqrt(pi/(2*a)) * (cos(w**2/(4*a)) + sin(w**2/(4*a)))` |
| 202 | `116eb905` | `Row` | `sin(a*t**2)` | `sqrt(pi/(2*a)) * (cos(w**2/(4*a)) - sin(w**2/(4*a)))` |


#### P03.C05 Inverse Trigonometry  (leaves 203..203, 1 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 203 | `e150f111` | `Row` | `atan(a*t)` | `-i*pi * e**(-\|w\|/a) / w` |


#### P03.C06 Hyperbolic  (leaves 204..208, 5 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 204 | `96a3707a` | `Row` | `sech(a*t)` | `(pi / a) * sech(pi*w / (2*a))` |
| 205 | `5b133614` | `Row` | `sech(a*t)**2` | `(pi*w / a**2) * csch(pi*w / (2*a))` |
| 206 | `5be47564` | `Row` | `tanh(a*t)` | `-(i*pi / a) * csch(pi*w / (2*a))` |
| 207 | `56925d9c` | `Row` | `csch(a*t)` | `-(i*pi / a) * tanh(pi*w / (2*a))` |
| 208 | `43b09275` | `Row` | `coth(a*t)` | `-(i*pi / a) * coth(pi*w / (2*a))` |


#### P03.C07 Inverse Hyperbolic  (leaves 209..209, 1 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 209 | `1705f05a` | `Row` | `asinh(t) (tempered dist.)` | `-(2*i / w) * K_0(\|w\|) (P.V., via derivative 1/sqrt(t**2+1) -> 2*K_0(\|w\|))` |


#### P03.C08 Error Functions  (leaves 210..212, 3 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 210 | `229a4a24` | `Row` | `erf(a*t)` | `(2 / (i*w)) * e**(-w**2 / (4*a**2))` |
| 211 | `dc912a4b` | `Row` | `erfc(a*t)` | `2*pi*delta(w) - (2 / (i*w)) * e**(-w**2 / (4*a**2))` |
| 212 | `e36ad61f` | `Row` | `e**(-a*t**2) * erf(b*t)` | `-i * sqrt(pi/a) * e**(-w**2/(4*a)) * erfi(b*w / (2*sqrt(a*(a+b**2))))` |


#### P03.C09 Gamma and Beta  (leaves 213..214, 2 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 213 | `c6d2f8b9` | `Row` | `t**(alpha-1) * H(t) (0 < Re(alpha) < 1)` | `Gamma(alpha) * (i*w)**(-alpha)` |
| 214 | `a6d76a8e` | `Row` | `\|t\|**(alpha-1) (0 < Re(alpha) < 1)` | `2 * Gamma(alpha) * cos(pi*alpha/2) * \|w\|**(-alpha)` |


#### P03.C10 Lambert W, Polygamma and Integral Functions  (leaves 215..218, 4 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 215 | `62b6c293` | `Row` | `Si(a*t)` | `-(i*pi / w) * rect(w / (2*a))` |
| 216 | `1b256283` | `Row` | `Ci(a*\|t\|)` | `-pi / \|w\| * (1 - rect(w / (2*a)))` |
| 217 | `84684302` | `Row` | `1 / sqrt(t**2 + a**2)` | `2 * K_0(a*\|w\|)` |
| 218 | `d46c3f1e` | `Row` | `1 / sqrt(a**2 - t**2) * rect(t / (2*a))` | `pi * J_0(a*w)` |


### Part P04 — SENTINEL ACTIVATION LIBRARY (deep_learning/activations)  (leaves 219..536)


#### P04.C01 Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid families (base activations and costly variants)  (leaves 219..305, 87 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **ReLU family (z = ai*x+bi; derivatives are wrt x; Parametric* variants identical with per-channel ai,bi)** | |
| 219 | `c50324ea` | `Row` | `ReLU (=ReLUActivation): max(0,z); z=ai*x+bi` | `(1/\|ai\|)*e**(i*w*bi/ai) * (-1/(w/ai)**2 + i*pi*delta'(w/ai)) (tempered distribution)` |
| 220 | `6fa8574d` | `Row` | `ELU: z if z>=0 else (exp(z)-1)/a; z=ai*x+bi` | `(1/\|ai\|)*e**(i*w*bi/ai) * (-1/(w/ai)**2 + 1/(a*(1 + i*w/ai)) + ...) (tempered distribution)` |
| 221 | `ab080964` | `Row` | `SLU: a*z if z>=0 else b*log(1+exp(z))-c; z=ai*x+bi` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SLU)` |
| 222 | `e3ea7aa0` | `Row` | `ReSP: a*z+log(2) if z>=0 else log(1+exp(z)); z=ai*x+bi` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ReSP)` |
| 223 | `7ccd9557` | `Row` | `PReNU: z-a*log(z+1) if z>=0 else 0; z=ai*x+bi` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PReNU` |
| 224 | `55d1a66e` | `Row` | `NLReLU: log(a*max(0,z)+1); z=ai*x+bi` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for NLReLU` |
| 225 | `327f9f23` | `Row` | `SineReLU: z if z>=0 else a*(sin(z)-cos(z)); z=ai*x+bi` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SineReLU` |
| 226 | `99606f23` | `Row` | `MinSin: sin(z) if z>=0 else z; z=ai*x+bi` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for MinSin` |
| 227 | `ce8d6934` | `Row` | `VLU: max(0,z)+a*sin(b*z); z=ai*x+bi` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for VLU` |
| 228 | `7887d6f5` | `Row` | `SoftModT: z*tanh(z/a); z=ai*x+bi` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for SoftModT)` |
| 229 | `f810f3f4` | `Row` | `SigLU: z if z>=0 else tanh(z); z=ai*x+bi` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for SigLU)` |
| 230 | `8577f267` | `Row` | `SaRa: z if z>=0 else z/(1+a*exp(-b*z)); z=ai*x+bi` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SaRa` |
| 231 | `88edda0f` | `Row` | `REU: z if z>=0 else a*z*exp(z); z=ai*x+bi` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for REU` |
| 232 | `303c089d` | `Row` | `ADA: exp(-a*z+b) if z>=0 else 0; z=ai*x+bi` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ADA` |
| 233 | `42d6b672` | `Row` | `LADA: exp(-a*z+b) if z>=0 else c*z; z=ai*x+bi` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LADA` |
| 234 | `6a20bd3b` | `Row` | `OAF: max(0,z)+z*sigma(z); z=ai*x+bi` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for OAF)` |
| 235 | `8bd6dbbf` | `Row` | `FlattedTSwish: max(0,z)*sigma(z)+T; z=ai*x+bi` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FlattedTSwish)` |
| 236 | `3df478e2` | `Row` | `RePU: z**p if z>=0 else 0; z=ai*x+bi` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePU` |
| 237 | `39d65668` | `Row` | `LogLU: sign(x)*log(1+abs(x)) (no ai/bi stage)` | `-(2*i / w) * ((pi/2 - Si(\|w\|))*sin(\|w\|) - Ci(\|w\|)*cos(w)) (tempered distribution via LogLU' = 1/(1+\|x\|))` |
| | | | **Sigmoid family** | |
| 238 | `b487bf3e` | `Row` | `Sigmoid / SigmoidActivation: gain*sigma((x-alpha)/beta)` | `gain * e**(-i*w*alpha) * (pi*delta(w) - i*pi*beta*csch(pi*beta*w))` |
| 239 | `0f5533c4` | `Row` | `GainSigmoidActivation: gain/(1+alpha*exp(-beta*x))` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GainSigmoidActivation)` |
| 240 | `b6cbe483` | `Row` | `Tanh / TanhActivation: gain*tanh(a*x+b)` | `(gain/\|a\|)*e**(i*w*b/a) * (-i*pi*csch(pi*w/(2*a)))` |
| 241 | `e7c6f520` | `Row` | `ArcTanActivation: gain*atan(a*x+b)` | `(gain/\|a\|)*e**(i*w*b/a) * (-i*pi*e**(-\|w/a\|)/(w/a)) (P.V.)` |
| 242 | `fbb9d173` | `Row` | `SigmoidAlgebraic: sigma(t)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SigmoidAlgebraic)` |
| 243 | `4684012b` | `Row` | `TripleStateSigmoidActivation: gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TripleStateSigmoidActivation)` |
| 244 | `946149a6` | `Row` | `SRSActivation: x/(x/a+exp(-x/b))` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SRSActivation` |
| 245 | `6072473f` | `Row` | `SCActivation: (softplus(a*x)-softplus(a*(x-b)))/a` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SCActivation)` |
| 246 | `4da73a96` | `Row` | `HexpoActivation: c*(exp(-x/d)-1) if x<0 else -a*(exp(-x/b)-1)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for HexpoActivation` |
| 247 | `f8e7f1a6` | `Row` | `SincSigmoid: sin(sigma(x))/sigma(x)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SincSigmoid)` |
| 248 | `480e38c3` | `Row` | `SigmoidGumbelActivation: sigma(x)*exp(-exp(-x))` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SigmoidGumbelActivation)` |
| 249 | `2c919d0e` | `Row` | `NewSigmoidActivation: sinh(x)/sqrt(cosh(2*x))` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for NewSigmoidActivation)` |
| 250 | `d71081c3` | `Row` | `RootASigmoidActivation: sinh(L*x)/(2*sqrt(2)*sqrt(cosh(2*L*x)))` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RootASigmoidActivation)` |
| 251 | `ade36a50` | `Row` | `LogLogActivation / Gompertz: exp(-exp(-x))` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LogLogActivation` |
| 252 | `f40d3b4c` | `Row` | `CLogLogActivation: 1-exp(-exp(-x))` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for CLogLogActivation` |
| 253 | `c4d8e356` | `Row` | `CLogLogMActivation: 1-sc*exp(-pw*exp(-x))` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for CLogLogMActivation` |
| 254 | `fb9d21cd` | `Row` | `SechSigActivation: (x+1/cosh(x))*sigma(x)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SechSigActivation)` |
| 255 | `4f20a033` | `Row` | `PSechSigActivation: (x+a/cosh(x+a))*sigma(x)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PSechSigActivation)` |
| 256 | `b462c1d3` | `Row` | `TanhSigActivation: (x+tanh(x))*sigma(x)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TanhSigActivation)` |
| 257 | `6d3bb0bc` | `Row` | `PTanhSigActivation: (x+a*tanh(x+a))*sigma(x)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PTanhSigActivation)` |
| 258 | `bacee60b` | `Row` | `MSAF: a+sigma(x-b1)+sigma(x-b2)+sigma(x-b3)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MSAF)` |
| 259 | `9b2c6ff8` | `Row` | `RootSigActivation: a*x/(1+sqrt(1+(a*x)**2))` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RootSigActivation` |
| 260 | `01c90c94` | `Row` | `VariantRootSigActivation: x/(abs(x)+a)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for VariantRootSigActivation` |
| 261 | `b8d7db2c` | `Row` | `StretchedExponential: exp(-abs(x)**beta)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for StretchedExponential)` |
| 262 | `3dcfa161` | `Row` | `BetaSoftplus: log(1+exp(bb*x))/bb` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for BetaSoftplus)` |
| 263 | `434f0353` | `Row` | `AlgebraicSigmoid: x/sqrt(1+x**2)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AlgebraicSigmoid)` |
| 264 | `53a704ec` | `Row` | `S3: sigma(x) if x<0 else x/(1+abs(x))` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for S3)` |
| 265 | `34e62113` | `Row` | `S4: sigma(x)*(1-sigma(k*x))+x/(1+abs(x))*sigma(k*x)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for S4)` |
| | | | **Weighted sigmoid family (z = a*x+b; derivatives wrt x)** | |
| 266 | `cd833ab6` | `Row` | `SILU / SILUActivation / SiLU: x*gain*sigma((x-alpha)/beta)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SILU)` |
| 267 | `5d77c771` | `Row` | `GainSILUActivation: x*gain/(1+alpha*exp(-beta*x))` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for GainSILUActivation` |
| 268 | `e498aae9` | `Row` | `GELU / GELUActivation (erf): x*Phi(u)` | `-e**(-w**2/2)*(1 + w**2)/w**2 + i*pi*delta'(w) (tempered distribution)` |
| 269 | `9bf1270f` | `Row` | `GELUActivation (tanh approx): x*0.5*(1+tanh(sqrt(2/pi)*(x+0.044715*x**3)))` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for GELUActivation)` |
| 270 | `a30c225d` | `Row` | `GELUActivation (sigmoid approx): x*sigma(1.702*x)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GELUActivation)` |
| 271 | `a8e959b9` | `Row` | `SGELUActivation: x*gain*erf((x-mu)/(sg*sqrt(2)))` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SGELUActivation` |
| 272 | `1ae350e0` | `Row` | `CaLUActivation: z*(atan(z)/pi+0.5); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for CaLUActivation` |
| 273 | `9b803142` | `Row` | `LaLUActivation: z*(1-0.5*exp(-z)) if z>=th else z*0.5*exp(z); z=a*x+b` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LaLUActivation` |
| 274 | `1b1121af` | `Row` | `CoLUActivation (CoLU): z/(1-z*exp(-(z+exp(z)))); z=a*x+b` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for CoLUActivation` |
| 275 | `249a122f` | `Row` | `TripleStateSwishActivation: x*gain*sigma(x)*(sigma(x)+sigma(x-a)+sigma(x-b))` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TripleStateSwishActivation)` |
| 276 | `e2327bbc` | `Row` | `GeneralizedSwishActivation: z*sigma(exp(-z)); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GeneralizedSwishActivation)` |
| 277 | `f3914cb5` | `Row` | `ExponentialSwishActivation: exp(-z)*sigma(z); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ExponentialSwishActivation)` |
| 278 | `7887e1b3` | `Row` | `DerivativeSigmoidActivation: exp(-z)*sigma(z)**2; z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for DerivativeSigmoidActivation)` |
| 279 | `42a5cb23` | `Row` | `GiSHActivation: z*log(2-exp(-exp(z))); z=a*x+b` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for GiSHActivation` |
| 280 | `bef8f88c` | `Row` | `LogishActivation: z*log(1+sigma(z)); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for LogishActivation)` |
| 281 | `6bdf9173` | `Row` | `LogLogishActivation: z*(1-exp(-exp(z))); z=a*x+b` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for LogLogishActivation` |
| 282 | `b545fe9b` | `Row` | `ExpExpishActivation: z*exp(-exp(-z)); z=a*x+b` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ExpExpishActivation` |
| 283 | `e7a7a499` | `Row` | `SelfArctanActivation: z*atan(z); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SelfArctanActivation` |
| 284 | `2a2506ff` | `Row` | `PLogishActivation: ai*z*log(1+sigma(bi*z)); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PLogishActivation)` |
| 285 | `7414b825` | `Row` | `PhishActivation: z*tanh(z*Phi(z)); z=a*x+b` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for PhishActivation)` |
| 286 | `f30370d6` | `Row` | `SuishActivation: max(z,z*exp(-abs(z))); z=a*x+b` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SuishActivation` |
| 287 | `e160a41a` | `Row` | `TSReLUActivation: z*tanh(sigma(z)); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TSReLUActivation)` |
| 288 | `3b3f2bf3` | `Row` | `TBSReLUActivation: z*tanh(tanh(z/2)); z=a*x+b` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for TBSReLUActivation)` |
| 289 | `b7c61748` | `Row` | `LogSigmoidActivation: log(sigma(z)); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for LogSigmoidActivation)` |
| 290 | `d38fa248` | `Row` | `dSiLUActivation: sigma(z)*(1+z*(1-sigma(z))); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for dSiLUActivation)` |
| 291 | `1763f46d` | `Row` | `DoubleSiLUActivation: z*sigma(z*sigma(z)); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for DoubleSiLUActivation)` |
| 292 | `88fe3eb6` | `Row` | `MSiLUActivation: z*sigma(z)+exp(-z**2-1)/4; z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MSiLUActivation)` |
| 293 | `43b8d0b4` | `Row` | `TSiLUActivation: tanh(z*sigma(z)); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TSiLUActivation)` |
| 294 | `d6dc3af6` | `Row` | `ASiLUActivation: atan(z*sigma(z)); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ASiLUActivation)` |
| 295 | `2f5a287f` | `Row` | `SwATActivation: z*sigma(atan(z)); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SwATActivation)` |
| 296 | `89973ba7` | `Row` | `RSechActivation: z/cosh(z); z=a*x+b` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for RSechActivation)` |
| 297 | `587b5377` | `Row` | `LiSHTActivation: z*tanh(z); z=a*x+b` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for LiSHTActivation)` |
| 298 | `936839e5` | `Row` | `SoftPlusActivation (Softplus): log(1+exp(z)); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SoftPlusActivation)` |
| 299 | `2b48317f` | `Row` | `SmishActivation: a*zz*tanh(log(1+sigma(b*zz)))` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SmishActivation)` |
| 300 | `6290bbe1` | `Row` | `MishActivation: z*tanh(log(1+exp(z))); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MishActivation)` |
| 301 | `93fa341d` | `Row` | `TanhExpActivation: z*tanh(exp(z)); z=a*x+b` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhExpActivation)` |
| 302 | `e1d4818c` | `Row` | `SerfActivation: z*erf(log(1+exp(z))); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SerfActivation)` |
| 303 | `3f194fcf` | `Row` | `EANAFActivation: z*exp(z)/(exp(z)+2); z=a*x+b` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EANAFActivation` |
| 304 | `09c883d9` | `Row` | `SinSigActivation: z*sin(pi/2*sigma(z)); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SinSigActivation)` |
| 305 | `6346050e` | `Row` | `SiELUActivation: z*sigma(2*sqrt(2/pi)*(z+0.044715*z**3)); z=a*x+b` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SiELUActivation)` |


#### P04.C02 Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased families  (leaves 306..368, 63 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **MaxSig family (x := ai*x+bi pre-affine; d/dx_in = ai * d/dx)** | |
| 306 | `6ba1bd3b` | `Row` | `MaxSig: max(x, sigma(x))` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MaxSig)` |
| 307 | `f8c54598` | `Row` | `ThLU: x if x >= 0 else tanh(x/2)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ThLU)` |
| 308 | `f79882cd` | `Row` | `DiffELU: x if x >= 0 else a*(x*e**x - b*e**(b*x))` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for DiffELU` |
| 309 | `67089433` | `Row` | `SELU: s*x if x > 0 else s*alpha*(e**x - 1), s=1.0507, alpha=1.67326` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SELU` |
| 310 | `bdc43086` | `Row` | `RSigELU: a/sigma(-x) = a*(1+e**x) for x < 0; x for 0 <= x <= 1; x*(a*sigma(x)+1) for x > 1` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RSigELU)` |
| 311 | `88ff18f7` | `Row` | `RSigELUD: b*(e**x - 1) for x < 0; x for 0 <= x <= 1; x*(1+a*sigma(x)) for x > 1` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RSigELUD)` |
| 312 | `126fa2c3` | `Row` | `HardReLUE: a*(e**x - 1) for x < 0; x*(1 + a*(x+1)/2) for 0 <= x < 1; x*(1+a) for x >= 1` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for HardReLUE` |
| 313 | `204cada7` | `Row` | `ELiSH: x*sigma(x) for x >= 0 else (e**x - 1)*sigma(x)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ELiSH)` |
| 314 | `19ae4ffa` | `Row` | `HardELiSH: x*h for x >= 0 else h*(e**x - 1), h = clamp((x+1)/2, 0, 1)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for HardELiSH` |
| 315 | `5cd5e651` | `Row` | `LSReLU: x/(1+\|x\|) for x <= 0; x for 0 < x < b; log(a*x+1) + \|log(a*b+1) - b\| for x >= b` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for LSReLU` |
| 316 | `56014e4f` | `Row` | `EACU: b*x for x >= 0 else a*x*tanh(ln(1 + \|a\|**x))` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for EACU)` |
| 317 | `32b5ab62` | `Row` | `LReLU: cosh(x) for x > 0; -cosh(x) for x <= 0` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for LReLU` |
| 318 | `28ae7d4c` | `Row` | `IpLU: x for x >= 0 else 1/(1+\|x\|**a)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for IpLU` |
| 319 | `dafabffa` | `Row` | `PoLU: x for x >= 0 else (1-x)**(-a)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PoLU` |
| | | | **Softmax family (Jacobians; p = softmax output over dim; s = support indicator)** | |
| 320 | `a2624c0a` | `Row` | `SoftmaxActivation: p_i = e**(x_i)/sum_k e**(x_k)` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for SoftmaxActivation` |
| 321 | `74c429c8` | `Row` | `BetaSoftmaxActivation: p_i = e**(beta*x_i)/sum_k e**(beta*x_k)` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for BetaSoftmaxActivation` |
| 322 | `8a487082` | `Row` | `SoftMax2d: p = softmax(x_flat/T) over the H*W positions of each (n,c) map` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for SoftMax2d` |
| 323 | `773c1b36` | `Row` | `SoftMin: p_i = e**(-x_i)/sum_k e**(-x_k)` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for SoftMin` |
| 324 | `249b0490` | `Row` | `LogSumExp: m + ln(sum_k e**(x_k - m)), m = max(x)` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for LogSumExp` |
| 325 | `51df8f45` | `Row` | `Sparsemax: max(x - tau, 0), tau = (sum_{i in S} x_i - 1)/\|S\|, S = {i: 1 + k*x_(k) > sum_{j<=k} x_(j)}` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Sparsemax` |
| 326 | `04e185ec` | `Row` | `Entmax1_5: p_i = max(x_i/2 - tau, 0)**2 with sum p = 1` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Entmax1_5` |
| 327 | `844e5414` | `Row` | `EntmaxBisect: p_i = max((alpha-1)*(x_i - tau), 0)**(1/(alpha-1)) with sum p = 1 (tau by 50-step bisection)` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for EntmaxBisect` |
| | | | **Square-based family** | |
| 328 | `2c9b7f6f` | `Row` | `SQMAX: y_i = (x_i+shift)**2/(sum_k (x_k+shift)**2 + 1e-10)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SQMAX` |
| | | | **Misc: exp/log/special/pow** | |
| 329 | `b5c61947` | `Row` | `SoftPlus: ln(1 + e**x)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SoftPlus)` |
| 330 | `3d83777d` | `Row` | `Exponential: e**(-x)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for Exponential` |
| 331 | `efa9cd71` | `Row` | `ETanh: a*e**x*tanh(x)` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for ETanh)` |
| 332 | `3995cc7b` | `Row` | `Symexp: sign(x)*(e**\|x\| - 1)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Symexp` |
| 333 | `5b07592d` | `Row` | `LAF: 1 + sign(x)*ln(\|x\|)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for LAF` |
| 334 | `f3cd4cdb` | `Row` | `LogCosh: ln(cosh(x))` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for LogCosh)` |
| 335 | `103642a3` | `Row` | `GudermannianFunction: (2/pi)*atan(sinh(x))` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GudermannianFunction` |
| 336 | `09448a76` | `Row` | `Arctid: atan(x)**2 - x` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Arctid` |
| 337 | `05b2ae1d` | `Row` | `CombHSine: sinh(a*x) + asinh(a*x)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for CombHSine` |
| 338 | `1fb47ce1` | `Row` | `ModifiedArcSinh: (1/12)*asinh(x)*sqrt(\|x\|)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ModifiedArcSinh` |
| 339 | `a06f3132` | `Row` | `HyperSinh: sinh(x)/3 for x > 0 else x**3/4` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for HyperSinh` |
| 340 | `d1da9e33` | `Row` | `HcLSH: ln(cosh(x) + x*cosh(x/2)) for x >= 0 else ln(cosh(x)) + x` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for HcLSH)` |
| 341 | `455e2c79` | `Row` | `HybridReLUSigmoid: relu(x) + x*sigma(x)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for HybridReLUSigmoid)` |
| 342 | `d92156c1` | `Row` | `Snake: x + (1 - cos(2*alpha*x))/(2*alpha) = x + sin(alpha*x)**2/alpha` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for Snake` |
| 343 | `799dffc6` | `Row` | `SBAF: 1/(1 + k*xc**alpha*(1-xc)**(1-alpha)), xc = clamp(x,0,1)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SBAF` |
| 344 | `23cf9004` | `Row` | `PUAF: \|x\|**a for x > c; \|x\|**a*g(x) for -c <= x <= c, g = (c+x)**b/((c+x)**b + (c-x)**b); 0 for x < -c` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PUAF` |
| 345 | `981e844e` | `Row` | `ArandaOrdaz: 1 - (1 + a*e**x)**(-1/a)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ArandaOrdaz` |
| 346 | `2a20a05f` | `Row` | `PMAF: C*(1 - v**2)*e**(-v**2/2), v = x + a*sign(x), C = (2/sqrt(3))*pi**(-1/4)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for PMAF` |
| 347 | `5992204b` | `Row` | `PRBF: exp(-((x - 2*a*sign(x))/b)**2) for \|x\| > a else exp(-(x/b)**2)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for PRBF` |
| 348 | `cdb5b8aa` | `Row` | `Polyexp: P(x)*e**(-beta*x**2), P = sum_i a_i*x**i` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for Polyexp` |
| 349 | `df187fa1` | `Row` | `Wave: (1 - x**2)*e**(-a*x**2)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for Wave` |
| 350 | `68d1225b` | `Row` | `NCU: x - x**3` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for NCU` |
| 351 | `c810ee7f` | `Row` | `SPOCU: a*(h(x/c + b) - h(b)), h(u) = r(clamp(u,0,d)) + min(u,0), r(t) = t**8 - 2*t**7 + 2*t**3` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for SPOCU` |
| | | | **Misc: probability / inverse special functions** | |
| 352 | `0d92a0fb` | `Row` | `Probit: sqrt(2)*erfinv(clamp(2x-1, -1, 1)) = Phi^{-1}(x)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for Probit` |
| 353 | `6e66d835` | `Row` | `Logit: ln(x/(1-x))` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Logit` |
| | | | **Misc: sigmoid/softplus-based** | |
| 354 | `ed360f3b` | `Row` | `SmoothHardTanh: softplus_beta(x+1) - softplus_beta(x-1) - 1, softplus_beta(z) = ln(1+e**(beta*z))/beta` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SmoothHardTanh)` |
| 355 | `e4f21795` | `Row` | `NIPUNA: max(x, x*sigma(beta*x)) = x for x >= 0, x*sigma(beta*x) for x < 0` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for NIPUNA)` |
| | | | **Misc: trig / Sinc / wavelets / RBF** | |
| 356 | `40af62ce` | `Row` | `Sinc: sin(pi*x)/(pi*x), f(0)=1` | `pi * rect(w / 2)` |
| 357 | `4cb1584f` | `Row` | `MexicanHatTanh: tanh(x)*cos(omega*x)` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for MexicanHatTanh)` |
| 358 | `61892c5a` | `Row` | `WaveletActivation: t=(x-b)/a; shannon: sinc(t) [sin(pi t)/(pi t)]; morlet: cos(5t)*e**(-t**2/2); gabor: e**(-0.5*(t/sigma)**2)*cos(w*t)` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for WaveletActivation` |
| 359 | `0166e819` | `Row` | `UniversalQuantumActivation: alpha*g(u) + delta, u = omega*x + phi; g in {sin, cos, tanh, sigma, e**(-u**2), relu(u)**2, u}` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for UniversalQuantumActivation)` |
| 360 | `ce136f3d` | `Row` | `MultiQuadratic: sqrt((x-c)**2 + e**2), point=[c,e]` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MultiQuadratic` |
| 361 | `7ae7df3b` | `Row` | `InverseMultiQuadratic: ((x-c)**2 + e**2)**(-1/2), point=[c,e]` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for InverseMultiQuadratic` |
| | | | **Misc: chaotic maps** | |
| 362 | `63ca6734` | `Row` | `ChaoticActivations (mode hcaf): along dim of size n, a=sigma(x), c_0 = r*a*(1-a), c_{t+1} = r*c_t*(1-c_t), out_t = sum_j c_t[j] (t=0..n-1)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ChaoticActivations)` |
| 363 | `8b5cf819` | `Row` | `ChaoticActivations (mode fcaf): y = r*x*(1-x) + x + a - (b/(2*pi))*sin(2*pi*x) + e**(-c*x**2) + d, then roll(y, 1, dim)` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ChaoticActivations` |
| 364 | `59d2413a` | `Row` | `ChaoticActivations (mode ccaf): y = a*sin(pi*b*sin(pi*x)), then roll(y, 1, dim)` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ChaoticActivations` |
| 365 | `5fd8b70b` | `Row` | `ECTR: mode regular: max(tanh(ln(\|x\|+eps)), relu(x)) = x for x > 0; (x**2-1)/(x**2+1) for x < -1; 0 for -1 <= x <= 0; mode lstm: a*(tanh(x**2) + relu(x))` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for ECTR)` |
| | | | **Misc: KDAC / kWTA / reductions** | |
| 366 | `c90e243c` | `Row` | `KDAC: p=a*x, s=tanh(x), bz=b*x; h_min(u,v)=clamp(0.5+0.5*(u-v)/c,0,1), h_max(u,v)=clamp(0.5-0.5*(u-v)/c,0,1); q=h_min(bz,s); r = p if x > 0 else bz*(1-q) + s*h_max(q,s) + k*q*(1-q); w = h_max(p,r); y = p*(1-w) + r*w + k*w*(1-w)` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for KDAC)` |
| 367 | `14a946ca` | `Row` | `kWTA: x_i if i in topk(x, k, dim) else 0` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for kWTA` |
| 368 | `5a781962` | `Row` | `VBAF: sqrt(mean((x - mean(x))**2) + 1e-8) along dim (keepdim)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for VBAF` |


#### P04.C03 Activations: Adaptive: complex, EIS, fractional, locally-adaptive, misc, mixture, neuron-adaptive, piecewise (spline, rational, Fourier, Chebyshev, lookup)  (leaves 369..442, 74 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **Adaptive/ComplexActivations: sums of learned units, maxout-style, kernel** | |
| 369 | `1923aa5e` | `Row` | `VAFSplineInterpolationAF: y = a0 + sum_{i=1..k} a_i*f(b_i*x + c_i); f frozen base (relu/sigmoid/tanh, complex-aware), per-element a0,a_i,b_i,c_i` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for VAFSplineInterpolationAF)` |
| 370 | `f41fd9b5` | `Row` | `DY_ReLU: y = max_{i=0..k-1}(a_i*x + b_i), per-element a_i,b_i` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for DY_ReLU` |
| 371 | `11a1c5af` | `Row` | RandNNAcT: mode-dependent, per-element a,b, norm over `dim`: sigmoid: y = sigma(a*x+b); sin: y = sin(a*x+b); exp: y = exp(-a*r), r = \|\|x-b\|\|_2 over dim (keepdim); step: y = 1[a*x+b<=0]; mod: y = sqrt(r**2 + b**2), r = \|\|x-a\|\|_2 | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RandNNAcT)` |
| 372 | `3b1742d1` | `Row` | `KernelAcT: y = sum_{j=1..D} a_j*exp(-gamma*(x-d_j)**2); d_j = linspace(-B,B,D) fixed, gamma = 1/(6*Delta**2), Delta = 2B/(D-1); per-element a_j (Gaussian kernel activation function)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for KernelAcT` |
| | | | **Adaptive/EIS: exponential-integral-style rational/softplus family** | |
| 373 | `b8b253da` | `Row` | `EIS_General: y = x*sp(x)**a / (sqrt(b + c*x**2) + d*exp(-e*x) + 1e-6), sp(x) = ln(1+exp(x)); a clamped [0,1], b,c,d,e clamped >=0, each trainable per-element or fixed` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for EIS_General)` |
| 374 | `4b310d2f` | `Row` | `EIS1: EIS_General with a=1, b=0, c=1 fixed, d,e trainable (init 0,1): y = x*sp(x)/(abs(x) + d*exp(-e*x) + 1e-6)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for EIS1)` |
| 375 | `ede7f93b` | `Row` | `EIS2: EIS_General with a=1, d=0 fixed, b,c trainable (init 1,1): y = x*sp(x)/(sqrt(b + c*x**2) + 1e-6)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for EIS2)` |
| 376 | `be690ed2` | `Row` | `EIS3: EIS_General with a=0, b=1 fixed, c,d,e trainable (init 0,0,1): y = x/(sqrt(1 + c*x**2) + d*exp(-e*x) + 1e-6)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EIS3` |
| | | | **Adaptive/FractionallyAdaptive: Grunwald-Letnikov fractional derivatives (Gamma-weighted)** | |
| 377 | `ddd05a12` | `Row` | `FractionalAdaptiveAF: y = (1/(h**a + 1e-8)) * sum_{k=0..M-1} w_k(a)*f(x - k*h); w_0 = 1, w_k = w_{k-1}*(k-1-a)/k (= (-1)**k*binom(a,k)); a in [0,1] (learned, init 0, or fixed), h=0.1, M=10; sequence mode: causal depthwise conv1d over last dim of f(x) with taps w_k` | `fractional-order symbol (i*w)**alpha * F_base(w) for FractionalAdaptiveAF` |
| 378 | `cf1cd1a1` | `Row` | `FractionalSoftPlus: FractionalAdaptiveAF with f(z) = ln(1+exp(z))` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalSoftPlus)` |
| 379 | `f830e659` | `Row` | `FractionalTanh: FractionalAdaptiveAF with f(z) = tanh(z)` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for FractionalTanh)` |
| 380 | `df43e4ee` | `Row` | `FractionalSILU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*sigma(z) (z<0)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalSILU1)` |
| 381 | `aa94f7ff` | `Row` | `FractionalSILU2: FractionalAdaptiveAF with f(z) = z*sigma(z)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalSILU2)` |
| 382 | `0dae45df` | `Row` | `FractionalGELU1: FractionalAdaptiveAF with f(z) = z (z>=0); z*Phi(z) (z<0), Phi(z) = 0.5*(1+erf(z/sqrt(2)))` | `fractional-order symbol (i*w)**alpha * F_base(w) for FractionalGELU1` |
| 383 | `f31cd6ff` | `Row` | `FractionalGELU2: FractionalAdaptiveAF with f(z) = z*Phi(z)` | `fractional-order symbol (i*w)**alpha * F_base(w) for FractionalGELU2` |
| 384 | `f6df012e` | `Row` | `FractionalELU: FractionalAdaptiveAF with f(z) = z (z>=0); b*(exp(z)-1) (z<0), b fixed (default 1)` | `fractional-order symbol (i*w)**alpha * F_base(w) for FractionalELU` |
| 385 | `1028f0f3` | `Row` | `FractionalALU: FractionalAdaptiveAF with f(z) = z*sigma(l*z), l = LASigmoid per-element learned scale` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for FractionalALU)` |
| 386 | `86eb9338` | `Row` | `FractionalReLU: y = x**(1-a)/Gamma(2-a) (Caputo-style fractional derivative of ReLU), a in [0,1] per-element` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FractionalReLU` |
| 387 | `07260ada` | `Row` | `FractionalLReLU: exact mode: y = s(x)*x**(1-a)/Gamma(2-a), s = 1 (x>=0), b (x<0), b learned init 0 (or fixed 0.01); approx mode (default): FractionalAdaptiveAF with f(z) = z (z>=0); 0.1*z (z<0), a fixed 0.5` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FractionalLReLU` |
| 388 | `18247cbf` | `Row` | `FractionalPReLU: exact mode: same as FractionalLReLU exact with b learned (init 0); approx mode: FractionalAdaptiveAF with f(z) = z (z>=0); b*z (z<0), b learned per-element, a fixed 0.5` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FractionalPReLU` |
| 389 | `ad416c79` | `Row` | `ApproxFractionalALU: g = x*sigma(b*x), hh = g + sigma(x)*(1-g); y = g + a*sigma(b*x)*t, t = 1-g (a<=1); 1-2*hh (a>1); a clamped [0,2], b clamped [1,10], per-element` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ApproxFractionalALU)` |
| | | | **Adaptive/LocallyAdaptive: base wrapper** | |
| 390 | `8edd042c` | `Row` | `LAAF: y = f(a*x), f any base activation (sigmoid, tanh, relu, sinh, exp, cos used by LASigmoid/LATanh/LAReLU/SSinH/SExp/LAU/CosLU/PSTanh/LALReLU), a per-element learned (init ~0.01*randn); buffer n unused` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for LAAF)` |
| | | | **Adaptive/NeuronAdaptive: multi-term per-element learned** | |
| 391 | `0ae4d30d` | `Row` | `NeuronAdaptiveAF: y = a*exp(-b*x**2) + c*sigma(d*x), per-element a,b,c,d` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for NeuronAdaptiveAF)` |
| 392 | `39afee57` | `Row` | `SpecialNAF: y = a*exp(-b*x**2) + c*sigma(d*x) + e*sin(f*x), per-element a..f` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SpecialNAF)` |
| | | | **Adaptive/Piecewise: piecewise-linear, lookup tables, maxout** | |
| 393 | `45efac17` | `Row` | `MTLU: y = a_i*x + b_i for c_{i-1} <= x < c_i (c_{-1} = -inf, c_K = +inf); K fixed sorted thresholds, K+1 per-element (a_i,b_i)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MTLU` |
| 394 | `d8dd46a2` | `Row` | `CPN: segment k (sorted thresholds d_0<...<d_{K-1}, last x>=d_i wins): y = a_k*x + b_k + c_k*g(x); train mode blends smoothly: res_0 = a_0*x+b_0+c_0*g(x), res_{i+1} = (1-m_i)*res_i + m_i*v_{i+1}, m_i = sigma(s*(x-d_i)), v_j = a_j*x+b_j+c_j*g(x), s = 20; d learned scalars (sorted each call)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for CPN)` |
| 395 | `377bf2e1` | `Row` | `Variant_CPN: y = max_{k=0..K-1}(a_k*x + b_k*x*sigma(x) + c_k), per-element a_k,b_k,c_k (maxout over linear + SiLU)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for Variant_CPN)` |
| 396 | `ea70af05` | `Row` | `LuTU: lookup table with linear interpolation: n segments, anchors a_j = a0 + j*s, learned per-element values b_j; xc = clamp(x, a0, a0+n*s-1e-6), j = floor((xc-a0)/s), y = (b_j*(a_{j+1}-xc) + b_{j+1}*(xc-a_j))/s` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for LuTU` |
| 397 | `f3454a7e` | `Row` | `Variant_LuTU: y = sum_{j=0..n} y_j*r(x - a_j, tau), a_j = a0 + j*s, tau = t*s, r(u,tau) = (1 + cos(pi*u/tau))/(2*tau) for abs(u)<=tau else 0 (raised-cosine kernels), learned per-element y_j` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for Variant_LuTU` |
| 398 | `576bb78f` | `Row` | `Maxout: y_o = max_{i=1..k}(W_{o,i}.x + b_{o,i}); Linear(in, out*k) then view(-1,out,k).max(-1)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Maxout` |
| 399 | `3c760189` | `Row` | `Maxout_: y = max_{i=0..k-1}(a_i*x + b_i), elementwise per-element a_i (init 1), b_i (init 0)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Maxout_` |
| | | | **Adaptive/Mixture: ensembles of base activations f_i (frozen), N terms** | |
| 400 | `546ea3e7` | `Row` | `ABU: y = sum_{i=1..N} a_i*f_i(x), a_i scalar learned (init 1/N)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ABU` |
| 401 | `fe58b5a5` | `Row` | `MoGU_: y = sum_{i=1..N} a_i*f_i(x - b_i), a_i scalar (init 1/N), b_i per-element (init 0)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MoGU_` |
| 402 | `2a957a21` | `Row` | `MinMaxABU: y_i = sum_{j=1..N} softmax(a)_j * h_j(x_i), h_j(x_i) = (g_j(x_i) - m_j)/(M_j - m_j + eps), m_j = min and M_j = max of g_j(x) over batch dim 0; softmax over N, per-element a` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for MinMaxABU` |
| 403 | `dd842d87` | `Row` | `TCA: y = (1/N)*sum_{i=1..N} f_i(exp(a_i)*x + b_i), per-element a_i,b_i` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for TCA` |
| 404 | `4230835d` | `Row` | `TCAv2: y = sum_{i=1..N} s_i*f_i(exp(b_i*x + c_i)), s = softmax(a) over N, per-element b_i,c_i` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for TCAv2` |
| 405 | `208d7ec4` | `Row` | `APAF: y = sum_{i=1..N} (a_i/(S + 1e-6))*f_i(x), S = sum_l a_l (per-element normalization)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for APAF` |
| 406 | `62f9e234` | `Row` | `GABU: y = sum_{i=1..N} sigma(a_i)*f_i(x), per-element a_i` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GABU)` |
| 407 | `48273a63` | `Row` | `DeepKroneckerNN: y = sum_{i=1..N} a_i*f_i(b_i*x), per-element a_i,b_i` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for DeepKroneckerNN` |
| 408 | `d1e45d95` | `Row` | `RowdyAF: y = f(x) + sum_{j=1..n} w_j*c*sin(j*c*x) (mode sin) or sum_j w_j*c*cos(j*c*x) (mode cos); c scalar (default 1), per-element w_j` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for RowdyAF` |
| 409 | `ca39ccaf` | `Row` | SLAF: y = sum_{i=0..n-1} a_i*xh**i, xh = (x - mu)/(sigma + eps) normalized over `dim` (unbiased std, eps=1e-6) when normalize=True (default), per-element a_i | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SLAF` |
| 410 | `0ffc5359` | `Row` | `ChPAF: y = sum_{i=0..n-1} a_i*T_i(xh) (Chebyshev 1st kind: T_0=1, T_1=xh, T_i = 2*xh*T_{i-1} - T_{i-2}), xh normalized over dim like SLAF, per-element a_i` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for ChPAF` |
| 411 | `ec6903cd` | `Row` | `LPAF: y = sum_{i=0..n-1} a_i*P_i(xh) (Legendre: P_0=1, P_1=xh, P_i = ((2i-1)*xh*P_{i-1} - (i-1)*P_{i-2})/i), xh normalized over dim, per-element a_i` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for LPAF` |
| 412 | `01e33bf2` | `Row` | `HPAF: y = sum_{i=0..n-1} a_i*H_i(xh) (physicist Hermite: H_0=1, H_1=2*xh, H_i = 2*xh*H_{i-1} - 2*(i-1)*H_{i-2}), xh normalized over dim, per-element a_i` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for HPAF` |
| 413 | `c7ddfd28` | `Row` | `MoGU: y = sum_{i=1..n} a_i*phi((x-mu_i)/sigma_i)/abs(sigma_i) (Gaussian bumps; code: exp(-0.5*z**2)*rsqrt(2*pi*sigma**2)), per-element a_i,mu_i,sigma_i` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for MoGU` |
| 414 | `61969e89` | `Row` | `FourierSeries: y = a + sum_{i=1..n}(b_i*cos(i*d_i*x) + c_i*sin(i*d_i*x)), per-element a,b_i,c_i,d_i (learned frequency)` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for FourierSeries` |
| 415 | `6b8e05fb` | `Row` | `PAU: y = (sum_{i=0..m} a_i*x**i)/(1 + sum_{i=1..n} b_i*x**i), m = n (Pade activation unit), per-element a_i,b_i` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PAU` |
| 416 | `6592f41d` | `Row` | `SafePAU: y = (sum_{i=0..m} a_i*x**i)/(1 + abs(sum_{i=1..n} b_i*x**i))` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SafePAU` |
| 417 | `98b4e0f6` | `Row` | `RPAU: y = (sum_{i=0..m} a_i'*x**i)/(1 + abs(sum_{i=1..n} b_i'*x**i)); training: a_i' = a_i*(1+u), b_i' = b_i*(1+u'), u,u' ~ U(1-alpha,1+alpha) resampled per element each forward; eval: a'=a, b'=b` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RPAU` |
| 418 | `cfd9fb2f` | `Row` | `ERA: y = (sum_{i=0..m} a_i*x**i)/prod_{i=1..n}((x-c_i)**2 + d_i**2), m = n, per-element a_i,c_i,d_i (rational with positive-definite denominator)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ERA` |
| 419 | `1562d25f` | `Row` | `OPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} b_i*R_i(x)), m = n; R_i = orthogonal polynomial per mode: chebyshev-first T_i, chebyshev-second U_i, laguerre L_i, legendre P_i, physicist-hermite H_i(x), probabilistic-hermite code form H_i(x/sqrt(2)) (not scaled to He_i)` | `spherical Bessel j_n(w) / Hermite-Gaussian / delta^(n)(w) spectral expansion for OPAU` |
| 420 | `bee24fb8` | `Row` | `SafeOPAU: y = (sum_{i=0..m} a_i*R_i(x))/(1 + sum_{i=1..n} abs(b_i)*R_i(x)) (same R_i modes as OPAU)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SafeOPAU` |
| | | | **Adaptive/Misc: special-function, spline, RBF, kernel and iterative units** | |
| 421 | `f733301b` | `Row` | `ARBF: y = f(x)*exp(-(x-a)**2/(2*b**2)), f frozen base, per-element a,b (adaptive RBF gate)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ARBF` |
| 422 | `41cae831` | `Row` | `PGELU: y = x*Phi(x/a), per-element a` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PGELU` |
| 423 | `33a11211` | `Row` | `GEU: y = Phi(x/a), per-element a (Gaussian error unit)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for GEU` |
| 424 | `368a4100` | `Row` | `SGT: y = a*x**b (x>=0); c*x**d (x<0); a,c fixed scalars (defaults 1,0), b,d per-element learned exponents` | `fractional-order symbol (i*w)**alpha * F_base(w) for SGT` |
| 425 | `93f254c4` | `Row` | `MeLU: y = PReLU(x) + sum_{j=1..K} a_j*relu(c_j - abs(x - b_j)), b_j=0, c_j=1 unless set, per-element a_j` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for MeLU` |
| 426 | `c4068a19` | `Row` | `APLU: y = relu(x) + sum_{s=1..S} a_s*relu(-x + b_s) (adaptive piecewise linear unit), S=5 hinges, per-element a_s,b_s` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for APLU` |
| 427 | `b3ab6dca` | `Row` | `APALU: y = relu(x) + sum_{i=1..H}(a_i*relu(b_i - x) + c_i*relu(x - d_i)), H=5 learned hinges, per-element a_i,b_i,c_i,d_i` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for APALU` |
| 428 | `087d130a` | `Row` | `SPLASH: y = sum_{s=1..K} a+_s*relu(x - b_s) + sum_{s=1..K} a-_s*relu(-x - b_s), K = (S+1)/2, symmetric hinges, per-element a+_s,a-_s,b_s` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SPLASH` |
| 429 | `513c7cbb` | `Row` | `MBA: y_{k*C+c} = f(x_c + beta_{k,c}), k=0..K-1, f frozen (default relu); multi-bias activation expands channels C -> K*C (per-element biases)` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for MBA` |
| 430 | `bc570e4e` | `Row` | `SIAF: y = sum_{i=0..N-1} a_i*relu(b_i*x + c_i), N=3, per-element a_i,b_i,c_i (one-hidden-layer ReLU net per element)` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SIAF` |
| 431 | `5bc7e6c3` | `Row` | `SplineInterpolationAF: train: y = (1/m)*sum_{j=0..m-1} sigma(beta*(x - q_j)); eval: (1/m)*sum_j 1[x>=q_j]; q_0 = s, q_j = s + sum_{l=1..j} sp(i_l), sp = ln(1+exp(.)), beta = 50, per-element s and i_l (learned monotone staircase / CDF)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SplineInterpolationAF)` |
| 432 | `7517709a` | `Row` | `TruG: y = x + sigma(N/(D + 1e-8)); N = (phi((e1-x)/s) - phi((e2-x)/s))/s, D = Phi((e1-x)/s) - Phi((e2-x)/s) (truncated-Gaussian mean-style term), e1=-1, e2=1, s=1, per-element learned` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TruG)` |
| 433 | `90b8f9b4` | `Row` | `ARiA: y = A + (K - A)/((C + Q*exp(-B*x))**(1/(mu + 1e-6)) + 1e-6) (Richards generalized logistic), 6 per-element params` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ARiA` |
| 434 | `9ac927c8` | `Row` | `MWF: y = (x/a)**(b-1)*exp(-(x/c)**d) (Weibull-shaped), per-element a,b,c,d` | `fractional-order symbol (i*w)**alpha * F_base(w) for MWF` |
| 435 | `0dd16f4d` | `Row` | `ExpCos: y = exp(-a*x**2)*cos(b*x), per-element a,b (Gabor-like, zero-centered)` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ExpCos` |
| 436 | `1450737a` | `Row` | `AdaptiveGabor: y = exp(-0.5*((x-mu)/sigma)**2)*cos(omega*(x-mu) + phi), sigma = exp(log_sigma), per-element mu,log_sigma,omega,phi` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for AdaptiveGabor` |
| 437 | `de083375` | `Row` | `IterativeRefractoryReLU: L unrolled layers, h_0 = 0: u_l = x - beta_l*h_{l-1}, y_l = relu(u_l), h_l = gamma_l*h_{l-1} + y_l; output y_L; per-layer per-element beta_l,gamma_l` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for IterativeRefractoryReLU` |
| 438 | `605b3ee3` | `Row` | `RefractoryReLU: stateful over time, input (B,T,C), h_0 = init_state: u_t = x_t - beta*h_{t-1}, y_t = relu(u_t), h_t = decay*h_{t-1} + y_t` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for RefractoryReLU` |
| 439 | `2e17e1e2` | `Row` | `OGAB: y = f(W*x + B^T*softmax(G*x + g)), W orthogonal (parametrizations.orthogonal), B = bias bank (num_groups x d), G,g gate Linear` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for OGAB` |
| 440 | `a674e759` | `Row` | `RationalTanh5_4: y = (x + a1*x**3 + a2*x**5)/(1 + b1*x**2 + b2*x**4), a1=0.1333333, a2=0.0053968, b1=0.4666667, b2=0.0206349 (learnable scalars, Pade 5/4 tanh approximant)` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for RationalTanh5_4)` |
| 441 | `7088d0de` | `Row` | `AdACT: y = sum_{i=1..N} softmax(w)_i*f_i(x), f_i named base activations (instantiated via Activation), w learned scalars (code: softmax(dim=-0), i.e. dim 0)` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for AdACT` |
| 442 | `b5dccec1` | `Row` | `MetaACON: y = (p1-p2)*x*sigma(beta*(p1-p2)*x) + p2*x, beta = sigma(fc2(relu(BN(fc1(mean_pool(x)))))), per-feature p1,p2, reduction r=16` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for MetaACON)` |


#### P04.C04 Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / SquareRoot / WeightedSigmoid, Complex, Convolution, Gated Linear Units  (leaves 443..536, 94 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **Adaptive/Relu** | |
| 443 | `48f4ad4c` | `Row` | `PReLU: x if x>=0 else x/(a+1e-8), a per-channel learned (base of AdaptiveCombinationReLU)` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for PReLU` |
| 444 | `1c7ba8dc` | `Row` | `FunPReLU: max(x, t), t = depthwise kxk conv of x with learned w (init 1/k**2), t_i = sum_m w_m x_(i+m)` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for FunPReLU` |
| 445 | `bd1568c5` | `Row` | `SAU: (1/(2b))*sqrt(2/pi)*e**(-b**2*x**2/2) + ((1+1/a)/2)*x + ((1-1/a)/2)*x*erf(b*x/sqrt(2)), a,b per-channel` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SAU` |
| 446 | `eb9fb6e7` | `Row` | `SMU: ((1+a)*x + (1-a)*x*erf(b*(1-a)*x))/2` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SMU` |
| 447 | `9b3292dc` | `Row` | `ErfReLU: x if x>=0 else a*erf(x)` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ErfReLU` |
| 448 | `95e91b2b` | `Row` | `RMAF: b*a*x/(0.25/sigma(x)+0.75)**c = b*a*x*(1+0.25*e**(-x))**(-c), a learned, b,c fixed` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for RMAF)` |
| 449 | `3ad9c402` | `Row` | `PVLU: relu(x) + a*sin(b*x)` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for PVLU` |
| 450 | `6626e7f6` | `Row` | `HexaReLU: sum_(i=1..6) w_i*relu(x - b_i), w_i per-channel, b_i scalar` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for HexaReLU` |
| 451 | `4b64d5da` | `Row` | `NParameterSplineReLU: sum_(i=1..N) w_i*relu(x - b_i), w_i per-channel, b_i scalar` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for NParameterSplineReLU` |
| 452 | `34f3685c` | `Row` | `SoftExponential: a>0: (e**x-1)/a + a; a<0: -ln(1 - a*(x+a))/a; a=0: x (a shifted by +1e-8 in code)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SoftExponential` |
| 453 | `4743d635` | `Row` | `PDELU: x if x>=0 else a*((1+(1-b)*x)**(1/(1-b)) - 1), b fixed 0.9, a learned` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PDELU` |
| 454 | `3c068c4c` | `Row` | `EDELU: x if x>=c else (e**(a*x)-1)/B, B=(e**(a*c)-1)/c, a=max(a,0), a,c learned` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EDELU` |
| 455 | `fb12342c` | `Row` | `PELU: (a/b)*x if x>=0 else a*(e**(x/b)-1), a,b learned` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for PELU` |
| 456 | `9b138e0f` | `Row` | `AdaptiveCombinationReLU: mode 1: s*PReLU(x) + (1-s)*PELU(x), s=sigma(a*x); mode 0: a*LeakyReLU(x) + (1-a)*ELU(x)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AdaptiveCombinationReLU)` |
| 457 | `6492c43e` | `Row` | `RePSKU: u=x-b, v=x-c, h=-sign(v)*(v/d)**e, f = u/(1+e**h) if u>=0 else 0 (b,c,d learned, e exponent)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePSKU` |
| 458 | `75370517` | `Row` | `RePSHU: 2*x - RePSKU(x) if x>=b else 0` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePSHU` |
| 459 | `40e047c7` | `Row` | `RePSU: a*RePSKU(x) + (1-a)*RePSHU(x), a learned` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for RePSU` |
| 460 | `b6191f68` | `Row` | `PFPLUS: a*x*(1-b*x)**(H(x)-1) = a*x (x>=0), a*x/(1-b*x) (x<0), H = Heaviside` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PFPLUS` |
| 461 | `4942b1c1` | `Row` | `ReLTanh: x<=a: m_a*(x-a)+tanh(a); a<x<b: tanh(x); x>=b: m_b*(x-b)+tanh(b); m_z=4/(e**z+e**(-z))**2=sech(z)**2; a clamped to (-inf,-1.5], b to [0,0.5]` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for ReLTanh)` |
| 462 | `4c65b799` | `Row` | `BLU: a*sqrt(x**2+1) + x, a=clamp(a,-1,1)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for BLU` |
| 463 | `3eafb4e7` | `Row` | `ReBLU: BLU(x) if x>0 else 0` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ReBLU` |
| 464 | `f7d774cf` | `Row` | `AOAF: max(0, x - b*m) + c*m, m = mean(x) over dim (N elements), b,c fixed` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for AOAF` |
| 465 | `ace4850d` | `Row` | `DReLU: max(x, a), a=(min(x)+max(x))/2 over all elements of x` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for DReLU` |
| 466 | `6414dbf5` | `Row` | `ChaoticReLU: s_(n+1)=r*s_n*(1-s_n) (logistic map state buffer, one step per forward), additive_input: relu(z+s)` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ChaoticReLU` |
| 467 | `a7f5858a` | `Row` | `AELU: x if x>0 else alpha(x)*(e**x-1), alpha = s*sigma(W2*relu(W1*c+b1)+b2), c = spatial mean of x (context mode) or per-pixel 1x1-conv net on x (pixel mode), s learned scalar` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AELU)` |
| | | | **Adaptive/SAVEInspiredActivations** | |
| 468 | `76540b7a` | `Row` | `SAVEInspiredSin: a*sin(b*x+c)` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for SAVEInspiredSin` |
| 469 | `7824bb18` | `Row` | `SAVEInspiredExp: a*e**(b*x)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for SAVEInspiredExp` |
| 470 | `2fddb97e` | `Row` | `SAVEInspiredPow: a*x**(1-b)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for SAVEInspiredPow` |
| 471 | `0654913a` | `Row` | `SAVEInspiredPowReLU: a*relu(x)**b` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredPowReLU` |
| 472 | `02684b69` | `Row` | `SAVEInspiredExpSig: e**x/(1+e**(-a*x))` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SAVEInspiredExpSig)` |
| 473 | `804b5b16` | `Row` | `SAVEInspiredLinDiv: relu((a*x+b)/(c*x+d))` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredLinDiv` |
| 474 | `87c57db3` | `Row` | `SAVEInspiredFuncReLU: sum_(i=1..N) a_i*relu(f_i(x)), f_i arbitrary sub-activations` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredFuncReLU` |
| 475 | `98223b50` | `Row` | `SAVEInspiredReluFunc: relu(f_1(x)*f_2(x))` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SAVEInspiredReluFunc` |
| | | | **Adaptive/Sigmoid** | |
| 476 | `38cfe177` | `Row` | `AdaptiveSigmoid: tanh(p*x)/(p+1e-8), p=max(a,0)/2` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AdaptiveSigmoid)` |
| 477 | `5dc437cf` | `Row` | `ASSF: sigma(a*x)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ASSF)` |
| 478 | `c1817123` | `Row` | `TanhSoft: tanh(a*x + b*e**(c*x))*ln(d+e**x); a<=1, b>=0, c>=-1e-8, 0<=d<=1 (clamped)` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhSoft)` |
| 479 | `c88e7eb1` | `Row` | `TanhSoft1: tanh(a*x)*ln(1+e**x), a<=1` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for TanhSoft1)` |
| 480 | `d52765f6` | `Row` | `TanhSoft2: x*tanh(b*e**(c*x)), b>=0, c>=-1e-8` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhSoft2)` |
| 481 | `129b0277` | `Row` | `TanhSoft3: ln(1 + e**x*tanh(a*x)), a<=1` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for TanhSoft3)` |
| 482 | `be025651` | `Row` | `PSF: sigma(x)**m` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PSF)` |
| 483 | `25e672df` | `Row` | `GRA: 1 - a/(a + (1+b*x)**c + 1e-8), b,c>=1e-8` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GRA` |
| | | | **Adaptive/Softmax** | |
| 484 | `4db7f5a4` | `Row` | `TunedSoftmax: softmax(x)_i + c_i over dim, p=softmax(x)` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for TunedSoftmax` |
| 485 | `2687b7c1` | `Row` | `LNORM: z = x - M_(a,b)(x), y = z/(glm(z;c,d)+1e-8), glm(v;al,be)=ln(sum_k al**((1+be)*v_k)/(sum_k al**(be*v_k)+1e-6))/ln(al+1e-6) over dim` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for LNORM` |
| 486 | `eca7303c` | `Row` | `GLSoftmax: softmax(LNORM(x)) over dim` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for GLSoftmax` |
| 487 | `f080347f` | `Row` | `PNORM: z = x - M(x), y = z/(gpm(z;c,d)+1e-8), gpm(v;al,be)=(sum_k al**(be*v_k) - ln(N))/(be*ln(al)+1e-6) over dim` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for PNORM` |
| 488 | `2a92e0e4` | `Row` | `GPSoftmax: softmax(PNORM(x)) over dim` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for GPSoftmax` |
| 489 | `2ef8cef5` | `Row` | `FunctionalSoftMax: y=f(x) elementwise, S=sum_k y_k over dim, out=y/(max(S,0)+1e-8)` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for FunctionalSoftMax` |
| | | | **Adaptive/SquareRoot** | |
| 490 | `add10158` | `Row` | `MSRF: sqrt(x**2+eps), eps=1e-6 (smooth abs; base of all *Plus)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MSRF` |
| 491 | `f24d2f15` | `Row` | `StepPlus: 0.5*(1 + x/sqrt(x**2+eps)) (base of SwishPlus, LogishPlus)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for StepPlus` |
| 492 | `18e1d21b` | `Row` | `BipolarPlus: x/sqrt(x**2+eps) (base of MishPlus)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for BipolarPlus` |
| 493 | `c6b733d8` | `Row` | `SReLUPlus: 0.5*(a-1)*(A(x-t)-A(x+t)) + a*x, A(z)=sqrt(z**2+eps), a,t learned` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SReLUPlus` |
| 494 | `36c5a6bf` | `Row` | `TSAFPlus: (A(x-a+c)+A(x-a)+A(x+b-c)-A(x-b))/c, A(z)=sqrt(z**2+eps), a,b,c learned` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for TSAFPlus` |
| 495 | `1bc69050` | `Row` | `HardShrinkPlus: x*(1 + 0.5*(B(x-a)-B(x+a))), B(z)=z/sqrt(z**2+eps), a learned` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for HardShrinkPlus` |
| 496 | `d2ab82f9` | `Row` | `MeLUPlus: t = c - A(x-b), f = 0.5*(t + A(t)), A(z)=sqrt(z**2+eps), b,c learned` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MeLUPlus` |
| 497 | `65f42911` | `Row` | `ELUPlus: t=a*(e**x-1), f = 0.5*(t + A(t) + x + A(x)), A(z)=sqrt(z**2+eps), a fixed` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ELUPlus` |
| 498 | `e9d6b35d` | `Row` | `SignReLU: (x-abs(x))/(2*A(1-x)) + 0.5*(x+abs(x)), A(z)=sqrt(z**2+eps)` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SignReLU` |
| 499 | `40cb2185` | `Row` | `SignReLUPlus: (x-A(x))/(2*A(1-x)) + 0.5*(x+A(x)), A(z)=sqrt(z**2+eps)` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for SignReLUPlus` |
| 500 | `27a92e69` | `Row` | `MishPlus: x*B(B(x)), B(z)=z/sqrt(z**2+eps)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for MishPlus` |
| | | | **Adaptive/WeightedSigmoid** | |
| 501 | `62c8a9d8` | `Row` | `AdaptiveSwish: x*sigma(a*x) (uses ASSF)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for AdaptiveSwish)` |
| 502 | `32921c6c` | `Row` | `ACON_B: t=(1-b)*x, f = t*sigma(a*t) + b*x` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ACON_B)` |
| 503 | `e0f05695` | `Row` | `ACORN_C: t=(c-b)*x, f = t*sigma(a*t) + b*x` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ACORN_C)` |
| 504 | `ed5a6b44` | `Row` | `PATS: x*atan(a*pi*sigma(x)), a ~ U(lower,upper) sampled per forward (train), mid-point (eval); not learned` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for PATS)` |
| 505 | `ab38bbf6` | `Row` | `AQuLU: x if x>=(1-b)/a; 0 if x<-b/a; a*x**2+b*x otherwise (a>=1e-6)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for AQuLU` |
| 506 | `a0135082` | `Row` | `SinLU: (x + a*sin(b*x))*sigma(x)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SinLU)` |
| 507 | `be8b568f` | `Row` | `ErfAct: x*erf(a*e**(b*x))` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for ErfAct` |
| 508 | `75f23e79` | `Row` | `PSerf: forward is x*erf(x) (a,b are created but unused: term=a*ln(1+e**(b*x)) is discarded)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for PSerf` |
| 509 | `7acdeb6a` | `Row` | `Swim: 0.5*x*(1 + a*x/sqrt(1+x**2))` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for Swim` |
| | | | **Complex** | |
| 510 | `b65d40d6` | `Row` | `ComplexActivation: mode sep: a(Re z)+i*a(Im z); mag: e**(i*phi)*A(r); rot: gamma*A(r)*e**(i*(phi+theta)); r=abs(z), phi=arg(z), theta learned phase` | `2D complex-plane / Wirtinger Fourier transform F(k_x, k_y) for ComplexActivation` |
| 511 | `e2e25b99` | `Row` | `ModReLU: relu(r+b)/(r+1e-8)*z, r=abs(z), b fixed or learned` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ModReLU` |
| 512 | `54602546` | `Row` | `zReLU: z if 0<=arg(z)<=pi/2 else 0` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for zReLU` |
| 513 | `0fd8b3cc` | `Row` | `ComplexSigmoid: 1/(1+e**(-z)) (holomorphic)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexSigmoid)` |
| 514 | `db66d0cb` | `Row` | `ComplexTanh: sinh(z)/cosh(z) (holomorphic)` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for ComplexTanh)` |
| 515 | `ebf85b27` | `Row` | `ComplexSiLU: z*sigma(z) (holomorphic)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexSiLU)` |
| 516 | `0c810d14` | `Row` | `ComplexSoftplus: e**(i*phi)*softplus_beta(r), softplus_beta(r)=ln(1+e**(beta*r))/beta (linear for beta*r>threshold)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexSoftplus)` |
| 517 | `2673051e` | `Row` | `ComplexMish: z*tanh(S), S=e**(i*phi)*softplus(r) (complex tanh of magnitude-softplus)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexMish)` |
| 518 | `1e6767a3` | `Row` | `ComplexGELU: e**(i*phi)*GELU(r) = z*Phi(r), r=abs(z) (exact erf form; tanh approximate option)` | `tempered distribution (-i*pi*csch / STFT-windowed FFT for ComplexGELU)` |
| 519 | `b37f8e0b` | `Row` | `ComplexSoftsign: z/(1+abs(z))` | `2D complex-plane / Wirtinger Fourier transform F(k_x, k_y) for ComplexSoftsign` |
| 520 | `a3c16639` | `Row` | `ComplexGLU: f = a*sigma(b), z split along dim into complex halves (a,b)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexGLU)` |
| 521 | `de458c87` | `Row` | `ComplexLogSigmoid: z - ln(e**z + 1) = -ln(1+e**(-z)) (principal complex log)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for ComplexLogSigmoid)` |
| 522 | `0d24aa47` | `Row` | `ComplexSinc: sin(pi*z)/(pi*z) (holomorphic, entire)` | `weighted sum of shifted Dirac impulses delta(w +- k*w0) (or windowed sinc lobes) for ComplexSinc` |
| 523 | `667084ca` | `Row` | `ComplexSoftmax: f_k = z_k*p_k/r_k, p=softmax(abs(z)) over dim (magnitude softmax, phase kept)` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for ComplexSoftmax` |
| 524 | `2513842e` | `Row` | `ComplexLogSoftmax: f_k = log_softmax(abs(z))_k (real-valued, imaginary part 0)` | `multidimensional k-space / FFT along feature dim (or characteristic-function spectrum) for ComplexLogSoftmax` |
| 525 | `57e4e393` | `Row` | `ComplexCustomStringActivationLayer: eval of user expression over complex linear maps x_k = W_k*z + b_k (real/imag Linear pair), activations A_k, parameters w_k,b_k` | `2D complex-plane / Wirtinger Fourier transform F(k_x, k_y) for ComplexCustomStringActivationLayer` |
| | | | **ConvolutionActivations** | |
| 526 | `24bf4a25` | `Row` | `ConvolutionActivation: u = W_in*x; (x1,x2) = split(u) (alternate or block); g=W_g*x1, v=W_u*x2; a=f1(g); c = central crop (start (n-1)//2, length n) of the linear convolution a*v computed by FFT with pad 2n-1; y = f2(c) (optional W_out)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for ConvolutionActivation` |
| | | | **GatedLinearUnits** | |
| 527 | `da28baa9` | `Row` | `GatedLinearUnits: x1*f(x2), x1=W1*x+b1, x2=W2*x+b2 (generic f)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GatedLinearUnits` |
| 528 | `54ec00ad` | `Row` | `GLUActivation: f1(x1)*f2(x2)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GLUActivation` |
| 529 | `81bff786` | `Row` | `GTUActivation: tanh(x1)*sigma(x2)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for GTUActivation)` |
| 530 | `5d57f164` | `Row` | `ReGLUActivation: x1*relu(x2)` | `piecewise tempered distribution (-1/w**2, delta, delta' terms) or compactly-supported sinc/B-spline spectrum for ReGLUActivation` |
| 531 | `9c28e371` | `Row` | `GEGLUActivation: x1*GELU(x2) = x1*x2*Phi(x2) (ParametricGELU if gelu_trainable)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for GEGLUActivation` |
| 532 | `787cb36c` | `Row` | `SwiGLUActivation: x1*x2*sigma(x2) (ParametricSILU if gelu_trainable)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SwiGLUActivation)` |
| 533 | `744c595a` | `Row` | `EGLUActivation: x1*e**(-x2**2)` | `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature or FFT for EGLUActivation` |
| 534 | `06716918` | `Row` | `LiGLUActivation: x1*x2 (bilinear)` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for LiGLUActivation` |
| 535 | `dc3de436` | `Row` | `SEGLUActivation: sigma(x1)*e**(x2)` | `tempered distribution via F{f'} = i*w*F(w) (csch / delta / STFT-windowed FFT for SEGLUActivation)` |
| 536 | `7ce07ea3` | `Row` | `CustomStringActivationLayer: eval of user expression over linear maps x_k=W_k*x+b_k, activations A_k(.), params w_k,b_k` | `tempered distribution via F{f'} = i*w*F(w) or windowed FFT / Gauss-Kronrod oscillatory quadrature for CustomStringActivationLayer` |


### Part P05 — POLYNOMIAL, ALGEBRAIC, VECTOR, TENSOR, MATRIX, NUMBER THEORY, AND BEYOND  (leaves 537..583)


#### P05.C01 Polynomial Space  (leaves 537..543, 7 leaves)

| ord | key | kind | expression | fourier transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 537 | `76995354` | `Row` | `sum_(k=0..n) a_k * t**k (on R)` | `2*pi * sum_(k=0..n) a_k * i**k * delta^(k)(w)` |
| 538 | `d284a327` | `Row` | `t**n * rect(t / 2)` | `2 * i**n * d^n/dw^n (sin(w)/w)` |
| 539 | `929839b9` | `Row` | `Legendre P_n(t) * rect(t / 2)` | `2 * (-i)**n * j_n(w) (spherical Bessel)` |
| 540 | `b139bc54` | `Row` | `Chebyshev T_n(t) / sqrt(1-t**2) * rect(t / 2)` | `pi * (-i)**n * J_n(w)` |
| 541 | `a86f1d3b` | `Row` | `Hermite H_n(t) * e**(-t**2 / 2)` | `sqrt(2*pi) * (-i)**n * H_n(w) * e**(-w**2 / 2)` |
| 542 | `3f9fd007` | `Row` | `Laguerre L_n(t) * e**(-t/2) * H(t)` | `(i*w - 1/2)**n / (i*w + 1/2)**(n+1)` |
| 543 | `c8bab9ea` | `Row` | `Polynomial multiplication p(t)*q(t) via FFT` | `IFFT(FFT(p) * FFT(q)) in O(N log N)` |


#### P05.C02 Vector Space and Vector Calculus (Euclidean R**n unless noted)  (leaves 544..553, 10 leaves)

| ord | key | kind | expression | fourier transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 544 | `b693a4e4` | `Row` | `grad f(x)` | `i * k * F(k)` |
| 545 | `61625d79` | `Row` | `div V(x)` | `i * k . V_hat(k)` |
| 546 | `41f433f0` | `Row` | `curl V(x) (R**3)` | `i * k x V_hat(k)` |
| 547 | `99abd83b` | `Row` | `Laplacian f(x)` | `-\|\|k\|\|**2 * F(k)` |
| 548 | `d1493027` | `Row` | `Poisson equation Laplacian u = -rho` | `U(k) = rho_hat(k) / \|\|k\|\|**2` |
| 549 | `e03a42bd` | `Row` | `Helmholtz equation (Laplacian + k0**2) u = -f` | `U(k) = F(k) / (\|\|k\|\|**2 - k0**2)` |
| 550 | `9384af58` | `Row` | `Heat equation du/dt = alpha * Laplacian u` | `U(t, k) = U(0, k) * e**(-alpha * \|\|k\|\|**2 * t)` |
| 551 | `11ebf09e` | `Row` | `Wave equation d2u/dt2 = c**2 * Laplacian u` | `U(t, k) = U(0,k)*cos(c*\|\|k\|\|*t) + U_t(0,k)*sin(c*\|\|k\|\|*t)/(c*\|\|k\|\|)` |
| 552 | `4adb7ba5` | `Row` | `Schrodinger i*du/dt = -(1/2)*Laplacian u` | `U(t, k) = U(0, k) * e**(-i * \|\|k\|\|**2 * t / 2)` |
| 553 | `c53fcb3c` | `Row` | `Radon Transform R f(theta, s) (Fourier Slice)` | `F_1D{R f(theta, .)}(w) = F_nD(w * theta)` |


#### P05.C03 Function Spaces and Tempered Distributions  (leaves 554..559, 6 leaves)

| ord | key | kind | expression | fourier transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 554 | `d3a9e4cf` | `Row` | `Schwartz space S(R**n)` | `F: S(R**n) -> S(R**n) is a topological isomorphism` |
| 555 | `80f27a49` | `Row` | `L**2(R**n) (Plancherel)` | `F: L**2 -> L**2 is unitary up to (2*pi)**(n/2)` |
| 556 | `bda095a1` | `Row` | `Tempered distributions S'(R**n)` | `<F{T}, phi> = <T, F{phi}>` |
| 557 | `5be3e85d` | `Row` | `Sobolev space H**s(R**n)` | `f in H**s <=> (1 + \|\|k\|\|**2)**(s/2) * F(k) in L**2(R**n)` |
| 558 | `57bf2802` | `Row` | `P.V.(1 / x)` | `-i*pi * sign(w)` |
| 559 | `cbfb47d9` | `Row` | `\|x\|**(alpha - n) (Riesz potential, 0 < alpha < n)` | `c_(n,alpha) * \|\|k\|\|**(-alpha)` |


#### P05.C04 Tensors (nD FFT and spectral tensor fields)  (leaves 560..562, 3 leaves)

| ord | key | kind | expression | fourier transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 560 | `92f6c825` | `Row` | `nD Tensor FFT over axes (d_1..d_r)` | `X_hat[k_1..k_r] = sum x[n_1..n_r] * prod_m e**(-2*pi*i*k_m*n_m/N_m)` |
| 561 | `bf27976b` | `Row` | `Mode-m Tensor-Matrix product + FFT` | `commutes with FFT along other modes` |
| 562 | `2bad851c` | `Row` | `Covariant Laplacian on compact manifold M` | `spectral expansion f = sum_j <f, phi_j> * phi_j, Laplacian phi_j = -lambda_j * phi_j` |


#### P05.C05 Matrices (circulant diagonalization, resolvents, spectral measures)  (leaves 563..568, 6 leaves)

| ord | key | kind | expression | fourier transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 563 | `4774a1de` | `Row` | `Circulant matrix C(c)` | `C = F* * diag(FFT(c)) * F (diagonalized by DFT matrix F)` |
| 564 | `30c84cf7` | `Row` | `Block-circulant BCCB matrix` | `diagonalized by 2D DFT` |
| 565 | `6a7c45e2` | `Row` | `Toeplitz matrix-vector product T*v` | `embed in 2N circulant -> O(N log N) via FFT` |
| 566 | `cb189019` | `Row` | `e**(t*A) * H(t)` | `(i*w*I - A)**(-1) (resolvent for Hurwitz A)` |
| 567 | `0f9d33a6` | `Row` | `LTI system y = C * e**(t*A) * B * H(t) + D*delta(t)` | `H(i*w) = C * (i*w*I - A)**(-1) * B + D` |
| 568 | `dc527437` | `Row` | `2D Image / Kernel I(x, y)` | `2D DFT I_hat(u, v) = sum_x sum_y I(x,y)*e**(-2*pi*i*(u*x/M + v*y/N))` |


#### P05.C06 Number Theory and Discrete Structures  (leaves 569..574, 6 leaves)

| ord | key | kind | expression | fourier transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 569 | `c40b8738` | `Row` | `Finite Fourier Transform on Z/N Z` | `f_hat(k) = sum_(n=0..N-1) f(n) * e**(-2*pi*i*k*n/N)` |
| 570 | `349a7721` | `Row` | `Quadratic Gauss sum g(a; p)` | `sum_(n=0..p-1) e**(2*pi*i*a*n**2/p)` |
| 571 | `d0f619d9` | `Row` | `Ramanujan sum c_q(n)` | `sum_(1<=a<=q, gcd(a,q)=1) e**(2*pi*i*a*n/q)` |
| 572 | `bbf5cbcd` | `Row` | `Gauss sum of Dirichlet character chi` | `tau(chi) = sum_(a=1..q) chi(a) * e**(2*pi*i*a/q)` |
| 573 | `bc2f3160` | `Row` | `Theta function modularity (Poisson summation)` | `sum_n e**(-pi*t*n**2) = (1/sqrt(t)) * sum_k e**(-pi*k**2/t)` |
| 574 | `9aa635ee` | `Row` | `Mellin-Fourier transform on R_+^*` | `M[f](s) = integral(0..inf) x**(s-1)*f(x) dx = F{f(e**u)}(i*s)` |


#### P05.C07 Discrete, q-, Time-Scale and Stochastic Calculus  (leaves 575..583, 9 leaves)

| ord | key | kind | expression | fourier transform |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 575 | `2beaba92` | `Row` | `DTFT of x[n]` | `X(e**(i*w)) = sum_(n=-inf..inf) x[n] * e**(-i*w*n)` |
| 576 | `11805225` | `Row` | `DTFT of delta[n - n0]` | `e**(-i*w*n0)` |
| 577 | `3f92d577` | `Row` | `DTFT of a**n * u[n] (\|a\| < 1)` | `1 / (1 - a*e**(-i*w))` |
| 578 | `66574633` | `Row` | `DTFT of rect_N[n] (0 <= n < N)` | `e**(-i*w*(N-1)/2) * sin(w*N/2) / sin(w/2)` |
| 579 | `41b03e08` | `Row` | `Z-Transform on unit circle z = e**(i*w)` | `X(z)\|_(z=e**(i*w)) = DTFT{x[n]}(w)` |
| 580 | `1d8587ff` | `Row` | `Walsh-Hadamard Transform on F_2**n` | `f_hat(u) = sum_(x in F_2**n) f(x) * (-1)**(u . x)` |
| 581 | `eee78595` | `Row` | `Stationary process X_t (Cramer spectral rep.)` | `X_t = integral(-inf..inf) e**(i*w*t) dZ(w), E[\|dZ(w)\|**2] = dF_X(w)` |
| 582 | `0684adc2` | `Row` | `Levy process characteristic exponent` | `E[e**(i*w*X_t)] = e**(t * psi(w)) (Levy-Khintchine formula)` |
| 583 | `420fe593` | `Row` | `Fractional Brownian Motion H in (0,1)` | `spectral density S(w) ~ \|w\|**(-(2*H + 1))` |


### Part P06 — CONVENTIONS, THEOREMS AND PROPERTIES (EXTENDED)  (leaves 584..1512)


#### P06.C01 Core Rules  (leaves 584..693, 110 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 584 | `75638047` | `Rule` | `Convention A (angular, non-unitary, this file's default)` | `F_A(w) = integral(-inf..inf) f(t)*e**(-i*w*t) dt; inverse f(t) = (1/(2*pi)) * integral F_A(w)*e**(i*w*t) dw` |
| 585 | `38671fe2` | `Rule` | `Convention B (ordinary frequency xi, unitary, no 2*pi in the inverse)` | `F_B(xi) = integral f(t)*e**(-2*pi*i*xi*t) dt; inverse f(t) = integral F_B(xi)*e**(2*pi*i*xi*t) dxi; F_B(xi) = F_A(2*pi*xi)` |
| 586 | `af699b36` | `Rule` | `Convention C (unitary angular)` | `F_C(w) = (1/sqrt(2*pi)) * integral f(t)*e**(-i*w*t) dt; inverse f(t) = (1/sqrt(2*pi)) * integral F_C(w)*e**(i*w*t) dw; F_C(w) = F_A(w)/sqrt(2*pi)` |
| 587 | `a9805218` | `Rule` | `Convention D (physics, plus sign in forward kernel)` | `F_D(w) = integral f(t)*e**(+i*w*t) dt; F_D(w) = F_A(-w); time-reversal of every sign-dependent entry (i*w <-> -i*w, e**(-i*w*t0) <-> e**(+i*w*t0))` |
| 588 | `51459245` | `Rule` | `Convention E (general a, b)` | `F(w) = sqrt(\|b\|/(2*pi)**(1-a)) * integral f(t)*e**(i*b*w*t) dt (Mathematica FourierParameters {a,b}); inverse uses sqrt(\|b\|/(2*pi)**(1+a)) and e**(-i*b*w*t)` |
| 589 | `cecc3765` | `Rule` | `Conversion A to B` | `F_B(xi) = F_A(2*pi*xi); to recover A from a B table replace xi by w/(2*pi)` |
| 590 | `cdcc35d2` | `Rule` | `Conversion A to C` | `divide every A-entry by sqrt(2*pi); convolution theorem becomes F_C{f*g} = sqrt(2*pi)*F_C{f}*F_C{g}, product theorem F_C{f*g} = (1/sqrt(2*pi))*(F_C{f} conv F_C{g})` |
| 591 | `ee3627e6` | `Rule` | `Conversion A to D (sign flip)` | `F_D(w) = F_A(-w); a pair f(t) <-> F(w) in A reads f(t) <-> F(-w) in D; real-even and real-odd symmetries unchanged for even signals, odd transforms change sign` |
| 592 | `ea07cc81` | `Rule` | `Conversion table for the delta function` | `A: F{1} = 2*pi*delta(w); B: F{1} = delta(xi); C: F{1} = sqrt(2*pi)*delta(w)` |
| 593 | `d1c2b442` | `Rule` | `Conversion table for the Gaussian` | `A: e**(-t**2/2) <-> sqrt(2*pi)*e**(-w**2/2); B: e**(-pi*t**2) <-> e**(-pi*xi**2); C: e**(-t**2/2) <-> e**(-w**2/2) (self-dual in B and C only)` |
| 594 | `4df7465b` | `Rule` | `Conversion table for differentiation` | `A: f' <-> i*w*F; B: f' <-> 2*pi*i*xi*F_B; C: f' <-> i*w*F_C` |
| 595 | `2119076c` | `Rule` | `Conversion table for convolution` | `A: f*g <-> F*G; B: f*g <-> F_B*G_B; C: f*g <-> sqrt(2*pi)*F_C*G_C` |
| 596 | `372c7c54` | `Rule` | `Conversion table for Parseval` | `A: integral \|f\|**2 dt = (1/(2*pi)) integral \|F\|**2 dw; B and C: integral \|f\|**2 = integral \|F\|**2 (unitary)` |
| 597 | `64a805e4` | `Rule` | `Conversion table for duality` | `A: F{F(t)} = 2*pi*f(-w); B: F{F_B(t)} = f(-xi); C: F{F_C(t)} = f(-w)` |
| 598 | `0e466fb5` | `Rule` | `Conversion table for the Dirac comb` | `A: III_T <-> (2*pi/T)*III_(2*pi/T)(w); B: III_T <-> (1/T)*III_(1/T)(xi); C: III_T <-> (sqrt(2*pi)/T)*III_(2*pi/T)(w)` |
| 599 | `7c5f2f23` | `Rule` | `Fourier operator powers (convention B or C)` | `F**2 f(t) = f(-t), F**4 = identity, spectrum {1, -i, -1, i}, eigenfunctions are the Hermite functions with eigenvalue (-i)**n` |
| 600 | `30458bc6` | `Rule` | `Fourier operator eigenvalues in convention A` | `A/sqrt(2*pi) has eigenvalues (-i)**n with eigenfunctions h_n(t) = H_n(t)*e**(-t**2/2) (physicists' Hermite H_n)` |
| 601 | `b82e1f96` | `Rule` | `Existence (classical): f in L**1(R)` | `F is bounded, \|F(w)\| <= \|\|f\|\|_1, F is uniformly continuous on R` |
| 602 | `ef41aa27` | `Rule` | `Riemann-Lebesgue lemma: f in L**1(R)` | `F(w) -> 0 as \|w\| -> inf (C_0 range; the map L**1 -> C_0 is injective, not surjective)` |
| 603 | `b7ef7c02` | `Rule` | `Uniqueness theorem: f, g in L**1 with F_f = F_g everywhere` | `f = g almost everywhere` |
| 604 | `80454df5` | `Rule` | `Inversion theorem (L**1): f in L**1 and F in L**1` | `f(t) = (1/(2*pi)) integral F(w)*e**(i*w*t) dw at every point of continuity (a.e. in general)` |
| 605 | `866dc198` | `Rule` | `Pointwise inversion at jumps: f in L**1 piecewise smooth` | `(1/(2*pi)) * PV integral F e**(i*w*t) dw = (f(t+) + f(t-))/2` |
| 606 | `01a809f5` | `Rule` | `Plancherel theorem` | `F extends from L**1 intersect L**2 to a bijective isometry of L**2(R) (unitary after 1/sqrt(2*pi)); \|\|F\|\|_2**2 = 2*pi*\|\|f\|\|_2**2 in convention A` |
| 607 | `f0464055` | `Rule` | `Parseval identity (inner product form)` | `integral f(t)*conj(g(t)) dt = (1/(2*pi)) * integral F(w)*conj(G(w)) dw` |
| 608 | `5e3c3f10` | `Rule` | `Parseval product identity` | `integral f(t)*g(t) dt = (1/(2*pi)) * integral F(w)*G(-w) dw; also integral f*G dt = integral F*g dw (multiplication formula)` |
| 609 | `ca9eec4e` | `Rule` | `Hausdorff-Young inequality: 1 <= p <= 2, 1/p + 1/q = 1` | `\|\|F{f}\|\|_q <= \|\|f\|\|_p in convention B (norm 1); no such bound for p > 2` |
| 610 | `df24b1bc` | `Rule` | `Babenko-Beckner (sharp Hausdorff-Young): 1 < p <= 2, 1/p + 1/q = 1` | `\|\|F_B{f}\|\|_q <= A_p**n * \|\|f\|\|_p in R**n with A_p = sqrt(p**(1/p)/q**(1/q)) < 1 (convention B), equality for Gaussians; A_1 = A_2 = 1` |
| 611 | `af3ece63` | `Rule` | `Young inequality for convolution` | `\|\|f*g\|\|_r <= \|\|f\|\|_p \|\|g\|\|_q for 1/p + 1/q = 1 + 1/r, 1 <= p,q,r <= inf (sharp constant by Beckner-Brascamp-Lieb: Gaussian extremizers)` |
| 612 | `174d58d0` | `Rule` | `Paley-Wiener (L**2 form)` | `f in L**2(R) has F supported in [-W, W] iff f extends to an entire function of exponential type <= W with f restricted to R in L**2` |
| 613 | `e895cd64` | `Rule` | `Paley-Wiener (Schwartz form)` | `F in C_c-infinity supported in [-W, W] iff f entire with \|f(z)\| <= C_N*(1+\|z\|)**(-N)*e**(W*\|Im z\|) for every N` |
| 614 | `d286c11c` | `Rule` | `Paley-Wiener-Schwartz theorem` | `a distribution u has compact support (in convex hull ball radius W) iff F{u} is entire with polynomial growth times e**(W*\|Im z\|)` |
| 615 | `3e06a8ad` | `Rule` | `Paley-Wiener (Hardy-space form)` | `f in L**2(R) vanishes for t < 0 iff F(w) is the boundary value of a function in H**2 of the lower half-plane Im w < 0 (convention A, kernel e**(-i*w*t))` |
| 616 | `e59523c3` | `Rule` | `Paley-Wiener criterion for causal factorization: \|F\| in L**2 with integral \|log\|F(w)\|\|/(1 + w**2) dw < inf` | `exists a causal (minimum-phase) F_+ with \|F_+\| = \|F\| a.e.` |
| 617 | `3f6f7f60` | `Rule` | `Bochner theorem (positive-definite functions)` | `continuous phi on R**n is positive-definite iff phi(x) = integral e**(i*k.x) dmu(k) for a finite non-negative Borel measure mu` |
| 618 | `70c29189` | `Rule` | `Bochner-Schwartz theorem` | `a tempered distribution is positive-definite iff its Fourier transform is a non-negative tempered measure` |
| 619 | `08222435` | `Rule` | `Bochner theorem for characteristic functions` | `phi is the characteristic function of a probability law iff phi continuous, phi(0) = 1, positive-definite (Levy continuity theorem for convergence)` |
| 620 | `7e72f4e0` | `Rule` | `Levy continuity theorem: X_n` | `X in distribution iff phi_n(w) -> phi(w) pointwise with phi continuous at w = 0` |
| 621 | `a36f12bd` | `Rule` | `Polya criterion: phi even, phi(0) = 1, convex and decreasing on (0, inf), phi(w)` | `0 as w -> inf, implies phi is a characteristic function (mixture of triangular laws)` |
| 622 | `9ec60870` | `Rule` | `Wiener-Khinchin theorem` | `for wide-sense stationary X with continuous autocovariance R(tau), S(w) = integral R(tau)*e**(-i*w*tau) dtau >= 0 exists as a spectral measure (Bochner) and R(tau) = (1/(2*pi)) integral S(w) e**(i*w*tau) dw` |
| 623 | `a976a5ce` | `Rule` | `Wiener Tauberian theorem` | `if F{f}(w) != 0 for all w (f in L**1) then translates of f span a dense subspace of L**1; equivalent form for convolution operators` |
| 624 | `4bb20cdc` | `Rule` | `Wiener lemma (absolutely convergent Fourier series)` | `if f has absolutely convergent Fourier series and f != 0 on the circle then 1/f has absolutely convergent Fourier series` |
| 625 | `8106577c` | `Rule` | `Wiener-Levy theorem: F analytic on a neighborhood of the range of an absolutely convergent Fourier series f` | `F(f) has absolutely convergent Fourier series` |
| 626 | `3a7f9ef7` | `Rule` | `Wiener algebra` | `A(T) = {f : sum \|c_n\| < inf} is a Banach algebra under pointwise product with norm sum \|c_n\| (Fourier image of l**1 convolution algebra)` |
| 627 | `c06db8df` | `Rule` | `Gelfand transform of L**1(R)` | `the maximal ideal space of the convolution algebra L**1(R) is R (characters e**(-i*w*t)), and the Gelfand transform is the Fourier transform` |
| 628 | `40a54cf4` | `Rule` | `Linearity (extended)` | `F{sum a_k*f_k} = sum a_k*F_k for finite sums; extends to absolutely convergent series sum \|a_k\|*\|\|f_k\|\|_1 < inf and to L**2 limits` |
| 629 | `c30bdf08` | `Rule` | `Scaling/dilation (nD)` | `F{f(A*x)}(k) = F(A**(-T)*k)/\|det A\|; for A = a*I in R**n: F(k/a)/\|a\|**n` |
| 630 | `c7f3a96a` | `Rule` | `Shift in frequency (modulation) in nD` | `F{e**(i*k0.x)*f(x)}(k) = F(k - k0)` |
| 631 | `ae836714` | `Rule` | `Shift in time in nD` | `F{f(x - x0)}(k) = e**(-i*k.x0)*F(k)` |
| 632 | `0ed11ab8` | `Rule` | `Reflection / parity` | `F{f(-x)} = F(-k); radial functions have radial transforms (parity invariant)` |
| 633 | `ab049234` | `Rule` | `Conjugation` | `F{conj(f)}(w) = conj(F(-w)); so f real iff F(-w) = conj(F(w)) (Hermitian symmetry)` |
| 634 | `07d7657c` | `Rule` | `Differentiation theorem (distributional)` | `F{u'} = i*w*F{u} holds for every tempered distribution u; F{u**(n)} = (i*w)**n*F{u}` |
| 635 | `2e7796b2` | `Rule` | `Differentiation theorem (classical): f in C**n with f, f', ..., f**(n) in L**1` | `F{f**(n)} = (i*w)**n*F and \|F(w)\| <= C/(1+\|w\|)**n (decay rate from smoothness)` |
| 636 | `8e4effe9` | `Rule` | `Smoothness-decay duality: f in L**1 with t**n f in L**1` | `F in C**n (and F**(k) = F{(-i*t)**k f}); f in C**n with f**(k) in L**1 -> \|F(w)\| = o(\|w\|**(-n))` |
| 637 | `5d3074bb` | `Rule` | `Integration theorem` | `F{integral(-inf..t) f} = F(w)/(i*w) + pi*F(0)*delta(w); if F(0) = 0 (zero mean) and f in L**1 the antiderivative F(w)/(i*w) is classical` |
| 638 | `b51cbb6b` | `Rule` | `Repeated integration` | `for I**n f = f * (t_+**(n-1)/(n-1)!) one has F{I**n f}(w) = F(w) * (i*w + 0)**(-n) (boundary value from Im w < 0, delta terms at w = 0)` |
| 639 | `374e536c` | `Rule` | `Convolution theorem (L**1): f, g in L**1` | `f*g in L**1 and F{f*g} = F*G pointwise; also valid when f in L**1, g in L**2` |
| 640 | `2ceac840` | `Rule` | `Convolution theorem (distributions): u in S', phi in S` | `F{u*phi} = F{u}*F{phi}; for u in E' (compact support) and v in S': F{u*v} = F{u}*F{v}` |
| 641 | `18ae06fc` | `Rule` | `Product theorem` | `F{f*g} = (1/(2*pi))*(F conv G) for f, g in L**2 (both in L**2, product in L**1)` |
| 642 | `4e13603e` | `Rule` | `Cross-correlation theorem` | `F{f star g}(w) = conj(F(w))*G(w) with (f star g)(t) = integral conj(f(tau))*g(t + tau) dtau` |
| 643 | `b2f8b36a` | `Rule` | `Autocorrelation theorem` | `F{f star f}(w) = \|F(w)\|**2 >= 0; positive-definiteness of autocorrelations` |
| 644 | `07e40fab` | `Rule` | `Convolution identities` | `f*delta = f; f*delta' = f'; f*delta(. - a) = f(. - a); (f*g)' = f'*g = f*g'; supp(f*g) subset supp f + supp g` |
| 645 | `87612a78` | `Rule` | `Convolution algebra: L**1(R) is a commutative Banach algebra without unit; approximate identities phi_eps(t) = phi(t/eps)/eps with integral phi = 1 satisfy phi_eps*f` | `f in L**p (p < inf)` |
| 646 | `4d38918d` | `Rule` | `Duality (full)` | `F{F{f}}(t) = 2*pi*f(-t); any pair f <-> F gives F(t) <-> 2*pi*f(-w); for even f: F(t) <-> 2*pi*f(w)` |
| 647 | `574652b2` | `Rule` | `Symmetry table (f real)` | `F(-w) = conj(F(w)); Re F even, Im F odd, \|F\| even, arg F odd` |
| 648 | `d70acdc7` | `Rule` | `Symmetry table (f real and even)` | `F real and even` |
| 649 | `7bd2a084` | `Rule` | `Symmetry table (f real and odd)` | `F purely imaginary and odd` |
| 650 | `6303f672` | `Rule` | `Symmetry table (f purely imaginary)` | `F(-w) = -conj(F(w)); Re F odd, Im F even` |
| 651 | `c20df3d8` | `Rule` | `Symmetry table (f imaginary and even)` | `F purely imaginary and even` |
| 652 | `878b0b65` | `Rule` | `Symmetry table (f imaginary and odd)` | `F real and odd` |
| 653 | `19cb7da4` | `Rule` | `Symmetry table (f even complex)` | `F even; (f odd complex): F odd` |
| 654 | `0fce4b10` | `Rule` | `Symmetry table (f Hermitian` | `f(-t) = conj(f(t))): F real` |
| 655 | `6871c3e3` | `Rule` | `Symmetry table (f anti-Hermitian` | `f(-t) = -conj(f(t))): F purely imaginary` |
| 656 | `47982fbe` | `Rule` | `Decomposition: f = f_e + f_o with f_e = (f(t) + f(-t))/2, f_o = (f(t) - f(-t))/2` | `F = 2*integral(0..inf) f_e cos(w*t) dt - 2*i*integral(0..inf) f_o sin(w*t) dt` |
| 657 | `bf6ed90c` | `Rule` | `Real-signal reconstruction` | `f(t) = (1/pi) * integral(0..inf) [A(w)*cos(w*t) - B(w)*sin(w*t)] dw with F = A + i*B (A = Re F, B = Im F)` |
| 658 | `df7f4992` | `Rule` | `Moment theorem (angular, convention A)` | `integral t**n f(t) dt = i**n * F**(n)(0); in convention B: integral t**n f(t) dt = (i/(2*pi))**n * F_B**(n)(0)` |
| 659 | `591aefdb` | `Rule` | `Moment theorem (area)` | `integral f(t) dt = F(0); first moment: integral t f(t) dt = i*F'(0); centroid t_bar = i*F'(0)/F(0)` |
| 660 | `e4c956aa` | `Rule` | `Moment expansion` | `for f with finite moments, F(w) = sum_(n) (-i*w)**n*m_n/n! (Taylor series of the moment-generating form) when the series converges` |
| 661 | `1b6ed588` | `Rule` | `Frequency-domain moments (dual)` | `integral w**n F(w) dw = 2*pi * (-i)**n * f**(n)(0) (convention A); integral F(w) dw = 2*pi*f(0)` |
| 662 | `309b0fcf` | `Rule` | `Energy theorem (Rayleigh)` | `E = integral \|f\|**2 dt = (1/(2*pi)) integral \|F\|**2 dw; Gaussian pulses give equality of time and frequency spread product` |
| 663 | `3241c02c` | `Rule` | `Duration and bandwidth definitions (RMS)` | `Delta_t**2 = integral (t - t_bar)**2 \|f\|**2 dt / E; Delta_w**2 = integral (w - w_bar)**2 \|F\|**2 dw / (2*pi*E)` |
| 664 | `99e766ff` | `Rule` | `Heisenberg-Pauli-Weyl uncertainty principle` | `Delta_t * Delta_w >= 1/2 (convention A, RMS widths of \|f\|**2 and \|F\|**2/(2*pi)); equality iff f(t) = c*e**(i*w0*t)*e**(-a*(t - t0)**2) with real a > 0 (modulated Gaussian, no chirp)` |
| 665 | `fa1b4545` | `Rule` | `Heisenberg uncertainty in convention B` | `sigma_t * sigma_xi >= 1/(4*pi) with equality iff f Gaussian` |
| 666 | `7939cd59` | `Rule` | `Heisenberg inequality (integral form, convention C)` | `\|\|t*f\|\|_2 * \|\|w*F_C\|\|_2 >= (1/2)*\|\|f\|\|_2**2 for f in the domain` |
| 667 | `52065ebf` | `Rule` | `Robertson-Schrodinger uncertainty (quantum form): sigma_A*sigma_B >= (1/2)*\|<[A,B]>\| with A = t, B = -i d/dt, [A,B] = i` | `sigma_t*sigma_w >= 1/2` |
| 668 | `ae762c74` | `Rule` | `Hirschman entropic uncertainty: \|\|f\|\|_2 = 1, convention B` | `h(\|f\|**2) + h(\|F_B\|**2) >= log(e/2) per dimension (Shannon differential entropies, nats), sharper than Heisenberg` |
| 669 | `2b4d99e6` | `Rule` | `Beckner entropic uncertainty (sharp)` | `obtained by differentiating the Babenko-Beckner inequality at p = 2; equality iff f is a Gaussian (centered at any point, any modulation)` |
| 670 | `f31086e8` | `Rule` | `Bialynicki-Birula-Mycielski inequality` | `S_x + S_p >= n*(1 + ln(pi)) (hbar = 1, convention C unitary, entropies in nats) equivalent to Hirschman-Beckner` |
| 671 | `b54a9ae6` | `Rule` | `Donoho-Stark uncertainty principle` | `if f in L**2 is eps_T-concentrated on T and F is eps_W-concentrated on W then \|T\|*\|W\| >= 2*pi*(1 - eps_T - eps_W)**2 (convention A, measure of sets)` |
| 672 | `0a52b939` | `Rule` | `Donoho-Stark (support form): f != 0 in L**2` | `\|supp f\| * \|supp F\| >= 2*pi (angular) or >= 1 in convention B (support sizes, no zero-measure exceptions)` |
| 673 | `a4a9c948` | `Rule` | `Discrete (Donoho-Stark) uncertainty on Z/N: x != 0` | `\|supp x\| * \|supp X\| >= N for the DFT` |
| 674 | `712d9702` | `Rule` | `Tao uncertainty principle (prime N): x != 0 in C**N, N prime` | `\|supp x\| + \|supp X\| >= N + 1` |
| 675 | `395ef902` | `Rule` | `Elad-Bruckstein mutual coherence form: x = Phi*a = Psi*b two representations` | `\|a\|_0 + \|b\|_0 >= 2/mu with mu the mutual coherence of the pair of bases (Fourier and spikes: mu = 1/sqrt(N))` |
| 676 | `21558f7b` | `Rule` | `Hardy uncertainty principle` | `if \|f(t)\| <= C*e**(-pi*a*t**2) and \|F_B(xi)\| <= C*e**(-pi*b*xi**2) with a*b > 1 then f = 0; a*b = 1 gives f = c*e**(-pi*a*t**2); a*b < 1 gives infinitely many solutions` |
| 677 | `73ea3fcb` | `Rule` | `Beurling uncertainty principle` | `integral integral \|f(x)\|*\|F_B(y)\|*e**(2*pi*\|x*y\|) dx dy < inf implies f = 0` |
| 678 | `2a0e41cd` | `Rule` | `Benedicks theorem: f in L**1 with supp f and supp F both of finite measure` | `f = 0 (a function and its transform cannot both have support of finite measure)` |
| 679 | `989d0595` | `Rule` | `Amrein-Berthier theorem` | `for sets S, Sigma of finite measure \|\|f\|\|_2**2 <= C(\|S\|*\|Sigma\|)*(\|\|f\|\|_(L**2(R minus S))**2 + \|\|F\|\|_(L**2(R minus Sigma))**2)` |
| 680 | `55d62fcc` | `Rule` | `Logvinenko-Sereda / Nazarov` | `for f with spectrum in an interval of length W and a relatively dense set E: integral_E \|f\|**2 >= c(W,E) integral \|f\|**2 (spectral support gives lower bound on any thick set)` |
| 681 | `5103fc2f` | `Rule` | `Landau-Pollak-Slepian` | `the operator of time limiting to [-T, T] and band-limiting to [-W, W] has about 2*W*T/pi significant eigenvalues (angular W); prolate spheroidal wave functions are its eigenfunctions` |
| 682 | `a241e9fd` | `Rule` | `Slepian-Pollak concentration: with c = W*T the largest eigenvalue lambda_0(c)` | `1 super-exponentially; number of eigenvalues > 1/2 is floor(2*c/pi) + O(log c)` |
| 683 | `13c6a448` | `Rule` | `Fourier restriction (Tomas-Stein): for 1 <= p <= 2(n+1)/(n+3) the restriction of F{f} to the unit sphere S**(n-1) is bounded L**p(R**n)` | `L**2(S**(n-1))` |
| 684 | `3d459e4a` | `Rule` | `Stein-Tomas extension: f in L**2(S**(n-1))` | `(f dsigma)^ in L**q(R**n) for q >= 2(n+1)/(n-1)` |
| 685 | `416a236f` | `Rule` | `Fourier multiplier theorem (Mikhlin)` | `if m satisfies \|d**a m(xi)\| <= C_a \|xi\|**(-\|a\|) for \|a\| <= floor(n/2) + 1 then T_m f = F**(-1)(m F f) is bounded on L**p(R**n) for 1 < p < inf` |
| 686 | `92792e3c` | `Rule` | `Hormander-Mikhlin multiplier condition` | `m in C**k with k > n/2 and sup_R R**(2*\|a\|-n) integral_(R<\|xi\|<2R) \|d**a m\|**2 dxi < inf is sufficient for L**p boundedness` |
| 687 | `0ce91257` | `Rule` | `Marcinkiewicz multiplier theorem (R**1): m of bounded variation on dyadic intervals and bounded` | `T_m bounded on L**p(R) for 1 < p < inf` |
| 688 | `879cc0b6` | `Rule` | `Sobolev embedding via Fourier: s > n/2` | `H**s(R**n) subset C_0(R**n) because integral \|F\| dk <= C*\|\|f\|\|_(H**s) (Cauchy-Schwarz with (1+\|k\|**2)**(-s) integrable)` |
| 689 | `9dcaf6fc` | `Rule` | `Sobolev trace theorem (Fourier proof): u in H**s(R**n), s > 1/2` | `restriction to hyperplane in H**(s-1/2)(R**(n-1))` |
| 690 | `74ffd0a6` | `Rule` | `Bernstein inequality` | `if supp F subset [-W, W] then \|\|f'\|\|_p <= W*\|\|f\|\|_p for 1 <= p <= inf, with equality for f = e**(i*W*t) in the sup-norm sense` |
| 691 | `f7692c88` | `Rule` | `Nikolskii inequality: supp F subset [-W, W]` | `\|\|f\|\|_q <= C*(W)**(1/p - 1/q)*\|\|f\|\|_p for 1 <= p <= q <= inf` |
| 692 | `9f85801f` | `Rule` | `Plancherel-Polya inequality: f entire of exponential type W bounded in L**p(R)` | `sum_n \|f(x_n)\|**p <= C*\|\|f\|\|_p**p for a W-separated sequence` |
| 693 | `e490a41f` | `Rule` | `Hilbert transform of band-limited signals` | `H[f] has the same spectral support as f and \|\|H[f]\|\|_2 = \|\|f\|\|_2; H**2 = -I on L**2(R)` |


#### P06.C02 Corrected and extended one-dimensional pairs, algebraic and exponential families (convention A)  (leaves 694..729, 36 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **Corrected Cauchy-type pairs (analytic half-plane forms)** | |
| 694 | `1eae2cbb` | `Row` | `1 / (a + i*t) (a > 0), correct version of the pair listed in the main table` | `2*pi * e**(a*w) * H(-w) (supported on w < 0)` |
| 695 | `5e8c5b85` | `Row` | `1 / (a - i*t) (a > 0), correct version of the pair listed in the main table` | `2*pi * e**(-a*w) * H(w) (supported on w > 0)` |
| 696 | `7785ba69` | `Row` | `1 / (a - i*t)**n (a > 0, n >= 1)` | `2*pi * w**(n-1) * e**(-a*w) * H(w) / (n-1)!` |
| 697 | `e9497307` | `Row` | `1 / (a + i*t)**n (a > 0, n >= 1)` | `2*pi * (-w)**(n-1) * e**(a*w) * H(-w) / (n-1)!` |
| 698 | `ae2b2a62` | `Row` | `1 / (t + i*0) (boundary value from Im t > 0)` | `-2*pi*i * H(w)` |
| 699 | `80e9ee86` | `Row` | `1 / (t - i*0) (boundary value from Im t < 0)` | `2*pi*i * H(-w)` |
| 700 | `ae4768c3` | `Row` | `1 / (t + i*a)**n (a > 0, n >= 1)` | `(-i)**n * 2*pi * w**(n-1) * e**(-a*w) * H(w) / (n-1)!` |
| 701 | `21239b31` | `Row` | `1 / (t - i*a)**n (a > 0, n >= 1)` | `i**n * 2*pi * (-w)**(n-1) * e**(a*w) * H(-w) / (n-1)!` |
| | | | **Two-sided exponentials and Lorentzians** | |
| 702 | `2cf1ac73` | `Row` | `\|t\| * e**(-a*\|t\|) (a > 0)` | `2*(a**2 - w**2) / (a**2 + w**2)**2` |
| 703 | `1fa0b203` | `Row` | `t**2 * e**(-a*\|t\|) (a > 0)` | `4*a*(a**2 - 3*w**2) / (a**2 + w**2)**3` |
| 704 | `313170b6` | `Row` | `t**n * e**(-a*\|t\|) (a > 0, n integer >= 0)` | `n! * ((a + i*w)**(-(n+1)) + (-1)**n * (a - i*w)**(-(n+1)))` |
| 705 | `1d65b0bb` | `Row` | `sign(t) * e**(-a*\|t\|) (a > 0)` | `-2*i*w / (a**2 + w**2)` |
| 706 | `e12d5f0e` | `Row` | `e**(-a*\|t\|) * cos(w0*t) (a > 0)` | `a / (a**2 + (w - w0)**2) + a / (a**2 + (w + w0)**2)` |
| 707 | `b0f54fd9` | `Row` | `e**(-a*\|t\|) * sin(w0*t) (a > 0)` | `-i*a * (1/(a**2 + (w - w0)**2) - 1/(a**2 + (w + w0)**2))` |
| 708 | `33f0ea05` | `Row` | `e**(-a*\|t\|) * e**(i*w0*t) (a > 0)` | `2*a / (a**2 + (w - w0)**2)` |
| 709 | `97d31af2` | `Row` | `e**(-a*t) * H(t) * H(T - t) (a complex, 0 < t < T window)` | `(1 - e**(-(a + i*w)*T)) / (a + i*w)` |
| 710 | `a56a307c` | `Row` | `(t**2 + a**2)**(-s) (a > 0, s > 0)` | `2*sqrt(pi)/Gamma(s) * (\|w\|/(2*a))**(s - 1/2) * K_(s-1/2)(a*\|w\|)` |
| 711 | `f71b12a7` | `Row` | `1 / (t**2 + a**2)**3 (a > 0)` | `pi * (3 + 3*a*\|w\| + a**2*w**2) * e**(-a*\|w\|) / (8*a**5)` |
| 712 | `a7804281` | `Row` | `1 / (t**2 + a**2)**(3/2) (a > 0)` | `2*\|w\| * K_1(a*\|w\|) / a` |
| 713 | `912ffa55` | `Row` | `t**2 / (t**2 + a**2)**2 (a > 0)` | `(pi/(2*a)) * (1 - a*\|w\|) * e**(-a*\|w\|)` |
| 714 | `f1165234` | `Row` | `1 / ((t - b)**2 + a**2) (a > 0, b real)` | `(pi/a) * e**(-i*b*w) * e**(-a*\|w\|)` |
| 715 | `e6daac4a` | `Row` | `1 / ((t**2 + a**2)*(t**2 + b**2)) (a, b > 0, a != b)` | `pi/(b**2 - a**2) * (e**(-a*\|w\|)/a - e**(-b*\|w\|)/b)` |
| 716 | `2c7c63e8` | `Row` | `1 / (t**4 + a**4) (a > 0)` | `pi * e**(-a*\|w\|/sqrt(2)) * (cos(a*w/sqrt(2)) + sin(a*\|w\|/sqrt(2))) / (sqrt(2)*a**3)` |
| 717 | `1b1b51d0` | `Row` | `P.V. 1 / (t**2 - a**2) (a > 0)` | `-(pi/a) * sin(a*\|w\|)` |
| 718 | `c48c0f76` | `Row` | `ln((t**2 + a**2)/(t**2 + b**2)) (a, b > 0)` | `-2*pi*(e**(-a*\|w\|) - e**(-b*\|w\|)) / \|w\| (w != 0)` |
| 719 | `5d76ab14` | `Row` | `t**(nu-1) * e**(-a*t) * H(t) (a > 0, Re nu > 0)` | `Gamma(nu) * (a + i*w)**(-nu) (principal branch)` |
| 720 | `1b19cafc` | `Row` | `\|t\|**(nu-1) * e**(-a*\|t\|) (a > 0, nu > 0)` | `2*Gamma(nu) * (a**2 + w**2)**(-nu/2) * cos(nu*atan(w/a))` |
| 721 | `42b4b721` | `Row` | `E_1(a*\|t\|) (exponential integral, a > 0)` | `(2/w) * atan(w/a)` |
| 722 | `1c9da83a` | `Row` | `K_nu(a*\|t\|) (a > 0, \|nu\| < 1)` | `pi * cosh(nu*asinh(w/a)) / (cos(pi*nu/2) * sqrt(a**2 + w**2))` |
| 723 | `9742896c` | `Row` | `e**(a*t) / (1 + e**t) (0 < a < 1)` | `pi / sin(pi*(a - i*w))` |
| 724 | `f0f1b709` | `Row` | `1 / (cosh(t) + cos(alpha)) (\|alpha\| < pi)` | `2*pi * sinh(alpha*w) / (sin(alpha) * sinh(pi*w))` |
| 725 | `8e2f3fa1` | `Row` | `1 / (1 + cosh(t)) = 1/(2*cosh(t/2)**2)` | `2*pi*w / sinh(pi*w)` |
| 726 | `8fca8b8c` | `Row` | `t * sech(a*t) (a > 0)` | `-i*pi**2 * sech(pi*w/(2*a)) * tanh(pi*w/(2*a)) / (2*a**2)` |
| 727 | `c1135d65` | `Row` | `t / sinh(t)` | `(pi**2/2) * sech(pi*w/2)**2` |
| 728 | `49e19155` | `Row` | `sin(a*t) / sinh(b*t) (a real, b > 0)` | `(pi/b) * sinh(pi*a/b) / (cosh(pi*a/b) + cosh(pi*w/b))` |
| 729 | `e307d87f` | `Row` | `cos(a*t) / cosh(b*t) (a real, b > 0)` | `(2*pi/b) * cosh(pi*a/(2*b)) * cosh(pi*w/(2*b)) / (cosh(pi*a/b) + cosh(pi*w/b))` |


#### P06.C03 Gaussian family, chirps, Hermite and Mexican-hat pairs (convention A unless noted)  (leaves 730..746, 17 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 730 | `6f349579` | `Row` | `e**(-t**2/(2*sigma**2)) (sigma > 0)` | `sigma*sqrt(2*pi) * e**(-sigma**2*w**2/2)` |
| 731 | `89bc6d64` | `Row` | `e**(-t**2/(2*sigma**2)) / (sigma*sqrt(2*pi)) (normal pdf)` | `e**(-sigma**2*w**2/2) (self-reciprocal widths: sigma_t*sigma_w = 1)` |
| 732 | `73efc45b` | `Row` | `e**(-pi*t**2)` | `e**(-w**2/(4*pi)) (convention B: e**(-pi*xi**2), self-dual)` |
| 733 | `d5a3570c` | `Row` | `t**2 * e**(-a*t**2) (Re a > 0)` | `sqrt(pi/a) * (1/(2*a) - w**2/(4*a**2)) * e**(-w**2/(4*a))` |
| 734 | `fd9d715f` | `Row` | `e**(-a*t**2 + b*t) (Re a > 0, b complex)` | `sqrt(pi/a) * e**((b - i*w)**2/(4*a))` |
| 735 | `eea7c660` | `Row` | `e**(-(a - i*b)*t**2) (a > 0, b real)` | `sqrt(pi/(a - i*b)) * e**(-w**2/(4*(a - i*b))) (principal square root)` |
| 736 | `c61605c3` | `Row` | `e**(-(t - t0)**2/(2*sigma**2)) * e**(i*w0*t)` | `sigma*sqrt(2*pi) * e**(-i*(w - w0)*t0) * e**(-sigma**2*(w - w0)**2/2)` |
| 737 | `c9d28376` | `Row` | `e**(-i*a*t**2) (a > 0, chirp, opposite sign)` | `sqrt(pi/a) * e**(-i*pi/4) * e**(i*w**2/(4*a))` |
| 738 | `f07c785f` | `Row` | `e**(i*pi*t**2)` | `e**(i*pi/4) * e**(-i*w**2/(4*pi)) (Fresnel/Gauss-Fresnel self-reciprocity)` |
| 739 | `6d813592` | `Row` | `rect(t/T) * e**(i*alpha*t**2) (linear FM pulse, alpha > 0)` | `e**(-i*w**2/(4*alpha)) * (sqrt(pi)/(2*sqrt(alpha))) * e**(i*pi/4) * (erf(e**(-i*pi/4)*sqrt(alpha)*(T/2 - w/(2*alpha))) + erf(e**(-i*pi/4)*sqrt(alpha)*(T/2 + w/(2*alpha))))` |
| 740 | `1c0eb520` | `Row` | `Gaussian convolution N(mu1, s1**2) * N(mu2, s2**2) densities` | `N(mu1 + mu2, s1**2 + s2**2) density (product of Gaussian spectra)` |
| 741 | `8243526f` | `Row` | `H_n(t) * e**(-t**2) (physicists' Hermite)` | `sqrt(pi) * (-i*w)**n * e**(-w**2/4)` |
| 742 | `9f43db00` | `Row` | `d**n/dt**n e**(-t**2/2)` | `sqrt(2*pi) * (i*w)**n * e**(-w**2/2)` |
| 743 | `9a3eae5d` | `Row` | `(1 - t**2) * e**(-t**2/2) (Mexican hat, Ricker wavelet)` | `sqrt(2*pi) * w**2 * e**(-w**2/2)` |
| 744 | `fb3107ad` | `Row` | `e**(i*w0*t) * e**(-t**2/2) (Morlet wavelet, unnormalized)` | `sqrt(2*pi) * e**(-(w - w0)**2/2)` |
| 745 | `e2cca4b7` | `Row` | `He_n(t) * e**(-t**2/2) (probabilists' Hermite, equals (-1)**n d**n/dt**n e**(-t**2/2))` | `sqrt(2*pi) * (-i*w)**n * e**(-w**2/2) (not an eigenfunction of F for n >= 1)` |
| 746 | `7a5a7d6a` | `Row` | `d**n/dt**n e**(-a*t**2)` | `(i*w)**n * sqrt(pi/a) * e**(-w**2/(4*a))` |


#### P06.C04 Time-limited, polynomial-window and pulse pairs (convention A)  (leaves 747..765, 19 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 747 | `0498d264` | `Row` | `t * rect(t) (rect = 1 on \|t\| < 1/2)` | `i * (w*cos(w/2) - 2*sin(w/2)) / w**2` |
| 748 | `38361541` | `Row` | `cos(pi*t/T) * rect(t/T) (cosine pulse, \|t\| < T/2)` | `(2*T/pi) * cos(w*T/2) / (1 - (w*T/pi)**2)` |
| 749 | `154fbed6` | `Row` | `sin(pi*t/T) on 0 < t < T (half-sine pulse)` | `pi*T * (1 + e**(-i*w*T)) / (pi**2 - w**2*T**2)` |
| 750 | `719cc475` | `Row` | `cos(pi*t/T)**2 * rect(t/T) (Hann pulse, \|t\| < T/2)` | `T * sin(w*T/2) / (w*T) / (1 - (w*T/(2*pi))**2)` |
| 751 | `4739d61d` | `Row` | `(1 - t**2) on \|t\| < 1 (parabolic pulse)` | `4*(sin(w) - w*cos(w)) / w**3` |
| 752 | `b5c13466` | `Row` | `(3/4)*(1 - t**2) on \|t\| < 1 (Epanechnikov kernel)` | `3*(sin(w) - w*cos(w)) / w**3` |
| 753 | `7e34240a` | `Row` | `(1 - t**2)**(nu - 1/2) on \|t\| < 1 (nu > -1/2)` | `sqrt(pi) * Gamma(nu + 1/2) * (2/\|w\|)**nu * J_nu(\|w\|)` |
| 754 | `9da6891b` | `Row` | `sqrt(1 - t**2) on \|t\| < 1 (Wigner semicircle)` | `pi * J_1(w) / w` |
| 755 | `55f96836` | `Row` | `1 / sqrt(1 - t**2) on \|t\| < 1 (arcsine law)` | `pi * J_0(w)` |
| 756 | `27a98bab` | `Row` | `U_n(t) * sqrt(1 - t**2) on \|t\| < 1 (Chebyshev 2nd kind)` | `pi * (n + 1) * (-i)**n * J_(n+1)(w) / w` |
| 757 | `a6e98d10` | `Row` | `C_n^(lam)(t) * (1 - t**2)**(lam - 1/2) on \|t\| < 1 (Gegenbauer, lam > 0)` | `pi * 2**(1 - lam) * Gamma(n + 2*lam) / (n! * Gamma(lam)) * (-i)**n * J_(n+lam)(w) / w**lam` |
| 758 | `bcd474f4` | `Row` | `trapezoid = rect_(T1) * rect_(T2) / T2 (T1 > T2, plateau height 1)` | `4 * sin(w*T1/2) * sin(w*T2/2) / (w**2 * T2)` |
| 759 | `ab612e12` | `Row` | `e**(-a*t) on 0 < t < T, 0 elsewhere` | `(1 - e**(-(a + i*w)*T)) / (a + i*w)` |
| 760 | `e13fc6e5` | `Row` | `cardinal B-spline of order n, B_n = rect conv ... conv rect (n factors, unit width)` | `(sin(w/2) / (w/2))**n (support \|t\| < n/2)` |
| 761 | `91e505da` | `Row` | `rect(t/T) * (a0 + a1*cos(2*pi*t/T)) (generalized cosine window)` | `a0*R(w) + (a1/2)*(R(w - 2*pi/T) + R(w + 2*pi/T)), R(w) = T*sin(w*T/2)/(w*T/2)` |
| 762 | `d1026e6a` | `Row` | `t**n * rect(t) (n integer >= 0)` | `i**n * d**n/dw**n [2*sin(w/2)/w]` |
| 763 | `3acaf68e` | `Row` | `(1 - cos(a*t)) / t**2 (a > 0)` | `pi * max(a - \|w\|, 0)` |
| 764 | `3b3d5ab4` | `Row` | `(1 - cos(a*t)) / t (a > 0, P.V.)` | `-i*pi * sign(w) * rect(w/(2*a))` |
| 765 | `090edfc4` | `Row` | `delta(t - T) + delta(t + T) - 2*delta(t) (second difference)` | `2*(cos(w*T) - 1) = -4*sin(w*T/2)**2` |


#### P06.C05 Trigonometric, modulated and oscillatory pairs (convention A)  (leaves 766..785, 20 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 766 | `804ab9fe` | `Row` | `cos(w0*t)**2` | `pi*delta(w) + (pi/2) * (delta(w - 2*w0) + delta(w + 2*w0))` |
| 767 | `af865a6d` | `Row` | `sin(w0*t)**2` | `pi*delta(w) - (pi/2) * (delta(w - 2*w0) + delta(w + 2*w0))` |
| 768 | `814abb91` | `Row` | `cos(w0*t)**3` | `(3*pi/4) * (delta(w - w0) + delta(w + w0)) + (pi/4) * (delta(w - 3*w0) + delta(w + 3*w0))` |
| 769 | `19249002` | `Row` | `cos(w1*t) * cos(w2*t)` | `(pi/2) * (delta(w - w1 - w2) + delta(w + w1 + w2) + delta(w - w1 + w2) + delta(w + w1 - w2))` |
| 770 | `975ac829` | `Row` | `sin(w0*t + phi)` | `-i*pi * (e**(i*phi)*delta(w - w0) - e**(-i*phi)*delta(w + w0))` |
| 771 | `37eee640` | `Row` | `cos(w0*t + phi)` | `pi * (e**(i*phi)*delta(w - w0) + e**(-i*phi)*delta(w + w0))` |
| 772 | `2ea73780` | `Row` | `\|sin(w0*t)\| (full-wave rectified, period pi/w0)` | `4*delta(w) - 4 * sum_(k=1..inf) (delta(w - 2*k*w0) + delta(w + 2*k*w0)) / (4*k**2 - 1)` |
| 773 | `239516dd` | `Row` | `\|cos(w0*t)\| (full-wave rectified)` | `4*delta(w) + 4 * sum_(k=1..inf) (-1)**(k+1) * (delta(w - 2*k*w0) + delta(w + 2*k*w0)) / (4*k**2 - 1)` |
| 774 | `65cdf722` | `Row` | `rect(t/T) * cos(w0*t)` | `(T/2) * (sin((w - w0)*T/2)/((w - w0)*T/2) + sin((w + w0)*T/2)/((w + w0)*T/2))` |
| 775 | `926ba6dd` | `Row` | `cos(a*t) / (t**2 + b**2) (a real, b > 0)` | `(pi/(2*b)) * (e**(-b*\|w - a\|) + e**(-b*\|w + a\|))` |
| 776 | `20d9b341` | `Row` | `sin(a*t) / (t**2 + b**2) (b > 0)` | `-i*pi/(2*b) * (e**(-b*\|w - a\|) - e**(-b*\|w + a\|))` |
| 777 | `bc0fcbf3` | `Row` | `t * sin(a*t) / (t**2 + b**2) (b > 0)` | `-(pi/2) * (sign(w - a)*e**(-b*\|w - a\|) - sign(w + a)*e**(-b*\|w + a\|))` |
| 778 | `3b24d6ba` | `Row` | `sin(a*t) * cos(b*t) / t (a > 0)` | `(pi/2) * (rect((w - b)/(2*a)) + rect((w + b)/(2*a)))` |
| 779 | `c6282228` | `Row` | `sin(a*t) / (pi*t) (a > 0)` | `rect(w/(2*a)) (ideal low-pass impulse response)` |
| 780 | `7e90590e` | `Row` | `sum_(k=-N..N) e**(i*k*t) = sin((N + 1/2)*t) / sin(t/2) (Dirichlet kernel)` | `2*pi * sum_(k=-N..N) delta(w - k)` |
| 781 | `db094e1d` | `Row` | `sin(N*t/2)**2 / (N*sin(t/2)**2) (Fejer kernel, N >= 1)` | `2*pi * sum_(k=-(N-1)..N-1) (1 - \|k\|/N) * delta(w - k)` |
| 782 | `168c27ba` | `Row` | `(1 - r**2) / (1 - 2*r*cos(t) + r**2) (Poisson kernel, 0 <= r < 1)` | `2*pi * sum_(k=-inf..inf) r**\|k\| * delta(w - k)` |
| 783 | `c2156035` | `Row` | `cos(a*sin(t)) (a real)` | `2*pi * (J_0(a)*delta(w) + sum_(k=1..inf) J_(2*k)(a) * (delta(w - 2*k) + delta(w + 2*k))) (Jacobi-Anger)` |
| 784 | `51ead645` | `Row` | `e**(i*a*cos(t)) (a real)` | `2*pi * sum_(n=-inf..inf) i**n * J_n(a) * delta(w - n) (Jacobi-Anger plane-wave expansion)` |
| 785 | `b06b4242` | `Row` | `e**(i*(a*t + b*sin(w_m*t))) (frequency/phase modulation, b real)` | `2*pi * sum_(n=-inf..inf) J_n(b) * delta(w - a - n*w_m) (sideband n has amplitude J_n(b); Carson bandwidth ~ 2*(b + 1)*w_m)` |


#### P06.C06 Window functions with spectral constants (periodic windows, N = 64, bins = 1/N cycles per sample; values computed numerically, 3 dB bandwidth and ENBW in DFT bins, sidelobe = highest sidelobe relative to the main lobe)  (leaves 786..823, 38 leaves)

| ord | key | kind | expression | coherent gain, ENBW, 3 dB bandwidth, highest sidelobe, notes |
|---:|:---|:---|:---|:---|
| | | | **Standard cosine-sum windows** | |
| 786 | `6705da1e` | `Row` | `rectangular (boxcar): w = 1` | `CG = 1; ENBW = 1.000; 3 dB BW = 0.886; highest sidelobe = -13.3 dB; sidelobe decay 6 dB/octave; spectrum Dirichlet kernel sin(N*w/2)/sin(w/2)` |
| 787 | `06227db5` | `Row` | `Hann (Hanning): 0.5 - 0.5*cos(2*pi*n/N)` | `CG = 0.5; ENBW = 1.500; 3 dB BW = 1.440; highest sidelobe = -31.5 dB; decay 18 dB/octave` |
| 788 | `2f866ac4` | `Row` | `Hamming (0.54, 0.46): 0.54 - 0.46*cos(2*pi*n/N)` | `CG = 0.54; ENBW = 1.363; 3 dB BW = 1.302; highest sidelobe = -42.5 dB; decay 6 dB/octave (discontinuous at the ends)` |
| 789 | `114285d8` | `Row` | `Hamming a0 = 25/46 = 0.5435 (zero placed at the first sidelobe peak)` | `highest sidelobe = -41.5 dB (computed, N = 64); coefficient 0.53836/0.46164 (equiripple optimum) gives highest sidelobe = -42.9 dB; the rounded 0.54/0.46 gives -42.5 dB` |
| 790 | `8b6c40c1` | `Row` | `Blackman (0.42, 0.50, 0.08): 0.42 - 0.5*cos(2*pi*n/N) + 0.08*cos(4*pi*n/N)` | `CG = 0.42; ENBW = 1.727; 3 dB BW = 1.644; highest sidelobe = -58.1 dB; decay 18 dB/octave` |
| 791 | `40907b24` | `Row` | `exact Blackman (a0, a1, a2) = (7938, 9240, 1430)/18608` | `CG = 0.4266; ENBW = 1.694; 3 dB BW = 1.609; highest sidelobe = -67.3 dB; first two sidelobes cancelled` |
| 792 | `2ba7a351` | `Row` | `Blackman-Harris 4-term (0.35875, 0.48829, 0.14128, 0.01168)` | `CG = 0.3588; ENBW = 2.004; 3 dB BW = 1.899; highest sidelobe = -92.0 dB` |
| 793 | `0e34c763` | `Row` | `Nuttall 4-term (0.355768, 0.487396, 0.144232, 0.012604)` | `CG = 0.3558; ENBW = 2.021; 3 dB BW = 1.915; highest sidelobe = -93.3 dB; continuous first derivative` |
| 794 | `d99d9b08` | `Row` | `flat-top (5-term: 0.21557895, 0.41663158, 0.277263158, 0.083578947, 0.006947368)` | `CG = 0.2156; ENBW = 3.770; 3 dB BW = 3.724; highest sidelobe = -88.2 dB; amplitude error < 0.01 dB at all bin offsets (scalloping loss ~ 0); coefficient set normalized so that peak = 1` |
| 795 | `1de9e8f2` | `Row` | `general cosine-sum window sum_(k=0..K) (-1)**k * a_k * cos(2*pi*k*n/N)` | `spectrum sum of shifted Dirichlet kernels: W(w) = sum (-1)**k * (a_k/2) * (D(w - 2*pi*k/N) + D(w + 2*pi*k/N)); CG = a_0; ENBW = N * sum(w**2) / (sum w)**2 = (a_0**2 + (1/2)*sum_(k>=1) a_k**2) / a_0**2` |
| | | | **Triangular, parabolic and sine windows** | |
| 796 | `c82a7284` | `Row` | `Bartlett (triangular): 1 - \|2*n/N - 1\|` | `CG = 0.5; ENBW = 1.334; 3 dB BW = 1.276; highest sidelobe = -26.5 dB; decay 12 dB/octave; spectrum = square of Dirichlet-type kernel (autoconvolution of rectangle of length N/2)` |
| 797 | `a97b4773` | `Row` | `Welch (parabolic): 1 - ((n - N/2)/(N/2))**2` | `CG = 0.667; ENBW = 1.201; 3 dB BW = 1.155; highest sidelobe = -21.3 dB` |
| 798 | `49b55bf7` | `Row` | `sine (cosine) window: sin(pi*n/N)` | `CG = 0.637 (2/pi); ENBW = 1.234; 3 dB BW = 1.189; highest sidelobe = -23.0 dB; decay 12 dB/octave` |
| | | | **Parametric windows** | |
| 799 | `2db930dd` | `Row` | `Kaiser, beta = 6: I_0(beta*sqrt(1 - (2*n/N - 1)**2)) / I_0(beta)` | `CG = 0.500; ENBW = 1.467; 3 dB BW = 1.402; highest sidelobe = -43.7 dB` |
| 800 | `7c248bdd` | `Row` | `Kaiser, beta = 8` | `CG = 0.436; ENBW = 1.666; 3 dB BW = 1.585; highest sidelobe = -58.8 dB` |
| 801 | `c47193a6` | `Row` | `Kaiser, beta = 10` | `CG = 0.391; ENBW = 1.845; 3 dB BW = 1.752; highest sidelobe = -74.1 dB` |
| 802 | `6f8f87a1` | `Row` | `Kaiser continuous window w(t) = I_0(beta*sqrt(1 - (2*t/T)**2))/I_0(beta), \|t\| < T/2` | `W(w) = T * sinh(sqrt(beta**2 - (w*T/2)**2)) / (I_0(beta) * sqrt(beta**2 - (w*T/2)**2)); becomes sin(sqrt((w*T/2)**2 - beta**2)) / sqrt(...) form beyond the main lobe (\|w*T/2\| > beta)` |
| 803 | `0d56228d` | `Row` | `Kaiser design (stopband attenuation A dB)` | `beta = 0.1102*(A - 8.7) for A > 50; beta = 0.5842*(A - 21)**0.4 + 0.07886*(A - 21) for 21 <= A <= 50; beta = 0 for A < 21 (empirical Kaiser formulas); filter order M ~ (A - 7.95)/(2.285*Delta_omega) (omega normalized to radians per sample)` |
| 804 | `c77240d4` | `Row` | `Gaussian window exp(-(1/2)*((n - N/2)/(sigma*N/2))**2), sigma = 0.4` | `CG = 0.495; ENBW = 1.446; 3 dB BW = 1.373; highest sidelobe ~ -43 dB (limited by truncation)` |
| 805 | `6d98c697` | `Row` | `Gaussian window, sigma = 0.3` | `CG = 0.376; ENBW = 1.884; 3 dB BW = 1.772; highest sidelobe ~ -64 dB (limited by truncation)` |
| 806 | `f22c7961` | `Row` | `Gaussian window continuous: e**(-t**2/(2*s**2))` | `FT sqrt(2*pi)*s*e**(-s**2*w**2/2); the only window family attaining the Heisenberg bound sigma_t*sigma_w = 1/2 (minimum time-frequency area)` |
| 807 | `5699ea54` | `Row` | `Tukey (tapered cosine), alpha = 0.25` | `CG = 0.875; ENBW = 1.102; 3 dB BW = 1.007; highest sidelobe = -13.6 dB; alpha = 0 rectangular, alpha = 1 Hann` |
| 808 | `64882409` | `Row` | `Tukey, alpha = 0.5` | `CG = 0.750; ENBW = 1.222; 3 dB BW = 1.150; highest sidelobe = -15.1 dB` |
| 809 | `645b9cec` | `Row` | `Tukey definition (0 <= alpha <= 1)` | `w(x) = (1/2)*(1 + cos((2*pi/alpha)*(x - alpha/2))) for 0 <= x < alpha/2; 1 for alpha/2 <= x <= 1 - alpha/2; mirrored for x > 1 - alpha/2 (x = n/N)` |
| 810 | `ea868a58` | `Row` | `Dolph-Chebyshev, sidelobe level R = 60 dB` | `CG = 0.473; ENBW = 1.537; 3 dB BW = 1.463; all sidelobes exactly -60 dB (equiripple, minimum main-lobe width for the given sidelobe level)` |
| 811 | `b2f23739` | `Row` | `Dolph-Chebyshev, R = 80 dB` | `CG = 0.410; ENBW = 1.762; 3 dB BW = 1.672; all sidelobes exactly -80 dB` |
| 812 | `363699d5` | `Row` | `Dolph-Chebyshev definition (N points, R dB)` | `W[k] = T_(N-1)(x0*cos(pi*k/N)) / T_(N-1)(x0), x0 = cosh(arccosh(10**(R/20))/(N - 1)); w[n] = IDFT of W (real, symmetric); T_m is the Chebyshev polynomial of the first kind` |
| 813 | `a1b72c97` | `Row` | `Taylor window (nbar, SLL)` | `near-in sidelobes at the design level SLL, remaining sidelobes decaying; compromise between Dolph-Chebyshev and Hann for sampled apertures` |
| 814 | `8c22de91` | `Row` | `Lanczos window sinc(2*n/N - 1) (normalized sinc)` | `highest sidelobe = -26.4 dB (computed, N = 64); used as the sigma-factor in Fourier series (Lanczos sigma approximation: coefficients multiplied by sinc(k/m))` |
| 815 | `b4fc5f24` | `Row` | `Poisson (exponential) window exp(-\|n - N/2\|/(N/2) * D/8.69)` | `tau = (N/2)/(D/8.69) decay, D = target dB decay at the edge; spectrum is Lorentzian-like, sidelobe decay 6 dB/octave` |
| 816 | `2046f82d` | `Row` | `Hann-Poisson window = Hann * Poisson` | `sidelobes decay faster than either; used when the segment edge value must vanish smoothly` |
| 817 | `eeea6514` | `Row` | `raised-cosine (Hann) continuous window rect(t/T) * cos(pi*t/T)**2` | `W(w) = (T/2) * sin(w*T/2)/(w*T/2) / (1 - (w*T/(2*pi))**2); zeros at w = 2*pi*k/T, k = +-2, +-3, ...; sidelobes decay 1/w**3` |
| 818 | `fbf18447` | `Row` | `Bohman window (1 - \|x\|)*cos(pi*x) + sin(pi*\|x\|)/pi, \|x\| <= 1` | `continuous with continuous first derivative; sidelobes decay 1/w**4` |
| 819 | `135b68c7` | `Row` | `Parzen (de la Vallee-Poussin) window` | `piecewise cubic B-spline of 4 factors (rectangle autoconvolved 4 times); spectrum sinc**4; sidelobes strictly positive and decay 24 dB/octave; highest sidelobe ~ -53 dB` |
| 820 | `dcee84b7` | `Row` | `window overlap-add condition` | `COLA (constant overlap-add), checked numerically for N = 64: periodic Hann is exactly COLA for hop R = N/2, N/4; periodic Hamming exactly for R = N/2, N/4; periodic Blackman exactly for R = N/4 but not for R = N/2 (ripple 0.32 on window scale 1); Bartlett for R = N/2; rectangular for R dividing N` |
| 821 | `f4c923b3` | `Row` | `scalloping loss (worst case, offset 0.5 bin)` | `rectangular 3.92 dB; Hann 1.42 dB; Hamming 1.78 dB; Blackman 1.10 dB; Blackman-Harris 4-term 0.83 dB; flat-top ~ 0.01 dB` |
| 822 | `0424d86c` | `Row` | `window figures of merit` | `ENBW = N*sum(w**2)/(sum w)**2 bins; processing gain PG = 1/ENBW; coherent gain CG = sum(w)/N; lower ENBW means better noise resolution, lower sidelobes mean better dynamic range` |
| 823 | `24de027e` | `Row` | `equivalent-noise bandwidth in Hz` | `B_n = ENBW * f_s / N; noise power in a bin = sigma**2 * sum(w**2) (white noise sigma**2); a tone of amplitude A shows peak amplitude A*sum(w)/2 in the one-sided spectrum` |


#### P06.C07 Bessel, Airy, Voigt and related special-function pairs (convention A)  (leaves 824..835, 12 leaves)

| ord | key | kind | expression | fourier transform F(w) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 824 | `0c389fdf` | `Row` | `J_nu(a*\|t\|) / \|t\|**nu (a > 0, nu > -1/2)` | `2*sqrt(pi) * (a**2 - w**2)**(nu - 1/2) / ((2*a)**nu * Gamma(nu + 1/2)) for \|w\| < a, 0 for \|w\| > a` |
| 825 | `adebd641` | `Row` | `J_nu(a*\|t\|) / \|t\| (a > 0, nu > 0)` | `(2/nu) * cos(nu*asin(w/a)) for \|w\| < a; (2/nu) * cos(pi*nu/2) / (\|w\|/a + sqrt(w**2/a**2 - 1))**nu for \|w\| > a` |
| 826 | `49cd5490` | `Row` | `J_1(a*t) / t (a > 0)` | `2*sqrt(1 - w**2/a**2) * rect(w/(2*a))` |
| 827 | `85590aaf` | `Row` | `Y_0(a*\|t\|) (a > 0)` | `0 for \|w\| < a; -2/sqrt(w**2 - a**2) for \|w\| > a` |
| 828 | `368018d9` | `Row` | `Ai(t) * e**(a*t) (a real)` | `e**((a - i*w)**3 / 3)` |
| 829 | `23fd9767` | `Row` | `Ai(-t)` | `e**(-i*w**3/3) (reflection of the Ai spectrum)` |
| 830 | `fb624e76` | `Row` | `Voigt profile = Gaussian(sigma) * Lorentzian(gamma) (convolution of unit-area pdfs)` | `e**(-sigma**2*w**2/2 - gamma*\|w\|)` |
| 831 | `1faf33fd` | `Row` | `Lorentzian L_gamma(t) = (gamma/pi)/(t**2 + gamma**2)` | `e**(-gamma*\|w\|)` |
| 832 | `5a32d41a` | `Row` | `Lorentzian convolution L_g1 * L_g2` | `e**(-(g1 + g2)*\|w\|), i.e. L_(g1 + g2) (additivity of Cauchy laws)` |
| 833 | `1fe2fba9` | `Row` | `pseudo-Voigt eta*L_gamma + (1 - eta)*N(0, sigma**2)` | `eta*e**(-gamma*\|w\|) + (1 - eta)*e**(-sigma**2*w**2/2) (linear mix, not an exact Voigt)` |
| 834 | `1236cd91` | `Row` | `Dawson function D(t) = e**(-t**2) * integral(0..t) e**(s**2) ds` | `-(i*pi/2) * sign(w) * e**(-w**2/4) (from H[e**(-t**2)] = (2/sqrt(pi))*D(t))` |
| 835 | `23d20a60` | `Row` | `Hilbert transform of the Gaussian H[e**(-t**2)](t)` | `(2/sqrt(pi)) * D(t) with spectrum -i*sign(w)*sqrt(pi)*e**(-w**2/4)` |


#### P06.C08 Distributions, delta calculus and generalized functions (convention A)  (leaves 836..880, 45 leaves)

| ord | key | kind | expression | fourier transform / rule |
|---:|:---|:---|:---|:---|
| | | | **Dirac delta calculus** | |
| 836 | `5f191975` | `Row` | `delta(a*t) (a != 0)` | `1/\|a\|` |
| 837 | `1cbc32fc` | `Row` | `delta(t**2 - a**2) (a != 0)` | `cos(a*w)/\|a\| (equals (delta(t - a) + delta(t + a))/(2*\|a\|))` |
| 838 | `5eb5aa2f` | `Row` | `delta(g(t)) with simple zeros t_k` | `sum_k delta(t - t_k)/\|g'(t_k)\|, spectrum sum_k e**(-i*w*t_k)/\|g'(t_k)\|` |
| 839 | `a03a6b98` | `Row` | `delta^(n)(t - t0)` | `(i*w)**n * e**(-i*w*t0)` |
| 840 | `f2b1a129` | `Row` | `f(t) * delta(t - a)` | `f(a) * delta(t - a) (f smooth)` |
| 841 | `2f90383c` | `Row` | `f(t) * delta'(t)` | `f(0)*delta'(t) - f'(0)*delta(t)` |
| 842 | `56cd2ab5` | `Row` | `t**n * delta^(m)(t) (n <= m)` | `(-1)**n * m!/(m - n)! * delta^(m - n)(t); zero if n > m` |
| 843 | `ec64270c` | `Row` | `delta(t) * e**(i*a*t)` | `delta(t) (since e**(i*a*0) = 1), spectrum 1` |
| 844 | `b6d33113` | `Row` | `e**(i*a*t) (a real)` | `2*pi*delta(w - a)` |
| 845 | `5a7b12b2` | `Row` | `sum_(n=0..N-1) delta(t - n*T) (finite comb)` | `e**(-i*w*(N - 1)*T/2) * sin(N*w*T/2) / sin(w*T/2)` |
| 846 | `2ea4daa6` | `Row` | `sum_(n=0..inf) delta(t - n*T) (one-sided comb)` | `pi * sum_k delta(w*T - 2*pi*k) + 1/2 - (i/2)*cot(w*T/2) (cot understood as P.V.)` |
| 847 | `259faa81` | `Row` | `sum_n (-1)**n * delta(t - n*T) (alternating comb)` | `(2*pi/T) * sum_k delta(w - (2*k + 1)*pi/T)` |
| 848 | `915458c6` | `Row` | `Dirac comb III(t) = sum_n delta(t - n)` | `2*pi * sum_k delta(w - 2*pi*k) = 2*pi*III(w/(2*pi)); in convention B self-dual: III <-> III` |
| 849 | `d4e7b524` | `Row` | `III(t/T) = T * III_T(t)` | `comb of period 2*pi/T with weight 2*pi: 2*pi*T*sum_k delta(T*w - 2*pi*k)` |
| 850 | `6ec67dbe` | `Row` | `f(t) * III_T(t) (ideal sampling)` | `(1/T) * sum_k F(w - 2*pi*k/T) (periodized spectrum, aliasing)` |
| 851 | `7f71099e` | `Row` | `f * III_T (periodization of f)` | `(2*pi/T) * sum_k F(2*pi*k/T) * delta(w - 2*pi*k/T)` |
| | | | **Boundary values and finite parts** | |
| 852 | `f5ec7eb5` | `Row` | `1/(t - i*0) = P.V. 1/t + i*pi*delta(t) (Sokhotski-Plemelj)` | `2*pi*i*H(-w)` |
| 853 | `b8aade5b` | `Row` | `1/(t + i*0) = P.V. 1/t - i*pi*delta(t)` | `-2*pi*i*H(w)` |
| 854 | `66674773` | `Row` | `(t + i*0)**lam (lam not a nonnegative integer)` | `2*pi * e**(i*pi*lam/2) * w_+**(-lam - 1) / Gamma(-lam) with w_+ = w*H(w)` |
| 855 | `3269d671` | `Row` | `(t - i*0)**lam (lam not a nonnegative integer)` | `2*pi * e**(-i*pi*lam/2) * w_-**(-lam - 1) / Gamma(-lam) with w_- = (-w)*H(-w)` |
| 856 | `9d09a5e9` | `Row` | `t_+**lam = t**lam * H(t) (lam != -1, -2, ...)` | `Gamma(lam + 1) * (i*w + 0)**(-lam - 1) = Gamma(lam + 1) * \|w\|**(-lam - 1) * e**(-i*pi*(lam + 1)*sign(w)/2)` |
| 857 | `e70676ec` | `Row` | `t_-**lam = (-t)**lam * H(-t) (lam != -1, -2, ...)` | `Gamma(lam + 1) * (-i*w + 0)**(-lam - 1) = Gamma(lam + 1) * \|w\|**(-lam - 1) * e**(i*pi*(lam + 1)*sign(w)/2)` |
| 858 | `cce36a2b` | `Row` | `t_+**n / n! (n integer >= 0)` | `(i*w + 0)**(-n - 1)` |
| 859 | `9dc94e3f` | `Row` | `\|t\|**s (s not an even nonnegative integer, s != -1, -3, ...)` | `-2*sin(pi*s/2) * Gamma(s + 1) * \|w\|**(-s - 1)` |
| 860 | `580fc68c` | `Row` | `sign(t) * \|t\|**s (s not an odd integer >= 1, s != -2, -4, ...)` | `-2*i*cos(pi*s/2) * Gamma(s + 1) * sign(w) * \|w\|**(-s - 1)` |
| 861 | `c8c628fc` | `Row` | `Pf 1/\|t\| (finite part)` | `-2*gamma_E - 2*ln\|w\|` |
| 862 | `8af915dc` | `Row` | `Pf 1/t**2 (Hadamard finite part)` | `-pi*\|w\|` |
| 863 | `d75cdb3d` | `Row` | `P.V. 1/t` | `-i*pi*sign(w)` |
| 864 | `bda57f32` | `Row` | `Pf 1/t**3` | `i*pi*w*\|w\|/2` |
| 865 | `c04b1b2d` | `Row` | `\|t\|**(-1/2)` | `sqrt(2*pi/\|w\|) (self-reciprocal under the unitary convention C)` |
| 866 | `8616db19` | `Row` | `\|t\|**(-s) (0 < s < 1)` | `2*Gamma(1 - s) * sin(pi*s/2) * \|w\|**(s - 1)` |
| | | | **Homogeneity and tempered distributions** | |
| 867 | `6effd46a` | `Row` | `homogeneous distribution of degree lam in R**n` | `F is homogeneous of degree -n - lam; parity is preserved (even <-> even, odd <-> odd)` |
| 868 | `cd43e542` | `Row` | `tempered distribution T (S' dual of S)` | `<F{T}, phi> = <T, F{phi}>; F: S' -> S' is a linear bijection, continuous in the weak-* topology` |
| 869 | `ef937ec1` | `Row` | `compactly supported distribution u in E'` | `F{u}(w) = <u, e**(-i*w*t)> is an entire function of w of exponential type with polynomial growth on R (Paley-Wiener-Schwartz)` |
| 870 | `646754e9` | `Row` | `u in S' and phi in S (convolution of a distribution with a Schwartz function)` | `F{u*phi} = F{phi} * F{u} (pointwise product with the Schwartz function F{phi}; u*phi is smooth and tempered)` |
| 871 | `2ffdf384` | `Row` | `x**k * u(x)` | `(i*d/dw)**k F{u}(w)` |
| 872 | `4edd1a47` | `Row` | `u**(k)(x)` | `(i*w)**k F{u}(w)` |
| 873 | `4b7f5c45` | `Row` | `e**(t) , e**(t**2), e**(\|t\|)` | `not tempered distributions (exponential growth); no classical Fourier transform` |
| 874 | `a123cb35` | `Row` | `polynomial * e**(i*a*t)` | `2*pi * sum_k c_k * i**k * delta^(k)(w - a) (finite sum of derivatives of delta)` |
| 875 | `2167bddc` | `Row` | `periodic distribution with Fourier coefficients c_k, period T` | `(2*pi) * sum_k c_k * delta(w - 2*pi*k/T) (c_k of polynomial growth)` |
| 876 | `d3a9e4cf` | `Row` | `Schwartz space S(R**n)` | `F: S -> S is a topological isomorphism with F**4 = (2*pi)**(2n) * I in convention A (I in convention B/C)` |
| 877 | `675ea630` | `Row` | `C_c-infinity(R**n) subset S(R**n)` | `F{phi} is real-analytic (entire) and not compactly supported unless phi = 0` |
| 878 | `d5ecac6f` | `Row` | `Gaussians and Hermite functions` | `belong to S; Hermite functions h_n are an orthogonal basis of L**2(R) and eigenfunctions of F` |
| 879 | `52b79dca` | `Row` | `L**1 and L**2 relations` | `S subset L**1 intersect L**2; F on L**1 intersect L**2 extends to a unitary map on L**2 (Plancherel); on L**p (1 < p < 2) F maps into L**q, q = p/(p - 1)` |
| 880 | `b3d61258` | `Row` | `Schwartz kernel / pseudodifferential symbol` | `(Op(a) f)(x) = (2*pi)**(-n) * integral e**(i*x.k) * a(x, k) * F{f}(k) dk; a = a(k) gives Fourier multipliers` |


#### P06.C09 Multidimensional and radial Fourier transforms (convention A in R**n with F(k) = integral f(x) e**(-i*k.x) d**n x, r = \|x\|, kappa = \|k\|)  (leaves 881..931, 51 leaves)

| ord | key | kind | expression | fourier transform F(k) |
|---:|:---|:---|:---|:---|
| | | | **Gaussians, exponentials and kernels** | |
| 881 | `4e8c9e67` | `Row` | `e**(-a*\|x\|**2) (a > 0)` | `(pi/a)**(n/2) * e**(-kappa**2/(4*a))` |
| 882 | `6aa9f7c5` | `Row` | `e**(-pi*\|x\|**2) (convention B, xi in place of k/(2*pi))` | `e**(-pi*\|xi\|**2) (self-dual in every dimension)` |
| 883 | `ff62dc6b` | `Row` | `e**(-\|x\|**2/2)` | `(2*pi)**(n/2) * e**(-kappa**2/2)` |
| 884 | `5c5b90f2` | `Row` | `e**(-x^T A x / 2), A symmetric positive-definite` | `(2*pi)**(n/2) / sqrt(det A) * e**(-k^T A**(-1) k / 2)` |
| 885 | `65c88769` | `Row` | `e**(-a*\|x\|) (a > 0)` | `2**n * pi**((n-1)/2) * Gamma((n+1)/2) * a / (a**2 + kappa**2)**((n+1)/2)` |
| 886 | `8f388184` | `Row` | `e**(-\|x\|) in R**3` | `8*pi / (1 + kappa**2)**2` |
| 887 | `90388317` | `Row` | `e**(-\|x\|) in R**2` | `2*pi / (1 + kappa**2)**(3/2)` |
| 888 | `886b1ec6` | `Row` | `(1 + \|x\|**2)**(-(n+1)/2) (Cauchy/Poisson kernel profile)` | `pi**((n+1)/2) / Gamma((n+1)/2) * e**(-kappa)` |
| 889 | `1d400fa3` | `Row` | `(1 + \|x\|**2)**(-s) (s > 0)` | `2*pi**(n/2)/Gamma(s) * (kappa/2)**(s - n/2) * K_(n/2 - s)(kappa)` |
| 890 | `b44cff48` | `Row` | `\|x\|**(-(n - alpha)) (Riesz potential kernel, 0 < alpha < n)` | `pi**(n/2) * 2**alpha * Gamma(alpha/2) / Gamma((n - alpha)/2) * kappa**(-alpha)` |
| 891 | `41580f5c` | `Row` | `\|x\|**(-alpha) (0 < alpha < n)` | `pi**(n/2) * 2**(n - alpha) * Gamma((n - alpha)/2) / Gamma(alpha/2) * kappa**(alpha - n)` |
| 892 | `b4ff396f` | `Row` | `1/\|x\| in R**3 (Coulomb)` | `4*pi / kappa**2` |
| 893 | `b645d78b` | `Row` | `1/\|x\|**2 in R**3` | `2*pi**2 / kappa` |
| 894 | `b7d73a55` | `Row` | `1/\|x\|**(n-2) in R**n (n >= 3, Newtonian kernel)` | `(n - 2) * omega_(n-1) / kappa**2, omega_(n-1) = 2*pi**(n/2)/Gamma(n/2) area of unit sphere` |
| 895 | `0eb7fe86` | `Row` | `-(1/(2*pi)) * ln\|x\| in R**2 (fundamental solution of -Laplacian)` | `1/kappa**2 (modulo delta terms at k = 0)` |
| 896 | `a93728fb` | `Row` | `e**(-m*\|x\|) / (4*pi*\|x\|) in R**3 (Yukawa)` | `1 / (kappa**2 + m**2)` |
| 897 | `5540a64d` | `Row` | `K_0(m*\|x\|) / (2*pi) in R**2` | `1 / (kappa**2 + m**2)` |
| 898 | `3905d1d4` | `Row` | `e**(-m*\|x\|) / (2*m) in R**1` | `1 / (k**2 + m**2)` |
| 899 | `cee359c3` | `Row` | `e**(i*m*\|x\|) / (4*pi*\|x\|) in R**3 (outgoing Helmholtz Green function)` | `1 / (kappa**2 - m**2 - i*0)` |
| 900 | `5f6d1c0e` | `Row` | `i*H_0**(1)(m*\|x\|)/4 in R**2 (outgoing Helmholtz Green function)` | `1 / (kappa**2 - m**2 - i*0)` |
| 901 | `3275b9ab` | `Row` | `Bessel kernel G_alpha: (1/Gamma(alpha/2)) * integral(0..inf) t**(alpha/2 - 1) e**(-t) (4*pi*t)**(-n/2) e**(-r**2/(4*t)) dt` | `(1 + kappa**2)**(-alpha/2) (Bessel potential, alpha > 0, positive kernel with integral 1)` |
| 902 | `4cbd3344` | `Row` | `heat kernel (4*pi*t)**(-n/2) * e**(-r**2/(4*t))` | `e**(-t*kappa**2)` |
| 903 | `7738d341` | `Row` | `Schrodinger kernel (4*pi*i*t)**(-n/2) * e**(i*r**2/(4*t))` | `e**(-i*t*kappa**2) (distributional, principal branch of the root)` |
| | | | **Indicators, shells and spherical functions** | |
| 904 | `ae010a05` | `Row` | `indicator of ball 1_(r < R)` | `(2*pi*R/kappa)**(n/2) * J_(n/2)(R*kappa)` |
| 905 | `954ba519` | `Row` | `1_(r < R) in R**1, R**2, R**3` | `2*sin(R*k)/k ; 2*pi*R*J_1(R*kappa)/kappa ; 4*pi*(sin(R*kappa) - R*kappa*cos(R*kappa))/kappa**3` |
| 906 | `7152b391` | `Row` | `surface measure delta(r - R) on sphere of radius R` | `(2*pi)**(n/2) * R**(n/2) * kappa**(1 - n/2) * J_(n/2 - 1)(R*kappa)` |
| 907 | `076f7cb1` | `Row` | `unit sphere measure sigma in R**3` | `4*pi * sin(kappa)/kappa` |
| 908 | `397a116e` | `Row` | `unit circle measure in R**2` | `2*pi * J_0(kappa)` |
| 909 | `7fdb62ef` | `Row` | `radial function g(r) in R**n` | `F(kappa) = (2*pi)**(n/2) * kappa**(1 - n/2) * integral(0..inf) g(r) * J_(n/2 - 1)(kappa*r) * r**(n/2) dr (Hankel transform of order n/2 - 1)` |
| 910 | `2212e743` | `Row` | `radial g in R**3` | `F(kappa) = (4*pi/kappa) * integral(0..inf) g(r) * sin(kappa*r) * r dr` |
| 911 | `2112e5b0` | `Row` | `radial g in R**2` | `F(kappa) = 2*pi * integral(0..inf) g(r) * J_0(kappa*r) * r dr` |
| 912 | `703131df` | `Row` | `Bochner-Hecke: f(x) = P_l(x) * g(r), P_l harmonic homogeneous polynomial of degree l` | `F(k) = (-i)**l * (2*pi)**(n/2) * P_l(k) * kappa**(-l - n/2 + 1) * integral(0..inf) g(r) * J_(l + n/2 - 1)(kappa*r) * r**(l + n/2) dr` |
| 913 | `aaa62620` | `Row` | `P_l(x) * e**(-a*\|x\|**2) (harmonic homogeneous P_l of degree l)` | `(-i)**l * (pi/a)**(n/2) * (2*a)**(-l) * P_l(k) * e**(-kappa**2/(4*a))` |
| 914 | `078278c2` | `Row` | `Funk-Hecke: f(x) = g(r)*Y_l(omega) with spherical harmonic Y_l` | `F(k) = (-i)**l * Y_l(k_hat) * (2*pi)**(n/2) * kappa**(-n/2 + 1) * integral g(r) * J_(l + n/2 - 1)(kappa*r) * r**(n/2) dr` |
| 915 | `b543110e` | `Row` | `plane-wave expansion in R**3` | `e**(i*k.x) = 4*pi * sum_(l=0..inf) i**l * j_l(kappa*r) * sum_(m=-l..l) Y_lm(x_hat) * conj(Y_lm(k_hat))` |
| 916 | `eb5644ea` | `Row` | `plane-wave expansion in R**2 (Jacobi-Anger)` | `e**(i*kappa*r*cos(theta)) = sum_(n=-inf..inf) i**n * J_n(kappa*r) * e**(i*n*theta)` |
| | | | **Product, separability and vector fields** | |
| 917 | `eaeea2cb` | `Row` | `f(x)*g(y) (separable in R**n x R**m)` | `F(k)*G(l)` |
| 918 | `a9fc25e7` | `Row` | `f(R x), R in O(n)` | `F(R k) (rotation covariance; radial functions have radial transforms)` |
| 919 | `3a3c5471` | `Row` | `f(x/s), s > 0` | `s**n * F(s*k)` |
| 920 | `d095452d` | `Row` | `x_j * f(x)` | `i * dF/dk_j` |
| 921 | `4190d2eb` | `Row` | `partial_j f` | `i * k_j * F` |
| 922 | `822a67f4` | `Row` | `x^alpha * partial^beta f (multi-indices)` | `(i*d/dk)**alpha [ (i*k)**beta * F ]` |
| 923 | `732a173d` | `Row` | `P(D) u = f (constant-coefficient differential operator, symbol P(i*k))` | `U(k) = F(k)/P(i*k) wherever P(i*k) != 0; fundamental solutions by regularization (Malgrange-Ehrenpreis)` |
| 924 | `d4f471ad` | `Row` | `Riesz transform R_j f` | `-i * k_j/kappa * F(k)` |
| 925 | `7973506d` | `Row` | `Riesz potential I_alpha f = (-Laplacian)**(-alpha/2) f` | `kappa**(-alpha) * F(k) = convolution with c_(n,alpha) * \|x\|**(alpha - n), c_(n,alpha) = Gamma((n - alpha)/2)/(pi**(n/2)*2**alpha*Gamma(alpha/2))` |
| 926 | `08090ab8` | `Row` | `fractional Laplacian (-Laplacian)**(s) f, 0 < s < 1` | `kappa**(2*s) * F(k) = c_(n,s) * P.V. integral (f(x) - f(y))/\|x - y\|**(n + 2*s) dy` |
| 927 | `6e541562` | `Row` | `Helmholtz projection of a vector field` | `longitudinal part k (k.V_hat)/kappa**2, transverse part V_hat - k (k.V_hat)/kappa**2` |
| 928 | `371a7c4c` | `Row` | `Fourier transform of a homogeneous harmonic polynomial P_l times r**(-n - l + alpha)` | `proportional to P_l(k) * kappa**(-alpha - l) (Hecke-Bochner identity for homogeneous kernels)` |
| 929 | `8951c9e2` | `Row` | `Radon transform central slice theorem` | `F_1(R_theta f)(w) = F_n f(w*theta) (1D transform of projection equals nD transform on the line through origin)` |
| 930 | `9aafbe0e` | `Row` | `Fourier transform of a lattice sum sum_(m in Z**n) delta(x - m)` | `(2*pi)**n * sum_(m in Z**n) delta(k - 2*pi*m) (n-dimensional Poisson summation)` |
| 931 | `670d0bd0` | `Row` | `lattice L with dual lattice L* = {k : k.x in 2*pi*Z for x in L}` | `sum_(x in L) f(x) = (1/vol(R**n/L)) * sum_(k in L*) F(k) (Poisson summation for lattices; theta function identity)` |


#### P06.C10 Sine, cosine and Hartley transforms, Mellin and Laplace relations, Hilbert transform and analytic signal  (leaves 932..993, 62 leaves)

| ord | key | kind | expression | transform / relation |
|---:|:---|:---|:---|:---|
| | | | **Cosine and sine transforms (F_c f(w) = integral(0..inf) f(t) cos(w t) dt, F_s f(w) = integral(0..inf) f(t) sin(w t) dt)** | |
| 932 | `cf311c21` | `Row` | `inversion of cosine and sine transforms` | `f(t) = (2/pi) * integral(0..inf) F_c(w) cos(w t) dw = (2/pi) * integral(0..inf) F_s(w) sin(w t) dw (f continuous, absolutely integrable; mean of one-sided limits at jumps)` |
| 933 | `2b6a72d2` | `Row` | `relation to F` | `F{f_even}(w) = 2*F_c f(w); F{f_odd}(w) = -2*i*F_s f(w), where f_even/f_odd are the even/odd extensions of f from t > 0` |
| 934 | `c6bb66e9` | `Row` | `derivatives` | `F_c{f'}(w) = w*F_s{f}(w) - f(0); F_s{f'}(w) = -w*F_c{f}(w); F_c{f''}(w) = -w**2*F_c{f}(w) - f'(0); F_s{f''}(w) = -w**2*F_s{f}(w) + w*f(0)` |
| 935 | `ea83437d` | `Row` | `e**(-a*t) (a > 0)` | `F_c = a/(a**2 + w**2); F_s = w/(a**2 + w**2)` |
| 936 | `cdd4c44c` | `Row` | `1/(t**2 + a**2) (a > 0)` | `F_c = (pi/(2*a)) * e**(-a*w) (w > 0)` |
| 937 | `8d8ad655` | `Row` | `t/(t**2 + a**2) (a > 0)` | `F_s = (pi/2) * e**(-a*w) (w > 0)` |
| 938 | `fd548d03` | `Row` | `e**(-a*t**2) (a > 0)` | `F_c = (1/2)*sqrt(pi/a)*e**(-w**2/(4*a))` |
| 939 | `9b96a449` | `Row` | `t * e**(-a*t**2) (a > 0)` | `F_s = w*sqrt(pi)/(4*a**(3/2)) * e**(-w**2/(4*a))` |
| 940 | `b83d2288` | `Row` | `t**(s - 1) (0 < s < 1)` | `F_c = Gamma(s)*cos(pi*s/2)*w**(-s); F_s = Gamma(s)*sin(pi*s/2)*w**(-s) (w > 0)` |
| 941 | `d9c1d1ca` | `Row` | `1/sqrt(t)` | `F_c = F_s = sqrt(pi/(2*w)) (w > 0)` |
| 942 | `bcb35e78` | `Row` | `sin(a*t)/t (a > 0)` | `F_c = pi/2 for w < a, pi/4 for w = a, 0 for w > a` |
| 943 | `2151d258` | `Row` | `e**(-a*t)/t` | `F_s = atan(w/a) (a > 0); F_c diverges` |
| 944 | `d0cb39d2` | `Row` | `J_0(a*t) (a > 0)` | `F_c = 1/sqrt(a**2 - w**2) for 0 < w < a, 0 for w > a; F_s = 0 for 0 < w < a, 1/sqrt(w**2 - a**2) for w > a` |
| 945 | `a90803bb` | `Row` | `e**(-a*t) * cos(b*t) (a > 0)` | `F_c = (1/2)*(a/(a**2 + (w - b)**2) + a/(a**2 + (w + b)**2))` |
| | | | **Hartley transform (cas(x) = cos(x) + sin(x))** | |
| 946 | `84145ca0` | `Row` | `definition` | `H(w) = integral f(t) cas(w t) dt for real f; inverse f(t) = (1/(2*pi)) * integral H(w) cas(w t) dw (self-inverse up to the factor 2*pi)` |
| 947 | `8353bed4` | `Row` | `relation to Fourier` | `H(w) = Re F(w) - Im F(w); F(w) = (H(w) + H(-w))/2 - i*(H(w) - H(-w))/2 for real f` |
| 948 | `acf6ae43` | `Row` | `convolution theorem` | `H{f*g}(w) = (1/2) * [H_f(w)*H_g(w) + H_f(-w)*H_g(w) + H_f(w)*H_g(-w) - H_f(-w)*H_g(-w)]` |
| 949 | `d21b4559` | `Row` | `shift theorem` | `H{f(t - a)}(w) = H(w)*cos(w*a) + H(-w)*sin(w*a)` |
| 950 | `25c7194b` | `Row` | `even and odd f` | `for even f: H(w) = 2*F_c{f}(w) (cosine transform of f restricted to t > 0); for odd f: H(w) = 2*F_s{f}(w)` |
| 951 | `c314fc94` | `Row` | `discrete Hartley transform (DHT)` | `H[k] = sum_(n=0..N-1) x[n] * cas(2*pi*k*n/N); inverse x[n] = (1/N) * sum_k H[k] * cas(2*pi*k*n/N); X[k] = (H[k] + H[N-k])/2 - i*(H[k] - H[N-k])/2` |
| 952 | `31be30b6` | `Row` | `Gaussian pair` | `e**(-t**2/2) <-> sqrt(2*pi) * e**(-w**2/2) (real even: Hartley = Fourier)` |
| | | | **Discrete cosine and sine transforms** | |
| 953 | `a0456d2e` | `Row` | `DCT-I` | `X[k] = (1/2)*(x[0] + (-1)**k * x[N-1]) + sum_(n=1..N-2) x[n] cos(pi*k*n/(N-1)), k = 0..N-1 (even extension about both end samples)` |
| 954 | `577e158b` | `Row` | `DCT-II (the standard "DCT")` | `X[k] = sum_(n=0..N-1) x[n] * cos(pi*k*(2*n + 1)/(2*N)); orthonormal version scales by sqrt(2/N) and X[0] by 1/sqrt(2)` |
| 955 | `c88b3498` | `Row` | `DCT-III (inverse of DCT-II)` | `x[n] = (1/2)*X[0] + sum_(k=1..N-1) X[k] * cos(pi*k*(2*n + 1)/(2*N)), inverse pair scaled by 2/N` |
| 956 | `c54b53e8` | `Row` | `DCT-IV` | `X[k] = sum_(n=0..N-1) x[n] * cos(pi*(2*k + 1)*(2*n + 1)/(4*N)) (self-inverse up to 2/N; basis of the MDCT)` |
| 957 | `2d537805` | `Row` | `DCT-II through the DFT` | `X[k] = (1/2)*e**(-i*pi*k/(2*N)) * DFT_(2N){y}[k], with y[n] = x[n] for n < N and y[2*N - 1 - n] = x[n] (even-symmetric extension, half-sample shifted)` |
| 958 | `cf5dd595` | `Row` | `DST-II` | `X[k] = sum_(n=0..N-1) x[n] * sin(pi*(k + 1)*(2*n + 1)/(2*N)), k = 0..N-1` |
| 959 | `e1a67d46` | `Row` | `MDCT (modified DCT, TDAC)` | `X[k] = sum_(n=0..2N-1) x[n] * cos((pi/N)*(n + 1/2 + N/2)*(k + 1/2)), k = 0..N-1; time-domain aliasing cancels in overlap-add with Princen-Bradley windows w[n]**2 + w[n+N]**2 = 1` |
| 960 | `81aa4747` | `Row` | `DCT energy compaction (Markov-1 source)` | `DCT-II approaches the Karhunen-Loeve transform for first-order Markov signals with correlation rho -> 1` |
| 961 | `7c47e514` | `Row` | `2D DCT (JPEG 8 x 8 block)` | `X[u,v] = (1/4)*C(u)*C(v) * sum_(x,y) f[x,y] cos((2*x+1)*u*pi/16) cos((2*y+1)*v*pi/16), C(0) = 1/sqrt(2), else 1` |
| | | | **Mellin and Laplace relations** | |
| 962 | `1745f618` | `Row` | `Mellin transform` | `M[f](s) = integral(0..inf) x**(s-1) f(x) dx = F{f(e**u)}(w = i*s) = integral f(e**u) e**(s*u) du` |
| 963 | `ecf88b1c` | `Row` | `Mellin on a vertical line` | `M[f](c + i*w) = F{e**(c*u) f(e**u)}(-w) (Fourier transform in the logarithmic variable)` |
| 964 | `bb6d1e3d` | `Row` | `Mellin inversion` | `f(x) = (1/(2*pi*i)) * integral(c - i*inf .. c + i*inf) x**(-s) M[f](s) ds` |
| 965 | `a5339fed` | `Row` | `Mellin of cos and sin` | `M[cos](s) = Gamma(s)*cos(pi*s/2) (0 < Re s < 1); M[sin](s) = Gamma(s)*sin(pi*s/2) (-1 < Re s < 1)` |
| 966 | `9080d9e2` | `Row` | `Mellin of cosine transform` | `M[F_c f](s) = Gamma(s)*cos(pi*s/2) * M[f](1 - s)` |
| 967 | `e0c2784e` | `Row` | `Mellin of e**(-x), e**(-x**2), 1/(1 + x)` | `Gamma(s) (Re s > 0); Gamma(s/2)/2 (Re s > 0); pi/sin(pi*s) (0 < Re s < 1)` |
| 968 | `9a740ef6` | `Row` | `Mellin convolution` | `(f conv g)(x) = integral(0..inf) f(x/y) g(y) dy/y -> M[f](s) * M[g](s); Mellin product: M[f(x)*g(x)](s) = (1/(2*pi*i)) * integral M[f](z) M[g](s - z) dz` |
| 969 | `ded791b6` | `Row` | `two-sided Laplace and Fourier` | `F(w) = L_II{f}(s = i*w) with L_II{f}(s) = integral f(t) e**(-s*t) dt, whenever the abscissa strip contains the imaginary axis` |
| 970 | `6fd30a88` | `Row` | `one-sided Laplace and Fourier (causal f)` | `F(w) = L{f}(s = i*w) when f(t) = 0 for t < 0, f in L**1; poles of F in the open lower half-plane Im w < 0 (stable systems)` |
| 971 | `40d8a641` | `Row` | `analytic continuation` | `F(w) analytic for Im w < 0 iff f causal (Paley-Wiener); F(w) analytic for Im w > 0 iff f anticausal` |
| 972 | `ee0d32eb` | `Row` | `Fourier transform of an exponentially growing causal signal` | `e**(b*t)*H(t) (b > 0) has no Fourier transform; use the Laplace transform for Re s > b` |
| | | | **Hilbert transform and analytic signal** | |
| 973 | `84145ca0` | `Row` | `definition` | `H[f](t) = (1/pi) * P.V. integral f(tau)/(t - tau) dtau = (f * 1/(pi*t))(t); symbol -i*sign(w)` |
| 974 | `b201f283` | `Row` | `inverse` | `H**(-1) = -H on L**2: H[H[f]] = -f; inverse formula f(t) = -(1/pi) * P.V. integral H[f](tau)/(t - tau) dtau` |
| 975 | `289db28c` | `Row` | `cos(a*t) (a > 0)` | `sin(a*t)` |
| 976 | `8cd26c51` | `Row` | `sin(a*t) (a > 0)` | `-cos(a*t)` |
| 977 | `3dbda011` | `Row` | `e**(i*a*t) (a > 0)` | `-i*e**(i*a*t) (analytic signal component keeps phase shift -pi/2)` |
| 978 | `a9179da8` | `Row` | `1/(1 + t**2)` | `t/(1 + t**2)` |
| 979 | `d0c0a32c` | `Row` | `delta(t)` | `1/(pi*t)` |
| 980 | `cd90faee` | `Row` | `rect(t) (= 1 for \|t\| < 1/2)` | `(1/pi) * ln\|(t + 1/2)/(t - 1/2)\|` |
| 981 | `bcb35e78` | `Row` | `sin(a*t)/t (a > 0)` | `(1 - cos(a*t))/t` |
| 982 | `1ef82234` | `Row` | `e**(-t**2)` | `(2/sqrt(pi)) * D(t), D Dawson function` |
| 983 | `228c11de` | `Row` | `sign(t) (defined modulo an additive constant)` | `(2/pi) * ln\|t\| + const (from spectrum -i*sign(w)*2/(i*w) = -2/\|w\| and F{ln\|t\|} ~ -pi/\|w\|)` |
| 984 | `ff39d207` | `Row` | `algebra` | `H commutes with translations and positive dilations; H[f(-t)](t) = -H[f](-t); H is an isometry of L**2 with adjoint H* = -H (skew-adjoint); annihilates constants` |
| 985 | `7950b19a` | `Row` | `derivative commutation` | `H[f'] = (H[f])'` |
| 986 | `db0e5dea` | `Row` | `Hilbert transform on the circle (conjugate function)` | `f ~ sum c_k e**(i*k*t) -> f_tilde ~ sum (-i*sign(k)) * c_k * e**(i*k*t) (conjugate series)` |
| 987 | `fbc1bb15` | `Row` | `M. Riesz theorem` | `H bounded on L**p(R) for 1 < p < inf, with norm cot(pi/(2*max(p, p'))) (Pichorides); unbounded on L**1 and L**inf` |
| 988 | `1db7378a` | `Row` | `Kolmogorov weak type` | `H: L**1 -> weak-L**1, \|{ \|H f\| > lambda }\| <= C * \|\|f\|\|_1 / lambda` |
| 989 | `6d54e57a` | `Row` | `analytic signal` | `z(t) = f(t) + i*H[f](t); spectrum Z(w) = 2*F(w)*H(w) (one-sided); z(t) = (1/pi) * integral(0..inf) F(w) e**(i*w*t) dw for real f` |
| 990 | `52e2b9bf` | `Row` | `envelope, instantaneous phase and frequency` | `A(t) = \|z(t)\|, phi(t) = arg z(t), omega_i(t) = phi'(t) = (f*H[f]' - f'*H[f])/(f**2 + H[f]**2)` |
| 991 | `7d53e564` | `Row` | `Bedrosian theorem` | `H[f(t)*g(t)] = f(t)*H[g](t) if F is supported in \|w\| <= a and G in \|w\| > a (low-pass factor times high-pass factor)` |
| 992 | `89a25f03` | `Row` | `Kramers-Kronig relations (causal f, F analytic in Im w < 0)` | `Re F(w) = (1/pi) * P.V. integral Im F(u)/(w - u) du; Im F(w) = -(1/pi) * P.V. integral Re F(u)/(w - u) du` |
| 993 | `1d06b811` | `Row` | `Hilbert transform of band-limited signals and the Bedrosian product` | `single-sideband modulation: s(t) = m(t)*cos(w_c*t) - H[m](t)*sin(w_c*t) has spectrum only for w > w_c when M is band-limited to \|w\| < w_c` |


#### P06.C11 Characteristic functions phi_X(w) = E[e**(i*w*X)] = F{f_X}(-w) of standard distributions (phi_X(w) uses e**(+i*w*x), the forward transform F{f_X}(w) is phi_X(-w))  (leaves 994..1068, 75 leaves)

| ord | key | kind | expression | characteristic function phi(w) |
|---:|:---|:---|:---|:---|
| | | | **Discrete laws** | |
| 994 | `9d788151` | `Row` | `degenerate at c` | `e**(i*w*c)` |
| 995 | `7ce9a1be` | `Row` | `Bernoulli(p)` | `1 - p + p*e**(i*w)` |
| 996 | `91880316` | `Row` | `Rademacher (+1 or -1 with probability 1/2)` | `cos(w)` |
| 997 | `37faa1d9` | `Row` | `Binomial(n, p)` | `(1 - p + p*e**(i*w))**n` |
| 998 | `ea4abcc2` | `Row` | `Poisson(lambda)` | `e**(lambda*(e**(i*w) - 1))` |
| 999 | `7833b366` | `Row` | `Geometric(p), support {1, 2, ...} (trials until first success)` | `p*e**(i*w) / (1 - (1 - p)*e**(i*w))` |
| 1000 | `13ff1957` | `Row` | `Geometric(p), support {0, 1, ...} (failures before first success)` | `p / (1 - (1 - p)*e**(i*w))` |
| 1001 | `55ec0774` | `Row` | `Negative binomial NB(r, p), failures before r-th success` | `(p / (1 - (1 - p)*e**(i*w)))**r` |
| 1002 | `124b9747` | `Row` | `discrete uniform on {a, a+1, ..., b}` | `(e**(i*a*w) - e**(i*(b + 1)*w)) / ((b - a + 1) * (1 - e**(i*w)))` |
| 1003 | `e89b1f25` | `Row` | `logarithmic series (0 < p < 1)` | `ln(1 - p*e**(i*w)) / ln(1 - p)` |
| 1004 | `e66e6a5f` | `Row` | `Skellam(mu1, mu2) (difference of independent Poissons)` | `e**(-(mu1 + mu2) + mu1*e**(i*w) + mu2*e**(-i*w))` |
| 1005 | `252d8f45` | `Row` | `compound Poisson sum_(j=1..N) Y_j, N ~ Poisson(lambda)` | `e**(lambda*(phi_Y(w) - 1))` |
| | | | **Continuous laws on the line** | |
| 1006 | `9e8ede81` | `Row` | `Uniform(a, b)` | `(e**(i*w*b) - e**(i*w*a)) / (i*w*(b - a))` |
| 1007 | `ad05be63` | `Row` | `Uniform(-a, a)` | `sin(a*w) / (a*w)` |
| 1008 | `e8a305f8` | `Row` | `Normal N(mu, sigma**2)` | `e**(i*mu*w - sigma**2*w**2/2)` |
| 1009 | `b6876820` | `Row` | `Exponential(rate lambda)` | `lambda / (lambda - i*w)` |
| 1010 | `cfd63815` | `Row` | `Gamma(shape k, scale theta)` | `(1 - i*theta*w)**(-k)` |
| 1011 | `1318b267` | `Row` | `Erlang(k, rate lambda)` | `(1 - i*w/lambda)**(-k)` |
| 1012 | `f0f40833` | `Row` | `Chi-squared(k)` | `(1 - 2*i*w)**(-k/2)` |
| 1013 | `e31b8f1a` | `Row` | `Noncentral chi-squared(k, lambda)` | `exp(i*w*lambda/(1 - 2*i*w)) / (1 - 2*i*w)**(k/2)` |
| 1014 | `2332b646` | `Row` | `Laplace(mu, b)` | `e**(i*mu*w) / (1 + b**2*w**2)` |
| 1015 | `430a07c2` | `Row` | `Cauchy(x0, gamma)` | `e**(i*x0*w - gamma*\|w\|)` |
| 1016 | `5eddd3a7` | `Row` | `symmetric triangular on [-a, a] (width 2a, peak at 0)` | `(sin(a*w/2) / (a*w/2))**2` |
| 1017 | `7dfba485` | `Row` | `triangular(a, b, c) (min a, mode c, max b)` | `-2*((b - c)*e**(i*a*w) - (b - a)*e**(i*c*w) + (c - a)*e**(i*b*w)) / ((b - a)*(c - a)*(b - c)*w**2)` |
| 1018 | `d01046e9` | `Row` | `Logistic(mu, s)` | `e**(i*mu*w) * pi*s*w / sinh(pi*s*w)` |
| 1019 | `646f0a2f` | `Row` | `hyperbolic secant distribution f(x) = (1/2)*sech(pi*x/2)` | `sech(w)` |
| 1020 | `bb878229` | `Row` | `Gumbel (maximum type, location mu, scale beta)` | `Gamma(1 - i*beta*w) * e**(i*mu*w)` |
| 1021 | `9ef43ff6` | `Row` | `Rayleigh(sigma)` | `1 - sigma*w*e**(-sigma**2*w**2/2) * sqrt(pi/2) * (erfi(sigma*w/sqrt(2)) - i)` |
| 1022 | `5727c02f` | `Row` | `Wigner semicircle on [-R, R]` | `2*J_1(R*w) / (R*w)` |
| 1023 | `0c2ebc5a` | `Row` | `arcsine distribution on [-1, 1]` | `J_0(w)` |
| 1024 | `514e9c30` | `Row` | `Student t(nu)` | `K_(nu/2)(sqrt(nu)*\|w\|) * (sqrt(nu)*\|w\|)**(nu/2) / (Gamma(nu/2) * 2**(nu/2 - 1)) (nu = 1 gives e**(-\|w\|))` |
| 1025 | `6f067f36` | `Row` | `Beta(alpha, beta) on [0, 1]` | `1F1(alpha; alpha + beta; i*w)` |
| 1026 | `83cfc3d0` | `Row` | `Inverse Gaussian(mu, lambda)` | `exp((lambda/mu)*(1 - sqrt(1 - 2*i*mu**2*w/lambda)))` |
| 1027 | `ddecc8b5` | `Row` | `Pareto(x_m, alpha)` | `alpha * (-i*x_m*w)**alpha * Gamma(-alpha, -i*x_m*w) (incomplete Gamma function)` |
| 1028 | `5b0c7818` | `Row` | `Weibull, lognormal` | `no elementary closed form (series / Mellin-Barnes); the lognormal law is moment-indeterminate` |
| 1029 | `8c5d719e` | `Row` | `von Mises(mu, kappa) on the circle (integer frequency n)` | `E[e**(i*n*theta)] = e**(i*n*mu) * I_n(kappa) / I_0(kappa)` |
| 1030 | `5512f74b` | `Row` | `wrapped normal on the circle` | `E[e**(i*n*theta)] = e**(i*n*mu - n**2*sigma**2/2)` |
| 1031 | `678798a6` | `Row` | `sum of N independent Cauchy(0, gamma) divided by N` | `Cauchy(0, gamma) again (stable, alpha = 1)` |
| 1032 | `3b0c9bef` | `Row` | `stable law S(alpha, beta, c, delta) (alpha != 1)` | `exp(i*delta*w - \|c*w\|**alpha * (1 - i*beta*sign(w)*tan(pi*alpha/2)))` |
| 1033 | `17cbc6f0` | `Row` | `stable law S(1, beta, c, delta)` | `exp(i*delta*w - \|c*w\| * (1 + i*beta*(2/pi)*sign(w)*ln\|w\|))` |
| 1034 | `08f155b3` | `Row` | `variance-gamma(mu, sigma, nu, theta)` | `e**(i*mu*w) * (1 - i*theta*nu*w + sigma**2*nu*w**2/2)**(-1/nu)` |
| 1035 | `ddb7f0f9` | `Row` | `normal inverse Gaussian` | `e**(i*mu*w) * exp(delta*(sqrt(alpha**2 - beta**2) - sqrt(alpha**2 - (beta + i*w)**2)))` |
| | | | **Multivariate and general rules** | |
| 1036 | `fbc346ad` | `Row` | `multivariate normal N(mu, Sigma)` | `exp(i*mu.w - (1/2)*w^T*Sigma*w)` |
| 1037 | `4d272de1` | `Row` | `multivariate Student, elliptical laws` | `exp(i*mu.w) * psi(w^T*Sigma*w) (characteristic generator psi)` |
| 1038 | `71e5ce98` | `Row` | `independent sum X + Y` | `phi_(X+Y)(w) = phi_X(w)*phi_Y(w); mixtures: phi = sum p_j*phi_j` |
| 1039 | `3a3ea93c` | `Row` | `affine map a*X + b` | `e**(i*b*w) * phi_X(a*w)` |
| 1040 | `62852daa` | `Row` | `moments` | `E[X**n] = (-i)**n * phi**(n)(0) when the moment exists; E[X**n] finite for even n iff phi has a derivative of order n at 0` |
| 1041 | `800288eb` | `Row` | `cumulants` | `ln phi(w) = sum_(n>=1) kappa_n * (i*w)**n / n! (valid near 0 when moments exist)` |
| 1042 | `a0622294` | `Row` | `basic properties` | `phi(0) = 1; \|phi(w)\| <= 1; phi(-w) = conj(phi(w)); phi uniformly continuous; phi real iff X symmetric` |
| 1043 | `872394cb` | `Row` | `lattice distribution` | `\|phi(w0)\| = 1 for some w0 != 0 iff X is supported on a lattice a + (2*pi/\|w0\|)*Z` |
| 1044 | `05513089` | `Row` | `inversion (density)` | `if integral \|phi\| dw < inf then X has a continuous density f(x) = (1/(2*pi)) * integral e**(-i*w*x) phi(w) dw` |
| 1045 | `77a418a5` | `Row` | `Levy inversion (distribution function)` | `F(b) - F(a) = lim_(T->inf) (1/(2*pi)) * integral(-T..T) (e**(-i*w*a) - e**(-i*w*b)) / (i*w) * phi(w) dw at continuity points a < b` |
| 1046 | `7065295a` | `Row` | `Gil-Pelaez inversion` | `F(x) = 1/2 - (1/pi) * integral(0..inf) Im(e**(-i*w*x) * phi(w)) / w dw at continuity points` |
| 1047 | `1b0e6531` | `Row` | `atoms` | `P(X = x) = lim_(T->inf) (1/(2*T)) * integral(-T..T) e**(-i*w*x) phi(w) dw` |
| 1048 | `47a53330` | `Row` | `Wiener theorem on atoms` | `sum_x P(X = x)**2 = lim (1/(2*T)) * integral(-T..T) \|phi(w)\|**2 dw` |
| 1049 | `88fa5298` | `Row` | `Cramer-Wold device` | `X_n -> X in distribution in R**d iff a.X_n -> a.X for all a in R**d (characteristic functions in directions)` |
| 1050 | `7db7bd5f` | `Row` | `Levy continuity theorem` | `phi_n -> phi pointwise with phi continuous at 0 implies X_n -> X in law` |
| 1051 | `14b9ae51` | `Row` | `central limit theorem (iid, mean 0, variance sigma**2)` | `phi_(S_n/(sigma*sqrt(n)))(w) = phi(w/(sigma*sqrt(n)))**n -> e**(-w**2/2)` |
| 1052 | `1664540b` | `Row` | `Berry-Esseen bound` | `sup_x \|F_n(x) - Phi(x)\| <= C*E\|X\|**3 / (sigma**3*sqrt(n)), with C < 0.4748` |
| 1053 | `3c1c7653` | `Row` | `Esseen smoothing inequality` | `sup_x \|F(x) - G(x)\| <= (1/pi)*integral(-T..T) \|phi_F - phi_G\|/\|w\| dw + 24*sup\|G'\|/(pi*T)` |
| 1054 | `03e51dfb` | `Row` | `Bochner characterization` | `phi is a characteristic function iff continuous, phi(0) = 1, positive-definite: sum_(j,k) c_j*conj(c_k)*phi(w_j - w_k) >= 0` |
| 1055 | `396abe13` | `Row` | `Polya sufficient condition` | `phi(0) = 1, even, convex on (0, inf), decreasing, phi -> 0 at inf, then phi is a characteristic function` |
| 1056 | `606d2704` | `Row` | `non-characteristic example` | `e**(-\|w\|**alpha) is a characteristic function iff 0 < alpha <= 2` |
| 1057 | `668dcef9` | `Row` | `Marcinkiewicz theorem` | `exp(P(w)) with polynomial P is a characteristic function only if deg P <= 2 (Gaussian)` |
| 1058 | `6ca85100` | `Row` | `Cramer decomposition` | `if X + Y is Gaussian with X, Y independent then both X and Y are Gaussian` |
| 1059 | `cad37bd1` | `Row` | `Levy-Khintchine formula` | `infinitely divisible law iff phi(w) = exp(i*gamma*w - sigma**2*w**2/2 + integral_(R minus 0) (e**(i*w*x) - 1 - i*w*x*1_(\|x\| < 1)) nu(dx)), with nu a Levy measure integral min(1, x**2) nu(dx) < inf, sigma >= 0` |
| 1060 | `1c7e0025` | `Row` | `Levy-Khintchine, Kolmogorov form (finite variance)` | `ln phi(w) = i*gamma*w + integral (e**(i*w*x) - 1 - i*w*x)/x**2 dK(x), K a finite measure (K({0}) gives the Gaussian part)` |
| 1061 | `01a42402` | `Row` | `Levy-Khintchine, Levy process` | `E[e**(i*w*X_t)] = e**(t*psi(w)) with the same exponent psi; psi(w) = i*gamma*w - sigma**2*w**2/2 + integral (e**(i*w*x) - 1 - i*w*x*1_(\|x\| < 1)) nu(dx)` |
| 1062 | `4e1ae067` | `Row` | `Levy measure of the Gamma(alpha, beta) law` | `nu(dx) = alpha * x**(-1) * e**(-beta*x) dx on x > 0 (so phi = (1 - i*w/beta)**(-alpha))` |
| 1063 | `67ead1d4` | `Row` | `Levy measure of the Cauchy(0, gamma) law` | `nu(dx) = (gamma/pi) * dx/x**2, sigma = 0` |
| 1064 | `37e21435` | `Row` | `Levy measure of alpha-stable laws` | `nu(dx) = (c_+ * 1_(x > 0) + c_- * 1_(x < 0)) * \|x\|**(-1 - alpha) dx, 0 < alpha < 2` |
| 1065 | `853b8ad4` | `Row` | `Levy measure of the Poisson(lambda) law` | `nu = lambda * delta_1 with gamma = 0 (the jump at 1 lies outside the truncation \|x\| < 1, so no compensator)` |
| 1066 | `397897fc` | `Row` | `Levy measure of the Laplace(0, b) law (symmetric variance gamma)` | `nu(dx) = e**(-\|x\|/b) / \|x\| dx` |
| 1067 | `4c7b3e11` | `Row` | `self-decomposable laws` | `phi(w) = phi(c*w) * phi_c(w) for every 0 < c < 1 with phi_c a characteristic function (Levy measure has density k(x)/\|x\| with k monotone on each half-line)` |
| 1068 | `aad413f5` | `Row` | `Gaussian processes and white noise` | `white noise W has covariance functional E[<W, f> <W, g>] = <f, g>, Fourier phi(f) = e**(-\|\|f\|\|_2**2/2)` |


#### P06.C12 Fourier series on the circle and torus (period 2*pi unless stated; c_k = (1/(2*pi)) integral(-pi..pi) f(t) e**(-i*k*t) dt, f ~ sum_k c_k e**(i*k*t))  (leaves 1069..1146, 78 leaves)

| ord | key | kind | expression | series / coefficients / result |
|---:|:---|:---|:---|:---|
| | | | **Coefficient forms and identities** | |
| 1069 | `98a114df` | `Row` | `real form` | `f ~ a_0/2 + sum_(k>=1) (a_k cos(k t) + b_k sin(k t)), a_k = (1/pi) integral f cos(k t) dt, b_k = (1/pi) integral f sin(k t) dt; a_k = c_k + c_(-k), b_k = i*(c_k - c_(-k))` |
| 1070 | `32749b02` | `Row` | `general period T` | `f ~ sum c_k e**(2*pi*i*k*t/T), c_k = (1/T) integral over a period of f(t) e**(-2*pi*i*k*t/T) dt; spectrum lines at w_k = 2*pi*k/T` |
| 1071 | `34a40d0b` | `Row` | `relation to the Fourier transform` | `c_k = (1/T) * F_T(2*pi*k/T) where F_T is the FT of one period (truncated to [0, T)); periodic f has FT 2*pi*sum_k c_k delta(w - 2*pi*k/T)` |
| 1072 | `6ffbfe7f` | `Row` | `Parseval (series)` | `(1/(2*pi)) integral(-pi..pi) \|f\|**2 dt = sum_k \|c_k\|**2 = \|a_0\|**2/4 + (1/2) sum_(k>=1) (a_k**2 + b_k**2)` |
| 1073 | `a0388720` | `Row` | `Bessel inequality` | `sum_k \|c_k\|**2 <= (1/(2*pi)) integral \|f\|**2, equality for all f in L**2 (completeness of the trigonometric system)` |
| 1074 | `cba28cbf` | `Row` | `Riesz-Fischer theorem` | `for every square-summable sequence (c_k) there is f in L**2 with those Fourier coefficients` |
| 1075 | `9851ee12` | `Row` | `convolution (circle)` | `(f * g)(t) = (1/(2*pi)) integral f(s) g(t - s) ds has coefficients c_k(f) * c_k(g); product f*g has coefficients (c(f) conv c(g))_k` |
| 1076 | `1532a81a` | `Row` | `differentiation` | `f' ~ sum i*k*c_k e**(i*k*t) for f absolutely continuous periodic with f' in L**2; coefficients of f'' are -k**2*c_k` |
| 1077 | `9fbda08d` | `Row` | `integration` | `if c_0 = 0 then F(t) = integral(0..t) f ~ C + sum_(k != 0) (c_k/(i*k)) e**(i*k*t), and the series converges uniformly` |
| 1078 | `c9bd98c3` | `Row` | `translation and modulation` | `f(t - a) -> e**(-i*k*a)*c_k; e**(i*m*t)*f(t) -> c_(k - m)` |
| 1079 | `f51d8813` | `Row` | `symmetry` | `f real -> c_(-k) = conj(c_k); f even -> sine terms vanish (b_k = 0), f odd -> cosine terms vanish (a_k = 0)` |
| 1080 | `a02224ec` | `Row` | `half-wave symmetry f(t + pi) = -f(t)` | `only odd harmonics appear (c_k = 0 for even k)` |
| 1081 | `47ca3f79` | `Row` | `quarter-wave symmetry (f odd and f(pi - t) = f(t))` | `f ~ sum_(k odd) b_k sin(k t) with b_k = (4/pi) integral(0..pi/2) f(t) sin(k t) dt; even harmonics vanish` |
| | | | **Coefficient decay and regularity** | |
| 1082 | `307913c5` | `Row` | `f in L**1` | `c_k -> 0 as \|k\| -> inf (Riemann-Lebesgue lemma on the circle)` |
| 1083 | `c433d0f6` | `Row` | `f of bounded variation` | `c_k = O(1/\|k\|)` |
| 1084 | `ad419bce` | `Row` | `f in C**m with f**(m) in L**1 (periodic)` | `c_k = o(\|k\|**(-m))` |
| 1085 | `2717bf02` | `Row` | `f absolutely continuous, f' in L**2` | `sum \|c_k\| <= \|c_0\| + sqrt(sum 1/k**2)*\|\|f'\|\|_2 < inf, so the series converges absolutely and uniformly (Bernstein theorem)` |
| 1086 | `4b18e082` | `Row` | `f Holder continuous of order a > 1/2` | `sum \|c_k\| < inf (Bernstein); Wiener algebra A(T) membership` |
| 1087 | `d9d351c3` | `Row` | `f analytic in the strip \|Im t\| < a` | `\|c_k\| <= C*e**(-a*\|k\|); conversely exponential decay gives analyticity in a strip` |
| 1088 | `d3b2f36f` | `Row` | `Sobolev regularity` | `f in H**s(T) iff sum (1 + k**2)**s * \|c_k\|**2 < inf; f in H**s with s > 1/2 is continuous` |
| | | | **Standard series (period 2*pi)** | |
| 1089 | `f86348cb` | `Row` | `square wave sign(sin t)` | `(4/pi) * sum_(k=1,3,5,...) sin(k t)/k` |
| 1090 | `efda77d3` | `Row` | `sawtooth f(t) = t on (-pi, pi)` | `2 * sum_(k>=1) (-1)**(k+1) * sin(k t)/k` |
| 1091 | `4d47d13b` | `Row` | `sawtooth f(t) = (pi - t)/2 on (0, 2*pi)` | `sum_(k>=1) sin(k t)/k` |
| 1092 | `aa9592dc` | `Row` | `triangle wave f(t) = \|t\| on [-pi, pi]` | `pi/2 - (4/pi) * sum_(k=1,3,5,...) cos(k t)/k**2` |
| 1093 | `b3b9d6ef` | `Row` | `parabola f(t) = t**2 on [-pi, pi]` | `pi**2/3 + 4 * sum_(k>=1) (-1)**k * cos(k t)/k**2` |
| 1094 | `141b1dd4` | `Row` | `t**3 - pi**2*t on [-pi, pi]` | `12 * sum_(k>=1) (-1)**k * sin(k t)/k**3` |
| 1095 | `6a2cfc29` | `Row` | `full-wave rectified \|sin t\|` | `2/pi - (4/pi) * sum_(k>=1) cos(2*k*t)/(4*k**2 - 1)` |
| 1096 | `1e689cc2` | `Row` | `full-wave rectified \|cos t\|` | `2/pi + (4/pi) * sum_(k>=1) (-1)**(k+1) * cos(2*k*t)/(4*k**2 - 1)` |
| 1097 | `e1274286` | `Row` | `half-wave rectified max(sin t, 0)` | `1/pi + (1/2)*sin t - (2/pi) * sum_(k>=1) cos(2*k*t)/(4*k**2 - 1)` |
| 1098 | `dd5e129f` | `Row` | `e**(a*t) on (-pi, pi) (a real)` | `c_k = sinh(a*pi) * (-1)**k / (pi*(a - i*k)); e**(a*t) = (sinh(a*pi)/pi) * sum_k (-1)**k * e**(i*k*t)/(a - i*k)` |
| 1099 | `04079ab2` | `Row` | `cosh(a*t) on [-pi, pi] (a != 0)` | `sinh(a*pi)/(a*pi) + (2*a*sinh(a*pi)/pi) * sum_(k>=1) (-1)**k * cos(k t)/(a**2 + k**2)` |
| 1100 | `7071fb72` | `Row` | `sinh(a*t) on (-pi, pi)` | `(2*sinh(a*pi)/pi) * sum_(k>=1) (-1)**(k+1) * k*sin(k t)/(a**2 + k**2)` |
| 1101 | `60478b5a` | `Row` | `cos(a*t) on [-pi, pi] (a not an integer)` | `sin(a*pi)/(a*pi) + (2*a*sin(a*pi)/pi) * sum_(k>=1) (-1)**k * cos(k t)/(a**2 - k**2)` |
| 1102 | `4ac3f03b` | `Row` | `pulse train: 1 for \|t\| < tau/2 in period T` | `c_k = (tau/T) * sin(pi*k*tau/T)/(pi*k*tau/T)` |
| 1103 | `4fa0c732` | `Row` | `Dirac comb of period 2*pi` | `(1/(2*pi)) * sum_k e**(i*k*t) (c_k = 1/(2*pi))` |
| 1104 | `12e928a1` | `Row` | `Poisson kernel P_r(t) = (1 - r**2)/(1 - 2*r*cos t + r**2)` | `sum_k r**\|k\| * e**(i*k*t) (0 <= r < 1)` |
| 1105 | `cbabc4b5` | `Row` | `Dirichlet kernel D_N(t) = sin((N + 1/2) t)/sin(t/2)` | `sum_(k=-N..N) e**(i*k*t)` |
| 1106 | `f1db7bb6` | `Row` | `Fejer kernel F_N(t) = (1/N) * (sin(N*t/2)/sin(t/2))**2` | `sum_(k=-(N-1)..N-1) (1 - \|k\|/N) * e**(i*k*t) (non-negative, mean 1)` |
| 1107 | `7a7080dc` | `Row` | `conjugate Dirichlet kernel` | `(cos(t/2) - cos((N + 1/2) t)) / (2*sin(t/2)) = sum_(k=1..N) sin(k t)` |
| 1108 | `3d868a9a` | `Row` | `cot(t/2)/2 conjugate Poisson kernel` | `(1/2)*cot(t/2) = sum_(k>=1) sin(k t) (Abel sense); Q_r(t) = 2*r*sin(t)/(1 - 2*r*cos t + r**2) = 2*sum_(k>=1) r**k * sin(k t)` |
| 1109 | `e1c3468f` | `Row` | `Weierstrass (Gauss) kernel / heat kernel on circle` | `sum_k e**(-k**2*s) * e**(i*k*t) = theta function; solves u_s = u_tt, u(0) = delta` |
| 1110 | `de342aed` | `Row` | `ln\|2*sin(t/2)\|` | `-sum_(k>=1) cos(k t)/k` |
| 1111 | `108f9ef8` | `Row` | `-ln(1 - r*e**(i*t))` | `sum_(k>=1) r**k * e**(i*k*t)/k (\|r\| <= 1, r*e**(i*t) != 1)` |
| | | | **Series values and sums from Fourier series** | |
| 1112 | `12927b83` | `Row` | `t**2 at t = pi (Basel problem)` | `sum_(k>=1) 1/k**2 = pi**2/6` |
| 1113 | `3e570774` | `Row` | `sawtooth at t = pi/2 (Leibniz)` | `1 - 1/3 + 1/5 - ... = pi/4` |
| 1114 | `de2f17c1` | `Row` | `triangle at t = 0` | `sum_(k odd) 1/k**2 = pi**2/8` |
| 1115 | `128f40f3` | `Row` | `t**2 at t = 0` | `sum_(k>=1) (-1)**(k+1)/k**2 = pi**2/12` |
| 1116 | `add67118` | `Row` | `Parseval for t**2` | `sum_(k>=1) 1/k**4 = pi**4/90` |
| 1117 | `a54ca36c` | `Row` | `Parseval for the triangle wave` | `sum_(k odd) 1/k**4 = pi**4/96` |
| 1118 | `d636fb00` | `Row` | `Parseval for the sawtooth t` | `sum_(k>=1) 1/k**2 = pi**2/6 (second derivation)` |
| 1119 | `48831245` | `Row` | `cosh(a*t) at t = pi` | `sum_(k>=1) 1/(a**2 + k**2) = (pi*a*coth(pi*a) - 1)/(2*a**2)` |
| 1120 | `62fb1bc5` | `Row` | `cos(a*t) at t = pi` | `pi*cot(pi*a) = 1/a + sum_(k>=1) 2*a/(a**2 - k**2) (partial fractions of the cotangent)` |
| 1121 | `c6179c06` | `Row` | `parabola t**3 - pi**2*t at t = pi/2` | `sum_(k>=0) (-1)**k/(2*k + 1)**3 = pi**3/32` |
| | | | **Convergence theory** | |
| 1122 | `86207f5e` | `Row` | `Dirichlet-Jordan theorem` | `f of bounded variation near t -> S_N f(t) -> (f(t+) + f(t-))/2; uniform on closed intervals of continuity` |
| 1123 | `c1277abf` | `Row` | `Dini test` | `integral(0..delta) \|f(t + u) + f(t - u) - 2*s\|/u du < inf -> S_N f(t) -> s` |
| 1124 | `f734ec38` | `Row` | `Lipschitz / Holder test` | `f Holder continuous at t of any order > 0 -> S_N f(t) -> f(t)` |
| 1125 | `398b91f2` | `Row` | `du Bois-Reymond` | `there are continuous functions whose Fourier series diverge at a point (Lebesgue constants unbounded)` |
| 1126 | `b9c5f7d4` | `Row` | `Lebesgue constants` | `L_N = (1/(2*pi)) integral \|D_N\| = (4/pi**2) * ln N + O(1); \|\|S_N f\|\|_inf <= L_N \|\|f\|\|_inf is sharp` |
| 1127 | `e0b63b44` | `Row` | `Kolmogorov example` | `there is f in L**1(T) whose Fourier series diverges almost everywhere (indeed everywhere, Kolmogorov 1926)` |
| 1128 | `e8de1e04` | `Row` | `Carleson-Hunt theorem` | `f in L**p(T), 1 < p <= inf (in particular L**2) -> S_N f(t) -> f(t) almost everywhere; maximal inequality \|\|sup_N \|S_N f\|\|\|_p <= C_p \|\|f\|\|_p` |
| 1129 | `ba2596ce` | `Row` | `Riesz theorem (L**p convergence)` | `f in L**p(T), 1 < p < inf -> \|\|S_N f - f\|\|_p -> 0; fails for p = 1 and p = inf` |
| 1130 | `e234ac5b` | `Row` | `Fejer theorem` | `f continuous -> sigma_N f = F_N * f -> f uniformly (Cesaro (C,1) means: sigma_N f = (1/N) sum_(n<N) S_n f); at a jump sigma_N f(t) -> (f(t+) + f(t-))/2` |
| 1131 | `733c1777` | `Row` | `Cesaro (C,1) mean in coefficients` | `sigma_N f = sum_(\|k\| < N) (1 - \|k\|/N) c_k e**(i*k*t); non-negative kernel, no Gibbs overshoot` |
| 1132 | `39b43d84` | `Row` | `Abel-Poisson summation` | `A_r f(t) = sum r**\|k\| c_k e**(i*k*t) = P_r * f -> f at every Lebesgue point as r -> 1-; harmonic extension to the unit disc` |
| 1133 | `f377677d` | `Row` | `Riesz means (order delta)` | `R_N**delta f = sum_(\|k\| < N) (1 - \|k\|/N)**delta c_k e**(i*k*t); positive kernel for delta >= 1` |
| 1134 | `193a4378` | `Row` | `de la Vallee-Poussin means` | `V_N f = 2*sigma_(2N) f - sigma_N f: trigonometric polynomial of degree 2N - 1 reproducing polynomials of degree <= N, uniformly bounded (norm <= 3)` |
| 1135 | `8543e403` | `Row` | `Gibbs phenomenon` | `at a jump of size J the partial sums S_N overshoot by J*(Si(pi)/pi - 1/2) = 0.0895*J (about 9 percent of the jump) on each side, not decreasing with N; overshoot position pi/(N + 1/2) from the jump` |
| 1136 | `8dd8201a` | `Row` | `Gibbs constant` | `(2/pi)*Si(pi) = 1.17898 (peak of partial sums of the sign(sin t) square wave of height 1)` |
| 1137 | `faea9d5e` | `Row` | `Lanczos sigma factors` | `multiply c_k by sin(pi*k/N)/(pi*k/N) (k < N): replaces the sharp truncation by a smoothed one and strongly reduces Gibbs ringing at the cost of a wider transition` |
| 1138 | `894c3c1d` | `Row` | `Wirtinger inequality` | `f periodic C**1, integral f = 0 -> integral f**2 <= integral f'**2 (equality for a*cos t + b*sin t); proved by Parseval` |
| 1139 | `6ff2c55b` | `Row` | `isoperimetric inequality (Hurwitz proof)` | `L**2 >= 4*pi*A for a closed planar curve of length L and area A, with equality iff a circle` |
| 1140 | `7daffc49` | `Row` | `Weyl equidistribution criterion` | `(x_n) equidistributed mod 1 iff (1/N) sum_(n<=N) e**(2*pi*i*h*x_n) -> 0 for all integers h != 0` |
| 1141 | `306d0667` | `Row` | `heat equation on the circle` | `u_t = alpha*u_xx, u(0) = sum c_k e**(i*k*x) -> u(t, x) = sum c_k * e**(-alpha*k**2*t) * e**(i*k*x)` |
| 1142 | `86ab7968` | `Row` | `wave equation on [0, L] (Dirichlet)` | `u(t, x) = sum_(k>=1) (A_k cos(k*pi*c*t/L) + B_k sin(k*pi*c*t/L)) sin(k*pi*x/L) with A_k, B_k from the initial data sine coefficients` |
| 1143 | `c2c03e54` | `Row` | `Laplace equation in the unit disc` | `u(r, theta) = sum c_k r**\|k\| e**(i*k*theta) = (P_r * f)(theta) (Poisson integral formula)` |
| 1144 | `8ea05b46` | `Row` | `half-range expansions on (0, L)` | `even extension: cosine series a_k = (2/L) integral(0..L) f cos(k*pi*t/L) dt; odd extension: sine series b_k = (2/L) integral(0..L) f sin(k*pi*t/L) dt` |
| 1145 | `3d4468d8` | `Row` | `torus T**n` | `f ~ sum_(k in Z**n) c_k e**(i*k.x), c_k = (2*pi)**(-n) integral f e**(-i*k.x) dx; Parseval sum \|c_k\|**2 = mean of \|f\|**2; square (cubic) partial sums have Dirichlet kernel prod_j D_N(x_j); spherical partial sums can diverge (Fefferman ball multiplier)` |
| 1146 | `42a39951` | `Row` | `Fourier series on the circle group` | `characters e_k(t) = e**(i*k*t), dual group Z; Pontryagin duality T <-> Z` |


#### P06.C13 Discrete-time Fourier transform (DTFT, X(w) = sum_n x[n] e**(-i*w*n), 2*pi-periodic)  (leaves 1147..1183, 37 leaves)

| ord | key | kind | expression | DTFT / result |
|---:|:---|:---|:---|:---|
| | | | **Pairs** | |
| 1147 | `a0cb7b44` | `Row` | `delta[n - n0]` | `e**(-i*w*n0)` |
| 1148 | `8c8dec66` | `Row` | `1 (all n)` | `2*pi * sum_k delta(w - 2*pi*k)` |
| 1149 | `d1d72f93` | `Row` | `e**(i*w0*n)` | `2*pi * sum_k delta(w - w0 - 2*pi*k)` |
| 1150 | `c3afcd92` | `Row` | `cos(w0*n)` | `pi * sum_k (delta(w - w0 - 2*pi*k) + delta(w + w0 - 2*pi*k))` |
| 1151 | `88bea58c` | `Row` | `a**n * u[n] (\|a\| < 1)` | `1/(1 - a*e**(-i*w))` |
| 1152 | `525e9ab2` | `Row` | `-a**n * u[-n-1] (\|a\| > 1)` | `1/(1 - a*e**(-i*w)) (same expression, different region of convergence)` |
| 1153 | `0e7caaf5` | `Row` | `a**\|n\| (\|a\| < 1)` | `(1 - a**2)/(1 - 2*a*cos(w) + a**2)` |
| 1154 | `aadb58c1` | `Row` | `(n + 1) * a**n * u[n] (\|a\| < 1)` | `1/(1 - a*e**(-i*w))**2` |
| 1155 | `47046dc0` | `Row` | `n * a**n * u[n] (\|a\| < 1)` | `a*e**(-i*w)/(1 - a*e**(-i*w))**2` |
| 1156 | `e7411613` | `Row` | `r**n * cos(w0*n) * u[n] (\|r\| < 1)` | `(1 - r*cos(w0)*e**(-i*w)) / (1 - 2*r*cos(w0)*e**(-i*w) + r**2*e**(-2*i*w))` |
| 1157 | `d19796b6` | `Row` | `r**n * sin(w0*n) * u[n] (\|r\| < 1)` | `r*sin(w0)*e**(-i*w) / (1 - 2*r*cos(w0)*e**(-i*w) + r**2*e**(-2*i*w))` |
| 1158 | `03b7b2d7` | `Row` | `u[n] (unit step)` | `1/(1 - e**(-i*w)) + pi * sum_k delta(w - 2*pi*k)` |
| 1159 | `6b4bc4d5` | `Row` | `rect: 1 for \|n\| <= M` | `sin((2*M + 1)*w/2) / sin(w/2) (Dirichlet kernel)` |
| 1160 | `813b73e4` | `Row` | `rect: 1 for 0 <= n < N` | `e**(-i*w*(N-1)/2) * sin(N*w/2)/sin(w/2)` |
| 1161 | `8a63b14a` | `Row` | `triangle (Bartlett) 1 - \|n\|/M for \|n\| < M` | `(1/M) * (sin(M*w/2)/sin(w/2))**2` |
| 1162 | `e569e39e` | `Row` | `sin(w_c*n)/(pi*n) (ideal low-pass impulse response, w_c < pi)` | `1 for \|w\| < w_c, 0 for w_c < \|w\| <= pi (periodic extension)` |
| 1163 | `8be40767` | `Row` | `ideal discrete Hilbert transformer h[n] = 2/(pi*n) for odd n, 0 for even n` | `-i*sign(w) on (-pi, pi)` |
| 1164 | `734f3c17` | `Row` | `Hann window 0.5 - 0.5*cos(2*pi*n/N) on 0 <= n < N` | `0.5*D(w) - 0.25*(D(w - 2*pi/N) + D(w + 2*pi/N)), D the length-N Dirichlet kernel with linear phase` |
| 1165 | `363c0b89` | `Row` | `x[n] = (-1)**n` | `2*pi * sum_k delta(w - pi - 2*pi*k)` |
| | | | **Properties** | |
| 1166 | `3f7b70d0` | `Row` | `time shift` | `x[n - n0] -> e**(-i*w*n0)*X(w)` |
| 1167 | `c25ff70b` | `Row` | `frequency shift` | `e**(i*w0*n)*x[n] -> X(w - w0)` |
| 1168 | `6666b97e` | `Row` | `time reversal` | `x[-n] -> X(-w)` |
| 1169 | `1318f794` | `Row` | `conjugation` | `conj(x[n]) -> conj(X(-w))` |
| 1170 | `864bffe1` | `Row` | `differentiation in frequency` | `n*x[n] -> i*dX/dw` |
| 1171 | `a0431c52` | `Row` | `accumulation` | `sum_(k<=n) x[k] -> X(w)/(1 - e**(-i*w)) + pi*X(0)*sum_k delta(w - 2*pi*k)` |
| 1172 | `acf6ae43` | `Row` | `convolution theorem` | `(x * y)[n] -> X(w)*Y(w)` |
| 1173 | `6416fa45` | `Row` | `multiplication theorem` | `x[n]*y[n] -> (1/(2*pi)) * integral(-pi..pi) X(theta)*Y(w - theta) dtheta (periodic convolution)` |
| 1174 | `12031283` | `Row` | `Parseval` | `sum_n \|x[n]\|**2 = (1/(2*pi)) * integral(-pi..pi) \|X(w)\|**2 dw` |
| 1175 | `190da894` | `Row` | `upsampling (zero insertion) by L` | `x[n/L] if L divides n else 0 -> X(L*w)` |
| 1176 | `e4b54f40` | `Row` | `downsampling by M` | `y[n] = x[M*n] -> (1/M) * sum_(m=0..M-1) X((w - 2*pi*m)/M) (aliasing)` |
| 1177 | `6309df0a` | `Row` | `symmetry for real x` | `X(-w) = conj(X(w)); \|X\| even, arg X odd` |
| 1178 | `491855cb` | `Row` | `group delay` | `tau(w) = -d(arg X(w))/dw; linear phase X = A(w)*e**(-i*w*(N-1)/2) with real A gives constant delay (N-1)/2 samples` |
| 1179 | `6925e60a` | `Row` | `z-transform on the unit circle` | `X(e**(i*w)) = X(z) at z = e**(i*w), valid if the region of convergence contains \|z\| = 1` |
| 1180 | `a35d77db` | `Row` | `sampling of a continuous signal x[n] = x_c(n*T)` | `X(e**(i*w*T)) = (1/T) * sum_k X_c(w - 2*pi*k/T) (Poisson summation)` |
| 1181 | `7d4a7442` | `Row` | `inversion` | `x[n] = (1/(2*pi)) * integral(-pi..pi) X(w) e**(i*w*n) dw` |
| 1182 | `a23a56b3` | `Row` | `existence` | `x in l**1 -> X continuous; x in l**2 -> X in L**2(-pi, pi) (Parseval, Riesz-Fischer)` |
| 1183 | `8e631a5a` | `Row` | `linear-phase FIR types (length M + 1)` | `type I: symmetric, M even; type II: symmetric, M odd (zero at w = pi); type III: antisymmetric, M even (zeros at w = 0, pi); type IV: antisymmetric, M odd (zero at w = 0)` |


#### P06.C14 Discrete Fourier transform (DFT, X[k] = sum_(n=0..N-1) x[n] W**(k*n), W = e**(-2*pi*i/N)) pairs and properties  (leaves 1184..1223, 40 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1184 | `4ee08dc7` | `Row` | `delta[n]` | `X[k] = 1` |
| 1185 | `340ca71c` | `Row` | `1` | `X[k] = N*delta[k]` |
| 1186 | `a2001e65` | `Row` | `e**(2*pi*i*k0*n/N)` | `N*delta[k - k0]` |
| 1187 | `260b3855` | `Row` | `A*cos(2*pi*k0*n/N) (integer k0, 0 < k0 < N/2)` | `(N*A/2) * (delta[k - k0] + delta[k - (N - k0)])` |
| 1188 | `28f8be6c` | `Row` | `A*sin(2*pi*k0*n/N)` | `(N*A/(2*i)) * (delta[k - k0] - delta[k - (N - k0)])` |
| 1189 | `7b92dd62` | `Row` | `a**n (a complex)` | `(1 - a**N)/(1 - a*W**k)` |
| 1190 | `d1a5b08a` | `Row` | `ramp x[n] = n` | `N*(-1/2 + (i/2)*cot(pi*k/N)) for k != 0; N*(N - 1)/2 for k = 0` |
| 1191 | `2dd9417f` | `Row` | `rectangular pulse of length L (1 for 0 <= n < L)` | `e**(-i*pi*k*(L - 1)/N) * sin(pi*k*L/N)/sin(pi*k/N) for k != 0; L for k = 0` |
| 1192 | `f53aa08e` | `Row` | `x[n] = (-1)**n (N even)` | `N*delta[k - N/2]` |
| 1193 | `68bd4b08` | `Row` | `periodic Hann w[n] = 0.5 - 0.5*cos(2*pi*n/N)` | `X[0] = N/2, X[1] = X[N-1] = -N/4, all other bins 0` |
| 1194 | `5b5dbb17` | `Row` | `periodic Hamming 0.54 - 0.46*cos(2*pi*n/N)` | `X[0] = 0.54*N, X[1] = X[N-1] = -0.23*N, other bins 0` |
| 1195 | `1d7e2c18` | `Row` | `Zadoff-Chu / quadratic chirp x[n] = e**(i*pi*n**2/N) (N even)` | `\|X[k]\| = sqrt(N) for all k (flat spectrum, constant amplitude, zero circular autocorrelation CAZAC)` |
| 1196 | `9998ca80` | `Row` | `Zadoff-Chu root u (N odd, gcd(u, N) = 1) x[n] = e**(-i*pi*u*n*(n + 1)/N)` | `constant amplitude and the DFT is again a Zadoff-Chu sequence times a unimodular constant` |
| 1197 | `aff13505` | `Row` | `quadratic Gauss sum sum_(n=0..N-1) e**(2*pi*i*n**2/N) (N >= 1)` | `sqrt(N)*(1 + i)*(1 + i**(-N))/2: equals (1 + i)*sqrt(N) for N = 0 mod 4, sqrt(N) for N = 1 mod 4, 0 for N = 2 mod 4, i*sqrt(N) for N = 3 mod 4 (Gauss)` |
| 1198 | `fc87a360` | `Row` | `linearity and periodicity` | `DFT is linear; X[k + N] = X[k]; x[n + N] = x[n] by definition of the periodic extension` |
| 1199 | `040a8aa4` | `Row` | `circular shift` | `x[(n - m) mod N] -> W**(k*m)*X[k]` |
| 1200 | `48da2a5b` | `Row` | `modulation` | `e**(2*pi*i*m*n/N)*x[n] -> X[(k - m) mod N]` |
| 1201 | `c6d50eea` | `Row` | `circular convolution` | `sum_m x[m]*y[(n - m) mod N] -> X[k]*Y[k]` |
| 1202 | `cecf56d4` | `Row` | `circular correlation` | `sum_m conj(x[m])*y[(m + n) mod N] -> conj(X[k])*Y[k]` |
| 1203 | `e548412c` | `Row` | `product` | `x[n]*y[n] -> (1/N) * (X circularly convolved with Y)[k]` |
| 1204 | `12031283` | `Row` | `Parseval` | `sum \|x[n]\|**2 = (1/N) * sum \|X[k]\|**2` |
| 1205 | `29d96396` | `Row` | `conjugate symmetry (real x)` | `X[N - k] = conj(X[k]); X[0] and X[N/2] (N even) real; N real numbers in, N/2 + 1 complex bins out` |
| 1206 | `0ec53c69` | `Row` | `even and odd real x` | `real even x[n] = x[N - n] -> real even X; real odd -> imaginary odd X` |
| 1207 | `6666b97e` | `Row` | `time reversal` | `x[(-n) mod N] -> X[(-k) mod N]` |
| 1208 | `0f5f4561` | `Row` | `duality` | `DFT{X}[n] = N * x[(-n) mod N]` |
| 1209 | `6df7cdb3` | `Row` | `DFT matrix F[k, n] = W**(k*n)` | `F*F^H = N*I (unitary up to sqrt(N)); F**2 = N*P with P the index-reversal permutation; F**4 = N**2*I` |
| 1210 | `f4690e1f` | `Row` | `spectrum of F/sqrt(N)` | `eigenvalues in {1, -1, -i, i}; multiplicities for N = 4m, 4m+1, 4m+2, 4m+3: (m+1, m, m, m-1), (m+1, m, m, m), (m+1, m+1, m, m), (m+1, m+1, m+1, m) for the eigenvalues (1, -1, -i, i)` |
| 1211 | `4db15cdb` | `Row` | `circulant matrix C with first column c` | `C = F**(-1) * diag(F c) * F; eigenvalues lambda_k = sum_n c[n] W**(k*n) with eigenvectors e**(2*pi*i*k*n/N)/sqrt(N); C*x = IDFT(DFT(c)*DFT(x))` |
| 1212 | `406d7ddc` | `Row` | `determinant and inverse of a circulant` | `det C = prod_k lambda_k; C**(-1) is circulant with spectrum 1/lambda_k if all lambda_k != 0` |
| 1213 | `e9a6811a` | `Row` | `Toeplitz matrix-vector product` | `embed an N x N Toeplitz matrix in a 2N x 2N circulant, product in O(N log N) via FFT` |
| 1214 | `d906f3a7` | `Row` | `Toeplitz asymptotics (Szego)` | `eigenvalues of N x N Hermitian Toeplitz T_N(a) are distributed like the symbol a(w) = sum t_k e**(i*k*w) as N -> inf` |
| 1215 | `8f71fef3` | `Row` | `zero-padding` | `appending zeros to length M > N gives X_M[k] = DTFT of the windowed signal at w = 2*pi*k/M: interpolation of the spectrum, no new information, resolution 2*pi/N unchanged` |
| 1216 | `04798ba3` | `Row` | `frequency resolution` | `bin spacing f_s/N; two tones resolved by a rectangular window when separated by more than about 1 bin (f_s/N) and by about 2 bins for Hann` |
| 1217 | `b1a82eed` | `Row` | `spectral leakage` | `a tone at non-integer bin k0 + delta spreads over all bins with magnitude \|sin(pi*delta)\|/\|sin(pi*(k - k0 - delta)/N)\| (times A/2 for amplitude A), rectangular window sidelobes decay 6 dB/octave` |
| 1218 | `61adec82` | `Row` | `coherent sampling` | `integer number of cycles in the record gives no leakage with a rectangular window (use N and f_0 with f_0*N/f_s integer)` |
| 1219 | `38a5b827` | `Row` | `picket-fence effect and scalloping` | `a tone between bins is underestimated by up to 3.92 dB (rectangular window), 1.42 dB (Hann), 0.01 dB (flat-top)` |
| 1220 | `b9e1c3bf` | `Row` | `frequency interpolation (parabolic / Jacobsen)` | `delta ~ Re[(X[k-1] - X[k+1]) / (2*X[k] - X[k-1] - X[k+1])] for the peak bin k (Jacobsen estimator, rectangular window)` |
| 1221 | `f4646caa` | `Row` | `time interpolation by zero-padding spectrum` | `inserting (L - 1)*N zeros in the middle of the spectrum (Nyquist bin split) and inverse transform yields band-limited interpolation by L` |
| 1222 | `bd833bd7` | `Row` | `2D DFT` | `X[u, v] = sum_(m=0..M-1) sum_(n=0..N-1) x[m, n] e**(-2*pi*i*(u*m/M + v*n/N)); separable: N 1D DFTs along rows and M along columns; BCCB matrices diagonalized` |
| 1223 | `b14f91be` | `Row` | `DFT of length N = N1*N2` | `index maps n = N2*n1 + n2, k = k1 + N1*k2 give X[k1 + N1*k2] = sum_(n2) W_N**(n2*k1) W_(N2)**(n2*k2) sum_(n1) x[N2*n1 + n2] W_(N1)**(n1*k1) (Cooley-Tukey decimation in time)` |


#### P06.C15 Fast Fourier transform algorithms and exact operation counts (N = transform length, complex data unless stated)  (leaves 1224..1260, 37 leaves)

| ord | key | kind | expression | cost / structure |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1224 | `83cea6ba` | `Row` | `direct DFT` | `N**2 complex multiplications and N*(N - 1) complex additions` |
| 1225 | `6070e007` | `Row` | `radix-2 decimation in time or frequency (N = 2**m)` | `(N/2)*log2(N) butterflies; N*log2(N) complex additions; (N/2)*log2(N) complex twiddle multiplications including multiplications by 1` |
| 1226 | `72956593` | `Row` | `radix-2: nontrivial multiplications` | `(N/2)*log2(N) - (N - 1) after dropping multiplications by W**0 = 1; (N/2)*(log2(N) - 3) + 2 after also dropping multiplications by +-1, +-i (N >= 4)` |
| 1227 | `6529b69e` | `Row` | `radix-2 real operation count` | `about 5*N*log2(N) real flops (10 per butterfly: complex multiply 6 flops + two complex adds 4 flops)` |
| 1228 | `d7773f21` | `Row` | `radix-4 (N = 4**m)` | `about 3/8*N*log2(N) complex multiplications (25 percent fewer than radix-2) and about 4.25*N*log2(N) real flops` |
| 1229 | `80567d5f` | `Row` | `split-radix (N = 2**m)` | `exactly 4*N*log2(N) - 6*N + 8 real additions plus multiplications (N >= 2), the classical lowest count for powers of two` |
| 1230 | `cfbee104` | `Row` | `Johnson-Frigo modified split-radix (2007)` | `about (34/9)*N*log2(N) real flops by rescaling the twiddle factors, improving the split-radix 4*N*log2(N) leading term` |
| 1231 | `0af28ff1` | `Row` | `radix-2**2, radix-2**3 (single-path delay feedback)` | `same multiplication count as radix-4 / radix-8 with radix-2 butterflies; common in hardware pipelines` |
| 1232 | `8b4b8173` | `Row` | `mixed radix N = N1*N2 (Cooley-Tukey)` | `N1 DFTs of length N2, N twiddle multiplications, N2 DFTs of length N1: about N*(N1 + N2 + 1) complex multiplications with naive sub-DFTs` |
| 1233 | `ef0868ee` | `Row` | `Good-Thomas prime-factor algorithm (gcd(N1, N2) = 1)` | `index maps n = (N2*n1 + N1*n2) mod N, k via the Chinese remainder theorem: a true 2D DFT N1 x N2 with no twiddle factors` |
| 1234 | `a999056a` | `Row` | `Winograd Fourier transform algorithm (WFTA)` | `nests Winograd short-N modules (N = 2, 3, 4, 5, 7, 8, 9, 16) over coprime factors; minimizes multiplications at the cost of more additions and irregular structure` |
| 1235 | `b1e04462` | `Row` | `Rader algorithm (N prime p)` | `X[g**(-q)] = x[0] + sum_(r=0..p-2) x[g**r]*W**(g**(r - q)): a cyclic convolution of length p - 1 (g primitive root mod p), done by FFTs of length p - 1 or zero-padded to length >= 2*p - 3` |
| 1236 | `19dd252d` | `Row` | `Bluestein chirp-z algorithm (any N)` | `n*k = (n**2 + k**2 - (k - n)**2)/2 gives X[k] = W**(k**2/2) * sum_n (x[n]*W**(n**2/2)) * W**(-(k - n)**2/2); linear convolution via FFTs of size M >= 2*N - 1 (power of two): 2 FFTs of length M per transform (the chirp spectrum is precomputed) plus 2*N chirp multiplications, O(N*log N) for every N including primes` |
| 1237 | `320ed03c` | `Row` | `chirp z-transform (CZT)` | `X(z_k) = sum_n x[n]*z_k**(-n) with z_k = A*W0**(-k) for k = 0..K-1: K points on a spiral/arc computed by the same convolution trick, O((N + K)*log(N + K))` |
| 1238 | `8e4d7dde` | `Row` | `real-input FFT (packing)` | `form z[n] = x[2*n] + i*x[2*n + 1] (N/2 complex points), one length-N/2 complex FFT Z, then X[k] = (Z[k] + conj(Z[N/2 - k]))/2 - (i/2)*W**k*(Z[k] - conj(Z[N/2 - k])): half the cost of a complex FFT` |
| 1239 | `65fda63f` | `Row` | `two real sequences with one complex FFT` | `z = x1 + i*x2: X1[k] = (Z[k] + conj(Z[N - k]))/2, X2[k] = (Z[k] - conj(Z[N - k]))/(2*i)` |
| 1240 | `34e1fc08` | `Row` | `inverse FFT via forward FFT` | `IDFT(X) = (1/N)*conj(DFT(conj(X))), or swap real and imaginary parts before and after: IDFT(X) = (1/N)*swap(DFT(swap(X)))` |
| 1241 | `37b54574` | `Row` | `Stockham autosort and bit reversal` | `in-place radix-2 requires a bit-reversal permutation (N/2 swaps at most); Stockham algorithms avoid it using out-of-place ping-pong buffers` |
| 1242 | `1f58b3e2` | `Row` | `four-step and six-step FFT` | `N = N1*N2: column FFTs, twiddle, transpose, row FFTs (cache-friendly, good for large N and distributed memory; communication volume of 3 transposes in the six-step form)` |
| 1243 | `2da9621a` | `Row` | `2D and nD FFT` | `row-column method: cost N1*N2*(log2 N1 + log2 N2) = N1*N2*log2(N1*N2) times the 1D constant; vector-radix variants reduce multiplications by about 25 percent in 2D` |
| 1244 | `86c0ed6f` | `Row` | `pruned FFT` | `when only K outputs (or only L nonzero inputs) are needed: cost O(N*log K)` |
| 1245 | `f2ecc680` | `Row` | `fractional (Bailey-Swarztrauber) FFT` | `computes sum_n x[n]*e**(-2*pi*i*alpha*n*k) for any alpha by Bluestein convolution: O(N*log N)` |
| 1246 | `5e666bf6` | `Row` | `sparse FFT (Hassanieh-Indyk-Katabi-Price, sFFT)` | `for k-sparse spectra: O(k*log N) time for exactly sparse, O(k*log N*log(N/k)) for approximately sparse; hashing of frequencies into buckets with flat-window filters and spectrum permutation` |
| 1247 | `48c6c181` | `Row` | `FFAST / sparse-graph codes` | `k-sparse N-point DFT from O(k) samples and O(k*log k) operations with high probability (Pawar-Ramchandran)` |
| 1248 | `785a476d` | `Row` | `Type 1 NUFFT (nonuniform points to uniform modes)` | `f_k = sum_(j=1..M) c_j e**(-i*k*x_j), k = -N/2..N/2 - 1: O(N*log N + M*(log(1/eps))**d) work by gridding with a spreading kernel, FFT on an oversampled grid (sigma = 2) and deconvolution` |
| 1249 | `c4d619d6` | `Row` | `Type 2 NUFFT (uniform modes to nonuniform points)` | `c_j = sum_k f_k e**(i*k*x_j): adjoint of type 1, same complexity` |
| 1250 | `eecd2781` | `Row` | `Type 3 NUFFT (nonuniform to nonuniform)` | `f_k = sum_j c_j e**(i*s_k*x_j): O(M + N + (X*S)**d*log(X*S))` |
| 1251 | `b7b52449` | `Row` | `exponential-of-semicircle kernel (FINUFFT)` | `phi(z) = exp(beta*(sqrt(1 - z**2) - 1)) with width w = ceil(log10(1/eps)) + 1 points and beta = 2.3*w (about 1 digit per point of kernel width)` |
| 1252 | `c3e24a9f` | `Row` | `FFT rounding error` | `floating-point relative rms error O(eps*sqrt(log N)) (worst case O(eps*log N)) with accurate twiddle factors, versus O(eps*sqrt(N)) rms for direct summation of the DFT` |
| 1253 | `0ec5eb79` | `Row` | `FFT lower bounds` | `Omega(N*log N) known only for restricted models (Morgenstern 1973: linear algorithms with bounded multipliers); no superlinear lower bound known for general models; best upper bound O(N*log N)` |
| 1254 | `ee819a5e` | `Row` | `FFT-based linear convolution` | `for lengths L and M: choose FFT size N >= L + M - 1; 3 FFTs of size N and N pointwise products: cost about 3*(N/2)*log2(N) complex multiplications versus L*M direct; breakeven near min(L, M) ~ 30 to 100` |
| 1255 | `df54ee7a` | `Row` | `overlap-add` | `split input into blocks of length B, FFT size N >= B + M - 1; the M - 1 trailing samples of each block output are added to the next block's output; filter FFT precomputed` |
| 1256 | `a79a846a` | `Row` | `overlap-save` | `blocks of N input samples overlapping by M - 1; keep the last N - M + 1 outputs of each circular convolution (discard the first M - 1 aliased outputs)` |
| 1257 | `a63f1517` | `Row` | `optimal block size` | `minimizes N*log2(N)/(N - M + 1) per output sample: N ~ 4*M to 8*M for moderate M` |
| 1258 | `ff2c2310` | `Row` | `FFT multiplication of integers (Schonhage-Strassen)` | `multiplying n-digit integers in O(n*log n*log log n); Furer and Harvey-van der Hoeven reach O(n*log n)` |
| 1259 | `32f490bd` | `Row` | `polynomial multiplication via FFT` | `evaluate at the N-th roots of unity (N >= deg p + deg q + 1), multiply pointwise, interpolate: O(N*log N)` |
| 1260 | `ca9a9bfb` | `Row` | `number-theoretic transform (NTT)` | `DFT over Z/pZ with p = c*2**k + 1 and a primitive 2**k-th root of unity (for example p = 998244353 = 119*2**23 + 1, primitive root 3): exact convolution mod p in O(N*log N)` |


#### P06.C16 Poisson summation, sampling theory and compressed sensing  (leaves 1261..1291, 31 leaves)

| ord | key | kind | expression | formula / condition |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1261 | `3759be16` | `Row` | `Poisson summation (Schwartz or suitable decay f, f_hat)` | `sum_n f(n*T + t0) = (1/T) * sum_k F(2*pi*k/T) * e**(2*pi*i*k*t0/T) (convention A); in convention B: sum_n f(n) = sum_k f_hat(k)` |
| 1262 | `5d329b4d` | `Row` | `Poisson summation, Gaussian case (theta function)` | `sum_n e**(-pi*t*n**2) = t**(-1/2) * sum_k e**(-pi*k**2/t) (t > 0)` |
| 1263 | `572d9bbd` | `Row` | `Poisson summation, Lorentzian case` | `sum_n a/(a**2 + n**2) = pi * coth(pi*a) (a > 0)` |
| 1264 | `90a5e128` | `Row` | `Poisson summation, two-sided exponential` | `sum_n e**(-a*\|n\|) = coth(a/2) = (1 + e**(-a))/(1 - e**(-a))` |
| 1265 | `a81e9b39` | `Row` | `Poisson summation, triangle` | `sum_n tri(n/N) = N for integer N >= 1, equivalently N*sum_k sinc**2(N*k) = N (normalized sinc)` |
| 1266 | `118d25c8` | `Row` | `Shannon-Whittaker-Kotelnikov sampling theorem` | `f band-limited to \|w\| <= W (F = 0 outside, f in L**2): for T <= pi/W, f(t) = sum_n f(n*T) * sin(pi*(t - n*T)/T) / (pi*(t - n*T)/T) with convergence in L**2 and uniformly` |
| 1267 | `d500faac` | `Row` | `Nyquist rate` | `f_N = 2*B samples per second for a real signal with highest frequency B hertz; Nyquist frequency f_s/2 = B for sampling rate f_s` |
| 1268 | `648391f1` | `Row` | `Nyquist-Shannon with a spectral line at the band edge` | `sampling at exactly 2*B fails for sin(2*pi*B*t) (all samples zero); strict inequality f_s > 2*B is required in general` |
| 1269 | `55f894f9` | `Row` | `aliasing frequency map` | `a tone at f is observed at f_a = \|f - m*f_s\| with m = round(f/f_s); folding about f_s/2` |
| 1270 | `957e12d6` | `Row` | `aliasing in the spectrum` | `sampled spectrum X_s(w) = (1/T) * sum_k X(w - 2*pi*k/T); overlap if the spectrum extends beyond +-pi/T` |
| 1271 | `6282fd75` | `Row` | `aliasing error bound (Brown / Piranashvili)` | `\|f(t) - (sampling series)(t)\| <= (1/pi) * integral(\|w\| > pi/T) \|F(w)\| dw for f with absolutely integrable F` |
| 1272 | `12b72e57` | `Row` | `anti-aliasing and reconstruction filter` | `ideal low-pass H(w) = T*rect(w*T/(2*pi)); reconstruction kernel sinc(t/T); zero-order hold has H(w) = T*sinc(w*T/2)*e**(-i*w*T/2), droop 3.92 dB at f_s/2` |
| 1273 | `f26f1cd6` | `Row` | `oversampling` | `oversampling ratio OSR = f_s/(2*B); relaxes anti-alias filter transition band to (f_s - 2*B); quantization noise spread over f_s/2, in-band SQNR gain 3.01 dB per octave of OSR (0.5 bit)` |
| 1274 | `f30d746d` | `Row` | `ideal quantizer SQNR` | `SQNR = 6.02*B_bits + 1.76 dB for a full-scale sine and uniform B_bits quantizer` |
| 1275 | `fd19d81e` | `Row` | `sigma-delta noise shaping of order L` | `in-band quantization noise power falls as OSR**(-(2*L + 1)); SQNR improves by 6.02*L + 3.01 dB per doubling of the oversampling ratio (L-th order loop, ideal quantizer model)` |
| 1276 | `32cb7bfe` | `Row` | `bandpass sampling` | `band [f_L, f_H] with B = f_H - f_L is alias-free iff 2*f_H/n <= f_s <= 2*f_L/(n - 1) for an integer n with 1 <= n <= floor(f_H/B); minimum f_s = 2*f_H/floor(f_H/B)` |
| 1277 | `b45ee91c` | `Row` | `quadrature (I/Q) sampling` | `complex baseband signal of bandwidth B sampled at f_s >= B (complex samples), equivalent to 2*B real samples per second` |
| 1278 | `3d7ad29e` | `Row` | `Landau density theorem` | `a set Lambda of sampling for band-limited functions with spectrum in [-W, W] must have lower Beurling density D**-(Lambda) >= W/pi; sets of uniqueness need D**+ >= W/pi` |
| 1279 | `5d0e8157` | `Row` | `Kadec 1/4 theorem` | `if \|lambda_n - n\| <= L < 1/4 then {e**(i*lambda_n*t)} is a Riesz basis of L**2(-pi, pi); 1/4 is sharp (Ingham counterexample lambda_n = n - sign(n)/4)` |
| 1280 | `e7f8a581` | `Row` | `Papoulis generalized sampling` | `a band-limited signal is determined by samples of M independent linear filtered versions (channels) each at 1/M of the Nyquist rate; derivative sampling: f and f' at rate Nyquist/2: f(t) = sum_n [f(2*n*T) + (t - 2*n*T)*f'(2*n*T)] * sinc**2((t - 2*n*T)/(2*T))` |
| 1281 | `fbb0c568` | `Row` | `sampling of time-limited signals` | `f supported on [0, L]: spectrum samples at spacing 2*pi/L determine f (dual form of the sampling theorem)` |
| 1282 | `451676b4` | `Row` | `finite-rate-of-innovation sampling` | `signals with K Diracs (2*K degrees of freedom) are recovered from 2*K Fourier coefficients by annihilating filter / Prony methods (Vetterli-Marziliano-Blu)` |
| 1283 | `a5d7f2c6` | `Row` | `sampling jitter` | `rms timing jitter sigma_t limits SNR at input frequency f to -20*log10(2*pi*f*sigma_t) dB` |
| 1284 | `52600669` | `Row` | `restricted isometry property (RIP) of order k` | `(1 - delta_k)*\|\|x\|\|_2**2 <= \|\|A*x\|\|_2**2 <= (1 + delta_k)*\|\|x\|\|_2**2 for all k-sparse x` |
| 1285 | `a6bc29a6` | `Row` | `basis pursuit recovery` | `min \|\|x\|\|_1 subject to A*x = y recovers every k-sparse x if delta_(2*k) < sqrt(2) - 1 (Candes 2008)` |
| 1286 | `701ec232` | `Row` | `mutual coherence condition` | `mu(A) = max_(i != j) \|<a_i, a_j>\|/(\|\|a_i\|\| \|\|a_j\|\|); basis pursuit and OMP recover k-sparse x if k < (1 + 1/mu)/2; for the identity-Fourier pair mu = 1/sqrt(N)` |
| 1287 | `0b36a898` | `Row` | `random partial Fourier measurements` | `m >= C*k*log**4(N) random DFT samples give RIP (Rudelson-Vershynin; log factor improved by later work); Candes-Romberg-Tao: m ~ k*log N samples suffice for exact recovery with high probability` |
| 1288 | `f5d1b6ba` | `Row` | `Gaussian measurement bound` | `m >= C*k*log(N/k) rows with i.i.d. Gaussian entries give RIP with high probability` |
| 1289 | `84035fca` | `Row` | `Prony / annihilating filter` | `K complex exponentials sum_k c_k z_k**n are recovered from 2*K consecutive samples by solving a K x K Toeplitz system for the polynomial with roots z_k` |
| 1290 | `ff0c3ee6` | `Row` | `compressive spectral estimation` | `sparse spectra from far fewer than N samples: LASSO / basis pursuit denoising min \|\|x\|\|_1 + (1/(2*lambda))*\|\|y - A*x\|\|_2**2 with A = partial DFT` |
| 1291 | `1b662028` | `Row` | `Johnson-Lindenstrauss via Fourier` | `randomized Hadamard transform + subsampling (fast JL transform, Ailon-Chazelle) embeds n points in O(log n/eps**2) dimensions in O(d*log d) time` |


#### P06.C17 Time-frequency analysis (STFT, Gabor, Wigner, ambiguity, wavelets, fractional and linear canonical transforms, Zak transform, frames)  (leaves 1292..1328, 37 leaves)

| ord | key | kind | expression | definition / result |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1292 | `ec0b34b8` | `Row` | `STFT (window g)` | `V_g f(t, w) = integral f(s) conj(g(s - t)) e**(-i*w*s) ds; spectrogram \|V_g f\|**2` |
| 1293 | `3dbaac69` | `Row` | `STFT inversion` | `f(s) = (1/\|\|g\|\|_2**2) * (1/(2*pi)) * double integral V_g f(t, w) g(s - t) e**(i*w*s) dw dt` |
| 1294 | `fabc079e` | `Row` | `STFT Moyal / orthogonality formula` | `double integral V_g1 f1 * conj(V_g2 f2) dt dw = 2*pi * <f1, f2> * conj(<g1, g2>)` |
| 1295 | `c23817a7` | `Row` | `STFT of the Gaussian window` | `V_g f with g = e**(-t**2/2) is, up to a Gaussian factor, an entire function (Bargmann transform) of z = t + i*w` |
| 1296 | `73407a17` | `Row` | `Gabor limit` | `Delta_t * Delta_f >= 1/(4*pi) (equality for Gaussian); each Gabor atom occupies phase-space area >= 1/2 (in the (t, w) plane Delta_t*Delta_w >= 1/2)` |
| 1297 | `806fa099` | `Row` | `Gabor system G(g, a, b)` | `{e**(2*pi*i*m*b*t) g(t - n*a)}; a frame requires a*b <= 1; for a*b = 1 it can be an orthonormal basis (Gabor basis)` |
| 1298 | `93fb96ff` | `Row` | `frame definition` | `A*\|\|f\|\|**2 <= sum_k \|<f, g_k>\|**2 <= B*\|\|f\|\|**2; canonical dual frame S**(-1)*g_k with frame operator S` |
| 1299 | `6a035e49` | `Row` | `Balian-Low theorem` | `if G(g, a, b) with a*b = 1 is a Riesz basis of L**2(R) then (integral t**2 \|g\|**2) * (integral w**2 \|G\|**2) = inf: no well-localized orthonormal Gabor basis exists` |
| 1300 | `9ecb7675` | `Row` | `Wexler-Raz / Ron-Shen duality` | `gamma is a dual window of g for the lattice (a, b) iff <gamma, g_(m/b, n/a)> = (a*b) * delta_m * delta_n for the adjoint lattice (1/b, 1/a)` |
| 1301 | `47de6e62` | `Row` | `Janssen representation` | `Gabor frame operator S = (1/(a*b)) * sum_(m, n) <g, g_(m/b, n/a)> * pi(m/b, n/a)` |
| 1302 | `3f784e33` | `Row` | `Zak transform` | `Z_a f(t, w) = sqrt(a) * sum_k f(t + k*a) e**(-2*pi*i*k*w) (period a in t, 1 in w); quasi-periodic: Z f(t + a, w) = e**(2*pi*i*w) * Z f(t, w), Z f(t, w + 1) = Z f(t, w)` |
| 1303 | `197e1267` | `Row` | `Zak transform isometry` | `Z_a: L**2(R) -> L**2([0, a) x [0, 1)) unitary; Gabor system with a*b = 1 reduces to multiplication in the Zak domain` |
| 1304 | `455b4368` | `Row` | `Wigner-Ville distribution` | `W_f(t, w) = integral f(t + tau/2) conj(f(t - tau/2)) e**(-i*w*tau) dtau` |
| 1305 | `a62e1ee1` | `Row` | `WVD marginals (definition above)` | `(1/(2*pi)) * integral W_f(t, w) dw = \|f(t)\|**2; integral W_f(t, w) dt = \|F(w)\|**2; double integral W_f dt dw = 2*pi*\|\|f\|\|_2**2` |
| 1306 | `21442365` | `Row` | `WVD of f(t) = e**(-t**2/(2*sigma**2))` | `W(t, w) = 2*sigma*sqrt(pi) * e**(-t**2/sigma**2 - sigma**2*w**2) (positive); Hudson theorem: a pure-state Wigner distribution is non-negative iff f is a generalized (chirped) Gaussian` |
| 1307 | `f4e87ed0` | `Row` | `WVD of a linear chirp e**(i*a*t**2/2)` | `2*pi*delta(w - a*t): ideal localization on the instantaneous frequency line` |
| 1308 | `e73c1ff7` | `Row` | `WVD cross terms` | `for f = f1 + f2: W_f = W_f1 + W_f2 + 2*Re W_(f1, f2); cross terms oscillate midway between auto-terms (quadratic interference)` |
| 1309 | `8858d218` | `Row` | `Moyal formula (Wigner distribution as defined above)` | `double integral W_f(t, w) * conj(W_g(t, w)) dt dw = 2*pi * \|<f, g>\|**2` |
| 1310 | `939ce6fe` | `Row` | `ambiguity function` | `A_f(tau, nu) = integral f(t + tau/2) conj(f(t - tau/2)) e**(-i*nu*t) dt; W_f is the symplectic 2D Fourier transform of A_f` |
| 1311 | `14a3920b` | `Row` | `ambiguity function properties` | `\|A_f(tau, nu)\| <= A_f(0, 0) = \|\|f\|\|_2**2; A_f(-tau, -nu) = conj(A_f(tau, nu)); radar uncertainty: (1/(2*pi)) * double integral \|A_f\|**2 dtau dnu = \|\|f\|\|_2**4` |
| 1312 | `041b2d22` | `Row` | `Cohen class` | `C_f(t, w) = (1/(2*pi)) * triple integral e**(i*theta*(u - t) - i*tau*w) * phi(theta, tau) * f(u + tau/2) * conj(f(u - tau/2)) du dtau dtheta; kernel phi = 1: Wigner; Choi-Williams phi = exp(-theta**2*tau**2/sigma); Born-Jordan phi = sin(theta*tau/2)/(theta*tau/2); spectrogram: phi = ambiguity function of the window` |
| 1313 | `f7cc2a73` | `Row` | `spectrogram as smoothed Wigner` | `\|V_g f(t, w)\|**2 = (1/(2*pi)) * double integral W_f(u, v) * W_g(u - t, v - w) du dv` |
| 1314 | `1cc3e760` | `Row` | `continuous wavelet transform` | `W_psi f(a, b) = \|a\|**(-1/2) * integral f(t) conj(psi((t - b)/a)) dt; admissibility C_psi = integral \|Psi(w)\|**2/\|w\| dw < inf (implies Psi(0) = 0)` |
| 1315 | `c24c5039` | `Row` | `CWT reconstruction` | `f(t) = (1/C_psi) * double integral W_psi f(a, b) * \|a\|**(-1/2) * psi((t - b)/a) da db / a**2 (Calderon)` |
| 1316 | `e7826529` | `Row` | `CWT energy conservation (a in R minus 0)` | `double integral \|W_psi f(a, b)\|**2 da db/a**2 = C_psi * \|\|f\|\|_2**2 with C_psi = integral \|Psi(w)\|**2/\|w\| dw over all w (one-sided C_psi for a > 0 only)` |
| 1317 | `e1b4a88c` | `Row` | `Morlet wavelet` | `psi(t) = pi**(-1/4) * e**(i*w0*t) * e**(-t**2/2) (w0 >= 5 for approximate admissibility); center frequency w0/a at scale a` |
| 1318 | `21b27fa7` | `Row` | `Mexican hat wavelet` | `psi(t) = (2/(sqrt(3)*pi**(1/4))) * (1 - t**2) * e**(-t**2/2); Psi(w) proportional to w**2*e**(-w**2/2)` |
| 1319 | `47e8b2a9` | `Row` | `Haar wavelet (+1 on [0, 1/2), -1 on [1/2, 1))` | `Psi(w) = 4*i*e**(-i*w/2) * sin(w/4)**2 / w` |
| 1320 | `0719bea6` | `Row` | `Shannon wavelet` | `Psi(w) = e**(-i*w/2) for pi <= \|w\| < 2*pi, 0 otherwise; psi(t) = (sin(2*pi*(t - 1/2)) - sin(pi*(t - 1/2)))/(pi*(t - 1/2))` |
| 1321 | `83b72149` | `Row` | `multiresolution scaling relation` | `phi(t) = sqrt(2) * sum_k h[k]*phi(2*t - k); Phi(w) = H(w/2)*Phi(w/2)/sqrt(2) with H(w) = sum h[k] e**(-i*k*w); orthonormality: \|H(w)\|**2 + \|H(w + pi)\|**2 = 2` |
| 1322 | `20aeab42` | `Row` | `fractional Fourier transform (angle alpha)` | `F_alpha f(u) = sqrt((1 - i*cot(alpha))/(2*pi)) * integral f(t) * exp(i*(t**2 + u**2)*cot(alpha)/2 - i*u*t/sin(alpha)) dt; alpha = pi/2 is the Fourier transform (convention C)` |
| 1323 | `cfbf1593` | `Row` | `fractional Fourier transform properties` | `F_a * F_b = F_(a + b); F_0 = I; F_(2*pi) = I; F_pi f(t) = f(-t); eigenfunctions are Hermite-Gauss functions h_n with eigenvalue e**(-i*n*alpha); the Wigner distribution rotates by angle alpha in the (t, w) plane` |
| 1324 | `9efb41bb` | `Row` | `linear canonical transform (LCT) with (a, b; c, d), a*d - b*c = 1, b != 0` | `L f(u) = (1/sqrt(2*pi*i*b)) * integral f(t) exp((i/(2*b))*(a*t**2 - 2*u*t + d*u**2)) dt; composition law is matrix multiplication (metaplectic representation, up to a sign)` |
| 1325 | `76111bf2` | `Row` | `special cases of the LCT` | `(a, b; c, d) = (0, 1; -1, 0): Fourier transform (convention C, times the unimodular constant e**(-i*pi/4)); (cos(alpha), sin(alpha); -sin(alpha), cos(alpha)): fractional FT; (1, z; 0, 1): Fresnel transform (free-space propagation); (1, 0; c, 1): chirp multiplication (thin lens); (m, 0; 0, 1/m): scaling` |
| 1326 | `6b46c4c4` | `Row` | `ambiguity and Wigner under LCT` | `the Wigner distribution transforms covariantly: W_(L f)(u, v) = W_f(d*u - b*v, -c*u + a*v) (symplectic change of variables)` |
| 1327 | `07a44197` | `Row` | `Hermite-Gaussian modes in Gaussian optics` | `h_n(t) = H_n(t)*e**(-t**2/2) are eigenfunctions of every fractional FT; Laguerre-Gauss modes are the polar analog in 2D` |
| 1328 | `013b6321` | `Row` | `Kohn-Nirenberg and Weyl quantization` | `the Wigner distribution is the Weyl symbol of the rank-one operator f (x) conj(f); symbol calculus for pseudodifferential operators on phase space` |


#### P06.C18 Fourier analysis on groups and Boolean functions  (leaves 1329..1356, 28 leaves)

| ord | key | kind | expression | formula / condition |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1329 | `25a81266` | `Row` | `Pontryagin duality` | `for a locally compact abelian group G the dual G^ = Hom(G, T) is again locally compact abelian and G^^ is canonically isomorphic to G; Fourier transform f^(chi) = integral_G f(g) conj(chi(g)) dg` |
| 1330 | `179834af` | `Row` | `dual groups` | `R^ = R (characters e**(i*w*t)); T^ = Z; Z^ = T; (Z/N)^ = Z/N; (G x H)^ = G^ x H^; Q_p^ ~ Q_p; discrete G has compact dual` |
| 1331 | `b285e735` | `Row` | `Plancherel and inversion on G` | `with Haar measures dual-normalized: \|\|f\|\|_(L**2(G)) = \|\|f^\|\|_(L**2(G^)); f(g) = integral_(G^) f^(chi) chi(g) dchi` |
| 1332 | `aa55b91b` | `Row` | `convolution theorem on G` | `(f * h)^ = f^ * h^ for f, h in L**1(G); L**1(G) is a Banach algebra whose Gelfand spectrum is G^` |
| 1333 | `d4a60398` | `Row` | `Z/N` | `f^(k) = sum_n f(n) e**(-2*pi*i*k*n/N): the DFT; characters chi_k(n) = e**(2*pi*i*k*n/N)` |
| 1334 | `a75474ab` | `Row` | `Z/N1 x Z/N2 x ... x Z/Nr` | `f^(k) = sum_n f(n) e**(-2*pi*i*sum_j k_j*n_j/N_j): multidimensional DFT; by the Chinese remainder theorem Z/(N1*N2) ~ Z/N1 x Z/N2 when gcd(N1, N2) = 1 (Good-Thomas)` |
| 1335 | `c60fa5df` | `Row` | `Walsh-Hadamard transform on F_2**n` | `f^(u) = sum_(x) f(x) (-1)**(u.x); inverse f(x) = 2**(-n) * sum_u f^(u) (-1)**(u.x); Hadamard matrix H_(2**n) = H_2 tensor ... tensor H_2, H*H^T = 2**n*I` |
| 1336 | `409ad603` | `Row` | `fast Walsh-Hadamard transform` | `n*2**n additions/subtractions, no multiplications (butterfly (a, b) -> (a + b, a - b) per stage)` |
| 1337 | `ce1e6331` | `Row` | `Walsh functions` | `W_k(t) = prod_j r_j(t)**(k_j) over Rademacher functions r_j (k_j binary digits of the Gray-code index); orthonormal basis of L**2[0, 1], ordered by sequency (number of sign changes)` |
| 1338 | `e3d349a7` | `Row` | `bent functions` | `f: F_2**n -> F_2 (n even) is bent iff \|f^(u)\| = 2**(n/2) for every u in the +-1 form; maximal distance from affine functions (2**(n-1) - 2**(n/2 - 1))` |
| 1339 | `67b59c83` | `Row` | `Parseval for Boolean functions` | `for F: {-1, 1}**n -> R, E[F**2] = sum_S F^(S)**2, with F^(S) = E[F(x)*chi_S(x)], chi_S(x) = prod_(i in S) x_i` |
| 1340 | `9524fd78` | `Row` | `influence` | `Inf_i(F) = sum_(S contains i) F^(S)**2; total influence I(F) = sum_S \|S\|*F^(S)**2` |
| 1341 | `e01b9954` | `Row` | `noise stability` | `Stab_rho(F) = E[F(x)*F(y)] for rho-correlated x, y = sum_S rho**\|S\| * F^(S)**2` |
| 1342 | `6e76edc8` | `Row` | `Linial-Mansour-Nisan (LMN) theorem` | `AC**0 circuits of depth d and size M have Fourier weight above degree t at most 2*M*2**(-t**(1/d)/20) (Fourier concentration on low degree)` |
| 1343 | `b42c593e` | `Row` | `BLR linearity test` | `f: F_2**n -> F_2 accepted with probability 1/2 + (1/2) * sum_S f^(S)**3 (in +-1 form); acceptance 1 - eps implies f is eps-close to a linear function` |
| 1344 | `95b1e57e` | `Row` | `Kushilevitz-Mansour / Goldreich-Levin` | `find all Fourier coefficients of magnitude >= theta of a Boolean function using membership queries in poly(n, 1/theta) time` |
| 1345 | `57993e5b` | `Row` | `KKL theorem` | `a balanced Boolean function has an influence at least c*log(n)/n (Kahn-Kalai-Linial), through hypercontractivity of the noise operator` |
| 1346 | `01e7d500` | `Row` | `hypercontractive inequality (Bonami-Beckner)` | `for T_rho f = sum rho**\|S\| f^(S) chi_S: \|\|T_rho f\|\|_q <= \|\|f\|\|_p whenever rho <= sqrt((p - 1)/(q - 1)), 1 < p <= q` |
| 1347 | `30a8cf20` | `Row` | `non-abelian finite group G` | `irreducible unitary representations rho with dimensions d_rho; sum_rho d_rho**2 = \|G\|; number of irreps = number of conjugacy classes` |
| 1348 | `2a2e4587` | `Row` | `Fourier transform on a finite group` | `f^(rho) = sum_g f(g) rho(g) (matrix valued); inversion f(g) = (1/\|G\|) * sum_rho d_rho * tr(rho(g**(-1)) f^(rho)); Plancherel sum_g \|f(g)\|**2 = (1/\|G\|) * sum_rho d_rho * \|\|f^(rho)\|\|_HS**2` |
| 1349 | `62c13288` | `Row` | `convolution on a non-abelian group` | `(f * h)^(rho) = f^(rho)*h^(rho) (matrix product, order matters)` |
| 1350 | `5b78a129` | `Row` | `symmetric group S_n` | `irreducibles indexed by partitions lambda of n; dim by hook length formula d_lambda = n!/prod hooks; sum d_lambda**2 = n!; fast transforms O(n**2*n!) type (Clausen, Maslen-Rockmore)` |
| 1351 | `01075a62` | `Row` | `compact group (Peter-Weyl)` | `L**2(G) = direct sum over irreps of d_rho copies of V_rho (x) V_rho*; matrix coefficients form an orthogonal basis with norm**2 = 1/d_rho` |
| 1352 | `0937b769` | `Row` | `SO(3)` | `irreps D**l of dimension 2*l + 1 (Wigner D-matrices); f = sum_l (2*l + 1) tr(f^_l * D**l(g)) (up to normalization of Haar measure)` |
| 1353 | `adc65099` | `Row` | `sphere S**2` | `spherical harmonics Y_lm are the Fourier basis; f = sum f_lm Y_lm, f_lm = integral f conj(Y_lm); fast spherical harmonic transform (Driscoll-Healy) O(L**2*log**2 L) for bandlimit L` |
| 1354 | `2dab2d50` | `Row` | `Gauss sum over finite fields and Dirichlet characters` | `tau(chi) = sum_(a mod q) chi(a)*e**(2*pi*i*a/q); \|tau(chi)\| = sqrt(q) for primitive chi; Dirichlet characters are the Fourier basis of functions on (Z/q)*` |
| 1355 | `b18f7c92` | `Row` | `quantum Fourier transform on Z/N (N = 2**n)` | `QFT\|j> = N**(-1/2) sum_k e**(2*pi*i*j*k/N) \|k>; circuit of n Hadamards and n*(n - 1)/2 controlled-phase gates plus swaps: O(n**2) gates versus O(n*2**n) classical FFT` |
| 1356 | `1158d151` | `Row` | `Tate thesis` | `Fourier analysis on the adele group A_Q with local-global functional equation of zeta/L-functions as Poisson summation on A_Q / Q` |


#### P06.C19 Spectral estimation (power spectral density of stationary signals)  (leaves 1357..1377, 21 leaves)

| ord | key | kind | expression | definition / statistical properties |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1357 | `6dbb51ea` | `Row` | `periodogram` | `P(w) = \|sum_(n=0..N-1) x[n] e**(-i*w*n)\|**2 / N; E[P(w)] = (1/(2*pi)) * integral S(theta) F_N(w - theta) dtheta with F_N the Fejer kernel (biased, resolution about 2*pi/N)` |
| 1358 | `21be559d` | `Row` | `periodogram variance` | `var P(w) -> S(w)**2 for Gaussian x (w != 0, pi): the periodogram is not a consistent estimator; chi-squared with 2 degrees of freedom` |
| 1359 | `d095c2b0` | `Row` | `Bartlett method` | `average of K non-overlapping periodograms of length N/K: variance S(w)**2/K, resolution reduced by K` |
| 1360 | `67cd8d5d` | `Row` | `Welch method` | `overlapping windowed segments (typically 50 percent overlap with Hann): S_W(w) = (1/(K*U)) * sum_k \|sum_n w[n] x_k[n] e**(-i*w*n)\|**2 with U = sum w**2; variance about S**2/K_eff with K between the number of non-overlapping segments and twice that (overlapping segments are correlated)` |
| 1361 | `b288a832` | `Row` | `Blackman-Tukey correlogram` | `S_BT(w) = sum_(m=-M..M) w[m] r_hat[m] e**(-i*w*m), r_hat[m] the biased autocorrelation estimate (1/N) sum x[n+m] conj(x[n]); non-negative for a window with non-negative transform` |
| 1362 | `578aa446` | `Row` | `biased vs unbiased autocorrelation` | `biased r_hat has lag-N weights (N - \|m\|)/N, giving a positive semidefinite sequence and non-negative periodogram; the unbiased estimate may give negative spectrum estimates` |
| 1363 | `3d49890e` | `Row` | `Wiener-Khinchin (discrete)` | `S(w) = sum_m r[m] e**(-i*w*m) with r[m] = E[x[n + m] conj(x[n])]; P(w)/N-normalized periodogram equals the transform of the biased autocorrelation estimate` |
| 1364 | `068efbba` | `Row` | `Thomson multitaper` | `S_mt(w) = (1/K) * sum_(k=0..K-1) \|sum_n v_k[n] x[n] e**(-i*w*n)\|**2 with Slepian (DPSS) tapers v_k of time-half-bandwidth product NW, K <= 2*NW - 1; resolution 2*W, variance S**2/K, small bias from the energy outside the band` |
| 1365 | `5d110710` | `Row` | `DPSS / Slepian sequences` | `eigenvectors of the N x N matrix A[m, n] = sin(2*pi*W*(m - n))/(pi*(m - n)); eigenvalues lambda_k close to 1 for k < 2*N*W, falling to 0 beyond` |
| 1366 | `67623ec6` | `Row` | `parametric AR estimate` | `S(w) = sigma**2 / \|1 + sum_(k=1..p) a_k e**(-i*k*w)\|**2; coefficients from Yule-Walker equations R*a = -r (Toeplitz), Burg's maximum-entropy recursion (reflection coefficients \|k_m\| < 1), covariance or modified-covariance least squares` |
| 1367 | `d53aed90` | `Row` | `Capon (minimum variance)` | `S_C(w) = 1/(e(w)^H R**(-1) e(w)) with steering vector e(w) = (1, e**(i*w), ..., e**(i*(M-1)*w))` |
| 1368 | `d40c71ed` | `Row` | `MUSIC pseudospectrum` | `P(w) = 1/(e(w)^H E_n E_n^H e(w)) with E_n the noise-subspace eigenvectors of the covariance matrix; peaks at the p signal frequencies (super-resolution, M > p)` |
| 1369 | `42fe37b6` | `Row` | `ESPRIT` | `frequencies from the eigenvalues of Psi = (E_s1^H E_s1)**(-1) E_s1^H E_s2, the rotational invariance of the signal subspace between shifted submatrices: w_k = arg(eig_k(Psi))` |
| 1370 | `ba87bd08` | `Row` | `Pisarenko / minimum norm` | `frequencies from the roots on the unit circle of the polynomial built from the eigenvector of the smallest eigenvalue (Pisarenko) or minimum-norm noise-subspace vector` |
| 1371 | `56b3b427` | `Row` | `Cramer-Rao bound for one real sinusoid in white noise` | `var(omega_hat) >= 12*sigma**2 / (A**2 * N*(N**2 - 1)) (radians per sample, A amplitude, N samples; scales as N**(-3))` |
| 1372 | `0f3c8186` | `Row` | `Cramer-Rao bound for amplitude and phase` | `var(A_hat) >= 2*sigma**2/N; var(phi_hat) >= 4*sigma**2*(2*N - 1)/(A**2*N*(N + 1)) for the real sinusoid (frequency also unknown)` |
| 1373 | `32cde9ba` | `Row` | `Rayleigh resolution` | `frequencies separated by less than about f_s/N are not resolved by the periodogram with a rectangular window; main lobe width 2*f_s/N between nulls` |
| 1374 | `25ab28ec` | `Row` | `cross-spectrum and coherence` | `S_xy(w) = sum r_xy[m] e**(-i*w*m); magnitude-squared coherence C_xy(w) = \|S_xy\|**2/(S_xx*S_yy) in [0, 1]; transfer function estimate H_1 = S_xy/S_xx` |
| 1375 | `ac5b887c` | `Row` | `Lomb-Scargle periodogram` | `spectrum of unevenly sampled data with the tau-offset trick: P(w) = (1/2) [ (sum x cos(w(t - tau)))**2/sum cos**2(w(t - tau)) + (sum x sin(w(t - tau)))**2/sum sin**2(w(t - tau)) ], tan(2*w*tau) = sum sin(2*w*t)/sum cos(2*w*t)` |
| 1376 | `d1e17a80` | `Row` | `spectral leakage and dynamic range` | `with sidelobe level L dB, a tone 60 dB weaker is detectable at bin distance d only if the window's sidelobe at d is below -60 dB: Hann (-31.5 dB highest, 18 dB/octave) vs Blackman-Harris 4-term (-92 dB)` |
| 1377 | `647ed0e9` | `Row` | `detrending, averaging and DC` | `subtract the mean before windowing; a nonzero mean creates a DC line spreading with the window main lobe` |


#### P06.C20 Fourier methods for ODEs and PDEs with standard kernels (convention A, F(k) = integral f e**(-i*k*x) dx)  (leaves 1378..1411, 34 leaves)

| ord | key | kind | expression | solution in Fourier space and kernel |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1378 | `4766d492` | `Row` | `ODE y' + a*y = f(t)` | `Y(w) = F(w)/(a + i*w); y = h * f with h(t) = e**(-a*t)*H(t)` |
| 1379 | `56508591` | `Row` | `ODE y'' + 2*zeta*w0*y' + w0**2*y = f(t)` | `Y(w) = F(w)/(w0**2 - w**2 + 2*i*zeta*w0*w); h(t) = e**(-zeta*w0*t)*sin(w_d*t)/w_d * H(t), w_d = w0*sqrt(1 - zeta**2) (zeta < 1); h = t*e**(-w0*t)*H(t) (zeta = 1)` |
| 1380 | `993f1e88` | `Row` | `overdamped oscillator (zeta > 1)` | `h(t) = e**(-zeta*w0*t)*sinh(w0*sqrt(zeta**2 - 1)*t)/(w0*sqrt(zeta**2 - 1)) * H(t)` |
| 1381 | `a72a1506` | `Row` | `frequency response magnitude of the oscillator` | `\|H(i*w)\| = 1/sqrt((w0**2 - w**2)**2 + 4*zeta**2*w0**2*w**2); peak at w_r = w0*sqrt(1 - 2*zeta**2) for zeta < 1/sqrt(2), peak value 1/(2*zeta*w0**2*sqrt(1 - zeta**2))` |
| 1382 | `97f4024e` | `Row` | `steady-state driven response y'' + w0**2*y = cos(w*t)` | `y = cos(w*t)/(w0**2 - w**2) (resonance at w = w0; secular growth t*sin(w0*t)/(2*w0))` |
| 1383 | `977ebfd3` | `Row` | `general linear ODE P(D)y = f with constant coefficients` | `Y(w) = F(w)/P(i*w); impulse response h = F**(-1)[1/P(i*w)] when P has no zeros on the imaginary axis; poles in Im w < 0 give a causal h` |
| 1384 | `5fabceee` | `Row` | `Green's function of -d**2/dx**2 + m**2 on R` | `G(x) = e**(-m*\|x\|)/(2*m)` |
| 1385 | `7851c40c` | `Row` | `heat equation u_t = D*u_xx` | `u(t, x) = (4*pi*D*t)**(-1/2) * integral e**(-(x - y)**2/(4*D*t)) u0(y) dy; spectrum e**(-D*k**2*t)` |
| 1386 | `c76dfe06` | `Row` | `heat equation in R**n` | `kernel (4*pi*D*t)**(-n/2) * e**(-\|x\|**2/(4*D*t)); mass conserved, maximum principle, smoothing to C-infinity for t > 0` |
| 1387 | `34d178e5` | `Row` | `heat equation with drift u_t + c*u_x = D*u_xx` | `spectrum e**(-(i*c*k + D*k**2)*t): Gaussian kernel translated by c*t` |
| 1388 | `cf9e85c1` | `Row` | `heat equation with decay u_t = D*u_xx - lambda*u` | `multiply the heat kernel by e**(-lambda*t)` |
| 1389 | `74b8741c` | `Row` | `backward heat equation` | `spectrum e**(+D*k**2*t): ill-posed (exponential amplification of high frequencies); regularize by truncation or Tikhonov filter` |
| 1390 | `664838d1` | `Row` | `fractional diffusion u_t = -(-Laplacian)**(alpha/2) u` | `spectrum e**(-t*\|k\|**alpha): kernel is the symmetric alpha-stable density (alpha = 1 Cauchy/Poisson kernel, alpha = 2 Gaussian)` |
| 1391 | `be2b33a9` | `Row` | `half-plane Laplace problem u_xx + u_yy = 0, y > 0, u(x, 0) = f(x)` | `U(k, y) = F(k)*e**(-\|k\|*y); u = P_y * f with Poisson kernel P_y(x) = y/(pi*(x**2 + y**2))` |
| 1392 | `22c5d68b` | `Row` | `half-space Laplace problem in R**n x (0, inf)` | `kernel P_y(x) = Gamma((n + 1)/2)/pi**((n + 1)/2) * y/(\|x\|**2 + y**2)**((n + 1)/2)` |
| 1393 | `a96ef59d` | `Row` | `strip problem u_xx + u_yy = 0, 0 < y < H, u(x, 0) = f, u(x, H) = 0` | `U(k, y) = F(k)*sinh(\|k\|*(H - y))/sinh(\|k\|*H)` |
| 1394 | `9ad0fcea` | `Row` | `wave equation u_tt = c**2*u_xx` | `d'Alembert: u = (f(x - c*t) + f(x + c*t))/2 + (1/(2*c)) * integral(x - c*t..x + c*t) g(s) ds; spectrum F(k)*cos(c*k*t) + G(k)*sin(c*k*t)/(c*k)` |
| 1395 | `ed2a1e8a` | `Row` | `wave equation in R**3` | `Kirchhoff formula: u(t, x) = d/dt (t * M_(c*t)[f](x)) + t * M_(c*t)[g](x), M_r the spherical mean; kernel sin(c*\|k\|*t)/(c*\|k\|) transforms to a delta on the sphere \|x\| = c*t divided by 4*pi*c**2*t (Huygens principle)` |
| 1396 | `ee2a201d` | `Row` | `wave equation in R**2` | `Poisson formula, kernel (1/(2*pi*c)) * 1/sqrt(c**2*t**2 - \|x\|**2) for \|x\| < c*t (no Huygens principle, wake)` |
| 1397 | `d8e79ac1` | `Row` | `Klein-Gordon u_tt = c**2*u_xx - m**2*u` | `dispersion w(k) = sqrt(c**2*k**2 + m**2); spectrum cos(w(k)*t), sin(w(k)*t)/w(k)` |
| 1398 | `78f931c6` | `Row` | `free Schrodinger i*u_t = -u_xx` | `spectrum e**(-i*k**2*t); kernel (4*pi*i*t)**(-1/2) * e**(i*x**2/(4*t)); \|u\| decay t**(-1/2) (dispersive estimate)` |
| 1399 | `dad2f4ed` | `Row` | `linearized KdV / Airy u_t + u_xxx = 0` | `spectrum e**(i*k**3*t); kernel (3*t)**(-1/3) * Ai(x/(3*t)**(1/3))` |
| 1400 | `2b22817e` | `Row` | `Burgers via Cole-Hopf` | `u_t + u*u_x = nu*u_xx with u = -2*nu*(ln phi)_x gives the heat equation phi_t = nu*phi_xx` |
| 1401 | `128bf6f2` | `Row` | `Stokes problem / Navier-Stokes projection` | `pressure P(k) = i*k.(F(k))/\|k\|**2 solves the Poisson equation; Leray projection Pi(k) = I - k k^T/\|k\|**2` |
| 1402 | `23f7e8c4` | `Row` | `Poisson equation -Laplacian u = f on R**3` | `U(k) = F(k)/\|k\|**2; u = (1/(4*pi)) integral f(y)/\|x - y\| dy` |
| 1403 | `24a512b3` | `Row` | `Poisson equation on the torus (periodic)` | `u_k = f_k/\|k\|**2 for k != 0, solvable iff the mean of f vanishes` |
| 1404 | `e03a42bd` | `Row` | `Helmholtz equation (Laplacian + k0**2) u = -f` | `U(k) = F(k)/(\|k\|**2 - k0**2 - i*0): outgoing Green function e**(i*k0*r)/(4*pi*r) in R**3` |
| 1405 | `0a2777a4` | `Row` | `biharmonic equation Laplacian**2 u = f` | `U(k) = F(k)/\|k\|**4 (plate bending; Green function in R**2: r**2*ln(r)/(8*pi))` |
| 1406 | `64b1df8b` | `Row` | `Black-Scholes via the heat equation` | `substitution x = ln S, tau = T - t, u = e**(a*x + b*tau)*V reduces to u_tau = (sigma**2/2)*u_xx` |
| 1407 | `e2553c1f` | `Row` | `pseudo-spectral method` | `spatial derivatives via FFT: d**n u/dx**n = IFFT[(i*k)**n * FFT(u)] with exponential accuracy for periodic analytic u; dealiasing by the 2/3 rule (zero modes \|k\| > N/3) for quadratic nonlinearities` |
| 1408 | `774f51b8` | `Row` | `exponential time differencing (ETD1)` | `for u_t = L*u + N(u) with Fourier symbol L(k): u_hat(t + h) = e**(h*L)*u_hat(t) + h*phi_1(h*L)*N_hat(u(t)), phi_1(z) = (e**z - 1)/z (ETDRK4 for stiff PDEs, Cox-Matthews / Kassam-Trefethen)` |
| 1409 | `21c1add3` | `Row` | `spectral differentiation matrix` | `on N equispaced periodic nodes (N even): D_(jk) = (1/2)*(-1)**(j - k)*cot((j - k)*h/2) for j != k, 0 on the diagonal, h = 2*pi/N` |
| 1410 | `5c8c6caf` | `Row` | `convergence of spectral methods` | `for analytic data the error decays like O(e**(-c*N)) (spectral accuracy); for f in C**m periodic, O(N**(-m))` |
| 1411 | `181190de` | `Row` | `Gaussian filter for image smoothing` | `multiply the image spectrum by e**(-sigma**2*\|k\|**2/2); equals convolution with the normalized Gaussian of standard deviation sigma` |


#### P06.C21 Optics, imaging and scattering  (leaves 1412..1455, 44 leaves)

| ord | key | kind | expression | formula |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1412 | `2e7967dc` | `Row` | `Fraunhofer diffraction` | `far field (z >> a**2/lambda): U(x, y) proportional to F{t}(f_x = x/(lambda*z), f_y = y/(lambda*z)) with t the aperture transmission; intensity I = \|F{t}\|**2` |
| 1413 | `a4572521` | `Row` | `single slit of width a` | `I(x) = I0 * sinc**2(pi*a*x/(lambda*z)), sinc(u) = sin(u)/u; first null at x = lambda*z/a` |
| 1414 | `a8ff2e8d` | `Row` | `double slit width a, separation d` | `I = I0 * sinc**2(pi*a*x/(lambda*z)) * cos**2(pi*d*x/(lambda*z))` |
| 1415 | `4c584a52` | `Row` | `N-slit grating of period d` | `I = I0 * (single-slit sinc**2 factor) * (sin(N*pi*d*x/(lambda*z))/sin(pi*d*x/(lambda*z)))**2; principal maxima at d*sin(theta) = m*lambda` |
| 1416 | `63376aee` | `Row` | `circular aperture of diameter D` | `Airy pattern I(r) = I0 * (2*J_1(pi*D*r/(lambda*z))/(pi*D*r/(lambda*z)))**2; first dark ring radius r = 1.22*lambda*z/D; angular radius 1.22*lambda/D` |
| 1417 | `ecb040e4` | `Row` | `rectangular aperture a x b` | `I = I0 * sinc**2(pi*a*x/(lambda*z)) * sinc**2(pi*b*y/(lambda*z))` |
| 1418 | `47049844` | `Row` | `Gaussian beam focused by a lens (waist w_0 at the lens, focal length f)` | `focal waist w_f = lambda*f/(pi*w_0) (Fourier transform of a Gaussian is a Gaussian)` |
| 1419 | `79c4f6bd` | `Row` | `Fresnel diffraction` | `U(x, y, z) = (e**(i*k*z)/(i*lambda*z)) * integral U0(xi, eta) * exp(i*k*((x - xi)**2 + (y - eta)**2)/(2*z)) dxi deta = convolution with the Fresnel kernel` |
| 1420 | `558ed913` | `Row` | `Fresnel in Fourier form` | `U = F**(-1)[ F{U0} * H ], H(f_x, f_y) = e**(i*k*z) * exp(-i*pi*lambda*z*(f_x**2 + f_y**2)) (paraxial transfer function)` |
| 1421 | `1bb37de7` | `Row` | `angular spectrum method (exact scalar)` | `H(f_x, f_y) = exp(i*2*pi*z*sqrt(1/lambda**2 - f_x**2 - f_y**2)); evanescent waves for f_x**2 + f_y**2 > 1/lambda**2 decay as exp(-2*pi*z*sqrt(f**2 - 1/lambda**2))` |
| 1422 | `39558d89` | `Row` | `Fresnel number` | `N_F = a**2/(lambda*z); N_F << 1 Fraunhofer, N_F ~ 1 Fresnel, N_F >> 1 geometric optics` |
| 1423 | `1b01e736` | `Row` | `Fourier-transforming property of a thin lens` | `field in the back focal plane U_f(x, y) = (1/(i*lambda*f)) * F{U_in}(x/(lambda*f), y/(lambda*f)) (input in the front focal plane, up to a constant phase)` |
| 1424 | `58b21623` | `Row` | `4f system (two lenses)` | `image = F**(-1)[F{input} * P] with P the filter in the Fourier plane (spatial filtering, pupil function); coherent imaging is linear in complex amplitude` |
| 1425 | `be872ff8` | `Row` | `coherent transfer function` | `H_c(f_x, f_y) = P(lambda*d_i*f_x, lambda*d_i*f_y) (pupil function scaled by wavelength and image distance); cutoff f_c = NA/lambda` |
| 1426 | `ae9507c2` | `Row` | `incoherent imaging` | `I_img = I_obj * PSF with PSF = \|h\|**2, h = F**(-1)[P]; optical transfer function OTF = F{PSF}/integral PSF = autocorrelation of the pupil, normalized` |
| 1427 | `458bcb7a` | `Row` | `MTF and cutoff` | `MTF = \|OTF\| for a diffraction-limited circular pupil: (2/pi)*(arccos(s) - s*sqrt(1 - s**2)), s = f/f_c, f_c = 2*NA/lambda (incoherent cutoff twice the coherent cutoff NA/lambda)` |
| 1428 | `758fec61` | `Row` | `Rayleigh and Abbe resolution` | `Rayleigh criterion 0.61*lambda/NA (Airy first minimum), Abbe limit lambda/(2*NA) (coherent cutoff periodicity lambda/NA for a grating)` |
| 1429 | `965e32fe` | `Row` | `Strehl ratio` | `S = \|integral exp(i*phi(x)) P(x) dx\|**2/(integral P)**2 ~ exp(-sigma_phi**2) (Marechal approximation, sigma_phi rms wavefront error in radians)` |
| 1430 | `71827cdd` | `Row` | `defocus and aberrations` | `pupil P(x) * exp(i*2*pi*W(x)/lambda); PSF = \|F{P e**(i*2*pi*W/lambda)}\|**2; Zernike polynomials describe W` |
| 1431 | `c6f1d6ea` | `Row` | `Talbot effect` | `a grating of period p reimages itself at z_T = 2*p**2/lambda (Talbot distance) and half-period shifted copies at z_T/2` |
| 1432 | `8b2d3428` | `Row` | `optical hologram and off-axis reconstruction` | `hologram I = \|R + O\|**2; the spectrum has three lobes (DC, +1, -1) separated by the carrier frequency; filter and inverse transform recovers O` |
| 1433 | `42cccb08` | `Row` | `space-bandwidth product` | `SBP = (extent) x (bandwidth) ~ number of resolvable points; the Fourier plane sampling interval is lambda*z/(N*dx)` |
| 1434 | `0999047f` | `Row` | `X-ray / electron scattering in the Born approximation` | `scattered amplitude proportional to the Fourier transform of the scattering potential at the momentum transfer q = k' - k, \|q\| = (4*pi/lambda)*sin(theta); I(q) = \|F(q)\|**2` |
| 1435 | `8a978fd2` | `Row` | `SAXS: Guinier approximation` | `I(q) = I(0) * exp(-q**2*R_g**2/3) for q*R_g < 1.3; R_g the radius of gyration` |
| 1436 | `812f4f54` | `Row` | `SAXS: Porod law` | `I(q) ~ 2*pi*(Delta_rho)**2*S/V * q**(-4) for sharp interfaces at large q` |
| 1437 | `872b9c19` | `Row` | `SAXS: form factor of a homogeneous sphere radius R` | `F(q) = 3*(sin(q*R) - q*R*cos(q*R))/(q*R)**3 (normalized ball transform); I(q) = F**2` |
| 1438 | `229d0e7a` | `Row` | `Debye scattering formula` | `I(q) = sum_i sum_j f_i f_j sin(q*r_ij)/(q*r_ij) (orientationally averaged, atoms i, j with separation r_ij)` |
| 1439 | `64c56c5d` | `Row` | `crystal structure factor` | `F(hkl) = sum_j f_j * exp(2*pi*i*(h*x_j + k*y_j + l*z_j)) (crystallographic sign convention, fractional coordinates)` |
| 1440 | `8b18f67e` | `Row` | `electron density from structure factors` | `rho(x, y, z) = (1/V) * sum_(hkl) F(hkl) * exp(-2*pi*i*(h*x + k*y + l*z))` |
| 1441 | `336f900a` | `Row` | `Friedel's law` | `rho real implies F(-h, -k, -l) = conj(F(h, k, l)); \|F\| centrosymmetric even` |
| 1442 | `49a2b8a3` | `Row` | `Patterson function` | `P(u) = (1/V) * sum_(hkl) \|F(hkl)\|**2 * exp(-2*pi*i*(h*u + k*v + l*w)) = autocorrelation of rho; peaks at interatomic vectors; phase information discarded` |
| 1443 | `273354ef` | `Row` | `phase problem` | `detectors measure \|F\|**2 only; direct methods (Sayre equation, tangent formula), Patterson/heavy-atom, molecular replacement and iterative projection algorithms recover phases` |
| 1444 | `116f4ef9` | `Row` | `Bragg's law and Laue condition` | `2*d*sin(theta) = n*lambda; reciprocal lattice vector G: k' - k = G (Laue); a_i . b_j = 2*pi*delta_ij in physics convention (no 2*pi in crystallographic convention)` |
| 1445 | `c6bf29d6` | `Row` | `fcc / bcc extinction rules` | `fcc: reflections only if h, k, l are all even or all odd; bcc: only if h + k + l is even (structure-factor sums over basis atoms vanish otherwise)` |
| 1446 | `6b1c0641` | `Row` | `Debye-Waller factor` | `scattering factor multiplied by exp(-B*(sin(theta)/lambda)**2) = exp(-8*pi**2*<u**2>*(sin(theta)/lambda)**2), B the temperature factor` |
| 1447 | `9cf64271` | `Row` | `NMR: free induction decay` | `s(t) = sum_j A_j * e**(i*w_j*t) * e**(-t/T2_j); FT gives Lorentzian lines with half-width 1/T2 (angular) and full width at half maximum 1/(pi*T2) hertz` |
| 1448 | `09ad6040` | `Row` | `NMR: Lorentzian line shapes` | `complex Lorentzian 1/(1/T2 + i*(w - w0)): absorption T2/(1 + (w - w0)**2*T2**2), dispersion -(w - w0)*T2**2/(1 + (w - w0)**2*T2**2); phase correction by e**(i*phi)` |
| 1449 | `d0307e60` | `Row` | `NMR: apodization and zero filling` | `exponential multiplication e**(-lb*pi*t) broadens lines by lb hertz and trades resolution for SNR; zero filling interpolates the spectrum; spectral width = 1/dwell time (quadrature detection)` |
| 1450 | `0dbac814` | `Row` | `2D NMR` | `S(t1, t2) -> double Fourier transform to S(w1, w2); frequency discrimination by States or TPPI; Nyquist per dimension set by the increment t1 spacing` |
| 1451 | `175fdc41` | `Row` | `MRI: k-space signal` | `s(k) = integral rho(r) * exp(-2*pi*i*k.r) d**3 r with k(t) = (gamma/(2*pi)) * integral(0..t) G(t') dt'; image rho = IFFT of s` |
| 1452 | `93ac2df6` | `Row` | `MRI: field of view and resolution` | `FOV = 1/delta_k; pixel size delta_x = FOV/N = 1/(2*k_max) for N samples over [-k_max, k_max); aliasing (wrap-around) when the object exceeds the FOV` |
| 1453 | `5c778482` | `Row` | `MRI: partial Fourier and Hermitian symmetry` | `real rho gives s(-k) = conj(s(k)); half-Fourier (homodyne) acquires about 55 to 62 percent of k-space and recovers the rest by conjugate symmetry with phase correction` |
| 1454 | `59fbadd8` | `Row` | `MRI: parallel imaging` | `SENSE unfolds aliased images using coil sensitivities (linear system per pixel); GRAPPA interpolates missing k-space lines with learned kernels; acceleration factor R limited by the geometry factor g` |
| 1455 | `15249bf0` | `Row` | `MRI: Gibbs ringing` | `truncation of k-space produces sinc ringing at edges (9 percent overshoot); reduce with Hamming/Hann filtering at the cost of resolution` |


#### P06.C22 Quantum mechanics and field theory in momentum space  (leaves 1456..1477, 22 leaves)

| ord | key | kind | expression | formula |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1456 | `b54a9265` | `Row` | `momentum-space wavefunction` | `psi_tilde(p) = (2*pi*hbar)**(-1/2) * integral psi(x) e**(-i*p*x/hbar) dx; inverse psi(x) = (2*pi*hbar)**(-1/2) * integral psi_tilde(p) e**(i*p*x/hbar) dp; unitary: integral \|psi\|**2 dx = integral \|psi_tilde\|**2 dp` |
| 1457 | `f0448211` | `Row` | `position and momentum eigenstates` | `<x\|p> = (2*pi*hbar)**(-1/2) * e**(i*p*x/hbar); <p\|p'> = delta(p - p'); <x\|x'> = delta(x - x')` |
| 1458 | `10cccbef` | `Row` | `momentum operator` | `p = -i*hbar*d/dx in position space; p = multiplication in momentum space; x = i*hbar*d/dp in momentum space` |
| 1459 | `fdb7d8e1` | `Row` | `Heisenberg uncertainty` | `sigma_x * sigma_p >= hbar/2, equality for the Gaussian psi(x) ~ e**(-x**2/(4*sigma**2)) with sigma_p = hbar/(2*sigma)` |
| 1460 | `70781d7a` | `Row` | `free-particle propagation` | `psi_tilde(p, t) = psi_tilde(p, 0) * e**(-i*p**2*t/(2*m*hbar)); psi(x, t) = integral K(x - y, t) psi(y, 0) dy with K = sqrt(m/(2*pi*i*hbar*t)) * e**(i*m*x**2/(2*hbar*t))` |
| 1461 | `12a8246c` | `Row` | `Gaussian wave packet spreading` | `sigma(t) = sigma_0 * sqrt(1 + (hbar*t/(2*m*sigma_0**2))**2) (position width), momentum width constant` |
| 1462 | `4d60d2f4` | `Row` | `harmonic oscillator` | `energy eigenfunctions are Hermite functions, which are eigenfunctions of the Fourier transform: psi_n_tilde(p) = (-i)**n * psi_n(p) in units m*omega/hbar = 1` |
| 1463 | `d07121fc` | `Row` | `hydrogen ground state in momentum space` | `psi_tilde(p) = (2*sqrt(2)/pi) * (a0/hbar)**(3/2) / (1 + a0**2*p**2/hbar**2)**2 (Fock; normalized in d**3 p); momentum density ~ (1 + a0**2*p**2/hbar**2)**(-4)` |
| 1464 | `4e7cd741` | `Row` | `Bloch theorem` | `psi_k(x) = e**(i*k*x) u_k(x) with u periodic: u_k(x) = sum_G c_(k+G) e**(i*G*x) over reciprocal lattice vectors G; plane-wave basis for band structure` |
| 1465 | `f111f092` | `Row` | `Brillouin zone and band structure` | `crystal momentum k defined modulo reciprocal lattice vectors; E_n(k) periodic in k; free-electron bands E = hbar**2*(k + G)**2/(2*m)` |
| 1466 | `9396f1e4` | `Row` | `Born approximation scattering amplitude` | `f(theta) = -(m/(2*pi*hbar**2)) * integral V(r) e**(-i*q.r) d**3 r = -(m/(2*pi*hbar**2)) * V_tilde(q), q = k' - k, \|q\| = 2*k*sin(theta/2)` |
| 1467 | `7a4a37c1` | `Row` | `Born approximation for the Yukawa potential V = g*e**(-mu*r)/r` | `f = -2*m*g/(hbar**2*(q**2 + mu**2)); dsigma/dOmega = (2*m*g/hbar**2)**2/(q**2 + mu**2)**2` |
| 1468 | `0560a109` | `Row` | `Rutherford scattering (mu -> 0, Gaussian units, charges Z*e and Z'*e)` | `dsigma/dOmega = (Z*Z'*e**2/(4*E))**2 / sin**4(theta/2) with E the kinetic energy (the Born result equals the classical one)` |
| 1469 | `6f80a561` | `Row` | `partial-wave expansion` | `f(theta) = sum_l (2*l + 1) * (e**(2*i*delta_l) - 1)/(2*i*k) * P_l(cos(theta)); optical theorem sigma_tot = (4*pi/k) * Im f(0)` |
| 1470 | `43360099` | `Row` | `Fermi's golden rule` | `transition rate Gamma = (2*pi/hbar) * \|<f\|V\|i>\|**2 * rho(E_f), with <f\|V\|i> a Fourier transform of the interaction matrix element for plane waves` |
| 1471 | `a8f49a87` | `Row` | `Wigner function` | `W(x, p) = (1/(pi*hbar)) * integral psi*(x + y) psi(x - y) e**(2*i*p*y/hbar) dy; marginals integral W dp = \|psi(x)\|**2, integral W dx = \|psi_tilde(p)\|**2` |
| 1472 | `edd73336` | `Row` | `Feynman propagator for a scalar field` | `integral d**4p/(2*pi)**4 * i/(p**2 - m**2 + i*eps) * e**(-i*p.x) = <0\|T phi(x) phi(0)\|0>` |
| 1473 | `4292426a` | `Row` | `Coulomb potential from the photon propagator` | `static potential V(r) = integral d**3q/(2*pi)**3 * (e**2/q**2) e**(i*q.r) = e**2/(4*pi*r) (Heaviside-Lorentz units)` |
| 1474 | `8265fb52` | `Row` | `Yukawa potential from a massive exchange boson` | `integral d**3q/(2*pi)**3 * g**2/(q**2 + mu**2) e**(i*q.r) = g**2*e**(-mu*r)/(4*pi*r), range 1/mu` |
| 1475 | `668ac1d1` | `Row` | `mode expansion of a free scalar field` | `phi(x) = integral d**3p/((2*pi)**3*sqrt(2*omega_p)) * (a_p e**(i*p.x) + a_p^dagger e**(-i*p.x)), omega_p = sqrt(p**2 + m**2)` |
| 1476 | `7ae20598` | `Row` | `structure factor of a liquid and pair correlation` | `S(q) = 1 + rho * integral (g(r) - 1) e**(-i*q.r) d**3 r; measured in neutron or X-ray diffraction` |
| 1477 | `a3fd2d3d` | `Row` | `quantum Fourier transform and phase estimation` | `QFT\|j> = N**(-1/2) * sum_k e**(2*pi*i*j*k/N) \|k>; phase estimation reads the eigenphase of a unitary from the QFT of the counting register; Shor's algorithm finds periods of modular exponentiation via QFT` |


#### P06.C23 Machine learning and signal-processing bridges  (leaves 1478..1512, 35 leaves)

| ord | key | kind | expression | Fourier statement |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1478 | `a4889519` | `Row` | `Bochner and random Fourier features (Rahimi-Recht)` | `shift-invariant kernel k(x - y) = integral p(w) e**(i*w.(x - y)) dw; features z(x) = sqrt(2/D) * (cos(w_j.x + b_j))_(j=1..D), w_j ~ p, b_j ~ Uniform[0, 2*pi]: E[z(x).z(y)] = k(x - y)` |
| 1479 | `5068e4cf` | `Row` | `Gaussian kernel exp(-\|\|x - y\|\|**2/(2*sigma**2))` | `spectral density p(w) = N(0, sigma**(-2) I)` |
| 1480 | `bcb58015` | `Row` | `Laplace kernel exp(-\|\|x - y\|\|_1/sigma)` | `product of Cauchy densities (spectral measure of the Laplace kernel)` |
| 1481 | `4631e4f1` | `Row` | `Matern kernel with smoothness nu` | `spectral density proportional to (2*nu/ell**2 + \|\|w\|\|**2)**(-(nu + d/2)): multivariate Student-t` |
| 1482 | `98e5132b` | `Row` | `random Fourier feature approximation error` | `sup over a compact set of diameter R of \|z(x).z(y) - k(x - y)\| <= eps holds with D = O((d/eps**2)*log(sigma_p*R/eps)) features with high probability` |
| 1483 | `b910bcc1` | `Row` | `orthogonal random features and Fastfood` | `replace the Gaussian matrix by S*H*G*Pi*H*B (Hadamard H, diagonal Gaussian G, permutation Pi, signs B, scaling S): O(D*log d) time and O(D) memory` |
| 1484 | `97ab112f` | `Row` | `positive random features (Performer)` | `softmax kernel exp(q.k) = E_(w~N(0, I)) [exp(w.q - \|\|q\|\|**2/2) * exp(w.k - \|\|k\|\|**2/2)] gives linear-time attention; FAVOR+ uses orthogonal random projections` |
| 1485 | `11bfa0a4` | `Row` | `Fourier neural operator (FNO)` | `v_(t+1)(x) = sigma(W*v_t(x) + F**(-1)(R * F v_t)(x)), R a learned complex multiplier on the lowest k_max Fourier modes per channel; layer cost O(N log N) per channel pair via FFT (Li et al.)` |
| 1486 | `527c0c3c` | `Row` | `adaptive Fourier neural operator (AFNO) and global filter networks` | `token mixing by multiplication in the 2D Fourier domain with learned filters: O(N log N) mixing instead of O(N**2) attention` |
| 1487 | `b1b1f1ec` | `Row` | `FNet` | `replaces self-attention by a parameter-free 2D DFT (sequence and hidden dimensions, real part kept); about 80 percent faster training on GPUs while retaining roughly 92 to 97 percent of BERT accuracy on GLUE` |
| 1488 | `075ad4b9` | `Row` | `sinusoidal positional encoding (Transformer)` | `PE(pos, 2*i) = sin(pos/10000**(2*i/d)), PE(pos, 2*i + 1) = cos(pos/10000**(2*i/d)); PE(pos + k) is a rotation (linear function) of PE(pos) in every sin-cos pair: [cos(w*k), sin(w*k); -sin(w*k), cos(w*k)]` |
| 1489 | `60e9d3db` | `Row` | `rotary position embedding (RoPE)` | `rotates query/key pairs by angle pos*theta_i, theta_i = 10000**(-2*i/d): the inner product depends only on the relative position through e**(i*theta*(m - n))` |
| 1490 | `f3f50480` | `Row` | `Fourier feature mapping for coordinate networks (Tancik et al.)` | `gamma(v) = (cos(2*pi*B*v), sin(2*pi*B*v)), rows of B ~ N(0, sigma**2); the NTK becomes stationary with tunable bandwidth, overcoming spectral bias` |
| 1491 | `19db82bb` | `Row` | `NeRF positional encoding` | `gamma(p) = (sin(2**0*pi*p), cos(2**0*pi*p), ..., sin(2**(L-1)*pi*p), cos(2**(L-1)*pi*p)) per coordinate, L = 10 for position and L = 4 for direction in the original paper` |
| 1492 | `8453ac6e` | `Row` | `SIREN` | `sin activation with w0 = 30 in the first layer; derivatives of sin networks are sin networks, representing signals and their derivatives with high-frequency detail` |
| 1493 | `46b546c1` | `Row` | `spectral bias (frequency principle)` | `gradient-trained networks fit low-frequency components of the target first (Rahaman et al., Xu et al.); ReLU network Fourier spectrum decays like \|k\|**(-(d + 1))` |
| 1494 | `fb05b820` | `Row` | `NTK eigenfunctions on the sphere or torus` | `spherical harmonics / Fourier modes diagonalize a rotation-invariant NTK; the eigenvalue decays polynomially with frequency, so high frequencies are learned slowly` |
| 1495 | `9c56a85a` | `Row` | `spectral normalization (Miyato et al.)` | `W / sigma(W) with sigma(W) the largest singular value (power iteration), enforcing 1-Lipschitz layers` |
| 1496 | `3861466b` | `Row` | `singular values of convolution layers (Sedghi-Gupta-Long)` | `for circular convolution with an n x n input, c_in channels and kernel K, the singular values are the union of the singular values of the c_out x c_in matrices FFT2(K)[u, v], one per frequency (u, v)` |
| 1497 | `6cfbe096` | `Row` | `FFT convolution in CNNs` | `convolution of N inputs with a kernel of size K costs O(N*K) directly and O(N log N) via FFT; FFT wins for large K (about K >= 15 to 50 in practice), Winograd for small K` |
| 1498 | `1062e8c0` | `Row` | `long-convolution sequence models (S4, Hyena)` | `y = h * u with a kernel h of length L: computed by FFT in O(L log L): y = IFFT(FFT(h, 2L) * FFT(u, 2L)) truncated to L; S4 generates h from a structured state-space model (HiPPO initialization, Cauchy-kernel evaluation of the transfer function)` |
| 1499 | `de172dc8` | `Row` | `Hyena operator` | `order-N recurrence of long convolutions with implicitly parameterized filters (small MLP of sin features) and elementwise gating, subquadratic O(N*L*log L)` |
| 1500 | `da218281` | `Row` | `FlashFFTConv` | `fused FFT convolution via Monarch decomposition to use tensor cores; kernel fusion hides the memory traffic of the 3 FFTs` |
| 1501 | `24f97251` | `Row` | `Fourier loss and frequency-aware losses` | `focal frequency loss, spectral loss on log-magnitude of STFT (multi-resolution STFT loss) used in audio synthesis; Parseval: L2 in time equals L2 in frequency` |
| 1502 | `b28b07cf` | `Row` | `upsampling artifacts in generative models` | `transposed convolutions and nearest-neighbour upsampling create periodic spectral replicas; spectral discrepancies reveal GAN images (Durall et al.)` |
| 1503 | `b83d65ae` | `Row` | `mel spectrogram and MFCC` | `mel(f) = 2595*log10(1 + f/700); mel filterbank applied to \|STFT\|**2; MFCC = DCT-II of the log mel energies (keep first 13 coefficients)` |
| 1504 | `2c9cb5ba` | `Row` | `Griffin-Lim phase reconstruction` | `iterate X_(k+1) = P_C(P_A(X_k)) with P_A imposing the measured STFT magnitude and P_C projecting onto consistent STFTs (STFT of ISTFT); converges to a local minimum of the spectral convergence error` |
| 1505 | `1bbc6643` | `Row` | `JPEG compression` | `8 x 8 block DCT-II, quantization of coefficients with a perceptual table, zigzag and entropy coding; energy compaction of DCT approximates the Karhunen-Loeve transform for Markov-1 images` |
| 1506 | `4a3f295f` | `Row` | `graph Fourier transform` | `for a graph Laplacian L = U*Lambda*U^T: x_hat = U^T*x, filters g(Lambda) in the spectral domain; ChebNet approximates g(L) by Chebyshev polynomials of L to avoid the eigen-decomposition` |
| 1507 | `af44fb76` | `Row` | `grokking of modular addition` | `small transformers trained on (a + b) mod p learn embeddings of sin/cos at a few key frequencies and compute the answer by trigonometric identities, a discrete Fourier multiplication algorithm (Nanda et al.)` |
| 1508 | `133bb1a2` | `Row` | `Autoformer / FEDformer` | `autocorrelation computed by FFT through the Wiener-Khinchin theorem: R(tau) = IFFT(\|FFT(x)\|**2); FEDformer attends in a random subset of Fourier modes` |
| 1509 | `9a1b0390` | `Row` | `low-degree Fourier concentration in learning` | `LMN: functions computed by AC0 circuits are learnable from random examples in quasi-polynomial time by estimating low-degree Fourier coefficients; parities have all weight on a single high-degree coefficient and are hard for gradient methods` |
| 1510 | `53855e51` | `Row` | `randomized smoothing and Fourier analysis of certified robustness` | `smoothing by Gaussian noise multiplies the spectrum by e**(-sigma**2*\|\|w\|\|**2/2) and suppresses high-frequency (adversarial) components` |
| 1511 | `bf4a42da` | `Row` | `diffusion models in the frequency domain` | `forward noise adds white Gaussian noise (flat spectrum) while natural images have 1/\|\|k\|\|**2 power spectra, so high frequencies are destroyed first (spectral autoregression view of diffusion)` |
| 1512 | `2db4e24b` | `Row` | `power spectrum of natural images` | `S(k) ~ 1/\|\|k\|\|**alpha with alpha ~ 2 (scale invariance); phase carries most perceptual structure (phase swap experiment)` |


### Part P07 — FALLBACK AND APPROXIMATION METHODS: FOURIER  (leaves 1513..1692)


#### P07.C01 Fourier Fallback Diagnosis - Choosing a Method When No Catalog Row Applies  (leaves 1513..1520, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1513 | `bba0267d` | `Rule` | `Fourier diagnosis step 1 table lookup first` | `try linearity, shift, scaling, modulation, differentiation, convolution, Parseval, Poisson and the Gaussian/rect/sinc/exp(-a\|x\|)/sech rows; if f is a finite sum or product of catalog rows use those; only when no reduction exists move to the ladder below.` |
| 1514 | `cbb319aa` | `Rule` | `Fourier diagnosis step 2 decay test` | `if f in L1 and smooth the integral converges absolutely and trapezoid-FFT is spectrally accurate; if f ~ x**(-p) with 0<p<=1 (conditionally convergent, e.g. sin(x)/x) use oscillatory-tail methods (Longman, Ooura-Mori, epsilon); if f is a polynomial/power growth or non-decaying use distributional methods (regularization, Abel summation).` |
| 1515 | `7ee77322` | `Rule` | `Fourier diagnosis step 3 smoothness test` | `decay of F(w) is set by the least smooth point of f: a jump gives O(1/w), a kink O(1/w**2), a singularity \|x-x0\|**a gives O(w**(-a-1)), analytic in a strip of half-width s gives O(exp(-s*w)); use this to choose h (aliasing) and the window length (leakage) before computing anything.` |
| 1516 | `5310becd` | `Rule` | `Fourier diagnosis step 4 oscillation test` | `a phase f(x)*e**(i*g(x)) with g' large over the range means the integrand has about (g(b)-g(a))/(2*pi) cycles; with more than about 10 cycles use Filon, Levin or steepest descent (cost independent of frequency) instead of any rule that needs several points per cycle.` |
| 1517 | `990ffc92` | `Rule` | `Fourier diagnosis step 5 data test: uniformly sampled` | `FFT with windowing; non-uniform -> NUFFT, gridding or Lomb-Scargle; noisy -> Wiener, multitaper, regularized deconvolution; compressively sampled -> L1 recovery; analytic f known only through values -> exponential-sum fits (Prony, ESPRIT, AAA).` |
| 1518 | `b086a8b8` | `Rule` | `Fourier diagnosis step 6 dimension test` | `d=1 any method; d=2,3 radial symmetry reduces to a Hankel transform (QDHT, Ogata, FFTLog); general d with d>=4 use FFT grids at cost O(N**d log N) only while N**d fits memory, otherwise sparse grids, Monte Carlo with importance sampling on the frequency or lattice rules (see Fourier Quadrature Higher Dimension).` |
| 1519 | `ff3487f4` | `Rule` | `Fourier fallback accuracy ladder` | `closed form (exact) > Poisson-summation-corrected trapezoid on analytic f (error exp(-2*pi*s/h)) > Filon/Levin/steepest descent (error improves with w) > Gauss-Kronrod with oscillation handling (needs several points per cycle) > Monte Carlo (error N**(-1/2)); choose the first rung whose hypotheses hold, and always confirm with a second independent method at one frequency.` |
| 1520 | `761aa362` | `Rule` | `Fourier a posteriori test set` | `(a) Parseval ratio sum\|F\|**2 dw/2pi versus sum\|f\|**2 dx, (b) inverse round trip error, (c) h and 2h comparison (error of the finer is about the difference divided by 2**p-1 for order p), (d) evaluate at w=0 where F(0)=integral f, (e) check Hermitian symmetry F(-w)=conj(F(w)) for real f, (f) compare against the asymptotic series at the largest frequencies.` |


#### P07.C02 Oscillatory Quadrature of the Fourier Integral (Filon, Levin, Hermite-Filon)  (leaves 1521..1544, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1521 | `064f2c5f` | `Rule` | `Filon quadrature (classical)` | `for I = integral(a..b) f(x)*e**(i*w*x) dx replace f by a piecewise polynomial interpolant (linear: Filon-trapezoid, quadratic: Filon-Simpson) and integrate the product exactly with closed-form moments; error is O(h**2) (linear) or O(h**4) (quadratic) times f'' or f'''' and does not grow with w, whereas Simpson on the full integrand needs h*w << 1; checked: for integral(0..1) e**x*sin(200x), N=10 Filon-linear error 1e-6 versus Simpson error 4e-2.` |
| 1522 | `6c6e76ad` | `Rule` | `Filon failure mode cancellation` | `the moments of e**(i*w*x) over a cell contain terms like (1-cos(w*h))/w and (sin(w*h)-w*h*cos(w*h))/w**2; for w*h < about 0.1 these cancel catastrophically (relative error eps/(w*h)**3) so switch to the Taylor series of the moments for small w*h; this is the standard safeguard in every Filon code.` |
| 1523 | `98065dea` | `Rule` | `Filon-Clenshaw-Curtis (Piessens-Poleunis, QUADPACK QAWO idea)` | `approximate f on a panel by a degree-N Chebyshev interpolant in O(N log N), obtain the modified moments integral T_k(x) e**(i*w*x) dx by a three-term recurrence solved with Oliver's backward algorithm or the Gentleman form; for analytic f the error decays geometrically in N, independent of w; cost O(N log N + N) per panel; fails when f has a singularity close to the panel (bisect adaptively, estimate error by comparing N and N/2).` |
| 1524 | `9eda3040` | `Rule` | `Filon-type method with endpoint derivatives (Iserles-Norsett)` | `replace f by its Hermite interpolant matching the values of f and of its first s-1 derivatives at each endpoint; the quadrature is exact moments of e**(i*w*x) against a polynomial and its error is O(w**(-s-1)) for fixed f, so accuracy improves as w grows (an asymptotic method); cost O(s**2) per integral regardless of w; unusable when derivatives of f at the ends are unavailable (use finite differences only for small s).` |
| 1525 | `09555066` | `Rule` | `Filon-type with interior nodes at orthogonal-polynomial zeros (Iserles-Norsett, Gauss-Filon style)` | `choosing interior nodes as zeros of the orthogonal polynomial for the moment functional raises the order of the w-asymptotic error beyond that of endpoint-only nodes (textbook statement, order not machine-checked here); the moments for general weights must be computed by Chebyshev modified-moment recurrences.` |
| 1526 | `be106655` | `Rule` | `Levin collocation method` | `seek p with p'(x) + i*w*g'(x)*p(x) = f(x) so that integral f*e**(i*w*g) = [p*e**(i*w*g)] from a to b; collocate p as a polynomial of degree n-1 at n points (for g(x)=x the linear system is well conditioned for Chebyshev points); error spectral for analytic f and independent of w; cost O(n**3) per panel, n of order 8 to 30; failure mode: a stationary point g'=0 inside the interval makes the system singular and the accuracy collapses (use Olver's GMRES variant or steepest descent).` |
| 1527 | `df6031a4` | `Rule` | `Levin-type with stationary points (Olver, Evans-Webster)` | `treat the collocation system with a basis that is not polynomials, or use a Levin method after splitting the interval at the stationary points x0 so that on each side g' does not vanish; the contribution of the stationary point is O(w**(-1/2)) and must be integrated with the substitution g(x)-g(x0)=t**2.` |
| 1528 | `b72fb8e4` | `Rule` | `Levin method for oscillatory vector systems (Olver 2006)` | `the integral integral f(x)^T * exp(i*w*G(x)) dx for a vector of oscillators (Bessel, Airy) is reduced to the ODE system y' + A(x) y = f(x), solved by collocation; applies to J_nu(w*x) and Airy products; requires the oscillator to satisfy a linear ODE with rational coefficients.` |
| 1529 | `27af2cef` | `Rule` | `Bessel-type oscillatory quadrature (Hankel-type integrals)` | `integral f(x) J_nu(w*x) dx has the tail J_nu(z) ~ sqrt(2/(pi*z))*cos(z-nu*pi/2-pi/4) so use the Hankel splitting into H1 and H2 pieces, then complex-contour or Levin treatment of each; fixed-quadrature alternative Ogata (zeros of J_nu); see Hankel Reduction and Fourier-Bessel and Ogata Quadrature below.` |
| 1530 | `31cb9e47` | `Rule` | `Stationary-phase aware panel splitting` | `for integral f(x)*e**(i*w*g(x)) dx split at every zero of g'(x); on panels without stationary points use Filon or Levin, on the stationary-point panel use the quadratic substitution or steepest descent; saves a factor of order w**(1/2) in work over uniform subdivision.` |
| 1531 | `f58e5f69` | `Rule` | `Gauss-Kronrod for oscillatory integrands` | `adaptive G7K15 on a panel resolves about 2 cycles per 15 points, so the work is proportional to the number of cycles and the achievable accuracy is limited by cancellation (the sum of absolute terms divided by \|I\|); use QAWO-type Clenshaw-Curtis weights for fixed w and QAGS with extrapolation only when the integrand has endpoint singularities; failure: reported error estimate is unreliable when two Kronrod rules agree by accident on a periodic integrand.` |
| 1532 | `ca026e9c` | `Rule` | `Extrapolation of the cell-sum (Sidi, Levin u, Wynn epsilon)` | `integrate between consecutive zeros or half-periods, giving an alternating series sum a_k whose partial sums are accelerated by the Levin u transform or the Wynn epsilon algorithm; for non-alternating monotone series use the Sidi mW transformation; accuracy of 10 to 14 digits from 10 to 30 cells for f algebraic at infinity; failure: f with its own oscillation incommensurate with e**(i*w*x) (use the generalized W transformation with the right sign pattern).` |
| 1533 | `73dd4244` | `Rule` | `Longman method (1956)` | `sum of integrals over half periods of sin or cos with the Euler transformation on the alternating series; equivalent to a one-parameter extrapolation; adequate for f smooth and monotone at infinity; error control: stop when two successive Euler orders agree; breaks when f has sign changes or logarithmic singularities in the tail.` |
| 1534 | `6f9d2b38` | `Rule` | `Ooura-Mori double-exponential formula for integral(0..inf) f(x)*sin(w*x) dx` | `substitute x = (pi/(w*h))*phi(t) with phi(t) = t/(1-exp(-2t-alpha*(1-exp(-t))-beta*(exp(t)-1))) (double-exponential decay of nodes onto zeros of the sine); sum h*f(x_k)*sin(w*x_k)*(pi/(w*h))*phi'(k*h) and the nodes cluster toward the zeros so that the tail is decimated; error exp(-c*N/log N); cost N of order 20 to 100 evaluations independent of w; valid when f is analytic and of at most algebraic growth in a sector; fails if f has singularities near the positive real axis.` |
| 1535 | `010034c8` | `Rule` | `Ogata quadrature (2005, Hankel and sine/cosine type)` | `integral(0..inf) f(x)*J_nu(x) dx ~ pi*sum_k w_nu(k)*f(pi*psi(h*xi_nu(k))/h)*J_nu(pi*psi(h*xi_nu(k))/h)*psi'(h*xi_nu(k)) with xi_nu(k) = j_nu(k)/pi (zeros of J_nu) and psi(t) = t*tanh((pi/2)*sinh t); a few dozen nodes give 10 to 15 digits when f is analytic in a sector; h controls the discretization error and the node count is N~ 1/h.` |
| 1536 | `c1a368d2` | `Rule` | `Sinc-quadrature (Stenger) for Fourier integrals on the real line` | `with f analytic in a strip of half-width d, the trapezoid rule with step h achieves error of order exp(-2*pi*d/h) and, after a conformal map to the line, exp(-c*sqrt(N)) for endpoint-singular integrands; combined with Poisson summation this is the theory behind spectrally accurate FFT approximations of F(w).` |
| 1537 | `f2853e1a` | `Rule` | `Contour deformation (numerical steepest descent, Huybrechs-Vandewalle)` | `for f analytic, deform [a,b] to the steepest-descent paths h_a, h_b from the endpoints and h_x0 from each stationary point where Im(g) is constant and Re(i*g) decays exponentially; integrate each path with Gauss-Laguerre or generalized Gauss-Laguerre rules; the error decreases as w grows (about w**(-(2n+1)) for n points on endpoint paths; textbook statement, unchecked) and the cost is independent of w; requires analytic continuation of f and fails near poles or branch cuts crossing the deformed path (add residue or branch-cut integrals).` |
| 1538 | `a814f989` | `Rule` | `Steepest-descent for an F(w) with exponential-type f` | `if f(x)=exp(-q(x)) with q polynomial then F(w) is an Airy-type or Pearcey-type integral; use the saddle points of q(x)+i*w*x (solutions of q'(x) = -i*w) and the connection coefficients for the Stokes sectors; the number of contributing saddles changes across Stokes lines and the omitted saddle produces the exponentially small terms.` |
| 1539 | `37fc5699` | `Rule` | `Pole and branch-cut capture: when deforming the Fourier contour to the upper (lower) half-plane for w>0 (w<0) include residues at poles of f(z): F(w) = 2*pi*i*sum Res(f(z)*e**(-i*w*z)) in the lower half-plane for w>0 when f decays; for branch cuts add the discontinuity integral along the cut, evaluated by Gauss-Laguerre in the imaginary variable; Jordan lemma requires \|f(z)\|` | `0 on the large arc.` |
| 1540 | `63e4dd3e` | `Rule` | `Fourier of piecewise-analytic f` | `split at breakpoints, use the exact-moment recursion F(w) = sum_j [f(x_j-) - f(x_j+)] e**(-i*w*x_j)/(i*w) + (1/(i*w)) * FT(f'): each integration by parts adds a power of 1/w and the boundary terms are exactly the jumps of f and of its derivatives; truncating after m terms gives an asymptotic series with error O(w**(-m-1)) times the m-th jump magnitude; this is the cheapest accurate method for large w.` |
| 1541 | `acf5de6c` | `Rule` | `Weakly singular endpoint integrands integral(0..1) x**a*f(x)*e**(i*w*x) dx, a>-1` | `use generalized Gauss-Jacobi rules, or the incomplete-gamma expansion f(x) = sum c_k x**k giving sum c_k * gamma-type moments integral(0..1) x**(a+k) e**(i*w*x) dx = incomplete gamma Gamma(a+k+1, -i*w)*(-i*w)**(-(a+k+1)) (lower incomplete); error geometric in the number of terms when f is entire and w*R<1; for large w use the asymptotic expansion in 1/w.` |
| 1542 | `e9dab3ca` | `Rule` | `Cauchy principal value Fourier integral (f with a pole on the real axis)` | `PV integral f(x) e**(-i*w*x) dx = limit of the symmetric exclusion; compute by subtracting the singular part: integral (f(x)-r/(x-x0))*e**(-i*w*x) dx + r*PV integral e**(-i*w*x)/(x-x0) dx and the second integral equals -i*pi*sign(w)*r*e**(-i*w*x0) in the PV sense; the regular remainder is computed by any oscillatory rule.` |
| 1543 | `2746f7e0` | `Rule` | `Hadamard finite part Fourier integral (strong singularity 1/(x-x0)**2)` | `FP value equals the derivative of the PV integral with respect to x0 and the transform of the generalized function pf 1/x**2 is -pi*\|w\|; compute by Taylor subtraction of the first two terms of f at x0 and add the exact FP of the model piece; the FP value is not the limit of symmetric cutoffs and differs from it by the term 2*f(x0)/eps that is dropped.` |
| 1544 | `5153700d` | `Rule` | `Logarithmic endpoint singularity ( log(x) factor )` | `use the generalized Gauss rule of Kolm-Rokhlin or Gauss with logarithmic weight; Filon-type extension with moments integral x**k*log(x)*e**(i*w*x) dx obtained by differentiating the gamma-type moment with respect to the exponent; the double exponential substitution x = exp(pi/2*sinh t) (Takahasi-Mori) also handles it at 10 to 12 digits.` |


#### P07.C03 FFT-Based Approximation of the Fourier Transform (Aliasing, Leakage, Windows)  (leaves 1545..1566, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1545 | `39b2d568` | `Rule` | `Poisson aliasing law` | `the trapezoid sum h*sum_k f(k*h)*e**(-i*w*k*h) equals sum_m F(w+2*pi*m/h) so the error of the discrete approximation to F(w) is the aliased sum over m != 0; for f analytic in a strip \|Im x\| < s it is of order exp(-2*pi*s/h); checked: f=exp(-x**2/2), w=1, h=1 gives error 2e-6, h=0.5 gives 2e-16 (consistent with exp(-(2*pi/h-w)**2/2) in Gaussian units).` |
| 1546 | `610001cf` | `Rule` | `Aliasing remedy rule` | `choose h so that \|F(w)\| < tol for all \|w\| >= pi/h - w_max (alias-free band); for f with unknown decay estimate F's decay from successive halvings of h and stop when the spectrum at the Nyquist edge is under tol relative to its peak.` |
| 1547 | `b86bd26f` | `Rule` | `Truncation (window) error law` | `truncating f to \|x\| <= L adds an error equal to the tail transform; for f ~ 1/(1+x**2) the error at frequency w is about (1/(w*L**2))*sin(w*L) (checked: w=2, L=10, 40, 160 gives 8.6e-3, 6.2e-4, 1.7e-5, a decay near L**(-2)), so slowly decaying tails need either a tail correction (asymptotic integral) or a much longer window than the main lobe suggests.` |
| 1548 | `042e085f` | `Rule` | `Leakage law` | `a rectangular window of length T convolves F with a Dirichlet kernel of main-lobe width 4*pi/T and sidelobes decaying 6 dB per octave with first sidelobe -13.3 dB; leakage error is O(1/(T*\|w-w0\|)) from a distant line at w0; any smooth taper changes this to O(1/(T*\|w-w0\|)**(k+1)) for taper smoothness k.` |
| 1549 | `37853824` | `Rule` | `Window table with measured constants` | `rectangular first sidelobe -13 dB, equivalent noise bandwidth (ENBW) 1.00 bin, null-to-null main lobe 2 bins; Hann -31.5 dB, ENBW 1.50, main lobe 4; Hamming -43 dB, ENBW 1.36, main lobe 4; Blackman -58 dB, ENBW 1.73, main lobe 6; Blackman-Harris four-term -92 dB, ENBW 2.00, main lobe 8; Kaiser(beta) sidelobe about -20*log10 of a function of beta with beta=8.6 giving about -90 dB; choose by required dynamic range versus resolution.` |
| 1550 | `3e0c4869` | `Rule` | `Zero-padding law` | `padding the data from N to M samples evaluates the same band-limited DTFT on a finer grid dw = 2*pi/(M*h) (sinc interpolation of the spectrum) and does not add information or resolution; use it to locate peaks (parabolic interpolation of the log magnitude gives frequency error of order 0.01 bin for a Hann window and 20 dB signal-to-noise) and to make the circular convolution linear, not to separate close lines.` |
| 1551 | `2d5241e2` | `Rule` | `Resolution criterion` | `two lines are separable when their spacing exceeds about the main-lobe half-width (1 bin for the rectangular window, 2 bins for Hann) and have amplitude ratio within the sidelobe level; below that use parametric estimators (Prony, MUSIC, ESPRIT, matrix pencil) which achieve resolution beyond 1/T at SNR cost (Cramer-Rao bound scale 1/(T*sqrt(SNR))).` |
| 1552 | `dc0a289b` | `Rule` | `Centered data and phase rule` | `compute F(w) = e**(-i*w*x0)*h*sum f(x0+k*h)*e**(-i*w*k*h) and apply fftshift/ifftshift consistently; a wrong origin multiplies the spectrum by a linear phase e**(i*w*delta) and is the most frequent bug; verify by checking that the transform of an even function is real.` |
| 1553 | `7c333405` | `Rule` | `Scaling to physical units` | `F(w_k) with w_k = 2*pi*k/(N*h) is approximated by h*e**(-i*w_k*x_0)*FFT(f)[k]; the factor h turns the sum into an integral and forgetting it changes the amplitude by exactly 1/h; Parseval check: sum\|F\|**2*dw/(2*pi) equals sum\|f\|**2*h to the aliasing error.` |
| 1554 | `b9db16de` | `Rule` | `Double sampling of derivatives for non-periodic data` | `when f is not periodic on the window the end jump makes the spectrum decay as 1/w (checked by Gibbs) and the FFT result has O(h) error per the Euler-Maclaurin term (f(b)-f(a))/2 at the ends; remedies are tapering, the endpoint-corrected trapezoid, Fourier continuation, or the Chebyshev/Filon route.` |
| 1555 | `ad9eed8b` | `Rule` | `Euler-Maclaurin endpoint correction of the FFT-trapezoid` | `for non-periodic smooth g(x)=f(x)*e**(-i*w*x) the trapezoid error is h**2/12*(g'(b)-g'(a)) - h**4/720*(g'''(b)-g'''(a)) plus higher odd-derivative terms; subtracting the first m terms using derivatives of f at the ends (known analytically or by Richardson) gives error O(h**(2m+2)); cost O(m) extra per frequency (with g' = (f' - i*w*f)*e**(-i*w*x) so the corrections are O(w**2*h**2) and need w*h < 1).` |
| 1556 | `fae42820` | `Rule` | `Dahlquist-Gragg style corrected trapezoid (Gregory-type end weights for FFT use)` | `modify the first and last p weights of the trapezoid by the Gregory coefficients (1/2, 1/12, 1/24, 19/720, 3/160 for the first five) so the rule has order p+1 for non-periodic f, without derivative information; the corrected sum is the FFT of weighted data plus O(p) end terms evaluated directly at each frequency, giving O(N log N + p*N).` |
| 1557 | `3977d7fd` | `Rule` | `Kapur-Rokhlin and Alpert end corrections` | `for integrands with endpoint singularities x**a (non-integer a) the trapezoid has error O(h**(a+1)); Alpert hybrid rules replace the end weights and nodes with tabulated values and recover order 2*m while keeping the central uniform grid so that the FFT still applies; coefficients are tabulated per a and order, not derivable in a line.` |
| 1558 | `2ed5faec` | `Rule` | `Fourier continuation (Bruno-Lyon FC-Gram, Huybrechs)` | `extend a non-periodic function smoothly to a periodic one on a larger interval with a precomputed Gram polynomial blend, then FFT; achieves spectral accuracy at cost O(N log N) with a constant overhead of about 1.2 to 2 in length; the continuation is non-unique and error depends on the extension length and on the number of Gram points (about 5 to 8).` |
| 1559 | `ba790f86` | `Rule` | `Fourier extension (Boyd, Huybrechs-Adcock-Hansen)` | `approximate f on [-1,1] by a Fourier series on [-T,T], T>1, via least squares; the system is ill-conditioned (condition about exp(c*N)) but regularization by truncated SVD at tolerance eps gives a stable approximation with error about eps and a rate exp(-c*N) for analytic f; cost O(N**2 log N) with the fast algorithm of Matthysen-Huybrechs.` |
| 1560 | `0aa40f19` | `Rule` | `Gibbs phenomenon law` | `the partial Fourier sum near a jump overshoots by the constant (Si(pi)/pi-1/2) = 0.0895 of the jump height and the width of the overshoot shrinks like 1/N but its height does not; the same applies to sampled-FFT reconstructions of discontinuous f; verify by computing Si(pi) = 1.8519.` |
| 1561 | `d82d33d8` | `Rule` | `Lanczos sigma filter` | `multiply the k-th coefficient by sinc(k/(N+1)) = sin(pi*k/(N+1))/(pi*k/(N+1)); reduces the Gibbs overshoot to about 1.2 percent of the jump at cost of broadening the transition to about 2*pi/N; equivalent to averaging the partial sum over a window of width 2*pi/N; convergence is O(1/N) near the jump and spectral away from it only for smoother filters.` |
| 1562 | `51a18ffa` | `Rule` | `Fejer (Cesaro) mean` | `the sigma_N partial sum with coefficients (1-\|k\|/(N+1)) has a nonnegative kernel (Fejer kernel) so it never overshoots and converges uniformly for continuous f; the penalty is rate O(1/N) even for smooth f (saturation); use it for positivity (probability density, power spectrum) not for accuracy.` |
| 1563 | `7e54f7db` | `Rule` | `Jackson and Vandeven filters` | `Jackson kernel (nonnegative, order O(1/N**2) for Lipschitz f) and the exponential filter sigma(eta) = exp(-alpha*eta**p), eta=k/N, alpha=-ln(eps_machine)=36 for double precision, with p>=2 even integer (Vandeven theory: error exp(-c*N*dist) away from the jump for filter order p proportional to sqrt(N)); choose p about 8 to 16 for N=64 to 256.` |
| 1564 | `266685bc` | `Rule` | `Gegenbauer reprojection (Gottlieb-Shu)` | `from the first N Fourier coefficients of a piecewise analytic f recover exponential accuracy on each smooth piece by projecting onto Gegenbauer polynomials C_m**lambda with lambda=m=beta*N and beta about 0.2; breaks if the jump positions are not known to within about 1/N (locate edges by concentration factors); diagnostics: the reconstruction error decays like exp(-c*N) only when m < alpha*N for the interval geometry.` |
| 1565 | `9ad0718c` | `Rule` | `Edge detection by concentration factors (Gelb-Tadmor)` | `the conjugate-sum S_N^sigma f(x) = sum -i*sign(k)*sigma(k/N)*f_hat(k)*e**(i*k*x) approximates the jump function [f](x) with error O(1/N)-type at non-edges; the polynomial concentration factors sigma(eta) = pi*eta, trigonometric sin(pi*eta)*pi/Si(pi) or exponential sigma(eta) = C*eta*exp(1/(alpha*eta*(eta-1))) trade resolution against noise.` |
| 1566 | `185d8b24` | `Rule` | `Eckhoff polynomial method` | `for jump locations known, correct the Fourier series using jump magnitudes [f**(m)] computed from the high-frequency tail of the coefficients; error O(N**(-m-1)) away from jumps; gives uniform convergence near the jump after the correction polynomial is added; unstable for large m (use m <= about 10).` |


#### P07.C04 Fractional, Chirp and Sinc-Interpolation Alternatives  (leaves 1567..1574, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1567 | `fb05de6c` | `Rule` | `Fractional Fourier transform (continuous)` | `F_alpha f(u) = sqrt((1-i*cot(alpha))/(2*pi)) * integral exp(i*(u**2+x**2)/2*cot(alpha) - i*u*x*csc(alpha)) f(x) dx, F_(pi/2) = Fourier; discrete fast algorithm by chirp multiplication, one convolution via FFT and a second chirp: cost O(N log N) with a 4N-length padded FFT, accuracy limited by the oversampling needed to resolve the chirp (sample count at least twice the time-bandwidth product).` |
| 1568 | `f1df4486` | `Rule` | `Fractional FFT for a zoomed spectrum (chirp-z / Bluestein-type)` | `evaluate F on the grid w_k = w0 + k*dw with dw independent of the sample spacing using w_k*x_j = (k**2+j**2-(k-j)**2)/2*dw*h; this is the standard zoom transform: cost 3 FFTs of length >= N+K-1; gives K spectral samples of a narrow band with no wasted resolution and no need to zero-pad to N*h*dw/(2*pi) points.` |
| 1569 | `8ba95914` | `Rule` | `Sinc-interpolation of the transform (Whittaker-Shannon in frequency)` | `if f is supported on [-L,L] then F is entire of exponential type L and F(w) = sum F(m*pi/L) sinc(L*w/pi - m); truncating to \|m\| <= M has error decaying slowly (about 1/M) so use oversampled (pi/(q*L)) data with a smooth kernel (raised cosine, Kaiser) for geometric decay in M.` |
| 1570 | `1f9759a6` | `Rule` | `Shannon and Paley-Wiener bounds` | `f in PW_sigma (spectrum in [-sigma,sigma]) is determined by f(k*pi/sigma) and the truncated cardinal series has error at most about \|\|f\|\|_inf * (some constant)/sqrt(M) for bounded f, much smaller for oversampled and regularized (Gaussian-regularized) cardinal series, whose error decays as exp(-c*m) with c about pi*(1-1/q)/2 for oversampling q and m kernel terms (Strohmer-Tanner form; constant unchecked).` |
| 1571 | `b9bf6ead` | `Rule` | `Uncertainty trade-off rule` | `for window length T and bandwidth B the time-bandwidth product satisfies T*B >= 1/2 (rms widths: sigma_t*sigma_w >= 1/2, equality for Gaussians); a signal limited to both can only be approximated: prolate spheroidal wave functions give the optimal energy concentration, with about 2*T*B eigenvalues near 1 (Landau-Pollak) and a sharp roll-off to zero over O(log(T*B)) indices.` |
| 1572 | `c01c6eae` | `Rule` | `Slepian multitaper estimator` | `use K = 2*N*W - 1 discrete prolate spheroidal sequences as tapers, average the K eigenspectra; variance reduces by about 1/K and bias is controlled by the bandwidth W (resolution 2*W/N); the DPSS are computed as eigenvectors of a symmetric tridiagonal matrix at cost O(N log N) with Lanczos and are robust where the Hann window leaks.` |
| 1573 | `9d9c5aab` | `Rule` | `Zak/Gabor alternative for non-stationary f` | `when F(w) is not the right object because frequency content varies with x, use the STFT (window g, resolution trade by Heisenberg), Gabor frames (critical density ab=1 not stable, oversample ab<=1/2 for stable dual windows), wavelets (constant-Q) or the Wigner-Ville distribution (quadratic, interference terms); see the catalogs under transforms for those transforms.` |
| 1574 | `b5103098` | `Rule` | `Window design for the STFT of a chirp` | `the instantaneous frequency of exp(i*c*x**2/2) is c*x so a Gaussian window of width sigma gives the best concentration at sigma = c**(-1/2) and the smeared spectral width is about sqrt(c); fractional-FT order alpha = -arctan(c) compacts the chirp to a single frequency (rotation of the time-frequency plane).` |


#### P07.C05 Non-Uniform Sampling and Gridding  (leaves 1575..1588, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1575 | `887b519e` | `Rule` | `NUFFT type 1 (non-uniform points to uniform modes)` | `f_k = sum_j c_j*e**(i*s*k*x_j) evaluated by spreading c_j onto an oversampled fine grid with a compact kernel phi, FFT of the fine grid, and deconvolution by dividing by phi_hat(k); cost O(N log N + M*w**d) with kernel width w = log10(1/eps)+1 for the exponential-of-semicircle (ES) kernel at upsampling sigma = 2 (documented FINUFFT parameters); error eps at w about 7 digits per 8 grid points.` |
| 1576 | `d56a24eb` | `Rule` | `NUFFT type 2 (uniform modes to non-uniform points) and type 3 (non-uniform to non-uniform)` | `type 2 is the adjoint of type 1 (deconvolve, FFT, interpolate with the same kernel); type 3 combines a type 1 on a rescaled grid and a type 2 and costs O(N log N + M) with the space-bandwidth product replacing the grid size; the tolerance eps is relative to the l2 norm, not pointwise.` |
| 1577 | `f8377d6d` | `Rule` | `Exponential of semicircle kernel (Barnett-Magland-af Klinteberg)` | `phi(z) = exp(beta*(sqrt(1-z**2)-1)) on \|z\| <= 1 with beta = 2.30*w, width w grid points, for upsampling sigma = 2; its Fourier transform decays as needed for error about 10**(-w+1) and it has about the same spreading cost as Kaiser-Bessel with a cheaper evaluation (no Bessel function); failure: for sigma = 1.25 the width must rise by about 1.6 times at the same eps and then beta changes (beta = gamma*pi*w*(1-1/(2*sigma)) with gamma about 0.97).` |
| 1578 | `830acc79` | `Rule` | `Gaussian and Kaiser-Bessel kernels` | `Greengard-Lee Gaussian spreading needs width about 2x larger than ES at sigma=2 for the same eps; Kaiser-Bessel with beta=pi*sqrt((w/sigma)**2*(sigma-1/2)**2-0.8) (Beatty rule) is near-optimal; min-max interpolation (Fessler-Sutton) is optimal per accuracy but needs a per-grid table; choose ES or KB for new code.` |
| 1579 | `7d2ccff6` | `Rule` | `Dutt-Rokhlin and Fourier-series interpolation NUFFT` | `interpolate F by a truncated Taylor-like local expansion in the exponentials; the original NUFFT had cost O(N log N + M*log(1/eps)) with worse constants than modern kernel spreading; keep only for matching legacy results.` |
| 1580 | `3f85a015` | `Rule` | `Gridding (radio astronomy, MRI) with density compensation` | `convolve non-uniform samples with kernel and divide by sample density; use Voronoi cell areas, Jackson weights or iterative Pipe-Menon weights (w <- w/(C*w) with C the convolution matrix); the reconstruction is the adjoint F**H W y, not the inverse, so image ghosts remain without iterative refinement; PSF-based diagnostic: the gridding point-spread function should be a delta to within kernel error.` |
| 1581 | `02366512` | `Rule` | `Least-squares non-uniform Fourier inversion` | `minimize \|F x - y\|**2 + lambda*R(x) with conjugate gradient on the normal equations F**H W F x = F**H W y; each iteration uses one NUFFT type 2 and one type 1 or a Toeplitz embedding (circulant FFT of the Gram kernel, cost 2 FFTs of size 2N per iteration in 1D); the iteration count is the regularizer (semi-convergence); condition number grows with the largest gap among x_j.` |
| 1582 | `496f32c0` | `Rule` | `Margolis-Eldar and Feichtinger-Groechenig non-uniform sampling` | `reconstruction of a bandlimited function from irregular samples is stable if the maximum gap is below the Nyquist (Beurling density D > 1 for PW_pi up to unit scale) and Voronoi weighting gives convergence of the Feichtinger-Groechenig iteration with rate delta*Omega/pi < 1 where delta is the maximal gap and Omega the bandwidth; the Margolis-Eldar optimal-weight formulation gives the same stability conditions in the Toeplitz setting.` |
| 1583 | `ac5b887c` | `Rule` | `Lomb-Scargle periodogram` | `for samples (t_j, y_j) with arbitrary spacing P(w) = (1/2) * { [sum y_j*cos(w*(t_j-tau))]**2 / sum cos**2(w*(t_j-tau)) + [sum y_j*sin(w*(t_j-tau))]**2 / sum sin**2(w*(t_j-tau)) } with tan(2*w*tau) = sum sin(2*w*t_j)/sum cos(2*w*t_j); it equals the least-squares sinusoid fit; exact evaluation costs O(N*K); Press-Rybicki extirpolation reduces it to O(N log N) with error about 1e-3 at 4 point extirpolation.` |
| 1584 | `74334078` | `Rule` | `Generalized Lomb-Scargle with floating mean and per-point weights (Zechmeister-Kuerster)` | `add a constant offset in the fit and weights 1/sigma_j**2; remedy for the bias when the data mean is not removed or the phase coverage is incomplete; false alarm probability P(Z > z) about 1-(1-exp(-z))**M for M independent frequencies (Horne-Baliunas); the spectral window (sampling pattern) creates aliases at 1/Delta_t spacing diagnostic.` |
| 1585 | `0077e30f` | `Rule` | `Compressed sensing recovery for sparse spectra` | `for a k-sparse F in dimension N sampled at m random points of the inverse DFT, m about C*k*log(N) (or k*log**4(N) in the worst-case theory) suffices for l1 recovery (basis pursuit) when the restricted isometry holds; algorithms: orthogonal matching pursuit O(k*m*N), CoSaMP, ISTA/FISTA with NUFFT; failure: off-grid frequencies (basis mismatch) cause leakage, use atomic-norm or super-resolution (Candes-Fernandez-Granda separation 2/T).` |
| 1586 | `fcf58ded` | `Rule` | `Super-resolution by atomic norm and Prony-type methods` | `for spikes with separation above 2/T (T = observation length) exact recovery from low-frequency data via total-variation-norm minimization (semidefinite program of size N+1) is stable with noise amplification growing like the super-resolution factor to the power 2*(lambda-1) (lambda = number of clustered spikes); below the separation condition conditioning is exponentially bad (about exp(c*lambda)).` |
| 1587 | `cb022d96` | `Rule` | `Barycentric (rational) NUFFT interpolation for few non-uniform targets` | `for M much smaller than N evaluate F at the targets through the barycentric formula on a Chebyshev grid of oversampled FFT values at O(N log N + M*q) with q the interpolation degree; competitive when the kernel width would exceed q.` |
| 1588 | `e9ce5e12` | `Rule` | `Sparse FFT (sFFT, Hassanieh-Indyk-Katabi-Price, and the Sparse DFT) for exactly or approximately k-sparse N-point spectra` | `sub-linear runtime O(k*log N) through bucketization (aliasing by subsampling plus random permutations); see the parts DFT and FFT of discrete/transformations for details; for the continuous transform it applies after sampling at the rate dictated by the support.` |


#### P07.C06 Asymptotic and Singularity-Based Approximations of F(w) for Large w  (leaves 1589..1598, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1589 | `1225936b` | `Rule` | `Integration-by-parts expansion` | `for f in C**(m) with f**(j) integrable and endpoints/jumps at x_1..x_J, F(w) = sum_{j=0..m-1} (1/(i*w))**(j+1) * sum_J ([f**(j)](x_J) * e**(-i*w*x_J)) + O(w**(-m-1)) where [f**(j)](x_J) = f**(j)(x_J-) - f**(j)(x_J+); first nonzero jump determines the leading decay; when all derivatives are continuous F decays faster than any power (the decay then reflects analytic width).` |
| 1590 | `edc13ebb` | `Rule` | `Algebraic singularity contribution (Lighthill): if f(x) ~ A*(x-x0)_+**a + B*(x-x0)_-**a near x0 (a > -1, non-integer), then F(w) ~ Gamma(a+1)*e**(-i*w*x0) * (A*(i*w)**(-(a+1)) + B*(-i*w)**(-(a+1))) for w` | `+inf; logarithmic singularities replace the gamma factor by its derivative; checked on x**a: F(w) = Gamma(a+1)/(i*w)**(a+1) for one-sided; use to predict the asymptotic tail before choosing h.` |
| 1591 | `62cda819` | `Rule` | `Stationary-phase leading term: integral f(x)*e**(i*w*g(x)) dx ~ sum_{x0: g'(x0)=0} f(x0)*sqrt(2*pi/(w*\|g''(x0)\|))*e**(i*w*g(x0) + i*(pi/4)*sign(g''(x0))) for w` | `inf; the first correction is relative O(1/w) with explicit coefficient involving f'', g''', g'''' (Erdelyi); error is the O(1/w) relative correction plus the endpoint terms O(1/w) absolute which dominate when no stationary point exists in the interior.` |
| 1592 | `aadabd35` | `Rule` | `Uniform asymptotics (Chester-Friedman-Ursell, Bleistein) for coalescing saddle points` | `when two stationary points merge (g' and g'' vanish) the stationary-phase formula diverges; use the cubic transformation to an Airy integral: result in Ai(-w**(2/3)*zeta) and Ai' with a smooth map zeta(x0 parameters); gives uniform error O(1/w) across the transition and is essential near caustics and turning points.` |
| 1593 | `92a9620b` | `Rule` | `Watson lemma for the Laplace-type endpoint: integral(0..inf) e**(-w*t) t**(a-1) sum c_k t**k dt ~ sum c_k Gamma(a+k)/w**(a+k) for w` | `inf (Re a > 0); the Fourier case follows by w -> i*w and a rotation of the contour, valid when f is analytic in a sector containing the rotated ray; this is the method by which the singularity table above is proved.` |
| 1594 | `39ea0a40` | `Rule` | `Method of steepest descent (Debye) for e**(w*phi(z))` | `the leading term sqrt(2*pi/(w*\|phi''(z0)\|)) * e**(w*phi(z0)) per saddle, relative error series 1 + c1/w + c2/w**2 + O(w**(-3)); Stokes phenomenon: the coefficient of a subdominant saddle jumps across the Stokes line by a Stokes multiplier (half-jump on the line), so a continued asymptotic formula cannot be used across it without hyperasymptotics (Berry-Howls).` |
| 1595 | `b10a35d6` | `Rule` | `Borel summation of divergent asymptotic series from the Fourier asymptotics` | `when the series sum a_k/w**k diverges factorially (a_k ~ k!/A**k) truncate at the smallest term k about A*w, with remaining error exp(-A*w) (optimal truncation); Borel-Pade or Berry smoothing of the Stokes switch gives error beyond all orders; failure: the Borel transform singularity on the positive axis makes the sum non-unique (lateral Borel sums differ by an exponentially small imaginary part).` |
| 1596 | `4d305757` | `Rule` | `Hyperasymptotics and exponential improvement (Dingle, Berry-Howls)` | `re-expand the remainder of a truncated series as a new Borel-type integral with its own error cut; repeated levels reach error exp(-k*A*w) at the k-th level; practical value when the exponential terms are the answer (transseries with sectors); cost requires the late-term (resurgent) coefficients, available for Airy-type but not for general f.` |
| 1597 | `96225d00` | `Rule` | `Pade approximation of the asymptotic series` | `construct [L/M] Pade of sum a_k z**k with z = 1/w and L+M+1 terms; for series with Stieltjes structure (moment of a positive measure) convergence is monotone and error bounds follow from Pade bracketing; improves accuracy 2 to 6 digits over plain truncation at moderate w; failure: spurious poles (Froissart doublets) near the evaluation point.` |
| 1598 | `859036fb` | `Rule` | `Poisson-summed saddle expansion for lattice sums of oscillatory terms (Berry-Mount, Voronoi)` | `sums sum_n f(n)*e**(i*w*n) are converted to an integral plus a sum over m of transforms of f at shifted frequencies w+2*pi*m so that only the m with a stationary point contribute; used when the direct sum is over a long range; the wrap-around frequencies w+2*pi*m are the alias contributions.` |


#### P07.C07 Rational, Exponential-Sum and Prony-Type Approximation  (leaves 1599..1611, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1599 | `5b2f4de1` | `Rule` | `Exponential sum approximation of a decaying kernel` | `approximate f(x) by sum_{j=1..M} c_j*exp(-a_j*x) (Beylkin-Monzon, Hankel-matrix balanced truncation); then the Fourier or Laplace transform is the rational function sum c_j/(a_j+i*w), exact for the model, evaluated in O(M) per frequency; for completely monotone f the best M-term approximation to error eps needs M about log(1/eps)*log(range) terms.` |
| 1600 | `d9b63da0` | `Rule` | `Beylkin-Monzon modified Prony / Hankel SVD (approximation of f(k*h) = sum c_j*z_j**k)` | `build the Hankel matrix H_(k,l) = f((k+l)*h), compute its SVD or Takagi factorization, take the singular vector at the singular value near eps to read the polynomial whose roots are z_j; the nodes are accurate to about eps/sigma_min conditioning and the method succeeds when the singular values drop to below eps within about 2M, fails when the dominant roots are clustered (condition exp(cM)).` |
| 1601 | `f2229da7` | `Rule` | `Matrix pencil and ESPRIT estimation of exponentials` | `form the shifted Hankel matrices Y_0, Y_1 and compute generalized eigenvalues of Y_1 v = lambda*Y_0 v to get z_j = exp(-a_j*h); more stable than polynomial-rooting Prony; noise sensitivity about 1/sigma_M(Y_0); cost O(N*L**2) for pencil parameter L between N/3 and N/2; the amplitudes follow from a Vandermonde least-squares solve.` |
| 1602 | `a863abc3` | `Rule` | `Prony failure modes` | `ill-conditioned root-finding when z_j lie near the unit circle with spacing under 1/N (separation condition), noise causing spurious extra exponentials (overestimate the model order, then drop modes with tiny amplitude), nonexponential f (finite-order model error remains); diagnostics: singular values of the Hankel matrix before truncation, residual of the fit, stability under noise resampling.` |
| 1603 | `0b132cd5` | `Rule` | `Gaussian sum approximation (sum of Gaussians)` | `approximating 1/r, r**(-s) or a radially symmetric f by sum c_j*exp(-a_j*r**2) with M about O(log(1/eps)*log(R/r_min)) terms (Beylkin-Monzon, Hackbusch) turns the Fourier transform into a sum of Gaussians in frequency with an analytic expression (pi/a_j)**(d/2)*exp(-w**2/(4*a_j)); used for Ewald-type methods and kernel-independent fast Fourier approximations; the band-limited cut gives the FFT-friendly kernel.` |
| 1604 | `6339e536` | `Rule` | `Rational approximation (AAA, Pade-Hermite) of F(w)` | `the AAA algorithm (Nakatsukasa-Sete-Trefethen) builds a barycentric rational of type (m,m) by greedy support point choice with linear least squares, to error near the noise level in O(m**3*N) time; the poles of F identify the exponents in f (inverse transform by residues); fails when F has a branch cut (poles accumulate along the cut, giving a spurious Poisson cloud).` |
| 1605 | `c8e73c40` | `Rule` | `Chebyshev/Remez approximation for F(w) on a finite band` | `when F(w) is wanted only for \|w\| <= W at moderate accuracy tabulate the transform on Chebyshev nodes (cost M quadratures) and interpolate by the barycentric formula with error exp(-c*M) for analytic F; for functions F with oscillation (because f has compact support of length L) require M about L*W*e/2 + log(1/eps) nodes.` |
| 1606 | `40065abb` | `Rule` | `Rational Fourier transform of Pade inputs` | `if f has a Pade/rational representation in a half-plane, F(w) is a finite sum of exponentials times polynomial; the Fourier series of a piecewise rational function reduces to ratios of trigonometric polynomials and the exact transform reduces to residue sums; the approximation f ~ r(x) is stable only when the poles of r stay off the real axis by a margin larger than the sample step.` |
| 1607 | `704e8681` | `Rule` | `Fourier-Pade (Fourier-Pade approximation of Geer)` | `replace the truncated Fourier series of a non-periodic analytic function by a rational function in e**(i*x) of type [N/M] built by Pade on the Fourier coefficients; error decay exp(-c*N) with rate not restricted by periodic boundary conditions (no Gibbs for piecewise analytic f); sensitive to coefficient noise through the Hankel conditioning.` |
| 1608 | `b4365efb` | `Rule` | `Meijer G and Mellin-Barnes route` | `if f(x) is a G-function (G**(m,n)_(p,q)) then F(w) is another G-function with the argument inverted and parameters mapped by the Fourier-Mellin rule; the numerical evaluation uses the Mellin-Barnes contour integral integral of a quotient of gamma functions times z**s ds/(2*pi*i) with steepest descent or the residue series (convergent for p<q and small \|z\| or large \|z\| in the dual form); applies to Bessel, Struve, Airy, hypergeometric-type f; the connection formula must be applied across \|arg z\| = (m+n-(p+q)/2)*pi.` |
| 1609 | `381951c2` | `Rule` | `Fox H and Mellin route for non-integer exponents` | `for f = x**a*e**(-x**b) the Mellin transform is a gamma quotient and the Fourier transform is a Fox H-function; numerical evaluation by the residue series (convergent for 0<b<1 or large w) or by the Mellin-Barnes quadrature on a vertical line with trapezoid in the imaginary direction, which converges exponentially because of the gamma decay.` |
| 1610 | `3b61eb49` | `Rule` | `Special function reduction` | `Fourier transforms of x**(a)*K_nu(x), J_nu(x)/x**mu, Bessel products and exp(i*x**2) reduce to hypergeometric functions 2F1, 1F1, confluent U (the table of Erdelyi and Gradshteyn-Ryzhik); evaluate them with the connection formulas valid at the actual argument region (series near zero, asymptotic expansion for large argument, Pade-uniform otherwise), not by plain Taylor summation, which loses all digits for \|z\| beyond about 20.` |
| 1611 | `d8560e5d` | `Rule` | `Fresnel-integral reductions` | `the transform of e**(i*a*x**2) is sqrt(pi/(-i*a))*e**(i*w**2/(4*a)) (a real nonzero, exact via Gaussian continuation); windows of finite length lead to Fresnel integrals C(z), S(z) evaluated by the Boersma/Cody rational approximations, or by continued fractions for large z where cancellation is severe.` |


#### P07.C08 Distributional and Regularized Transforms  (leaves 1612..1619, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1612 | `1c678e10` | `Rule` | `Abel and Gauss regularization of non-integrable f: F(w) = limit_(eps->0) integral f(x)*e**(-eps*x**2)*e**(-i*w*x) dx (Gauss) or e**(-eps*\|x\|) (Abel) gives the tempered-distribution transform for polynomially bounded f: 1` | `2*pi*delta(w), x**n -> 2*pi*i**n*delta**(n)(w), e**(i*a*x) -> 2*pi*delta(w-a); numerically replace delta by a Gaussian of width eps and choose eps about the frequency resolution 2*pi/T.` |
| 1613 | `f12d0988` | `Rule` | `Hadamard finite part and homogeneous distributions` | `pf \|x\|**a with a not equal to -1, -3, -5 (odd negative integers): FT is -2*sin(pi*a/2)*Gamma(a+1)*\|w\|**(-a-1); sign(x)\|x\|**a: -2i*cos(pi*a/2)*Gamma(a+1)*sign(w)*\|w\|**(-a-1) valid for a not equal to -2, -4, -6; at the exceptional exponents the transforms contain logarithms: FT of pf 1/\|x\| is -2*(log\|w\|+gamma) + const; use these as building blocks for f with power-law behaviour.` |
| 1614 | `8c6f5a83` | `Rule` | `Principal value 1/x and Heaviside: FT of PV(1/x) is -i*pi*sign(w); FT of H(x) is pi*delta(w) + 1/(i*w) (PV); numerical form: transform of H(x)*e**(-eps*x) = 1/(eps+i*w), then let eps` | `0 as a limit in the sense of distributions; direct FFT on a finite window reproduces the PV through a Dirichlet kernel and shows Gibbs oscillations.` |
| 1615 | `fa655bc5` | `Rule` | `Gaussian regularization with error control` | `for f polynomially growing replace f by f*e**(-x**2/(2*sigma**2)) and the transform becomes a convolution of F with a Gaussian of width 1/sigma: F_sigma = (F * G_(1/sigma)); error in the weak sense is O(sigma**(-2)) for smooth test functions and the result is stable to evaluate by FFT; choose sigma with sigma*T_window large enough that the truncation is below tolerance.` |
| 1616 | `f67f0f0d` | `Rule` | `Fourier transform of a periodic function or of a train` | `f(x+P)=f(x) has the transform sum_k 2*pi*c_k*delta(w-2*pi*k/P); a sampled version is a line spectrum, and the finite-window computation shows lines broadened to the window kernel width, so peak height reads the amplitude only when the window contains an integer number of periods (otherwise scalloping loss up to 3.9 dB for rectangular, 1.42 dB for Hann).` |
| 1617 | `9b3885fe` | `Rule` | `Poisson summation as an exact fallback for lattice sums` | `sum_n f(n) = sum_k F(2*pi*k) for f, F decaying; use it to accelerate slowly convergent series: if F decays much faster than f the right side converges in few terms (Gaussian with sigma large: both sides converge, theta-function identity); the two-sided trapezoid error exp(-2*pi*s/h) above is the same statement.` |
| 1618 | `e813030b` | `Rule` | `Fourier transform of a tempered measure with fractal support (Cantor, Weierstrass)` | `decay of F(w) is not O(1/w) in general; Rajchman property and Fourier dimension give the average decay \|F(w)\|**2 ~ w**(-D_F) in mean; numerical FFT of the measure requires box-counting-based resolution and gives only mean spectral exponents, not pointwise values; check with the transform of the middle-third Cantor measure prod cos(w/3**k).` |
| 1619 | `0e0abdb8` | `Rule` | `Sampling theorem for tempered distributions (Schwartz-Paley-Wiener)` | `a distribution with compactly supported FT of support in [-B,B] is determined by samples at spacing pi/B only when it is a function of bounded growth; with delta functions the samples are ill defined and one must sample after convolution with a test function (smoothing), which then fixes the unit of resolution.` |


#### P07.C09 Noisy Data, Deconvolution and Spectral Estimation  (leaves 1620..1628, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1620 | `724ff427` | `Rule` | `Wiener filter` | `given y = h*x + n estimate X by X_hat = conj(H)*S_x/(\|H\|**2*S_x + S_n) * Y; minimizes expected squared error for stationary signal and noise with known power spectral densities; cost O(N log N); failure: when S_x or S_n are misestimated (sensitive when \|H\| is near zero and S_x/S_n is large), producing ringing; diagnostics: the residual spectrum Y - H*X_hat should look like S_n.` |
| 1621 | `dbc3eb15` | `Rule` | `Tikhonov-regularized Fourier deconvolution` | `X_hat = conj(H)*Y/(\|H\|**2 + lambda) with lambda chosen by the L-curve, the discrepancy principle (\|y - h*x\| = sigma*sqrt(N)) or generalized cross-validation; the noise amplification per frequency is at most 1/(2*sqrt(lambda)) and the bias in each frequency is the factor lambda/(\|H\|**2+lambda) times the true spectrum; relation to Wiener: lambda = S_n/S_x.` |
| 1622 | `95154b5c` | `Rule` | `Welch, Bartlett and Blackman-Tukey spectral estimators` | `Welch (averaged windowed periodograms with 50 percent overlap on Hann) reduces variance roughly in proportion to the number of segments (about 1.8 times the non-overlapped count for a Hann window at 50 percent overlap) at the price of resolution 1/segment length; use when noise power estimation dominates; the plain periodogram has 100 percent standard error whatever N.` |
| 1623 | `882623b2` | `Rule` | `Multitaper and Thomson adaptive weights` | `with K tapers the estimator S(w) = sum d_k**2*\|y_k(w)\|**2/sum d_k**2 with adaptive weights d_k(w) = sqrt(lambda_k)*S(w)/(lambda_k*S(w)+(1-lambda_k)*sigma**2) bounding broadband bias; the F-test for harmonic lines compares the line amplitude with the local multitaper background and is distributed F(2,2K-2).` |
| 1624 | `267ec7c0` | `Rule` | `Autoregressive (maximum entropy, Burg) spectrum` | `fit an AR(p) model by Burg's algorithm (stable, lattice, O(N*p)); spectrum S(w) = sigma**2/\|1+sum a_k*e**(-i*k*w)\|**2 has resolution beyond 1/T for short records; failure: order selection (use AIC/MDL) and line splitting (spurious double peaks) for sinusoids in noise at high SNR; the AR estimate of line height is not proportional to power.` |
| 1625 | `7b87b7cf` | `Rule` | `Cadzow denoising and total-least-squares Hankel projection` | `alternate between projecting the Hankel matrix of the data onto rank-M and averaging anti-diagonals; converges in about 10 iterations to a rank-M Hankel matrix; improves SNR for sums of M exponentials at cost O(N*L*M) via randomized SVD; diagnostic: the singular value gap sigma_M/sigma_(M+1).` |
| 1626 | `a81f9845` | `Rule` | `Noise bias of the periodogram magnitude` | `for a spectral line with amplitude A in noise of variance sigma**2 the periodogram magnitude follows a noncentral chi-square law with positive bias of one noise power; estimate the unbiased power with the noncentral correction and prefer the amplitude from complex demodulation or the least-squares sinusoid at the located frequency (Cramer-Rao bound for a real sinusoid of amplitude A in noise variance sigma**2: frequency variance about 12*sigma**2/(A**2*N**3) rad**2 per sample**2; constants depend on convention).` |
| 1627 | `00e21a76` | `Rule` | `Phase noise and the reading of a complex transform` | `the phase of F(w) has meaning only where \|F\|>noise; with additive noise of standard deviation s the phase error is about s/\|F\|; unwrap phase along w with a continuity criterion and a margin (Itoh), or fit the group delay by the smoothed derivative of the phase; fails when the sample spacing is above the true phase slope (delay larger than T/2).` |
| 1628 | `de58ff18` | `Rule` | `Sparse-in-frequency deconvolution (CLEAN, l1)` | `CLEAN iteratively subtracts a fraction (loop gain 0.1) of the peak convolved with the PSF until the residual is noise-level; it is a matching pursuit (greedy l1-type) and gives sparse models; the l1 and TV variants (FISTA) give convergence O(1/k**2) in objective; diagnostic: residual whiteness and absence of structure in the dirty-beam sidelobes.` |


#### P07.C10 Higher Dimension, Hankel Reduction and Radial Symmetry  (leaves 1629..1647, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1629 | `4d22e1d8` | `Rule` | `Hankel reduction of the radial Fourier transform` | `for f(x)=f(r) in R**d, F(k) = (2*pi)**(d/2) * k**(-(d/2-1)) * integral(0..inf) f(r)*J_(d/2-1)(k*r)*r**(d/2) dr; d=2 gives the Hankel transform of order 0 and d=3 the sine-transform form 4*pi/k * integral f(r)*sin(k*r)*r dr; reduces the d-dimensional cost to a 1D oscillatory integral with Bessel kernel.` |
| 1630 | `3fb32e1f` | `Rule` | `Quasi-discrete Hankel transform (Guizar-Sicairos-Gutierrez-Vega, QDHT)` | `sample at zeros j_k of J_nu with the orthogonal matrix Y_(mn) = (2/S)*J_nu(j_m*j_n/S)/(\|J_(nu+1)(j_n)\|*\|J_(nu+1)(j_m)\|) with S = j_(N+1); cost O(N**2) matrix product with machine-precision unitarity; accurate for band-limited and compact f when N is large enough that j_N/ (2 pi) exceeds the bandwidth; no fast algorithm (O(N**2)) but robust.` |
| 1631 | `88d8f0de` | `Rule` | `FFTLog (Hamilton 2000)` | `the Hankel transform integral f(r) J_nu(k*r) r dr is a convolution in log r, so sample at log-spaced points, FFT, multiply by the analytic Mellin kernel (gamma-function ratio) and inverse FFT; cost O(N log N); needs a bias exponent q to avoid poles in the gamma ratio; ringing for f not power-law at the ends is controlled by the low-ringing condition (choice of the central k*r) and by padding.` |
| 1632 | `f6d67da9` | `Rule` | `Ogata-Hankel quadrature (see above) for single frequencies` | `zeros-based double-exponential rule, cost O(N_nodes) per frequency, convergent for any f analytic in a sector, preferred for a few frequencies; QDHT or FFTLog preferred for the whole spectrum.` |
| 1633 | `07c8626f` | `Rule` | `Hankel transform via asymptotic splitting (Cree-Bones, Siegman)` | `for a long oscillatory tail J_nu(z) ~ sqrt(2/(pi*z))*(cos(chi)*P(z) - sin(chi)*Q(z)), chi = z - nu*pi/2 - pi/4; integrate up to the point where the Hankel asymptotic series (error below eps) applies, then switch to cell-sum with epsilon-algorithm; the switch point is about z > max(nu**2, 25)/2 for 12 digits.` |
| 1634 | `46c5c777` | `Rule` | `Two- and three-dimensional Fourier by tensor FFT` | `cost O(N**d log N) in memory N**d; row-column decomposition; aliasing and leakage laws are separable (error is the sum of the 1D errors); the Gibbs phenomenon is directional (a jump across an oblique line gives a halo of radius 1/N along the normal); use anisotropic windows (Gaussian taper in each dimension) to control it.` |
| 1635 | `ce67a400` | `Rule` | `Fourier quadrature higher dimension` | `for d>=4 and F(k)=integral f(x)e**(-i*k.x) dx over a bounded domain use rank-1 lattice rules (error O(N**(-alpha+eps)) for functions in Korobov spaces of smoothness alpha, N points, with component-by-component constructed generating vectors), Smolyak sparse grids (error O(N**(-r)*(log N)**((d-1)(r+1))), points O(N*(log N)**(d-1))) or Monte Carlo with importance sampling (error N**(-1/2), independent of d); oscillation forces N proportional to the number of cycles per dimension.` |
| 1636 | `4b52b136` | `Rule` | `Spherical harmonic and Fourier-Bessel expansion` | `plane wave e**(i*k.x) = 4*pi*sum_l i**l*j_l(k*r)*sum_m Y_lm(khat)*conj(Y_lm(xhat)) (3D) reduces the transform of a function with expansion f(r,theta,phi)=sum f_lm(r)*Y_lm to F_lm(k)=4*pi*(-i)**l * integral f_lm(r)*j_l(k*r)*r**2 dr; truncation at l_max about k*R + 10 gives error super-exponentially small for l > e*k*R/2 (Bessel decay); fast spherical harmonic transforms cost O(N**2 log**2 N) for N**2 sample points.` |
| 1637 | `5fd97901` | `Rule` | `Radon (projection-slice) route` | `the d-dimensional Fourier transform on a line through the origin equals the 1D transform of the Radon projection onto that line; used in tomography (filtered back-projection with Ram-Lak or Shepp-Logan filters; angular sampling theorem requires about pi*N/2 projections for N detector samples); when only a few projections are available use algebraic or TV-regularized reconstruction.` |
| 1638 | `01834f8e` | `Rule` | `Polar and spiral Fourier sampling` | `Fourier data on radial lines or spirals need non-uniform FFT (type 1/2 with density compensation) or the pseudo-polar FFT (Averbuch et al.), which is exact in the sense of a unique interpolation-free fast algorithm with a fast inverse in O(N**2 log N) for an N x N image; the linogram and pseudo-polar grids avoid kernel error entirely.` |
| 1639 | `16c4ad2a` | `Rule` | `Fourier transform on non-Euclidean groups and sphere` | `the transform on the circle, torus, sphere and SO(3) uses the characters, spherical harmonics and Wigner D-functions respectively with the fast algorithms of Driscoll-Healy (O(N log**2 N) per degree, sampling theorem with 2L samples per angle) rather than approximating by the Euclidean transform; accuracy 1e-13 requires care in recurrence for associated Legendre functions (use the normalized three-term recurrence in the appropriate direction).` |
| 1640 | `4b70dc9a` | `Rule` | `Windowed local Fourier (Gabor, STFT) numerical rule` | `a window w of length L and hop H=L/4 gives redundancy 4 and stable analysis/synthesis with the canonical dual window; Gaussian window of standard deviation sigma_t gives time-frequency uncertainty at the Heisenberg limit; diagnostics: reconstruction error of the overlap-add synthesis less than 1e-12 when sum of squared windows is constant.` |
| 1641 | `73c2f3b1` | `Rule` | `Validated numerics for the Fourier integral` | `enclose F(w) by interval arithmetic (Arb rigorous integration with Gauss-Legendre nodes and Taylor bounds, mid-radius with a bound on f''), or by the a posteriori bound from the Poisson-summation tail (rigorous bound on sum_(m != 0) \|F(w+2*pi*m/h)\| from a bound on f's analyticity strip); cost 10 to 100 times plain double; used for computer-assisted proofs and for reference tables.` |
| 1642 | `3f1eb12a` | `Rule` | `Rigorous truncation bound` | `for f with \|f(x)\| <= C*\|x\|**(-p) (p>1) the tail contribution to F(w) is at most 2*C*L**(1-p)/(p-1); with one integration by parts for oscillatory tails the bound improves to the order C*L**(-p)/\|w\|, so the window length needed for tolerance tol is L about (C/(w*tol))**(1/p) when w is large.` |
| 1643 | `211794eb` | `Rule` | `Rigorous aliasing bound` | `for f analytic in the strip \|Im x\| < s with integral \|f(x+i*t)\| dx <= M for \|t\| < s, \|trapezoid(h) - F(w)\| <= 2*M*e**(\|w\|*s)*e**(-2*pi*s/h)/(1-e**(-2*pi*s/h)) where e**(\|w\|*s) is the growth of the shifted integrand (the factor cosh or exp(w*s) shows why the grid must be refined for large w); verified by the Gaussian example above in order of magnitude.` |
| 1644 | `21f83365` | `Rule` | `Condition number of the Fourier transform` | `the unitary transform has condition 1, but the evaluation of F(w) from samples has absolute error amplification of order T for window length T in an l1 sense (h*sum \|f\| error) and the relative condition number at a frequency where F is small is \|\|f\|\|_1/\|F(w)\|; this is why high-dynamic-range spectra need windows with low sidelobes before the arithmetic is the limit.` |
| 1645 | `6e522127` | `Rule` | `Cancellation in Fourier quadrature` | `the integral of f*e**(-i*w*x) can be smaller than the integral of \|f\| by a factor exp(-s*w) (analytic) so the relative accuracy of any sampling method is at best eps_machine*exp(s*w) in the tail of the spectrum; for dynamic range beyond 1e16 use Filon with high-precision moments, Levin or steepest descent with extended precision, or the asymptotic series.` |
| 1646 | `e5022067` | `Rule` | `Round-trip diagnostic (forward then inverse)` | `the discrete round trip is exact to machine precision (cost O(N log N)) and therefore proves only the self-consistency of the pair, not the accuracy of the approximation of the continuous transform; use independent checks (known transform pair, Parseval with a coarser grid, derivative identity F(f')=i*w*F(f), shift and scaling identities).` |
| 1647 | `7da67285` | `Rule` | `Differentiation identity as a check` | `F(f')(w) = i*w*F(f)(w) holds for the continuous transform and for the discrete one in the periodic case with the same error order as the transform itself; for a non-periodic f it gives a direct measure of the endpoint leakage (the discrepancy equals (f(b)*e**(-i*w*b) - f(a)*e**(-i*w*a))).` |


#### P07.C11 Routine-Level Algorithms and Parameter Rules (Method Descriptions, Not Libraries)  (leaves 1648..1666, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1648 | `5a400f08` | `Rule` | `QAWO-type fixed-frequency integrator` | `on [a,b] with weight cos(w*x) or sin(w*x) use 25-point Clenshaw-Curtis with modified moments (cell by cell); if the panel has w*(b-a)/2 > 4 use moment tables on a bisected interval hierarchy (lengths (b-a)/2**k) precomputed once per frequency; the error estimate compares the 25-point and 13-point rules; adequate up to about 10**3 cycles per panel set with cost proportional to log2(cycles).` |
| 1649 | `9d8d93a5` | `Rule` | `QAWF-type Fourier integral on a half-line` | `split [a,inf) into cycles of length 2*pi/w (or an integer multiple c), integrate each cycle with the QAWO routine, then accelerate the partial sums with the Wynn epsilon algorithm; stopping when the epsilon estimate changes by less than the tolerance; fails for f decaying slower than 1/x**0.5 combined with oscillation in f, and when f has singularities at large x.` |
| 1650 | `410905ab` | `Rule` | `Frequency-dependent step rule` | `choose the panel length h_p so that the Filon moments are well conditioned (w*h_p between 0.1 and 20) and the interpolation of f has error under tol: h_p = min(c_f(tol), 20/w); for frequency sweeps reuse the interpolation of f (cost O(N log N) once) and recompute only the moments (O(N) per frequency).` |
| 1651 | `3f570254` | `Rule` | `Fast evaluation of many frequencies of one smooth f (Filon-sweep)` | `for K frequencies the cost is O(N*K) with N interpolation points; the same result by FFT costs O(N log N) but only on a regular grid in w, so the Filon-sweep wins when frequencies are irregular and K is below N log N / N; for K above that use NUFFT type 3.` |
| 1652 | `522107b5` | `Rule` | `Legendre-expansion Fourier of a compactly supported smooth f on [-1,1]` | `for f = sum_k a_k*P_k(x) (Legendre coefficients) F(w) = 2*sum_k a_k*(-i)**k*j_k(w) with spherical Bessel functions j_k; truncating at k about ceil(e*w/2) + log(1/eps) terms gives machine accuracy since j_k(w) decays super-exponentially for k > e*w/2; cost O(n) per frequency using a stable recurrence for j_k (see the caution below).` |
| 1653 | `d308275d` | `Rule` | `Legendre-Bessel evaluation caution` | `j_k(w) for k > w underflows and the upward recurrence is unstable for k > w; use Miller's backward recurrence normalized by sin(w)/w, otherwise the sum silently loses digits when the expansion order exceeds w.` |
| 1654 | `75cca058` | `Rule` | `Gaussian-window Fourier (Gabor) evaluation with fast Gauss transform` | `F_g(w) = integral f(x)*e**(-(x-t)**2/(2*s**2))*e**(-i*w*x) dx for many t and w is a convolution of f with a Gaussian chirp family evaluated by the NUFFT-based fast Gauss transform in O((N+K) log) operations; error eps with about log(1/eps) terms per coordinate.` |
| 1655 | `7b9ff100` | `Rule` | `Unequal tail and aliasing budget` | `split the error budget tol into tol_trunc + tol_alias + tol_quad; for smooth f choose L from tail decay (tol/3) then h from the strip width s: h = 2*pi*s/ln(3/tol); the resulting grid has N = 2*L/h points; checked scaling with the Gaussian example: tol=1e-8 needs h about 0.9 and N about 18 for L=8.` |
| 1656 | `402b8e6e` | `Rule` | `Adaptive frequency refinement for features` | `when F(w) has narrow peaks of width delta compute the coarse FFT, locate peaks, then refine locally by zoom (chirp-z) with spacing delta/8 over the width, cost about 3 FFT of the zoom length per peak versus a global increase in the FFT size by the factor (global spacing)/(zoom spacing); all peaks share the original sample set.` |
| 1657 | `48077ffe` | `Rule` | `Reference-grade evaluation` | `use extended precision with 2 digits more than the target in the moment recurrences of Filon, otherwise the loss from cancellation exp(s*w) in the tail of the spectrum consumes the answer; Arb-style rigorous quadrature uses Taylor models of order 20 to 60 on subintervals of length about 1/(w+1).` |
| 1658 | `bcf61e9d` | `Rule` | `Quadrature-free route through the Laplace transform` | `if f(x)=0 for x<0 and f has a rational or known Laplace transform L(s) then F(w) = L(i*w) (the Fourier line is the boundary of the half-plane of convergence), valid when the abscissa of convergence is below 0 (or by Abel limit if it equals 0); see the Laplace catalog for the entry; numerical Laplace inversion corresponds to the inverse fallbacks in the INVERSE FOURIER part.` |
| 1659 | `91ab07b8` | `Rule` | `Route through the Hilbert transform` | `for causal f the real and imaginary parts of F(w) are a Hilbert pair, Im F = -H[Re F]; use it to reconstruct the missing part from half the data (error from truncation of the Hilbert integral of order tail/(w-w_max)) and as a consistency check on measured spectra (Kramers-Kronig).` |
| 1660 | `e4011d83` | `Rule` | `Route through the z-transform and the DTFT` | `for f(x)=sum a_k*delta(x-k*h) the transform is the DTFT sum a_k*e**(-i*w*k*h), 2*pi/h periodic; for band-limited f(x) sampled above the Nyquist rate it equals (1/h)*F(w) on the base band; the sampling-theory fallbacks live in DTFT AND SAMPLING of discrete/transformations.` |
| 1661 | `8a9fb0e9` | `Rule` | `Fourier transform of a product of oscillatory factors f = a(x)*e**(i*p(x)) with polynomial p` | `F(w) is the integral with phase p(x)-w*x; for quadratic p exact by Gaussian continuation, for cubic p an Airy function, for quartic p the Pearcey function; for higher p use steepest descent with the saddle points of p'(x)=w, and the number of saddles that contribute is the number of real roots of p'(x)=w for the real-line deformation.` |
| 1662 | `a70531f6` | `Rule` | `Window-length selection by stationarity` | `for a chirp-like signal with instantaneous frequency slope c the window length that maximises concentration is T about 1/sqrt(c); for a stationary line spectrum use the longest window the data allows (resolution 1/T and variance of the line estimate 1/T**3).` |
| 1663 | `05c1a2a0` | `Rule` | `Interpolation-free peak estimation (Jacobsen, Quinn, Candan)` | `the fractional bin offset of a peak from the DFT values X_(k-1), X_k, X_(k+1) is delta = Re(X_(k-1)-X_(k+1))/(2*X_k - X_(k-1) - X_(k+1)) for the rectangular window (Jacobsen estimator), with a small bias vanishing at integer and half integer offsets and error about 1e-3 bin at SNR 40 dB; window-specific correction factors are required for Hann.` |
| 1664 | `323316a7` | `Rule` | `Quadrature error estimate by Richardson on the trapezoid` | `for the non-periodic trapezoid with expansion in h**2, Romberg extrapolation T_(m,k) gives order h**(2m) as long as the integrand is smooth and w*h < 1; for the Fourier integral the optimal extrapolation level is limited to m about ln(1/eps)/2 because the Euler-Maclaurin derivatives grow like w**(2m).` |
| 1665 | `f806d25b` | `Rule` | `Sampling-rate selection from the quantitative decay` | `if \|F(w)\| <= C*exp(-s*\|w\|) estimate s from the log-slope of a pilot transform; the grid step needed for error tol is h = pi/(w_c) with w_c = (1/s)*ln(C/tol) (the frequency beyond which the aliased tail is below tol); in practice double h until the DFT at the highest bins stops changing to tol/10.` |
| 1666 | `c46a52f3` | `Rule` | `Frequency-domain truncation for transform pairs` | `if F is wanted only up to w_max and f is smooth, down-sampling f by lowpass filter before the FFT (decimation by factor D with a polyphase FIR) reduces the cost from O(N log N) to O((N/D) log(N/D) + N*taps/D); filter transition width must be under the guard band (w_N - w_max) with stopband attenuation at least the target dynamic range.` |


#### P07.C12 Failure Counterexamples and Safe Reformulations for Fourier Evaluation  (leaves 1667..1692, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1667 | `8d5fa728` | `Rule` | `Counterexample sin(x)/x on a finite window` | `truncating at L gives a transform with Gibbs ripple of 9 percent of the jump at w=1 whatever L; the rectangle transform is exactly 2*pi*[\|w\|<1] in distribution sense and the finite-window FFT converges only in L2, so pointwise checks at the jump w=1 return pi, the mid value.` |
| 1668 | `e28a75e1` | `Rule` | `Counterexample 1/sqrt(\|x\|) singular at the origin` | `the trapezoid with a grid point at 0 is undefined and with the midpoint grid has error O(h**(1/2)); use the transform pair FT(\|x\|**(-1/2)) = sqrt(2*pi)*\|w\|**(-1/2) after subtracting a singular model, or the graded mesh x_k = h*k**q with q = 2/(a+1) so the error becomes O(h**2).` |
| 1669 | `2cf544d6` | `Rule` | `Counterexample f = exp(i*x**2/2)*chirp with unbounded frequency` | `sampling at step h aliases the chirp at x > pi/h, so a window of half-length L needs h < pi/L; failing this, the FFT shows a mirrored spectrum folded around the Nyquist frequency; detect it by repeating with h/2 and seeing the spectrum change in the folded region.` |
| 1670 | `2e8ff28d` | `Rule` | `Counterexample sparse lines not on the grid` | `a sinusoid of frequency 10.5 bins in a rectangular window spreads with scalloping loss 3.92 dB and sidelobes -13 dB; reading its amplitude from the maximum bin gives a 36 percent underestimate; remedy: flat-top window (scalloping below 0.01 dB) or the least-squares line fit.` |
| 1671 | `fdad8269` | `Rule` | `Counterexample a heavy-tailed f ~ 1/x` | `F has a jump at w=0 (sign function); a window of length T makes a smooth transition of width 2*pi/T so the value at w=0 is the average of both limits; reporting F(0)=integral f fails because the integral does not converge absolutely (use PV or Abel).` |
| 1672 | `baa0e21e` | `Rule` | `Safe reformulation for tiny dynamic range` | `if the spectrum falls below the arithmetic floor (1e-16 of the peak), compute the transform of the derivative f' multiplied by 1/(i*w) or the subtracted version f - f_model with f_model having a known transform; the reduction in cancellation is by the size of the model-removed part of f.` |
| 1673 | `a73456f4` | `Rule` | `Safe reformulation for pole near the axis` | `for f with a pole at x0+i*s with small s the trapezoid error exp(-2*pi*s/h) forces tiny h; subtract the pole part r/(x-x0-i*s) whose transform is known (2*pi*i*r*e**(-i*w*(x0+i*s)) for w with the right sign and zero otherwise) and apply the rule to the smooth remainder.` |
| 1674 | `d606ca87` | `Rule` | `Safe reformulation for oscillation with large phase` | `write f(x)*e**(i*w*g(x)) with the substitution u = g(x) when g is monotone so that the oscillation is uniform e**(i*w*u); then use Filon or the FFT on the u-grid, nonuniform in x (the mapped integrand is f(x(u))/g'(x(u)), singular where g' vanishes, handled by splitting at the stationary points).` |
| 1675 | `8afccd51` | `Rule` | `Safe reformulation for large aspect ratio (narrow f in x, wide in frequency)` | `the transform of a pulse of width a has width 1/a; compute with a fine h of order a/20 on a short window and a zoom transform for the band of interest rather than a huge FFT; the ratio of costs is the time-bandwidth product.` |
| 1676 | `5f1f3a0c` | `Rule` | `Safe reformulation for the amplitude of discrete data` | `the DFT of a real sinusoid of amplitude A gives N*A/2 at the bin so amplitude spectra require division by the window coherent gain (sum w / N: 1 for rectangular, 0.5 for Hann, 0.54 for Hamming, 0.42 for Blackman) and power spectra require division by the sum of squared window values.` |
| 1677 | `3445dde6` | `Rule` | `Safe reformulation for transforms at frequency zero` | `F(0) = integral f is best computed by Gauss rules adapted to f, not as the DC bin of an FFT of a truncated window when the tail is heavy; add the tail integral estimated from a fitted power law c/x**p (error of the fit becomes the residual).` |
| 1678 | `821632da` | `Rule` | `Safe reformulation for even/odd symmetry` | `for even real f the transform is the real cosine transform F(w) = 2*integral(0..inf) f(x)*cos(w*x) dx and the DCT-I on a half-grid gives the same result with half the cost and half the memory; the DCT-II/III pair with midpoint sampling has boundary symmetric extension which avoids the Gibbs from the end jump; for odd f use the DST.` |
| 1679 | `7006bd80` | `Rule` | `Safe reformulation for Hermitian structure` | `real f gives F(-w)=conj(F(w)) so the real-to-complex FFT halves memory and work; losing the symmetry flags (the user passes a complex array with zero imaginary part) wastes a factor of 2 and exposes the pair to asymmetric round-off of order eps.` |
| 1680 | `f61056cd` | `Rule` | `Tolerance semantics` | `a transform with relative error eps in the max norm of F cannot resolve components below eps*max\|F\|; the relative error in the l2 sense is a stronger demand when the tail carries energy; report both the max-norm and the l2 error budgets when comparing two methods.` |
| 1681 | `5c6e6ba9` | `Rule` | `Cost comparison table in words` | `FFT with N points O(5*N*log2(N)) flops and delivers N frequencies; Filon with n interpolation nodes per panel O(n) per frequency for K frequencies O(n*K); Levin O(n**3) per frequency; steepest descent O(n_g) per frequency with n_g about 10 to 20 points per path, which wins for large w; NUFFT O(M*w**d + N**d log) ; choose by the number of frequencies K versus the number of samples N.` |
| 1682 | `68005ac1` | `Rule` | `Frequency-domain sampling of a time-limited function` | `for f supported in [-L,L], F(w) is determined by samples at spacing pi/L and the FFT with padded length M = (2*L/h)*q (q>=1) gives F on the grid of spacing pi/(L*q); at q=1 the samples already carry full information, higher q only interpolates.` |
| 1683 | `c485f33d` | `Rule` | `Lack of positivity` | `FFT-based approximations of the transform of a nonnegative f (characteristic function) can violate \|F(w)\| <= F(0) by up to the aliasing error; for probability applications clip to the Bochner-admissible set or compute the transform of the Fejer-smoothed data (nonnegative kernel keeps positive definiteness).` |
| 1684 | `46214141` | `Rule` | `Check against the uncertainty principle` | `for a computed pair (f,F) verify that the rms width product sigma_x*sigma_w >= 1/2 (Heisenberg); violations signal a mistaken scaling (the h factor), a wrong frequency unit (cycles versus radians per unit: factor 2*pi) or truncated data.` |
| 1685 | `dda61574` | `Rule` | `Unit convention table` | `the three common conventions F(w) = integral f e**(-i*w*x) dx (inverse 1/(2*pi)), F(nu) = integral f e**(-2*pi*i*nu*x) dx (inverse without factor) and the unitary 1/sqrt(2*pi) form differ by factors of 2*pi and sqrt(2*pi); convert numerical results with w = 2*pi*nu and the corresponding scale before comparing with the catalog rows, which use the first convention.` |
| 1686 | `d4fa3e16` | `Rule` | `Rounding behavior of the FFT approximation` | `the FFT has relative error about 0.5*log2(N)*eps in rms for a good implementation (backward stable with accurate twiddles) so a 2**20 point transform loses about 10*eps worth, 1e-15; unaccurate twiddle tables (recursive generation) degrade this to N**(1/2)*eps or worse; check by round trip on random data (error should stay below 1e-15 for N up to 1e6 in double).` |
| 1687 | `fb755f7b` | `Rule` | `Backward-error view of the oscillatory quadrature` | `the computed value is the exact transform of a nearby function f+df with norm of df bounded by the interpolation error; for Filon-type rules \|df\| is the interpolation error of f and does not depend on w, which is why they are backward stable uniformly in frequency while Gauss rules are not.` |
| 1688 | `5c884210` | `Rule` | `Final fallback checklist for Fourier evaluation` | `(1) reduce by catalog rules, (2) classify decay and smoothness, (3) pick the quadrature or FFT rung, (4) predict the error with the Poisson, truncation and leakage laws, (5) validate with Parseval, derivative identity and a second method, (6) report the dynamic range reached.` |
| 1689 | `d56b67b8` | `Rule` | `Budget rule for time-frequency choice` | `if stationary use a long window with a low-leakage taper or the multitaper estimator, if drifting use STFT with window T about 1/sqrt(rate of frequency change), if self-similar use wavelets; the catalogs under transforms list those transforms.` |
| 1690 | `7271615b` | `Rule` | `Pointer rule to the discrete catalogs` | `finite sequences, prime or awkward lengths, sparse spectra, pruned outputs and fault-tolerant checksums are handled by the entries Rader, Bluestein, sparse FFT, pruned FFT and ABFT of the discrete/transformations parts; do not apply them to the continuous transform until it has been sampled.` |
| 1691 | `91bbc48a` | `Rule` | `Windowed truncation of a spectrum for later inversion` | `the choice of window and h made here fixes the support and band assumptions used by the inverse fallbacks, so record T, h, window and zero-padding factor together with F.` |
| 1692 | `d60c16d6` | `Rule` | `Diagnostic of last resort` | `transform a known analytic test function with the same h, L and window and compare with the closed form; the measured error curve versus w serves as the empirical error bar for the unknown f.` |


# 17. REGENERATION

Rebuild `.vft` from `fourier-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
