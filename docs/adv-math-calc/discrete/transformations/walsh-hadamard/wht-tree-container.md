# WALSH-HADAMARD TRANSFORM FAMILY TREE CONTAINER — `WhtTree` (`$std::tree::wht`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `walsh-hadamard-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::wht` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 835 entries** of [`walsh-hadamard-transforms.md`](./walsh-hadamard-transforms.md) (121 table rows + 714 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16261..E16268` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a binary-structured sequence, Boolean function or Hadamard order, which Walsh-Hadamard-family transform applies, what are its ordering, matrix, fast algorithm, spectrum properties and construction results, and which approximation is used when exact computation is too costly?"*

```mermaid
flowchart LR
    CAT["walsh-hadamard-transforms.md<br/>(835 entries)"] --> BLD["WhtTreeBuilder"] --> V[".vwht (mmap, CRC32C)"] --> TREE["WhtTree"] --> EMIT["WhtEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **11 Parts**, **77 Chapters**, **82 Groups**, **835 Leaves** (714 rules + 121 rows), **171 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **15402 B (~15.0 KiB)**; Cold (Tier 4) = 16N: 13360 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: WhtLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: WhtBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: WhtLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vwht` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`WhtEpochGuard`); `.vwht` magic `"VWHT"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16261..E16268`)
```vetra
$struct: $state_whttree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_whttree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_whttree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_whttree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_whttree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_whttree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_whttree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "wht_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_whttree_empty;
    $transition: ($from <- &$state_whttree_empty,          $to <- &$state_whttree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_whttree_ingesting; }
    $transition: ($from <- &$state_whttree_ingesting,      $to <- &$state_whttree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_whttree_canonicalizing; }
    $transition: ($from <- &$state_whttree_canonicalizing, $to <- &$state_whttree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_whttree_phf_building; }
    $transition: ($from <- &$state_whttree_phf_building,   $to <- &$state_whttree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_whttree_frozen_ready; }
    $transition: ($from <- &$state_whttree_empty,          $to <- &$state_whttree_mmap_readonly,  $guard <- (vwht_opened == true))            { $current_state <- &$state_whttree_mmap_readonly; }
    $transition: ($from <- &$state_whttree_mmap_readonly,  $to <- &$state_whttree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_whttree_corrupted; }
}
$struct: WhtRuleNotFound        { u32 code <- 16261u; str error_id <- "E16261"; str head; str message; }
$struct: WhtOutsideValidity     { u32 code <- 16262u; str error_id <- "E16262"; u32 leaf; str validity_note; str message; }
$struct: WhtCatalogCorruptError { u32 code <- 16268u; str error_id <- "E16268"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { WhtLeafHot, WhtBranchRecord, WhtLeafCold,
               $state_whttree_empty, $state_whttree_ingesting, $state_whttree_canonicalizing, $state_whttree_phf_building, $state_whttree_frozen_ready, $state_whttree_mmap_readonly, $state_whttree_corrupted,
               WhtRuleNotFound, WhtOutsideValidity, WhtCatalogCorruptError },
    $stmac:  { wht_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`walsh-hadamard-transforms.md`](./walsh-hadamard-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **PART 1 HADAMARD MATRICES: DEFINITIONS, CONSTRUCTIONS, ORDERS AND COUNTS** | 0 | 113 | 113 |
| P01.C01 | Definition and Basic Properties | 0 | 17 | 17 |
| P01.C02 | Sylvester Construction and Kronecker Products | 17 | 27 | 10 |
| P01.C03 | Paley Constructions | 27 | 45 | 18 |
| P01.C04 | Orders Reachable by Sylvester, Paley and Kronecker Products | 45 | 63 | 18 |
| P01.C05 | Williamson, Goethals-Seidel and Turyn-Type Constructions | 63 | 83 | 20 |
| P01.C06 | Special Classes and Generalisations | 83 | 99 | 16 |
| P01.C07 | Equivalence Classes of Hadamard Matrices | 99 | 106 | 7 |
| P01.C08 | Maximal Determinant Problem | 106 | 113 | 7 |
| **P02** | **PART 2 RADEMACHER AND WALSH FUNCTIONS, ORDERINGS AND GRAY-CODE PERMUTATIONS** | 113 | 214 | 101 |
| P02.C01 | Rademacher Functions | 113 | 122 | 9 |
| P02.C02 | Walsh Functions on [0,1) | 122 | 135 | 13 |
| P02.C03 | Discrete Walsh and Hadamard Matrices | 135 | 152 | 17 |
| P02.C04 | Gray Code and Bit Reversal | 152 | 160 | 8 |
| P02.C05 | Other Walsh Numerations and Related Systems | 160 | 166 | 6 |
| P02.C06 | Walsh Matrices of Order 8 in the Three Orderings | 166 | 190 | 24 |
| P02.C07 | Index Permutations for N = 16 | 190 | 206 | 16 |
| P02.C08 | Cycle Structure of the Sequency-to-Natural Permutation | 206 | 214 | 8 |
| **P03** | **PART 3 THE WALSH-HADAMARD TRANSFORM, ITS INVERSE AND THE FAST ALGORITHM** | 214 | 308 | 94 |
| P03.C01 | Definition and Inverse | 214 | 238 | 24 |
| P03.C02 | Fast Algorithm and Operation Counts | 238 | 260 | 22 |
| P03.C03 | Pruned and Structured-Input Variants | 260 | 265 | 5 |
| P03.C04 | Numerical Behaviour | 265 | 271 | 6 |
| P03.C05 | Properties (Dyadic Group Structure) | 271 | 294 | 23 |
| P03.C06 | Walsh and DFT Relations | 294 | 296 | 2 |
| P03.C07 | Operation Count Table | 296 | 308 | 12 |
| **P04** | **PART 4 DYADIC ANALYSIS: DYADIC AND GIBBS DERIVATIVES, DYADIC GROUP, SOBOLEV SPACES** | 308 | 337 | 29 |
| P04.C01 | Dyadic Group and Dyadic Addition | 308 | 314 | 6 |
| P04.C02 | Dyadic (Gibbs) Derivative | 314 | 337 | 23 |
| **P05** | **PART 5 HAAR, SLANT, HYBRID AND SHIFT-INVARIANT TRANSFORMS, VILENKIN-CHRESTENSON CHARACTERS** | 337 | 407 | 70 |
| P05.C01 | Haar Functions and the Haar System | 337 | 350 | 13 |
| P05.C02 | Haar Matrix and Fast Haar Transform | 350 | 363 | 13 |
| P05.C03 | Haar Wavelet Packets and Walsh | 363 | 371 | 8 |
| P05.C04 | Shift-Invariant Variants | 371 | 374 | 3 |
| P05.C05 | Slant Transform | 374 | 384 | 10 |
| P05.C06 | Vilenkin-Chrestenson and Generalised Walsh Characters | 384 | 394 | 10 |
| P05.C07 | Haar Matrix of Order 8 (Unnormalised Rows) | 394 | 402 | 8 |
| P05.C08 | Slant Transform Recursion Constants | 402 | 407 | 5 |
| **P06** | **PART 6 CODES AND SEQUENCES: REED-MULLER, HADAMARD AND WALSH CODES, GOLAY AND BARKER SEQUENCES, CDMA** | 407 | 494 | 87 |
| P06.C01 | Reed-Muller Codes | 407 | 424 | 17 |
| P06.C02 | Reed-Muller Parameter Table | 424 | 431 | 7 |
| P06.C03 | Minimum-Weight Codeword Counts of Reed-Muller Codes | 431 | 441 | 10 |
| P06.C04 | Weight Enumerators Verified by Enumeration | 441 | 455 | 14 |
| P06.C05 | WHT Decoding of the First-Order Code | 455 | 465 | 10 |
| P06.C06 | Hadamard Code and Walsh Code | 465 | 474 | 9 |
| P06.C07 | Golay Complementary Pairs | 474 | 484 | 10 |
| P06.C08 | Barker Sequences | 484 | 489 | 5 |
| P06.C09 | Walsh Codes in CDMA | 489 | 494 | 5 |
| **P07** | **PART 7 BOOLEAN FUNCTION SPECTRA: WALSH SPECTRUM, NONLINEARITY, BENT, PLATEAUED AND RESILIENT FUNCTIONS** | 494 | 621 | 127 |
| P07.C01 | Walsh Spectrum and Parseval | 494 | 513 | 19 |
| P07.C02 | Nonlinearity distribution table (exhaustive over all functions) | 513 | 519 | 6 |
| P07.C03 | Distinct spectrum types and degrees | 519 | 530 | 11 |
| P07.C04 | Nonlinearity | 530 | 538 | 8 |
| P07.C05 | Bent Functions | 538 | 568 | 30 |
| P07.C06 | Plateaued Functions | 568 | 575 | 7 |
| P07.C07 | Correlation Immunity and Resilience | 575 | 583 | 8 |
| P07.C08 | Algebraic Normal Form and the Moebius Transform | 583 | 593 | 10 |
| P07.C09 | Autocorrelation and Wiener-Khinchin | 593 | 602 | 9 |
| P07.C10 | Symmetries and Invariances of the Walsh Spectrum | 602 | 611 | 9 |
| P07.C11 | Vectorial Functions and S-boxes | 611 | 621 | 10 |
| **P08** | **PART 8 FOURIER ANALYSIS ON THE BOOLEAN CUBE: INFLUENCES, NOISE, HYPERCONTRACTIVITY, JUNTAS** | 621 | 676 | 55 |
| P08.C01 | Fourier-Walsh Expansion on {-1,1}**n | 621 | 633 | 12 |
| P08.C02 | Influence and Sensitivity | 633 | 645 | 12 |
| P08.C03 | Noise Stability and Noise Operator | 645 | 654 | 9 |
| P08.C04 | Hypercontractivity and Consequences | 654 | 660 | 6 |
| P08.C05 | Kahn-Kalai-Linial, Junta and FKN Theorems | 660 | 670 | 10 |
| P08.C06 | Learning and Testing with the Spectrum | 670 | 676 | 6 |
| **P09** | **PART 9 APPLICATIONS: SPECTROSCOPY, EXPERIMENTAL DESIGN, COMPRESSED SENSING, SRHT AND QUANTUM ALGORITHMS** | 676 | 724 | 48 |
| P09.C01 | Hadamard Spectroscopy and Multiplexing | 676 | 684 | 8 |
| P09.C02 | Experimental Design | 684 | 693 | 9 |
| P09.C03 | Compressed Sensing and Subsampled Hadamard Matrices | 693 | 697 | 4 |
| P09.C04 | Subsampled Randomized Hadamard Transform | 697 | 711 | 14 |
| P09.C05 | Quantum Hadamard Gate and Algorithms | 711 | 722 | 11 |
| P09.C06 | Image and Video Coding | 722 | 724 | 2 |
| **P10** | **PART 10 COMPUTATIONAL FACTS: BIT TRICKS, SIMD, WORD-PARALLEL AND MEMORY BEHAVIOUR** | 724 | 747 | 23 |
| P10.C01 | Bit-Level Primitives | 724 | 734 | 10 |
| P10.C02 | Implementation Structure | 734 | 743 | 9 |
| P10.C03 | Matrix-Free versus Stored Matrices | 743 | 747 | 4 |
| **P11** | **FALLBACK AND APPROXIMATION METHODS: WALSH-HADAMARD FAMILY** | 747 | 835 | 88 |
| P11.C01 | Diagnosis: Choosing a Method When No Closed Form or Dense Transform Fits | 747 | 755 | 8 |
| P11.C02 | Sparse WHT by Hashing and Peeling | 755 | 768 | 13 |
| P11.C03 | Query-Model Learning of Heavy Coefficients | 768 | 775 | 7 |
| P11.C04 | Sampling-Based Spectral Approximation | 775 | 782 | 7 |
| P11.C05 | Non-Power-of-Two Sizes and Approximate Fast Transforms | 782 | 790 | 8 |
| P11.C06 | Searches for Hadamard Matrices of Unknown Order | 790 | 800 | 10 |
| P11.C07 | Heuristic Search over Boolean Functions Guided by the Spectrum | 800 | 807 | 7 |
| P11.C08 | Certification and Error Control | 807 | 818 | 11 |
| P11.C09 | Additional Advanced Fallback Techniques | 818 | 835 | 17 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `walsh-hadamard-transforms.md`, 1126 lines, SHA-256 `329976e31799a8af005e58a9f14e5d76af639384f7a66e817b5686a1f9eea705` |
| Table rows parsed | 121 |
| Rule lines parsed | 714 |
| **Leaves emitted below** | **835** |
| Source pipe-lines accounted for | 150 = 121 rows + 714 rule rows + 11 header rows + 11 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 835 of 835 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — PART 1 HADAMARD MATRICES: DEFINITIONS, CONSTRUCTIONS, ORDERS AND COUNTS  (leaves 0..112)


#### P01.C01 Definition and Basic Properties  (leaves 0..16, 17 leaves)

> Scope: Discrete Walsh-Hadamard family and its inverses: Hadamard matrices (Sylvester, Paley I and II with the Jacobsthal quadratic-character matrix, Williamson, Goethals-Seidel, Turyn-type and T-sequence constructions, Kronecker products, conference and weighing matrices, the Hadamard conjecture with the exact status of known and open orders, equivalence and counts of inequivalent matrices, maximal determinants); Rademacher and Walsh functions in natural (Hadamard), sequency (Walsh) and Paley (dyadic) orderings with the exact Gray-code and bit-reversal permutations; the WHT and its inverse, fast WHT (butterflies, in-place and split-rule variants, exact operation counts, pruned and structured-input variants, rounding and overflow), dyadic shift, convolution, correlation, Parseval, Poisson summation, Krawtchouk reduction, eigenstructure; dyadic (Gibbs) derivative; Haar functions and transform, Haar wavelet packets, integer Haar, Slant transform, hybrid and shift-invariant (Rapid) transforms, Vilenkin-Chrestenson characters on Z_p**n; Reed-Muller and Hadamard codes with WHT decoding and weight enumerators, Golay complementary and Barker sequences, Walsh/OVSF codes in CDMA; Boolean-function spectra (Walsh spectrum, Parseval, nonlinearity, bent, plateaued, correlation-immune and resilient functions, Moebius/ANF transform, autocorrelation and Wiener-Khinchin, counts verified by brute force, S-boxes); Fourier analysis on the Boolean cube (expansion, influences, noise stability, hypercontractivity, KKL, junta and FKN theorems, sensitivity theorem); applications (Hadamard spectroscopy and multiplexing, experimental design, compressed sensing and SRHT, quantum Hadamard gate and Deutsch-Jozsa, Bernstein-Vazirani, Simon, Grover); bit-level and SIMD computation; and a final part of advanced fallback methods (sparse WHT by hashing and peeling, Kushilevitz-Mansour and Goldreich-Levin, sampling-based sparse approximation, kernel-Kronecker transforms of non-power-of-two size, searches for Hadamard matrices of unknown order, spectrum-guided heuristic search, certification).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `cd97d078` | `Rule` | `Hadamard matrix` | `a square matrix H of order n with entries in {+1,-1} and H*H**T = n*I (rows mutually orthogonal over the reals)` |
| 1 | `3e928fb8` | `Rule` | `Column orthogonality` | `H*H**T = n*I implies H**T*H = n*I, so H**(-1) = H**T/n and H/sqrt(n) is an orthogonal matrix` |
| 2 | `34b183d9` | `Rule` | `Determinant of a Hadamard matrix` | `det(H) = +-n**(n/2) (every row has Euclidean norm sqrt(n))` |
| 3 | `956add74` | `Rule` | `Hadamard determinant bound` | `for a complex matrix M with all \|M_ij\| <= 1, \|det(M)\| <= n**(n/2); for real matrices with entries in [-1,1] equality holds iff M is a Hadamard matrix` |
| 4 | `ec554f5e` | `Rule` | `Hadamard's maximal determinant problem` | `among all n x n matrices with entries +-1 the maximum of \|det\| is n**(n/2) iff a Hadamard matrix of order n exists; otherwise the maximum is strictly smaller` |
| 5 | `8ff3da43` | `Rule` | `Possible orders` | `a Hadamard matrix of order n > 2 exists only if n is a multiple of 4; orders 1 and 2 are the only others` |
| 6 | `4031af74` | `Rule` | `Order parity proof` | `two rows of a Hadamard matrix of order n > 1 have inner product 0, a sum of n terms +-1, which is odd for odd n, so n is even` |
| 7 | `2f8ace2b` | `Rule` | `Order mod 4 proof` | `negate columns so row 0 is all ones; rows 1 and 2 are then balanced; counting the four sign patterns of the two rows gives alpha = beta and n/2 = alpha + beta, so n/2 is even when n >= 3` |
| 8 | `197d6d63` | `Rule` | `Three-row property` | `after normalising so that row 0 is all +1, any two further rows i, j >= 1 are both +1 in exactly n/4 columns (n >= 4)` |
| 9 | `57bbb56b` | `Rule` | `Normalised (dephased) Hadamard matrix` | `first row and first column all +1; every other row then has exactly n/2 entries +1 and n/2 entries -1` |
| 10 | `f452cc2b` | `Rule` | `Hadamard equivalence` | `H' ~ H if H' = P*H*Q with P, Q signed permutation matrices (permute and negate rows and columns); equivalence preserves the Hadamard property` |
| 11 | `02a48022` | `Rule` | `Equivalence with transposition: a coarser notion also allows H` | `H**T; it merges classes without splitting any` |
| 12 | `525036ce` | `Rule` | `Labelled counts` | `the total number of Hadamard matrices of order n equals 2**(2n-1) times the number of normalised ones (negate rows by the first column, then columns by the first row, and a global sign); verified by brute force for n = 2, 4, 8` |
| 13 | `cb9e94a0` | `Rule` | `Normalised matrix counts (brute force): order 2` | `1, order 4 -> 6, order 8 -> 151200` |
| 14 | `93fc97a1` | `Rule` | `Total labelled matrix counts: order 2` | `8, order 4 -> 768, order 8 -> 4954521600 (= 151200 * 2**15)` |
| 15 | `f1ac7907` | `Rule` | `Trace of H_2**m` | `the Sylvester matrix of order 2**m has trace 0 for m >= 1 and 1 for m = 0` |
| 16 | `4967d41d` | `Rule` | `Symmetric Sylvester matrices` | `H_(2**m) is symmetric, its first row and column are all +1 and every other row or column has equally many +1 and -1` |


#### P01.C02 Sylvester Construction and Kronecker Products  (leaves 17..26, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 17 | `08e98bec` | `Rule` | `Sylvester doubling` | `if H is Hadamard of order n then [[H, H], [H, -H]] = H_2 kron H is Hadamard of order 2n (Sylvester 1867)` |
| 18 | `9df87332` | `Rule` | `Sylvester family` | `H_1 = [1], H_(2**m) = H_2 kron H_(2**(m-1)) = H_2**(kron m), entry (i,j) = (-1)**popcount(i AND j)` |
| 19 | `8368a0a1` | `Rule` | `Sylvester H_4` | `rows (1,1,1,1), (1,-1,1,-1), (1,1,-1,-1), (1,-1,-1,1)` |
| 20 | `c84167bc` | `Rule` | `Kronecker product theorem` | `if H_n and H_m are Hadamard of orders n and m then H_n kron H_m is Hadamard of order n*m` |
| 21 | `41f7827b` | `Rule` | `Kronecker identity` | `(A kron B)(C kron D) = (A*C) kron (B*D), so (H_n kron H_m)(H_n kron H_m)**T = (n*I) kron (m*I) = n*m*I` |
| 22 | `2bd2daf1` | `Rule` | `Determinant of Sylvester matrices: det(H_2) = -2, and det(H_(2**m)) = +n**(n/2) = 2**(m*2**(m-1)) for m >= 2 (4` | `16, 8 -> 4096, 16 -> 2**32, 32 -> 2**80, all verified exactly)` |
| 23 | `ad5284ee` | `Rule` | `Sylvester over GF(2): the image of H_(2**m) under the homomorphism ({+1,-1},*)` | `(GF(2),+) is F_m**T * F_m with F_m the m x 2**m matrix whose columns are all m-bit numbers in counting order` |
| 24 | `18a8d26f` | `Rule` | `Sylvester rows as a code` | `the rows are the codewords of the linear Walsh code of length 2**m, rank m, minimum distance 2**(m-1), generator matrix F_m` |
| 25 | `47a3acb7` | `Rule` | `Sylvester orders` | `1, 2, 4, 8, 16, 32, 64, ... (powers of 2 only)` |
| 26 | `6d89edc5` | `Rule` | `Kronecker powers of a small kernel` | `H_12 kron H_(2**k) has order 12*2**k and gives Hadamard matrices at all orders 12*2**k, 20*2**k, 28*2**k, ... from any known base order` |


#### P01.C03 Paley Constructions  (leaves 27..44, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 27 | `07294ad4` | `Rule` | `Quadratic character` | `for odd prime power q and a in GF(q), chi(a) = 0 if a = 0, +1 if a is a nonzero square, -1 otherwise (the Legendre symbol when q is prime)` |
| 28 | `75c08adb` | `Rule` | `Quadratic residues in GF(7)` | `the nonzero squares are 1, 2, 4, so chi(0..6) = (0, 1, 1, -1, 1, -1, -1)` |
| 29 | `c4bf6ffd` | `Rule` | `Jacobsthal matrix` | `Q is the q x q matrix with rows and columns indexed by GF(q) and entry chi(a - b)` |
| 30 | `da97c03e` | `Rule` | `Jacobsthal character sum` | `sum_(z in GF(q)) chi(z - x)*chi(z - y) = q - 1 if x = y and -1 if x != y` |
| 31 | `353f8009` | `Rule` | `Jacobsthal relations` | `Q*Q**T = q*I - J and Q*J = J*Q = 0 (J the all-ones matrix); verified for q = 3, 7, 11, 19, 23, 31` |
| 32 | `8495b8de` | `Rule` | `Jacobsthal symmetry` | `Q**T = chi(-1)*Q = (-1)**((q-1)/2) * Q, so Q is symmetric for q = 1 (mod 4) and skew-symmetric for q = 3 (mod 4)` |
| 33 | `bf134eb2` | `Rule` | `Jacobsthal circulant property` | `when q is prime and rows and columns are indexed 0,1,2,... Q is a circulant matrix (each row is a cyclic shift of the one above)` |
| 34 | `18d3f326` | `Rule` | `Conference matrix` | `a matrix C of order n with zero diagonal, +-1 off the diagonal and C*C**T = (n-1)*I` |
| 35 | `9a2c40c2` | `Rule` | `Paley conference matrices` | `bordering Q gives C_- = [[0, j**T], [-j, Q]] (skew-symmetric, q = 3 mod 4) and C_+ = [[0, j**T], [j, Q]] (symmetric, q = 1 mod 4), both of order q+1 with C*C**T = q*I` |
| 36 | `43833954` | `Rule` | `Symmetric conference matrix square` | `for q = 1 (mod 4), C_+**2 = q*I` |
| 37 | `f3413960` | `Rule` | `Paley construction I` | `for q = 3 (mod 4) a prime power, H = I + C_- is a skew Hadamard matrix of order q+1 (H + H**T = 2I, H*H**T = (q+1)*I)` |
| 38 | `18acfb8b` | `Rule` | `Paley construction II` | `for q = 1 (mod 4) a prime power, replace each 0 of C_+ by [[1,-1],[-1,-1]] and each +-1 by +-[[1,1],[1,-1]]; the result is a symmetric Hadamard matrix of order 2(q+1)` |
| 39 | `6351ec5c` | `Rule` | `Paley I orders up to 100 (q + 1, q = 3 mod 4 prime power)` | `4, 8, 12, 20, 24, 28, 32, 44, 48, 60, 68, 72, 80, 84` |
| 40 | `61b7c7b6` | `Rule` | `Paley II orders up to 100 (2(q + 1), q = 1 mod 4 prime power)` | `12, 20, 28, 36, 52, 60, 76, 84, 100, 108, 124, 148, 164, 180, 196` |
| 41 | `01ec83af` | `Rule` | `Paley verification` | `Paley I for q = 3, 7, 11, 19, 23, 31 and Paley II for q = 5, 9, 13, 17, 25, 29 (GF(9) and GF(25) built as quadratic extensions) all give Hadamard matrices of orders 4, 8, 12, 20, 24, 32 and 12, 20, 28, 36, 52, 60 by exact multiplication` |
| 42 | `11e3c759` | `Rule` | `Paley I and the doubly regular tournament` | `the skew Hadamard matrix of order q+1 corresponds to the quadratic-residue tournament on GF(q); a doubly regular tournament of order n exists iff a skew Hadamard matrix of order n+1 exists (Reid and Brown 1972)` |
| 43 | `709a63c5` | `Rule` | `Paley difference set` | `for q = 3 (mod 4) the nonzero squares form a (q, (q-1)/2, (q-3)/4) difference set in GF(q)+; for q = 7 this is the Fano plane (7, 3, 1)` |
| 44 | `190a1763` | `Rule` | `Paley I GF(7) matrix` | `the order-8 matrix I + C_- built on GF(7) has first row all +1 and is skew (verified)` |


#### P01.C04 Orders Reachable by Sylvester, Paley and Kronecker Products  (leaves 45..62, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 45 | `5eca2b62` | `Rule` | `Closure of Sylvester, Paley and Kronecker` | `the set generated from {1, 2, q+1 (q = 3 mod 4), 2(q+1) (q = 1 mod 4)} by multiplication contains every multiple of 4 below 92` |
| 46 | `f63da9ab` | `Rule` | `First multiples of 4 not in that closure (computed)` | `92, 116, 156, 172, 184, 188, 232, 236, 260, 268, 292, 324, 356, 372, 376, 404, 412, 428, 436, 452, 472, 476, 508, 520, 532, 536, 584, 596, 604, 612, 652, 668` |
| 47 | `d10b4c28` | `Rule` | `Order 92` | `the smallest order not reachable by Sylvester, Paley and Kronecker products; found by computer by Baumert, Golomb and Hall in 1962` |
| 48 | `4cac8e5d` | `Rule` | `Order 116` | `constructed by Baumert in 1966` |
| 49 | `d6539d89` | `Rule` | `Order 268` | `the smallest open order in 1977; settled by Sawade in 1985, leaving 428 as the smallest unsettled order` |
| 50 | `f7fb56cb` | `Rule` | `Order 428` | `constructed by Kharaghani and Tayfeh-Rezaie in 2005 (J. Combin. Designs 13), the smallest unsettled order after Sawade's 268` |
| 51 | `303f3a02` | `Rule` | `Order 764` | `two Hadamard matrices of Goethals-Seidel type constructed by Djokovic in 2007 (arXiv math/0703312)` |
| 52 | `99679df1` | `Rule` | `Orders 1004 and 2524` | `Hadamard matrices of orders 4*251 and 4*631 constructed by Djokovic, Golubitsky and Kotsireas (2013) with Goethals-Seidel arrays, supplementary difference sets on cyclic groups and a hashing-based matching algorithm (arXiv 1301.3671)` |
| 53 | `2b104c54` | `Rule` | `Twelve multiples of 4 below 2000 with no known matrix as of 2014` | `668, 716, 892, 1132, 1244, 1388, 1436, 1676, 1772, 1916, 1948, 1964` |
| 54 | `2db34e1b` | `Rule` | `Order 668 and the eleven others` | `on 12 August 2026 Alpoge, Voinov and Reynolds-Haertle announced explicit Hadamard matrices at all twelve of those orders (stated in Wikipedia, OEIS A007299 and arXiv 2610.27175)` |
| 55 | `7a209f3c` | `Rule` | `Structure of the 2026 matrices` | `each of the twelve is a Goethals-Seidel array over an abelian group, nine over cyclic groups (four with a border of width 4) and three over non-cyclic groups (arXiv 2610.27175)` |
| 56 | `fab8aa8e` | `Rule` | `Status below 2000` | `a Hadamard matrix is known at every order below 2000 divisible by 4 (arXiv 2610.27175, verified there by exact computation of H*H**T)` |
| 57 | `58a79d33` | `Rule` | `Smallest open order after the 2026 results` | `2396 = 4*599 (arXiv 2610.27175)` |
| 58 | `75ceaa5f` | `Rule` | `Open orders up to 10000` | `the PDF of arXiv 2610.27175 lists 95 orders n <= 10000 with no known Hadamard matrix (the abstract page of version 2 states 85; the counts differ between versions)` |
| 59 | `30810a4c` | `Rule` | `Form of the open orders` | `of the 95 open orders 69 are 4p, 7 are 4*3p, 6 are 4*5p, 3 are 4*7p, 1 is 4*9p, 1 is 4*11p, 2 are 4*13p and 6 are 8p with p prime, p = 3 (mod 4) in every case (arXiv 2610.27175, Table 5)` |
| 60 | `f7a5f37e` | `Rule` | `First open orders of the form 4p` | `4*599, 4*643, 4*719, 4*739, 4*751, 4*839, 4*859, 4*863, 4*907, 4*947 (arXiv 2610.27175, Table 5)` |
| 61 | `26a38a75` | `Rule` | `Hadamard conjecture` | `a Hadamard matrix of order 4k exists for every positive integer k; OEIS A007299 credits Hadamard 1893, Wikipedia notes it has also been attributed to Paley; open in general` |
| 62 | `ecead218` | `Rule` | `Hadamard constructions by Hadamard` | `orders 12 and 20 were given by Hadamard in 1893` |


#### P01.C05 Williamson, Goethals-Seidel and Turyn-Type Constructions  (leaves 63..82, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 63 | `2f8a0eaa` | `Rule` | `Williamson matrices` | `four symmetric circulant n x n matrices A, B, C, D with entries +-1 and A**2 + B**2 + C**2 + D**2 = 4n*I` |
| 64 | `69c04cc3` | `Rule` | `Williamson array` | `[[A, B, C, D], [-B, A, -D, C], [-C, D, A, -B], [-D, -C, B, A]] built from Williamson matrices is a Hadamard matrix of order 4n` |
| 65 | `d53fd1e8` | `Rule` | `Williamson counts by brute force` | `the number of ordered Williamson quadruples is 16, 64, 192, 960, 2112 for n = 1, 3, 5, 7, 9 and every example gives H*H**T = 4n*I by exact multiplication` |
| 66 | `b3948b4f` | `Rule` | `Williamson PSD identity` | `for circulants the condition is equivalent to PSD_A(k) + PSD_B(k) + PSD_C(k) + PSD_D(k) = 4n for all k in Z_n, with PSD_A(k) = \|sum_j a_j*exp(2*pi*i*j*k/n)\|**2; verified for the n = 5 solution (all five sums equal 20)` |
| 67 | `f92f30f2` | `Rule` | `Williamson conjecture` | `Williamson matrices exist for every n; false: Djokovic showed in 1993 by exhaustive search that none exist for n = 35, and 47, 53, 59 were added in 2008` |
| 68 | `2d400dc1` | `Rule` | `Williamson-type matrices` | `dropping symmetry and circulance while keeping the Williamson array form (Williamson-type); a 2019 result gives such a block form of order 4*35 (Wikipedia, Kline)` |
| 69 | `4019f6e5` | `Rule` | `Williamson-type orders (arXiv 2610.27175 Table 3)` | `known for (q+1)/2 with q = 1 (mod 4) prime power, for every odd w <= 69 and for 73, 79, 91, 93, 95, 97, 103, 109, 127, 133, 181, 111; smallest open w = 71` |
| 70 | `7e6db2dd` | `Rule` | `Near-Williamson matrices` | `A circulant and B, C, D symmetric circulant with A*A**T + B*B**T + C*C**T + D*D**T = 4n*I; all inequivalent ones were enumerated for odd n <= 35 (arXiv 2605.08661, abstract)` |
| 71 | `d6b39f61` | `Rule` | `Propus construction` | `a variant of the Williamson array that produces symmetric Hadamard matrices (arXiv 1512.01732, abstract)` |
| 72 | `b409cc04` | `Rule` | `Goethals-Seidel array` | `for circulant A, B, C, D and the back-diagonal matrix R, the array [[A, B*R, C*R, D*R], [-B*R, A, D**T*R, -C**T*R], [-C*R, -D**T*R, A, B**T*R], [-D*R, C**T*R, -B**T*R, A]] is Hadamard iff A*A**T + B*B**T + C*C**T + D*D**T = 4n*I` |
| 73 | `cf0c963d` | `Rule` | `Goethals-Seidel counts by brute force` | `the numbers of ordered quadruples of +-1 circulant sequences with that property are 1728, 120000, 5378240 for n = 3, 5, 7 and the arrays are Hadamard of orders 12, 20, 28` |
| 74 | `1b507e13` | `Rule` | `Periodic autocorrelation formulation` | `the Goethals-Seidel condition is that the periodic autocorrelations of the four sequences sum to 0 at every nonzero shift (supplementary difference sets); search by matching the autocorrelation vectors of pairs (A,B) against the negatives of those of (C,D)` |
| 75 | `26496446` | `Rule` | `Turyn-type sequences TT(n) (arXiv 2610.27175 Table 3)` | `known for every even n <= 46; smallest open n = 48` |
| 76 | `ce1ed38d` | `Rule` | `Base sequences BS(n+1,n) (arXiv 2610.27175 Table 3)` | `known for n <= 43 and n = 2**a*10**b*26**c; smallest open n = 44` |
| 77 | `a4685a5d` | `Rule` | `T-sequences of length t (Cooper-Wallis input)` | `known for g, 2g+1 and g+g' with Golay lengths g, g', for 2n+1 from BS(n+1,n) and 3n-1 from TT(n); all t <= 100 except possibly t = 97 (arXiv 2610.27175)` |
| 78 | `bec594d4` | `Rule` | `T-matrices and Cooper-Wallis` | `T-matrices of order t combined with Williamson-type matrices give Hadamard matrices of order 4*t*w; examples of orders built this way include 5436, 6644, 7852 (t = 151) and 7172 (t = 163)` |
| 79 | `16db8bd6` | `Rule` | `Golay pair lengths in recursions` | `Golay pairs exist for lengths g = 2**a*10**b*26**c and for no other g <= 105; the smallest open g is 106 (arXiv 2610.27175)` |
| 80 | `5ed849fb` | `Rule` | `Symmetric conference matrices (arXiv 2610.27175 Table 3)` | `exist for q+1 with q = 1 (mod 4) prime power and for 66 and 86; smallest open order 118 (a matrix was communicated privately; the next open order is 146)` |
| 81 | `841517cc` | `Rule` | `Skew Hadamard matrices (arXiv 2610.27175 Table 3)` | `known for q+1 (q = 3 mod 4), by doubling, for 4n with odd n < 250, and for 276 and 292; smallest open order 356` |
| 82 | `25a6884c` | `Rule` | `Cocyclic Hadamard matrices` | `matrices H = (f(g,h))_(g,h in G) with a cocycle f; classified for order at most 36; classification of order 4p in arXiv 1904.11460 (abstract)` |


#### P01.C06 Special Classes and Generalisations  (leaves 83..98, 16 leaves)

*Source note*: Kronecker products of regular Hadamard matrices are regular, so orders 4**k are regular orders (4, 16, 64, ...)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 83 | `0bf9ceca` | `Rule` | `Regular Hadamard matrix` | `a Hadamard matrix with all row sums and column sums equal; a necessary condition is that the order is a perfect square, and then the common sum is +-sqrt(n)` |
| 84 | `65db58e7` | `Rule` | `Regular order 4` | `J - 2I (J all ones) is a regular Hadamard matrix of order 4 with every row sum 2, since (J-2I)**2 = 4*I` |
| 85 | `3de454f9` | `Rule` | `Circulant Hadamard matrix` | `a Hadamard matrix that is circulant; Ryser's conjecture says none exist beyond orders 1 and 4` |
| 86 | `42f65a8d` | `Rule` | `Circulant Hadamard necessary form` | `an n x n circulant Hadamard matrix with n > 1 has n = 4u**2 with u odd (Turyn 1965 and 1969)` |
| 87 | `a2c234fc` | `Rule` | `Circulant Hadamard search` | `no circulant Hadamard matrix of order 8, 12, 16 or 20 exists (exhaustive search over all 2**(n-1) normalised first rows); order 4 has exactly 4 normalised rows (verified); Schmidt 1999 verified u < 10000 except 26 values` |
| 88 | `272da705` | `Rule` | `Weighing matrix W(n,w)` | `a square matrix with entries 0, +-1 and W*W**T = w*I; W(n,n) is a Hadamard matrix` |
| 89 | `3aaab6aa` | `Rule` | `Complex Hadamard matrix` | `entries of unit modulus with H*H^* = n*I; the Fourier matrix F_n is one for every n` |
| 90 | `b862f9df` | `Rule` | `Butson-type BH(n,q)` | `complex Hadamard matrices whose entries are q-th roots of unity; F_n is BH(n,n); the character table of Z_4**m is BH(4**m, 4)` |
| 91 | `00b19c6e` | `Rule` | `Hadamard-type matrices over GF(p)` | `n x n matrices over GF(p) with H*H**T = n*I (mod p); for odd prime p they exist for every even n not divisible by p (Kodama and Kojima, Wikipedia)` |
| 92 | `edf7ed05` | `Rule` | `Hadamard recovery from deleted entries` | `if O(n**2/log n) entries of a Hadamard matrix of order n are deleted at random, the matrix can be recovered with overwhelming probability at the cost of a matrix inversion (Kline 2019)` |
| 93 | `d5493658` | `Rule` | `Hadamard designs` | `normalising and deleting the first row and column of a Hadamard matrix of order 4t and mapping -1 to 1 gives a symmetric 2-(4t-1, 2t, t) design; its complement is a 2-(4t-1, 2t-1, t-1) design` |
| 94 | `b69dcd3b` | `Rule` | `Hadamard 3-design` | `a Hadamard matrix of order 4t gives a 3-(4t, 2t, t-1) design from the rows and their complements` |
| 95 | `f802a0f9` | `Rule` | `Plotkin bound and Hadamard matrices` | `a Hadamard matrix of order 4t yields a binary code of 8t words of length 4t and minimum distance 2t (rows and complements); for H_12 this gives 24 words with distance 6 (verified)` |
| 96 | `433ef45b` | `Rule` | `Number of doubly regular tournaments (OEIS A001121 data)` | `1, 1, 2, 2, 37, 722 for orders 4n-1 in the listed range` |
| 97 | `05b5c69b` | `Rule` | `Conference matrix orders (OEIS A000952)` | `the orders k = 2 (mod 4) of known symmetric conference matrices are 2, 6, 10, 14, 18, 26, 30, 38, 42, 46, 50, 54, 62, 66, 74, 82 up to 82` |
| 98 | `15bc2e72` | `Rule` | `Belevitch condition` | `a symmetric conference matrix of order n = 2 (mod 4) requires n-1 to be a sum of two squares, which excludes 22, 34, 58, 70, 78` |


#### P01.C07 Equivalence Classes of Hadamard Matrices  (leaves 99..105, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 99 | `55f35cfb` | `Rule` | `Inequivalent Hadamard matrices by order (OEIS A007299, equivalence by row/column permutations and negations): orders 1, 2, 4, 8, 12` | `1; 16 -> 5; 20 -> 3; 24 -> 60; 28 -> 487; 32 -> 13710027` |
| 100 | `680509ef` | `Rule` | `OEIS A007299 data` | `1, 1, 1, 1, 5, 3, 60, 487, 13710027 for orders 0, 4, 8, 12, 16, 20, 24, 28, 32` |
| 101 | `0c17895d` | `Rule` | `Uniqueness` | `the Hadamard matrix is unique up to equivalence at orders 1, 2, 4, 8 and 12` |
| 102 | `cf872124` | `Rule` | `Equivalence classes with transposition allowed (Wikipedia)` | `4 classes at order 16, 3 at order 20, 36 at order 24 and 294 at order 28` |
| 103 | `0e554dcf` | `Rule` | `Millions of classes` | `for orders 32, 36 and 40 millions of inequivalent matrices are known (Wikipedia)` |
| 104 | `30df5321` | `Rule` | `Class at order 12` | `Paley I (q = 11) and Paley II (q = 5) both give Hadamard matrices of order 12 and these are equivalent, since the class is unique` |
| 105 | `285c353e` | `Rule` | `Skew-equivalence` | `for skew Hadamard matrices equivalence is restricted to simultaneous row and column negation and a common permutation, so skew counts differ from ordinary equivalence counts` |


#### P01.C08 Maximal Determinant Problem  (leaves 106..112, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 106 | `5b5258e4` | `Rule` | `Maximal determinant of +-1 matrices (OEIS A003433)` | `1, 2, 4, 16, 48, 160, 576, 4096, 14336, 73728, 327680, 2985984, 14929920 for n = 1, ..., 13` |
| 107 | `db88d50f` | `Rule` | `Maximal determinant by brute force` | `exhaustive search over all +-1 matrices gives 1, 2, 4, 16 for n = 1, 2, 3, 4` |
| 108 | `2c2db742` | `Rule` | `Maximal determinant relation to (0,1) matrices` | `the maximal +-1 determinant of order n equals 2**(n-1) times the maximal (0,1) determinant of order n-1` |
| 109 | `716343f4` | `Rule` | `Hadamard orders attain n**(n/2): n = 4` | `16, n = 8 -> 4096, n = 12 -> 2985984 = 12**6` |
| 110 | `76e44144` | `Rule` | `Barba bound: for n = 1 (mod 4) the maximal determinant is at most sqrt(2n-1)*(n-1)**((n-1)/2); equality needs 2n-1 to be a perfect square and holds for n = 5` | `48 and n = 13 -> 14929920 (checked against A003433)` |
| 111 | `e63ed3b8` | `Rule` | `Ehlich-Wojtas bound: for n = 2 (mod 4) the maximal determinant is at most (2n-2)*(n-2)**((n-2)/2); equality needs 2n-2 to be a sum of two squares and holds for n = 6` | `160 and n = 10 -> 73728 (checked against A003433)` |
| 112 | `43bacfad` | `Rule` | `Maximal determinant at orders 3 (mod 4)` | `the OEIS A003433 values are 576 at n = 7 and 327680 at n = 11` |


### Part P02 — PART 2 RADEMACHER AND WALSH FUNCTIONS, ORDERINGS AND GRAY-CODE PERMUTATIONS  (leaves 113..213)


#### P02.C01 Rademacher Functions  (leaves 113..121, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 113 | `c33279e2` | `Rule` | `Rademacher functions` | `r_j(x) = (-1)**(x_(j+1)) = sign(sin(2**(j+1)*pi*x)) for x in [0,1) with binary digits x = sum_(j>=0) x_(j+1)*2**(-(j+1)); r_j has 2**j sign changes` |
| 114 | `a04e4536` | `Rule` | `Rademacher r_0` | `+1 on [0, 1/2) and -1 on [1/2, 1); r_1 is +1, -1, +1, -1 on the four quarters` |
| 115 | `16fb5603` | `Rule` | `Rademacher independence` | `under Lebesgue measure on [0,1) the r_j are independent symmetric +-1 random variables, E[r_j] = 0, E[r_i*r_j] = delta_ij` |
| 116 | `f380b46e` | `Rule` | `Rademacher incompleteness` | `the Rademacher system is orthonormal in L2[0,1) but not complete (r_0*r_1 is orthogonal to every r_j and to the constants)` |
| 117 | `d510b3af` | `Rule` | `Rademacher system inside Walsh` | `the Rademacher functions are the Walsh functions of Paley index 2**j (W_(2**j) = r_j)` |
| 118 | `457c01ea` | `Rule` | `Khinchin inequality` | `for 0 < p < inf there are constants A_p, B_p with A_p*(sum a_j**2)**(1/2) <= \|sum a_j r_j\|_p <= B_p*(sum a_j**2)**(1/2); for p = 1 the best A_1 is 1/sqrt(2) (Szarek)` |
| 119 | `b6fa60a5` | `Rule` | `Rademacher fourth moment` | `E[(sum_j a_j r_j)**4] = 3*(sum a_j**2)**2 - 2*sum a_j**4 <= 3*(sum a_j**2)**2, the degree-1 case of Bonami hypercontractivity` |
| 120 | `0f43aefd` | `Rule` | `Rademacher central limit` | `sum_(j<n) r_j/sqrt(n) converges in distribution to N(0,1) (de Moivre-Laplace)` |
| 121 | `5923fe37` | `Rule` | `Discrete Rademacher rows` | `on N = 2**m grid points t = 0..N-1 the function r_j is the sign (-1)**((t >> (m-1-j)) AND 1) (most significant bit gives r_0)` |


#### P02.C02 Walsh Functions on [0,1)  (leaves 122..134, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 122 | `fa796e3c` | `Rule` | `Walsh functions (Paley numbering)` | `W_k(x) = (-1)**(sum_(j>=0) k_j*x_(j+1)) = prod_(j>=0) r_j(x)**(k_j), k = sum k_j*2**j, k_0 least significant` |
| 123 | `9f3e04e2` | `Rule` | `Walsh function W_0` | `equals 1 everywhere; W_1 = r_0 has one sign change` |
| 124 | `c8e53049` | `Rule` | `Walsh group law` | `W_j(x)*W_k(x) = W_(j XOR k)(x) (bitwise exclusive or of indices); the Walsh system is a multiplicative group isomorphic to the direct sum of countably many copies of Z/2` |
| 125 | `ccc581c9` | `Rule` | `Walsh dual group` | `the Walsh functions are exactly the characters of the Cantor dyadic group (Z/2Z)**N, the Pontryagin dual of the discrete group of finite binary strings` |
| 126 | `053dd087` | `Rule` | `Walsh orthonormality` | `the integral over [0,1) of W_k(x)*W_l(x) dx equals delta_kl` |
| 127 | `d0393b98` | `Rule` | `Walsh completeness` | `the Walsh system is an orthonormal basis of L2[0,1); the partial sums of the Walsh series of f in L2 converge to f in L2 and almost everywhere` |
| 128 | `d458768f` | `Rule` | `Walsh as Schauder basis` | `the Walsh-Paley system is a Schauder basis of L**p[0,1) for 1 < p < inf, but not unconditional and not a basis in L1 (unlike the Haar system)` |
| 129 | `1c12dc63` | `Rule` | `Walsh-Ferleger systems` | `for a strongly continuous bounded action R_t of the Cantor group on a Banach space X, the spectral subspaces generalise the Walsh system; Ferleger and Sukochev proved basis properties for UMD spaces` |
| 130 | `ea954e41` | `Rule` | `Fermion Walsh system` | `the non-commutative analogue consisting of operators on the hyperfinite type II factor, an orthonormal basis of the corresponding Hilbert space` |
| 131 | `f0c81d0e` | `Rule` | `Walsh function sign changes` | `W_k (Paley index k) has exactly igray(k) = k XOR (k >> 1) XOR (k >> 2) XOR ... sign changes on [0,1); this is the sequency of W_k` |
| 132 | `50cea20c` | `Rule` | `Sequency` | `the number of sign changes of a Walsh function per unit interval, the analogue of frequency; sequency/2 plays the role of zero crossings per cycle` |
| 133 | `c20e2241` | `Rule` | `Walsh functions as products` | `W_k = prod_j r_j**(k_j) so the Paley index k is the binary mask of the Rademacher functions multiplied together (verified for N = 16)` |
| 134 | `0e5d94af` | `Rule` | `Walsh functions and the piecewise-constant approximation` | `the first 2**m Walsh functions span exactly the step functions constant on the dyadic intervals [t/2**m, (t+1)/2**m)` |


#### P02.C03 Discrete Walsh and Hadamard Matrices  (leaves 135..151, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 135 | `fe86ac8f` | `Rule` | `Natural (Hadamard) order` | `H_N[i][j] = (-1)**popcount(i AND j) for N = 2**m, equal to the m-fold Kronecker power of H_2 (verified m <= 8)` |
| 136 | `1c5b5642` | `Rule` | `Sequency (Walsh) order` | `W_N[s][j] = H_N[brev_m(gray(s))][j]; row s has exactly s sign changes` |
| 137 | `42d4c043` | `Rule` | `Paley (dyadic) order` | `P_N[k][j] = H_N[brev_m(k)][j] = (-1)**popcount(brev_m(k) AND j), the sampled Walsh-Paley functions` |
| 138 | `ee1d8726` | `Rule` | `Relation of the three orderings` | `sequency row s equals Paley row gray(s), and Paley row k equals natural row brev(k); verified for m = 1..8` |
| 139 | `ecbf8171` | `Rule` | `Sequency of natural row i` | `sc(i) = igray(brev_m(i)); for N = 16 the sequence is 0, 15, 7, 8, 3, 12, 4, 11, 1, 14, 6, 9, 2, 13, 5, 10 (OEIS A240909)` |
| 140 | `1803e430` | `Rule` | `Natural-row sequency for N = 8` | `0, 7, 3, 4, 1, 6, 2, 5 (OEIS A240908); for N = 32 the sequence begins 0, 31, 15, 16, 7, 24, 8, 23, 3, 28, 12, 19 (OEIS A240910)` |
| 141 | `b3e645bf` | `Rule` | `Natural index of sequency s` | `nat(s) = brev_m(gray(s)); inverse map sc(i) = igray(brev_m(i)), verified to be mutually inverse for m = 5` |
| 142 | `f64b4389` | `Rule` | `Sequency of Paley row k` | `igray(k); Paley index of sequency s: gray(s)` |
| 143 | `769138eb` | `Rule` | `Paley matrix symmetry` | `P_N is symmetric, because H_N[brev(i)][j] = H_N[i][brev(j)]; verified m <= 8` |
| 144 | `cc0319a3` | `Rule` | `Sequency matrix symmetry` | `the sequency-ordered matrix W_N is also symmetric for m <= 8 (checked directly)` |
| 145 | `ab45b5fc` | `Rule` | `Paley matrix involution` | `P_N*P_N = N*I, since P_N = B*H_N with B the bit-reversal permutation and B*H_N = H_N*B` |
| 146 | `1b259068` | `Rule` | `Trace of the Paley matrix` | `tr(P_N) = N for m even and 0 for m odd, since P_N[i][i] = (-1)**(popcount(brev(i) AND i)) equals +1 for all i when m is even and (-1)**(middle bit of i) when m is odd` |
| 147 | `e9b3ecf9` | `Rule` | `Eigenvalues of P_N/sqrt(N)` | `+1 and -1 only; multiplicity of +1 is (N + 2**(m/2))/2 for m even and N/2 for m odd (from the trace)` |
| 148 | `e973e9ce` | `Rule` | `Eigenvalues of the natural matrix H_N/sqrt(N)` | `+1 and -1, each with multiplicity N/2 for m >= 1 (trace 0)` |
| 149 | `7770c76a` | `Rule` | `Trace of the sequency matrix` | `tr(W_N) = 0 for m <= 8 (checked)` |
| 150 | `58cb6b72` | `Rule` | `Walsh matrix named after Walsh 1923` | `sources use the names Walsh matrix and Hadamard matrix for either ordering; rows are the Walsh functions evaluated at the N midpoints` |
| 151 | `fbd129b1` | `Rule` | `LDU of the Hadamard matrix` | `its triangular factors carry Sierpinski triangles and the diagonal holds Gould-sequence values with Thue-Morse signs (Wikipedia, Walsh matrix)` |


#### P02.C04 Gray Code and Bit Reversal  (leaves 152..159, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 152 | `8af7d646` | `Rule` | `Binary reflected Gray code` | `gray(i) = i XOR (i >> 1); consecutive codes differ in exactly one bit (verified for i < 4096)` |
| 153 | `e7a4b06d` | `Rule` | `Inverse Gray code` | `igray(g) = g XOR (g >> 1) XOR (g >> 2) XOR ...; computed in log2(w) steps of g ^= g >> 2**s for a w-bit word (verified for 14 bits)` |
| 154 | `4c9d0b35` | `Rule` | `Bit reversal brev_m(i)` | `reverses the m-bit binary representation of i; an involution` |
| 155 | `ffb951d4` | `Rule` | `Gray code bit formula` | `bit j of gray(i) equals i_j XOR i_(j+1)` |
| 156 | `616e924d` | `Rule` | `Gray code of powers of two` | `gray(2**j) = 2**j + 2**(j-1) for j >= 1 and gray(1) = 1` |
| 157 | `1f5c44d7` | `Rule` | `Sequency to Paley index examples` | `sequency 1, 2, 3, 4 have Paley index 1, 3, 2, 6 (gray(1..4))` |
| 158 | `f09a78fc` | `Rule` | `Fixed points and cycles of the sequency-natural permutation s -> brev(gray(s))` | `2 fixed points and 2 cycles at m = 1, 1 and 2 at m = 2, 1 and 2 at m = 3, 2 and 4 at m = 4, 1 and 2 at m = 5, 1 and 2 at m = 6, 2 and 12 at m = 7, 1 and 20 at m = 8 (verified)` |
| 159 | `eef7fdfd` | `Rule` | `OEIS A239303 and A239304` | `tabulate compressed square roots of the permutation Gray code times bit reversal, the same composite permutation as the sequency-natural map above` |


#### P02.C05 Other Walsh Numerations and Related Systems  (leaves 160..165, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 160 | `04516ed2` | `Rule` | `Kaczmarz order` | `the Walsh-Kaczmarz system indexes the Walsh functions so that the n-th function has n sign changes (the sequency order above, with the Paley index obtained by the Gray code, verified on sampled matrices); the Kaczmarz system proper also reads the argument bits in a rearranged order (from memory of Schipp, Wade and Simon, not machine-checked)` |
| 161 | `66fee871` | `Rule` | `Dyadic order` | `the Paley numbering is also called dyadic or Paley order; Walsh-Paley functions satisfy the product rule W_(2**j + k) = r_j*W_k for 0 <= k < 2**j` |
| 162 | `6af771f6` | `Rule` | `Walsh-Paley recursion` | `P_(2N)[2k][t] = P_N[k][t mod N], P_(2N)[2k+1][t] = (-1)**(t >= N)*P_N[k][t mod N] (rows interleaved), the OVSF tree recursion` |
| 163 | `bf6a36b4` | `Rule` | `OVSF code tree` | `the orthogonal variable spreading factor tree with c_(2N,2k) = (c_(N,k), c_(N,k)) and c_(2N,2k+1) = (c_(N,k), -c_(N,k)) has its depth-m leaves equal to the Paley-ordered Walsh matrix (built and compared for m <= 5)` |
| 164 | `9fc1d75c` | `Rule` | `Sequency and zero crossings` | `a sampled sine of k half-periods has about k sign changes; sequency-ordered Walsh analysis mimics a spectrogram with frequency ~ sequency/2` |
| 165 | `5e4854dd` | `Rule` | `Generalised Walsh functions of Vilenkin` | `for a radix sequence alpha_k >= 2 the Vilenkin system is the dual group of prod Z/alpha_k with generalised Rademacher functions rho_k(x) = exp(2*pi*i*x_k/alpha_k); alpha_k = 2 gives the real Walsh-Paley system` |


#### P02.C06 Walsh Matrices of Order 8 in the Three Orderings  (leaves 166..189, 24 leaves)

| ord | key | kind | expression | signs of the row (+ = +1, - = -1) |
|---:|:---|:---|:---|:---|
| | | | **Natural (Hadamard) order H_8** | |
| 166 | `f701f9bc` | `Row` | `natural row 0 (sequency 0)` | `+ + + + + + + +` |
| 167 | `f1edb1ae` | `Row` | `natural row 1 (sequency 7)` | `+ - + - + - + -` |
| 168 | `2abc7b65` | `Row` | `natural row 2 (sequency 3)` | `+ + - - + + - -` |
| 169 | `b8c6fc5f` | `Row` | `natural row 3 (sequency 4)` | `+ - - + + - - +` |
| 170 | `6b27d3ed` | `Row` | `natural row 4 (sequency 1)` | `+ + + + - - - -` |
| 171 | `20b0c237` | `Row` | `natural row 5 (sequency 6)` | `+ - + - - + - +` |
| 172 | `0bcb9a9c` | `Row` | `natural row 6 (sequency 2)` | `+ + - - - - + +` |
| 173 | `618dc55e` | `Row` | `natural row 7 (sequency 5)` | `+ - - + - + + -` |
| | | | **Sequency (Walsh) order: row s = natural row brev(gray(s))** | |
| 174 | `b5bcc090` | `Row` | `sequency row 0 = natural row 0` | `+ + + + + + + +` |
| 175 | `9b883713` | `Row` | `sequency row 1 = natural row 4` | `+ + + + - - - -` |
| 176 | `fb351678` | `Row` | `sequency row 2 = natural row 6` | `+ + - - - - + +` |
| 177 | `8bc4d79b` | `Row` | `sequency row 3 = natural row 2` | `+ + - - + + - -` |
| 178 | `d280db3d` | `Row` | `sequency row 4 = natural row 3` | `+ - - + + - - +` |
| 179 | `a4d65432` | `Row` | `sequency row 5 = natural row 7` | `+ - - + - + + -` |
| 180 | `ef527fad` | `Row` | `sequency row 6 = natural row 5` | `+ - + - - + - +` |
| 181 | `4acf2bb2` | `Row` | `sequency row 7 = natural row 1` | `+ - + - + - + -` |
| | | | **Paley (dyadic) order: row k = natural row brev(k)** | |
| 182 | `b42db8e6` | `Row` | `Paley row 0 = natural row 0 (sequency 0)` | `+ + + + + + + +` |
| 183 | `1695a2ce` | `Row` | `Paley row 1 = natural row 4 (sequency 1)` | `+ + + + - - - -` |
| 184 | `0bc3df81` | `Row` | `Paley row 2 = natural row 2 (sequency 3)` | `+ + - - + + - -` |
| 185 | `2c971cc9` | `Row` | `Paley row 3 = natural row 6 (sequency 2)` | `+ + - - - - + +` |
| 186 | `283bdf68` | `Row` | `Paley row 4 = natural row 1 (sequency 7)` | `+ - + - + - + -` |
| 187 | `8ee9d368` | `Row` | `Paley row 5 = natural row 5 (sequency 6)` | `+ - + - - + - +` |
| 188 | `621645f7` | `Row` | `Paley row 6 = natural row 3 (sequency 4)` | `+ - - + + - - +` |
| 189 | `897ea087` | `Row` | `Paley row 7 = natural row 7 (sequency 5)` | `+ - - + - + + -` |


#### P02.C07 Index Permutations for N = 16  (leaves 190..205, 16 leaves)

| ord | key | kind | expression | gray(i), inverse Gray, bit-reversal and sequency maps |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 190 | `73b4e67d` | `Row` | `i = 0 (binary 0000)` | `gray(i) = 0, igray(i) = 0, brev(i) = 0, sequency of natural row i = 0, natural row of sequency i = 0, Paley index of sequency i = 0` |
| 191 | `38c9273b` | `Row` | `i = 1 (binary 0001)` | `gray(i) = 1, igray(i) = 1, brev(i) = 8, sequency of natural row i = 15, natural row of sequency i = 8, Paley index of sequency i = 1` |
| 192 | `a60aae38` | `Row` | `i = 2 (binary 0010)` | `gray(i) = 3, igray(i) = 3, brev(i) = 4, sequency of natural row i = 7, natural row of sequency i = 12, Paley index of sequency i = 3` |
| 193 | `3e5bad52` | `Row` | `i = 3 (binary 0011)` | `gray(i) = 2, igray(i) = 2, brev(i) = 12, sequency of natural row i = 8, natural row of sequency i = 4, Paley index of sequency i = 2` |
| 194 | `a511daac` | `Row` | `i = 4 (binary 0100)` | `gray(i) = 6, igray(i) = 7, brev(i) = 2, sequency of natural row i = 3, natural row of sequency i = 6, Paley index of sequency i = 6` |
| 195 | `a60bdf3a` | `Row` | `i = 5 (binary 0101)` | `gray(i) = 7, igray(i) = 6, brev(i) = 10, sequency of natural row i = 12, natural row of sequency i = 14, Paley index of sequency i = 7` |
| 196 | `02de9bad` | `Row` | `i = 6 (binary 0110)` | `gray(i) = 5, igray(i) = 4, brev(i) = 6, sequency of natural row i = 4, natural row of sequency i = 10, Paley index of sequency i = 5` |
| 197 | `76f546df` | `Row` | `i = 7 (binary 0111)` | `gray(i) = 4, igray(i) = 5, brev(i) = 14, sequency of natural row i = 11, natural row of sequency i = 2, Paley index of sequency i = 4` |
| 198 | `479c7f72` | `Row` | `i = 8 (binary 1000)` | `gray(i) = 12, igray(i) = 15, brev(i) = 1, sequency of natural row i = 1, natural row of sequency i = 3, Paley index of sequency i = 12` |
| 199 | `f75cd9fc` | `Row` | `i = 9 (binary 1001)` | `gray(i) = 13, igray(i) = 14, brev(i) = 9, sequency of natural row i = 14, natural row of sequency i = 11, Paley index of sequency i = 13` |
| 200 | `16bbf8aa` | `Row` | `i = 10 (binary 1010)` | `gray(i) = 15, igray(i) = 12, brev(i) = 5, sequency of natural row i = 6, natural row of sequency i = 15, Paley index of sequency i = 15` |
| 201 | `043e829c` | `Row` | `i = 11 (binary 1011)` | `gray(i) = 14, igray(i) = 13, brev(i) = 13, sequency of natural row i = 9, natural row of sequency i = 7, Paley index of sequency i = 14` |
| 202 | `491f2336` | `Row` | `i = 12 (binary 1100)` | `gray(i) = 10, igray(i) = 8, brev(i) = 3, sequency of natural row i = 2, natural row of sequency i = 5, Paley index of sequency i = 10` |
| 203 | `b8aa57cc` | `Row` | `i = 13 (binary 1101)` | `gray(i) = 11, igray(i) = 9, brev(i) = 11, sequency of natural row i = 13, natural row of sequency i = 13, Paley index of sequency i = 11` |
| 204 | `d9ebb4a7` | `Row` | `i = 14 (binary 1110)` | `gray(i) = 9, igray(i) = 11, brev(i) = 7, sequency of natural row i = 5, natural row of sequency i = 9, Paley index of sequency i = 9` |
| 205 | `e282b771` | `Row` | `i = 15 (binary 1111)` | `gray(i) = 8, igray(i) = 10, brev(i) = 15, sequency of natural row i = 10, natural row of sequency i = 1, Paley index of sequency i = 8` |


#### P02.C08 Cycle Structure of the Sequency-to-Natural Permutation  (leaves 206..213, 8 leaves)

| ord | key | kind | expression | fixed points and cycle count of s -> brev(gray(s)) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 206 | `a23466da` | `Row` | `m = 1 (N = 2)` | `2 fixed points, 2 cycles` |
| 207 | `199cfb33` | `Row` | `m = 2 (N = 4)` | `1 fixed points, 2 cycles` |
| 208 | `b8bc558e` | `Row` | `m = 3 (N = 8)` | `1 fixed points, 2 cycles` |
| 209 | `389907a0` | `Row` | `m = 4 (N = 16)` | `2 fixed points, 4 cycles` |
| 210 | `81b4d835` | `Row` | `m = 5 (N = 32)` | `1 fixed points, 2 cycles` |
| 211 | `9a184d69` | `Row` | `m = 6 (N = 64)` | `1 fixed points, 2 cycles` |
| 212 | `39353a4d` | `Row` | `m = 7 (N = 128)` | `2 fixed points, 12 cycles` |
| 213 | `37e75f36` | `Row` | `m = 8 (N = 256)` | `1 fixed points, 20 cycles` |


### Part P03 — PART 3 THE WALSH-HADAMARD TRANSFORM, ITS INVERSE AND THE FAST ALGORITHM  (leaves 214..307)


#### P03.C01 Definition and Inverse  (leaves 214..237, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 214 | `31a58154` | `Rule` | `WHT (natural order)` | `for x in R**N, N = 2**m, X[k] = sum_(n=0..N-1) x[n]*(-1)**popcount(k AND n), i.e. X = H_N*x with the Sylvester matrix H_N` |
| 215 | `b23de8c4` | `Rule` | `Normalised WHT` | `X_o = H_N*x/sqrt(N), an orthogonal and symmetric involution (X_o)_o = x` |
| 216 | `3d209d38` | `Rule` | `Inverse WHT` | `x[n] = (1/N)*sum_k X[k]*(-1)**popcount(k AND n), i.e. H_N*H_N = N*I and H_N**(-1) = H_N/N (self-inverse up to the factor 1/N)` |
| 217 | `312dd149` | `Rule` | `Unitary form` | `with the 1/sqrt(N) factor the forward and inverse transforms are the same operator, a symmetric orthogonal involution with eigenvalues +-1` |
| 218 | `a6fa4ac4` | `Rule` | `WHT as a group Fourier transform` | `X[k] = sum_(n in Z_2**m) x[n]*chi_k(n) with characters chi_k(n) = (-1)**<k,n>, k and n read as m-bit vectors over GF(2)` |
| 219 | `7dc76e0b` | `Rule` | `WHT as a multidimensional DFT` | `the WHT is the m-dimensional DFT of size 2 x 2 x ... x 2 and the 2 x 2 DFT matrix is H_2` |
| 220 | `50d5b686` | `Rule` | `WHT as a Kronecker power` | `H_N = H_2 kron ... kron H_2 (m factors); equivalently H_N = prod_(i=0..m-1) (I_(2**(m-1-i)) kron H_2 kron I_(2**i)), a product of m commuting sparse factors` |
| 221 | `d8cb4984` | `Rule` | `WHT sign exponent` | `the exponent popcount(k AND n) mod 2 is the GF(2) inner product <k,n>, a bilinear form on Z_2**m` |
| 222 | `69c1eda3` | `Rule` | `Inner-product symmetry` | `<k,n> = <n,k>, so H_N is symmetric and X[k] counts x on the hyperplane parities of k` |
| 223 | `eec2cc68` | `Rule` | `WHT of a delta` | `x = delta_(n0) has X[k] = (-1)**<k,n0>, so the unit impulse at 0 transforms to the all-ones vector` |
| 224 | `f6fc1216` | `Rule` | `WHT of a constant` | `x = 1 has X = N*delta_0 (all energy at k = 0)` |
| 225 | `bd7a5479` | `Rule` | `WHT of a character` | `x[n] = (-1)**<k0,n> transforms to N*delta_(k,k0)` |
| 226 | `46827859` | `Rule` | `WHT of a coset indicator` | `for a subspace U the indicator 1_U transforms to \|U\|*1_(U-perp) (U-perp the annihilator)` |
| 227 | `12931341` | `Rule` | `Example` | `the input (1, 0, 1, 0, 0, 1, 1, 0) has natural-order WHT (4, 2, 0, -2, 0, 2, 0, 2) (Wikipedia example, verified)` |
| 228 | `6ceb6b96` | `Rule` | `Example N = 2` | `X[0] = x[0] + x[1], X[1] = x[0] - x[1], the 2-point DFT` |
| 229 | `6eeb6ebc` | `Rule` | `Example N = 4` | `X = (x0+x1+x2+x3, x0-x1+x2-x3, x0+x1-x2-x3, x0-x1-x2+x3)` |
| 230 | `661fdc0d` | `Rule` | `Sum and DC value` | `X[0] = sum_n x[n] and sum_k X[k] = N*x[0]` |
| 231 | `09748fc5` | `Rule` | `Integer data` | `every X[k] has the same parity as X[0] = sum x (X[k] = X[0] - 2*(sum over the odd set)); also all X[k] are integers` |
| 232 | `36852c0e` | `Rule` | `Real and complex data` | `a complex input is transformed as two real WHTs (real and imaginary parts), no complex arithmetic is needed` |
| 233 | `c35904e0` | `Rule` | `Dyadically symmetric input` | `if x[n] = x[n XOR a] for all n then X[k] = (-1)**<k,a>*X[k], so X is supported on {k : <k,a> = 0} (follows from the shift rule)` |
| 234 | `47da0fec` | `Rule` | `Walsh-Fourier series on [0,1)` | `f_hat(k) = integral of f(x)*W_k(x) dx and f = sum_k f_hat(k)*W_k; for the step function with value x[t] on [t/N, (t+1)/N) the Paley-ordered WHT of x equals N*f_hat(k), k = 0..N-1` |
| 235 | `1da8b180` | `Rule` | `Sequency-ordered WHT: Y = W_N*x with W_N = P_seq*H_N and P_seq the sequency permutation; equivalent to the natural WHT followed by the index map s` | `brev(gray(s))` |
| 236 | `345b4795` | `Rule` | `Paley-ordered WHT` | `Y = B*H_N*x with B the bit-reversal permutation applied to the outputs` |
| 237 | `ea943bb7` | `Rule` | `Walsh-Hadamard power spectrum` | `S[k] = X[k]**2; dyadic shifts of x leave S unchanged, ordinary cyclic shifts do not` |


#### P03.C02 Fast Algorithm and Operation Counts  (leaves 238..259, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 238 | `fa4a9563` | `Rule` | `Butterfly: the basic operation maps (a, b)` | `(a + b, a - b) using 2 additions and no multiplications` |
| 239 | `f2efc9d0` | `Rule` | `FWHT stage` | `stage b (b = 0..m-1) applies the butterfly to every index pair (i, i + 2**b) with bit b of i equal to 0; N/2 butterflies per stage` |
| 240 | `1b5f1c65` | `Rule` | `FWHT count` | `m stages of N/2 butterflies with 2 additions each give exactly N*log2(N) additions or subtractions and no multiplications (instrumented for m = 1..10)` |
| 241 | `8a5d8465` | `Rule` | `Naive count` | `a direct WHT needs N*(N-1) additions; the ratio naive/fast is (N-1)/log2(N), e.g. 102.30 at N = 1024` |
| 242 | `677ea529` | `Rule` | `Stage order independence` | `the m stage matrices commute, so the FWHT is correct for every ordering of the stages; verified for random permutations and their reversals` |
| 243 | `ebcb0455` | `Rule` | `In-place algorithm` | `with stage index h = 1, 2, 4, ..., N/2 and nested loops over i = 0, 2h, 4h, ... and j = i..i+h-1 replace (a[j], a[j+h]) by (a[j]+a[j+h], a[j]-a[j+h]); the output is in natural order with no bit-reversal permutation` |
| 244 | `3d9f35af` | `Rule` | `No bit reversal` | `unlike the FFT, the fast WHT takes natural-order input and gives natural-order output in place, because every stage has the same twiddle-free butterfly` |
| 245 | `f5ea6bdd` | `Rule` | `Recursive form` | `WHT_N(x) = [WHT_(N/2)(x_lo + x_hi); WHT_(N/2)(x_lo - x_hi)] where x_lo and x_hi are the two halves (decimation in frequency of the high index bit)` |
| 246 | `d0390d6a` | `Rule` | `Decimation in time form` | `with x_e[n'] = x[2n'], x_o[n'] = x[2n'+1] and k = 2k' + k_0, X[2k'+k_0] = X_e[k'] + (-1)**k_0*X_o[k']; both recursions give natural-order output` |
| 247 | `32cf45a7` | `Rule` | `Normalisation` | `the factors 1/sqrt(2) per stage may be grouped into one 1/sqrt(N) scaling or omitted; for m even this is the shift m/2, for m odd a factor sqrt(2) is needed` |
| 248 | `3435f8a4` | `Rule` | `Operator norms of the Sylvester matrix` | `\|\|H_N\|\|_(2->2) = sqrt(N), \|\|H_N\|\|_(inf->inf) = \|\|H_N\|\|_(1->1) = N and \|\|H_N\|\|_(1->inf) = 1, so an l_inf perturbation eta of the input moves each output by at most N*eta` |
| 249 | `0d296eea` | `Rule` | `Gaussian input` | `if x has independent N(0, sigma**2) entries then X = H_N*x has independent N(0, N*sigma**2) entries (orthogonality); measured output variances 15.5 to 16.2 times sigma**2 at N = 16 over 20000 draws` |
| 250 | `c579fa56` | `Rule` | `Split rule (Johnson and Puschel)` | `for any partition n = n_1 + ... + n_t, W_(2**n) = prod_(i=1..t) (I_(2**(n_1+...+n_(i-1))) kron W_(2**(n_i)) kron I_(2**(n_(i+1)+...+n_t))); verified numerically for partition (2,3,1) of m = 6` |
| 251 | `5f559a86` | `Rule` | `Radix-2**r kernels` | `grouping r stages into one dense H_(2**r) kernel costs r*2**r additions per block if the kernel is itself factorised, giving the same total N*log2(N) additions but fewer passes over memory (m/r instead of m)` |
| 252 | `bc755e77` | `Rule` | `Dense small kernels` | `applying H_4 as a dense 4 x 4 kernel costs 12 additions per 4 outputs against 8 for two radix-2 stages` |
| 253 | `5964e7a2` | `Rule` | `Operation-count optimality` | `two butterfly stages on 4 points use 8 additions, so N*log2(N) is the best known addition count for the WHT; an Omega(N log N) lower bound holds for linear algorithms with bounded coefficients (Morgenstern 1973, from memory) and Ailon proved Omega(N log N) for the normalised Fourier transform in a well-conditioned model (arXiv 1403.1307, abstract read)` |
| 254 | `441da07f` | `Rule` | `Bit growth` | `with integer input of magnitude at most M the output magnitude is at most N*M, attained for the constant input (N = 1024, M = 255 gives 261120, 18 bits), so m extra bits are needed` |
| 255 | `f317c186` | `Rule` | `Sequency-ordered fast transform: compute the natural-order FWHT and permute the outputs with s` | `brev(gray(s)) (an N-element index permutation, no arithmetic)` |
| 256 | `56145b52` | `Rule` | `Yates algorithm` | `the classical 2**k factorial-design analysis (sums and differences of adjacent pairs in k passes) is the FWHT with output in natural (Yates standard) order` |
| 257 | `18327022` | `Rule` | `Two-dimensional WHT` | `apply the 1D transform to all rows and then all columns (H_R kron H_C), costing N_r*N_c*(log2(N_r) + log2(N_c)) additions` |
| 258 | `c276caf7` | `Rule` | `Cost of dense Kronecker kernel` | `for N = 2**a*h the transform with a Sylvester factor and a dense h x h kernel costs N*(a + h - 1) additions (verified for N = 96, a = 3, h = 12: 1344 against 9120 naive)` |
| 259 | `4b3921d2` | `Rule` | `Block-wise partial transform` | `applying only the first b of m stages transforms every block of 2**b consecutive entries independently at cost N*b additions (a block-diagonal orthogonal matrix)` |


#### P03.C03 Pruned and Structured-Input Variants  (leaves 260..264, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 260 | `94c33fcb` | `Rule` | `Pruned output (first 2**j coefficients)` | `fold the high index part first with N - 2**j additions and then transform the folded vector of length 2**j, for a total of N - 2**j + j*2**j additions; verified for N = 1024, j = 4 (1072 additions)` |
| 261 | `60ca808b` | `Rule` | `Input supported on the first 2**j entries` | `only the 2**j-point transform is needed (cost j*2**j) and the full spectrum is that transform tiled N/2**j times; verified` |
| 262 | `6e58d1b8` | `Rule` | `Zero padding` | `appending N zeros to x of length N gives a transform of length 2N whose entries are the length-N transform repeated twice (the 2N-point WHT of (x,0) equals (X, X) in natural order)` |
| 263 | `98023d05` | `Rule` | `Subsampling in index` | `the half-length WHT of the even-indexed samples y[n'] = x[2n'] is Y[k'] = (X[2k'] + X[2k'+1])/2, the dyadic analogue of aliasing` |
| 264 | `64124176` | `Rule` | `Single coefficient` | `X[k] costs N-1 additions by direct summation; computing a handful of coefficients is cheaper than the full FWHT only when their number is below log2(N)` |


#### P03.C04 Numerical Behaviour  (leaves 265..270, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 265 | `e607fd7f` | `Rule` | `Exactness` | `integer inputs give exact integer outputs for N*M < 2**53 in double precision or 2**24 in single precision; no rounding occurs` |
| 266 | `8ac5b697` | `Rule` | `Rounding error bound` | `in floating point with unit roundoff u the computed FWHT satisfies \|X_hat[k] - X[k]\| <= gamma_m*sum_n \|x[n]\| with gamma_m = m*u/(1 - m*u); checked at N = 256 (measured 4.9e-15 against the bound 1.1e-13)` |
| 267 | `31544156` | `Rule` | `Backward-error view` | `each output is a sum of N terms formed by m additions, so the error of the fast transform grows like m*u (versus N*u for naive summation)` |
| 268 | `326221eb` | `Rule` | `Condition number` | `H_N/sqrt(N) is orthogonal, so the transform is perfectly conditioned in the 2-norm and relative errors do not amplify` |
| 269 | `3ac14e48` | `Rule` | `Fault-tolerance checks` | `the identities X[0] = sum x, sum_k X[k] = N*x[0] and the parity X[k] = X[0] mod 2 for integer data detect single-error faults at cost O(N)` |
| 270 | `3d02b583` | `Rule` | `Parseval check for validation` | `sum X[k]**2 = N*sum x[n]**2 and a second application returns N*x exactly` |


#### P03.C05 Properties (Dyadic Group Structure)  (leaves 271..293, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 271 | `b110859c` | `Rule` | `Linearity` | `WHT(a*x + b*y) = a*X + b*Y` |
| 272 | `e9ddc7c3` | `Rule` | `Dyadic shift theorem` | `if y[n] = x[n XOR a] then Y[k] = (-1)**<k,a>*X[k]; the shift is in the group Z_2**m, not the cyclic shift (verified for N = 32)` |
| 273 | `4326858d` | `Rule` | `Modulation theorem` | `if y[n] = (-1)**<b,n>*x[n] then Y[k] = X[k XOR b] (verified)` |
| 274 | `bf46c687` | `Rule` | `Dyadic convolution` | `(x * y)[n] = sum_j x[j]*y[n XOR j]; WHT(x * y)[k] = X[k]*Y[k] (verified for N = 32)` |
| 275 | `5ecb22ed` | `Rule` | `Dyadic correlation` | `r_xy[n] = sum_j x[j]*y[j XOR n] equals the dyadic convolution (since XOR is its own inverse and symmetric), so WHT(r_xy) = X[k]*Y[k] and no conjugation arises` |
| 276 | `cad1f5d6` | `Rule` | `Dyadic autocorrelation theorem (Wiener-Khinchin)` | `r_xx[n] = sum_j x[j]*x[j XOR n] has WHT X[k]**2 (the Walsh power spectrum)` |
| 277 | `389395e5` | `Rule` | `Multiplication theorem` | `WHT(x.y)[k] = (1/N)*sum_j X[j]*Y[k XOR j] (verified for N = 32)` |
| 278 | `139a8be2` | `Rule` | `Parseval and Plancherel` | `sum_n x[n]*y[n] = (1/N)*sum_k X[k]*Y[k] and sum x**2 = (1/N)*sum X**2 (verified for N up to 1024)` |
| 279 | `eb19d6c8` | `Rule` | `Convolution cost` | `a dyadic convolution of two length-N sequences costs 3*N*log2(N) + N operations by the WHT against N**2 directly` |
| 280 | `ad311175` | `Rule` | `Ring isomorphism` | `the group algebra R[Z_2**m] with dyadic convolution is isomorphic to R**N with pointwise product via the WHT` |
| 281 | `d1cdf47b` | `Rule` | `Ordinary cyclic shift is not diagonalised` | `for a cyclic shift of x the magnitudes \|X[k]\| change in general (verified at N = 32), so the Walsh power spectrum is invariant under dyadic but not cyclic shifts` |
| 282 | `5ce3e188` | `Rule` | `Poisson summation on Z_2**m` | `for a subspace U with annihilator U-perp, sum_(u in U) x[u] = (1/\|U-perp\|)*sum_(a in U-perp) X[a]; verified for \|U\| = 4, \|U-perp\| = 16 at N = 64` |
| 283 | `39d64f5c` | `Rule` | `Index scaling by an invertible GF(2) matrix A` | `if y[n] = x[A*n] then Y[k] = X[A**(-T)*k]; the WHT is covariant with the general linear group GL(m,2)` |
| 284 | `d243b881` | `Rule` | `Product structure` | `for x = u kron v of lengths 2**a and 2**b, X = U kron V (the transform of a tensor product is the tensor product of the transforms)` |
| 285 | `9dfd3991` | `Rule` | `Direct sum rule` | `for f(x,y) = g(x) + h(y) over disjoint variables the Boolean spectrum factorises, W_f(a,b) = W_g(a)*W_h(b) (verified, see Boolean-function part)` |
| 286 | `a04221c1` | `Rule` | `Dyadic block-constant input` | `if x[n] depends only on the high m-b bits of n then X[k] = 0 unless the low b bits of k vanish, so X has at most N/2**b nonzeros` |
| 287 | `f6249972` | `Rule` | `Symmetric functions and Krawtchouk polynomials` | `if x[n] = g(popcount(n)) then X[k] = sum_(w=0..m) g(w)*K_w(popcount(k)) with K_w(t) = sum_i (-1)**i*C(t,i)*C(m-t,w-i)` |
| 288 | `21ba0051` | `Rule` | `Krawtchouk orthogonality` | `sum_w C(m,w)*K_i(w)*K_j(w) = 2**m*C(m,i)*delta_ij and C(m,j)*K_i(j) = C(m,i)*K_j(i) (verified for m = 6)` |
| 289 | `97d764a4` | `Rule` | `Eigenstructure of the Sylvester matrix` | `H_N has the two eigenvalues +sqrt(N) and -sqrt(N), each of multiplicity N/2 for N >= 2 (trace 0 and H_N**2 = N*I)` |
| 290 | `393098ed` | `Rule` | `Eigenvectors of H_2` | `(1+sqrt(2), 1) for +sqrt(2) and (1-sqrt(2), 1) for -sqrt(2); Kronecker products of these are eigenvectors of H_N with eigenvalue (+-sqrt(2))**m given by the product of the chosen signs` |
| 291 | `fba4f806` | `Rule` | `Spectrum of dyadic convolution operators` | `the matrix C_x = (x[n XOR j]) is symmetric with eigenvalues X[k] and eigenvectors the Walsh functions, so C_x = (1/N)*H_N*diag(X)*H_N` |
| 292 | `f71b6a5e` | `Rule` | `Dyadic circulant matrices` | `matrices indexed by Z_2**m of the form (x[i XOR j]) form a commutative algebra diagonalised by H_N, the XOR analogue of circulants` |
| 293 | `1d9d4d2a` | `Rule` | `Hadamard transform of a probability distribution` | `for a distribution p on Z_2**m the WHT p_hat[k] = E[(-1)**<k,X>] is the vector of parity biases; the bits are t-wise independent and unbiased iff p_hat[k] = 0 for 1 <= popcount(k) <= t` |


#### P03.C06 Walsh and DFT Relations  (leaves 294..295, 2 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 294 | `721c70ce` | `Rule` | `WHT equals the DFT of size 2` | `the 1D DFT of size 2 is H_2; the WHT is not the DFT of length N, they agree only at N = 2` |
| 295 | `204b462e` | `Rule` | `Walsh functions versus sinusoids` | `both systems are complete orthonormal in L2[0,1); Walsh functions take only values +-1 and are the characters of Z_2**infty` |


#### P03.C07 Operation Count Table  (leaves 296..307, 12 leaves)

| ord | key | kind | expression | additions: fast WHT N*m, naive N*(N-1), Haar 2*(N-1) and bits of growth m |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 296 | `285bc41a` | `Row` | `N = 2 (m = 1)` | `fast WHT 2, naive 2, Haar 2, ratio naive/fast 1.00, output needs 1 extra bits` |
| 297 | `20e5ecaf` | `Row` | `N = 4 (m = 2)` | `fast WHT 8, naive 12, Haar 6, ratio naive/fast 1.50, output needs 2 extra bits` |
| 298 | `f20b408e` | `Row` | `N = 8 (m = 3)` | `fast WHT 24, naive 56, Haar 14, ratio naive/fast 2.33, output needs 3 extra bits` |
| 299 | `b3181eb4` | `Row` | `N = 16 (m = 4)` | `fast WHT 64, naive 240, Haar 30, ratio naive/fast 3.75, output needs 4 extra bits` |
| 300 | `31a4ce47` | `Row` | `N = 32 (m = 5)` | `fast WHT 160, naive 992, Haar 62, ratio naive/fast 6.20, output needs 5 extra bits` |
| 301 | `a9c23789` | `Row` | `N = 64 (m = 6)` | `fast WHT 384, naive 4032, Haar 126, ratio naive/fast 10.50, output needs 6 extra bits` |
| 302 | `45a328c1` | `Row` | `N = 128 (m = 7)` | `fast WHT 896, naive 16256, Haar 254, ratio naive/fast 18.14, output needs 7 extra bits` |
| 303 | `7081c49a` | `Row` | `N = 256 (m = 8)` | `fast WHT 2048, naive 65280, Haar 510, ratio naive/fast 31.88, output needs 8 extra bits` |
| 304 | `1bf87e20` | `Row` | `N = 512 (m = 9)` | `fast WHT 4608, naive 261632, Haar 1022, ratio naive/fast 56.78, output needs 9 extra bits` |
| 305 | `f29c1c41` | `Row` | `N = 1024 (m = 10)` | `fast WHT 10240, naive 1047552, Haar 2046, ratio naive/fast 102.30, output needs 10 extra bits` |
| 306 | `c4b1b3d9` | `Row` | `N = 2048 (m = 11)` | `fast WHT 22528, naive 4192256, Haar 4094, ratio naive/fast 186.09, output needs 11 extra bits` |
| 307 | `b1d9953b` | `Row` | `N = 4096 (m = 12)` | `fast WHT 49152, naive 16773120, Haar 8190, ratio naive/fast 341.25, output needs 12 extra bits` |


### Part P04 — PART 4 DYADIC ANALYSIS: DYADIC AND GIBBS DERIVATIVES, DYADIC GROUP, SOBOLEV SPACES  (leaves 308..336)


#### P04.C01 Dyadic Group and Dyadic Addition  (leaves 308..313, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 308 | `60f7df63` | `Rule` | `Dyadic addition` | `for x = sum x_j*2**(-j-1) and y = sum y_j*2**(-j-1) in [0,1), x XOR y = sum ((x_j + y_j) mod 2)*2**(-j-1); the group ([0,1), XOR) is isomorphic to the Cantor group` |
| 309 | `d8e8227c` | `Rule` | `Dyadic group on indices` | `the discrete analogue is Z_2**m with bitwise XOR; the group elements are m-bit strings and each element is its own inverse` |
| 310 | `6b857c5d` | `Rule` | `Dyadic norm` | `for x in the Cantor group the Vilenkin-type norm is \|x\| = sum_(k>=1) x_k*2**(-k) in [0,1], which maps the Cantor group to the unit interval` |
| 311 | `f8197796` | `Rule` | `Dyadic translation` | `tau_a f(x) = f(x XOR a); translations commute with the dyadic derivative and are diagonalised by the Walsh functions with multipliers W_k(a)` |
| 312 | `48cdf3ef` | `Rule` | `Dyadic continuity: f is dyadically continuous when f(x XOR a)` | `f(x) as \|a\| -> 0; the space C_XOR[0,1] is the closure of dyadic step functions in the sup norm` |
| 313 | `7b6bcaf3` | `Rule` | `Dyadic modulus of continuity` | `omega(f, 2**(-n))_p = sup over \|a\| < 2**(-n) of \|tau_a f - f\|_p` |


#### P04.C02 Dyadic (Gibbs) Derivative  (leaves 314..336, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 314 | `650638ba` | `Rule` | `Pointwise dyadic derivative` | `f**[1](x) = lim_(m->inf) sum_(j=0..m-1) 2**(j-1)*(f(x) - f(x XOR 2**(-j-1))) when the limit exists (Butzer and Wagner)` |
| 315 | `4d79aeee` | `Rule` | `Higher dyadic derivatives` | `f**[r] = (f**[r-1])**[1]` |
| 316 | `12b1c825` | `Rule` | `Strong dyadic derivative` | `the limit taken in the norm of L**p, 1 <= p <= inf, or of the dyadically continuous functions` |
| 317 | `92926572` | `Rule` | `Dyadic derivative on a grid` | `on N = 2**m points with t = grid index the discretised operator is (Df)[t] = sum_(j=0..m-1) 2**(j-1)*(f[t] - f[t XOR 2**(m-1-j)])` |
| 318 | `f8986fe7` | `Rule` | `Eigenfunctions of the dyadic derivative` | `D W_k = k*W_k for the Paley-numbered Walsh functions, and D**r W_k = k**r*W_k; verified exactly for N = 2**m, m <= 7, all k` |
| 319 | `d09ad445` | `Rule` | `Eigenvalues in sequency order` | `the sequency-s Walsh function is an eigenvector of D with eigenvalue gray(s) = s XOR (s >> 1); verified for N = 32` |
| 320 | `cb33b780` | `Rule` | `Dyadic derivative annihilates exactly the constants` | `D f = 0 iff f is constant (the eigenvalue is 0 only for k = 0)` |
| 321 | `11d215fa` | `Rule` | `Walsh-Fourier multiplier` | `the Walsh-Fourier transform of D f is k*f_hat(k), i.e. D multiplies the k-th coefficient by the character norm k (Wikipedia, dyadic derivative)` |
| 322 | `13dfac50` | `Rule` | `Dyadic differentiation as dyadic convolution` | `D f = d * f with kernel d[0] = (N-1)/2 and d[2**(m-1-j)] = -2**(j-1) for j = 0..m-1, zero elsewhere (verified: for N = 8, d = (7/2, -2, -1, 0, -1/2, 0, 0, 0))` |
| 323 | `72437eb9` | `Rule` | `Dyadic differentiation matrix` | `D = (1/N)*P*diag(0,1,...,N-1)*P with P the Paley-ordered Walsh matrix; it is symmetric, positive semidefinite and depends only on the XOR of its indices (D[a][b] = d[a XOR b])` |
| 324 | `fb19300e` | `Rule` | `Dyadic derivative matrix N = 4` | `D = [[3/2, -1, -1/2, 0], [-1, 3/2, 0, -1/2], [-1/2, 0, 3/2, -1], [0, -1/2, -1, 3/2]]` |
| 325 | `ee1bbf4c` | `Rule` | `Dyadic derivative matrix N = 8 first row` | `(7/2, -2, -1, 0, -1/2, 0, 0, 0)` |
| 326 | `ec600870` | `Rule` | `Dyadic derivative of a step` | `for g = 3 on [0,1/4) and -1 on [1/4,1), g**[1] = 6 on [0,1/4), -4 on [1/4,1/2), -2 on [1/2,3/4), 0 on [3/4,1) (Wikipedia example, reproduced on the N = 8 grid)` |
| 327 | `d0a5b414` | `Rule` | `Dyadic derivative of the half indicator on N = 8` | `for f = 1 on the first four points and 0 elsewhere, Df = 1/2 on the first four points and -1/2 on the others` |
| 328 | `71225fcc` | `Rule` | `Dyadic derivative of the delta on N = 8` | `for the unit impulse at 0, Df = d, the kernel (7/2, -2, -1, 0, -1/2, 0, 0, 0)` |
| 329 | `c94b74fe` | `Rule` | `Dyadic derivative of a ramp on N = 8` | `for f[t] = t, Df = (-6, -2, -2, 2, -2, 2, 2, 6)` |
| 330 | `d1a31470` | `Rule` | `Commutation with translation` | `D(tau_a f) = tau_a(D f) for every dyadic translation a (verified for N = 32)` |
| 331 | `05246f9e` | `Rule` | `Skvorcov-Wade theorem` | `if f is continuous on [0,1) and f**[1] exists at all but countably many points then f is constant` |
| 332 | `fb8e6f46` | `Rule` | `Characterisation of dyadically differentiable bounded functions` | `a bounded function with countably many jump discontinuities having finitely many cluster points is pointwise dyadically differentiable off a countable set iff it is piecewise constant` |
| 333 | `3c4d92af` | `Rule` | `Dyadic integration` | `there is a dyadic integral operator inverse to D on mean-zero functions, the analogue of the fundamental theorem of calculus; on the grid it is I = (1/N)*P*diag(0,1,1/2,...,1/(N-1))*P` |
| 334 | `85566433` | `Rule` | `Gibbs derivative and Walsh-Fourier series` | `f**[1] has Walsh coefficients k*f_hat(k); finiteness in L2 holds iff sum k**2*\|f_hat(k)\|**2 < inf (dyadic Sobolev space H**1)` |
| 335 | `42b4d3bc` | `Rule` | `Dyadic Laplacian` | `D**2 has eigenvalues k**2; the dyadic heat equation u_t = -D u has solution u = sum f_hat(k)*exp(-k*t)*W_k` |
| 336 | `95a24e5a` | `Rule` | `Hypercube adjacency operator` | `the nearest-neighbour adjacency operator on Z_2**m has eigenvalue m - 2*popcount(k) on W_k (verified for m = 5), a different operator from the dyadic derivative which weights bit j by 2**j` |


### Part P05 — PART 5 HAAR, SLANT, HYBRID AND SHIFT-INVARIANT TRANSFORMS, VILENKIN-CHRESTENSON CHARACTERS  (leaves 337..406)


#### P05.C01 Haar Functions and the Haar System  (leaves 337..349, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 337 | `62653c90` | `Rule` | `Haar mother wavelet` | `psi(t) = 1 on [0,1/2), -1 on [1/2,1), 0 elsewhere; scaling function phi(t) = 1 on [0,1), 0 elsewhere (Haar 1909)` |
| 338 | `06d364d2` | `Rule` | `Haar functions` | `psi_(n,k)(t) = 2**(n/2)*psi(2**n*t - k), supported on I_(n,k) = [k*2**(-n), (k+1)*2**(-n)), with integral 0 and L2 norm 1` |
| 339 | `d3257cb6` | `Rule` | `Haar orthogonality` | `the inner product of psi_(n1,k1) and psi_(n2,k2) is delta_(n1 n2)*delta_(k1 k2), because two dyadic supports are disjoint or nested and the smaller sits in a constant part of the larger` |
| 340 | `88602bc1` | `Rule` | `Haar basis` | `the Haar functions psi_(n,k) with n, k in Z form an orthonormal basis of L2(R); on [0,1) the constant 1 together with psi_(n,k), n >= 0, 0 <= k < 2**n is an orthonormal basis of L2[0,1)` |
| 341 | `d6107a7b` | `Rule` | `Haar two-scale relations` | `phi(t) = phi(2t) + phi(2t-1) and psi(t) = phi(2t) - phi(2t-1); the scaling filter is h = (1/sqrt(2), 1/sqrt(2)) and the wavelet filter g = (1/sqrt(2), -1/sqrt(2))` |
| 342 | `615d5ee4` | `Rule` | `Haar multiresolution` | `V_j = piecewise constant functions on dyadic intervals of length 2**(-j); the Haar functions of level j span V_(j+1) minus V_j` |
| 343 | `61df10fb` | `Rule` | `Haar and martingales` | `E[f \| F_(j+1)] - E[f \| F_j] = sum_k <f, psi_(j,k)>*psi_(j,k) for the dyadic filtration F_j, so Haar coefficients are the martingale differences of f` |
| 344 | `607d08e9` | `Rule` | `Haar and Walsh` | `Haar functions are localised in time and not shift-structured; Walsh functions of Paley index 2**j .. 2**(j+1)-1 span exactly the same space as the level-j Haar functions (verified for N = 16 and N = 64)` |
| 345 | `8247af17` | `Rule` | `Haar as Daubechies db1` | `the Haar wavelet is the Daubechies orthogonal wavelet with one vanishing moment and filter length 2; it is the only compactly supported symmetric orthogonal wavelet (Daubechies); see the DWT catalog T08 for general wavelet filters` |
| 346 | `39929ab7` | `Rule` | `Haar vanishing moments` | `psi has exactly one vanishing moment (integral of psi = 0, integral of t*psi nonzero), so Haar approximation of a Lipschitz function converges with order 1` |
| 347 | `1c022494` | `Rule` | `Haar coefficient decay` | `for f Holder alpha with constant L (0 < alpha <= 1), \|<f, psi_(j,k)>\| <= L*2**(-j*(alpha + 1/2))` |
| 348 | `998512a4` | `Rule` | `Haar as Schauder basis` | `the Haar system is a Schauder basis of L**p[0,1) for 1 <= p < inf and of C[0,1] (with suitable ordering); it is unconditional in L**p for 1 < p < inf, unlike the Walsh system` |
| 349 | `38a8d6c6` | `Rule` | `Haar system is not shift-invariant` | `translating a signal by one sample changes the Haar coefficients non-trivially, which motivates the undecimated (stationary) Haar transform` |


#### P05.C02 Haar Matrix and Fast Haar Transform  (leaves 350..362, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 350 | `d9e300af` | `Rule` | `Haar matrix of order N = 2**m` | `the first row is all ones, followed by the rows of level j = 0..m-1 with entries +1 on the first half and -1 on the second half of each of the 2**j dyadic blocks of length N/2**j` |
| 351 | `cbc8deda` | `Rule` | `Haar row norms` | `unnormalised level-j rows have squared norm N/2**j and the mean row has squared norm N; normalising multiplies level j by 2**(j/2)/sqrt(N)` |
| 352 | `426408aa` | `Rule` | `Orthonormal Haar entries` | `row (j,k) has entries +-2**(j/2)/sqrt(N) on its support; for N = 8 the entries are 1/sqrt(8) (mean and level 0), 1/2 (level 1) and 1/sqrt(2) (level 2)` |
| 353 | `92d573fb` | `Rule` | `Haar recursion` | `H_(2N) = [[H_N kron (1,1)], [sqrt(N)*I_N kron (1,-1)]] for the orthonormal matrices (the first block gives the coarse rows, the second the finest-level rows)` |
| 354 | `209c3cf6` | `Rule` | `Haar sparsity` | `the Haar matrix of order N has exactly N*(m+1) nonzero entries (verified at N = 64: 448), against N**2 for a dense matrix` |
| 355 | `4ad553e1` | `Rule` | `Fast Haar transform (pyramid algorithm)` | `repeatedly replace the current vector a of length L by sums a[2i] + a[2i+1] (kept) and differences a[2i] - a[2i+1] (stored as details), halving L until 1; the output order is mean, level 0, level 1, ... , level m-1` |
| 356 | `6cbc0b26` | `Rule` | `Fast Haar count` | `the pyramid uses N/2 + N/4 + ... + 1 = N - 1 butterflies, i.e. exactly 2*(N-1) additions, O(N) (verified for m = 1..11), against N*log2(N) for the WHT` |
| 357 | `584287cd` | `Rule` | `Fast Haar normalisation` | `orthonormal scaling costs N multiplications (one constant per output, since the scale depends only on the level), so the Haar transform is O(N) overall` |
| 358 | `103fab89` | `Rule` | `Inverse fast Haar` | `reverse the pyramid, a[2i] = (s_i + d_i)/2 and a[2i+1] = (s_i - d_i)/2 in the unnormalised convention (2*(N-1) additions plus shifts)` |
| 359 | `1040c455` | `Rule` | `Haar transform of a block-constant signal` | `a signal constant on dyadic blocks of length 2**b has zero Haar coefficients at all levels j >= m - b (only the m - b coarsest detail levels and the mean can be nonzero)` |
| 360 | `9c5a423c` | `Rule` | `Haar approximation` | `keeping the K largest Haar coefficients gives the best K-term approximation in the orthonormal basis, with error equal to the energy of the discarded coefficients (Parseval)` |
| 361 | `6e3b42a8` | `Rule` | `Integer Haar (S-transform)` | `d = a - b, s = b + floor(d/2) (so s = floor((a+b)/2)) is a bijection on pairs of integers with inverse b = s - floor(d/2), a = b + d; verified for \|a\|, \|b\| <= 20; used for lossless integer wavelet coding` |
| 362 | `1bf4ace0` | `Rule` | `Undecimated Haar transform` | `skipping the downsampling keeps N coefficients per level, cost 2*N*m additions, and restores translation invariance at the price of redundancy m+1` |


#### P05.C03 Haar Wavelet Packets and Walsh  (leaves 363..370, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 363 | `c76cbf5d` | `Rule` | `Haar packet tree` | `splitting every node, not only the low-pass branch, with (sum, difference) of adjacent pairs gives a binary tree whose depth-m leaves are N single coefficients` |
| 364 | `30641d33` | `Rule` | `Haar packets reach the Walsh basis` | `the full depth-m Haar wavelet packet tree (sum branch first) produces exactly the Paley-ordered Walsh matrix, packet leaf i = natural row brev(i); verified for N = 16` |
| 365 | `35caab20` | `Rule` | `Best-basis search` | `the Coifman-Wickerhauser algorithm picks the cheapest basis among all admissible subtrees (Haar, Walsh and all hybrids between) in O(N log N) operations by bottom-up comparison of an additive cost such as the l1 norm or entropy` |
| 366 | `19d1ffb9` | `Rule` | `Number of packet bases` | `a full binary packet tree of depth d has B_d admissible bases with B_(d+1) = 1 + B_d**2 and B_0 = 1 (1, 2, 5, 26, 677 for d = 0..4), double-exponential in d, while best-basis dynamic programming is linear in the tree size` |
| 367 | `bf0c58ce` | `Rule` | `Hybrid Haar-Hadamard transform` | `apply r levels of the Haar pyramid and then a WHT of size N/2**r on the approximation block while keeping the detail blocks; this is an orthogonal transform interpolating between Haar (r = m) and the WHT (r = 0)` |
| 368 | `cd3241ba` | `Rule` | `Hybrid cost` | `the r-level Haar-then-WHT transform uses 2*(N - N/2**r) + (N/2**r)*(m - r) additions (verified for N = 8, 32, 64 and all r)` |
| 369 | `bf16112c` | `Rule` | `Hybrid orthogonality` | `the rows of the Haar-then-WHT hybrid are mutually orthogonal for every r (verified exactly), with the same row norms as the Haar and Walsh rows combined` |
| 370 | `b17dcd8c` | `Rule` | `Hybrid naming caution` | `the literature uses the names Walsh-Haar and Hadamard-Haar for several related hybrid transforms; the definition above fixes the one used here and is not claimed to be the unique literature definition` |


#### P05.C04 Shift-Invariant Variants  (leaves 371..373, 3 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 371 | `ceca17cf` | `Rule` | `Rapid transform` | `apply to the vector a of length N = 2**m, m times, the stage b[2i] = \|a[i] + a[i + N/2]\| and b[2i+1] = \|a[i] - a[i + N/2]\| (butterfly on halves, outputs interleaved); the result is invariant under every cyclic shift of the input; verified for N = 2..128 on random integer vectors (Reitboeck and Brody)` |
| 372 | `f95e739c` | `Rule` | `Rapid transform versus WHT power spectrum` | `the rapid transform is cyclic-shift invariant while the Walsh power spectrum is only dyadic-shift invariant, at the price of the absolute values making the transform nonlinear and non-invertible` |
| 373 | `c6788ea4` | `Rule` | `Walsh power spectrum invariance: \|X[k]\|**2 is unchanged under x[n]` | `x[n XOR a] and under sign flip of x, but not under the cyclic shift (verified)` |


#### P05.C05 Slant Transform  (leaves 374..383, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 374 | `5cb0d9ad` | `Rule` | `Slant transform` | `an orthonormal transform whose first basis vector is constant, whose second basis vector is a linear ramp (a slant), and whose remaining vectors are sign-structured to follow image brightness ramps (Enomoto-Shibata and Pratt-Chen-Welch)` |
| 375 | `38e1056e` | `Rule` | `Slant matrix S_2` | `(1/sqrt(2))*[[1, 1], [1, -1]]` |
| 376 | `3ae10894` | `Rule` | `Slant matrix S_4` | `rows (1, 1, 1, 1)/2, (3, 1, -1, -3)/(2*sqrt(5)), (1, -1, -1, 1)/2, (1, -3, 3, -1)/(2*sqrt(5)); orthonormal (verified)` |
| 377 | `186d7931` | `Rule` | `Slant recursion` | `S_(2N) = (1/sqrt(2))*M_(2N)*diag(S_N, S_N) where M_(2N) has rows (1, 0 \| 1, 0), (a, b, 0 \| -a, b, 0), (0, I_(N-2) \| 0, I_(N-2)), (0, 1, 0 \| 0, -1, 0), (-b, a, 0 \| b, a, 0), (0, I_(N-2) \| 0, -I_(N-2)) in blocks of width N, and a_(2N) = sqrt(3*N**2/(4*N**2-1)), b_(2N) = sqrt((N**2-1)/(4*N**2-1)), a**2 + b**2 = 1` |
| 378 | `7aff28c0` | `Rule` | `Slant orthonormality` | `the recursion yields an orthonormal matrix for every N = 2**m (maximum entry deviation below 1.3e-15 for N up to 64)` |
| 379 | `58dc57a2` | `Rule` | `Slant property` | `the second row of S_N has equally spaced entries for every N = 2**m up to 64 (verified), and the first row is constant` |
| 380 | `db885e3f` | `Rule` | `Slant sequency structure` | `the rows of S_8 and S_16 produced by the recursion have distinct numbers of sign changes covering 0..N-1 (for N = 8 in the order 0, 1, 4, 7, 2, 3, 5, 6); a row permutation gives sequency order` |
| 381 | `ba457db0` | `Rule` | `Slant constants: a_4 = 2/sqrt(5), b_4 = 1/sqrt(5); a_(2N)` | `sqrt(3)/2 and b_(2N) -> 1/2 as N -> inf` |
| 382 | `9da9a28a` | `Rule` | `Slant fast algorithm` | `each recursion level is a sparse matrix with a bounded number of nonzeros per row, so the transform costs O(N log N)` |
| 383 | `11310694` | `Rule` | `Slant versus Walsh` | `both are fast sign-structured orthogonal transforms; the slant adds the ramp vector that Walsh functions lack, improving energy compaction for ramp-like blocks` |


#### P05.C06 Vilenkin-Chrestenson and Generalised Walsh Characters  (leaves 384..393, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 384 | `71023ff8` | `Rule` | `Characters of Z_p**m` | `chi_k(x) = exp(2*pi*i*(k_0*x_0 + ... + k_(m-1)*x_(m-1))/p) for k, x with p-ary digits; p = 2 gives (-1)**<k,x>` |
| 385 | `dcfab61c` | `Rule` | `Vilenkin-Chrestenson (Chrestenson) matrix` | `C_(p**m) = F_p kron ... kron F_p (m factors) with F_p[a][b] = exp(2*pi*i*a*b/p), unitary after division by sqrt(p**m); verified for p = 3, 4, 5 and m = 2` |
| 386 | `e431d5ec` | `Rule` | `Ternary case` | `for p = 3 let w = exp(2*pi*i/3); F_3 = [[1, 1, 1], [1, w, w**2], [1, w**2, w]]` |
| 387 | `99b289c3` | `Rule` | `Chrestenson transform` | `X[k] = sum_(n in Z_p**m) x[n]*exp(-2*pi*i*<k,n>/p) with the DFT sign convention; the inverse is the same sum with the conjugate kernel divided by p**m` |
| 388 | `cd3c8fcf` | `Rule` | `Vilenkin radix systems` | `for radices alpha_1, alpha_2, ... >= 2 the characters of prod_k Z/alpha_k Z are finite products of the generalised Rademacher functions rho_k(x) = exp(2*pi*i*x_k/alpha_k); mixed-radix transform matrices are Kronecker products of DFT matrices of the radices` |
| 389 | `9790413c` | `Rule` | `Fast Chrestenson algorithm` | `m stages, each applying N/p dense p x p DFT kernels, so m*N*p complex multiply-adds with dense kernels (against N**2); for p = 2 it reduces to the multiplication-free FWHT` |
| 390 | `ead39adb` | `Rule` | `Z_4 versus Z_2**2` | `the matrix F_4 kron F_4 (characters of Z_4**2, entries 1, i, -1, -i) is a complex Hadamard matrix BH(16,4), different from the real Sylvester matrix H_16 (characters of Z_2**4)` |
| 391 | `5c382cab` | `Rule` | `Chrestenson entries` | `every entry of C_(p**m) is a p-th root of unity; all entry moduli equal 1 (verified)` |
| 392 | `0667d255` | `Rule` | `Group algebra view` | `the Chrestenson transform diagonalises convolution over the abelian group Z_p**m (the generalised dyadic convolution x * y [n] = sum_j x[j]*y[n - j] digitwise mod p)` |
| 393 | `d80ba1b3` | `Rule` | `Multidimensional DFT relation` | `the Chrestenson transform is the m-dimensional DFT of size p x p x ... x p, not the DFT of length p**m (see the DFT and N-dimensional DFT catalogs)` |


#### P05.C07 Haar Matrix of Order 8 (Unnormalised Rows)  (leaves 394..401, 8 leaves)

| ord | key | kind | expression | entries (rows are mutually orthogonal, squared norm 8 / 2**level) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 394 | `9ede2954` | `Row` | `mean` | `+1 +1 +1 +1 +1 +1 +1 +1` |
| 395 | `aaeaac41` | `Row` | `level 0, shift 0` | `+1 +1 +1 +1 -1 -1 -1 -1` |
| 396 | `ccb2cd14` | `Row` | `level 1, shift 0` | `+1 +1 -1 -1  0  0  0  0` |
| 397 | `cdb2cea7` | `Row` | `level 1, shift 1` | `0  0  0  0 +1 +1 -1 -1` |
| 398 | `664ff3e3` | `Row` | `level 2, shift 0` | `+1 -1  0  0  0  0  0  0` |
| 399 | `654ff250` | `Row` | `level 2, shift 1` | `0  0 +1 -1  0  0  0  0` |
| 400 | `684ff709` | `Row` | `level 2, shift 2` | `0  0  0  0 +1 -1  0  0` |
| 401 | `674ff576` | `Row` | `level 2, shift 3` | `0  0  0  0  0  0 +1 -1` |


#### P05.C08 Slant Transform Recursion Constants  (leaves 402..406, 5 leaves)

| ord | key | kind | expression | a_(2N) = sqrt(3*N**2/(4*N**2-1)) and b_(2N) = sqrt((N**2-1)/(4*N**2-1)) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 402 | `63f25b2c` | `Row` | `2N = 4 (N = 2)` | `a = 0.8944271910, b = 0.4472135955, a**2 + b**2 = 1.0000000000, a**2 = 12/15` |
| 403 | `53479cda` | `Row` | `2N = 8 (N = 4)` | `a = 0.8728715609, b = 0.4879500365, a**2 + b**2 = 1.0000000000, a**2 = 48/63` |
| 404 | `da5fd9ab` | `Row` | `2N = 16 (N = 8)` | `a = 0.8677218313, b = 0.4970501217, a**2 + b**2 = 1.0000000000, a**2 = 192/255` |
| 405 | `c6e1d42c` | `Row` | `2N = 32 (N = 16)` | `a = 0.8664485777, b = 0.4992663239, a**2 + b**2 = 1.0000000000, a**2 = 768/1023` |
| 406 | `37ada1ad` | `Row` | `2N = 64 (N = 32)` | `a = 0.8661311391, b = 0.4998168163, a**2 + b**2 = 1.0000000000, a**2 = 3072/4095` |


### Part P06 — PART 6 CODES AND SEQUENCES: REED-MULLER, HADAMARD AND WALSH CODES, GOLAY AND BARKER SEQUENCES, CDMA  (leaves 407..493)


#### P06.C01 Reed-Muller Codes  (leaves 407..423, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 407 | `f139896f` | `Rule` | `Reed-Muller code RM(r,m)` | `the binary code whose codewords are the truth tables (length 2**m) of Boolean functions of m variables with algebraic degree at most r, 0 <= r <= m; the encoder maps the coefficients c_S of the polynomial sum_(\|S\| <= r) c_S*prod_(i in S) Z_i to its evaluations on GF(2)**m` |
| 408 | `c5089d2c` | `Rule` | `RM parameters` | `block length 2**m, dimension k = sum_(i=0..r) C(m,i), minimum distance 2**(m-r), notation [2**m, k, 2**(m-r)]` |
| 409 | `2e73ee6d` | `Rule` | `Nesting` | `RM(r-1,m) is a subcode of RM(r,m) and the chain RM(0,m) < RM(1,m) < ... < RM(m,m) ends in the whole space` |
| 410 | `7666107d` | `Rule` | `Special cases` | `RM(0,m) is the repetition code [2**m, 1, 2**m], RM(1,m) is the first-order code [2**m, m+1, 2**(m-1)], RM(m-2,m) is the extended Hamming code [2**m, 2**m - m - 1, 4], RM(m-1,m) is the even-weight code [2**m, 2**m - 1, 2], RM(m,m) is the full space` |
| 411 | `6986ee01` | `Rule` | `Duality` | `the dual code of RM(r,m) is RM(m-r-1,m); verified for the weight enumerator of RM(1,4), whose MacWilliams transform is that of RM(2,4)` |
| 412 | `9effdd0f` | `Rule` | `Self-dual members` | `RM(r, 2r+1) is self-dual (m - r - 1 = r); RM(1,3) = [8,4,4] is the self-dual extended Hamming code` |
| 413 | `113fab0b` | `Rule` | `Plotkin (u\|u+v) construction` | `RM(r,m) = {(u, u+v) : u in RM(r,m-1), v in RM(r-1,m-1)}; verified for (r,m) = (1,3), (2,4), (1,4), (2,3)` |
| 414 | `8b211ec6` | `Rule` | `Affine invariance: RM(r,m) is invariant under the affine group AGL(m,2) acting on coordinates x` | `A*x + b` |
| 415 | `f9ab3fac` | `Rule` | `Minimum-weight codewords` | `the codewords of weight 2**(m-r) in RM(r,m) are exactly the incidence vectors of (m-r)-dimensional affine flats of GF(2)**m (verified for the 140 words of RM(2,4))` |
| 416 | `ef55ca12` | `Rule` | `Minimum weight count` | `A_(2**(m-r)) = 2**r*prod_(i=0..m-r-1)(2**(m-i) - 1)/(2**(m-r-i) - 1) = 2**r * [m choose m-r]_2 (Gaussian binomial); verified against enumeration for seven small codes` |
| 417 | `22772bea` | `Rule` | `First-order minimum-weight count` | `A_(2**(m-1)) = 2**(m+1) - 2 for RM(1,m) (all nonconstant affine functions)` |
| 418 | `918f8eb8` | `Rule` | `Local correction` | `any codeword of RM(r,m) sums to 0 over every (r+1)-dimensional affine flat, so a corrupted value can be recovered from the 2**(r+1) - 1 other points of a random flat (verified for RM(2,4) against all 3-flats)` |
| 419 | `6a1e008f` | `Rule` | `Reed-Muller as a code from low-degree polynomials` | `unique reconstruction of the coefficient vector follows from interpolation since a degree-r multilinear polynomial is determined by its values on GF(2)**m` |
| 420 | `a06f8671` | `Rule` | `Example RM(2,4)` | `k = 6 + 4 + 1 = 11, n = 16, distance 4; the message 1 1010 010101 encodes the polynomial 1 + Z_1 + Z_3 + Z_1*Z_3 + Z_2*Z_3 + Z_3*Z_4 (Wikipedia)` |
| 421 | `366e8a7b` | `Rule` | `RM(1,m) as Walsh code` | `the codewords are the rows of the natural Hadamard matrix and their complements, i.e. the affine functions a.x + c on GF(2)**m` |
| 422 | `f315f0f7` | `Rule` | `Majority-logic decoding (Reed)` | `RM(r,m) corrects up to floor((2**(m-r) - 1)/2) errors by r+1 rounds of majority votes over parity checks given by flats of dimension r (from memory of Reed 1954, not machine-checked)` |
| 423 | `1fe700ef` | `Rule` | `Locally testable and decodable` | `Reed-Muller codes are locally testable, locally decodable and list decodable, which makes them useful for probabilistically checkable proofs (Wikipedia)` |


#### P06.C02 Reed-Muller Parameter Table  (leaves 424..430, 7 leaves)

| ord | key | kind | expression | parameters [2**m, k, 2**(m-r)] of RM(r,m) for r = 0..m |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 424 | `a7105cea` | `Row` | `m = 1` | `RM(0,1) = [2, 1, 2]; RM(1,1) = [2, 2, 1]` |
| 425 | `a6105b57` | `Row` | `m = 2` | `RM(0,2) = [4, 1, 4]; RM(1,2) = [4, 3, 2]; RM(2,2) = [4, 4, 1]` |
| 426 | `a51059c4` | `Row` | `m = 3` | `RM(0,3) = [8, 1, 8]; RM(1,3) = [8, 4, 4]; RM(2,3) = [8, 7, 2]; RM(3,3) = [8, 8, 1]` |
| 427 | `a4105831` | `Row` | `m = 4` | `RM(0,4) = [16, 1, 16]; RM(1,4) = [16, 5, 8]; RM(2,4) = [16, 11, 4]; RM(3,4) = [16, 15, 2]; RM(4,4) = [16, 16, 1]` |
| 428 | `a310569e` | `Row` | `m = 5` | `RM(0,5) = [32, 1, 32]; RM(1,5) = [32, 6, 16]; RM(2,5) = [32, 16, 8]; RM(3,5) = [32, 26, 4]; RM(4,5) = [32, 31, 2]; RM(5,5) = [32, 32, 1]` |
| 429 | `a210550b` | `Row` | `m = 6` | `RM(0,6) = [64, 1, 64]; RM(1,6) = [64, 7, 32]; RM(2,6) = [64, 22, 16]; RM(3,6) = [64, 42, 8]; RM(4,6) = [64, 57, 4]; RM(5,6) = [64, 63, 2]; RM(6,6) = [64, 64, 1]` |
| 430 | `a1105378` | `Row` | `m = 7` | `RM(0,7) = [128, 1, 128]; RM(1,7) = [128, 8, 64]; RM(2,7) = [128, 29, 32]; RM(3,7) = [128, 64, 16]; RM(4,7) = [128, 99, 8]; RM(5,7) = [128, 120, 4]; RM(6,7) = [128, 127, 2]; RM(7,7) = [128, 128, 1]` |


#### P06.C03 Minimum-Weight Codeword Counts of Reed-Muller Codes  (leaves 431..440, 10 leaves)

| ord | key | kind | expression | number of codewords of minimum weight 2**(m-r), formula 2**r*prod_(i=0..m-r-1)(2**(m-i)-1)/(2**(m-r-i)-1) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 431 | `accc6ab9` | `Row` | `RM(1,3)` | `14 codewords of weight 4` |
| 432 | `2cc06846` | `Row` | `RM(1,4)` | `30 codewords of weight 8` |
| 433 | `c8bd8c43` | `Row` | `RM(1,5)` | `62 codewords of weight 16` |
| 434 | `48c51188` | `Row` | `RM(1,6)` | `126 codewords of weight 32` |
| 435 | `87675e45` | `Row` | `RM(2,4)` | `140 codewords of weight 4` |
| 436 | `fb6a5378` | `Row` | `RM(2,5)` | `620 codewords of weight 8` |
| 437 | `7b62ce33` | `Row` | `RM(2,6)` | `2604 codewords of weight 16` |
| 438 | `8bb690a6` | `Row` | `RM(3,6)` | `11160 codewords of weight 8` |
| 439 | `b3b90e35` | `Row` | `RM(3,5)` | `1240 codewords of weight 4` |
| 440 | `27bc0368` | `Row` | `RM(3,4)` | `120 codewords of weight 2` |


#### P06.C04 Weight Enumerators Verified by Enumeration  (leaves 441..454, 14 leaves)

| ord | key | kind | expression | weight distribution (weight: number of codewords) |
|---:|:---|:---|:---|:---|
| | | | **First-order codes RM(1,m)** | |
| 441 | `ee1f8d82` | `Row` | `RM(1,m), general m` | `1 at weight 0, 2**(m+1) - 2 at weight 2**(m-1), 1 at weight 2**m` |
| 442 | `78201576` | `Row` | `RM(1,2) = [4,3,2]` | `0: 1, 2: 6, 4: 1` |
| 443 | `18665a1e` | `Row` | `RM(1,3) = [8,4,4]` | `0: 1, 4: 14, 8: 1` |
| 444 | `9fe950dd` | `Row` | `RM(1,4) = [16,5,8]` | `0: 1, 8: 30, 16: 1` |
| 445 | `40041a5a` | `Row` | `RM(1,5) = [32,6,16]` | `0: 1, 16: 62, 32: 1 (OEIS A110823)` |
| 446 | `47531a81` | `Row` | `RM(1,6) and RM(1,7)` | `1, 126, 1 and 1, 254, 1 (OEIS A110825 and A110827)` |
| | | | **Second-order and higher codes** | |
| 447 | `860f6ae8` | `Row` | `RM(2,3) = [8,7,2]` | `0: 1, 2: 28, 4: 70, 6: 28, 8: 1 (OEIS A110829)` |
| 448 | `b867c2cf` | `Row` | `RM(2,4) = [16,11,4]` | `0: 1, 4: 140, 6: 448, 8: 870, 10: 448, 12: 140, 16: 1` |
| 449 | `6c6ff2db` | `Row` | `RM(2,5) = [32,16,8]` | `0: 1, 8: 620, 12: 13888, 16: 36518, 20: 13888, 24: 620, 32: 1` |
| 450 | `72a3b150` | `Row` | `RM(3,4) = [16,15,2]` | `0: 1, 2: 120, 4: 1820, 6: 8008, 8: 12870, 10: 8008, 12: 1820, 14: 120, 16: 1 (OEIS A110839)` |
| 451 | `a9555c48` | `Row` | `RM(m-1,m), general m` | `C(2**m, w) codewords of each even weight w (all even-weight words)` |
| 452 | `95cd445d` | `Row` | `RM(0,4) = [16,1,16]` | `0: 1, 16: 1` |
| | | | **Remarks on enumerators** | |
| 453 | `1b2f8433` | `Row` | `Symmetry` | `weights w and 2**m - w occur equally often in RM(r,m), r < m, since the all-ones word is a codeword` |
| 454 | `70a5045e` | `Row` | `Divisibility` | `all weights of RM(r,m), r >= 1, are divisible by 2**(ceil(m/r) - 1) (McEliece; for RM(2,4) all weights are even, consistent with the table)` |


#### P06.C05 WHT Decoding of the First-Order Code  (leaves 455..464, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 455 | `cb2ad129` | `Rule` | `Fast Hadamard decoding of RM(1,m)` | `receive r in {+1,-1}**N (N = 2**m), compute X = H_N*r by the FWHT, choose a* = argmax_a \|X[a]\|, decode to the affine function a*.x + c with c = 0 if X[a*] > 0 and c = 1 otherwise` |
| 456 | `e6acedc8` | `Rule` | `Why it is maximum likelihood` | `X[a] = N - 2*d(r, a.x) is the correlation of r with the codeword a.x, so the largest \|X[a]\| selects the nearest codeword or its complement; the rule is ML over the AWGN channel when r holds soft values` |
| 457 | `861de20b` | `Rule` | `Cost of WHT decoding` | `N*log2(N) = m*2**m additions against 2*N**2 operations for correlating with all 2N codewords` |
| 458 | `23f299c3` | `Rule` | `Error-correcting radius of RM(1,m)` | `minimum distance 2**(m-1) gives t = 2**(m-2) - 1 correctable errors; the WHT decoder corrects every pattern of at most t errors (exhaustively verified for m = 3 and m = 4 over 54 and 7667 test patterns)` |
| 459 | `203d5afe` | `Rule` | `Failure at N/4 errors` | `with N/4 errors on the zero word the largest correlation magnitude occurs at multiple a (ties), so decoding is ambiguous (verified for m = 3 and 4)` |
| 460 | `8a4c6111` | `Rule` | `Green machine` | `the Hadamard-transform decoder for RM(1,5) = [32,6,16] was implemented in hardware as a fast transform; used for Mariner-class deep-space links (from memory, not machine-checked)` |
| 461 | `2f62c183` | `Rule` | `Covering radius of RM(1,m): equals the maximal nonlinearity of m-variable Boolean functions; m = 2` | `1, m = 3 -> 2, m = 4 -> 6 (all verified by exhaustive search over all functions)` |
| 462 | `f1b3243d` | `Rule` | `Covering radius for larger m` | `12 for m = 5 (Berlekamp and Welch 1972), 28 for m = 6 and 120 for m = 8 (bent functions give 2**(m-1) - 2**(m/2-1) for even m), 56 for m = 7 (Hou 1996); from memory` |
| 463 | `7b62c05e` | `Rule` | `Covering radius beyond the quadratic bound` | `for odd m >= 15 the value exceeds 2**(m-1) - 2**((m-1)/2) (Patterson and Wiedemann 1983, 16276 for m = 15, 2**14 - 2**7 + 20); from memory` |
| 464 | `c3970fce` | `Rule` | `Deep holes` | `the farthest words from RM(1,m) for even m are exactly the bent functions` |


#### P06.C06 Hadamard Code and Walsh Code  (leaves 465..473, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 465 | `c965bd05` | `Rule` | `Hadamard (Walsh-Hadamard) code` | `encode x in GF(2)**k as the 2**k bits (x.y) for all y in GF(2)**k; parameters [2**k, k, 2**(k-1)] and rate k/2**k` |
| 466 | `057898a1` | `Rule` | `Hadamard code weights` | `every nonzero codeword has weight exactly 2**(k-1) (Wikipedia); the relative distance is 1/2` |
| 467 | `bc7655dc` | `Rule` | `Augmented Hadamard code` | `add the constant-1 word to get [2**k, k+1, 2**(k-1)], which equals RM(1,k) of length 2**k` |
| 468 | `47c8bbb7` | `Rule` | `Local decodability` | `given a word at distance delta < 1/4 from the codeword of x, each bit x.e_i is recovered with two queries and success probability at least 1 - 2*delta (the queries y and y XOR e_i)` |
| 469 | `ba3531e3` | `Rule` | `BLR linearity test: pick x, y uniformly and test f(x) + f(y) = f(x XOR y); acceptance probability is 1/2 + 1/2*sum_S f_hat(S)**3 for f: GF(2)**n` | `{+-1} (verified exactly at n = 4)` |
| 470 | `92e5af01` | `Rule` | `BLR soundness` | `acceptance <= 1/2 + 1/2*max_S f_hat(S) = 1 - delta where delta is the distance to the nearest linear function, so the rejection probability is at least delta` |
| 471 | `622e130e` | `Rule` | `Goldreich-Levin list decoding` | `the number of messages whose Hadamard codeword agrees with a given word in at least a fraction 1/2 + eps of positions is at most 1/(4*eps**2) (Parseval applied to \|f_hat(S)\| >= 2*eps)` |
| 472 | `5228761f` | `Rule` | `Plotkin bound met by Hadamard matrices` | `for n = 2d the bound A(n,d) <= 4d, i.e. 2n codewords, is attained iff a Hadamard matrix of order n exists (Levenshtein); the rows and complements of H_12 give 24 words of length 12 with minimum distance 6 (verified)` |
| 473 | `bf3568b2` | `Rule` | `Codes from normalised Hadamard matrices of order 4t` | `a (4t-1, 4t, 2t) code (rows with the first column deleted), a (4t-2, 2t, 2t) code (shortened) and the (4t, 8t, 2t) code (rows and complements)` |


#### P06.C07 Golay Complementary Pairs  (leaves 474..483, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 474 | `e064570f` | `Rule` | `Golay complementary pair` | `binary sequences a, b of length n with aperiodic autocorrelation sums C_a(s) + C_b(s) = 0 for all s = 1..n-1, C_a(s) = sum_(i=0..n-1-s) a_i*a_(i+s)` |
| 475 | `3782ce78` | `Rule` | `Golay pair spectrum` | `\|A(w)\|**2 + \|B(w)\|**2 = 2n for all w, hence each \|A(w)\|**2 <= 2n (from the autocorrelation condition)` |
| 476 | `8abc99cd` | `Rule` | `Golay concatenation` | `if (a,b) is a Golay pair then (a\|b, a\|-b) is a Golay pair of double length (Rudin-Shapiro recursion)` |
| 477 | `216c7355` | `Rule` | `Golay pair counts by brute force` | `the numbers of ordered pairs of lengths 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 are 4, 8, 0, 32, 0, 0, 0, 192, 0, 128` |
| 478 | `9a4501e4` | `Rule` | `Golay lengths` | `pairs exist for n = 2**a*10**b*26**c (a, b, c >= 0) and for no other n <= 105; the smallest open length is 106 (arXiv 2610.27175 Table 3)` |
| 479 | `e17df929` | `Rule` | `Davis-Jedwab construction` | `for a permutation pi of {1..m}, a(x) = (-1)**(sum_(i=1..m-1) x_(pi(i))*x_(pi(i+1))) and b(x) = a(x)*(-1)**(x_(pi(1))) form a Golay pair of length 2**m (verified for all permutations of m = 2, 3 and the first 20 of m = 4, 5)` |
| 480 | `b77e2b42` | `Rule` | `Golay and Reed-Muller` | `Golay sequences lie in cosets of RM(1,m) inside RM(2,m); the Davis-Jedwab pairs have peak-to-mean envelope power ratio at most 2` |
| 481 | `eefef534` | `Rule` | `PMEPR of Golay sequences` | `the maximum of \|A(e**(i*theta))\|**2/n over theta is at most 2 (a consequence of the sum rule); the sampled maximum for the identity-permutation pair at m = 5 is 2.0 to printed precision` |
| 482 | `b5ad28ab` | `Rule` | `Complex Golay pairs (arXiv 2610.27175 Table 3)` | `lengths 1, 3, 5, 11, 13 and every even length up to 26 except 14; the smallest open length is 29` |
| 483 | `f65bfd35` | `Rule` | `Golay pairs and Hadamard matrices` | `Golay pairs of length g feed T-sequences of length g and 2g+1, which enter the Cooper-Wallis construction of Hadamard matrices` |


#### P06.C08 Barker Sequences  (leaves 484..488, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 484 | `05d8b65d` | `Rule` | `Barker sequence` | `a binary sequence of length n with all aperiodic autocorrelation sidelobes in {-1,0,1}` |
| 485 | `5d54a3fe` | `Rule` | `Known Barker lengths` | `2, 3, 4, 5, 7, 11, 13; an exhaustive search over all binary sequences of length 2..22 finds Barker sequences only at these lengths (verified), with 2, 2, 4, 2, 2, 2, 2 sequences with first element +1` |
| 486 | `ff11ec50` | `Rule` | `Barker 13` | `(1,1,1,1,1,-1,-1,1,1,-1,1,-1,1) has peak sidelobe 1 (verified)` |
| 487 | `0111ef76` | `Rule` | `Barker 11` | `(1,1,1,-1,-1,-1,1,-1,-1,1,-1) and Barker 7: (1,1,1,-1,-1,1,-1) (verified)` |
| 488 | `ac382511` | `Rule` | `Barker nonexistence results` | `no Barker sequence of odd length n > 13 exists (Turyn), and an even length n > 4 would have to be of the form 4u**2 (Turyn and Storer); from memory, not machine-checked beyond n = 22` |


#### P06.C09 Walsh Codes in CDMA  (leaves 489..493, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 489 | `28bd54f3` | `Rule` | `Walsh-code spreading` | `user u transmits bit b_u in {+-1} as b_u times row u of H_N; the synchronous sum is despread exactly by correlating with row u and dividing by N (verified for N = 8)` |
| 490 | `cef8da26` | `Rule` | `Orthogonality limits` | `orthogonality of Walsh codes holds only at zero relative delay; with asynchronous users or multipath the cross-correlations of Walsh codes are large and scrambling sequences are added` |
| 491 | `7106e509` | `Rule` | `OVSF channelisation` | `the variable spreading factor tree uses c_(2N,2k) = (c, c) and c_(2N,2k+1) = (c, -c); a code is usable only if none of its ancestors or descendants is in use (leaves equal Paley-ordered Walsh matrix, see the ordering part)` |
| 492 | `c286e8e5` | `Rule` | `Spreading gain` | `using N-chip Walsh codes gives processing gain N = 10*log10(N) dB; N = 64 gives about 18.06 dB` |
| 493 | `df5b89ba` | `Rule` | `Walsh and Gold/Kasami` | `Walsh codes give perfect orthogonality but poor asynchronous correlation; bent-function based sequences have cross-correlation properties rivalling Gold and Kasami codes (Wikipedia, bent function)` |


### Part P07 — PART 7 BOOLEAN FUNCTION SPECTRA: WALSH SPECTRUM, NONLINEARITY, BENT, PLATEAUED AND RESILIENT FUNCTIONS  (leaves 494..620)


#### P07.C01 Walsh Spectrum and Parseval  (leaves 494..512, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 494 | `1045d58f` | `Rule` | `Boolean function: f: GF(2)**n` | `GF(2), given by its truth table of length N = 2**n; there are 2**(2**n) of them (2, 4, 16, 256, 65536, 4294967296 for n = 0..5)` |
| 495 | `6002688b` | `Rule` | `Walsh transform (Walsh spectrum)` | `W_f(a) = sum_(x in GF(2)**n) (-1)**(f(x) + a.x) = WHT of the sign vector (-1)**f; it takes integer values in [-2**n, 2**n]` |
| 496 | `f7804562` | `Rule` | `Spectrum as a distance` | `W_f(a) = 2**n - 2*d(f, l_a) with l_a(x) = a.x and d the Hamming distance; equivalently W_f(a) = \|S_0(a)\| - \|S_1(a)\| with S_0(a) = {x : f(x) = a.x}` |
| 497 | `2195f68d` | `Rule` | `Extreme values` | `W_f(a) = +2**n iff f = a.x (linear) and -2**n iff f = a.x + 1 (affine complement)` |
| 498 | `b40336d6` | `Rule` | `Fourier-Walsh coefficient` | `f_hat(a) = W_f(a)/2**n are the coefficients of the +-1 valued function (-1)**f in the character basis; f_hat(0) = 1 - 2*wt(f)/2**n = E[(-1)**f]` |
| 499 | `549309f2` | `Rule` | `Balancedness` | `f is balanced (weight 2**(n-1)) iff W_f(0) = 0` |
| 500 | `0b2bcdff` | `Rule` | `Weight from the spectrum` | `wt(f) = 2**(n-1) - W_f(0)/2` |
| 501 | `1e541631` | `Rule` | `Balanced function counts` | `the number of balanced functions is C(2**n, 2**(n-1)) = 2, 6, 70, 12870, 601080390 for n = 1..5, and the number with weight w is C(2**n, w)` |
| 502 | `9f75a4eb` | `Rule` | `Junta spectra` | `a function depending on k of its n variables has Walsh support inside the 2**k subsets of those variables and real degree at most k, so its coefficients are multiples of 2**(1-k)` |
| 503 | `67b59c83` | `Rule` | `Parseval for Boolean functions` | `sum_a W_f(a)**2 = 2**(2n) (verified for all functions of n = 2, 3, 4)` |
| 504 | `7c7d1922` | `Rule` | `Fourth-moment identity` | `sum_a W_f(a)**4 = 2**n * sum_b r_f(b)**2 with r_f the autocorrelation; equivalently sum_b r_f(b)**2 = 2**(-n)*sum_a W_f(a)**4 (verified)` |
| 505 | `4b99f5e2` | `Rule` | `Inversion` | `(-1)**f(x) = 2**(-n)*sum_a W_f(a)*(-1)**(a.x)` |
| 506 | `eddac855` | `Rule` | `Maximum spectral amplitude lower bound` | `from Parseval, max_a \|W_f(a)\| >= 2**(n/2) with equality iff \|W_f(a)\| = 2**(n/2) for all a (bent functions)` |
| 507 | `a4dfd12a` | `Rule` | `Matrix form` | `the spectrum is W = H_N*(-1)**f with H_N the natural-ordered Walsh matrix (Wikipedia, bent function)` |
| 508 | `69b53f67` | `Rule` | `Truth table, spectrum and transform pairs` | `the Walsh transform of a +-1 vector of length N costs N*log2(N) additions and integer arithmetic (the fast WHT)` |
| 509 | `f538a580` | `Rule` | `Parity of spectrum values` | `W_f(a) = 2**n - 2*d(f, l_a) is even; its residue modulo 4 equals 2**n - 2*wt(f + l_a) mod 4` |
| 510 | `b868e3a1` | `Rule` | `McEliece divisibility` | `if f has algebraic degree d >= 1 then every W_f(a) is divisible by 2**(ceil(n/d)); verified for all functions of n = 2, 3, 4 (a Boolean function of degree d is a codeword of RM(d,n))` |
| 511 | `780122b4` | `Rule` | `Granularity of Fourier coefficients` | `if the real (character) degree of a +-1 valued function is d then every Fourier coefficient is an integer multiple of 2**(1-d); verified on a sample of n = 4 functions` |
| 512 | `1607720f` | `Rule` | `Real versus GF(2) degree` | `the GF(2) degree of f never exceeds its real Fourier degree; parity has GF(2) degree 1 and real degree n, the AND function has GF(2) degree n and real degree n` |


#### P07.C02 Nonlinearity distribution table (exhaustive over all functions)  (leaves 513..518, 6 leaves)

| ord | key | kind | expression | number of Boolean functions of each nonlinearity nl (0 = affine) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 513 | `5ae6fae2` | `Row` | `n = 2` | `nl 0: 8, nl 1: 8 (total 16)` |
| 514 | `5be6fc75` | `Row` | `n = 3` | `nl 0: 16, nl 1: 128, nl 2: 112 (total 256)` |
| 515 | `54e6f170` | `Row` | `n = 4` | `nl 0: 32, nl 1: 512, nl 2: 3840, nl 3: 17920, nl 4: 28000, nl 5: 14336, nl 6: 896 (total 65536)` |
| | | | **Balanced functions** | |
| 516 | `79339486` | `Row` | `n = 2 balanced` | `6 functions, all affine (nl 0)` |
| 517 | `b955960d` | `Row` | `n = 3 balanced` | `70 = C(8,4) functions: nl 0: 14, nl 2: 56` |
| 518 | `2ad4ecb0` | `Row` | `n = 4 balanced` | `12870 = C(16,8) functions: nl 0: 30, nl 2: 1920, nl 4: 10920 (maximum nonlinearity of a balanced function of 4 variables is 4)` |


#### P07.C03 Distinct spectrum types and degrees  (leaves 519..529, 11 leaves)

| ord | key | kind | expression | counts verified by exhaustive enumeration |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 519 | `4a3d99ed` | `Row` | `distinct absolute spectra (sorted multisets of \|W_f\|)` | `2 for n = 2, 3 for n = 3, 8 for n = 4` |
| 520 | `6695fee5` | `Row` | `degree distribution for n = 4` | `degree -1 (zero function): 1, degree 0: 1, degree 1: 30, degree 2: 2016, degree 3: 30720, degree 4: 32768` |
| 521 | `35a2b44b` | `Row` | `functions of degree at most d` | `2**(sum_(i<=d) C(n,i)); for n = 4: 2**11 = 2048 (d = 2) and 2**15 = 32768 (d = 3), matching the table` |
| 522 | `c6e302bb` | `Row` | `plateaued amplitudes, n = 2` | `amplitude 2 (bent): 8 functions, amplitude 4 (affine): 8` |
| 523 | `c5e30128` | `Row` | `plateaued amplitudes, n = 3` | `amplitude 4: 112, amplitude 8 (affine): 16` |
| 524 | `cce30c2d` | `Row` | `plateaued amplitudes, n = 4` | `amplitude 4 (bent): 896, amplitude 8: 1120, amplitude 16 (affine): 32` |
| 525 | `4e51aa72` | `Row` | `correlation-immunity order, n = 3` | `CI order 0: 238, 1: 14, 2: 2, 3: 2 (the last two are the constants and the parity classes as stated)` |
| 526 | `4951a293` | `Row` | `correlation-immunity order, n = 4` | `CI order 0: 64888, 1: 636, 2: 8, 3: 2, 4: 2` |
| 527 | `f3d6a6df` | `Row` | `resilience order of balanced functions, n = 2` | `order 0: 4, order 1: 2` |
| 528 | `f2d6a54c` | `Row` | `resilience order of balanced functions, n = 3` | `order 0: 62, order 1: 6, order 2: 2` |
| 529 | `f1d6a3b9` | `Row` | `resilience order of balanced functions, n = 4` | `order 0: 12648, order 1: 212, order 2: 8, order 3: 2` |


#### P07.C04 Nonlinearity  (leaves 530..537, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 530 | `8bc25463` | `Rule` | `Nonlinearity` | `nl(f) = min over affine functions g of d(f, g) = 2**(n-1) - (1/2)*max_a \|W_f(a)\|` |
| 531 | `98a04859` | `Rule` | `Nonlinearity bound` | `nl(f) <= 2**(n-1) - 2**(n/2 - 1) for every f, from the Parseval lower bound on the maximal spectral amplitude` |
| 532 | `1490782f` | `Rule` | `Nonlinearity for odd n` | `2**(n/2) is not an integer so no bent function exists and the bound is not attained; the maximum is 2 for n = 3 (verified) and 2**(n-1) - 2**((n-1)/2) for n = 5 and 7 (12 and 56, attained by quadratic functions, from memory), and it exceeds that value for n >= 15 (Patterson-Wiedemann 1983, 16276 for n = 15, from memory)` |
| 533 | `786dd55a` | `Rule` | `Covering radius connection` | `the covering radius of RM(1,n) equals the maximal nonlinearity over n-variable functions` |
| 534 | `ed8b9047` | `Rule` | `Linear approximation` | `a function with nonlinearity nl agrees with some affine function on at least 2**n - nl points, i.e. the best linear correlation is 1 - 2*nl/2**n (resistance to linear cryptanalysis requires large nl)` |
| 535 | `cb0ff16a` | `Rule` | `Maximum nonlinearity for n <= 4: 0, 1, 2, 6 for n = 1..4 (exhaustive): n = 1` | `0, n = 2 -> 1, n = 3 -> 2, n = 4 -> 6` |
| 536 | `3f1b59f2` | `Rule` | `Nine variables` | `functions with nonlinearity 241 > 240 = 2**8 - 2**4 for n = 9 are known from rotation-symmetric searches (Kavut, Maitra, Yucel; from memory)` |
| 537 | `4d85708d` | `Rule` | `Invariance of nonlinearity: nl is invariant under affine transformations of the input x` | `A*x + b and under adding affine functions` |


#### P07.C05 Bent Functions  (leaves 538..567, 30 leaves)

*Source note*: More than 25 generalisations of bent functions are described in Tokareva's 2015 monograph (Wikipedia)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 538 | `b1bc8f48` | `Rule` | `Bent function: f: GF(2)**n` | `GF(2) whose Walsh transform has constant absolute value \|W_f(a)\| = 2**(n/2) for all a (Rothaus, defined in the 1960s, published in 1976; Eliseev and Stepchenkov studied them in the USSR in 1962 as minimal functions)` |
| 539 | `1db47bc7` | `Rule` | `Bent functions exist only for even n` | `Rothaus proved that the constant modulus 2**(n/2) forces n even` |
| 540 | `d80ecf62` | `Rule` | `Bent flat spectrum` | `W_f(a) = 2**(n/2)*(-1)**(g(a)) for a unique Boolean function g, the dual g = f~, which is again bent with dual f` |
| 541 | `1162c902` | `Rule` | `Bent weight` | `wt(f) = 2**(n-1) +- 2**(n/2 - 1); a bent function is therefore never balanced` |
| 542 | `aa8cdcdc` | `Rule` | `Bent nonlinearity` | `nl(f) = 2**(n-1) - 2**(n/2 - 1), the maximum possible (6 for n = 4, 28 for n = 6, 120 for n = 8)` |
| 543 | `f28ee083` | `Rule` | `Bent degree bound (Rothaus)` | `algebraic degree at most n/2 for n >= 4` |
| 544 | `027ca9f8` | `Rule` | `Perfect nonlinearity` | `f is bent iff f(x) + f(x + a) is balanced for every a != 0, i.e. iff the autocorrelation r_f(a) = 0 for all a != 0 (the derivative characterisation)` |
| 545 | `63f75eb0` | `Rule` | `Hadamard matrix from a bent function` | `for bent f on GF(2)**(2m) the matrix ((-1)**f(x+y)) is a Hadamard matrix and the support of f (or its complement) is a Hadamard difference set` |
| 546 | `b780ff70` | `Rule` | `Simplest bent functions` | `x_1*x_2 on 2 variables (weights 1 or 3, nl 1) and x_1*x_2 + x_3*x_4 on 4 variables (weight 6, nl 6, verified); in general f(x,y) = x.y over GF(2)**m x GF(2)**m is bent` |
| 547 | `01884124` | `Rule` | `Direct sum rule for bent functions` | `f(x) + g(y) on disjoint variables is bent iff f and g are both bent, because the spectrum factorises as W_f(a)*W_g(b)` |
| 548 | `3ec7340b` | `Rule` | `Counts of bent functions (OEIS A004491, 2n variables)` | `2 for 0 variables, 8 for n = 2, 896 for n = 4, 5425430528 for n = 6, 99270589265934370305785861242880 for n = 8` |
| 549 | `331c5819` | `Rule` | `Brute-force counts` | `exhaustive enumeration gives 8 bent functions of 2 variables and 896 of 4 variables, all of algebraic degree exactly 2 (so every bent function of at most 4 variables is quadratic)` |
| 550 | `ef9f3980` | `Rule` | `Bent fraction` | `896/65536 = 7/512 of the functions of 4 variables are bent (about 1.37 percent), and 5425430528/2**64 is about 2.9e-10 for 6 variables` |
| 551 | `95780963` | `Rule` | `Quadratic bent functions` | `a quadratic form sum_(i<j) a_ij*x_i*x_j is bent iff its alternating matrix is nonsingular; the number of nonsingular alternating matrices of order 2m over GF(2) is 2**(m(m-1))*prod_(i=1..m)(2**(2i-1) - 1) (1, 28, 13888 for m = 1, 2, 3)` |
| 552 | `2f5f3d43` | `Rule` | `Count of quadratic bent functions` | `multiplying by the 2**(n+1) affine functions gives 8, 896, 1777664 quadratic bent functions for n = 2, 4, 6 (the n = 6 value verified by enumerating all 2**15 alternating matrices, 13888 of rank 6)` |
| 553 | `ea4120f6` | `Rule` | `Quadratic bent test` | `for 20 random quadratic forms at n = 6, bent holds exactly when the alternating matrix has full rank (verified)` |
| 554 | `fc671e92` | `Rule` | `Maiorana-McFarland class` | `f(x,y) = x.pi(y) + g(y) with x, y in GF(2)**(n/2), pi a permutation of GF(2)**(n/2) and g arbitrary is bent; verified for ten random pairs at n = 6 (degree at most 3)` |
| 555 | `0c52f941` | `Rule` | `Size of the Maiorana-McFarland class` | `(2**(n/2))!*2**(2**(n/2)) functions, each pair (pi, g) giving a distinct function (384 distinct bent functions for n = 4 verified by enumeration, 10321920 for n = 6)` |
| 556 | `2855c148` | `Rule` | `Dillon partial spreads` | `if the support of f is the union of 2**(n/2 - 1) of the pairwise trivially intersecting n/2-dimensional subspaces of a spread (with 0 removed, class PS-minus) or of 2**(n/2 - 1) + 1 of them (with 0 kept, class PS-plus) then f is bent, with weight 2**(n-1) - 2**(n/2-1) or 2**(n-1) + 2**(n/2-1) (Dillon 1974; from memory)` |
| 557 | `2b3fe82b` | `Rule` | `Monomial bent functions` | `bent functions of the form Tr(a*x**d) exist for Gold, Dillon, Kasami, Canteaut-Leander and Canteaut-Charpin-Kuyreghyan exponents, and Niho bent functions form a further algebraic family (Wikipedia, bent function)` |
| 558 | `5be276ca` | `Rule` | `Dual of a bent function` | `dual of dual equals f (verified for a random Maiorana-McFarland bent function at n = 6, with weight 28 in {28, 36})` |
| 559 | `f279004d` | `Rule` | `Self-dual and anti-self-dual bent functions` | `f~ = f and f~ = f + 1; for x_1*x_2 + x_3*x_4 the dual equals the function itself` |
| 560 | `10ac6266` | `Rule` | `Rothaus recursive construction` | `from bent f1, f2, f3 on GF(2)**n with f1 + f2 + f3 also bent, g(x,y1,y2) = f1*f2 + f1*f3 + f2*f3 + (f1+f2)*y1 + (f1+f3)*y2 + y1*y2 is bent on n+2 variables (verified for 200 random admissible triples of 4-variable bent functions)` |
| 561 | `dad0a755` | `Rule` | `Bent function applications` | `sequences based on bent functions have cross-correlation and autocorrelation properties rivalling Gold and Kasami codes for CDMA (1982); by 1988 Forre used the Walsh transform to show strict avalanche criterion for candidates; CAST-128 and CAST-256 S-boxes use bent functions in their design procedure and HAVAL builds Boolean functions from representatives of equivalence classes (Wikipedia)` |
| 562 | `bcfd237b` | `Rule` | `Bent functions are unusable alone` | `since they are not balanced an invertible S-box cannot be built directly from bent components (Wikipedia)` |
| 563 | `797ffbfe` | `Rule` | `Generalised bent functions: mod-m type f: Z_m**n` | `Z_m with \|sum_x exp(2*pi*i*(f(x) - a.x)/m)\| = m**(n/2) for all a; perfectly nonlinear functions Z_m**n -> Z_m are generalised bent and the converse holds for prime m` |
| 564 | `e44c4c06` | `Rule` | `Semi-bent functions` | `for odd n, Walsh values in {0, +-2**((n+1)/2)}; they are the odd-n analogues of bent functions and some are balanced` |
| 565 | `2750ebe3` | `Rule` | `Partially bent functions` | `functions whose derivatives are either balanced or constant (linear structure space); they form a class between affine/bent and plateaued functions` |
| 566 | `15e71f6c` | `Rule` | `Hyper-bent functions` | `bent functions whose distance to all bijective monomial functions Tr(a*x**i) is maximal, giving resistance to interpolation attacks` |
| 567 | `2bf3fd9e` | `Rule` | `Almost bent and APN` | `vectorial functions with the flattest possible Walsh spectra for odd n (AB) and with differential uniformity 2 (APN) play the role of bent functions in the vectorial setting` |


#### P07.C06 Plateaued Functions  (leaves 568..574, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 568 | `6cdf5988` | `Rule` | `Plateaued function` | `a Boolean function whose Walsh spectrum takes only the values 0 and +-2**((n+s)/2) for some s >= 0 (s = 0 gives bent; the amplitude is 2**((n+s)/2))` |
| 569 | `2469d72f` | `Rule` | `Plateaued parameter` | `s has the same parity as n, and Parseval forces exactly 2**(n-s) nonzero Walsh coefficients` |
| 570 | `9e027842` | `Rule` | `Affine functions are plateaued` | `s = n, one nonzero coefficient of size 2**n` |
| 571 | `d940d9ad` | `Rule` | `Semi-bent` | `for n even, s = 2 (amplitude 2**((n+2)/2)); for n odd, s = 1 (amplitude 2**((n+1)/2)), so the Walsh values lie in {0, +-2**((n+1)/2)}` |
| 572 | `c9e20c50` | `Rule` | `Plateaued counts by enumeration` | `n = 3 has 112 plateaued functions with amplitude 4 (s = 1) and 16 affine; n = 4 has 896 bent, 1120 with amplitude 8 (s = 2) and 32 affine` |
| 573 | `db39336a` | `Rule` | `Nonlinearity of plateaued functions` | `nl = 2**(n-1) - 2**((n+s)/2 - 1)` |
| 574 | `9b5abfa3` | `Rule` | `Gold function plateau` | `the component functions Tr(b*x**3) of the cube map on GF(2**n), n odd, are plateaued with spectrum {0, +-2**((n+1)/2)} (verified for n = 5: the spectra are exactly {0, 8})` |


#### P07.C07 Correlation Immunity and Resilience  (leaves 575..582, 8 leaves)

*Source note*: Constant functions are correlation immune of every order up to n and not balanced; the parity function and its complement are the only balanced functions with CI order n-1

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 575 | `3be53f07` | `Rule` | `Correlation immunity of order m` | `a Boolean function f is m-th order correlation immune if the output is statistically independent of any m input variables, i.e. f(X) is independent of every m-subset of the coordinates of a uniformly random X (Siegenthaler 1984)` |
| 576 | `ea9f49ab` | `Rule` | `Xiao-Massey characterisation` | `f is correlation immune of order m iff W_f(a) = 0 for all a with 1 <= wt(a) <= m` |
| 577 | `1524000d` | `Rule` | `Resilient functions` | `an m-resilient function is balanced and m-th order correlation immune; equivalently W_f(a) = 0 for all a with 0 <= wt(a) <= m` |
| 578 | `b598a65c` | `Rule` | `Siegenthaler bound` | `the algebraic degree of an m-th order correlation-immune function satisfies deg <= n - m; for an m-resilient function with m < n - 1, deg <= n - m - 1; verified for all functions of n <= 4` |
| 579 | `e8d278fc` | `Rule` | `Parity function` | `x_1 + ... + x_n is (n-1)-resilient, and parity and its complement are the only (n-1)-resilient functions (verified for n = 3, 4)` |
| 580 | `5c673a99` | `Rule` | `Sarkar-Maitra divisibility` | `if f is m-resilient with m <= n - 2 then every W_f(a) is divisible by 2**(m+2) (verified for all functions of n = 3 and 4); the parity function with m = n - 1 is the exception` |
| 581 | `2776a6e7` | `Rule` | `Correlation-immune counts` | `the exact counts of functions by CI order and resilience order for n = 2, 3, 4 are in the distribution table above` |
| 582 | `e860bcb6` | `Rule` | `k-wise independence of RM duals` | `the uniform distribution on a linear code is t-wise independent iff its dual distance exceeds t; RM(1,4) has dual distance 4 (its dual is RM(2,4)) and is 3-wise independent but not 4-wise independent (verified)` |


#### P07.C08 Algebraic Normal Form and the Moebius Transform  (leaves 583..592, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 583 | `a1402532` | `Rule` | `Algebraic normal form` | `every f has a unique expansion f(x) = XOR over u in GF(2)**n of a_u * prod_(i in supp u) x_i; the coefficient vector a is the ANF` |
| 584 | `7ac60be7` | `Rule` | `Moebius transform` | `a_u = XOR over x <= u of f(x) (sum over subsets of supp u); the transform matrix is the n-fold Kronecker power of [[1,0],[1,1]] over GF(2)` |
| 585 | `1c1cfd21` | `Rule` | `Moebius transform is an involution` | `applying it twice returns the truth table (verified on random 64-bit tables)` |
| 586 | `d93166be` | `Rule` | `Fast Moebius transform: n stages of XOR butterflies (a[j + h] ^= a[j]), n*2**(n-1) XOR operations, the GF(2) analogue of the FWHT with the butterfly (a,b)` | `(a, a+b) replacing (a,b) -> (a+b, a-b)` |
| 587 | `23190137` | `Rule` | `Algebraic degree` | `deg f = max wt(u) over u with a_u = 1; the zero function has degree -inf (taken as -1 here), constants have degree 0` |
| 588 | `bae7899a` | `Rule` | `Degree and weight` | `f has even weight iff its ANF has no x_1...x_n term, i.e. iff deg f <= n - 1; every balanced function (n >= 2) has degree at most n - 1` |
| 589 | `9eb06fb0` | `Rule` | `Reed-Muller view` | `the set of functions of degree at most r is RM(r,n); the Moebius transform converts the truth table (codeword) into the polynomial coefficients` |
| 590 | `213a7eee` | `Rule` | `WHT versus Moebius` | `both are Kronecker powers of 2 x 2 butterflies, over Z with H_2 for the WHT and over GF(2) with [[1,0],[1,1]] for the Moebius transform; H_2 mod 2 is the all-ones matrix, so the WHT mod 2 is not the Moebius transform` |
| 591 | `40533023` | `Rule` | `Walsh spectrum and ANF relation` | `there is no linear map between W_f and the ANF; the spectrum gives weights and correlations while the ANF gives degree and algebraic structure (deg f <= n/2 for bent f)` |
| 592 | `47693a40` | `Rule` | `Truth table of x_1*x_2 + x_3*x_4 (x_1 least significant bit of the index)` | `0,0,0,1,0,0,0,1,0,0,0,1,1,1,1,0, the 4-variable bent function with weight 6` |


#### P07.C09 Autocorrelation and Wiener-Khinchin  (leaves 593..601, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 593 | `b4deb00e` | `Rule` | `Autocorrelation` | `r_f(a) = sum_x (-1)**(f(x) + f(x + a)); r_f(0) = 2**n` |
| 594 | `1a1fb2da` | `Rule` | `Wiener-Khinchin relation for Boolean functions` | `W_f(w)**2 = sum_a r_f(a)*(-1)**(a.w), i.e. the WHT of the autocorrelation is the squared spectrum (verified for all functions of n = 2, 3 and a sample at n = 4)` |
| 595 | `1dffbee6` | `Rule` | `Autocorrelation at zero shift of the spectrum` | `sum_a r_f(a) = W_f(0)**2 (verified)` |
| 596 | `032cdbf4` | `Rule` | `Sum-of-squares indicator` | `sigma_f = sum_a r_f(a)**2 = 2**(-n)*sum_w W_f(w)**4 >= 2**(2n), with equality iff f is bent (r_f(a) = 0 for a != 0)` |
| 597 | `3b81c9a5` | `Rule` | `Absolute indicator` | `Delta_f = max over a != 0 of \|r_f(a)\|; it is 0 iff f is bent` |
| 598 | `22f2ffd8` | `Rule` | `Strict avalanche criterion` | `f satisfies SAC iff r_f(e_i) = 0 for every unit vector e_i, i.e. flipping any single input bit changes the output with probability exactly 1/2` |
| 599 | `cccb27f0` | `Rule` | `Propagation criterion PC(l)` | `r_f(a) = 0 for all a with 1 <= wt(a) <= l; bent functions satisfy PC(n)` |
| 600 | `220292a2` | `Rule` | `Linear structures` | `a != 0 with \|r_f(a)\| = 2**n is a linear structure (f(x) + f(x+a) constant); bent functions have none` |
| 601 | `08e40658` | `Rule` | `Fast autocorrelation` | `r_f = 2**(-n)*WHT(W_f**2), costing two FWHTs, O(n*2**n), instead of O(4**n) directly` |


#### P07.C10 Symmetries and Invariances of the Walsh Spectrum  (leaves 602..610, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 602 | `6eba10ca` | `Rule` | `Affine invariance of the Walsh spectrum` | `for an invertible GF(2) matrix A, W_(f(A x))(a) = W_f(A**(-T) a) (verified for n = 4)` |
| 603 | `249730cc` | `Rule` | `Translation` | `f(x + b) has spectrum W_f(a)*(-1)**(a.b) (verified)` |
| 604 | `1376baa6` | `Rule` | `Adding a linear function` | `f(x) + c.x has spectrum W_f(a + c), a permutation of the spectrum (verified)` |
| 605 | `f387cf0f` | `Rule` | `Direct sum` | `f(x) + g(y) has spectrum W_f(a)*W_g(b) (verified at n = 4 + 4)` |
| 606 | `8fd4d391` | `Rule` | `Extended affine equivalence` | `f ~ g if g(x) = f(A x + b) + c.x + d; this preserves nonlinearity, the multiset of \|W_f\| and the degree (for degree at least 2)` |
| 607 | `a92e1b21` | `Rule` | `Number of equivalence classes` | `the numbers of extended affine equivalence classes of n-variable functions are 3 for n = 3, 8 for n = 4 and 48 for n = 5 (Berlekamp and Welch 1972); these are from memory, and for n = 3, 4 they coincide with the numbers of distinct absolute spectra found by enumeration` |
| 608 | `89f223c9` | `Rule` | `Walsh spectrum of the complement` | `f + 1 has spectrum -W_f(a)` |
| 609 | `62811785` | `Rule` | `Single-bit flip update` | `flipping f(x0) changes the spectrum to W_f(a) - 2*(-1)**(f(x0) + a.x0), an O(N) update instead of an O(N log N) recomputation (verified for n = 4, all x0)` |
| 610 | `c23c39b5` | `Rule` | `Symmetric Boolean functions` | `the spectrum of f(x) = g(wt(x)) is given by Krawtchouk polynomials, W_f(a) = sum_w (-1)**g(w)*K_w(wt(a)), constant on Hamming-weight shells of a` |


#### P07.C11 Vectorial Functions and S-boxes  (leaves 611..620, 10 leaves)

*Source note*: AB implies APN (Chabaud-Vaudenay); the converse fails in general

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 611 | `99b7a29c` | `Rule` | `Walsh spectrum of a vectorial function F: GF(2)**n` | `GF(2)**m: W_F(a,b) = sum_x (-1)**(b.F(x) + a.x), b != 0; the component functions are b.F` |
| 612 | `ea8882a0` | `Rule` | `Nonlinearity of F` | `nl(F) = 2**(n-1) - (1/2)*max over a, b != 0 of \|W_F(a,b)\|` |
| 613 | `6db26f0c` | `Rule` | `Sidelnikov-Chabaud-Vaudenay bound` | `for m = n, nl(F) <= 2**(n-1) - 2**((n-1)/2), attained exactly by almost bent (AB) functions for odd n` |
| 614 | `5c64b9f4` | `Rule` | `Almost bent` | `F is AB iff every component has Walsh spectrum in {0, +-2**((n+1)/2)}; the Gold cube map x**3 on GF(2**5) is AB (verified: component spectra are {0, 8})` |
| 615 | `77a6ec2e` | `Rule` | `APN` | `a function with differential uniformity 2 (each equation F(x) + F(x+a) = b has at most 2 solutions for a != 0); x**3 is APN on GF(2**n) for all n (verified for n = 4 and n = 5)` |
| 616 | `c98b40c8` | `Rule` | `Inversion map x -> x**(2**n - 2) on GF(2**n)` | `for n = 8 (the AES S-box core, poly 0x11b) every one of the 255 component functions has nonlinearity 112 = 2**7 - 2**4 and the differential uniformity is 4 (verified)` |
| 617 | `f6605a70` | `Rule` | `Inverse map for general n` | `for even n the nonlinearity is 2**(n-1) - 2**(n/2) and the differential uniformity is 4 (confirmed here only for n = 8); for odd n the differential uniformity is 2 (from memory)` |
| 618 | `db8a3438` | `Rule` | `Perfect nonlinear (bent) vectorial functions: F: GF(2)**n` | `GF(2)**m is bent iff all components b.F, b != 0, are bent; this needs m <= n/2 and n even (Nyberg)` |
| 619 | `6a455c7e` | `Rule` | `Linear cryptanalysis link` | `the best linear approximation probability of an S-box is 1/2 + max \|W_F(a,b)\|/2**(n+1)` |
| 620 | `f949ee00` | `Rule` | `Rotation-symmetric Boolean functions` | `functions invariant under cyclic shift of the inputs; the number of orbit classes is (1/n)*sum_(d \| n) phi(d)*2**(n/d), giving 2, 3, 4, 6, 8, 14, 20, 36, 60, 108, 188, 352 for n = 1..12 and 60 for n = 9 (so 2**60 functions) and 2192 orbits for n = 15` |


### Part P08 — PART 8 FOURIER ANALYSIS ON THE BOOLEAN CUBE: INFLUENCES, NOISE, HYPERCONTRACTIVITY, JUNTAS  (leaves 621..675)


#### P08.C01 Fourier-Walsh Expansion on {-1,1}**n  (leaves 621..632, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 621 | `30e0df10` | `Rule` | `Fourier expansion: every f: {-1,1}**n` | `R is uniquely f(x) = sum_(S subset [n]) f_hat(S)*chi_S(x) with chi_S(x) = prod_(i in S) x_i, a multilinear polynomial` |
| 622 | `554458dc` | `Rule` | `Fourier coefficient` | `f_hat(S) = <f, chi_S> = E[f(x)*chi_S(x)] under the uniform measure; f_hat(empty) = E[f]` |
| 623 | `77efbe90` | `Rule` | `Relation to the WHT` | `with x_i = (-1)**(b_i) the coefficient vector is the natural-order WHT of the truth table divided by 2**n` |
| 624 | `77319f57` | `Rule` | `Parseval: E[f**2] = sum_S f_hat(S)**2; for Boolean f: {-1,1}**n` | `{-1,1} the sum equals 1` |
| 625 | `d94f8283` | `Rule` | `Plancherel` | `E[f*g] = sum_S f_hat(S)*g_hat(S)` |
| 626 | `708df0de` | `Rule` | `Variance` | `Var[f] = sum_(S != empty) f_hat(S)**2` |
| 627 | `29977aa9` | `Rule` | `Degree and levels` | `deg f = max{\|S\| : f_hat(S) != 0}; the level-d part f**(=d) = sum_(\|S\| = d) f_hat(S)*chi_S and the weight W**d[f] = sum_(\|S\| = d) f_hat(S)**2` |
| 628 | `cefff24e` | `Rule` | `Convolution on the cube` | `(f*g)(x) = E_y[f(y)*g(x*y)] has coefficients f_hat(S)*g_hat(S) (the group is the product group {-1,1}**n)` |
| 629 | `738ba9a0` | `Rule` | `Majority on 3 bits` | `Maj_3(x) = (x_1 + x_2 + x_3)/2 - x_1*x_2*x_3/2 (spectrum 4, 4, 4, -4 over 8 on the singletons and the triple, verified)` |
| 630 | `059ad9d4` | `Rule` | `Dictator, parity and AND` | `the dictator x_i has the single coefficient f_hat({i}) = 1, the parity chi_[n] has the single coefficient 1, and AND on n bits (as a +-1 function) has all 2**n coefficients of magnitude 2**(1-n) except the constant term 1 - 2**(1-n)` |
| 631 | `17475e21` | `Rule` | `Fourier granularity` | `a Boolean function of real degree d has coefficients that are integer multiples of 2**(1-d)` |
| 632 | `8a39e208` | `Rule` | `Fourier entropy` | `H[f_hat**2] = sum_S f_hat(S)**2*log2(1/f_hat(S)**2) is the spectral entropy of a Boolean function` |


#### P08.C02 Influence and Sensitivity  (leaves 633..644, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 633 | `f8d80018` | `Rule` | `Influence` | `Inf_i[f] = E[((f(x) - f(x**(+i)))/2)**2] = sum_(S contains i) f_hat(S)**2, where x**(+i) flips coordinate i; for Boolean f it equals Pr[f(x) != f(x**(+i))]` |
| 634 | `49e3e9c9` | `Rule` | `Total influence (average sensitivity)` | `I[f] = sum_i Inf_i[f] = sum_S \|S\|*f_hat(S)**2 (verified exactly for sampled 4-variable functions)` |
| 635 | `32355b65` | `Rule` | `Poincare inequality` | `Var[f] <= I[f] for every real function (verified), with equality for functions of degree 1` |
| 636 | `28e004bf` | `Rule` | `Edge-isoperimetric inequality: for f: {0,1}**n` | `{0,1} with Pr[f = 1] = alpha, I[f] >= 2*alpha*log2(1/alpha); equality for subcubes (verified on all sampled 4-variable functions)` |
| 637 | `aaec8fd0` | `Rule` | `Influence of parity` | `Inf_i = 1 for every i, so I = n, the maximum; total influence of a dictator is 1` |
| 638 | `2c68b9fe` | `Rule` | `Influence of majority` | `Inf_i[Maj_n] = C(n-1, (n-1)/2)/2**(n-1) for odd n (1/2, 3/8, 5/16, 35/128, 63/256 for n = 3, 5, 7, 9, 11; verified by exhaustive count), so I[Maj_n] is asymptotically sqrt(2*n/pi)` |
| 639 | `7a3a5469` | `Rule` | `Level-1 weight of majority` | `W**1[Maj_n] = n*(C(n-1,(n-1)/2)/2**(n-1))**2 = 3/4, 0.7031, 0.6836, 0.6729, 0.6662 for n = 3..11, converging to 2/pi = 0.6366` |
| 640 | `a66fbc52` | `Rule` | `Influence of AND` | `Inf_i[AND_n] = 2**(1-n) for each i; total influence n*2**(1-n)` |
| 641 | `01cb79ac` | `Rule` | `Sensitivity` | `s(f,x) = number of coordinates whose flip changes f(x); s(f) = max_x s(f,x), and I[f] = E_x s(f,x)` |
| 642 | `39623499` | `Rule` | `Huang's sensitivity theorem` | `s(f) >= sqrt(deg(f)) for every Boolean f (real degree), proved with the signed hypercube adjacency matrix A_1 = [[0,1],[1,0]], A_n = [[A_(n-1), I], [I, -A_(n-1)]] satisfying A_n**2 = n*I (verified for n <= 6, symmetric with trace 0, so eigenvalues +-sqrt(n) with multiplicity 2**(n-1) each)` |
| 643 | `8200f9b5` | `Rule` | `Hypercube adjacency spectrum` | `chi_S is an eigenvector of the adjacency operator of {0,1}**n with eigenvalue n - 2*\|S\| (verified for n = 5); the Laplacian eigenvalues are 2*\|S\|` |
| 644 | `202b1719` | `Rule` | `Total influence as a quadratic form` | `I[f] = <f, L f> with L the (normalised) Laplacian of the Hamming graph` |


#### P08.C03 Noise Stability and Noise Operator  (leaves 645..653, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 645 | `64eb8b50` | `Rule` | `rho-correlated pair` | `x uniform and y with E[x_i*y_i] = rho independently per coordinate (y_i = x_i with probability (1+rho)/2)` |
| 646 | `b1aa4459` | `Rule` | `Noise operator` | `(T_rho f)(x) = E_(y ~ N_rho(x))[f(y)] = sum_S rho**\|S\|*f_hat(S)*chi_S(x)` |
| 647 | `ff2e1974` | `Rule` | `Noise stability` | `Stab_rho[f] = E[f(x)*f(y)] = <f, T_rho f> = sum_S rho**\|S\|*f_hat(S)**2` |
| 648 | `2980e3b8` | `Rule` | `Noise sensitivity` | `NS_delta[f] = 1/2 - (1/2)*Stab_(1-2*delta)[f], the probability that f changes when each input bit is flipped independently with probability delta` |
| 649 | `43db17c0` | `Rule` | `Stability of parity` | `Stab_rho[chi_[n]] = rho**n; of a dictator Stab_rho = rho` |
| 650 | `5d0fc1fa` | `Rule` | `Majority noise stability (Sheppard): Stab_rho[Maj_n]` | `(2/pi)*arcsin(rho) and NS_delta[Maj_n] -> (1/pi)*arccos(1 - 2*delta) as n -> inf through odd values; at n = 11 the exact values are 0.1685, 0.351, 0.7836 for rho = 0.25, 0.5, 0.9 against the limits 0.1609, 0.3333, 0.7129` |
| 651 | `0f25ff0a` | `Rule` | `Majority is stablest (Mossel, O'Donnell, Oleszkiewicz 2005)` | `among Boolean functions with E[f] = 0 and all influences at most tau, Stab_rho[f] <= (2/pi)*arcsin(rho) + o_tau(1) for 0 <= rho <= 1` |
| 652 | `edd2bf11` | `Rule` | `Goemans-Williamson constant` | `alpha_GW = min over theta in (0,pi) of 2*theta/(pi*(1 - cos(theta))) = 0.878567 at theta = 2.3311 (minimum found numerically); Majority is Stablest implies, under the Unique Games Conjecture, that this ratio is optimal for Max-Cut (Khot, Kindler, Mossel, O'Donnell; from memory)` |
| 653 | `d623d92d` | `Rule` | `Noise operator as a Markov semigroup` | `T_rho = exp(-t*L) with rho = e**(-t) for the continuous-time chain flipping each bit at rate 1` |


#### P08.C04 Hypercontractivity and Consequences  (leaves 654..659, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 654 | `12d930c1` | `Rule` | `Bonami-Beckner hypercontractive inequality` | `for 1 < p < q < inf and 0 <= rho <= sqrt((p-1)/(q-1)), \|T_rho f\|_q <= \|f\|_p; checked on 300 random functions for n = 4, (p,q) = (2,4), rho = 1/sqrt(3) (worst ratio 0.913)` |
| 655 | `4f76edb9` | `Rule` | `Two-to-q form` | `\|T_(1/sqrt(q-1)) f\|_q <= \|f\|_2 and the dual (p,2) form \|T_(sqrt(p-1)) f\|_2 <= \|f\|_p for 1 < p < 2` |
| 656 | `ec1d624c` | `Rule` | `Bonami lemma (degree-d moments)` | `if deg f <= d then \|f\|_q <= (q-1)**(d/2)*\|f\|_2 for q >= 2; for q = 4 the bound is 3**(d/2) (checked for random degree-2 functions at n = 4, worst ratio 1.59 below 3)` |
| 657 | `d587f252` | `Rule` | `Khintchine fourth moment` | `for the degree-1 case E[(sum a_i x_i)**4] <= 3*(sum a_i**2)**2` |
| 658 | `da42d7ff` | `Rule` | `Logarithmic Sobolev inequality on the cube (Gross)` | `Ent[f**2] <= 2*sum_S \|S\|*f_hat(S)**2 = 2*<f, L f>; verified on 2000 random functions at n = 4 (worst ratio Ent/(2*I) = 0.487)` |
| 659 | `2466ffb1` | `Rule` | `Level-d inequality: for f: {0,1}**n` | `{0,1} with mean alpha <= 1/2 and d <= 2*ln(1/alpha), the weight on levels at most d is at most (2*e/d*ln(1/alpha))**d*alpha**2 (O'Donnell; from memory)` |


#### P08.C05 Kahn-Kalai-Linial, Junta and FKN Theorems  (leaves 660..669, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 660 | `1b1eb0b3` | `Rule` | `Kahn-Kalai-Linial theorem (1988): for Boolean f: {-1,1}**n` | `{-1,1} there is a coordinate i with Inf_i[f] >= c*Var[f]*log(n)/n for an absolute constant c > 0` |
| 661 | `54d144b2` | `Rule` | `KKL consequence` | `a balanced Boolean function has total influence at least a constant and some variable has influence Omega(log n / n), tight for the tribes function` |
| 662 | `a6bf4467` | `Rule` | `Talagrand's strengthening` | `sum_i Inf_i[f]/log(1/Inf_i[f]) >= c*Var[f] for an absolute constant c (from memory)` |
| 663 | `aea2c9ad` | `Rule` | `Friedgut's junta theorem (1998)` | `a Boolean function with total influence I is epsilon-close to a function depending on at most 2**(O(I/epsilon)) coordinates (a junta)` |
| 664 | `a2c95ac9` | `Rule` | `Friedgut-Kalai-Naor theorem` | `if a Boolean function has Fourier weight at least 1 - delta on levels 0 and 1 then it is O(delta)-close to a constant or a dictator` |
| 665 | `25518e99` | `Rule` | `Spectral concentration from influence` | `the Fourier weight of a Boolean function above level I/epsilon is at most epsilon (Markov applied to the weight distribution, since I = sum \|S\|*f_hat(S)**2)` |
| 666 | `796b62fa` | `Rule` | `Stably influential coordinates` | `at most 1/(delta*epsilon) coordinates have (1-delta)-stable influence at least epsilon, for any Boolean f` |
| 667 | `50cbc63f` | `Rule` | `Arrow's theorem via Fourier analysis (Kalai)` | `for a voting rule on three alternatives, the probability of a Condorcet paradox is a noise-stability expression, giving a quantitative Arrow theorem (from memory)` |
| 668 | `c08f5fca` | `Rule` | `Fourier tail of AC0 (Linial, Mansour, Nisan)` | `the Fourier weight above degree t of a depth-d size-s circuit is at most 2*s*2**(-t**(1/d)/20); from memory` |
| 669 | `4fd8189d` | `Rule` | `Quantum analogues` | `KKL, Friedgut's junta theorem and Talagrand's variance inequality extend to quantum Boolean functions (arXiv 2209.07279, abstract)` |


#### P08.C06 Learning and Testing with the Spectrum  (leaves 670..675, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 670 | `9de3aca9` | `Rule` | `Low-degree algorithm` | `estimate every f_hat(S) with \|S\| <= d from uniform random examples and output sign of the truncated expansion; error is the weight above degree d plus estimation error (Linial, Mansour, Nisan)` |
| 671 | `e67f1aba` | `Rule` | `Estimation of one coefficient` | `f_hat(S) is estimated to additive error eps with confidence 1 - delta from O(log(1/delta)/eps**2) uniform samples (Hoeffding, since f*chi_S is +-1 valued)` |
| 672 | `ed60e55e` | `Rule` | `Goldreich-Levin / Kushilevitz-Mansour` | `given query access to a Boolean f and tau > 0, output a list containing every S with \|f_hat(S)\| >= tau in time poly(n, 1/tau); the list has at most 1/tau**2 elements by Parseval` |
| 673 | `9bbfc65d` | `Rule` | `Learning by sparse spectrum` | `if the L1 spectral norm sum \|f_hat(S)\| is at most L then the coefficients of magnitude at least eps/L capture all but eps of the Fourier weight and there are at most L**2/eps of them (Mansour)` |
| 674 | `5f2cfa45` | `Rule` | `Small-bias spaces` | `a distribution D on {0,1}**n is eps-biased if \|E_D[chi_S]\| <= eps for all S != empty; k-wise independent iff the bias vanishes for 1 <= \|S\| <= k (Alon, Babai, Itai)` |
| 675 | `0fdd3d30` | `Rule` | `Linearity testing` | `the BLR test accepts f with probability 1/2 + 1/2*sum_S f_hat(S)**3, so rejection is at least the distance to the nearest character` |


### Part P09 — PART 9 APPLICATIONS: SPECTROSCOPY, EXPERIMENTAL DESIGN, COMPRESSED SENSING, SRHT AND QUANTUM ALGORITHMS  (leaves 676..723)


#### P09.C01 Hadamard Spectroscopy and Multiplexing  (leaves 676..683, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 676 | `9402e106` | `Rule` | `S-matrix: from a normalised Hadamard matrix of order N+1 = 4t delete the first row and column and map +1` | `0, -1 -> 1; the resulting N x N 0/1 matrix S satisfies S*S**T = ((N+1)/4)*(I + J) (verified for N = 3, 7, 11, 19 from Paley I)` |
| 677 | `a7143828` | `Rule` | `S-matrix inverse` | `S**(-1) = (2/(N+1))*(2*S**T - J) (verified exactly)` |
| 678 | `b448a3a9` | `Rule` | `Multiplexing noise` | `with measurements y = S*x + e, e white with variance sigma**2, each estimated channel has variance 4*N*sigma**2/(N+1)**2 (3/4, 7/16, 11/36, 19/100 times sigma**2 for N = 3, 7, 11, 19, verified exactly)` |
| 679 | `0ced4022` | `Rule` | `Multiplexing advantage` | `the amplitude SNR gain over measuring one channel at a time is (N+1)/(2*sqrt(N)), about sqrt(N)/2 for large N (Harwit and Sloane)` |
| 680 | `c1cc465d` | `Rule` | `S-matrix as a design` | `the columns of S form a symmetric 2-(N, (N+1)/2, (N+1)/4) design; every pair of columns of the N = 11 matrix intersects in 3 rows and each block has 6 ones (verified)` |
| 681 | `89eee3b6` | `Rule` | `Coded aperture and Hadamard masks` | `coded-aperture spectrometers use masks built from Hadamard (S-matrix) patterns (Wikipedia, Hadamard matrix)` |
| 682 | `7a613dd4` | `Rule` | `Hadamard transform NMR and MRI encoding` | `Hadamard patterns of excitation permit simultaneous slice or channel encoding with the same SNR advantage; from memory` |
| 683 | `2fa853e9` | `Rule` | `Walsh-Hadamard transform in coded imaging` | `sampling with all N rows of H_N and inverting by one more FWHT is exact, costing N*log2(N) additions per reconstruction` |


#### P09.C02 Experimental Design  (leaves 684..692, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 684 | `d0b77eca` | `Rule` | `Plackett-Burman designs` | `from a Hadamard matrix of order N = 4t drop the first column (all ones); the remaining N - 1 columns are balanced and mutually orthogonal two-level factors in N runs (verified for N = 12 from Paley I, all 11 columns)` |
| 685 | `de986f33` | `Rule` | `Yates algorithm for factorial designs` | `the FWHT in natural order computes all main effects and interactions of a 2**k full factorial from its 2**k responses` |
| 686 | `fceebb30` | `Rule` | `Orthogonal arrays` | `a Hadamard matrix of order N gives OA(N, N-1, 2, 2) after normalisation` |
| 687 | `90456800` | `Rule` | `Balanced repeated replication (BRR)` | `rows of a Hadamard matrix choose half-samples for variance estimation, with one replicate per row (Wikipedia, Hadamard matrix)` |
| 688 | `0fd4b241` | `Rule` | `Robust parameter design` | `Plackett-Burman and Hadamard orthogonal arrays are used for noise-factor studies (Wikipedia)` |
| 689 | `8b725a03` | `Rule` | `Phylogenetic inference` | `Hendy-Penny Hadamard conjugation relates edge-length spectra and sequence-pattern spectra by a WHT (Wikipedia, citing Hendy and Penny 1989)` |
| 690 | `42962d8c` | `Rule` | `Epistasis` | `the Walsh basis gives representations of all interaction orders in genetic algorithm and fitness-landscape analysis (Bethke 1980; Wikipedia)` |
| 691 | `13739952` | `Rule` | `Feedback delay networks` | `Hadamard matrices serve as lossless feedback matrices in digital reverberators (Wikipedia)` |
| 692 | `e8916c52` | `Rule` | `Olivia MFSK` | `an amateur-radio digital mode using Walsh-Hadamard coding of symbols for weak-signal operation (Wikipedia)` |


#### P09.C03 Compressed Sensing and Subsampled Hadamard Matrices  (leaves 693..696, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 693 | `4a387a4b` | `Rule` | `Hadamard sensing matrix` | `rows of H_N/sqrt(N) subsampled at random; all entries have modulus N**(-1/2), so the coherence with the canonical basis is the minimum possible (mu = 1 in the sqrt(N)*max\|entry\| normalisation)` |
| 694 | `b5c709b8` | `Rule` | `Hadamard in compressed sensing` | `Hadamard and subsampled Hadamard measurements are used for inverse problems with fast O(N log N) forward and adjoint operators (Wikipedia, Hadamard matrix)` |
| 695 | `d65c5589` | `Rule` | `RIP for subsampled bounded orthonormal systems` | `the m x N matrix of m random rows of H_N/sqrt(N) (scaled sqrt(N/m)) satisfies the restricted isometry property of order s with high probability for m >= C*s*polylog(N); the log exponent has been improved over time (Rudelson-Vershynin, Bourgain, Haviv-Regev); from memory` |
| 696 | `d1d1430a` | `Rule` | `Single-pixel imaging` | `structured Hadamard illumination patterns with a single detector recover an N-pixel image from N or fewer sequential measurements; from memory` |


#### P09.C04 Subsampled Randomized Hadamard Transform  (leaves 697..710, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 697 | `855c2691` | `Rule` | `SRHT definition (Tropp)` | `Phi = sqrt(n/l)*R*H*D, an l x n matrix with D a diagonal matrix of independent random signs, H the Walsh-Hadamard matrix scaled by n**(-1/2) (orthogonal) and R a random restriction to l coordinates chosen uniformly; n = 2**p` |
| 698 | `37a8df1e` | `Rule` | `SRHT flattening` | `for a unit vector x, each coordinate of H*D*x is a Rademacher sum with variance 1/n and P{\|(HDx)_j\| >= t} <= 2*exp(-n*t**2/2) (Hoeffding); with probability near 1 no coordinate exceeds sqrt(2*log(2n/delta)/n)` |
| 699 | `36c708b1` | `Rule` | `Why flattening helps` | `uniform sampling of a flattened vector estimates the energy with low variance because no single coordinate carries a large share of the energy` |
| 700 | `c0d5bb39` | `Rule` | `SRHT subspace embedding (Tropp 2011, Theorem 1.3)` | `for an n x k matrix V with orthonormal columns and an embedding dimension l with 4*(sqrt(k) + sqrt(8*log(k*n)))**2*log(k) <= l <= n, except with probability O(1/k), 0.40 <= sigma_k(Phi*V) and sigma_1(Phi*V) <= 1.48` |
| 701 | `149d1aa5` | `Rule` | `SRHT optimal constants (Tropp Remark 1.5)` | `for k >> log(n) and any small iota > 0, sampling l >= (1 + iota)*k*log(k) coordinates gives constant condition number, and drawing (1 - iota)*k*log(k) is in some cases not enough (coupon-collector effect)` |
| 702 | `33d6feec` | `Rule` | `SRHT logarithmic factor` | `the factor log(k) in the lower bound on l cannot generally be removed (Tropp Remark 1.4)` |
| 703 | `32ed455e` | `Rule` | `SRHT expectation` | `E\|Phi*x\|**2 = \|x\|**2 for every fixed x; simulated average ratio 1.006 over 4000 draws at n = 256, l = 32` |
| 704 | `678be190` | `Rule` | `SRHT empirical` | `with n = 512, k = 4, l = 200 the extreme singular values of Phi*V were 0.883 and 1.072 in one draw (the theorem's explicit l bound exceeds n at this size and is vacuous)` |
| 705 | `5612be89` | `Rule` | `SRHT cost` | `O(n log n) per vector by the FWHT; O(n log l) is achievable with pruned butterflies (Ailon-Liberty, from memory), and for an index-aligned block of 2**j outputs the pruned transform costs exactly N - 2**j + j*2**j additions (verified)` |
| 706 | `12d16e7d` | `Rule` | `SRHT replacing a Gaussian sketch` | `the dense Gaussian map costs O(n*l) per vector; the SRHT costs O(n log n) at the price of the log(k) factor in l (Tropp)` |
| 707 | `ed6147df` | `Rule` | `Fast Johnson-Lindenstrauss transform (Ailon and Chazelle)` | `a sparse Gaussian map composed with H*D; later work gives near-optimal unrestricted fast JL transforms (Ailon and Liberty, arXiv 1005.5513, abstract)` |
| 708 | `c85408c8` | `Rule` | `Randomised Hadamard rotation for quantisation` | `H*D spreads vector energy evenly so scalar quantisers behave uniformly across coordinates; used with block-wise cascaded FWHT in training-free vector quantisation (arXiv 2608.30384, abstract)` |
| 709 | `b2fb4410` | `Rule` | `Sketch-and-solve least squares` | `with the SRHT as sketch and l = O(d/eps) rows the solution of the sketched problem is a (1+eps)-approximation (Drineas, Mahoney, Muthukrishnan, Sarlos; from memory)` |
| 710 | `7930c295` | `Rule` | `Sketched preconditioning (Blendenpik)` | `QR of the SRHT sketch gives a preconditioner making LSQR converge in O(1) iterations for tall least squares (Avron, Maymounkov, Toledo; from memory)` |


#### P09.C05 Quantum Hadamard Gate and Algorithms  (leaves 711..721, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 711 | `7164c886` | `Rule` | `Hadamard gate` | `H = (1/sqrt(2))*[[1,1],[1,-1]], Hermitian and unitary with H**2 = I; H\|0> = \|+>, H\|1> = \|->` |
| 712 | `573d7f6b` | `Rule` | `Conjugation by H` | `H*X*H = Z, H*Z*H = X, H*Y*H = -Y` |
| 713 | `6d25e783` | `Rule` | `n-qubit Hadamard transform` | `H**(kron n)\|x> = 2**(-n/2)*sum_y (-1)**(x.y)\|y>, the unitary form of the WHT` |
| 714 | `bb5f75fd` | `Rule` | `Deutsch-Jozsa problem: f: {0,1}**n` | `{0,1} promised constant or balanced; one query to the phase oracle and a final H**(kron n) give amplitude 2**(-n)*sum_x (-1)**f(x) on \|0**n>, which equals +-1 for constant f and 0 for balanced f (verified exactly at n = 4)` |
| 715 | `cc9c07cb` | `Rule` | `Deutsch-Jozsa classical cost` | `a deterministic classical algorithm needs 2**(n-1) + 1 queries in the worst case; the problem is easy for probabilistic classical algorithms (BPP) so there is no oracle separation from BPP (Wikipedia)` |
| 716 | `9ad7e92c` | `Rule` | `Bernstein-Vazirani` | `for f(x) = s.x one query and H**(kron n) before and after return \|s> with probability 1 (verified exactly at n = 4 for s = 1011); classically n queries are needed` |
| 717 | `d3c71d8e` | `Rule` | `Simon's problem` | `f is 2-to-1 with f(x) = f(x XOR s); after the Hadamard sampling step the measured y is uniform on {y : y.s = 0} (2**(n-1) values, probability 2/2**n each, verified exactly at n = 4); O(n) rounds give s by linear algebra over GF(2)` |
| 718 | `aa2c549a` | `Rule` | `Fourier sampling` | `measuring H**(kron n) applied to the phase state of f returns y with probability (W_f(y)/2**n)**2, summing to 1 by Parseval (verified)` |
| 719 | `90cce209` | `Rule` | `Grover diffusion operator` | `H**(kron n)*(2\|0><0\| - I)*H**(kron n) = 2\|u><u\| - I with \|u> the uniform state (verified exactly for n = 3)` |
| 720 | `a1af77b9` | `Rule` | `Hadamard test` | `a controlled operation between two Hadamard gates on an ancilla measures Re<psi\|U\|psi>` |
| 721 | `0ddc3d72` | `Rule` | `Quantum Fourier transform relation` | `the QFT over Z_2**n is exactly H**(kron n); the QFT over Z_N for general N needs phase gates in addition` |


#### P09.C06 Image and Video Coding  (leaves 722..723, 2 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 722 | `7b31d471` | `Rule` | `Hadamard transform coding` | `block transforms of size 4 x 4 or 8 x 8 built from H_4 or H_8 give multiplication-free decorrelation; the 2 x 2 and 4 x 4 Hadamard transforms of DC coefficients are used in H.264/AVC (from memory)` |
| 723 | `ff4d24c9` | `Rule` | `SATD` | `sum of absolute transformed differences uses a Hadamard transform of the residual to approximate transform-domain cost in motion search (from memory)` |


### Part P10 — PART 10 COMPUTATIONAL FACTS: BIT TRICKS, SIMD, WORD-PARALLEL AND MEMORY BEHAVIOUR  (leaves 724..746)


#### P10.C01 Bit-Level Primitives  (leaves 724..733, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 724 | `eddcedf3` | `Rule` | `Sign by popcount` | `the entry of H_N at (i,j) is +1 iff popcount(i AND j) is even, so a matrix-free evaluation needs one AND and one parity` |
| 725 | `9662e445` | `Rule` | `Gray code step` | `gray(i) = i XOR (i >> 1); inverse by prefix XOR in log2(w) shift-XOR steps for w-bit words (verified for 14 bits)` |
| 726 | `fbc6eca5` | `Rule` | `Bit reversal and Gray permutation: the sequency permutation s` | `brev(gray(s)) is a composition of two index-bit operations that can be fused into the output addressing of the last FWHT stage` |
| 727 | `366ce50e` | `Rule` | `Walsh coefficient by popcount` | `for n = 6 pack the truth table in a 64-bit word f and precompute the 64 masks L_a of the linear functions a.x; then W_f(a) = 64 - 2*popcount(f XOR L_a) (verified for 50 random words)` |
| 728 | `a80a0af3` | `Rule` | `In-word Moebius transform` | `for a 64-bit truth table f the ANF is obtained by f ^= (f AND M_j) << 2**j for j = 0..5 with M_j = 0x5555555555555555, 0x3333333333333333, 0x0f0f0f0f0f0f0f0f, 0x00ff00ff00ff00ff, 0x0000ffff0000ffff, 0x00000000ffffffff (verified on 200 random words)` |
| 729 | `49a40592` | `Rule` | `SWAR lane addition` | `for 8 lanes of 8 bits, add(a,b) = (((a AND 0x7f7f7f7f7f7f7f7f) + (b AND 0x7f7f7f7f7f7f7f7f)) XOR ((a XOR b) AND 0x8080808080808080)) adds all lanes modulo 256 without carry across lanes (verified on 1000 random pairs)` |
| 730 | `e91b1be5` | `Rule` | `Bit-sliced Boolean spectra` | `storing 64 different truth tables bit-sliced (one bit-plane per truth-table position) evaluates 64 Boolean functions in parallel with word-wide XOR and AND` |
| 731 | `2a4ff646` | `Rule` | `Single-flip incremental spectrum` | `when a search flips one truth-table bit the Walsh spectrum is updated in N operations by W(a) -= 2*(-1)**(f(x0) + a.x0) (verified), versus N*log2(N) for a fresh FWHT` |
| 732 | `5848201f` | `Rule` | `Parity of popcount` | `(-1)**<a,x> is the parity of popcount(a AND x), obtainable by XOR-folding the word (shifts by 32, 16, 8, 4, 2, 1) or by a hardware parity flag` |
| 733 | `46fdc9ab` | `Rule` | `Gray-code enumeration` | `stepping through all x in Gray order changes one bit of x per step, so a single coefficient W_f(a) = sum_x (-1)**(f(x)+a.x) is accumulated in N steps with an O(1) parity update` |


#### P10.C02 Implementation Structure  (leaves 734..742, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 734 | `09c06dd5` | `Rule` | `Stage fusion` | `radix-2**r kernels perform r butterfly stages per pass over the data, reducing memory passes from log2(N) to ceil(log2(N)/r) at equal addition count N*log2(N)` |
| 735 | `802a75d8` | `Rule` | `Cache-oblivious recursion` | `splitting the transform as W_(2**m) = (W_(2**a) kron I)(I kron W_(2**b)) gives O(N log N) work with O(1 + (N/B)*log_M N) cache misses in the ideal-cache model (from the standard FFT analysis; not machine-checked)` |
| 736 | `085560bb` | `Rule` | `In-register WHT of 8 floats` | `the stages with strides 1 and 2 are performed inside a vector register by shuffles and add/subtract blends, the stride-4 stage between two registers (from memory)` |
| 737 | `dde324e1` | `Rule` | `Two-level blocking` | `perform the first b stages within L1-sized blocks of 2**b entries (a block-diagonal orthogonal operator costing N*b additions) and the remaining stages with larger strides` |
| 738 | `237b5287` | `Rule` | `Out-of-core transform` | `with N too large for memory, treat the index as (hi, lo) bit fields, transform each block in the low bits, transpose or restream, then transform the high bits (the four-step structure of H_N = (H_a kron I)(I kron H_b))` |
| 739 | `6cb0f1d9` | `Rule` | `Parallel decomposition` | `the N/2 butterflies of each stage are independent, so a stage parallelises over index blocks; stages must be separated by a barrier, with exchange of stride-2**b partners across processors for large b` |
| 740 | `6eeb81bf` | `Rule` | `Integer width` | `16-bit data need m extra bits for the exact transform, so a 2**14-point WHT of 16-bit input needs 30-bit accumulators` |
| 741 | `5152cf0c` | `Rule` | `Float32 exactness` | `integer inputs below 2**24/N are transformed without rounding error in single precision` |
| 742 | `c6261923` | `Rule` | `Fixed-point scaling` | `dividing by 2 after every stage (instead of by sqrt(2)) produces the transform scaled by 1/N and never overflows` |


#### P10.C03 Matrix-Free versus Stored Matrices  (leaves 743..746, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 743 | `34eddf06` | `Rule` | `Storage` | `an explicit Sylvester matrix of order N needs N**2 sign bits while the FWHT needs no matrix at all` |
| 744 | `dcff8d3a` | `Rule` | `Kronecker mixed radix` | `for N = 2**a*h the transform is a sequence of a radix-2 passes and one dense h x h kernel pass with h*(h-1) additions per block (1344 additions for N = 96 against 9120 naive, verified)` |
| 745 | `091227cf` | `Rule` | `Number of operations versus FFT` | `the FWHT needs no multiplications and no twiddle tables, while a complex radix-2 FFT of the same length needs about (N/2)*log2(N) complex multiplications` |
| 746 | `d8173719` | `Rule` | `Hardware` | `the butterfly consists of one adder and one subtractor, so a pipeline of m butterfly stages with delay-commutator buffers gives one output sample per clock (from memory)` |


### Part P11 — FALLBACK AND APPROXIMATION METHODS: WALSH-HADAMARD FAMILY  (leaves 747..834)


#### P11.C01 Diagnosis: Choosing a Method When No Closed Form or Dense Transform Fits  (leaves 747..754, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 747 | `93370117` | `Rule` | `Dense FWHT first` | `if all N = 2**m samples are available and the spectrum is not known to be sparse, the in-place FWHT at N*log2(N) additions is the baseline every other method below must beat` |
| 748 | `5f0ed2e3` | `Rule` | `Sparse-spectrum test` | `if the Walsh spectrum is K-sparse with K much smaller than N and only a function oracle (or samples at chosen points) is available, use hashing and peeling (SparseFHT, SPRIGHT) with O(K log N) samples instead of N` |
| 749 | `21dfca3c` | `Rule` | `Few heavy coefficients with query access` | `use Goldreich-Levin / Kushilevitz-Mansour bucket search, poly(n, 1/tau) queries to find all coefficients of magnitude at least tau` |
| 750 | `5f3b62d3` | `Rule` | `Low-degree or low-L1 targets` | `if the spectrum is concentrated on low levels or has small L1 norm, estimate by sampling (low-degree algorithm, Maurey sampling) with error independent of N` |
| 751 | `e03af50b` | `Rule` | `Length not a power of two` | `use a Kronecker product of a dense small Hadamard kernel (orders 12, 20, 28, 36, 44, 60, ... from Paley) with a Sylvester factor; if no Hadamard matrix of the order exists use a DFT/DCT of that length instead (see the DFT catalog)` |
| 752 | `16686d2d` | `Rule` | `Only a few coefficients needed at index-aligned positions` | `use the pruned transform (N - 2**j + j*2**j additions for the first 2**j outputs) rather than the full FWHT` |
| 753 | `c36f5d6a` | `Rule` | `Noisy observations` | `noise adds variance sigma**2 per output of the orthogonal transform; thresholding of the spectrum at about sigma*sqrt(2*log N) (universal threshold) gives a nearly optimal denoiser because the WHT is orthogonal and preserves white noise` |
| 754 | `034c91f2` | `Rule` | `Hadamard matrix wanted at an order with no known construction` | `choose between algebraic families (Paley, Williamson, Goethals-Seidel arrays) and computer search with PSD filtering and matching, as described below` |


#### P11.C02 Sparse WHT by Hashing and Peeling  (leaves 755..767, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 755 | `63c70034` | `Rule` | `Hashing identity (verified exactly)` | `for an f whose spectrum F is supported on a set A and a b x n 0/1 matrix with columns V_1..V_b, the 2**b samples g(u) = f(d XOR (V u)) have b-dimensional WHT G(c) = 2**b * sum_(a in A, V**T a = c) F(a)*(-1)**(a.d); subsampling in the index domain aliases the spectrum into 2**b bins` |
| 756 | `d7b514c6` | `Rule` | `Hash collision probability` | `for a uniformly random V, two distinct frequencies fall in the same bin with probability exactly 2**(-b) (V**T(a XOR a') = 0), so a given frequency is alone in its bin among K support elements with probability (1 - 2**(-b))**(K-1)` |
| 757 | `0331c0d2` | `Rule` | `Delay trick for singleton detection` | `sampling the same bin family with shifts d = 0 and d = e_i gives G_0(c) and G_i(c); in a singleton bin G_i(c) = G_0(c)*(-1)**(a_i), so the n sign comparisons reveal all bits of the frequency a and the ratio G_0 gives its value, using (n+1)*2**b samples per hash stage` |
| 758 | `48fd68b1` | `Rule` | `Singleton, zeroton and multiton tests (noiseless)` | `a bin is empty if G_0 = 0, a singleton if \|G_i\| = \|G_0\| for all i and the recovered a hashes back to the bin, otherwise a multiton to be resolved after peeling` |
| 759 | `b55a9753` | `Rule` | `Peeling decoder` | `iterate over the bins of several hash stages (different random V), subtract each recovered coefficient from all stages, and repeat until no singleton remains; the process is the standard peeling of an erasure-decoding graph` |
| 760 | `30ef3478` | `Rule` | `Measured peeling success` | `n = 12, K = 6 random nonzero integer coefficients, 16 bins, 3 stages, (n+1)*16*3 = 624 samples against N = 4096: exact recovery in 199 of 200 random instances` |
| 761 | `d964c374` | `Rule` | `Peeling threshold` | `with left degree 3 (three stages) peeling of a random bipartite graph succeeds with high probability when the number of bins exceeds about K/0.8185; from memory of the standard erasure-code density-evolution analysis` |
| 762 | `1cee761c` | `Rule` | `Sample and time complexity of SparseFHT (Scheibler et al., as stated in the SPRIGHT abstract)` | `K-sparse noiseless WHT with O(K log N) samples and O(K log**2 N) time, for K = O(N**delta), 0 < delta < 1` |
| 763 | `a0d3ed72` | `Rule` | `SPRIGHT (Li, Bradley, Ramchandran, arXiv 1508.06336, abstract)` | `the noise-robust version attains the same sample complexity O(K log N) and computational complexity O(K log**2 N), i.e. no extra price beyond a constant factor for robustness to noise` |
| 764 | `d8a9521b` | `Rule` | `FFAST relation` | `the Fast Fourier Aliasing-based Sparse Transform computes a K-sparse DFT in O(K log K) time from O(K) noiseless samples; the WHT versions pay the extra log N from the n delays per bin` |
| 765 | `c019e1a8` | `Rule` | `Noisy decoding` | `replace the exact equality test by a robust test (\|G_i\| close to \|G_0\| within a noise-scaled tolerance, majority over repeated delays); the number of delays grows as O(log N) per bin` |
| 766 | `dea118a7` | `Rule` | `Failure modes` | `two coefficients hashing to the same bin in every stage (stopping set), large dynamic range between coefficients hiding small ones in the noise, and a support that is not sparse enough for the chosen number of bins` |
| 767 | `c5ab7aba` | `Rule` | `Linear-sketch alternative` | `random signs plus subsampled FWHT (SRHT, see Part 9) recovers heavy coefficients by compressed-sensing decoders at the cost of a log factor in measurements` |


#### P11.C03 Query-Model Learning of Heavy Coefficients  (leaves 768..774, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 768 | `f8fd5046` | `Rule` | `Bucket-weight identity (verified exactly at n = 6, k = 3)` | `for alpha in {0,1}**k, sum over beta in {0,1}**(n-k) of f_hat(alpha, beta)**2 = E_(x in {0,1}**(n-k), y, z in {0,1}**k)[f(y,x)*f(z,x)*(-1)**(alpha.(y XOR z))]` |
| 769 | `9ea47ec9` | `Rule` | `Kushilevitz-Mansour search` | `grow the prefix alpha one bit at a time, keep a prefix only if its estimated bucket weight is at least tau**2/2; by Parseval at most 2/tau**2 prefixes survive per level, so n levels need O(n/tau**2) bucket estimates` |
| 770 | `ab342125` | `Rule` | `Exact bucket search (verified)` | `with exact bucket weights the search finds all five coefficients with f_hat(S)**2 >= 1/16 of a random 6-variable Boolean function, matching a direct scan` |
| 771 | `14fd8063` | `Rule` | `Cost of one bucket estimate` | `by Hoeffding O(log(1/delta)/tau**4) samples suffice to estimate a bucket weight to additive tau**2/4, each sample using two queries` |
| 772 | `3aba5511` | `Rule` | `Goldreich-Levin theorem: given oracle access to g: {0,1}**n` | `{0,1} and agreement parameter, the list of all x with Pr_r[g(r) = x.r] >= 1/2 + eps has at most 1/(4*eps**2) elements and can be computed in poly(n, 1/eps) queries; this is local list decoding of the Hadamard code and gives hard-core predicates x.r for one-way functions` |
| 773 | `c7a76244` | `Rule` | `Tail control` | `sum over \|f_hat(S)\| < theta of f_hat(S)**2 <= theta*L when the L1 spectral norm is L, so keeping coefficients with \|f_hat(S)\| >= eps/L leaves residual weight at most eps and at most L**2/eps coefficients` |
| 774 | `eae9be75` | `Rule` | `Low-degree learning sample size` | `estimating all coefficients of degree at most d to accuracy eps/n**d with confidence 1 - delta costs O(n**(2d)*log(n**d/delta)/eps**2) uniform examples; from memory of the LMN analysis` |


#### P11.C04 Sampling-Based Spectral Approximation  (leaves 775..781, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 775 | `162aea74` | `Rule` | `Best K-term approximation` | `because the WHT is an orthogonal transform, keeping the K largest magnitudes minimises the l2 error, equal to the energy of the discarded coefficients (Parseval)` |
| 776 | `3c362d50` | `Rule` | `Maurey sampling identity (verified exactly)` | `draw S with probability \|f_hat(S)\|/L (L = sum \|f_hat(S)\|) and set g = L*sign(f_hat(S))*chi_S; then E g = f and E\|\|g - f\|\|_2**2 = L**2 - \|\|f\|\|_2**2` |
| 777 | `6f62d918` | `Rule` | `Maurey K-sample bound` | `the average of K independent copies satisfies E\|\|g_K - f\|\|_2**2 = (L**2 - \|\|f\|\|_2**2)/K <= L**2/K, so K = L**2/eps**2 terms give l2 error eps independently of n and N (verified for K = 1 on a random function at n = 4)` |
| 778 | `9bca28aa` | `Rule` | `Randomised rounding of the spectrum` | `replacing each kept coefficient by its sign times the L1 norm and sampling positions in proportion to magnitude yields an unbiased estimator, and rounding the final real value to a +-1 function by its sign changes at most the squared l2 error in the number of mismatches (error rate at most the squared error)` |
| 779 | `38c18c02` | `Rule` | `Hoeffding sampling of one coefficient` | `with m uniform random points the empirical mean of f(x)*chi_S(x) deviates from f_hat(S) by more than t with probability at most 2*exp(-m*t**2/2)` |
| 780 | `b851f916` | `Rule` | `Union bound over a candidate list` | `estimating M coefficients to accuracy t simultaneously needs m >= 2*ln(2M/delta)/t**2 samples` |
| 781 | `aa6ce9f9` | `Rule` | `SRHT and Gaussian sketches as spectral approximators` | `sketch dimension l = O(k*log k) preserves a k-dimensional subspace with constants 0.40 and 1.48 (Tropp, Part 9)` |


#### P11.C05 Non-Power-of-Two Sizes and Approximate Fast Transforms  (leaves 782..789, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 782 | `5dabedc1` | `Rule` | `Kernel-Kronecker transform` | `for N = 2**a*h with a dense Hadamard kernel H_h from a Paley or Williamson matrix, apply a radix-2 stages and one dense kernel pass, N*(a + h - 1) additions; verified for H_8 kron H_12 (order 96, 1344 additions)` |
| 783 | `ca16dd32` | `Rule` | `Kernel library orders` | `H_12 (Paley I q = 11), H_20 (Paley I q = 19), H_28 (Paley I q = 27 or Paley II q = 13), H_36 (Paley II q = 17), H_44 (Paley I q = 43), H_52 (Paley II q = 25), H_60 (Paley I q = 59 or II q = 29); the first four verified by exact multiplication` |
| 784 | `19dcd43a` | `Rule` | `Kernel cost versus size` | `a dense kernel of order h costs h*(h-1) additions per block, i.e. h-1 additions per sample against about log2(h) for a factorised transform, so dense kernels trade extra additions (11 versus about 3.6 per sample at h = 12) for fewer memory passes` |
| 785 | `11b05666` | `Rule` | `Partial transform as a fast approximation` | `applying only b of the m stages gives a block-diagonal orthogonal transform at cost N*b additions that decorrelates within blocks of 2**b; used as a cheap rotation before quantisation (arXiv 2608.30384 describes a block-wise cascaded FWHT)` |
| 786 | `664a9b3e` | `Rule` | `Randomised block rotation` | `H_(2**b) kron I with random signs before and after spreads energy inside blocks at cost N*b, an approximation to a full randomised Hadamard rotation when the data are dimension-limited` |
| 787 | `c7354061` | `Rule` | `Approximate Hadamard matrices` | `when no Hadamard matrix of order n exists or is known (n not a multiple of 4, or one of the open orders), use maximal-determinant matrices (Barba bound, Ehlich-Wojtas bound), conference matrices (n = 2 mod 4, C*C**T = (n-1)*I) or the next larger known order with truncation` |
| 788 | `e5d288e6` | `Rule` | `Conference matrix as an orthogonal-like transform` | `a symmetric or skew conference matrix of order n has zero diagonal and entries +-1 elsewhere with C*C**T = (n-1)*I, so C/sqrt(n-1) is exactly orthogonal; Paley gives it for n = q+1, q prime power` |
| 789 | `3940b39a` | `Rule` | `Lower bound on exact fast algorithms` | `Omega(N log N) additions in the bounded-coefficient linear model, so approximation (sparsity, partial stages) is the only route below N log N (Morgenstern 1973 from memory; Ailon arXiv 1403.1307 abstract for the well-conditioned model)` |


#### P11.C06 Searches for Hadamard Matrices of Unknown Order  (leaves 790..799, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 790 | `6401251f` | `Rule` | `Search framework` | `build H from four +-1 sequences A, B, C, D of length n by a Williamson or Goethals-Seidel array and search for sequences with periodic autocorrelations summing to zero at every nonzero shift (supplementary difference sets)` |
| 791 | `979c6ac2` | `Rule` | `PSD filter` | `the condition is equivalent to PSD_A(k) + PSD_B(k) + PSD_C(k) + PSD_D(k) = 4n for all k, so any sequence with PSD_A(k) > 4n at some k is discarded immediately; verified that the n = 5 Williamson solution has all four-term sums equal to 20 = 4n` |
| 792 | `92231412` | `Rule` | `Matching search` | `compute the vector of periodic autocorrelations (shifts 1..floor(n/2)) of every pair (A,B), hash it, and look for pairs (C,D) whose autocorrelation vector is the negative; for n = 3, 5, 7 this finds 1728, 120000, 5378240 ordered Goethals-Seidel quadruples with circulant blocks, each giving a verified Hadamard matrix` |
| 793 | `c80d827b` | `Rule` | `Search-space size` | `the number of symmetric +-1 circulant sequences is 2**((n+1)/2) (2, 4, 8, 16, 32 for n = 1, 3, 5, 7, 9), so the Williamson search has O(4**((n+1)/2)) pairs per side and hashing reduces the join to O(2**(n+1)) work` |
| 794 | `bbe56a7b` | `Rule` | `Compression method (Djokovic and Kotsireas, from memory)` | `replace each sequence by its d-compression (sums over residue classes mod n/d), whose PSD and autocorrelation conditions are necessary for the original and prune the search before expansion` |
| 795 | `b7cc006e` | `Rule` | `Orders found by such searches` | `764 (Goethals-Seidel, Djokovic 2007), 1004 and 2524 (supplementary difference sets with hashing-based matching, 2013), 428 (Kharaghani and Tayfeh-Rezaie 2005), and the twelve orders from 668 to 1964 in 2026, all Goethals-Seidel arrays over abelian groups` |
| 796 | `0dbf712d` | `Rule` | `Group-invariant search` | `restrict the sequences to be invariant under a multiplier subgroup of (Z/n)* (orders 31, 33, 39 and 50 were used for the new orders 3732, 4492, 5932 and 5020 in arXiv 2610.27175), shrinking the number of free parameters from n to the number of orbits` |
| 797 | `e63e3ba5` | `Rule` | `Recursive constructions to reach open orders from known ingredients` | `Cooper-Wallis (T-matrices times Williamson-type), Yang multiplication, Miyamoto and Seberry-Yamada constructions; the survey of arXiv 2610.27175 lists which ingredient lengths are still open (Golay 106, Turyn-type 48, base sequences 44, T-sequences 97, Williamson-type 71, skew Hadamard 356)` |
| 798 | `3046253a` | `Rule` | `Verification of a claimed matrix` | `compute H*H**T exactly in integers (O(n**3) operations, or O(n**2) with random sign vectors: H*(H**T*v) = n*v for random v is a Freivalds-type check with error probability at most 1/2 per random sign vector over the +-1 choices)` |
| 799 | `76af89fb` | `Rule` | `Current frontier` | `smallest order with no known matrix 2396 = 4*599; 95 open orders up to 10000 in the PDF of arXiv 2610.27175 (85 in the abstract of its second version)` |


#### P11.C07 Heuristic Search over Boolean Functions Guided by the Spectrum  (leaves 800..806, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 800 | `43a79ef8` | `Rule` | `Spectrum cost functions` | `minimise sum_a \|\|W_f(a)\| - X\|**R (Clark-Jacob) with X = 2**(n/2) and R = 3 or similar; the cost is zero exactly when f is bent` |
| 801 | `61c9c5b9` | `Rule` | `Incremental evaluation` | `moving to a neighbour by flipping one truth-table bit updates all 2**n spectrum values in 2**n operations (verified), so hill climbing and simulated annealing evaluate moves at cost N instead of N*log2(N)` |
| 802 | `05d53091` | `Rule` | `Rotation-symmetric restriction` | `restricting to functions invariant under cyclic shift of the inputs reduces the search space from 2**N to 2**(g_n), g_n = (1/n)*sum_(d \| n) phi(d)*2**(n/d) (60 orbits for n = 9, 2192 for n = 15); a 9-variable function with nonlinearity 241 was found in this class (Kavut, Maitra, Yucel; from memory)` |
| 803 | `54f73326` | `Rule` | `Construction instead of search for bent functions` | `Maiorana-McFarland (any permutation pi and any g), Dillon partial spreads, and Rothaus recursion give bent functions directly; verified at n = 6 and for the recursion from 4 to 6 variables` |
| 804 | `ab8852cd` | `Rule` | `Exhaustive classification limits` | `counting by brute force is feasible up to n = 4 (65536 functions, 896 bent); n = 6 (5425430528 bent) and n = 8 (99270589265934370305785861242880 bent, OEIS A004491) are obtained by classification under the affine group, not enumeration` |
| 805 | `793299fb` | `Rule` | `Balanced high-nonlinearity functions` | `start from bent functions (nl optimal but unbalanced) and modify a few points, or from plateaued functions with the desired number of zero spectrum values, then repair balance by flipping truth-table entries guided by the spectrum` |
| 806 | `48ecc1d9` | `Rule` | `Resilience-constrained search` | `restrict candidate spectra to W(a) = 0 for wt(a) <= m and divisibility by 2**(m+2) (Sarkar-Maitra, verified n <= 4); the divisibility lowers the number of reachable values of the objective` |


#### P11.C08 Certification and Error Control  (leaves 807..817, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 807 | `c3ff4f38` | `Rule` | `Exact integer pipeline` | `with integer inputs bounded by M the FWHT is exact in 64-bit integers whenever N*M < 2**63; use this rather than floating point whenever the data are integers` |
| 808 | `334d6f53` | `Rule` | `Round-trip check` | `apply the transform twice and compare with N times the input; any single arithmetic fault is detected, cost one extra FWHT` |
| 809 | `712e4b85` | `Rule` | `Parseval check` | `sum X[k]**2 must equal N*sum x[n]**2 exactly for integer data` |
| 810 | `b35a870e` | `Rule` | `Checksum checks (algorithm-based fault tolerance)` | `X[0] = sum x[n] and sum_k X[k] = N*x[0] each cost O(N) and catch single-output faults without a second transform; for integer data every X[k] must have the parity of X[0]` |
| 811 | `953e88f2` | `Rule` | `Floating-point error bound` | `componentwise error at most gamma_m*sum \|x[n]\| with gamma_m = m*u/(1 - m*u) (measured 4.9e-15 against bound 1.1e-13 at N = 256); a posteriori, use the residual of the round trip` |
| 812 | `cd30660d` | `Rule` | `Interval inputs` | `for data with \|delta x_j\| <= eta the output error is at most N*eta in every component and exactly sqrt(N)*\|\|delta x\|\|_2 in the 2-norm (orthogonality), with no further growth from the algorithm` |
| 813 | `5ee04aeb` | `Rule` | `Certified Hadamard property` | `H*H**T = n*I over the integers is a proof; for very large n the randomised sign-vector test above reduces the cost to O(n**2) at the price of one-sided error` |
| 814 | `bd331222` | `Rule` | `Certified spectrum claims for Boolean functions` | `nonlinearity, bentness and resilience orders follow from the exact integer spectrum, so no tolerance is needed; verification cost O(n*2**n) for the spectrum and O(2**n) for the property check` |
| 815 | `a616f644` | `Rule` | `Two-method comparison` | `for an uncertain implementation compare the FWHT result with the direct definition on a few random output indices (N-1 additions each) or with the sparse-recovery output on its support` |
| 816 | `9f4dc1b0` | `Rule` | `Counterexample to naive sparsity assumptions` | `a spectrum with N/2 equal coefficients (for example a bent function, all 2**n coefficients of equal magnitude) has no sparse approximation, so hashing methods fail and the dense FWHT is the only exact route` |
| 817 | `fc24bad1` | `Rule` | `Failure case of sampling methods` | `functions with large L1 spectral norm (bent functions have L1 norm 2**(n/2)) need Maurey sample counts L**2/eps**2 = 2**n/eps**2, no better than evaluating the whole function` |


#### P11.C09 Additional Advanced Fallback Techniques  (leaves 818..834, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 818 | `4fe8617e` | `Rule` | `Compressed-sensing recovery of the spectrum` | `from m random samples of f solve y = A*F with A the m x N submatrix of H_N, by orthogonal matching pursuit or l1 minimisation; the columns of A have equal norm sqrt(m) and mutual coherence at most the largest off-diagonal correlation of random sign patterns, of order sqrt(log N / m)` |
| 819 | `b7f082f0` | `Rule` | `Orthogonal matching pursuit cost` | `K iterations each costing one correlation A**T*r, computable by one FWHT after zero-filling the m measured positions, so O(K*N*log N) total against O(K*N*m) for explicit correlations` |
| 820 | `324907e6` | `Rule` | `Zero-filled FWHT as the correlation step` | `the vector A**T*y is the WHT of the signal with the unmeasured entries set to 0 (restricted to the sampled index set), an exact identity rather than an approximation` |
| 821 | `3227ac3d` | `Rule` | `Support estimation from heavy-hitter counts` | `the number of nonzero Walsh coefficients of a plateaued function is exactly 2**(n-s); of a k-junta at most 2**k; use these to size the number of hash bins B >= c*K with c about 1.23 for three stages (from the peeling threshold above)` |
| 822 | `36d787fa` | `Rule` | `Spectrum truncation by level` | `for pseudo-Boolean fitness landscapes keep only coefficients of order at most k, at most sum_(i<=k) C(n,i) of them (211 for n = 20, k = 2; 1351 for k = 3), the usual low-order epistasis approximation` |
| 823 | `e56e58cf` | `Rule` | `Order-by-order thresholding` | `estimate the weight by level W**d from random pairs (x, y) of rho-correlated points through Stab_rho = sum rho**d*W**d at several rho, then fit the nonnegative weights (a Vandermonde-type system, ill-conditioned for large n)` |
| 824 | `52d0352c` | `Rule` | `Dyadic-shift-invariant features` | `use the Walsh power spectrum X[k]**2 (invariant under XOR shifts) or the rapid transform (invariant under cyclic shifts) instead of the raw coefficients when the data have unknown shift` |
| 825 | `5264fee0` | `Rule` | `Meet-in-the-middle for autocorrelation conditions` | `split four-sequence conditions into two pair sums and join by hashing; time and memory O(2**(n+1)) hash entries for n-length circulant pairs instead of O(4**n) pair enumeration` |
| 826 | `13afb5a7` | `Rule` | `Early rejection by sum rule` | `for any candidate quadruple the condition A(0)+B(0)+C(0)+D(0) squared must equal 4n in the Williamson case (sum of squares of the four row sums equals 4n), a cheap necessary test applied before any autocorrelation is computed` |
| 827 | `e1a5e397` | `Rule` | `Randomised verification of the orthogonality of a very large Hadamard matrix` | `choose r random sign vectors v and test H*(H**T*v) = n*v; a wrong matrix passes one vector with probability at most 1/2, so r = 40 gives error below 1e-12` |
| 828 | `e099ff7d` | `Rule` | `Universal-threshold denoising in the Walsh domain` | `for y = x + e with e white of variance sigma**2, transform with the orthonormal WHT, zero coefficients below sigma*sqrt(2*ln N) and invert; orthogonality keeps the noise white so the Donoho-Johnstone risk bound applies (from memory)` |
| 829 | `0eda92d9` | `Rule` | `Block-sparse peeling` | `when the heavy frequencies form a subspace coset (as for plateaued functions) hash with V chosen to contain the annihilator so that all members of one coset share a bin, reducing the effective sparsity K to the number of cosets` |
| 830 | `09815881` | `Rule` | `Partial-spread and linear-structure detection` | `a nonzero a with \|r_f(a)\| = 2**n is found from the autocorrelation r_f = 2**(-n)*WHT(W_f**2) in two FWHTs, a cheaper test than scanning all a with 2**n evaluations each` |
| 831 | `c50dbe80` | `Rule` | `Two-sided error budget` | `for an approximation g of f with \|\|f - g\|\|_2**2 = eps the sign-rounded function differs from f in at most a fraction eps of the points, so Maurey sampling with K = L**2/eps terms controls the Hamming error of the rounded function` |
| 832 | `7d0a60b5` | `Rule` | `Bin-count rule of thumb` | `to keep the singleton probability (1 - 1/B)**(K-1) above 0.72 use B = 16 bins per stage for K = 6, and scale B proportionally to K (B = 16 gives 0.7242 for K = 6)` |
| 833 | `c3f0e6fe` | `Rule` | `Recovery-failure diagnostic` | `after peeling, a nonzero residual in any bin signals an unresolved multiton; adding one more hash stage costs (n+1)*B samples and resolves it with high probability` |
| 834 | `536ea2ea` | `Rule` | `Choice between sparse and dense` | `the sparse method wins when (n+1)*B*stages is below N, for example 624 samples against 4096 at n = 12 with K = 6; the dense FWHT wins once K*log(N) approaches N` |


# 17. REGENERATION
Rebuild `.vwht` from `walsh-hadamard-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
