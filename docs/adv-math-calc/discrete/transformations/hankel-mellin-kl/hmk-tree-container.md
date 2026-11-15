# DISCRETE HANKEL, MELLIN AND DATA-ADAPTIVE TRANSFORMS TREE CONTAINER — `HmkTree` (`$std::tree::hmk`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `discrete-hankel-mellin-kl-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::hmk` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 689 entries** of [`discrete-hankel-mellin-kl-transforms.md`](./discrete-hankel-mellin-kl-transforms.md) (82 table rows + 607 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16321..E16328` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a radial, scale-invariant or statistical data set, which quasi-discrete Hankel, FFTLog, discrete Mellin, Karhunen-Loeve, DPSS or discrete orthogonal-polynomial transform applies, with which grid, normalisation and accuracy, and which randomized or structured approximation is used when the exact decomposition is too costly?"*

```mermaid
flowchart LR
    CAT["discrete-hankel-mellin-kl-transforms.md<br/>(689 entries)"] --> BLD["HmkTreeBuilder"] --> V[".vhmk (mmap, CRC32C)"] --> TREE["HmkTree"] --> EMIT["HmkEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **11 Parts**, **74 Chapters**, **95 Groups**, **689 Leaves** (607 rules + 82 rows), **181 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **13350 B (~13.0 KiB)**; Cold (Tier 4) = 16N: 11024 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: HmkLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: HmkBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: HmkLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vhmk` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`HmkEpochGuard`); `.vhmk` magic `"VHMK"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16321..E16328`)
```vetra
$struct: $state_hmktree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_hmktree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_hmktree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_hmktree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_hmktree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_hmktree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_hmktree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "hmk_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_hmktree_empty;
    $transition: ($from <- &$state_hmktree_empty,          $to <- &$state_hmktree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_hmktree_ingesting; }
    $transition: ($from <- &$state_hmktree_ingesting,      $to <- &$state_hmktree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_hmktree_canonicalizing; }
    $transition: ($from <- &$state_hmktree_canonicalizing, $to <- &$state_hmktree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_hmktree_phf_building; }
    $transition: ($from <- &$state_hmktree_phf_building,   $to <- &$state_hmktree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_hmktree_frozen_ready; }
    $transition: ($from <- &$state_hmktree_empty,          $to <- &$state_hmktree_mmap_readonly,  $guard <- (vhmk_opened == true))            { $current_state <- &$state_hmktree_mmap_readonly; }
    $transition: ($from <- &$state_hmktree_mmap_readonly,  $to <- &$state_hmktree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_hmktree_corrupted; }
}
$struct: HmkRuleNotFound        { u32 code <- 16321u; str error_id <- "E16321"; str head; str message; }
$struct: HmkOutsideValidity     { u32 code <- 16322u; str error_id <- "E16322"; u32 leaf; str validity_note; str message; }
$struct: HmkCatalogCorruptError { u32 code <- 16328u; str error_id <- "E16328"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { HmkLeafHot, HmkBranchRecord, HmkLeafCold,
               $state_hmktree_empty, $state_hmktree_ingesting, $state_hmktree_canonicalizing, $state_hmktree_phf_building, $state_hmktree_frozen_ready, $state_hmktree_mmap_readonly, $state_hmktree_corrupted,
               HmkRuleNotFound, HmkOutsideValidity, HmkCatalogCorruptError },
    $stmac:  { hmk_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`discrete-hankel-mellin-kl-transforms.md`](./discrete-hankel-mellin-kl-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **QUASI-DISCRETE HANKEL TRANSFORM AND BESSEL-ZERO GRIDS** | 0 | 45 | 45 |
| P01.C01 | Hankel convention and truncation to a disk | 0 | 7 | 7 |
| P01.C02 | Quasi-discrete Hankel transform (Guizar-Sicairos and Gutierrez-Vega 2004; Yu, Zhang and others for the symmetric form) | 7 | 26 | 19 |
| P01.C03 | Other discrete Hankel matrices and variants | 26 | 32 | 6 |
| P01.C04 | QDHT node tables, extra exact matrices and further accuracy measurements | 32 | 40 | 8 |
| P01.C05 | Smallest QDHT matrices and d-dimensional radial transforms | 40 | 45 | 5 |
| **P02** | **ZEROS OF BESSEL FUNCTIONS, FOURIER-BESSEL AND DINI SERIES** | 45 | 123 | 78 |
| P02.C01 | Structure and asymptotics of the zeros of J_nu | 45 | 78 | 33 |
| P02.C02 | Fourier-Bessel (Dirichlet) series on (0, R) in discrete form | 78 | 89 | 11 |
| P02.C03 | Dini series, Neumann series and Robin boundary conditions | 89 | 97 | 8 |
| P02.C04 | Further zeros, partial fractions and Bessel identities used by the discrete transforms | 97 | 108 | 11 |
| P02.C05 | More Fourier-Bessel coefficient tables, Dini roots, the H = nu identity and Zernike polynomials | 108 | 115 | 7 |
| P02.C06 | Zeros of Y_nu, extrema of J_nu and the ordering of Bessel zeros | 115 | 119 | 4 |
| P02.C07 | Parseval and Rayleigh sums, and the four-node QDHT matrix | 119 | 122 | 3 |
| P02.C08 | Counting Zernike moments | 122 | 123 | 1 |
| **P03** | **OGATA QUADRATURE, FFTLOG AND HANKEL TRANSFORMS ON LOGARITHMIC GRIDS** | 123 | 181 | 58 |
| P03.C01 | Ogata double-exponential quadrature for Hankel integrals (Ogata 2005) | 123 | 133 | 10 |
| P03.C02 | FFTLog algorithm for biased Hankel transforms on a logarithmic grid (Talman 1978, Hamilton 2000 appendix B) | 133 | 172 | 39 |
| P03.C03 | Additional FFTLog and Ogata measurements | 172 | 179 | 7 |
| P03.C04 | Constant input and symmetry of the unitary FFTLog matrix | 179 | 181 | 2 |
| **P04** | **DISCRETE MELLIN TRANSFORM, MELLIN CONVOLUTION AND FOURIER-MELLIN INVARIANTS** | 181 | 239 | 58 |
| P04.C01 | Discrete Mellin transform by logarithmic resampling (continuous statements in the Mellin catalog are not repeated) | 181 | 199 | 18 |
| P04.C02 | Mellin convolution on grids | 199 | 208 | 9 |
| P04.C03 | Fourier-Mellin transform and log-polar registration (discrete) | 208 | 219 | 11 |
| P04.C04 | Multiplicative group transforms (the exactly discrete Mellin analogue) | 219 | 224 | 5 |
| P04.C05 | Discrete Mellin transforms by FFT, scale estimation, Mellin pairs and character sums | 224 | 231 | 7 |
| P04.C06 | Dirichlet convolution identities and arithmetic functions as discrete multiplicative transforms | 231 | 236 | 5 |
| P04.C07 | Log-polar grid design for scale-rotation registration | 236 | 239 | 3 |
| **P05** | **DISCRETE KARHUNEN-LOEVE TRANSFORM, PCA AND SVD** | 239 | 310 | 71 |
| P05.C01 | Definition, derivation and optimality of the discrete KLT | 239 | 257 | 18 |
| P05.C02 | KLT of Markov (AR(1)) sequences and Toeplitz covariances | 257 | 269 | 12 |
| P05.C03 | SVD, Eckart-Young optimality and PCA as a matrix transform | 269 | 281 | 12 |
| P05.C04 | Further KLT closed forms and SVD-based transforms | 281 | 294 | 13 |
| P05.C05 | More AR(1) eigenvalue tables, determinant identity and eigenvalue iteration rates | 294 | 301 | 7 |
| P05.C06 | Pseudo-inverse, regularisation, principal angles and the limits of decorrelation | 301 | 308 | 7 |
| P05.C07 | Standard matrix-norm facts and effective rank for SVD-based transforms | 308 | 310 | 2 |
| **P06** | **ICA, NMF AND SPARSE-CODING TRANSFORMS: DEFINITIONS, IDENTIFIABILITY AND UNIQUENESS** | 310 | 370 | 60 |
| P06.C01 | Independent component analysis (linear model x = A*s) | 310 | 325 | 15 |
| P06.C02 | Nonnegative matrix factorisation (V ~ W*H) | 325 | 341 | 16 |
| P06.C03 | Sparse coding, dictionaries and compressed-sensing transforms | 341 | 355 | 14 |
| P06.C04 | Kurtosis values, negentropy approximation and measured behaviour of ICA, NMF and sparse recovery | 355 | 366 | 11 |
| P06.C05 | Coherence of standard sparsifying pairs and the FastICA decorrelation step | 366 | 370 | 4 |
| **P07** | **EIGENSTRUCTURE OF TOEPLITZ, HANKEL, CIRCULANT AND HILBERT MATRICES: SZEGO THEOREMS AND GRAY'S CIRCULANT APPROXIMATION** | 370 | 435 | 65 |
| P07.C01 | Definitions and structure | 370 | 387 | 17 |
| P07.C02 | Szego theorems and their discrete consequences | 387 | 402 | 15 |
| P07.C03 | Hilbert matrix and Cauchy-type Hankel matrices | 402 | 409 | 7 |
| P07.C04 | Exact Hankel determinants, circulant and Laplacian examples, Hilbert eigenvalues and prediction error | 409 | 420 | 11 |
| P07.C05 | Toeplitz operator theory behind the discrete statements (Wiener-Hopf, Nehari, Avram-Parter) | 420 | 427 | 7 |
| P07.C06 | Structured Toeplitz/circulant algebra beyond one dimension, and Hankel-based Prony methods | 427 | 432 | 5 |
| P07.C07 | Two more exact Toeplitz and Hankel determinants | 432 | 434 | 2 |
| P07.C08 | Hadamard bound for Toeplitz sections | 434 | 435 | 1 |
| **P08** | **DISCRETE ZAK AND WEIL-BREZIN TRANSFORMS** | 435 | 460 | 25 |
| P08.C01 | Finite Zak transform on Z_N with N = K*L | 435 | 445 | 10 |
| P08.C02 | Zak transform and Gabor systems at critical sampling (finite case) | 445 | 450 | 5 |
| P08.C03 | Continuous Zak (Weil-Brezin) transform and the Balian-Low obstruction | 450 | 456 | 6 |
| P08.C04 | Zak transform of unit shifts and unit modulations (full Heisenberg action on the Zak domain) | 456 | 460 | 4 |
| **P09** | **SLEPIAN (DPSS) SEQUENCES: EIGENSTRUCTURE, CONCENTRATION TABLES, MULTITAPER AND PROLATE LINK** | 460 | 512 | 52 |
| P09.C01 | Definition and algebraic structure | 460 | 485 | 25 |
| P09.C02 | Prolate spheroidal wave functions and the continuous link | 485 | 490 | 5 |
| P09.C03 | Multitaper estimation with Slepian tapers (Thomson 1982) | 490 | 498 | 8 |
| P09.C04 | Small DPSS tables, vector entries and a prolate cross-check | 498 | 506 | 8 |
| P09.C05 | Additional DPSS tables and the Szego view of the prolate spectrum | 506 | 511 | 5 |
| P09.C06 | Trace identities of the prolate spectrum | 511 | 512 | 1 |
| **P10** | **DISCRETE ORTHOGONAL POLYNOMIAL TRANSFORMS: GRAM-CHEBYSHEV, KRAWTCHOUK, CHARLIER, MEIXNER, HAHN, AND GAUSS-NODE TRANSFORMS** | 512 | 609 | 97 |
| P10.C01 | General theory of transforms on a finite node set | 512 | 525 | 13 |
| P10.C02 | Gram (discrete Chebyshev) polynomials on x = 0..N-1 | 525 | 540 | 15 |
| P10.C03 | Krawtchouk polynomials and the binomial (Hamming-weight) transform | 540 | 554 | 14 |
| P10.C04 | Charlier polynomials and the Poisson law | 554 | 561 | 7 |
| P10.C05 | Meixner polynomials (discrete Laguerre) | 561 | 567 | 6 |
| P10.C06 | Hahn, dual Hahn and Racah polynomials | 567 | 576 | 9 |
| P10.C07 | Discrete transforms at Gauss nodes (Legendre, Hermite, Laguerre) | 576 | 584 | 8 |
| P10.C08 | Explicit small tables, special values and duality for the discrete polynomial families | 584 | 598 | 14 |
| P10.C09 | Rodrigues formulas and moment descriptors for the discrete families | 598 | 604 | 6 |
| P10.C10 | Transforms of other members of a family, and the Savitzky-Golay noise gain | 604 | 608 | 4 |
| P10.C11 | Recurrence coefficients of the Gram polynomials and orthogonal-moment bookkeeping | 608 | 609 | 1 |
| **P11** | **FALLBACK AND APPROXIMATION METHODS: DISCRETE HANKEL, MELLIN AND DATA-ADAPTIVE TRANSFORMS** | 609 | 689 | 80 |
| P11.C01 | Diagnosis and method selection when no exact discrete transform applies | 609 | 622 | 13 |
| P11.C02 | Randomised and sketched low-rank approximation with measured error | 622 | 634 | 12 |
| P11.C03 | Incremental, streaming and distributed PCA/SVD | 634 | 640 | 6 |
| P11.C04 | Krylov and spectral-transform eigensolvers for dominant eigenpairs of covariance and Toeplitz matrices | 640 | 652 | 12 |
| P11.C05 | Fast Hankel, Bessel and special-function transforms | 652 | 663 | 11 |
| P11.C06 | Fast and stable orthogonal-polynomial transforms | 663 | 671 | 8 |
| P11.C07 | Stable zeros of Bessel functions and error laws | 671 | 678 | 7 |
| P11.C08 | Certification and error control | 678 | 685 | 7 |
| P11.C09 | Approximation by simpler functions and cross-references | 685 | 689 | 4 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `discrete-hankel-mellin-kl-transforms.md`, 918 lines, SHA-256 `9c8c589c748a51b5ae19c37edfc98b739ff3e63960ad156cef46f631b23502f0` |
| Table rows parsed | 82 |
| Rule lines parsed | 607 |
| **Leaves emitted below** | **689** |
| Source pipe-lines accounted for | 127 = 82 rows + 607 rule rows + 12 header rows + 12 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 689 of 689 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — QUASI-DISCRETE HANKEL TRANSFORM AND BESSEL-ZERO GRIDS  (leaves 0..44)


#### P01.C01 Hankel convention and truncation to a disk  (leaves 0..6, 7 leaves)

> Scope: Exhaustive catalog of discrete Hankel, Mellin and data-adaptive transforms and their inverses: the quasi-discrete Hankel transform on Bessel-zero grids (matrix, exact cases nu = +-1/2, measured orthogonality defect and accuracy, Hankel sampling theorem, Parseval weights), tables of zeros of J_nu and J_nu' with Fourier-Bessel and Dini series coefficients and norms, Ogata quadrature and FFTLog on logarithmic grids (Hamilton's parameters q and k0*r0, low-ringing condition, bias, wrap-around, unitary case, measured errors), the discrete Mellin transform by logarithmic resampling with exact Poisson aliasing, Mellin convolution on grids, Fourier-Mellin (log-polar) invariants and discrete scale/rotation registration, the discrete Karhunen-Loeve transform (derivation, optimality theorem, closed-form eigenstructure of AR(1) and Kac-Murdock-Szego matrices, DCT as asymptotic KLT), PCA and SVD transforms with Eckart-Young optimality, ICA, NMF and sparse-coding transforms with their identifiability and uniqueness statements, eigenstructure of Toeplitz, Hankel, circulant and Hilbert matrices with Szego theorems and Gray's circulant approximation, the discrete Zak and Weil-Brezin transforms, Slepian (DPSS) sequences with the tridiagonal commuting matrix, eigenvalue concentration tables, multitaper facts and the prolate spheroidal link, the discrete orthogonal polynomial transforms (Gram-Chebyshev, Krawtchouk, Charlier, Meixner, Hahn: weights, recurrences, norms, duality, fast and stable evaluation), and a part of advanced fallback and approximation methods (randomized, incremental and streaming SVD/PCA with error bounds, Nystrom and sketching, Lanczos and block Krylov, fast Hankel and special-function transforms, fast orthogonal-polynomial transforms, stable large-order Bessel zeros).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `03233e6d` | `Rule` | `Hankel pair used in this catalog` | `F(k) = integral(0..inf) f(r)*J_nu(k*r)*r dr and f(r) = integral(0..inf) F(k)*J_nu(k*r)*k dk for nu > -1 (self-reciprocal, no 2*pi factor); Plancherel: integral(0..inf) abs(f)**2 r dr = integral(0..inf) abs(F)**2 k dk` |
| 1 | `a12eedc1` | `Rule` | `Two-dimensional link` | `for f(x,y) = f(r)*e**(i*nu*theta) the 2D Fourier transform with kernel e**(-i*k.x) is 2*pi*(-i)**nu*e**(i*nu*phi)*F(k) with F the order-nu transform above (nu = 0: F_2D(k) = 2*pi*F(k)); with the 2*pi*rho convention F_GSG(rho) = 2*pi*F(2*pi*rho)` |
| 2 | `2b3064e8` | `Rule` | `Fourier-Bessel coefficients are Hankel samples` | `if f is supported in [0, R] and f(r) = sum_(m>=1) c_m*J_nu(j_(nu,m)*r/R) then F(j_(nu,m)/R) = (R**2/2)*J_(nu+1)(j_(nu,m))**2*c_m (exact, from the orthogonality integral of J_nu on the zero grid)` |
| 3 | `a1a8ce68` | `Rule` | `Fourier-Bessel Parseval (exact)` | `for f supported in [0, R], integral(0..R) f(r)**2 r dr = (2/R**2)*sum_(m>=1) F(j_(nu,m)/R)**2/J_(nu+1)(j_(nu,m))**2; for f(r) = exp(-r**2/2), R = 8, nu = 0 and 40 terms: (2/R**2)*sum F**2/J_1**2 = 0.5000000000000001 versus integral exp(-r**2) r dr = 1/2 (verified)` |
| 4 | `bb484746` | `Rule` | `Weights of the Parseval identity: w_m = 2/(R**2*J_(nu+1)(j_(nu,m))**2)` | `pi*k_m/R as m -> inf because J_(nu+1)(j_(nu,m))**2 ~ 2/(pi*j_(nu,m)); the zero grid k_m = j_(nu,m)/R has spacing -> pi/R, so sum w_m*G(k_m) is a radial Riemann sum for integral G(k) k dk` |
| 5 | `23285af4` | `Rule` | `Hankel sampling theorem (verified)` | `if F(k) = 0 for k > K (and f is the order-nu transform of F) then f(r) = sum_(m>=1) f(j_(nu,m)/K)*2*j_(nu,m)*J_nu(K*r)/(J_(nu+1)(j_(nu,m))*(j_(nu,m)**2 - K**2*r**2)); test nu = 0, K = 1, f = 2*J_2(r)/r**2 (F = 1 - k**2): r = 0.7 exact 0.239947, partial sums 5/10/30 terms 0.239783/0.239924/0.239946; r = 2.3 exact 0.156489, 0.156479/0.156488/0.1564894` |
| 6 | `e9b6ab6a` | `Rule` | `Hankel sampling nodes: the nodes are j_(nu,m)/K (nonuniform, spacing` | `pi/K) so a Hankel-bandlimited function is determined by samples on the zero grid; the Shannon case nu = +-1/2 recovers uniform sampling with spacing pi/K of the sine/cosine transforms (nu = 1/2: nodes m*pi/K)` |


#### P01.C02 Quasi-discrete Hankel transform (Guizar-Sicairos and Gutierrez-Vega 2004; Yu, Zhang and others for the symmetric form)  (leaves 7..25, 19 leaves)

| ord | key | kind | expression | max abs(T**2 - I) (QDHT matrix computed with 60-digit Bessel evaluation) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 7 | `6d29fe8d` | `Rule` | `QDHT grids` | `r_m = j_(nu,m)*R/S and k_m = j_(nu,m)/R for m = 1..N with S = j_(nu,N+1) (nu > -1); the outer radius R and the cutoff k_max = S/R are linked, so R*k_max = S = j_(nu,N+1) ~ (N + nu/2 + 3/4)*pi` |
| 8 | `825b4165` | `Rule` | `QDHT matrix` | `T_mn = 2*J_nu(j_(nu,m)*j_(nu,n)/S)/(S*abs(J_(nu+1)(j_(nu,m)))*abs(J_(nu+1)(j_(nu,n)))), m, n = 1..N; T is exactly symmetric (T = T**T) for every nu > -1 (verified, entries equal to the last bit)` |
| 9 | `c0e73947` | `Rule` | `QDHT forward transform` | `F(k_m) = (R**2/S)*abs(J_(nu+1)(j_(nu,m)))*sum_(n=1..N) T_mn*f(r_n)/abs(J_(nu+1)(j_(nu,n))) (approximation to the order-nu Hankel transform of a function supported in [0, R] and bandlimited to k_max)` |
| 10 | `dad657cc` | `Rule` | `QDHT inverse transform` | `f(r_m)/abs(J_(nu+1)(j_(nu,m))) = (S/R**2)*sum_n T_mn*F(k_n)/abs(J_(nu+1)(j_(nu,n))); the same matrix T serves both directions (symmetric and involutory up to a measured defect)` |
| 11 | `bf9eb39c` | `Rule` | `Derivation` | `f on [0, R] = sum_n c_n*J_nu(j_(nu,n)*r/R) with c_n = 2*F(k_n)/(R**2*J_(nu+1)(j_(nu,n))**2); evaluating at r_m = j_(nu,m)*R/S gives f(r_m) = sum_n c_n*J_nu(j_(nu,m)*j_(nu,n)/S), truncated at n = N because F(k) is assumed zero beyond k_N+1 = S/R` |
| 12 | `4c00c0a5` | `Rule` | `Exact case nu = 1/2 (verified to 1e-15)` | `T_mn = sqrt(2/(N+1))*sin(pi*m*n/(N+1)), the orthonormal DST-I, with r_m = m*R/(N+1) and k_m = m*pi/R; T**2 = I exactly, so the QDHT of order 1/2 is the sine transform pair on a uniform grid (see the DST catalog)` |
| 13 | `2fba85b2` | `Rule` | `Exact case nu = -1/2 (verified to 1e-15)` | `T_mn = sqrt(2/(N+1/2))*cos(pi*(m - 1/2)*(n - 1/2)/(N + 1/2)), the orthonormal cosine transform with half-integer shifts and denominator N + 1/2 (DCT-VIII form in the real trigonometric catalog), nodes r_m = (m - 1/2)*R/(N + 1/2); T**2 = I exactly` |
| 14 | `3be7b4ef` | `Rule` | `Explicit matrix N = 3, nu = 0 (S = j_(0,4) = 11.791534439)` | `T has rows (0.592049, 0.679211, 0.433762), (0.679211, -0.130842, -0.722185), (0.433762, -0.722185, 0.538788); eigenvalues 0.9999999988, 0.9999954324, -0.9999998011 (computed)` |
| 15 | `cb5cef0c` | `Rule` | `Orthogonality is exact only for nu = +-1/2` | `for other orders T is symmetric with eigenvalues close to +-1 but T**2 differs from I; this corrects the common statement that the QDHT matrix is exactly its own inverse` |
| 16 | `c7e66c43` | `Rule` | `Accuracy law (measured)` | `the error is below the neglected spectral tail F(S/R) = exp(-(S/R)**2/2), with S/R = 3.437, 5.007, 6.578, 8.149 and F(S/R) = 2.7e-3, 3.6e-6, 4.0e-10, 3.8e-15 for nu = 0 and N = 8, 12, 16, 20 (measured errors 7.3e-4, 5.0e-7, 3.0e-11, 3.3e-16: ratios 0.27, 0.14, 0.075 and roundoff-limited at N = 20)` |
| 17 | `aa9b69ad` | `Rule` | `Grid geometry` | `the nodes r_m = j_(nu,m)*R/S are asymptotically uniform with spacing pi*R/S = pi/k_max (the Nyquist spacing of the bandlimit k_max = S/R), the first node r_1 = j_(nu,1)*R/S is positive so r = 0 is never a node` |
| 18 | `f2b178e2` | `Rule` | `Aliasing statement` | `values of F above k_max are folded into the transform because the matrix assumes a finite Fourier-Bessel series; unlike the DFT the folding is not periodic but is controlled by the decay of the Bessel coefficients (algebraic m**(-1/2) if f(R) != 0, m**(-5/2) if f(R) = 0 smooth)` |
| 19 | `68887f58` | `Rule` | `Cost` | `O(N**2) per transform with a precomputed N x N matrix (one matrix-vector product), storage N**2; for nu = +-1/2 the matrix is a DST/DCT and costs O(N log N), and for general nu only asymptotics-based approximations (Townsend) or the log-grid FFTLog give subquadratic cost, see the fallback part` |
| | | | **Orthogonality defect of T** | |
| 20 | `d61352f1` | `Row` | `nu = 0, N = 4 / 8 / 16` | `3.89e-6 / 7.20e-7 / 1.08e-7` |
| 21 | `e25ecce0` | `Row` | `nu = 1, N = 4 / 8 / 16` | `9.05e-6 / 1.85e-6 / 2.97e-7` |
| 22 | `f4e41677` | `Row` | `nu = 2, N = 4 / 8 / 16` | `3.63e-5 / 8.01e-6 / 1.37e-6` |
| 23 | `ff39ca7f` | `Row` | `nu = 1/2 and nu = -1/2, N = 4 / 8 / 16` | `below 1e-15 (exact orthogonality)` |
| | | | **Accuracy versus N (spectral convergence, f(R) = 3e-14)** | |
| 24 | `ea5726cd` | `Row` | `nu = 0, N = 8 / 12 / 16 / 20` | `7.3e-4 / 5.0e-7 / 3.0e-11 / 3.3e-16` |
| 25 | `4c5c2918` | `Row` | `nu = 1, N = 8 / 12 / 16 / 20` | `1.4e-3 / 9.6e-7 / 5.4e-11 / 2.4e-15` |


#### P01.C03 Other discrete Hankel matrices and variants  (leaves 26..31, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 26 | `b166794b` | `Rule` | `Baddour-Chouinard discrete Hankel transform (2015)` | `uses the discrete orthogonality of J_nu on the zero grid with S = j_(nu,N) and a non-symmetric matrix Y_mn = (2/j_(nu,N))*J_nu(j_(nu,m)*j_(nu,n)/j_(nu,N))/J_(nu+1)(j_(nu,n))**2; rescaling the rows and columns by abs(J_(nu+1)(j_(nu,m))) gives a symmetric matrix of the same form as the QDHT T (with S = j_(nu,N))` |
| 27 | `88c4e05d` | `Rule` | `Radial convolution on the QDHT grid` | `for order 0 the 2D convolution of radial functions f and g has Hankel transform 2*pi*F*G (continuous statement); on the grid apply the forward QDHT to f and g, multiply pointwise, divide by 1/(2*pi) factors as needed and apply the inverse QDHT, which is accurate only to the QDHT accuracy` |
| 28 | `222818ec` | `Rule` | `Radial derivative and Laplacian in the QDHT domain` | `the radial Laplacian (1/r) d/dr (r d/dr) - nu**2/r**2 acts as multiplication by -k_m**2 on the Fourier-Bessel coefficients, so the radial Laplacian on the QDHT grid is approximated by the matrix T*diag(-k_m**2)*T up to the same scalings as the transform (used for beam propagation and axisymmetric Helmholtz solves)` |
| 29 | `3a9c559d` | `Rule` | `Free-space propagation of an axisymmetric field` | `Fresnel/angular-spectrum propagation over distance z multiplies F(k_m) by exp(-i*z*k_m**2/(2*k0)) (paraxial) or exp(i*z*sqrt(k0**2 - k_m**2)) (angular spectrum), with the QDHT in place of the 2D FFT (O(N**2) versus O(N**2 log N) on the full Cartesian grid)` |
| 30 | `443e4799` | `Rule` | `Hankel transform of non-integer order` | `the QDHT is defined for every nu > -1 (the zero grid exists), whereas the 2D Fourier route needs nu integer; for nu = 1/2 and nu = -1/2 the spherical-Bessel (3D radial) transforms reduce to DST/DCT-type transforms of r*f(r)` |
| 31 | `cbef7460` | `Rule` | `Three-dimensional radial transform` | `for f(r) in 3D, F(k) = (4*pi/k)*integral f(r)*sin(k*r)*r dr, i.e. 4*pi times a DST-I of r*f(r) divided by k (the nu = 1/2 QDHT), exactly on the grid r_m = m*R/(N+1), k_m = m*pi/R` |


#### P01.C04 QDHT node tables, extra exact matrices and further accuracy measurements  (leaves 32..39, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 32 | `6277a3c6` | `Rule` | `Nodes for nu = 0, N = 4, R = 1 (S = j_(0,5) = 14.930918)` | `r_m = 0.161063, 0.369708, 0.579584, 0.789739 and k_m = 2.40483, 5.52008, 8.65373, 11.7915 (computed)` |
| 33 | `a7dbf8ad` | `Rule` | `Nodes for nu = 0, N = 8, R = 1 (S = j_(0,9) = 27.493479): r_m = 0.0874689, 0.200778, 0.314756, 0.428885, 0.543071, 0.657285, 0.771515, 0.885754 and k_m = 2.40483, 5.52008, 8.65373, 11.7915, 14.9309, 18.0711, 21.2116, 24.3525 (computed; spacing` | `pi*R/S = 0.1143 = pi/k_max)` |
| 34 | `a12542f0` | `Rule` | `Explicit sine case nu = 1/2, N = 3` | `T = [[0.5, 0.707107, 0.5], [0.707107, 0, -0.707107], [0.5, -0.707107, 0.5]] (the orthonormal DST-I of size 3, T**2 = I exactly)` |
| 35 | `430e3d69` | `Rule` | `Explicit cosine-type case nu = -1/2, N = 2` | `T = [[0.850651, 0.525731], [0.525731, -0.850651]] with entries sqrt((5 + sqrt(5))/10) and sqrt((5 - sqrt(5))/10) (golden-ratio numbers), T = T**T and T**2 = I exactly (verified)` |
| 36 | `93901d92` | `Rule` | `Smoothness limits the QDHT` | `for the cusp-like function f = exp(-r) with F(k) = (1 + k**2)**(-3/2) and R = 20 the maximum error is 8.0e-2, 1.4e-2, 4.7e-3 for N = 12, 24, 36 (k_max = 1.85, 3.73, 5.62), about 0.75 of the neglected value F(k_max) = 1.1e-1, 1.7e-2, 5.4e-3; the relative error at the smallest node k_1 is 4.6e-2, 6.9e-3, 2.2e-3 (computed), algebraic convergence O(N**-2) instead of spectral` |
| 37 | `94e2e184` | `Rule` | `Order-2 Gaussian-type pair (computed)` | `f = r**2*exp(-r**2/2) with F = k**2*exp(-k**2/2), R = 8 gives max errors 2.7e-3, 1.9e-6, 1.0e-10 for N = 8, 12, 16, the same spectral convergence as nu = 0 and nu = 1` |
| 38 | `77936e31` | `Rule` | `Accuracy rule of thumb` | `a smooth function with Gaussian tails needs N about R*k_max/pi - nu/2 - 3/4 nodes where exp(-k_max**2/2) is below the tolerance (N = 16 for 1e-10 on the Gaussian pairs with R = 8), whereas a function with an algebraic spectral tail k**(-a) gives only error ~ N**(1 - a)` |
| 39 | `fd31abf6` | `Rule` | `Discrete Hankel transform of a radial array as a 2D FFT replacement` | `the 2D FFT of an N_x x N_x image costs O(N_x**2 log N_x) while a radial problem with N radial nodes costs O(N**2) per QDHT, with N about N_x/2 nodes, so the QDHT is cheaper by the factor log N_x*N_x**2/N**2 = O(4*log N_x) for the same radial resolution and stores only N**2 matrix entries` |


#### P01.C05 Smallest QDHT matrices and d-dimensional radial transforms  (leaves 40..44, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 40 | `d0279945` | `Rule` | `Two-node QDHT matrices (computed, N = 2; every T is symmetric)` | `nu = 0: S = 8.653728, T = [[0.764417, 0.644720], [0.644720, -0.764409]], max abs(T**2 - I) = 1.4e-5; nu = 1: S = 10.173468, T = [[0.665747, 0.746182], [0.746182, -0.665764]], 3.0e-5; nu = 2: S = 11.619841, T = [[0.609259, 0.792991], [0.792991, -0.609327]], 1.1e-4; nu = 3/2: S = 10.904122, T = [[0.634228, 0.773157], [0.773157, -0.634269]], 6.9e-5` |
| 41 | `0c46b0c6` | `Rule` | `Eigenvalues of the two-node matrices` | `+1.000000 and -0.999992 (nu = 0), +1.000000 and -1.000018 (nu = 1), +1.000002 and -1.000070 (nu = 2), +1.000001 and -1.000042 (nu = 3/2): T is always a near-reflection with one eigenvalue +1 and one -1 up to the orthogonality defect, which grows with nu at fixed N` |
| 42 | `99c2dafc` | `Rule` | `Isotropic Fourier transform in d dimensions through the Hankel transform` | `for f(x) = f(r) the d-dimensional Fourier transform is F(k) = (2*pi)**(d/2)*k**(1 - d/2)*integral(0..inf) f(r)*J_(d/2 - 1)(k*r)*r**(d/2) dr; with mu = d/2 - 1 and A(r) = r**(mu + 1)*f(r) this is F(k) = (2*pi)**(d/2)*k**(-mu - 1)*A~(k), where A~(k) = integral A(r)*J_mu(k*r)*k dr is the transform in the FFTLog convention (verified: f = exp(-r**2/2) gives A~ = k**(mu+1)*exp(-k**2/2) and F = (2*pi)**(d/2)*exp(-k**2/2); d = 2: mu = 0, d = 3: mu = 1/2, d = 4: mu = 1)` |
| 43 | `444b1f6c` | `Rule` | `Dimension and order` | `the Fourier transforms of radial functions need order mu = 0 (d = 2), 1/2 (d = 3, sine transform of r*f), 1 (d = 4), 3/2 (d = 5), and half-integer orders are the odd dimensions where J_mu is elementary, so odd-dimensional radial transforms reduce to DST-type or derivative-of-DST computations` |
| 44 | `bb84bb82` | `Rule` | `Spherical Hankel transform (3D radial, angular momentum l)` | `the transform with kernel j_l(k*r) = sqrt(pi/(2*k*r))*J_(l+1/2)(k*r) is an order mu = l + 1/2 Hankel transform of sqrt(r)*f(r); for l = 0 it is the sine transform 4*pi*integral f(r)*sin(k*r)/(k*r)*r**2 dr, the DST-I case of the QDHT` |


### Part P02 — ZEROS OF BESSEL FUNCTIONS, FOURIER-BESSEL AND DINI SERIES  (leaves 45..122)


#### P02.C01 Structure and asymptotics of the zeros of J_nu  (leaves 45..77, 33 leaves)

| ord | key | kind | expression | first eight values, 10 decimals (computed with 50-digit Newton refinement) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 45 | `85e6586b` | `Rule` | `Zeros of J_nu` | `for nu > -1 all zeros of J_nu are real and simple, symmetric about the origin; j_(nu,m) denotes the m-th positive zero (m = 1, 2, ...) and the first zero satisfies j_(nu,1) > nu (j_(0,1) = 2.404825557695773)` |
| 46 | `d91619fd` | `Rule` | `Interlacing` | `j_(nu,m) < j_(nu+1,m) < j_(nu,m+1) for nu > -1 (verified for nu = 0 versus 1, m = 1..7), and j_(nu,m) increases with nu for every m` |
| 47 | `a30f63db` | `Rule` | `Spacing of zeros: j_(nu,m+1) - j_(nu,m)` | `pi as m -> inf, from below when abs(nu) < 1/2 (nu = 0: 3.11525, 3.13365, 3.13781, 3.13938, ...) and from above when abs(nu) > 1/2 (nu = 1: 3.18388, 3.15788, 3.15022, ...; nu = 2: 3.28162, 3.20260, ...); for nu = +-1/2 the spacing is exactly pi` |
| 48 | `ce894f7c` | `Rule` | `Closed forms` | `j_(1/2,m) = m*pi and j_(-1/2,m) = (m - 1/2)*pi (verified to 1e-30); J_(1/2)(x) = sqrt(2/(pi*x))*sin(x), J_(-1/2)(x) = sqrt(2/(pi*x))*cos(x); j_(3/2,m) are the positive roots of tan(x) = x` |
| 49 | `5371e6c8` | `Rule` | `McMahon expansion (DLMF 10.21.19, verified against Newton-refined zeros)` | `j_(nu,m) ~ beta - (mu - 1)/(8*beta) - 4*(mu - 1)*(7*mu - 31)/(3*(8*beta)**3) - 32*(mu - 1)*(83*mu**2 - 982*mu + 3779)/(15*(8*beta)**5) - ... with beta = (m + nu/2 - 1/4)*pi and mu = 4*nu**2; accurate for m >> nu` |
| 50 | `d938f1e0` | `Rule` | `Rayleigh sums (verified by 200000-term sums with McMahon tail)` | `sum_(m>=1) 1/j_(nu,m)**2 = 1/(4*(nu + 1)) and sum_(m>=1) 1/j_(nu,m)**4 = 1/(16*(nu + 1)**2*(nu + 2)) for nu > -1; nu = 0: 1/4 and 1/32; nu = 1: 1/8 and 1/192; nu = 2: 1/12 and 1/576` |
| 51 | `dd57f050` | `Rule` | `Hadamard product` | `J_nu(z) = ((z/2)**nu/Gamma(nu + 1))*prod_(m>=1) (1 - z**2/j_(nu,m)**2) for nu > -1; the Rayleigh sums are its logarithmic-derivative expansion at z = 0` |
| 52 | `9f9d2a4e` | `Rule` | `Derivative at a zero` | `J_nu'(j_(nu,m)) = -J_(nu+1)(j_(nu,m)) = J_(nu-1)(j_(nu,m)) (verified to 1e-35 for nu = 0, 1, 2); the sign of J_(nu+1)(j_(nu,m)) is (-1)**(m+1) for nu > -1` |
| 53 | `c02266de` | `Rule` | `Large-m size of the weights` | `J_(nu+1)(j_(nu,m))**2 ~ 2/(pi*j_(nu,m)) so the Fourier-Bessel norms behave like those of sine series with the frequency j_(nu,m) (nu = 0, m = 6: J_1**2 = 0.035243 versus 2/(pi*j) = 0.035229)` |
| 54 | `0f20c3b7` | `Rule` | `Counting function: the m-th zero is ~ (m + nu/2 - 1/4)*pi, so the number of zeros of J_nu in (0, x] is the integer part of x/pi - nu/2 + 1/4 + O(1/x) as x` | `inf, which fixes the space-bandwidth number N = S/pi - nu/2 - 3/4 + O(1/S) of the QDHT with S = j_(nu,N+1)` |
| 55 | `b96768d9` | `Rule` | `Zeros of the derivative` | `j_(nu,m)' denotes the m-th positive zero of J_nu'(x) (nu > -1, m >= 1, for nu = 0 it is j_(1,m)); one has nu < j_(nu,1)' < j_(nu,1) for nu > 0 and j_(nu,m)' < j_(nu,m) < j_(nu,m+1)'` |
| 56 | `f1377396` | `Rule` | `McMahon for derivative zeros (verified, nu = 1, 2, 3, m = 2, 4, 6)` | `j_(nu,m)' ~ beta' - (mu + 3)/(8*beta') - 4*(7*mu**2 + 82*mu - 9)/(3*(8*beta')**3) - ... with beta' = (m + nu/2 - 3/4)*pi; errors with 1 / 2 / 3 terms for nu = 1, m = 4: 7.5e-2 / 7.0e-4 / 8.8e-6` |
| 57 | `79cb84c5` | `Rule` | `Olver expansion for the first zero (DLMF 10.21.32, verified)` | `j_(nu,1) ~ nu + 1.8557571*nu**(1/3) + 1.033150*nu**(-1/3) - 0.00397*nu**(-1) - 0.0908*nu**(-5/3) + 0.043*nu**(-7/3); errors after 3 / 6 terms: nu = 2: 2.2e-2 / 4.4e-4; nu = 10: 2.2e-3 / 1.1e-6; nu = 50: 2.1e-4 / 2.9e-8` |
| | | | **Zeros of J_nu (m = 1..8)** | |
| 58 | `f159bc28` | `Row` | `j_(0,m)` | `2.4048255577, 5.5200781103, 8.6537279129, 11.7915344390, 14.9309177085, 18.0710639679, 21.2116366299, 24.3524715307` |
| 59 | `076d2c65` | `Row` | `j_(1,m)` | `3.8317059702, 7.0155866698, 10.1734681351, 13.3236919363, 16.4706300509, 19.6158585105, 22.7600843806, 25.9036720876` |
| 60 | `a1bc048e` | `Row` | `j_(2,m)` | `5.1356223018, 8.4172441404, 11.6198411721, 14.7959517824, 17.9598194950, 21.1169970530, 24.2701123136, 27.4205735500` |
| 61 | `38a914d3` | `Row` | `j_(3,m)` | `6.3801618959, 9.7610231300, 13.0152007217, 16.2234661603, 19.4094152264, 22.5827295931, 25.7481666993, 28.9083507809` |
| 62 | `54e8178c` | `Row` | `j_(10,1), j_(20,1), j_(50,1)` | `14.475500686555, 25.417140814073, 57.116899160119` |
| | | | **Zeros of J_nu' (m = 1..6)** | |
| 63 | `b7ded5f6` | `Row` | `j_(0,m)' = j_(1,m)` | `3.8317059702, 7.0155866698, 10.1734681351, 13.3236919363, 16.4706300509, 19.6158585105` |
| 64 | `f2dcabe6` | `Row` | `j_(1,m)'` | `1.8411837813, 5.3314427735, 8.5363163663, 11.7060049026, 14.8635886339, 18.0155278627` |
| 65 | `43fb560b` | `Row` | `j_(2,m)'` | `3.0542369282, 6.7061331942, 9.9694678231, 13.1703708560, 16.3475223183, 19.5129127825` |
| 66 | `262bfc1c` | `Row` | `j_(3,m)'` | `4.2011889412, 8.0152365984, 11.3459243107, 14.5858482862, 17.7887478661, 20.9724769365` |
| | | | **Weights at the zeros (m = 1..6)** | |
| 67 | `cfe2e23d` | `Row` | `J_1(j_(0,m))` | `0.5191474973, -0.3402648066, 0.2714522999, -0.2324598314, 0.2065464331, -0.1877288030` |
| 68 | `ee751b01` | `Row` | `J_2(j_(1,m))` | `0.4027593957, -0.3001157525, 0.2497048771, -0.2183594072, 0.1964653715, -0.1800633753` |
| 69 | `c8765718` | `Row` | `2/J_1(j_(0,m))**2` | `7.42076137, 17.27411994, 27.14206863, 37.01128459, 46.88075496, 56.75030154` |
| 70 | `a2cee4bc` | `Row` | `2/J_2(j_(1,m))**2` | `12.32930609, 22.20508362, 32.07568547, 41.94557790, 51.81529418, 61.68495069` |
| | | | **McMahon error table** | |
| 71 | `db74d460` | `Row` | `nu = 0, m = 1` | `4.9e-2, 4.4e-3, 1.8e-3, 1.6e-3` |
| 72 | `df74daac` | `Row` | `nu = 0, m = 5` | `8.4e-3, 2.4e-5, 3.2e-7, 1.0e-8` |
| 73 | `c8ea39f0` | `Row` | `nu = 0, m = 10` | `4.1e-3, 2.8e-6, 9.1e-9, 7.1e-11` |
| 74 | `81924c9b` | `Row` | `nu = 1, m = 5` | `2.3e-2, 5.0e-6, 1.8e-7, 4.9e-9` |
| 75 | `300bc066` | `Row` | `nu = 2, m = 10` | `5.6e-2, 8.2e-5, 2.1e-7, 7.1e-10` |
| 76 | `d36a32ab` | `Row` | `nu = 10, m = 1` | `3.6, 0.83, 0.34, 0.17 (the expansion is useless for m <= nu)` |
| 77 | `6b2daa01` | `Row` | `nu = 10, m = 10` | `1.1, 3.1e-2, 1.7e-3, 1.2e-4` |


#### P02.C02 Fourier-Bessel (Dirichlet) series on (0, R) in discrete form  (leaves 78..88, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 78 | `44091229` | `Rule` | `Fourier-Bessel series` | `f(r) = sum_(m>=1) c_m*J_nu(j_(nu,m)*r/R) on (0, R) with c_m = (2/(R**2*J_(nu+1)(j_(nu,m))**2))*integral(0..R) f(r)*J_nu(j_(nu,m)*r/R)*r dr (nu > -1); the functions J_nu(j_(nu,m)*r/R) are orthogonal in L2((0, R), r dr) and complete` |
| 79 | `1640e292` | `Rule` | `Orthogonality relation` | `integral(0..1) J_nu(j_(nu,m)*r)*J_nu(j_(nu,n)*r)*r dr = (1/2)*J_(nu+1)(j_(nu,m))**2*delta_mn (nu > -1)` |
| 80 | `56024be5` | `Rule` | `Coefficients of r**nu` | `integral(0..1) r**(nu+1)*J_nu(j*r) dr = J_(nu+1)(j)/j gives c_m = 2/(j_(nu,m)*J_(nu+1)(j_(nu,m))) for f(r) = r**nu on (0, 1) (nu = 0: f = 1, verified: c_1..c_4 = 1.60197470, -1.06479926, 0.85139919, -0.72964524)` |
| 81 | `414b12c4` | `Rule` | `Coefficients of r**nu*(1 - r**2)` | `by Sonine's integral c_m = 8*(nu + 1)/(j_(nu,m)**3*J_(nu+1)(j_(nu,m))); nu = 0 verified by 60-point Gauss-Legendre quadrature: c_1..c_4 = 1.10802226, -0.13977751, 0.04547647, -0.02099090` |
| 82 | `3c4eb266` | `Rule` | `Decay of coefficients` | `c_m = O(m**(-1/2)) for f(R) != 0 (the series converges slowly and the value at r = R is 0, a Gibbs-type endpoint effect), O(m**(-5/2)) if f(R) = 0 and f is smooth with f'(R) != 0, faster with more boundary compatibility; nonzero f(0) is fine for nu = 0` |
| 83 | `ed284dea` | `Rule` | `Convergence theorem` | `for f piecewise smooth with integral abs(f)*sqrt(r) dr finite the series converges to (f(r+) + f(r-))/2 on (0, R) (Hankel's expansion theorem, nu >= -1/2), and uniformly on compact subsets where f is continuous` |
| 84 | `c146a79a` | `Rule` | `Discrete Fourier-Bessel transform (DFBT)` | `c_m approximated by quadrature on r_n = j_(nu,n)*R/S, i.e. the QDHT with the weights 2/(S*J_(nu+1)(j_(nu,n))**2) (see the QDHT part); the exact statement is the relation F(k_m) = (R**2/2)*J_(nu+1)(j_(nu,m))**2*c_m` |
| 85 | `03519761` | `Rule` | `Special orders` | `nu = 1/2 gives the Fourier sine series on (0, R) with frequencies m*pi/R (J_(1/2)(m*pi*r/R)*sqrt(r) ~ sin); nu = -1/2 gives the cosine series with frequencies (m - 1/2)*pi/R; nu = 3/2 corresponds to the radial 3D problem with tan(x) = x eigenvalues` |
| 86 | `1dbd9dd9` | `Rule` | `Eigenfunction origin` | `J_nu(j_(nu,m)*r/R) solves r**2 u'' + r u' + (lambda*r**2 - nu**2) u = 0 with u(0) bounded and u(R) = 0; lambda_m = (j_(nu,m)/R)**2 are the Dirichlet eigenvalues of the radial Laplacian (drum membrane modes for nu = integer)` |
| 87 | `e275964d` | `Rule` | `Drum eigenvalue counting` | `the Dirichlet eigenvalues of the unit disk are (j_(nu,m))**2 with multiplicity 1 for nu = 0 and 2 for nu >= 1 (sine and cosine angular factors); the lowest are j_(0,1)**2 = 5.7832, j_(1,1)**2 = 14.682 (twice), j_(2,1)**2 = 26.375 (twice), j_(0,2)**2 = 30.471 (computed)` |
| 88 | `684915db` | `Rule` | `Parseval for Fourier-Bessel` | `integral(0..R) f**2 r dr = (R**2/2)*sum_m c_m**2*J_(nu+1)(j_(nu,m))**2 (verified in the Hankel form in the QDHT part)` |


#### P02.C03 Dini series, Neumann series and Robin boundary conditions  (leaves 89..96, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 89 | `d251ce19` | `Rule` | `Dini series (Robin)` | `f(r) = sum_m d_m*J_nu(kappa_m*r/R) where kappa_m are the positive roots of kappa*J_nu'(kappa) + H*J_nu(kappa) = 0 (H a real constant); orthogonality of J_nu(kappa_m*r/R) in L2((0, R), r dr) holds because the problem is self-adjoint` |
| 90 | `947f8131` | `Rule` | `Dini norm` | `integral(0..1) J_nu(kappa*r)**2*r dr = (1/2)*(J_nu'(kappa)**2 + (1 - nu**2/kappa**2)*J_nu(kappa)**2); coefficients d_m = integral f*J_nu(kappa_m r) r dr divided by that norm (verified for nu = 0, H = 1: orthogonality of the first four roots to 1e-12 and the norm formula to 1e-11)` |
| 91 | `bcd9bf92` | `Rule` | `Dini roots for nu = 0, H = 1, R = 1 (verified)` | `J_0(kappa) = kappa*J_1(kappa) at kappa = 1.2557837118, 4.0794777108, 7.1557991746, 10.2709853619` |
| 92 | `a5ad9ed8` | `Rule` | `Root counting for Dini series` | `if H + nu > 0 all roots are real and positive and the series is complete; if H + nu = 0 the root kappa = 0 must be adjoined with the eigenfunction r**nu (norm R**(2*nu+2)/(2*nu+2), the limit of J_nu(kappa*r)/kappa**nu; nu = 0 gives the constant function with norm 1/2 at R = 1); if H + nu < 0 there is one purely imaginary pair of roots and a modified-Bessel (I_nu) eigenfunction in the expansion` |
| 93 | `e3ece780` | `Rule` | `Neumann series (H = 0)` | `kappa_m = j_(nu,m)'; norm (1/2)*(1 - nu**2/kappa_m**2)*J_nu(kappa_m)**2; for nu = 0 the root kappa = 0 (constant function, norm 1/2, coefficient 2*integral f r dr) must be added; nu = 0 norms (1/2)*J_0(j_(1,m))**2 = 0.08110757, 0.04503473, 0.03117626, 0.02384042 for m = 1..4 (verified)` |
| 94 | `7fdc3c5e` | `Rule` | `Limit H -> inf recovers the Dirichlet roots j_(nu,m), H = 0 recovers the Neumann roots j_(nu,m)'; for H > 0 and nu > 0 the m-th Dini root lies in (j_(nu,m)', j_(nu,m)); for nu = 0 it lies in (j_(1,m-1), j_(0,m)) with j_(1,0) = 0 (H = 1` | `1.2558 in (0, 2.4048), 4.0795 in (3.8317, 5.5201))` |
| 95 | `959df609` | `Rule` | `Dini series for the radial heat equation with convective boundary` | `u(r, t) = sum_m d_m*J_0(kappa_m*r/R)*exp(-alpha*kappa_m**2*t/R**2) where kappa_m*J_1(kappa_m) = Bi*J_0(kappa_m) with the Biot number Bi = H (nu = 0, Bi = 1: the roots above)` |
| 96 | `08dfbc8a` | `Rule` | `Zero tables as a discrete grid` | `the exact discrete orthogonality needed by the QDHT (sum over n of weights times J_nu products) is the finite-N version of the orthogonality relation above and holds exactly only for nu = +-1/2, where it is the DST/DCT orthogonality` |


#### P02.C04 Further zeros, partial fractions and Bessel identities used by the discrete transforms  (leaves 97..107, 11 leaves)

| ord | key | kind | expression | first six values, 10 digits (computed with 130-digit arithmetic) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 97 | `f479b331` | `Rule` | `Basic Bessel identities used above` | `J_(nu-1)(x) + J_(nu+1)(x) = (2*nu/x)*J_nu(x), J_(nu-1)(x) - J_(nu+1)(x) = 2*J_nu'(x), (x**nu*J_nu)' = x**nu*J_(nu-1), (x**(-nu)*J_nu)' = -x**(-nu)*J_(nu+1); at a zero of J_nu these give J_nu' = J_(nu-1) = -J_(nu+1)` |
| 98 | `91cd4937` | `Rule` | `Wronskian of Bessel functions` | `J_nu(x)*Y_nu'(x) - J_nu'(x)*Y_nu(x) = 2/(pi*x) (verified at x = 1, nu = 0: -J_0*Y_1 + Y_0*J_1 = 0.6366197724 = 2/pi to 1e-16); it fixes the weights w_k = Y_nu/J_(nu+1) of the Ogata formula and the phase derivative of the modulus-phase form below` |
| 99 | `5b1ef52b` | `Rule` | `Lommel integral (verified, nu = 0, a = 2, b = 3: 0.1055386701 both ways): integral(0..1) x*J_nu(a*x)*J_nu(b*x) dx = (b*J_nu(a)*J_nu'(b) - a*J_nu'(a)*J_nu(b))/(a**2 - b**2); with a = j_(nu,m) it gives the sampling-series kernel above, and a = b` | `j_(nu,m) the norm J_(nu+1)(j_(nu,m))**2/2` |
| 100 | `7c4c66cd` | `Rule` | `Partial-fraction (Mittag-Leffler) form` | `J_(nu+1)(x)/J_nu(x) = 2*x*sum_(m>=1) 1/(j_(nu,m)**2 - x**2) for x not a zero (verified numerically at x = 1: nu = 0 gives 0.5750809 against 0.5750799 from the partial sum with McMahon tail, nu = 1 gives 0.2611143 against 0.2611132), the Hadamard product differentiated logarithmically` |
| 101 | `87f314ff` | `Rule` | `Fourier-Bessel coefficients of r**2 (nu = 0, verified by 60-point quadrature to 8 digits)` | `c_m = 2*(j_(0,m)**2 - 4)/(j_(0,m)**3*J_1(j_(0,m))), c_1..c_4 = 0.49395244, -0.92502175, 0.80592272, -0.70865434` |
| 102 | `771115fe` | `Rule` | `Zeros j_(nu,1) for nu = 0..10 (computed)` | `2.404825558, 3.831705970, 5.135622302, 6.380161896, 7.588342435, 8.771483816, 9.936109524, 11.08637002, 12.22509226, 13.35430048, 14.47550069` |
| 103 | `120ab827` | `Rule` | `Zeros of J_(3/2) (positive roots of tan(x) = x, verified to 1e-100)` | `4.493409458, 7.725251837, 10.90412166, 14.06619391 and of J_(5/2): 5.763459197, 9.095011330, 12.32294097, 15.51460301; these give the Fourier-Bessel grids of 3D radial problems (spherical Bessel j_1 and j_2 zeros)` |
| 104 | `39aa4df9` | `Rule` | `Radial symmetric problems` | `the m-th eigenvalue of the unit disc with Dirichlet condition and angular order n is j_(n,m)**2, so the Weyl count N(lambda) ~ (area/(4*pi))*lambda - (perimeter/(4*pi))*sqrt(lambda) = lambda/4 - sqrt(lambda)/2 (unit disc) counts eigenvalues below lambda, consistent with the zero counting law above` |
| 105 | `17effccd` | `Rule` | `Nicholson modulus-phase form` | `with M_nu(x)**2 = J_nu(x)**2 + Y_nu(x)**2 and theta_nu = arctan(Y_nu/J_nu), the Wronskian gives theta_nu'(x) = 2/(pi*x*M_nu(x)**2) > 0, and the positive zeros of J_nu are the solutions of theta_nu(x) = (m - 1/2)*pi (mod the branch), a monotone phase function that makes zero finding a one-dimensional monotone root problem (see the fallback part)` |
| | | | **Higher orders** | |
| 106 | `4816d85c` | `Row` | `j_(4,m)` | `7.588342435, 11.06470949, 14.37253667, 17.61596605, 20.82693296, 24.01901952` |
| 107 | `d0b4f969` | `Row` | `j_(5,m)` | `8.771483816, 12.33860420, 15.70017408, 18.98013388, 22.21779990, 25.43034115` |


#### P02.C05 More Fourier-Bessel coefficient tables, Dini roots, the H = nu identity and Zernike polynomials  (leaves 108..114, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 108 | `f598577a` | `Rule` | `Fourier-Bessel coefficients for nu = 1 (verified by 60-point quadrature to 8 digits)` | `f = r gives c_m = 2/(j_(1,m)*J_2(j_(1,m))) = 1.29596162, -0.94989852, 0.78728856, -0.68743795 (m = 1..4) and f = r*(1 - r**2) gives c_m = 16/(j_(1,m)**3*J_2(j_(1,m))) = 0.70615132, -0.15439712, 0.06085354, -0.03097949, confirming the general formulas 2/(j*J_(nu+1)) and 8*(nu + 1)/(j**3*J_(nu+1))` |
| 109 | `987df896` | `Rule` | `Dini roots for nu = 0 (computed to 8 digits, R = 1)` | `H = 0.5: 0.94077056, 3.95937119, 7.08638085, 10.22245840; H = 2: 1.59944921, 4.29095846, 7.28838891, 10.36583110; H = 5: 1.98981471, 4.71314229, 7.61770771, 10.62230030; they increase with H toward the Dirichlet zeros j_(0,m) = 2.4048, 5.5201, 8.6537, 11.7915 and decrease toward the Neumann roots 0, 3.8317, 7.0156, 10.1735` |
| 110 | `efe86f2e` | `Rule` | `Special Robin values` | `for H = nu the Dini condition kappa*J_nu'(kappa) + nu*J_nu(kappa) = kappa*J_(nu-1)(kappa) = 0 has the roots j_(nu-1,m), and for H = -nu it equals -kappa*J_(nu+1)(kappa) so the roots are kappa = 0 (with the eigenfunction r**nu) and j_(nu+1,m) (verified for nu = 1, H = 1: the computed Dini roots 2.40482556, 5.52007811, 8.65372791, 11.79153444 equal j_(0,m); for nu = 1, H = 3 the roots are 2.94960074, 5.84113176, 8.87272897, 11.95614462)` |
| 111 | `5d35f82b` | `Rule` | `Zernike radial polynomials` | `R_n^m(rho) = sum_(k=0..(n-m)/2) (-1)**k*(n - k)!/(k!*((n+m)/2 - k)!*((n-m)/2 - k)!)*rho**(n - 2*k) for n - m even and nonnegative, with R_2^0 = 2*rho**2 - 1, R_3^1 = 3*rho**3 - 2*rho, R_4^0 = 6*rho**4 - 6*rho**2 + 1 and R_n^m(1) = 1 (verified)` |
| 112 | `f0ee1297` | `Rule` | `Zernike orthogonality (verified by 60-point quadrature to 1e-16 and norm values 0.1666667, 0.125, 0.1, 0.1)` | `integral(0..1) R_n^m(rho)*R_(n')^m(rho)*rho d rho = delta_(nn')/(2*(n + 1)); R_n^m(rho) = (-1)**((n-m)/2)*rho**m*P_((n-m)/2)^((m,0))(1 - 2*rho**2) (Jacobi polynomials, verified exactly for seven pairs (n, m)), the orthogonal basis of the unit disc with the area weight` |
| 113 | `f90a54a3` | `Rule` | `Hankel transform of Zernike radial polynomials (verified numerically for (n, m) = (2, 0), (3, 1), (4, 0), (4, 2) at k = 3 to 10 digits)` | `integral(0..1) R_n^m(rho)*J_m(k*rho)*rho d rho = (-1)**((n-m)/2)*J_(n+1)(k)/k, which makes Zernike moments of a disc-supported image closed-form Fourier-Bessel quantities and connects the Zernike transform with the Fourier-Bessel basis` |
| 114 | `ad57ccbe` | `Rule` | `Discrete Zernike transform` | `the pixel-sum moments A_nm = ((n + 1)/pi)*sum over pixels of f(x, y)*R_n^m(rho)*exp(-i*m*theta)*dA are only approximately orthogonal; exact discrete orthogonality for polynomials of bounded degree follows from a product rule with Gauss-Jacobi nodes in t = rho**2 (weight t**m on [0, 1], exact up to degree 2*K - 1 for K nodes) and equispaced angles` |


#### P02.C06 Zeros of Y_nu, extrema of J_nu and the ordering of Bessel zeros  (leaves 115..118, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 115 | `f9ac4d69` | `Rule` | `Zeros of Y_0 (computed)` | `0.89357697, 3.95767842, 7.08605106, 10.22234504; the zeros of Y_nu interlace those of J_nu in the order y_(nu,m) < j_(nu,m) < y_(nu,m+1) (nu = 0: 0.8936 < 2.4048 < 3.9577 < 5.5201 < 7.0861 < 8.6537) as required by Sturm separation for the two independent solutions` |
| 116 | `2ae3ec7b` | `Rule` | `Extrema of J_0 at the zeros of J_1 (computed)` | `J_0(j_(1,m)) = -0.40275940, 0.30011575, -0.24970488, 0.21835941 for m = 1..4; since J_0 + J_2 = (2/x)*J_1 vanishes there, J_0(j_(1,m)) = -J_2(j_(1,m)), matching the signed row of J_2(j_(1,m)) in the weight table` |
| 117 | `adcc9cc8` | `Rule` | `Sturm comparison for the spacing of zeros` | `u = sqrt(x)*J_nu solves u'' + (1 - (nu**2 - 1/4)/x**2)*u = 0, whose frequency is below 1 when abs(nu) > 1/2 and above 1 when abs(nu) < 1/2, so consecutive zeros are more than pi apart for abs(nu) > 1/2 and less than pi apart for abs(nu) < 1/2 (as in the spacing numbers above), with exactly pi for nu = +-1/2` |
| 118 | `ba2599a7` | `Rule` | `Interlacing with derivative zeros` | `between two consecutive zeros of J_nu there is exactly one zero of J_nu' (j_(nu,m)' < j_(nu,m) < j_(nu,m+1)' < j_(nu,m+1)), which is why the Neumann and Dirichlet Fourier-Bessel grids alternate` |


#### P02.C07 Parseval and Rayleigh sums, and the four-node QDHT matrix  (leaves 119..121, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 119 | `73fafca7` | `Rule` | `Parseval gives the Rayleigh sums` | `for f = r**nu on (0, 1) the Fourier-Bessel Parseval identity (1/2)*sum_m c_m**2*J_(nu+1)(j_(nu,m))**2 with c_m = 2/(j_(nu,m)*J_(nu+1)(j_(nu,m))) equals 2*sum_m 1/j_(nu,m)**2 and must equal integral(0..1) r**(2*nu+1) dr = 1/(2*nu + 2), which is exactly sum_m j_(nu,m)**(-2) = 1/(4*(nu + 1)) (consistent with the verified sums; nu = 1/2 gives sum 1/(m*pi)**2 = 1/6, verified)` |
| 120 | `fb1e5455` | `Rule` | `Sixth Rayleigh sum from f = 1 - r**2 (nu = 0)` | `(1/2)*sum_m (8/(j_m**3*J_1))**2*J_1**2 = 32*sum_m j_(0,m)**(-6) must equal integral(0..1) (1 - r**2)**2*r dr = 1/6, so sum_m j_(0,m)**(-6) = 1/192 (verified numerically: 0.005208333333333331 versus 1/192 = 0.005208333333333333)` |
| 121 | `ab63463d` | `Rule` | `Four-node QDHT matrix (nu = 0, N = 4, S = j_(0,5) = 14.930918, computed, symmetric)` | `rows (0.478540, 0.615682, 0.541995, 0.313331), (0.615682, 0.231861, -0.464096, -0.593119), (0.541995, -0.464096, -0.313549, 0.626531), (0.313331, -0.593119, 0.626531, -0.396848); eigenvalues 0.99999999999, 0.99999980, -0.99999721, -0.99999999638 (a near-involution with two +1 and two -1)` |


#### P02.C08 Counting Zernike moments  (leaves 122..122, 1 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 122 | `08c9bd42` | `Rule` | `Number of Zernike polynomials` | `the pairs (n, m) with 0 <= n <= N, abs(m) <= n and n - abs(m) even number (N + 1)*(N + 2)/2 (verified N = 2: 6, N = 3: 10), the basis size of a degree-N expansion on the disc` |


### Part P03 — OGATA QUADRATURE, FFTLOG AND HANKEL TRANSFORMS ON LOGARITHMIC GRIDS  (leaves 123..180)


#### P03.C01 Ogata double-exponential quadrature for Hankel integrals (Ogata 2005)  (leaves 123..132, 10 leaves)

| ord | key | kind | expression | Ogata results (computed with 110-digit Bessel evaluation) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 123 | `559eb3a6` | `Rule` | `Ogata formula (verified)` | `integral(0..inf) f(x)*J_nu(x) dx ~ pi*sum_(k=1..N) w_k*f(x_k)*J_nu(x_k)*psi'(h*xi_k) with xi_k = j_(nu,k)/pi, w_k = Y_nu(pi*xi_k)/J_(nu+1)(pi*xi_k), x_k = pi*psi(h*xi_k)/h, psi(t) = t*tanh((pi/2)*sinh(t)), psi'(t) = tanh((pi/2)*sinh t) + (pi/2)*t*cosh(t)*(1 - tanh((pi/2)*sinh t)**2) (nu > -1)` |
| 124 | `777f01cc` | `Rule` | `Double-exponential map` | `psi(t) = t - 2*t/(1 + exp(pi*sinh t)) (identity, verified), so x_k - j_(nu,k) = -2*j_(nu,k)/(1 + exp(pi*sinh(h*xi_k))): the nodes converge double-exponentially to the Bessel zeros, J_nu(x_k) and the terms decay double-exponentially, and the sum is truncated after N with h*N of order a few units (nu = 0 slow-decay test h*N = 4 in the table below)` |
| 125 | `1b7a18ea` | `Rule` | `Weights for half-integer orders` | `w_k = 1 for nu = 1/2 and nu = -1/2 (Y_(1/2) = -J_(-1/2), Y_(-1/2) = J_(1/2); verified to 1e-30), so the formula reduces to the double-exponential formula of Ooura-Mori type for sine and cosine integrals` |
| 126 | `22315a04` | `Rule` | `Scaling to arbitrary k` | `integral(0..inf) f(r)*J_nu(k*r)*r dr = k**(-2)*integral(0..inf) f(x/k)*x*J_nu(x) dx, hence one quadrature per output k with N evaluations of f; the nodes x_k and the factors w_k*J_nu(x_k)*psi'(h*xi_k) depend only on (nu, h, N) and can be tabulated once (the same idea as precomputed Hankel digital-filter coefficients)` |
| 127 | `ec4dff78` | `Rule` | `Error behaviour` | `the discretisation error decreases faster than any power of h (double-exponential transform of an analytic integrand); on integral x*exp(-x**2/2)*J_0(x) dx = exp(-1/2) the error is 3.0e-3, 3.3e-4, 2.9e-7, 9.4e-12 for h = 1/16, 1/32, 1/64, 1/128 (N = 24)` |
| 128 | `79295d39` | `Rule` | `Cost and limits` | `O(N) evaluations of f and J_nu per output k, O(N) precomputed constants; for f without decay at infinity (1/x) it needs h*N ~ 4 and large-x Bessel evaluations, while for Gaussian-like f only the nodes with x_k below the effective support matter` |
| 129 | `76a5b57c` | `Rule` | `Digital-filter Hankel transforms (Anderson, Johansen-Sorensen, Key)` | `F(k_j) = sum_i f(r_i)*W_(j-i) on a logarithmic grid with tabulated filter weights W (hundreds of points) obtained by the same log-grid convolution principle as FFTLog; accurate to about 1e-6 to 1e-10 for smooth f (recalled, not machine-verified here)` |
| | | | **nu = 0, f = x*exp(-x**2/2), exact exp(-1/2) = 0.606530659712633** | |
| 130 | `902a5603` | `Row` | `h = 1/16, 1/32, 1/64, 1/128 (N = 24)` | `errors 3.0e-3, 3.3e-4, 2.9e-7, 9.4e-12` |
| | | | **nu = 1, f = x**2*exp(-x**2/2), exact exp(-1/2)** | |
| 131 | `96e41c76` | `Row` | `h = 1/16, 1/32, 1/64 (N = 24)` | `errors 1.5e-2, 5.6e-4, 9.8e-7` |
| | | | **nu = 0, f = x/(x**2 + 1), exact K_0(1) = 0.421024438240708** | |
| 132 | `e9ccbf60` | `Row` | `h = 1/8 with N = 32; h = 1/16 with N = 64` | `errors 1.9e-2, 2.0e-4 (f decays only like 1/x)` |


#### P03.C02 FFTLog algorithm for biased Hankel transforms on a logarithmic grid (Talman 1978, Hamilton 2000 appendix B)  (leaves 133..171, 39 leaves)

| ord | key | kind | expression | max error of FFTLog on A = r**(mu+1)*exp(-r**2/2) -> k**(mu+1)*exp(-k**2/2), k in [1e-2, 5], q = 0 (computed); first with k0*r0 = 1, then with the nearest low-ringing value |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 133 | `b2abb0cc` | `Rule` | `Biased Hankel pair (Hamilton eqs. 155-156)` | `a~(k) = integral(0..inf) a(r)*(k*r)**q*J_mu(k*r)*k dr and a(r) = integral(0..inf) a~(k)*(k*r)**(-q)*J_mu(k*r)*r dk; with a = A*r**(-q), a~ = A~*k**q it is equivalent to the unbiased pair A~(k) = integral A(r)*J_mu(k*r)*k dr, A(r) = integral A~(k)*J_mu(k*r)*r dk (order mu any real number > -1)` |
| 134 | `6040b76e` | `Rule` | `Mellin kernel of the Hankel transform` | `U_mu(x) = integral(0..inf) t**x*J_mu(t) dt = 2**x*Gamma((mu + 1 + x)/2)/Gamma((mu + 1 - x)/2), valid (conditionally) for -mu - 1 < Re(x) < 1/2; hence the allowed bias range -mu - 1 < q < 1/2; abs(U_mu(i*y)) = 1 for real y (verified for mu = -1/2, 0, 1/2, 1, 5/2)` |
| 135 | `02109024` | `Rule` | `Logarithmic grid` | `r_n = r0*exp(n*Delta), k_n = k0*exp(n*Delta) for n = -N/2..N/2-1, with period L = N*Delta in ln r and ln k; the data a_n = A(r_n)*r_n**(-q) is treated as one period of a function periodic in ln r (Siegman 1977: with k*r = exp(ln k + ln r) the Hankel transform is a convolution in ln r)` |
| 136 | `55905250` | `Rule` | `FFTLog multiplier` | `u_m = (k0*r0)**(-2*pi*i*m/L)*U_mu(q + 2*pi*i*m/L) for m = -N/2..N/2-1, with u_(-N/2) replaced by its real part when N is even (Hamilton eq. 175); u_(-m) = conj(u_m) so the output is real for real input` |
| 137 | `b64c4aae` | `Rule` | `FFTLog algorithm (five steps)` | `bias a_n = A_n*r_n**(-q); c_m = (1/N)*sum_n a_n*exp(-2*pi*i*m*n/N); multiply c_m*u_m; a~_n = sum_m c_m*u_m*exp(-2*pi*i*m*n/N); unbias A~_n = a~_n*k_n**(-q); cost 2 FFTs of length N plus N complex Gamma evaluations, O(N log N) (implementation verified against the closed-form pairs in the tables below)` |
| 138 | `e607fd7f` | `Rule` | `Exactness` | `FFTLog returns the exact continuous biased Hankel transform of any a(r) that is a trigonometric polynomial of ln r with at most N frequencies (up to machine precision), for arbitrary real order mu; as a pure power law A = r**p with bias q = p only m = 0 contributes and A~(k) = k**(-p)*2**p*Gamma((mu + 1 + p)/2)/Gamma((mu + 1 - p)/2) exactly (verified: mu = 0.7, p = -0.3 and 0.2, N = 64, relative error 1.9e-15 and 7.1e-15 on the whole grid)` |
| 139 | `f3d38f39` | `Rule` | `Inverse FFTLog` | `divide by u_m instead of multiplying (same five steps); with the low-ringing choice below the inverse equals the forward transform with q replaced by -q (Hamilton eq. 185), otherwise they differ only in the Nyquist coefficient m = N/2 for even N` |
| 140 | `81d8ba6d` | `Rule` | `Singular cases` | `the forward transform is singular when mu + 1 + q = 0 (inverse: mu + 1 - q = 0) because u_0 = U_mu(q) has a pole, reflecting a divergence of the continuous transform; FFTLog sets the infinite additive constant to zero and warns; for even N the inverse is also singular if u_(N/2) is purely imaginary (avoided by low ringing)` |
| 141 | `b729a8f9` | `Rule` | `Low-ringing condition (Hamilton eq. 184-186)` | `choose k0*r0 so that u_(N/2) is real, i.e. ln(k0*r0) = (L/(pi*N))*arg U_mu(q + i*pi*N/L) + n*L/N for any integer n (that is, a multiple of one notch Delta = L/N is free); the condition makes the sequence u_m fold smoothly across the period boundary (verified: abs(Im u_(N/2))/abs(u_(N/2)) below 6e-16 for the values in the table)` |
| 142 | `556645ff` | `Rule` | `Symmetry of the low-ringing condition` | `arg U_mu(q + i*y) = arg U_mu(-q + i*y) (conjugation of the Gamma ratio), so the same ln(k0*r0) is low-ringing for the forward transform with bias q and for the inverse with bias -q (verified: mu = 0.3, q = +-0.5 give -0.037688 both)` |
| 143 | `73320783` | `Rule` | `Choosing among the low-ringing values` | `the solutions are spaced by exactly one notch Delta, so some solution lies within Delta/2 of any target ln(k0*r0) (typically 0); FFTLog and scipy.fft.fhtoffset pick the nearest one` |
| 144 | `309b1dc1` | `Rule` | `Shift property (verified to 3e-16): increasing ln(k0*r0) by one notch cyclically shifts the output by one index (A~_n` | `A~_(n-1) in Hamilton's convention); non-integer notch changes interpolate band-limited in ln k` |
| 145 | `1e5d40b7` | `Rule` | `Unitary case` | `for q = 0 and low-ringing k0*r0 the multiplier has abs(u_m) = 1 and u_(-m) = conj(u_m) with u_(N/2) real, so the transform of the sequence is a real orthogonal matrix and an involution; verified N = 32, Delta = 0.25, mu = 0.8: max abs(M**2 - I) = 1.5e-15 and max abs(M**T*M - I) = 1.5e-15, whereas for k0*r0 = 1 (not low-ringing) max abs(M**T*M - I) = 3.1e-2` |
| 146 | `a6927599` | `Rule` | `Orthogonal matrices commute with matrix operations` | `for the unitary low-ringing q = 0 transform, the transform of a product, inverse or eigendecomposition of matrices equals the same operation on the transformed matrices (Hamilton B.6), useful for covariance matrices of power spectra and correlation functions` |
| 147 | `3810f53f` | `Rule` | `Fourier special cases` | `J_(1/2)(x) = sqrt(2/(pi*x))*sin x and J_(-1/2)(x) = sqrt(2/(pi*x))*cos x, so mu = 1/2 gives sine and mu = -1/2 cosine transforms on logarithmic grids; mu = l + 1/2 gives the spherical-Bessel (3D radial) transforms; the order mu may be any real number` |
| 148 | `91ea3e16` | `Rule` | `Wrap-around (aliasing)` | `the periodic ends of the grid fold small-r behaviour into large-r behaviour and vice versa, so A must decay (or be removed by the bias) at both ends of the grid; Hamilton's example: a power spectrum transformed with 96 points over r = 1e-3 to 1e3 h**-1 Mpc disagrees with the 768-point range 1e-6 to 1e6 near both edges (constant 1e-5 versus a negative power law), and an FFT sine transform with 1023 linear points rings at about +-5 percent` |
| 149 | `a882e34a` | `Rule` | `Resolution requirement` | `a_n must be band-limited in ln r to the frequency pi/Delta, so features narrower than a few notches (oscillation like cos(r) up to r_max needs Delta < pi/r_max) are not represented; extending the range with zero padding or with a power-law extrapolation reduces wrap-around at the cost of N` |
| 150 | `b0741ddd` | `Rule` | `Choice of bias q` | `pick q so that a(r) = A(r)*r**(-q) is close to a periodic function of ln r (A power-law at both ends with exponents differing by the bias); measured on A = r*exp(-r**2/2), mu = 0, N = 128, Delta = 0.1 (error on k in [1e-2, 5]): q = 0.4: 7.3e-2, q = 0: 4.3e-4, q = -0.2: 1.6e-4, q = -0.4: 2.2e-3, q = -0.6: 2.8e-2; the bias is not automatically beneficial and must stay inside -mu - 1 < q < 1/2` |
| 151 | `97352b9e` | `Rule` | `Direct logarithmic trapezoid for Hankel integrals` | `A~(k) = Delta*sum_n A(r_n)*J_mu(k*r_n)*r_n**2 (the Jacobian of r = e**s with integrand on a log grid) converges exponentially in 1/Delta for analytic decaying A (Poisson aliasing, see the Mellin part) and costs O(N) per output k; FFTLog is its O(N log N) evaluation for all k in a log grid at once` |
| 152 | `2afb5444` | `Rule` | `scipy.fft.fht (SciPy documentation)` | `computes A(k) = integral a(r)*J_mu(k*r)*k dr (note the integrand k dr, not r dr) of a real periodic logarithmically spaced array a_j = a(r_j), r_j = r_c*exp((j - j_c)*dln) with centre index j_c = (n - 1)/2 (half-integral for even n); outputs on k_j = k_c*exp((j - j_c)*dln); parameters (a, dln, mu, offset = 0.0, bias = 0.0), k_c*r_c = exp(offset) with the default k_c*r_c = 1; ifht inverts; fhtoffset(dln, mu, initial = 0.0, bias = 0) returns the low-ringing offset nearest to initial` |
| 153 | `b3bd0905` | `Rule` | `SciPy bias statement` | `with bias q != 0 the function computes a discrete version of A(k) = integral a_q(r)*(k*r)**q*J_mu(k*r)*k dr with a_q(r) = a(r)*(k*r)**(-q), and biasing helps when a_q is close to a periodic sequence in log r (the equivalent of Hamilton's bias)` |
| 154 | `6aa486f3` | `Rule` | `Hankel transform in the Mellin domain` | `for A~(k) = integral A(r)*J_mu(k*r)*k dr one has M[A~](s) = U_mu(s)*M[A](-s) (Fubini: integral k**s*J_mu(k*r) dk = r**(-s-1)*U_mu(s)), valid for -mu - 1 < Re(s) < 1/2 where M[A](-s) exists; on a log grid this is multiplication by the sampled U_mu in the Fourier variable of ln r, which is the content of FFTLog` |
| 155 | `328322e3` | `Rule` | `Error mechanism seen in the table` | `at range e**+-6.4 the error of the Gaussian family is about 0.26 to 0.30 times r_min**(mu+1) with r_min = e**-6.4 = 1.66e-3 (measured 4.3e-4 for mu = 0, 2.0e-5 for mu = 1/2, 7.7e-7 for mu = 1), the size of the jump of the small-r tail A ~ r**(mu+1) at the period boundary; doubling the logarithmic range to e**+-12.8 removes about five decimal digits for mu = 0, while changing k0*r0 changes the error only by a factor of a few` |
| | | | **Accuracy and wrap-around versus the logarithmic range (r0 = 1, range = exp(+-N*Delta/2))** | |
| 156 | `608862bb` | `Row` | `mu = 0: N = 64, Delta = 0.2 (range e**+-6.4)` | `5.1e-4, 4.1e-4 (ln(k0*r0) = -0.04516 at low ringing)` |
| 157 | `c25da354` | `Row` | `mu = 0: N = 128, Delta = 0.1 (e**+-6.4)` | `5.2e-4, 4.3e-4 (ln(k0*r0) = 0.04748)` |
| 158 | `bec6a19d` | `Row` | `mu = 0: N = 256, Delta = 0.1 (e**+-12.8)` | `7.9e-9, 1.9e-11` |
| 159 | `631920c1` | `Row` | `mu = 1: N = 64, Delta = 0.2` | `2.0e-5, 2.5e-6 (ln(k0*r0) = 0.05282)` |
| 160 | `2337c423` | `Row` | `mu = 1: N = 128, Delta = 0.1` | `7.7e-7, 7.7e-7 (ln(k0*r0) = -0.00302)` |
| 161 | `d3e19f27` | `Row` | `mu = 1: N = 256, Delta = 0.1` | `1.1e-11, 7.6e-12` |
| 162 | `4aef465a` | `Row` | `mu = 1/2: N = 64, Delta = 0.2` | `1.7e-5, 1.7e-5 (ln(k0*r0) = 0.00434)` |
| 163 | `ad5cbbda` | `Row` | `mu = 1/2: N = 128, Delta = 0.1` | `2.0e-5, 2.1e-5 (ln(k0*r0) = -0.02764)` |
| 164 | `71880d6a` | `Row` | `mu = 1/2: N = 256, Delta = 0.1` | `4.2e-11, 2.2e-12` |
| 165 | `0eb0b064` | `Row` | `mu = 1/2 with A = sqrt(r)*exp(-r), exact sqrt(2*k/pi)*k/(1 + k**2), k in [1e-2, 20], N = 256, Delta = 0.1` | `7.5e-9` |
| | | | **Low-ringing values ln(k0*r0) nearest to 0 (computed from the formula, N, Delta, q)** | |
| 166 | `c3c61050` | `Row` | `mu = 0, q = 0, N = 128, Delta = 0.1` | `0.047484` |
| 167 | `7ce1392b` | `Row` | `mu = 1, q = 0, N = 128, Delta = 0.1` | `-0.003023` |
| 168 | `730d553e` | `Row` | `mu = 1/2, q = 0, N = 128, Delta = 0.1` | `-0.027643` |
| 169 | `31f78e40` | `Row` | `mu = 0, q = -0.9, N = 128, Delta = 0.1` | `0.047073` |
| 170 | `45fb4493` | `Row` | `mu = 2, q = 0.3, N = 64, Delta = 0.2` | `-0.053431` |
| 171 | `6120aac2` | `Row` | `mu = 0.3, q = -0.5 and q = +0.5, N = 128, Delta = 0.1` | `-0.037688 for both signs of q` |


#### P03.C03 Additional FFTLog and Ogata measurements  (leaves 172..178, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 172 | `d3089e74` | `Rule` | `FFTLog on half-integer-plus-integer orders (verified, N = 256, Delta = 0.1, low-ringing, q = 0, k in [1e-2, 5]): mu = 3/2: max error 1.9e-11 and mu = 2: 4.6e-11 for A = r**(mu+1)*exp(-r**2/2)` | `k**(mu+1)*exp(-k**2/2)` |
| 173 | `7726ba2d` | `Rule` | `FFTLog cosine transform mu = -1/2 (verified): A = sqrt(r)*exp(-r)` | `A~ = sqrt(2*k/pi)/(1 + k**2), max error 4.7e-7 on k in [1e-2, 20] with N = 256, Delta = 0.1 (the tail A ~ sqrt(r) at small r limits the periodic wrap-around)` |
| 174 | `d6c2f994` | `Rule` | `Sampling spacing at fixed logarithmic range (A = r*exp(-r**2/2), mu = 0, range e**+-12.8, error on k in [1e-2, 5])` | `N = 128 (Delta = 0.2): 5.6e-7; N = 256 (Delta = 0.1): 1.9e-11; N = 512 (Delta = 0.05): 1.9e-11, so Delta must resolve the log-scale structure of A (here Delta <= 0.1) and halving it further changes nothing` |
| 175 | `368945df` | `Rule` | `Bias near the edge of the allowed range (A = r*exp(-r**2/2), mu = 0, N = 256, Delta = 0.1)` | `q = 0.45 gives 5.0e-7 and q = 0.6 (outside -mu - 1 < q < 1/2) gives 1.4e-5, a degradation rather than a failure for rapidly decaying A, because the divergence of the kernel integral only matters when A has a power-law tail` |
| 176 | `72f7f784` | `Rule` | `Ogata nodes (nu = 0, h = 1/16, computed)` | `x_k = pi*psi(h*j_(0,k)/pi)/h differs from the Bessel zero j_(0,k) by -7.08, -0.881, -2.7e-3, -1.9e-6 for k = 10, 20, 32, 40 (double-exponential convergence of the nodes to the zeros), while the first node x_1 = 0.1805 is far below j_(0,1) = 2.405 because psi(t) ~ (pi/2)*t**2 for small t` |
| 177 | `0f50e860` | `Rule` | `Ogata sine form (nu = 1/2, w_k = 1)` | `the formula pi*sum_k f(pi*psi(h*k)/h)*sin(pi*psi(h*k)/h)*psi'(h*k) approximates integral(0..inf) f(x)*sin(x) dx (here xi_k = k because j_(1/2,k) = k*pi), the double-exponential rule for sine integrals` |
| 178 | `33b41204` | `Rule` | `Choice between the three Hankel algorithms` | `the QDHT is the right tool for a function on a finite disc with Gaussian-like tails (spectral accuracy with N ~ 16 to 40, one matrix); FFTLog for a function known on a wide logarithmic range with power-law behaviour and many output points at once (O(N log N)); Ogata for a single output k and an integrand that decays slowly or oscillates (O(N) per k)` |


#### P03.C04 Constant input and symmetry of the unitary FFTLog matrix  (leaves 179..180, 2 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 179 | `b628573d` | `Rule` | `Constant sequences under the unbiased transform` | `since integral(0..inf) J_mu(t) dt = U_mu(0) = 1, the sequence A = 1 is mapped by FFTLog with q = 0 to the constant 1 (verified: mu = 0.7, N = 64, Delta = 0.15, max abs(output - 1) = 4.2e-15), the exact statement that the Hankel transform of the power r**0 with the k dr measure is k**0` |
| 180 | `209e47f9` | `Rule` | `Symmetric matrix` | `for q = 0 and low-ringing k0*r0 the FFTLog matrix is both orthogonal and an involution, hence symmetric, M = M**T = M**(-1) (verified for N = 24, Delta = 0.25, mu = 0.8: max abs(M - M**T) = 1.1e-16), so forward and inverse transforms are the same operator and eigenvectors of M have eigenvalues +-1` |


### Part P04 — DISCRETE MELLIN TRANSFORM, MELLIN CONVOLUTION AND FOURIER-MELLIN INVARIANTS  (leaves 181..238)


#### P04.C01 Discrete Mellin transform by logarithmic resampling (continuous statements in the Mellin catalog are not repeated)  (leaves 181..198, 18 leaves)

| ord | key | kind | expression | log-grid trapezoid value of h*sum e**(s*k*h)*exp(-e**(k*h)) and its error versus Gamma(s) (computed) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 181 | `7a2303b1` | `Rule` | `Mellin as a two-sided Laplace transform` | `M f(s) = integral(0..inf) f(x)*x**(s-1) dx = integral(-inf..inf) f(e**u)*e**(s*u) du; with s = c + i*omega the integral is the Fourier transform of g(u) = f(e**u)*e**(c*u) at -omega, so c must lie in the fundamental strip of f` |
| 182 | `979e6c9a` | `Rule` | `Log-grid discrete Mellin transform (DMT)` | `sample u_k = u0 + k*h, x_k = exp(u_k) = x0*e**(k*h) for k = 0..N-1 and set M_m = h*exp((c + i*omega_m)*u0)*sum_(k=0..N-1) f(x_k)*e**(c*k*h)*exp(2*pi*i*m*k/N) with omega_m = 2*pi*m/(N*h); one FFT of length N gives N samples of M f on the line Re s = c, spacing 2*pi/(N*h)` |
| 183 | `c108954e` | `Rule` | `Inverse DMT (exact for sequences periodic in k)` | `f_k = e**(-c*k*h)*(1/(N*h))*sum_(m=0..N-1) M_m*exp(-(c + i*omega_m)*u0)*exp(-2*pi*i*m*k/N), the inverse of the forward sum above (an ordinary inverse DFT of the rescaled spectrum, then the weight e**(-c*k*h))` |
| 184 | `f755c435` | `Rule` | `Exact aliasing identity (Poisson summation in u, verified)` | `h*sum_(k=-inf..inf) f(e**(k*h))*e**(s*k*h) = sum_(m=-inf..inf) M f(s + 2*pi*i*m/h) whenever the integrand g(u) = f(e**u)*e**(s*u) is smooth and decays so that both sides converge; the log-grid trapezoid sum is therefore the true Mellin transform plus the Mellin transform at the shifted points s + 2*pi*i*m/h, m != 0` |
| 185 | `58bd4f10` | `Rule` | `Alias size for f(x) = exp(-x) (M f = Gamma)` | `the error of the trapezoid is sum_(m != 0) Gamma(s + 2*pi*i*m/h), dominated by 2*Re of the m = 1 term, about 2*abs(Gamma(s + 2*pi*i/h)) ~ exp(-pi**2/h)*(2*pi/h)**(Re(s) - 1/2)*2*sqrt(2*pi), exponentially small in 1/h because Gamma decays like exp(-pi*abs(t)/2) on vertical lines` |
| 186 | `65e366f8` | `Rule` | `Truncation error` | `restricting k to a finite range [0, N-1] drops the tails integral(0..x0) f x**(c-1) dx and integral(x_(N-1)..inf) f x**(c-1) dx, so the strip parameter c is chosen so that f*x**(c-1) decays at both ends (or both tails are subtracted analytically)` |
| 187 | `8b03eb84` | `Rule` | `Resampling from a uniform grid` | `f is usually known on x_j = j*dx; the exponential grid needs interpolation (cubic spline, sinc, Chebyshev or exact local polynomial) whose error must be below the target because the DMT amplifies errors at small x by x**(c-1); oversampling the log grid with h = O(1) already gives the exponential accuracy above, so interpolation dominates the error budget` |
| 188 | `1df8939a` | `Rule` | `Scale as a shift on the grid (verified to 1e-13): sampling f(a*x) with a = e**(j*h) is the cyclic shift f_k` | `f_(k+j) of the log sequence, so \|M_m\| is unchanged and M_m picks up the phase exp(2*pi*i*j*m/N); scale changes that are not multiples of h need interpolation in k` |
| 189 | `9d4c7eff` | `Rule` | `Mellin scale identities used on the grid` | `M[f(a*x)](s) = a**(-s)*M f(s); M[x**b*f(x)](s) = M f(s + b); M[f(1/x)](s) = M f(-s); M[x*f'(x)](s) = -s*M f(s); M[f(x**p)](s) = (1/abs(p))*M f(s/p) for p != 0 (strip rescaled)` |
| 190 | `3e09c59f` | `Rule` | `Scale invariance of the magnitude` | `abs(M[a**c*f(a*x)](c + i*omega)) = abs(M f(c + i*omega)) for a > 0 (the factor abs(a**(-i*omega)) = 1), so the Mellin spectrum on the line Re s = c, with the amplitude factor a**c, is a scale-invariant signature of f` |
| 191 | `124958d1` | `Rule` | `Mellin-Plancherel on a line` | `integral(0..inf) abs(f(x))**2*x**(2*c - 1) dx = (1/(2*pi))*integral(-inf..inf) abs(M f(c + i*omega))**2 d omega; on the grid the log-sequence energy sum_k h*abs(f(x_k))**2*x_k**(2*c) equals (1/(N*h))*sum_m abs(M_m)**2 for periodic sequences (Parseval for the DFT)` |
| 192 | `03b0820b` | `Rule` | `Scale transform (Cohen 1993)` | `D(c) = (1/sqrt(2*pi))*integral(0..inf) f(t)*t**(-1/2)*e**(-i*c*ln t) dt is the Mellin transform on the line Re s = 1/2 normalised to be unitary (energy-preserving) from L2(0, inf) to L2(R); its fast discrete form (Williams-Zalubas) resamples exponentially and applies an FFT; its magnitude is invariant to time scaling (recalled)` |
| | | | **Gamma(2) = 1** | |
| 193 | `453f5484` | `Row` | `h = 2` | `0.8359057386, error 1.6e-1 (alias estimate 2*abs(Gamma(2 + 2*pi*i/h)) = 0.211)` |
| 194 | `483f593d` | `Row` | `h = 1` | `1.0016264048, error 1.6e-3 (alias estimate 4.1e-3)` |
| 195 | `3e92326c` | `Row` | `h = 1/2` | `0.9999994688, error 5.3e-7 (alias estimate 6.0e-7)` |
| | | | **Gamma(1/2 + i) = 0.3006945997 - 0.4249678513*i** | |
| 196 | `453f5484` | `Row` | `h = 2` | `0.3759219663 - 0.3801470144*i, error 8.8e-2` |
| 197 | `483f593d` | `Row` | `h = 1` | `0.3001314896 - 0.4247170489*i, error 6.2e-4` |
| 198 | `3e92326c` | `Row` | `h = 1/2` | `0.3006945997 - 0.4249678513*i (error 3.3e-8)` |


#### P04.C02 Mellin convolution on grids  (leaves 199..207, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 199 | `4aff9755` | `Rule` | `Mellin (multiplicative) convolution` | `(f * g)(x) = integral(0..inf) f(x/y)*g(y) dy/y, commutative, associative and distributive, with M(f * g) = M f * M g on the common strip; it is the group convolution of the multiplicative group (0, inf)` |
| 200 | `b87fc2dd` | `Rule` | `Reduction to ordinary convolution` | `with F(u) = f(e**u)*e**(c*u) and G(u) = g(e**u)*e**(c*u) one has (f * g)(e**u)*e**(c*u) = integral F(u - v)*G(v) dv, so the discrete Mellin convolution is a cyclic convolution of the log-sampled sequences F_k, G_k (weighted by e**(c*k*h)) evaluated with FFTs in O(N log N)` |
| 201 | `d6160b2d` | `Rule` | `Discrete Mellin convolution on a grid` | `(f * g)(x_j) ~ h*sum_k f(x_(j-k))*g(x_k) with x_k = e**(k*h) (trapezoid; the difference of indices is the quotient of arguments); verified for f = g = exp(-x): the exact value at x = 1 is 2*K_0(2) = 0.2277877455 and the sums for h = 1, 1/2, 1/4 give errors 1.9e-5, 7.2e-9 and below 1e-16` |
| 202 | `637590d3` | `Rule` | `Product theorem on the grid (verified)` | `h*sum_k e**(1.5*k*h)*(h*sum_j exp(-e**(k*h)/e**(j*h) - e**(j*h))) with h = 1/4 equals 0.7853981634 = Gamma(3/2)**2 = pi/4 to 1e-12, i.e. M(exp(-x) * exp(-x))(3/2) = Gamma(3/2)**2` |
| 203 | `2e985ab5` | `Rule` | `Mellin correlation (second kind)` | `integral(0..inf) f(x*y)*g(y) dy has Mellin transform M f(s)*M g(1 - s); on the log grid it is a cross-correlation of the log sequences, so scale registration by Mellin correlation reduces to ordinary correlation` |
| 204 | `4c1bbd40` | `Rule` | `Dilation covariance: a linear operator T is a Mellin convolution operator (commutes with all dilations f(x)` | `f(a*x)) iff it is diagonal in the Mellin domain; on the grid the dilation group is the cyclic group of shifts of the log sequence, whose characters are the DFT modes` |
| 205 | `61b1421a` | `Rule` | `Sampling of scale-invariant kernels` | `kernels K(x, y) = k(x/y)/y give dense matrices K_ij = k(x_i/x_j)/x_j on the grid which are Toeplitz in log coordinates (K_ij depends only on i - j after the weights), so products with K cost O(N log N) by FFT, the multiplicative analogue of Toeplitz-by-FFT products` |
| 206 | `25fee70e` | `Rule` | `Hankel transform on the grid as a Mellin correlation` | `A~(k) = integral A(r)*J_mu(k*r)*k dr is a Mellin correlation (second kind) of A with the kernel J_mu, hence an ordinary convolution of the log sequences after reversing the log axis, which is exactly the structure FFTLog exploits (see the FFTLog part)` |
| 207 | `0807b31e` | `Rule` | `Power-law data and Mellin poles: if f ~ x**(-a) as x` | `inf and f ~ x**b as x -> 0 the fundamental strip is -b < Re s < a, so a log-grid DMT is valid only for c inside that strip and the tails dictate the periodic wrap-around error of the grid exactly as for FFTLog` |


#### P04.C03 Fourier-Mellin transform and log-polar registration (discrete)  (leaves 208..218, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 208 | `f91175d0` | `Rule` | `Fourier-Mellin invariant (Casasent-Psaltis, Reddy-Chatterji)` | `for g(x) = f(A*x - t) with A = a*R_alpha (a > 0 scale, R_alpha rotation) the 2D Fourier modulus is abs(G(k)) = a**(-2)*abs(F(R_alpha*k/a)) (translation drops out), so in log-polar coordinates (lambda = ln rho, phi) it satisfies abs(G)(lambda, phi) = a**(-2)*abs(F)(lambda - ln a, phi + alpha)` |
| 209 | `1a39800c` | `Rule` | `Rotation and scale as a translation` | `rotation and scale become a translation (ln a, alpha) of the log-polar modulus; for real images abs(F(-k)) = abs(F(k)) so alpha is determined only modulo pi (180-degree ambiguity), and sampling the half plane phi in [0, pi) suffices` |
| 210 | `4ac0c1d5` | `Rule` | `Registration algorithm` | `(1) window both images; (2) FFT2 and modulus; (3) high-pass emphasis, for example the Reddy-Chatterji filter H(xi, eta) = (1 - X(xi)*X(eta))*(2 - X(xi)*X(eta)) with X(t) = cos(pi*t) on -1/2 <= t <= 1/2 (recalled); (4) resample the modulus on a log-polar grid; (5) phase-correlate to get (ln a, alpha); (6) correct rotation and scale and phase-correlate again for the translation t; cost O(M**2 log M) for M x M images` |
| 211 | `d046b29d` | `Rule` | `Phase correlation (Kuglin-Hines)` | `for g(x) = f(x - t) circularly shifted, ifft(F*conj(G)/abs(F*conj(G))) is exactly the Kronecker delta at t (for nonvanishing spectra); with noise or non-circular shifts the peak is blurred and a window plus a small regulariser is used` |
| 212 | `7b5376a9` | `Rule` | `Log-polar sampling grid` | `rho_j = rho_0*e**(j*Delta), theta_l = 2*pi*l/L (l = 0..L-1); a rotation by a multiple of 2*pi/L is an exact cyclic shift in l, a scaling by e**(i*Delta) a shift in j (not cyclic: the missing rows are lost, so overlap shrinks with the scale); resolution is Delta in ln a and 2*pi/L in alpha` |
| 213 | `287faf5a` | `Rule` | `Scale and rotation resolution` | `with R radial and L angular samples over rho in [rho_min, rho_max] the grid step is Delta = ln(rho_max/rho_min)/(R - 1) in ln a, so a 1 percent scale change needs Delta <= 0.01 or sub-sample peak interpolation; the angular step is 360/L degrees (L = 360 gives 1 degree)` |
| 214 | `921b9099` | `Rule` | `Sub-sample estimation` | `parabola or 1D fits of the correlation peak give subgrid shifts, and frequency-domain fits of the phase of the cross-power spectrum (Foroosh) recover fractional shifts of the log-polar images with error well below one sample for moderate noise` |
| 215 | `8ca5b628` | `Rule` | `Log-polar interpolation error` | `sampling the log-polar grid needs interpolation (bilinear/bicubic/sinc/Lanczos) of the modulus in the Cartesian frequency plane; the near-origin singularity of the log-polar grid (rho_min cutoff) and the corner regions outside the unit disc make this the dominant error source` |
| 216 | `28a66156` | `Rule` | `Log-polar images and ordinary convolution networks` | `a convolution over (ln rho, phi) is equivariant to scalings and rotations of the input image about the origin; the discrete version is exact for cyclic shifts in phi and approximate (boundary loss) in ln rho` |
| 217 | `a1ca387d` | `Rule` | `Mellin-invariant descriptors` | `for a radial profile f(r) the normalised Mellin magnitudes abs(M f(c + i*omega_m))/abs(M f(c)) are scale invariant; with polar angular Fourier coefficients they give the Fourier-Mellin descriptor (rotation invariants from the angular modulus, scale invariants from the radial Mellin modulus), used for shape retrieval` |
| 218 | `6c0079d4` | `Rule` | `Analytic Fourier-Mellin transform (Ghorbel)` | `the Mellin transform with a real part c > 0 of the radial variable in polar coordinates, A_f(m, omega) = (1/2*pi)*integral integral f(r, theta)*r**(c - i*omega)*e**(-i*m*theta) dtheta dr/r, whose modulus is invariant to rotation and scale for suitable c (statement as published, not verified here)` |


#### P04.C04 Multiplicative group transforms (the exactly discrete Mellin analogue)  (leaves 219..223, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 219 | `66c8b671` | `Rule` | `Dirichlet characters as the Mellin transform of (Z/qZ)*` | `for f on the reduced residues mod q define f^(chi) = sum_(a mod q) f(a)*conj(chi(a)) over the phi(q) Dirichlet characters chi; then f(a) = (1/phi(q))*sum_chi f^(chi)*chi(a), and the multiplicative convolution (f * g)(a) = sum_(b*c = a) f(b)*g(c) has transform f^*g^ (verified for q = 7: product theorem to 4e-15, inversion to 7e-16)` |
| 220 | `19eda730` | `Rule` | `Discrete logarithm as logarithmic resampling` | `(Z/qZ)* for prime q is cyclic of order q - 1 with generator g; relabelling a = g**k turns the multiplicative convolution into a cyclic convolution of length q - 1 (an ordinary DFT of the sequence f(g**k)), exactly Rader's reduction and the discrete counterpart of x = e**u` |
| 221 | `ce75a4b6` | `Rule` | `Dirichlet convolution on N` | `(a * b)(n) = sum_(d \| n) a(d)*b(n/d) has Dirichlet series A(s)*B(s) with A(s) = sum a(n)*n**(-s); the Mobius function inverts the constant function under this convolution (mu * 1 = delta_1)` |
| 222 | `3492b366` | `Rule` | `Abel summation (Mellin form of Dirichlet series)` | `sum_(n>=1) a_n*n**(-s) = s*integral(1..inf) A(x)*x**(-s-1) dx with A(x) = sum_(n <= x) a_n, so a Dirichlet series is s times the Mellin transform of the summatory function at -s; for a_n = 1 this is zeta(s) = s*integral floor(x)*x**(-s-1) dx (Re s > 1)` |
| 223 | `1366547e` | `Rule` | `Perron formula (inverse of the above): A(x) = (1/(2*pi*i))*integral(c-i*T..c+i*T) D(s)*x**s/s ds + E(x, T) with c > max(0, abscissa of absolute convergence), D(s) the Dirichlet series, and a truncation error E that tends to 0 as T` | `inf (the exact bound is in Montgomery-Vaughan and not reproduced here); at a jump of A the integral converges to the midpoint value` |


#### P04.C05 Discrete Mellin transforms by FFT, scale estimation, Mellin pairs and character sums  (leaves 224..230, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 224 | `e70303b5` | `Rule` | `FFT-based DMT of exp(-x) (verified)` | `on Re s = 3/2 with h = 1/4, N = 128 samples u_k = -8 + k*h (x from e**-8 to e**24) the transform values M_m = h*exp((c + i*omega_m)*u0)*sum_k f_k*e**(c*k*h)*exp(2*pi*i*m*k/N) agree with Gamma(3/2 + i*omega_m) to 3.4e-6 (e.g. M_0 = 0.88622355 versus 0.88622693, m = 5: 0.583905 + 0.085782i versus 0.583903 + 0.085780i), the error being the neglected small-x tail x0**c/c = e**-12/1.5 = 4.1e-6` |
| 225 | `e5b45579` | `Rule` | `Truncation law for the DMT` | `the lower cutoff x0 = e**u0 removes integral(0..x0) f*x**(s-1) dx ~ f(0)*x0**s/s for f(0) != 0; moving the grid to u0 = -16 or below reduces the error to e**-24/1.5 = 2.5e-11` |
| 226 | `47fdd27c` | `Rule` | `Log-grid trapezoid values of standard Mellin pairs (verified, h = 1/4, x from e**-40 to e**40)` | `exp(-x**2) at s = 1.3: 0.6923975589 versus Gamma(s/2)/2 = 0.6923975510 (difference 7.9e-9, the m = +-1 alias 2*abs(Gamma(s/2 + i*pi/h))/2 ~ 5e-9); 1/(1 + x) at s = 0.4: 3.3032657 versus pi/sin(pi*s) = 3.3032660 (2.7e-7, truncation e**-16/0.4); 1/(1 + x**2) at s = 0.8: 1.651632999597 versus pi/(2*sin(pi*s/2)) with difference 1.4e-14; 1/(1 + x)**2 at s = 0.7: 1.164966623234 versus (1 - s)*pi/sin(pi*s) with difference 9e-13` |
| 227 | `5812455e` | `Rule` | `Scale transform of exp(-t) (verified)` | `D(c) = Gamma(1/2 - i*c)/sqrt(2*pi), abs(D)**2 = 1/(2*cosh(pi*c)) because abs(Gamma(1/2 + i*y))**2 = pi/cosh(pi*y), and integral(-inf..inf) abs(D(c))**2 dc = 1/2 = integral(0..inf) exp(-2*t) dt (numerical sum 0.500000), the unitarity of the scale transform` |
| 228 | `323351be` | `Rule` | `Scale estimation by log-grid cross-correlation (verified, f(x) = x*exp(-x), h = 0.02, 512 samples, parabolic peak interpolation of the cyclic correlation)` | `estimated ln a = 0.40546, 0.69315, 0.21067 for a = 1.5, 2, 1.2345 against the true 0.405465, 0.693147, 0.210666 (error below 1e-5 in all three cases), i.e. scale registration reduces to a shift estimate on the log grid` |
| 229 | `630fb1f4` | `Rule` | `Gauss sums of Dirichlet characters (verified)` | `for every nontrivial character chi modulo a prime q the sum tau(chi) = sum_a chi(a)*exp(2*pi*i*a/q) has abs(tau(chi)) = sqrt(q) (q = 7: 2.645751, q = 11: 3.316625 for all nontrivial characters) and the trivial character gives abs(tau) = 1; the Mellin transform of the additive character on the multiplicative group has constant modulus` |
| 230 | `71df98c9` | `Rule` | `Orthogonality of the multiplicative characters (verified to 1.3e-14, q = 7 and 11)` | `sum_(a mod q) chi_j(a)*conj(chi_k(a)) = phi(q)*delta_jk, the discrete Mellin orthogonality that makes the discrete-logarithm DFT unitary up to the factor sqrt(phi(q))` |


#### P04.C06 Dirichlet convolution identities and arithmetic functions as discrete multiplicative transforms  (leaves 231..235, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 231 | `c497baf2` | `Rule` | `Arithmetic multiplicative convolution identities (verified by brute force for n <= 60)` | `1 * 1 = d(n) (number of divisors), 1 * id = sigma(n) (sum of divisors), mu * 1 = delta_1 (the Mobius function inverts constant sum), phi * 1 = id (Euler's totient sums to n over divisors) and mu * id = phi` |
| 232 | `78083acd` | `Rule` | `Von Mangoldt identity (verified for n <= 60)` | `Lambda * 1 = log n with Lambda(n) = log p when n = p**k and 0 otherwise; it is the Dirichlet-series statement -zeta'(s)/zeta(s) = sum Lambda(n)*n**(-s)` |
| 233 | `7cec1b11` | `Rule` | `Dirichlet series of these functions` | `sum d(n)*n**(-s) = zeta(s)**2, sum sigma(n)*n**(-s) = zeta(s)*zeta(s - 1), sum mu(n)*n**(-s) = 1/zeta(s), sum phi(n)*n**(-s) = zeta(s - 1)/zeta(s) (Re s large enough), each being the multiplicative-transform image of the convolution identities above` |
| 234 | `6c994848` | `Rule` | `Mobius inversion as a discrete inverse Mellin transform` | `if g(n) = sum_(d \| n) f(d) then f(n) = sum_(d \| n) mu(n/d)*g(d); in Dirichlet-series language G(s) = F(s)*zeta(s) and F(s) = G(s)/zeta(s), and the inversion is exact on every finite set closed under divisors (a triangular system of size N)` |
| 235 | `1ddc9582` | `Rule` | `Cost of discrete multiplicative convolution` | `the Dirichlet convolution of two functions on {1, ..., N} costs O(N log N) by enumerating multiples (harmonic-sum count of pairs d*m <= N) versus O(N**2) for all pairs, and the summatory function sum_(n<=x)(f * g)(n) = sum_(d<=y) f(d)*G(x/d) + sum_(m<=x/y) g(m)*F(x/m) - F(y)*G(x/y) (Dirichlet hyperbola method, F and G prefix sums) costs O(sqrt(x)) given the prefix sums` |


#### P04.C07 Log-polar grid design for scale-rotation registration  (leaves 236..238, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 236 | `d3b8480e` | `Rule` | `Equal-aspect log-polar cells` | `with L angular samples the arc length at radius rho is 2*pi*rho/L and the radial step is rho*Delta, so square cells need Delta = 2*pi/L; for L = 360 (one degree) Delta = 0.017453 and covering rho_max/rho_min = 128 needs R = ln(128)/Delta = 278 radial samples (computed)` |
| 237 | `4065c179` | `Rule` | `Resolution and range trade-off` | `the range of detectable scale factors is [exp(-R*Delta/2), exp(R*Delta/2)] around 1 before the correlation window is lost, and the overlap of the two log-polar images shrinks by \|ln a\|/(R*Delta) of the radial extent, so the usable scale range is a fraction of the total log radius` |
| 238 | `85ecfa77` | `Rule` | `Windowing the log-polar images` | `the periodic-in-angle structure makes the angular axis exactly cyclic, while the radial axis is not cyclic, so a window tapering the radial borders (or the low-frequency cutoff rho_min) is applied before phase correlation to prevent the log-scale wrap-around that would appear as a spurious zero-scale-change peak` |


### Part P05 — DISCRETE KARHUNEN-LOEVE TRANSFORM, PCA AND SVD  (leaves 239..309)


#### P05.C01 Definition, derivation and optimality of the discrete KLT  (leaves 239..256, 18 leaves)

| ord | key | kind | expression | eigenvalues and eigenvectors (every formula verified numerically for N = 6 and the quoted residuals) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 239 | `21f87acb` | `Rule` | `Discrete KLT` | `for a zero-mean random vector x in R**N with covariance R = E[x*x**T] = U*Lambda*U**T (U orthogonal, Lambda = diag(lambda_1 >= ... >= lambda_N >= 0)) the KLT is y = U**T*x; the coefficients y_k are uncorrelated with variances lambda_k and the expansion x = sum_k y_k*u_k is exact (Karhunen-Loeve expansion)` |
| 240 | `3180bb00` | `Rule` | `Derivation by Lagrange multipliers` | `the unit vector u maximising the variance E[(u**T*x)**2] = u**T*R*u satisfies R*u = lambda*u, so the maximisers are the eigenvectors of R, successive maxima over the orthogonal complement give the full eigenbasis and the variances lambda_k` |
| 241 | `44095850` | `Rule` | `Energy conservation` | `E[norm(x)**2] = trace(R) = sum_k lambda_k, and the KLT is orthogonal so no energy is created or lost` |
| 242 | `a8343369` | `Rule` | `Truncation optimality theorem (KLT is best for linear approximation)` | `among all orthonormal sets phi_1..phi_m, E[norm(x - sum_(k<=m) <x, phi_k> phi_k)**2] is minimised by phi_k = u_k with minimum value sum_(k>m) lambda_k (Ky Fan inequality: sum_(k<=m) phi_k**T*R*phi_k <= sum_(k<=m) lambda_k); this is the statistical form of the Eckart-Young theorem` |
| 243 | `84502bd2` | `Rule` | `Decorrelation uniqueness` | `if the eigenvalues are distinct the orthogonal matrix that diagonalises R is unique up to a sign of each column and the order, so the KLT is the unique (up to signs) orthogonal transform with uncorrelated outputs; for repeated eigenvalues (white noise: R = sigma**2*I) every orthogonal matrix is a KLT` |
| 244 | `2cd9d71a` | `Rule` | `Gaussian case` | `for Gaussian x the KLT coefficients are independent N(0, lambda_k) variables, so the KLT is the optimal transform for coding (reverse water-filling): rate R(D) = sum_k max(0, (1/2)*log2(lambda_k/theta)) with distortion D = sum_k min(theta, lambda_k) (Kolmogorov)` |
| 245 | `c483064b` | `Rule` | `Coding-gain optimality` | `for orthogonal transforms the high-rate gain AM/GM of the coefficient variances is maximised by the KLT because prod_k sigma_k**2 >= det R with equality iff the transformed covariance is diagonal (Hadamard's determinant inequality), giving G_KLT = ((1/N)*trace(R))/(det R)**(1/N)` |
| 246 | `dc8b1097` | `Rule` | `Sample KLT (PCA)` | `replace R by the sample covariance S = (1/(n-1))*sum_i (x_i - xbar)*(x_i - xbar)**T; the eigenvectors of S are the right singular vectors of the centred data matrix X_c and the eigenvalues of S are sigma_i**2/(n-1) (verified, n = 50, p = 3: 5.8333, 1.1919, 0.0728 both ways)` |
| 247 | `546224eb` | `Rule` | `Finite-sample behaviour: for Gaussian data with distinct population eigenvalues and fixed p, sqrt(n)*(lambda_hat_i - lambda_i) is asymptotically N(0, 2*lambda_i**2) and the eigenvectors are asymptotically Gaussian (Anderson 1963); for p/n` | `gamma > 0 the sample eigenvalues spread over the Marchenko-Pastur interval [sigma**2*(1 - sqrt(gamma))**2, sigma**2*(1 + sqrt(gamma))**2] (white population)` |
| 248 | `805f913a` | `Rule` | `Spiked model threshold (BBP): for a population with one spike ell above noise sigma**2 and p/n` | `gamma the top sample eigenvalue separates from the bulk edge iff ell > sigma**2*(1 + sqrt(gamma)) (Baik-Ben Arous-Peche), below which the sample eigenvector carries no asymptotic information about the spike direction` |
| 249 | `c158a3ce` | `Rule` | `Perturbation of eigenvalues and eigenvectors` | `Weyl: abs(lambda_i(R + E) - lambda_i(R)) <= norm(E)_2; Davis-Kahan sin-theta: the sine of the angle between the top-k invariant subspaces is bounded by norm(E)/delta where delta is the eigengap to the rest of the spectrum (constant depends on the norm used)` |
| 250 | `10510208` | `Rule` | `Probabilistic PCA (Tipping-Bishop)` | `for x = W*z + mu + eps with z ~ N(0, I_k), eps ~ N(0, sigma**2*I) the maximum-likelihood solution is W = U_k*(Lambda_k - sigma**2*I)**(1/2)*Rot with sigma**2 = (1/(p - k))*sum_(i>k) lambda_i, i.e. the PCA subspace with the mean of the discarded eigenvalues as noise level` |
| 251 | `58361725` | `Rule` | `Selection of the dimension` | `cumulative explained variance sum_(i<=k) lambda_i/sum lambda_i, the elbow of the scree plot, parallel analysis against permuted data, and the Marchenko-Pastur edge above are the standard criteria; each is a heuristic or an asymptotic rule rather than a theorem for finite n` |
| | | | **Closed-form KLTs from tridiagonal inverses** | |
| 252 | `6dbba141` | `Row` | `Brownian motion R_ij = min(i, j), i, j = 1..N` | `lambda_k = 1/(4*sin(theta_k/2)**2), theta_k = (2*k - 1)*pi/(2*N + 1), eigenvectors sin(j*theta_k), k = 1..N (max eigenvalue error 1.4e-14, eigenvector residual 8e-15); R^-1 = tridiag(-1, 2, -1) with last diagonal entry 1` |
| 253 | `74403903` | `Row` | `Brownian bridge R_ij = min(i, j) - i*j/(N + 1)` | `lambda_k = 1/(4*sin(k*pi/(2*(N + 1)))**2), eigenvectors sin(j*k*pi/(N + 1)) (the DST-I rows, errors 8.9e-15, 1.9e-15); R^-1 = tridiag(-1, 2, -1)` |
| 254 | `8dcb8fde` | `Row` | `Brownian motion values N = 6` | `17.206857, 1.988157, 0.774719, 0.446215, 0.318864, 0.265188` |
| 255 | `5070625b` | `Row` | `Brownian bridge values N = 6` | `5.048917, 1.327985, 0.643104, 0.408991, 0.307979, 0.263024` |
| 256 | `9b7343e1` | `Row` | `Continuous limit` | `lambda_k(min(i, j))/N**2 -> 1/((k - 1/2)**2*pi**2) (N = 200: 0.4073, 0.04526, 0.01630, 0.00831 versus 0.405285, 0.045032, 0.016211, 0.008271) with eigenfunctions sqrt(2)*sin((k - 1/2)*pi*t) of the Wiener process on [0, 1]` |


#### P05.C02 KLT of Markov (AR(1)) sequences and Toeplitz covariances  (leaves 257..268, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 257 | `d842e269` | `Rule` | `AR(1) covariance R_ij = rho**abs(i - j), abs(rho) < 1` | `eigenvalues lambda_k = (1 - rho**2)/(1 - 2*rho*cos(omega_k) + rho**2) where omega_1 < ... < omega_N are the N roots in (0, pi) of tan(N*omega) = -(1 - rho**2)*sin(omega)/(cos(omega) - 2*rho + rho**2*cos(omega)) (Ray-Driver / Jain; verified for rho = 0.9, 0.5, 0.95, -0.6 and N = 4, 8 against a Jacobi eigensolver: error below 3e-14)` |
| 258 | `e7b1b377` | `Rule` | `AR(1) eigenvectors (verified)` | `the k-th eigenvector (omega ascending, k = 0..N-1) is x_n = sin(omega_k*(n - (N - 1)/2) + (k + 1)*pi/2), n = 0..N-1; for N = 8, rho = 0.9 the roots are 0.151547, 0.449295, 0.815701, 1.197347, 1.583773, 1.972201, 2.361602, 2.751493 with eigenvalues 6.202999, 1.007191, 0.329657, 0.164744, 0.103635, 0.075598, 0.061496, 0.054680` |
| 259 | `88ef997c` | `Rule` | `AR(1) inverse and determinant (verified exactly in rationals for N = 6, rho = 3/5)` | `R**(-1) = (1/(1 - rho**2))*tridiag(-rho, 1 + rho**2, -rho) with corner diagonal entries 1, and det R = (1 - rho**2)**(N - 1)` |
| 260 | `419df1ee` | `Rule` | `AR(1) spectrum bounds` | `all eigenvalues lie in the open interval ((1 - rho)/(1 + rho), (1 + rho)/(1 - rho)), the range of the spectral density S(w) = (1 - rho**2)/(1 - 2*rho*cos w + rho**2) (N = 8, rho = 0.9: 0.0547 to 6.2030 inside 0.0526 to 19; N = 32: 0.0528 and 13.88)` |
| 261 | `48acd5b3` | `Rule` | `AR(1) trace identities (verified): trace R = N and sum_k lambda_k**2 = norm(R)_F**2 = N + 2*sum_(k=1..N-1) (N - k)*rho**(2*k), so (1/N)*sum lambda**2` | `(1 + rho**2)/(1 - rho**2) (N = 8: 4.9563; N = 32: 8.1256; limit 9.5263 for rho = 0.9)` |
| 262 | `b7afad9c` | `Rule` | `AR(1) small cases` | `N = 4: rho = 0.5 gives eigenvalues 2.085582, 1.000000, 0.539418, 0.375000; rho = 0.9 gives 3.526636, 0.309638, 0.102364, 0.061362; N = 6, rho = 0.5: 2.393429, 1.435074, 0.846239, 0.556514, 0.416581, 0.352162 (computed, sums equal N)` |
| 263 | `ea12deaf` | `Rule` | `Truncation MSE of the AR(1) KLT versus DCT-II (verified optimal, N = 8, rho = 0.9, keep m coefficients; the DCT column keeps its m highest-variance rows)` | `m = 1: KLT 1.79700, DCT 1.81449, identity 7; m = 2: 0.78981, 0.80861, 6; m = 3: 0.46015, 0.46250, 5; m = 4: 0.29541, 0.29658, 4; m = 5: 0.19177, 0.19200, 3; m = 6: 0.11618, 0.11628, 2; m = 7: 0.05468, 0.05469, 1 (the KLT value equals the sum of the discarded eigenvalues in every row)` |
| 264 | `62c2dfc1` | `Rule` | `Cumulative KLT energy fractions for N = 8, rho = 0.9 (m = 1..8)` | `0.7754, 0.9013, 0.9425, 0.9631, 0.9760, 0.9855, 0.9932, 1.0000` |
| 265 | `e363a52b` | `Rule` | `Circulant (periodic stationary) covariance` | `R = circ(r_0, ..., r_(N-1)) with r_k = r_(N-k) has eigenvectors the DFT vectors and eigenvalues lambda_j = sum_k r_k*exp(-2*pi*i*j*k/N) = N*samples of the periodised spectrum, so the KLT of a cyclostationary sequence is exactly the (real-form: DCT/DST-split or Hartley) DFT` |
| 266 | `2c9afe79` | `Rule` | `General stationary sequences` | `the exact KLT eigenvectors of a Toeplitz covariance T_N(r) are not trigonometric (for the flat band-limited spectrum they are the DPSS vectors, see the Slepian part); their asymptotic equivalence with the DFT and DCT is the content of the Szego and Gray entries below` |
| 267 | `ca35ca8c` | `Rule` | `KLT of 2D fields` | `for a separable covariance R = R_1 (x) R_2 the KLT is the Kronecker product U_1 (x) U_2 with eigenvalues lambda_i^(1)*lambda_j^(2); for a rotation-invariant covariance on a disc the eigenfunctions factor as g_(m,n)(r)*e**(i*m*theta) (angular Fourier modes exact, radial functions solving a radial integral equation, Bessel functions only for special kernels)` |
| 268 | `9d3d885c` | `Rule` | `Complexity of the KLT` | `forming R costs O(n*p**2), the symmetric eigendecomposition O(p**3) (about 9*p**3 flops with eigenvectors), and applying U costs O(p**2) per vector, versus O(p*log p) for fixed fast transforms, which is why the DCT replaces the KLT in coding` |


#### P05.C03 SVD, Eckart-Young optimality and PCA as a matrix transform  (leaves 269..280, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 269 | `2721a108` | `Rule` | `SVD` | `every A in R**(m x n) factors as A = U*Sigma*V**T with U (m x m) and V (n x n) orthogonal and Sigma = diag(sigma_1 >= ... >= sigma_r > 0, 0, ...) (r = rank A); the singular values are unique, the vectors are unique up to sign for simple nonzero singular values, sigma_i**2 are the eigenvalues of A**T*A and A*A**T` |
| 270 | `1d63a92d` | `Rule` | `PCA transform: with the centred data matrix X_c = U*Sigma*V**T, the scores are Y = X_c*V = U*Sigma (uncorrelated, variances sigma_i**2/(n - 1)), the reconstruction from k components is X_c ~ U_k*Sigma_k*V_k**T, and x-hat = xbar + V_k*y_k for a new sample; the PCA transform is the orthogonal map v` | `V**T*(v - xbar) (the sample KLT)` |
| 271 | `d42e7e84` | `Rule` | `Eckart-Young-Mirsky theorem (verified on a random 9 x 6 matrix)` | `for k < rank A, min over rank(B) <= k of norm(A - B)_F**2 = sum_(i>k) sigma_i**2 and min of norm(A - B)_2 = sigma_(k+1), attained by the truncated SVD A_k = sum_(i<=k) sigma_i*u_i*v_i**T; Mirsky extends the statement to every unitarily invariant norm; 200 random rank-2 competitors never beat A_2` |
| 272 | `7d9a0876` | `Rule` | `Uniqueness of the best rank-k approximation` | `A_k is the unique minimiser in the Frobenius norm iff sigma_k > sigma_(k+1); when sigma_k = sigma_(k+1) any combination of the tied singular directions is a minimiser (the spectral-norm minimiser is never unique unless k = rank A)` |
| 273 | `880c87a6` | `Rule` | `Complexity of the SVD` | `for m >= n the Golub-Reinsch algorithm costs about 4*m**2*n + 8*m*n**2 + 9*n**3 flops for U, Sigma, V and about 4*m*n**2 - (4/3)*n**3 flops for the singular values alone (Golub-Van Loan, recalled); a truncated rank-k SVD of a sparse matrix by Lanczos or randomisation costs O(nnz*k) (see the fallback part)` |
| 274 | `147c911d` | `Rule` | `Whitening transforms` | `for covariance C = U*Lambda*U**T the PCA whitening W = Lambda**(-1/2)*U**T and the symmetric (ZCA/Mahalanobis) whitening Z = U*Lambda**(-1/2)*U**T both give identity covariance (verified, C = [[2, 0.8], [0.8, 1]]); every whitening matrix is Q*W for some orthogonal Q, and ZCA is the one with Q chosen so that Z is symmetric positive definite` |
| 275 | `3adbe085` | `Rule` | `Mahalanobis distance` | `d_M(x, y)**2 = (x - y)**T*C**(-1)*(x - y) = norm(W*(x - y))**2 is the Euclidean distance after PCA or ZCA whitening, and in PCA coordinates it equals sum_i (y_i - z_i)**2/lambda_i` |
| 276 | `041ad0e0` | `Rule` | `Kernel PCA` | `for a kernel matrix K the centred Gram matrix K_c = H*K*H (H = I - (1/n)*1*1**T) has eigenpairs (n*mu_i, v_i); the score of training point j on component i is sqrt(n*mu_i)*v_i[j] (unit-norm feature-space axes), a nonlinear KLT of the feature-space covariance` |
| 277 | `4c52b891` | `Rule` | `Canonical correlation analysis` | `the canonical correlations are the singular values of C_xx**(-1/2)*C_xy*C_yy**(-1/2) (all in [0, 1]) and the canonical directions are C_xx**(-1/2)*(left singular vectors) and C_yy**(-1/2)*(right singular vectors); an SVD-based transform pair` |
| 278 | `5db636e2` | `Rule` | `Higher-order SVD (de Lathauwer-De Moor-Vandewalle)` | `the factor matrices U_n are the left singular vectors of the mode-n unfoldings and the core S = A x_1 U_1**T x_2 ... x_N U_N**T is all-orthogonal with ordered mode-n singular values; truncating to ranks R_n gives norm(A - A-hat)_F**2 <= sum_n sum_(i>R_n) (sigma_i^(n))**2, within a factor sqrt(N) of the best multilinear-rank-(R_1..R_N) approximation` |
| 279 | `129aef58` | `Rule` | `No tensor Eckart-Young` | `the best rank-k CP approximation of a tensor may not exist (the set of rank <= k tensors is not closed, de Silva-Lim), and truncated HOSVD is only quasi-optimal, unlike the matrix case` |
| 280 | `f547cff6` | `Rule` | `Robust PCA (Candes-Li-Ma-Wright)` | `minimising norm(L)_* + lambda*norm(S)_1 subject to L + S = M with lambda = 1/sqrt(max(m, n)) recovers a low-rank L and a sparse S exactly with high probability under incoherence of L and random support of S, with the rank and sparsity bounded by constants times m/log**2(m) and m*n (stated as published)` |


#### P05.C04 Further KLT closed forms and SVD-based transforms  (leaves 281..293, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 281 | `0484baa7` | `Rule` | `MA(1) covariance (verified N = 7, theta = 0.6, error 1.8e-15)` | `R = tridiag(theta, 1 + theta**2, theta) has eigenvalues 1 + theta**2 + 2*theta*cos(k*pi/(N + 1)) with the DST-I vectors sin(j*k*pi/(N + 1)), so the DST-I is the exact KLT of a first-order moving average` |
| 282 | `0320f648` | `Rule` | `Equicorrelation matrix R = (1 - rho)*I + rho*1*1**T (verified N = 6, rho = 0.4)` | `eigenvalues 1 + (N - 1)*rho (eigenvector 1) and 1 - rho with multiplicity N - 1, so the KLT is not unique: any orthonormal basis of the complement of 1 (for example the Helmert basis) is valid, a degenerate case of the uniqueness statement above` |
| 283 | `f850ed5e` | `Rule` | `Two-dimensional KLT in closed form (verified for [[2, 0.8], [0.8, 1]])` | `for [[a, b], [b, c]] the eigenvalues are (a + c)/2 +- sqrt(((a - c)/2)**2 + b**2) and the principal axis makes the angle theta = (1/2)*atan2(2*b, a - c) with the first axis (values 2.443398, 0.556602 and 0.506099 rad)` |
| 284 | `fdbdac12` | `Rule` | `Marchenko-Pastur experiment (white Gaussian data, p = 60, n = 120, gamma = 1/2)` | `sample covariance eigenvalues span 0.0984 to 2.8940 against the asymptotic edges (1 - sqrt(gamma))**2 = 0.0858 and (1 + sqrt(gamma))**2 = 2.9142, mean eigenvalue 1.0346 (a sample of one realisation)` |
| 285 | `5ae517e4` | `Rule` | `Singular value thresholding (Cai-Candes-Shen, verified)` | `the unique minimiser of tau*norm(X)_* + (1/2)*norm(X - A)_F**2 is U*max(Sigma - tau, 0)*V**T (100 random perturbations never lower the objective, 7 x 5 example); hard thresholding of singular values is the rank-selected Eckart-Young approximation` |
| 286 | `9944ac33` | `Rule` | `Optimal hard threshold for singular values (Gavish-Donoho 2014, recalled)` | `for an m x n matrix (beta = m/n <= 1) with iid noise of standard deviation sigma the optimal threshold is lambda(beta)*sqrt(n)*sigma with lambda(beta) = sqrt(2*(beta + 1) + 8*beta/((beta + 1) + sqrt(beta**2 + 14*beta + 1))); values 2.3094 (= 4/sqrt(3)) for beta = 1, 1.9786 for 0.5, 1.5816 for 0.1, 1.4347 for 0.01` |
| 287 | `3f0f9dd8` | `Rule` | `Orthogonal Procrustes` | `the orthogonal R minimising norm(A*R - B)_F is R = U*V**T where A**T*B = U*Sigma*V**T (verified against 300 random orthogonal matrices, including reflections; it recovers a 0.7 rad rotation of noisy data to 0.045), the SVD transform that aligns two coordinate systems` |
| 288 | `c71acaf4` | `Rule` | `Polar decomposition from the SVD` | `A = U*Sigma*V**T = (U*V**T)*(V*Sigma*V**T) with U*V**T orthogonal and V*Sigma*V**T symmetric positive semidefinite; U*V**T is the orthogonal matrix nearest to A in every unitarily invariant norm` |
| 289 | `133a275e` | `Rule` | `Weyl's inequality for singular values (verified for a random 8 x 5 matrix and perturbation` | `maximum change 0.243 <= norm(E)_2 = 0.510): abs(sigma_i(A + E) - sigma_i(A)) <= norm(E)_2 for every i, the reason PCA singular values are stable under noise` |
| 290 | `c20fc039` | `Rule` | `Ky Fan variational principle (verified for k = 2` | `sum of the two largest singular values 8.1769 versus at most 5.1128 over 2000 random orthonormal pairs): sum_(i<=k) sigma_i(A) = max over orthonormal U_k, V_k of abs(trace(U_k**T*A*V_k)); the Ky Fan k-norm is unitarily invariant` |
| 291 | `f52bae46` | `Rule` | `Courant-Fischer` | `lambda_k(R) = max over k-dimensional subspaces S of min over x in S of x**T*R*x/(x**T*x) (and the dual min-max) for symmetric R; it is the proof of the truncation optimality of the KLT and of Cauchy interlacing for principal submatrices` |
| 292 | `bdd7d9cb` | `Rule` | `Hotelling transform` | `the PCA/KLT of multi-band images (Hotelling 1933), also called the principal component transform in remote sensing, applied pixelwise to the band vector; it decorrelates the bands and orders them by variance, with cost O(p**2) per pixel for p bands` |
| 293 | `b52daf6a` | `Rule` | `PCA of natural image patches` | `the eigenvectors of the covariance of 8 x 8 patches are close to the 2D DCT basis because natural-image covariances are nearly stationary and Markov-like (compare the AR(1) coding gain table in the real trigonometric catalog and Ahmed-Natarajan-Rao 1974), which is why the DCT replaces the KLT in JPEG` |


#### P05.C05 More AR(1) eigenvalue tables, determinant identity and eigenvalue iteration rates  (leaves 294..300, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 294 | `407cd99a` | `Rule` | `AR(1) eigenvalues for N = 8, rho = 0.5 (computed, sum 8)` | `2.571639, 1.769220, 1.147534, 0.776240, 0.566078, 0.446414, 0.378812, 0.344063 (the limits of the spectral range are 1/3 and 3)` |
| 295 | `0902db64` | `Rule` | `AR(1) eigenvalues for N = 8, rho = 0.95 (computed)` | `7.030310, 0.575097, 0.168254, 0.081789, 0.050924, 0.036973, 0.030004, 0.026648; one dominant eigenvalue carries 87.9 percent of the trace` |
| 296 | `57e856f6` | `Rule` | `AR(1) eigenvalues for N = 16, rho = 0.9 (computed)` | `9.926824, 2.948691, 1.127764, 0.568200, 0.341089, 0.229428, 0.167052, 0.129000, 0.104295, 0.087532, 0.075815, 0.067489, 0.061564, 0.057426, 0.054694, 0.053137 (the first three eigenvalues hold 87.5 percent of the trace)` |
| 297 | `697c1998` | `Rule` | `Exact log-determinant of the KMS matrix (verified for N = 8, rho = 0.9)` | `sum_k log lambda_k = (N - 1)*log(1 - rho**2), so (1/N)*sum log lambda = (N - 1)/N*log(1 - rho**2) = -1.453140 versus the Szego limit -1.660731` |
| 298 | `7a80e12f` | `Rule` | `Power iteration and NIPALS rate` | `the dominant principal direction by power iteration converges linearly with ratio lambda_2/lambda_1 per step (KMS N = 8, rho = 0.9: 1.007191/6.202999 = 0.162; rho = 0.95: 0.575097/7.030310 = 0.082), so a handful of iterations suffice when the first component dominates and many are needed for clustered eigenvalues` |
| 299 | `767ce644` | `Rule` | `Singular values of circulant and normal matrices` | `the singular values of a circulant are the moduli abs(lambda_j) of its eigenvalues (circulants are normal), those of the DFT matrix are all sqrt(N) and those of an orthogonal or unitary matrix are all 1` |
| 300 | `148d7862` | `Rule` | `Truncation errors of the AR(1) KLT in closed form` | `the mean-square error of keeping m KLT coefficients is sum_(k>m) lambda_k; for the exact tridiagonal-inverse family it can be summed from the secular roots, e.g. N = 8, rho = 0.9, m = 2: 7.2102 retained, error 0.7898 as in the truncation table, equal to the trace minus the two largest eigenvalues 6.202999 and 1.007191` |


#### P05.C06 Pseudo-inverse, regularisation, principal angles and the limits of decorrelation  (leaves 301..307, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 301 | `5763a4d4` | `Rule` | `Moore-Penrose pseudo-inverse through the SVD` | `A+ = V*Sigma+*U**T with Sigma+ inverting the nonzero singular values, the unique matrix satisfying the four Penrose conditions A*A+*A = A, A+*A*A+ = A+, (A*A+)**T = A*A+, (A+*A)**T = A+*A; x = A+*b is the minimum-norm least-squares solution and cond_2(A) = sigma_1/sigma_r` |
| 302 | `6df298fe` | `Rule` | `Tikhonov (ridge) regularisation through the SVD (verified, 8 x 4 example, difference 2.2e-16)` | `the minimiser of norm(A*x - b)**2 + lambda**2*norm(x)**2 is x = sum_i (sigma_i/(sigma_i**2 + lambda**2))*(u_i**T*b)*v_i, i.e. the filter factors sigma_i**2/(sigma_i**2 + lambda**2) damp the components with sigma_i below lambda; truncated SVD uses the filter 1 for sigma_i above a threshold and 0 below` |
| 303 | `c1ba3684` | `Rule` | `Principal angles between subspaces` | `for orthonormal bases Q_1 (m x p) and Q_2 (m x q) the cosines of the principal angles are the singular values of Q_1**T*Q_2, the canonical correlations of centred data are the cosines of the principal angles between the column spaces of X_c and Y_c, and the Slepian eigenvalues lambda_k above are squared cosines of principal angles between the time-limited and band-limited spaces` |
| 304 | `ca7ac7a6` | `Rule` | `Decorrelated does not mean independent (standard example)` | `x uniform on (-1, 1) and y = x**2 have covariance E[x**3] - E[x]*E[x**2] = 0, so PCA treats them as uncorrelated although y is a function of x; only higher-order statistics (kurtosis, mutual information) separate independence from decorrelation, which is the gap that ICA fills` |
| 305 | `f9a0dae6` | `Rule` | `Fourth-order cumulant tensor` | `cum(z_i, z_j, z_k, z_l) = E[z_i*z_j*z_k*z_l] - E[z_i*z_j]*E[z_k*z_l] - E[z_i*z_k]*E[z_j*z_l] - E[z_i*z_l]*E[z_j*z_k] for zero-mean z; it is multilinear under linear maps, vanishes identically for Gaussian z, and is diagonal for independent components, which is the algebraic basis of JADE and of the kurtosis contrast` |
| 306 | `f216d31d` | `Rule` | `Kernel ICA and sparse component analysis` | `kernel ICA (Bach-Jordan) minimises a kernel canonical-correlation contrast that vanishes iff the components are independent without assuming a density model, and sparse component analysis recovers more sources than observations by assuming that at each time only few sources are active, using the clustering of the observations along the columns of the mixing matrix` |
| 307 | `066b8fd4` | `Rule` | `Sine-taper concentration (measured, N = 64, NW = 4, band abs(f) <= W)` | `the sine tapers k = 0..6 keep 0.999731517, 0.998804953, 0.997195536, 0.993896106, 0.988670712, 0.975817968, 0.938155681 of their energy in the band against the Slepian values 1.000000000, 0.999999975, 0.999998895, 0.999969658, 0.999436550, 0.992710116, 0.937468605; individual sine tapers can exceed the same-order Slepian value (k = 6) but the sum over the first seven (6.8923 versus 6.9296) respects the Ky Fan bound` |


#### P05.C07 Standard matrix-norm facts and effective rank for SVD-based transforms  (leaves 308..309, 2 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 308 | `cc35b38f` | `Rule` | `Norms from singular values` | `norm(A)_2 = sigma_1, norm(A)_F = sqrt(sum sigma_i**2), norm(A)_* = sum sigma_i (nuclear), Schatten p-norm (sum sigma_i**p)**(1/p), with norm(A)_2 <= norm(A)_F <= sqrt(rank A)*norm(A)_2 and norm(A)_F <= norm(A)_* <= sqrt(rank A)*norm(A)_F (verified on a random 9 x 5 example for the first chain: 3.016 <= 3.301 <= 6.745)` |
| 309 | `db29846d` | `Rule` | `Effective rank measures` | `the stable rank norm(A)_F**2/norm(A)_2**2 is at most rank A and is insensitive to tiny singular values, and the entropy effective rank exp(-sum p_i*log(p_i)) with p_i = sigma_i/sum sigma_j lies between 1 and rank A (both are used to choose the number of PCA components without a threshold)` |


### Part P06 — ICA, NMF AND SPARSE-CODING TRANSFORMS: DEFINITIONS, IDENTIFIABILITY AND UNIQUENESS  (leaves 310..369)


#### P06.C01 Independent component analysis (linear model x = A*s)  (leaves 310..324, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 310 | `9f04c019` | `Rule` | `ICA model` | `x = A*s with observed x in R**N, unknown invertible mixing A and a source vector s with mutually independent components; the transform sought is y = W*x with W = A**(-1) up to permutation and scaling, y_i = (W*A*s)_i` |
| 311 | `2e87055a` | `Rule` | `Ambiguities of ICA` | `W is determined only up to the left action of P*D (P a permutation, D a nonsingular diagonal matrix), so the order, the scale and (for unit-variance sources) the sign of every component are arbitrary; no ordering by variance exists as in PCA` |
| 312 | `a5e8f02a` | `Rule` | `Identifiability theorem (Comon 1994, via the Darmois-Skitovich theorem)` | `if A is invertible and at most one source is Gaussian then every W for which the components of W*x are independent has W*A = P*D, i.e. the ICA transform is unique up to permutation and scaling; Darmois-Skitovich: if sum_i a_i*s_i and sum_i b_i*s_i are independent for independent s_i then every s_i with a_i*b_i != 0 is Gaussian` |
| 313 | `9e543883` | `Rule` | `Gaussian sources are not identifiable` | `if two or more sources are Gaussian only the subspace they span is determined (its internal basis is arbitrary); for jointly Gaussian white data every orthogonal rotation of the whitened data is again white and independent (verified: whitened Gaussian mixtures have identity covariance, which any rotation preserves)` |
| 314 | `1375b872` | `Rule` | `Whitening step` | `with z = V*x, V = Lambda**(-1/2)*U**T from the PCA of Cov(x), the matrix V*A is orthogonal when the sources have unit variance, so ICA reduces to finding an orthogonal matrix, with N*(N - 1)/2 free angles instead of N**2 parameters` |
| 315 | `ec7f492b` | `Rule` | `Kurtosis contrast` | `kurt(y) = E[y**4] - 3*(E[y**2])**2 is additive for independent variables and homogeneous of degree 4, so for y = q**T*s with norm(q) = 1 and unit-variance sources kurt(y) = sum_i q_i**4*kurt(s_i); maximising abs(kurt(y)) over the unit sphere has local maxima exactly at the coordinate vectors q = +-e_i when all kurt(s_i) != 0` |
| 316 | `4bc69ae4` | `Rule` | `Negentropy contrast` | `J(y) = H(y_gauss) - H(y) >= 0 (H differential entropy, y_gauss Gaussian with equal variance), zero iff y is Gaussian; the one-unit approximation J(y) ~ (E[G(y)] - E[G(nu)])**2 with nu ~ N(0, 1) uses G(u) = log(cosh(a*u))/a (1 <= a <= 2), G(u) = -exp(-u**2/2) or G(u) = u**4/4 (kurtosis)` |
| 317 | `15e0ead3` | `Rule` | `Mutual-information view` | `for whitened data minimising the mutual information I(y_1, ..., y_N) over orthogonal transforms is equivalent to maximising sum_i J(y_i), since I(y) = J(y) - sum_i J(y_i) + (1/2)*log(prod C_ii/det C) and the correction term vanishes for white y` |
| 318 | `bccee88d` | `Rule` | `FastICA fixed-point iteration (Hyvarinen)` | `w+ = E[z*g(w**T*z)] - E[g'(w**T*z)]*w followed by w <- w+/norm(w+) with g = tanh(a*u), u*exp(-u**2/2) or u**3, deflation or symmetric orthogonalisation for several components; the iteration converges quadratically in general and cubically for the kurtosis nonlinearity g(u) = u**3 when the model holds (stated as published)` |
| 319 | `2bf6ca92` | `Rule` | `FastICA experiment (verified)` | `two uniform unit-variance sources, n = 4000 samples, mixing [[2, 1], [1, 1.5]], whitening plus tanh fixed point: each recovered component has absolute correlation above 0.99 with exactly one true source (0.992 and 0.99+) and below 0.015 with the other, i.e. permutation and sign ambiguity only` |
| 320 | `b1503696` | `Rule` | `Infomax and maximum likelihood` | `with source densities p_i and y = W*x the log-likelihood is sum_t sum_i log p_i(y_i(t)) + T*log abs(det W); the natural-gradient ascent Delta W = eta*(I - phi(y)*y**T)*W with phi = -p'/p (Bell-Sejnowski/Amari) is the same algorithm as the maximum-likelihood estimate and requires only the sign of the kurtosis of each source to be correct` |
| 321 | `d1fff73c` | `Rule` | `Second-order ICA (AMUSE, SOBI)` | `if the sources have distinct nonzero autocorrelation spectra then the time-lagged covariance matrices C_x(tau) = A*C_s(tau)*A**T are jointly diagonalised by the same orthogonal transform after whitening; identifiable without non-Gaussianity iff the normalised lagged-covariance eigenvalues are distinct (Tong et al. 1991, Belouchrani et al. 1997)` |
| 322 | `095eafaf` | `Rule` | `JADE` | `joint approximate diagonalisation of the fourth-order cumulant matrices Q_ij = sum_kl cum(z_i, z_j, z_k, z_l)*M_kl by Jacobi rotations (Cardoso-Souloumiac), cost O(N**4) per sweep for the cumulant tensor` |
| 323 | `5365afdf` | `Rule` | `Overcomplete ICA` | `for more sources than observations (A is N x M with M > N) identifiability holds under non-Gaussianity and generic A up to permutation and scaling (Eriksson-Koivunen 2004, Kagan-Linnik-Rao), but the sources cannot be recovered by a linear map W*x and require sparse or probabilistic inversion` |
| 324 | `618f399f` | `Rule` | `Complexity of ICA` | `whitening O(n*p**2 + p**3), each FastICA fixed-point step O(n*p) per component, so about O(n*p**2) per symmetric iteration; with n samples and p components the contrast estimates have error O(1/sqrt(n))` |


#### P06.C02 Nonnegative matrix factorisation (V ~ W*H)  (leaves 325..340, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 325 | `c433c5bd` | `Rule` | `NMF problem` | `given V in R**(m x n) with V >= 0 and an integer r find W in R**(m x r), H in R**(r x n), W, H >= 0 minimising D(V, W*H) with D the squared Frobenius norm, the generalised Kullback-Leibler divergence sum (V*log(V/(W*H)) - V + W*H) or the Itakura-Saito divergence sum (V/(W*H) - log(V/(W*H)) - 1)` |
| 326 | `b3f28e41` | `Rule` | `Nonnegative rank` | `rank_+(V) = least r with V = W*H, W, H >= 0; always rank(V) <= rank_+(V) <= min(m, n); rank_+ = rank when rank(V) <= 2 (Cohen-Rothblum 1993), but not for rank >= 3` |
| 327 | `360717b7` | `Rule` | `Nonnegative rank exceeds rank (verified)` | `the cyclic matrix with rows (1,1,0,0), (0,1,1,0), (0,0,1,1), (1,0,0,1) has rank 3 (determinant zero, rank computed exactly in rationals), while its support has 8 ones and the largest all-ones combinatorial rectangle has size 2, so any exact nonnegative factorisation needs at least 8/2 = 4 nonnegative rank-one terms: rank_+ = 4 > 3` |
| 328 | `4d7b8e88` | `Rule` | `Rectangle covering lower bound` | `if V = sum_(i<=r) w_i*h_i**T with w_i, h_i >= 0 then the supports of the w_i*h_i**T are combinatorial rectangles covering the support of V, so rank_+(V) >= the minimum number of all-ones rectangles covering the support of V` |
| 329 | `cdf67f29` | `Rule` | `Complexity` | `deciding whether a nonnegative matrix has nonnegative rank at most r is NP-hard when r is part of the input (Vavasis 2009), while for fixed r it is solvable in time (m*n)**O(r**2*2**r) (Arora-Ge-Kannan-Moitra 2012, stated as published)` |
| 330 | `5e59b07b` | `Rule` | `Non-uniqueness` | `if V = W*H then V = (W*P)*(P**(-1)*H) for every P with W*P >= 0 and P**(-1)*H >= 0; monomial matrices (a permutation times a positive diagonal) always work, so uniqueness always means up to permutation and scaling of the r components` |
| 331 | `3f27f8cf` | `Rule` | `Uniqueness conditions` | `the factorisation is unique up to permutation and scaling if W satisfies the separability condition (each column of W has a row where it is the only nonzero entry) and H has the matching generative condition (Donoho-Stodden 2003, Laurberg et al. 2008); also if both W and H satisfy the sufficiently-scattered condition (their conic hulls contain a ball in the nonnegative orthant touching the boundary; Huang-Sidiropoulos-Swami 2014)` |
| 332 | `e17ab159` | `Rule` | `Separable NMF` | `if V = W*[I, H'] up to a column permutation (the columns of W appear among those of V: anchor words, pure pixels) then the successive projection algorithm and convex relaxations recover W exactly in polynomial time from V (Arora et al. 2012, Gillis-Vavasis), and robustly under small noise; this is the case where NMF is easy` |
| 333 | `ce05d1ac` | `Rule` | `Lee-Seung multiplicative updates (Frobenius)` | `H <- H o (W**T*V)/(W**T*W*H) and W <- W o (V*H**T)/(W*H*H**T) with elementwise product and quotient; the objective is nonincreasing at every step (verified over 200 iterations on a random 10 x 8 matrix with r = 3: final 2.1615, truncated-SVD lower bound 2.1039) but the limit is guaranteed only to be a point where the objective stops decreasing, not a stationary point in general` |
| 334 | `aff81a3d` | `Rule` | `NMF is bounded below by the truncated SVD` | `min over W, H >= 0 of norm(V - W*H)_F**2 >= sum_(i>r) sigma_i(V)**2 (Eckart-Young, since W*H has rank at most r), with equality iff the optimal rank-r factor can be chosen nonnegative (verified: 2.1615 >= 2.1039 in the experiment)` |
| 335 | `a38e7a7a` | `Rule` | `KL multiplicative updates` | `H <- H o (W**T*(V/(W*H)))/(W**T*1*1**T) and W <- W o ((V/(W*H))*H**T)/(1*1**T*H**T); the generalised KL divergence is nonincreasing (Lee-Seung 2001) and NMF with KL divergence has the same maximum-likelihood solutions as probabilistic latent semantic analysis (Gaussier-Goutte 2005)` |
| 336 | `38a1221a` | `Rule` | `Block coordinate descent` | `alternating nonnegative least squares (ANLS, Kim-Park), hierarchical ALS (HALS, Cichocki-Phan) and projected gradient (Lin 2007) converge to stationary points because each block subproblem is convex (the exact two-block method has a limit that is a stationary point; Grippo-Sciandrone)` |
| 337 | `7d51e699` | `Rule` | `Nonnegative least squares subproblem` | `min over h >= 0 of norm(V_j - W*h)_2 is a convex quadratic program solved exactly in a finite number of steps by the Lawson-Hanson active-set method (the unique solution when W has full column rank)` |
| 338 | `67971cfb` | `Rule` | `Orthogonal and symmetric NMF` | `V ~ W*H with the orthogonality constraint H*H**T = I is equivalent to k-means clustering (Ding-He-Simon 2005); symmetric NMF V ~ W*W**T clusters by the largest entry of each row of W; both are the nonnegative analogues of the eigenvector/SVD view of clustering` |
| 339 | `7af25b7a` | `Rule` | `NNDSVD initialisation (Boutsidis-Gallopoulos)` | `initialise each pair (w_j, h_j) from the dominant positive parts of the j-th singular vector pair sigma_j*u_j*v_j**T, giving a deterministic start that is close to the truncated SVD and usually avoids poor local minima` |
| 340 | `bfe51760` | `Rule` | `NMF versus PCA` | `NMF components are parts-based and nonnegative but not nested (the rank-r solution is not obtained from the rank r - 1 solution), not ordered by variance and not orthogonal, so there is no analogue of the KLT truncation theorem; the SVD value is only a lower bound for the NMF error` |


#### P06.C03 Sparse coding, dictionaries and compressed-sensing transforms  (leaves 341..354, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 341 | `08d5882e` | `Rule` | `Sparse coding problem` | `for a dictionary D in R**(N x M) (M >= N) with unit-norm atoms find the sparsest alpha with D*alpha = x (P0: minimise norm(alpha)_0), or its relaxations basis pursuit (minimise norm(alpha)_1 subject to D*alpha = x) and the lasso (minimise (1/2)*norm(x - D*alpha)_2**2 + lambda*norm(alpha)_1)` |
| 342 | `cb9dde0a` | `Rule` | `Spark` | `spark(D) is the smallest number of linearly dependent columns of D; spark(D) <= N + 1 with equality for generic D (Gaussian or Vandermonde-type matrices), and the nullspace of D contains no nonzero vector with fewer than spark(D) nonzeros` |
| 343 | `96bac419` | `Rule` | `Uniqueness theorem (Donoho-Elad 2003)` | `if x = D*alpha with norm(alpha)_0 < spark(D)/2 then alpha is the unique sparsest representation (two representations differ by a null vector with at most norm(alpha)_0 + norm(alpha')_0 < spark(D) nonzeros, which cannot exist)` |
| 344 | `fc38aa5a` | `Rule` | `Coherence bound on the spark` | `spark(D) >= 1 + 1/mu(D) with mu(D) = max_(i != j) abs(d_i**T*d_j)/(norm(d_i)*norm(d_j)); hence uniqueness holds for sparsity below (1 + 1/mu)/2 (machine-checked spark >= 1 + 1/mu on 200 random dictionaries with 3 to 5 rows and 4 to 10 columns, no violation)` |
| 345 | `dd3cd3b4` | `Rule` | `Welch bound` | `M unit vectors in R**N (M > N) have coherence mu >= sqrt((M - N)/(N*(M - 1))); equality holds for equiangular tight frames, for example the three Mercedes-Benz vectors in R**2 (mu = 1/2 = sqrt(1/(2*2)), verified)` |
| 346 | `4f71672f` | `Rule` | `Equivalence of basis pursuit and P0` | `if x = D*alpha with norm(alpha)_0 < (1 + 1/mu(D))/2 then basis pursuit and orthogonal matching pursuit both return alpha (Donoho-Elad 2003, Tropp 2004); the sharp necessary and sufficient condition for exact l1 recovery of all k-sparse vectors is the null-space property: for every h in null(D)\{0} and every support S with abs(S) <= k, norm(h_S)_1 < norm(h_(S^c))_1` |
| 347 | `88008525` | `Rule` | `Restricted isometry property` | `D satisfies RIP of order k with constant delta_k if (1 - delta_k)*norm(v)**2 <= norm(D*v)**2 <= (1 + delta_k)*norm(v)**2 for all k-sparse v; delta_(2k) < sqrt(2) - 1 (Candes 2008) and, sharply, delta_(2k) < 1/sqrt(2) (Cai-Zhang 2014) guarantee exact l1 recovery of k-sparse vectors; random Gaussian or subgaussian matrices have RIP with m >= C*k*log(M/k) rows with high probability` |
| 348 | `72b6785d` | `Rule` | `Sparsity in an orthonormal transform` | `if x = Psi*alpha with Psi an orthonormal basis (DCT, wavelets) and m measurements y = Phi*x are taken with Phi from an orthonormal basis, then l1 recovery of a k-sparse alpha succeeds with m >= C*mu(Phi, Psi)**2*k*log(N) random samples, where mu(Phi, Psi) = sqrt(N)*max abs(<phi_i, psi_j>) in [1, sqrt(N)] is the mutual coherence (Candes-Romberg 2007)` |
| 349 | `a9e9b25b` | `Rule` | `Dictionary learning` | `minimise norm(X - D*A)_F**2 + lambda*norm(A)_1 over D (unit-norm columns) and A; non-convex and invariant under column permutation and sign (and scale if not normalised), so identifiability always means up to permutation and sign of atoms` |
| 350 | `03424499` | `Rule` | `Dictionary identifiability` | `with all supports of size k represented by at least k + 1 samples in general position and k < spark(D)/2 the dictionary is unique up to permutation and scaling (Aharon-Elad-Bruckstein 2006, recalled), and for complete (square invertible) dictionaries the rows of A are found as the sparsest vectors in the row space of the data matrix by l1 minimisation, for Bernoulli-Gaussian coefficients with O(n**2*log n) samples and sparsity up to O(sqrt(n)) (Spielman-Wang-Wright 2012, recalled)` |
| 351 | `c18b2bcf` | `Rule` | `K-SVD and MOD` | `alternate sparse coding (OMP for each column, cost O(N*M*k) per column) with the dictionary update; MOD uses the closed form D = X*A**T*(A*A**T)**(-1), K-SVD updates each atom and its coefficients by the best rank-1 approximation (Eckart-Young) of the residual restricted to the signals using that atom` |
| 352 | `ffe1be71` | `Rule` | `Lasso uniqueness` | `the lasso solution is unique whenever the columns of D are in general position (no affine dependencies among +-d_j and no k + 1 on a k-flat; Tibshirani 2013) and in particular for almost every D; the number of nonzeros of a lasso solution is at most N` |
| 353 | `42705bc9` | `Rule` | `Proximal solvers` | `ISTA alpha <- soft(alpha - (1/L)*D**T*(D*alpha - x), lambda/L) with L >= norm(D)_2**2 has objective error O(1/k); FISTA (Beck-Teboulle) with the momentum sequence t_(k+1) = (1 + sqrt(1 + 4*t_k**2))/2 improves this to O(1/k**2)` |
| 354 | `e9c3209e` | `Rule` | `Convolutional sparse coding` | `x = sum_i d_i * z_i with sparse maps z_i; the global dictionary is a union of circulant (or Toeplitz) matrices, and its coherence is the maximum cross-correlation of the filters over all shifts; uniqueness and recovery statements are the spark and coherence results above applied to this structured dictionary` |


#### P06.C04 Kurtosis values, negentropy approximation and measured behaviour of ICA, NMF and sparse recovery  (leaves 355..365, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 355 | `77c9a99c` | `Rule` | `Excess kurtosis of standard unit-variance laws (uniform and Laplace verified by exact moments)` | `uniform -6/5 (sub-Gaussian), Gaussian 0, logistic 6/5, Laplace 3 (super-Gaussian), exponential 6; the sign of the kurtosis decides the sign convention of the contrast and the choice of the nonlinearity (tanh for super-Gaussian, u**3 or Gaussian-kernel for sub-Gaussian sources)` |
| 356 | `c2b6abed` | `Rule` | `Moment approximation of negentropy (Jones-Sibson)` | `J(y) ~ (1/12)*E[y**3]**2 + (1/48)*kurt(y)**2 for a standardised variable, valid for small departures from Gaussianity and sensitive to outliers, which is why the robust log-cosh contrast is preferred in practice` |
| 357 | `c81833c7` | `Rule` | `Contrast property after whitening` | `for orthogonal Q and y = Q*z the function sum_i abs(kurt(y_i)) is maximised over Q exactly when the y_i are the sources (up to signs and permutation) if the sources have nonzero kurtosis and at most one is Gaussian (Comon 1994; kurtosis additivity gives sum_i kurt(y_i) = sum_j kurt(s_j)*sum_i Q_ij**4 and sum_i Q_ij**4 <= 1)` |
| 358 | `7a02af9e` | `Rule` | `Bell-Sejnowski infomax update for the logistic nonlinearity y = 1/(1 + exp(-W*x))` | `Delta W = eta*(W**(-T) + (1 - 2*y)*x**T), and the natural-gradient form Delta W = eta*(I + (1 - 2*y)*u**T)*W with u = W*x, which avoids the matrix inverse and is equivariant to the mixing matrix` |
| 359 | `a8fa0aa1` | `Rule` | `Natural-image statistics` | `ICA of natural images learns localised oriented edge filters (Bell-Sejnowski 1997) and sparse coding of natural image patches learns Gabor-like atoms (Olshausen-Field 1996), the empirical evidence that natural-image statistics are sparse` |
| 360 | `e68939af` | `Rule` | `Orthogonal matching pursuit recovery rates (measured, Gaussian dictionary with 20 rows and 40 unit-norm columns, k nonzero coefficients with random signs and amplitudes in [1, 2], 100 trials per k)` | `k = 1: 100 percent, 2: 100, 3: 95, 4: 67, 5: 53, 6: 33, 7: 17, 8: 4 percent exact support recovery (the transition region of the sparse-recovery phase diagram)` |
| 361 | `d41e8b61` | `Rule` | `Separable NMF experiment (verified)` | `for V = W*[I, H'] (m = 8, r = 3, 12 columns shuffled, columns of H' on the simplex) the successive projection algorithm (repeatedly pick the column of largest residual norm, then project it out) returns exactly the three anchor columns` |
| 362 | `c60d99fa` | `Rule` | `KL-NMF experiment (verified)` | `the generalised Kullback-Leibler multiplicative updates decrease the divergence monotonically over 300 iterations on a random positive 10 x 8 matrix with r = 3 (final value 3.05284)` |
| 363 | `20c4c746` | `Rule` | `Phase transition of l1 recovery (Donoho-Tanner, stated as published)` | `for a Gaussian measurement matrix with m/N = delta and sparsity k/m = rho, basis pursuit recovers every k-sparse vector with probability tending to one below a computable curve rho_DT(delta) and fails above it, in agreement with the sharp thresholds given by the statistical dimension of the descent cone (Amelunxen-Lotz-McCoy-Tropp)` |
| 364 | `2729fa84` | `Rule` | `Semi-NMF and convex NMF (Ding-Li-Jordan)` | `V ~ W*H with only H >= 0 (semi-NMF, W unrestricted) or with W constrained to convex combinations of the data columns (convex NMF); semi-NMF has the closed-form update W = V*H**T*(H*H**T)**(-1) and relaxes to k-means when H is an indicator matrix` |
| 365 | `6595cb31` | `Rule` | `Archetypal analysis (Cutler-Breiman)` | `V ~ V*B*A with B and A column-stochastic, the archetypes are convex combinations of data points and each point is a convex combination of archetypes; it is the NMF variant whose basis vectors always lie in the data hull` |


#### P06.C05 Coherence of standard sparsifying pairs and the FastICA decorrelation step  (leaves 366..369, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 366 | `efbf7c87` | `Rule` | `Coherence of the spike-DCT pair (verified, N = 8)` | `mu = max abs(DCT-II entry) = sqrt(2/N)*cos(pi/(2*N)) = 0.4904 (below sqrt(2/N) = 0.5) for the orthonormal DCT-II against the identity, and the spike-DFT pair has mu = 1/sqrt(N), the minimal coherence of two orthonormal bases (mutual coherence between 1/sqrt(N) and 1), so sparse recovery from random samples of a DFT-sparse signal needs m ~ k*log N samples` |
| 367 | `26a46691` | `Rule` | `Spark of the Dirac-Fourier dictionary [I, F]` | `by the Donoho-Stark uncertainty principle (support of x times support of its DFT is at least N) the spark is at least 2*sqrt(N), attained when N is a perfect square by the Dirac comb with spacing sqrt(N), whose DFT is again a comb (verified for N = 16: the spacing-4 comb has 4 nonzeros and its DFT has 4 nonzeros, total 8 = 2*sqrt(16)); hence uniqueness of sparse representations in [I, F] is guaranteed below sqrt(N) nonzeros` |
| 368 | `5e768a33` | `Rule` | `FastICA symmetric orthogonalisation` | `after each fixed-point step the rows of W are decorrelated jointly by W <- (W*W**T)**(-1/2)*W, the symmetric (polar-factor) orthogonalisation that keeps W orthogonal without privileging an order (deflation instead orthogonalises each new row against the previous ones by Gram-Schmidt)` |
| 369 | `39d03417` | `Rule` | `Lee-Seung updates as scaled gradient steps` | `for the Frobenius objective (1/2)*norm(V - W*H)_F**2 the gradient with respect to H is W**T*W*H - W**T*V, and the multiplicative update H <- H o (W**T*V)/(W**T*W*H) is the gradient step with elementwise step size H/(W**T*W*H), which keeps nonnegativity because the update can only rescale entries` |


### Part P07 — EIGENSTRUCTURE OF TOEPLITZ, HANKEL, CIRCULANT AND HILBERT MATRICES: SZEGO THEOREMS AND GRAY'S CIRCULANT APPROXIMATION  (leaves 370..434)


#### P07.C01 Definitions and structure  (leaves 370..386, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 370 | `0a364d11` | `Rule` | `Toeplitz, Hankel and circulant matrices` | `T = (t_(i-j)) is constant along diagonals, H = (h_(i+j)) constant along anti-diagonals, C = circ(c_0, ..., c_(n-1)) with C_ij = c_((i-j) mod n); with the exchange matrix J (ones on the anti-diagonal) J*T and T*J are Hankel and J*H and H*J are Toeplitz, so every statement transfers between the two` |
| 371 | `dccd7f99` | `Rule` | `Symmetric Toeplitz matrices are centrosymmetric (J*T*J = T)` | `the eigenvectors of an n x n symmetric Toeplitz matrix can be chosen symmetric (v = J*v) or skew-symmetric (v = -J*v), with ceil(n/2) symmetric and floor(n/2) skew ones (Cantoni-Butler); the KMS eigenvectors of the KLT part and the DPSS vectors below have parity (-1)**k for the k-th eigenvalue` |
| 372 | `c123bf70` | `Rule` | `Circulant algebra` | `circulants of order n form a commutative algebra isomorphic to C[x]/(x**n - 1); C = F**H*diag(lambda)*F with lambda_j = sum_k c_k*exp(-2*pi*i*j*k/n) (F the unitary DFT matrix, first-column convention c_k = C_k0), so C*x = IDFT(DFT(c)*DFT(x)) at cost O(n log n); products, sums, inverses and transposes of circulants are circulant` |
| 373 | `6f26f38b` | `Rule` | `Circulant determinant and spectrum` | `det C = prod_j lambda_j = Res(x**n - 1, c(x)) up to sign with c(x) = sum c_k*x**k; C is normal always, Hermitian iff c_(n-k) = conj(c_k), real symmetric circulants have real eigenvalues lambda_j = c_0 + 2*sum_(k=1..floor((n-1)/2)) c_k*cos(2*pi*j*k/n) (+ (-1)**j*c_(n/2) for even n)` |
| 374 | `6f107e14` | `Rule` | `Toeplitz-vector products by circulant embedding (verified, n = 6, error 2.7e-15)` | `T*x equals the first n entries of the 2n x 2n circulant with first column (t_0, ..., t_(n-1), 0, t_(-(n-1)), ..., t_(-1)) applied to (x, 0), so T*x costs three FFTs of length 2n, O(n log n); Hankel matrices by reversal of x` |
| 375 | `145e01a1` | `Rule` | `Displacement rank (Kailath-Kung-Morf, verified on a random 7 x 7 integer Toeplitz matrix)` | `T - Z*T*Z**T has rank at most 2 (Z the lower shift matrix), Hankel matrices have the analogous low displacement rank, and the Toeplitz-like class with displacement rank r admits O(r**2*n**2) or superfast O(r**2*n*log**2 n) algorithms` |
| 376 | `a7e18da9` | `Rule` | `Levinson-Durbin recursion (exact for SPD Toeplitz)` | `solving T*a = r costs about 2*n**2 flops for the Yule-Walker/Durbin form and 4*n**2 for the general right-hand side (Levinson), with the reflection coefficients k_m and prediction errors E_m = E_(m-1)*(1 - k_m**2); on the KMS sequence r_k = rho**k the recursion gives the single nonzero reflection coefficient of magnitude rho and E_m = 1 - rho**2 for m >= 1 (verified in rationals, rho = 3/5: coefficients -3/5, 0, 0, 0, 0, 0, error 16/25)` |
| 377 | `b347c152` | `Rule` | `Cholesky of the KMS matrix (verified exactly, n = 6, rho = 3/5)` | `R = L*D*L**T with L_ij = rho**(i-j) for i >= j and D = diag(1, 1 - rho**2, ..., 1 - rho**2), the innovations form of the first-order autoregression` |
| 378 | `e52a7a32` | `Rule` | `Gohberg-Semencul formula (verified exactly for a random 6 x 6 integer Toeplitz matrix)` | `if T*x = e_1, T*y = e_n and x_1 != 0 then T**(-1) = (1/x_1)*(L(x)*U(J*y) - L(Z*y)*U(Z*J*x)) where L(v) is lower triangular Toeplitz with first column v, U(w) upper triangular Toeplitz with first row w, J reverses a vector and Z shifts it down by one (Z*v = (0, v_1, ..., v_(n-1))); T**(-1) is thus applied in O(n log n) with FFTs after one Levinson solve` |
| 379 | `1b0b8005` | `Rule` | `Positive definiteness` | `the symmetric Toeplitz matrices T_n(r) are positive semidefinite for all n iff r_k = integral(-pi..pi) exp(i*k*theta) dmu(theta) for a positive measure mu (Herglotz/Caratheodory-Toeplitz); T_n(f) with f >= 0 in L1 and f not identically zero is positive definite for every n, with all eigenvalues in (ess inf f, ess sup f)` |
| 380 | `1c8ebda6` | `Rule` | `Cauchy interlacing for Toeplitz sections` | `the eigenvalues of T_n(f) interlace those of T_(n+1)(f) (Cauchy interlacing for principal submatrices), so lambda_max(T_n) increases and lambda_min(T_n) decreases with n and converge to ess sup f and ess inf f (verified for KMS: N = 8: [0.0547, 6.2030], N = 32: [0.0528, 13.88], limits [0.0526, 19])` |
| 381 | `326221eb` | `Rule` | `Condition number` | `cond_2(T_n(f)) increases to ess sup f/ess inf f for f continuous and positive; for the KMS matrix the limit is ((1 + rho)/(1 - rho))**2 and the measured values for rho = 0.9 are 186.8, 263.1, 318.9 (N = 16, 32, 64; limit 361) and for rho = 0.5: 8.5, 8.8, 9.0 (limit 9)` |
| 382 | `e9fddbab` | `Rule` | `Tridiagonal Toeplitz matrix tridiag(b, a, c) (n x n)` | `eigenvalues a + 2*sqrt(b*c)*cos(k*pi/(n + 1)), k = 1..n, with eigenvectors (b/c)**(j/2)*sin(j*k*pi/(n + 1)) (j = 1..n); real when b*c > 0 even for b != c because diag((b/c)**(i/2)) similarity makes it symmetric with off-diagonal sqrt(b*c) (verified: n = 7, a = 2, b = c = -1 to 5e-15, and the similarity for b = 2, c = 1/2); the second-difference matrix has eigenvalues 2 - 2*cos(k*pi/(n + 1))` |
| 383 | `df177b61` | `Rule` | `Periodic (cyclic) tridiagonal Toeplitz` | `the circulant with first column (a, b, 0, ..., 0, c) has eigenvalues a + b*exp(-2*pi*i*j/n) + c*exp(2*pi*i*j/n), j = 0..n-1, in particular a + 2*b*cos(2*pi*j/n) for b = c, each double except j = 0 and n/2` |
| 384 | `901b7910` | `Rule` | `Kronecker theorem for Hankel matrices (verified)` | `the infinite Hankel matrix (h_(i+j)) has finite rank r iff sum_k h_k*z**k is a rational function of degree r (equivalently h_k is a linear recurrent sequence of order r), and for h_k = sum_(i=1..r) c_i*z_i**k with distinct z_i and c_i != 0 the Hankel matrix factors as V*diag(c)*V**T (V Vandermonde) and has rank r; ranks computed exactly: 2**k + 3*(-3)**k + 5*(1/2)**k has rank 3, Fibonacci numbers rank 2, squares k**2 rank 3, geometric 3**k rank 1` |
| 385 | `d6c2044a` | `Rule` | `Hankel matrices and realisation` | `the Hankel matrix of Markov parameters of a linear system has rank equal to the McMillan degree (Ho-Kalman), its SVD gives the Hankel singular values used in balanced truncation, and the AAK theorem states that the k-th singular value of a Hankel operator equals the distance to the nearest operator of rank at most k - 1 in the Hankel class (best H-infinity approximation by degree k - 1 rational functions)` |
| 386 | `e282b983` | `Rule` | `Hamburger moment problem` | `a sequence m_k is the moment sequence of a positive measure on R with infinite support iff all the Hankel matrices (m_(i+j)) are positive definite; the Hilbert matrix below is the moment Hankel matrix of Lebesgue measure on [0, 1]` |


#### P07.C02 Szego theorems and their discrete consequences  (leaves 387..401, 15 leaves)

| ord | key | kind | expression | measured squared Frobenius error norm(T - C)_F**2 of the KMS matrix (rho = 0.9) against its optimal (Chan) and Strang circulants |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 387 | `50fe85be` | `Rule` | `First Szego theorem (eigenvalue distribution, Szego 1920, Grenander-Szego 1958; the determinant limit is Szego 1915, Gray Theorem 4.2)` | `for a real symbol f in L1 (bounded in Gray's version) with Fourier coefficients t_k = (1/(2*pi))*integral f*exp(-i*k*theta) dtheta and Hermitian T_n(f) = (t_(j-k)), lim (1/n)*sum_(k=1..n) F(lambda_k^(n)) = (1/(2*pi))*integral(-pi..pi) F(f(theta)) d theta for every continuous F on [ess inf f, ess sup f]` |
| 388 | `51b71a67` | `Rule` | `Szego limit of the determinant: if f >= 0 and log f is integrable then (det T_n(f))**(1/n)` | `G(f) = exp((1/(2*pi))*integral log f dtheta), the geometric mean of the symbol; the arithmetic mean (1/n)*trace T_n = t_0 is the arithmetic mean, and the arithmetic over geometric mean is the coding-gain limit` |
| 389 | `7af3cfda` | `Rule` | `Strong (second) Szego theorem (verified in closed form): if log f has Fourier coefficients c^_k with sum_(k>=1) k*abs(c^_k)**2 finite then det T_n(f)/G(f)**n` | `E(f) = exp(sum_(k>=1) k*abs(c^_k)**2); for the KMS symbol f = (1 - rho**2)/abs(1 - rho*e**(i*theta))**2 one has c^_k = rho**k/k, G = 1 - rho**2, E = exp(-log(1 - rho**2)) = 1/(1 - rho**2) and det T_n = (1 - rho**2)**(n - 1) = G**n*E exactly for every n` |
| 390 | `51121e87` | `Rule` | `Counting form of Szego` | `the fraction of eigenvalues of T_n(f) inside [a, b] tends to the normalised measure of {theta : a <= f(theta) <= b}; for the KMS symbol the fraction above 1 is arccos(rho)/pi (rho = 0.9: 0.1436, measured 0.1875, 0.1562, 0.1562 at N = 16, 32, 64; rho = 0.5: 0.3333 versus 0.3750, 0.3438, 0.3438 at the same N)` |
| 391 | `c1cd48c6` | `Rule` | `Trace and Frobenius statements: (1/n)*trace T_n = t_0 exactly and (1/n)*norm(T_n)_F**2 = (1/n)*sum_(abs(k)<n) (n - abs(k))*abs(t_k)**2` | `sum_k abs(t_k)**2 = (1/(2*pi))*integral f**2 d theta (Parseval), which is the F(x) = x**2 case of the first Szego theorem` |
| 392 | `8cfe574a` | `Rule` | `Asymptotic equivalence (Gray 2006)` | `sequences A_n and B_n of n x n matrices are asymptotically equivalent (A_n ~ B_n) if norm(A_n)_2 and norm(B_n)_2 are uniformly bounded and the weak norm abs(A_n - B_n) = sqrt(trace((A_n - B_n)*(A_n - B_n)**H)/n) tends to 0; then the eigenvalue distributions agree (lim (1/n)*sum F(alpha_k) = lim (1/n)*sum F(beta_k)) and the relation is preserved by products, sums and (under bounded inverses) inverses` |
| 393 | `80b85222` | `Rule` | `Gray's circulant approximation` | `for an absolutely summable symbol f (Wiener class) the circulant C_n(f) with eigenvalues f(2*pi*m/n) (first column c_k = (1/n)*sum_m f(2*pi*m/n)*exp(2*pi*i*m*k/n)) is asymptotically equivalent to T_n(f); for banded Toeplitz T_n(f) and C_n(f) the weak-norm difference is O(1/sqrt(n))` |
| 394 | `38ef2bef` | `Rule` | `Optimal circulant of T. Chan: c(T) = argmin over circulants of norm(C - T)_F has first column c_k = ((n - k)*t_k + k*t_(k-n))/n (verified for KMS: no random circulant perturbation lowers the Frobenius error); Strang's circulant copies the central n/2 diagonals, c_k = t_k for k <= n/2 and t_(k-n) beyond, and for the KMS matrix norm(T - C_Strang)_F**2` | `2*sum_(e>=1) e*t_e**2 = 2*rho**2/(1 - rho**2)**2 as n -> inf (44.875 for rho = 0.9 at n = 256, 0.8889 for rho = 0.5 at n = 256, verified)` |
| 395 | `35063010` | `Rule` | `Preconditioning (Strang 1986, Chan-Strang 1989)` | `for a positive symbol in the Wiener class the Strang- or Chan-preconditioned matrix C_n**(-1)*T_n has all but a bounded number of eigenvalues in every interval (1 - eps, 1 + eps), and conjugate gradients converges superlinearly with an iteration count independent of n; each iteration costs O(n log n) by FFT` |
| 396 | `91871e70` | `Rule` | `Szego-type consequences for the KLT of stationary processes: the KLT coding gain of a stationary Gaussian sequence increases monotonically in N to the limit AM/GM of the spectral density (arithmetic mean of S over its geometric mean, rho = 0.9: 1/(1 - rho**2) = 5.263 or 7.2125 dB, the limit of the coding-gain table in the real trigonometric catalog) because (1/N) sum log lambda_k` | `mean log S and the arithmetic mean is exact` |
| | | | **Frobenius errors of circulant approximations (computed)** | |
| 397 | `44af99f4` | `Row` | `N = 8` | `Chan 0.6159, Strang 0.7812` |
| 398 | `f45ddf9b` | `Row` | `N = 16` | `Chan 4.8644, Strang 6.0666` |
| 399 | `68631365` | `Row` | `N = 32` | `Chan 19.8759, Strang 24.2660` |
| 400 | `64564126` | `Row` | `N = 64` | `Chan 36.5864, Strang 42.3550` |
| 401 | `dad0de0d` | `Row` | `N = 128` | `Chan 41.5279, Strang 44.8638 (the errors stay bounded, so the weak norm sqrt(error/N) tends to 0)` |


#### P07.C03 Hilbert matrix and Cauchy-type Hankel matrices  (leaves 402..408, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 402 | `87f0f7e1` | `Rule` | `Hilbert matrix definition` | `H_n = (1/(i + j - 1)) (i, j = 1..n) is the Hankel moment matrix of Lebesgue measure on [0, 1], totally positive, symmetric positive definite and a Cauchy matrix with x_i = i, y_j = j - 1` |
| 403 | `52cb72c0` | `Rule` | `Hilbert determinant (verified exactly for n = 1..6)` | `det H_n = c_n**4/c_(2n) with c_n = prod_(i=1..n-1) i!; the values 1, 1/12, 1/2160, 1/6048000, 1/266716800000, 1/186313420339200000 for n = 1..6` |
| 404 | `c59d5fbb` | `Rule` | `Hilbert inverse (verified exactly for n = 1..6)` | `(H_n**(-1))_(ij) = (-1)**(i+j)*(i + j - 1)*C(n + i - 1, n - j)*C(n + j - 1, n - i)*C(i + j - 2, i - 1)**2 are integers; H_3**(-1) = [[9, -36, 30], [-36, 192, -180], [30, -180, 180]]` |
| 405 | `93f729dd` | `Rule` | `Hilbert condition number (computed with a Jacobi eigensolver)` | `cond_2(H_n) = 19.28, 524.06, 1.5514e4, 4.7661e5, 1.4951e7, 4.7537e8, 1.5258e10 for n = 2..8; the ratio of successive values tends to (1 + sqrt(2))**4 = 33.97 (growth e**(3.526*n), Todd 1954), so double precision loses all digits near n = 12` |
| 406 | `521b66ac` | `Rule` | `Hilbert's inequality` | `the infinite matrix (1/(i + j - 1)) is a bounded operator on l2 with norm pi, and norm(H_n)_2 < pi increases to pi very slowly (computed lambda_max: n = 4: 1.5002, 8: 1.6959, 16: 1.8600, 24: 1.9438)` |
| 407 | `922ae542` | `Rule` | `Cauchy matrices` | `det(1/(x_i + y_j)) = prod_(i<j) (x_j - x_i)*(y_j - y_i)/prod_(i,j) (x_i + y_j), the origin of the Hilbert determinant formula; Cauchy-like matrices have displacement rank 1 under the Sylvester operator diag(x)*C + C*diag(y) = 1*1**T` |
| 408 | `bbf7b7cc` | `Rule` | `Positive definite Hankel matrices from moments` | `the Hankel matrix of the moments m_k = 1/(k + 1) is H_n and of m_k = 1/((k + 1)*(k + 2)) (the measure (1 - x) dx on [0, 1]) a positive definite Hilbert-type matrix; the Hankel determinant D_n = det(m_(i+j))_(0<=i,j<n) equals prod_(k<n) h_k with h_k the squared norms of the monic orthogonal polynomials of the measure` |


#### P07.C04 Exact Hankel determinants, circulant and Laplacian examples, Hilbert eigenvalues and prediction error  (leaves 409..419, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 409 | `d33b3ca5` | `Rule` | `Hankel determinants of the Catalan numbers (verified exactly, n = 1..6)` | `det[C_(i+j)]_(0<=i,j<n) = 1 and det[C_(i+j+1)]_(0<=i,j<n) = 1 for every n, the Catalan numbers being the moments of the law (1/(2*pi))*sqrt((4 - x)/x) on (0, 4) (Marchenko-Pastur with ratio 1)` |
| 410 | `5007d04d` | `Rule` | `Hankel determinants of the Bell numbers (verified, n + 1 by n + 1 blocks, n = 0..4` | `1, 1, 2, 12, 288): det[B_(i+j)]_(0<=i,j<=n) = prod_(k=0..n) k!, the moments of the Poisson law with mean 1 (Charlier polynomials with a = 1)` |
| 411 | `81c9ffeb` | `Rule` | `Hankel determinants of the factorials (verified, n = 1..5` | `1, 1, 4, 144, 82944): det[(i + j)!]_(0<=i,j<n) = prod_(k=0..n-1) (k!)**2, the moments of exp(-x) on (0, inf) (Laguerre polynomials, squared norms (k!)**2)` |
| 412 | `72c2e405` | `Rule` | `Hankel determinants of the Motzkin numbers (verified)` | `det[M_(i+j)]_(0<=i,j<n) = 1 for n = 1..5 while det[M_(i+j+1)] takes the values 1, 0, -1, -1, 0, 1, 1, 0, -1, -1, 0, 1 for n = 1..12 (period 6)` |
| 413 | `503e34bd` | `Rule` | `Circulant eigenvalues of a short example (verified)` | `circ(1, 2, 3, 4) has eigenvalues 10, -2 + 2i, -2, -2 - 2i (the DFT of the first column)` |
| 414 | `facccd33` | `Rule` | `Determinant of a bidiagonal circulant (verified, n = 5` | `circ(3, 2, 0, 0, 0) has det 275 and circ(2, 5, 0, 0, 0) has det 3157): det circ(a, b, 0, ..., 0) = a**n - (-b)**n = prod_j (a + b*exp(-2*pi*i*j/n))` |
| 415 | `2aec8c6a` | `Rule` | `Discrete Laplacian (symbol 2 - 2*cos(theta) vanishing at theta = 0)` | `the n x n matrix tridiag(-1, 2, -1) has det = n + 1 (verified n = 1..7) and lambda_min = 2 - 2*cos(pi/(n + 1)) ~ pi**2/(n + 1)**2, so cond_2 ~ 4*(n + 1)**2/pi**2 (measured 32.16, 116.46, 440.69 for n = 8, 16, 32 against 32.83, 117.13, 441.36): vanishing symbols give condition numbers growing like n**2` |
| 416 | `d5253a4d` | `Rule` | `Szego limit with a vanishing symbol: for f = 2 - 2*cos(theta) the geometric mean is G = exp((1/(2*pi))*integral log f) = 1 and (det T_n)**(1/n) = (n + 1)**(1/n)` | `1 = G, but det T_n/G**n = n + 1 -> inf, so the strong Szego limit E(f) is infinite (the Fisher-Hartwig situation: sum k*abs(c^_k)**2 diverges since c^_k = -1/k)` |
| 417 | `dcaf91dc` | `Rule` | `Szego-Kolmogorov prediction error` | `the optimal one-step prediction error of a stationary process with spectral density f is E_N = det T_(N+1)/det T_N, nonincreasing in N and converging to G(f) = exp((1/(2*pi))*integral log f d theta); for the KMS covariance E_0 = 1 and E_N = 1 - rho**2 = G for every N >= 1 (verified through the Levinson recursion), the AR(1) process being exactly one-step predictable from its past value` |
| 418 | `c9d3ebe9` | `Rule` | `Eigenvalues of small Hilbert matrices (computed)` | `H_3: 1.408319, 0.1223271, 0.00268734; H_4: 1.500214, 0.1691412, 0.006738274, 9.67023e-05; H_5: 1.567051, 0.2085342, 0.01140749, 0.000305898, 3.287929e-06 (the products of the eigenvalues equal the determinants 1/2160, 1/6048000, 1/266716800000)` |
| 419 | `b7a4ee19` | `Rule` | `Gershgorin and row-sum bounds for Toeplitz matrices` | `every eigenvalue of T_n(f) lies in [t_0 - 2*sum_(k>=1) abs(t_k), t_0 + 2*sum_(k>=1) abs(t_k)] and lambda_max <= sum_k abs(t_k) for Hermitian T_n (KMS: 1 + 2*rho/(1 - rho) = (1 + rho)/(1 - rho), the exact limit of lambda_max)` |


#### P07.C05 Toeplitz operator theory behind the discrete statements (Wiener-Hopf, Nehari, Avram-Parter)  (leaves 420..426, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 420 | `0e1731d6` | `Rule` | `Singular value distribution (Avram 1988, Parter 1986): for a bounded symbol f the singular values of the (not necessarily Hermitian) Toeplitz sections T_n(f) are distributed like abs(f): (1/n)*sum_k G(sigma_k(T_n))` | `(1/(2*pi))*integral G(abs(f(theta))) d theta for continuous G, the non-Hermitian analogue of the first Szego theorem` |
| 421 | `c437a638` | `Rule` | `Eigenvalues of non-Hermitian banded Toeplitz matrices` | `the limiting eigenvalue distribution is not given by the symbol on the unit circle but by a curve determined by the roots of f(z) - lambda = 0 (Schmidt-Spitzer theorem); for the tridiagonal case with b*c > 0 the eigenvalues are real and lie on an interval although the symbol traces an ellipse (verified above), the standard example of Toeplitz non-normality` |
| 422 | `eb09e30a` | `Rule` | `Invertibility of the infinite Toeplitz operator (Gohberg-Krein, Coburn)` | `T(f) on l2 is Fredholm iff f has no zero on the circle and then its index is minus the winding number of f; T(f) is invertible iff f has no zero and winding number 0, and the matrices T_n(f) of a Wiener-class symbol with this property have uniformly bounded inverses (Baxter's theorem)` |
| 423 | `9161c6b1` | `Rule` | `Wiener-Hopf factorisation` | `for a positive symbol f in the Wiener class f = f_+*f_- with f_+(z) = exp(sum_(k>=1) c^_k*z**k + c^_0/2) analytic in the disc, G(f) = exp(c^_0), and T_n(f) = L_n*L_n**H + O(1) with the lower triangular Toeplitz L_n of the coefficients of f_+; the KMS case has f_+(z) = sqrt(1 - rho**2)/(1 - rho*z), consistent with the Cholesky factor rho**(i-j)` |
| 424 | `545b5f7e` | `Rule` | `Nehari theorem` | `the norm of the Hankel operator with symbol phi equals the distance in L-infinity from phi to H-infinity (Nehari 1957), and the AAK theorem gives the same for all singular values; on the sequence side a Hankel matrix with entries h_(i+j) is bounded on l2 iff the sequence is the sequence of Fourier coefficients of a bounded function` |
| 425 | `4a20743c` | `Rule` | `Fisher-Hartwig symbols` | `symbols with zeros or jumps have determinants asymptotics of the form det T_n(f) ~ G**n*n**(alpha**2 - beta**2)*E (Fisher-Hartwig; a zero of order 2*alpha and a jump parameter beta); for the discrete Laplacian symbol 2 - 2*cos(theta) = abs(1 - e**(i*theta))**2 one has alpha = 1, beta = 0, G = 1 and the exact determinant n + 1 ~ n**(alpha**2) with E = 1 (verified above)` |
| 426 | `e7fa2568` | `Rule` | `Block and multidimensional Toeplitz` | `the 2D analogue (BTTB matrices) has eigenvalue distribution given by the 2D symbol f(theta_1, theta_2) (Tyrtyshnikov-Zamarashkin), the multilevel circulant approximation is diagonalised by the 2D FFT, and the Szego-type results hold with the 2D normalised measure; preconditioner clustering holds for positive symbols but is not superlinear in general for multilevel matrices` |


#### P07.C06 Structured Toeplitz/circulant algebra beyond one dimension, and Hankel-based Prony methods  (leaves 427..431, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 427 | `0a0ff478` | `Rule` | `Block circulant with circulant blocks (BCCB, verified for 3 x 4 blocks to 1e-14)` | `the matrix with C_((a,b),(a',b')) = c[(a - a') mod K, (b - b') mod L] has the two-dimensional Fourier modes exp(2*pi*i*(u*a/K + v*b/L)) as eigenvectors and the 2D DFT of the array c as eigenvalues, so BCCB products and inverses cost O(K*L*log(K*L)) (the 2D version of circulant diagonalisation)` |
| 428 | `5f9b87a6` | `Rule` | `Kronecker-sum structure (verified, n = 4)` | `the two-dimensional discrete Laplacian T x I + I x T with T = tridiag(-1, 2, -1) has the n**2 eigenvalues lambda_a + lambda_b (a, b = 1..n) with lambda_a = 2 - 2*cos(a*pi/(n + 1)) (maximum error 2.3e-14), and the eigenvectors are the products of the 1D sine vectors, the DST-I of both indices` |
| 429 | `219217c9` | `Rule` | `Prony pencil (verified exactly for h_k = 1*2**k + 2*(-3)**k - (1/2)**k)` | `the Hankel matrices H_0 = (h_(i+j)) and H_1 = (h_(i+j+1)) of order r = 3 satisfy det(H_1 - z*H_0) = 0 exactly at the nodes z = 2, -3, 1/2 (nonzero at z = 1: -11025/4, with det H_0 = -11025/8), i.e. the nodes of an exponential sum are the generalised eigenvalues of the Hankel pencil (matrix pencil, ESPRIT and Prony methods in the noiseless case)` |
| 430 | `282f2ae2` | `Rule` | `Hankel low-rank structure for exponential sums` | `the amplitudes follow from the Vandermonde solve once the nodes are known, h_k = sum_i c_i*z_i**k with c_i obtained from the first r samples; for noisy data the Hankel matrix is made rank r by a truncated SVD (Eckart-Young), with Cadzow denoising iterating the alternation (low-rank projection, Hankel averaging) until convergence (stated as published)` |
| 431 | `1dd35409` | `Rule` | `Toeplitz solves with Gohberg-Semencul and Levinson at scale` | `one Levinson solve (O(n**2)) gives the two vectors of the Gohberg-Semencul formula and every further solve costs O(n log n) by FFT-based triangular Toeplitz products, while superfast methods (Bitmead-Anderson, Ammar-Gragg) reach O(n log**2 n) per solve` |


#### P07.C07 Two more exact Toeplitz and Hankel determinants  (leaves 432..433, 2 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 432 | `34078369` | `Rule` | `Moving-average determinant (verified exactly for n = 1..7, rho = 1/2)` | `det tridiag(rho, 1 + rho**2, rho)_n = sum_(k=0..n) rho**(2*k) = (1 - rho**(2*n+2))/(1 - rho**2); it tends to 1/(1 - rho**2) = E(f) for f = abs(1 + rho*e**(i*theta))**2, G(f) = 1, in agreement with the strong Szego theorem with log-coefficients c^_k = (-1)**(k+1)*rho**k/k` |
| 433 | `04911047` | `Rule` | `Hankel determinants of the Gaussian moments (verified, n = 1..5` | `1, 1, 2, 12, 288): det[m_(i+j)]_(0<=i,j<n) = prod_(k<n) k! for m_(2*j) = (2*j - 1)!!, m_odd = 0, the squared norms of the monic Hermite polynomials being k!, the same values as for the Bell numbers (Poisson mean 1)` |


#### P07.C08 Hadamard bound for Toeplitz sections  (leaves 434..434, 1 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 434 | `c66312bf` | `Rule` | `Hadamard inequality for positive definite Toeplitz sections` | `det T_n <= t_0**n with equality iff T_n is diagonal, so the geometric mean of the eigenvalues never exceeds the arithmetic mean t_0; for the KMS matrix det T_n = (1 - rho**2)**(n - 1) <= 1 and the gap measures the correlation that the KLT removes (this is the coding-gain inequality AM >= GM)` |


### Part P08 — DISCRETE ZAK AND WEIL-BREZIN TRANSFORMS  (leaves 435..459)


#### P08.C01 Finite Zak transform on Z_N with N = K*L  (leaves 435..444, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 435 | `52704bd8` | `Rule` | `Finite Zak transform` | `(Z x)[n, m] = sum_(l=0..L-1) x[(n + l*K) mod N]*exp(-2*pi*i*l*m/L) for n in Z_K and m in Z_L (a K x L array); for each residue n it is the L-point DFT of the decimated sequence x[n + l*K], i.e. the polyphase decomposition followed by DFTs, computed in K FFTs of length L with cost O(N log L)` |
| 436 | `45aeba9b` | `Rule` | `Zak vectors` | `with u_(n,m)[j] = 1 if j = n + l*K with the phase exp(2*pi*i*l*m/L) and 0 otherwise (j = n + l*K, 0 <= n < K), the Zak coefficient is (Z x)[n, m] = <x, u_(n,m)>; the K*L vectors u_(n,m) form an orthogonal basis of C**N with norm**2 = L, the joint eigenbasis of the commuting operators shift-by-K and modulation-by-L` |
| 437 | `0363c125` | `Rule` | `Inversion (verified)` | `x[n + l*K] = (1/L)*sum_(m=0..L-1) (Z x)[n, m]*exp(2*pi*i*l*m/L); Parseval (verified to 1e-9): sum_(n,m) abs((Z x)[n, m])**2 = L*sum_j abs(x[j])**2, so Z/sqrt(L) is unitary from C**N onto C**(K x L)` |
| 438 | `32b20e2e` | `Rule` | `Quasi-periodicity (verified for (K, L) = (3, 4), (4, 3), (2, 6), (5, 1), (1, 5))` | `extending n beyond [0, K) by the same formula, (Z x)[n + K, m] = exp(2*pi*i*m/L)*(Z x)[n, m] and (Z x)[n, m + L] = (Z x)[n, m]; a Zak transform is determined by its values on the fundamental K x L rectangle` |
| 439 | `85a969db` | `Rule` | `Diagonalisation of the commuting translations (verified)` | `shift by K, (S_K x)[j] = x[j - K], multiplies Zx by exp(-2*pi*i*m/L); modulation by L, (M_L x)[j] = x[j]*exp(2*pi*i*L*j/N) = x[j]*exp(2*pi*i*j/K), multiplies Zx by exp(2*pi*i*n/K); both act diagonally, which is why every operator commuting with them is a pointwise multiplier in the Zak domain` |
| 440 | `da6a8b11` | `Rule` | `Special values (verified)` | `Z(delta_0)[n, m] = delta_(n,0) for all m; Z(constant 1)[n, m] = L*delta_(m,0); the column m = 0 is the K-periodisation sum_l x[n + l*K] and the row n = 0 is the L-point DFT of the samples x[l*K] (Poisson summation in Zak form)` |
| 441 | `f84d2fb2` | `Rule` | `Zak form of the Fourier transform (verified)` | `with X = DFT_N(x) and Zak parameters swapped, (Z_(L,K) X)[p, q] = K*exp(-2*pi*i*n0*p/N)*(Z_(K,L) x)[n0, p] with n0 = (-q) mod K, so the DFT is a rotation by 90 degrees of the (n, m) array up to unimodular phases and the factor K` |
| 442 | `bc4cdca4` | `Rule` | `Cooley-Tukey in Zak language (verified through the previous identity)` | `X[p + l*L] = sum_(n=0..K-1) exp(-2*pi*i*n*(p/N + l/K))*(Z x)[n, p], i.e. the four-step FFT: L-point DFTs of the polyphase components (Zak), twiddle factors exp(-2*pi*i*n*p/N), then K-point DFTs` |
| 443 | `5a7beeee` | `Rule` | `Real structure` | `if x is real then (Z x)[n, -m] = conj((Z x)[n, m]) (indices mod L), so only m = 0..floor(L/2) are independent; for Hermitian-symmetric x the array has the matching symmetry in n` |
| 444 | `f9137473` | `Rule` | `Unitary form and cost` | `U x = (1/sqrt(L))*Z x is unitary, the inverse is U**H, both O(N log L); for K = 1 (L = N) the Zak transform is the DFT and for L = 1 it is the identity` |


#### P08.C02 Zak transform and Gabor systems at critical sampling (finite case)  (leaves 445..449, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 445 | `83ca3572` | `Rule` | `Gabor analysis through the Zak transform (verified to 1.6e-14)` | `for the atoms g_(k,l)[j] = g[j - k*K]*exp(2*pi*i*l*L*j/N), k in Z_L, l in Z_K (N = K*L atoms, critical sampling), <x, g_(k,l)> = (1/L)*sum_(n,m) (Z x)[n, m]*conj((Z g)[n, m])*exp(2*pi*i*k*m/L)*exp(-2*pi*i*l*n/K), a two-dimensional DFT of the product Zx*conj(Zg), so the critical Gabor analysis costs one 2D FFT` |
| 446 | `611093ce` | `Rule` | `Frame operator at critical sampling (verified to 8e-14)` | `the frame operator is diagonal on the Zak vectors u_(n,m) with eigenvalues K*abs((Z g)[n, m])**2, so the frame bounds are A = K*min abs(Zg)**2 and B = K*max abs(Zg)**2 and the system is a frame iff Zg has no zero on the K x L array` |
| 447 | `196c7323` | `Rule` | `Orthonormal Gabor basis criterion (verified on a random unimodular Zg)` | `the atoms g_(k,l) form an orthonormal basis of C**N iff abs((Z g)[n, m])**2 = 1/K for all (n, m); given any unimodular array Zt the window g[n + l*K] = (1/L)*sum_m (sqrt(1/K)*Zt[n, m])*exp(2*pi*i*l*m/L) has orthonormal Gabor atoms (the Gram matrix equals I to 1.2e-15)` |
| 448 | `55d7be5e` | `Rule` | `Dual window at critical sampling` | `the canonical dual window g~ = S**(-1)*g has Zak transform (Z g~)[n, m] = 1/(K*conj((Z g)[n, m])) because S acts as multiplication by K*abs(Zg)**2; the dual is unique since a critical Gabor frame is a Riesz basis (the Wexler-Raz and Janssen statements for oversampled systems are in the time-frequency catalog)` |
| 449 | `0bd71bb0` | `Rule` | `Periodised Gaussian on Z_12 with (K, L) = (4, 3)` | `g[n] = exp(-pi*min(n, 12 - n)**2/12) has min abs(Zg) = 0.3508 > 0 (computed), so its critical Gabor system is a basis; for the continuous Gaussian Zg has exactly one zero in the unit cell, at (1/2, 1/2), consistent with the Balian-Low obstruction below` |


#### P08.C03 Continuous Zak (Weil-Brezin) transform and the Balian-Low obstruction  (leaves 450..455, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 450 | `66ca7444` | `Rule` | `Zak transform on R (a = 1)` | `(Zf)(t, omega) = sum_(k in Z) f(t + k)*exp(-2*pi*i*k*omega), quasi-periodic: (Zf)(t + 1, omega) = exp(2*pi*i*omega)*(Zf)(t, omega) and periodic in omega; it is a unitary map from L2(R) onto L2([0, 1)**2) (integral integral abs(Zf)**2 dt d omega = integral abs(f)**2 dt) and is called the Weil-Brezin transform in the representation-theoretic literature (Weil 1964, Brezin 1970), where it intertwines the Heisenberg group action with the multiplication action of the nilmanifold` |
| 451 | `befa57e8` | `Rule` | `Weil-Brezin and the finite case` | `the finite Zak transform on Z_N is the restriction of the same construction to the finite Heisenberg group of Z_N (the finite Weil representation of SL(2, Z_N) acts on it, see the finite LCT in the time-frequency catalog), so the formulas above are the exact finite counterparts of the continuous ones` |
| 452 | `563f5094` | `Rule` | `Zak transform of the Fourier transform (continuous, standard)` | `(Z f^)(t, omega) = exp(2*pi*i*t*omega)*(Zf)(omega, -t), the continuous analogue of the finite rotation above; the Zak transform therefore turns the Fourier transform into a rotation of the unit square` |
| 453 | `d01ecaf2` | `Rule` | `Gaussian and theta functions` | `for f(t) = exp(-pi*t**2) the Zak transform is a Jacobi theta function, (Zf)(t, omega) = sum_k exp(-pi*(t + k)**2 - 2*pi*i*k*omega), and its only zero in the unit cell is at (t, omega) = (1/2, 1/2)` |
| 454 | `51f63323` | `Rule` | `Balian-Low obstruction (standard)` | `a continuous function Zf that is quasi-periodic in this sense must vanish somewhere in the unit cell (the winding number of the phase around the cell boundary is nonzero), so no function with continuous Zak transform generates a critically sampled Gabor orthonormal basis; for finite Z_N no such obstruction exists (a unimodular Zt above gives bases with nonzero Zak)` |
| 455 | `eb49f637` | `Rule` | `Gabor atoms in the continuous Zak domain` | `Z(M_n T_m g)(t, omega) = exp(2*pi*i*n*t)*exp(-2*pi*i*m*omega)*(Zg)(t, omega) for the critical lattice (a = b = 1), so {M_n T_m g} is an orthonormal basis iff abs(Zg) = 1 almost everywhere and a frame iff 0 < A <= abs(Zg)**2 <= B (Janssen, Zibulski-Zeevi), the continuous counterpart of the finite criteria above` |


#### P08.C04 Zak transform of unit shifts and unit modulations (full Heisenberg action on the Zak domain)  (leaves 456..459, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 456 | `1e88a831` | `Rule` | `Unit shift (verified to 1.8e-15, K = 4, L = 3): (Z S_1 x)[n, m] = (Z x)[n - 1, m] for n >= 1 and (Z S_1 x)[0, m] = exp(-2*pi*i*m/L)*(Z x)[K - 1, m], the shift x[j]` | `x[j - 1] acts on the Zak array as a cyclic shift in n with a phase on the wrap-around column` |
| 457 | `943d7ef1` | `Rule` | `Unit modulation (verified to 2.4e-15)` | `(Z M_1 x)[n, m] = exp(2*pi*i*n/N)*(Z x)[n, m - 1 mod L] for (M_1 x)[j] = x[j]*exp(2*pi*i*j/N), a cyclic shift in m with a phase depending on n` |
| 458 | `73c39da9` | `Rule` | `Commutation relation` | `with the unit shift S and unit modulation M one has S*M = exp(-2*pi*i/N)*M*S (the finite Heisenberg relation), while S_K and M_L (with N = K*L) commute exactly, which is what makes the Zak domain a joint diagonalisation of the lattice shifts` |
| 459 | `879d1f2f` | `Rule` | `Zak transform and decimation` | `the K-fold decimation x[K*l] is the inverse DFT over m of the row (Zx)[0, .] and the m = 0 column is the K-periodisation, so the Zak array contains both the decimated sequence and its aliasing sum as slices` |


### Part P09 — SLEPIAN (DPSS) SEQUENCES: EIGENSTRUCTURE, CONCENTRATION TABLES, MULTITAPER AND PROLATE LINK  (leaves 460..511)


#### P09.C01 Definition and algebraic structure  (leaves 460..484, 25 leaves)

| ord | key | kind | expression | eigenvalue lambda_k of the prolate matrix (computed with a Jacobi eigensolver on the tridiagonal matrix and Rayleigh quotients v**T*P*v; 9 digits) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 460 | `e2086c1d` | `Rule` | `Prolate matrix` | `P = (sin(2*pi*W*(m - n))/(pi*(m - n))) with diagonal 2*W (m, n = 0..N-1, 0 < W < 1/2) is the N x N symmetric Toeplitz matrix of the ideal band-limiting operator restricted to time-limited sequences; its eigenvalues are simple and satisfy 1 > lambda_0 > lambda_1 > ... > lambda_(N-1) > 0 (Slepian 1978), and the unit eigenvectors v_k are the Slepian (DPSS) vectors` |
| 461 | `3017be1d` | `Rule` | `Concentration meaning` | `lambda_k = v_k**T*P*v_k = the fraction of the energy of v_k inside the band abs(f) <= W, the eigenvalues are the squared cosines of the principal angles between the N-dimensional space of sequences supported on {0..N-1} and the space of sequences band-limited to abs(f) <= W, and lambda_0 is the maximal fraction attainable (Slepian-Pollak, Landau-Pollak)` |
| 462 | `4178e831` | `Rule` | `Orthogonality in both senses` | `v_j**T*v_k = delta_jk and v_j**T*P*v_k = lambda_k*delta_jk, so the Slepian vectors are orthogonal on the time support and orthogonal on the band; sum_k v_k*v_k**T = I and sum_k lambda_k*v_k*v_k**T = P` |
| 463 | `b60cadc3` | `Rule` | `Tridiagonal commuting matrix (verified` | `N = 32, W = 3/32, max abs(P*T - T*P) = 5.3e-15 for entries of T up to 200): T has diagonal ((N - 1 - 2*n)/2)**2*cos(2*pi*W) (n = 0..N-1) and off-diagonal entries n*(N - n)/2 between positions n - 1 and n (n = 1..N-1); it has simple eigenvalues and the same eigenvectors as P, with the eigenvalue order of T equal to the decreasing order of lambda_k (verified for N = 32, NW = 3)` |
| 464 | `80324b01` | `Rule` | `Parity and zero crossings (verified for k = 0..7)` | `v_k[N - 1 - n] = (-1)**k*v_k[n] to 2.5e-14 and v_k has exactly k sign changes; the eigenvector computation therefore splits into an even and an odd tridiagonal problem of half size` |
| 465 | `6fd87377` | `Rule` | `Trace identities (verified)` | `sum_k lambda_k = trace P = 2*N*W exactly (N = 32, NW = 3: 6.000000000000) and sum_k lambda_k**2 = trace(P**2) = sum_(m,n) P_mn**2, so about 2*N*W eigenvalues are close to 1` |
| 466 | `4cee1ea2` | `Rule` | `Spectral form of the eigenproblem (verified` | `N = 16, NW = 2, residual 1.3e-15 to 5.7e-15 for k = 0, 1, 2): the DTFT V_k(f) = sum_n v_k[n]*exp(-2*pi*i*f*n) satisfies integral(-W..W) D_N(f - f')*V_k(f') df' = lambda_k*V_k(f) with D_N(f) = sum_(n=0..N-1) exp(-2*pi*i*f*n) = exp(-i*pi*(N - 1)*f)*sin(pi*N*f)/sin(pi*f), the Dirichlet kernel` |
| 467 | `da2d8370` | `Rule` | `Bandlimited extension (DPSS in l2(Z))` | `s_k[n] = (1/sqrt(lambda_k))*sum_(m=0..N-1) P_(nm)*v_k[m] for all integers n, P_(nm) = sin(2*pi*W*(n - m))/(pi*(n - m)), is a unit-energy sequence band-limited to abs(f) <= W whose fraction of energy on {0..N-1} equals lambda_k, and {s_k} is orthonormal in l2(Z) (Slepian's discrete prolate spheroidal sequences proper; the time-limited v_k are the Slepian basis)` |
| 468 | `2b8dba81` | `Rule` | `Modulated and complementary bands (verified N = 12, W = 0.1 and 0.4` | `errors 3.8e-15 and 2.2e-15): the band centred at f0 with half width W has the eigenvectors exp(2*pi*i*f0*n)*v_k with the same eigenvalues, and the complementary band is I - P, so lambda_k(N, 1/2 - W) = 1 - lambda_(N-1-k)(N, W) with eigenvectors (-1)**n*v_(N-1-k) (particle-hole symmetry of the spectrum)` |
| 469 | `0a3c854d` | `Rule` | `Dimension theorem (Landau-Pollak)` | `the number of eigenvalues above any fixed threshold is 2*N*W + o(N), so sequences of length N and bandwidth W are approximately 2*N*W-dimensional and the transition region (eigenvalues between epsilon and 1 - epsilon) has width O(log N)` |
| 470 | `65e2d0fd` | `Rule` | `Counting in the transition region` | `the number of DPSS eigenvalues in (epsilon, 1 - epsilon) grows like (2/pi**2)*log(N)*log((1 - epsilon)/epsilon) (Landau-Widom type asymptotics) and non-asymptotic bounds on it of the same logarithmic order and bounds on how close the first about 2*N*W eigenvalues are to 1 and the last about N - 2*N*W are to 0 are proved by Karnik-Romberg-Davenport (2020, arXiv 2006.00427, abstract read); measured counts for N = 64: exactly four eigenvalues in (0.01, 0.99) for NW = 1, 2, 3 and 4` |
| 471 | `fe08eff0` | `Rule` | `Extreme eigenvalue asymptotics (verified numerically)` | `for fixed k and large c = pi*N*W the eigenvalue deficit is 1 - lambda_k ~ sqrt(pi)*2**(3*k + 2)*c**(k + 1/2)*exp(-2*c)/k! (Slepian 1965); at NW = 4 (c = 12.566): k = 0: 2.54e-10 (N = 64) and 2.84e-10 (N = 128) versus 3.06e-10; k = 1: 2.46e-8 and 2.69e-8 versus 3.07e-8; k = 2: 1.11e-6 and 1.18e-6 versus 1.55e-6; k = 3: 3.0e-5 and 3.2e-5 versus 5.2e-5` |
| 472 | `a4176637` | `Rule` | `Convergence rate in N` | `the differences lambda_6(N) - lambda_6(2N) are 0.01068, 0.00249, 0.00061 for N = 16, 32, 64 (ratios 4.3 and 4.1) and for lambda_7 0.01237, 0.00265, 0.00064, so lambda_k(N, NW/N) converges to the prolate spheroidal wave function eigenvalue lambda_k(c = pi*NW) like O(1/N**2) (measured)` |
| 473 | `99d0906b` | `Rule` | `Zeroth eigenvector concentration` | `for the first taper the out-of-band energy fraction 1 - lambda_0 is 1.9e-2 (NW = 1), 5.6e-5 (NW = 2), 1.3e-7 (NW = 3), 2.5e-10 (NW = 4) at N = 64, a decrease by a factor of about 300 to 500 per unit of NW` |
| | | | **N = 64** | |
| 474 | `8b2d8d09` | `Row` | `NW = 1: lambda_0, lambda_1, lambda_2` | `0.981078038, 0.749710493, 0.243526413` |
| 475 | `aeae8091` | `Row` | `NW = 2: lambda_0..lambda_4` | `0.999943696, 0.997585663, 0.959573790, 0.722022775, 0.274441780` |
| 476 | `155c92de` | `Row` | `NW = 3: lambda_0..lambda_6` | `0.999999873, 0.999991152, 0.999723369, 0.995004912, 0.946584184, 0.708339465, 0.289332505` |
| 477 | `b5d84a53` | `Row` | `NW = 4: lambda_0..lambda_8` | `1.000000000 (1 - 2.54e-10), 0.999999975, 0.999998895, 0.999969658, 0.999436550, 0.992710116, 0.937468605, 0.699685077, 0.298617443` |
| 478 | `3d4856e6` | `Row` | `Sum of all eigenvalues` | `2.000000000, 4.000000000, 6.000000000, 8.000000000 for NW = 1, 2, 3, 4` |
| 479 | `6bfde6c4` | `Row` | `Number of eigenvalues above 1/2` | `2, 4, 6, 8 for NW = 1, 2, 3, 4` |
| | | | **N = 32, NW = 3** | |
| 480 | `ba277a98` | `Row` | `lambda_0..lambda_7` | `0.9999998944, 0.9999922676, 0.9997476280, 0.9952733276, 0.9479337843, 0.7099511051, 0.2879348602, 0.0533026885` |
| | | | **Convergence to the prolate spheroidal limit at NW = 4 (lambda_0..lambda_9)** | |
| 481 | `f45ddf9b` | `Row` | `N = 16` | `1.00000000, 1.00000000, 0.99999979, 0.99999103, 0.99975601, 0.99561176, 0.95064189, 0.71470396, 0.28529604, 0.04935811` |
| 482 | `68631365` | `Row` | `N = 32` | `1.00000000, 0.99999998, 0.99999917, 0.99997541, 0.99951211, 0.99331913, 0.93996084, 0.70233030, 0.29626114, 0.06077925` |
| 483 | `64564126` | `Row` | `N = 64` | `1.00000000, 0.99999998, 0.99999890, 0.99996966, 0.99943655, 0.99271012, 0.93746860, 0.69968508, 0.29861744, 0.06339042` |
| 484 | `dad0de0d` | `Row` | `N = 128` | `1.00000000, 0.99999997, 0.99999882, 0.99996809, 0.99941675, 0.99255602, 0.93685567, 0.69904653, 0.29918687, 0.06402999` |


#### P09.C02 Prolate spheroidal wave functions and the continuous link  (leaves 485..489, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 485 | `86226444` | `Rule` | `Prolate spheroidal wave functions (PSWF)` | `psi_k(x; c) on [-1, 1] are the eigenfunctions of the sinc-kernel operator integral(-1..1) sin(c*(x - y))/(pi*(x - y))*psi(y) dy = lambda_k(c)*psi(x), orthogonal on [-1, 1] and on the real line, and the eigenfunctions of the commuting differential operator d/dx((1 - x**2) d psi/dx) - c**2*x**2*psi = -chi_k*psi (Slepian-Pollak 1961); lambda_k(c) = (2*c/pi)*(R_(0k)^(1)(c, 1))**2 in terms of the radial prolate function (standard)` |
| 486 | `c8e3bc86` | `Rule` | `DPSS to PSWF limit: for N` | `inf with N*W fixed the DPSS eigenvalues converge to lambda_k(c) with c = pi*N*W and the Slepian vectors v_k[n] converge to samples psi_k(x_n; c) at x_n = (2*n - (N - 1))/N (time-bandwidth parameter c = pi*N*W; measured O(1/N**2) convergence above)` |
| 487 | `33c1bd4e` | `Rule` | `Large time-bandwidth limit (Hermite regime): for c` | `inf and fixed k the PSWF becomes the Hermite function psi_k(x; c) ~ exp(-c*x**2/2)*H_k(sqrt(c)*x), so the DPSS vectors near the centre are Hermite functions of width 1/sqrt(c); verified at N = 64, NW = 8: v_0, v_1, v_2 differ from the scaled Hermite functions by at most 2.7e-3, 4.8e-3, 8.3e-3 (with maximum amplitudes 0.294, 0.254, 0.242) and lambda_0..lambda_2 equal 1 to 10 digits` |
| 488 | `b060b160` | `Rule` | `Counts of well-concentrated functions` | `since lambda_k(c) is close to 1 for k < 2*c/pi = 2*N*W and close to 0 for larger k, the PSWF/DPSS bases are efficient bases for time-limited and bandlimited signals, with 2*N*W + O(log N) terms enough for any prescribed accuracy (Landau-Pollak)` |
| 489 | `52c888db` | `Rule` | `Kaiser window as the cheap approximation (measured, N = 64, symmetric Kaiser window)` | `with beta = pi*N*W the out-of-band energy fraction is 9.6e-5, 3.6e-7, 1.5e-9 for NW = 2, 3, 4 versus 5.6e-5, 1.3e-7, 2.5e-10 for the exact v_0 (factors 1.7, 2.8, 5.9), so Kaiser is a good cheap substitute at moderate NW; the exact v_0 costs O(N) per vector by the tridiagonal problem` |


#### P09.C03 Multitaper estimation with Slepian tapers (Thomson 1982)  (leaves 490..497, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 490 | `f2ec7af7` | `Rule` | `Multitaper spectrum` | `S_mt(f) = (1/K)*sum_(k=0..K-1) abs(y_k(f))**2 with y_k(f) = sum_n v_k[n]*x[n]*exp(-2*pi*i*f*n); taking K = 2*N*W - 1 tapers (or K <= 2*N*W) keeps all tapers above the threshold lambda_(K-1) >= 0.93 for NW = 2, 3, 4 at N = 64 (lambda_2 = 0.9596, lambda_4 = 0.9466, lambda_6 = 0.9375), the resolution is the bandwidth 2*W in cycles per sample and the estimate has about 2*K degrees of freedom` |
| 491 | `1c580493` | `Rule` | `Variance reduction` | `the K eigenspectra of a white Gaussian sequence are uncorrelated (E[y_j*conj(y_k)] = sigma**2*sum_n v_j[n]*v_k[n] = 0 for j != k), so the variance of S_mt at a frequency away from 0 and 1/2 is about sigma**4/K, a factor K below the single-taper periodogram variance sigma**4, at the price of a bandwidth 2*W = 2*NW/N instead of 1/N` |
| 492 | `712fd024` | `Rule` | `Adaptive weighting (Thomson)` | `S_a(f) = sum_k d_k(f)**2*abs(y_k(f))**2/sum_k d_k(f)**2 with weights d_k(f) = sqrt(lambda_k)*S(f)/(lambda_k*S(f) + (1 - lambda_k)*sigma_B**2) where sigma_B**2 is the broadband (out-of-band) variance and S(f) is solved by iteration; it down-weights the poorly concentrated high-order tapers where the spectrum has large dynamic range (recalled)` |
| 493 | `8db43e80` | `Rule` | `Harmonic F-test for lines (Thomson)` | `with U_k(0) = sum_n v_k[n] and mu^(f) = sum_k U_k(0)*y_k(f)/sum_k U_k(0)**2 the statistic F(f) = (K - 1)*abs(mu^(f))**2*sum_k U_k(0)**2/sum_k abs(y_k(f) - mu^(f)*U_k(0))**2 has an F distribution with 2 and 2*K - 2 degrees of freedom under the null of no line at f; odd-order Slepian tapers have U_k(0) = 0 and do not enter mu^ (recalled)` |
| 494 | `376caa0a` | `Rule` | `Sine multitaper (Riedel-Sidorenko)` | `the tapers v_k[n] = sqrt(2/(N + 1))*sin(pi*(k + 1)*(n + 1)/(N + 1)) are the rows of the orthonormal DST-I matrix, with a computable closed form and approximately Slepian concentration for the first few k at the cost of a slightly less compact main lobe` |
| 495 | `5a6fb404` | `Rule` | `Software convention (SciPy documentation)` | `scipy.signal.windows.dpss(M, NW, Kmax = None, sym = True, norm = None, return_ratios = False) uses the tridiagonal eigenvector formulation of Slepian (1978) with half bandwidth NW such that 2*NW = BW*M (BW the bandwidth in cycles per sample); it returns Kmax windows of orders 0..Kmax-1 normalised in the l2 norm (norm = 2) or one window scaled by the maximum with a correction M**2/(M**2 + NW) for even M ('approximate') or an FFT subsample shift ('subsample'); return_ratios gives the concentration ratios lambda_k` |
| 496 | `3c577f1d` | `Rule` | `Cost of the DPSS computation` | `all K eigenpairs of the tridiagonal matrix cost O(N*K) by bisection and inverse iteration (versus O(N**3) for the dense prolate matrix), each concentration ratio is a Rayleigh quotient v**T*P*v or an FFT-based band energy in O(N log N), and the multitaper estimate needs K FFTs` |
| 497 | `21134586` | `Rule` | `Numerical caution` | `the dense prolate matrix has eigenvalues extremely close to 0 and to 1 so the directly computed small eigenvalues are inaccurate (absolute error about 1e-16), and the deficit 1 - lambda_k should be computed from the complementary band energy v**T*(I - P)*v or from the asymptotic formula; the tridiagonal route gives eigenvectors to full relative accuracy` |


#### P09.C04 Small DPSS tables, vector entries and a prolate cross-check  (leaves 498..505, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 498 | `7464f389` | `Rule` | `DPSS vectors for N = 8, NW = 2 (W = 1/4, computed, unit norm, sign` | `positive sum for even k, positive slope for odd k): lambda_0 = 0.99998385 with v_0 = (0.049867, 0.190472, 0.395302, 0.552241, 0.552241, 0.395302, 0.190472, 0.049867); lambda_1 = 0.99886186 with v_1 = (-0.172630, -0.419463, -0.493849, -0.224416, 0.224416, 0.493849, 0.419463, 0.172630)` |
| 499 | `1f7dfa22` | `Rule` | `DPSS vectors for N = 8, NW = 2, orders 2 and 3` | `lambda_2 = 0.97145189 with v_2 = (0.382038, 0.489736, 0.143358, -0.306029, -0.306029, 0.143358, 0.489736, 0.382038); lambda_3 = 0.74217815 with v_3 = (-0.567238, -0.218928, 0.281599, 0.225862, -0.225862, -0.281599, 0.218928, 0.567238) (v_k has k sign changes, parity (-1)**k)` |
| 500 | `299637a0` | `Rule` | `Eigenvalues for N = 16, NW = 2 (computed)` | `0.999956556, 0.997931629, 0.962346430, 0.726247397, 0.270951280, 0.039607572 for k = 0..5` |
| 501 | `0f53f64e` | `Rule` | `Half-integer time-bandwidth products at N = 64 (computed)` | `NW = 2.5: lambda_0..lambda_6 = 0.999997277, 0.999846548, 0.996266860, 0.952425962, 0.714274792, 0.282906189, 0.049316650 (five eigenvalues above 1/2); NW = 3.5: 0.999999994, 0.999999522, 0.999981794, 0.999584410, 0.993818210, 0.941675602, 0.703593927, 0.294435818, 0.059382780 (seven above 1/2); in all tested cases the number of eigenvalues above 1/2 equals 2*N*W` |
| 502 | `ec55af40` | `Rule` | `Prolate spheroidal cross-check at c = 1 (NW = 1/pi)` | `the DPSS eigenvalues for N = 64 are 0.572594, 0.062780, 0.001236 and for N = 128 are 0.572585, 0.062788, 0.001237 (differences consistent with O(1/N**2)), matching the classical PSWF values lambda_0(1) = 0.5726, lambda_1(1) = 0.0628, lambda_2(1) = 0.00124 (recalled from the tables of Slepian-Pollak)` |
| 503 | `b578d865` | `Rule` | `Multitaper window choices (measured at N = 64)` | `the K = 2*NW - 1 taper rule has the weakest taper concentration lambda_(K-1) = 0.9596, 0.9524 (NW = 2.5), 0.9466, 0.9417 (NW = 3.5), 0.9375 for NW = 2, 2.5, 3, 3.5, 4, i.e. every retained taper keeps at least 93.7 percent of its energy in the band` |
| 504 | `839cec2d` | `Rule` | `Multitaper coherence (Thomson)` | `the magnitude-squared coherence between sequences x and y is C(f) = abs(sum_k Y_k(f)*conj(X_k(f)))**2/(sum_k abs(X_k(f))**2*sum_k abs(Y_k(f))**2) with the same K eigencoefficients; it has about 2*K degrees of freedom and a bias that decreases with K` |
| 505 | `97068a00` | `Rule` | `Jackknife confidence intervals (Thomson-Chave 1991)` | `leave one taper out in turn, compute the log spectrum estimates and form the usual jackknife variance, giving approximate confidence intervals for the multitaper log spectrum without distributional assumptions` |


#### P09.C05 Additional DPSS tables and the Szego view of the prolate spectrum  (leaves 506..510, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 506 | `dc279119` | `Rule` | `Szego view of the prolate matrix: P is the Toeplitz matrix of the discontinuous symbol 1_[-W, W], so by the Szego theorem in the Landau-Widom form (1/N)*#{lambda_k > c}` | `2*W for every c in (0, 1) (a symbol with values 0 and 1 gives eigenvalue distribution 2W at 1 and 1 - 2W at 0), the 2*N*W count of the previous table` |
| 507 | `d7cf692a` | `Rule` | `Eigenvalues for N = 32, NW = 2 (computed)` | `0.999946457, 0.997656866, 0.960125189, 0.722843982, 0.273762919 (k = 0..4), compared with 0.999943696, 0.997585663, 0.959573790, 0.722022775, 0.274441780 at N = 64` |
| 508 | `4725a8ac` | `Rule` | `Eigenvalues for N = 32, NW = 4 (computed)` | `1.000000000, 0.999999983, 0.999999169, 0.999975408, 0.999512111, 0.993319125, 0.939960840, 0.702330299 (k = 0..7)` |
| 509 | `30925561` | `Rule` | `Small and fractional time-bandwidth products at N = 64` | `NW = 0.5: lambda_0..lambda_2 = 0.783400074, 0.205020144, 0.011363067 (W = 1/128; no eigenvalue is close to 1 because 2NW = 1); NW = 1.5: 0.998899486, 0.968684415, 0.732826812, 0.262496140 (three eigenvalues above 1/2, equal to 2*NW = 3)` |
| 510 | `e2a480b5` | `Rule` | `Threshold between concentrated and unconcentrated tapers` | `lambda_k crosses 1/2 between k = floor(2*N*W) - 1 and floor(2*N*W) in all computed cases (N = 64: NW = 0.5: lambda_0 = 0.7834, lambda_1 = 0.2050; NW = 1.5: lambda_2 = 0.7328, lambda_3 = 0.2625), so K = floor(2*N*W) tapers are the natural choice when each must be at least 50 percent concentrated and K = 2*N*W - 1 when about 94 percent is demanded` |


#### P09.C06 Trace identities of the prolate spectrum  (leaves 511..511, 1 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 511 | `484885db` | `Rule` | `Second trace identity (verified)` | `sum_k lambda_k**2 = trace(P**2) = sum_(m,n) P_mn**2 (N = 32, NW = 3: 5.4784352625 both ways; N = 64, NW = 4: 7.4459448543 both ways), and the transition-region mass sum_k lambda_k*(1 - lambda_k) = 2*N*W - trace(P**2) equals 0.521565 and 0.554055 for those cases, a measure of how many eigenvalues are neither near 0 nor near 1 (it grows only logarithmically in N)` |


### Part P10 — DISCRETE ORTHOGONAL POLYNOMIAL TRANSFORMS: GRAM-CHEBYSHEV, KRAWTCHOUK, CHARLIER, MEIXNER, HAHN, AND GAUSS-NODE TRANSFORMS  (leaves 512..608)


#### P10.C01 General theory of transforms on a finite node set  (leaves 512..524, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 512 | `0b0c242c` | `Rule` | `Discrete orthogonal polynomials` | `for distinct nodes x_0 < ... < x_(N-1) and positive weights w_i the inner product <f, g> = sum_i w_i*f(x_i)*g(x_i) has a unique orthonormal family p_0, ..., p_(N-1) with deg p_n = n and positive leading coefficient (Gram-Schmidt on 1, x, ..., x**(N-1)); the polynomial prod_i (x - x_i) of degree N vanishes on the nodes, so the family stops at degree N - 1` |
| 513 | `a03bfceb` | `Rule` | `Transform pair` | `c_n = sum_i w_i*f(x_i)*p_n(x_i) (forward) and f(x_i) = sum_(n=0..N-1) c_n*p_n(x_i) (inverse), Parseval sum_i w_i*f(x_i)**2 = sum_n c_n**2; the matrix Q_ni = sqrt(w_i)*p_n(x_i) is an N x N orthogonal matrix, so both orthogonality relations hold: sum_i w_i*p_m(x_i)*p_n(x_i) = delta_mn and sum_n p_n(x_i)*p_n(x_j) = delta_ij/w_i (verified for weighted Krawtchouk, p = 0.3, N = 8: deviations 1.1e-16 both ways)` |
| 514 | `f34966a1` | `Rule` | `Reproducing identity` | `sum_(n=0..N-1) p_n(x_i)**2 = 1/w_i (diagonal of the second orthogonality relation), so the Christoffel function of the full space is the weight itself` |
| 515 | `f1b5f663` | `Rule` | `Three-term recurrence (Favard)` | `x*p_n = a_(n+1)*p_(n+1) + b_n*p_n + a_n*p_(n-1) with a_n > 0; the symmetric tridiagonal Jacobi matrix J_N = tridiag(a_n, b_n, a_n) has the nodes x_i as eigenvalues and the first components of its normalised eigenvectors are sqrt(w_i) (inverse spectral theorem, Golub-Welsch for discrete measures); verified for Gram N = 6 (eigenvalues 2.5, ..., -2.5) and for Krawtchouk (eigenvalues 0, 1, ..., N)` |
| 516 | `48109162` | `Rule` | `Christoffel-Darboux formula` | `sum_(n=0..m) p_n(x)*p_n(y) = a_(m+1)*(p_(m+1)(x)*p_m(y) - p_m(x)*p_(m+1)(y))/(x - y) for x != y, with the confluent form at x = y; it gives the kernel of the projection onto polynomials of degree <= m` |
| 517 | `92946650` | `Rule` | `Stieltjes and Lanczos construction` | `the recurrence coefficients follow from nodes and weights by the discretised Stieltjes procedure or, equivalently, by Lanczos on diag(x_i) with starting vector (sqrt(w_i)); with full reorthogonalisation the resulting orthonormal polynomial values p_n(x_i) satisfy orthonormality to 2.2e-16 for the Gram weights at N = 64, 128, 256 (verified), whereas the plain forward recurrence does not (see the Gram chapter)` |
| 518 | `90b7e532` | `Rule` | `Conditioning` | `Q is orthogonal so the transform has condition number 1 in the weighted l2 norm; the numerical difficulty of high degrees is entirely in how Q is computed, not in the transform itself` |
| 519 | `9592cf4d` | `Rule` | `Cost of the dense transform` | `forming Q by the three-term recurrence is O(N**2) (O(N) per node), storing it O(N**2), applying it O(N**2) per transform; fast O(N log**2 N) algorithms exist (see the fallback part)` |
| 520 | `4f3933b7` | `Rule` | `Gram-Chebyshev is not the Chebyshev polynomial: the discrete Chebyshev (Gram) polynomials t_n(x), x = 0..N-1, introduced by Chebyshev in 1864 are unrelated to T_n(x) = cos(n*arccos(x)) beyond the name; as N` | `inf, t_n(x) after the map x -> 2*x/N - 1 tends to a multiple of the Legendre polynomial P_n` |
| 521 | `a236738e` | `Rule` | `Limit relations of the discrete families (Koekoek-Lesky-Swarttouw): Hahn Q_n(x; p*t, (1 - p)*t, N)` | `Krawtchouk K_n(x; p, N) as t -> inf; Hahn Q_n(N*y; alpha, beta, N) -> Jacobi P_n^(alpha,beta)(1 - 2*y)/P_n^(alpha,beta)(1) as N -> inf; Hahn(0, 0, N) is the Gram family` |
| 522 | `ef8a134d` | `Rule` | `Limit relations of Meixner, Krawtchouk and Charlier: Meixner M_n(x; beta, a/(a + beta))` | `Charlier C_n(x; a) as beta -> inf; Krawtchouk K_n(x; a/N, N) -> Charlier C_n(x; a) as N -> inf (binomial to Poisson); Meixner M_n(x/(1 - c); alpha + 1, c) -> L_n^(alpha)(x)/L_n^(alpha)(0) as c -> 1 (discrete Laguerre to Laguerre)` |
| 523 | `9b2f4f1b` | `Rule` | `Hermite limits: after centring at the mean and scaling by the standard deviation the Krawtchouk polynomials (N` | `inf, p fixed) and the Charlier polynomials (a -> inf) tend to Hermite polynomials, the polynomial form of the central limit theorem for the binomial and Poisson laws` |
| 524 | `795e5730` | `Rule` | `Bispectrality` | `each family is at once an eigenfunction family of a three-term recurrence in n and of a second-order difference operator in x; the difference equations below are the discrete analogues of the second-order differential equations of the classical families and underlie the existence of tridiagonal matrices commuting with the transform (compare the Slepian tridiagonal matrix)` |


#### P10.C02 Gram (discrete Chebyshev) polynomials on x = 0..N-1  (leaves 525..539, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 525 | `9ee81b4b` | `Rule` | `Rodrigues-type definition (verified exactly for N = 7)` | `t_n(x) = n!*Delta**n[C(x, n)*C(x - N, n)] with Delta the forward difference and C the generalised binomial coefficient; t_n is a polynomial of degree n with integer values at integer x` |
| 526 | `8f08b9a6` | `Rule` | `Orthogonality and norm (verified exactly, N = 7)` | `sum_(x=0..N-1) t_m(x)*t_n(x) = 0 for m != n and sum_x t_n(x)**2 = (N/(2*n + 1))*prod_(k=1..n) (N**2 - k**2) = (N + n)!/((2*n + 1)*(N - n - 1)!)` |
| 527 | `715e7268` | `Rule` | `Recurrence (verified exactly, N = 7)` | `(n + 1)*t_(n+1)(x) = (2*n + 1)*(2*x - N + 1)*t_n(x) - n*(N**2 - n**2)*t_(n-1)(x), t_0 = 1, t_1 = 2*x - N + 1` |
| 528 | `8bcaeef3` | `Rule` | `Monic recurrence` | `with y = x - (N - 1)/2 the monic polynomials satisfy p_(n+1) = y*p_n - beta_n*p_(n-1) with beta_n = n**2*(N**2 - n**2)/(4*(4*n**2 - 1)) (verified: the Jacobi matrix with these off-diagonals for N = 6 has eigenvalues +-0.5, +-1.5, +-2.5, the nodes y)` |
| 529 | `81147cef` | `Rule` | `Low degrees (verified N = 5, 7, 9)` | `t_0 = 1, t_1 = 2*x - N + 1, t_2 = 6*x**2 - 6*(N - 1)*x + (N - 1)*(N - 2); for N = 7, t_2(x) = 30, 0, -18, -24, -18, 0, 30 for x = 0..6` |
| 530 | `8b943bcd` | `Rule` | `End values and parity (verified N = 5, 7, 9)` | `t_n(N - 1) = (N - 1)*(N - 2)*...*(N - n) (falling factorial) and t_n(N - 1 - x) = (-1)**n*t_n(x); for N = 7, t_n(6) = 1, 6, 30, 120, 360, 720, 720 (n = 0..6)` |
| 531 | `c58591fb` | `Rule` | `Hypergeometric form (verified)` | `t_n(x) = (-1)**n*(N - 1)(N - 2)...(N - n)*3F2(-n, n + 1, -x; 1, 1 - N; 1), i.e. t_n is a multiple of the Hahn polynomial Q_n(x; 0, 0, N - 1)` |
| 532 | `dac578e8` | `Rule` | `Least-squares polynomial fitting` | `the degree-d least-squares fit of data y_0..y_(N-1) on equispaced nodes is sum_(n<=d) c_n*t_n(x) with c_n = sum_x y_x*t_n(x)/h_n (h_n the norm above), the residual sum of squares is sum y**2 - sum_(n<=d) c_n**2*h_n, and increasing d adds one orthogonal term without refitting` |
| 533 | `c72f4b97` | `Rule` | `Savitzky-Golay smoothing (central, window 2*m + 1, polynomial order 2 or 3; verified exactly)` | `c_j = 3*(3*m**2 + 3*m - 1 - 5*j**2)/((2*m - 1)*(2*m + 1)*(2*m + 3)) for j = -m..m; m = 2: (-3, 12, 17, 12, -3)/35; m = 3: (-2, 3, 6, 7, 6, 3, -2)/21; m = 4: (-21, 14, 39, 54, 59, 54, 39, 14, -21)/231; m = 5: (-36, 9, 44, 69, 84, 89, 84, 69, 44, 9, -36)/429` |
| 534 | `36dd5225` | `Rule` | `Savitzky-Golay smoothing of order 4 or 5 (verified)` | `window 5 gives the identity (five points, degree four), window 7 gives (5, -30, 75, 131, 75, -30, 5)/231` |
| 535 | `2740fa04` | `Rule` | `Savitzky-Golay first-derivative weights (cubic fit, verified exactly; the linear fit gives j/sum(i**2))` | `window 5: (1, -8, 0, 8, -1)/12 for j = -2..2 (the five-point central difference); window 7: (22, -67, -58, 0, 58, 67, -22)/252; window 9: (86, -142, -193, -126, 0, 126, 193, 142, -86)/1188` |
| 536 | `3be37215` | `Rule` | `Savitzky-Golay as a local Gram fit` | `the filter is the local Gram-polynomial fit evaluated at the centre; at the ends of a record the same Gram polynomials fitted on the one-sided window give edge filters (Gorry 1990), and the number of multiplies per output is the window length` |
| 537 | `ec6c47dc` | `Rule` | `Tchebichef (Gram) moments in image analysis (Mukundan-Ong-Lee 2001)` | `the 2D transform M = Q*F*Q**T with Q_nx the orthonormal Gram polynomials of order N is exactly invertible (F = Q**T*M*Q) and separable, with cost O(N**3) for an N x N image by two matrix products` |
| 538 | `70eec798` | `Rule` | `Instability of the forward three-term recurrence in floating point (measured, double precision, orthonormal Gram polynomials p_n(x) for n = 0..N-1 by the scaled forward recurrence, maximum deviation of the Gram matrix from I)` | `N = 8: 1.0e-15; 12: 1.4e-14; 16: 1.1e-13; 20: 6.9e-12; 24: 4.4e-11; 32: 7.0e-9; 40: 3.1e-6; 48: 2.0e-4; sampled rows at N = 64: 1.5e-2; N = 128: 4e27; N = 256: 2e90` |
| 539 | `3cc4d1d9` | `Rule` | `Stable evaluation of Gram polynomials` | `use Lanczos/Stieltjes with reorthogonalisation (deviation 2.2e-16 at N = 64, 128, 256, cost O(N**3)), the Mukundan-Ong-Lee modified recurrences for Tchebichef moments (recalled), or exact integer arithmetic through the Rodrigues form` |


#### P10.C03 Krawtchouk polynomials and the binomial (Hamming-weight) transform  (leaves 540..553, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 540 | `4d2e4e07` | `Rule` | `Krawtchouk polynomials` | `K_n(x; p, N) = 2F1(-n, -x; -N; 1/p) = sum_(k=0..n) (-n)_k*(-x)_k/((-N)_k*k!)*p**(-k), n, x = 0..N, 0 < p < 1; K_n has degree n in x with K_n(0) = 1 and K_1 = 1 - x/(p*N)` |
| 541 | `a51dc672` | `Rule` | `Orthogonality (verified exactly, p = 1/3, N = 6)` | `sum_(x=0..N) C(N, x)*p**x*(1 - p)**(N - x)*K_m(x)*K_n(x) = ((1 - p)/p)**n/C(N, n)*delta_mn; hence the orthonormal functions sqrt(w(x)/rho(n))*K_n(x) with w the binomial weight and rho(n) the norm form an (N + 1) x (N + 1) orthogonal matrix (verified, p = 0.3, N = 8)` |
| 542 | `5978d03b` | `Rule` | `Self-duality (verified exactly)` | `K_n(x; p, N) = K_x(n; p, N) for integers 0 <= n, x <= N, so the Krawtchouk transform matrix is symmetric in the (n, x) indices before weighting` |
| 543 | `6b48db56` | `Rule` | `Krawtchouk three-term recurrence (verified exactly)` | `-x*K_n = p*(N - n)*K_(n+1) - (p*(N - n) + n*(1 - p))*K_n + n*(1 - p)*K_(n-1); the symmetric Jacobi matrix with diagonal p*(N - k) + k*(1 - p) and off-diagonal sqrt(p*(1 - p)*(k + 1)*(N - k)) has eigenvalues exactly 0, 1, ..., N (verified for p = 1/3 and 1/2, N = 6)` |
| 544 | `11b682d4` | `Rule` | `Difference equation (verified exactly, p = 1/3, N = 6)` | `-n*K_n(x) = p*(N - x)*K_n(x + 1) - (p*(N - x) + x*(1 - p))*K_n(x) + x*(1 - p)*K_n(x - 1), so K_n is the eigenfunction of a tridiagonal difference operator with eigenvalue -n` |
| 545 | `9f6ba7af` | `Rule` | `Generating function (verified exactly, p = 2/7, N = 5)` | `(1 - ((1 - p)/p)*t)**x*(1 + t)**(N - x) = sum_(n=0..N) C(N, n)*K_n(x; p, N)*t**n` |
| 546 | `782d6495` | `Rule` | `Binary (q = 2) normalisation` | `K_k(x; n) = sum_j (-1)**j*C(x, j)*C(n - x, k - j) = C(n, k)*K_k(x; 1/2, n), with generating function (1 + z)**(n - x)*(1 - z)**x = sum_k K_k(x; n)*z**k; rows for n = 4 (k = 0..4, columns x = 0..4): (1, 1, 1, 1, 1), (4, 2, 0, -2, -4), (6, 0, -2, 0, 6), (4, -2, 0, 2, -4), (1, -1, 1, -1, 1)` |
| 547 | `4d75bbb0` | `Rule` | `Krawtchouk matrix involution (verified, n = 6)` | `the (n + 1) x (n + 1) matrix (K_k(x; n)) satisfies K**2 = 2**n*I, its symmetry is C(n, x)*K_k(x) = C(n, k)*K_x(k) and its orthogonality is sum_x C(n, x)*K_r(x)*K_s(x) = 2**n*C(n, r)*delta_rs; for p = 1/2 the reflection K_k(n - x) = (-1)**k*K_k(x) holds` |
| 548 | `e188dab9` | `Rule` | `Walsh-Hadamard transform of a weight function (verified, n = 4)` | `for f on {0, 1}**n depending only on the Hamming weight, f(x) = F(abs(x)), the WHT F^(u) = sum_x f(x)*(-1)**(u.x) depends only on abs(u) and equals sum_(w=0..n) F(w)*K_w(abs(u); n), so the WHT of a weight-symmetric function is a Krawtchouk transform of size n + 1 (cost O(n**2) instead of O(n*2**n))` |
| 549 | `4a2584dc` | `Rule` | `MacWilliams identity (verified, [7, 4] Hamming code)` | `the weight distribution of the dual code is B_j = (1/abs(C))*sum_i A_i*K_j(i; n); with A = (1, 0, 0, 7, 7, 0, 0, 1) one gets B = (1, 0, 0, 0, 7, 0, 0, 0), the simplex code, matching the brute-force dual` |
| 550 | `92a1a8ef` | `Rule` | `Lloyd's theorem (perfect codes)` | `with the partial-sum identity sum_(k<=e) K_k(x; n, q) = K_e(x - 1; n - 1, q) (verified for q = 2, 3, 4, n = 5, 7, 9, e <= 3), a perfect e-error-correcting code of length n over an alphabet of size q can exist only if K_e(x - 1; n - 1, q) has e distinct integer zeros in {1, ..., n} (MacWilliams-Sloane, stated as published); checks: the binary Hamming code (q = 2, e = 1, n = 7) gives 8 - 2*x with the zero x = 4, and the binary Golay code (e = 3, n = 23) gives the zeros x = 8, 12, 16 (computed)` |
| 551 | `fc87173a` | `Rule` | `Weighted Krawtchouk moments in image analysis (Yap-Paramesran-Raveendran 2003)` | `K~_n(x; p, N - 1) = K_n(x; p, N - 1)*sqrt(w(x)/rho(n)) are orthonormal and the binomial weight peaks near x = N*p, so choosing p different from 1/2 centres the basis on a region of interest and makes the 2D moment transform local, unlike the Gram/Tchebichef basis which weights the whole image uniformly` |
| 552 | `2112c6da` | `Rule` | `Krawtchouk functions and angular momentum` | `the weighted Krawtchouk functions with p = 1/2 are, up to signs, the matrix elements of the spin-j rotation by pi/2 (Wigner d-functions, N = 2*j) and are the eigenfunctions of the finite oscillator; the corresponding fractional transform is the fractional Fourier-Kravchuk transform of Atakishiyev-Wolf (recalled, see the discrete fractional Fourier transform in the time-frequency catalog)` |
| 553 | `4699ef51` | `Rule` | `Krawtchouk as special Meixner` | `K_n(x; p, N) = M_n(x; -N, p/(p - 1)) (the argument 1 - 1/c equals 1/p), and as a limit of Hahn polynomials; the three-term recurrence and difference equation are the specialisations of the Meixner ones` |


#### P10.C04 Charlier polynomials and the Poisson law  (leaves 554..560, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 554 | `c263447c` | `Rule` | `Charlier polynomials` | `C_n(x; a) = 2F0(-n, -x; ; -1/a), a > 0, x = 0, 1, 2, ...; C_1 = 1 - x/a and C_2 = 1 - 2*x/a + x*(x - 1)/a**2 (verified exactly)` |
| 555 | `c5f09c17` | `Rule` | `Orthogonality (verified numerically, a = 5/2` | `norms 1, 0.4, 0.32 for n = 0, 1, 2 and zero cross terms): sum_(x>=0) e**(-a)*a**x/x!*C_m(x; a)*C_n(x; a) = n!/a**n*delta_mn, the Poisson law with mean a is the weight (the orthogonality in the form e**a*a**(-n)*n! for the unnormalised weight a**x/x!)` |
| 556 | `d7aa07d1` | `Rule` | `Charlier three-term recurrence (verified exactly)` | `-x*C_n = a*C_(n+1) - (n + a)*C_n + n*C_(n-1); difference equation (verified exactly, a = 5/2): -n*C_n(x) = a*C_n(x + 1) - (x + a)*C_n(x) + x*C_n(x - 1)` |
| 557 | `acabb8e2` | `Rule` | `Generating function (verified numerically, a = 2.5, t = 0.3)` | `exp(t)*(1 - t/a)**x = sum_(n>=0) C_n(x; a)*t**n/n!` |
| 558 | `a3dc8cc4` | `Rule` | `Laguerre form (verified exactly for n <= 4, x <= 6, a = 5/2)` | `C_n(x; a) = (-a)**(-n)*n!*L_n^(x - n)(a) with the generalised Laguerre polynomial; the form (-1)**n*n!*L_n^(-1-x)(-1/a) quoted in some references fails the exact test` |
| 559 | `19fae8b0` | `Rule` | `Infinite support` | `the Charlier transform of a sequence f(x) on x >= 0 is c_n = sum_x w(x)*f(x)*C_n(x; a)*a**n/n! with w the Poisson law (orthonormal functions sqrt(w(x)*a**n/n!)*C_n(x; a)); practical computation truncates x where the Poisson tail is below the tolerance and keeps degrees n <= N_c, giving a truncated matrix that is only approximately orthogonal` |
| 560 | `58c5d6e5` | `Rule` | `Poisson-Charlier expansions` | `functions of a Poisson variable N_a are expanded as f(N_a) = sum_n E[f(N_a)*C_n(N_a; a)]*a**n/n!*C_n(N_a; a), the Poisson analogue of the Hermite expansion of functions of a Gaussian variable` |


#### P10.C05 Meixner polynomials (discrete Laguerre)  (leaves 561..566, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 561 | `771b070e` | `Rule` | `Meixner polynomials` | `M_n(x; beta, c) = 2F1(-n, -x; beta; 1 - 1/c), beta > 0, 0 < c < 1, x = 0, 1, 2, ...; the weight is the negative binomial (beta)_x*c**x/x!` |
| 562 | `907223bc` | `Rule` | `Orthogonality (verified numerically, beta = 3/2, c = 2/5` | `norms 2.15166 for n = 0, 3.58610 for n = 1, 7.17219 for n = 2, 15.36898 for n = 3 and zero cross terms): sum_x (beta)_x*c**x/x!*M_m(x)*M_n(x) = c**(-n)*n!/((beta)_n*(1 - c)**beta)*delta_mn` |
| 563 | `20b5027e` | `Rule` | `Recurrence (verified exactly)` | `(c - 1)*x*M_n = c*(n + beta)*M_(n+1) - (n + (n + beta)*c)*M_n + n*M_(n-1); difference equation (verified exactly, beta = 3/2, c = 2/5): n*(c - 1)*M_n(x) = c*(x + beta)*M_n(x + 1) - (x + (x + beta)*c)*M_n(x) + x*M_n(x - 1)` |
| 564 | `f64af40f` | `Rule` | `Generating function (verified numerically, beta = 3/2, c = 2/5, t = 0.2)` | `(1 - t/c)**x*(1 - t)**(-x - beta) = sum_n M_n(x)*(beta)_n*t**n/n!` |
| 565 | `804ab83d` | `Rule` | `Special cases: Meixner polynomials with beta = -N and c = p/(p - 1) reduce to Krawtchouk polynomials of the same argument; c` | `1 with x = y/(1 - c) gives the Laguerre polynomials (hence the name discrete Laguerre); beta -> inf with c = a/(a + beta) gives Charlier` |
| 566 | `8a6ba5dd` | `Rule` | `Completeness of the Meixner basis` | `the functions sqrt(w(x)/h_n)*M_n(x) (w the negative binomial weight, h_n the norm above) form an orthonormal basis of l2(N) because the negative binomial law has exponentially decaying tails and is determined by its moments, so polynomials are dense in the weighted space` |


#### P10.C06 Hahn, dual Hahn and Racah polynomials  (leaves 567..575, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 567 | `6b7aec7a` | `Rule` | `Hahn polynomials (Koekoek form, x = 0..N)` | `Q_n(x; alpha, beta, N) = 3F2(-n, n + alpha + beta + 1, -x; alpha + 1, -N; 1), alpha, beta > -1, n = 0..N, with weight w(x) = C(alpha + x, x)*C(beta + N - x, N - x); for alpha = 1, beta = 2, N = 6 the weights are 28, 42, 45, 40, 30, 18, 7` |
| 568 | `f8538788` | `Rule` | `Hahn orthogonality (verified exactly, alpha = 1, beta = 2, N = 6)` | `sum_(x=0..N) w(x)*Q_m(x)*Q_n(x) = (-1)**n*(n + alpha + beta + 1)_(N+1)*(beta + 1)_n*n!/((2*n + alpha + beta + 1)*(alpha + 1)_n*(-N)_n*N!)*delta_mn` |
| 569 | `1ccf7a55` | `Rule` | `Hahn recurrence (verified exactly)` | `-x*Q_n = A_n*Q_(n+1) - (A_n + C_n)*Q_n + C_n*Q_(n-1) with A_n = (n + alpha + beta + 1)*(n + alpha + 1)*(N - n)/((2*n + alpha + beta + 1)*(2*n + alpha + beta + 2)) and C_n = n*(n + alpha + beta + N + 1)*(n + beta)/((2*n + alpha + beta)*(2*n + alpha + beta + 1))` |
| 570 | `e3c282e4` | `Rule` | `Hahn difference equation (verified exactly)` | `n*(n + alpha + beta + 1)*Q_n(x) = B(x)*Q_n(x + 1) - (B(x) + D(x))*Q_n(x) + D(x)*Q_n(x - 1) with B(x) = (x + alpha + 1)*(x - N) and D(x) = x*(x - beta - N - 1)` |
| 571 | `84267bf4` | `Rule` | `Hahn with alpha = beta = 0` | `Q_n(x; 0, 0, N - 1) is proportional to the Gram polynomial t_n on N nodes (verified exactly, N = 6 and 7, ratio constant in x); general alpha, beta weight the nodes by the beta-binomial law, concentrating the basis near one end (alpha > beta) or the centre (alpha = beta > 0)` |
| 572 | `9de815b0` | `Rule` | `Hahn moments in image analysis (Zhu et al. 2007)` | `orthonormal Hahn polynomials with weights from the (alpha, beta) beta-binomial law give image moments with adjustable region of interest and the same exactly invertible separable 2D transform structure as the Gram and Krawtchouk cases` |
| 573 | `c9689209` | `Rule` | `Dual Hahn polynomials` | `orthogonal on the quadratic lattice x(s) = s*(s + 1) with respect to a weight built from Gamma functions and defined by 3F2(-n, a - s, a + s + 1; a - b + 1, a + c + 1; 1) up to normalisation; their values grow quickly with n, so numerically stable evaluation uses the renormalised polynomials w^_n = w_n*sqrt(rho(s)*Delta x(s - 1/2)/d_n**2) that satisfy a plain Kronecker orthogonality (Wikipedia, Hahn polynomials)` |
| 574 | `095c437b` | `Rule` | `Racah polynomials` | `R_n(lambda(x); alpha, beta, gamma, delta) = 4F3(-n, n + alpha + beta + 1, -x, x + gamma + delta + 1; alpha + 1, beta + delta + 1, gamma + 1; 1) with lambda(x) = x*(x + gamma + delta + 1), the top of the discrete Askey scheme (Hahn polynomials are a limiting case; the 6j-symbols of angular momentum are Racah polynomials in disguise)` |
| 575 | `213c85bb` | `Rule` | `Tridiagonal difference operators commuting with transforms` | `the second-order difference equations above define N x N tridiagonal matrices that commute with the orthogonal transform matrix Q and have the same simple eigenvectors, the discrete counterparts of the Sylvester-Kac matrix (off-diagonal sqrt(k*(N - k + 1)), eigenvalues -N, -N + 2, ..., N, verified for N = 6) and of the Slepian commuting matrix` |


#### P10.C07 Discrete transforms at Gauss nodes (Legendre, Hermite, Laguerre)  (leaves 576..583, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 576 | `41a59ff3` | `Rule` | `Gauss-Legendre discrete orthogonality` | `for N nodes x_i (roots of P_N) and weights w_i = 2/((1 - x_i**2)*P_N'(x_i)**2), sum_i w_i*P_m(x_i)*P_n(x_i) = 2/(2*n + 1)*delta_mn for m + n <= 2*N - 1, so the Legendre coefficients of any polynomial of degree <= N - 1 are obtained exactly as a_n = ((2*n + 1)/2)*sum_i w_i*f(x_i)*P_n(x_i) (verified N = 5: error 4.0e-16 for m + n <= 9)` |
| 577 | `a217ad3c` | `Rule` | `Gauss-Legendre values (verified)` | `N = 2: x = +-0.5773502692 (= 1/sqrt(3)), w = 1; N = 3: x = 0, +-0.7745966692 (= sqrt(3/5)), w = 8/9, 5/9; N = 4: x = +-0.3399810436, +-0.8611363116, w = 0.6521451549, 0.3478548451` |
| 578 | `4fa26f98` | `Rule` | `Discrete Legendre transform (DLT) cost` | `dense O(N**2) per transform and O(N**2) to build the P_n(x_i) table by recurrence (stable for Legendre, unlike the Gram recurrence); fast versions are O(N log**2 N) or O(N log N) with precomputation (see the fallback part)` |
| 579 | `c8f1fb8d` | `Rule` | `Gauss-Hermite` | `nodes are the roots of H_N and weights w_i = 2**(N-1)*N!*sqrt(pi)/(N**2*H_(N-1)(x_i)**2) for the weight exp(-x**2), exact for polynomials of degree <= 2*N - 1; N = 3: x = 0, +-sqrt(3/2) with w = 2*sqrt(pi)/3, sqrt(pi)/6 (verified: integral exp(-x**2)*x**4 = 3*sqrt(pi)/4 exactly, while x**6 is not exact: 1.99401 versus 3.32335)` |
| 580 | `fd2b69c4` | `Rule` | `Gauss-Laguerre` | `nodes are the roots of L_N with weights w_i = x_i/((N + 1)**2*L_(N+1)(x_i)**2) for the weight exp(-x), exact for degree <= 2*N - 1; N = 2: x = 2 - sqrt(2), 2 + sqrt(2) with w = (2 + sqrt(2))/4, (2 - sqrt(2))/4 (verified: integral exp(-x)*x**3 = 6 exactly, x**4 gives 20 instead of 24)` |
| 581 | `6b20fc0d` | `Rule` | `Hermite and Laguerre transforms at Gauss nodes` | `with N Gauss nodes the orthonormal Hermite (resp. Laguerre) functions give an N x N orthogonal matrix Q_ni = sqrt(w_i)*p_n(x_i) in the weighted space, which represents exactly the expansion coefficients (with respect to the weight) of polynomials of degree <= N - 1 and approximates the continuous transforms with spectral accuracy for smooth decaying f; the matrix is the Jacobi (Golub-Welsch) eigenvector matrix of the Hermite or Laguerre recurrence` |
| 582 | `3c2aafbf` | `Rule` | `Discrete Hermite functions on Z_N` | `the eigenvectors of the DFT matrix are not sampled Hermite functions exactly; the tridiagonal matrix commuting with the DFT (Grunbaum, Mehta, Dickinson-Steiglitz) gives the discrete Hermite-Gauss eigenvectors, treated in the DFT catalog (commuting matrices and discrete Hermite functions)` |
| 583 | `5e4633cc` | `Rule` | `Discrete Chebyshev transforms` | `at the N Chebyshev-Gauss nodes cos((2*k + 1)*pi/(2*N)) the polynomials T_0..T_(N-1) are orthogonal for the unweighted sum (sum_k T_m*T_n = N/2 for m = n >= 1, N for m = n = 0), which is the DCT-II of the real trigonometric catalog; the Gram polynomials above are the genuinely discrete-measure Chebyshev family` |


#### P10.C08 Explicit small tables, special values and duality for the discrete polynomial families  (leaves 584..597, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 584 | `8930de3e` | `Rule` | `Gram polynomials for N = 5 (exact integers, x = 0..4)` | `t_1 = (-4, -2, 0, 2, 4); t_2 = (12, -6, -12, -6, 12); t_3 = (-24, 48, 0, -48, 24); t_4 = (24, -96, 144, -96, 24) with squared norms 5, 40, 504, 5760, 40320 for n = 0..4 (verified against N/(2*n + 1)*prod (N**2 - k**2))` |
| 585 | `6b71a5fe` | `Rule` | `Gram polynomials for N = 6 (x = 0..5)` | `t_1 = (-5, -3, -1, 1, 3, 5); t_2 = (20, -4, -16, -16, -4, 20); t_3 = (-60, 84, 48, -48, -84, 60); t_4 = (120, -360, 240, 240, -360, 120); t_5 = (-120, 600, -1200, 1200, -600, 120) with squared norms 6, 70, 1344, 25920, 403200, 3628800` |
| 586 | `b584add1` | `Rule` | `Gram expansion of the monomials (verified N = 5, 8)` | `x = (t_1 + (N - 1)*t_0)/2 and x**2 = t_2/6 + (N - 1)*t_1/2 + (N - 1)*(2*N - 1)/6 (the constant is the mean of x**2 over the nodes), so low-order polynomial sequences have exactly two or three nonzero Gram coefficients` |
| 587 | `df752ace` | `Rule` | `Krawtchouk matrices (q = 2, rows k, columns x)` | `n = 3: (1, 1, 1, 1), (3, 1, -1, -3), (3, -1, -1, 3), (1, -1, 1, -1); n = 5: (1, 1, 1, 1, 1, 1), (5, 3, 1, -1, -3, -5), (10, 2, -2, -2, 2, 10), (10, -2, -2, 2, 2, -10), (5, -3, 1, 1, -3, 5), (1, -1, 1, -1, 1, -1) (each satisfies K**2 = 2**n*I)` |
| 588 | `041e0590` | `Rule` | `Krawtchouk matrix n = 6 (rows k = 0..6)` | `(1, 1, 1, 1, 1, 1, 1), (6, 4, 2, 0, -2, -4, -6), (15, 5, -1, -3, -1, 5, 15), (20, 0, -4, 0, 4, 0, -20), (15, -5, -1, 3, -1, -5, 15), (6, -4, 2, 0, -2, 4, -6), (1, -1, 1, -1, 1, -1, 1) (computed)` |
| 589 | `ce9518c5` | `Rule` | `Hamming-scheme interpretation (verified by brute-force eigenvalues of the 16 x 16 matrices, n = 4, k = 1, 2, 3)` | `the adjacency matrix of the distance-k graph of the hypercube has eigenvalue K_k(j; 4) with multiplicity C(4, j) for j = 0..4, i.e. the Walsh-Hadamard basis diagonalises the distance matrices with the Krawtchouk values as eigenvalues (K_2(j; 4) = 6, 0, -2, 0, 6)` |
| 590 | `d4f8dcb3` | `Rule` | `Krawtchouk low degrees and special values (verified exactly, p = 1/3, N = 6)` | `K_2(x; p, N) = 1 - 2*x/(p*N) + x*(x - 1)/(p**2*N*(N - 1)); K_n(N; p, N) = (1 - 1/p)**n; x = p*N*(K_0 - K_1) so the identity sequence has two Krawtchouk components` |
| 591 | `46099343` | `Rule` | `Hahn Q_1 and values (verified, alpha = 1, beta = 2, N = 6)` | `Q_1(x) = 1 - (alpha + beta + 2)*x/((alpha + 1)*N) = 1 - 5*x/12, and Q_1 = (1, 7/12, 1/6, -1/4, -2/3, -13/12, -3/2), Q_2 = (1, 0, -8/15, -3/5, -1/5, 2/3, 2) for x = 0..6; the squared norms for n = 0..3 are 210, 385/4, 462/5, 3003/20` |
| 592 | `323aaabd` | `Rule` | `Charlier values (a = 2, x = 0..5, exact)` | `C_1 = (1, 1/2, 0, -1/2, -1, -3/2), C_2 = (1, 0, -1/2, -1/2, 0, 1), C_3 = (1, -1/2, -1/2, 1/4, 1, 1); C_n(0; a) = 1 for all n` |
| 593 | `225227a7` | `Rule` | `Meixner values (beta = 1, c = 1/2, x = 0..5, exact)` | `M_1 = (1, 0, -1, -2, -3, -4), M_2 = (1, -1, -2, -2, -1, 1), M_3 = (1, -2, -2, 0, 3, 6) with norms c**(-n)*n!/((beta)_n*(1 - c)**beta) = 2, 4, 8, 16, 32 for n = 0..4; M_1 = 1 - x*(1 - c)/(c*beta) (verified)` |
| 594 | `5fdddb80` | `Rule` | `Krawtchouk norms for p = 1/2, N = 6` | `1/C(6, n) = 1, 1/6, 1/15, 1/20, 1/15, 1/6, 1 (n = 0..6), the reciprocals of the binomial coefficients` |
| 595 | `c0d071d7` | `Rule` | `Dual Hahn polynomials (Koekoek form)` | `R_n(lambda(x); gamma, delta, N) = 3F2(-n, -x, x + gamma + delta + 1; gamma + 1, -N; 1) with lambda(x) = x*(x + gamma + delta + 1), orthogonal on x = 0..N with weight (2*x + gamma + delta + 1)*(gamma + 1)_x*(-N)_x*N!/((-1)**x*(x + gamma + delta + 1)_(N+1)*(delta + 1)_x*x!) and squared norm 1/(C(gamma + n, n)*C(delta + N - n, N - n)) (verified exactly, gamma = 1, delta = 2, N = 5)` |
| 596 | `57c3122d` | `Rule` | `Hahn duality (verified exactly, N = 5)` | `Q_n(x; gamma, delta, N) = R_x(lambda(n); gamma, delta, N), the Hahn polynomials in the variable x are the dual Hahn polynomials in the degree n, which exchanges the weighted transform in x with the transform on the quadratic lattice lambda(n)` |
| 597 | `9d11b818` | `Rule` | `Hahn class and angular momentum coupling` | `the discrete Hahn class polynomials are the Clebsch-Gordan and Racah coefficients of su(2) (Hahn: Clebsch-Gordan; Racah: 6j), which explains their appearance in angular momentum coupling (recalled)` |


#### P10.C09 Rodrigues formulas and moment descriptors for the discrete families  (leaves 598..603, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 598 | `03689c86` | `Rule` | `Charlier Rodrigues formula (verified exactly, a = 2, n <= 4, x <= 8)` | `(a**x/x!)*C_n(x; a) = nabla**n[a**x/x!] with the backward difference nabla f(x) = f(x) - f(x - 1) and the convention that terms with negative argument vanish` |
| 599 | `96f7054c` | `Rule` | `Meixner Rodrigues formula (verified exactly, beta = 3/2, c = 2/5, n <= 4)` | `((beta)_x*c**x/x!)*M_n(x; beta, c) = nabla**n[((beta + n)_x*c**x/x!)] with nabla applied in x` |
| 600 | `552d37d7` | `Rule` | `Krawtchouk Rodrigues formula (verified exactly, p = 1/3, N = 6, n = 1, 2, 3, ratio exactly 1)` | `C(N, x)*(p/(1 - p))**x*K_n(x; p, N) = nabla**n[C(N - n, x)*(p/(1 - p))**x] with C(N - n, x) = 0 for x > N - n` |
| 601 | `dd715655` | `Rule` | `Gram Rodrigues and Savitzky-Golay link` | `the formula t_n(x) = n!*Delta**n[C(x, n)*C(x - N, n)] is the finite-difference counterpart of Legendre's Rodrigues formula P_n = (1/(2**n*n!))*d**n/dx**n (x**2 - 1)**n, with the forward difference Delta and the product of two binomials replacing (x**2 - 1)**n` |
| 602 | `51e6fd6e` | `Rule` | `Orthogonal moment descriptors in image analysis` | `Tchebichef (Gram), Krawtchouk, Hahn, Racah and dual Hahn moments use the discrete families above, are exactly orthogonal on the pixel grid (unlike the Zernike and Legendre moments, which need continuous quadrature), reconstruct an N x N image exactly from N**2 moments by the inverse separable transform, and their numerical stability for N above about 100 requires the stable recurrences (see the Gram instability measurements)` |
| 603 | `fcfb3115` | `Rule` | `Selection of the family by region of interest` | `Krawtchouk weights concentrate near x = N*p (a movable window), Hahn weights near one end or the centre by (alpha, beta), Tchebichef weights the whole grid uniformly, and Meixner/Charlier handle infinite supports; the choice sets which part of the image or signal the low-order coefficients describe` |


#### P10.C10 Transforms of other members of a family, and the Savitzky-Golay noise gain  (leaves 604..607, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 604 | `4cd531be` | `Rule` | `Krawtchouk transform of a binomial law with another parameter (verified exactly, N = 6, p = 1/3, p' = 1/5)` | `sum_x C(N, x)*p'**x*(1 - p')**(N - x)*K_n(x; p, N) = ((p - p')/p)**n, which follows from the generating function (the binomial expectation of (1 - ((1 - p)/p)*t)**x*(1 + t)**(N - x) is (1 + t*(p - p')/p)**N)` |
| 605 | `6b155286` | `Rule` | `Charlier transform of a Poisson law with another mean (verified, a = 2.5, a' = 1.5, n = 0..3` | `1, 0.4, 0.16, 0.064): E over Poisson(a') of C_n(x; a) = (1 - a'/a)**n, from the generating function exp(t)*(1 - t/a)**x` |
| 606 | `e66a454e` | `Rule` | `Meixner transform of a negative binomial law with another parameter (verified, beta = 1.5, c = 0.4, c' = 0.3, n = 0..3` | `1, 0.357143, 0.127551, 0.045554): E over NB(beta, c') of M_n(x; beta, c) = ((c - c')/(c*(1 - c')))**n; in all three families the transform of a parameter-shifted member is a geometric sequence in n, vanishing exactly when the parameters agree for n >= 1` |
| 607 | `63f5eb18` | `Rule` | `Noise gain of Savitzky-Golay smoothing (verified exactly, m = 2, 3, 4` | `17/35, 1/3, 59/231): sum_j c_j**2 = c_0 = 3*(3*m**2 + 3*m - 1)/((2*m - 1)*(2*m + 1)*(2*m + 3)) because the local least-squares smoother is a symmetric idempotent matrix, so the variance of white noise is reduced by the central coefficient, about 9/(8*m) for large m (m = 200: 0.005611 versus 0.005625)` |


#### P10.C11 Recurrence coefficients of the Gram polynomials and orthogonal-moment bookkeeping  (leaves 608..608, 1 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 608 | `62e16f06` | `Rule` | `Monic recurrence coefficients of the Gram family for N = 7 (exact, from beta_n = n**2*(N**2 - n**2)/(4*(4*n**2 - 1)))` | `beta_1..beta_6 = 4, 3, 18/7, 44/21, 50/33, 9/11 (4.0000, 3.0000, 2.5714, 2.0952, 1.5152, 0.8182); the Jacobi matrix with off-diagonals sqrt(beta_n) has the seven nodes 3, 2, ..., -3 as eigenvalues` |


### Part P11 — FALLBACK AND APPROXIMATION METHODS: DISCRETE HANKEL, MELLIN AND DATA-ADAPTIVE TRANSFORMS  (leaves 609..688)


#### P11.C01 Diagnosis and method selection when no exact discrete transform applies  (leaves 609..621, 13 leaves)

| ord | key | kind | expression | recommended method (with the checked number) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 609 | `f201a9a5` | `Rule` | `Decision rule for Hankel-type transforms` | `use the exact DST/DCT forms for nu = +-1/2 (O(N log N)); the QDHT (one N x N matrix, spectral accuracy) when the function lives on a disc with Gaussian-like tails and F is negligible at S/R; FFTLog (O(N log N), exact on log-trigonometric polynomials) when the data are on a wide logarithmic range with power-law behaviour; Ogata quadrature when only a few output k are needed or the integrand oscillates or decays slowly; asymptotic expansions of J_nu for x above about 40; a high-precision series below` |
| 610 | `6014c9e2` | `Rule` | `Decision rule for covariance-based transforms` | `exact eigendecomposition for p up to a few thousand (O(p**3)); Lanczos or block Krylov for the top k <= 100 eigenpairs of a matrix with fast products; randomised SVD or sketching when n and p are both large and the spectrum decays; Nystrom for PSD kernel matrices; incremental SVD or Frequent Directions for streams; and the DCT/DFT/DST (fixed fast transforms) when the covariance is Toeplitz or Markov and a coding-gain loss of 0.02 dB (N = 8, rho = 0.95) is acceptable` |
| 611 | `823f69da` | `Rule` | `Decision rule for polynomial transforms on a finite grid` | `dense orthogonal matrix from a stable construction (Lanczos or tridiagonal eigenproblem) for N up to a few thousand; fast polynomial transforms (O(N log**2 N)) beyond; exact rational arithmetic only as a reference up to N of about 100; the plain forward recurrence only below the measured stability limits (Gram: N up to about 30 for 1e-8 orthogonality)` |
| 612 | `c46da011` | `Rule` | `Decision rule for zero finding of Bessel functions` | `McMahon plus Newton for m > nu, Olver uniform (Airy-zero) start for m <= nu or nu above about 10, monotone phase iteration or Sturm bracketing when a guaranteed order of the zeros is required, high-precision arithmetic when x exceeds 20 in double precision` |
| 613 | `bb942606` | `Rule` | `Red flags of a failing discretisation` | `a nonzero FFTLog or QDHT output at the grid ends (wrap-around or truncated bandlimit), a Parseval or orthogonality defect above the target (QDHT), orthogonality loss above 1e-8 in a recurrence-built polynomial matrix, a Lanczos residual that stagnates (loss of orthogonality), and a sample covariance eigenvalue near the Marchenko-Pastur edge (not a signal)` |
| | | | **Choosing a Hankel algorithm** | |
| 614 | `757e4424` | `Row` | `smooth radial f on [0, R], N <= 40` | `QDHT, error about F(S/R): 3.0e-11 at N = 16 for the Gaussian pair` |
| 615 | `bbfab47b` | `Row` | `many output points, log range e**+-12.8` | `FFTLog with low-ringing k0*r0: 1.9e-11 at N = 256, Delta = 0.1` |
| 616 | `20478285` | `Row` | `single k, slow decay f ~ 1/x` | `Ogata, h = 1/16, N = 64: error 2.0e-4` |
| 617 | `9e71c847` | `Row` | `nu = +-1/2` | `DST-I or DCT-VIII-type, exact and orthogonal` |
| | | | **Choosing a low-rank method** | |
| 618 | `09818129` | `Row` | `top-k, A available as matvec, gap present` | `Lanczos (error 1/6 to 1/14 of the Kaniel-Paige bound in the measured run)` |
| 619 | `2567214d` | `Row` | `decaying spectrum, large dense A` | `randomised range finder with 1 or 2 power steps (error 1.1 times optimal after q = 1)` |
| 620 | `305f49dc` | `Row` | `PSD kernel matrix` | `Nystrom (error A - A_nys is PSD, verified)` |
| 621 | `01b707f3` | `Row` | `row stream` | `Frequent Directions (error below norm(A - A_k)_F**2/(l - k), verified)` |


#### P11.C02 Randomised and sketched low-rank approximation with measured error  (leaves 622..633, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 622 | `0dc91ab6` | `Rule` | `Randomised range finder error against the optimum (measured, 60 x 40 matrix with sigma_j = 2**(-j/2), k = 5, oversampling p = 5 so ell = 10 columns, 30 trials, Frobenius and spectral errors of A - Q*Q**T*A)` | `q = 0 power steps: 0.1458 and 0.1228; q = 1: 0.0497 and 0.0379; q = 2: 0.0458 and 0.0333, against the optimal rank-10 values 0.0442 (Frobenius) and 0.0313 (spectral), i.e. 3.3x and 3.9x too large at q = 0 and 1.04x and 1.07x at q = 2 (see the randomised SVD entry of the functional-approximation catalog for the algorithm)` |
| 623 | `4b8166c1` | `Rule` | `Randomised SVD bound check (verified)` | `the Halko-Martinsson-Tropp expectation bounds (1 + k/(p - 1))**(1/2)*(sum_(j>k) sigma_j**2)**(1/2) = 0.375 (Frobenius) and (1 + sqrt(k/(p - 1)))*sigma_(k+1) + (e*sqrt(k + p)/p)*(sum_(j>k) sigma_j**2)**(1/2) = 0.804 (spectral) for k = 5, p = 5 are not violated by the measured means 0.146 and 0.123; they bound the error against the best rank-k approximation, whereas the sample uses ell = k + p = 10 columns and is compared above with the rank-10 optimum` |
| 624 | `89f3d869` | `Rule` | `Power-scheme exponent` | `with q power iterations the spectral expectation bound improves to (1 + sqrt(k/(p-1)) + (e*sqrt(k + p)/p)*sqrt(min(m, n) - k))**(1/(2*q + 1))*sigma_(k+1), so the algebraic constant is raised to the power 1/(2*q + 1) and for slowly decaying spectra one or two steps recover near-optimal accuracy at a cost of 2*q extra products with A and A**T, with a QR re-orthonormalisation between steps to prevent the small singular directions from being lost in floating point (recalled)` |
| 625 | `f00a0d0f` | `Rule` | `A posteriori randomised estimate (Halko-Martinsson-Tropp, recalled)` | `for r independent Gaussian vectors omega_i, norm((I - Q*Q**T)*A)_2 <= 10*sqrt(2/pi)*max_(i<=r) norm((I - Q*Q**T)*A*omega_i)_2 with probability at least 1 - 10**(-r), which certifies a computed range basis at the cost of r additional products` |
| 626 | `52249c08` | `Rule` | `Single-pass sketched SVD (Tropp-Yurtsever-Udell-Cevher 2017, recalled)` | `with a range sketch Y = A*Omega and a co-range sketch W = Psi*A, set Q = orth(Y), X = (Psi*Q)^+*W and A ~ Q*X, which needs one pass over A (streaming or distributed data) at the price of a larger error than the two-pass method; sketch sizes k + p for Y and about 2*k + p for W are recommended` |
| 627 | `b36957be` | `Rule` | `Structured test matrices` | `a subsampled randomised Fourier/Hadamard transform (SRFT/SRHT) replaces the Gaussian Omega and reduces the cost of A*Omega from O(m*n*ell) to O(m*n*log ell), with the same error bounds up to logarithmic factors; a CountSketch (one random sign and one random row per input row) gives a subspace embedding in O(nnz(A)) time with embedding dimension O(d**2/eps**2) rows, compared with O(d/eps**2) for a Gaussian (recalled, Clarkson-Woodruff)` |
| 628 | `6067d397` | `Rule` | `Randomised block Krylov (Musco-Musco 2015, recalled)` | `the block Krylov subspace [A*Omega, (A*A**T)*A*Omega, ...] gives a (1 + eps) spectral low-rank approximation with O(log n/sqrt(eps)) iterations, against O(log n/eps) for the simple power scheme, and the bound is independent of the spectral gap` |
| 629 | `990e0c18` | `Rule` | `Nystrom approximation for PSD matrices (verified property)` | `A_nys = (A*Omega)*(Omega**T*A*Omega)^+*(A*Omega)**T satisfies A - A_nys PSD (30 x 30 rank-12 PSD example with six Gaussian probes: smallest eigenvalue of A - A_nys is -3.4e-13, largest 3.14, trace error 4.53); for Gaussian Omega with k + p columns the expected nuclear-norm error is bounded by (1 + k/(p - 1))*sum_(j>k) lambda_j (Gittens-Mahoney, Tropp et al., recalled), and a small diagonal shift of the core matrix (about sqrt(n)*machine epsilon*norm(Y)) stabilises the computation in floating point` |
| 630 | `5ee9a52e` | `Rule` | `Column Nystrom and leverage scores` | `sampling landmark columns of a kernel matrix by ridge leverage scores l_i(lambda) = (K*(K + lambda*I)**(-1))_ii gives a spectral-norm error of lambda plus a (1 + eps) factor with s = O(d_eff(lambda)/eps) landmarks, with recursive sampling (Musco-Musco) computing the scores in O(n*s**2) time; uniform sampling needs s = O(n*mu_coherence) columns (recalled)` |
| 631 | `702f7a69` | `Rule` | `Pivoted QR, CUR and DEIM` | `a column-pivoted QR gives rank-revealing factorisations with strong rank-revealing guarantees (Gu-Eisenstat) of the form sigma_i(R_11) >= sigma_i(A)/sqrt(1 + f**2*k*(n - k)); a CUR decomposition with O(k/eps) columns and rows gives (1 + eps) Frobenius error (Boutsidis-Drineas-Magdon-Ismail), and DEIM index selection (Sorensen-Embree) gives the interpolatory bound norm(A - P*A) <= norm((P**T*U)**(-1))*sigma_(k+1) (recalled)` |
| 632 | `fa612117` | `Rule` | `Stochastic Lanczos quadrature for log-determinants and Szego limits` | `log det A = trace(log A) is estimated by (1/m)*sum_j z_j**T*log(A)*z_j with Rademacher probes z_j (Hutchinson, variance 2*(norm(A)_F**2 - sum A_ii**2), verified: 328.8 versus 328.8 for a random symmetric 20 x 20 matrix) and each quadratic form by the k-step Lanczos Gauss quadrature norm(z)**2*e_1**T*log(T_k)*e_1; for the KMS matrix (N = 64, rho = 0.9, exact (N - 1)*log(1 - rho**2) = -104.63) one run with k = 20 and 50 probes gave -104.34 (relative error 2.7e-3), another with k = 30 -102.64, the probe noise (about 1/sqrt(m)) dominating the quadrature error which decays geometrically in k` |
| 633 | `bac7c7b6` | `Rule` | `Randomised KLT for large data` | `for an n x p data matrix with p large the leading r principal components follow from a randomised SVD of the centred data without forming the p x p covariance (cost O(n*p*(r + p_o)) versus O(n*p**2)), and the subspace error is controlled by the power-scheme bound above; the centring is done implicitly by subtracting the mean in the matrix products` |


#### P11.C03 Incremental, streaming and distributed PCA/SVD  (leaves 634..639, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 634 | `66bc939e` | `Rule` | `Exact rank-one column update (Brand 2002, verified)` | `appending a column c to A with thin SVD U*S*V**T gives the SVD of [A, c] from the SVD of the small core [[S, U**T*c], [0, norm(c_perp)]] (c_perp = c - U*U**T*c), and the singular values of the core agree with those of the extended 20 x 16 matrix to 1e-10 (5.480328, 3.696488, 2.685047, 1.837750, 0.980601); cost O(m*r**2) per column, with truncation to rank r after each update accumulating error` |
| 635 | `3e835c1b` | `Rule` | `Frequent Directions (Liberty 2013, verified)` | `keep a sketch B of ell - 1 rows, append rows, and when the buffer of 2*ell rows is full shrink all singular values by sigma_ell**2; then 0 <= x**T*(A**T*A - B**T*B)*x <= norm(A - A_k)_F**2/(ell - k) for unit x and k < ell (spectral error and PSD error), measured on a 400 x 30 stream: ell = 6, 10, 16 give spectral errors 63.38, 8.70, 0.5422 against the bounds 96.6, 24.5, 3.79 with k = ell/2, and the smallest eigenvalue of A**T*A - B**T*B stays nonnegative (9e-4)` |
| 636 | `457f212f` | `Rule` | `Frequent Directions cost and mergeability` | `amortised O(d*ell) per row (one SVD of a 2*ell x d buffer every ell rows), memory O(d*ell), and two sketches merge by stacking and shrinking again with the same error guarantee (Ghashami et al.), so the algorithm is suited to distributed data` |
| 637 | `6cfd1010` | `Rule` | `Exact merge of column blocks (verified, 30 x 6 and 30 x 7 blocks)` | `the singular values of [A_1, A_2] equal those of [U_1*S_1, U_2*S_2] (maximum difference 6.2e-15) because the right factors form a block orthogonal matrix, so a tree of small SVDs gives the exact SVD of a distributed matrix when the blocks are kept at full rank; truncating each block to rank 3 changes the three leading singular values from 6.7031, 5.1964, 4.7889 to 6.6869, 5.1632, 4.7328 (an error that grows with the discarded tails)` |
| 638 | `32681278` | `Rule` | `Oja's rule and streaming PCA` | `w <- w + eta_t*x_t*(x_t**T*w), w <- w/norm(w) is a stochastic power method with O(p) memory per component, and with step sizes eta_t of order 1/(gap*t) it reaches the near-optimal O(sigma**2/(gap**2*n)) error in the sine of the angle (Jain-Jin-Kakade-Netrapalli-Sidford 2016, recalled); the noisy power method (Hardt-Price) tolerates perturbations of size proportional to the gap in each iteration` |
| 639 | `eb049734` | `Rule` | `Forgetting factor and mean update (Ross et al. 2008, recalled)` | `incremental PCA with exponential forgetting multiplies the old singular values by a factor f < 1 before each block update and corrects the mean by appending the column sqrt(n_old*n_new/(n_old + n_new))*(mean_new - mean_old), maintaining the exact PCA of the centred data seen so far (up to truncation)` |


#### P11.C04 Krylov and spectral-transform eigensolvers for dominant eigenpairs of covariance and Toeplitz matrices  (leaves 640..651, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 640 | `1df3ee0a` | `Rule` | `Kaniel-Paige convergence bound (verified on a 60 x 60 diagonal matrix with lambda_1 = 1, lambda_2 = 0.6, lambda_n = 0, random start)` | `lambda_1 - theta_1 <= (lambda_1 - lambda_n)*tan(phi_1)**2/T_(k-1)(1 + 2*gamma_1)**2 with gamma_1 = (lambda_1 - lambda_2)/(lambda_2 - lambda_n) = 2/3 and phi_1 the angle between the start vector and the top eigenvector; measured errors 3.50e-1, 2.04e-3, 4.55e-6, 1.46e-8, 3.09e-11, 7.5e-14 at k = 2, 4, 6, 8, 10, 12 against bounds 4.92, 1.40e-2, 3.59e-5, 9.2e-8, 2.4e-10, 6.1e-13 (the bound is 6 to 14 times too large but has the right rate: the error falls by about 20 per step, 448 over steps 4 to 6, and 1/T_(k-1)(7/3)**2 falls by 19.7 per step)` |
| 641 | `7baef35f` | `Rule` | `Free residual of Lanczos (verified, n = 40, 12 steps)` | `the residual of the Ritz pair (theta, y = Q_k*s) satisfies norm(A*y - theta*y) = beta_k*abs(s_k) with s_k the last component of the eigenvector of T_k, computed without applying A again (residuals 9.52e-3, 2.55e-2, 4.51e-2 for the top three Ritz values, equal to beta_k*abs(s_k) to 1e-12), and the distance from theta to the spectrum is at most this residual (observed distances 7.2e-4, 6.0e-3, 9.1e-3)` |
| 642 | `7a78dec4` | `Rule` | `Loss of orthogonality and its cure` | `in floating point the Lanczos vectors lose orthogonality as soon as a Ritz value converges (Paige 1971), producing ghost copies of converged eigenvalues; full reorthogonalisation costs O(n*k**2), while selective (Parlett-Scott) and partial (Simon) reorthogonalisation monitor the loss and cost O(n*k) on average; the measured runs above used full reorthogonalisation twice per step` |
| 643 | `7e94acdb` | `Rule` | `Restarted Lanczos` | `implicitly restarted Lanczos (Sorensen, the ARPACK method) and thick-restart Lanczos (Wu-Simon) keep a fixed number m of Lanczos vectors, compress with a polynomial filter or the retained Ritz vectors and continue, with memory O(n*m) and convergence determined by the filter polynomial; typical choice m = 2*k to 3*k for k wanted eigenpairs (recalled)` |
| 644 | `a5435856` | `Rule` | `Block Lanczos and clustered spectra` | `a block of b starting vectors resolves eigenvalue clusters of multiplicity up to b that single-vector Lanczos finds only through rounding; the price is b matrix products per step, and the block size is chosen from the cluster width of the leading eigenvalues (for the AR(1) covariance the leading eigenvalues are well separated, 6.2030 and 1.0072 at N = 8, so b = 1 suffices)` |
| 645 | `9f1a8a38` | `Rule` | `Chebyshev-filtered subspace iteration (CheFSI, Zhou-Saad)` | `apply T_m((A - c*I)/e) with the interval [c - e, c + e] covering the unwanted part of the spectrum, which damps those components by 1/T_m(1 + 2*gap/width) per iteration with m products per step and a Rayleigh-Ritz projection; used when many eigenpairs of a spectrum slice are needed and orthogonalisation of a long Krylov basis is too costly (recalled)` |
| 646 | `43c683a4` | `Rule` | `LOBPCG and Jacobi-Davidson` | `LOBPCG (Knyazev) minimises the Rayleigh quotient over span of the current block, its previous step and the preconditioned residuals, converging with the preconditioner quality for extremal eigenpairs; Jacobi-Davidson corrects a Ritz vector by an approximate solution of the projected correction equation and reaches interior eigenvalues with a shift (recalled)` |
| 647 | `29f09ee4` | `Rule` | `FEAST contour filter (Polizzi, verified identity)` | `the trapezoid rule with ne nodes z_j = r*exp(2*pi*i*(j + 1/2)/ne) on a circle of radius r around 0 gives the rational filter f(x) = (1/ne)*sum_j z_j/(z_j - x) = 1/(1 + (x/r)**ne) exactly for real x (checked to 1e-13); with ne = 8: f(0.5r) = 0.9961, f(0.9r) = 0.6991, f(1.1r) = 0.3181, f(2r) = 0.0039, with ne = 16: f(0.9r) = 0.8437, f(1.1r) = 0.1787, f(2r) = 1.5e-5, so subspace iteration converges at the rate abs(f(lambda_(M+1))/f(lambda_M)) per step (each step costs ne shifted linear solves, parallel over the nodes)` |
| 648 | `9ce16a6f` | `Rule` | `Sylvester inertia and spectrum slicing` | `the number of eigenvalues of a symmetric matrix in an interval (a, b] equals the difference of the numbers of negative pivots of the LDL**T factorisations of A - b*I and A - a*I (Sylvester's law of inertia), so a spectrum can be cut into slices with equal eigenvalue counts and each slice solved independently by shift-and-invert Lanczos (recalled)` |
| 649 | `acaf6671` | `Rule` | `Toeplitz matrix-vector products in Krylov methods` | `T_n*x costs three FFTs of length 2n by circulant embedding (verified above), so k Lanczos steps cost O(k*n*log n) and the Strang or Chan circulant preconditioner (clustering, see the Szego part) accelerates solves; the extreme eigenvalues of T_n(f) converge to ess inf f and ess sup f monotonically, which gives starting intervals for Chebyshev filters` |
| 650 | `05dba49d` | `Rule` | `Trench-type eigenvalue refinement for symmetric Toeplitz matrices` | `the Szego theorem gives first guesses lambda_k ~ f(theta_k) for banded symbols, and the eigenvalues are refined by bisection with the Sturm count from a Levinson-type determinant recursion or by Newton on the secular function, O(n**2) per eigenvalue (Trench 1989, recalled); the eigenvalues of the KMS matrix are given in closed form by the secular roots in the KLT part, which avoids any iteration beyond a one-dimensional root finder` |
| 651 | `0e3079eb` | `Rule` | `Tridiagonal route for structured transforms` | `when a transform matrix has a Jacobi matrix or a commuting tridiagonal matrix (Gram, Krawtchouk, Hahn, Slepian DPSS), its eigenvectors are obtained in O(N) per vector by bisection plus inverse iteration or all at once by implicit QL in O(N**2), with orthogonality at machine precision, which is the stable replacement of the forward recurrence (Gram recurrence deviation 7e-9 at N = 32 versus 2.2e-16 for the Lanczos construction at N = 256)` |


#### P11.C05 Fast Hankel, Bessel and special-function transforms  (leaves 652..662, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 652 | `3b81d5ca` | `Rule` | `FFTLog extension recipe` | `reduce wrap-around by enlarging the logarithmic range (the same sampling Delta, more points) or by padding with analytic power-law tails; measured, enlarging the range of the Gaussian family from e**+-6.4 to e**+-12.8 (N from 128 to 256 at Delta = 0.1) reduced the error from 4.3e-4 to 1.9e-11 at O(N log N) cost, while halving Delta from 0.1 to 0.05 at fixed range changed nothing (1.9e-11), so the range is the dominant parameter once Delta resolves the log-scale structure` |
| 653 | `83292a34` | `Rule` | `Hankel asymptotic expansion for large argument (DLMF 10.17, verified)` | `J_nu(x) ~ sqrt(2/(pi*x))*(P*cos(chi) - Q*sin(chi)) with chi = x - nu*pi/2 - pi/4, P ~ sum_k (-1)**k*a_(2*k)(nu)/x**(2*k), Q ~ sum_k (-1)**k*a_(2*k+1)(nu)/x**(2*k+1), a_k(nu) = prod_(j=1..k) (4*nu**2 - (2*j - 1)**2)/(k!*8**k); absolute errors with 1, 2, 3, 4 terms of P and Q: nu = 0: x = 10: 1.7e-4, 2.5e-6, 1.2e-7, 1.2e-8; x = 20: 3.0e-5, 1.2e-7, 1.5e-9, 4.1e-11; x = 40: 4.5e-7, 5.8e-10, 2.3e-12, 1.8e-14; nu = 1, x = 40: 9.2e-6, 7.1e-9, 2.1e-11, 1.3e-13; nu = 2, x = 40: 4.2e-6, 1.5e-9, 4.3e-12, 2.9e-14` |
| 654 | `4d64662e` | `Rule` | `Power series versus asymptotics in double precision (measured)` | `the Maclaurin series of J_0 in double precision has absolute error 1.7e-16, 2.3e-14, 7.8e-11, 1.2e-5, 9.7e-2 at x = 5, 10, 20, 30, 40 because its largest term is about exp(x)/sqrt(2*pi*x) (26, 2.8e3, 4.3e7, 7.8e11, 1.5e16), so the series is usable only for x below about 8 to 10, the asymptotic series with four terms from about x = 40 (1e-14) and a recurrence or higher precision in between` |
| 655 | `94fb6c6c` | `Rule` | `Miller backward recurrence versus upward recurrence (measured, x = 10, integer orders)` | `the upward recurrence J_(n+1) = (2*n/x)*J_n - J_(n-1) from exact J_0, J_1 has relative errors 1.2e-16, 5.4e-16, 5.3e-13, 5.3e-8 at n = 5, 10, 15, 20 (the minimal solution is lost once n exceeds x), whereas the backward recurrence started at n = 40 with J_41 = 0, J_40 = 1e-30 and normalised by J_0 + 2*sum J_(2k) = 1 reproduces all orders to 2e-16; the Fourier-Bessel and Dini coefficients for many orders are computed with the backward scheme` |
| 656 | `e8eea5b8` | `Rule` | `Precision law of the series evaluation` | `at working precision t digits the power series for J_nu(x) keeps about t - 0.434*x digits (the lost digits equal log10 of the largest term), so locating zeros near x = 100 needs more than 43 + target digits; measured, a 40-digit Newton iteration for the zeros j_(0,m) with m near 32 (x about 100) returned wrong values (cutoff 7.76 instead of 12.4 in a QDHT run) while a 60-digit run was correct` |
| 657 | `debe5591` | `Rule` | `Townsend fast discrete Hankel transform (SIAM J. Numer. Anal. 2015, recalled)` | `evaluates the Bessel kernel matrix J_nu(j_m*j_n/S) by splitting into a region where the argument is small (handled by a low-rank Chebyshev expansion) and a region where the asymptotic expansion above applies (turned into diagonal scalings and DST/DCT-type transforms), giving O(N*(log N)**2/log log N) operations for the QDHT matrix-vector product instead of O(N**2)` |
| 658 | `c0135a40` | `Rule` | `Exact fast cases of the QDHT` | `nu = +-1/2 are DST-I and the cosine analogue with O(N log N) cost, and nu = 1/2 + integer reduces to derivatives of those (the half-integer Bessel functions are elementary), so radial transforms in odd dimensions are fast and exact on the zero grid` |
| 659 | `31a0bae5` | `Rule` | `NUFFT route for integer order (recalled)` | `the order-n Hankel transform of f(r) equals the two-dimensional Fourier transform of f(r)*exp(i*n*theta) up to the factor 2*pi*(-i)**n, so a type-1 or type-2 nonuniform FFT on a polar point set gives all M outputs in O(M*log M + M*\|log eps\|**2) operations for tolerance eps in two dimensions (cost statement as in the NUFFT literature), advantageous when the radial and spectral grids are not log or Bessel-zero spaced` |
| 660 | `38234f18` | `Rule` | `Butterfly algorithms for oscillatory special-function kernels (O'Neil-Woolfe-Rokhlin 2010, Li-Yang-Martin-Ho-Ying 2015, recalled)` | `matrices K(k_i, r_j) = J_nu(k_i*r_j) with k*r large are complementary low-rank (every block of a hierarchical partition with size product of order one has low numerical rank), and the butterfly factorisation applies them in O(N log N) operations after a precomputation that was O(N**2) in the original algorithm and O(N log N) with random sampling in the later one` |
| 661 | `2ff80abc` | `Rule` | `Non-oscillatory low-rank structure` | `on boxes where k*r stays below a few tens the Bessel kernel is analytic, a Chebyshev tensor-product interpolant of degree O(log(1/eps)) in each variable gives a rank-O(log(1/eps)) factorisation of the block, the elementary building block of fast Hankel and Fourier-Bessel algorithms (recalled)` |
| 662 | `53d8b7c7` | `Rule` | `Hankel digital filters as a fast alternative` | `the log-grid convolution view yields filter weights tabulated once (hundreds of coefficients) so that each Hankel value costs one dot product, with typical accuracy 1e-6 to 1e-10 for smooth functions and no FFT; the coefficients are obtained by the same construction as the FFTLog kernel and are valid for a fixed order nu and kernel-argument offset (recalled)` |


#### P11.C06 Fast and stable orthogonal-polynomial transforms  (leaves 663..670, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 663 | `0e7f1aaf` | `Rule` | `Driscoll-Healy-Rockmore fast polynomial transform (SIAM J. Comput. 1997, recalled)` | `expansions in any family satisfying a three-term recurrence are evaluated at N points in O(N*log**2 N) operations by recursive splitting and Chebyshev-based bridging, and applied to the Hamming-weight (Krawtchouk) transforms on distance-transitive graphs; the original version is numerically unstable for large N without the stabilisations below` |
| 664 | `5fbdfd33` | `Rule` | `Potts-Steidl-Tasche cascade (Math. Comp. 1998, recalled)` | `the associated polynomials of the recurrence produce a divide-and-conquer evaluation at Chebyshev nodes in O(N*log**2 N) with stabilisation by node placement and by transfer of the intermediate expansions to the Chebyshev basis, usable for Legendre, Jacobi and Gegenbauer transforms with precision about 1e-10 to 1e-13 for moderate N` |
| 665 | `caf69c02` | `Rule` | `Alpert-Rokhlin fast Legendre evaluation (1991, recalled)` | `a Legendre expansion of N terms is evaluated at N Chebyshev-type nodes in O(N log N) operations after an expensive precomputation, using a fast-multipole-like hierarchical representation of the Legendre-to-Chebyshev connection; the discrete Legendre transform at Gauss nodes then reduces to this operator plus the DCT` |
| 666 | `086b06dd` | `Rule` | `Hale-Townsend Chebyshev-Legendre transform (SIAM J. Sci. Comput. 2014, recalled)` | `the Legendre coefficients are obtained from Chebyshev coefficients by an asymptotic formula for P_n that splits the conversion into a few diagonal-scaled DCT/DST products and a short correction, O(N*(log N)**2/log log N) operations, stable, with measured accuracy near machine precision for N up to millions` |
| 667 | `fa5dd236` | `Rule` | `Toeplitz-Hankel structure of connection matrices (Townsend-Webb-Olver 2018, recalled)` | `conversion matrices between Chebyshev, Legendre and Jacobi bases are Hadamard products of Toeplitz and Hankel matrices (diagonal scalings and structured sums), so the conversion costs O(N log**2 N) by the circulant embedding and FFT already used above, and Jacobi transforms follow with the same complexity` |
| 668 | `17a40d04` | `Rule` | `Gauss nodes and weights in O(N)` | `Bogaert's asymptotic algorithm computes N Gauss-Legendre nodes and weights with O(1) cost each for N >= 100, the Glaser-Liu-Rokhlin method uses Taylor propagation of the differential equation at O(N) total cost, and Hale-Townsend extend this to Gauss-Jacobi (recalled); these feed the discrete Legendre transform of the Gauss-node part above` |
| 669 | `07d8fc11` | `Rule` | `Spherical harmonic analogue` | `the Driscoll-Healy sampling theorem on 2N equispaced colatitudes with Gauss or equiangular weights makes the spherical harmonic transform exact for band limit N at O(N**2 log**2 N) cost with the fast Legendre step, the extension of the fast discrete polynomial transform to the sphere (recalled)` |
| 670 | `8381ee8a` | `Rule` | `Reference check for discrete families` | `the Rodrigues forms make Gram, Krawtchouk, Charlier, Meixner and Hahn values rational numbers (verified exactly above), so a fast or floating-point implementation can be validated against exact integer-arithmetic values for N up to about 100 before trusting it at larger N, together with the orthogonality defect norm(Q**T*Q - I) as a cheap global test` |


#### P11.C07 Stable zeros of Bessel functions and error laws  (leaves 671..677, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 671 | `be6ee2dd` | `Rule` | `McMahon start fails for m <= nu` | `Newton from the three-term McMahon value converged to the wrong zero in all three checked cases for nu = 50 (m = 1: start 65.45 led to 80.51, a zero far above the first; m = 2: 69.17 led to 67.70, the third zero; m = 3: 72.84 led to 72.19, the fourth zero), and for nu = 10, m = 1 Newton from the bare value beta = 18.06 converged to the second zero 18.43 (verified); a start must be validated by the zero count N(x) before Newton is accepted` |
| 672 | `f2eceb4f` | `Rule` | `Olver uniform leading approximation (verified)` | `j_(nu,m) ~ nu*z(zeta) with zeta = nu**(-2/3)*a_m, a_m the m-th (negative) zero of the Airy function Ai (a_1 = -2.33810741, a_2 = -4.08794944, a_3 = -5.52055983) and z(zeta) > 1 defined by (2/3)*(-zeta)**(3/2) = sqrt(z**2 - 1) - arcsec(z); absolute error for m = 1: 2.6e-3, 1.4e-3, 7.0e-4, 2.8e-4, 1.4e-4 for nu = 5, 10, 20, 50, 100 (about 0.014/nu) and the same size for m = 2, 3, e.g. nu = 50: 62.8074 against 62.8077 and 67.6971 against 67.6974` |
| 673 | `c499f5a0` | `Rule` | `Newton refinement of Bessel zeros (verified)` | `with the exact derivative J_nu' = -J_(nu+1) + (nu/x)*J_nu the errors from the three-term McMahon start for nu = 10, m = 1 are 3.4e-1, 1.1e-2, 4.2e-6, 6.1e-13, 1.3e-26, 5.5e-54 (quadratic convergence, one correct digit doubling each step), and for nu = 0, m = 1 from 1.8e-3: 6.4e-7, 8.4e-14, 1.5e-27, 4.5e-55; from the Olver start (error 1.4e-3 at nu = 10) the measured Newton constant e_(k+1) = 0.035*e_k**2 gives 6.9e-8 after one step and 1.7e-16 after two, i.e. two steps reach double precision` |
| 674 | `ee9f9680` | `Rule` | `Monotone phase iteration` | `because the Nicholson phase satisfies theta_nu' = 2/(pi*x*M_nu**2) > 0, the zeros of J_nu solve theta_nu(x) = (m - 1/2)*pi (mod the branch) and the Newton iteration x <- x - (theta_nu(x) - (m - 1/2)*pi)*pi*x*M_nu(x)**2/2 uses a strictly increasing function (no oscillation of the residual), which is the idea behind phase-function methods that cost O(1) per zero independent of nu (Bremer, recalled)` |
| 675 | `919767c4` | `Rule` | `Sturm bracketing` | `the zeros interlace in the order j_(nu-1,m) < j_(nu,m) < j_(nu-1,m+1) and y_(nu,m) < j_(nu,m) < y_(nu,m+1), so a bisection or safeguarded Newton step started from the interval between consecutive zeros of J_(nu-1) can never jump to another zero; the interlacing was verified for nu = 0 versus 1 (j_(0,m) < j_(1,m) < j_(0,m+1), m <= 7)` |
| 676 | `88cea6af` | `Rule` | `Optimal truncation of the Hankel asymptotic series` | `the terms of P and Q decrease while k <= 2*x and then grow, so the smallest term, of order exp(-2*x), bounds the attainable error (for x = 20 about 1e-17, for x = 10 about 2e-9), which is why four terms at x = 10 (1.2e-8) are close to optimal and why x >= 20 is needed for double precision with the full series` |
| 677 | `5c8c46f3` | `Rule` | `Wronskian normalisation and the Y weights` | `the weights w_k = Y_nu/J_(nu+1) of the Ogata formula and the phase derivative both rest on the Wronskian J_nu*Y_nu' - J_nu'*Y_nu = 2/(pi*x) (verified), which is also the correctness check of any J_nu, Y_nu pair at the nodes (Y_0(1) = 0.0882570, Y_1(1) = -0.7812128, J_0(1) = 0.7651977, J_1(1) = 0.4400506)` |


#### P11.C08 Certification and error control  (leaves 678..684, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 678 | `bef51f46` | `Rule` | `Certificates for the QDHT` | `the quantities f(R) (boundary value), F(S/R) (spectral tail), the orthogonality defect max abs(T**2 - I) and the Fourier-Bessel Parseval residual are all computable; for the Gaussian pair at N = 16 the tail F(S/R) = 4.0e-10 exceeds the measured error 3.0e-11, the Parseval sum equals 0.5000000000000001 against 0.5, and the defect is 1.1e-7, so the dominant uncertainty is the spectral tail, bounded above by the tail value (measured ratios 0.07 to 0.27)` |
| 679 | `c65dfecd` | `Rule` | `Round-trip tests certify nothing about accuracy` | `for q = 0 and low-ringing k0*r0 the FFTLog matrix is orthogonal and an involution, so applying the transform twice returns the input to machine precision (M**2 = I to 1.5e-15) whatever the wrap-around error; the accuracy must be certified instead by comparing against a closed-form pair, by repeating with a doubled logarithmic range (error 4.3e-4 to 1.9e-11 in the example), or by evaluating a second algorithm (Ogata at a few k)` |
| 680 | `a55ca5bf` | `Rule` | `Two-algorithm cross-checks` | `for the pair exp(-r**2/2) the QDHT (N = 16, error 3.0e-11), FFTLog (N = 256, error 1.9e-11) and Ogata (h = 1/128, error 9.4e-12 for the related Hankel integral) agree with the closed form at the 1e-11 level, and disagreement between two of them beyond the claimed tolerances locates the failing method (wrap-around for FFTLog, bandlimit for the QDHT, truncation of the node sum for Ogata)` |
| 681 | `337b53ab` | `Rule` | `Residual and perturbation certificates for eigenproblems` | `for symmetric A and a unit vector y the residual norm(A*y - theta*y) bounds the distance from theta to the spectrum (verified: 7.2e-4, 6.0e-3, 9.1e-3 below the residuals 9.5e-3, 2.6e-2, 4.5e-2) and, by Davis-Kahan, the sine of the angle between y and the true eigenspace is at most residual/gap, so a PCA component is certified only when the gap to the next eigenvalue is known to exceed the residual by a margin; clustered leading eigenvalues call for reporting the subspace instead of the vectors` |
| 682 | `9c485c9c` | `Rule` | `Backward error of structured solvers` | `Levinson-Durbin for symmetric positive definite Toeplitz systems is weakly stable (Cybenko 1980, error grows with the condition number), the Schur algorithm gives a comparable bound, and for indefinite or nearly singular Toeplitz matrices only look-ahead variants or iterative refinement with FFT-based Gohberg-Semencul products (O(n log n) per step) are reliable (recalled); Hilbert-type Hankel matrices have cond_2 growing like 33.97**n (measured above) so the moment (monomial) representation must be abandoned for n above about 12 in double precision` |
| 683 | `6b7bc26b` | `Rule` | `Interval and rational certification` | `rational arithmetic gives exact orthogonality and norms for the discrete polynomial families at moderate N (all identities in the polynomial part were checked in exact fractions), enclosures of Bessel zeros follow from interval Newton or Krawczyk iteration on J_nu evaluated with its series and a rigorous remainder (the alternating series has remainder bounded by the first omitted term only after the largest term, which is why the digits lost above must be budgeted), and the zero count in an interval is certified by the Nicholson phase difference theta_nu(b) - theta_nu(a) (recalled)` |
| 684 | `06bd0687` | `Rule` | `Monitoring orthogonality loss` | `for any recurrence-built orthogonal transform the quantity norm(Q**T*Q - I)_max should be evaluated on a sample of rows; the Gram recurrence reaches 1e-8 at N = 32 and 2e-4 at N = 48 (measured), while the Lanczos-based construction stays at 2.2e-16 at N = 256, and a deviation above about 1e-10 invalidates the Parseval-based coefficient interpretation` |


#### P11.C09 Approximation by simpler functions and cross-references  (leaves 685..688, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 685 | `684b7628` | `Rule` | `Low-rank and hierarchical approximation of kernel transforms` | `when the Bessel or Mellin kernel matrix is not low rank globally, hierarchical (HSS, butterfly) approximations are covered by the fast kernel transform and butterfly rules of the functional-approximation catalog (see Fast Multipole Is A Hierarchical Low Rank Statement and Butterfly And Fourier Integral Operator Rules there); the discrete Hankel and Mellin transforms above supply the specific kernels and the accuracy tables` |
| 686 | `25c91fc4` | `Rule` | `Rational and exponential-sum approximation of the transform` | `a Hankel or Mellin transform that cannot be tabulated can be replaced by a rational (Pade, AAA) or exponential-sum surrogate of the data and transformed termwise (see the Pade Approximant Definition rule and the exponential-sum parts of the functional-approximation catalog); the Prony pencil above gives the exact nodes of an exponential sum from Hankel matrices` |
| 687 | `b4998b09` | `Rule` | `Quadrature alternatives` | `double-exponential and sinc quadrature for Hankel integrals beyond Ogata nodes (see Ogata Quadrature for Hankel Integrals (Ogata 2005) and the sinc and double exponential part of the functional-approximation catalog) and the numerical inverse Mellin and Hankel rules (Inverse Mellin Trapezoid, Inverse Mellin Aliasing Error there) cover the cases where the transform is needed in the opposite direction` |
| 688 | `f694310a` | `Rule` | `Linear-algebra fallbacks by name` | `the Lanczos recurrence and the loss-of-orthogonality statement are in the numerical linear algebra part of the derivatives registry (see Lanczos recurrence and Loss of orthogonality in Lanczos there) and the randomised SVD rules in the functional-approximation catalog (Randomized SVD (Halko-Martinsson-Tropp) and its spectral bound); the entries above add the measured error tables and the streaming and sketching variants specific to discrete transforms` |


# 17. REGENERATION
Rebuild `.vhmk` from `discrete-hankel-mellin-kl-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
