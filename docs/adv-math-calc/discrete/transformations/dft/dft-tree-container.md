# DISCRETE FOURIER TRANSFORM TREE CONTAINER — `DftTree` (`$std::tree::dft`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `dft-transforms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::dft` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1110 entries** of [`dft-transforms.md`](./dft-transforms.md) (371 table rows + 739 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16201..E16208` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a finite sequence, a convention, a property or a size, what is its DFT/IDFT result, which property or theorem applies, and with what exactness and conditions?"*

```mermaid
flowchart LR
    CAT["dft-transforms.md<br/>(1110 entries)"] --> BLD["DftTreeBuilder"] --> V[".vdft (mmap, CRC32C)"] --> TREE["DftTree"] --> EMIT["DftEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **18 Parts**, **53 Chapters**, **86 Groups**, **1110 Leaves** (739 rules + 371 rows), **158 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **19368 B (~18.9 KiB)**; Cold (Tier 4) = 16N: 17760 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: DftLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: DftBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: DftLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vdft` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`DftEpochGuard`); `.vdft` magic `"VDFT"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16201..E16208`)
```vetra
$struct: $state_dfttree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_dfttree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_dfttree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_dfttree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_dfttree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_dfttree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_dfttree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "dft_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dfttree_empty;
    $transition: ($from <- &$state_dfttree_empty,          $to <- &$state_dfttree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_dfttree_ingesting; }
    $transition: ($from <- &$state_dfttree_ingesting,      $to <- &$state_dfttree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_dfttree_canonicalizing; }
    $transition: ($from <- &$state_dfttree_canonicalizing, $to <- &$state_dfttree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_dfttree_phf_building; }
    $transition: ($from <- &$state_dfttree_phf_building,   $to <- &$state_dfttree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_dfttree_frozen_ready; }
    $transition: ($from <- &$state_dfttree_empty,          $to <- &$state_dfttree_mmap_readonly,  $guard <- (vdft_opened == true))            { $current_state <- &$state_dfttree_mmap_readonly; }
    $transition: ($from <- &$state_dfttree_mmap_readonly,  $to <- &$state_dfttree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_dfttree_corrupted; }
}
$struct: DftRuleNotFound        { u32 code <- 16201u; str error_id <- "E16201"; str head; str message; }
$struct: DftOutsideValidity     { u32 code <- 16202u; str error_id <- "E16202"; u32 leaf; str validity_note; str message; }
$struct: DftCatalogCorruptError { u32 code <- 16208u; str error_id <- "E16208"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { DftLeafHot, DftBranchRecord, DftLeafCold,
               $state_dfttree_empty, $state_dfttree_ingesting, $state_dfttree_canonicalizing, $state_dfttree_phf_building, $state_dfttree_frozen_ready, $state_dfttree_mmap_readonly, $state_dfttree_corrupted,
               DftRuleNotFound, DftOutsideValidity, DftCatalogCorruptError },
    $stmac:  { dft_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`dft-transforms.md`](./dft-transforms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **DEFINITIONS AND CONVENTIONS** | 0 | 169 | 169 |
| P01.C01 | Core Definitions | 0 | 24 | 24 |
| P01.C02 | W_N Powers and Identities | 24 | 66 | 42 |
| P01.C03 | Roots-of-Unity Sums | 66 | 94 | 28 |
| P01.C04 | Trigonometric, Cotangent and Rational Sums over Roots of Unity | 94 | 119 | 25 |
| P01.C05 | DFT Matrix F_N | 119 | 156 | 37 |
| P01.C06 | Library and Software Conventions | 156 | 169 | 13 |
| **P02** | **THE INVERSE DFT: PROOF AND CONDITIONS** | 169 | 211 | 42 |
| P02.C01 | Inversion Theorem and Proof | 169 | 192 | 23 |
| P02.C02 | Conditions, Edge Cases and Non-Invertibility | 192 | 211 | 19 |
| **P03** | **PROPERTY TABLE (CIRCULAR INDEX CONVENTIONS)** | 211 | 291 | 80 |
| P03.C01 | Fundamental Properties | 211 | 247 | 36 |
| P03.C02 | Differences, Sums and Calculus Analogues | 247 | 265 | 18 |
| P03.C03 | Index Maps and Rearrangements | 265 | 283 | 18 |
| P03.C04 | Weighted Sequences, Bluestein Identity and Spectral Differentiation Matrices | 283 | 291 | 8 |
| **P04** | **SYMMETRY CLASSES AND STORAGE OF REAL DFTS** | 291 | 354 | 63 |
| P04.C01 | Symmetry Definitions and Four-Class Table | 291 | 335 | 44 |
| P04.C02 | Storage and Packing of Real DFTs | 335 | 354 | 19 |
| **P05** | **PARSEVAL, PLANCHEREL AND ENERGY RELATIONS** | 354 | 398 | 44 |
| P05.C01 | Parseval and Plancherel | 354 | 375 | 21 |
| P05.C02 | Energy Relations and Spectral Estimates | 375 | 398 | 23 |
| **P06** | **CIRCULAR CONVOLUTION, CORRELATION AND PRODUCT THEOREMS** | 398 | 481 | 83 |
| P06.C01 | Convolution Theorems | 398 | 430 | 32 |
| P06.C02 | Correlation Theorems | 430 | 449 | 19 |
| P06.C03 | Circulant and Related Matrices | 449 | 464 | 15 |
| P06.C04 | Roots-of-Unity Filters and Combinatorial, Graph and Probability Bridges | 464 | 481 | 17 |
| **P07** | **EIGEN-STRUCTURE OF THE DFT MATRIX** | 481 | 550 | 69 |
| P07.C01 | Eigenvalues and Multiplicities | 481 | 509 | 28 |
| P07.C02 | Projectors and Eigenvectors | 509 | 528 | 19 |
| P07.C03 | Commuting Matrices and Discrete Hermite Functions | 528 | 536 | 8 |
| P07.C04 | Fractional Powers and the Fractional DFT | 536 | 550 | 14 |
| **P08** | **DFT PAIRS FOR NAMED FINITE SEQUENCES** | 550 | 628 | 78 |
| P08.C01 | Basic Pairs Table | 550 | 628 | 78 |
| **P09** | **WINDOW FUNCTIONS: EXACT DFT FORMS AND LEAKAGE CONSTANTS** | 628 | 697 | 69 |
| P09.C01 | Window Definitions and Metrics | 628 | 673 | 45 |
| P09.C02 | Windowed Tones and Window Sums | 673 | 697 | 24 |
| **P10** | **ZERO PADDING, RESOLUTION, LEAKAGE AND THE PICKET-FENCE EFFECT** | 697 | 734 | 37 |
| P10.C01 | Zero Padding and Bin Spacing | 697 | 712 | 15 |
| P10.C02 | Leakage and the Picket-Fence Effect | 712 | 726 | 14 |
| P10.C03 | Frequency Estimation from the DFT | 726 | 734 | 8 |
| **P11** | **SAMPLING-THEORY LINKS: DTFT, ALIASING AND INTERPOLATION** | 734 | 781 | 47 |
| P11.C01 | DFT as Samples of the DTFT | 734 | 748 | 14 |
| P11.C02 | Aliasing and Sampling Relations | 748 | 765 | 17 |
| P11.C03 | Exact Correspondences with the DFS, Continuous FT, Z and Laplace Transforms | 765 | 781 | 16 |
| **P12** | **DFT OVER Z_N, FINITE ABELIAN GROUPS AND FINITE FIELDS** | 781 | 818 | 37 |
| P12.C01 | Group Fourier Transform on Z_N and Finite Abelian Groups | 781 | 803 | 22 |
| P12.C02 | DFT over Rings and Finite Fields | 803 | 818 | 15 |
| **P13** | **DFT OF SMALL SIZES N = 1..16 AND 32** | 818 | 902 | 84 |
| P13.C01 | Small-Size Tables (N = 1..16 and 32) | 818 | 902 | 84 |
| **P14** | **NUMBER-THEORETIC STRUCTURE: GAUSS SUMS, RAMANUJAN SUMS, RADER** | 902 | 944 | 42 |
| P14.C01 | Quadratic Gauss Sums | 902 | 921 | 19 |
| P14.C02 | Ramanujan Sums and Divisor Structure | 921 | 938 | 17 |
| P14.C03 | Rader's Algorithm Link and Prime Lengths | 938 | 944 | 6 |
| **P15** | **UNCERTAINTY PRINCIPLES** | 944 | 965 | 21 |
| P15.C01 | Support Uncertainty Principles | 944 | 958 | 14 |
| P15.C02 | Entropic and Variance Uncertainty Principles | 958 | 965 | 7 |
| **P16** | **NUMERICAL CONDITIONING AND ERROR MODELS** | 965 | 995 | 30 |
| P16.C01 | Conditioning of the Transform | 965 | 974 | 9 |
| P16.C02 | Floating-Point Error Models | 974 | 995 | 21 |
| **P17** | **RELATIONS TO THE DCT AND DHT (POINTERS TO SIBLING CATALOGS)** | 995 | 1010 | 15 |
| P17.C01 | Brief Relations to Real Transforms | 995 | 1010 | 15 |
| **P18** | **FALLBACK AND APPROXIMATION METHODS: DFT** | 1010 | 1110 | 100 |
| P18.C01 | Diagnosis: choosing a DFT algorithm when the plain radix-2 FFT does not apply | 1010 | 1016 | 6 |
| P18.C02 | Mixed-radix and prime-length algorithms | 1016 | 1031 | 15 |
| P18.C03 | Huge sizes, memory hierarchy and parallel FFT | 1031 | 1040 | 9 |
| P18.C04 | Sparse spectra and parametric spectral estimation | 1040 | 1052 | 12 |
| P18.C05 | Non-uniform data and NUFFT | 1052 | 1065 | 13 |
| P18.C06 | Fixed point, low precision and numerical accuracy | 1065 | 1076 | 11 |
| P18.C07 | Approximate, pruned and partial DFTs | 1076 | 1088 | 12 |
| P18.C08 | Low-rank and butterfly approximations of Fourier-like operators | 1088 | 1094 | 6 |
| P18.C09 | Diagnostics, failure modes and certification | 1094 | 1110 | 16 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `dft-transforms.md`, 1360 lines, SHA-256 `c0ac207e6c458b691b8a4af2a23e9e17eb08dc4303e23a7214d7e914634f1fff` |
| Table rows parsed | 371 |
| Rule lines parsed | 739 |
| **Leaves emitted below** | **1110** |
| Source pipe-lines accounted for | 428 = 371 rows + 739 rule rows + 9 header rows + 9 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1110 of 1110 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — DEFINITIONS AND CONVENTIONS  (leaves 0..168)


#### P01.C01 Core Definitions  (leaves 0..23, 24 leaves)

> Scope: Exhaustive catalog of the one-dimensional Discrete Fourier Transform (DFT) and its inverse on sequences of length N: definitions and all normalisation, sign and angular conventions; the DFT matrix F_N, powers and identities of W_N, roots-of-unity sums; the inverse DFT with proof and conditions; every property with exact circular index conventions (linearity, circular shift, modulation, reversal, conjugation, duality, decimation, zero stuffing, periodic extension, differences and sums); symmetry classes (real, imaginary, even, odd, Hermitian, storage of real DFTs); Parseval and Plancherel; circular convolution, correlation and product theorems; eigen-structure of F_N (eigenvalues with multiplicities for every N mod 4, eigenvectors, projectors, fractional powers); DFT pairs of all named finite sequences (impulses, exponentials on and off bin with Dirichlet-kernel magnitudes, sinusoids, pulses, geometric, ramp, chirp, Kronecker products); window functions with exact DFT forms and leakage constants; zero padding, resolution, leakage, picket fence; links to the DTFT, DFS, continuous FT, Z-transform and Laplace transform and aliasing; the DFT over Z_N, finite abelian groups and finite fields at definition level; explicit DFTs of sizes N = 1..16 and 32; Gauss sums, Ramanujan sums and the Rader link; uncertainty principles (Donoho-Stark, Tao, Biro); numerical conditioning and error models; brief pointers to the DCT and DHT. Conventions used throughout: W_N = e**(-2*pi*i/N), X[k] = sum_(n=0..N-1) x[n]*W_N**(n*k), indices n, k in Z_N (mod N), "mod N" always means the least non-negative residue.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `ee2784e6` | `Rule` | `DFT (unnormalised, engineering sign): X[k]` | `sum_(n=0..N-1) x[n]*e**(-2*pi*i*n*k/N), k = 0..N-1 (N >= 1, x in C**N)` |
| 1 | `b9afbcf8` | `Rule` | `IDFT (1/N-scaled inverse): x[n]` | `(1/N)*sum_(k=0..N-1) X[k]*e**(2*pi*i*n*k/N), n = 0..N-1` |
| 2 | `e5015a66` | `Rule` | `Unitary DFT: X_u[k]` | `(1/sqrt(N))*sum_(n=0..N-1) x[n]*e**(-2*pi*i*n*k/N), inverse x[n] = (1/sqrt(N))*sum_(k=0..N-1) X_u[k]*e**(2*pi*i*n*k/N)` |
| 3 | `e1d9c05b` | `Rule` | `Symmetric-scaling choice` | `any pair of scale factors (a, b) with a*b = 1/N gives a valid forward/inverse pair (forward scale a, inverse scale b); a = 1, b = 1/N engineering; a = b = 1/sqrt(N) unitary; a = 1/N, b = 1 physics/statistics style` |
| 4 | `0ba47439` | `Rule` | `Positive-exponent forward convention: X_+[k]` | `sum_(n=0..N-1) x[n]*e**(+2*pi*i*n*k/N), equal to X[-k mod N] of the engineering DFT, equal to conj(DFT of conj(x))` |
| 5 | `580984a1` | `Rule` | `Sign-convention conversion: X_+[k]` | `X[(N - k) mod N] -> N*IDFT(x)[k] (positive-exponent forward transform equals N times the engineering inverse transform)` |
| 6 | `59638617` | `Rule` | `Matlab/NumPy/FFTW convention` | `fft(x)[k] = sum_(n=0..N-1) x[n]*e**(-2*pi*i*n*k/N) with zero-based k, ifft carries 1/N (NumPy norm="backward" default; Matlab indexes from 1 but the formula is the same shifted)` |
| 7 | `8548a4f7` | `Rule` | `Orthonormal option in NumPy` | `norm="ortho" gives the unitary DFT in both directions; norm="forward" puts 1/N on the forward transform` |
| 8 | `4e2936e1` | `Rule` | `Angular frequency of bin k: omega_k` | `2*pi*k/N rad/sample, k = 0..N-1 (bins k and k - N are the same bin)` |
| 9 | `38838c93` | `Rule` | `Physical frequency of bin k: f_k` | `k*fs/N Hz for a sample rate fs (bins k > N/2 represent the negative frequencies (k - N)*fs/N)` |
| 10 | `434c7b1e` | `Rule` | `Bin spacing: delta_f` | `fs/N = 1/(N*T_s) = 1/T_window Hz, delta_omega = 2*pi/N` |
| 11 | `ccc96cdb` | `Rule` | `Nyquist bin` | `k = N/2 exists only for even N, frequency fs/2, its twiddle e**(-i*pi*n) = (-1)**n` |
| 12 | `61e7293f` | `Rule` | `Index domain` | `x and X are functions on Z_N, extended N-periodically; x[n + N] = x[n], X[k + N] = X[k]` |
| 13 | `38ad2b64` | `Rule` | `Time-index shift convention` | `the DFT of a sequence indexed n = -M..M (N = 2M + 1) equals the DFT of its periodic rotation up to the phase factor W_N**(-M*k) after ifftshift` |
| 14 | `56183841` | `Rule` | `Centred DFT (zero-frequency in centre): X_c[k]` | `sum_(n=-N/2..N/2-1) x[n]*e**(-2*pi*i*n*k/N), k = -N/2..N/2-1 (N even), the index set of fftshift` |
| 15 | `acabb73f` | `Rule` | `fftshift index map` | `fftshift moves bin k to (k + floor(N/2)) mod N; ifftshift moves bin k to (k - floor(N/2)) mod N (they coincide for even N, differ by one for odd N)` |
| 16 | `02fab667` | `Rule` | `Zero-frequency (DC) bin: X[0]` | `sum_(n=0..N-1) x[n] = N*mean(x)` |
| 17 | `3f84d0fa` | `Rule` | `Last-sample relation: sum_(k=0..N-1) X[k]` | `N*x[0]` |
| 18 | `0ff0bde2` | `Rule` | `Half-sample (centred-grid) DFT: Y[k]` | `sum_(n=0..N-1) x[n]*e**(-2*pi*i*(n + 1/2)*k/N) = e**(-i*pi*k/N)*X[k] (the grid-shift phase; relates to DCT/DST definitions)` |
| 19 | `48b7b260` | `Rule` | `Compact operator form` | `X = F_N x with (F_N)[k, n] = W_N**(k*n) and x = (1/N)*conj(F_N) X` |
| 20 | `f4d2e303` | `Rule` | `Physics normalisation (sqrt) mnemonic` | `quantum-mechanics position/momentum basis change on Z_N uses the unitary DFT because it preserves the l2 norm` |
| 21 | `dec8d821` | `Rule` | `DFT length restriction` | `defined for every integer N >= 1 (no power-of-two requirement; fast algorithms exist for all N, see sibling FFT catalog)` |
| 22 | `b856fc67` | `Rule` | `Trivial size N = 1: X[0]` | `x[0] (F_1 = [1])` |
| 23 | `c1e2df7f` | `Rule` | `Size N = 2: X[0]` | `x[0] + x[1], X[1] -> x[0] - x[1] (F_2 = [[1, 1], [1, -1]], the Hadamard matrix, unitary after 1/sqrt(2))` |


#### P01.C02 W_N Powers and Identities  (leaves 24..65, 42 leaves)

| ord | key | kind | expression | value and conditions |
|---:|:---|:---|:---|:---|
| | | | **Definition and basic values** | |
| 24 | `8dfcc97f` | `Row` | `W_N` | `e**(-2*pi*i/N) = cos(2*pi/N) - i*sin(2*pi/N), a primitive N-th root of unity` |
| 25 | `c8697523` | `Row` | `W_N**N` | `1 (N >= 1)` |
| 26 | `a9f93453` | `Row` | `W_N**(N/2)` | `-1 (N even)` |
| 27 | `ce087789` | `Row` | `W_N**(N/4)` | `-i (N divisible by 4)` |
| 28 | `5595e880` | `Row` | `W_N**(3*N/4)` | `i (N divisible by 4)` |
| 29 | `d5ea6f0d` | `Row` | `W_N**(N/8)` | `e**(-i*pi/4) = (1 - i)/sqrt(2) (N divisible by 8)` |
| 30 | `6e4b5494` | `Row` | `W_N**(m + N)` | `W_N**m (periodicity in the exponent, m integer)` |
| 31 | `c3627747` | `Row` | `W_N**(m + N/2)` | `-W_N**m (N even)` |
| 32 | `97940ee2` | `Row` | `W_N**(-m)` | `conj(W_N**m) = W_N**(N - m)` |
| 33 | `725a4486` | `Row` | `\|W_N**m\|` | `1 for all integer m` |
| 34 | `67f9abba` | `Row` | `W_N**m * W_N**n` | `W_N**(m + n)` |
| 35 | `42304273` | `Row` | `(W_N**m)**n` | `W_N**(m*n)` |
| 36 | `a4bf941a` | `Row` | `W_N**(m*n) at fixed N` | `symmetric in m and n (the DFT matrix is symmetric: F_N**T = F_N)` |
| | | | **Decimation and scaling identities** | |
| 37 | `26ba92a0` | `Row` | `W_(a*N)**(a*m)` | `W_N**m (a >= 1 integer; cancellation lemma used in Cooley-Tukey)` |
| 38 | `e469a137` | `Row` | `W_N**2` | `W_(N/2) (N even; halving lemma)` |
| 39 | `89a7f1fe` | `Row` | `W_(N/2)**m` | `W_N**(2*m) (N even)` |
| 40 | `d28baad1` | `Row` | `W_N**(m + N/2) for the radix-2 butterfly` | `-W_N**m (twiddle sign flip, N even)` |
| 41 | `fb3be1fc` | `Row` | `W_N**(m*(N - 1))` | `W_N**(-m) (since W_N**(m*N) = 1)` |
| 42 | `7c033401` | `Row` | `W_N**(k*(n + N))` | `W_N**(k*n) (periodic in n and k)` |
| 43 | `30e4a19a` | `Row` | `W_(N1*N2)**(N2)` | `W_(N1)` |
| 44 | `08e6a139` | `Row` | `W_(N1*N2)**(N1)` | `W_(N2)` |
| 45 | `a4937fcc` | `Row` | `W_N**(n**2/2) = e**(-i*pi*n**2/N)` | `N-periodic in n when N is even; for N odd it changes sign under n -> n + N, so its period is 2*N` |
| 46 | `05201b16` | `Row` | `W_N**(n*(n + N)/2) = e**(-i*pi*n*(n + N)/N) = (-1)**n*e**(-i*pi*n**2/N)` | `N-periodic in n for every N (the odd-length repair of the chirp, used for Zadoff-Chu sequences)` |
| | | | **Real and imaginary parts** | |
| 47 | `ac3c0606` | `Row` | `Re(W_N**m)` | `cos(2*pi*m/N)` |
| 48 | `6b093199` | `Row` | `Im(W_N**m)` | `-sin(2*pi*m/N)` |
| 49 | `1ca562d4` | `Row` | `W_N**m + W_N**(-m)` | `2*cos(2*pi*m/N)` |
| 50 | `2932598e` | `Row` | `W_N**m - W_N**(-m)` | `-2*i*sin(2*pi*m/N)` |
| 51 | `0b8585b8` | `Row` | `1 - W_N**m` | `2*i*sin(pi*m/N)*e**(-i*pi*m/N) (m not multiple of N: modulus 2*sin(pi*m/N))` |
| 52 | `64db32e6` | `Row` | `1 + W_N**m` | `2*cos(pi*m/N)*e**(-i*pi*m/N)` |
| 53 | `1cecf9d0` | `Row` | `\|1 - W_N**m\|` | `2*\|sin(pi*m/N)\| (all integers m)` |
| 54 | `c2293e3b` | `Row` | `arg(1 - W_N**m)` | `pi/2 - pi*m/N for 0 < m < N` |
| | | | **Minimal polynomial facts** | |
| 55 | `1a1b6c4e` | `Row` | `Minimal polynomial of W_N over Q` | `Phi_N(x), the N-th cyclotomic polynomial, degree phi(N)` |
| 56 | `8a033a57` | `Row` | `prod_(m=0..N-1) (x - W_N**m)` | `x**N - 1` |
| 57 | `886a5914` | `Row` | `prod_(m=1..N-1) (x - W_N**m)` | `1 + x + x**2 + ... + x**(N-1) = (x**N - 1)/(x - 1)` |
| 58 | `e3ca6a03` | `Row` | `prod_(m=1..N-1) (1 - W_N**m)` | `N (evaluate the previous line at x = 1)` |
| 59 | `fb637cd6` | `Row` | `prod_(m=1..N-1) \|1 - W_N**m\|` | `N, hence prod_(m=1..N-1) 2*sin(pi*m/N) = N` |
| 60 | `95f802fd` | `Row` | `prod_(m=1..N-1) sin(pi*m/N)` | `N/2**(N-1)` |
| 61 | `5d9170ce` | `Row` | `prod_(m=0..N-1) (x - a*W_N**m)` | `x**N - a**N` |
| 62 | `0399bfa6` | `Row` | `prod_(m=0..N-1) (1 + W_N**m)` | `0 if N is even; 2 if N is odd` |
| 63 | `4a702b2f` | `Row` | `sum_(m=0..N-1) W_N**m` | `0 for N >= 2 (1 for N = 1)` |
| 64 | `baeef38b` | `Row` | `Field of definition` | `Q(W_N) = Q(e**(2*pi*i/N)), a Galois extension of Q of degree phi(N) with group (Z/N)*` |
| 65 | `7cbed867` | `Row` | `Entries of F_N for prime N` | `all in Z[W_N]; DFT of an integer sequence has entries in the ring of cyclotomic integers Z[W_N]` |


#### P01.C03 Roots-of-Unity Sums  (leaves 66..93, 28 leaves)

| ord | key | kind | expression | value and conditions |
|---:|:---|:---|:---|:---|
| | | | **Orthogonality sums** | |
| 66 | `9ebdaa35` | `Row` | `sum_(n=0..N-1) W_N**(n*k)` | `N if k = 0 mod N, 0 otherwise (k integer)` |
| 67 | `f69dfbe3` | `Row` | `sum_(n=0..N-1) W_N**(n*(k - l))` | `N*delta[(k - l) mod N] (orthogonality of DFT basis vectors)` |
| 68 | `787b3e31` | `Row` | `sum_(n=0..N-1) e**(2*pi*i*n*(k - l)/N)` | `N*delta[(k - l) mod N]` |
| 69 | `799f29fd` | `Row` | `sum_(k=0..N-1) W_N**(k*(n - m))` | `N*delta[(n - m) mod N] (completeness)` |
| 70 | `40386c3c` | `Row` | `sum_(n=0..N-1) cos(2*pi*n*k/N)` | `N if k = 0 mod N, 0 otherwise` |
| 71 | `327589ad` | `Row` | `sum_(n=0..N-1) sin(2*pi*n*k/N)` | `0 for every integer k` |
| 72 | `e99eba1e` | `Row` | `sum_(n=0..N-1) cos(2*pi*n*k/N)**2` | `N/2 if 2*k != 0 mod N; N if 2*k = 0 mod N (k integer)` |
| 73 | `474a7c5d` | `Row` | `sum_(n=0..N-1) sin(2*pi*n*k/N)**2` | `N/2 if 2*k != 0 mod N; 0 if 2*k = 0 mod N` |
| 74 | `1b90fe56` | `Row` | `sum_(n=0..N-1) cos(2*pi*n*k/N)*cos(2*pi*n*l/N)` | `N/2*(delta[k - l] + delta[k + l]) (indices mod N, with k - l and k + l read mod N)` |
| 75 | `20342e9e` | `Row` | `sum_(n=0..N-1) sin(2*pi*n*k/N)*sin(2*pi*n*l/N)` | `N/2*(delta[k - l] - delta[k + l]) (indices mod N)` |
| 76 | `b9116313` | `Row` | `sum_(n=0..N-1) cos(2*pi*n*k/N)*sin(2*pi*n*l/N)` | `0 for all integer k, l` |
| | | | **Weighted and partial sums** | |
| 77 | `2e988141` | `Row` | `sum_(n=0..N-1) n*W_N**(n*k)` | `N/(W_N**k - 1) for k != 0 mod N; N*(N - 1)/2 for k = 0` |
| 78 | `0b3dcfd9` | `Row` | `sum_(n=0..N-1) n**2*W_N**(n*k)` | `N**2/(W_N**k - 1) - 2*N*W_N**k/(W_N**k - 1)**2 for k != 0 mod N` |
| 79 | `0e0d94af` | `Row` | `sum_(n=0..L-1) W_N**(n*k)` | `(1 - W_N**(L*k))/(1 - W_N**k) for k != 0 mod N, L for k = 0 mod N (geometric partial sum)` |
| 80 | `17ff96ed` | `Row` | `sum_(n=0..L-1) W_N**(n*k) in modulus` | `\|sin(pi*L*k/N)/sin(pi*k/N)\| for k != 0 mod N` |
| 81 | `5c505c84` | `Row` | `sum_(n=0..N-1) (-1)**n*W_N**(n*k)` | `N*delta[(k - N/2) mod N] (N even)` |
| 82 | `c193a82a` | `Row` | `sum_(n=0..N/2-1) W_N**(2*n*k)` | `(N/2)*delta[k mod (N/2)] (N even; sums over a half-length subgroup)` |
| 83 | `631e3f17` | `Row` | `sum_(n=0..N-1) W_N**(n*k)*W_N**(-n*l)` | `N*delta[(k - l) mod N]` |
| 84 | `9fb3dd10` | `Row` | `sum_(n=0..N-1) W_N**(n**2)` | `quadratic Gauss sum, see the Number-Theoretic part` |
| 85 | `4f6cbdb7` | `Row` | `sum_(k=0..N-1) k*W_N**(n*k)` | `N/(W_N**n - 1) for n != 0 mod N` |
| 86 | `17cb5df8` | `Row` | `sum_(n=0..N-1) W_N**(n*k)*(1 - W_N**(-n))` | `N*(delta[k mod N] - delta[(k - 1) mod N])` |
| 87 | `115bfc6e` | `Row` | `Dirichlet kernel identity` | `sum_(n=-M..M) e**(i*n*t) = sin((M + 1/2)*t)/sin(t/2), t not multiple of 2*pi; equals 2*M + 1 at t = 0 mod 2*pi` |
| 88 | `50013172` | `Row` | `Fejer kernel identity` | `sum_(n=-(L-1)..(L-1)) (1 - \|n\|/L)*e**(i*n*t) = (1/L)*(sin(L*t/2)/sin(t/2))**2` |
| 89 | `fced28e7` | `Row` | `Multiplicity of N-th roots of unity` | `the N points W_N**m, m = 0..N-1 are the N distinct solutions of z**N = 1` |
| 90 | `b159f9f0` | `Row` | `Power sums of roots` | `sum_(m=0..N-1) (W_N**m)**p = N if N divides p, else 0 (p integer)` |
| 91 | `4a41d589` | `Row` | `Power sums of roots, d-th powers of primitive` | `sum over m coprime to N of W_N**(m*p) = c_N(p), the Ramanujan sum` |
| 92 | `d300a998` | `Row` | `Moebius inversion form` | `sum over primitive N-th roots z of z = mu(N) (Moebius function)` |
| 93 | `c6c27097` | `Row` | `Sum of squared moduli of sums` | `sum_(k=0..N-1) \|sum_(n=0..N-1) a[n]*W_N**(n*k)\|**2 = N*sum_(n) \|a[n]\|**2 (Parseval seed)` |


#### P01.C04 Trigonometric, Cotangent and Rational Sums over Roots of Unity  (leaves 94..118, 25 leaves)

| ord | key | kind | expression | closed form |
|---:|:---|:---|:---|:---|
| | | | **Cosecant and cotangent power sums** | |
| 94 | `2e7084a3` | `Row` | `sum_(k=1..N-1) 1/(1 - W_N**k)` | `(N - 1)/2` |
| 95 | `5a509ff3` | `Row` | `sum_(k=1..N-1) 1/(1 - W_N**k)**2` | `-(N - 1)*(N - 5)/12` |
| 96 | `2d61e4b8` | `Row` | `sum_(k=1..N-1) 1/\|1 - W_N**k\|**2` | `(N**2 - 1)/12` |
| 97 | `008ac9f3` | `Row` | `sum_(k=1..N-1) W_N**k/(1 - W_N**k)**2` | `-(N**2 - 1)/12` |
| 98 | `99c5c911` | `Row` | `sum_(k=1..N-1) 1/sin(pi*k/N)**2` | `(N**2 - 1)/3` |
| 99 | `9bc5cc37` | `Row` | `sum_(k=1..N-1) 1/sin(pi*k/N)**4` | `(N**2 - 1)*(N**2 + 11)/45` |
| 100 | `6d578a01` | `Row` | `sum_(k=1..N-1) cot(pi*k/N)` | `0` |
| 101 | `b8ad5549` | `Row` | `sum_(k=1..N-1) cot(pi*k/N)**2` | `(N - 1)*(N - 2)/3` |
| 102 | `b52b7505` | `Row` | `sum_(k=1..N-1) sin(pi*k/N)**2` | `N/2` |
| 103 | `8d1cb6cb` | `Row` | `prod_(k=1..N-1) cos(pi*k/N), N odd` | `(-1)**((N - 1)/2)/2**(N - 1) (and 0 for N even)` |
| 104 | `c922e12b` | `Row` | `prod_(k=0..N-1) (x - 2*cos(2*pi*k/N))` | `2*T_N(x/2) - 2 with T_N the Chebyshev polynomial of the first kind (characteristic polynomial of the cycle graph C_N)` |
| 105 | `e9f09410` | `Row` | `prod_(k=1..N-1) (2 - 2*cos(2*pi*k/N))` | `N**2 (hence the cycle C_N has N spanning trees: (1/N)*prod = N)` |
| | | | **Powers of cosines and generating-function sums** | |
| 106 | `4713f385` | `Row` | `sum_(k=0..N-1) cos(pi*k/N)**(2*p), integer 0 <= p < N` | `N*C(2*p, p)/4**p` |
| 107 | `20546274` | `Row` | `sum_(k=0..N-1) cos(2*pi*k/N)**m, integer m >= 0` | `N*2**(-m)*sum over j in 0..m with (m - 2*j) divisible by N of C(m, j)` |
| 108 | `a8611ef0` | `Row` | `sum_(k=0..N-1) cos(a + 2*pi*k/N), N >= 2` | `0 (any real a)` |
| 109 | `3a38078f` | `Row` | `sum_(k=0..N-1) cos(a + 2*pi*k/N)*cos(b + 2*pi*k/N), N >= 3` | `(N/2)*cos(a - b) (the three-phase identity)` |
| 110 | `0dfdc6fd` | `Row` | `sum_(k=0..N-1) 1/(1 - x*W_N**k), \|x\| < 1` | `N/(1 - x**N)` |
| 111 | `1acd5d83` | `Row` | `sum_(k=0..N-1) W_N**(j*k)/(1 - x*W_N**k), 0 <= j < N, \|x\| < 1` | `N*x**((N - j) mod N)/(1 - x**N)` |
| 112 | `44cfb6f8` | `Row` | `sum_(k=0..N-1) 1/(x - W_N**k), x not an N-th root of unity` | `N*x**(N - 1)/(x**N - 1)` |
| 113 | `e4e83055` | `Row` | `sum_(k=0..N-1) 1/(1 - 2*r*cos(2*pi*k/N) + r**2), 0 <= r < 1` | `N*(1 + r**N)/((1 - r**2)*(1 - r**N))` |
| 114 | `cf373fa5` | `Row` | `sum_(k=0..N-1) e**(z*cos(2*pi*k/N))` | `N*sum_(m in Z) I_(m*N)(z) with I the modified Bessel function` |
| 115 | `20a07f76` | `Row` | `sum_(k=0..N-1) e**(i*z*cos(2*pi*k/N))` | `N*sum_(m in Z) i**(m*N)*J_(m*N)(z) with J the Bessel function of the first kind` |
| | | | **Dedekind sums through the DFT** | |
| 116 | `655fa80c` | `Row` | `Dedekind sum s(h, N) = sum_(k=1..N-1) ((k/N))*((h*k/N)) with ((x)) = x - floor(x) - 1/2 for non-integer x and 0 otherwise, gcd(h, N) = 1` | `(1/(4*N))*sum_(k=1..N-1) cot(pi*k/N)*cot(pi*h*k/N)` |
| 117 | `2791d0ba` | `Row` | `s(1, N)` | `(N - 1)*(N - 2)/(12*N)` |
| 118 | `572e44ea` | `Row` | `Dedekind reciprocity, coprime positive h and k` | `s(h, k) + s(k, h) = -1/4 + (1/12)*(h/k + k/h + 1/(h*k))` |


#### P01.C05 DFT Matrix F_N  (leaves 119..155, 37 leaves)

| ord | key | kind | expression | statement and conditions |
|---:|:---|:---|:---|:---|
| | | | **Entries and structure** | |
| 119 | `9cbfed33` | `Row` | `Entry` | `(F_N)[k, n] = W_N**(k*n) = e**(-2*pi*i*k*n/N), rows and columns indexed 0..N-1` |
| 120 | `1b2f8433` | `Row` | `Symmetry` | `F_N**T = F_N (complex symmetric, not Hermitian for N > 2)` |
| 121 | `32925c6d` | `Row` | `Conjugate` | `conj(F_N) = F_N**H = F_N**(-1)*N (entries W_N**(-k*n))` |
| 122 | `9e1c054a` | `Row` | `Row and column 0` | `all ones` |
| 123 | `b2659f50` | `Row` | `Row k` | `the sampled complex exponential n -> W_N**(k*n), a vector of unit-modulus entries` |
| 124 | `0656b738` | `Row` | `Vandermonde form` | `F_N is the Vandermonde matrix of the nodes 1, W_N, W_N**2, ..., W_N**(N-1)` |
| 125 | `7a5f22aa` | `Row` | `Determinant of Vandermonde type` | `det F_N = prod_(0 <= j < k <= N-1) (W_N**k - W_N**j)` |
| 126 | `7e77015e` | `Row` | `Magnitude of the determinant` | `\|det F_N\| = N**(N/2)` |
| 127 | `78d109d3` | `Row` | `det of unitary DFT U_N = F_N/sqrt(N)` | `the product of its eigenvalues (+1, -1, -i, +i with the multiplicities of the eigen-structure part), a fourth root of unity depending on N mod 4` |
| 128 | `dfb5ead6` | `Row` | `Trace of F_N` | `sum_(n=0..N-1) W_N**(n**2) = (1 - i)*sqrt(N) for N = 0 mod 4, sqrt(N) for N = 1 mod 4, 0 for N = 2 mod 4, -i*sqrt(N) for N = 3 mod 4` |
| 129 | `e18cf755` | `Row` | `F_N squared` | `F_N**2 = N*P, P the reversal (flip) permutation matrix with P[k, n] = delta[(k + n) mod N]` |
| 130 | `251db1dd` | `Row` | `F_N fourth power` | `F_N**4 = N**2*I` |
| 131 | `4d6541c8` | `Row` | `F_N inverse` | `F_N**(-1) = (1/N)*conj(F_N) = (1/N)*F_N**H = (1/N)*F_N*P` |
| 132 | `5857f982` | `Row` | `Unitary DFT matrix` | `U_N = F_N/sqrt(N), U_N**H*U_N = I, U_N**4 = I, U_N**2 = P` |
| 133 | `88e1b843` | `Row` | `Rank and singular values` | `F_N has N singular values all equal to sqrt(N); condition number 1 for U_N` |
| 134 | `7356a38b` | `Row` | `Spectral norm` | `\|\|F_N\|\|_2 = sqrt(N); Frobenius norm \|\|F_N\|\|_F = N; \|\|U_N\|\|_2 = 1, \|\|U_N\|\|_F = sqrt(N)` |
| 135 | `f015e59a` | `Row` | `Operator norm l1 to l1` | `\|\|F_N\|\|_1 = N (maximum absolute column sum)` |
| 136 | `cc653b26` | `Row` | `Operator norm l1 to l-infinity` | `\|\|F_N\|\|_(1->inf) = 1 (maximum entry modulus)` |
| 137 | `27d49a1e` | `Row` | `Operator norm l-infinity to l-infinity` | `\|\|F_N\|\|_inf = N (maximum absolute row sum)` |
| 138 | `21ddddb4` | `Row` | `Inverse-norm` | `\|\|F_N**(-1)\|\|_2 = 1/sqrt(N)` |
| 139 | `bf4234c2` | `Row` | `Matrix coherence` | `all entries of U_N have modulus 1/sqrt(N): the DFT basis is maximally incoherent with the standard basis (mutual coherence 1/sqrt(N))` |
| 140 | `ee17739d` | `Row` | `Eigenvalues` | `of U_N: 1, -1, -i, i (multiplicities depend on N mod 4); of F_N: sqrt(N) times those` |
| 141 | `2e8195cb` | `Row` | `Characteristic polynomial of U_N` | `(x - 1)**m1*(x + 1)**m2*(x + i)**m3*(x - i)**m4 with multiplicities from the eigen-structure part` |
| 142 | `2dba498f` | `Row` | `Minimal polynomial of U_N` | `divides x**4 - 1; degree 1, 2, 3, 3 for N = 1, 2, 3, 4 and exactly x**4 - 1 for N >= 5` |
| | | | **Block and permutation relations** | |
| 143 | `8af5a43c` | `Row` | `Commutes with` | `the reversal P (F_N*P = P*F_N) and with the flip-shift powers` |
| 144 | `6d3b8316` | `Row` | `Conjugation by cyclic shift` | `F_N*S*F_N**(-1) = M with S the cyclic shift and M = diag(W_N**k) modulation matrix (shift becomes modulation)` |
| 145 | `ac917de6` | `Row` | `Diagonalises` | `circulant matrices: F_N*C*F_N**(-1) = diag(F_N*c) for C the circulant with first column c` |
| 146 | `83e45117` | `Row` | `Bit-reversal factorisation` | `for N = 2**m, F_N = A_m*...*A_1*B with sparse butterfly factors A_j and bit-reversal permutation B (see sibling FFT catalog)` |
| 147 | `78d3f256` | `Row` | `Kronecker structure for N = N1*N2 coprime` | `F_N is permutation-equivalent to F_N1 (kron) F_N2 (Good-Thomas prime-factor map)` |
| 148 | `a1c9e3da` | `Row` | `Kronecker relation for general N = N1*N2` | `F_N = (F_N1 (kron) I_N2)*T*(I_N1 (kron) F_N2)*L with twiddle diagonal T and stride permutation L (Cooley-Tukey)` |
| 149 | `71b6ce2c` | `Row` | `Stride permutation` | `L is the permutation n1 + N1*n2 -> n2 + N2*n1 that transposes an N1 x N2 array stored column-major` |
| 150 | `883e7aab` | `Row` | `Twiddle diagonal` | `T = diag(W_N**(j1*k2)) over the indices (j1, k2) of the factorisation N = N1*N2` |
| 151 | `86a12672` | `Row` | `Sparsity` | `F_N is fully dense (no zero entries)` |
| 152 | `f3d3c644` | `Row` | `Non-zero count` | `N**2 entries of unit modulus` |
| 153 | `e96f7b75` | `Row` | `Real part matrix` | `Re(F_N) = C_N with entries cos(2*pi*k*n/N) (the cosine kernel, cas and DHT built from it)` |
| 154 | `f82d6a42` | `Row` | `Imaginary part matrix` | `-Im(F_N) = S_N with entries sin(2*pi*k*n/N); H_N = C_N + S_N is the Hartley matrix` |
| 155 | `6c248752` | `Row` | `Hartley relation` | `H_N = Re(F_N) - Im(F_N); H_N**2 = N*I; see the DHT sibling pointer` |


#### P01.C06 Library and Software Conventions  (leaves 156..168, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 156 | `eecb2163` | `Rule` | `NumPy forward transform` | `numpy.fft.fft(a, n) returns X[k] = sum_(m) a[m]*exp(-2*pi*i*m*k/n) with the zero-based index and no scaling; ifft applies 1/n; padding or truncation to n points is applied first` |
| 157 | `aa44e241` | `Rule` | `NumPy real transforms` | `rfft returns the n//2 + 1 non-negative-frequency bins of a real input; irfft(a, n) returns n real samples with default n = 2*(len(a) - 1)` |
| 158 | `4bd6362c` | `Rule` | `NumPy Hermitian transforms` | `hfft(a, n) = n*irfft(conj(a), n) is the real DFT of the Hermitian-symmetric sequence whose first n//2 + 1 samples are a, and ihfft(x) = conj(rfft(x))/n is its inverse` |
| 159 | `7301afcf` | `Rule` | `NumPy frequency grids` | `fftfreq(n, d) = [0, 1, ..., (n - 1)//2, -(n//2), ..., -1]/(d*n) and rfftfreq(n, d) = [0, 1, ..., n//2]/(d*n)` |
| 160 | `02f24317` | `Rule` | `NumPy and SciPy normalisation switch` | `norm = "backward" (default, scale 1 forward and 1/n inverse), "ortho" (1/sqrt(n) both ways, the unitary DFT) and "forward" (1/n forward, 1 inverse)` |
| 161 | `b2c4e22b` | `Rule` | `FFTW convention` | `the sign macros are FFTW_FORWARD = -1 (exponent e**(-i...)) and FFTW_BACKWARD = +1, the transforms are unnormalised so a forward-backward round trip multiplies the data by n` |
| 162 | `9e6297b4` | `Rule` | `cuFFT convention` | `CUFFT_FORWARD = -1 and CUFFT_INVERSE = +1, unnormalised, and real-to-complex transforms return n//2 + 1 complex values` |
| 163 | `494ec3a6` | `Rule` | `Intel MKL (DFTI) convention` | `forward and backward scale factors are configurable parameters that default to 1.0, so the user sets 1/n on one direction to obtain an inverse pair` |
| 164 | `f2582422` | `Rule` | `MATLAB and Octave convention` | `fft(x) uses X(k) = sum_(j=1..n) x(j)*exp(-2*pi*i*(j - 1)*(k - 1)/n) with one-based indices and ifft carries the 1/n factor; fft acts on the first non-singleton dimension unless a dimension is given` |
| 165 | `4731a72d` | `Rule` | `Julia convention` | `fft is the unnormalised forward transform, ifft includes 1/n and bfft is the unnormalised backward transform` |
| 166 | `6f676942` | `Rule` | `R convention` | `stats::fft(z) is the unnormalised forward transform and fft(z, inverse = TRUE) is the unnormalised transform with the positive exponent (so applying both returns n times the input)` |
| 167 | `c71eefb0` | `Rule` | `Mathematica convention` | `Fourier[list] defaults to FourierParameters {0, 1}, the unitary transform (1/sqrt(n))*sum_(r) list[r]*e**(2*pi*i*(r - 1)*(s - 1)/n) with a positive exponent, the opposite sign to the engineering convention` |
| 168 | `c849e91b` | `Rule` | `Sign and scale cross-reference` | `the engineering forward DFT equals sqrt(n)*InverseFourier[x] in Mathematica (InverseFourier uses the negative exponent and the factor 1/sqrt(n))` |


### Part P02 — THE INVERSE DFT: PROOF AND CONDITIONS  (leaves 169..210)


#### P02.C01 Inversion Theorem and Proof  (leaves 169..191, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 169 | `6407a98e` | `Rule` | `Inversion theorem` | `if X[k] = sum_(n=0..N-1) x[n]*W_N**(n*k) then x[n] = (1/N)*sum_(k=0..N-1) X[k]*W_N**(-n*k) for every n in 0..N-1, for every x in C**N (no condition beyond finite length N >= 1)` |
| 170 | `553b38ab` | `Rule` | `Proof of inversion (orthogonality)` | `(1/N)*sum_(k) X[k]*W_N**(-n*k) = (1/N)*sum_(m) x[m]*sum_(k) W_N**(k*(m - n)) = (1/N)*sum_(m) x[m]*N*delta[(m - n) mod N] = x[n]` |
| 171 | `06d01ed5` | `Rule` | `Inversion as matrix identity` | `F_N**(-1) = (1/N)*conj(F_N) because F_N*conj(F_N) = N*I (rows are orthogonal with squared norm N)` |
| 172 | `f18ff164` | `Rule` | `Uniqueness of the DFT: the map x` | `X is a bijection of C**N, therefore a sequence is determined by exactly N spectral samples; injectivity follows from det F_N != 0` |
| 173 | `838b5a60` | `Rule` | `Inversion via forward transform (conjugation trick)` | `IDFT(X) = (1/N)*conj(DFT(conj(X)))` |
| 174 | `d4da22be` | `Rule` | `Inversion via forward transform (swap trick)` | `IDFT(X) = (1/N)*swap(DFT(swap(X))) where swap exchanges real and imaginary parts (equivalent to the conjugation trick)` |
| 175 | `4944aad7` | `Rule` | `Inversion via forward transform (reversal trick)` | `IDFT(X)[n] = (1/N)*DFT(X)[(-n) mod N]` |
| 176 | `6a95bf76` | `Rule` | `Double application` | `DFT(DFT(x))[n] = N*x[(-n) mod N]` |
| 177 | `86521414` | `Rule` | `Quadruple application` | `DFT(DFT(DFT(DFT(x)))) = N**2*x` |
| 178 | `82508634` | `Rule` | `Inverse of unitary DFT` | `U_N**(-1) = U_N**H = conj(U_N) (entries W_N**(-k*n)/sqrt(N))` |
| 179 | `01cfe0b8` | `Rule` | `Inverse is a DFT` | `the IDFT is the DFT with the sign of the exponent changed and the scale reciprocal-adjusted, so one forward algorithm computes both` |
| 180 | `fa946a65` | `Rule` | `Round-trip error in exact arithmetic` | `IDFT(DFT(x)) = x exactly; in floating point the relative l2 error is O(eps*log2(N)) for FFT-based implementations (see conditioning part)` |
| 181 | `ec2b8cbe` | `Rule` | `Inversion with real data` | `if x is real then X is conjugate symmetric, X[N - k] = conj(X[k]), and the inverse needs only the half-spectrum k = 0..floor(N/2)` |
| 182 | `cbf2a779` | `Rule` | `Inverse for the periodic extension` | `the formula holds for all integer n when x is extended N-periodically, x[n] = x[n mod N]` |
| 183 | `9dbdc794` | `Rule` | `Inversion for the whole spectrum` | `the IDFT applied to a spectrum that is not the DFT of the periodic extension still returns an N-periodic sequence (the output is always N-periodic)` |
| 184 | `be53147f` | `Rule` | `Inversion with truncated spectrum` | `dropping bins and applying the IDFT gives the exact least-squares projection onto the span of the remaining N' basis vectors, because the basis is orthogonal` |
| 185 | `5e319933` | `Rule` | `Inversion identity for sums` | `sum_(n=0..N-1) x[n]*W_N**(-n*k) = N*IDFT(x)[k] (the positive-exponent sum)` |
| 186 | `f1121197` | `Rule` | `Trigonometric interpolation (IDFT as interpolation)` | `the N-point DFT defines the trigonometric polynomial p(t) = (1/N)*sum_(k) X[k]*e**(2*pi*i*k*t/N) with p(n) = x[n] for integer n, using k from 0..N-1 (not band-limited symmetric)` |
| 187 | `bbec48ad` | `Rule` | `Band-limited trigonometric interpolation (odd N = 2*M + 1)` | `p(t) = (1/N)*sum_(k=-M..M) X[k mod N]*e**(2*pi*i*k*t/N), p(n) = x[n], and p equals the Dirichlet-kernel interpolation of the samples` |
| 188 | `ec5cfbe2` | `Rule` | `Band-limited trigonometric interpolation (even N = 2*M)` | `symmetric version p(t) = (1/N)*[sum_(k=-M+1..M-1) X[k mod N]*e**(2*pi*i*k*t/N) + (X[M]/2)*(e**(i*pi*t) + e**(-i*pi*t))]` |
| 189 | `00c1c2bc` | `Rule` | `Dirichlet interpolation kernel (odd N)` | `D_N(t) = sin(pi*t)/(N*sin(pi*t/N)), interpolation formula p(t) = sum_(n=0..N-1) x[n]*D_N(t - n)` |
| 190 | `0d731ee6` | `Rule` | `Dirichlet kernel at integers` | `D_N(m) = delta[m mod N] for integer m (N odd; the kernel is cardinal)` |
| 191 | `69438572` | `Rule` | `Dirichlet interpolation kernel (even N, symmetric form)` | `D_N(t) = sin(pi*t)*cos(pi*t/N)/(N*sin(pi*t/N)) for the Nyquist-split convention` |


#### P02.C02 Conditions, Edge Cases and Non-Invertibility  (leaves 192..210, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 192 | `946edca4` | `Rule` | `Dimension condition` | `the inverse exists because the transform is square N x N; a DFT of length N cannot be inverted from fewer than N independent spectral samples` |
| 193 | `40c91315` | `Rule` | `Missing bins` | `knowing only X[0..K-1] with K < N determines x only up to the null space of the K x N partial DFT matrix (dimension N - K)` |
| 194 | `bbcf1633` | `Rule` | `Known support` | `if x is supported on a set S with \|S\| = s and X is known on a set T with \|T\| >= s, x is recoverable iff the sub-matrix F[T, S] has full column rank (always when N is prime and \|T\| >= s, by Chebotarev)` |
| 195 | `1a4a492a` | `Rule` | `Chebotarev theorem` | `for prime N every square submatrix of F_N is nonsingular (minors of the Fourier matrix do not vanish)` |
| 196 | `d9160dc1` | `Rule` | `Failure of Chebotarev for composite N` | `F_4 has the singular 2 x 2 submatrix with rows {0, 2} and columns {0, 2} (entries 1, 1, 1, 1)` |
| 197 | `dc687f6e` | `Rule` | `Inversion of a spectrum with NaN or inf` | `the IDFT is a linear combination of all bins, so a single non-finite bin contaminates every output sample` |
| 198 | `d677379d` | `Rule` | `Inversion of a spectrum with missing conjugate symmetry` | `the IDFT is complex; its imaginary part is the IDFT of the anti-Hermitian part of X` |
| 199 | `263f283d` | `Rule` | `Real-valued inversion condition` | `IDFT(X) is real if and only if X[(N - k) mod N] = conj(X[k]) for every k` |
| 200 | `4998884c` | `Rule` | `Imaginary-valued inversion condition` | `IDFT(X) is purely imaginary if and only if X[(N - k) mod N] = -conj(X[k]) for every k` |
| 201 | `2efe6b6a` | `Rule` | `Sample-rate independence` | `the inverse does not depend on fs; only the bin to frequency labelling does` |
| 202 | `59912042` | `Rule` | `Inverse for odd and even N` | `the formula is identical; only the conjugate-symmetric storage differs (see symmetry part)` |
| 203 | `695bbd4a` | `Rule` | `Inverse for shifted index range` | `if x is indexed n0..n0+N-1 the same formula with n in that range gives x[n] (periodicity makes the choice of window irrelevant)` |
| 204 | `0a0729a7` | `Rule` | `Inverse for k range choice` | `the sum over k may run over any N consecutive integers (for instance -floor(N/2)..ceil(N/2)-1) because X[k] W_N**(-n k) is N-periodic in k` |
| 205 | `7b38bc54` | `Rule` | `Degenerate DFT of the zero sequence` | `X = 0 if and only if x = 0` |
| 206 | `8e226b32` | `Rule` | `Fixed points of the DFT map` | `the unitary DFT has fixed points exactly the +1 eigenspace, of dimension floor(N/4) + 1` |
| 207 | `f34ad10a` | `Rule` | `Inverse DFT of a delta spectrum` | `IDFT(delta[k - k0]) = (1/N)*e**(2*pi*i*k0*n/N) (a complex exponential of unit amplitude divided by N)` |
| 208 | `9e0d226e` | `Rule` | `Inverse DFT of a constant spectrum` | `IDFT(c) = c*delta[n]` |
| 209 | `6405292d` | `Rule` | `Inverse DFT of a real half-spectrum with doubled amplitudes` | `a cosine of amplitude A on bin k0 (0 < k0 < N/2) has X[k0] = A*N/2 = X[N - k0]` |
| 210 | `41b3fff7` | `Rule` | `Inversion of the unnormalised pair with Fourier-series coefficients` | `c_k = X[k]/N are the Fourier-series coefficients of the N-periodic extension (DFS convention, see correspondence part)` |


### Part P03 — PROPERTY TABLE (CIRCULAR INDEX CONVENTIONS)  (leaves 211..290)


#### P03.C01 Fundamental Properties  (leaves 211..246, 36 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 211 | `bd205a26` | `Rule` | `Circular index notation` | `(n - m)_N denotes (n - m) mod N, the least non-negative residue, used in every circular shift and reversal statement below, with X = DFT(x), Y = DFT(y) and W = W_N` |
| 212 | `fe85e196` | `Rule` | `Linearity: DFT{a*x + b*y}[k]` | `a*X[k] + b*Y[k] (a, b in C, x and y of the same length N)` |
| 213 | `edd27258` | `Rule` | `Circular time shift: DFT{x[(n - m)_N]}[k]` | `W**(m*k)*X[k] (m integer; shifting right by m multiplies by e**(-2*pi*i*m*k/N))` |
| 214 | `cd8166bf` | `Rule` | `Circular frequency shift (modulation): DFT{x[n]*W**(-l*n)}[k]` | `X[(k - l)_N] (l integer; x[n]*e**(2*pi*i*l*n/N) shifts the spectrum right by l)` |
| 215 | `f34c2468` | `Rule` | `Time reversal (circular): DFT{x[(-n)_N]}[k]` | `X[(-k)_N]` |
| 216 | `abd724a2` | `Rule` | `Complex conjugation: DFT{conj(x[n])}[k]` | `conj(X[(-k)_N])` |
| 217 | `bd758369` | `Rule` | `Conjugate and reverse: DFT{conj(x[(-n)_N])}[k]` | `conj(X[k])` |
| 218 | `82c58416` | `Rule` | `Duality (DFT of a DFT): DFT{X}[n]` | `N*x[(-n)_N]` |
| 219 | `c2b39e7a` | `Rule` | `Duality in the unitary scaling: DFT_u{X_u}[n]` | `x[(-n)_N]` |
| 220 | `98ee69e0` | `Rule` | `Spectral reversal by modulation` | `multiplying x by (-1)**n (N even) circularly shifts the spectrum by N/2 (this is the fftshift for even N)` |
| 221 | `a6d7c602` | `Rule` | `Real part of the sequence: DFT{Re(x)}[k]` | `(X[k] + conj(X[(-k)_N]))/2 (conjugate-symmetric part of X)` |
| 222 | `a4d28f2f` | `Rule` | `Imaginary part of the sequence: DFT{i*Im(x)}[k]` | `(X[k] - conj(X[(-k)_N]))/2 (conjugate-antisymmetric part of X)` |
| 223 | `fce60e1e` | `Rule` | `Even part of the sequence: DFT{(x[n] + x[(-n)_N])/2}[k]` | `(X[k] + X[(-k)_N])/2` |
| 224 | `88f20e03` | `Rule` | `Odd part of the sequence: DFT{(x[n] - x[(-n)_N])/2}[k]` | `(X[k] - X[(-k)_N])/2` |
| 225 | `cc3b58d4` | `Rule` | `Sum of samples: X[0]` | `sum_(n) x[n]` |
| 226 | `06565b16` | `Rule` | `Alternating sum: X[N/2]` | `sum_(n) (-1)**n*x[n] (N even)` |
| 227 | `3b3b6881` | `Rule` | `Sum of spectrum: sum_(k) X[k]` | `N*x[0]` |
| 228 | `fb4e48b4` | `Rule` | `Alternating sum of spectrum: sum_(k) (-1)**k*X[k]` | `N*x[N/2] (N even)` |
| 229 | `94f16a9d` | `Rule` | `Evaluation at general index: sum_(k) X[k]*W**(-n*k)` | `N*x[n]` |
| 230 | `b1cde4f3` | `Rule` | `Spectral mean and sample: (1/N)*sum_(k) X[k]` | `x[0]` |
| 231 | `96e47502` | `Rule` | `Zero-frequency equals N times the mean: X[0]/N` | `mean(x)` |
| 232 | `d9641f8d` | `Rule` | `Time-domain scaling by integer a coprime to N (permutation): DFT{x[(a*n)_N]}[k]` | `X[(a**(-1)*k)_N] where a**(-1) is the inverse of a modulo N, gcd(a, N) = 1` |
| 233 | `550ff747` | `Rule` | `Frequency-domain scaling by coprime a: DFT{x[(a**(-1)*n)_N]}[k]` | `X[(a*k)_N] (dilation permutes both domains with inverse multipliers)` |
| 234 | `093875c7` | `Rule` | `Automorphism group action: the multiplicative group (Z/N)* acts on both domains; the transformation n` | `a*n corresponds to k -> a**(-1)*k` |
| 235 | `8c648399` | `Rule` | `Time reversal as the case a = -1` | `x[(-n)_N] <-> X[(-k)_N] (a = -1 is its own inverse)` |
| 236 | `9bddf2b6` | `Rule` | `Mirror about the centre: DFT{x[(N - 1 - n)]}[k]` | `W**(-k)*X[(-k)_N] (reflect then shift)` |
| 237 | `a9c7445f` | `Rule` | `Shift of the reversed sequence: DFT{x[(m - n)_N]}[k]` | `W**(m*k)*X[(-k)_N]` |
| 238 | `dcb542a1` | `Rule` | `Periodic extension` | `the DFT of the periodically repeated sequence of length M*N (M copies) at bin M*k equals M*X[k] and is zero at bins not divisible by M` |
| 239 | `db49d489` | `Rule` | `Zero stuffing (upsampling by L): y[n] = x[n/L] if L divides n else 0, n = 0..L*N-1 gives Y[k]` | `X[k mod N] (the spectrum is repeated L times)` |
| 240 | `0e42a7df` | `Rule` | `Decimation by L (L divides N, keep every L-th sample): y[n] = x[L*n], n = 0..N/L-1 gives Y[k]` | `(1/L)*sum_(r=0..L-1) X[k + r*N/L] (aliasing: L-fold spectrum fold, scaled by 1/L)` |
| 241 | `9be02bc2` | `Rule` | `Even-odd split (decimation in time): X[k]` | `E[k mod N/2] + W_N**k*O[k mod N/2] with E, O the N/2-point DFTs of x[2n] and x[2n+1] (N even)` |
| 242 | `454cb69b` | `Rule` | `Butterfly (radix-2 decimation in time)` | `X[k] = E[k] + W_N**k*O[k] and X[k + N/2] = E[k] - W_N**k*O[k], k = 0..N/2-1 (N even)` |
| 243 | `4349bf56` | `Rule` | `Decimation in frequency: X[2k]` | `DFT_(N/2){x[n] + x[n + N/2]}[k] and X[2k + 1] -> DFT_(N/2){(x[n] - x[n + N/2])*W_N**n}[k] (N even)` |
| 244 | `2e934bfa` | `Rule` | `General radix-r decimation: X[k]` | `sum_(q=0..r-1) W_N**(q*k)*DFT_(N/r){x[r*n + q]}[k mod N/r] (r divides N)` |
| 245 | `17d2220d` | `Rule` | `Zero padding at the end (N to M >= N)` | `the M-point DFT of [x, 0..0] samples the DTFT of x at 2*pi*j/M, see the zero-padding part` |
| 246 | `8e8970d4` | `Rule` | `Zero insertion in the frequency domain` | `placing M - N zeros at the Nyquist split of the spectrum of x (M > N) and applying the M-point IDFT after multiplying by M/N gives the band-limited interpolant of x on the finer grid (exact for odd N)` |


#### P03.C02 Differences, Sums and Calculus Analogues  (leaves 247..264, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 247 | `2de72614` | `Rule` | `Circular forward difference: DFT{x[(n + 1)_N] - x[n]}[k]` | `(W**(-k) - 1)*X[k]` |
| 248 | `8c295556` | `Rule` | `Circular backward difference: DFT{x[n] - x[(n - 1)_N]}[k]` | `(1 - W**k)*X[k]` |
| 249 | `79b5da5c` | `Rule` | `Circular central difference: DFT{(x[(n + 1)_N] - x[(n - 1)_N])/2}[k]` | `i*sin(2*pi*k/N)*X[k]` |
| 250 | `2b34666e` | `Rule` | `Circular second difference: DFT{x[(n + 1)_N] - 2*x[n] + x[(n - 1)_N]}[k]` | `(2*cos(2*pi*k/N) - 2)*X[k] = -4*sin(pi*k/N)**2*X[k]` |
| 251 | `d124ea59` | `Rule` | `Discrete Laplacian eigenvalue: lambda_k` | `-4*sin(pi*k/N)**2 for the circular second difference (k = 0..N-1), eigenvectors the DFT basis` |
| 252 | `75037fe4` | `Rule` | `m-th circular difference: DFT{(Delta**m x)[n]}[k]` | `(W**(-k) - 1)**m*X[k] with (Delta x)[n] = x[(n + 1)_N] - x[n]` |
| 253 | `f45d94ed` | `Rule` | `Circular running sum of window L: DFT{sum_(j=0..L-1) x[(n - j)_N]}[k]` | `(1 - W**(L*k))/(1 - W**k)*X[k] for k != 0 mod N, L*X[0] at k = 0 (moving-sum filter)` |
| 254 | `d6015f97` | `Rule` | `Moving average: DFT{(1/L)*sum_(j=0..L-1) x[(n - j)_N]}[k]` | `(1/L)*(1 - W**(L*k))/(1 - W**k)*X[k], its modulus is \|sin(pi*L*k/N)/(L*sin(pi*k/N))\|*\|X[k]\|` |
| 255 | `1cc879e7` | `Rule` | `Centred moving average (L odd): DFT[k] multiplier` | `sin(pi*L*k/N)/(L*sin(pi*k/N)) (real, zero phase)` |
| 256 | `94c5097a` | `Rule` | `Inverse of the difference operator` | `the circular difference has null space spanned by the constant sequence, so division by (1 - W**k) is allowed only at k != 0` |
| 257 | `983f9717` | `Rule` | `Spectral derivative multiplier (odd N, band-limited)` | `derivative of the trigonometric interpolant at the nodes has DFT i*(2*pi*k_s/N)*X[k] with k_s the signed bin (k_s = k for k <= (N-1)/2, k - N otherwise)` |
| 258 | `45746afe` | `Rule` | `Spectral derivative (even N, Nyquist bin zeroed for odd derivatives)` | `multiplier i*(2*pi*k_s/N) with k_s in -N/2+1..N/2-1 and 0 at k = N/2 for the first derivative` |
| 259 | `e15b8601` | `Rule` | `Spectral second derivative (even N)` | `multiplier -(2*pi*k_s/N)**2 with k_s in -N/2..N/2 (the Nyquist bin keeps its value)` |
| 260 | `e7af8513` | `Rule` | `Spectral Hilbert transform` | `multiplier -i*sign(k_s) for the analytic-signal construction (see Hilbert sibling catalog)` |
| 261 | `fb4ca082` | `Rule` | `Analytic signal via DFT (N even): Z[k]` | `X[0] at k = 0, 2*X[k] for 1 <= k < N/2, X[N/2] at k = N/2, 0 for N/2 < k < N` |
| 262 | `ed6d9436` | `Rule` | `Discrete summation by parts` | `sum_(n) (Delta x)[n]*y[n] = -sum_(n) x[n]*(nabla y)[n] on Z_N (boundary-free), the DFT counterpart is conj(W**(-k) - 1) = W**k - 1` |
| 263 | `b17ee877` | `Rule` | `Differencing kills DC` | `X[0] of the circular difference of any sequence equals 0` |
| 264 | `5772c92d` | `Rule` | `Commutation` | `every circular filter commutes with the circular shift and is diagonalised by the DFT` |


#### P03.C03 Index Maps and Rearrangements  (leaves 265..282, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 265 | `2dd3923c` | `Rule` | `Cyclic rotation by N/2 (N even): DFT{x[(n + N/2)_N]}[k]` | `(-1)**k*X[k]` |
| 266 | `a814bf23` | `Rule` | `Interleaving two sequences: z[2n] = x[n], z[2n + 1] = y[n] gives Z[k]` | `X[k mod N] + W_(2N)**k*Y[k mod N], k = 0..2N-1` |
| 267 | `b82e4b17` | `Rule` | `Concatenation of two blocks: for z = [x, y] of length 2N, Z[2k]` | `X[k] + Y[k] and Z[2k + 1] -> DFT_N{(x[n] - y[n])*W_(2N)**n}[k], k = 0..N-1` |
| 268 | `cb7ea4de` | `Rule` | `Stacking N1 blocks of length N2 (N = N1*N2) as a matrix` | `the DFT is the two-stage transform of rows, twiddle scaling, and columns (Cooley-Tukey, see sibling)` |
| 269 | `eea95fb2` | `Rule` | `Index permutation n -> a*n + b (gcd(a, N) = 1): DFT{x[(a*n + b)_N]}[k]` | `W**(-b*a**(-1)*k)*X[(a**(-1)*k)_N]` |
| 270 | `786ff1fe` | `Rule` | `Odd-length reversal symmetry check: for odd N the fftshifted centre index is (N - 1)/2 and the map n` | `N - 1 - n has the centre as fixed point` |
| 271 | `2a4d0c6a` | `Rule` | `Even-length reversal symmetry check: for even N the fixed points of n` | `-n mod N are n = 0 and n = N/2` |
| 272 | `31e31ca3` | `Rule` | `Half-sample rotation` | `the unique DFT-domain operation realising a fractional circular delay of tau samples is X[k]*e**(-2*pi*i*tau*k_s/N) with the signed bin k_s (band-limited interpolation, exact for odd N, Nyquist split needed for even N)` |
| 273 | `2a3f0205` | `Rule` | `Fractional delay at the Nyquist bin` | `for even N use the real part cos(pi*tau) at k = N/2 to keep real signals real` |
| 274 | `5b42697b` | `Rule` | `Time-domain aliasing by index folding` | `summing blocks of length N/M that are N/M apart gives a DFT sampled at every M-th bin (decimated spectrum), the dual of zero stuffing` |
| 275 | `6ae9c4e3` | `Rule` | `Frequency-domain subsampling` | `Y[k] = X[M*k] for M dividing N is the DFT of the aliased sequence y[n] = sum_(r=0..M-1) x[n + r*N/M] of length N/M` |
| 276 | `6a607eec` | `Rule` | `Frequency-domain zero stuffing (insert M - 1 zeros between bins)` | `the time-domain sequence becomes the M-fold periodic repetition of x scaled by 1/M` |
| 277 | `50e2c7cf` | `Rule` | `Even-length split at a bit level` | `for N = 2**m bin k = k_(m-1)...k_0 in binary and the DFT factors over bits (bit-reversal indexing, see FFT sibling)` |
| 278 | `de253d24` | `Rule` | `Reversal permutation matrix` | `P with P[n, m] = delta[(n + m) mod N]; P**2 = I; F*P = P*F = conj(F)` |
| 279 | `296ce947` | `Rule` | `Cyclic shift matrix` | `S with S[n, m] = delta[(n - m - 1) mod N] (right shift by one), S**N = I, eigenvalues the N-th roots of unity` |
| 280 | `9812710e` | `Rule` | `Modulation matrix` | `M = diag(W**n); F*S*F**(-1) = M**(-1) or M depending on shift direction (shift right by one gives diag(W**k))` |
| 281 | `163a8a90` | `Rule` | `Shift and modulation commutation relation` | `M*S = W*S*M with S the right shift by one and M = diag(W**n) (discrete Weyl-Heisenberg relation, see group part)` |
| 282 | `c45b38b5` | `Rule` | `Trace orthogonality of time-frequency shifts` | `tr(pi(m, l)**H*pi(m', l')) = N*delta[m - m']*delta[l - l'] (indices mod N)` |


#### P03.C04 Weighted Sequences, Bluestein Identity and Spectral Differentiation Matrices  (leaves 283..290, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 283 | `a2371473` | `Rule` | `Ramp-weighted sequence: DFT{n*x[n]}[k] with 0 <= n <= N - 1` | `(1/N)*(X (*) R)[k], R[0] = N*(N - 1)/2 and R[l] = N/(W**l - 1) for l != 0 mod N (the product theorem with the ramp pair)` |
| 284 | `e8f9e591` | `Rule` | `Shift and modulation combined: DFT{x[(n - m)_N]*W**(-l*n)}[k]` | `W**(m*(k - l))*X[(k - l)_N] (shift by m and modulate by l)` |
| 285 | `25ef4e34` | `Rule` | `Bluestein identity` | `n*k = (n**2 + k**2 - (k - n)**2)/2 gives X[k] = e**(-i*pi*k**2/N)*sum_(n) (x[n]*e**(-i*pi*n**2/N))*e**(i*pi*(k - n)**2/N) for every N >= 1, a convolution of the chirped input with the conjugate chirp (the basis of the chirp-z algorithm in the FFT sibling catalog)` |
| 286 | `a00786c5` | `Rule` | `Chirp multiplication in time (N even): DFT{x[n]*e**(-i*pi*n**2/N)}[k]` | `(e**(-i*pi/4)/sqrt(N))*sum_(j) X[j]*e**(i*pi*(k - j)**2/N) (circular convolution with a chirp in frequency)` |
| 287 | `1ca3e5f0` | `Rule` | `Spectral differentiation matrix, odd N (period 2*pi, nodes x_j = 2*pi*j/N)` | `the derivative of the trigonometric interpolant at the nodes is D*u with D[j, l] = (1/2)*(-1)**(j - l)/sin(pi*(j - l)/N) for j != l and 0 on the diagonal` |
| 288 | `7c260c29` | `Rule` | `Spectral differentiation matrix, even N (period 2*pi, nodes x_j = 2*pi*j/N)` | `D[j, l] = (1/2)*(-1)**(j - l)*cot(pi*(j - l)/N) for j != l and 0 on the diagonal (the Nyquist component is treated as the real cosine)` |
| 289 | `67187a08` | `Rule` | `Spectral differentiation matrix structure` | `D[j, l] depends only on (j - l) mod N, so D is a real anti-symmetric circulant diagonalised by the DFT with eigenvalues i*k_s (signed bin k_s) and, for even N, eigenvalue 0 on the Nyquist bin` |
| 290 | `2e3ab96b` | `Rule` | `Mutually unbiased bases from the DFT (odd prime N)` | `the N + 1 orthonormal bases consisting of the standard basis and, for a = 0, ..., N - 1, the vectors v[n] = N**(-1/2)*e**(2*pi*i*(a*n**2 + k*n)/N), k = 0..N - 1, are pairwise mutually unbiased (all cross inner products have modulus 1/sqrt(N)); the case a = 0 is the DFT basis` |


### Part P04 — SYMMETRY CLASSES AND STORAGE OF REAL DFTS  (leaves 291..353)


#### P04.C01 Symmetry Definitions and Four-Class Table  (leaves 291..334, 44 leaves)

| ord | key | kind | expression | spectrum class (X) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 291 | `c7a8eb1c` | `Rule` | `Even sequence` | `x[(-n)_N] = x[n] for all n (x[n] = x[N - n], n = 1..N-1; x[0] and x[N/2] unconstrained)` |
| 292 | `e019d94f` | `Rule` | `Odd sequence` | `x[(-n)_N] = -x[n] for all n (forces x[0] = 0 and x[N/2] = 0 when N is even)` |
| 293 | `e9303338` | `Rule` | `Hermitian (conjugate-symmetric) sequence` | `x[(-n)_N] = conj(x[n])` |
| 294 | `27a14475` | `Rule` | `Anti-Hermitian (conjugate-antisymmetric) sequence` | `x[(-n)_N] = -conj(x[n])` |
| 295 | `5a816bd0` | `Rule` | `Decomposition into even and odd` | `x = x_e + x_o with x_e[n] = (x[n] + x[(-n)_N])/2 and x_o[n] = (x[n] - x[(-n)_N])/2 (unique)` |
| 296 | `0f5839f4` | `Rule` | `Decomposition into Hermitian and anti-Hermitian` | `x = x_h + x_a with x_h[n] = (x[n] + conj(x[(-n)_N]))/2 and x_a[n] = (x[n] - conj(x[(-n)_N]))/2 (unique)` |
| 297 | `7a30df53` | `Rule` | `Sixfold decomposition` | `any complex x is the sum of four unique parts: real even, real odd, imaginary even, imaginary odd` |
| 298 | `0a25a571` | `Rule` | `Conjugate-symmetric spectrum condition` | `X[(-k)_N] = conj(X[k]) (equivalent to x real)` |
| 299 | `c856b7aa` | `Rule` | `Circular symmetry about a centre c` | `x[(c + n)_N] = x[(c - n)_N]; the DFT is X[k] = W**(c*k)*(even sequence DFT), a phase times a real-even-class spectrum` |
| 300 | `d1bdd6c0` | `Rule` | `Symmetry about (N - 1)/2 (linear-phase type)` | `x[N - 1 - n] = x[n] gives X[k] = e**(-i*pi*k*(N - 1)/N)*A[k] with A a real-valued function if x is real (A[N - k] = (-1)**(N - 1)*A[k] for 1 <= k <= N - 1)` |
| 301 | `1a6f76b6` | `Rule` | `Antisymmetry about (N - 1)/2` | `x[N - 1 - n] = -x[n] gives X[k] = -i*e**(-i*pi*k*(N - 1)/N)*A[k] with A real for real x` |
| | | | **Fundamental four-class table** | |
| 302 | `85e3b01a` | `Row` | `real and even` | `real and even` |
| 303 | `de87bcd3` | `Row` | `real and odd` | `purely imaginary and odd` |
| 304 | `cb3b894b` | `Row` | `imaginary and even` | `purely imaginary and even` |
| 305 | `ad13a118` | `Row` | `imaginary and odd` | `real and odd` |
| | | | **Complex classes** | |
| 306 | `e5d373e4` | `Row` | `real (general)` | `Hermitian: X[(-k)_N] = conj(X[k])` |
| 307 | `ab2080f1` | `Row` | `imaginary (general)` | `anti-Hermitian: X[(-k)_N] = -conj(X[k])` |
| 308 | `b01097d6` | `Row` | `even (general complex)` | `even` |
| 309 | `e8725141` | `Row` | `odd (general complex)` | `odd` |
| 310 | `d4110f86` | `Row` | `Hermitian` | `real (general)` |
| 311 | `54cfed11` | `Row` | `anti-Hermitian` | `purely imaginary (general)` |
| 312 | `455981be` | `Row` | `imaginary part of x, i*Im(x)` | `(X[k] - conj(X[(-k)_N]))/2` |
| 313 | `5e741b73` | `Row` | `even part of x` | `even part of X` |
| 314 | `7836f576` | `Row` | `odd part of x` | `odd part of X` |
| | | | **Consequences for real input** | |
| 315 | `5d10f160` | `Row` | `Re(X[k])` | `even in k: Re X[(-k)_N] = Re X[k]` |
| 316 | `4ac7a8ef` | `Row` | `Im(X[k])` | `odd in k: Im X[(-k)_N] = -Im X[k]` |
| 317 | `74010e48` | `Row` | `\|X[k]\|` | `even in k (magnitude spectrum symmetric)` |
| 318 | `46d2f222` | `Row` | `arg X[k]` | `odd in k (phase antisymmetric, modulo 2*pi and at points where X = 0)` |
| 319 | `4bce51c3` | `Row` | `X[0]` | `real: X[0] = sum x[n]` |
| 320 | `b6ad2b87` | `Row` | `X[N/2] (N even)` | `real: X[N/2] = sum (-1)**n*x[n]` |
| 321 | `4c1e0489` | `Row` | `Independent real parameters of X (N even)` | `X[0], X[N/2] real and X[1..N/2-1] complex: 2 + 2*(N/2 - 1) = N real numbers, equal to the input degrees of freedom` |
| 322 | `8cf3dbce` | `Row` | `Independent real parameters of X (N odd)` | `X[0] real and X[1..(N-1)/2] complex: 1 + 2*(N - 1)/2 = N real numbers` |
| 323 | `66bf1991` | `Row` | `Number of independent complex bins` | `floor(N/2) + 1 (bins 0..floor(N/2)), this is the length of numpy.fft.rfft output` |
| 324 | `536823fc` | `Row` | `Redundant bins` | `k from floor(N/2) + 1 to N - 1 are determined by X[N - k] = conj(X[k])` |
| | | | **Real and even or odd input in terms of sums** | |
| 325 | `6c14552f` | `Row` | `x real even` | `X[k] -> x[0] + (-1)**k*x[N/2] + 2*sum_(n=1..N/2-1) x[n]*cos(2*pi*n*k/N) (N even)` |
| 326 | `0a0f4d8e` | `Row` | `x real even, N odd` | `X[k] -> x[0] + 2*sum_(n=1..(N-1)/2) x[n]*cos(2*pi*n*k/N)` |
| 327 | `f763fe5c` | `Row` | `x real odd` | `X[k] -> -2*i*sum_(n=1..(N-1)/2) x[n]*sin(2*pi*n*k/N) (N odd); for N even the sum runs to N/2 - 1` |
| 328 | `ee21a3e3` | `Row` | `x real, general` | `Re X[k] -> sum_(n) x[n]*cos(2*pi*n*k/N) and Im X[k] -> -sum_(n) x[n]*sin(2*pi*n*k/N) (cosine and sine sums)` |
| 329 | `1fc0462a` | `Row` | `x imaginary, x = i*y with y real` | `X[k] -> i*(Y_c[k] - i*Y_s[k]) = Y_s[k] + i*Y_c[k] with Y_c, Y_s the cosine and sine sums of y` |
| 330 | `d021c6a3` | `Row` | `Hartley relation for real x` | `H[k] -> sum_(n) x[n]*cas(2*pi*n*k/N) = Re X[k] - Im X[k], cas(t) = cos(t) + sin(t)` |
| 331 | `36e82ca6` | `Row` | `DFT from DHT (real x)` | `X[k] -> (H[k] + H[(-k)_N])/2 - i*(H[k] - H[(-k)_N])/2` |
| | | | **Polar and cartesian relations** | |
| 332 | `7005e668` | `Row` | `Power spectrum of real x` | `\|X[k]\|**2 even in k; periodogram I[k] = \|X[k]\|**2/N` |
| 333 | `f7c8d891` | `Row` | `Phase of a real even sequence centred at 0` | `0 or pi (X real)` |
| 334 | `9da4ce72` | `Row` | `Phase of a real sequence shifted by m` | `arg X[k] -> arg A[k] - 2*pi*m*k/N (linear phase, wrap modulo 2*pi)` |


#### P04.C02 Storage and Packing of Real DFTs  (leaves 335..353, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 335 | `f5d65d68` | `Rule` | `Half-spectrum storage (rfft)` | `for real x of length N store X[0..floor(N/2)], total floor(N/2) + 1 complex values (N even: N/2 + 1; N odd: (N + 1)/2)` |
| 336 | `26956fe1` | `Rule` | `Reconstruction of the full spectrum` | `X[k] = conj(X[N - k]) for k = floor(N/2) + 1..N - 1` |
| 337 | `599d422b` | `Rule` | `irfft length ambiguity` | `a half-spectrum of m = floor(N/2) + 1 bins corresponds to both N = 2*(m - 1) and N = 2*m - 1, so the output length N must be specified (NumPy irfft default n = 2*(m - 1))` |
| 338 | `365b479b` | `Rule` | `irfft imaginary parts` | `the imaginary parts of X[0] (and of X[N/2] for even N) are ignored by the c2r transform because they would break realness` |
| 339 | `f5177c1c` | `Rule` | `FFTW r2c output length` | `N/2 + 1 complex for N reals (integer division), c2r takes the same layout and destroys its input for multi-dimensional plans` |
| 340 | `bc52b935` | `Rule` | `Storage savings` | `a real DFT needs about half the memory and about half the flops of the complex DFT of the same length` |
| 341 | `1b989c65` | `Rule` | `Two real sequences with one complex DFT` | `with z = x + i*y (x, y real) and Z = DFT(z), X[k] = (Z[k] + conj(Z[(-k)_N]))/2 and Y[k] = (Z[k] - conj(Z[(-k)_N]))/(2*i)` |
| 342 | `2d6731dd` | `Rule` | `One real DFT of length 2N with one complex DFT of length N` | `z[n] = x[2*n] + i*x[2*n + 1], Z = DFT_N(z), then the even and odd part transforms are E[k] = (Z[k] + conj(Z[(-k)_N]))/2 and O[k] = (Z[k] - conj(Z[(-k)_N]))/(2*i)` |
| 343 | `d5927368` | `Rule` | `Real DFT assembly of length 2N from E and O: X[k]` | `E[k mod N] + W_(2N)**k*O[k mod N] for k = 0..N (the decimation-in-time butterfly), remaining bins by conjugate symmetry` |
| 344 | `af63c6ec` | `Rule` | `Packed real transform (Hermitian packed format)` | `N real numbers, X[0].real and X[N/2].real for N even plus real and imaginary parts of bins 1..N/2-1 (no storage of imaginary zeros)` |
| 345 | `8aed13d0` | `Rule` | `FFTW halfcomplex layout (r2hc, N reals)` | `output r0, r1, ..., r(floor(N/2)), i(ceil(N/2) - 1), ..., i2, i1 where r(k) and i(k) are the real and imaginary parts of X[k] of the e**(-i...) forward transform` |
| 346 | `03298060` | `Rule` | `Real DFT by DHT` | `a real x gives a real Hartley transform H, from which the complex DFT is recovered with the two-term formula above (no redundancy)` |
| 347 | `059ba7b5` | `Rule` | `Real-to-real transforms r2r` | `DCT and DST of types I..IV are real versions with boundary-symmetry extensions (relations stated in the DCT/DHT pointer part)` |
| 348 | `4f8eeb99` | `Rule` | `Hermitian input to the forward transform` | `if x is Hermitian the DFT is real, so storing X as real needs N real numbers (the dual of the real-input case, c2c to r)` |
| 349 | `77decf71` | `Rule` | `Even-symmetric real input` | `DFT is real and even, so only floor(N/2) + 1 real numbers need to be stored (the DCT-I relation)` |
| 350 | `51400bf2` | `Rule` | `Realness test` | `x is real iff X[(-k)_N] = conj(X[k]) for all k, a necessary and sufficient condition by inversion and uniqueness` |
| 351 | `43c258b9` | `Rule` | `Pure-tone realness` | `x[n] = A*cos(2*pi*k0*n/N + phi) with 0 < k0 < N/2 has X[k0] = (A*N/2)*e**(i*phi) and X[N - k0] = (A*N/2)*e**(-i*phi)` |
| 352 | `ac1f81a4` | `Rule` | `Pure-tone at DC and Nyquist` | `x[n] = A*cos(phi) at bin 0 gives X[0] = N*A*cos(phi); the Nyquist cosine A*cos(pi*n + phi) gives X[N/2] = N*A*cos(phi)` |
| 353 | `011855e1` | `Rule` | `Energy split of a real signal` | `half the energy lies in bins 1..N/2-1 and half in the conjugate bins, so the one-sided power spectrum doubles bins 1..ceil(N/2)-1 and keeps bins 0 and N/2` |


### Part P05 — PARSEVAL, PLANCHEREL AND ENERGY RELATIONS  (leaves 354..397)


#### P05.C01 Parseval and Plancherel  (leaves 354..374, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 354 | `988ca055` | `Rule` | `Parseval (unnormalised DFT): sum_(n=0..N-1) \|x[n]\|**2` | `(1/N)*sum_(k=0..N-1) \|X[k]\|**2` |
| 355 | `0de40302` | `Rule` | `Parseval (unitary DFT): sum_(n=0..N-1) \|x[n]\|**2` | `sum_(k=0..N-1) \|X_u[k]\|**2 (the unitary DFT is an isometry of l2(Z_N))` |
| 356 | `f0428e2d` | `Rule` | `Plancherel (polarised Parseval): sum_(n=0..N-1) x[n]*conj(y[n])` | `(1/N)*sum_(k=0..N-1) X[k]*conj(Y[k])` |
| 357 | `4bc9e98d` | `Rule` | `Plancherel, real sequences: sum_(n) x[n]*y[n]` | `(1/N)*sum_(k) X[k]*conj(Y[k]) = (1/N)*Re sum_(k) X[k]*conj(Y[k])` |
| 358 | `17b3aa13` | `Rule` | `Plancherel for the bilinear form: sum_(n) x[n]*y[n]` | `(1/N)*sum_(k) X[k]*Y[(-k)_N]` |
| 359 | `0adc4644` | `Rule` | `Norm relation: \|\|X\|\|_2` | `sqrt(N)*\|\|x\|\|_2 and \|\|x\|\|_2 = \|\|X\|\|_2/sqrt(N)` |
| 360 | `302eb321` | `Rule` | `Norm relation (unitary): \|\|X_u\|\|_2` | `\|\|x\|\|_2` |
| 361 | `2ce180b1` | `Rule` | `Gram matrix of the DFT basis` | `F_N**H*F_N = N*I` |
| 362 | `ea2edd35` | `Rule` | `Energy of one bin` | `the projection of x onto the k-th basis vector e_k[n] = W**(-n*k)/sqrt(N) has squared norm \|X[k]\|**2/N` |
| 363 | `08eb6c58` | `Rule` | `Energy compaction ordering` | `for any permutation of bins the best m-term l2 approximation in the DFT basis keeps the m largest \|X[k]\| (orthonormal basis, exact optimality)` |
| 364 | `8f99affc` | `Rule` | `Best m-term approximation error: \|\|x - x_m\|\|_2**2` | `(1/N)*sum of the N - m smallest values of \|X[k]\|**2` |
| 365 | `18a6217d` | `Rule` | `Power: average power of x is (1/N)*sum \|x[n]\|**2` | `(1/N**2)*sum_(k) \|X[k]\|**2` |
| 366 | `e7e65f3f` | `Rule` | `Mean-removed energy: sum_(n) \|x[n] - mean(x)\|**2` | `(1/N)*sum_(k=1..N-1) \|X[k]\|**2 (variance times N)` |
| 367 | `92e5d319` | `Rule` | `Variance via DFT: var(x) = (1/N)*sum_(n) \|x[n] - mean\|**2` | `(1/N**2)*sum_(k=1..N-1) \|X[k]\|**2` |
| 368 | `4ad40ebf` | `Rule` | `Cauchy-Schwarz bound` | `\|X[k]\| <= sum_(n) \|x[n]\| (equality iff x[n]*W**(n*k) has constant phase)` |
| 369 | `57944276` | `Rule` | `Peak versus l2` | `\|X[k]\| <= sqrt(N)*\|\|x\|\|_2 (Cauchy-Schwarz with equality for x proportional to a conjugated basis vector)` |
| 370 | `cce00100` | `Rule` | `Sup-norm bound` | `\|\|x\|\|_inf <= (1/N)*\|\|X\|\|_1 (triangle inequality in the inversion formula)` |
| 371 | `6f6e3a65` | `Rule` | `Hausdorff-Young (discrete, checked form)` | `for the unnormalised DFT, \|\|X\|\|_q <= N**(1/q)*\|\|x\|\|_p for 1 <= p <= 2 and 1/p + 1/q = 1 (Riesz-Thorin interpolation between p = 1, q = inf and p = 2, q = 2)` |
| 372 | `b9be05be` | `Rule` | `Endpoint p = 1` | `\|\|X\|\|_inf <= \|\|x\|\|_1` |
| 373 | `b8be042b` | `Rule` | `Endpoint p = 2` | `\|\|X\|\|_2 = sqrt(N)*\|\|x\|\|_2` |
| 374 | `8b93276b` | `Rule` | `Fourth-moment identity: sum_(k) \|X[k]\|**4` | `N*sum_(m) \|r_x[m]\|**2 where r_x is the circular autocorrelation (Parseval for \|X\|**2)` |


#### P05.C02 Energy Relations and Spectral Estimates  (leaves 375..397, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 375 | `0d96bc66` | `Rule` | `Wiener-Khinchin (circular): DFT{r_x}[k]` | `\|X[k]\|**2 where r_x[m] = sum_(n) x[(n + m)_N]*conj(x[n]) is the circular autocorrelation` |
| 376 | `06de5ff7` | `Rule` | `Circular autocorrelation at lag 0: r_x[0]` | `sum_(n) \|x[n]\|**2 = (1/N)*sum_(k) \|X[k]\|**2` |
| 377 | `080eed02` | `Rule` | `Autocorrelation Hermitian symmetry: r_x[(-m)_N]` | `conj(r_x[m])` |
| 378 | `79683028` | `Rule` | `Autocorrelation maximum` | `\|r_x[m]\| <= r_x[0] (Cauchy-Schwarz)` |
| 379 | `f6dd0995` | `Rule` | `Periodogram: I_x[k]` | `\|X[k]\|**2/N (an estimate of the power spectral density at omega_k)` |
| 380 | `fc0a11f6` | `Rule` | `Windowed periodogram (Welch scaling): I_w[k]` | `\|DFT{w[n]*x[n]}[k]\|**2/sum_(n) w[n]**2 (normalised by the window energy)` |
| 381 | `6f8542d0` | `Rule` | `Power spectral density scaling (one-sided, real x): PSD[k]` | `2*\|X[k]\|**2/(fs*sum_(n) w[n]**2) for 0 < k < N/2, with factor 1 at k = 0 and k = N/2` |
| 382 | `c77d879c` | `Rule` | `Amplitude spectrum scaling: A[k]` | `2*\|X[k]\|/sum_(n) w[n] for a windowed real tone (coherent gain normalisation, 0 < k < N/2)` |
| 383 | `a07982b5` | `Rule` | `Parseval for a windowed sequence: sum_(n) \|w[n]*x[n]\|**2` | `(1/N)*sum_(k) \|DFT{w x}[k]\|**2` |
| 384 | `3ec44385` | `Rule` | `Expected periodogram of white noise: for x[n] i.i.d. with zero mean and variance sigma**2, E[\|X[k]\|**2]` | `N*sigma**2 for every k` |
| 385 | `b03a6769` | `Rule` | `White noise DFT statistics` | `for real i.i.d. Gaussian N(0, sigma**2) input, X[0] ~ N(0, N*sigma**2), X[N/2] ~ N(0, N*sigma**2) for N even, and for 0 < k < N/2 Re X[k], Im X[k] are independent N(0, N*sigma**2/2)` |
| 386 | `659ed8b0` | `Rule` | `Periodogram distribution` | `for real Gaussian white noise variance sigma**2, 2*I[k]/sigma**2 follows chi-square with 2 degrees of freedom for 0 < k < N/2, and I[k]/sigma**2 follows chi-square with 1 degree of freedom for k = 0 and k = N/2 (N even)` |
| 387 | `b8c4a23d` | `Rule` | `Periodogram variance` | `Var(I[k]) = sigma**4 for white Gaussian noise, bins 0 < k < N/2, no decrease with N (inconsistency of the periodogram)` |
| 388 | `f1ab0bc6` | `Rule` | `Independence of DFT bins` | `for Gaussian white noise the bins X[k], 0 <= k <= N/2, are mutually independent (orthogonality of the unitary DFT)` |
| 389 | `4db435af` | `Rule` | `Complex circular Gaussian input` | `for x[n] i.i.d. CN(0, sigma**2) the DFT bins are i.i.d. CN(0, N*sigma**2)` |
| 390 | `99abce39` | `Rule` | `Unitary DFT preserves white noise` | `if x has i.i.d. CN(0, sigma**2) entries then so does U_N x (rotation invariance)` |
| 391 | `aff898e6` | `Rule` | `Covariance of the DFT` | `for zero-mean x with covariance K the covariance of X is F_N*K*F_N**H; for circulant K it is diagonal with entries N*lambda_k` |
| 392 | `eb0e54b3` | `Rule` | `Karhunen-Loeve` | `for a wide-sense stationary periodic (circulant-covariance) sequence the DFT basis is the KL basis, eigenvalues the PSD samples` |
| 393 | `71b1952d` | `Rule` | `Spectral flatness` | `(prod_(k) \|X[k]\|**2)**(1/N) / ((1/N)*sum_(k) \|X[k]\|**2) <= 1 (AM-GM), with equality iff \|X[k]\| is constant` |
| 394 | `ca6093f5` | `Rule` | `Entropic uncertainty` | `the Shannon entropies of the unitary pair satisfy H(\|x\|**2/\|\|x\|\|**2) + H(\|X_u\|**2/\|\|x\|\|**2) >= log N (Hirschman and Maassen-Uffink-type discrete bound, see uncertainty part)` |
| 395 | `669de4e9` | `Rule` | `Peak-to-average power ratio of the spectrum` | `max_(k) \|X[k]\|**2/((1/N)*sum_(k) \|X[k]\|**2) <= N, with equality iff exactly one bin is non-zero, i.e. x is a single complex exponential on a bin` |
| 396 | `f628dc41` | `Rule` | `Crest factor of the time sequence` | `a bin-centred real sinusoid has crest factor sqrt(2); a Zadoff-Chu sequence has constant modulus (crest factor 1) and flat DFT magnitude` |
| 397 | `d4fcba51` | `Rule` | `Energy of a sum: \|\|x + y\|\|_2**2` | `\|\|x\|\|_2**2 + \|\|y\|\|_2**2 + 2*Re sum_(n) x[n]*conj(y[n]) = (1/N)*[\|\|X\|\|_2**2 + \|\|Y\|\|_2**2 + 2*Re sum_(k) X[k]*conj(Y[k])]` |


### Part P06 — CIRCULAR CONVOLUTION, CORRELATION AND PRODUCT THEOREMS  (leaves 398..480)


#### P06.C01 Convolution Theorems  (leaves 398..429, 32 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 398 | `346b1402` | `Rule` | `Circular convolution definition: (x (*) y)[n]` | `sum_(m=0..N-1) x[m]*y[(n - m)_N], n = 0..N-1 (both sequences of length N)` |
| 399 | `ddf4be19` | `Rule` | `Circular convolution theorem: DFT{x (*) y}[k]` | `X[k]*Y[k]` |
| 400 | `9b1e248b` | `Rule` | `Product theorem (multiplication in time): DFT{x[n]*y[n]}[k]` | `(1/N)*(X (*) Y)[k] = (1/N)*sum_(m) X[m]*Y[(k - m)_N]` |
| 401 | `91bb87c9` | `Rule` | `Unitary-scaling convolution theorem: DFT_u{x (*) y}` | `sqrt(N)*X_u*Y_u, and DFT_u{x*y} -> (1/sqrt(N))*(X_u (*) Y_u)` |
| 402 | `6d64f61b` | `Rule` | `Inverse form: IDFT{X*Y}` | `x (*) y (the inverse of a spectral product is the circular convolution)` |
| 403 | `986fa846` | `Rule` | `Commutativity` | `x (*) y = y (*) x` |
| 404 | `4f2dba8b` | `Rule` | `Associativity` | `(x (*) y) (*) z = x (*) (y (*) z)` |
| 405 | `bed3fd98` | `Rule` | `Distributivity` | `x (*) (a*y + b*z) = a*(x (*) y) + b*(x (*) z)` |
| 406 | `6fb4fd4d` | `Rule` | `Identity element` | `x (*) delta = x with delta[n] = 1 at n = 0 (the algebra C**N under circular convolution is commutative with unit delta)` |
| 407 | `18cb59cb` | `Rule` | `Isomorphism of algebras` | `the DFT is an algebra isomorphism from (C**N, circular convolution) onto (C**N, pointwise product), equivalently C[x]/(x**N - 1) = C**N by the Chinese remainder theorem` |
| 408 | `c20256c6` | `Rule` | `Polynomial view` | `the circular convolution of x and y is the coefficient sequence of x(z)*y(z) mod (z**N - 1) with x(z) = sum x[n]*z**n` |
| 409 | `4855e548` | `Rule` | `Shift is convolution with a delta` | `x[(n - m)_N] = (x (*) delta[. - m])[n]` |
| 410 | `e5665be6` | `Rule` | `Convolution and shift` | `(x (*) y)[(n - m)_N] = (x[(.-m)_N] (*) y)[n] = (x (*) y[(.-m)_N])[n]` |
| 411 | `1cc36648` | `Rule` | `Convolution and reversal` | `(x (*) y)[(-n)_N] = x[(-.)_N] (*) y[(-.)_N]` |
| 412 | `ea7dce65` | `Rule` | `Convolution and conjugation` | `conj(x (*) y) = conj(x) (*) conj(y)` |
| 413 | `5e4ce65a` | `Rule` | `Convolution sum: sum_(n) (x (*) y)[n]` | `(sum_(n) x[n])*(sum_(n) y[n]) (the DC bin of the product theorem)` |
| 414 | `a5814946` | `Rule` | `Convolution with constant: (x (*) c)[n]` | `c*sum_(m) x[m] for the constant sequence c` |
| 415 | `14dfadf6` | `Rule` | `Circular convolution with a Hermitian pair` | `if x, y are real the result is real; if x, y are even the result is even` |
| 416 | `13af7feb` | `Rule` | `Convolution of three sequences: DFT{x (*) y (*) z}` | `X*Y*Z` |
| 417 | `f5c160b2` | `Rule` | `Multiple convolution power: DFT{x (*)**p}[k]` | `X[k]**p (p-fold convolution)` |
| 418 | `9e71297b` | `Rule` | `Convolution inverse (deconvolution)` | `y = x (*) h is solved by Y/X when X[k] != 0 for all k; the circular inverse h exists iff the DFT of h has no zeros` |
| 419 | `93c4fa2a` | `Rule` | `Convolution inverse existence condition` | `x has a circular convolution inverse iff DFT(x)[k] != 0 for every k, equivalently the circulant matrix of x is nonsingular` |
| 420 | `d39d109f` | `Rule` | `Linear versus circular convolution` | `the linear convolution of lengths L1 and L2 has length L1 + L2 - 1; the N-point circular convolution of the zero-padded sequences equals it exactly when N >= L1 + L2 - 1` |
| 421 | `a86db657` | `Rule` | `Time-domain aliasing of circular convolution` | `if N < L1 + L2 - 1 then (x (*)_N y)[n] = sum_(r in Z) (x * y)[n + r*N] (the linear convolution folded modulo N)` |
| 422 | `9a45af1c` | `Rule` | `Overlap-save rule` | `filter length M, block (FFT) length N >= M, each block yields N - M + 1 valid output samples, discarding the first M - 1` |
| 423 | `a65ab52c` | `Rule` | `Overlap-add rule` | `input block length L, filter length M, FFT size N >= L + M - 1, overlapping tails of length M - 1 are added` |
| 424 | `934644ee` | `Rule` | `Convolution via DFT cost` | `three N-point FFTs and N multiplications, O(N*log N) instead of O(N**2) for the direct sum` |
| 425 | `5659f6ec` | `Rule` | `Real-sequence convolution trick` | `for real x and y, one complex FFT of z = x + i*y gives both spectra (see symmetry part), saving one transform` |
| 426 | `f29796b4` | `Rule` | `Moving-sum kernel` | `circular convolution with the rectangular pulse of length L has DFT multiplier (1 - W**(L*k))/(1 - W**k)` |
| 427 | `59af2895` | `Rule` | `Convolution power of a pmf` | `the p-fold circular convolution of a probability vector is the law of the sum modulo N of p i.i.d. variables; its DFT is the p-th power of the DFT of the pmf` |
| 428 | `e20851c4` | `Rule` | `Characteristic function` | `for a random variable X on Z_N with pmf p, the DFT sum_(n) p[n]*W**(n*k) = E[W**(k*X)] is its characteristic function; sums of independent variables multiply it` |
| 429 | `bfb2deba` | `Rule` | `Sum of independent variables on Z_N` | `for independent X_j on Z_N the pmf of (X_1 + ... + X_r) mod N has DFT prod_(j) phi_(X_j)[k] (characteristic functions multiply)` |


#### P06.C02 Correlation Theorems  (leaves 430..448, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 430 | `6c57b52a` | `Rule` | `Circular cross-correlation definition: r_xy[n]` | `sum_(m=0..N-1) x[(m + n)_N]*conj(y[m]) (lag n; x ahead of y by n)` |
| 431 | `bac1a943` | `Rule` | `Cross-correlation theorem: DFT{r_xy}[k]` | `X[k]*conj(Y[k])` |
| 432 | `7fccad46` | `Rule` | `Cross-correlation as convolution: r_xy` | `x (*) conj(y[(-.)_N]) (convolution with the conjugate reversal of y)` |
| 433 | `361ce92c` | `Rule` | `Cross-correlation reversal: r_yx[n]` | `conj(r_xy[(-n)_N])` |
| 434 | `b12c7032` | `Rule` | `Autocorrelation theorem (Wiener-Khinchin, discrete circular): DFT{r_xx}[k]` | `\|X[k]\|**2` |
| 435 | `8eb1d16e` | `Rule` | `Autocorrelation recovery: r_xx[n]` | `(1/N)*sum_(k) \|X[k]\|**2*W**(-n*k)` |
| 436 | `b5e43339` | `Rule` | `Phase retrieval ambiguity` | `all sequences with the same \|X[k]\| have the same circular autocorrelation; x, its circular shifts, conj(x[(-n)_N]) and x multiplied by a unit constant share it` |
| 437 | `01e947d1` | `Rule` | `Correlation peak (matched filter)` | `\|r_xy[n]\| <= \|\|x\|\|_2*\|\|y\|\|_2 with equality iff x is a scalar multiple of the circular shift of y by n` |
| 438 | `465cbe22` | `Rule` | `Alternative correlation convention: r'_xy[n]` | `sum_(m) conj(x[m])*y[(m + n)_N] equals conj(r_xy[(-n)_N]) -> DFT conj(X[k])*Y[k]` |
| 439 | `b94fe943` | `Rule` | `Correlation with a delta: r_x,delta[n]` | `x[(n)_N] and r_delta,x[n] -> conj(x[(-n)_N])` |
| 440 | `bc57b9a3` | `Rule` | `Correlation under shifts: shifting y by d shifts r_xy by -d: r_x,y[(.-d)][n]` | `r_xy[(n + d)_N]` |
| 441 | `ff6abaa3` | `Rule` | `Perfect autocorrelation sequences` | `x has r_xx[n] = 0 for n != 0 (impulse-like autocorrelation) iff \|X[k]\| is constant, e.g. Zadoff-Chu, Frank, Chu and Bjorck sequences` |
| 442 | `78eeead3` | `Rule` | `Zadoff-Chu sequence` | `x[n] = exp(-i*pi*u*n*(n + c_f)/N_zc) (N_zc odd, gcd(u, N_zc) = 1, c_f = N_zc mod 2) has constant modulus and perfect periodic autocorrelation` |
| 443 | `d4e966c0` | `Rule` | `Zadoff-Chu DFT` | `for prime or odd N and gcd(u, N) = 1 the DFT magnitudes are constant sqrt(N) and the DFT is again a Zadoff-Chu sequence (up to a unimodular scalar)` |
| 444 | `03df712c` | `Rule` | `Barker-like check` | `the aperiodic autocorrelation sidelobes of Barker codes are at most 1 in magnitude (length up to 13); their periodic (circular) sidelobes are not zero in general` |
| 445 | `6bdbfeac` | `Rule` | `m-sequence periodic autocorrelation` | `a binary +-1 maximal-length sequence of period N = 2**m - 1 has circular autocorrelation N at lag 0 and -1 at every other lag, so \|X[k]\|**2 = N + 1 for k != 0 and X[0] = -1 (squared 1)` |
| 446 | `936e49f4` | `Rule` | `Circular cross-correlation of cyclic shifts: r_(S**a x),(S**b x)[n]` | `r_xx[(n + a - b)_N]` |
| 447 | `33c85350` | `Rule` | `Time delay estimation` | `the argmax of the circular cross-correlation estimates the integer circular delay (r_xy[n] with y[n] = x[n - d] peaks at n = -d); sub-sample refinement uses the phase of X*conj(Y), and generalised cross-correlation with PHAT weighting uses X*conj(Y)/\|X*conj(Y)\|` |
| 448 | `6785a36c` | `Rule` | `Phase correlation` | `for y[n] = x[n - d] (circular delay d) and X[k] != 0, IDFT{conj(X)*Y/\|conj(X)*Y\|} is the unit impulse delta[n - d], while IDFT{X*conj(Y)/\|X*conj(Y)\|} is delta[n + d]` |


#### P06.C03 Circulant and Related Matrices  (leaves 449..463, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 449 | `873f39fc` | `Rule` | `Circulant matrix definition` | `C[n, m] = c[(n - m)_N], first column c; the product C*x equals the circular convolution c (*) x` |
| 450 | `114203c4` | `Rule` | `Eigen-decomposition of circulants` | `C = F_N**(-1)*diag(F_N*c)*F_N, eigenvectors the DFT basis, eigenvalues lambda_k = sum_(n) c[n]*W**(n*k) = DFT(c)[k]` |
| 451 | `7915e53d` | `Rule` | `Circulant determinant: det C` | `prod_(k=0..N-1) DFT(c)[k]` |
| 452 | `cef4538c` | `Rule` | `Circulant inverse` | `C**(-1) is the circulant with first column IDFT(1/DFT(c)) (exists iff all DFT(c)[k] != 0)` |
| 453 | `2a1ac86f` | `Rule` | `Circulant product` | `the product of circulants is circulant with first column c (*) d; circulants form a commutative algebra of dimension N` |
| 454 | `62afab0f` | `Rule` | `Circulant transpose and adjoint` | `C**T has first column c[(-n)_N]; C**H has first column conj(c[(-n)_N]); C is normal` |
| 455 | `16f737f3` | `Rule` | `Circulant singular values` | `\|DFT(c)[k]\| (C is normal, so singular values are the moduli of eigenvalues)` |
| 456 | `c2ee9b40` | `Rule` | `Circulant condition number: kappa_2(C)` | `max_(k) \|DFT(c)[k]\|/min_(k) \|DFT(c)[k]\|` |
| 457 | `7bceeb99` | `Rule` | `Circulant trace and Frobenius norm` | `tr C = N*c[0] = sum_(k) DFT(c)[k], and \|\|C\|\|_F**2 = N*sum_(n) \|c[n]\|**2 = sum_(k) \|DFT(c)[k]\|**2` |
| 458 | `566113cf` | `Rule` | `Symmetric circulant` | `c[(-n)_N] = c[n] gives real eigenvalues DFT(c)[k] (real and even) for real c` |
| 459 | `f1566b03` | `Rule` | `Permutation circulants` | `the cyclic shift S**m is the circulant with a single 1; its eigenvalues are W**(m*k)` |
| 460 | `424970d0` | `Rule` | `Skew-circulant (negacyclic) matrices` | `diagonalised by the twisted DFT F_N*diag(W_(2N)**n), eigenvalues sum_(n) c[n]*W_(2N)**(n*(2*k + 1)) (multiplication modulo x**N + 1)` |
| 461 | `7e568c4d` | `Rule` | `Negacyclic convolution theorem` | `the convolution modulo x**N + 1 of a and b has DFT of the twisted sequences a[n]*W_(2N)**n equal to the product of the DFTs of the twisted sequences` |
| 462 | `2e9a6ce5` | `Rule` | `Toeplitz embedding` | `an N x N Toeplitz matrix embeds in a (2N - 1) x (2N - 1) circulant, so Toeplitz matrix-vector products cost O(N*log N) via FFT` |
| 463 | `03463b08` | `Rule` | `Block-circulant with circulant blocks (BCCB)` | `diagonalised by the two-dimensional DFT (see FFT2/ND sibling catalog)` |


#### P06.C04 Roots-of-Unity Filters and Combinatorial, Graph and Probability Bridges  (leaves 464..480, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 464 | `00b60c90` | `Rule` | `Roots-of-unity filter: for A(x) = sum_(n) a_n*x**n and zeta = e**(2*pi*i/N), sum over n congruent to j mod N of a_n*x**n` | `(1/N)*sum_(k=0..N-1) zeta**(-j*k)*A(zeta**k*x) (the inverse DFT of the sequence k -> A(zeta**k*x))` |
| 465 | `7ac17020` | `Rule` | `Binomial filter: sum over n congruent to j mod N of C(r, n)` | `(1/N)*sum_(k=0..N-1) e**(-2*pi*i*j*k/N)*(1 + e**(2*pi*i*k/N))**r for integer r >= 0` |
| 466 | `c995c497` | `Rule` | `Binomial filter, N = 2` | `sum over even n of C(r, n) = sum over odd n of C(r, n) = 2**(r - 1) for r >= 1` |
| 467 | `d6e3f2ed` | `Rule` | `Binomial filter, N = 3: sum over n congruent to j mod 3 of C(r, n)` | `(2**r + 2*cos(pi*(r - 2*j)/3))/3` |
| 468 | `30d69003` | `Rule` | `Binomial filter, N = 4: sum over n congruent to j mod 4 of C(r, n)` | `(2**r + 2**(r/2 + 1)*cos(pi*(r - 2*j)/4))/4 for integer r >= 1` |
| 469 | `dc50b2e1` | `Rule` | `Sum of independent variables modulo N: if X_1, ..., X_r are i.i.d. on Z_N with pmf p and characteristic function phi[k] = sum_(n) p[n]*W_N**(n*k), then P(X_1 + ... + X_r = j mod N)` | `(1/N)*sum_(k) W_N**(-j*k)*phi[k]**r` |
| 470 | `633e232d` | `Rule` | `Convergence to uniform` | `for a pmf on Z_N with \|phi[k]\| < 1 for all k != 0 (aperiodic and not supported on a coset of a proper subgroup) the r-fold convolution tends to the uniform distribution geometrically at rate max_(k != 0) \|phi[k]\|, and the total-variation distance is at most (1/2)*sqrt(sum_(k != 0) \|phi[k]\|**(2*r)) (Upper-bound lemma of Diaconis-Shahshahani)` |
| 471 | `de121414` | `Rule` | `Random walk on the cycle Z_N` | `the simple walk with steps +-1 has transition eigenvalues cos(2*pi*k/N), k = 0..N-1, and the r-step return probability is (1/N)*sum_(k) cos(2*pi*k/N)**r` |
| 472 | `fb421585` | `Rule` | `Closed walks on the cycle graph` | `the number of closed walks of length L from a fixed vertex of C_N is (1/N)*sum_(k=0..N-1) (2*cos(2*pi*k/N))**L, and the trace of A**L equals sum_(k) (2*cos(2*pi*k/N))**L` |
| 473 | `98199125` | `Rule` | `Cycle graph spectra` | `the adjacency matrix of C_N has eigenvalues 2*cos(2*pi*k/N) and the combinatorial Laplacian has eigenvalues 2 - 2*cos(2*pi*k/N) = 4*sin(pi*k/N)**2, both with the DFT vectors as eigenvectors` |
| 474 | `e8f7e66d` | `Rule` | `Effective resistance on the cycle: R(0, m)` | `(1/N)*sum_(k=1..N-1) \|1 - W_N**(m*k)\|**2/\|1 - W_N**k\|**2 = m*(N - m)/N for unit edge resistances` |
| 475 | `958d812e` | `Rule` | `Discrete Poisson equation on Z_N: the solution of -(u[n + 1] - 2*u[n] + u[n - 1]) = f[n] with sum f = 0 has DFT U[k]` | `F[k]/(4*sin(pi*k/N)**2) for k != 0 (u determined up to an additive constant)` |
| 476 | `37711a48` | `Rule` | `Discrete heat equation on Z_N: du/dt = u[n + 1] - 2*u[n] + u[n - 1] has solution with DFT U[k](t) = U[k](0)*e**(-4*t*sin(pi*k/N)**2), converging to the mean as t` | `inf` |
| 477 | `67ea6683` | `Rule` | `Discrete wave equation on Z_N` | `d2u/dt2 = u[n + 1] - 2*u[n] + u[n - 1] has the dispersion relation omega_k = 2*\|sin(pi*k/N)\|` |
| 478 | `93e6d017` | `Rule` | `Circular string of beads (normal modes)` | `N equal masses on a ring coupled by springs have normal-mode frequencies omega_k = 2*sqrt(K/m)*\|sin(pi*k/N)\|, mode shapes the DFT basis vectors` |
| 479 | `5369eb10` | `Rule` | `Cyclic Cayley graphs` | `the eigenvalues of the circulant graph with connection set S in Z_N (symmetric) are sum_(s in S) cos(2*pi*s*k/N), k = 0..N-1` |
| 480 | `0570f098` | `Rule` | `Paley graph` | `for a prime p = 1 mod 4 the Paley graph has adjacency spectrum (p - 1)/2 once and (-1 +- sqrt(p))/2 each with multiplicity (p - 1)/2 (from the DFT of the quadratic-residue indicator)` |


### Part P07 — EIGEN-STRUCTURE OF THE DFT MATRIX  (leaves 481..549)


#### P07.C01 Eigenvalues and Multiplicities  (leaves 481..508, 28 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 481 | `a062fc46` | `Rule` | `Eigenvalue set of the unitary DFT` | `U_N has eigenvalues in {1, -1, -i, +i} because U_N**4 = I (W = e**(-2*pi*i/N) sign convention)` |
| 482 | `537d9684` | `Rule` | `Multiplicity of +1: m(1)` | `floor(N/4) + 1 (N >= 1)` |
| 483 | `1aeb5bd5` | `Rule` | `Multiplicity of -1: m(-1)` | `floor((N + 2)/4)` |
| 484 | `0d56f865` | `Rule` | `Multiplicity of -i: m(-i)` | `floor((N + 1)/4)` |
| 485 | `8bb72071` | `Rule` | `Multiplicity of +i: m(+i)` | `floor((N - 1)/4)` |
| 486 | `7371dede` | `Rule` | `Sum of multiplicities` | `m(1) + m(-1) + m(-i) + m(i) = N for every N` |
| 487 | `1437d6af` | `Rule` | `Eigenvalue counts for N = 4*m (m >= 1)` | `1 appears m + 1 times, -1 appears m times, -i appears m times, +i appears m - 1 times` |
| 488 | `e79d12ff` | `Rule` | `Eigenvalue counts for N = 4*m + 1` | `1 appears m + 1 times, -1 appears m times, -i appears m times, +i appears m times` |
| 489 | `e89d1492` | `Rule` | `Eigenvalue counts for N = 4*m + 2` | `1 appears m + 1 times, -1 appears m + 1 times, -i appears m times, +i appears m times` |
| 490 | `e99d1625` | `Rule` | `Eigenvalue counts for N = 4*m + 3` | `1 appears m + 1 times, -1 appears m + 1 times, -i appears m + 1 times, +i appears m times` |
| 491 | `35957e05` | `Rule` | `Eigenvalues of the unnormalised F_N` | `sqrt(N)*{1, -1, -i, +i} with the same multiplicities` |
| 492 | `1bbc2126` | `Rule` | `Eigenvalues for the positive-exponent sign convention` | `complex conjugates, so the multiplicities of -i and +i swap` |
| 493 | `9cede28e` | `Rule` | `Spectral radius and norm` | `rho(F_N) = \|\|F_N\|\|_2 = sqrt(N), all eigenvalues of U_N on the unit circle (normal matrix)` |
| 494 | `93727c15` | `Rule` | `Determinant of U_N` | `det U_N = 1**m(1) * (-1)**m(-1) * (-i)**m(-i) * i**m(i), a fourth root of unity` |
| 495 | `9bfca485` | `Rule` | `Trace of U_N: tr U_N` | `m(1) - m(-1) - i*m(-i) + i*m(i) = (1/sqrt(N))*sum_(n=0..N-1) W**(n**2), a Gauss sum divided by sqrt(N)` |
| 496 | `f7a819a3` | `Rule` | `Trace of U_N by residue class: tr U_N` | `1 for N = 1 mod 4; 0 for N = 2 mod 4; -i for N = 3 mod 4; 1 - i for N = 0 mod 4` |
| 497 | `dd3d48ce` | `Rule` | `Trace of U_N squared (P): tr(U_N**2)` | `tr P = 1 for N odd and 2 for N even` |
| 498 | `e3ab6ed0` | `Rule` | `Trace of U_N cubed: tr(U_N**3)` | `conj(tr U_N)` |
| 499 | `298a724f` | `Rule` | `Multiplicities from traces: m(lambda)` | `(1/4)*sum_(j=0..3) conj(lambda)**j*tr(U_N**j) with tr(U**0) = N (eigenvalue multiplicity formula via the Fourier transform on Z_4)` |
| 500 | `12a9a147` | `Rule` | `Eigenvalues of the reversal P` | `+1 with multiplicity floor(N/2) + 1 and -1 with multiplicity floor((N - 1)/2)` |
| 501 | `0061d198` | `Rule` | `Eigenspaces of U_N lie in P-invariant subspaces` | `P commutes with U_N, the even subspace (P x = x) has dimension floor(N/2) + 1 and carries the eigenvalues +1 and -1; the odd subspace (P x = -x) has dimension floor((N - 1)/2) and carries the eigenvalues -i and +i` |
| 502 | `0644bae7` | `Rule` | `Even-subspace eigenvalue split` | `on even vectors U_N**2 = I, so U_N is a symmetric involution with eigenvalues +1 (floor(N/4) + 1 times) and -1 (floor((N + 2)/4) times)` |
| 503 | `f08b3cf0` | `Rule` | `Odd-subspace eigenvalue split` | `on odd vectors U_N**2 = -I, eigenvalues -i (floor((N + 1)/4) times) and +i (floor((N - 1)/4) times)` |
| 504 | `5067904b` | `Rule` | `Dimension check at N = 4` | `eigenvalues (1, 1, -1, -i); at N = 5: (1, 1, -1, -i, i); at N = 8: (1, 1, 1, -1, -1, -i, -i, i)` |
| 505 | `4665cb76` | `Rule` | `Minimal polynomials of U_N for N = 1, 2, 3, 4` | `x - 1, x**2 - 1, (x - 1)*(x + 1)*(x + i) and (x - 1)*(x + 1)*(x + i); for N >= 5 it is x**4 - 1` |
| 506 | `c72adbde` | `Rule` | `Degeneracy` | `eigenvalues are highly degenerate (multiplicity about N/4), so the eigenvectors are not unique; any orthonormal basis of each eigenspace is an eigenbasis` |
| 507 | `375e64c9` | `Rule` | `Rotation interpretation` | `U_N is the discrete analogue of a rotation by 90 degrees in the time-frequency plane; U_N**a is the discrete fractional Fourier transform of angle a*pi/2` |
| 508 | `6fd20119` | `Rule` | `Hermite-Gauss label rule (McClellan-Parks)` | `the continuous Fourier transform has eigenvalue (-i)**p on the Hermite function h_p; the eigenvalue multiset of U_N equals {(-i)**p} for p = 0..N-1 when N is odd, and for p in {0..N-2} union {N} when N is even` |


#### P07.C02 Projectors and Eigenvectors  (leaves 509..527, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 509 | `9639ce14` | `Rule` | `Projector onto +1: Pi_1` | `(I + U_N + P + U_N**3)/4 (using U**2 = P and U**3 = U**(-1) = U**H)` |
| 510 | `b5270d52` | `Rule` | `Projector onto -1: Pi_(-1)` | `(I - U_N + P - U_N**3)/4` |
| 511 | `503c1fa2` | `Rule` | `Projector onto -i: Pi_(-i)` | `(I + i*U_N - P - i*U_N**H)/4, and onto +i: Pi_(i) -> (I - i*U_N - P + i*U_N**H)/4` |
| 512 | `8fb3cdd0` | `Rule` | `General projector formula: Pi_lambda` | `(1/4)*sum_(j=0..3) conj(lambda)**j*U_N**j = (1/4)*(I + conj(lambda)*U + conj(lambda)**2*P + conj(lambda)**3*U**H) for lambda in {1, -1, -i, i}` |
| 513 | `e67978da` | `Rule` | `Projector properties` | `Pi_lambda**2 = Pi_lambda, Pi_lambda**H = Pi_lambda, Pi_lambda*Pi_mu = 0 for lambda != mu, sum over lambda of Pi_lambda = I, U_N = sum over lambda of lambda*Pi_lambda` |
| 514 | `cf007154` | `Rule` | `Rank of the projectors` | `rank Pi_lambda = tr Pi_lambda = m(lambda) (the multiplicities above)` |
| 515 | `0bd9efb9` | `Rule` | `Eigenvector construction` | `v = Pi_lambda*delta_m for the standard basis vector delta_m has components (1/4)*(delta_m + conj(lambda)*W**(m*k)/sqrt(N) + conj(lambda)**2*delta_(-m) + conj(lambda)**3*W**(-m*k)/sqrt(N)); choose m = 0, 1, ... until m(lambda) independent vectors are found` |
| 516 | `5d4a1ed1` | `Rule` | `Invariant plane span(delta_0, constant)` | `U_N*delta_0 = e_1 and U_N*e_1 = delta_0 with e_1 = (1/sqrt(N))*(1, 1, ..., 1), so in the orthonormal pair (delta_0, e_1) the block of U_N is [[0, 1], [1, 0]]` |
| 517 | `97aefe44` | `Rule` | `Eigenvectors in span(delta_0, constant)` | `delta_0 + e_1 has eigenvalue +1 and delta_0 - e_1 has eigenvalue -1 (e_1 = constant vector divided by sqrt(N), N >= 2)` |
| 518 | `84ac4bc8` | `Rule` | `Even invariant planes` | `for 1 <= m < N/2 the plane spanned by delta_m + delta_(-m) and c_m[k] = cos(2*pi*m*k/N) is invariant, U_N*(delta_m + delta_(-m)) = (2/sqrt(N))*c_m and U_N*c_m = (sqrt(N)/2)*(delta_m + delta_(-m)); its block in an orthonormal basis is [[0, 1], [1, 0]] with eigenvalues +1 and -1 (planes for different m are invariant but not mutually orthogonal)` |
| 519 | `cc9c4325` | `Rule` | `Odd invariant planes` | `for 1 <= m < N/2 the plane spanned by delta_m - delta_(-m) and s_m[k] = sin(2*pi*m*k/N) is invariant, U_N*(delta_m - delta_(-m)) = (-2*i/sqrt(N))*s_m and U_N*s_m = (-i*sqrt(N)/2)*(delta_m - delta_(-m)); its block in an orthonormal basis is -i*[[0, 1], [1, 0]] with eigenvalues -i and +i` |
| 520 | `be1a4a58` | `Rule` | `Remaining one-dimensional invariant spaces` | `delta_(N/2) (N even) is mapped to the alternating-sign vector divided by sqrt(N), which pairs with it as in the even-plane rule (the plane span(delta_(N/2), (-1)**k) has eigenvalues +1 and -1)` |
| 521 | `0a7e05e2` | `Rule` | `Eigenvalue structure of U_2` | `eigenvalues +1 and -1, eigenvectors (1 + sqrt(2), 1) and (1, -(1 + sqrt(2)))` |
| 522 | `0b7e0775` | `Rule` | `Eigenvalue structure of U_3` | `eigenvalues 1, -1, -i` |
| 523 | `082c6952` | `Rule` | `Eigenvectors of U_4 (unitary, unnormalised vectors)` | `eigenvalue +1 has the two-dimensional eigenspace spanned by (2, 1, 0, 1) and (1, 0, 1, 0); eigenvalue -1 has (1, -1, -1, -1); eigenvalue -i has (0, 1, 0, -1); eigenvalue +i does not occur` |
| 524 | `fbce6d32` | `Rule` | `Self-reciprocal vectors` | `x with U_N x = x are exactly the vectors fixed by the Fourier transform (the +1 eigenspace); a periodised Gaussian is one of them` |
| 525 | `242b65ee` | `Rule` | `Periodised Gaussian eigenvector: g[n]` | `sum_(m in Z) exp(-pi*(n + m*N)**2/N), n = 0..N-1 satisfies U_N*g = g (Poisson summation, unitary DFT, eigenvalue +1)` |
| 526 | `aaeb4e51` | `Rule` | `Periodised eigenfunction principle` | `if f is a Schwartz function with continuous Fourier transform (kernel e**(-2*pi*i*x*xi)) equal to lambda*f, then g[n] = sum_(m in Z) f((n + m*N)/sqrt(N)) satisfies U_N*g = lambda*g exactly (g may vanish); applied to the Hermite functions h_p(sqrt(2*pi)*x) it gives eigenvalue (-i)**p` |
| 527 | `b80d7066` | `Rule` | `Impulse-train eigenvector` | `for N = d**2 the train c[n] = sum_(j=0..d-1) delta[n - j*d] satisfies U_N*c = c (its unnormalised DFT is d*c and d = sqrt(N))` |


#### P07.C03 Commuting Matrices and Discrete Hermite Functions  (leaves 528..535, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 528 | `d9f82fa5` | `Rule` | `Commuting matrix (Dickinson-Steiglitz, Grunbaum)` | `the real symmetric periodic tridiagonal matrix S_N with diagonal entries 2*cos(2*pi*n/N) and entries 1 at the nearest-neighbour cyclic positions (n, n +- 1 mod N) commutes with F_N` |
| 529 | `570bef57` | `Rule` | `Harper operator` | `S_N above is the discrete (finite) Harper operator at the critical coupling; commuting with F_N means it shares the eigenvectors (if its spectrum is simple)` |
| 530 | `9df619c5` | `Rule` | `Commutation check form` | `F_N*S_N = S_N*F_N, derived from the identities (shift) <-> (modulation) and F_N*(S + S**(-1))*F_N**(-1) = M + M**(-1) = 2*diag(cos(2*pi*k/N))` |
| 531 | `88f8c711` | `Rule` | `Spectrum of S_N (numerically checked for N = 3..40)` | `the eigenvalues are pairwise distinct when N is not divisible by 4, and for N divisible by 4 exactly one eigenvalue (the value 0) is double; in the simple case the eigenvectors of S_N form a canonical orthonormal eigenbasis of U_N (discrete Hermite-Gauss-type functions of Grunbaum-Dickinson-Steiglitz)` |
| 532 | `58992f7e` | `Rule` | `Even/odd structure of the commuting matrix` | `S_N commutes with the reversal P, so its eigenvectors are even or odd and they sort into the even and odd subspaces of U_N` |
| 533 | `ba68415d` | `Rule` | `Discrete Hermite functions` | `the ordered eigenvectors of S_N (ordered by the number of sign changes or by eigenvalue) approximate the sampled Hermite-Gauss functions h_p(n*sqrt(2*pi/N)) for p << N` |
| 534 | `ccc6f969` | `Rule` | `Projection method (Pei-Ding)` | `eigenvectors of U_N near the sampled Hermite-Gauss functions are obtained by applying the projectors Pi_lambda to those samples and orthonormalising within each eigenspace (Gram-Schmidt or SVD)` |
| 535 | `d28d7be4` | `Rule` | `Non-uniqueness of the discrete eigenbasis` | `the multiplicity of every eigenvalue exceeds 1 for N >= 8, so there is a continuum of orthonormal eigenbases (the commuting-matrix choice is the canonical one)` |


#### P07.C04 Fractional Powers and the Fractional DFT  (leaves 536..549, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 536 | `0f89e5c5` | `Rule` | `Fractional power definition: U_N**a` | `sum_(lambda) lambda**a*Pi_lambda with lambda = exp(-i*pi*p/2) for the eigenvalue label p mod 4 (principal branch choice exp(-i*pi*a*p/2), a real)` |
| 537 | `5c858c2d` | `Rule` | `Fractional DFT (DFRFT) definition: F^a` | `V*diag(exp(-i*pi*a*p_j/2))*V**H with V an orthonormal eigenbasis (columns v_j) of U_N with labels p_j in {0, 1, 2, 3, ...}` |
| 538 | `321179f4` | `Rule` | `Index additivity` | `F^a*F^b = F^(a + b) (a, b real)` |
| 539 | `b9c1cbf6` | `Rule` | `Special values` | `F^0 = I, F^1 = U_N, F^2 = P (reversal), F^3 = U_N**(-1) = conj(U_N), F^4 = I` |
| 540 | `530771ba` | `Rule` | `Periodicity in the order` | `F^(a + 4) = F^a (when labels p_j are integers)` |
| 541 | `de8893fc` | `Rule` | `Unitarity` | `(F^a)**H = F^(-a) and F^a is unitary for real a` |
| 542 | `158d3d21` | `Rule` | `Commutation of fractional powers` | `F^a commutes with U_N and with P for all real a` |
| 543 | `913a33f0` | `Rule` | `Time-reversal property` | `F^a*P = P*F^a = F^(a + 2)` |
| 544 | `e0e3095a` | `Rule` | `Continuity: a` | `F^a is a continuous one-parameter unitary group with period 4` |
| 545 | `5e59b07b` | `Rule` | `Non-uniqueness` | `different choices of the eigenbasis within eigenspaces, and different branch labels (e.g. exp(-i*pi*a*(p + 4*j)/2)), give different F^a; all agree at integer a` |
| 546 | `a9f9c22f` | `Rule` | `Eigenvalues of F^a` | `exp(-i*pi*a*p_j/2), the multiplicity pattern of U_N with each label p mod 4 mapped to exp(-i*pi*a*p/2) (principal choice with labels 0..3)` |
| 547 | `faeb7fa8` | `Rule` | `Trace of F^a (principal labels 0..3, N = 4*m + r)` | `tr F^a = m(1) + m(-1)*e**(-i*pi*a) + m(-i)*e**(-i*pi*a/2) + m(+i)*e**(-3*i*pi*a/2) (principal 0..3 branch)` |
| 548 | `b007cb73` | `Rule` | `Chirp decomposition of the continuous FRFT` | `F_alpha{f}(u) = sqrt((1 - i*cot(alpha))/(2*pi))*e**(i*u**2*cot(alpha)/2)*integral f(t)*e**(i*t**2*cot(alpha)/2)*e**(-i*u*t/sin(alpha)) dt, alpha = a*pi/2 (continuous, for orientation)` |
| 549 | `b6a48eb7` | `Rule` | `Matrix functions of the DFT` | `f(U_N) = sum_(lambda) f(lambda)*Pi_lambda for any function f defined on the four values 1, -1, -i, i` |


### Part P08 — DFT PAIRS FOR NAMED FINITE SEQUENCES  (leaves 550..627)


#### P08.C01 Basic Pairs Table  (leaves 550..627, 78 leaves)

| ord | key | kind | expression | DFT X[k] = sum_(n) x[n]*e**(-2*pi*i*n*k/N), k = 0..N-1, conditions |
|---:|:---|:---|:---|:---|
| | | | **Impulses and constants** | |
| 550 | `7650fc70` | `Row` | `delta[n] (unit impulse at 0)` | `1 for all k` |
| 551 | `8645ff2a` | `Row` | `delta[n - m] (circularly shifted impulse, 0 <= m < N)` | `e**(-2*pi*i*m*k/N) = W**(m*k)` |
| 552 | `4bf07eff` | `Row` | `delta[n - m1] + delta[n - m2]` | `W**(m1*k) + W**(m2*k) = 2*cos(pi*(m1 - m2)*k/N)*e**(-i*pi*(m1 + m2)*k/N)` |
| 553 | `028004f3` | `Row` | `a*delta[n - m1] + b*delta[n - m2] with a, b arbitrary` | `a*W**(m1*k) + b*W**(m2*k), modulus sqrt(a**2 + b**2 + 2*a*b*cos(2*pi*(m1 - m2)*k/N)) for real a, b` |
| 554 | `9579f8fa` | `Row` | `delta[n] + delta[n - m] (two-tap echo)` | `1 + W**(m*k), modulus 2*\|cos(pi*m*k/N)\|` |
| 555 | `69dc5f64` | `Row` | `1 (constant sequence)` | `N*delta[k]` |
| 556 | `7fc56db7` | `Row` | `c (any constant)` | `N*c*delta[k]` |
| 557 | `4d052de5` | `Row` | `u[n] - u[n - L] with 0 < L <= N (rectangular pulse starting at 0)` | `e**(-i*pi*k*(L - 1)/N)*sin(pi*L*k/N)/sin(pi*k/N) for k != 0; L for k = 0` |
| 558 | `912cea65` | `Row` | `centred rectangular pulse, x[n] = 1 for \|n\| <= M (indices mod N, L = 2*M + 1 <= N)` | `sin(pi*L*k/N)/sin(pi*k/N) real, k != 0; L at k = 0 (the Dirichlet kernel)` |
| 559 | `03236609` | `Row` | `alternating sequence (-1)**n (N even)` | `N*delta[k - N/2]` |
| 560 | `6d599d76` | `Row` | `(-1)**n for N odd` | `the sequence is not N-periodic; its DFT is X[k] = 2/(1 + W**k) for k = 0..N-1 (since the sum is (1 - (-W**k)**N)/(1 + W**k) with (-1)**N = -1)` |
| 561 | `a9d24553` | `Row` | `delta[n] - delta[n - 1] (circular first difference)` | `1 - W**k` |
| | | | **Complex exponentials, on-bin and off-bin** | |
| 562 | `3df9328a` | `Row` | `e**(2*pi*i*k0*n/N), k0 integer` | `N*delta[(k - k0) mod N]` |
| 563 | `000013ec` | `Row` | `W**(k0*n) = e**(-2*pi*i*k0*n/N)` | `N*delta[(k + k0) mod N]` |
| 564 | `0e9419d5` | `Row` | `e**(i*theta*n), theta real, off-bin` | `e**(i*(N - 1)*(theta - 2*pi*k/N)/2)*sin(N*(theta - 2*pi*k/N)/2)/sin((theta - 2*pi*k/N)/2) when theta - 2*pi*k/N is not a multiple of 2*pi, and N otherwise` |
| 565 | `c47410c5` | `Row` | `e**(2*pi*i*f*n/N), f real (fractional bin f)` | `e**(i*pi*(N - 1)*(f - k)/N)*sin(pi*(f - k))/sin(pi*(f - k)/N), f - k not a multiple of N` |
| 566 | `8be65cc5` | `Row` | `magnitude for a fractional bin f` | `\|X[k]\| = \|sin(pi*(f - k))/sin(pi*(f - k)/N)\| (Dirichlet-kernel magnitude, even in f - k)` |
| 567 | `b9044ef1` | `Row` | `peak at the nearest bin, f = k0 + eps, \|eps\| <= 1/2` | `\|X[k0]\| = \|sin(pi*eps)/sin(pi*eps/N)\|, from N (eps = 0) down to 1/sin(pi/(2*N)) (eps = 1/2), about 0.6366*N for large N` |
| 568 | `c7113179` | `Row` | `worst-case (half-bin) fractional frequency f = k0 + 1/2` | `\|X[k0]\| = \|X[k0 + 1]\| = 1/sin(pi/(2*N)), ratio to the on-bin value N: 1/(N*sin(pi/(2*N))) -> 2/pi as N -> inf (scalloping loss 3.92 dB)` |
| 569 | `fd233263` | `Row` | `half-bin frequency f = 1/2 (theta = pi/N)` | `X[k] = 2/(1 - e**(i*pi*(1 - 2*k)/N)), since e**(i*N*theta') = -1` |
| 570 | `06e531e5` | `Row` | `complex exponential of frequency exactly at the Nyquist (theta = pi, N even)` | `N*delta[k - N/2] (same as the alternating sequence)` |
| 571 | `2cf19743` | `Row` | `zeros of the Dirichlet-kernel spectrum of e**(2*pi*i*f*n/N)` | `X[k] = 0 exactly when f - k is a non-zero integer that N does not divide (for integer f this gives all bins except k = f)` |
| 572 | `32257f79` | `Row` | `sum of two on-bin tones, e**(2*pi*i*k1*n/N) + e**(2*pi*i*k2*n/N)` | `N*(delta[k - k1] + delta[k - k2])` |
| | | | **Sinusoids** | |
| 573 | `6df14ee3` | `Row` | `cos(2*pi*k0*n/N) with k0 integer` | `(N/2)*(delta[k - k0] + delta[k + k0]) (indices mod N)` |
| 574 | `ed0b7cf2` | `Row` | `sin(2*pi*k0*n/N) with k0 integer` | `(N/(2*i))*(delta[k - k0] - delta[k + k0]) = -i*(N/2)*(delta[k - k0] - delta[k + k0])` |
| 575 | `ec026fab` | `Row` | `A*cos(2*pi*k0*n/N + phi)` | `(A*N/2)*(e**(i*phi)*delta[k - k0] + e**(-i*phi)*delta[k + k0])` |
| 576 | `d48c16b8` | `Row` | `cos(2*pi*k0*n/N) with 2*k0 = 0 mod N (DC or Nyquist)` | `N*delta[k - k0] (single bin, since delta[k - k0] and delta[k + k0] coincide)` |
| 577 | `cb68d2bc` | `Row` | `cos(theta*n) off-bin` | `(1/2)*(D(theta - 2*pi*k/N) + D(-theta - 2*pi*k/N)) with D(a) = e**(i*(N - 1)*a/2)*sin(N*a/2)/sin(a/2)` |
| 578 | `dad751c2` | `Row` | `cos(2*pi*k0*n/N)**2` | `(N/2)*delta[k] + (N/4)*(delta[k - 2*k0] + delta[k + 2*k0])` |
| 579 | `159b33ab` | `Row` | `sin(2*pi*k0*n/N)**2` | `(N/2)*delta[k] - (N/4)*(delta[k - 2*k0] + delta[k + 2*k0])` |
| 580 | `1cfa652e` | `Row` | `cos(2*pi*k1*n/N)*cos(2*pi*k2*n/N)` | `(N/4)*(delta[k - (k1 + k2)] + delta[k + (k1 + k2)] + delta[k - (k1 - k2)] + delta[k + (k1 - k2)])` |
| 581 | `1603f481` | `Row` | `cos(2*pi*k0*n/N) + cos(2*pi*k1*n/N) (two on-bin cosines)` | `(N/2)*(delta[k - k0] + delta[k + k0] + delta[k - k1] + delta[k + k1])` |
| 582 | `8f5b9ba3` | `Row` | `cos(pi*n) (N even)` | `N*delta[k - N/2]` |
| 583 | `b109a74c` | `Row` | `cos(pi*n/2) (N divisible by 4)` | `(N/2)*(delta[k - N/4] + delta[k - 3*N/4])` |
| 584 | `de6fc9e3` | `Row` | `sin(pi*n/2) (N divisible by 4)` | `(N/(2*i))*(delta[k - N/4] - delta[k - 3*N/4])` |
| 585 | `dd78894d` | `Row` | `x[n] = A*cos(theta*n + phi) off-bin, magnitude at the nearest bin for large N` | `approximately (A/2)*\|sin(pi*eps)/(pi*eps/N)\| = (A*N/2)*\|sinc(eps)\| for \|eps\| << N` |
| | | | **Geometric, ramp and polynomial sequences** | |
| 586 | `c4ec831d` | `Row` | `a**n (a complex, a != 0)` | `(1 - a**N)/(1 - a*W**k) if a*W**k != 1; N if a*W**k = 1` |
| 587 | `94ddded5` | `Row` | `a**n with a**N = 1 (a = e**(2*pi*i*p/N))` | `N*delta[k - p] (a root of unity gives an on-bin tone)` |
| 588 | `34f13bb4` | `Row` | `r**n real, 0 < r < 1` | `(1 - r**N)/(1 - r*W**k); modulus (1 - r**N)/sqrt(1 - 2*r*cos(2*pi*k/N) + r**2)` |
| 589 | `d6b0f0f4` | `Row` | `r**n with r > 1 (growing)` | `(r**N - 1)/(r*W**k - 1)` |
| 590 | `68632562` | `Row` | `periodised two-sided exponential x[n] = sum_(m in Z) r**\|n + m*N\|, 0 <= r < 1` | `(1 - r**2)/(1 - 2*r*cos(2*pi*k/N) + r**2), all k (samples of the DTFT of r**\|n\|)` |
| 591 | `c79cee15` | `Row` | `n (linear ramp, 0 <= n <= N - 1)` | `N/(W**k - 1) for k != 0; N*(N - 1)/2 for k = 0` |
| 592 | `b6ae3952` | `Row` | `n - (N - 1)/2 (zero-mean ramp, sawtooth)` | `N/(W**k - 1) for k != 0; 0 for k = 0` |
| 593 | `cdabf1b9` | `Row` | `n**2` | `N**2/(W**k - 1) - 2*N*W**k/(W**k - 1)**2 for k != 0; (N - 1)*N*(2*N - 1)/6 for k = 0` |
| 594 | `75593196` | `Row` | `n*a**n (a complex)` | `z*(1 - N*z**(N - 1) + (N - 1)*z**N)/(1 - z)**2 with z = a*W**k, when z != 1 and using z**N = a**N; for z = 1 the value is N*(N - 1)/2` |
| 595 | `a8f352e2` | `Row` | `N - 1 - n (decreasing ramp)` | `N*(N - 1)/2 for k = 0; N/(1 - W**k) for k != 0` |
| 596 | `0087a50c` | `Row` | `(-1)**n*n, N even (alternating ramp)` | `-N/(1 + W**k) for k != N/2; N*(N - 1)/2 for k = N/2` |
| 597 | `1377c73a` | `Row` | `triangle (L - \|n\|), \|n\| < L, 2*L - 1 <= N, centred at 0 (indices mod N)` | `(sin(pi*L*k/N)/sin(pi*k/N))**2 for k != 0; L**2 for k = 0 (convolution of two centred-or-shifted pulses of length L, DFT is the squared Dirichlet kernel)` |
| | | | **Square waves, triangles and steps** | |
| 598 | `17814646` | `Row` | `square wave, +1 for n < N/2 and -1 for n >= N/2 (N even)` | `4/(1 - W**k) for odd k; 0 for even k (including k = 0)` |
| 599 | `77f02bbf` | `Row` | `x[n] = 1 for n >= m, 0 <= m < N (truncated step)` | `(W**(m*k) - 1)/(1 - W**k) for k != 0; N - m for k = 0` |
| | | | **Periodic and parity sequences** | |
| 600 | `51a1ccb5` | `Row` | `(1 + (-1)**n)/2 (indicator of even n, N even)` | `(N/2)*(delta[k] + delta[k - N/2])` |
| 601 | `b32b9506` | `Row` | `(1 - (-1)**n)/2 (indicator of odd n, N even)` | `(N/2)*(delta[k] - delta[k - N/2])` |
| 602 | `f427fbc0` | `Row` | `periodic extension of y of length d, x[n] = y[n mod d], d divides N` | `(N/d)*Y[k*d/N] when (N/d) divides k, else 0 (Y the d-point DFT of y)` |
| 603 | `899f065a` | `Row` | `impulse train with spacing d, x[n] = sum_(j=0..N/d-1) delta[n - j*d], d divides N` | `(N/d)*sum_(j=0..d-1) delta[k - j*N/d] (an impulse train of spacing N/d and height N/d)` |
| 604 | `7d467b2f` | `Row` | `shifted impulse train, sum_(j) delta[n - m - j*d]` | `W**(m*k)*(N/d)*[N/d divides k]` |
| 605 | `e0acee37` | `Row` | `impulse train, all multiples of N/2 (N even)` | `1 + (-1)**k = 2 for even k, 0 for odd k (the case d = N/2)` |
| 606 | `32f67b21` | `Row` | `sparse sequence with support {m1, ..., mr} and values a_j` | `sum_(j) a_j*W**(m_j*k) (a sum of r complex exponentials in k)` |
| | | | **Chirps and quadratic phase** | |
| 607 | `4b4eb892` | `Row` | `e**(-i*pi*n**2/N) (N even)` | `sqrt(N)*e**(-i*pi/4)*e**(i*pi*k**2/N), constant magnitude sqrt(N)` |
| 608 | `8415441f` | `Row` | `e**(i*pi*n**2/N) (N even)` | `sqrt(N)*e**(i*pi/4)*e**(-i*pi*k**2/N)` |
| 609 | `b4be84d2` | `Row` | `cos(pi*n**2/N) (N even)` | `sqrt(N)*cos(pi/4 - pi*k**2/N)` |
| 610 | `8d7c065f` | `Row` | `sin(pi*n**2/N) (N even)` | `sqrt(N)*sin(pi/4 - pi*k**2/N)` |
| 611 | `908a7a58` | `Row` | `e**(2*pi*i*a*n**2/N), N odd, gcd(a, N) = 1` | `X[k] = G(a; N)*e**(-2*pi*i*b*k**2/N) with b the inverse of 4*a modulo N (completing the square) and G(a; N) = sum_(n) e**(2*pi*i*a*n**2/N), \|G\| = sqrt(N); flat magnitude sqrt(N)` |
| 612 | `f0cbe0f6` | `Row` | `Zadoff-Chu x[n] = exp(-i*pi*u*n*(n + 1)/N), N odd, gcd(u, N) = 1` | `constant magnitude \|X[k]\| = sqrt(N) for every k, a flat spectrum with ideal circular autocorrelation` |
| | | | **Gaussian and pulse-shaped sequences** | |
| 613 | `ccf9513c` | `Row` | `periodised Gaussian sum_(m in Z) e**(-pi*a*(n + m*N)**2), a > 0` | `(1/sqrt(a))*sum_(j in Z) e**(-pi*(k - j*N)**2/(a*N**2)), k = 0..N-1 (Poisson summation)` |
| 614 | `e5b9a6ca` | `Row` | `periodised Gaussian with a = 1/N` | `sum_(m) e**(-pi*(n + m*N)**2/N) is self-reciprocal: unitary DFT equal to itself` |
| 615 | `d3710ec2` | `Row` | `band-limited impulse, spectrum 1 on bins -M..M (L = 2*M + 1 <= N)` | `x[n] = (1/N)*sin(pi*L*n/N)/sin(pi*n/N) for n != 0 mod N and L/N for n = 0 (IDFT of a rectangular spectrum, real and even)` |
| 616 | `cc5f6893` | `Row` | `spectral rectangle on bins 0..L-1` | `x[n] = (1/N)*e**(i*pi*n*(L - 1)/N)*sin(pi*L*n/N)/sin(pi*n/N)` |
| 617 | `c7cfc795` | `Row` | `Dirichlet kernel D_L[n] = sin(pi*L*n/N)/sin(pi*n/N)` | `N*1[spectrum on -M..M] for L = 2*M + 1 (self-dual with the pulse pair)` |
| | | | **Combination and structure pairs** | |
| 618 | `e0a9ee10` | `Row` | `x[n] = a[n mod N1]*b[n mod N2], N = N1*N2 with gcd(N1, N2) = 1` | `X[k] = A[(u*k) mod N1]*B[(v*k) mod N2] with u = N2**(-1) mod N1 and v = N1**(-1) mod N2 (Good-Thomas Kronecker structure, A and B the N1- and N2-point DFTs)` |
| 619 | `422945b1` | `Row` | `Kronecker product input x = a (kron) b (a length N1, b length N2, index n = n1*N2 + n2), two-dimensional reading` | `2D DFT is the Kronecker product of the DFTs: (F_N1 (kron) F_N2)*(a (kron) b) = (F_N1*a) (kron) (F_N2*b) (a statement about the 2D separable transform, see sibling catalog)` |
| 620 | `fc4bff57` | `Row` | `DFT of the DFT, y[n] = X[n]` | `Y[k] = N*x[(-k)_N] (N times the reversal)` |
| 621 | `5c118d5c` | `Row` | `DFT applied four times` | `N**2*x` |
| 622 | `4e6537bd` | `Row` | `DFT of the reversed sequence x[(-n)_N]` | `X[(-k)_N]` |
| 623 | `7137efa7` | `Row` | `DFT of a circular autocorrelation` | `\|X[k]\|**2 (real, non-negative, even for real x)` |
| 624 | `ef25bbd0` | `Row` | `x * x (circular convolution square) of a unit-height pulse of length L` | `X[k]**2 = e**(-2*pi*i*k*(L - 1)/N)*(sin(pi*L*k/N)/sin(pi*k/N))**2` |
| 625 | `96fad92c` | `Row` | `m-sequence of period N = 2**m - 1 mapped to +-1 (one more -1 than +1)` | `X[0] = -1 and \|X[k]\| = sqrt(N + 1) for k != 0` |
| 626 | `a9c4c642` | `Row` | `Legendre symbol (n/p), p odd prime, with value 0 at n = 0` | `X[k] = (k/p)*G, G = sum_(n) (n/p)*W_p**n = sqrt(p) (p = 1 mod 4) or -i*sqrt(p) (p = 3 mod 4), see Gauss sums` |
| 627 | `3a8d8e57` | `Row` | `indicator of integers coprime to N, [gcd(n, N) = 1]` | `X[k] = c_N(k), the Ramanujan sum (real, integer-valued)` |


### Part P09 — WINDOW FUNCTIONS: EXACT DFT FORMS AND LEAKAGE CONSTANTS  (leaves 628..696)


#### P09.C01 Window Definitions and Metrics  (leaves 628..672, 45 leaves)

| ord | key | kind | expression | exact DFT form and leakage constants (large N) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 628 | `fca9192d` | `Rule` | `Periodic (DFT-even) versus symmetric window` | `the periodic form uses the denominator N (w[n] = f(n/N), n = 0..N-1, suited to spectral analysis), the symmetric form uses N - 1 (w[n] = f(n/(N - 1)), suited to filter design); the two are different sequences with the same shape` |
| 629 | `1dd12f44` | `Rule` | `Coherent gain: CG` | `(1/N)*sum_(n) w[n] = W[0]/N (the amplitude of an on-bin tone is scaled by CG)` |
| 630 | `6cc1b44d` | `Rule` | `Equivalent noise bandwidth: ENBW (bins)` | `N*sum_(n) w[n]**2/(sum_(n) w[n])**2 (equal to 1 for the rectangular window and larger otherwise)` |
| 631 | `4915b844` | `Rule` | `Processing gain: PG` | `1/ENBW (noise-floor lift relative to coherent gain)` |
| 632 | `3a9aa4fc` | `Rule` | `Scalloping loss: SL (dB)` | `-20*log10(\|W(half-bin)\|/\|W(0)\|) with W the DTFT of the window evaluated half a bin from a bin centre` |
| 633 | `ef5ba624` | `Rule` | `Worst-case processing loss: WCPL (dB)` | `SL + 10*log10(ENBW)` |
| 634 | `3df8b3b1` | `Rule` | `3 dB bandwidth` | `the full width of the main lobe where \|W\| falls to 1/sqrt(2) of its peak, quoted in bins (2*pi/N rad each)` |
| 635 | `96ceb066` | `Rule` | `Highest sidelobe level` | `the peak of the DTFT magnitude outside the main lobe relative to the main-lobe peak, in dB` |
| 636 | `06eb0d89` | `Rule` | `Sidelobe fall-off rate` | `the asymptotic decay of the envelope of the DTFT sidelobes in dB per octave, determined by the smoothness of the window at the periodic wrap point (a window whose first m - 1 derivatives are continuous at the wrap decays at 6*m dB per octave)` |
| 637 | `a0e8fa9d` | `Rule` | `Main-lobe width (null to null)` | `measured in bins between the first zeros of the DTFT` |
| 638 | `c6a7c5d4` | `Rule` | `Window overlap and COLA` | `a window is COLA (constant overlap-add) at hop R if sum_(m in Z) w[n - m*R] is constant for all n; the periodic Hann window is COLA for R = N/2 (sum equal to 1) and R = N/4 (sum equal to 2) for N divisible by 4` |
| 639 | `1665ec0e` | `Rule` | `Window DFT sum rule: sum_(k) W[k]` | `N*w[0]` |
| 640 | `439c9a39` | `Rule` | `Window energy relation: sum_(n) w[n]**2` | `(1/N)*sum_(k) \|W[k]\|**2` |
| | | | **Rectangular (boxcar)** | |
| 641 | `dea4b864` | `Row` | `w[n] = 1` | `W[k] = N*delta[k] on the bins; DTFT W(omega) = e**(-i*omega*(N - 1)/2)*sin(N*omega/2)/sin(omega/2)` |
| 642 | `5086f2b4` | `Row` | `rectangular window metrics` | `CG = 1, ENBW = 1.0000 bins, 3 dB bandwidth 0.8858 bins, first null at 1 bin, highest sidelobe -13.26 dB, scalloping loss 3.92 dB, fall-off 6 dB per octave` |
| | | | **Hann (raised cosine)** | |
| 643 | `b6492b76` | `Row` | `w[n] = 0.5 - 0.5*cos(2*pi*n/N) = sin(pi*n/N)**2` | `W[k] = (N/2)*delta[k] - (N/4)*(delta[k - 1] + delta[k + 1])` |
| 644 | `79e0a0c4` | `Row` | `Hann DTFT` | `W(omega) = 0.5*D(omega) - 0.25*(D(omega - 2*pi/N) + D(omega + 2*pi/N)) with D(omega) = sum_(n=0..N-1) e**(-i*omega*n) = e**(-i*omega*(N - 1)/2)*sin(N*omega/2)/sin(omega/2) (the cosine-sum DTFT rule applied with a0 = a1 = 1/2)` |
| 645 | `b32ca60b` | `Row` | `Hann metrics` | `CG = 0.5, ENBW = 1.5000 bins, 3 dB bandwidth 1.4406 bins, first null at 2 bins, highest sidelobe -31.47 dB, scalloping loss 1.42 dB, fall-off 18 dB per octave` |
| | | | **Hamming** | |
| 646 | `e3ceb32d` | `Row` | `w[n] = 0.54 - 0.46*cos(2*pi*n/N)` | `W[k] = 0.54*N*delta[k] - 0.23*N*(delta[k - 1] + delta[k + 1])` |
| 647 | `e37ec2fd` | `Row` | `Hamming metrics` | `CG = 0.54, ENBW = 1.3628 bins, 3 dB bandwidth 1.3030 bins, first null at 2 bins, highest sidelobe -42.68 dB, scalloping loss 1.75 dB, fall-off 6 dB per octave (end value 0.08)` |
| 648 | `d9051176` | `Row` | `generalised Hamming w[n] = alpha - (1 - alpha)*cos(2*pi*n/N), 0 <= alpha <= 1` | `W[k] = alpha*N*delta[k] - ((1 - alpha)*N/2)*(delta[k - 1] + delta[k + 1]); alpha = 0.5 Hann, alpha = 0.54 Hamming, alpha = 1 rectangular; ENBW = 1 + (1 - alpha)**2/(2*alpha**2)` |
| | | | **Blackman family (cosine-sum windows)** | |
| 649 | `9a062304` | `Row` | `Blackman (classic) w[n] = 0.42 - 0.5*cos(2*pi*n/N) + 0.08*cos(4*pi*n/N)` | `W[k] = 0.42*N*delta[k] - 0.25*N*(delta[k - 1] + delta[k + 1]) + 0.04*N*(delta[k - 2] + delta[k + 2]); CG = 0.42, ENBW = 1.7268 bins, 3 dB bandwidth 1.6437 bins, first null at 3 bins, highest sidelobe -58.11 dB, scalloping loss 1.10 dB, fall-off 18 dB per octave` |
| 650 | `1bf7f733` | `Row` | `Blackman (exact coefficients) a0 = 7938/18608, a1 = 9240/18608, a2 = 1430/18608` | `CG = 0.4266, ENBW = 1.6937 bins, 3 dB bandwidth 1.6087 bins, highest sidelobe -68.2 dB, scalloping loss 1.15 dB, fall-off 6 dB per octave (end value 0.0069)` |
| 651 | `e56455ed` | `Row` | `general Blackman alpha, w[n] = (1 - alpha)/2 - 0.5*cos(2*pi*n/N) + (alpha/2)*cos(4*pi*n/N)` | `alpha = 0.16 gives a0 = 0.42, a1 = 0.5, a2 = 0.08; W[k] = a0*N*delta[k] - (a1*N/2)*(delta[k - 1] + delta[k + 1]) + (a2*N/2)*(delta[k - 2] + delta[k + 2])` |
| 652 | `f9c9de62` | `Row` | `Blackman-Harris (4-term minimum) a = (0.35875, 0.48829, 0.14128, 0.01168)` | `W[k] = N*(a0*delta[k] - (a1/2)*(delta[k +- 1]) + (a2/2)*(delta[k +- 2]) - (a3/2)*(delta[k +- 3])) with delta[k +- m] = delta[k - m] + delta[k + m]; CG = 0.35875, ENBW = 2.0044 bins, 3 dB bandwidth 1.8994 bins, first null at 4 bins, highest sidelobe -92.0 dB, scalloping loss 0.83 dB` |
| 653 | `ce2055a8` | `Row` | `Nuttall (4-term, continuous first derivative) a = (0.355768, 0.487396, 0.144232, 0.012604)` | `same cosine-sum DFT with these coefficients; CG = 0.3558, ENBW = 2.0212 bins, 3 dB bandwidth 1.9155 bins, first null at 4 bins, highest sidelobe -93.3 dB, scalloping loss 0.81 dB` |
| 654 | `45a0bdcf` | `Row` | `flat-top (5-term, Matlab convention) a = (0.21557895, 0.41663158, 0.277263158, 0.083578947, 0.006947368)` | `w[n] = a0 - a1*cos(2*pi*n/N) + a2*cos(4*pi*n/N) - a3*cos(6*pi*n/N) + a4*cos(8*pi*n/N); CG = 0.2156, ENBW = 3.770 bins, 3 dB bandwidth 3.725 bins, scalloping loss below 0.01 dB (flat main lobe, amplitude accuracy window), takes negative values` |
| 655 | `8086c366` | `Row` | `general cosine-sum window` | `w[n] = sum_(m=0..M) (-1)**m*a_m*cos(2*pi*m*n/N), N > 2*M: W[k] = N*a_0*delta[k] + (N/2)*sum_(m=1..M) (-1)**m*a_m*(delta[k - m] + delta[k + m]) (indices mod N)` |
| 656 | `21134115` | `Row` | `cosine-sum metrics` | `CG = a_0, ENBW = 1 + (1/2)*sum_(m=1..M) (a_m/a_0)**2, sum of coefficients with alternating sign: w[0] = sum_(m) (-1)**m*a_m, w[N/2] = sum_(m) a_m (N even)` |
| | | | **Bartlett and triangular** | |
| 657 | `a58baa29` | `Row` | `Bartlett (triangular, zero ends) w[n] = 1 - \|2*n/N - 1\| (N even)` | `W[k] = (2/N)*(-1)**k*(sin(pi*k/2)/sin(pi*k/N))**2, k != 0; W[0] = N/2; that is 0 for even k != 0 and -(2/N)/sin(pi*k/N)**2 for odd k` |
| 658 | `2d8486f6` | `Row` | `Bartlett metrics` | `CG = 0.5, ENBW = 1.3333 bins, 3 dB bandwidth 1.2756 bins, first null at 2 bins, highest sidelobe -26.52 dB, scalloping loss 1.82 dB, fall-off 12 dB per octave` |
| 659 | `1ea94841` | `Row` | `triangular (Fejer) window of half-width L, w = (1 - \|n\|/L) for \|n\| < L` | `DTFT (1/L)*(sin(L*omega/2)/sin(omega/2))**2 (the square of a rectangle spectrum divided by L)` |
| | | | **Kaiser, Gaussian and Dolph-Chebyshev** | |
| 660 | `98bd6cbd` | `Row` | `Kaiser w[n] = I0(beta*sqrt(1 - (2*n/(N - 1) - 1)**2))/I0(beta), n = 0..N-1 (symmetric form), beta >= 0` | `beta = 0 is the rectangular window; continuous counterpart on \|t\| <= T/2: W(Omega) = T*sinh(sqrt(beta**2 - (Omega*T/2)**2))/(I0(beta)*sqrt(beta**2 - (Omega*T/2)**2)), which approximates the window DTFT for large N (sinh becomes sin when the root is imaginary)` |
| 661 | `4b2a96bf` | `Row` | `Kaiser parameter from attenuation A dB (Kaiser's empirical formulas)` | `beta = 0.1102*(A - 8.7) for A > 50; beta = 0.5842*(A - 21)**0.4 + 0.07886*(A - 21) for 21 <= A <= 50; beta = 0 for A < 21` |
| 662 | `4e547aa8` | `Row` | `Kaiser length from attenuation and transition width` | `N - 1 = (A - 8)/(2.285*delta_omega) with delta_omega the transition width in rad/sample (Kaiser's design formula)` |
| 663 | `4e0dbf5b` | `Row` | `Gaussian window w[n] = exp(-(1/2)*(alpha*(n - (N - 1)/2)/((N - 1)/2))**2), alpha > 0` | `time standard deviation (N - 1)/(2*alpha) samples; the DTFT is approximately Gaussian with standard deviation 2*alpha/(N - 1) rad/sample (exact for the untruncated continuous Gaussian, truncation sets the sidelobe floor)` |
| 664 | `1949f17d` | `Row` | `continuous Gaussian pair` | `e**(-t**2/(2*s**2)) has Fourier transform s*sqrt(2*pi)*e**(-s**2*Omega**2/2) (minimum time-bandwidth product 1/2)` |
| 665 | `cd16547f` | `Row` | `Dolph-Chebyshev (equiripple sidelobes) with sidelobe level -A dB, odd N` | `spectrum samples W[k] = T_(N-1)(beta*cos(pi*k/N))/T_(N-1)(beta), beta = cosh(arccosh(10**(A/20))/(N - 1)), T_m the Chebyshev polynomial of degree m (zero-phase, real and even in k); the window is the IDFT of W (real, symmetric, shifted by (N - 1)/2 to make it causal)` |
| 666 | `236a7386` | `Row` | `Dolph-Chebyshev sidelobes` | `all sidelobes of the DTFT have equal magnitude 10**(-A/20) relative to the main lobe: minimal main-lobe width for a given sidelobe level among length-N windows` |
| 667 | `9808583c` | `Row` | `Dolph-Chebyshev end points` | `for strong attenuation the window has jump discontinuities (non-zero end samples), it is not smooth at the ends` |
| | | | **Other common windows** | |
| 668 | `8cfed832` | `Row` | `Tukey (tapered cosine) with taper fraction r, 0 <= r <= 1, on t = n/N in [0, 1]` | `w = 0.5*(1 + cos(pi*(2*t/r - 1))) for 0 <= t < r/2; 1 for r/2 <= t <= 1 - r/2; mirrored for t > 1 - r/2; r = 0 is rectangular and r = 1 is the Hann window` |
| 669 | `d0e4863f` | `Row` | `Welch (parabolic) w[n] = 1 - ((n - N/2)/(N/2))**2` | `CG -> 2/3 and ENBW -> 6/5 = 1.2 bins as N -> inf (integrals of 1 - x**2 over [-1, 1])` |
| 670 | `7ef86f66` | `Row` | `Parzen (de la Vallee Poussin) cubic B-spline window` | `DTFT proportional to (sin(N*omega/4)/sin(omega/2))**4 (fourth power of a Dirichlet kernel of half length), sidelobes fall at 24 dB per octave and are non-negative` |
| 671 | `fcffbc87` | `Row` | `cosine (sine) window w[n] = sin(pi*(n + 1/2)/N)` | `CG = 2/pi, ENBW = 1.2337 bins (pi**2/8) as N -> inf, first sidelobe -23 dB, fall-off 12 dB per octave` |
| 672 | `59110352` | `Row` | `Bohman window` | `w = (1 - \|t\|)*cos(pi*\|t\|) + sin(pi*\|t\|)/pi for \|t\| <= 1, with t = 2*n/N - 1; continuous first derivative, fall-off 24 dB per octave` |


#### P09.C02 Windowed Tones and Window Sums  (leaves 673..696, 24 leaves)

| ord | key | kind | expression | measured leakage constants |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 673 | `95feb3f9` | `Rule` | `On-bin complex tone times a cosine-sum window: DFT{e**(2*pi*i*k0*n/N)*sum_(m=0..M) (-1)**m*a_m*cos(2*pi*m*n/N)}[k]` | `N*(a_0*delta[k - k0] + sum_(m=1..M) (-1)**m*(a_m/2)*(delta[k - k0 - m] + delta[k - k0 + m])) (indices mod N, N > 2*M)` |
| 674 | `ec7e6cc4` | `Rule` | `Hann-windowed on-bin tone: X[k]` | `(N/2)*delta[k - k0] - (N/4)*(delta[k - k0 - 1] + delta[k - k0 + 1]) (three non-zero bins, no further leakage)` |
| 675 | `82fb84f2` | `Rule` | `Windowed real on-bin cosine` | `for x[n] = A*cos(2*pi*k0*n/N + phi) with a cosine-sum window, the spectral peaks at k0 and N - k0 equal A*N*a_0/2 in modulus (coherent gain a_0 times the unwindowed peak A*N/2)` |
| 676 | `871df9c2` | `Rule` | `Off-bin windowed tone: DFT{e**(2*pi*i*f*n/N)*w[n]}[k]` | `a_0*Df(k) + sum_(m=1..M) (-1)**m*(a_m/2)*(Df(k - m) + Df(k + m)) with Df(j) = e**(i*pi*(N - 1)*(f - j)/N)*sin(pi*(f - j))/sin(pi*(f - j)/N) the unwindowed Dirichlet form (f - j not a multiple of N)` |
| 677 | `867a2fd3` | `Rule` | `COLA for cosine-sum windows` | `a cosine-sum window with highest harmonic M_h is constant-overlap-add at hop R = N/L (L integer dividing N) iff L > M_h, and the constant is L*a_0 (harmonics m with L not dividing m cancel in the sum over L shifts)` |
| 678 | `82da5887` | `Rule` | `Hann COLA` | `periodic Hann at hop N/L for every integer L >= 2 dividing N sums to L/2; Hamming at hop N/2 sums to 1.08 and classic Blackman at hop N/3 sums to 1.26` |
| 679 | `d058ddc5` | `Rule` | `Window sums, periodic Hann` | `sum w = N/2 and sum w**2 = 3*N/8 (N >= 3)` |
| 680 | `09c1b276` | `Rule` | `Window sums, Hamming (0.54, 0.46)` | `sum w = 0.54*N and sum w**2 = (0.54**2 + 0.46**2/2)*N = 0.3974*N` |
| 681 | `72cb56a4` | `Rule` | `Window sums, classic Blackman` | `sum w = 0.42*N and sum w**2 = (0.42**2 + 0.5**2/2 + 0.08**2/2)*N = 0.3046*N` |
| 682 | `fc9a9dfc` | `Rule` | `Window sums, Bartlett (N even)` | `sum w = N/2 and sum w**2 = N/3 + 2/(3*N)` |
| 683 | `019219cd` | `Rule` | `Window sums, rectangular` | `sum w = N and sum w**2 = N` |
| 684 | `7fe2cebe` | `Rule` | `General cosine-sum window sums` | `sum w = N*a_0 and sum w**2 = N*(a_0**2 + (1/2)*sum_(m=1..M) a_m**2)` |
| | | | **Kaiser, Tukey, Gaussian and Dolph-Chebyshev metrics** | |
| 685 | `079b40e7` | `Row` | `Kaiser beta = 2` | `CG = 0.7953, ENBW = 1.0473 bins, 3 dB bandwidth 0.9932 bins, highest sidelobe -18.44 dB, scalloping loss 3.05 dB` |
| 686 | `059b3dc1` | `Row` | `Kaiser beta = 4` | `CG = 0.6034, ENBW = 1.2472 bins, 3 dB bandwidth 1.1997 bins, highest sidelobe -29.97 dB, scalloping loss 2.06 dB` |
| 687 | `039b3a9b` | `Row` | `Kaiser beta = 6` | `CG = 0.4998, ENBW = 1.4675 bins, 3 dB bandwidth 1.4028 bins, highest sidelobe -43.82 dB, scalloping loss 1.51 dB` |
| 688 | `019b3775` | `Row` | `Kaiser beta = 8` | `CG = 0.4355, ENBW = 1.6665 bins, 3 dB bandwidth 1.5862 bins, highest sidelobe -58.69 dB, scalloping loss 1.18 dB` |
| 689 | `d6695a7e` | `Row` | `Kaiser beta = 10` | `CG = 0.3909, ENBW = 1.8460 bins, 3 dB bandwidth 1.7524 bins, highest sidelobe -74.12 dB, scalloping loss 0.97 dB` |
| 690 | `f7cefa4b` | `Row` | `Tukey r = 0.25` | `CG = 0.8750, ENBW = 1.1020 bins, 3 dB bandwidth 1.0073 bins, highest sidelobe -13.60 dB, scalloping loss 2.96 dB` |
| 691 | `108175c9` | `Row` | `Tukey r = 0.5` | `CG = 0.7500, ENBW = 1.2222 bins, 3 dB bandwidth 1.1498 bins, highest sidelobe -15.12 dB, scalloping loss 2.24 dB` |
| 692 | `f835aff8` | `Row` | `Gaussian alpha = 2.5` | `CG = 0.4949, ENBW = 1.4462 bins, 3 dB bandwidth 1.3737 bins, highest sidelobe -43.28 dB, scalloping loss 1.58 dB` |
| 693 | `fba810cf` | `Row` | `Gaussian alpha = 3.5` | `CG = 0.3577, ENBW = 1.9775 bins, 3 dB bandwidth 1.8589 bins, highest sidelobe -71.05 dB, scalloping loss 0.87 dB` |
| 694 | `fee49860` | `Row` | `Dolph-Chebyshev 60 dB (N = 1023)` | `window scaled to unit spectrum peak, ENBW = 1.5182 bins, 3 dB bandwidth 1.4458 bins, highest sidelobe -60.00 dB, scalloping loss 1.42 dB` |
| 695 | `829f814e` | `Row` | `Dolph-Chebyshev 80 dB (N = 1023)` | `window scaled to unit spectrum peak, ENBW = 1.7430 bins, 3 dB bandwidth 1.6548 bins, highest sidelobe -80.00 dB, scalloping loss 1.08 dB` |
| 696 | `c5333df1` | `Row` | `Dolph-Chebyshev 100 dB (N = 1023)` | `window scaled to unit spectrum peak, ENBW = 1.9423 bins, 3 dB bandwidth 1.8402 bins, highest sidelobe -100.00 dB, scalloping loss 0.88 dB` |


### Part P10 — ZERO PADDING, RESOLUTION, LEAKAGE AND THE PICKET-FENCE EFFECT  (leaves 697..733)


#### P10.C01 Zero Padding and Bin Spacing  (leaves 697..711, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 697 | `48e9e5e1` | `Rule` | `Zero-padded DFT definition: for x of length N and M >= N, X_M[k]` | `sum_(n=0..N-1) x[n]*e**(-2*pi*i*n*k/M), k = 0..M-1 (the M-point DFT of x followed by M - N zeros)` |
| 698 | `bcc5c027` | `Rule` | `Zero padding samples the DTFT: X_M[k]` | `X_dtft(2*pi*k/M) with X_dtft(omega) = sum_(n=0..N-1) x[n]*e**(-i*omega*n) (a finer sampling of the same continuous spectrum)` |
| 699 | `dde886d9` | `Rule` | `Bin spacing after padding: delta_f` | `fs/M Hz (delta_omega = 2*pi/M), finer than the unpadded fs/N` |
| 700 | `a0c82edb` | `Rule` | `Zero padding adds no information` | `the M-point spectrum is a linear interpolation operator applied to the N independent values X[0..N-1]` |
| 701 | `f2358c63` | `Rule` | `Integer padding factor consistency` | `for M = L*N the padded spectrum at bins k = L*j equals the unpadded X[j] (X_M[L*j] = X[j])` |
| 702 | `22e1e3a3` | `Rule` | `Dirichlet interpolation of the spectrum: X_M[k]` | `(1/N)*sum_(j=0..N-1) X[j]*e**(i*pi*(N - 1)*(j/N - k/M))*sin(pi*N*(j/N - k/M))/sin(pi*(j/N - k/M)) for the M-point padded spectrum (sinc-type kernel with phase)` |
| 703 | `1d1bc019` | `Rule` | `Padding at the end versus symmetric padding` | `moving the zeros to the front multiplies X_M[k] by the linear phase e**(-2*pi*i*(M - N)*k/M); zero-phase padding rotates the data so the window centre is at n = 0` |
| 704 | `22a40150` | `Rule` | `Padding to a power of two` | `M = 2**ceil(log2(N)) uses radix-2 FFTs; any M >= N is valid (mixed-radix and Bluestein cover other sizes)` |
| 705 | `d146b1c7` | `Rule` | `Padding cost` | `M*log2(M) instead of N*log2(N) operations for a radix-2 FFT` |
| 706 | `487d9e53` | `Rule` | `Resolution (Rayleigh)` | `two equal-amplitude tones separated by more than fs/N (one unpadded bin) are resolvable with the rectangular window; the resolution is set by the window length N (data duration) and window shape, never by M` |
| 707 | `797597d3` | `Rule` | `Resolution bandwidth: RBW` | `ENBW*fs/N Hz for a window with the equivalent noise bandwidth ENBW in bins` |
| 708 | `d56977f4` | `Rule` | `Main-lobe width criterion` | `with a cosine-sum window whose first null is at m bins, two tones closer than m bins have merged main lobes (Hann m = 2, Blackman m = 3, Blackman-Harris m = 4)` |
| 709 | `7ee5462f` | `Rule` | `Data duration relation: frequency resolution` | `1/T_obs with T_obs = N/fs the observation time (time-frequency product N*delta_f*T_s = 1)` |
| 710 | `a2aa8b9a` | `Rule` | `Zero padding does not reduce noise` | `the noise variance in each padded bin is still N*sigma**2 but neighbouring bins become correlated` |
| 711 | `d4cd3afe` | `Rule` | `Zoom spectrum by padding versus chirp-z` | `padding refines the whole band at M*log M cost; the chirp-z transform computes a chosen band at the cost of an FFT of size about N + L (see sibling catalogs)` |


#### P10.C02 Leakage and the Picket-Fence Effect  (leaves 712..725, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 712 | `adc6bbd4` | `Rule` | `Leakage definition` | `a tone whose frequency is not an integer number of cycles per N samples spreads its energy over all DFT bins because the DFT is the DTFT of a rectangular-windowed sequence sampled at bins` |
| 713 | `c2dc8c9f` | `Rule` | `Leakage-free condition` | `x[n] = A*e**(2*pi*i*f*n/N) has a single non-zero bin iff f is an integer (an integer number of cycles in the record)` |
| 714 | `c8a451a2` | `Rule` | `Coherent sampling` | `for a tone of M cycles in N samples with gcd(M, N) = 1 all N phases are visited once (each sample is a distinct phase); a single bin captures the tone` |
| 715 | `dc8ddd9d` | `Rule` | `Leakage envelope of the rectangular window: for fractional frequency f = k0 + eps, \|X[k]\|` | `\|sin(pi*eps)\|/sin(pi*\|k - k0 - eps\|/N) and for \|k - k0\| << N it is about N*\|sin(pi*eps)\|/(pi*\|k - k0 - eps\|) (a 1/\|k\| decay, 6 dB per octave)` |
| 716 | `6feeaaec` | `Rule` | `Total leakage energy conservation` | `for a unit-amplitude complex tone the sum over all bins of \|X[k]\|**2 is exactly N**2 regardless of the frequency (Parseval)` |
| 717 | `2ed7e77a` | `Rule` | `Energy in the two nearest bins at the worst offset: for f = k0 + 1/2 the two bins carry the fraction 2/(N**2*sin(pi/(2*N))**2) of the total energy N**2, tending to 8/pi**2 = 0.8106 as N` | `inf` |
| 718 | `3be0891c` | `Rule` | `Picket-fence effect` | `the DFT samples the DTFT only at the bins, so peak amplitudes between bins are under-read by up to the scalloping loss (3.92 dB or a factor 2/pi = 0.6366 for the rectangular window at large N)` |
| 719 | `ef0227c7` | `Rule` | `Amplitude error of the peak bin (rectangular window)` | `relative error 1 - \|sin(pi*eps)\|/(N*sin(pi*eps/N)) which tends to 1 - \|sinc(eps)\| and is largest (about 36.3 percent) at eps = 1/2` |
| 720 | `63d46449` | `Rule` | `Leakage reduction by windowing` | `tapering windows lower the sidelobes at the price of a wider main lobe and a larger ENBW (see the window part)` |
| 721 | `f29d8ea2` | `Rule` | `Leakage and noise floor` | `a strong tone's leakage masks weaker tones whenever the weak tone lies below the window sidelobe level at their separation` |
| 722 | `25a7c22f` | `Rule` | `Leakage of two tones` | `for tones at fractional bins f1, f2 the spectra add coherently so the sidelobes of the sum depend on the relative phase of the two tones` |
| 723 | `7555cb36` | `Rule` | `Leakage of DC offset` | `a constant offset c contributes N*c to bin 0 only (no leakage for the rectangular window) but leaks under a general window as c*W[k]; remove the mean before windowing` |
| 724 | `7e807dc5` | `Rule` | `Spectral leakage as convolution` | `the DFT of w[n]*x[n] equals (1/N)*(W (*) X) in the circular sense (product theorem), so every spectral line is replaced by a copy of the window spectrum` |
| 725 | `717d3bf7` | `Rule` | `Leakage versus length` | `the main-lobe width is fixed in bins (2 bins for rectangular) and shrinks in Hz as N grows; the sidelobe peak level in dB does not depend on N (for N large)` |


#### P10.C03 Frequency Estimation from the DFT  (leaves 726..733, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 726 | `f0f8f9e8` | `Rule` | `Peak-bin estimate` | `k_hat = argmax_k \|X[k]\| gives the frequency within +-1/2 bin, so the error is at most fs/(2*N) in Hz` |
| 727 | `e46ece06` | `Rule` | `Parabolic interpolation (log-magnitude)` | `with alpha, beta, gamma the log-magnitudes at bins k - 1, k, k + 1 around the peak, the fractional offset is delta = (1/2)*(alpha - gamma)/(alpha - 2*beta + gamma), magnitude of delta at most 1/2, exact for Gaussian-shaped main lobes` |
| 728 | `c264064b` | `Rule` | `Jacobsen estimator (complex tone, rectangular window): delta` | `Re((X[k - 1] - X[k + 1])/(2*X[k] - X[k - 1] - X[k + 1])), a ratio of the three complex bins around the peak (maximum error 1.2e-3 bin at N = 32)` |
| 729 | `5fcff749` | `Rule` | `Candan correction of the Jacobsen estimator: delta_c` | `(tan(pi/N)/(pi/N))*Re((X[k - 1] - X[k + 1])/(2*X[k] - X[k - 1] - X[k + 1])), which reduces the finite-N bias of a noise-free rectangular-window tone about threefold (maximum error 4e-4 bin at N = 32 and 9e-5 bin at N = 64 for offsets within 1/2 bin, versus 1.2e-3 and 3e-4 for the uncorrected form)` |
| 730 | `bed2072e` | `Rule` | `Phase estimate` | `the phase of the tone at the sample origin is arg X[k0] + pi*(N - 1)*(k0 - f)/N after correcting for the half-record delay (rectangular window)` |
| 731 | `9947236d` | `Rule` | `Amplitude from the peak: for a real tone of amplitude A at fractional bin f = k0 + eps (rectangular window, far from DC and Nyquist), A` | `2*\|X[k0]\|*sin(pi*eps/N)/\|sin(pi*eps)\|` |
| 732 | `d86d1276` | `Rule` | `Processing gain for a real on-bin tone: bin SNR` | `(N/2)*(input SNR) since the amplitude N*A/2 is concentrated in one bin while the noise power per bin is N*sigma**2 (for a complex tone the gain is N)` |
| 733 | `88b679d0` | `Rule` | `Noise power per bin: E[\|X[k]\|**2]` | `N*sigma**2 for white input of variance sigma**2 (unwindowed), and sigma**2*sum_(n) w[n]**2 for a windowed input` |


### Part P11 — SAMPLING-THEORY LINKS: DTFT, ALIASING AND INTERPOLATION  (leaves 734..780)


#### P11.C01 DFT as Samples of the DTFT  (leaves 734..747, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 734 | `a306709b` | `Rule` | `DTFT of a finite sequence` | `X_dtft(omega) = sum_(n=0..N-1) x[n]*e**(-i*omega*n), a 2*pi-periodic trigonometric polynomial of degree N - 1` |
| 735 | `0b0af0d3` | `Rule` | `DFT as frequency samples: X[k]` | `X_dtft(2*pi*k/N), k = 0..N-1 (exact for a sequence supported on N consecutive indices)` |
| 736 | `17aa5742` | `Rule` | `DTFT from the DFT (interpolation formula): X_dtft(omega)` | `sum_(k=0..N-1) X[k]*Phi(omega - 2*pi*k/N) with Phi(omega) = (1/N)*e**(-i*omega*(N - 1)/2)*sin(N*omega/2)/sin(omega/2)` |
| 737 | `7902bf05` | `Rule` | `Interpolation kernel properties` | `Phi(2*pi*m/N) = delta[m mod N] for integer m (the DTFT interpolant reproduces the samples)` |
| 738 | `7a9c52fa` | `Rule` | `Frequency-sampling theorem for time-limited sequences` | `N samples of X_dtft at spacing 2*pi/N determine a sequence of length at most N; fewer samples do not` |
| 739 | `e11c16c7` | `Rule` | `Time aliasing from frequency sampling` | `for an arbitrary (infinite) sequence x, the DFT of its N-periodised version x_p[n] = sum_(m in Z) x[n + m*N] equals the samples X_dtft(2*pi*k/N) (when the sum converges)` |
| 740 | `504faf23` | `Rule` | `Dual of time aliasing` | `sampling the spectrum at spacing 2*pi/N periodises the time sequence with period N; sampling the time sequence at spacing T periodises the spectrum with period 2*pi/T` |
| 741 | `60e8d6bf` | `Rule` | `No aliasing condition (frequency sampling)` | `x supported on at most N consecutive indices implies x_p = x (periodisation with no overlap)` |
| 742 | `25994369` | `Rule` | `DFT of a periodised sequence versus DFT of a truncation` | `the DFT of the first N samples of x is the DTFT of x convolved with the Dirichlet kernel of the rectangular window (truncation causes leakage; periodisation causes aliasing)` |
| 743 | `06f7c6a7` | `Rule` | `Z-transform samples: with X_z(z) = sum_(n=0..N-1) x[n]*z**(-n), X[k]` | `X_z(e**(2*pi*i*k/N)) (the DFT is the Z-transform at the N-th roots of unity)` |
| 744 | `f5d50c55` | `Rule` | `Z-transform interpolation (frequency-sampling formula): X_z(z)` | `((1 - z**(-N))/N)*sum_(k=0..N-1) X[k]/(1 - e**(2*pi*i*k/N)*z**(-1)) for x supported on 0..N-1` |
| 745 | `c692b1a3` | `Rule` | `Zeros-poles of the frequency-sampling structure` | `the comb factor 1 - z**(-N) has its N zeros at the roots of unity, cancelled by the resonators 1/(1 - e**(2*pi*i*k/N)*z**(-1)) (frequency-sampling filter realisation)` |
| 746 | `ded1fddc` | `Rule` | `Sliding DFT: for a window moving by one sample, X_new[k]` | `(X_old[k] - x_old + x_new)*e**(2*pi*i*k/N), an O(N) update per sample for all N bins (exact in exact arithmetic, marginally stable in floating point)` |
| 747 | `15b4c88a` | `Rule` | `Goertzel algorithm: with s[-1] = s[-2] = 0 and s[n] = x[n] + 2*cos(2*pi*k/N)*s[n - 1] - s[n - 2] for n = 0..N-1, one bin is X[k]` | `e**(2*pi*i*k/N)*s[N - 1] - s[N - 2] (N real multiplications per bin for real input)` |


#### P11.C02 Aliasing and Sampling Relations  (leaves 748..764, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 748 | `cac100fd` | `Rule` | `Poisson summation (discrete form): sum_(m in Z) f(n + m*N)` | `(1/N)*sum_(k in Z) f_hat(k/N)*e**(2*pi*i*n*k/N) with f_hat(xi) = integral f(t)*e**(-2*pi*i*t*xi) dt (Schwartz f)` |
| 749 | `d1a6f064` | `Rule` | `DFT of sampled periodic signal: if x_p(t) has period T0 = N*T and Fourier coefficients c_m = (1/T0)*integral(0..T0) x_p(t)*e**(-2*pi*i*m*t/T0) dt and x[n] = x_p(n*T), then X[k]` | `N*sum_(r in Z) c_(k + r*N) (aliasing of the Fourier series coefficients)` |
| 750 | `ee2fd480` | `Rule` | `Alias-free case` | `if c_m = 0 for \|m\| >= N/2 (a band-limited periodic signal) then X[k] = N*c_k for \|k\| < N/2 (with the signed bin reading) and the Nyquist bin carries c_(N/2) + c_(-N/2) for N even` |
| 751 | `0b06a266` | `Rule` | `Error of DFT approximation to a Fourier coefficient: X[k]/N - c_k` | `sum_(r != 0) c_(k + r*N) (only the aliased coefficients)` |
| 752 | `1aa58569` | `Rule` | `Smoothness and aliasing error` | `if x_p has p - 1 continuous derivatives and a piecewise continuous p-th derivative, c_m = O(\|m\|**(-p - 1)) and the aliasing error at bin k is O(N**(-p - 1)); analytic periodic functions give geometrically small errors` |
| 753 | `eda4e509` | `Rule` | `Trapezoid rule is the DFT bin 0: (T0/N)*sum_(n) x_p(n*T0/N)` | `T0*c_0 + T0*sum_(r != 0) c_(r*N) (spectrally accurate for smooth periodic integrands)` |
| 754 | `6b29eb8d` | `Rule` | `Apparent frequency (tone aliasing)` | `a real tone of frequency f sampled at fs appears at f_a = \|f - fs*round(f/fs)\| in [0, fs/2], and in bin round(f_a*N/fs)` |
| 755 | `20ddae5a` | `Rule` | `Folding frequency and Nyquist` | `fs/2 is the highest unambiguous frequency; bin N/2 of an even-length DFT is the Nyquist bin` |
| 756 | `f9f07247` | `Rule` | `DFT of a continuous-time record (Riemann sum approximation): T*X[k]` | `approximately X_c(k/(N*T)) = integral x(t)*e**(-2*pi*i*t*k/(N*T)) dt for k small, with x supported on [0, N*T) and band-limited below fs/2 (rectangle rule with error from aliasing and truncation)` |
| 757 | `70969428` | `Rule` | `Space-bandwidth product` | `N samples with spacing T and frequency spacing 1/(N*T) satisfy delta_t*delta_f = 1/N` |
| 758 | `9dd32b38` | `Rule` | `Band-limited interpolation (Whittaker-Shannon): x_c(t)` | `sum_(n in Z) x[n]*sinc((t - n*T)/T) with sinc(u) = sin(pi*u)/(pi*u), exact when x_c is band-limited to \|f\| < fs/2` |
| 759 | `6399dd8e` | `Rule` | `Periodic band-limited interpolation` | `for an N-periodic sequence the sinc sum is replaced by the Dirichlet kernel D_N(t) = sin(pi*t)/(N*sin(pi*t/N)) (odd N), p(t) = sum_(n=0..N-1) x[n]*D_N(t - n)` |
| 760 | `b02cbbb8` | `Rule` | `Gibbs overshoot of trigonometric interpolation` | `the band-limited trigonometric interpolant through samples of a unit jump overshoots by about 14 percent of the jump height for large N (numerically 1.141), larger than the 8.95 percent overshoot of the Fourier partial sums of the same jump` |
| 761 | `39b88751` | `Rule` | `Decimation aliasing: keeping every L-th sample folds the spectrum, Y[k]` | `(1/L)*sum_(r=0..L-1) X[k + r*N/L] for the L-point-reduced record (see property part)` |
| 762 | `ccef2c9d` | `Rule` | `Upsampling imaging` | `zero stuffing by L creates L spectral images of X; an ideal low-pass at the original Nyquist removes L - 1 of them` |
| 763 | `d1bded72` | `Rule` | `Resampling by DFT` | `padding the spectrum with zeros (N to M) and inverse transforming with scale M/N gives band-limited resampling to M points (exact for periodic band-limited signals, Nyquist bin split for even N)` |
| 764 | `acf8765c` | `Rule` | `Hilbert-pair aliasing` | `analytic-signal construction by the DFT is exact for periodic band-limited sequences, and approximate otherwise` |


#### P11.C03 Exact Correspondences with the DFS, Continuous FT, Z and Laplace Transforms  (leaves 765..780, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 765 | `d509dea6` | `Rule` | `Discrete Fourier series (DFS) definition` | `X~[k] = sum_(n=0..N-1) x~[n]*e**(-2*pi*i*n*k/N) for an N-periodic sequence x~, x~[n] = (1/N)*sum_(k=0..N-1) X~[k]*e**(2*pi*i*n*k/N)` |
| 766 | `65b8787e` | `Rule` | `DFT equals one period of the DFS` | `X[k] = X~[k] for k = 0..N-1, with x the first period of x~` |
| 767 | `a9a140d3` | `Rule` | `DFS coefficients: c_k` | `X~[k]/N are the exponential Fourier-series coefficients of the periodic sequence` |
| 768 | `ef22cd8d` | `Rule` | `DTFT of a periodic sequence` | `sum_(k) (2*pi/N)*X~[k]*delta_c(omega - 2*pi*k/N) with delta_c the continuous-variable Dirac delta (a spectral line spectrum)` |
| 769 | `dbaa799b` | `Rule` | `DFS property correspondence` | `every DFT property holds for the DFS with circular operations replaced by ordinary shifts and convolutions of the periodic sequence` |
| 770 | `66521b06` | `Rule` | `Periodic convolution` | `the DFS of the periodic convolution sum_(m=0..N-1) x~[m]*y~[n - m] is X~[k]*Y~[k]` |
| 771 | `960d7413` | `Rule` | `Continuous Fourier series` | `x_c(t) = sum_(k in Z) c_k*e**(2*pi*i*k*t/T0) with c_k = (1/T0)*integral(0..T0) x_c(t)*e**(-2*pi*i*k*t/T0) dt; the DFT of N samples approximates N*c_k up to the aliasing sum` |
| 772 | `30d21d84` | `Rule` | `Sampled-signal spectrum (Poisson): for x_c with sufficiently rapid decay, the DTFT of x[n] = x_c(n*T) is X_dtft(2*pi*f*T)` | `(1/T)*sum_(r in Z) X_c(f - r/T) with X_c(f) = integral x_c(t)*e**(-2*pi*i*f*t) dt (aliasing sum)` |
| 773 | `6a40ed2d` | `Rule` | `Continuous FT sampling` | `the DFT bins correspond to frequencies f_k = k/(N*T) and the Riemann-sum scaling is X_c(f_k) ~ T*X[k] (with the window and aliasing caveats above)` |
| 774 | `122d3156` | `Rule` | `Laplace transform of a finite-duration impulse train: L{sum_(n=0..N-1) x[n]*delta(t - n*T)}(s)` | `sum_(n) x[n]*e**(-s*n*T) = X_z(z = e**(s*T))` |
| 775 | `dfeb1605` | `Rule` | `DFT bins as Laplace samples: X[k]` | `X_z(e**(s_k*T)) with s_k = 2*pi*i*k/(N*T) on the imaginary axis; the starred Laplace transform is periodic in s with period 2*pi*i/T, so bins k and k + N coincide` |
| 776 | `1f3652cf` | `Rule` | `Laplace pair check` | `for x[n] = e**(-alpha*n*T) (a sampled decaying exponential, a = e**(-alpha*T)) the DFT is (1 - a**N)/(1 - a*W**k), the sampled counterpart of 1/(s + alpha)` |
| 777 | `db089caa` | `Rule` | `Z-transform on the unit circle` | `the DFT is the Z-transform evaluated at z_k = e**(2*pi*i*k/N), and the inverse is the Cauchy integral discretised at the same points (exact for sequences of length at most N)` |
| 778 | `3ca02ca3` | `Rule` | `Z-transform contour integral discretisation` | `x[n] = (1/(2*pi*i))*oint X_z(z)*z**(n - 1) dz becomes (1/N)*sum_(k) X[k]*e**(2*pi*i*n*k/N) when X_z is a polynomial in z**(-1) of degree < N` |
| 779 | `23380edd` | `Rule` | `Radius-r sampling` | `sampling the Z-transform on the circle of radius r gives the DFT of the exponentially weighted sequence x[n]*r**(-n) (used for aliasing control in the numerical inverse Z-transform)` |
| 780 | `e5c5278b` | `Rule` | `Numerical inverse Laplace via FFT` | `sampling F(s) along a line Re(s) = c and applying the (inverse) DFT recovers f(t)*e**(-c*t) with periodic aliasing error controlled by c and the period (Dubner-Abate, Crump)` |


### Part P12 — DFT OVER Z_N, FINITE ABELIAN GROUPS AND FINITE FIELDS  (leaves 781..817)


#### P12.C01 Group Fourier Transform on Z_N and Finite Abelian Groups  (leaves 781..802, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 781 | `bcb465bd` | `Rule` | `Characters of Z_N: chi_k(n) = e**(2*pi*i*k*n/N), k in Z_N, are the N distinct homomorphisms Z_N` | `U(1) (complex numbers of modulus one); the dual group of Z_N is isomorphic to Z_N` |
| 782 | `5d2938bb` | `Rule` | `DFT as group Fourier transform on Z_N: X[k]` | `sum_(n in Z_N) x[n]*conj(chi_k(n)) = <x, chi_k> (inner product linear in the first slot)` |
| 783 | `dccc48e4` | `Rule` | `Inversion on Z_N: x[n]` | `(1/N)*sum_(k in Z_N) X[k]*chi_k(n)` |
| 784 | `cf25a9f9` | `Rule` | `Character orthogonality` | `sum_(n in Z_N) chi_k(n)*conj(chi_l(n)) = N*delta[k - l] and sum_(k in Z_N) chi_k(n)*conj(chi_k(m)) = N*delta[n - m]` |
| 785 | `eb2ed92d` | `Rule` | `Finite abelian group G: the dual group G^ = Hom(G, U(1)) has \|G^\| = \|G\| and G^ is non-canonically isomorphic to G; the canonical isomorphism is G` | `G^^ (Pontryagin duality for finite groups)` |
| 786 | `e0e27d95` | `Rule` | `Fundamental theorem structure` | `every finite abelian group is G = Z_(N1) x ... x Z_(Nr) (invariant factors), its characters are chi_(k1..kr)(n1..nr) = e**(2*pi*i*sum_(j) k_j*n_j/N_j)` |
| 787 | `7d8fab10` | `Rule` | `Fourier transform on G: f_hat(chi)` | `sum_(g in G) f(g)*conj(chi(g)) (unnormalised), inversion f(g) = (1/\|G\|)*sum_(chi in G^) f_hat(chi)*chi(g)` |
| 788 | `ab278883` | `Rule` | `Plancherel on G: sum_(g) \|f(g)\|**2` | `(1/\|G\|)*sum_(chi) \|f_hat(chi)\|**2` |
| 789 | `3db0fce5` | `Rule` | `Convolution on G` | `(f * h)(g) = sum_(a in G) f(a)*h(g - a) satisfies (f * h)_hat = f_hat*h_hat` |
| 790 | `b2760425` | `Rule` | `Product of groups` | `the Fourier transform on G1 x G2 is the tensor product of the Fourier transforms on G1 and G2 (separable multidimensional DFT, see the FFT2/ND sibling)` |
| 791 | `423a8eae` | `Rule` | `Chinese remainder decomposition` | `for gcd(N1, N2) = 1, Z_(N1*N2) is isomorphic to Z_N1 x Z_N2, so the 1D DFT of length N1*N2 is a 2D DFT of size N1 x N2 after index remapping (Good-Thomas prime-factor structure)` |
| 792 | `4bea8995` | `Rule` | `Elementary abelian 2-group` | `for G = Z_2**m the characters are the Walsh functions chi_s(x) = (-1)**(s . x) and the group Fourier transform is the Walsh-Hadamard transform (see the Walsh-Hadamard sibling catalog)` |
| 793 | `0e99df17` | `Rule` | `Elementary abelian p-group` | `for G = Z_p**m the transform is the m-dimensional DFT of size p**m (p-ary Walsh-Hadamard generalisation)` |
| 794 | `74a5627e` | `Rule` | `Subgroup periodisation and annihilator` | `for a subgroup H of G with annihilator H_perp = {chi : chi\|_H = 1}, the H-periodisation f_H(g) = sum_(h in H) f(g + h) has transform \|H\|*f_hat restricted to H_perp (zero off H_perp); for Z_N with H = <N/d> (order d) the result is the decimation-periodic statement of the property part` |
| 795 | `edd27f9b` | `Rule` | `Restriction and quotient duality` | `restricting f to H and transforming over H gives the average of f_hat over the cosets of H_perp (decimation in frequency)` |
| 796 | `2a746896` | `Rule` | `Real functions` | `f real iff f_hat(chi^-1) = conj(f_hat(chi)) on any finite abelian group` |
| 797 | `c02358e3` | `Rule` | `Translation and modulation` | `(f(. - a))_hat(chi) = conj(chi(a))*f_hat(chi), and (chi_0 * f)_hat(chi) = f_hat(chi*chi_0^-1)` |
| 798 | `7b6163f3` | `Rule` | `Uncertainty on G` | `\|supp f\|*\|supp f_hat\| >= \|G\| for f != 0 (Donoho-Stark for abelian groups; Matolcsi-Szucs)` |
| 799 | `4e60061a` | `Rule` | `Heisenberg group of Z_N` | `the operators S (shift) and M (modulation) satisfy M*S = W*S*M and generate a representation of the order N**3 Heisenberg group; the DFT is the intertwiner F*S*F**(-1) = M` |
| 800 | `88b07771` | `Rule` | `Non-abelian groups (definition level)` | `for a finite group G with irreducible unitary representations rho of dimension d_rho, f_hat(rho) = sum_(g) f(g)*rho(g) (a d_rho x d_rho matrix); inversion f(g) = (1/\|G\|)*sum_(rho) d_rho*tr(f_hat(rho)*rho(g)**H); Plancherel sum_(g) \|f(g)\|**2 = (1/\|G\|)*sum_(rho) d_rho*\|\|f_hat(rho)\|\|_F**2; sum_(rho) d_rho**2 = \|G\|` |
| 801 | `cc5c7a84` | `Rule` | `Symmetric group S_3 example` | `irreps of dimensions 1, 1, 2 with 1 + 1 + 4 = 6 = \|S_3\|, so the Fourier transform of a function on S_3 is two scalars and one 2 x 2 matrix` |
| 802 | `d139508b` | `Rule` | `Cyclic-group special case` | `all irreps of an abelian group have dimension 1 and are exactly the characters, recovering the DFT` |


#### P12.C02 DFT over Rings and Finite Fields  (leaves 803..817, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 803 | `94bfed32` | `Rule` | `Principal N-th root of unity in a commutative ring R` | `an element w with w**N = 1 and sum_(j=0..N-1) w**(j*k) = 0 for k = 1..N-1; then the transform X[k] = sum_(n) x[n]*w**(n*k) over R is invertible with inverse (1/N)*sum_(k) X[k]*w**(-n*k) provided N is a unit in R` |
| 804 | `e9b3f5db` | `Rule` | `Number-theoretic transform (NTT)` | `the DFT over R = Z_p with p prime, N dividing p - 1 and w a primitive N-th root of unity modulo p; all properties of the complex DFT (shift, convolution theorem, inversion) hold verbatim (see the NTT sibling catalog)` |
| 805 | `bb01b10e` | `Rule` | `Existence over Z_p` | `a primitive N-th root of unity exists in Z_p iff N divides p - 1, taken as w = g**((p - 1)/N) for a primitive root g of p` |
| 806 | `e69b4f8e` | `Rule` | `Example modulus` | `p = 998244353 = 119*2**23 + 1 supports NTT lengths N = 2**j for j <= 23 with primitive root 3` |
| 807 | `932acc27` | `Rule` | `Fermat number transform` | `modulo F_t = 2**(2**t) + 1 the element 2 has order 2**(t+1) (and 4 has order 2**t), giving a transform of length 2**(t+1) with multiplications by powers of two as shifts` |
| 808 | `0103ceeb` | `Rule` | `Ring Z_(2**m + 1) (Schonhage-Strassen, m a power of two)` | `2 is a principal 2*m-th root of unity modulo 2**m + 1 (2**m = -1), used for large-integer multiplication` |
| 809 | `eb2a8d93` | `Rule` | `Finite field extension` | `F_q has a primitive N-th root of unity iff N divides q - 1; the DFT of length N over F_q then exists with N invertible when gcd(N, p) = 1 for q = p**e` |
| 810 | `f5b68bb6` | `Rule` | `Additive characters of F_q: psi_a(x) = e**(2*pi*i*Tr(a*x)/p) with Tr the absolute trace F_q` | `F_p; the Fourier transform on the additive group of F_q is f_hat(a) = sum_(x in F_q) f(x)*conj(psi_a(x)), a finite abelian group transform (not a DFT over a field in the sense of the NTT)` |
| 811 | `1a3512e9` | `Rule` | `Multiplicative characters and Gauss sums` | `for a multiplicative character chi of F_q and additive character psi, G(chi, psi) = sum_(x in F_q^*) chi(x)*psi(x) has \|G(chi, psi)\| = sqrt(q) for nontrivial chi and psi, G(trivial chi) = -1` |
| 812 | `f1690ff2` | `Rule` | `Mellin-type transform on F_q^*` | `the Fourier transform on the cyclic multiplicative group F_q^* of order q - 1 is a DFT of length q - 1 (used in Rader's algorithm for prime N)` |
| 813 | `4b02c1ab` | `Rule` | `Reed-Solomon code in spectral form` | `for length N = q - 1 over F_q, the codeword c[n] is the inverse DFT of a spectrum C[k] that vanishes at 2*t prescribed consecutive bins, which gives minimum distance at least 2*t + 1 (BCH bound)` |
| 814 | `747ec104` | `Rule` | `Spectral view of cyclic codes` | `a cyclic code of length N over F_q has a check polynomial whose roots are N-th roots of unity in an extension; codewords are sequences whose DFT vanishes on a prescribed set of bins` |
| 815 | `bba0b310` | `Rule` | `Linear complexity and DFT (Blahut)` | `the linear complexity of a periodic sequence over F_q equals the Hamming weight of its DFT over an extension field (Blahut theorem)` |
| 816 | `0a4ff47a` | `Rule` | `Matrix-valued DFT` | `for x[n] in C**(d x d) the matrix-valued DFT X[k] = sum_(n) x[n]*W**(n*k) acts entrywise; block-circulant matrices with d x d blocks are block-diagonalised into N blocks X[k] (diagonalisation of block-circulant systems)` |
| 817 | `3df8b39f` | `Rule` | `Quaternionic DFT (definition level)` | `X[k] = sum_(n) x[n]*e**(-mu*2*pi*n*k/N) with a unit pure quaternion mu has left and right variants because quaternions do not commute; inversion and Parseval hold with the matching conjugate` |


### Part P13 — DFT OF SMALL SIZES N = 1..16 AND 32  (leaves 818..901)


#### P13.C01 Small-Size Tables (N = 1..16 and 32)  (leaves 818..901, 84 leaves)

| ord | key | kind | expression | value (numeric to 12 digits, exact radicals where they exist) |
|---:|:---|:---|:---|:---|
| | | | **Powers of the primitive root W_N = e**(-2*pi*i/N), m = 0..N-1** | |
| 818 | `1e7d41ad` | `Row` | `W_1**m` | `1.000000000000 + 0.000000000000i` |
| 819 | `7d7c76f2` | `Row` | `W_2**m` | `1.000000000000 + 0.000000000000i; -1.000000000000 + 0.000000000000i` |
| 820 | `738add4b` | `Row` | `W_3**m` | `1.000000000000 + 0.000000000000i; -0.500000000000 - 0.866025403784i; -0.500000000000 + 0.866025403784i` |
| 821 | `aa2bc9d0` | `Row` | `W_4**m` | `1.000000000000 + 0.000000000000i; 0.000000000000 - 1.000000000000i; -1.000000000000 + 0.000000000000i; 0.000000000000 + 1.000000000000i` |
| 822 | `e6b6bfb9` | `Row` | `W_5**m` | `1.000000000000 + 0.000000000000i; 0.309016994375 - 0.951056516295i; -0.809016994375 - 0.587785252292i; -0.809016994375 + 0.587785252292i; 0.309016994375 + 0.951056516295i` |
| 823 | `faebe1be` | `Row` | `W_6**m` | `1.000000000000 + 0.000000000000i; 0.500000000000 - 0.866025403784i; -0.500000000000 - 0.866025403784i; -1.000000000000 + 0.000000000000i; -0.500000000000 + 0.866025403784i; 0.500000000000 + 0.866025403784i` |
| 824 | `4a7f7447` | `Row` | `W_7**m` | `1.000000000000 + 0.000000000000i; 0.623489801859 - 0.781831482468i; -0.222520933956 - 0.974927912182i; -0.900968867902 - 0.433883739118i; -0.900968867902 + 0.433883739118i; -0.222520933956 + 0.974927912182i; 0.623489801859 + 0.781831482468i` |
| 825 | `9644038c` | `Row` | `W_8**m` | `1.000000000000 + 0.000000000000i; 0.707106781187 - 0.707106781187i; 0.000000000000 - 1.000000000000i; -0.707106781187 - 0.707106781187i; -1.000000000000 + 0.000000000000i; -0.707106781187 + 0.707106781187i; 0.000000000000 + 1.000000000000i; 0.707106781187 + 0.707106781187i` |
| 826 | `54bca875` | `Row` | `W_9**m` | `1.000000000000 + 0.000000000000i; 0.766044443119 - 0.642787609687i; 0.173648177667 - 0.984807753012i; -0.500000000000 - 0.866025403784i; -0.939692620786 - 0.342020143326i; -0.939692620786 + 0.342020143326i; -0.500000000000 + 0.866025403784i; 0.173648177667 + 0.984807753012i; 0.766044443119 + 0.642787609687i` |
| 827 | `be5ddcf9` | `Row` | `W_10**m` | `1.000000000000 + 0.000000000000i; 0.809016994375 - 0.587785252292i; 0.309016994375 - 0.951056516295i; -0.309016994375 - 0.951056516295i; -0.809016994375 - 0.587785252292i; -1.000000000000 + 0.000000000000i; -0.809016994375 + 0.587785252292i; -0.309016994375 + 0.951056516295i; 0.309016994375 + 0.951056516295i; 0.809016994375 + 0.587785252292i` |
| 828 | `81d15410` | `Row` | `W_11**m` | `1.000000000000 + 0.000000000000i; 0.841253532831 - 0.540640817456i; 0.415415013002 - 0.909631995355i; -0.142314838273 - 0.989821441881i; -0.654860733945 - 0.755749574354i; -0.959492973614 - 0.281732556841i; -0.959492973614 + 0.281732556841i; -0.654860733945 + 0.755749574354i; -0.142314838273 + 0.989821441881i; 0.415415013002 + 0.909631995355i; 0.841253532831 + 0.540640817456i` |
| 829 | `2224fe87` | `Row` | `W_12**m` | `1.000000000000 + 0.000000000000i; 0.866025403784 - 0.500000000000i; 0.500000000000 - 0.866025403784i; 0.000000000000 - 1.000000000000i; -0.500000000000 - 0.866025403784i; -0.866025403784 - 0.500000000000i; -1.000000000000 + 0.000000000000i; -0.866025403784 + 0.500000000000i; -0.500000000000 + 0.866025403784i; 0.000000000000 + 1.000000000000i; 0.500000000000 + 0.866025403784i; 0.866025403784 + 0.500000000000i` |
| 830 | `d292fefe` | `Row` | `W_13**m` | `1.000000000000 + 0.000000000000i; 0.885456025653 - 0.464723172044i; 0.568064746731 - 0.822983865894i; 0.120536680255 - 0.992708874098i; -0.354604887043 - 0.935016242685i; -0.748510748171 - 0.663122658241i; -0.970941817426 - 0.239315664288i; -0.970941817426 + 0.239315664288i; -0.748510748171 + 0.663122658241i; -0.354604887043 + 0.935016242685i; 0.120536680255 + 0.992708874098i; 0.568064746731 + 0.822983865894i; 0.885456025653 + 0.464723172044i` |
| 831 | `f6245eed` | `Row` | `W_14**m` | `1.000000000000 + 0.000000000000i; 0.900968867902 - 0.433883739118i; 0.623489801859 - 0.781831482468i; 0.222520933956 - 0.974927912182i; -0.222520933956 - 0.974927912182i; -0.623489801859 - 0.781831482468i; -0.900968867902 - 0.433883739118i; -1.000000000000 + 0.000000000000i; -0.900968867902 + 0.433883739118i; -0.623489801859 + 0.781831482468i; -0.222520933956 + 0.974927912182i; 0.222520933956 + 0.974927912182i; 0.623489801859 + 0.781831482468i; 0.900968867902 + 0.433883739118i` |
| 832 | `478bb244` | `Row` | `W_15**m` | `1.000000000000 + 0.000000000000i; 0.913545457643 - 0.406736643076i; 0.669130606359 - 0.743144825477i; 0.309016994375 - 0.951056516295i; -0.104528463268 - 0.994521895368i; -0.500000000000 - 0.866025403784i; -0.809016994375 - 0.587785252292i; -0.978147600734 - 0.207911690818i; -0.978147600734 + 0.207911690818i; -0.809016994375 + 0.587785252292i; -0.500000000000 + 0.866025403784i; -0.104528463268 + 0.994521895368i; 0.309016994375 + 0.951056516295i; 0.669130606359 + 0.743144825477i; 0.913545457643 + 0.406736643076i` |
| 833 | `4b30678b` | `Row` | `W_16**m` | `1.000000000000 + 0.000000000000i; 0.923879532511 - 0.382683432365i; 0.707106781187 - 0.707106781187i; 0.382683432365 - 0.923879532511i; 0.000000000000 - 1.000000000000i; -0.382683432365 - 0.923879532511i; -0.707106781187 - 0.707106781187i; -0.923879532511 - 0.382683432365i; -1.000000000000 + 0.000000000000i; -0.923879532511 + 0.382683432365i; -0.707106781187 + 0.707106781187i; -0.382683432365 + 0.923879532511i; 0.000000000000 + 1.000000000000i; 0.382683432365 + 0.923879532511i; 0.707106781187 + 0.707106781187i; 0.923879532511 + 0.382683432365i` |
| 834 | `cdfc184d` | `Row` | `W_32**m` | `1.000000000000 + 0.000000000000i; 0.980785280403 - 0.195090322016i; 0.923879532511 - 0.382683432365i; 0.831469612303 - 0.555570233020i; 0.707106781187 - 0.707106781187i; 0.555570233020 - 0.831469612303i; 0.382683432365 - 0.923879532511i; 0.195090322016 - 0.980785280403i; 0.000000000000 - 1.000000000000i; -0.195090322016 - 0.980785280403i; -0.382683432365 - 0.923879532511i; -0.555570233020 - 0.831469612303i; -0.707106781187 - 0.707106781187i; -0.831469612303 - 0.555570233020i; -0.923879532511 - 0.382683432365i; -0.980785280403 - 0.195090322016i; -1.000000000000 + 0.000000000000i; -0.980785280403 + 0.195090322016i; -0.923879532511 + 0.382683432365i; -0.831469612303 + 0.555570233020i; -0.707106781187 + 0.707106781187i; -0.555570233020 + 0.831469612303i; -0.382683432365 + 0.923879532511i; -0.195090322016 + 0.980785280403i; 0.000000000000 + 1.000000000000i; 0.195090322016 + 0.980785280403i; 0.382683432365 + 0.923879532511i; 0.555570233020 + 0.831469612303i; 0.707106781187 + 0.707106781187i; 0.831469612303 + 0.555570233020i; 0.923879532511 + 0.382683432365i; 0.980785280403 + 0.195090322016i` |
| | | | **Exact radical form of W_N = cos(2*pi/N) - i*sin(2*pi/N)** | |
| 835 | `8d8d9129` | `Row` | `exact W_1` | `1` |
| 836 | `8a8d8c70` | `Row` | `exact W_2` | `-1` |
| 837 | `8b8d8e03` | `Row` | `exact W_3` | `-1/2 - i*sqrt(3)/2` |
| 838 | `908d95e2` | `Row` | `exact W_4` | `-i` |
| 839 | `918d9775` | `Row` | `exact W_5` | `(sqrt(5) - 1)/4 - i*sqrt(10 + 2*sqrt(5))/4` |
| 840 | `8e8d92bc` | `Row` | `exact W_6` | `1/2 - i*sqrt(3)/2` |
| 841 | `948d9c2e` | `Row` | `exact W_8` | `(1 - i)*sqrt(2)/2` |
| 842 | `eedb6a5b` | `Row` | `exact W_10` | `(sqrt(5) + 1)/4 - i*sqrt(10 - 2*sqrt(5))/4` |
| 843 | `f0db6d81` | `Row` | `exact W_12` | `sqrt(3)/2 - i/2` |
| 844 | `f4db73cd` | `Row` | `exact W_16` | `sqrt(2 + sqrt(2))/2 - i*sqrt(2 - sqrt(2))/2` |
| | | | **cos(2*pi/N): exact form or minimal polynomial** | |
| 845 | `b320a9ba` | `Row` | `cos(2*pi/1)` | `1 = 1.000000000000` |
| 846 | `0b2372d9` | `Row` | `cos(2*pi/2)` | `-1 = -1.000000000000` |
| 847 | `2f25ea1c` | `Row` | `cos(2*pi/3)` | `-1/2 = -0.500000000000` |
| 848 | `27149463` | `Row` | `cos(2*pi/4)` | `0 = 0.000000000000` |
| 849 | `0b16a6e6` | `Row` | `cos(2*pi/5)` | `(sqrt(5) - 1)/4 = 0.309016994375` |
| 850 | `33192475` | `Row` | `cos(2*pi/6)` | `1/2 = 0.500000000000` |
| 851 | `a71c19a8` | `Row` | `cos(2*pi/7)` | `root of 8*x**3 + 4*x**2 - 4*x - 1 = 0 (degree 3 = phi(N)/2), value 0.623489801859` |
| 852 | `8f0aaabf` | `Row` | `cos(2*pi/8)` | `sqrt(2)/2 = 0.707106781187` |
| 853 | `b30d2202` | `Row` | `cos(2*pi/9)` | `root of 8*x**3 - 6*x + 1 = 0 (degree 3 = phi(N)/2), value 0.766044443119` |
| 854 | `73326dc4` | `Row` | `cos(2*pi/10)` | `(sqrt(5) + 1)/4 = 0.809016994375` |
| 855 | `0f2f91c1` | `Row` | `cos(2*pi/11)` | `root of 32*x**5 + 16*x**4 - 32*x**3 - 12*x**2 + 6*x + 1 = 0 (degree 5 = phi(N)/2), value 0.841253532831` |
| 856 | `172d5fc2` | `Row` | `cos(2*pi/12)` | `sqrt(3)/2 = 0.866025403784` |
| 857 | `f32ae87f` | `Row` | `cos(2*pi/13)` | `root of 64*x**6 + 32*x**5 - 80*x**4 - 32*x**3 + 24*x**2 + 6*x - 1 = 0 (degree 6 = phi(N)/2), value 0.885456025653` |
| 858 | `8b280630` | `Row` | `cos(2*pi/14)` | `root of 8*x**3 - 4*x**2 - 4*x + 1 = 0 (degree 3 = phi(N)/2), value 0.900968867902` |
| 859 | `7725a81d` | `Row` | `cos(2*pi/15)` | `root of 16*x**4 - 8*x**3 - 16*x**2 + 8*x + 1 = 0 (degree 4 = phi(N)/2), value 0.913545457643` |
| 860 | `8f238f4e` | `Row` | `cos(2*pi/16)` | `sqrt(2 + sqrt(2))/2 = 0.923879532511` |
| 861 | `6da2e57c` | `Row` | `cos(2*pi/32)` | `sqrt(2 + sqrt(2 + sqrt(2)))/2 = 0.980785280403` |
| | | | **DFT of the ramp x[n] = n, n = 0..N-1: X[0] = N*(N - 1)/2 and X[k] = -N/2 + i*(N/2)*cot(pi*k/N), k = 1..floor(N/2) listed, X[N - k] = conj(X[k])** | |
| 862 | `62a74305` | `Row` | `ramp DFT, N = 1` | `X[0] = 0` |
| 863 | `5fa73e4c` | `Row` | `ramp DFT, N = 2` | `X[0] = 1; X[1] = -1.000000000000 + 0.000000000000i` |
| 864 | `60a73fdf` | `Row` | `ramp DFT, N = 3` | `X[0] = 3; X[1] = -1.500000000000 + 0.866025403784i` |
| 865 | `5da73b26` | `Row` | `ramp DFT, N = 4` | `X[0] = 6; X[1] = -2.000000000000 + 2.000000000000i; X[2] = -2.000000000000 + 0.000000000000i` |
| 866 | `5ea73cb9` | `Row` | `ramp DFT, N = 5` | `X[0] = 10; X[1] = -2.500000000000 + 3.440954801178i; X[2] = -2.500000000000 + 0.812299240582i` |
| 867 | `5ba73800` | `Row` | `ramp DFT, N = 6` | `X[0] = 15; X[1] = -3.000000000000 + 5.196152422707i; X[2] = -3.000000000000 + 1.732050807569i; X[3] = -3.000000000000 + 0.000000000000i` |
| 868 | `5ca73993` | `Row` | `ramp DFT, N = 7` | `X[0] = 21; X[1] = -3.500000000000 + 7.267824888003i; X[2] = -3.500000000000 + 2.791156861088i; X[3] = -3.500000000000 + 0.798852160366i` |
| 869 | `69a74e0a` | `Row` | `ramp DFT, N = 8` | `X[0] = 28; X[1] = -4.000000000000 + 9.656854249492i; X[2] = -4.000000000000 + 4.000000000000i; X[3] = -4.000000000000 + 1.656854249492i; X[4] = -4.000000000000 + 0.000000000000i` |
| 870 | `6aa74f9d` | `Row` | `ramp DFT, N = 9` | `X[0] = 36; X[1] = -4.500000000000 + 12.363648387546i; X[2] = -4.500000000000 + 5.362891166674i; X[3] = -4.500000000000 + 2.598076211353i; X[4] = -4.500000000000 + 0.793471413188i` |
| 871 | `824ecc6f` | `Row` | `ramp DFT, N = 10` | `X[0] = 45; X[1] = -5.000000000000 + 15.388417685876i; X[2] = -5.000000000000 + 6.881909602356i; X[3] = -5.000000000000 + 3.632712640027i; X[4] = -5.000000000000 + 1.624598481165i; X[5] = -5.000000000000 + 0.000000000000i` |
| 872 | `814ecadc` | `Row` | `ramp DFT, N = 11` | `X[0] = 55; X[1] = -5.500000000000 + 18.731279813891i; X[2] = -5.500000000000 + 8.558167051365i; X[3] = -5.500000000000 + 4.765777128987i; X[4] = -5.500000000000 + 2.511765838470i; X[5] = -5.500000000000 + 0.790780616972i` |
| 873 | `844ecf95` | `Row` | `ramp DFT, N = 12` | `X[0] = 66; X[1] = -6.000000000000 + 22.392304845413i; X[2] = -6.000000000000 + 10.392304845413i; X[3] = -6.000000000000 + 6.000000000000i; X[4] = -6.000000000000 + 3.464101615138i; X[5] = -6.000000000000 + 1.607695154587i; X[6] = -6.000000000000 + 0.000000000000i` |
| 874 | `834ece02` | `Row` | `ramp DFT, N = 13` | `X[0] = 78; X[1] = -6.500000000000 + 26.371536656648i; X[2] = -6.500000000000 + 12.384715273470i; X[3] = -6.500000000000 + 7.336983290572i; X[4] = -6.500000000000 + 4.486626052800i; X[5] = -6.500000000000 + 2.465124840138i; X[6] = -6.500000000000 + 0.789242890945i` |
| 875 | `7e4ec623` | `Row` | `ramp DFT, N = 14` | `X[0] = 91; X[1] = -7.000000000000 + 30.669003872744i; X[2] = -7.000000000000 + 14.535649776006i; X[3] = -7.000000000000 + 8.777722363639i; X[4] = -7.000000000000 + 5.582313722177i; X[5] = -7.000000000000 + 3.371022331653i; X[6] = -7.000000000000 + 1.597704320731i; X[7] = -7.000000000000 + 0.000000000000i` |
| 876 | `7d4ec490` | `Row` | `ramp DFT, N = 15` | `X[0] = 105; X[1] = -7.500000000000 + 35.284725821088i; X[2] = -7.500000000000 + 16.845275804282i; X[3] = -7.500000000000 + 10.322864403534i; X[4] = -7.500000000000 + 6.753030332234i; X[5] = -7.500000000000 + 4.330127018922i; X[6] = -7.500000000000 + 2.436897721747i; X[7] = -7.500000000000 + 0.788281764493i` |
| 877 | `804ec949` | `Row` | `ramp DFT, N = 16` | `X[0] = 120; X[1] = -8.000000000000 + 40.218715937007i; X[2] = -8.000000000000 + 19.313708498985i; X[3] = -8.000000000000 + 11.972846101324i; X[4] = -8.000000000000 + 8.000000000000i; X[5] = -8.000000000000 + 5.345429103354i; X[6] = -8.000000000000 + 3.313708498985i; X[7] = -8.000000000000 + 1.591298939037i; X[8] = -8.000000000000 + 0.000000000000i` |
| 878 | `1449a217` | `Row` | `ramp DFT, N = 32` | `X[0] = 496; X[1] = -16.000000000000 + 162.450726201742i; X[2] = -16.000000000000 + 80.437431874014i; X[3] = -16.000000000000 + 52.744931343013i; X[4] = -16.000000000000 + 38.627416997970i; X[5] = -16.000000000000 + 29.933894588630i; X[6] = -16.000000000000 + 23.945692202648i; X[7] = -16.000000000000 + 19.496056409408i; X[8] = -16.000000000000 + 16.000000000000i; X[9] = -16.000000000000 + 13.130860653259i; X[10] = -16.000000000000 + 10.690858206709i; X[11] = -16.000000000000 + 8.552178175213i; X[12] = -16.000000000000 + 6.627416997970i; X[13] = -16.000000000000 + 4.853546937717i; X[14] = -16.000000000000 + 3.182597878075i; X[15] = -16.000000000000 + 1.575862453715i; X[16] = -16.000000000000 + 0.000000000000i` |
| | | | **Unitary DFT U_N: eigenvalue multiplicities, trace and determinant** | |
| 879 | `3eef18ba` | `Row` | `spectrum of U_1` | `+1 x 1, -1 x 0, -i x 0, +i x 0; tr U_1 = 1; det U_1 = 1` |
| 880 | `3def1727` | `Row` | `spectrum of U_2` | `+1 x 1, -1 x 1, -i x 0, +i x 0; tr U_2 = 0; det U_2 = -1` |
| 881 | `3cef1594` | `Row` | `spectrum of U_3` | `+1 x 1, -1 x 1, -i x 1, +i x 0; tr U_3 = -i; det U_3 = i` |
| 882 | `3bef1401` | `Row` | `spectrum of U_4` | `+1 x 2, -1 x 1, -i x 1, +i x 0; tr U_4 = 1 - i; det U_4 = i` |
| 883 | `3aef126e` | `Row` | `spectrum of U_5` | `+1 x 2, -1 x 1, -i x 1, +i x 1; tr U_5 = 1; det U_5 = -1` |
| 884 | `39ef10db` | `Row` | `spectrum of U_6` | `+1 x 2, -1 x 2, -i x 1, +i x 1; tr U_6 = 0; det U_6 = 1` |
| 885 | `38ef0f48` | `Row` | `spectrum of U_7` | `+1 x 2, -1 x 2, -i x 2, +i x 1; tr U_7 = -i; det U_7 = -i` |
| 886 | `37ef0db5` | `Row` | `spectrum of U_8` | `+1 x 3, -1 x 2, -i x 2, +i x 1; tr U_8 = 1 - i; det U_8 = -i` |
| 887 | `36ef0c22` | `Row` | `spectrum of U_9` | `+1 x 3, -1 x 2, -i x 2, +i x 2; tr U_9 = 1; det U_9 = 1` |
| 888 | `9c63a13e` | `Row` | `spectrum of U_10` | `+1 x 3, -1 x 3, -i x 2, +i x 2; tr U_10 = 0; det U_10 = -1` |
| 889 | `9d63a2d1` | `Row` | `spectrum of U_11` | `+1 x 3, -1 x 3, -i x 3, +i x 2; tr U_11 = -i; det U_11 = i` |
| 890 | `9a639e18` | `Row` | `spectrum of U_12` | `+1 x 4, -1 x 3, -i x 3, +i x 2; tr U_12 = 1 - i; det U_12 = i` |
| 891 | `9b639fab` | `Row` | `spectrum of U_13` | `+1 x 4, -1 x 3, -i x 3, +i x 3; tr U_13 = 1; det U_13 = -1` |
| 892 | `a063a78a` | `Row` | `spectrum of U_14` | `+1 x 4, -1 x 4, -i x 3, +i x 3; tr U_14 = 0; det U_14 = 1` |
| 893 | `a163a91d` | `Row` | `spectrum of U_15` | `+1 x 4, -1 x 4, -i x 4, +i x 3; tr U_15 = -i; det U_15 = -i` |
| 894 | `9e63a464` | `Row` | `spectrum of U_16` | `+1 x 5, -1 x 4, -i x 4, +i x 3; tr U_16 = 1 - i; det U_16 = -i` |
| 895 | `925f1452` | `Row` | `spectrum of U_32` | `+1 x 9, -1 x 8, -i x 8, +i x 7; tr U_32 = 1 - i; det U_32 = -i` |
| | | | **Explicit small DFTs** | |
| 896 | `0c1a268c` | `Row` | `N = 2, any x` | `X = (x[0] + x[1], x[0] - x[1])` |
| 897 | `4cfc2279` | `Row` | `N = 3, any x` | `X[0] = x0 + x1 + x2, X[1] = x0 + x1*W + x2*W**2, X[2] = x0 + x1*W**2 + x2*W with W = -1/2 - i*sqrt(3)/2` |
| 898 | `d40beff2` | `Row` | `N = 4, any x` | `X[0] = x0 + x1 + x2 + x3, X[1] = (x0 - x2) - i*(x1 - x3), X[2] = (x0 + x2) - (x1 + x3), X[3] = (x0 - x2) + i*(x1 - x3)` |
| 899 | `1fdafb06` | `Row` | `N = 4, x = (1, 2, 3, 4)` | `X = (10, -2 + 2*i, -2, -2 - 2*i)` |
| 900 | `15c80a2e` | `Row` | `N = 4, x = (1, 0, 0, 0), (1, 1, 1, 1), (1, -1, 1, -1), (1, i, -1, -i)` | `(1, 1, 1, 1), (4, 0, 0, 0), (0, 0, 4, 0), (0, 4, 0, 0)` |
| 901 | `1d3b9bc1` | `Row` | `N = 8, x = (1, 1, 1, 1, 0, 0, 0, 0) (pulse of length 4)` | `X[k] = e**(-3*pi*i*k/8)*sin(pi*k/2)/sin(pi*k/8) for k != 0: X[0] = 4, X[1] = 1 - i*(1 + sqrt(2)), X[2] = 0, X[3] = 1 - i*(sqrt(2) - 1), X[4] = 0, X[5] = 1 + i*(sqrt(2) - 1), X[6] = 0, X[7] = 1 + i*(1 + sqrt(2))` |


### Part P14 — NUMBER-THEORETIC STRUCTURE: GAUSS SUMS, RAMANUJAN SUMS, RADER  (leaves 902..943)


#### P14.C01 Quadratic Gauss Sums  (leaves 902..920, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 902 | `2a9389fc` | `Rule` | `Quadratic Gauss sum definition: G(a; N)` | `sum_(n=0..N-1) e**(2*pi*i*a*n**2/N) (a integer; the trace of the DFT matrix is conj(G(1; N)))` |
| 903 | `8ef374b6` | `Rule` | `Gauss evaluation G(1; N)` | `sqrt(N)*(1 + i) for N = 0 mod 4, sqrt(N) for N = 1 mod 4, 0 for N = 2 mod 4, i*sqrt(N) for N = 3 mod 4 (N >= 1)` |
| 904 | `f37cc604` | `Rule` | `Compact form: G(1; N)` | `sqrt(N)*(1 + i**(-N))/(1 + i**(-1)) for N >= 1 (equivalently sqrt(N)*(1 + i)*(1 + i**(-N))/2)` |
| 905 | `a6f5f882` | `Rule` | `Gauss sum for odd prime p: G(a; p)` | `(a/p)*G(1; p) with (a/p) the Legendre symbol, G(1; p) = sqrt(p) for p = 1 mod 4 and i*sqrt(p) for p = 3 mod 4, for p not dividing a` |
| 906 | `a871582e` | `Rule` | `Gauss sum for odd N and gcd(a, N) = 1: G(a; N)` | `(a/N)*G(1; N) with (a/N) the Jacobi symbol (G(1; N) = sqrt(N) for N = 1 mod 4, i*sqrt(N) for N = 3 mod 4)` |
| 907 | `22a14d50` | `Rule` | `Gauss sum when p divides a: G(a; p)` | `p (all terms equal 1)` |
| 908 | `530e152a` | `Rule` | `Modulus of a Gauss sum: \|G(a; N)\|` | `sqrt(N) for odd N with gcd(a, N) = 1 (the chirp e**(2*pi*i*a*n**2/N) has a flat DFT magnitude)` |
| 909 | `a867a9e7` | `Rule` | `Multiplicativity: G(a; m*n)` | `G(a*n; m)*G(a*m; n) for gcd(m, n) = 1` |
| 910 | `9dd70a3e` | `Rule` | `Reciprocity (Landsberg-Schaar): (1/sqrt(p))*sum_(n=0..p-1) e**(2*pi*i*n**2*q/p)` | `(e**(i*pi/4)/sqrt(2*q))*sum_(n=0..2*q-1) e**(-i*pi*n**2*p/(2*q)) for positive integers p, q` |
| 911 | `cb2c7c16` | `Rule` | `Trace of the DFT matrix: tr F_N` | `sum_(n) W_N**(n**2) = conj(G(1; N)), giving (1 - i)*sqrt(N), sqrt(N), 0, -i*sqrt(N) for N = 0, 1, 2, 3 mod 4` |
| 912 | `0f529812` | `Rule` | `Trace of F_N**2: tr(F_N**2)` | `N*tr(P) = N for N odd and 2*N for N even (P the reversal)` |
| 913 | `14014dda` | `Rule` | `Gauss sum from the DFT of a chirp` | `the chirp x[n] = e**(2*pi*i*a*n**2/N) has X[0] = G(a; N) and X[k] = G(a; N)*e**(-2*pi*i*b*k**2/N) for odd N, with b the inverse of 4*a modulo N` |
| 914 | `f460c16c` | `Rule` | `Sign of the Gauss sum and quadratic reciprocity` | `evaluating G(1; p)*G(1; q) in two ways proves the law (p/q)*(q/p) = (-1)**((p - 1)*(q - 1)/4) for distinct odd primes` |
| 915 | `e111dd2c` | `Rule` | `Eigenvalue connection` | `the trace of U_N equals G conj divided by sqrt(N), which with the multiplicity formulas gives the four-case table of eigenvalue counts` |
| 916 | `375c5a24` | `Rule` | `DFT of the quadratic-residue indicator, p odd prime: sum_(n in R) W_p**(n*k)` | `(-1 + (k/p)*conj(G(1; p)))/2 for k != 0 and (p - 1)/2 for k = 0` |
| 917 | `00ceb8e0` | `Rule` | `DFT of the Legendre symbol: sum_(n) (n/p)*W_p**(n*k)` | `(k/p)*conj(G(1; p)) for all k (zero at k = 0)` |
| 918 | `68187c3b` | `Rule` | `DFT of a primitive Dirichlet character chi modulo N: sum_(n) chi(n)*W_N**(n*k)` | `conj(chi(k))*tau_bar(chi) for gcd(k, N) = 1 where tau_bar(chi) = sum_(n) chi(n)*W_N**n; for primitive chi the formula holds for all k (zero when gcd(k, N) > 1)` |
| 919 | `6c265eef` | `Rule` | `Gauss sum of a character: tau(chi)` | `sum_(n=1..N) chi(n)*e**(2*pi*i*n/N), \|tau(chi)\|**2 = N for a primitive character chi modulo N, and tau(chi)*tau(conj(chi)) = chi(-1)*N` |
| 920 | `f5de7312` | `Rule` | `Legendre sequence as an eigenvector` | `for an odd prime p the sequence x[n] = (n/p) satisfies U_p*x = x when p = 1 mod 4 and U_p*x = -i*x when p = 3 mod 4 (unitary DFT, W = e**(-2*pi*i/p))` |


#### P14.C02 Ramanujan Sums and Divisor Structure  (leaves 921..937, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 921 | `44996cec` | `Rule` | `Ramanujan sum definition: c_N(k)` | `sum over m in 1..N with gcd(m, N) = 1 of e**(2*pi*i*k*m/N), real and integer valued` |
| 922 | `47350dbb` | `Rule` | `DFT of the coprime indicator: DFT{[gcd(n, N) = 1]}[k]` | `c_N(k) (the indicator of the units of Z_N)` |
| 923 | `f540c98f` | `Rule` | `Holder formula: c_N(k)` | `mu(N/g)*phi(N)/phi(N/g) with g = gcd(k, N), mu Moebius, phi Euler` |
| 924 | `16f11b36` | `Rule` | `Moebius-divisor form: c_N(k)` | `sum_(d divides gcd(k, N)) mu(N/d)*d` |
| 925 | `b23c6cbd` | `Rule` | `Ramanujan special values` | `c_N(0) = phi(N), c_N(1) = mu(N), c_N(k) = mu(N) when gcd(k, N) = 1, c_N(k) = phi(N) when N divides k` |
| 926 | `0ea753af` | `Rule` | `Multiplicativity in N: c_(m*n)(k)` | `c_m(k)*c_n(k) for gcd(m, n) = 1` |
| 927 | `6bd813be` | `Rule` | `Prime-power values` | `for a prime p, c_p(k) = p - 1 if p divides k and -1 otherwise; c_(p**a)(k) = 0 if p**(a-1) does not divide k, -p**(a-1) if p**(a-1) divides k but p**a does not, and phi(p**a) if p**a divides k` |
| 928 | `10402252` | `Rule` | `Sum over divisors: sum_(d divides N) c_d(k)` | `N if N divides k, else 0 (the DFT of a delta on Z_N written by gcd-classes)` |
| 929 | `554d82e2` | `Rule` | `DFT of the indicator of gcd(n, N) = d: sum_(n: gcd(n, N) = d) W_N**(n*k)` | `c_(N/d)(k) (units of the subgroup of multiples of d)` |
| 930 | `a2b7c4ca` | `Rule` | `Orthogonality of Ramanujan sums: sum_(k=1..L) c_N(k)*c_M(k) with L = lcm(N, M)` | `0 for N != M and N*phi(N) for N = M` |
| 931 | `38a3e313` | `Rule` | `DFT of a function of gcd (Dirichlet convolution)` | `for x[n] = f(gcd(n, N)), X[k] = sum_(d divides N) f(d)*c_(N/d)(k)` |
| 932 | `1baac690` | `Rule` | `Sum of Ramanujan sums over k: sum_(k=0..N-1) c_N(k)` | `1 for N = 1 and 0 for N > 1` |
| 933 | `a93cbc0d` | `Rule` | `Pillai-type identity: sum_(n=1..N) gcd(n, N)` | `sum_(d divides N) d*phi(N/d)` |
| 934 | `f9bee18b` | `Rule` | `Cyclotomic polynomial link` | `Phi_N(x) = prod over m in 1..N with gcd(m, N) = 1 of (x - W_N**(-m)), and the coefficient of x**(phi(N) - 1) is -mu(N) = -c_N(1)` |
| 935 | `a7c5455f` | `Rule` | `Galois conjugation of DFT values: for an integer-valued x and a with gcd(a, N) = 1, X[a*k] = sigma_a(X[k]) where sigma_a is the automorphism W_N` | `W_N**a of Q(W_N) (so bins k and a*k are Galois conjugates)` |
| 936 | `527614c3` | `Rule` | `Integrality` | `the DFT of an integer sequence has entries that are algebraic integers (in Z[W_N]); the DFT of a rational sequence lies in Q(W_N)` |
| 937 | `7e83e8b2` | `Rule` | `Norm of a bin` | `for integer x and gcd(k, N) = 1 the product of X[a*k] over a in (Z/N)* is the norm of X[k] from Q(W_N) to Q, a rational integer` |


#### P14.C03 Rader's Algorithm Link and Prime Lengths  (leaves 938..943, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 938 | `f024ef74` | `Rule` | `Rader reindexing, prime N = p` | `with g a primitive root modulo p and q = 0..p - 2 the bins k = g**(-q) mod p and samples n = g**m mod p convert the DFT into a cyclic convolution of length p - 1` |
| 939 | `07991f8f` | `Rule` | `Rader formula` | `X[0] = sum_(n) x[n] and X[g**(-q) mod p] - x[0] = sum_(m=0..p-2) x[g**m mod p]*W_p**(g**(m - q) mod p), q = 0..p - 2 (a cyclic cross-correlation of length p - 1)` |
| 940 | `d0e4c221` | `Rule` | `Length of the Rader convolution` | `p - 1, a highly composite number if p - 1 factors well, enabling fast prime-length FFTs (zero padding to a power of two also works, see Bluestein sibling)` |
| 941 | `5e8354c3` | `Rule` | `Multiplicative group structure` | `the bins and samples 1..p - 1 are permuted by the cyclic group (Z/p)*, which is why the DFT of prime length turns into a convolution (a Mellin-type structure on the group Z_(p-1))` |
| 942 | `9fb4063f` | `Rule` | `Winograd small-prime DFT` | `for p = 3, 5, 7 the Rader convolution of length 2, 4, 6 is evaluated with few multiplications (Winograd short convolutions; see the FFT sibling catalog)` |
| 943 | `2add7d44` | `Rule` | `Dirichlet characters diagonalise the nonzero part` | `for a multiplicative character chi of (Z/p)* extended by chi(0) = 0, the DFT maps the vector chi to tau_bar(chi)*conj(chi) (tau_bar(chi) = sum_(n) chi(n)*W_p**n), with an index-0 correction for the trivial character` |


### Part P15 — UNCERTAINTY PRINCIPLES  (leaves 944..964)


#### P15.C01 Support Uncertainty Principles  (leaves 944..957, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 944 | `996c0050` | `Rule` | `Donoho-Stark (discrete)` | `for x != 0 with N-point DFT X, \|supp x\|*\|supp X\| >= N` |
| 945 | `1d8fc547` | `Rule` | `Additive form` | `\|supp x\| + \|supp X\| >= 2*sqrt(N) (AM-GM applied to the product form)` |
| 946 | `8877cada` | `Rule` | `Sharpness of Donoho-Stark` | `equality \|supp x\|*\|supp X\| = N holds for the indicator of a subgroup (an impulse train with spacing d dividing N, support N/d) times a modulation and a shift, whose DFT is again an impulse train of support d` |
| 947 | `649246c1` | `Rule` | `Extremal sequences` | `for composite N the sequences meeting the product bound with equality are the indicators of cosets of a subgroup of Z_N times a character, that is, impulse trains with a linear phase` |
| 948 | `c13a9367` | `Rule` | `Tao's uncertainty principle (prime N)` | `for N prime and x != 0, \|supp x\| + \|supp X\| >= N + 1` |
| 949 | `6a79cdde` | `Rule` | `Tao sharpness` | `for N prime and any integers s, t >= 1 with s + t = N + 1 there is a non-zero x with \|supp x\| = s and \|supp X\| = t` |
| 950 | `b5f3a530` | `Rule` | `Proof ingredient (Chebotarev)` | `a vector supported on s indices whose spectrum vanishes on any s bins is zero when N is prime, because the corresponding s x s submatrix of F_p is invertible; hence \|supp X\| >= N - s + 1` |
| 951 | `38c6e956` | `Rule` | `Failure of Tao's bound for composite N` | `for N = d**2 (d >= 2) the impulse train with spacing d has support d and DFT support d, and d + d = 2*d < N + 1` |
| 952 | `86cc411a` | `Rule` | `Meshulam refinement for composite N` | `for N with divisors d1 <= d2 consecutive in the list of divisors, if d1 <= \|supp x\| <= d2 then \|supp X\| >= N*(d1 + d2 - \|supp x\|)/(d1*d2) (Meshulam 2006; refines Donoho-Stark between consecutive divisors)` |
| 953 | `149acf59` | `Rule` | `Concentration (Donoho-Stark robust form)` | `if x is eps_T-concentrated on a set T (\|\|x - x 1_T\|\|_2 <= eps_T*\|\|x\|\|_2) and X is eps_W-concentrated on a set W then sqrt(\|T\|*\|W\|/N) >= 1 - eps_T - eps_W` |
| 954 | `3715ea84` | `Rule` | `Recovery from missing data (Donoho-Stark)` | `if the unknown set of corrupted or missing samples has size \|T\| and the signal's spectrum is supported on a set W with 2*\|T\|*\|W\| < N then x is uniquely recoverable from the remaining samples` |
| 955 | `e2cd98c2` | `Rule` | `Compressed sensing consequence` | `an s-sparse x is uniquely determined by X on a set of 2*s bins whenever N is prime (Tao + Chebotarev) and by O(s*log**a(N)) random bins with l1-minimisation for general N (Candes-Romberg-Tao, Rudelson-Vershynin)` |
| 956 | `51ca09c8` | `Rule` | `Zero bins of a sparse sequence (prime N)` | `a non-zero x with support size s has at most s - 1 zero bins in its DFT (equivalent to Tao's bound)` |
| 957 | `c4d534de` | `Rule` | `Consecutive-zero (BCH) bound` | `if X vanishes on b consecutive bins then \|supp x\| >= b + 1 for x != 0 (Vandermonde determinant), valid for every N` |


#### P15.C02 Entropic and Variance Uncertainty Principles  (leaves 958..964, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 958 | `4ea854d0` | `Rule` | `Entropic uncertainty (Hirschman, Maassen-Uffink discrete)` | `for unit-norm x with unitary DFT X_u, H(p) + H(q) >= log N where p[n] = \|x[n]\|**2, q[k] = \|X_u[k]\|**2 and H(p) = -sum p*log p` |
| 959 | `00bf4fcb` | `Rule` | `Entropy equality cases` | `H(p) + H(q) = log N holds for the normalised indicator of a subgroup coset times a character (and its DFT)` |
| 960 | `bb84d343` | `Rule` | `Renyi entropy form` | `for 1/a + 1/b = 2 with a, b >= 1/2, H_a(p) + H_b(q) >= log N (Maassen-Uffink)` |
| 961 | `538747dc` | `Rule` | `Maximum-coherence origin` | `the entropic bound is -2*log(max_(k, n) \|U[k, n]\|) = -2*log(1/sqrt(N)) = log N, so any unitary with equal-modulus entries attains the strongest bound of this type (mutually unbiased bases)` |
| 962 | `2cf482ed` | `Rule` | `Mutually unbiased bases` | `the standard basis and the Fourier basis are mutually unbiased in C**N (all overlaps \|<e_n, f_k>\| = 1/sqrt(N))` |
| 963 | `7ae89322` | `Rule` | `Cauchy-Schwarz bound on ENBW` | `ENBW = N*sum w**2/(sum w)**2 >= 1 for every window, with equality iff w is constant` |
| 964 | `ddc09a5a` | `Rule` | `Gabor limit for the Gaussian` | `the continuous Gaussian attains the minimum time-bandwidth product sigma_t*sigma_f = 1/(4*pi) (standard deviations, ordinary frequency); discrete truncation only approximates it` |


### Part P16 — NUMERICAL CONDITIONING AND ERROR MODELS  (leaves 965..994)


#### P16.C01 Conditioning of the Transform  (leaves 965..973, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 965 | `a84ecd61` | `Rule` | `Condition number of F_N` | `kappa_2(F_N) = 1 (all singular values equal sqrt(N)), the DFT is perfectly conditioned in the l2 norm` |
| 966 | `e44c8ed8` | `Rule` | `Exact norm preservation` | `\|\|dX\|\|_2 = sqrt(N)*\|\|dx\|\|_2 for any perturbation dx, so relative errors map one-to-one: \|\|dX\|\|_2/\|\|X\|\|_2 = \|\|dx\|\|_2/\|\|x\|\|_2` |
| 967 | `42310499` | `Rule` | `Perturbation in max norm` | `\|\|dX\|\|_inf <= \|\|dx\|\|_1 <= sqrt(N)*\|\|dx\|\|_2 (each output bin is a unit-modulus-weighted sum)` |
| 968 | `fe7f3f7d` | `Rule` | `Perturbation of one sample` | `changing x[m] by d changes every bin by d*W**(m*k), modulus \|d\| in all bins (an impulse is spread evenly over the spectrum)` |
| 969 | `5e39503c` | `Rule` | `Perturbation of one bin` | `changing X[k0] by d changes every sample by (d/N)*e**(2*pi*i*k0*n/N) (a complex exponential of amplitude \|d\|/N)` |
| 970 | `9fcec1ce` | `Rule` | `Condition of deconvolution (division by a spectrum): kappa` | `max_(k) \|H[k]\|/min_(k) \|H[k]\| for solving a circular system with circulant matrix of impulse response h` |
| 971 | `ddadb18c` | `Rule` | `Sensitivity of phase near spectral zeros: arg X[k] has unbounded sensitivity when \|X[k]\|` | `0 (relative error in phase ~ eps/\|X[k]\|)` |
| 972 | `dac0ebd1` | `Rule` | `Dynamic range of the DFT` | `the spectrum of an N-sample sequence of l-infinity norm 1 has \|X[k]\| <= N, and the minimum non-zero magnitude is limited only by numerical precision (leakage of windows sets the practical dynamic range)` |
| 973 | `c1fd6226` | `Rule` | `Conditioning of the inverse` | `\|\|F_N**(-1)\|\|_2 = 1/sqrt(N) and kappa_2 = 1, so the inverse transform is as stable as the forward one` |


#### P16.C02 Floating-Point Error Models  (leaves 974..994, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 974 | `1530fdda` | `Rule` | `Unit roundoff` | `u = 2**(-53) = 1.11e-16 for IEEE double and u = 2**(-24) = 5.96e-8 for IEEE single precision (round to nearest)` |
| 975 | `c4beb8c7` | `Rule` | `Direct summation error` | `the computed DFT by the definition with exact twiddles has relative l2 error O(N*u) worst case (summation error) and about O(sqrt(N)*u) in a random-error model` |
| 976 | `5155db62` | `Rule` | `FFT error bound (Cooley-Tukey radix 2, Higham)` | `\|\|y_hat - y\|\|_2/\|\|y\|\|_2 <= (log2(N)*eta)/(1 - log2(N)*eta) with eta = mu + gamma_4*(sqrt(2) + mu) where mu is the relative error of the computed twiddles and gamma_4 = 4*u/(1 - 4*u) (Higham, Accuracy and Stability of Numerical Algorithms, Thm 24.2)` |
| 977 | `53996334` | `Rule` | `FFT error growth law` | `the relative l2 error of an FFT with accurate twiddles grows as O(u*log N) in the worst-case bound and typically as O(u*sqrt(log N)) in the root-mean-square sense on random data` |
| 978 | `6da4f591` | `Rule` | `Twiddle accuracy` | `computing twiddles by repeated multiplication (the recurrence w_(j+1) = w_j*w_1) gives errors growing proportionally to N*u, whereas direct sin/cos evaluation or table lookup with octant reduction keeps them at O(u) (Tasche-Zeuner)` |
| 979 | `f8b0ba03` | `Rule` | `Twiddle symmetry reduction` | `only about N/8 distinct twiddles (one octant) are needed in a table since the others follow by sign and swap of real and imaginary parts` |
| 980 | `03156375` | `Rule` | `Round-trip error` | `for FFT followed by IFFT the relative l2 error is bounded by about twice the single-transform bound; typical double-precision values are of the order 1e-16 to 1e-15` |
| 981 | `6e7a05cf` | `Rule` | `Backward stability` | `the computed FFT equals the exact DFT of x + dx with \|\|dx\|\|_2 <= c*u*log2(N)*\|\|x\|\|_2 for a modest constant c, an error relative to the norm and not to each entry` |
| 982 | `12601175` | `Rule` | `Small-bin accuracy` | `bins much smaller than the largest bin carry absolute error about u*log2(N)*\|\|x\|\|_2, so the noise floor relative to \|\|x\|\|_2 is about 20*log10(u*log2(N)) dB (roughly -300 dB in double and about -120 dB in single precision for N near 10**4)` |
| 983 | `81827b3a` | `Rule` | `Parseval as a check` | `sum \|X\|**2 and N*sum \|x\|**2 agree to relative O(u*log N) for a correct FFT, a cheap test of the implementation` |
| 984 | `f21656fe` | `Rule` | `Fixed-point model (textbook white-noise model of Oppenheim-Schafer)` | `with B-bit rounding, each radix-2 stage adds independent noise, and with a factor one half scaling after every stage the output noise-to-signal ratio grows proportionally to N, about 3 dB (half a bit) per doubling of N` |
| 985 | `6b4d8b74` | `Rule` | `Overflow in fixed point` | `the DFT of a bounded sequence with \|x[n]\| <= 1 can reach N in magnitude, so scaling by 1/N overall (or 1/2 per radix-2 stage) is required to guarantee no overflow` |
| 986 | `40d6f0fe` | `Rule` | `Block floating point` | `a common exponent per stage keeps the dynamic range while avoiding the worst scaling loss` |
| 987 | `5adac618` | `Rule` | `Mean removal before the DFT` | `subtracting the mean avoids a large DC bin that dominates the rounding error budget and the window leakage` |
| 988 | `42affe79` | `Rule` | `Summation strategy` | `pairwise summation reduces the direct-DFT summation error from O(N*u) to O(u*log N), and compensated (Kahan) summation to O(u)` |
| 989 | `0245d90e` | `Rule` | `Sparse-input shortcut` | `for an input with a few non-zeros the direct sum over the support is both faster and more accurate than a full FFT` |
| 990 | `d01af248` | `Rule` | `Accuracy of the sliding DFT` | `the recursive update accumulates error linearly in the number of updates (marginal stability, poles on the unit circle), requiring periodic recomputation or damping factors r < 1` |
| 991 | `e91fa53a` | `Rule` | `Goertzel stability` | `the second-order resonator is marginally stable (poles on the unit circle) and its rounding error grows with N` |
| 992 | `2c446ca6` | `Rule` | `Frequency-domain error versus time-domain error` | `a white time-domain rounding error of variance sigma_e**2 per sample appears as white spectral error of variance N*sigma_e**2 per bin` |
| 993 | `e14f2207` | `Rule` | `Library behaviour (NumPy)` | `numpy.fft.fft of a real or complex array of length N returns the unnormalised forward DFT with the e**(-...) sign, and numpy.fft.ifft carries the 1/N factor; norm="ortho" is the unitary form (numpy documentation)` |
| 994 | `8b70e532` | `Rule` | `Library behaviour (SciPy and FFTW)` | `scipy.fft and FFTW follow the same sign and scaling convention (unnormalised forward, FFTW_FORWARD = -1, FFTW_BACKWARD = +1 with no 1/N scaling in FFTW)` |


### Part P17 — RELATIONS TO THE DCT AND DHT (POINTERS TO SIBLING CATALOGS)  (leaves 995..1009)


#### P17.C01 Brief Relations to Real Transforms  (leaves 995..1009, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 995 | `cd676719` | `Rule` | `DHT definition: H[k]` | `sum_(n=0..N-1) x[n]*cas(2*pi*n*k/N) with cas(t) = cos(t) + sin(t); for real x, H[k] = Re X[k] - Im X[k] (details in the real-trig sibling catalog)` |
| 996 | `cbe62141` | `Rule` | `DHT is an involution up to scale` | `H applied twice gives N*x, so the inverse DHT is (1/N)*DHT` |
| 997 | `ee06e298` | `Rule` | `Complex DFT from the DHT (real x): X[k]` | `(H[k] + H[(-k)_N])/2 - i*(H[k] - H[(-k)_N])/2` |
| 998 | `50b28758` | `Rule` | `DCT-II from the DFT: C[k] = sum_(n=0..N-1) x[n]*cos(pi*(2*n + 1)*k/(2*N))` | `Re(e**(-i*pi*k/(2*N))*X_(2N)[k]) with X_(2N) the 2N-point DFT of x zero-padded to length 2N` |
| 999 | `b283e57d` | `Rule` | `DCT-II as DFT of the even extension: for y[n] = x[n] (0 <= n < N) and y[2*N - 1 - n] = x[n], the 2N-point DFT is Y[k]` | `2*e**(i*pi*k/(2*N))*C[k] (real C up to the linear phase)` |
| 1000 | `d1f46139` | `Rule` | `DCT-II needs no wrap-around discontinuity` | `the even extension is continuous at the joins, giving faster coefficient decay than the DFT of the raw block (reason for DCT in compression)` |
| 1001 | `ed18ff0b` | `Rule` | `DCT-I and DFT` | `the DCT-I of length N + 1 is the real even part of the DFT of the 2*N-point even extension x[0..N], x[N - 1..1]` |
| 1002 | `e996e4a5` | `Rule` | `DST from the DFT: the DST-II of x equals -Im(e**(-i*pi*k/(2*N))*X_(2N)[k]) shifted in the index (k` | `k - 1) in the standard definition (details in the real-trig sibling catalog)` |
| 1003 | `744d7d96` | `Rule` | `Walsh-Hadamard transform as group DFT` | `the DFT over Z_2**m (see group part); the WHT matrix is the m-fold Kronecker power of the 2 x 2 DFT matrix F_2 (details in the Walsh-Hadamard sibling catalog)` |
| 1004 | `bc088572` | `Rule` | `DFT of size 2 equals the WHT of size 2` | `F_2 = [[1, 1], [1, -1]]` |
| 1005 | `1f515682` | `Rule` | `Real-data DFT versus DCT usage` | `for real data the DFT yields floor(N/2) + 1 independent complex bins while the DCT yields N real coefficients with a better-behaved boundary extension` |
| 1006 | `4ab92522` | `Rule` | `Relation to the Z-transform and DTFT siblings` | `see the DTFT and sampling sibling catalog for the continuous-frequency version and the Z-transform catalog for the polynomial-evaluation viewpoint` |
| 1007 | `0fe40f2e` | `Rule` | `Relation to FFT algorithm siblings` | `operation counts, butterflies, radix variants, Bluestein, Rader and Winograd implementations are in the FFT sibling catalog; this catalog states only the transform and its mathematics` |
| 1008 | `6783903d` | `Rule` | `Relation to multidimensional siblings` | `separable 2D and N-D transforms and fftshift in higher dimensions are in the FFT2/ND sibling catalog` |
| 1009 | `d9af29f7` | `Rule` | `Relation to the NTT sibling` | `the DFT over a finite field or Z_p (group part) is developed in the NTT sibling catalog` |


### Part P18 — FALLBACK AND APPROXIMATION METHODS: DFT  (leaves 1010..1109)


#### P18.C01 Diagnosis: choosing a DFT algorithm when the plain radix-2 FFT does not apply  (leaves 1010..1015, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1010 | `001fae6a` | `Rule` | `Fallback decision by length factorisation: N power of 2` | `split-radix or radix-4/8 Stockham; N smooth (largest prime factor <= ~13) -> mixed-radix Cooley-Tukey with small-prime codelets; N = N1*N2 with gcd 1 -> Good-Thomas; N with a large prime factor p -> Rader (p-1 smooth) or Bluestein; always cost O(N log N) with a larger constant than the power-of-2 case.` |
| 1011 | `9bde2a26` | `Rule` | `Fallback decision by data layout: non-uniform sample times` | `NUFFT; only K<<N outputs wanted -> Goertzel, pruned FFT or chirp-z; spectrum k-sparse with k<<N -> sparse FFT or Prony-type parametric methods; N too big for memory -> out-of-core/six-step/distributed FFT; fixed-point hardware -> scaled fixed-point or block floating point FFT.` |
| 1012 | `ef5fbcfd` | `Rule` | `Fallback decision by accuracy need` | `double precision FFT gives relative RMS error about 1e-16*sqrt(log2 N) with accurate twiddles; if more digits are required use extended or multiprecision FFT (cost grows with the multiplication cost M(p) of p-bit numbers) or a number-theoretic transform for exact integer results.` |
| 1013 | `a946cea8` | `Rule` | `Fallback decision by model mismatch: non-integer number of periods (leakage)` | `window plus interpolated peak estimator; finite sum of damped exponentials -> Prony/matrix pencil/ESPRIT; unequal gaps -> Lomb-Scargle or NUFFT with iterative inversion; chirp-like or non-stationary signal -> fractional DFT or time-frequency catalog; the plain DFT is still the right tool when N samples are uniform and the content is band-limited with an integer-period fit.` |
| 1014 | `b309719c` | `Rule` | `Failure-signature table for the plain FFT` | `large relative error only on small bins means dynamic range exceeds 1/eps (use higher precision or windowing); a spectrum smeared by a ridge means leakage not rounding; wrong output of an FFTW-style plan for prime N means a generic O(N**2) path was chosen (check the plan, not the maths).` |
| 1015 | `86e8c3eb` | `Rule` | `Decision threshold direct versus FFT` | `for N <= ~16 a hard-coded straight-line codelet beats any loop; for K requested bins the Goertzel total cost ~ 3*K*N real flops beats the FFT 5*N*log2(N) flops when K < ~ 1.7*log2(N), so the crossover is K ~ log2 N.` |


#### P18.C02 Mixed-radix and prime-length algorithms  (leaves 1016..1030, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1016 | `67cb21ff` | `Rule` | `Mixed-radix Cooley-Tukey: N=N1*N2` | `N2 DFTs of length N1, twiddle multiply by w_N**(n2*k1), N1 DFTs of length N2; cost sum over prime factors p_i of N of N*(cost of DFT_{p_i}); with generic O(p**2) kernels the cost is N*sum(p_i) so large primes dominate and must be replaced by Rader or Bluestein.` |
| 1017 | `a3d868fa` | `Rule` | `Stockham autosort FFT` | `ping-pong buffers remove the bit-reversal permutation; unit-stride inner loops vectorise; extra memory N complex; preferred on SIMD and GPU, cost identical to Cooley-Tukey in flops.` |
| 1018 | `c87ef334` | `Rule` | `Split-radix FFT` | `N power of 2; real flop count 4*N*log2(N) - 6*N + 8 (Yavne, Duhamel-Hollmann); conjugate-pair and modified split-radix variants reach the same 34/9*N*log2(N) asymptote with fewer twiddle loads; lowest known flop count for power-of-2 sizes without exotic tricks.` |
| 1019 | `b1da29f2` | `Rule` | `Radix-4 and radix-8 kernels` | `radix-4 butterflies need 3 twiddle multiplications per 4 outputs instead of 4 with radix-2 and halve the number of passes over memory; radix-8 with 8-point codelet reaches about 4.1*N*log2(N) real flops; choose the radix so that the register file holds the butterfly.` |
| 1020 | `696bf00b` | `Rule` | `Good-Thomas prime-factor algorithm` | `N=N1*N2 with gcd(N1,N2)=1; input map n=(N2*n1+N1*n2) mod N and output map k1=k mod N1, k2=k mod N2 give an exact 2-D DFT N1 x N2 with NO twiddle factors (checked on 3x5 to 1e-14); cost N1*C(N2) + N2*C(N1) where C(m) is the cost of a length-m DFT (short Winograd modules); the map above needs the CRT only on the input side, the fully symmetric CRT form uses it on both sides.` |
| 1021 | `80514747` | `Rule` | `Winograd short-length DFT` | `for N = 2,3,4,5,7,8,9,16 the DFT is factored as additions - diagonal multiplication - additions with the minimum number of multiplications (multiplicative complexity from cyclotomic polynomial factorisation); WFTA nests them via the prime-factor map; fewer multiplications but more additions and irregular data flow, so it only wins on hardware where multiplication is much slower than addition.` |
| 1022 | `6c39582d` | `Rule` | `Rader prime-length algorithm: N=p prime, generator g, a_q=x[g**q mod p], b_m=exp(-2*pi*i*g**(-m)/p)` | `X[g**(-m)] = x[0] + (a cyclic-conv b)[m], X[0] = sum x; the cyclic convolution of length p-1 is done by FFTs of length p-1 (smooth) or by zero-padding to M >= 2*(p-1)-1 (power of 2); transform of b precomputed; checked p=13 to 1.3e-14.` |
| 1023 | `e214f8ee` | `Rule` | `Rader cost law` | `with FFT length M the cost is 2 FFT(M) + O(p) per transform, about 2 to 4 times a power-of-2 FFT of the same size; if p-1 has a large prime factor Rader recurses (Rader of Rader) so pad to a power of 2 instead; failure mode is a bad generator search O(sqrt p) trivial but needed once per plan.` |
| 1024 | `cdbf464a` | `Rule` | `Bluestein chirp-z reformulation: n*k = (n**2 + k**2 - (k-n)**2)/2` | `X[k] = w[k]*sum_n (x[n]*w[n]) * conj(w[k-n]) with w[n]=exp(-i*pi*n**2/N); circular convolution of length M >= 2*N-1 (power of 2, so M <= 4*N-4) done with 3 FFTs (one precomputed); works for ANY N including primes, checked N=11 M=32 to 1e-14.` |
| 1025 | `e767c784` | `Rule` | `Bluestein accuracy and phase trap` | `compute n**2 mod 2*N in integer arithmetic before forming the angle pi*(n**2 mod 2N)/N, otherwise the phase error grows like eps*n**2 and destroys accuracy for N > ~1e4; with the reduction the error is the same order as the FFT, O(eps*log M).` |
| 1026 | `7eccaa89` | `Rule` | `Bluestein versus Rader versus pad-and-interpolate` | `Rader needs a prime or prime power structure and gives a slightly smaller transform (p-1 versus 2N), Bluestein is universal and simpler; zero-padding the input to a nearby smooth length does NOT give the length-N DFT (it samples a different frequency grid), so it is a fallback only when the frequency grid may change.` |
| 1027 | `703f70f6` | `Rule` | `Prime power and Agarwal-Cooley types` | `for N=p**k Rader on the p-part plus a Cooley-Tukey twist; for N=N1*N2 with common factors use the Cooley-Tukey twist for the shared part and Good-Thomas for the coprime part (Agarwal-Cooley hybrid, mixed Good-Thomas/Cooley-Tukey).` |
| 1028 | `856ac939` | `Rule` | `Real-input and multi-dimensional shortcuts` | `real input of length N via one complex FFT of length N/2 plus an O(N) twist (half cost and half memory); two real vectors via one complex FFT; multi-dimensional arrays by row-column decomposition with the transposition cost counted; vector-radix for cache locality.` |
| 1029 | `fcc0a36d` | `Rule` | `Number-theoretic transform exact convolution` | `NTT over Z_p with p = c*2**k + 1 (for example 998244353 = 119*2**23 + 1, generator 3) gives exact integer cyclic convolutions of length up to 2**k with no rounding; three primes plus the CRT cover coefficients up to ~2**89; Schonhage-Strassen uses ring Z/(2**m+1) with 2 as root of unity.` |
| 1030 | `dad6ced5` | `Rule` | `Floating-point exact-convolution rule of thumb` | `for double precision and length N the product coefficients N*B**2 (B = limb size) must stay below about 2**53/(c*log2 N) with safety factor c ~ 10-100, so split 64-bit integers into limbs of 15-16 bits for N up to ~2**20; random-sign data allows larger limbs by the sqrt(N) rms law (rule of thumb, not checked).` |


#### P18.C03 Huge sizes, memory hierarchy and parallel FFT  (leaves 1031..1039, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1031 | `3a5d3daf` | `Rule` | `Four-step and six-step FFT (Bailey)` | `N=n1*n2, view as n1 x n2 matrix; n2 column FFTs of length n1, multiply by twiddles w_N**(j*k), n1 row FFTs of length n2, transpose; the six-step form adds explicit transposes so every FFT is stride-1; memory traffic about 3 passes over the array instead of log2 N passes.` |
| 1032 | `69a633dc` | `Rule` | `Cache-oblivious FFT (Frigo-Leiserson-Prokop-Ramachandran)` | `recursive sqrt(N) x sqrt(N) decomposition achieves Theta(1 + (N/L)*(1 + log_Z N)) cache misses for cache size Z and line L without tuning, matching the Hong-Kung I/O lower bound within constants; the price is recursion overhead and worse register reuse than tuned codelets.` |
| 1033 | `f0782b37` | `Rule` | `Out-of-core FFT` | `for N beyond RAM the six-step algorithm needs about 2 to 4 sequential passes over the data on disk (blocked transpose, column FFT, twiddle, row FFT); I/O volume lower bound Omega((N/B)*log_{M/B}(N/B)) block transfers; use large blocks (MiB) to stay bandwidth-bound and overlap compute with reads.` |
| 1034 | `b626306a` | `Rule` | `Distributed 1-D FFT by transposition` | `each of 3 global transposes is an all-to-all moving (P-1)/P of the data, so the time is dominated by bisection bandwidth, T ~ 3*N*16 bytes/(P*beta_link) + O(N log N/P) flops; at large P the communication dominates by 10x or more over compute.` |
| 1035 | `33e3cf66` | `Rule` | `Distributed 3-D FFT decompositions` | `slab decomposition limits the process count to P <= N (one all-to-all, big messages); pencil decomposition allows P <= N**2 (two all-to-alls on sub-communicators, smaller messages); choose by P versus N and by network latency; failure mode is load imbalance when N is not divisible by the process grid.` |
| 1036 | `4603bc79` | `Rule` | `Communication-avoiding FFT (SOI, segment-of-interest, Tang et al.)` | `replaces 3 all-to-alls by 1 using a convolution with a window plus oversampling of a few percent to tens of percent, trading extra flops for fewer messages with accuracy set by the window (about 1e-10 to 1e-14 for double); verification not done here.` |
| 1037 | `951abc8d` | `Rule` | `Planner-based tuning (FFTW style)` | `dynamic programming over factorisations N=n1*n2 with measured timings, wisdom stored per size and flags; codelets generated by a symbolic scheduler (genfft) for sizes up to ~64; failure mode is a plan optimised for aligned data used on unaligned data, or for one thread count reused for another.` |
| 1038 | `043552b2` | `Rule` | `GPU FFT considerations` | `shared-memory 4-step with coalesced transposes; batch many small transforms to hide latency; precision tradeoff fp32 versus fp64 versus fp16 FFT (fp16 loses ~3 to 4 digits and needs scaling); occupancy bound for 1-D sizes above ~2**13 per block.` |
| 1039 | `63e4c7ca` | `Rule` | `Overlap-add and overlap-save for long streams` | `filtering an infinite stream with a length-L filter via FFT blocks of size M >= 2*L costs O(log M) per output sample; optimum M ~ 4 to 16 times L; uniformly partitioned convolution splits the filter into blocks for latency control.` |


#### P18.C04 Sparse spectra and parametric spectral estimation  (leaves 1040..1051, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1040 | `403bb73b` | `Rule` | `Sparse FFT (Hassanieh-Indyk-Katabi-Price)` | `k-sparse spectrum of length N hashed into B ~ k buckets by a flat-window filter after random permutation (sigma*n + b mod N), locate by phase of bucket value at two time shifts, estimate by bucket value; iterate; exactly sparse O(k log N) time, noisy O(k log N log(N/k)); lower bound Omega(k log(N/k)) samples.` |
| 1041 | `70c6efb5` | `Rule` | `Sparse FFT failure modes` | `collisions of hashed frequencies (probability ~ 1/B per pair, reduced by repeated permutations), leakage from filter tails (flat-window tails ~ 1e-6 to 1e-9), and speedup only for k < ~ N/2**10 in practice versus FFTW; noise breaks location by phase (needs SNR above ~ 10 dB per bucket).` |
| 1042 | `a0e5e20b` | `Rule` | `Sparse FFT earlier algorithms` | `Gilbert-Muthukrishnan-Strauss O(k*poly(log N)) with large exponents; sFFT 1 O(log N * sqrt(N*k)); the aliasing-filter variant for exactly sparse data uses co-prime subsampling and CRT recovery of frequency indices, cost O(k log k) after k samples per subsampling factor.` |
| 1043 | `02facb04` | `Rule` | `Compressed-sensing recovery from partial Fourier data` | `m random rows of the DFT matrix suffice for k-sparse recovery by basis pursuit when m >= C*k*log N (up to log factors, Rudelson-Vershynin RIP bound); greedy solvers OMP, CoSaMP and iterative hard thresholding cost O(m*k) or O(N log N) per iteration with the NUFFT/FFT; failure when frequencies are off-grid (basis mismatch).` |
| 1044 | `01317162` | `Rule` | `Prony's method` | `signal x[n] = sum_{j=1..K} a_j*z_j**n sampled for n=0..2K-1; solve the Hankel system for the coefficients c of the annihilating polynomial prod(z - z_j), roots give z_j, then Vandermonde solve for a_j; exact for noise-free data (checked K=2 to 1e-16) but extremely noise sensitive because of polynomial rooting and ill-conditioned Hankel/Vandermonde matrices.` |
| 1045 | `4befec78` | `Rule` | `Matrix pencil method (Hua-Sarkar)` | `from the Hankel matrix H of size (N-L) x (L+1) with L between N/3 and N/2, the poles are the generalised eigenvalues of the pair (H_1, H_0) restricted to the K dominant singular vectors; near-optimal in variance (close to the Cramer-Rao bound) at moderate SNR; cost O(N*L**2) for the SVD, stable versus Prony.` |
| 1046 | `42fe37b6` | `Rule` | `ESPRIT` | `with the signal subspace U_s (K dominant left singular vectors of the Hankel matrix) the poles are the eigenvalues of U_1^+ U_2 where U_1,U_2 are U_s with last/first row removed; rotational invariance; total least squares variant reduces bias; model order K from SVD gap or MDL/AIC.` |
| 1047 | `d40c71ed` | `Rule` | `MUSIC pseudospectrum` | `P(w) = 1/\|\|E_n^H a(w)\|\|**2 with a(w) = (1, e**(i*w), ..., e**(i*(L-1)*w)) and E_n the noise subspace; peaks at the frequencies, super-resolution beyond the 2*pi/N DFT resolution when SNR is high; fails for coherent sources and wrong model order (spurious or merged peaks).` |
| 1048 | `fa9bdc3a` | `Rule` | `Resolution and conditioning limits for spectral super-resolution` | `if frequency separation Delta (cycles/sample) exceeds 1/(m-1) for m samples then the Vandermonde matrix is well conditioned with sigma_max**2/sigma_min**2 <= (m + 1/Delta - 1)/(m - 1/Delta - 1) (Moitra); below the separation the condition number grows like (1/(m*Delta))**(2*r-2) for r clustered frequencies.` |
| 1049 | `a914cd9e` | `Rule` | `Cramer-Rao bound for a single complex sinusoid` | `var(f_hat) >= 6*sigma**2/((2*pi)**2*A**2*N*(N**2-1)) in (cycles/sample)**2, about N**-3 decay versus N**-1 for amplitude; use as the target accuracy of any peak interpolation or parametric method.` |
| 1050 | `1a67ed86` | `Rule` | `Interpolated DFT peak estimators` | `Jacobsen d = Re[(X[k-1]-X[k+1])/(2*X[k]-X[k-1]-X[k+1])] for rectangular window; checked on N=64 with true offsets 0.1, 0.25, 0.4 giving 0.0999, 0.2498, 0.3997 (error < 5e-4); Quinn and Macleod variants and Candan's bias-correction reach near the Cramer-Rao bound; apply only to one isolated peak.` |
| 1051 | `f39c6d12` | `Rule` | `Zero-padding versus parametric refinement` | `zero-padding by factor Z interpolates the same N-sample spectrum (it does not add resolution) at cost O(Z*N log(Z*N)); refine a single peak with the chirp-z transform on a narrow band at cost O((N+K) log(N+K)) instead.` |


#### P18.C05 Non-uniform data and NUFFT  (leaves 1052..1064, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1052 | `5fbe77d3` | `Rule` | `Nonuniform DFT types` | `type 1 f_k = sum_j c_j*exp(+-i*k*x_j) from non-uniform points to uniform modes, type 2 c_j = sum_k f_k*exp(+-i*k*x_j) the adjoint, type 3 non-uniform to non-uniform; direct cost O(M*N), NUFFT cost O(N log N + M*w**d) with kernel width w and dimension d.` |
| 1053 | `91ca3f2d` | `Rule` | `NUFFT algorithm (Dutt-Rokhlin, Greengard-Lee, Beylkin)` | `spread the strengths onto an oversampled grid (factor sigma ~ 2, sigma in [1.25, 2]) with a compactly supported kernel phi, FFT the grid, deconvolve by dividing by the Fourier transform of phi; the error is the kernel aliasing and truncation error and is controlled by w.` |
| 1054 | `c0e6d619` | `Rule` | `Exponential of semicircle kernel (FINUFFT, Barnett-Magland-af Klinteberg)` | `phi(z) = exp(beta*(sqrt(1-z**2)-1)) on [-1,1], beta = 2.30*w for sigma=2, width w = ceil(log10(1/eps)) + 1 so eps ~ 10**(-(w-1)); simple evaluation without Bessel functions and as accurate as Kaiser-Bessel at the same width; 1e-12 needs w=13, sigma=2.` |
| 1055 | `ce5498da` | `Rule` | `Kaiser-Bessel gridding kernel` | `phi(x) = I0(beta*sqrt(1-(2x/w)**2)) with Beatty choice beta = pi*sqrt((w/sigma)**2*(sigma-1/2)**2 - 0.8) for sigma in (1.25, 2); error decays exponentially in w, reaching about 1e-6 at w=6 for sigma=2 (typical MRI gridding figures, unchecked); sigma=1.25 reduces FFT cost 3x in 2-D at the price of larger w.` |
| 1056 | `e07041e5` | `Rule` | `Gaussian gridding kernel (Dutt-Rokhlin, Greengard-Lee)` | `phi(x) = exp(-x**2/(4*tau)) with tau = pi/(N**2*sigma*(sigma-0.5)) type scaling and truncation at m_sp ~ 12 grid points per side for 1e-12 at sigma=2; wider support than exponential-of-semicircle at the same accuracy, but trivially separable and accelerated by fast Gaussian gridding.` |
| 1057 | `e26880c1` | `Rule` | `Min-max interpolation (Fessler-Sutton)` | `pick interpolation coefficients that minimise the worst-case error over unit-modulus inputs with J neighbours per axis and oversampling K/N; at J=6, K=2N error ~ 1e-5 and J=8 about 1e-7 (typical, unchecked); heavier setup but best error for small J.` |
| 1058 | `b839732b` | `Rule` | `Direct nonuniform DFT by interpolation (Dutt-Rokhlin early form)` | `Lagrange or Taylor-type local expansions give O(N log N + N log(1/eps)); the Taylor version loses about one digit per few orders because of factorial cancellation; use Gaussian or ES kernels in practice.` |
| 1059 | `ce2ff748` | `Rule` | `Type-3 NUFFT` | `nonuniform sources to nonuniform targets by composing a type-1-like spread, an FFT on a rescaled grid and a type-2-like interpolation; the grid size is set by the product of the source extent and target extent, giving cost O(N_grid log N_grid + (M+Mt)*w**d); fails (grid too big) when both point sets have a huge spread with small separation.` |
| 1060 | `4fadef3c` | `Rule` | `Inverse NUFFT by conjugate gradients` | `solve min \|\|A*f - c\|\|**2 + lambda*\|\|f\|\|**2 by CG on A^H*W*A with density compensation weights W (Voronoi cell area, Pipe-Menon iteration); each CG step costs one type-2 plus one type-1; convergence rate (sqrt(kappa)-1)/(sqrt(kappa)+1) where kappa depends on the sampling density versus the Nyquist-Landau density.` |
| 1061 | `d8ed0773` | `Rule` | `Toeplitz embedding for normal operator` | `A^H*A with uniform grid output is Toeplitz, applied by a 2**d times larger circulant FFT with kernel precomputed once, so each CG iteration costs two FFTs and no gridding; valid only for the Toeplitz structure exactly (Cartesian output grid).` |
| 1062 | `6708b74b` | `Rule` | `Lomb-Scargle periodogram by extirpolation (Press-Rybicki)` | `the sums sum_j y_j*cos(w*(t_j - tau)) for an evenly spaced grid of frequencies are computed with FFTs after spreading data to an equispaced grid with Lagrange weights of order m ~ 4 to 6, cost O(N log N); handles unevenly sampled data with gaps.` |
| 1063 | `86851439` | `Rule` | `Band-limited extrapolation (Papoulis-Gerchberg) for gapped data` | `alternate projections between known samples and spectrum support, each iteration one FFT; convergence is geometric with ratio set by the Slepian eigenvalue of the gap-bandwidth product and stalls when the gap length times bandwidth exceeds ~ 2 (ill-posed).` |
| 1064 | `6df49b40` | `Rule` | `Resampling to uniform grid by sinc or spline interpolation` | `sinc-type reconstruction truncated to J terms has error ~ 1/J with abrupt windows, cubic spline resampling error O(h**4) with an FFT-friendly grid; precision loss at the Nyquist band motivates the NUFFT instead.` |


#### P18.C06 Fixed point, low precision and numerical accuracy  (leaves 1065..1075, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1065 | `df5da5a4` | `Rule` | `FFT floating-point error law` | `with accurate twiddles the computed Y satisfies \|\|Y - F*x\|\|/\|\|F*x\|\| <= c*eps*log2(N) in the worst case (Higham, Brent-Percival-Zimmermann) and about 0.3*eps*sqrt(log2 N) for rms on random data; direct summation has worst case O(eps*N) and rms O(eps*sqrt N).` |
| 1066 | `26df656b` | `Rule` | `Checked error growth (N=64, 256, 1024, uniform random data, reference by fsum direct sum)` | `FFT relative rms error 3.0e-16, 3.2e-16, 4.0e-16 (nearly flat), versus a naive double-loop DFT with unreduced angle 2*pi*j*k/N giving 1.1e-14, 4.0e-14, 1.7e-13 (growth ~ N), so the cure for the naive form is angle reduction (j*k mod N) before the cosine.` |
| 1067 | `8edb4bb4` | `Rule` | `Kahan and accurate twiddle generation` | `compute w_N**k by a direct sin/cos call after octant reduction (k to [0, N/8]) with exact symmetric copies, never by the trigonometric recurrence w**(k+1)=w**k*w (error grows like eps*k) nor by repeated multiplication; a half-angle bisection recurrence is acceptable with error eps*log N; tables of size N/4 to N/8.` |
| 1068 | `0736794c` | `Rule` | `Twiddle table error propagation` | `if each twiddle has relative error delta then the output relative rms error grows by delta*sqrt(log2 N); table precision at least eps/10 required to keep the error at the algorithm's own level; in fp32 FFTs use fp64 to precompute the table.` |
| 1069 | `aacf4abc` | `Rule` | `Scaled fixed-point FFT` | `with a 1/2 scale per radix-2 stage the output is X/N and cannot overflow (\|X[k]\| <= N*max\|x\|); the rounding-noise variance per stage is unchanged but is attenuated by later stages, giving an output signal-to-noise ratio that drops about 3 dB per doubling of N for random input (Welch, Oppenheim-Schafer); unscaled needs log2 N extra guard bits.` |
| 1070 | `d7472ada` | `Rule` | `Block floating point FFT` | `one common exponent for the whole block per stage, shifted right only when the maximum exceeds a threshold; better SQNR than fixed 1/2 scaling for signals with small dynamic range (about 6 dB per bit of slack recovered) and no overflow; cost one max-reduction per stage and the loss of precision for small elements.` |
| 1071 | `0e75019b` | `Rule` | `Conditional scaling and twiddle quantisation in fixed point` | `round twiddles to b bits gives coefficient error 2**(-b)/sqrt 12 in rms and a floor at about -6.02*b dB relative spur level; use symmetric rounding of cos and sin tables and a gain correction 1/sqrt 2 for radix-2 butterflies.` |
| 1072 | `f67e8a22` | `Rule` | `Low-precision floating formats` | `for half precision (eps ~ 2**-11) the error bound c*eps*log2 N predicts 1e-3 after log2 N=10, so split the data into a high part and a low part (two-term compensation) or use fp32 accumulation; mixed-precision FFT improves accuracy at 2x cost (Tensor-core FFT works use this).` |
| 1073 | `02931cba` | `Rule` | `Error-free and compensated DFT sums` | `Kahan or Neumaier summation in the O(N**2) direct DFT reduces the worst case from eps*N to eps*(2 + O(N*eps)); for a single bin (Goertzel) use the Clenshaw recurrence form with Kahan compensation to bound the O(sqrt N) drift of the marginally stable recursion.` |
| 1074 | `0b393820` | `Rule` | `Algorithm error diagnostics` | `compare the forward-inverse round trip \|\|x - F^-1 F x\|\|/\|\|x\|\| (should be ~ eps*log N), the Parseval ratio sum\|X\|**2/(N*sum\|x\|**2) (should be 1 within eps*log N), and a random-vector test against a direct sum evaluated at 3 random bins (cost O(3*N)).` |
| 1075 | `6de2ae8b` | `Rule` | `Linear-time accuracy test of an FFT implementation (Parseval/round-trip/linearity trio)` | `choose 2 random vectors u,v and scalar a; check F(a*u+v) - a*F u - F v is zero to rounding; check impulse and shifted impulse; the test cost is O(N log N) and catches ~ all twiddle table bugs.` |


#### P18.C07 Approximate, pruned and partial DFTs  (leaves 1076..1087, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1076 | `ed60aead` | `Rule` | `Goertzel single-bin recursion` | `s[n] = x[n] + 2*cos(2*pi*k/N)*s[n-1] - s[n-2], X[k] = s[N-1]*e**(i*2*pi*k/N) - s[N-2] (checked on N=16 bin 3 to 2e-16); one real multiplication per real sample; power without complex arithmetic \|X[k]\|**2 = s1**2 + s2**2 - 2*cos(2*pi*k/N)*s1*s2.` |
| 1077 | `3e137b01` | `Rule` | `Goertzel stability and bins` | `the recursion has poles on the unit circle (marginal stability), the rounding error grows like eps*sqrt(N) rms and eps*N in worst case; for k close to 0 or N/2 the coefficient 2*cos is near +-2 and cancellation increases error, so Reinsch's modified recursion on differences is used for small frequencies.` |
| 1078 | `b9ffbb7c` | `Rule` | `Sliding DFT (fallback)` | `X_k[n] = (X_k[n-1] - x[n-N] + x[n])*e**(i*2*pi*k/N) updates one bin in O(1) per sample (checked against the direct DFT to 6e-15 after 44 updates); all N bins O(N) per sample instead of O(N log N); stability fix with damping factor r<1 in both terms (Jacobsen-Lyons), or modulated and guaranteed stable variants.` |
| 1079 | `cb0728dc` | `Rule` | `Sliding DFT drift and refresh` | `with exact twiddles the pole sits on the unit circle and a rounding error of size eps accumulates like a random walk (sqrt of the number of samples) and without damping like linear in the worst case; refresh by a direct DFT every ~ 1/eps**(1/2) samples or damp with r = 1 - O(eps) and correct the window term by r**N.` |
| 1080 | `38a11fb0` | `Rule` | `Chirp-z transform` | `X[m] = sum_n x[n]*A**(-n)*W**(n*m) at K points on a spiral or arc; with the Bluestein identity n*m = (n**2 + m**2 - (m-n)**2)/2 it is one linear convolution of length N+K-1, so cost O((N+K) log(N+K)); checked on a 8-point zoom to 1e-15.` |
| 1081 | `98fc320e` | `Rule` | `CZT numerical limits` | `\|W\| != 1 yields a chirp \|W\|**(m**2/2) that over/underflows once K*log\|W\| is large; keep \|W\| = 1 (arc on the unit circle) or limit (K**2/2)*\|log\|W\|\| < ~ 700 in double; spiral contours for pole location demand scaling of the data by \|A\|**-n which loses precision at large n.` |
| 1082 | `2317c4ad` | `Rule` | `Zoom FFT by heterodyne decimation` | `shift the band of interest to 0 by multiplying by e**(-i*w0*n), low-pass filter and decimate by D, FFT of length N/D; cost O(N + (N/D) log(N/D)) with filter attenuation set by the stop-band; versus CZT it is faster for D >> 1 but has a filter transition-band loss.` |
| 1083 | `7ff02623` | `Rule` | `Pruned FFT (Markel, Skinner, Sreenivas-Rao)` | `when only K of N outputs are needed (or only K inputs are non-zero) cost reduces to O(N log K); transform decomposition (Sorensen-Burrus) splits the output set into groups and uses a pruned decomposition, saving about 2x when K < N/8; speedups vanish if the retained outputs are not contiguous.` |
| 1084 | `66cef91c` | `Rule` | `Partial DFT of M consecutive bins` | `fold (alias-sum) the input into blocks of length M then take one length-M FFT per frequency group, cost O(N + M log M) per group; arbitrary bin sets use Goertzel for K < log2 N and the full FFT otherwise.` |
| 1085 | `03450bda` | `Rule` | `Randomized subsampled DFT` | `sampling m = O(k*log N) frequencies (partial Fourier ensemble) gives a restricted-isometry-type embedding; the subsampled randomized Fourier transform (SRFT: random signs, FFT, random row sampling) costs O(N log m) per vector and preconditions least squares or low-rank sketches (Woolfe-Liberty-Rokhlin-Tygert, Ailon-Chazelle fast Johnson-Lindenstrauss).` |
| 1086 | `52bc5bb4` | `Rule` | `Fractional DFT (Candan-Kutay-Ozaktas, Pei-Yeh)` | `matrix power F**a defined through the Hermite-Gauss-like eigenvectors of the DFT matrix of eigenvalues exp(-i*pi*k*a/2); satisfies F**a F**b = F**(a+b) and F**1 = DFT; fast evaluation by chirp multiplication, convolution and chirp multiplication (Bluestein-type) in O(N log N) for the sampled continuous FrFT (Ozaktas) with quality loss when \|a\| is near 0 mod 2.` |
| 1087 | `f8b6cd22` | `Rule` | `Fractional DFT definition ambiguity` | `the eigen-decomposition one (orthogonal, index additive, Candan 2000) and the sampled-continuous one (not unitary, not index additive) differ; pick the eigenvalue-based version when exact unitarity and additivity are required, and the sampled one when matching the continuous FrFT on band-limited chirps.` |


#### P18.C08 Low-rank and butterfly approximations of Fourier-like operators  (leaves 1088..1093, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1088 | `e26ab21b` | `Rule` | `Complementary low-rank property` | `for the Fourier integral operator matrix K(x_i,k_j) = exp(i*Phi(x_i,k_j)) with smooth phase, the block of any dyadic box pair with product of side lengths ~ 1 has numerical rank r = O(log(1/eps))**d independent of N; ties the operator to a butterfly (log N levels) factorisation.` |
| 1089 | `30621c7e` | `Rule` | `Butterfly factorisation for non-uniform and general Fourier operators (Michielssen-Boag 1996, O'Neil-Woolfe-Rokhlin 2010, Li-Yang-Martin-Ho-Ying 2015)` | `O(N log N) application and O(N**1.5)-to-O(N log N) construction with interpolative decomposition; memory O(r*N log N); fails for phase functions with caustics or non-smooth mapping where rank grows.` |
| 1090 | `df0d96f9` | `Rule` | `Interpolative butterfly factorization` | `Chebyshev-grid interpolation of the kernel across the dyadic tree with r = O(log(1/eps))**d points per box pair and only O(N) sampled kernel entries needed; error eps per level times log N; unit test on the DFT matrix itself recovers the FFT sparsity pattern (good oracle).` |
| 1091 | `a99b312c` | `Rule` | `Nonuniform FFT via butterfly (Candes-Demanet-Ying style FIO)` | `when the frequency set is non-uniform and irregular and a pure NUFFT has too wide a kernel the butterfly handles the phase exp(2*pi*i*x*xi) at O(N log N) with controllable accuracy, but its constant is larger than FINUFFT's by 5 to 20x, so use it only for curvilinear phases.` |
| 1092 | `825b69f4` | `Rule` | `Fast approximation of the DFT of a sparse-in-sample sequence` | `if x has only s non-zeros, X[k] = sum_j x_j*w**(j*k) costs O(s*N) direct versus O(N log N) FFT; use direct form when s < log2 N, a pruned input FFT when s clusters in blocks.` |
| 1093 | `f7e61682` | `Rule` | `Fast multipole based Fourier transform for large gaps` | `the oscillatory kernel e**(i*w*t) with bandwidth x time product B can be handled by directional FMM at O(B log B) with expansion rank growing like B; useful at B above 1e6 where a NUFFT grid does not fit.` |


#### P18.C09 Diagnostics, failure modes and certification  (leaves 1094..1109, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1094 | `10662d92` | `Rule` | `Aliasing diagnostic` | `energy in the top 10 percent of bins above 1e-3 of total indicates aliasing or leakage; confirm by rerunning at 2x the sampling rate or by a Hann window and checking that the bin energies change by less than the window gain predictions.` |
| 1095 | `db1d6867` | `Rule` | `Leakage failure of the DFT versus parametric fits` | `a non-integer number of periods turns an exact line into the Dirichlet kernel with sidelobes decaying like 1/\|k\| (rectangular window, -13.3 dB first lobe); Hann gives -31.5 dB first lobe with 18 dB per octave decay; use a window with the smallest sidelobe level compatible with the main-lobe width requirement.` |
| 1096 | `70c6e298` | `Rule` | `Condition number of the DFT matrix` | `F/sqrt N is unitary so cond_2 = 1; the problem becomes ill-conditioned only for sub-sampled or non-uniform variants (partial DFT, NUFFT inverse) where cond is governed by the sampling density, by the oversampling ratio and by the separation of nodes (Vandermonde-type).` |
| 1097 | `80b6adb9` | `Rule` | `Backward error test for a computed transform` | `for the computed Y of x the residual \|\|x - F**-1*Y\|\| / \|\|x\|\| bounds the backward error by cond*eps (cond = 1 for F), so a round trip of ~ 1e-15 certifies a full transform to double precision; it does NOT certify a partial/Goertzel result.` |
| 1098 | `a4385ead` | `Rule` | `A posteriori NUFFT error estimate` | `compute the transform with two kernel widths w and w+2 (or two oversampling factors) and compare; the difference estimates the lower-width error to within a factor ~ 2 (the error decays like 10**(-w) so the higher width is far more accurate); also compare a direct sum at 50 random targets for O(50*N) cost.` |
| 1099 | `9ff01e34` | `Rule` | `Sparse FFT verification` | `after recovery of k coefficients reconstruct the time samples and compare at 10*k random samples; residual energy above the noise floor flags missed or false peaks; compute the estimated missed energy as residual power over total power.` |
| 1100 | `fa12c1a4` | `Rule` | `Parametric model order check` | `singular values of the Hankel matrix should show K large values then a noise floor; ratio sigma_K/sigma_{K+1} > 10 certifies the order and ratio near 1 means the data are not K-exponential; verify with the reconstruction residual below noise level times sqrt N.` |
| 1101 | `f7ba853a` | `Rule` | `Interval and certified evaluation of the DFT` | `ball arithmetic (Arb style) gives a rigorous enclosure of each bin using twiddles as balls of radius 2**-p; the width after an FFT grows like 2**-p*N*log N in the worst case; use p = 53 + log2(N) + 10 to certify a double-precision result to one ulp.` |
| 1102 | `2001491b` | `Rule` | `Multiprecision and large-integer FFT` | `for p-bit numbers the product error bound in floating FFT is ~ 2**(-m)*N*B**2*log N for mantissa m so the limb size shrinks with N; Percival's rigorous bounds make a certified FFT multiplication; the NTT avoids the question with exact arithmetic at a 2 to 4 times speed cost.` |
| 1103 | `ffb964a7` | `Rule` | `Known counterexamples` | `the DFT of a pure tone at an off-grid frequency never has a sparse spectrum so sparse FFT and compressed sensing fail without a continuous refinement; Rader fails to speed up N=p when p-1 is itself a large prime (needs recursion or padding); Winograd N=11 and N=13 give irregular large addition counts not worth coding.` |
| 1104 | `054c2a2f` | `Rule` | `Sibling-catalog pointers (see by name)` | `see Chebyshev-Pade approximation (functional-approx catalog) and exponential-sum fitting (Prony, matrix pencil) in the functional-approx catalog for the approximation side, and the Z-transform catalog for pole recovery by Prony roots.` |
| 1105 | `40b2561e` | `Rule` | `Decimation-in-frequency versus decimation-in-time` | `DIF puts the twiddle multiply after the butterfly and gives bit-reversed output order, DIT before it with bit-reversed input; with a following pointwise multiply and inverse transform (convolution) pair DIF forward with DIT inverse and skip both bit-reversals; flops identical.` |
| 1106 | `83566491` | `Rule` | `Truncated FFT and odd-length padding` | `for a length N between powers of 2 the truncated (van der Hoeven) FFT computes the first N outputs in about the cost of N log N with smoothly increasing runtime, avoiding the up-to-2x staircase of padding to the next power of 2; the output is the length-2**m DFT subset, not the length-N DFT.` |
| 1107 | `f5130a75` | `Rule` | `Frequency-domain interpolation by the DFT (trigonometric interpolation)` | `zero-pad the middle of the spectrum (not the end) and split the Nyquist bin of even N into two halves to retain real output; error is spectrally small for smooth periodic data and O(1/N) with Gibbs overshoot (about 9 percent) at jumps.` |
| 1108 | `389eda02` | `Rule` | `Chirp-signal DFT fallback` | `a linear chirp with sweep B*T > ~ 1 smears over many bins; dechirp by multiplying with e**(-i*pi*c*n**2) (or use the fractional DFT of order a with cot(a*pi/2) matching the chirp rate) to collapse it to one bin, at O(N log N) cost.` |
| 1109 | `6d14e32d` | `Rule` | `Dynamic-range limit of floating-point FFT spectra` | `the FFT noise floor is ~ eps*sqrt(log2 N)*\|\|x\|\| per bin (about -300 dB re full scale in double, -140 dB in fp32 for N=2**20); in fp32 a signal needing more than ~ 130 dB range requires double accumulation or a pre-whitening filter.` |


# 17. REGENERATION
Rebuild `.vdft` from `dft-transforms.md` whenever the embedded SHA-256 (§16.3) changes.
