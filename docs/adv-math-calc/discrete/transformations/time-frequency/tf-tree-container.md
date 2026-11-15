# DISCRETE TIME-FREQUENCY TRANSFORMS TREE CONTAINER — `TfTree` (`$std::tree::tf`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `discrete-time-frequency-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::tf` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 812 entries** of [`discrete-time-frequency-transforms.md`](./discrete-time-frequency-transforms.md) (178 table rows + 634 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16281..E16288` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a discrete signal and a time-frequency analysis goal, which STFT, Gabor, Wigner-Cohen, fractional Fourier, chirp or constant-Q transform applies, with which window, hop, frame and reconstruction conditions, and which fast or sparse approximation is used when the exact transform is too costly?"*

```mermaid
flowchart LR
    CAT["discrete-time-frequency-transforms.md<br/>(812 entries)"] --> BLD["TfTreeBuilder"] --> V[".vtf (mmap, CRC32C)"] --> TREE["TfTree"] --> EMIT["TfEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **20 Parts**, **85 Chapters**, **98 Groups**, **812 Leaves** (634 rules + 178 rows), **204 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **15584 B (~15.2 KiB)**; Cold (Tier 4) = 16N: 12992 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: TfLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: TfBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: TfLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vtf` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`TfEpochGuard`); `.vtf` magic `"VTF"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16281..E16288`)
```vetra
$struct: $state_tftree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_tftree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_tftree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_tftree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_tftree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_tftree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_tftree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "tf_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_tftree_empty;
    $transition: ($from <- &$state_tftree_empty,          $to <- &$state_tftree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_tftree_ingesting; }
    $transition: ($from <- &$state_tftree_ingesting,      $to <- &$state_tftree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_tftree_canonicalizing; }
    $transition: ($from <- &$state_tftree_canonicalizing, $to <- &$state_tftree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_tftree_phf_building; }
    $transition: ($from <- &$state_tftree_phf_building,   $to <- &$state_tftree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_tftree_frozen_ready; }
    $transition: ($from <- &$state_tftree_empty,          $to <- &$state_tftree_mmap_readonly,  $guard <- (vtf_opened == true))            { $current_state <- &$state_tftree_mmap_readonly; }
    $transition: ($from <- &$state_tftree_mmap_readonly,  $to <- &$state_tftree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_tftree_corrupted; }
}
$struct: TfRuleNotFound        { u32 code <- 16281u; str error_id <- "E16281"; str head; str message; }
$struct: TfOutsideValidity     { u32 code <- 16282u; str error_id <- "E16282"; u32 leaf; str validity_note; str message; }
$struct: TfCatalogCorruptError { u32 code <- 16288u; str error_id <- "E16288"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { TfLeafHot, TfBranchRecord, TfLeafCold,
               $state_tftree_empty, $state_tftree_ingesting, $state_tftree_canonicalizing, $state_tftree_phf_building, $state_tftree_frozen_ready, $state_tftree_mmap_readonly, $state_tftree_corrupted,
               TfRuleNotFound, TfOutsideValidity, TfCatalogCorruptError },
    $stmac:  { tf_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`discrete-time-frequency-transforms.md`](./discrete-time-frequency-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **DEFINITIONS, CONVENTIONS AND THE HEISENBERG GROUP ON Z_N** | 0 | 27 | 27 |
| P01.C01 | Short-time Fourier transform on l2(Z) | 0 | 12 | 12 |
| P01.C02 | Z_N: translation, modulation and the Heisenberg group | 12 | 27 | 15 |
| **P02** | **ISTFT, COLA AND WOLA CONDITIONS, PERFECT RECONSTRUCTION** | 27 | 97 | 70 |
| P02.C01 | Inverse STFT by overlap-add (frame-local phase convention, analysis window g, hop a) | 27 | 35 | 8 |
| P02.C02 | COLA (constant overlap-add) condition | 35 | 54 | 19 |
| P02.C03 | COLA sums of standard periodic windows (period N = 120, hop N/R; "constant c" means sum_m w[n - m*N/R] = c for all n, "ripple" is max minus min; every cell computed) | 54 | 62 | 8 |
| P02.C04 | WOLA sums (sum of w**2) of standard periodic windows (period N = 120, hop N/R; every cell computed) | 62 | 70 | 8 |
| P02.C05 | WOLA (weighted overlap-add) condition and perfect-reconstruction statements | 70 | 85 | 15 |
| P02.C06 | Time-frequency tilings and resolution | 85 | 97 | 12 |
| **P03** | **SPECTROGRAM: DEFINITIONS, STATISTICS AND SCALES** | 97 | 129 | 32 |
| P03.C01 | Spectrogram definitions and basic properties | 97 | 119 | 22 |
| P03.C02 | Standard resolution table values (N-sample windows, bin spacing fs/N) | 119 | 129 | 10 |
| **P04** | **PHASE VOCODER, GRIFFIN-LIM AND PHASE RETRIEVAL FROM STFT MAGNITUDE** | 129 | 159 | 30 |
| P04.C01 | Phase vocoder (analysis, modification, synthesis) | 129 | 140 | 11 |
| P04.C02 | Phase-gradient relations for the Gaussian window (basis of phase-gradient heap integration, PGHI) | 140 | 143 | 3 |
| P04.C03 | Griffin-Lim algorithm | 143 | 151 | 8 |
| P04.C04 | Phase retrieval from STFT magnitude (uniqueness and guarantees) | 151 | 159 | 8 |
| **P05** | **DISCRETE GABOR TRANSFORM AND GABOR FRAMES ON Z_N** | 159 | 264 | 105 |
| P05.C01 | Gabor systems, analysis, synthesis and the frame operator | 159 | 176 | 17 |
| P05.C02 | Painless nonorthogonal expansions (Daubechies-Grossmann-Meyer) | 176 | 182 | 6 |
| P05.C03 | Walnut and Janssen representations, Wexler-Raz and Ron-Shen duality | 182 | 192 | 10 |
| P05.C04 | Zak transform and critical sampling | 192 | 200 | 8 |
| P05.C05 | Computed frame bounds of Gabor systems on Z_24 (window g, time step a, M channels; A and B are the extreme eigenvalues of the frame operator S, verified against the explicit frame operator) | 200 | 245 | 45 |
| P05.C06 | Critical sampling in the Zak domain, density theorems and Balian-Low | 245 | 253 | 8 |
| P05.C07 | Gabor expansions in l2(Z), multipliers and computation | 253 | 264 | 11 |
| **P06** | **DISCRETE WIGNER-VILLE, AMBIGUITY FUNCTION AND COHEN CLASS** | 264 | 314 | 50 |
| P06.C01 | Definitions of the discrete Wigner-Ville distribution | 264 | 273 | 9 |
| P06.C02 | Properties of the WVD on Z_N (N odd; all verified numerically unless marked) | 273 | 288 | 15 |
| P06.C03 | Pseudo, smoothed pseudo and Cohen-class distributions on Z_N | 288 | 302 | 14 |
| P06.C04 | Discrete ambiguity function and its relations | 302 | 314 | 12 |
| **P07** | **DISCRETE FRACTIONAL FOURIER TRANSFORM** | 314 | 358 | 44 |
| P07.C01 | Continuous fractional Fourier transform (reference definitions) | 314 | 317 | 3 |
| P07.C02 | Requirements for a discrete FRFT and the multiplicity of definitions | 317 | 320 | 3 |
| P07.C03 | Eigenvector-based definitions (Pei-Yeh, Candan-Kutay-Ozaktas, Pei-Ding) | 320 | 330 | 10 |
| P07.C04 | Weighted (Santhanam-McClellan) and other definitions | 330 | 339 | 9 |
| P07.C05 | Properties of the eigenvector-based DFRFT (verified on N = 8 and 9 unless marked) | 339 | 350 | 11 |
| P07.C06 | Eigenvalue tables of the commuting matrix S (diagonal -4 + 2*cos(2*pi*n/N), computed with a Jacobi eigensolver) | 350 | 358 | 8 |
| **P08** | **CHIRP-Z TRANSFORM, CHIRPLETS AND CHIRP SEQUENCES** | 358 | 388 | 30 |
| P08.C01 | Chirp-z transform (CZT) | 358 | 373 | 15 |
| P08.C02 | Chirplets and the chirplet transform | 373 | 381 | 8 |
| P08.C03 | Chirp sequences, constant-amplitude zero-autocorrelation (CAZAC) codes and mutually unbiased bases | 381 | 388 | 7 |
| **P09** | **DISCRETE LINEAR CANONICAL TRANSFORM, FINITE (WEIL) FORM AND FRESNEL TRANSFORM** | 388 | 419 | 31 |
| P09.C01 | Continuous LCT and its decompositions | 388 | 396 | 8 |
| P09.C02 | Sampling-based discrete LCT (definition level) | 396 | 400 | 4 |
| P09.C03 | Finite (Weil, Schwinger) LCT on Z_N, N odd | 400 | 410 | 10 |
| P09.C04 | Discrete Fresnel transform and propagation | 410 | 419 | 9 |
| **P10** | **S-TRANSFORM, CONSTANT-Q AND VARIABLE-Q TRANSFORMS, NONSTATIONARY GABOR FRAMES** | 419 | 444 | 25 |
| P10.C01 | S-transform (Stockwell) | 419 | 426 | 7 |
| P10.C02 | Constant-Q transform (Brown) | 426 | 437 | 11 |
| P10.C03 | Nonstationary Gabor frames (NSGT) | 437 | 441 | 4 |
| P10.C04 | Wavelet-like time-frequency (pointers to the wavelet catalog T08) | 441 | 444 | 3 |
| **P11** | **REASSIGNMENT, SYNCHROSQUEEZING, EMD AND THE HILBERT SPECTRUM** | 444 | 474 | 30 |
| P11.C01 | Reassignment method | 444 | 454 | 10 |
| P11.C02 | Synchrosqueezing transform (SST) | 454 | 461 | 7 |
| P11.C03 | EMD, IMFs and the Hilbert spectrum (definition level) | 461 | 474 | 13 |
| **P12** | **UNCERTAINTY PRINCIPLES AND TIME-FREQUENCY LATTICES ON Z_N** | 474 | 495 | 21 |
| P12.C01 | Uncertainty principles for sequences on Z_N | 474 | 484 | 10 |
| P12.C02 | Uncertainty for the STFT and the Wigner distribution on Z_N | 484 | 487 | 3 |
| P12.C03 | Time-frequency lattices in Z_N x Z_N | 487 | 495 | 8 |
| **P13** | **COMPUTED TABLES: ZAK FRAME BOUNDS, CHIRP CODES, GRIFFIN-LIM RUNS, FINITE ROTATIONS AND WINDOW CONSTANTS** | 495 | 571 | 76 |
| P13.C01 | Critical-sampling Gabor frame bounds from the Zak transform on Z_12 (A = K*min abs(Zg)**2, B = K*max abs(Zg)**2, K*L = 12, time step K with K channels; computed from the finite Zak transform) | 495 | 515 | 20 |
| P13.C02 | Zadoff-Chu root sets (all roots u with gcd(u, N) = 1; periodic autocorrelation and cross-correlation computed for every root and every pair) | 515 | 523 | 8 |
| P13.C03 | Griffin-Lim runs (random real signal of length N, Hann window, circular STFT with M = N bins, random initial signal; spectral convergence SC = norm(abs(STFT x) - A)/norm(A) of the iterate) | 523 | 526 | 3 |
| P13.C04 | Finite symplectic and rotation groups (counts by exhaustive enumeration over Z_p) | 526 | 533 | 7 |
| P13.C05 | Cosine-sum window constants (computed from the coefficients) | 533 | 540 | 7 |
| P13.C06 | STFT frame counts (without padding floor((L - L_w)/a) + 1 and with centred padding floor(L/a) + 1) | 540 | 547 | 7 |
| P13.C07 | More critical-sampling Gabor frame bounds from the Zak transform on Z_12 (same convention; computed; unimodular chirp windows give tight frames at these lattices) | 547 | 571 | 24 |
| **P14** | **AXES, UNITS, SCALINGS AND CLOSED FORMS FOR TEST SIGNALS** | 571 | 592 | 21 |
| P14.C01 | Axes, units and amplitude scalings | 571 | 581 | 10 |
| P14.C02 | Closed forms for the spectrogram of standard test signals (window DTFT G, w centred in the frame) | 581 | 592 | 11 |
| **P15** | **STFT IDENTITIES, WORKED EXAMPLES AND CONTINUOUS REFERENCE RESULTS** | 592 | 627 | 35 |
| P15.C01 | Algebraic identities of the STFT on Z_N (V_g x(p, q) = sum_n x[n]*conj(g[n - p])*exp(-2*pi*i*q*n/N); all verified numerically on Z_7 unless marked) | 592 | 606 | 14 |
| P15.C02 | Worked examples (computed) | 606 | 617 | 11 |
| P15.C03 | Continuous reference results used throughout (standard) | 617 | 627 | 10 |
| **P16** | **SAMPLING OF THE STFT, DEFINITION COMPARISONS, MULTITAPER AND PARAMETRIC ALTERNATIVES** | 627 | 653 | 26 |
| P16.C01 | Sampling of the STFT in time and frequency (when is a sampled STFT faithful) | 627 | 633 | 6 |
| P16.C02 | Comparison of discrete fractional Fourier transform definitions (properties as established above) | 633 | 639 | 6 |
| P16.C03 | Multitaper and Slepian-window time-frequency estimation | 639 | 644 | 5 |
| P16.C04 | Parametric alternatives when the window resolution is insufficient | 644 | 648 | 4 |
| P16.C05 | STFT-domain processing (applications at definition level) | 648 | 653 | 5 |
| **P17** | **GAUSSIAN WINDOWS ON Z_N, FRAME INVARIANCES AND FURTHER GABOR AND S-TRANSFORM FACTS** | 653 | 673 | 20 |
| P17.C01 | Gaussian windows and the DFT | 653 | 657 | 4 |
| P17.C02 | Invariances of Gabor frames (all verified on Z_12 with a = 3, M = 6) | 657 | 663 | 6 |
| P17.C03 | S-transform properties | 663 | 668 | 5 |
| P17.C04 | Discrete Cohen-class bookkeeping on Z_N (N odd) | 668 | 673 | 5 |
| **P18** | **WINDOW DESIGN FOR COLA AND WOLA SYSTEMS, AND CHRONOLOGY** | 673 | 693 | 20 |
| P18.C01 | Window design for reconstruction and time-frequency analysis | 673 | 686 | 13 |
| P18.C02 | Chronology (dates as commonly cited) | 686 | 693 | 7 |
| **P19** | **MULTI-WINDOW, TWO-DIMENSIONAL AND PRODUCT GABOR SYSTEMS** | 693 | 702 | 9 |
| P19.C01 | Multi-window and product constructions | 693 | 702 | 9 |
| **P20** | **FALLBACK AND APPROXIMATION METHODS: DISCRETE TIME-FREQUENCY TRANSFORMS** | 702 | 812 | 110 |
| P20.C01 | Diagnosis: choosing the method when no catalog entry or exact transform fits | 702 | 710 | 8 |
| P20.C02 | Fast STFT by recursion and polyphase structure | 710 | 722 | 12 |
| P20.C03 | Chirp-z zoom and irregular time-frequency sampling (NUFFT) | 722 | 729 | 7 |
| P20.C04 | Sparse time-frequency representations | 729 | 743 | 14 |
| P20.C05 | Reassignment and synchrosqueezing numerics | 743 | 752 | 9 |
| P20.C06 | Fast approximate Wigner-Ville and Cohen-class distributions | 752 | 760 | 8 |
| P20.C07 | Low-rank structure, sketching and large-scale inversion | 760 | 768 | 8 |
| P20.C08 | Phase retrieval from STFT magnitude with guarantees | 768 | 775 | 7 |
| P20.C09 | Differentiable STFT for gradient pipelines | 775 | 783 | 8 |
| P20.C10 | Certification and error control | 783 | 791 | 8 |
| P20.C11 | Exact and certified constructions | 791 | 794 | 3 |
| P20.C12 | Cost model for direct versus FFT STFT (real operations, complex multiply-add = 8, FFT = 5*M*log2(M) + 6*M per frame with M = L) | 794 | 800 | 6 |
| P20.C13 | Further fallback methods | 800 | 812 | 12 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `discrete-time-frequency-transforms.md`, 1162 lines, SHA-256 `f9d9ddd7a87feed6d2b1f890588b7e7c4134b8636aab7c1ff9d00de43b9252ef` |
| Table rows parsed | 178 |
| Rule lines parsed | 634 |
| **Leaves emitted below** | **812** |
| Source pipe-lines accounted for | 221 = 178 rows + 634 rule rows + 10 header rows + 10 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 812 of 812 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — DEFINITIONS, CONVENTIONS AND THE HEISENBERG GROUP ON Z_N  (leaves 0..26)


#### P01.C01 Short-time Fourier transform on l2(Z)  (leaves 0..11, 12 leaves)

> Scope: Discrete time-frequency transforms and their inverses: short-time Fourier transform on l2(Z), on finite frames and on Z_N (definitions, phase and index conventions, ISTFT by least squares, COLA and WOLA conditions with exact statements and window/hop pairs, filter-bank and polyphase forms, spectrogram, resolution trade-offs, zero padding, phase vocoder, Griffin-Lim, phase retrieval), the discrete Gabor transform and Gabor frames on Z_N (Heisenberg group, Zak transform, Wexler-Raz, Janssen, Walnut, painless expansions, dual windows, frame bounds, density and Balian-Low statements), discrete Wigner-Ville, ambiguity and Cohen-class distributions (pseudo, smoothed, Choi-Williams, Born-Jordan, aliasing), the discrete fractional Fourier transform (eigenvector, Pei-Ding, Candan, weighted, sampling and Ozaktas definitions), chirp-z transform and chirplets and chirp sequences, the discrete linear canonical transform and its finite (Weil) form, Fresnel transform, S-transform, constant-Q and variable-Q transforms, nonstationary Gabor frames, reassignment and synchrosqueezing, empirical mode decomposition and Hilbert spectrum at definition level, uncertainty principles and time-frequency lattices on Z_N, and a closing part of fallback and approximation methods (sliding and recursive STFT, polyphase and NUFFT time-frequency sampling, Gabor matching pursuit, basis pursuit and ADMM, numerics of reassignment and synchrosqueezing, fast approximate WVD, low-rank and sketching inversion, phase retrieval with guarantees, differentiable STFT).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `61a20786` | `Rule` | `STFT on l2(Z) with continuous frequency: X(m, w)` | `sum_(n=-inf..inf) x[n]*g[n - m]*e**(-i*w*n), m integer, w real (2*pi-periodic in w; window g real or complex, and the conjugate conj(g) is used when g is complex: V_g x(m, w) = sum_n x[n]*conj(g[n - m])*e**(-i*w*n))` |
| 1 | `d8ff5b40` | `Rule` | `Window-origin phase convention: Y(m, w)` | `sum_(n) x[m + n]*conj(g[n])*e**(-i*w*n) = e**(i*w*m) * V_g x(m, w), so abs(Y) = abs(V_g x) and the two differ only by the phase factor e**(i*w*m) (frame-local phase versus global phase)` |
| 2 | `59e6e964` | `Rule` | `Sampled STFT (hop a, M bins): V_g x(k, l)` | `sum_(n) x[n]*conj(g[n - k*a])*e**(-2*pi*i*l*n/M), k integer (frame), l = 0..M-1 (bin), the samples w_l = 2*pi*l/M of the continuous STFT at times m = k*a` |
| 3 | `cf3e1f27` | `Rule` | `Frame-local sampled STFT (what most code returns): Y[k, l]` | `sum_(n=0..L-1) x[k*a + n]*conj(g[n])*e**(-2*pi*i*l*n/M) with window length L, M >= L for no time aliasing, Y[k, l] = e**(2*pi*i*l*k*a/M) * V_g x(k, l) when g is supported on [0, L-1]` |
| 4 | `4a284a43` | `Rule` | `Gabor transform (Gaussian window): G_x(m, w)` | `sum_(n) x[n]*e**(-pi*((n - m)/s)**2)*e**(-i*w*n), s > 0 the width parameter; the Gaussian window attains the minimum time-frequency spread among all windows (see Uncertainty Principles)` |
| 5 | `1650134e` | `Rule` | `Number of frames without padding` | `K = floor((L_x - L_w)/a) + 1 for signal length L_x >= window length L_w and hop a (K = 0 if L_x < L_w); with zero-padding both ends by L_w - a samples every sample is covered by L_w/a frames when a divides L_w` |
| 6 | `c6a082b5` | `Rule` | `Number of frames with centred ("reflect/zero boundary") padding of L_w/2 on each side` | `K = floor(L_x/a) + 1 (the convention of librosa-style centred STFT; stated from memory, not verified here)` |
| 7 | `bd048494` | `Rule` | `One-sided spectrum of a real signal` | `only l = 0..floor(M/2) are independent, V(k, M - l) = conj(V(k, l)) for real x and real g (frame-local convention), the bins l = 0 and l = M/2 (M even) are real, so each frame carries exactly M real degrees of freedom and a real STFT has K*M real numbers in total` |
| 8 | `60567a3d` | `Rule` | `STFT as linear map` | `V = Phi*x with Phi in C**((K*M) x N), rows conj of the atoms; the synthesis operator is Phi^H, and Phi^H*Phi is the frame operator S (see Gabor frames), diagonal when the window support is at most M (painless case)` |
| 9 | `55a5afa7` | `Rule` | `STFT as a filter bank` | `V_g x(k, l) = (x[n]*e**(-2*pi*i*l*n/M) convolved with conj(g[-n]))[k*a], i.e. demodulate by e**(-2*pi*i*l*n/M), lowpass filter by the reversed conjugate window, decimate by a (analysis bank with M channels, hop a)` |
| 10 | `17638132` | `Rule` | `Modulated (heterodyne) form: V_g x(k, l)` | `e**(-2*pi*i*l*k*a/M) * (x * h_l)[k*a] with h_l[j] = conj(g[-j])*e**(2*pi*i*l*j/M) (verified algebraically); the filter h_l has frequency response conj(G(w - 2*pi*l/M)), a bandpass filter that is the window response shifted to 2*pi*l/M` |
| 11 | `887c7977` | `Rule` | `Window-DFT relation (exact): V_g x(m, w)` | `e**(-i*w*m) * (1/(2*pi)) * integral(-pi..pi) X(v)*conj(G(v - w))*e**(i*m*v) dv, with X, G the DTFTs of x and g (derived from x[n] = (1/(2*pi)) integral X e**(i*v*n); the STFT is the inverse DTFT of the spectrum windowed by the shifted conjugate window response)` |


#### P01.C02 Z_N: translation, modulation and the Heisenberg group  (leaves 12..26, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 12 | `9f02c3f7` | `Rule` | `Translation and modulation on Z_N: (T_p x)[n]` | `x[(n - p) mod N], (M_q x)[n] -> e**(2*pi*i*q*n/N)*x[n], p, q in Z_N, both unitary on C**N` |
| 13 | `73c39da9` | `Rule` | `Commutation relation` | `T_p*M_q = e**(-2*pi*i*p*q/N) * M_q*T_p (verified by direct computation on Z_N)` |
| 14 | `d26e7d75` | `Rule` | `Weyl (time-frequency shift) operator` | `pi(p, q) = M_q*T_p, with pi(p, q)*pi(p', q') = e**(-2*pi*i*p*q'/N) * pi(p + p', q + q') (verified), a projective representation of Z_N x Z_N on C**N` |
| 15 | `ad70e9df` | `Rule` | `Discrete Heisenberg group` | `the operators zeta**t * pi(p, q), zeta = e**(2*pi*i/N), t, p, q in Z_N, form a group of order N**3 whose centre is the scalars zeta**t; the Schroedinger representation on C**N is irreducible (Stone-von Neumann for Z_N x Z_N)` |
| 16 | `fce8ade5` | `Rule` | `Symplectic form on Z_N x Z_N` | `omega((p, q), (p', q')) = p*q' - p'*q (mod N); pi(z)*pi(z') = e**(-2*pi*i*omega(z, z')/N) * pi(z')*pi(z) (Weyl commutation, verified in the form pi(p,q)pi(p',q') = e**(-2 pi i (p q' - p' q)/N) pi(p',q')pi(p,q))` |
| 17 | `1faf7630` | `Rule` | `Full STFT as inner product with atoms: V_g x(p, q)` | `<x, pi(p, q)g> = sum_n x[n]*conj(g[n - p])*e**(-2*pi*i*q*n/N), all (p, q) in Z_N x Z_N (a = 1, M = N)` |
| 18 | `5c5338dc` | `Rule` | `Orthogonality relation (Moyal for the STFT on Z_N)` | `sum_(p, q) V_g x(p, q)*conj(V_h y(p, q)) = N*<x, y>*conj(<g, h>) (verified), in particular sum_(p, q) abs(V_g x(p,q))**2 = N*norm(x)**2*norm(g)**2` |
| 19 | `46920da1` | `Rule` | `Inversion from the full STFT` | `x = (1/(N*norm(g)**2)) * sum_(p, q) V_g x(p, q)*pi(p, q)g, and with any synthesis window gamma with <gamma, g> != 0: x = (1/(N*<gamma, g>)) * sum_(p, q) V_g x(p, q)*pi(p, q)gamma (verified), the finite analogue of the resolution of identity` |
| 20 | `69d85736` | `Rule` | `Reproducing kernel` | `the range of V_g in C**(N*N) is an N-dimensional subspace, P = V_g*V_g^H/(N*norm(g)**2) is the orthogonal projector onto it, i.e. V_g x(p, q) = (1/(N*norm(g)**2)) * sum_(p', q') V_g x(p', q')*<pi(p', q')g, pi(p, q)g> (an array is a valid full STFT iff it is a fixed point of P)` |
| 21 | `dfb668f6` | `Rule` | `Windowed segment from one STFT row` | `sum_q V_g x(p, q)*e**(2*pi*i*q*n/N) = N*x[n]*conj(g[n - p]) (verified), recovering the windowed segment of frame p by an inverse DFT` |
| 22 | `a58a5b34` | `Rule` | `Marginal over time shifts` | `sum_p V_g x(p, q) = conj(sum_n g[n]) * X[q] (verified; X the unnormalised DFT of x)` |
| 23 | `5742fc70` | `Rule` | `Fourier duality of the STFT` | `V_g x(p, q) = (1/N)*e**(-2*pi*i*p*q/N) * V_ghat xhat(q, -p) (verified, with unnormalised DFTs xhat, ghat), exchanging the roles of time and frequency` |
| 24 | `4aa4dce5` | `Rule` | `STFT of an impulse` | `V_g delta_(n0) (p, q) = conj(g[n0 - p])*e**(-2*pi*i*q*n0/N) (verified), so the spectrogram of an impulse is the flipped window power at constant frequency level` |
| 25 | `96bb69e5` | `Rule` | `STFT of a complex exponential: for x[n] = e**(2*pi*i*q0*n/N), V_g x(p, q)` | `e**(2*pi*i*(q0 - q)*p/N) * conj(ghat(q0 - q)) with ghat the unnormalised DFT of g (verified algebraically: a phase-rotating copy of the window spectrum centred at q = q0)` |
| 26 | `0d5f553f` | `Rule` | `Modulation covariance of the STFT` | `V_g (M_s x)(p, q) = V_g x(p, q - s), V_g (T_r x)(p, q) = e**(-2*pi*i*q*r/N) * V_g x(p - r, q)` |


### Part P02 — ISTFT, COLA AND WOLA CONDITIONS, PERFECT RECONSTRUCTION  (leaves 27..96)


#### P02.C01 Inverse STFT by overlap-add (frame-local phase convention, analysis window g, hop a)  (leaves 27..34, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 27 | `0661dd58` | `Rule` | `Frame signal: z_k[j]` | `x[k*a + j]*g[j], j = 0..M-1, Y[k, l] = sum_(j=0..M-1) z_k[j]*e**(-2*pi*i*l*j/M), M >= window length (no time aliasing); each frame is recovered by z_k = IDFT_M(Y[k, .]) exactly` |
| 28 | `822e1db4` | `Rule` | `Least-squares ISTFT (Griffin-Lim 1984): x_hat[n]` | `sum_k g[n - k*a]*z_k[n - k*a] / sum_k g[n - k*a]**2 with z_k = IDFT of the (possibly modified) frame spectrum; x_hat minimises sum_k sum_j abs(STFT(x)[k, j] - Y[k, j])**2 over all x (verified: perturbations never lower the cost) and equals x for an unmodified STFT whenever sum_k g[n - k*a]**2 > 0 (verified exactly)` |
| 29 | `77ebbeea` | `Rule` | `Normalised plain overlap-add: x_hat[n]` | `sum_k z_k[n - k*a] / sum_k g[n - k*a] (no synthesis window; exact for unmodified frames when sum_k g[n - k*a] > 0)` |
| 30 | `4f6100fb` | `Rule` | `ISTFT as orthogonal projection` | `P = STFT o ISTFT satisfies P*P = P (verified idempotent) and ISTFT is the pseudoinverse of the analysis map when the WOLA sum is constant; a modified array Y is "consistent" iff P*Y = Y` |
| 31 | `16e43564` | `Rule` | `Hann-synthesis variant: analysis with g and synthesis with f (f != g): x_hat[n]` | `sum_k f[n - k*a]*z_k[n - k*a] / sum_k f[n - k*a]*g[n - k*a], exact when the denominator is positive` |
| 32 | `76342004` | `Rule` | `Synthesis window for unmodified frames (canonical, painless): f[n]` | `g[n] / sum_k g[n - k*a]**2 reproduces x exactly (equals the canonical dual window when supp g is within M samples, verified)` |
| 33 | `48512b6c` | `Rule` | `Frame-by-frame inversion of a modified STFT: any modification Y` | `Y' followed by LS-ISTFT is the closest consistent signal in the frame-weighted least-squares sense; it does not invert the modification exactly (the STFT of x_hat differs from Y' by the component outside the range of the analysis map)` |
| 34 | `8539b927` | `Rule` | `Redundancy of the STFT` | `with M >= L bins per frame and hop a, the number of complex values per input sample is M/a (real signals: M/a real numbers per sample after the one-sided reduction), critically sampled only at M = a` |


#### P02.C02 COLA (constant overlap-add) condition  (leaves 35..53, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 35 | `260935b1` | `Rule` | `COLA definition` | `a window w is COLA(a) with constant c if sum_(k=-inf..inf) w[n - k*a] = c for all integers n (a = hop; for finite windows only finitely many terms are nonzero)` |
| 36 | `1287debb` | `Rule` | `Plain overlap-add reconstruction under COLA` | `if w is COLA(a) with constant c, then x[n] = (1/c) * sum_k x_k_frame[n - k*a] where x_k_frame[j] = x[k*a + j]*w[j] (analysis windowing only, synthesis by adding unwindowed frames)` |
| 37 | `0634c139` | `Rule` | `COLA in the frequency domain (Poisson summation)` | `s[n] = sum_k w[n - k*a] is a-periodic with a-point DFT s_hat[l] = W(2*pi*l/a), l = 0..a-1 (W the DTFT of w); hence w is COLA(a) iff W(2*pi*l/a) = 0 for l = 1..a-1, and then c = W(0)/a` |
| 38 | `072bdc95` | `Rule` | `Necessary condition for COLA` | `sum_n w[n] = a*c; at hop a = 1 every window is COLA with c = sum_n w[n]` |
| 39 | `c95e0901` | `Rule` | `COLA is invariant under modulation by e**(i*2*pi*h*n/a) only when the modulated window sum vanishes` | `the set of COLA(a) windows is a linear subspace (closed under linear combinations with the same c-scaling) and closed under convolution with any finitely supported sequence of unit DC gain` |
| 40 | `4b14eceb` | `Rule` | `Periodic cosine-sum window theorem` | `for w[n] = sum_(h=0..K) a_h*cos(2*pi*h*n/N) (length N, period N) and hop N/R with R a positive integer dividing N, sum_(m=0..R-1) w[n - m*N/R] = R * sum_(h: R divides h) a_h*cos(2*pi*h*n/N) (exact: harmonics not divisible by R cancel over the R shifts); w is COLA(N/R) iff a_h = 0 for every h >= 1 with R dividing h, with c = R*a_0 (verified on the full table below)` |
| 41 | `987626eb` | `Rule` | `Hann window COLA` | `periodic Hann w[n] = 0.5 - 0.5*cos(2*pi*n/N) is COLA(N/R) for every integer R >= 2 dividing N with constant c = R/2 (R = 2 gives c = 1, R = 4 gives c = 2; verified)` |
| 42 | `cb77e675` | `Rule` | `Hamming window COLA` | `periodic Hamming 0.54 - 0.46*cos(2*pi*n/N) is COLA(N/R) for every R >= 2 dividing N with c = 0.54*R (R = 2: c = 1.08, R = 4: c = 2.16; verified)` |
| 43 | `f21b535d` | `Rule` | `Blackman window COLA` | `periodic Blackman 0.42 - 0.5*cos(2*pi*n/N) + 0.08*cos(4*pi*n/N) is COLA(N/R) for R = 3 and every R >= 3 (c = 0.42*R) but NOT for hop N/2 (R = 2 divides h = 2: ripple 0.32 for N = 120, verified)` |
| 44 | `b3e6daef` | `Rule` | `Four-term minimum Blackman-Harris and Nuttall windows` | `COLA(N/R) iff R does not divide 1, 2 or 3, i.e. R >= 4 (c = 0.35875*R for Blackman-Harris, 0.355768*R for Nuttall); R = 3 fails (ripple 0.0701 and 0.0756, verified)` |
| 45 | `d3e4c3f6` | `Rule` | `Five-term flat-top window COLA` | `harmonics 1..4 are present so COLA(N/R) requires R >= 5 (ripple 0.0556 at R = 4, constant 1.07789 at R = 5 for the coefficients 0.21557895, 0.41663158, 0.277263158, 0.083578947, 0.006947368)` |
| 46 | `3e9f5ca6` | `Rule` | `Rectangular window COLA` | `w = 1 on [0, L-1] is COLA(a) iff a divides L (c = L/a); for a > L the sum has gaps, for a not dividing L it is not constant` |
| 47 | `e2b40bea` | `Rule` | `Triangular (Bartlett) window COLA` | `w[n] = 1 - abs(2*n/N - 1) (period N) is COLA(N/R) with c = R/2 for even R (hop N/2: c = 1, hop N/4: c = 2, hop N/6: c = 3) and not COLA for odd R (ripple 1/R for R = 3, 5 with N = 120, verified)` |
| 48 | `e6a4e9ff` | `Rule` | `Window length and COLA family` | `for a COLA window of length L and hop a the number of overlapping frames at each sample is L/a (R = L/a); at R = 2 the window is called 50 percent overlap, R = 4 75 percent overlap` |
| 49 | `d022358c` | `Rule` | `Symmetric versus periodic windows` | `the symmetric Hann window 0.5 - 0.5*cos(2*pi*n/(N-1)) is not exactly COLA; with hop N/2 the overlap-add ripple is 0.00612 for N = 256, 0.00306 for N = 512 and 0.00153 for N = 1024 (about 1.57/N, measured) and 0.00249 at hop N/4 for N = 256, whereas the periodic (DFT-even) Hann has ripple of order 1e-16` |
| 50 | `069f469c` | `Rule` | `Hop larger than window` | `if a > L there are time samples covered by no frame, the STFT is not injective and no COLA window exists (c = 0 on the gaps)` |
| 51 | `0e2b5984` | `Rule` | `Tukey window COLA` | `a Tukey window of length L with total taper fraction r (raised-cosine ramps of length r*L/2 at each end, flat middle) is COLA with c = 1 at hop a = (1 - r/2)*L (the falling ramp of one frame overlaps the rising ramp of the next exactly; requires a integer), because the ramps satisfy r(t) + r(1 - t) = 1` |
| 52 | `f35fe611` | `Rule` | `Raised-cosine ramp identity` | `r(t) = 0.5 - 0.5*cos(pi*t) on [0, 1] satisfies r(t) + r(1 - t) = 1 (and sin**2(pi*t/2) + cos**2(pi*t/2) = 1 is the square-root version used by WOLA windows), so any window made of complementary ramps is COLA at hop = length minus ramp length with c = 1` |
| 53 | `a8197954` | `Rule` | `Gaussian window COLA (approximate)` | `by Poisson summation sum_k exp(-pi*((n - k*a)/s)**2) = (s/a)*(1 + 2*sum_(m>=1) exp(-pi*(m*s/a)**2)*cos(2*pi*m*n/a)) for the infinite sequence of samples (verified numerically), so the relative first-harmonic amplitude is 2*exp(-pi*(s/a)**2) and the relative peak-to-peak ripple 4*exp(-pi*(s/a)**2) (s = a: 0.1729, s = 1.5*a: 3.41e-3, s = 2*a: 1.39e-5)` |


#### P02.C03 COLA sums of standard periodic windows (period N = 120, hop N/R; "constant c" means sum_m w[n - m*N/R] = c for all n, "ripple" is max minus min; every cell computed)  (leaves 54..61, 8 leaves)

| ord | key | kind | expression | Overlap-add sum of w, R = 2, 3, 4, 5, 6, 8 |
|---:|:---|:---|:---|:---|
| | | | **Cosine-sum and triangular windows** | |
| 54 | `7a47235b` | `Row` | `rectangular` | `R=2: constant 2; R=3: constant 3; R=4: constant 4; R=5: constant 5; R=6: constant 6; R=8: constant 8` |
| 55 | `60ba120a` | `Row` | `Hann (periodic)` | `R=2: constant 1; R=3: constant 1.5; R=4: constant 2; R=5: constant 2.5; R=6: constant 3; R=8: constant 4` |
| 56 | `1186e9ad` | `Row` | `Hamming (periodic, a0=0.54)` | `R=2: constant 1.08; R=3: constant 1.62; R=4: constant 2.16; R=5: constant 2.7; R=6: constant 3.24; R=8: constant 4.32` |
| 57 | `f935b91f` | `Row` | `Blackman (periodic, 0.42/0.5/0.08)` | `R=2: ripple 0.32; R=3: constant 1.26; R=4: constant 1.68; R=5: constant 2.1; R=6: constant 2.52; R=8: constant 3.36` |
| 58 | `0c8103c6` | `Row` | `Nuttall 4-term (0.355768/0.487396/0.144232/0.012604)` | `R=2: ripple 0.577; R=3: ripple 0.0756; R=4: constant 1.42307; R=5: constant 1.77884; R=6: constant 2.13461; R=8: constant 2.84614` |
| 59 | `ef4e1dc0` | `Row` | `Blackman-Harris 4-term (0.35875/0.48829/0.14128/0.01168)` | `R=2: ripple 0.565; R=3: ripple 0.0701; R=4: constant 1.435; R=5: constant 1.79375; R=6: constant 2.1525; R=8: constant 2.87` |
| 60 | `00b63010` | `Row` | `flat-top 5-term (0.21557895/0.41663158/0.277263158/0.083578947/0.006947368)` | `R=2: ripple 1.11; R=3: ripple 0.501; R=4: ripple 0.0556; R=5: constant 1.07789; R=6: constant 1.29347; R=8: constant 1.72463` |
| 61 | `1bee4d2c` | `Row` | `Bartlett triangular 1-abs(2n/N-1) (periodic)` | `R=2: constant 1; R=3: ripple 0.333; R=4: constant 2; R=5: ripple 0.2; R=6: constant 3; R=8: constant 4` |


#### P02.C04 WOLA sums (sum of w**2) of standard periodic windows (period N = 120, hop N/R; every cell computed)  (leaves 62..69, 8 leaves)

| ord | key | kind | expression | Weighted overlap-add sum of w**2, R = 2, 3, 4, 5, 6, 8 |
|---:|:---|:---|:---|:---|
| | | | **Squared-window sums (analysis and synthesis both w)** | |
| 62 | `f71ba8db` | `Row` | `sine sin(pi n/N)` | `R=2: constant 1; R=3: constant 1.5; R=4: constant 2; R=5: constant 2.5; R=6: constant 3; R=8: constant 4` |
| 63 | `4ee68afe` | `Row` | `Hann` | `R=2: ripple 0.5; R=3: constant 1.125; R=4: constant 1.5; R=5: constant 1.875; R=6: constant 2.25; R=8: constant 3` |
| 64 | `8b2f0738` | `Row` | `Hamming` | `R=2: ripple 0.423; R=3: constant 1.1922; R=4: constant 1.5896; R=5: constant 1.987; R=6: constant 2.3844; R=8: constant 3.1792` |
| 65 | `f68ef890` | `Row` | `Blackman` | `R=2: ripple 0.769; R=3: ripple 0.24; R=4: ripple 0.0256; R=5: constant 1.523; R=6: constant 1.8276; R=8: constant 2.4368` |
| 66 | `7a47235b` | `Row` | `rectangular` | `R=2: constant 2; R=3: constant 3; R=4: constant 4; R=5: constant 5; R=6: constant 6; R=8: constant 8` |
| 67 | `ce2b70f9` | `Row` | `Blackman-Harris 4-term` | `R=2: ripple 0.905; R=3: ripple 0.464; R=4: ripple 0.125; R=5: ripple 0.0165; R=6: ripple 0.000819; R=8: constant 2.06371` |
| 68 | `8108a545` | `Row` | `Bartlett` | `R=2: ripple 0.5; R=3: ripple 0.333; R=4: ripple 0.25; R=5: ripple 0.2; R=6: ripple 0.167; R=8: ripple 0.124` |
| 69 | `4d03ca68` | `Row` | `Vorbis sin(pi/2 sin^2(pi n/N))` | `R=2: constant 1; R=3: ripple 0.414; R=4: constant 2; R=5: ripple 0.0225; R=6: constant 3; R=8: constant 4` |


#### P02.C05 WOLA (weighted overlap-add) condition and perfect-reconstruction statements  (leaves 70..84, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 70 | `a7f98265` | `Rule` | `WOLA definition` | `analysis window g and synthesis window f satisfy WOLA(a) with constant c if sum_k f[n - k*a]*conj(g[n - k*a]) = c for all n; then the weighted overlap-add of unmodified frames returns c*x[n] (x_hat = (1/c) * sum_k f[n - k*a]*z_k[n - k*a])` |
| 71 | `62d1ca42` | `Rule` | `WOLA with f = g` | `sum_k abs(g[n - k*a])**2 = c, the condition for the least-squares ISTFT denominator to be constant; satisfied by g = sqrt(w) for any COLA window w with w >= 0 (g**2 = w)` |
| 72 | `fa7793d1` | `Rule` | `Cosine-sum square theorem` | `for w = g**2 with g = sum_h a_h*cos(2*pi*h*n/N) the squared window has harmonics up to 2K; WOLA(N/R) holds iff R does not divide any harmonic index with a nonzero coefficient of g**2 (verified on the table above)` |
| 73 | `693d91c4` | `Rule` | `Sine window` | `g[n] = sin(pi*n/N) (periodic length N) has g**2 = periodic Hann, so it satisfies WOLA(N/R) for every R >= 2 with c = R/2 (the "square-root Hann" window, verified)` |
| 74 | `9591da31` | `Rule` | `Hann window under WOLA` | `periodic Hann as both analysis and synthesis window satisfies WOLA(N/R) only for R >= 3 with c = 3*R/8 (R = 3: 1.125, R = 4: 1.5; hop N/2 has ripple 0.5), because (0.5 - 0.5*cos(theta))**2 = 3/8 - 0.5*cos(theta) + (1/8)*cos(2*theta)` |
| 75 | `24a70a73` | `Rule` | `Hamming under WOLA` | `the mean of the squared periodic Hamming window is 0.54**2 + 0.46**2/2 = 0.3974, and WOLA(N/R) holds exactly for R >= 3 with c = 0.3974*R (R = 3: 1.1922, R = 4: 1.5896; R = 2 fails with ripple 0.423 at N = 120, verified)` |
| 76 | `5b13f7fb` | `Rule` | `Princen-Bradley condition` | `w[n]**2 + w[n + N/2]**2 = 1 for 0 <= n < N/2 (window length N, hop N/2); equivalent to WOLA(N/2) with c = 1 for the length-N window, the TDAC condition of the MDCT (see T06); satisfied by the sine window and by the Vorbis power-complementary window sin(pi/2*sin**2(pi*n/N)) (verified: constants 1 at R = 2, 4, 6, 8)` |
| 77 | `76144ecb` | `Rule` | `Kaiser-Bessel-derived window` | `w[n] = sqrt(cumsum(kaiser)[n]/sum(kaiser)) for n < N/2 mirrored satisfies the Princen-Bradley condition exactly by construction (cumulative sums of a symmetric kernel complement each other)` |
| 78 | `7bab6e57` | `Rule` | `Power-complementary window design` | `any window of the form g[n] = sin(phi[n]) with phi[n] + phi[n + N/2] = pi/2 satisfies g[n]**2 + g[n + N/2]**2 = 1` |
| 79 | `e9918217` | `Rule` | `Exact perfect reconstruction condition for M bins (time-domain form)` | `the STFT with hop a, M bins (M divides N), analysis window g, synthesis window f (x_hat[n] = sum_k f[n - k*a]*(1/M)*sum_l V(k, l)*e**(2*pi*i*l*n/M)) reconstructs x exactly for all x iff sum_k f[n - k*a]*conj(g[n - k*a + l*M]) = delta_(l, 0) for all n and all l (mod N/M) (derived and verified with the canonical dual window on Z_12, residual 8e-16)` |
| 80 | `38423125` | `Rule` | `Painless (no aliasing) special case` | `if supp g is contained in M consecutive samples, only l = 0 survives and the exact PR condition reduces to sum_k f[n - k*a]*conj(g[n - k*a]) = 1 (the WOLA condition with c = 1)` |
| 81 | `30786da6` | `Rule` | `Aliasing term in undersampled frequency` | `for M smaller than the window length the frame spectrum is the DFT of the time-aliased (folded) frame, z_alias[n] = sum_(p) z[n + p*M], so the inverse DFT returns the folded frame, not the frame; the l != 0 terms in the PR condition are the unwanted alias terms` |
| 82 | `5d98dcaa` | `Rule` | `Fast WOLA by folding (polyphase analysis)` | `for window length L = P*M, Y[k, l] = sum_(n=0..M-1) (sum_(p=0..P-1) x[k*a + n + p*M]*conj(g[n + p*M])) * e**(-2*pi*i*l*n/M) (verified): fold the windowed frame into M samples, then one M-point FFT; cost M*P multiplications plus one FFT per frame` |
| 83 | `f11e8cd5` | `Rule` | `Uniform DFT filter bank equivalence` | `an STFT with M bins and hop a is an M-channel complex-modulated filter bank with prototype h[n] = conj(g[-n]) and decimation a; maximally decimated (a = M) gives a critically sampled DFT filter bank, perfect reconstruction iff the polyphase components of the prototype form a paraunitary system (for orthogonal designs)` |
| 84 | `e12ad72f` | `Rule` | `Modification safety` | `if the frames are modified and the modified STFT is not consistent, the OLA output has aliasing errors scaled by the modification; the standard remedy is a synthesis window (WOLA) and an overlap of at least 75 percent (R >= 4) for spectral modification` |


#### P02.C06 Time-frequency tilings and resolution  (leaves 85..96, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 85 | `b864efb0` | `Rule` | `Time and frequency bin sizes` | `with sampling rate fs, window length N samples and hop a, the frequency bin spacing is fs/M (M the DFT length, M = N without zero padding), the window duration N/fs and the hop duration a/fs` |
| 86 | `221bf896` | `Rule` | `Heisenberg (Gabor) limit on Z_N` | `there is no sharp finite-circle analogue of sigma_t*sigma_f >= 1/2 (circular variances are not well defined); the exact finite statements are the support, entropic and Donoho-Stark relations (see the uncertainty-principle part) and, for l2(Z), the continuous Gabor limit applied to the DTFT window` |
| 87 | `75a97663` | `Rule` | `Nominal main-lobe widths (null to null, in DFT bins)` | `rectangular 2, Hann 4, Hamming 4, Blackman 6, 4-term Blackman-Harris 8 (standard window tables); a periodic cosine-sum window with K harmonics has at most 2*K + 1 nonzero N-point DFT bins (k = 0, +-1..+-K), exact` |
| 88 | `5fa17e62` | `Rule` | `Frequency resolution of the spectrogram` | `two equal-amplitude tones are resolved by a window if separated by more than the main-lobe half-width times fs/N (Hann: 2 bins, i.e. 2*fs/N); more precisely the 3 dB resolution is the ENBW times fs/N (Hann ENBW = 1.5 bins, Hamming 1.363, Blackman 1.727, rectangular 1)` |
| 89 | `fae3852f` | `Rule` | `Time resolution of the spectrogram` | `events separated by less than the effective window duration are merged; for a Gaussian window of standard deviation sigma_n samples the spectrogram of an impulse has standard deviation sigma_n/sqrt(2) in time (the squared Gaussian is a Gaussian of variance sigma_n**2/2)` |
| 90 | `42e73919` | `Rule` | `Gaussian-window spectrogram of a linear chirp` | `for x[n] = e**(i*beta*n**2/2) and g[n] = exp(-n**2/(2*sigma**2)), abs(V(m, w))**2 is proportional to exp(-sigma**2*(w - beta*m)**2/(1 + beta**2*sigma**4)) (verified numerically), a Gaussian ridge along w = beta*m with frequency standard deviation s = sqrt((1 + beta**2*sigma**4)/(2*sigma**2))` |
| 91 | `9f0f2358` | `Rule` | `Optimal Gaussian window for a chirp` | `minimising s**2 = 1/(2*sigma**2) + beta**2*sigma**2/2 over sigma gives sigma**2 = 1/abs(beta) and minimum ridge variance s**2 = abs(beta) (the window length scales as abs(beta)**(-1/2); for beta = 0 the ridge width 1/(sqrt(2)*sigma) decreases without bound as sigma grows)` |
| 92 | `a3247693` | `Rule` | `Zero-padding` | `padding a length-L frame with M - L zeros before the M-point DFT samples the same DTFT of the windowed frame on a finer grid of spacing 2*pi/M; it does not improve true resolution (still 2*pi/L) but reduces the picket-fence loss and gives interpolated peaks` |
| 93 | `bcb51766` | `Rule` | `Zero-padding and invertibility` | `with zero padding M > L the STFT is more redundant (M/a complex values per sample) but the PR condition is unchanged (sum_k f g = 1) because alias terms vanish when M >= L` |
| 94 | `1888f871` | `Rule` | `Phase of a delayed impulse` | `for an impulse at n0 and frame start k*a (j0 = n0 - k*a inside the window), the frame-local STFT is g[j0]*e**(-i*w*j0) with phase slope -j0 samples, while the absolute-phase STFT V = e**(-i*w*k*a)*Y has phase slope -n0 samples (global group delay)` |
| 95 | `f071db08` | `Rule` | `Phase unwrapping across frames` | `for a stationary tone of frequency w0 the absolute-phase STFT advances by w0*a between consecutive frames (verified in the phase-vocoder instantaneous frequency estimate, error 0 for pure tones) while the frame-local phase advances by (w0 - w_l)*a` |
| 96 | `b96bc828` | `Rule` | `Frame rate and hop` | `the frame rate is fs/a frames per second and the redundancy of a one-sided real STFT with M = L bins is about (M/2 + 1)*2/a real numbers per sample, i.e. M/a for large M` |


### Part P03 — SPECTROGRAM: DEFINITIONS, STATISTICS AND SCALES  (leaves 97..128)


#### P03.C01 Spectrogram definitions and basic properties  (leaves 97..118, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 97 | `b0e488cf` | `Rule` | `Spectrogram: S_g x(k, l)` | `abs(V_g x(k, l))**2 (squared magnitude of the STFT; the power spectrogram), abs(V_g x) is the magnitude spectrogram, 10*log10(S) the dB spectrogram, and log(1 + C*abs(V)) the usual compressed display (C > 0)` |
| 98 | `eba2c799` | `Rule` | `Spectrogram nonnegativity and phase loss: S >= 0, S does not determine the STFT phase; the map x` | `S_g x is invariant under x -> e**(i*phi)*x (global phase) and, for real windows, under x -> conj(x) with frequency reversal l -> M - l` |
| 99 | `da8030a8` | `Rule` | `Spectrogram total energy` | `sum_(k, l) S_g x(k, l) = M*sum_n abs(x[n])**2*sum_k abs(g[n - k*a])**2 (verified for M = N), so with a WOLA window of constant c the total is M*c*norm(x)**2` |
| 100 | `2b7de227` | `Rule` | `Spectrogram covariance` | `S_g (M_s T_r x)(p, q) = S_g x(p - r, q - s) on Z_N (verified through the STFT covariance relations), spectrograms translate with the signal in time and frequency` |
| 101 | `ece0c198` | `Rule` | `Spectrogram as smoothed Wigner distribution (Z_N, N odd)` | `S_g x(n0, k0) = (1/N)*sum_(n, k) W_x(n, k)*W_g(n - n0, k - k0) (verified exactly for N = 9), the spectrogram is the Wigner distribution of x convolved with the Wigner distribution of the window` |
| 102 | `f804d2a8` | `Rule` | `Spectrogram of a stationary tone` | `for x[n] = A*e**(i*w0*n) the spectrogram is constant in time, S(m, w) = A**2*abs(G(w - w0))**2 with G the DTFT of the window (a copy of the window power spectrum centred at w0)` |
| 103 | `491bb940` | `Rule` | `Spectrogram of a real sinusoid` | `A*cos(w0*n + phi) gives two copies of the window spectrum at +-w0 with weight A**2/4 each; the copies overlap and interfere near w = 0 and w = pi if w0 is within the main-lobe half-width of those bins` |
| 104 | `2b91ead3` | `Rule` | `Spectrogram of an impulse` | `S(m, w) = abs(g[n0 - m])**2 for all w (a vertical line at n0 with the time profile of the squared window, flat in frequency)` |
| 105 | `839f7a3e` | `Rule` | `Spectrogram of a linear chirp with Gaussian window` | `Gaussian ridge along the instantaneous frequency (see optimal window entry), exact formula abs(V)**2 proportional to exp(-sigma**2*(w - beta*m)**2/(1 + beta**2*sigma**4))` |
| 106 | `6eacc526` | `Rule` | `Spectrogram of white noise` | `for complex white Gaussian noise of variance s2 each STFT value is complex Gaussian with variance s2*sum_n abs(g[n])**2, so S is exponentially distributed (chi-square with 2 degrees of freedom, mean s2*norm(g)**2, standard deviation equal to the mean, coefficient of variation 1)` |
| 107 | `30d75552` | `Rule` | `Spectrogram of real white noise` | `bins l = 0 and l = M/2 are chi-square with 1 degree of freedom (mean s2*norm(g)**2, variance twice the mean squared), all other bins chi-square with 2 degrees of freedom` |
| 108 | `4a5979c3` | `Rule` | `Mean of log spectrogram of noise` | `E[ln S] = ln(mean) - gamma_E (Euler constant 0.5772...) for the exponential distribution, so the log of a single periodogram bin is biased low by 2.51 dB (10*log10(e**gamma_E) = 2.507 dB), the origin of the standard log-bias correction` |
| 109 | `95edb41a` | `Rule` | `Neighbouring-bin correlation for white noise` | `the complex correlation of adjacent bins (M = N) equals sum_n g[n]**2*e**(-2*pi*i*n/N) / sum_n g[n]**2: 0 for rectangular, -2/3 for Hann, -0.625 for Hamming, -0.755 for Blackman (computed), so smoothed windows give strongly dependent adjacent bins` |
| 110 | `f2767f48` | `Rule` | `Frame-to-frame correlation` | `for hop a the complex correlation of the same bin in frames k and k + 1 is rho = sum_n g[n]*g[n - a]/sum_n g[n]**2 (periodogram power correlation abs(rho)**2): Hann 0.1667 at 50 percent overlap and 0.659 at 75 percent, Hamming 0.2338 and 0.7069, Blackman 0.0896 and 0.5667, rectangular 0.5 and 0.75 (computed, linear overlap of length N windows)` |
| 111 | `703f9943` | `Rule` | `Welch estimator as time average of the spectrogram: S_welch(l)` | `(1/(K*sum_n abs(g[n])**2)) * sum_k abs(Y[k, l])**2 over K frames; for non-overlapping frames of white noise the variance is that of a single periodogram divided by K (standard result), and overlap correlations are given by the frame-to-frame correlation entry above` |
| 112 | `d8ef4ff1` | `Rule` | `Spectrogram versus periodogram` | `S_g x with a window of the full length N and one frame is the modified periodogram; the spectrogram (K frames) is a time-resolved sequence of modified periodograms, each with chi-square 2-degree-of-freedom variability` |
| 113 | `ebc0e425` | `Rule` | `Mel scale conversion` | `m = 2595*log10(1 + f/700) (O'Shaughnessy form), f = 700*(10**(m/2595) - 1); a mel filterbank applies triangular filters equally spaced in m to the power spectrogram` |
| 114 | `a2d41ed7` | `Rule` | `Bark scale (Zwicker)` | `z = 13*atan(0.00076*f) + 3.5*atan((f/7500)**2) (Hz to Bark, critical-band rate)` |
| 115 | `fe1601b1` | `Rule` | `Equivalent rectangular bandwidth scale (Glasberg-Moore)` | `ERB(f) = 24.7*(4.37*f/1000 + 1) Hz, ERB-rate = 21.4*log10(4.37*f/1000 + 1)` |
| 116 | `b082a8cc` | `Rule` | `Spectrogram dynamic range` | `a Hann window gives sidelobes decaying at 18 dB per octave with first sidelobe -31.5 dB, Blackman -58 dB, Blackman-Harris 4-term -92 dB, which sets the displayable dynamic range of a single tone's spectrogram` |
| 117 | `d2bd1b0a` | `Rule` | `Spectrogram interpolation and plotting` | `pcolormesh of the one-sided array with frequency axis l*fs/M for l = 0..M/2 and time axis (k*a + (L-1)/2)/fs (centre of frame k); the centre convention shifts the time axis by half a window relative to the frame start` |
| 118 | `6b076669` | `Rule` | `Phase from magnitude (inconsistent array)` | `an arbitrary nonnegative array is generally not the magnitude of any STFT; consistency requires at least that the array lies in the image of the magnitude map, a nonlinear set; Griffin-Lim iterates between the consistent-STFT set and the given-magnitude set` |


#### P03.C02 Standard resolution table values (N-sample windows, bin spacing fs/N)  (leaves 119..128, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Window and quantity (N = window length, DFT length N)** | |
| 119 | `a20927e9` | `Row` | `Rectangular: ENBW, first sidelobe, sidelobe decay` | `1.0 bins, -13.3 dB, 6 dB per octave (computed ENBW = N*sum(w**2)/sum(w)**2 = 1)` |
| 120 | `4550c596` | `Row` | `Hann: ENBW, first sidelobe, sidelobe decay` | `1.5 bins, -31.5 dB, 18 dB per octave (ENBW computed = 1.5)` |
| 121 | `ea5dd26c` | `Row` | `Hamming (0.54, 0.46): ENBW, first sidelobe, sidelobe decay` | `1.3628 bins (computed), about -43 dB (first sidelobe), 6 dB per octave` |
| 122 | `f31f5c4f` | `Row` | `Blackman (0.42, 0.5, 0.08): ENBW, first sidelobe` | `1.7268 bins (computed), about -58 dB, decay 18 dB per octave` |
| 123 | `66c8972c` | `Row` | `Bin spacing and window duration: fs = 16000 Hz, N = 400 (25 ms)` | `spacing 40 Hz, ENBW(Hann) = 60 Hz, mainlobe width(Hann) = 160 Hz` |
| 124 | `25d147d8` | `Row` | `Bin spacing and window duration: fs = 44100 Hz, N = 2048` | `spacing 21.533 Hz, window 46.44 ms, ENBW(Hann) = 32.30 Hz` |
| 125 | `eb951dc5` | `Row` | `Bin spacing and window duration: fs = 44100 Hz, N = 4096` | `spacing 10.766 Hz, window 92.88 ms` |
| 126 | `5a307c13` | `Row` | `Frame rate: fs = 16000 Hz, hop a = 160` | `100 frames per second (hop 10 ms)` |
| 127 | `9d35ff5c` | `Row` | `Frame rate: fs = 44100 Hz, hop a = 512` | `86.13 frames per second (hop 11.61 ms)` |
| 128 | `7c69f391` | `Row` | `Redundancy: M = L = 512, hop 128` | `4 complex values per sample; for a real signal the one-sided STFT has 257 complex values per 128 samples = 2.0078 complex values (4.0156 real numbers) per sample` |


### Part P04 — PHASE VOCODER, GRIFFIN-LIM AND PHASE RETRIEVAL FROM STFT MAGNITUDE  (leaves 129..158)


#### P04.C01 Phase vocoder (analysis, modification, synthesis)  (leaves 129..139, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 129 | `dcbb2afd` | `Rule` | `Heterodyned phase increment: Delta_phi[k, l]` | `phase(Y[k, l]) - phase(Y[k-1, l]) - w_l*a_analysis with w_l = 2*pi*l/M, for the frame-local STFT with analysis hop a_analysis (for a pure tone of frequency w0 and bin l the quantity is exactly (w0 - w_l)*a_analysis mod 2*pi, verified: the estimate below has zero error for a pure complex exponential)` |
| 130 | `26ad687f` | `Rule` | `Instantaneous frequency estimate: w_hat[k, l]` | `w_l + princarg(Delta_phi[k, l])/a_analysis with princarg(t) = t - 2*pi*round(t/(2*pi)) mapping to (-pi, pi]; exact for a stationary complex tone of frequency w0 whenever abs(w0 - w_l)*a_analysis < pi` |
| 131 | `8f8f36c9` | `Rule` | `Unambiguous frequency range of the estimate` | `abs(w - w_l) < pi/a_analysis, i.e. a deviation of less than M/(2*a_analysis) bins from bin l; the nearest bin is always within 0.5 bins, and a Hann main lobe (2 bins each side) needs a_analysis < M/4 (overlap of at least 75 percent), a Hamming main lobe (about 2 bins) the same` |
| 132 | `f9ecb322` | `Rule` | `Phase-vocoder time scaling: synthesis phase phi_s[k, l]` | `phi_s[k-1, l] + a_synthesis*w_hat[k, l] with magnitude abs(Y[k, l]) unchanged and stretch factor alpha = a_synthesis/a_analysis (alpha > 1 slows, alpha < 1 speeds); the output is the LS overlap-add of IDFT frames at hop a_synthesis normalised by sum_k g[n - k*a_synthesis]**2` |
| 133 | `ac58377b` | `Rule` | `Initial phase condition` | `phi_s[0, l] = phase(Y[0, l]) so that alpha = 1 returns the input unchanged (up to the ISTFT consistency of the first frames)` |
| 134 | `ff8e68ff` | `Rule` | `Pitch shifting by ratio r` | `time-stretch by r (alpha = r) and resample the output by 1/r (resampling restores the duration and multiplies all frequencies by r); formant-preserving variants use a spectral envelope correction` |
| 135 | `ef66cf6b` | `Rule` | `Vertical phase coherence (phasiness)` | `independent phase advance per bin loses the relative phase between bins of one sinusoid (main-lobe bins of a partial must keep a fixed phase relation), producing reverberant artefacts; the classical remedy is identity phase locking` |
| 136 | `d7cbf69c` | `Rule` | `Identity phase locking (Laroche-Dolson)` | `detect spectral peaks per frame, assign each bin to the nearest peak, advance only the peak phase by the instantaneous frequency estimate and set phi_s[k, l] = phi_s[k, l_peak] + phase(Y[k, l]) - phase(Y[k, l_peak]) for the bins around the peak` |
| 137 | `c465e05c` | `Rule` | `Transient handling` | `phase-locking cannot preserve attacks; practical vocoders reset phases at detected onsets (phase reset or transient re-synthesis)` |
| 138 | `1b961d00` | `Rule` | `Phase vocoder versus WSOLA and PSOLA` | `time-domain methods select overlapping grains with maximum waveform similarity (cross-correlation) and avoid phase estimation, at the cost of artefacts for polyphonic signals` |
| 139 | `4cc9c331` | `Rule` | `Cost of a phase vocoder` | `per frame one forward FFT, O(M) phase arithmetic, one inverse FFT; real-time latency L - a samples for window length L` |


#### P04.C02 Phase-gradient relations for the Gaussian window (basis of phase-gradient heap integration, PGHI)  (leaves 140..142, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 140 | `5282dc1b` | `Rule` | `Gaussian STFT (continuous): V(x, w)` | `integral f(t)*exp(-pi*(t - x)**2/lambda)*exp(-2*pi*i*w*t) dt, lambda > 0 the window parameter` |
| 141 | `952a1039` | `Rule` | `Phase-magnitude relations for the Gaussian window` | `with V = exp(s + i*phi), d phi/d x = (1/lambda)*d s/d w and d phi/d w = -lambda*d s/d x - 2*pi*x (verified by finite differences on a random signal, relative error 1e-8); these are the Cauchy-Riemann relations of the Bargmann-type analytic structure` |
| 142 | `c972afbf` | `Rule` | `PGHI (Prusa-Balazs-Soendergaard 2017)` | `estimate the phase derivatives from these formulas applied to the discrete log-magnitude, then integrate the phase starting from the largest magnitude bins by a heap (priority queue) following the gradient, giving a non-iterative phase reconstruction that initialises Griffin-Lim` |


#### P04.C03 Griffin-Lim algorithm  (leaves 143..150, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 143 | `360420c2` | `Rule` | `Griffin-Lim problem` | `given target magnitudes A[k, l] >= 0, find x minimising sum_(k, l) (abs(STFT x [k, l]) - A[k, l])**2, equivalent to minimising the distance between the set of consistent STFTs and the set of arrays with magnitude A` |
| 144 | `4b1e7872` | `Rule` | `Griffin-Lim iteration` | `x_(n+1) = ISTFT(A * STFT(x_n)/abs(STFT(x_n))) with LS-ISTFT; each step is an alternating projection (first onto the magnitude set, then onto the range of the STFT)` |
| 145 | `fcc183bf` | `Rule` | `Monotonicity of Griffin-Lim: the spectral inconsistency sum_(k, l) (abs(STFT x_n [k, l]) - A[k, l])**2 is nonincreasing along the iteration (verified numerically on a random signal: 16.49` | `2.89 in 40 iterations on N = 32, hop 8, Hann), and converges to a critical point of the objective (generally a local, not a global, minimum)` |
| 146 | `7d32a055` | `Rule` | `Convergence of Griffin-Lim` | `the objective sequence converges (nonincreasing, nonnegative); the iterates need not converge to the true signal, and the limit may have STFT magnitude different from A; spectral convergence SC = norm(abs(STFT x) - A)/norm(A) is the standard measure` |
| 147 | `a9e3d0f2` | `Rule` | `Fast Griffin-Lim (Perraudin-Balazs-Soendergaard 2013)` | `t_n = c_n + alpha*(c_n - c_(n-1)) with c_n = P_C1(P_C2(t_(n-1))), momentum alpha near 0.99, accelerates convergence at no extra cost per iteration (alpha = 0 gives Griffin-Lim)` |
| 148 | `29737a6a` | `Rule` | `Griffin-Lim initialisation` | `random phase, zero phase or PGHI phase; PGHI initialisation followed by a few fast Griffin-Lim iterations is the usual high-quality pipeline` |
| 149 | `fbefbb1c` | `Rule` | `Cost per Griffin-Lim iteration` | `one STFT and one ISTFT, i.e. 2*(N/a) FFTs of length M, O((N/a)*M*log M)` |
| 150 | `1fbbf14c` | `Rule` | `Consistency measure of an array` | `for a Y in C**(K x M), the inconsistency norm(Y - STFT(ISTFT(Y)))/norm(Y) is zero iff Y is a valid STFT (WOLA windows)` |


#### P04.C04 Phase retrieval from STFT magnitude (uniqueness and guarantees)  (leaves 151..158, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 151 | `8ad68adf` | `Rule` | `Trivial ambiguities` | `x and e**(i*phi)*x have identical STFT magnitudes for every window (global phase); for real signals only the sign remains` |
| 152 | `fa93ab75` | `Rule` | `Real signals, generic frames` | `a generic frame of M >= 2*N - 1 vectors in R**N determines x up to sign from the magnitudes of its coefficients (Balan-Casazza-Edidin 2006), and 2*N - 1 is necessary; the complement property characterises injectivity` |
| 153 | `402268bf` | `Rule` | `Complex signals, generic frames` | `M >= 4*N - 4 generic vectors in C**N suffice for phase retrieval up to a global phase (Conca-Edidin-Hering-Vinzant 2015); M >= 4*N - 2 was shown earlier (Balan-Casazza-Edidin); at least 4*N - 4 vectors are necessary for N = 2**k + 1 (stated from memory of the literature)` |
| 154 | `8c62e68b` | `Rule` | `Gabor phase retrieval on Z_N` | `for generic windows there are index sets of the Gabor system of size about 4*N - 4 for which the magnitudes determine every x up to a global phase (Bojarovska-Flinth 2016, stated from memory); with all N**2 time-frequency shifts the injectivity holds for almost every window` |
| 155 | `3438346d` | `Rule` | `PhaseLift` | `lifting x to X = x*x^H and minimising the trace subject to linear constraints on abs(<x, a_j>)**2 recovers x exactly with high probability from O(N) Gaussian measurements (Candes-Strohmer-Voroninski 2013, Candes-Li 2014); for STFT measurements structured recovery uses lifted formulations with banded structure` |
| 156 | `83569a77` | `Rule` | `Local phase retrieval by overlap` | `with window length W and hop L <= W/2 the STFT magnitudes overlap enough to propagate phase from a known part of the signal to the rest (Nawab-Quatieri-Lim 1983 uniqueness up to a global phase under a nonvanishing-window condition; stated from memory)` |
| 157 | `9961f964` | `Rule` | `Wirtinger flow and amplitude flow` | `gradient descent on the quartic amplitude-based loss sum_j (abs(<a_j, z>)**2 - y_j)**2 with spectral initialisation attains linear convergence from O(N) Gaussian measurements (Candes-Li-Soltanolkotabi 2015); the same loss with STFT measurements is the basis of gradient-based phase reconstruction` |
| 158 | `ae8c54ca` | `Rule` | `Fienup HIO and error-reduction analogy` | `Griffin-Lim is the error-reduction algorithm of Gerchberg-Saxton-Fienup type for the STFT constraint sets (magnitude set and consistency set)` |


### Part P05 — DISCRETE GABOR TRANSFORM AND GABOR FRAMES ON Z_N  (leaves 159..263)


#### P05.C01 Gabor systems, analysis, synthesis and the frame operator  (leaves 159..175, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 159 | `6c913da9` | `Rule` | `Gabor system on Z_N: for a window g in C**N and time step a, number of channels M (a and M divide N, modulation step b = N/M), G(g, a, M)` | `{ M_(l*N/M) T_(k*a) g : k = 0..N/a - 1, l = 0..M - 1 } with atoms g_(k, l)[n] = g[n - k*a]*e**(2*pi*i*l*n/M)` |
| 160 | `5d5de6d9` | `Rule` | `Number of atoms and redundancy` | `the system has (N/a)*M atoms in dimension N, redundancy red = (N/a)*M/N = M/a = N/(a*b); a frame needs red >= 1, red = 1 is critical sampling` |
| 161 | `f18fb297` | `Rule` | `Gabor analysis operator: C_g f` | `( <f, g_(k, l)> )_(k, l) = the STFT of f with hop a and M frequency samples (frame index k, bin l), computed by N/a windowed length-M DFTs (frames folded to M samples if the window is longer than M)` |
| 162 | `4bda3c67` | `Rule` | `Gabor synthesis operator: D_g c` | `sum_(k, l) c[k, l]*g_(k, l) = C_g^H c, computed by (N/a) inverse FFTs of the length-N frames and overlap-add of window-weighted pieces` |
| 163 | `af7b0938` | `Rule` | `Gabor frame operator: S f` | `sum_(k, l) <f, g_(k, l)>*g_(k, l) = D_g C_g f, Hermitian positive semidefinite; G(g, a, M) is a frame iff S is invertible iff the atoms span C**N (in finite dimensions every spanning set is a frame)` |
| 164 | `570ed567` | `Rule` | `Frame bounds` | `A = lambda_min(S), B = lambda_max(S), A*norm(f)**2 <= sum abs(<f, g_(k, l)>)**2 <= B*norm(f)**2; the condition number B/A governs the stability of reconstruction` |
| 165 | `6cc79e89` | `Rule` | `Trace identity for frame bounds` | `trace(S) = (N/a)*M*norm(g)**2 (verified), hence A <= red*norm(g)**2 <= B; a tight frame (A = B) has A = B = red*norm(g)**2` |
| 166 | `7edb589a` | `Rule` | `Full lattice (a = 1, M = N)` | `S = N*norm(g)**2*I for every g (verified, orthogonality relation of the STFT), a tight frame with A = B = N*norm(g)**2, redundancy N` |
| 167 | `cad836df` | `Rule` | `Commutation of the Gabor frame operator` | `S commutes with the lattice operators T_a (time shift by a) and M_(N/M) (modulation e**(2*pi*i*n/M)) (verified), which is why the dual of a Gabor frame is again a Gabor frame on the same lattice and why S is diagonalised in the Zak domain` |
| 168 | `54fe269f` | `Rule` | `Canonical dual window` | `gamma = S**(-1) g, and G(gamma, a, M) is the canonical dual frame with the same lattice; reconstruction f = sum <f, g_(k, l)>*gamma_(k, l) = sum <f, gamma_(k, l)>*g_(k, l) (verified: canonical dual reproduces x exactly)` |
| 169 | `a92af0b2` | `Rule` | `Frame algorithm (Duffin-Schaeffer)` | `x_(n+1) = x_n + (2/(A + B))*S*(f - x_n) converges to f with error contraction (B - A)/(B + A) per step (verified: measured 0.4111 vs bound 0.4114 on Z_12); conjugate-gradient on S x = S f converges with factor (sqrt(B/A) - 1)/(sqrt(B/A) + 1)` |
| 170 | `18e4f381` | `Rule` | `Non-uniqueness of dual windows` | `the dual windows of G(g, a, M) form an affine space gamma_0 + h with h orthogonal to the adjoint system (verified: adding such an h to the canonical dual still reconstructs); the canonical dual has the smallest l2 norm among all dual windows (verified: norm 0.172 versus 2.14 for a perturbed dual)` |
| 171 | `5b3aa67c` | `Rule` | `Riesz basis characterisation` | `G(g, a, M) with (N/a)*M = N atoms is a frame iff it is a Riesz basis iff the atoms are linearly independent; then the canonical dual is the unique dual (biorthogonal system)` |
| 172 | `9617d9ad` | `Rule` | `Orthonormal Gabor basis` | `G(g, a, M) with M = a (critical sampling, atoms N) is an orthonormal basis iff the atoms are orthonormal iff S = I and norm(g)**2 = 1 (examples: g = delta_0 for any a = M with a*M = N; g = constant 1/sqrt(M) on a block of M samples; g = the indicator-type window below)` |
| 173 | `3b592168` | `Rule` | `Block-DFT ONB (critical sampling, a = M dividing N)` | `g = (1/sqrt(a))*1_[0, a) gives an orthonormal basis of C**N, namely the blockwise length-a DFT of N/a non-overlapping blocks (atoms (1/sqrt(a))*e**(2*pi*i*l*n/a) on block k); perfectly localised in time, poorly in frequency (Dirichlet-kernel leakage)` |
| 174 | `7d3db595` | `Rule` | `Gabor frame necessary condition` | `if G(g, a, M) is a frame then the number of atoms (N/a)*M >= N, equivalently M >= a (frequency sampling must be at least as dense as the time hop in samples); necessity also: sum_k abs(g[n - k*a])**2 > 0 for all n (support covers all time shifts)` |
| 175 | `386adc06` | `Rule` | `Frame existence for oversampled lattices does not follow from red >= 1` | `the periodic Hann window of length 24 with a = 2, M = 6 (redundancy 3) is NOT a frame (A = 0, a Zak zero), verified; so window choice matters beyond red` |


#### P05.C02 Painless nonorthogonal expansions (Daubechies-Grossmann-Meyer)  (leaves 176..181, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 176 | `e0141bed` | `Rule` | `Painless condition` | `supp g contained in M consecutive samples (the window is at most as long as the number of channels, "short window")` |
| 177 | `5c8bbf00` | `Rule` | `Painless diagonalisation` | `for supp g inside [0, M), S is diagonal with entries d[n] = M*sum_k abs(g[n - k*a])**2 (verified exactly for N = 12, M = 6, a = 3: off-diagonal part below 1e-10)` |
| 178 | `fbd852f0` | `Rule` | `Painless frame criterion` | `G(g, a, M) with supp g within M samples is a frame iff sum_k abs(g[n - k*a])**2 > 0 for all n; the frame bounds are A = M*min_n sum_k abs(g[n - k*a])**2 and B = M*max_n sum_k abs(g[n - k*a])**2 (verified, e.g. A = 5.1 and B = 14.1 for a test window)` |
| 179 | `f3e17f3f` | `Rule` | `Painless dual window: gamma[n]` | `g[n]/(M*sum_k abs(g[n - k*a])**2) (verified exact perfect reconstruction) so analysis with g and synthesis with gamma is a WOLA pair with c = 1/M per channel normalisation` |
| 180 | `d2709778` | `Rule` | `Painless tight window` | `g_tight[n] = g[n]/sqrt(M*sum_k abs(g[n - k*a])**2) generates a tight frame with A = B = 1` |
| 181 | `b682c82c` | `Rule` | `Painless case and WOLA` | `the painless Gabor expansion is exactly the weighted overlap-add STFT of this catalog with the window-length-at-most-M condition (no frequency aliasing)` |


#### P05.C03 Walnut and Janssen representations, Wexler-Raz and Ron-Shen duality  (leaves 182..191, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 182 | `c59dd8ed` | `Rule` | `Walnut representation: (S f)[n]` | `sum_(l=0..N/M - 1) G_l[n]*f[n - l*M] with G_l[n] = M*sum_k g[n - k*a]*conj(g[n - k*a - l*M]) (verified exactly), so S is a banded combination of diagonal operators times shifts by multiples of M; only l = 0 survives in the painless case` |
| 183 | `5159eeeb` | `Rule` | `Walnut and tight frames` | `G(g, a, M) is tight iff G_0[n] = A for all n and G_l[n] = 0 for all l != 0 and all n (the off-diagonal Walnut terms vanish)` |
| 184 | `47de6e62` | `Rule` | `Janssen representation` | `S = (M/a) * sum_(mu in adjoint lattice) <g, pi(mu) g> * pi(mu) with the adjoint lattice Lambda_adj = { T_(kk*M) M_(ll*N/a) : kk = 0..N/M - 1, ll = 0..a - 1 } of a*N/M points (verified numerically for N = 12, a = 3, M = 6: constant 2 = M/a)` |
| 185 | `e8be0f99` | `Rule` | `Finite Janssen sum length` | `the Janssen representation of S has only a*(N/M) terms (the points of the adjoint lattice); for the full lattice (a = 1, M = N) it has a single term and reduces to N*norm(g)**2*I, and S is a multiple of the identity (tight frame) iff <g, pi(mu) g> = 0 for all nonzero adjoint-lattice points mu` |
| 186 | `379bb2b8` | `Rule` | `Wexler-Raz biorthogonality` | `gamma is a dual window of g on G(g, a, M) iff <gamma, pi(mu) g> = (a/M)*delta_(mu, 0) for all mu in the adjoint lattice (verified: the canonical dual gives 0.5 at mu = 0 and 0 elsewhere for a/M = 0.5)` |
| 187 | `31dc6457` | `Rule` | `Ron-Shen duality` | `G(g, a, M) is a frame with bounds A, B iff the adjoint system { pi(mu) g : mu in the adjoint lattice } is a Riesz sequence with bounds (a/M)*A and (a/M)*B (verified numerically: Gram eigenvalues equal exactly (a/M) times the frame bounds), the finite form of the Ron-Shen duality principle` |
| 188 | `2be529d4` | `Rule` | `Gabor frame existence via adjoint` | `the frame property of G(g, a, M) is equivalent to linear independence of the a*(N/M) vectors pi(mu) g, mu in the adjoint lattice (finite-dimensional form of the duality; dimension count a*N/M <= N is the same as red >= 1)` |
| 189 | `7f9d93f7` | `Rule` | `Dual windows via Wexler-Raz` | `all dual windows gamma solve the underdetermined linear system B_adj gamma = (a/M)*e_0, whose minimal-norm solution is the canonical dual` |
| 190 | `be3bb0bd` | `Rule` | `Lawrence-Pfander-Walnut (prime N)` | `for prime N and almost every window g in C**N (Lebesgue), every subset of at most N atoms of the full Gabor system { pi(p, q) g } is linearly independent (full spark), so every lattice with at least N points that is a union of such atoms yields a frame` |
| 191 | `2d56c9bf` | `Rule` | `Gabor frame bounds are continuous in g` | `A(g) and B(g) are continuous functions of g on C**N (eigenvalues of a matrix depending continuously on g), the set of windows generating a frame for a fixed lattice is open and dense when red >= 1 (the complement is a proper algebraic subset)` |


#### P05.C04 Zak transform and critical sampling  (leaves 192..199, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 192 | `19b6afe6` | `Rule` | `Zak transform on Z_N with N = K*L: Z g(n, k)` | `sum_(j=0..L-1) g[(n + j*K) mod N]*e**(-2*pi*i*j*k/L), n in Z_N, k in Z_L (the finite analogue of the Zak transform Z f(t, w) = sum_k f(t + k)*e**(-2*pi*i*k*w) of l2(Z)/L2(R))` |
| 193 | `7752e92d` | `Rule` | `Zak transform properties (verified)` | `periodic in k (Z g(n, k + L) = Z g(n, k)), quasi-periodic in n (Z g(n + K, k) = e**(2*pi*i*k/L)*Z g(n, k)), inversion g[n] = (1/L)*sum_(k=0..L-1) Z g(n, k) (verified)` |
| 194 | `b24450e1` | `Rule` | `Zak transform diagonalises time and frequency shifts` | `Z (T_K g)(n, k) = e**(-2*pi*i*k/L)*Z g(n, k), and for the modulation by e**(2*pi*i*n/K) (frequency step N/K = L) Z(M g)(n, k) = e**(2*pi*i*n/K)*Z g(n, k) (both verified), so the lattice K*Z_N x L*Z_N acts by multiplication in the Zak domain` |
| 195 | `5c916ba1` | `Rule` | `Critical sampling criterion via Zak (Gabor system with time step K and K channels, a*b = N)` | `the K*L = N atoms form a basis of C**N iff Z g(n, k) != 0 for all n = 0..K-1, k = 0..L-1; in that case abs(det of the atom matrix) = K**(N/2)*product over (n, k) of abs(Z g(n, k)) (verified for (K, L) = (3,4), (2,3), (4,2), (2,5), (1,6), (6,1))` |
| 196 | `55d7be5e` | `Rule` | `Dual window at critical sampling` | `the canonical dual (biorthogonal) window satisfies Z gamma(n, k) = 1/(K*conj(Z g(n, k))) (verified on the six (K, L) cases above, with Z gamma*conj(Z g) = 1/K), so the dual window is obtained by inverting the Zak transform pointwise` |
| 197 | `d8656c55` | `Rule` | `Zak criterion for a Gabor ONB (critical sampling)` | `g generates an orthonormal basis iff abs(Z g(n, k))**2 = 1/K for all (n, k) (Parseval-type: Z g has constant modulus), which gives all orthonormal critically sampled Gabor windows: g = Z**(-1)(unimodular function with the quasi-periodicity)/sqrt(K)` |
| 198 | `3c8bf003` | `Rule` | `Zak zeros (Janssen)` | `a window with Z g(n0, k0) = 0 for some lattice point produces a critical Gabor system that is not a basis (verified: g = indicator of {0, K, 2K, 3K} gives det = 0 for K = 3, L = 4); quasi-periodicity forces Z g to have a zero in the continuous case for continuous g, which is the mechanism of the Balian-Low theorem` |
| 199 | `c4096f91` | `Rule` | `Zibulski-Zeevi matrix (rational redundancy)` | `for red = p/q the Zak transform block-diagonalises the frame operator into a field of small matrices built from Z g, and G(g, a, M) is a frame iff this matrix field has full rank at every point, the frame bounds being the extreme squared singular values (Zibulski-Zeevi 1997; standard theorem, not machine-checked here)` |


#### P05.C05 Computed frame bounds of Gabor systems on Z_24 (window g, time step a, M channels; A and B are the extreme eigenvalues of the frame operator S, verified against the explicit frame operator)  (leaves 200..244, 45 leaves)

| ord | key | kind | expression | Frame bounds A, B and condition number B/A |
|---:|:---|:---|:---|:---|
| | | | **Window: Hann length 24 (periodic, support all of Z_24)** | |
| 200 | `3b34bf97` | `Row` | `a=8, M=24 (atoms 72, redundancy 3)` | `A=27, B=27, B/A=1; painless (support <= M)` |
| 201 | `181335e4` | `Row` | `a=6, M=24 (atoms 96, redundancy 4)` | `A=36, B=36, B/A=1; painless (support <= M)` |
| 202 | `aa72b8c2` | `Row` | `a=4, M=24 (atoms 144, redundancy 6)` | `A=54, B=54, B/A=1; painless (support <= M)` |
| 203 | `634dd404` | `Row` | `a=4, M=12 (atoms 72, redundancy 3)` | `A=18, B=36, B/A=2` |
| 204 | `183af028` | `Row` | `a=3, M=12 (atoms 96, redundancy 4)` | `A=24, B=48, B/A=2` |
| 205 | `d2136d73` | `Row` | `a=6, M=8 (atoms 32, redundancy 1.33)` | `A=6, B=24, B/A=4` |
| 206 | `dc1c57e1` | `Row` | `a=4, M=8 (atoms 48, redundancy 2)` | `A=9, B=36, B/A=4` |
| 207 | `eb6d5244` | `Row` | `a=8, M=8 (atoms 24, redundancy 1)` | `A=4.5, B=18, B/A=4` |
| 208 | `99bccc9b` | `Row` | `a=2, M=6 (atoms 72, redundancy 3)` | `A=-5.11922e-15, B=72, B/A=inf (not a frame)` |
| | | | **Window: Gaussian s=5 wrapped on Z_24** | |
| 209 | `3b34bf97` | `Row` | `a=8, M=24 (atoms 72, redundancy 3)` | `A=0.860676, B=24, B/A=27.8851; painless (support <= M)` |
| 210 | `181335e4` | `Row` | `a=6, M=24 (atoms 96, redundancy 4)` | `A=4.99908, B=24.0056, B/A=4.80201; painless (support <= M)` |
| 211 | `aa72b8c2` | `Row` | `a=4, M=24 (atoms 144, redundancy 6)` | `A=17.5703, B=24.8607, B/A=1.41492; painless (support <= M)` |
| 212 | `634dd404` | `Row` | `a=4, M=12 (atoms 72, redundancy 3)` | `A=8.78225, B=12.4324, B/A=1.41563` |
| 213 | `183af028` | `Row` | `a=3, M=12 (atoms 96, redundancy 4)` | `A=13.9587, B=14.5058, B/A=1.03919` |
| 214 | `d2136d73` | `Row` | `a=6, M=8 (atoms 32, redundancy 1.33)` | `A=1.66093, B=8.00315, B/A=4.81847` |
| 215 | `dc1c57e1` | `Row` | `a=4, M=8 (atoms 48, redundancy 2)` | `A=5.75177, B=8.58408, B/A=1.49242` |
| 216 | `eb6d5244` | `Row` | `a=8, M=8 (atoms 24, redundancy 1)` | `A=0.143446, B=8.01029, B/A=55.8419` |
| 217 | `99bccc9b` | `Row` | `a=2, M=6 (atoms 72, redundancy 3)` | `A=8.3984, B=12.8193, B/A=1.5264` |
| | | | **Window: Gaussian s=3 wrapped on Z_24** | |
| 218 | `3b34bf97` | `Row` | `a=8, M=24 (atoms 72, redundancy 3)` | `A=0.000676278, B=24, B/A=35488.4; painless (support <= M)` |
| 219 | `181335e4` | `Row` | `a=6, M=24 (atoms 96, redundancy 4)` | `A=0.0896373, B=24, B/A=267.746; painless (support <= M)` |
| 220 | `aa72b8c2` | `Row` | `a=4, M=24 (atoms 144, redundancy 6)` | `A=2.94078, B=24.0007, B/A=8.16134; painless (support <= M)` |
| 221 | `634dd404` | `Row` | `a=4, M=12 (atoms 72, redundancy 3)` | `A=1.47039, B=12.0003, B/A=8.16134` |
| 222 | `183af028` | `Row` | `a=3, M=12 (atoms 96, redundancy 4)` | `A=6.70553, B=12.0448, B/A=1.79625` |
| 223 | `d2136d73` | `Row` | `a=6, M=8 (atoms 32, redundancy 1.33)` | `A=0.0298791, B=8, B/A=267.746` |
| 224 | `dc1c57e1` | `Row` | `a=4, M=8 (atoms 48, redundancy 2)` | `A=0.980246, B=8.00045, B/A=8.16168` |
| 225 | `eb6d5244` | `Row` | `a=8, M=8 (atoms 24, redundancy 1)` | `A=0.000112713, B=8, B/A=70976.7` |
| 226 | `99bccc9b` | `Row` | `a=2, M=6 (atoms 72, redundancy 3)` | `A=5.96742, B=6.75775, B/A=1.13244` |
| | | | **Window: Hann length 8 zero-padded** | |
| 227 | `3b34bf97` | `Row` | `a=8, M=24 (atoms 72, redundancy 3)` | `A=0, B=24, B/A=inf (not a frame); painless (support <= M)` |
| 228 | `181335e4` | `Row` | `a=6, M=24 (atoms 96, redundancy 4)` | `A=1.02944, B=24, B/A=23.3137; painless (support <= M)` |
| 229 | `aa72b8c2` | `Row` | `a=4, M=24 (atoms 144, redundancy 6)` | `A=12, B=24, B/A=2; painless (support <= M)` |
| 230 | `634dd404` | `Row` | `a=4, M=12 (atoms 72, redundancy 3)` | `A=6, B=12, B/A=2; painless (support <= M)` |
| 231 | `183af028` | `Row` | `a=3, M=12 (atoms 96, redundancy 4)` | `A=11.7426, B=12.5147, B/A=1.06575; painless (support <= M)` |
| 232 | `d2136d73` | `Row` | `a=6, M=8 (atoms 32, redundancy 1.33)` | `A=0.343146, B=8, B/A=23.3137; painless (support <= M)` |
| 233 | `dc1c57e1` | `Row` | `a=4, M=8 (atoms 48, redundancy 2)` | `A=4, B=8, B/A=2; painless (support <= M)` |
| 234 | `eb6d5244` | `Row` | `a=8, M=8 (atoms 24, redundancy 1)` | `A=0, B=8, B/A=inf (not a frame); painless (support <= M)` |
| 235 | `99bccc9b` | `Row` | `a=2, M=6 (atoms 72, redundancy 3)` | `A=8.74264, B=9.25736, B/A=1.05887` |
| | | | **Window: rectangular length 8** | |
| 236 | `3b34bf97` | `Row` | `a=8, M=24 (atoms 72, redundancy 3)` | `A=24, B=24, B/A=1; painless (support <= M)` |
| 237 | `181335e4` | `Row` | `a=6, M=24 (atoms 96, redundancy 4)` | `A=24, B=48, B/A=2; painless (support <= M)` |
| 238 | `aa72b8c2` | `Row` | `a=4, M=24 (atoms 144, redundancy 6)` | `A=48, B=48, B/A=1; painless (support <= M)` |
| 239 | `634dd404` | `Row` | `a=4, M=12 (atoms 72, redundancy 3)` | `A=24, B=24, B/A=1; painless (support <= M)` |
| 240 | `183af028` | `Row` | `a=3, M=12 (atoms 96, redundancy 4)` | `A=24, B=36, B/A=1.5; painless (support <= M)` |
| 241 | `d2136d73` | `Row` | `a=6, M=8 (atoms 32, redundancy 1.33)` | `A=8, B=16, B/A=2; painless (support <= M)` |
| 242 | `dc1c57e1` | `Row` | `a=4, M=8 (atoms 48, redundancy 2)` | `A=16, B=16, B/A=1; painless (support <= M)` |
| 243 | `eb6d5244` | `Row` | `a=8, M=8 (atoms 24, redundancy 1)` | `A=8, B=8, B/A=1; painless (support <= M)` |
| 244 | `99bccc9b` | `Row` | `a=2, M=6 (atoms 72, redundancy 3)` | `A=12, B=36, B/A=3` |


#### P05.C06 Critical sampling in the Zak domain, density theorems and Balian-Low  (leaves 245..252, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 245 | `1c9cafd6` | `Rule` | `Frame bounds at critical sampling` | `for the lattice K*Z_N x L*Z_N (K*L = N, time step K, K channels) the frame operator is unitarily equivalent in the Zak domain to multiplication by K*abs(Z g(n, k))**2, so A = K*min abs(Z g)**2 and B = K*max abs(Z g)**2 (verified for (K, L) = (3,4), (4,3), (2,6): A and B agree to 8 digits)` |
| 246 | `06e0c5be` | `Rule` | `Orthonormalisation at critical sampling (Lowdin)` | `the tight window with Z g_tight = Z g/(sqrt(K)*abs(Z g)) generates an orthonormal basis (verified: S = I for (3,4) and (4,3)); it is the S**(-1/2) window and the closest orthonormal Gabor basis window to g in l2` |
| 247 | `ecc6540e` | `Rule` | `Finite density theorem` | `if G(g, a, M) is a frame for C**N then (N/a)*M >= N, i.e. M >= a; if it is a Riesz basis then (N/a)*M = N (M = a)` |
| 248 | `89d6fcfd` | `Rule` | `Balian-Low theorem (L2(R), exact statement)` | `if g in L2(R) and G(g, a, b) = { e**(2*pi*i*m*b*x) g(x - n*a) } with a*b = 1 is an orthonormal basis (more generally a Riesz basis) of L2(R), then integral x**2*abs(g(x))**2 dx = infinity or integral xi**2*abs(ghat(xi))**2 dxi = infinity (g or its Fourier transform is badly localised); the theorem extends to exact Gabor frames (Battle, Daubechies-Janssen, Benedetto-Heil-Walnut)` |
| 249 | `ce9a1931` | `Rule` | `Mechanism of Balian-Low` | `a continuous quasi-periodic function Z g(t, w) with Z g(t + 1, w) = e**(2*pi*i*w)*Z g(t, w) and Z g(t, w + 1) = Z g(t, w) must vanish somewhere (nonzero winding), while a Riesz basis at ab = 1 requires Z g to have no zeros (Zak criterion above); a well-localised g gives a continuous Zak transform` |
| 250 | `123c0402` | `Rule` | `No Balian-Low obstruction on Z_N` | `the finite Zak transform has no continuity restriction, so critical Gabor ONB windows exist with any prescribed Zak phase and constant modulus 1/sqrt(K) (for instance a unimodular chirp phase in (n, k))` |
| 251 | `4842aa0d` | `Rule` | `Gaussian window frame theorem (L2(R))` | `the Gaussian g(x) = e**(-pi*x**2) generates a Gabor frame on the lattice a*Z x b*Z iff a*b < 1 (Lyubarskii 1992, Seip-Wallstoen 1992); the same holds for the hyperbolic secant (Janssen-Strohmer 2002); the continuous density bound a*b <= 1 holds for every window` |
| 252 | `76591462` | `Rule` | `Continuous density theorem` | `if G(g, a, b) is a frame for L2(R) then a*b <= 1, and a*b = 1 holds for a Riesz basis (Ron-Shen, Rieffel, Daubechies); for irregular sets the Beurling density D(Lambda) >= 1 is the analogue (Ramanathan-Steger)` |


#### P05.C07 Gabor expansions in l2(Z), multipliers and computation  (leaves 253..263, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 253 | `ace71597` | `Rule` | `Gabor system on l2(Z)` | `atoms e**(2*pi*i*l*n/M)*g[n - k*a], k in Z, l = 0..M-1 (time step a, M channels); a frame requires M >= a, and the painless formulas S = diag(M*sum_k abs(g[n - k*a])**2) and dual gamma = g/(M*sum_k abs(g[n - k*a])**2) are the same as on Z_N when supp g has at most M samples` |
| 254 | `44eeb213` | `Rule` | `Finite-length versus periodic Gabor analysis` | `a finite sequence of length N analysed with a window of length L on the periodic extension equals the Z_N system; without periodic extension the first and last frames need the boundary treatment (zero padding gives non-tight edge frames)` |
| 255 | `630d1d2e` | `Rule` | `Gabor multiplier: G_m f` | `sum_(k, l) m[k, l]*<f, g_(k, l)>*gamma_(k, l) = D_gamma diag(m) C_g f (time-varying filtering with symbol m: the STFT-mask-ISTFT pipeline); for gamma = g it is Hermitian iff m is real, and for real m between m_min >= 0 and m_max the operator satisfies m_min*S <= G_m <= m_max*S (Loewner order)` |
| 256 | `a2919b1f` | `Rule` | `Gabor multiplier norm bound` | `norm(G_m) <= norm(m)_infinity * sqrt(B_g*B_gamma) with B_g, B_gamma the upper frame bounds of the analysis and synthesis windows (Feichtinger-Nowak, finite-dimensional case immediate from norm(C_g) = sqrt(B_g))` |
| 257 | `a7b0576b` | `Rule` | `Identity symbol` | `m = 1 gives G_1 = D_gamma C_g = I for a dual pair (gamma, g) and S for gamma = g` |
| 258 | `0fa321a7` | `Rule` | `Ideal binary mask` | `m in {0, 1} projects onto the selected time-frequency region; the result G_m f is not an exact projection (G_m**2 != G_m in general) because the atoms overlap, the localisation operator of Daubechies` |
| 259 | `dc3c5527` | `Rule` | `Time-frequency localisation operator` | `for a region Omega, P_Omega f = sum_(lambda in Omega) <f, pi(lambda) g>*pi(lambda) g/(N*norm(g)**2) on the full lattice (a = 1, M = N), Hermitian with eigenvalues in [0, 1] and trace equal to the (weighted) area of Omega divided by N` |
| 260 | `0808d746` | `Rule` | `Computation of the dual window on Z_N` | `solving S gamma = g costs O(N**3) naively; at critical sampling it costs O(N log N) in the Zak domain (N pointwise values 1/(K*conj(Z g)) plus FFTs of length L); in the painless case it costs O(N) after one pass over the window` |
| 261 | `6fdde9b2` | `Rule` | `Cost of Gabor analysis` | `with frames folded to M samples, analysis costs (N/a)*(L + M*log2 M) operations for window length L (polyphase/WOLA, verified identity above) versus (N/a)*N*log2 N without folding` |
| 262 | `056c9e80` | `Rule` | `Gabor frame operator by FFT` | `the Walnut representation S f = sum_l G_l.*(shift_(l*M) f) costs O(N*(N/M)) for the l-sum, cheaper than forming S (O(N**2) entries) when N/M is small` |
| 263 | `458fb066` | `Rule` | `Sampled Gaussian Gabor frame` | `the wrapped Gaussian of width s on Z_24 has condition number 27.9 (a=8, M=24), 4.80 (a=6, M=24), 1.41 (a=4, M=24) and 1.039 (a=3, M=12) while the redundancy grows 3, 4, 6, 4 (table above): redundancy and window width jointly set A and B` |


### Part P06 — DISCRETE WIGNER-VILLE, AMBIGUITY FUNCTION AND COHEN CLASS  (leaves 264..313)


#### P06.C01 Definitions of the discrete Wigner-Ville distribution  (leaves 264..272, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 264 | `cad69db7` | `Rule` | `Discrete-time WVD (Claasen-Mecklenbraeker): W_x(n, w)` | `2*sum_(m=-inf..inf) x[n + m]*conj(x[n - m])*e**(-2*i*w*m), w in R with period pi in w (the factor 2 makes the time marginal exact below)` |
| 265 | `5b171776` | `Rule` | `Periodicity of the discrete-time WVD` | `W_x(n, w + pi) = W_x(n, w) because the lag kernel is e**(-2*i*w*m) with integer m; the frequency axis is therefore folded onto a period of pi, i.e. frequencies w and w + pi are indistinguishable` |
| 266 | `78485adc` | `Rule` | `Analytic-signal requirement` | `the DT-WVD of a real signal contains both +w0 and -w0 components, and -w0 aliases to pi - w0 (measured for cos(0.4*pi*n): equal peaks of height 62 at 0.4*pi and 0.6*pi); the standard remedy is to use the analytic signal (negative frequencies removed) or to oversample so that the spectrum lies in (-pi/2, pi/2)` |
| 267 | `ee0d7613` | `Rule` | `Time marginal of the DT-WVD` | `(1/(2*pi))*integral(-pi/2..pi/2) W_x(n, w) dw = abs(x[n])**2 (exact, from integral(-pi/2..pi/2) e**(-2*i*w*m) dw = pi*delta_m)` |
| 268 | `869a8105` | `Rule` | `Frequency marginal of the DT-WVD and aliasing` | `sum_n W_x(n, w) = abs(X(w))**2 + abs(X(w + pi))**2 with X the DTFT of x (from sum_n x[n+m]*conj(x[n-m]) = r_x[2*m] and the even-lag subsampling of the autocorrelation); for an analytic signal supported on (0, pi) the second term vanishes and the marginal is exact` |
| 269 | `4d865e44` | `Rule` | `Computing the DT-WVD with an L-point FFT` | `W_x(n, pi*k/L) = 2*sum_(m=-M..M) x[n + m]*conj(x[n - m])*e**(-2*pi*i*k*m/L) for k = 0..L-1 with lag half-length M <= (L - 1)/2, i.e. samples of the DT-WVD at w = pi*k/L (period pi covered by L bins)` |
| 270 | `ab043683` | `Rule` | `WVD on Z_N, N odd: W_x(n, k)` | `sum_(m in Z_N) x[n + m]*conj(x[n - m])*e**(-2*pi*i*2*k*m/N), n, k in Z_N; since 2 is invertible mod N the lag map m -> 2*m is a bijection, so all marginals are exact (see below)` |
| 271 | `636ca08f` | `Rule` | `Even N on Z_N` | `for N even the same formula has W(n, k) = W(n, k + N/2), the marginals become sum_k W(n, k) = N*(abs(x[n])**2 + abs(x[n + N/2])**2) and sum_n W(n, k) = abs(X[k])**2 + abs(X[k + N/2])**2 (verified for N = 8), i.e. aliasing of the half-sample lag; a standard cure is to use odd N (zero-pad by one sample) or the analytic signal` |
| 272 | `2b8444c7` | `Rule` | `Cross-WVD: W_(x, y)(n, k)` | `sum_m x[n + m]*conj(y[n - m])*e**(-2*pi*i*2*k*m/N); W_(x + y) = W_x + W_y + 2*Re(W_(x, y)) (the cross-term identity) and W_(y, x)(n, k) = conj(W_(x, y)(n, k))` |


#### P06.C02 Properties of the WVD on Z_N (N odd; all verified numerically unless marked)  (leaves 273..287, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 273 | `7c74d964` | `Rule` | `WVD reality` | `W_x(n, k) is real for every x` |
| 274 | `a322e2ae` | `Rule` | `WVD time marginal` | `sum_k W_x(n, k) = N*abs(x[n])**2` |
| 275 | `d79bbfb1` | `Rule` | `WVD frequency marginal` | `sum_n W_x(n, k) = abs(X[k])**2 with X the unnormalised DFT` |
| 276 | `a0912d10` | `Rule` | `WVD energy` | `sum_(n, k) W_x(n, k) = N*norm(x)**2 = norm(X)**2` |
| 277 | `439b50ed` | `Rule` | `WVD shift covariance` | `W_(T_r x)(n, k) = W_x(n - r, k) and W_(M_s x)(n, k) = W_x(n, k - s) (the WVD is exactly covariant under time and frequency shifts)` |
| 278 | `4ea4a592` | `Rule` | `Moyal formula for the WVD` | `sum_(n, k) W_x(n, k)*conj(W_y(n, k)) = N*abs(<x, y>)**2 (verified for N = 9: ratio equals N exactly), in particular sum abs(W_x)**2 = N*norm(x)**4` |
| 279 | `ad156a19` | `Rule` | `WVD of an impulse` | `W_(delta_n0)(n, k) = 1 if n = n0 else 0 (the WVD of an impulse is flat in frequency on the line n = n0)` |
| 280 | `7a8b85cf` | `Rule` | `WVD of a complex exponential` | `x[n] = e**(2*pi*i*p*n/N) gives W_x(n, k) = N*delta_(k, p) (a horizontal line at frequency p)` |
| 281 | `fc4d172d` | `Rule` | `WVD of a discrete chirp` | `x[n] = e**(2*pi*i*c*n**2/N) (N odd) gives W_x(n, k) = N*delta_(k, 2*c*n mod N) (a perfectly concentrated line k = 2*c*n, verified for N = 9, c = 2), the discrete statement that the WVD is exactly concentrated for linear-frequency signals` |
| 282 | `16611c08` | `Rule` | `WVD of the sum of two complex exponentials` | `x = e**(2*pi*i*p1*n/N) + e**(2*pi*i*p2*n/N) on Z_N, N odd, gives W_x(n, k) = N*(delta_(k, p1) + delta_(k, p2)) + 2*N*cos(2*pi*(p1 - p2)*n/N)*delta_(2*k, p1 + p2 mod N) (exact: the cross term is N*e**(2*pi*i*(p1 - p2)*n/N)*delta_(2*k, p1 + p2) plus its conjugate; verified at N = 9, p1 = 1, p2 = 5, n = 2 where the midpoint bin 3 carries 18*cos(16*pi/9) = 13.789)` |
| 283 | `19886036` | `Rule` | `Cross-term rule` | `for K signal components the WVD has K*(K - 1)/2 cross terms, each located at the midpoint (in time-frequency) of its two auto-terms with amplitude up to twice the geometric mean of the auto-term amplitudes and oscillating at a rate proportional to the distance between them` |
| 284 | `c4a3583e` | `Rule` | `Inner-interference` | `even a single component with a nonlinear instantaneous frequency has cross terms between its own parts (inner interference); only the linear-FM Gaussian family is free of it (continuous theorem)` |
| 285 | `1ca4199c` | `Rule` | `WVD positivity` | `by Wigner's theorem no bilinear time-frequency distribution is nonnegative and satisfies both marginals; by Hudson's theorem the continuous WVD is nonnegative iff x is a generalised Gaussian (chirped Gaussian exp(-a*t**2 + b*t + c) with Re(a) > 0)` |
| 286 | `6541d858` | `Rule` | `WVD and linear frequency modulation` | `for a linear-FM sequence the WVD is exactly concentrated on the instantaneous-frequency line (chirp entry above), and for an analytic signal with slowly varying phase the first conditional frequency moment approximates the instantaneous frequency` |
| 287 | `5b079f06` | `Rule` | `WVD costs` | `forming W on Z_N needs N FFTs of length N, i.e. O(N**2*log N) operations and N**2 storage; real signals use the Hermitian symmetry in lag to halve the work` |


#### P06.C03 Pseudo, smoothed pseudo and Cohen-class distributions on Z_N  (leaves 288..301, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 288 | `c51b9711` | `Rule` | `Pseudo-WVD (lag window h with h[m] = h[-m], h[0] = 1 typically): PW_x(n, k)` | `sum_m h[m]*x[n + m]*conj(x[n - m])*e**(-2*pi*i*2*k*m/N); it equals (1/N)*sum_(k') W_x(n, k')*H(k - k') (circular frequency smoothing of the WVD by H(j) = sum_m h[m]*e**(-2*pi*i*2*j*m/N), verified), reducing cross terms between components separated in frequency` |
| 289 | `1c6db9f3` | `Rule` | `Pseudo-WVD time marginal` | `sum_k PW_x(n, k) = N*h[0]*abs(x[n])**2 (verified), while the frequency marginal is lost` |
| 290 | `8d87663c` | `Rule` | `Smoothed pseudo-WVD (SPWVD): SPW_x(n, k)` | `sum_p g[p]*PW_x(n - p, k) with a time window g and a lag window h chosen separately: independent control of time and frequency smoothing, the usual practical Cohen-class member with reduced cross terms and the loss of the marginals and of unitarity` |
| 291 | `b3e84e06` | `Rule` | `Cohen class on Z_N (N odd): C_x(n, k)` | `sum_(n', k') W_x(n', k')*Pi(n - n', k - k') for an arbitrary kernel Pi (2D circular convolution of the WVD); every such distribution is covariant under time and frequency shifts, and conversely every quadratic shift-covariant distribution has this form` |
| 292 | `81279c2c` | `Rule` | `Spectrogram as Cohen-class member` | `Pi = (1/N)*W_g (the Wigner distribution of the window) gives abs(V_g x)**2 (verified exactly for N = 9), a positive distribution that preserves neither marginal` |
| 293 | `f02a9b12` | `Rule` | `Ambiguity-domain form of the Cohen class` | `C_x = (2D symplectic Fourier transform) of Phi(theta, m)*A_x(theta, m) with Phi the ambiguity-domain kernel and A_x the ambiguity function, so Cohen-class members are WVD-type distributions filtered in the ambiguity plane (low-pass in (theta, m) suppresses the cross terms, which lie away from the origin)` |
| 294 | `72d1d5e2` | `Rule` | `Kernel conditions (continuous Cohen class, discrete analogues with the same form)` | `time marginal iff Phi(theta, 0) = 1 for all theta; frequency marginal iff Phi(0, m) = 1 for all m; realness iff Phi(theta, m) = conj(Phi(-theta, -m)); instantaneous-frequency property iff Phi(theta, 0) = 1 and the derivative of Phi in m at m = 0 vanishes; finite time support iff the time-lag kernel phi(t, m) = 0 for abs(t) > abs(m)/2; unitarity (Moyal) iff abs(Phi) = 1` |
| 295 | `f0e5b4ec` | `Rule` | `Rihaczek distribution on Z_N` | `R_x(n, k) = x[n]*conj(X[k])*e**(-2*pi*i*n*k/N) (verified marginals sum_k R = N*abs(x[n])**2 and sum_n R = abs(X[k])**2), complex valued, kernel Phi = e**(i*theta*tau/2)` |
| 296 | `7f4df5e5` | `Rule` | `Margenau-Hill distribution` | `MH_x(n, k) = Re(R_x(n, k)) (verified: both marginals exact), real-valued, kernel Phi = cos(theta*tau/2), not positive` |
| 297 | `f6667f85` | `Rule` | `Choi-Williams distribution` | `Cohen kernel Phi(theta, tau) = exp(-theta**2*tau**2/sigma), sigma > 0 (large sigma approaches the WVD); satisfies both marginals (Phi(theta, 0) = Phi(0, tau) = 1), real, not positive; suppresses cross terms that differ in both time and frequency but not those with equal time or frequency offsets` |
| 298 | `69d4940a` | `Rule` | `Choi-Williams time-lag kernel` | `phi(t, tau) = sqrt(sigma/(4*pi*tau**2))*exp(-sigma*t**2/(4*tau**2)) is the inverse Fourier transform in theta of exp(-theta**2*tau**2/sigma) (a Gaussian of variance 2*tau**2/sigma in t); the discrete distribution samples this kernel in (t, tau) and renormalises each lag so that the weights sum to 1 (needed for the time marginal)` |
| 299 | `9b6044cb` | `Rule` | `Born-Jordan (Cohen-Posch) distribution` | `Cohen kernel Phi(theta, tau) = sin(theta*tau/2)/(theta*tau/2), satisfies both marginals, preserves finite time and frequency support, suppresses cross terms along the axes` |
| 300 | `870a9612` | `Rule` | `Zhao-Atlas-Marks (cone-kernel) distribution` | `time-lag kernel phi(t, tau) = g(tau) for abs(t) <= abs(tau)/2 and 0 otherwise (a cone), preserving time support and reducing interference with a one-parameter window g` |
| 301 | `c622c408` | `Rule` | `Reduced-interference distributions (Jeong-Williams): kernels Phi(theta, tau) with Phi(0, tau) = Phi(theta, 0) = 1, cross-shaped smoothing and Phi(theta, tau)` | `0 away from the axes; Choi-Williams, Born-Jordan, ZAM, B and Butterworth distributions are members` |


#### P06.C04 Discrete ambiguity function and its relations  (leaves 302..313, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 302 | `14dc2f17` | `Rule` | `Ambiguity function on Z_N: A_x(m, nu)` | `sum_n x[n + m]*conj(x[n])*e**(-2*pi*i*nu*n/N), m (lag), nu (Doppler/frequency shift) in Z_N; the auto-ambiguity or narrowband ambiguity function (the time-frequency autocorrelation of x)` |
| 303 | `a37205f3` | `Rule` | `Value at the origin and bound` | `A_x(0, 0) = norm(x)**2 and abs(A_x(m, nu)) <= A_x(0, 0) for all (m, nu) (verified; Cauchy-Schwarz), the maximum modulus is at the origin` |
| 304 | `36995a32` | `Rule` | `Marginals of the ambiguity function` | `A_x(m, 0) = r_x[m] (the circular autocorrelation) and A_x(0, nu) = sum_n abs(x[n])**2*e**(-2*pi*i*nu*n/N) (the DFT of the energy sequence)` |
| 305 | `fc7f2f15` | `Rule` | `Symmetry of the ambiguity function: A_x(m, nu) = e**(2*pi*i*m*nu/N)*conj(A_x(-m, -nu)) (from the substitution n` | `n + m, verified algebraically)` |
| 306 | `70893800` | `Rule` | `Moyal formula for the ambiguity function` | `sum_(m, nu) abs(A_x(m, nu))**2 = N*norm(x)**4 (verified: ratio sum abs(A)**2/norm(x)**4 = N = 9), the ambiguity plane is a "volume-conserving" representation: cannot be concentrated near the origin faster than this` |
| 307 | `4fbffd3c` | `Rule` | `Ambiguity function and WVD (N odd)` | `W_x(n, k) = sum_m e**(-2*pi*i*k*m/N) * (1/N)*sum_nu A_x(m, nu)*e**(2*pi*i*nu*(n - m*inv2)/N) with inv2 = 2**(-1) mod N (verified exactly for N = 9), i.e. the WVD is the symplectic 2D Fourier transform of the ambiguity function and the two are Fourier pairs on Z_N x Z_N` |
| 308 | `04630b23` | `Rule` | `Ambiguity function of an exponential` | `x[n] = e**(2*pi*i*p*n/N) gives A_x(m, nu) = N*e**(2*pi*i*p*m/N)*delta_(nu, 0) (a line along the lag axis at zero Doppler)` |
| 309 | `e17f2223` | `Rule` | `Ambiguity function of a discrete chirp` | `x[n] = e**(2*pi*i*c*n**2/N) gives abs(A_x(m, nu)) = N*delta_(nu, 2*c*m) (a line through the origin of slope 2*c: an oblique line passing through the origin, in contrast to the WVD which sits on the instantaneous-frequency line)` |
| 310 | `dbbfdadd` | `Rule` | `Cross terms in the ambiguity plane` | `auto-terms of all components lie at the origin while cross terms lie at the displacement vectors between the components (the dual of the WVD picture), so a low-pass kernel Phi centred at the origin of the ambiguity plane keeps the auto-terms and attenuates the cross terms` |
| 311 | `84705e06` | `Rule` | `Spectrogram kernel in the ambiguity plane` | `Phi(theta, m) = A_g(-theta, -m) (the window's ambiguity function), which is a low-pass kernel with the shape of the window's cross-ambiguity; this explains why the spectrogram has no cross terms between distant components and low resolution` |
| 312 | `1ac4d997` | `Rule` | `Narrowband and wideband ambiguity` | `A_x above is the narrowband (Doppler-shift) ambiguity; the wideband (scale) ambiguity replaces the frequency shift by dilation and is the wavelet-type analogue (pointer to the wavelet catalog T08)` |
| 313 | `93108f8b` | `Rule` | `Zadoff-Chu ambiguity` | `for a Zadoff-Chu sequence of odd prime length N the periodic ambiguity is a line through the origin with sidelobe level exactly 0 in the zero-Doppler cut (see the CAZAC entries in the chirp-sequence chapter)` |


### Part P07 — DISCRETE FRACTIONAL FOURIER TRANSFORM  (leaves 314..357)


#### P07.C01 Continuous fractional Fourier transform (reference definitions)  (leaves 314..316, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 314 | `fa4e8f2f` | `Rule` | `Continuous FRFT kernel (Namias, Almeida): F_alpha f(u)` | `sqrt(1 - i*cot(alpha)) * integral exp(i*pi*(cot(alpha)*u**2 - 2*csc(alpha)*u*u' + cot(alpha)*u'**2)) f(u') du' for alpha not a multiple of pi, with F_0 = I and F_(pi) f(u) = f(-u); order a = 2*alpha/pi and F_(pi/2) is the Fourier transform` |
| 315 | `56c582c5` | `Rule` | `Continuous FRFT properties` | `unitary, F_alpha*F_beta = F_(alpha + beta) (index additivity), F_(2*pi) = I, eigenfunctions the Hermite-Gauss functions h_n with eigenvalues e**(-i*n*alpha), rotation of the Wigner distribution W_(F_alpha f)(u, v) = W_f(u*cos(alpha) - v*sin(alpha), u*sin(alpha) + v*cos(alpha))` |
| 316 | `188cd82f` | `Rule` | `Kernel factorisation into chirps` | `F_alpha f(u) = A_alpha*e**(-i*pi*tan(alpha/2)*u**2) * integral e**(i*pi*csc(alpha)*(u - u')**2) * e**(-i*pi*tan(alpha/2)*u'**2) f(u') du' with A_alpha = sqrt(1 - i*cot(alpha)), because csc(alpha) - tan(alpha/2) = cot(alpha) (verified algebraically): chirp multiplication, chirp convolution, chirp multiplication` |


#### P07.C02 Requirements for a discrete FRFT and the multiplicity of definitions  (leaves 317..319, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 317 | `849156af` | `Rule` | `Desiderata` | `(a) unitary, (b) index additive F^a*F^b = F^(a + b), (c) F^1 equals the DFT, (d) F^0 = I and F^2 = reversal, (e) approximates samples of the continuous FRFT, (f) O(N*log N) algorithm; no known definition satisfies all six, and the definitions below trade (e) and (f) against (a)-(d)` |
| 318 | `14c98841` | `Rule` | `Multiplicity (Cariolaro-Erseghe-Kraniauskas-Laurenti 1998)` | `since the DFT matrix has only four distinct eigenvalues, F^a = sum_k exp(-i*pi*a*p_k/2)*v_k*v_k^H admits infinitely many choices of eigenvectors within each eigenspace and of the branch p_k + 4*m_k of each eigenvalue; all agree at integer a, and only a Hermite-like choice approximates the continuous FRFT` |
| 319 | `3fdf7944` | `Rule` | `Fractional power of the DFT matrix` | `F^a = V*diag(exp(-i*pi*a*p_k/2))*V^H with V an orthonormal eigenbasis of the unitary DFT matrix (see T01) and p_k the order labels, eigenvalue of order p being exp(-i*pi*p/2)` |


#### P07.C03 Eigenvector-based definitions (Pei-Yeh, Candan-Kutay-Ozaktas, Pei-Ding)  (leaves 320..329, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 320 | `df19d4e7` | `Rule` | `Commuting matrix S (Dickinson-Steiglitz, Grunbaum, Candan)` | `S = circulant second difference with diagonal -4 + 2*cos(2*pi*n/N) and cyclic off-diagonal entries 1 (S[n, n] = 2*cos(2*pi*n/N) - 4, S[n, n+-1] = 1 mod N); S is real symmetric and commutes with the unitary DFT matrix (verified for N = 8, 9) and with the reversal P` |
| 321 | `62b222b0` | `Rule` | `Why S works` | `S is the discrete analogue of D**2 + u**2 - 1 (the Hermite oscillator) since the second difference approximates D**2 and its DFT conjugate (diagonal 2*cos - 2) approximates the multiplication by u**2; commuting with F and having simple spectrum on each parity subspace, its eigenvectors are exactly DFT eigenvectors` |
| 322 | `0db29167` | `Rule` | `Parity decomposition` | `S commutes with the reversal, so it is diagonalised separately on the even subspace (dimension floor(N/2) + 1) and the odd subspace (dimension ceil(N/2) - 1): N = 8: 5 and 3; N = 9: 5 and 4 (verified)` |
| 323 | `5dfea78c` | `Rule` | `Eigenvalue ordering and orders` | `sort each parity block by descending eigenvalue of S; for N even the even vectors get orders 0, 2, 4, ..., N and the odd vectors orders 1, 3, ..., N - 3 (order N - 1 is skipped), for N odd the orders are 0, 1, ..., N - 1 (verified: with these orders the DFRFT has F^1 equal to the DFT, F^2 equal to the reversal and the labels of the eigenvectors agree with order mod 4)` |
| 324 | `529ae840` | `Rule` | `Candan-Kutay-Ozaktas DFRFT: F^a` | `sum_k exp(-i*pi*a*o_k/2)*v_k*v_k^T with v_k the real orthonormal eigenvectors of S and o_k the orders above (verified: unitary, F^a*F^b = F^(a + b), F^4 = I, F^1 = DFT, F^2 = reversal, symmetric matrix F^a = (F^a)^T, F^(-a) = conj(F^a))` |
| 325 | `030173ca` | `Rule` | `Hermite-like character of the eigenvectors` | `the lowest eigenvector of S has overlap 0.99946 (N = 8) and 0.99966 (N = 9) with the periodised sampled Gaussian exp(-pi*n**2/N) (verified); for odd N the eigenvector of order k has exactly k cyclic sign changes (verified N = 9 and 17, all orders), for even N the even-order vectors have k cyclic sign changes (verified N = 8 and 16) while the odd-order vectors vanish at n = 0 and n = N/2 and show k - 1 strict sign changes` |
| 326 | `6993f1f8` | `Rule` | `Pei-Yeh DFRFT (stated from the literature)` | `the eigenvectors of the commuting matrix are made orthonormal by projection onto the four eigenspaces of F, with projectors Pi_p = (1/4)*sum_(k=0..3) exp(i*pi*p*k/2)*F**k, followed by Gram-Schmidt or the orthogonal Procrustes (SVD) algorithm; the projectors are exact: Pi_p is the orthogonal projector onto the eigenspace with eigenvalue exp(-i*pi*p/2)` |
| 327 | `1e097c55` | `Rule` | `Pei-Ding discrete affine Fourier transforms (stated from memory of the literature)` | `closed-form discrete affine Fourier transforms with four parameters (the DLCT family covering the DFRFT, chirp multiplication and scaling) obtained by sampling the continuous kernel, unitary under conditions on the sampling interval and parameters; in this catalog the exact finite version is the Weil representation on Z_N (see the finite LCT chapter)` |
| 328 | `afd7446b` | `Rule` | `Grunbaum tridiagonal matrix` | `the periodic Jacobi matrix with diagonal 2*cos(2*pi*n/N) and off-diagonals 1 commutes with the DFT (Grunbaum 1982); it is the discrete oscillator whose eigenvectors have the discrete Hermite property of increasing sign changes` |
| 329 | `d5703403` | `Rule` | `Order mismatch` | `the continuous Hermite-Gauss function h_n is sampled well only for n < N/2; the discrete eigenvectors of orders beyond N/2 have no continuous counterpart, which is why the discrete FRFT cannot match the continuous FRFT for all components` |


#### P07.C04 Weighted (Santhanam-McClellan) and other definitions  (leaves 330..338, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 330 | `357de72c` | `Rule` | `Weighted DFRFT: W^a` | `c_0(a)*I + c_1(a)*F + c_2(a)*F**2 + c_3(a)*F**3 with c_k(a) = (1/4)*sum_(p=0..3) e**(i*pi*p*(k - a)/2) = (1/4)*(1 - e**(-2*pi*i*a))/(1 - e**(i*pi*(k - a)/2)); it is the fractional power of F defined on the four eigenspaces with the principal labels, unitary and index additive (verified) but its kernel does not approximate the continuous FRFT (the eigenvalue structure uses only labels p mod 4)` |
| 331 | `396db247` | `Rule` | `Weighted DFRFT coefficients at integer order` | `c_k(a) = delta_(k, a mod 4), so W^0 = I, W^1 = F, W^2 = P, W^3 = F**(-1) (verified: c(1) = (0, 1, 0, 0)); sum_k abs(c_k(a))**2 = 1 (verified)` |
| 332 | `60479ef7` | `Rule` | `Weighted DFRFT cost` | `one FFT plus 3 vector combinations (P x is an index reversal): W^a x = c_0 x + c_1 F x + c_2 P x + c_3 F**(-1) x, O(N*log N) for any a` |
| 333 | `9a1b039c` | `Rule` | `Sampling-based DFRFT (Ozaktas-Arikan-Kutay-Bozdagi 1996)` | `samples of the continuous FRFT computed with the chirp-multiply, chirp-convolve, chirp-multiply decomposition after interpolating the signal by a factor 2 (so the chirp is not aliased): the orders are reduced to 0.5 <= abs(a) <= 1.5 using F^1 and F^2 (a <-> a - 1, a - 2), the transform of interpolated samples costs O(N*log N)` |
| 334 | `91700b09` | `Rule` | `Time-bandwidth normalisation of the sampling DFRFT` | `signals are scaled so that both the time and the frequency support lie in an interval of length sqrt(N) (spacing 1/sqrt(N) samples), the time-bandwidth product being N` |
| 335 | `3b7abc8f` | `Rule` | `Naive kernel sampling fails` | `sampling the continuous kernel on N points with spacing 1/sqrt(N) gives a matrix that is exactly unitary at alpha = pi/2 (all entries of modulus 1/sqrt(N)) but not at other angles (max entry of K*K^H - I is 1.0 at alpha = pi/4 and 2.38 at alpha = 0.3 for N = 16, verified) and not index additive (deviation 0.96): chirp aliasing is the reason for the interpolation by 2 in the Ozaktas algorithm` |
| 336 | `ca8211f1` | `Rule` | `Properties of the sampling DFRFT` | `approximately unitary and additive up to the discretisation error (not exact); index additivity and unitarity are exact only in the eigenvector-based and weighted definitions` |
| 337 | `ae0ae0a2` | `Rule` | `Zalevsky and Mendlovic DFRFT; direct definitions` | `other proposals use a discrete Mehler/Hermite kernel directly and give unitary but not index additive transforms; a unitary matrix F^a with F^1 = DFT is not unique` |
| 338 | `ca968f50` | `Rule` | `Quantum-algorithm DFRFT` | `Somma (2016) gives a quantum circuit for a version of the discrete FRFT of size N in polylogarithmic time (stated from the cited reference, not re-derived)` |


#### P07.C05 Properties of the eigenvector-based DFRFT (verified on N = 8 and 9 unless marked)  (leaves 339..349, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 339 | `97738d6d` | `Rule` | `Fractional power law` | `F^a*F^b = F^(a + b), F^0 = I, F^1 = DFT (unitary), F^2 = P (reversal), F^3 = DFT**(-1) = conj(DFT), F^4 = I` |
| 340 | `451b182b` | `Rule` | `Unitarity and symmetry` | `(F^a)^H = F^(-a) and F^a is a complex symmetric matrix ((F^a)^T = F^a) because the eigenvectors are real` |
| 341 | `14ca42f0` | `Rule` | `Conjugation relation` | `conj(F^a x) = F^(-a) conj(x) (verified), so real signals transform to conjugates at opposite orders` |
| 342 | `42ccd30a` | `Rule` | `Parity preservation` | `F^a maps even sequences to even sequences and odd sequences to odd sequences (verified for an even test vector)` |
| 343 | `5886847a` | `Rule` | `Half-order square root` | `F^(1/2)*F^(1/2) = DFT (verified), the DFT has a (non-unique) fractional square root F^(1/2)` |
| 344 | `26f8e74e` | `Rule` | `Trace` | `tr(F^a) = sum_k e**(-i*pi*a*o_k/2) (the orders o_k), tr(F^1) = 1 - i for N = 8 (verified, the Gauss-sum value of the DFT matrix) and tr(F^2) = number of fixed points of the reversal` |
| 345 | `7111d901` | `Rule` | `Norm preservation` | `norm(F^a x) = norm(x) (Parseval for the DFRFT)` |
| 346 | `530771ba` | `Rule` | `Periodicity in the order` | `F^(a + 4) = F^a when all orders are integers (which holds for the definitions above)` |
| 347 | `a4cebcd1` | `Rule` | `Rotation of the discrete WVD` | `for the eigenvector-based DFRFT the discrete Wigner distribution of F^a x is approximately the rotation by angle a*pi/2 of the Wigner distribution of x; the exactness holds only at integer orders (identity, DFT, reversal, inverse DFT) on the lattice` |
| 348 | `0393dc6b` | `Rule` | `Chirp-like signals under the DFRFT` | `a signal that is a linear chirp is mapped to an impulse-like sequence at the order a matching its chirp rate (as for the continuous FRFT with the Hermite-Gauss analogue); the DFRFT order is then used as a chirp-rate estimator by scanning a and picking the maximum magnitude peak` |
| 349 | `8c2cd51d` | `Rule` | `Computation of the eigenvector-based DFRFT` | `forming F^a from the eigenvector matrix V costs O(N**2) per vector (V^T x, scale, V c), with V computed once in O(N**3); for a single order a the cost is two matrix-vector products 2*N**2 and no FFT algorithm of O(N*log N) is known for it (the open problem of the exact fast DFRFT)` |


#### P07.C06 Eigenvalue tables of the commuting matrix S (diagonal -4 + 2*cos(2*pi*n/N), computed with a Jacobi eigensolver)  (leaves 350..357, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Eigenvalues of S on the even and odd parity blocks, descending, with the DFRFT orders** | |
| 350 | `df57b039` | `Row` | `N = 8, even block (orders 0, 2, 4, 6, 8)` | `-0.7093, -2.9176, -4.0, -5.0824, -7.2907` |
| 351 | `94a617e3` | `Row` | `N = 8, odd block (orders 1, 3, 5)` | `-2.0, -4.0, -6.0` |
| 352 | `55391bac` | `Row` | `N = 9, even block (orders 0, 2, 4, 6, 8)` | `-0.6384, -2.7136, -3.8123, -4.6337, -6.202` |
| 353 | `166d120b` | `Row` | `N = 9, odd block (orders 1, 3, 5, 7)` | `-1.8067, -3.6085, -5.2237, -7.3611` |
| 354 | `e8972c7f` | `Row` | `N = 10, even block (orders 0, 2, 4, 6, 8, 10)` | `-0.5799, -2.5223, -3.6541, -4.3459, -5.4777, -7.4201` |
| 355 | `3a715dc5` | `Row` | `N = 10, odd block (orders 1, 3, 5, 7)` | `-1.6492, -3.3117, -4.6883, -6.3508` |
| 356 | `bcf1af20` | `Row` | `N = 12, even block (orders 0, 2, 4, 6, 8, 10, 12)` | `-0.49, -2.1923, -3.3584, -4.0, -4.6416, -5.8077, -7.51` |
| 357 | `2ee7110a` | `Row` | `N = 12, odd block (orders 1, 3, 5, 7, 9)` | `-1.4054, -2.874, -4.0, -5.126, -6.5946` |


### Part P08 — CHIRP-Z TRANSFORM, CHIRPLETS AND CHIRP SEQUENCES  (leaves 358..387)


#### P08.C01 Chirp-z transform (CZT)  (leaves 358..372, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 358 | `b6c8abac` | `Rule` | `CZT definition (Rabiner-Schafer-Rader 1969): X_k` | `sum_(n=0..N-1) x[n]*z_k**(-n) with z_k = A*W**(-k), k = 0..M-1, A = A0*e**(i*theta0), W = W0*e**(-i*phi0), i.e. X_k = sum_n x[n]*A**(-n)*W**(k*n); the points z_k lie on a logarithmic spiral (a circular arc if W0 = 1 and a ray if phi0 = 0)` |
| 359 | `6f902798` | `Rule` | `CZT special cases` | `A = 1, W = e**(-2*pi*i/N), M = N gives the DFT (verified); W0 = 1 samples the z-transform on a circular arc starting at angle theta0 with angular step phi0 (a zoomed DTFT); arbitrary radii give the z-transform away from the unit circle` |
| 360 | `d11f1f04` | `Rule` | `Zoom DFT by CZT` | `A = e**(2*pi*i*f1/fs), W = e**(-2*pi*i*(f2 - f1)/(M*fs)) evaluates the DTFT at the M frequencies f1 + k*(f2 - f1)/M, k = 0..M-1 (the end point f2 excluded), with the same underlying resolution fs/N (no resolution gain, only denser sampling of the DTFT)` |
| 361 | `25ef4e34` | `Rule` | `Bluestein identity` | `k*n = (k**2 + n**2 - (k - n)**2)/2 for integers, hence X_k = W**(k**2/2) * sum_n (x[n]*A**(-n)*W**(n**2/2)) * W**(-(k - n)**2/2) (verified numerically to 1e-9 with complex A and W, abs(W) != 1)` |
| 362 | `7cba9ef5` | `Rule` | `CZT as chirp-Toeplitz-chirp factorisation` | `the M x N matrix C[k, n] = A**(-n)*W**(k*n) equals diag(W**(k**2/2)) * T * diag(A**(-n)*W**(n**2/2)) with the Toeplitz matrix T[k, n] = W**(-(k - n)**2/2), so the CZT is one Toeplitz matrix-vector product (convolution) between two chirp multiplications` |
| 363 | `7a36282b` | `Rule` | `CZT algorithm and cost` | `the convolution of the sequence a[n] = x[n]*A**(-n)*W**(n**2/2) (length N) with the chirp h[m] = W**(-m**2/2), m = -(N - 1)..M - 1 (length N + M - 1) is evaluated by FFTs of length L >= N + M - 1 (power of two or fast size), costing 3 FFTs of length L (the chirp transform is precomputed) plus N + 2*M complex multiplications: O((N + M)*log(N + M))` |
| 364 | `21fa99b7` | `Rule` | `Chirp phase accuracy` | `for W = e**(-2*pi*i/N) the chirp e**(-i*pi*k**2/N) should be generated with the exponent reduced exactly mod 2*N in integers; naive floating-point evaluation of pi*k**2/N gives an absolute phase error of 3.6e-10 rad for N = 2**20, k = N - 1 (verified) versus about 1e-16 with the exact reduction k**2 mod 2*N` |
| 365 | `133acc8f` | `Rule` | `CZT for polynomial evaluation` | `sum_n x[n]*z**(-n) evaluated on the geometric progression z_k = A*W**(-k) is multipoint evaluation of a polynomial on a geometric progression in O((N + M)*log(N + M)) operations (the CZT is the fast algorithm for this special node set; arbitrary nodes need O(N*log**2 N))` |
| 366 | `19dd14be` | `Rule` | `Inverse CZT (square case M = N)` | `the matrix C is a Vandermonde matrix with nodes u_k = W**k/A; it is invertible iff the u_k are distinct (iff W**k are distinct, e.g. W not a root of unity of order below N), and the inverse costs O(N**2) by the Bjorck-Pereyra algorithm or O(N*log**2 N) by fast Vandermonde methods; for the DFT nodes it is the inverse DFT` |
| 367 | `3b065005` | `Rule` | `Condition of the CZT` | `Vandermonde conditioning grows exponentially with N for nodes off the unit circle and for arcs shorter than a full period (a zoomed arc with M small relative to N is severely ill-conditioned to invert), so inverse CZT is advisable only for full-circle sampling` |
| 368 | `6efe8f78` | `Rule` | `Resolution of a zoomed spectrum` | `the CZT of N samples over a narrow band shows the same main-lobe width 2*pi/N as the DFT of N samples (zoom without new information); a true resolution increase requires more samples or parametric estimation` |
| 369 | `e29c6cbc` | `Rule` | `Pole sharpening with the CZT` | `evaluating the z-transform on a circle of radius r < 1 close to a pole radius sharpens resonances in a spectrum of a transfer function that would be flattened on the unit circle (formant and pole analysis use arcs at the radius of the poles)` |
| 370 | `8fb6b0e3` | `Rule` | `Rader-Bluestein relation` | `Bluestein's algorithm for an N-point DFT of arbitrary N is the CZT with A = 1, W = e**(-2*pi*i/N), M = N (L >= 2*N - 1, see the FFT catalog)` |
| 371 | `a0fe86e7` | `Rule` | `CZT versus zero-padded FFT` | `to get M samples spanning a band equal to the fraction q of the unit circle with the same spacing, zero padding needs an FFT of length M/q while the CZT needs FFTs of length about N + M; the CZT wins when q is small (a narrow zoom band) and N + M < M/q` |
| 372 | `dd66fcee` | `Rule` | `Goertzel and sliding single-bin alternatives` | `for a handful of bins the Goertzel recursion costs 2 real multiplications per sample per bin and the sliding DFT 1 complex multiplication per sample per bin (see the sliding-transform entries of the fallback part)` |


#### P08.C02 Chirplets and the chirplet transform  (leaves 373..380, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 373 | `2b58caad` | `Rule` | `Gaussian chirplet atom: g_(n0, w0, beta, sigma)[n]` | `(pi*sigma**2)**(-1/4)*exp(-(n - n0)**2/(2*sigma**2))*exp(i*(w0*(n - n0) + beta*(n - n0)**2/2)) with centre n0, frequency w0, chirp rate beta (rad/sample**2) and width sigma: four parameters per atom` |
| 374 | `d07782b1` | `Rule` | `Chirplet transform: C_x(n0, w0, beta, sigma)` | `<x, g_(n0, w0, beta, sigma)>; beta = 0 gives the Gabor transform (STFT with a Gaussian window), the extra parameter beta rotates and shears the atom in the time-frequency plane` |
| 375 | `5646741b` | `Rule` | `WVD of a Gaussian chirplet (exact, verified numerically)` | `W(n, w) = 2*sigma*sqrt(pi)*exp(-n**2/sigma**2)*sum_(k in Z) exp(-sigma**2*(w - beta*n - pi*k)**2) (continuous-time form without the k-sum, with the pi-periodic images of the discrete-time WVD): a Gaussian ridge on the line w = beta*n with width 1/(sqrt(2)*sigma) in frequency` |
| 376 | `7ec03315` | `Rule` | `Chirplet closure under linear canonical maps` | `the LCT (and in particular the FRFT, chirp multiplication, scaling and Fresnel propagation) maps a Gaussian chirplet to a Gaussian chirplet with transformed parameters (metaplectic covariance of the Gaussian family)` |
| 377 | `65900852` | `Rule` | `FRFT of a chirp (continuous, kernel units above)` | `F_alpha applied to exp(i*pi*c*u**2) is again a chirp, and becomes the impulse at u = 0 exactly when cot(alpha) = -c (the quadratic terms cancel in the kernel integral); scanning the FRFT order and picking the sharpest peak therefore estimates the chirp rate` |
| 378 | `0272ce3b` | `Rule` | `Fractional STFT` | `STFT with the window applied after the FRFT, X(m, w; a) = STFT of F^a x; scanning the order a adapts the time-frequency tiling to the chirp rate (the chirplet transform restricted to chirp rate = -cot(alpha) matched to the FRFT order alpha)` |
| 379 | `d1fdaa3b` | `Rule` | `Chirplet decomposition methods` | `matching pursuit with a chirplet dictionary (Mallat-Zhang, Mann-Haykin adaptive chirplet transform via maximum-likelihood refinement of (n0, w0, beta, sigma) per atom), Radon-Wigner transform integrating the WVD along lines, and the Hough transform of the spectrogram or WVD` |
| 380 | `f13fc082` | `Rule` | `Radon-Wigner transform` | `integrating the WVD of x along parallel lines in the time-frequency plane at angle alpha gives the squared magnitude of the FRFT of x of angle alpha: abs(F_alpha x(u))**2 (continuous theorem), the projection-slice analogue linking the WVD to chirp-rate detection` |


#### P08.C03 Chirp sequences, constant-amplitude zero-autocorrelation (CAZAC) codes and mutually unbiased bases  (leaves 381..387, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 381 | `78eeead3` | `Rule` | `Zadoff-Chu sequence` | `x_u[n] = exp(-i*pi*u*n*(n + 1)/N) for N odd and exp(-i*pi*u*n**2/N) for N even, gcd(u, N) = 1: constant amplitude 1, flat DFT magnitude sqrt(N), periodic autocorrelation sum_n x[n + m]*conj(x[n]) = N*delta_(m, 0) (all verified for N = 7, 9, 11 and N = 8, 10)` |
| 382 | `8763839f` | `Rule` | `Zadoff-Chu cross-correlation` | `for N prime and roots u1 != u2 the periodic cross-correlation has constant magnitude sqrt(N) at all lags (verified for N = 7, (u1, u2) = (1,2), (1,3), (2,5)); this is the sequence family of LTE and 5G NR synchronisation and random-access preambles` |
| 383 | `815bea72` | `Rule` | `Frank sequence` | `x[k*L + l] = exp(2*pi*i*k*l/L), k, l = 0..L - 1, of length N = L**2: constant amplitude, flat DFT magnitude sqrt(N) and perfect periodic autocorrelation (verified for L = 3, 4, 5)` |
| 384 | `f2dcdc28` | `Rule` | `Quadratic Gauss sum for even length` | `sum_(n=0..N-1) exp(i*pi*n**2/N) = sqrt(N)*exp(i*pi/4) for N even (verified for N = 2, 4, 6, 8, 10, 12: squared modulus N, argument pi/4), the evaluation behind the unitarity and circulant structure of the discrete Fresnel matrix` |
| 385 | `cb404465` | `Rule` | `Chirps and mutually unbiased bases (Wootters-Fields, Alltop)` | `for p prime, the standard basis and the p bases B_a = { exp(2*pi*i*(a*n**2 + b*n)/p)/sqrt(p) : b in Z_p }, a in Z_p, form p + 1 mutually unbiased orthonormal bases of C**p, i.e. abs(<u, v>)**2 = 1/p across bases (verified for p = 3, 5, 7)` |
| 386 | `99ef0af6` | `Rule` | `Chirp rate and the ambiguity function` | `the discrete chirp exp(2*pi*i*c*n**2/N) has an ambiguity function supported on the line nu = 2*c*m (through the origin) and a WVD on the line k = 2*c*n; the two lines are related by the symplectic Fourier transform (cf. the ambiguity-function chapter)` |
| 387 | `1e4b5d09` | `Rule` | `DFT of a discrete chirp (N even)` | `for x[n] = exp(-i*pi*u*n**2/N) with gcd(u, N) = 1, the DFT is X[k] = c*exp(i*pi*v*k**2/N) with v*u = 1 mod 2*N and abs(c) = sqrt(N) (verified for (N, u) = (8,1), (8,3), (10,3), (12,5) with v = 1, 11, 7, 5): a chirp transforms into the chirp of inverse rate, the discrete analogue of the Fourier transform of a Gaussian chirp` |


### Part P09 — DISCRETE LINEAR CANONICAL TRANSFORM, FINITE (WEIL) FORM AND FRESNEL TRANSFORM  (leaves 388..418)


#### P09.C01 Continuous LCT and its decompositions  (leaves 388..395, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 388 | `e90632ad` | `Rule` | `Continuous LCT (b != 0, a*d - b*c = 1): X_M(u)` | `sqrt(-i/b)*exp(i*pi*(d/b)*u**2) * integral exp(-2*pi*i*u*t/b)*exp(i*pi*(a/b)*t**2) x(t) dt, parametrised by M = (a b; c d) in SL(2, R); for b = 0 it is the scaling-chirp map sqrt(d)*exp(i*pi*c*d*u**2)*x(d*u)` |
| 389 | `38edf852` | `Rule` | `Special cases of the LCT` | `scaling (s 0; 0 1/s), Fourier transform (0 1; -1 0), FRFT (cos(alpha) sin(alpha); -sin(alpha) cos(alpha)), Fresnel propagation (1 lambda*z; 0 1), chirp multiplication (1 0; tau 1) (multiplication by exp(i*pi*tau*u**2)), Laplace-type transform for imaginary rotation` |
| 390 | `09510407` | `Rule` | `Composition law` | `LCT_(M2) o LCT_(M1) = +-LCT_(M2*M1) (a double cover: the metaplectic group Mp(2, R); the sign is the ambiguity of the square root), so composing LCTs multiplies the 2 x 2 matrices` |
| 391 | `ca93561a` | `Rule` | `Chirp-FT-chirp decomposition (exact)` | `M = (1 0; d/b 1)*diag(b, 1/b)*(0 1; -1 0)*(1 0; a/b 1) for b != 0 (verified with exact rational arithmetic on 200 random matrices): chirp multiplication by a/b, Fourier transform, scaling by b, chirp multiplication by d/b; an LCT costs one FFT plus O(N) chirp multiplications` |
| 392 | `267b039f` | `Rule` | `Iwasawa decomposition` | `every M in SL(2, R) equals (1 0; q 1)*diag(s, 1/s)*(cos(alpha) sin(alpha); -sin(alpha) cos(alpha)) (chirp, scaling, rotation), so every LCT is a chirp multiplication of a scaled FRFT` |
| 393 | `b046c8d7` | `Rule` | `Rotation composition` | `R(alpha)*R(beta) = R(alpha + beta) (verified), the index additivity of the FRFT; Fresnel shears compose additively (1 x; 0 1)*(1 y; 0 1) = (1 x + y; 0 1) (propagation distances add)` |
| 394 | `3343b2d8` | `Rule` | `Symplectic action on the time-frequency plane: the LCT with matrix M maps the WVD by the linear change of coordinates (u, v)` | `M*(u, v)^T (W_(X_M)(u, v) = W_x(d*u - b*v, -c*u + a*v)), the reason LCTs are the linear canonical maps of phase space` |
| 395 | `3a78a13a` | `Rule` | `Gaussian and chirp closure` | `LCTs map Gaussians to Gaussians and chirps to chirps; Hermite-Gauss functions are mapped to themselves only for rotations (FRFT)` |


#### P09.C02 Sampling-based discrete LCT (definition level)  (leaves 396..399, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 396 | `f9a2be1d` | `Rule` | `Sampled LCT: X[m]` | `sum_n K_M(m*dx_out, n*dx_in)*x[n]*dx_in with the kernel sqrt(-i/b)*exp(i*pi*(d*u**2 - 2*u*t + a*t**2)/b); aliasing-free sampling needs the chirp bandwidth abs(a/b)*T + abs(d/b)*T' to stay within the sampling rate, and a unitary N x N matrix results only for special sampling intervals (e.g. dx_in*dx_out = abs(b)/N)` |
| 397 | `bdaadf65` | `Rule` | `Discrete affine Fourier transform (Pei-Ding, stated from memory)` | `four-parameter discrete family covering DFT, DFRFT, chirp multiplication and scaling with closed-form kernels; unitary for parameter combinations tied to the sampling intervals` |
| 398 | `27d9d142` | `Rule` | `Fast sampled LCT` | `chirp multiplication, one FFT, chirp multiplication (Ozaktas-Koc-Sari-Kutay-type algorithms), O(N*log N); the dimensionless parameter is the space-bandwidth product N` |
| 399 | `0bd3a15d` | `Rule` | `Optical origin` | `Fresnel diffraction, thin lens (chirp multiplication with c = -1/(lambda*f)), free-space propagation (shear), and graded-index media (rotation) are the ABCD matrices of paraxial optics, composing by the matrix product` |


#### P09.C03 Finite (Weil, Schwinger) LCT on Z_N, N odd  (leaves 400..409, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 400 | `a27e15f7` | `Rule` | `Finite LCT kernel (N odd, M = (a b; c d) with a*d - b*c = 1 mod N and gcd(b, N) = 1): U_M[k, n]` | `(1/sqrt(N))*exp(2*pi*i*inv2*inv(b)*(a*n**2 - 2*n*k + d*k**2)/N) with inv2 = 2**(-1) mod N, inv(b) = b**(-1) mod N (verified unitary for N = 11 and three matrices)` |
| 401 | `176bb9c4` | `Rule` | `Intertwining property` | `U_M*pi(p, q)*U_M^H = (unimodular constant)*pi(a*p + b*q, c*p + d*q) for all Weyl operators pi(p, q) = M_q*T_p (verified for N = 11 and M = (1 1; 0 1), (2 3; 0 6), (3 2; 1 1)), i.e. U_M implements the symplectic matrix M on the finite time-frequency plane` |
| 402 | `1890fa73` | `Rule` | `Composition up to a phase` | `U_(M1)*U_(M2) = (unimodular constant)*U_(M1*M2) (verified, constant -i for one pair at N = 11), exact representation of SL(2, Z_N) for odd N after a Jacobi-symbol phase normalisation (standard Weil-representation fact, not machine-checked)` |
| 403 | `a089b0d0` | `Rule` | `Finite Fourier transform in the family` | `M = (0 -1; 1 0) gives U_M = unitary inverse DFT (verified), so the unitary DFT is the finite analogue of the rotation by 90 degrees` |
| 404 | `842c45dc` | `Rule` | `Finite chirp multiplication` | `for M = (1 0; c 1) the operator diag(exp(2*pi*i*c*inv2*n**2/N)) satisfies D*T_p*D^H = unimodular*M_(c*p)*T_p (verified for N = 11, c = 3), the discrete chirp multiplication` |
| 405 | `84057612` | `Rule` | `Finite dilation: for M = (s 0; 0 s**(-1)) with s invertible mod N the operator f[n]` | `f[s**(-1)*n mod N] satisfies P*T_p*P^H = T_(s*p) (verified for N = 11, s = 3), a permutation of the index set up to a phase` |
| 406 | `0b8916ef` | `Rule` | `Order of the symplectic group` | `abs(SL(2, Z_p)) = p*(p**2 - 1) for p prime (verified for p = 5, 7, 11, 13: 120, 336, 1320, 2184)` |
| 407 | `709b5824` | `Rule` | `Finite fractional Fourier transform (Weil rotations)` | `the rotation matrices (c s; -s c) with c**2 + s**2 = 1 mod p form a cyclic group of order p - (-1/p) = p - (-1)**((p-1)/2) (verified: orders 4, 8, 12, 12 for p = 5, 7, 11, 13, generator order equals the group order), and U of a rotation is an exact finite fractional Fourier transform (orders from a finite cyclic group, index additive up to phase); the DFT is the rotation by 90 degrees (c, s) = (0, 1)` |
| 408 | `64549154` | `Rule` | `Finite WVD covariance` | `the finite WVD satisfies W_(U_M x)(z) = W_x(M**(-1)*z) on Z_N x Z_N (N odd) for the Weil representation, the exact discrete analogue of the rotation property of the FRFT (stated as the standard Weil-representation property; the shift and chirp special cases verified above)` |
| 409 | `236725d5` | `Rule` | `Finite versus sampled LCT` | `the finite LCT is exactly unitary and group-composable but its parameters live in Z_N (no continuous angles); the sampled LCT has continuous parameters but is only approximately unitary; the two coincide for the parameters where sampling is exact (DFT, chirp multiplication)` |


#### P09.C04 Discrete Fresnel transform and propagation  (leaves 410..418, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 410 | `8a25c076` | `Rule` | `Continuous Fresnel transform: U_z f(x)` | `(exp(i*k*z)/(i*lambda*z)) * integral f(x') exp(i*pi*(x - x')**2/(lambda*z)) dx', the LCT with matrix (1 lambda*z; 0 1) up to a constant phase` |
| 411 | `c30acdb8` | `Rule` | `Discrete Fresnel matrix: K[m, n]` | `exp(i*pi*(m - n)**2/N)/sqrt(N), unitary for every N (verified N = 4..8) because K = D*F_unitary*D with D = diag(exp(i*pi*m**2/N)) and the DFT in the chirp-DFT-chirp factorisation exp(i*pi*(m - n)**2/N) = exp(i*pi*m**2/N)*exp(-2*pi*i*m*n/N)*exp(i*pi*n**2/N) (verified)` |
| 412 | `5bf05aa5` | `Rule` | `Circulant structure` | `for N even K is circulant (K[m + 1, n + 1] = K[m, n], verified N = 4, 6, 8), for N odd it is circulant up to the sign (-1)**N from the shift (m - n + N)**2` |
| 413 | `34719caa` | `Rule` | `Eigen-structure of the Fresnel matrix (N even)` | `the DFT vectors are eigenvectors with eigenvalues exp(i*pi/4)*exp(-i*pi*j**2/N), j = 0..N-1 (verified N = 4, 6, 8, modulus 1), the Gauss-sum values: the discrete Fresnel propagation is a pure phase in the frequency domain (angular spectrum method)` |
| 414 | `c58c2b1e` | `Rule` | `Angular-spectrum (transfer-function) propagation` | `U f = IFFT(FFT(f)*H) with H[j] = exp(-i*pi*lambda*z*xi_j**2), xi_j = j/(N*dx) the signed frequency of bin j; it is a circulant operator, and with dx**2 = lambda*z/N the phase is exp(-i*pi*j**2/N), the eigenvalue pattern of the discrete Fresnel matrix above` |
| 415 | `04ba6634` | `Rule` | `Sampling regimes for Fresnel propagation (Goodman, Voelz; standard)` | `the transfer-function method is accurate for propagation distances z <= N*dx**2/lambda (the critical distance), the impulse-response (single-FFT or convolution) method for larger z, because the sampled chirp H or h must stay below the Nyquist limit` |
| 416 | `ee5dfb8a` | `Rule` | `One-step (single FFT) Fresnel` | `U_z f(m*dx_out) = (prefactor)*exp(i*pi*(m*dx_out)**2/(lambda*z))*FFT_n[f[n]*exp(i*pi*(n*dx_in)**2/(lambda*z))] with dx_out = lambda*z/(N*dx_in): the output sampling interval scales with z, one FFT, valid in the far-from-critical regime` |
| 417 | `66f4def5` | `Rule` | `Two-step and scaled propagation` | `scaling the output interval by Bluestein/CZT or by two chained propagations (Rosen-Han) allows independent input and output sampling, using the CZT of this catalog` |
| 418 | `39558d89` | `Rule` | `Fresnel number` | `N_F = a**2/(lambda*z) for aperture half-width a; the Fresnel transform reduces to the Fourier transform (Fraunhofer) for N_F << 1 and the discrete chirp in the pre-FFT factor can be dropped` |


### Part P10 — S-TRANSFORM, CONSTANT-Q AND VARIABLE-Q TRANSFORMS, NONSTATIONARY GABOR FRAMES  (leaves 419..443)


#### P10.C01 S-transform (Stockwell)  (leaves 419..425, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 419 | `64be4941` | `Rule` | `Continuous S-transform: S_x(tau, f)` | `integral x(t)*(abs(f)/sqrt(2*pi))*exp(-(tau - t)**2*f**2/2)*exp(-2*pi*i*f*t) dt: a Gabor transform whose Gaussian has standard deviation 1/abs(f) (the width shrinks with frequency) and whose phase is referenced to t = 0 as in the Fourier transform` |
| 420 | `492a3d47` | `Rule` | `Discrete S-transform (N points, k = 1..N-1): S[n, k]` | `sum_(m) X[m + k]*exp(-2*pi**2*m**2/k**2)*exp(2*pi*i*m*n/N) with m over the symmetric range -N/2 < m <= N/2 and indices mod N; the k = 0 voice is S[n, 0] = (1/N)*sum x (mean of the signal)` |
| 421 | `3095a139` | `Rule` | `Exact inversion of the S-transform` | `(1/N)*sum_n S[n, k] = X[k] for every k >= 1 (verified to 1e-15 on a random length-16 signal, since the Gaussian equals 1 at m = 0 and sum_n exp(2*pi*i*m*n/N) = N*delta_m), hence x = IDFT of the time-averaged voices` |
| 422 | `e59119f0` | `Rule` | `Computation` | `for each voice k multiply the shifted spectrum X[m + k] by the Gaussian exp(-2*pi**2*m**2/k**2) and take one inverse FFT: N voices * O(N*log N) = O(N**2*log N) time and N**2 complex storage (redundancy N)` |
| 423 | `7581741c` | `Rule` | `S-transform versus Gabor transform` | `the Gabor transform has a fixed Gaussian width while the S-transform has width 1/abs(f); S-transform versus wavelet transform: the S-transform is a wavelet-like (Morlet with frequency-dependent width) transform with absolutely referenced phase, but its kernel is not an admissible-wavelet family of dilations of one function (it contains the modulation e**(-2*pi*i*f*t) with the same frequency as the dilation)` |
| 424 | `be308e01` | `Rule` | `Discrete orthonormal S-transform (DOST, Stockwell 2007; definition level)` | `an N-coefficient orthonormal basis with dyadic frequency partitioning, each partition of width 2**p (p = 0, 1, ..., log2(N) - 2 plus the zero and Nyquist bins) transformed by a unitary DFT of that length; it keeps the S-transform's absolute phase at the cost of the Gaussian window` |
| 425 | `22709677` | `Rule` | `Resolution of the S-transform` | `the Gaussian window of voice f has time standard deviation 1/abs(f), so its frequency-domain Gaussian has standard deviation abs(f)/(2*pi) in Hz-type units; the relative bandwidth is constant (constant-Q behaviour) with frequency resolution proportional to f and time resolution proportional to 1/f` |


#### P10.C02 Constant-Q transform (Brown)  (leaves 426..436, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 426 | `fbec823c` | `Rule` | `Geometric frequencies` | `f_k = f_min*2**(k/b), k = 0..K-1, b bins per octave; K = ceil(b*log2(f_max/f_min)); the ratio of adjacent centre frequencies is 2**(1/b) (12 bins per octave: 1.059463)` |
| 427 | `d75465b1` | `Rule` | `Constant quality factor` | `Q = f_k/delta f_k = 1/(2**(1/b) - 1): 16.8172 (b = 12), 34.1271 (b = 24), 51.4386 (b = 36), 68.7506 (b = 48) (computed); for large b, Q is approximately b/ln(2) - 1/2 (17.31 - 0.5 = 16.81 at b = 12)` |
| 428 | `037febb5` | `Rule` | `Window length per bin` | `N_k = ceil(Q*fs/f_k), so the window length is inversely proportional to the frequency; for fs = 44100 and f_min = 32.7032 Hz (C1, b = 12): N_0 = 22678, N_12 = 11339, N_24 = 5670, N_84 = 178 (computed)` |
| 429 | `732bb091` | `Rule` | `CQT definition (Brown 1991): X_cq[k]` | `(1/N_k)*sum_(n=0..N_k - 1) w_(N_k)[n]*x[n]*exp(-2*pi*i*Q*n/N_k), the DFT of a length-N_k windowed segment evaluated at the (generally non-integer) bin Q, the same number of cycles (Q) of the analysis exponential in every window` |
| 430 | `35b4e23e` | `Rule` | `Window choice` | `the Hamming window w[n] = alpha - (1 - alpha)*cos(2*pi*n/(N_k - 1)) with alpha = 25/46 is the common choice (the minimum-sidelobe Hamming parameter), the Hann and Blackman-Harris windows are alternatives` |
| 431 | `5c80d224` | `Rule` | `Time-frequency tiling of the CQT` | `frequency resolution delta f_k = f_k/Q (proportional to the centre frequency) and window duration N_k/fs = Q/f_k (inversely proportional), so every Heisenberg box has the same time-bandwidth product Q cycles divided by Q, i.e. the same area while the shape changes, and the frequency axis is logarithmic like musical pitch` |
| 432 | `767bd4f5` | `Rule` | `Sparse kernel method (Brown-Puckette 1992)` | `the frequency-domain kernel of each bin is the DFT of its windowed exponential and is concentrated on few bins; thresholding small entries gives a sparse matrix K and X_cq = (1/N)*K*X(DFT of one long frame): cost O(N*log N) for the FFT of the longest window length plus the nonzeros of K` |
| 433 | `542cd404` | `Rule` | `Octave-wise downsampling (Schoerkhuber-Klapuri)` | `compute the highest octave with short windows at the full rate, low-pass filter and decimate by 2, and repeat for the lower octaves; the work per octave halves, so the total cost is dominated by the top octave and is linear in the signal length for fixed b` |
| 434 | `222e12b5` | `Rule` | `Invertible CQT (Holighaus-Doerfler-Velasco-Grill 2013)` | `CQT as a nonstationary Gabor frame with painless frame operator; the dual frame gives exact reconstruction, with redundancy about b bins per octave times the decimation factors, and the frame bounds from the diagonal frame operator below` |
| 435 | `c6a2e1be` | `Rule` | `Variable-Q transform (Schoerkhuber-Klapuri-Holighaus-Doerfler 2014)` | `bandwidths delta f_k = alpha*f_k + gamma with gamma >= 0; gamma = 0 recovers the CQT and alpha = 0 a constant-bandwidth STFT-like analysis; the ERB-like choice delta f_k = 0.1079*f_k + 24.7 follows the Glasberg-Moore ERB(f) = 24.7*(4.37*f/1000 + 1) with 24.7*4.37/1000 = 0.1079 (computed)` |
| 436 | `f058d467` | `Rule` | `Pitfall` | `the lowest bins of a CQT need windows of length N_0 = Q*fs/f_min (22678 samples, 0.514 s, for the 44.1 kHz example), so the transform of a short signal is undefined for these bins unless the signal is zero padded or a variable-Q gamma is used` |


#### P10.C03 Nonstationary Gabor frames (NSGT)  (leaves 437..440, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 437 | `22ac9038` | `Rule` | `Painless NSGT` | `atoms g_k[n - m*a_k] with band-pass filters g_k whose DFT has support of length at most N/a_k and hop a_k dividing N; the frame operator is diagonal in the Fourier domain with entries d[w] = sum_k abs(ghat_k[w])**2/a_k (unnormalised DFT, verified for N = 24 with three bands and hops 3, 2, 2: off-diagonal below 1e-9)` |
| 438 | `a0402e76` | `Rule` | `NSGT frame bounds and dual` | `A = min_w d[w], B = max_w d[w]; the dual atoms are ghat_k[w]/d[w]; the system is tight iff d is constant (for instance the sum of squared Hann-like bands equal to 1)` |
| 439 | `722aa4ad` | `Rule` | `Frequency-domain NSGT algorithm` | `coefficients c_k[m] = IFFT_(N/a_k)(fold(ghat_k conj times fhat)), one inverse FFT of length N/a_k per band; synthesis by the dual with the transposed operations, total cost O(N*log N) per redundancy factor` |
| 440 | `188fe8eb` | `Rule` | `Redundancy of an NSGT/CQT` | `sum_k N/a_k divided by N, i.e. sum over bands of the inverse hop ratio; frame redundancy 1 needs sum_k (support of ghat_k) matching N (a tight nonredundant "frequency tiling" such as an orthogonal wavelet-like tiling)` |


#### P10.C04 Wavelet-like time-frequency (pointers to the wavelet catalog T08)  (leaves 441..443, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 441 | `a64529e0` | `Rule` | `Discrete continuous-wavelet transform: W[s, n]` | `sum_m x[m]*conj(psi((m - n)/s))/sqrt(s) for scale s, computed in the Fourier domain; scalogram abs(W)**2; for the analytic Morlet wavelet the Fourier period is about 1.03*s (omega0 = 6) and the e-folding time of the cone of influence sqrt(2)*s (Torrence-Compo)` |
| 442 | `6c69130b` | `Rule` | `Tilings` | `STFT has uniform Heisenberg boxes of fixed shape, the CQT/S-transform/wavelet transform have boxes whose time width scales as 1/f and frequency width as f (constant-Q, logarithmic frequency axis); the Gabor frame and the NSGT interpolate between them` |
| 443 | `99f4202d` | `Rule` | `Critically sampled counterparts` | `the discrete wavelet transform, wavelet packets and the DOST are nonredundant orthogonal tilings (see T08 for the dyadic DWT)` |


### Part P11 — REASSIGNMENT, SYNCHROSQUEEZING, EMD AND THE HILBERT SPECTRUM  (leaves 444..473)


#### P11.C01 Reassignment method  (leaves 444..453, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 444 | `a6b11a17` | `Rule` | `Three STFTs` | `with X_g(m, w) = sum_n x[n]*g[n - m]*exp(-i*w*(n - m)) (window-centred phase), the window h, the time-weighted window Th[tau] = tau*h[tau] and the derivative window Dh[tau] = h'[tau] (for sequences: the frequency-domain derivative or a central difference) give the three transforms X_h, X_Th, X_Dh` |
| 445 | `35fd0f03` | `Rule` | `Reassigned coordinates (Kodera-Gendrin-de Villedary, Auger-Flandrin)` | `t_hat(m, w) = m - Re(X_Th*conj(X_h)/abs(X_h)**2), w_hat(m, w) = w - Im(X_Dh*conj(X_h)/abs(X_h)**2) in the convention above (signs verified numerically: for a Gaussian-windowed linear chirp the reassigned frequency error is 7.4e-5 against a raw error 0.01, and the opposite sign worsens it to 0.0199)` |
| 446 | `83eb85a4` | `Rule` | `Exactness for tones and impulses` | `for x[n] = A*exp(i*w0*n) one has X_Dh/X_h = i*(w - w0) so w_hat = w0 for every w with a nonzero window spectrum at w - w0 (exact algebra); for an impulse at n0, t_hat = n0 exactly` |
| 447 | `8b3b82f1` | `Rule` | `Reassignment of a linear chirp (measured)` | `for x[n] = exp(i*(0.5*n + 0.0003*beta0*n**2)) with beta0 = 0.002 (rate 0.0006) analysed with a Gaussian window of standard deviation 12 samples at time 200 and a frequency 0.01 rad off the instantaneous frequency, the reassigned time is 199.877 and the reassigned frequency error 7.4e-5 (raw 0.01): both points move onto the ridge up to the finite-window residual` |
| 448 | `1c2b1319` | `Rule` | `Reassigned spectrogram` | `RS(t', w') = sum over (m, w) of abs(X_h(m, w))**2*delta(t' - t_hat(m, w))*delta(w' - w_hat(m, w)); it preserves the total energy (each value is moved, not changed), sharpens ridges, and is localised exactly for impulses and tones` |
| 449 | `9fa7d726` | `Rule` | `Phase interpretation` | `t_hat is minus the frequency derivative of the STFT phase (local group delay shift) and w_hat the time derivative (local instantaneous frequency), so reassignment moves each value to the centre of gravity of the local signal energy` |
| 450 | `832267bb` | `Rule` | `Reassignment from the magnitude alone (Gaussian window)` | `for g[n] = exp(-pi*n**2/lambda) the phase gradient equals the log-magnitude gradient up to the factors in the Gaussian relations (d phi/d x = (1/lambda) d log abs(V)/d w, d phi/d w = -lambda d log abs(V)/d x - 2*pi*x), so t_hat and w_hat can be computed without the auxiliary windows` |
| 451 | `c4acfe1f` | `Rule` | `Loss of invertibility` | `reassignment moves values in both time and frequency and discards phase, so the reassigned map is not invertible; synchrosqueezing keeps invertibility by moving only in frequency` |
| 452 | `a0731d94` | `Rule` | `Cost and numerics of reassignment` | `3 STFTs (h, Th, Dh), division by abs(X_h)**2 requires thresholding (values below a floor are discarded or not moved); finite-difference estimation of the phase derivatives on the STFT grid is an alternative requiring phase unwrapping` |
| 453 | `ce287d7e` | `Rule` | `Second-order reassignment (Fulop-Fitz, Oberlin-Meignen-Perrier)` | `include the chirp rate estimate q_hat so that linear chirps are reassigned to an exactly concentrated line for any Gaussian window; the second-order reassigned frequency w_hat2 = w_hat + q_hat*(m - t_hat) with q_hat = d w_hat/dm divided by d t_hat/dm (stated from the literature)` |


#### P11.C02 Synchrosqueezing transform (SST)  (leaves 454..460, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 454 | `2607b696` | `Rule` | `Fourier-based SST (Thakur-Wu 2011, wavelet version Daubechies-Lu-Wu 2011)` | `for the STFT V(m, w) and the instantaneous-frequency estimate w_hat(m, w) = Im(partial_m V/V) (phase derivative in time), define T(m, nu) = sum over w with abs(V(m, w)) > gamma of V(m, w)*delta(nu - w_hat(m, w)): the STFT values are moved along the frequency axis only (time is kept)` |
| 455 | `5eeb6102` | `Rule` | `Reconstruction from the SST` | `sum_nu T(m, nu) equals sum_w V(m, w) over the thresholded set, and sum_w V(m, w) is proportional to x[m]*conj(g[0]) (inversion of the STFT at the window centre), so x is recovered up to the window value g[0] and the lost values below the threshold gamma; the mode reconstruction uses the ridge neighbourhoods` |
| 456 | `6790b7b9` | `Rule` | `Adaptive harmonic model` | `x(t) = sum_k A_k(t)*cos(2*pi*phi_k(t)) with abs(A_k') <= eps*A_k, abs(phi_k'') <= eps*phi_k' and separated instantaneous frequencies; the SST has proved accuracy O(eps) for the ridge location and reconstruction, and is stable to bounded and to certain random perturbations (Thakur-Brevdo-Fuckar-Wu 2013)` |
| 457 | `621516fe` | `Rule` | `Binning in practice` | `the target frequency axis nu_j is a grid with spacing d_nu; each STFT value is added to the bin nearest w_hat (or interpolated between two bins); T has the size of V and the cost is one extra STFT with Dh plus O(K*M) bin updates` |
| 458 | `b75eb871` | `Rule` | `Second-order synchrosqueezing (Oberlin-Meignen-Perrier 2015)` | `uses the chirp-rate estimate to correct the frequency estimate; exact squeezing of linear chirps with Gaussian windows, with a cost of two extra STFTs (Dh and D2h or Th)` |
| 459 | `5f8bd24b` | `Rule` | `Limitations of SST` | `close frequencies (separation smaller than the window bandwidth) are not separated, strong frequency modulation (large phi'') spreads the ridge, noise below the threshold gamma is lost, and the end effects at the signal edges reduce accuracy` |
| 460 | `e16ee754` | `Rule` | `Relation to reassignment` | `SST is reassignment restricted to the frequency direction; both use the same phase-derivative estimator` |


#### P11.C03 EMD, IMFs and the Hilbert spectrum (definition level)  (leaves 461..473, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 461 | `6cc686bc` | `Rule` | `Intrinsic mode function (IMF), Huang 1998` | `a function (sequence) such that (1) the numbers of extrema and of zero crossings differ by at most one and (2) the mean of the upper and lower envelopes (through the local maxima and minima) is zero at every point` |
| 462 | `aef6f6c1` | `Rule` | `EMD sifting` | `starting from h_0 = x, compute the upper and lower envelopes by cubic splines through the extrema, the mean m_1 and h_1 = h_0 - m_1; iterate h_k = h_(k-1) - m_k until a stopping criterion holds; then c_1 = h_k, r_1 = x - c_1 and the procedure restarts on r_1` |
| 463 | `8fd47c4d` | `Rule` | `EMD completeness` | `x = sum_(j=1..n) c_j + r_n exactly (by construction, the decomposition is complete) with the residue r_n monotone or with at most one extremum; the number of IMFs is empirically about log2(N)` |
| 464 | `6497c620` | `Rule` | `Stopping criteria` | `the standard deviation SD_k = sum_t (h_(k-1)(t) - h_k(t))**2/h_(k-1)(t)**2 below a threshold (0.2 to 0.3 typically), the S-number criterion (the numbers of extrema and zero crossings stay equal and differ by at most one for S consecutive iterations), threshold methods and energy-difference tracking` |
| 465 | `8364fa6f` | `Rule` | `EMD is a data-driven algorithm without a closed form` | `it is not linear, not invertible by a fixed synthesis operator beyond the sum of IMFs, orthogonality of the IMFs is not guaranteed (index of orthogonality IO), and the result depends on the spline boundary treatment` |
| 466 | `c6d5ba74` | `Rule` | `End effects and mode mixing` | `the cubic-spline envelopes diverge near the signal ends (the end effect), and intermittent components of different scales may end in one IMF (mode mixing); remedies are signal extension, ensemble EMD (Wu-Huang 2009: average over noise-added realisations), complete EEMD with adaptive noise (Torres et al. 2011)` |
| 467 | `c4d3d0cc` | `Rule` | `Variational mode decomposition (Dragomiretskiy-Zosso 2014)` | `a non-recursive alternative minimising the sum of bandwidths of K band-limited modes subject to exact reconstruction, solved by ADMM in the Fourier domain; closely related to Wiener filtering of narrowband components` |
| 468 | `b0fbf523` | `Rule` | `Hilbert spectral analysis` | `for each IMF c_j form the analytic signal z_j = c_j + i*H[c_j] = a_j*exp(i*theta_j), the instantaneous amplitude a_j, phase theta_j and frequency w_j = d theta_j/dt, and x = Re sum_j a_j*exp(i*integral w_j); the Hilbert spectrum is H(w, t) = sum_j a_j(t)**2 on w = w_j(t), with marginal spectrum h(w) = integral H dt` |
| 469 | `65cadebe` | `Rule` | `DFT-based analytic signal (Marple)` | `multiply the DFT by (1, 2, ..., 2, 1 (Nyquist, N even), 0, ..., 0) and invert; for a bin-centred cosine the result is exactly exp(i*w*n) with the exact instantaneous frequency (verified: 3.0 bins), and for an amplitude-modulated tone (1 + 0.5*cos(2*pi*2*n/256))*cos(2*pi*20*n/256) the modulus equals the envelope to 3e-14 (verified), because the spectra of the envelope and of the carrier are disjoint` |
| 470 | `86bd6951` | `Rule` | `Bedrosian condition` | `H[a*cos(theta)] = a*sin(theta) if the spectrum of a is supported below the lowest frequency of cos(theta) (disjoint supports), otherwise the analytic-signal amplitude and frequency differ from the intended ones; Nuttall's theorem bounds the discrepancy in general` |
| 471 | `f3afe8d2` | `Rule` | `Instantaneous frequency caveats` | `the instantaneous frequency of a non-monocomponent signal can be negative or discontinuous; the IMF conditions are intended to make the analytic signal meaningful, but there is no guarantee for mixed components` |
| 472 | `26abf5cb` | `Rule` | `Teager-Kaiser energy operator` | `Psi[x][n] = x[n]**2 - x[n-1]*x[n+1], which equals A**2*sin(Om)**2 for x[n] = A*cos(Om*n + phi) (verified), and the energy separation algorithm DESA-2 recovers Om = (1/2)*arccos(1 - Psi[y]/(2*Psi[x])) and A = 2*Psi[x]/sqrt(Psi[y]) with y[n] = x[n+1] - x[n-1] (verified exact for a pure cosine: 0.3700000 and 1.7000000), a three-sample IF/IA estimator that needs no Hilbert transform` |
| 473 | `df25a282` | `Rule` | `Hilbert-Huang transform (HHT)` | `EMD followed by Hilbert spectral analysis of every IMF; the 2D version (BEMD) extends the sifting with 2D envelopes and the Riesz transform replaces the Hilbert transform` |


### Part P12 — UNCERTAINTY PRINCIPLES AND TIME-FREQUENCY LATTICES ON Z_N  (leaves 474..494)


#### P12.C01 Uncertainty principles for sequences on Z_N  (leaves 474..483, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 474 | `f110ecaf` | `Rule` | `Donoho-Stark support principle` | `for x != 0 on Z_N with DFT X, abs(supp x)*abs(supp X) >= N (verified: indicators of subgroups d*Z_12 attain equality for every divisor d: supports 12, 6, 4, 3, 2, 1 against 1, 2, 3, 4, 6, 12)` |
| 475 | `1d8fc547` | `Rule` | `Additive form` | `abs(supp x) + abs(supp X) >= 2*sqrt(N) (arithmetic-geometric mean inequality applied to the product bound)` |
| 476 | `13ce5fd5` | `Rule` | `Equality case` | `abs(supp x)*abs(supp X) = N holds iff x is a translate and modulation of the indicator of a subgroup of Z_N times a constant (the comb-like signals; Donoho-Stark, Meshulam)` |
| 477 | `931f7475` | `Rule` | `Tao's uncertainty principle (N prime)` | `for x != 0, abs(supp x) + abs(supp X) >= N + 1, a consequence of Chebotarev's theorem that every square submatrix of the prime-size DFT matrix is nonsingular (verified by exhaustive minors for N = 5 and 7; fails for composite N: N = 4 has a singular 2 x 2 minor on rows and columns {0, 2})` |
| 478 | `65c59551` | `Rule` | `Composite lengths` | `for composite N the sum bound N + 1 fails, with equality-type examples at the subgroup indicators (Meshulam's refinement gives the sharp bound in terms of the divisors of N)` |
| 479 | `572d8c4f` | `Rule` | `Entropic uncertainty (Hirschman, Dembo-Cover-Thomas, Maassen-Uffink)` | `for unit-norm x and unitary DFT X_u, H(abs(x)**2) + H(abs(X_u)**2) >= log N with Shannon entropy H in nats (verified: equality for subgroup indicators with N = 12, d = 1, 3, 4: sum 2.484907 = log 12)` |
| 480 | `1a1d3322` | `Rule` | `Renyi entropic uncertainty` | `for orders alpha, beta > 0 with 1/alpha + 1/beta = 2 the Renyi entropies satisfy H_alpha(abs(x)**2) + H_beta(abs(X_u)**2) >= log N for the DFT (Maassen-Uffink with maximal matrix element 1/sqrt(N))` |
| 481 | `7a39802b` | `Rule` | `Support versus entropy` | `H(abs(x)**2) <= log abs(supp x), so the entropic principle implies the Donoho-Stark product bound abs(supp x)*abs(supp X) >= N` |
| 482 | `fe6c5042` | `Rule` | `Robust (approximate support) principle (Donoho-Stark)` | `if x is epsilon_T-concentrated on a set T and X is epsilon_F-concentrated on a set F, with the epsilons measured as fractions of the l2 norm outside the sets, then abs(T)*abs(F) >= N*(1 - epsilon_T - epsilon_F)**2 (from the operator norm sqrt(abs(T)*abs(F)/N) of the time-frequency limiting operator)` |
| 483 | `ebb3b1e6` | `Rule` | `Concentration operator` | `for time set T and frequency set F, the operator P_T*Q_F has norm at most sqrt(abs(T)*abs(F)/N); for contiguous sets the eigenvectors are discrete prolate spheroidal sequences (DPSS, see T13), whose concentration eigenvalues are close to 1 for about 2*N_T*W indices and close to 0 beyond (Slepian 1978)` |


#### P12.C02 Uncertainty for the STFT and the Wigner distribution on Z_N  (leaves 484..486, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 484 | `1adf38f6` | `Rule` | `Magnitude bounds for the full STFT` | `for unit-norm x and g on Z_N the values satisfy abs(V_g x(p, q)) <= 1 (Cauchy-Schwarz) and sum over all N**2 points of abs(V_g x)**2 = N, hence the maximum modulus is at least 1/sqrt(N)` |
| 485 | `a6305267` | `Rule` | `Concentration of the STFT` | `a set Omega of the time-frequency plane carrying a fraction 1 - epsilon of the STFT energy has at least (1 - epsilon)*N points (from abs(V)**2 <= 1 and the total N), so the energy cannot be concentrated on fewer than N points: the phase-space area N is the number of degrees of freedom` |
| 486 | `96d33462` | `Rule` | `Ambiguity function uncertainty` | `sum over the plane of abs(A_x)**2 = N*norm(x)**4 with abs(A_x) <= A_x(0, 0): the ambiguity plane cannot be concentrated in an area smaller than N (the "radar uncertainty principle"): the ambiguity volume is fixed` |


#### P12.C03 Time-frequency lattices in Z_N x Z_N  (leaves 487..494, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 487 | `8b573e05` | `Rule` | `Lattice` | `a subgroup Lambda of Z_N x Z_N; the density relative to the critical density is abs(Lambda)/N (the redundancy); a Gabor frame needs abs(Lambda) >= N and the critical case abs(Lambda) = N` |
| 488 | `c64a7047` | `Rule` | `Counting lattices` | `the number of subgroups of Z_N x Z_N equals sum over divisors a, b of N of gcd(a, b) (verified by brute force for N = 2, 3, 4, 5, 6, 8, 9, 12: 5, 6, 15, 8, 30, 37, 23, 90), p + 3 for a prime p (the trivial group, the whole group and p + 1 lines)` |
| 489 | `0e6ced43` | `Rule` | `Separable lattices` | `aZ_N x bZ_N with a, b dividing N: there are d(N)**2 of them (d the divisor-count function: 4, 4, 9, 4, 16, 16, 9, 36 for N = 2, 3, 4, 5, 6, 8, 9, 12 in the order above), and the other subgroups are non-separable (sheared, quincunx-like)` |
| 490 | `609aa63e` | `Rule` | `Critical-density lattices` | `the number of subgroups of order N (redundancy 1) equals sigma(N), the sum of the divisors of N (verified: 3, 4, 7, 6, 12, 15, 13, 28 for N = 2, 3, 4, 5, 6, 8, 9, 12), and only some of them are of the form aZ x (N/a)Z` |
| 491 | `035d4357` | `Rule` | `Symplectic adjoint lattice` | `Lambda_adj = { mu : p*q' - p'*q = 0 mod N for all (p, q) in Lambda, (p', q') = mu } satisfies abs(Lambda)*abs(Lambda_adj) = N**2 (verified for every subgroup for N up to 12); for aZ x bZ it equals (N/b)Z x (N/a)Z (the adjoint lattice used in the Janssen and Wexler-Raz relations)` |
| 492 | `f1fff67a` | `Rule` | `Janssen representation for an arbitrary lattice` | `sum_(lambda in Lambda) <f, pi(lambda)g>*pi(lambda)g = (abs(Lambda)/N)*sum_(mu in Lambda_adj) <g, pi(mu)g>*pi(mu) f, i.e. S is the redundancy times a sum over the adjoint lattice (verified for separable lattices; the general-lattice form is the standard Weil/Janssen theory)` |
| 493 | `408cbf24` | `Rule` | `Existence of full-spark Gabor frames` | `for prime N almost every window makes the full Gabor system full spark (Lawrence-Pfander-Walnut), so every lattice of redundancy at least 1 is covered` |
| 494 | `f82ea9b3` | `Rule` | `Nyquist density in time-frequency` | `N complex degrees of freedom for N samples; any sampled representation (STFT, Gabor, Wigner) with fewer than N independent complex values cannot be injective, and the full STFT has redundancy N (all N**2 points) while a Gabor system with redundancy r keeps r*N values` |


### Part P13 — COMPUTED TABLES: ZAK FRAME BOUNDS, CHIRP CODES, GRIFFIN-LIM RUNS, FINITE ROTATIONS AND WINDOW CONSTANTS  (leaves 495..570)


#### P13.C01 Critical-sampling Gabor frame bounds from the Zak transform on Z_12 (A = K*min abs(Zg)**2, B = K*max abs(Zg)**2, K*L = 12, time step K with K channels; computed from the finite Zak transform)  (leaves 495..514, 20 leaves)

| ord | key | kind | expression | Frame bounds from the Zak transform |
|---:|:---|:---|:---|:---|
| | | | **delta at 0** | |
| 495 | `dfd5a819` | `Row` | `K=3, L=4 (time step 3, 3 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 3` |
| 496 | `17f15489` | `Row` | `K=4, L=3 (time step 4, 4 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 4` |
| 497 | `924b0616` | `Row` | `K=2, L=6 (time step 2, 2 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 2` |
| 498 | `9199b756` | `Row` | `K=6, L=2 (time step 6, 6 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 6` |
| | | | **constant 1** | |
| 499 | `dfd5a819` | `Row` | `K=3, L=4 (time step 3, 3 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 48` |
| 500 | `17f15489` | `Row` | `K=4, L=3 (time step 4, 4 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 36` |
| 501 | `924b0616` | `Row` | `K=2, L=6 (time step 2, 2 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 72` |
| 502 | `9199b756` | `Row` | `K=6, L=2 (time step 6, 6 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 24` |
| | | | **periodic Hann (length 12)** | |
| 503 | `dfd5a819` | `Row` | `K=3, L=4 (time step 3, 3 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 12` |
| 504 | `17f15489` | `Row` | `K=4, L=3 (time step 4, 4 channels)` | `A = 2.25, B = 9, B/A = 4` |
| 505 | `924b0616` | `Row` | `K=2, L=6 (time step 2, 2 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 18` |
| 506 | `9199b756` | `Row` | `K=6, L=2 (time step 6, 6 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 6` |
| | | | **wrapped Gaussian s=3** | |
| 507 | `dfd5a819` | `Row` | `K=3, L=4 (time step 3, 3 channels)` | `A = 0.618989, B = 3.54102, B/A = 5.72065` |
| 508 | `17f15489` | `Row` | `K=4, L=3 (time step 4, 4 channels)` | `A = 0.245051, B = 4.06028, B/A = 16.5691` |
| 509 | `924b0616` | `Row` | `K=2, L=6 (time step 2, 2 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 4.51534` |
| 510 | `9199b756` | `Row` | `K=6, L=2 (time step 6, 6 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 6.00008` |
| | | | **rectangular of length 4** | |
| 511 | `dfd5a819` | `Row` | `K=3, L=4 (time step 3, 3 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 12` |
| 512 | `17f15489` | `Row` | `K=4, L=3 (time step 4, 4 channels)` | `A = 4, B = 4, B/A = 1` |
| 513 | `924b0616` | `Row` | `K=2, L=6 (time step 2, 2 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 8` |
| 514 | `9199b756` | `Row` | `K=6, L=2 (time step 6, 6 channels)` | `min abs(Zg) = 0: not a frame (A = 0), B = 6` |


#### P13.C02 Zadoff-Chu root sets (all roots u with gcd(u, N) = 1; periodic autocorrelation and cross-correlation computed for every root and every pair)  (leaves 515..522, 8 leaves)

| ord | key | kind | expression | Roots, autocorrelation and cross-correlation magnitudes |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 515 | `3baf8bc9` | `Row` | `N = 7` | `6 roots u with gcd(u, N) = 1 (Euler phi), all with perfect periodic autocorrelation: True; cross-correlation magnitudes over all root pairs: min 2.64575, max 2.64575 (sqrt(N) = 2.64575)` |
| 516 | `44af99f4` | `Row` | `N = 8` | `4 roots u with gcd(u, N) = 1 (Euler phi), all with perfect periodic autocorrelation: True; cross-correlation magnitudes over all root pairs: min 3.15001e-15, max 5.65685 (sqrt(N) = 2.82843)` |
| 517 | `45af9b87` | `Row` | `N = 9` | `6 roots u with gcd(u, N) = 1 (Euler phi), all with perfect periodic autocorrelation: True; cross-correlation magnitudes over all root pairs: min 4.47545e-16, max 5.19615 (sqrt(N) = 3)` |
| 518 | `fa5de90d` | `Row` | `N = 10` | `4 roots u with gcd(u, N) = 1 (Euler phi), all with perfect periodic autocorrelation: True; cross-correlation magnitudes over all root pairs: min 3.44348e-15, max 4.47214 (sqrt(N) = 3.16228)` |
| 519 | `f95de77a` | `Row` | `N = 11` | `10 roots u with gcd(u, N) = 1 (Euler phi), all with perfect periodic autocorrelation: True; cross-correlation magnitudes over all root pairs: min 3.31662, max 3.31662 (sqrt(N) = 3.31662)` |
| 520 | `f85de5e7` | `Row` | `N = 12` | `4 roots u with gcd(u, N) = 1 (Euler phi), all with perfect periodic autocorrelation: True; cross-correlation magnitudes over all root pairs: min 2.44816e-15, max 8.48528 (sqrt(N) = 3.4641)` |
| 521 | `f75de454` | `Row` | `N = 13` | `12 roots u with gcd(u, N) = 1 (Euler phi), all with perfect periodic autocorrelation: True; cross-correlation magnitudes over all root pairs: min 3.60555, max 3.60555 (sqrt(N) = 3.60555)` |
| 522 | `f55de12e` | `Row` | `N = 15` | `8 roots u with gcd(u, N) = 1 (Euler phi), all with perfect periodic autocorrelation: True; cross-correlation magnitudes over all root pairs: min 3.37766e-15, max 8.66025 (sqrt(N) = 3.87298)` |


#### P13.C03 Griffin-Lim runs (random real signal of length N, Hann window, circular STFT with M = N bins, random initial signal; spectral convergence SC = norm(abs(STFT x) - A)/norm(A) of the iterate)  (leaves 523..525, 3 leaves)

| ord | key | kind | expression | Spectral convergence by iteration |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 523 | `22e0d344` | `Row` | `N = 32, hop 16 (overlap 50 percent), Hann, random real target` | `spectral convergence at iterations 1, 5, 10, 20, 40, 60: 0.7047, 0.2109, 0.1345, 0.1027, 0.07845, 0.0501; monotone: True` |
| 524 | `0447100a` | `Row` | `N = 32, hop 8 (overlap 75 percent), Hann, random real target` | `spectral convergence at iterations 1, 5, 10, 20, 40, 60: 0.642, 0.3422, 0.3054, 0.2191, 0.1125, 0.09415; monotone: True` |
| 525 | `46a10bba` | `Row` | `N = 32, hop 4 (overlap 88 percent), Hann, random real target` | `spectral convergence at iterations 1, 5, 10, 20, 40, 60: 0.6529, 0.3154, 0.2478, 0.179, 0.1114, 0.0914; monotone: True` |


#### P13.C04 Finite symplectic and rotation groups (counts by exhaustive enumeration over Z_p)  (leaves 526..532, 7 leaves)

| ord | key | kind | expression | Group orders |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 526 | `1cfdfcbf` | `Row` | `p = 3` | `abs(SL(2, Z_p)) = 24 = p*(p**2 - 1) = 24; rotation group order 4 = p - (-1/p) = 4 (p mod 4 = 3)` |
| 527 | `1afdf999` | `Row` | `p = 5` | `abs(SL(2, Z_p)) = 120 = p*(p**2 - 1) = 120; rotation group order 4 = p - (-1/p) = 4 (p mod 4 = 1)` |
| 528 | `18fdf673` | `Row` | `p = 7` | `abs(SL(2, Z_p)) = 336 = p*(p**2 - 1) = 336; rotation group order 8 = p - (-1/p) = 8 (p mod 4 = 3)` |
| 529 | `9dd9babc` | `Row` | `p = 11` | `abs(SL(2, Z_p)) = 1320 = p*(p**2 - 1) = 1320; rotation group order 12 = p - (-1/p) = 12 (p mod 4 = 3)` |
| 530 | `9fd9bde2` | `Row` | `p = 13` | `abs(SL(2, Z_p)) = 2184 = p*(p**2 - 1) = 2184; rotation group order 12 = p - (-1/p) = 12 (p mod 4 = 1)` |
| 531 | `9bd9b796` | `Row` | `p = 17` | `abs(SL(2, Z_p)) = 4896 = p*(p**2 - 1) = 4896; rotation group order 16 = p - (-1/p) = 16 (p mod 4 = 1)` |
| 532 | `a5d9c754` | `Row` | `p = 19` | `abs(SL(2, Z_p)) = 6840 = p*(p**2 - 1) = 6840; rotation group order 20 = p - (-1/p) = 20 (p mod 4 = 3)` |


#### P13.C05 Cosine-sum window constants (computed from the coefficients)  (leaves 533..539, 7 leaves)

| ord | key | kind | expression | Constants |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 533 | `7a47235b` | `Row` | `rectangular` | `coherent gain a0 = 1, mean square = a0**2 + (1/2)*sum a_h**2 = 1, ENBW = mean square/a0**2 = 1 bins` |
| 534 | `4ee68afe` | `Row` | `Hann` | `coherent gain a0 = 0.5, mean square = a0**2 + (1/2)*sum a_h**2 = 0.375, ENBW = mean square/a0**2 = 1.5 bins` |
| 535 | `8b2f0738` | `Row` | `Hamming` | `coherent gain a0 = 0.54, mean square = a0**2 + (1/2)*sum a_h**2 = 0.3974, ENBW = mean square/a0**2 = 1.36283 bins` |
| 536 | `f68ef890` | `Row` | `Blackman` | `coherent gain a0 = 0.42, mean square = a0**2 + (1/2)*sum a_h**2 = 0.3046, ENBW = mean square/a0**2 = 1.72676 bins` |
| 537 | `2c54c9be` | `Row` | `Nuttall 4-term` | `coherent gain a0 = 0.355768, mean square = a0**2 + (1/2)*sum a_h**2 = 0.255829, ENBW = mean square/a0**2 = 2.02123 bins` |
| 538 | `ce2b70f9` | `Row` | `Blackman-Harris 4-term` | `coherent gain a0 = 0.35875, mean square = a0**2 + (1/2)*sum a_h**2 = 0.257963, ENBW = mean square/a0**2 = 2.00435 bins` |
| 539 | `f445ec48` | `Row` | `flat-top 5-term` | `coherent gain a0 = 0.215579, mean square = a0**2 + (1/2)*sum a_h**2 = 0.17522, ENBW = mean square/a0**2 = 3.77025 bins` |


#### P13.C06 STFT frame counts (without padding floor((L - L_w)/a) + 1 and with centred padding floor(L/a) + 1)  (leaves 540..546, 7 leaves)

| ord | key | kind | expression | Frame counts |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 540 | `f66f8b4f` | `Row` | `signal 1000, window 256, hop 128` | `6 frames without padding, 8 frames with centred padding (floor(L/a) + 1)` |
| 541 | `0d9cff34` | `Row` | `signal 1000, window 256, hop 64` | `12 frames without padding, 16 frames with centred padding (floor(L/a) + 1)` |
| 542 | `28acc797` | `Row` | `signal 1024, window 1024, hop 256` | `1 frames without padding, 5 frames with centred padding (floor(L/a) + 1)` |
| 543 | `b2681cda` | `Row` | `signal 48000, window 1024, hop 256` | `184 frames without padding, 188 frames with centred padding (floor(L/a) + 1)` |
| 544 | `974db8ac` | `Row` | `signal 48000, window 2048, hop 512` | `90 frames without padding, 94 frames with centred padding (floor(L/a) + 1)` |
| 545 | `98f169b3` | `Row` | `signal 100, window 128, hop 32` | `0 frames without padding, 4 frames with centred padding (floor(L/a) + 1)` |
| 546 | `6e6d3e3b` | `Row` | `signal 44100, window 2048, hop 512` | `83 frames without padding, 87 frames with centred padding (floor(L/a) + 1)` |


#### P13.C07 More critical-sampling Gabor frame bounds from the Zak transform on Z_12 (same convention; computed; unimodular chirp windows give tight frames at these lattices)  (leaves 547..570, 24 leaves)

| ord | key | kind | expression | Frame bounds from the Zak transform |
|---:|:---|:---|:---|:---|
| | | | **rectangular of length 6** | |
| 547 | `dfd5a819` | `Row` | `K=3, L=4 (time step 3, 3 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 12` |
| 548 | `17f15489` | `Row` | `K=4, L=3 (time step 4, 4 channels)` | `A = 4, B = 16, B/A = 4` |
| 549 | `924b0616` | `Row` | `K=2, L=6 (time step 2, 2 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 18` |
| 550 | `9199b756` | `Row` | `K=6, L=2 (time step 6, 6 channels)` | `A = 6, B = 6, B/A = 1` |
| | | | **triangular (hat) of length 8, B-spline degree 1 with a = 4** | |
| 551 | `dfd5a819` | `Row` | `K=3, L=4 (time step 3, 3 channels)` | `A = 0.1875, B = 6.75, B/A = 36` |
| 552 | `17f15489` | `Row` | `K=4, L=3 (time step 4, 4 channels)` | `A = 1, B = 4, B/A = 4` |
| 553 | `924b0616` | `Row` | `K=2, L=6 (time step 2, 2 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 8` |
| 554 | `9199b756` | `Row` | `K=6, L=2 (time step 6, 6 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 6` |
| | | | **wrapped Gaussian s=2** | |
| 555 | `dfd5a819` | `Row` | `K=3, L=4 (time step 3, 3 channels)` | `A = 0.511015, B = 3.01023, B/A = 5.89068` |
| 556 | `17f15489` | `Row` | `K=4, L=3 (time step 4, 4 channels)` | `A = 0.00746977, B = 4.00006, B/A = 535.499` |
| 557 | `924b0616` | `Row` | `K=2, L=6 (time step 2, 2 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 2.36068` |
| 558 | `9199b756` | `Row` | `K=6, L=2 (time step 6, 6 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 6` |
| | | | **alternating signs (-1)**n** | |
| 559 | `dfd5a819` | `Row` | `K=3, L=4 (time step 3, 3 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 48` |
| 560 | `17f15489` | `Row` | `K=4, L=3 (time step 4, 4 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 36` |
| 561 | `924b0616` | `Row` | `K=2, L=6 (time step 2, 2 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 72` |
| 562 | `9199b756` | `Row` | `K=6, L=2 (time step 6, 6 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 24` |
| | | | **chirp exp(i*pi*n**2/12) (unimodular)** | |
| 563 | `dfd5a819` | `Row` | `K=3, L=4 (time step 3, 3 channels)` | `A = 12, B = 12, B/A = 1` |
| 564 | `17f15489` | `Row` | `K=4, L=3 (time step 4, 4 channels)` | `A = 12, B = 12, B/A = 1` |
| 565 | `924b0616` | `Row` | `K=2, L=6 (time step 2, 2 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 24` |
| 566 | `9199b756` | `Row` | `K=6, L=2 (time step 6, 6 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 24` |
| | | | **Zadoff-Chu length 12 root 1: exp(-i*pi*n**2/12)** | |
| 567 | `dfd5a819` | `Row` | `K=3, L=4 (time step 3, 3 channels)` | `A = 12, B = 12, B/A = 1` |
| 568 | `17f15489` | `Row` | `K=4, L=3 (time step 4, 4 channels)` | `A = 12, B = 12, B/A = 1` |
| 569 | `924b0616` | `Row` | `K=2, L=6 (time step 2, 2 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 24` |
| 570 | `9199b756` | `Row` | `K=6, L=2 (time step 6, 6 channels)` | `min abs(Zg) = 0 (numerically): not a frame (A = 0), B = 24` |


### Part P14 — AXES, UNITS, SCALINGS AND CLOSED FORMS FOR TEST SIGNALS  (leaves 571..591)


#### P14.C01 Axes, units and amplitude scalings  (leaves 571..580, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 571 | `3d8de72b` | `Rule` | `Frequency axis of an M-point STFT` | `bin l corresponds to the digital frequency l/M cycles per sample, w_l = 2*pi*l/M rad/sample and f_l = l*fs/M Hz for l = 0..M-1; the bins l > M/2 are the negative frequencies (l - M)*fs/M, and the centred (fftshift) axis runs from -fs/2 (M even: bin -M/2) to fs/2 - fs/M` |
| 572 | `499c4e63` | `Rule` | `Time axis of an STFT frame` | `for a frame starting at sample k*a with window length L the frame centre is at (k*a + (L - 1)/2)/fs seconds; STFT definitions with window-centred indexing place frame k at k*a/fs` |
| 573 | `1e2b976b` | `Rule` | `Amplitude of a bin-centred tone` | `for x[n] = A*cos(2*pi*l0*n/M + phi) and a window w on M samples the unnormalised bin value is A*sum_n w[n]/2 in magnitude at l0 and M - l0, so the amplitude estimate is 2*abs(V)/sum_n w[n] (coherent-gain correction), exact for a bin-centred tone` |
| 574 | `7feee757` | `Rule` | `Power spectral density scaling of a periodogram frame` | `PSD[l] = abs(V[k, l])**2/(fs*sum_n w[n]**2) (units power per Hz), one-sided values doubled except DC and Nyquist, so that the sum of PSD[l]*fs/M over all bins equals the mean power of the windowed frame` |
| 575 | `02b11bbd` | `Rule` | `Power spectrum (line) scaling` | `abs(V)**2/(sum_n w[n])**2 reads the power of a stationary tone correctly (A**2/4 per sideband bin for a real tone, A**2/2 one-sided), whereas density scaling reads broadband noise correctly` |
| 576 | `fb748e4a` | `Rule` | `Orthonormal (unitary) scaling` | `V/sqrt(M) gives sum_l abs(V[k, l])**2/M = sum_n abs(x[k*a + n]*w[n])**2 (Parseval per frame); the full STFT with a = 1 on Z_N and unitary DFT then satisfies the tight-frame identity sum abs(V)**2 = norm(x)**2*norm(g)**2 for N channels` |
| 577 | `c9d48a8f` | `Rule` | `Window normalisation` | `unit sum (sum w = 1, amplitude reading), unit energy (sum w**2 = 1, noise reading) or unit maximum; the STFT of a stationary signal scales linearly with the window, so any comparison across windows requires the normalisation stated` |
| 578 | `ed29a7a5` | `Rule` | `Time shift of the signal by s samples` | `the absolute-phase STFT row is delayed by s/a frames (when s is a multiple of a) and multiplied by exp(-i*w*s) in the continuous-frequency variable; magnitudes and the spectrogram are only translated in time (verified on Z_N through covariance)` |
| 579 | `a39d536a` | `Rule` | `Decibel conversions` | `power ratio 10*log10, amplitude ratio 20*log10; the spectrogram dynamic range displayed (60 to 100 dB) must not exceed the window sidelobe floor (Hann -31.5 dB first sidelobe, 18 dB per octave decay)` |
| 580 | `143e21e5` | `Rule` | `Conjugate symmetry and storage` | `for real x and real w, V[k, M - l] = conj(V[k, l]) (verified in the definition by index substitution), so a one-sided array of floor(M/2) + 1 bins per frame stores the transform; the inverse transform reconstructs the full frame by the Hermitian extension` |


#### P14.C02 Closed forms for the spectrogram of standard test signals (window DTFT G, w centred in the frame)  (leaves 581..591, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 581 | `35bf716e` | `Rule` | `Amplitude-modulated tone` | `x[n] = (1 + m*cos(Om*n))*cos(w0*n) has the line spectrum of a carrier at +-w0 with amplitude 1 and two sidebands at +-(w0 +- Om) with amplitude m/2 each; its spectrogram shows three ridges if the window main lobe is narrower than Om and a single beating ridge otherwise (window duration shorter than 2*pi/Om)` |
| 582 | `ee3e42c2` | `Rule` | `Frequency-modulated tone (Jacobi-Anger)` | `x[n] = cos(w0*n + beta*sin(Om*n)) = sum_k J_k(beta)*cos((w0 + k*Om)*n), a line spectrum with sidebands of amplitude J_k(beta) (Bessel functions); the spectrogram follows the instantaneous frequency w0 + beta*Om*cos(Om*n) when the window is short compared with 1/Om and resolves the sidebands when it is long` |
| 583 | `0de4f5ac` | `Rule` | `Carson bandwidth` | `about 98 percent of the power of the FM tone lies within 2*(beta + 1)*Om (Carson's rule), the sideband count with J_k(beta) above 1 percent being about beta + 1 to beta + 2` |
| 584 | `b9d35758` | `Rule` | `Two-tone beating` | `cos(w1*n) + cos(w2*n) = 2*cos((w2 - w1)*n/2)*cos((w1 + w2)*n/2), the spectrogram with a window shorter than 4*pi/abs(w2 - w1) shows a single ridge at (w1 + w2)/2 whose amplitude beats, with a longer window two ridges (resolution requires the Hann main-lobe half-width to be below abs(w2 - w1)/2)` |
| 585 | `8079a555` | `Rule` | `Tone burst` | `a gated tone of duration T has a spectrogram with the energy spread in frequency by about 2*pi/T and in time by the window duration, the sum of the two spreads being the Heisenberg trade-off` |
| 586 | `16fdbe3d` | `Rule` | `Step edge and click` | `a step has spectrogram magnitude decaying as 1/abs(w - w_ridge) away from DC at the time of the step (the 1/f spectrum of a discontinuity), an impulse a flat vertical line` |
| 587 | `80a5835a` | `Rule` | `Sum rule over frequency` | `sum_l V[k, l]*exp(2*pi*i*l*n/M)/M = x[k*a + n]*w[n] for the frame-local STFT (inverse DFT of a frame, verified identity above), so the time-domain frame is recovered exactly by one inverse FFT per frame` |
| 588 | `f2b425b9` | `Rule` | `Sum rule over time (continuous frequency)` | `sum_m V_g x(m, w) = conj(sum_n g[n])*X(w), i.e. the time marginal of the complex STFT is the DTFT scaled by the window DC value (verified on Z_N as the marginal over time shifts)` |
| 589 | `9eb6f9c8` | `Rule` | `Wigner distribution of a Gaussian` | `x[n] = exp(-n**2/(2*sigma**2)) gives W(n, w) = 2*sigma*sqrt(pi)*exp(-n**2/sigma**2)*sum_k exp(-sigma**2*(w - pi*k)**2) (the beta = 0 case of the chirplet WVD, verified), a positive Gaussian blob with time spread sigma/sqrt(2) and frequency spread 1/(sqrt(2)*sigma)` |
| 590 | `9ef57043` | `Rule` | `Wigner distribution of a tone burst of unit amplitude on [-T, T]` | `W(n, w) = 2*sin((2*(T - abs(n)) + 1)*w)/sin(w) for abs(n) <= T (the sum of e**(-2*i*w*m) over the admissible lags m with abs(n + m) <= T and abs(n - m) <= T, i.e. abs(m) <= T - abs(n)), a Dirichlet kernel whose width shrinks as the tone is cut at the edges` |
| 591 | `a5fae65e` | `Rule` | `Wigner distribution of a complex amplitude-modulated tone` | `x[n] = a[n]*exp(i*w0*n) gives W_x(n, w) = W_a(n, w - w0) (frequency covariance: the WVD of the envelope shifted to the carrier); a real signal a[n]*cos(w0*n) adds the cross terms between its positive- and negative-frequency parts, located midway at w = 0 and w = pi/2-type alias positions of the pi-periodic DT-WVD` |


### Part P15 — STFT IDENTITIES, WORKED EXAMPLES AND CONTINUOUS REFERENCE RESULTS  (leaves 592..626)


#### P15.C01 Algebraic identities of the STFT on Z_N (V_g x(p, q) = sum_n x[n]*conj(g[n - p])*exp(-2*pi*i*q*n/N); all verified numerically on Z_7 unless marked)  (leaves 592..605, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 592 | `b110859c` | `Rule` | `Linearity` | `V_g is linear in x and antilinear in g: V_(a*g + b*h) x = conj(a)*V_g x + conj(b)*V_h x` |
| 593 | `ab049234` | `Rule` | `Conjugation` | `V_(conj g) conj(x) (p, q) = conj(V_g x(p, -q))` |
| 594 | `f6dc0f6f` | `Rule` | `Reversal` | `with (R x)[n] = x[-n], V_(R g) (R x)(p, q) = V_g x(-p, -q)` |
| 595 | `8a218daf` | `Rule` | `Window shift` | `V_(T_r g) x (p, q) = V_g x(p + r, q) (shifting the window by r is shifting the analysis time by -r)` |
| 596 | `f72b2d13` | `Rule` | `Window modulation` | `V_(M_s g) x (p, q) = exp(2*pi*i*s*p/N)*V_g x(p, q + s) (modulating the window by M_s shifts the frequency of the analysis by s with the phase factor shown)` |
| 597 | `88256d01` | `Rule` | `Delta window` | `V_(delta_0) x (p, q) = x[p]*exp(-2*pi*i*p*q/N) (the STFT with an impulse window samples the signal)` |
| 598 | `95bf595d` | `Rule` | `Constant window` | `V_1 x (p, q) = X[q] for every p (the STFT with the all-ones window is the DFT at every time shift)` |
| 599 | `ffe544be` | `Rule` | `Window-signal symmetry` | `abs(V_g x(p, q)) = abs(V_x g(-p, -q)) (the roles of signal and window can be exchanged up to reflection)` |
| 600 | `a938c5cd` | `Rule` | `Parseval over frequency` | `sum_q abs(V_g x(p, q))**2 = N*sum_n abs(x[n])**2*abs(g[n - p])**2 for every p (the windowed-frame energy)` |
| 601 | `962937cd` | `Rule` | `Parseval over time shifts` | `sum_p abs(V_g x(p, q))**2 = (1/N)*sum_k abs(X[k + q])**2*abs(G[k])**2 (the cross-correlation theorem: the frequency-band energy)` |
| 602 | `f7e4e3d6` | `Rule` | `Frequency-domain form` | `V_g x(p, q) = (1/N)*sum_k X[k]*conj(G[k - q])*exp(2*pi*i*p*(k - q)/N) (the STFT as the inverse DFT of the spectrum windowed by the shifted conjugate window spectrum)` |
| 603 | `413ac2a8` | `Rule` | `Self-STFT and the ambiguity function` | `V_x x (p, q) = exp(-2*pi*i*p*q/N)*A_x(p, q) with A_x the ambiguity function of this catalog` |
| 604 | `63eca066` | `Rule` | `Real signals` | `for real x and real g, V_g x(p, -q) = conj(V_g x(p, q)), the one-sided half-plane contains all the information` |
| 605 | `ee4ca868` | `Rule` | `Covariance` | `V_g (T_r M_s x) (p, q) = exp(-2*pi*i*r*q/N)*V_g x(p - r, q - s) (shift r applied after modulation s; verified), so the spectrogram translates exactly: S_g(T_r M_s x)(p, q) = S_g x(p - r, q - s)` |


#### P15.C02 Worked examples (computed)  (leaves 606..616, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Exact examples on small Z_N** | |
| 606 | `8fbb7ae7` | `Row` | `WVD of x = (1, 2, 0, -1, 1) on Z_5, row n = 0` | `(5, -2.2361, 2.2361, 2.2361, -2.2361), row sum 5 = 5*x[0]**2` |
| 607 | `8da63af6` | `Row` | `WVD of the same x, row n = 1` | `(2, 3.382, 5.618, 5.618, 3.382), row sum 20 = 5*x[1]**2` |
| 608 | `8ca63963` | `Row` | `WVD of the same x, row n = 2` | `(-2, 3.8541, -2.8541, -2.8541, 3.8541), row sum 0 = 5*x[2]**2 (negative values occur)` |
| 609 | `8ba637d0` | `Row` | `WVD of the same x, row n = 3` | `(5, 2.2361, -2.2361, -2.2361, 2.2361), row sum 5` |
| 610 | `92a642d5` | `Row` | `WVD of the same x, row n = 4` | `(-1, 2.618, 0.382, 0.382, 2.618), row sum 5` |
| 611 | `be775ca8` | `Row` | `WVD of the same x, column sums over n` | `(9, 9.8541, 3.1459, 3.1459, 9.8541) = abs(X[k])**2 (the frequency marginal)` |
| 612 | `845f2dd6` | `Row` | `WVD line of the chirp exp(2*pi*i*2*n**2/7)` | `k = 2*c*n mod 7 = 0, 4, 1, 5, 2, 6, 3 for n = 0..6` |
| 613 | `be4782af` | `Row` | `DFRFT (N = 8, Candan) first column magnitudes at order 0.25` | `0.8083, 0.3893, 0.1372, 0.0487, 0.0327, 0.0487, 0.1372, 0.3893 (peak at index 0, an impulse spread by the quarter rotation)` |
| 614 | `da15b048` | `Row` | `DFRFT first column magnitudes at order 0.5` | `0.4515, 0.5013, 0.3299, 0.1684, 0.1385, 0.1684, 0.3299, 0.5013 (peak 0.5385 elsewhere in the matrix)` |
| 615 | `d1295841` | `Row` | `DFRFT first column magnitudes at order 0.75` | `0.335, 0.4043, 0.3882, 0.2995, 0.2827, 0.2995, 0.3882, 0.4043 (approaching the flat 1/sqrt(8) = 0.3536 of the DFT)` |
| 616 | `dc4adc9f` | `Row` | `DFRFT first column magnitudes at order 1.5` | `identical to those of order 0.5 (verified): F^(2 - a) = conj(F^a)*P since F^(-a) = conj(F^a) and F^2 = P, and P fixes index 0` |


#### P15.C03 Continuous reference results used throughout (standard)  (leaves 617..626, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 617 | `a1670019` | `Rule` | `Continuous STFT inversion and energy` | `with V_g f(x, w) = integral f(t)*conj(g(t - x))*e**(-i*w*t) dt, the energy identity (1/(2*pi))*integral integral abs(V_g f)**2 dx dw = norm(f)**2*norm(g)**2 and the reconstruction f = (1/(2*pi*norm(g)**2)) integral integral V_g f(x, w)*g(t - x)*e**(i*w*t) dx dw hold for f, g in L2(R)` |
| 618 | `9ce0071e` | `Rule` | `Bargmann transform view` | `for the Gaussian window the STFT, after multiplication by exp(pi*abs(z)**2/2) (in unit conventions), is an entire function of z = x + i*w of order 2 (Bargmann-Fock space), so the spectrogram zeros are the zeros of an analytic function and determine the signal up to a constant` |
| 619 | `a3ac57bd` | `Rule` | `Zeros of the spectrogram of white noise` | `for the Gaussian window and complex white noise the zeros of the spectrogram form a point process with intensity 1 per unit time-frequency area in the normalised convention (Flandrin 2015, from the literature), and signal components appear as holes in the zero pattern` |
| 620 | `f91aed88` | `Rule` | `Wigner distributions of Hermite functions` | `W_(h_n)(x, p) = ((-1)**n/pi)*exp(-(x**2 + p**2))*L_n(2*(x**2 + p**2)) with Laguerre polynomials L_n, rotationally symmetric in the (x, p)-plane, consistent with the FRFT acting by rotation` |
| 621 | `71ccb094` | `Rule` | `Uncertainty in the continuous setting` | `sigma_t*sigma_w >= 1/2 with equality only for chirped Gaussians; Kupfmueller's relation delta_t*delta_f >= 1/(4*pi) for equivalent-width definitions; a pure sinusoid and an impulse show the two extremes` |
| 622 | `fbf4d459` | `Rule` | `Gabor 1946 expansion` | `the Gaussian atoms with a*b = 1 (critical density) span L2(R) in the sense of a total set but the expansion is unstable (Bastiaans coefficients with the dual window singular at the Zak zero: Z g has a zero), consistent with Balian-Low` |
| 623 | `c320d210` | `Rule` | `Janssen representation (continuous)` | `S = (1/(a*b))*sum over the adjoint lattice (m/b, n/a) of <g, M_(m/b) T_(n/a) g>*M_(m/b)*T_(n/a), and the Wexler-Raz relation <gamma, M_(m/b) T_(n/a) g> = a*b*delta_(m, 0)*delta_(n, 0) characterises dual windows; the finite catalog above are the discrete versions` |
| 624 | `511e0440` | `Rule` | `Hudson's theorem and the Wigner distribution` | `the WVD of f is nonnegative iff f(t) = exp(-a*t**2 + b*t + c) with Re(a) > 0 (generalised Gaussian), and then W is a Gaussian ridge; sums of two such functions give negative regions` |
| 625 | `5808311c` | `Rule` | `Cohen's class` | `every time-frequency distribution covariant under shifts and quadratic in the signal is the convolution of the WVD with a tempered distribution (Cohen 1966); the Cohen kernel in the ambiguity plane is its Fourier transform` |
| 626 | `5df867cb` | `Rule` | `Moyal's formula` | `integral integral W_f*conj(W_g) dt dw = (2*pi)*abs(<f, g>)**2 in the convention W_f(t, w) = integral f(t + s/2)*conj(f(t - s/2))*e**(-i*w*s) ds, the continuous version of the discrete Moyal identity (N*abs(<x, y>)**2 on Z_N)` |


### Part P16 — SAMPLING OF THE STFT, DEFINITION COMPARISONS, MULTITAPER AND PARAMETRIC ALTERNATIVES  (leaves 627..652)


#### P16.C01 Sampling of the STFT in time and frequency (when is a sampled STFT faithful)  (leaves 627..632, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 627 | `b7406c60` | `Rule` | `STFT as lowpass-filtered demodulated signal: for fixed bin l the sequence k` | `V(k, l) is the output of the filter conj(g[-n]) applied to x[n]*exp(-i*w_l*n), so in time it is bandlimited to the bandwidth of the window; sampling it at hop a avoids aliasing of the time variable iff the one-sided window bandwidth is below 1/(2*a) cycles per sample` |
| 628 | `3ee91d53` | `Rule` | `Hop limit from the main lobe` | `a Hann or Hamming window of length L has one-sided main-lobe half-width 2/L cycles per sample, so the hop must satisfy a <= L/4 (75 percent overlap) for the main lobe to be free of time aliasing; Blackman (3/L) requires a <= L/6, rectangular (1/L) a <= L/2 but with slowly decaying sidelobes that alias at any hop` |
| 629 | `7c2f7ce7` | `Rule` | `Frequency sampling requirement` | `the M frequency samples of the STFT of a window of length L determine the frame without time aliasing iff M >= L (verified: for M < L the frame is folded modulo M); the Nyquist rule in the dual variable` |
| 630 | `e87531db` | `Rule` | `Critical STFT sampling of a signal band` | `a nonredundant analysis needs M/a = 1 (M channels, hop a), which for a window of length L > M forces the frame to be folded and the filter bank to be paraunitary rather than a plain windowed DFT` |
| 631 | `eae1926a` | `Rule` | `Time-frequency area per coefficient` | `each sample of the STFT lattice (a, 2*pi/M) occupies the area 2*pi*a/M of the phase plane, so a/M = 1 samples at the Nyquist density of one coefficient per degree of freedom; a/M < 1 is oversampling by M/a` |
| 632 | `e1c15dc9` | `Rule` | `Redundancy and denoising` | `oversampling by r = M/a makes the STFT a frame whose range is an N-dimensional subspace of C**(r*N); a perturbation of the coefficients is attenuated by the projection by about 1/r in energy, the basis of consistency-based denoising` |


#### P16.C02 Comparison of discrete fractional Fourier transform definitions (properties as established above)  (leaves 633..638, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Definition and its properties** | |
| 633 | `b973942a` | `Row` | `Eigenvector-based, commuting matrix S (Candan-Kutay-Ozaktas)` | `unitary yes, index additive yes, F^1 = DFT yes, F^2 = reversal yes, approximates the continuous FRFT yes (Hermite-like vectors for orders below N/2), fast O(N*log N) algorithm no (O(N**2) per vector)` |
| 634 | `9cc1b841` | `Row` | `Eigenvector-based, Gram-Schmidt or Procrustes (Pei-Yeh)` | `unitary yes, index additive yes, F^1 = DFT yes, approximates the continuous FRFT yes, no fast algorithm; the orthonormalisation step makes the eigenvectors depend on the generator` |
| 635 | `98d8aaff` | `Row` | `Weighted combination of F^0..F^3 (Santhanam-McClellan)` | `unitary yes (verified), index additive yes (verified), F^1 = DFT yes, approximates the continuous FRFT no, fast yes (one FFT)` |
| 636 | `df7dbdaf` | `Row` | `Sampling-based with chirp decomposition (Ozaktas et al.)` | `unitary approximately, index additive approximately, F^1 equal to the DFT up to scaling, approximates the continuous FRFT yes, fast O(N*log N) yes` |
| 637 | `86d9cc0c` | `Row` | `Naive sampling of the continuous kernel (spacing 1/sqrt(N))` | `unitary only at alpha = pi/2 (deviation 1.0 at pi/4 for N = 16, verified), index additive no, F^1 = DFT yes, approximates the continuous FRFT poorly, O(N**2)` |
| 638 | `3cf5ef89` | `Row` | `Finite (Weil) rotations on Z_p` | `exactly unitary and index additive up to a phase, orders from a finite cyclic group of order p - (-1/p), no continuous order, exact covariance of the finite WVD` |


#### P16.C03 Multitaper and Slepian-window time-frequency estimation  (leaves 639..643, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 639 | `48dd7f04` | `Rule` | `DPSS tapers` | `the Slepian sequences v_k (time-limited to N samples, concentrated in abs(w) < W) are the eigenvectors of the Toeplitz matrix sin(2*pi*W*(m - n))/(pi*(m - n)); the first about 2*N*W of them have eigenvalues near 1 and form the orthogonal multitaper basis (Slepian 1978, Thomson 1982; pointer T13)` |
| 640 | `6295cbe4` | `Rule` | `Thomson multitaper estimate` | `S_mt(w) = (1/K)*sum_(k=0..K-1) abs(sum_n v_k[n]*x[n]*exp(-i*w*n))**2 (optionally weighted by the eigenvalues) with K <= 2*N*W - 1 tapers: the variance is about 1/K of a single periodogram at the cost of a bandwidth 2*W (bias-variance trade-off set by N*W)` |
| 641 | `9b4d5a39` | `Rule` | `Multitaper spectrogram` | `apply the K tapers frame by frame with the frame length L and the half-bandwidth W in the product L*W, averaging the K spectrograms; the time-frequency resolution cell is L by 2*W with the variance reduced by K` |
| 642 | `596efbdd` | `Rule` | `Hermite-window multitaper` | `the Hermite functions h_k (eigenfunctions of the FRFT) are the natural tapers for time-frequency localisation in the Wigner picture; the spectrogram average over the first K Hermite windows weighted by suitable coefficients approximates the Wigner distribution smoothed by a disk (Bayram-Baraniuk)` |
| 643 | `a30b5399` | `Rule` | `Window concentration of a Gaussian` | `the standard deviation of a Gaussian in time sigma and in frequency 1/(2*sigma) (with spreads defined on the energy abs(g)**2 and abs(G)**2 these are sigma/sqrt(2) and 1/(sqrt(2)*sigma)), the minimum-product pair (Gabor limit)` |


#### P16.C04 Parametric alternatives when the window resolution is insufficient  (leaves 644..647, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 644 | `deb2911c` | `Rule` | `Cramer-Rao bound for a single complex tone` | `the variance of any unbiased estimator of w from N samples of A*exp(i*(w*n + phi)) in complex white noise of variance sigma**2 is at least 6*sigma**2/(A**2*N*(N**2 - 1)) (Rife-Boorstyn), verified from the Fisher information (2*A**2/sigma**2)*(sum n**2 - (sum n)**2/N) at N = 16, sigma = 0.5, A = 1 (0.000367647 on both sides); the DFT resolution 2*pi/N is a lower bound only for separation, not for estimation of an isolated tone` |
| 645 | `fac659df` | `Rule` | `Hankel rank of exponentials` | `the Hankel matrix of K noiseless complex exponentials has rank exactly K (verified for K = 1..4 on a 13 by 12 Hankel matrix), the basis of subspace methods: MUSIC uses the noise subspace orthogonal to the K steering vectors and ESPRIT uses the rotational invariance of the signal subspace, both resolving tones closer than the DFT resolution at sufficiently high signal-to-noise ratio` |
| 646 | `877263af` | `Rule` | `Frame-wise parametric time-frequency analysis` | `apply ESPRIT or matrix pencil to short overlapping frames of length L (needs L > 2*K), giving frequencies with sub-bin accuracy, at O(L**3) or O(L*K**2) per frame, and track the frequencies between frames (the parametric analogue of the spectrogram)` |
| 647 | `cd3bcb11` | `Rule` | `Singular spectrum analysis` | `the SVD of the trajectory (Hankel) matrix of a signal separates trends and oscillations with data-adaptive bases; the frequency-localised eigenvectors serve as a data-driven alternative to fixed Gabor atoms` |


#### P16.C05 STFT-domain processing (applications at definition level)  (leaves 648..652, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 648 | `893c6ae1` | `Rule` | `Time-frequency masking` | `modify V by a mask m[k, l] and synthesise with the LS-ISTFT (a Gabor multiplier with symbol m); the ideal binary mask keeps bins whose target-to-interference ratio exceeds a threshold, the Wiener mask m = S_target/(S_target + S_noise) minimises the mean square error for known spectra` |
| 649 | `4d240305` | `Rule` | `Spectral subtraction` | `abs(V_hat)**2 = max(abs(V)**2 - alpha*N_est, beta*abs(V)**2) with a noise power estimate N_est, over-subtraction alpha >= 1 and spectral floor beta, the phase of the noisy STFT retained; a nonlinear modification whose output generally leaves the range of the STFT (the consistency loss of the ISTFT)` |
| 650 | `31a249c4` | `Rule` | `Decision-directed a priori SNR (Ephraim-Malah)` | `xi[k, l] = a*abs(S_hat[k - 1, l])**2/N_est + (1 - a)*max(gamma[k, l] - 1, 0) with a about 0.98 and posterior SNR gamma = abs(V)**2/N_est, driving the MMSE short-time spectral amplitude gain G = (sqrt(pi)/2)*sqrt(v)/gamma*exp(-v/2)*((1 + v)*I0(v/2) + v*I1(v/2)), v = xi*gamma/(1 + xi) (stated from memory)` |
| 651 | `f436fb05` | `Rule` | `Musical noise` | `isolated spectrogram peaks left by thresholding produce tonal artefacts; smoothing of the gain over time and frequency or social-sparsity shrinkage reduces them` |
| 652 | `9fb69a24` | `Rule` | `Time-varying filtering and resampling in the time-frequency plane` | `warping the time axis by the instantaneous frequency (order tracking) turns a nonstationary harmonic signal into a stationary one so that a plain DFT resolves the harmonics; the unwarped version is a chirp that a standard STFT smears` |


### Part P17 — GAUSSIAN WINDOWS ON Z_N, FRAME INVARIANCES AND FURTHER GABOR AND S-TRANSFORM FACTS  (leaves 653..672)


#### P17.C01 Gaussian windows and the DFT  (leaves 653..656, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 653 | `ee7b3954` | `Rule` | `Wrapped Gaussian eigenvector` | `g[n] = sum_(t in Z) exp(-pi*(n + t*N)**2/N) satisfies DFT(g) = sqrt(N)*g exactly (Poisson summation; verified for N = 16), so the periodised Gaussian of width sqrt(N) is an eigenvector of the unitary DFT with eigenvalue 1, the discrete Hermite function of order 0` |
| 654 | `ed3a8a4c` | `Rule` | `Wrapped Gaussian of general width` | `g_s[n] = sum_t exp(-pi*((n + t*N)/s)**2) has DFT s*g_(N/s) (verified for N = 16, s = 2, 3, 5): the DFT of a wrapped Gaussian of width s is a wrapped Gaussian of width N/s, the discrete scaling property of the Gaussian` |
| 655 | `0398a930` | `Rule` | `Self-dual lattice and Gaussian` | `for N = a*M with a = M = sqrt(N) the lattice of time step a and M channels is symmetric under the exchange of time and frequency, and the wrapped Gaussian of width sqrt(N) (a DFT eigenvector, above) is mapped to itself, so its frame operator and its dual are symmetric under the DFT` |
| 656 | `5fcd383f` | `Rule` | `Gaussian windows and the continuous limit` | `the wrapped Gaussian reproduces the continuous Gabor Gaussian frame behaviour (A and B close to the redundancy times the window energy) when the window width is well inside the period; the table of condition numbers (27.9, 4.80, 1.41 for redundancies 3, 4, 6) shows the typical improvement with redundancy for s = 5 on Z_24` |


#### P17.C02 Invariances of Gabor frames (all verified on Z_12 with a = 3, M = 6)  (leaves 657..662, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 657 | `a1fbab7e` | `Rule` | `Frame bounds invariant under time-frequency shifts of the window` | `the frame operator of pi(z)g equals pi(z)*S_g*pi(z)^H for every z in Z_N x Z_N, so A and B are unchanged (verified to 1e-14) while the dual window becomes pi(z)*gamma` |
| 658 | `dabc5e42` | `Rule` | `Window shifted by a lattice point` | `T_a g and M_(N/M) g generate exactly the same frame operator as g (verified), because the lattice is a group and shifting the window by a lattice point permutes the atoms` |
| 659 | `d0d75d62` | `Rule` | `Scaling` | `S_(c*g) = abs(c)**2*S_g for a complex constant c (verified for c = 3), so A and B scale by abs(c)**2 and the condition number B/A is scale invariant` |
| 660 | `36b093fe` | `Rule` | `Rectangular window in the painless case` | `for a rectangular window of length L <= M and hop a dividing N the frame bounds are A = M*floor(L/a) and B = M*ceil(L/a) (verified against the computed table: for L = 8: (a, M) = (6, 8) gives 8 and 16, (3, 12) gives 24 and 36, (4, 8) gives 16 and 16), tight iff a divides L` |
| 661 | `e5cf2481` | `Rule` | `Hann window in the painless case` | `the zero of the periodic Hann window at n = 0 makes sum_k abs(g[n - k*a])**2 vanish at n = 0 when a equals the window length, so a Hann window of length L = a (no overlap) is not a frame (verified: A = 0 for Hann length 8, a = 8, M = 24)` |
| 662 | `262c2d03` | `Rule` | `Dual window localisation` | `for the wrapped Gaussian with s = 4 on Z_48 (a = 4, M = 12) the dual window decays comparably to the window (values 0.083, 0.091, 0.0036, 1.7e-4, 2.9e-7 at distances 0, 2, 4, 6, 8), whereas frames with large B/A have broader dual windows` |


#### P17.C03 S-transform properties  (leaves 663..667, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 663 | `1a494d54` | `Rule` | `S-transform shift covariance` | `S_(T_s x)[n, k] = exp(-2*pi*i*k*s/N)*S_x[n - s, k] (verified to 7e-14): the S-transform translates in time with the absolute phase factor of the Fourier transform` |
| 664 | `59a5ea59` | `Rule` | `S-transform modulus covariance` | `abs(S_(T_s x)[n, k]) = abs(S_x[n - s, k]), the S-spectrogram translates with the signal` |
| 665 | `3df45952` | `Rule` | `S-transform of the sum of voices` | `the average over time of voice k returns the Fourier coefficient X[k] and the inverse is the inverse DFT of the averages (verified above), so the S-transform is exactly invertible but not through a time-frequency synthesis with the same atoms` |
| 666 | `b060b88d` | `Rule` | `S-transform window width` | `the voice k of the discrete S-transform has the frequency-domain Gaussian exp(-2*pi**2*m**2/k**2), standard deviation k/(2*pi) bins, so low voices are narrow in frequency and wide in time and high voices the opposite (constant relative bandwidth)` |
| 667 | `8114e7db` | `Rule` | `S-transform versus CQT` | `the S-transform has N voices (linear frequency axis, window width inversely proportional to the voice index), the CQT has b bins per octave (logarithmic axis, window length inversely proportional to the centre frequency); both are constant-Q in the window width but the S-transform has the redundancy N and absolute phase` |


#### P17.C04 Discrete Cohen-class bookkeeping on Z_N (N odd)  (leaves 668..672, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 668 | `369d404d` | `Rule` | `Kernel in the ambiguity plane on Z_N` | `Phi[theta, m] with theta, m in Z_N and C_x = symplectic Fourier transform of Phi*A_x; the kernel Phi = 1 gives the WVD, Phi[theta, m] = A_g[-theta, -m] gives the spectrogram (up to the factor N), and every Phi with Phi[theta, 0] = Phi[0, m] = 1 gives exact marginals` |
| 669 | `a204c2b4` | `Rule` | `Marginal conditions on Z_N` | `the time marginal sum_k C[n, k] = N*abs(x[n])**2 holds iff Phi[theta, 0] = 1 for all theta (the sum over k selects the lag m = 0), the frequency marginal iff Phi[0, m] = 1 for all m (the sum over n selects theta = 0)` |
| 670 | `780d2926` | `Rule` | `Spectrogram window ambiguity kernel` | `Phi[theta, m] = A_g[-theta, -m] has A_g(0, 0) = norm(g)**2 and decays away from the origin at the rate of the window's time-frequency localisation; marginals hold only when A_g[theta, 0] and A_g[0, m] are constant, which never occurs for a localised window` |
| 671 | `3dde9161` | `Rule` | `Cross-term location rule in Z_N` | `the cross term of two exponentials lies at 2*k = p1 + p2 (mod N), verified exactly above; for two impulses at n1 and n2 the cross term lies at 2*n = n1 + n2 and oscillates in frequency with exp(-2*pi*i*(n1 - n2)*k/N) times 2 (verified in the identity of the cross-WVD)` |
| 672 | `4d005281` | `Rule` | `WVD of two impulses` | `x = delta_(n1) + delta_(n2) on Z_N, N odd, gives W(n, k) = delta_(n, n1) + delta_(n, n2) + 2*cos(2*pi*(n1 - n2)*k/N)*delta_(2*n, n1 + n2 mod N) (verified exactly for N = 9, n1 = 1, n2 = 4): the cross term sits at the midpoint time and oscillates in frequency, the dual of the two-tone formula` |


### Part P18 — WINDOW DESIGN FOR COLA AND WOLA SYSTEMS, AND CHRONOLOGY  (leaves 673..692)


#### P18.C01 Window design for reconstruction and time-frequency analysis  (leaves 673..685, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 673 | `9ca59236` | `Rule` | `Kaiser window` | `w[n] = I0(beta*sqrt(1 - (2*n/(N - 1) - 1)**2))/I0(beta), n = 0..N-1, with I0 the modified Bessel function of order 0; the shape parameter beta trades main-lobe width against sidelobe level (beta = 0 gives the rectangular window)` |
| 674 | `82a76174` | `Rule` | `Kaiser beta from the attenuation A in dB (Kaiser's empirical formulas)` | `beta = 0.1102*(A - 8.7) for A > 50 (A = 60: 5.653, A = 80: 7.857), beta = 0.5842*(A - 21)**0.4 + 0.07886*(A - 21) for 21 <= A <= 50 (A = 40: 3.395), beta = 0 for A < 21` |
| 675 | `72694323` | `Rule` | `Kaiser-Bessel-derived (KBD) window` | `w[n] = sqrt(sum_(j=0..n) v[j]/sum_(j=0..N/2) v[j]) for 0 <= n < N/2, mirrored for n >= N/2, with v the Kaiser window of length N/2 + 1 and beta = pi*alpha; it satisfies the Princen-Bradley condition w[n]**2 + w[n + N/2]**2 = 1 exactly by construction (verified to 4e-16 for N = 64, 256 with alpha = 4 and N = 128 with alpha = 6), and is symmetric` |
| 676 | `8a3d6f72` | `Rule` | `KBD in practice` | `the audio codec AAC uses KBD with alpha = 4 for long windows and alpha = 6 for short windows (standard, stated from memory), trading the first sidelobe level against the main-lobe width relative to the sine window` |
| 677 | `d01e0e43` | `Rule` | `Sine window forms` | `sin(pi*(n + 1/2)/N) (half-sample symmetric form used in the MDCT) satisfies the Princen-Bradley condition, and sin(pi*n/N) (periodic form) is the square root of the periodic Hann window and satisfies WOLA(N/R) for every R >= 2` |
| 678 | `be00679c` | `Rule` | `Power-complementary construction` | `any g[n] = sin(phi[n]) with phi[n] + phi[n + N/2] = pi/2 satisfies g[n]**2 + g[n + N/2]**2 = 1; the sine window has phi linear, the Vorbis window phi = (pi/2)*sin**2(pi*n/N), the KBD window phi from the cumulative Kaiser distribution` |
| 679 | `019f6d88` | `Rule` | `COLA window from any positive kernel` | `given any nonnegative window u of length at most a (the hop) and any window v of unit sum, the convolution w = u convolved with the rectangular window of length a (i.e. a local moving sum) is COLA(a); B-splines are the iterated version of this construction (box convolved m times)` |
| 680 | `c3e8ff0b` | `Rule` | `COLA window by normalisation` | `for any positive window g and hop a the window g/sum_k g[n - k*a] is exactly COLA(a) with constant 1 (an n-dependent normalisation that is periodic in n with period a, so the normalised window is a short-time modulated version of g and loses symmetry unless the sum is already constant)` |
| 681 | `5fe9c35f` | `Rule` | `WOLA window by normalisation` | `g[n]/sqrt(sum_k g[n - k*a]**2) is exactly WOLA(a) with constant 1 (the painless tight window of the Gabor catalog for M = 1)` |
| 682 | `28295f93` | `Rule` | `DPSS windows for the STFT` | `the first Slepian sequence of length L and time-half-bandwidth NW = 2 to 4 has sidelobe levels below -50 dB and the best energy concentration in the main lobe among length-L windows; it is not COLA, so the LS-ISTFT or a dual window is required` |
| 683 | `31744455` | `Rule` | `Gaussian window truncation` | `the truncated Gaussian exp(-n**2/(2*sigma**2)) with half-length L/2 = c*sigma has edge value exp(-c**2/2); c = 3 gives 1.1 percent (a discontinuity of the window, sidelobes of the order 1e-2), c = 4 gives 3.4e-4, c = 5 gives 3.7e-6; the sidelobes of the truncated window equal the edge discontinuity scale` |
| 684 | `75c49fec` | `Rule` | `Window overlap and amplitude ripple summary` | `Hann at 50 percent overlap has exact flatness, Hamming at 50 percent has exact flatness with sum 1.08, Blackman at 50 percent has ripple 0.32 relative to a sum of order 0.84 and needs 67 percent overlap (R = 3), minimum 4-term Blackman-Harris and Nuttall need 75 percent (R = 4), the 5-term flat-top needs 80 percent (R = 5)` |
| 685 | `392668a3` | `Rule` | `Redundancy cost of COLA` | `the overlap R = L/a means R times more STFT frames than a nonoverlapping analysis (R*M complex values per hop block of a samples), 2 for Hann at 50 percent, 4 for the usual 75 percent` |


#### P18.C02 Chronology (dates as commonly cited)  (leaves 686..692, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 686 | `851b4b09` | `Rule` | `Chronology of the foundations` | `Wigner 1932 (quantum phase-space distribution), Ville 1948 (the analytic-signal form used as the WVD), Gabor 1946 (theory of communication, Gaussian atoms), Cohen 1966 (the general class of bilinear distributions)` |
| 687 | `34b85486` | `Rule` | `Chronology of chirp-z, Zak and fractional transforms` | `Rabiner-Schafer-Rader 1969 (chirp-z transform), Bluestein 1970 (FFT by chirp convolution), Zak 1967 (k-q representation) and Gelfand's earlier mapping, Namias 1980 (fractional Fourier transform), Claasen-Mecklenbraeker 1980 (discrete-time Wigner distribution)` |
| 688 | `b090ee22` | `Rule` | `Chronology of reassignment, STFT synthesis and Gabor theory` | `Kodera-Gendrin-de Villedary 1976 (reassigned spectrogram), Allen 1977 and Portnoff 1980 (STFT analysis-synthesis, overlap-add), Balian 1981 and Low 1985 (the theorem on well-localised critical Gabor systems), Daubechies-Grossmann-Meyer 1986 (painless nonorthogonal expansions)` |
| 689 | `17a23787` | `Rule` | `Chronology of phase retrieval and Gabor duality` | `Griffin-Lim 1984 (signal estimation from STFT magnitude), Wexler-Raz 1990 and Janssen 1995 (biorthogonality and the representation of the frame operator), Ron-Shen 1997 (duality of Gabor frames)` |
| 690 | `9a3408ee` | `Rule` | `Chronology of Cohen-class, chirplet, constant-Q and sparse methods` | `Choi-Williams 1989 (exponential kernel distribution), Mann-Haykin and Mihovilovic-Bracewell 1991 (chirplet transform), Brown 1991 (constant-Q transform), Mallat-Zhang 1993 (matching pursuit), Almeida 1994 (FRFT as rotation of the time-frequency plane), Auger-Flandrin 1995 (reassignment formulas)` |
| 691 | `55069c9a` | `Rule` | `Chronology of S-transform, discrete FRFT, sparse and EMD methods` | `Stockwell-Mansinha-Lowe 1996 (S-transform), Ozaktas-Arikan-Kutay-Bozdagi 1996 (digital computation of the FRFT), Santhanam-McClellan 1996 (weighted DFRFT), Chen-Donoho-Saunders 1998 (basis pursuit), Huang et al. 1998 (empirical mode decomposition)` |
| 692 | `05c9a521` | `Rule` | `Chronology of eigenvector DFRFT, sliding DFT and synchrosqueezing` | `Candan-Kutay-Ozaktas 2000 (eigenvector DFRFT), Jacobsen-Lyons 2003 (sliding DFT), Daubechies-Lu-Wu 2011 and Thakur-Wu 2011 (synchrosqueezing), Perraudin-Balazs-Soendergaard 2013 (fast Griffin-Lim), Prusa-Balazs-Soendergaard 2017 (phase-gradient heap integration)` |


### Part P19 — MULTI-WINDOW, TWO-DIMENSIONAL AND PRODUCT GABOR SYSTEMS  (leaves 693..701)


#### P19.C01 Multi-window and product constructions  (leaves 693..701, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 693 | `8a0dde2d` | `Rule` | `Multi-window Gabor system (Zibulski-Zeevi, supergabor frames)` | `atoms pi(lambda)g_p for P windows g_1..g_P on one lattice; the frame operator is S = sum_p S_(g_p), redundancy P*abs(Lambda)/N, and the system can be a frame with a smaller lattice density per window than a single window requires (the total number of atoms must still be at least N)` |
| 694 | `f551fc70` | `Rule` | `Frame bounds of a multi-window system` | `S = sum_p S_(g_p) is a sum of positive semidefinite operators, so A >= sum_p A_p and B <= sum_p B_p (Weyl inequalities), and the system is a tight frame if each S_(g_p) is a multiple of the identity or if their deviations cancel` |
| 695 | `4b9f3df7` | `Rule` | `Orthogonal window pairs` | `windows with S_(g_1) and S_(g_2) supported on complementary parts of the spectrum (for instance Hermite-like windows of different order) give nearly uncorrelated analyses; multiwindow spectrograms with Hermite windows are the multitaper estimators of the multitaper chapter` |
| 696 | `df9bfa27` | `Rule` | `Tensor-product Gabor systems (2D separable)` | `atoms g_1[n1 - k1*a1]*g_2[n2 - k2*a2]*exp(2*pi*i*(l1*n1/M1 + l2*n2/M2)) on Z_N1 x Z_N2 have frame operator S_1 tensor S_2, so the frame bounds multiply: A = A_1*A_2 and B = B_1*B_2 and the dual window is the product of the duals (exact, from the Kronecker structure of the operator)` |
| 697 | `7ddf076f` | `Rule` | `Computation of 2D separable STFT` | `row-wise STFT followed by column-wise STFT, cost K1*K2*M1*M2*(log) as the product of the 1D costs; non-separable windows (rotated Gabor atoms) lose the tensor structure and the factorisation of the dual` |
| 698 | `e53ecd8e` | `Rule` | `2D Gabor filter (image analysis)` | `g(x, y) = exp(-(x'**2 + gamma**2*y'**2)/(2*sigma**2))*cos(2*pi*x'/lambda + psi) with x' = x*cos(theta) + y*sin(theta), y' = -x*sin(theta) + y*cos(theta): orientation theta, wavelength lambda, aspect ratio gamma, phase psi; the even (cos) and odd (sin) Gabor filters form a quadrature pair, and the sampled bank over theta and lambda is a frame in the sense of the Gabor catalog above (pointer T03 for 2D transforms)` |
| 699 | `3bf8780d` | `Rule` | `Gabor filter bank frequency tiling` | `the Fourier transform of g is a pair of Gaussians at +-(1/lambda)(cos theta, sin theta) with standard deviations 1/(2*pi*sigma) along x' and 1/(2*pi*gamma*sigma) along y'; a bank over K orientations and S scales covers the plane with constant-Q tiles when the scales are geometric` |
| 700 | `79ea6770` | `Rule` | `Gabor-Wigner combination (definition level)` | `products or minima of the spectrogram and the WVD, for instance GWT = min(S_g x, W_x) scaled to unit sum, retain the WVD's resolution on auto-terms while the spectrogram suppresses cross terms where it is small (the cross terms lie where the spectrogram is near zero)` |
| 701 | `e7fd7c1d` | `Rule` | `Time-frequency shift covariance in 2D` | `the 2D STFT of x translated by (r1, r2) and modulated by (s1, s2) is the translated, modulated 2D STFT with the product of the 1D phase factors exp(-2*pi*i*(r1*q1/N1 + r2*q2/N2))` |


### Part P20 — FALLBACK AND APPROXIMATION METHODS: DISCRETE TIME-FREQUENCY TRANSFORMS  (leaves 702..811)


#### P20.C01 Diagnosis: choosing the method when no catalog entry or exact transform fits  (leaves 702..709, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 702 | `95a94aa1` | `Rule` | `Decision by what is needed` | `all bins at every hop (FFT/WOLA STFT), a few bins at every sample (sliding DFT, Goertzel or damped resonators), an arbitrary band (CZT zoom), irregular time or frequency points (NUFFT), log-spaced bins (CQT/NSGT), sparse atoms (matching pursuit, basis pursuit), sharp ridges (reassignment, synchrosqueezing, FRFT, chirplet), exact invertibility (WOLA/dual frames), phase from magnitude only (Griffin-Lim, PGHI, convex lifting)` |
| 703 | `9a801b23` | `Rule` | `Decision by signal model` | `stationary tones: long window, zero padding or CZT; linear chirps: matched Gaussian window sigma**2 = 1/abs(beta), FRFT order cot(alpha) = -c, second-order SST; AM-FM harmonics: SST with ridge extraction; transients: short windows or sparse dictionaries with multiple scales; non-monocomponent nonlinear FM: reduced-interference Cohen kernels or ConceFT` |
| 704 | `ea20411f` | `Rule` | `Decision by cost` | `per-sample cost of all N bins is 7*N real operations for the sliding DFT of a real signal (1 add + one complex multiplication of 4 mults and 2 adds per bin) versus 5*N*log2(N)/a real operations per sample for an FFT STFT of hop a; the sliding transform wins at hop a < 5*log2(N)/7 times N... equivalently the FFT STFT is cheaper whenever a > (5/7)*log2 N (about 7.1 samples for N = 1024), and the sliding DFT is also preferable for a handful of bins` |
| 705 | `80ae250c` | `Rule` | `Decision by invertibility` | `modifications followed by synthesis need WOLA (sum_k abs(g[n - k*a])**2 constant) or a dual window; for hops larger than the window overlap the LS-ISTFT denominator can vanish (NOLA condition: sum_k g**2 > 0 everywhere)` |
| 706 | `0b534b83` | `Rule` | `Decision by redundancy and bounds` | `if the condition number B/A of the Gabor frame exceeds about 10 (see the computed table, e.g. a wrapped Gaussian with a = 8, M = 24 has B/A = 27.9) increase the redundancy or widen the window before trusting coefficient-domain operations` |
| 707 | `5eb72878` | `Rule` | `Decision by noise` | `a single periodogram bin has coefficient of variation 1 (chi-square, 2 degrees of freedom), so time-frequency ridges below 0 dB signal-to-noise in a bin are not visible; average over frames (Welch), tapers (multitaper), or use SST/ConceFT with thresholding gamma above the noise level` |
| 708 | `513da796` | `Rule` | `Decision by aliasing` | `the discrete-time WVD has period pi in frequency, so use the analytic signal (DFT weights 1, 2, ..., 2, 1, 0, ..., 0) or oversample by two before any WVD or Cohen-class computation` |
| 709 | `bc1299ba` | `Rule` | `Decision by phase needs` | `magnitude-only displays (spectrogram, CQT magnitudes) discard phase; for synthesis from magnitudes use PGHI followed by fast Griffin-Lim; for analysis of instantaneous frequency use the phase-derivative estimators (reassignment/SST)` |


#### P20.C02 Fast STFT by recursion and polyphase structure  (leaves 710..721, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 710 | `2ce75301` | `Rule` | `Sliding DFT (Jacobsen-Lyons)` | `X_k[t] = (X_k[t-1] - x[t-N] + x[t])*exp(2*pi*i*k/N) updates one bin of the rectangular-window DFT per new sample in O(1) (verified against the direct DFT to 1e-8): the bin of window start t - N + 1 is obtained with a phase factor of exp(-2*pi*i*k*(t-N+1)/N) depending on the phase reference convention` |
| 711 | `0a506200` | `Rule` | `Sliding DFT stability` | `the single pole sits on the unit circle (marginally stable), so rounding errors accumulate as a random walk; the measured magnitude error after 2*10**5 samples for N = 64, k = 5 in double precision is 2.8e-13 (against a bin magnitude of 1.5), negligible for double but significant for single precision or fixed point` |
| 712 | `b2a086c0` | `Rule` | `Damped (modified) sliding DFT` | `X_k[t] = r*exp(2*pi*i*k/N)*(X_k[t-1] + x[t] - r**N*x[t-N]) with r < 1 moves the pole inside the unit circle, equals the finite sum sum_(j=0..N-1) r**(j+1)*exp(2*pi*i*k*(j+1)/N)*x[t - j] (verified) and forgets rounding errors at the rate r per sample` |
| 713 | `b7a50029` | `Rule` | `Exponential-window DFT (resonator bank)` | `X_k[t] = lambda*exp(i*w_k)*X_k[t-1] + x[t] = sum_j (lambda*exp(i*w_k))**j*x[t-j] (verified) is an infinite-length STFT with a one-sided exponential window, O(1) per sample per bin, any bin frequency w_k (not restricted to the DFT grid)` |
| 714 | `4b911fa8` | `Rule` | `Sliding windowed infinite Fourier transform` | `a window w(t) = exp(-alpha*t) - exp(-beta*t) realised by two cascaded one-pole resonators per bin gives a smooth causal window at O(1) cost per sample and bin (Wikipedia, Sliding DFT; the window rises smoothly instead of the abrupt exponential edge)` |
| 715 | `55dae657` | `Rule` | `Windowing in the frequency domain` | `the DFT of a cosine-sum window times x is a short convolution of X: Hann 0.5*X[k] - 0.25*(X[k-1] + X[k+1]) and Hamming 0.54*X[k] - 0.23*(X[k-1] + X[k+1]) (both verified), Blackman 0.42*X[k] - 0.25*(X[k-1] + X[k+1]) + 0.04*(X[k-2] + X[k+2]) (verified); a sliding rectangular DFT therefore gives a sliding Hann/Hamming/Blackman STFT at 3 or 5 times the bin cost with no window multiplication` |
| 716 | `a60abda3` | `Rule` | `Goertzel` | `one bin of an N-point DFT by a second-order recursion costing one real multiplication and two real additions per sample for the recursion (2 real multiplications in the usual form) plus O(1) finishing, preferable to an FFT for fewer than about log2(N) bins` |
| 717 | `364d58f6` | `Rule` | `Two real frames per complex FFT` | `transform z = x1 + i*x2 and separate X1[k] = (Z[k] + conj(Z[N-k]))/2, X2[k] = (Z[k] - conj(Z[N-k]))/(2*i) (verified): halves the cost of the STFT of a real signal (two consecutive or overlapping frames per FFT)` |
| 718 | `3a461723` | `Rule` | `Polyphase/WOLA STFT` | `fold the windowed frame of length L = P*M into M samples (time aliasing) and take one M-point FFT (verified equality with the windowed DFT sampled at M bins): cost per frame L multiplications plus one FFT of length M` |
| 719 | `7bc2d7dc` | `Rule` | `Overlap-save for long windows` | `a window much longer than the hop is the same as a multirate analysis filter bank; the polyphase components of the prototype are applied before the FFT (weighted overlap-add form), the standard efficient implementation of oversampled DFT filter banks` |
| 720 | `7c0efb9c` | `Rule` | `Recursive Gaussian approximations` | `a Gaussian window can be realised by a causal IIR filter of order 3 to 5 with O(1) cost per sample independent of the width (Young-van Vliet, Deriche), enabling STFT/Gabor analysis with wide Gaussian windows at constant cost per bin and sample` |
| 721 | `c4e1ea23` | `Rule` | `Frequency-domain hop-1 STFT by FFT convolution` | `all frames of hop 1 for the K bins of interest equal K filtered and modulated copies of x; each by an FFT convolution of length N + L costs O((N + L)*log) per bin, which beats the sliding DFT only when L is very large` |


#### P20.C03 Chirp-z zoom and irregular time-frequency sampling (NUFFT)  (leaves 722..728, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 722 | `24617417` | `Rule` | `Zoom STFT` | `per frame, evaluate the DFT of the windowed frame on a band of M' bins with the CZT, cost O((L + M')*log(L + M')) instead of O(M*log M) with M the full-band length; the frequency resolution is unchanged (2*pi/L) and the grid is denser` |
| 723 | `e06825ea` | `Rule` | `STFT at irregular frequencies (NUFFT type 2)` | `Y[k, nu_j] = sum_n x[n]*g[n - k*a]*exp(-i*nu_j*n) at arbitrary nu_j: one type-2 NUFFT per frame with cost O(M*log M + J*w) for J points and kernel width w (needing a fine grid of size sigma*M with sigma = 2)` |
| 724 | `3831ba2f` | `Rule` | `STFT at irregular times (NUFFT type 1 duality)` | `the frame positions t_k need no uniform hop: each frame is an independent windowed DFT so irregular positions cost the same per frame; a time-warped STFT uses a type-3 NUFFT when both the sample times and the frequencies are nonuniform` |
| 725 | `b90575bd` | `Rule` | `NUFFT type 3` | `F[j] = sum_n c_n*exp(i*s_j*t_n) for arbitrary s_j and t_n costs O(N*log N + J*log J + (N + J)*w) with spreading kernels, accuracy eps with w = ceil(log10(1/eps)) + 1 for the exponential-of-semicircle kernel exp(beta*(sqrt(1 - x**2) - 1)), beta about 2.3*w at upsampling factor 2 (Barnett-Magland-af Klinteberg; stated from the literature)` |
| 726 | `0292b3af` | `Rule` | `Error of NUFFT-based evaluation` | `the NUFFT error is controlled by the kernel width, not by the data; for the STFT with a Gaussian window the Gaussian can be folded into the spreading kernel (fast Gaussian gridding), giving a Gabor transform at arbitrary points in O(N*log N + J*w)` |
| 727 | `42ac8202` | `Rule` | `Gabor transform at logarithmic frequencies` | `samples at f_k = f_min*2**(k/b) are irregular in frequency, so a type-2 NUFFT (or the CZT, valid when log spacing is approximated by octave blocks) gives a CQT-like analysis from one windowed frame per time position, an alternative to the sparse-kernel method` |
| 728 | `3182e64d` | `Rule` | `Interpolation versus transform` | `refining a spectrogram on a finer grid by interpolation of magnitudes cannot recover resolution lost to the window; refine with zero padding or the CZT of the complex frame, then take magnitudes` |


#### P20.C04 Sparse time-frequency representations  (leaves 729..742, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 729 | `e7bf6b4b` | `Rule` | `Matching pursuit (Mallat-Zhang)` | `select g_(gamma_n) = argmax abs(<R_n, g_gamma>) among unit-norm atoms, update R_(n+1) = R_n - <R_n, g_(gamma_n)>*g_(gamma_n), with the energy identity norm(R_(n+1))**2 = norm(R_n)**2 - abs(<R_n, g_(gamma_n)>)**2 (monotone residual decay); verified on a Gabor dictionary: two chirped atoms are found with coefficients 2.0 and 1.5 and residual 2.6e-5` |
| 730 | `13373a55` | `Rule` | `Matching pursuit convergence` | `the residual norm decays at least geometrically, norm(R_n) <= (1 - alpha**2)**(n/2)*norm(R_0) with alpha = min over f of max over atoms of abs(<f, g>)/norm(f) (the dictionary exhibits a positive minimal coherence for complete dictionaries), but the rate can be arbitrarily slow in general; exact convergence in finitely many steps is not guaranteed` |
| 731 | `2a70fe14` | `Rule` | `Orthogonal matching pursuit (OMP)` | `after selecting an atom, project the signal onto the span of all selected atoms (least squares), so the residual is orthogonal to the selected set and the algorithm stops in at most N steps for a spanning dictionary; cost per step O(D*N) for D atoms plus a rank-one QR update` |
| 732 | `785bf601` | `Rule` | `Fast matching pursuit (Mallat-Zhang)` | `after the first pass computing all inner products by FFT (O(D*log N)), each iteration updates only the inner products with atoms overlapping the selected atom, using precomputed correlation tables of the dictionary; the cost per atom is O(N) of the support overlap rather than O(D)` |
| 733 | `b3c2ee07` | `Rule` | `Multiscale Gabor dictionary` | `Gaussian atoms with scales 2**j, all positions u in Z_N and all frequencies on the DFT grid of size N/scale; the dictionary size is O(N*log N) per octave of scales; the union of j scales gives redundancy proportional to the number of scales (stated from Mallat-Zhang)` |
| 734 | `ad8b7bf5` | `Rule` | `Basis pursuit and BPDN (Chen-Donoho-Saunders)` | `min_c norm(c)_1 subject to D*c = x, or min 0.5*norm(x - D*c)**2 + lambda*norm(c)_1; for Gabor dictionaries the synthesis form promotes few atoms, the analysis form min 0.5*norm(x - f)**2 + lambda*norm(C*f)_1 promotes sparse STFT coefficients` |
| 735 | `5d766de5` | `Rule` | `Mutual coherence and recovery` | `if x = D*c with norm(c)_0 < (1 + 1/mu)/2 for dictionary coherence mu then both OMP and basis pursuit recover c exactly (Donoho-Elad, Tropp); the Welch bound mu >= sqrt((K - N)/(N*(K - 1))) holds for K unit-norm atoms in C**N` |
| 736 | `03870056` | `Rule` | `Alltop Gabor dictionary` | `for prime p >= 5 and window g[n] = exp(2*pi*i*n**3/p)/sqrt(p) the p**2 time-frequency shifts form a unit-norm dictionary with coherence exactly 1/sqrt(p) (verified for p = 5, 7, 11, against Welch bound 0.408, 0.354, 0.289), the Strohmer-Heath construction, giving exact recovery for sparsity below (1 + sqrt(p))/2` |
| 737 | `fef6c954` | `Rule` | `ISTA/FISTA` | `iterative soft thresholding c_(k+1) = soft(c_k + (1/L)*D^H*(x - D*c_k), lambda/L), L >= largest eigenvalue of D^H*D (= frame bound B), converges at O(1/k) in objective and FISTA with momentum t_(k+1) = (1 + sqrt(1 + 4*t_k**2))/2 at O(1/k**2) (Beck-Teboulle); for a tight frame L = A and each step is one analysis plus one synthesis (one STFT and one ISTFT)` |
| 738 | `2e24e5fc` | `Rule` | `ADMM for analysis sparsity (tight frame)` | `min_f 0.5*norm(x - f)**2 + lambda*norm(C*f)_1 with z = C*f: f = (x + rho*C^H*(z - u))/(1 + rho) (closed form because C^H*C = I for a tight frame), z = soft(C*f + u, lambda/rho), u = u + C*f - z; verified on Z_24 with a painless tight Gabor frame: the objective decreased from 16.99 to 10.27 within 100 iterations and changed by 1.6e-6 at iteration 300` |
| 739 | `a881384e` | `Rule` | `Analysis versus synthesis sparsity` | `for a redundant frame the synthesis problem optimum (9.41 in the verified test, minimised over coefficients) is lower than the analysis problem optimum (10.27) because the feasible representations differ; they coincide only for orthonormal bases` |
| 740 | `023479c8` | `Rule` | `Structured (social) sparsity in the STFT domain: replace soft thresholding by neighbourhood shrinkage c` | `c*max(0, 1 - lambda/norm(c_neighbourhood)) (window-group lasso, empirical Wiener) to exploit that significant coefficients cluster along ridges (Kowalski-Torresani)` |
| 741 | `f909ca88` | `Rule` | `Restricted isometry of time-frequency structured matrices` | `random Gabor measurement matrices (random window, rows time-frequency shifts) satisfy the restricted isometry property with high probability for m of the order of s*log(s)**2*log(N)**2 measurements (Pfander-Rauhut-Tropp; stated from the literature), the theory for sparse recovery from time-frequency shifts (radar and channel identification)` |
| 742 | `5a5b6f96` | `Rule` | `Dual use` | `chirp (Alltop, Zadoff-Chu) probing sequences give coherence-optimal measurement; the time-frequency shifts of a Zadoff-Chu sequence form a near-optimal sensing matrix for sparse delay-Doppler channels` |


#### P20.C05 Reassignment and synchrosqueezing numerics  (leaves 743..751, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 743 | `8bdae498` | `Rule` | `Auxiliary windows on the grid` | `Th[n] = n*h[n] with n centred at the window centre, Dh = frequency-domain derivative IDFT(i*w*H[w]) with w the signed frequency and the Nyquist bin set to zero (the Nyquist derivative is ambiguous), or a symmetric difference (h[n+1] - h[n-1])/2 which has error O(1/L**2) for smooth windows` |
| 744 | `7f1bed47` | `Rule` | `Floor and masks` | `reassign and keep only points with abs(X_h) above a threshold relative to the maximum (for example -60 dB) because t_hat and w_hat divide by abs(X_h)**2; noise-dominated bins are reassigned randomly and clutter the map` |
| 745 | `c704f1fc` | `Rule` | `Grid assignment` | `reassigned points are binned on a time-frequency grid by rounding; to keep sub-bin precision accumulate on a finer grid than the STFT grid, or use bilinear splatting that preserves the total energy` |
| 746 | `e99797b1` | `Rule` | `Phase-difference estimator (alternative to derivative windows)` | `w_hat = w_l + princarg(phase(Y[k + 1, l]) - phase(Y[k, l]) - w_l*a)/a (the phase-vocoder estimator), exact for a stationary tone for hop a < pi/abs(w - w_l), cheaper than a Dh STFT but biased for chirps and noisy at low amplitude` |
| 747 | `14a2fd59` | `Rule` | `Ridge extraction from SST` | `extract the ridge by maximum modulus per frame, or by a penalised dynamic programme (Viterbi) minimising -log abs(T) plus a penalty on frequency jumps; ridge-based reconstruction (sum of T in a band around the ridge) approximates each mode with error O(eps) plus the band-truncation term` |
| 748 | `c5b88c28` | `Rule` | `Multitaper SST (ConceFT, Daubechies-Wang-Wu 2016)` | `compute the SST for several orthogonal windows (Hermite functions or DPSS tapers) and for random unit combinations of them, then average the results: the average reduces the variance of the time-frequency representation while keeping the ridges (stated from the literature)` |
| 749 | `2fe12170` | `Rule` | `Window selection by Renyi entropy` | `minimise the Renyi entropy of order 3 of the normalised spectrogram or WVD, H_3 = -(1/2)*log2(sum of abs(C)**3 over the plane) (with sum C = 1), over the window width: the minimum picks the window that best concentrates the signal (Baraniuk-Flandrin-Janssen-Michel 2001; for a Gaussian window on a stationary tone and a linear chirp it reproduces the optimal widths)` |
| 750 | `c55ae80f` | `Rule` | `Higher-order SST` | `for phase of order up to q (polynomial phase), the high-order reassignment/SST (Pham-Meignen) removes the bias of the frequency estimate to order q; each order needs additional auxiliary STFTs with polynomial-time-weighted windows` |
| 751 | `026bac02` | `Rule` | `Reassignment from the magnitude only (Gaussian window)` | `the t_hat and w_hat displacements follow from the log-magnitude gradients using the verified Gaussian phase relations, usable for magnitude-only STFTs in the PGHI pipeline` |


#### P20.C06 Fast approximate Wigner-Ville and Cohen-class distributions  (leaves 752..759, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 752 | `996e3fea` | `Rule` | `Direct WVD cost` | `N FFTs of length N, O(N**2*log N); with a lag window of half-length Q (pseudo-WVD) the lag products are of length 2*Q + 1 and the FFT of length 2*Q + 1 or the next fast size gives O(N*Q*log Q); decimating time by a factor D (computing every D-th time sample) divides the cost by D` |
| 753 | `e8701c4d` | `Rule` | `Cohen class by ambiguity-domain masking` | `form the lag-product array R[n, m] = x[n + m]*conj(x[n - m]) (N by N), FFT over n to get A, multiply by the kernel Phi(theta, m), inverse FFT over theta and FFT over m: one pass O(N**2*log N) yields any shift-covariant distribution, and the kernel can be changed without recomputing R` |
| 754 | `4670eb7b` | `Rule` | `WVD as a parity expectation (verified)` | `W_x(n, k) = norm(u_even)**2 - norm(u_odd)**2 with u[m] = x[n + m]*exp(-2*pi*i*k*m/N), u_even and u_odd the even and odd parts of u in m: the WVD is the difference of the energies of the even and odd parts of the displaced signal (exact for all N), the Weyl-Wigner parity representation` |
| 755 | `002dd7b3` | `Rule` | `Spectrogram expansion of Cohen-class members (kernel eigen-decomposition)` | `every Cohen-class distribution with kernel B_0 (the Hermitian operator at the origin) equals sum_i lambda_i*abs(<x, pi(z)h_i>)**2 with lambda_i, h_i the eigenpairs of B_0 (exact by shift covariance), so the WVD (eigenvalues +1 on even and -1 on odd vectors) is a difference of two sums of spectrograms; truncating to the leading r eigenvalues gives a low-rank approximation costing r STFTs (multi-window approximation of reduced-interference distributions)` |
| 756 | `5f3f6ec8` | `Rule` | `Multitaper approximation of the WVD` | `with Hermite or DPSS windows h_i the weighted spectrogram sum of the leading eigenvectors approximates a smoothed WVD (the Cohen kernel is the weighted sum of the windows' Wigner distributions), the approximation error being the discarded eigenvalue tail` |
| 757 | `4c2364c2` | `Rule` | `Smoothed pseudo-WVD factorisation` | `separable lag window h and time window g reduce the 2D smoothing of the WVD to a 1D convolution in each direction: cost O(N*Q*log Q + N*Q*G) for time smoothing length G` |
| 758 | `4fdb61b3` | `Rule` | `Analytic-signal oversampling cost` | `computing the DT-WVD of a real signal with the analytic signal (one extra FFT pair) halves the lag-product cost relative to an oversampled real signal while avoiding the pi-periodic alias; the Hilbert FIR alternative has length 4*Q + 1` |
| 759 | `d3d91f82` | `Rule` | `Cross-term suppression budget` | `the cross term between components separated by (dt, df) oscillates with period 1/df in time and 1/dt in frequency and has magnitude up to twice the product of the amplitudes; smoothing kernels must satisfy kernel_width_time > 1/df and kernel_width_freq > 1/dt, which also blur auto-terms of the same extent (resolution price)` |


#### P20.C07 Low-rank structure, sketching and large-scale inversion  (leaves 760..767, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 760 | `756a801b` | `Rule` | `Low rank of the stationary-tone STFT` | `the frame-local STFT of K integer-bin stationary tones has rank exactly K as a frames-by-bins matrix (verified for K = 1..4 on N = 64 with a Hann window), so a rank-r truncated SVD captures a K-tone spectrum; the magnitude spectrogram has rank at most K*(K - 1) + 1 (measured 1 or 2 for the tested well-separated tones)` |
| 761 | `90b4b093` | `Rule` | `Randomised range finder (Halko-Martinsson-Tropp)` | `for the spectrogram matrix A (frames by bins) and target rank k with oversampling p >= 2, E*norm(A - Q*Q^H*A) <= (1 + sqrt(k/(p - 1)))*sigma_(k+1) + (e*sqrt(k + p)/p)*sqrt(sum_(j > k) sigma_j**2), costing O(m*n*log k) with a structured (subsampled FFT) test matrix; used to accelerate nonnegative factorisations and low-rank denoising of spectrograms` |
| 762 | `1ffce201` | `Rule` | `Matrix-free exact inversion` | `when the window satisfies WOLA the ISTFT is the pseudo-inverse in O(K*M*log M); otherwise solve S*gamma = g (dual window) once by conjugate gradients (S applied by analysis plus synthesis) and reuse gamma; the frame algorithm contracts at (B - A)/(B + A) (verified 0.411 measured against 0.4114 for the Z_12 example) and CG at (sqrt(B/A) - 1)/(sqrt(B/A) + 1)` |
| 763 | `6a717a00` | `Rule` | `Preconditioning the Gabor frame operator` | `the painless diagonal d[n] = M*sum_k abs(g[n - k*a])**2 is an excellent preconditioner for S when the window is only slightly longer than M (Janssen/Balazs-type diagonal approximation), reducing the CG iteration count to a handful; the Zak-domain pointwise inverse is the exact preconditioner at critical sampling` |
| 764 | `9f656e83` | `Rule` | `Local dual windows` | `the canonical dual window of a Gaussian Gabor frame decays rapidly (Z_48, a = 4, M = 12, Gaussian s = 4: dual values 0.0830, 0.0914, 0.00359, 1.7e-4, 2.9e-7 at distances 0, 2, 4, 6, 8 samples against window values 1, 0.456, 0.043, 8.5e-4, 3.5e-6), so truncating the dual to a few multiples of the window length introduces an error of the order of the neglected tail (Janssen, Strohmer: dual windows of well-localised windows are well localised)` |
| 765 | `16fa7f53` | `Rule` | `Streaming ISTFT` | `because S is banded (Walnut: bandwidth about the window length), overlap-add with a causal synthesis is exact up to the window length latency; processing blocks with a guard of one window length on each side is exact for the block interior` |
| 766 | `090ed6c1` | `Rule` | `Frame subsampling (stochastic Griffin-Lim)` | `updating the signal from a random subset of frames per iteration is a stochastic projection method; expected progress equals the full projection scaled by the sampling fraction for WOLA windows, so a 25 percent random subset needs about four times the iterations at 25 percent of the per-iteration cost` |
| 767 | `01fbc848` | `Rule` | `Block-circulant FFT inversion at critical sampling` | `S is diagonal in the Zak domain, so inversion costs N pointwise divisions plus Zak transforms (L-point FFTs over K columns) O(N*log L)` |


#### P20.C08 Phase retrieval from STFT magnitude with guarantees  (leaves 768..774, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 768 | `62335c4c` | `Rule` | `Wirtinger flow (Candes-Li-Soltanolkotabi)` | `gradient descent on f(z) = sum_j (abs(a_j^H*z)**2 - y_j)**2 / (4*m) from a spectral initialisation attains linear convergence to x up to a global phase from m of the order of N*log N Gaussian measurements; the amplitude-flow variant minimises sum_j (abs(a_j^H*z) - sqrt(y_j))**2 and needs only O(N) measurements (Wang-Giannakis-Eldar)` |
| 769 | `ee31cb25` | `Rule` | `Deterministic STFT measurements` | `the guarantees above are for Gaussian rows; for STFT rows (windowed Fourier vectors) guarantees exist for particular overlaps and windows (Eldar et al.; Jaganathan-Eldar-Hassibi), usually requiring window length W and hop L with L <= W/2 and a non-vanishing window DFT` |
| 770 | `b85f33e5` | `Rule` | `Convex lifting` | `PhaseLift solves min trace(X) subject to a_j^H*X*a_j = y_j, X >= 0 and recovers x*x^H exactly with high probability for m of the order of N Gaussian measurements (Candes-Li 2014); structured STFT lifts exploit the banded support of the rows to reduce the semidefinite problem` |
| 771 | `107100e4` | `Rule` | `Alternating projections with local guarantees` | `Gerchberg-Saxton, Fienup and Griffin-Lim converge locally under conditions like a good initialisation in the basin; stagnation at local minima of the spectral inconsistency is the usual failure (the verified runs reach spectral convergence 0.05 to 0.09 after 60 iterations at 50 to 88 percent overlap, never exactly zero)` |
| 772 | `87033dc2` | `Rule` | `Overlap and redundancy` | `with hop a = L/2 or smaller, the STFT magnitude of a generic real signal determines it up to sign; the Griffin-Lim runs show faster monotone decrease for the 50 percent overlap case (0.0501 at iteration 60) than for 75 percent (0.0942) on the tested N = 32 signal, i.e. higher redundancy improves uniqueness but not necessarily the speed of the alternating projection` |
| 773 | `eb959cb4` | `Rule` | `Initialisation by phase gradient` | `PGHI gives a consistent-phase initial guess that reduces the Griffin-Lim iterations needed for a given spectral convergence by an order of magnitude (reported by Prusa et al.; stated from the literature)` |
| 774 | `5721f4b2` | `Rule` | `Failure cases` | `signals with long zero stretches (the phase is undetermined where the magnitude vanishes), windows whose DFT has zeros (the STFT magnitudes lose information), and sign/time-reversal ambiguities for real signals (conjugate-reversal combined with window symmetry)` |


#### P20.C09 Differentiable STFT for gradient pipelines  (leaves 775..782, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 775 | `dd652bdf` | `Rule` | `Gradient of the magnitude loss (verified)` | `for real x and L = sum_(k, l) (abs(V[k, l]) - A[k, l])**2, grad_x L = 2*Re(Phi^H*[(abs(V) - A)*V/abs(V)]), where Phi^H is the unnormalised synthesis (sum over frames of g[n - k*a] times the unnormalised inverse DFT of the frame); the formula matches a central finite difference to 3.5e-9 on a length-16 test` |
| 776 | `8e96eb67` | `Rule` | `Zero-magnitude singularity` | `abs(V) is not differentiable at V = 0 (the gradient direction V/abs(V) is undefined); use sqrt(abs(V)**2 + eps) or a subgradient; the log-magnitude loss multiplies the gradient by 1/abs(V), so floors on abs(V) are necessary` |
| 777 | `5ffa2c6b` | `Rule` | `Autodiff of the STFT in a library` | `the STFT is a linear map so its backward pass is the adjoint (the unnormalised ISTFT without window-envelope division); training pipelines use the forward STFT, losses on spectrogram magnitudes and backpropagation through the adjoint, with centred reflect padding and a window buffer` |
| 778 | `3d084bcb` | `Rule` | `Multi-resolution STFT loss (Yamamoto et al., Parallel WaveGAN)` | `sum of spectral-convergence and log-magnitude L1 losses over several (FFT size, hop, window) triples, e.g. (1024, 120, 600), (2048, 240, 1200), (512, 50, 240) (stated from memory of the paper), to penalise errors at several time-frequency resolutions` |
| 779 | `46d2dbd7` | `Rule` | `Invertible inference path` | `use the least-squares ISTFT only when the window satisfies the NOLA condition (sum over frames of w**2 nonzero), the same condition that guarantees the denominator of the LS-ISTFT is positive; checkers for COLA and NOLA conditions are standard utilities (stated from memory of the scipy signal API)` |
| 780 | `b21b5471` | `Rule` | `Memory and recomputation` | `storing the STFT of every layer costs K*M complex numbers per signal; gradient checkpointing recomputes frames in the backward pass at the cost of one more STFT per layer` |
| 781 | `2f984c3f` | `Rule` | `Learnable windows and hops` | `the gradient with respect to the window g[j] is sum over frames of the frame-gradient times x[k*a + j] (a correlation); learned windows tend toward the Gaussian-like shapes of the optimal-concentration theory, and constraining sum_k abs(g[n - k*a])**2 to a constant preserves invertibility` |
| 782 | `f8a933ee` | `Rule` | `Complex-valued gradients` | `for a real loss of a complex coefficient the descent direction is the conjugate Wirtinger derivative; frameworks differ by a factor of 2 and a conjugation, so verify with a finite-difference check as in the verified test above` |


#### P20.C10 Certification and error control  (leaves 783..790, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 783 | `a9e5a21c` | `Rule` | `Perfect-reconstruction certificate` | `compute the maximum of abs(ISTFT(STFT(x)) - x) on random and impulse inputs; with WOLA windows in double precision the error is at the 1e-15 level (verified residual 8e-16 for the PR time-domain condition), and for a non-WOLA hop the denominator minimum (NOLA) and the frame bound ratio B/A bound the reconstruction error amplification` |
| 784 | `4fb5e4c8` | `Rule` | `COLA certificate by DFT` | `a hop-a COLA window of length N is certified by checking that the DFT bins at multiples of N/a other than 0 vanish (Poisson criterion, verified with ripple at 1e-16 for periodic Hann); symmetric windows should be recognised by their ripple of order 1.57/N` |
| 785 | `7779591e` | `Rule` | `Frame-bound certificate` | `B/A is the exact condition number of the synthesis stage; in the painless case it is max/min of M*sum_k abs(g[n - k*a])**2 (exact, O(N)), at critical sampling max/min of abs(Z g)**2 (exact, O(N log N)), and otherwise eigenvalues of S by Lanczos` |
| 786 | `9d97a2b7` | `Rule` | `Error of sliding recursions` | `compare the recursion with a direct DFT every K samples and re-seed the state when the discrepancy exceeds a tolerance; the damped variant needs no reseeding for r**N below the tolerance` |
| 787 | `527ae823` | `Rule` | `Two-method comparison for ridges` | `compare the SST ridge with the reassigned-spectrogram ridge and with the instantaneous frequency of the analytic signal of a band-pass component; agreement within one bin supports the estimate, disagreement flags non-monocomponent or noise-dominated regions` |
| 788 | `2397245e` | `Rule` | `A posteriori consistency check for phase retrieval` | `after Griffin-Lim, the spectral convergence SC and the consistency norm(Y - STFT(ISTFT(Y)))/norm(Y) of the final array; SC near zero with consistent Y certifies a feasible solution but not uniqueness` |
| 789 | `19403802` | `Rule` | `Condition of the Vandermonde CZT` | `inversion of an arc-restricted CZT is exponentially ill-conditioned in the number of points per arc length; certify with the Vandermonde condition number or restrict to well-conditioned full-circle sampling` |
| 790 | `a4ce8f7d` | `Rule` | `Window-recognition pointers` | `wavelet-like analysis for multiscale transients (wavelet catalog T08), polynomial and rational approximation of window functions and kernels (functional-approx catalog), matrix computations for frame operators (linear-algebra catalogs), DPSS and Toeplitz eigenstructure (T13), graph and manifold generalisations (T11)` |


#### P20.C11 Exact and certified constructions  (leaves 791..793, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 791 | `a77b58cd` | `Rule` | `B-spline windows are exactly COLA` | `the sampled cardinal B-spline window w[n] = B_m(n/a) of degree m (support (m + 1)*a samples, rational values by the Cox-de Boor recursion B_m(x) = (x*B_(m-1)(x) + (m + 1 - x)*B_(m-1)(x - 1))/m) satisfies sum_k w[n - k*a] = 1 exactly for every integer n (partition of unity; verified in exact rational arithmetic for m = 1..4 and a = 4, 5), so it is COLA(a) with constant 1 and window sum a; m = 1 is the triangular window` |
| 792 | `a0a012d6` | `Rule` | `Exact rational certification of perfect reconstruction` | `with M = 4 channels the twiddle factors are 1, i, -1, -i, so a painless Gabor/WOLA system with rational window values and Gaussian-rational signals can be checked in exact arithmetic: analysis with g, synthesis with the dual gamma = g/(M*sum_k g[n - k*a]**2) returns x exactly (verified for N = 8, a = 2, M = 4 with random rational data: all 8 samples equal as rationals)` |
| 793 | `8004727d` | `Rule` | `Certified COLA by exact sums` | `for rational windows (B-splines, rectangular, polynomial windows) the COLA identity is a finite exact check; for transcendental windows (Hann, Hamming) use the DFT identity of the cosine-sum theorem (the nonzero harmonics are the only source of ripple), which is exact in the coefficients rather than in the samples` |


#### P20.C12 Cost model for direct versus FFT STFT (real operations, complex multiply-add = 8, FFT = 5*M*log2(M) + 6*M per frame with M = L)  (leaves 794..799, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Cost model per frame, window length L = FFT size M** | |
| 794 | `2a97b6cb` | `Row` | `L = 256` | `direct windowed DFT 524288 operations, FFT 11776, ratio 44.5` |
| 795 | `26d7fe5a` | `Row` | `L = 512` | `direct 2097152, FFT 26112, ratio 80.3` |
| 796 | `36b8a32d` | `Row` | `L = 1024` | `direct 8388608, FFT 57344, ratio 146.3` |
| 797 | `e1bb62ec` | `Row` | `L = 2048` | `direct 33554432, FFT 124928, ratio 268.6` |
| 798 | `63580251` | `Row` | `L = 4096` | `direct 134217728, FFT 270336, ratio 496.5` |
| 799 | `2067f2c1` | `Row` | `Sliding DFT crossover hop a_x = (5/7)*log2(M)` | `5.7 (M = 256), 6.4 (M = 512), 7.1 (M = 1024), 7.9 (M = 2048), 8.6 (M = 4096): hop above this favours the FFT STFT for all-bin output` |


#### P20.C13 Further fallback methods  (leaves 800..811, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 800 | `88689326` | `Rule` | `Window switching and time-varying resolution` | `choose the window length per segment (long for stationary segments, short for transients) with transition windows that preserve the Princen-Bradley/WOLA condition across the switch (Edler start and stop windows), the adaptive-resolution analogue of the multi-resolution spectrogram in lapped transforms (see T06)` |
| 801 | `74ca03f0` | `Rule` | `Best-basis in a local cosine or wavelet-packet tree (Coifman-Wickerhauser)` | `pick the nonredundant time-frequency tiling minimising an additive cost (entropy or l1) by bottom-up pruning of the dyadic tree in O(N*log N) cost evaluations; pointers T06 and T08 for the transforms` |
| 802 | `8f64009c` | `Rule` | `Adaptive Gabor multiplier fitting` | `given source and target signals, the symbol m minimising norm(G_m x - y)_2 is a linear least-squares problem in m (the matrix of the atoms of rank one projections), regularised by smoothness or sparsity of m, a data-driven time-varying filter design` |
| 803 | `aff8e354` | `Rule` | `Sparse FFT inside STFT frames` | `when each frame spectrum is k-sparse, sublinear sparse FFTs (bucketisation by aliasing filters, Hassanieh-Indyk-Katabi-Price) compute the frame in O(k*log N) instead of O(N*log N); stability requires the sparse model (pointer T02)` |
| 804 | `76675485` | `Rule` | `Griffin-Lim variants` | `ADMM-based Griffin-Lim (Masuyama-Saruwatari) with a dual variable that avoids the stagnation of plain alternating projections, momentum (fast Griffin-Lim, alpha near 0.99) and Anderson acceleration; all keep the same STFT/ISTFT cost per iteration (stated from the literature)` |
| 805 | `12b4546d` | `Rule` | `Stochastic windows and random hops` | `randomising the hop by up to a fraction of a window breaks COLA exactness but removes periodic artefacts; invertibility is retained by LS-ISTFT with the actual window envelope sum (NOLA)` |
| 806 | `7a3fea4f` | `Rule` | `Frequency-reassigned spectrogram as an approximate Wigner` | `for a monocomponent chirp the reassigned spectrogram with a Gaussian window is as sharp as the WVD without cross terms; its failure on closely spaced chirps is the fallback trigger towards multicomponent methods (second-order SST, chirplet decomposition)` |
| 807 | `f274de17` | `Rule` | `Chirplet or FRFT preprocessing` | `dechirp by the estimated rate (multiplication by exp(-i*beta_hat*n**2/2)) so that the component becomes a tone, apply a long-window STFT, and chirp back; a two-parameter (rate, offset) grid search by FRFT order costs O(N*log N) per order` |
| 808 | `d5dee7e3` | `Rule` | `Warped-time STFT (order tracking)` | `resample the signal on a grid where the instantaneous phase is linear (time warping by the estimated phase), analyse with a long STFT window, and map back; the resampling error is controlled by the interpolation kernel width of the NUFFT or sinc interpolation` |
| 809 | `d8ec9663` | `Rule` | `Interval-arithmetic certified STFT values` | `evaluate the window and twiddles with directed rounding or interval arithmetic and propagate through the FFT (each butterfly adds an interval widening about 3*eps relative), giving rigorous enclosures of every STFT value at about 4 to 8 times the cost of a plain FFT` |
| 810 | `a4c17a31` | `Rule` | `Certified mask-synthesis error` | `for a Gabor multiplier with symbol m the output error relative to the exact projection is bounded by max(abs(m - m_target))*sqrt(B_g*B_gamma)*norm(x), so a frame-bound estimate (exact painless or Zak formulas, otherwise Lanczos) and the symbol error give a rigorous bound` |
| 811 | `9931cf72` | `Rule` | `Direct convolution STFT on accelerators` | `implementing the STFT as a strided convolution with M fixed filters costs K*M*L complex multiply-adds versus K*(5*M*log2(M)) real operations for the FFT, a factor of 44 to 500 for L between 256 and 4096 (table above), so FFT-based STFT layers are preferable when the window is long; a convolutional layer is preferable only for short windows or learned filters` |


# 17. REGENERATION
Rebuild `.vtf` from `discrete-time-frequency-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
