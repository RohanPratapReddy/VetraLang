# DISCRETE HILBERT AND RADON TRANSFORMS TREE CONTAINER — `HrTree` (`$std::tree::hr`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `discrete-hilbert-radon-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::hr` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 692 entries** of [`discrete-hilbert-radon-transforms.md`](./discrete-hilbert-radon-transforms.md) (128 table rows + 564 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16311..E16318` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a discrete signal, a projection data set or a tomography geometry, which discrete Hilbert, finite Radon, mojette or reconstruction transform applies, with which kernel, inversion formula and uniqueness condition, and which fast or regularised approximation is used when exact inversion is ill-posed or too costly?"*

```mermaid
flowchart LR
    CAT["discrete-hilbert-radon-transforms.md<br/>(692 entries)"] --> BLD["HrTreeBuilder"] --> V[".vhr (mmap, CRC32C)"] --> TREE["HrTree"] --> EMIT["HrEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **24 Parts**, **88 Chapters**, **103 Groups**, **692 Leaves** (564 rules + 128 rows), **216 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **13952 B (~13.6 KiB)**; Cold (Tier 4) = 16N: 11072 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: HrLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: HrBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: HrLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vhr` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`HrEpochGuard`); `.vhr` magic `"VHR"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16311..E16318`)
```vetra
$struct: $state_hrtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_hrtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_hrtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_hrtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_hrtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_hrtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_hrtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "hr_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_hrtree_empty;
    $transition: ($from <- &$state_hrtree_empty,          $to <- &$state_hrtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_hrtree_ingesting; }
    $transition: ($from <- &$state_hrtree_ingesting,      $to <- &$state_hrtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_hrtree_canonicalizing; }
    $transition: ($from <- &$state_hrtree_canonicalizing, $to <- &$state_hrtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_hrtree_phf_building; }
    $transition: ($from <- &$state_hrtree_phf_building,   $to <- &$state_hrtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_hrtree_frozen_ready; }
    $transition: ($from <- &$state_hrtree_empty,          $to <- &$state_hrtree_mmap_readonly,  $guard <- (vhr_opened == true))            { $current_state <- &$state_hrtree_mmap_readonly; }
    $transition: ($from <- &$state_hrtree_mmap_readonly,  $to <- &$state_hrtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_hrtree_corrupted; }
}
$struct: HrRuleNotFound        { u32 code <- 16311u; str error_id <- "E16311"; str head; str message; }
$struct: HrOutsideValidity     { u32 code <- 16312u; str error_id <- "E16312"; u32 leaf; str validity_note; str message; }
$struct: HrCatalogCorruptError { u32 code <- 16318u; str error_id <- "E16318"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { HrLeafHot, HrBranchRecord, HrLeafCold,
               $state_hrtree_empty, $state_hrtree_ingesting, $state_hrtree_canonicalizing, $state_hrtree_phf_building, $state_hrtree_frozen_ready, $state_hrtree_mmap_readonly, $state_hrtree_corrupted,
               HrRuleNotFound, HrOutsideValidity, HrCatalogCorruptError },
    $stmac:  { hr_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`discrete-hilbert-radon-transforms.md`](./discrete-hilbert-radon-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **DISCRETE HILBERT TRANSFORM: EXACT KERNELS AND OPERATOR FACTS** | 0 | 36 | 36 |
| P01.C01 | Ideal kernel on Z, norms and boundedness | 0 | 8 | 8 |
| P01.C02 | Hilbert-type inequalities and finite sections | 8 | 13 | 5 |
| P01.C03 | Z_N Hilbert transform and its DFT multiplier | 13 | 32 | 19 |
| P01.C04 | Library conventions for the analytic signal | 32 | 36 | 4 |
| **P02** | **FIR AND IIR HILBERT TRANSFORMERS: EXACT FORMULAS AND MEASURED ERRORS** | 36 | 71 | 35 |
| P02.C01 | Type III (odd length M + 1, M even) exact truncation | 36 | 45 | 9 |
| P02.C02 | Type IV (even length, M odd) exact truncation | 45 | 50 | 5 |
| P02.C03 | Half-band relation | 50 | 53 | 3 |
| P02.C04 | Windowed type III designs (measured max abs(A(w) - 1) on the band, ideal taps times window) | 53 | 58 | 5 |
| P02.C05 | Optimal (least-squares and minimax) type III and IV designs | 58 | 63 | 5 |
| P02.C06 | IIR allpass Hilbert pair | 63 | 71 | 8 |
| **P03** | **ANALYTIC SIGNAL, ENVELOPE AND INSTANTANEOUS FREQUENCY: ESTIMATORS AND ERRORS** | 71 | 94 | 23 |
| P03.C01 | Exactness and leakage of the DFT analytic signal | 71 | 77 | 6 |
| P03.C02 | Strict discrete Bedrosian theorem | 77 | 83 | 6 |
| P03.C03 | Instantaneous frequency estimators | 83 | 92 | 9 |
| P03.C04 | Minimum-phase and cepstral folding | 92 | 94 | 2 |
| **P04** | **DISCRETE KRAMERS-KRONIG, CONJUGATE FUNCTIONS AND KERNEL TRANSFORMS** | 94 | 121 | 27 |
| P04.C01 | Discrete Kramers-Kronig relations | 94 | 101 | 7 |
| P04.C02 | Discrete conjugate function and Poisson kernels | 101 | 114 | 13 |
| P04.C03 | Hilbert pairs of wavelets | 114 | 121 | 7 |
| **P05** | **FINITE RADON TRANSFORM ON Z_P**2, Z_N**2 AND FINITE-FIELD PLANES** | 121 | 163 | 42 |
| P05.C01 | Lines, directions and incidence on Z_p**2 (p prime) | 121 | 146 | 25 |
| P05.C02 | Composite sizes Z_N**2 and generalised directions | 146 | 154 | 8 |
| P05.C03 | Finite fields and Hadamard lattices | 154 | 158 | 4 |
| P05.C04 | Finite ridgelets and orthonormal bases | 158 | 163 | 5 |
| **P06** | **MOJETTE TRANSFORM AND KATZ UNIQUENESS CRITERION** | 163 | 189 | 26 |
| P06.C01 | Definition, directions and bins | 163 | 173 | 10 |
| P06.C02 | Ghosts (null functions) and the Katz criterion | 173 | 181 | 8 |
| P06.C03 | Reconstruction by corner removal | 181 | 189 | 8 |
| **P07** | **DISCRETE TOMOGRAPHY: X-RAYS, RYSER, SWITCHING COMPONENTS AND UNIQUENESS** | 189 | 207 | 18 |
| P07.C01 | Two directions (binary matrices) | 189 | 200 | 11 |
| P07.C02 | More than two directions | 200 | 207 | 7 |
| **P08** | **BEYLKIN, PSEUDO-POLAR FFT, FAST SLANT STACK, LINOGRAM AND DYADIC FAST RADON** | 207 | 226 | 19 |
| P08.C01 | Definitions at the level of the literature | 207 | 217 | 10 |
| P08.C02 | Dyadic fast discrete Radon (Gotz-Druckmuller, Brady, Press) | 217 | 226 | 9 |
| **P09** | **FILTERED BACK-PROJECTION: EXACT DISCRETE RAMP, SHEPP-LOGAN, COSINE, HAMMING AND HANN KERNELS** | 226 | 270 | 44 |
| P09.C01 | Continuous inversion and the ramp filter | 226 | 230 | 4 |
| P09.C02 | Exact spatial ramp kernels (detector spacing tau; below tau = 1, restore by h[n] -> h[n]/tau**2 and H(f) in cycles per sample) | 230 | 241 | 11 |
| P09.C03 | Windowed ramp filters (H(f) = abs(f)*W(f), abs(f) <= 1/2; every kernel here has zero DC and was checked by direct summation of the DTFT) | 241 | 250 | 9 |
| P09.C04 | Structure of the Shepp-Logan kernel | 250 | 255 | 5 |
| P09.C05 | Parallel-beam FBP algorithm and checks | 255 | 262 | 7 |
| P09.C06 | Fan-beam and short-scan geometry | 262 | 270 | 8 |
| **P10** | **FOURIER RECONSTRUCTION, GRIDDING AND INTERPOLATION ERROR TERMS** | 270 | 288 | 18 |
| P10.C01 | Direct Fourier reconstruction | 270 | 275 | 5 |
| P10.C02 | Gridding algorithm (Jackson-Meyer-Nishimura) | 275 | 288 | 13 |
| **P11** | **ALGEBRAIC RECONSTRUCTION: KACZMARZ, ART, SIRT, SART AND KRYLOV METHODS** | 288 | 310 | 22 |
| P11.C01 | Kaczmarz and ART | 288 | 299 | 11 |
| P11.C02 | Landweber, SIRT and SART | 299 | 310 | 11 |
| **P12** | **SINOGRAM RANGE CONDITIONS, ILL-POSEDNESS AND REGULARISED INVERSION** | 310 | 339 | 29 |
| P12.C01 | Range conditions (Helgason-Ludwig and discrete counterparts) | 310 | 319 | 9 |
| P12.C02 | Ill-posedness and singular values | 319 | 329 | 10 |
| P12.C03 | Regularised inversion with error laws | 329 | 339 | 10 |
| **P13** | **DISCRETE ABEL, MELLIN-ABEL, HOUGH, RIDGELET AND CURVELET LINKS** | 339 | 361 | 22 |
| P13.C01 | Abel transform and its discrete forms | 339 | 348 | 9 |
| P13.C02 | Hough transform discretisation | 348 | 355 | 7 |
| P13.C03 | Ridgelets and curvelets (definition level) | 355 | 361 | 6 |
| **P14** | **TOEPLITZ, HANKEL, CIRCULANT AND CAUCHY VIEWS** | 361 | 382 | 21 |
| P14.C01 | Circulant and block-circulant structure | 361 | 365 | 4 |
| P14.C02 | Toeplitz structure of filtering | 365 | 374 | 9 |
| P14.C03 | Hankel and Cauchy views of the Hilbert matrix | 374 | 382 | 8 |
| **P15** | **DISCRETE HILBERT TRANSFORM: WORKED VALUES, TRIGONOMETRIC IDENTITIES AND EXACT PAIRS** | 382 | 422 | 40 |
| P15.C01 | Circulant kernels for small N (the inverse DFT of the multiplier, h_N[n] for n = 0..N-1; values checked against the DFT) | 382 | 391 | 9 |
| P15.C02 | Trigonometric identities behind the circulant kernels | 391 | 399 | 8 |
| P15.C03 | Exact discrete Hilbert pairs for bandlimited sequences (bandlimit below pi, so the sampled continuous pair is exact; every row checked numerically with the kernel summed over abs(n) <= 40000, error below 2e-4) | 399 | 411 | 12 |
| P15.C04 | Hilbert transform of short vectors on Z_8 (values rounded to 6 digits, DFT multiplier with the Nyquist bin zero) | 411 | 422 | 11 |
| **P16** | **FINITE RADON TRANSFORM: WORKED EXAMPLES, SPECIAL IMAGES AND ALGEBRA** | 422 | 447 | 25 |
| P16.C01 | Worked example on Z_3**2 | 422 | 431 | 9 |
| P16.C02 | Images with known finite Radon transforms (checked by direct evaluation for p = 5, 7, 11) | 431 | 442 | 11 |
| P16.C03 | Algebraic properties of the finite Radon transform (verified exactly or to 1e-12) | 442 | 447 | 5 |
| **P17** | **MOJETTE AND DISCRETE TOMOGRAPHY: TABLES OF CASES, GHOSTS AND COUNTS** | 447 | 487 | 40 |
| P17.C01 | Katz criterion on concrete cases (image P x Q, nullity = max(0, P - sum abs(p_i))*max(0, Q - sum abs(q_i)), all verified by exact rank over the rationals) | 447 | 464 | 17 |
| P17.C02 | Ghost polynomials (coefficients of g(x, y) = prod (1 - x**p_i*y**q_i), listed as the array g[k][l] for the monomials x**k*y**l after shifting the lowest exponents to 0; checked to have zero projection in every listed direction) | 464 | 472 | 8 |
| P17.C03 | Mojette worked example (3 x 3 image f(k, l) = 3*l + k + 1, i.e. rows l = 0, 1, 2 hold 1 2 3 / 4 5 6 / 7 8 9, bins b = p*l - q*k) | 472 | 476 | 4 |
| P17.C04 | Counts of binary matrices (exact enumeration or row-by-row dynamic programming) | 476 | 487 | 11 |
| **P18** | **ABEL AND RADON PAIRS, PHANTOMS AND KERNEL TABLES** | 487 | 502 | 15 |
| P18.C01 | Abel transform pairs F(y) = 2*integral(0..inf) f(sqrt(y**2 + u**2)) du (each pair checked by Simpson quadrature at several y; the transform of a radially symmetric function is its projection) | 487 | 494 | 7 |
| P18.C02 | Radon transform pairs of standard phantoms (centred; s the signed distance of the line from the origin, theta the angle of its normal; checked by numerical line integration at several (theta, s)) | 494 | 502 | 8 |
| **P19** | **FBP KERNEL TABLES, FIR PEAK LAWS, PARKER VALUES AND HILBERT MATRIX CASES** | 502 | 529 | 27 |
| P19.C01 | Spectral values of the discrete ramp filters (tau = 1; every value is the closed-form response, and the kernels reproduce them by direct DTFT summation to 2e-5) | 502 | 510 | 8 |
| P19.C02 | Kernel tails (verified numerically at n = 1000 and 1001) | 510 | 514 | 4 |
| P19.C03 | Rectangular type III Hilbert design, derivative law and peak values (verified numerically) | 514 | 518 | 4 |
| P19.C04 | Parker weights (gamma_m = 0.3 rad, values computed from the definition) | 518 | 520 | 2 |
| P19.C05 | Fan-beam coordinates (checked by elementary geometry) | 520 | 523 | 3 |
| P19.C06 | Hilbert matrix cases | 523 | 529 | 6 |
| **P20** | **FURTHER IDENTITIES: HILBERT, RADON, KACZMARZ AND HIGHER-DIMENSIONAL FINITE RADON** | 529 | 567 | 38 |
| P20.C01 | Further discrete Hilbert identities | 529 | 535 | 6 |
| P20.C02 | Ideal FIR taps (exact values; type III has odd length M + 1 and type IV even length M + 1 with half-integer offsets) | 535 | 543 | 8 |
| P20.C03 | Interpolation in back-projection and view counts | 543 | 549 | 6 |
| P20.C04 | Continuous Radon identities used in discretisations (each checked on Gaussian test cases) | 549 | 556 | 7 |
| P20.C05 | Kaczmarz, Cimmino and classical iterations (algebraic identities, verified numerically) | 556 | 561 | 5 |
| P20.C06 | Finite Radon transform in higher dimension (hyperplane sums on Z_p**d) | 561 | 567 | 6 |
| **P21** | **PROJECTOR VIEW, FRACTIONAL HILBERT TRANSFORMS AND COUNTING FORMULAS** | 567 | 575 | 8 |
| P21.C01 | Projector and phase-shift structure on Z_N | 567 | 572 | 5 |
| P21.C02 | Counting binary matrices with prescribed margins | 572 | 575 | 3 |
| **P22** | **MOJETTE DESIGN: MINIMAL PROJECTION SETS, BIN SPACING AND FRT COSTS** | 575 | 586 | 11 |
| P22.C01 | Minimal Mojette sets and redundancy (all unique cases verified by exact rank) | 575 | 581 | 6 |
| P22.C02 | Finite Radon costs for concrete primes (direct additions p**3 - p against the Fourier route p**2*log2(p), without constants) | 581 | 586 | 5 |
| **P23** | **HALF-SAMPLE ALLPASS, CUTOFF RAMPS AND FILTER-FACTOR TABLES** | 586 | 593 | 7 |
| P23.C01 | First-order half-sample allpass (a = 1/3, A(z) = (a + z**-1)/(1 + a*z**-1), unit modulus; phase error against the ideal -w/2 measured in radians) | 586 | 588 | 2 |
| P23.C02 | Ramp filters with a cutoff below Nyquist | 588 | 590 | 2 |
| P23.C03 | Filter-factor tables for regularisation (x = omega*sigma**2 for Landweber and r = sigma**2/lambda for Tikhonov, arithmetic values) | 590 | 593 | 3 |
| **P24** | **FALLBACK AND APPROXIMATION METHODS: DISCRETE HILBERT AND RADON TRANSFORMS** | 593 | 692 | 99 |
| P24.C01 | Diagnosis and method selection | 593 | 603 | 10 |
| P24.C02 | Fast approximate Radon and back-projection algorithms | 603 | 614 | 11 |
| P24.C03 | NUFFT gridding and Toeplitz normal equations | 614 | 624 | 10 |
| P24.C04 | Limited-angle and sparse-view reconstruction with priors | 624 | 634 | 10 |
| P24.C05 | Krylov, low-rank and sketching solvers with early stopping | 634 | 644 | 10 |
| P24.C06 | Primal-dual, ADMM, FISTA and ordered-subset acceleration | 644 | 656 | 12 |
| P24.C07 | Hilbert transformer design, sparse, Remez, least squares and multirate | 656 | 669 | 13 |
| P24.C08 | Envelope and frequency alternatives, Teager, EMD and relatives | 669 | 681 | 12 |
| P24.C09 | Certification and error control | 681 | 692 | 11 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `discrete-hilbert-radon-transforms.md`, 1062 lines, SHA-256 `873e6bcf5681ea278861b4930fe0ad558cb3e9a7874dc2ecda9862fa4b2b71cd` |
| Table rows parsed | 128 |
| Rule lines parsed | 564 |
| **Leaves emitted below** | **692** |
| Source pipe-lines accounted for | 182 = 128 rows + 564 rule rows + 15 header rows + 15 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 692 of 692 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — DISCRETE HILBERT TRANSFORM: EXACT KERNELS AND OPERATOR FACTS  (leaves 0..35)


#### P01.C01 Ideal kernel on Z, norms and boundedness  (leaves 0..7, 8 leaves)

> Scope: Exhaustive catalog of the discrete Hilbert and Radon families of transforms and their inverses: the discrete Hilbert transform on Z and Z_N (exact kernel 2/(pi*n) for odd n, periodised cot kernels for even and odd N, DFT-based transform with its Nyquist and DC conventions, circulant and Toeplitz algebra), FIR types III/IV and IIR allpass Hilbert transformers (exact coefficients, half-band relation, Gibbs constants, measured window, least-squares and minimax errors, image-rejection formulas), the analytic signal with envelope and instantaneous-frequency estimators and their noise laws, the strict discrete Bedrosian theorem, discrete Kramers-Kronig and minimum-phase folding, discrete conjugate functions, Poisson, Cauchy and Stieltjes kernels and the alternate-point Hilbert quadrature, discrete Hilbert pairs of wavelets (Selesnick, dual-tree), the finite Radon transform on Z_p**2, Z_N**2 and finite-field planes (exact inversion, projection-slice theorem, range, singular values, incidence codes, finite ridgelets), the Mojette transform and Katz criterion, discrete tomography (Ryser, Gale-Ryser, switching components, ghosts, Gardner-Gritzmann, complexity), Beylkin discrete Radon, pseudo-polar FFT, fast slant stack, linogram and fast hierarchical Radon/Hough algorithms, filtered back-projection with exact discrete ramp, Shepp-Logan, cosine, Hamming and Hann kernels, fan-beam and short-scan formulas, Fourier reconstruction and gridding, algebraic reconstruction (Kaczmarz, ART, SIRT, SART, CGLS) with convergence statements, sinogram range conditions, ill-posedness, Tikhonov, truncated SVD and total-variation regularisation, discrete Abel, Mellin-Abel, Hough, ridgelet and curvelet links, Toeplitz, Hankel and circulant views, and a fallback part on fast approximate, gridding, sparse-view, Krylov, splitting and empirical-mode methods. Pairs, identities and counts were machine-checked in pure Python unless marked as textbook statements.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `b509860e` | `Rule` | `Kernel values` | `h[n] = 2/(pi*n) for odd n and 0 for even n (including n = 0) has h[+-1] = +-0.636620, h[+-3] = +-0.212207, h[+-5] = +-0.127324, h[+-7] = +-0.090946, h[+-9] = +-0.070736, h[+-11] = +-0.057875, h[+-13] = +-0.048971, h[+-15] = +-0.042441 (h is odd, h[-n] = -h[n])` |
| 1 | `fd289f48` | `Rule` | `Unit l2 norm of the kernel` | `sum_n h[n]**2 = (8/pi**2)*sum_(n odd, n>0) 1/n**2 = (8/pi**2)*(pi**2/8) = 1, consistent with the unit-modulus response -i*sgn(w) and Parseval` |
| 2 | `8999b87d` | `Rule` | `Kernel is not absolutely summable` | `sum_(odd n, abs(n)<=L) abs(h[n]) = (4/pi)*sum_(odd n<=L) 1/n grows like (2/pi)*ln L, so the ideal transformer is not BIBO stable (bounded input x[n] = sgn(h[-n]) on abs(n) <= L gives output h*x at n = 0 of size (2/pi)*ln L)` |
| 3 | `221a0a5b` | `Rule` | `Operator is an isometry on the subspace X(0) = X(pi) = 0` | `on l2(Z) it has norm 1, annihilates exactly the DC and Nyquist spectral lines, and H applied twice gives -I on that subspace` |
| 4 | `f9561d84` | `Rule` | `Boundedness on l**p` | `the discrete Hilbert transform with kernel h is bounded on l**p(Z) for 1 < p < infinity, unbounded on l**1 and on l**infinity, and of weak type (1,1) (discrete Riesz/Calderon-Zygmund theory, textbook statement not machine-checked)` |
| 5 | `74ede712` | `Rule` | `Orthogonality` | `for real x in l2, sum_n x[n]*(Hx)[n] = 0 because the response -i*sgn(w) is purely imaginary and odd, so <x, Hx> = integral of -i*sgn(w)*abs(X(w))**2 dw/(2*pi) = 0` |
| 6 | `c82dc74c` | `Rule` | `Commutation: H commutes with every shift and with every LTI system, and anticommutes with modulation by (-1)**n up to the swap w` | `w + pi (H{(-1)**n*x} = -(-1)**n*H{x} for kernels of odd support, because h[n]*(-1)**n = -h[n])` |
| 7 | `567ae39e` | `Rule` | `Time reversal` | `H{x[-n]}[n] = -(Hx)[-n] (the output of reversed input is the negative of the reversed output), so H maps even sequences to odd sequences and odd sequences to even sequences` |


#### P01.C02 Hilbert-type inequalities and finite sections  (leaves 8..12, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 8 | `4aefbdce` | `Rule` | `Hilbert matrix norm` | `the infinite Hilbert matrix (1/(i + j + 1))_(i,j>=0) has operator norm pi on l2 (Hilbert inequality, best constant pi, spectrum [0, pi] purely continuous)` |
| 9 | `b7a42f3b` | `Rule` | `Slow convergence of finite Hilbert matrices` | `the n x n sections of (1/(i + j + 1)) have spectral norms 1.69594 (n = 8), 1.99843 (n = 32), 2.21686 (n = 128), 2.30381 (n = 256), approaching pi only logarithmically in n (power-iteration values)` |
| 10 | `49fdd146` | `Rule` | `Finite Toeplitz section of the ideal transformer` | `T_n with entries h[j - k] is real skew-symmetric with spectral norm < 1, measured 0.97733 (n = 4), 0.99997 (n = 8), 0.999995 (n = 16 to 64), tending to 1 from below` |
| 11 | `227c46b2` | `Rule` | `Avram-Parter singular-value law` | `since the symbol -i*sgn(w) has constant modulus 1, all but o(n) singular values of T_n(h) tend to 1 (the finite sections are almost orthogonal), and T_n(h) has zero eigenvalue at least for odd n (skew-symmetric of odd order)` |
| 12 | `55fe8280` | `Rule` | `Skew-symmetric section` | `T_n(h)**T = -T_n(h), so eigenvalues come in pairs +-i*s and the Hermitian matrix i*T_n(h) has spectrum symmetric about 0` |


#### P01.C03 Z_N Hilbert transform and its DFT multiplier  (leaves 13..31, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 13 | `3eb50561` | `Rule` | `Multiplier on Z_N for even N` | `m[0] = 0, m[k] = -i for 1 <= k < N/2, m[N/2] = 0, m[k] = +i for N/2 < k < N; the Nyquist line is annihilated (sgn(pi) read as 0)` |
| 14 | `ecf159a4` | `Rule` | `Multiplier on Z_N for odd N` | `m[0] = 0, m[k] = -i for 1 <= k <= (N-1)/2, m[k] = +i for (N+1)/2 <= k <= N-1 (no Nyquist bin exists)` |
| 15 | `5171d7cc` | `Rule` | `Even-N circulant kernel` | `h_N[n] = (2/N)*cot(pi*n/N) for odd n and 0 for even n, the inverse DFT of the multiplier (verified for N = 6, 8, 10, 12); it equals the periodic summation sum_m h[n + m*N] of the ideal kernel` |
| 16 | `79159b25` | `Rule` | `Odd-N circulant kernel` | `h_N[n] = (1/N)*(cot(pi*n/N) - cos(pi*n)/sin(pi*n/N)) = (cos(pi*n/N) - (-1)**n)/(N*sin(pi*n/N)) for n != 0 and h_N[0] = 0 (verified for N = 5, 7, 9, 11)` |
| 17 | `26f6d9b8` | `Rule` | `N = 8 circulant kernel values` | `h_8 = [0, 0.603553, 0, 0.103553, 0, -0.103553, 0, -0.603553] with 0.603553 = (1 + sqrt(2))/4 and 0.103553 = (sqrt(2) - 1)/4` |
| 18 | `fd145367` | `Rule` | `N = 7 circulant kernel values` | `h_7 = [0, 0.625898, -0.068796, 0.179137, -0.179137, 0.068796, -0.625898]` |
| 19 | `c356cf72` | `Rule` | `Kernel symmetry` | `h_N[N - n] = -h_N[n], so the circulant matrix is real skew-symmetric; the even-N kernel vanishes at even n and satisfies h_N[N/2 + j] = -h_N[N/2 - j]` |
| 20 | `6e9dfc2f` | `Rule` | `Square of the operator (even N)` | `H**2 x = -x + mean(x) + (X[N/2]/N)*(-1)**n, i.e. H**2 = -(I - P_0 - P_(N/2)) with P_0, P_(N/2) the rank-one projectors onto the constant and the Nyquist vector (verified to 4e-16)` |
| 21 | `ddb6a1aa` | `Rule` | `Square of the operator (odd N)` | `H**2 = -(I - P_0), so H is an isometry on the zero-mean subspace of dimension N - 1` |
| 22 | `b9c1a4f0` | `Rule` | `Spectrum of the circulant H (even N)` | `eigenvalue -i with multiplicity N/2 - 1, +i with multiplicity N/2 - 1, and 0 with multiplicity 2; (odd N): -i and +i each with multiplicity (N - 1)/2 and 0 with multiplicity 1` |
| 23 | `b0b5e06d` | `Rule` | `Rank and null space` | `rank H = N - 2 (even N) or N - 1 (odd N); the null space is spanned by the constant vector and, for even N, by (-1)**n` |
| 24 | `07b7d4ee` | `Rule` | `Orthogonality on Z_N` | `for real x, sum_n x[n]*(Hx)[n] = 0 (H real skew-symmetric) and sum_n abs(Hx[n])**2 = sum_n abs(x[n])**2 - abs(X[0])**2/N - abs(X[N/2])**2/N (even N)` |
| 25 | `79b11505` | `Rule` | `Real-sequence formula` | `for real x of even length N, (Hx)[n] = (2/N)*sum_(k=1..N/2-1) (Re X[k]*sin(2*pi*k*n/N) + Im X[k]*cos(2*pi*k*n/N)) (verified to 5e-15 for N = 16)` |
| 26 | `d71b6c9c` | `Rule` | `Consistency with conjugate functions: H sends cos(2*pi*k*n/N) to sin(2*pi*k*n/N) and sin(2*pi*k*n/N) to -cos(2*pi*k*n/N) for 0 < k < N/2, the discrete analogue of the conjugate-function rule cos` | `sin, sin -> -cos` |
| 27 | `f447e890` | `Rule` | `Cost via FFT` | `two transforms of length N (one forward, one inverse) and N multiplications by 0, +-i (sign changes and swaps only), O(N*log N) in total; for real input a real-to-complex transform of N/2 + 1 bins halves the work` |
| 28 | `7b111077` | `Rule` | `Direct convolution cost` | `an M-tap FIR approximation costs about M/4 multiplications per sample for the ideal type III taps (half of the taps vanish and antisymmetry pairs the rest)` |
| 29 | `98b41f4c` | `Rule` | `Periodic wrap-around error` | `applying the DFT Hilbert transform to a non-periodic record treats it as periodic; the output is exact only for combinations of whole-bin sinusoids with 0 < k < N/2` |
| 30 | `9e245ddf` | `Rule` | `Overlap-save use of a length-M FIR approximation h~` | `with block length N, N - M + 1 output samples per block are valid and M - 1 are discarded, the input blocks overlapping by M - 1 samples` |
| 31 | `38c78dd0` | `Rule` | `Number-theoretic Hilbert transform (Kak)` | `the discrete Hilbert transform extends to Z_p with p prime by replacing e**(2*pi*i/N) with an element of the finite field, and produces orthogonal discrete sequences (definition level, not machine-checked)` |


#### P01.C04 Library conventions for the analytic signal  (leaves 32..35, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 32 | `196dd17b` | `Rule` | `DFT analytic-signal weights (even N)` | `h_a = [1, 2, ..., 2, 1, 0, ..., 0] with 1 at k = 0 and k = N/2, 2 for 1 <= k < N/2 and 0 for N/2 < k < N, giving x_a = IFFT(FFT(x)*h_a) with Re x_a = x exactly for real x` |
| 33 | `c4ce43f6` | `Rule` | `DFT analytic-signal weights (odd N)` | `h_a[0] = 1, h_a[k] = 2 for 1 <= k <= (N-1)/2 and 0 otherwise` |
| 34 | `54ee2a6c` | `Rule` | `Library return values` | `scipy.signal.hilbert and MATLAB hilbert both return the analytic signal x + i*H{x} with these weights (not the Hilbert transform alone); the Hilbert transform is the imaginary part of the output, and the DC and Nyquist lines stay in the real part` |
| 35 | `5ae735d0` | `Rule` | `Zero-phase real part` | `the real part of x_a equals x to rounding error for real input, a useful self-check of an analytic-signal implementation` |


### Part P02 — FIR AND IIR HILBERT TRANSFORMERS: EXACT FORMULAS AND MEASURED ERRORS  (leaves 36..70)


#### P02.C01 Type III (odd length M + 1, M even) exact truncation  (leaves 36..44, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 36 | `8691c3f5` | `Rule` | `Ideal type III taps` | `h[n] = 2/(pi*(n - M/2)) for n - M/2 odd and 0 for n - M/2 even (including the centre); M = 6 gives [-0.212207, 0, -0.636620, 0, 0.636620, 0, 0.212207]` |
| 37 | `b069b539` | `Rule` | `Rectangular type III amplitude` | `H(w) = -i*e**(-i*w*M/2)*A(w) with A(w) = sum_(k odd, 1<=k<=M/2) (4/(pi*k))*sin(k*w), the partial sum of the Fourier series of the unit square wave on (0, pi)` |
| 38 | `f2071008` | `Rule` | `Gibbs limit of the rectangular design: max_w A(w)` | `(2/pi)*Si(pi) = 1.178980 as M -> infinity (17.9 percent overshoot) near w = 0 and w = pi, independent of M` |
| 39 | `dc6bf0a7` | `Rule` | `Measured peak of A(w) for the rectangular type III design` | `1.273240 (M = 2), 1.200422 (M = 6), 1.188357 (M = 10), 1.180284 (M = 30), 1.179113 (M = 100), 1.178988 (M = 402)` |
| 40 | `c19f2724` | `Rule` | `Rectangular amplitude at the band centre` | `A(pi/2) = 1.273240 (M = 2), 0.848826 (M = 6), 1.103474 (M = 10), 0.921583 (M = 14), 1.063054 (M = 18); the error at w = pi/2 alternates in sign and decays like 1/M` |
| 41 | `c82c7647` | `Rule` | `Choice of M for the ideal taps` | `for M = 4m the end taps h[0] = h[M] = 0 and the filter is effectively of length M - 1, so use M = 4m + 2 (length 4m + 3) to have nonzero end taps` |
| 42 | `b9d96122` | `Rule` | `Operation count of the ideal design with M = 4m + 2` | `2m + 2 nonzero taps, hence m + 1 multiplications per output sample after pairing antisymmetric taps` |
| 43 | `4d1e2a8f` | `Rule` | `Chebyshev form of the amplitude` | `a type III amplitude is A(w) = sin(w)*sum_(k=0..M/2-1) c_k*cos(k*w), a trigonometric polynomial times sin(w), since sin(k*w) = sin(w)*U_(k-1)(cos w) with U the Chebyshev polynomial of the second kind` |
| 44 | `70e3f37f` | `Rule` | `Forced zeros of type III` | `A(0) = A(pi) = 0, so the approximation band must be [w1, pi - w1]; no type III filter can have unit amplitude at w = 0 or w = pi` |


#### P02.C02 Type IV (even length, M odd) exact truncation  (leaves 45..49, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 45 | `30e03173` | `Rule` | `Ideal type IV taps` | `h[n] = 1/(pi*(n - M/2)) at half-integer offsets n - M/2 (sin**2 of a half-integer multiple of pi/2 equals 1/2), verified by numerical inverse DTFT: h = 0.636620 at offset +-1/2 and 0.212207 at offset +-3/2` |
| 46 | `cf267e55` | `Rule` | `Rectangular type IV amplitude` | `A(w) = sum_(j=1..(M+1)/2) (2/(pi*(j - 1/2)))*sin((j - 1/2)*w); for M = 9 it equals 0.991777 at w = pi/2 and 0.999026 at w = 0.9*pi` |
| 47 | `db879fd8` | `Rule` | `Chebyshev form of type IV` | `A(w) = sin(w/2)*sum_(k=0..(M-1)/2) b_k*cos(k*w), a forced zero at w = 0 only and a free value at w = pi, so the band [w1, pi] can be approximated` |
| 48 | `a16f774e` | `Rule` | `Half-sample delay of type IV` | `the group delay is M/2 samples (odd multiple of 1/2), so its output is misaligned with a delayed integer-delay copy of the input and the analytic signal needs a fractional-delay branch` |
| 49 | `b30b0b0d` | `Rule` | `Type IV bandwidth and cost` | `having no zero at the Nyquist frequency makes type IV the choice for bands reaching pi; its taps h = 1/(pi*(n - M/2)) are all nonzero, costing twice the multiplications of type III for the same length` |


#### P02.C03 Half-band relation  (leaves 50..52, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 50 | `c8d8de35` | `Rule` | `Hilbert transformer from a half-band lowpass` | `with g[n] = sin(pi*n/2)/(pi*n) the ideal half-band lowpass (G(w) = 1 for abs(w) < pi/2), h[n] = 2*g[n]*sin(pi*n/2) (checked for n = 1..11), i.e. H(w) = -i*(G(w - pi/2) - G(w + pi/2))` |
| 51 | `da2dc317` | `Rule` | `Zeros at even offsets` | `the half-band property g[2m] = 0 for m != 0 is what makes every second tap of the ideal Hilbert transformer vanish` |
| 52 | `547af288` | `Rule` | `Hilbert transformer as shifted half-band` | `for any real symmetric half-band lowpass g with G(w) + G(w + pi) = 1 (g[2m] = delta[m]/2), the odd-tap filter 2*g[n]*sin(pi*n/2) has response -i*(2*G(w - pi/2) - 1) on 0 < w < pi, so the Hilbert amplitude error at w is twice the half-band error at w - pi/2` |


#### P02.C04 Windowed type III designs (measured max abs(A(w) - 1) on the band, ideal taps times window)  (leaves 53..57, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 53 | `1e719253` | `Rule` | `Windowed design table, M = 30 and M = 60, band [0.1*pi, 0.9*pi]` | `rectangular 0.09982 and 0.06731; Hamming 0.02189 and 0.00268; Hann 0.02226 and 0.00372; Blackman 0.09888 and 0.00035` |
| 54 | `60c481fc` | `Rule` | `Windowed design table, M = 60, band [0.05*pi, 0.95*pi]` | `rectangular 0.09791; Hamming 0.01857; Hann 0.02226; Blackman 0.09888 (the band edge sets the floor: the window transition width must fit inside [0, w1])` |
| 55 | `9df383af` | `Rule` | `Kaiser-window type III designs (measured, band [0.1*pi, 0.9*pi])` | `beta = 3, M = 30 gives 0.017874; beta = 5, M = 30 gives 0.01446 and M = 60 gives 0.002123; beta = 8, M = 60 gives 0.000151` |
| 56 | `31bcec18` | `Rule` | `Kaiser-window type III designs (measured, band [0.05*pi, 0.95*pi])` | `beta = 5, M = 60 gives 0.013434; beta = 8, M = 60 gives 0.085169 (a larger beta widens the transition into the band)` |
| 57 | `0266c718` | `Rule` | `Window rule for Hilbert transformers` | `the amplitude error is limited by the window main-lobe width compared with w1, not by sidelobes alone; a window with main-lobe half-width above w1 leaves a ripple of order one near the band edges (rows above)` |


#### P02.C05 Optimal (least-squares and minimax) type III and IV designs  (leaves 58..62, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 58 | `746e4d3c` | `Rule` | `Least-squares type III` | `the coefficients c solve the normal equations G*c = r with G[j,k] = integral over the band of sin(j*w)*sin(k*w) dw and r[j] = integral of sin(j*w) dw, measured maximum error 0.054269 for M = 20 on [0.1*pi, 0.9*pi]` |
| 59 | `74af6407` | `Rule` | `Minimax type III by Lawson iteration (weights w_i <- w_i*abs(e_i), 300 passes; values are upper bounds on the minimax error)` | `M = 10, 20, 30 give 0.1018, 0.02278, 0.002709 on [0.1*pi, 0.9*pi] and 0.3004, 0.1329, 0.04259 on [0.05*pi, 0.95*pi]` |
| 60 | `0fbd20a3` | `Rule` | `Minimax type IV by Lawson iteration (upper bounds)` | `M = 9, 19, 29 give 0.1329, 0.02059, 0.00355 on [0.1*pi, pi] and 0.3415, 0.1227, 0.04758 on [0.05*pi, pi]` |
| 61 | `e2f306f8` | `Rule` | `Rapid decay of the minimax error` | `passing from M = 10 to 20 to 30 at fixed w1 = 0.1*pi reduces the Lawson upper bound by factors 4.5 and 8.4 (values above), i.e. faster than any fixed power of M for fixed w1` |
| 62 | `d7ae05da` | `Rule` | `Remez exchange for Hilbert transformers` | `the weighted approximation problem of A(w) = sin(w)*P(cos w) (type III) or sin(w/2)*P(cos w) (type IV) to 1 has a Haar subspace after dividing by the forced-zero factor, so the equiripple solution exists, is unique and has M/2 + 1 alternations (type III, M/2 coefficients) by the alternation theorem` |


#### P02.C06 IIR allpass Hilbert pair  (leaves 63..70, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 63 | `dac9b3d6` | `Rule` | `Allpass section of z**-2` | `A_a(z) = (a**2 - z**-2)/(1 - a**2*z**-2), abs(a) < 1, realised as y[n] = a**2*(x[n] + y[n-2]) - x[n-2]; poles at z = +-a, zeros at z = +-1/a, magnitude exactly 1 on the unit circle` |
| 64 | `f01b34ce` | `Rule` | `Eight-pole Hilbert pair (Niemitalo coefficients)` | `path A = z**-1 * prod_i A_(a_i)(z) with a = 0.6923878, 0.9360654322959, 0.9882295226860, 0.9987488452737 and path B = prod_i A_(b_i)(z) with b = 0.4021921162426, 0.8561710882420, 0.9722909545651, 0.9952884791278 (a unit delay precedes the first set)` |
| 65 | `0d7b9887` | `Rule` | `Phase accuracy of the eight-pole pair` | `abs(arg(B(e**(i*w))/A(e**(i*w))) - 90 degrees) <= 0.7032 degrees on [0.002*pi, 0.998*pi] (0.7019 on [0.02*pi, 0.98*pi]), measured on a 10**5-point grid; both branches have unit magnitude exactly` |
| 66 | `8b88b87c` | `Rule` | `Image rejection of a phase error` | `if the quadrature branch has gain g and phase error delta, the ratio of the negative-frequency to the positive-frequency component of x_a = path1 + i*path2 is abs((1 - g*e**(-i*delta))/(1 + g*e**(i*delta))); for g = 1 this is tan(delta/2), about delta/2` |
| 67 | `d50f558d` | `Rule` | `Image rejection numbers` | `delta = 0.7032 degrees gives -44.24 dB; a gain error g = 1.01 with delta = 0 gives -46.06 dB (about 20*log10(0.005)); delta = 0.05 rad gives -32.04 dB` |
| 68 | `95b182b6` | `Rule` | `Half-band origin of IIR Hilbert pairs` | `the two allpass branches of an allpass-based half-band IIR filter (Renfors-Saramaki, Schussler-Steffen), frequency-shifted by pi/2, form a Hilbert pair whose phase-difference ripple equals the half-band stopband ripple (textbook construction, not machine-checked)` |
| 69 | `82151b22` | `Rule` | `Order versus bandwidth` | `for a pair approximating 90 degrees on [w1, pi - w1] the phase error decreases geometrically with the number of sections at fixed w1 and grows as w1 shrinks; an elliptic-function design is optimal in the equiripple sense (textbook)` |
| 70 | `9e90754d` | `Rule` | `First-order allpass for fractional delay` | `A(z) = (a + z**-1)/(1 + a*z**-1) has DC group delay (1 - a)/(1 + a), so a = (1 - tau)/(1 + tau) gives delay tau; tau = 1/2 gives a = 1/3 (used for half-sample delay in Hilbert-pair wavelet design)` |


### Part P03 — ANALYTIC SIGNAL, ENVELOPE AND INSTANTANEOUS FREQUENCY: ESTIMATORS AND ERRORS  (leaves 71..93)


#### P03.C01 Exactness and leakage of the DFT analytic signal  (leaves 71..76, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 71 | `1f1e14a8` | `Rule` | `Exactness condition` | `the DFT analytic signal of a length-N record is exact (Im x_a = H x with the continuous-time meaning) only when the record is a combination of whole-bin sinusoids with bins 0 < k < N/2; DC and Nyquist components appear in the real part with zero imaginary part` |
| 72 | `ea945307` | `Rule` | `Non-integer bin tone, centre error` | `for x[n] = cos(2*pi*3.5*n/N) the error of the DFT-based imaginary part against sin(2*pi*3.5*n/N) is 0.01226 (N = 64), 0.01251 (N = 256), 0.01253 (N = 1024) at the record centre, a constant independent of N` |
| 73 | `6f07d67c` | `Rule` | `Non-integer bin tone, rms error` | `for bins 3.5 the rms error over the record is 0.2436 (N = 64), 0.24231 (N = 256), 0.24223 (N = 1024), and for bins 3.25 it is 0.17022, 0.17058, 0.17092, i.e. N-independent: the leakage error does not decay with record length` |
| 74 | `b8ff8d0d` | `Rule` | `Non-integer bin tone, end error` | `the maximum error for bins 3.5 grows like log N: 1.3907 (N = 64), 2.0862 (N = 256), 2.9115 (N = 1024); the error is concentrated at the two record ends (periodic wrap-around of the sin(w*n) discontinuity)` |
| 75 | `773bf38f` | `Rule` | `Envelope distortion at leakage` | `for bins 3.5 and N = 64 the estimated envelope abs(x_a[n]) ranges over [0.6563, 1.5009] instead of the constant 1; for bins 3.25 over [0.3182, 1.1448]; for an integer bin it is 1 to rounding error` |
| 76 | `fd55db12` | `Rule` | `Remedies for the end error` | `taper with a window and discard ends (record the window-normalised envelope), extend the record by symmetric or AR extrapolation, or use an FIR transformer on a longer record (see the fallback part)` |


#### P03.C02 Strict discrete Bedrosian theorem  (leaves 77..82, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 77 | `36ba7083` | `Rule` | `Strict discrete Bedrosian theorem (DFT form, even N)` | `if a is real with DFT support on bins abs(k) <= b and c is real with DFT support on bins b < abs(k) < N/2 - b, then H{a*c} = a*H{c} exactly (verified to 8e-16 for b = 2, 5, 10, N = 64)` |
| 78 | `94388f2d` | `Rule` | `Closed support fails` | `if c may have a bin exactly at abs(k) = b (or at N/2 - b), the identity can fail; measured error 7.9e-4 for random coefficients with b = 5, N = 64, because the product then has a DC (or Nyquist) component that H deletes while a*Hc keeps` |
| 79 | `4eadda74` | `Rule` | `Overlapping spectra` | `for a on bins 0..10 and c on bins 6..19 (N = 64) the identity fails with error 5.5e-3 (random coefficients), the Bedrosian error being the energy of the product's spectrum on the overlap region` |
| 80 | `5a2f69f6` | `Rule` | `DC edge mechanism` | `for a = cos(w_m*n + alpha), c = cos(w_m*n + beta) the DC term of a*c is cos(alpha - beta)/2 while the DC term of a*Hc is sin(beta - alpha)/2, so H{a*c} != a*H{c} unless sin(beta - alpha) = 0` |
| 81 | `2886c2b7` | `Rule` | `AM-FM tone` | `for x[n] = (1 + m*cos(w_m*n))*cos(w_0*n) with w_m < w_0 and w_0 + w_m < pi (strict, bins on the grid) the analytic signal is (1 + m*cos(w_m*n))*e**(i*w_0*n) exactly and the envelope estimate abs(x_a) = 1 + m*cos(w_m*n) is exact` |
| 82 | `c58c4cc0` | `Rule` | `Carrier-edge condition` | `for a general a the carrier must satisfy w_0 > w_a (a's cutoff) and w_0 < pi - w_a; amplitude modulation indices m > 1 (phase reversals) violate nothing in the theorem but make arg(x_a) jump by pi, and the instantaneous frequency estimate then contains impulses` |


#### P03.C03 Instantaneous frequency estimators  (leaves 83..91, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 83 | `8d539f77` | `Rule` | `Phase-difference IF estimator` | `w_hat[n] = arg(x_a[n+1]*conj(x_a[n])) in (-pi, pi], exact for A*e**(i*(w_0*n + phi)); for A*cos(w_0*n + phi) with the DFT analytic signal it is exact for integer bins` |
| 84 | `007a50d5` | `Rule` | `Central-difference IF estimator` | `w_hat[n] = (1/2)*arg(x_a[n+1]*conj(x_a[n-1])) is unambiguous only for abs(w) < pi/2 and exact for a pure tone; it halves the unambiguous range` |
| 85 | `93a8f14e` | `Rule` | `Noise law of the lag-1 phase-difference estimator` | `for a complex tone A*e**(i*w*n) in complex white Gaussian noise of total variance sigma**2 and SNR = A**2/sigma**2 >> 1, var(w_hat - w) = 1/SNR (Monte Carlo 0.00999 at 20 dB and 0.000996 at 30 dB)` |
| 86 | `611dc60a` | `Rule` | `Noise law of the lag-2 (central) estimator` | `var(w_hat - w) = 1/(4*SNR) for complex white noise (Monte Carlo 2.48e-4 against 2.5e-4 at SNR = 1000), at the price of halving the unambiguous band` |
| 87 | `fd004c05` | `Rule` | `Phase-noise origin` | `at high SNR each phase sample has noise variance sigma**2/(2*A**2) = 1/(2*SNR); the lag-L difference has variance 1/SNR and, divided by L**2, gives 1/(L**2*SNR)` |
| 88 | `b328ad09` | `Rule` | `Threshold effect` | `below an SNR of the order of 10 dB the phase-difference estimator develops cycle slips (phase differences wrapped by 2*pi) and the variance law above no longer applies (textbook FM-threshold behaviour, not machine-checked)` |
| 89 | `5f148cec` | `Rule` | `Instantaneous frequency of a real record from real noise` | `when the analytic signal is formed by a Hilbert transform of noisy real data, the noise in the imaginary part is the Hilbert transform of the real noise and is correlated, so the 1/SNR law is not valid; the MC checks above are for independent complex noise` |
| 90 | `07819ad6` | `Rule` | `DESA-1 (backward-difference energy separation)` | `with Psi[x][n] = x[n]**2 - x[n-1]*x[n+1] and y[n] = x[n] - x[n-1], Omega = arccos(1 - (Psi[y][n] + Psi[y][n+1])/(4*Psi[x][n])) and abs(a[n]) = sqrt(Psi[x][n]/sin(Omega)**2) are exact for A*cos(w*n + phi) (checked: A = 1.7, w = 0.9 recovered to 1e-15)` |
| 91 | `2df9b9e4` | `Rule` | `Teager energy for AM-FM` | `for x[n] = a[n]*cos(phi[n]) with slowly varying a and phi the Teager energy is approximately a[n]**2*sin(phi'[n])**2 with an error of the order of the second differences of a and phi` |


#### P03.C04 Minimum-phase and cepstral folding  (leaves 92..93, 2 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 92 | `6c68a027` | `Rule` | `Folded cepstrum for minimum phase (even N)` | `with c[n] the inverse DFT of log abs(X[k]), the minimum-phase log spectrum is the DFT of c_min[0] = c[0], c_min[n] = 2*c[n] for 1 <= n < N/2, c_min[N/2] = c[N/2], c_min[n] = 0 for N/2 < n < N (verified: exp(DFT(c_min)) reproduces a minimum-phase FIR to 2e-14 for N = 256)` |
| 93 | `f139a76a` | `Rule` | `Phase from magnitude on Z_N` | `for a minimum-phase system the phase is arg X[k] = -(H log abs(X))[k] on Z_N (the discrete Hilbert transform of the log magnitude) when the cepstrum aliasing is negligible; the error is the cepstral tail beyond N/2` |


### Part P04 — DISCRETE KRAMERS-KRONIG, CONJUGATE FUNCTIONS AND KERNEL TRANSFORMS  (leaves 94..120)


#### P04.C01 Discrete Kramers-Kronig relations  (leaves 94..100, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 94 | `877dcb6f` | `Rule` | `Discrete Kramers-Kronig on Z_N (even N)` | `for a real sequence x with x[n] = 0 for N/2 < n < N (causal with half-length support, x[0] and x[N/2] free) the DFT X = X_R + i*X_I satisfies X_I = -H{X_R} exactly, with H the even-N DFT Hilbert transform on the frequency index (verified for N = 32, 64)` |
| 95 | `3e374dac` | `Rule` | `Converse relation` | `X_R[k] = (H{X_I})[k] + x[0] + (-1)**k*x[N/2] for the same sequences (verified for N = 32), i.e. the real part is recovered from the imaginary part up to the two real constants carried by x[0] and x[N/2]` |
| 96 | `ee15bd91` | `Rule` | `Zero-padding for FIR responses` | `a real FIR response of length L is causal with half-length support after zero-padding to N >= 2*L, so the Kramers-Kronig pair holds exactly on the N-point DFT grid; with N < 2*L the relation holds only approximately (time aliasing)` |
| 97 | `ac9e3c73` | `Rule` | `Causality in the time domain` | `for real causal x the odd part satisfies x_o[n] = sgn[n]*x_e[n] (sgn[0] = 0), so x[n] = x_e[n]*(1 + sgn[n]) - x_e[0]*delta[n], the origin of the frequency-domain Hilbert relation Im X = -H{Re X} on the circle` |
| 98 | `fcfe23ed` | `Rule` | `Maclaurin (Ohta-Ishida) discretisation of the continuous Kramers-Kronig integral` | `chi_1(w_j) = (2/pi)*(2*dw)*sum over i with i + j odd of w_i*chi_2(w_i)/(w_i**2 - w_j**2) (alternate-point rule, no singular term); for a Lorentz oscillator 1/(1 - w**2 - 0.3*i*w) with dw = 0.01 and range [0, 600] the error is about 3e-10 at w = 0.5, 0.9, 1.3, 2.0` |
| 99 | `20263112` | `Rule` | `Truncation error of discrete Kramers-Kronig` | `neglecting chi_2 beyond W changes chi_1 by about (2/pi)*integral from W to infinity of chi_2/w dw, which for chi_2 = O(w**-3) is O(W**-3) (one subtraction, e.g. at w = 0, improves it by a further factor w**2/W**2)` |
| 100 | `0a803b14` | `Rule` | `Sum rules on the sampled axis` | `sum_k X_I[k] = 0 and X_I[0] = X_I[N/2] = 0 for real sequences (Hermitian symmetry), the DFT counterparts of the vanishing of the odd part's DC value` |


#### P04.C02 Discrete conjugate function and Poisson kernels  (leaves 101..113, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 101 | `479f8a37` | `Rule` | `Conjugate function on the circle` | `for X(w) = sum_n c_n*e**(i*n*w) the conjugate is X~(w) = sum_n (-i*sgn(n))*c_n*e**(i*n*w) and X + i*X~ = c_0 + 2*sum_(n>0) c_n*e**(i*n*w), the boundary value of the analytic function c_0 + 2*sum_(n>0) c_n*z**n in the unit disc` |
| 102 | `ce911872` | `Rule` | `Discrete (Z_N) conjugate function` | `the even-N or odd-N DFT Hilbert transform above is the conjugate function of the trigonometric polynomial interpolating the data, with the Nyquist coefficient (even N) set to zero` |
| 103 | `29a47c72` | `Rule` | `Poisson extension on Z` | `u(r*e**(i*w)) = sum_n c_n*r**abs(n)*e**(i*n*w) with Poisson kernel sequence P_r[n] = r**abs(n) (0 <= r < 1), conjugate extension v = sum_n (-i*sgn(n))*c_n*r**abs(n)*e**(i*n*w), and u + i*v analytic in the disc` |
| 104 | `c2e38830` | `Rule` | `Periodised discrete Poisson kernel` | `sum_(m in Z) r**abs(n + m*N) = (r**n + r**(N - n))/(1 - r**N) for 0 <= n < N (verified for r = 0.8, N = 7)` |
| 105 | `05a54ebb` | `Rule` | `Riesz projection` | `for X(w) = sum_n c_n*e**(i*n*w) the projection P_+ X = sum_(n>=0) c_n*e**(i*n*w) equals (X + i*X~ + c_0)/2 in terms of the conjugate function, and P_+ is bounded on L**p(T) exactly for 1 < p < infinity (M. Riesz)` |
| 106 | `a26e1488` | `Rule` | `Hardy-space characterisation` | `a real sequence x is the real part of a causal sequence with analytic extension in abs(z) > 1 iff X_I = -H{X_R} on the circle (Titchmarsh/Paley-Wiener type theorem for the circle, textbook)` |
| 107 | `b8823ddc` | `Rule` | `Cauchy transform of an atomic measure on Z` | `C(z) = sum_n x[n]/(z - n) has boundary values with Im C(t + i*0) = -pi*sum_n x[n]*delta(t - n) and Re C(t + i*0) = PV sum_n x[n]/(t - n), the Hilbert transform (times pi) of the atomic measure` |
| 108 | `32f58353` | `Rule` | `Cot kernel from periodic images` | `for x periodic with period N, sum_(n in Z) x[n]/(t - n) = sum_(r=0..N-1) x[r]*(pi/N)*cot(pi*(t - r)/N) (checked at t = 0.37, N = 5, residual 3e-8 from the finite truncation), and sum_(n in Z) 1/(t - n) = pi*cot(pi*t); sampling t at half-integers recovers the circulant kernels (2/N)*cot(pi*n/N)` |
| 109 | `1a51e79f` | `Rule` | `Stieltjes transform of a discrete measure` | `S(z) = sum_k w_k/(z - t_k) with weights w_k >= 0 and distinct atoms t_k; it maps the upper half-plane into the lower, and Im S(x + i*y) = -y*sum_k w_k/((x - t_k)**2 + y**2) (Poisson-smoothed measure)` |
| 110 | `a408f1c4` | `Rule` | `Stieltjes inversion for atoms: w_k = lim_(y` | `0+) i*y*S(t_k + i*y), and for an interval (a, b) without atoms at the endpoints mu((a, b)) = -(1/pi)*lim_(y -> 0+) integral(a..b) Im S(x + i*y) dx (Stieltjes-Perron)` |
| 111 | `adf18b70` | `Rule` | `Alternate-point Hilbert quadrature` | `for f analytic in the strip abs(Im t) < a, (Hf)(j*D) = sum_(n odd) 2*f((j - n)*D)/(pi*n) + O(exp(-pi*a/D)) is exactly the discrete Hilbert transformer applied to the samples (checked for f = 1/(1 + t**2), Hf = t/(1 + t**2): errors 0.04517, 0.001497, 3.35e-6, 1.17e-11 for D = 1, 1/2, 1/4, 1/8 against exp(-pi/D) = 0.0432, 0.00187, 3.49e-6, 1.22e-11)` |
| 112 | `c6a57e41` | `Rule` | `Exactness for bandlimited data` | `if the continuous function f is bandlimited to abs(w) < pi/D then the samples of Hf at j*D equal the discrete Hilbert transform of the samples of f (no error), which is why the discrete kernel 2/(pi*n) (not 1/(pi*n)) is the correct sampled kernel` |
| 113 | `7d81c127` | `Rule` | `Failure of the naive sampled kernel` | `the sequence 1/(pi*n) (n != 0, zero at 0) has DTFT -i*(pi - w)/pi on (0, 2*pi), not a Hilbert multiplier; as a quadrature of the principal value it converges only linearly: for f = 1/(1 + t**2) the errors are 0.1573, 0.1019, 0.0489, 0.0244, 0.0126 for D = 1, 1/2, 1/4, 1/8, 1/16 (about 0.2*D), against exponential convergence of the alternate-point rule above` |


#### P04.C03 Hilbert pairs of wavelets  (leaves 114..120, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 114 | `dbfd22ab` | `Rule` | `Hilbert partner of a wavelet basis` | `the Hilbert transform is unitary and commutes with shifts and dilations, so for any orthonormal wavelet basis {psi_(j,k)} the set {H psi_(j,k)} is again an orthonormal basis of L2; the difficulty is that H psi must again come from a finitely supported filter bank` |
| 115 | `4e3bc599` | `Rule` | `Partner of a scaling function is not a scaling function` | `H phi has Fourier transform -i*sgn(w)*Phi(w), which jumps at w = 0 where Phi(0) = 1, so H phi can not satisfy the continuity condition of a scaling function; the Hilbert-pair partner psi_g = H psi_h uses a different scaling function phi_g` |
| 116 | `30268ac9` | `Rule` | `Selesnick half-sample-delay condition` | `if the scaling filters of two orthonormal wavelet bases satisfy G_0(w) = e**(-i*w/2)*H_0(w) for abs(w) < pi, then Phi_g(w) = e**(-i*w/2)*Phi_h(w) (the infinite products differ by sum_(j>=1) 2**-(j+1) = 1/2) and the corresponding wavelets form a Hilbert-transform pair psi_g = H psi_h (Selesnick 2001, sufficiency, textbook)` |
| 117 | `d4991b6b` | `Rule` | `No exact finite-filter pair` | `H of a nonzero compactly supported function can not be compactly supported (psi + i*H psi is the boundary value of a function analytic in a half-plane, and a nonzero such function cannot vanish on an interval of the boundary), so compactly supported orthonormal wavelets are Hilbert partners only approximately` |
| 118 | `525700bd` | `Rule` | `Allpass realisation of the delay` | `approximate G_0(z) = A(z)*H_0(z) with A an allpass whose phase approximates e**(-i*w/2) (Thiran maximally flat delay of order L, first order a = 1/3 for tau = 1/2); the Hilbert error is the phase error of A on the support of Psi` |
| 119 | `91ae706c` | `Rule` | `Analytic wavelet` | `psi_c = psi_h + i*psi_g has Fourier transform 2*Psi_h(w) for w > 0 and 0 for w < 0 when psi_g = H psi_h exactly; the complex wavelet transform of a real signal then has no negative-frequency aliasing and a shift-insensitive modulus` |
| 120 | `5c3fb2af` | `Rule` | `Dual-tree complex wavelet transform (Kingsbury)` | `two real DWT trees; the first-level filters of tree b are offset by one sample from tree a and the q-shift filters at later levels by 1/4 sample (so the half-sample offset holds at every level); redundancy 2 in 1D and 4 in 2D, 2D subbands oriented at +-15, +-45 and +-75 degrees (textbook)` |


### Part P05 — FINITE RADON TRANSFORM ON Z_P**2, Z_N**2 AND FINITE-FIELD PLANES  (leaves 121..162)


#### P05.C01 Lines, directions and incidence on Z_p**2 (p prime)  (leaves 121..145, 25 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 121 | `9a418c34` | `Rule` | `Lines of Z_p**2` | `L(m, t) = {(x, y): y = m*x + t mod p} for slope m in Z_p and intercept t in Z_p, plus the vertical lines L(inf, t) = {(t, y)}; there are p + 1 directions, p lines per direction, p*(p + 1) lines in all and p points on every line` |
| 122 | `80796b72` | `Rule` | `Incidence structure` | `every point lies on exactly p + 1 lines (one per direction), two distinct points lie on exactly one common line, two lines of different directions meet in exactly one point and two lines of the same direction are disjoint: Z_p**2 with its lines is the affine plane AG(2, p), a 2-(p**2, p, 1) design` |
| 123 | `a8a5ac75` | `Rule` | `Directions as projective points` | `the p + 1 directions are the points of the projective line PG(1, p) (slope m or infinity), the lines through the origin of the dual plane in the Fourier domain` |
| 124 | `5e7e6447` | `Rule` | `Finite Radon transform (FRT)` | `R f(m, t) = sum over (x, y) in L(m, t) of f(x, y), unnormalised (integer data stay integers); the normalised FRAT uses the factor 1/sqrt(p)` |
| 125 | `90bc71f4` | `Rule` | `Data count` | `the FRT produces p*(p + 1) numbers from p**2 unknowns, redundancy 1 + 1/p; the range has dimension exactly p**2 (see the range condition below)` |
| 126 | `31b63d81` | `Rule` | `Direct cost` | `each of the p + 1 directions is a shear of the array (a permutation, free) followed by p column sums of p entries, p*(p - 1) additions per direction and p**3 - p additions in all` |
| 127 | `7c3dd59c` | `Rule` | `Equal-sums range condition` | `sum_t R f(m, t) = S = sum of all f for every direction m, so the p + 1 direction sums are equal` |
| 128 | `c53a98be` | `Rule` | `Range characterisation` | `an array R(m, t) (m in Z_p plus infinity, t in Z_p) is the FRT of some f if and only if all p + 1 direction sums are equal (the constraints are p independent equalities, p*(p + 1) - p = p**2 = dimension of the domain, and R is injective); this is the discrete counterpart of the Helgason-Ludwig range conditions` |
| 129 | `9ca3e6a8` | `Rule` | `Back-projection` | `B R(x, y) = sum over the p + 1 lines through (x, y) of R(line); B is the adjoint of the FRT` |
| 130 | `b004dc62` | `Rule` | `Fundamental identity` | `B R f = p*f + S*1 (every point other than (x, y) lies on exactly one common line), i.e. R**T R = p*I + J with J the all-ones matrix of order p**2 (verified exactly for p = 2, 3, 5, 7, 11 with random integer images)` |
| 131 | `6634e7ad` | `Rule` | `Exact inversion formula` | `f(x, y) = (1/p)*(sum over the p + 1 lines through (x, y) of R(line) - S) (Matus-Flusser 1993, Beylkin 1987); verified in exact rational arithmetic for p = 2, 3, 5, 7, 11, so p*f = B R f - S is an integer identity and no filtering is needed` |
| 132 | `0a7b00de` | `Rule` | `Moore-Penrose inverse` | `R^+ = (1/p)*(I - J/(p*(p + 1)))*R**T because (p*I + J)**(-1) = (1/p)*(I - J/(p*(p + 1))) (J**2 = p**2*J), and R^+ R = I` |
| 133 | `a36276b9` | `Rule` | `Projections onto ridge functions` | `Q_m = R_m**T R_m/p (R_m the single-direction sums) is the orthogonal projector onto functions constant on the lines of direction m (dimension p), and Q_m Q_n = J/p**2 (the projector onto constants) for m != n, so the p + 1 ranges are mutually orthogonal modulo constants` |
| 134 | `c866507f` | `Rule` | `Resolution of the identity` | `sum_(m in PG(1, p)) Q_m = I + p*P_0 with P_0 = J/p**2, which is the same identity R**T R = p*Q-sum = p*I + J` |
| 135 | `e67ce011` | `Rule` | `Singular values of the full FRT` | `sqrt(p) with multiplicity p**2 - 1 and sqrt(p*(p + 1)) with multiplicity 1 (the constant vector); condition number sqrt(p + 1); the FRT is perfectly stable, with no analogue of the ill-posedness of the continuous Radon transform` |
| 136 | `5fb93d19` | `Rule` | `Fourier slice theorem on Z_p**2` | `sum_t R f(m, t)*w**(nu*t) = F(-m*nu, nu) with w = e**(-2*pi*i/p) and F the 2D DFT, and for vertical lines sum_t R f(inf, t)*w**(nu*t) = F(nu, 0) (verified for p = 7 to 2e-15): the DFT of each projection is the slice of the 2D DFT on the line k = -m*l` |
| 137 | `6a28052c` | `Rule` | `Covering property of the slices` | `the p + 1 slices are the p + 1 lines through the origin of the frequency plane; they cover every nonzero frequency exactly once and the origin p + 1 times, which is why the FRT is invertible and why only the DC coefficient S is shared` |
| 138 | `206b6b58` | `Rule` | `Inversion via Fourier slice` | `F is reassembled from the p + 1 one-dimensional DFTs (each p*log p operations with Rader or direct p**2) and one 2D inverse DFT, O(p**2*log p) operations for the whole inversion` |
| 139 | `656963ca` | `Rule` | `Partial data` | `if only k directions are used, rank R_S = k*(p - 1) + 1 (verified for p = 3, 5, 7 and k = 1, 2, 3 by exact rank), so even k = p directions give rank p**2 - p + 1 < p**2 and exactly all p + 1 directions are needed for uniqueness` |
| 140 | `d466ddb9` | `Rule` | `Spectrum with k directions` | `R_S**T R_S has eigenvalue p with multiplicity k*(p - 1), eigenvalue k*p with multiplicity 1 and eigenvalue 0 with multiplicity p**2 - 1 - k*(p - 1) (verified for p = 5, k = 1, 2, 3, 6, e.g. k = 2 gives 5 (x8), 10 (x1), 0 (x16))` |
| 141 | `e6ee57f2` | `Rule` | `Ghosts of a direction subset` | `the null space of R_S is spanned by the 2D Fourier modes whose frequency lies on one of the p + 1 - k unused frequency lines through the origin (excluding the origin); each unused direction contributes p - 1 ghosts` |
| 142 | `b1389166` | `Rule` | `Modular inversion` | `for integer images the formula f = p**(-1)*(B R - S) holds modulo any m with gcd(m, p) = 1, but it cannot be used modulo p itself (the p-rank of the incidence matrix is only p*(p + 1)/2)` |
| 143 | `d79f9fa8` | `Rule` | `Incidence ranks` | `the incidence matrix of the lines of AG(2, p) has rank p**2 over Q (full column rank) but rank p*(p + 1)/2 over GF(p) (verified p = 2, 3, 5, 7: 3, 6, 15, 28), and the projective plane PG(2, p) has p-rank p*(p + 1)/2 + 1 (verified: 4, 7, 16, 29; Graham-MacWilliams, Hamada)` |
| 144 | `b4dfbda1` | `Rule` | `Hamming code link` | `the seven lines of the Fano plane PG(2, 2) (rows of its incidence matrix, weight 3) span a binary code of dimension 4 = p*(p + 1)/2 + 1 at p = 2, the [7, 4, 3] Hamming code` |
| 145 | `1905a79d` | `Rule` | `Table of conditioning for full FRT (p prime)` | `p = 2: 6 lines, sigma = 2.4495 and 1.4142, cond 1.7321; p = 3: 12 lines, 3.4641 and 1.7321, cond 2; p = 5: 30 lines, 5.4772 and 2.2361, cond 2.4495; p = 7: 56 lines, 7.4833 and 2.6458, cond 2.8284; p = 11: 132 lines, 11.4891 and 3.3166, cond 3.4641; p = 13: 182 lines, 13.4907 and 3.6056, cond 3.7417` |


#### P05.C02 Composite sizes Z_N**2 and generalised directions  (leaves 146..153, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 146 | `d1223ad5` | `Rule` | `Directions of Z_N**2` | `the cyclic subgroups of order N generated by primitive vectors (a, b) with gcd(a, b, N) = 1; their number is psi(N) = N*prod over primes p dividing N of (1 + 1/p) (the Dedekind psi function), e.g. psi(4) = 6, psi(6) = 12, psi(8) = 12, psi(9) = 12, psi(10) = 18, psi(12) = 24 (counted by brute force)` |
| 147 | `055e8baa` | `Rule` | `Lines of Z_N**2` | `the psi(N) directions each have N cosets, N*psi(N) lines of N points; for N composite two distinct points may lie on more than one common line, so the simple formula f = (BR - S)/N does not hold` |
| 148 | `8cb261b7` | `Rule` | `Injectivity for composite N` | `the line sums over all psi(N) directions determine f on Z_N**2 (exact rank N**2 verified for N = 4 and N = 6), equivalent to c(u) >= 1 for every frequency u (every frequency lies in the annihilator of some direction; verified for N = 2..12)` |
| 149 | `4151aed0` | `Rule` | `Normal operator on Z_N**2` | `R**T R is the convolution with the sum of the line indicators through the origin; its eigenvalue at frequency u is N*c(u) with c(u) the number of directions whose line lies in the annihilator of u (c(0) = psi(N))` |
| 150 | `e8f67703` | `Rule` | `Eigenvalue multiplicity data` | `c(u) takes the values {1, 3} (N = 2), {1, 4} (N = 3), {1, 2, 6} (N = 4), {1, 6} (N = 5), {1, 3, 4, 12} (N = 6), {1, 2, 4, 12} (N = 8), {1, 3, 12} (N = 9), {1, 3, 6, 18} (N = 10), {1, 2, 4, 6, 8, 24} (N = 12); the minimum is 1 in all these cases` |
| 151 | `831f1291` | `Rule` | `Condition number for composite N` | `cond(R) = sqrt(psi(N)/min c) = sqrt(psi(N)) for N = 2..12 (brute-force verified, e.g. sqrt(6) = 2.4495 for N = 4 and sqrt(24) = 4.8990 for N = 12), reducing to sqrt(p + 1) for primes` |
| 152 | `f05e41be` | `Rule` | `Pseudo-inverse for composite N` | `R^+ = (R**T R)**(-1) R**T is applied by dividing the 2D DFT coefficient at u by N*c(u), a diagonal operation in the Fourier domain` |
| 153 | `680ec91e` | `Rule` | `Prime-power sizes` | `for N = p**k the number of directions is p**(k-1)*(p + 1); the sums over lines of a single direction are shears followed by column sums and need N*(N - 1) additions each` |


#### P05.C03 Finite fields and Hadamard lattices  (leaves 154..157, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 154 | `b8098ed4` | `Rule` | `Planes over F_q (q = p**k)` | `lines y = m*x + t and x = t over the field F_q give q + 1 directions and q**2 + q lines of q points; the inversion f = (1/q)*(B R - S) holds verbatim (verified for q = 4 and q = 8 with GF(2**m) arithmetic; every pair of the q**2 points lies on exactly one line)` |
| 155 | `dc7d7a53` | `Rule` | `Hadamard (Walsh) slice theorem` | `if the group is F_2**m and L is any additive subgroup, the Walsh-Hadamard transform of the coset-sum projection of f along L equals the Walsh-Hadamard transform of f restricted to the annihilator L^perp = {u: u.l = 0 mod 2 for all l in L} (verified for m = 4 and a subgroup of order 4 with zero error)` |
| 156 | `1bd5c3c1` | `Rule` | `Annihilator size` | `abs(L^perp) = 2**m/abs(L); each line of F_q**2 (q = 2**k) is a subgroup of F_2**(2k) of order q and its annihilator under the dot product has order q as well` |
| 157 | `b38ffa4b` | `Rule` | `Number of points on affine and projective planes` | `AG(2, q) has q**2 points and q**2 + q lines, PG(2, q) has q**2 + q + 1 points and as many lines (each line q + 1 points), the finite-geometry containers of the FRT with directions at infinity` |


#### P05.C04 Finite ridgelets and orthonormal bases  (leaves 158..162, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 158 | `289a12ac` | `Rule` | `Energy of the normalised FRAT` | `with R_n = R/sqrt(p) one has sum_(m,t) R_n f(m, t)**2 = sum_(x,y) f(x, y)**2 for every f with sum f = 0 (energy ratio 1.0000 for p = 7 random zero-mean f): the FRAT is an isometry on the zero-mean subspace` |
| 159 | `860b065d` | `Rule` | `Orthogonality of directions` | `for zero-mean f the p + 1 direction components are mutually orthogonal, each living in a (p - 1)-dimensional subspace (p lines minus the mean), so the zero-mean subspace of dimension p**2 - 1 = (p + 1)*(p - 1) is their orthogonal direct sum` |
| 160 | `eb7ae29a` | `Rule` | `Finite ridgelet transform (Do-Vetterli)` | `apply the FRAT, remove the mean of every projection, and apply an orthonormal one-dimensional basis of the zero-mean subspace of R**p to each of the p + 1 projections; the result is an orthonormal basis of the zero-mean images with (p + 1)*(p - 1) coefficients plus one DC coefficient` |
| 161 | `1b50d3f0` | `Rule` | `Coefficient count of the finite ridgelet transform` | `(p + 1)*(p - 1) + 1 = p**2, so the transform is orthonormal and critically sampled, unlike the redundant continuous ridgelet frame` |
| 162 | `e64ade63` | `Rule` | `Continuous ridgelet (Candes)` | `psi_(a,b,theta)(x) = a**(-1/2)*psi((x_1*cos(theta) + x_2*sin(theta) - b)/a) and R f(a, b, theta) = integral of Rf(theta, t)*a**(-1/2)*psi((t - b)/a) dt, a one-dimensional wavelet transform of the Radon slices (definition level)` |


### Part P06 — MOJETTE TRANSFORM AND KATZ UNIQUENESS CRITERION  (leaves 163..188)


#### P06.C01 Definition, directions and bins  (leaves 163..172, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 163 | `17f424da` | `Rule` | `Mojette projection` | `proj(b, p, q) = sum_k sum_l f(k, l)*Delta(b + q*k - p*l) with Delta(0) = 1 and Delta(b) = 0 otherwise; the bin of pixel (k, l) is b = p*l - q*k, so a bin is a digital line of direction vector (p, q)` |
| 164 | `7e0d5cd6` | `Rule` | `Admissible directions` | `(p, q) with gcd(p, q) = 1 and q >= 0 (and p = 1 when q = 0), so that each angle in [0, 180 degrees) has one pair; examples 0 degrees = (1, 0), 45 degrees = (1, 1), 90 degrees = (0, 1), 135 degrees = (-1, 1), with tan(angle) = q/p` |
| 165 | `ef9e6e8b` | `Rule` | `Only additions are used` | `a projection of a P x Q image costs P*Q - (number of nonempty bins) additions and no multiplications, the origin of the name (exact unit counters)` |
| 166 | `4cb54f98` | `Rule` | `Origin convention` | `pixel (0, 0) always falls in bin 0 (linearity), and the direction angle increases counterclockwise from 0 to 180 degrees` |
| 167 | `655abe3d` | `Rule` | `Bin count` | `the nonzero bins of the projection (p, q) of a P x Q image (k in [0, P), l in [0, Q)) lie in a window of (P - 1)*abs(q) + (Q - 1)*abs(p) + 1 consecutive indices (verified by enumeration for seven (P, Q, p, q) cases)` |
| 168 | `0c0143a8` | `Rule` | `Empty interior bins` | `when abs(p) and abs(q) are both larger than 1 on a small image some interior bins are empty; for 6 x 6 and (p, q) = (3, 2) there are 24 nonempty bins in a window of 26` |
| 169 | `ee1577f3` | `Rule` | `Total number of bins` | `sum over the directions of the window sizes; for a 4 x 4 image the directions (1, 0), (0, 1), (1, 1), (-1, 1) give 4 + 4 + 7 + 7 = 22 bins for 16 pixels, yet the image is not determined (nullity 1, see below)` |
| 170 | `ff00e771` | `Rule` | `Polynomial form` | `with F(x, y) = sum f(k, l)*x**k*y**l the projection in direction (p, q) is the Laurent polynomial sum_b proj(b)*z**b = F(z**(-q), z**p), i.e. an ordinary polynomial substitution, and the Mojette transform is a family of such substitutions` |
| 171 | `b725c7b3` | `Rule` | `Mojette Fourier slice theorem` | `sum_b proj(b)*exp(-2*pi*i*nu*b/N_b) (N_b at least the number of bins, nu integer) equals the 2D DFT of f at (omega_1, omega_2) = (2*pi/N_b)*(-q*nu, p*nu), a point on the line through the origin spanned by (-q, p) (verified numerically for N_b = 13 and 20 to 4e-15)` |
| 172 | `09f67510` | `Rule` | `Relation with the FRT` | `periodising the bins modulo a prime p turns the Mojette transform on a p x p image into the finite Radon transform (Fayad-Guedon-Svalbe-Bizais-Normand, textbook statement; the FRT is the periodic special case)` |


#### P06.C02 Ghosts (null functions) and the Katz criterion  (leaves 173..180, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 173 | `a0c62434` | `Rule` | `Ghost of one direction` | `shifting along (p, q) leaves all bins unchanged, so f(k, l) - f(k - p, l - q), the polynomial (1 - x**p*y**q), has zero projection in direction (p, q)` |
| 174 | `64008537` | `Rule` | `Ghost of a direction set` | `g(x, y) = prod_i (1 - x**(p_i)*y**(q_i)) has zero projections in all directions and bounding box of width sum_i abs(p_i) + 1 and height sum_i abs(q_i) + 1; every null function with finite support is a multiple of g (Hajdu-Tijdeman algebraic description)` |
| 175 | `7dca40b2` | `Rule` | `Katz criterion` | `a P x Q image (k in [0, P), l in [0, Q)) is uniquely determined by its Mojette projections in directions (p_i, q_i) (i = 1..I) if and only if sum_i abs(p_i) >= P or sum_i abs(q_i) >= Q (Katz 1978; verified against the exact null-space dimension for 300 random cases)` |
| 176 | `f3eb5622` | `Rule` | `Dimension of the ambiguity` | `the null space of the projections has dimension max(0, P - sum_i abs(p_i))*max(0, Q - sum_i abs(q_i)), the number of translates of the ghost that fit in the image (exact rank over the rationals, 300 random P, Q, direction sets: no mismatch)` |
| 177 | `ccc3f227` | `Rule` | `Two directions` | `with directions (1, 0) and (0, 1) one has sum abs(p) = sum abs(q) = 1, so a P x Q image is determined only if P = 1 or Q = 1; the null space has dimension (P - 1)*(Q - 1) (for 4 x 4: 9)` |
| 178 | `fc0f3ca4` | `Rule` | `Three directions (1, 0), (0, 1), (1, 1)` | `sums 2 and 2, unique only for P <= 2 or Q <= 2 (4 x 4 has nullity 4)` |
| 179 | `be19ea1c` | `Rule` | `Minimal sets for N x N` | `the directions (1, 0), (1, 1), ..., (1, N - 1) have sum abs(p) = N and always satisfy Katz; for N = 4 these four projections give 34 bins and a unique image, while (1, 0), (1, 1), (1, 2) leave nullity 1` |
| 180 | `f449d4b1` | `Rule` | `Katz and bin counts` | `satisfying Katz needs at least the number of bins to cover P*Q unknowns, but the 22 bins of the four directions (1, 0), (0, 1), (1, 1), (-1, 1) on a 4 x 4 image fall short because sum abs(p) = sum abs(q) = 3 < 4 (the ghost is the 4 x 4 pattern prod (1 - x**p*y**q) of width and height 4)` |


#### P06.C03 Reconstruction by corner removal  (leaves 181..188, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 181 | `16b0939d` | `Rule` | `Geometry-driven (corner-based) Mojette inversion` | `repeatedly find a bin that contains exactly one still-unknown pixel (a "corner" bin), set that pixel to the bin value minus the contributions of already known pixels in the bin, and continue (Normand-Kingston-Evenou); exact in integer arithmetic, only additions and subtractions` |
| 182 | `2250cc13` | `Rule` | `Success equals Katz` | `on 400 random cases (P, Q <= 6, one to four directions with abs(p) <= 3, q <= 3) the corner-removal algorithm finishes if and only if the Katz condition holds (zero mismatches), and the recovered integer image equals the original exactly` |
| 183 | `63cb8663` | `Rule` | `Complexity of corner removal` | `O(I*P*Q) bin updates with a work list of bins that have one unknown pixel; no ordering conflicts, and no filtering or interpolation, so the reconstruction is noise-free for exact data (and error-propagating for noisy data)` |
| 184 | `f030eef8` | `Rule` | `Noise behaviour` | `because pixels are recovered by successive subtraction, errors in a bin propagate along the elimination path; the reconstruction is exact but not stable for noisy projections (the minimal-norm least-squares solution of the Mojette system is the stable alternative)` |
| 185 | `4655347a` | `Rule` | `Ghost-based exact inversion` | `for fewer projections than Katz requires, the set of solutions is parametrised by translates of the ghost and a minimal-norm or constrained (non-negative, binary) member can be selected (Chandra-Svalbe-Guedon, non-iterative inversion using ghosts)` |
| 186 | `b234e657` | `Rule` | `Fast Mojette transform (Kingston-Svalbe, arXiv 1006.1965)` | `an exact, artefact-free reconstruction of an N x N image from projected views with complexity O(n*log2 n), n = N**2, robust in the presence of noise, built on fully discrete Radon transforms` |
| 187 | `729faa7f` | `Rule` | `Mojette erasure code` | `parity data are Mojette projections of a block of data; any set of projections satisfying a Katz-type condition reconstructs the data, and implementations reported coding and decoding speed gains up to a factor 2 over Reed-Solomon libraries ISA-L and Jerasure 2.0 (arXiv 1504.07038)` |
| 188 | `2f7f7f22` | `Rule` | `Applications` | `distributed storage (erasure coding), multiple-description image transmission, lossless compression via predictive coding of projections, encryption and watermarking in the Mojette domain, and tomographic reconstruction without the missing-wedge artefacts of continuous methods (textbook claims)` |


### Part P07 — DISCRETE TOMOGRAPHY: X-RAYS, RYSER, SWITCHING COMPONENTS AND UNIQUENESS  (leaves 189..206)


#### P07.C01 Two directions (binary matrices)  (leaves 189..199, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 189 | `351b8fa3` | `Rule` | `Discrete X-ray` | `for a finite set (or function with finite support) F in Z**2 and a lattice direction d, the X-ray is the vector of line sums of f along the lines parallel to d; the discrete tomography problem is to recover f from a few X-rays, usually with values in {0, 1}` |
| 190 | `9716af37` | `Rule` | `Gale-Ryser theorem (1957)` | `a 0-1 matrix with row sums r and column sums c exists if and only if sum r = sum c and c is majorised by the conjugate partition r* (r*_j = number of rows with sum > j); verified by brute force over all margin vectors of 4 x 4 matrices (no mismatch in 65536 matrices)` |
| 191 | `87e7567d` | `Rule` | `Ryser's construction` | `process the rows in any order and put the ones of row i in the r_i columns with the largest remaining column sums; this yields a matrix with the prescribed margins whenever the Gale-Ryser condition holds (verified on all 16145 feasible 4 x 4 margin pairs, for the given row order and for decreasing row sums), the first reconstruction algorithm for a discrete set from two orthogonal projections` |
| 192 | `afbd078a` | `Rule` | `Switching component` | `four positions (i1, j1), (i1, j2), (i2, j1), (i2, j2) holding the pattern [[1, 0], [0, 1]] or [[0, 1], [1, 0]]; interchanging the two patterns preserves all row and column sums` |
| 193 | `2cd3f1ac` | `Rule` | `Uniqueness for two directions` | `a 0-1 matrix is the only matrix with its row and column sums if and only if it contains no switching component (verified on all 65536 binary 4 x 4 matrices: 6902 are unique; for 3 x 3, 230 of 512)` |
| 194 | `906e4015` | `Rule` | `Interchange theorem (Ryser)` | `any two 0-1 matrices with the same margins are connected by a sequence of switchings; the matrices with all row and column sums 1 are the n! permutation matrices (6 for 3 x 3)` |
| 195 | `08ab7c3f` | `Rule` | `Unique binary matrices` | `a 0-1 matrix has no switching component if and only if the supports of its rows form a chain under inclusion (a Ferrers diagram after permuting rows and columns), the equality case c = r* of the Gale-Ryser majorisation (verified on all 65536 binary 4 x 4 matrices)` |
| 196 | `75aa0908` | `Rule` | `Stability` | `reconstruction from two directions is stable (small perturbations of the X-rays change the reconstruction little), whereas for m >= 3 directions it is highly unstable: a small perturbation of the X-rays may lead to completely different reconstructions` |
| 197 | `cdf67f29` | `Rule` | `Complexity` | `reconstructing planar lattice sets from X-rays in m = 2 directions is in P, and NP-hard for m >= 3 directions; colouring a grid with k colours with prescribed colour counts in rows and columns (the (k - 1)-atom problem) is NP-hard for k >= 3` |
| 198 | `e56a4773` | `Rule` | `Nonograms` | `logic puzzles that reconstruct a binary picture from row and column run-lengths are the two-direction discrete tomography problem with run structure as extra data` |
| 199 | `c0d3b17b` | `Rule` | `Algorithms` | `algebraic reconstruction (DART, discrete ART with segmentation steps), greedy algorithms with approximation guarantees, simulated-annealing and Monte Carlo methods, and network-flow formulations for two directions` |


#### P07.C02 More than two directions  (leaves 200..206, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 200 | `3b32afa6` | `Rule` | `Renyi-Heppes finite sets` | `a set of at most n points in the plane is determined among all such sets by its X-rays in n + 1 suitable directions (Renyi 1952, Heppes 1956; textbook statement)` |
| 201 | `292b7016` | `Rule` | `Gardner-Gritzmann for convex lattice sets` | `(i) any set of 7 pairwise non-parallel lattice directions determines every convex lattice set among all convex lattice sets, (ii) three directions never do, and (iii) for four directions the answer is governed by the cross-ratio of the slopes, which must avoid {4/3, 3/2, 2, 3, 4} (Gardner-Gritzmann 1997, textbook statement from memory, not machine-checked)` |
| 202 | `267b7b17` | `Rule` | `Hajdu-Tijdeman algebraic theory` | `in d lattice directions (a_i, b_i) the finite-support null functions over Z (or any integral domain) are the multiples of the Laurent polynomial prod_i (x**(a_i)*y**(b_i) - 1), so ghosts exist for every direction set and uniqueness always requires a priori information (support, positivity, convexity)` |
| 203 | `4f69957e` | `Rule` | `Ghosts for d directions` | `g = prod_(i=1..d) (1 - x**(a_i)*y**(b_i)) expands into at most 2**d terms with coefficients +-1 (fewer after cancellations); for d = 2 and directions (1, 0), (0, 1) it is the 2 x 2 pattern [[1, -1], [-1, 1]], the integer form of the switching component` |
| 204 | `9632bdf3` | `Rule` | `Linear-time reconstruction (arXiv 2010.07862, 2010.05868)` | `for functions with values in a field or a unique factorisation domain on finite grids of Z**2 and Z**3, all solutions can be parametrised by ghosts and a reconstruction computed in time linear in the grid size` |
| 205 | `aec5fbe7` | `Rule` | `Error correction in discrete tomography (arXiv 2204.12349)` | `the problem of correcting corrupted line sums is studied for functions on finite A in Z**2 with d directions, building on Katz's necessary and sufficient uniqueness condition and the fast reconstruction method of Pagani and Tijdeman` |
| 206 | `676d8490` | `Rule` | `Uniqueness with priors` | `convexity, hv-convexity, connectedness, or non-negativity and integrality (binary values) restrict the ghost ambiguity; e.g. for binary values the 2 x 2 switching component is the only ambiguity for two directions` |


### Part P08 — BEYLKIN, PSEUDO-POLAR FFT, FAST SLANT STACK, LINOGRAM AND DYADIC FAST RADON  (leaves 207..225)


#### P08.C01 Definitions at the level of the literature  (leaves 207..216, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 207 | `10ac9900` | `Rule` | `Slant stack (seismic Radon, tau-p transform)` | `u(tau, p) = integral d(x, tau + p*x) dx sums a gather d(x, t) along lines of slope p (slowness) and intercept tau; the discrete slant stack replaces the integral by a sum over traces with interpolation in t` |
| 208 | `fd389ed6` | `Rule` | `Beylkin discrete Radon transform (1987)` | `a Cartesian-grid analogue of the Radon transform with an exact inverse and an FFT-based fast algorithm of order N**2*log N for an N x N array (definition level; the prime-size line-sum form coincides with the finite Radon transform above)` |
| 209 | `074a02cd` | `Rule` | `Generalised Radon transform (Beylkin)` | `sums or integrals along a family of curves t = phi(x, parameters) in place of straight lines (hyperbolic Radon, parabolic Radon in seismic processing), inverted by a filtered back-projection-type formula or iteratively` |
| 210 | `4f1e67d5` | `Rule` | `Pseudo-polar grid (Averbuch et al.)` | `for an n x n image (n even) the Fourier plane is sampled on two sectors P_1 (basically vertical rays (-2*l*k/n, k)) and P_2 (basically horizontal rays (k, -2*l*k/n)) with l = -n/2..n/2 equally spaced in slope and k = -n..n equally spaced on the other axis; this gives (n + 1) rays per sector, (2n + 1) samples per ray and 2*(n + 1)*(2n + 1) = 4*n**2 + 6*n + 2 samples, an oversampling of about 4 (from memory)` |
| 211 | `ff8647b7` | `Rule` | `Concentric squares` | `the rays of the pseudo-polar grid meet the squares of side 2*k at points equispaced in the coordinate along the side, not in angle, which is what makes an exact fast algorithm possible` |
| 212 | `2daf1acc` | `Rule` | `Pseudo-polar FFT (PPFT) algorithm` | `for each sector perform a 1D FFT (with zero padding to about twice the length) along one axis and then, for every row, a fractional (chirp-z) Fourier transform along the other axis with fractional parameter proportional to the slope; each fractional transform is a convolution by a chirp done with three FFTs (Bluestein), so the whole PPFT costs O(n**2*log n)` |
| 213 | `3a5d5cf1` | `Rule` | `Invertibility of the PPFT` | `the pseudo-polar Fourier transform can be inverted by a fast and stable algorithm, whereas for other non-equispaced sampling geometries (e.g. a polar grid) the only known inversions are iterative (Averbuch et al.; direct inversion of the 3D PPFT, arXiv 1507.06174)` |
| 214 | `3eb573ab` | `Rule` | `Fast slant stack` | `a Radon transform of Cartesian data defined as the PPFT followed by a 1D inverse FFT along each ray (central slice theorem), summing the trigonometrically interpolated image along lines of equispaced slope; it is algebraically exact, geometrically faithful, invertible and rapidly computable in O(n**2*log n) (Averbuch-Coifman-Donoho-Israeli-Walden, SIAM J. Sci. Comput. 2001, definition level)` |
| 215 | `2102aea9` | `Rule` | `Linogram (Edholm-Herman 1987)` | `projections are taken so that the Fourier transform of the data falls on rays whose slopes are equispaced and whose samples are equispaced along the coordinate axes (a modified polar grid), so the image is reconstructed with a 2D inverse DFT after chirp-z interpolation and without polar-to-Cartesian interpolation; it is the same sampling geometry as the pseudo-polar grid` |
| 216 | `84f2f32e` | `Rule` | `Polar versus pseudo-polar` | `polar grids need a nonuniform FFT (no exact fast inverse), pseudo-polar grids need chirp-z transforms and are exactly invertible; the price is the 4-fold oversampling and non-uniform angular spacing (finer in angle near the diagonals)` |


#### P08.C02 Dyadic fast discrete Radon (Gotz-Druckmuller, Brady, Press)  (leaves 217..225, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 217 | `1dbb606b` | `Rule` | `Dyadic line sums (Brady, Gotz-Druckmuller)` | `for an N x N image (N = 2**s, rows r = 0..N - 1) the line of shift s' in 0..N - 1 starting at column x visits column x + shift(N, s', r) in row r, with shift(1, 0, 0) = 0, shift(h, s', r) = shift(h/2, floor(s'/2), r) for r < h/2 and ceil(s'/2) + shift(h/2, floor(s'/2), r - h/2) otherwise` |
| 218 | `1da3ec75` | `Rule` | `Recursive evaluation` | `the line sums of height h are I_h(s', x) = I_(h/2)^(top)(floor(s'/2), x) + I_(h/2)^(bottom)(floor(s'/2), x + ceil(s'/2)), so each level costs exactly N**2 additions (N/h blocks times h shifts times N positions) and the whole transform N**2*log2 N additions (verified by an instrumented implementation for N = 4, 8, 16, 32: 32, 192, 1024, 5120 additions, against N**3 = 64, 512, 4096, 32768 for direct summation of the same digital lines)` |
| 219 | `435fbdc1` | `Rule` | `Line geometry of the dyadic recursion` | `the digital lines are monotone with steps in {0, 1}, end exactly at shift s' in the last row, and deviate from the straight line x + s'*r/(N - 1) by at most 0.4286, 0.6667, 1.0, 1.3333 pixels for N = 8, 16, 64, 256 (maximum over all s' and r), growing like (log2 N)/6` |
| 220 | `3cb9d635` | `Rule` | `Equality with explicit sums` | `the recursive sums equal the explicit sum along the dyadic digital line for every starting column (circular column wrap-around assumed), verified for N = 4, 8, 16, 32 on random integer images` |
| 221 | `09170057` | `Rule` | `Angular coverage` | `shifts 0..N - 1 over N rows cover slopes between 0 and 1 (angles up to 45 degrees); the other three quadrants are obtained by transposing and mirroring the image, giving four runs of N**2*log2 N additions for all angles` |
| 222 | `d4ce41dc` | `Rule` | `Hough relation` | `the dyadic Radon transform of a binary edge image is a Hough accumulator for lines with N slopes and N intercepts computed in N**2*log2 N additions instead of N**3 votes (Gotz-Druckmuller, textbook)` |
| 223 | `9416213e` | `Rule` | `Exact fast inverse of the dyadic transform (Press, PNAS 2006)` | `the discrete Radon transform defined by the recursion has an exact inverse of the same O(N**2*log N) order and generalises to operations other than sums along lines (textbook, not machine-checked)` |
| 224 | `1763d2b9` | `Rule` | `Hierarchical (Basu-Bresler) back-projection` | `a back-projection image of size N x N from N views is assembled from four sub-images of half the size computed with half the angular resolution each, with interpolation errors controlled by a tolerance; the cost recurrence T(N) = 4*T(N/2) + c*N**2 gives O(N**2*log N) against O(N**3) for direct back-projection (the recurrence evaluates to c*N**2*log2 N)` |
| 225 | `e793f1e6` | `Rule` | `Multilevel inversion (Brandt-Mann-Brodski, SIAM J. Appl. Math. 2000)` | `a multigrid-like multilevel scheme computes the inversion of the Radon transform in O(N**2*log N) operations with accuracy comparable to filtered back-projection (textbook, not machine-checked)` |


### Part P09 — FILTERED BACK-PROJECTION: EXACT DISCRETE RAMP, SHEPP-LOGAN, COSINE, HAMMING AND HANN KERNELS  (leaves 226..269)


#### P09.C01 Continuous inversion and the ramp filter  (leaves 226..229, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 226 | `8cb51146` | `Rule` | `Radon inversion (n = 2)` | `f(x) = (1/(4*pi))*R^#(H d/ds Rf) with R^# the back-projection over the full circle of directions, equivalently f(x) = (1/(2*pi))*integral(0..pi) (H d/ds p_theta)(x.n(theta)) dtheta for angles in [0, pi)` |
| 227 | `4a2eed38` | `Rule` | `Ramp-filter form` | `f(x) = integral(0..pi) (p_theta * h)(x.n(theta)) dtheta with Fourier transform h^(nu) = abs(nu) (nu in cycles per unit length); the operator H d/ds has multiplier (-i*sgn(nu))*(2*pi*i*nu) = 2*pi*abs(nu), so the ramp is the Hilbert transform of the derivative up to the factor 2*pi` |
| 228 | `eb75acaf` | `Rule` | `Redundancy of the parallel-beam sinogram` | `p_(theta + pi)(t) = p_theta(-t), so angles in [0, pi) suffice and a full 2*pi scan measures every ray twice` |
| 229 | `5944442f` | `Rule` | `Back-projection alone` | `R^# R f = f * (1/abs(x)) (a blur with the kernel 1/abs(x) in 2D), which the ramp removes; the FRT analogue is B R f = p*f + S` |


#### P09.C02 Exact spatial ramp kernels (detector spacing tau; below tau = 1, restore by h[n] -> h[n]/tau**2 and H(f) in cycles per sample)  (leaves 230..240, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 230 | `c6032e91` | `Rule` | `Ram-Lak (bandlimited ramp) kernel` | `h[n] = 1/(4*tau**2) for n = 0, 0 for even n != 0 and -1/(pi**2*n**2*tau**2) for odd n; its DTFT is tau*sum_n h[n]*e**(-2*pi*i*f*n*tau) = abs(f) exactly for abs(f) <= 1/(2*tau) (checked to 5e-7 at the band edge with 2*10**5 terms)` |
| 231 | `cebd335f` | `Rule` | `Ram-Lak values (tau = 1)` | `h[0] = 0.25, h[+-1] = -0.101321, h[+-2] = 0, h[+-3] = -0.011258, h[+-5] = -0.004053, h[+-7] = -0.002068` |
| 232 | `cb782445` | `Rule` | `Zero DC response of the Ram-Lak kernel` | `sum_n h[n] = 1/4 - 2*(1/pi**2)*sum_(n odd>0) 1/n**2 = 1/4 - 2*(1/pi**2)*(pi**2/8) = 0 exactly` |
| 233 | `d92d1060` | `Rule` | `Continuous interpolant of the Ram-Lak kernel` | `h(x) = integral from -1/2 to 1/2 of abs(f)*cos(2*pi*f*x) df = sin(pi*x)/(2*pi*x) + (cos(pi*x) - 1)/(2*pi**2*x**2) = (1/2)*sinc(x) - (1/4)*sinc(x/2)**2 with sinc(x) = sin(pi*x)/(pi*x); h(0) = 1/4 and h(n) = Ram-Lak values at integers (verified by quadrature)` |
| 234 | `9318c017` | `Rule` | `Half-integer values of the interpolant` | `h(1/2) = 0.115668, h(3/2) = -0.128619, h(5/2) = 0.055556, used for the cosine filter below` |
| 235 | `1c04dfcc` | `Rule` | `Energy (noise gain) of the Ram-Lak filter` | `sum_n h[n]**2 = integral over the band of abs(f)**2 df = 1/12 = 0.083333 (Parseval, verified), the white-noise variance multiplier of the filtered projection` |
| 236 | `a52c83cc` | `Rule` | `Sampled-in-frequency ramp` | `for even N the inverse DFT of the samples abs(k)/N (k = -N/2..N/2 - 1) is the periodisation h_N[n] = sum_m h[n + m*N] of the Ram-Lak kernel, with h_N[0] = 1/4, h_N[n] = 0 for even n != 0 and h_N[n] = -1/(N**2*sin(pi*n/N)**2) for odd n (verified for N = 8, 10, 16)` |
| 237 | `7af338f5` | `Rule` | `Aliasing of the frequency-sampled kernel` | `h_N[n] - h[n] = -(1/pi**2)*sum_(m != 0) 1/(n + m*N)**2 for odd n, about -1/(3*N**2) for small odd n (N = 8: -0.005373 against -0.005208; N = 64: -8.142e-5 against -8.138e-5)` |
| 238 | `c4b709e7` | `Rule` | `Values of the frequency-sampled kernel` | `N = 8 gives h_8 = [0.25, -0.106694, 0, -0.018306, 0] for n = 0..4; N = 16 gives h_16[1] = -0.102633 and h_16[3] = -0.012656` |
| 239 | `6e58d1b8` | `Rule` | `Zero padding` | `filtering a projection of length M with the DFT ramp needs padding to N >= 2*M - 1 so that the circular convolution with h_N equals the linear convolution with h_N (not with h); the error against h is the aliasing term above, and the DC value H[0] = 0 removes the mean of each projection (the "dishing" artefact when padding is too short)` |
| 240 | `47074f2b` | `Rule` | `Space-domain versus frequency-domain ramp` | `convolving with the ideal Ram-Lak taps and DFT filtering with sampled abs(f) agree for the periodised kernel only; truncating the ideal taps to finite support changes the response near f = 0 (the DC is then not exactly zero)` |


#### P09.C03 Windowed ramp filters (H(f) = abs(f)*W(f), abs(f) <= 1/2; every kernel here has zero DC and was checked by direct summation of the DTFT)  (leaves 241..249, 9 leaves)

| ord | key | kind | expression | frequency response, exact kernel and values (tau = 1) |
|---:|:---|:---|:---|:---|
| | | | **Table of discrete ramp kernels** | |
| 241 | `39cf9906` | `Row` | `Ram-Lak` | `H = abs(f); h[n] as above: 0.25, -0.101321, 0, -0.011258 (n = 0..3); H(1/2) = 0.5; sum h**2 = 0.083333` |
| 242 | `36128189` | `Row` | `Shepp-Logan` | `H = abs(f)*sinc(f) = sin(pi*abs(f))/pi; h[n] = -2/(pi**2*(4*n**2 - 1)): 0.202642, -0.067547, -0.013509, -0.005790 (n = 0..3); H(1/2) = 1/pi = 0.318310; sum h**2 = 1/(2*pi**2) = 0.050661 (0.6079 of Ram-Lak)` |
| 243 | `fba0b4a2` | `Row` | `Cosine` | `H = abs(f)*cos(pi*f); h[n] = (h(n + 1/2) + h(n - 1/2))/2 with h(x) the continuous Ram-Lak interpolant: 0.115668, -0.006476, -0.036531, 0.002974 (n = 0..3); H(1/2) = 0; sum h**2 = 0.016336 (0.196 of Ram-Lak)` |
| 244 | `50518b67` | `Row` | `Hamming (alpha = 0.54)` | `H = abs(f)*(0.54 + 0.46*cos(2*pi*f)); h[n] = 0.54*h_RL[n] + 0.23*(h_RL[n + 1] + h_RL[n - 1]): 0.088392, 0.002787, -0.025893, -0.006079, -0.003521 (n = 0..4); H(1/2) = 0.04; sum h**2 = 0.009288 (0.1115 of Ram-Lak)` |
| 245 | `4ee68afe` | `Row` | `Hann` | `H = abs(f)*(0.5 + 0.5*cos(2*pi*f)); h[n] = 0.5*h_RL[n] + 0.25*(h_RL[n + 1] + h_RL[n - 1]): 0.074339, 0.011839, -0.028145, -0.005629, -0.003828 (n = 0..4); H(1/2) = 0; sum h**2 = 0.007503 (0.090 of Ram-Lak)` |
| 246 | `2b197caf` | `Row` | `Generalised Hamming (0.5 <= a <= 1)` | `H = abs(f)*(a + (1 - a)*cos(2*pi*f)); h[n] = a*h_RL[n] + ((1 - a)/2)*(h_RL[n + 1] + h_RL[n - 1]); a = 1 is Ram-Lak, a = 0.54 Hamming, a = 0.5 Hann` |
| | | | **Spectral values at selected frequencies** | |
| 247 | `235ed2a5` | `Row` | `H(0.1)` | `Ram-Lak 0.1; Shepp-Logan 0.098363 (= sin(0.1*pi)/pi); cosine 0.095106; Hamming 0.091215; Hann 0.090451` |
| 248 | `97597913` | `Row` | `H(0.3)` | `Ram-Lak 0.3; Shepp-Logan 0.257518 (= sin(0.3*pi)/pi); cosine 0.176336; Hamming 0.119356; Hann 0.103647` |
| 249 | `bb68bc49` | `Row` | `H(0.5)` | `Ram-Lak 0.5; Shepp-Logan 0.318310; cosine 0; Hamming 0.04; Hann 0` |


#### P09.C04 Structure of the Shepp-Logan kernel  (leaves 250..254, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 250 | `31013388` | `Rule` | `Shepp-Logan as a differenced half-sample Hilbert kernel` | `with k(m) = 1/(pi*m) the type IV (half-sample) Hilbert kernel, h_SL[n] = (k(n + 1/2) - k(n - 1/2))/(2*pi) (verified for n = 0..3), so the filter is the Hilbert transformer composed with a first difference taken between half-sample points` |
| 251 | `44a3f23c` | `Rule` | `Response of that composition` | `abs(H_SL(f)) = (1/(2*pi))*abs(2*sin(w/2)) = sin(pi*abs(f))/pi with w = 2*pi*f, which equals abs(f)*sinc(f) and approaches abs(f) for small f` |
| 252 | `7c9b2261` | `Rule` | `Partial-fraction form` | `h_SL[n] = (1/pi**2)*(1/(2*n + 1) - 1/(2*n - 1)), so it decays like 1/(2*pi**2*n**2), with h_SL[0] > 0 and h_SL[n] < 0 for every n != 0` |
| 253 | `90c505e1` | `Rule` | `Comparison of kernels` | `Ram-Lak has zeros at even n and the larger Nyquist value, hence the best resolution and the largest noise gain; Shepp-Logan has nonzero taps at all n (decaying like 1/(2*pi**2*n**2), against 1/(pi**2*n**2) on odd n for Ram-Lak), a reduced Nyquist response and 0.608 times the noise gain` |
| 254 | `88119f5e` | `Rule` | `Resolution-noise trade` | `the noise gain ratios to Ram-Lak are 1, 0.6079, 0.196, 0.1115, 0.090 for Ram-Lak, Shepp-Logan, cosine, Hamming, Hann (Parseval), while the high-frequency gain at Nyquist drops from 0.5 to 0.3183, 0, 0.04, 0` |


#### P09.C05 Parallel-beam FBP algorithm and checks  (leaves 255..261, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 255 | `e61f3fe8` | `Rule` | `Discrete FBP formula` | `f(x, y) ~ (pi/N_theta)*sum_(j=0..N_theta-1) Q_(theta_j)(x*cos(theta_j) + y*sin(theta_j)) with theta_j = j*pi/N_theta, Q_theta(n*tau) = tau*sum_k h[n - k]*p_theta(k*tau), and Q evaluated off the detector grid by interpolation` |
| 256 | `9094dc74` | `Rule` | `Check of the normalisation on a disk` | `for a disk of radius 1 and density 1, p(t) = 2*sqrt(1 - t**2) and f(0, 0) = pi*Q(0) with Ram-Lak gives 1.0505 (tau = 0.2), 0.99469 (0.1), 0.99819 (0.05), 0.99955 (0.02); with Shepp-Logan 1.00605 (tau = 0.1) and 1.00053 (tau = 0.02)` |
| 257 | `29f1c955` | `Rule` | `Interpolation in back-projection` | `linear interpolation of Q convolves it with a triangle, multiplying the spectrum by sinc**2 (droop up to 0.405 at Nyquist), nearest neighbour by sinc (0.637 at Nyquist); upsampling Q by zero padding in the DFT before back-projection reduces the droop` |
| 258 | `f24e327d` | `Rule` | `Number of views` | `for M detector samples across the object the angular Nyquist rule needs N_theta of the order of (pi/2)*M views; fewer views give streak artefacts along the missing directions (textbook rule of thumb)` |
| 259 | `aa783a65` | `Rule` | `Sampling relations` | `the ramp bandwidth is 1/(2*tau), so the detector spacing tau must be at most the reciprocal of twice the highest spatial frequency of the object; a smoother window lowers the effective cutoff below 1/(2*tau)` |
| 260 | `68887f58` | `Rule` | `Cost` | `filtering costs N_theta*M*log2(M) with FFT, back-projection N_theta*N**2 interpolation-accumulate operations for an N x N image, i.e. O(N**3) for N views and an N x N image; the hierarchical algorithms above reduce it to O(N**2*log N)` |
| 261 | `f1dd35eb` | `Rule` | `Short-scan and half-scan` | `reconstruction from 180 degrees plus the fan angle is exact for fan beams with the weights below; for parallel beams 180 degrees already suffice` |


#### P09.C06 Fan-beam and short-scan geometry  (leaves 262..269, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 262 | `189098d4` | `Rule` | `Fan-beam to parallel rebinning` | `a ray at gantry angle beta and fan angle gamma has parallel-beam coordinates theta = beta + gamma and t = D*sin(gamma) (D the source-to-origin distance); equiangular fans are rebinned exactly this way, then reconstructed by parallel FBP after interpolation` |
| 263 | `fbe66a2f` | `Rule` | `Equiangular fan-beam FBP (Kak-Slaney)` | `f(r, phi) = integral(0..2*pi) (1/L**2) integral R_beta(gamma)*h(gamma' - gamma)*D*cos(gamma) dgamma dbeta with L the source-to-pixel distance, gamma' the fan angle of the pixel and h(gamma) = (1/2)*(gamma/sin(gamma))**2*q(gamma) with q the parallel-beam ramp kernel (textbook formula, not machine-checked)` |
| 264 | `3eb60131` | `Rule` | `Equispaced-detector fan-beam FBP` | `weight each projection by D/sqrt(D**2 + s**2), filter with the ramp, and back-project with the weight 1/U**2, U = (D + x*sin(beta) - y*cos(beta))/D (textbook formula, not machine-checked)` |
| 265 | `4f6f3043` | `Rule` | `Fan-beam minimum range` | `a 2*pi scan is redundant; the minimal complete range is pi + 2*gamma_m for a fan of full angle 2*gamma_m, with redundant rays (beta, gamma) and (beta + pi + 2*gamma, -gamma)` |
| 266 | `e3d7fd4b` | `Rule` | `Parker weights` | `w(beta, gamma) = sin**2(pi*beta/(4*(gamma_m - gamma))) for 0 <= beta <= 2*gamma_m - 2*gamma, 1 for 2*gamma_m - 2*gamma <= beta <= pi - 2*gamma, sin**2(pi*(pi + 2*gamma_m - beta)/(4*(gamma_m + gamma))) for pi - 2*gamma <= beta <= pi + 2*gamma_m, and 0 outside` |
| 267 | `f95ae6a4` | `Rule` | `Redundancy sum of Parker weights` | `w(beta, gamma) + w(beta + pi + 2*gamma, -gamma) = 1 for every pair of conjugate rays inside the scan range (verified on 31925 random pairs, error 4e-14), which is the condition that each ray pair counts once` |
| 268 | `98f269f3` | `Rule` | `Quarter-detector offset` | `shifting a 360 degree fan-beam detector by a quarter of the sampling interval makes the opposite views interleave and doubles the effective sampling in t (textbook)` |
| 269 | `d29545c2` | `Rule` | `Cone-beam (Tuy-Smith) condition` | `an exact reconstruction needs every plane meeting the object to meet the source trajectory; a circle fails (the Feldkamp-Davis-Kress algorithm is approximate away from the midplane) and a helix with sufficient pitch coverage satisfies it (Katsevich exact algorithm, textbook)` |


### Part P10 — FOURIER RECONSTRUCTION, GRIDDING AND INTERPOLATION ERROR TERMS  (leaves 270..287)


#### P10.C01 Direct Fourier reconstruction  (leaves 270..274, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 270 | `447cbf89` | `Rule` | `Central-slice reconstruction` | `the 1D DFTs of the projections sample the 2D Fourier transform on a polar raster (N_theta rays with M samples each); the image is obtained by interpolating to a Cartesian grid and one 2D inverse FFT, O(N**2*log N) after the interpolation` |
| 271 | `68edb77a` | `Rule` | `Polar sampling density` | `the density of polar samples is proportional to 1/abs(nu), so a Jacobian weight abs(nu) (the ramp) is required before an interpolation-free summation; direct Fourier reconstruction with weights abs(nu) and exact summation is the Fourier counterpart of filtered back-projection` |
| 272 | `bc5abfe3` | `Rule` | `Interpolation error in the Fourier domain` | `nearest-neighbour or bilinear interpolation of the polar data introduces errors that grow with abs(nu) (the samples are sparser there) and appear as image-domain noise concentrated at the edges of the field of view; zero-padding the projections to twice their length (frequency oversampling by 2) before the DFT reduces this error` |
| 273 | `6876c0bf` | `Rule` | `Concentric-squares raster (linogram)` | `sampling the Fourier plane on concentric squares places all interpolation positions on rectangular lattice lines, which removes the polar-to-Cartesian interpolation in one direction and lowers the interpolation error, at the cost of noisy output (inherent to the method)` |
| 274 | `eef00b45` | `Rule` | `Missing wedge` | `with projections over a restricted angular range, the Fourier samples cover only a double wedge; the unmeasured wedge causes elongation of structures along the missing directions in the reconstruction` |


#### P10.C02 Gridding algorithm (Jackson-Meyer-Nishimura)  (leaves 275..287, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 275 | `ffeef889` | `Rule` | `Steps of gridding` | `(1) multiply the nonuniform samples by density-compensation weights w_j, (2) convolve onto an oversampled Cartesian grid with a compactly supported kernel C of width W grid units, (3) inverse FFT, (4) divide by the inverse Fourier transform c(x) of the kernel (deapodisation), (5) crop to the field of view` |
| 276 | `ce5498da` | `Rule` | `Kaiser-Bessel gridding kernel` | `C(k) = (1/W)*I_0(beta*sqrt(1 - (2*k/W)**2)) for abs(k) <= W/2, with Fourier transform proportional to sinh(sqrt(beta**2 - (pi*W*x)**2))/sqrt(beta**2 - (pi*W*x)**2); the Beatty rule for oversampling sigma is beta = pi*sqrt((W/sigma)**2*(sigma - 1/2)**2 - 0.8) (textbook formula)` |
| 277 | `3d1cb751` | `Rule` | `Exponential-of-semicircle (ES) kernel` | `phi(z) = exp(beta*(sqrt(1 - z**2) - 1)) for abs(z) <= 1, evaluated at z = 2*(x - x_grid)/(W*h) (Barnett-Magland-af Klinteberg); for oversampling sigma = 2 the choice beta = 2.3*W and W = ceil(log10(1/eps)) + 1 targets the relative accuracy eps` |
| 278 | `e31d1b46` | `Rule` | `Measured accuracy of the ES kernel at sigma = 2 (1D type-1 transform, 32 modes, 40 random nodes, beta = 2.3*W)` | `relative error 1.66e-3, 1.47e-5, 2.60e-7, 3.61e-9, 4.20e-11 for W = 4, 6, 8, 10, 12, i.e. about 10**(-(W - 1)) times 1.7, 1.5, 2.6, 3.6, 4.2` |
| 279 | `208b82b4` | `Rule` | `Smaller oversampling` | `for sigma = 1.5 and W = 8, 12 with beta = pi*W*(1 - 1/(2*sigma)) the measured errors are 7.89e-6 and 1.06e-8 against 1.21e-4 and 1.35e-6 for beta = 2.3*W; for sigma = 1.25 they are 3.93e-4 and 2.57e-6 against 8.18e-3 and 7.21e-4 (the rule beta = pi*W*(1 - 1/(2*sigma)) adapts beta to the oversampling)` |
| 280 | `50a9274d` | `Rule` | `Deapodisation noise amplification` | `the division by c(x) is largest at the edge of the field of view, where c is smallest; a larger kernel width or oversampling keeps the edge amplification small, while the kernel Fourier tail beyond the oversampled band sets the aliasing error` |
| 281 | `fc543315` | `Rule` | `Cost of gridding` | `step (2) costs W**d operations per sample in d dimensions, the FFT costs (sigma*N)**d*log(sigma*N); with sigma = 2 and W = 6 to 8 the FFT dominates for many samples per grid point (see the nonuniform FFT part of the multidimensional catalog)` |
| 282 | `3b2eea37` | `Rule` | `Density compensation by Voronoi cells` | `w_j is the area (volume) of the Voronoi cell of sample j; exact for smooth densities, expensive and unstable at boundaries, and for the polar grid it reproduces the ramp weights up to the discretisation of the cell shapes` |
| 283 | `b48a9634` | `Rule` | `Pipe-Menon iteration` | `w <- w/(C * w), with C the gridding kernel autocorrelation (sample-to-sample convolution), converges in a few iterations to weights for which the convolution of the weighted samples is flat; it needs no geometry, only the sample positions (textbook)` |
| 284 | `0aea7eb5` | `Rule` | `Error terms of gridding` | `total error = (kernel aliasing error from c-hat beyond the oversampled band) + (deapodisation error from the finite kernel width) + (density-compensation error from the weights); the first two decay exponentially in W for the KB and ES kernels, the third is the dominant error for irregular trajectories` |
| 285 | `28c9895b` | `Rule` | `Sampling conditions for Fourier-based tomography (Natterer)` | `for f supported in a disk of radius rho and essentially bandlimited to abs(xi) <= Omega, the detector spacing must satisfy tau <= pi/Omega and the number of angles over [0, pi) must be at least about Omega*rho, i.e. about (pi/2)*M for M samples across the support` |
| 286 | `6f7cf9c0` | `Rule` | `Consistency with the FBP rule` | `M = 2*rho*Omega/pi samples across the support give N_theta ~ Omega*rho = (pi/2)*M views, the same rule of thumb as above for parallel-beam filtered back-projection` |
| 287 | `b03aa4fb` | `Rule` | `Fourier reconstruction versus FBP` | `both reach the same resolution for the same data; FBP has simpler error behaviour and no interpolation in k-space, gridding has lower complexity O(N**2*log N) per image against O(N**3)` |


### Part P11 — ALGEBRAIC RECONSTRUCTION: KACZMARZ, ART, SIRT, SART AND KRYLOV METHODS  (leaves 288..309)


#### P11.C01 Kaczmarz and ART  (leaves 288..298, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 288 | `84475089` | `Rule` | `Kaczmarz iteration` | `x_(k+1) = x_k + lambda_k*(b_i - <a_i, x_k>)/norm(a_i)**2*a_i with i = k mod m (cyclic) or any order visiting each row infinitely often, the orthogonal projection onto the hyperplane <a_i, x> = b_i when lambda_k = 1` |
| 289 | `1c69afa9` | `Rule` | `Convergence for consistent systems` | `with 0 < eps <= lambda_k <= 2 - eps, x_k converges to the solution of A x = b closest to x_0 (the minimum-norm solution for x_0 = 0, or x_0 in range(A**T)); for lambda_k = 1 and cyclic order the convergence is geometric at a rate that depends on the angles between rows` |
| 290 | `f5fe2313` | `Rule` | `Inconsistent systems: cyclic Kaczmarz does not converge but approaches a limit cycle of length m (Tanabe) that depends on lambda; underrelaxation with lambda_k` | `0 and sum lambda_k = infinity converges to a weighted least-squares solution (Censor-Eggermont-Gordon)` |
| 291 | `22fbdb43` | `Rule` | `Row ordering` | `adjacent correlated rows (neighbouring angles) slow the cyclic iteration; random ordering and the "orthogonal" ordering of projection angles (successive views far apart) speed convergence in tomography` |
| 292 | `bf6687dd` | `Rule` | `Randomised Kaczmarz (Strohmer-Vershynin 2009)` | `choosing row i with probability norm(a_i)**2/norm(A)_F**2 gives E norm(x_k - x)**2 <= (1 - kappa(A)**-2)**k*norm(x_0 - x)**2 with kappa(A) = norm(A)_F*norm(A^-1)_2 for a full-column-rank consistent system; checked on a random 30 x 10 system (kappa = 7.53: the Monte Carlo mean error ratio at k = 60 is 0.0081 against the bound 0.344)` |
| 293 | `a463d3ea` | `Rule` | `Randomised Kaczmarz as SGD` | `for a positive definite system the method is stochastic gradient descent on the quadratic 1/2*x**T*A*x - b**T*x with a special step size; the Gower-Richtarik framework projects onto randomly sketched systems S**T A x = S**T b with expected-error contraction I - B**(-1)*E[Z]; probabilities proportional to row norms squared are not optimal in general` |
| 294 | `f17714f5` | `Rule` | `Block Kaczmarz` | `project onto the solution set of a block of rows at once, x <- x + A_J^+ (b_J - A_J x), allowing precomputed pseudo-inverses; global randomised block Kaczmarz solves matrix equations A X B = C (arXiv 2204.13920)` |
| 295 | `c30785a6` | `Rule` | `Error estimates beyond the l2 error` | `the classical method is sensitive to correlated adjacent equations; residual-based estimates and expected residual contraction are available for randomised block variants (arXiv 2210.00549)` |
| 296 | `d9f25557` | `Rule` | `ART for tomography` | `the system A x = b has a sparse m x n matrix of ray-pixel weights; a sweep visits the rays one by one, each update touching only the pixels met by the ray, which makes the per-ray cost proportional to the ray length; relaxation 0 < lambda <= 1 trades convergence speed against noise suppression (Gordon-Bender-Herman)` |
| 297 | `f9e0db66` | `Rule` | `Block-Kaczmarz exactness on the FRT` | `one sweep over the p + 1 directions (project onto R_d x = b_d with x <- x + R_d**T(b_d - R_d x)/p for each direction, in any order, starting from x = 0) reproduces f exactly (verified in rational arithmetic for p = 3, 5, 7 and random orders), equivalent to the inversion formula f = (B R - S)/p` |
| 298 | `b087ab89` | `Rule` | `Landweber on the FRT` | `one step with omega = 1/p returns f + (S/p)*1 from x_0 = 0 (verified for p = 5), so the constant S/p is the only error; since the constant mode has eigenvalue p*(p + 1), convergent step sizes need omega < 2/(p*(p + 1)) and then the non-constant error contracts only by 1 - omega*p per step, i.e. a rate p/(p + 1) at best` |


#### P11.C02 Landweber, SIRT and SART  (leaves 299..309, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 299 | `7b703484` | `Rule` | `Landweber iteration` | `x_(k+1) = x_k + omega*A**T*(b - A*x_k) converges for 0 < omega < 2/sigma_1**2 (sigma_1 the largest singular value); on a random consistent 30 x 10 system omega*sigma_1**2 = 1.9 gives error 1.6e-9 after 200 steps and omega*sigma_1**2 = 2.1 diverges (error 4e8)` |
| 300 | `95f33f59` | `Rule` | `Landweber filter factors` | `x_k = sum_i (1 - (1 - omega*sigma_i**2)**k)/sigma_i*(u_i**T b)*v_i, a spectral cutoff that opens successively for smaller sigma_i as k grows; the iterate is a regularised solution for small k and becomes unstable for large k (semiconvergence)` |
| 301 | `b549f685` | `Rule` | `Semiconvergence and stopping` | `the error first decreases then increases for noisy data; the stopping index plays the role of the regularisation parameter with 1/(omega*k) comparable to the Tikhonov parameter lambda (the Tikhonov filter sigma**2/(sigma**2 + lambda) against 1 - exp(-k*omega*sigma**2))` |
| 302 | `8ebc746b` | `Rule` | `SIRT (simultaneous iterative reconstruction technique) is the weighted Landweber iteration x_(k+1) = x_k + lambda*C*A**T*R*(b - A*x_k) with R = diag(1/row sums) and C = diag(1/column sums) for A >= 0 (Jiang-Wang)` | `it converges for 0 < lambda < 2 to a weighted least-squares solution; on a consistent Mojette system (6 x 6 image, directions (1, 0), (0, 1), (1, 1)) lambda = 1 and 1.9 converge to residual 1e-14 in 3000 steps while lambda = 2.1 diverges (residual 1e126)` |
| 303 | `eb2b74dd` | `Rule` | `Cimmino, CAV and DROP` | `other SIRT-type weightings (row weights 1/m, 1/sum_j a_ij**2*s_j) with relaxation bounds 0 < lambda < 2 and the same semiconvergence, all of the form x + lambda*M*A**T*W*(b - A x) with positive definite diagonal M and W` |
| 304 | `6ad2a600` | `Rule` | `SART (Andersen-Kak)` | `sequential per-projection update x_j <- x_j + lambda*sum_(i in S) a_ij*(b_i - <a_i, x>)/rho_i/sum_(i in S) a_ij, with rho_i the row sum, converging for 0 < lambda < 2 in consistent cases (checked on the Mojette system, residual 3.6e-15 for lambda = 1 and 1.8e-15 for lambda = 0.5)` |
| 305 | `a1b59f69` | `Rule` | `Ordered subsets (OS-SART, OSEM)` | `processing the data in M subsets per iteration accelerates the early iterations by roughly a factor M but converges only to a limit cycle for inconsistent data unless the relaxation decreases` |
| 306 | `2cea5f96` | `Rule` | `Krylov methods` | `CGLS (equivalently LSQR in exact arithmetic) minimises the residual norm over x_0 + K_k(A**T*A, A**T*r_0); the error satisfies norm(x - x_k)_(A**T A) <= 2*rho**k*norm(x - x_0)_(A**T A) with rho = (kappa - 1)/(kappa + 1), kappa = cond(A) (checked on a random 30 x 10 system with kappa = 3.29: observed ratios 0.17, 0.10, 0.15 against 2*rho**k)` |
| 307 | `46526244` | `Rule` | `CGLS as a regulariser` | `for ill-posed systems the iteration count acts as the regularisation parameter; early stopping by the discrepancy principle (stop at the first k with norm(b - A x_k) <= tau*delta, tau > 1)` |
| 308 | `6bd090f8` | `Rule` | `Accelerated gradient (FISTA)` | `with t_(k+1) = (1 + sqrt(1 + 4*t_k**2))/2 and step 1/L, F(x_k) - F* <= 2*L*norm(x_0 - x*)**2/(k + 1)**2; checked on a least-squares problem: the observed ratio to the bound was at most 0.0589 over 39 iterations` |
| 309 | `99d80d2e` | `Rule` | `Discrete algebraic reconstruction (DART)` | `alternate ART steps with segmentation to the known grey levels and re-estimation of only the boundary pixels, used when the object has few intensity values` |


### Part P12 — SINOGRAM RANGE CONDITIONS, ILL-POSEDNESS AND REGULARISED INVERSION  (leaves 310..338)


#### P12.C01 Range conditions (Helgason-Ludwig and discrete counterparts)  (leaves 310..318, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 310 | `308327a3` | `Rule` | `Evenness condition` | `every Radon transform satisfies Rf(-alpha, -s) = Rf(alpha, s) (the same line has two parametrisations), so a sinogram over theta in [0, 2*pi) is determined by the half theta in [0, pi)` |
| 311 | `45f09f51` | `Rule` | `Helgason-Ludwig moment conditions` | `for f smooth and rapidly decreasing and every integer m >= 0 the moment integral s**m*Rf(alpha, s) ds is the restriction to the circle of a homogeneous polynomial of degree m in alpha = (cos(theta), sin(theta)); for n = 2 this is a trigonometric polynomial with harmonics m, m - 2, m - 4, ...` |
| 312 | `b6074858` | `Rule` | `Range theorem: a smooth rapidly decreasing g(alpha, s) is the Radon transform of a Schwartz function iff g is even in (alpha, s)` | `(-alpha, -s) and satisfies the moment conditions for all m (Helgason, Ludwig); for f supported in the unit ball the same conditions characterise the range among functions supported in abs(s) <= 1` |
| 313 | `3bc6ceff` | `Rule` | `Low moments of a projection` | `m = 0 gives the total mass, independent of theta; m = 1 gives (c_1*cos(theta) + c_2*sin(theta)) times the mass (centre of mass); m = 2 gives a quadratic form in (cos(theta), sin(theta))` |
| 314 | `23fb2290` | `Rule` | `Check on a disk` | `for a disk of radius R and density 1 centred at c, the moments of its projections are pi*R**2, pi*R**2*(c.n) and pi*R**2*((c.n)**2 + R**2/4) with n = (cos(theta), sin(theta)); numerical integration (step 5e-4) reproduces the ratios to within 2e-5 at three angles` |
| 315 | `91116b2c` | `Rule` | `Discrete zeroth-moment condition` | `for sampled projections of a compactly supported function with detector spacing tau, tau*sum_k p_theta(k*tau) is independent of theta (exactly for the FRT, with S in place of the integral); on the FRT it is the only constraint, p independent equalities` |
| 316 | `3d47c8b6` | `Rule` | `Discrete higher-moment conditions` | `for sinograms sampled finely enough, sum_k (k*tau)**m*p_theta(k*tau)*tau approximates the m-th moment and must be a trigonometric polynomial of degree at most m in theta with parity m; deviations measure inconsistency (quadrature error of order tau**2 for smooth compactly supported p)` |
| 317 | `48b13d8e` | `Rule` | `Consistency use` | `moment conditions are used to correct detector-offset and patient-motion errors (estimating shifts that restore m = 0, 1 consistency), to inpaint truncated sinograms and to test reconstruction data` |
| 318 | `8f716f69` | `Rule` | `Finite Radon range` | `for the FRT on Z_p**2 the range is exactly the set of p*(p + 1) arrays with equal direction sums, dimension p**2, so the discrete range characterisation is complete (no moment tail)` |


#### P12.C02 Ill-posedness and singular values  (leaves 319..328, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 319 | `76a79fc0` | `Rule` | `Singular value decomposition of the 2D Radon transform on the unit disk (Louis; Natterer)` | `R maps L**2(disk) to L**2(S**1 x (-1, 1), (1 - s**2)**(-1/2)) and has singular values sqrt(4*pi/(m + 1)) with multiplicity m + 1 for m = 0, 1, 2, ..., the singular functions being Zernike polynomials and Chebyshev polynomials of the second kind (textbook, not machine-checked)` |
| 320 | `93395f90` | `Rule` | `Smoothing property (Natterer)` | `for f supported in the unit ball of R**n and real alpha, c*norm(f)_alpha <= norm(Rf)_(alpha + (n-1)/2) <= C*norm(f)_alpha, so R smooths by (n - 1)/2 derivatives (one half in 2D) and the inversion is mildly ill-posed` |
| 321 | `b22dcd18` | `Rule` | `Consequences for noise` | `with data errors of size delta in L**2 and f in H**alpha the best attainable reconstruction error behaves like delta**(alpha/(alpha + (n-1)/2)); for n = 2 this is delta**(alpha/(alpha + 1/2)) = delta**(2*alpha/(2*alpha + 1))` |
| 322 | `3171d3d5` | `Rule` | `Noise of the filtered projection` | `for white noise of variance sigma**2 per detector sample the Ram-Lak filtered sample Q(n*tau) = tau*sum_k h[n - k]*p(k*tau) has variance tau**2*sigma**2*sum h**2 = sigma**2/(12*tau**2), and windowed filters scale this by the noise-gain ratios 0.6079, 0.196, 0.1115, 0.090 of the FBP part` |
| 323 | `d7a6a9bf` | `Rule` | `Discrete versus continuous` | `the FRT is perfectly conditioned (cond = sqrt(p + 1)), whereas discretisations of the continuous Radon transform on fixed pixel grids inherit the mild ill-posedness: the smallest singular values tend to zero as the resolution grows (qualitative statement, not machine-checked)` |
| 324 | `14ce1521` | `Rule` | `Limited-angle tomography` | `for angles restricted to an interval the singular values decay exponentially (severely ill-posed; Davison, Louis); uniqueness still holds for compactly supported f since the Fourier transform is real-analytic, but the inversion is unstable` |
| 325 | `2b6bda63` | `Rule` | `Visible singularities (Quinto)` | `a singularity of f at x with conormal direction xi is stably recoverable from limited-angle data iff the line through x with normal xi belongs to the measured set of lines; other singularities are blurred` |
| 326 | `20f49c74` | `Rule` | `Interior problem` | `reconstructing f inside a region of interest from truncated projections that miss the rest of the object has a non-trivial null space of functions (non-unique), unless extra information (a known subregion, piecewise polynomial structure) is available (textbook)` |
| 327 | `6c4651f7` | `Rule` | `Sparse-view tomography` | `with few views the null space of the discrete system is large (Katz-type counts above), and reconstruction relies on priors (total variation, sparsity, learned priors)` |
| 328 | `461034af` | `Rule` | `Total variation recovery from few Fourier lines (Candes-Romberg-Tao 2006)` | `piecewise constant phantoms with sparse gradient are recovered exactly by TV minimisation from a small fraction of Fourier samples on radial lines (empirical result plus theory for random sampling with samples proportional to the gradient sparsity times a logarithm)` |


#### P12.C03 Regularised inversion with error laws  (leaves 329..338, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 329 | `59e23434` | `Rule` | `Tikhonov regularisation` | `x_lambda = (A**T*A + lambda*I)**(-1)*A**T*b = sum_i sigma_i/(sigma_i**2 + lambda)*(u_i**T b)*v_i with filter factors sigma_i**2/(sigma_i**2 + lambda); identity checked numerically (difference 4e-15)` |
| 330 | `2652cf38` | `Rule` | `Tikhonov error decomposition` | `norm(x_lambda - x)**2 = sum_i (lambda/(sigma_i**2 + lambda))**2*(v_i**T x)**2 + sum_i (sigma_i/(sigma_i**2 + lambda))**2*(u_i**T e)**2, a bias term decreasing with smaller lambda and a variance term bounded by norm(e)**2/(4*lambda) since sigma/(sigma**2 + lambda) <= 1/(2*sqrt(lambda))` |
| 331 | `d2399104` | `Rule` | `Truncated SVD` | `x_k = sum_(i<=k) (u_i**T b/sigma_i)*v_i has error norm(x_k - x)**2 = sum_(i>k) (v_i**T x)**2 + sum_(i<=k) (u_i**T e/sigma_i)**2, with noise term at most norm(e)**2/sigma_k**2` |
| 332 | `b295d595` | `Rule` | `Discrepancy principle (Morozov)` | `choose lambda (or k) with norm(A*x_lambda - b) = tau*delta for a known noise level delta and tau >= 1 (a slightly larger residual is accepted); L-curve and generalised cross-validation, min over lambda of norm(A*x_lambda - b)**2/(m - trace(A*(A**T*A + lambda*I)**(-1)*A**T))**2, are the data-driven alternatives` |
| 333 | `c080726c` | `Rule` | `Order-optimality` | `for the smoothing order 1/2 of the Radon transform and source condition f in H**alpha, Tikhonov and TSVD with the discrepancy principle attain the rate delta**(alpha/(alpha + 1/2)), the rate above (textbook regularisation theory)` |
| 334 | `ffbc09b7` | `Rule` | `Total variation regularisation` | `minimise (1/2)*norm(A x - b)**2 + lambda*TV(x) with TV(x) = sum of the norms of the discrete gradient vectors; it preserves edges but produces staircasing in smooth regions and is solved by primal-dual or splitting methods` |
| 335 | `b74396f2` | `Rule` | `Norm of the discrete gradient` | `the 2D forward-difference gradient D has norm(D)**2 <= 8 (the periodic case attains 8 at the checkerboard frequency (pi, pi), verified), so the primal-dual steps must satisfy tau*sigma*norm(K)**2 <= 1 with norm(K)**2 = 8 for K = D` |
| 336 | `c265ee8d` | `Rule` | `Chambolle projection step` | `the dual projection algorithm for the ROF model converges for step tau <= 1/8 in 2D (Chambolle 2004, from the same bound norm(D)**2 <= 8)` |
| 337 | `0c71c977` | `Rule` | `Total variation with a tomography operator` | `for the stacked operator K = (A, D) one has norm(K)**2 = norm(A**T A + D**T D) <= norm(A)**2 + 8, which bounds the primal-dual step product tau*sigma <= 1/(norm(A)**2 + 8)` |
| 338 | `55ba6a55` | `Rule` | `Learned priors and guarantees` | `a learned prior (unrolled network, plug-and-play denoiser, regularisation by denoising) converges when the denoiser is nonexpansive or firmly nonexpansive (plug-and-play proximal splitting), but no recovery guarantee comparable to the TV compressed-sensing theorem is available for a generic network (textbook caveat)` |


### Part P13 — DISCRETE ABEL, MELLIN-ABEL, HOUGH, RIDGELET AND CURVELET LINKS  (leaves 339..360)


#### P13.C01 Abel transform and its discrete forms  (leaves 339..347, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 339 | `079b2335` | `Rule` | `Abel transform` | `F(y) = 2*integral(y..infinity) f(r)*r/sqrt(r**2 - y**2) dr = integral(-inf..inf) f(sqrt(x**2 + y**2)) dx, the projection of a circularly symmetric function; the inverse is f(r) = -(1/pi)*integral(r..infinity) F'(y)/sqrt(y**2 - r**2) dy for f dropping faster than 1/r` |
| 340 | `0b1a5f15` | `Rule` | `Abel as half-integration` | `with g(u) = f(sqrt(u)) and G(v) = F(sqrt(v)) one has G(v) = integral(v..infinity) g(u)/sqrt(u - v) du, i.e. G = sqrt(pi)*W**(1/2) g with W**(1/2) the Weyl fractional integral of order 1/2; the Abel inverse is the half-derivative, a mildly ill-posed (order 1/2) operation` |
| 341 | `80a8a3e2` | `Rule` | `Mellin transform of the Abel pair` | `M[F](s) = B(s/2, 1/2)*M[f](s + 1) with B the beta function, so M[f](s + 1) = M[F](s)*Gamma((s + 1)/2)/(sqrt(pi)*Gamma(s/2)) (checked for f = e**(-r**2), F = sqrt(pi)*e**(-y**2) at s = 0.7, 1.5, 3.0)` |
| 342 | `21d84d2a` | `Rule` | `Projection-slice for radial functions` | `the 1D Fourier transform of the Abel transform equals the 2D Fourier transform of f, i.e. the Hankel transform of order 0, so Abel followed by Fourier equals Hankel (the Fourier-Hankel-Abel cycle)` |
| 343 | `7be842f0` | `Rule` | `Onion-peeling discrete Abel (annuli of unit width, f_i constant on [i, i + 1), lines of sight at heights y = j)` | `F_j = sum_(i>=j) A_ji*f_i with A_ji = 2*(sqrt((i + 1)**2 - j**2) - sqrt(max(i**2 - j**2, 0))); the matrix is upper triangular with diagonal A_jj = 2*sqrt(2*j + 1) and first row sum 2 per annulus (F_0 = 2*sum f_i), verified for n = 8` |
| 344 | `5458001a` | `Rule` | `Onion-peeling inversion` | `back-substitution from the outermost annulus recovers f exactly from exact data (error 1e-16 for n = 8) in O(n**2) operations; for noisy data the errors propagate inward and are amplified` |
| 345 | `04cceeb9` | `Rule` | `Conditioning of the onion-peeling matrix` | `the infinity-norm of A is 2*n (first row) and that of A**-1 is 0.9572, 0.9794, 0.9899, 0.9950 for n = 8, 16, 32, 64, so the infinity-norm condition number grows like 2*n (linear), the mild ill-posedness of the half derivative` |
| 346 | `5829a91a` | `Rule` | `Basis-set and Fourier-Hankel Abel inversion` | `expanding f in a basis whose Abel transforms are known analytically (BASEX, Gaussian-like basis functions) or computing the inversion by FFT, Hankel and inverse FFT stages are the smoothed alternatives to onion peeling that damp noise by the basis cutoff` |
| 347 | `e4a1a14b` | `Rule` | `Tomography of radial objects` | `for a radially symmetric object a single projection suffices; the FBP formula reduces to the Abel inversion, and the FRT counterpart does not exist (no rotational symmetry on Z_p**2)` |


#### P13.C02 Hough transform discretisation  (leaves 348..354, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 348 | `926b9876` | `Rule` | `Hough transform of points` | `a point (x, y) maps to the sinusoid rho = x*cos(theta) + y*sin(theta) (amplitude sqrt(x**2 + y**2)); collinear points have sinusoids through one common point (rho_0, theta_0), the point-line duality; the Hough transform of an edge image is the Radon transform of the counting measure on the edge points` |
| 349 | `b3d134dc` | `Rule` | `Discrete accumulator` | `H(rho_i, theta_j) = number of edge points with abs(x*cos(theta_j) + y*sin(theta_j) - rho_i) < delta_rho/2; every edge point votes once per angle, so the cost is O(M*N_theta) for M edge points and N_theta angles, and a perfectly aligned line of L points produces the peak value L` |
| 350 | `e3a4e731` | `Rule` | `Resolution rule` | `a line of length L at angle error delta_theta deviates by L*delta_theta, which must stay below delta_rho to avoid splitting votes over rho bins, so delta_theta <= delta_rho/L and N_theta >= pi*L/delta_rho; for a square image of side n with delta_rho = 1 pixel and L up to sqrt(2)*n this gives N_theta of the order of 4.4*n angles` |
| 351 | `487642cb` | `Rule` | `Gradient-guided voting` | `using the local gradient direction (O'Gorman-Clowes) restricts each point to a small theta interval, reducing the votes per point and the spurious peaks` |
| 352 | `e8c78548` | `Rule` | `Circle Hough transform` | `each edge point votes for the circle of candidate centres (a, b) around it for every radius r, accumulator of size N_a*N_b*N_r (three dimensions), total votes M*sum_r (circumference in cells); with a known gradient direction each point votes for one centre per radius, O(M*N_r)` |
| 353 | `edfed1f5` | `Rule` | `Memory growth` | `the accumulator has one dimension per shape parameter (ellipses: 4 to 5), so memory grows exponentially with the number of parameters, which motivates randomised, probabilistic, kernel-based and generalised Hough variants` |
| 354 | `a78b8d3e` | `Rule` | `Fast Hough` | `the dyadic Radon transform (Gotz-Druckmuller, Brady) gives all line accumulators of an N x N image for N slopes in N**2*log2 N additions (instrumented counts above)` |


#### P13.C03 Ridgelets and curvelets (definition level)  (leaves 355..360, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 355 | `3776428b` | `Rule` | `Ridgelet transform` | `the ridgelet coefficients of f are the one-dimensional wavelet coefficients, in the offset variable, of the Radon slices of f: Rf(a, b, theta) = integral Rf(theta, t)*a**(-1/2)*psi((t - b)/a) dt; ridgelets are ridge functions (constant along lines) and are optimal for singularities along lines` |
| 356 | `9bab18e2` | `Rule` | `Finite ridgelet transform` | `the finite Radon transform followed by an orthonormal 1D basis per direction is an orthonormal transform of p x p images (previous part); its basis elements are ridge-shaped patterns concentrated along the lines of Z_p**2` |
| 357 | `de6e9a3f` | `Rule` | `Curvelets (Candes-Donoho)` | `tight frame elements at scale 2**-j with length about 2**(-j/2) and width 2**-j (parabolic scaling width ~ length**2) and orientation spaced by 2**(-j/2) radians; curvelets are wavelets on Radon slices localised to blocks of size matched to the scale` |
| 358 | `6d7906ac` | `Rule` | `Optimal approximation` | `for f piecewise C**2 with C**2 edges, the best N-term curvelet approximation has squared error of order N**(-2)*(log N)**3, against N**(-1) for wavelets (Candes-Donoho 2004, textbook theorem)` |
| 359 | `a4dbf59e` | `Rule` | `Discrete curvelet transform (Candes-Demanet-Donoho-Ying)` | `two fast implementations (unequispaced FFT and frequency wrapping), cost O(n**2*log n) for an n x n image with a redundancy of a few (definition level)` |
| 360 | `ac0cc0b3` | `Rule` | `Link to the Radon domain` | `the Fourier support of a ridgelet is a radial band along one direction and that of a curvelet is a wedge, so the Fourier-slice theorem links both to the angular sampling of the sinogram` |


### Part P14 — TOEPLITZ, HANKEL, CIRCULANT AND CAUCHY VIEWS  (leaves 361..381)


#### P14.C01 Circulant and block-circulant structure  (leaves 361..364, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 361 | `b14243c8` | `Rule` | `Circulant diagonalisation` | `every circulant C = circ(c) of order N is diagonalised by the DFT with eigenvalues DFT(c); the Z_N Hilbert operator is the circulant with kernel h_N and eigenvalues {0, -i, +i} (multiplicities above), a skew-symmetric normal matrix` |
| 362 | `81400f5a` | `Rule` | `FRT normal operator as BCCB` | `on Z_p**2 the matrix R**T R = p*I + J is block circulant with circulant blocks (a convolution on the group Z_p**2 with kernel p*delta + 1), diagonal in the 2D DFT basis with eigenvalue p at every nonzero frequency and p*(p + 1) at the origin` |
| 363 | `8ab7014f` | `Rule` | `General group-convolution form` | `for the lines of Z_N**2 the normal operator is the convolution with the sum of the line indicators through the origin, with 2D DFT eigenvalues N*c(u) (c(u) from the composite-size table); an N x N BCCB matrix-vector product costs O(N**2*log N)` |
| 364 | `c9285765` | `Rule` | `Per-direction operators` | `R_d**T R_d is the convolution with the indicator of one line through the origin, with DFT eigenvalue N on the annihilator line and 0 elsewhere, an orthogonal projector scaled by N` |


#### P14.C02 Toeplitz structure of filtering  (leaves 365..373, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 365 | `4385672e` | `Rule` | `FBP filtering as a Toeplitz product` | `filtering one projection of length M with the ramp kernel is multiplication by the M x M Toeplitz matrix with entries tau*h[j - k] (h the kernel for detector spacing tau); a fast product embeds it in a circulant of order N >= 2*M - 1 and uses three FFTs` |
| 366 | `cfb326f6` | `Rule` | `Ram-Lak Toeplitz matrix` | `T_n with entries h_RL[j - k] is symmetric positive definite with spectrum inside (0, 1/2) (the symbol abs(f) lies in [0, 1/2]); measured extreme eigenvalues 0.043742 and 0.456258 (n = 8), 0.02246 and 0.47754 (n = 16), 0.011376 and 0.488624 (n = 32)` |
| 367 | `4b441f12` | `Rule` | `Spectral symmetry of the Ram-Lak Toeplitz matrix` | `with D = diag((-1)**j) one has D*T_n*D = I/2 - T_n (the off-diagonal taps change sign, the diagonal 1/4 does not), so the eigenvalues come in pairs lambda and 1/2 - lambda (extreme pairs sum to 0.5, verified for n = 8, 16, 32)` |
| 368 | `2b2f3bc2` | `Rule` | `Conditioning of the ramp Toeplitz matrix` | `lambda_min is about 0.35/n (0.043742 for n = 8, 0.02246 for 16, 0.011376 for 32), so cond(T_n) is about 1.34*n (10.43, 21.26, 42.95), growing linearly with the projection length` |
| 369 | `a0d2f96c` | `Rule` | `Szego distribution: for a bounded real symbol a the eigenvalues of T_n(a) are distributed as a, (1/n)*sum_j F(lambda_j)` | `integral from -1/2 to 1/2 of F(a(f)) df; for the ramp the eigenvalues fill (0, 1/2) with the density of abs(f)` |
| 370 | `6d7db1e4` | `Rule` | `Hilbert Toeplitz` | `the finite section T_n(h) of the ideal transformer has symbol -i*sgn(w) with modulus 1, so its singular values cluster at 1 (Avram-Parter) and its norm tends to 1 from below (measured values above)` |
| 371 | `7df157e9` | `Rule` | `Laurent operator block form` | `on l2(Z) = l2(Z_<0) + l2(Z_>=0) a Laurent (convolution) operator with symbol phi is the 2 x 2 block matrix [[T(phi), H(phi~)], [H(phi), T(phi~)]] of Toeplitz and Hankel operators, the structure behind the Riesz projection and the Hilbert transform` |
| 372 | `4801eb06` | `Rule` | `Fast Toeplitz and Hankel products` | `any n x n Toeplitz or Hankel matrix-vector product costs O(n*log n) by circulant embedding (order at least 2*n - 1); applying the Hilbert kernel 2/(pi*n) to a long record is the same operation` |
| 373 | `aafd9a70` | `Rule` | `Displacement rank` | `Toeplitz and Hankel matrices have displacement rank at most 2 (Kailath), the Hilbert matrix and any Cauchy matrix 1/(x_i - y_j) have displacement rank 1 with respect to diagonal displacement operators, which gives fast solvers` |


#### P14.C03 Hankel and Cauchy views of the Hilbert matrix  (leaves 374..381, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 374 | `490a795d` | `Rule` | `Hilbert matrix as Hankel and Cauchy` | `H_n with entries 1/(i + j - 1) is a Hankel matrix and also the Cauchy matrix 1/(x_i - y_j) with x_i = i - 1/2 and y_j = 1/2 - j` |
| 375 | `2be917cb` | `Rule` | `Determinant of the Hilbert matrix` | `det(H_n) = c_n**4/c_(2*n) with c_m = prod_(k=1..m-1) k!; exact values 1/12 (n = 2), 1/2160 (n = 3), 1/6048000 (n = 4), 1/266716800000 (n = 5), 1/186313420339200000 (n = 6) (verified in rational arithmetic)` |
| 376 | `02281398` | `Rule` | `Integer inverse of the Hilbert matrix` | `(H_n**-1)[i, j] = (-1)**(i + j)*(i + j - 1)*C(n + i - 1, n - j)*C(n + j - 1, n - i)*C(i + j - 2, i - 1)**2 (verified for n = 2..6; all entries integers)` |
| 377 | `1d3c9d01` | `Rule` | `Conditioning of the Hilbert matrix` | `cond_2(H_n) grows like (1 + sqrt(2))**(4*n) = exp(3.5255*n) to leading exponential order, so inversion in floating point is hopeless beyond n of order 12; the infinite Hilbert matrix is a bounded operator of norm pi` |
| 378 | `545b5f7e` | `Rule` | `Nehari theorem` | `the Hankel operator with matrix (a_(i + j)) is bounded on l2 iff there is phi in L**infinity(T) with Fourier coefficients phi^(n) = a_n for n >= 0, and its norm equals the least L**infinity norm of such phi (textbook)` |
| 379 | `a3a5c793` | `Rule` | `Kronecker theorem` | `a Hankel matrix (a_(i + j)) has finite rank r iff the generating function sum a_n*z**n is rational of degree r; sequences a_n = sum c_k*lambda_k**n give finite-rank Hankel matrices, the basis of Prony and ESPRIT frequency estimation` |
| 380 | `b45d2613` | `Rule` | `Rank-one images and Mojette` | `for f = a*b**T the projection in direction (1, 1) is the cross-correlation of a and b (checked for sizes 5 and 4) and in direction (p, q) the product of A(z**-q) and B(z**p), a sparse (up-sampled) Toeplitz-type convolution` |
| 381 | `5e0facc7` | `Rule` | `Anti-diagonal sums of a matrix (Mojette direction (1, -1)) are Hankel-structured sums` | `the sums over k + l = const are the coefficients of F(z, z), a polynomial product when the image is rank one` |


### Part P15 — DISCRETE HILBERT TRANSFORM: WORKED VALUES, TRIGONOMETRIC IDENTITIES AND EXACT PAIRS  (leaves 382..421)


#### P15.C01 Circulant kernels for small N (the inverse DFT of the multiplier, h_N[n] for n = 0..N-1; values checked against the DFT)  (leaves 382..390, 9 leaves)

| ord | key | kind | expression | kernel h_N[n], n = 0..N-1 |
|---:|:---|:---|:---|:---|
| | | | **Even N (Nyquist bin annihilated)** | |
| 382 | `38af8710` | `Row` | `N = 4` | `[0, 0.5, 0, -0.5]` |
| 383 | `3aaf8a36` | `Row` | `N = 6` | `[0, 0.57735, 0, 0, 0, -0.57735]` |
| 384 | `44af99f4` | `Row` | `N = 8` | `[0, 0.603553, 0, 0.103553, 0, -0.103553, 0, -0.603553]` |
| 385 | `fa5de90d` | `Row` | `N = 10` | `[0, 0.615537, 0, 0.145309, 0, 0, 0, -0.145309, 0, -0.615537]` |
| 386 | `f85de5e7` | `Row` | `N = 12` | `[0, 0.622008, 0, 0.166667, 0, 0.044658, 0, -0.044658, 0, -0.166667, 0, -0.622008]` |
| | | | **Odd N (no Nyquist bin)** | |
| 387 | `3faf9215` | `Row` | `N = 3` | `[0, 0.57735, -0.57735]` |
| 388 | `39af88a3` | `Row` | `N = 5` | `[0, 0.615537, -0.145309, 0.145309, -0.615537]` |
| 389 | `45af9b87` | `Row` | `N = 9` | `[0, 0.630142, -0.040441, 0.19245, -0.093233, 0.093233, -0.19245, 0.040441, -0.630142]` |
| | | | **Rules** | |
| 390 | `b95fdf3e` | `Rule` | `Exact small-N kernels` | `N = 4 has h_4 = [0, 1/2, 0, -1/2], N = 6 has h_6[1] = sqrt(3)/3 = 0.577350 (and h_6[3] = 0 because cot(pi/2) = 0), N = 8 has h_8[1] = (1 + sqrt(2))/4 and h_8[3] = (sqrt(2) - 1)/4, N = 12 has h_12[1] = (2 + sqrt(3))/6 and h_12[3] = 1/6 and h_12[5] = (2 - sqrt(3))/6 (cot(pi/12) = 2 + sqrt(3), cot(pi/4) = 1, cot(5*pi/12) = 2 - sqrt(3))` |


#### P15.C02 Trigonometric identities behind the circulant kernels  (leaves 391..398, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 391 | `b8392a65` | `Rule` | `Sine sum, even N` | `sum_(k=1..N/2-1) sin(2*pi*k*n/N) = cot(pi*n/N) for odd n and 0 for even n (0 < n < N), the identity that turns the multiplier into the kernel (2/N)*cot(pi*n/N)` |
| 392 | `2e449218` | `Rule` | `Sine sum, odd N` | `sum_(k=1..(N-1)/2) sin(2*pi*k*n/N) = (cot(pi*n/N) - (-1)**n/sin(pi*n/N))/2 for 0 < n < N, giving the odd-N kernel (2/N) times this sum` |
| 393 | `7e98a903` | `Rule` | `Cotangent-square sum over odd indices` | `sum_(n odd, 0<n<N) cot(pi*n/N)**2 = N*(N - 2)/4 for even N (Parseval for the kernel: sum h_N**2 = (N - 2)/N; checked N = 4..14, e.g. N = 8 gives 12)` |
| 394 | `8ff7d0ec` | `Rule` | `Kernel energy` | `sum_n h_N[n]**2 = (N - 2)/N for even N and (N - 1)/N for odd N (the multiplier has modulus 1 on N - 2, respectively N - 1, bins)` |
| 395 | `03608e93` | `Rule` | `Zero mean of the kernel` | `sum_n h_N[n] = 0 for all N >= 3 (the multiplier vanishes at k = 0)` |
| 396 | `edd9aa76` | `Rule` | `Classical sums` | `sum_(n=1..N-1) cot(pi*n/N)**2 = (N - 1)*(N - 2)/3 and sum_(n=1..N-1) 1/sin(pi*n/N)**2 = (N**2 - 1)/3 (checked N = 3..19)` |
| 397 | `ba217eb0` | `Rule` | `Cosecant-square sums by parity (even N)` | `sum over odd n of 1/sin(pi*n/N)**2 = N**2/4 and over even n of 1/sin(pi*n/N)**2 = (N**2 - 4)/12 (checked N = 4..12); the first sum gives the zero DC response of the frequency-sampled Ram-Lak kernel, 1/4 - (1/N**2)*N**2/4 = 0` |
| 398 | `a59354c0` | `Rule` | `Large-N limit of the kernel: (2/N)*cot(pi*n/N) = (2/(pi*n))*(pi*n/N)*cot(pi*n/N) = (2/(pi*n))*(1 - (pi*n/N)**2/3 - ...), so h_N[n]` | `2/(pi*n) with relative error about (pi*n/N)**2/3 (n = 1: N = 8 gives 0.603553 against 0.636620, N = 32 gives 0.634573)` |


#### P15.C03 Exact discrete Hilbert pairs for bandlimited sequences (bandlimit below pi, so the sampled continuous pair is exact; every row checked numerically with the kernel summed over abs(n) <= 40000, error below 2e-4)  (leaves 399..410, 12 leaves)

| ord | key | kind | expression | discrete Hilbert transform H{x}[n] |
|---:|:---|:---|:---|:---|
| | | | **Sinc-type sequences** | |
| 399 | `f6c8aa91` | `Row` | `sin(a*n)/(pi*n) (x[0] = a/pi), 0 < a < pi` | `(1 - cos(a*n))/(pi*n) for n != 0 and 0 at n = 0` |
| 400 | `fe9e3c0c` | `Row` | `cos(w0*n)*sin(a*n)/(pi*n), a < w0 < pi - a` | `sin(w0*n)*sin(a*n)/(pi*n) (discrete Bedrosian)` |
| 401 | `d4ab23d5` | `Row` | `sin(w0*n)*sin(a*n)/(pi*n), a < w0 < pi - a` | `-cos(w0*n)*sin(a*n)/(pi*n)` |
| | | | **Tones and modulated tones** | |
| 402 | `0e56c324` | `Row` | `cos(w0*n + phi), 0 < w0 < pi` | `sin(w0*n + phi)` |
| 403 | `1baf2401` | `Row` | `sin(w0*n + phi), 0 < w0 < pi` | `-cos(w0*n + phi)` |
| 404 | `837a65d9` | `Row` | `e**(i*w0*n), 0 < w0 < pi` | `-i*e**(i*w0*n)` |
| 405 | `448cfd4e` | `Row` | `e**(i*w0*n), -pi < w0 < 0` | `+i*e**(i*w0*n)` |
| 406 | `55ed014b` | `Row` | `c (constant) and (-1)**n` | `0 (DC and Nyquist are annihilated)` |
| | | | **Operations** | |
| 407 | `c6fbdf50` | `Row` | `(-1)**n*x[n]` | `-(-1)**n*H{x}[n] (anticommutes with modulation by (-1)**n; verified on Z_32)` |
| 408 | `b0e31016` | `Row` | `x[-n]` | `-(H{x})[-n] (verified on Z_32)` |
| 409 | `81609671` | `Row` | `x[n - k]` | `H{x}[n - k] (shift invariance)` |
| 410 | `82d55d88` | `Row` | `even sequence x[-n] = x[n]` | `odd sequence (H{x}[-n] = -H{x}[n], verified on Z_32)` |


#### P15.C04 Hilbert transform of short vectors on Z_8 (values rounded to 6 digits, DFT multiplier with the Nyquist bin zero)  (leaves 411..421, 11 leaves)

| ord | key | kind | expression | H{x} |
|---:|:---|:---|:---|:---|
| | | | **Elementary inputs** | |
| 411 | `948ef7df` | `Row` | `impulse [1,0,0,0,0,0,0,0]` | `[0, 0.603553, 0, 0.103553, 0, -0.103553, 0, -0.603553]` |
| 412 | `11854623` | `Row` | `impulse at n = 1` | `[-0.603553, 0, 0.603553, 0, 0.103553, 0, -0.103553, 0]` |
| 413 | `56fd95a9` | `Row` | `two impulses [1,1,0,0,0,0,0,0]` | `[-0.603553, 0.603553, 0.603553, 0.103553, 0.103553, -0.103553, -0.103553, -0.603553]` |
| 414 | `3b1e72e8` | `Row` | `step half [1,1,1,1,0,0,0,0]` | `[-0.707107, 0, 0, 0.707107, 0.707107, 0, 0, -0.707107]` |
| 415 | `cd476559` | `Row` | `ramp [0,1,2,3,4,5,6,7]` | `[3.828427, -1.000000, -1.000000, -1.828427, -1.828427, -1.000000, -1.000000, 3.828427]` |
| 416 | `87059458` | `Row` | `alternating [1,-1,1,-1,1,-1,1,-1]` | `[0, 0, 0, 0, 0, 0, 0, 0]` |
| 417 | `cca58bdd` | `Row` | `constant [1,1,1,1,1,1,1,1]` | `[0, 0, 0, 0, 0, 0, 0, 0]` |
| | | | **Whole-bin tones** | |
| 418 | `bc0fbde8` | `Row` | `cos(2*pi*1*n/8)` | `sin(2*pi*1*n/8) = [0, 0.707107, 1.000000, 0.707107, 0, -0.707107, -1.000000, -0.707107]` |
| 419 | `a767c5c3` | `Row` | `cos(2*pi*2*n/8)` | `sin(2*pi*2*n/8) = [0, 1.000000, 0, -1.000000, 0, 1.000000, 0, -1.000000]` |
| 420 | `5282b822` | `Row` | `cos(2*pi*3*n/8)` | `sin(2*pi*3*n/8) = [0, 0.707107, -1.000000, 0.707107, 0, -0.707107, 1.000000, -0.707107]` |
| 421 | `fdb71e06` | `Row` | `cos(pi*n) (Nyquist)` | `0 (the Nyquist component is removed)` |


### Part P16 — FINITE RADON TRANSFORM: WORKED EXAMPLES, SPECIAL IMAGES AND ALGEBRA  (leaves 422..446)


#### P16.C01 Worked example on Z_3**2  (leaves 422..430, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 422 | `dc289411` | `Rule` | `Example image on Z_3**2` | `f(x, y) = 3*x + y + 1 for x, y in {0, 1, 2} (rows x = 0, 1, 2 hold 1 2 3 / 4 5 6 / 7 8 9), total S = 45` |
| 423 | `c3116d1d` | `Rule` | `Direction m = 0 (lines y = 0*x + t, t = 0, 1, 2)` | `FRT values [12, 15, 18] with direction sum 45` |
| 424 | `95500f33` | `Rule` | `Direction m = 1 (lines y = 1*x + t, t = 0, 1, 2)` | `FRT values [15, 15, 15] with direction sum 45` |
| 425 | `efbf3161` | `Rule` | `Direction m = 2 (lines y = 2*x + t, t = 0, 1, 2)` | `FRT values [15, 15, 15] with direction sum 45` |
| 426 | `e4883597` | `Rule` | `Vertical direction (lines x = t)` | `FRT values [6, 15, 24] with direction sum 45, equal to the other three direction sums (the range condition)` |
| 427 | `92fcc40e` | `Rule` | `Inversion at (0, 0)` | `the four lines through the point have sums [12, 15, 15, 6], total 48, and (48 - 45)/3 = 1 = f(0, 0)` |
| 428 | `08167865` | `Rule` | `Inversion at (1, 2)` | `the four lines through the point have sums [18, 15, 15, 15], total 63, and (63 - 45)/3 = 6 = f(1, 2)` |
| 429 | `e7d95dbd` | `Rule` | `Inversion at (2, 1)` | `the four lines through the point have sums [15, 15, 15, 24], total 69, and (69 - 45)/3 = 8 = f(2, 1)` |
| 430 | `7356f35c` | `Rule` | `Counts for p = 3` | `4 directions, 12 lines, 9 points, 3 points per line, 4 lines per point; the 12 x 9 incidence matrix has rank 9 over Q and rank 6 over GF(3) (= p*(p+1)/2)` |


#### P16.C02 Images with known finite Radon transforms (checked by direct evaluation for p = 5, 7, 11)  (leaves 431..441, 11 leaves)

| ord | key | kind | expression | Rf(m, t) (m in Z_p, t in Z_p; vertical direction treated analogously) |
|---:|:---|:---|:---|:---|
| | | | **Elementary images** | |
| 431 | `140b7c60` | `Row` | `delta at (x0, y0)` | `1 on the p + 1 lines through (x0, y0) (m, t = y0 - m*x0) and (inf, x0), 0 on all other lines` |
| 432 | `9db3cc32` | `Row` | `constant c` | `c*p on every line (all p*(p + 1) values equal)` |
| 433 | `2f7cfe36` | `Row` | `indicator of the line y = a*x + b` | `p on the line itself (m = a, t = b), 0 on the other lines of its direction and 1 on every line of every other direction` |
| 434 | `eadde99b` | `Row` | `ridge function g(a*x + b*y) with b != 0` | `in the direction m0 = -a/b (mod p) the value p*g(b*t) at intercept t, and the constant sum_u g(u) on every line of every other direction` |
| | | | **Characters and chirps** | |
| 435 | `d287d54a` | `Row` | `plane wave exp(2*pi*i*(k*x + l*y)/p), (k, l) != (0, 0)` | `nonzero in exactly one direction (m = -k/l if l != 0, vertical if l = 0): there p*exp(2*pi*i*l*t/p) (respectively p*exp(2*pi*i*k*t/p)), and 0 in all p other directions` |
| 436 | `e5b3c331` | `Row` | `plane wave with k = l = 0 (constant 1)` | `p on every line` |
| 437 | `d4e5702b` | `Row` | `chirp exp(2*pi*i*(x**2 + y**2)/p), p = 5` | `abs(Rf) = sqrt(p) = 2.236068 on all lines except the directions m = 2, 3 (m**2 = -1 mod p), where abs(Rf) = 5 at t = 0 and 0 elsewhere` |
| 438 | `d6e57351` | `Row` | `chirp exp(2*pi*i*(x**2 + y**2)/p), p = 7` | `abs(Rf) = sqrt(p) = 2.645751 on all p*(p + 1) lines (-1 is a non-residue mod p, so 1 + m**2 never vanishes)` |
| 439 | `b7393032` | `Row` | `chirp exp(2*pi*i*(x**2 + y**2)/p), p = 11` | `abs(Rf) = sqrt(p) = 3.316625 on all p*(p + 1) lines (-1 is a non-residue mod p, so 1 + m**2 never vanishes)` |
| 440 | `b5392d0c` | `Row` | `chirp exp(2*pi*i*(x**2 + y**2)/p), p = 13` | `abs(Rf) = sqrt(p) = 3.605551 on all lines except the directions m = 5, 8 (m**2 = -1 mod p), where abs(Rf) = 13 at t = 0 and 0 elsewhere` |
| 441 | `3dd2635b` | `Row` | `chirp exp(2*pi*i*(x**2 + y**2)/p), general odd prime p` | `abs(Rf(m, t)) = sqrt(p) for every line with 1 + m**2 != 0 (mod p) and for the vertical lines (a Gauss sum of modulus sqrt(p)); if p = 1 (mod 4) the two directions with m**2 = -1 give p on the lines with t = 0 and 0 on the others` |


#### P16.C03 Algebraic properties of the finite Radon transform (verified exactly or to 1e-12)  (leaves 442..446, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 442 | `c1329200` | `Rule` | `Parseval-type identity` | `sum over all lines of (Rf)**2 = p*sum_(x,y) f(x, y)**2 + S**2, the quadratic form of R**T R = p*I + J (verified exactly for p = 7)` |
| 443 | `94fb0cc2` | `Rule` | `Total over lines` | `sum over all p*(p + 1) lines of Rf = (p + 1)*S (every point lies on p + 1 lines)` |
| 444 | `1520316c` | `Rule` | `Translation law` | `if g(x, y) = f(x - a, y - b) then Rg(m, t) = Rf(m, t - (b - m*a)) and Rg(inf, t) = Rf(inf, t - a), so translation permutes the lines within each direction (verified for p = 7, (a, b) = (2, 3))` |
| 445 | `cbe0b763` | `Rule` | `Convolution theorem` | `the finite Radon transform of the 2D cyclic convolution on Z_p**2 is, in each direction m, the 1D cyclic convolution of the projections: R(f * g)(m, .) = Rf(m, .) * Rg(m, .) (verified exactly for p = 7), the group-algebra form of the Fourier slice theorem` |
| 446 | `80659286` | `Rule` | `Automorphism group` | `the affine group AGL(2, p) of Z_p**2 permutes the lines and acts on the p + 1 directions through PGL(2, p) (order p*(p**2 - 1), 3-transitive on the projective line); abs(AGL(2, p)) = p**2*(p**2 - 1)*(p**2 - p), i.e. 432 for p = 3, 12000 for p = 5, 98784 for p = 7` |


### Part P17 — MOJETTE AND DISCRETE TOMOGRAPHY: TABLES OF CASES, GHOSTS AND COUNTS  (leaves 447..486)


#### P17.C01 Katz criterion on concrete cases (image P x Q, nullity = max(0, P - sum abs(p_i))*max(0, Q - sum abs(q_i)), all verified by exact rank over the rationals)  (leaves 447..463, 17 leaves)

| ord | key | kind | expression | sum abs(p), sum abs(q), bins, nullity and verdict |
|---:|:---|:---|:---|:---|
| | | | **Two and three directions** | |
| 447 | `87b464b3` | `Row` | `4 x 4, (1,0), (0,1)` | `sums 1, 1; 8 bins for 16 pixels; nullity 9, not unique` |
| 448 | `cd83402b` | `Row` | `3 x 3, (1,0), (0,1)` | `sums 1, 1; 6 bins for 9 pixels; nullity 4, not unique` |
| 449 | `e20a400f` | `Row` | `1 x 5, (1,0), (0,1)` | `sums 1, 1; 6 bins for 5 pixels; nullity 0, unique` |
| 450 | `bdf2d110` | `Row` | `4 x 4, (1,0), (0,1), (1,1)` | `sums 2, 2; 15 bins for 16 pixels; nullity 4, not unique` |
| 451 | `44be417d` | `Row` | `2 x 5, (1,0), (0,1), (1,1)` | `sums 2, 2; 13 bins for 10 pixels; nullity 0, unique` |
| 452 | `c68e6515` | `Row` | `5 x 2, (1,0), (0,1), (1,1)` | `sums 2, 2; 13 bins for 10 pixels; nullity 0, unique` |
| 453 | `a74ebac8` | `Row` | `3 x 3, (1,0), (0,1), (1,1)` | `sums 2, 2; 11 bins for 9 pixels; nullity 1, not unique` |
| 454 | `b00e94d2` | `Row` | `4 x 4, (1,0), (1,1), (1,2)` | `sums 3, 3; 21 bins for 16 pixels; nullity 1, not unique` |
| 455 | `fc59ec24` | `Row` | `4 x 4, (1,0), (0,1), (1,1), (-1,1)` | `sums 3, 3; 22 bins for 16 pixels; nullity 1, not unique` |
| 456 | `f4314e1c` | `Row` | `3 x 3, (1,0), (0,1), (1,1), (-1,1)` | `sums 3, 3; 16 bins for 9 pixels; nullity 0, unique` |
| 457 | `17b5a0d3` | `Row` | `4 x 4, (1,0), (1,1), (1,2), (1,3)` | `sums 4, 6; 34 bins for 16 pixels; nullity 0, unique` |
| 458 | `6dcea4c9` | `Row` | `5 x 5, (1,0), (1,1), (1,2), (1,3), (1,4)` | `sums 5, 10; 65 bins for 25 pixels; nullity 0, unique` |
| 459 | `5f56ad3b` | `Row` | `5 x 5, (1,0), (1,1), (1,2), (1,3)` | `sums 4, 6; 44 bins for 25 pixels; nullity 0, unique` |
| 460 | `4898af62` | `Row` | `6 x 4, (1,0), (0,1), (1,1), (-1,1), (2,1)` | `sums 5, 4; 40 bins for 24 pixels; nullity 0, unique` |
| 461 | `c9565dab` | `Row` | `6 x 6, (3,2), (2,3)` | `sums 5, 5; 48 bins for 36 pixels; nullity 1, not unique` |
| 462 | `1bed7761` | `Row` | `5 x 3, (2,1), (1,2)` | `sums 3, 3; 20 bins for 15 pixels; nullity 0, unique` |
| 463 | `a5259be6` | `Row` | `3 x 5, (2,1), (1,2), (1,1)` | `sums 4, 4; 27 bins for 15 pixels; nullity 0, unique` |


#### P17.C02 Ghost polynomials (coefficients of g(x, y) = prod (1 - x**p_i*y**q_i), listed as the array g[k][l] for the monomials x**k*y**l after shifting the lowest exponents to 0; checked to have zero projection in every listed direction)  (leaves 464..471, 8 leaves)

| ord | key | kind | expression | ghost array and size |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 464 | `ee2b371f` | `Row` | `(1,0), (0,1)` | `[[1,-1],[-1,1]], 2 x 2 (k = 0..1 rows, l = 0..1 columns)` |
| 465 | `37b4b5ca` | `Row` | `(1,0), (1,1)` | `[[1,0],[-1,-1],[0,1]], 3 x 2 (k = 0..2 rows, l = 0..1 columns)` |
| 466 | `64c09c5c` | `Row` | `(1,0), (0,1), (1,1)` | `[[1,-1,0],[-1,0,1],[0,1,-1]], 3 x 3 (k = 0..2 rows, l = 0..2 columns)` |
| 467 | `2d8352b0` | `Row` | `(1,0), (0,1), (1,1), (-1,1)` | `[[0,-1,1,0],[1,0,0,-1],[-1,0,0,1],[0,1,-1,0]], 4 x 4 (k = 0..3 rows, l = 0..3 columns)` |
| 468 | `e5bad8ee` | `Row` | `(1,0), (1,1), (1,2)` | `[[1,0,0,0],[-1,-1,-1,0],[0,1,1,1],[0,0,0,-1]], 4 x 4 (k = 0..3 rows, l = 0..3 columns)` |
| 469 | `ccef67e1` | `Row` | `(1,0), (2,1)` | `[[1,0],[-1,0],[0,-1],[0,1]], 4 x 2 (k = 0..3 rows, l = 0..1 columns)` |
| 470 | `d36bcda4` | `Row` | `(1,0), (0,1), (1,1), (1,2)` | `[[1,-1,0,0,0],[-1,0,0,1,0],[0,1,0,0,-1],[0,0,0,-1,1]], 4 x 5 (k = 0..3 rows, l = 0..4 columns)` |
| 471 | `266111ab` | `Row` | `(2,1), (1,2)` | `[[1,0,0,0],[0,0,-1,0],[0,-1,0,0],[0,0,0,1]], 4 x 4 (k = 0..3 rows, l = 0..3 columns)` |


#### P17.C03 Mojette worked example (3 x 3 image f(k, l) = 3*l + k + 1, i.e. rows l = 0, 1, 2 hold 1 2 3 / 4 5 6 / 7 8 9, bins b = p*l - q*k)  (leaves 472..475, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 472 | `5ac80e68` | `Rule` | `Direction (1, 0)` | `bins b = 0..2 hold [6, 15, 24] (total 45)` |
| 473 | `e8233138` | `Rule` | `Direction (0, 1)` | `bins b = -2..0 hold [18, 15, 12] (total 45)` |
| 474 | `e6c51935` | `Rule` | `Direction (1, 1)` | `bins b = -2..2 hold [3, 8, 15, 12, 7] (total 45)` |
| 475 | `f6578522` | `Rule` | `These three projections satisfy sum abs(p) = 2 < 3 and sum abs(q) = 2 < 3 (nullity 1)` | `the 3 x 3 image is not determined, the added ghost being the pattern of (1 - x)*(1 - y)*(1 - x*y) shifted into the image (the integer array [[1,-1,0],[-1,0,1],[0,1,-1]] has zero projections in (1,0), (0,1), (1,1), and adding it to the example image leaves all three projections unchanged)` |


#### P17.C04 Counts of binary matrices (exact enumeration or row-by-row dynamic programming)  (leaves 476..486, 11 leaves)

| ord | key | kind | expression | values |
|---:|:---|:---|:---|:---|
| | | | **Uniqueness counts** | |
| 476 | `2334c714` | `Row` | `number of n x n binary matrices uniquely determined by their row and column sums, n = 1, 2, 3, 4` | `2, 14, 230, 6902 (out of 2, 16, 512, 65536)` |
| 477 | `97e26b10` | `Row` | `number of n x n binary matrices with all row and column sums equal to 2, n = 2..6` | `1, 6, 90, 2040, 67950 (equals the number with all sums n - 2)` |
| 478 | `ed2896b8` | `Row` | `number with all row and column sums equal to 1 (permutation matrices), n = 2..6` | `2, 6, 24, 120, 720 (n!)` |
| 479 | `12ce18ea` | `Row` | `number with all row and column sums equal to 3, n = 3..6` | `1, 24, 2040, 297200` |
| | | | **Switching classes** | |
| 480 | `269f26c9` | `Row` | `number of binary matrices with row sums (2,1,1) and column sums (2,1,1)` | `5` |
| 481 | `a24930ad` | `Row` | `number of binary matrices with row sums (2,2,1) and column sums (2,2,1)` | `5` |
| 482 | `37e2f779` | `Row` | `number of binary matrices with row sums (2,2,2) and column sums (2,2,2)` | `6` |
| 483 | `1feed325` | `Row` | `number of binary matrices with row sums (3,2,1) and column sums (3,2,1)` | `1` |
| 484 | `67e5ea35` | `Row` | `number of binary matrices with row sums (2,2,2,2) and column sums (2,2,2,2)` | `90` |
| 485 | `1364987d` | `Row` | `number of binary matrices with row sums (3,3,2,2) and column sums (3,3,2,2)` | `34` |
| | | | **Rules** | |
| 486 | `aec54dc8` | `Rule` | `Margin pair examples` | `the pair (3,2,1)/(3,2,1) is a staircase (Ferrers) pattern and has exactly one matrix, while (2,2,2)/(2,2,2) has 6 (complements of permutation matrices) and (2,2,2,2)/(2,2,2,2) has 90` |


### Part P18 — ABEL AND RADON PAIRS, PHANTOMS AND KERNEL TABLES  (leaves 487..501)


#### P18.C01 Abel transform pairs F(y) = 2*integral(0..inf) f(sqrt(y**2 + u**2)) du (each pair checked by Simpson quadrature at several y; the transform of a radially symmetric function is its projection)  (leaves 487..493, 7 leaves)

| ord | key | kind | expression | Abel transform F(y) and conditions |
|---:|:---|:---|:---|:---|
| | | | **Compactly supported and Gaussian profiles** | |
| 487 | `5e4fef7a` | `Row` | `exp(-r**2)` | `sqrt(pi)*exp(-y**2)` |
| 488 | `6853ba99` | `Row` | `1 for r < 1 and 0 for r > 1` | `2*sqrt(1 - y**2) for abs(y) < 1, 0 otherwise` |
| 489 | `5b745845` | `Row` | `(1 - r**2)**nu for r < 1 (nu > -1)` | `B(1/2, nu + 1)*(1 - y**2)**(nu + 1/2) for abs(y) < 1; nu = 1 gives (4/3)*(1 - y**2)**(3/2), nu = 2 gives (16/15)*(1 - y**2)**(5/2), nu = 3 gives (32/35)*(1 - y**2)**(7/2)` |
| 490 | `d482229c` | `Row` | `(1 + r**2)**(-nu), nu > 1/2` | `sqrt(pi)*Gamma(nu - 1/2)/Gamma(nu)*(1 + y**2)**(1/2 - nu); nu = 1 gives pi/sqrt(1 + y**2), nu = 2 gives (pi/2)*(1 + y**2)**(-3/2)` |
| | | | **Pairs with singular or slowly decaying profiles** | |
| 491 | `6330538a` | `Row` | `1/sqrt(1 - r**2) for r < 1` | `pi for abs(y) < 1 (a constant), 0 for abs(y) > 1` |
| 492 | `b943fc07` | `Row` | `r**(-alpha), alpha > 1 (for y > 0)` | `sqrt(pi)*Gamma((alpha - 1)/2)/Gamma(alpha/2)*y**(1 - alpha); alpha = 2 gives pi/y, alpha = 3 gives 2/y**2` |
| 493 | `45595222` | `Row` | `exp(-r)` | `2*y*K_1(y) with K_1 the modified Bessel function of the second kind (y > 0)` |


#### P18.C02 Radon transform pairs of standard phantoms (centred; s the signed distance of the line from the origin, theta the angle of its normal; checked by numerical line integration at several (theta, s))  (leaves 494..501, 8 leaves)

| ord | key | kind | expression | Radon transform Rf(theta, s) |
|---:|:---|:---|:---|:---|
| | | | **Isotropic and elliptical phantoms** | |
| 494 | `873e3741` | `Row` | `exp(-(x**2 + y**2))` | `sqrt(pi)*exp(-s**2) for every theta` |
| 495 | `aef4e430` | `Row` | `exp(-(x**2/(2*a**2) + y**2/(2*b**2)))` | `sqrt(2*pi)*a*b/rho*exp(-s**2/(2*rho**2)) with rho**2 = a**2*cos(theta)**2 + b**2*sin(theta)**2` |
| 496 | `ddc56ab1` | `Row` | `indicator of the ellipse (x/a)**2 + (y/b)**2 <= 1` | `(2*a*b/rho**2)*sqrt(rho**2 - s**2) for abs(s) < rho and 0 otherwise, rho**2 = a**2*cos(theta)**2 + b**2*sin(theta)**2; a = b = R gives the disk 2*sqrt(R**2 - s**2)` |
| 497 | `dbeb1060` | `Row` | `indicator of the square abs(x) <= 1/2, abs(y) <= 1/2` | `theta = 0: 1 for abs(s) < 1/2; theta = pi/4: max(0, sqrt(2) - 2*abs(s)) (a triangle of height sqrt(2) and half-width sqrt(2)/2); general theta a symmetric trapezoid` |
| 498 | `9502de30` | `Row` | `Shepp-Logan (modified) phantom, ten ellipses` | `sum of the elliptical Radon transforms above, with centre (x0, y0) and rotation phi: replace s by s - (x0*cos(theta) + y0*sin(theta)) and theta by theta - phi (the standard rotated and translated ellipse rule)` |
| | | | **Rules** | |
| 499 | `561a3587` | `Rule` | `Ellipse rule` | `the Radon transform of the ellipse with centre (x0, y0), semi-axes a, b, rotation phi (density A) is A*(2*a*b/rho**2)*sqrt(rho**2 - s'**2) with s' = s - (x0*cos(theta) + y0*sin(theta)), rho**2 = a**2*cos(theta - phi)**2 + b**2*sin(theta - phi)**2 for abs(s') < rho and 0 otherwise (verified by line integration at two settings)` |
| 500 | `0256658c` | `Rule` | `Modified Shepp-Logan phantom (standard table, intensity A, semi-axes a, b, centre x0, y0, angle phi in degrees; field of view [-1, 1]**2)` | `(1, 0.69, 0.92, 0, 0, 0), (-0.8, 0.6624, 0.874, 0, -0.0184, 0), (-0.2, 0.11, 0.31, 0.22, 0, -18), (-0.2, 0.16, 0.41, -0.22, 0, 18), (0.1, 0.21, 0.25, 0, 0.35, 0), (0.1, 0.046, 0.046, 0, 0.1, 0), (0.1, 0.046, 0.046, 0, -0.1, 0), (0.1, 0.046, 0.023, -0.08, -0.605, 0), (0.1, 0.023, 0.023, 0, -0.606, 0), (0.1, 0.023, 0.046, 0.06, -0.605, 0) (textbook table, not machine-checked against a source)` |
| 501 | `e676423f` | `Rule` | `Total mass of the modified Shepp-Logan phantom` | `pi*sum A*a*b = 0.495265 (arithmetic from the table above); by the zeroth-moment condition every projection integrates to this value` |


### Part P19 — FBP KERNEL TABLES, FIR PEAK LAWS, PARKER VALUES AND HILBERT MATRIX CASES  (leaves 502..528)


#### P19.C01 Spectral values of the discrete ramp filters (tau = 1; every value is the closed-form response, and the kernels reproduce them by direct DTFT summation to 2e-5)  (leaves 502..509, 8 leaves)

| ord | key | kind | expression | H(f) for Ram-Lak, Shepp-Logan, cosine, Hamming, Hann |
|---:|:---|:---|:---|:---|
| | | | **Low and mid frequencies** | |
| 502 | `8e2e6ebd` | `Row` | `f = 0.05` | `0.05, 0.049795, 0.049384, 0.048874, 0.048776` |
| 503 | `08b341ed` | `Row` | `f = 0.1` | `0.1, 0.098363, 0.095106, 0.091215, 0.090451` |
| 504 | `05b33d34` | `Row` | `f = 0.2` | `0.2, 0.187098, 0.161803, 0.13643, 0.130902` |
| 505 | `fa290893` | `Row` | `f = 0.25` | `0.25, 0.225079, 0.176777, 0.135, 0.125` |
| 506 | `06b33ec7` | `Row` | `f = 0.3` | `0.3, 0.257518, 0.176336, 0.119356, 0.103647` |
| | | | **Near the Nyquist frequency** | |
| 507 | `03b33a0e` | `Row` | `f = 0.4` | `0.4, 0.302731, 0.123607, 0.067141, 0.038197` |
| 508 | `0e24aae1` | `Row` | `f = 0.45` | `0.45, 0.314391, 0.070396, 0.046131, 0.011012` |
| 509 | `04b33ba1` | `Row` | `f = 0.5` | `0.5, 0.318310, 0, 0.04, 0` |


#### P19.C02 Kernel tails (verified numerically at n = 1000 and 1001)  (leaves 510..513, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 510 | `47412d12` | `Rule` | `Tail law of the discrete ramp kernels` | `for a filter H(f) = abs(f)*W(f) that is smooth except for the kink of abs(f) at the origin and a possible kink at Nyquist, pi**2*n**2*h[n] tends to -1/2 + (H'(1/2)/2)*(-1)**n, where H'(1/2) is the slope of the response at f = 1/2 (the kink at f = 0 gives -1/2, the Nyquist kink the alternating term)` |
| 511 | `3c592049` | `Rule` | `Tail law, evaluated: Ram-Lak (H'(1/2) = 1) gives -1 on odd n and 0 on even n; Shepp-Logan and Hann (H'(1/2) = 0) give -1/2 on all n, i.e. h[n]` | `-1/(2*pi**2*n**2); Hamming (H'(1/2) = 0.08) gives -0.54 on odd n and -0.46 on even n; cosine (H'(1/2) = -pi/2) gives -1/2 - (pi/4)*(-1)**n, i.e. -1.2854 on even n and 0.2854 on odd n` |
| 512 | `9b5178d4` | `Rule` | `Ram-Lak odd taps (tau = 1)` | `h[1], h[3], h[5], h[7], h[9], h[11] = -0.101321, -0.011258, -0.004053, -0.002068, -0.001251, -0.000837 (all equal to -1/(pi**2*n**2))` |
| 513 | `69b2283a` | `Rule` | `Shepp-Logan taps (tau = 1)` | `h[0..7] = 0.202642, -0.067547, -0.013509, -0.005790, -0.003217, -0.002047, -0.001417, -0.001039` |


#### P19.C03 Rectangular type III Hilbert design, derivative law and peak values (verified numerically)  (leaves 514..517, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 514 | `1650325e` | `Rule` | `Derivative of the rectangular type III amplitude` | `with K the largest odd integer not exceeding M/2, A'(w) = (2/pi)*sin((K + 1)*w)/sin(w) (the sum of cosines over odd k is a Dirichlet-type kernel; checked by central differences for M = 6, 10, 30, 100)` |
| 515 | `db3eeb89` | `Rule` | `Extrema of the rectangular design` | `A has its extrema at w_j = j*pi/(K + 1), j = 1..K, with the largest overshoot at the first one w_1 = pi/(K + 1): A(w_1) = 1.200422 (M = 6, K = 3), 1.188357 (M = 10, K = 5), 1.180284 (M = 30, K = 15), 1.179113 (M = 100, K = 49), converging to (2/pi)*Si(pi) = 1.178980` |
| 516 | `d21d578c` | `Rule` | `Band-centre law of the rectangular design` | `A(pi/2) = (4/pi)*sum_(j=0..J-1) (-1)**j/(2*j + 1) with J = (K + 1)/2 terms, the Leibniz partial sum: J = 1, 2, 3, 4, 5 gives 1.273240, 0.848826, 1.103474, 0.921583, 1.063054, with error alternating in sign and of size about 1/(pi*J) (so the rectangular design converges to 1 only like 1/M at the band centre)` |
| 517 | `d0a16a8f` | `Rule` | `Window design numbers` | `Kaiser's formulas beta = 0.1102*(A - 8.7) for A > 50 dB, beta = 0.5842*(A - 21)**0.4 + 0.07886*(A - 21) for 21 <= A <= 50 and beta = 0 below 21 dB give beta = 2.1166, 3.3953, 5.6533, 7.8573 for A = 30, 40, 60, 80 dB (textbook formulas for lowpass filters; for Hilbert transformers the measured ripples above show that the effective transition is the band edge w1, not a free parameter)` |


#### P19.C04 Parker weights (gamma_m = 0.3 rad, values computed from the definition)  (leaves 518..519, 2 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 518 | `aaee42b0` | `Rule` | `Parker weight values` | `w(0, 0) = 0, w(gamma_m, 0) = 1/2, w(2*gamma_m, 0) = 1 (the end of the first ramp, where sin**2(pi/2) = 1), w(pi + gamma_m, 0) = 1/2 and w(pi + 2*gamma_m, gamma) = 0; the weight is continuous across the three branches` |
| 519 | `283c53c6` | `Rule` | `Continuity of Parker weights` | `at beta = 2*gamma_m - 2*gamma the first branch equals sin**2(pi/2) = 1 and at beta = pi - 2*gamma the second branch equals sin**2(pi/2) = 1 as well, so the three branches join without jumps; conjugate rays (beta, gamma) and (beta + pi + 2*gamma, -gamma) are weighted by w and 1 - w` |


#### P19.C05 Fan-beam coordinates (checked by elementary geometry)  (leaves 520..522, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 520 | `bc710cf6` | `Rule` | `Detector coordinates` | `a ray with fan angle gamma hits a flat detector through the origin at s = D*tan(gamma) and a curved (equiangular) detector at arc position D*gamma; the parallel-beam coordinates of the same ray are t = D*sin(gamma) and theta = beta + gamma` |
| 521 | `73ff7bb4` | `Rule` | `Conversion between the fan variables` | `tan(gamma) = s/D, sin(gamma) = s/sqrt(D**2 + s**2), and the source-to-detector length of the ray is sqrt(D**2 + s**2), which gives the pre-weight D/sqrt(D**2 + s**2) = cos(gamma) of the flat-detector formula` |
| 522 | `e0cde75f` | `Rule` | `Fan-beam angular range bookkeeping` | `with fan half-angle gamma_m = asin(R/D) for a field of view of radius R, the short-scan range is pi + 2*gamma_m radians and the redundancy of a 2*pi scan is a factor 2 in every ray pair (beta, gamma), (beta + pi + 2*gamma, -gamma)` |


#### P19.C06 Hilbert matrix cases  (leaves 523..528, 6 leaves)

| ord | key | kind | expression | condition number and exact data |
|---:|:---|:---|:---|:---|
| | | | **Small sizes** | |
| 523 | `9f75b07e` | `Row` | `H_2` | `cond_2 = 19.2815; H_2**-1 = [[4, -6], [-6, 12]]; det = 1/12` |
| 524 | `a075b211` | `Row` | `H_3` | `cond_2 = 524.057; H_3**-1 = [[9, -36, 30], [-36, 192, -180], [30, -180, 180]]; det = 1/2160` |
| 525 | `a175b3a4` | `Row` | `H_4` | `cond_2 = 15513.7; det = 1/6048000` |
| 526 | `a275b537` | `Row` | `H_5` | `cond_2 = 476607; det = 1/266716800000` |
| 527 | `a375b6ca` | `Row` | `H_6` | `cond_2 = 1.4951e7; det = 1/186313420339200000` |
| 528 | `a475b85d` | `Row` | `H_7` | `cond_2 = 4.7537e8` |


### Part P20 — FURTHER IDENTITIES: HILBERT, RADON, KACZMARZ AND HIGHER-DIMENSIONAL FINITE RADON  (leaves 529..566)


#### P20.C01 Further discrete Hilbert identities  (leaves 529..534, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 529 | `208c8cc2` | `Rule` | `Decimation` | `if x on Z_N (N = 64) has spectrum only on bins abs(k) < N/4 (bandlimited below pi/2), the Hilbert transform commutes with downsampling by 2: H{x[2n]} = (H x)[2n] (verified to 6e-15); the commutation fails if the spectrum reaches beyond pi/2 because the downsampled spectrum then aliases across the sign change of -i*sgn` |
| 530 | `3b70c5d2` | `Rule` | `Analytic signal of the unit impulse on Z_N (even N)` | `x_a = delta + i*h_N, i.e. real part delta[n] and imaginary part the circulant kernel (weights [1, 2, 1, 0] for N = 4, [1, 2, 2, 1, 0, 0] for N = 6, [1, 2, 2, 2, 1, 0, 0, 0] for N = 8); the real part is exactly the impulse, the imaginary part [0, 0.603553, 0, 0.103553, 0, -0.103553, 0, -0.603553] for N = 8` |
| 531 | `adc22d10` | `Rule` | `Ramp as Hilbert composed with derivative on Z_N` | `the DFT ramp multiplier abs(k) (k = -N/2..N/2 - 1) equals (-i*sgn(k))*(i*k) except at the Nyquist bin, where the spectral derivative is conventionally 0; hence the kernel of H composed with the spectral derivative (Nyquist zero) is h_N[n] - (-1)**n/(2*N) with h_N the periodised Ram-Lak kernel (verified to 2e-16 for N = 8, 16)` |
| 532 | `44aea0a8` | `Rule` | `Trace and rank of the Z_N Hilbert operator` | `trace H = 0 (zero diagonal), H is singular, and H**T = -H; its operator 2-norm is 1 for N >= 3` |
| 533 | `fbfbb7bc` | `Rule` | `Conjugate Dirichlet kernel` | `sum_(k=1..n) sin(k*w) = (cos(w/2) - cos((n + 1/2)*w))/(2*sin(w/2)) (verified for n = 3, 7 at three frequencies), the conjugate partial sum of the delta function on the circle` |
| 534 | `74583e88` | `Rule` | `Conjugate Fejer kernel` | `(1/(n + 1))*sum_(k=1..n) (n + 1 - k)*sin(k*w) = (1/2)*cot(w/2) - sin((n + 1)*w)/(4*(n + 1)*sin(w/2)**2) (verified), which converges to (1/2)*cot(w/2), the kernel of the conjugate function, uniformly away from w = 0` |


#### P20.C02 Ideal FIR taps (exact values; type III has odd length M + 1 and type IV even length M + 1 with half-integer offsets)  (leaves 535..542, 8 leaves)

| ord | key | kind | expression | ideal taps h[0..M] |
|---:|:---|:---|:---|:---|
| | | | **Type III (h[n] = 2/(pi*(n - M/2)) at odd offsets)** | |
| 535 | `09d82777` | `Row` | `M = 2` | `[-0.636620, 0, 0.636620]` |
| 536 | `05d8212b` | `Row` | `M = 6` | `[-0.212207, 0, -0.636620, 0, 0.636620, 0, 0.212207]` |
| 537 | `4c48e64e` | `Row` | `M = 10` | `[-0.127324, 0, -0.212207, 0, -0.636620, 0, 0.636620, 0, 0.212207, 0, 0.127324]` |
| 538 | `5048ec9a` | `Row` | `M = 14` | `[-0.090946, 0, -0.127324, 0, -0.212207, 0, -0.636620, 0, 0.636620, 0, 0.212207, 0, 0.127324, 0, 0.090946]` |
| | | | **Type IV (h[n] = 1/(pi*(n - M/2)))** | |
| 539 | `0ad8290a` | `Row` | `M = 1` | `[-0.636620, 0.636620]` |
| 540 | `08d825e4` | `Row` | `M = 3` | `[-0.212207, -0.636620, 0.636620, 0.212207]` |
| 541 | `06d822be` | `Row` | `M = 5` | `[-0.127324, -0.212207, -0.636620, 0.636620, 0.212207, 0.127324]` |
| 542 | `04d81f98` | `Row` | `M = 7` | `[-0.090946, -0.127324, -0.212207, -0.636620, 0.636620, 0.212207, 0.127324, 0.090946]` |


#### P20.C03 Interpolation in back-projection and view counts  (leaves 543..548, 6 leaves)

| ord | key | kind | expression | spectral gain of the interpolators (nearest neighbour, linear, Keys cubic with a = -1/2) |
|---:|:---|:---|:---|:---|
| | | | **Back-projection interpolation droop** | |
| 543 | `08b341ed` | `Row` | `f = 0.1` | `0.9836, 0.9675, 0.9981` |
| 544 | `fa290893` | `Row` | `f = 0.25` | `0.9003, 0.8106, 0.9390` |
| 545 | `03b33a0e` | `Row` | `f = 0.4` | `0.7568, 0.5728, 0.7163` |
| 546 | `04b33ba1` | `Row` | `f = 0.5` | `0.6366, 0.4053, 0.4928` |
| | | | **Rules** | |
| 547 | `212b5132` | `Rule` | `Views for given detector sampling` | `the rule N_theta ~ (pi/2)*M gives 202, 403, 805 and 1609 views for M = 128, 256, 512 and 1024 detector samples (rounded up), against a typical clinical acquisition of 1000 to 2000 views` |
| 548 | `910c47f7` | `Rule` | `Window of the Mojette projection of an N x N image` | `abs(p) and abs(q) combine to (abs(p) + abs(q))*(N - 1) + 1 consecutive bins (verified for N = 3, 5, 8 and the directions (1,0), (1,1), (1,2), (2,1), (-1,1)); a sparse direction costs few bins and a steep one many` |


#### P20.C04 Continuous Radon identities used in discretisations (each checked on Gaussian test cases)  (leaves 549..555, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 549 | `1c7f109f` | `Rule` | `Plancherel formula for the Radon transform` | `integral of abs(f)**2 over the plane = (1/(4*pi**2))*integral over theta in [0, pi) and sigma in R of abs(sigma)*abs(F_1(Rf)(theta, sigma))**2 d sigma d theta, with F_1 the Fourier transform in s (checked for f = exp(-r**2): both sides equal pi/2)` |
| 550 | `0dd83b3a` | `Rule` | `Radon transform of the Laplacian` | `R(Delta f)(theta, s) = d**2/ds**2 Rf(theta, s) (checked for f = exp(-r**2): both sides sqrt(pi)*exp(-s**2)*(4*s**2 - 2))` |
| 551 | `3e951111` | `Rule` | `Radon transform of a convolution` | `R(f * g)(theta, .) = Rf(theta, .) convolved in s with Rg(theta, .) (checked for two Gaussians exp(-r**2): the 1D convolution of sqrt(pi)*exp(-s**2) with itself equals R of (pi/2)*exp(-r**2/2))` |
| 552 | `572db82a` | `Rule` | `Translation and scaling` | `R(f(. - x0))(theta, s) = Rf(theta, s - x0.n(theta)), R(f(R_phi .))(theta, s) = Rf(theta + phi, s) for a rotation R_phi, and R(f(a .))(theta, s) = (1/a)*Rf(theta, a*s) for a > 0` |
| 553 | `0a0d9b22` | `Rule` | `Normal operator` | `with the dual transform over theta in [0, pi), R^# R f = f * (1/abs(x)) (the convolution with 1/abs(x) over the plane; 2/abs(x) for the full circle), checked at the origin for the Gaussian: both sides equal pi*sqrt(pi)` |
| 554 | `e1fafbf4` | `Rule` | `Inversion check at the origin` | `for the Gaussian phantom Rf = sqrt(pi)*exp(-s**2) one finds H d/ds Rf at s = 0 equal to 2, and f(0) = (1/(2*pi))*integral(0..pi) 2 dtheta = 1, matching f(0) = exp(0) = 1` |
| 555 | `ed73f0c7` | `Rule` | `Ramp inversion in terms of Fourier` | `f(x) = (1/(4*pi**2))*integral over theta in [0, pi) of integral over sigma of abs(sigma)*F_1(Rf)(theta, sigma)*e**(i*sigma*x.n(theta)) d sigma d theta (Fourier slice plus polar coordinates), the continuous statement behind the discrete FBP` |


#### P20.C05 Kaczmarz, Cimmino and classical iterations (algebraic identities, verified numerically)  (leaves 556..560, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 556 | `142bafd2` | `Rule` | `Kaczmarz as Gauss-Seidel` | `cyclic Kaczmarz started from x = 0 with x = A^T*y equals Gauss-Seidel applied to A*A^T*y = b (the update of y_i is the Kaczmarz step with the same row), verified to 2e-16 over four sweeps of a 5 x 8 system` |
| 557 | `b3d8795f` | `Rule` | `Cimmino as Jacobi` | `the simultaneous sum x <- x + sum_i a_i*(b_i - <a_i, x>)/norm(a_i)**2 is Jacobi iteration on A*A^T*y = b with x = A^T*y (relaxed and scaled by 1/m for convergence), and Landweber is Richardson iteration on A**T*A` |
| 558 | `b1c18a3a` | `Rule` | `Two-plane contraction` | `alternating projections between two hyperplanes with angle theta contract the error by cos(theta) at every single projection (measured ratios 0.87758 for theta = 0.5, equal to cos(0.5)), so nearly parallel rows (small angles between adjacent views) make cyclic Kaczmarz slow` |
| 559 | `e2e395a7` | `Rule` | `Orthogonal rows` | `if the rows of A are mutually orthogonal one Kaczmarz sweep gives the exact solution; within one direction of the FRT the lines are disjoint, so R_d R_d^T = p*I and the projection onto a whole direction block is one exact step, and the blocks of different directions share only the constant vector, which makes the sweep over the p + 1 directions exact` |
| 560 | `fcdaca2e` | `Rule` | `Multiplicative ART (MART) and EM` | `MART updates x_j <- x_j*(b_i/<a_i, x>)**(lambda*a_ij) and converges, for consistent positive systems, to the maximum-entropy solution (Lent); the MLEM iteration x <- x/(A^T 1)*A^T(b/(A x)) increases the Poisson likelihood monotonically, and OSEM applies it on subsets (textbook statements)` |


#### P20.C06 Finite Radon transform in higher dimension (hyperplane sums on Z_p**d)  (leaves 561..566, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 561 | `e2dacaf8` | `Rule` | `Hyperplanes of Z_p**d` | `there are (p**d - 1)/(p - 1) directions (points of the projective space PG(d - 1, p)) with p parallel hyperplanes each, p*(p**d - 1)/(p - 1) hyperplanes of p**(d-1) points, e.g. 13 directions and 39 planes for p = 3, d = 3 and 40 directions and 120 hyperplanes for p = 3, d = 4 (enumerated)` |
| 562 | `5f52bd2d` | `Rule` | `Incidence numbers` | `every point lies on N_pt = (p**d - 1)/(p - 1) hyperplanes and every two distinct points on N_pair = (p**(d-1) - 1)/(p - 1) common hyperplanes (verified for (p, d) = (3, 3), (2, 3), (5, 3), (3, 4))` |
| 563 | `18e029fa` | `Rule` | `Normal operator in d dimensions` | `R**T R = p**(d-1)*I + N_pair*J, so the inversion is f = p**(-(d-1))*(B R f - N_pair*S) with S the sum of f (verified exactly for the four cases above); for d = 2 it reduces to f = (B R f - S)/p` |
| 564 | `e66a8e36` | `Rule` | `Singular values in d dimensions` | `R has singular value p**((d-1)/2) with multiplicity p**d - 1 and singular value sqrt(p**(d-1) + p**d*N_pair) on the constant vector (117 under the root for p = 3, d = 3, 28 for p = 2, d = 3, 775 for p = 5, d = 3, 1080 for p = 3, d = 4); condition number sqrt(1 + p*(p**(d-1) - 1)/(p - 1)) = 3.6056, 2.6458, 5.5678, 6.3246 for these four cases` |
| 565 | `868c180d` | `Rule` | `Slice theorem in d dimensions` | `the DFT of the p-point projection of f onto a normal direction a equals the d-dimensional DFT of f restricted to the line through the origin spanned by a (Fourier slice in Z_p**d); the number of projections needed to cover all frequencies is (p**d - 1)/(p - 1)` |
| 566 | `27818773` | `Rule` | `Explicit smallest case (p = 2, d = 2)` | `the plane Z_2**2 has 3 directions and 6 lines of 2 points (the affine plane AG(2, 2), the Fano plane minus a line); f is recovered from the six line sums as f(x, y) = (sum of the 3 lines through (x, y) - S)/2 (verified in exact arithmetic with the general p = 2 test)` |


### Part P21 — PROJECTOR VIEW, FRACTIONAL HILBERT TRANSFORMS AND COUNTING FORMULAS  (leaves 567..574)


#### P21.C01 Projector and phase-shift structure on Z_N  (leaves 567..571, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 567 | `3cf8d54d` | `Rule` | `Spectral projectors of the DFT Hilbert transform (even N)` | `H = -i*(P_+ - P_-) with P_+ and P_- the orthogonal projectors onto the bins 0 < k < N/2 and N/2 < k < N (ranks N/2 - 1 each), and I = P_0 + P_(N/2) + P_+ + P_-; the analytic signal is x_a = x + i*H x = P_0 x + P_(N/2) x + 2*P_+ x (the weights 1, 2, ..., 2, 1, 0, ..., 0 above)` |
| 568 | `f2d212da` | `Rule` | `Odd-N analytic signal` | `for N = 5 the weights are [1, 2, 2, 0, 0] and the imaginary part of the analytic impulse is h_5 = [0, 0.615537, -0.145309, 0.145309, -0.615537]; no Nyquist projector exists, so I = P_0 + P_+ + P_- with rank P_+ = rank P_- = (N - 1)/2` |
| 569 | `b8a7958c` | `Rule` | `Fractional Hilbert transform` | `H_alpha x = cos(alpha)*x + sin(alpha)*H x has the multiplier cos(alpha) - i*sin(alpha)*sgn(k) = e**(-i*alpha*sgn(k)) on bins other than DC and Nyquist, a unit-modulus phase shifter by -alpha on positive and +alpha on negative frequencies; alpha = pi/2 gives H and alpha = 0 the identity` |
| 570 | `9f72996c` | `Rule` | `Group property of the fractional transform` | `H_alpha H_beta = H_(alpha + beta) on the subspace without the DC and Nyquist lines (the multipliers multiply), with H_pi = -I on that subspace and H_(-alpha) the inverse of H_alpha there; on DC and Nyquist the multiplier is cos(alpha)` |
| 571 | `7769cf18` | `Rule` | `Phase rotation of tones` | `cos(alpha)*x + sin(alpha)*H x sends cos(2*pi*k*n/N) to cos(2*pi*k*n/N - alpha) for 0 < k < N/2 (verified to 3e-15 for N = 32, k = 5, alpha = 0.7), the discrete form of the phase-shifted analytic signal Re(e**(-i*alpha)*x_a)` |


#### P21.C02 Counting binary matrices with prescribed margins  (leaves 572..574, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 572 | `faf8b539` | `Rule` | `Generating function` | `the number of 0-1 matrices with row sums r and column sums c is the coefficient of prod_i x_i**(r_i)*prod_j y_j**(c_j) in prod_(i,j) (1 + x_i*y_j) (checked: (2,1,1)/(2,1,1) gives 5, (2,2,2)/(2,2,2) gives 6, (3,2,1)/(3,2,1) gives 1)` |
| 573 | `c96e87e8` | `Rule` | `Gale-Ryser example` | `for r = (3,2,2,1) the conjugate partition is r* = (4,3,1); the column sums (3,3,2) and (4,2,2) satisfy the majorisation (partial sums 3,6,8 and 4,6,8 against 4,7,8) and are realisable, (4,3,1) is the extreme case with a unique matrix (a Ferrers diagram), and (4,4,0) is not realisable (partial sum 8 exceeds 7)` |
| 574 | `41133888` | `Rule` | `Row and column symmetry` | `the count of matrices with margins (r, c) is invariant under permuting the entries of r, of c, and under transposition, and complementing every entry maps margins (r, c) on an m x n array to (n - r, m - c)` |


### Part P22 — MOJETTE DESIGN: MINIMAL PROJECTION SETS, BIN SPACING AND FRT COSTS  (leaves 575..585)


#### P22.C01 Minimal Mojette sets and redundancy (all unique cases verified by exact rank)  (leaves 575..580, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 575 | `6e548c10` | `Rule` | `Two projections can suffice` | `an N x N image is uniquely determined by two Mojette projections whenever abs(p_1) + abs(p_2) >= N (Katz), for example (2,1) and (3,1) for N = 5 (30 bins, redundancy 1.20), (3,1) and (3,2) for N = 6 (45 bins, 1.25), (3,1) and (4,1) for N = 7 (56 bins, 1.143), (4,1) and (4,3) for N = 8 (80 bins, 1.25) and (1,1) and (3,1) for N = 4 (20 bins, 1.25)` |
| 576 | `87a3e852` | `Rule` | `Projections with equal abs(p) = a` | `a set of I directions with abs(p_i) = a satisfies Katz as soon as I*a >= N, i.e. I = ceil(N/a) projections; for N = 6 the pair (2,1), (2,3) leaves nullity 4 while the triple (2,1), (2,3), (2,5) is unique with 72 bins (redundancy 2), and for N = 5 the pair (2,1), (2,3) leaves nullity 1` |
| 577 | `63eafeb2` | `Rule` | `Steepness versus redundancy` | `steep directions (large abs(p) + q) need few projections but more bins each, since the window has (abs(p) + abs(q))*(N - 1) + 1 bins; the total redundancy sum of bins / N**2 of a minimal set is between about 1.1 and 2 in the verified examples, against the factor (p + 1)/p of the FRT` |
| 578 | `8afbf423` | `Rule` | `Bin spacing` | `adjacent Mojette bins of direction (p, q) are digital lines at Euclidean distance 1/sqrt(p**2 + q**2), so the effective detector spacing is not uniform across angles (finer for steeper directions) and the projection amplitudes scale with the number of pixels per bin` |
| 579 | `5804cc6d` | `Rule` | `Number of Mojette directions` | `the primitive directions (p, q) with abs(p) <= n and 0 <= q <= n (q = 0 only for (1, 0)) number 4, 8, 16, 24, 40, 48, 72, 88 for n = 1..8, about 12*n**2/pi**2 (the density 6/pi**2 of coprime pairs in the half-square [-n, n] x [0, n]); the angles are Farey-like and unevenly spaced` |
| 580 | `2cd1e818` | `Rule` | `Dynamic range of bins` | `a bin of direction (p, q) of a P x Q image holds at most min(ceil(P/abs(p)), ceil(Q/abs(q))) pixels (steps of (p, q) along the digital line; a zero entry is dropped from the minimum; verified for 48 size and direction combinations), so integer images with values below V give bin values below V times that bound and the Mojette representation fits a known word length` |


#### P22.C02 Finite Radon costs for concrete primes (direct additions p**3 - p against the Fourier route p**2*log2(p), without constants)  (leaves 581..585, 5 leaves)

| ord | key | kind | expression | direct additions p**3 - p and Fourier-route scale p**2*log2(p) |
|---:|:---|:---|:---|:---|
| | | | **Typical image sizes** | |
| 581 | `95c86503` | `Row` | `p = 61` | `226920 additions (61 directions plus one, 3782 lines); p**2*log2(p) = 22068` |
| 582 | `78c814e6` | `Row` | `p = 127` | `2048256 additions (16256 lines); p**2*log2(p) = 112720` |
| 583 | `4007fede` | `Row` | `p = 251` | `15813000 additions (63252 lines); p**2*log2(p) = 502215` |
| 584 | `4b782db6` | `Row` | `p = 509` | `131871720 additions (259590 lines); p**2*log2(p) = 2329532` |
| | | | **Rules** | |
| 585 | `7e68f337` | `Rule` | `Line counts of Z_N**2 for composite sizes` | `with N*psi(N) lines in total, N = 4 has 24 lines, N = 6 has 72, N = 8 has 96, N = 9 has 108, N = 10 has 180 and N = 12 has 288 (psi(N) = 6, 12, 12, 12, 18, 24 directions, N parallel lines each)` |


### Part P23 — HALF-SAMPLE ALLPASS, CUTOFF RAMPS AND FILTER-FACTOR TABLES  (leaves 586..592)


#### P23.C01 First-order half-sample allpass (a = 1/3, A(z) = (a + z**-1)/(1 + a*z**-1), unit modulus; phase error against the ideal -w/2 measured in radians)  (leaves 586..587, 2 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 586 | `2d56eb2e` | `Rule` | `Phase accuracy of the first-order half-sample allpass` | `error -0.000975 at w = 0.1*pi, -0.01574 at 0.25*pi, -0.1419 at 0.5*pi and -0.5798 at 0.75*pi; the error grows like w**3 (maximally flat delay of 1/2 at DC), so one section serves only for a narrow low band and higher-order Thiran allpasses are needed for wavelet Hilbert pairs` |
| 587 | `6ff9976a` | `Rule` | `Group delay of the first-order allpass` | `tau(0) = (1 - a)/(1 + a) = 1/2 exactly for a = 1/3, and the delay decreases with frequency (the phase at 0.5*pi is -0.9273 against -0.7854 for exactly half a sample)` |


#### P23.C02 Ramp filters with a cutoff below Nyquist  (leaves 588..589, 2 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 588 | `d5c1a18d` | `Rule` | `Ram-Lak with cutoff f_c` | `H(f) = abs(f) for abs(f) <= f_c (and 0 above) has the kernel h(x) = f_c*sin(2*pi*f_c*x)/(pi*x) + (cos(2*pi*f_c*x) - 1)/(2*pi**2*x**2) with h(0) = f_c**2 (verified by quadrature for f_c = 0.5, 0.3, 0.25); the integer samples for f_c = 0.3 are 0.09, 0.024504, -0.050976, -0.019785 and for f_c = 0.25 are 0.0625, 0.028917, -0.02533, -0.032155 (x = 0..3)` |
| 589 | `2e56c54d` | `Rule` | `Cutoff and aliasing` | `a cutoff f_c < 1/2 gives oversampled projections a smoother kernel (its taps no longer vanish at even n) at the cost of resolution 1/(2*f_c) samples; for f_c = 1/2 it reduces to the Ram-Lak kernel above` |


#### P23.C03 Filter-factor tables for regularisation (x = omega*sigma**2 for Landweber and r = sigma**2/lambda for Tikhonov, arithmetic values)  (leaves 590..592, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 590 | `b1d38ef9` | `Rule` | `Tikhonov filter values` | `sigma**2/(sigma**2 + lambda) equals 0.0099, 0.0909, 0.5, 0.9091, 0.9901 at sigma**2/lambda = 0.01, 0.1, 1, 10, 100, so the singular values below sqrt(lambda) are suppressed and those above are retained` |
| 591 | `45c23a03` | `Rule` | `Landweber half-filter index` | `the filter 1 - (1 - x)**k equals 1/2 after k = ln 2/(-ln(1 - x)) iterations, i.e. 68.97 (x = 0.01), 6.579 (x = 0.1) and 692.8 (x = 0.001); equating this with the Tikhonov half-point gives the effective parameter lambda_eff = ln 2/(omega*k) = 0.693/(omega*k) for k Landweber steps` |
| 592 | `879d5e0d` | `Rule` | `Primal-dual step for total variation` | `with norm(D)**2 = 8 and K = D alone the step sizes tau = sigma = 1/sqrt(8) = 0.353553 satisfy tau*sigma*norm(K)**2 = 1 exactly (the Chambolle-Pock stability limit)` |


### Part P24 — FALLBACK AND APPROXIMATION METHODS: DISCRETE HILBERT AND RADON TRANSFORMS  (leaves 593..691)


#### P24.C01 Diagnosis and method selection  (leaves 593..602, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 593 | `9729420b` | `Rule` | `Exact route first (Radon side)` | `prime size p with all p + 1 directions means the closed inversion f = (B R - S)/p (p**3 additions, or O(p**2*log p) through the Fourier slices); a Mojette set that passes the Katz test (sum abs(p_i) >= P or sum abs(q_i) >= Q) means exact corner-removal inversion in integers; only when both tests fail does an approximate or regularised method become necessary` |
| 594 | `43ed58bf` | `Rule` | `Exact route first (Hilbert side)` | `an exactly periodic record with whole-bin components needs the DFT transform with the Nyquist and DC bins set to zero (exact); a bandlimited sampled signal needs the full ideal kernel, which an FFT of the zero-padded record realises up to the wrap-around error; only truncated, non-periodic or streaming data need an FIR or IIR approximation` |
| 595 | `50f87a56` | `Rule` | `Decision table for tomography` | `dense full-angle low-noise data (views >= (pi/2)*samples) use FBP/FDK; N >= several hundred per side use a hierarchical or Fourier-gridding algorithm for O(N**2*log N); few views, limited angle, high noise or truncation use regularised iterative reconstruction; piecewise-constant objects use TV or DART; quantitative low-dose use statistical models (outside the catalog)` |
| 596 | `2857dfc4` | `Rule` | `Decision table for the analytic signal` | `narrowband signal with slowly varying envelope (Bedrosian condition: spectrum of the envelope below the carrier and above pi minus the carrier) use the Hilbert envelope; wideband or multi-component signal use empirical mode decomposition or synchrosqueezing before taking envelopes; strongly non-stationary short records use Teager-Kaiser energy operators` |
| 597 | `a2e5d830` | `Rule` | `Type choice for FIR Hilbert transformers` | `integer delay and half-zero taps (type III, M = 4m + 2) when the band stays below pi - w1; band reaching pi (e.g. a Nyquist-limited video or audio signal) needs type IV with a half-sample delay branch or an IIR allpass pair` |
| 598 | `0ba5e034` | `Rule` | `Adjoint mismatch warning` | `a back-projector that is not the exact transpose of the forward projector (common in fast distance-driven or GPU implementations) makes the Landweber-type iteration x + omega*B*(b - A*x) converge only if every eigenvalue lambda of B*A has positive real part and 0 < omega < 2*Re(lambda)/abs(lambda)**2 (derived from abs(1 - omega*lambda) < 1; checked at the boundary values), and it destroys the least-squares property of CGLS` |
| 599 | `4a0211dc` | `Rule` | `Conditioning probe` | `estimate the condition number and the singular spectrum of A by a few Golub-Kahan (Lanczos bidiagonalisation) steps with matrix-free products; a flat spectrum (FRT: sqrt(p + 1)) means plain solvers, a decaying spectrum means early stopping or regularisation` |
| 600 | `5efe8396` | `Rule` | `Noise level versus method` | `for known noise level delta use the discrepancy principle (tau*delta), for unknown noise generalised cross-validation or the L-curve; for Poisson data use a statistical weight (outside the catalog)` |
| 601 | `d3a18948` | `Rule` | `Failure map for FBP` | `too few views gives streaks, truncated detector gives cupping and bright rims, limited angle gives elongation along the missing direction, beam hardening and metal give inconsistent sinograms violating the Helgason-Ludwig moments; each case moves the method choice to iterative or consistency-based correction` |
| 602 | `5f7529f1` | `Rule` | `Failure map for the DFT Hilbert transform` | `non-integer bin tones give an end error growing like log N and a record-length-independent rms error (measured 0.24 for bins 3.5); remedy by windowing and discarding ends, or by AR extension of the record before the transform` |


#### P24.C02 Fast approximate Radon and back-projection algorithms  (leaves 603..613, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 603 | `f1b62607` | `Rule` | `Fourier-based Radon by NUFFT` | `evaluate the 2D DFT of the image at the polar points with a type-2 nonuniform FFT (error eps set by the kernel width) and take an inverse 1D FFT along each ray (central slice): O(N**2*log N + N_theta*M*w**2) for N_theta views of M samples, w the kernel width` |
| 604 | `06958b17` | `Rule` | `Pseudo-polar route` | `the PPFT plus 1D inverse FFTs gives an algebraically exact discrete Radon transform (fast slant stack) in O(N**2*log N) with fast, stable inversion; its angular grid is non-uniform (slopes equispaced), the price is a 4-fold oversampled Fourier grid` |
| 605 | `f913459e` | `Rule` | `Dyadic digital-line Radon (Gotz-Druckmuller, Brady)` | `exactly N**2*log2 N additions for N slopes over one quadrant, against N**3 for direct digital-line sums (counts 32, 192, 1024, 5120 for N = 4, 8, 16, 32 verified); the lines deviate from straight lines by at most 0.43, 0.67, 1.0, 1.33 pixels for N = 8, 16, 64, 256, so it is an approximate Radon transform with an exact fast inverse (Press)` |
| 606 | `de6bb545` | `Rule` | `Hierarchical back-projection (Basu-Bresler)` | `recursion on sub-images of half size with half the angular samples per sub-image; T(N) = 4*T(N/2) + c*N**2 gives c*N**2*log2 N against N**3 for direct back-projection; the interpolation accuracy of the merges (upsampling in angle by a factor 2 to 4) sets the error, controlled to the level of FBP interpolation error` |
| 607 | `0ea2575c` | `Rule` | `Brandt-Mann-Brodski multilevel inversion` | `a hierarchy of grids and angular resolutions is combined so that the inversion costs O(N**2*log N) operations with accuracy comparable to filtered back-projection (textbook, not machine-checked)` |
| 608 | `0c24a486` | `Rule` | `Butterfly algorithm (Candes-Demanet-Ying 2009)` | `oscillatory integral operators with kernels e**(i*Phi(x, k)) (the Radon-type Fourier integral operators among them) are applied in O(N**d*log N) by hierarchical low-rank factorisation of the kernel on dyadic space-frequency boxes, the rank per box being set by the accuracy (textbook)` |
| 609 | `75d405fb` | `Rule` | `Cost summary for N x N images with N views` | `direct FBP N**3; hierarchical or Fourier-gridding N**2*log N; dyadic digital Radon N**2*log2 N additions per quadrant; PPFT slant stack N**2*log N; FRT p**3 - p additions direct or O(p**2*log p) via slices` |
| 610 | `b36ac6aa` | `Rule` | `Fan-beam rebinning` | `converting an equiangular fan to parallel data costs O(N_beta*M) interpolation operations and lets all the parallel-beam fast algorithms apply, at the price of a rebinning interpolation error that behaves like the interpolation error of FBP back-projection` |
| 611 | `e84803cb` | `Rule` | `Cone-beam cost` | `the Feldkamp algorithm costs O(N_views*N**3) in the back-projection for an N**3 volume; GPU texture units perform the bilinear detector interpolation in hardware, which is why direct back-projection remains the standard despite its cost` |
| 612 | `99c8073f` | `Rule` | `Forward and back-projector families for iterative methods` | `pixel-driven (cheap, aliasing), ray-driven (Siddon exact intersection lengths, Joseph linear interpolation), distance-driven (De Man-Basu) and separable footprint (Long-Fessler-Balter): accuracy increases and speed decreases in that order; only the matched pair of the same model is an exact adjoint` |
| 613 | `e1be2af7` | `Rule` | `Exactness trade-off` | `the FRT and the Mojette transform are exact on their lattices but the lattice rarely matches a physical scan geometry; the practical hybrid is to use the exact transform for the algebraic structure (preconditioning, consistency tests, compression) and a physical-geometry projector for data` |


#### P24.C03 NUFFT gridding and Toeplitz normal equations  (leaves 614..623, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 614 | `2c787641` | `Rule` | `Kernel and oversampling choice (verified measurements)` | `at oversampling 2 the ES kernel with beta = 2.3*W reaches 1.7e-3, 1.5e-5, 2.6e-7, 3.6e-9, 4.2e-11 for W = 4, 6, 8, 10, 12, so W = ceil(log10(1/eps)) + 1 meets a tolerance eps; at oversampling 1.25 to 1.5 use beta = pi*W*(1 - 1/(2*sigma)) and larger W (sigma = 1.25, W = 12 gives 2.6e-6, sigma = 1.5, W = 12 gives 1.1e-8)` |
| 615 | `39a0c8bd` | `Rule` | `Memory versus work` | `in d = 3 a grid of oversampling 1.25 instead of 2 is (2/1.25)**3 = 4.1 times smaller, but the width W needed for 1e-6 rises from about 7 to 12 and the spreading cost per point (proportional to W**3) by about (12/7)**3 = 5; the choice depends on whether memory or the spreading step is the bottleneck` |
| 616 | `a750b658` | `Rule` | `Adjoint pair` | `the type-2 NUFFT (image to samples) and the type-1 NUFFT (samples to image), built from the same kernel, grid and deapodisation, are exact adjoints of each other, which a Fourier-slice forward and back projector needs for convergent iterative reconstruction` |
| 617 | `2efa4709` | `Rule` | `Toeplitz embedding (Fessler 2005)` | `for Fourier-sampled data the normal operator A**H*A is block Toeplitz and can be applied by an FFT of twice the size in each dimension without gridding, O(N**d*log N) per iteration with a precomputed kernel` |
| 618 | `d96202ce` | `Rule` | `Radon normal operator` | `A**T*A discretises the convolution with 1/abs(x) (the back-projection of the projection), a shift-invariant operator on the continuum, so a Toeplitz-like FFT application with periodic padding is accurate away from the boundary of the field of view (textbook)` |
| 619 | `8d890848` | `Rule` | `Ramp-filter preconditioning` | `the FBP operator F*A**T is an approximate inverse, so A**T*F*A has eigenvalues clustered near 1 (up to sampling effects); a preconditioned CG or Landweber iteration then needs only a few steps for well-sampled data` |
| 620 | `3047ae4c` | `Rule` | `Sorting and binning of nonuniform points` | `sorting samples into spatial bins before spreading improves cache behaviour and parallelism and does not change the error; the speed of the spreading step, not the FFT, usually limits type-1 transforms with many points` |
| 621 | `1e4f524e` | `Rule` | `Adaptive kernel width` | `choose W per transform from the target eps and the oversampling by the rule above and verify by one direct DFT evaluation at a handful of random frequencies (direct evaluation costs O(M) per frequency): a cheap a posteriori accuracy certificate` |
| 622 | `9f8e152f` | `Rule` | `Density compensation versus iterative inversion` | `for a polar or spiral trajectory Voronoi or Pipe-Menon weights give a one-shot approximate inverse; an iterative CG on the NUFFT normal equations (with the Toeplitz trick) gives the least-squares solution and handles undersampling without weights, at tens of NUFFT pairs` |
| 623 | `610235ec` | `Rule` | `Fourier-domain filtering of the gridded result` | `the apodisation correction and the ramp or window filter can be merged into one Fourier-domain multiplier, so that filtering costs nothing extra beyond the final inverse FFT` |


#### P24.C04 Limited-angle and sparse-view reconstruction with priors  (leaves 624..633, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 624 | `0f074913` | `Rule` | `Total-variation recovery model` | `minimise TV(x) subject to norm(A*x - b) <= delta, or the penalised form (1/2)*norm(A*x - b)**2 + lambda*TV(x); piecewise constant objects with sparse gradient are recovered from few views, and the rule of thumb for random Fourier-type sampling is that the number of samples scales like the gradient sparsity times logarithmic factors` |
| 625 | `20f9f8c0` | `Rule` | `Guarantee for gradient-sparse images (Needell-Ward 2013)` | `TV minimisation from measurements with a restricted isometry property on gradient-sparse images recovers x up to a term proportional to the best s-term gradient approximation error divided by sqrt(s) plus the noise level, with the number of measurements of order s times logarithmic factors (the Radon operator itself does not satisfy RIP, so this is a guide for incoherent sampling only)` |
| 626 | `b1636af8` | `Rule` | `Staircasing and contrast loss of TV` | `TV favours piecewise constant solutions and reduces contrast of small structures; remedies are second-order generalised TV (TGV), non-convex penalties with continuation, and Bregman iterations that restore lost contrast` |
| 627 | `a6204c8d` | `Rule` | `Wavelet and shearlet priors` | `l1 penalties on wavelet, curvelet or shearlet coefficients with the isometry (orthonormal wavelets) or tight frame property make the proximal step a soft threshold; they suit textured or edge-dominated images better than TV` |
| 628 | `fbecbe69` | `Rule` | `Data consistency completion` | `for limited-angle data complete the sinogram in the missing range by a prior or learned model and enforce consistency with the Helgason-Ludwig moments and the measured data; unmeasured Fourier wedges are filled in only to the extent the prior supplies visible-singularity information` |
| 629 | `a16caa54` | `Rule` | `Learned reconstruction` | `unrolled proximal gradient or primal-dual networks (learned primal-dual) with the exact forward and adjoint operators in every layer keep the data-consistency structure; plug-and-play denoisers converge when the denoiser is nonexpansive (firmly nonexpansive for a splitting guarantee); no generic recovery guarantee exists, so reconstruction must be certified a posteriori by its residual` |
| 630 | `ca7830a6` | `Rule` | `Binary and few-level objects` | `when the object has few grey levels, DART or total-variation with level penalties reduces the effective unknowns; for exactly two directions the ghost set is the set of switching components and reconstruction in the 0-1 case is a flow problem` |
| 631 | `13f85010` | `Rule` | `Prior from structure` | `Katz-type counts tell how much is missing: the number of free parameters is max(0, P - sum abs(p_i))*max(0, Q - sum abs(q_i)) (Mojette) or p**2 - 1 - k*(p - 1) (FRT with k directions), so a prior has to supply exactly that many degrees of freedom` |
| 632 | `2716c9e2` | `Rule` | `Continuation in lambda` | `solve a sequence of regularised problems from large to small lambda, warm-starting each from the last, and stop at the discrepancy level; this reduces the iteration counts of FISTA and primal-dual methods considerably (textbook practice)` |
| 633 | `179a46b1` | `Rule` | `Angle selection for sparse-view` | `choose views as far apart as possible in sequence (an orthogonal ordering, or golden-angle increments of 111.246 degrees for parallel beams over 180 degrees) so that any consecutive subset covers the angle range nearly uniformly (Winkelmann et al.)` |


#### P24.C05 Krylov, low-rank and sketching solvers with early stopping  (leaves 634..643, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 634 | `8b4be9c8` | `Rule` | `CGLS and LSQR with early stopping` | `for noisy ill-posed data the k-th iterate is a regularised solution; stop at the first k with norm(b - A*x_k) <= tau*delta (tau slightly above 1) or at the minimum of a GCV curve evaluated on the projected bidiagonal problem; the iteration is cheap (one A and one A**T product per step) and the error bound 2*((kappa - 1)/(kappa + 1))**k holds in the A**T*A norm (measured ratios 0.10 to 0.17 of the bound on a test system)` |
| 635 | `326ed7b6` | `Rule` | `Hybrid (Golub-Kahan) regularisation` | `run LSQR to build the bidiagonal projection and apply Tikhonov or truncated SVD to the small projected problem with the regularisation parameter chosen there, stabilising the semiconvergence of plain LSQR (Chung-Nagy-O'Leary, textbook)` |
| 636 | `8143d03a` | `Rule` | `Preconditioned CGLS for tomography` | `use as preconditioner the ramp-filter operator or the SIRT weights (C*A**T*R); a symmetric positive definite preconditioner of the normal equations clusters the spectrum and cuts the iteration count; the SIRT-weighted operator C*A**T*R*A has spectral radius exactly 1 for nonnegative A (verified on a Mojette system)` |
| 637 | `6d2c5545` | `Rule` | `Randomised SVD (Halko-Martinsson-Tropp)` | `with a Gaussian test matrix of k + p columns (oversampling p = 5 to 10) E norm(A - Q*Q**T*A)_F <= sqrt(1 + k/(p - 1))*sqrt(sum_(j>k) sigma_j**2), cost O(k) matrix-vector products with A and A**T plus O((m + n)*k**2); use for truncated-SVD regularisation of large Radon matrices with the Radon operator applied matrix-free` |
| 638 | `b0b2aa4a` | `Rule` | `Power iterations for slow spectral decay` | `replacing the sample A*Omega by (A*A**T)**q*A*Omega with q = 1 or 2 (re-orthogonalised between steps) sharpens the spectral gap, essential for the slowly decaying spectrum of ill-posed tomography operators at the price of 2*q more operator products` |
| 639 | `33e688d3` | `Rule` | `Sketch-and-precondition (Rokhlin-Tygert, Blendenpik, LSRN)` | `for an overdetermined m x n system with m >> n sketch A by a structured random matrix (subsampled randomised Hadamard or sparse sign embedding of about 2*n to 4*n rows), QR the sketch, and run LSQR on A*R**-1 whose condition number is O(1), total cost O(m*n*log n + n**3) (textbook)` |
| 640 | `fc9c1cef` | `Rule` | `Randomised block Kaczmarz with row-norm sampling` | `expected contraction 1 - kappa**-2 per row and better per-block rates when blocks are well conditioned; for tomography the blocks are the views, and a random permutation of views per sweep removes the ordering effect (rate bound verified for the single-row case)` |
| 641 | `ea3fc94a` | `Rule` | `Low-rank-plus-sparse for dynamic tomography` | `split the time series into a low-rank background and a sparse change and solve with nuclear-norm and l1 proximal steps, each proximal step costing one SVD (or randomised SVD) per iteration (definition level)` |
| 642 | `f5b89de3` | `Rule` | `Block Toeplitz and BTTB structure of the normal equations with periodic padding` | `iterative refinement with a circulant preconditioner (Strang, T. Chan) has superlinear convergence for Toeplitz symbols that are positive, but the ramp symbol vanishes at zero frequency, so the preconditioned spectrum has a few outliers (textbook)` |
| 643 | `c2051f7f` | `Rule` | `Stopping a Krylov method on certified quantities` | `bound the error of CGLS by the estimate norm(x - x_k) <= norm(r_k)/sigma_min only when sigma_min is known; otherwise use two successive iterates and the Lanczos estimate of sigma_min from the bidiagonal matrix as a heuristic, not a certificate` |


#### P24.C06 Primal-dual, ADMM, FISTA and ordered-subset acceleration  (leaves 644..655, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 644 | `06012247` | `Rule` | `Chambolle-Pock algorithm for min F(K*x) + G(x)` | `y <- prox_(sigma*F*)(y + sigma*K*xbar), x_new <- prox_(tau*G)(x - tau*K**T*y), xbar <- 2*x_new - x with tau*sigma*norm(K)**2 <= 1; ergodic gap rate O(1/N), and O(1/N**2) with step updates tau_(n+1) = theta_n*tau_n, sigma_(n+1) = sigma_n/theta_n, theta_n = 1/sqrt(1 + 2*gamma*tau_n) when G is gamma-uniformly convex` |
| 645 | `cfc29582` | `Rule` | `Step sizes for TV tomography` | `K = (A, D) with norm(K)**2 <= norm(A)**2 + 8, so tau = sigma = 1/sqrt(norm(A)**2 + 8); estimate norm(A)**2 by power iteration (a few steps with a 5 percent safety margin), because overestimated steps make the method diverge and underestimated steps slow it` |
| 646 | `c6c642eb` | `Rule` | `Diagonal preconditioning of primal-dual methods (Pock-Chambolle 2011)` | `with alpha = 1 take tau_j = 1/sum_i abs(K_ij) and sigma_i = 1/sum_j abs(K_ij) (for tomography the inverse column and row sums, i.e. the SIRT weights) and the convergence condition holds automatically, giving a parameter-free and typically much faster iteration` |
| 647 | `d9e2e5cc` | `Rule` | `ADMM for TV least squares` | `split z = D*x, minimise (1/2)*norm(A*x - b)**2 + lambda*norm(z)_(2,1) + indicator constraints; x-update solves (A**T*A + rho*D**T*D) x = ... (a few CG iterations or an FFT-diagonalised system for Toeplitz-like A**T*A), z-update soft-thresholds; rate O(1/k) ergodic, penalty rho tuned by residual balancing (primal residual versus dual residual ratio kept within a factor 10)` |
| 648 | `61de9501` | `Rule` | `Linearised ADMM and primal-dual equivalence` | `linearising the quadratic step with parameter mu <= 1/norm(A)**2 removes the inner solve and gives a method equivalent to Chambolle-Pock for the corresponding saddle-point form` |
| 649 | `5a04a480` | `Rule` | `FISTA with TV proximal step` | `the TV proximal map has no closed form but is computed exactly by Chambolle's dual projection or by a fast gradient dual (FGP); inexact proximal maps preserve the O(1/k**2) rate only if the prox error decreases fast enough (errors summable at the rate k**-(4 + delta) in the accelerated scheme against k**-(2 + delta) in the plain scheme, Schmidt-Le Roux-Bach)` |
| 650 | `9691377c` | `Rule` | `Restart for FISTA` | `restarting the momentum when F(x_k) > F(x_(k-1)) (function restart) or when the gradient mapping makes an obtuse angle with the step (gradient restart) removes the oscillation of the accelerated method and typically restores fast, empirically linear, convergence on locally strongly convex problems without knowing the strong-convexity constant (O'Donoghue-Candes, textbook)` |
| 651 | `a3758868` | `Rule` | `Ordered subsets with convergence: plain OS-SART and OSEM reach a limit cycle for inconsistent data; relaxed variants (RAMLA, OS with decreasing step lambda_k` | `0 and sum lambda_k = infinity) converge, and incremental-gradient or stochastic variance-reduced methods (SVRG, SAGA) with constant steps converge linearly for strongly convex objectives at the cost of one stored gradient per view` |
| 652 | `2650bf7c` | `Rule` | `Number of subsets` | `the speed-up of ordered subsets is nearly proportional to the number of subsets M while the subset gradients are consistent (early iterations), saturating when the noise or the inconsistency dominates; for sparse-view data M is limited to the number of views divided by the angular coherence length of the objects` |
| 653 | `0b549379` | `Rule` | `Accelerated randomised Kaczmarz and sparse Kaczmarz` | `Nesterov-type momentum (Liu-Wright) improves the dependence on the condition number of the expected-error rate from kappa**2 to kappa for consistent systems, and a Bregman (soft-shrinkage) projection gives sparse Kaczmarz for sparse solutions (textbook)` |
| 654 | `2cb4516e` | `Rule` | `Stopping of splitting methods` | `stop when the primal and dual residuals fall below eps_abs + eps_rel*max(norm(A*x), norm(z)) (Boyd's rule), and report the duality gap when the dual is explicit (Chambolle-Pock); gap-based stopping is a certificate, residual-based stopping is not` |
| 655 | `72edbda7` | `Rule` | `Warm starts from an FBP image` | `initialise iterative methods from an FBP reconstruction with a smooth filter; the first iterations then spend no effort on low frequencies and the early-stopped iterate is typically better than starting from zero (textbook practice)` |


#### P24.C07 Hilbert transformer design, sparse, Remez, least squares and multirate  (leaves 656..668, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 656 | `57cf3d2f` | `Rule` | `Remez design of Hilbert transformers` | `type III amplitude sin(w)*P(cos w) and type IV amplitude sin(w/2)*P(cos w) on [w1, pi - w1] (or [w1, pi]) with unit desired response, weight function 1 for absolute error or 1/(desired) for relative error, solved by the Remez exchange with M/2 + 1 alternations; the equiripple error of the optimal filter is below the least-squares peak error of the same length (0.0228 against 0.0543 for M = 20 on [0.1*pi, 0.9*pi], Lawson bound against exact least squares)` |
| 657 | `209e5198` | `Rule` | `Lawson iteration for minimax design` | `repeat a weighted least-squares solve with weights w_i <- w_i*abs(e_i) (normalised); the maximum error of the iterates converges to the minimax error from above, linearly, and the method needs no exchange logic (300 passes were used for the tabulated values)` |
| 658 | `f7afd752` | `Rule` | `Least-squares design with band weighting` | `solve G*c = r with Gram entries given in closed form by trigonometric integrals; closed-form Gram elements make a design of length M cost O(M**3) once, and the result is the optimal L2 approximation, with peak error larger than the minimax design but with smaller energy in the error` |
| 659 | `bb91eaac` | `Rule` | `Sparse Hilbert FIR design` | `for a type III filter with M = 4m + 2 half of the taps vanish by structure; further sparsity (zeroing taps while keeping the amplitude error within delta) is an l1-minimisation linear program or an IRLS heuristic min sum abs(c_k) subject to abs(A(w_i) - 1) <= delta on a grid; the savings are a few extra taps for moderate delta (definition level)` |
| 660 | `6811a2dc` | `Rule` | `Half-band reuse` | `any polyphase half-band design (zeros at even offsets) becomes a Hilbert transformer by the odd-tap modulation 2*g[n]*sin(pi*n/2), with amplitude 2*G(w - pi/2) - 1 (verified to 8e-16 for a Hamming-windowed half-band of length 31); the half-band complementarity G(w) + G(w + pi) = 1 is preserved, so the error equals twice the half-band error` |
| 661 | `df59de5d` | `Rule` | `Polyphase structure of the type III transformer` | `odd-indexed taps only, one polyphase branch operates on half the samples, so the multiplications per output sample are about M/4 and can be halved again by antisymmetry; the delay branch is a plain delay line of M/2 samples` |
| 662 | `cd8088e2` | `Rule` | `Multirate evaluation` | `decimating by 2 after lowpass filtering to the occupied band and applying a Hilbert transformer at the lower rate reduces the cost by the decimation factor, with a delay-matched interpolation or complex mixing back to the original rate` |
| 663 | `9a8b842b` | `Rule` | `Complex half-band analytic filter` | `the modulated half-band filter 2*g[n]*e**(i*pi*n/2) equals delta[n] + i*h[n] (the real part is a unit tap because g[2m] = 0 for m != 0, the imaginary part the odd-tap Hilbert transformer), so a half-band design gives the analytic signal x + i*H{x} directly, with the unit tap acting as the delay branch` |
| 664 | `da65f564` | `Rule` | `IIR allpass pair evaluation cost` | `the eight-pole Niemitalo pair needs 8 multiplications per output pair (one per second-order section) for 0.7032 degrees phase error over [0.002*pi, 0.998*pi] (measured); an FIR transformer with the same band edge w1 = 0.002*pi needs a main lobe narrower than w1, i.e. at least about 2*pi/w1 = 1000 taps by the rectangular main-lobe argument` |
| 665 | `785f8434` | `Rule` | `Streaming analytic signal by the sliding DFT` | `a single bin of a length-N window updates as X_k <- (X_k - x_old + x_new)*e**(2*pi*i*k/N) (verified to 8e-15), so a narrowband analytic signal at bin k costs O(1) per sample; the analytic signal of a windowed record uses weights 1 at the window edges and 2 inside` |
| 666 | `d3d948ef` | `Rule` | `Frequency-domain Hilbert for very long records` | `partition into overlapping blocks of FFT size N with a length-M FIR (overlap-save, N - M + 1 valid samples per block, efficiency (N - M + 1)/N = 0.75 to 0.875 for N = 4*M to 8*M) or use the periodised kernel h_N exactly on periodic data` |
| 667 | `8f893b1e` | `Rule` | `Alternate-point quadrature as an FIR` | `the kernel 2/(pi*n) truncated at abs(n) <= M/2 is the rectangular design; the exponentially convergent alternate-point rule shows that for data analytic in a strip of half-width a the truncation error decays like exp(-pi*a/D) in the sampling step D, so oversampling the data is cheaper than lengthening the filter when the data are smooth` |
| 668 | `c363cb57` | `Rule` | `Nonuniform samples` | `the Hilbert transform of irregularly sampled data is obtained by a type-1 NUFFT onto a uniform frequency grid, multiplication by -i*sgn(k) and a type-2 NUFFT back, with the DC and Nyquist bins zeroed, at accuracy set by the NUFFT kernel (definition level)` |


#### P24.C08 Envelope and frequency alternatives, Teager, EMD and relatives  (leaves 669..680, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 669 | `26abf5cb` | `Rule` | `Teager-Kaiser energy operator` | `Psi[x][n] = x[n]**2 - x[n-1]*x[n+1] needs three samples, has no end effect beyond one sample and costs 2 multiplications per sample; DESA-1 and DESA-2 recover amplitude and frequency exactly for a single pure sinusoid (DESA-1 verified) and approximately for slowly varying AM-FM signals, but are noise-sensitive (a smoothing filter before the operator is standard)` |
| 670 | `c0547d0a` | `Rule` | `Envelope by rectification and lowpass` | `abs(x) smoothed by a lowpass with cutoff below the carrier gives the envelope without a Hilbert transform; the estimate has a bias determined by the lowpass ripple and ignores phase, and is the fallback when only magnitudes matter` |
| 671 | `0b4da469` | `Rule` | `Empirical mode decomposition (Huang)` | `sift the signal by subtracting the mean of the cubic-spline envelopes through local maxima and minima until the standard deviation SD = sum_t abs(h_(k-1)(t) - h_k(t))**2/h_(k-1)(t)**2 falls below a threshold (a value between 0.2 and 0.3 is the common choice); each intrinsic mode function has the same number of extrema and zero crossings (differing by at most one) and zero envelope mean` |
| 672 | `da62fd8b` | `Rule` | `Hilbert-Huang transform` | `apply the Hilbert transform to each intrinsic mode function to obtain instantaneous amplitude and frequency; for white noise the EMD acts as a dyadic filter bank with about log2(N) modes (Wu-Huang), and mode mixing (one mode containing several scales) is the main failure of the plain algorithm` |
| 673 | `78202de8` | `Rule` | `Ensemble variants` | `EEMD adds white noise realisations and averages the modes (noise-assisted, resolves mode mixing at the cost of the ensemble size, typically 50 to 500), CEEMDAN adds the noise stage by stage and gives a complete decomposition with a smaller reconstruction error (textbook)` |
| 674 | `e05d296b` | `Rule` | `End effects in EMD` | `spline envelopes diverge at the ends without extrapolation, so mirror, AR or slope-based extensions of the extrema are used; each sift costs O(N) (spline construction and subtraction), so a decomposition costs O(N) times the number of sifts times the number of modes` |
| 675 | `35492d09` | `Rule` | `Variational mode decomposition (Dragomiretskiy-Zosso)` | `minimise the sum of the bandwidths of K modes u_k (bandwidth measured by the squared norm of the gradient of the analytic signal demodulated to baseband) subject to sum u_k = x by ADMM in the Fourier domain; the number of modes K is a parameter, and the decomposition is well posed with mathematical convergence under assumptions, unlike EMD` |
| 676 | `1a6ad367` | `Rule` | `Synchrosqueezing (Daubechies-Lu-Wu)` | `reassign wavelet or STFT coefficients along the frequency axis to the instantaneous frequency estimated from the phase derivative, producing a sharper time-frequency representation and invertible mode reconstruction for signals of the form sum A_k(t)*cos(phi_k(t)) with slowly varying A_k and phi_k'` |
| 677 | `ac4df884` | `Rule` | `Bedrosian violation diagnostic` | `the error of H{a*c} against a*H{c} equals the energy of the product's spectrum on the overlap of the supports of a and c (strict discrete form above), so compute the spectra, find the overlap region, and switch to EMD or Teager methods when the overlap energy exceeds the tolerated envelope error` |
| 678 | `dcf8d982` | `Rule` | `Nuttall-type error identity` | `for z = a*e**(i*phi) with real a and phi the energy of a*sin(phi) - H{a*cos(phi)} equals twice the energy of the negative-frequency part of z (exact for the DFT transform when z has no DC or Nyquist bin; verified to 2e-15 on a random 64-point example), so the envelope error is measured by the negative-frequency energy of the complex signal` |
| 679 | `50be8220` | `Rule` | `Kramers-Kronig without the Hilbert FFT` | `when the response is known only on a band, the Maclaurin alternate-point sum (error about 3e-10 on the Lorentz test with dw = 0.01 and range 600) plus a high-frequency tail correction by a power law fit chi_2 ~ w**-3 is more accurate than zero-padded FFT KK, whose wrap-around error does not decay with padding` |
| 680 | `f6c6f682` | `Rule` | `Minimum-phase construction from magnitude` | `the folded cepstrum method needs N >= 4 times the effective length of the impulse response to keep cepstral aliasing below 1e-6; for a minimum-phase FIR of length 4 and N = 256 the reconstruction error was 2e-14 (verified)` |


#### P24.C09 Certification and error control  (leaves 681..691, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 681 | `db3e05c6` | `Rule` | `Exact integer certificates (Radon side)` | `FRT data must satisfy equal direction sums (exact integer test); reconstruction f = (B R - S)/p must be an integer image (divisibility of B R - S by p is a certificate of consistency); Mojette data are certified by the Katz test and by the corner-removal procedure terminating with all pixels fixed` |
| 682 | `b49742d6` | `Rule` | `Least-squares FRT inversion for inconsistent data` | `with direction sums S_m and mean S_bar, the least-squares solution is f = (B b - S_bar)/p (verified: the normal equations hold exactly in rational arithmetic) and the squared distance of the data to the range is (1/p)*sum over the p + 1 directions of (S_m - S_bar)**2 (verified exactly, 1846/15 for a random integer test), a closed-form data-consistency residual` |
| 683 | `4a523ac2` | `Rule` | `Range-condition test for sampled sinograms` | `compare the zeroth, first and second moments of each projection with trigonometric polynomials of degree 0, 1, 2 fitted over theta; residuals above the quadrature level of order tau**2 flag motion, detector offsets or truncation (Helgason-Ludwig consistency)` |
| 684 | `07c82691` | `Rule` | `Forward-model residual` | `re-project the reconstruction with the same forward operator and compare with the sinogram; the relative residual norm(A*x - b)/norm(b) must match the noise level (discrepancy principle) and is the backward-error certificate for iterative methods` |
| 685 | `d93020d0` | `Rule` | `Adjoint test` | `verify the dot-product identity <A*x, y> = <x, A**T*y> with random x and y to relative 1e-12 (double) for every forward-back projector pair before running Krylov methods; a failure indicates an unmatched pair and the convergence condition above applies` |
| 686 | `a616f644` | `Rule` | `Two-method comparison` | `reconstruct with two unrelated methods (FBP and regularised iterative, or two projector models) and report the difference; agreement to the expected resolution level is a practical certificate, disagreement localises ill-posed directions` |
| 687 | `f5e66ea3` | `Rule` | `A posteriori bound for Tikhonov` | `with residual r = b - A*x_lambda and exact regularised normal equations the error of the data fit satisfies norm(r) >= norm(b - A*x) - norm(A)*norm(x_lambda - x), and the variance part of the error is bounded by norm(e)/(2*sqrt(lambda)) (derived from sigma/(sigma**2 + lambda) <= 1/(2*sqrt(lambda)))` |
| 688 | `73094782` | `Rule` | `Backward error of the DFT Hilbert transform` | `for real input the real part of the analytic signal equals the input to rounding error (a free self-test), the energy of the negative-frequency DFT bins of the computed x_a should be at the rounding level, and the imaginary part must be orthogonal to the input (zero inner product for real data): three independent checks` |
| 689 | `eaac970c` | `Rule` | `Image-rejection certificate for FIR and IIR transformers` | `measure the ratio of the negative to the positive frequency amplitudes of x_a for a swept test tone; the worst-case ratio over the design band is tan(delta/2) for a phase error delta with unit gain, or the general expression abs((1 - g*e**(-i*delta))/(1 + g*e**(i*delta)))` |
| 690 | `76ead103` | `Rule` | `Interval and exact arithmetic for kernels` | `the FRT, the Mojette projections and the Ryser/Gale-Ryser constructions use integers and rationals only, so their results are exact; only the ramp-filter taps (irrational) and trigonometric weights need a floating-point tolerance, and tabulated taps 1/(4*tau**2), -1/(pi**2*n**2*tau**2) can be generated in higher precision to certify filter responses` |
| 691 | `8bd0821a` | `Rule` | `Condition-number reporting` | `report cond = sqrt(p + 1) for the FRT, sqrt(psi(N)) for the full Z_N**2 transform, about 2*n for the infinity-norm condition number of the n-annulus onion-peeling Abel matrix, about 1.34*n for the ramp Toeplitz matrix, and a measured ratio for pixel-driven projectors; these are the baselines against which a numerically computed condition number is checked` |


# 17. REGENERATION
Rebuild `.vhr` from `discrete-hilbert-radon-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
