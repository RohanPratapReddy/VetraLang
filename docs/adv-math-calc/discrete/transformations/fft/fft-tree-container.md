# FAST FOURIER TRANSFORM ALGORITHMS TREE CONTAINER — `FftTree` (`$std::tree::fft`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `fft-algorithms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::fft` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1126 entries** of [`fft-algorithms.md`](./fft-algorithms.md) (937 table rows + 189 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16211..E16218` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a transform length, hardware target or structure, which FFT/IFFT algorithm applies, what are its operation count, accuracy and memory behaviour, and how is it implemented?"*

```mermaid
flowchart LR
    CAT["fft-algorithms.md<br/>(1126 entries)"] --> BLD["FftTreeBuilder"] --> V[".vfft (mmap, CRC32C)"] --> TREE["FftTree"] --> EMIT["FftEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **15 Parts**, **72 Chapters**, **148 Groups**, **1126 Leaves** (189 rules + 937 rows), **236 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **20860 B (~20.4 KiB)**; Cold (Tier 4) = 16N: 18016 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: FftLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: FftBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: FftLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vfft` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`FftEpochGuard`); `.vfft` magic `"VFFT"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16211..E16218`)
```vetra
$struct: $state_ffttree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_ffttree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_ffttree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_ffttree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_ffttree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_ffttree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_ffttree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "fft_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_ffttree_empty;
    $transition: ($from <- &$state_ffttree_empty,          $to <- &$state_ffttree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_ffttree_ingesting; }
    $transition: ($from <- &$state_ffttree_ingesting,      $to <- &$state_ffttree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_ffttree_canonicalizing; }
    $transition: ($from <- &$state_ffttree_canonicalizing, $to <- &$state_ffttree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_ffttree_phf_building; }
    $transition: ($from <- &$state_ffttree_phf_building,   $to <- &$state_ffttree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_ffttree_frozen_ready; }
    $transition: ($from <- &$state_ffttree_empty,          $to <- &$state_ffttree_mmap_readonly,  $guard <- (vfft_opened == true))            { $current_state <- &$state_ffttree_mmap_readonly; }
    $transition: ($from <- &$state_ffttree_mmap_readonly,  $to <- &$state_ffttree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_ffttree_corrupted; }
}
$struct: FftRuleNotFound        { u32 code <- 16211u; str error_id <- "E16211"; str head; str message; }
$struct: FftOutsideValidity     { u32 code <- 16212u; str error_id <- "E16212"; u32 leaf; str validity_note; str message; }
$struct: FftCatalogCorruptError { u32 code <- 16218u; str error_id <- "E16218"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { FftLeafHot, FftBranchRecord, FftLeafCold,
               $state_ffttree_empty, $state_ffttree_ingesting, $state_ffttree_canonicalizing, $state_ffttree_phf_building, $state_ffttree_frozen_ready, $state_ffttree_mmap_readonly, $state_ffttree_corrupted,
               FftRuleNotFound, FftOutsideValidity, FftCatalogCorruptError },
    $stmac:  { fft_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`fft-algorithms.md`](./fft-algorithms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **PART 1 DIVIDE AND CONQUER PRINCIPLE, COOLEY-TUKEY RADIX ALGORITHMS AND EXACT OPERATION COUNTS** | 0 | 216 | 216 |
| P01.C01 | Cost of the definition and the general Cooley-Tukey factorisation | 0 | 15 | 15 |
| P01.C02 | Instrumented counts, count-model (real multiplications, real additions; every row verified against the direct DFT to 1e-9 or better) | 15 | 51 | 36 |
| P01.C03 | Bluestein padding length M (smallest power of two with M >= 2*N - 1) and total cost model | 51 | 64 | 13 |
| P01.C04 | Closed-form counts fitted to and verified against the instrumented tables (count-model) | 64 | 85 | 21 |
| P01.C05 | Exact closed forms for the instrumented counts (count-model; each form fitted on a few sizes and then verified on all measured sizes, L = log2(N)) | 85 | 100 | 15 |
| P01.C06 | Mixed-radix structure | 100 | 114 | 14 |
| P01.C07 | Radix-2 decimation in time (DIT) | 114 | 131 | 17 |
| P01.C08 | Radix-2 decimation in frequency (DIF) | 131 | 146 | 15 |
| P01.C09 | Radix-4, radix-8 and radix-16 algorithms | 146 | 166 | 20 |
| P01.C10 | Operation-count recurrences and their leading terms (flop = real operation, plain 4m2a twiddles, no trivial-twiddle savings) | 166 | 185 | 19 |
| P01.C11 | In-place flow graphs (butterfly = pair of array positions (i, j) and the twiddle exponent e in W_N**e; each graph executed and compared with the direct DFT) | 185 | 195 | 10 |
| P01.C12 | Twiddle exponent tables (exponent e of W_N**e) | 195 | 199 | 4 |
| P01.C13 | Radix-2 twiddle classification per stage for N = 1024 (block length m = 2**s; per block the twiddles W_m**k, k = 0..m/2-1; classification checked by enumeration against the tw_cost rule) | 199 | 210 | 11 |
| P01.C14 | Counting plans: ordered factorisations of N into factors of at least 2 (verified by explicit enumeration), and the number of radix sequences for N = 2**L using radices 2, 4, 8, 16 | 210 | 216 | 6 |
| **P02** | **PART 2 SPLIT-RADIX, CONJUGATE-PAIR AND OTHER POWER-OF-TWO ALGORITHMS** | 216 | 267 | 51 |
| P02.C01 | Split-radix FFT | 216 | 232 | 16 |
| P02.C02 | Conjugate-pair split radix | 232 | 243 | 11 |
| P02.C03 | Stockham autosort and constant-geometry algorithms | 243 | 267 | 24 |
| **P03** | **PART 3 PRIME-FACTOR, WINOGRAD, RADER AND BLUESTEIN ALGORITHMS** | 267 | 459 | 192 |
| P03.C01 | Good-Thomas prime-factor algorithm (PFA) | 267 | 285 | 18 |
| P03.C02 | Winograd small-N DFT kernels and the Winograd Fourier transform algorithm (WFTA) | 285 | 308 | 23 |
| P03.C03 | Rader's algorithm for prime sizes | 308 | 324 | 16 |
| P03.C04 | Bluestein (chirp-z) algorithm | 324 | 340 | 16 |
| P03.C05 | Winograd theory, Rader group structure and related factorisations | 340 | 356 | 16 |
| P03.C06 | Good-Thomas index maps for named sizes (n = N2*n1 + N1*n2 mod N, k = (N2*i1)*k1 + (N1*i2)*k2 mod N with i1 = N2**(-1) mod N1 and i2 = N1**(-1) mod N2; each map checked to be a bijection and the PFA output checked against the direct DFT) | 356 | 364 | 8 |
| P03.C07 | Rader data for primes (g = smallest primitive root, cyclic convolution length p - 1; every g verified by order computation) | 364 | 399 | 35 |
| P03.C08 | Bluestein padded lengths by rule (M = smallest admissible length >= 2*N - 1 within the stated smooth set) | 399 | 406 | 7 |
| P03.C09 | Model operation counts (total real operations, count-model; FFT lengths priced with the instrumented split-radix totals; each complex product of two general numbers priced at 4 multiplications + 2 additions = 6; algorithm outputs verified against the direct DFT) | 406 | 409 | 3 |
| P03.C10 | Mixed-radix Cooley-Tukey counts with the 2, 3, 4, 5-point kernels (factors taken largest first from 5, 4, 3, 2; count-model; every transform checked against the direct DFT where N <= 150) | 409 | 449 | 40 |
| P03.C11 | Rader index orders (input order x[g**m mod p], output order g**(-q) mod p, g the smallest primitive root) | 449 | 453 | 4 |
| P03.C12 | Good-Thomas grids for N = 15 = 3*5 (rows n1 = 0..2, columns n2 = 0..4 of the input index n = 5*n1 + 3*n2 mod 15, and rows k1, columns k2 of the output index k = 10*k1 + 6*k2 mod 15) | 453 | 459 | 6 |
| **P04** | **PART 4 REAL-INPUT AND REAL-OUTPUT FFTS AND PACKING** | 459 | 494 | 35 |
| P04.C01 | Real-input FFT principles | 459 | 494 | 35 |
| **P05** | **PART 5 BIT-REVERSAL AND DIGIT-REVERSAL PERMUTATIONS** | 494 | 536 | 42 |
| P05.C01 | Definitions, counts and algorithms | 494 | 520 | 26 |
| P05.C02 | Permutation tables (index i -> reversed index; every table checked by recomputation and by the involution property where stated) | 520 | 528 | 8 |
| P05.C03 | Bit-reversal swap counts (fixed points 2**ceil(L/2), exchanged pairs (N - fixed)/2, verified by enumeration for N up to 2**20) | 528 | 536 | 8 |
| **P06** | **PART 6 TWIDDLE FACTORS: GENERATION, ACCURACY AND TABLES** | 536 | 606 | 70 |
| P06.C01 | Twiddle factor symmetries and structure | 536 | 566 | 30 |
| P06.C02 | Closed forms and values of the first twiddle W_N**1 = cos(2*pi/N) - i*sin(2*pi/N) (every closed form compared with cmath to 1e-15) | 566 | 576 | 10 |
| P06.C03 | Twiddle table sizes with symmetry reductions for N = 2**L (the octant rebuild reproduces all N twiddles for N = 2**10, 2**14, 2**16 with maximum error 1.6e-16 against a 50-digit reference) | 576 | 583 | 7 |
| P06.C04 | Numerical twiddle tables (cos and -sin of 2*pi*k/N to 9 digits, W_N**k = cos - i*sin; the symmetric half k > N/2 follows from W_N**(N - k) = conj(W_N**k)) | 583 | 606 | 23 |
| **P07** | **PART 7 THE INVERSE FFT: CONJUGATION, INDEX REVERSAL AND SWAP TRICKS** | 606 | 639 | 33 |
| P07.C01 | Inverse transform formulas and the three reuse tricks | 606 | 639 | 33 |
| **P08** | **PART 8 MEMORY AND CACHE BEHAVIOUR: CACHE-OBLIVIOUS, FOUR-STEP, SIX-STEP, I/O COMPLEXITY** | 639 | 680 | 41 |
| P08.C01 | Memory models and I/O complexity | 639 | 659 | 20 |
| P08.C02 | Four-step and six-step algorithms | 659 | 680 | 21 |
| **P09** | **PART 9 ROUNDING-ERROR ANALYSIS AND STABILITY** | 680 | 720 | 40 |
| P09.C01 | Error bounds and growth laws | 680 | 720 | 40 |
| **P10** | **PART 10 PARALLEL, DISTRIBUTED, SIMD, GPU AND HARDWARE FFT** | 720 | 760 | 40 |
| P10.C01 | Parallel and distributed-memory FFT | 720 | 738 | 18 |
| P10.C02 | SIMD, GPU and hardware formulations | 738 | 760 | 22 |
| **P11** | **PART 11 PRUNED FFT, TRANSFORM DECOMPOSITION, SINGLE-BIN AND SPARSE FFT** | 760 | 795 | 35 |
| P11.C01 | Pruned FFT and transform decomposition | 760 | 780 | 20 |
| P11.C02 | Sparse FFT | 780 | 795 | 15 |
| **P12** | **PART 12 NON-UNIFORM FFT (NUFFT) TYPES 1 TO 3, KERNELS AND ACCURACY** | 795 | 841 | 46 |
| P12.C01 | Definitions, structure and algorithm | 795 | 827 | 32 |
| P12.C02 | Kernels, inversion and conditioning | 827 | 841 | 14 |
| **P13** | **PART 13 FFT-BASED ALGORITHMS: CONVOLUTION, POLYNOMIAL AND INTEGER MULTIPLICATION, CORRELATION, TOEPLITZ** | 841 | 890 | 49 |
| P13.C01 | Convolution and correlation by FFT (algebra and block methods are in T14, number theoretic versions in T10) | 841 | 859 | 18 |
| P13.C02 | Polynomial and integer multiplication | 859 | 878 | 19 |
| P13.C03 | Toeplitz, Hankel and spectral methods by FFT | 878 | 890 | 12 |
| **P14** | **PART 14 SPECIAL TRANSFORM SIZES, SMALL KERNELS AND SIZE SELECTION** | 890 | 962 | 72 |
| P14.C01 | Size classes and their cost | 890 | 909 | 19 |
| P14.C02 | Small DFT kernels (every identity compared with the direct DFT or with instrumented counts) | 909 | 921 | 12 |
| P14.C03 | Library conventions verified on this machine | 921 | 926 | 5 |
| P14.C04 | Counts of fast transform sizes of the form 2**a*3**b*5**c*7**d not exceeding a bound (exact enumeration) | 926 | 930 | 4 |
| P14.C05 | Next fast size at or above N (exact search; power of two, 5-smooth and 7-smooth) | 930 | 938 | 8 |
| P14.C06 | Model cost crossovers (count-model totals; the Bluestein and Rader rows use the instrumented split-radix totals) | 938 | 940 | 2 |
| P14.C07 | Validation test vectors and output layout conventions (all vectors verified with the instrumented split-radix, N = 64 unless stated) | 940 | 962 | 22 |
| **P15** | **PART 15 HISTORY, TAXONOMY AND COMPLEXITY LANDSCAPE** | 962 | 1126 | 164 |
| P15.C01 | Direct versus fast operation counts (count-model totals of real operations) | 962 | 967 | 5 |
| P15.C02 | Taxonomy of algorithms (applicability and defining property) | 967 | 992 | 25 |
| P15.C03 | Complexity landscape and open questions | 992 | 999 | 7 |
| P15.C04 | Chronology (dates of the first publications as commonly cited) | 999 | 1022 | 23 |
| P15.C05 | Fallback Diagnosis - Which FFT Algorithm Rung Applies (spot-checked entries marked in text) | 1022 | 1027 | 5 |
| P15.C06 | Planning, Autotuning and Wisdom | 1027 | 1035 | 8 |
| P15.C07 | Radix, Size and Layout Decomposition Choices | 1035 | 1046 | 11 |
| P15.C08 | SIMD, GPU, Multi-GPU and Distributed Layouts | 1046 | 1059 | 13 |
| P15.C09 | Real-Input, Symmetric-Input and In-Place Fallbacks | 1059 | 1067 | 8 |
| P15.C10 | Convolution, Multiplication and Streaming Fallbacks | 1067 | 1083 | 16 |
| P15.C11 | Mixed-Precision and Error-Compensated FFTs | 1083 | 1092 | 9 |
| P15.C12 | Pruned, Truncated, Sparse and Partial-Output Fallbacks | 1092 | 1101 | 9 |
| P15.C13 | Fault Tolerance, Recomputation and Out-of-Core | 1101 | 1109 | 8 |
| P15.C14 | Cross-References to Sibling Catalogs | 1109 | 1111 | 2 |
| P15.C15 | Further Algorithm-Level Fallbacks | 1111 | 1126 | 15 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `fft-algorithms.md`, 1573 lines, SHA-256 `5ffdda3ed9954935b27b9526b95f0125b63495ab03ab5d8db28ad4a4e2f4d615` |
| Table rows parsed | 937 |
| Rule lines parsed | 189 |
| **Leaves emitted below** | **1126** |
| Source pipe-lines accounted for | 1156 = 937 rows + 189 rule rows + 56 header rows + 56 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1126 of 1126 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — PART 1 DIVIDE AND CONQUER PRINCIPLE, COOLEY-TUKEY RADIX ALGORITHMS AND EXACT OPERATION COUNTS  (leaves 0..215)


#### P01.C01 Cost of the definition and the general Cooley-Tukey factorisation  (leaves 0..14, 15 leaves)

> Scope: Algorithms for the fast Fourier transform and its inverse (discrete Fourier transform definitions and properties live in the sibling catalog T01): the divide-and-conquer principle and recurrences with exact operation counts verified by instrumented pure-Python implementations (radix-2, radix-4, radix-8, radix-16, split-radix 4*N*log2(N) - 6*N + 8, conjugate-pair split radix, Winograd small-N kernels, mixed radix, Good-Thomas prime-factor with CRT index maps, Rader, Bluestein/chirp-z with the padding-length rule, Stockham autosort, Singleton, Bruun, Edelman and approximate/fast-multipole variants), decimation-in-time versus decimation-in-frequency butterfly equations, real-input and real-output FFTs and packing, bit-reversal and digit-reversal permutations, twiddle-factor generation and tables with measured recurrence accuracy, the inverse FFT by conjugation, index reversal and real/imaginary swap with scaling conventions, memory and cache behaviour (cache-oblivious, four-step, six-step, I/O complexity), rounding-error analysis with Decimal-reference measurements, parallel/distributed FFT communication volumes, SIMD and GPU formulations, pruned and sparse FFT, non-uniform FFT (types 1-3), FFT-based algorithms (convolution, polynomial and big-integer multiplication, correlation, Toeplitz products), special transform sizes and prime/highly composite size facts, and library conventions only where verified. Operation-count convention used throughout (stated once here, referred to by the label count-model): a complex addition costs 2 real additions; a complex product by a constant costs 0 for +1, -1, +i, -i, 2 real multiplications plus 2 real additions for (+-1 +- i)/sqrt(2), and otherwise 4 real multiplications plus 2 real additions; W_N = e**(-2*pi*i/N), X[k] = sum_(n=0..N-1) x[n]*W_N**(n*k), L = log2(N).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `e5e83b41` | `Rule` | `Direct DFT Complex Multiplications` | `evaluating X[k] = sum_(n=0..N-1) x[n]*W_N**(n*k) for all k costs N**2 complex multiplications of which (N-1)**2 are nontrivial (row 0 and column 0 of the DFT matrix are all ones) and N*(N-1) complex additions` |
| 1 | `d11181d1` | `Rule` | `Direct DFT Real Count` | `with 4 real multiplications and 2 real additions per complex product the direct DFT costs 4*N**2 real multiplications and 2*N**2 + 2*N*(N-1) real additions (O(N**2) both)` |
| 2 | `f68d7bc6` | `Rule` | `Gauss Three-Multiplication Product: (a + i*b)*(c + i*d)` | `(k1 - k3) + i*(k1 + k2) with k1 = c*(a + b), k2 = a*(d - c), k3 = b*(c + d) (3 real multiplications and 3 real additions when the constants d - c and c + d are precomputed, 5 additions otherwise)` |
| 3 | `64e82a78` | `Rule` | `Cooley-Tukey Index Maps` | `for N = N1*N2 write n = n1 + N1*n2 and k = N2*k1 + k2 (0 <= n1,k1 < N1; 0 <= n2,k2 < N2); exponent n*k/N = n1*k1/N1 + n1*k2/N + n2*k2/N2 modulo 1` |
| 4 | `3360547b` | `Rule` | `Cooley-Tukey Factorisation` | `X[N2*k1 + k2] = sum_(n1=0..N1-1) W_N1**(n1*k1) * ( W_N**(n1*k2) * ( sum_(n2=0..N2-1) x[n1 + N1*n2] * W_N2**(n2*k2) ) ) (N1 DFTs of length N2, N-point twiddle multiplication, N2 DFTs of length N1)` |
| 5 | `41cf7fe6` | `Rule` | `Cooley-Tukey Cost Recurrence` | `T(N1*N2) = N1*T(N2) + N2*T(N1) + (twiddle products), with (N1 - 1)*(N2 - 1) structurally nontrivial twiddle products W_N**(n1*k2)` |
| 6 | `78133195` | `Rule` | `Radix-r Cost Recurrence` | `T(r*M) = r*T(M) + (r - 1)*(M - 1) nontrivial twiddle products + M*T_r (M r-point butterflies); unrolling for N = r**m gives structurally nontrivial twiddle products (r - 1)*m*N/r - (N - 1)` |
| 7 | `ffe4188e` | `Rule` | `Radix-2 Twiddle Structure` | `for N = 2**m the radix-2 DIT has exactly (N/2)*log2(N) - N + 1 structurally nontrivial twiddle products (those W_M**k with k != 0), verified by recursion` |
| 8 | `59e5e6c3` | `Rule` | `Radix-2 Complex Additions` | `the radix-2 FFT performs exactly N*log2(N) complex additions and subtractions, i.e. (N/2)*log2(N) butterflies of 2 complex additions each` |
| 9 | `03dde4b2` | `Rule` | `Master Theorem Instance` | `T(N) = 2*T(N/2) + Theta(N) gives T(N) = Theta(N*log N); with the radix-2 constants T(N) = (N/2)*log2(N) complex multiplications and N*log2(N) complex additions at most` |
| 10 | `bbd5e974` | `Rule` | `Gauss and Heideman History` | `the FFT recursion appears in unpublished work of Gauss (about 1805, for orbit interpolation of Pallas and Juno) and was rediscovered by Cooley and Tukey (Math. Comp. 19, 1965); Good (1958) gave the prime-factor form, Gentleman and Sande the DIF form (1966)` |
| 11 | `a3751955` | `Rule` | `Cooley-Tukey Base Cases` | `the recursion ends at N = 1 (X = x) or at a hard-coded kernel of size 2, 3, 4, 5, 7, 8 or 16 (codelets); a hard-coded 2-point kernel costs 4 real additions and no multiplication` |
| 12 | `ac8ee546` | `Rule` | `Morgenstern Lower Bound` | `any linear algorithm that uses only additions and multiplications by constants of bounded modulus needs Omega(N*log N) operations to compute the DFT (Morgenstern 1973)` |
| 13 | `e8655c0b` | `Rule` | `No Tight Multiplicative Lower Bound` | `no matching lower bound on the total real operation count of the DFT of size N is known; the best known upper bound for powers of two is (34/9)*N*log2(N) + O(N) real operations (Johnson-Frigo 2007, a modified split-radix)` |
| 14 | `f06e0fb4` | `Rule` | `Operation Count Meaning` | `published counts differ by accounting rules (whether multiplications by sqrt(2)/2, +-i and 1 are counted, whether 3-multiplication complex products are used, whether twiddles are precomputed), hence every count below states count-model or its own convention` |


#### P01.C02 Instrumented counts, count-model (real multiplications, real additions; every row verified against the direct DFT to 1e-9 or better)  (leaves 15..50, 36 leaves)

| ord | key | kind | expression | measured operation counts |
|---:|:---|:---|:---|:---|
| | | | **Radix-2 DIT (identical for DIF, in-place and Stockham)** | |
| 15 | `e0196fe5` | `Row` | `radix-2, N = 4` | `0 real multiplications, 16 real additions, total 16, nontrivial complex twiddle products 0` |
| 16 | `e4197631` | `Row` | `radix-2, N = 8` | `4 real multiplications, 52 real additions, total 56, nontrivial complex twiddle products 2` |
| 17 | `18ff0390` | `Row` | `radix-2, N = 16` | `28 real multiplications, 148 real additions, total 176, nontrivial complex twiddle products 10` |
| 18 | `94f9b696` | `Row` | `radix-2, N = 32` | `108 real multiplications, 388 real additions, total 496, nontrivial complex twiddle products 34` |
| 19 | `2d05ded1` | `Row` | `radix-2, N = 64` | `332 real multiplications, 964 real additions, total 1296, nontrivial complex twiddle products 98` |
| 20 | `91b4064c` | `Row` | `radix-2, N = 256` | `2316 real multiplications, 5380 real additions, total 7696, nontrivial complex twiddle products 642` |
| 21 | `9145682c` | `Row` | `radix-2, N = 1024` | `13324 real multiplications, 27652 real additions, total 40976, nontrivial complex twiddle products 3586` |
| 22 | `7c64a71c` | `Row` | `radix-2, N = 4096` | `69644 real multiplications, 135172 real additions, total 204816, nontrivial complex twiddle products 18434` |
| | | | **Split-radix (identical for conjugate-pair)** | |
| 23 | `78fcdf73` | `Row` | `split-radix, N = 4` | `0 real multiplications, 16 real additions, total 16 = 4*N*log2(N) - 6*N + 8` |
| 24 | `84fcf257` | `Row` | `split-radix, N = 8` | `4 real multiplications, 52 real additions, total 56 = 4*N*log2(N) - 6*N + 8` |
| 25 | `491b14ee` | `Row` | `split-radix, N = 16` | `24 real multiplications, 144 real additions, total 168 = 4*N*log2(N) - 6*N + 8` |
| 26 | `b5203c20` | `Row` | `split-radix, N = 32` | `84 real multiplications, 372 real additions, total 456 = 4*N*log2(N) - 6*N + 8` |
| 27 | `4918d657` | `Row` | `split-radix, N = 64` | `248 real multiplications, 912 real additions, total 1160 = 4*N*log2(N) - 6*N + 8` |
| 28 | `244e5b32` | `Row` | `split-radix, N = 256` | `1656 real multiplications, 5008 real additions, total 6664 = 4*N*log2(N) - 6*N + 8` |
| 29 | `9feb2312` | `Row` | `split-radix, N = 1024` | `9336 real multiplications, 25488 real additions, total 34824 = 4*N*log2(N) - 6*N + 8` |
| 30 | `d1d65542` | `Row` | `split-radix, N = 4096` | `48248 real multiplications, 123792 real additions, total 172040 = 4*N*log2(N) - 6*N + 8` |
| | | | **Radix-4 (4-point kernel = 16 additions)** | |
| 31 | `96c8fdca` | `Row` | `radix-4, N = 16` | `24 real multiplications, 144 real additions, total 168` |
| 32 | `96da46eb` | `Row` | `radix-4, N = 64` | `264 real multiplications, 920 real additions, total 1184` |
| 33 | `a114780e` | `Row` | `radix-4, N = 256` | `1800 real multiplications, 5080 real additions, total 6880` |
| 34 | `d7bad65e` | `Row` | `radix-4, N = 1024` | `10248 real multiplications, 25944 real additions, total 36192` |
| 35 | `2201fe86` | `Row` | `radix-4, N = 4096` | `53256 real multiplications, 126296 real additions, total 179552` |
| | | | **Radix-8 (kernel from radix-2 8-point: 4 mult, 52 add)** | |
| 36 | `982c5c6f` | `Row` | `radix-8, N = 64` | `248 real multiplications, 928 real additions, total 1176` |
| 37 | `9c19aaeb` | `Row` | `radix-8, N = 512` | `3992 real multiplications, 11632 real additions, total 15624` |
| 38 | `47eda2aa` | `Row` | `radix-8, N = 4096` | `48280 real multiplications, 126832 real additions, total 175112` |
| | | | **Radix-16 (kernel from radix-2 16-point)** | |
| 39 | `0e3e5619` | `Row` | `radix-16, N = 256` | `1784 real multiplications, 5184 real additions, total 6968` |
| 40 | `808c36d7` | `Row` | `radix-16, N = 4096` | `51000 real multiplications, 128480 real additions, total 179480` |
| | | | **Mixed radix Cooley-Tukey with Winograd kernels versus Good-Thomas (N1 and N2 coprime)** | |
| 41 | `c8ab8468` | `Row` | `Cooley-Tukey 3x4, N = 12` | `32 real multiplications, 104 real additions, 4 nontrivial twiddle products` |
| 42 | `5e48e9a4` | `Row` | `Cooley-Tukey 3x5, N = 15` | `82 real multiplications, 178 real additions, 8 nontrivial twiddle products` |
| 43 | `4e02f2bf` | `Row` | `Cooley-Tukey 4x5, N = 20` | `88 real multiplications, 240 real additions, 12 nontrivial twiddle products` |
| 44 | `6a2d4fab` | `Row` | `Cooley-Tukey 3x3, N = 9` | `40 real multiplications, 80 real additions, 4 nontrivial twiddle products` |
| 45 | `6b896c59` | `Row` | `Cooley-Tukey 5x5, N = 25` | `164 real multiplications, 372 real additions, 16 nontrivial twiddle products` |
| 46 | `c20ed215` | `Row` | `Good-Thomas prime-factor, N = 12 = 3*4 with Winograd kernels` | `16 real multiplications, 96 real additions, no twiddle products` |
| 47 | `1a72e91b` | `Row` | `Good-Thomas prime-factor, N = 15 = 3*5 with Winograd kernels` | `50 real multiplications, 162 real additions, no twiddle products` |
| 48 | `9eda21d4` | `Row` | `Good-Thomas prime-factor, N = 20 = 4*5 with Winograd kernels` | `40 real multiplications, 216 real additions, no twiddle products` |
| 49 | `06da7eb0` | `Row` | `Good-Thomas prime-factor, N = 30 = 2*3*5 with Winograd kernels` | `100 real multiplications, 384 real additions, no twiddle products` |
| 50 | `7d8c882d` | `Row` | `Good-Thomas prime-factor, N = 60 = 3*4*5 with Winograd kernels` | `200 real multiplications, 888 real additions, no twiddle products` |


#### P01.C03 Bluestein padding length M (smallest power of two with M >= 2*N - 1) and total cost model  (leaves 51..63, 13 leaves)

| ord | key | kind | expression | padded convolution length M and effect |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 51 | `3faf9215` | `Row` | `N = 3` | `M = 8 = 2**3, padding ratio M/N = 2.67; Bluestein output equals the direct DFT to 1e-9 (checked)` |
| 52 | `39af88a3` | `Row` | `N = 5` | `M = 16 = 2**4, padding ratio M/N = 3.20; Bluestein output equals the direct DFT to 1e-9 (checked)` |
| 53 | `3aaf8a36` | `Row` | `N = 6` | `M = 16 = 2**4, padding ratio M/N = 2.67; Bluestein output equals the direct DFT to 1e-9 (checked)` |
| 54 | `3baf8bc9` | `Row` | `N = 7` | `M = 16 = 2**4, padding ratio M/N = 2.29; Bluestein output equals the direct DFT to 1e-9 (checked)` |
| 55 | `fa5de90d` | `Row` | `N = 10` | `M = 32 = 2**5, padding ratio M/N = 3.20; Bluestein output equals the direct DFT to 1e-9 (checked)` |
| 56 | `f85de5e7` | `Row` | `N = 12` | `M = 32 = 2**5, padding ratio M/N = 2.67; Bluestein output equals the direct DFT to 1e-9 (checked)` |
| 57 | `f35dde08` | `Row` | `N = 17` | `M = 64 = 2**6, padding ratio M/N = 3.76; Bluestein output equals the direct DFT to 1e-9 (checked)` |
| 58 | `5ed62b07` | `Row` | `N = 100` | `M = 256 = 2**8, padding ratio M/N = 2.56; Bluestein output equals the direct DFT to 1e-9 (checked)` |
| 59 | `cbd0c670` | `Row` | `N = 127` | `M = 256 = 2**8, padding ratio M/N = 2.02; Bluestein output equals the direct DFT to 1e-9 (checked)` |
| 60 | `82260795` | `Row` | `N = 1000` | `M = 2048 = 2**11, padding ratio M/N = 2.05` |
| 61 | `8926129a` | `Row` | `N = 1009` | `M = 2048 = 2**11, padding ratio M/N = 2.03` |
| 62 | `8496b844` | `Row` | `N = 4097` | `M = 16384 = 2**14, padding ratio M/N = 4.00` |
| 63 | `db877464` | `Row` | `N = 100003` | `M = 262144 = 2**18, padding ratio M/N = 2.62` |


#### P01.C04 Closed-form counts fitted to and verified against the instrumented tables (count-model)  (leaves 64..84, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 64 | `012c32ab` | `Rule` | `Radix-2 Real Additions` | `3*N*L - 3*N + 4 real additions for N = 2**L >= 2 (verified exactly for N = 2..4096)` |
| 65 | `131b56c1` | `Rule` | `Radix-2 Real Multiplications` | `2*N*L - 7*N + 12 real multiplications for N = 2**L >= 8 (verified exactly for N = 8..4096)` |
| 66 | `29c80206` | `Rule` | `Radix-2 Total Real Operations` | `5*N*L - 10*N + 16 total real operations for N = 2**L >= 4 (verified exactly for N = 4..4096)` |
| 67 | `76c22b77` | `Rule` | `Radix-2 Complex Products With 8th Roots` | `(N/2)*(L - 3) + 2 nontrivial complex twiddle products (counting W_8 products) for N = 2**L >= 8, of which exactly 2 are by (+-1 +- i)/sqrt(2) in the N = 8 kernel` |
| 68 | `bae0d2be` | `Rule` | `Split-Radix Total` | `4*N*L - 6*N + 8 real operations for N = 2**L >= 4 under count-model (verified exactly by instrumented recursion for N = 4..4096; also equal for the conjugate-pair variant)` |
| 69 | `dd0c6aa5` | `Rule` | `Split-Radix Literature Split` | `the commonly quoted split is N*L - 3*N + 4 real multiplications and 3*N*L - 3*N + 4 real additions (sum 4*N*L - 6*N + 8); the instrumented count-model has the same total with a different split (24 and 144 at N = 16 against 20 and 148), the difference being how W_16 and W_8 products are costed` |
| 70 | `73dbbaf5` | `Rule` | `Split-Radix Versus Radix-2 Saving` | `5*N*L - 10*N + 16 minus (4*N*L - 6*N + 8) = N*L - 4*N + 8 real operations saved by split-radix (zero at N = 4, 8 equal totals 16 and 56; 8 at N = 16)` |
| 71 | `5d1422ea` | `Rule` | `Radix-4 Structural Twiddle Products` | `(3/8)*N*L - N + 1 structurally nontrivial complex twiddle products for N = 4**m (verified by recursion)` |
| 72 | `cef6de6e` | `Rule` | `Radix-8 Structural Twiddle Products` | `(7/24)*N*L - N + 1 for N = 8**m` |
| 73 | `132a044b` | `Rule` | `Radix-16 Structural Twiddle Products` | `(15/64)*N*L - N + 1 for N = 16**m` |
| 74 | `ff30535c` | `Rule` | `Radix-r Structural Twiddle Products` | `((r - 1)/r)*N*log_r(N) - N + 1 for N = r**m (verified for r = 2, 4, 8, 16); the coefficient of N*L is (r - 1)/(r*log2(r)) = 1/2, 3/8, 7/24, 15/64 for r = 2, 4, 8, 16, so a higher radix lowers the twiddle-product count` |
| 75 | `37b52148` | `Rule` | `Leading Coefficients (plain 4m2a twiddles)` | `the term c*N*L has c = 5 for radix-2, 4.25 for radix-4 (4-point kernel of 16 additions), 49/12 = 4.0833 for radix-8 with the 56-operation 8-point kernel, 4 for split-radix, and 34/9 = 3.78 for the Johnson-Frigo modified split-radix` |
| 76 | `2261f85b` | `Rule` | `Radix-2 Counts Versus Radix-4 Counts` | `radix-4 totals are lower than radix-2 for N = 16 or more under count-model (N = 64: 1184 against 1296; N = 1024: 36192 against 40976 measured); N = 16 radix-4 equals split-radix 168` |
| 77 | `16bcbc24` | `Rule` | `Split-Radix Beats Radix-4` | `measured totals 1160 against 1184 (N = 64), 6664 against 6880 (N = 256), 34824 against 36192 (N = 1024) under count-model` |
| 78 | `beb581f3` | `Rule` | `Radix-4 and Split-Radix at N = 16` | `both measure 24 real multiplications and 144 real additions under count-model` |
| 79 | `d5771c12` | `Rule` | `Real Operation Count per Point` | `total real operations divided by N*L for N = 4096 is 4.17 for radix-2, 3.65 for radix-4 and 3.50 for split-radix (count-model, includes the negative linear term)` |
| 80 | `487c7c3f` | `Rule` | `Pseudo-Flops Convention` | `benchmark FFT speed is reported as 5*N*log2(N) divided by time (FFTW's mflops), whatever the true operation count, so that algorithms are compared by time per transform` |
| 81 | `6d5fffd1` | `Rule` | `Number of Butterflies Radix-2` | `(N/2)*log2(N) butterflies in log2(N) stages of N/2 butterflies each` |
| 82 | `6f6002f7` | `Rule` | `Number of Butterflies Radix-4` | `(N/4)*log4(N) radix-4 butterflies in log4(N) stages of N/4 butterflies each` |
| 83 | `47e5417f` | `Rule` | `Number of Stages Radix-r` | `log_r(N) stages for N = r**m; mixed radix N = r1*r2*...*rs has s stages` |
| 84 | `2140dfd9` | `Rule` | `Memory Footprint` | `in-place algorithms use N complex words plus a twiddle table; out-of-place and Stockham use 2*N complex words; Rader and Bluestein need extra buffers of length N - 1 and M >= 2*N - 1` |


#### P01.C05 Exact closed forms for the instrumented counts (count-model; each form fitted on a few sizes and then verified on all measured sizes, L = log2(N))  (leaves 85..99, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 85 | `f6322304` | `Rule` | `Split-Radix Complex Products` | `(N/3)*L - 8*N/9 + 1 - (-1)**L/9 nontrivial complex twiddle products (8th-root products included), verified exactly for N = 8..4096` |
| 86 | `374afc6b` | `Rule` | `Split-Radix Real Multiplications` | `(4*N/3)*L - 38*N/9 + 6 + 2*(-1)**L/9 real multiplications, verified exactly for N = 8..4096 (N = 1024: 9336)` |
| 87 | `ddce4e71` | `Rule` | `Split-Radix Real Additions` | `(8*N/3)*L - 16*N/9 + 2 - 2*(-1)**L/9 real additions, verified exactly for N = 8..4096 (N = 1024: 25488); the sum is 4*N*L - 6*N + 8 because the alternating terms cancel` |
| 88 | `7892cf3f` | `Rule` | `Split-Radix Alternating Term` | `the (-1)**L terms make the multiplication count exceed and the addition count fall short of the smooth formulas by 2/9 each (opposite signs for odd and even L) so the total 4*N*L - 6*N + 8 has no alternating term` |
| 89 | `28d9ed97` | `Rule` | `Radix-4 Real Multiplications` | `(3/2)*N*L - 5*N + 8 for N = 4**m (instrumented exact for N = 16..16384; N = 1024: 10248)` |
| 90 | `0734b325` | `Rule` | `Radix-4 Real Additions` | `(11/4)*N*L - (13/6)*N + 8/3 for N = 4**m (instrumented exact for N = 16..16384; N = 1024: 25944)` |
| 91 | `6c7c3dfa` | `Rule` | `Radix-4 Total` | `(17/4)*N*L - (43/6)*N + 32/3 real operations for N = 4**m, leading coefficient 4.25 (N = 1024: 36192)` |
| 92 | `65dba800` | `Rule` | `Radix-4 Complex Products` | `(3/8)*N*L - (13/12)*N + 4/3 nontrivial complex twiddle products for N = 4**m (8th-root products included)` |
| 93 | `213aec83` | `Rule` | `Radix-8 Real Multiplications` | `(4/3)*N*L - (59/14)*N + 40/7 for N = 8**m (instrumented exact for N = 64..262144 with radix-2 8-point kernels)` |
| 94 | `c7f320e9` | `Rule` | `Radix-8 Real Additions` | `(11/4)*N*L - (57/28)*N + 16/7 for N = 8**m (instrumented exact for N = 64..262144)` |
| 95 | `12e61346` | `Rule` | `Radix-8 Total` | `(49/12)*N*L - (25/4)*N + 8 real operations for N = 8**m, leading coefficient 49/12 = 4.0833 (matches the recurrence solution)` |
| 96 | `dcdc858e` | `Rule` | `Radix-16 Real Multiplications` | `(11/8)*N*L - (81/20)*N + 24/5 for N = 16**m (instrumented exact for N = 256..1048576 with radix-2 16-point kernels)` |
| 97 | `843854d8` | `Rule` | `Radix-16 Real Additions` | `(89/32)*N*L - (241/120)*N + 32/15 for N = 16**m (instrumented exact for N = 256..1048576)` |
| 98 | `d52073e4` | `Rule` | `Radix-16 Leading Coefficient` | `11/8 + 89/32 = 133/32 = 4.156 real operations per N*log2(N) (higher than radix-8 because the 16-point radix-2 kernel is not minimal)` |
| 99 | `1678a125` | `Rule` | `Radix-2 Complex Products Per Stage` | `stage s with block length m = 2**s >= 8 has N/2 - 4*N/m general products, 2*N/m eighth-root products and 2*N/m free products (verified for N = 1024 and by summation to (N/2)*(L - 3) + 2)` |


#### P01.C06 Mixed-radix structure  (leaves 100..113, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 100 | `226e9aa4` | `Rule` | `Mixed Radix Twiddle Count` | `for N = r1*r2*...*rs (any order of the factors) the structurally nontrivial twiddle products number N*sum_(i=1..s)(1 - 1/r_i) - (N - 1) (verified for several factor orders; independent of the order)` |
| 101 | `597189c2` | `Rule` | `Mixed Radix Kernel Count` | `the stage with radix r_i contains N/r_i r_i-point kernels, so the kernel work is sum_i (N/r_i)*K(r_i) with K(r) the operation count of the r-point codelet` |
| 102 | `604549cf` | `Rule` | `Mixed Radix Example N = 24` | `factors 2, 3, 4 in any order give 23 structurally nontrivial twiddle products (24*(1/2 + 2/3 + 3/4) - 23)` |
| 103 | `3c5580c7` | `Rule` | `Mixed Radix Example N = 105` | `factors 3, 5, 7 give 105*(2/3 + 4/5 + 6/7) - 104 = 140 structurally nontrivial twiddle products` |
| 104 | `03d791d8` | `Rule` | `Factor Order Freedom` | `factor order changes memory access patterns and vector-length behaviour but not the structural arithmetic count; FFT libraries therefore order factors by cache and SIMD considerations` |
| 105 | `5b8e6ef9` | `Rule` | `Singleton Mixed Radix` | `Singleton (IEEE Trans. Audio Electroacoust. AU-17, 1969) gave a mixed-radix FFT for arbitrary N with special kernels for factors 2, 3, 4, 5, a general odd-factor kernel, and an in-place reordering that exploits square factors of N` |
| 106 | `36dc6d89` | `Rule` | `Decimation Terminology` | `decimation in time splits the input sequence by index parity (x[2m], x[2m+1]); decimation in frequency splits the output sequence by index parity; both are Cooley-Tukey index maps with the roles of n and k interchanged` |
| 107 | `cf500d65` | `Rule` | `Cooley-Tukey Dual Form` | `with n = N2*n1 + n2 and k = k1 + N1*k2 (the transposed index map) one gets the DIF equation X[k1 + N1*k2] = sum_(n2) W_N2**(n2*k2) * ( W_N**(n2*k1) * sum_(n1) x[N2*n1 + n2]*W_N1**(n1*k1) )` |
| 108 | `0e0f8eff` | `Rule` | `Van Loan Radix-2 Factorisation` | `F_N = B_N*(I_2 kron F_(N/2))*Pi_N, with Pi_N the even-odd sort permutation and B_N = [[I, Omega], [I, -Omega]], Omega = diag(1, W_N, ..., W_N**(N/2 - 1)) (verified numerically for N = 16)` |
| 109 | `c55f9f9b` | `Rule` | `Kronecker Cooley-Tukey Factorisation` | `F_N = (F_N1 kron I_N2) * T * (I_N1 kron F_N2) * Pi, with T = diag(W_N**(n1*k2)) and Pi the stride permutation taking x[n1 + N1*n2] to position n1*N2 + n2 (verified numerically for N1 = 3, N2 = 5)` |
| 110 | `33aae080` | `Rule` | `Radix-2 Sparse Factor Product` | `F_N = A_L*A_(L-1)*...*A_1*P_bitrev for N = 2**L, each A_s having exactly 2 nonzeros per row (so one stage costs N complex additions and at most N/2 complex products)` |
| 111 | `fdd43232` | `Rule` | `DFT Matrix Symmetry` | `F_N is symmetric (F^T = F), hence the transpose of any factorisation of F_N is another factorisation: transposing the DIT flow graph gives the DIF flow graph` |
| 112 | `1fa3387a` | `Rule` | `Fourth Power of DFT Matrix` | `F_N**2 = N*R with R the index-reversal permutation (R[n,m] = 1 if n + m = 0 mod N), so F_N**4 = N**2*I (verified for N = 12 and by FFT applied four times)` |
| 113 | `bfc98c6e` | `Rule` | `Flow Graph Size` | `the 2**L-point DIT and DIF flow graphs have L stages of N/2 butterflies, each butterfly one complex product and two complex additions before trivial-product removal` |


#### P01.C07 Radix-2 decimation in time (DIT)  (leaves 114..130, 17 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Equations** | |
| 114 | `fa1fe4b6` | `Row` | `DIT even-odd split` | `X[k] = E[k] + W_N**k * O[k] with E, O the DFTs of length N/2 of x[2m] and x[2m+1] (k = 0..N/2-1)` |
| 115 | `3126a867` | `Row` | `DIT second half` | `X[k + N/2] = E[k] - W_N**k * O[k] because W_N**(k + N/2) = -W_N**k and E, O have period N/2` |
| 116 | `7ad833a9` | `Row` | `DIT butterfly` | `(a, b) -> (a + W*b, a - W*b): one complex product, two complex additions` |
| 117 | `adc271d0` | `Row` | `DIT butterfly matrix` | `[[1, W], [1, -W]] applied to (a, b)^T, determinant -2*W, modulus 2` |
| 118 | `93da21ea` | `Row` | `DIT recursion` | `F_N(x) = interleave of F_(N/2)(x_even) and F_(N/2)(x_odd) after twiddling, base case N = 1` |
| | | | **Iterative in-place form** | |
| 119 | `6e77880a` | `Row` | `DIT input order` | `natural-order input is first permuted by bit reversal; the in-place stages then deliver natural-order output` |
| 120 | `25db54d1` | `Row` | `DIT stage s` | `stage s (s = 1..L) combines pairs at distance 2**(s-1) inside blocks of length 2**s using the twiddles W_(2**s)**j, j = 0..2**(s-1)-1` |
| 121 | `63dbb66b` | `Row` | `DIT stage 1` | `stage 1 has only W_2**0 = 1: N/2 butterflies of 2 additions each, no multiplications` |
| 122 | `64dbb7fe` | `Row` | `DIT stage 2` | `stage 2 uses W_4**0 = 1 and W_4**1 = -i: no multiplications (only swaps and sign changes)` |
| 123 | `4e2a34b2` | `Row` | `DIT first nontrivial stage` | `the first stage with real multiplications is stage 3 (twiddles W_8**1 and W_8**3)` |
| 124 | `8661fe42` | `Row` | `DIT distinct twiddles` | `N/2 distinct twiddles W_N**j (j = 0..N/2-1) cover all stages since W_(2**s)**j = W_N**(j*N/2**s)` |
| 125 | `25741a4c` | `Row` | `DIT twiddle stride` | `stage s reads the table W_N**(j*N/2**s) with stride N/2**s` |
| 126 | `53e4911d` | `Row` | `DIT butterflies per block` | `block of length 2**s holds 2**(s-1) butterflies; N/2**s blocks per stage` |
| 127 | `e8312f69` | `Row` | `DIT memory` | `N complex words in place; one temporary complex word per butterfly` |
| | | | **Variants** | |
| 128 | `ee0c6b1f` | `Row` | `Decimation-in-time with natural input` | `the Stockham and Pease forms accept natural-order input but need a second buffer or a fixed (perfect-shuffle) interconnect` |
| 129 | `84a86589` | `Row` | `Constant-geometry DIT` | `Pease (1968) form: identical wiring (perfect shuffle) in every stage, not in place` |
| 130 | `ed878520` | `Row` | `DIT conjugate twiddles` | `the inverse transform replaces W_N by conj(W_N) in every butterfly and divides by N` |


#### P01.C08 Radix-2 decimation in frequency (DIF)  (leaves 131..145, 15 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Equations** | |
| 131 | `e69777de` | `Row` | `DIF even outputs` | `X[2k] = sum_(n=0..N/2-1) (x[n] + x[n + N/2]) * W_(N/2)**(n*k) (DFT of length N/2 of the folded sum)` |
| 132 | `9453b675` | `Row` | `DIF odd outputs` | `X[2k+1] = sum_(n=0..N/2-1) ((x[n] - x[n + N/2]) * W_N**n) * W_(N/2)**(n*k)` |
| 133 | `90e89d03` | `Row` | `DIF butterfly` | `(a, b) -> (a + b, (a - b)*W): two complex additions then one complex product` |
| 134 | `2828da66` | `Row` | `DIF butterfly matrix` | `[[1, 1], [W, -W]] applied to (a, b)^T, the transpose of the DIT butterfly matrix` |
| 135 | `288f552b` | `Row` | `DIF transposition rule` | `the DIF butterfly is the transpose (flow-graph reversal) of the DIT butterfly, so DIF-FFT = transpose of the DIT-FFT with the same twiddles` |
| | | | **Iterative in-place form** | |
| 136 | `f0f50914` | `Row` | `DIF input and output order` | `natural-order input; the in-place stages deliver outputs in bit-reversed order, which a final permutation returns to natural order` |
| 137 | `04fc444f` | `Row` | `DIF stage s` | `stage s (s = 1..L) works on blocks of length 2**(L-s+1) with butterfly distance 2**(L-s) and twiddles W_(2**(L-s+1))**j` |
| 138 | `a16d4b86` | `Row` | `DIF last stage` | `the final stage has twiddle 1 only: N/2 butterflies of additions` |
| 139 | `d5c900fa` | `Row` | `DIF twiddle use` | `all twiddle products occur after the subtraction, so the data entering the recursion is the twiddled difference` |
| 140 | `09d28571` | `Row` | `DIF operation counts` | `identical to DIT: N*L complex additions and (N/2)*L - N + 1 structurally nontrivial products` |
| | | | **DIT versus DIF** | |
| 141 | `9e15561e` | `Row` | `Number of stages` | `both have L = log2(N) stages` |
| 142 | `9401b8e3` | `Row` | `Twiddle location` | `DIT multiplies the odd branch before adding; DIF multiplies the difference after subtracting` |
| 143 | `cf6a2d79` | `Row` | `Input permutation` | `in-place DIT needs bit-reversed input (natural output); in-place DIF needs a bit-reversed output (natural input)` |
| 144 | `acb710a6` | `Row` | `Convolution without reordering` | `DIF forward transform followed by pointwise product followed by DIT inverse needs no bit-reversal permutation, since the DIF output order is exactly the DIT input order` |
| 145 | `8ff70106` | `Row` | `Algorithm names` | `DIT is the Cooley-Tukey form; DIF is the Sande-Tukey (Gentleman-Sande) form` |


#### P01.C09 Radix-4, radix-8 and radix-16 algorithms  (leaves 146..165, 20 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Radix-4 equations** | |
| 146 | `687380d1` | `Row` | `Radix-4 DIT` | `X[k + q*N/4] = sum_(j=0..3) (-i)**(j*q) * W_N**(j*k) * F_j[k] (q = 0..3, k = 0..N/4-1), F_j the DFT of length N/4 of x[4m + j] (verified for N = 64)` |
| 147 | `767396db` | `Row` | `Radix-4 DIF` | `X[4k + q] = sum_(n=0..N/4-1) ( sum_(j=0..3) (-i)**(j*q) * x[n + j*N/4] ) * W_N**(q*n) * W_(N/4)**(n*k) (verified for N = 64)` |
| 148 | `49ee260e` | `Row` | `Radix-4 butterfly matrix` | `[[1, 1, 1, 1], [1, -i, -1, i], [1, -1, 1, -1], [1, i, -1, -i]] (the 4-point DFT matrix, entries (-i)**(j*q))` |
| 149 | `7b43eb78` | `Row` | `Radix-4 kernel cost` | `the 4-point kernel needs 8 complex additions (16 real) and no multiplications, using two layers of radix-2 additions and multiplication by -i as a swap and negation` |
| 150 | `5a1f1f60` | `Row` | `Radix-4 twiddles` | `3 twiddle products per radix-4 butterfly (W_N**k, W_N**(2k), W_N**(3k) on the three nonzero-index branches)` |
| 151 | `d6f32e06` | `Row` | `Radix-4 sizes` | `pure radix-4 needs N = 4**m; for N = 2*4**m a final radix-2 stage (or split-radix) is added` |
| 152 | `5f2218af` | `Row` | `Radix-4 digit reversal` | `the radix-4 in-place algorithm leaves outputs in base-4 digit-reversed order` |
| 153 | `d611165d` | `Row` | `Radix-4 stage count` | `log4(N) = L/2 stages` |
| | | | **Radix-8 equations** | |
| 154 | `300f9acd` | `Row` | `Radix-8 DIT` | `X[k + q*N/8] = sum_(j=0..7) W_8**(j*q) * W_N**(j*k) * F_j[k] (q = 0..7), F_j the DFT of length N/8 of x[8m + j]` |
| 155 | `dd2422fd` | `Row` | `Radix-8 butterfly entries` | `the 8-point DFT matrix contains W_8**m = (1 - i)/sqrt(2) multiples, costing 2 real multiplications and 2 additions each` |
| 156 | `85c607ec` | `Row` | `Radix-8 kernel cost` | `4 real multiplications and 52 real additions (radix-2 8-point, matches Winograd's 52 additions; measured)` |
| 157 | `bedf3804` | `Row` | `Radix-8 twiddles` | `7 twiddle products per butterfly; structurally (7/24)*N*L - N + 1 products` |
| 158 | `ce0201ea` | `Row` | `Radix-8 sizes` | `pure radix-8 needs N = 8**m = 2**(3m); mixed with a radix-2 or radix-4 stage for other powers of two` |
| | | | **Radix-16 equations** | |
| 159 | `018f8678` | `Row` | `Radix-16 DIT` | `X[k + q*N/16] = sum_(j=0..15) W_16**(j*q) * W_N**(j*k) * F_j[k] (q = 0..15)` |
| 160 | `a991b0a3` | `Row` | `Radix-16 kernel cost` | `16-point kernel: 28 real multiplications and 148 real additions by radix-2 (measured), 24 and 144 by split-radix (measured)` |
| 161 | `53985a4b` | `Row` | `Radix-16 twiddles` | `15 twiddle products per butterfly; structurally (15/64)*N*L - N + 1 products` |
| 162 | `d5270b2a` | `Row` | `Radix-16 use` | `large radix codelets (8, 16, 32, 64) reduce passes over memory at the price of register pressure` |
| | | | **Radix-2 squared and higher forms** | |
| 163 | `280fe182` | `Row` | `Radix-2^2` | `two radix-2 stages with the intermediate twiddle -i factored into the second stage, giving the multiplicative complexity of radix-4 with radix-2 butterflies (He and Torkelson); used in pipelined single-delay-feedback hardware` |
| 164 | `290fe315` | `Row` | `Radix-2^3` | `three radix-2 stages arranged so that the W_8 products are shared, approaching the multiplicative complexity of radix-8 with radix-2 butterflies` |
| 165 | `f1bd3541` | `Row` | `Radix-2^k hardware` | `pipeline architectures SDF/MDC/SDC use radix-2^k decompositions to cut multiplier count` |


#### P01.C10 Operation-count recurrences and their leading terms (flop = real operation, plain 4m2a twiddles, no trivial-twiddle savings)  (leaves 166..184, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 166 | `9f5bf780` | `Rule` | `Radix-2 Recurrence` | `T(N) = 2*T(N/2) + 5*N (N/2 butterflies of 4 additions plus one 6-operation twiddle product) gives the leading term 5*N*log2(N)` |
| 167 | `5eebeade` | `Rule` | `Radix-4 Recurrence` | `T(N) = 4*T(N/4) + (3*6 + 16)*N/4 = 4*T(N/4) + 8.5*N gives 8.5*N*log4(N) = 4.25*N*log2(N)` |
| 168 | `355c940a` | `Rule` | `Radix-8 Recurrence` | `T(N) = 8*T(N/8) + (7*6 + 56)*N/8 = 8*T(N/8) + 12.25*N gives 12.25*N*log8(N) = 49/12*N*log2(N) = 4.0833*N*log2(N)` |
| 169 | `cf5eede2` | `Rule` | `Split-Radix Recurrence` | `S(N) = S(N/2) + 2*S(N/4) + 6*N (per index n < N/4: 6 complex additions = 12 plus two 6-operation twiddle products = 12, total 24 per index) gives the leading term 4*N*log2(N) (substitute S = a*N*L: a = 4)` |
| 170 | `120a4471` | `Rule` | `Recurrence Check` | `iterating the recurrences numerically (T(4) = 0) reproduces the leading coefficients 5, 4.25, 4.0833 and 4 as the slopes of T/(N*L) with lower-order corrections of relative size O(1/L)` |
| 171 | `f9ee8f1d` | `Rule` | `Radix-r Kernel Recurrence` | `T(N) = r*T(N/r) + (r - 1)*6*N/r + (N/r)*K_r with K_r the kernel cost, so the leading coefficient is (6*(r - 1) + K_r)/(r*log2(r))` |
| 172 | `d0310837` | `Rule` | `Kernel Cost Table` | `K_2 = 4, K_3 = 16, K_4 = 16, K_5 = 44, K_8 = 56 real operations (instrumented radix-2 kernel for 8)` |
| 173 | `d7764e00` | `Rule` | `Leading Coefficient of Radix 3` | `(6*2 + 16)/(3*log2(3)) = 28/(3*1.58496) = 5.889 (powers of three have a larger coefficient per log2 N)` |
| 174 | `dd765772` | `Rule` | `Leading Coefficient of Radix 5` | `(6*4 + 44)/(5*log2(5)) = 68/(5*2.32193) = 5.857` |
| 175 | `d545e39c` | `Rule` | `General Radix DIT` | `X[k + q*N/r] = sum_(j=0..r-1) W_r**(j*q) * W_N**(j*k) * F_j[k] for q = 0..r-1, k = 0..N/r-1 with F_j the DFT of length N/r of x[r*m + j] (verified for r = 3, 5, 6, 7)` |
| 176 | `c745cd92` | `Rule` | `General Radix DIF` | `X[r*k + q] = DFT_(N/r) of g_q[n] = W_N**(q*n) * sum_(j=0..r-1) W_r**(j*q) * x[n + j*N/r] (verified for r = 3, 5, 8)` |
| 177 | `8064eb9d` | `Rule` | `Radix-3 Butterfly Matrix` | `[[1, 1, 1], [1, w, w**2], [1, w**2, w]] with w = exp(-2*pi*i/3) = -1/2 - i*sqrt(3)/2` |
| 178 | `86b12765` | `Rule` | `Radix-3 Twiddles` | `2 twiddle products per radix-3 butterfly (W_N**k and W_N**(2k) on two branches)` |
| 179 | `9f0c97df` | `Rule` | `Radix-5 Butterfly Matrix` | `the 5-point DFT matrix with entries w**(j*q), w = exp(-2*pi*i/5), computed by the Winograd 5-point kernel (10 multiplications and 34 additions)` |
| 180 | `9d9531f1` | `Rule` | `Radix-6 Butterfly` | `the 6-point kernel is built as a 2 x 3 Good-Thomas transform with 8 real multiplications and 36 real additions (instrumented)` |
| 181 | `15cd4699` | `Rule` | `Danielson-Lanczos Lemma` | `DFT_N(x)[k] = DFT_(N/2)(x_even)[k mod N/2] + W_N**k * DFT_(N/2)(x_odd)[k mod N/2] for every k = 0..N-1 (Danielson and Lanczos 1942)` |
| 182 | `ba0f490e` | `Rule` | `Root of Unity Fact Used` | `W_N**(2*m) = W_(N/2)**m (the squares of the N-th roots of unity are the N/2-th roots, each taken twice)` |
| 183 | `2316e7d4` | `Rule` | `Polynomial Evaluation View` | `X[k] = x(W_N**k) with x(z) = sum_n x[n]*z**n: the DFT evaluates a polynomial at the N-th roots of unity, and the DIT split is x(z) = x_even(z**2) + z*x_odd(z**2)` |
| 184 | `1b3da58f` | `Rule` | `Vandermonde View` | `the DFT matrix is the Vandermonde matrix at the N-th roots of unity, F[k][n] = W_N**(k*n), a symmetric matrix with F*conj(F) = N*I` |


#### P01.C11 In-place flow graphs (butterfly = pair of array positions (i, j) and the twiddle exponent e in W_N**e; each graph executed and compared with the direct DFT)  (leaves 185..194, 10 leaves)

| ord | key | kind | expression | stage-by-stage butterflies (i, j, e) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 185 | `b468e917` | `Row` | `DIT N = 8, stage 1 (input bit-reversed, output natural)` | `(0,1,0); (2,3,0); (4,5,0); (6,7,0)` |
| 186 | `97b41fa0` | `Row` | `DIT N = 8, stage 2 (input bit-reversed, output natural)` | `(0,2,0); (1,3,2); (4,6,0); (5,7,2)` |
| 187 | `3225ae01` | `Row` | `DIT N = 8, stage 3 (input bit-reversed, output natural)` | `(0,4,0); (1,5,1); (2,6,2); (3,7,3)` |
| 188 | `225e67a6` | `Row` | `DIT N = 16, stage 1 (input bit-reversed, output natural)` | `(0,1,0); (2,3,0); (4,5,0); (6,7,0); (8,9,0); (10,11,0); (12,13,0); (14,15,0)` |
| 189 | `c355fd51` | `Row` | `DIT N = 16, stage 2 (input bit-reversed, output natural)` | `(0,2,0); (1,3,4); (4,6,0); (5,7,4); (8,10,0); (9,11,4); (12,14,0); (13,15,4)` |
| 190 | `65f1a5b0` | `Row` | `DIT N = 16, stage 3 (input bit-reversed, output natural)` | `(0,4,0); (1,5,2); (2,6,4); (3,7,6); (8,12,0); (9,13,2); (10,14,4); (11,15,6)` |
| 191 | `678a29d3` | `Row` | `DIT N = 16, stage 4 (input bit-reversed, output natural)` | `(0,8,0); (1,9,1); (2,10,2); (3,11,3); (4,12,4); (5,13,5); (6,14,6); (7,15,7)` |
| 192 | `ba431209` | `Row` | `DIF N = 8, stage 1 (input natural, output bit-reversed)` | `(0,4,0); (1,5,1); (2,6,2); (3,7,3)` |
| 193 | `04ec62e2` | `Row` | `DIF N = 8, stage 2 (input natural, output bit-reversed)` | `(0,2,0); (1,3,2); (4,6,0); (5,7,2)` |
| 194 | `6a23ffc7` | `Row` | `DIF N = 8, stage 3 (input natural, output bit-reversed)` | `(0,1,0); (2,3,0); (4,5,0); (6,7,0)` |


#### P01.C12 Twiddle exponent tables (exponent e of W_N**e)  (leaves 195..198, 4 leaves)

| ord | key | kind | expression | exponents |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 195 | `4087a4cb` | `Row` | `radix-4 DIT, N = 16: row j = 1, 2, 3 (columns k = 0..3), exponent j*k` | `j=1: 0,1,2,3; j=2: 0,2,4,6; j=3: 0,3,6,9` |
| 196 | `62c54628` | `Row` | `split-radix, N = 16: twiddles W_16**n and W_16**(3*n) for n = 0..3` | `n=0: (0, 0); n=1: (1, 3); n=2: (2, 6); n=3: (3, 9)` |
| 197 | `14217c30` | `Row` | `split-radix, N = 32: twiddle exponents n and 3*n for n = 0..7` | `n=0: (0,0); n=1: (1,3); n=2: (2,6); n=3: (3,9); n=4: (4,12); n=5: (5,15); n=6: (6,18); n=7: (7,21)` |
| 198 | `12b8c599` | `Row` | `split-radix W_N**(3n) at the 8th-root index n = N/8` | `W_N**(N/8) = (1 - i)/sqrt(2) and W_N**(3N/8) = (-1 - i)/sqrt(2): two products costing 2 multiplications and 2 additions each` |


#### P01.C13 Radix-2 twiddle classification per stage for N = 1024 (block length m = 2**s; per block the twiddles W_m**k, k = 0..m/2-1; classification checked by enumeration against the tw_cost rule)  (leaves 199..209, 11 leaves)

| ord | key | kind | expression | free (+-1, +-i), 8th-root, general twiddle products over the whole stage |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 199 | `15439beb` | `Row` | `s = 1 (m = 2)` | `free 512, 8th-root 0, general 0` |
| 200 | `03282602` | `Row` | `s = 2 (m = 4)` | `free 512, 8th-root 0, general 0` |
| 201 | `d266db57` | `Row` | `s = 3 (m = 8)` | `free 256, 8th-root 256, general 0` |
| 202 | `00db0f0b` | `Row` | `s = 4 (m = 16)` | `free 128, 8th-root 128, general 256` |
| 203 | `66e0ef02` | `Row` | `s = 5 (m = 32)` | `free 64, 8th-root 64, general 384` |
| 204 | `8de00622` | `Row` | `s = 6 (m = 64)` | `free 32, 8th-root 32, general 448` |
| 205 | `6834c208` | `Row` | `s = 7 (m = 128)` | `free 16, 8th-root 16, general 480` |
| 206 | `0732b71b` | `Row` | `s = 8 (m = 256)` | `free 8, 8th-root 8, general 496` |
| 207 | `0cc58951` | `Row` | `s = 9 (m = 512)` | `free 4, 8th-root 4, general 504` |
| 208 | `be5099d4` | `Row` | `s = 10 (m = 1024)` | `free 2, 8th-root 2, general 508` |
| 209 | `0f9a6c3c` | `Row` | `total over all 10 stages` | `free 1534, 8th-root 510, general 3076 (nontrivial total 3586 = (N/2)*(L-3)+2)` |


#### P01.C14 Counting plans: ordered factorisations of N into factors of at least 2 (verified by explicit enumeration), and the number of radix sequences for N = 2**L using radices 2, 4, 8, 16  (leaves 210..215, 6 leaves)

| ord | key | kind | expression | values |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 210 | `dea49408` | `Row` | `ordered factorisations H(N) (mixed-radix sequences with any factor sizes)` | `H(4) = 2; H(6) = 3; H(8) = 4; H(12) = 8; H(16) = 8; H(24) = 20; H(30) = 13; H(36) = 26; H(48) = 48; H(60) = 44; H(64) = 32; H(120) = 132; H(360) = 604; H(720) = 1888` |
| 211 | `2aec59df` | `Row` | `recurrence` | `H(1) = 1 and H(N) = sum over divisors d > 1 of N of H(N/d)` |
| 212 | `6fd6739e` | `Row` | `prime powers` | `H(p**k) = 2**(k-1) for k >= 1: H(2**L) counts the compositions of L, 2**(L-1) radix sequences` |
| 213 | `83d58576` | `Row` | `squarefree N with s prime factors` | `H(N) = the ordered Bell (Fubini) number: 1, 3, 13, 75, 541 for s = 1..5` |
| 214 | `97985496` | `Row` | `power-of-two plans with radices 2, 4` | `the number of radix sequences with factors 2 and 4 for N = 2**L is the Fibonacci number F(L+1): L=1: 1, L=2: 2, L=3: 3, L=4: 5, L=5: 8, L=6: 13, L=7: 21, L=8: 34, L=9: 55, L=10: 89` |
| 215 | `2c49f415` | `Row` | `power-of-two plans with radices 2, 4, 8, 16` | `L=1: 1, L=2: 2, L=3: 4, L=4: 8, L=5: 15, L=6: 29, L=7: 56, L=8: 108, L=9: 208, L=10: 401 (tetranacci-type compositions of L into parts 1 to 4)` |


### Part P02 — PART 2 SPLIT-RADIX, CONJUGATE-PAIR AND OTHER POWER-OF-TWO ALGORITHMS  (leaves 216..266)


#### P02.C01 Split-radix FFT  (leaves 216..231, 16 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Equations** | |
| 216 | `c49f1577` | `Row` | `Split-radix idea` | `use a radix-2 step for the even outputs X[2k] (no twiddles) and a radix-4 step for the odd outputs X[4k+1], X[4k+3]` |
| 217 | `b3a4d311` | `Row` | `Even outputs` | `X[2k] = DFT_(N/2) of u[n] = x[n] + x[n + N/2] (n = 0..N/2-1)` |
| 218 | `2f41373d` | `Row` | `Output 4k+1` | `X[4k+1] = DFT_(N/4) of ( (x[n] - x[n+N/2]) - i*(x[n+N/4] - x[n+3N/4]) ) * W_N**n (n = 0..N/4-1) (verified N = 32)` |
| 219 | `2d413417` | `Row` | `Output 4k+3` | `X[4k+3] = DFT_(N/4) of ( (x[n] - x[n+N/2]) + i*(x[n+N/4] - x[n+3N/4]) ) * W_N**(3n) (verified N = 32)` |
| 220 | `ed5440e8` | `Row` | `L-shaped butterfly` | `the combination of one N/2 and two N/4 transforms is drawn as an L-shaped butterfly; it takes four inputs x[n], x[n+N/4], x[n+N/2], x[n+3N/4] to four partial results` |
| 221 | `6eca3807` | `Row` | `Recursion` | `S(N) = S(N/2) + 2*S(N/4) + butterfly work, S(1) = 0, S(2) = 4 real additions` |
| 222 | `1e8e0d91` | `Row` | `Butterfly work` | `per index n < N/4: 6 complex additions, then 2 complex twiddle products by W_N**n and W_N**(3n) (n != 0)` |
| | | | **Counts** | |
| 223 | `2927974f` | `Row` | `Total real operations` | `4*N*log2(N) - 6*N + 8 for N = 2**L >= 4 (instrumented exact for N = 4..4096)` |
| 224 | `7b3e4557` | `Row` | `Total at N = 8` | `56 real operations (4 multiplications, 52 additions) equal to radix-2` |
| 225 | `f1ee7f57` | `Row` | `Total at N = 64` | `1160 real operations against 1296 for radix-2 and 1184 for radix-4 (instrumented)` |
| 226 | `04177412` | `Row` | `Total at N = 1024` | `34824 real operations against 40976 for radix-2 (instrumented)` |
| 227 | `d972d796` | `Row` | `Stored twiddles` | `W_N**n and W_N**(3n) for n < N/4 (two per butterfly)` |
| 228 | `6f2ee4c6` | `Row` | `Irregularity` | `the L-shaped butterfly gives an irregular flow graph, harder to vectorise than radix-2 or radix-4` |
| 229 | `162bef55` | `Row` | `Odd powers of 2` | `the closed form 4*N*log2(N) - 6*N + 8 holds for odd and even log2(N) alike (instrumented N = 8, 32, 128, 512, 2048 and N = 4, 16, 64, 256, 1024, 4096)` |
| 230 | `7d96597f` | `Row` | `History` | `the split-radix idea is due to Yavne (1968), rediscovered and named by Duhamel and Hollmann (Electron. Lett. 20, 1984)` |
| 231 | `9f4565ec` | `Row` | `Record` | `split-radix held the lowest published operation count for powers of two until Van Buskirk (2004, N = 64 by hand) and the modified split-radix of Johnson and Frigo (2007) with 34/9*N*log2(N)` |


#### P02.C02 Conjugate-pair split radix  (leaves 232..242, 11 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Idea** | |
| 232 | `12595e84` | `Row` | `Conjugate-pair twiddles` | `replace W_N**(3n) in the second radix-4 branch by W_N**(-n) = conj(W_N**n), so the two twiddles of a butterfly are complex conjugates and one table entry (or one load) serves both` |
| 233 | `3f951535` | `Row` | `Index identity` | `W_N**(3n) = W_N**(-n) * W_(N/4)**n, so DFT_(N/4)(b[n]*W_N**(3n))[k] = DFT_(N/4)(b[n]*W_N**(-n))[k+1] with k+1 taken modulo N/4 (verified N = 32..1024)` |
| 234 | `f37a96ef` | `Row` | `Conjugate-pair output rule` | `X[4k+3] = B[(k + 1) mod N/4] where B is the N/4-point DFT of the conjugate-twiddled branch (implemented and checked against the direct DFT)` |
| 235 | `8be0e7d5` | `Row` | `Operation count` | `identical to split-radix under count-model: 4*N*log2(N) - 6*N + 8 (instrumented equal for N = 4..4096)` |
| 236 | `831dbc0a` | `Row` | `Advantage` | `one twiddle load per butterfly pair, since the two twiddles W_N**n and W_N**(-n) are conjugates of each other` |
| 237 | `1f93146f` | `Row` | `Origin` | `the conjugate-pair FFT is due to Kamar and Elcherif (Electron. Lett. 25, 1989); the modified split-radix of Johnson and Frigo (IEEE Trans. Signal Process. 55, 2007) builds on conjugate-pair twiddles` |
| | | | **Scaled-twiddle (tangent) variants** | |
| 238 | `419f1bc1` | `Row` | `Scaled twiddle idea` | `write W_N**n = cos(2*pi*n/N)*(1 - i*tan(2*pi*n/N)) and fold the real scale factors into later stages, replacing 4-multiplication products by 2-multiplication-plus-scale` |
| 239 | `767d6afe` | `Row` | `Tangent FFT` | `Bernstein's tangent FFT reaches (34/9)*N*log2(N) + O(N) real operations for powers of two by tracking per-element scale factors` |
| 240 | `badb6aa3` | `Row` | `Van Buskirk` | `hand-optimised N = 64 transform beat split-radix operation counts in 2004; generalised by Johnson and Frigo` |
| 241 | `e1f9e85a` | `Row` | `Operation count 34/9` | `the leading coefficient 34/9 = 3.7778 improves 4 of split-radix by 5.6 percent` |
| 242 | `dd68e97f` | `Row` | `Lowest known coefficient` | `(34/9)*N*log2(N) + O(N) is the lowest known real-operation count for large power-of-two N in the cited papers; no matching lower bound is proven` |


#### P02.C03 Stockham autosort and constant-geometry algorithms  (leaves 243..266, 24 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Stockham autosort** | |
| 243 | `7d9793ba` | `Row` | `Idea` | `alternate between two buffers so that each stage writes in permuted order and the final result lands in natural order with no bit-reversal pass (Stockham 1966)` |
| 244 | `12710b20` | `Row` | `Stage equations (DIF form)` | `with current length n, stride s, m = n/2: for p < m and q < s: b[q + s*(2p)] = a[q + s*p] + a[q + s*(p+m)] and b[q + s*(2p+1)] = (a[q + s*p] - a[q + s*(p+m)]) * W_n**p, then n -> n/2, s -> 2*s (verified for N = 2..1024)` |
| 245 | `467de70c` | `Row` | `Stockham initial state` | `n = N, s = 1 at the start; n = 1, s = N at the end with natural-order output` |
| 246 | `e950c50d` | `Row` | `Stockham counts` | `identical operation counts to radix-2 (instrumented equal: N = 1024 gives 13324 multiplications and 27652 additions)` |
| 247 | `a55aef36` | `Row` | `Stockham memory` | `two arrays of N complex words (ping-pong), twiddle table of N/2 words` |
| 248 | `c103357b` | `Row` | `Stockham access pattern` | `unit-stride reads and writes inside the inner q loop, which suits SIMD and vector machines (Swarztrauber)` |
| 249 | `ff344ede` | `Row` | `Stockham versus in-place` | `no bit reversal permutation; extra memory and bandwidth for the second buffer` |
| 250 | `bf2d77fa` | `Row` | `Stockham radix-4 and higher` | `the autosort scheme generalises to any radix r: stride s multiplies by r each pass` |
| | | | **Constant-geometry and Pease** | |
| 251 | `06104e12` | `Row` | `Pease algorithm` | `every stage reads pairs at distance N/2 and writes the perfect-shuffled result, giving identical wiring in each stage (Pease, J. ACM 1968)` |
| 252 | `a79f19e1` | `Row` | `Constant-geometry property` | `the same loop body and addresses in all stages, useful in hardware and early vector machines` |
| 253 | `1c4a4f54` | `Row` | `Pease output order` | `outputs come out in bit-reversed order when inputs are natural, so a reordering is still required unless the DIF/DIT pairing is used` |
| 254 | `d4801517` | `Row` | `Perfect shuffle` | `the index map i -> 2*i mod (N-1) (i < N-1, N-1 fixed) is the perfect shuffle: bits of the index rotate left by one` |
| | | | **Bruun and polynomial factorisation algorithms** | |
| 255 | `f160b120` | `Row` | `Bruun idea` | `compute X[k] = x(W_N**k) as remainders of x(z) modulo the real factors of z**N - 1 (Bruun, IEEE Trans. ASSP 26, 1978), so that all arithmetic is real until the last stage for real input` |
| 256 | `20511357` | `Row` | `Bruun factorisation rule` | `z**(2M) - 1 = (z**M - 1)*(z**M + 1) and z**(4M) + a*z**(2M) + 1 = (z**(2M) + sqrt(2 - a)*z**M + 1)*(z**(2M) - sqrt(2 - a)*z**M + 1) for real a with abs(a) <= 2` |
| 257 | `994b2ec7` | `Row` | `Bruun leaf` | `a degree-2 factor z**2 - 2*cos(theta)*z + 1 has roots exp(+-i*theta); the remainder r0 + r1*z evaluated at exp(-2*pi*i*k/N) gives X[k] and conj-related X[N-k] for real input (implemented and verified for N = 4..64)` |
| 258 | `753bfcaa` | `Row` | `Bruun cost` | `O(N*log N) real operations for real data, with no complex arithmetic until the last level` |
| 259 | `e9056492` | `Row` | `Bruun accuracy` | `Bruun's algorithm is known to be less accurate than Cooley-Tukey in floating point and has not seen widespread use` |
| 260 | `a41f2072` | `Row` | `Bruun generalisation` | `extended to arbitrary even composite sizes by Murakami (1996)` |
| 261 | `96205aff` | `Row` | `Polynomial view of Cooley-Tukey` | `radix-2 DIF corresponds to the factorisation z**N - 1 = (z**(N/2) - 1)*(z**(N/2) + 1) followed by a twiddle shift z -> W_N*z that maps the second factor to z**(N/2) - 1` |
| 262 | `7178313a` | `Row` | `CRT dual` | `if the polynomial factors are pairwise coprime the reversal of the factorisation by the Chinese remainder theorem gives a dual (inverse) algorithm` |
| | | | **Other power-of-two and approximate algorithms** | |
| 263 | `daa4dd96` | `Row` | `Rader-Brenner` | `the Rader-Brenner FFT reduces multiplications but is numerically less stable than Cooley-Tukey (Rader and Brenner 1976)` |
| 264 | `2b49b693` | `Row` | `Edelman FMM FFT` | `Edelman, McCorquodale and Toledo (SIAM J. Sci. Comput. 1999) showed that blocks of the DFT matrix have low-rank (fast-multipole) structure and built an approximate FFT with controllable accuracy` |
| 265 | `193e04db` | `Row` | `Approximate FFT purpose` | `the fast-multipole style FFT is motivated by reduced communication volume in distributed settings, at the price of exactness (controlled by a tolerance)` |
| 266 | `f4b70140` | `Row` | `Dutt-Rokhlin` | `fast Fourier transforms for nonequispaced data (SIAM J. Sci. Comput. 14, 1993) use Gaussian or interpolation-based spreading and are described in the NUFFT part` |


### Part P03 — PART 3 PRIME-FACTOR, WINOGRAD, RADER AND BLUESTEIN ALGORITHMS  (leaves 267..458)


#### P03.C01 Good-Thomas prime-factor algorithm (PFA)  (leaves 267..284, 18 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Principle** | |
| 267 | `cca3205e` | `Row` | `Condition` | `N = N1*N2 with gcd(N1, N2) = 1 (generalises to s pairwise coprime factors)` |
| 268 | `f1f1f206` | `Row` | `CRT input map` | `n = (N2*n1 + N1*n2) mod N, with n1 in 0..N1-1 and n2 in 0..N2-1, is a bijection onto 0..N-1 (Chinese remainder theorem)` |
| 269 | `57b8c3ad` | `Row` | `CRT output map` | `k = (N2*i1*k1 + N1*i2*k2) mod N with i1 = N2**(-1) mod N1 and i2 = N1**(-1) mod N2 is a bijection (verified for all sizes in the table below)` |
| 270 | `12f968df` | `Row` | `No twiddle factors` | `with these maps n*k/N = n1*k1/N1 + n2*k2/N2 modulo 1, so the DFT of length N is exactly a two-dimensional DFT N1 x N2: X[k1,k2] = sum_(n1) sum_(n2) x[n1,n2]*W_N1**(n1*k1)*W_N2**(n2*k2)` |
| 271 | `a235ed7b` | `Row` | `Cross-term cancellation` | `the cross terms N2*n1*N1*i2*k2/N and N1*n2*N2*i1*k1/N are integers, and N2*i1 = 1 + t*N1 gives N2*i1*n1*k1/N1 = n1*k1/N1 + integer` |
| 272 | `63b48af7` | `Row` | `Alternative maps` | `one may swap the roles: use the CRT map on the output and the plain map n = N2*n1 + N1*n2 on the input (an equivalent algorithm with the same operation count)` |
| 273 | `b23bfe0d` | `Row` | `Row-column algorithm` | `compute N1 DFTs of length N2 on the rows and N2 DFTs of length N1 on the columns of the permuted array, then permute the result` |
| | | | **Counts** | |
| 274 | `f95e59ff` | `Row` | `Recurrence` | `A(N1*N2) = N1*A(N2) + N2*A(N1) (no twiddle term) for gcd(N1,N2) = 1` |
| 275 | `8cb67d15` | `Row` | `s coprime factors` | `A(N) = N*sum_i A(N_i)/N_i for N = N1*...*Ns pairwise coprime` |
| 276 | `94a42d96` | `Row` | `Example N = 60` | `with Winograd kernels 3 (4 mult, 12 add), 4 (0, 16), 5 (10, 34): 200 real multiplications and 888 real additions (instrumented), against the formula 60*(4/3 + 0 + 10/5) = 200 and 60*(12/3 + 16/4 + 34/5) = 888` |
| 277 | `80438e0b` | `Row` | `Versus Cooley-Tukey` | `for N = 15 the Good-Thomas count with the same Winograd kernels is 50 multiplications and 162 additions, against 82 and 178 for Cooley-Tukey 3x5 with twiddle products (instrumented)` |
| 278 | `3d8911e5` | `Row` | `Versus Cooley-Tukey N = 12` | `Good-Thomas 3x4: 16 multiplications, 96 additions; Cooley-Tukey 3x4: 32 and 104 (instrumented)` |
| 279 | `0fc847b5` | `Row` | `Savings source` | `the PFA removes all twiddle products; the price is the more complicated index arithmetic and no in-place structure aligned with powers of two` |
| 280 | `2860a61f` | `Row` | `Not applicable` | `N a prime power p**m (factors not coprime): use Cooley-Tukey, Rader or Winograd prime-power algorithms` |
| 281 | `7d96597f` | `Row` | `History` | `Good (1958) and Thomas (1963); the CRT form with Winograd kernels is the basis of the Winograd Fourier transform algorithm` |
| 282 | `c0a57428` | `Row` | `Measured accuracy` | `maximum errors against the direct DFT for uniform(-1,1) complex data were 2.0e-14 (N = 15) and 2.8e-13 (N = 60) in double precision (Winograd kernels, measured)` |
| 283 | `58e71a35` | `Row` | `Group view` | `the PFA is the two-dimensional DFT over the group Z_N1 x Z_N2, which is isomorphic to Z_N by the Chinese remainder theorem` |
| 284 | `53d1e118` | `Row` | `In-place` | `in-place PFA is possible with the cyclic index maps but needs a permutation of order N (Burrus and Eschenbacher 1981)` |


#### P03.C02 Winograd small-N DFT kernels and the Winograd Fourier transform algorithm (WFTA)  (leaves 285..307, 23 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Structure** | |
| 285 | `5c6d7152` | `Row` | `Winograd approach` | `write the p-point DFT through Rader as a cyclic convolution of length p - 1 and evaluate the convolution with the minimum number of multiplications by the Chinese remainder theorem over cyclotomic polynomial factors (Winograd 1976, 1978)` |
| 286 | `2a888167` | `Row` | `Multiplicative complexity` | `the number of real multiplications is minimised at the price of more additions: each kernel has the form X = C*D*A*x with A, C addition matrices and D diagonal` |
| 287 | `a90708f7` | `Row` | `Cyclotomic factorisation` | `z**(p-1) - 1 = product over d dividing p-1 of Phi_d(z); each Phi_d gives one small polynomial product` |
| 288 | `2fb7660c` | `Row` | `Nested WFTA` | `for coprime N = N1*N2 the diagonal factors D1, D2 are nested (Kronecker product D1 kron D2), so the multiplication count is the product of the kernel multiplication counts` |
| 289 | `0826e351` | `Row` | `Nested WFTA cost` | `the number of multipliers is the product of the diagonal sizes of D1 and D2, but additions grow because the addition matrices are applied around the nested products; the algorithm pays off where multiplication is expensive relative to addition` |
| 290 | `08c7e975` | `Row` | `Number of kernels` | `Winograd kernels for N = 2, 3, 4, 5, 7, 8, 9, 16 are standard; 11, 13, 17, 19 exist with larger add counts` |
| | | | **Counts for complex data (real multiplications, real additions)** | |
| 291 | `3eaf9082` | `Row` | `N = 2` | `0 multiplications, 4 additions (instrumented)` |
| 292 | `3faf9215` | `Row` | `N = 3` | `4 multiplications, 12 additions (instrumented kernel verified against the DFT)` |
| 293 | `38af8710` | `Row` | `N = 4` | `0 multiplications, 16 additions (instrumented)` |
| 294 | `39af88a3` | `Row` | `N = 5` | `10 multiplications, 34 additions (instrumented kernel verified against the DFT)` |
| 295 | `3baf8bc9` | `Row` | `N = 7` | `16 multiplications, 72 additions (literature value, not reproduced here)` |
| 296 | `44af99f4` | `Row` | `N = 8` | `4 multiplications, 52 additions (instrumented radix-2 count equals the Winograd count)` |
| 297 | `45af9b87` | `Row` | `N = 9` | `20 real multiplications (literature value, not reproduced here; the addition count differs between published tables)` |
| 298 | `f45ddf9b` | `Row` | `N = 16` | `24 multiplications and 144 additions by instrumented split-radix, 28 and 148 by instrumented radix-2; the Winograd 16-point kernel is listed in the literature with fewer multiplications (not reproduced here)` |
| | | | **Winograd N = 3 equations** | |
| 299 | `6127d031` | `Row` | `N = 3 sums` | `s = x1 + x2, d = x1 - x2, X0 = x0 + s` |
| 300 | `11bfb0fd` | `Row` | `N = 3 products` | `m1 = -(3/2)*s, m2 = -i*(sqrt(3)/2)*d` |
| 301 | `98fb6045` | `Row` | `N = 3 outputs` | `X1 = X0 + m1 + m2 and X2 = X0 + m1 - m2 (verified)` |
| 302 | `ec90f108` | `Row` | `N = 3 cost` | `2 real multiplications for m1 and 2 for m2 (a real constant times a complex number is 2 real products): 4 total; additions 6 + 6 = 12` |
| | | | **Winograd N = 5 equations** | |
| 303 | `a136e89f` | `Row` | `N = 5 sums` | `a = x1 + x4, b = x2 + x3, c = x1 - x4, d = x2 - x3, s = a + b, X0 = x0 + s` |
| 304 | `81425c0b` | `Row` | `N = 5 products` | `m1 = ((cos(u) + cos(2u))/2 - 1)*s, m2 = ((cos(u) - cos(2u))/2)*(a - b), m3 = sin(2u)*(c + d), m4 = (sin(u) - sin(2u))*c, m5 = -(sin(u) + sin(2u))*d, with u = 2*pi/5` |
| 305 | `60680c37` | `Row` | `N = 5 outputs` | `with base = X0 + m1, p = base + m2, q = base - m2, E1 = m3 + m4, E2 = m3 + m5: X1 = p - i*E1, X4 = p + i*E1, X2 = q - i*E2, X3 = q + i*E2 (verified against the DFT)` |
| 306 | `53eb0fda` | `Row` | `N = 5 cost` | `5 real constants times a complex number: 10 real multiplications; 17 complex additions = 34 real additions` |
| 307 | `b8f48602` | `Row` | `Constants` | `cos(2*pi/5) = (sqrt(5) - 1)/4 = 0.309017, cos(4*pi/5) = -(sqrt(5) + 1)/4 = -0.809017, sin(2*pi/5) = 0.951057, sin(4*pi/5) = 0.587785` |


#### P03.C03 Rader's algorithm for prime sizes  (leaves 308..323, 16 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Derivation** | |
| 308 | `889f754b` | `Row` | `Setting` | `N = p prime; the nonzero residues modulo p form a cyclic group of order p - 1 generated by a primitive root g` |
| 309 | `811c9d92` | `Row` | `Index substitution` | `n = g**m mod p and k = g**(-q) mod p (m, q = 0..p-2): n*k = g**(m-q) mod p` |
| 310 | `9c173391` | `Row` | `Rader identity` | `X[g**(-q)] = x[0] + sum_(m=0..p-2) x[g**m] * W_p**(g**(m-q)) for q = 0..p-2` |
| 311 | `40f242b4` | `Row` | `Cyclic convolution` | `with a[m] = x[g**m] and b[j] = W_p**(g**(-j)), X[g**(-q)] - x[0] = (a cyclically convolved with b)[q] over length p - 1 (verified for p = 3..101)` |
| 312 | `f43752eb` | `Row` | `Zero frequency` | `X[0] = x[0] + sum_(m=0..p-2) a[m] (computed separately)` |
| 313 | `7c381849` | `Row` | `Precomputation` | `the DFT of b is a constant for given p and is precomputed` |
| | | | **Evaluation of the convolution** | |
| 314 | `8d5b006e` | `Row` | `Via FFT of length p - 1` | `when p - 1 is smooth: FFT(a), pointwise multiply by FFT(b), inverse FFT: about two FFTs of length p - 1 plus p - 1 complex products plus O(p) additions` |
| 315 | `2d24ad76` | `Row` | `Via zero padding` | `cyclic convolution of length p - 1 can also be computed exactly by linear convolution zero padded to length >= 2*(p - 1) - 1 (a power of two or smooth number), at O(N log N) cost with no recursion` |
| 316 | `23559e4d` | `Row` | `Recursive Rader` | `if p - 1 has a large prime factor the convolution length can itself be handled by Rader recursively; the worst case is the Cunningham chain p, (p - 1)/2 prime, ...` |
| 317 | `d49ace5f` | `Row` | `Merging the x[0] term` | `adding x[0] to every output equals adding x[0] to the DC term of the convolution spectrum before the inverse FFT, absorbing the O(p) additions` |
| 318 | `c9913c96` | `Row` | `Performance statement` | `Rader's algorithm needs more operations than FFTs of nearby composite sizes and typically takes 3 to 10 times as long in practice` |
| 319 | `148036a2` | `Row` | `Typical use` | `large prime base cases inside Cooley-Tukey and Good-Thomas codelets` |
| 320 | `ec1ea083` | `Row` | `Winograd extension` | `Winograd (1976, 1978) extended Rader to prime-power sizes p**m (the multiplicative Fourier transform algorithm)` |
| 321 | `7d96597f` | `Row` | `History` | `Rader (Proc. IEEE 56, 1968)` |
| 322 | `37784682` | `Row` | `Output mapping` | `outputs come in permuted order X[g**(-q)] and are scattered back by the inverse generator map` |
| 323 | `6ce670c4` | `Row` | `Accuracy` | `with the cyclic convolution evaluated directly (no FFT) the verified maximum errors are 3.9e-15 (p = 7), 2.6e-14 (p = 17) and 5.8e-13 (p = 101) for uniform(-1,1) complex inputs; with an FFT-based convolution the error is set by the FFT used` |


#### P03.C04 Bluestein (chirp-z) algorithm  (leaves 324..339, 16 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Derivation** | |
| 324 | `4632d198` | `Row` | `Quadratic exponent identity` | `n*k = (n**2 + k**2 - (k - n)**2)/2` |
| 325 | `8df88d3f` | `Row` | `Chirp` | `w[n] = exp(-i*pi*n**2/N) so that W_N**(n*k) = w[n]*w[k]*conj(w[k - n])` |
| 326 | `25ef4e34` | `Row` | `Bluestein identity` | `X[k] = w[k] * sum_(n=0..N-1) (x[n]*w[n]) * conj(w[k - n]), a convolution of the sequence x[n]*w[n] with the chirp conj(w[j]) for j = -(N-1)..N-1` |
| 327 | `e4d780d6` | `Row` | `Three steps` | `(1) premultiply by w[n], (2) convolve with the chirp via FFTs of length M, (3) postmultiply by w[k]` |
| 328 | `6837975f` | `Row` | `Padding-length rule` | `any M >= 2*N - 1 avoids wrap-around corruption of the N needed outputs (N values of a, 2N - 1 values of the chirp); choose M a power of two or another fast size (verified exact for N = 1, 2, 3, 5, 6, 7, 10, 12, 17, 100, 127 with M the next power of two >= 2N - 1)` |
| 329 | `336b60a3` | `Row` | `Why 2N - 1` | `the chirp has support -(N-1)..N-1 of length 2N - 1, and circular wrap into the N needed output positions is avoided when M >= 2N - 1` |
| 330 | `d9a6cd40` | `Row` | `Precomputed chirp spectrum` | `FFT of the zero-padded chirp b is computed once per N, leaving two FFTs of length M per transform (one forward, one inverse)` |
| 331 | `68887f58` | `Row` | `Cost` | `two FFTs of length M (chirp FFT precomputed) plus 3 complex pointwise vector products of lengths N, M, N; asymptotically O(N log N) for any N including primes` |
| 332 | `b54f301b` | `Row` | `Cost ratio` | `M/N lies between about 2 and 4 for power-of-two padding (N = 4097 gives M = 16384, ratio 3.999), so Bluestein costs several times a same-size smooth FFT` |
| 333 | `0a8c5815` | `Row` | `Chirp argument reduction` | `evaluate exp(-i*pi*(n**2 mod 2*N)/N): reduce n**2 modulo 2*N in exact integer arithmetic before the trigonometric call; direct evaluation of n**2/N loses digits for large n` |
| 334 | `8403e444` | `Row` | `Periodicity of the chirp` | `w[n + N] = (-1)**N * w[n]: the chirp is N-periodic for even N and N-antiperiodic for odd N, and exactly 2*N-periodic in n` |
| 335 | `f05edd03` | `Row` | `Inverse by Bluestein` | `the inverse DFT is Bluestein with the conjugate chirp (or via the conjugation identity)` |
| 336 | `c9ec2363` | `Row` | `Relation to chirp z-transform` | `the chirp z-transform evaluates X(z) along z_k = A*W**(-k) spirals; Bluestein is the unit-circle special case A = 1, W = W_N (see T09 for the CZT)` |
| 337 | `7d96597f` | `Row` | `History` | `Bluestein (IEEE Trans. Audio Electroacoust. 18, 1970); chirp z-transform by Rabiner, Schafer and Rader (1969)` |
| 338 | `6ce670c4` | `Row` | `Accuracy` | `verified max error 1.1e-16 (N = 2), 2.4e-15 (N = 7), 3.7e-13 (N = 100), 7.4e-13 (N = 127) against the direct DFT for uniform(-1,1) data` |
| 339 | `69787c7e` | `Row` | `Choice of M` | `M may be any fast composite length >= 2N - 1: 5-smooth or 7-smooth choices reduce padding (N = 1000: 2000 against 2048; N = 4097: 8232 against 16384)` |


#### P03.C05 Winograd theory, Rader group structure and related factorisations  (leaves 340..355, 16 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Multiplicative complexity of cyclic convolution** | |
| 340 | `9ef9b002` | `Row` | `Winograd bound` | `the minimum number of multiplications to compute the cyclic convolution of length n over the rationals (the product modulo z**n - 1 of two generic sequences) is 2*n - k with k the number of irreducible factors of z**n - 1 over Q, which is the number of divisors d(n) because z**n - 1 is the product of the cyclotomic polynomials Phi_d, d dividing n` |
| 341 | `6f8737b6` | `Row` | `Examples` | `n = 2: 2*2 - 2 = 2; n = 4: 8 - 3 = 5; n = 6: 12 - 4 = 8; n = 12: 24 - 6 = 18 multiplications` |
| 342 | `27aa2b00` | `Row` | `Consequence for prime DFT kernels` | `the p-point DFT through Rader needs 2*(p - 1) - d(p - 1) multiplications by real or imaginary constants: p = 3: 2, p = 5: 5, p = 7: 8, equal to 4, 10 and 16 real multiplications for complex data (the instrumented kernels use 4 and 10; 16 is the literature value for N = 7)` |
| 343 | `756c6042` | `Row` | `Fixed second operand` | `in the DFT the second sequence of the convolution is a constant, so its transform is precomputed and the multiplication count is the number of diagonal factors` |
| 344 | `b1df8db7` | `Row` | `Add-multiply trade` | `the minimal-multiplication algorithms have large addition matrices, which is why the Winograd kernels trade multiplications for additions` |
| | | | **Group structure used by Rader and Winograd** | |
| 345 | `096d67bc` | `Row` | `Cyclic unit groups` | `the group of units modulo N is cyclic exactly for N = 1, 2, 4, p**m and 2*p**m with p an odd prime (Gauss)` |
| 346 | `5059573e` | `Row` | `Prime powers` | `for N = p**m with p odd the units modulo N form a cyclic group of order p**(m-1)*(p - 1); the nonunits (multiples of p) form the index set of a DFT of size p**(m-1)` |
| 347 | `a8a3fa69` | `Row` | `Not cyclic` | `N = 8, 12, 15, 16, 24 have non-cyclic unit groups, so the Rader index map does not apply directly to them; Cooley-Tukey and Good-Thomas are used instead` |
| 348 | `53f3e575` | `Row` | `Euler totient` | `the cyclic convolution of the units part of a DFT of size N has length phi(N)` |
| | | | **Kolba-Parks and related prime-factor routes** | |
| 349 | `76f903ce` | `Row` | `Prime factor with Winograd kernels` | `Kolba and Parks (1977) combined the Good-Thomas index map with Winograd's short DFT kernels` |
| 350 | `cf0d59f7` | `Row` | `In-place in-order PFA` | `Burrus and Eschenbacher (1981) gave an in-place, in-order prime factor algorithm` |
| 351 | `c0479dba` | `Row` | `Agarwal-Cooley` | `the same index mappings convert long convolutions into multidimensional convolutions (Agarwal and Cooley 1977; see T14)` |
| 352 | `f5733617` | `Row` | `Number of coprime splits` | `a size N with s distinct prime factors has 2**(s-1) - 1 unordered splittings into two coprime factors both greater than 1 (for example N = 60 = 3*4*5: 3 splits 3*20, 4*15, 5*12)` |
| 353 | `709a74ee` | `Row` | `Nested Good-Thomas` | `factoring N into s pairwise coprime parts gives an s-dimensional DFT of sizes N1 x N2 x ... x Ns with no twiddle factors` |
| | | | **Stockham index maps** | |
| 354 | `3a2dd29c` | `Row` | `Stockham N = 8` | `stage 1 (n = 8, s = 1): outputs b[2p] = a[p] + a[p + 4], b[2p + 1] = (a[p] - a[p + 4])*W_8**p for p = 0..3; stage 2 (n = 4, s = 2); stage 3 (n = 2, s = 4)` |
| 355 | `18d7a9a3` | `Row` | `Autosort property` | `after the last stage (n = 1, s = N) the array holds the DFT in natural order without any permutation, verified for N = 2..1024` |


#### P03.C06 Good-Thomas index maps for named sizes (n = N2*n1 + N1*n2 mod N, k = (N2*i1)*k1 + (N1*i2)*k2 mod N with i1 = N2**(-1) mod N1 and i2 = N1**(-1) mod N2; each map checked to be a bijection and the PFA output checked against the direct DFT)  (leaves 356..363, 8 leaves)

| ord | key | kind | expression | input and output maps |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 356 | `de03e331` | `Row` | `N = 3*4 = 12` | `n = 4*n1 + 3*n2 mod 12; k = 4*k1 + 9*k2 mod 12 (i1 = 1, i2 = 3)` |
| 357 | `9f26d21d` | `Row` | `N = 3*5 = 15` | `n = 5*n1 + 3*n2 mod 15; k = 10*k1 + 6*k2 mod 15 (i1 = 2, i2 = 2)` |
| 358 | `887d6146` | `Row` | `N = 4*5 = 20` | `n = 5*n1 + 4*n2 mod 20; k = 5*k1 + 16*k2 mod 20 (i1 = 1, i2 = 4)` |
| 359 | `40b675a7` | `Row` | `N = 5*7 = 35` | `n = 7*n1 + 5*n2 mod 35; k = 21*k1 + 15*k2 mod 35 (i1 = 3, i2 = 3)` |
| 360 | `d6e3e450` | `Row` | `N = 7*9 = 63` | `n = 9*n1 + 7*n2 mod 63; k = 36*k1 + 28*k2 mod 63 (i1 = 4, i2 = 4)` |
| 361 | `c6707e29` | `Row` | `N = 8*9 = 72` | `n = 9*n1 + 8*n2 mod 72; k = 9*k1 + 64*k2 mod 72 (i1 = 1, i2 = 8)` |
| 362 | `4f8ca916` | `Row` | `N = 9*16 = 144` | `n = 16*n1 + 9*n2 mod 144; k = 64*k1 + 81*k2 mod 144 (i1 = 4, i2 = 9)` |
| 363 | `0868e75c` | `Row` | `N = 15*16 = 240` | `n = 16*n1 + 15*n2 mod 240; k = 16*k1 + 225*k2 mod 240 (i1 = 1, i2 = 15)` |


#### P03.C07 Rader data for primes (g = smallest primitive root, cyclic convolution length p - 1; every g verified by order computation)  (leaves 364..398, 35 leaves)

| ord | key | kind | expression | g, factorisation of p - 1 and Rader length class |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 364 | `1cfdfcbf` | `Row` | `p = 3` | `g = 2; p - 1 = 2; length 2: 7-smooth` |
| 365 | `1afdf999` | `Row` | `p = 5` | `g = 2; p - 1 = 2**2; length 4: 7-smooth` |
| 366 | `18fdf673` | `Row` | `p = 7` | `g = 3; p - 1 = 2*3; length 6: 7-smooth` |
| 367 | `9dd9babc` | `Row` | `p = 11` | `g = 2; p - 1 = 2*5; length 10: 7-smooth` |
| 368 | `9fd9bde2` | `Row` | `p = 13` | `g = 2; p - 1 = 2**2*3; length 12: 7-smooth` |
| 369 | `9bd9b796` | `Row` | `p = 17` | `g = 3; p - 1 = 2**4; length 16: 7-smooth` |
| 370 | `a5d9c754` | `Row` | `p = 19` | `g = 2; p - 1 = 2*3**2; length 18: 7-smooth` |
| 371 | `2fd251cd` | `Row` | `p = 23` | `g = 5; p - 1 = 2*11; length 22: contains a prime factor above 7` |
| 372 | `25d2420f` | `Row` | `p = 29` | `g = 2; p - 1 = 2**2*7; length 28: 7-smooth` |
| 373 | `31d4938a` | `Row` | `p = 31` | `g = 3; p - 1 = 2*3*5; length 30: 7-smooth` |
| 374 | `2bd48a18` | `Row` | `p = 37` | `g = 2; p - 1 = 2**2*3**2; length 36: 7-smooth` |
| 375 | `21cdbe95` | `Row` | `p = 41` | `g = 6; p - 1 = 2**3*5; length 40: 7-smooth` |
| 376 | `1fcdbb6f` | `Row` | `p = 43` | `g = 3; p - 1 = 2*3*7; length 42: 7-smooth` |
| 377 | `1bcdb523` | `Row` | `p = 47` | `g = 5; p - 1 = 2*23; length 46: contains a prime factor above 7` |
| 378 | `27d0069e` | `Row` | `p = 53` | `g = 2; p - 1 = 2**2*13; length 52: contains a prime factor above 7` |
| 379 | `1dcff6e0` | `Row` | `p = 59` | `g = 2; p - 1 = 2*29; length 58: contains a prime factor above 7` |
| 380 | `95c86503` | `Row` | `p = 61` | `g = 2; p - 1 = 2**2*3*5; length 60: 7-smooth` |
| 381 | `9bc86e75` | `Row` | `p = 67` | `g = 2; p - 1 = 2*3*11; length 66: contains a prime factor above 7` |
| 382 | `99caa9e6` | `Row` | `p = 71` | `g = 7; p - 1 = 2*5*7; length 70: 7-smooth` |
| 383 | `97caa6c0` | `Row` | `p = 73` | `g = 5; p - 1 = 2**3*3**2; length 72: 7-smooth` |
| 384 | `a1cab67e` | `Row` | `p = 79` | `g = 3; p - 1 = 2*3*13; length 78: contains a prime factor above 7` |
| 385 | `a7eb139b` | `Row` | `p = 83` | `g = 2; p - 1 = 2*41; length 82: contains a prime factor above 7` |
| 386 | `a1eb0a29` | `Row` | `p = 89` | `g = 3; p - 1 = 2**3*11; length 88: contains a prime factor above 7` |
| 387 | `abed587e` | `Row` | `p = 97` | `g = 5; p - 1 = 2**5*3; length 96: 7-smooth` |
| 388 | `8ec3ba5a` | `Row` | `p = 101` | `g = 2; p - 1 = 2**2*5**2; length 100: 7-smooth` |
| 389 | `8cc3b734` | `Row` | `p = 103` | `g = 5; p - 1 = 2*3*17; length 102: contains a prime factor above 7` |
| 390 | `88c3b0e8` | `Row` | `p = 107` | `g = 2; p - 1 = 2*53; length 106: contains a prime factor above 7` |
| 391 | `86c3adc2` | `Row` | `p = 109` | `g = 6; p - 1 = 2**2*3**3; length 108: 7-smooth` |
| 392 | `0cc0af1d` | `Row` | `p = 113` | `g = 3; p - 1 = 2**4*7; length 112: 7-smooth` |
| 393 | `78c814e6` | `Row` | `p = 127` | `g = 3; p - 1 = 2*3**2*7; length 126: 7-smooth` |
| 394 | `76c5d329` | `Row` | `p = 131` | `g = 2; p - 1 = 2*5*13; length 130: contains a prime factor above 7` |
| 395 | `42080204` | `Row` | `p = 257` | `g = 3; p - 1 = 2**8; length 256: 7-smooth` |
| 396 | `3f7c9800` | `Row` | `p = 521` | `g = 3; p - 1 = 2**3*5*13; length 520: contains a prime factor above 7` |
| 397 | `211c2b42` | `Row` | `p = 1021` | `g = 10; p - 1 = 2**2*3*5*17; length 1020: contains a prime factor above 7` |
| 398 | `6fee8490` | `Row` | `p = 65537` | `g = 3; p - 1 = 2**16; length 65536: 7-smooth` |


#### P03.C08 Bluestein padded lengths by rule (M = smallest admissible length >= 2*N - 1 within the stated smooth set)  (leaves 399..405, 7 leaves)

| ord | key | kind | expression | padded length M |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 399 | `382e44db` | `Row` | `N = 100, 2N - 1 = 199` | `powers of two: 256; 5-smooth: 200; 7-smooth: 200` |
| 400 | `534735cd` | `Row` | `N = 127, 2N - 1 = 253` | `powers of two: 256; 5-smooth: 256; 7-smooth: 256` |
| 401 | `9ebcd39c` | `Row` | `N = 1000, 2N - 1 = 1999` | `powers of two: 2048; 5-smooth: 2000; 7-smooth: 2000` |
| 402 | `5fa18b4d` | `Row` | `N = 1009, 2N - 1 = 2017` | `powers of two: 2048; 5-smooth: 2025; 7-smooth: 2025` |
| 403 | `de412a5e` | `Row` | `N = 4097, 2N - 1 = 8193` | `powers of two: 16384; 5-smooth: 8640; 7-smooth: 8232` |
| 404 | `927bec9b` | `Row` | `N = 10007, 2N - 1 = 20013` | `powers of two: 32768; 5-smooth: 20250; 7-smooth: 20160` |
| 405 | `68dbae58` | `Row` | `N = 100003, 2N - 1 = 200005` | `powers of two: 262144; 5-smooth: 202500; 7-smooth: 200704` |


#### P03.C09 Model operation counts (total real operations, count-model; FFT lengths priced with the instrumented split-radix totals; each complex product of two general numbers priced at 4 multiplications + 2 additions = 6; algorithm outputs verified against the direct DFT)  (leaves 406..408, 3 leaves)

| ord | key | kind | expression | Rader (FFT convolution of length p - 1), Bluestein (M = next power of two >= 2p - 1) and direct DFT totals |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 406 | `1afdf999` | `Row` | `p = 5` | `Rader 72 (two FFTs of length 4); Bluestein 492 (two FFTs of length 16); direct 136` |
| 407 | `9bd9b796` | `Row` | `p = 17` | `Rader 496 (two FFTs of length 16); Bluestein 2908 (two FFTs of length 64); direct 2080` |
| 408 | `42080204` | `Row` | `p = 257` | `Rader 15888 (two FFTs of length 256); Bluestein 78876 (two FFTs of length 1024); direct 524800` |


#### P03.C10 Mixed-radix Cooley-Tukey counts with the 2, 3, 4, 5-point kernels (factors taken largest first from 5, 4, 3, 2; count-model; every transform checked against the direct DFT where N <= 150)  (leaves 409..448, 40 leaves)

| ord | key | kind | expression | real multiplications, real additions, total, total/(N*log2(N)) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 409 | `46354202` | `Row` | `N = 6 = 3*2` | `16 multiplications, 40 additions, total 56, ratio 3.61` |
| 410 | `e07d9e75` | `Row` | `N = 8 = 4*2` | `4 multiplications, 52 additions, total 56, ratio 2.33` |
| 411 | `f9ad482c` | `Row` | `N = 9 = 3*3` | `40 multiplications, 80 additions, total 120, ratio 4.21` |
| 412 | `eb643487` | `Row` | `N = 10 = 5*2` | `36 multiplications, 96 additions, total 132, ratio 3.97` |
| 413 | `47d722ad` | `Row` | `N = 12 = 4*3` | `32 multiplications, 104 additions, total 136, ratio 3.16` |
| 414 | `1e94b14b` | `Row` | `N = 15 = 5*3` | `82 multiplications, 178 additions, total 260, ratio 4.44` |
| 415 | `2731ce94` | `Row` | `N = 16 = 4*4` | `24 multiplications, 144 additions, total 168, ratio 2.62` |
| 416 | `eb41a112` | `Row` | `N = 18 = 3*3*2` | `112 multiplications, 212 additions, total 324, ratio 4.32` |
| 417 | `e44cdb72` | `Row` | `N = 20 = 5*4` | `88 multiplications, 240 additions, total 328, ratio 3.79` |
| 418 | `10744114` | `Row` | `N = 24 = 4*3*2` | `104 multiplications, 280 additions, total 384, ratio 3.49` |
| 419 | `5386fd56` | `Row` | `N = 25 = 5*5` | `164 multiplications, 372 additions, total 536, ratio 4.62` |
| 420 | `5e6163eb` | `Row` | `N = 27 = 3*3*3` | `220 multiplications, 380 additions, total 600, ratio 4.67` |
| 421 | `57b7878a` | `Row` | `N = 30 = 5*3*2` | `216 multiplications, 442 additions, total 658, ratio 4.47` |
| 422 | `08fc7ed6` | `Row` | `N = 32 = 4*4*2` | `88 multiplications, 376 additions, total 464, ratio 2.90` |
| 423 | `ff593a84` | `Row` | `N = 36 = 4*3*3` | `248 multiplications, 508 additions, total 756, ratio 4.06` |
| 424 | `afab4e04` | `Row` | `N = 40 = 5*4*2` | `200 multiplications, 584 additions, total 784, ratio 3.68` |
| 425 | `d0b8c01d` | `Row` | `N = 45 = 5*3*3` | `418 multiplications, 770 additions, total 1188, ratio 4.81` |
| 426 | `6751d9c4` | `Row` | `N = 48 = 4*4*3` | `236 multiplications, 668 additions, total 904, ratio 3.37` |
| 427 | `2cd9242e` | `Row` | `N = 50 = 5*5*2` | `424 multiplications, 892 additions, total 1316, ratio 4.66` |
| 428 | `eccc003d` | `Row` | `N = 54 = 3*3*3*2` | `544 multiplications, 920 additions, total 1464, ratio 4.71` |
| 429 | `18c13115` | `Row` | `N = 60 = 5*4*3` | `448 multiplications, 1012 additions, total 1460, ratio 4.12` |
| 430 | `17ffcf6f` | `Row` | `N = 64 = 4*4*4` | `264 multiplications, 920 additions, total 1184, ratio 3.08` |
| 431 | `efeb9570` | `Row` | `N = 72 = 4*3*3*2` | `632 multiplications, 1232 additions, total 1864, ratio 4.20` |
| 432 | `c65d7514` | `Row` | `N = 75 = 5*5*3` | `784 multiplications, 1512 additions, total 2296, ratio 4.91` |
| 433 | `296001ba` | `Row` | `N = 80 = 5*4*4` | `496 multiplications, 1376 additions, total 1872, ratio 3.70` |
| 434 | `99c5b370` | `Row` | `N = 81 = 3*3*3*3` | `976 multiplications, 1568 additions, total 2544, ratio 4.95` |
| 435 | `402b2cbb` | `Row` | `N = 90 = 5*3*3*2` | `1008 multiplications, 1806 additions, total 2814, ratio 4.82` |
| 436 | `c1b1d3fb` | `Row` | `N = 96 = 4*4*3*2` | `668 multiplications, 1636 additions, total 2304, ratio 3.64` |
| 437 | `b6a210f2` | `Row` | `N = 100 = 5*5*4` | `944 multiplications, 2032 additions, total 2976, ratio 4.48` |
| 438 | `ab67686a` | `Row` | `N = 120 = 5*4*3*2` | `1106 multiplications, 2392 additions, total 3498, ratio 4.22` |
| 439 | `953c3038` | `Row` | `N = 125 = 5*5*5` | `1454 multiplications, 2902 additions, total 4356, ratio 5.00` |
| 440 | `00dfc318` | `Row` | `N = 128 = 4*4*4*2` | `712 multiplications, 2200 additions, total 2912, ratio 3.25` |
| 441 | `8db56bac` | `Row` | `N = 144 = 4*4*3*3` | `1388 multiplications, 2812 additions, total 4200, ratio 4.07` |
| 442 | `a0b91d02` | `Row` | `N = 150 = 5*5*3*2` | `1840 multiplications, 3460 additions, total 5300, ratio 4.89` |
| 443 | `be05aee3` | `Row` | `N = 180 = 5*4*3*3` | `2152 multiplications, 4040 additions, total 6192, ratio 4.59` |
| 444 | `d1531f03` | `Row` | `N = 243 = 3*3*3*3*3` | `3892 multiplications, 5996 additions, total 9888, ratio 5.13` |
| 445 | `ebf251be` | `Row` | `N = 256 = 4*4*4*4` | `1800 multiplications, 5080 additions, total 6880, ratio 3.36` |
| 446 | `7f81999f` | `Row` | `N = 360 = 5*4*3*3*2` | `4994 multiplications, 9168 additions, total 14162, ratio 4.63` |
| 447 | `4369b214` | `Row` | `N = 625 = 5*5*5*5` | `10504 multiplications, 19752 additions, total 30256, ratio 5.21` |
| 448 | `b14ccc63` | `Row` | `N = 729 = 3*3*3*3*3*3` | `14584 multiplications, 21872 additions, total 36456, ratio 5.26` |


#### P03.C11 Rader index orders (input order x[g**m mod p], output order g**(-q) mod p, g the smallest primitive root)  (leaves 449..452, 4 leaves)

| ord | key | kind | expression | g, input order, output order |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 449 | `1afdf999` | `Row` | `p = 5` | `g = 2; input order 1, 2, 4, 3; output order 1, 3, 4, 2` |
| 450 | `18fdf673` | `Row` | `p = 7` | `g = 3; input order 1, 3, 2, 6, 4, 5; output order 1, 5, 4, 6, 2, 3` |
| 451 | `9dd9babc` | `Row` | `p = 11` | `g = 2; input order 1, 2, 4, 8, 5, 10, 9, 7, 3, 6; output order 1, 6, 3, 7, 9, 10, 5, 8, 4, 2` |
| 452 | `9fd9bde2` | `Row` | `p = 13` | `g = 2; input order 1, 2, 4, 8, 3, 6, 12, 11, 9, 5, 10, 7; output order 1, 7, 10, 5, 9, 11, 12, 6, 3, 8, 4, 2` |


#### P03.C12 Good-Thomas grids for N = 15 = 3*5 (rows n1 = 0..2, columns n2 = 0..4 of the input index n = 5*n1 + 3*n2 mod 15, and rows k1, columns k2 of the output index k = 10*k1 + 6*k2 mod 15)  (leaves 453..458, 6 leaves)

| ord | key | kind | expression | entries by row |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 453 | `7e015151` | `Row` | `input row n1 = 0` | `0, 3, 6, 9, 12` |
| 454 | `7d014fbe` | `Row` | `input row n1 = 1` | `5, 8, 11, 14, 2` |
| 455 | `7c014e2b` | `Row` | `input row n1 = 2` | `10, 13, 1, 4, 7` |
| 456 | `298b96b5` | `Row` | `output row k1 = 0` | `0, 6, 12, 3, 9` |
| 457 | `288b9522` | `Row` | `output row k1 = 1` | `10, 1, 7, 13, 4` |
| 458 | `278b938f` | `Row` | `output row k1 = 2` | `5, 11, 2, 8, 14` |


### Part P04 — PART 4 REAL-INPUT AND REAL-OUTPUT FFTS AND PACKING  (leaves 459..493)


#### P04.C01 Real-input FFT principles  (leaves 459..493, 35 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Redundancy** | |
| 459 | `050fabd0` | `Row` | `Hermitian symmetry` | `for real x, X[N-k] = conj(X[k]) (k = 1..N-1), so X[0] and (N even) X[N/2] are real and N/2 + 1 complex values (N real parameters) carry all information` |
| 460 | `e7db1aa1` | `Row` | `Independent real numbers` | `a real-input DFT of length N has exactly N independent real outputs: Re X[k] for k = 0..floor(N/2) and Im X[k] for k = 1..ceil(N/2)-1` |
| 461 | `03371869` | `Row` | `Storage layouts` | `half-complex layouts store the N independent real numbers in N slots, interleaved layouts store N/2 + 1 complex values with zero imaginary parts at index 0 and N/2; the layout choice does not change the algorithm` |
| 462 | `b3c65b90` | `Row` | `Real-output (inverse)` | `the inverse of a Hermitian spectrum is real, so a real-output transform needs only the N/2 + 1 stored values` |
| 463 | `dd932cf9` | `Row` | `Savings target` | `a real-input FFT should cost about half of a complex FFT of the same length in time and storage` |
| | | | **Packing two real sequences into one complex FFT** | |
| 464 | `6714ec88` | `Row` | `Packing` | `z[n] = x[n] + i*y[n] with x, y real of length N; Z = DFT(z)` |
| 465 | `c0a33f67` | `Row` | `Unpacking X` | `X[k] = (Z[k] + conj(Z[N-k]))/2 (index N-k taken modulo N; verified N = 16)` |
| 466 | `bfa33dd4` | `Row` | `Unpacking Y` | `Y[k] = (Z[k] - conj(Z[N-k]))/(2*i) (verified N = 16)` |
| 467 | `97e31f4e` | `Row` | `Cost of two-for-one` | `one complex FFT of length N plus about 2*N real additions (N/2 + 1 independent complex outputs each) replaces two real-input FFTs` |
| 468 | `a9c6add1` | `Row` | `Stereo audio` | `spectra of the left and right channels are obtained from one complex FFT of left + i*right` |
| 469 | `d69bcdf8` | `Row` | `Inverse two-for-one` | `two real signals x, y with Hermitian spectra X, Y are recovered by one complex inverse FFT of X + i*Y: real part x, imaginary part y` |
| 470 | `cee69ab6` | `Row` | `Two real convolutions` | `real convolutions x*h1 and x*h2 are obtained with one complex pair of FFTs by packing h1 + i*h2` |
| | | | **Packing one real sequence of length N into a complex FFT of length N/2** | |
| 471 | `15bfe19c` | `Row` | `Even-odd packing` | `z[n] = x[2n] + i*x[2n+1] (n = 0..N/2-1), Z = DFT_(N/2)(z)` |
| 472 | `33d0c199` | `Row` | `Even and odd spectra` | `E[k] = (Z[k] + conj(Z[N/2-k]))/2 and O[k] = (Z[k] - conj(Z[N/2-k]))/(2*i) are the DFTs of the even-index and odd-index subsequences` |
| 473 | `5f594fad` | `Row` | `Reconstruction` | `X[k] = E[k] + W_N**k * O[k] and X[k + N/2] = E[k] - W_N**k * O[k] for k = 0..N/2-1 (verified N = 8..128)` |
| 474 | `3f3ca751` | `Row` | `Zero and Nyquist` | `X[0] = Re Z[0] + Im Z[0] and X[N/2] = Re Z[0] - Im Z[0] (both real)` |
| 475 | `4a48c5b4` | `Row` | `Fold symmetry` | `the outputs for k and N/2 - k are computed together, so the post-processing loop runs over k = 1..N/4 only` |
| 476 | `6029fa18` | `Row` | `Post-processing cost` | `7*N/2 - 6 real operations (halving factors absorbed in the twiddles) in the instrumented implementation` |
| 477 | `41345402` | `Row` | `Total real FFT cost` | `split-radix of length N/2 plus post-processing gives 2*N*log2(N) - 3*N/2 + 2 real operations (instrumented exact for N = 8..4096)` |
| 478 | `64819f40` | `Row` | `Comparison with complex` | `the real FFT costs 53.9 percent of the complex split-radix FFT of the same size at N = 2048 (41986 against 77832 real operations) and 53.6 percent at N = 4096 (92162 against 172040)` |
| 479 | `58f879ce` | `Row` | `Memory` | `N real words in place for the real-input transform` |
| | | | **Real-output (inverse) algorithm** | |
| 480 | `00013812` | `Row` | `Inverse packing` | `E[k] = (X[k] + X[k + N/2])/2 and O[k] = (X[k] - X[k + N/2])*W_N**(-k)/2, then Z[k] = E[k] + i*O[k] (k = 0..N/2-1)` |
| 481 | `d8a046d6` | `Row` | `Inverse of packed transform` | `z = IDFT_(N/2)(Z); x[2n] = Re z[n] and x[2n+1] = Im z[n] (verified N = 64, error 2.7e-14)` |
| 482 | `782158c0` | `Row` | `Real-output cost` | `the same operation count as the real-input FFT: the transposed algorithm` |
| 483 | `7f6e4a9d` | `Row` | `Hermitian input requirement` | `the real-output transform assumes X[N-k] = conj(X[k]); the imaginary parts of X[0] and X[N/2] are ignored` |
| 484 | `949fad04` | `Row` | `Round trip` | `real-input FFT followed by the scaled real-output FFT returns the input: x -> X -> N*x, with the usual 1/N scaling` |
| | | | **Alternative real-data routes** | |
| 485 | `96e2fe90` | `Row` | `Bruun algorithm` | `Bruun's polynomial factorisation algorithm keeps arithmetic real until the last stage and was proposed for real data` |
| 486 | `432dd584` | `Row` | `Real split-radix` | `split-radix specialised to real data (Sorensen, Jones, Heideman and Burrus, IEEE Trans. ASSP 35, 1987) roughly halves the operation count of the complex algorithm at the cost of irregular data flow` |
| 487 | `6316cf90` | `Row` | `Discrete Hartley route` | `the Hartley transform H[k] = sum x[n]*(cos(2*pi*n*k/N) + sin(2*pi*n*k/N)) equals Re X[k] - Im X[k] for real x (verified N = 16); it was once believed faster but a specialised real-input FFT is as fast` |
| 488 | `0528458d` | `Row` | `DCT-II via FFT` | `for the DCT-II C[k] = 2*sum x[n]*cos(pi*(2n+1)*k/(2N)) permute v = (x[0], x[2], ..., x[N-2], x[N-1], x[N-3], ..., x[1]) and use C[k] = 2*Re(exp(-i*pi*k/(2N)) * DFT_N(v)[k]) (Makhoul; verified N = 16; see T06)` |
| 489 | `7aa2c6bf` | `Row` | `Real even input` | `for real symmetric x[n] = x[N-n] the spectrum is real and even, so the transform reduces to a DCT-I on N/2 + 1 points (verified N = 16)` |
| 490 | `51450cca` | `Row` | `Real odd input` | `for real antisymmetric x[n] = -x[N-n] the spectrum is purely imaginary and odd` |
| 491 | `f6c4f3f9` | `Row` | `Short real kernels` | `real 2-point transform: X0 = x0 + x1, X1 = x0 - x1; real 4-point transform: X0 = (x0 + x2) + (x1 + x3), X2 = (x0 + x2) - (x1 + x3), X1 = (x0 - x2) - i*(x1 - x3), X3 = conj(X1), 6 real additions in total` |
| 492 | `1e07a105` | `Row` | `Real multiple sequences` | `M real sequences are transformed with M/2 complex FFTs (M even)` |
| 493 | `72925753` | `Row` | `Real FFT of odd length` | `the even-odd packing needs even N; for odd N a complex algorithm (mixed radix, Rader or Bluestein) is applied to the real data and only the outputs 0..(N-1)/2 are kept` |


### Part P05 — PART 5 BIT-REVERSAL AND DIGIT-REVERSAL PERMUTATIONS  (leaves 494..535)


#### P05.C01 Definitions, counts and algorithms  (leaves 494..519, 26 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Definitions** | |
| 494 | `5b20cc5a` | `Row` | `Bit reversal` | `for N = 2**L the permutation rev(i) = sum_(j=0..L-1) b_j*2**(L-1-j) when i = sum_j b_j*2**j` |
| 495 | `c8c2fb9d` | `Row` | `Digit reversal base b` | `for N = b**m the permutation reversing the m base-b digits of i` |
| 496 | `3518a98d` | `Row` | `Mixed-radix reversal` | `for N = r_0*r_1*...*r_(m-1) with i = d_0 + r_0*(d_1 + r_1*(d_2 + ...)) the reversed index is d_(m-1) + r_(m-1)*(d_(m-2) + r_(m-2)*(...)), i.e. digits reversed together with the radix order` |
| 497 | `1d6d4fbd` | `Row` | `Where needed` | `in-place DIT needs bit-reversed input; in-place DIF produces bit-reversed output; radix-r in-place algorithms need base-r digit reversal` |
| 498 | `b036d0f4` | `Row` | `Involution` | `bit reversal and base-b digit reversal are involutions (rev(rev(i)) = i), so the permutation consists of fixed points and 2-cycles (verified N = 2..4096)` |
| 499 | `798c6842` | `Row` | `Mixed radix not involution` | `mixed-radix reversal with radix sequence r is an involution exactly when r is a palindrome (r = (2,3,2), (4,2,4) are; (2,3,4), (2,2,3), (5,2) are not); the inverse of the reversal for r is the reversal for the reversed sequence (verified)` |
| 500 | `a4dfd12a` | `Row` | `Matrix form` | `B_N = (I_2 kron B_(N/2))*Pi_N with Pi_N the even-odd sort permutation (verified N = 4..1024); equivalently a product of L stride (perfect shuffle) permutations` |
| 501 | `b3aa3ec9` | `Row` | `Recursive table` | `rev(0) = 0 and rev(i) = (rev(floor(i/2)) >> 1) + (i mod 2)*N/2 builds the whole table in O(N) (verified N = 2..4096)` |
| | | | **Counts** | |
| 502 | `e1dcb7fe` | `Row` | `Bit-reversal fixed points` | `the palindromic bit strings: 2**ceil(L/2) fixed points (verified L = 1..14 and tabulated up to L = 20)` |
| 503 | `c1063393` | `Row` | `Number of swaps` | `(N - 2**ceil(L/2))/2 transpositions turn the input into bit-reversed order (verified); fraction of elements moved tends to 1` |
| 504 | `241d3b68` | `Row` | `Base-b fixed points` | `b**ceil(m/2) fixed points for digit reversal of m base-b digits (verified for (b,m) = (3,5), (4,5), (5,4), (8,4), (10,4))` |
| 505 | `21b39293` | `Row` | `Number of 2-cycles` | `(N - b**ceil(m/2))/2 exchanged pairs for base-b digit reversal` |
| 506 | `195552d6` | `Row` | `Table size` | `the index table needs N words; the swap list needs about N/2 pairs` |
| 507 | `85e74ec2` | `Row` | `Permutation cost` | `the bit reversal costs O(N) element moves (or N/2 swaps) against N*log2(N)/2 butterflies, a small fraction of the arithmetic but poor cache behaviour` |
| | | | **Algorithms** | |
| 508 | `02605edb` | `Row` | `Per-index reversal` | `compute rev(i) by L shift-and-mask steps: O(N*L) total; with a 256-entry byte table, O(N*L/8)` |
| 509 | `4eeb33a5` | `Row` | `Reversed counter` | `maintain r = rev(i) while i increments by 1: m = N/2; while (r and m): r ^= m, m >>= 1; then r \|= m (Gold-Rader counter)` |
| 510 | `af55e118` | `Row` | `Reversed counter cost` | `the loop steps over a full pass of N - 1 increments total exactly 2*N - L - 2 (verified N = 4..1024), so the amortised cost is below 2 steps per increment` |
| 511 | `1632b541` | `Row` | `Evans digit reversal` | `in-place digit reversal swaps x[i] and x[rev(i)] only when i < rev(i) and computes rev(i) incrementally (Evans, IEEE Trans. ASSP 1987)` |
| 512 | `64f3c919` | `Row` | `Karp survey` | `Karp (SIAM Review 38, 1996) surveyed and timed many bit-reversal methods on uniprocessors, with table, recursion and blocking variants` |
| 513 | `5cc3c4cc` | `Row` | `Blocked bit reversal (COBRA)` | `the cache-optimal bit reversal of Carter and Gatlin (FOCS 1998) copies through a small buffer so that both the source and destination are accessed in cache-line blocks` |
| 514 | `ec66083b` | `Row` | `Out-of-place reversal` | `writing y[rev(i)] = x[i] with sequential reads and scattered writes (or the reverse) needs no swap test but needs a second array` |
| 515 | `f6da7e90` | `Row` | `Stockham alternative` | `the Stockham autosort FFT avoids the permutation completely at the price of a second buffer` |
| 516 | `79170c30` | `Row` | `DIF-DIT pairing` | `a convolution (DIF forward, pointwise product, DIT inverse) needs no permutation at all` |
| 517 | `21603e75` | `Row` | `Digit reversal for radix 4` | `in-place radix-4 outputs appear in base-4 digit-reversed order, which differs from bit reversal (for example N = 16: 0, 4, 8, 12, 1, 5, ... against 0, 8, 4, 12, 2, ...)` |
| 518 | `c3fd6b5e` | `Row` | `Pairing property` | `bit reversal of a radix-2 DIT with N = 4**m is not the base-4 digit reversal, since the base-4 reversal moves 2-bit digits as units and keeps the order of the bits inside each digit` |
| 519 | `774e53ce` | `Row` | `Transposition link` | `for N = 2**L with L even and N1 = 2**(L/2), writing i = (hi, lo) in two halves of L/2 bits gives rev(i) = (rev(lo), rev(hi)): the permutation transposes the N1 x N1 index matrix and bit-reverses both its row and its column index` |


#### P05.C02 Permutation tables (index i -> reversed index; every table checked by recomputation and by the involution property where stated)  (leaves 520..527, 8 leaves)

| ord | key | kind | expression | values of i -> rev(i) for i = 0, 1, 2, ... |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 520 | `2fe48680` | `Row` | `bit reversal, N = 8 (L = 3)` | `0, 4, 2, 6, 1, 5, 3, 7` |
| 521 | `5d33080c` | `Row` | `bit reversal, N = 16 (L = 4)` | `0, 8, 4, 12, 2, 10, 6, 14, 1, 9, 5, 13, 3, 11, 7, 15` |
| 522 | `32a6e576` | `Row` | `base-4 digit reversal, N = 16` | `0, 4, 8, 12, 1, 5, 9, 13, 2, 6, 10, 14, 3, 7, 11, 15` |
| 523 | `67bea76f` | `Row` | `base-3 digit reversal, N = 9` | `0, 3, 6, 1, 4, 7, 2, 5, 8` |
| 524 | `2937ff57` | `Row` | `base-3 digit reversal, N = 27` | `0, 9, 18, 3, 12, 21, 6, 15, 24, 1, 10, 19, 4, 13, 22, 7, 16, 25, 2, 11, 20, 5, 14, 23, 8, 17, 26` |
| 525 | `50cfd887` | `Row` | `mixed radix (2,3) reversal, N = 6` | `0, 3, 1, 4, 2, 5` |
| 526 | `1b91d5df` | `Row` | `mixed radix (3,2) reversal, N = 6` | `0, 2, 4, 1, 3, 5` |
| 527 | `01857c15` | `Row` | `mixed radix (2,3,4) reversal, N = 24` | `0, 12, 4, 16, 8, 20, 1, 13, 5, 17, 9, 21, 2, 14, 6, 18, 10, 22, 3, 15, 7, 19, 11, 23` |


#### P05.C03 Bit-reversal swap counts (fixed points 2**ceil(L/2), exchanged pairs (N - fixed)/2, verified by enumeration for N up to 2**20)  (leaves 528..535, 8 leaves)

| ord | key | kind | expression | fixed points and swaps |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 528 | `70cdb53a` | `Row` | `N = 2**3 = 8` | `4 fixed points, 2 swaps (0.2500 swaps per element)` |
| 529 | `5ff4d4b2` | `Row` | `N = 2**4 = 16` | `4 fixed points, 6 swaps (0.3750 swaps per element)` |
| 530 | `9d194e15` | `Row` | `N = 2**6 = 64` | `8 fixed points, 28 swaps (0.4375 swaps per element)` |
| 531 | `1880ec92` | `Row` | `N = 2**8 = 256` | `16 fixed points, 120 swaps (0.4688 swaps per element)` |
| 532 | `580ffc69` | `Row` | `N = 2**10 = 1024` | `32 fixed points, 496 swaps (0.4844 swaps per element)` |
| 533 | `184cb46b` | `Row` | `N = 2**12 = 4096` | `64 fixed points, 2016 swaps (0.4922 swaps per element)` |
| 534 | `e908b121` | `Row` | `N = 2**16 = 65536` | `256 fixed points, 32640 swaps (0.4980 swaps per element)` |
| 535 | `befecc94` | `Row` | `N = 2**20 = 1048576` | `1024 fixed points, 523776 swaps (0.4995 swaps per element)` |


### Part P06 — PART 6 TWIDDLE FACTORS: GENERATION, ACCURACY AND TABLES  (leaves 536..605)


#### P06.C01 Twiddle factor symmetries and structure  (leaves 536..565, 30 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Symmetries of the twiddle factor** | |
| 536 | `6615c5c8` | `Row` | `Periodicity` | `W_N**(k + N) = W_N**k` |
| 537 | `ec2425ef` | `Row` | `Half-period sign` | `W_N**(k + N/2) = -W_N**k (N even)` |
| 538 | `29920dc9` | `Row` | `Quarter rotation` | `W_N**(k + N/4) = -i*W_N**k (N divisible by 4)` |
| 539 | `ab049234` | `Row` | `Conjugation` | `W_N**(N - k) = conj(W_N**k)` |
| 540 | `971574c4` | `Row` | `Reflection` | `W_N**(N/2 - k) = -conj(W_N**k)` |
| 541 | `8c4180ff` | `Row` | `Octant reduction` | `every W_N**k is obtained from the angle 2*pi*j/N with 0 <= j <= N/8 by a swap of cos and sin, a conjugation or a sign change (N divisible by 8)` |
| 542 | `8a93ad99` | `Row` | `Composition` | `W_N**(a*b) = (W_N**a)**b and W_(N*m)**(m*k) = W_N**k` |
| 543 | `10d95bc3` | `Row` | `Radix-2 equivalences` | `W_(2**s)**j = W_N**(j*N/2**s): all stages of a radix-2 FFT use the one table W_N**j, j < N/2` |
| 544 | `3c8f0133` | `Row` | `Distinct twiddle count` | `a radix-2 FFT of size N uses N/2 distinct twiddles W_N**j (j < N/2); radix-4 uses W_N**(j*k) for j = 1..3 and k < N/4` |
| 545 | `dccd3b76` | `Row` | `Trivial twiddles` | `W_N**0 = 1 and W_N**(N/4) = -i, W_N**(N/2) = -1, W_N**(3N/4) = i cost no multiplication; W_N**(N/8) multiples cost 2 multiplications and 2 additions` |
| 546 | `58b2492c` | `Row` | `Matrix twiddles` | `the four-step algorithm multiplies by the N1 x N2 matrix W_N**(a*k2) between the two FFT passes; entries are generated by products of two row vectors or by a table of N/2 entries` |
| 547 | `b8cb6b5b` | `Row` | `Twiddle role in Cooley-Tukey` | `the twiddle W_N**(n1*k2) is the only place where the N-point structure enters; Good-Thomas has none` |
| | | | **Methods of generation** | |
| 548 | `dbc13bd6` | `Row` | `Direct evaluation` | `cos and sin of 2*pi*k/N computed independently for each k: error about 1e-15 for every k (measured maximum 7.1e-16 for N = 2**10, 7.5e-16 for N = 2**16 against a 50-digit reference), the cost being one sincos per entry` |
| 549 | `6b6f5428` | `Row` | `Why direct is not exact` | `the floating-point angle 2*pi*k/N carries a relative error of about 1e-16 amplified by the angle (up to 2*pi), giving an absolute twiddle error up to about 7e-16` |
| 550 | `dc54df32` | `Row` | `Octant table with exact reduction` | `evaluate cos and sin only for the angles 2*pi*j/N with j <= N/8 and fill the rest by symmetry: measured maximum error 1.6e-16 for N = 2**10, 2**14, 2**16 (the correctly rounded value of a unit-modulus number is at best about 1.1e-16 per component)` |
| 551 | `a4c81e3c` | `Row` | `Naive complex recurrence` | `w[k+1] = w[k]*w[1]: errors grow roughly linearly in k; measured maximum errors 3.5e-14 (N = 2**10), 6.8e-13 (N = 2**14), 1.4e-12 (N = 2**16)` |
| 552 | `9208b8eb` | `Row` | `Trigonometric recurrence (Singleton)` | `cos(t + d) = cos t - (a*cos t + b*sin t) and sin(t + d) = sin t - (a*sin t - b*cos t) with a = 2*sin(d/2)**2 and b = sin(d) (a avoids the cancellation in 1 - cos d); measured maximum errors 9.5e-16 (N = 2**10), 4.3e-15 (N = 2**14), 1.5e-14 (N = 2**16)` |
| 553 | `ea989730` | `Row` | `Repeated subdivision` | `w[p + m] = w[p]*w[m] for 0 <= m < p with the anchors w[p] = exp(-2*pi*i*p/N) evaluated directly for p = 1, 2, 4, ...: each entry has only about log2(N) rounding errors; measured maximum errors 5.0e-16 (N = 2**10), 5.5e-16 (N = 2**14), 6.0e-16 (N = 2**16)` |
| 554 | `778e4891` | `Row` | `Buneman recurrence` | `Buneman (Proc. IEEE 75, 1987) published a stable online recurrence for the sines or cosines of successive angles` |
| 555 | `bc932ffe` | `Row` | `Error growth summary` | `measured max twiddle errors: the naive recurrence grows roughly linearly with N; the Singleton recurrence is one to two orders of magnitude smaller but still grows with N; repeated subdivision and octant tables are flat in N` |
| 556 | `a2e83fa2` | `Row` | `Effect on FFT accuracy` | `with accurate twiddles the rms relative error of the FFT is about 4e-16 at N = 1024 and 5e-16 at N = 8192; with the naive recurrence 9.6e-15 and 2.7e-14 (measured against a 40-digit reference, uniform(-1,1) complex data)` |
| 557 | `151397a5` | `Row` | `Table versus recurrence in practice` | `precomputed tables of accurate twiddles are used by FFT libraries because the FFT accuracy is very sensitive to twiddle errors` |
| 558 | `e17fffc7` | `Row` | `Tasche-Zeuner` | `Tasche and Zeuner (2002) proved improved rounding-error bounds for FFTs with precomputed twiddle factors computed by several standard methods` |
| 559 | `78c71057` | `Row` | `Twiddle memory` | `N/2 complex double entries = 8*N bytes for the half table; the octant table needs about N/4 doubles = 2*N bytes` |
| 560 | `493e6a14` | `Row` | `Cache effect` | `in large transforms the stride access to the twiddle table in the early (long-stride) stages causes cache misses; multi-level or on-the-fly twiddle generation trades memory for flops` |
| 561 | `8ed0160e` | `Row` | `On-the-fly products` | `writing m = m1*B + m2 gives W_N**m = W_N**(B*m1) * W_N**m2, so two tables of about sqrt(N) entries each give any twiddle with one complex multiplication` |
| | | | **Fixed point and scaled twiddles** | |
| 562 | `63a90f6e` | `Row` | `Coefficient quantisation` | `B-bit fixed-point twiddles carry an error up to 2**(-B-1) per component, which adds noise comparable to the data rounding noise` |
| 563 | `1cc97e0f` | `Row` | `Scaled twiddles` | `cos(t)*(1 - i*tan(t)) or sin(t)*(cot(t) - i): the real scale factors are folded into later stages (tangent FFT)` |
| 564 | `425f92e4` | `Row` | `Three-multiplication products` | `the Gauss form c*(a + b), a*(d - c), b*(c + d) needs the precomputed constants c, d - c, c + d per twiddle` |
| 565 | `8ae01575` | `Row` | `Hardware CORDIC` | `CORDIC generates cos and sin by shifts and adds and is used in hardware FFT when memory is scarce` |


#### P06.C02 Closed forms and values of the first twiddle W_N**1 = cos(2*pi/N) - i*sin(2*pi/N) (every closed form compared with cmath to 1e-15)  (leaves 566..575, 10 leaves)

| ord | key | kind | expression | W_N**1 closed form and numerical value |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 566 | `3faf9215` | `Row` | `N = 3` | `-1/2 - i*sqrt(3)/2 = -0.500000000000 - 0.866025403784i` |
| 567 | `38af8710` | `Row` | `N = 4` | `-i = 0.000000000000 - 1.000000000000i` |
| 568 | `39af88a3` | `Row` | `N = 5` | `(sqrt(5) - 1)/4 - i*sqrt(10 + 2*sqrt(5))/4 = 0.309016994375 - 0.951056516295i` |
| 569 | `3aaf8a36` | `Row` | `N = 6` | `1/2 - i*sqrt(3)/2 = 0.500000000000 - 0.866025403784i` |
| 570 | `44af99f4` | `Row` | `N = 8` | `(1 - i)/sqrt(2) = 0.707106781187 - 0.707106781187i` |
| 571 | `fa5de90d` | `Row` | `N = 10` | `(sqrt(5) + 1)/4 - i*sqrt(10 - 2*sqrt(5))/4 = 0.809016994375 - 0.587785252292i` |
| 572 | `f85de5e7` | `Row` | `N = 12` | `sqrt(3)/2 - i/2 = 0.866025403784 - 0.500000000000i` |
| 573 | `f45ddf9b` | `Row` | `N = 16` | `sqrt(2 + sqrt(2))/2 - i*sqrt(2 - sqrt(2))/2 = 0.923879532511 - 0.382683432365i` |
| 574 | `3baf8bc9` | `Row` | `N = 7` | `cos(2*pi/7) = 0.623489801859 and sin(2*pi/7) = 0.781831482468 (cos(2*pi/7) is a root of 8*x**3 + 4*x**2 - 4*x - 1 = 0)` |
| 575 | `45af9b87` | `Row` | `N = 9` | `cos(2*pi/9) = 0.766044443119 and sin(2*pi/9) = 0.642787609687 (cos(2*pi/9) is a root of 8*x**3 - 6*x + 1 = 0)` |


#### P06.C03 Twiddle table sizes with symmetry reductions for N = 2**L (the octant rebuild reproduces all N twiddles for N = 2**10, 2**14, 2**16 with maximum error 1.6e-16 against a 50-digit reference)  (leaves 576..582, 7 leaves)

| ord | key | kind | expression | number of stored entries and rule |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 576 | `2bf5ab10` | `Row` | `full table` | `N complex entries W_N**k, k = 0..N-1` |
| 577 | `49612fb2` | `Row` | `half table (sign symmetry)` | `N/2 entries: W_N**(k + N/2) = -W_N**k` |
| 578 | `7dab92e1` | `Row` | `quarter table (conjugate and rotation)` | `N/4 + 1 complex entries: W_N**(N/2 - k) = -conj(W_N**k) and W_N**(k + N/4) = -i*W_N**k` |
| 579 | `c69ec780` | `Row` | `quarter-wave cosine table` | `N/4 + 1 real entries cos(2*pi*k/N), k = 0..N/4, with sin(2*pi*k/N) = cos(2*pi*(N/4 - k)/N)` |
| 580 | `66b7b0f6` | `Row` | `octant table` | `N/8 + 1 complex entries (cos and sin of the angles 2*pi*k/N, k = 0..N/8) with index reduction k -> N/4 - k swapping cos and sin (N divisible by 8)` |
| 581 | `1782e1c6` | `Row` | `octant table in reals` | `2*(N/8 + 1) real numbers = N/4 + 2 reals` |
| 582 | `d1106365` | `Row` | `three-multiplication tables` | `storing c, c + d, d - c per twiddle needs 3 reals per entry: 1.5 times the real storage of the half table` |


#### P06.C04 Numerical twiddle tables (cos and -sin of 2*pi*k/N to 9 digits, W_N**k = cos - i*sin; the symmetric half k > N/2 follows from W_N**(N - k) = conj(W_N**k))  (leaves 583..605, 23 leaves)

| ord | key | kind | expression | W_N**k |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 583 | `0ca2a967` | `Row` | `N = 5, k = 0` | `1.000000000 + 0.000000000i` |
| 584 | `0ba2a7d4` | `Row` | `N = 5, k = 1` | `0.309016994 - 0.951056516i` |
| 585 | `0ea2ac8d` | `Row` | `N = 5, k = 2` | `-0.809016994 - 0.587785252i` |
| 586 | `c87297d9` | `Row` | `N = 7, k = 0` | `1.000000000 + 0.000000000i` |
| 587 | `c7729646` | `Row` | `N = 7, k = 1` | `0.623489802 - 0.781831482i` |
| 588 | `c67294b3` | `Row` | `N = 7, k = 2` | `-0.222520934 - 0.974927912i` |
| 589 | `c5729320` | `Row` | `N = 7, k = 3` | `-0.900968868 - 0.433883739i` |
| 590 | `03a8bdfb` | `Row` | `N = 12, k = 0` | `1.000000000 + 0.000000000i` |
| 591 | `02a8bc68` | `Row` | `N = 12, k = 1` | `0.866025404 - 0.500000000i` |
| 592 | `05a8c121` | `Row` | `N = 12, k = 2` | `0.500000000 - 0.866025404i` |
| 593 | `04a8bf8e` | `Row` | `N = 12, k = 3` | `0.000000000 - 1.000000000i` |
| 594 | `07a8c447` | `Row` | `N = 12, k = 4` | `-0.500000000 - 0.866025404i` |
| 595 | `06a8c2b4` | `Row` | `N = 12, k = 5` | `-0.866025404 - 0.500000000i` |
| 596 | `09a8c76d` | `Row` | `N = 12, k = 6` | `-1.000000000 + 0.000000000i` |
| 597 | `a27d8c0f` | `Row` | `N = 16, k = 0` | `1.000000000 + 0.000000000i` |
| 598 | `a17d8a7c` | `Row` | `N = 16, k = 1` | `0.923879533 - 0.382683432i` |
| 599 | `a47d8f35` | `Row` | `N = 16, k = 2` | `0.707106781 - 0.707106781i` |
| 600 | `a37d8da2` | `Row` | `N = 16, k = 3` | `0.382683432 - 0.923879533i` |
| 601 | `9e7d85c3` | `Row` | `N = 16, k = 4` | `0.000000000 - 1.000000000i` |
| 602 | `9d7d8430` | `Row` | `N = 16, k = 5` | `-0.382683432 - 0.923879533i` |
| 603 | `a07d88e9` | `Row` | `N = 16, k = 6` | `-0.707106781 - 0.707106781i` |
| 604 | `9f7d8756` | `Row` | `N = 16, k = 7` | `-0.923879533 - 0.382683432i` |
| 605 | `aa7d98a7` | `Row` | `N = 16, k = 8` | `-1.000000000 + 0.000000000i` |


### Part P07 — PART 7 THE INVERSE FFT: CONJUGATION, INDEX REVERSAL AND SWAP TRICKS  (leaves 606..638)


#### P07.C01 Inverse transform formulas and the three reuse tricks  (leaves 606..638, 33 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Definition and scaling** | |
| 606 | `7777a3f7` | `Row` | `Inverse DFT` | `x[n] = (1/N) * sum_(k=0..N-1) X[k] * W_N**(-n*k) when X[k] = sum_(n) x[n]*W_N**(n*k)` |
| 607 | `ee0870e2` | `Row` | `Inverse FFT algorithm` | `any forward FFT algorithm becomes an inverse algorithm by replacing every twiddle W_N**m by its conjugate W_N**(-m) and scaling the result by 1/N` |
| 608 | `378fca24` | `Row` | `Cost of the inverse` | `exactly the operation counts of the forward algorithm (the conjugate twiddles have the same cost class), plus 2*N real multiplications by 1/N unless the scale is folded elsewhere` |
| 609 | `eaea7f6c` | `Row` | `Scaling convention A` | `forward unnormalised, inverse with 1/N: the most common convention for a transform pair` |
| 610 | `edea8425` | `Row` | `Scaling convention B` | `forward with 1/N, inverse unnormalised: the Fourier-series coefficient convention` |
| 611 | `ecea8292` | `Row` | `Scaling convention C` | `both directions with 1/sqrt(N): unitary pair, preserves the Euclidean norm (sum abs(x)**2 = sum abs(X)**2, verified N = 64 to 3e-14)` |
| 612 | `e00f19d3` | `Row` | `Unnormalised round trip` | `applying the unnormalised forward and inverse transforms multiplies the data by N` |
| 613 | `fcfb458a` | `Row` | `Scale folding` | `the 1/N factor can be folded into the last stage, into a pointwise filter response, or into the twiddle table (for example when a convolution multiplies spectra)` |
| 614 | `339a43fc` | `Row` | `Power-of-two scaling` | `when N is a power of two, 1/N is exact in floating point and does not add rounding error` |
| | | | **Trick 1: conjugation** | |
| 615 | `dfc1d0bb` | `Row` | `Identity` | `x = (1/N) * conj( F( conj(X) ) )` |
| 616 | `5ed68c29` | `Row` | `Proof` | `conj(sum_k conj(X[k])*W_N**(n*k)) = sum_k X[k]*conj(W_N**(n*k)) = sum_k X[k]*W_N**(-n*k)` |
| 617 | `f46f660c` | `Row` | `Exactness in floating point` | `the complex conjugation only flips signs, so the output equals bit for bit a transform with conjugate twiddles (verified bitwise, N = 256)` |
| 618 | `7b112357` | `Row` | `Cost of the trick` | `2*N sign changes (free if folded into additions and subtractions) and no extra table` |
| 619 | `12ae91e5` | `Row` | `Non-power-of-two sizes` | `the identity holds for every N, tested for N = 12, 15, 30 with errors below 1e-14` |
| | | | **Trick 2: index reversal** | |
| 620 | `381bf98e` | `Row` | `Identity A` | `x[n] = (1/N) * F(X_rev)[n] with X_rev[k] = X[(-k) mod N]` |
| 621 | `1528b2c7` | `Row` | `Proof of A` | `sum_k X[(-k) mod N]*W_N**(n*k) = sum_m X[m]*W_N**(-n*m) with m = -k` |
| 622 | `371bf7fb` | `Row` | `Identity B` | `x[n] = (1/N) * F(X)[(-n) mod N] (reverse the output instead of the input)` |
| 623 | `1628b45a` | `Row` | `Proof of B` | `F(X)[(-n) mod N] = sum_k X[k]*W_N**(-n*k)` |
| 624 | `68887f58` | `Row` | `Cost` | `a data permutation of N - 1 elements (or N/2 swaps), or just reading the array in reverse order` |
| 625 | `a363d671` | `Row` | `Numerical equality` | `both versions agree with the inverse to rounding level (maximum differences about 3e-14 for N = 256 and entries of modulus below 1.5)` |
| 626 | `9b4bb78a` | `Row` | `Forward twice` | `F(F(x))[n] = N*x[(-n) mod N]: the forward transform applied twice reverses the sequence and scales by N (verified N = 64), so F**(-1) = (1/N)*F*R with R the reversal` |
| | | | **Trick 3: swapping real and imaginary parts** | |
| 627 | `227a911e` | `Row` | `Swap operator` | `swap(a + i*b) = b + i*a = i*conj(a + i*b)` |
| 628 | `dfc1d0bb` | `Row` | `Identity` | `x = (1/N) * swap( F( swap(X) ) )` |
| 629 | `5ed68c29` | `Row` | `Proof` | `swap(F(swap(X))) = i*conj(F(i*conj(X))) = i*conj(i)*conj(F(conj(X))) = conj(F(conj(X))), which is trick 1` |
| 630 | `e607fd7f` | `Row` | `Exactness` | `swapping stores the two floats in the opposite order (no arithmetic): equal bit for bit to the conjugation trick (verified N = 256)` |
| 631 | `ba1c5c94` | `Row` | `Use` | `libraries that provide only a forward kernel on interleaved (re, im) arrays reuse it as the inverse by swapping the roles of the two components, with no arithmetic` |
| 632 | `a92b4b45` | `Row` | `Real and imaginary arrays` | `with separate re and im arrays the inverse is obtained by passing the arrays in swapped positions: inverse(re, im) = forward(im, re) with the outputs also swapped` |
| | | | **Properties** | |
| 633 | `da525361` | `Row` | `Round trip accuracy` | `IFFT(FFT(x)) reproduces x to relative l2 error 2.6e-16 (N = 64), 3.9e-16 (N = 1024), 4.8e-16 (N = 16384), 5.2e-16 (N = 65536) for uniform(-1,1) complex data (measured)` |
| 634 | `ff4b6bb2` | `Row` | `Fourth power` | `F**4 = N**2 * I, hence four forward transforms with no normalisation multiply by N**2` |
| 635 | `99fb44e2` | `Row` | `Unitary property` | `F/sqrt(N) is unitary; its inverse is the conjugate transpose, which equals the conjugate matrix because F is symmetric` |
| 636 | `0d37d2fb` | `Row` | `Inverse of a DIF forward transform` | `the inverse of the DIF transform (natural-order input, bit-reversed output) is the DIT algorithm with conjugate twiddles taking bit-reversed input to natural output, so a forward-inverse pair needs no permutation` |
| 637 | `ac56e569` | `Row` | `Inverse real FFT` | `the real-output transform is the transpose of the real-input transform with the Hermitian half spectrum and the 1/N scaling (see the real FFT part)` |
| 638 | `9ff2be07` | `Row` | `Inverse Bluestein and Rader` | `Bluestein and Rader inverses use conjugate chirps and conjugate roots, or the conjugation trick on the forward routine` |


### Part P08 — PART 8 MEMORY AND CACHE BEHAVIOUR: CACHE-OBLIVIOUS, FOUR-STEP, SIX-STEP, I/O COMPLEXITY  (leaves 639..679)


#### P08.C01 Memory models and I/O complexity  (leaves 639..658, 20 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Models** | |
| 639 | `64e25efc` | `Row` | `Two-level I/O model` | `a fast memory of M words and a slow memory with transfers in blocks (cache lines) of B words; cost is the number of block transfers (Aggarwal-Vitter 1988)` |
| 640 | `cbc6d332` | `Row` | `Ideal-cache model` | `cache of Z words, lines of L words, fully associative with optimal (or LRU) replacement; an algorithm is cache-oblivious if it does not use Z or L (Frigo, Leiserson, Prokop, Ramachandran 1999)` |
| 641 | `e29cf58e` | `Row` | `Tall-cache assumption` | `Z = Omega(L**2) is assumed by the cache-oblivious FFT and transposition bounds` |
| 642 | `65798a62` | `Row` | `Hong-Kung lower bound` | `any computation of the N-point FFT graph with a fast memory of M words needs Omega(N*log N/log M) transfers (Hong and Kung 1981, red-blue pebble game)` |
| 643 | `791b0830` | `Row` | `Aggarwal-Vitter bound` | `in the I/O model the FFT needs Theta((N/B)*log(N/B)/log(M/B)) block transfers (comparable to sorting)` |
| 644 | `24251ea8` | `Row` | `Cache-oblivious FFT bound` | `the recursive (funnel-type) cache-oblivious FFT incurs Theta(1 + (N/L)*(1 + log_Z(N))) cache misses under the tall-cache assumption (Frigo et al. 1999), matching the Hong-Kung bound` |
| | | | **Pass counts** | |
| 645 | `284de7bd` | `Row` | `Iterative radix-2` | `log2(N) passes over the data; each pass reads and writes all N elements` |
| 646 | `efe42b13` | `Row` | `Radix-r passes` | `ceil(log2(N)/log2(r)) passes for a radix-r algorithm; radix-16 halves the passes of radix-4` |
| 647 | `4c280b6f` | `Row` | `Bytes moved per pass` | `32*N bytes for double complex data (16 bytes read plus 16 bytes written per element), 16*N bytes for single complex` |
| 648 | `6bc4316a` | `Row` | `Total traffic of the iterative algorithm` | `about 32*N*log2(N) bytes for double complex data out of cache, against 5*N*log2(N) flops, an arithmetic intensity near 0.16 flop per byte` |
| 649 | `b7fc50fc` | `Row` | `Memory-bound statement` | `on modern machines the FFT is memory-bandwidth bound for sizes beyond the last-level cache, so the pass count matters more than the flop count` |
| | | | **Simulated miss counts (LRU cache, lines of B words, data array only, exact trace simulation)** | |
| 650 | `97f8d252` | `Row` | `Iterative radix-2, N > M` | `every stage streams the whole array: misses = (N/B)*log2(N) (N = 2**16, M = 1024, B = 8: 131072 misses = 16*N/B)` |
| 651 | `0fb5d6fd` | `Row` | `Recursive in-place DIF` | `the subtransform fits once its size is at most M/2, so misses = (N/B)*(log2(N) - log2(M/2)) (N = 2**16, M = 1024: 57344 = 7*N/B; M = 4096: 40960 = 5*N/B)` |
| 652 | `87734dca` | `Row` | `Blocked radix-(M/B) passes` | `misses = (N/B)*ceil(log2(N)/log2(M/B)) (N = 2**16, M = 1024, B = 8: 24576 = 3*N/B; M = 4096: 16372 = 2*N/B)` |
| 653 | `0d0c6542` | `Row` | `Simulation setting` | `the simulation counts only accesses to the data array (twiddle table ignored), with fully associative LRU lines; N = 2**14, M = 1024, B = 8 gives 28672, 10240 and 4096 misses for the three schemes` |
| 654 | `892ffe06` | `Row` | `Reading of the simulation` | `blocking beats recursion beats the plain iterative loop by factors that grow with log2(N)/log2(M)` |
| | | | **Layout effects** | |
| 655 | `f3a02e7f` | `Row` | `Power-of-two strides` | `butterflies at distance 2**s map to the same cache set for large s, causing conflict misses in set-associative caches; padding the array (insert one line every so many elements) or using the Stockham/four-step layouts avoids it` |
| 656 | `2951905f` | `Row` | `Interleaved versus split storage` | `interleaved (re, im) pairs favour scalar and 128-bit code; split real and imaginary arrays favour wide SIMD without shuffles` |
| 657 | `d66abafe` | `Row` | `Alignment` | `SIMD loads need 16, 32 or 64 byte alignment of the data; unaligned transforms are slower` |
| 658 | `75fb4861` | `Row` | `Out-of-core` | `for data larger than main memory the cost is the number of passes over disk blocks; the four-step and six-step decompositions need only a few passes (Bailey)` |


#### P08.C02 Four-step and six-step algorithms  (leaves 659..679, 21 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Four-step algorithm (N = N1*N2)** | |
| 659 | `9c8ea258` | `Row` | `Index maps` | `n = n1 + N1*n2 and k = N2*k1 + k2 (the Cooley-Tukey maps)` |
| 660 | `966b2a3a` | `Row` | `Step 1` | `N1 FFTs of length N2 over n2 (for each fixed n1) producing the columns k2` |
| 661 | `956b28a7` | `Row` | `Step 2` | `multiply the result at (n1, k2) by the twiddle W_N**(n1*k2)` |
| 662 | `946b2714` | `Row` | `Step 3` | `N2 FFTs of length N1 over n1 (for each fixed k2) producing k1` |
| 663 | `936b2581` | `Row` | `Step 4` | `transpose: write X[N2*k1 + k2] (natural order output)` |
| 664 | `f6b40f8d` | `Row` | `Four-step verification` | `the four-step scheme matches the direct DFT to 5e-13 for (N1, N2) = (8,8), (16,4), (4,32), (12,5)` |
| 665 | `2a928fcb` | `Row` | `Choice of N1 and N2` | `N1 and N2 near sqrt(N) so that each sub-FFT fits in cache; the sub-FFTs are computed by any algorithm (including recursion)` |
| 666 | `364b5a7c` | `Row` | `Passes` | `two passes over the data (rows then columns) if each sub-FFT fits in cache, plus the twiddle multiplication fused into one pass` |
| 667 | `8be0e7d5` | `Row` | `Operation count` | `the same N*log2(N) structure: N1*T(N2) + N2*T(N1) + (N1 - 1)*(N2 - 1) twiddle products` |
| 668 | `15828c8e` | `Row` | `Strided access` | `the second sub-FFT set reads columns with stride N2; transposing blocks or processing several columns at once restores unit-stride lines` |
| | | | **Six-step algorithm (Bailey)** | |
| 669 | `d46b8bd4` | `Row` | `Steps` | `(1) transpose N2 x N1 to N1 x N2, (2) N1 FFTs of length N2 on rows, (3) multiply by the twiddle matrix W_N**(n1*k2), (4) transpose to N2 x N1, (5) N2 FFTs of length N1 on rows, (6) transpose to N1 x N2 (row-major output in natural order)` |
| 670 | `522b6ceb` | `Row` | `Six-step verification` | `the six steps match the direct DFT to 5.5e-13 for (N1, N2) = (8,8), (16,4), (4,32), (12,5)` |
| 671 | `cb3f1935` | `Row` | `Number of transposes` | `three; the first and last can be dropped when the data layout may be transposed (giving the four-step variant)` |
| 672 | `0faf80a1` | `Row` | `Purpose` | `every FFT pass operates on contiguous rows, which is ideal for caches, vector units and distributed memory` |
| 673 | `f8df7c38` | `Row` | `Distributed form` | `with p processors holding row blocks each transpose is an all-to-all exchange: the six-step form needs three exchanges, the four-step form one when the input layout is chosen accordingly` |
| 674 | `bd53756d` | `Row` | `Twiddle matrix` | `the N1 x N2 matrix W_N**(n1*k2) is generated by recurrences or from two short tables to save memory` |
| 675 | `7d96597f` | `Row` | `History` | `Bailey (J. Supercomputing 4, 1990) for hierarchical and external memory; the same decomposition for large transforms appears in Gentleman and Sande (1966)` |
| | | | **Cache-oblivious recursive FFT** | |
| 676 | `ce9d0dbe` | `Row` | `Recursive decomposition` | `split N = N1*N2 with N1 about sqrt(N), apply the algorithm recursively to the N1 and N2 sub-FFTs, with twiddle fused into the recursion` |
| 677 | `c03a4513` | `Row` | `Why oblivious` | `the recursion reaches subproblems that fit in the cache of any level whatever its size, so it adapts to all levels without parameters` |
| 678 | `d4cd1bde` | `Row` | `Practical hybrid` | `production libraries stop the recursion at small codelets (sizes up to 64) generated by a program and search plans by measurement (Frigo and Johnson, FFTW)` |
| 679 | `bdd64f7b` | `Row` | `Miss recurrence` | `with N1 about sqrt(N): Q(N) = N1*Q(N2) + N2*Q(N1) + O(1 + N/L) and Q(N) = O(1 + N/L) once the subproblem fits in cache, solving to Theta(1 + (N/L)*(1 + log_Z N)) under the tall-cache assumption` |


### Part P09 — PART 9 ROUNDING-ERROR ANALYSIS AND STABILITY  (leaves 680..719)


#### P09.C01 Error bounds and growth laws  (leaves 680..719, 40 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Unit roundoff** | |
| 680 | `203d261e` | `Row` | `Binary64` | `unit roundoff u = 2**(-53) = 1.11e-16; binary32: u = 2**(-24) = 5.96e-8` |
| 681 | `7f91881b` | `Row` | `Notation` | `the relative l2 error is norm(computed - exact)/norm(exact) with the exact transform of the stored input data` |
| | | | **Bounds from the literature** | |
| 682 | `9eff2c88` | `Row` | `Cooley-Tukey worst case` | `relative error bound O(u*log2 N) for the radix-2 FFT with accurately computed twiddles` |
| 683 | `cd9d11d3` | `Row` | `Naive DFT worst case` | `relative error bound O(u*N**(3/2)) for the naive summation formula (growth with N is polynomial)` |
| 684 | `08a6a7e2` | `Row` | `rms errors` | `root-mean-square error is O(u*sqrt(log N)) for Cooley-Tukey and O(u*sqrt(N)) for the naive DFT (Schatzman 1996)` |
| 685 | `d3f809ac` | `Row` | `Higham style bound` | `with twiddles of relative accuracy mu the computed radix-2 FFT satisfies norm(error)/norm(y) <= L*eta/(1 - L*eta), L = log2 N, eta = mu + gamma_4*(sqrt(2) + mu), gamma_4 = 4*u/(1 - 4*u) (Higham, Accuracy and Stability of Numerical Algorithms, Theorem on the FFT)` |
| 686 | `6e7a05cf` | `Row` | `Backward stability` | `the computed FFT is the exact DFT of data perturbed by a relative amount of order u*log2 N, i.e. the radix-2 algorithm is backward stable with accurate twiddles` |
| 687 | `44cb04b7` | `Row` | `Twiddle sensitivity` | `all of these results require twiddle factors with errors O(u): incautious trigonometric recurrences make the error grow with N (see the twiddle part)` |
| 688 | `8ed51801` | `Row` | `Less stable algorithms` | `the Rader-Brenner FFT is intrinsically less stable than Cooley-Tukey; Bruun's algorithm is also reported less accurate` |
| 689 | `87b91735` | `Row` | `Fixed point` | `in fixed-point arithmetic rms errors grow like O(sqrt(N)) for Cooley-Tukey (Welch 1969) and need careful per-stage scaling` |
| 690 | `ce5a66ee` | `Row` | `Verification of an implementation` | `linearity, impulse-response and time-shift tests on random inputs certify an FFT implementation in O(N*log N) time (Ergun 1995)` |
| | | | **Stage growth facts (exact)** | |
| 691 | `b626b28c` | `Row` | `Stage l2 gain` | `one radix-2 butterfly satisfies abs(a + w*b)**2 + abs(a - w*b)**2 = 2*(abs(a)**2 + abs(b)**2) for abs(w) = 1, so each stage multiplies the l2 norm by sqrt(2) and L stages give sqrt(N) (Parseval)` |
| 692 | `5083507a` | `Row` | `Stage max gain` | `abs(a +- w*b) <= abs(a) + abs(b), so each stage at most doubles the largest magnitude: the output magnitude is at most N times the input maximum (equality for a constant input)` |
| 693 | `9173288c` | `Row` | `Scaling by 1/2 per stage` | `dividing by 2 after every stage in fixed point prevents overflow of the final result and returns X/N` |
| 694 | `4eb1a5d9` | `Row` | `Scaling by 1/sqrt(2) per stage` | `a unitary-style scaling that preserves the l2 norm exactly, giving X/sqrt(N)` |
| 695 | `40d6f0fe` | `Row` | `Block floating point` | `the block exponent is increased only when a stage overflows, preserving precision for small inputs` |
| | | | **Measured rms relative errors, binary64 radix-2, accurate twiddles (40-digit Decimal reference, mean of 3 uniform(-1,1) complex inputs)** | |
| 696 | `f45ddf9b` | `Row` | `N = 16` | `1.1e-16` |
| 697 | `64564126` | `Row` | `N = 64` | `2.6e-16` |
| 698 | `ba67a719` | `Row` | `N = 256` | `3.2e-16` |
| 699 | `8a2a915b` | `Row` | `N = 1024` | `4.1e-16` |
| 700 | `8596b9d7` | `Row` | `N = 4096` | `4.7e-16` |
| 701 | `dd063aa0` | `Row` | `N = 8192` | `5.0e-16` |
| 702 | `90299042` | `Row` | `Growth summary` | `the rms error grows by a factor 4.5 while N grows by a factor 512, i.e. slowly with log N (about 1 to 4.5 times u)` |
| | | | **Measured rms errors with the naive recurrence twiddles (same data)** | |
| 703 | `f45ddf9b` | `Row` | `N = 16` | `1.4e-16` |
| 704 | `ba67a719` | `Row` | `N = 256` | `1.8e-15` |
| 705 | `8a2a915b` | `Row` | `N = 1024` | `9.6e-15` |
| 706 | `8596b9d7` | `Row` | `N = 4096` | `3.0e-14` |
| 707 | `dd063aa0` | `Row` | `N = 8192` | `2.7e-14` |
| 708 | `54392fcb` | `Row` | `Interpretation` | `inaccurate twiddles raise the error by about 20 to 60 times for N between 2048 and 8192 and the error then grows roughly linearly with N` |
| | | | **Measured rms errors, other algorithms and precisions** | |
| 709 | `49564719` | `Row` | `Direct DFT binary64` | `summation with an accurate table: 2.4e-16 (N = 16), 3.7e-16 (N = 64), 6.0e-16 (N = 256), 1.1e-15 (N = 1024)` |
| 710 | `e379916b` | `Row` | `FFT versus direct at N = 1024` | `4.1e-16 for the FFT against 1.1e-15 for the direct DFT: the FFT is both faster and more accurate` |
| 711 | `e6f62f43` | `Row` | `Binary32 FFT` | `radix-2 with every real operation rounded to binary32: 9.4e-8 (N = 64), 1.2e-7 (N = 1024), 1.4e-7 (N = 8192), about 1.6 to 2.4 times u` |
| 712 | `eb610fd6` | `Row` | `Bluestein` | `rms relative error 7.0e-16 (N = 127), 8.2e-16 (N = 1000), 8.5e-16 (N = 1009), against 4.1e-16 for the power-of-two FFT of nearby size` |
| 713 | `35c2179b` | `Row` | `Rader, Good-Thomas` | `measured maximum absolute errors are of the same order as Cooley-Tukey: 5.8e-13 for Rader p = 101 with a direct convolution and 2.8e-13 for the Good-Thomas N = 60 with Winograd kernels (uniform(-1,1) data)` |
| 714 | `949fad04` | `Row` | `Round trip` | `IFFT(FFT(x)) has relative l2 error 2.6e-16 to 5.2e-16 for N = 64 to 65536 (measured)` |
| | | | **Practical rules** | |
| 715 | `a710e6df` | `Row` | `Accurate twiddles` | `compute table entries in extended precision or by octant reduction; avoid long recurrences` |
| 716 | `f560e2bc` | `Row` | `Summation order` | `the pairwise structure of the FFT is why its error is small: each output is a sum of N terms combined in a binary tree of depth log2 N` |
| 717 | `33e34474` | `Row` | `Input scaling` | `scaling input to avoid overflow in fixed point and denormals in floating point is the user's responsibility` |
| 718 | `8e269fa2` | `Row` | `Error of Parseval check` | `the relation sum abs(X)**2 = N*sum abs(x)**2 holds to O(u) relative error and is a cheap sanity test (not a proof of correctness)` |
| 719 | `326221eb` | `Row` | `Condition number` | `the unitary DFT has condition number 1 (F/sqrt(N) is unitary), so errors in the data are neither amplified nor damped in l2` |


### Part P10 — PART 10 PARALLEL, DISTRIBUTED, SIMD, GPU AND HARDWARE FFT  (leaves 720..759)


#### P10.C01 Parallel and distributed-memory FFT  (leaves 720..737, 18 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Binary exchange algorithm** | |
| 720 | `f788421f` | `Row` | `Layout` | `N points in p blocks of N/p consecutive indices (block distribution) with p a power of two, in-place radix-2 DIT after the bit reversal` |
| 721 | `714dfd20` | `Row` | `Local and remote stages` | `the butterfly pairs i and i xor 2**s are on the same processor iff s < log2(N/p); the last log2(p) stages pair elements on different processors` |
| 722 | `71e34bed` | `Row` | `Words exchanged` | `exactly N*log2(p) words are read from remote processors over a full transform, i.e. (N/p)*log2(p) per processor (verified by trace simulation for (N,p) = (64,4), (256,8), (1024,16), (4096,4), (4096,64))` |
| 723 | `f8611fd5` | `Row` | `Messages` | `log2(p) exchange rounds, each processor swapping N/p words with one partner per round` |
| 724 | `e59119f0` | `Row` | `Computation` | `(N/p)*log2(N) butterfly work per processor with the usual load balance` |
| 725 | `fc712972` | `Row` | `Hypercube mapping` | `partners at distance 2**s differ in one processor bit: nearest-neighbour communication on a hypercube` |
| | | | **Transpose (matrix) algorithm** | |
| 726 | `f788421f` | `Row` | `Layout` | `view the data as an N1 x N2 matrix distributed by rows over p processors (p divides N1 and N2) and use the four-step or six-step algorithm` |
| 727 | `1db59743` | `Row` | `Communication` | `one all-to-all transpose moves N*(1 - 1/p) words in total, N/p*(1 - 1/p) per processor (verified by simulation for (N1,N2,p) = (16,16,4), (64,64,8), (32,128,16))` |
| 728 | `f8611fd5` | `Row` | `Messages` | `each processor sends p - 1 messages of N/p**2 words` |
| 729 | `42f3d008` | `Row` | `Compared with binary exchange` | `binary exchange moves N*log2(p) words in log2(p) rounds; the transpose moves N*(1 - 1/p) words in one round: fewer words for p > 2 and fewer startups when the message latency is high` |
| 730 | `cca3205e` | `Row` | `Condition` | `p**2 <= N so that both N1 and N2 can be multiples of p` |
| | | | **Hybrid blocked-cyclic layout (one remap)** | |
| 731 | `7d9793ba` | `Row` | `Idea` | `start with a blocked layout (stages with distance below N/p local), remap to a cyclic layout (owner = index mod p, stages with distance at least p local), finish the remaining stages locally` |
| 732 | `a80c2f70` | `Row` | `Condition for one remap` | `the first log2(N/p) stages are local in the blocked layout and the remaining log2(p) stages are local in the cyclic layout exactly when log2(N/p) >= log2(p), i.e. N >= p**2 (verified for (N,p) = (1024,16), (1024,32), (4096,64); fails for (1024,64))` |
| 733 | `870c3c38` | `Row` | `Remap volume` | `the number of words that change owner is N*(1 - 1/p) (verified), the same as the transpose algorithm` |
| 734 | `de86ae95` | `Row` | `LogP analysis` | `Culler et al. (1993) analysed this hybrid layout in the LogP model: computation plus a single all-to-all remap when N >= p**2` |
| 735 | `84957f42` | `Row` | `Bit-reversal location` | `the permutation is done after the remap or fused with it, so no additional global communication is required` |
| | | | **Scaling facts** | |
| 736 | `ab278917` | `Row` | `Pencil decomposition` | `for an n x n x n grid a pencil decomposition (two transposes) allows up to n**2 processes while a slab decomposition allows only n (see T03)` |
| 737 | `844dcca8` | `Row` | `Overlap` | `the all-to-all can be overlapped with the computation of sub-FFTs by pipelining the transposed blocks` |


#### P10.C02 SIMD, GPU and hardware formulations  (leaves 738..759, 22 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **SIMD** | |
| 738 | `e2b70c49` | `Row` | `Complex multiply with FMA` | `with fused multiply-add: re = fma(ar, wr, -ai*wi) and im = fma(ar, wi, ai*wr): 2 multiplications plus 2 fused operations for a complex product` |
| 739 | `f220079a` | `Row` | `Twiddle layout` | `storing the twiddle as duplicated real and imaginary vectors avoids shuffles; one shuffle swaps (ar, ai) to (ai, ar) for interleaved layouts` |
| 740 | `11586ee9` | `Row` | `Split layout` | `separate real and imaginary arrays make the butterflies pure real SIMD operations of full lane width` |
| 741 | `929c0230` | `Row` | `Multiplication by -i` | `swaps re and im and negates one: a shuffle and sign change in SIMD, no arithmetic` |
| 742 | `b65ce780` | `Row` | `Butterfly width` | `radix-2 butterflies need lanes holding elements at distance 2**s: small distances require in-register transposes (shuffles), which dominate the cost for the first stages` |
| 743 | `149eca23` | `Row` | `Batched transforms` | `many independent short transforms are vectorised across the batch (transform index in the lane) with perfect efficiency and no shuffles` |
| 744 | `fc5cc07e` | `Row` | `Codelets` | `straight-line kernels for sizes 2 to 64 with all twiddle constants as immediates (generated by programs, as in FFTW and SPIRAL)` |
| | | | **GPU** | |
| 745 | `aca6c525` | `Row` | `Mapping` | `one thread block computes a sub-FFT in shared memory; each thread processes a radix-4, 8 or 16 butterfly in registers` |
| 746 | `4c14e158` | `Row` | `Global memory passes` | `for sizes beyond shared memory, the Stockham/four-step approach needs only a few global passes (the transform is bandwidth bound)` |
| 747 | `875798dd` | `Row` | `Coalescing` | `Stockham access gives unit-stride reads, and strided writes are staged through shared memory to keep global accesses coalesced` |
| 748 | `0352a2d2` | `Row` | `Bank conflicts` | `power-of-two strides in shared memory cause bank conflicts, avoided by padding` |
| 749 | `3fd4c8e5` | `Row` | `Twiddles` | `computed in the kernel by sincos with exact argument reduction or read from a precomputed table through the texture or constant cache` |
| 750 | `647f7a1a` | `Row` | `Batched` | `batch dimension maps to the thread grid; 1D, 2D, 3D batched transforms are the norm` |
| 751 | `5529ae6b` | `Row` | `Single precision` | `GPUs achieve their peak with single precision, whose rounding error u = 6e-8 follows the FFT error behaviour of the Part on errors` |
| | | | **Hardware (pipelined) architectures** | |
| 752 | `12217646` | `Row` | `Pipelined structure` | `one butterfly stage per hardware unit with delay lines of lengths N/2, N/4, ..., 1 (single-path delay feedback) or commutators (multi-path delay commutator)` |
| 753 | `b8783e7c` | `Row` | `R2SDF` | `radix-2 single-path delay feedback: log2(N) stages, N - 1 delay words, one complex multiplier per stage except the last two` |
| 754 | `75caa248` | `Row` | `R2^2SDF` | `radix-2^2 single-path delay feedback (He and Torkelson): log4(N) - 1 complex multipliers, 4*log4(N) complex adders and N - 1 delay words` |
| 755 | `fafd873e` | `Row` | `R4SDF` | `radix-4 single-path delay feedback: log4(N) - 1 multipliers, 8*log4(N) adders, N - 1 delay words` |
| 756 | `c8db3b75` | `Row` | `R2MDC` | `radix-2 multi-path delay commutator: 3*N/2 - 2 delay words` |
| 757 | `b9d2f70d` | `Row` | `Hardware metric` | `throughput of one sample per clock, latency about N clocks, memory N - 1 words for the SDF family` |
| 758 | `7cdd9cad` | `Row` | `Fixed-point word growth` | `each butterfly stage grows the magnitude by up to 2 (one bit), so L stages need L extra bits unless scaled` |
| 759 | `51d8cd4e` | `Row` | `Bit-reversal in hardware` | `the output of in-place DIF pipelines is bit reversed; a block of two buffers of N words reorders it (or the user keeps the order)` |


### Part P11 — PART 11 PRUNED FFT, TRANSFORM DECOMPOSITION, SINGLE-BIN AND SPARSE FFT  (leaves 760..794)


#### P11.C01 Pruned FFT and transform decomposition  (leaves 760..779, 20 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Problem types** | |
| 760 | `221e78d2` | `Row` | `Input pruning` | `N-point DFT of a sequence with only L nonzero inputs (zero padding), L much smaller than N` |
| 761 | `fc84dba7` | `Row` | `Output pruning` | `only M of the N outputs are required (a band of the spectrum, a zoom)` |
| 762 | `516318c2` | `Row` | `Both` | `few inputs and few outputs: combine both reductions` |
| | | | **Naive zero skipping** | |
| 763 | `58968447` | `Row` | `Principle` | `in a radix-2 DIT, butterflies whose two inputs are zero are skipped and those with one zero input degenerate to a copy or a twiddle product (Markel 1971)` |
| 764 | `08e0eba7` | `Row` | `Measured saving` | `skipping zero operands in the radix-2 DIT with only the first L of N inputs nonzero: N = 256, L = 64: 2316 multiplications and 4356 additions against 2316 and 5380 for the full transform; N = 256, L = 16: 1868 multiplications and 3012 additions` |
| 765 | `8275118d` | `Row` | `Observation` | `with the DIT recursion on even-odd index splitting the zeros are interleaved with the data, so most multiplications survive; the multiplication savings of pruning need the transform decomposition below` |
| | | | **Transform decomposition (input pruning, exact)** | |
| 766 | `dfc1d0bb` | `Row` | `Identity` | `if x is supported on n < L and N = Q*L, then X[Q*ka + kb] = DFT_L( x[n]*W_N**(n*kb) )[ka] for ka < L, kb < Q (verified L = 8, Q = 6)` |
| 767 | `68887f58` | `Row` | `Cost` | `Q DFTs of length L plus N twiddle products: about N*log2(L) + O(N) operations instead of N*log2(N)` |
| 768 | `f9e05228` | `Row` | `Output pruning (contiguous band, exact)` | `for N = Q*M the first M outputs satisfy X[k] = sum_(nb=0..Q-1) W_N**(nb*k) * F_nb[k mod M] with F_nb = DFT_M(x[nb], x[nb + Q], ...) (verified M = 8, Q = 6)` |
| 769 | `c7069667` | `Row` | `Cost of the band` | `Q DFTs of length M plus N twiddle products and N additions: about N*log2(M) + O(N)` |
| 770 | `1bf897dc` | `Row` | `General band` | `X[k0 + k] for k < M uses the same identity applied to the data modulated by W_N**(n*k0)` |
| 771 | `d03f2911` | `Row` | `Subsampled outputs by folding` | `X[Q*j] (every Q-th output, N = Q*M) equals DFT_M of the aliased sequence y[m] = sum_(r=0..Q-1) x[m + M*r] (verified N = 60, Q = 5); cost N additions plus one FFT of length M` |
| 772 | `9cad8bb9` | `Row` | `Aliasing formula` | `DFT_B of the subsampled sequence x[m*S] (S = N/B) equals (1/S)*sum_(t=0..S-1) X[k + B*t] (verified N = 64, B = 8)` |
| 773 | `85de1bae` | `Row` | `Both prunings` | `a decomposition of order N/(L*M) combines the two at a cost of order N*log2(min(L,M)) in the favourable case (Sorensen and Burrus, IEEE Trans. Signal Process. 41, 1993)` |
| 774 | `34ab7e5a` | `Row` | `Zoom transform` | `a zoomed spectrum (M bins in a band of width 2*pi*M/N' around a centre frequency) is obtained by demodulation, decimation and a short FFT, or by the chirp z-transform (see T09)` |
| | | | **Single bins** | |
| 775 | `16051a05` | `Row` | `Goertzel recurrence` | `s[n] = x[n] + 2*cos(2*pi*k/N)*s[n-1] - s[n-2] and X[k] = exp(2*pi*i*k/N)*s[N-1] - s[N-2] (verified N = 64, errors below 1e-13)` |
| 776 | `2f627872` | `Row` | `Goertzel cost per bin` | `N real multiplications and 2*N real additions for real data (64 and 128 for N = 64), plus one complex step at the end` |
| 777 | `5a2ea3ef` | `Row` | `Goertzel versus FFT` | `a real-input FFT costs 2*N*log2(N) - 3*N/2 + 2 operations (this construction) against 3*N per Goertzel bin, so Goertzel is cheaper by this count for fewer than (2*log2(N) - 3/2)/3 bins, about 2*log2(N)/3` |
| 778 | `665d56d2` | `Row` | `Goertzel use` | `detection of a few tones (DTMF) with a state of two real numbers per bin and one sample at a time` |
| 779 | `f47acd4d` | `Row` | `Sliding DFT` | `the bin X_m[k] of a length-N window updated by X_(m+1)[k] = W_N**(-k) * (X_m[k] + x[m+N] - x[m]) costs 1 complex multiplication and 2 additions per bin per sample; the recurrence is marginally stable and error accumulates` |


#### P11.C02 Sparse FFT  (leaves 780..794, 15 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Problem** | |
| 780 | `57d32d81` | `Row` | `Sparse DFT` | `find the k largest-magnitude coefficients of a length-N DFT (k much smaller than N) in time and samples sublinear in N` |
| 781 | `a03ab98f` | `Row` | `Exactly sparse` | `X has at most k nonzero entries` |
| 782 | `79a81276` | `Row` | `Approximate sparsity` | `recover a k-term approximation with an l2/l2 guarantee: norm(X - X_hat)_2 <= C * min over k-sparse Y of norm(X - Y)_2` |
| | | | **Sample and time complexity (literature, not machine-verifiable here)** | |
| 783 | `fe5a669b` | `Row` | `Candes-Romberg-Tao` | `a k-sparse spectrum is recovered exactly by l1 minimisation from O(k*log N) random time samples (compressed sensing); the reconstruction is not sublinear in time` |
| 784 | `3400261e` | `Row` | `Gilbert-Muthukrishnan-Strauss` | `first sublinear-time algorithms with poly(k, log N) time (Gilbert, Guha, Indyk, Muthukrishnan and Strauss 2002; improved by Gilbert, Muthukrishnan and Strauss 2005)` |
| 785 | `808c8cf4` | `Row` | `Hassanieh-Indyk-Katabi-Price` | `O(k*log N) time for exactly k-sparse signals and O(k*log N*log(N/k)) time for the approximate l2/l2 problem (STOC 2012)` |
| 786 | `270a099a` | `Row` | `Lower bound` | `Omega(k*log(N/k)) linear measurements are necessary for l2/l2 sparse recovery (Ba, Indyk, Price and Woodruff, SODA 2010)` |
| 787 | `3b62fc57` | `Row` | `Indyk-Kapralov-Price` | `(nearly) sample-optimal sparse Fourier transform for the approximate problem (SODA 2014)` |
| | | | **Machine-verified building blocks** | |
| 788 | `ab795f52` | `Row` | `Aliasing into buckets` | `subsampling x[m*S] with S = N/B gives B buckets: bucket j holds (1/S)*(sum of X[j + B*t]) (verified), so frequencies collide only when they agree modulo B` |
| 789 | `78152ce4` | `Row` | `One-sparse bucket` | `when a bucket contains a single frequency f, the shifted samples x[m*S] and x[m*S + 1] have DFT ratio exp(2*pi*i*f/N), giving f = N*phase/(2*pi) mod N and the amplitude S*U0[j] (verified)` |
| 790 | `bd8cb451` | `Row` | `Two-sample recovery` | `a one-sparse signal x[n] = a*exp(2*pi*i*f*n/N) is recovered from x[0] = a and x[1] = a*exp(2*pi*i*f/N): f = round(N*arg(x[1]/x[0])/(2*pi)) mod N (verified N = 1024, f = 337)` |
| 791 | `accfe9cc` | `Row` | `Toy k-sparse recovery` | `with k = 5, N = 4096, B = 128 buckets, exact recovery of all five frequencies and values succeeded in 183 of 200 random trials; every failure coincided with two frequencies in the same bucket (collision probability about 8 percent)` |
| 792 | `8be6b0b3` | `Row` | `Why random permutations` | `the sparse FFT algorithms apply a random permutation and a flat window before bucketing so collisions are rare and independent across repetitions` |
| 793 | `897c8339` | `Row` | `Window leakage` | `a boxcar window leaks across buckets; sparse FFT algorithms use a window whose spectrum is nearly flat on a pass band and negligible outside, with exponentially small leakage` |
| 794 | `483859e5` | `Row` | `Kushilevitz-Mansour` | `the analogous sublinear algorithm for the Walsh-Hadamard transform finds heavy Boolean Fourier coefficients (see T07)` |


### Part P12 — PART 12 NON-UNIFORM FFT (NUFFT) TYPES 1 TO 3, KERNELS AND ACCURACY  (leaves 795..840)


#### P12.C01 Definitions, structure and algorithm  (leaves 795..826, 32 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Three types (sign convention e**(-i*...) for type 1 as used here)** | |
| 795 | `e7dbf263` | `Row` | `Type 1 (nonuniform to uniform)` | `f[k] = sum_(j=1..M) c[j]*exp(-i*k*x[j]) for integer modes k = -N/2..N/2-1 and arbitrary real points x[j] in [0, 2*pi)` |
| 796 | `f7600fe4` | `Row` | `Type 2 (uniform to nonuniform)` | `c[j] = sum_(k=-N/2..N/2-1) f[k]*exp(+i*k*x[j]) for arbitrary points x[j]` |
| 797 | `ab9cc1ae` | `Row` | `Type 3 (nonuniform to nonuniform)` | `f[k] = sum_(j=1..M) c[j]*exp(-i*s[k]*x[j]) for arbitrary real frequencies s[k] and points x[j]` |
| 798 | `99537bcf` | `Row` | `Adjointness` | `type 2 is the conjugate transpose of type 1: the inner product of the type-1 output with f equals the inner product of c with the type-2 output (verified numerically to 5e-15, N = 64, M = 60)` |
| 799 | `abe2bb18` | `Row` | `Reduction to the DFT` | `with x[j] = 2*pi*j/N and M = N, type 1 is the DFT of c (modes k and k + N coincide), and type 2 is the unnormalised inverse DFT` |
| 800 | `31b63d81` | `Row` | `Direct cost` | `O(N*M) operations for all three types (the nonuniform DFT, NDFT)` |
| 801 | `ab4ba0d6` | `Row` | `Fast cost` | `O(N*log N + M*w) in one dimension for types 1 and 2 with kernel width w; O(M*w**d + (sigma*N)**d*log N) in d dimensions with oversampling sigma` |
| 802 | `ca2058ab` | `Row` | `Type 3 cost` | `O(M*w + N_s*w + N_f*log N_f) with N_f the size of the fine grid after rescaling both the points and the frequencies (Lee and Greengard 2005)` |
| | | | **Three steps of type 1** | |
| 803 | `0401ed5f` | `Row` | `Step 1 spreading` | `place each strength c[j] on the fine grid of n_f = sigma*N points of spacing h = 2*pi/n_f by g[l] += c[j]*psi(x[j] - l*h) for the 2*m + 1 nearest grid points l (kernel truncated at half-width m*h)` |
| 804 | `04c453a1` | `Row` | `Step 2 FFT` | `compute the n_f-point FFT of g` |
| 805 | `7e595397` | `Row` | `Step 3 deconvolution` | `divide the entry for mode k by the Fourier transform of the kernel: for the Gaussian psi(x) = exp(-x**2/(4*tau)) multiply by h*exp(tau*k**2)/sqrt(4*pi*tau) (verified)` |
| 806 | `510f4c52` | `Row` | `Type 2 algorithm` | `the transpose: deconvolve f, zero pad to n_f, inverse FFT, then interpolate at each point with the same kernel (verified against the direct sum, errors in the table below)` |
| 807 | `90f13390` | `Row` | `Matrix factorisation` | `A = S*F*D with S the sparse spreading matrix (w nonzeros per row), F the oversampled DFT and D the diagonal deconvolution matrix; type 2 is its conjugate transpose` |
| 808 | `fd7f93f9` | `Row` | `Parameters` | `oversampling ratio sigma (commonly 2, or 1.25 at low accuracy), kernel width w = 2*m + 1 grid points, kernel shape and scale` |
| 809 | `8c220892` | `Row` | `Gaussian parameter used here` | `tau = pi*m/(n_f*sqrt(n_f*(n_f - N))), obtained by balancing the truncation error exp(-(m*h)**2/(4*tau)) against the aliasing error exp(-tau*n_f*(n_f - N))` |
| | | | **Measured accuracy of the Gaussian type-1 algorithm (N = 64 modes, M = 100 random points, relative l2 error against the direct sum)** | |
| 810 | `387842cd` | `Row` | `sigma = 2, m = 2 (width 5)` | `4.0e-3` |
| 811 | `39ef72cf` | `Row` | `sigma = 2, m = 4 (width 9)` | `3.7e-5` |
| 812 | `6f6dd042` | `Row` | `sigma = 2, m = 6 (width 13)` | `3.1e-7` |
| 813 | `e79d598c` | `Row` | `sigma = 2, m = 8 (width 17)` | `4.0e-9` |
| 814 | `406e3792` | `Row` | `sigma = 2, m = 10 (width 21)` | `3.0e-11` |
| 815 | `6a36450c` | `Row` | `sigma = 2, m = 12 (width 25)` | `5.6e-13` |
| 816 | `82016425` | `Row` | `sigma = 1.5, m = 4` | `1.3e-4` |
| 817 | `86016a71` | `Row` | `sigma = 1.5, m = 8` | `1.8e-7` |
| 818 | `3d248a9c` | `Row` | `sigma = 1.5, m = 12` | `1.7e-9` |
| 819 | `0320f38f` | `Row` | `sigma = 1.25, m = 4` | `3.1e-3` |
| 820 | `0720f9db` | `Row` | `sigma = 1.25, m = 8` | `5.0e-4` |
| 821 | `8fd2bda6` | `Row` | `sigma = 1.25, m = 12` | `8.5e-5` |
| | | | **Measured accuracy of the Gaussian type-2 algorithm (N = 64, M = 60, sigma = 2)** | |
| 822 | `a4105831` | `Row` | `m = 4` | `2.8e-5` |
| 823 | `a01051e5` | `Row` | `m = 8` | `2.7e-9` |
| 824 | `d6c22808` | `Row` | `m = 12` | `4.0e-13` |
| 825 | `f762f8d4` | `Row` | `Reading of the tables` | `at sigma = 2 the error falls by a factor of about 10 per extra grid point of half-width; at sigma = 1.5 by about 4; at sigma = 1.25 by only about 1.4: the kernel width needed grows quickly as the oversampling ratio is lowered` |
| 826 | `007519f9` | `Row` | `Cost accuracy trade-off` | `the FFT size is sigma*N and the spreading work M*(2*m + 1) per type-1 transform: raising sigma enlarges the FFT, raising m increases the spreading work` |


#### P12.C02 Kernels, inversion and conditioning  (leaves 827..840, 14 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Kernel choices** | |
| 827 | `35582c36` | `Row` | `Gaussian` | `psi(x) = exp(-x**2/(4*tau)): used by Dutt and Rokhlin (1993) and Greengard and Lee (2004); needs width growing like log(1/eps), exactly analysable, but wide for a given accuracy` |
| 828 | `4b0cfb57` | `Row` | `Kaiser-Bessel` | `psi(x) = I_0(beta*sqrt(1 - (2*x/(w*h))**2)) for abs(x) <= w*h/2 with the closed-form Fourier transform proportional to sinh(sqrt(beta**2 - (k*w*h/2)**2))/sqrt(beta**2 - (k*w*h/2)**2) at integer mode k (hyperbolic sine becomes sine when the root is imaginary); the standard gridding kernel (Jackson, Meyer, Nishimura and Macovski 1991)` |
| 829 | `527d8a9f` | `Row` | `Exponential of semicircle` | `psi(z) = exp(beta*(sqrt(1 - z**2) - 1)) for abs(z) <= 1 (Barnett, Magland and af Klinteberg 2019): about as accurate as Kaiser-Bessel with a cheaper evaluation, width w about log10(1/eps) + 1 at sigma = 2 with beta about 2.3*w` |
| 830 | `370517a6` | `Row` | `Min-max interpolation` | `Fessler and Sutton (2003) choose the interpolation coefficients to minimise the worst-case error for given oversampling and neighbours` |
| 831 | `0258679a` | `Row` | `B-spline and sinc-power windows` | `the NFFT library of Keiner, Kunis and Potts offers Gaussian, B-spline, sinc-power and Kaiser-Bessel windows` |
| 832 | `d3138f35` | `Row` | `Compact support` | `truncating the kernel at width w gives a truncation error, and the aliasing error comes from the kernel's Fourier tail beyond sigma*N - N/2` |
| 833 | `614927ab` | `Row` | `Kernel evaluation cost` | `the exponential or Bessel evaluations per point can dominate the spreading; piecewise polynomial approximations reduce it` |
| | | | **Inverse and iterative problems** | |
| 834 | `0a0d9b22` | `Row` | `Normal operator` | `for A with entries exp(i*k*x[j]) the matrix A**H*A has entries sum_j exp(i*(k' - k)*x[j]), a Toeplitz matrix: so the normal operator is applied in O(N*log N) by circulant embedding (proof by inspection of the entries; see the convolution part for Toeplitz products)` |
| 835 | `422fa8d5` | `Row` | `Density compensation` | `the adjoint is a poor inverse for nonuniform points; weights proportional to the Voronoi cell sizes or computed iteratively (Pipe and Menon 1999) approximate the inverse in MRI gridding` |
| 836 | `4802a5fa` | `Row` | `Conjugate gradients` | `solving A*f = c in the least-squares sense by CG on the normal equations uses one type-2 and one type-1 transform per iteration` |
| 837 | `a61f30a6` | `Row` | `Large sieve bound` | `if the points are separated by at least delta (angle) then the norm of the type-2 operator satisfies norm(A*f)**2 <= (N - 1 + 2*pi/delta)*norm(f)**2 (Montgomery-Vaughan/Selberg large sieve inequality)` |
| 838 | `90b7e532` | `Row` | `Conditioning` | `the operator is well conditioned only when the points are nearly equispaced; clustered points give a large condition number and an ill-posed inverse` |
| 839 | `b5934d7c` | `Row` | `Toeplitz embedding size` | `an N x N Toeplitz matrix embeds exactly into a circulant of size at least 2*N - 1 (verified in the Toeplitz entry of the FFT-based algorithms part)` |
| 840 | `2f7f7f22` | `Row` | `Applications` | `MRI gridding (non-Cartesian k-space), radio interferometry, tomography, particle-mesh Ewald and spectral methods on scattered points` |


### Part P13 — PART 13 FFT-BASED ALGORITHMS: CONVOLUTION, POLYNOMIAL AND INTEGER MULTIPLICATION, CORRELATION, TOEPLITZ  (leaves 841..889)


#### P13.C01 Convolution and correlation by FFT (algebra and block methods are in T14, number theoretic versions in T10)  (leaves 841..858, 18 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Circular and linear convolution** | |
| 841 | `0e9781a0` | `Row` | `Convolution theorem algorithm` | `circular convolution of length N: c = IFFT(FFT(a) * FFT(b)) (pointwise product), 3 FFTs of length N (verified N = 16 integer data)` |
| 842 | `704620ea` | `Row` | `Linear convolution` | `the linear convolution of sequences of lengths P and Q has length P + Q - 1 and equals the circular convolution of length M for every M >= P + Q - 1 after zero padding both inputs (verified P = 37, Q = 50, M = 128)` |
| 843 | `a0fad629` | `Row` | `Aliasing when M is too small` | `for M < P + Q - 1 the last P + Q - 1 - M entries wrap onto the first entries (time-domain aliasing)` |
| 844 | `69787c7e` | `Row` | `Choice of M` | `the smallest fast size >= P + Q - 1: a power of two, or a 2**a*3**b*5**c*7**d size with fewer padding zeros` |
| 845 | `68887f58` | `Row` | `Cost` | `three FFTs of length M plus M complex products; for a fixed kernel the FFT of the kernel is precomputed, leaving two FFTs per block` |
| 846 | `37638b90` | `Row` | `Real inputs` | `real sequences use the real-input FFT: two real transforms and one real-output transform, or two real convolutions with one complex pair by packing` |
| 847 | `cc60ebbc` | `Row` | `Overlap-add and overlap-save` | `long signals are processed in blocks with M about 4 to 10 times the kernel length (details and optimal block size in T14)` |
| 848 | `4884683a` | `Row` | `Crossover with direct methods` | `the FFT method wins over direct O(P*Q) convolution once min(P, Q) exceeds a small threshold (tens of points)` |
| | | | **Negacyclic and related** | |
| 849 | `540ec43b` | `Row` | `Negacyclic convolution` | `c = a * b modulo x**N + 1: c[k] = sum over i + j = k of a[i]*b[j] minus the sum over i + j = k + N; computed with the weights psi**n, psi = exp(i*pi/N): c = psi**(-n) * IFFT(FFT(a*psi**n) * FFT(b*psi**n)) (verified N = 16 exact integers)` |
| 850 | `dbc33753` | `Row` | `Why the twist works` | `a*psi**n has transform samples of the polynomial at the odd 2N-th roots of unity, the roots of x**N + 1` |
| 851 | `2b22ebb0` | `Row` | `Cyclic with other moduli` | `convolution modulo x**N - w is obtained with the weights w**(n/N) when a root exists` |
| 852 | `83545d0c` | `Row` | `Circulant matrices` | `the circulant matrix with first column c has the eigenvectors exp(2*pi*i*k*n/N) with eigenvalue FFT(c)[k] (verified N = 16); products and solves cost O(N*log N)` |
| | | | **Correlation** | |
| 853 | `f696740d` | `Row` | `Circular cross-correlation` | `r[m] = sum_n conj(x[n])*y[n+m] equals IFFT(conj(FFT(x)) * FFT(y)) (verified N = 32, error 4e-15)` |
| 854 | `b4deb00e` | `Row` | `Autocorrelation` | `zero pad to M >= 2*N - 1 and take IFFT(abs(FFT(x))**2): equals sum_n x[n]*x[n+m] for m = 0..N-1 (verified N = 20, M = 64)` |
| 855 | `a1d92733` | `Row` | `Sliding dot product` | `correlation of a text with a short pattern gives all N - P + 1 windowed dot products in O(N*log N) (verified for a binary text of 60 and pattern of 5)` |
| 856 | `9e5475d1` | `Row` | `Pattern matching with wildcards` | `matches of a pattern containing wildcards are found with three correlations of the text and pattern (Clifford and Clifford 2007; the FFT approach to string matching goes back to Fischer and Paterson 1974)` |
| 857 | `07971bf9` | `Row` | `Cross-correlation lag peak` | `the lag of the maximum of the cross-correlation estimates a time delay; subsample refinement by parabolic interpolation` |
| 858 | `51c3da45` | `Row` | `Normalised correlation` | `divide by running window norms, computed with cumulative sums` |


#### P13.C02 Polynomial and integer multiplication  (leaves 859..877, 19 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Polynomials** | |
| 859 | `d95e9a7e` | `Row` | `Evaluation and interpolation` | `the DFT evaluates a polynomial of degree below N at the N-th roots of unity and the inverse DFT interpolates (coefficients from values)` |
| 860 | `797e046f` | `Row` | `Product by FFT` | `multiply polynomials of degree p and q by transforming both at M >= p + q + 1 points, multiplying values pointwise and inverting: O(M*log M)` |
| 861 | `e607fd7f` | `Row` | `Exactness` | `integer coefficients are recovered by rounding when the absolute error is below 1/2 (the error bound is the main design constraint)` |
| 862 | `8faa5356` | `Row` | `Binomial convolution` | `the FFT product of the binomial coefficient sequences of (1 + x)**20 and (1 + x)**17 reproduces C(37,k), k = 0..37, exactly after rounding (the Vandermonde identity, verified)` |
| 863 | `bd555626` | `Row` | `Multipoint evaluation on a geometric progression` | `evaluating a polynomial at a, a*w, a*w**2, ... is a chirp z-transform, hence an FFT-based convolution (Bluestein)` |
| 864 | `1e56a909` | `Row` | `Newton iteration` | `power series inverse, division with remainder and square roots reduce to a constant number of multiplications by Newton iteration` |
| | | | **Big integers** | |
| 865 | `a21c8c93` | `Row` | `Kronecker and limb method` | `write each integer in base B = 2**b with n limbs, multiply the limb polynomials by FFT and propagate carries: n = bits/b` |
| 866 | `442d5f7b` | `Row` | `Coefficient size` | `every product coefficient is at most n*(B - 1)**2, which must be represented to absolute accuracy better than 1/2` |
| 867 | `ec1f4ad9` | `Row` | `Safety rule` | `the floating-point error grows like u*n*B**2 times a slowly growing factor; with double precision b = 16 is safe for operands of thousands of limbs, b = 20 fails for about 4096 limbs` |
| 868 | `7c6d8cab` | `Row` | `Measured deviation, base 2**8` | `9.3e-10 (256 limbs), 3.7e-9 (1024), 1.9e-8 (4096): exact after rounding` |
| 869 | `675e7236` | `Row` | `Measured deviation, base 2**12` | `2.4e-7 (256 limbs), 9.5e-7 (1024), 4.8e-6 (4096): exact after rounding` |
| 870 | `6b5e7882` | `Row` | `Measured deviation, base 2**16` | `6.1e-5 (256 limbs), 2.4e-4 (1024), 1.5e-3 (4096, 65536-bit operands): exact after rounding` |
| 871 | `7765472b` | `Row` | `Measured deviation, base 2**20` | `0.020 (256 limbs), 0.094 (1024), 0.56 at 4096 limbs: rounding fails (error above 1/2)` |
| 872 | `7b654d77` | `Row` | `Measured deviation, base 2**24` | `8 (256 limbs), 32 (1024), 160 (4096): products exceed 2**53 and rounding fails; a 60000-bit product in base 2**24 is wrong (verified)` |
| 873 | `db098ec8` | `Row` | `Balanced representation` | `digits in [-B/2, B/2) reduce the worst-case coefficient size by a factor of 4 compared with digits in [0, B)` |
| 874 | `1fb9889b` | `Row` | `Complexity history` | `Schonhage-Strassen (1971) O(n*log n*loglog n); Furer (2007) improved the loglog factor; Harvey and van der Hoeven (2021) proved O(n*log n)` |
| 875 | `a3781bfa` | `Row` | `Number theoretic alternative` | `exact modular transforms (NTT) avoid floating point rounding at the price of modular arithmetic (see T10)` |
| 876 | `93d19e91` | `Row` | `Squaring` | `one forward FFT suffices to square a number: two FFTs instead of three` |
| 877 | `f2197190` | `Row` | `Verified small products` | `products of random integers of 4000 bits in bases 2**4, 2**8, 2**12 and 2**16 were reproduced exactly (verified)` |


#### P13.C03 Toeplitz, Hankel and spectral methods by FFT  (leaves 878..889, 12 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Structured matrix products** | |
| 878 | `aff62cc7` | `Row` | `Toeplitz product` | `an n x n Toeplitz matrix T[i][j] = t[n - 1 + i - j] is embedded in a circulant of size M >= 2*n - 1 (first column t[n-1..2n-2], zeros, then t[0..n-2]) and T*v = the first n entries of the circulant times v padded with zeros (verified n = 20, M = 64)` |
| 879 | `68887f58` | `Row` | `Cost` | `O(n*log n) with one FFT of the embedded column, one of the zero-padded vector and one inverse FFT` |
| 880 | `bdf82023` | `Row` | `Hankel product` | `a Hankel matrix is a Toeplitz matrix with the column order reversed, so Hankel*v = Toeplitz*(reversed v)` |
| 881 | `8a5a8579` | `Row` | `Triangular Toeplitz` | `multiplication by a lower triangular Toeplitz matrix is the truncation of a polynomial product` |
| 882 | `b3b41258` | `Row` | `Toeplitz solves` | `superfast Toeplitz solvers use FFT-based multiplications inside recursive Levinson-type schemes; the matrix-vector product is the core primitive for conjugate gradients with circulant preconditioners` |
| | | | **Spectral methods** | |
| 883 | `de5c3e74` | `Row` | `Spectral derivative` | `for a periodic function sampled at N points, multiply the FFT by i*k (k = -N/2..N/2-1) with the Nyquist bin set to zero for odd derivatives (verified on a trigonometric polynomial, error 2e-14)` |
| 884 | `72e373be` | `Row` | `Fractional shift` | `multiplying the FFT by exp(-i*k*s*2*pi/N) shifts a band-limited periodic sequence by the real amount s samples (verified, error 4e-15)` |
| 885 | `c89f0889` | `Row` | `Spectral interpolation` | `zero padding the spectrum to 2*N bins (splitting the Nyquist bin in half) and inverse transforming interpolates a band-limited sequence exactly at the midpoints (verified, error 4e-15)` |
| 886 | `167d584f` | `Row` | `Poisson solver` | `for periodic -u'' = f the coefficients are u_k = f_k/k**2 for k != 0 (zero mean); verified on u = sin(2t) + cos(5t) with error 4e-15` |
| 887 | `b871949a` | `Row` | `Analytic signal` | `zeroing the negative-frequency bins and doubling the positive bins (keeping bins 0 and N/2) gives the analytic signal: cos(5t) -> exp(5*i*t) (verified, error 4e-15; see T12)` |
| 888 | `7a59b900` | `Row` | `Spectral accuracy` | `for smooth periodic functions the errors of spectral differentiation and interpolation decrease faster than any power of 1/N until rounding error is reached` |
| 889 | `e50c0a8b` | `Row` | `Gibbs and aliasing` | `a function with a discontinuity or an unresolved band is not reproduced exactly: aliasing and Gibbs oscillations appear` |


### Part P14 — PART 14 SPECIAL TRANSFORM SIZES, SMALL KERNELS AND SIZE SELECTION  (leaves 890..961)


#### P14.C01 Size classes and their cost  (leaves 890..908, 19 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Power-of-two sizes** | |
| 890 | `23351feb` | `Row` | `Best case` | `N = 2**L admits radix-2, radix-4, split-radix and Stockham algorithms with the lowest operation counts (split-radix 4*N*log2(N) - 6*N + 8 real operations) and the simplest permutations` |
| 891 | `af2237a9` | `Row` | `Odd powers of two` | `N = 2**(2m+1) has a leftover radix-2 stage in a radix-4 algorithm; split-radix and radix-8 avoid the penalty` |
| 892 | `314405b2` | `Row` | `Powers of three` | `N = 3**m uses radix-3 butterflies (4 real multiplications and 12 real additions per kernel with Winograd's 3-point kernel); measured total/(N*log2(N)) rises from 4.2 (N = 9) to 5.3 (N = 729)` |
| 893 | `1869967a` | `Row` | `Powers of five` | `N = 5**m uses the 10-multiplication 34-addition kernel; measured total/(N*log2(N)) rises from 4.6 (N = 25) to 5.2 (N = 625)` |
| 894 | `81f708d9` | `Row` | `Even composites` | `N = 2*M with odd M allows the real-FFT even-odd packing and a radix-2 first stage` |
| 895 | `735d706b` | `Row` | `Products of small primes` | `N = 2**a*3**b*5**c*7**d (7-smooth) are handled by mixed-radix Cooley-Tukey or Good-Thomas with small codelets at O(N*log N) cost with a small constant` |
| 896 | `c387fa15` | `Row` | `Total operation ratio` | `for the mixed-radix table the ratio total/(N*log2(N)) ranges from 2.3 (N = 8) and 2.6 (N = 16) through 4.4 (N = 15) to 5.3 (N = 729) under count-model` |
| | | | **Prime sizes** | |
| 897 | `34925e2a` | `Row` | `Prime N` | `not a product of smaller sizes: direct O(N**2), Rader (convolution of length N - 1) or Bluestein (convolution of length M >= 2*N - 1)` |
| 898 | `50a3ae54` | `Row` | `Primes with N - 1 a power of two` | `the Fermat primes 3, 5, 17, 257, 65537 have a Rader convolution of power-of-two length: the best case for Rader` |
| 899 | `0dd0e0e6` | `Row` | `Mersenne primes` | `N = 2**q - 1 (for example 127, 8191, 131071) have N - 1 = 2*(2**(q-1) - 1) with large odd factors, so Rader needs padding or recursion` |
| 900 | `20021ec5` | `Row` | `Prime plus structure` | `N = 2**k*p uses a power-of-two Cooley-Tukey factor and a Rader or Bluestein base case of size p` |
| 901 | `ab5b88d1` | `Row` | `Model crossovers` | `in the count-model the Bluestein algorithm is cheaper than the direct DFT for all N >= 21 and zero-padded Rader is cheaper for all primes p >= 23 (exhaustive search up to 2000)` |
| 902 | `22c926ed` | `Row` | `Rader at small primes` | `model totals: p = 5: Rader 72, direct 136, Winograd kernel 44; p = 17: Rader 496, Bluestein 2908, direct 2080; p = 257: Rader 15888, Bluestein 78876, direct 524800` |
| | | | **Padding for speed** | |
| 903 | `a90722c1` | `Row` | `Pad to a fast size` | `the zero-padded N' >= N transform samples the DTFT on a finer grid (N' bins) and is not the N-point DFT of the data: padding is exact for convolution, correlation and filtering (after truncation to the valid outputs) but changes the frequency grid of a spectrum` |
| 904 | `895f76b6` | `Row` | `Padding percentage` | `padding a size to the next power of two wastes up to 100 percent (N = 4097 to 8192), to the next 5-smooth or 7-smooth size usually under 6 percent (tables below)` |
| | | | **Sizes in applications** | |
| 905 | `d7f802e4` | `Row` | `Broadcast and radio` | `OFDM systems use power-of-two sizes such as 2048 and 8192 (2K and 8K modes); LTE uplink DFT precoding uses sizes 2**a*3**b*5**c` |
| 906 | `9ea4d3f9` | `Row` | `Audio and signal processing` | `block sizes of 256 to 4096 (power of two) are standard; spectral analysis sizes follow window length` |
| 907 | `23bccc05` | `Row` | `Image and volume data` | `image dimensions are padded to 5-smooth or 7-smooth sizes for 2D/3D FFT (T03)` |
| 908 | `701393d5` | `Row` | `Convolution` | `an FFT length M >= P + Q - 1 is the smallest fast size above the linear-convolution length` |


#### P14.C02 Small DFT kernels (every identity compared with the direct DFT or with instrumented counts)  (leaves 909..920, 12 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **N = 2 and N = 4** | |
| 909 | `75be43a4` | `Row` | `2-point DFT` | `X0 = x0 + x1 and X1 = x0 - x1 (4 real additions for complex data)` |
| 910 | `e899073a` | `Row` | `4-point DFT` | `X0 = (x0 + x2) + (x1 + x3), X1 = (x0 - x2) - i*(x1 - x3), X2 = (x0 + x2) - (x1 + x3), X3 = (x0 - x2) + i*(x1 - x3)` |
| 911 | `920c7ca3` | `Row` | `4-point count` | `16 real additions and no multiplications (8 complex additions; multiplication by -i is a swap and a sign change)` |
| | | | **N = 3** | |
| 912 | `55387c35` | `Row` | `3-point DFT` | `X0 = x0 + x1 + x2, X1 = x0 - (x1 + x2)/2 - i*(sqrt(3)/2)*(x1 - x2), X2 = x0 - (x1 + x2)/2 + i*(sqrt(3)/2)*(x1 - x2)` |
| 913 | `a55c0810` | `Row` | `3-point count` | `4 real multiplications (two real constants times complex data) and 12 real additions` |
| | | | **N = 6** | |
| 914 | `fa6586c7` | `Row` | `Good-Thomas 6 = 2*3` | `the 6-point DFT as a 2 x 3 two-dimensional DFT with maps n = 3*n1 + 2*n2 mod 6 and k = 3*k1 + 4*k2 mod 6: 8 real multiplications and 36 real additions (instrumented)` |
| 915 | `ebc3da34` | `Row` | `Cooley-Tukey 3 x 2` | `with W_6 twiddles: 16 real multiplications and 40 real additions (instrumented), the Good-Thomas form being cheaper` |
| | | | **N = 8** | |
| 916 | `fe4fb8a5` | `Row` | `Radix-2 8-point` | `4 real multiplications (by sqrt(2)/2, two per product with W_8 and W_8**3) and 52 real additions; a radix-2 split with W_8**k = (1 - i)/sqrt(2), -i, (-1 - i)/sqrt(2)` |
| 917 | `2c1a6b10` | `Row` | `8-point twiddles` | `W_8 = (1 - i)/sqrt(2), W_8**2 = -i, W_8**3 = (-1 - i)/sqrt(2), W_8**4 = -1, W_8**5 = (-1 + i)/sqrt(2), W_8**6 = i, W_8**7 = (1 + i)/sqrt(2)` |
| | | | **Larger kernels** | |
| 918 | `9436d020` | `Row` | `N = 5, 7, 9, 16` | `see the Winograd chapter; N = 16: 24 multiplications and 144 additions by instrumented split-radix` |
| 919 | `e1753f41` | `Row` | `Codelet sizes` | `straight-line codelets exist for sizes up to 64 or more in generator-based libraries; generated by symbolic optimisation of the dataflow` |
| 920 | `7342c432` | `Row` | `Hard-coded twiddles` | `a codelet embeds its twiddle constants as literals, so all trigonometric evaluations are removed from the inner loops` |


#### P14.C03 Library conventions verified on this machine  (leaves 921..925, 5 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Environment checks** | |
| 921 | `2000f16d` | `Row` | `No FFT library installed` | `numpy, scipy, pyfftw, mpmath and sympy are absent (find_spec check), no FFTW shared library is installed (ldconfig and library directory listing), and the Python standard library modules math, cmath, statistics, fractions, decimal, random and itertools contain no FFT function: no library convention can be verified here` |
| 922 | `5f4f015c` | `Row` | `Rule applied` | `no library behaviour is stated in this catalog; all conventions below are those of the implementations written for the verification` |
| 923 | `d854ef44` | `Row` | `Conventions of the verified implementations` | `forward transform X[k] = sum x[n]*exp(-2*pi*i*n*k/N) unnormalised; inverse by the conjugation trick with the factor 1/N; output in natural order; sign parameter -1 forward, +1 inverse` |
| 924 | `9d693f01` | `Row` | `Verification tolerance` | `every implemented algorithm agrees with the direct DFT to better than 1e-9 on complex inputs of modulus below 1.5 (usually 1e-13 to 1e-14 for N up to 256)` |
| 925 | `f1ddf886` | `Row` | `Counting instrumentation` | `operation counts come from instrumented complex arithmetic that charges 0 for multiplication by +-1 and +-i, 2 multiplications and 2 additions for (+-1 +- i)/sqrt(2) and 4 multiplications and 2 additions otherwise (the count-model)` |


#### P14.C04 Counts of fast transform sizes of the form 2**a*3**b*5**c*7**d not exceeding a bound (exact enumeration)  (leaves 926..929, 4 leaves)

| ord | key | kind | expression | counts of allowed sizes |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 926 | `07f9d6bf` | `Row` | `sizes <= 2**10 = 1024` | `powers of two: 11; 3-smooth (2**a*3**b): 41; 5-smooth: 87; 7-smooth: 143` |
| 927 | `531fff57` | `Row` | `sizes <= 2**16 = 65536` | `powers of two: 17; 3-smooth (2**a*3**b): 95; 5-smooth: 284; 7-smooth: 614` |
| 928 | `a9087266` | `Row` | `sizes <= 2**20 = 1048576` | `powers of two: 21; 3-smooth (2**a*3**b): 143; 5-smooth: 511; 7-smooth: 1286` |
| 929 | `e30f25ca` | `Row` | `sizes <= 2**24 = 16777216` | `powers of two: 25; 3-smooth (2**a*3**b): 202; 5-smooth: 836; 7-smooth: 2402` |


#### P14.C05 Next fast size at or above N (exact search; power of two, 5-smooth and 7-smooth)  (leaves 930..937, 8 leaves)

| ord | key | kind | expression | next power of two, next 5-smooth, next 7-smooth |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 930 | `82260795` | `Row` | `N = 1000` | `1024 (padding 2.4 percent), 1000 (0.0 percent), 1000 (0.0 percent)` |
| 931 | `8926129a` | `Row` | `N = 1009` | `1024 (padding 1.5 percent), 1024 (1.5 percent), 1024 (1.5 percent)` |
| 932 | `8496b844` | `Row` | `N = 4097` | `8192 (padding 100.0 percent), 4320 (5.4 percent), 4116 (0.5 percent)` |
| 933 | `83de0406` | `Row` | `N = 10007` | `16384 (padding 63.7 percent), 10125 (1.2 percent), 10080 (0.7 percent)` |
| 934 | `9174db66` | `Row` | `N = 65537` | `131072 (padding 100.0 percent), 65610 (0.1 percent), 65610 (0.1 percent)` |
| 935 | `db877464` | `Row` | `N = 100003` | `131072 (padding 31.1 percent), 101250 (1.2 percent), 100352 (0.3 percent)` |
| 936 | `7d43c36a` | `Row` | `N = 1000003` | `1048576 (padding 4.9 percent), 1012500 (1.2 percent), 1000188 (0.0 percent)` |
| 937 | `51b7234e` | `Row` | `window 1000..1100` | `7-smooth sizes: 1000, 1008, 1024, 1029, 1050, 1080; 5-smooth sizes: 1000, 1024, 1080` |


#### P14.C06 Model cost crossovers (count-model totals; the Bluestein and Rader rows use the instrumented split-radix totals)  (leaves 938..939, 2 leaves)

| ord | key | kind | expression | crossover found by exhaustive search |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 938 | `52083b27` | `Row` | `Bluestein against the direct DFT (all N)` | `Bluestein is cheaper than the direct DFT for every N >= 21 in the model (direct 6*(N-1)**2 + 2*N*(N-1) real operations)` |
| 939 | `10814172` | `Row` | `Rader with zero padding against the direct DFT (primes)` | `Rader is cheaper than the direct DFT for every prime p >= 23 in the model` |


#### P14.C07 Validation test vectors and output layout conventions (all vectors verified with the instrumented split-radix, N = 64 unless stated)  (leaves 940..961, 22 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **Test vectors** | |
| 940 | `7fde94f4` | `Row` | `Impulse` | `the transform of the unit impulse at n0 = 5 is W_N**(n0*k) (error 6e-16)` |
| 941 | `02ddab45` | `Row` | `Constant` | `the transform of the all-ones sequence is N at k = 0 and 0 elsewhere (exact)` |
| 942 | `9e3fa9af` | `Row` | `Single complex tone` | `x[n] = exp(2*pi*i*m*n/N) with m = 7 gives N at k = m and zero elsewhere (error 4e-14)` |
| 943 | `8a960811` | `Row` | `Shift theorem test` | `the circular shift by s = 9 multiplies the spectrum by W_N**(s*k) (error 7e-15)` |
| 944 | `a7767f98` | `Row` | `Linearity test` | `F(a*x + b*y) = a*F(x) + b*F(y) for random complex a, b (error 4e-15)` |
| 945 | `75c88c57` | `Row` | `Parseval test` | `sum abs(X)**2 = N*sum abs(x)**2 to rounding level` |
| 946 | `43aafc6e` | `Row` | `Hermitian test` | `for real data X[N-k] = conj(X[k]), tested on the real parts of random data` |
| 947 | `6893ecbb` | `Row` | `Ergun checker` | `testing linearity, the impulse response and the shift property on random inputs certifies a correct FFT in O(N*log N)` |
| 948 | `e5b7d1cb` | `Row` | `Cross-algorithm test` | `two independent algorithms (for example split-radix and Stockham) must agree to O(u*log N) on random data` |
| 949 | `a8ed64a9` | `Row` | `Round-trip test` | `IFFT(FFT(x)) = x to relative error of a few u (see the inverse part)` |
| 950 | `08b31c82` | `Row` | `Odd-size coverage` | `tests must include N = 1, primes, prime powers and sizes with large prime factors, since each triggers a different code path` |
| | | | **Frequency ordering and shifts** | |
| 951 | `71961dce` | `Row` | `Natural order` | `bin k of an N-point transform with sampling rate fs corresponds to frequency k*fs/N for k < N/2 and (k - N)*fs/N for k > N/2` |
| 952 | `068691b3` | `Row` | `Even N Nyquist bin` | `for even N the bin k = N/2 is its own conjugate partner (Nyquist), counted as -fs/2 or +fs/2 by convention` |
| 953 | `b0c442e7` | `Row` | `Zero-centred order, N even` | `fftshift moves the integer frequencies 0..N/2-1, -N/2..-1 into the order -N/2..N/2-1 (verified N = 8: 0, 1, 2, 3, -4, -3, -2, -1 becomes -4..3)` |
| 954 | `8d3616a4` | `Row` | `Zero-centred order, N odd` | `for N = 9 the order 0..4, -4..-1 becomes -4..4 (shift by floor(N/2), inverse shift by ceil(N/2))` |
| 955 | `64e034aa` | `Row` | `fftshift not an involution for odd N` | `ifftshift(fftshift(x)) = x but fftshift(fftshift(x)) = x only for even N` |
| 956 | `540b6836` | `Row` | `Shifting by a centred origin` | `placing the time origin at the centre multiplies the spectrum by (-1)**k for even N (shift by N/2)` |
| | | | **Memory layouts** | |
| 957 | `8ae40ab4` | `Row` | `Interleaved complex` | `(re0, im0, re1, im1, ...): natural for scalar code and library interfaces` |
| 958 | `6fd4cb31` | `Row` | `Split complex` | `separate re and im arrays: simpler SIMD and real-only hardware` |
| 959 | `9d687904` | `Row` | `Bit-reversed output` | `in-place DIF output, to be reordered or consumed in that order by a following inverse DIT` |
| 960 | `9e78a81a` | `Row` | `Digit-reversed output` | `in-place radix-r output` |
| 961 | `471c82a8` | `Row` | `Half-complex real output` | `N real numbers holding the Hermitian half spectrum, as in classical Fortran real FFTs` |


### Part P15 — PART 15 HISTORY, TAXONOMY AND COMPLEXITY LANDSCAPE  (leaves 962..1125)


#### P15.C01 Direct versus fast operation counts (count-model totals of real operations)  (leaves 962..966, 5 leaves)

| ord | key | kind | expression | direct 6*(N-1)**2 + 2*N*(N-1), radix-2 5*N*L - 10*N + 16, split-radix 4*N*L - 6*N + 8 and ratios |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 962 | `64564126` | `Row` | `N = 64` | `direct 31878; radix-2 1296; split-radix 1160; direct/split-radix 27.5` |
| 963 | `8a2a915b` | `Row` | `N = 1024` | `direct 8374278; radix-2 40976; split-radix 34824; direct/split-radix 240.5` |
| 964 | `9274dcf9` | `Row` | `N = 65536` | `direct 34358820870; radix-2 4587536; split-radix 3801096; direct/split-radix 9039.2` |
| 965 | `6905ee94` | `Row` | `N = 2**20` | `direct 8796078342150; radix-2 94371856; split-radix 77594632; direct/split-radix 113359.4` |
| 966 | `582ceb97` | `Row` | `Asymptotic ratio` | `direct/FFT grows like N/(4*log2(N)) (direct about 8*N**2 against about 4*N*log2(N))` |


#### P15.C02 Taxonomy of algorithms (applicability and defining property)  (leaves 967..991, 25 leaves)

| ord | key | kind | expression | applicability and key property |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 967 | `81bd05f4` | `Row` | `Radix-2 DIT (Cooley-Tukey)` | `N = 2**L; in place with bit-reversed input; twiddle before the butterfly sum` |
| 968 | `aedadb16` | `Row` | `Radix-2 DIF (Sande-Tukey)` | `N = 2**L; in place with bit-reversed output; twiddle after the butterfly difference; transpose of DIT` |
| 969 | `1af5a140` | `Row` | `Radix-4` | `N = 4**m; fewer twiddle products ((3/8)*N*L - N + 1) and half the passes of radix-2; base-4 digit reversal` |
| 970 | `8887cf2b` | `Row` | `Radix-8 and radix-16` | `N = 8**m, 16**m; larger codelets, fewer memory passes, structural twiddle counts (7/24)*N*L - N + 1 and (15/64)*N*L - N + 1` |
| 971 | `68d3bc0c` | `Row` | `Split-radix` | `N = 2**L; lowest classical count 4*N*L - 6*N + 8 for the power-of-two case; L-shaped butterfly` |
| 972 | `d4a6857f` | `Row` | `Conjugate-pair split-radix` | `same count; conjugate twiddle pairs allow one twiddle load per butterfly pair` |
| 973 | `c0a0915c` | `Row` | `Modified split-radix (scaled twiddles)` | `(34/9)*N*L + O(N) real operations; scale factors carried between stages` |
| 974 | `e5e004de` | `Row` | `Stockham autosort` | `N = 2**L (any radix); natural order in and out; two buffers; unit-stride access` |
| 975 | `c627add9` | `Row` | `Pease constant geometry` | `same wiring every stage; hardware friendly; not in place` |
| 976 | `c1c883b9` | `Row` | `Singleton mixed radix` | `arbitrary N with special kernels for 2, 3, 4, 5 and odd factors; in-place reordering` |
| 977 | `c2ff2ee3` | `Row` | `Mixed-radix Cooley-Tukey` | `N = r1*r2*...*rs; structural twiddle count N*sum(1 - 1/r_i) - (N - 1)` |
| 978 | `10149415` | `Row` | `Good-Thomas prime factor` | `coprime factors; CRT index maps; no twiddles; A(N1*N2) = N1*A(N2) + N2*A(N1)` |
| 979 | `bee8b7a3` | `Row` | `Winograd (WFTA)` | `small prime and prime-power kernels with minimal multiplications; nested form for coprime products` |
| 980 | `4393f07f` | `Row` | `Rader` | `prime N; cyclic convolution of length N - 1 by FFT or zero padding` |
| 981 | `eb610fd6` | `Row` | `Bluestein` | `any N; chirp convolution of length M >= 2*N - 1 by FFT; about 3 to 10 times a smooth FFT` |
| 982 | `d2c50a33` | `Row` | `Bruun` | `real data via real polynomial factorisation of z**N - 1; lower accuracy` |
| 983 | `9209e036` | `Row` | `Real-input FFT (half-length packing)` | `even N; one complex FFT of length N/2 plus 7*N/2 - 6 operations; Hermitian output of N/2 + 1 values` |
| 984 | `d383cab6` | `Row` | `Four-step and six-step` | `N = N1*N2 with N1, N2 near sqrt(N); contiguous sub-FFTs and transposes for cache, vector and distributed machines` |
| 985 | `802a75d8` | `Row` | `Cache-oblivious recursion` | `recursion with N1 about sqrt(N); Theta(1 + (N/L)*(1 + log_Z N)) misses` |
| 986 | `a60abda3` | `Row` | `Goertzel` | `single or few bins of real data; N multiplications and 2*N additions per bin` |
| 987 | `f47acd4d` | `Row` | `Sliding DFT` | `updates one bin per input sample with 1 complex multiplication and 2 complex additions` |
| 988 | `c59f64a6` | `Row` | `Pruned and transform-decomposed FFT` | `few nonzero inputs or few wanted outputs; cost about N*log2(min(L, M))` |
| 989 | `6daa7dbb` | `Row` | `Sparse FFT` | `k-sparse spectra; sublinear time O(k*log N) (exactly sparse)` |
| 990 | `2bf0d2f4` | `Row` | `NUFFT` | `nonuniform points; spreading, oversampled FFT, deconvolution` |
| 991 | `d9650294` | `Row` | `Fast-multipole (Edelman) FFT` | `approximate with controlled error; low communication volume` |


#### P15.C03 Complexity landscape and open questions  (leaves 992..998, 7 leaves)

| ord | key | kind | expression | statement |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 992 | `d52742e5` | `Row` | `Upper bound` | `the N-point DFT is computable with O(N*log N) arithmetic operations for every N (Cooley-Tukey for composites, Rader or Bluestein for primes)` |
| 993 | `270a099a` | `Row` | `Lower bound` | `an Omega(N*log N) lower bound is known only for restricted models (linear algorithms with bounded constants, Morgenstern 1973); no general superlinear lower bound for arithmetic circuits is known` |
| 994 | `130b4779` | `Row` | `Exact constants` | `for powers of two the best known real-operation count has leading term (34/9)*N*log2(N) (Johnson-Frigo 2007, Bernstein 2007 tangent FFT)` |
| 995 | `2a888167` | `Row` | `Multiplicative complexity` | `Winograd (1978) and Heideman-Burrus (1986) determined the minimum number of nontrivial multiplications for several DFT sizes, at the price of more additions` |
| 996 | `974e6764` | `Row` | `Dongarra-Sullivan` | `the FFT is listed among the top ten algorithms of the twentieth century (Computing in Science and Engineering 2000)` |
| 997 | `18030426` | `Row` | `Arithmetic versus data movement` | `modern implementations are limited by memory traffic, so the I/O lower bound Omega(N*log N/log M) and cache-friendly decompositions determine speed` |
| 998 | `6ce670c4` | `Row` | `Accuracy` | `the radix-2 FFT has rms error O(u*sqrt(log N)) and worst-case O(u*log N), far better than the direct DFT` |


#### P15.C04 Chronology (dates of the first publications as commonly cited)  (leaves 999..1021, 23 leaves)

| ord | key | kind | expression | event |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 999 | `52a11bf8` | `Row` | `about 1805` | `Gauss uses the FFT recursion for trigonometric interpolation of asteroid orbits (published posthumously in his collected works)` |
| 1000 | `2a5afdea` | `Row` | `1903` | `Runge gives a doubling algorithm for the analysis of periodic functions (Runge and Konig 1924 book)` |
| 1001 | `935115d9` | `Row` | `1942` | `Danielson and Lanczos publish the radix-2 doubling lemma (J. Franklin Institute 233)` |
| 1002 | `234e26f2` | `Row` | `1958` | `Good publishes the prime-factor algorithm (J. Roy. Statist. Soc. B 20)` |
| 1003 | `224be6c8` | `Row` | `1963` | `Thomas describes the same decomposition` |
| 1004 | `284bf03a` | `Row` | `1965` | `Cooley and Tukey publish the FFT (Math. Comp. 19, 297-301)` |
| 1005 | `274beea7` | `Row` | `1966` | `Gentleman and Sande (DIF, four-step ideas) and Stockham (autosort)` |
| 1006 | `1d4bdee9` | `Row` | `1968` | `Rader (prime N), Bergland (real FFT), Yavne (precursor of split-radix), Pease (constant geometry)` |
| 1007 | `1c4bdd56` | `Row` | `1969` | `Singleton (mixed radix); Rabiner, Schafer and Rader (chirp z-transform)` |
| 1008 | `1f49a378` | `Row` | `1970` | `Bluestein's linear filtering algorithm` |
| 1009 | `2049a50b` | `Row` | `1971` | `Schonhage and Strassen integer multiplication by FFT` |
| 1010 | `9abfafd6` | `Row` | `1976 to 1978` | `Winograd's small-N and prime-power algorithms` |
| 1011 | `174996e0` | `Row` | `1978` | `Bruun's algorithm` |
| 1012 | `15475523` | `Row` | `1984` | `Duhamel and Hollmann split-radix; Heideman, Johnson and Burrus on Gauss and the history of the FFT` |
| 1013 | `934449e6` | `Row` | `1990` | `Bailey's algorithm for hierarchical and external memory` |
| 1014 | `92444853` | `Row` | `1993` | `Dutt and Rokhlin nonequispaced FFT` |
| 1015 | `9b44567e` | `Row` | `1998` | `Frigo and Johnson, FFTW` |
| 1016 | `9c445811` | `Row` | `1999` | `Cache-oblivious FFT analysis (Frigo, Leiserson, Prokop, Ramachandran); fast multipole FFT (Edelman, McCorquodale, Toledo)` |
| 1017 | `ce2e9a4b` | `Row` | `2004` | `Van Buskirk beats the split-radix operation count at N = 64; Greengard and Lee Gaussian NUFFT (SIAM Review 46)` |
| 1018 | `cf2e9bde` | `Row` | `2007` | `Johnson and Frigo modified split-radix; Bernstein tangent FFT` |
| 1019 | `ca2c5568` | `Row` | `2012` | `Hassanieh, Indyk, Katabi and Price sparse FFT` |
| 1020 | `c52c4d89` | `Row` | `2019` | `Harvey and van der Hoeven O(n*log n) integer multiplication (published 2021)` |
| | | | **Rules** | |
| 1021 | `da2787ef` | `Rule` | `==== FALLBACK AND APPROXIMATION METHODS` | `FFT ====` |


#### P15.C05 Fallback Diagnosis - Which FFT Algorithm Rung Applies (spot-checked entries marked in text)  (leaves 1022..1026, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1022 | `4815ccf7` | `Rule` | `Fallback ladder for a length-N transform: 1 smooth N (primes 2,3,5,7)` | `mixed-radix Cooley-Tukey or Stockham with codelets; 2 N = N1*N2 coprime -> Good-Thomas; 3 large prime factor p -> Rader (length p-1 cyclic convolution, itself smooth-padded or smooth-chosen) or Bluestein; 4 anything else -> Bluestein with power-of-two M >= 2N-1 (about 3 FFTs of length M, i.e. 4 to 8 times a smooth transform of length N); 5 input outside memory or device -> out-of-core four-step or distributed slab/pencil; 6 precision demand beyond the format -> compensated or mixed-precision FFT.` |
| 1023 | `d5a345ff` | `Rule` | `Fallback trigger table for the planner` | `a plan fails or is rejected when workspace exceeds the limit, when the alignment or stride is unsupported by the vector codelet, when the size has a prime factor above the codelet range, or when the batch layout is not unit-stride; the generic response is to retry with a padded size, a copy into a contiguous buffer, or the Bluestein path.` |
| 1024 | `6c621145` | `Rule` | `Cost ordering rule for sizes` | `time(N) is not monotone in N; a smooth M slightly above N (zero-pad, if the application allows interpolation of the spectrum) is often faster than N itself when N has a prime factor above about 50; padding changes the frequency grid and is NOT valid when exact bin frequencies are required.` |
| 1025 | `081b7526` | `Rule` | `Smooth-size selection (next_fast_len)` | `choose the smallest M >= N of the form 2**a * 3**b * 5**c * 7**d (7-smooth); the worst padding ratio over that set is below 1.2 for N above 1000 and the search costs O(log**4 N) candidates; for real transforms an even M is required for the half-length packing.` |
| 1026 | `a11ad7cd` | `Rule` | `Decision criterion exact versus padded` | `padding is valid for convolution (linear convolution needs M >= len(a)+len(b)-1), for fast products and for zero-padded interpolation; it is not valid for a circular transform of period N, for the FFT of a periodic signal with non-integer period, and for algorithms whose output index set is tied to N (Gauss sums, cyclic codes).` |


#### P15.C06 Planning, Autotuning and Wisdom  (leaves 1027..1034, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1027 | `e77f7cfd` | `Rule` | `Planner modes (FFTW-style)` | `ESTIMATE picks a plan from an operation-count model without running anything; MEASURE times a restricted set of plans (default, seconds for large N); PATIENT and EXHAUSTIVE time wider sets (minutes to hours for N above 2**20); WISDOM_ONLY fails (returns no plan) if no stored measurement exists; plans created in a more patient mode may reuse wisdom of a less patient mode, never the reverse.` |
| 1028 | `f9305fc3` | `Rule` | `Wisdom portability rule` | `stored wisdom is valid only for the same precision, direction-independent problem class (size, strides, batch, in-place flag, alignment, real/complex), same CPU microarchitecture and same thread count; moving wisdom to a different machine gives valid but suboptimal plans, the transform output is unchanged.` |
| 1029 | `77a361dd` | `Rule` | `Dynamic programming planner` | `the best plan for a size N is built from best plans of its sub-problems (child sizes with their own strides); this assumes cost additivity and ignores cache interaction between stages, hence timing the final composed plan may show 10 to 30 percent deviation from the prediction.` |
| 1030 | `0b0db16d` | `Rule` | `Plan search space size` | `the number of distinct Cooley-Tukey factorisation trees of N = 2**L with radices 2 to 16 grows exponentially in L (see Counting plans in the FFT catalog); planners prune by memoising on (size, stride, vector length) and by pruning plans whose first-stage estimate exceeds the best by a factor 1.2 to 2.` |
| 1031 | `e0e4310d` | `Rule` | `Estimate-versus-measure decision rule` | `use ESTIMATE when the plan is created once and used fewer than about 100 times, MEASURE when it is reused thousands of times, and stored wisdom for production; measured plans for N = 2**20 typically beat estimated plans by 1.2 to 2 times on cached CPUs.` |
| 1032 | `1ab5e629` | `Rule` | `Planner timing noise` | `a measured plan must be timed with several repetitions and the minimum taken; a single run is dominated by cold-cache and frequency effects and mis-ranks plans within 10 percent.` |
| 1033 | `3902a753` | `Rule` | `Plan caching and thread-safety law` | `plan creation is not thread-safe in most libraries (it mutates global wisdom) while plan execution on distinct buffers is; create all plans in one thread, execute anywhere.` |
| 1034 | `f440c70c` | `Rule` | `Learned cost model fallback` | `when measuring is too costly (many shapes, JIT), fit a linear model time = a*flops + b*bytes_moved + c*stages per codelet class and choose the plan with minimum predicted time; the fit error should be below 20 percent or measure instead.` |


#### P15.C07 Radix, Size and Layout Decomposition Choices  (leaves 1035..1045, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1035 | `35bae2f7` | `Rule` | `Radix selection by register file` | `choose the largest radix whose butterfly fits in registers without spilling (radix 4 on 16 vector registers, radix 8 or 16 on 32 or more); flops per point drop from 5*log2(N) (radix 2 count 5N log2 N) to about 4.25*N*log2(N) for split-radix while the number of passes over memory falls as log_R(N).` |
| 1036 | `eb86bde9` | `Rule` | `Prime-factor versus Cooley-Tukey choice` | `Good-Thomas removes the twiddle multiplications at the price of non-contiguous index maps (CRT permutations) which cost cache misses beyond L1; use it for coprime factors whose product is below the L2 size and plain Cooley-Tukey above it.` |
| 1037 | `3a100aa4` | `Rule` | `Large-prime fallback ordering` | `for a prime factor p, prefer a direct codelet up to p = 13 to 64 (hard-coded Winograd-type or generic O(p**2) with fused butterflies), Rader from p = 17 when p-1 is smooth, Bluestein otherwise; the crossover is hardware dependent and must be measured.` |
| 1038 | `955a8cd9` | `Rule` | `Rader-versus-Bluestein by smoothness of p - 1` | `Rader needs a cyclic convolution of length p-1; if p-1 is 7-smooth it uses 3 FFTs of length p-1 (no padding), otherwise the convolution is padded to a smooth M >= 2(p-1)-1 and costs 3 FFTs of length M; compare 3*C(p-1) against 3*C(M) and against Bluestein 3*C(next_fast_len(2p-1)).` |
| 1039 | `bcb8b35a` | `Rule` | `Bluestein precision law` | `the chirp w_n = exp(-i*pi*n**2/N) must be computed with n**2 reduced mod 2N in exact integer arithmetic before the trigonometric call; without the reduction the phase error grows like n**2*eps and destroys all digits for N above about 10**4 in double precision.` |
| 1040 | `77a67430` | `Rule` | `Four-step decomposition (Bailey)` | `N = N1*N2 as N2 FFTs of length N1 on columns, multiplication by W_N**(n2*k1), N1 FFTs of length N2 on rows, one transposition; cost 5N log2 N flops plus two passes over the data, so two passes beyond cache are enough for N up to cache_lines**2 (checked in pure Python: N1=8, N2=16 matches the direct recursive FFT to 4e-14).` |
| 1041 | `53e7b601` | `Rule` | `Six-step variant` | `add two explicit transpositions to make every FFT stage unit-stride, three transposes in total; use when the memory system is penalised by strided access (vector GPUs, DRAM pages), skip the first and last transposition when the downstream consumer accepts transposed order.` |
| 1042 | `518b61f4` | `Rule` | `Cache-oblivious FFT (recursive, Frigo-Leiserson-Prokop-Ramachandran)` | `split N into sqrt(N) blocks of sqrt(N); cache complexity Theta(1 + (N/L)*(1 + log_Z N)) for line size L and cache size Z under the tall-cache assumption Z = Omega(L**2); no tuning parameter, typically 1.5 to 3 times slower than tuned blocked code because of recursion overhead and poor vectorisation, so fallback only when the cache sizes are unknown.` |
| 1043 | `7f878ca6` | `Rule` | `Blocked radix-R passes with Stockham autosort` | `choose R = 4 to 16 so that each pass reads and writes the array once; passes = ceil(log_R N); the autosort ping-pong buffer doubles workspace but avoids bit reversal, whose strided swaps are the dominant cost beyond the last-level cache.` |
| 1044 | `f298cb93` | `Rule` | `Bit-reversal avoidance rule` | `for convolution and spectral differentiation use DIF forward (natural in, bit-reversed out) and DIT inverse (bit-reversed in, natural out) so that no permutation is executed; valid whenever the pointwise multiplier is also stored in bit-reversed order.` |
| 1045 | `2214a393` | `Rule` | `Size-1 and size-2 degenerate guards` | `an FFT planner must special-case N = 1 (identity), N = 2 (butterfly) and zero-length (no-op) because codelet generators assume at least one stage and a division by N in normalisation.` |


#### P15.C08 SIMD, GPU, Multi-GPU and Distributed Layouts  (leaves 1046..1058, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1046 | `ac17e277` | `Rule` | `Vector layout choice` | `split (planar) real and imaginary arrays allow full-width vector multiplication of complex numbers with 2 fused operations per complex multiply-add; interleaved layout needs shuffles (one in-lane swap per complex product) but halves the number of streams; libraries convert at the first and last pass only.` |
| 1047 | `edc9c447` | `Rule` | `Slab versus pencil decomposition for 3D N**3 transforms on P ranks` | `slab splits one axis, needs 1 transposition (all-to-all) and is limited to P <= N; pencil splits two axes, needs 2 all-to-alls and scales to P <= N**2; communication volume per all-to-all is N**3/P elements per rank, latency term grows with the number of partners (P for slab, sqrt(P) for pencil).` |
| 1048 | `31029174` | `Rule` | `Brick (heFFTe-style) layouts` | `input and output in arbitrary 3D bricks, with reshape steps (pack, all-to-all or point-to-point, unpack) inserted only where the 1D transform axis is not local; reshape cost equals the all-to-all of N**3/P elements and dominates above a few hundred ranks, so overlap with computation by batching or tile pipelining.` |
| 1049 | `cba885d5` | `Rule` | `Distributed 1D FFT` | `three all-to-all transposes in the six-step form, or one in the transposed-output form (the result is left in transposed order, valid for convolution and PDE solvers); communication-bound lower bound Omega(N log N / (P log(N/P))) words moved per rank in the standard model.` |
| 1050 | `e84937d5` | `Rule` | `Multi-GPU 1D and 2D/3D fallback` | `when a plan is split over GPUs the library performs the slab or four-step exchange through peer links; the transform is only available for restricted sizes (power of two or small primes) and a restricted number of GPUs, and fails for other sizes, in which case fall back to one GPU with unified memory or an out-of-core four-step with host staging.` |
| 1051 | `6f307253` | `Rule` | `Batched transform layout (istride, idist, nembed)` | `a batch of B transforms of length N with strides is executed as one plan; the fastest layout is contiguous transforms (idist = N, istride = 1); for istride > 1 (columns of a row-major matrix) prefer to transform tiles of 8 to 32 columns together so that the access is vector-contiguous, which gives 2 to 5 times speed-up over one strided column at a time.` |
| 1052 | `01a00b8d` | `Rule` | `Strided and embedded fallback` | `if a strided or embedded layout is unsupported by the vector kernels, copy the transform lines into a contiguous scratch tile (size 32 lines), transform in cache and scatter back; extra traffic is 2 reads and 2 writes of the data but runs at cache bandwidth.` |
| 1053 | `bdbe8775` | `Rule` | `GPU shared-memory radix decomposition` | `sizes up to the shared-memory capacity (about 4096 to 16384 complex single-precision points per block) are done in one kernel; larger sizes use two kernels (four-step with a global-memory transposition) and above the square of that capacity three kernels; the number of global-memory passes is ceil(log N / log N_shared).` |
| 1054 | `d7052679` | `Rule` | `GPU twiddle strategy` | `compute twiddles with the hardware sincospi on the fly (accuracy about 1 to 2 ulp in single precision) or read them from a table in constant or texture memory; for double precision on consumer GPUs with a 1:32 or 1:64 double rate the transform is compute-bound and a table is mandatory.` |
| 1055 | `58832613` | `Rule` | `GPU half-precision FFT` | `FP16 transforms keep sums in FP32 for accumulations and need a scale factor to avoid overflow beyond 65504; relative error grows like log2(N)*2**-11 so FP16 is usable for N up to about 2**12 for 3 digit results and requires per-stage scaling by 1/2 (scaled FFT) above that.` |
| 1056 | `52ab872d` | `Rule` | `Distributed fallback to compression` | `when the all-to-all dominates and the application tolerates 1e-3 relative error, send the exchanged data in reduced precision (FP32 or FP16 or block floating point) and keep local FFTs in the original precision; error in the transform grows like the exchange rounding times sqrt(3) (three transposes) rather than log N.` |
| 1057 | `fde40f54` | `Rule` | `Communication-avoiding batching for many small 3D FFTs` | `replace one distributed FFT by P independent local FFTs (one per rank) whenever the problem set contains at least P independent transforms; this removes all communication and is the correct fallback for ensemble or time-loop workloads.` |
| 1058 | `20039615` | `Rule` | `Hybrid MPI plus threads decomposition` | `use one rank per node and threaded local FFTs to reduce the number of partners in the all-to-all from P to P/threads; the communicator size, not the flop count, sets scaling past 10**3 ranks.` |


#### P15.C09 Real-Input, Symmetric-Input and In-Place Fallbacks  (leaves 1059..1066, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1059 | `e7944b63` | `Rule` | `Real-input savings` | `a length-N real FFT costs about half of a complex FFT of length N (N/2 complex FFT plus an O(N) untangling pass, 2.5 N log2 N flops against 5 N log2 N) and stores N/2+1 complex outputs; two real sequences can be transformed with one complex FFT and separated by X1[k] = (Z[k] + conj(Z[N-k]))/2 and X2[k] = (Z[k] - conj(Z[N-k]))/(2i) (checked in pure Python to 2e-15).` |
| 1060 | `e6e1cbf1` | `Rule` | `Real transform packing choice` | `for odd N the half-length packing is impossible; use a complex FFT of length N with discarded redundancy, the Rader or Bluestein route for odd primes, or pad to an even smooth M; the cost is then close to the complex transform, not half.` |
| 1061 | `0800830f` | `Rule` | `Symmetric-input transforms (DCT, DST, DHT) via FFT` | `an even-extension DCT-II of length N costs one real FFT of length 4N naive, one complex FFT of length N with pre- and post-twiddle in the standard algorithm (about 2.5 N log2 N flops), so route the DCT/DST through the FFT only if no native DCT/DST library path exists.` |
| 1062 | `af2fdb38` | `Rule` | `In-place versus out-of-place fallback` | `in-place power-of-two Cooley-Tukey needs bit reversal or a DIF/DIT pair; out-of-place Stockham needs a second buffer but is faster beyond cache; in-place multi-dimensional real transforms need padding of the last axis to 2*(N/2+1) reals; if the padded layout is not acceptable, use an out-of-place transform.` |
| 1063 | `bab74af5` | `Rule` | `Transposition fallback for multi-dimensional transforms` | `a 2D transform can be done as row FFTs, transpose, row FFTs (and optionally transpose back); the in-place transposition of a non-square matrix needs cycle-following in O(N log N) time or a blocked out-of-place copy; for N above the cache size the transposition costs as much as one FFT pass and must be fused with the second FFT.` |
| 1064 | `f90e0b72` | `Rule` | `Hermitian-symmetric output storage` | `a real N-point FFT stores N/2+1 values per line; in multi-dimensional transforms only the last axis is halved, the remaining axes are full complex FFTs; users who need the full spectrum must reconstruct the missing half by X[-k] = conj(X[k]) with the negative-index convention for every axis.` |
| 1065 | `07699d4a` | `Rule` | `Zero-padded and zero-output transforms` | `when more than half of the inputs are known zeros, use the pruned-input transform (see pruned entries below); when half of the outputs are not needed (upsampling interpolation, linear convolution trim) use the decimation-in-frequency pruned form that skips the unused butterflies.` |
| 1066 | `c77a1916` | `Rule` | `Odd-length power-of-two-plus-one problem` | `sizes N = 2**k + 1 arising from Chebyshev grids are prime or nearly prime in many cases; do not run a complex FFT of that length, but embed in a DCT-I of length N (even extension to 2N-2 = 2**(k+1), a power of two), which is exactly the Chebyshev-node transform used by spectral methods.` |


#### P15.C10 Convolution, Multiplication and Streaming Fallbacks  (leaves 1067..1082, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1067 | `ae201912` | `Rule` | `FFT-convolution crossover to direct` | `linear convolution of two length-n sequences costs about 2n**2 real flops directly and about 3 FFT passes of length M = 2**ceil(log2(2n-1)) plus pointwise products with the real-input savings; the model count puts the crossover between n = 32 and n = 64 for double precision on a scalar machine (model: direct 2048 flops against 3264 at n = 32, 8192 against 7488 at n = 64, checked), and at n = 16 to 128 on SIMD hardware depending on kernel quality.` |
| 1068 | `8cff0406` | `Rule` | `Unbalanced convolution fallback` | `for lengths n (long) and m (short), cost n*m for direct, 3*M log2 M for one FFT with M >= n+m-1, and overlap methods use blocks of size L >= 2m; choose L near 4m to 8m (minimum of (L/(L-m+1))*log2 L per output sample); for m below about 30 direct convolution wins.` |
| 1069 | `941c3eb6` | `Rule` | `Overlap-add (block length B input segments, FFT length L = B + m - 1, tails added)` | `output equals the direct convolution exactly in exact arithmetic; spot check with h of length 33, B = 32, L = 64 and 1000 input points matched direct convolution to 5e-15.` |
| 1070 | `07bf043e` | `Rule` | `Overlap-save (discard first m-1 outputs of each circular block)` | `same cost as overlap-add, no add of tails, needs history of m-1 inputs; fast convolution with L = 64 and m = 33 verified against direct (5e-15); prefer overlap-save when the filter is time-varying per block because no tail state beyond input history is carried.` |
| 1071 | `7dd9e61b` | `Rule` | `Partitioned convolution for long impulse responses (uniform and non-uniform partitions)` | `split the filter into blocks of length B, keep a frequency-delay line of FFT(input blocks) and sum products with the filter-block spectra; latency B samples, cost per block about (m/B) pointwise multiplications plus 2 FFTs; non-uniform partitioning (B, B, 2B, 4B, ...) gives zero-latency for the first partition and logarithmically fewer FFTs.` |
| 1072 | `e1d480ed` | `Rule` | `Real-time streaming fallback` | `when the FFT block cannot meet the deadline (latency below B/fs), run the head of the impulse response with direct time-domain filtering (length up to the FFT latency) and the tail with partitioned FFT; the split point is where direct cost n_head per sample equals the FFT amortised cost.` |
| 1073 | `c290f8fe` | `Rule` | `Short-by-long Toom-Cook, Karatsuba and NTT fallback for products` | `below about 32 to 64 words use schoolbook, 64 to 300 words Karatsuba (O(n**1.585)), 300 to a few thousand words Toom-3/Toom-4 (O(n**1.465), O(n**1.404)), above that FFT-based; with the exact breakpoints tuned per CPU; for polynomial products with floating coefficients use the FFT only when the dynamic range of coefficients is below about 2**(53 - 2*log2 n) bits.` |
| 1074 | `a86748a0` | `Rule` | `Precision law for FFT convolution of integers` | `the double-precision FFT product is exact if every output coefficient c satisfies \|c\| < 2**53 / (C*log2 n) with C about 1 to 4 (error about c_max * eps * log2 n); for 32-bit coefficient limbs and n up to 2**20 this fails, so split inputs into 12 to 16 bit pieces (3 or 4 limbs) or use NTT modulo primes.` |
| 1075 | `63130821` | `Rule` | `Number-theoretic transform (NTT) fallback` | `for exact integer convolution with outputs below the product of chosen word-size primes use 2 to 3 primes p = c*2**k+1 (for example 998244353 = 119*2**23+1, 469762049, 167772161) and CRT; exact for lengths up to 2**23; cost 3 NTTs per prime with Montgomery or Barrett reduction, 1.5 to 3 times slower than the float FFT for equal word size but with no rounding.` |
| 1076 | `18487db5` | `Rule` | `Schoenhage-Strassen choice` | `products of n-bit integers via NTT over the ring Z/(2**M+1) with M about sqrt(2n), roots of unity powers of two (multiplication by a power of 2 is a shift and an addition), recursion gives O(n log n log log n); wins over Karatsuba/Toom beyond about 10**4 to 10**5 bits and is replaced by float or multi-prime FFT products in practice above 10**6 bits for hardware-friendly code.` |
| 1077 | `0ce326d7` | `Rule` | `Furer and Harvey-van der Hoeven asymptotics` | `O(n log n 2**(O(log* n))) (Furer 2007) and O(n log n) (Harvey-van der Hoeven 2019) integer multiplication via Gaussian-resampling and multivariate FFT reductions; the asymptotic constants make crossover beyond 2**(1729**12) bits for Harvey-van der Hoeven, so neither is a fallback for any practical size, only a certified complexity bound.` |
| 1078 | `fa272017` | `Rule` | `Truncated FFT (van der Hoeven)` | `evaluate or interpolate a polynomial at only the first m points (m not a power of two) in time about m log m with no jump at powers of two, by pruned butterflies with a bit-reversed index set; saves up to 2 times at sizes just above a power of two (so product cost becomes smooth in the output size rather than stair-stepped).` |
| 1079 | `f66582bb` | `Rule` | `Transposed FFT (Tellegen principle)` | `the adjoint of an FFT with a given graph is obtained by reversing the data-flow, same cost up to O(N); used for middle products and for the fast evaluation-interpolation dual (transposed multipoint evaluation).` |
| 1080 | `9efd4f6e` | `Rule` | `Three-prime or two-double (double-double) FFT convolution split` | `break inputs into balanced digits, use two FFT calls with complex packing of two real digit sequences each, recombine with 4 pointwise products; saves 25 to 50 percent over naive real digit splitting.` |
| 1081 | `116ba02e` | `Rule` | `Karatsuba-over-FFT fallback in recursion` | `inside the multiplication of very large numbers, switch the leaf FFT length to a direct Karatsuba or schoolbook product when the pointwise coefficients themselves are small integers (below 64 limbs), because the inner products of an FFT multiplication are products of smaller numbers.` |
| 1082 | `3c31b000` | `Rule` | `Negacyclic and wrap-around fallback` | `for products modulo x**n + 1 use a weighted transform (twist by powers of a 2n-th root of unity) at the cost of two O(n) multiplications instead of padding to 2n; for modulo x**n - 1 the cyclic transform is direct; Mersenne-modulus transforms use a non-power-of-two length with irrational-base weighted FFT (Crandall-Fagin) and a rounding check on the weights.` |


#### P15.C11 Mixed-Precision and Error-Compensated FFTs  (leaves 1083..1091, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1083 | `7bff2d62` | `Rule` | `Compensated twiddles` | `generate W_N**k in extended precision (double-double or 64-bit long double) and round to working precision once; this lowers the rms FFT error from about 0.6*eps*sqrt(log2 N) with naive recurrence twiddles to about 0.3*eps*sqrt(log2 N), and avoids the error growing like N*eps for the trigonometric recurrence method.` |
| 1084 | `c4cc7544` | `Rule` | `Mixed-precision FFT (low-precision transform plus refinement)` | `compute X0 = FFT_lo(x) in single or half precision, form the residual x - IFFT_hi(X0) in high precision, apply FFT_lo on the residual and correct; each pass gains about 3 to 4 decimal digits for FP16 and 6 to 7 for FP32, convergence requires the condition number of the (unitary) DFT, which is 1, so two refinement passes reach double accuracy from FP32.` |
| 1085 | `c5cc7bbc` | `Rule` | `Ozaki-style error-free splitting FFT` | `split every input x = x1 + x2 + ... + xs with xj carrying 8 to 11 mantissa bits so that all partial products inside a low-precision matrix multiply are exact; sum with higher-precision accumulators; applied to DFT matrix products (FFT as small dense GEMMs on tensor cores), s = 3 splits reach double accuracy from FP16 inputs at a cost of s*(s+1)/2 low-precision products.` |
| 1086 | `59b70078` | `Rule` | `Tensor-core FFT` | `decompose N = N1*N2 with N1 = 16 to 64 so that the length-N1 DFTs are dense matrix products with the DFT matrix held in registers; reaches 1.5 to 4 times the throughput of FFT on vector cores in FP16 with error about 1e-3 relative to the input norm and requires scaling to avoid FP16 overflow.` |
| 1087 | `f2bc3b5b` | `Rule` | `Error law summary for fallbacks` | `rms relative error of a good FFT is about eps*sqrt(log2 N) (random roundoff, optimal twiddles) and worst case eps*c*log2 N; Cooley-Tukey with tabulated accurate twiddles obeys it, the sin/cos recurrence of the twiddles gives error O(eps*N) per twiddle for N above about 10**6; four-step with precomputed inter-pass twiddles keeps the same law.` |
| 1088 | `0b5c6982` | `Rule` | `Block floating point FFT (fixed-point hardware)` | `scale by 1/2 per stage when a stage may overflow (conditional scaling by the maximum magnitude per stage), giving SNR of about 6.02*B - 10*log10(N) - 4 dB for B-bit words in the unscaled worst-case model; use unconditional 1/2 per radix-2 stage only for white inputs because it loses log2 N bits.` |
| 1089 | `fbe144d4` | `Rule` | `Overflow and denormal diagnostics` | `overflow occurs when the input has \|x\|_infinity * N approaching the format range (FP32: N*\|x\| above 3.4e38, FP16: above 65504) because the DC bin is the sum; denormal outputs cost 10 to 100 cycles each on x86, so flush-to-zero or add a tiny DC offset when a spectrum has many small outputs (silence in audio).` |
| 1090 | `37e11773` | `Rule` | `Twiddle-table accuracy diagnostic` | `verify a table by checking max over k of abs(W**k * W**(N-k) - 1) and the circle error abs(\|W**k\|**2 - 1); reject tables with error above 2*eps; use symmetry reduction to the first octant (N/8 points) and rebuild the other seven by exchanging and negating components so that the table has 8-fold exact symmetry.` |
| 1091 | `dbc9cde2` | `Rule` | `Round-trip diagnostic` | `error of IFFT(FFT(x)) against x should be below 2*eps*sqrt(log2 N)*\|x\|; a larger value means a defective plan (wrong alignment, stale wisdom, mismatched normalisation or precision), a smaller value indicates cancellation of systematic errors and is not a proof of correctness; always also check Parseval sum\|x\|**2 = sum\|X\|**2/N.` |


#### P15.C12 Pruned, Truncated, Sparse and Partial-Output Fallbacks  (leaves 1092..1100, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1092 | `20ed65ed` | `Rule` | `Output pruning (K outputs of N, DIF)` | `fold the input into K bins by sums of N/K strided points (N additions) and then take a K-point FFT; this computes the equispaced subset X[(N/K)*m] exactly (checked, 4e-15) in N + (K/2)*log2 K butterfly-adds; for N = 1024, K = 16 this is 1056 against 5120 butterflies in the full FFT, 4.8 times less.` |
| 1093 | `303059f7` | `Rule` | `Input pruning (only K nonzero inputs of N)` | `the first log2(N/K) stages of DIT process only the nonzero blocks; cost N log2 K / 2 + K*(N/K) log2(N/K)/2 rather than N log2 N / 2 butterflies, so the saving is by the factor log2 N / log2 K for K nonzero consecutive inputs.` |
| 1094 | `0ce4d731` | `Rule` | `Pruning applicability` | `pruning pays only for contiguous or regularly spaced nonzero or required sets (power-of-two blocks); for random sparse sets the overhead of index bookkeeping cancels the saving and the full FFT with SIMD codelets is faster once K/N above about 0.1 to 0.25.` |
| 1095 | `91e48a9d` | `Rule` | `Goertzel fallback for a few bins` | `the second-order recurrence computes one DFT bin in N real multiplications and 2N additions per bin with one real coefficient (2*cos(2*pi*k/N)); it beats the FFT when the number of required arbitrary bins is below about (5/2)*log2 N; numerically stable for bins away from DC, with error growth O(N) in the recursion for k near 0 or N/2 in low precision.` |
| 1096 | `bf29ced3` | `Rule` | `Sliding DFT fallback` | `update of one bin for each new sample in O(1) complex operations by X_k[n+1] = (X_k[n] - x[n-N] + x[n]) * W_N**(-k); error accumulates like n*eps and is bounded by damping the pole radius to r = 1 - 1e-6 (modified sliding DFT) at the cost of a small bias; reset by an exact FFT every 10**4 to 10**6 samples.` |
| 1097 | `c1e074cf` | `Rule` | `Zoom FFT / chirp-z for a band` | `when only M bins in a narrow band of width B_w are needed from N samples, either mix to baseband, low-pass and decimate by N/M then FFT of length M (cost about N*taps + M log M) or evaluate the chirp-z on the band with Bluestein (3 FFTs of length at least N+M-1); choose by whether a good decimation filter exists.` |
| 1098 | `46bfa1e8` | `Rule` | `Sparse FFT (sFFT, k-sparse spectrum)` | `bucketing with flat-window filters and iterative peeling gives O(k log N) to O(k log N log(N/k)) time and sample complexity for exactly k-sparse spectra and approximate recovery with error comparable to the best k-term tail; fails if spectrum is not sparse (more than about 10**-3 N non-negligible bins, the FFT is faster) or the noise floor hides bins.` |
| 1099 | `ffe9104d` | `Rule` | `Pruned FFT with error estimate` | `for the 'top K' bins of a smooth spectrum, take the strongly decimated first stage (low-pass folding) and verify with the Parseval residual; if the residual energy is above tolerance, fall back to the full FFT.` |
| 1100 | `6110d3fe` | `Rule` | `Single-bin and partial transforms through the FFT algebra` | `use the transform decomposition (several short FFTs combined by twiddles) for the first K of N outputs; for K = N/2 this is the split-radix output-pruned form and saves one stage of N/2 butterflies.` |


#### P15.C13 Fault Tolerance, Recomputation and Out-of-Core  (leaves 1101..1108, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1101 | `d34bff0e` | `Rule` | `Algorithm-based fault tolerance (ABFT, Jou-Abraham)` | `encode the input with a checksum, for example the DC value, and verify that the transform has sum_k X[k] = N*x[0] (inverse-FFT identity at index 0) and sum_n x[n] = X[0]; cost O(N) and detects any single corrupted output after the last stage, but a fault inside a butterfly multiplier cancels exactly in the pair sum.` |
| 1102 | `53c14bdb` | `Rule` | `Checksum blind spot (checked)` | `injecting an error of 1e-3 into one twiddle product at an intermediate stage of N = 256 left the sum checksum unchanged at 3e-14 (the error enters as +t and -t in the two butterfly outputs) while the Parseval checksum sum\|X\|**2 = N*sum\|x\|**2 jumped from 3.6e-12 to 4.3e-3; use at least one weighted or energy checksum, not only the plain sum.` |
| 1103 | `2384a6f1` | `Rule` | `Weighted checksum design` | `use two checksums with generic weights (for example weights w_k = 1 and w_k = W_N**k times an irrational constant) so that a single error of unknown position and magnitude can be located from the ratio of the two syndromes; threshold must be set at about 100*eps*sqrt(N)*\|x\| to avoid false alarms from rounding.` |
| 1104 | `6596594e` | `Rule` | `Recompute and checkpoint policy` | `a faulty stage is recomputed from the previous stage (checkpoint = array of N points per stage costs memory N*log N, so store every sqrt(log N)-th stage or only the input); expected overhead of ABFT plus recompute is 5 to 15 percent in published GPU and CPU studies (standard statement, not re-measured).` |
| 1105 | `19a03ec8` | `Rule` | `Parseval and unitarity check of a plan` | `after planning, run the transform on a random vector and compare the energy and a random-bin direct evaluation (cost N per bin); if either deviates by more than c*eps*sqrt(log2 N) the plan is rejected and replaced by a safe fallback plan (Bluestein or plain recursive radix-2).` |
| 1106 | `f0782b37` | `Rule` | `Out-of-core FFT` | `for N beyond main memory use the four-step form with each pass reading and writing the array once from disk, I/O volume 4N words for two passes (read, write, read, write); with blocked columns chosen so that N1 x B tile fits in memory; throughput is disk bandwidth bound, flops negligible.` |
| 1107 | `77c200e0` | `Rule` | `Run-to-run reproducibility rule` | `bitwise-identical output needs a fixed plan, fixed thread partition and fixed summation order; the planner and parallel decompositions otherwise change rounding, the observed difference between plans of the same transform is about eps*sqrt(log2 N), so tests must use a tolerance, never equality.` |
| 1108 | `9119d118` | `Rule` | `Defect detection by two plans` | `transform with two different plans (for example radix-2 Stockham and mixed radix) and compare; the difference should be of the order of eps*sqrt(log2 N)*\|x\|; used by validation suites and for silent-data-corruption screening on large clusters.` |


#### P15.C14 Cross-References to Sibling Catalogs  (leaves 1109..1110, 2 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1109 | `b022dee9` | `Rule` | `Fallback pointers (DFT catalog)` | `bin-level frequency, window and leakage fixes are in the DFT fallback part; NUFFT, Bluestein, chirp-z and Rader derivations are in this catalog (parts 3 and 12); convolution theorems are in the convolution entries of this catalog and the DFT catalog.` |
| 1110 | `9a95eb1a` | `Rule` | `Fallback pointers (numerics)` | `rounding models and condition numbers are in the NUM and functional-approx catalogs; use the ULP kernels there for twiddle generation (sincospi, Cody-Waite range reduction), do not reimplement.` |


#### P15.C15 Further Algorithm-Level Fallbacks  (leaves 1111..1125, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1111 | `17f075ad` | `Rule` | `Split-radix versus radix-4 selection on SIMD` | `split-radix has the lowest flop count (4 N log2 N - 6 N + 8 real operations for power-of-two N, see the split-radix part) but irregular butterflies; on 4-wide or wider vectors a radix-4 or radix-8 Stockham with fused multiply-add often matches it in time, so choose by measurement, not by flop count.` |
| 1112 | `efb87f03` | `Rule` | `FMA-aware twiddle multiply` | `a complex product by a twiddle takes 4 FMA-class operations (2 multiplications plus 2 fused) instead of 6 flops, and the three-multiplication form (Karatsuba-like) saves one multiplication at the cost of 3 extra additions and a precomputed table of (c, s-c, c+s), worth it only on machines where multiplication is slower than addition.` |
| 1113 | `3bdc5be0` | `Rule` | `Rotation-free butterfly for radix 4` | `multiplication by -i is a swap and a sign change, so radix-4 butterflies need only 3 nontrivial twiddle multiplications for 4 outputs and 8.5 real operations per point per radix-4 pass in the standard count versus 5 per radix-2 pass pair; use radix 4 whenever N has factors 4.` |
| 1114 | `ab04c05e` | `Rule` | `Number of planner threads and the batch-versus-single decision` | `for B independent transforms of size N with B at least the number of cores, parallelise over the batch (no communication); only for B small split the single transform by four-step with threaded passes, because intra-transform parallelism adds a barrier per pass.` |
| 1115 | `159d6b83` | `Rule` | `Precision-conversion fallback for unsupported types` | `if no half, quad or integer FFT exists, convert to the nearest supported type, transform and convert back; this is valid only with the error law of the larger format; for quad precision use double-double FFT (error about 1e-30) at a cost of 10 to 20 times the double FFT.` |
| 1116 | `3017dbb3` | `Rule` | `Arbitrary-precision FFT by splitting` | `with multiprecision floats of p bits, use a floating FFT with working precision p + log2 N + guard bits (typically 10 to 20 more bits), because the error law eps*sqrt(log2 N) loses about log2(log2 N)/2 + 2 bits; verify the final result by a modular checksum (mod 2**64 - 1 or a small prime) of the product.` |
| 1117 | `a68869b4` | `Rule` | `Strided one-dimensional FFT through the Chinese remainder map` | `for a non-contiguous axis of length N = N1*N2 (coprime) use Good-Thomas index maps so that each sub-transform is a regular strided access of the original array without any explicit data copy; fails when the CRT map breaks vector alignment.` |
| 1118 | `195efcf0` | `Rule` | `Zero-padding for resolution versus for speed` | `padding to M = r*N only interpolates the DTFT, it does not add information; use it for peak interpolation (parabolic or three-point on the main-lobe), not for true resolution, whose limit is 1/(N*dt) of the original record.` |
| 1119 | `bf569e18` | `Rule` | `Rectangular-to-polar FFT (polar and log-polar grids) fallback` | `no FFT exists for exact polar grids; use the pseudo-polar FFT (shear-based) or the NUFFT of type 2 with kernel width w = 6 to 12 for 1e-6 to 1e-12 tolerance (cost about N**2 log N + w**2 N**2 for a 2D image, see the NUFFT part).` |
| 1120 | `c168b61f` | `Rule` | `Prime-power and non-smooth multidimensional sizes` | `for N1 x N2 with N2 prime, transform axis 1 with the smooth algorithm and axis 2 with Rader or Bluestein; the total cost is dominated by the worst axis, so rebalance by padding that axis only when the application allows.` |
| 1121 | `6fec5dd5` | `Rule` | `Accuracy-versus-speed table for twiddle generation` | `direct sincos 0.5 to 1 ulp at 20 to 60 cycles each, recurrence (cos(a+d) from cos(a)) error growth O(k*eps), table of octant values 0 ulp with exact symmetry, complex-exponential by repeated squaring W**(2**j) error O(log k * eps); table lookup is the production choice above N = 2**10.` |
| 1122 | `2d70251b` | `Rule` | `Detecting that a transform has been given a wrong normalisation` | `forward unnormalised and inverse 1/N is the default in most libraries; unitary variants scale by 1/sqrt(N); a missing factor shows as a Parseval ratio of N or 1/N or sqrt(N), which fingerprints the mistake (ratio check costs O(N)).` |
| 1123 | `b8884ac6` | `Rule` | `Fallback for in-place real transforms with insufficient padding` | `when the user array has no room for the two extra reals, run the real-to-complex transform out-of-place into a scratch of N/2+1 complex and copy back the first N reals of the packed half-complex form (halfcomplex r0 r1 ... r_(N/2) i_(N/2-1) ... i1), losing nothing.` |
| 1124 | `742276b5` | `Rule` | `Interpolation by FFT fallback (spectral zero-fill)` | `to upsample by an integer factor r, zero-fill the middle of the spectrum and split the Nyquist bin (X[N/2]/2 at both +- frequencies) so that the result is real for real input; skipping the Nyquist split gives a complex-valued error of relative size \|X[N/2]\|/\|x\| at the interpolated points.` |
| 1125 | `cdc967c9` | `Rule` | `Toeplitz and Hankel circulant-embedding fallback` | `embed an n x n Toeplitz matrix in a 2n circulant (FFT of length 2n smooth), cost 3 FFTs of length 2n plus O(n) instead of n**2; for ill-conditioned Toeplitz systems the FFT product is accurate componentwise only to about eps*\|T\|*\|x\| norm-wise, not entrywise.` |


# 17. REGENERATION
Rebuild `.vfft` from `fft-algorithms.md` whenever the embedded SHA-256 (§16.3) changes.
