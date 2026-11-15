# REAL TRIGONOMETRIC DISCRETE TRANSFORMS (DCT, DST, HARTLEY) TREE CONTAINER — `DctTree` (`$std::tree::dct`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `dct-dst-hartley-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::dct` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1028 entries** of [`dct-dst-hartley-transforms.md`](./dct-dst-hartley-transforms.md) (665 table rows + 363 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16251..E16258` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a real sequence, a boundary condition or a codec setting, which DCT/DST/Hartley/MDCT variant applies, what are its matrix, properties, fast algorithm and accuracy, and which approximate form is used when the exact one is too costly?"*

```mermaid
flowchart LR
    CAT["dct-dst-hartley-transforms.md<br/>(1028 entries)"] --> BLD["DctTreeBuilder"] --> V[".vdct (mmap, CRC32C)"] --> TREE["DctTree"] --> EMIT["DctEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **19 Parts**, **74 Chapters**, **152 Groups**, **1028 Leaves** (363 rules + 665 rows), **246 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **19532 B (~19.1 KiB)**; Cold (Tier 4) = 16N: 16448 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: DctLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: DctBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: DctLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vdct` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`DctEpochGuard`); `.vdct` magic `"VDCT"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16251..E16258`)
```vetra
$struct: $state_dcttree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_dcttree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_dcttree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_dcttree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_dcttree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_dcttree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_dcttree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "dct_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dcttree_empty;
    $transition: ($from <- &$state_dcttree_empty,          $to <- &$state_dcttree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_dcttree_ingesting; }
    $transition: ($from <- &$state_dcttree_ingesting,      $to <- &$state_dcttree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_dcttree_canonicalizing; }
    $transition: ($from <- &$state_dcttree_canonicalizing, $to <- &$state_dcttree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_dcttree_phf_building; }
    $transition: ($from <- &$state_dcttree_phf_building,   $to <- &$state_dcttree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_dcttree_frozen_ready; }
    $transition: ($from <- &$state_dcttree_empty,          $to <- &$state_dcttree_mmap_readonly,  $guard <- (vdct_opened == true))            { $current_state <- &$state_dcttree_mmap_readonly; }
    $transition: ($from <- &$state_dcttree_mmap_readonly,  $to <- &$state_dcttree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_dcttree_corrupted; }
}
$struct: DctRuleNotFound        { u32 code <- 16251u; str error_id <- "E16251"; str head; str message; }
$struct: DctOutsideValidity     { u32 code <- 16252u; str error_id <- "E16252"; u32 leaf; str validity_note; str message; }
$struct: DctCatalogCorruptError { u32 code <- 16258u; str error_id <- "E16258"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { DctLeafHot, DctBranchRecord, DctLeafCold,
               $state_dcttree_empty, $state_dcttree_ingesting, $state_dcttree_canonicalizing, $state_dcttree_phf_building, $state_dcttree_frozen_ready, $state_dcttree_mmap_readonly, $state_dcttree_corrupted,
               DctRuleNotFound, DctOutsideValidity, DctCatalogCorruptError },
    $stmac:  { dct_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`dct-dst-hartley-transforms.md`](./dct-dst-hartley-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **DEFINITIONS, NORMALISATIONS AND BOUNDARY CONDITIONS OF THE EIGHT DCTS AND EIGHT DSTS** | 0 | 108 | 108 |
| P01.C01 | Kernel Family, Index Conventions and Notation | 0 | 5 | 5 |
| P01.C02 | Unnormalised Definitions of the Eight DCTs (Half-Weight Convention) | 5 | 13 | 8 |
| P01.C03 | Unnormalised Definitions of the Eight DSTs (Half-Weight Convention) | 13 | 21 | 8 |
| P01.C04 | Orthonormal Forms - Exact Scale and Endpoint Weights | 21 | 39 | 18 |
| P01.C05 | Boundary-Condition Interpretation of the Input Vector | 39 | 75 | 36 |
| P01.C06 | Period and Length of the Implied Periodic Extension | 75 | 91 | 16 |
| P01.C07 | Symmetric Extension Sequences and the DFT Relation (All 16 Types, Verified) | 91 | 108 | 17 |
| **P02** | **INVERSE RELATIONS, ORTHOGONALITY AND MATRIX FORMS** | 108 | 194 | 86 |
| P02.C01 | Inverse Pairs of the Unnormalised Transforms | 108 | 127 | 19 |
| P02.C02 | Orthonormal Matrices of Small Size (Verified Numerically) | 127 | 181 | 54 |
| P02.C03 | Orthogonality Relations and Trace Tables | 181 | 194 | 13 |
| **P03** | **EIGENSTRUCTURE: THE DCTS AND DSTS AS EIGENVECTORS OF SECOND-DIFFERENCE MATRICES** | 194 | 214 | 20 |
| P03.C01 | Ghost-Point Rule and the 16 Tridiagonal Matrices | 194 | 214 | 20 |
| **P04** | **EIGENVALUE TABLES, DISCRETE POISSON SOLVERS AND CHEBYSHEV (DCT-I) METHODS** | 214 | 263 | 49 |
| P04.C01 | Eigenvalues of the Sixteen Second-Difference Matrices for N = 8 | 214 | 232 | 18 |
| P04.C02 | Fast Poisson Solvers on a 1D Grid - Transform per Boundary-Condition Pair | 232 | 243 | 11 |
| P04.C03 | Two-Dimensional and Three-Dimensional Poisson and Helmholtz Solvers | 243 | 251 | 8 |
| P04.C04 | Chebyshev-Gauss-Lobatto Methods via the DCT-I | 251 | 263 | 12 |
| **P05** | **THE DISCRETE HARTLEY TRANSFORM** | 263 | 321 | 58 |
| P05.C01 | Definition, Inverse and Relation to the DFT | 263 | 270 | 7 |
| P05.C02 | Properties of the DHT (Circular Index Conventions) | 270 | 276 | 6 |
| P05.C03 | Convolution, Correlation and Hartley Product Theorems | 276 | 280 | 4 |
| P05.C04 | Hartley Transform Pairs for Standard Sequences | 280 | 290 | 10 |
| P05.C05 | Eigenstructure of the Hartley Matrix and Gauss-Sum Traces | 290 | 296 | 6 |
| P05.C06 | Generalised Hartley Transforms (Shifted Kernels) and Two-Dimensional Versions | 296 | 305 | 9 |
| P05.C07 | Fast Hartley Transform Algorithms and Operation Counts | 305 | 321 | 16 |
| **P06** | **MDCT, IMDCT, TDAC AND LAPPED TRANSFORMS** | 321 | 372 | 51 |
| P06.C01 | MDCT and IMDCT - Definitions, Folding and Critical Sampling | 321 | 332 | 11 |
| P06.C02 | Windows and the Princen-Bradley Condition | 332 | 347 | 15 |
| P06.C03 | MDCT Computation - DCT-IV via a Half-Length Complex FFT | 347 | 362 | 15 |
| P06.C04 | Lapped Orthogonal, Extended Lapped and Biorthogonal Transforms | 362 | 372 | 10 |
| **P07** | **FAST ALGORITHMS FOR THE DCTS AND DSTS: STRUCTURE AND OPERATION COUNTS** | 372 | 435 | 63 |
| P07.C01 | DST from DCT - Exact Reduction Identities | 372 | 380 | 8 |
| P07.C02 | Lee and Wang Recursive Algorithms (Instrumented Counts) | 380 | 422 | 42 |
| P07.C03 | Eight-Point DCT Algorithms (Verified Flow Graphs and Counts) | 422 | 435 | 13 |
| **P08** | **TWO- AND N-DIMENSIONAL DCTS AND THE JPEG 8 X 8 DCT** | 435 | 533 | 98 |
| P08.C01 | Separable 2D and nD DCT - Definitions, Matrix Form and Counts | 435 | 445 | 10 |
| P08.C02 | The JPEG 8 x 8 DCT - Exact Matrix and Worked Example | 445 | 490 | 45 |
| P08.C03 | JPEG Quantisation Tables, Quality Scaling and Zigzag Order | 490 | 520 | 30 |
| P08.C04 | JPEG Entropy-Coding Facts and Chroma-Subsampling Arithmetic | 520 | 533 | 13 |
| **P09** | **INTEGER DCT APPROXIMATIONS IN VIDEO CODING: H.264/AVC, HEVC, AV1 AND VVC** | 533 | 645 | 112 |
| P09.C01 | H.264/AVC 4 x 4 Integer Transform | 533 | 549 | 16 |
| P09.C02 | H.264 High Profile 8 x 8 Integer Transform | 549 | 561 | 12 |
| P09.C03 | HEVC Core Transform Matrices (4, 8, 16, 32 Points) | 561 | 636 | 75 |
| P09.C04 | AV1, VP9 and VVC Transform Sets (Definition Level) | 636 | 645 | 9 |
| **P10** | **ENERGY COMPACTION, CODING GAIN, THE KLT AND TOEPLITZ THEORY** | 645 | 679 | 34 |
| P10.C01 | AR(1) Model, Coding Gain and the DCT as Near-KLT | 645 | 663 | 18 |
| P10.C02 | Exact Diagonalisation - The DCT-II as the KLT of a Boundary-Modified Markov Matrix | 663 | 666 | 3 |
| P10.C03 | Toeplitz and Circulant Theory Behind Asymptotic Equivalence | 666 | 679 | 13 |
| **P11** | **NUMERICAL ACCURACY AND ERROR MODELS** | 679 | 704 | 25 |
| P11.C01 | Rounding-Error Behaviour of DCT Algorithms | 679 | 704 | 25 |
| **P12** | **LIBRARY CONVENTIONS (READ FROM THE FFTW AND SCIPY DOCUMENTATION)** | 704 | 712 | 8 |
| P12.C01 | FFTW and SciPy Definitions of the Real Even and Odd Transforms | 704 | 712 | 8 |
| **P13** | **FILTERING, INTERPOLATION AND DIFFERENTIATION IN THE DCT DOMAIN** | 712 | 723 | 11 |
| P13.C01 | Symmetric Convolution (Martucci) and Filtering with Symmetric Extension | 712 | 716 | 4 |
| P13.C02 | DCT Interpolation, Resampling and Spectral Differentiation | 716 | 723 | 7 |
| **P14** | **QUANTISATION AND RATE-DISTORTION FACTS FOR TRANSFORM CODING** | 723 | 730 | 7 |
| P14.C01 | High-Resolution Quantisation and Bit Allocation | 723 | 730 | 7 |
| **P15** | **RELATIONS TO THE DFT, DHT, WALSH-HADAMARD AND NUMBER-THEORETIC TRANSFORMS** | 730 | 737 | 7 |
| P15.C01 | Relations to the Sibling Transforms | 730 | 737 | 7 |
| **P16** | **DCT AND DST PAIRS FOR STANDARD SEQUENCES AND PROPERTIES** | 737 | 819 | 82 |
| P16.C01 | Pairs of the Half-Weight DCT-II, DCT-III and DCT-IV (k = 0..N-1) | 737 | 757 | 20 |
| P16.C02 | Properties of the Half-Weight DCT-II and DCT-IV | 757 | 765 | 8 |
| P16.C03 | Interleaved Zero-Padded Extensions - DCT-II as a DFT of Size 4N and DCT-IV of Size 8N | 765 | 771 | 6 |
| P16.C04 | Tridiagonal Matrices and Orthonormal Matrices for N = 4 and N = 5 (Verified) | 771 | 803 | 32 |
| P16.C05 | Chronology (as Commonly Cited) | 803 | 819 | 16 |
| **P17** | **ADDITIONAL CODEC AND LAPPED-TRANSFORM DATA** | 819 | 875 | 56 |
| P17.C01 | Structure of the Exact 8 x 8 DCT Matrix and JPEG Entropy Tables | 819 | 854 | 35 |
| P17.C02 | H.264 One-Dimensional Butterflies (Verified Against the Matrices) | 854 | 858 | 4 |
| P17.C03 | Lapped-Transform Coding Gains (Computed) | 858 | 864 | 6 |
| P17.C04 | MDCT of Size N = 4 (Window Length 8) - Explicit Matrices | 864 | 870 | 6 |
| P17.C05 | Raw Data Sizes of Chroma-Subsampled Frames | 870 | 875 | 5 |
| **P18** | **ADDITIONAL VERIFIED TABLES AND WORKED EXAMPLES** | 875 | 916 | 41 |
| P18.C01 | Involution Eigenvalue Multiplicities for N = 9..16 | 875 | 883 | 8 |
| P18.C02 | Orthonormal DCT-II Values for Standard 8-Point Vectors | 883 | 889 | 6 |
| P18.C03 | H.264 4 x 4 Worked Example (Verified) | 889 | 899 | 10 |
| P18.C04 | Quantised and Reconstructed JPEG Example Block (Parsed from the Reference Example) | 899 | 916 | 17 |
| **P19** | **FALLBACK AND APPROXIMATION METHODS: DCT, DST AND HARTLEY TRANSFORMS** | 916 | 1028 | 112 |
| P19.C01 | Diagnosis and Method Selection | 916 | 929 | 13 |
| P19.C02 | Pruned, Partial and Sparse Transforms | 929 | 937 | 8 |
| P19.C03 | Approximate and Multiplierless 8-Point DCTs (Measured) | 937 | 960 | 23 |
| P19.C04 | Lifting-Based Integer-to-Integer Transforms and Their Exact Invertibility | 960 | 964 | 4 |
| P19.C05 | Nonuniform DCT and NUFFT-Based Evaluation | 964 | 972 | 8 |
| P19.C06 | DCT-Domain Processing Without a Full Inverse Transform | 972 | 979 | 7 |
| P19.C07 | Rank-Structured Inputs, Updates and Structured Solves | 979 | 983 | 4 |
| P19.C08 | Learned and Adaptive Transforms with Invertibility Proofs | 983 | 991 | 8 |
| P19.C09 | Certification, Error Control and Fixed-Point Word Length | 991 | 1002 | 11 |
| P19.C10 | Adaptive Chebyshev (DCT-I) Approximation of Smooth, Rough and Singular Functions | 1002 | 1010 | 8 |
| P19.C11 | Randomised Sketching with Subsampled DCTs (SRDCT) | 1010 | 1015 | 5 |
| P19.C12 | Thresholding in the DCT Domain - Closed Forms and Partial-Sensing Iterations | 1015 | 1019 | 4 |
| P19.C13 | Distributed-Arithmetic (ROM-Based) Evaluation | 1019 | 1023 | 4 |
| P19.C14 | Quantisation Search and Entropy-Coding-Aware Methods (Quoted) | 1023 | 1028 | 5 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `dct-dst-hartley-transforms.md`, 1591 lines, SHA-256 `603b9d3607ff6b6cb8ff2ab35d74744a84bc575fd124f5b60a3395ccca20c184` |
| Table rows parsed | 665 |
| Rule lines parsed | 363 |
| **Leaves emitted below** | **1028** |
| Source pipe-lines accounted for | 887 = 665 rows + 363 rule rows + 67 header rows + 67 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1028 of 1028 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — DEFINITIONS, NORMALISATIONS AND BOUNDARY CONDITIONS OF THE EIGHT DCTS AND EIGHT DSTS  (leaves 0..107)


#### P01.C01 Kernel Family, Index Conventions and Notation  (leaves 0..4, 5 leaves)

> Scope: Exhaustive catalog of the real trigonometric discrete transforms and their inverses: the eight discrete cosine transforms DCT-I..VIII and the eight discrete sine transforms DST-I..VIII with exact definitions, half-weight and orthonormal normalisations, endpoint weights, inverse and transpose relations, orthogonality sums, traces and small exact matrices, the boundary-condition (even/odd, whole-sample/half-sample) reading of inputs and outputs, extension periods and the exact DFT identities of the symmetric extensions (lengths 2N-2, 2N, 2N-1, 2N+2, 4N-2, 4N, 4N+2, interleaved 4N and 8N forms), the ghost-point tridiagonal second-difference matrices diagonalised by each type (Strang) with eigenvalues, fast discrete Poisson/Helmholtz solvers per boundary-condition pair, Chebyshev-Gauss-Lobatto methods via the DCT-I (coefficients, Clenshaw-Curtis weights, differentiation), the discrete Hartley transform (definition, DFT relation, shift/convolution/correlation theorems, pairs, eigenstructure with Gauss-sum traces, shifted and 2D/nD versions, radix-2 FHT with instrumented counts), the MDCT/IMDCT/MDST with TDAC, folding, Princen-Bradley windows (sine, Vorbis, KBD, low-overlap, biorthogonal), frame counts, MLT/ELT/LOT coding gains, fast algorithms for the DCT/DST (DST-from-DCT reductions, Lee, Wang, Makhoul, DCT-IV by an N/2-point FFT, Chen-style even/odd, Arai-Agui-Nakajima, IJG LLM flow, published Loeffler/Feig-Winograd/Heideman counts) with instrumented operation counts, 2D/nD separable transforms, the JPEG 8x8 DCT (exact matrix, worked example, quantisation tables, quality scaling, zigzag, entropy symbols, chroma-subsampling arithmetic), the H.264 4x4 and 8x8 integer transforms, HEVC 4/8/16/32-point core matrices with measured orthogonality defects, DST-VII, AV1/VP9/VVC transform sets, energy compaction, coding gain and KLT theory for AR(1) (Ray-Driver, DCT as exact KLT of a Neumann-corner tridiagonal, Toeplitz/circulant asymptotics), DCT-domain filtering, interpolation and spectral differentiation, quantisation and rate-distortion facts, numerical accuracy with measured errors against 50-digit references, FFTW/SciPy library conventions read from their documentation, relations to the DFT, DHT, Walsh-Hadamard and number-theoretic transforms (number-theoretic cosine transform), a chronology, and a final part of fallback and approximation methods (pruned/sparse/single-coefficient DCTs, multiplierless approximate DCTs with measured coding-gain loss, lifting-based integer-to-integer transforms, nonuniform DCT via NUFFT, DCT-domain processing without full inverse, rank-structured updates and preconditioners, learned transforms with invertibility proofs, adaptive Chebyshev degree selection, randomised SRDCT sketching, thresholding closed forms, distributed arithmetic, quantisation search, certification). Conventions: unless stated the orthonormal DCT-II is T[k,n] = c_k*sqrt(2/N)*cos(pi*(n + 1/2)*k/N) with c_0 = 1/sqrt(2); X = T*x with rows as outputs; unnormalised transforms use the half-weight definitions of the first part; all numerical claims marked verified were checked in pure Python.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `7dcf6d73` | `Rule` | `Generic cosine kernel: C^t_N[k,n]` | `cos(pi*(n + a)*(k + b)/(N + s)), n, k = 0..N-1, with (a, b, s) = (0,0,-1) DCT-I, (1/2,0,0) II, (0,1/2,0) III, (1/2,1/2,0) IV, (0,0,-1/2) V, (1/2,0,-1/2) VI, (0,1/2,-1/2) VII, (1/2,1/2,+1/2) VIII (row k = output index, column n = input index; N >= 2 for DCT-I; verified for all eight types, N = 2..8)` |
| 1 | `3f994279` | `Rule` | `Generic sine kernel: S^t_N[k,n]` | `sin(pi*(n + a)*(k + b)/(N + s)), n, k = 0..N-1, with (a, b, s) = (1,1,+1) DST-I, (1/2,1,0) II, (1,1/2,0) III, (1/2,1/2,0) IV, (1,1,+1/2) V, (1/2,1,+1/2) VI, (1,1/2,+1/2) VII, (1/2,1/2,-1/2) VIII (N >= 1; verified for all eight types)` |
| 2 | `6e27039e` | `Rule` | `Eight symmetry types per family` | `a cosine kernel is even about its left symmetry point and even (b = 0) or odd (b = 1/2) about the right one, each point being a sample (whole-sample) or the midpoint of two samples (half-sample); the four choices (left whole/half) x (right whole/half) times (right even/odd) give the eight DCT types, and the sine kernels give eight DST types with odd left point (Wang-Hunt 1985, Martucci 1994)` |
| 3 | `8377861c` | `Rule` | `Numbering and library names` | `type numbers follow Wang-Hunt and Wikipedia: DCT-II is the JPEG "DCT", DCT-III its inverse, DCT-IV the MDCT core; FFTW names REDFT00 (DCT-I), REDFT10 (II), REDFT01 (III), REDFT11 (IV), RODFT00 (DST-I), RODFT10 (II), RODFT01 (III), RODFT11 (IV); types V-VIII are not provided by FFTW and SciPy (SciPy provides dct/dst types 1-4)` |
| 4 | `059cada6` | `Rule` | `Matrix orientation` | `unless stated the input x = (x_0..x_(N-1)) is a column vector and X = T*x with T the N x N real matrix whose row k is the k-th basis vector (sampled cosine or sine), so the inverse transform uses the columns` |


#### P01.C02 Unnormalised Definitions of the Eight DCTs (Half-Weight Convention)  (leaves 5..12, 8 leaves)

| ord | key | kind | expression | Definition (k = 0..N-1; half weights make the extension identities exact) |
|---:|:---|:---|:---|:---|
| | | | **DCT definitions** | |
| 5 | `bf8d4528` | `Row` | `DCT-I (N >= 2)` | `X_k -> (1/2)*(x_0 + (-1)**k*x_(N-1)) + sum_(n=1..N-2) x_n*cos(pi*n*k/(N-1))` |
| 6 | `b44b3925` | `Row` | `DCT-II` | `X_k -> sum_(n=0..N-1) x_n*cos(pi*(n + 1/2)*k/N)` |
| 7 | `3e6b6504` | `Row` | `DCT-III` | `X_k -> (1/2)*x_0 + sum_(n=1..N-1) x_n*cos(pi*n*(k + 1/2)/N)` |
| 8 | `c54b53e8` | `Row` | `DCT-IV` | `X_k -> sum_(n=0..N-1) x_n*cos(pi*(n + 1/2)*(k + 1/2)/N)` |
| 9 | `8b454c1f` | `Row` | `DCT-V` | `X_k -> (1/2)*x_0 + sum_(n=1..N-1) x_n*cos(2*pi*n*k/(2*N - 1))` |
| 10 | `94172b62` | `Row` | `DCT-VI` | `X_k -> sum_(n=0..N-2) x_n*cos(2*pi*(n + 1/2)*k/(2*N - 1)) + (1/2)*(-1)**k*x_(N-1)` |
| 11 | `4b78f4b1` | `Row` | `DCT-VII` | `X_k -> (1/2)*x_0 + sum_(n=1..N-1) x_n*cos(2*pi*n*(k + 1/2)/(2*N - 1))` |
| 12 | `c769a268` | `Row` | `DCT-VIII` | `X_k -> sum_(n=0..N-1) x_n*cos(2*pi*(n + 1/2)*(k + 1/2)/(2*N + 1))` |


#### P01.C03 Unnormalised Definitions of the Eight DSTs (Half-Weight Convention)  (leaves 13..20, 8 leaves)

| ord | key | kind | expression | Definition (k = 0..N-1) |
|---:|:---|:---|:---|:---|
| | | | **DST definitions** | |
| 13 | `7a57e57e` | `Row` | `DST-I` | `X_k -> sum_(n=0..N-1) x_n*sin(pi*(n + 1)*(k + 1)/(N + 1))` |
| 14 | `cf5dd595` | `Row` | `DST-II` | `X_k -> sum_(n=0..N-1) x_n*sin(pi*(n + 1/2)*(k + 1)/N)` |
| 15 | `4cb7a954` | `Row` | `DST-III` | `X_k -> (1/2)*(-1)**k*x_(N-1) + sum_(n=0..N-2) x_n*sin(pi*(n + 1)*(k + 1/2)/N)` |
| 16 | `c05dbdf8` | `Row` | `DST-IV` | `X_k -> sum_(n=0..N-1) x_n*sin(pi*(n + 1/2)*(k + 1/2)/N)` |
| 17 | `8557f6cf` | `Row` | `DST-V` | `X_k -> sum_(n=0..N-1) x_n*sin(2*pi*(n + 1)*(k + 1)/(2*N + 1))` |
| 18 | `6f7914f2` | `Row` | `DST-VI` | `X_k -> sum_(n=0..N-1) x_n*sin(2*pi*(n + 1/2)*(k + 1)/(2*N + 1))` |
| 19 | `369ba261` | `Row` | `DST-VII` | `X_k -> sum_(n=0..N-1) x_n*sin(2*pi*(n + 1)*(k + 1/2)/(2*N + 1))` |
| 20 | `1f0044f8` | `Row` | `DST-VIII` | `X_k -> sum_(n=0..N-2) x_n*sin(2*pi*(n + 1/2)*(k + 1/2)/(2*N - 1)) + (1/2)*(-1)**k*x_(N-1)` |


#### P01.C04 Orthonormal Forms - Exact Scale and Endpoint Weights  (leaves 21..38, 18 leaves)

| ord | key | kind | expression | Orthonormal matrix T = scale * D_out * (kernel) * D_in with T*T^T = I (D entries are 1 except 1/sqrt(2) at the listed positions) |
|---:|:---|:---|:---|:---|
| | | | **Orthonormal DCT matrices** | |
| 21 | `317f18eb` | `Row` | `DCT-I orthonormal` | `scale sqrt(2/(N - 1)); input weight 1/sqrt(2) at index 0 and index N-1; output weight 1/sqrt(2) at index 0 and index N-1` |
| 22 | `8dac72b2` | `Row` | `DCT-II orthonormal` | `scale sqrt(2/N); input weight 1/sqrt(2) at none; output weight 1/sqrt(2) at index 0` |
| 23 | `1b49a415` | `Row` | `DCT-III orthonormal` | `scale sqrt(2/N); input weight 1/sqrt(2) at index 0; output weight 1/sqrt(2) at none` |
| 24 | `08624bb9` | `Row` | `DCT-IV orthonormal` | `scale sqrt(2/N); input weight 1/sqrt(2) at none; output weight 1/sqrt(2) at none` |
| 25 | `583e6998` | `Row` | `DCT-V orthonormal` | `scale 2/sqrt(2*N - 1); input weight 1/sqrt(2) at index 0; output weight 1/sqrt(2) at index 0` |
| 26 | `2c05bd7f` | `Row` | `DCT-VI orthonormal` | `scale 2/sqrt(2*N - 1); input weight 1/sqrt(2) at index N-1; output weight 1/sqrt(2) at index 0` |
| 27 | `f34e0ffe` | `Row` | `DCT-VII orthonormal` | `scale 2/sqrt(2*N - 1); input weight 1/sqrt(2) at index 0; output weight 1/sqrt(2) at index N-1` |
| 28 | `f2873b39` | `Row` | `DCT-VIII orthonormal` | `scale 2/sqrt(2*N + 1); input weight 1/sqrt(2) at none; output weight 1/sqrt(2) at none` |
| | | | **Orthonormal DST matrices** | |
| 29 | `db43d27b` | `Row` | `DST-I orthonormal` | `scale sqrt(2/(N + 1)); input weight 1/sqrt(2) at none; output weight 1/sqrt(2) at none` |
| 30 | `bb300622` | `Row` | `DST-II orthonormal` | `scale sqrt(2/N); input weight 1/sqrt(2) at none; output weight 1/sqrt(2) at index N-1` |
| 31 | `bd80fc25` | `Row` | `DST-III orthonormal` | `scale sqrt(2/N); input weight 1/sqrt(2) at index N-1; output weight 1/sqrt(2) at none` |
| 32 | `edd69749` | `Row` | `DST-IV orthonormal` | `scale sqrt(2/N); input weight 1/sqrt(2) at none; output weight 1/sqrt(2) at none` |
| 33 | `16ca90c8` | `Row` | `DST-V orthonormal` | `scale 2/sqrt(2*N + 1); input weight 1/sqrt(2) at none; output weight 1/sqrt(2) at none` |
| 34 | `e608d00f` | `Row` | `DST-VI orthonormal` | `scale 2/sqrt(2*N + 1); input weight 1/sqrt(2) at none; output weight 1/sqrt(2) at none` |
| 35 | `846f3aae` | `Row` | `DST-VII orthonormal` | `scale 2/sqrt(2*N + 1); input weight 1/sqrt(2) at none; output weight 1/sqrt(2) at none` |
| 36 | `f57dc449` | `Row` | `DST-VIII orthonormal` | `scale 2/sqrt(2*N - 1); input weight 1/sqrt(2) at index N-1; output weight 1/sqrt(2) at index N-1` |
| | | | **Rules** | |
| 37 | `023a28b1` | `Rule` | `Where the endpoint weights sit` | `the factor 1/sqrt(2) (orthonormal form) or 1/2 (half-weight form) appears exactly at an input or output index that is a whole-sample symmetry point of the extension (a fixed point of the reflection); verified for all 16 types from the orthogonality search and the reflection identities` |
| 38 | `fd5451d8` | `Rule` | `Orthonormal matrices are symmetric or transposed pairs` | `with the orthonormal scalings T_I, T_IV, T_V, T_VIII (DCT and DST) are symmetric orthogonal involutions (T = T^T = T^(-1), eigenvalues +-1) while T_III = T_II^T, T_VII = T_VI^T (verified N = 3, 4, 7)` |


#### P01.C05 Boundary-Condition Interpretation of the Input Vector  (leaves 39..74, 36 leaves)

| ord | key | kind | expression | Extension of the input: left point, right point (index n; half-integer = between samples; "even"/"odd" parity of the extension about that point) |
|---:|:---|:---|:---|:---|
| | | | **Input symmetry of the DCTs** | |
| 39 | `f8fef152` | `Row` | `DCT-I input` | `even about n = 0 (whole-sample); even about n = N-1 (whole-sample)` |
| 40 | `c789125b` | `Row` | `DCT-II input` | `even about n = -0.5 (half-sample); even about n = N-0.5 (half-sample)` |
| 41 | `f69cf188` | `Row` | `DCT-III input` | `even about n = 0 (whole-sample); odd about n = N (whole-sample)` |
| 42 | `8651793c` | `Row` | `DCT-IV input` | `even about n = -0.5 (half-sample); odd about n = N-0.5 (half-sample)` |
| 43 | `8241ab6d` | `Row` | `DCT-V input` | `even about n = 0 (whole-sample); even about n = N-0.5 (half-sample)` |
| 44 | `a6150e86` | `Row` | `DCT-VI input` | `even about n = -0.5 (half-sample); even about n = N-1 (whole-sample)` |
| 45 | `0c1a6f87` | `Row` | `DCT-VII input` | `even about n = 0 (whole-sample); odd about n = N-0.5 (half-sample)` |
| 46 | `c0acc4bc` | `Row` | `DCT-VIII input` | `even about n = -0.5 (half-sample); odd about n = N (whole-sample)` |
| | | | **Input symmetry of the DSTs** | |
| 47 | `8c21f4a2` | `Row` | `DST-I input` | `odd about n = -1 (whole-sample); odd about n = N (whole-sample)` |
| 48 | `95012b4b` | `Row` | `DST-II input` | `odd about n = -0.5 (half-sample); odd about n = N-0.5 (half-sample)` |
| 49 | `54663c18` | `Row` | `DST-III input` | `odd about n = -1 (whole-sample); even about n = N-1 (whole-sample)` |
| 50 | `9cb00d8c` | `Row` | `DST-IV input` | `odd about n = -0.5 (half-sample); even about n = N-0.5 (half-sample)` |
| 51 | `1ac817dd` | `Row` | `DST-V input` | `odd about n = -1 (whole-sample); odd about n = N-0.5 (half-sample)` |
| 52 | `0097bb56` | `Row` | `DST-VI input` | `odd about n = -0.5 (half-sample); odd about n = N (whole-sample)` |
| 53 | `a9a824f7` | `Row` | `DST-VII input` | `odd about n = -1 (whole-sample); even about n = N-0.5 (half-sample)` |
| 54 | `d6ede28c` | `Row` | `DST-VIII input` | `odd about n = -0.5 (half-sample); even about n = N-1 (whole-sample)` |
| | | | **Output symmetry of the DCTs** | |
| 55 | `c750be47` | `Row` | `DCT-I output` | `even about k = 0 (whole-sample); even about k = N-1 (whole-sample)` |
| 56 | `ee2a3e64` | `Row` | `DCT-II output` | `even about k = 0 (whole-sample); odd about k = N (whole-sample)` |
| 57 | `138bd749` | `Row` | `DCT-III output` | `even about k = -0.5 (half-sample); even about k = N-0.5 (half-sample)` |
| 58 | `c0c13805` | `Row` | `DCT-IV output` | `even about k = -0.5 (half-sample); odd about k = N-0.5 (half-sample)` |
| 59 | `66988cb2` | `Row` | `DCT-V output` | `even about k = 0 (whole-sample); even about k = N-0.5 (half-sample)` |
| 60 | `6c756703` | `Row` | `DCT-VI output` | `even about k = 0 (whole-sample); odd about k = N-0.5 (half-sample)` |
| 61 | `66ab5b98` | `Row` | `DCT-VII output` | `even about k = -0.5 (half-sample); even about k = N-1 (whole-sample)` |
| 62 | `1e791285` | `Row` | `DCT-VIII output` | `even about k = -0.5 (half-sample); odd about k = N (whole-sample)` |
| | | | **Output symmetry of the DSTs** | |
| 63 | `e9687bf7` | `Row` | `DST-I output` | `odd about k = -1 (whole-sample); odd about k = N (whole-sample)` |
| 64 | `a5f1c534` | `Row` | `DST-II output` | `odd about k = -1 (whole-sample); even about k = N-1 (whole-sample)` |
| 65 | `557182f9` | `Row` | `DST-III output` | `odd about k = -0.5 (half-sample); odd about k = N-0.5 (half-sample)` |
| 66 | `01e9d775` | `Row` | `DST-IV output` | `odd about k = -0.5 (half-sample); even about k = N-0.5 (half-sample)` |
| 67 | `e6aa5f02` | `Row` | `DST-V output` | `odd about k = -1 (whole-sample); odd about k = N-0.5 (half-sample)` |
| 68 | `8bbbb9f3` | `Row` | `DST-VI output` | `odd about k = -1 (whole-sample); even about k = N-0.5 (half-sample)` |
| 69 | `4c3f5de8` | `Row` | `DST-VII output` | `odd about k = -0.5 (half-sample); odd about k = N (whole-sample)` |
| 70 | `b1402675` | `Row` | `DST-VIII output` | `odd about k = -0.5 (half-sample); even about k = N-1 (whole-sample)` |
| | | | **Rules** | |
| 71 | `77fbab74` | `Rule` | `Output symmetry equals input symmetry of the transpose` | `the output-side symmetry of type t equals the input-side symmetry of the transposed type (II <-> III, VI <-> VII), so DCT-II inputs are even about n = -1/2 and N - 1/2 while its outputs (viewed as a periodic spectrum) are even about k = 0 and odd about k = N, the DCT-III pattern (verified numerically for all 16 kernels)` |
| 72 | `fa3db280` | `Rule` | `Boundary conditions on the second difference` | `a second-difference operator with ghost values supplied by the symmetry rule x_(-1) = x_1 (even whole-sample), x_(-1) = x_0 (even half-sample), x_(-1) = -x_1 and x_0 = 0 (odd whole-sample) or x_(-1) = -x_0 (odd half-sample) has the eight DCTs (resp. DSTs) as exact eigenvector bases; this is the content of Strang (SIAM Review 1999) and is verified type by type in the eigenstructure part` |
| 73 | `9ec4500e` | `Rule` | `Even versus odd decay law` | `for a smooth non-periodic f on an interval the DCT-II coefficients decay like 1/k**2 (even extension is continuous, derivative jumps) while DST coefficients decay like 1/k unless f vanishes at both ends and the DFT coefficients like 1/k; each further vanishing odd derivative at the boundaries gains a factor 1/k**2 for the DCT (sampling of smooth data; Rao-Yip, Strang 1999)` |
| 74 | `7fa7e50c` | `Rule` | `Algebraic signal processing reading` | `the DFT basis is the set of irreducible representations of the cyclic group Z_N (periodic boundary), while the DCT and DST families are the irreducible modules of the polynomial algebras C[x]/(chebyshev polynomial) obtained from Chebyshev polynomials of the first to fourth kind (Pueschel-Moura 2008); the eight DCTs correspond to the eight boundary choices of the finite space model` |


#### P01.C06 Period and Length of the Implied Periodic Extension  (leaves 75..90, 16 leaves)

| ord | key | kind | expression | Period P of the extension (length of the extended real sequence whose DFT contains the transform) |
|---:|:---|:---|:---|:---|
| | | | **Extension period of the DCTs** | |
| 75 | `fed54697` | `Row` | `DCT-I extension length` | `P = 2*N - 2` |
| 76 | `30cc067e` | `Row` | `DCT-II extension length` | `P = 2*N` |
| 77 | `9ac580b1` | `Row` | `DCT-III extension length` | `P = 4*N` |
| 78 | `3d617905` | `Row` | `DCT-IV extension length` | `P = 4*N` |
| 79 | `20db4154` | `Row` | `DCT-V extension length` | `P = 2*N - 1` |
| 80 | `7093077b` | `Row` | `DCT-VI extension length` | `P = 2*N - 1` |
| 81 | `f871adfa` | `Row` | `DCT-VII extension length` | `P = 4*N - 2` |
| 82 | `0ac5e085` | `Row` | `DCT-VIII extension length` | `P = 4*N + 2` |
| | | | **Extension period of the DSTs** | |
| 83 | `1b2e5e07` | `Row` | `DST-I extension length` | `P = 2*N + 2` |
| 84 | `f783b40e` | `Row` | `DST-II extension length` | `P = 2*N` |
| 85 | `ceed5521` | `Row` | `DST-III extension length` | `P = 4*N` |
| 86 | `3f9487b5` | `Row` | `DST-IV extension length` | `P = 4*N` |
| 87 | `a39f1124` | `Row` | `DST-V extension length` | `P = 2*N + 1` |
| 88 | `c1b115ab` | `Row` | `DST-VI extension length` | `P = 2*N + 1` |
| 89 | `e538870a` | `Row` | `DST-VII extension length` | `P = 4*N + 2` |
| 90 | `a1c184b5` | `Row` | `DST-VIII extension length` | `P = 4*N - 2` |


#### P01.C07 Symmetric Extension Sequences and the DFT Relation (All 16 Types, Verified)  (leaves 91..107, 17 leaves)

| ord | key | kind | expression | Extension y (blocks of length stated; x = (x_0..x_(N-1)), xr = (x_(N-1)..x_0), xr1 = (x_(N-1)..x_1), 0 = single zero) and DFT bin j for output k |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 91 | `e176132f` | `Rule` | `General DFT relation` | `if y is the real sequence of period P built from x by the type-t symmetry (even for DCT, odd for DST) with Y = DFT_P(y), Y[j] = sum_(m=0..P-1) y[m]*e**(-2*pi*i*m*j/P), then Y[j] = F*e**(2*pi*i*a*j/P)*X_k for DCTs and Y[j] = -i*F*e**(2*pi*i*a*j/P)*X_k for DSTs, with X the half-weight transform, F = 2 if P = 2*(N + s) (b = 0 for cosine, b = 1 for sine) and F = 4 if P = 4*(N + s), and the bin j = k (cosine b = 0), j = k + 1 (sine b = 1) or j = 2*k + 1 (b = 1/2) (verified for all 16 types, N = 2, 3, 4, 5, 8)` |
| | | | **Extensions for the DCTs** | |
| 92 | `9d73b517` | `Row` | `DCT-I extension` | `y = (x, x_(N-2)..x_1) = (x_0..x_(N-1), x_(N-2)..x_1); P = 2*N-2; Y[j] = 2*X_k with no phase (j = k)` |
| 93 | `59b4de7a` | `Row` | `DCT-II extension` | `y = (x, xr); P = 2*N; Y[j] = 2*X_k with phase e**(i*pi*j/P) (j = k)` |
| 94 | `085537c9` | `Row` | `DCT-III extension` | `y = (B, -B), B = (x, 0, -xr1); P = 4*N; Y[j] = 4*X_k with no phase (j = 2*k + 1)` |
| 95 | `ac89a115` | `Row` | `DCT-IV extension` | `y = (x, -xr, -x, xr); P = 4*N; Y[j] = 4*X_k with phase e**(i*pi*j/P) (j = 2*k + 1)` |
| 96 | `a4fd5d28` | `Row` | `DCT-V extension` | `y = (x, xr1); P = 2*N-1; Y[j] = 2*X_k with no phase (j = k)` |
| 97 | `ff974593` | `Row` | `DCT-VI extension` | `y = (x, x_(N-2)..x_0); P = 2*N-1; Y[j] = 2*X_k with phase e**(i*pi*j/P) (j = k)` |
| 98 | `1a463d1e` | `Row` | `DCT-VII extension` | `y = (B, -B), B = (x, -xr1); P = 4*N-2; Y[j] = 4*X_k with no phase (j = 2*k + 1)` |
| 99 | `fe2e2495` | `Row` | `DCT-VIII extension` | `y = (B, -B), B = (x, 0, -xr); P = 4*N+2; Y[j] = 4*X_k with phase e**(i*pi*j/P) (j = 2*k + 1)` |
| | | | **Extensions for the DSTs** | |
| 100 | `b81a01e7` | `Row` | `DST-I extension` | `y = (x, 0, -xr, 0); P = 2*N+2; Y[j] = -2*i*X_k with phase e**(2*pi*i*j/P) (j = k + 1)` |
| 101 | `bd50682a` | `Row` | `DST-II extension` | `y = (x, -xr); P = 2*N; Y[j] = -2*i*X_k with phase e**(i*pi*j/P) (j = k + 1)` |
| 102 | `2e414799` | `Row` | `DST-III extension` | `y = (B, -B), B = (x, x_(N-2)..x_0, 0); P = 4*N; Y[j] = -4*i*X_k with phase e**(2*pi*i*j/P) (j = 2*k + 1)` |
| 103 | `235b2065` | `Row` | `DST-IV extension` | `y = (x, xr, -x, -xr); P = 4*N; Y[j] = -4*i*X_k with phase e**(i*pi*j/P) (j = 2*k + 1)` |
| 104 | `01735718` | `Row` | `DST-V extension` | `y = (x, -xr, 0); P = 2*N+1; Y[j] = -2*i*X_k with phase e**(2*pi*i*j/P) (j = k + 1)` |
| 105 | `0311d6a3` | `Row` | `DST-VI extension` | `y = (x, 0, -xr); P = 2*N+1; Y[j] = -2*i*X_k with phase e**(i*pi*j/P) (j = k + 1)` |
| 106 | `d939a20e` | `Row` | `DST-VII extension` | `y = (B, -B), B = (x, xr, 0); P = 4*N+2; Y[j] = -4*i*X_k with phase e**(2*pi*i*j/P) (j = 2*k + 1)` |
| 107 | `d4e14565` | `Row` | `DST-VIII extension` | `y = (B, -B), B = (x, x_(N-2)..x_0); P = 4*N-2; Y[j] = -4*i*X_k with phase e**(i*pi*j/P) (j = 2*k + 1)` |


### Part P02 — INVERSE RELATIONS, ORTHOGONALITY AND MATRIX FORMS  (leaves 108..193)


#### P02.C01 Inverse Pairs of the Unnormalised Transforms  (leaves 108..126, 19 leaves)

| ord | key | kind | expression | Inverse of the half-weight transform (X = W_t x implies x = (2/(N + s)) * W_(t*) X) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 108 | `4a565e52` | `Rule` | `Unnormalised inverse rule` | `with W_t the half-weight matrix of type t of size N and M = N + s (s from the kernel table), W_(t*)*W_t = (M/2)*I for the partner type t* with I* = I, II* = III, III* = II, IV* = IV, V* = V, VI* = VII, VII* = VI, VIII* = VIII, for DCTs and DSTs alike (verified N = 3, 4, 7, 12)` |
| 109 | `f810a35e` | `Rule` | `Round-trip convention` | `the DCT-II/DCT-III pair is used as forward/inverse in JPEG and MP3-style codecs; with orthonormal scalings the inverse of the DCT-II is the DCT-III with the same scaling because T_III = T_II^T and T_II is orthogonal` |
| 110 | `326221eb` | `Rule` | `Condition number` | `every orthonormal DCT/DST matrix is orthogonal with all singular values 1, spectral condition number 1 and Frobenius norm sqrt(N); the unnormalised half-weight matrices are not orthogonal in general and their condition numbers depend on the type (table in the numerical-accuracy part)` |
| | | | **Inverse of each DCT** | |
| 111 | `9a2eac07` | `Row` | `Inverse of DCT-I` | `2/(N - 1)*DCT-I (the inverse is the stated multiple of DCT-I applied to the output; self-inverse type up to scale)` |
| 112 | `05793eca` | `Row` | `Inverse of DCT-II` | `2/N*DCT-III (the inverse is the stated multiple of DCT-III applied to the output; transposed partner)` |
| 113 | `20dd6839` | `Row` | `Inverse of DCT-III` | `2/N*DCT-II (the inverse is the stated multiple of DCT-II applied to the output; transposed partner)` |
| 114 | `08794383` | `Row` | `Inverse of DCT-IV` | `2/N*DCT-IV (the inverse is the stated multiple of DCT-IV applied to the output; self-inverse type up to scale)` |
| 115 | `7f2e8186` | `Row` | `Inverse of DCT-V` | `2/(N - 1/2)*DCT-V (the inverse is the stated multiple of DCT-V applied to the output; self-inverse type up to scale)` |
| 116 | `053658dd` | `Row` | `Inverse of DCT-VI` | `2/(N - 1/2)*DCT-VII (the inverse is the stated multiple of DCT-VII applied to the output; transposed partner)` |
| 117 | `c88d70fc` | `Row` | `Inverse of DCT-VII` | `2/(N - 1/2)*DCT-VI (the inverse is the stated multiple of DCT-VI applied to the output; transposed partner)` |
| 118 | `6ba86cef` | `Row` | `Inverse of DCT-VIII` | `2/(N + 1/2)*DCT-VIII (the inverse is the stated multiple of DCT-VIII applied to the output; self-inverse type up to scale)` |
| | | | **Inverse of each DST** | |
| 119 | `066f60f7` | `Row` | `Inverse of DST-I` | `2/(N + 1)*DST-I (the inverse is the stated multiple of DST-I applied to the output; self-inverse type up to scale)` |
| 120 | `df554b1a` | `Row` | `Inverse of DST-II` | `2/N*DST-III (the inverse is the stated multiple of DST-III applied to the output; transposed partner)` |
| 121 | `e64593a9` | `Row` | `Inverse of DST-III` | `2/N*DST-II (the inverse is the stated multiple of DST-II applied to the output; transposed partner)` |
| 122 | `c2551d73` | `Row` | `Inverse of DST-IV` | `2/N*DST-IV (the inverse is the stated multiple of DST-IV applied to the output; self-inverse type up to scale)` |
| 123 | `0b6f68d6` | `Row` | `Inverse of DST-V` | `2/(N + 1/2)*DST-V (the inverse is the stated multiple of DST-V applied to the output; self-inverse type up to scale)` |
| 124 | `9f61b24d` | `Row` | `Inverse of DST-VI` | `2/(N + 1/2)*DST-VII (the inverse is the stated multiple of DST-VII applied to the output; transposed partner)` |
| 125 | `eacb3c4c` | `Row` | `Inverse of DST-VII` | `2/(N + 1/2)*DST-VI (the inverse is the stated multiple of DST-VI applied to the output; transposed partner)` |
| 126 | `a2ef7bdf` | `Row` | `Inverse of DST-VIII` | `2/(N - 1/2)*DST-VIII (the inverse is the stated multiple of DST-VIII applied to the output; self-inverse type up to scale)` |


#### P02.C02 Orthonormal Matrices of Small Size (Verified Numerically)  (leaves 127..180, 54 leaves)

| ord | key | kind | expression | Orthonormal matrix T (rows = outputs k, columns = inputs n, 6 digits) |
|---:|:---|:---|:---|:---|
| | | | **DCT matrices, N = 2** | |
| 127 | `c9c3a797` | `Row` | `DCT-I, N = 2` | `[0.7071, 0.7071] ; [0.7071, -0.7071]` |
| 128 | `3941583c` | `Row` | `DCT-II, N = 2` | `[0.7071, 0.7071] ; [0.7071, -0.7071]` |
| 129 | `3f036b4d` | `Row` | `DCT-III, N = 2` | `[0.7071, 0.7071] ; [0.7071, -0.7071]` |
| 130 | `1ddcaa09` | `Row` | `DCT-IV, N = 2` | `[0.9239, 0.3827] ; [0.3827, -0.9239]` |
| 131 | `a322afee` | `Row` | `DCT-V, N = 2` | `[0.5774, 0.8165] ; [0.8165, -0.5774]` |
| 132 | `93e0a083` | `Row` | `DCT-VI, N = 2` | `[0.8165, 0.5774] ; [0.5774, -0.8165]` |
| 133 | `aa1bf2d0` | `Row` | `DCT-VII, N = 2` | `[0.8165, 0.5774] ; [0.5774, -0.8165]` |
| 134 | `35316089` | `Row` | `DCT-VIII, N = 2` | `[0.8507, 0.5257] ; [0.5257, -0.8507]` |
| | | | **DST matrices, N = 2** | |
| 135 | `9f4709e7` | `Row` | `DST-I, N = 2` | `[0.7071, 0.7071] ; [0.7071, -0.7071]` |
| 136 | `689c8f6c` | `Row` | `DST-II, N = 2` | `[0.7071, 0.7071] ; [0.7071, -0.7071]` |
| 137 | `d454251d` | `Row` | `DST-III, N = 2` | `[0.7071, 0.7071] ; [0.7071, -0.7071]` |
| 138 | `aca02599` | `Row` | `DST-IV, N = 2` | `[0.3827, 0.9239] ; [0.9239, -0.3827]` |
| 139 | `0bb3a09e` | `Row` | `DST-V, N = 2` | `[0.8507, 0.5257] ; [0.5257, -0.8507]` |
| 140 | `824c1393` | `Row` | `DST-VI, N = 2` | `[0.5257, 0.8507] ; [0.8507, -0.5257]` |
| 141 | `09794d00` | `Row` | `DST-VII, N = 2` | `[0.5257, 0.8507] ; [0.8507, -0.5257]` |
| 142 | `28a41c99` | `Row` | `DST-VIII, N = 2` | `[0.5774, 0.8165] ; [0.8165, -0.5774]` |
| | | | **DCT matrices, N = 3** | |
| 143 | `c8c3a604` | `Row` | `DCT-I, N = 3` | `[0.5000, 0.7071, 0.5000] ; [0.7071, 0.0000, -0.7071] ; [0.5000, -0.7071, 0.5000]` |
| 144 | `3a4159cf` | `Row` | `DCT-II, N = 3` | `[0.5774, 0.5774, 0.5774] ; [0.7071, 0.0000, -0.7071] ; [0.4082, -0.8165, 0.4082]` |
| 145 | `3e0369ba` | `Row` | `DCT-III, N = 3` | `[0.5774, 0.7071, 0.4082] ; [0.5774, 0.0000, -0.8165] ; [0.5774, -0.7071, 0.4082]` |
| 146 | `1cdca876` | `Row` | `DCT-IV, N = 3` | `[0.7887, 0.5774, 0.2113] ; [0.5774, -0.5774, -0.5774] ; [0.2113, -0.5774, 0.7887]` |
| 147 | `a422b181` | `Row` | `DCT-V, N = 3` | `[0.4472, 0.6325, 0.6325] ; [0.6325, 0.2764, -0.7236] ; [0.6325, -0.7236, 0.2764]` |
| 148 | `92e09ef0` | `Row` | `DCT-VI, N = 3` | `[0.6325, 0.6325, 0.4472] ; [0.7236, -0.2764, -0.6325] ; [0.2764, -0.7236, 0.6325]` |
| 149 | `ab1bf463` | `Row` | `DCT-VII, N = 3` | `[0.6325, 0.7236, 0.2764] ; [0.6325, -0.2764, -0.7236] ; [0.4472, -0.6325, 0.6325]` |
| 150 | `34315ef6` | `Row` | `DCT-VIII, N = 3` | `[0.7370, 0.5910, 0.3280] ; [0.5910, -0.3280, -0.7370] ; [0.3280, -0.7370, 0.5910]` |
| | | | **DST matrices, N = 3** | |
| 151 | `9e470854` | `Row` | `DST-I, N = 3` | `[0.5000, 0.7071, 0.5000] ; [0.7071, 0.0000, -0.7071] ; [0.5000, -0.7071, 0.5000]` |
| 152 | `699c90ff` | `Row` | `DST-II, N = 3` | `[0.4082, 0.8165, 0.4082] ; [0.7071, 0.0000, -0.7071] ; [0.5774, -0.5774, 0.5774]` |
| 153 | `d354238a` | `Row` | `DST-III, N = 3` | `[0.4082, 0.7071, 0.5774] ; [0.8165, 0.0000, -0.5774] ; [0.4082, -0.7071, 0.5774]` |
| 154 | `aba02406` | `Row` | `DST-IV, N = 3` | `[0.2113, 0.5774, 0.7887] ; [0.5774, 0.5774, -0.5774] ; [0.7887, -0.5774, 0.2113]` |
| 155 | `0cb3a231` | `Row` | `DST-V, N = 3` | `[0.5910, 0.7370, 0.3280] ; [0.7370, -0.3280, -0.5910] ; [0.3280, -0.5910, 0.7370]` |
| 156 | `814c1200` | `Row` | `DST-VI, N = 3` | `[0.3280, 0.7370, 0.5910] ; [0.5910, 0.3280, -0.7370] ; [0.7370, -0.5910, 0.3280]` |
| 157 | `0a794e93` | `Row` | `DST-VII, N = 3` | `[0.3280, 0.5910, 0.7370] ; [0.7370, 0.3280, -0.5910] ; [0.5910, -0.7370, 0.3280]` |
| 158 | `27a41b06` | `Row` | `DST-VIII, N = 3` | `[0.2764, 0.7236, 0.6325] ; [0.7236, 0.2764, -0.6325] ; [0.6325, -0.6325, 0.4472]` |
| | | | **DCT matrices, N = 4** | |
| 159 | `c7c3a471` | `Row` | `DCT-I, N = 4` | `[0.4082, 0.5774, 0.5774, 0.4082] ; [0.5774, 0.4082, -0.4082, -0.5774] ; [0.5774, -0.4082, -0.4082, 0.5774] ; [0.4082, -0.5774, 0.5774, -0.4082]` |
| 160 | `37415516` | `Row` | `DCT-II, N = 4` | `[0.5000, 0.5000, 0.5000, 0.5000] ; [0.6533, 0.2706, -0.2706, -0.6533] ; [0.5000, -0.5000, -0.5000, 0.5000] ; [0.2706, -0.6533, 0.6533, -0.2706]` |
| 161 | `390361db` | `Row` | `DCT-III, N = 4` | `[0.5000, 0.6533, 0.5000, 0.2706] ; [0.5000, 0.2706, -0.5000, -0.6533] ; [0.5000, -0.2706, -0.5000, 0.6533] ; [0.5000, -0.6533, 0.5000, -0.2706]` |
| 162 | `1fdcad2f` | `Row` | `DCT-IV, N = 4` | `[0.6935, 0.5879, 0.3928, 0.1379] ; [0.5879, -0.1379, -0.6935, -0.3928] ; [0.3928, -0.6935, 0.1379, 0.5879] ; [0.1379, -0.3928, 0.5879, -0.6935]` |
| 163 | `a522b314` | `Row` | `DCT-V, N = 4` | `[0.3780, 0.5345, 0.5345, 0.5345] ; [0.5345, 0.4713, -0.1682, -0.6811] ; [0.5345, -0.1682, -0.6811, 0.4713] ; [0.5345, -0.6811, 0.4713, -0.1682]` |
| 164 | `99e0a9f5` | `Row` | `DCT-VI, N = 4` | `[0.5345, 0.5345, 0.5345, 0.3780] ; [0.6811, 0.1682, -0.4713, -0.5345] ; [0.4713, -0.6811, -0.1682, 0.5345] ; [0.1682, -0.4713, 0.6811, -0.5345]` |
| 165 | `b01bfc42` | `Row` | `DCT-VII, N = 4` | `[0.5345, 0.6811, 0.4713, 0.1682] ; [0.5345, 0.1682, -0.6811, -0.4713] ; [0.5345, -0.4713, -0.1682, 0.6811] ; [0.3780, -0.5345, 0.5345, -0.5345]` |
| 166 | `373163af` | `Row` | `DCT-VIII, N = 4` | `[0.6565, 0.5774, 0.4285, 0.2280] ; [0.5774, 0.0000, -0.5774, -0.5774] ; [0.4285, -0.5774, -0.2280, 0.6565] ; [0.2280, -0.5774, 0.6565, -0.4285]` |
| | | | **DST matrices, N = 4** | |
| 167 | `9d4706c1` | `Row` | `DST-I, N = 4` | `[0.3717, 0.6015, 0.6015, 0.3717] ; [0.6015, 0.3717, -0.3717, -0.6015] ; [0.6015, -0.3717, -0.3717, 0.6015] ; [0.3717, -0.6015, 0.6015, -0.3717]` |
| 168 | `669c8c46` | `Row` | `DST-II, N = 4` | `[0.2706, 0.6533, 0.6533, 0.2706] ; [0.5000, 0.5000, -0.5000, -0.5000] ; [0.6533, -0.2706, -0.2706, 0.6533] ; [0.5000, -0.5000, 0.5000, -0.5000]` |
| 169 | `ce541bab` | `Row` | `DST-III, N = 4` | `[0.2706, 0.5000, 0.6533, 0.5000] ; [0.6533, 0.5000, -0.2706, -0.5000] ; [0.6533, -0.5000, -0.2706, 0.5000] ; [0.2706, -0.5000, 0.6533, -0.5000]` |
| 170 | `aea028bf` | `Row` | `DST-IV, N = 4` | `[0.1379, 0.3928, 0.5879, 0.6935] ; [0.3928, 0.6935, 0.1379, -0.5879] ; [0.5879, 0.1379, -0.6935, 0.3928] ; [0.6935, -0.5879, 0.3928, -0.1379]` |
| 171 | `0db3a3c4` | `Row` | `DST-V, N = 4` | `[0.4285, 0.6565, 0.5774, 0.2280] ; [0.6565, 0.2280, -0.5774, -0.4285] ; [0.5774, -0.5774, 0.0000, 0.5774] ; [0.2280, -0.4285, 0.5774, -0.6565]` |
| 172 | `884c1d05` | `Row` | `DST-VI, N = 4` | `[0.2280, 0.5774, 0.6565, 0.4285] ; [0.4285, 0.5774, -0.2280, -0.6565] ; [0.5774, 0.0000, -0.5774, 0.5774] ; [0.6565, -0.5774, 0.4285, -0.2280]` |
| 173 | `0f795672` | `Row` | `DST-VII, N = 4` | `[0.2280, 0.4285, 0.5774, 0.6565] ; [0.5774, 0.5774, 0.0000, -0.5774] ; [0.6565, -0.2280, -0.5774, 0.4285] ; [0.4285, -0.6565, 0.5774, -0.2280]` |
| 174 | `2aa41fbf` | `Row` | `DST-VIII, N = 4` | `[0.1682, 0.4713, 0.6811, 0.5345] ; [0.4713, 0.6811, -0.1682, -0.5345] ; [0.6811, -0.1682, -0.4713, 0.5345] ; [0.5345, -0.5345, 0.5345, -0.3780]` |
| | | | **Exact small matrices** | |
| 175 | `3941583c` | `Row` | `DCT-II, N = 2` | `T = [[1,1],[1,-1]]/sqrt(2) = H_2/sqrt(2), the 2-point Hadamard matrix; DCT-II and DCT-III coincide for N = 2` |
| 176 | `3a4159cf` | `Row` | `DCT-II, N = 3` | `T = [[1/sqrt(3), 1/sqrt(3), 1/sqrt(3)],[1/sqrt(2), 0, -1/sqrt(2)],[1/sqrt(6), -2/sqrt(6), 1/sqrt(6)]]` |
| 177 | `37415516` | `Row` | `DCT-II, N = 4` | `rows (1/2, 1/2, 1/2, 1/2), (cos(pi/8)/sqrt(2), cos(3*pi/8)/sqrt(2), -cos(3*pi/8)/sqrt(2), -cos(pi/8)/sqrt(2)) with cos(pi/8)/sqrt(2) = 0.653281, cos(3*pi/8)/sqrt(2) = 0.270598, (1/2, -1/2, -1/2, 1/2), (cos(3*pi/8)/sqrt(2), -cos(pi/8)/sqrt(2), cos(pi/8)/sqrt(2), -cos(3*pi/8)/sqrt(2))` |
| 178 | `1ddcaa09` | `Row` | `DCT-IV, N = 2` | `T = [[cos(pi/8), cos(3*pi/8)],[cos(3*pi/8), -cos(pi/8)]] = [[0.923880, 0.382683],[0.382683, -0.923880]], a reflection (symmetric, T**2 = I)` |
| 179 | `9f4709e7` | `Row` | `DST-I, N = 2` | `T = (sqrt(2/3))*[[sin(pi/3), sin(2*pi/3)],[sin(2*pi/3), sin(4*pi/3)]] = [[1/sqrt(2), 1/sqrt(2)],[1/sqrt(2), -1/sqrt(2)]] (equals the 2-point Hadamard/sqrt(2))` |
| 180 | `c9c3a797` | `Row` | `DCT-I, N = 2` | `T = (1/sqrt(2))*[[1,1],[1,-1]] (DCT-I of length 2 is the Hadamard/sqrt(2) as well)` |


#### P02.C03 Orthogonality Relations and Trace Tables  (leaves 181..193, 13 leaves)

| ord | key | kind | expression | Trace of the orthonormal involution (= number of +1 minus number of -1 eigenvalues); multiplicity of +1 is (N + trace)/2; values for N = 1..8 |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 181 | `c98dce56` | `Rule` | `DCT-II orthogonality sum: sum_(n=0..N-1) cos(pi*(n + 1/2)*k/N)*cos(pi*(n + 1/2)*l/N)` | `N for k = l = 0, N/2 for k = l in 1..N-1, 0 for k != l (0 <= k, l <= N-1)` |
| 182 | `61821296` | `Rule` | `DST-I orthogonality sum: sum_(n=1..N) sin(pi*n*k/(N + 1))*sin(pi*n*l/(N + 1))` | `(N + 1)/2 if k = l, 0 if k != l (1 <= k, l <= N)` |
| 183 | `7381c555` | `Rule` | `DCT-IV orthogonality sum: sum_(n=0..N-1) cos(pi*(n + 1/2)*(k + 1/2)/N)*cos(pi*(n + 1/2)*(l + 1/2)/N)` | `N/2 if k = l, 0 if k != l (0 <= k, l <= N-1)` |
| 184 | `12787deb` | `Rule` | `DCT-I orthogonality sum: sum_(n=0..N-1) w_n*cos(pi*n*k/(N-1))*cos(pi*n*l/(N-1))` | `(N-1)/2*(1 + delta(k,0) + delta(k,N-1))*delta(k,l) with w_0 = w_(N-1) = 1/2 and w_n = 1 otherwise (N >= 2, 0 <= k, l <= N-1)` |
| 185 | `f62bedff` | `Rule` | `DFT bin orthogonality behind all types` | `sum_(m=0..P-1) cos(2*pi*m*j/P) = P*(delta(j,0 mod P)), the single identity from which every orthogonality sum above follows via the extension of period P (extension table of the previous part)` |
| | | | **Traces for the symmetric (involutive) DCTs** | |
| 186 | `fbf9ee13` | `Row` | `DCT-I trace` | `N=2: tr=0.0000, (+1)-multiplicity=1; N=3: tr=1.0000, (+1)-multiplicity=2; N=4: tr=0.0000, (+1)-multiplicity=2; N=5: tr=1.0000, (+1)-multiplicity=3; N=6: tr=0.0000, (+1)-multiplicity=3; N=7: tr=1.0000, (+1)-multiplicity=4; N=8: tr=0.0000, (+1)-multiplicity=4` |
| 187 | `26db4161` | `Row` | `DCT-IV trace` | `N=1: tr=1.0000, (+1)-multiplicity=1; N=2: tr=0.0000, (+1)-multiplicity=1; N=3: tr=1.0000, (+1)-multiplicity=2; N=4: tr=0.0000, (+1)-multiplicity=2; N=5: tr=1.0000, (+1)-multiplicity=3; N=6: tr=0.0000, (+1)-multiplicity=3; N=7: tr=1.0000, (+1)-multiplicity=4; N=8: tr=0.0000, (+1)-multiplicity=4` |
| 188 | `eaa9437c` | `Row` | `DCT-V trace` | `N=1: tr=1.0000, (+1)-multiplicity=1; N=2: tr=0.0000, (+1)-multiplicity=1; N=3: tr=1.0000, (+1)-multiplicity=2; N=4: tr=0.0000, (+1)-multiplicity=2; N=5: tr=1.0000, (+1)-multiplicity=3; N=6: tr=0.0000, (+1)-multiplicity=3; N=7: tr=1.0000, (+1)-multiplicity=4; N=8: tr=0.0000, (+1)-multiplicity=4` |
| 189 | `61368ce1` | `Row` | `DCT-VIII trace` | `N=1: tr=1.0000, (+1)-multiplicity=1; N=2: tr=0.0000, (+1)-multiplicity=1; N=3: tr=1.0000, (+1)-multiplicity=2; N=4: tr=0.0000, (+1)-multiplicity=2; N=5: tr=1.0000, (+1)-multiplicity=3; N=6: tr=0.0000, (+1)-multiplicity=3; N=7: tr=1.0000, (+1)-multiplicity=4; N=8: tr=0.0000, (+1)-multiplicity=4` |
| | | | **Traces for the symmetric (involutive) DSTs** | |
| 190 | `210e7203` | `Row` | `DST-I trace` | `N=1: tr=1.0000, (+1)-multiplicity=1; N=2: tr=0.0000, (+1)-multiplicity=1; N=3: tr=1.0000, (+1)-multiplicity=2; N=4: tr=0.0000, (+1)-multiplicity=2; N=5: tr=1.0000, (+1)-multiplicity=3; N=6: tr=0.0000, (+1)-multiplicity=3; N=7: tr=1.0000, (+1)-multiplicity=4; N=8: tr=0.0000, (+1)-multiplicity=4` |
| 191 | `a5a31251` | `Row` | `DST-IV trace` | `N=1: tr=1.0000, (+1)-multiplicity=1; N=2: tr=0.0000, (+1)-multiplicity=1; N=3: tr=1.0000, (+1)-multiplicity=2; N=4: tr=0.0000, (+1)-multiplicity=2; N=5: tr=1.0000, (+1)-multiplicity=3; N=6: tr=0.0000, (+1)-multiplicity=3; N=7: tr=1.0000, (+1)-multiplicity=4; N=8: tr=0.0000, (+1)-multiplicity=4` |
| 192 | `a07c348c` | `Row` | `DST-V trace` | `N=1: tr=1.0000, (+1)-multiplicity=1; N=2: tr=0.0000, (+1)-multiplicity=1; N=3: tr=1.0000, (+1)-multiplicity=2; N=4: tr=0.0000, (+1)-multiplicity=2; N=5: tr=1.0000, (+1)-multiplicity=3; N=6: tr=0.0000, (+1)-multiplicity=3; N=7: tr=1.0000, (+1)-multiplicity=4; N=8: tr=0.0000, (+1)-multiplicity=4` |
| 193 | `dfe0e751` | `Row` | `DST-VIII trace` | `N=1: tr=1.0000, (+1)-multiplicity=1; N=2: tr=0.0000, (+1)-multiplicity=1; N=3: tr=1.0000, (+1)-multiplicity=2; N=4: tr=0.0000, (+1)-multiplicity=2; N=5: tr=1.0000, (+1)-multiplicity=3; N=6: tr=0.0000, (+1)-multiplicity=3; N=7: tr=1.0000, (+1)-multiplicity=4; N=8: tr=0.0000, (+1)-multiplicity=4` |


### Part P03 — EIGENSTRUCTURE: THE DCTS AND DSTS AS EIGENVECTORS OF SECOND-DIFFERENCE MATRICES  (leaves 194..213)


#### P03.C01 Ghost-Point Rule and the 16 Tridiagonal Matrices  (leaves 194..213, 20 leaves)

| ord | key | kind | expression | Tridiagonal matrix diagonalised (first row ; interior rows (1, -2, 1) ; last row), boundary-condition reading and eigenvalues; eigenvectors = rows of the kernel |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 194 | `b465263e` | `Rule` | `Ghost-point construction` | `let A_N be the tridiagonal operator (A x)_n = x_(n-1) - 2*x_n + x_(n+1) with the ghost values x_(-1) and x_N supplied by the symmetry rule of the input vector of the chosen type (reflection of the ghost index about the left/right symmetry point with the parity of that point; a ghost on an odd whole-sample point is zero); then A_N*v_k = -4*sin(pi*(k + b)/(2*(N + s)))**2 * v_k for the k-th basis vector v_k[n] = kernel(k,n) of that type (verified for all 16 types, N = 2..9)` |
| 195 | `39998128` | `Rule` | `Whole-sample even boundary is non-symmetric` | `the matrices of the DCT types with an even whole-sample end (rows (-2, 2) or (2, -2)) are not symmetric; they become symmetric after the diagonal similarity D = diag(1/sqrt(2), 1, ..., 1) (and the same at the other end) which is exactly the endpoint weighting of the orthonormal form, so the orthonormal DCT is the true eigenbasis of the symmetrised matrix (Strang 1999)` |
| 196 | `2990ef7f` | `Rule` | `Strang eigenvalue summary` | `the eight DCT eigenvalue sets are 2*cos(theta_k) - 2 = -4*sin(theta_k/2)**2 with theta_k = pi*k/(N-1) (DCT-I), pi*k/N (II), pi*(k + 1/2)/N (III, IV), 2*pi*k/(2*N - 1) (V, VI), 2*pi*(k + 1/2)/(2*N - 1) (VII), 2*pi*(k + 1/2)/(2*N + 1) (VIII); DST: pi*(k + 1)/(N + 1) (I), pi*(k + 1)/N (II), pi*(k + 1/2)/N (III, IV), 2*pi*(k + 1)/(2*N + 1) (V, VI), 2*pi*(k + 1/2)/(2*N + 1) (VII), 2*pi*(k + 1/2)/(2*N - 1) (VIII)` |
| 197 | `b2c4d525` | `Rule` | `Tridiagonal commutes with the transform` | `since A_N = T^T * diag(lambda_k) * T for the orthonormal transform T of the matching type, a function of A_N (matrix exponential, resolvent, inverse) is applied in O(N log N) by transform, pointwise multiplication and inverse transform; this is the basis of the fast Poisson solvers of the last chapters` |
| | | | **Tridiagonal matrices of the DCTs** | |
| 198 | `202bfa90` | `Row` | `DCT-I tridiagonal` | `left Neumann at a vertex (whole-sample), right Neumann at a vertex (whole-sample); row 0: diag -2, super 2; row N-1: diag -2, sub 2; eigenvalue of v_k: -4*sin(pi*(k)/(2*(N-1)))**2` |
| 199 | `d56291f1` | `Row` | `DCT-II tridiagonal` | `left Neumann at a cell edge (half-sample), right Neumann at a cell edge (half-sample); row 0: diag -1, super 1; row N-1: diag -1, sub 1; eigenvalue of v_k: -4*sin(pi*(k)/(2*(N)))**2` |
| 200 | `6c7fc232` | `Row` | `DCT-III tridiagonal` | `left Neumann at a vertex (whole-sample), right Dirichlet at a vertex (whole-sample); row 0: diag -2, super 2; row N-1: diag -2, sub 1; eigenvalue of v_k: -4*sin(pi*(k+1/2)/(2*(N)))**2` |
| 201 | `b647d7ee` | `Row` | `DCT-IV tridiagonal` | `left Neumann at a cell edge (half-sample), right Dirichlet at a cell edge (half-sample); row 0: diag -1, super 1; row N-1: diag -3, sub 1; eigenvalue of v_k: -4*sin(pi*(k+1/2)/(2*(N)))**2` |
| 202 | `c3ca62ff` | `Row` | `DCT-V tridiagonal` | `left Neumann at a vertex (whole-sample), right Neumann at a cell edge (half-sample); row 0: diag -2, super 2; row N-1: diag -1, sub 1; eigenvalue of v_k: -4*sin(pi*(k)/(2*(N-0.5)))**2` |
| 203 | `ea86a0ac` | `Row` | `DCT-VI tridiagonal` | `left Neumann at a cell edge (half-sample), right Neumann at a vertex (whole-sample); row 0: diag -1, super 1; row N-1: diag -2, sub 2; eigenvalue of v_k: -4*sin(pi*(k)/(2*(N-0.5)))**2` |
| 204 | `4e70cc15` | `Row` | `DCT-VII tridiagonal` | `left Neumann at a vertex (whole-sample), right Dirichlet at a cell edge (half-sample); row 0: diag -2, super 2; row N-1: diag -3, sub 1; eigenvalue of v_k: -4*sin(pi*(k+1/2)/(2*(N-0.5)))**2` |
| 205 | `a06cc76e` | `Row` | `DCT-VIII tridiagonal` | `left Neumann at a cell edge (half-sample), right Dirichlet at a vertex (whole-sample); row 0: diag -1, super 1; row N-1: diag -2, sub 1; eigenvalue of v_k: -4*sin(pi*(k+1/2)/(2*(N+0.5)))**2` |
| | | | **Tridiagonal matrices of the DSTs** | |
| 206 | `f2911600` | `Row` | `DST-I tridiagonal` | `left Dirichlet at a vertex (whole-sample), right Dirichlet at a vertex (whole-sample); row 0: diag -2, super 1; row N-1: diag -2, sub 1; eigenvalue of v_k: -4*sin(pi*(k+1)/(2*(N+1)))**2` |
| 207 | `b7359581` | `Row` | `DST-II tridiagonal` | `left Dirichlet at a cell edge (half-sample), right Dirichlet at a cell edge (half-sample); row 0: diag -3, super 1; row N-1: diag -3, sub 1; eigenvalue of v_k: -4*sin(pi*(k+1)/(2*(N)))**2` |
| 208 | `b3031ca2` | `Row` | `DST-III tridiagonal` | `left Dirichlet at a vertex (whole-sample), right Neumann at a vertex (whole-sample); row 0: diag -2, super 1; row N-1: diag -2, sub 2; eigenvalue of v_k: -4*sin(pi*(k+1/2)/(2*(N)))**2` |
| 209 | `f14eda1e` | `Row` | `DST-IV tridiagonal` | `left Dirichlet at a cell edge (half-sample), right Neumann at a cell edge (half-sample); row 0: diag -3, super 1; row N-1: diag -1, sub 1; eigenvalue of v_k: -4*sin(pi*(k+1/2)/(2*(N)))**2` |
| 210 | `d356160f` | `Row` | `DST-V tridiagonal` | `left Dirichlet at a vertex (whole-sample), right Dirichlet at a cell edge (half-sample); row 0: diag -2, super 1; row N-1: diag -3, sub 1; eigenvalue of v_k: -4*sin(pi*(k+1)/(2*(N+0.5)))**2` |
| 211 | `58165a1c` | `Row` | `DST-VI tridiagonal` | `left Dirichlet at a cell edge (half-sample), right Dirichlet at a vertex (whole-sample); row 0: diag -3, super 1; row N-1: diag -2, sub 1; eigenvalue of v_k: -4*sin(pi*(k+1)/(2*(N+0.5)))**2` |
| 212 | `196f8c65` | `Row` | `DST-VII tridiagonal` | `left Dirichlet at a vertex (whole-sample), right Neumann at a cell edge (half-sample); row 0: diag -2, super 1; row N-1: diag -1, sub 1; eigenvalue of v_k: -4*sin(pi*(k+1/2)/(2*(N+0.5)))**2` |
| 213 | `f8f6071e` | `Row` | `DST-VIII tridiagonal` | `left Dirichlet at a cell edge (half-sample), right Neumann at a vertex (whole-sample); row 0: diag -3, super 1; row N-1: diag -2, sub 2; eigenvalue of v_k: -4*sin(pi*(k+1/2)/(2*(N-0.5)))**2` |


### Part P04 — EIGENVALUE TABLES, DISCRETE POISSON SOLVERS AND CHEBYSHEV (DCT-I) METHODS  (leaves 214..262)


#### P04.C01 Eigenvalues of the Sixteen Second-Difference Matrices for N = 8  (leaves 214..231, 18 leaves)

| ord | key | kind | expression | Eigenvalues -4*sin(theta/2)**2 for k = 0..7 (4 digits, in increasing k; checked against A*v_k = lambda_k*v_k) |
|---:|:---|:---|:---|:---|
| | | | **Eigenvalue lists, N = 8, DCT** | |
| 214 | `34073ba3` | `Row` | `DCT-I tridiagonal, N = 8` | `0.0000, -0.1981, -0.7530, -1.5550, -2.4450, -3.2470, -3.8019, -4.0000` |
| 215 | `edf88e4e` | `Row` | `DCT-II tridiagonal, N = 8` | `0.0000, -0.1522, -0.5858, -1.2346, -2.0000, -2.7654, -3.4142, -3.8478` |
| 216 | `38ba0a11` | `Row` | `DCT-III tridiagonal, N = 8` | `-0.0384, -0.3371, -0.8889, -1.6098, -2.3902, -3.1111, -3.6629, -3.9616` |
| 217 | `b7d84f65` | `Row` | `DCT-IV tridiagonal, N = 8` | `-0.0384, -0.3371, -0.8889, -1.6098, -2.3902, -3.1111, -3.6629, -3.9616` |
| 218 | `30c5f0d0` | `Row` | `DCT-V tridiagonal, N = 8` | `0.0000, -0.1729, -0.6617, -1.3820, -2.2091, -3.0000, -3.6180, -3.9563` |
| 219 | `3b2a7397` | `Row` | `DCT-VI tridiagonal, N = 8` | `0.0000, -0.1729, -0.6617, -1.3820, -2.2091, -3.0000, -3.6180, -3.9563` |
| 220 | `eb887daa` | `Row` | `DCT-VII tridiagonal, N = 8` | `-0.0437, -0.3820, -1.0000, -1.7909, -2.6180, -3.3383, -3.8271, -4.0000` |
| 221 | `853cb6e5` | `Row` | `DCT-VIII tridiagonal, N = 8` | `-0.0341, -0.2996, -0.7947, -1.4527, -2.1845, -2.8915, -3.4780, -3.8649` |
| | | | **Eigenvalue lists, N = 8, DST** | |
| 222 | `24d01f93` | `Row` | `DST-I tridiagonal, N = 8` | `-0.1206, -0.4679, -1.0000, -1.6527, -2.3473, -3.0000, -3.5321, -3.8794` |
| 223 | `a25c7f9e` | `Row` | `DST-II tridiagonal, N = 8` | `-0.1522, -0.5858, -1.2346, -2.0000, -2.7654, -3.4142, -3.8478, -4.0000` |
| 224 | `a6441b01` | `Row` | `DST-III tridiagonal, N = 8` | `-0.0384, -0.3371, -0.8889, -1.6098, -2.3902, -3.1111, -3.6629, -3.9616` |
| 225 | `1bd22dd5` | `Row` | `DST-IV tridiagonal, N = 8` | `-0.0384, -0.3371, -0.8889, -1.6098, -2.3902, -3.1111, -3.6629, -3.9616` |
| 226 | `8b9e09a0` | `Row` | `DST-V tridiagonal, N = 8` | `-0.1351, -0.5220, -1.1085, -1.8155, -2.5473, -3.2053, -3.7004, -3.9659` |
| 227 | `a9ba6347` | `Row` | `DST-VI tridiagonal, N = 8` | `-0.1351, -0.5220, -1.1085, -1.8155, -2.5473, -3.2053, -3.7004, -3.9659` |
| 228 | `c6ce09ba` | `Row` | `DST-VII tridiagonal, N = 8` | `-0.0341, -0.2996, -0.7947, -1.4527, -2.1845, -2.8915, -3.4780, -3.8649` |
| 229 | `7dff2ad5` | `Row` | `DST-VIII tridiagonal, N = 8` | `-0.0437, -0.3820, -1.0000, -1.7909, -2.6180, -3.3383, -3.8271, -4.0000` |
| | | | **Rules** | |
| 230 | `83c968f5` | `Rule` | `Spectral radius bound` | `every eigenvalue of the second-difference matrices above lies in (-4, 0] with the largest magnitude 4*sin(pi*(N - 1 + b)/(2*(N + s)))**2 < 4 and the smallest nonzero magnitude about (pi*(k0 + b)/(N + s))**2, giving condition number O(N**2) for the Neumann-pure types after removal of the zero mode` |
| 231 | `38480689` | `Rule` | `Zero eigenvalue (pure Neumann)` | `exactly the pure Neumann types DCT-I, II, V, VI (theta_0 = 0, b = 0) have the eigenvalue 0 with eigenvector the constant vector; the discrete Poisson problem with both ends Neumann is solvable iff the right-hand side is orthogonal to constants and the solution is unique up to a constant` |


#### P04.C02 Fast Poisson Solvers on a 1D Grid - Transform per Boundary-Condition Pair  (leaves 232..242, 11 leaves)

| ord | key | kind | expression | Transform, grid and eigenvalues of -A/h**2 |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 232 | `243e46f4` | `Rule` | `Fast solver principle` | `for the discrete problem (-A_N/h**2)*u = f with A_N diagonalised by the orthonormal T (A_N = T^T*Lambda*T), u = T^T*Lambda_h^(-1)*T*f with Lambda_h = -Lambda/h**2 and cost 2 transforms + N divisions = O(N log N) with FFT-based DCT/DST (Hockney 1965, Buzbee-Golub-Nielson 1970, Swarztrauber 1977)` |
| 233 | `c138a51b` | `Rule` | `Similarity to the symmetric form` | `A_N = D^(-1)*S*D with S = T^T*(-Lambda)*T symmetric, D = diag(d), d_n = 1/sqrt(2) at the input positions that carry a half-weight in the orthonormal form and 1 elsewhere (D = I for types without input weights); hence A_N*u = g is solved by u = D^(-1)*T^T*(-Lambda)^(-1)*T*D*g (verified numerically for all 16 types, N = 4, 6, 9)` |
| | | | **Standard 1D Poisson grids** | |
| 234 | `f758ccc6` | `Row` | `Dirichlet-Dirichlet, vertex grid (N interior nodes, h = 1/(N+1))` | `DST-I; lambda_k = (4/h**2)*sin(pi*(k+1)/(2*(N+1)))**2, k = 0..N-1; u_n = T^T*(T*f/lambda)` |
| 235 | `795b0762` | `Row` | `Neumann-Neumann, vertex grid (N+1 nodes including both boundary nodes, h = 1/N)` | `DCT-I of size N+1; lambda_k = (4/h**2)*sin(pi*k/(2*N))**2, k = 0..N; k = 0 is the compatibility mode; boundary rows are (-2, 2)/h**2 (half-cell control volume)` |
| 236 | `c994d935` | `Row` | `Neumann-Neumann, cell-centred grid (N cells, h = 1/N)` | `DCT-II; lambda_k = (4/h**2)*sin(pi*k/(2*N))**2, k = 0..N-1; zero mode k = 0 (mean of f must vanish)` |
| 237 | `9d42eac6` | `Row` | `Dirichlet-Dirichlet, cell-centred grid (ghost cell values u_(-1) = -u_0, u_N = -u_(N-1))` | `DST-II; lambda_k = (4/h**2)*sin(pi*(k+1)/(2*N))**2, k = 0..N-1` |
| 238 | `afe8ca3c` | `Row` | `Dirichlet at the left cell edge, Neumann at the right cell edge, cell-centred (h = 1/N)` | `DST-IV; lambda_k = (4/h**2)*sin(pi*(2*k+1)/(4*N))**2, k = 0..N-1` |
| 239 | `feb55d12` | `Row` | `Neumann at the left cell edge, Dirichlet at the right cell edge, cell-centred` | `DCT-IV; lambda_k = (4/h**2)*sin(pi*(2*k+1)/(4*N))**2, k = 0..N-1` |
| 240 | `bc3399bb` | `Row` | `Neumann at node 0, Dirichlet at node N (u_N = 0), vertex grid` | `DCT-III; lambda_k = (4/h**2)*sin(pi*(2*k+1)/(4*N))**2, k = 0..N-1, h = 1/N; first row (-2, 2)/h**2` |
| 241 | `dd8e3078` | `Row` | `Dirichlet at node -1 (u_(-1) = 0), Neumann at node N-1, vertex grid` | `DST-III; lambda_k = (4/h**2)*sin(pi*(2*k+1)/(4*N))**2, k = 0..N-1, h = 1/N; last row (2, -2)/h**2` |
| 242 | `f7d8b143` | `Row` | `Periodic, N nodes (h = 1/N)` | `DFT (not a real DCT/DST): lambda_k = (4/h**2)*sin(pi*k/N)**2, k = 0..N-1, real and sine/cosine pairs; see T01` |


#### P04.C03 Two-Dimensional and Three-Dimensional Poisson and Helmholtz Solvers  (leaves 243..250, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 243 | `2c47cad0` | `Rule` | `2D separable eigen-solve` | `for -(A_x kron I + I kron A_y)*u = f the solution is u = (T_x kron T_y)^T * [ (T_x kron T_y) f / (lambda_k + mu_l) ] with eigenvalues lambda_k + mu_l; cost 2*(N_x*N_y)*(log N_x + log N_y) operations times the constant of the 1D transform; the DST-I Dirichlet solve on a 7 x 7 grid reproduces the 5-point residual below 1e-9 (verified)` |
| 244 | `c91a6320` | `Rule` | `Pure Neumann compatibility in 2D` | `with cell-centred Neumann conditions the eigenvalue lambda_0 + mu_0 = 0 and the problem is solvable iff the sum of f over the grid vanishes; the solution with zero mean sets the (0,0) transform coefficient to 0 (verified residual below 1e-9 on 7 x 7 with the 5-point stencil and mirrored ghost cells)` |
| 245 | `53a766d1` | `Rule` | `Helmholtz and screened Poisson` | `(sigma*I - A_x kron I - I kron A_y)*u = f is solved by dividing each transform coefficient by sigma + lambda_k + mu_l (sigma > 0 removes the zero-mode problem; sigma < 0 can create near-singular modes at lambda = \|sigma\|)` |
| 246 | `e861ea1a` | `Rule` | `Mixed boundary conditions per axis` | `choose the DST for Dirichlet axes, the DCT for Neumann axes and the DFT for periodic axes independently per axis because the Kronecker structure factorises; FISHPACK and FFTW r2r kinds implement exactly these combinations (HWSCRT, HW3CRT, Poisson3d solvers)` |
| 247 | `77c6753d` | `Rule` | `Nine-point and compact stencils` | `any stencil that is a function of the 1D second-difference matrices (the compact 9-point Laplacian, the biharmonic A**2 and any polynomial in the 1D matrices) stays diagonal in the same transform basis and is solved by the same recipe with the eigenvalue polynomial replaced accordingly` |
| 248 | `a7b3607b` | `Rule` | `Biharmonic by two Poisson solves` | `the clamped or simply supported plate problem with A**2 u = f and boundary data compatible with the symmetry (simply supported = u = u_xx = 0 on the edges) is solved by two successive Dirichlet DST solves, or in one step by dividing by (lambda_k + mu_l)**2` |
| 249 | `ed35cc6a` | `Rule` | `Fast Poisson on a 3D box` | `with a 3D transform in each direction the cost is O(N**3 log N) for a grid of N**3 nodes; for pure periodic or pure Neumann/Dirichlet boxes the memory is the grid itself plus one transform work array (FFTW r2r multidimensional plans)` |
| 250 | `42f7de2f` | `Rule` | `Boundary data` | `inhomogeneous Dirichlet or Neumann values are moved to the right-hand side as boundary-node contributions (u_b/h**2 in the adjacent equation) and then solved by the homogeneous transform solver; the discrete solution then satisfies the 5-point scheme exactly` |


#### P04.C04 Chebyshev-Gauss-Lobatto Methods via the DCT-I  (leaves 251..262, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 251 | `787d4b08` | `Rule` | `Chebyshev-Lobatto grid` | `x_j = cos(pi*j/N), j = 0..N (N + 1 points, extrema of T_N); the grid is the image of the equispaced DCT-I angles theta_j = pi*j/N, which is why Chebyshev expansions on it are DCT-I transforms (size N + 1)` |
| 252 | `74408cdb` | `Rule` | `Values to Chebyshev coefficients` | `for f(x_j) = f_j the interpolating polynomial p(x) = sum_(k=0..N) w_k*a_k*T_k(x) (weights w_0 = w_N = 1/2, else 1) has a_k = (2/N)*sum_(j=0..N) w_j*f_j*cos(pi*j*k/N) which is (2/N) times the half-weight DCT-I of size N + 1; the inverse p(x_j) = sum_(k=0..N) w_k*a_k*cos(pi*j*k/N) is again a DCT-I` |
| 253 | `30a158b0` | `Rule` | `Clenshaw-Curtis weights` | `integral(-1..1) f(x) dx ~ sum_(j=0..N) w_j*f(x_j) with w_j = (c_j/N)*(1 - sum_(k=1..N/2) b_k*cos(2*pi*j*k/N)/(4*k**2 - 1)) for even N, c_0 = c_N = 1, c_j = 2 otherwise, b_N/2 = 1, b_k = 2 otherwise; exact for polynomials of degree <= N, positive weights, N = 2: (1/3, 4/3, 1/3); computed by one DCT-I of size N + 1 (Waldvogel 2006, Clenshaw-Curtis 1960)` |
| 254 | `62d2c443` | `Rule` | `Clenshaw-Curtis weights N = 4` | `w = (1/15, 8/15, 12/15, 8/15, 1/15) at x_j = cos(pi*j/4) (verified exact for degree <= 4: weights sum to 2)` |
| 255 | `95711a1d` | `Rule` | `Clenshaw-Curtis weights N = 8 values` | `w_0..w_4 = 0.015873, 0.146219, 0.279365, 0.361718, 0.393651 (symmetric: w_(8-j) = w_j; sum of all nine weights = 2)` |
| 256 | `38fc73f6` | `Rule` | `Fejer rules versus Clenshaw-Curtis` | `Fejer type I uses the Chebyshev points of the first kind cos((2j+1)*pi/(2*N)) (DCT-II sampling) and Fejer type II uses the interior Lobatto points cos(pi*j/N), j = 1..N-1; all three rules are interpolatory with positive weights summing to 2 and all weight vectors are computed by one FFT-based DCT/DST in O(N log N)` |
| 257 | `6b36b977` | `Rule` | `Chebyshev derivative in coefficient space` | `if p = sum_(k=0..N) w_k*a_k*T_k then dp/dx = sum_(k=0..N-1) d_k*T_k with c_k the genuine T_k coefficients (c_0 = a_0/2, c_N = a_N/2, c_k = a_k otherwise), d_N = d_(N+1) = 0, d_(k-1) = d_(k+1) + 2*k*c_k for k = N..1, and the T_0 coefficient is d_0/2; cost O(N) after one DCT-I, O(N log N) in total (verified on T_5)` |
| 258 | `e9eff7e0` | `Rule` | `Chebyshev differentiation matrix (Gauss-Lobatto)` | `D_ij = (c_i/c_j)*(-1)**(i+j)/(x_i - x_j) for i != j, D_ii = -x_i/(2*(1 - x_i**2)) for 0 < i < N, D_00 = (2*N**2 + 1)/6, D_NN = -(2*N**2 + 1)/6, c_0 = c_N = 2, c_j = 1 otherwise; the diagonal by the negative-sum trick D_ii = -sum_(j != i) D_ij; matrix-free application costs O(N log N) by DCT-I + coefficient recurrence` |
| 259 | `458a9b4e` | `Rule` | `Spectral accuracy of Chebyshev interpolation` | `for f analytic inside the Bernstein ellipse E_rho (foci +-1, semi-axes sum rho > 1) the Chebyshev coefficients decay like rho**(-k) and the interpolation error on [-1, 1] is O(rho**(-N)); for f in C**m with f^(m) of bounded variation the error is O(N**(-m)) (Trefethen 2013)` |
| 260 | `29e727e3` | `Rule` | `Fast Chebyshev transform cost` | `values <-> coefficients on N + 1 Lobatto points costs one DCT-I of size N + 1, i.e. O(N log N) via a real FFT of length 2N (even extension of the table above), versus O(N**2) for matrix-vector multiplication; the Chebyshev matrix norm grows like O(N**2) so D**2 has norm O(N**4) and explicit time steps need dt = O(N**(-2)) (diffusion: O(N**(-4)))` |
| 261 | `e8e6332d` | `Rule` | `Chebyshev-Gauss (first kind) points and DCT-II` | `nodes cos((2*j+1)*pi/(2*N)), j = 0..N-1, roots of T_N: values to coefficients is a DCT-II (a_k = (2/N)*sum_j f_j*cos(pi*k*(2*j+1)/(2*N)), k = 0..N-1 with a_0 halved) and coefficients to values a DCT-III` |
| 262 | `6378b0bc` | `Rule` | `Discrete orthogonality of Chebyshev polynomials` | `sum_(j=0..N) w_j*T_k(x_j)*T_l(x_j) = delta(k,l)*N*(1 + delta(k,0) + delta(k,N))/2 on Lobatto points for 0 <= k, l <= N (w_0 = w_N = 1/2, else 1); on the Gauss points sum_(j=0..N-1) T_k(x_j)*T_l(x_j) = (N/2)*(1 + delta(k,0))*delta(k,l) for 0 <= k, l <= N-1` |


### Part P05 — THE DISCRETE HARTLEY TRANSFORM  (leaves 263..320)


#### P05.C01 Definition, Inverse and Relation to the DFT  (leaves 263..269, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 263 | `cd676719` | `Rule` | `DHT definition: H[k]` | `sum_(n=0..N-1) x[n]*cas(2*pi*n*k/N), k = 0..N-1, cas(t) = cos(t) + sin(t) = sqrt(2)*cos(t - pi/4) (Bracewell 1983; real input gives real output)` |
| 264 | `14e810ad` | `Rule` | `DHT inverse: x[n]` | `(1/N)*sum_(k=0..N-1) H[k]*cas(2*pi*n*k/N): the matrix C_N + S_N = H_N satisfies H_N**2 = N*I, so the DHT is its own inverse up to the factor 1/N; the unitary form H_N/sqrt(N) is a symmetric orthogonal involution` |
| 265 | `22a1bfbc` | `Rule` | `DHT matrix identities` | `H_N = Re(F_N) - Im(F_N) with F_N the (engineering) DFT matrix, C_N = Re(F_N) cosine matrix, S_N = -Im(F_N) sine matrix, H_N = C_N + S_N symmetric, C_N**2 + S_N**2 = N*I, C_N*S_N = S_N*C_N, and H_N**2 = N*I (verified N = 3..12)` |
| 266 | `e5f06daf` | `Rule` | `DHT from the DFT (real input)` | `H[k] = Re X[k] - Im X[k] where X[k] = sum x[n]*e**(-2*pi*i*n*k/N), and X[k] = (H[k] + H[N-k])/2 - i*(H[k] - H[N-k])/2 (indices mod N; verified N = 7, 8)` |
| 267 | `9319f3e3` | `Rule` | `Even and odd parts` | `the even part of H (H[k] + H[N-k])/2 = Re X[k] equals the DFT cosine part and the odd part (H[k] - H[N-k])/2 = -Im X[k] the sine part, so the DHT of an even sequence equals its DFT (real, even) and the DHT of an odd sequence equals -Im DFT (real, odd)` |
| 268 | `91f41224` | `Rule` | `Magnitude and phase from the DHT` | `\|X[k]\|**2 = (H[k]**2 + H[N-k]**2)/2 and arg X[k] = atan2(H[N-k] - H[k], H[k] + H[N-k]) (verified N = 8)` |
| 269 | `ff3e3121` | `Rule` | `DHT Parseval` | `sum_(n=0..N-1) x[n]**2 = (1/N)*sum_(k=0..N-1) H[k]**2 and sum x[n]*y[n] = (1/N)*sum H_x[k]*H_y[k] (verified)` |


#### P05.C02 Properties of the DHT (Circular Index Conventions)  (leaves 270..275, 6 leaves)

| ord | key | kind | expression | Statement (all indices mod N, H = DHT of x, G = DHT of y) |
|---:|:---|:---|:---|:---|
| | | | **Elementary properties** | |
| 270 | `b110859c` | `Row` | `Linearity` | `DHT(a*x + b*y) = a*H + b*G (real a, b)` |
| 271 | `77db0c44` | `Row` | `Circular shift` | `DHT{x[n - m]}[k] = H[k]*cos(2*pi*m*k/N) + H[-k]*sin(2*pi*m*k/N)` |
| 272 | `b167490a` | `Row` | `Circular reversal` | `DHT{x[-n]}[k] = H[-k]` |
| 273 | `e182bcb6` | `Row` | `Even/odd decomposition` | `for x = x_e + x_o, DHT(x_e) = (H[k] + H[-k])/2 and DHT(x_o) = (H[k] - H[-k])/2` |
| 274 | `6986ee01` | `Row` | `Duality` | `DHT{H}[n] = N*x[n] (applying the DHT to H returns N*x, not reversed, since H_N**2 = N*I)` |
| 275 | `f1f76cf0` | `Row` | `Modulation by cos and sin` | `DHT{x[n]*cos(2*pi*m*n/N)}[k] = (H[k - m] + H[k + m])/2 and DHT{x[n]*sin(2*pi*m*n/N)}[k] = (H[m - k] - H[-k - m])/2` |


#### P05.C03 Convolution, Correlation and Hartley Product Theorems  (leaves 276..279, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 276 | `9f1ba124` | `Rule` | `Hartley convolution theorem` | `DHT{x (*) y}[k] = (1/2)*(H_x[k]*(H_y[k] + H_y[-k]) + H_x[-k]*(H_y[k] - H_y[-k])) = H_x[k]*A + H_x[-k]*B for circular convolution (x (*) y)[n] = sum_m x[m]*y[n - m] (indices mod N; verified N = 6, 7); with A = (H_y[k] + H_y[-k])/2 (even in k) and B = (H_y[k] - H_y[-k])/2 (odd in k) precomputed it costs 4 real multiplications and 2 real additions per index pair (k, -k): Z[k] = X[k]*A + X[-k]*B, Z[-k] = X[-k]*A - X[k]*B` |
| 277 | `e2d7254e` | `Rule` | `Hartley correlation theorem` | `DHT{sum_m x[m]*y[m + n]}[k] = (1/2)*(H_x[-k]*(H_y[k] + H_y[-k]) + H_x[k]*(H_y[k] - H_y[-k])) (verified N = 6, 7)` |
| 278 | `b1b01191` | `Rule` | `Even-filter special case` | `if y[n] = y[-n] (symmetric filter) then H_y[k] = H_y[-k] and DHT{x (*) y}[k] = H_x[k]*H_y[k], a plain pointwise product (verified N = 6, 7); symmetric-filter convolution by DHT therefore costs 3 real transforms and N real products` |
| 279 | `1bfc191b` | `Rule` | `Fast convolution via DHT versus FFT` | `one filter pair (H_y + H_y(-k)) and (H_y - H_y(-k)) is precomputed, then each block costs 2 DHTs, 2*N real multiplications and N real additions; this is not asymptotically better than real-valued FFT convolution (both O(N log N)) and in practice the DHT route has comparable operation counts (Sorensen-Jones-Burrus-Heideman 1985; Bracewell 1986)` |


#### P05.C04 Hartley Transform Pairs for Standard Sequences  (leaves 280..289, 10 leaves)

| ord | key | kind | expression | DHT H[k] (k = 0..N-1; indices mod N; 1 <= m <= N-1) |
|---:|:---|:---|:---|:---|
| | | | **Basic pairs** | |
| 280 | `18189f18` | `Row` | `Unit impulse delta[n]` | `H[k] = 1 for all k` |
| 281 | `fd362364` | `Row` | `Impulse delta[n - m]` | `H[k] = cas(2*pi*m*k/N)` |
| 282 | `f6f4e79c` | `Row` | `Constant 1` | `H[k] = N*delta[k]` |
| 283 | `668f2c9e` | `Row` | `cos(2*pi*m*n/N)` | `H[k] = (N/2)*(delta[k - m] + delta[k + m])` |
| 284 | `56fafa57` | `Row` | `sin(2*pi*m*n/N)` | `H[k] = (N/2)*(delta[k - m] - delta[k + m])` |
| 285 | `04e07efc` | `Row` | `cas(2*pi*m*n/N)` | `H[k] = N*delta[k - m] (the Hartley kernel is a DHT eigen-impulse pair)` |
| 286 | `e18da97f` | `Row` | `(-1)**n (N even)` | `H[k] = N*delta[k - N/2]` |
| | | | **Geometric and rectangular pairs** | |
| 287 | `e50d5622` | `Row` | `Rectangular run x[n] = 1 for 0 <= n < L, else 0 (L < N)` | `H[k] = sum_(n=0..L-1) cas(2*pi*n*k/N) = cos(pi*(L-1)*k/N)*sin(pi*L*k/N)/sin(pi*k/N) + sin(pi*(L-1)*k/N)*sin(pi*L*k/N)/sin(pi*k/N) for k != 0 and H[0] = L` |
| 288 | `a0e0212c` | `Row` | `Even rectangle (centred, symmetric about n = 0 mod N, length 2*L + 1 <= N)` | `H[k] = sin(pi*(2*L+1)*k/N)/sin(pi*k/N), k != 0, and 2*L + 1 at k = 0 (the periodic Dirichlet kernel; equals the DFT)` |
| 289 | `bb703a17` | `Row` | `Geometric r**n, 0 <= n < N` | `H[k] = (1 - r**N)*(1 - r*cos(2*pi*k/N) + r*sin(2*pi*k/N))/(1 - 2*r*cos(2*pi*k/N) + r**2)` |


#### P05.C05 Eigenstructure of the Hartley Matrix and Gauss-Sum Traces  (leaves 290..295, 6 leaves)

| ord | key | kind | expression | trace of H_N, multiplicity of +sqrt(N) and of -sqrt(N) (Gauss sum G(N) = sum_k e**(2*pi*i*k**2/N) = (1 + i)*sqrt(N), sqrt(N), 0, i*sqrt(N) for N = 0, 1, 2, 3 mod 4; tr = Re G + Im G) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 290 | `6aabbbc1` | `Rule` | `Eigenvalues of H_N` | `H_N**2 = N*I and H_N symmetric, so the eigenvalues are +sqrt(N) and -sqrt(N); the multiplicity of +sqrt(N) is (N + tr(H_N)/sqrt(N))/2 with tr(H_N) = sum_k (cos(2*pi*k**2/N) + sin(2*pi*k**2/N))` |
| 291 | `06c79bc0` | `Rule` | `Hartley matrix and DFT eigenvalues` | `F_N has eigenvalues in {1, -i, -1, i} times sqrt(N) while H_N has only +-sqrt(N); H_N = (1 + i)/2*F_N + (1 - i)/2*conj(F_N) (verified N = 5)` |
| | | | **Multiplicities of the Hartley matrix eigenvalues** | |
| 292 | `3f0bdb9c` | `Row` | `N = 0 mod 4` | `G(N) = (1+i)*sqrt(N); tr(H_N) = 2*sqrt(N); multiplicity of +sqrt(N) = N/2 + 1; of -sqrt(N) = N/2 - 1` |
| 293 | `67b90d0b` | `Row` | `N = 1 mod 4` | `G(N) = sqrt(N); tr(H_N) = sqrt(N); multiplicity of +sqrt(N) = (N + 1)/2; of -sqrt(N) = (N - 1)/2` |
| 294 | `9537d1e6` | `Row` | `N = 2 mod 4` | `G(N) = 0; tr(H_N) = 0; multiplicity of +sqrt(N) = N/2; of -sqrt(N) = N/2` |
| 295 | `c3ce0b05` | `Row` | `N = 3 mod 4` | `G(N) = i*sqrt(N); tr(H_N) = sqrt(N); multiplicity of +sqrt(N) = (N + 1)/2; of -sqrt(N) = (N - 1)/2` |


#### P05.C06 Generalised Hartley Transforms (Shifted Kernels) and Two-Dimensional Versions  (leaves 296..304, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 296 | `8f88be18` | `Rule` | `Shifted (generalised) DHT: DHT_(a,b)[k]` | `sum_(n=0..N-1) x[n]*cas(2*pi*(n + a)*(k + b)/N) with a, b in {0, 1/2}: (0,0) the ordinary DHT, (1/2,0) DHT-II, (0,1/2) DHT-III, (1/2,1/2) DHT-IV (naming parallel to the DCT types)` |
| 297 | `9ee1af99` | `Rule` | `Orthogonality of shifted DHTs` | `each shifted DHT matrix H_(a,b) satisfies H_(a,b)*H_(a,b)^T = N*I and its inverse is (1/N)*H_(b,a): the (0,0) and (1/2,1/2) types are self-inverse up to 1/N while the (1/2,0) and (0,1/2) types are inverses of each other (verified N = 5, 6, 8)` |
| 298 | `79a0cafc` | `Rule` | `Shifted DHT from the shifted DFT` | `DHT_(a,b)[k] = Re Z[k] - Im Z[k] with Z[k] = sum_n x[n]*e**(-2*pi*i*(n + a)*(k + b)/N) the generalised DFT (GDFT) of the same shifts (Bouguezel-Ahmad-Swamy 2006 and Britanak-Rao 1999 families)` |
| 299 | `d85e244e` | `Rule` | `Hartley versus cosine-sine decomposition` | `DHT_(a,b) = C_(a,b) + S_(a,b) with C = cos(2*pi*(n+a)*(k+b)/N) and S = sin(...) real matrices; for a = b = 0 and the half-sample types the matrices C_(a,b) are the real even-symmetric parts of the GDFT and are related to the DCT of order 2N (extension type) as in the DCT/DFT table` |
| 300 | `098bfbf0` | `Rule` | `Two-dimensional separable DHT: S[k,l]` | `sum_(m=0..M-1) sum_(n=0..N-1) x[m,n]*cas(2*pi*m*k/M)*cas(2*pi*n*l/N) (row-column Hartley), self-inverse up to 1/(M*N); not equal to the true 2D DHT below` |
| 301 | `6560dc24` | `Rule` | `Two-dimensional (non-separable) DHT: T[k,l]` | `sum_(m,n) x[m,n]*cas(2*pi*(m*k/M + n*l/N)) = Re X[k,l] - Im X[k,l] for real x with X the 2D DFT; it is self-inverse up to 1/(M*N) and the kernel is a function of the dot product of frequency and position` |
| 302 | `39c99791` | `Rule` | `Separable versus true 2D Hartley` | `T[k,l] = (1/2)*(S[k,l] + S[-k,l] + S[k,-l] - S[-k,-l]) (indices mod M, mod N; Bracewell 1986; verified 5 x 6)` |
| 303 | `ba396b06` | `Rule` | `3D and nD Hartley` | `the nD Hartley transform with kernel cas(2*pi*k.n/N) = Re - Im of the nD DFT is self-inverse up to 1/prod(N_j), while the separable (row-column) variant differs from it for d >= 2 (the 2D relation above); multiplierless 3D DHT approximations for medical-image compression exist in the arXiv literature` |
| 304 | `81c9fc17` | `Rule` | `DHT through DCT-I and DST-I of half length` | `for even N with x_e[n] = (x[n] + x[N-n])/2, x_o[n] = (x[n] - x[N-n])/2: H[k] = x[0] + (-1)**k*x[N/2] + 2*sum_(n=1..N/2-1) x_e[n]*cos(2*pi*n*k/N) + 2*sum_(n=1..N/2-1) x_o[n]*sin(2*pi*n*k/N), i.e. the cosine part is a DCT-I-type sum over N/2 + 1 points and the sine part a DST-I-type sum over N/2 - 1 points (verified N = 8)` |


#### P05.C07 Fast Hartley Transform Algorithms and Operation Counts  (leaves 305..320, 16 leaves)

| ord | key | kind | expression | radix-2 FHT counts (real multiplications, real additions) from the instrumented implementation |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 305 | `7a8073e3` | `Rule` | `Radix-2 decimation-in-time FHT` | `with x_e, x_o the even- and odd-indexed halves and H_e, H_o their length-N/2 DHTs: H[k] = H_e[k mod N/2] + cos(2*pi*k/N)*H_o[k mod N/2] + sin(2*pi*k/N)*H_o[-k mod N/2], k = 0..N-1 (Bracewell 1984, Sorensen et al 1985); the pair (k, k + N/2) shares the products p = cos*H_o[k] + sin*H_o[-k]: H[k] = H_e + p, H[k + N/2] = H_e - p` |
| 306 | `2aa6d623` | `Rule` | `Radix-2 FHT operation count (instrumented)` | `real multiplications M(N) = N*log2(N) - 3*N + 4 and real additions A(N) = (3/2)*N*log2(N) - (3/2)*N + 2 for N = 2**L >= 2 (twiddle products by 0 and 1 free; k = 0 and k = N/4 butterflies need no multiplication); total (5/2)*N*log2(N) - (9/2)*N + 6, measured with an instrumented implementation for N = 2..1024 and compared with the O(N**2) definition (max error < 1e-8)` |
| 307 | `7c79fe62` | `Rule` | `Split-radix FHT` | `the split-radix variant (radix-2 for the even outputs, radix-4 for the odd ones) of Sorensen, Jones, Burrus and Heideman (1985, On computing the discrete Hartley transform) has the same leading operation count as the split-radix FFT for real data, so the DHT is not faster than a well-tuned real FFT; the exact published counts are quoted from the literature and not re-derived here` |
| 308 | `867559db` | `Rule` | `Real FFT versus DHT` | `a length-N real DFT can be obtained from a length-N/2 complex FFT plus an O(N) post-processing step; since this has essentially the cost of the FHT (Sorensen et al 1987), the claimed speed advantage of the DHT over the FFT for real data disappears in optimised implementations (the rationale for FFTW and FFTPACK using real-to-halfcomplex FFTs rather than FHT)` |
| 309 | `610f77d3` | `Rule` | `Hartley differentiation` | `for a band-limited periodic real sequence and omega_k = 2*pi*k/N for signed index k in (-N/2, N/2), the spectral derivative has DHT H'[k] = -omega_k*H[-k] (k signed; the Nyquist bin is set to 0 for even N); this swaps k and -k and needs only real arithmetic (verified N = 9)` |
| 310 | `bc059695` | `Rule` | `Hartley transform of a real delta comb` | `if x[n] = 1 for n multiple of L (N = L*K) and 0 otherwise then H[k] = K for k multiple of K and 0 otherwise (the DHT of a comb is a comb, as for the DFT; verified N = 12, L = 3)` |
| | | | **Radix-2 FHT counts by size** | |
| 311 | `3eaf9082` | `Row` | `N = 2` | `0 real multiplications, 2 real additions, total 2` |
| 312 | `38af8710` | `Row` | `N = 4` | `0 real multiplications, 8 real additions, total 8` |
| 313 | `44af99f4` | `Row` | `N = 8` | `4 real multiplications, 26 real additions, total 30` |
| 314 | `f45ddf9b` | `Row` | `N = 16` | `20 real multiplications, 74 real additions, total 94` |
| 315 | `68631365` | `Row` | `N = 32` | `68 real multiplications, 194 real additions, total 262` |
| 316 | `64564126` | `Row` | `N = 64` | `196 real multiplications, 482 real additions, total 678` |
| 317 | `dad0de0d` | `Row` | `N = 128` | `516 real multiplications, 1154 real additions, total 1670` |
| 318 | `ba67a719` | `Row` | `N = 256` | `1284 real multiplications, 2690 real additions, total 3974` |
| 319 | `1b38adec` | `Row` | `N = 512` | `3076 real multiplications, 6146 real additions, total 9222` |
| 320 | `8a2a915b` | `Row` | `N = 1024` | `7172 real multiplications, 13826 real additions, total 20998` |


### Part P06 — MDCT, IMDCT, TDAC AND LAPPED TRANSFORMS  (leaves 321..371)


#### P06.C01 MDCT and IMDCT - Definitions, Folding and Critical Sampling  (leaves 321..331, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 321 | `c88264c6` | `Rule` | `MDCT definition: X_k` | `sum_(n=0..2N-1) x_n*cos(pi/N*(n + 1/2 + N/2)*(k + 1/2)), k = 0..N-1 (N even; 2N inputs, N outputs; Princen-Bradley 1986, Princen-Johnson-Bradley 1987)` |
| 322 | `1c740627` | `Rule` | `IMDCT definition: y_n` | `(1/N)*sum_(k=0..N-1) X_k*cos(pi/N*(n + 1/2 + N/2)*(k + 1/2)), n = 0..2N-1 (N outputs expand to 2N samples; the IMDCT is not the inverse of the MDCT because MDCT is a 2N -> N map)` |
| 323 | `ad163590` | `Rule` | `MDCT as folded DCT-IV` | `for input blocks (a, b, c, d) of length N/2 each, MDCT(a, b, c, d) = DCT-IV(-c_r - d, a - b_r) with the subscript r denoting reversal and DCT-IV the unnormalised N-point type (verified N = 8)` |
| 324 | `8a66aea6` | `Rule` | `IMDCT as unfolded DCT-IV` | `IMDCT(X) = (1/N)*(v2, -v2_r, -v1_r, -v1)-type unfolding of the DCT-IV output (v1, v2) (first and second halves of DCT-IV(X)): y = (v2, -r(v2), -r(v1), -v1)/N, so one DCT-IV and N sign-reversal copies give the 2N output (verified N = 8)` |
| 325 | `718988c9` | `Rule` | `Time-domain aliasing cancellation (TDAC) identity` | `IMDCT(MDCT(a, b, c, d)) = (a - b_r, b - a_r, c + d_r, d + c_r)/2: the first half of the 2N output carries odd aliasing (a - b_r, b - a_r are antisymmetric under reversal) and the second half even aliasing (c + d_r, d + c_r symmetric), verified N = 8` |
| 326 | `e7c89c8c` | `Rule` | `Unwindowed overlap-add` | `adding the second half of the IMDCT of frame t to the first half of the IMDCT of frame t+1 (which share the block (c, d) = (a', b') of input samples) gives (c + d_r)/2 + (c - d_r)/2 = c and similarly d: the aliasing terms cancel with the IMDCT scale 1/N, for any frame decomposition (rectangular analysis window w = 1)` |
| 327 | `093592ca` | `Rule` | `MDST and its TDAC` | `MDST X_k = sum_(n=0..2N-1) x_n*sin(pi/N*(n + 1/2 + N/2)*(k + 1/2)) with IMDST(MDST(a, b, c, d)) = (a + b_r, b + a_r, c - d_r, d - c_r)/2 using the same 1/N synthesis (verified N = 8)` |
| 328 | `9aea7919` | `Rule` | `MCLT` | `the modulated complex lapped transform is X_k^C = MDCT_k + i*MDST_k (Malvar 1999, with the sign convention of the kernel exp(-i*...) up to conjugation and scaling); it maps N new samples to N complex coefficients (redundancy 2), is used for magnitude spectra free of the MDCT phase fluctuation, and the MDCT part alone already gives perfect reconstruction` |
| 329 | `9640b01f` | `Rule` | `Row orthogonality of the MDCT matrix` | `the N x 2N MDCT matrix M has orthogonal rows with sum_n M_kn*M_ln = N*delta(k,l) (verified N = 8); hence M*M^T = N*I, the Moore-Penrose pseudo-inverse of M is M^T/N, and the IMDCT is exactly M^T/N` |
| 330 | `f6ea261f` | `Rule` | `Aliased reconstruction matrix` | `M^T*M = (N/2)*(I_(2N) + A) with A the 2N x 2N matrix that maps sample i to its mirror image about the centre of its half (index N-1-i in the first half with sign -1, index 3*N-1-i in the second half with sign +1); equivalently IMDCT(MDCT x) = (I + A)*x/2 with the 1/N-scaled IMDCT (verified N = 8)` |
| 331 | `4d71bb66` | `Rule` | `Critical sampling and frame count` | `each hop of N new samples yields N coefficients (critical sampling); to reconstruct a signal of L samples with window length 2N and hop N, F = ceil(L/N) + 1 frames are needed (N zeros before the signal; first frame starts at sample -N; the last frame ends at or after sample L + N), giving F*N coefficients for L samples, an excess of at most 2*N - 1 (verified by reconstruction for N = 8, L = 1, 7, 8, 9, 16, 37, 40)` |


#### P06.C02 Windows and the Princen-Bradley Condition  (leaves 332..346, 15 leaves)

| ord | key | kind | expression | Definition (n = 0..2N-1) and properties |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 332 | `5b13f7fb` | `Rule` | `Princen-Bradley condition` | `for a symmetric window w_n = w_(2N-1-n) (n = 0..2N-1) the windowed MDCT/IMDCT chain with analysis and synthesis window w reconstructs perfectly iff w_n**2 + w_(n+N)**2 = 1 for n = 0..N-1 (power complementarity), provided the IMDCT is scaled by 2/N instead of 1/N (with the 1/N IMDCT of the TDAC identity the overlap-add returns x/2)` |
| 333 | `1a4f3a08` | `Rule` | `Biorthogonal window pairs` | `if the analysis window w_a is symmetric (w_a(n) = w_a(2N-1-n)) and w_s(n) = w_a(n)/(w_a(n)**2 + w_a(n+N)**2) then the pair (w_a, w_s) gives perfect reconstruction for the MDCT/IMDCT chain with scale 2/N (generalises the Princen-Bradley window, which is the case w_a = w_s with w_a(n)**2 + w_a(n+N)**2 = 1; verified for a random positive symmetric window)` |
| 334 | `bd6f8cdc` | `Rule` | `Low-overlap windows` | `a window that is 0 on the first (N - K)/2 samples, rises with a Princen-Bradley slope (for example the sine slope) over K samples (0 < K <= N) and is 1 on the following (N - K)/2 samples, mirrored in the second half, still satisfies perfect reconstruction (Opus/CELT uses a short overlap of 2.5 ms; Vorbis windows between blocks of different sizes use the same construction; verified N = 8, K = 4)` |
| 335 | `e61172db` | `Rule` | `Block switching windows` | `when adjacent frames use different transform sizes, the overlapping halves of the two windows must be mirror images of the same Princen-Bradley slope of the shorter overlap, so that aliasing terms of the two frames cancel (AAC long-start and long-stop windows, Vorbis long/short, Edler 1989 window switching); the condition is local to each overlap` |
| 336 | `1b584399` | `Rule` | `MDCT orthonormal scaling (MLT)` | `with the window satisfying Princen-Bradley the scaled coefficients X_k*sqrt(2/N) form an orthogonal lapped transform (the modulated lapped transform, MLT; Malvar 1990): the stacked analysis operator T satisfies T^T*T = I on l2(Z), so sum_t sum_k (X_(t,k)*sqrt(2/N))**2 = sum_n x_n**2 for signals padded to cover all frames (Parseval; verified N = 8, L = 37)` |
| 337 | `93c635f3` | `Rule` | `MLT basis functions` | `p_k(n) = w_n*sqrt(2/N)*cos(pi/N*(n + (N + 1)/2)*(k + 1/2)), n = 0..2N-1, k = 0..N-1 (the same as n + 1/2 + N/2); sum_n p_k(n)*p_l(n + m*N) = delta(k,l)*delta(m,0) for the Princen-Bradley window (orthogonality of the lapped basis and its shifts; verified numerically N = 4)` |
| | | | **Standard MDCT windows** | |
| 338 | `ea333651` | `Row` | `Rectangular (no window)` | `w_n = 1; fails Princen-Bradley (w_n**2 + w_(n+N)**2 = 2) and in the unwindowed chain TDAC still cancels aliasing with 1/N scaling but the frequency selectivity is poor (blocking, sidelobes -13 dB)` |
| 339 | `61c47e36` | `Row` | `Sine window (MLT window)` | `w_n = sin(pi*(n + 1/2)/(2*N)); satisfies Princen-Bradley exactly because sin(pi*(n + N + 1/2)/(2*N)) = cos(pi*(n + 1/2)/(2*N)); used in MP3 (36-sample long window) and as the sine option of AAC` |
| 340 | `7818ecf8` | `Row` | `Vorbis power-complementary window` | `w_n = sin((pi/2)*sin(pi*(n + 1/2)/(2*N))**2); satisfies Princen-Bradley because sin**2(t) + sin**2(t + pi/2) = 1 inside the outer sine argument; better far-stopband rejection than the sine window; used in Ogg Vorbis and (in its short-overlap form) in Opus/CELT` |
| 341 | `72694323` | `Row` | `Kaiser-Bessel-derived (KBD) window` | `w_n = sqrt(sum_(j=0..n) v_j / sum_(j=0..N) v_j) for 0 <= n < N and w_n = w_(2N-1-n) for N <= n < 2N, with the Kaiser kernel v_j = I_0(pi*alpha*sqrt(1 - (2*j/N - 1)**2)), j = 0..N; satisfies Princen-Bradley by construction; AC-3 uses alpha = 5 and AAC alpha = 4 (long) and 6 (short) as quoted from the codec descriptions` |
| 342 | `a2a10f3b` | `Row` | `Frequency-response trade-off` | `the sine window gives the narrower main lobe and better near-in selectivity while the KBD windows give much lower far-away sidelobes; increasing alpha widens the main lobe and lowers the sidelobes (qualitative statement from the windowing literature, not recomputed here)` |
| | | | **Window values for N = 8 (frame length 16)** | |
| 343 | `ea5539cf` | `Row` | `Sine window, N = 8` | `0.098017, 0.290285, 0.471397, 0.634393, 0.773010, 0.881921, 0.956940, 0.995185` |
| 344 | `401816bd` | `Row` | `Vorbis window, N = 8` | `0.015091, 0.131977, 0.342009, 0.590900, 0.806744, 0.939697, 0.991253, 0.999886` |
| 345 | `476f650a` | `Row` | `KBD window alpha = 4, N = 8` | `0.003310, 0.079273, 0.278739, 0.566903, 0.823785, 0.960367, 0.996853, 0.999995` |
| 346 | `809b2620` | `Row` | `KBD window alpha = 6, N = 8` | `0.000175, 0.030174, 0.196071, 0.531048, 0.847341, 0.980590, 0.999545, 1.000000` |


#### P06.C03 MDCT Computation - DCT-IV via a Half-Length Complex FFT  (leaves 347..361, 15 leaves)

| ord | key | kind | expression | DCT-IV via N/2-point radix-2 FFT, instrumented real operations (complex pre/post twiddles counted as 4 mult + 2 add each; radix-2 FFT twiddles 1, -1, i, -i free) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 347 | `f7bc0d9a` | `Rule` | `DCT-IV by an N/2-point complex FFT` | `for even N and X_k = sum_n x_n*cos(pi*(n + 1/2)*(k + 1/2)/N): t_n = (x_(2n) + i*x_(N-1-2n))*e**(-i*pi*(4*n + 1)/(4*N)), n = 0..N/2-1; T = FFT_(N/2)(t); y_k = T_k*e**(-i*pi*k/N); then X_(2k) = Re(y_k) and X_(N-1-2k) = -Im(y_k) (verified N = 8, 16, 32)` |
| 348 | `bc71f491` | `Rule` | `MDCT total cost via the half-length FFT` | `MDCT = N additions (folding, N/2 sums each of the two kinds) + one DCT-IV; DCT-IV = N/2 complex pre-twiddle products + one N/2-point complex FFT + N/2 complex post-twiddle products; with a radix-2 FFT and the count model below this is about (N/2)*log2(N/2) butterflies plus 2*(N/2) twiddle products` |
| 349 | `394c20a8` | `Rule` | `Radix-2 FFT count model used above` | `for the N-point complex radix-2 DIT FFT with trivial twiddles free: real multiplications 2*N*log2(N) - 6*N + 8, real additions 3*N*log2(N) - 3*N + 4 (N = 2**L >= 4, instrumented for N up to 256); this is a count model of one implementation, not the minimum (split-radix lowers it, see T02)` |
| 350 | `21bcd4f8` | `Rule` | `DCT-IV FFT algorithm counts (closed form)` | `real multiplications 2*h*log2(h) + 2*h + 8 and real additions 3*h*log2(h) + h + 4 with h = N/2 for N >= 8 under the count model above (derived from 8*h - 6*h + 2*h*log2(h) + 8 and 4*h + 3*h*log2(h) - 3*h + 4; verified N = 8..1024)` |
| 351 | `4d9e9ab3` | `Rule` | `Even and odd N` | `the half-length FFT algorithm needs N even; for odd N a direct O(N**2) or a Bluestein-type length-N transform is used; practical MDCT sizes are powers of two (AAC 1024/128, Vorbis 64..8192, AC-3 256/128) or products of small primes (Opus/CELT uses 120, 240, 480, 960 coefficients through mixed-radix kernels)` |
| 352 | `9fa0b39e` | `Rule` | `Windowing and overlap cost` | `the analysis window multiplies 2N samples (2N real multiplications) and the synthesis window and overlap-add cost another 2N multiplications and N additions per frame, which is why codecs fold the window into the fold/unfold butterflies (window-fold combination uses 2N multiplications and N additions in total)` |
| | | | **Operation counts of the FFT-based DCT-IV (count model of this implementation)** | |
| 353 | `38af8710` | `Row` | `N = 4` | `16 real multiplications, 12 real additions (total 28); MDCT adds 4 folding additions` |
| 354 | `44af99f4` | `Row` | `N = 8` | `32 real multiplications, 32 real additions (total 64); MDCT adds 8 folding additions` |
| 355 | `f45ddf9b` | `Row` | `N = 16` | `72 real multiplications, 84 real additions (total 156); MDCT adds 16 folding additions` |
| 356 | `68631365` | `Row` | `N = 32` | `168 real multiplications, 212 real additions (total 380); MDCT adds 32 folding additions` |
| 357 | `64564126` | `Row` | `N = 64` | `392 real multiplications, 516 real additions (total 908); MDCT adds 64 folding additions` |
| 358 | `dad0de0d` | `Row` | `N = 128` | `904 real multiplications, 1220 real additions (total 2124); MDCT adds 128 folding additions` |
| 359 | `ba67a719` | `Row` | `N = 256` | `2056 real multiplications, 2820 real additions (total 4876); MDCT adds 256 folding additions` |
| 360 | `1b38adec` | `Row` | `N = 512` | `4616 real multiplications, 6404 real additions (total 11020); MDCT adds 512 folding additions` |
| 361 | `8a2a915b` | `Row` | `N = 1024` | `10248 real multiplications, 14340 real additions (total 24588); MDCT adds 1024 folding additions` |


#### P06.C04 Lapped Orthogonal, Extended Lapped and Biorthogonal Transforms  (leaves 362..371, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 362 | `1bb788a7` | `Rule` | `Lapped transform framework` | `a lapped transform maps overlapping blocks of L = K*N input samples to N coefficients per hop of N samples, i.e. a critically sampled N-channel FIR filter bank with filters of length K*N; K = 1 is a block transform (DCT), K = 2 gives LOT/MLT, K >= 3 gives ELT; perfect reconstruction with orthogonality means the polyphase matrix is paraunitary (Malvar 1992)` |
| 363 | `8095bcfd` | `Rule` | `LOT (Malvar 1989)` | `the lapped orthogonal transform has N basis functions of length 2N (K = 2), symmetric or antisymmetric about the block centre, equals the DCT followed by an orthogonal pre/post-filtering across block boundaries (Malvar 1989, Malvar-Staelin 1989), and has slightly higher coding gain than the DCT for AR(1) sources and visibly fewer blocking artefacts` |
| 364 | `62e6b19b` | `Rule` | `ELT (Malvar 1990)` | `the extended lapped transform has basis p_k(n) = h(n)*sqrt(2/N)*cos(pi/N*(k + 1/2)*(n + (N + 1)/2)), n = 0..2*K*N-1, with h a symmetric window of length 2*K*N; for K = 2 the window h(n) = -1/(2*sqrt(2)) + (1/2)*cos((n + 1/2)*pi/(2*N)), n = 0..4N-1, gives an orthogonal transform: sum_n p_k(n)*p_l(n + m*N) = delta(k,l)*delta(m,0) for all integer m (verified N = 4)` |
| 365 | `b599274d` | `Rule` | `ELT window symmetric and shape` | `the K = 2 ELT window above is symmetric (h(n) = h(4N-1-n)), has values 0.1368, 0.0622, -0.0758, -0.2560, -0.4511, -0.6313, -0.7693, -0.8439 for N = 4, n = 0..7 (verified), and trades a longer filter (4N) for higher stopband attenuation than the MLT sine window` |
| 366 | `2824008e` | `Rule` | `MLT as K = 1 ELT` | `taking K = 1 and h = sine window recovers the MDCT with the sqrt(2/N) scaling (the MLT); the basis above for K = 1 is orthogonal (verified N = 4, 6)` |
| 367 | `d13e03be` | `Rule` | `Paraunitary condition for lapped transforms` | `the polyphase matrix E(z) = sum_m E_m*z**(-m) (E_m the N x N blocks of the stacked basis) is paraunitary (E(z)^T-reversed * E(z) = I on the unit circle) iff sum_m E_m^T*E_(m+j) = delta(j,0)*I for all integers j; it is the matrix form of the orthogonality sums used in the MLT and ELT checks above` |
| 368 | `afa685b8` | `Rule` | `Biorthogonal lapped transforms` | `a biorthogonal LT uses different analysis and synthesis bases satisfying sum_n a_k(n)*s_l(n + m*N) = delta(k,l)*delta(m,0); it allows linear-phase filters with better regularity and integer lifting implementations; the pre-filter/post-filter construction (prefilter across block boundaries, then a block DCT) is the "time-domain lapped transform" used in JPEG XR (HD Photo)` |
| 369 | `a9c5aa6d` | `Rule` | `Pre/post-filter implementation of LOT-like transforms` | `a lapped transform equals a block DCT preceded by a pre-filter P acting across each block boundary (small orthogonal or biorthogonal butterflies on 2*M samples around the boundary) and followed on decoding by the inverse post-filter P**(-1); the time-domain lapped transform of Tran and Nguyen takes this form` |
| 370 | `c178cdbe` | `Rule` | `Time-varying lapped transforms` | `to change the block size N_t from frame to frame while keeping orthogonality, the overlap between two frames of sizes N_1 and N_2 is chosen as an overlap of length at most min(N_1, N_2) with a Princen-Bradley slope (Princen-Bradley window switching, Malvar 1992); this is the structure behind AAC block switching` |
| 371 | `02e0690e` | `Rule` | `Coding standards using the MDCT` | `MP3 (hybrid: 32-band polyphase + 18-point MDCT per band, 576 lines, 36-sample long window), AAC (1024-coefficient frames, 2048-sample window, eight 128-coefficient short blocks of window 256), AC-3 (256-coefficient blocks with 512-sample window), Vorbis (two block sizes, power-of-two, 64..8192), Opus CELT (2.5, 5, 10, 20 ms frames), all as quoted from the codec specifications and not re-derived here` |


### Part P07 — FAST ALGORITHMS FOR THE DCTS AND DSTS: STRUCTURE AND OPERATION COUNTS  (leaves 372..434)


#### P07.C01 DST from DCT - Exact Reduction Identities  (leaves 372..379, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 372 | `3dbcf505` | `Rule` | `DST-II from DCT-II` | `DST-II_k(x) = DCT-II_(N-1-k)(((-1)**n)*x_n): reverse the output and alternate the signs of the input (verified N = 6)` |
| 373 | `5dd743bf` | `Rule` | `DST-III from DCT-III` | `DST-III_k(x) = (-1)**k * DCT-III_k(x_(N-1-n)): reverse the input and alternate the signs of the output (verified N = 6)` |
| 374 | `e7d8fd5d` | `Rule` | `DST-IV from DCT-IV` | `DST-IV_k(x) = DCT-IV_(N-1-k)(((-1)**n)*x_n) = (-1)**k * DCT-IV_k(x_(N-1-n)) (both forms hold; verified N = 6)` |
| 375 | `007a19a7` | `Rule` | `DST-VI, VII from DCT-VIII` | `DST-VI_k(x) = DCT-VIII_(N-1-k)(((-1)**n)*x_n) and DST-VII_k(x) = (-1)**k * DCT-VIII_k(x_(N-1-n)) (verified N = 6)` |
| 376 | `de38f852` | `Rule` | `DST-VIII from DCT-VI and DCT-VII` | `DST-VIII_k(x) = DCT-VI_(N-1-k)(((-1)**n)*x_n) = (-1)**k * DCT-VII_k(x_(N-1-n)) (verified N = 6)` |
| 377 | `9e189386` | `Rule` | `DST-I and DST-V have no DCT partner of the same size` | `no output/input reversal or sign alternation of any DCT of size N reproduces DST-I or DST-V (exhaustive search over all 8 cosine kernels, both reversals and both alternations at N = 6); DST-I is computed from a real FFT of the odd extension of length 2N + 2` |
| 378 | `d4de3f48` | `Rule` | `Same cost for DST and DCT` | `with the identities above every DST of types II, III, IV, VI, VII, VIII costs exactly the corresponding DCT plus at most N sign changes; with sign changes counted free in a fixed-point implementation the operation counts coincide` |
| 379 | `7afd52da` | `Rule` | `Transposition principle` | `the transposed flow graph of a linear algorithm computes the transposed matrix with the same number of multiplications and, for a square algorithm, the same number of additions; hence DCT-III (= DCT-II transposed) and the inverse DCT have the same cost as the DCT-II algorithms below, and the DST-III from the DST-II` |


#### P07.C02 Lee and Wang Recursive Algorithms (Instrumented Counts)  (leaves 380..421, 42 leaves)

| ord | key | kind | expression | Lee DCT-II: real multiplications and additions (instrumented and equal to the closed forms) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 380 | `c0ba2621` | `Rule` | `Lee recursion for the DCT-II` | `with C_N(x)_k = sum_n x_n*cos((2*n + 1)*k*pi/(2*N)): s_n = x_n + x_(N-1-n) and d_n = (x_n - x_(N-1-n))/(2*cos((2*n + 1)*pi/(2*N))) for n < N/2, then C_N(x)_(2k) = C_(N/2)(s)_k and C_N(x)_(2k+1) = C_(N/2)(d)_k + C_(N/2)(d)_(k+1) (with C_(N/2)(d)_(N/2) = 0) (Lee 1984; verified N = 2..64)` |
| 381 | `74b5d86d` | `Rule` | `Lee operation count` | `real multiplications (N/2)*log2(N) (the division by 2*cos(.) is one multiplication by a stored reciprocal) and real additions (3/2)*N*log2(N) - N + 1 for N = 2**L (instrumented for N = 2..1024: for N = 8: 12 multiplications, 29 additions; N = 16: 32 and 81; N = 1024: 5120 and 15361)` |
| 382 | `6f696fc5` | `Rule` | `Lee numerical caveat` | `the stored reciprocals 1/(2*cos((2*n + 1)*pi/(2*N))) reach 1/(2*sin(pi/(2*N))) ~ N/pi at the last n of the top level, so the recursion multiplies intermediate rounding errors by factors that grow with N; orthogonal rotation-based factorisations (LLM, AAN, Givens-type flows) avoid this growth, which is why codecs use them for N = 8 and 16 (qualitative statement; the reciprocal bound is verified, the error growth is not measured here)` |
| 383 | `0eea2994` | `Rule` | `Wang recursion for the DCT-II` | `X_(2k) = C_(N/2)(s)_k and X_(2k+1) = DCT-IV_(N/2)(d)_k with s_n = x_n + x_(N-1-n), d_n = x_n - x_(N-1-n) (n < N/2); the odd outputs form an exact N/2-point DCT-IV because (2n+1)*(2k+1)*pi/(2N) = pi*(n + 1/2)*(k + 1/2)/(N/2) (verified N = 4..64)` |
| 384 | `89ed7d5d` | `Rule` | `DCT-II from DCT-IV recursion cost` | `C2(N) = C2(N/2) + C4(N/2) + N additions, C2(2) = 1 multiplication + 2 additions; with the FFT-based DCT-IV (N/2-point complex FFT) the instrumented totals are in the table below (count model: complex twiddle products 4 mult + 2 add, radix-2 FFT with free trivial twiddles)` |
| 385 | `083b1fe1` | `Rule` | `Makhoul algorithm` | `the DCT-II of x is X_k = Re(e**(-i*pi*k/(2*N))*V_k) where V = DFT_N(v) of the reordered sequence v = (x_0, x_2, ..., x_(N-2), x_(N-1), x_(N-3), ..., x_1) (even indices ascending, odd indices descending; Makhoul 1980; verified N = 2..64): one N-point complex FFT of real data plus N half-complex twiddle products` |
| 386 | `33b1f8a9` | `Rule` | `DCT-II via a 2N-point real-even extension` | `the DFT of the half-sample even extension of length 2N satisfies Y_k = 2*e**(i*pi*k/(2*N))*X_k (extension table) so a 2N-point complex FFT of real data also computes the DCT-II, 2x the work of Makhoul at the same order, now of historical interest (Ahmed-Natarajan-Rao 1974 original route)` |
| 387 | `5bde2206` | `Rule` | `DCT-II via N/2-point complex FFTs` | `the N-point DCT-II can be reduced to one N/2-point complex FFT plus O(N) pre- and post-processing (Vetterli-Nussbaumer 1984, Narasimha-Peterson 1978 variants); implemented in the Wang recursion above through DCT-IV_(N/2) whose kernel uses exactly one N/4-point complex FFT; operation counts are in the tables` |
| 388 | `16260cc6` | `Rule` | `DCT-III by the transposed algorithm` | `the DCT-III (inverse DCT-II up to the factor 2/N) is obtained by running the Lee, Wang or Makhoul flow graph backwards: same number of multiplications and additions; for Lee, X = DCT-III(Z): the odd/even recombination O(k) + O(k+1) becomes a backward accumulation` |
| 389 | `71ba4f0a` | `Rule` | `DCT-I recursion` | `for the DCT-I of size N + 1 (N even, X_j = (1/2)*(x_0 + (-1)**j*x_N) + sum_(n=1..N-1) x_n*cos(pi*n*j/N)): X_(2k) = DCT-I_(N/2+1)(s)_k with s_0 = x_0 + x_N, s_n = x_n + x_(N-n) (0 < n < N/2), s_(N/2) = 2*x_(N/2), and X_(2k+1) = DCT-III_(N/2)(d)_k with d_0 = x_0 - x_N, d_n = x_n - x_(N-n) (0 < n < N/2) (verified N = 8, 16)` |
| 390 | `ad6c9943` | `Rule` | `DCT-I via real FFT of the even extension` | `X_j = Re DFT_(2N)(y)_j/2 for the whole-sample even extension y = (x_0..x_N, x_(N-1)..x_1) of length 2N (extension table with P = 2*(N + 1) - 2); cost one real FFT of length 2N, the basis of fast Clenshaw-Curtis rules and of the FFTW REDFT00 kernel` |
| 391 | `a458cc77` | `Rule` | `Direct matrix method baseline` | `the definition costs N**2 real multiplications and N*(N - 1) real additions (N = 8: 64 and 56), the baseline for all counts in this part` |
| 392 | `9ea6c743` | `Rule` | `Heideman and Duhamel-Guillemot lower bound` | `the multiplicative complexity (number of non-scalar multiplications over the rationals) of the DCT-II of length N = 2**n is 2**(n+1) - n - 2: 1, 4, 11, 26 for N = 2, 4, 8, 16 (Heideman 1988 and Duhamel-Guillemot 1990; quoted from the literature and not re-derived here); LLM 8-point attains 11, so no 8-point DCT algorithm over the rationals-extended-by-constants uses fewer multiplications` |
| | | | **Lee counts by size** | |
| 393 | `3eaf9082` | `Row` | `N = 2` | `1 real multiplications, 2 real additions, total 3` |
| 394 | `38af8710` | `Row` | `N = 4` | `4 real multiplications, 9 real additions, total 13` |
| 395 | `44af99f4` | `Row` | `N = 8` | `12 real multiplications, 29 real additions, total 41` |
| 396 | `f45ddf9b` | `Row` | `N = 16` | `32 real multiplications, 81 real additions, total 113` |
| 397 | `68631365` | `Row` | `N = 32` | `80 real multiplications, 209 real additions, total 289` |
| 398 | `64564126` | `Row` | `N = 64` | `192 real multiplications, 513 real additions, total 705` |
| 399 | `dad0de0d` | `Row` | `N = 128` | `448 real multiplications, 1217 real additions, total 1665` |
| 400 | `ba67a719` | `Row` | `N = 256` | `1024 real multiplications, 2817 real additions, total 3841` |
| 401 | `1b38adec` | `Row` | `N = 512` | `2304 real multiplications, 6401 real additions, total 8705` |
| 402 | `8a2a915b` | `Row` | `N = 1024` | `5120 real multiplications, 14337 real additions, total 19457` |
| | | | **Wang recursion counts by size** | |
| 403 | `38af8710` | `Row` | `N = 4` | `9 real multiplications, 10 real additions, total 19` |
| 404 | `44af99f4` | `Row` | `N = 8` | `25 real multiplications, 30 real additions, total 55` |
| 405 | `f45ddf9b` | `Row` | `N = 16` | `57 real multiplications, 78 real additions, total 135` |
| 406 | `68631365` | `Row` | `N = 32` | `129 real multiplications, 194 real additions, total 323` |
| 407 | `64564126` | `Row` | `N = 64` | `297 real multiplications, 470 real additions, total 767` |
| 408 | `dad0de0d` | `Row` | `N = 128` | `689 real multiplications, 1114 real additions, total 1803` |
| 409 | `ba67a719` | `Row` | `N = 256` | `1593 real multiplications, 2590 real additions, total 4183` |
| 410 | `1b38adec` | `Row` | `N = 512` | `3649 real multiplications, 5922 real additions, total 9571` |
| 411 | `8a2a915b` | `Row` | `N = 1024` | `8265 real multiplications, 13350 real additions, total 21615` |
| | | | **Makhoul counts by size** | |
| 412 | `3eaf9082` | `Row` | `N = 2` | `4 real multiplications, 6 real additions, total 10` |
| 413 | `38af8710` | `Row` | `N = 4` | `8 real multiplications, 20 real additions, total 28` |
| 414 | `44af99f4` | `Row` | `N = 8` | `24 real multiplications, 60 real additions, total 84` |
| 415 | `f45ddf9b` | `Row` | `N = 16` | `72 real multiplications, 164 real additions, total 236` |
| 416 | `68631365` | `Row` | `N = 32` | `200 real multiplications, 420 real additions, total 620` |
| 417 | `64564126` | `Row` | `N = 64` | `520 real multiplications, 1028 real additions, total 1548` |
| 418 | `dad0de0d` | `Row` | `N = 128` | `1288 real multiplications, 2436 real additions, total 3724` |
| 419 | `ba67a719` | `Row` | `N = 256` | `3080 real multiplications, 5636 real additions, total 8716` |
| 420 | `1b38adec` | `Row` | `N = 512` | `7176 real multiplications, 12804 real additions, total 19980` |
| 421 | `8a2a915b` | `Row` | `N = 1024` | `16392 real multiplications, 28676 real additions, total 45068` |


#### P07.C03 Eight-Point DCT Algorithms (Verified Flow Graphs and Counts)  (leaves 422..434, 13 leaves)

| ord | key | kind | expression | Structure and counts (real operations per 8 inputs; verified against the definition) |
|---:|:---|:---|:---|:---|
| | | | **Eight-point algorithms** | |
| 422 | `719f2a77` | `Row` | `Direct matrix-vector` | `64 multiplications, 56 additions` |
| 423 | `bf4f4fa6` | `Row` | `Even/odd decomposition with the odd 4 x 4 block done directly (Chen-Smith-Fralick style)` | `21 multiplications, 28 additions (instrumented: butterflies 8, even part 4 + 2 + 2, odd part 4 outputs x (4 mult, 3 add)); the published Chen-Smith-Fralick 1977 flow graph uses a sparser factorisation of the odd part with 16 multiplications and 26 additions (quoted)` |
| 424 | `62648d9f` | `Row` | `Lee recursion` | `12 multiplications, 29 additions` |
| 425 | `883bf6b6` | `Row` | `Wang recursion with FFT-based DCT-IV (count model)` | `25 multiplications, 30 additions (small sizes are dominated by twiddle products counted as general complex multiplications)` |
| 426 | `cb0c1a30` | `Row` | `Makhoul 8-point complex FFT (count model)` | `24 multiplications, 60 additions` |
| 427 | `313b556f` | `Row` | `Arai-Agui-Nakajima (AAN, scaled)` | `5 multiplications, 29 additions plus 8 output scale factors; with the scale factors folded into the quantiser the DCT needs only 5 multiplications; X_on_0 = o_0/(2*sqrt(2)) and X_on_k = o_k/(4*cos(k*pi/16)) (k = 1..7) with o the AAN outputs (verified)` |
| 428 | `2741f7ed` | `Row` | `IJG slow-integer (LLM-derived) flow` | `12 multiplications, 32 additions; output = 2*sqrt(2)*orthonormal DCT-II (verified)` |
| 429 | `95d85015` | `Row` | `Loeffler-Ligtenberg-Moschytz (LLM 1989)` | `11 multiplications and 29 additions with 3-multiplication rotations (published; equals the lower bound 11); the IJG slow-integer flow above is an LLM-derived factorisation with 12 multiplications and 32 additions` |
| 430 | `321924de` | `Row` | `Winograd / Feig-Winograd 1D 8-point` | `13 multiplications, 29 additions (quoted; Feig-Winograd 1992 and Winograd 1978 type)` |
| | | | **Rules** | |
| 431 | `170eefd4` | `Rule` | `AAN constants` | `cos(pi/4) = 0.707106781, cos(3*pi/8) = 0.382683433, sqrt(2)*cos(3*pi/8) = 0.541196100, sqrt(2)*cos(pi/8) = 1.306562965 (the five multiplications of the flow use these four constants: 0.707106781 twice (even rotation and odd centre term), then 0.382683433, 0.541196100 and 1.306562965 once each in the odd rotation)` |
| 432 | `36664494` | `Rule` | `AAN output scale factors` | `s_0 = 1/(2*sqrt(2)) and s_k = 1/(4*cos(k*pi/16)) for k = 1..7: 0.353553, 0.254898, 0.270598, 0.300672, 0.353553, 0.449988, 0.653281, 1.281458; the orthonormal coefficient is X_on_k = s_k*o_k where o_k are the AAN outputs (verified N = 8)` |
| 433 | `c48a1e46` | `Rule` | `IJG slow-integer constants` | `the twelve fixed-point constants (value, closed form with a_k = sqrt(2)*cos(k*pi/16)): 0.298631336 = -a_1 + a_3 + a_5 - a_7; 0.390180644 = a_3 - a_5; 0.541196100 = sqrt(2)*cos(3*pi/8); 0.765366865 = sqrt(2)*(cos(pi/8) - cos(3*pi/8)); 0.899976223 = a_3 - a_7; 1.175875602 = a_3; 1.501321110 = a_1 + a_3 - a_5 - a_7; 1.847759065 = 2*cos(pi/8); 1.961570560 = a_3 + a_5; 2.053119869 = a_1 + a_3 - a_5 + a_7; 2.562915447 = a_1 + a_3; 3.072711026 = a_1 + a_3 + a_5 - a_7 (all identities verified numerically to 1e-8; IJG scales them by 2**13)` |
| 434 | `effd8be8` | `Rule` | `Two-dimensional 8 x 8 counts from 1D algorithms` | `row-column: 16 length-8 transforms: AAN 80 multiplications and 464 additions (the 64 scale factors fold into the quantisation table), IJG slow-integer 192 and 512, Lee 192 and 464, direct matrix 1024 and 896; Feig-Winograd 1992 2D 8 x 8 DCT: 94 multiplications and 454 additions (quoted; this is a non-row-column algorithm)` |


### Part P08 — TWO- AND N-DIMENSIONAL DCTS AND THE JPEG 8 X 8 DCT  (leaves 435..532)


#### P08.C01 Separable 2D and nD DCT - Definitions, Matrix Form and Counts  (leaves 435..444, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 435 | `91dbcef0` | `Rule` | `2D DCT-II (orthonormal): X[u,v]` | `(2/sqrt(M*N))*c(u)*c(v)*sum_(m=0..M-1) sum_(n=0..N-1) x[m,n]*cos(pi*(2*m + 1)*u/(2*M))*cos(pi*(2*n + 1)*v/(2*N)), c(0) = 1/sqrt(2), c(k) = 1 otherwise; the matrix form is X = T_M*x*T_N^T with T the orthonormal 1D DCT-II matrix and the inverse x = T_M^T*X*T_N (JPEG uses M = N = 8)` |
| 436 | `2079454d` | `Rule` | `Separability and Kronecker form` | `vec(T_M*x*T_N^T) = (T_N kron T_M)*vec(x), so the 2D DCT matrix is the Kronecker product of the 1D matrices, orthogonal because Kronecker products of orthogonal matrices are orthogonal; the 2D inverse is the transpose of the same Kronecker product; the same holds for every DCT/DST type and any mixture of types per axis` |
| 437 | `c04a71c6` | `Rule` | `nD DCT` | `the d-dimensional transform is applied along each axis in turn: d*N**(d-1) one-dimensional transforms of length N for an N**d array (2*N for d = 2, 3*N**2 for d = 3), the order of axes being irrelevant in exact arithmetic` |
| 438 | `6e412391` | `Rule` | `2D basis images` | `the (u,v) basis image is b_(u,v)[m,n] = alpha(u)*alpha(v)*cos(pi*(2m+1)*u/(2M))*cos(pi*(2n+1)*v/(2N)), alpha(0) = sqrt(1/M), alpha(k) = sqrt(2/M); the 64 images of the 8 x 8 DCT are orthonormal and (u,v) has u half-periods of cosine in the vertical (row) and v in the horizontal direction` |
| 439 | `72509dd0` | `Rule` | `DC coefficient of the 2D DCT` | `X[0,0] = (1/sqrt(M*N))*sum_(m,n) x[m,n] = sqrt(M*N)*mean(x) (8 x 8: X[0,0] = 8*mean(x))` |
| 440 | `9ab6c74d` | `Rule` | `2D Parseval` | `sum_(u,v) X[u,v]**2 = sum_(m,n) x[m,n]**2 for the orthonormal 2D DCT (verified on the JPEG example block below to 1e-9)` |
| 441 | `a6ebb142` | `Rule` | `2D transform with separable and non-separable counts` | `row-column with the Lee algorithm costs 2*N 1D transforms: multiplications N**2*log2(N) and additions 3*N**2*log2(N) - 2*N**2 + 2*N (N = 8: 192 and 464, verified by instrumentation of 16 length-8 Lee transforms); direct separable matrix multiplication costs 2*N**3 multiplications (N = 8: 1024), the direct 4-fold sum N**4 (N = 8: 4096)` |
| 442 | `8b422b0a` | `Rule` | `Non-row-column 2D algorithms` | `vector-radix and polynomial-transform algorithms (Kamangar-Rao 1982, Vetterli 1985, Cho-Lee 1991, Nussbaumer-Quandalle 1978, Duhamel-Guillemot 1990, Feig-Winograd 1992) lower the multiplication count of the 2D N x N DCT below the row-column value, for 8 x 8 Feig-Winograd reaches 94 multiplications and 454 additions; the saving shrinks relative to the cost of a more irregular dataflow, so codecs use row-column with 1D fast kernels (quoted from the literature)` |
| 443 | `1e406705` | `Rule` | `3D DCT` | `the 3D DCT-II of an N**3 volume is X = (T kron T kron T)*vec(x) and is used for hyperspectral and video cubes (Abousleman-Marcellin-Hunt 1995, 3D DCT video coding, arXiv multidimensional multiplierless 8 x 8 x 8 approximations); cost 3*N**2 length-N transforms` |
| 444 | `72947db4` | `Rule` | `Real-valued 2D FFT route` | `the 2D DCT-II can be obtained from the 2M x 2N DFT of the doubly mirrored array: Y[k,l] = 4*e**(i*pi*k/(2M))*e**(i*pi*l/(2N))*X_unnorm[k,l] (verified 4 x 5, see the extension table and the 2D siblings T03); cheaper algorithms use the 1D FFT-based DCT per axis` |


#### P08.C02 The JPEG 8 x 8 DCT - Exact Matrix and Worked Example  (leaves 445..489, 45 leaves)

| ord | key | kind | expression | entries n = 0..7 (6 digits) |
|---:|:---|:---|:---|:---|
| | | | **The 8 x 8 DCT-II matrix** | |
| 445 | `821fd8b0` | `Row` | `T_8 row 0` | `0.353553, 0.353553, 0.353553, 0.353553, 0.353553, 0.353553, 0.353553, 0.353553` |
| 446 | `831fda43` | `Row` | `T_8 row 1` | `0.490393, 0.415735, 0.277785, 0.097545, -0.097545, -0.277785, -0.415735, -0.490393` |
| 447 | `841fdbd6` | `Row` | `T_8 row 2` | `0.461940, 0.191342, -0.191342, -0.461940, -0.461940, -0.191342, 0.191342, 0.461940` |
| 448 | `851fdd69` | `Row` | `T_8 row 3` | `0.415735, -0.097545, -0.490393, -0.277785, 0.277785, 0.490393, 0.097545, -0.415735` |
| 449 | `861fdefc` | `Row` | `T_8 row 4` | `0.353553, -0.353553, -0.353553, 0.353553, 0.353553, -0.353553, -0.353553, 0.353553` |
| 450 | `871fe08f` | `Row` | `T_8 row 5` | `0.277785, -0.490393, 0.097545, 0.415735, -0.415735, -0.097545, 0.490393, -0.277785` |
| 451 | `881fe222` | `Row` | `T_8 row 6` | `0.191342, -0.461940, 0.461940, -0.191342, -0.191342, 0.461940, -0.461940, 0.191342` |
| 452 | `891fe3b5` | `Row` | `T_8 row 7` | `0.097545, -0.277785, 0.415735, -0.490393, 0.490393, -0.415735, 0.277785, -0.097545` |
| | | | **Rules** | |
| 453 | `10c09627` | `Rule` | `T_8 exact entry values` | `the entries are +-a_j with a_0 = 1/(2*sqrt(2)) = 0.353553, a_1 = cos(pi/16)/2 = 0.490393, a_2 = cos(pi/8)/2 = 0.461940, a_3 = cos(3*pi/16)/2 = 0.415735, a_4 = cos(pi/4)/2 = 0.353553, a_5 = cos(5*pi/16)/2 = 0.277785, a_6 = cos(3*pi/8)/2 = 0.191342, a_7 = cos(7*pi/16)/2 = 0.097545 (only seven distinct magnitudes; verified)` |
| 454 | `a7f75f51` | `Rule` | `JPEG level shift` | `for 8-bit samples 0..255 the value 128 is subtracted before the DCT so the input range is [-128, 127]; for P-bit samples 2**(P-1) is subtracted and decoders add it back with clamping to [0, 2**P - 1]` |
| 455 | `744ea234` | `Rule` | `DC range of the 8-bit JPEG DCT` | `X[0,0] = 8*mean of the level-shifted block lies in [-1024, 1016] (all samples -128 gives -1024, all 127 gives 1016); the exact attainable ranges of the AC coefficients are in the table below` |
| 456 | `31f57381` | `Rule` | `Largest possible coefficient magnitude` | `over all 64 coefficients the largest attainable magnitude of the orthonormal 8 x 8 DCT of 8-bit data is 1024 (the DC coefficient, minimum value); the AC coefficients G[4,0], G[0,4], G[4,4] reach +-1020 and the others less, so all unquantised coefficients fit in 11 bits plus sign (verified by exact extremisation of each basis image over integer pixels in [-128, 127])` |
| 457 | `01e3a00e` | `Rule` | `Worked example verification` | `the orthonormal 2D DCT of the level-shifted block reproduces the listed 8 x 8 coefficient matrix G to within 0.005 (maximum deviation 0.005, i.e. rounding of the printed two decimals), the printed values being G[0,0] = -415.38, G[0,1] = -30.19, G[1,0] = 4.47, G[7,7] = 1.68` |
| | | | **Exact coefficient ranges (selected)** | |
| 458 | `731777a4` | `Row` | `G[0,0]` | `min -1024.00, max 1016.00` |
| 459 | `b7141119` | `Row` | `G[0,1]` | `min -924.25, max 924.25` |
| 460 | `646f6649` | `Row` | `G[1,0]` | `min -924.25, max 924.25` |
| 461 | `2072ccd4` | `Row` | `G[1,1]` | `min -837.49, max 837.49` |
| 462 | `b31a1afb` | `Row` | `G[0,7]` | `min -924.25, max 924.25` |
| 463 | `c3169ec3` | `Row` | `G[7,0]` | `min -924.25, max 924.25` |
| 464 | `0314c4ec` | `Row` | `G[7,7]` | `min -837.49, max 837.49` |
| 465 | `b6d01963` | `Row` | `G[3,4]` | `min -924.25, max 924.25` |
| | | | **Worked example, 8 x 8 block** | |
| 466 | `4adcc46f` | `Row` | `Original block row 0` | `[52, 55, 61, 66, 70, 61, 64, 73]` |
| 467 | `49dcc2dc` | `Row` | `Original block row 1` | `[63, 59, 55, 90, 109, 85, 69, 72]` |
| 468 | `4cdcc795` | `Row` | `Original block row 2` | `[62, 59, 68, 113, 144, 104, 66, 73]` |
| 469 | `4bdcc602` | `Row` | `Original block row 3` | `[63, 58, 71, 122, 154, 106, 70, 69]` |
| 470 | `46dcbe23` | `Row` | `Original block row 4` | `[67, 61, 68, 104, 126, 88, 68, 70]` |
| 471 | `45dcbc90` | `Row` | `Original block row 5` | `[79, 65, 60, 70, 77, 68, 58, 75]` |
| 472 | `48dcc149` | `Row` | `Original block row 6` | `[85, 71, 64, 59, 55, 61, 65, 83]` |
| 473 | `47dcbfb6` | `Row` | `Original block row 7` | `[87, 79, 69, 68, 65, 76, 78, 94]` |
| 474 | `1f6bc49a` | `Row` | `Level-shifted block row 0` | `[-76, -73, -67, -62, -58, -67, -64, -55]` |
| 475 | `206bc62d` | `Row` | `Level-shifted block row 1` | `[-65, -69, -73, -38, -19, -43, -59, -56]` |
| 476 | `1d6bc174` | `Row` | `Level-shifted block row 2` | `[-66, -69, -60, -15, 16, -24, -62, -55]` |
| 477 | `1e6bc307` | `Row` | `Level-shifted block row 3` | `[-65, -70, -57, -6, 26, -22, -58, -59]` |
| 478 | `1b6bbe4e` | `Row` | `Level-shifted block row 4` | `[-61, -67, -60, -24, -2, -40, -60, -58]` |
| 479 | `1c6bbfe1` | `Row` | `Level-shifted block row 5` | `[-49, -63, -68, -58, -51, -60, -70, -53]` |
| 480 | `196bbb28` | `Row` | `Level-shifted block row 6` | `[-43, -57, -64, -69, -73, -67, -63, -45]` |
| 481 | `1a6bbcbb` | `Row` | `Level-shifted block row 7` | `[-41, -49, -59, -60, -63, -52, -50, -34]` |
| 482 | `671d70a7` | `Row` | `DCT coefficient row 0 (G[0,v], 2 digits)` | `[-415.38, -30.19, -61.20, 27.24, 56.12, -20.10, -2.39, 0.46]` |
| 483 | `47540b17` | `Row` | `DCT coefficient row 1 (G[1,v], 2 digits)` | `[4.47, -21.86, -60.76, 10.25, 13.15, -7.09, -8.54, 4.88]` |
| 484 | `07b1be9b` | `Row` | `DCT coefficient row 2 (G[2,v], 2 digits)` | `[-46.83, 7.37, 77.13, -24.56, -28.91, 9.93, 5.42, -5.65]` |
| 485 | `1e235243` | `Row` | `DCT coefficient row 3 (G[3,v], 2 digits)` | `[-48.53, 12.07, 34.10, -14.76, -10.24, 6.30, 1.83, 1.95]` |
| 486 | `c8e60967` | `Row` | `DCT coefficient row 4 (G[4,v], 2 digits)` | `[12.12, -6.55, -13.20, -3.95, -1.87, 1.75, -2.79, 3.14]` |
| 487 | `fb947c27` | `Row` | `DCT coefficient row 5 (G[5,v], 2 digits)` | `[-7.73, 2.91, 2.38, -5.94, -2.38, 0.94, 4.30, 1.85]` |
| 488 | `f1780ad3` | `Row` | `DCT coefficient row 6 (G[6,v], 2 digits)` | `[-1.03, 0.18, 0.42, -2.42, -0.88, -3.02, 4.12, -0.66]` |
| 489 | `bb23762b` | `Row` | `DCT coefficient row 7 (G[7,v], 2 digits)` | `[-0.17, 0.14, -1.07, -4.19, -1.17, -0.10, 0.50, 1.68]` |


#### P08.C03 JPEG Quantisation Tables, Quality Scaling and Zigzag Order  (leaves 490..519, 30 leaves)

| ord | key | kind | expression | Luminance quantisation table Q50 (ITU-T T.81 Annex K.1; verified against the Wikipedia JPEG article) |
|---:|:---|:---|:---|:---|
| | | | **Standard luminance table** | |
| 490 | `8395321d` | `Row` | `Luminance row 0` | `[16, 11, 10, 16, 24, 40, 51, 61]` |
| 491 | `8295308a` | `Row` | `Luminance row 1` | `[12, 12, 14, 19, 26, 58, 60, 55]` |
| 492 | `81952ef7` | `Row` | `Luminance row 2` | `[14, 13, 16, 24, 40, 57, 69, 56]` |
| 493 | `80952d64` | `Row` | `Luminance row 3` | `[14, 17, 22, 29, 51, 87, 80, 62]` |
| 494 | `7f952bd1` | `Row` | `Luminance row 4` | `[18, 22, 37, 56, 68, 109, 103, 77]` |
| 495 | `7e952a3e` | `Row` | `Luminance row 5` | `[24, 35, 55, 64, 81, 104, 113, 92]` |
| 496 | `7d9528ab` | `Row` | `Luminance row 6` | `[49, 64, 78, 87, 103, 121, 120, 101]` |
| 497 | `7c952718` | `Row` | `Luminance row 7` | `[72, 92, 95, 98, 112, 100, 103, 99]` |
| | | | **Standard chrominance table** | |
| 498 | `7cdc9ee0` | `Row` | `Chrominance row 0` | `[17, 18, 24, 47, 99, 99, 99, 99]` |
| 499 | `7ddca073` | `Row` | `Chrominance row 1` | `[18, 21, 26, 66, 99, 99, 99, 99]` |
| 500 | `7edca206` | `Row` | `Chrominance row 2` | `[24, 26, 56, 99, 99, 99, 99, 99]` |
| 501 | `7fdca399` | `Row` | `Chrominance row 3` | `[47, 66, 99, 99, 99, 99, 99, 99]` |
| 502 | `80dca52c` | `Row` | `Chrominance row 4` | `[99, 99, 99, 99, 99, 99, 99, 99]` |
| 503 | `81dca6bf` | `Row` | `Chrominance row 5` | `[99, 99, 99, 99, 99, 99, 99, 99]` |
| 504 | `82dca852` | `Row` | `Chrominance row 6` | `[99, 99, 99, 99, 99, 99, 99, 99]` |
| 505 | `83dca9e5` | `Row` | `Chrominance row 7` | `[99, 99, 99, 99, 99, 99, 99, 99]` |
| | | | **Rules** | |
| 506 | `be68675e` | `Rule` | `Table facts` | `luminance: entries sum to 3688, minimum 10 at (0,2), maximum 121 at (6,5), DC entry 16, not symmetric (Q[0,1] = 11 but Q[1,0] = 12); chrominance: DC entry 17, symmetric, every entry with row + column >= 5 equals 99 and at row + column = 4 only (1,3), (2,2), (3,1) are below 99 (66, 56, 66)` |
| 507 | `a3075561` | `Rule` | `IJG quality scaling` | `for quality q in 1..100 with scale S = 5000/q (q < 50, integer division) or 200 - 2*q (q >= 50), each table entry becomes max(1, min(255, floor((S*Q50 + 50)/100))); q = 50 leaves Q50 unchanged, q = 100 gives all ones, q = 10 gives S = 500 (entries 5 x Q50 clamped at 255)` |
| 508 | `3dfbdfb0` | `Rule` | `Zigzag scan order` | `the 64 coefficients are read in the row-major positions (0, 1, 8, 16, 9, 2, 3, 10, 17, 24, 32, 25, 18, 11, 4, 5, 12, 19, 26, 33, 40, 48, 41, 34, 27, 20, 13, 6, 7, 14, 21, 28, 35, 42, 49, 56, 57, 50, 43, 36, 29, 22, 15, 23, 30, 37, 44, 51, 58, 59, 52, 45, 38, 31, 39, 46, 53, 60, 61, 54, 47, 55, 62, 63) (generated from the anti-diagonal rule and equal to the JPEG zigzag array; odd anti-diagonals run top-right to bottom-left)` |
| 509 | `1f6c4ec3` | `Rule` | `Zigzag rule` | `anti-diagonal s = i + j runs from (s, 0)-side up to (0, s)-side alternately: for even s the scan goes from bottom-left to top-right (row decreasing) and for odd s from top-right to bottom-left (row increasing), starting at (0,0) then (0,1); the inverse permutation is used by decoders` |
| 510 | `3c52a366` | `Rule` | `Zigzag of the example B matrix` | `the quantised example coefficients B (printed in the JPEG article) read in zigzag order are [-26, -3, 0, -3, -2, -6, 2, -4, 1, -3, 1, 1, 5, 1, 2, -1, 1, -1, 2, 0, 0, 0, 0, 0, -1, -1] with the last nonzero value at zigzag position 25 and zeros afterwards, so the block is coded with an end-of-block symbol` |
| 511 | `53bbb0c9` | `Rule` | `Quantisation and dequantisation` | `B[u,v] = round(G[u,v]/Q[u,v]) (round half away from zero in common encoders) and the decoder multiplies G~[u,v] = B[u,v]*Q[u,v]; the worked example gives B[0,0] = round(-415.38/16) = -26 and dequantised G~[0,0] = -416 (verified, the whole matrix B reproduced from G and Q)` |
| 512 | `55ac6bdb` | `Rule` | `Quantisation error bound` | `the dequantisation error satisfies \|G - G~\| <= Q/2 per coefficient, so the squared 2D error of one block is bounded by sum_(u,v) Q[u,v]**2/4 (for q = 50 luminance: 288028/4 = 72007.0; since the transform is orthonormal the pixel-domain squared error of the block before rounding and clamping equals the coefficient-domain squared error)` |
| 513 | `6ed64fdf` | `Rule` | `Reconstruction of the worked example` | `applying the inverse 2D DCT to G~ = B*Q, adding 128 and rounding reproduces the decoded block of the JPEG article exactly (first row 62, 65, 57, 60, ..., verified for all 64 samples); the decoded-minus-original difference of the first row is -10, -10, 4, ... as printed` |
| | | | **Scaled luminance first rows** | |
| 514 | `dcadbe22` | `Row` | `q = 10` | `S = 500; row 0 = [80, 55, 50, 80, 120, 200, 255, 255]` |
| 515 | `d9ab7ad2` | `Row` | `q = 25` | `S = 200; row 0 = [32, 22, 20, 32, 48, 80, 102, 122]` |
| 516 | `54b77566` | `Row` | `q = 50` | `S = 100; row 0 = [16, 11, 10, 16, 24, 40, 51, 61]` |
| 517 | `65b312fb` | `Row` | `q = 75` | `S = 50; row 0 = [8, 6, 5, 8, 12, 20, 26, 31]` |
| 518 | `ecc15f0a` | `Row` | `q = 90` | `S = 20; row 0 = [3, 2, 2, 3, 5, 8, 10, 12]` |
| 519 | `e9c15a51` | `Row` | `q = 95` | `S = 10; row 0 = [2, 1, 1, 2, 2, 4, 5, 6]` |


#### P08.C04 JPEG Entropy-Coding Facts and Chroma-Subsampling Arithmetic  (leaves 520..532, 13 leaves)

| ord | key | kind | expression | chroma samples per 4 x 2 luma samples, samples per pixel, bits per pixel at 8 bits per sample, JPEG MCU size and blocks per MCU |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 520 | `269bfec5` | `Rule` | `DC prediction` | `the DC coefficient of each block is coded as the difference DIFF = DC_i - DC_(i-1) from the preceding block of the same component in scan order (the predictor is 0 at the start of each scan and after each restart interval); with 8-bit samples the quantised DC lies within about +-1024 so DIFF needs at most 11 magnitude bits (categories SSSS = 0..11)` |
| 521 | `320344df` | `Rule` | `DC difference categories` | `category SSSS = number of bits of \|DIFF\| (SSSS = 0 for DIFF = 0, SSSS = k for 2**(k-1) <= \|DIFF\| <= 2**k - 1); the Huffman code gives SSSS and SSSS additional bits give the value (negative values coded as DIFF + 2**SSSS - 1 in SSSS bits, i.e. the one-complement of \|DIFF\|)` |
| 522 | `846ca549` | `Rule` | `AC run-length symbol` | `each nonzero AC coefficient in zigzag order is coded as the byte (RRRR, SSSS) with RRRR = number of preceding zeros (0..15) and SSSS = magnitude category (1..10 for 8-bit baseline) followed by SSSS value bits; ZRL = 0xF0 stands for 16 zeros and EOB = 0x00 ends the block when all remaining coefficients are zero (a block whose last coefficient, position 63, is nonzero has no EOB)` |
| 523 | `9a19b3e8` | `Rule` | `Run-length symbols of the worked example` | `the AC part of the zigzag-ordered example B produces the symbols (RRRR, SSSS, value): (0,2,-3); (1,2,-3); (0,2,-2); (0,3,-6); (0,2,2); (0,3,-4); (0,1,1); (0,2,-3); (0,1,1); (0,1,1); (0,3,5); (0,1,1); (0,2,2); (0,1,-1); (0,1,1); (0,1,-1); (0,2,2); (5,1,-1); (0,1,-1); EOB (verified by running the run-length rule on the example; 19 symbols plus EOB)` |
| 524 | `eb445719` | `Rule` | `Number of 8 x 8 blocks per image` | `for a W x H image each component with sampling factors yields ceil(W_c/8)*ceil(H_c/8) blocks with W_c = ceil(W*h_c/h_max), H_c = ceil(H*v_c/v_max); MCUs are ceil(W/(8*h_max))*ceil(H/(8*v_max)) (edge MCUs padded by replication)` |
| 525 | `0ab035e7` | `Rule` | `Chroma subsampling data reduction` | `relative to 4:4:4 (3 samples per pixel) the sample count is 2/3 for 4:2:2 and 4:4:0, 1/2 for 4:2:0 and 4:1:1 and 5/12 for 4:1:0; a 8-bit 4:2:0 image needs 12 bits per pixel before the DCT stage, e.g. a 1920 x 1080 frame has 1920*1080 + 2*960*540 = 3110400 samples (3110400 bytes), versus 6220800 bytes for 4:4:4` |
| 526 | `9804654b` | `Rule` | `YCbCr conversion used by JFIF` | `Y = 0.299*R + 0.587*G + 0.114*B, Cb = -0.168736*R - 0.331264*G + 0.5*B + 128, Cr = 0.5*R - 0.418688*G - 0.081312*B + 128 (full-range 8-bit; the weights Kr = 0.299, Kb = 0.114 of ITU-R BT.601; the first row sums to 1 and the Cb and Cr rows sum to 0 up to the offsets, verified)` |
| | | | **Chroma subsampling arithmetic (4 x 2 reference region of 8 luma samples)** | |
| 527 | `269723e3` | `Row` | `4:4:4` | `16 chroma samples (Cb + Cr) per 8 luma samples, 3 samples per pixel, 24 bits per pixel at 8 bits, MCU 8 x 8 pixels, 3 blocks (Y, Cb, Cr)` |
| 528 | `18128c43` | `Row` | `4:2:2` | `8 chroma samples (Cb + Cr) per 8 luma samples, 2 samples per pixel, 16 bits per pixel at 8 bits, MCU 16 x 8 pixels, 4 blocks (Y, Y, Cb, Cr)` |
| 529 | `1a128f69` | `Row` | `4:2:0` | `4 chroma samples (Cb + Cr) per 8 luma samples, 1.5 samples per pixel, 12 bits per pixel at 8 bits, MCU 16 x 16 pixels, 6 blocks (4 Y, Cb, Cr)` |
| 530 | `99a9f727` | `Row` | `4:1:1` | `4 chroma samples (Cb + Cr) per 8 luma samples, 1.5 samples per pixel, 12 bits per pixel at 8 bits, MCU 32 x 8 pixels, 6 blocks (4 Y, Cb, Cr)` |
| 531 | `98a9f594` | `Row` | `4:1:0` | `2 chroma samples (Cb + Cr) per 8 luma samples, 1.25 samples per pixel, 10 bits per pixel at 8 bits, MCU 32 x 16 pixels, 10 blocks (8 Y, Cb, Cr)` |
| 532 | `2a972a2f` | `Row` | `4:4:0` | `8 chroma samples (Cb + Cr) per 8 luma samples, 2 samples per pixel, 16 bits per pixel at 8 bits, MCU 8 x 16 pixels, 4 blocks (Y, Y, Cb, Cr)` |


### Part P09 — INTEGER DCT APPROXIMATIONS IN VIDEO CODING: H.264/AVC, HEVC, AV1 AND VVC  (leaves 533..644)


#### P09.C01 H.264/AVC 4 x 4 Integer Transform  (leaves 533..548, 16 leaves)

| ord | key | kind | expression | forward multiplication factors MF (positions: (0,0)-class (both even), (1,1)-class (both odd), other) and dequantisation factors V (same classes) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 533 | `043641ef` | `Rule` | `H.264 forward core transform` | `W = C_f*X*C_f^T with C_f = [[1,1,1,1],[2,1,-1,-2],[1,-1,-1,1],[1,-2,2,-1]] (4 x 4 residual block X; integer arithmetic only; the scaling that makes it a DCT approximation is merged into quantisation); C_f is not orthonormal but has mutually orthogonal rows` |
| 534 | `a5a84df1` | `Rule` | `H.264 core transform row norms` | `C_f*C_f^T = diag(4, 10, 4, 10) exactly (rows have squared norms 4, 10, 4, 10), so C_f^(-1) = C_f^T*diag(1/4, 1/10, 1/4, 1/10) and the exact inverse needs the factors 1/4, 1/10 (verified)` |
| 535 | `b1199a5d` | `Rule` | `H.264 relation to the 4-point DCT` | `the orthonormal 4-point DCT-II rows are (1/2)(1,1,1,1), (0.653281, 0.270598, -0.270598, -0.653281), (1/2)(1,-1,-1,1), (0.270598, -0.653281, 0.653281, -0.270598); the H.264 rows normalised are (1/2)(1,1,1,1), (2,1,-1,-2)/sqrt(10) = (0.632456, 0.316228, ...), (1/2)(1,-1,-1,1), (1,-2,2,-1)/sqrt(10); the ratio of the two distinct magnitudes is 2 in H.264 and 2.414214 = 1 + sqrt(2) in the DCT (cos(pi/8)/cos(3*pi/8))` |
| 536 | `954cb860` | `Rule` | `H.264 inverse core transform` | `the decoder applies x = C_i^T*W_s*C_i to the rescaled coefficients W_s with C_i = [[1,1,1,1],[1,1/2,-1/2,-1],[1,-1,-1,1],[1/2,-1,1,-1/2]] (the halves are right shifts by one bit): the rows of C_i are the rows of C_f divided by 1, 2, 1, 2, and have squared norms 4, 5/2, 4, 5/2 (verified)` |
| 537 | `b1e2882d` | `Rule` | `H.264 post-scaling factors` | `with a = 1/2 and b = sqrt(2/5) the forward scale matrix has entries a**2 = 1/4 at positions (i,j) with both i and j even, b**2/4 = 1/10 at both odd, and a*b/2 = sqrt(2/5)/4 = 0.158114 elsewhere, the inverse scale entries are a**2 = 1/4, b**2 = 2/5 and a*b = sqrt(1/10) = 0.316228 at the same position classes (verified)` |
| 538 | `76400675` | `Rule` | `H.264 quantiser step sizes` | `Qstep(QP) = 0.625, 0.6875, 0.8125, 0.875, 1.0, 1.125 for QP = 0..5 and Qstep(QP + 6) = 2*Qstep(QP) (doubles every 6 steps; exact values 0.625*2**(QP/6) round to the listed numbers: 0.625, 0.7015, 0.7875, 0.8839, 0.9921, 1.1136 for comparison)` |
| 539 | `adb86191` | `Rule` | `MF and V consistency` | `MF(QP mod 6, class 0) = round(2**15*(1/4)/Qstep) for all six QP residues (13107, 11916, 10082, 9362, 8192, 7282 verified) and MF*V equals 2**17, 2.56*2**15, 3.2*2**15 for the three position classes to better than 0.1 percent (verified for all 18 pairs), expressing that quantisation and dequantisation scalings multiply to the transform norms 4, 2.56 = 1.6**2 and 3.2 = 2*1.6` |
| 540 | `e2ce0f64` | `Rule` | `H.264 forward quantisation formula` | `Z[i,j] = (\|W[i,j]\|*MF[QP mod 6, class] + f) >> (15 + floor(QP/6)) with sign restored, f = 2**(15 + floor(QP/6))/3 for intra blocks and /6 for inter blocks (dead-zone rounding offsets 1/3 and 1/6); dequantisation W~ = Z*V*2**floor(QP/6) with the inverse core transform followed by a final (x + 32) >> 6 (quoted from the standard descriptions)` |
| 541 | `dc341341` | `Rule` | `H.264 DC transforms` | `the 4 x 4 luma DC array of an Intra16x16 macroblock is transformed by the 4 x 4 Hadamard matrix [[1,1,1,1],[1,1,-1,-1],[1,-1,-1,1],[1,-1,1,-1]] and the 2 x 2 chroma DC array of 4:2:0 by [[1,1],[1,-1]]; the Hadamard matrices are orthogonal with squared row norm 4 and 2 (verified), see the Walsh-Hadamard sibling T07` |
| 542 | `50e77b29` | `Rule` | `H.264 transform dynamic range` | `for 8-bit residuals in [-255, 255] the unscaled output \|W[i,j]\| is bounded by the product of the L1 norms of the two C_f rows involved; the row L1 norms are 4, 6, 4, 6, so the DC term is bounded by 16*255 = 4080 and the largest coefficient magnitude by 6*6*255 = 9180 (attained at the (1,1)-class positions for a suitable sign pattern)` |
| | | | **H.264 quantisation tables (4 x 4)** | |
| 543 | `69035d9f` | `Row` | `QP mod 6 = 0` | `MF = (13107, 5243, 8066); V = (10, 16, 13)` |
| 544 | `68035c0c` | `Row` | `QP mod 6 = 1` | `MF = (11916, 4660, 7490); V = (11, 18, 14)` |
| 545 | `6b0360c5` | `Row` | `QP mod 6 = 2` | `MF = (10082, 4194, 6554); V = (13, 20, 16)` |
| 546 | `6a035f32` | `Row` | `QP mod 6 = 3` | `MF = (9362, 3647, 5825); V = (14, 23, 18)` |
| 547 | `65035753` | `Row` | `QP mod 6 = 4` | `MF = (8192, 3355, 5243); V = (16, 25, 20)` |
| 548 | `640355c0` | `Row` | `QP mod 6 = 5` | `MF = (7282, 2893, 4559); V = (18, 29, 23)` |


#### P09.C02 H.264 High Profile 8 x 8 Integer Transform  (leaves 549..560, 12 leaves)

| ord | key | kind | expression | H.264 8 x 8 forward integer matrix C_8 (High profiles; entries as in the standard) |
|---:|:---|:---|:---|:---|
| | | | **Matrix C_8** | |
| 549 | `c6232bd9` | `Row` | `C_8 row 0` | `[8, 8, 8, 8, 8, 8, 8, 8]` |
| 550 | `c5232a46` | `Row` | `C_8 row 1` | `[12, 10, 6, 3, -3, -6, -10, -12]` |
| 551 | `c42328b3` | `Row` | `C_8 row 2` | `[8, 4, -4, -8, -8, -4, 4, 8]` |
| 552 | `c3232720` | `Row` | `C_8 row 3` | `[10, -3, -12, -6, 6, 12, 3, -10]` |
| 553 | `ca233225` | `Row` | `C_8 row 4` | `[8, -8, -8, 8, 8, -8, -8, 8]` |
| 554 | `c9233092` | `Row` | `C_8 row 5` | `[6, -12, 3, 10, -10, -3, 12, -6]` |
| 555 | `c8232eff` | `Row` | `C_8 row 6` | `[4, -8, 8, -4, -4, 8, -8, 4]` |
| 556 | `c7232d6c` | `Row` | `C_8 row 7` | `[3, -6, 10, -12, 12, -10, 6, -3]` |
| | | | **Rules** | |
| 557 | `210961f6` | `Rule` | `C_8 orthogonality and norms` | `the rows of C_8 are mutually orthogonal, C_8*C_8^T = diag(512, 578, 320, 578, 512, 578, 320, 578) exactly (verified), so the transform becomes orthonormal after row scaling by 1/sqrt(norm)` |
| 558 | `b0dd9a47` | `Rule` | `H.264 integer transforms versus the exact DCT` | `after row normalisation the 4 x 4 core matrix differs from the orthonormal DCT-II by at most 0.0456 per entry and the 8 x 8 matrix C_8 by at most 0.0323 (measured); the difference is absorbed by the post-scaling and the transforms are exactly orthogonal (not merely approximately), unlike HEVC T_8, T_16, T_32` |
| 559 | `105cc36c` | `Rule` | `C_8 even rows` | `rows 0, 2, 4, 6 of C_8 restricted to the first four columns are (8,8,8,8), (8,4,-4,-8), (8,-8,-8,8), (4,-8,8,-4), i.e. diag(8, 4, 8, 4) times the 4-point H.264 matrix C_f (verified)` |
| 560 | `6d0801b3` | `Rule` | `H.264 8 x 8 even/odd symmetry` | `each even row of C_8 is symmetric (c[n] = c[7-n]) and each odd row antisymmetric (c[n] = -c[7-n]), so the 1D transform is computed with the first-stage butterflies x_n +- x_(7-n) and an even 4-point plus odd 4 x 4 part (verified for all 8 rows)` |


#### P09.C03 HEVC Core Transform Matrices (4, 8, 16, 32 Points)  (leaves 561..635, 75 leaves)

| ord | key | kind | expression | HEVC T_4 and T_8 matrices (entries as in the standard) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 561 | `c66692ae` | `Rule` | `HEVC core transform principle` | `the HEVC transforms are integer matrices T_N with entries approximating 64*sqrt(2)*cos((2n+1)*k*pi/(2N)) for k >= 1 and equal to 64 for the DC row (the scale 64*sqrt(2) rounds to 90.5 and 64*sqrt(N) is the row norm of an exactly orthogonal version); the 32-point matrix contains the 4- to 16-point matrices as its even-index sub-rows, so one set of constants serves all sizes (Budagavi-Fuldseth-Bjontegaard-Sze-Sadafale 2013)` |
| 562 | `c9111677` | `Rule` | `HEVC coefficient sets` | `every entry of the 32 x 32 matrix is +-d_j with \|cos(j*pi/64)\|-class constants: d(pi/4) = 64; pi/8 multiples (83, 36); pi/16 multiples (89, 75, 50, 18); pi/32 multiples (90, 87, 80, 70, 57, 43, 25, 9); pi/64 multiples (90, 90, 88, 85, 82, 78, 73, 67, 61, 54, 46, 38, 31, 22, 13, 4) giving the odd rows of the 32-point matrix; the tables were entered from the standard descriptions and checked by the generation pattern below` |
| 563 | `7c61acdd` | `Rule` | `HEVC generation rule` | `with the angle index j = ((2*n + 1)*k*(32/N)) mod 128 (units of pi/64) reduced by symmetry to 0 < j < 32 with sign, T_N[k,n] = sign*d(j) for k >= 1 and T_N[0,n] = 64; this reproduces the printed 4 x 4, 8 x 8, 16 x 16 and 32 x 32 matrices (first rows and the rows listed below verified) and shows that the 4-point rows are (64,64,64,64), (83,36,-36,-83), (64,-64,-64,64), (36,-83,83,-36)` |
| 564 | `01720bef` | `Rule` | `HEVC nested structure` | `the even-indexed rows k = 0, 2, 4, ... of T_N restricted to the first N/2 columns equal the rows of T_(N/2) (T_8[2k][0..3] = T_4[k]; verified for N = 8, 16, 32), the property exploited by the partial-butterfly implementation` |
| 565 | `65bc2e27` | `Rule` | `HEVC symmetry` | `row k of T_N is symmetric (T[k][N-1-n] = T[k][n]) for even k and antisymmetric for odd k (verified N = 4, 8, 16, 32), as for the exact DCT-II; this gives the even/odd decomposition used by the HM partial butterflies` |
| 566 | `d89ef06a` | `Rule` | `HEVC orthogonality summary` | `T_4 has orthogonal rows with squared norms (16384, 16370, 16384, 16370); for N = 8, 16, 32 the maximum off-diagonal Gram entry is 50, 188, 376 against diagonals near 32768, 65536, 131072 (relative defects 0.0015, 0.0029, 0.0029), so the larger matrices are only approximately orthogonal and the standard fixes the decoder behaviour, not the inverse relation (numerically verified from the generated matrices)` |
| 567 | `ecb62a12` | `Rule` | `HEVC distance to the scaled exact DCT` | `the entries differ from 64*sqrt(2)*cos((2n+1)*k*pi/(2N)) (k >= 1) and from 64 (k = 0) by at most 1.363 for each of N = 4, 8, 16, 32 (maximum over all entries, measured; attained by the entry 36 against 64*sqrt(2)*cos(3*pi/8) = 34.637), so every larger matrix inherits the rounding error of the smallest constants` |
| 568 | `e4f9c248` | `Rule` | `HEVC transform scaling and shifts` | `the 2D forward transform applies a first stage shift of log2(N) + B - 9 (B = bit depth) and a second stage shift of log2(N) + 6; the inverse applies shifts 7 and 20 - B, so that the overall gain of forward then inverse is 1 for the nominal scaling 64*sqrt(N) of each stage (quoted from the standard text, not machine-verified)` |
| 569 | `c147bbdb` | `Rule` | `HEVC 4 x 4 DST-VII` | `intra luma 4 x 4 blocks use the integer matrix [[29,55,74,84],[74,74,0,-74],[84,-29,-74,55],[55,-84,74,-29]] approximating 128*(2/3)*sin(pi*(n+1)*(2*k+1)/9), the DST-VII basis (Han-Saxena-Rose 2010); it is nearly orthogonal (squared row norms 16398, 16428, 16398, 16398 and largest off-diagonal 15, verified) and models the growth of the residual with the distance from the intra reference samples` |
| 570 | `603dddf9` | `Rule` | `DST-VII basis as an eigenvector family` | `the DST-VII kernel sin(pi*(n+1)*(2k+1)/(2N+1)) is the DST type with odd left symmetry at n = -1 and even half-sample right symmetry at N - 1/2 (the DST-VII row of the symmetry table), the eigenvectors of the second-difference matrix with rows (-2,1,...) and last row (...,1,-1): the diffusion operator with a Dirichlet boundary at the reference side and a Neumann boundary at the far side (verified in the eigenstructure part); the 4 x 4 integer matrix above deviates from the real kernel scaled by 128*(2/3) by at most 0.186` |
| 571 | `6d1e953e` | `Rule` | `HEVC partial butterfly operation counts` | `the even/odd (partial butterfly) recursion needs M(4) = 6 multiplications (two by 64 are shifts) and 8 additions; M(N) = M(N/2) + (N/2)**2 and A(N) = A(N/2) + N + (N/2)*(N/2 - 1): M(8) = 22, M(16) = 86, M(32) = 342 and A(8) = 28, A(16) = 100, A(32) = 372 (derived from the structure and verified by an instrumented implementation)` |
| | | | **T_4 rows** | |
| 572 | `6c1eb07c` | `Row` | `T_4 row 0` | `[64, 64, 64, 64]` |
| 573 | `6d1eb20f` | `Row` | `T_4 row 1` | `[83, 36, -36, -83]` |
| 574 | `6e1eb3a2` | `Row` | `T_4 row 2` | `[64, -64, -64, 64]` |
| 575 | `6f1eb535` | `Row` | `T_4 row 3` | `[36, -83, 83, -36]` |
| | | | **T_8 rows** | |
| 576 | `821fd8b0` | `Row` | `T_8 row 0` | `[64, 64, 64, 64, 64, 64, 64, 64]` |
| 577 | `831fda43` | `Row` | `T_8 row 1` | `[89, 75, 50, 18, -18, -50, -75, -89]` |
| 578 | `841fdbd6` | `Row` | `T_8 row 2` | `[83, 36, -36, -83, -83, -36, 36, 83]` |
| 579 | `851fdd69` | `Row` | `T_8 row 3` | `[75, -18, -89, -50, 50, 89, 18, -75]` |
| 580 | `861fdefc` | `Row` | `T_8 row 4` | `[64, -64, -64, 64, 64, -64, -64, 64]` |
| 581 | `871fe08f` | `Row` | `T_8 row 5` | `[50, -89, 18, 75, -75, -18, 89, -50]` |
| 582 | `881fe222` | `Row` | `T_8 row 6` | `[36, -83, 83, -36, -36, 83, -83, 36]` |
| 583 | `891fe3b5` | `Row` | `T_8 row 7` | `[18, -50, 75, -89, 89, -75, 50, -18]` |
| | | | **T_16 rows** | |
| 584 | `56706dd3` | `Row` | `T_16 row 0` | `[64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64]` |
| 585 | `55706c40` | `Row` | `T_16 row 1` | `[90, 87, 80, 70, 57, 43, 25, 9, -9, -25, -43, -57, -70, -80, -87, -90]` |
| 586 | `587070f9` | `Row` | `T_16 row 2` | `[89, 75, 50, 18, -18, -50, -75, -89, -89, -75, -50, -18, 18, 50, 75, 89]` |
| 587 | `57706f66` | `Row` | `T_16 row 3` | `[87, 57, 9, -43, -80, -90, -70, -25, 25, 70, 90, 80, 43, -9, -57, -87]` |
| 588 | `5a70741f` | `Row` | `T_16 row 4` | `[83, 36, -36, -83, -83, -36, 36, 83, 83, 36, -36, -83, -83, -36, 36, 83]` |
| 589 | `5970728c` | `Row` | `T_16 row 5` | `[80, 9, -70, -87, -25, 57, 90, 43, -43, -90, -57, 25, 87, 70, -9, -80]` |
| 590 | `5c707745` | `Row` | `T_16 row 6` | `[75, -18, -89, -50, 50, 89, 18, -75, -75, 18, 89, 50, -50, -89, -18, 75]` |
| 591 | `5b7075b2` | `Row` | `T_16 row 7` | `[70, -43, -87, 9, 90, 25, -80, -57, 57, 80, -25, -90, -9, 87, 43, -70]` |
| 592 | `5e707a6b` | `Row` | `T_16 row 8` | `[64, -64, -64, 64, 64, -64, -64, 64, 64, -64, -64, 64, 64, -64, -64, 64]` |
| 593 | `5d7078d8` | `Row` | `T_16 row 9` | `[57, -80, -25, 90, -9, -87, 43, 70, -70, -43, 87, 9, -90, 25, 80, -57]` |
| 594 | `effab450` | `Row` | `T_16 row 10` | `[50, -89, 18, 75, -75, -18, 89, -50, -50, 89, -18, -75, 75, 18, -89, 50]` |
| 595 | `f0fab5e3` | `Row` | `T_16 row 11` | `[43, -90, 57, 25, -87, 70, 9, -80, 80, -9, -70, 87, -25, -57, 90, -43]` |
| 596 | `f1fab776` | `Row` | `T_16 row 12` | `[36, -83, 83, -36, -36, 83, -83, 36, 36, -83, 83, -36, -36, 83, -83, 36]` |
| 597 | `f2fab909` | `Row` | `T_16 row 13` | `[25, -70, 90, -80, 43, 9, -57, 87, -87, 57, -9, -43, 80, -90, 70, -25]` |
| 598 | `f3faba9c` | `Row` | `T_16 row 14` | `[18, -50, 75, -89, 89, -75, 50, -18, -18, 50, -75, 89, -89, 75, -50, 18]` |
| 599 | `f4fabc2f` | `Row` | `T_16 row 15` | `[9, -25, 43, -57, 70, -80, 87, -90, 90, -87, 80, -70, 57, -43, 25, -9]` |
| | | | **T_32 rows (left half)** | |
| 600 | `37d30661` | `Row` | `T_32 row 0` | `[64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64, 64]` |
| 601 | `36d304ce` | `Row` | `T_32 row 1` | `[90, 90, 88, 85, 82, 78, 73, 67, 61, 54, 46, 38, 31, 22, 13, 4]` |
| 602 | `35d3033b` | `Row` | `T_32 row 2` | `[90, 87, 80, 70, 57, 43, 25, 9, -9, -25, -43, -57, -70, -80, -87, -90]` |
| 603 | `34d301a8` | `Row` | `T_32 row 3` | `[90, 82, 67, 46, 22, -4, -31, -54, -73, -85, -90, -88, -78, -61, -38, -13]` |
| 604 | `3bd30cad` | `Row` | `T_32 row 4` | `[89, 75, 50, 18, -18, -50, -75, -89, -89, -75, -50, -18, 18, 50, 75, 89]` |
| 605 | `3ad30b1a` | `Row` | `T_32 row 5` | `[88, 67, 31, -13, -54, -82, -90, -78, -46, -4, 38, 73, 90, 85, 61, 22]` |
| 606 | `39d30987` | `Row` | `T_32 row 6` | `[87, 57, 9, -43, -80, -90, -70, -25, 25, 70, 90, 80, 43, -9, -57, -87]` |
| 607 | `38d307f4` | `Row` | `T_32 row 7` | `[85, 46, -13, -67, -90, -73, -22, 38, 82, 88, 54, -4, -61, -90, -78, -31]` |
| 608 | `2fd2f9c9` | `Row` | `T_32 row 8` | `[83, 36, -36, -83, -83, -36, 36, 83, 83, 36, -36, -83, -83, -36, 36, 83]` |
| 609 | `2ed2f836` | `Row` | `T_32 row 9` | `[82, 22, -54, -90, -61, 13, 78, 85, 31, -46, -90, -67, 4, 73, 88, 38]` |
| 610 | `4c30dbda` | `Row` | `T_32 row 10` | `[80, 9, -70, -87, -25, 57, 90, 43, -43, -90, -57, 25, 87, 70, -9, -80]` |
| 611 | `4d30dd6d` | `Row` | `T_32 row 11` | `[78, -4, -82, -73, 13, 85, 67, -22, -88, -61, 31, 90, 54, -38, -90, -46]` |
| 612 | `4a30d8b4` | `Row` | `T_32 row 12` | `[75, -18, -89, -50, 50, 89, 18, -75, -75, 18, 89, 50, -50, -89, -18, 75]` |
| 613 | `4b30da47` | `Row` | `T_32 row 13` | `[73, -31, -90, -22, 78, 67, -38, -90, -13, 82, 61, -46, -88, -4, 85, 54]` |
| 614 | `4830d58e` | `Row` | `T_32 row 14` | `[70, -43, -87, 9, 90, 25, -80, -57, 57, 80, -25, -90, -9, 87, 43, -70]` |
| 615 | `4930d721` | `Row` | `T_32 row 15` | `[67, -54, -78, 38, 85, -22, -90, 4, 90, 13, -88, -31, 82, 46, -73, -61]` |
| 616 | `4630d268` | `Row` | `T_32 row 16` | `[64, -64, -64, 64, 64, -64, -64, 64, 64, -64, -64, 64, 64, -64, -64, 64]` |
| 617 | `4730d3fb` | `Row` | `T_32 row 17` | `[61, -73, -46, 82, 31, -88, -13, 90, -4, -90, 22, 85, -38, -78, 54, 67]` |
| 618 | `4430cf42` | `Row` | `T_32 row 18` | `[57, -80, -25, 90, -9, -87, 43, 70, -70, -43, 87, 9, -90, 25, 80, -57]` |
| 619 | `4530d0d5` | `Row` | `T_32 row 19` | `[54, -85, -4, 88, -46, -61, 82, 13, -90, 38, 67, -78, -22, 90, -31, -73]` |
| 620 | `c62dca51` | `Row` | `T_32 row 20` | `[50, -89, 18, 75, -75, -18, 89, -50, -50, 89, -18, -75, 75, 18, -89, 50]` |
| 621 | `c52dc8be` | `Row` | `T_32 row 21` | `[46, -90, 38, 54, -90, 31, 61, -88, 22, 67, -85, 13, 73, -82, 4, 78]` |
| 622 | `c42dc72b` | `Row` | `T_32 row 22` | `[43, -90, 57, 25, -87, 70, 9, -80, 80, -9, -70, 87, -25, -57, 90, -43]` |
| 623 | `c32dc598` | `Row` | `T_32 row 23` | `[38, -88, 73, -4, -67, 90, -46, -31, 85, -78, 13, 61, -90, 54, 22, -82]` |
| 624 | `ca2dd09d` | `Row` | `T_32 row 24` | `[36, -83, 83, -36, -36, 83, -83, 36, 36, -83, 83, -36, -36, 83, -83, 36]` |
| 625 | `c92dcf0a` | `Row` | `T_32 row 25` | `[31, -78, 90, -61, 4, 54, -88, 82, -38, -22, 73, -90, 67, -13, -46, 85]` |
| 626 | `c82dcd77` | `Row` | `T_32 row 26` | `[25, -70, 90, -80, 43, 9, -57, 87, -87, 57, -9, -43, 80, -90, 70, -25]` |
| 627 | `c72dcbe4` | `Row` | `T_32 row 27` | `[22, -61, 85, -90, 73, -38, -4, 46, -78, 90, -82, 54, -13, -31, 67, -88]` |
| 628 | `be2dbdb9` | `Row` | `T_32 row 28` | `[18, -50, 75, -89, 89, -75, 50, -18, -18, 50, -75, 89, -89, 75, -50, 18]` |
| 629 | `bd2dbc26` | `Row` | `T_32 row 29` | `[13, -38, 61, -78, 88, -90, 85, -73, 54, -31, 4, 22, -46, 67, -82, 90]` |
| 630 | `c02b8248` | `Row` | `T_32 row 30` | `[9, -25, 43, -57, 70, -80, 87, -90, 90, -87, 80, -70, 57, -43, 25, -9]` |
| 631 | `c12b83db` | `Row` | `T_32 row 31` | `[4, -13, 22, -31, 38, -46, 54, -61, 67, -73, 78, -82, 85, -88, 90, -90]` |
| | | | **Measured orthogonality defects** | |
| 632 | `38af8710` | `Row` | `N = 4` | `max \|off-diagonal\| = 0, row squared norms in [16370, 16384] versus the ideal 4096*N = 16384 (relative range 0.9991 to 1.0000), number of nonzero off-diagonal pairs 0 of 6` |
| 633 | `44af99f4` | `Row` | `N = 8` | `max \|off-diagonal\| = 50, row squared norms in [32740, 32768] versus the ideal 4096*N = 32768 (relative range 0.9991 to 1.0000), number of nonzero off-diagonal pairs 4 of 28` |
| 634 | `f45ddf9b` | `Row` | `N = 16` | `max \|off-diagonal\| = 188, row squared norms in [65480, 65546] versus the ideal 4096*N = 65536 (relative range 0.9991 to 1.0002), number of nonzero off-diagonal pairs 28 of 120` |
| 635 | `68631365` | `Row` | `N = 32` | `max \|off-diagonal\| = 376, row squared norms in [130960, 131244] versus the ideal 4096*N = 131072 (relative range 0.9991 to 1.0013), number of nonzero off-diagonal pairs 140 of 496` |


#### P09.C04 AV1, VP9 and VVC Transform Sets (Definition Level)  (leaves 636..644, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 636 | `947c43b8` | `Rule` | `AV1 transform types` | `each 2D transform of AV1 is a pair (vertical, horizontal) of 1D kernels chosen from DCT, ADST, FLIPADST (ADST with the input reversed) and IDTX (identity), giving the 16 combinations of the encoder (DCT_DCT, ADST_DCT, DCT_ADST, ADST_ADST, FLIPADST_*, *_FLIPADST, IDTX, V_DCT, H_DCT and so on) subject to size-dependent restrictions; sizes are 4 to 64 for the DCT, 4, 8, 16 for ADST and 4 to 32 for IDTX, with rectangular 1:2 and 1:4 blocks` |
| 637 | `6f3f0a3c` | `Rule` | `AV1/VP9 ADST of length 4` | `the 4-point ADST is the DST-VII kernel sin(pi*(n+1)*(2*k+1)/9) scaled by 2*sqrt(2)/3 (the same family as the HEVC DST-VII), implemented with the constants sinpi_k_9 = round(2**14*(2*sqrt(2)/3)*sin(k*pi/9)) = 5283, 9929, 13377, 15212 for k = 1..4 (the numeric rounding is verified; the use of these exact 14-bit constants by libaom is quoted from the reference code)` |
| 638 | `138697ab` | `Rule` | `AV1/VP9 ADST of lengths 8 and 16` | `the larger ADSTs use the DST-IV-type kernel sin(pi*(2*n+1)*(2*k+1)/(4*N)) (odd left and even half-sample right symmetry, the DST-IV row of the symmetry table) in rotation-butterfly (lifting) form with the cosines cos(i*pi/128) at odd multiples of pi/32 for N = 8; the odd/even structure makes the basis start near 0 at the prediction edge and grow to the far edge, matching intra residuals` |
| 639 | `006d468e` | `Rule` | `AV1 identity transform gain` | `the identity kernel of length N is scaled by sqrt(N/2): sqrt(2) (N = 4), 2 (N = 8), 2*sqrt(2) (N = 16), 4 (N = 32), so that its coefficient energy matches the orthonormal-scaled DCT of the same length in the fixed-point pipeline (identity is used for screen content, sharp edges and impulse residuals)` |
| 640 | `7525ca5f` | `Rule` | `Lossless 4 x 4 WHT in AV1 and VP9` | `lossless mode replaces the DCT by the reversible 4 x 4 Walsh-Hadamard transform (lifting implementation, exactly invertible in integers); the WHT is the T07 sibling transform` |
| 641 | `7737d265` | `Rule` | `VVC multiple transform selection (MTS)` | `beside the DCT-II (sizes 4 to 64, with coefficients above frequency 32 forced to zero for 64-point), VVC offers DST-VII and DCT-VIII for 4 to 32 points with independent choices for the horizontal and vertical directions, signalled by an MTS index (explicit) or derived from block shape for intra (implicit), plus transform skip and the low-frequency non-separable secondary transform (LFNST) applied to the low-frequency corner of the primary coefficients` |
| 642 | `e430e9fd` | `Rule` | `DCT-VIII kernel of VVC` | `T[k,n] = cos(pi*(2*n + 1)*(2*k + 1)/(4*N + 2)) is the DCT-VIII of the symmetry table (even half-sample left, odd whole-sample right at n = N), the cosine twin of DST-VII (DST-VII is a flipped, sign-alternated DCT-VIII: DST-VII_k(x) = (-1)**k*DCT-VIII_k(x reversed), verified in the reduction identities)` |
| 643 | `270e2657` | `Rule` | `Why DST-VII and DCT-VIII` | `DST-VII is the KLT-like basis (in the sense of exact eigenvectors of the tridiagonal with one Dirichlet and one Neumann/free end) for residual variance growing away from the intra reference edge, and DCT-VIII is its mirror-image counterpart for variance growing toward that edge; both are used in the same direction-dependent way (qualitative statement following Saxena-Fernandes and Han-Saxena-Rose)` |
| 644 | `607564a3` | `Rule` | `Transform sizes in recent standards` | `H.264: 4 x 4 and 8 x 8 integer transforms; HEVC: 4 x 4 to 32 x 32 DCT-II plus 4 x 4 DST-VII; VP9: 4 x 4 to 32 x 32; AV1: up to 64 x 64 with rectangular shapes; VVC: up to 64 x 64 with MTS and LFNST (as quoted from the standards overviews)` |


### Part P10 — ENERGY COMPACTION, CODING GAIN, THE KLT AND TOEPLITZ THEORY  (leaves 645..678)


#### P10.C01 AR(1) Model, Coding Gain and the DCT as Near-KLT  (leaves 645..662, 18 leaves)

| ord | key | kind | expression | coding gain in dB for the AR(1) model, orthonormal DCT-II versus KLT, Hadamard (WHT) and DFT (all computed exactly from the covariance matrix) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 645 | `e6a4682b` | `Rule` | `AR(1) (first-order Markov) model` | `x_n = rho*x_(n-1) + w_n with unit variance has autocovariance R[i,j] = rho**\|i-j\| (\|rho\| < 1), spectral density S(omega) = (1 - rho**2)/(1 - 2*rho*cos(omega) + rho**2), and inverse covariance (1/(1 - rho**2))*tridiag(-rho, 1 + rho**2, -rho) with corner entries 1 instead of 1 + rho**2 (verified N = 7, rho = 0.7)` |
| 646 | `335bc93e` | `Rule` | `Transform coding gain` | `for an orthonormal transform T with coefficient variances sigma_k**2 = (T*R*T^T)[k,k] the coding gain at high rate is G_TC = (1/N)*sum sigma_k**2 / (prod sigma_k**2)**(1/N) = arithmetic mean over geometric mean, in dB 10*log10(G_TC); the KLT maximises G_TC among orthonormal transforms (Huang-Schultheiss; equality only for decorrelating T)` |
| 647 | `d32cc7b0` | `Rule` | `Limit of the coding gain for AR(1): for N` | `infinity every asymptotically optimal orthonormal transform attains G_TC -> 1/(1 - rho**2) (the spectral flatness measure inverse; rho = 0.9: 5.263 = 7.2125 dB, rho = 0.95: 10.256 = 10.110 dB, rho = 0.99: 50.25 = 17.0115 dB)` |
| 648 | `84b07942` | `Rule` | `DCT versus KLT for N = 8, rho = 0.95: DCT-II coding gain 8.8259 dB versus KLT 8.8462 dB (loss 0.020 dB), N = 16: 9.4555 versus 9.4781 dB; the loss shrinks as rho` | `1 (rho = 0.99, N = 8: 14.8804 versus 14.8850 dB); the Ahmed-Natarajan-Rao 1974 observation that the DCT is near-optimal for rho near 0.9 to 1` |
| 649 | `14aacce0` | `Rule` | `Ray-Driver eigenvalues of the AR(1) covariance` | `the eigenvalues of R_N (rho**\|i-j\|) are lambda_k = (1 - rho**2)/(1 - 2*rho*cos(omega_k) + rho**2) where omega_k are the N roots in (0, pi) of sin(N*omega)*((1 + rho**2)*cos(omega) - 2*rho) + (1 - rho**2)*sin(omega)*cos(N*omega) = 0 (Ray-Driver 1970, verified N = 8, rho = 0.9 to 1e-15)` |
| 650 | `fd4a156c` | `Rule` | `Trace identity` | `the variances of any orthonormal transform sum to N (unit-variance data): sum_k sigma_k**2 = trace(R) = N (verified for the eigenvalue and DCT lists above)` |
| | | | **Coding gains of the DCT, KLT, WHT and DFT** | |
| 651 | `3598f2e7` | `Row` | `rho = 0.9, N = 4` | `DCT-II 5.3870 dB, KLT 5.4093 dB, WHT 5.0342 dB, DFT 4.7885 dB, limit 7.2125 dB` |
| 652 | `2998e003` | `Row` | `rho = 0.9, N = 8` | `DCT-II 6.2761 dB, KLT 6.3109 dB, WHT 5.5018 dB, DFT 5.2684 dB, limit 7.2125 dB` |
| 653 | `beba529a` | `Row` | `rho = 0.9, N = 16` | `DCT-II 6.7264 dB, KLT 6.7617 dB, WHT 5.6380 dB, DFT 5.7103 dB, limit 7.2125 dB` |
| 654 | `71eaffd4` | `Row` | `rho = 0.95, N = 4` | `DCT-II 7.5701 dB, KLT 7.5825 dB, WHT 7.1744 dB, DFT 6.8968 dB, limit 10.1100 dB` |
| 655 | `65eaecf0` | `Row` | `rho = 0.95, N = 8` | `DCT-II 8.8259 dB, KLT 8.8462 dB, WHT 7.9461 dB, DFT 7.5873 dB, limit 10.1100 dB` |
| 656 | `c8e967d7` | `Row` | `rho = 0.95, N = 16` | `DCT-II 9.4555 dB, KLT 9.4781 dB, WHT 8.1941 dB, DFT 7.9991 dB, limit 10.1100 dB` |
| 657 | `a1d4cbd0` | `Row` | `rho = 0.99, N = 4` | `DCT-II 12.7559 dB, KLT 12.7586 dB, WHT 12.3247 dB, DFT 12.0196 dB, limit 17.0115 dB` |
| 658 | `add4deb4` | `Row` | `rho = 0.99, N = 8` | `DCT-II 14.8804 dB, KLT 14.8850 dB, WHT 13.9131 dB, DFT 13.4315 dB, limit 17.0115 dB` |
| 659 | `3a0919db` | `Row` | `rho = 0.99, N = 16` | `DCT-II 15.9426 dB, KLT 15.9483 dB, WHT 14.5338 dB, DFT 14.0114 dB, limit 17.0115 dB` |
| | | | **Eigenvalues and DCT variances, N = 8, rho = 0.9** | |
| 660 | `bf9969ad` | `Row` | `KLT eigenvalues (descending)` | `6.2030, 1.0072, 0.3297, 0.1647, 0.1036, 0.0756, 0.0615, 0.0547` |
| 661 | `b3693ad3` | `Row` | `DCT-II variances (k = 0..7)` | `6.1855, 1.0059, 0.3461, 0.1659, 0.1046, 0.0757, 0.0616, 0.0547` |
| 662 | `77d21cad` | `Row` | `Ray-Driver frequencies omega_k (rad, ascending)` | `0.1515, 0.4493, 0.8157, 1.1973, 1.5838, 1.9722, 2.3616, 2.7515` |


#### P10.C02 Exact Diagonalisation - The DCT-II as the KLT of a Boundary-Modified Markov Matrix  (leaves 663..665, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 663 | `72398a71` | `Rule` | `DCT-II diagonalises a tridiagonal Toeplitz matrix with Neumann corners` | `Q_alpha = tridiag(-alpha, 1 + alpha**2, -alpha) with the two corner entries replaced by 1 + alpha**2 - alpha has the orthonormal DCT-II rows as eigenvectors with eigenvalues 1 + alpha**2 - 2*alpha*cos(pi*k/N), k = 0..N-1 (verified N = 7, alpha = 0.7; it is the DCT-II row of the tridiagonal table scaled and shifted)` |
| 664 | `4293e3c0` | `Rule` | `Rank-two relation to the Markov inverse: (1 - rho**2)*R_N^(-1) = Q_rho + rho*(1 - rho)*(e_0*e_0^T + e_(N-1)*e_(N-1)^T) for R_N = rho**\|i-j\|, hence the DCT-II exactly diagonalises a rank-two perturbation of R_N^(-1) of size O(1 - rho), which explains why the DCT is the near-KLT of AR(1) for rho` | `1 (Ray-Driver 1970; Strang 1999; verified N = 7, rho = 0.7)` |
| 665 | `e6cb2073` | `Rule` | `Other transforms diagonalising second-difference matrices` | `the DCT-I to VIII (and DST-I to VIII) are the exact KLTs of the covariance matrices whose inverses are the corresponding boundary-modified tridiagonal matrices (Jain 1976 for the sine transform: the DST-I diagonalises the tridiagonal inverse of a first-order Markov covariance with modified boundary entries; Strang 1999 for the full set); Jain's result makes the DST-I optimal for residuals of a Markov process conditioned on zero boundary values` |


#### P10.C03 Toeplitz and Circulant Theory Behind Asymptotic Equivalence  (leaves 666..678, 13 leaves)

| ord | key | kind | expression | off-diagonal energy sum_(i != j) (T*R*T^T)[i,j]**2 of the DCT-II covariance for AR(1), rho = 0.9 (zero iff the DCT is the exact KLT) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 666 | `1016659b` | `Rule` | `Szego theorem for Toeplitz sections: if R_N is the N x N Toeplitz covariance with symbol (spectral density) S in L1 real and bounded, its eigenvalues are distributed like S: (1/N)*sum_k F(lambda_k(R_N))` | `(1/(2*pi))*integral(-pi..pi) F(S(omega)) d(omega) for every continuous F (Szego 1915-1920; Grenander-Szego 1958)` |
| 667 | `2d0aa2f8` | `Rule` | `Circulant approximation: for a Toeplitz section R_N with absolutely summable symbol the circulant C_N with the same first-row-based construction (Chan, Strang) satisfies \|\|R_N - C_N\|\|_F**2/N` | `0, i.e. the two are asymptotically equivalent in the Gray sense, and likewise for the DCT-diagonalised and DST-diagonalised approximations (Gray 2006 review, Theorem on asymptotically equivalent sequences; quoted)` |
| 668 | `639ea497` | `Rule` | `Asymptotic optimality of DCT/DFT/DST: under asymptotic equivalence the coding gains of the DCT, DST, DFT and KLT of a stationary process converge to the same limit (arithmetic over geometric mean of the spectral density) as N` | `infinity, but for finite N the DCT is closer to the KLT than the DFT for the Markov-1 source because its even extension avoids the boundary jump (numerical rows above: DFT 7.59 dB versus DCT 8.83 dB at N = 8, rho = 0.95)` |
| 669 | `47c0de51` | `Rule` | `Best approximation in the cosine algebra` | `for a symmetric A the matrix c_DCT(A) = T^T*diag(T*A*T^T)*T (T the orthonormal DCT-II) is the nearest matrix to A in the Frobenius norm among all matrices T^T*diag(lambda)*T of the DCT-II algebra (the Chan-type optimal preconditioner for the cosine algebra; minimality verified against 20 random algebra members, N = 6, A = AR(1) covariance)` |
| 670 | `901acd9c` | `Rule` | `Cosine and sine algebra preconditioners` | `for a symmetric Toeplitz Hermitian positive definite A the matrices c_DCT(A) (DCT-II), c_DST(A) (DST-I) and the circulant of Strang or Chan are positive definite and the preconditioned conjugate gradient iteration has superlinear convergence for Wiener-class symbols; the DCT algebra preconditioner is natural for Neumann-reflexive boundary problems (Ng-Chan-Tang 1999, deblurring with symmetric PSF)` |
| 671 | `318ee8ec` | `Rule` | `Spectrum of the AR(1) covariance` | `R_N has smallest eigenvalue >= (1 - rho)/(1 + rho) and largest <= (1 + rho)/(1 - rho) for all N (the extreme values of the symbol S), so cond(R_N) <= ((1 + rho)/(1 - rho))**2 (for rho = 0.9: <= 361) independent of N (verified N = 8 eigenvalues in the table above)` |
| 672 | `0b54a348` | `Rule` | `Energy compaction measure` | `the fraction of energy in the first m coefficients E_m = sum_(k<m) sigma_k**2/sum sigma_k**2 (coefficients ordered by decreasing variance) is maximised for every m by the KLT; for the 8-point DCT and rho = 0.9 the first coefficient holds 0.7732 of the energy and the first two hold 0.8989 (verified from the variance list)` |
| 673 | `a0919eb9` | `Rule` | `Energy compaction of the JPEG example block` | `in the worked 8 x 8 example the DC coefficient G[0,0] = -415.38 carries 0.8604 of the total block energy and the 6 coefficients of largest magnitude carry 0.9546 (computed from the printed matrix G)` |
| | | | **Off-diagonal energy of the DCT-II-transformed covariance** | |
| 674 | `38af8710` | `Row` | `N = 4` | `off-diagonal energy 0.0146 (0.00366 per coefficient)` |
| 675 | `44af99f4` | `Row` | `N = 8` | `off-diagonal energy 0.2075 (0.02594 per coefficient)` |
| 676 | `f45ddf9b` | `Row` | `N = 16` | `off-diagonal energy 1.6994 (0.10621 per coefficient)` |
| 677 | `68631365` | `Row` | `N = 32` | `off-diagonal energy 7.8631 (0.24572 per coefficient)` |
| 678 | `64564126` | `Row` | `N = 64` | `off-diagonal energy 19.4426 (0.30379 per coefficient)` |


### Part P11 — NUMERICAL ACCURACY AND ERROR MODELS  (leaves 679..703)


#### P11.C01 Rounding-Error Behaviour of DCT Algorithms  (leaves 679..703, 25 leaves)

| ord | key | kind | expression | measured relative L2 error of the unnormalised DCT-II in double precision (max over random inputs, reference computed with 50-digit decimal arithmetic; unit roundoff u = 1.1e-16) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 679 | `4a143856` | `Rule` | `Backward stability of the orthonormal transform` | `the computed product of an orthonormal matrix T with a vector satisfies fl(T*x) = (T + DeltaT)*x with \|DeltaT\| <= gamma_N*\|T\|, gamma_N = N*u/(1 - N*u) (u unit roundoff), so the relative 2-norm error is at most about sqrt(N)*N*u in the worst case and about sqrt(N)*u in rms for random rounding; the transform has condition number 1` |
| 680 | `e56afe46` | `Rule` | `FFT-based DCT error` | `the FFT-based DCT algorithms (Makhoul, Wang) have relative rms error O(u*sqrt(log2 N)) and worst case O(u*log2 N) because they inherit the stability of the FFT (Higham 2002 for the FFT bound)` |
| 681 | `9a6927f1` | `Rule` | `Measured error ranking` | `in the measurements above the FFT-based algorithms (Makhoul, Wang) are the most accurate for N = 64, 256 (about 3e-16 to 4e-16, 3 to 4 unit roundoffs), Lee recursion is about 5 to 10 times worse (reciprocal-cosine growth) and the direct double-precision sum the worst (about 2e-14 at N = 256, growing roughly linearly with N because the cosine arguments (2n+1)*k*pi/(2N) are rounded in double precision); the direct sum is cured by exact argument reduction (index mod 4N into a cosine table)` |
| 682 | `6458fdf1` | `Rule` | `Accuracy requirement for the IDCT in decoders` | `IEEE Std 1180-1990 specifies the accuracy test of an 8 x 8 inverse DCT: 10000 random blocks in each of the input ranges [-256, 255], [-5, 5], [-300, 300] (and signs), peak pixel error <= 1, peak mean square error <= 0.06, overall mean square error <= 0.02, peak mean error <= 0.015, overall mean error <= 0.0015 per pixel, and zero output for zero input (quoted from the standard's text, not run here)` |
| 683 | `92d81934` | `Rule` | `Fixed-point DCT scaling and growth` | `the orthonormal 1D DCT of N inputs of B bits has output magnitude up to sqrt(N)*2**B (the DC term of a constant block), so a 2D transform of an N x N block grows by N*2**B (8-bit 8 x 8: 11 bits plus sign, consistent with the exact range table above); integer DCTs scale by 2**(shift) stage by stage to keep intermediate values within 16 bits (HEVC: stage shifts log2(N) + B - 9 and log2(N) + 6)` |
| 684 | `85a5c60d` | `Rule` | `Condition number of the unnormalised transforms` | `the half-weight matrices satisfy W_(t*)*W_t = (M/2)*I, hence W_t^(-1) = (2/M)*W_(t*); cond_2 of W_t is exactly sqrt(2) for the DCT-II and DCT-III (one basis vector of norm sqrt(N) against the others of norm sqrt(N/2)) for every N (verified N = 4..32 for types II and III of both families) and exactly 1 for the DCT-IV, DST-I and DST-IV for every N (verified N = 4..32; all basis vectors have equal norm and the matrix is sqrt(M/2) times an orthogonal one); the other types lie between 1 and 2 in the table` |
| | | | **Measured relative errors in double precision** | |
| 685 | `44af99f4` | `Row` | `N = 8` | `direct sum 1.24e-15, Lee recursion 2.56e-16, Makhoul FFT 1.28e-16, Wang recursion 1.89e-16` |
| 686 | `64564126` | `Row` | `N = 64` | `direct sum 5.10e-15, Lee recursion 1.24e-15, Makhoul FFT 2.98e-16, Wang recursion 2.18e-16` |
| 687 | `ba67a719` | `Row` | `N = 256` | `direct sum 2.24e-14, Lee recursion 2.32e-15, Makhoul FFT 3.64e-16, Wang recursion 3.14e-16` |
| | | | **Condition numbers of the unnormalised DCTs** | |
| 688 | `dbede826` | `Row` | `DCT-I cond(W)` | `N = 8: 1.9031; N = 16: 1.9552` |
| 689 | `5726f4d3` | `Row` | `DCT-II cond(W)` | `N = 8: 1.4142; N = 16: 1.4142` |
| 690 | `d1e06948` | `Row` | `DCT-III cond(W)` | `N = 8: 1.4142; N = 16: 1.4142` |
| 691 | `64ea9494` | `Row` | `DCT-IV cond(W)` | `N = 8: 1.0000; N = 16: 1.0000` |
| 692 | `8f1adca9` | `Row` | `DCT-V cond(W)` | `N = 8: 1.9552; N = 16: 1.9784` |
| 693 | `16f2ff32` | `Row` | `DCT-VI cond(W)` | `N = 8: 1.9552; N = 16: 1.9784` |
| 694 | `f1a4f477` | `Row` | `DCT-VII cond(W)` | `N = 8: 1.9552; N = 16: 1.9784` |
| 695 | `6d578c14` | `Row` | `DCT-VIII cond(W)` | `N = 8: 1.0000; N = 16: 1.0000` |
| | | | **Condition numbers of the unnormalised DSTs** | |
| 696 | `03d3f176` | `Row` | `DST-I cond(W)` | `N = 8: 1.0000; N = 16: 1.0000` |
| 697 | `2d2a7ac3` | `Row` | `DST-II cond(W)` | `N = 8: 1.4142; N = 16: 1.4142` |
| 698 | `9142cb18` | `Row` | `DST-III cond(W)` | `N = 8: 1.4142; N = 16: 1.4142` |
| 699 | `677e4564` | `Row` | `DST-IV cond(W)` | `N = 8: 1.0000; N = 16: 1.0000` |
| 700 | `ea781c19` | `Row` | `DST-V cond(W)` | `N = 8: 1.0000; N = 16: 1.0000` |
| 701 | `9c5280c2` | `Row` | `DST-VI cond(W)` | `N = 8: 1.0000; N = 16: 1.0000` |
| 702 | `c7469467` | `Row` | `DST-VII cond(W)` | `N = 8: 1.0000; N = 16: 1.0000` |
| 703 | `6c5ca264` | `Row` | `DST-VIII cond(W)` | `N = 8: 1.9552; N = 16: 1.9784` |


### Part P12 — LIBRARY CONVENTIONS (READ FROM THE FFTW AND SCIPY DOCUMENTATION)  (leaves 704..711)


#### P12.C01 FFTW and SciPy Definitions of the Real Even and Odd Transforms  (leaves 704..711, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 704 | `03cb4a93` | `Rule` | `FFTW real-even and real-odd kinds` | `FFTW provides REDFT00, REDFT10, REDFT01, REDFT11 (DCT-I, II, III, IV) and RODFT00, RODFT10, RODFT01, RODFT11 (DST-I, II, III, IV), all unnormalised with a factor 2 in front of the sums, input and output real arrays of length n; types V to VIII are not provided (FFTW manual, sections 1d Real-even DFTs and 1d Real-odd DFTs)` |
| 705 | `0dae4e77` | `Rule` | `FFTW logical sizes` | `the logical DFT size N is 2*(n - 1) for REDFT00 (not defined for n = 1), 2*(n + 1) for RODFT00 and 2*n for the other six kinds; the unnormalised inverse of REDFT00 is REDFT00, of REDFT10 is REDFT01 and vice versa, of REDFT11 is REDFT11, and the same for the RODFT kinds, each round trip multiplying the data by N (FFTW manual)` |
| 706 | `e3396303` | `Rule` | `FFTW definition identities` | `with the half-weight definitions of the first part, FFTW REDFT10 equals 2*DCT-II, REDFT01 equals 2*DCT-III (so that REDFT01(REDFT10(x)) = 2*n*x = N*x, consistent with the manual), REDFT00 equals 2*DCT-I(half-weight) of size n and N = 2*(n-1) (inverse check REDFT00 twice gives 2*(n-1)*x, verified numerically n = 6)` |
| 707 | `7607a155` | `Rule` | `FFTW DST identities` | `RODFT10 equals 2*DST-II, RODFT01 equals 2*DST-III, RODFT00 equals 2*DST-I (so applying it twice multiplies by 2*(n + 1) = N, verified n = 6, 9) and RODFT01(RODFT10(x)) = 2*n*x` |
| 708 | `61d07f14` | `Rule` | `SciPy dct types and norm modes` | `scipy.fft.dct implements types 1, 2, 3, 4 with norm = "backward" (default: no scaling forward, 1/N on the inverse with N the logical size), "ortho" and "forward"; the unnormalised definitions are DCT-I y_k = x_0 + (-1)**k*x_(N-1) + 2*sum_(n=1..N-2) x_n*cos(pi*k*n/(N-1)), DCT-II y_k = 2*sum x_n*cos(pi*k*(2n+1)/(2N)), DCT-III y_k = x_0 + 2*sum_(n=1..N-1) x_n*cos(pi*(2k+1)*n/(2N)), DCT-IV y_k = 2*sum x_n*cos(pi*(2k+1)*(2n+1)/(4N)) (SciPy documentation)` |
| 709 | `7b1422d1` | `Rule` | `SciPy orthogonalize option` | `for norm = "ortho" SciPy by default orthogonalises types 1, 2, 3: DCT-I multiplies x_0 and x_(N-1) by sqrt(2) and divides y_0 and y_(N-1) by sqrt(2), DCT-II divides y_0 by sqrt(2), DCT-III multiplies x_0 by sqrt(2); type 4 needs no change; this agrees with the endpoint-weight table of the orthonormal forms (input weights at the first and last index for DCT-I, at the first output for DCT-II, at the first input for DCT-III) and dct(x, norm="ortho") equals the MATLAB dct` |
| 710 | `e1c38fd9` | `Rule` | `SciPy dst types` | `scipy.fft.dst implements types 1 to 4: DST-I y_k = 2*sum x_n*sin(pi*(k+1)*(n+1)/(N+1)) (input odd about n = -1 and N), DST-II y_k = 2*sum x_n*sin(pi*(k+1)*(2n+1)/(2N)) (input odd about n = -1/2 and N - 1/2, output odd about k = -1 and even about k = N - 1), DST-III y_k = (-1)**k*x_(N-1) + 2*sum_(n=0..N-2) x_n*sin(pi*(2k+1)*(n+1)/(2N)) (odd about -1, even about N - 1), DST-IV y_k = 2*sum x_n*sin(pi*(2k+1)*(2n+1)/(4N)) (odd about -1/2, even about N - 1/2): these agree exactly with the symmetry table of the first part` |
| 711 | `4eb372c4` | `Rule` | `SciPy inverse relations` | `the unnormalised DCT-III is the inverse of the DCT-II up to the factor 2N, DCT-I and DCT-IV are their own inverses up to 2*(N - 1) and 2N, DST-I up to 2*(N + 1), DST-IV up to 2N; with norm = "ortho" the orthonormal versions are exactly inverse (DCT-III of DCT-II) or involutory (DCT-I, DCT-IV, DST-I, DST-IV)` |


### Part P13 — FILTERING, INTERPOLATION AND DIFFERENTIATION IN THE DCT DOMAIN  (leaves 712..722)


#### P13.C01 Symmetric Convolution (Martucci) and Filtering with Symmetric Extension  (leaves 712..715, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 712 | `84201616` | `Rule` | `Symmetric convolution theorem` | `let y be the symmetric extension of x of the type-t symmetry (period P of the extension table) and h a filter symmetric about 0 (h[-m] = h[m], applied as circular convolution of period P with its periodisation) with frequency response H(omega) = h_0 + 2*sum_(m>=1) h_m*cos(m*omega); then the filtered extension has the same symmetry and the half-weight transform of its first N samples is Y_k = H(omega_k)*X_k with omega_k = pi*(k + b)/(N + s) (the same (b, s) as the generic kernel table) for every DCT type and for the DST types the same with omega_k = pi*(k + b)/(N + s) (verified for all 16 types, N = 7, h of length 5)` |
| 713 | `8e632029` | `Rule` | `Filtering with mirrored boundaries` | `reflecting the data at the boundaries before a symmetric FIR filter (numpy "symmetric" padding for the half-sample types II, IV and "reflect" for the whole-sample types I, III) equals the periodic filtering of the symmetric extension, so symmetric-filtered signals with mirrored boundaries are diagonalised by the matching DCT with the eigenvalue H(pi*(k + b)/(N + s)); Neumann-boundary deblurring with a symmetric PSF uses this (Ng-Chan-Tang 1999)` |
| 714 | `7154edd3` | `Rule` | `Which filters are allowed` | `the filter must be symmetric about the sample (or the filtered samples must be taken with the symmetric response): for an asymmetric filter h the extension is not preserved and the DCT coefficients mix with the DST coefficients (Y_k depends on X_k and on the DST-type partner of x); the full theory (Martucci 1994) uses the four combinations of symmetric/antisymmetric h with the 16 extension types` |
| 715 | `2ea3be8c` | `Rule` | `Fast symmetric FIR via DCT` | `filtering N samples by a symmetric FIR of any length costs one forward transform, N pointwise multiplications by H(omega_k) and one inverse transform: 2*O(N log N) + N multiplications, independent of the filter length (a 2N-point or smaller FFT replacement with half the memory, since the arrays are real)` |


#### P13.C02 DCT Interpolation, Resampling and Spectral Differentiation  (leaves 716..722, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 716 | `9147c61a` | `Rule` | `DCT interpolant` | `p(t) = X_0/sqrt(N) + sqrt(2/N)*sum_(k=1..N-1) X_k*cos(pi*k*(t + 1/2)/N), with X the orthonormal DCT-II of x, satisfies p(n) = x_n for n = 0..N-1, is even about t = -1/2 and t = N - 1/2 and is the unique band-limited cosine interpolant with frequencies pi*k/N (verified N = 8)` |
| 717 | `d26551f6` | `Rule` | `DCT zero-padding upsampling` | `for L > N set X'_k = sqrt(L/N)*X_k for k < N and X'_k = 0 for N <= k < L and apply the orthonormal DCT-III of size L: the output is x'_m = p((m + 1/2)*N/L - 1/2), i.e. the samples of the DCT interpolant on the refined grid with spacing N/L (no end effects: even symmetry at both boundaries; verified N = 8, L = 12, 16)` |
| 718 | `1e1d3d5b` | `Rule` | `DCT downsampling by truncation` | `keeping the first M < N coefficients and applying the orthonormal inverse DCT of size M after the scale sqrt(M/N) gives the samples of the low-pass DCT interpolant on the coarse grid (M/N DC-preserving: a constant block with value c has X_0 = c*sqrt(N), the downsampled value is c; verified for M = 4 of N = 8)` |
| 719 | `0e8b3d0c` | `Rule` | `Image-size reduction in the DCT domain (JPEG scaled decoding)` | `a 2D block with orthonormal 8 x 8 DCT G is reduced to K x K (K = 1, 2, 4) by taking the top-left K x K coefficients, multiplying by K/8 and applying the orthonormal K x K inverse DCT; K = 1 returns the block mean (G[0,0]/8), as in the 1/8-size DC-only thumbnail of libjpeg-style decoders (verified on the worked JPEG example: DC/8 equals the block mean)` |
| 720 | `8408676e` | `Rule` | `DCT-domain spectral derivative` | `the derivative of the DCT interpolant at the sample points is p'(n) = -(pi/N)*sqrt(2/N)*sum_(k=1..N-1) k*X_k*sin(pi*k*(n + 1/2)/N): the DCT-II followed by one DST-type sum (sin kernel with k + 0 and n + 1/2, the transpose of the DST-II kernel on the shifted index set); O(N log N) with two FFT-based transforms and exact for data in the span of the cosine basis (verified against the analytic derivative at N = 8)` |
| 721 | `42903cd4` | `Rule` | `Second derivative and Neumann behaviour` | `p''(t) = -(pi/N)**2*sqrt(2/N)*sum_(k=1..N-1) k**2*X_k*cos(pi*k*(t + 1/2)/N), i.e. the second derivative has the same DCT-II coefficients multiplied by -(pi*k/N)**2; the first derivative p' vanishes at t = -1/2 and t = N - 1/2 (the Neumann condition built into the cosine basis, since sin(0) = sin(pi*k) = 0; verified)` |
| 722 | `818d23e8` | `Rule` | `DCT-III as the inverse and as the interpolation kernel` | `the unnormalised DCT-III with weights (1/2, 1, ..., 1) evaluates the cosine series at the half-sample grid; evaluating the same series on the grid (m + 1/2)*N/L - 1/2 for L = N*r gives r-fold interpolation by one length-L DCT-III with zero-padded input (the standard DCT image-interpolation recipe)` |


### Part P14 — QUANTISATION AND RATE-DISTORTION FACTS FOR TRANSFORM CODING  (leaves 723..729)


#### P14.C01 High-Resolution Quantisation and Bit Allocation  (leaves 723..729, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 723 | `9044d0b6` | `Rule` | `Uniform quantiser distortion` | `for a uniform scalar quantiser of step Delta applied to a source with smooth density at high resolution the distortion is D = Delta**2/12 per sample; at 6.02 dB per bit each added bit reduces D by a factor 4 (D = c*sigma**2*2**(-2*R): for a Gaussian source c = pi*e/6 = 1.4233, 1.53 dB above the Shannon bound, for entropy-coded uniform quantisation and c = pi*sqrt(3)/2 = 2.72 for fixed-rate optimal (Lloyd-Max) quantisation)` |
| 724 | `0a43928c` | `Rule` | `Dead-zone quantiser` | `JPEG and H.264 use rounding toward zero with a dead zone: q = sign(x)*floor(\|x\|/Delta + r) with r = 1/2 (JPEG rounding), 1/3 (H.264 intra) or 1/6 (H.264 inter); smaller r widens the zero bin and lowers the rate of Laplacian coefficients at slightly higher distortion` |
| 725 | `23bc86e0` | `Rule` | `Reverse water-filling (Gaussian components)` | `for independent Gaussian transform coefficients with variances sigma_k**2 and total distortion D the rate-distortion function is R(D) = sum_k max(0, (1/2)*log2(sigma_k**2/D_k)) with D_k = min(theta, sigma_k**2) and theta chosen so that sum D_k = D (Kolmogorov, Cover-Thomas); components with variance below theta get zero rate` |
| 726 | `d5fa5f79` | `Rule` | `High-rate optimal bit allocation` | `at high rate with equal distortion in all components b_k = b + (1/2)*log2(sigma_k**2/(prod_j sigma_j**2)**(1/N)) bits for component k at average rate b, and the saving versus PCM at the same distortion is (1/2)*log2(G_TC) bits per sample, i.e. 10*log10(G_TC)/6.02 bits (verified: the sum of the allocations is N*b)` |
| 727 | `363ae55b` | `Rule` | `Bits saved by the DCT for AR(1) at N = 8, rho = 0.95` | `coding gain 8.8259 dB corresponds to 1.4660 bits per sample saved relative to PCM at equal distortion (and to 1.4693 bits for the KLT); the allocation offsets (1/2)*log2(sigma_k**2/geometric mean) for k = 0..7 are 2.872, 1.067, 0.202, -0.338, -0.678, -0.912, -1.063, -1.149 bits` |
| 728 | `188a8524` | `Rule` | `Quantisation in the transform domain is orthogonal` | `for an orthonormal transform the mean-square error in the pixel domain equals the mean-square error in the coefficient domain, so distortion can be controlled coefficient by coefficient (Parseval); for the biorthogonal/non-orthogonal integer transforms of H.264/HEVC the weights are included in the quantiser scaling` |
| 729 | `a448d8fb` | `Rule` | `Perceptual weighting in JPEG` | `the quantisation tables Q[u,v] increase with frequency (16 at DC to 121 at the highest luminance entries) so that high-frequency coefficients, to which the eye is less sensitive, receive coarser steps; at quality 50 the mean luminance step is 57.625 and the high-frequency quadrant (u, v >= 4) mean is 100.375` |


### Part P15 — RELATIONS TO THE DFT, DHT, WALSH-HADAMARD AND NUMBER-THEORETIC TRANSFORMS  (leaves 730..736)


#### P15.C01 Relations to the Sibling Transforms  (leaves 730..736, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 730 | `840c78f3` | `Rule` | `DCT/DST as DFTs of symmetric extensions` | `every DCT/DST type is a sub-sampled DFT of a real symmetric or antisymmetric extension of period P (table in the first part); the exact relation Y[j] = F*e**(2*pi*i*a*j/P)*X_k (cosine) or -i*F*e**(2*pi*i*a*j/P)*X_k (sine) with F = 2 or 4 is the bridge to T01 (DFT) and T02 (FFT) used for all algorithms` |
| 731 | `6cf4c206` | `Rule` | `DHT and DFT` | `for real input the Hartley transform is Re - Im of the DFT and the DFT is recovered from the DHT by (H[k] + H[-k])/2 - i*(H[k] - H[-k])/2 (T01, part on the DHT of this catalog)` |
| 732 | `74cd5b8f` | `Rule` | `Orthonormal WHT as a Kronecker power of the 2-point DCT` | `the orthonormal Walsh-Hadamard matrix in natural (Sylvester) order of size 2**n is the n-fold Kronecker power of the 2-point DCT-II matrix [[1,1],[1,-1]]/sqrt(2) (verified n = 1..4); the 4-point DCT-II is not a WHT (entries 0.653281 and 0.270598), but the 4-point WHT is its low-complexity limit (all \|entries\| = 1/2) used as the DC stage of the H.264 Intra16x16 transform` |
| 733 | `f5a0c876` | `Rule` | `Walsh-Hadamard transform pointer` | `Hadamard matrices, Sylvester/Paley/sequency orderings, fast WHT (N*log2(N) additions), Walsh and Haar functions, Boolean-function spectra are catalogued in the sibling T07 (walsh-hadamard-transforms.md); the DCT-II of length 2 is the 2-point WHT` |
| 734 | `f29036cb` | `Rule` | `Number-theoretic transform pointer` | `transforms over Z_p and finite fields (NTT, roots of unity, Reed-Solomon via DFT) are catalogued in the sibling T10 (number-theoretic-transforms.md); the number-theoretic cosine transform below is the DCT counterpart` |
| 735 | `e24f90e8` | `Rule` | `Number-theoretic cosine transform (NTCT-II)` | `over Z_p with a primitive 4N-th root of unity zeta (requires 4N dividing p - 1, e.g. N = 8, p = 97 with zeta of order 32) define C[k,n] = (zeta**((2n+1)k) + zeta**(-(2n+1)k))/2 mod p; then C*C^T = diag(N, N/2, ..., N/2) mod p exactly (the cosine orthogonality sums hold in any field containing the root), so the inverse is x = C^T*diag(1/N, 2/N, ..., 2/N)*X mod p whenever 2N is invertible mod p (verified N = 8, p = 97, exact integer arithmetic, round trip on a random vector)` |
| 736 | `a2c7b12d` | `Rule` | `Roots of unity needed by each type` | `the cosine kernel cos(pi*(n + a)*(k + b)/M) with M = N + s equals (zeta**e + zeta**(-e))/2 for e = (n + a)*(k + b)*2**h integer (h = number of half-sample shifts among a, b) and zeta a primitive root of unity of order 2*M*2**h: 2*(N-1) for DCT-I, 4*N for DCT-II and III, 8*N for DCT-IV, 2*N - 1 for DCT-V, 4*N - 2 for DCT-VI and VII, 8*N + 4 for DCT-VIII (primes p = 1 mod that order); orthogonality verified in exact modular arithmetic for DCT-IV (N = 4, p = 97, order 32) and the weighted DCT-I (N = 5, p = 97, order 8); Fermat primes 17, 257, 65537 give power-of-two lengths N = 4, 64, 16384 for the DCT-II (see T10)` |


### Part P16 — DCT AND DST PAIRS FOR STANDARD SEQUENCES AND PROPERTIES  (leaves 737..818)


#### P16.C01 Pairs of the Half-Weight DCT-II, DCT-III and DCT-IV (k = 0..N-1)  (leaves 737..756, 20 leaves)

| ord | key | kind | expression | transform value X_k (all verified numerically for several N and every k) |
|---:|:---|:---|:---|:---|
| | | | **DCT-II pairs** | |
| 737 | `e2210143` | `Row` | `1 (constant)` | `X_k = N*delta[k]` |
| 738 | `cb8a4563` | `Row` | `delta[n - m] (unit impulse at m)` | `X_k = cos(pi*k*(m + 1/2)/N)` |
| 739 | `4d5f4ed1` | `Row` | `cos(pi*l*(n + 1/2)/N), 1 <= l <= N-1 (a basis vector)` | `X_k = (N/2)*delta[k - l]` |
| 740 | `274729d6` | `Row` | `n (ramp)` | `X_0 = N*(N - 1)/2, X_k = ((-1)**k - 1)*cos(pi*k/(2N))/(4*sin(pi*k/(2N))**2) for k >= 1 (zero for even k, -cos(.)/(2*sin(.)**2) for odd k: the 1/k**2 decay of the even extension)` |
| 741 | `ddfea8ca` | `Row` | `r**n (geometric, r != 1)` | `X_k = Re( e**(i*theta/2)*(1 - z**N)/(1 - z) ), z = r*e**(i*theta), theta = pi*k/N` |
| 742 | `6818f48c` | `Row` | `(-1)**n (Nyquist-like)` | `X_k = (1 - (-1)**(N + k))/(2*cos(pi*k/(2N))): nonzero only for N + k odd` |
| | | | **DCT-III pairs** | |
| 743 | `56496ac6` | `Row` | `delta[n] (impulse at 0)` | `X_k = 1/2 for all k` |
| 744 | `72ab9e25` | `Row` | `delta[n - m], 1 <= m <= N-1` | `X_k = cos(pi*m*(k + 1/2)/N)` |
| 745 | `e2210143` | `Row` | `1 (constant)` | `X_k = (-1)**k*cot(pi*(2k + 1)/(4N))/2` |
| | | | **DCT-IV pairs** | |
| 746 | `7463b6c9` | `Row` | `delta[n - m]` | `X_k = cos(pi*(m + 1/2)*(k + 1/2)/N)` |
| 747 | `e2210143` | `Row` | `1 (constant)` | `X_k = (-1)**k/(2*sin(pi*(2k + 1)/(4N)))` |
| 748 | `9d03fa13` | `Row` | `cos(pi*(n + 1/2)*(l + 1/2)/N) (basis vector, 0 <= l <= N-1)` | `X_k = (N/2)*delta[k - l]` |
| | | | **DCT-I pairs (half-weight definition, N >= 2)** | |
| 749 | `56496ac6` | `Row` | `delta[n] (impulse at 0)` | `X_k = 1/2 for all k` |
| 750 | `65fb0c43` | `Row` | `delta[n - (N-1)] (impulse at the last sample)` | `X_k = (-1)**k/2` |
| 751 | `6fab996c` | `Row` | `delta[n - m], 1 <= m <= N-2` | `X_k = cos(pi*m*k/(N - 1))` |
| | | | **DST pairs** | |
| 752 | `92e6598a` | `Row` | `DST-I of 1` | `X_k = cot(pi*(k + 1)/(2*(N + 1))) for even k and 0 for odd k` |
| 753 | `f203de13` | `Row` | `DST-I of delta[n - m]` | `X_k = sin(pi*(m + 1)*(k + 1)/(N + 1))` |
| 754 | `55963d2b` | `Row` | `DST-II of 1` | `X_k = 1/sin(pi*(k + 1)/(2N)) for even k and 0 for odd k` |
| 755 | `e1d02ee8` | `Row` | `DST-II of delta[n - m]` | `X_k = sin(pi*(m + 1/2)*(k + 1)/N)` |
| 756 | `31fb5dc8` | `Row` | `DST-IV of 1` | `X_k = sum_n sin(pi*(n + 1/2)*(k + 1/2)/N) = (1 - cos(pi*(k + 1/2)))/(2*sin(pi*(2k + 1)/(4N))) = 1/(2*sin(pi*(2k + 1)/(4N)))` |


#### P16.C02 Properties of the Half-Weight DCT-II and DCT-IV  (leaves 757..764, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 757 | `813dcc96` | `Rule` | `Reversal property of the DCT-II` | `DCT-II_k(x_(N-1-n)) = (-1)**k*DCT-II_k(x) (reversal multiplies coefficient k by (-1)**k; verified N = 7)` |
| 758 | `5a185717` | `Rule` | `Even and odd symmetric inputs` | `if x_(N-1-n) = x_n (even about the centre) then the DCT-II coefficients with odd k vanish, and if x_(N-1-n) = -x_n then those with even k vanish (from the reversal property; verified N = 7)` |
| 759 | `f7830e7d` | `Rule` | `Alternating sign modulation` | `DCT-II_k(((-1)**n)*x_n) = DST-II_(N-1-k)(x) and DST-II_k(((-1)**n)*x_n) = DCT-II_(N-1-k)(x) (the reduction identity of the fast-algorithm part; verified N = 7): modulation by the Nyquist frequency exchanges the cosine and sine transforms with output reversal` |
| 760 | `2347defc` | `Rule` | `DCT-II of the Neumann Laplacian` | `DCT-II(A_N*x)_k = -4*sin(pi*k/(2N))**2 * DCT-II(x)_k for the second-difference matrix with mirrored half-sample ghost values (rows (-1, 1, 0...), (1, -2, 1, ...), (..., 1, -1)): the DCT-II turns the discrete Laplacian into a multiplication (verified N = 7)` |
| 761 | `bb81957e` | `Rule` | `DCT-II of a sum` | `the DC coefficient X_0 = sum_n x_n and the orthonormal DC = sqrt(N)*mean(x); the Nyquist-like coefficient X_(N-1) = sum_n x_n*cos(pi*(n + 1/2)*(N - 1)/N) = sum_n (-1)**n * x_n * sin(pi*(n + 1/2)/N)` |
| 762 | `c0d35a43` | `Rule` | `DCT-II coefficient bounds` | `the unnormalised coefficients satisfy \|X_k\| <= sum_n \|x_n\| and the orthonormal ones \|X_k\| <= \|\|x\|\|_2 for every k (unit-norm rows and the Cauchy-Schwarz inequality; verified N = 7)` |
| 763 | `b4cd1eb1` | `Rule` | `DCT-IV self-inverse and the 2-point block` | `for N = 2 the unnormalised DCT-IV is the reflection matrix [[cos(pi/8), cos(3*pi/8)], [cos(3*pi/8), -cos(pi/8)]] whose square is I (orthonormal scale sqrt(2/N) = 1); the orthonormal DCT-IV of any size is a symmetric orthogonal involution so DCT-IV(DCT-IV(x)) = x (verified N = 7)` |
| 764 | `49395144` | `Rule` | `Zero-padded interpolation of the DCT-II DC mode` | `if x is constant c then the orthonormal DCT-II is (c*sqrt(N), 0, ..., 0), and after the zero-padding of the interpolation recipe the L-point output is the constant c again: DC preservation requires the sqrt(L/N) amplitude scaling` |


#### P16.C03 Interleaved Zero-Padded Extensions - DCT-II as a DFT of Size 4N and DCT-IV of Size 8N  (leaves 765..770, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 765 | `65547fcf` | `Rule` | `DCT-II as a size-4N DFT of an even sequence with zero even entries` | `let y_(2n+1) = y_(4N-2n-1) = x_n (n = 0..N-1) and y_m = 0 for even m; then DFT_(4N)(y)[k] = 2*sum_n x_n*cos(pi*(2n + 1)*k/(2N)) = 2*DCT-II_k(x) for k = 0..N-1 (this is the radix-4/split-radix reading of the DCT-II; verified N = 5, 8)` |
| 766 | `3c90fc6f` | `Rule` | `DCT-IV as a size-8N DFT` | `let y_(2n+1) = y_(8N-2n-1) = x_n for n = 0..N-1 and y_m = 0 elsewhere (length 8N, even sequence with all even-index entries zero and also zero on the middle half); then DFT_(8N)(y)[2k + 1] = 2*DCT-IV_k(x) = 2*sum_n x_n*cos(pi*(2n+1)*(2k+1)/(4N)) for k = 0..N-1 (verified N = 5, 8)` |
| 767 | `f813bbc7` | `Rule` | `DCT-III as a size-4N DFT` | `let y_n = y_(4N-n) = x_n for n = 0..N-1 (with y_0 = x_0 not doubled below) and zero for N <= n <= 3N; DFT_(4N)(y)[2k + 1] = 2*DCT-III_k(x) for k = 0..N-1 where DCT-III uses the half weight on x_0 (verified N = 5, 8)` |
| 768 | `706d566b` | `Rule` | `DCT-I as a size 2N - 2 DFT` | `for the half-weight DCT-I of size N the whole-sample even extension y = (x_0..x_(N-1), x_(N-2)..x_1) of length 2N - 2 gives DFT_(2N-2)(y)[k] = 2*DCT-I_k(x), no zero entries (extension table; verified)` |
| 769 | `dca224c2` | `Rule` | `DST-II and DST-IV as DFTs with zero entries` | `DST-II: y_(2n+1) = x_n, y_(4N-2n-1) = -x_n, other entries zero (length 4N): DFT_(4N)(y)[k + 1] = -2i*DST-II_k(x); DST-IV: y_(2n+1) = x_n, y_(8N-2n-1) = -x_n (length 8N): DFT_(8N)(y)[2k + 1] = -2i*DST-IV_k(x) (verified N = 5, 8)` |
| 770 | `ea31384f` | `Rule` | `Pruned-FFT reading of the sparse forms` | `a DFT of length 4N whose even-indexed inputs are zero (DCT-II) or of length 8N with mostly zero inputs (DCT-IV) is a pruned FFT; pruning the radix-4 first stage reproduces the split-radix real-data step, which is why the best DCT-II algorithms equal the best real-data FFT counts for power-of-two N (Wikipedia, Duhamel-Vetterli 1990 as cited there)` |


#### P16.C04 Tridiagonal Matrices and Orthonormal Matrices for N = 4 and N = 5 (Verified)  (leaves 771..802, 32 leaves)

| ord | key | kind | expression | Second-difference matrix diagonalised, N = 4 (rows) |
|---:|:---|:---|:---|:---|
| | | | **Ghost-point matrices of the DCTs, N = 4** | |
| 771 | `c7c3a471` | `Row` | `DCT-I, N = 4` | `[-2, 2, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 2, -2]; eigenvalues 0.0000, -1.0000, -3.0000, -4.0000` |
| 772 | `37415516` | `Row` | `DCT-II, N = 4` | `[-1, 1, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 1, -1]; eigenvalues 0.0000, -0.5858, -2.0000, -3.4142` |
| 773 | `390361db` | `Row` | `DCT-III, N = 4` | `[-2, 2, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 1, -2]; eigenvalues -0.1522, -1.2346, -2.7654, -3.8478` |
| 774 | `1fdcad2f` | `Row` | `DCT-IV, N = 4` | `[-1, 1, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 1, -3]; eigenvalues -0.1522, -1.2346, -2.7654, -3.8478` |
| 775 | `a522b314` | `Row` | `DCT-V, N = 4` | `[-2, 2, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 1, -1]; eigenvalues 0.0000, -0.7530, -2.4450, -3.8019` |
| 776 | `99e0a9f5` | `Row` | `DCT-VI, N = 4` | `[-1, 1, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 2, -2]; eigenvalues 0.0000, -0.7530, -2.4450, -3.8019` |
| 777 | `b01bfc42` | `Row` | `DCT-VII, N = 4` | `[-2, 2, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 1, -3]; eigenvalues -0.1981, -1.5550, -3.2470, -4.0000` |
| 778 | `373163af` | `Row` | `DCT-VIII, N = 4` | `[-1, 1, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 1, -2]; eigenvalues -0.1206, -1.0000, -2.3473, -3.5321` |
| | | | **Ghost-point matrices of the DSTs, N = 4** | |
| 779 | `9d4706c1` | `Row` | `DST-I, N = 4` | `[-2, 1, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 1, -2]; eigenvalues -0.3820, -1.3820, -2.6180, -3.6180` |
| 780 | `669c8c46` | `Row` | `DST-II, N = 4` | `[-3, 1, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 1, -3]; eigenvalues -0.5858, -2.0000, -3.4142, -4.0000` |
| 781 | `ce541bab` | `Row` | `DST-III, N = 4` | `[-2, 1, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 2, -2]; eigenvalues -0.1522, -1.2346, -2.7654, -3.8478` |
| 782 | `aea028bf` | `Row` | `DST-IV, N = 4` | `[-3, 1, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 1, -1]; eigenvalues -0.1522, -1.2346, -2.7654, -3.8478` |
| 783 | `0db3a3c4` | `Row` | `DST-V, N = 4` | `[-2, 1, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 1, -3]; eigenvalues -0.4679, -1.6527, -3.0000, -3.8794` |
| 784 | `884c1d05` | `Row` | `DST-VI, N = 4` | `[-3, 1, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 1, -2]; eigenvalues -0.4679, -1.6527, -3.0000, -3.8794` |
| 785 | `0f795672` | `Row` | `DST-VII, N = 4` | `[-2, 1, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 1, -1]; eigenvalues -0.1206, -1.0000, -2.3473, -3.5321` |
| 786 | `2aa41fbf` | `Row` | `DST-VIII, N = 4` | `[-3, 1, 0, 0] ; [1, -2, 1, 0] ; [0, 1, -2, 1] ; [0, 0, 2, -2]; eigenvalues -0.1981, -1.5550, -3.2470, -4.0000` |
| | | | **DCT matrices, N = 5** | |
| 787 | `c6c3a2de` | `Row` | `DCT-I, N = 5` | `[0.3536, 0.5000, 0.5000, 0.5000, 0.3536] ; [0.5000, 0.5000, 0.0000, -0.5000, -0.5000] ; [0.5000, 0.0000, -0.7071, 0.0000, 0.5000] ; [0.5000, -0.5000, 0.0000, 0.5000, -0.5000] ; [0.3536, -0.5000, 0.5000, -0.5000, 0.3536]` |
| 788 | `384156a9` | `Row` | `DCT-II, N = 5` | `[0.4472, 0.4472, 0.4472, 0.4472, 0.4472] ; [0.6015, 0.3717, 0.0000, -0.3717, -0.6015] ; [0.5117, -0.1954, -0.6325, -0.1954, 0.5117] ; [0.3717, -0.6015, 0.0000, 0.6015, -0.3717] ; [0.1954, -0.5117, 0.6325, -0.5117, 0.1954]` |
| 789 | `38036048` | `Row` | `DCT-III, N = 5` | `[0.4472, 0.6015, 0.5117, 0.3717, 0.1954] ; [0.4472, 0.3717, -0.1954, -0.6015, -0.5117] ; [0.4472, 0.0000, -0.6325, 0.0000, 0.6325] ; [0.4472, -0.3717, -0.1954, 0.6015, -0.5117] ; [0.4472, -0.6015, 0.5117, -0.3717, 0.1954]` |
| 790 | `1edcab9c` | `Row` | `DCT-IV, N = 5` | `[0.6247, 0.5635, 0.4472, 0.2871, 0.0989] ; [0.5635, 0.0989, -0.4472, -0.6247, -0.2871] ; [0.4472, -0.4472, -0.4472, 0.4472, 0.4472] ; [0.2871, -0.6247, 0.4472, 0.0989, -0.5635] ; [0.0989, -0.2871, 0.4472, -0.5635, 0.6247]` |
| 791 | `a622b4a7` | `Row` | `DCT-V, N = 5` | `[0.3333, 0.4714, 0.4714, 0.4714, 0.4714] ; [0.4714, 0.5107, 0.1158, -0.3333, -0.6265] ; [0.4714, 0.1158, -0.6265, -0.3333, 0.5107] ; [0.4714, -0.3333, -0.3333, 0.6667, -0.3333] ; [0.4714, -0.6265, 0.5107, -0.3333, 0.1158]` |
| 792 | `98e0a862` | `Row` | `DCT-VI, N = 5` | `[0.4714, 0.4714, 0.4714, 0.4714, 0.3333] ; [0.6265, 0.3333, -0.1158, -0.5107, -0.4714] ; [0.5107, -0.3333, -0.6265, 0.1158, 0.4714] ; [0.3333, -0.6667, 0.3333, 0.3333, -0.4714] ; [0.1158, -0.3333, 0.5107, -0.6265, 0.4714]` |
| 793 | `b11bfdd5` | `Row` | `DCT-VII, N = 5` | `[0.4714, 0.6265, 0.5107, 0.3333, 0.1158] ; [0.4714, 0.3333, -0.3333, -0.6667, -0.3333] ; [0.4714, -0.1158, -0.6265, 0.3333, 0.5107] ; [0.4714, -0.5107, 0.1158, 0.3333, -0.6265] ; [0.3333, -0.4714, 0.4714, -0.4714, 0.4714]` |
| 794 | `3631621c` | `Row` | `DCT-VIII, N = 5` | `[0.5969, 0.5485, 0.4557, 0.3260, 0.1699] ; [0.5485, 0.1699, -0.3260, -0.5969, -0.4557] ; [0.4557, -0.3260, -0.5485, 0.1699, 0.5969] ; [0.3260, -0.5969, 0.1699, 0.4557, -0.5485] ; [0.1699, -0.4557, 0.5969, -0.5485, 0.3260]` |
| | | | **DST matrices, N = 5** | |
| 795 | `9c47052e` | `Row` | `DST-I, N = 5` | `[0.2887, 0.5000, 0.5774, 0.5000, 0.2887] ; [0.5000, 0.5000, 0.0000, -0.5000, -0.5000] ; [0.5774, 0.0000, -0.5774, 0.0000, 0.5774] ; [0.5000, -0.5000, 0.0000, 0.5000, -0.5000] ; [0.2887, -0.5000, 0.5774, -0.5000, 0.2887]` |
| 796 | `679c8dd9` | `Row` | `DST-II, N = 5` | `[0.1954, 0.5117, 0.6325, 0.5117, 0.1954] ; [0.3717, 0.6015, 0.0000, -0.6015, -0.3717] ; [0.5117, 0.1954, -0.6325, 0.1954, 0.5117] ; [0.6015, -0.3717, 0.0000, 0.3717, -0.6015] ; [0.4472, -0.4472, 0.4472, -0.4472, 0.4472]` |
| 797 | `cd541a18` | `Row` | `DST-III, N = 5` | `[0.1954, 0.3717, 0.5117, 0.6015, 0.4472] ; [0.5117, 0.6015, 0.1954, -0.3717, -0.4472] ; [0.6325, 0.0000, -0.6325, 0.0000, 0.4472] ; [0.5117, -0.6015, 0.1954, 0.3717, -0.4472] ; [0.1954, -0.3717, 0.5117, -0.6015, 0.4472]` |
| 798 | `ada0272c` | `Row` | `DST-IV, N = 5` | `[0.0989, 0.2871, 0.4472, 0.5635, 0.6247] ; [0.2871, 0.6247, 0.4472, -0.0989, -0.5635] ; [0.4472, 0.4472, -0.4472, -0.4472, 0.4472] ; [0.5635, -0.0989, -0.4472, 0.6247, -0.2871] ; [0.6247, -0.5635, 0.4472, -0.2871, 0.0989]` |
| 799 | `0eb3a557` | `Row` | `DST-V, N = 5` | `[0.3260, 0.5485, 0.5969, 0.4557, 0.1699] ; [0.5485, 0.4557, -0.1699, -0.5969, -0.3260] ; [0.5969, -0.1699, -0.5485, 0.3260, 0.4557] ; [0.4557, -0.5969, 0.3260, 0.1699, -0.5485] ; [0.1699, -0.3260, 0.4557, -0.5485, 0.5969]` |
| 800 | `874c1b72` | `Row` | `DST-VI, N = 5` | `[0.1699, 0.4557, 0.5969, 0.5485, 0.3260] ; [0.3260, 0.5969, 0.1699, -0.4557, -0.5485] ; [0.4557, 0.3260, -0.5485, -0.1699, 0.5969] ; [0.5485, -0.1699, -0.3260, 0.5969, -0.4557] ; [0.5969, -0.5485, 0.4557, -0.3260, 0.1699]` |
| 801 | `10795805` | `Row` | `DST-VII, N = 5` | `[0.1699, 0.3260, 0.4557, 0.5485, 0.5969] ; [0.4557, 0.5969, 0.3260, -0.1699, -0.5485] ; [0.5969, 0.1699, -0.5485, -0.3260, 0.4557] ; [0.5485, -0.4557, -0.1699, 0.5969, -0.3260] ; [0.3260, -0.5485, 0.5969, -0.4557, 0.1699]` |
| 802 | `29a41e2c` | `Row` | `DST-VIII, N = 5` | `[0.1158, 0.3333, 0.5107, 0.6265, 0.4714] ; [0.3333, 0.6667, 0.3333, -0.3333, -0.4714] ; [0.5107, 0.3333, -0.6265, -0.1158, 0.4714] ; [0.6265, -0.3333, -0.1158, 0.5107, -0.4714] ; [0.4714, -0.4714, 0.4714, -0.4714, 0.3333]` |


#### P16.C05 Chronology (as Commonly Cited)  (leaves 803..818, 16 leaves)

| ord | key | kind | expression | Event |
|---:|:---|:---|:---|:---|
| | | | **Development of the DCT and relatives** | |
| 803 | `b5344c2f` | `Row` | `Year 1972` | `Ahmed proposes the discrete cosine transform for image compression (National Science Foundation proposal; Kansas State University)` |
| 804 | `b3344909` | `Row` | `Year 1974` | `Ahmed, Natarajan and Rao publish the DCT (IEEE Transactions on Computers C-23, pp. 90-93), including the DST` |
| 805 | `b13445e3` | `Row` | `Year 1976` | `Jain shows the DST-I is the exact KLT of a class of Markov-like processes with tridiagonal inverse` |
| 806 | `b0344450` | `Row` | `Year 1977` | `Chen, Smith and Fralick publish the first fast DCT algorithm (IEEE Trans. Communications 25, 1004-1009)` |
| 807 | `b51875b2` | `Row` | `Year 1980` | `Makhoul publishes the N-point FFT-based fast cosine transform in one and two dimensions` |
| 808 | `b1186f66` | `Row` | `Year 1984` | `Lee publishes the recursive fast DCT (Lee algorithm) and Wang the fast DCT variants` |
| 809 | `b21870f9` | `Row` | `Year 1985` | `Wang and Hunt classify the sinusoidal transforms into the eight DCT and eight DST types` |
| 810 | `8683ce54` | `Row` | `Year 1986-1987` | `Princen, Bradley and Johnson develop the MDCT with time-domain aliasing cancellation (University of Surrey)` |
| 811 | `be1883dd` | `Row` | `Year 1989` | `Loeffler, Ligtenberg and Moschytz give the 11-multiplication 8-point DCT; Malvar introduces the lapped orthogonal transform` |
| 812 | `3b1b873b` | `Row` | `Year 1990` | `Rao and Yip publish the DCT monograph; Malvar publishes the MLT/ELT (IEEE Trans. ASSP 38(6), 969-978)` |
| 813 | `bd18824a` | `Row` | `Year 1988` | `Arai, Agui and Nakajima give the 5-multiplication scaled 8-point DCT (Trans. IEICE E71(11), 1095-1097)` |
| 814 | `3d1b8a61` | `Row` | `Year 1992` | `JPEG (ISO/IEC 10918-1, ITU-T T.81) standardises the 8 x 8 DCT; Feig and Winograd publish the fast DCT algorithms (IEEE Trans. Signal Processing 40(9), 2174-2193)` |
| 815 | `3f1b8d87` | `Row` | `Year 1994` | `Martucci publishes the symmetric convolution-multiplication property of the DCT and DST` |
| 816 | `321b7910` | `Row` | `Year 1999` | `Strang publishes the eigenvector derivation of the eight DCTs from second-difference matrices (SIAM Review 41)` |
| 817 | `528d404b` | `Row` | `Year 2003` | `H.264/AVC standardises the 4 x 4 integer transform (Malvar, Hallapuro, Karczewicz, Kerofsky)` |
| 818 | `5a8f8b7a` | `Row` | `Year 2013` | `HEVC (H.265) standardises the 4, 8, 16, 32-point integer DCTs and the 4 x 4 DST-VII (Budagavi et al. core-transform design)` |


### Part P17 — ADDITIONAL CODEC AND LAPPED-TRANSFORM DATA  (leaves 819..874)


#### P17.C01 Structure of the Exact 8 x 8 DCT Matrix and JPEG Entropy Tables  (leaves 819..853, 35 leaves)

| ord | key | kind | expression | entries as signed multiples of a_j (a_0 = a_4 = 0.353553, a_1 = 0.490393, a_2 = 0.461940, a_3 = 0.415735, a_5 = 0.277785, a_6 = 0.191342, a_7 = 0.097545; exact pattern, verified numerically) |
|---:|:---|:---|:---|:---|
| | | | **Sign and index pattern of T_8** | |
| 819 | `821fd8b0` | `Row` | `T_8 row 0` | `+a0 +a0 +a0 +a0 +a0 +a0 +a0 +a0` |
| 820 | `831fda43` | `Row` | `T_8 row 1` | `+a1 +a3 +a5 +a7 -a7 -a5 -a3 -a1` |
| 821 | `841fdbd6` | `Row` | `T_8 row 2` | `+a2 +a6 -a6 -a2 -a2 -a6 +a6 +a2` |
| 822 | `851fdd69` | `Row` | `T_8 row 3` | `+a3 -a7 -a1 -a5 +a5 +a1 +a7 -a3` |
| 823 | `861fdefc` | `Row` | `T_8 row 4` | `+a4 -a0 -a4 +a0 +a4 -a0 -a0 +a0` |
| 824 | `871fe08f` | `Row` | `T_8 row 5` | `+a5 -a1 +a7 +a3 -a3 -a7 +a1 -a5` |
| 825 | `881fe222` | `Row` | `T_8 row 6` | `+a6 -a2 +a2 -a6 -a6 +a2 -a2 +a6` |
| 826 | `891fe3b5` | `Row` | `T_8 row 7` | `+a7 -a5 +a3 -a1 +a1 -a3 +a5 -a7` |
| | | | **Rules** | |
| 827 | `756c9703` | `Rule` | `Pattern of the odd rows of T_8` | `the odd rows k = 1, 3, 5, 7 use the odd-index magnitudes a_1, a_3, a_5, a_7 only (row 1: +a1 +a3 +a5 +a7 -a7 -a5 -a3 -a1) and the even rows k = 2, 6 use a_2, a_6, row 4 uses a_4 = a_0 and row 0 a_0: the 64-entry matrix has just 7 distinct magnitudes and hence only 7 distinct cosine values to store (verified)` |
| 828 | `60f05cbf` | `Rule` | `Kraft sum of the DC luminance table` | `sum over the 12 categories of 2**(-length) = 511/512 (0.998047), so the code is a complete prefix code except for the single all-ones word of length 9 that is left unused (reserved so that no code consists of all ones), verified` |
| 829 | `b135b02e` | `Rule` | `AC table size` | `the AC luminance table has 162 code words (10 sizes x 16 runs = 160, plus EOB and ZRL = 162): BITS sums to 162; the longest code words have 16 bits (verified from the BITS array, counts 2+1+3+3+2+4+3+5+5+4+4+0+0+1+125)` |
| 830 | `b441dd77` | `Rule` | `Zigzag for 4 x 4 blocks (H.264 frame scan)` | `raster positions (row*4 + col): 0, 1, 4, 8, 5, 2, 3, 6, 9, 12, 13, 10, 7, 11, 14, 15 (the JPEG anti-diagonal zigzag rule at size 4; verified)` |
| 831 | `ee3ae768` | `Rule` | `Up-right diagonal scan (HEVC 4 x 4)` | `raster positions 0, 4, 1, 8, 5, 2, 12, 9, 6, 3, 13, 10, 7, 14, 11, 15: each anti-diagonal is traversed from the bottom-left to the top-right (HEVC also has horizontal and vertical scans for intra modes; the diagonal scan generated by the rule above is verified)` |
| 832 | `de5012b5` | `Rule` | `Zigzag versus diagonal scan` | `the JPEG zigzag reverses direction on every anti-diagonal (odd diagonals down-left, even up-right) whereas the HEVC diagonal scan always goes up-right; both visit anti-diagonals in order of increasing u + v, which orders coefficients by increasing spatial frequency magnitude` |
| | | | **Canonical DC luminance codes** | |
| 833 | `d9f04174` | `Row` | `SSSS = 0` | `code 00 (2 bits), then 0 additional bits` |
| 834 | `daf04307` | `Row` | `SSSS = 1` | `code 010 (3 bits), then 1 additional bits` |
| 835 | `dbf0449a` | `Row` | `SSSS = 2` | `code 011 (3 bits), then 2 additional bits` |
| 836 | `dcf0462d` | `Row` | `SSSS = 3` | `code 100 (3 bits), then 3 additional bits` |
| 837 | `d5f03b28` | `Row` | `SSSS = 4` | `code 101 (3 bits), then 4 additional bits` |
| 838 | `d6f03cbb` | `Row` | `SSSS = 5` | `code 110 (3 bits), then 5 additional bits` |
| 839 | `d7f03e4e` | `Row` | `SSSS = 6` | `code 1110 (4 bits), then 6 additional bits` |
| 840 | `d8f03fe1` | `Row` | `SSSS = 7` | `code 11110 (5 bits), then 7 additional bits` |
| 841 | `d1f034dc` | `Row` | `SSSS = 8` | `code 111110 (6 bits), then 8 additional bits` |
| 842 | `d2f0366f` | `Row` | `SSSS = 9` | `code 1111110 (7 bits), then 9 additional bits` |
| 843 | `df39cf95` | `Row` | `SSSS = 10` | `code 11111110 (8 bits), then 10 additional bits` |
| 844 | `de39ce02` | `Row` | `SSSS = 11` | `code 111111110 (9 bits), then 11 additional bits` |
| | | | **First AC luminance codes** | |
| 845 | `9091fd05` | `Row` | `(0,1)` | `code 00 (2 bits)` |
| 846 | `a88fe436` | `Row` | `(0,2)` | `code 01 (2 bits)` |
| 847 | `848d6cf3` | `Row` | `(0,3)` | `code 100 (3 bits)` |
| 848 | `72697280` | `Row` | `EOB (0,0)` | `code 1010 (4 bits)` |
| 849 | `8c9ec2ac` | `Row` | `(0,4)` | `code 1011 (4 bits)` |
| 850 | `0b9c8308` | `Row` | `(1,1)` | `code 1100 (4 bits)` |
| 851 | `289be6a9` | `Row` | `(0,5)` | `code 11010 (5 bits)` |
| 852 | `8b94fdc3` | `Row` | `(1,2)` | `code 11011 (5 bits)` |
| 853 | `41ceaef3` | `Row` | `(2,1)` | `code 11100 (5 bits)` |


#### P17.C02 H.264 One-Dimensional Butterflies (Verified Against the Matrices)  (leaves 854..857, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 854 | `4afa0e32` | `Rule` | `H.264 forward 1D butterfly` | `a = x_0 + x_3, b = x_1 + x_2, c = x_1 - x_2, d = x_0 - x_3, then w_0 = a + b, w_1 = 2*d + c, w_2 = a - b, w_3 = d - 2*c, i.e. 8 additions and 2 shifts, equal to C_f*x (verified)` |
| 855 | `a923bc6d` | `Rule` | `H.264 inverse 1D butterfly` | `e_0 = w_0 + w_2, e_1 = w_0 - w_2, e_2 = (w_1 >> 1) - w_3, e_3 = w_1 + (w_3 >> 1), then y_0 = e_0 + e_3, y_1 = e_1 + e_2, y_2 = e_1 - e_2, y_3 = e_0 - e_3, equal to C_i^T*w with the 1/2 entries realised as right shifts (exact for even w_1, w_3, verified)` |
| 856 | `c7a5b3cf` | `Rule` | `H.264 2D transform from 1D butterflies` | `W = C_f*X*C_f^T is computed as 4 row butterflies then 4 column butterflies: 8 forward 1D transforms of 8 additions and 2 shifts each, i.e. 64 additions and 16 shifts per 4 x 4 block (counted from the butterfly above; no multiplications)` |
| 857 | `420a71af` | `Rule` | `H.264 8 x 8 butterfly operation counts` | `the 8-point integer transform uses the same even/odd structure as the 8-point DCT: stage-1 butterflies (8 additions), a 4-point H.264-style even part and an odd part with shifts and 6 additions per output pair; the published decoder implementation uses only additions and shifts (no multiplications), quoted from the standard descriptions and not recounted here` |


#### P17.C03 Lapped-Transform Coding Gains (Computed)  (leaves 858..863, 6 leaves)

| ord | key | kind | expression | coding gain in dB of the DCT, MLT (sine-window MDCT with sqrt(2/N) scaling) and the K = 2 ELT for the AR(1) source (exact covariance computation) |
|---:|:---|:---|:---|:---|
| | | | **Coding gains of block and lapped transforms** | |
| 858 | `2998e003` | `Row` | `rho = 0.9, N = 8` | `DCT 6.2761 dB, MLT 6.7294 dB, ELT(K=2) 6.8127 dB, asymptote 7.2125 dB` |
| 859 | `beba529a` | `Row` | `rho = 0.9, N = 16` | `DCT 6.7264 dB, MLT 7.0609 dB, ELT(K=2) 7.0803 dB, asymptote 7.2125 dB` |
| 860 | `65eaecf0` | `Row` | `rho = 0.95, N = 8` | `DCT 8.8259 dB, MLT 9.3281 dB, ELT(K=2) 9.3869 dB, asymptote 10.1100 dB` |
| 861 | `c8e967d7` | `Row` | `rho = 0.95, N = 16` | `DCT 9.4555 dB, MLT 9.8367 dB, ELT(K=2) 9.8408 dB, asymptote 10.1100 dB` |
| | | | **Rules** | |
| 862 | `06a3011a` | `Rule` | `Lapped transforms beat the block DCT at equal N` | `in the table above the MLT gains about 0.50 dB at N = 8 and 0.38 dB at N = 16 over the DCT for rho = 0.95 and the ELT adds about 0.06 dB (N = 8) to 0.004 dB (N = 16) beyond the MLT; the gains are bounded by the asymptote 10*log10(1/(1 - rho**2)) (computed)` |
| 863 | `7c30a6ff` | `Rule` | `Why lapped transforms reduce blocking` | `the basis functions of the MLT/ELT have length 2N/4N with smooth (sine, Vorbis, KBD or ELT) tapers so that there is no discontinuity at block boundaries in the synthesis, unlike block DCT bases that terminate abruptly; the price is a transform delay of 2N-1 samples and time-domain aliasing handled by TDAC (qualitative statement)` |


#### P17.C04 MDCT of Size N = 4 (Window Length 8) - Explicit Matrices  (leaves 864..869, 6 leaves)

| ord | key | kind | expression | M[k,n] = cos(pi/4*(n + 5/2)*(k + 1/2)), n = 0..7 (6 digits; rows orthogonal with squared norm N = 4) |
|---:|:---|:---|:---|:---|
| | | | **MDCT matrix N = 4** | |
| 864 | `67c38b9e` | `Row` | `MDCT N = 4, row 0` | `0.555570, 0.195090, -0.195090, -0.555570, -0.831470, -0.980785, -0.980785, -0.831470` |
| 865 | `68c38d31` | `Row` | `MDCT N = 4, row 1` | `-0.980785, -0.555570, 0.555570, 0.980785, 0.195090, -0.831470, -0.831470, 0.195090` |
| 866 | `65c38878` | `Row` | `MDCT N = 4, row 2` | `0.195090, 0.831470, -0.831470, -0.195090, 0.980785, -0.555570, -0.555570, 0.980785` |
| 867 | `66c38a0b` | `Row` | `MDCT N = 4, row 3` | `0.831470, -0.980785, 0.980785, -0.831470, 0.555570, -0.195090, -0.195090, 0.555570` |
| | | | **Rules** | |
| 868 | `ae02c096` | `Rule` | `Symmetry of the MDCT rows` | `each row of the MDCT matrix is odd about the point n = N/2 - 1/2 (the centre of the first half) and even about n = 3*N/2 - 1/2 (centre of the second half): M[k, N/2 - 1 - j] = -M[k, N/2 + j] and M[k, 3N/2 - 1 - j] = M[k, 3N/2 + j]; this is the aliasing structure of the TDAC identity (verified N = 4)` |
| 869 | `2302a992` | `Rule` | `Smallest TDAC example` | `for N = 4 and input blocks a = (a0, a1), b = (b0, b1), c = (c0, c1), d = (d0, d1) the IMDCT(MDCT x) output is ((a0 - b1)/2, (a1 - b0)/2, (b0 - a1)/2, (b1 - a0)/2, (c0 + d1)/2, (c1 + d0)/2, (d0 + c1)/2, (d1 + c0)/2) (verified numerically)` |


#### P17.C05 Raw Data Sizes of Chroma-Subsampled Frames  (leaves 870..874, 5 leaves)

| ord | key | kind | expression | bytes per frame at 8 bits per sample (width x height luma samples, exact arithmetic) |
|---:|:---|:---|:---|:---|
| | | | **Frame sizes** | |
| 870 | `4d459c81` | `Row` | `720 x 576 (SD PAL)` | `4:4:4 1244160 bytes, 4:2:2 829440 bytes, 4:2:0 622080 bytes (414720 luma samples)` |
| 871 | `4e43fd7a` | `Row` | `1280 x 720 (HD)` | `4:4:4 2764800 bytes, 4:2:2 1843200 bytes, 4:2:0 1382400 bytes (921600 luma samples)` |
| 872 | `8acb320a` | `Row` | `1920 x 1080 (full HD)` | `4:4:4 6220800 bytes, 4:2:2 4147200 bytes, 4:2:0 3110400 bytes (2073600 luma samples)` |
| 873 | `cc82a205` | `Row` | `3840 x 2160 (UHD)` | `4:4:4 24883200 bytes, 4:2:2 16588800 bytes, 4:2:0 12441600 bytes (8294400 luma samples)` |
| | | | **Rules** | |
| 874 | `b066c712` | `Rule` | `8 x 8 block counts of standard frames` | `a 1920 x 1080 4:2:0 frame has 240*135 = 32400 luma blocks without padding and 2*120*68 = 16320 chroma blocks (540 chroma rows need 68 block rows); 1080 is not a multiple of 16, so JPEG-style MCU coding pads to 1088 rows: 120*68 = 8160 MCUs of six blocks, 48960 blocks in total; verified arithmetic` |


### Part P18 — ADDITIONAL VERIFIED TABLES AND WORKED EXAMPLES  (leaves 875..915)


#### P18.C01 Involution Eigenvalue Multiplicities for N = 9..16  (leaves 875..882, 8 leaves)

| ord | key | kind | expression | trace of the orthonormal involution and multiplicity of +1 for N = 9..16 (computed) |
|---:|:---|:---|:---|:---|
| | | | **Traces and multiplicities N = 9..16 for the DCTs** | |
| 875 | `934ab8fc` | `Row` | `DCT-I trace, N = 9..16` | `N=9: tr=1.0000, mult(+1)=5; N=10: tr=0.0000, mult(+1)=5; N=11: tr=1.0000, mult(+1)=6; N=12: tr=0.0000, mult(+1)=6; N=13: tr=1.0000, mult(+1)=7; N=14: tr=0.0000, mult(+1)=7; N=15: tr=1.0000, mult(+1)=8; N=16: tr=0.0000, mult(+1)=8` |
| 876 | `790650aa` | `Row` | `DCT-IV trace, N = 9..16` | `N=9: tr=1.0000, mult(+1)=5; N=10: tr=0.0000, mult(+1)=5; N=11: tr=1.0000, mult(+1)=6; N=12: tr=0.0000, mult(+1)=6; N=13: tr=1.0000, mult(+1)=7; N=14: tr=0.0000, mult(+1)=7; N=15: tr=1.0000, mult(+1)=8; N=16: tr=0.0000, mult(+1)=8` |
| 877 | `0791606f` | `Row` | `DCT-V trace, N = 9..16` | `N=9: tr=1.0000, mult(+1)=5; N=10: tr=0.0000, mult(+1)=5; N=11: tr=1.0000, mult(+1)=6; N=12: tr=0.0000, mult(+1)=6; N=13: tr=1.0000, mult(+1)=7; N=14: tr=0.0000, mult(+1)=7; N=15: tr=1.0000, mult(+1)=8; N=16: tr=0.0000, mult(+1)=8` |
| 878 | `fb4f8c2a` | `Row` | `DCT-VIII trace, N = 9..16` | `N=9: tr=1.0000, mult(+1)=5; N=10: tr=0.0000, mult(+1)=5; N=11: tr=1.0000, mult(+1)=6; N=12: tr=0.0000, mult(+1)=6; N=13: tr=1.0000, mult(+1)=7; N=14: tr=0.0000, mult(+1)=7; N=15: tr=1.0000, mult(+1)=8; N=16: tr=0.0000, mult(+1)=8` |
| | | | **Traces and multiplicities N = 9..16 for the DSTs** | |
| 879 | `e9bbd2ec` | `Row` | `DST-I trace, N = 9..16` | `N=9: tr=1.0000, mult(+1)=5; N=10: tr=0.0000, mult(+1)=5; N=11: tr=1.0000, mult(+1)=6; N=12: tr=0.0000, mult(+1)=6; N=13: tr=1.0000, mult(+1)=7; N=14: tr=0.0000, mult(+1)=7; N=15: tr=1.0000, mult(+1)=8; N=16: tr=0.0000, mult(+1)=8` |
| 880 | `bfe2115a` | `Row` | `DST-IV trace, N = 9..16` | `N=9: tr=1.0000, mult(+1)=5; N=10: tr=0.0000, mult(+1)=5; N=11: tr=1.0000, mult(+1)=6; N=12: tr=0.0000, mult(+1)=6; N=13: tr=1.0000, mult(+1)=7; N=14: tr=0.0000, mult(+1)=7; N=15: tr=1.0000, mult(+1)=8; N=16: tr=0.0000, mult(+1)=8` |
| 881 | `39eb1dbf` | `Row` | `DST-V trace, N = 9..16` | `N=9: tr=1.0000, mult(+1)=5; N=10: tr=0.0000, mult(+1)=5; N=11: tr=1.0000, mult(+1)=6; N=12: tr=0.0000, mult(+1)=6; N=13: tr=1.0000, mult(+1)=7; N=14: tr=0.0000, mult(+1)=7; N=15: tr=1.0000, mult(+1)=8; N=16: tr=0.0000, mult(+1)=8` |
| 882 | `e8e5865a` | `Row` | `DST-VIII trace, N = 9..16` | `N=9: tr=1.0000, mult(+1)=5; N=10: tr=0.0000, mult(+1)=5; N=11: tr=1.0000, mult(+1)=6; N=12: tr=0.0000, mult(+1)=6; N=13: tr=1.0000, mult(+1)=7; N=14: tr=0.0000, mult(+1)=7; N=15: tr=1.0000, mult(+1)=8; N=16: tr=0.0000, mult(+1)=8` |


#### P18.C02 Orthonormal DCT-II Values for Standard 8-Point Vectors  (leaves 883..888, 6 leaves)

| ord | key | kind | expression | orthonormal DCT-II X_0..X_7 (6 digits) |
|---:|:---|:---|:---|:---|
| | | | **DCT-II of standard vectors** | |
| 883 | `7d9eebd0` | `Row` | `ramp (0, 1, ..., 7)` | `9.899495, -6.442323, 0.000000, -0.673455, 0.000000, -0.200903, 0.000000, -0.050702` |
| 884 | `9c233976` | `Row` | `step (0,0,0,0,1,1,1,1)` | `1.414214, -1.281458, 0.000000, 0.449988, 0.000000, -0.300672, 0.000000, 0.254898` |
| 885 | `39b9b401` | `Row` | `alternating (+1, -1, ...)` | `0.000000, 0.509796, 0.000000, 0.601345, 0.000000, 0.899976, 0.000000, 2.562915` |
| 886 | `10854490` | `Row` | `impulse at n = 0` | `0.353553, 0.490393, 0.461940, 0.415735, 0.353553, 0.277785, 0.191342, 0.097545` |
| | | | **Rules** | |
| 887 | `3eaabd93` | `Rule` | `DCT-II of the ramp` | `for x_n = n (n = 0..7) the orthonormal DCT-II has X_0 = 7*sqrt(2) = 9.899495 (sqrt(8) times the mean 3.5), vanishing even-index coefficients X_2 = X_4 = X_6 = 0 and decaying odd-index coefficients, from the half-sample symmetry of the ramp about its centre after removing the mean (verified)` |
| 888 | `242e60e1` | `Rule` | `DCT-II of the step` | `for x = (0,0,0,0,1,1,1,1) the orthonormal DCT-II has X_0 = sqrt(2) = 1.414214, and X_2 = X_4 = X_6 = 0 (the step is antisymmetric about its centre after removing the mean, so even-index coefficients vanish); the odd coefficients are those of the ramp-like Gibbs pattern (verified)` |


#### P18.C03 H.264 4 x 4 Worked Example (Verified)  (leaves 889..898, 10 leaves)

| ord | key | kind | expression | integer 4 x 4 block |
|---:|:---|:---|:---|:---|
| | | | **Residual block and its core transform** | |
| 889 | `b5cf94b2` | `Row` | `Residual X row 0` | `[5, 11, 8, 10]` |
| 890 | `b6cf9645` | `Row` | `Residual X row 1` | `[9, 8, 4, 12]` |
| 891 | `b3cf918c` | `Row` | `Residual X row 2` | `[1, 10, 11, 4]` |
| 892 | `b4cf931f` | `Row` | `Residual X row 3` | `[19, 6, 15, 7]` |
| 893 | `11e8d3a0` | `Row` | `Core transform W = C_f*X*C_f^T row 0` | `[140, -1, -6, 7]` |
| 894 | `12e8d533` | `Row` | `Core transform W = C_f*X*C_f^T row 1` | `[-19, -39, 7, -92]` |
| 895 | `13e8d6c6` | `Row` | `Core transform W = C_f*X*C_f^T row 2` | `[22, 17, 8, 31]` |
| 896 | `14e8d859` | `Row` | `Core transform W = C_f*X*C_f^T row 3` | `[-27, -32, -59, -21]` |
| | | | **Rules** | |
| 897 | `73417cba` | `Rule` | `H.264 transform of the worked block` | `W[0,0] = 140 is the sum of the 16 residuals (5 + 11 + 8 + 10 + 9 + 8 + 4 + 12 + 1 + 10 + 11 + 4 + 19 + 6 + 15 + 7 = 140, verified), and the full W is the table above (computed exactly in integers); the first row 140, -1, -6, 7 and second row -19, -39, 7, -92 coincide with the commonly quoted example of the standard textbooks` |
| 898 | `3299bdf9` | `Rule` | `Exact reconstruction of the worked block` | `normalising the rows of C_f by their norms (2, sqrt(10), 2, sqrt(10)) makes the transform orthonormal and the inverse the transpose; applying it to the normalised W reproduces the residual block exactly (maximum error below 1e-9, verified), so all loss in H.264 comes from quantisation, not from the integer transform` |


#### P18.C04 Quantised and Reconstructed JPEG Example Block (Parsed from the Reference Example)  (leaves 899..915, 17 leaves)

| ord | key | kind | expression | quantised coefficients B[j,k] = round(G[j,k]/Q[j,k]) of the worked JPEG example |
|---:|:---|:---|:---|:---|
| | | | **Quantised matrix B** | |
| 899 | `b8b84551` | `Row` | `B row 0` | `[-26, -3, -6, 2, 2, -1, 0, 0]` |
| 900 | `b7b843be` | `Row` | `B row 1` | `[0, -2, -4, 1, 1, 0, 0, 0]` |
| 901 | `b6b8422b` | `Row` | `B row 2` | `[-3, 1, 5, -1, -1, 0, 0, 0]` |
| 902 | `b5b84098` | `Row` | `B row 3` | `[-3, 1, 2, -1, 0, 0, 0, 0]` |
| 903 | `bcb84b9d` | `Row` | `B row 4` | `[1, 0, 0, 0, 0, 0, 0, 0]` |
| 904 | `bbb84a0a` | `Row` | `B row 5` | `[0, 0, 0, 0, 0, 0, 0, 0]` |
| 905 | `bab84877` | `Row` | `B row 6` | `[0, 0, 0, 0, 0, 0, 0, 0]` |
| 906 | `b9b846e4` | `Row` | `B row 7` | `[0, 0, 0, 0, 0, 0, 0, 0]` |
| | | | **Reconstructed block** | |
| 907 | `9083b248` | `Row` | `Reconstructed row 0` | `[62, 65, 57, 60, 72, 63, 60, 82]` |
| 908 | `9183b3db` | `Row` | `Reconstructed row 1` | `[57, 55, 56, 82, 108, 87, 62, 71]` |
| 909 | `9283b56e` | `Row` | `Reconstructed row 2` | `[58, 50, 60, 111, 148, 114, 67, 65]` |
| 910 | `9383b701` | `Row` | `Reconstructed row 3` | `[65, 55, 66, 120, 155, 114, 68, 70]` |
| 911 | `9483b894` | `Row` | `Reconstructed row 4` | `[70, 63, 67, 101, 122, 88, 60, 78]` |
| 912 | `9583ba27` | `Row` | `Reconstructed row 5` | `[71, 71, 64, 70, 80, 62, 56, 81]` |
| 913 | `9683bbba` | `Row` | `Reconstructed row 6` | `[75, 82, 67, 54, 63, 65, 66, 83]` |
| 914 | `9783bd4d` | `Row` | `Reconstructed row 7` | `[81, 94, 75, 54, 68, 81, 81, 87]` |
| | | | **Rules** | |
| 915 | `dba3994e` | `Rule` | `Sparsity of the quantised example` | `the quantised example has 20 nonzero coefficients out of 64 (44 zeros) and every nonzero coefficient has row + column <= 6 (verified from the parsed matrix); the maximum reconstruction error against the original block is 15 grey levels` |


### Part P19 — FALLBACK AND APPROXIMATION METHODS: DCT, DST AND HARTLEY TRANSFORMS  (leaves 916..1027)


#### P19.C01 Diagnosis and Method Selection  (leaves 916..928, 13 leaves)

| ord | key | kind | expression | Method (and why) |
|---:|:---|:---|:---|:---|
| | | | **Choosing a method** | |
| 916 | `0e4ad59f` | `Row` | `Block of N = 8 or 16 with 8-bit data, throughput-limited` | `scaled factorisation (AAN: 5 multiplications, 29 additions, scale factors folded into the quantiser) or the LLM/IJG rotation flow; the integer H.264/HEVC matrices when bit-exact decoding is mandated` |
| 917 | `3f463099` | `Row` | `Power-of-two length N >= 32, double precision, accuracy matters` | `FFT-based algorithms (Makhoul, Wang with DCT-IV by an N/2-point complex FFT): measured relative errors about 3e-16 against 2e-14 for the direct sum and 2e-15 for Lee at N = 256` |
| 918 | `c5d0ac8a` | `Row` | `Length is not a power of two (N = 2**a*3**b*5**c*7**d)` | `mixed-radix FFT-based DCT (Makhoul with a mixed-radix FFT); the Wang recursion needs N even at every level; otherwise Bluestein or Rader-type length-N transforms (T02)` |
| 919 | `f8bf0b72` | `Row` | `Only a few coefficients are needed (zonal, single-frequency tracking)` | `one coefficient by a Clenshaw recurrence (N multiplications, 2N additions each) or the direct sum; the fast transform wins beyond about (2/3)*log2(N) coefficients` |
| 920 | `5f9db010` | `Row` | `Input or output sparse (s nonzero inputs or k significant coefficients)` | `direct partial sums O(s*N) for sparse inputs; sparse FFT of the 4N-point extension for sparse outputs of very large N (O(k*log N) up to logarithmic factors, quoted)` |
| 921 | `ec057417` | `Row` | `Samples are not on the uniform half-sample grid` | `nonuniform DCT through a nonuniform FFT of the symmetric extension (cost O(J + N*log N) with kernel width about log10(1/eps) + 1 per dimension, quoted)` |
| 922 | `9dc7f1a1` | `Row` | `Only a reduced-size or scaled output is needed (thumbnails)` | `DCT-domain truncation: keep the K x K corner and apply a K-point inverse DCT with the K/8 amplitude scale; DC-only decoding is K = 1` |
| 923 | `5ab4c2db` | `Row` | `Geometric operations on DCT-coded images (flip, transpose, rotate by 90 degrees)` | `coefficient sign changes and transposition in the DCT domain, no inverse transform (lossless, as in jpegtran)` |
| 924 | `3de5251f` | `Row` | `Spectral solve with non-periodic boundary conditions` | `DCT (Neumann), DST (Dirichlet), DFT (periodic) per axis; Chebyshev (DCT-I) for smooth non-periodic data when spectral accuracy at the boundaries matters` |
| 925 | `3ccf9ac5` | `Row` | `Multiplier-free or very low power hardware` | `multiplierless approximate DCT (rounded DCT, lifting-based) with the measured coding-gain loss below, together with a retuned quantiser` |
| 926 | `81fa44f6` | `Row` | `Lossless coding (exact integer invertibility required)` | `integer-to-integer transforms from lifting steps (each step exactly invertible whatever the rounding) or the reversible 4 x 4 Walsh-Hadamard lifting of AV1/VP9 lossless mode` |
| | | | **Rules** | |
| 927 | `488f0de2` | `Rule` | `Clenshaw recurrence for one DCT-II coefficient` | `with theta = pi*k/N run b_n = x_n + 2*cos(theta)*b_(n+1) - b_(n+2) for n = N-1 down to 0 (b_N = b_(N+1) = 0); then X_k = sum_n x_n*cos(theta*(n + 1/2)) = (b_0 - b_1)*cos(theta/2) (verified N = 32, k = 0, 1, 5, 17, 31); N multiplications and 2N additions per coefficient, error O(N*eps) because the recurrence is only marginally stable for \|cos(theta)\| < 1` |
| 928 | `0b951ac0` | `Rule` | `Cost crossover for K coefficients` | `K Clenshaw coefficients cost 3*K*N operations (N multiplications + 2N additions each) against (N/2)*log2(N) + (3/2)*N*log2(N) - N + 1 about 2*N*log2(N) operations for the Lee transform, so the recurrence wins for K < (2/3)*log2(N) (N = 64: K <= 3; N = 1024: K <= 6; derived from the instrumented counts)` |


#### P19.C02 Pruned, Partial and Sparse Transforms  (leaves 929..936, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 929 | `528922ec` | `Rule` | `Sparse input by direct partial sums` | `for an input with s nonzero entries the DCT-II is the sum of s scaled cosine columns: X_k = sum_j x_(n_j)*cos(pi*(n_j + 1/2)*k/N), cost s*N multiplications and (s - 1)*N additions with a stored cosine table, cheaper than the fast transform (about 2*N*log2(N) operations) when s < log2(N) (s = 1: N multiplications, 0 additions; verified s = 2, N = 16)` |
| 930 | `2d1e02b9` | `Rule` | `Inverse transform with K nonzero inputs, N = 8` | `the direct column-sum IDCT costs 8*K multiplications and 8*(K - 1) additions, 40 operations at K = 3 which equals the LLM total 11 + 29 = 40, so the direct sum wins for K <= 2 (24 operations at K = 2) and ties at K = 3; with only the DC coefficient (K = 1) the output is the constant X_0/sqrt(8) with no multiplication per sample` |
| 931 | `7e16cb17` | `Rule` | `DC-only blocks` | `a block whose only nonzero coefficient is the DC coefficient reconstructs to the constant G[0,0]/8 in every pixel (orthonormal 8 x 8 DCT; verified), so decoders skip the inverse transform for all-zero-AC blocks (very common at low quality: the first entry of the JPEG example is -415.38/8 = -51.9 before the 128 offset)` |
| 932 | `639cd2c7` | `Rule` | `First-row-only blocks` | `if only the first coefficient row G[0,v] is nonzero the reconstructed block has identical rows: one 1D inverse transform of the row, replicated 8 times and scaled by 1/sqrt(8), instead of 16 1D transforms; the same holds for the first column and the transposed statement (verified); libjpeg-type IDCTs test each column of AC coefficients for zeros and replace its column transform by a copy of the DC term` |
| 933 | `60fa9d3b` | `Rule` | `Pruned outputs by repeated folding` | `X_(2^j*k)(x) = DCT-II_(N/2^j)(fold applied j times)_k with fold(x)_n = x_n + x_(N-1-n): computing only the outputs at multiples of 2^j costs j fold stages (N/2 + N/4 + ... additions) plus a transform of size N/2^j (verified: X_(4k) of a length-16 vector from two folds and a length-4 DCT)` |
| 934 | `638120e5` | `Rule` | `Output pruning of FFT-based transforms` | `when only K of N outputs are needed, pruning the final butterfly stages of a radix-2 FFT gives about N*log2(K) operations (Markel 1971 and Skinner 1976 for the DFT; Sreenivas-Rao 1979 for combined input and output pruning of the DFT; the transform-decomposition method of Sorensen and Burrus 1993 generalises to input and output subsets); the DCT-II as a pruned 4N-point FFT is in the interleaved-extension part (quoted from the literature, not re-derived)` |
| 935 | `8d6589b1` | `Rule` | `Sparse spectra of the 4N-point extension` | `if X has k nonzero entries X_(m_1), ..., X_(m_k) then the 4N-point DFT of the zero-interleaved even extension has exactly 4*k nonzero bins (bins m, -m, 2N - m, 2N + m with Y[j + 2N] = -Y[j] and Y[-j] = Y[j]; the DC term contributes 2 bins) (verified for a 3-sparse X, N = 16), so sparse-FFT algorithms of Hassanieh-Indyk-Katabi-Price type recover a k-sparse DCT in O(k*log N) up to log factors (the sparse-FFT complexity is quoted)` |
| 936 | `dba12bed` | `Rule` | `Compressed sensing with partial DCT matrices` | `an s-sparse coefficient vector of the orthonormal DCT can be recovered from m randomly chosen samples (rows of the inverse DCT) by l1 minimisation when m is of order s*polylog(N) (restricted-isometry results for bounded orthonormal systems, Candes-Tao 2006, Rudelson-Vershynin 2008; quoted); the sensing matrix is applied with fast transforms in O(N log N)` |


#### P19.C03 Approximate and Multiplierless 8-Point DCTs (Measured)  (leaves 937..959, 23 leaves)

| ord | key | kind | expression | rounded DCT matrix T_R = round(2*T_8) (Cintra-Bayer 2011): orthogonal rows with entries in {-1, 0, 1} |
|---:|:---|:---|:---|:---|
| | | | **Rounded DCT matrix** | |
| 937 | `f263188a` | `Row` | `T_R row 0` | `[1, 1, 1, 1, 1, 1, 1, 1]` |
| 938 | `f3631a1d` | `Row` | `T_R row 1` | `[1, 1, 1, 0, 0, -1, -1, -1]` |
| 939 | `f0631564` | `Row` | `T_R row 2` | `[1, 0, 0, -1, -1, 0, 0, 1]` |
| 940 | `f16316f7` | `Row` | `T_R row 3` | `[1, 0, -1, -1, 1, 1, 0, -1]` |
| 941 | `ee63123e` | `Row` | `T_R row 4` | `[1, -1, -1, 1, 1, -1, -1, 1]` |
| 942 | `ef6313d1` | `Row` | `T_R row 5` | `[1, -1, 0, 1, -1, 0, 1, -1]` |
| 943 | `ec630f18` | `Row` | `T_R row 6` | `[0, -1, 1, 0, 0, 1, -1, 0]` |
| 944 | `ed6310ab` | `Row` | `T_R row 7` | `[0, -1, 1, -1, 1, -1, 1, 0]` |
| | | | **Rules** | |
| 945 | `620caf26` | `Rule` | `Orthogonality of the rounded DCT` | `T_R*T_R^T = diag(8, 6, 4, 6, 8, 6, 4, 6) exactly (verified), so the orthonormal approximation is S*T_R with S = diag(1/(2*sqrt(2)), 1/sqrt(6), 1/2, 1/sqrt(6), 1/(2*sqrt(2)), 1/sqrt(6), 1/2, 1/sqrt(6)); the diagonal scaling is absorbed in the quantiser, X_approx[u,v] = s_u*s_v*(T_R x T_R^T)[u,v], so the transform itself uses only additions` |
| 946 | `4086bc7e` | `Rule` | `Signed DCT (SDCT, Haweel 2001)` | `T_S = sign(T_8) has only entries +-1 and rows of squared norm 8 but is not orthogonal: the largest off-diagonal entry of T_S*T_S^T is 4 (measured); the transform needs no multiplications, at a measurable loss in coding gain (table below)` |
| 947 | `221b1a23` | `Rule` | `Ranking of the measured approximations` | `at rho = 0.95 the HEVC matrix loses only 0.001 dB against the exact DCT, the H.264 8 x 8 matrix 0.043 dB, the rounded DCT 0.64 dB and the signed DCT 1.04 dB (differences of the table above), consistent with the integer matrices being close to the DCT and the multiplierless 0, +-1 matrices trading roughly 0.6 to 1 dB for removing all multiplications` |
| 948 | `02da6fd7` | `Rule` | `Addition counts of the rounded DCT` | `with the first-stage fold (8 additions) and the even/odd structure of T_R the matrix-vector product needs 24 additions without further factorisation (measured from the nonzero pattern); the published fast factorisation of the rounded DCT uses 22 additions and no multiplications or shifts (Cintra and Bayer, quoted)` |
| 949 | `3bd3b1ea` | `Rule` | `Pruned and orthogonal approximations in the literature (arXiv abstracts read)` | `a multiplierless pruned 8-point DCT approximation with only 10 additions embedded in HEVC reference software (clock speed 288 MHz at 1.1 V supply in 45 nm CMOS after place and route, 8 x 8 block rate 36 MHz), an orthogonal multiplierless 16-point approximation with 44 additions (no multiplications and no shifts) and another orthogonal 16-point approximation with 60 additions with VLSI realisation, and a parametrised class from the Feig-Winograd factorisation solved by multicriteria optimisation (all numbers as stated in the cited abstracts)` |
| 950 | `7690acf4` | `Rule` | `Multidimensional approximation by Kronecker structure` | `a multiplierless 1D approximation T_A extends to a 2D or 3D approximation by the Kronecker product T_A kron T_A (kron T_A) with the diagonal scaling again absorbed in the quantiser; the arithmetic cost of an N**d array is d*N**(d-1) 1D passes, and low-complexity 8 x 8 x 8 approximations for video coding are reported in arXiv (assessed by PSNR and SSIM)` |
| 951 | `a1f6bade` | `Rule` | `Error measures for approximate transforms` | `standard figures of merit: coding gain G_TC of the AR(1) model, unified coding gain C_g (for non-orthogonal transforms includes the synthesis norms), transform coding efficiency eta = sum_k \|R_kk\|/sum_(k,l) \|R_kl\| of the transformed covariance R, Frobenius distance \|\|T_A - T\|\|_F and mean-square error against the exact DCT; for orthonormalised approximations the coding gain never exceeds the KLT value and loses against the DCT as in the table above` |
| 952 | `e67763e4` | `Rule` | `Transform coding efficiency of the compared transforms` | `at rho = 0.95, N = 8 eta = 0.9399 for the exact DCT, 0.9382 for the HEVC matrix, 0.8743 for the rounded DCT, 0.8262 for the signed DCT (row-normalised matrices; eta = 1 for the KLT)` |
| | | | **Measured quality of approximate transforms** | |
| 953 | `b246d1e4` | `Row` | `Exact DCT-II` | `coding gain 8.8259 dB, distance 0.0000` |
| 954 | `f42b3838` | `Row` | `HEVC T_8 (integer, rows normalised)` | `coding gain 8.8248 dB, distance 0.0250` |
| 955 | `fc5bb991` | `Row` | `H.264 8 x 8 integer (rows normalised)` | `coding gain 8.7833 dB, distance 0.1516` |
| 956 | `c2a2ee4d` | `Row` | `Rounded DCT T_R (orthonormalised)` | `coding gain 8.1827 dB, distance 0.7558` |
| 957 | `92ead4a6` | `Row` | `Signed DCT T_S (rows normalised, not orthogonal)` | `coding gain 7.7905 dB, distance 1.0274` |
| 958 | `63f69b66` | `Row` | `Walsh-Hadamard (natural order, orthonormal)` | `coding gain 7.9461 dB (row order is irrelevant for the gain; the matrix is not a DCT approximation in frequency order)` |
| 959 | `96f802b2` | `Row` | `KLT of the AR(1) block (reference)` | `coding gain 8.8462 dB` |


#### P19.C04 Lifting-Based Integer-to-Integer Transforms and Their Exact Invertibility  (leaves 960..963, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 960 | `93aacf14` | `Rule` | `Rotation by three lifting steps` | `the plane rotation R(theta) = [[cos t, -sin t],[sin t, cos t]] factors exactly as R = [[1, p],[0, 1]]*[[1, 0],[q, 1]]*[[1, p],[0, 1]] with p = (cos t - 1)/sin t = -tan(t/2) and q = sin t (determinant 1; verified for t = pi/8, 3*pi/16), so a rotation of integers can be done with three steps u += round(p*v), v += round(q*u), u += round(p*v)` |
| 961 | `ab0280ae` | `Rule` | `Exact invertibility of lifting with rounding` | `each lifting step adds a function of the other coordinate, so it is inverted by subtracting the same rounded function in the reverse order: u += round(p*v), v += round(q*u), u += round(p*v) is undone by u -= round(p*v), v -= round(q*u), u -= round(p*v) for any rounding rule and any real p, q (tested on 2000 random integer pairs and three angles); the forward map is a bijection of Z**2 approximating the rotation to within about 1.5 in each coordinate` |
| 962 | `bbfbaa33` | `Rule` | `Integer-to-integer 4-point transform from S-transform and lifting rotation` | `butterflies x_n -+ x_(3-n) are replaced by the S-transform (d = a - b, s = b + floor(d/2)), exactly invertible by b = s - floor(d/2), a = d + b; the odd-part rotation of the 4-point DCT-II by 3*pi/8 is a three-step lifting; the composite is a bijection of Z**4 approximating the scaled DCT-II (Liang-Tran 2001 binDCT, Abhayaratne IntDCT; invertibility verified on random integers, the transform is not orthogonal because of the floors)` |
| 963 | `69feb249` | `Rule` | `Reversible 4 x 4 Walsh-Hadamard lifting (lossless AV1/VP9 style)` | `each 2-point Hadamard butterfly of the 4-point WHT is realised by the S-transform lifting pair (d = a - b, s = b + floor(d/2)) so that the forward and inverse are exact bijections on Z**4 and, applied along rows and columns, on 4 x 4 blocks; the coefficients only approximate the orthonormal Hadamard coefficients, and the lossless mode uses no quantisation (lifting realisation quoted from the codec descriptions)` |


#### P19.C05 Nonuniform DCT and NUFFT-Based Evaluation  (leaves 964..971, 8 leaves)

| ord | key | kind | expression | condition number of the nonuniform DCT-II matrix [cos(pi*k*x_j)]_(k,j) (measured) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 964 | `15929e54` | `Rule` | `Nonuniform DCT-II and DCT-III` | `for arbitrary nodes x_j in [0, 1) the nonuniform DCT-II (adjoint form) is X_k = sum_(j=1..J) c_j*cos(pi*k*x_j), k = 0..N-1, and the nonuniform DCT-III (evaluation form) is f(x_j) = sum_(k=0..N-1) a_k*cos(pi*k*x_j); on the half-sample grid x_j = (j + 1/2)/N they reduce to the DCT-II and DCT-III of the first parts (verified N = 8)` |
| 965 | `61a00eeb` | `Rule` | `NUDCT as a type-1 NUFFT with doubled nodes` | `X_k = sum_j c_j*cos(pi*k*x_j) = (1/2)*sum over the 2J nodes {+x_j, -x_j} with weights c_j of exp(i*pi*k*node) = Re of a type-1 nonuniform FFT with nodes +-x_j, so one real-weight NUFFT of size 2J (or its half-spectrum) evaluates all N coefficients; the NUDCT-III is the transposed (type-2) operation (verified N = 8, J = 5, exact algebraic identity)` |
| 966 | `208ba33c` | `Rule` | `NUFFT cost and accuracy model` | `a NUFFT with upsampling factor sigma = 2 and an exponential-of-semicircle spreading kernel of width w = ceil(log10(1/eps)) + 1 reaches relative tolerance eps at cost O(w*J + sigma*N*log(sigma*N)) per dimension (Barnett-Magland-af Klinteberg 2019, the FINUFFT design; quoted): w = 7 for eps = 1e-6 and w = 16 for eps = 1e-15` |
| 967 | `632d7ad7` | `Rule` | `Library support` | `the NFFT3 library of Potts, Steidl, Tasche and Keiner provides nonequispaced fast cosine and sine transforms (NFCT, NFST) built on the same spreading/FFT idea (quoted); the DCT of Chebyshev-type nonuniform nodes can also be evaluated by barycentric Chebyshev interpolation` |
| 968 | `d5db274d` | `Rule` | `Conditioning of nonuniform DCT matrices` | `the unjittered half-sample grid gives the DCT-II matrix with condition number exactly sqrt(2) (one basis vector of norm sqrt(N), the others sqrt(N/2); verified) and the condition number grows with the jitter (table), reflecting the Beurling-type requirement of a bounded maximal gap; the inverse NUDCT is therefore computed by weighted conjugate gradients on the normal equations with density-compensation weights` |
| | | | **Conditioning of nonuniform DCT matrices** | |
| 969 | `30065a04` | `Row` | `half-sample grid with jitter +-0 of the spacing` | `cond = 1.4142` |
| 970 | `7d01f820` | `Row` | `half-sample grid with jitter +-0.2 of the spacing` | `cond = 2.2867` |
| 971 | `9fbc17ce` | `Row` | `half-sample grid with jitter +-0.4 of the spacing` | `cond = 3.7083` |


#### P19.C06 DCT-Domain Processing Without a Full Inverse Transform  (leaves 972..978, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 972 | `c3fa833e` | `Rule` | `Horizontal and vertical flip in the DCT domain` | `for the 2D orthonormal DCT-II G of a block, the horizontally mirrored block has coefficients (-1)**v*G[u,v] and the vertically mirrored block (-1)**u*G[u,v]: sign changes of the odd columns or rows, from the reversal property of the 1D DCT-II (verified on a random 8 x 8 block)` |
| 973 | `57bb4558` | `Rule` | `Transpose and 90-degree rotation in the DCT domain` | `the transposed block has coefficient matrix G^T (G[v,u] at (u,v)), the clockwise 90-degree rotation (transpose followed by a horizontal flip) has coefficients (-1)**v*G[v,u]; with these identities lossless JPEG transformations (jpegtran) permute and sign-change quantised coefficients and rearrange blocks, with no inverse DCT and no re-quantisation (verified on a random block)` |
| 974 | `583c6e98` | `Rule` | `Brightness and contrast in the DCT domain` | `adding a constant c to all pixels of a block changes only the DC coefficient, G[0,0] += 8*c (orthonormal 8 x 8; verified), and scaling the block by alpha scales all coefficients by alpha; both operate on the quantised data by changing the DC quantised value by round(8*c/Q[0,0]) (the quantisation error is the usual one)` |
| 975 | `656e2fe9` | `Rule` | `DCT-domain downsampling versus box filtering` | `the K = 4 DCT truncation (K/8 scaling, 4-point inverse) reproduces constants exactly but differs from 2 x 2 box averaging on textured blocks because it is a sharper (brick-wall in the cosine domain) low-pass: on a random uniform block with values in [-128, 127] the maximum difference between the two 4 x 4 results was 51.634 (measured, seed fixed)` |
| 976 | `3f14404b` | `Rule` | `Requantisation of quantised coefficients` | `if Q2 = m*Q1 with integer m then round(B1/m) with B1 = round(G/Q1) differs from the direct round(G/Q2) for some G because of double rounding: for m = 2 and G uniform on a wide range the two disagree for 24.9 percent of the coefficients (simulation, 200000 samples, fixed seed); transcoding therefore accumulates generation loss` |
| 977 | `819adc84` | `Rule` | `Motion compensation in the DCT domain` | `the DCT of a block shifted by an integer number of pixels is obtained from the DCT coefficients of up to four neighbouring blocks by left and right multiplication with precomputed DCT-domain shift matrices (Chang-Messerschmitt 1992/1995, quoted), avoiding the inverse transform at the cost of dense 8 x 8 matrix products` |
| 978 | `e2bcea61` | `Rule` | `DCT-domain filtering by symmetric kernels` | `a symmetric FIR applied with mirrored boundaries multiplies the coefficient X_k by H(pi*k/N) (symmetric-convolution theorem of the filtering part, verified for all 16 types); the response H is computed once per filter and coefficient row` |


#### P19.C07 Rank-Structured Inputs, Updates and Structured Solves  (leaves 979..982, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 979 | `cdfcf55c` | `Rule` | `DCT of a rank-one array` | `for x*y^T the 2D DCT is (T*x)*(T*y)^T: two 1D transforms of length N and an outer product instead of 2N 1D transforms, and a rank-r array costs 2*r 1D transforms (verified for a random 8 x 8 outer product); low-rank image patches and separable filters benefit directly` |
| 980 | `d1d0e99f` | `Rule` | `Single-sample update` | `if x_n changes by delta the DCT-II coefficients change by delta*cos(pi*(n + 1/2)*k/N): an O(N) update (N multiplications, N additions) instead of O(N log N); the same for every transform type and the orthonormal scalings (verified N = 16)` |
| 981 | `89edcd8f` | `Rule` | `DCT-algebra preconditioner (measured)` | `conjugate gradients for A*x = b with A the 64 x 64 AR(1) covariance (rho = 0.9) plus 0.05*I reaches the relative residual 1e-10 in 45 iterations unpreconditioned and 9 with the cosine-algebra preconditioner T^T*diag(T*A*T^T)*T applied by two fast transforms per iteration (measured with the pure-python implementation)` |
| 982 | `51f43938` | `Rule` | `Reflexive-boundary deconvolution as a diagonal solve` | `with a symmetric blur h, mirrored (Neumann) boundaries and the DCT-II, the blur matrix is T^T*diag(H(pi*k/N))*T and inverse filtering, Tikhonov and Wiener filters are pointwise operations on DCT coefficients, cost O(N log N) per axis; for non-symmetric PSF the matrix leaves the DCT algebra and the DCT-diagonalised matrix is used as a preconditioner for conjugate gradients (Ng-Chan-Tang 1999, quoted)` |


#### P19.C08 Learned and Adaptive Transforms with Invertibility Proofs  (leaves 983..990, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 983 | `766dec56` | `Rule` | `Givens parametrisation` | `Q = product over the N*(N-1)/2 index pairs (i, j) of plane rotations G_(ij)(theta_ij) is orthogonal for any angles, hence the learned transform T = Q is exactly invertible with inverse Q^T (verified N = 6, 15 angles); the DCT itself has such a factorisation, and gradient-based training of the angles keeps the transform orthogonal by construction` |
| 984 | `8309ced9` | `Rule` | `Cayley parametrisation` | `for any skew-symmetric A the matrix Q = (I - A)*(I + A)**(-1) is orthogonal with det +1, and I + A is always invertible because the eigenvalues of A are purely imaginary so 1 + i*lambda != 0 (proof: Q*Q^T = (I - A)(I + A)^(-1)(I - A)^(-1)... = I since (I + A) and (I - A) commute; verified on a random 5 x 5 skew matrix to 1e-10); it parametrises all orthogonal matrices without eigenvalue -1 with N*(N-1)/2 free parameters` |
| 985 | `1f4c4085` | `Rule` | `Householder products` | `H = I - 2*v*v^T/(v^T*v) is symmetric orthogonal with H*H = I (a reflection, det -1); a product of k <= N reflections gives any orthogonal matrix and costs O(N*k) per application instead of O(N**2) (verified N = 6); low-rank structured transforms keep k small` |
| 986 | `46caa940` | `Rule` | `KLT estimated from data` | `the sample covariance C of training blocks is symmetric positive semi-definite so C = V*diag(lambda)*V^T with orthogonal V (spectral theorem); the learned transform V^T is exactly invertible, optimal for the training covariance in the coding-gain sense (Huang-Schultheiss), unique up to signs and rotations within repeated eigenvalues, and its estimation error shrinks like O(1/sqrt(M)) in the number M of blocks; mode-dependent and rate-distortion-optimised variants train one V per prediction mode or per pattern class and signal the class` |
| 987 | `be02d28f` | `Rule` | `Affine coupling layers` | `y_1 = x_1, y_2 = x_2*exp(s(x_1)) + t(x_1) with arbitrary neural functions s, t is exactly invertible, x_2 = (y_2 - t(y_1))*exp(-s(y_1)), with log-determinant sum_i s_i(x_1) (RealNVP/Glow): invertibility holds for any s, t, no restriction on the networks; verified with a random tanh network, reconstruction error below 1e-12` |
| 988 | `d2b7c68b` | `Rule` | `Residual layers and fixed-point inversion` | `y = x + g(x) with Lip(g) < 1 is invertible (Banach fixed-point: x_(m+1) = y - g(x_m) converges geometrically with rate Lip(g), here g(x) = 0.5*tanh(Ax) with \|\|A\|\| <= 1.3 gives Lip <= 0.65), the inverse needing about log(1/eps)/log(1/Lip) iterations (Behrmann et al. 2019, i-ResNet; verified: the iteration converged in 32 steps to 1e-13)` |
| 989 | `5e3bab75` | `Rule` | `Why orthogonal parametrisations beat generic invertible ones for transform coding` | `the quantisation noise energy is preserved by an orthogonal transform (Parseval) so rate-distortion analysis (reverse water-filling) applies unchanged to the learned transform; coupling and residual layers are invertible but not isometric, so distortion in the code domain does not equal distortion in the signal domain and the entropy model must absorb the Jacobian determinant` |
| 990 | `63dc02e5` | `Rule` | `Fixed DCT layers in neural networks` | `a DCT-II layer is an orthogonal linear layer with O(N log N) cost and no trainable parameters; it has been used for efficient self-attention (DCT-Former) and for sparse cosine parametrisations of policy networks, see the arXiv papers read for this catalog (titles and abstracts); orthogonality keeps the layer exactly invertible and norm preserving` |


#### P19.C09 Certification, Error Control and Fixed-Point Word Length  (leaves 991..1001, 11 leaves)

| ord | key | kind | expression | orthogonality defect max\|M*M^T - I\| and maximum entry error against the exact DCT (constants rounded to F fractional bits, exact arithmetic otherwise; measured) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 991 | `9f4fc13f` | `Rule` | `Residual checks` | `accept an implementation of a transform T only after (i) orthogonality \|\|T*T^T - I\|\|_max <= c*N*u on unit vectors, (ii) Parseval \|sum x**2 - sum X**2\|/sum x**2 <= c*N*u on random inputs, (iii) round trip \|\|T^T*T*x - x\|\|/\|\|x\|\| <= c*N*u and (iv) agreement with the direct O(N**2) sum on a few inputs; these four tests catch wrong twiddles, wrong reordering, normalisation and sign errors (the tests used throughout this catalog)` |
| 992 | `a616f644` | `Rule` | `Two-method comparison` | `comparing the FFT-based algorithm with the direct sum on 5 random inputs gave relative L2 differences of at most 2.2e-14 (N = 256) while the FFT-based result itself is accurate to 4e-16 (50-digit reference); the difference of two methods is dominated by the less accurate one, so the direct sum with a table of exactly reduced angles (index mod 4N) should be used as the reference` |
| 993 | `eccaaea7` | `Rule` | `Worst-case magnitude growth of the 8-point orthonormal DCT` | `the output magnitude is bounded by the L1 norm of the row times the input sup-norm; the row L1 norms are 2.8284, 2.5629, 2.6131, 2.5629, 2.8284, 2.5629, 2.6131, 2.5629, so the DC output is at most sqrt(8) = 2.828 times the input sup norm and every other output at most 2.8284 times it (the 2D DCT: at most the product of two such factors, 8 for the DC), hence B-bit inputs need B + 2 bits in 1D and B + 3 in 2D for the DC term (verified)` |
| 994 | `1576d089` | `Rule` | `Constant precision rule` | `each additional fractional bit of the multiplier constants roughly halves the orthogonality defect and entry error (defect 1.4e-2 at F = 6, 3.6e-3 at F = 8, 9.0e-5 at F = 13, 4.7e-6 at F = 16 in the measurement above); the IJG choice F = 13 gives a defect below 1e-4, comfortably inside the IEEE 1180 accuracy limits for 8-bit data` |
| 995 | `5955f597` | `Rule` | `Interval-arithmetic certification` | `replacing each real operation of the algorithm by interval arithmetic with outward rounding yields guaranteed enclosures of every output for given input intervals; the width grows like O(N*u) for the direct matrix product and O(u*log2 N) per output for the FFT-based algorithms (error models above), so tight certificates are possible for N up to the thousands (standard validated-numerics statement, not run here)` |
| 996 | `892710f6` | `Rule` | `Pointers to sibling and continuous catalogs` | `FFT algorithms, pruning and NUFFT details are catalogued in T02 (fft-algorithms.md); the nD DFT, polynomial transforms and FFT-based solvers in T03 (fftnd-transforms.md); Walsh-Hadamard in T07; number-theoretic transforms in T10; the continuous cosine, sine and Hartley transforms are in the Fourier catalog (transforms/fourier/fourier-transforms.md); polynomial and rational approximation of smooth functions by Chebyshev series (the DCT-I route) in the functional-approx catalog (math/functional-approx/functional-approx.md)` |
| | | | **Constant precision versus orthogonality defect** | |
| 997 | `62b3af0e` | `Row` | `F = 6` | `defect 1.41e-02, entry error 6.79e-03` |
| 998 | `5cb3a59c` | `Row` | `F = 8` | `defect 3.62e-03, entry error 8.70e-04` |
| 999 | `10e44dd5` | `Row` | `F = 10` | `defect 1.24e-03, entry error 4.59e-04` |
| 1000 | `0de4491c` | `Row` | `F = 13` | `defect 8.96e-05, entry error 5.04e-05` |
| 1001 | `0ae44463` | `Row` | `F = 16` | `defect 4.65e-06, entry error 1.84e-06` |


#### P19.C10 Adaptive Chebyshev (DCT-I) Approximation of Smooth, Rough and Singular Functions  (leaves 1002..1009, 8 leaves)

| ord | key | kind | expression | maximum interpolation error of the degree-N Chebyshev interpolant at the N + 1 Lobatto points (values to coefficients by the DCT-I; error measured at 998 points) |
|---:|:---|:---|:---|:---|
| | | | **Chebyshev interpolation error versus degree N = 4, 8, 12, 16, 24, 32, 64** | |
| 1002 | `8a692b23` | `Row` | `exp(x) (entire)` | `N = 4: 1.07e-03; N = 8: 2.20e-08; N = 12: 7.95e-14; N = 16: 1.61e-15; N = 24: 4.44e-15; N = 32: 5.33e-15; N = 64: 9.77e-15` |
| 1003 | `357fb08c` | `Row` | `1/(1 + 25*x**2) (Runge, poles at +-i/5)` | `N = 4: 4.60e-01; N = 8: 2.05e-01; N = 12: 8.44e-02; N = 16: 3.67e-02; N = 24: 8.16e-03; N = 32: 1.62e-03; N = 64: 2.87e-06` |
| 1004 | `6795baaf` | `Row` | `abs(x) (kink at 0)` | `N = 4: 1.42e-01; N = 8: 7.37e-02; N = 12: 4.95e-02; N = 16: 3.72e-02; N = 24: 2.48e-02; N = 32: 1.86e-02; N = 64: 9.32e-03` |
| | | | **Rules** | |
| 1005 | `a0cb2290` | `Rule` | `Geometric convergence rate for the Runge function` | `the Bernstein ellipse of 1/(1 + 25*x**2) is bounded by the poles at +-i/5, rho = 1/5 + sqrt(1 + 1/25) = 1.219804, so the error decays like rho**(-N); the measured ratio of the errors at N = 32 and N = 64 is 564.8 against the prediction rho**32 = 577.1 (agreement within 10 percent; interpolation at Chebyshev points is stable, unlike equispaced interpolation)` |
| 1006 | `930ae898` | `Rule` | `Algebraic rate for a kink` | `the interpolation error of abs(x) decays like 0.6/N (measured: N*error = 0.596 at N = 64), i.e. only first order: the DCT-I coefficients decay like 1/k**2 and truncation or interpolation cannot beat the singularity; splitting the interval at the kink (piecewise Chebyshev) restores geometric convergence` |
| 1007 | `acc108d7` | `Rule` | `Round-off plateau` | `for exp(x) the error reaches 8e-14 at N = 12 and then stagnates near 1e-15 to 1e-14 (N = 16 to 64) at the level of the accumulated rounding error of the DCT-I and of evaluating the series, so coefficients below about 10*eps*max\|a_k\| are noise; the plateau is the signature used to stop degree doubling` |
| 1008 | `a9792896` | `Rule` | `Adaptive degree selection by coefficient tails` | `compute the DCT-I coefficients at N = 4, 8, 16, ... (each doubling reuses the previous samples at the even indices since the Lobatto grids are nested) and stop at the first N whose last three coefficients are below tol*max\|a_k\| (Chebfun-style plateau test, Aurentz-Trefethen 2017 for the robust variant): exp(x) with tol = 1e-13 stops at N = 16 (tail ratio 6.8e-16), giving the degree-16 interpolant to full double accuracy; the doubling costs at most twice the final DCT-I, O(N log N)` |
| 1009 | `775662b3` | `Rule` | `Clenshaw-Curtis accuracy for exp(x)` | `integral(-1..1) exp(x) dx = e - 1/e = 2.3504023873 is reproduced by the (N + 1)-point Clenshaw-Curtis rule with errors 2.7e-05 (N = 4), 2.0e-11 (N = 8), 1.0e-17 (N = 12) (measured), i.e. geometric convergence for analytic integrands at the Gauss-like rate in practice even though the degree of exactness is N instead of 2N + 1 (Trefethen 2008)` |


#### P19.C11 Randomised Sketching with Subsampled DCTs (SRDCT)  (leaves 1010..1014, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1010 | `f64891ea` | `Rule` | `Subsampled randomised DCT sketch` | `Omega = sqrt(N/m)*R*T*D with T the orthonormal DCT-II, D a diagonal matrix of independent random signs and R the restriction to m rows chosen uniformly at random without replacement; applying Omega to a vector costs O(N log N) independent of m, a randomised Johnson-Lindenstrauss-type map used in fast JL transforms (Ailon-Chazelle 2006) and randomised low-rank algorithms with structured test matrices (Halko-Martinsson-Tropp 2011); quoted constructions` |
| 1011 | `37c67dbb` | `Rule` | `Unbiasedness of the sketch` | `E\|\|Omega*x\|\|**2 = \|\|x\|\|**2 for every fixed x, because E[(N/m)*sum over the sampled rows of y_k**2] = \|\|y\|\|**2 with y = T*D*x and \|\|y\|\| = \|\|x\|\| (T and D orthogonal); the variance, not the mean, is the issue and it depends on how flat \|y_k\| is` |
| 1012 | `241fefb6` | `Rule` | `Role of the random signs` | `for x = (1, ..., 1) with N = 128 and m = 32 the squared-norm ratio of the unsigned subsampled DCT is highly variable (the constant vector has all energy in the DC coefficient: the ratio is N/m = 4 with probability m/N and 0 otherwise, measured standard deviation 1.833 over 300 draws) whereas with the random signs D it concentrates (mean 1.003, standard deviation 0.219; measured); the sign flips spread the energy over all coefficients so that every row sample carries about the same energy` |
| 1013 | `0019f46b` | `Rule` | `Subspace embedding size` | `for a k-dimensional subspace the SRDCT (like the SRFT) acts as a (1 +- eps) subspace embedding with high probability when m is of order eps**(-2)*(k + log N)*log k up to constants and logarithmic factors (Tropp 2011, Improved analysis of the subsampled randomised Hadamard transform; the DCT and DFT versions have the same form; quoted)` |
| 1014 | `66c77691` | `Rule` | `Row-subsampled orthonormal matrices have unit norm` | `if A consists of m rows of the orthonormal DCT then A*A^T = I_m, so \|\|A\|\|_2 = 1 and the Lipschitz constant of the gradient of 0.5*\|\|y - A*c\|\|**2 is 1 (verified N = 32, m = 8); consequently iterative soft-thresholding with step size 1 converges for every partial-DCT compressed-sensing problem without line search` |


#### P19.C12 Thresholding in the DCT Domain - Closed Forms and Partial-Sensing Iterations  (leaves 1015..1018, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1015 | `46eb0e1b` | `Rule` | `Orthonormal denoising has a closed form` | `the minimiser of 0.5*\|\|y - T^T*c\|\|**2 + lambda*\|\|c\|\|_1 for an orthonormal DCT matrix T is c = soft(T*y, lambda) componentwise with soft(t, lambda) = sign(t)*max(\|t\| - lambda, 0): one transform, one pointwise threshold, one inverse transform (the problem separates because \|\|y - T^T*c\|\| = \|\|T*y - c\|\|; verified: no random perturbation of c lowers the objective, N = 8, lambda = 0.25)` |
| 1016 | `bb465e14` | `Rule` | `Best k-term approximation` | `among all choices of k DCT coefficients the k of largest magnitude minimise the squared reconstruction error, which equals the energy of the discarded coefficients (Parseval; verified N = 16, k = 5); hard thresholding at tau keeps \|X_k\| > tau and is the l0-penalised minimiser, soft thresholding the l1-penalised one` |
| 1017 | `69403039` | `Rule` | `ISTA for partial-DCT measurements` | `for y = R*T^T*c + noise with R selecting m of N rows the iteration c <- soft(c + A^T*(y - A*c), lambda) with A = R*T^T converges at the rate O(1/iteration) for the lasso objective (step size 1 because \|\|A\|\| = 1; accelerated FISTA O(1/iteration**2); Beck-Teboulle 2009), each iteration costing two fast DCTs: this is the fallback when the signal is compressible in a DCT frame but sampled below the Nyquist rate (quoted convergence rates)` |
| 1018 | `3908bc7e` | `Rule` | `Fast estimation of the active set` | `ranking the \|X_k\| of one full DCT gives the exact best k-term support for orthonormal bases at cost O(N log N + N log k) with a partial sort; for redundant dictionaries (overcomplete DCT with oversampling factor 2 to 4) matching pursuit with the fast DCT as correlator costs O(N log N) per atom (quoted)` |


#### P19.C13 Distributed-Arithmetic (ROM-Based) Evaluation  (leaves 1019..1022, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1019 | `24f2bd7a` | `Rule` | `Distributed arithmetic for the odd part of the 8-point DCT` | `with the odd differences d_n = x_n - x_(7-n) (n = 0..3, B-bit two's complement) each odd output F_k = sum_n d_n*cos((2n+1)*k*pi/16) is the bit-serial sum F_k = sum_(b=0..B-2) 2**b*ROM_k[bit_b of all four d] - 2**(B-1)*ROM_k[sign bits] with a 16-word ROM_k[a] = sum_n a_n*cos(...) per output: 4 ROMs of 16 words, B shift-add cycles, no multiplier (verified exactly for B = 9 and random inputs)` |
| 1020 | `d79f6d52` | `Rule` | `ROM halving by offset-binary coding` | `ROM_k[a] + ROM_k[~a] = sum_n cos(...) for every address a (each coefficient appears exactly once on either side), so offset-binary distributed arithmetic stores only half of the words (8 per output for 4 inputs) and recovers the other half by subtraction (verified for the four odd-part ROMs)` |
| 1021 | `42ebe6ef` | `Rule` | `Accuracy and word length of ROM-based DCT` | `if the ROM words are rounded to F fractional bits (half-ulp error 2**(-F-1) each) the output error is at most (2**B - 1)*2**(-F-1) < 2**(B-F-1), so F = 12 and B = 9 give an error below 2**(-4) before the final rounding; the orthogonality defect of the effective transform behaves like the constant-precision table of the certification chapter` |
| 1022 | `43d5258b` | `Rule` | `Multiplierless alternatives` | `canonical-signed-digit (CSD) recoding of the 12-bit constants (typically 2 to 4 nonzero digits per constant) replaces each multiplier by 2 to 3 shift-adds, CORDIC replaces plane rotations by iterations of shifts and adds with a constant gain, and lifting (above) gives exact invertibility; quoted standard VLSI design options` |


#### P19.C14 Quantisation Search and Entropy-Coding-Aware Methods (Quoted)  (leaves 1023..1027, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1023 | `41ef0800` | `Rule` | `Rate-distortion optimised quantisation (RDOQ)` | `instead of rounding each coefficient to the nearest level, choose per coefficient among a few candidate levels (the rounded value, one smaller magnitude, and zero) to minimise J = D + lambda*R with R from the current entropy-coder state; in HEVC lambda is tied to QP by lambda = c*2**((QP - 12)/3) (c about 0.57 for intra), and a trellis or greedy search in scan order approximates the optimum (quoted from the codec literature)` |
| 1024 | `1e79243f` | `Rule` | `Sign data hiding` | `HEVC hides the sign of the first nonzero coefficient of each coefficient group of 16 in the parity of the sum of the magnitudes of the group when the distance between the first and last nonzero position is at least 4; the encoder adjusts one level by +-1 when the parity disagrees, saving one sign bit per group at a lower distortion cost than the bit is worth (quoted)` |
| 1025 | `34e44542` | `Rule` | `Dependent (trellis-coded) quantisation` | `VVC uses two scalar quantisers Q0 (even multiples of the step) and Q1 (odd multiples and zero) whose use is selected by a four-state machine driven by the parities of the preceding levels in the scan; the encoder searches the best level sequence with the Viterbi algorithm, giving a modest rate saving at equal quality (quoted)` |
| 1026 | `4f5f6c29` | `Rule` | `Adaptive transform-size selection` | `HEVC and later codecs choose the transform block size (quadtree of 32, 16, 8, 4 or rectangular sizes) and transform type per block by comparing the rate-distortion costs J = D + lambda*R of the candidates, with the fast Hadamard-based SATD as a pre-selection proxy; the cost of the search, not of the transform, dominates the encoder` |
| 1027 | `7ed5ffe7` | `Rule` | `MDCT with fewer FFT points` | `for a frame of M samples (N = M/2 coefficients) the MDCT is computed by one complex FFT of size M/4 = N/2 plus pre- and post-twiddles (the N/4-point-FFT MDCT of the audio-coding literature; in the DCT-IV algorithm of the MDCT part the FFT length is half the number of coefficients, verified from the algorithm)` |


# 17. REGENERATION
Rebuild `.vdct` from `dct-dst-hartley-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
