# TWO- AND N-DIMENSIONAL DFT/FFT TREE CONTAINER — `FftndTree` (`$std::tree::fftnd`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `fftnd-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::fftnd` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 950 entries** of [`fftnd-transforms.md`](./fftnd-transforms.md) (299 table rows + 651 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16221..E16228` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given an image, array or lattice signal and a 2D/nD DFT convention, which FFT2/IFFT2/FFTn result, property, algorithm or fallback method applies, with what exactness and cost?"*

```mermaid
flowchart LR
    CAT["fftnd-transforms.md<br/>(950 entries)"] --> BLD["FftndTreeBuilder"] --> V[".vfftnd (mmap, CRC32C)"] --> TREE["FftndTree"] --> EMIT["FftndEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **25 Parts**, **77 Chapters**, **103 Groups**, **950 Leaves** (651 rules + 299 rows), **206 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **17708 B (~17.3 KiB)**; Cold (Tier 4) = 16N: 15200 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: FftndLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: FftndBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: FftndLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vfftnd` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`FftndEpochGuard`); `.vfftnd` magic `"VFFTND"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16221..E16228`)
```vetra
$struct: $state_fftndtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_fftndtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_fftndtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_fftndtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_fftndtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_fftndtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_fftndtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "fftnd_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_fftndtree_empty;
    $transition: ($from <- &$state_fftndtree_empty,          $to <- &$state_fftndtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_fftndtree_ingesting; }
    $transition: ($from <- &$state_fftndtree_ingesting,      $to <- &$state_fftndtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_fftndtree_canonicalizing; }
    $transition: ($from <- &$state_fftndtree_canonicalizing, $to <- &$state_fftndtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_fftndtree_phf_building; }
    $transition: ($from <- &$state_fftndtree_phf_building,   $to <- &$state_fftndtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_fftndtree_frozen_ready; }
    $transition: ($from <- &$state_fftndtree_empty,          $to <- &$state_fftndtree_mmap_readonly,  $guard <- (vfftnd_opened == true))            { $current_state <- &$state_fftndtree_mmap_readonly; }
    $transition: ($from <- &$state_fftndtree_mmap_readonly,  $to <- &$state_fftndtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_fftndtree_corrupted; }
}
$struct: FftndRuleNotFound        { u32 code <- 16221u; str error_id <- "E16221"; str head; str message; }
$struct: FftndOutsideValidity     { u32 code <- 16222u; str error_id <- "E16222"; u32 leaf; str validity_note; str message; }
$struct: FftndCatalogCorruptError { u32 code <- 16228u; str error_id <- "E16228"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { FftndLeafHot, FftndBranchRecord, FftndLeafCold,
               $state_fftndtree_empty, $state_fftndtree_ingesting, $state_fftndtree_canonicalizing, $state_fftndtree_phf_building, $state_fftndtree_frozen_ready, $state_fftndtree_mmap_readonly, $state_fftndtree_corrupted,
               FftndRuleNotFound, FftndOutsideValidity, FftndCatalogCorruptError },
    $stmac:  { fftnd_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`fftnd-transforms.md`](./fftnd-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **DEFINITIONS OF THE 2D, 3D AND ND DFT** | 0 | 68 | 68 |
| P01.C01 | Two-Dimensional DFT and Inverse | 0 | 21 | 21 |
| P01.C02 | Three-Dimensional DFT and Inverse | 21 | 30 | 9 |
| P01.C03 | N-Dimensional DFT and Inverse | 30 | 42 | 12 |
| P01.C04 | Inverse Transforms IFFT2, IFFT3 and IFFTn | 42 | 51 | 9 |
| P01.C05 | Library and Software Conventions | 51 | 68 | 17 |
| **P02** | **SEPARABILITY, TENSOR PRODUCTS AND VEC IDENTITIES** | 68 | 114 | 46 |
| P02.C01 | Separability of the Kernel | 68 | 83 | 15 |
| P02.C02 | Kronecker Product Form | 83 | 105 | 22 |
| P02.C03 | BCCB and Block-Toeplitz Structure | 105 | 114 | 9 |
| **P03** | **ROW-COLUMN ALGORITHM AND OPERATION COUNTS** | 114 | 137 | 23 |
| P03.C01 | Row-Column Method | 114 | 137 | 23 |
| **P04** | **VECTOR-RADIX FFT** | 137 | 156 | 19 |
| P04.C01 | Vector-Radix 2x2 Algorithm | 137 | 156 | 19 |
| **P05** | **POLYNOMIAL TRANSFORMS AND NUSSBAUMER ALGORITHMS** | 156 | 179 | 23 |
| P05.C01 | Polynomial Transform Definitions | 156 | 167 | 11 |
| P05.C02 | Nussbaumer Algorithm for 2D Cyclic Convolution | 167 | 179 | 12 |
| **P06** | **INDEX MAPPINGS: GOOD-THOMAS AND COOLEY-TUKEY 1D TO ND** | 179 | 210 | 31 |
| P06.C01 | Good-Thomas (Prime-Factor) Mapping | 179 | 192 | 13 |
| P06.C02 | Agarwal-Cooley Convolution Mapping | 192 | 197 | 5 |
| P06.C03 | Cooley-Tukey Index Mapping (with Twiddles) | 197 | 206 | 9 |
| P06.C04 | Generalised Index Maps | 206 | 210 | 4 |
| **P07** | **PROPERTY TABLE FOR THE 2D DFT (CIRCULAR INDEX CONVENTIONS)** | 210 | 304 | 94 |
| P07.C01 | Core Rules | 210 | 211 | 1 |
| P07.C02 | Fundamental Properties | 211 | 236 | 25 |
| P07.C03 | Index Rearrangements, Scaling and Sampling | 236 | 246 | 10 |
| P07.C04 | Rotations and Transposition | 246 | 261 | 15 |
| P07.C05 | Parseval, Convolution and Correlation | 261 | 286 | 25 |
| P07.C06 | Differences, Derivatives and Differential Operators | 286 | 304 | 18 |
| **P08** | **HERMITIAN SYMMETRY, HALF-PLANE STORAGE AND REAL-INPUT PACKING** | 304 | 340 | 36 |
| P08.C01 | Hermitian Symmetry of Real Arrays | 304 | 311 | 7 |
| P08.C02 | Half-Plane Storage Layouts (r2c, rfft2) | 311 | 322 | 11 |
| P08.C03 | Packing of Real Data | 322 | 328 | 6 |
| P08.C04 | fftshift and ifftshift in 2D and nD | 328 | 340 | 12 |
| **P09** | **2D AND 3D DFT PAIRS FOR STANDARD SIGNALS** | 340 | 399 | 59 |
| P09.C01 | Core Rules | 340 | 341 | 1 |
| P09.C02 | Impulses, Constants and Plane Waves | 341 | 355 | 14 |
| P09.C03 | Lines, Crosses and Edges | 355 | 368 | 13 |
| P09.C04 | Windows, Boxes and Cubes | 368 | 379 | 11 |
| P09.C05 | Gaussians, Chirps and Disks | 379 | 390 | 11 |
| P09.C06 | Impulses in Frequency and Small Sizes | 390 | 399 | 9 |
| **P10** | **EXACT FREQUENCY RESPONSES OF STANDARD 2D AND 3D KERNELS** | 399 | 447 | 48 |
| P10.C01 | Core Rules | 399 | 400 | 1 |
| P10.C02 | Smoothing Kernels | 400 | 413 | 13 |
| P10.C03 | Derivative and Edge Kernels | 413 | 436 | 23 |
| P10.C04 | Sharpening, Unsharp and Deblurring Kernels | 436 | 447 | 11 |
| **P11** | **2D AND 3D WINDOWS: SEPARABLE AND RADIAL** | 447 | 472 | 25 |
| P11.C01 | Separable Windows | 447 | 460 | 13 |
| P11.C02 | Radial (Non-Separable) Windows | 460 | 468 | 8 |
| P11.C03 | 3D Windows | 468 | 472 | 4 |
| **P12** | **POLAR AND LOG-POLAR FOURIER REPRESENTATIONS, FOURIER-MELLIN** | 472 | 499 | 27 |
| P12.C01 | Rotation and Scaling in the Continuous and Discrete Setting | 472 | 488 | 16 |
| P12.C02 | Polar and Pseudo-Polar FFT | 488 | 499 | 11 |
| **P13** | **PHASE CORRELATION: EXACT STATEMENTS AND ESTIMATORS** | 499 | 531 | 32 |
| P13.C01 | Definition and Exact Peak Statements | 499 | 514 | 15 |
| P13.C02 | Subpixel Estimators | 514 | 531 | 17 |
| **P14** | **FREQUENCY-DOMAIN FILTERING: EXACT FORMULAS** | 531 | 605 | 74 |
| P14.C01 | Implementation Rules | 531 | 541 | 10 |
| P14.C02 | Low-Pass Filters (D = distance from DC, D0 = cutoff, D0 > 0) | 541 | 553 | 12 |
| P14.C03 | High-Pass, Band and Notch Filters | 553 | 571 | 18 |
| P14.C04 | Homomorphic and Nonlinear-in-Log Filtering | 571 | 577 | 6 |
| P14.C05 | Wiener, Inverse and Constrained Filters (Exact Formulas) | 577 | 593 | 16 |
| P14.C06 | Frequency-Domain Properties of Filters | 593 | 605 | 12 |
| **P15** | **DECONVOLUTION AND REGULARISATION** | 605 | 629 | 24 |
| P15.C01 | Direct Fourier Deconvolution | 605 | 622 | 17 |
| P15.C02 | Boundary Conditions for Deconvolution | 622 | 629 | 7 |
| **P16** | **REGISTRATION AND BLOCK MATCHING VIA FFT** | 629 | 646 | 17 |
| P16.C01 | Correlation-Based Matching | 629 | 646 | 17 |
| **P17** | **2D SAMPLING, ALIASING AND LATTICES** | 646 | 682 | 36 |
| P17.C01 | Rectangular Sampling and Aliasing | 646 | 656 | 10 |
| P17.C02 | Lattices, Reciprocal Lattices and Optimal Sampling | 656 | 670 | 14 |
| P17.C03 | DFT on Sublattices and Periodicity Lattices | 670 | 682 | 12 |
| **P18** | **DISCRETE RADON TRANSFORM AND FOURIER-SLICE THEOREM** | 682 | 693 | 11 |
| P18.C01 | Core Rules | 682 | 693 | 11 |
| **P19** | **MULTIDIMENSIONAL REAL TRANSFORMS (POINTERS TO SIBLING T06)** | 693 | 699 | 6 |
| P19.C01 | Core Rules | 693 | 699 | 6 |
| **P20** | **3D AND ND SPECIFICS: VOLUMES, STRIDES, DECOMPOSITIONS** | 699 | 746 | 47 |
| P20.C01 | Layout, Strides and Transposition Cost | 699 | 712 | 13 |
| P20.C02 | Slab and Pencil Decompositions (Distributed Memory) | 712 | 728 | 16 |
| P20.C03 | Half-Spectrum, Hermitian and Real Volumes in nD | 728 | 735 | 7 |
| P20.C04 | Volume Data Specifics | 735 | 746 | 11 |
| **P21** | **ND DFT OVER FINITE ABELIAN GROUPS (DEFINITION LEVEL)** | 746 | 769 | 23 |
| P21.C01 | Fourier Transform on a Finite Abelian Group | 746 | 764 | 18 |
| P21.C02 | DFT over Rings and Fields in nD | 764 | 769 | 5 |
| **P22** | **MEMORY FORMULAS FOR ND TRANSFORMS** | 769 | 783 | 14 |
| P22.C01 | Core Rules | 769 | 783 | 14 |
| **P23** | **NUMERICAL ERROR OF ND TRANSFORMS** | 783 | 798 | 15 |
| P23.C01 | Error Models and Bounds | 783 | 798 | 15 |
| **P24** | **PADDING, BOUNDARY ARTIFACTS AND THE PERIODIC-PLUS-SMOOTH DECOMPOSITION** | 798 | 817 | 19 |
| P24.C01 | Boundary Artifacts | 798 | 807 | 9 |
| P24.C02 | Periodic-Plus-Smooth Decomposition (Moisan 2011) | 807 | 817 | 10 |
| **P25** | **FALLBACK AND APPROXIMATION METHODS: MULTIDIMENSIONAL DFT/FFT** | 817 | 950 | 133 |
| P25.C01 | Diagnosis and Method Selection | 817 | 828 | 11 |
| P25.C02 | Exact-Method Extensions (Pruned, Partial and Zoom Transforms) | 828 | 845 | 17 |
| P25.C03 | Nonuniform FFT (NUFFT) in 2D and 3D | 845 | 870 | 25 |
| P25.C04 | Sparse nD FFT, Rank-1 Lattices and Hyperbolic Crosses | 870 | 884 | 14 |
| P25.C05 | Low-Rank and Tensor-Train Transforms | 884 | 893 | 9 |
| P25.C06 | Randomised and Sketching Methods for Large Images | 893 | 902 | 9 |
| P25.C07 | FFT-Accelerated Solvers | 902 | 921 | 19 |
| P25.C08 | Huge Kernels and Approximate Convolution | 921 | 934 | 13 |
| P25.C09 | Non-Periodic Data and Boundary Treatments | 934 | 940 | 6 |
| P25.C10 | Certification, Error Control and Checks | 940 | 950 | 10 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `fftnd-transforms.md`, 1304 lines, SHA-256 `cc8aa8bd9562b39cddc09b3de05a89fc8965a1808de55d7d98365a8d871c80f2` |
| Table rows parsed | 299 |
| Rule lines parsed | 651 |
| **Leaves emitted below** | **950** |
| Source pipe-lines accounted for | 382 = 299 rows + 651 rule rows + 19 header rows + 19 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 950 of 950 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — DEFINITIONS OF THE 2D, 3D AND ND DFT  (leaves 0..67)


#### P01.C01 Two-Dimensional DFT and Inverse  (leaves 0..20, 21 leaves)

> Scope: Exhaustive catalog of the multidimensional discrete Fourier transform on finite arrays: the 2D DFT/FFT2 and inverse IFFT2, the 3D FFT3/IFFT3 and the n-dimensional DFT/FFTn/IFFTn with every normalisation, sign, index and library convention; separability and tensor-product (Kronecker, vec) structure; row-column, vector-radix, polynomial-transform (Nussbaumer), Good-Thomas and Cooley-Tukey index-mapping algorithms with verified operation counts; the full 2D/3D/nD property table (shift, modulation, scaling, reflection, transposition, rotation by 90/180/270 degrees versus rotation of continuous images, Parseval, circular convolution and correlation theorems, differences, Hermitian symmetry, half-plane and real-input storage, packing, fftshift for even and odd sizes); DFT pairs for standard 2D and 3D signals and kernels (box, Gaussian, Laplacian, Sobel, Prewitt, unsharp, motion and defocus blur) with exact discrete frequency responses; 2D windows; polar and log-polar representations and the Fourier-Mellin method; phase correlation with exact peak statements and subpixel estimators; frequency-domain filtering, deconvolution and regularisation; registration and block matching; 2D sampling, lattices (rectangular, quincunx, hexagonal) and lattice DFTs; finite Radon and Fourier-slice theorem; 3D and nD data layout, strides, slab and pencil decompositions, memory formulas; nD DFT over finite abelian groups; numerical error; padding, boundary artifacts and the periodic-plus-smooth decomposition; and a closing part of advanced fallback and approximation methods (NUFFT, sparse and pruned FFT, low-rank and tensor-train transforms, sketching, FFT-accelerated solvers, huge-kernel convolution). 1D facts are in the DFT catalog (T01), 1D algorithms in the FFT-algorithms catalog (T02), real trigonometric transforms in T06, Radon in T12, convolution algorithms in T14.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `62e69e70` | `Rule` | `2D DFT (engineering sign, unnormalised): X[k,l]` | `sum_(m=0..M-1) sum_(n=0..N-1) x[m,n]*e**(-2*pi*i*(m*k/M + n*l/N)), k = 0..M-1, l = 0..N-1 (x an MxN complex array, M and N >= 1)` |
| 1 | `737ae35d` | `Rule` | `2D inverse DFT (1/(MN) scaled): x[m,n]` | `(1/(M*N))*sum_(k=0..M-1) sum_(l=0..N-1) X[k,l]*e**(2*pi*i*(m*k/M + n*l/N)), m = 0..M-1, n = 0..N-1` |
| 2 | `7959e61c` | `Rule` | `Unitary 2D DFT: X_u[k,l]` | `(1/sqrt(M*N))*sum_(m,n) x[m,n]*e**(-2*pi*i*(m*k/M + n*l/N)) with inverse x[m,n] = (1/sqrt(M*N))*sum_(k,l) X_u[k,l]*e**(2*pi*i*(m*k/M + n*l/N))` |
| 3 | `f82c8392` | `Rule` | `Scale-pair freedom` | `any forward scale a and inverse scale b with a*b = 1/(M*N) give a valid 2D pair (a = 1 engineering, a = 1/sqrt(M*N) unitary, a = 1/(M*N) statistics style)` |
| 4 | `4396f8fa` | `Rule` | `2D DFT with twiddles: X[k,l]` | `sum_(m,n) x[m,n]*W_M**(m*k)*W_N**(n*l) with W_M = e**(-2*pi*i/M) and W_N = e**(-2*pi*i/N)` |
| 5 | `c249d89c` | `Rule` | `Positive-exponent 2D forward transform: X_+[k,l]` | `sum_(m,n) x[m,n]*e**(+2*pi*i*(m*k/M + n*l/N)) = X[-k mod M, -l mod N] = M*N*IDFT2(x)[k,l]` |
| 6 | `4ca57998` | `Rule` | `Axis naming` | `the first index m (row index, vertical, axis 0) pairs with M and k; the second index n (column index, horizontal, axis 1) pairs with N and l; the array is stored row-major in C and NumPy, column-major in Fortran and MATLAB` |
| 7 | `f5f029b1` | `Rule` | `Frequency of bin (k,l): (omega_1, omega_2)` | `(2*pi*k/M, 2*pi*l/N) rad/sample, bins k and k - M (and l and l - N) coincide; in cycles per pixel (k/M, l/N)` |
| 8 | `d6c8927a` | `Rule` | `Physical frequency of bin (k,l): (f_1, f_2)` | `(k/(M*dy), l/(N*dx)) for sample spacings dy along axis 0 and dx along axis 1; bin spacing 1/(M*dy) and 1/(N*dx)` |
| 9 | `61e7293f` | `Rule` | `Index domain` | `x and X are functions on the finite group Z_M x Z_N, extended periodically x[m+M,n] = x[m,n+N] = x[m,n], X likewise` |
| 10 | `84320cef` | `Rule` | `Total size and 2D DFT as a linear map` | `the DFT is the linear operator F_(MxN) on C**(M*N) with matrix F_M kron F_N for row-major vectorisation, unitary after the factor 1/sqrt(M*N)` |
| 11 | `df113b8d` | `Rule` | `2D DFT of a 1xN array: X[0,l]` | `1D DFT of length N of that row; a Mx1 array reduces to the 1D DFT of the column; an 1x1 array is its own transform` |
| 12 | `f82bc79e` | `Rule` | `2D DFT of a 2x2 array [[a,b],[c,d]]` | `[[a+b+c+d, a-b+c-d],[a+b-c-d, a-b-c+d]] (the 2x2 Hadamard transform, F_2 kron F_2 = H_4 with Sylvester ordering)` |
| 13 | `c39b575b` | `Rule` | `DC bin: X[0,0]` | `sum_(m,n) x[m,n] = M*N*mean(x)` |
| 14 | `cc6afd97` | `Rule` | `Corner relation: sum_(k,l) X[k,l]` | `M*N*x[0,0], and more generally sum_(k,l) X[k,l]*W_M**(-m0*k)*W_N**(-n0*l) = M*N*x[m0,n0]` |
| 15 | `78a42d43` | `Rule` | `Centred 2D DFT: X_c[k,l]` | `sum_(m=-M/2..M/2-1) sum_(n=-N/2..N/2-1) x[m,n]*e**(-2*pi*i*(m*k/M + n*l/N)) with k in -M/2..M/2-1, l in -N/2..N/2-1 (M and N even), the index set of fftshift` |
| 16 | `f9d86ae4` | `Rule` | `Half-sample (pixel-centre) 2D DFT: Y[k,l]` | `sum_(m,n) x[m,n]*e**(-2*pi*i*((m+1/2)*k/M + (n+1/2)*l/N)) = e**(-i*pi*(k/M + l/N))*X[k,l]` |
| 17 | `5f9d9039` | `Rule` | `Origin-at-centre indexing for odd sizes` | `for M = 2P+1 and N = 2Q+1 the symmetric index range m in -P..P, n in -Q..Q has DC at the exact centre and fftshift/ifftshift put it at index (P,Q)` |
| 18 | `7f8253c0` | `Rule` | `Transform of an image of different aspect` | `the DFT does not require M = N; square arrays are needed only for the transposition, rotation and F**4 properties below` |
| 19 | `a498c4a9` | `Rule` | `Finite-group view` | `the 2D DFT is the Fourier transform of the abelian group Z_M x Z_N with characters chi_(k,l)(m,n) = e**(2*pi*i*(m*k/M + n*l/N))` |
| 20 | `437d6c9d` | `Rule` | `Operator identity: F_(MxN)**2 = M*N*R with R the reflection x[m,n]` | `x[-m mod M, -n mod N]; F_(MxN)**4 = (M*N)**2 * I` |


#### P01.C02 Three-Dimensional DFT and Inverse  (leaves 21..29, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 21 | `aa21fbd2` | `Rule` | `3D DFT (engineering sign): X[k,l,j]` | `sum_(a=0..A-1) sum_(b=0..B-1) sum_(c=0..C-1) x[a,b,c]*e**(-2*pi*i*(a*k/A + b*l/B + c*j/C)) for an AxBxC array` |
| 22 | `0df5702c` | `Rule` | `3D inverse DFT: x[a,b,c]` | `(1/(A*B*C))*sum_(k,l,j) X[k,l,j]*e**(2*pi*i*(a*k/A + b*l/B + c*j/C))` |
| 23 | `0aac7f22` | `Rule` | `Unitary 3D DFT` | `scale (A*B*C)**(-1/2) in both directions` |
| 24 | `7be665d1` | `Rule` | `3D DFT as Kronecker product` | `for row-major vectorisation (last axis fastest) vec(X) = (F_A kron F_B kron F_C) vec(x)` |
| 25 | `d79e5c94` | `Rule` | `3D DC bin: X[0,0,0]` | `sum of all voxels = A*B*C*mean(x)` |
| 26 | `c9b2d3aa` | `Rule` | `Axis order in volumes` | `arrays are commonly (z,y,x) for NumPy/C order or (x,y,z) for Fortran/MATLAB order; the DFT is invariant to the naming but the index-to-frequency pairing must follow the storage axes` |
| 27 | `f482ff11` | `Rule` | `Frequency of voxel bin (k,l,j)` | `(2*pi*k/A, 2*pi*l/B, 2*pi*j/C) rad/sample; Nyquist planes exist for each even axis length` |
| 28 | `729e5068` | `Rule` | `3D Hermitian symmetry for real volumes: X[k,l,j]` | `conj(X[-k mod A, -l mod B, -j mod C]); independent real degrees of freedom A*B*C` |
| 29 | `3f4b0d4e` | `Rule` | `3D fftshift` | `roll each axis by floor(size/2); ifftshift rolls by -floor(size/2); applies independently per axis` |


#### P01.C03 N-Dimensional DFT and Inverse  (leaves 30..41, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 30 | `9cd32e1a` | `Rule` | `nD DFT: X[k_1..k_d]` | `sum_(n_1=0..N_1-1) ... sum_(n_d=0..N_d-1) x[n_1..n_d]*exp(-2*pi*i*sum_(r=1..d) n_r*k_r/N_r), shape (N_1,...,N_d), total size N = N_1*...*N_d` |
| 31 | `5b84cf11` | `Rule` | `nD inverse DFT: x[n]` | `(1/N)*sum_k X[k]*exp(2*pi*i*sum_(r=1..d) n_r*k_r/N_r) with N = prod_(r) N_r` |
| 32 | `49bc3973` | `Rule` | `Compact vector notation` | `X[k] = sum_n x[n]*e**(-2*pi*i*<n/N, k>) with the pairing <n/N,k> = sum_r n_r*k_r/N_r (division componentwise)` |
| 33 | `7d61991d` | `Rule` | `nD unitary DFT` | `scale N**(-1/2) both ways; nD DFT is unitary exactly when this scale is used and then \|\|X\|\|_2 = \|\|x\|\|_2` |
| 34 | `b5bb77be` | `Rule` | `nD DFT as Kronecker product` | `vec(X) = (F_(N_1) kron F_(N_2) kron ... kron F_(N_d)) vec(x) for row-major order (last index fastest)` |
| 35 | `af29dae3` | `Rule` | `nD DFT over any subset of axes` | `transforming only a subset S of the axes (a partial nD DFT, as numpy.fft.fftn with axes=S) equals the Kronecker product with identity factors on the other axes` |
| 36 | `3b676a06` | `Rule` | `Total DC and corner identities` | `X[0..0] = sum_n x[n] and sum_k X[k] = N*x[0..0] for every d` |
| 37 | `c1350be2` | `Rule` | `Dimension 1 and degenerate axes` | `an axis of length 1 contributes the identity (its F_1 = [1]), so a shape (N_1,1,N_3) array has the same DFT as the (N_1,N_3) array` |
| 38 | `2f6489cb` | `Rule` | `Numbers of bins and frequencies` | `the DFT of a d-dimensional array of shape (N_1..N_d) has N_1*...*N_d complex bins; bin k_r on axis r corresponds to cycles per sample k_r/N_r` |
| 39 | `a35a8690` | `Rule` | `Fully real array` | `Hermitian symmetry X[k] = conj(X[-k mod N]) (componentwise negation modulo the axis lengths) in every dimension d` |
| 40 | `2a7e0373` | `Rule` | `nD fftshift` | `np.fft.fftshift(x, axes=None) shifts every axis by floor(N_r/2); with axes=S only the listed axes` |
| 41 | `c6cb0062` | `Rule` | `Transform over a tensor-product index structure` | `any array with a product index set (voxels, space-time, parameter grids) admits the nD DFT, with each axis transformed independently` |


#### P01.C04 Inverse Transforms IFFT2, IFFT3 and IFFTn  (leaves 42..50, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 42 | `33e36091` | `Rule` | `IFFT2 via forward FFT2` | `IDFT2(X) = conj(DFT2(conj(X)))/(M*N)` |
| 43 | `76979223` | `Rule` | `IFFT2 via reflection` | `IDFT2(X)[m,n] = DFT2(X)[-m mod M, -n mod N]/(M*N), the forward algorithm on index-reversed output` |
| 44 | `882610b4` | `Rule` | `IFFT2 via swap of real and imaginary parts` | `IDFT2(X) = swap(DFT2(swap(X)))/(M*N) where swap(z) = i*conj(z) (exchanges real and imaginary parts)` |
| 45 | `be19c881` | `Rule` | `IFFT3 and IFFTn rule` | `via the same three identities with N = A*B*C or N = prod_r N_r in the scale` |
| 46 | `26d3491f` | `Rule` | `Inverse of the Kronecker form` | `(F_M kron F_N)**(-1) = (1/(M*N))*(conj(F_M) kron conj(F_N)) = (F_M**(-1)) kron (F_N**(-1))` |
| 47 | `384e723b` | `Rule` | `Inversion theorem (nD)` | `IDFT_nD(DFT_nD(x)) = x for every shape; proof by the orthogonality sum_(k=0..N_r-1) e**(2*pi*i*k*(n-n')/N_r) = N_r*delta[n-n' mod N_r] applied on each axis` |
| 48 | `9db50f89` | `Rule` | `Round trip scaling` | `an unnormalised forward followed by an unnormalised backward transform multiplies the data by N = prod_r N_r (FFTW, cuFFT, MKL defaults)` |
| 49 | `95d52cee` | `Rule` | `Rounding of the round trip` | `ifft2(fft2(x)) returns x up to a few times eps*sqrt(log2(MN)) relative rms error in IEEE arithmetic; the result of a real input has a spurious imaginary part of the same size` |
| 50 | `7e56a294` | `Rule` | `Inverse of a half-spectrum` | `irfft2 and irfftn rebuild the full Hermitian spectrum from the stored half-plane and return a real array; the output shape of the last axis must be passed when it is odd` |


#### P01.C05 Library and Software Conventions  (leaves 51..67, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 51 | `ae6666b6` | `Rule` | `NumPy 2D` | `numpy.fft.fft2(a, s=None, axes=(-2,-1), norm=None) is the 2D DFT over the last two axes, ifft2 carries 1/(M*N) by default, s zero-pads or crops each transformed axis` |
| 52 | `9dbdef6a` | `Rule` | `NumPy nD` | `numpy.fft.fftn(a, s=None, axes=None, norm=None) transforms all axes (or the last len(s) axes if s is given and axes is None); ifftn carries 1/N` |
| 53 | `dbc28476` | `Rule` | `NumPy real nD` | `rfft2 and rfftn apply a real-input FFT on the last transformed axis and complex FFTs on the others, returning shape (..., N_last//2 + 1); irfftn(a, s) needs s to fix an odd last length (default 2*(m-1))` |
| 54 | `3193bc10` | `Rule` | `SciPy Hermitian nD` | `scipy.fft.hfft2, hfftn, ihfft2 and ihfftn are the multidimensional analogues of hfft and ihfft (NumPy provides only the 1D hfft and ihfft)` |
| 55 | `68d4963c` | `Rule` | `NumPy normalisation` | `norm = "backward" (default), "ortho" (1/sqrt(N) both ways, unitary) or "forward" (1/N on the forward transform), N the product of the transformed lengths` |
| 56 | `92b7de79` | `Rule` | `SciPy` | `scipy.fft.fft2, fftn, ifft2, ifftn, rfft2, rfftn, irfft2, irfftn mirror NumPy with extra arguments workers (parallel threads), overwrite_x and plan cache; next_fast_len(n, real=False) returns the next length with only the prime factors fast in the backend (2, 3, 5, 7, 11 for complex, 2, 3, 5 for real)` |
| 57 | `7da7cb9a` | `Rule` | `MATLAB 2D` | `fft2(X) equals fft(fft(X).').' (columns then rows) and ifft2 includes 1/(M*N); fft2(X,m,n) zero-pads or crops; fftn(X) and ifftn(X) act on all dimensions; ifft2(...,'symmetric') forces a real result` |
| 58 | `83b39541` | `Rule` | `MATLAB shifts` | `fftshift(X) shifts every dimension by floor(size/2), ifftshift by -floor(size/2) (the same convention as NumPy), fftshift(X,dim) one dimension` |
| 59 | `1e37836a` | `Rule` | `Julia` | `AbstractFFTs fft(A) transforms all dimensions, fft(A, dims) a subset, ifft includes 1/length, bfft is the unnormalised backward transform and rfft returns size (N_1//2+1, N_2, ...) halving the first dimension (column-major order)` |
| 60 | `95c15a4c` | `Rule` | `FFTW 2D and 3D` | `fftw_plan_dft_2d(n0, n1, in, out, sign, flags) and fftw_plan_dft_3d(n0, n1, n2, ...) assume row-major layout with the last dimension contiguous; fftw_plan_dft(rank, n, ...) is the nD form; sign FFTW_FORWARD = -1, FFTW_BACKWARD = +1; unnormalised` |
| 61 | `652f1b4a` | `Rule` | `FFTW real nD` | `r2c plans return n0*...*(n_(d-1)/2 + 1) complex values with the halving on the last dimension; in-place r2c requires the real array padded to 2*(n_(d-1)/2 + 1) reals in the last dimension; multidimensional c2r destroys its input unless flags forbid it (FFTW_PRESERVE_INPUT is not supported for rank above 1)` |
| 62 | `d7c6d9fd` | `Rule` | `FFTW planning` | `plans are created with FFTW_ESTIMATE, FFTW_MEASURE, FFTW_PATIENT or FFTW_EXHAUSTIVE; MEASURE and above overwrite the arrays during planning so data are loaded after planning; fftw_plan_many_dft batches many equal transforms with strides` |
| 63 | `85943e9b` | `Rule` | `cuFFT` | `cufftPlan2d(plan, nx, ny, type) and cufftPlan3d(plan, nx, ny, nz, type) with row-major data (last dimension fastest), CUFFT_R2C returns nx*(ny/2+1) values in 2D, unnormalised, CUFFT_FORWARD = -1 and CUFFT_INVERSE = +1` |
| 64 | `7bbfd88a` | `Rule` | `Column-major packages and shape reversal` | `a C library given a row-major MxN array and a Fortran library given the same bytes as an NxM column-major array compute the same transform when the shape is reversed (n0 = M, n1 = N versus dims (N, M))` |
| 65 | `8b933494` | `Rule` | `Intel MKL DFTI` | `DftiCreateDescriptor with dimension d and lengths array; forward and backward scales set separately (default 1.0); DFTI_COMPLEX_REAL and CCE/PACK/PERM storage packings for real transforms` |
| 66 | `d8dc0547` | `Rule` | `Mathematica` | `Fourier[array] for a 2D or 3D array applies the unitary transform with positive exponent in all dimensions, the conjugate-reflected form of the engineering DFT; InverseFourier uses the negative exponent` |
| 67 | `6f676942` | `Rule` | `R convention` | `fft(z) of a matrix or array is the unnormalised multivariate transform over all dimensions (mvfft transforms each column separately) and fft(z, inverse = TRUE) is the unnormalised positive-exponent transform` |


### Part P02 — SEPARABILITY, TENSOR PRODUCTS AND VEC IDENTITIES  (leaves 68..113)


#### P02.C01 Separability of the Kernel  (leaves 68..82, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 68 | `27103974` | `Rule` | `Kernel factorisation` | `e**(-2*pi*i*(m*k/M + n*l/N)) = e**(-2*pi*i*m*k/M) * e**(-2*pi*i*n*l/N), so the 2D DFT kernel is a product of 1D kernels` |
| 69 | `26aa0142` | `Rule` | `Two-pass form: X[k,l]` | `sum_(m=0..M-1) W_M**(m*k) * ( sum_(n=0..N-1) x[m,n]*W_N**(n*l) ), the inner sums are the 1D DFTs of the rows, the outer sums the 1D DFTs of the columns of the intermediate array` |
| 70 | `86f8fec1` | `Rule` | `Order independence` | `transforming columns first then rows gives exactly the same X (the two families of 1D transforms act on different axes and commute); verified on 4x4, 4x6, 5x5` |
| 71 | `5afc4baa` | `Rule` | `nD pass order` | `the d one-dimensional transform passes may be applied in any of the d! orders with identical results (verified for all 6 orders on 3x4x5)` |
| 72 | `cc5d2304` | `Rule` | `Separable signal: x[m,n] = a[m]*b[n]` | `X[k,l] = A[k]*B[l] with A = DFT_M(a), B = DFT_N(b) (a rank-one array has a rank-one 2D spectrum)` |
| 73 | `43e519a0` | `Rule` | `Separable nD signal: x[n_1..n_d] = a_1[n_1]*...*a_d[n_d]` | `X[k] = A_1[k_1]*...*A_d[k_d]` |
| 74 | `063bc2d4` | `Rule` | `Sum of separable terms: x = sum_(r=1..R) a_r (outer) b_r` | `X = sum_(r=1..R) A_r (outer) B_r, so an array of rank R has a 2D spectrum of the same rank R` |
| 75 | `be81a589` | `Rule` | `Rank preservation` | `rank(X) = rank(x) as matrices because X = F_M x F_N with F_M and F_N invertible` |
| 76 | `59ee41c2` | `Rule` | `Singular values are scaled` | `the singular values of X = F_M x F_N are sqrt(M*N) times the singular values of x because F_M/sqrt(M) and F_N/sqrt(N) are unitary` |
| 77 | `ed528180` | `Rule` | `Frobenius norm` | `\|\|X\|\|_F = sqrt(M*N)*\|\|x\|\|_F (Parseval for the 2D DFT)` |
| 78 | `9dab7fe4` | `Rule` | `Partial transform along one axis` | `applying the DFT to every row only gives Y[m,l] = sum_n x[m,n]*W_N**(n*l), a mixed spatial-frequency representation` |
| 79 | `2267cecb` | `Rule` | `Mixed representation inverse` | `x[m,n] = (1/N)*sum_l Y[m,l]*W_N**(-n*l) inverts the row-only transform` |
| 80 | `517e8263` | `Rule` | `Axis-wise convolution` | `filtering a 2D array with a separable kernel h[m,n] = p[m]*q[n] equals 1D filtering of all columns with p followed by 1D filtering of all rows with q` |
| 81 | `566cca6b` | `Rule` | `Non-separable kernel test` | `a 2D kernel is separable exactly when its coefficient matrix has rank 1 (the 3x3 box has rank 1, the 4-neighbour Laplacian has rank 2)` |
| 82 | `f952c7a5` | `Rule` | `Number of 1D transforms in the row-column method` | `M transforms of length N (rows) plus N transforms of length M (columns), M+N one-dimensional transforms in total` |


#### P02.C02 Kronecker Product Form  (leaves 83..104, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 83 | `a4dfd12a` | `Rule` | `Matrix form` | `X = F_M * x * F_N (F_M the MxM DFT matrix with entries W_M**(k*m), F_N likewise; both symmetric so F_N**T = F_N)` |
| 84 | `84895330` | `Rule` | `Inverse matrix form` | `x = (1/(M*N)) * conj(F_M) * X * conj(F_N)` |
| 85 | `b2e441c9` | `Rule` | `Row-major vectorisation` | `vec_r(X) = (F_M kron F_N) vec_r(x), where vec_r stacks the rows of the array one after another (verified for several shapes)` |
| 86 | `09a0a83d` | `Rule` | `Column-major vectorisation` | `vec_c(X) = (F_N kron F_M) vec_c(x), the order of the Kronecker factors is reversed because the first index runs fastest` |
| 87 | `270f2211` | `Rule` | `General vec identity` | `vec_c(A*X*B) = (B**T kron A) vec_c(X) for conformable matrices; the 2D DFT is the case A = F_M, B = F_N` |
| 88 | `ffa32a2b` | `Rule` | `Mixed-product property` | `(A kron B)(C kron D) = (A*C) kron (B*D); this gives the factorisation F_M kron F_N = (F_M kron I_N)(I_M kron F_N)` |
| 89 | `ff7b4ac7` | `Rule` | `Axis-pass operators` | `(I_M kron F_N) applies the DFT to each row of a row-major array, (F_M kron I_N) applies it to each column; the two commute` |
| 90 | `e4ae75e9` | `Rule` | `Stride-permutation relation` | `A kron B = P_(M,N) (B kron A) P_(N,M)**T for A of size MxM and B of size NxN with P the stride permutation matrix, relating the two vectorisation orders` |
| 91 | `c98e02cc` | `Rule` | `Inverse of a Kronecker product` | `(A kron B)**(-1) = A**(-1) kron B**(-1)` |
| 92 | `99fb44e2` | `Rule` | `Unitary property` | `(F_M kron F_N)/sqrt(M*N) is unitary because the Kronecker product of unitary matrices is unitary` |
| 93 | `1b2f8433` | `Rule` | `Symmetry` | `F_M kron F_N is a symmetric (not Hermitian) matrix since each factor is symmetric` |
| 94 | `bae0d339` | `Rule` | `Transpose and conjugate` | `(F_M kron F_N)**T = F_M kron F_N and conj(F_M kron F_N) = conj(F_M) kron conj(F_N)` |
| 95 | `63034060` | `Rule` | `Determinant` | `det(F_M kron F_N) = det(F_M)**N * det(F_N)**M` |
| 96 | `26f8e74e` | `Rule` | `Trace` | `tr(F_M kron F_N) = tr(F_M)*tr(F_N) with tr(F_N) = sum_(k=0..N-1) e**(-2*pi*i*k**2/N), a quadratic Gauss sum` |
| 97 | `be4f1650` | `Rule` | `Square of the 2D operator: (F_M kron F_N)**2 = (M*N) times the permutation matrix of the reflection (m,n)` | `(-m, -n) (mod M, N)` |
| 98 | `ff4b6bb2` | `Rule` | `Fourth power` | `(F_M kron F_N)**4 = (M*N)**2 * I` |
| 99 | `79dc2fb6` | `Rule` | `Spectrum of the unitary 2D DFT` | `eigenvalues lie in {1, -1, i, -i}; the multiplicity of lambda is (1/4)*(M*N + conj(lambda)*t + conj(lambda)**2*s + conj(lambda)**3*conj(t)) with t = tr(F_M)*tr(F_N)/sqrt(M*N) and s = gcd(M,2)*gcd(N,2) (checked for 4x4, 4x6, 5x5, 3x4, 6x6, 5x7)` |
| 100 | `1185aa7a` | `Rule` | `Multiplicities of the 4x4 unitary 2D DFT` | `eigenvalue 1 five times, -1 five times, -i four times, i twice` |
| 101 | `e95039cb` | `Rule` | `Multiplicities for 5x5` | `eigenvalue 1 seven times, -1 six times, -i six times, i six times` |
| 102 | `c8c9e30d` | `Rule` | `Eigenvalues as products` | `the eigenvalues of F_M kron F_N are the pairwise products of eigenvalues of the factors with eigenvectors the Kronecker products of 1D eigenvectors (tensor products of discrete Hermite-Gauss vectors are eigenvectors of the 2D DFT)` |
| 103 | `be4f0212` | `Rule` | `Number of self-conjugate bins` | `exactly s = gcd(M,2)*gcd(N,2) bins satisfy 2k = 0 mod M and 2l = 0 mod N (1, 2 or 4 bins, namely DC and the Nyquist bins of even axes)` |
| 104 | `06b3b819` | `Rule` | `BCCB diagonalisation` | `every block-circulant matrix with circulant blocks (BCCB) equals F2**(-1) diag(lambda) F2 with lambda = DFT2 of its defining array` |


#### P02.C03 BCCB and Block-Toeplitz Structure  (leaves 105..113, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 105 | `dd45f536` | `Rule` | `BCCB matrix` | `a matrix of M circulant blocks of size N arranged circulantly, defined by the MxN array c; A*x equals the 2D circular convolution c ** x` |
| 106 | `378321d7` | `Rule` | `BCCB eigenvalues` | `the eigenvalues of the BCCB matrix with defining array c are DFT2(c)[k,l] (k = 0..M-1, l = 0..N-1), the eigenvectors are the 2D Fourier modes` |
| 107 | `bf9c0515` | `Rule` | `BCCB matrix-vector product` | `A*x costs two forward and one inverse FFT2: O(M*N*log(M*N)) instead of O((M*N)**2)` |
| 108 | `3a02acfe` | `Rule` | `BCCB solve` | `A**(-1)*b = IFFT2(FFT2(b)/FFT2(c)) when no eigenvalue DFT2(c)[k,l] vanishes` |
| 109 | `306eb0fe` | `Rule` | `BCCB determinant` | `det(A) = product_(k,l) DFT2(c)[k,l]` |
| 110 | `a22b095c` | `Rule` | `BTTB matrix` | `a block-Toeplitz matrix with Toeplitz blocks of shape (M, N), described by (2M-1)(2N-1) coefficients t[a,b], a in -(M-1)..M-1, b in -(N-1)..N-1` |
| 111 | `bac7cb62` | `Rule` | `BTTB embedding` | `a BTTB matvec is the top-left MxN block of the 2D circular convolution of size 2M x 2N of the zero-padded vector with the wrapped coefficient array (verified for M = 3, N = 4); cost 3 FFT2 of size 4MN` |
| 112 | `219a3fb7` | `Rule` | `BCCB preconditioning` | `T. Chan and Strang circulant preconditioners generalise to BCCB preconditioners for BTTB systems, inverted by FFT2` |
| 113 | `c332e085` | `Rule` | `Multilevel Toeplitz` | `a d-level Toeplitz matrix embeds into a d-level circulant of side 2N_r per level; one matvec costs three FFTs of total size 2**d*N` |


### Part P03 — ROW-COLUMN ALGORITHM AND OPERATION COUNTS  (leaves 114..136)


#### P03.C01 Row-Column Method  (leaves 114..136, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 114 | `9945210a` | `Rule` | `Algorithm` | `apply a 1D FFT of length N to each of the M rows, then a 1D FFT of length M to each of the N columns (or the other order); exact, no approximation` |
| 115 | `c0a9ff33` | `Rule` | `Complexity form` | `cost = M*C(N) + N*C(M) with C(L) the cost of one length-L FFT; for power-of-two sizes C(L) = O(L*log L) so the total is O(M*N*log(M*N))` |
| 116 | `83e9edf8` | `Rule` | `Shape independence of the radix-2 count` | `M*N*log2(M) + N*M*log2(N) = M*N*log2(M*N) for radix-2 lengths` |
| 117 | `bb347d85` | `Rule` | `Direct 2D DFT cost` | `(M*N)**2 complex multiplications and M*N*(M*N - 1) complex additions (every output sums MN terms)` |
| 118 | `09e0cc60` | `Rule` | `Separable direct DFT cost` | `M*N*(M+N) complex multiplications (the matrix products F_M*x then (.)*F_N)` |
| 119 | `ca5179f8` | `Rule` | `Radix-2 row-column counts for an NxN array` | `N**2*log2(N) complex multiplications (counting every twiddle multiplication) and 2*N**2*log2(N) complex additions (checked N = 2, 4, 8, 16 by an instrumented implementation)` |
| 120 | `4ba396f9` | `Rule` | `Nontrivial radix-2 multiplications` | `(twiddles not in {1,-1,i,-i}) N**2*log2(N) - 3*N**2 + 4*N for the NxN row-column radix-2 FFT (checked for N = 8, 16, 32: 32, 320, 2176)` |
| 121 | `73b2fe77` | `Rule` | `Radix-2 1D counts` | `one N-point radix-2 FFT uses (N/2)*log2(N) twiddle multiplications, N*log2(N) complex additions and (N/2)*log2(N) - 3*N/2 + 2 nontrivial multiplications (N >= 2 a power of two)` |
| 122 | `7499e6ab` | `Rule` | `Real arithmetic of a complex multiplication` | `4 real multiplications and 2 real additions, or 3 multiplications and 3 additions with precomputed twiddle sums` |
| 123 | `ac00c711` | `Rule` | `Conventional flop count` | `5*N_tot*log2(N_tot) real flops for a complex FFT of total size N_tot = M*N, the benchFFT convention used for MFLOPS values; real-input transforms are counted as 2.5*N_tot*log2(N_tot)` |
| 124 | `55827d13` | `Rule` | `Split-radix 1D flop count` | `4*N*log2(N) - 6*N + 8 real operations for a complex FFT with N a power of two (N >= 2); applying it per axis gives the 2D counts` |
| 125 | `d25f47f6` | `Rule` | `Radix-4 saving` | `radix-4 butterflies need about 25 percent fewer multiplications than radix-2 (three twiddles per four outputs over two radix-2 stages)` |
| 126 | `3d48eafb` | `Rule` | `Memory traffic` | `a row-column FFT2 on an array larger than cache reads and writes the array twice (once per pass) plus any transposition; the row pass has unit stride, the column pass strided` |
| 127 | `790d2923` | `Rule` | `Column pass strategies` | `transposition then unit-stride rows then transposition back; copying blocks of columns (8 to 32 at a time) into a contiguous buffer; vectorising over the contiguous row index by transforming many columns simultaneously` |
| 128 | `569d2b94` | `Rule` | `Four-step (Bailey) algorithm` | `a 1D FFT of length N = N1*N2 is N2 FFTs of length N1, a twiddle multiplication by W_N**(n2*k1), and N1 FFTs of length N2; the same pass structure serves out-of-core and 2D FFTs` |
| 129 | `f4ca174d` | `Rule` | `Six-step algorithm` | `four-step with three explicit transpositions so that every FFT pass runs on contiguous data (Bailey 1990 for hierarchical and external memory)` |
| 130 | `51c612ef` | `Rule` | `Transpose-free formulation` | `Stockham-type passes write transformed columns directly to a transposed destination, avoiding a separate transposition` |
| 131 | `649f7091` | `Rule` | `In-place transposition of a square array` | `O(N**2) element swaps; a non-square array needs cycle following or an out-of-place buffer of MN elements` |
| 132 | `29472d96` | `Rule` | `Batched axis transforms` | `a 3D FFT of shape (A,B,C) in row-major order is B*C transforms of length A (stride B*C), A*C of length B (stride C) and A*B of length C (stride 1)` |
| 133 | `86e2bf15` | `Rule` | `Real-input row-column` | `a real MxN array uses M real-to-complex FFTs of length N followed by N//2 + 1 complex FFTs of length M, about half the work of the complex transform` |
| 134 | `e607fd7f` | `Rule` | `Exactness` | `row-column FFT2 is an exact factorisation; the only errors are the rounding errors of the 1D passes` |
| 135 | `48ca2a07` | `Rule` | `Flattening caveat` | `the 2D DFT of an MxN array equals the 1D DFT of the flattened array only after a Good-Thomas rearrangement (M, N coprime) or with twiddle factors (Cooley-Tukey), never by plain flattening` |
| 136 | `df77a2db` | `Rule` | `Parallel structure` | `each pass is perfectly parallel over independent lines; the transposition between passes is the communication step (all-to-all)` |


### Part P04 — VECTOR-RADIX FFT  (leaves 137..155)


#### P04.C01 Vector-Radix 2x2 Algorithm  (leaves 137..155, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 137 | `d492c14e` | `Rule` | `Vector-radix idea` | `decimate the 2D array in both indices simultaneously: split x into the four subarrays x[2m+a,2n+b] with a,b in {0,1}, transform each (M/2)x(N/2) array recursively and combine with 4-point butterflies mixing the four quadrants` |
| 138 | `649a48eb` | `Rule` | `Decimation-in-time recursion: X[k+i*M/2, l+j*N/2]` | `sum_(a,b in {0,1}) (-1)**(a*i + b*j) * W_M**(a*k) * W_N**(b*l) * F_ab[k,l] with F_ab the DFT2 of the subarray x[2m+a,2n+b] (0 <= k < M/2, 0 <= l < N/2, i,j in {0,1}; verified against the direct 2D DFT)` |
| 139 | `5d4a9704` | `Rule` | `Butterfly` | `with T_00 = F_00, T_01 = W_N**l * F_01, T_10 = W_M**k * F_10, T_11 = W_M**k * W_N**l * F_11 the four outputs are T_00 + T_01 + T_10 + T_11, T_00 - T_01 + T_10 - T_11, T_00 + T_01 - T_10 - T_11, T_00 - T_01 - T_10 + T_11` |
| 140 | `847a25e7` | `Rule` | `Twiddles per butterfly` | `three complex multiplications (by W_N**l, W_M**k and W_M**k*W_N**l) and eight complex additions per 4-point butterfly` |
| 141 | `1267cb3e` | `Rule` | `Total counts for NxN (N a power of two)` | `(3/4)*N**2*log2(N) complex multiplications counting every twiddle and 2*N**2*log2(N) complex additions (instrumented for N = 2, 4, 8, 16, 32: 3, 24, 144, 768, 3840 multiplications)` |
| 142 | `32ddee46` | `Rule` | `Multiplication saving over row-column` | `exactly 25 percent of the twiddle multiplications (3/4 of N**2*log2(N)); the additions are unchanged` |
| 143 | `fb395140` | `Rule` | `Nontrivial multiplications of vector radix 2x2` | `(3/4)*(N**2*log2(N) - 3*N**2 + 4*N), exactly 3/4 of the row-column nontrivial count (checked N = 8, 16, 32: 24, 240, 1632 against 32, 320, 2176)` |
| 144 | `d7b7e0ec` | `Rule` | `Number of butterflies` | `(N**2/4)*log2(N) 4-point butterflies in an NxN vector-radix 2x2 FFT, N**2/4 per stage and log2(N) stages` |
| 145 | `b98c1eb9` | `Rule` | `Decimation in frequency` | `the transposed algorithm with twiddles applied after the butterflies; same counts` |
| 146 | `cd5c56c8` | `Rule` | `Vector-radix output order` | `in-place vector radix leaves both indices in bit-reversed order (a 2D bit reversal permutes rows and columns independently); Stockham-type variants avoid the permutation` |
| 147 | `78e5796a` | `Rule` | `Generalisation to d dimensions` | `radix-2 vector radix on N**d points uses (2**d-1)*(N**d/2**d)*log2(N) twiddle multiplications versus d*(N**d/2)*log2(N) for the row-column method, ratio 2*(2**d-1)/(d*2**d); d = 2: 3/4; d = 3: 7/12; d = 4: 15/32 (d = 2 and d = 3 checked for N = 4 to 32)` |
| 148 | `4c2ffa65` | `Rule` | `3D vector radix 2x2x2` | `seven twiddle multiplications and 24 complex additions per 8-point butterfly, total 7*N**3*log2(N)/8 multiplications (N = 4: 112, N = 8: 1344, N = 16: 14336 verified)` |
| 149 | `81c018fa` | `Rule` | `Additions in d-dimensional vector radix` | `d*N**d*log2(N) complex additions (each 2**d-point butterfly of d stages costs d*2**d additions)` |
| 150 | `e6c537f6` | `Rule` | `Nontrivial 3D counts` | `row-column 3D radix-2 uses 3*N**2*((N/2)*log2(N) - 3*N/2 + 2) nontrivial multiplications and 3D vector radix 7/12 of that (N = 8: 384 against 224; N = 16: 7680 against 4480)` |
| 151 | `fccdd4c6` | `Rule` | `Correctness check` | `the vector-radix algorithm equals the direct 2D DFT for N = 2, 4, 8, 16 and the direct 3D DFT for N = 4 to 1e-9` |
| 152 | `cd4ad012` | `Rule` | `Split vector radix` | `the 2D split-radix algorithm of Pei and Wu (1987) combines a 2x2 radix on the even-even quarter with an L-shaped decomposition of the remaining three quarters and lowers the multiplication count below plain vector radix` |
| 153 | `c91c2ec7` | `Rule` | `Mixed radices` | `a non-square array M x N uses different radices per axis (for instance 2x4 butterflies)` |
| 154 | `e523c7d8` | `Rule` | `Kronecker view` | `a vector-radix stage applies (F_2 kron F_2) = H_4 butterflies after a twiddle diagonal, F_(NxN) = (stages of H_4 and twiddle diagonals) times the 2D bit-reversal permutation` |
| 155 | `78cbd6ab` | `Rule` | `Counting convention` | `some references count only nontrivial multiplications (excluding +-1 and +-i) and real operations; the convention must be stated when quoting counts` |


### Part P05 — POLYNOMIAL TRANSFORMS AND NUSSBAUMER ALGORITHMS  (leaves 156..178)


#### P05.C01 Polynomial Transform Definitions  (leaves 156..166, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 156 | `053d459b` | `Rule` | `Ring of the transform` | `R_N = Z[z]/(z**N + 1) (or Q[z]/(z**N+1)); polynomials of degree < N with the reduction z**N = -1 (negacyclic wrap)` |
| 157 | `f17716e3` | `Rule` | `Cyclotomic fact` | `for N a power of two, z**N + 1 is the cyclotomic polynomial Phi_(2N)(z), irreducible over Q, so Q[z]/(z**N+1) is the field Q(zeta_(2N)) and z is a primitive 2N-th root of unity with z**2 a primitive N-th root` |
| 158 | `4c27f475` | `Rule` | `Polynomial transform` | `for polynomials a_0(z)..a_(N-1)(z) in R_N define A_k(z) = sum_(m=0..N-1) a_m(z) * z**(2*m*k) mod (z**N + 1), k = 0..N-1 (N a power of two; the DFT of length N over R_N with the root z**2)` |
| 159 | `2d308433` | `Rule` | `Inverse polynomial transform` | `a_m(z) = (1/N)*sum_(k=0..N-1) A_k(z)*z**(-2*m*k) mod (z**N+1) with z**(-1) = -z**(N-1); the factor 1/N is the only division` |
| 160 | `edc5cc7e` | `Rule` | `Multiplication freeness` | `multiplying a polynomial by z**p is a cyclic rotation of its coefficients with sign changes, so the transform uses additions and rotations only (no multiplications)` |
| 161 | `c1cdb9d8` | `Rule` | `Convolution property` | `the polynomial transform turns circular convolution over the index m (with negacyclic polynomial products) into pointwise products of polynomials mod z**N+1 (verified exactly with integer polynomials for N = 4 and N = 8)` |
| 162 | `2f19cf7f` | `Rule` | `Fast polynomial transform` | `with the radix-2 FFT structure over R_N the transform of N polynomials of degree < N costs N*log2(N) polynomial additions (N**2*log2(N) coefficient additions) and no multiplications` |
| 163 | `4fc3fb02` | `Rule` | `Orthogonality of the root` | `sum_(k=0..N-1) z**(2*j*k) = N for j = 0 mod N and 0 otherwise in R_N (holds because 1 - z**(2j) is invertible in the field Q(zeta_(2N)) for j not 0 mod N)` |
| 164 | `51bee8db` | `Rule` | `Root in the ring versus field` | `over Z (not Q) the inverse needs division by N = 2**t, which is exact for the transform of a convolution when the true result is an integer array` |
| 165 | `ccbab8f8` | `Rule` | `Polynomial transform for odd prime p` | `in Z[z]/(P(z)) with P(z) = (z**p - 1)/(z - 1) the polynomial transform of length p with root z exists as well (Nussbaumer and Quandalle 1978); z**p = 1 and z is a primitive p-th root in that ring` |
| 166 | `663ea245` | `Rule` | `Equivalence to the DFT` | `polynomial transforms are DFTs over a cyclotomic ring in which the root of unity is a power of the indeterminate; their value is that the root multiplication is free` |


#### P05.C02 Nussbaumer Algorithm for 2D Cyclic Convolution  (leaves 167..178, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 167 | `448c5c7c` | `Rule` | `Problem` | `compute the NxN circular convolution y = h ** x with N = 2**t using polynomial transforms (Nussbaumer and Quandalle 1978, Nussbaumer 1981)` |
| 168 | `0c025e01` | `Rule` | `Polynomial view of 2D convolution` | `with x_m(z) = sum_n x[m,n]*z**n, a 2D cyclic convolution is a convolution over m of polynomials taken mod z**N - 1` |
| 169 | `e9727e08` | `Rule` | `Cyclotomic splitting of the second axis` | `z**N - 1 = (z**(N/2) - 1)*(z**(N/2) + 1) by the Chinese remainder theorem, giving a cyclic problem of half width and a negacyclic problem of half width` |
| 170 | `a99859d0` | `Rule` | `Reduction step` | `the cyclic-in-m, negacyclic-in-n problem is solved by a polynomial transform in R_(N/2) or R_N, followed by pointwise polynomial products and the inverse polynomial transform; the pointwise products are shorter 1D negacyclic convolutions (computed recursively)` |
| 171 | `423ed0f8` | `Rule` | `Counting principle` | `the transform steps use only additions; multiplications occur only in the N pointwise polynomial products, giving a multiplication count smaller than that of row-column FFT convolution` |
| 172 | `2d38087c` | `Rule` | `Nussbaumer DFT` | `the 2D DFT of an NxN array with N a power of two is converted by a polynomial transform to a set of one-dimensional DFTs of length N, replacing a whole pass of 1D DFTs by additions (fewer multiplications than row-column at the cost of more additions; standard result of Nussbaumer 1981)` |
| 173 | `8b501372` | `Rule` | `Application range` | `polynomial-transform algorithms are most useful for multidimensional convolution with small to medium sizes in hardware where multiplications dominate cost` |
| 174 | `c3aeb2dd` | `Rule` | `Memory behaviour` | `the polynomial transform needs strided, additive passes over N polynomials of N coefficients each, with data-dependent rotations; its compute advantage is partly offset on cache machines` |
| 175 | `99d58a7e` | `Rule` | `Higher dimension` | `the construction iterates for 3D (a polynomial of polynomials) and gives d-dimensional cyclic convolution and DFT algorithms by repeated polynomial transforms` |
| 176 | `c0485769` | `Rule` | `Negacyclic and cyclic mixing` | `the 2D problem with cyclic rows and negacyclic columns (as in the verified construction above) is the natural intermediate form of the recursion` |
| 177 | `25edee31` | `Rule` | `Comparison to the Winograd algorithms` | `Winograd's multidimensional algorithms use the Chinese remainder theorem with a minimal multiplicative complexity at the price of many additions; polynomial transforms keep additions near N**2*log2(N)` |
| 178 | `2a888167` | `Rule` | `Multiplicative complexity` | `Auslander, Feig and Winograd (1984) give lower bounds and constructions for the multiplicative complexity of the multidimensional DFT for sizes with coprime factors` |


### Part P06 — INDEX MAPPINGS: GOOD-THOMAS AND COOLEY-TUKEY 1D TO ND  (leaves 179..209)


#### P06.C01 Good-Thomas (Prime-Factor) Mapping  (leaves 179..191, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 179 | `604a1e10` | `Rule` | `Good-Thomas setting: N = N1*N2 with gcd(N1, N2) = 1; the cyclic group Z_N is isomorphic to Z_N1 x Z_N2 by the Chinese remainder theorem (the isomorphism n` | `(n mod N1, n mod N2))` |
| 180 | `03117aa7` | `Rule` | `Input map (Ruritanian)` | `n = (N2*n1 + N1*n2) mod N for n1 in Z_N1, n2 in Z_N2` |
| 181 | `51a44a90` | `Rule` | `Output map (CRT)` | `k is the unique element of Z_N with k = k1 mod N1 and k = k2 mod N2, i.e. k = (N2*(N2**(-1) mod N1)*k1 + N1*(N1**(-1) mod N2)*k2) mod N` |
| 182 | `98067991` | `Rule` | `Good-Thomas theorem` | `with x2[n1,n2] = x[(N2*n1 + N1*n2) mod N] the 1D DFT of length N satisfies X[CRT(k1,k2)] = DFT2(x2)[k1,k2], a pure 2D DFT of size N1xN2 without twiddle factors (verified for 3x4, 4x5, 5x3, 3x8)` |
| 183 | `56fceb6d` | `Rule` | `Proof sketch` | `W_N**((N2*n1 + N1*n2)*k) = W_N1**(n1*k)*W_N2**(n2*k) since W_N**(N2) = W_N1 and W_N**(N1) = W_N2, and k mod N1 = k1, k mod N2 = k2` |
| 184 | `8be0e7d5` | `Rule` | `Operation count` | `N2 DFTs of length N1 plus N1 DFTs of length N2 and no twiddle multiplications: N2*C(N1) + N1*C(N2)` |
| 185 | `099cf63a` | `Rule` | `Multi-factor Good-Thomas` | `N = N1*...*Nr with pairwise coprime factors gives an r-dimensional DFT without twiddles` |
| 186 | `6322bc27` | `Rule` | `Kronecker form` | `F_N = Q**T*(F_N1 kron F_N2)*P for permutation matrices P (input Ruritanian map) and Q (output CRT map)` |
| 187 | `270a5ec3` | `Rule` | `Dual mapping` | `swapping the roles (CRT for input, Ruritanian for output) is the transposed algorithm and also valid` |
| 188 | `c5db1d17` | `Rule` | `In-place in-order variant` | `Burrus and Eschenbacher (1981) rearrange the PFA in place; Kolba and Parks (1977) combined Good-Thomas with Winograd small-N kernels` |
| 189 | `ad1fb211` | `Rule` | `Failure for non-coprime factors` | `for N1 = N2 = 2 the 2x2 array has no equivalent 1D length-4 DFT because Z_4 is not isomorphic to Z_2 x Z_2` |
| 190 | `deb8c05f` | `Rule` | `Primality limit` | `prime length N has no nontrivial factorisation, so Good-Thomas gives nothing; use Rader or Bluestein (see sibling T02)` |
| 191 | `c28a4c4f` | `Rule` | `Good-Thomas for 2D data of coprime shape` | `an MxN 2D DFT with gcd(M,N) = 1 can be computed as a 1D DFT of length MN of the Ruritanian-rearranged data, and vice versa` |


#### P06.C02 Agarwal-Cooley Convolution Mapping  (leaves 192..196, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 192 | `76a11280` | `Rule` | `Agarwal-Cooley theorem: for gcd(N1,N2) = 1 the 1D circular convolution of length N1*N2 equals the 2D circular convolution N1xN2 under the same Ruritanian map n` | `(n mod N1, n mod N2) (verified for 3x4, 4x5, 5x3, 3x8)` |
| 193 | `4776f39b` | `Rule` | `Statement for the maps` | `y[(N2*n1 + N1*n2) mod N] = sum_(a1,a2) x2[a1,a2]*h2[(n1-a1) mod N1, (n2-a2) mod N2] with x2 and h2 the rearranged arrays` |
| 194 | `8f380e2e` | `Rule` | `Counterexample without coprimality` | `for N1 = N2 = 2 and x = [x0,x1,x2,x3], rearranging by n = 2*n1+n2 does not turn the cyclic convolution of length 4 into the 2x2 cyclic convolution (checked on random data)` |
| 195 | `fcd7f01d` | `Rule` | `Agarwal-Cooley use` | `reduces long 1D cyclic convolutions to multidimensional ones, then nests short Winograd algorithms (Agarwal and Cooley 1977)` |
| 196 | `3172ecf9` | `Rule` | `Isomorphism of rings` | `C[Z_N] = C[x]/(x**N - 1) is isomorphic to C[Z_N1] tensor C[Z_N2] exactly when gcd(N1,N2) = 1, the algebraic reason behind both theorems` |


#### P06.C03 Cooley-Tukey Index Mapping (with Twiddles)  (leaves 197..205, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 197 | `44a7f051` | `Rule` | `Map` | `n = N2*n1 + n2 and k = k1 + N1*k2 with n1,k1 in 0..N1-1 and n2,k2 in 0..N2-1 (any factorisation N = N1*N2)` |
| 198 | `d563f4bb` | `Rule` | `Decomposition: X[k1 + N1*k2]` | `sum_(n2=0..N2-1) W_N2**(n2*k2) * W_N**(n2*k1) * ( sum_(n1=0..N1-1) x[N2*n1 + n2]*W_N1**(n1*k1) ) (verified for coprime and non-coprime factor pairs)` |
| 199 | `d46b8bd4` | `Rule` | `Steps` | `N2 DFTs of length N1 on the decimated subsequences, multiplication by the twiddle matrix W_N**(n2*k1), then N1 DFTs of length N2` |
| 200 | `2683140b` | `Rule` | `Twiddle count` | `the twiddle array has N1*N2 entries of which (N1-1)*(N2-1) are different from 1` |
| 201 | `e764e1bc` | `Rule` | `Cooley-Tukey output order` | `the result appears in the transposed order k = k1 + N1*k2 (digit-reversed in the radix-r recursion)` |
| 202 | `f6648db5` | `Rule` | `Decimation in frequency map` | `n = n1 + N1*n2 and k = N2*k1 + k2 gives the dual algorithm` |
| 203 | `7a30fb5e` | `Rule` | `Why 2D data are special` | `the Cooley-Tukey equations on an N1xN2 grid differ from the 2D DFT of the same array only by the twiddle matrix W_N**(n2*k1) between the two DFT stages` |
| 204 | `2975f7f1` | `Rule` | `Relation to the four-step algorithm` | `the four-step FFT of length N = N1*N2 is the Cooley-Tukey mapping with explicit transposes; its 2D reading is column DFTs, twiddle multiplication, row DFTs` |
| 205 | `4b7ffa0f` | `Rule` | `Rader and Bluestein for prime axis lengths` | `each axis of the 2D DFT may use a different 1D algorithm (radix, Good-Thomas, Rader, Bluestein); the 2D cost is the sum of the per-axis batched costs` |


#### P06.C04 Generalised Index Maps  (leaves 206..209, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 206 | `038cd0e2` | `Rule` | `Linear index map` | `n = A*(n1,n2)**T mod N with integer matrix A; the 1D to 2D maps above are the cases A = (N2, N1) (Ruritanian) and A = (N2, 1) (Cooley-Tukey)` |
| 207 | `9721b6b6` | `Rule` | `Map for the two-factor decomposition with common factor` | `for gcd(N1,N2) = g > 1 the Good-Thomas isomorphism Z_N = Z_N1 x Z_N2 fails (Z_4 is not Z_2 x Z_2), so twiddle factors or partial-CRT index maps are required (Burrus 1977)` |
| 208 | `4c4e6bba` | `Rule` | `Index maps for nD arrays flattened row-major` | `flat index = n_1*N_2*...*N_d + ... + n_d, frequencies likewise; the nD DFT of the flat array is not the 1D DFT of the flat array` |
| 209 | `a04baf67` | `Rule` | `Unscrambling permutations` | `output reordering costs O(N) moves; its cache cost is significant for large N and is avoided by in-order algorithms (Stockham, Johnson-Burrus)` |


### Part P07 — PROPERTY TABLE FOR THE 2D DFT (CIRCULAR INDEX CONVENTIONS)  (leaves 210..303)


#### P07.C01 Core Rules  (leaves 210..210, 1 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 210 | `68c98c96` | `Rule` | `Property table notation` | `x[m,n] and X[k,l] on Z_M x Z_N, indices modulo M and N, W_M = e**(-2*pi*i/M), W_N = e**(-2*pi*i/N), all properties verified numerically on 4x4, 4x6, 5x5 (and 3x4x5 in 3D) unless marked as standard.` |


#### P07.C02 Fundamental Properties  (leaves 211..235, 25 leaves)

| ord | key | kind | expression | statement and conditions |
|---:|:---|:---|:---|:---|
| | | | **Linearity and basic symmetry** | |
| 211 | `b110859c` | `Row` | `Linearity` | `a*x + b*y -> a*X + b*Y for all complex a, b and equal shapes` |
| 212 | `77db0c44` | `Row` | `Circular shift` | `x[m-a, n-b] -> W_M**(a*k)*W_N**(b*l)*X[k,l] (integers a, b, indices modulo M, N)` |
| 213 | `0e9aa612` | `Row` | `Frequency shift (modulation)` | `e**(2*pi*i*(p*m/M + q*n/N))*x[m,n] -> X[k-p, l-q] (indices modulo M, N)` |
| 214 | `b8dc944d` | `Row` | `Modulation by cosine` | `cos(2*pi*(p*m/M + q*n/N))*x[m,n] -> (X[k-p,l-q] + X[k+p,l+q])/2` |
| 215 | `5a782f04` | `Row` | `Modulation by (-1)**(m+n)` | `(-1)**(m+n)*x[m,n] -> X[k-M/2, l-N/2] (M and N even; this is the fftshift by modulation trick)` |
| 216 | `25264e90` | `Row` | `Modulation by (-1)**m only` | `(-1)**m*x[m,n] -> X[k-M/2, l] (M even)` |
| 217 | `a38b45c6` | `Row` | `Reflection through the origin` | `x[-m mod M, -n mod N] -> X[-k mod M, -l mod N]` |
| 218 | `b52931fc` | `Row` | `Single-axis reflection` | `x[-m mod M, n] -> X[-k mod M, l] and x[m, -n mod N] -> X[k, -l mod N]` |
| 219 | `b3a4e196` | `Row` | `Complex conjugation` | `conj(x[m,n]) -> conj(X[-k mod M, -l mod N])` |
| 220 | `b908b4ac` | `Row` | `Conjugate reflection` | `conj(x[-m mod M, -n mod N]) -> conj(X[k,l])` |
| 221 | `b3689e70` | `Row` | `Transposition (any M, N)` | `the NxM array y[n,m] = x[m,n] has the spectrum Y[l,k] = X[k,l] (the DFT commutes with transposition)` |
| 222 | `3ea60f45` | `Row` | `Duality (double transform)` | `DFT2(DFT2(x))[m,n] -> M*N*x[-m mod M, -n mod N]` |
| 223 | `ff4b6bb2` | `Row` | `Fourth power` | `DFT2 applied four times -> (M*N)**2 * x` |
| | | | **Real and imaginary parts** | |
| 224 | `b016554c` | `Row` | `Real part` | `Re(x) -> (X[k,l] + conj(X[-k,-l]))/2` |
| 225 | `096ba2bf` | `Row` | `Imaginary part` | `i*Im(x) -> (X[k,l] - conj(X[-k,-l]))/2` |
| 226 | `fde9e188` | `Row` | `Even part` | `(x[m,n] + x[-m,-n])/2 -> (X[k,l] + X[-k,-l])/2` |
| 227 | `0b2ee537` | `Row` | `Odd part` | `(x[m,n] - x[-m,-n])/2 -> (X[k,l] - X[-k,-l])/2` |
| 228 | `36e20602` | `Row` | `Real even array` | `real x with x[-m,-n] = x[m,n] -> real X with X[-k,-l] = X[k,l]` |
| 229 | `cbbf541f` | `Row` | `Real odd array` | `real x with x[-m,-n] = -x[m,n] -> purely imaginary X with X[-k,-l] = -X[k,l]` |
| 230 | `1b8671db` | `Row` | `Real part even part theorem` | `for real x the even part of x has the real spectrum Re(X) and the odd part the imaginary spectrum i*Im(X) (checked on 4x5)` |
| | | | **Sums and moments** | |
| 231 | `35ce73f0` | `Row` | `DC` | `X[0,0] -> sum_(m,n) x[m,n]` |
| 232 | `02391f2e` | `Row` | `Row sum` | `X[k,0] -> DFT_M of the column-sum sequence r[m] = sum_n x[m,n] (axis projection)` |
| 233 | `8a53e592` | `Row` | `Column sum` | `X[0,l] -> DFT_N of the sequence c[n] = sum_m x[m,n]` |
| 234 | `cfbce37c` | `Row` | `Value at the origin` | `x[0,0] -> (1/(M*N))*sum_(k,l) X[k,l]` |
| 235 | `139ff8c9` | `Row` | `Alternating sum` | `sum_(m,n) (-1)**(m+n)*x[m,n] -> X[M/2, N/2] (M, N even)` |


#### P07.C03 Index Rearrangements, Scaling and Sampling  (leaves 236..245, 10 leaves)

| ord | key | kind | expression | statement and conditions |
|---:|:---|:---|:---|:---|
| | | | **Zero insertion and decimation** | |
| 236 | `f7454c13` | `Row` | `Zero-insertion upsampling` | `y[m,n] = x[m/L1, n/L2] if L1 divides m and L2 divides n, else 0 (size L1*M x L2*N) -> Y[k,l] = X[k mod M, l mod N] (verified for 2x3)` |
| 237 | `ae5c5e0d` | `Row` | `Decimation (aliasing)` | `y[m,n] = x[L1*m, L2*n] with M = L1*M', N = L2*N' -> Y[k,l] = (1/(L1*L2))*sum_(a=0..L1-1) sum_(b=0..L2-1) X[k + a*M', l + b*N'] (verified)` |
| 238 | `1989eeef` | `Row` | `Row-only decimation` | `y[m,n] = x[2m,n] (M even) -> Y[k,l] = (X[k,l] + X[k+M/2,l])/2` |
| 239 | `3847ce16` | `Row` | `Polyphase components` | `the four subarrays x[2m+a,2n+b] have spectra F_ab[k,l] with X[k,l] = sum_(a,b) W_M**(a*k)*W_N**(b*l)*F_ab[k mod M/2, l mod N/2] (M, N even)` |
| 240 | `9dfe3947` | `Row` | `Pixel replication` | `y[m,n] = x[floor(m/L1), floor(n/L2)] (size L1*M x L2*N) -> Y[k,l] = X[k mod M, l mod N]*D_L1(k; L1*M)*D_L2(l; L2*N) with the Dirichlet factor D_L(k; P) = e**(-i*pi*k*(L-1)/P)*sin(pi*L*k/P)/sin(pi*k/P) for k != 0 mod P and D_L = L at k = 0 mod P (verified for 3x4, L = (2,3))` |
| | | | **Interpolation** | |
| 241 | `c454142e` | `Row` | `Trigonometric interpolation (odd M, N)` | `pad the centred spectrum with zeros to (L1*M, L2*N), multiply by L1*L2, inverse transform: the result reproduces the original samples at y[L1*m, L2*n] = x[m,n] (checked for 3x5, L = (2,3))` |
| 242 | `c571f654` | `Row` | `Trigonometric interpolation (even M or N)` | `the Nyquist bin must be split into two halves placed at +M/2 and -M/2 (and similarly on the other axis) to keep a real interpolant for real data; a single placement still reproduces the samples but gives a complex-valued interpolant (checked 4x6, L = 2)` |
| 243 | `72e373be` | `Row` | `Fractional shift` | `x[m-a, n-b] for real a, b is defined by trigonometric interpolation with factor e**(-2*pi*i*(a*k~/M + b*l~/N)) using the signed indices k~, l~ (odd sizes exact; even sizes need Nyquist treatment)` |
| | | | **Rank structure** | |
| 244 | `c80392be` | `Row` | `Spectrum of repeated array` | `an MxN array that repeats (p,q) times in each direction (periodic with sub-periods M/p, N/q dividing M, N) has X[k,l] = 0 unless p divides k and q divides l (checked for sub-periods 2 and 3 on 4x6)` |
| 245 | `fecc12d7` | `Row` | `Spectrum of a quincunx-supported array` | `x[m,n] = 0 whenever m+n is odd (M = N even) -> X[k+N/2,l+N/2] = X[k,l], only N**2/2 distinct spectral samples (checked for 6x6)` |


#### P07.C04 Rotations and Transposition  (leaves 246..260, 15 leaves)

| ord | key | kind | expression | statement and conditions |
|---:|:---|:---|:---|:---|
| | | | **Square arrays (M = N)** | |
| 246 | `68c57110` | `Row` | `Rotation by 90 degrees (map 1)` | `y[m,n] = x[n, -m mod N] -> Y[k,l] = X[l, -k mod N] (verified N = 4, 5)` |
| 247 | `c8bdb96b` | `Row` | `Rotation by 90 degrees (map 2)` | `y[m,n] = x[-n mod N, m] -> Y[k,l] = X[-l mod N, k] (verified N = 4, 5)` |
| 248 | `861613da` | `Row` | `Rotation by 180 degrees` | `y[m,n] = x[-m mod N, -n mod N] -> Y[k,l] = X[-k mod N, -l mod N] (valid for any M, N)` |
| 249 | `bbada118` | `Row` | `Rotation by 270 degrees` | `the inverse of rotation by 90 degrees; spectrum is rotated by 270 degrees in the same sense` |
| 250 | `99e5591e` | `Row` | `Same-sense rule` | `rotating the array by a lattice-symmetry operation (rotation by multiples of 90 degrees, reflection about an axis, transposition) rotates or reflects the DFT array by the same operation about the DC bin (0,0) modulo N` |
| 251 | `433e7d47` | `Row` | `Transposition and anti-transposition` | `y[m,n] = x[n,m] -> Y[k,l] = X[l,k]; y[m,n] = x[-n,-m] -> Y[k,l] = X[-l,-k]` |
| 252 | `eb902f8a` | `Row` | `Symmetry group` | `the dihedral group of the square (8 elements: 4 rotations, 4 reflections) acts on the array and on the spectrum compatibly, so the DFT intertwines the two actions` |
| 253 | `fdb1d7bd` | `Row` | `Invariant arrays` | `x with x[n,m] = x[m,n] (symmetric matrix) has symmetric spectrum X[l,k] = X[k,l]; x with 4-fold rotational symmetry has 4-fold symmetric spectrum` |
| | | | **Non-square arrays (M != N)** | |
| 254 | `32f8fc69` | `Row` | `90-degree rotation is undefined on the lattice` | `rotating an MxN array by 90 degrees gives an NxM array, whose DFT is the NxM transform of the rotated array with k, l interchanged: no relation within the same shape` |
| 255 | `65a13e3a` | `Row` | `Reflection group of the rectangle` | `only the four elements (identity, two axis reflections, 180-degree rotation) preserve the shape and act on the spectrum as the same reflections` |
| | | | **Rotation by arbitrary angles** | |
| 256 | `cf5a892e` | `Row` | `Continuous case` | `the continuous 2D Fourier transform of a function rotated by an orthogonal matrix R is the transform rotated by R: F[f(R x)](xi) = F[f](R xi)` |
| 257 | `45327146` | `Row` | `Discrete case` | `a rotation by an angle that is not a multiple of 90 degrees does not map the sample lattice Z_N x Z_N to itself, so no exact DFT identity exists; rotating an image requires interpolation and the DFT of the result is only approximately the rotated DFT` |
| 258 | `d929a2fc` | `Row` | `Rotation by three shears` | `a rotation by angle theta equals shear in x by -tan(theta/2), shear in y by sin(theta), shear in x by -tan(theta/2) (Paeth 1986); each shear is a 1D row or column shift by a fractional amount computed exactly by the DFT shift theorem` |
| 259 | `f33b6f80` | `Row` | `Spectral shear identity` | `for M = N a row-wise shear y[m,n] = x[m, n - s*m] (integer s) has spectrum Y[k,l] = X[k + s*l, l] (indices modulo N; verified N = 4, 5, 6)` |
| 260 | `19ada16c` | `Row` | `Anisotropic leakage after rotation` | `the spectrum of a rotated image of finite extent shows a cross of spectral leakage along the original image axes, not along the rotated ones, because the support (a rectangle) is not rotated with the content` |


#### P07.C05 Parseval, Convolution and Correlation  (leaves 261..285, 25 leaves)

| ord | key | kind | expression | statement and conditions |
|---:|:---|:---|:---|:---|
| | | | **Parseval and energy** | |
| 261 | `12031283` | `Row` | `Parseval` | `sum_(m,n) abs(x[m,n])**2 -> (1/(M*N))*sum_(k,l) abs(X[k,l])**2` |
| 262 | `353b91e0` | `Row` | `Generalised Parseval` | `sum_(m,n) x[m,n]*conj(y[m,n]) -> (1/(M*N))*sum_(k,l) X[k,l]*conj(Y[k,l])` |
| 263 | `c8357f14` | `Row` | `Unitary scaling` | `with the unitary DFT the sums are equal without the 1/(M*N) factor` |
| 264 | `28adc3ae` | `Row` | `Mean and variance` | `mean(x) = X[0,0]/(M*N); sum of squared deviations from the mean = (1/(M*N))*sum_((k,l) != (0,0)) abs(X[k,l])**2` |
| | | | **Circular convolution and correlation** | |
| 265 | `bc3ef9bb` | `Row` | `Circular convolution definition` | `(x ** y)[m,n] = sum_(a=0..M-1) sum_(b=0..N-1) x[a,b]*y[(m-a) mod M, (n-b) mod N]` |
| 266 | `cbe0b763` | `Row` | `Convolution theorem` | `DFT2(x ** y)[k,l] = X[k,l]*Y[k,l] (verified on 4x4, 4x6, 5x5, 3x4, 6x4)` |
| 267 | `41d556c9` | `Row` | `Product theorem (dual)` | `DFT2(x*y)[k,l] = (1/(M*N))*(X ** Y)[k,l], pointwise product in space is circular convolution of spectra divided by M*N` |
| 268 | `ee6a62c8` | `Row` | `Circular cross-correlation definition` | `r_xy[m,n] = sum_(a,b) conj(x[a,b])*y[(a+m) mod M, (b+n) mod N]` |
| 269 | `db0cd981` | `Row` | `Correlation theorem` | `DFT2(r_xy)[k,l] = conj(X[k,l])*Y[k,l]` |
| 270 | `2feff897` | `Row` | `Autocorrelation (Wiener-Khinchin, finite)` | `DFT2(r_xx)[k,l] = abs(X[k,l])**2, so r_xx = IDFT2(abs(X)**2) (checked on 5x6)` |
| 271 | `90b9e5ee` | `Row` | `Convolution with a delta` | `x ** delta[m-a,n-b] = x[m-a,n-b] (circular shift)` |
| 272 | `65d40f12` | `Row` | `Commutativity, associativity` | `x ** y = y ** x and (x ** y) ** z = x ** (y ** z); the algebra C[Z_M x Z_N] is commutative` |
| 273 | `6fb4fd4d` | `Row` | `Identity element` | `delta[m,n] is the identity and the DFT of the identity is the constant array 1` |
| 274 | `2d556f8c` | `Row` | `Spectrum of the convolution inverse` | `y is an inverse of x for ** exactly when X[k,l]*Y[k,l] = 1 for all (k,l), so x is invertible iff no DFT2(x)[k,l] vanishes` |
| 275 | `64c71050` | `Row` | `Convolution of two real arrays` | `real, and its spectrum has Hermitian symmetry; the Hermitian half-plane suffices (rfft2 pipeline)` |
| 276 | `86ab01f2` | `Row` | `Sum of a convolution` | `sum_(m,n) (x ** y)[m,n] = (sum x)*(sum y)` |
| 277 | `76b1b216` | `Row` | `Convolution power` | `x ** x ** ... (r times) -> IDFT2(X**r)` |
| | | | **Linear convolution through the DFT** | |
| 278 | `49d14977` | `Row` | `Linear versus circular` | `the linear convolution of an M1xN1 and an M2xN2 array has size (M1+M2-1)x(N1+N2-1) and equals the circular convolution of that size of the zero-padded arrays` |
| 279 | `6d657707` | `Row` | `Exact padding rule` | `zero-pad both arrays to at least (M1+M2-1)x(N1+N2-1); with smaller circular sizes the result has aliased (wrapped) rows and columns` |
| 280 | `b9a1426d` | `Row` | `Wrapped region of a short circular convolution` | `for an Mx N image and a (2a+1)x(2b+1) kernel the circular result equals the linear result at all pixels at distance at least a from the vertical and b from the horizontal border; border pixels wrap` |
| 281 | `c6699773` | `Row` | `Overlap-save in 2D` | `filter long images with an (Ph x Pw) kernel in tiles of FFT size (Th x Tw), keeping the central (Th-Ph+1)x(Tw-Pw+1) valid region of each tile; tile advance equals the valid size` |
| 282 | `f48f2ee3` | `Row` | `Overlap-add in 2D` | `split the image into blocks of size (Th-Ph+1)x(Tw-Pw+1), zero-pad to FFT size (Th x Tw), filter, add the overlapping tails` |
| 283 | `c1dac877` | `Row` | `Cost of FFT convolution` | `3 FFT2 of the padded size Mp x Np for one image and one kernel (2 if the kernel spectrum is reused), about 15*Mp*Np*log2(Mp*Np) flops by the benchFFT convention, plus Mp*Np complex products` |
| 284 | `1be13252` | `Row` | `Cost of direct convolution` | `M*N*P*Q multiply-adds (2*M*N*P*Q flops) for an MxN image and a PxQ kernel; the break-even with FFT convolution is found by equating this with the FFT cost above` |
| 285 | `89fed601` | `Row` | `Separable kernel direct cost` | `M*N*(P+Q) multiply-adds for a rank-one PxQ kernel (two 1D passes)` |


#### P07.C06 Differences, Derivatives and Differential Operators  (leaves 286..303, 18 leaves)

| ord | key | kind | expression | statement and conditions |
|---:|:---|:---|:---|:---|
| | | | **Finite differences (circular)** | |
| 286 | `94b53d8f` | `Row` | `Backward difference along axis 0` | `x[m,n] - x[m-1,n] -> (1 - W_M**k)*X[k,l]` |
| 287 | `93b53bfc` | `Row` | `Backward difference along axis 1` | `x[m,n] - x[m,n-1] -> (1 - W_N**l)*X[k,l]` |
| 288 | `27d1fb51` | `Row` | `Forward difference` | `x[m+1,n] - x[m,n] -> (W_M**(-k) - 1)*X[k,l]` |
| 289 | `cf972b89` | `Row` | `Central difference along axis 0` | `(x[m+1,n] - x[m-1,n])/2 -> i*sin(2*pi*k/M)*X[k,l]` |
| 290 | `402de97e` | `Row` | `Second difference along axis 0` | `x[m+1,n] - 2*x[m,n] + x[m-1,n] -> (2*cos(2*pi*k/M) - 2)*X[k,l] = -4*sin(pi*k/M)**2*X[k,l]` |
| 291 | `c02282dc` | `Row` | `5-point Laplacian` | `x[m+1,n]+x[m-1,n]+x[m,n+1]+x[m,n-1]-4*x[m,n] -> (2*cos(2*pi*k/M) + 2*cos(2*pi*l/N) - 4)*X[k,l] (verified)` |
| 292 | `08b03c5a` | `Row` | `Biharmonic (squared 5-point Laplacian)` | `Delta_h**2 x -> (2*cos(2*pi*k/M) + 2*cos(2*pi*l/N) - 4)**2*X[k,l]` |
| 293 | `2f988aeb` | `Row` | `Mixed difference` | `x[m,n] - x[m-1,n] - x[m,n-1] + x[m-1,n-1] -> (1 - W_M**k)*(1 - W_N**l)*X[k,l]` |
| 294 | `e80d13c6` | `Row` | `Image gradient energy` | `sum_(m,n) abs(x[m,n]-x[m-1,n])**2 = (1/(M*N))*sum_(k,l) 4*sin(pi*k/M)**2*abs(X[k,l])**2 (circular)` |
| 295 | `703cc154` | `Row` | `Summation operator` | `the inverse of the backward difference (cumulative sum) has multiplier 1/(1 - W_M**k) for k != 0; the k = 0 bin is the mean and is undetermined` |
| | | | **Spectral (Fourier) differentiation** | |
| 296 | `bd5bdc2f` | `Row` | `First derivative (odd M)` | `for a trigonometric polynomial sampled at spacing dy, d/dy has multiplier i*2*pi*k~/(M*dy) with the signed index k~ in -(M-1)/2..(M-1)/2 (exact for band-limited data; verified for 7x9)` |
| 297 | `086af412` | `Row` | `First derivative (even M)` | `the same multiplier with k~ in -M/2+1..M/2-1 and the Nyquist bin multiplier set to 0 for odd-order derivatives (it keeps the derivative of real data real)` |
| 298 | `359d4f18` | `Row` | `Second derivative` | `multiplier -(2*pi*k~/(M*dy))**2 (the Nyquist bin keeps its value for even-order derivatives)` |
| 299 | `2ef1fd87` | `Row` | `Gradient and Laplacian` | `grad -> (i*kappa_1, i*kappa_2)*X and Laplacian -> -(kappa_1**2 + kappa_2**2)*X with kappa_1 = 2*pi*k~/(M*dy), kappa_2 = 2*pi*l~/(N*dx)` |
| 300 | `9b3c47a3` | `Row` | `Spectral Poisson solve` | `solve Laplacian(u) = f on the periodic box by U[k,l] = -F[k,l]/(kappa_1**2 + kappa_2**2) for (k,l) != (0,0) with the mean of u free; solvability needs F[0,0] = 0` |
| 301 | `8f001554` | `Row` | `Finite-difference Poisson solve` | `solve the 5-point scheme exactly by U[k,l] = F[k,l]/(2*cos(2*pi*k/M) + 2*cos(2*pi*l/N) - 4)/h**2 (fixed grid spacing h) for (k,l) != (0,0)` |
| 302 | `92e6bc81` | `Row` | `Divergence-free projection` | `the Leray projector in Fourier space is P[k,l] = I - kappa*kappa**T/abs(kappa)**2 (used in pseudo-spectral Navier-Stokes)` |
| 303 | `322e8cf5` | `Row` | `Hilbert-type operators` | `the 2D Riesz transforms have multipliers -i*kappa_j/abs(kappa) (j = 1,2) and are defined on the periodic grid for kappa != 0` |


### Part P08 — HERMITIAN SYMMETRY, HALF-PLANE STORAGE AND REAL-INPUT PACKING  (leaves 304..339)


#### P08.C01 Hermitian Symmetry of Real Arrays  (leaves 304..310, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 304 | `1afb1b33` | `Rule` | `Hermitian property` | `for real x the spectrum satisfies X[k,l] = conj(X[-k mod M, -l mod N]) (verified)` |
| 305 | `366d636c` | `Rule` | `Conjugate pairing of bins` | `bins (k,l) and (-k mod M, -l mod N) are conjugates; bins with 2k = 0 mod M and 2l = 0 mod N are self-conjugate and therefore real` |
| 306 | `2814d12e` | `Rule` | `Self-conjugate bins` | `(0,0) always, (M/2,0) if M even, (0,N/2) if N even, (M/2,N/2) if both even; s = gcd(M,2)*gcd(N,2) of them` |
| 307 | `021dd191` | `Rule` | `Independent real parameters` | `M*N real numbers for a real array, spread over (M*N + s)/2 complex bins up to conjugation (s of which are real)` |
| 308 | `b8c9b97c` | `Rule` | `Number of independent complex bins up to conjugation` | `(M*N + s)/2 with s = gcd(M,2)*gcd(N,2) (for example 4x4: 10, 4x6: 14, 5x5: 13, 3x4: 7, all counted by brute force)` |
| 309 | `9ab251f2` | `Rule` | `Real array with extra symmetry` | `real x with x[m,n] = x[-m,n] (even about the row axis) has X real and even in k; x[m,n] = x[-m,-n] (centrosymmetric) has X real; these are the 2D analogues of the four symmetry classes of the 1D DFT` |
| 310 | `626712a8` | `Rule` | `Real array 4-fold symmetry` | `x[m,n] = x[n,-m] (N = M, rotation invariance by 90 degrees) implies X[k,l] = X[l,-k], so X has the same 4-fold symmetry` |


#### P08.C02 Half-Plane Storage Layouts (r2c, rfft2)  (leaves 311..321, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 311 | `ede72031` | `Rule` | `rfft2 layout` | `a real MxN array transforms to an M x (N//2+1) complex array X[k,l], l = 0..N//2 (the half along the last axis), keeping all rows k` |
| 312 | `08b196da` | `Rule` | `Reconstruction of the dropped half` | `X[k,l] = conj(X[(-k) mod M, N-l]) for l = N//2+1..N-1` |
| 313 | `e99147b5` | `Rule` | `Storage count` | `M*(N//2 + 1) complex numbers = 2*M*(N//2+1) reals, equal to M*N + 2*M reals for even N and M*N + M for odd N, a small overhead over the M*N independent real numbers` |
| 314 | `02c4f595` | `Rule` | `Redundancy in the stored half-plane` | `the first column X[k,0] and (N even) the last column X[k,N/2] each satisfy X[-k mod M, 0] = conj(X[k,0]) (they are 1D Hermitian sequences in k)` |
| 315 | `0ad3cfa6` | `Rule` | `Real entries of the half plane` | `X[0,0] always real, X[M/2,0] (M even), X[0,N/2] (N even), X[M/2,N/2] (M, N even) real` |
| 316 | `144fbd4f` | `Rule` | `irfft2 requires the true last length` | `odd and even N share the same half-length N//2+1, so irfft2 needs the output shape s to distinguish N = 2*(h-1) from N = 2*(h-1)+1` |
| 317 | `5495d49f` | `Rule` | `Which axis is halved` | `NumPy, SciPy, FFTW and cuFFT halve the last (contiguous) axis; MATLAB offers no built-in r2c in fft2 (the full spectrum is returned) and Julia's rfft halves the first (contiguous in column-major) axis` |
| 318 | `01f4275d` | `Rule` | `Half-plane Parseval` | `sum_(m,n) x**2 = (1/(M*N))*sum_(k=0..M-1) ( abs(X[k,0])**2 + 2*sum_(l=1..(N-1)//2) abs(X[k,l])**2 + [N even] abs(X[k,N/2])**2 )` |
| 319 | `a261f025` | `Rule` | `Shape of rfftn` | `for shape (N_1,...,N_d) the half-spectrum has shape (N_1,...,N_(d-1), N_d//2 + 1), total N_1*...*N_(d-1)*(N_d//2+1) complex numbers` |
| 320 | `d810dd3f` | `Rule` | `Choosing the halved axis` | `the axis with the largest length gives the largest absolute saving; any axis may be halved (the half-plane can be taken along any axis), implemented by permuting axes or by r2c along that axis` |
| 321 | `b40dcbfe` | `Rule` | `Conjugate-even storage in MKL` | `DFTI_COMPLEX_COMPLEX with the CCE format stores the same M x (N//2+1) half-plane as FFTW and NumPy` |


#### P08.C03 Packing of Real Data  (leaves 322..327, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 322 | `f7f2ff9e` | `Rule` | `Two real arrays in one complex FFT2` | `with z = a + i*b (a, b real) one FFT2 yields A[k,l] = (Z[k,l] + conj(Z[-k,-l]))/2 and B[k,l] = (Z[k,l] - conj(Z[-k,-l]))/(2*i) (verified on 4x4, 4x6, 5x5, 3x4, 6x4)` |
| 323 | `bd2ee314` | `Rule` | `Real array via a half-size complex FFT2` | `form z[m,n] = x[m,2n] + i*x[m,2n+1] (N even), transform to Z (M x N/2), and with E[k,l] = (Z[k,l] + conj(Z[-k,-l]))/2, O[k,l] = (Z[k,l] - conj(Z[-k,-l]))/(2*i) obtain X[k,l] = E[k,l mod N/2] + W_N**l*O[k,l mod N/2] for l = 0..N/2 (verified for 4x8)` |
| 324 | `d90ce0f9` | `Rule` | `Two-for-one cost saving` | `the packing halves the number of FFT2 calls for pairs of images (for example two frames or the real and imaginary parts of a gradient field)` |
| 325 | `cd6b1534` | `Rule` | `Real convolution of two real images with one complex FFT` | `pack x + i*y and use the symmetric/antisymmetric split to extract X and Y, multiply, and inverse transform the product to the real result` |
| 326 | `49e5a0e6` | `Rule` | `Cosine and sine sums` | `for real x, Re X[k,l] = sum_(m,n) x[m,n]*cos(2*pi*(m*k/M + n*l/N)) and Im X[k,l] = -sum_(m,n) x[m,n]*sin(2*pi*(m*k/M + n*l/N)) (checked on 5x6)` |
| 327 | `cdad1ae1` | `Rule` | `Trade-off` | `real-only transforms save memory and about half the flops; the real trigonometric transforms of sibling T06 give real spectra by symmetric extension instead` |


#### P08.C04 fftshift and ifftshift in 2D and nD  (leaves 328..339, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 328 | `76ef610c` | `Rule` | `fftshift definition` | `fftshift(x)[m,n] = x[(m - floor(M/2)) mod M, (n - floor(N/2)) mod N], a circular roll by floor(M/2) and floor(N/2) (moves DC to index (floor(M/2), floor(N/2)))` |
| 329 | `ac1386d9` | `Rule` | `ifftshift definition` | `ifftshift(x)[m,n] = x[(m + floor(M/2)) mod M, (n + floor(N/2)) mod N], the inverse roll by -floor(M/2), -floor(N/2) (verified: fftshift and ifftshift are inverse for all sizes)` |
| 330 | `3307e569` | `Rule` | `Even sizes` | `for even M and N fftshift and ifftshift coincide and are involutions (fftshift twice returns the array)` |
| 331 | `de1a94a4` | `Rule` | `Odd sizes` | `for odd M or N the two shifts differ by one pixel on that axis, and fftshift twice does not return the input (checked for N = 7: not identity)` |
| 332 | `af7d903c` | `Rule` | `Position of DC after fftshift` | `index (floor(M/2), floor(N/2)); for even M the DC bin is the upper of the two central rows, for odd M the exact centre row (M-1)/2` |
| 333 | `844d2696` | `Rule` | `Frequency axis after fftshift` | `the signed bin indices run from -floor(M/2) to ceil(M/2) - 1, that is -M/2..M/2-1 for even M and -(M-1)/2..(M-1)/2 for odd M` |
| 334 | `42e91b5d` | `Rule` | `fftfreq companion` | `numpy.fft.fftfreq(n, d) returns the unshifted frequencies (0, 1, ..., (n-1)//2, -(n//2), ..., -1)/(d*n); fftshift of that vector gives the monotone axis for plotting` |
| 335 | `d0410641` | `Rule` | `Equivalence with modulation` | `for even sizes fftshift of the spectrum equals the DFT of (-1)**(m+n)*x[m,n] (the spectrum shifted by M/2 and N/2); for odd sizes the modulation trick would need non-integer shifts and is not exact` |
| 336 | `21af3109` | `Rule` | `Shifting x before the transform` | `DFT2(ifftshift(x)) moves the pixel at the array centre to the origin so the spectrum of a centred, symmetric image is real (zero-phase)` |
| 337 | `4c907e51` | `Rule` | `Phase factor between origin conventions` | `if the image origin is at the array centre (m0,n0) = (floor(M/2), floor(N/2)) then X_c[k,l] = W_M**(-m0*k)*W_N**(-n0*l)*X[k,l] relates the centred-origin spectrum to the corner-origin spectrum (the shift theorem with a = -m0, b = -n0)` |
| 338 | `0f0f97a2` | `Rule` | `nD shifts` | `np.fft.fftshift(x, axes) rolls the listed axes only; the default is all axes; shift along a singleton axis is the identity` |
| 339 | `7069c85d` | `Rule` | `Shifted axes in practice` | `spectra are usually displayed after fftshift with log(1 + abs(X)) scaling, and the frequency labels from fftshift(fftfreq(...))` |


### Part P09 — 2D AND 3D DFT PAIRS FOR STANDARD SIGNALS  (leaves 340..398)


#### P09.C01 Core Rules  (leaves 340..340, 1 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 340 | `f2faab19` | `Rule` | `Pair table notation` | `arrays are M x N (2D) or A x B x C (3D), indices modulo the sizes, delta[a] = 1 if a = 0 and 0 otherwise, D_L(k; P) = e**(-i*pi*k*(L-1)/P)*sin(pi*L*k/P)/sin(pi*k/P) for k != 0 mod P and D_L(k; P) = L for k = 0 mod P (the Dirichlet factor of a length-L box in a length-P DFT). All pairs below were checked numerically on several small shapes.` |


#### P09.C02 Impulses, Constants and Plane Waves  (leaves 341..354, 14 leaves)

| ord | key | kind | expression | spectrum X[k,l] |
|---:|:---|:---|:---|:---|
| | | | **Impulses and constants** | |
| 341 | `f821de44` | `Row` | `delta[m-a]*delta[n-b] (shifted impulse)` | `W_M**(a*k)*W_N**(b*l) (checked 6x4, 4x6, 5x5, 8x4)` |
| 342 | `82028d88` | `Row` | `delta[m]*delta[n] (origin impulse)` | `1 for all (k,l)` |
| 343 | `9db3cc32` | `Row` | `constant c` | `c*M*N*delta[k]*delta[l]` |
| | | | **Plane waves** | |
| 344 | `b05a90e2` | `Row` | `e**(2*pi*i*(p*m/M + q*n/N)) (integer p, q)` | `M*N*delta[k-p]*delta[l-q]` |
| 345 | `78541635` | `Row` | `cos(2*pi*(p*m/M + q*n/N))` | `(M*N/2)*(delta[k-p]*delta[l-q] + delta[k+p]*delta[l+q])` |
| 346 | `bb937d74` | `Row` | `sin(2*pi*(p*m/M + q*n/N))` | `(M*N/(2*i))*(delta[k-p]*delta[l-q] - delta[k+p]*delta[l+q])` |
| 347 | `7dba50e0` | `Row` | `cos(2*pi*p*m/M)*cos(2*pi*q*n/N)` | `(M*N/4)*sum_(s1,s2 in {+1,-1}) delta[k - s1*p]*delta[l - s2*q]` |
| 348 | `6fcb0462` | `Row` | `e**(2*pi*i*(f1*m + f2*n)) (non-integer frequencies)` | `e**(i*pi*(M-1)*(f1-k/M))*sin(pi*M*(f1-k/M))/sin(pi*(f1-k/M)) times the same factor on the second axis with N, f2, l (leakage, product of Dirichlet kernels; at f1 = k/M the factor is M)` |
| 349 | `f8f64986` | `Row` | `Single-axis tone: e**(2*pi*i*p*m/M) (constant in n)` | `M*N*delta[k-p]*delta[l]` |
| | | | **Alternating patterns** | |
| 350 | `36cf6157` | `Row` | `(-1)**(m+n) (checkerboard, M and N even)` | `M*N*delta[k-M/2]*delta[l-N/2]` |
| 351 | `289cba11` | `Row` | `(-1)**m (horizontal stripes, M even)` | `M*N*delta[k-M/2]*delta[l]` |
| 352 | `a8a32f5b` | `Row` | `(-1)**n (vertical stripes, N even)` | `M*N*delta[k]*delta[l-N/2]` |
| 353 | `8ceb4b51` | `Row` | `Impulse comb: 1 if p divides m and q divides n (p divides M, q divides N)` | `(M*N/(p*q)) if (M/p) divides k and (N/q) divides l, else 0 (the comb maps to a comb; checked for p = q = 2)` |
| 354 | `aaa98ba1` | `Row` | `Impulse comb in one axis only` | `1 if p divides m (p divides M), any n: -> N*(M/p)*delta[l]*[ (M/p) divides k ]` |


#### P09.C03 Lines, Crosses and Edges  (leaves 355..367, 13 leaves)

| ord | key | kind | expression | spectrum X[k,l] |
|---:|:---|:---|:---|:---|
| | | | **Line impulses** | |
| 355 | `42974dca` | `Row` | `delta[m] (horizontal line through the origin, constant in n)` | `N*delta[l] for every k` |
| 356 | `31c1de74` | `Row` | `delta[n] (vertical line through the origin, constant in m)` | `M*delta[k] for every l` |
| 357 | `93388ac7` | `Row` | `Cross: 1 if m = 0 or n = 0` | `N*delta[l] + M*delta[k] - 1 (row plus column minus the doubly counted origin)` |
| 358 | `278096af` | `Row` | `Main diagonal delta[(m-n) mod N] (M = N)` | `N*delta[(k+l) mod N]` |
| 359 | `a15e5a3d` | `Row` | `Anti-diagonal delta[(m+n) mod N] (M = N)` | `N*delta[(k-l) mod N]` |
| 360 | `d343ce77` | `Row` | `Discrete line n = s*m mod N (M = N, integer s)` | `N*delta[(k + s*l) mod N] (a line in space maps to a line in frequency, perpendicular in the sense of the integer pairing; checked s = 2, 3, N = 7)` |
| 361 | `cb1034f9` | `Row` | `Offset discrete line delta[(n - s*m - t) mod N] (M = N)` | `N*delta[(k + s*l) mod N]*W_N**(t*l) (the offset t only adds a phase)` |
| | | | **Edges and ramps** | |
| 362 | `51d0e223` | `Row` | `Vertical step edge: 1 if n < N/2, else 0 (N even), constant in m` | `M*delta[k]*Z[l] with Z[0] = N/2, Z[l] = 0 for even l != 0 and Z[l] = 2/(1 - W_N**l) for odd l` |
| 363 | `fc9bba06` | `Row` | `Half-plane step along m: 1 if m < M/2 (M even)` | `N*delta[l]*Z_M[k] with the same step factor Z_M[k] on the first axis` |
| 364 | `e6b544c0` | `Row` | `Row ramp x[m,n] = m` | `N*delta[l]*R[k], R[0] = M*(M-1)/2 and R[k] = M/(W_M**k - 1) for k != 0` |
| 365 | `59449d0a` | `Row` | `Separable geometric array a**(m+n)` | `((1 - a**M)/(1 - a*W_M**k))*((1 - a**N)/(1 - a*W_N**l)) for a != W_M**(-k) and a != W_N**(-l) (a = 1 gives the boxcar limit)` |
| 366 | `c8aaf5ed` | `Row` | `Discrete exponential in m only a**m (constant in n)` | `N*delta[l]*(1 - a**M)/(1 - a*W_M**k)` |
| 367 | `e77c8b64` | `Row` | `Fine detail edge: delta[m]*delta[n] - delta[m-1]*delta[n]` | `1 - W_M**k, constant in l` |


#### P09.C04 Windows, Boxes and Cubes  (leaves 368..378, 11 leaves)

| ord | key | kind | expression | spectrum |
|---:|:---|:---|:---|:---|
| | | | **Rectangles and cubes** | |
| 368 | `a1f987fc` | `Row` | `Rectangle: 1 for 0 <= m < a, 0 <= n < b` | `D_a(k; M)*D_b(l; N) (checked 6x4, 4x6, 5x5, 8x4 with a = 3, b = 2)` |
| 369 | `3e28d196` | `Row` | `Rectangle centred at the origin (odd widths 2a+1, 2b+1 with circular wrap)` | `(sin(pi*(2a+1)*k/M)/sin(pi*k/M))*(sin(pi*(2b+1)*l/N)/sin(pi*l/N)), real; the k = 0 factor is 2a+1` |
| 370 | `8b764dba` | `Row` | `3D box: 1 for 0 <= a1 < p, 0 <= b1 < q, 0 <= c1 < r` | `D_p(k; A)*D_q(l; B)*D_r(j; C) (checked 3x4x5 with p = 2, q = 3, r = 2)` |
| 371 | `f1dda393` | `Row` | `3D plane impulse delta[a] (constant in b, c)` | `B*C*delta[l]*delta[j] for every k` |
| 372 | `02405379` | `Row` | `3D line impulse delta[a]*delta[b] (constant in c)` | `C*delta[j] for all k, l` |
| 373 | `9a372c9a` | `Row` | `3D plane wave e**(2*pi*i*(p*a/A + q*b/B + r*c/C))` | `A*B*C*delta[k-p]*delta[l-q]*delta[j-r] (checked 3x4x5)` |
| 374 | `b3dcce03` | `Row` | `3D constant c` | `c*A*B*C*delta[k]*delta[l]*delta[j]` |
| 375 | `cb49f264` | `Row` | `3D checkerboard (-1)**(a+b+c) (A, B, C even)` | `A*B*C*delta[k-A/2]*delta[l-B/2]*delta[j-C/2]` |
| | | | **Convolution powers of boxes** | |
| 376 | `267cdfe3` | `Row` | `Separable triangle: box_a ** box_a in each axis` | `D_a(k; M)**2*D_a(l; N)**2 (convolution theorem; the circular triangle has height a and support 2a-1)` |
| 377 | `bc4bb559` | `Row` | `Box of side a convolved r times` | `(D_a(k; M)*D_a(l; N))**r with a support of r*(a-1)+1 samples per axis (no wrap if that does not exceed the size)` |
| 378 | `7cc63a75` | `Row` | `Ideal rectangular low-pass kernel (spectrum 1 on abs(k~) <= a, abs(l~) <= b)` | `space kernel h[m,n] = (sin(pi*(2a+1)*m/M)/(M*sin(pi*m/M)))*(sin(pi*(2b+1)*n/N)/(N*sin(pi*n/N))), with the first factor (2a+1)/M at m = 0 (checked 8x10)` |


#### P09.C05 Gaussians, Chirps and Disks  (leaves 379..389, 11 leaves)

| ord | key | kind | expression | spectrum |
|---:|:---|:---|:---|:---|
| | | | **Gaussian family** | |
| 379 | `a29397dc` | `Row` | `Periodized separable Gaussian g[m,n] = sum_(j1,j2) exp(-((m+j1*M)**2 + (n+j2*N)**2)/(2*s**2))` | `G[k,l] = 2*pi*s**2*sum_(j1,j2) exp(-2*pi**2*s**2*((k/M - j1)**2 + (l/N - j2)**2)) (Poisson summation; verified in 1D: the 2D value is the product of the two 1D theta sums with the same s)` |
| 380 | `b832e2e2` | `Row` | `1D factor of the periodized Gaussian (size P, width s)` | `sqrt(2*pi)*s*sum_(j in Z) exp(-2*pi**2*s**2*(k/P - j)**2), a Jacobi theta function of k/P (checked P = 16, s = 2.3 to 1e-12)` |
| 381 | `86d75980` | `Row` | `Gaussian is its own transform class` | `width s in space corresponds to width M/(2*pi*s) (bins) in frequency; the product of space and frequency widths is fixed (the continuous uncertainty minimiser)` |
| 382 | `b52d8a37` | `Row` | `Anisotropic Gaussian aligned with the axes` | `the product of 1D Gaussians with independent widths s1, s2, spectrum product of the 1D theta sums` |
| 383 | `5eb0bfa8` | `Row` | `Rotated anisotropic Gaussian` | `the spectrum is a Gaussian with the inverse covariance (continuous theory); on the grid only the aliased version exists because the rotation is not a lattice symmetry` |
| | | | **Chirps** | |
| 384 | `8e2f0c2b` | `Row` | `2D chirp exp(i*pi*(m**2 + n**2)/N), M = N even` | `i*N*exp(-i*pi*(k**2 + l**2)/N) (a quadratic Gauss sum on each axis, verified N = 4, 6, 8)` |
| 385 | `6f343d6b` | `Row` | `1D factor of the chirp (size P even)` | `sqrt(P)*exp(i*pi/4)*exp(-i*pi*k**2/P)` |
| | | | **Discs and radial indicators** | |
| 386 | `8cd23f9c` | `Row` | `Sampled disc: 1 if m**2 + n**2 <= R**2 (centred indices)` | `DC bin X[0,0] = number of lattice points in the disc = pi*R**2 + O(R**(2/3)) (Sierpinski; Gauss circle problem), the transform is a lattice approximation of the continuous disc spectrum R*J_1(2*pi*R*rho)/rho` |
| 387 | `92974a11` | `Row` | `Continuous disc transform` | `the 2D Fourier transform of the indicator of the disc of radius R is R*J_1(2*pi*R*rho)/rho with rho = abs(frequency) (the Airy pattern); first zero at rho = 0.6098/R` |
| 388 | `ae9c07aa` | `Row` | `Sampled ring and annulus` | `indicator of R1 <= sqrt(m**2+n**2) <= R2: no closed form on the lattice; the continuous transform is (R2*J_1(2*pi*R2*rho) - R1*J_1(2*pi*R1*rho))/rho` |
| 389 | `b6e77591` | `Row` | `Radial spectrum of a radial array` | `a radially symmetric array has a radially symmetric continuous transform (Hankel transform of order 0); the DFT of its sampled version is symmetric under the dihedral group of the square only` |


#### P09.C06 Impulses in Frequency and Small Sizes  (leaves 390..398, 9 leaves)

| ord | key | kind | expression | transform |
|---:|:---|:---|:---|:---|
| | | | **Small named cases** | |
| 390 | `f6927d02` | `Row` | `2x2 array [[a,b],[c,d]]` | `[[a+b+c+d, a-b+c-d],[a+b-c-d, a-b-c+d]] (checked a, b, c, d = 1, 2, 3, 5)` |
| 391 | `ccdb7a2a` | `Row` | `2x2 array [[1,1],[1,1]]` | `[[4,0],[0,0]]` |
| 392 | `a765e86d` | `Row` | `2x2 array [[1,0],[0,0]]` | `[[1,1],[1,1]]` |
| 393 | `789f6ed0` | `Row` | `2x2 checkerboard [[1,-1],[-1,1]]` | `[[0,0],[0,4]]` |
| 394 | `0e7c3610` | `Row` | `3x3 box of ones` | `9*delta[k]*delta[l]` |
| 395 | `688f5171` | `Row` | `3x3 array [[1,1,1],[1,0,1],[1,1,1]] (ones with a hole at (1,1))` | `9*delta[k]*delta[l] - W_3**(k+l) (DC value 8)` |
| 396 | `6da7eff1` | `Row` | `1xN row [x_0..x_(N-1)]` | `the 1xN array X[0,l] = 1D DFT of the row` |
| 397 | `fe3659cc` | `Row` | `Kronecker of two 1D arrays a (length M) and b (length N)` | `the outer product a*b**T has spectrum A*B**T with A = DFT_M(a), B = DFT_N(b)` |
| 398 | `37acf06a` | `Row` | `4x4 array x[m,n] = m + n` | `DC 48, X[k,0] = X[0,k] = 16/(W_4**k - 1) for k = 1, 2, 3 (values -8+8i, -8, -8-8i) and X[k,l] = 0 when k and l are both nonzero (checked)` |


### Part P10 — EXACT FREQUENCY RESPONSES OF STANDARD 2D AND 3D KERNELS  (leaves 399..446)


#### P10.C01 Core Rules  (leaves 399..399, 1 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 399 | `96a2d980` | `Rule` | `Kernel response convention` | `a kernel is a set of taps h[a,b]; the filtered image is the circular convolution y[m,n] = sum_(a,b) h[a,b]*x[m-a,n-b], so Y[k,l] = H[k,l]*X[k,l] with H[k,l] = sum_(a,b) h[a,b]*W_M**(a*k)*W_N**(b*l); write theta = 2*pi*k/M and phi = 2*pi*l/N. All responses below were checked numerically against the direct DFT of the padded kernel.` |


#### P10.C02 Smoothing Kernels  (leaves 400..412, 13 leaves)

| ord | key | kind | expression | frequency response H[k,l] |
|---:|:---|:---|:---|:---|
| | | | **Box and binomial** | |
| 400 | `b59a48b5` | `Row` | `3x3 box, taps 1/9` | `(1 + 2*cos(theta))*(1 + 2*cos(phi))/9` |
| 401 | `3c3601b3` | `Row` | `(2a+1)x(2b+1) box, taps 1/((2a+1)(2b+1))` | `(sin((2a+1)*theta/2)/((2a+1)*sin(theta/2)))*(sin((2b+1)*phi/2)/((2b+1)*sin(phi/2))), value 1 at k = 0 (resp. l = 0); real (checked 9x8)` |
| 402 | `c4772720` | `Row` | `3x3 box at the Nyquist corner (M, N even, k = M/2, l = N/2)` | `(1-2)*(1-2)/9 = 1/9` |
| 403 | `53a9f0e8` | `Row` | `Binomial 3x3, taps [1,2,1]x[1,2,1]/16` | `cos(theta/2)**2*cos(phi/2)**2 (nonnegative real, zero only at the Nyquist lines)` |
| 404 | `fd05b7e4` | `Row` | `Binomial 5x5, taps [1,4,6,4,1]x[1,4,6,4,1]/256` | `cos(theta/2)**4*cos(phi/2)**4` |
| 405 | `ad72acc2` | `Row` | `Binomial of even order r (taps C(r,j)/2**r centred) per axis` | `cos(theta/2)**r (the r-fold box [1,1]/2 cascade, Nyquist zero of order r)` |
| 406 | `93b5d38c` | `Row` | `Two-tap average [1,1]/2 per axis (half-pixel shift, bilinear interpolation midpoint)` | `e**(-i*theta/2)*cos(theta/2); modulus abs(cos(theta/2))` |
| 407 | `963f7143` | `Row` | `Pillbox/uniform line of L taps along the axis 1 (horizontal motion blur)` | `e**(-i*(L-1)*phi/2)*sin(L*phi/2)/(L*sin(phi/2)) for l != 0, and 1 for l = 0 (checked L = 5, N = 10)` |
| 408 | `28aabe89` | `Row` | `Diagonal motion blur of L taps (j,j), M = N` | `(1/L)*D_L(k + l; N), the Dirichlet factor at the sum of the frequencies (checked N = 8, L = 4)` |
| | | | **Gaussian** | |
| 409 | `4f56c035` | `Row` | `Periodized Gaussian of standard deviation s per axis` | `exp-series theta function: prod over the two axes of sqrt(2*pi)*s*sum_(j) exp(-2*pi**2*s**2*(k/P - j)**2), normalise by the DC value to get unit gain` |
| 410 | `21f87cb0` | `Row` | `Gaussian smoothing in the frequency domain` | `multiply the spectrum by exp(-2*pi**2*s**2*((k~/M)**2 + (l~/N)**2)) with signed indices k~, l~ (separable, isotropic when the sample spacings are equal; not exactly the DFT of a sampled Gaussian)` |
| 411 | `1897a83c` | `Row` | `Gaussian OTF as a function of radial frequency` | `exp(-2*pi**2*s**2*rho**2) with rho in cycles per sample` |
| 412 | `b6f3c143` | `Row` | `Cascade rule` | `convolving two Gaussians of widths s1 and s2 gives width sqrt(s1**2 + s2**2) in space, the response multiplies exactly because the DFT multiplies` |


#### P10.C03 Derivative and Edge Kernels  (leaves 413..435, 23 leaves)

| ord | key | kind | expression | frequency response H[k,l] |
|---:|:---|:---|:---|:---|
| | | | **Gradient, Sobel, Prewitt, Scharr, Roberts** | |
| 413 | `a0f364b5` | `Row` | `Central difference along axis 1: y = (x[m,n+1] - x[m,n-1])/2` | `i*sin(phi)` |
| 414 | `dd3639af` | `Row` | `Forward difference along axis 1: y = x[m,n+1] - x[m,n]` | `e**(i*phi) - 1` |
| 415 | `7ad70897` | `Row` | `Backward difference along axis 1: y = x[m,n] - x[m,n-1]` | `1 - e**(-i*phi)` |
| 416 | `678856c8` | `Row` | `Sobel gradient (axis 1): y = x[m,n+1]-x[m,n-1] smoothed by [1,2,1] along axis 0` | `4*i*(1 + cos(theta))*sin(phi) (taps [1,2,1] x [1,0,-1] in the convolution convention, checked against direct convolution)` |
| 417 | `d0575f57` | `Row` | `Sobel mask [[-1,0,1],[-2,0,2],[-1,0,1]] applied as a correlation y[m,n] = sum_(a,b) mask[a,b]*x[m+a,n+b] (rows a, columns b)` | `the same operation as the gradient above, so H = 4*i*(1 + cos(theta))*sin(phi); applied as a convolution the mask gives the negative` |
| 418 | `380a9fd6` | `Row` | `Prewitt gradient (axis 1): smoothing [1,1,1] along axis 0, taps [1,1,1] x [1,0,-1]` | `2*i*(1 + 2*cos(theta))*sin(phi) (checked; the opposite tap sign flips the sign of H)` |
| 419 | `c03df449` | `Row` | `Scharr gradient: smoothing [3,10,3] along axis 0, taps [3,10,3] x [1,0,-1]` | `2*i*(10 + 6*cos(theta))*sin(phi) (checked; the opposite tap sign flips the sign of H)` |
| 420 | `6f64cd37` | `Row` | `Roberts cross kernel [[1,0],[0,-1]] (taps at (0,0) and (1,1))` | `1 - e**(-i*(theta + phi))` |
| 421 | `587397ef` | `Row` | `Roberts cross kernel [[0,1],[-1,0]] (taps at (0,1) and (1,0))` | `e**(-i*phi) - e**(-i*theta)` |
| 422 | `3c30bc98` | `Row` | `Gradient magnitude from the two Sobel masks` | `sqrt(Gx**2 + Gy**2) is nonlinear, but each component is a linear filter with the multipliers above` |
| 423 | `e916d7da` | `Row` | `Sobel smoothing/differentiation split` | `H_Sobel = S(theta)*D(phi) with S = 2 + 2*cos(theta) (a triangle smoother, zero at theta = pi) and D = 2*i*sin(phi) (the central difference)` |
| 424 | `23732458` | `Row` | `Sobel response at low frequency` | `for small theta, phi: H is approximately 8*i*phi so the Sobel gradient has gain 8 relative to the continuous derivative per unit phi (the usual scale 1/8)` |
| | | | **Second derivatives and Laplacians** | |
| 425 | `9df7d989` | `Row` | `Second difference along axis 0: x[m+1,n] - 2*x[m,n] + x[m-1,n]` | `2*cos(theta) - 2 = -4*sin(theta/2)**2` |
| 426 | `0674841b` | `Row` | `4-neighbour Laplacian [[0,1,0],[1,-4,1],[0,1,0]]` | `2*cos(theta) + 2*cos(phi) - 4 = -4*sin(theta/2)**2 - 4*sin(phi/2)**2 (checked)` |
| 427 | `607bfcf3` | `Row` | `8-neighbour Laplacian [[1,1,1],[1,-8,1],[1,1,1]]` | `(1 + 2*cos(theta))*(1 + 2*cos(phi)) - 9 (checked)` |
| 428 | `1762d108` | `Row` | `Isotropic 9-point Laplacian (1/6)*[[1,4,1],[4,-20,4],[1,4,1]]` | `-10/3 + (4/3)*(cos(theta) + cos(phi)) + (2/3)*cos(theta)*cos(phi) (checked)` |
| 429 | `5a5900dd` | `Row` | `Laplacian at Nyquist corner` | `4-neighbour: -8; 8-neighbour: -8 (M, N even, k = M/2, l = N/2)` |
| 430 | `62f9b742` | `Row` | `Laplacian at DC` | `0 for every zero-sum Laplacian kernel (sum of taps)` |
| 431 | `87546c1c` | `Row` | `Mixed second derivative (central): (x[m+1,n+1]-x[m+1,n-1]-x[m-1,n+1]+x[m-1,n-1])/4` | `-sin(theta)*sin(phi) (checked)` |
| 432 | `26d8a20f` | `Row` | `Hessian multipliers (central, per sample spacing 1)` | `H_aa = 2*cos(theta) - 2, H_bb = 2*cos(phi) - 2, H_ab = -sin(theta)*sin(phi) for the second central differences` |
| 433 | `2cd0f20d` | `Row` | `3D 7-point Laplacian` | `2*cos(2*pi*k/A) + 2*cos(2*pi*l/B) + 2*cos(2*pi*j/C) - 6 (checked 4x5x3)` |
| 434 | `3f63652f` | `Row` | `3x3x3 box (taps 1/27)` | `(1 + 2*cos(2*pi*k/A))*(1 + 2*cos(2*pi*l/B))*(1 + 2*cos(2*pi*j/C))/27 (checked 5x5x5)` |
| 435 | `88df9591` | `Row` | `Modified wave number of the 5-point scheme` | `the exact discrete Laplace eigenvalue (2*cos(theta) + 2*cos(phi) - 4)/h**2 versus the exact -(kappa_1**2 + kappa_2**2): error of order kappa**4*h**2/12 per axis` |


#### P10.C04 Sharpening, Unsharp and Deblurring Kernels  (leaves 436..446, 11 leaves)

| ord | key | kind | expression | frequency response H[k,l] |
|---:|:---|:---|:---|:---|
| | | | **Sharpening** | |
| 436 | `8a7b84f4` | `Row` | `Unsharp masking y = x + a*(x - box3*x)` | `1 + a*(1 - H_box3[k,l]) with H_box3 the 3x3 box response (checked a = 0.7)` |
| 437 | `209738c3` | `Row` | `General unsharp mask y = x + a*(x - h_lp*x)` | `1 + a*(1 - H_lp[k,l]), gain 1 + a at frequencies where H_lp = 0, gain 1 at DC` |
| 438 | `e2f6811e` | `Row` | `Laplacian sharpening y = x - c*Laplacian_4(x)` | `1 - c*(2*cos(theta) + 2*cos(phi) - 4) = 1 + 4*c*(sin(theta/2)**2 + sin(phi/2)**2) (checked c = 0.5)` |
| 439 | `7760e9be` | `Row` | `High-boost filtering y = A*x - h_lp*x` | `(A - H_lp)[k,l], A >= 1` |
| 440 | `927faf1c` | `Row` | `High-frequency emphasis in the frequency domain` | `H = a + b*H_hp with a >= 0, b > a (Gonzalez and Woods), amplifies high frequencies by a + b relative to DC gain a` |
| | | | **Optical blur models (continuous OTFs sampled on the DFT grid)** | |
| 441 | `a106ab2c` | `Row` | `Uniform (pillbox) defocus disc of diameter d` | `OTF 2*J_1(pi*d*rho)/(pi*d*rho), the jinc function, first zero at pi*d*rho = 3.8317, i.e. rho*d = 1.2197` |
| 442 | `2b201793` | `Row` | `Gaussian blur of standard deviation s` | `exp(-2*pi**2*s**2*rho**2)` |
| 443 | `e5879576` | `Row` | `Diffraction-limited incoherent OTF (circular pupil), nu = rho/rho_c with cutoff rho_c = 2*NA/lambda` | `(2/pi)*(arccos(nu) - nu*sqrt(1 - nu**2)) for 0 <= nu <= 1 and 0 beyond: the autocorrelation of the pupil` |
| 444 | `877fda65` | `Row` | `Linear motion blur of length L pixels at angle theta0 (small angles on the grid)` | `sinc(L*(rho_1*cos(theta0) + rho_2*sin(theta0))), zero lines perpendicular to the motion direction` |
| 445 | `28a55b6a` | `Row` | `Atmospheric turbulence (Hufnagel-Stanley / Gonzalez-Woods model)` | `exp(-k*(u**2 + v**2)**(5/6)) with k > 0 the turbulence strength` |
| 446 | `ac539a5a` | `Row` | `Sinc-weighted exposure model` | `a uniform temporal exposure of duration T under constant velocity v gives a spatial box of length v*T and the response sin(pi*v*T*rho)/(pi*v*T*rho)` |


### Part P11 — 2D AND 3D WINDOWS: SEPARABLE AND RADIAL  (leaves 447..471)


#### P11.C01 Separable Windows  (leaves 447..459, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 447 | `b76643bd` | `Rule` | `Separable construction` | `w2[m,n] = w_M[m]*w_N[n] with 1D windows per axis; the 2D window spectrum is W2[k,l] = W_M[k]*W_N[l]` |
| 448 | `b1065c5e` | `Rule` | `Periodic versus symmetric windows` | `spectral analysis uses the periodic ("DFT-even") window w[n] = f(2*pi*n/N) over n = 0..N-1; the symmetric window uses f over N-1 intervals and is meant for filter design` |
| 449 | `94874a12` | `Rule` | `Periodic Hann in 2D` | `w2[m,n] = (1/4)*(1 - cos(2*pi*m/M))*(1 - cos(2*pi*n/N)) has exactly nine nonzero DFT bins: M*N/4 at (0,0), -M*N/8 at (+-1,0) and (0,+-1), and M*N/16 at (+-1,+-1) (checked 8x6)` |
| 450 | `9cd77e87` | `Rule` | `Coherent gain of a separable window` | `mean(w2) = mean(w_M)*mean(w_N)` |
| 451 | `6781b22c` | `Rule` | `Equivalent noise bandwidth (ENBW) in bins` | `ENBW2 = M*N*sum(w2**2)/(sum(w2))**2 = ENBW_M*ENBW_N exactly (units bins squared; checked for Hann, Hamming, Blackman)` |
| 452 | `cb0e078f` | `Rule` | `2D ENBW values for large sizes` | `Hann 2.25 bins squared (1.5 per axis), Hamming (0.54 and 0.46 weights) 1.8573 (1.36283 per axis), Blackman (0.42, 0.5, 0.08) 2.9817 (1.72676 per axis), rectangular 1` |
| 453 | `d1c0dea6` | `Rule` | `Amplitude correction` | `divide the amplitude spectrum of a windowed image by sum(w2) to read a plane-wave amplitude at a bin centre; power-spectral-density normalisation divides by sum(w2**2)` |
| 454 | `9d873ff5` | `Rule` | `Axis-aligned leakage` | `for a separable window W2[k,0] = W_M[k]*sum(w_N), so leakage along the frequency axes equals the 1D window leakage; off-axis leakage is the product of the two 1D sidelobe levels` |
| 455 | `6c0c12a5` | `Rule` | `Cross artifact` | `an image multiplied by a rectangular window (no taper) has a spectral cross along both axes decaying like 1/abs(k) and 1/abs(l) from the border discontinuities; a tapered separable window suppresses the cross` |
| 456 | `1ba077b2` | `Rule` | `Tukey (tapered cosine) 2D window` | `the product of 1D Tukey windows with taper fractions alpha_1, alpha_2; keeps a flat centre (1 in the central (1-alpha_1)(1-alpha_2) fraction of the area) with cosine edges` |
| 457 | `3c12985d` | `Rule` | `Kaiser separable` | `w2 = w_beta1[m]*w_beta2[n] with I_0 windows; the sidelobe level is set per axis by beta` |
| 458 | `a816f022` | `Rule` | `Gaussian window separable and isotropic` | `exp(-(m**2 + n**2)/(2*s**2)) is simultaneously separable and radial (Maxwell's characterisation: a rotation-invariant separable function is a Gaussian)` |
| 459 | `b6873afa` | `Rule` | `Window correction for rectangular images` | `use different tapers per axis when the aspect ratio or the leakage requirement differs (for example no taper along an axis that is truly periodic)` |


#### P11.C02 Radial (Non-Separable) Windows  (leaves 460..467, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 460 | `4b948c7f` | `Rule` | `Radial window construction` | `w2[m,n] = w1(r/R) for r = sqrt(m**2 + n**2) <= R (centred coordinates) and 0 beyond, with w1 a 1D window defined on 0 <= t <= 1` |
| 461 | `ef80a731` | `Rule` | `Radial Hann` | `w2 = cos(pi*r/(2*R))**2 = (1 + cos(pi*r/R))/2 for r <= R` |
| 462 | `816cbc52` | `Rule` | `Radial Kaiser-Bessel` | `w2 = I_0(beta*sqrt(1 - (r/R)**2))/I_0(beta) for r <= R` |
| 463 | `036fe1ad` | `Rule` | `Radial windows are isotropic` | `the continuous 2D spectrum depends on the radius only (Hankel transform of order 0 of w1), and the sampled window has the symmetry of the square only` |
| 464 | `7ef595a2` | `Rule` | `Spectrum of the radial window versus separable window` | `the radial window has isotropic main-lobe width and sidelobes; the separable window has square main-lobe support and sidelobes elongated along the axes, so separable windows treat horizontal and diagonal edges differently` |
| 465 | `0a3b8ce1` | `Rule` | `Huang/McClellan construction` | `a 2D low-pass or window can be obtained from a 1D design by substituting cos(omega) with the 2D McClellan transform cos(theta) = (cos(omega_1) + cos(omega_2) + cos(omega_1)*cos(omega_2) - 1)/2 (McClellan 1973)` |
| 466 | `6f99c95b` | `Rule` | `Disc window as a rectangle limit` | `the circular disc window w2 = 1 for r <= R has the Airy-type spectrum R*J_1(2*pi*R*rho)/rho with first sidelobe at -17.6 dB, much worse than tapered windows` |
| 467 | `841d3527` | `Rule` | `Cost of windowing` | `2 multiplications per pixel for a separable window applied row then column, or one multiplication per pixel with a precomputed 2D window array` |


#### P11.C03 3D Windows  (leaves 468..471, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 468 | `eb709107` | `Rule` | `Separable 3D window` | `w3[a,b,c] = w_A[a]*w_B[b]*w_C[c] with spectrum W_A[k]*W_B[l]*W_C[j]; ENBW multiplies over the three axes (Hann: 3.375 bins cubed)` |
| 469 | `46041d69` | `Rule` | `Radial 3D window` | `w3 = w1(r/R) for r = sqrt(a**2 + b**2 + c**2) <= R, isotropic in the continuous limit` |
| 470 | `4d7afca8` | `Rule` | `Anisotropic voxel sizes` | `when the voxel spacing differs by axis (for example z spacing larger), the radial window must use physical distances sqrt((a*dx)**2 + (b*dy)**2 + (c*dz)**2) to remain isotropic` |
| 471 | `7cd38f3b` | `Rule` | `Windows for volume data` | `a 3D Hann or Tukey window on volumes reduces the cross-shaped (axis) and planar spectral leakage caused by boundary discontinuities in all three directions` |


### Part P12 — POLAR AND LOG-POLAR FOURIER REPRESENTATIONS, FOURIER-MELLIN  (leaves 472..498)


#### P12.C01 Rotation and Scaling in the Continuous and Discrete Setting  (leaves 472..487, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 472 | `4cfe5d00` | `Rule` | `Continuous rotation theorem` | `if g(x) = f(R_alpha x) with R_alpha an orthogonal 2x2 rotation then G(xi) = F(R_alpha xi): the spectrum rotates by the same angle about the origin` |
| 473 | `beed4de5` | `Rule` | `Continuous scaling theorem` | `if g(x) = f(a*x) with a > 0 then G(xi) = F(xi/a)/a**2 in 2D (F(xi/a)/abs(a)**d in d dimensions)` |
| 474 | `29f24f7c` | `Rule` | `Discrete lattice limitation` | `on Z**2 only the eight symmetries of the square map the sample grid to itself, so exact DFT rotation identities exist only for multiples of 90 degrees; every other angle needs interpolation and gives an approximate relation` |
| 475 | `36860399` | `Rule` | `Shift invariance of the magnitude` | `for a circular shift the magnitude abs(X[k,l]) is unchanged (shift theorem), the phase changes linearly` |
| 476 | `7ef1e293` | `Rule` | `Magnitude spectrum symmetry of real images` | `abs(X[k,l]) = abs(X[-k,-l]) for real x, so the magnitude spectrum determines a rotation only modulo 180 degrees` |
| 477 | `0b19e5c2` | `Rule` | `Rotation and scale to shifts` | `if g(x) = f(a*R_alpha*x) with a > 0 then abs(G)(r, theta) = abs(F)(r/a, theta + alpha)/a**2, so in the coordinates (log r, theta) the magnitude spectrum is shifted by (-log a, +alpha) up to the factor 1/a**2` |
| 478 | `0b7c2669` | `Rule` | `Fourier-Mellin transform` | `the Mellin transform in r and the Fourier series in theta; of the log-polar resampled magnitude it turns rotation and scaling into translations, which phase correlation measures` |
| 479 | `c715388c` | `Rule` | `Fourier-Mellin registration pipeline` | `(1) window, FFT2 both images; (2) high-pass emphasis of the magnitudes; (3) resample the magnitudes to log-polar coordinates; (4) phase-correlate the two log-polar arrays to find (log a, alpha); (5) undo rotation and scale on one image; (6) phase-correlate for translation (De Castro and Morandi 1987; Reddy and Chatterji 1996)` |
| 480 | `3cacdff0` | `Rule` | `Rotation ambiguity` | `the log-polar array of the magnitude spectrum of real images is periodic in theta with period 180 degrees (not 360), so alpha and alpha + 180 degrees both fit; resolve by trying both and keeping the better translation correlation peak` |
| 481 | `a7a04e1e` | `Rule` | `Scale range` | `the log-polar radius axis covers r_min to r_max (in bins); scale factors outside the ratio r_max/r_min cannot be recovered and a scale of a loses a fraction of the spectrum disc that falls outside the sampled radial range` |
| 482 | `30f0db2e` | `Rule` | `High-pass emphasis filter (Reddy and Chatterji 1996)` | `H(xi, eta) = (1 - cos(xi)*cos(eta))*(2 - cos(xi)*cos(eta)) with xi, eta in -pi/2..pi/2, applied to the magnitudes before the log-polar resampling to suppress the dominant low-frequency energy` |
| 483 | `bc36dbe9` | `Rule` | `Log-polar sampling relation` | `points r_i = r_0*exp(i*d_rho) and theta_j = j*d_theta; a rotation by alpha = q*d_theta is an exactly cyclic shift by q rows, a scaling by exp(p*d_rho) is a shift by p columns` |
| 484 | `50341ea6` | `Rule` | `Resolution of log-polar estimation` | `the angular resolution is d_theta = 2*pi/N_theta (or pi/N_theta for the half-plane magnitude) and the scale resolution exp(d_rho) - 1; subpixel peak estimation improves both` |
| 485 | `5426f1cd` | `Rule` | `Aliasing in log-polar resampling` | `the radial sampling is dense at low r and sparse at high r, so high spatial frequencies are undersampled; low-pass filtering before resampling or oversampling of the polar grid prevents aliasing` |
| 486 | `ac6b6649` | `Rule` | `Interpolation error` | `bilinear interpolation of the magnitude to the polar grid gives a systematic low-pass error; bicubic or interpolation by the DFT (chirp-z) reduces it` |
| 487 | `1ff898e3` | `Rule` | `Translation invariance of the Fourier-Mellin invariant descriptor` | `the magnitude is shift invariant, so the log-polar magnitude changes only by shifts under rotation and scale: the descriptor is invariant (up to the stated shifts) to similarity transforms` |


#### P12.C02 Polar and Pseudo-Polar FFT  (leaves 488..498, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 488 | `df33e04b` | `Rule` | `Polar DFT` | `X_pol[r, theta] = sum_(m,n) x[m,n]*e**(-2*pi*i*r*(m*cos(theta) + n*sin(theta))/N) evaluated at polar samples (r_j, theta_l); it needs non-uniform frequency sampling and is computed by the type-2 NUFFT in O(N**2*log N + number of samples * w**2)` |
| 489 | `9a34c8df` | `Rule` | `Direct polar DFT cost` | `O(N**2) per sample, O(N**4) for N**2 samples; with a NUFFT it is O(N**2*log N)` |
| 490 | `2b2c7706` | `Rule` | `Pseudo-polar grid` | `concentric squares and equispaced slopes instead of concentric circles and equispaced angles; the pseudo-polar FFT is exact for its grid and invertible (Averbuch, Coifman, Donoho, Elad and Israeli 2006); it uses the fractional (chirp-z) FFT on each line` |
| 491 | `759598f3` | `Rule` | `Pseudo-polar sample count` | `2*(N+1)*(2*N+1) samples, about 4*N**2 (two direction families, each with N+1 slopes and 2N+1 points per line; the origin is counted in both), a fourfold oversampling of an NxN image` |
| 492 | `c5229314` | `Rule` | `Fractional DFT (chirp-z form)` | `X_alpha[k] = sum_(n=0..N-1) x[n]*exp(-2*pi*i*alpha*n*k) for real alpha is computed in O(N*log N) via the identity n*k = (n**2 + k**2 - (k-n)**2)/2, i.e. X_alpha[k] = c_k*sum_n (x[n]*c_n)*conj(c_(k-n)) with c_t = exp(-i*pi*alpha*t**2) (Bailey and Swarztrauber 1991; verified numerically for alpha = 0.37)` |
| 493 | `c478dc2f` | `Rule` | `Slant-stack (Radon) relation` | `the pseudo-polar FFT lines are the DFT-slices of the discrete projections along rational slopes (see the Fourier-slice part below)` |
| 494 | `7eb799f9` | `Rule` | `Angular DFT in polar coordinates` | `for a function sampled uniformly in theta, the DFT along theta gives circular harmonics, and a rotation by alpha multiplies harmonic number q by e**(-i*q*alpha) (exact for rotations by multiples of the angular spacing)` |
| 495 | `861634f8` | `Rule` | `Polar resampling by interpolation` | `resample the centred 2D DFT magnitude by bilinear or cubic interpolation in the plane; simpler and cheaper than a NUFFT but with interpolation error` |
| 496 | `8de91e5f` | `Rule` | `Discrete rotation by shears` | `a rotation equals three 1D shears (Paeth 1986), each shear performed row by row as a 1D fractional shift using the DFT shift theorem; the result is a trigonometric-interpolation rotation without a second spatial interpolation` |
| 497 | `096d4521` | `Rule` | `Wrap-around in shear rotation` | `the rows of a sheared image are shifted by increasing amounts and wrap around circularly, so the image must be zero padded to the size of the rotated bounding box to avoid wrap-around` |
| 498 | `6bb4ea06` | `Rule` | `Anisotropic scaling in the log-polar domain` | `a scaling with different factors on the axes is not a translation in log-polar coordinates, it distorts the polar array (non-similarity transforms need other representations)` |


### Part P13 — PHASE CORRELATION: EXACT STATEMENTS AND ESTIMATORS  (leaves 499..530)


#### P13.C01 Definition and Exact Peak Statements  (leaves 499..513, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 499 | `5663858c` | `Rule` | `Cross-power spectrum` | `R[k,l] = G_a[k,l]*conj(G_b[k,l])/abs(G_a[k,l]*conj(G_b[k,l])) for nonzero denominators, taken as 0 or regularised where the denominator vanishes` |
| 500 | `4f66ee97` | `Rule` | `Phase correlation surface` | `r = IDFT2(R), real part taken for real images` |
| 501 | `3c3bc815` | `Rule` | `Exact peak theorem (circular shift)` | `if g_b[m,n] = g_a[(m-dm) mod M, (n-dn) mod N] and G_a is nowhere zero then R[k,l] = e**(2*pi*i*(dm*k/M + dn*l/N)) and r = delta[m + dm, n + dn], a single unit peak at (-dm mod M, -dn mod N) (verified on 8x8, 6x10, 5x7)` |
| 502 | `b58eb8eb` | `Rule` | `Sign convention` | `with R = G_b*conj(G_a)/abs(...) (second image conjugating the first) the peak is at (+dm, +dn); with R = G_a*conj(G_b)/abs(...) at (-dm, -dn) mod (M, N); both conventions appear in practice` |
| 503 | `581554c1` | `Rule` | `Peak height` | `exactly 1 for a circular shift of an image with no zero in its spectrum; independent of the image content and of the shift (verified)` |
| 504 | `4659ae15` | `Rule` | `Zeros in the spectrum` | `if G_a[k,l] = 0 for some bins the corresponding R entries are undefined; defining them as 0 reduces the peak height to (number of nonzero bins)/(M*N) while the peak stays at the same place` |
| 505 | `b2f73ab9` | `Rule` | `All other entries vanish` | `r[m,n] = 0 away from the peak for an exact circular shift and nonvanishing spectrum` |
| 506 | `6fc80903` | `Rule` | `Linear (non-circular) shifts` | `for a shift of an image with finite support the peak height is approximately the overlap fraction (Kuglin and Hines 1975); the peak stays at the right place but sidelobes appear because the shift is not circular` |
| 507 | `04834ab6` | `Rule` | `Standard cross-correlation versus phase correlation` | `ordinary cross-correlation IDFT2(conj(G_a)*G_b) has a peak shaped by the autocorrelation of the image (broad for smooth images); phase correlation whitens the spectrum and gives a narrow peak` |
| 508 | `fbcd3065` | `Rule` | `Brightness and contrast` | `g_b = c*g_a + b0 with c > 0 leaves R unchanged at every non-DC bin (only the DC phase changes), so setting R[0,0] to 0 makes the phase-correlation surface independent of b0 and c` |
| 509 | `1f2ecf71` | `Rule` | `Noise` | `additive noise lowers the peak height and raises the sidelobe floor; there is no exact closed form, the peak height is approximately the fraction of spectrum bins whose signal-to-noise ratio is above one` |
| 510 | `040b08b1` | `Rule` | `Windowing before the transform` | `apply a taper (Hann or Tukey) to remove the cross from boundary discontinuities, otherwise the dominant peak is at zero shift and the true peak is lowered` |
| 511 | `baef5c73` | `Rule` | `Regularised phase correlation` | `R = G_a*conj(G_b)/(abs(G_a*conj(G_b)) + eps) with eps small compared with the typical spectrum modulus, avoiding division by zero and downweighting noise-dominated bins` |
| 512 | `fc82b000` | `Rule` | `Band-limited phase correlation` | `use only low-frequency bins (a central window of the spectrum) when the high frequencies are noise-dominated; the peak broadens to the Dirichlet kernel of the retained band` |
| 513 | `d32ad734` | `Rule` | `Generalised cross-correlation weightings (GCC family from time-delay estimation)` | `PHAT (this method), Roth, SCOT, ML/Hannan-Thomson differ by the weight on the cross-spectrum; PHAT corresponds to R = cross-spectrum divided by its modulus` |


#### P13.C02 Subpixel Estimators  (leaves 514..530, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 514 | `a799344b` | `Rule` | `Fractional shift model` | `for a (non-integer) shift of band-limited periodic data the peak is a Dirichlet kernel; in 1D with N points and shift delta the surface is r[m] = (1/N)*sum_(k=0..N-1) exp(2*pi*i*k*(m - delta)/N) = e**(i*pi*(N-1)*(m-delta)/N)*sin(pi*(m-delta))/(N*sin(pi*(m-delta)/N)) (verified, N = 32, delta = 0.37)` |
| 515 | `201de99e` | `Rule` | `Separability` | `for a separable shift model the 2D surface is the product of two 1D Dirichlet kernels, so the two axes can be estimated independently once the integer peak is known` |
| 516 | `2e2caf4a` | `Rule` | `Exact magnitude-ratio estimator` | `with rho = abs(r[1])/abs(r[0]) (peak at m = 0 and true offset delta in (0,1)) the offset is delta = (N/pi)*arctan(rho*sin(pi/N)/(1 + rho*cos(pi/N))), exact for the pure Dirichlet model (verified to 1e-12)` |
| 517 | `b74fcf0b` | `Rule` | `Foroosh-Zerubia-Berthod estimator` | `delta is approximately abs(r[1])/(abs(r[0]) + abs(r[1])) (large-N limit of the exact estimator above; value 0.3701 for delta = 0.37, N = 32); the sign choice picks the larger neighbour` |
| 518 | `80b381e7` | `Rule` | `Parabolic fit` | `fit a parabola to the three samples around the peak and take the vertex; for a Dirichlet-shaped peak with N = 64 this has a systematic bias up to about 0.23 pixel (true offset 0.35 pixel from the peak) and zero bias at offsets 0 and 0.5 (pixel locking; computed numerically)` |
| 519 | `cabf6688` | `Rule` | `Pixel locking` | `estimators that interpolate the correlation peak with a low-order model bias the estimate towards integer pixels (or half pixels); the bias is an odd periodic function of the true fractional offset` |
| 520 | `019a6515` | `Rule` | `Centroid estimator` | `the centre of mass of a 3x3 or 5x5 window around the peak; biased similarly and sensitive to the baseline` |
| 521 | `fb0d8ade` | `Rule` | `Gaussian fit (three-point log fit)` | `vertex of a parabola fit to the logarithm of the three samples; exact for Gaussian-shaped peaks, biased for sinc-shaped ones` |
| 522 | `e5b017f1` | `Rule` | `Upsampled DFT cross-correlation (Guizar-Sicairos, Thurman and Fienup 2008)` | `after a coarse integer estimate compute the cross-correlation on a fine grid in a small neighbourhood by a matrix-multiply DFT instead of zero padding the whole spectrum; cost O(n_out*M*N + n_out**2*N) for an n_out x n_out output window instead of O(kappa**2*M*N*log(kappa*M*N)) for zero-padding by an upsampling factor kappa` |
| 523 | `79d13264` | `Rule` | `Stone's phase-slope method (2001)` | `estimate the shift from the linear phase of R[k,l] over a low-frequency region by a weighted least-squares plane fit; no inverse transform needed` |
| 524 | `33e86997` | `Rule` | `Plane-fit estimator` | `arg(R[k,l]) = 2*pi*(dm*k/M + dn*l/N) mod 2*pi; fit dm, dn by unwrapping and linear regression, with weights equal to the cross-power magnitude` |
| 525 | `a1769e3d` | `Rule` | `Spectral-domain shift refinement` | `maximise the real part of sum_(k,l) R[k,l]*e**(-2*pi*i*(u*k/M + v*l/N)) over real (u,v) starting at the integer peak, a nonlinear least-squares problem with analytic gradient` |
| 526 | `a564483e` | `Rule` | `Zero padding before the transform` | `padding to 2M x 2N doubles the sampling of the correlation peak (interpolation by the Dirichlet kernel) at 4 times the cost` |
| 527 | `19932d4b` | `Rule` | `Matching images of different size` | `pad both to a common size at least the sum of the sizes when the shift can be large and linear overlap is desired` |
| 528 | `3c8d7e1e` | `Rule` | `Phase correlation of rotated and scaled pairs` | `first estimate rotation and scale with log-polar Fourier-Mellin phase correlation (above), then translation with phase correlation` |
| 529 | `25d6885b` | `Rule` | `3D phase correlation` | `R = G_a*conj(G_b)/abs(...) with the 3D DFT, peak at the 3D shift, same exact-peak theorem; cost 3 FFT3 (or 2 with a precomputed template)` |
| 530 | `0e2adfed` | `Rule` | `Hyperplane (nD) generalisation` | `the exact peak theorem holds in every dimension d for circular shifts and nowhere zero spectra` |


### Part P14 — FREQUENCY-DOMAIN FILTERING: EXACT FORMULAS  (leaves 531..604)


#### P14.C01 Implementation Rules  (leaves 531..540, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 531 | `5daa910f` | `Rule` | `Filtering identity` | `y = IDFT2(H .* DFT2(x)) equals the circular convolution of x with h = IDFT2(H); the filtered image is exactly real when H has Hermitian symmetry H[-k,-l] = conj(H[k,l])` |
| 532 | `6830e64d` | `Rule` | `Centred distance` | `with fftshifted coordinates D(k,l) = sqrt((k - M/2)**2 + (l - N/2)**2) (Gonzalez and Woods centring) or, in unshifted DFT indexing with signed indices, D(k,l) = sqrt(k~**2 + l~**2) with k~ in -M/2..M/2-1; the DC bin is at distance 0` |
| 533 | `b62f3ed5` | `Rule` | `Real kernel condition` | `a real-symmetric radial H gives a real kernel h that is real and symmetric (zero phase)` |
| 534 | `1cb3a02c` | `Rule` | `Zero-phase property` | `a filter with real nonnegative H changes the amplitudes only and leaves the phase of each frequency component unchanged` |
| 535 | `cfb1d310` | `Rule` | `Padding rule` | `to avoid wrap-around when applying a spatial-support-limited kernel to an image, pad the image and the kernel to at least (M+P-1) x (N+Q-1); applying a frequency-defined H of the same size as the unpadded image convolves with a wrapped kernel of full support` |
| 536 | `d22df443` | `Rule` | `Gonzalez-Woods padding of frequency filters` | `pad the image to P = 2M, Q = 2N, build H of size P x Q, multiply, inverse transform and crop the top-left M x N region; the kernel of a sharp H extends over the whole padded array and still wraps` |
| 537 | `2bf74be2` | `Rule` | `Frequency sampling design` | `sample the desired response H_d on the DFT grid, h = IDFT2(H_d), multiply h by a 2D window, then use the windowed h as a FIR kernel; the achieved response interpolates H_d at the DFT grid points exactly only for the unwindowed h` |
| 538 | `5db17e91` | `Rule` | `McClellan transformation design` | `a 2D zero-phase FIR filter is obtained from a 1D zero-phase prototype A(w) = sum_n a_n*cos(n*w) by substituting cos(w) with F(w1,w2) = (cos(w1) + cos(w2) + cos(w1)*cos(w2) - 1)/2, which keeps the prototype response along the contours of F` |
| 539 | `90034898` | `Rule` | `Isotropy on the DFT grid` | `radial H sampled on a rectangular grid is isotropic only up to the grid symmetry; deviation along diagonals appears at high frequencies` |
| 540 | `c7e4c6c9` | `Rule` | `Centred multiplication by (-1)**(m+n)` | `for even sizes, multiplying the image by (-1)**(m+n) before the transform centres the spectrum without an fftshift of the output` |


#### P14.C02 Low-Pass Filters (D = distance from DC, D0 = cutoff, D0 > 0)  (leaves 541..552, 12 leaves)

| ord | key | kind | expression | transfer function H(D) |
|---:|:---|:---|:---|:---|
| | | | **Ideal and Butterworth low-pass** | |
| 541 | `f4a2fd12` | `Row` | `Ideal low-pass` | `H = 1 for D <= D0 and 0 for D > D0 (spatial kernel is a Bessel-type ringing kernel, not separable on circular support)` |
| 542 | `e54126f4` | `Row` | `Ideal rectangular low-pass (separable)` | `H = 1 for abs(k~) <= a and abs(l~) <= b, spatial kernel the product of Dirichlet kernels (verified), ringing with Gibbs overshoot about 8.95 percent of the jump per axis` |
| 543 | `3515d5ae` | `Row` | `Butterworth low-pass of order n` | `H = 1/(1 + (D/D0)**(2*n)), half amplitude at D = D0` |
| 544 | `5f96764a` | `Row` | `Butterworth at the cutoff` | `H(D0) = 1/2 for every order n in this form (the electrical-engineering form 1/sqrt(1 + (D/D0)**(2*n)) has amplitude 1/sqrt(2), the -3 dB point, at D0)` |
| 545 | `0205f85d` | `Row` | `Butterworth order n = 1` | `H = 1/(1 + (D/D0)**2); in the continuous limit its spatial kernel is the positive Bessel-potential kernel 2*pi*D0**2*K_0(2*pi*D0*r), so there is no ringing` |
| 546 | `3ef653b6` | `Row` | `Gaussian low-pass` | `H = exp(-D**2/(2*D0**2)), D0 the standard deviation in frequency; H(D0) = exp(-1/2) = 0.6065` |
| 547 | `de848190` | `Row` | `Gaussian with half-amplitude convention` | `H = exp(-ln(2)*(D/D0)**2) gives exactly 1/2 at D = D0` |
| 548 | `74a0181f` | `Row` | `Gaussian low-pass spatial kernel` | `h = (2*pi*D0**2)*exp(-2*pi**2*D0**2*r**2) (continuous), with spatial standard deviation 1/(2*pi*D0): width trades inversely` |
| 549 | `22d0d231` | `Row` | `Trapezoidal / raised-cosine low-pass` | `H = 1 for D <= D1, (1 + cos(pi*(D - D1)/(D2 - D1)))/2 for D1 < D < D2, 0 beyond: smooth transition without ringing from a sharp edge` |
| 550 | `8beb3d78` | `Row` | `Exponential low-pass` | `H = exp(-(D/D0)**n) (n = 1 gives a Lorentzian-like spatial kernel with heavy tails)` |
| | | | **Relations** | |
| 551 | `2d298bec` | `Row` | `Cascade of Gaussians` | `H_1*H_2 is Gaussian with D0 = D0_1*D0_2/sqrt(D0_1**2 + D0_2**2)` |
| 552 | `cef21e24` | `Row` | `Low-pass in space versus frequency` | `narrower frequency support gives wider spatial kernel; the product of widths is bounded below by the uncertainty relation` |


#### P14.C03 High-Pass, Band and Notch Filters  (leaves 553..570, 18 leaves)

| ord | key | kind | expression | transfer function |
|---:|:---|:---|:---|:---|
| | | | **High-pass** | |
| 553 | `24a04448` | `Row` | `Ideal high-pass` | `H_hp = 1 - H_lp: 0 for D <= D0 and 1 for D > D0` |
| 554 | `54d99f42` | `Row` | `Butterworth high-pass of order n` | `H = 1/(1 + (D0/D)**(2*n)) for D > 0 and H(0) = 0` |
| 555 | `6dc67f44` | `Row` | `Gaussian high-pass` | `H = 1 - exp(-D**2/(2*D0**2))` |
| 556 | `056e1cc6` | `Row` | `High-pass complementarity` | `H_hp = 1 - H_lp makes the low-pass and high-pass outputs sum to the input exactly (y_lp + y_hp = x)` |
| 557 | `2aa2fc67` | `Row` | `Laplacian in frequency (continuous)` | `H = -4*pi**2*(u**2 + v**2) = -4*pi**2*D**2; on the grid use the exact discrete multiplier 2*cos(theta) + 2*cos(phi) - 4 (see the kernel tables)` |
| 558 | `1f2e3644` | `Row` | `High-frequency emphasis` | `H = a + b*H_hp with a >= 0 and b > a` |
| | | | **Band and notch** | |
| 559 | `69db2567` | `Row` | `Ideal band-reject` | `H = 0 for D0 - W/2 <= D <= D0 + W/2 and 1 otherwise (center D0, width W)` |
| 560 | `fdca110d` | `Row` | `Butterworth band-reject of order n` | `H = 1/(1 + (D*W/(D**2 - D0**2))**(2*n)), equals 0 at D = D0 (for D = D0 the ratio diverges)` |
| 561 | `748722c3` | `Row` | `Gaussian band-reject` | `H = 1 - exp(-((D**2 - D0**2)/(D*W))**2)` |
| 562 | `ce599ee4` | `Row` | `Band-pass` | `H_bp = 1 - H_br (complement of the band-reject filter of the same parameters)` |
| 563 | `10783a8c` | `Row` | `Notch reject filter` | `H = product over k = 1..Q of H_k(D_k)*H_(-k)(D_(-k)) with H_k a high-pass centred at the notch (u_k, v_k) and H_(-k) at the symmetric notch (-u_k, -v_k); symmetry keeps the output real` |
| 564 | `cb25600c` | `Row` | `Notch pass` | `H_np = 1 - H_nr` |
| 565 | `d8e943d1` | `Row` | `Butterworth notch pair` | `H_k = 1/(1 + (D0/D_k)**(2*n)) with D_k = sqrt((u - u_k)**2 + (v - v_k)**2) measured from the shifted centre` |
| 566 | `a5c21050` | `Row` | `Use for periodic noise` | `a periodic interference pattern appears as symmetric spike pairs in the spectrum; notch-rejecting them removes the interference with minimal damage to the image` |
| 567 | `4ab73276` | `Row` | `Directional filters` | `H(theta) = cos(theta - theta0)**(2*n) in angle (steerable), combined with a radial band-pass for oriented band-pass filters (log-Gabor filters in the Fourier domain: H = exp(-(ln(D/D0))**2/(2*(ln(sigma))**2)) times an angular Gaussian)` |
| 568 | `74ed2357` | `Row` | `Log-Gabor radial response` | `G(D) = exp(-(ln(D/D0))**2/(2*(ln(sigma_D))**2)), zero at D = 0 (no DC component), Gaussian on a logarithmic frequency axis (Field 1987)` |
| 569 | `e6fedc5a` | `Row` | `Gabor filter in the frequency domain` | `a Gaussian centred at the carrier (u0,v0) with covariance inverse to the spatial envelope; the spatial filter is the Gaussian times a complex plane wave` |
| 570 | `c0ced1b4` | `Row` | `Sector and fan filters` | `a binary or smoothly tapered angular wedge H(theta) in the frequency plane (fan filter bank)` |


#### P14.C04 Homomorphic and Nonlinear-in-Log Filtering  (leaves 571..576, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 571 | `52eef25e` | `Rule` | `Illumination-reflectance model` | `f(x,y) = i(x,y)*r(x,y) with slowly varying illumination i and rapidly varying reflectance r; ln f = ln i + ln r` |
| 572 | `8fbb1e94` | `Rule` | `Homomorphic filter` | `apply the DFT to ln(f), multiply by H and invert, then exponentiate: g = exp(IDFT2(H .* DFT2(ln f)))` |
| 573 | `af909b20` | `Rule` | `Gaussian homomorphic transfer function` | `H(D) = (gamma_H - gamma_L)*(1 - exp(-c*D**2/D0**2)) + gamma_L with gamma_L < 1 (attenuates illumination) and gamma_H > 1 (amplifies reflectance), c controls the transition steepness (Gonzalez and Woods)` |
| 574 | `536e6bbd` | `Rule` | `Homomorphic gain limits` | `H(0) = gamma_L and H(infinity) = gamma_H` |
| 575 | `2b67537f` | `Rule` | `Handling zeros` | `use ln(1 + f) or ln(f + eps) to avoid ln(0); the exponentiation then needs the matching inverse` |
| 576 | `f2fac89e` | `Rule` | `Why it works` | `multiplicative illumination becomes additive in the log domain and is separated by frequency (low versus high)` |


#### P14.C05 Wiener, Inverse and Constrained Filters (Exact Formulas)  (leaves 577..592, 16 leaves)

| ord | key | kind | expression | formula |
|---:|:---|:---|:---|:---|
| | | | **Linear restoration filters** | |
| 577 | `6e463a22` | `Row` | `Observation model` | `y = h ** x + n with circular blur h and noise n; Y[k,l] = H[k,l]*X[k,l] + N[k,l]` |
| 578 | `fa14c76d` | `Row` | `Inverse filter` | `G[k,l] = 1/H[k,l]; estimate X_hat = Y/H = X + N/H; the noise power gain per bin is 1/abs(H)**2, unbounded where H is small` |
| 579 | `8786267b` | `Row` | `Pseudo-inverse (truncated inverse)` | `G = 1/H where abs(H) >= tau and 0 elsewhere (truncated singular value decomposition in the Fourier basis)` |
| 580 | `724ff427` | `Row` | `Wiener filter` | `G[k,l] = conj(H[k,l])*S_x[k,l]/(abs(H[k,l])**2*S_x[k,l] + S_n[k,l]) = conj(H)/(abs(H)**2 + S_n/S_x)` |
| 581 | `2f5848db` | `Row` | `Wiener with constant noise-to-signal ratio` | `G = conj(H)/(abs(H)**2 + K), K = S_n/S_x` |
| 582 | `153b4dd9` | `Row` | `Wiener mean squared error per bin` | `E abs(X - G*Y)**2 = S_x*S_n/(abs(H)**2*S_x + S_n) (the minimum over all linear filters; checked)` |
| 583 | `1a3c5db5` | `Row` | `Wiener limits` | `G -> 1/H where abs(H)**2*S_x >> S_n; G -> conj(H)*S_x/S_n (a matched filter) where abs(H)**2*S_x << S_n` |
| 584 | `a50928fb` | `Row` | `Parametric Wiener` | `G = conj(H)/(abs(H)**2 + gamma*K) with gamma = 1 giving the Wiener filter and gamma = 0 the inverse filter` |
| 585 | `d2df29e7` | `Row` | `Constrained least squares (CLS)` | `G = conj(H)/(abs(H)**2 + gamma*abs(P)**2) with P the DFT of the Laplacian kernel [[0,-1,0],[-1,4,-1],[0,-1,0]], P[k,l] = 4 - 2*cos(theta) - 2*cos(phi) (checked); gamma chosen so that \|\|y - h ** x_hat\|\|**2 = \|\|n\|\|**2 (discrepancy principle)` |
| 586 | `59e23434` | `Row` | `Tikhonov regularisation` | `G = conj(H)/(abs(H)**2 + gamma) minimises \|\|y - h ** x\|\|**2 + gamma*\|\|x\|\|**2` |
| 587 | `4c682135` | `Row` | `Geometric mean filter` | `G = (conj(H)/abs(H)**2)**alpha*(conj(H)/(abs(H)**2 + K))**(1 - alpha) with 0 <= alpha <= 1 (alpha = 1 inverse, alpha = 0 Wiener)` |
| 588 | `7019cb11` | `Row` | `Matched filter` | `G = conj(H) (maximises output signal-to-noise ratio for a known signal in white noise)` |
| 589 | `2eae49d6` | `Row` | `Power spectrum estimation of the signal` | `S_x is unknown in practice; estimates use S_x ~ abs(Y)**2 - S_n, a smooth spectral model such as 1/(1 + (D/D0)**p), or a constant K tuned by hand` |
| 590 | `69a3ddb1` | `Row` | `Autocorrelation matching` | `the Wiener filter uses the true autocorrelation of x (via S_x = DFT2(r_xx)) and of n; the formula assumes wide-sense stationarity and circular boundary` |
| 591 | `2db96380` | `Row` | `Spatial kernel of the Wiener filter` | `IDFT2(G): with the DFT grid it is a circular kernel and wraps; boundary behaviour requires padding` |
| 592 | `aba62ba8` | `Row` | `Output of a filter bank` | `y = sum_j h_j ** x_j: in the frequency domain Y = sum H_j X_j, one multiply-add per bin per channel` |


#### P14.C06 Frequency-Domain Properties of Filters  (leaves 593..604, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 593 | `ae80040a` | `Rule` | `Gain at DC` | `H[0,0] = sum of the kernel taps; unit DC gain preserves the mean` |
| 594 | `2c00ef93` | `Rule` | `Group delay of a linear-phase kernel` | `a symmetric kernel of odd support (2a+1)x(2b+1) centred at (a,b) has the linear phase e**(-i*(a*theta + b*phi)) after shifting; zero-phase after centring` |
| 595 | `3a111025` | `Rule` | `Separable filter response` | `H[k,l] = H_1[k]*H_2[l] for h = p*q**T` |
| 596 | `3ace0bf5` | `Rule` | `Cascade` | `H = H_1*H_2 for the cascade of two filters, order independent` |
| 597 | `65c6c14d` | `Rule` | `Parallel sum` | `H = H_1 + H_2` |
| 598 | `f19d48b4` | `Rule` | `Gain of a real filter at the Nyquist lines` | `H[M/2,l] is real for real symmetric kernels` |
| 599 | `04b2da4a` | `Rule` | `Energy gain of white noise` | `the output variance of white noise of variance s**2 filtered by h is s**2*sum(h**2) = s**2*(1/(M*N))*sum abs(H)**2 (Parseval)` |
| 600 | `f33f998c` | `Rule` | `Noise equivalent bandwidth of a filter` | `(sum abs(H)**2)/(M*N*max abs(H)**2) as a fraction of the bandwidth` |
| 601 | `5b50765f` | `Rule` | `Image Laplacian pyramids and band decomposition` | `successive low-pass filters (Gaussian cascade) and differences give band-pass images; each level has an exact frequency response equal to the difference of Gaussian transfer functions (difference of Gaussians, DoG: exp(-2*pi**2*s1**2*rho**2) - exp(-2*pi**2*s2**2*rho**2))` |
| 602 | `973c575e` | `Rule` | `Difference of Gaussians response` | `DoG(rho) = exp(-2*pi**2*s1**2*rho**2) - exp(-2*pi**2*s2**2*rho**2), a band-pass with peak at rho = sqrt(ln(s2**2/s1**2)/(2*pi**2*(s2**2 - s1**2))) for s2 > s1` |
| 603 | `8c14656f` | `Rule` | `Laplacian of Gaussian response` | `LoG(rho) = -4*pi**2*rho**2*exp(-2*pi**2*s**2*rho**2) (continuous), peak magnitude at rho = 1/(sqrt(2)*pi*s)` |
| 604 | `22edc932` | `Rule` | `Canny/Gaussian derivative filters` | `the first derivative of a Gaussian along an axis has the response i*2*pi*u*exp(-2*pi**2*s**2*rho**2) (continuous)` |


### Part P15 — DECONVOLUTION AND REGULARISATION  (leaves 605..628)


#### P15.C01 Direct Fourier Deconvolution  (leaves 605..621, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 605 | `f5832b99` | `Rule` | `Ill-posedness` | `dividing by H amplifies noise at frequencies where abs(H) is small; the condition number of the blur operator is max abs(H)/min abs(H) (infinite when some H vanishes)` |
| 606 | `c261192e` | `Rule` | `Zeros of blur kernels` | `the box blur of L taps has zeros at l = N*j/L (j integer, l != 0 mod N) when L divides N; Gaussian blur never vanishes but decays exponentially, giving an effectively unbounded condition number` |
| 607 | `c30456e7` | `Rule` | `Noise amplification of the inverse filter` | `the mean squared error of X_hat = Y/H is sum_(k,l) S_n/abs(H)**2 /(M*N) per pixel` |
| 608 | `79113022` | `Rule` | `Regularised inverse` | `replace 1/H by conj(H)/(abs(H)**2 + gamma) (Tikhonov); bias-variance trade-off with gamma` |
| 609 | `b68eae7c` | `Rule` | `L-curve and discrepancy principles` | `choose gamma at the corner of the curve (log residual norm versus log solution norm) or such that the residual norm equals the noise norm` |
| 610 | `198b9b8b` | `Rule` | `Generalised cross-validation (GCV) in the Fourier basis` | `minimise (1/(M*N))*sum abs(gamma*Y/(abs(H)**2 + gamma))**2 / ((1/(M*N))*sum gamma/(abs(H)**2 + gamma))**2 over gamma; all sums are over the DFT bins (cost O(M*N) per candidate gamma after one FFT2)` |
| 611 | `28f38631` | `Rule` | `Filter factors` | `every linear regulariser has the form X_hat = phi[k,l]*Y/H with filter factor phi[k,l]: Tikhonov phi = abs(H)**2/(abs(H)**2 + gamma), truncated inverse phi = indicator(abs(H) >= tau), Wiener phi = abs(H)**2/(abs(H)**2 + S_n/S_x)` |
| 612 | `7b703484` | `Rule` | `Landweber iteration` | `x_(j+1) = x_j + tau*h~ ** (y - h ** x_j) with h~[m,n] = h[-m,-n]; in the DFT domain X_j = (1 - (1 - tau*abs(H)**2)**j)*Y/H (exact; checked), convergent for 0 < tau < 2/max abs(H)**2, filter factor phi_j = 1 - (1 - tau*abs(H)**2)**j` |
| 613 | `a7bf9db5` | `Rule` | `Early stopping as regularisation` | `the iteration count j plays the role of the regularisation parameter; phi_j approximates the truncated inverse for large tau*abs(H)**2*j and 0 for small` |
| 614 | `3bebb166` | `Rule` | `Van Cittert iteration` | `x_(j+1) = x_j + (y - h ** x_j), the Landweber iteration with tau = 1 and h~ = delta (convergent in a bin when abs(1 - H) < 1)` |
| 615 | `27806cb9` | `Rule` | `Richardson-Lucy iteration (Poisson noise)` | `x_(j+1) = x_j * (h~ ** (y/(h ** x_j))) with the elementwise product and quotient, all convolutions by FFT2; preserves positivity and the total flux sum(x) when sum(h) = 1 (checked for random positive data); converges to the maximum-likelihood estimate and amplifies noise with iteration count` |
| 616 | `86d3ddfb` | `Rule` | `Accelerated Richardson-Lucy` | `Biggs-Andrews vector extrapolation x + alpha_j*(x_j - x_(j-1)) accelerates convergence by a factor of several; ringing and noise amplification rise with the number of iterations` |
| 617 | `a5c8a90a` | `Rule` | `Total-variation deconvolution by ADMM` | `with periodic boundaries the x-update is diagonal in the DFT basis: X = (conj(H)*Y + rho*(conj(Dx)*Bx + conj(Dy)*By))/(abs(H)**2 + rho*(abs(Dx)**2 + abs(Dy)**2)) with Dx, Dy the difference multipliers 1 - W_M**k and 1 - W_N**l and Bx, By the DFTs of the auxiliary variable minus the multiplier; cost about one FFT2 pair per iteration` |
| 618 | `217c0d52` | `Rule` | `Split-Bregman and half-quadratic splitting (Wang, Yang, Yin, Zhang 2008)` | `alternate a pointwise shrinkage (for TV or an l1 prior) with a Fourier-domain quadratic solve of the form IDFT2( (conj(H)*Y + beta*FFT2(w)) / (abs(H)**2 + beta) ); the cost per iteration is two FFT2` |
| 619 | `fe9078d7` | `Rule` | `Blind deconvolution` | `alternate between estimating x given h and h given x (bilinear problem); the Fourier-domain updates are the regularised inverse filter above; ambiguities: scale (h*c, x/c) and shift` |
| 620 | `fc124beb` | `Rule` | `Total least squares and noisy kernels` | `when H itself is uncertain, the filter conj(H)/(abs(H)**2 + gamma) can be replaced by a regularised total-least-squares solution; no closed form beyond the case of uniform perturbations` |
| 621 | `bbc1b253` | `Rule` | `Fourier deconvolution with bandlimited objects` | `if x is band-limited to a region where abs(H) > 0, X_hat = Y/H on that region is stable and exact in the noise-free case (inverse filter restricted to the support, an ideal super-resolution-free limit)` |


#### P15.C02 Boundary Conditions for Deconvolution  (leaves 622..628, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 622 | `0174950c` | `Rule` | `Periodic boundary conditions` | `the blur matrix is BCCB and is diagonalised by FFT2 (exact for periodic images, produces wrap-around ringing for others)` |
| 623 | `3996bfd4` | `Rule` | `Zero (Dirichlet) boundary conditions` | `the blur matrix is block Toeplitz with Toeplitz blocks (BTTB); matrix-vector products use FFT2 with zero padding to 2M x 2N (verified embedding), but the inverse needs iterative methods` |
| 624 | `e601fc73` | `Rule` | `Reflexive (Neumann) boundary conditions with a symmetric PSF` | `the blur matrix is diagonalised by the 2D DCT-II (Ng, Chan and Tang 1999); inverse filtering uses DCT instead of FFT and avoids wrap-around ringing at the cost of the symmetric-PSF requirement` |
| 625 | `67efb16d` | `Rule` | `Anti-reflective boundary conditions` | `extension by 2*boundary value - interior; the blur matrix is diagonalised (up to a low-rank correction) by the DST-I basis for symmetric PSFs (Serra-Capizzano 2003)` |
| 626 | `7efed636` | `Rule` | `Edge tapering` | `the blurred image is multiplied by a taper before deconvolution so that the periodic extension is continuous; MATLAB edgetaper blurs the image borders with the autocorrelation of the PSF` |
| 627 | `2f0137d7` | `Rule` | `Boundary ringing` | `with periodic assumptions on a non-periodic image the artefact consists of ripples near the borders and decays away from them with the kernel decay` |
| 628 | `b0e67f2f` | `Rule` | `Padding strategy` | `embed the image in a larger frame by reflection (not zero), deconvolve, and crop; the frame must be at least as wide as the PSF support` |


### Part P16 — REGISTRATION AND BLOCK MATCHING VIA FFT  (leaves 629..645)


#### P16.C01 Correlation-Based Matching  (leaves 629..645, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 629 | `e412c1b5` | `Rule` | `Cross-correlation by FFT` | `c[u,v] = sum_(a,b) conj(t[a,b])*f[a+u,b+v] over all circular shifts equals IDFT2(conj(T)*F) with T, F the DFT2 of the zero-padded template and image (cost 3 FFT2)` |
| 630 | `ed4f1049` | `Rule` | `Valid-region extraction` | `for an image of size M x N and a template of size P x Q zero-padded to M x N, the entries c[u,v] with 0 <= u <= M-P and 0 <= v <= N-Q are exact linear correlations (the other entries mix wrapped pixels)` |
| 631 | `dc147fc9` | `Rule` | `Sum of squared differences by FFT` | `SSD[u,v] = E_f[u,v] - 2*Re(c[u,v]) + E_t with E_f[u,v] the local energy sum of f**2 over the window and E_t = sum t**2 (checked on a 7x8 image and 3x3 template)` |
| 632 | `00ab311e` | `Rule` | `Local energy by cumulative sums` | `E_f[u,v] is computed for all positions in O(M*N) by a 2D summed-area table of f**2, or by FFT correlation with a box of ones` |
| 633 | `e60efcb8` | `Rule` | `Sum of absolute differences` | `SAD is not a convolution and cannot be reduced to FFT correlations; direct, early-termination or bounding methods are used` |
| 634 | `72d6aff7` | `Rule` | `Normalised cross-correlation (NCC)` | `NCC[u,v] = sum (f - f_bar_uv)*(t - t_bar)/sqrt(sum (f - f_bar_uv)**2 * sum (t - t_bar)**2), with value in [-1,1] by Cauchy-Schwarz and +1 exactly when the patch is an affine (positive-gain) function of the template` |
| 635 | `ea40cced` | `Rule` | `NCC numerator by FFT` | `sum (f - f_bar_uv)*(t - t_bar) = c[u,v] - P*Q*f_bar_uv*t_bar (checked), computed from one FFT correlation and a local-mean map` |
| 636 | `4a6edb9a` | `Rule` | `NCC denominator by summed-area tables` | `sum (f - f_bar_uv)**2 = E_f[u,v] - P*Q*f_bar_uv**2 from the tables of f and f**2 (Lewis 1995, fast normalised cross-correlation)` |
| 637 | `0699ea05` | `Rule` | `Correlation matching cost` | `FFT-based correlation costs O(M*N*log(M*N)) independent of the template size, direct matching costs O(M*N*P*Q), so FFT wins for large templates` |
| 638 | `cb01f265` | `Rule` | `Unnormalised correlation pitfalls` | `the peak of plain cross-correlation favours bright regions of f; normalisation (NCC) or whitening (phase correlation) removes this bias` |
| 639 | `d42917af` | `Rule` | `Multiple templates and bank` | `for K templates of the same size, the image FFT is computed once and K products and inverse transforms follow` |
| 640 | `9f89253c` | `Rule` | `Masked and weighted NCC` | `with binary masks for the template and the image the numerator, local means and local energies are all sums of correlations, computable with a small fixed number of FFT correlations (Padfield 2012)` |
| 641 | `25fd8444` | `Rule` | `Zero-mean template trick` | `with a zero-mean template t' = t - t_bar the numerator is simply the correlation with t' (f_bar_uv drops out of the numerator), the denominator still needs local energies` |
| 642 | `c1e2dbcd` | `Rule` | `Block matching in video` | `motion vectors of macroblocks found by SSD or SAD over a search window; FFT-based SSD helps for large blocks and search ranges, otherwise hierarchical and diamond-search methods dominate` |
| 643 | `e1513d1c` | `Rule` | `Search range and padding` | `correlating an image with a template needs padding to size (M + P - 1) x (N + Q - 1) for exact linear results at every position, including partial overlaps` |
| 644 | `6e006f46` | `Rule` | `Subpixel refinement` | `interpolate the correlation or upsample the DFT near the peak (see the subpixel estimators in the phase-correlation part)` |
| 645 | `01e59582` | `Rule` | `Registration of images with different noise` | `whitened (phase) correlation is robust to smooth illumination differences; NCC is robust to affine intensity changes; mutual information handles non-monotonic relations but not FFT-based` |


### Part P17 — 2D SAMPLING, ALIASING AND LATTICES  (leaves 646..681)


#### P17.C01 Rectangular Sampling and Aliasing  (leaves 646..655, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 646 | `30c0d0a1` | `Rule` | `Sampling theorem (2D rectangular)` | `a function with Fourier transform supported in abs(u) < 1/(2*dx), abs(v) < 1/(2*dy) is recovered exactly from samples at spacings dx, dy by separable sinc interpolation` |
| 647 | `9cad8bb9` | `Rule` | `Aliasing formula` | `for samples x[m,n] = f(m*dy, n*dx) with X(u,v) = sum x[m,n]*exp(-2*pi*i*(u*m*dy + v*n*dx)) the spectrum is the sum over all translates of the continuous spectrum: X(u,v) = (1/(dx*dy))*sum_(p,q in Z) F(u - p/dy, v - q/dx)` |
| 648 | `1ba3f5f8` | `Rule` | `DFT bins of a sampled periodic function` | `the DFT of N samples of a band-limited periodic function equals N times its Fourier coefficients plus the aliased coefficients k + p*N (exact aliasing identity: X[k] = N*sum_p c_(k+p*N))` |
| 649 | `1e1318f4` | `Rule` | `Nyquist frequencies` | `along each axis the highest representable frequency is 1/(2*spacing); content beyond it folds back (Moire patterns in images)` |
| 650 | `bd383b0b` | `Rule` | `2D aliasing geometry` | `a plane wave with frequency (u,v) outside the square Nyquist cell appears at the folded frequency (u - p/dy, v - q/dx) with integers p, q chosen to land in the cell; folding is independent along axes` |
| 651 | `d44f1d80` | `Rule` | `Anti-aliasing filter for downsampling` | `low-pass filter with cutoff 1/(2*L) of the old Nyquist before decimating by L; the exact DFT-domain relation of decimation is Y[k,l] = (1/(L1*L2))*sum_(a,b) X[k + a*M', l + b*N'] (aliasing sum)` |
| 652 | `ab7ba04b` | `Rule` | `Moire and spectral replicas` | `the periodic replication of the spectrum on the grid (2*pi/dy)Z x (2*pi/dx)Z is exact; images are sampled by detectors with finite aperture which attenuates higher frequencies by the aperture transfer function (sinc for a square pixel)` |
| 653 | `85223934` | `Rule` | `Square-pixel aperture response` | `a pixel that integrates over a square of side dx has OTF sinc(u*dx)*sinc(v*dx) (zero at multiples of the sampling frequency, 0.64 at Nyquist along an axis)` |
| 654 | `bb179de4` | `Rule` | `Interpolation kernels in 2D` | `separable kernels (bilinear: product of triangle functions, bicubic: product of cubic kernels) have frequency responses sinc(u)**2 (bilinear), the corresponding cubic responses, and the ideal sinc is a box in frequency` |
| 655 | `78588da7` | `Rule` | `Frequency response of bilinear interpolation` | `the 1D linear-interpolation kernel is the triangle function with response sinc(u)**2, so bilinear interpolation has the response sinc(u)**2*sinc(v)**2 (separable)` |


#### P17.C02 Lattices, Reciprocal Lattices and Optimal Sampling  (leaves 656..669, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 656 | `95363992` | `Rule` | `Sampling lattice` | `Lambda = V*Z**2 with generator matrix V (columns are the basis vectors); sampling density 1/abs(det V) points per unit area` |
| 657 | `fb4c1bc2` | `Rule` | `Reciprocal (dual) lattice` | `Lambda* = V**(-T)*Z**2 (in cycles per unit length; 2*pi*V**(-T)*Z**2 in radians); the spectrum of a sampled function is periodic with respect to Lambda*` |
| 658 | `1851819f` | `Rule` | `Aliasing on a lattice` | `X(xi) = (1/abs(det V))*sum_(r in Lambda*) F(xi - r) for the Fourier transform X of the samples f(V*n)` |
| 659 | `e5d07599` | `Rule` | `Alias-free condition` | `the translates of the support of F by Lambda* do not overlap (support tiles or packs the plane without overlap)` |
| 660 | `751eed3b` | `Rule` | `Rectangular lattice` | `V = diag(dy, dx), Lambda* = diag(1/dy, 1/dx)*Z**2; baseband cell the rectangle abs(u) < 1/(2*dy), abs(v) < 1/(2*dx)` |
| 661 | `df1e14f4` | `Rule` | `Quincunx lattice` | `V = [[1,1],[1,-1]] (points with m + n even, density 1/2): its reciprocal lattice has basis (1/2)*(1,1) and (1/2)*(1,-1) in cycles per sample, and a diamond-shaped spectrum abs(w1) + abs(w2) <= pi (area 2*pi**2, half of the square) is alias-free` |
| 662 | `35734358` | `Rule` | `Hexagonal lattice` | `V = [[1, 1/2],[0, sqrt(3)/2]] (unit spacing, equilateral triangle tiling), det V = sqrt(3)/2, density 2/sqrt(3) = 1.1547 per unit area; the reciprocal lattice is also hexagonal rotated by 30 degrees` |
| 663 | `5620e7ef` | `Rule` | `Petersen-Middleton theorem (1962)` | `for a band-limited function with spectral support set S, the optimal sampling lattice is the one whose reciprocal lattice gives the densest lattice packing of translates of S (tiling of the plane without overlap of S + Lambda*)` |
| 664 | `e5be869a` | `Rule` | `Circular bandlimit` | `for a disc of radius B the densest lattice packing of discs is hexagonal with density pi/(2*sqrt(3)) = 0.9069 compared with pi/4 = 0.7854 for the square lattice` |
| 665 | `4885cf75` | `Rule` | `Savings of hexagonal sampling for a circular band-limit` | `the packing densities give the ratio 0.9069/0.7854 = 2/sqrt(3) = 1.1547, so hexagonal sampling needs a fraction 1 - sqrt(3)/2 = 13.4 percent fewer samples than rectangular sampling of the same circular band` |
| 666 | `d71285ea` | `Rule` | `Diamond band-limit` | `the quincunx lattice samples a diamond-shaped band-limited signal at half the density of the circumscribing rectangular sampling (factor 2 saving)` |
| 667 | `9cb778e2` | `Rule` | `Lattice decimation` | `downsampling a signal on the lattice Lambda by an integer matrix M gives a signal on the sublattice Lambda_M = V*M*Z**2 with density reduced by abs(det M); the spectrum aliases by the cosets of the dual sublattice` |
| 668 | `54cb8370` | `Rule` | `Checkerboard decimation of a rectangular image (keep m+n even)` | `the quincunx subsampling; spectrum X_q(w1,w2) = (X(w1,w2) + X(w1 + pi, w2 + pi))/2 in the DTFT, in the DFT (M = N even) Y[k,l] = (X[k,l] + X[k+N/2,l+N/2])/2 on the retained pattern` |
| 669 | `e58d4bde` | `Rule` | `Rectangular versus hexagonal image sensors` | `the hexagonal lattice has a more isotropic neighbourhood (6 equidistant neighbours instead of 4 plus 4 diagonal at distance sqrt(2)) and better isotropy of the Nyquist cell (hexagon instead of square)` |


#### P17.C03 DFT on Sublattices and Periodicity Lattices  (leaves 670..681, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 670 | `fd2e8a5a` | `Rule` | `Periodicity lattice` | `a signal on Z**2 that is periodic with respect to the sublattice Gamma = L*Z**2 (L an integer matrix with det L != 0) is a function on the finite group Z**2/L*Z**2 of order abs(det L)` |
| 671 | `96e38241` | `Rule` | `Lattice DFT` | `X[k] = sum_(n in N(L)) x[n]*exp(-2*pi*i*k**T*L**(-1)*n) for k in N(L**T), where N(L) = {n in Z**2 : L**(-1)*n in [0,1)**2} is a set of coset representatives (verified: orthogonal characters for L = [[2,1],[0,3]], order 6)` |
| 672 | `d100fe37` | `Rule` | `Lattice DFT inverse` | `x[n] = (1/abs(det L))*sum_(k in N(L**T)) X[k]*exp(+2*pi*i*k**T*L**(-1)*n)` |
| 673 | `ec7af101` | `Rule` | `Lattice inverse transform scale` | `the scale factor is the order of the group, abs(det L), exactly as 1/N for the 1D DFT` |
| 674 | `5c935996` | `Rule` | `Smith normal form reduction` | `L = U*diag(d1, d2)*V with unimodular integer matrices U, V and d1 dividing d2 shows Z**2/L*Z**2 is isomorphic to Z_d1 x Z_d2, so every lattice DFT is a 2D rectangular DFT after an index permutation` |
| 675 | `0a73f2e9` | `Rule` | `Rectangular DFT as a special case` | `L = diag(M, N) gives the 2D DFT of size M x N with N(L) = {0..M-1} x {0..N-1}` |
| 676 | `65bb881c` | `Rule` | `Hexagonal DFT (Mersereau 1979)` | `the DFT of a hexagonally sampled signal periodic over a hexagonal periodicity lattice; fast algorithms use the decomposition of the abelian group into cyclic factors and 1D FFTs (row-column on the Smith-reduced indices)` |
| 677 | `e027c6db` | `Rule` | `Quincunx-supported data in the rectangular DFT` | `for an N x N array supported only on m + n even, X[k + N/2, l + N/2] = X[k,l], so only half the spectrum is independent (verified for N = 6); the unique values live on N**2/2 bins` |
| 678 | `fd8a12a4` | `Rule` | `Dual statement` | `if X is supported on bins with k + l even then x[m + N/2, n + N/2] = x[m,n] (the array repeats with a diagonal shift)` |
| 679 | `710f9749` | `Rule` | `Convolution theorem on lattices` | `DFT of the circular convolution over Z**2/Gamma is the pointwise product of the lattice DFTs (finite abelian group Fourier transform)` |
| 680 | `287aebc5` | `Rule` | `Rotation by 60 degrees` | `the hexagonal lattice is invariant under rotation by 60 degrees, so the lattice DFT of a hexagonally sampled image has exact 6-fold rotation symmetry properties that a rectangular lattice cannot have for rotations` |
| 681 | `ab74e5e1` | `Rule` | `Sampling of rotated lattices` | `Lambda' = R*Lambda has the reciprocal lattice rotated by the same rotation, so a rotated image sampled on a rotated lattice has the rotated spectrum exactly; resampling to a rectangular lattice is where errors occur` |


### Part P18 — DISCRETE RADON TRANSFORM AND FOURIER-SLICE THEOREM  (leaves 682..692)


#### P18.C01 Core Rules  (leaves 682..692, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 682 | `b432970f` | `Rule` | `Continuous Fourier-slice theorem` | `the 1D Fourier transform of the projection of f along direction theta equals the 2D Fourier transform of f restricted to the line through the origin at angle theta (see sibling T12 for the Radon transform in depth)` |
| 683 | `a7aa8988` | `Rule` | `Axis projections on the DFT grid` | `the sums of x over one axis, r[m] = sum_n x[m,n], have the 1D DFT X[k,0] (the first column of the 2D DFT) and c[n] = sum_m x[m,n] has the 1D DFT X[0,l] (checked)` |
| 684 | `ceb1b673` | `Rule` | `Discrete Fourier-slice theorem (lines of integer slope)` | `let R_s[t] = sum_(m=0..M-1) x[m, (s*m + t) mod N] for integer s (line sums along n = s*m + t) with M = N; then DFT_N(R_s)[nu] = X[-s*nu mod N, nu]: the slice of the 2D DFT along the line k = -s*nu (verified for N = 5, 6, 7 and all s)` |
| 685 | `0ac7dee9` | `Rule` | `Slice theorem for prime sizes` | `for N prime the N slopes s = 0..N-1 plus the vertical direction give all N + 1 lines through the origin of Z_N**2, and the slices cover the whole 2D DFT with the origin counted N + 1 times` |
| 686 | `bf41c414` | `Rule` | `Finite Radon transform (FRT) over Z_p**2` | `R(direction, t) = sum of x over the line of that direction at offset t; p + 1 directions, p lines per direction, every pair of points on exactly one common line` |
| 687 | `974c7228` | `Rule` | `FRT inversion (Matus and Flusser 1993; Beylkin 1987)` | `x[m,n] = (1/p)*(sum over the p + 1 lines through (m,n) of R(line) - sum of all x) (verified for p = 5 and 7)` |
| 688 | `d8709577` | `Rule` | `Cost of the FRT by FFT` | `transform to the 2D DFT, extract the p + 1 slices (each a 1D DFT row of length p), inverse 1D DFT per direction: O(p**2*log p)` |
| 689 | `04752c81` | `Rule` | `Pseudo-polar FFT as a discrete Radon backbone` | `pseudo-polar samples on lines of rational slopes, exactly the data of the Fourier-slice theorem (Averbuch et al. 2006); the discrete Radon transform defined from the pseudo-polar FFT is algebraically exact and invertible (see sibling T12)` |
| 690 | `60e3a279` | `Rule` | `Back-projection and filtered back-projection` | `the reconstruction x = IDFT of the slices weighted by the Jacobian abs(nu) (ramp filter) in polar sampling; discrete versions use the ramp filter in the DFT domain along each projection` |
| 691 | `72d6c321` | `Rule` | `Projection of a 3D volume` | `the 2D DFT of the sum of x[a,b,c] over c equals the slice X[k,l,0] of the 3D DFT; the slice theorem in 3D states that the 2D Fourier transform of a parallel projection is a central planar slice of the 3D transform` |
| 692 | `63942fc0` | `Rule` | `Central-slice reconstruction in tomography` | `sampling the 3D Fourier space on central planes of known orientation (cryo-electron microscopy uses this with unknown orientations)` |


### Part P19 — MULTIDIMENSIONAL REAL TRANSFORMS (POINTERS TO SIBLING T06)  (leaves 693..698)


#### P19.C01 Core Rules  (leaves 693..698, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 693 | `f99e9dbf` | `Rule` | `2D DCT-II` | `C[k,l] = sum_(m,n) x[m,n]*cos(pi*(2m+1)*k/(2M))*cos(pi*(2n+1)*l/(2N)) is separable and is computed by row-column DCTs (definition and fast algorithms in sibling T06)` |
| 694 | `aeea124e` | `Rule` | `DCT through the 2D FFT` | `the 2M x 2N DFT of the even extension [x[m,n] mirrored in both axes] equals 4*e**(i*pi*k/(2M))*e**(i*pi*l/(2N))*C[k,l] (verified for 4x5); the DCT diagonalises Neumann (reflexive) boundary problems` |
| 695 | `afb28402` | `Rule` | `2D DST` | `the separable sine transforms diagonalise Dirichlet boundary problems on the grid as the DCT does for Neumann problems (see sibling T06)` |
| 696 | `a5052884` | `Rule` | `2D Hartley transform` | `H[k,l] = sum_(m,n) x[m,n]*cas(2*pi*(m*k/M + n*l/N)) with cas(t) = cos(t) + sin(t) equals Re X[k,l] - Im X[k,l] for real x (checked on 5x6); the separable Hartley transform with kernel cas(2*pi*m*k/M)*cas(2*pi*n*l/N) is H_sep[k,l] = (H[k,l] + H[k,-l] + H[-k,l] - H[-k,-l])/2 (checked)` |
| 697 | `60c020dd` | `Rule` | `Block DCT in image coding` | `the 8x8 two-dimensional DCT-II of a block is computed by the row-column method with 16 one-dimensional length-8 DCTs (8 rows and 8 columns)` |
| 698 | `b28f2506` | `Rule` | `Real FFT of real data` | `the r2c FFT2/FFT3 computes the half-plane of the Hermitian spectrum; the DCT and real FFT combine in the half-complex layouts (see the Hermitian storage part above)` |


### Part P20 — 3D AND ND SPECIFICS: VOLUMES, STRIDES, DECOMPOSITIONS  (leaves 699..745)


#### P20.C01 Layout, Strides and Transposition Cost  (leaves 699..711, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 699 | `aa5c5f13` | `Rule` | `Row-major strides` | `for shape (N_1,...,N_d) with the last axis contiguous the stride of axis r is N_(r+1)*...*N_d elements; element (n_1..n_d) sits at offset sum_r n_r*stride_r` |
| 700 | `f3d171a7` | `Rule` | `Column-major strides` | `the first axis is contiguous with stride 1 and axis r has stride N_1*...*N_(r-1) (Fortran, MATLAB, Julia)` |
| 701 | `9f5b6da3` | `Rule` | `1D passes of an nD FFT` | `axis r is N/N_r independent transforms of length N_r, each with stride stride_r; the unit-stride axis is the cheapest per element, the largest-stride axis the most expensive` |
| 702 | `15092a67` | `Rule` | `Cache-line efficiency` | `a strided pass with stride at least one cache line (64 bytes, i.e. 4 elements of 16 bytes) loads a full line per element and uses only one of every L/s elements unless several neighbouring transforms are processed together (batching); batching the lines in groups of one or more cache lines restores efficiency` |
| 703 | `1a909b1c` | `Rule` | `Power-of-two stride conflict` | `strides that are multiples of the cache way size map consecutive elements to the same cache set (conflict misses, thrashing); padding the leading dimension by one cache line (for instance N + 4 complex128 elements) removes it` |
| 704 | `308b8c47` | `Rule` | `Transposition cost` | `an out-of-place transposition of an array of n elements moves n elements twice (read and write); cache-oblivious recursive transposition reaches O(n) memory transfers up to cache-line constants (Frigo, Leiserson, Prokop, Ramachandran)` |
| 705 | `49bc9764` | `Rule` | `Number of data sweeps` | `a d-dimensional FFT performed axis by axis reads and writes the data d times (without fusing passes); fusing two axes in a single sweep (4-step and vector-radix style) halves the traffic` |
| 706 | `2373ceae` | `Rule` | `Memory-bound character` | `a pass over a complex128 array of N elements performs 5*N*log2(N) flops on 32*N bytes of traffic (read and write), about 0.16*log2(N) flops per byte, so large transforms are limited by memory bandwidth and passes and transpositions dominate the time` |
| 707 | `790c8991` | `Rule` | `3D FFT as 2D plus 1D` | `a (A,B,C) array is C-length transforms (stride 1) over A*B rows, then a 2D FFT over each of the A planes of size B x C, or equivalently 1D transforms along each of the three axes (all orders give the same result, verified)` |
| 708 | `214b1452` | `Rule` | `Fusing axes` | `transforming axes 1 and 2 together on a contiguous plane (a 2D FFT of a plane of size B x C that fits in cache) and then axis 0 with stride B*C is the usual 3D strategy` |
| 709 | `420edd0d` | `Rule` | `Rank-0 and singleton axes` | `an axis of length 1 contributes no work and no stride effect; shape (1, N, 1) reduces to a 1D FFT` |
| 710 | `38285277` | `Rule` | `Higher dimensions` | `d dimensions with total size N cost a nominal 5*N*log2(N) flops irrespective of the shape for powers of two; non-power-of-two factors use mixed-radix, Rader or Bluestein per axis` |
| 711 | `026f658f` | `Rule` | `Axis ordering for performance` | `process the contiguous axis first for r2c (real-to-complex halves the data for the rest), then the other axes on the reduced spectrum` |


#### P20.C02 Slab and Pencil Decompositions (Distributed Memory)  (leaves 712..727, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 712 | `fd03bf06` | `Rule` | `Distributed FFT setting` | `a 3D array of N**3 complex elements distributed over P processes; each 1D transform must find an entire line in local memory, so the data are redistributed (a global transpose) between axis passes` |
| 713 | `8d78e288` | `Rule` | `Slab decomposition (1D)` | `each process holds N/P contiguous 2D planes (slabs); FFT2 of the local planes, one global all-to-all transposition so that the remaining axis becomes local, then 1D FFTs along it; limit P <= N` |
| 714 | `acf40ba6` | `Rule` | `Pencil decomposition (2D)` | `processes arranged in a P1 x P2 grid, each holding a pencil (N/P1) x (N/P2) x N; three passes of local 1D FFTs separated by two all-to-all transpositions within the row and column communicators; limit P <= N**2 (P1, P2 <= N)` |
| 715 | `1996e4a8` | `Rule` | `Communication volume of a slab transposition` | `each process sends (P-1)/P of its N**3/P elements, i.e. N**3/P*(1 - 1/P) elements; in total N**3*(1 - 1/P) elements cross the network, in P*(P-1) messages of N**3/P**2 elements each` |
| 716 | `8f9f477c` | `Rule` | `Communication volume of a pencil transposition within a communicator of size P_i` | `each process sends N**3/P*(1 - 1/P_i) elements; the two transpositions together move 2*N**3 - N**3*(1/P1 + 1/P2) elements across the network` |
| 717 | `d041817c` | `Rule` | `Number of global transpositions` | `one for the slab method (forward transform with transposed output), two for pencils; both double if the original data layout must be restored (or one fewer when a forward and inverse pair uses the transposed layout in between)` |
| 718 | `99bccba8` | `Rule` | `Slab versus pencil trade-off` | `the slab method has fewer messages and wins at small P, the pencil method scales to P up to N**2 (more messages, smaller messages); a rule of thumb is to switch when P approaches N` |
| 719 | `39cd19fc` | `Rule` | `Balanced pencil grid` | `P1 = P2 = sqrt(P) minimises the larger communicator and the message-size imbalance when the network is homogeneous; topology-aware choices place one communicator within a node` |
| 720 | `2ccd1ec5` | `Rule` | `Cost model` | `T = 5*N**3*log2(N**3)/(P*F_node) + (number of transposes)*(alpha*P_i + beta*(bytes sent per process)) with F_node the node flop rate, alpha the message latency and beta the inverse bandwidth` |
| 721 | `e006020f` | `Rule` | `Lower bound for communication` | `a 3D FFT on a distributed array requires moving data across any bisection; at least one global transposition is needed to bring all three axes local in turn when P > 1` |
| 722 | `a9b476a4` | `Rule` | `Libraries` | `FFTW-MPI (slab, transposed-order option), P3DFFT (Pekurovsky 2012, pencil), PFFT (Pippig 2013, arbitrary-dimension decomposition), 2DECOMP&FFT, heFFTe (GPU, slab and pencil and brick layouts); the transposed-output option saves the final all-to-all` |
| 723 | `994394e1` | `Rule` | `Brick decomposition` | `a general 3D block layout (bricks) reshapes to pencils at each FFT pass; reshaping brick-to-pencil is also an all-to-all within subgroups` |
| 724 | `f9b9886f` | `Rule` | `Overlap of communication and computation` | `pipelined transpositions with non-blocking all-to-all overlap the transmission of one batch of lines with the FFT of another` |
| 725 | `789b5f68` | `Rule` | `Distributed 2D FFT` | `a 2D array of M x N elements on P processes by row slabs needs one all-to-all transposition (or two if the original layout must be recovered) with total volume M*N*(1 - 1/P)` |
| 726 | `5889be03` | `Rule` | `Real-to-complex in distributed memory` | `transform the real contiguous axis locally first (r2c), then the transposition moves N**2*(N//2 + 1) complex values instead of N**3, a factor of nearly 2 less volume` |
| 727 | `5e5bd72b` | `Rule` | `GPU FFT` | `for volumes that fit in device memory the time is set by device memory bandwidth, and host-device transfers over PCIe dominate when the volume must be streamed` |


#### P20.C03 Half-Spectrum, Hermitian and Real Volumes in nD  (leaves 728..734, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 728 | `3035a8fe` | `Rule` | `nD Hermitian symmetry` | `X[k] = conj(X[-k mod N]) with the negation applied to every axis for real input` |
| 729 | `a922e187` | `Rule` | `nD half spectrum (r2c)` | `store all bins whose last-axis index satisfies 0 <= k_d <= N_d//2, i.e. N_1*...*N_(d-1)*(N_d//2 + 1) complex numbers; the missing bins follow from X[k_1..k_d] = conj(X[-k_1..-k_(d-1), N_d - k_d])` |
| 730 | `9e1a866b` | `Rule` | `Self-conjugate bins in nD` | `the bins with 2*k_r = 0 mod N_r for all r, namely s = 2**(number of even N_r) bins, are real` |
| 731 | `95433031` | `Rule` | `Number of independent complex bins of a real nD array up to conjugation` | `(N + s)/2 with N = N_1*...*N_d, s = prod_r gcd(N_r, 2)` |
| 732 | `b1673648` | `Rule` | `3D half-spectrum count` | `A*B*(C//2 + 1) complex numbers for an A x B x C real volume, e.g. 512**3 uses 512*512*257 = 67,371,008 complex numbers` |
| 733 | `525e397e` | `Rule` | `nD real transform storage` | `the real FFT of an nD real array is the half spectrum above, with the DC and Nyquist columns Hermitian in the other axes` |
| 734 | `9c8df21f` | `Rule` | `nD symmetry classes` | `a real array with x[-n] = x[n] (even under the total reflection) has a real even spectrum, and a real array with x[-n] = -x[n] has a purely imaginary odd spectrum (the nD generalisation of the 2D table)` |


#### P20.C04 Volume Data Specifics  (leaves 735..745, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 735 | `47ba91db` | `Rule` | `Voxel anisotropy` | `physical frequencies are k/(N_r*d_r) per axis; filters defined by physical cutoffs must use these per-axis scalings (anisotropic voxels, like thicker slices in CT)` |
| 736 | `9478a1bd` | `Rule` | `Isotropic filters on anisotropic voxels` | `Gaussian filters with equal physical width in all directions need per-axis sigma in voxels sigma_r = sigma/d_r` |
| 737 | `346adf6c` | `Rule` | `3D convolution via FFT` | `pad each axis to at least N_r + P_r - 1, three-axis FFT, multiply, inverse; the padded memory is up to 8 times the volume` |
| 738 | `115ead78` | `Rule` | `Smoothing of volumes with separable kernels` | `three 1D passes of cost N*(P_1 + P_2 + P_3) multiplications for a separable PxPxP kernel; FFT convolution cost 3*5*N_p*log2(N_p) with N_p the padded size` |
| 739 | `e379b75b` | `Rule` | `FFT-based derivative operators on volumes` | `gradient, Laplacian and Hessian multipliers i*kappa_r, -abs(kappa)**2, -kappa_r*kappa_s with kappa_r = 2*pi*k~_r/(N_r*d_r)` |
| 740 | `00b55467` | `Rule` | `Spectral Poisson solver in 3D` | `U[k,l,j] = -F[k,l,j]/(kappa_1**2 + kappa_2**2 + kappa_3**2) for (k,l,j) != 0, the periodic solution; cost two FFT3 and N pointwise operations` |
| 741 | `7774bab5` | `Rule` | `Finite-difference 7-point Poisson solve by FFT` | `U[k,l,j] = F[k,l,j]/((2*cos(2*pi*k/A) + 2*cos(2*pi*l/B) + 2*cos(2*pi*j/C) - 6)/h**2) for (k,l,j) != 0 (symbol verified)` |
| 742 | `96457775` | `Rule` | `Fourier shell correlation` | `the 3D analogue of the Fourier ring correlation, FSC(r) = sum_(shell r) F_1*conj(F_2)/sqrt(sum_(shell r) abs(F_1)**2 * sum_(shell r) abs(F_2)**2), the standard resolution measure in cryo-electron microscopy` |
| 743 | `a45c19da` | `Rule` | `Radially averaged power spectrum` | `P(r) = mean of abs(X[k])**2 over the shell r <= abs(k~) < r + 1; the number of voxels in a shell of radius r is about 4*pi*r**2 and grows like r**2` |
| 744 | `a8e6b262` | `Rule` | `Fourier ring correlation in 2D` | `FRC(r) = sum_(ring r) F_1*conj(F_2)/sqrt(sum_(ring r) abs(F_1)**2 * sum_(ring r) abs(F_2)**2), the number of bins in a ring of radius r is about 2*pi*r` |
| 745 | `eef00b45` | `Rule` | `Missing wedge` | `for tomography with limited tilt range the Fourier-slice theorem covers only a wedge in the 3D Fourier space; the unmeasured wedge causes elongation of structures along the beam direction` |


### Part P21 — ND DFT OVER FINITE ABELIAN GROUPS (DEFINITION LEVEL)  (leaves 746..768)


#### P21.C01 Fourier Transform on a Finite Abelian Group  (leaves 746..763, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 746 | `20e1acc2` | `Rule` | `Structure theorem` | `every finite abelian group G is isomorphic to Z_(n_1) x ... x Z_(n_r) (invariant factors n_1 \| n_2 \| ... \| n_r), so every Fourier transform on G is an r-dimensional DFT with shape (n_1,...,n_r) after an isomorphism` |
| 747 | `fc6ef2f9` | `Rule` | `Characters` | `the character group (dual group) G^ of G = Z_(N_1) x ... x Z_(N_d) consists of chi_k(n) = exp(2*pi*i*sum_r k_r*n_r/N_r) for k in G; G^ is isomorphic to G (non-canonically)` |
| 748 | `10772035` | `Rule` | `Fourier transform on G` | `f^(chi) = sum_(g in G) f(g)*conj(chi(g)); for G = Z_(N_1) x ... x Z_(N_d) this is the nD DFT of this catalog` |
| 749 | `4be74c3b` | `Rule` | `Inverse on G` | `f(g) = (1/abs(G))*sum_(chi in G^) f^(chi)*chi(g) with abs(G) = N_1*...*N_d` |
| 750 | `74ede712` | `Rule` | `Orthogonality` | `sum_(g in G) chi(g)*conj(psi(g)) = abs(G)*[chi = psi] and sum_(chi in G^) chi(g)*conj(chi(h)) = abs(G)*[g = h]` |
| 751 | `15bc587b` | `Rule` | `Convolution theorem on G` | `(f * h)(g) = sum_(a in G) f(a)*h(g - a) has Fourier transform f^*h^ pointwise; the group algebra C[G] is isomorphic to C**abs(G) with pointwise multiplication` |
| 752 | `eadab85b` | `Rule` | `Plancherel on G` | `sum_g abs(f(g))**2 = (1/abs(G))*sum_chi abs(f^(chi))**2` |
| 753 | `d26b9cde` | `Rule` | `Cyclic case` | `G = Z_N gives the 1D DFT; products give the multidimensional DFT; the Hadamard-Walsh transform is G = Z_2**n (the nD DFT with all N_r = 2, see the Walsh-Hadamard sibling catalog)` |
| 754 | `07b72780` | `Rule` | `Subgroup annihilators` | `for a subgroup H of G the annihilator H^perp = {chi : chi(h) = 1 for all h in H} is a subgroup of G^ of order abs(G)/abs(H), and (H^perp)^perp = H` |
| 755 | `e6bbb69f` | `Rule` | `Poisson summation on G` | `sum_(h in H) f(h) = (abs(H)/abs(G))*sum_(chi in H^perp) f^(chi) for every subgroup H (checked via the decimation and periodicity statements of the 2D property table)` |
| 756 | `e46c6790` | `Rule` | `Restriction and periodisation` | `restricting f to a subgroup H corresponds to summing f^ over cosets of H^perp (aliasing); periodising f over a subgroup corresponds to restricting f^ to the annihilator (sub-sampled spectrum)` |
| 757 | `6c7438da` | `Rule` | `Decimation by subgroup index` | `for G = Z_M x Z_N and H = (L1*Z_M) x (L2*Z_N) the decimation theorem Y[k,l] = (1/(L1*L2))*sum X[k + a*M/L1, l + b*N/L2] (a, b over the L1 x L2 cosets) holds (verified)` |
| 758 | `c3e93cee` | `Rule` | `Automorphisms: an automorphism sigma of G acts on characters by (sigma chi)(g) = chi(sigma**(-1) g); for G = Z_N**d the group GL_d(Z_N) acts by f(A*g)` | `f^(A**(-T)*k)` |
| 759 | `1762ae4a` | `Rule` | `Index-scaling symmetry on Z_N: x[a*n mod N]` | `X[a**(-1)*k mod N] for a coprime to N (the multiplicative group Z_N* acts); the d-dimensional analogue replaces a by an invertible matrix A over Z_N` |
| 760 | `a4dbd0cb` | `Rule` | `Linear transformations of the index in nD` | `if y[n] = x[A*n mod N-vector] for a unimodular-compatible integer matrix A the transform is permuted by the inverse transpose: Y[k] = X[A**(-T)*k]; this includes shears (checked for the shear on N x N: Y[k,l] = X[k + s*l, l]) and the 90-degree rotations as special cases` |
| 761 | `9fe38c2e` | `Rule` | `Support uncertainty (Donoho-Stark; Matolcsi and Szucs)` | `abs(supp f)*abs(supp f^) >= abs(G) for every nonzero f on a finite abelian group G (checked on random sparse 4x6 arrays, minimum product 24 = M*N reached by indicator functions of subgroups)` |
| 762 | `047c37cc` | `Rule` | `Equality in the support uncertainty` | `abs(supp f)*abs(supp f^) = abs(G) iff f is a modulated, translated indicator of a subgroup (for example the impulse comb with its comb spectrum in the 2D table)` |
| 763 | `06fa5a46` | `Rule` | `Tao's refinement for prime order` | `for G = Z_p with p prime, abs(supp f) + abs(supp f^) >= p + 1 (Chebotarev's theorem on minors of the Fourier matrix, Tao 2005); it fails for composite orders, where the subgroup-indicator combs give abs(supp f) + abs(supp f^) smaller than N + 1 (for Z_4 an impulse comb has support sizes 2 and 2)` |


#### P21.C02 DFT over Rings and Fields in nD  (leaves 764..768, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 764 | `4b8548fc` | `Rule` | `nD DFT over a field` | `for a finite field F_q with q - 1 divisible by each N_r the same definition with omega_r a primitive N_r-th root of unity in F_q defines an invertible nD transform (the nD number-theoretic transform, see sibling NTT catalog)` |
| 765 | `1253b9d5` | `Rule` | `nD cyclic convolution via the NTT` | `exact integer 2D convolution of arrays with bounded entries by taking transforms modulo a prime p with p = 1 mod lcm(M,N) and a root of unity of order M for the first axis and N for the second` |
| 766 | `fb6562cb` | `Rule` | `Fourier transform on the additive group of F_q**n` | `characters chi_a(x) = exp(2*pi*i*Tr(a.x)/p) with Tr the trace to the prime field F_p; the transform is the Fourier transform of Z_p**(n*m), q = p**m` |
| 767 | `7911dc47` | `Rule` | `Bent functions` | `functions on Z_2**n whose Walsh-Hadamard transform has constant modulus 2**(n/2) (n even), nD DFT examples with perfectly flat spectrum` |
| 768 | `fef0b22c` | `Rule` | `Perfect arrays` | `a 2D array has a flat DFT magnitude exactly when its periodic autocorrelation is a delta (Wiener-Khinchin); the 2D chirp exp(i*pi*(m**2+n**2)/N) with N even is an example (modulus N verified)` |


### Part P22 — MEMORY FORMULAS FOR ND TRANSFORMS  (leaves 769..782)


#### P22.C01 Core Rules  (leaves 769..782, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 769 | `e4a9cfe7` | `Rule` | `Element sizes` | `complex128 is 16 bytes, complex64 8 bytes, float64 8 bytes, float32 4 bytes` |
| 770 | `207e6ece` | `Rule` | `Complex array of total size N` | `16*N bytes in double precision and 8*N bytes in single precision; a 4096 x 4096 complex128 image takes 268,435,456 bytes (256 MiB); a 512**3 complex64 volume takes 1,073,741,824 bytes (1 GiB); a 1024**3 complex128 volume takes 17,179,869,184 bytes (16 GiB)` |
| 771 | `db54fe40` | `Rule` | `r2c half-spectrum size` | `N_1*...*N_(d-1)*(N_d//2 + 1) complex values, for example a 512**3 float32 volume has a half spectrum of 512*512*257*8 = 538,968,064 bytes (about 0.50 GiB) versus 1 GiB for the full complex spectrum` |
| 772 | `ce329d16` | `Rule` | `In-place real transform layout` | `the real input array is padded along the last axis to 2*(N_d//2 + 1) reals, total N_1*...*N_(d-1)*2*(N_d//2 + 1)*sizeof(real) bytes (FFTW and cuFFT in-place r2c)` |
| 773 | `40cf912c` | `Rule` | `Padded convolution memory` | `zero padding every axis to about twice its size multiplies memory by 2**d (4 in 2D, 8 in 3D); padding to the exact linear size (N_r + P_r - 1) multiplies it by prod (N_r + P_r - 1)/N_r` |
| 774 | `7fbf67e0` | `Rule` | `Out-of-place transform memory` | `input and output are separate buffers (2N elements); in-place needs N elements plus workspace; Stockham autosort algorithms need a second buffer of the size of the transformed line, Cooley-Tukey in-place algorithms need only twiddles and permutation bookkeeping` |
| 775 | `322f7e01` | `Rule` | `Twiddle tables` | `a plan for length L stores about L complex twiddles; per axis in an nD plan the total is about the sum of the axis lengths, negligible compared with the data` |
| 776 | `cd4b4d77` | `Rule` | `Bluestein workspace` | `for a prime or large-factor length L the chirp-z algorithm uses a power-of-two length P >= 2*L - 1 and 2 buffers of P complex values per transform line` |
| 777 | `74848892` | `Rule` | `Workspace of the row-column method` | `one line buffer (or a block of lines) per axis; the column pass with block copying needs B*M elements for a block of B columns` |
| 778 | `916b4300` | `Rule` | `Gradient field memory` | `derivative fields by FFT need the spectrum (N complex) plus one array per component; computing a 3D gradient costs 3 inverse FFT3 outputs` |
| 779 | `d186c167` | `Rule` | `Frequency-grid memory` | `fftfreq arrays have length N_r per axis; meshgrid construction of radial distances needs N elements (use broadcasting instead)` |
| 780 | `c87ce2e6` | `Rule` | `Batching memory` | `a stack of K images of size M x N occupies K*M*N elements; batched FFTs process the stack with planning cost independent of K` |
| 781 | `090d65e7` | `Rule` | `Peak memory of an FFT-based filter pipeline` | `image (N), padded image (N_p), forward spectrum (N_p complex or N_p/2 half-spectrum), filter spectrum (same), product (can overwrite the spectrum), inverse output (N_p); the peak is about N_p*(8 to 16 bytes)*(3 to 4) in practice` |
| 782 | `6d9a4a58` | `Rule` | `Memory per processor in a distributed FFT` | `N**3/P elements per rank plus the same for the communication buffers (out-of-place all-to-all), i.e. at least 2*N**3/P elements` |


### Part P23 — NUMERICAL ERROR OF ND TRANSFORMS  (leaves 783..797)


#### P23.C01 Error Models and Bounds  (leaves 783..797, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 783 | `691ad3bb` | `Rule` | `Backward stability of the unitary DFT` | `the unitary 2D and nD DFT matrices have 2-norm condition number 1, so the transform amplifies relative 2-norm perturbations of the data by exactly 1 (Parseval)` |
| 784 | `09fd0e59` | `Rule` | `Higham's bound for radix-2 FFT` | `the computed spectrum satisfies \|\|y_hat - y\|\|_2/\|\|y\|\|_2 <= log2(N)*eta/(1 - log2(N)*eta) with eta = mu + gamma_4*(sqrt(2) + mu) where mu bounds the relative error of the twiddle factors and gamma_4 = 4*u/(1 - 4*u), u the unit roundoff (Higham, Accuracy and Stability of Numerical Algorithms, Theorem 24.2)` |
| 785 | `f26e1584` | `Rule` | `Error depends on total size` | `for an nD radix-2 transform of total size N = prod N_r the number of stages is log2(N) = sum_r log2(N_r), so the bound is the 1D bound with the same N` |
| 786 | `291c321b` | `Rule` | `Root mean square error` | `with accurate twiddle factors the relative rms error grows like u*sqrt(log2 N) in the usual random rounding model (Schatzman 1996; typical measured values a few times u)` |
| 787 | `2cf69695` | `Rule` | `Twiddle accuracy dominates` | `precomputed twiddles evaluated in higher precision or by sine/cosine with argument reduction (and symmetry in quarter-wave) give errors near u*sqrt(log2 N), whereas recursive trigonometric recurrences accumulate errors proportional to N` |
| 788 | `ec4de1dc` | `Rule` | `Absolute versus relative error per bin` | `the 2-norm bound controls the error of the whole spectrum; small bins can have large relative error (the absolute error per bin is about u*\|\|x\|\|_2*sqrt(log2 N), regardless of the bin magnitude)` |
| 789 | `03156375` | `Rule` | `Round-trip error` | `the relative error of ifft2(fft2(x)) is about 2*u*sqrt(log2(M*N)) times small constants in the rms sense; the imaginary part left by a real input after a round trip is of the same size` |
| 790 | `34be5fda` | `Rule` | `Dynamic range of the spectrum` | `for images the DC bin can be N times larger than typical bins; single-precision FFT therefore limits the dynamic range of the spectrum to about 6 to 7 decimal digits relative to the largest bin` |
| 791 | `be080d55` | `Rule` | `Noise in Parseval checks` | `the Parseval identity holds to a relative error of order u*sqrt(log2 N) in floating point, a quick validation test for an implementation` |
| 792 | `8b8e41ad` | `Rule` | `Reproducibility` | `summation order differences across plans (FFTW wisdom, different radices, threads) change the last bits of the output; the difference has the magnitude of the rounding error, not a systematic bias` |
| 793 | `62c1936f` | `Rule` | `Single precision in 3D` | `for 512**3 complex64 transforms (27 stages) u*sqrt(27) is about 3e-7 in the random rounding model, adequate for most imaging, unsuitable for high-dynamic-range spectral analysis` |
| 794 | `95ed1ef0` | `Rule` | `Half precision` | `fp16 has unit roundoff u = 2**(-11) = 4.9e-4, so fp16 FFT results carry relative errors of order 1e-3 and above, growing like sqrt(log2 N)` |
| 795 | `24318d02` | `Rule` | `Compensated and exact approaches` | `exact integer 2D convolution uses the nD NTT (no rounding), floating-point FFT convolution is accurate to about u*\|\|x\|\|*\|\|h\|\|*sqrt(log2 N) per output entry` |
| 796 | `623d3661` | `Rule` | `Convolution error` | `the computed FFT convolution has absolute error per entry bounded by about c*u*log2(N)*\|\|x\|\|_2*\|\|h\|\|_2, so entries much smaller than that bound have large relative error; do not use FFT convolution for high-dynamic-range outputs (use direct summation or iterative refinement)` |
| 797 | `9e859cbc` | `Rule` | `Reproducible test practice` | `compare against a direct O((MN)**2) DFT in double or quad precision on small arrays and check the Parseval, Hermitian and shift identities of this catalog` |


### Part P24 — PADDING, BOUNDARY ARTIFACTS AND THE PERIODIC-PLUS-SMOOTH DECOMPOSITION  (leaves 798..816)


#### P24.C01 Boundary Artifacts  (leaves 798..806, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 798 | `dcb542a1` | `Rule` | `Periodic extension` | `the DFT treats the array as one period of a periodic image (torus); a mismatch between opposite borders is a jump discontinuity of the periodic extension` |
| 799 | `915d6b94` | `Rule` | `Edge cross` | `the jumps across the borders produce spectral energy along the axes k = 0 and l = 0 (the cross) with magnitude decaying like 1/abs(k) and 1/abs(l) for step discontinuities, much slower than the 1/k**2 decay of continuous but kinked data` |
| 800 | `6bcfc6fd` | `Rule` | `Decay rate and smoothness` | `a periodic image with continuous derivatives up to order r-1 and a jump in the r-th derivative has coefficients decaying like abs(k)**(-(r+1)) along the axes; a non-periodic image has r = 0 across the border` |
| 801 | `c25e82fb` | `Rule` | `Consequences` | `the cross corrupts spectral measurements (power spectra, texture and blur estimation), deconvolution and phase correlation; it dominates the high frequencies for images with brightness differences between opposite borders` |
| 802 | `6e58d1b8` | `Rule` | `Zero padding` | `padding the array with zeros makes the periodic extension discontinuous at the image-to-zero border unless the image tapers to zero; it does not remove the cross but changes its orientation and strength` |
| 803 | `d7c0b7ad` | `Rule` | `Mirror (symmetric) padding` | `extending the image by even reflection gives a continuous periodic extension (no jumps, but a kink); the DFT of the 2M x 2N mirrored image is the DCT-II up to phase factors (verified: 4*e**(i*pi*k/(2M))*e**(i*pi*l/(2N))*C[k,l])` |
| 804 | `29ec18a3` | `Rule` | `Windowing` | `multiplying by a taper (Hann, Tukey, Kaiser) removes the borders' discontinuity at the cost of modifying the content and broadening the spectral peaks; the windowed spectrum is the spectrum convolved with the window spectrum` |
| 805 | `e538bdcc` | `Rule` | `Edge tapering for deconvolution` | `blend the border region with its blurred version (edgetaper) or with a smooth interpolation so the periodic extension is smooth` |
| 806 | `a0fce81e` | `Rule` | `Symmetric versus antisymmetric extension` | `the DCT-I, II (even) and DST (odd) extensions correspond to Neumann and Dirichlet boundary conditions; for a symmetric kernel and symmetric extension, filtering by DCT is exact on the extended image` |


#### P24.C02 Periodic-Plus-Smooth Decomposition (Moisan 2011)  (leaves 807..816, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 807 | `0adae9a3` | `Rule` | `Periodic-plus-smooth idea` | `decompose u = p + s with p periodic (no border jumps in the periodic extension) and s smooth, where the spectrum of u is replaced by that of p to remove the cross` |
| 808 | `49bc2cfb` | `Rule` | `Border-jump image` | `v[m,n] contains the jumps across the borders: v[0,n] = u[M-1,n] - u[0,n], v[M-1,n] = u[0,n] - u[M-1,n] and the same for columns (v is zero in the interior and sums to zero)` |
| 809 | `55ac944a` | `Rule` | `Smooth component` | `S[k,l] = V[k,l]/(2*cos(2*pi*k/M) + 2*cos(2*pi*l/N) - 4) for (k,l) != (0,0) and S[0,0] = 0, where V = DFT2(v); s = IDFT2(S)` |
| 810 | `42edcf9b` | `Rule` | `Periodic component` | `p = u - s` |
| 811 | `6bde5d38` | `Rule` | `Defining property` | `the periodic 5-point discrete Laplacian of p equals the Neumann (border-clamped) Laplacian of u, so p has the same interior Laplacian as u and no border jumps (verified exactly on a 6x8 array)` |
| 812 | `c8a09d0a` | `Rule` | `Mean preservation` | `sum(p) = sum(u) because S[0,0] = 0 (verified)` |
| 813 | `c2b1a4c1` | `Rule` | `Solvability` | `V[0,0] = 0 holds because the jumps sum to zero, so the Poisson problem Laplacian(s) = v has a solution` |
| 814 | `9fb1496d` | `Rule` | `Periodic-plus-smooth cost` | `two FFT2 (one forward for v and one inverse for s) plus the forward FFT2 of p for the final spectrum: three FFT2 total` |
| 815 | `cfa0e65b` | `Rule` | `Periodic-plus-smooth use` | `replace the DFT of u by the DFT of p when computing power spectra, estimating blur or noise, and in phase correlation; unlike windowing, p equals u up to a smooth correction that does not alter the high-frequency content` |
| 816 | `5c71b1aa` | `Rule` | `Relation to Neumann/DCT approach` | `the DCT of u corresponds to mirror extension; periodic-plus-smooth keeps the full complex DFT and its phase information, which the DCT does not` |


### Part P25 — FALLBACK AND APPROXIMATION METHODS: MULTIDIMENSIONAL DFT/FFT  (leaves 817..949)


#### P25.C01 Diagnosis and Method Selection  (leaves 817..827, 11 leaves)

| ord | key | kind | expression | method and criterion |
|---:|:---|:---|:---|:---|
| | | | **Which method applies** | |
| 817 | `e40b3646` | `Row` | `Dense uniform grid, all bins needed, total size N = prod N_r` | `exact FFT with a 5-smooth (real) or 11-smooth (complex) padded length per axis, nominal cost 5*N*log2(N) flops and memory-bandwidth bound; no fallback needed` |
| 818 | `d7d5982e` | `Row` | `Only P of the N output bins needed, in a block or on a strided set` | `transform decomposition (pruned FFT): first P outputs of an N = P*L DFT cost about N*log2(P) instead of N*log2(N), verified identity below; single bins by Goertzel or direct summation in O(N)` |
| 819 | `30198822` | `Row` | `Dense output on a sub-band with a finer frequency step` | `zoom transform by the chirp-z (Bluestein) algorithm per axis, O((N + K)*log(N + K)) for K output points, exact` |
| 820 | `6457d3d2` | `Row` | `Samples or output frequencies off the uniform grid` | `nonuniform FFT (NUFFT) of type 1, 2 or 3 with a prescribed tolerance eps, O(N*log N + M*w**d)` |
| 821 | `3e79437d` | `Row` | `Spectrum is k-sparse with k much smaller than N` | `sparse FFT (bucketing by subsampling aliasing, hashing, phase decoding) with O(k*log N) cost in the noiseless case; beneficial only for k below about 1e-3 of N because of large constants` |
| 822 | `f21e9ffc` | `Row` | `Dimension d >= 4 and N**d too large to store` | `rank-1 lattice FFT on a frequency set I, hyperbolic-cross or sparse-grid FFT, tensor-train/Tucker transforms, or randomised features; for example 256**4 = 4,294,967,296 elements need 64 GiB in complex128` |
| 823 | `ae1eb61e` | `Row` | `Data smooth but not periodic` | `Fourier continuation, Chebyshev (DCT-I) transform, or mirror extension with the DCT instead of the plain DFT, to avoid the 1/abs(k) Gibbs/cross decay` |
| 824 | `e4095d76` | `Row` | `Convolution with a very large or spatially varying kernel` | `partitioned overlap-save, low-rank separable approximation, fast Gauss/multipole methods, NUFFT-based fast summation` |
| 825 | `8f870ca5` | `Row` | `Repeated application of the Gram operator A^H*A of a nonuniform Fourier operator` | `Toeplitz embedding into a (2N)**d circulant, 2 FFTs per application, no gridding` |
| 826 | `dd041a40` | `Row` | `Result needed at high dynamic range or certified` | `compensated or extended precision twiddles, ball arithmetic, or integer-exact NTT convolution` |
| 827 | `6c79ad8e` | `Row` | `Hardware or precision limited` | `single or half precision with the error models of the numerical-error part; error-corrected splitting of fp32 data into fp16 pairs when only fp16 units are fast` |


#### P25.C02 Exact-Method Extensions (Pruned, Partial and Zoom Transforms)  (leaves 828..844, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 828 | `62e6fbf0` | `Rule` | `Transform decomposition for the first P outputs` | `with N = P*L, X[j] = sum_(n2=0..L-1) W_N**(n2*j)*Y_n2[j], j = 0..P-1, where Y_n2 is the P-point DFT of the decimated sequence x[L*n1 + n2]; cost L DFTs of length P plus N twiddle multiply-adds, about N*log2(P) (Markel 1971; Sorensen and Burrus 1993; verified N = 24, P = 4)` |
| 829 | `337b8b7f` | `Rule` | `Output subsampling by folding` | `X[L*j] = sum_(n1=0..P-1) (sum_(l=0..L-1) x[n1 + P*l])*W_P**(n1*j), a P-point DFT of the folded sequence after N additions (verified N = 24, P = 4); the 2D version folds both axes and is the aliasing sum of the decimation theorem` |
| 830 | `2e95ebf5` | `Rule` | `2D low-frequency block` | `the central P1 x P2 block of an M x N 2D DFT follows by applying the 1D transform decomposition along each axis in turn, cost about M*N*log2(P1*P2) instead of M*N*log2(M*N)` |
| 831 | `221e78d2` | `Rule` | `Input pruning` | `for an input with only the first Q of N entries nonzero the first-stage DFTs of a decimation-in-time FFT see only Q nonzero inputs; cost about N*log2(Q) (Sreenivas and Rao 1979)` |
| 832 | `ec24e499` | `Rule` | `Pruning gains vanish for dense outputs` | `pruned algorithms win only when P or Q is at most about a quarter of N; for P near N the plain FFT is faster because of the extra twiddle multiplications` |
| 833 | `b415eb49` | `Rule` | `Goertzel recursion for one bin` | `X[k] = y[N] with the second-order recurrence y[n] = x[n] + 2*cos(2*pi*k/N)*y[n-1] - y[n-2], cost N real multiplications per real input per bin, numerically stable for moderate N; a 2D single bin X[k,l] costs M*N + M multiply-adds by the separable sum` |
| 834 | `360cad04` | `Rule` | `Many bins` | `Goertzel for P bins costs O(N*P), faster than the FFT only for P below about 5*log2(N) bins` |
| 835 | `7dca8ee5` | `Rule` | `Chirp-z (Bluestein) zoom transform` | `X_alpha[k] = sum_n x[n]*exp(-2*pi*i*alpha*n*k) for real alpha and any K outputs via the identity n*k = (n**2 + k**2 - (k-n)**2)/2, three FFTs of length at least N + K - 1; arbitrary band and resolution, exact (verified for alpha = 0.37)` |
| 836 | `08a6b0b5` | `Rule` | `Separable 2D zoom` | `apply the chirp-z transform per axis, cost O((M + K1)*N*log + ...) for a K1 x K2 output; used to refine spectral peaks and for the upsampled-DFT registration of the phase-correlation part` |
| 837 | `b73ee6cd` | `Rule` | `Sliding window DFT` | `X_(t+1)[k] = (X_t[k] - x[t] + x[t+N])*exp(2*pi*i*k/N) updates one bin of the DFT of a window of length N moved by one sample in O(1) (verified); in 2D, moving the window by one column updates all M*N bins in O(M*N) after one length-M DFT per entering and leaving column` |
| 838 | `0a506200` | `Rule` | `Sliding DFT stability` | `the recursion has poles on the unit circle so rounding errors accumulate without decay (random walk growth); damped versions use a factor r slightly below 1 with a compensating zero, or periodic re-initialisation` |
| 839 | `2f7876ba` | `Rule` | `Zoom limitation` | `interpolation of the spectrum is not exact; only zero padding (trigonometric interpolation) and chirp-z reproduce the exact DTFT samples of the finite array` |
| 840 | `7c82161c` | `Rule` | `Exact integer 2D transform` | `for integer data the nD number-theoretic transform over a suitable prime avoids rounding; used when exact convolutions are required` |
| 841 | `fa3c5afe` | `Rule` | `Hermitian packing reduces the work` | `for real data use the r2c transform (half spectrum) and pack two real images into one complex transform; both are exact` |
| 842 | `b50ff4c6` | `Rule` | `Prime-length axes` | `Rader's algorithm turns a length-p DFT into a cyclic convolution of length p-1 and Bluestein's algorithm into a linear convolution; either is exact (see sibling T02)` |
| 843 | `efa505b1` | `Rule` | `Splitting an axis` | `when an axis length has a large prime factor the Good-Thomas or Cooley-Tukey map splits it before Rader or Bluestein, so large prime factors are the only bottleneck` |
| 844 | `b2b34947` | `Rule` | `Four-step and six-step splitting for out-of-core arrays` | `treat the nD transform as batches of 1D transforms of cache-sized lines with two or three transpositions` |


#### P25.C03 Nonuniform FFT (NUFFT) in 2D and 3D  (leaves 845..869, 25 leaves)

| ord | key | kind | expression | specification |
|---:|:---|:---|:---|:---|
| | | | **Problems** | |
| 845 | `a308a4c2` | `Row` | `Type 1 (nonuniform points to uniform modes)` | `f[k] = sum_(j=1..M) c_j*exp(i*sigma*k.x_j) for modes k in the integer box [-N_1/2, N_1/2) x ... x [-N_d/2, N_d/2), sigma = +1 or -1, points x_j in [-pi, pi)**d (points outside are folded modulo 2*pi)` |
| 846 | `f24ff453` | `Row` | `Type 2 (uniform modes to nonuniform points)` | `c_j = sum_k f[k]*exp(i*sigma*k.x_j), the adjoint-type problem` |
| 847 | `ab9cc1ae` | `Row` | `Type 3 (nonuniform to nonuniform)` | `f_s = sum_j c_j*exp(i*sigma*s.x_j) for arbitrary frequencies s and points x_j` |
| 848 | `31b63d81` | `Row` | `Direct cost` | `O(M*N_1*...*N_d) for types 1 and 2 and O(M*K) for type 3 with K targets; quadratic in the problem size` |
| | | | **Algorithm (three steps)** | |
| 849 | `e61700d4` | `Row` | `Type 1` | `(1) spread the strengths to a fine grid of n_r = sigma_up*N_r points per axis with a compact kernel phi of width w grid points (w**d points per source); (2) FFT of size n_1*...*n_d; (3) divide each output mode by the kernel's Fourier transform phi_hat(k) and keep the central N_r modes` |
| 850 | `e917058d` | `Row` | `Type 2` | `the transposed steps: pre-correct f[k] by 1/phi_hat, zero-pad to the fine grid, inverse FFT, interpolate to the points with the same kernel (w**d points per target)` |
| 851 | `e81703fa` | `Row` | `Type 3` | `spreading onto a fine grid, a type-2-like step onto the target frequencies after a rescaling of x and s that makes the transform uniform; cost O(n**d*log n + M*w**d + K*w**d)` |
| 852 | `cdd47099` | `Row` | `Total cost (types 1, 2)` | `O(sigma_up**d*N**d*log(sigma_up**d*N**d) + M*w**d) with N**d = N_1*...*N_d modes (the grid FFT plus the spreading)` |
| | | | **Kernels and accuracy** | |
| 853 | `11b6a075` | `Row` | `Exponential of semicircle (ES) kernel` | `phi(z) = exp(beta*(sqrt(1 - z**2) - 1)) for abs(z) <= 1, 0 otherwise, with z = 2*(x - grid point)/(w*h) (Barnett, Magland and af Klinteberg 2019)` |
| 854 | `a5d928ba` | `Row` | `ES parameters for sigma_up = 2` | `width w = ceil(log10(1/eps)) + 1 and beta = 2.30*w; the relative l2 error of the type-1 transform is about eps (1D check with random points: w = 4, 6, 8, 10, 12 gave errors 6.6e-4, 7.2e-6, 6.8e-8, 1.3e-9, 1.6e-11)` |
| 855 | `1c14ec30` | `Row` | `Error law of the ES kernel` | `the aliasing error decreases like exp(-pi*w*sqrt(1 - 1/sigma_up)) with the kernel width w in grid points, so smaller upsampling sigma_up (1.25) needs a larger w (about ln(1/eps)/(pi*sqrt(1 - 1/sigma_up))) but a smaller FFT and memory by (sigma_up/2)**d` |
| 856 | `c343028e` | `Row` | `Kaiser-Bessel kernel` | `phi(z) = I_0(beta*sqrt(1 - z**2))/I_0(beta) with the Beatty-Nishimura-Pauly shape beta = pi*sqrt((w/sigma_up)**2*(sigma_up - 1/2)**2 - 0.8) (Beatty et al. 2005) for oversampling sigma_up >= 1.25` |
| 857 | `572057ff` | `Row` | `Gaussian kernel` | `phi(x) = exp(-x**2/(4*tau)) with width tied to tau (Dutt and Rokhlin 1993; Greengard and Lee 2004); needs a wider support than ES or Kaiser-Bessel at the same tolerance` |
| 858 | `370517a6` | `Row` | `Min-max interpolation` | `choose interpolation weights per point by minimising the worst-case error over data of unit norm (Fessler and Sutton 2003); smaller error at fixed w than a fixed kernel but requires a precomputed table or local least-squares solves` |
| 859 | `0f2fa007` | `Row` | `Limits of double precision` | `the achievable error is about 1e-14 to 1e-15 since the kernel width saturates near 16 points and rounding enters` |
| | | | **Implementation and cost control** | |
| 860 | `e69be114` | `Row` | `Sorting of sources` | `binning the points on blocks of the fine grid (bin sorting) gives cache-friendly spreading; unsorted points in 3D make the spreading step memory bound` |
| 861 | `13b13b84` | `Row` | `Parallel and GPU spreading` | `atomic additions with collisions, or subproblem decomposition with a shared-memory tile per bin (output-driven or input-driven blocking), the dominant optimisation of GPU NUFFT libraries` |
| 862 | `9302f591` | `Row` | `Interpolation versus spreading cost` | `per point w**d multiply-adds, i.e. 125 to 4096 for w = 5 to 16 in 3D, which dominates the FFT cost for large M` |
| 863 | `422fa8d5` | `Row` | `Density compensation` | `for iterative gridding reconstruction weights w_j are found by the Pipe-Menon fixed point w <- w/(C*w) with C the spreading-interpolation operator (Pipe and Menon 1999), approximating the Voronoi cell areas for radial and spiral sampling` |
| 864 | `dda1b67c` | `Row` | `Toeplitz embedding of the normal operator` | `the Gram operator A^H*A of the type-2/type-1 pair is block Toeplitz with Toeplitz blocks, applied through a (2N)**d circular convolution with a precomputed kernel (the BTTB embedding verified in the separability part); cost 2 FFTs of size (2N)**d per CG iteration instead of one NUFFT pair (Fessler et al. 2005; Wajer and Pruessmann 2001)` |
| 865 | `3b9ef6f2` | `Row` | `Inverse NUFFT` | `recover Fourier coefficients from nonuniform samples by the conjugate gradient method on the normal equations A^H*A f = A^H*c with density weights; convergence is governed by the sampling density (Kunis and Potts; Fourier frames)` |
| 866 | `e9d8684d` | `Row` | `Polar and pseudo-polar DFT by NUFFT` | `evaluate the 2D DFT at polar frequencies by a type-2 NUFFT, O(N**2*log N + number of samples*w**2), the standard route to filtered back-projection by Fourier-slice (see the polar part)` |
| 867 | `522a45cc` | `Row` | `Accuracy check` | `verify a NUFFT run against the direct sum on a random subset of about 100 output modes; the relative l2 error should be near the requested eps` |
| 868 | `2eda496e` | `Row` | `Failure mode` | `clustered points with large dynamic range of density or points with extremely small fractions of the box break bin-based load balancing but not accuracy; if the sampling is too sparse for the number of modes the inverse problem is ill-conditioned even though the forward type-1 transform is accurate` |
| 869 | `54fbcac6` | `Row` | `Singular kernels in fast summation` | `the NFFT-based fast summation sum_j c_j*K(x - x_j) replaces K by a trigonometric polynomial (regularised near the origin and boundary) and uses a type-1 and type-2 pair, giving O(N log N + M) for Gaussian, Coulomb and other kernels (Potts, Steidl and Tasche)` |


#### P25.C04 Sparse nD FFT, Rank-1 Lattices and Hyperbolic Crosses  (leaves 870..883, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 870 | `5d082ab3` | `Rule` | `Bucketing by subsampling` | `subsampling the array by (L1, L2) aliases the spectrum into P1 x P2 buckets with P_r = N_r/L_r, Y[b] = (1/(L1*L2))*sum of the X[k,l] with k = b1 mod P1 and l = b2 mod P2 (the decimation theorem, verified)` |
| 871 | `ca7d6e69` | `Rule` | `Isolated frequency decoding` | `when exactly one frequency (k,l) falls in a bucket, the DFTs of the arrays shifted by (1,0) and (0,1) give Y_shift/Y = exp(2*pi*i*k/M) and exp(2*pi*i*l/N), so k, l and the value X[k,l] = L1*L2*Y[b] are read off in O(1) per bucket (noiseless; verified for three frequencies on a 16 x 12 array with L = (4,3))` |
| 872 | `9fa8c652` | `Rule` | `Collision handling` | `permute the spectrum by a random dilation and shift (x[sigma*n + tau] has the spectrum permuted by sigma**(-1) with random phases, verified in the index-scaling identity) and repeat the bucketing; iteratively subtract found frequencies from the buckets` |
| 873 | `0c9a500c` | `Rule` | `Complexity of sparse FFT` | `exactly k-sparse signals in O(k*log N) time and samples, general signals in O(k*log N*log(N/k)) (Hassanieh, Indyk, Katabi and Price 2012, nearly optimal); practical implementations are faster than a tuned FFT only for N large and k below about 1e-3 of N` |
| 874 | `4c06c933` | `Rule` | `FFAST` | `co-prime or Chinese-remainder subsampling with a sparse-graph (peeling) decoder recovers a k-sparse spectrum with O(k) samples and O(k*log k) operations for sublinear sparsity in the noiseless setting (Pawar and Ramchandran)` |
| 875 | `291cb131` | `Rule` | `Sparse FFT in d dimensions` | `Indyk and Kapralov (2014) reduce the d-dimensional problem on N_1 x ... x N_d to O(k*log N) samples for constant d with a 2**O(d) factor, using random sub-lattice hashing; the dependence on d is exponential, so the method is for small d` |
| 876 | `a80a562f` | `Rule` | `Sparsity assumption check` | `the method is invalid for compressible but not exactly sparse spectra of images; sparse transforms of natural images in the DFT basis are not sparse, only in wavelet or total-variation sense` |
| 877 | `a7b5c82d` | `Rule` | `Rank-1 lattice` | `Lambda(z, M) = {(j*z/M) mod 1 : j = 0..M-1} with generating vector z in Z**d; a trigonometric polynomial with frequency set I (finite subset of Z**d) is evaluated on it by f(x_j) = sum_l g_l*exp(2*pi*i*l*j/M), g_l = sum_(k in I, k.z = l mod M) f_hat_k, one 1D FFT of length M plus d*abs(I) operations (verified for a 45-frequency set with M = 64, z = (1,28))` |
| 878 | `e3194607` | `Rule` | `Reconstructing rank-1 lattice` | `if k.z mod M is injective on I the coefficients are recovered from the M samples by f_hat_k = (1/M)*sum_j f(x_j)*exp(-2*pi*i*k.z*j/M), one 1D FFT of length M (verified); needs M >= abs(I)` |
| 879 | `f27bcfc1` | `Rule` | `Rank-1 lattice search` | `the generating vector is found by component-by-component search to make k.z mod M injective on I - I or I (Kaemmerer 2014; Kaemmerer, Potts and Volkmer 2015); M is of order abs(I) to abs(I)**2 for general I and close to abs(I) for hyperbolic cross sets with tuned z` |
| 880 | `68820896` | `Rule` | `Hyperbolic cross` | `I = {k : prod_r max(1, abs(k_r)) <= N} has about 2*N*(log N)**(d-1)/(d-1)!-type size (up to constants) versus N**d for the full grid, with comparable approximation power for functions of bounded mixed smoothness` |
| 881 | `1115d200` | `Rule` | `Sparse-grid FFT` | `the combination technique sums anisotropic full-grid FFTs of sizes 2**(l_1) x ... x 2**(l_d) over levels with sum l_r = n + d - 1 - q, with total points O(2**n*n**(d-1)) instead of 2**(n*d); the FFTs are exact and the combination error is that of the sparse-grid interpolation` |
| 882 | `8be96016` | `Rule` | `Smoothness and sparse-grid validity` | `sparse and hyperbolic grids need mixed Sobolev smoothness; for isotropic non-smooth data (edges) they offer no benefit` |
| 883 | `19247446` | `Rule` | `Dimension scaling of memory` | `a full grid of side N in dimension d stores N**d values; at d = 4, N = 256 that is 64 GiB in complex128; a hyperbolic-cross grid with the same resolution stores a few million` |


#### P25.C05 Low-Rank and Tensor-Train Transforms  (leaves 884..892, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 884 | `4b1a2f2e` | `Rule` | `Exactness for low rank` | `if x = sum_(i=1..R) a_i b_i^T then X = sum_i DFT(a_i) DFT(b_i)^T exactly; cost R*(M*log M + N*log N) and storage R*(M + N) instead of M*N*log(M*N) and M*N` |
| 885 | `65e366f8` | `Rule` | `Truncation error` | `the best rank-R approximation x_R (singular value decomposition) satisfies \|\|x - x_R\|\|_F**2 = sum_(i>R) sigma_i**2 (Eckart-Young) and by Parseval \|\|X - X_R\|\|_F = sqrt(M*N)*\|\|x - x_R\|\|_F, so the spectral error follows the singular value tail` |
| 886 | `18eb662a` | `Rule` | `Adaptive cross approximation and skeleton decompositions` | `build x approx C*U**(-1)*R from R sampled columns and rows with O(R*(M + N)) evaluated entries and no full array, then transform the factors; error is near the best rank-R error under maximum-volume pivoting` |
| 887 | `640d4948` | `Rule` | `Tucker format` | `x = G x_1 U_1 x_2 U_2 ... x_d U_d has the nD DFT G x_1 (F_1*U_1) ... x_d (F_d*U_d), since mode products commute with the Kronecker factors; cost sum_r r_r*N_r*log N_r plus the core, rank unchanged` |
| 888 | `3eecb1a4` | `Rule` | `Tensor-train format` | `for x with cores G_r[i_r] (r_(r-1) x r_r matrices) the nD DFT has TT cores sum_(i_r) F_r[k_r, i_r]*G_r[i_r], one 1D DFT along the mode index of each core, with unchanged TT ranks (verified for a 3x4x5 tensor with ranks 2 and 3); cost sum_r r_(r-1)*r_r*N_r*log N_r` |
| 889 | `110fbf68` | `Rule` | `Quantised tensor train (QTT) FFT` | `view a length-2**d vector as a d-dimensional 2 x ... x 2 tensor; the DFT is a product of small operators with low-rank twiddle factors, so for data of low QTT rank the transform costs polynomial in d (polylog in 2**d) operations (Dolgov, Savostyanov and Khoromskij 2012); the QTT ranks of the output can grow and must be recompressed by truncated SVD sweeps` |
| 890 | `0f970a0e` | `Rule` | `Hierarchical Tucker and TT-cross` | `the same rank-preservation holds for hierarchical Tucker; when the array can only be sampled (not stored) TT-cross/DMRG-cross builds the TT approximation from O(d*N*r**2) samples` |
| 891 | `c612c950` | `Rule` | `When low rank fails` | `images with sharp oriented edges and textures have slowly decaying singular values; the benefit appears for smooth, separable-like fields (kernels, PDE coefficients, smooth physical fields)` |
| 892 | `a1f06d31` | `Rule` | `Butterfly and hierarchical factorisations for oscillatory kernels` | `the type-3-like transform exp(i*s.x) restricted to boxes of x and s with area product proportional to the box count has numerically low rank blocks, giving O(N log N) application with a recursive butterfly factorisation (O'Neil, Woolfe and Rokhlin 2010; Candes, Demanet and Ying 2009)` |


#### P25.C06 Randomised and Sketching Methods for Large Images  (leaves 893..901, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 893 | `a41eb9bd` | `Rule` | `Subsampled randomised Fourier transform (SRFT)` | `Omega = sqrt(n/l)*D*F*S with D a diagonal of random unit-modulus entries, F the DFT, S a random selection of l columns; Y = A*Omega costs O(m*n*log l) with a pruned FFT (O(m*n*log n) with a full FFT) and is used as the sketch in randomised range finders for low-rank approximation of large images (Woolfe, Liberty, Rokhlin and Tygert 2008; Halko, Martinsson and Tropp 2011)` |
| 894 | `206fb9b5` | `Rule` | `SRFT oversampling` | `l of order (k + log n)*log k columns suffice for a rank-k approximation with high probability; the error is within a modest factor of the optimal (Halko, Martinsson and Tropp 2011, Section 11)` |
| 895 | `9086b0f4` | `Rule` | `Count sketch and TensorSketch` | `the count sketch of a tensor product x tensor y is the circular convolution of the count sketches of x and y, computed by the FFT in O(D*log D) per factor; TensorSketch approximates polynomial kernels and Kronecker products without forming them (Pham and Pagh 2013)` |
| 896 | `aa762a5b` | `Rule` | `Compressed matrix multiplication` | `the sum of outer products A*B^T is sketched by FFT-based convolutions of count sketches of columns and rows (Pagh 2013), cost O(nnz + D*log D) per sketch` |
| 897 | `f1758a2d` | `Rule` | `Random Fourier features` | `for a shift-invariant kernel k(x - y) = E exp(i*w.(x - y)) with w drawn from its spectral density (Bochner), D random features give uniform kernel error O(1/sqrt(D)) with logarithmic factors (Rahimi and Recht 2007); Fastfood replaces the dense Gaussian matrix by products of Hadamard and diagonal matrices to cost O(D*log d) per sample (Le, Sarlos and Smola 2013)` |
| 898 | `f3bac39e` | `Rule` | `Compressive Fourier sampling` | `for an s-sparse (or compressible) signal observe m randomly chosen 2D or 3D Fourier coefficients and recover by l1 minimisation or iterative thresholding with 2 FFTs per iteration; the restricted isometry property holds with m of order s*log**4 N (Rudelson and Vershynin 2008, later improved to s*log**2 s*log N), used in accelerated MRI with variable-density sampling` |
| 899 | `5232fd6b` | `Rule` | `Stochastic spectral estimation` | `the 2D periodogram of a stationary random field has standard deviation equal to its mean in every bin regardless of array size (it is an exponential variable, checked for white noise: mean 1.006, std 1.012); consistent estimates average K independent blocks (Bartlett, variance divided by K) or overlapping Hann-windowed blocks (Welch)` |
| 900 | `9f4d67a6` | `Rule` | `Stochastic trace and diagonal estimation` | `for functions of a BCCB operator tr f(A) = sum_(k,l) f(lambda[k,l]) is exact by FFT; for general operators with fast FFT-based matvecs, Hutchinson probing with random sign vectors gives unbiased trace estimates with variance 2*(\|\|A\|\|_F**2 - sum A_ii**2)` |
| 901 | `a75dad4b` | `Rule` | `Randomised preconditioners from sketches` | `sketch-and-precondition for least squares with SRFT embeddings reduces the problem size to O(n log n) rows with a condition number independent of the original conditioning (Rokhlin and Tygert 2008; Avron, Maymounkov and Toledo 2010, Blendenpik)` |


#### P25.C07 FFT-Accelerated Solvers  (leaves 902..920, 19 leaves)

| ord | key | kind | expression | specification |
|---:|:---|:---|:---|:---|
| | | | **Direct Fourier-diagonal solvers** | |
| 902 | `303f7544` | `Row` | `Periodic constant-coefficient problems` | `on a periodic grid any constant-coefficient linear operator is diagonal in the DFT basis: (alpha*I - Delta_h)u = f is solved by U[k,l] = F[k,l]/(alpha + 4*sin(pi*k/M)**2 + 4*sin(pi*l/N)**2)/h**2 style scaling, cost 2 FFT2 (the 5-point multiplier verified)` |
| 903 | `1250bb12` | `Row` | `Singular Poisson problem` | `for pure Poisson the mean mode is singular: solvable only if F[0,0] = 0 (zero-mean right-hand side) and the solution is defined up to a constant, U[0,0] set to 0` |
| 904 | `0a058a75` | `Row` | `Dirichlet boundary conditions` | `the second-difference matrix tridiag(1,-2,1) of size N has eigenvalues -4*sin(pi*j/(2*(N+1)))**2 and eigenvectors sin(pi*j*i/(N+1)), j = 1..N (verified); the 2D 5-point Poisson problem is solved by DST-I along both axes with eigenvalues -4*sin(pi*j/(2*(M+1)))**2 - 4*sin(pi*k/(2*(N+1)))**2, cost O(M*N*log(M*N))` |
| 905 | `b160d042` | `Row` | `Neumann (cell-centred reflexive) conditions` | `the matrix with end entries -1 has eigenvalues -4*sin(pi*k/(2*N))**2 and eigenvectors cos(pi*k*(i + 1/2)/N), k = 0..N-1 (verified), diagonalised by DCT-II; the zero eigenvalue at k = 0 needs the compatibility condition` |
| 906 | `e861ea1a` | `Row` | `Mixed boundary conditions per axis` | `use DFT for the periodic axis, DST for Dirichlet axes and DCT for Neumann axes; the Kronecker structure makes the solver a product of per-axis transforms, as implemented in FISHPACK-style Helmholtz solvers` |
| 907 | `599897dc` | `Row` | `Cyclic reduction and FACR` | `Hockney's FACR(l) combines l steps of cyclic reduction with Fourier analysis in the other direction and costs O(N**2*log log N) for an N x N grid (Hockney 1965; Buneman 1969 for stability)` |
| 908 | `f0cec460` | `Row` | `Spectral differentiation error` | `for functions analytic in a strip of half-width a the pseudo-spectral derivative converges geometrically with the grid size, error of order exp(-a*N/2) per axis; for functions with a discontinuous derivative of order r the error decays algebraically like N**(-r)` |
| | | | **Free-space and open-boundary solvers** | |
| 909 | `01c10b92` | `Row` | `Hockney free-space Poisson` | `zero-pad the source to (2N)**d, convolve with the sampled Green's function by FFT and keep the physical region; exact for the discrete convolution but with first-order error from the kernel singularity at the origin and 2**d memory` |
| 910 | `79f3a25e` | `Row` | `Truncated Green's function (Vico, Greengard and Ferrando 2016)` | `replace 1/(4*pi*r) in 3D by its truncation at radius L; its Fourier transform is (1 - cos(L*abs(k)))/abs(k)**2, smooth and known in closed form, giving spectral accuracy with only 2x padding per axis (L at least the largest source-target distance)` |
| 911 | `007c9fb6` | `Row` | `James-Lackner and Fourier-Bessel spectral variants` | `solve free-space or mixed problems by combining DST/DCT solves with boundary-layer corrections, giving O(N log N) with high order` |
| | | | **Krylov and preconditioned iterations** | |
| 912 | `df35a1f7` | `Row` | `BCCB solves` | `direct: the inverse is a pointwise division in the spectrum; BCCB matvec costs 3 FFT2 with a precomputed spectrum of the kernel` |
| 913 | `0b1487ae` | `Row` | `BTTB systems by CG` | `each CG iteration costs one BTTB matvec through the (2M) x (2N) BCCB embedding (verified), O(M*N*log(M*N)); iterations scale with sqrt(cond)` |
| 914 | `c44e451a` | `Row` | `Circulant preconditioners` | `T. Chan's optimal circulant c_j = ((n-j)*t_j + j*t_(j-n))/n minimises \|\|C - T\|\|_F over circulants (verified numerically for n = 7) and Strang's circulant copies the central diagonals; for positive generating functions in the Wiener class the preconditioned CG converges superlinearly in 1D (R. Chan and Strang 1989; Chan and Yeung 1992)` |
| 915 | `84fd670c` | `Row` | `Multilevel preconditioning obstruction` | `for multilevel (BTTB, d >= 2) Toeplitz systems no circulant-like preconditioner can give superlinear convergence in general (Serra Capizzano and Tyrtyshnikov 1999); the iteration count stays bounded for well-conditioned generating functions but not independent of the size for ill-conditioned ones` |
| 916 | `2b5fba06` | `Row` | `Fourier-based preconditioners for variable coefficients` | `the constant-coefficient operator (for example the Laplacian) inverted by FFT preconditions the variable-coefficient problem; iteration counts are bounded by the coefficient contrast` |
| | | | **Pseudo-spectral PDE and time stepping** | |
| 917 | `de57743a` | `Row` | `Orszag 2/3 dealiasing rule` | `for a quadratic nonlinearity on an N-point periodic grid keep modes abs(k) < N/3 (or pad to 3N/2 points before multiplying); then every retained mode of the product is exact (verified: N = 24, modes up to 7), whereas keeping modes up to 10 gives aliased errors in retained modes` |
| 918 | `afc383a3` | `Row` | `Cubic nonlinearities` | `the analogous rule keeps abs(k) < N/4 (or pads to 2N) for cubic terms` |
| 919 | `9d18017a` | `Row` | `Exponential time differencing (ETDRK4)` | `for u_t = L*u + N(u) with L diagonal in Fourier space the Cox-Matthews scheme uses phi-functions of h*L; their evaluation near zero eigenvalues suffers cancellation and is stabilised by contour integrals in the complex plane (Kassam and Trefethen 2005)` |
| 920 | `6a2789d8` | `Row` | `Integrating factor and split-step` | `the linear part is advanced exactly in Fourier space (split-step Fourier method for the nonlinear Schroedinger equation, second order with Strang splitting, one FFT pair per sub-step)` |


#### P25.C08 Huge Kernels and Approximate Convolution  (leaves 921..933, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 921 | `9c34f56c` | `Rule` | `Uniformly partitioned overlap-save` | `split the kernel into K blocks of size B, keep their spectra, store the last K input-block spectra (frequency-domain delay line) and form each output block by K complex multiply-adds per bin plus one forward and one inverse FFT; latency B, cost O(K*B + B*log B) per output block` |
| 922 | `900396af` | `Rule` | `Non-uniform partitioning` | `block sizes increasing geometrically (Gardner 1995) reduce the per-sample cost to O(log(size of kernel)) FFT work while keeping the latency of the first block` |
| 923 | `06c0c09e` | `Rule` | `Tile-size optimisation for overlap-save in 2D` | `the flop cost per output pixel of tiling with an FFT of size T x T for a P x P kernel is proportional to T**2*log2(T**2)/(T - P + 1)**2; in this flop model the optimum tile grows with P (T = 66 for P = 8, 169 for P = 16, 403 for P = 32, computed numerically), while cache sizes cap the practical tile` |
| 924 | `281a194f` | `Rule` | `Flop-count break-even versus direct convolution` | `direct filtering costs 2*P**2 flops per pixel; with 15 flops per padded FFT2 pixel times the tile factor the break-even in this model is a square kernel of about 12 x 12 (251 against 288 flops per pixel); separable kernels break even much later` |
| 925 | `f89b7f68` | `Rule` | `Low-rank separable approximation` | `replace a P x Q kernel by its truncated SVD sum_(i<=r) sigma_i*u_i*v_i^T with error \|\|h - h_r\|\|_F**2 = sum_(i>r) sigma_i**2; the filter costs r*(P + Q) multiply-adds per pixel, exact for rank-1 kernels such as Gaussians` |
| 926 | `5e83ea61` | `Rule` | `Gaussian truncation` | `a sampled Gaussian truncated at radius 4*sigma discards 6.3e-5 of the total weight per axis (5*sigma: 5.7e-7, 3.5*sigma: 4.7e-4); the per-axis tail fraction fixes the kernel support` |
| 927 | `73771aaf` | `Rule` | `Cascaded box filters` | `n successive box filters of width w approximate a Gaussian of variance n*(w**2 - 1)/12 (the variance of one discrete box is (w**2 - 1)/12, verified); each box is O(1) per pixel by running sums, so a Gaussian blur costs O(n) per pixel independent of sigma` |
| 928 | `44cbdb44` | `Rule` | `Recursive (IIR) Gaussian approximation` | `Deriche and Young-van Vliet filters of order 3 or 4 approximate the Gaussian and its derivatives with cost independent of sigma and accuracy of order 1e-3 to 1e-4 in relative l2 norm; use when sigma is large` |
| 929 | `d70c212b` | `Rule` | `Winograd minimal filtering for small kernels` | `F(2 x 2, 3 x 3) computes a 2 x 2 output tile of a 3 x 3 filter with 16 instead of 36 multiplications by nesting the one-dimensional F(2,3) algorithm with 4 multiplications instead of 6 (verified), preferred over FFT for kernels of size 3 to 5 in neural networks (Lavin and Gray 2016); numerical error grows with the tile size` |
| 930 | `fa72e0b7` | `Rule` | `Fast Gauss transform and fast multipole method` | `Gaussian or Coulomb sums sum_j c_j*K(x - x_j) over scattered points cost O(N + M) with tolerance-controlled expansion order (Greengard and Strain 1991 for Gaussians); useful when the points are not on a grid` |
| 931 | `cd921f32` | `Rule` | `Polynomial interpolation of smooth kernels` | `K(x - y) is approximated by a degree-p tensor Chebyshev interpolation in x and y, a rank p**d factorisation whose error decays geometrically in p for kernels analytic on the domain; the apply cost is O(p**d*(N + M))` |
| 932 | `64f2845f` | `Rule` | `NUFFT-based convolution on nonuniform points` | `spread, multiply by the kernel's Fourier transform, interpolate; cost of one type-1/type-2 pair, appropriate for periodic or truncated (Hockney) kernels` |
| 933 | `a3c3628f` | `Rule` | `FFT convolution error for wide dynamic range` | `the absolute error per output entry is about u*\|\|x\|\|_2*\|\|h\|\|_2, so tiny entries next to huge ones have large relative error; reduce it by splitting inputs into scaled high and low parts, exact integer NTT convolution, or direct summation for the small region` |


#### P25.C09 Non-Periodic Data and Boundary Treatments  (leaves 934..939, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 934 | `deb7017c` | `Rule` | `Fourier continuation (FC-Gram)` | `extend a smooth non-periodic function on a rectangular domain to a smooth periodic one on a larger box by blending boundary-matched Gram polynomial extensions (Bruno and Lyon 2010); cost O(N log N) with high-order accuracy and no Gibbs effect, usable with spectral PDE solvers in non-periodic boxes` |
| 935 | `81e9fb7f` | `Rule` | `Fourier extension and frames` | `approximate a smooth function on a domain by a trigonometric polynomial on a larger periodic box (Boyd 2002; Huybrechs 2010); the least squares problem is ill-conditioned but regularised solutions reach exponential accuracy down to a threshold set by the regularisation, with FFT-based fast solvers` |
| 936 | `e63ab83e` | `Rule` | `Chebyshev (DCT-I) transform for non-periodic smooth data` | `values on Chebyshev points x_j = cos(pi*j/N) map to Chebyshev coefficients by a DCT-I of size N + 1 in O(N log N) (fast Clenshaw-Curtis); the d-dimensional tensor transform is the row-column DCT-I and converges geometrically for analytic data` |
| 937 | `1013691f` | `Rule` | `Choice among transforms by boundary behaviour` | `periodic data use the DFT, even-symmetric (zero normal derivative) boundaries the DCT-II, odd (zero value) the DST, smooth non-periodic data a Chebyshev or Fourier-continuation transform` |
| 938 | `a708e665` | `Rule` | `Periodic-plus-smooth versus edge tapering` | `when only spectra (not exact signals) are needed use the periodic-plus-smooth decomposition of the padding part; its component p has the same Laplacian away from the boundary and its spectrum has no border cross` |
| 939 | `198fa146` | `Rule` | `Spectral leakage control for estimation` | `multi-taper estimation (Slepian/DPSS windows in 2D as separable products or 2D concentration problems) reduces variance and leakage, cost K FFT2 for K tapers` |


#### P25.C10 Certification, Error Control and Checks  (leaves 940..949, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 940 | `86ba3fdf` | `Rule` | `Algorithm-based fault tolerance` | `invariants of the transform give O(N) checks of an O(N log N) computation: X[0,0] = sum x, sum_(k,l) X[k,l] = M*N*x[0,0] and Parseval (all verified in this catalog); a violation beyond a few times u*sqrt(log2 N) indicates a soft error (Jou and Abraham 1986 for FFT checksum schemes)` |
| 941 | `643daac7` | `Rule` | `Round-trip and Parseval validation` | `the relative error of ifft2(fft2(x)) and of the Parseval sum should be below a small multiple of u*sqrt(log2 N); larger values point to wrong plans, incorrect padding or non-IEEE arithmetic` |
| 942 | `6ee7bb0a` | `Rule` | `Higher-precision comparison` | `compute the transform in single and double (or double and extended) precision and compare; the difference estimates the lower-precision error, which is of order u*sqrt(log2 N)*\|\|x\|\|_2 in the 2-norm` |
| 943 | `4a8a2e7c` | `Rule` | `Rigorous enclosures by ball arithmetic` | `ball arithmetic libraries implement DFTs with Cooley-Tukey, Rader and Bluestein over balls (complex intervals with midpoint and radius) and return certified enclosures at a small constant factor of the floating-point cost` |
| 944 | `6188a7da` | `Rule` | `Twiddle accuracy control` | `compute W_N**k by exact quarter-period reduction and correctly rounded sine/cosine or by high-precision tables, never by recurrences, so the transform error stays at u*sqrt(log2 N) instead of growing with N` |
| 945 | `8e65b131` | `Rule` | `NUFFT verification by direct evaluation` | `evaluate the direct sum at a random subset of 100 or more output modes (O(M) each) and report the maximum relative error against the requested tolerance` |
| 946 | `41644e69` | `Rule` | `Phase-correlation confidence` | `the peak height (1 for a perfect circular shift with a nowhere-zero spectrum, the fraction of nonzero bins otherwise) and the peak-to-sidelobe ratio indicate the reliability of the registration; low values trigger fallback to Fourier-Mellin or feature-based registration` |
| 947 | `bc39fdf1` | `Rule` | `Deconvolution conditioning check` | `compute min abs(H) and the fraction of bins below the noise-to-signal threshold before inversion; if min abs(H) is below the noise level use a regularised filter (Wiener, Tikhonov) and report the discrepancy residual` |
| 948 | `8693b7c5` | `Rule` | `Conditioning of the inverse problem versus the forward transform` | `the DFT is perfectly conditioned (unitary up to scale), so all instability in Fourier deconvolution, nonuniform inversion and registration comes from the operator H or the sampling, not from the transform itself` |
| 949 | `e8464e69` | `Rule` | `Simpler-function approximation and the functional-approximation catalog` | `smooth non-periodic data fall back on Chebyshev and spline approximations (see the polynomial and spline entries of the functional-approximation catalog), band-limited surrogates by trigonometric interpolation, and kernel approximations by random Fourier features (this part)` |


# 17. REGENERATION
Rebuild `.vfftnd` from `fftnd-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
