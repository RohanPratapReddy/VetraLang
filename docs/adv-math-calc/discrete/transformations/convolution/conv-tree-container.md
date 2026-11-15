# DISCRETE CONVOLUTION, CORRELATION AND FAST ALGORITHMS TREE CONTAINER — `ConvTree` (`$std::tree::conv`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `discrete-convolution-algorithms.md`

- **NOTE**: New **sub-namespace member** `$std::tree::conv` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 821 entries** of [`discrete-convolution-algorithms.md`](./discrete-convolution-algorithms.md) (61 table rows + 760 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16331..E16338` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given two finite sequences, a ring structure or a network layer, which convolution or correlation form applies, which fast algorithm (Karatsuba, Toom-Cook, Winograd, FFT, NTT, overlap methods) is optimal for the size and precision, and what are its exact operation counts and error bounds?"*

```mermaid
flowchart LR
    CAT["discrete-convolution-algorithms.md<br/>(821 entries)"] --> BLD["ConvTreeBuilder"] --> V[".vconv (mmap, CRC32C)"] --> TREE["ConvTree"] --> EMIT["ConvEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **17 Parts**, **68 Chapters**, **68 Groups**, **821 Leaves** (760 rules + 61 rows), **154 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **14922 B (~14.6 KiB)**; Cold (Tier 4) = 16N: 13136 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: ConvLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: ConvBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: ConvLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vconv` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`ConvEpochGuard`); `.vconv` magic `"VCONV"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16331..E16338`)
```vetra
$struct: $state_convtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_convtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_convtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_convtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_convtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_convtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_convtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "conv_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_convtree_empty;
    $transition: ($from <- &$state_convtree_empty,          $to <- &$state_convtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_convtree_ingesting; }
    $transition: ($from <- &$state_convtree_ingesting,      $to <- &$state_convtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_convtree_canonicalizing; }
    $transition: ($from <- &$state_convtree_canonicalizing, $to <- &$state_convtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_convtree_phf_building; }
    $transition: ($from <- &$state_convtree_phf_building,   $to <- &$state_convtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_convtree_frozen_ready; }
    $transition: ($from <- &$state_convtree_empty,          $to <- &$state_convtree_mmap_readonly,  $guard <- (vconv_opened == true))            { $current_state <- &$state_convtree_mmap_readonly; }
    $transition: ($from <- &$state_convtree_mmap_readonly,  $to <- &$state_convtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_convtree_corrupted; }
}
$struct: ConvRuleNotFound        { u32 code <- 16331u; str error_id <- "E16331"; str head; str message; }
$struct: ConvOutsideValidity     { u32 code <- 16332u; str error_id <- "E16332"; u32 leaf; str validity_note; str message; }
$struct: ConvCatalogCorruptError { u32 code <- 16338u; str error_id <- "E16338"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { ConvLeafHot, ConvBranchRecord, ConvLeafCold,
               $state_convtree_empty, $state_convtree_ingesting, $state_convtree_canonicalizing, $state_convtree_phf_building, $state_convtree_frozen_ready, $state_convtree_mmap_readonly, $state_convtree_corrupted,
               ConvRuleNotFound, ConvOutsideValidity, ConvCatalogCorruptError },
    $stmac:  { conv_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`discrete-convolution-algorithms.md`](./discrete-convolution-algorithms.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **DEFINITIONS AND ALGEBRA OF DISCRETE CONVOLUTIONS** | 0 | 138 | 138 |
| P01.C01 | Linear (aperiodic) convolution and its output sizes | 0 | 19 | 19 |
| P01.C02 | Algebra of linear convolution | 19 | 35 | 16 |
| P01.C03 | Circular, cyclic, negacyclic and generalised wrapped convolutions | 35 | 59 | 24 |
| P01.C04 | Ring and CRT views of the cyclic algebras | 59 | 77 | 18 |
| P01.C05 | Convolution matrices and their classes | 77 | 84 | 7 |
| P01.C06 | Cyclotomic polynomials Phi_n(z) for n = 1..30 (each verified by exact division of z**n - 1 by the lower Phi_d) | 84 | 114 | 30 |
| P01.C07 | Multiplicative complexity of cyclic convolution of length n over Q (Winograd count 2n - d(n); d(n) = number of divisors = number of irreducible factors of z**n - 1; factor degrees phi(d) listed) | 114 | 138 | 24 |
| **P02** | **APERIODIC VERSUS PERIODIC CONVOLUTION: WRAP-AROUND AND LENGTH CONDITIONS** | 138 | 164 | 26 |
| P02.C01 | Exact wrap-around (aliasing) formulas | 138 | 159 | 21 |
| P02.C02 | Sampling relations between continuous, discrete and periodic convolution | 159 | 164 | 5 |
| **P03** | **OVERLAP-ADD, OVERLAP-SAVE, BLOCK-SIZE OPTIMISATION AND REAL-TIME PARTITIONED CONVOLUTION** | 164 | 204 | 40 |
| P03.C01 | Overlap-add (OLA) exact formulas | 164 | 171 | 7 |
| P03.C02 | Overlap-save (OLS) exact formulas | 171 | 179 | 8 |
| P03.C03 | Cost models and optimal block size | 179 | 189 | 10 |
| P03.C04 | Real-time partitioned convolution | 189 | 204 | 15 |
| **P04** | **KARATSUBA, TOOM-COOK AND COOK-TOOM: EXACT ALGORITHMS, MATRICES AND COUNTS** | 204 | 247 | 43 |
| P04.C01 | Karatsuba and its recurrences | 204 | 219 | 15 |
| P04.C02 | Toom-Cook and Cook-Toom principle | 219 | 240 | 21 |
| P04.C03 | Exact Toom-Cook interpolation matrices V**-1 (rows give the product coefficients r0, r1, ... from the point values r(p) in the listed order of points; every matrix verified by multiplying random integer polynomials exactly) | 240 | 247 | 7 |
| **P05** | **WINOGRAD MINIMAL FILTERING F(m,r): EXACT MATRICES, COUNTS AND ERROR GROWTH** | 247 | 289 | 42 |
| P05.C01 | Definitions and the transposition principle | 247 | 254 | 7 |
| P05.C02 | F(2,3) (points 0, 1, -1, infinity), exact matrices | 254 | 261 | 7 |
| P05.C03 | F(4,3) (points 0, 1, -1, 2, -2, infinity), exact matrices | 261 | 266 | 5 |
| P05.C04 | F(6,3) (points 0, 1, -1, 2, -2, 1/2, -1/2, infinity), exact matrices | 266 | 271 | 5 |
| P05.C05 | Nested 2D Winograd algorithms | 271 | 281 | 10 |
| P05.C06 | Numerical error growth of Winograd/Toom-Cook convolution | 281 | 289 | 8 |
| **P06** | **BILINEAR FRAMEWORK, MULTIPLICATIVE COMPLEXITY, AGARWAL-COOLEY AND WINOGRAD NESTED ALGORITHMS** | 289 | 333 | 44 |
| P06.C01 | Bilinear algorithms and multiplicative complexity | 289 | 307 | 18 |
| P06.C02 | Agarwal-Cooley and Winograd nested algorithms | 307 | 319 | 12 |
| P06.C03 | Schonhage-Strassen, Kronecker substitution and integer multiplication | 319 | 333 | 14 |
| **P07** | **TOEPLITZ, HANKEL, CIRCULANT, VANDERMONDE AND CAUCHY MATRICES: FAST PRODUCTS AND SOLVERS** | 333 | 381 | 48 |
| P07.C01 | Toeplitz and circulant embeddings (exact) | 333 | 348 | 15 |
| P07.C02 | Hankel and displacement structure | 348 | 358 | 10 |
| P07.C03 | Szego theory and preconditioning | 358 | 368 | 10 |
| P07.C04 | Vandermonde, Cauchy and related fast products | 368 | 381 | 13 |
| **P08** | **CORRELATION, AUTOCORRELATION, SPECTRA AND SEQUENCE FAMILIES** | 381 | 435 | 54 |
| P08.C01 | Definitions and the cross-correlation theorem | 381 | 410 | 29 |
| P08.C02 | Sequences with controlled correlation | 410 | 435 | 25 |
| **P09** | **DECONVOLUTION, INVERSE FILTERING AND CONDITIONING OF CONVOLUTION OPERATORS** | 435 | 483 | 48 |
| P09.C01 | Exact deconvolution and inverse filters | 435 | 446 | 11 |
| P09.C02 | Conditioning of convolution operators | 446 | 455 | 9 |
| P09.C03 | Regularised and statistical deconvolution (circular, frequency domain) | 455 | 469 | 14 |
| P09.C04 | Richardson-Lucy and blind deconvolution | 469 | 478 | 9 |
| P09.C05 | Boundary conditions for finite deconvolution | 478 | 483 | 5 |
| **P10** | **TWO-DIMENSIONAL AND N-DIMENSIONAL CONVOLUTION** | 483 | 513 | 30 |
| P10.C01 | Definitions, sizes and separability | 483 | 494 | 11 |
| P10.C02 | Fast moving sums and box filters | 494 | 500 | 6 |
| P10.C03 | 2D and nD algorithms | 500 | 513 | 13 |
| **P11** | **POLYNOMIAL, POWER-SERIES AND STRUCTURED ALGORITHMS BUILT ON CONVOLUTION** | 513 | 541 | 28 |
| P11.C01 | Power series and division | 513 | 528 | 15 |
| P11.C02 | GCD, resultants and Hensel lifting (statement level) | 528 | 536 | 8 |
| P11.C03 | Linear recurrences and structured sequences | 536 | 541 | 5 |
| **P12** | **CONVOLUTION IN NEURAL NETWORKS: EXACT SIZES, RECEPTIVE FIELDS, COST MODELS AND ALGORITHM CHOICE** | 541 | 589 | 48 |
| P12.C01 | Layer definitions and output sizes | 541 | 565 | 24 |
| P12.C02 | Receptive field and stride arithmetic | 565 | 571 | 6 |
| P12.C03 | FLOP and memory models for each method | 571 | 589 | 18 |
| **P13** | **CONVOLUTION IN OTHER ALGEBRAS: BITWISE, SUBSET, GCD AND TROPICAL CONVOLUTIONS** | 589 | 610 | 21 |
| P13.C01 | Lattice and bitwise convolutions | 589 | 599 | 10 |
| P13.C02 | Tropical (min-plus, max-plus) convolution | 599 | 605 | 6 |
| P13.C03 | Additive combinatorics and support of convolutions | 605 | 610 | 5 |
| **P14** | **CONVOLUTION IDENTITIES AND BOUNDS: YOUNG, PARSEVAL, KERNELS, POSITIVITY AND VARIATION** | 610 | 648 | 38 |
| P14.C01 | Norm inequalities | 610 | 633 | 23 |
| P14.C02 | Classical kernels and exact convolution identities | 633 | 648 | 15 |
| **P15** | **PROBABILITY USES OF CONVOLUTION** | 648 | 671 | 23 |
| P15.C01 | Sums of independent variables | 648 | 659 | 11 |
| P15.C02 | Compound distributions and recursions | 659 | 671 | 12 |
| **P16** | **DIRICHLET CONVOLUTION, CYCLOTOMIC IDEMPOTENTS AND SHORT EXACT MODULES** | 671 | 715 | 44 |
| P16.C01 | Dirichlet convolution of classical arithmetic functions (all identities machine-checked for n up to 60 or 120) | 671 | 689 | 18 |
| P16.C02 | Cyclotomic idempotents and short exact cyclic modules | 689 | 698 | 9 |
| P16.C03 | Counting formulas for block convolution and Toom tables | 698 | 704 | 6 |
| P16.C04 | Winograd minimal filtering F(m,r): further exact matrices (points 0, 1, -1, 2, ..., infinity; all verified exactly on random tiles) | 704 | 710 | 6 |
| P16.C05 | Generating-function convolution identities | 710 | 715 | 5 |
| **P17** | **FALLBACK AND APPROXIMATION METHODS: DISCRETE CONVOLUTION** | 715 | 821 | 106 |
| P17.C01 | Diagnosis and algorithm selection | 715 | 724 | 9 |
| P17.C02 | Floating-point FFT convolution: error laws, digit splitting and compensated variants | 724 | 740 | 16 |
| P17.C03 | Exact-structure shortcuts and sparse convolution | 740 | 748 | 8 |
| P17.C04 | Low-rank, hierarchical, multipole and butterfly methods for non-uniform and smooth kernels | 748 | 757 | 9 |
| P17.C05 | Approximate and randomised convolution | 757 | 764 | 7 |
| P17.C06 | Short, middle and truncated products (Mulders, transposition) | 764 | 773 | 9 |
| P17.C07 | Mixed-precision and quantised convolution error laws | 773 | 781 | 8 |
| P17.C08 | Polyphase, Farrow and FIR decomposition schemes | 781 | 792 | 11 |
| P17.C09 | GPU tiling, implicit GEMM and hardware facts | 792 | 803 | 11 |
| P17.C10 | Winograd numerical-stability remedies | 803 | 813 | 10 |
| P17.C11 | Certification and error control | 813 | 821 | 8 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `discrete-convolution-algorithms.md`, 1069 lines, SHA-256 `53ed22e6b128b602a011dc30a481aff7e942b31d456f0df25d2b2033d1704a63` |
| Table rows parsed | 61 |
| Rule lines parsed | 760 |
| **Leaves emitted below** | **821** |
| Source pipe-lines accounted for | 67 = 61 rows + 760 rule rows + 3 header rows + 3 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 821 of 821 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — DEFINITIONS AND ALGEBRA OF DISCRETE CONVOLUTIONS  (leaves 0..137)


#### P01.C01 Linear (aperiodic) convolution and its output sizes  (leaves 0..18, 19 leaves)

> Scope: Discrete convolution, correlation and their fast algorithms (algebra and algorithms; the DFT convolution theorem is in T01, FFT mechanics in T02, nD FFT in T03, NTT transforms in T10): definitions and algebra of linear, circular, cyclic, negacyclic, w-wrapped, dyadic (XOR), group, multiplicative (Dirichlet) and Cauchy-product convolutions with the polynomial-ring and CRT views, convolution matrices, aperiodic-versus-periodic wrap-around relations, overlap-add and overlap-save with block-size and latency models and partitioned real-time convolution, Karatsuba, Toom-Cook and Cook-Toom with exact evaluation points and interpolation matrices, Winograd minimal filtering F(m,r) and nested 2D algorithms with exact A, B, G matrices and error growth, Agarwal-Cooley and Winograd nested algorithms, multiplicative complexity and the bilinear framework, Schonhage-Strassen and Kronecker substitution, Toeplitz, Hankel, circulant, Vandermonde and Cauchy fast products with embeddings, correlation, autocorrelation and sequence families (Barker, Golay, m-sequences), deconvolution and inverse filtering with condition numbers, 2D and nD convolution (separable, row-column, Nussbaumer), polynomial and series algorithms built on convolution, convolution in neural networks (direct, im2col, FFT, Winograd, strided, dilated, transposed, depthwise; output sizes, receptive field, FLOP and memory models), identities and bounds (Young, Parseval, Fejer and Dirichlet kernels), probability uses, and a fallback part (algorithm selection, floating-point error laws, split and compensated FFT convolution, sparse and structured and approximate convolution, short and middle products, quantised convolution, polyphase and Farrow schemes, GPU tiling, Winograd stability remedies). Every algorithm entry was implemented in pure Python with exact integers or Fractions and compared with direct convolution (multiplication counts instrumented); statement-level entries are marked as such.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `0b6d8f88` | `Rule` | `Linear convolution definition: (x * h)[n]` | `sum_(k) x[k]*h[n - k] over all integers k, finite sums when x and h have finite support or when one is finite and the other bounded` |
| 1 | `678a723c` | `Rule` | `Finite sequences` | `for x[0..P-1] and h[0..Q-1] the linear convolution y has support 0..P+Q-2, length P + Q - 1, and y[n] = sum_(k=max(0,n-Q+1)..min(n,P-1)) x[k]*h[n-k]` |
| 2 | `c20256c6` | `Rule` | `Polynomial view` | `with X(z) = sum x[k]*z**k and H(z) = sum h[k]*z**k the coefficient sequence of X(z)*H(z) is x * h, so convolution is multiplication in R[z] (degrees add)` |
| 3 | `286dc018` | `Rule` | `Integer view` | `x * h evaluated at z = B gives the product of the integers with digit strings x and h in base B before carry propagation (carries need a final pass)` |
| 4 | `770289d5` | `Rule` | `Number of multiplications of the definition` | `P*Q scalar products and (P - 1)*(Q - 1) additions for P + Q - 1 outputs (counted exactly by the double loop)` |
| 5 | `a4dac6eb` | `Rule` | `Triangular and trapezoid output regions` | `output index n uses min(n+1, P, Q, P+Q-1-n) products, symmetric around the middle of the support` |
| 6 | `207e5a9d` | `Rule` | `Full, same and valid modes` | `full has length P + Q - 1; valid has length max(P,Q) - min(P,Q) + 1 (only complete overlaps); same has the length of the first input and is the central part of the full output (NumPy convolve, SciPy signal.convolve and Matlab conv use these names)` |
| 7 | `e85c85d2` | `Rule` | `Same-mode alignment` | `the central slice starts at index floor((Q - 1)/2) of the full output when the filter length is Q (odd Q gives an exact centre; even Q has a half-sample shift convention that differs between libraries)` |
| 8 | `8460b22c` | `Rule` | `Valid-mode statement` | `the valid part of x * h with len(x) >= len(h) is the full convolution restricted to indices Q - 1 .. P - 1, which equals the correlation of x with the flipped filter on complete windows` |
| 9 | `0beb98df` | `Rule` | `Flip-and-slide versus gather` | `y[n] = sum_k h[k]*x[n - k] (gather from the past) equals the scatter form where each x[m] adds x[m]*h[.] shifted by m` |
| 10 | `254c2080` | `Rule` | `Causal and anticausal supports` | `if x and h vanish for negative indices then so does y, and y[n] only depends on x[0..n] (causal filtering, FIR when h is finite)` |
| 11 | `4f88569d` | `Rule` | `Bilinearity: (a*x1 + b*x2) * h` | `a*(x1 * h) + b*(x2 * h) and likewise in h, so convolution is a bilinear map from R**P x R**Q to R**(P+Q-1)` |
| 12 | `6416356c` | `Rule` | `Shift covariance: x[n - m] * h[n]` | `y[n - m] for every integer shift m (time invariance) and this characterises convolution among linear maps on l(Z)` |
| 13 | `b226fa09` | `Rule` | `Delta identity: x * delta` | `x with delta[n] = 1 for n = 0 and 0 otherwise; x * delta[n - m] -> x[n - m]` |
| 14 | `5efc3385` | `Rule` | `Sum rule: sum_n (x * h)[n]` | `(sum_n x[n])*(sum_n h[n]) for finitely supported sequences (value of the product polynomial at z = 1)` |
| 15 | `7530b269` | `Rule` | `Alternating sum rule: sum_n (-1)**n * (x * h)[n]` | `(sum_n (-1)**n x[n])*(sum_n (-1)**n h[n]) (value at z = -1)` |
| 16 | `b4fee614` | `Rule` | `Moment rule: first moment of the convolution m1(x * h)` | `m0(x)*m1(h) + m1(x)*m0(h) with mk = sum n**k * sequence[n]; means add for normalised sequences, variances add` |
| 17 | `a73f5616` | `Rule` | `Support rule` | `if supp x is in [a, b] and supp h in [c, d] then supp(x * h) is in [a + c, b + d] (Titchmarsh-type equality of the extreme support points holds for finite sequences over a domain without zero divisors)` |
| 18 | `7eb01467` | `Rule` | `Triangular matrix form` | `the full convolution is y = T_h x with T_h a (P+Q-1) x P Toeplitz matrix with entries T[n][k] = h[n - k] (zero outside 0..Q-1)` |


#### P01.C02 Algebra of linear convolution  (leaves 19..34, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 19 | `489b88c6` | `Rule` | `Commutativity: x * h` | `h * x (substitute k -> n - k; verified exactly on random integer sequences)` |
| 20 | `b0c07a63` | `Rule` | `Associativity: (x * h) * g` | `x * (h * g) for finitely supported sequences and for absolutely summable ones (Fubini); verified exactly` |
| 21 | `e080f711` | `Rule` | `Distributivity: x * (h + g)` | `x * h + x * g` |
| 22 | `6fb4fd4d` | `Rule` | `Identity element` | `delta is the unit of the convolution algebra; (l1(Z), *) is a commutative unital Banach algebra with norm inequality \|\|x * h\|\|_1 <= \|\|x\|\|_1 * \|\|h\|\|_1` |
| 23 | `f2292415` | `Rule` | `Finitely supported sequences` | `the algebra of finitely supported sequences on Z is the Laurent polynomial ring R[z, z**-1]; on N it is the polynomial ring R[z]` |
| 24 | `6ed4163c` | `Rule` | `Units` | `in R[z] (R a field) the units are the nonzero constants; in R[z, z**-1] the units are the monomials c*z**m; so a finite sequence has a finite inverse only if it is a scaled delta shift` |
| 25 | `fc7e149c` | `Rule` | `Zero divisors` | `R[z] over an integral domain has none, so x * h = 0 implies x = 0 or h = 0 for finite sequences (not true for periodic convolutions)` |
| 26 | `1c70ef12` | `Rule` | `Inverse as a power series` | `if h[0] is invertible then h has a unique causal inverse g with h * g = delta, g[0] = 1/h[0], g[n] = -(1/h[0])*sum_(k=1..n) h[k]*g[n - k] (infinite support in general)` |
| 27 | `39172b6f` | `Rule` | `Inverse stability condition` | `the causal inverse is absolutely summable iff H(z) has no zeros in the closed unit disc \|z\| <= 1 (for a causal FIR h with h[0] != 0)` |
| 28 | `79f4dd06` | `Rule` | `Cancellation law` | `x * h = x * g with x finitely supported and nonzero implies h = g over an integral domain (injectivity of convolution with a nonzero finite sequence)` |
| 29 | `eccc9436` | `Rule` | `Powers: h**(*n)` | `coefficients of H(z)**n, with multinomial coefficient formula sum over (k0..km) with sum k = n of n!/(k0!...km!) times products of h values` |
| 30 | `9c562282` | `Rule` | `Binomial example` | `(1,1) convolved with itself n times gives the binomial coefficients C(n,k) of (1+z)**n (exact check up to n = 20)` |
| 31 | `5959569f` | `Rule` | `Derivative rule: for polynomial convolution the formal derivative obeys D(x * h)` | `Dx * h + x * Dh where D multiplies coefficient k by k and shifts down` |
| 32 | `bc8ccd84` | `Rule` | `Difference rule` | `with the first difference d = (1, -1) one has Delta x = x * d, hence Delta(x * h) = (Delta x) * h = x * (Delta h)` |
| 33 | `b22fea3a` | `Rule` | `Summation rule` | `the running-sum filter u = (1,1,1,...) (unit step) gives x * u = cumulative sum of x, the inverse of convolution with d` |
| 34 | `dbdfde8c` | `Rule` | `Correlation by convolution` | `the cross-correlation r_xy[m] = sum_n x[n + m]*y[n] equals (x * y_rev)[m] with y_rev[n] = y[-n] (conjugated for complex data)` |


#### P01.C03 Circular, cyclic, negacyclic and generalised wrapped convolutions  (leaves 35..58, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 35 | `a81d19aa` | `Rule` | `Circular convolution definition: (x (*)_N h)[n]` | `sum_(k=0..N-1) x[k]*h[(n - k) mod N], n = 0..N-1, both sequences of period N; computed by N**2 products` |
| 36 | `f3989f60` | `Rule` | `Cyclic convolution as a ring product` | `sequences of length N form R[z]/(z**N - 1); the circular convolution is polynomial multiplication modulo z**N - 1` |
| 37 | `90db1703` | `Rule` | `Circulant matrix form` | `circular convolution is y = C_h x with C[n][k] = h[(n - k) mod N] (first column h); C_h*C_g = C_(h (*) g) and the algebra of N x N circulants is isomorphic to R[z]/(z**N - 1)` |
| 38 | `540ec43b` | `Rule` | `Negacyclic convolution` | `c[n] = sum_(k<=n) x[k]*h[n-k] - sum_(k>n) x[k]*h[n-k+N], product modulo z**N + 1; its matrix is skew-circulant with sign changes below the wrap` |
| 39 | `1a87ecf3` | `Rule` | `w-wrapped (twisted) convolution` | `product modulo z**N - w, c[n] = sum_(k<=n) x[k]*h[n-k] + w*sum_(k>n) x[k]*h[n-k+N]; w = 1 cyclic, w = -1 negacyclic, w = e**(i*theta) gives a theta-twisted convolution diagonalised by a weighted DFT` |
| 40 | `61d656c0` | `Rule` | `Twisting identity: with sigma**N = w, c_w[n]` | `sigma**(-n) * ((x[k]*sigma**k) cyclic-conv (h[k]*sigma**k))[n], so w-wrapped convolution costs one cyclic convolution plus 3N pointwise scalings (verified with complex w)` |
| 41 | `5c3b0364` | `Rule` | `Negacyclic by cyclic of length 2N` | `pad both inputs with N zeros, the length-2N cyclic convolution equals the linear convolution, and folding with alternating sign gives the negacyclic product` |
| 42 | `1b08fc18` | `Rule` | `Dyadic (XOR) convolution definition: (x o h)[n]` | `sum_(k=0..2**m-1) x[k]*h[n XOR k] on indices 0..2**m-1; group algebra of (Z/2)**m; commutative, associative, identity delta_0` |
| 43 | `1d9770f8` | `Rule` | `Walsh-Hadamard convolution theorem: WHT(x o h)` | `WHT(x) times WHT(h) pointwise, with W the unnormalised Hadamard matrix (W*W = 2**m*I); verified exactly for m = 2, 3, 4` |
| 44 | `660c8b37` | `Rule` | `Subset-sum (OR) convolution: c[S]` | `sum_(A union B = S) x[A]*h[B] computed through the zeta transform over subsets (O(m*2**m)) and Moebius inversion; AND convolution is the dual form using supersets` |
| 45 | `e54efa9c` | `Rule` | `Disjoint-union (subset) convolution: c[S]` | `sum_(A union B = S, A and B disjoint) x[A]*h[B], computed by ranked zeta transforms in O(m**2 * 2**m) operations` |
| 46 | `d56782b6` | `Rule` | `Group convolution` | `for a finite group G, (x * h)(g) = sum_(a in G) x(a)*h(a**-1 * g) in the group algebra R[G]; commutative iff G is abelian; for abelian G the Fourier transform over the characters diagonalises it` |
| 47 | `6885c9dc` | `Rule` | `Abelian group case` | `for G = Z/N1 x Z/N2 x ... the convolution is the multidimensional circular convolution (the multi-index cyclic convolution of T03)` |
| 48 | `4a225d7e` | `Rule` | `Convolution on Z/N versus on Z` | `circular convolution on Z/N is the linear convolution of periodic extensions restricted to one period` |
| 49 | `6a31f119` | `Rule` | `Multiplicative (Dirichlet) convolution: (f * g)(n)` | `sum_(d divides n) f(d)*g(n/d) on positive integers; commutative, associative, unit eps(n) = 1 if n = 1 else 0` |
| 50 | `f953a408` | `Rule` | `Dirichlet inverse existence: f has a Dirichlet inverse iff f(1) is a unit, with f**-1(1) = 1/f(1) and f**-1(n) = -(1/f(1))*sum_(d divides n, d > 1) f(d)*f**-1(n/d); verified for 1` | `mu on n <= 120` |
| 51 | `0182d328` | `Rule` | `Dirichlet ring is an integral domain` | `arithmetic functions over an integral domain with Dirichlet convolution have no zero divisors (consequence of the least-index argument); the multiplicative functions form a group under * within the units` |
| 52 | `efe1132d` | `Rule` | `Dirichlet series correspondence: sum f(n)/n**s times sum g(n)/n**s` | `sum (f * g)(n)/n**s (where both converge absolutely); the Dirichlet ring is isomorphic to formal Dirichlet series` |
| 53 | `e2c69b17` | `Rule` | `Multiplicative-function closure` | `if f and g are multiplicative then f * g is multiplicative, and (f * g)(p**a) = sum_(j=0..a) f(p**j)*g(p**(a-j)) on prime powers` |
| 54 | `09a0d0ae` | `Rule` | `Cauchy product of series: (sum a_n)*(sum b_n)` | `sum_n c_n with c_n = sum_(k=0..n) a_k*b_(n-k), the linear convolution of the coefficient sequences; Mertens theorem: if sum a_n converges and sum b_n converges absolutely the product converges to the product of the sums` |
| 55 | `8bfe6c95` | `Rule` | `Cauchy product of generating functions` | `ordinary generating functions multiply under linear convolution; exponential generating functions multiply under the binomial convolution c_n = sum_k C(n,k)*a_k*b_(n-k)` |
| 56 | `8faa5356` | `Rule` | `Binomial convolution` | `c_n = sum_(k=0..n) C(n,k) a_k b_(n-k) corresponds to the product of exponential generating functions (verified with e**x * e**x = e**(2x): c_n = 2**n)` |
| 57 | `ae77dbdb` | `Rule` | `Hadamard (pointwise) product versus convolution` | `the pointwise product of two sequences corresponds to the convolution of the transforms and vice versa (Fourier duality; exact statement in T01 for the DFT)` |
| 58 | `d50efd82` | `Rule` | `Multidimensional linear convolution: (x * h)[n1,n2]` | `sum_(k1,k2) x[k1,k2]*h[n1-k1, n2-k2]; support sizes add per axis (P1+Q1-1) x (P2+Q2-1); separable kernels factor into two 1D passes` |


#### P01.C04 Ring and CRT views of the cyclic algebras  (leaves 59..76, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 59 | `a191d4a0` | `Rule` | `CRT principle` | `if m(z) = m1(z)*m2(z) with gcd(m1, m2) = 1 then R[z]/m(z) is isomorphic to R[z]/m1(z) x R[z]/m2(z) by reducing the operands; convolution modulo m becomes two independent smaller convolutions` |
| 60 | `728d1fd0` | `Rule` | `Factorisation of z**N - 1: z**N - 1` | `product over d dividing N of Phi_d(z) (cyclotomic polynomials, irreducible over Q); verified for N = 1..24` |
| 61 | `8ea04768` | `Rule` | `Factorisation of z**N + 1: z**N + 1` | `product over d dividing 2N with d not dividing N of Phi_d(z); irreducible over Q iff N is a power of two (checked N = 1..16)` |
| 62 | `fdd84c08` | `Rule` | `Number of irreducible factors over Q` | `z**N - 1 has d(N) factors (divisor count), so cyclic convolution of length N splits into d(N) smaller convolutions (Winograd decomposition)` |
| 63 | `daf9cd04` | `Rule` | `Over C` | `z**N - 1 splits into N linear factors (z - e**(2*pi*i*k/N)); this is the DFT diagonalisation of cyclic convolution` |
| 64 | `dae6774e` | `Rule` | `Over a field with an N-th root of unity` | `same, so NTT-friendly primes give a diagonalisation (T10)` |
| 65 | `e45bc6bf` | `Rule` | `Over GF(2)` | `z**N - 1 with N odd has factors given by cyclotomic cosets of 2 modulo N; the number of factors equals the number of 2-cyclotomic cosets` |
| 66 | `43fca864` | `Rule` | `Degrees of the cyclotomic factors: deg Phi_d` | `phi(d) (Euler totient) and sum_(d divides N) phi(d) = N` |
| 67 | `970ea628` | `Rule` | `Number-theoretic sizes` | `cyclic convolution of length 2**k splits as factors z - 1, z + 1, z**2 + 1, z**4 + 1, ..., z**(2**(k-1)) + 1 over Q` |
| 68 | `2dc9df27` | `Rule` | `Nested splitting for N = 2*M` | `z**(2M) - 1 = (z**M - 1)*(z**M + 1), the split-radix style recursion for convolutions (cyclic of length M plus negacyclic of length M)` |
| 69 | `adb2d35f` | `Rule` | `Negacyclic by twisting` | `over a field with a primitive 2N-th root psi, z**N + 1 splits into linear factors z - psi**(2j+1), j = 0..N-1; psi-weighted cyclic convolution of length N gives the negacyclic product` |
| 70 | `2a894e48` | `Rule` | `Reduction of z**(2M) - 1 to z**M +- 1: for p(z) of degree < 2M, p mod (z**M - 1)` | `p_low + p_high and p mod (z**M + 1) -> p_low - p_high, reconstruction p = ((u + v) + z**M*(u - v))/2` |
| 71 | `5e52ebad` | `Rule` | `Cyclotomic polynomial values` | `Phi_1 = z - 1; Phi_2 = z + 1; Phi_3 = z**2 + z + 1; Phi_4 = z**2 + 1; Phi_5 = z**4 + z**3 + z**2 + z + 1; Phi_6 = z**2 - z + 1; Phi_8 = z**4 + 1; Phi_12 = z**4 - z**2 + 1; Phi_15 = z**8 - z**7 + z**5 - z**4 + z**3 - z + 1 (all checked by exact division)` |
| 72 | `2ca4d2ce` | `Rule` | `Chinese remainder for coprime lengths (Good-Thomas/Agarwal-Cooley): if gcd(N1, N2) = 1 then Z/(N1*N2) is isomorphic to Z/N1 x Z/N2 and cyclic convolution of length N1*N2 equals a 2D cyclic convolution N1 x N2 under the index map n` | `(n mod N1, n mod N2); verified exactly for 15 = 3 x 5` |
| 73 | `8a096a99` | `Rule` | `Tensor-product ring view` | `R[z]/(z**N1 - 1) tensor R[z]/(z**N2 - 1) is R[z1, z2]/(z1**N1 - 1, z2**N2 - 1), isomorphic to R[z]/(z**(N1*N2) - 1) when gcd(N1, N2) = 1 (and not otherwise)` |
| 74 | `4c398e14` | `Rule` | `Non-coprime case` | `for N = N1*N2 with common factors the 2D cyclic convolution is not the 1D one; Nussbaumer polynomial transforms handle the remaining case via cyclotomic rings` |
| 75 | `d8401fcc` | `Rule` | `Convolution modulo a general polynomial` | `a*b mod m(z) is the product in R[z]/m(z) (Toeplitz-plus-Hankel structured matrix when m is not z**N +- 1; companion matrix power form)` |
| 76 | `1474fb61` | `Rule` | `Matrix representation` | `R[z]/m(z) acts on itself by multiplication, the matrix of multiplication by a(z) is a(C) with C the companion matrix of m` |


#### P01.C05 Convolution matrices and their classes  (leaves 77..83, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 77 | `00b89801` | `Rule` | `Toeplitz matrix` | `T[i][j] = t[i - j] (constant diagonals); every convolution matrix is Toeplitz; an N x N Toeplitz matrix has 2N - 1 free parameters` |
| 78 | `1f8f50b5` | `Rule` | `Hankel matrix` | `H[i][j] = h[i + j] (constant antidiagonals); Hankel times vector is a correlation, J*H is Toeplitz with J the reversal matrix` |
| 79 | `6bd4be19` | `Rule` | `Circulant matrix` | `circulant (first column c) = sum_k c_k*P**k with P the cyclic shift; circulants are Toeplitz with t[-m] = t[N - m]; normal, diagonalised by the DFT, eigenvalues lambda_k = sum_m c_m*e**(-2*pi*i*k*m/N)` |
| 80 | `609a5925` | `Rule` | `Skew-circulant (negacyclic) matrix` | `Toeplitz with t[-m] = -t[N - m]; diagonalised by psi-weighted DFT with psi = e**(i*pi/N)` |
| 81 | `473ef104` | `Rule` | `Block Toeplitz with Toeplitz blocks` | `matrix of 2D linear convolution; block circulant with circulant blocks (BCCB) is the 2D circular convolution matrix diagonalised by the 2D DFT` |
| 82 | `61479339` | `Rule` | `Operator norms: \|\|C_h\|\|_2 (circulant)` | `max_k abs(H_k) with H the DFT of the first column; \|\|T_h\|\|_2 for the infinite Toeplitz (Laurent) operator -> sup over the unit circle abs(H(e**(i*w))); finite sections are bounded by this sup` |
| 83 | `6ef313af` | `Rule` | `Banach bounds` | `\|\|x * h\|\|_2 <= \|\|x\|\|_2 * \|\|h\|\|_1 (Young with p = 2, q = 1) and \|\|x * h\|\|_inf <= \|\|x\|\|_2 * \|\|h\|\|_2 (Cauchy-Schwarz) and \|\|x * h\|\|_inf <= \|\|x\|\|_inf * \|\|h\|\|_1` |


#### P01.C06 Cyclotomic polynomials Phi_n(z) for n = 1..30 (each verified by exact division of z**n - 1 by the lower Phi_d)  (leaves 84..113, 30 leaves)

| ord | key | kind | expression | Phi_n(z) (degree phi(n)) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 84 | `340ca71c` | `Row` | `1` | `z - 1 (degree 1)` |
| 85 | `370cabd5` | `Row` | `2` | `z + 1 (degree 1)` |
| 86 | `360caa42` | `Row` | `3` | `z**2 + z + 1 (degree 2)` |
| 87 | `310ca263` | `Row` | `4` | `z**2 + 1 (degree 2)` |
| 88 | `300ca0d0` | `Row` | `5` | `z**4 + z**3 + z**2 + z + 1 (degree 4)` |
| 89 | `330ca589` | `Row` | `6` | `z**2 - z + 1 (degree 2)` |
| 90 | `320ca3f6` | `Row` | `7` | `z**6 + z**5 + z**4 + z**3 + z**2 + z + 1 (degree 6)` |
| 91 | `3d0cb547` | `Row` | `8` | `z**4 + 1 (degree 4)` |
| 92 | `3c0cb3b4` | `Row` | `9` | `z**6 + z**3 + 1 (degree 6)` |
| 93 | `1beb2a44` | `Row` | `10` | `z**4 - z**3 + z**2 - z + 1 (degree 4)` |
| 94 | `1ceb2bd7` | `Row` | `11` | `z**10 + z**9 + z**8 + z**7 + z**6 + z**5 + z**4 + z**3 + z**2 + z + 1 (degree 10)` |
| 95 | `1deb2d6a` | `Row` | `12` | `z**4 - z**2 + 1 (degree 4)` |
| 96 | `1eeb2efd` | `Row` | `13` | `z**12 + z**11 + z**10 + z**9 + z**8 + z**7 + z**6 + z**5 + z**4 + z**3 + z**2 + z + 1 (degree 12)` |
| 97 | `17eb23f8` | `Row` | `14` | `z**6 - z**5 + z**4 - z**3 + z**2 - z + 1 (degree 6)` |
| 98 | `18eb258b` | `Row` | `15` | `z**8 - z**7 + z**5 - z**4 + z**3 - z + 1 (degree 8)` |
| 99 | `19eb271e` | `Row` | `16` | `z**8 + 1 (degree 8)` |
| 100 | `1aeb28b1` | `Row` | `17` | `z**16 + z**15 + z**14 + z**13 + z**12 + z**11 + z**10 + z**9 + z**8 + z**7 + z**6 + z**5 + z**4 + z**3 + z**2 + z + 1 (degree 16)` |
| 101 | `13eb1dac` | `Row` | `18` | `z**6 - z**3 + 1 (degree 6)` |
| 102 | `14eb1f3f` | `Row` | `19` | `z**18 + z**17 + z**16 + z**15 + z**14 + z**13 + z**12 + z**11 + z**10 + z**9 + z**8 + z**7 + z**6 + z**5 + z**4 + z**3 + z**2 + z + 1 (degree 18)` |
| 103 | `8df2997f` | `Row` | `20` | `z**8 - z**6 + z**4 - z**2 + 1 (degree 8)` |
| 104 | `8cf297ec` | `Row` | `21` | `z**12 - z**11 + z**9 - z**8 + z**6 - z**4 + z**3 - z + 1 (degree 12)` |
| 105 | `8ff29ca5` | `Row` | `22` | `z**10 - z**9 + z**8 - z**7 + z**6 - z**5 + z**4 - z**3 + z**2 - z + 1 (degree 10)` |
| 106 | `8ef29b12` | `Row` | `23` | `z**22 + z**21 + z**20 + z**19 + z**18 + z**17 + z**16 + z**15 + z**14 + z**13 + z**12 + z**11 + z**10 + z**9 + z**8 + z**7 + z**6 + z**5 + z**4 + z**3 + z**2 + z + 1 (degree 22)` |
| 107 | `89f29333` | `Row` | `24` | `z**8 - z**4 + 1 (degree 8)` |
| 108 | `88f291a0` | `Row` | `25` | `z**20 + z**15 + z**10 + z**5 + 1 (degree 20)` |
| 109 | `8bf29659` | `Row` | `26` | `z**12 - z**11 + z**10 - z**9 + z**8 - z**7 + z**6 - z**5 + z**4 - z**3 + z**2 - z + 1 (degree 12)` |
| 110 | `8af294c6` | `Row` | `27` | `z**18 + z**9 + 1 (degree 18)` |
| 111 | `95f2a617` | `Row` | `28` | `z**12 - z**10 + z**8 - z**6 + z**4 - z**2 + 1 (degree 12)` |
| 112 | `94f2a484` | `Row` | `29` | `z**28 + z**27 + z**26 + z**25 + z**24 + z**23 + z**22 + z**21 + z**20 + z**19 + z**18 + z**17 + z**16 + z**15 + z**14 + z**13 + z**12 + z**11 + z**10 + z**9 + z**8 + z**7 + z**6 + z**5 + z**4 + z**3 + z**2 + z + 1 (degree 28)` |
| 113 | `87f05176` | `Row` | `30` | `z**8 + z**7 - z**5 - z**4 - z**3 + z + 1 (degree 8)` |


#### P01.C07 Multiplicative complexity of cyclic convolution of length n over Q (Winograd count 2n - d(n); d(n) = number of divisors = number of irreducible factors of z**n - 1; factor degrees phi(d) listed)  (leaves 114..137, 24 leaves)

| ord | key | kind | expression | mu = 2n - d(n) and factor degrees |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 114 | `340ca71c` | `Row` | `1` | `1 multiplications, factor degrees 1, direct count 1` |
| 115 | `370cabd5` | `Row` | `2` | `2 multiplications, factor degrees 1,1, direct count 4` |
| 116 | `360caa42` | `Row` | `3` | `4 multiplications, factor degrees 1,2, direct count 9` |
| 117 | `310ca263` | `Row` | `4` | `5 multiplications, factor degrees 1,1,2, direct count 16` |
| 118 | `300ca0d0` | `Row` | `5` | `8 multiplications, factor degrees 1,4, direct count 25` |
| 119 | `330ca589` | `Row` | `6` | `8 multiplications, factor degrees 1,1,2,2, direct count 36` |
| 120 | `320ca3f6` | `Row` | `7` | `12 multiplications, factor degrees 1,6, direct count 49` |
| 121 | `3d0cb547` | `Row` | `8` | `12 multiplications, factor degrees 1,1,2,4, direct count 64` |
| 122 | `3c0cb3b4` | `Row` | `9` | `15 multiplications, factor degrees 1,2,6, direct count 81` |
| 123 | `1beb2a44` | `Row` | `10` | `16 multiplications, factor degrees 1,1,4,4, direct count 100` |
| 124 | `1ceb2bd7` | `Row` | `11` | `20 multiplications, factor degrees 1,10, direct count 121` |
| 125 | `1deb2d6a` | `Row` | `12` | `18 multiplications, factor degrees 1,1,2,2,2,4, direct count 144` |
| 126 | `1eeb2efd` | `Row` | `13` | `24 multiplications, factor degrees 1,12, direct count 169` |
| 127 | `17eb23f8` | `Row` | `14` | `24 multiplications, factor degrees 1,1,6,6, direct count 196` |
| 128 | `18eb258b` | `Row` | `15` | `26 multiplications, factor degrees 1,2,4,8, direct count 225` |
| 129 | `19eb271e` | `Row` | `16` | `27 multiplications, factor degrees 1,1,2,4,8, direct count 256` |
| 130 | `1aeb28b1` | `Row` | `17` | `32 multiplications, factor degrees 1,16, direct count 289` |
| 131 | `13eb1dac` | `Row` | `18` | `30 multiplications, factor degrees 1,1,2,2,6,6, direct count 324` |
| 132 | `14eb1f3f` | `Row` | `19` | `36 multiplications, factor degrees 1,18, direct count 361` |
| 133 | `8df2997f` | `Row` | `20` | `34 multiplications, factor degrees 1,1,2,4,4,8, direct count 400` |
| 134 | `8cf297ec` | `Row` | `21` | `38 multiplications, factor degrees 1,2,6,12, direct count 441` |
| 135 | `8ff29ca5` | `Row` | `22` | `40 multiplications, factor degrees 1,1,10,10, direct count 484` |
| 136 | `8ef29b12` | `Row` | `23` | `44 multiplications, factor degrees 1,22, direct count 529` |
| 137 | `89f29333` | `Row` | `24` | `40 multiplications, factor degrees 1,1,2,2,2,4,4,8, direct count 576` |


### Part P02 — APERIODIC VERSUS PERIODIC CONVOLUTION: WRAP-AROUND AND LENGTH CONDITIONS  (leaves 138..163)


#### P02.C01 Exact wrap-around (aliasing) formulas  (leaves 138..158, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 138 | `fb454c8c` | `Rule` | `Time-aliasing identity: for x[0..P-1], h[0..Q-1], P, Q <= N, the N-point circular convolution is c_N[n]` | `sum_(j >= 0) y[n + j*N] with y = x * h the linear convolution (indices beyond P + Q - 2 vanish); verified exactly for (P,Q,N) = (5,4,6), (5,4,8), (7,7,8), (7,7,13)` |
| 139 | `1f1e14a8` | `Rule` | `Exactness condition` | `c_N equals y on 0..N-1 (no aliasing) iff N >= P + Q - 1; the choice N = P + Q - 1 is minimal and N > P + Q - 1 only pads zeros to y` |
| 140 | `ba599070` | `Rule` | `Number of aliased outputs` | `if max(P,Q) <= N < P + Q - 1 then exactly P + Q - 1 - N outputs at the end of y fold onto indices 0..P+Q-2-N of c_N` |
| 141 | `568950ca` | `Rule` | `Clean region` | `for N >= max(P,Q) the circular outputs c_N[n] with n >= P + Q - 1 - N are alias-free and equal y[n] (this is the overlap-save validity region)` |
| 142 | `43d6e05c` | `Rule` | `Alias-free count for a long block` | `if x has length N and h has length Q <= N then c_N[n] = y[n] for n = Q - 1 .. N - 1, i.e. N - Q + 1 outputs are exact` |
| 143 | `4e6877ae` | `Rule` | `Two folds are enough when N >= max(P,Q)` | `y has at most 2N - 1 samples, so c_N[n] = y[n] + y[n + N] (second term present only for n <= P + Q - 2 - N)` |
| 144 | `9e5895fc` | `Rule` | `Negacyclic aliasing: the product modulo z**N + 1 is c[n]` | `sum_j (-1)**j * y[n + j*N]; verified for N = 6 with P = Q = N` |
| 145 | `197e1c5b` | `Rule` | `w-wrapped aliasing: the product modulo z**N - w is c[n]` | `sum_j w**j * y[n + j*N]` |
| 146 | `1c2e54e9` | `Rule` | `Truncation formulas` | `the linear convolution truncated to the first N terms (power series product mod z**N) is the polynomial product modulo z**N (short product), not a circular convolution` |
| 147 | `fb5e1942` | `Rule` | `Periodic extension statement` | `the circular convolution of x and h equals the linear convolution of their N-periodic extensions summed over one period of the lag, c[n] = sum_(k=0..N-1) x~[k]*h~[n-k]` |
| 148 | `1cb4ad53` | `Rule` | `Linear by circular, size rule` | `to compute the linear convolution of lengths P and Q with an N-point circular routine choose any N >= P + Q - 1 (fast sizes: power of two, 2**a*3**b*5**c*7**d)` |
| 149 | `c25317b8` | `Rule` | `Circular by linear` | `c_N[n] = y[n] + y[n+N] for N >= max(P,Q) with y from a linear convolution of N-sequences (fold the second half onto the first)` |
| 150 | `61e5f9ad` | `Rule` | `Frequency-domain statement` | `sampling the DTFT of y at N equally spaced points gives the DFT of the aliased sequence sum_j y[n + j*N]; this is why N >= len(y) is exact (derivation in T01 and T02)` |
| 151 | `611c728b` | `Rule` | `Zero-padding does not change the linear convolution` | `padding x or h with zeros leaves the output unchanged up to trailing zeros` |
| 152 | `0c8ca9f8` | `Rule` | `Rule for inequal lengths` | `for P >> Q the cost of one length-N cyclic convolution with N = P + Q - 1 wastes about half the work when Q << P (overlap-add/save fix this)` |
| 153 | `c26e4d80` | `Rule` | `Chirp (Bluestein) view` | `a DFT of any length N is a linear convolution of length N with a chirp followed by pointwise factors, hence computable with a power-of-two cyclic convolution of length M >= 2N - 1 (T02)` |
| 154 | `ff360dca` | `Rule` | `Rader view` | `a DFT of prime length p is a cyclic convolution of length p - 1 after re-indexing by a primitive root (T02)` |
| 155 | `e71576e1` | `Rule` | `Wrap-around of the inverse` | `the aperiodic inverse of h (if it exists as a power series) is not the periodic inverse; the circular inverse of C_h exists iff all DFT values of h are nonzero` |
| 156 | `1ffbd868` | `Rule` | `Circular correlation aliasing: r_N[m]` | `sum_j r[m + j*N] for the linear cross-correlation r of the two sequences; same length condition N >= P + Q - 1` |
| 157 | `d7de36a4` | `Rule` | `Periodic versus circular convention` | `the periodic convolution of period-N sequences differs from the circular convolution of the same N samples only by index convention (a single period is summed)` |
| 158 | `50f4e72d` | `Rule` | `Block-overlap statement` | `splitting x into blocks of L samples and filtering with an Q-tap filter makes each block output length L + Q - 1 and consecutive outputs overlap in Q - 1 samples` |


#### P02.C02 Sampling relations between continuous, discrete and periodic convolution  (leaves 159..163, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 159 | `e5991a4f` | `Rule` | `Riemann-sum relation` | `for band-limited f, g with sampling step T the discrete convolution T*sum_k f(kT)*g(t - kT) equals (f * g)(t) exactly at sample points when the sampling theorem applies (statement-level, Nyquist condition on f and g)` |
| 160 | `86b511e7` | `Rule` | `Periodic convolution of Fourier series: if f = sum a_k e**(i*k*t) and g = sum b_k e**(i*k*t) then (1/(2*pi))*integral(0..2*pi) f(s)*g(t - s) ds` | `sum_k a_k*b_k*e**(i*k*t)` |
| 161 | `4acc1560` | `Rule` | `Convolution theorem on Z (DTFT): DTFT(x * h)(w)` | `X(w)*H(w) for absolutely summable x, h; the N-point DFT version holds exactly for circular convolution (T01)` |
| 162 | `45639582` | `Rule` | `Parseval for convolution identity: sum_n abs((x * h)[n])**2` | `(1/(2*pi))*integral(-pi..pi) abs(X(w))**2 * abs(H(w))**2 dw` |
| 163 | `78525eca` | `Rule` | `Energy bound for FIR filters` | `\|\|x * h\|\|_2 <= max_w abs(H(w)) * \|\|x\|\|_2 with equality approached for x concentrated at the maximising frequency` |


### Part P03 — OVERLAP-ADD, OVERLAP-SAVE, BLOCK-SIZE OPTIMISATION AND REAL-TIME PARTITIONED CONVOLUTION  (leaves 164..203)


#### P03.C01 Overlap-add (OLA) exact formulas  (leaves 164..170, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 164 | `879e9528` | `Rule` | `OLA decomposition` | `split x into blocks x_k[n] = x[n + k*L] for 0 <= n < L; then y = sum_k shift(x_k * h, k*L) (shift by k*L), each block product has length L + M - 1 for an M-tap filter` |
| 165 | `bad7bb5e` | `Rule` | `OLA with circular convolution` | `for N >= L + M - 1 the N-point circular convolution of the zero-padded block with the zero-padded filter equals the linear block product exactly (no aliasing), so FFT length N and step L = N - M + 1` |
| 166 | `af8d51e7` | `Rule` | `OLA output overlap` | `consecutive block outputs overlap on M - 1 samples which are added; the first block starts at y[0] and the last block adds the tail of length M - 1` |
| 167 | `6f230dfe` | `Rule` | `OLA memory` | `one input block, one N-point work buffer, one pre-transformed filter spectrum H = DFT_N(h) (computed once), and an output accumulator of M - 1 samples` |
| 168 | `56ba558f` | `Rule` | `OLA exactness` | `verified exactly with integer sequences for (len x, M, L) = (50,5,8), (37,7,3), (100,10,23)` |
| 169 | `456ee29d` | `Rule` | `Real-time OLA latency` | `output sample n of block k is available only after the block is complete, so the algorithmic latency is L samples plus the transform time` |
| 170 | `69d14037` | `Rule` | `Filter-spectrum reuse` | `the filter transform is computed once; each block then costs one forward DFT, N pointwise products and one inverse DFT` |


#### P03.C02 Overlap-save (OLS) exact formulas  (leaves 171..178, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 171 | `a9a0cf06` | `Rule` | `OLS decomposition` | `take input windows of length N = L + M - 1 overlapping by M - 1 samples: window k holds x[k*L - (M-1) .. k*L + L - 1] (zeros before the signal start)` |
| 172 | `512c1670` | `Rule` | `OLS circular step` | `compute the N-point circular convolution of each window with h zero-padded to N; the first M - 1 outputs are aliased and discarded, the last L = N - M + 1 outputs equal y[k*L .. k*L + L - 1]` |
| 173 | `75cf64f5` | `Rule` | `OLS exactness` | `verified exactly for N = L + M - 1 with (len x, M, N) = (50,5,12), (37,7,9), (100,10,32)` |
| 174 | `8ad2671d` | `Rule` | `OLS versus OLA` | `same transform count and cost per output; OLS has no output overlap-add but copies M - 1 input samples per block; OLA adds M - 1 output samples per block; with real data both give identical outputs (up to rounding)` |
| 175 | `d2edbdb3` | `Rule` | `Overlap-discard naming` | `overlap-discard and overlap-scrap are alternative names of overlap-save (the saved part is the input overlap; the discarded part is the aliased output)` |
| 176 | `785fd756` | `Rule` | `Edge-effect shift` | `the aliased outputs can be moved from the front to the back of the buffer by rotating the filter by M - 1 samples (convenient for in-place buffers)` |
| 177 | `06854c77` | `Rule` | `Valid-mode relation` | `the L alias-free outputs of a window are the valid-mode correlation outputs of the window with the flipped filter (length of window minus M plus one)` |
| 178 | `af586400` | `Rule` | `Streaming API facts` | `SciPy oaconvolve implements the overlap-add method for N-dimensional arrays with modes full, valid and same and an axes argument (documentation fact)` |


#### P03.C03 Cost models and optimal block size  (leaves 179..188, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 179 | `04d6c32f` | `Rule` | `Per-output cost model: with N-point FFTs the cost per output sample is C(N, M)` | `N*(log2(N) + 1)/(N - M + 1) complex multiplications (FFT, pointwise product, IFFT counted together; the model used in standard texts and the Wikipedia article)` |
| 180 | `8e3b51c2` | `Rule` | `Cost derivation: forward FFT (N/2)*log2(N) + pointwise N + inverse FFT (N/2)*log2(N)` | `N*(log2(N) + 1) complex multiplications; one block yields N - M + 1 outputs` |
| 181 | `a0426d02` | `Rule` | `Optimal N is flat` | `C(N, M) near its minimum varies by a few percent over a factor of two in N, so the block length is chosen by cache and latency rather than exact optimum` |
| 182 | `5365c405` | `Rule` | `Optimal power-of-two N for filter length M (minimising C over N = 2**k >= M; machine-computed)` | `M=3 N=8 (C=5.33), M=4 N=16 (6.15), M=5 N=16 (6.67), M=8 N=32 (7.68), M=10 N=64 (8.15), M=16 N=128 (9.06), M=17 N=128 (9.14), M=32 N=256 (10.24), M=33 N=256 (10.29), M=50 N=512 (11.06), M=64 N=512 (11.40), M=100 N=1024 (12.18), M=128 N=1024 (12.56), M=200 N=2048 (13.29), M=256 N=2048 (13.71), M=500 N=4096 (14.80), M=512 N=4096 (14.85), M=1000 N=8192 (15.94), M=1024 N=8192 (16.00), M=4096 N=65536 (18.13)` |
| 183 | `ee835976` | `Rule` | `Rule of thumb from the model` | `the best power-of-two N is typically about 8 times M (ratio 2.7 to 16 over M = 3..10000 in the table, most rows 7.5 to 10.2), so L = N - M + 1 is about 7 times M` |
| 184 | `00b19ea5` | `Rule` | `Direct cost for comparison` | `M multiplications per output; in the complex-multiplication model C(N, M) < M already holds from M = 8 (C = 7.68), but real implementations only win from tens of taps because of overhead, memory traffic and the 4-real-multiplication cost per complex product (library-dependent)` |
| 185 | `bf0e8739` | `Rule` | `Real versus complex` | `for real x and h the transforms use real-input FFTs and the cost is roughly half of the complex model; two real streams can share one complex FFT` |
| 186 | `28dd60bc` | `Rule` | `Two-pass overlap for very long filters` | `when M is large (more than tens of thousands) the single-block method needs huge N and latency; partitioned convolution (below) splits h as well` |
| 187 | `39879766` | `Rule` | `Scheduling trick` | `precompute H = DFT_N(h) once; scale by 1/N inside H to avoid a pass over the output` |
| 188 | `3aeadd7b` | `Rule` | `Memory model` | `OLA/OLS needs O(N) working storage per channel and O(N) for H; partitioned convolution needs O(M) for the filter spectra and O(M) for the frequency-domain delay line` |


#### P03.C04 Real-time partitioned convolution  (leaves 189..203, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 189 | `a6fcf907` | `Rule` | `Latency bound` | `any block-convolution scheme with input block size B has algorithmic latency at least B - 1 samples; zero-latency output for the first B taps requires direct convolution of the head of the filter` |
| 190 | `63ba89df` | `Rule` | `Uniformly partitioned convolution (UPOLS)` | `split h into P = ceil(M/B) partitions of length B; keep the last P input-window spectra in a frequency delay line; each block computes one forward FFT of size 2B, P spectral multiply-accumulates with the partition spectra, and one inverse FFT; the last B outputs are valid` |
| 191 | `03a148ec` | `Rule` | `UPOLS exactness` | `implemented with exact integer arithmetic (cyclic convolutions of size 2B) and compared with the direct convolution for (len x, M, B) = (40,10,4), (33,17,8), (64,5,16), (50,50,7)` |
| 192 | `98521abd` | `Rule` | `UPOLS cost per block` | `2 FFTs of size 2B plus P*(B + 1) complex multiply-adds (real-FFT half-spectrum) giving O(P*B) = O(M) multiply-adds per B outputs, i.e. O(M/B) per output plus O(log B) per output for the FFTs` |
| 193 | `9f5731f3` | `Rule` | `UPOLS memory` | `P partition spectra and P input spectra of B + 1 complex bins each, i.e. about 4*M complex numbers stored as 2 reals each` |
| 194 | `ec6b1d85` | `Rule` | `Uniformly partitioned overlap-add (UPOLA) variant` | `each partition product is computed with zero-padded blocks and the outputs overlap-added; same cost, different buffer handling` |
| 195 | `27dcb2c6` | `Rule` | `Non-uniformly partitioned convolution (Gardner 1995, Garcia 2002)` | `sizes B, B, 2B, 4B, ... (doubling schedule) keep latency B while the number of partitions grows only logarithmically; for M = 48000 and B = 64 the doubling schedule has 11 partitions versus 750 uniform partitions` |
| 196 | `bfdfe2da` | `Rule` | `Doubling schedule check` | `partition sizes B, B, 2B, 4B, ..., total length sum = M reached after about log2(M/B) + 1 partitions (table: M=1024,B=64: 5 partitions; M=65536,B=256: 9)` |
| 197 | `bebf798b` | `Rule` | `Filter segmentation identity` | `h = sum_j shift(h_j, o_j) implies x * h = sum_j shift(x * h_j, o_j) (verified exactly for sizes 4, 4, 8, 16, 32 and length 40)` |
| 198 | `8b23df89` | `Rule` | `Scheduling with large partitions` | `a large partition of size S started at filter offset o must have its inverse FFT completed by output time o + S, so its work can be spread over the preceding samples (staggered scheduling) to keep CPU load flat` |
| 199 | `6249f023` | `Rule` | `Cost law of the doubling schedule` | `per output sample O(log(M/B)) FFT work plus the spectral multiplications, about O(log**2) flops per sample versus O(M/B) for uniform partitioning` |
| 200 | `3d23b065` | `Rule` | `Time-domain head` | `the first B (or fewer) taps are often convolved directly to achieve zero-latency output, then the FFT partitions take over` |
| 201 | `86586c27` | `Rule` | `Block-FFT convolution of multichannel signals` | `the filter spectra are shared across channels when the same filter applies; the spectral multiply-accumulate is then a matrix product over channels (used in convolution reverb engines)` |
| 202 | `3bfc9fa9` | `Rule` | `Frequency-domain adaptive filters` | `partitioned block LMS replaces the fixed partition spectra with adapted spectra; the convolution part is identical to UPOLS (statement level)` |
| 203 | `3d2f57d8` | `Rule` | `Sample-rate and block-size interplay` | `a host callback with block size smaller than the FFT step needs an internal FIFO; the added latency is the difference between internal step and callback block (statement-level engineering rule)` |


### Part P04 — KARATSUBA, TOOM-COOK AND COOK-TOOM: EXACT ALGORITHMS, MATRICES AND COUNTS  (leaves 204..246)


#### P04.C01 Karatsuba and its recurrences  (leaves 204..218, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 204 | `1efff7b1` | `Rule` | `Karatsuba identity (polynomials): (a0 + a1*z)*(b0 + b1*z)` | `a0*b0 + ((a0 + a1)*(b0 + b1) - a0*b0 - a1*b1)*z + a1*b1*z**2, three multiplications instead of four, with 4 additions or subtractions on operands and results (verified on random integer polynomials)` |
| 205 | `e46b8bbf` | `Rule` | `Karatsuba recurrence: M(n)` | `3*M(ceil(n/2)) with M(1) = 1 for the recursion that pads uneven halves; M(2**k) = 3**k = n**(log2 3) with log2(3) = 1.58496...; instrumented count equals 3**ceil(log2 n) for every n tested from 1 to 64` |
| 206 | `7c778a49` | `Rule` | `Karatsuba multiplication counts versus schoolbook n**2 (padded recursion to 1)` | `n=1:1 vs 1; n=2:3 vs 4; n=3:9 vs 9; n=4:9 vs 16; n=5:27 vs 25; n=6:27 vs 36; n=8:27 vs 64; n=16:81 vs 256; n=32:243 vs 1024; n=64:729 vs 4096; n=128:2187 vs 16384` |
| 207 | `d93c64c4` | `Rule` | `Karatsuba general-n bound` | `M(n) <= 3**ceil(log2 n) <= 3*n**(log2 3) (padding to a power of two costs at most a factor 3 in the worst case)` |
| 208 | `69a4b4ce` | `Rule` | `Karatsuba addition count: A(n)` | `3*A(ceil(n/2)) + c*n with c = 4 or 5 depending on the combination step, so A(n) = Theta(n**1.585) as well; the additions dominate the cost for small coefficients` |
| 209 | `8e8090be` | `Rule` | `Subtractive Karatsuba variant` | `z1 = a0*b0 + a1*b1 - (a0 - a1)*(b0 - b1) uses differences (smaller intermediate values for integers, no carry growth in coefficient size)` |
| 210 | `f9c82452` | `Rule` | `Karatsuba cost model with additions` | `with a multiplication cost 1 and an addition cost alpha, full recursion (counted with 2*h pre-additions and 2*(2*h-1) + (2*h-2) post-additions per level, h = ceil(n/2)) first beats the schoolbook cost n**2 + alpha*(n-1)**2 at n = 2 for alpha = 0.25, n = 8 for alpha = 0.5 and n = 16 for alpha = 1 (machine-evaluated count model)` |
| 211 | `a9504a30` | `Rule` | `Optimal switch-over in the count model` | `for n = 1024 the best recursion floor is 2 (alpha = 0.25, 0.5) or 4 (alpha = 1), with cost ratio to schoolbook 0.115, 0.141 and 0.168 respectively; real implementations switch at 16 to 64 digits or coefficients because loop and memory overhead make the schoolbook inner loop cheaper per operation than the count model assumes` |
| 212 | `d0c73708` | `Rule` | `Karatsuba for squaring` | `a*a needs 3 half-size squarings (a0**2, a1**2, (a0 + a1)**2 or (a0 - a1)**2) and the savings are about the same; Toom squaring uses the same points` |
| 213 | `9441e6f4` | `Rule` | `Gauss complex multiplication: (a + b*i)*(c + d*i)` | `(k1 - k3) + (k1 + k2)*i with k1 = c*(a + b), k2 = a*(d - c), k3 = b*(c + d): three real multiplications and five additions (verified); the real 3-mult form is Karatsuba at degree 1` |
| 214 | `a746724f` | `Rule` | `Karatsuba over GF(2)` | `carry-less multiplication of polynomials over GF(2)[z] uses the same identity with XOR in place of addition; a 3-term by 3-term product over GF(2) needs only 6 multiplications (Montgomery's six-product formula) instead of the 9 of the schoolbook form` |
| 215 | `5ea165b1` | `Rule` | `Karatsuba as a bilinear algorithm` | `the 2-term product is the bilinear algorithm with U = [[1,0],[0,1],[1,1]] , V = U, W = [[1,0,0],[-1,-1,1],[0,1,0]] (c = W*((U*a) times (V*b)), verified)` |
| 216 | `09eb562a` | `Rule` | `Karatsuba tensor rank` | `the 2 x 2 polynomial product tensor has rank 3 over any field (lower bound 3 = 2n - 1)` |
| 217 | `757fa761` | `Rule` | `Parallelism` | `the three half products are independent; depth of the recursion is log2 n, giving about 3**depth independent leaf products` |
| 218 | `4b766de8` | `Rule` | `Middle-product form` | `Karatsuba applies to the middle product too (transposition principle), with the same exponent log2 3` |


#### P04.C02 Toom-Cook and Cook-Toom principle  (leaves 219..239, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 219 | `6df787e0` | `Rule` | `Toom-Cook (Toom-k) scheme` | `split each operand into k pieces, treat the pieces as the coefficients of polynomials of degree k - 1, evaluate at 2k - 1 points, multiply pointwise (2k - 1 recursive products), interpolate the degree 2k - 2 product, recompose with carries (integers) or by shifts (polynomials)` |
| 220 | `37187b17` | `Rule` | `Toom-k exponent` | `M(n) = (2k - 1)*M(n/k) + O(n) giving exponent e_k = log(2k - 1)/log(k); table e_2 = 1.5850, e_3 = 1.4650, e_4 = 1.4037, e_5 = 1.3652, e_6 = 1.3383, e_7 = 1.3181, e_8 = 1.3023 (machine-evaluated)` |
| 221 | `7c8f7bec` | `Rule` | `Toom-k limit: e_k` | `1 as k -> infinity but the interpolation constant grows quickly with k; Toom-k with k > 8 is not used in practice and gives way to FFT-based methods` |
| 222 | `d855b255` | `Rule` | `Cook-Toom (linear convolution of lengths P and Q)` | `choose P + Q - 1 distinct points p_j (the point infinity allowed, meaning the leading coefficient), compute a(p_j), b(p_j), multiply, interpolate with the inverse Vandermonde matrix V**-1; exactly P + Q - 1 multiplications` |
| 223 | `8a63a5b6` | `Rule` | `Cook-Toom matrix form` | `c = V**-1 * ((E_a a) times (E_b b)) with E_a (P+Q-1 x P) and E_b (P+Q-1 x Q) the Vandermonde evaluation matrices (row for point p is (1, p, p**2, ...), row for infinity is (0, ..., 0, 1)), times = componentwise product` |
| 224 | `c4a68d3a` | `Rule` | `Cook-Toom correctness` | `V is invertible iff the evaluation points are distinct (Vandermonde determinant product of differences); infinity counts as one extra point` |
| 225 | `545c3fb3` | `Rule` | `Evaluation-point choice` | `0, 1, -1 are free (no multiplications), infinity is free, -2 and 2 need shifts, 1/2 needs a scale; points of the form +-p come in pairs so that p(p) +- p(-p) share the even and odd part sums` |
| 226 | `7b97fa36` | `Rule` | `Pairing trick` | `evaluating at +p and -p costs two additions from the even-part sum E and odd-part sum O: p(+-p) = E +- O (used in all Toom variants)` |
| 227 | `8e3044be` | `Rule` | `Toom-3 evaluation (points 0, 1, -1, -2, infinity)` | `p(0) = m0; p(1) = m0 + m1 + m2; p(-1) = m0 - m1 + m2; p(-2) = m0 - 2*m1 + 4*m2; p(inf) = m2` |
| 228 | `acc5fd79` | `Rule` | `Toom-3 interpolation sequence (Bodrato-style, exact divisions by 2 and 3)` | `r0 = v0; r4 = vinf; r3 = (v(-2) - v(1))/3; r1 = (v(1) - v(-1))/2; r2 = v(-1) - r0; r3 = (r2 - r3)/2 + 2*vinf; r2 = r2 + r1 - r4; r1 = r1 - r3 (verified exactly on 200 random pairs)` |
| 229 | `2d749038` | `Rule` | `Toom-3 operation count` | `5 multiplications of size n/3 versus 9 for the schoolbook 3-split, 2 evaluation pairs and an interpolation with divisions by 2 and 3 (exact division by 3 by multiplying by the modular inverse for integers)` |
| 230 | `ee2c1516` | `Rule` | `Toom-2.5 split` | `the 3 x 2 split uses 4 points 0, 1, -1, infinity; it multiplies a 3-piece operand by a 2-piece operand with 4 products instead of 6; the interpolation matrix has entries 1/2 and -1/2 only` |
| 231 | `f49e5281` | `Rule` | `Unbalanced Toom (k x l split)` | `uses k + l - 1 points; used when operand sizes differ by a factor between 1 and k/l (toom32, toom42, toom43, toom53 style names)` |
| 232 | `3f06372e` | `Rule` | `Evaluation-point sets for Toom-4 and Toom-5` | `use at least 0, 1, -1, 2, -2, 1/2, infinity for Toom-4 (7 points) and add 3, -3 for Toom-5 (9 points); the choice 0, +-1, +-2, +-1/2, infinity minimises operand growth and interpolation divisions for small k` |
| 233 | `37243af6` | `Rule` | `Interpolation divisions exact` | `all divisions in Toom interpolation are exact for integer inputs because the true product coefficients are integers; they are done by multiplication with precomputed inverses (odd divisors) or shifts (powers of two)` |
| 234 | `e0ceadc5` | `Rule` | `Operand growth` | `evaluations at \|p\| > 1 enlarge operands by about k*log2(max abs p) bits, so recursive products work on slightly larger words than n/k` |
| 235 | `e9c8502b` | `Rule` | `Threshold position` | `implementations (for example GMP) place the Toom-2 threshold at tens of words and Toom-3 at roughly 50 to 200 words, Toom-4 at roughly 150 to 500 words, before FFT multiplication takes over (library tuning facts; machine-dependent)` |
| 236 | `2ac740c2` | `Rule` | `Toom-3 versus Karatsuba crossing in the operation-count model` | `5*M(n/3) + c3*n beats 3*M(n/2) + c2*n for large n because 1.465 < 1.585, but only once the constant ratio c3/c2 is overcome (statement of the general trade-off)` |
| 237 | `5c85d5b5` | `Rule` | `Toom-Cook for polynomials` | `over any field with at least 2k - 2 distinct elements plus infinity, Toom-k gives a bilinear algorithm with 2k - 1 multiplications; over small fields the missing points are replaced by points in extension fields or by multiplication modulo higher-degree irreducibles` |
| 238 | `8cfca374` | `Rule` | `Toom over GF(2)` | `not enough points (0, 1, infinity only), so polynomial multiplication over GF(2) uses Karatsuba, Toom with extension-field points, or Schonhage/Cantor-type FFT multiplication (statement level)` |
| 239 | `3d27aca5` | `Rule` | `Modified Toom-Cook (Barabasz)` | `compute the length n - 1 convolution with the finite points and treat the last coefficient through the pseudo-point infinity, reducing the error bound compared with n finite points (statement from the paper)` |


#### P04.C03 Exact Toom-Cook interpolation matrices V**-1 (rows give the product coefficients r0, r1, ... from the point values r(p) in the listed order of points; every matrix verified by multiplying random integer polynomials exactly)  (leaves 240..246, 7 leaves)

| ord | key | kind | expression | Interpolation matrix rows (exact rationals) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 240 | `3570d801` | `Row` | `Toom-2 (Karatsuba), split 2 x 2 with points 0, 1, inf` | `(1, 0, 0); (-1, 1, -1); (0, 0, 1)` |
| 241 | `17266b13` | `Row` | `Toom-2.5 (GMP toom32), split 3 x 2 with points 0, 1, -1, inf` | `(1, 0, 0, 0); (0, 1/2, -1/2, -1); (-1, 1/2, 1/2, 0); (0, 0, 0, 1)` |
| 242 | `82d18dc4` | `Row` | `Toom-3, split 3 x 3 with points 0, 1, -1, -2, inf` | `(1, 0, 0, 0, 0); (1/2, 1/3, -1, 1/6, -2); (-1, 1/2, 1/2, 0, -1); (-1/2, 1/6, 1/2, -1/6, 2); (0, 0, 0, 0, 1)` |
| 243 | `a70b7cdc` | `Row` | `Toom-3 alternative evaluation set, split 3 x 3 with points 0, 1, -1, 2, inf` | `(1, 0, 0, 0, 0); (-1/2, 1, -1/3, -1/6, 2); (-1, 1/2, 1/2, 0, -1); (1/2, -1/2, -1/6, 1/6, -2); (0, 0, 0, 0, 1)` |
| 244 | `5d170fdd` | `Row` | `Toom-3.5 (GMP toom43), split 4 x 3 with points 0, 1, -1, 2, -2, inf` | `(1, 0, 0, 0, 0, 0); (0, 2/3, -2/3, -1/12, 1/12, 4); (-5/4, 2/3, 2/3, -1/24, -1/24, 0); (0, -1/6, 1/6, 1/12, -1/12, -5); (1/4, -1/6, -1/6, 1/24, 1/24, 0); (0, 0, 0, 0, 0, 1)` |
| 245 | `e5f74011` | `Row` | `Toom-4, split 4 x 4 with points 0, 1, -1, 2, -2, 1/2, inf` | `(1, 0, 0, 0, 0, 0, 0); (-2, -2/3, -2/9, 1/36, 1/60, 128/45, -2); (-5/4, 2/3, 2/3, -1/24, -1/24, 0, 4); (5/2, 3/2, -7/18, -1/18, 0, -32/9, 5/2); (1/4, -1/6, -1/6, 1/24, 1/24, 0, -5); (-1/2, -1/3, 1/9, 1/36, -1/60, 32/45, -1/2); (0, 0, 0, 0, 0, 0, 1)` |
| 246 | `0a2769ef` | `Row` | `Toom-5, split 5 x 5 with points 0, 1, -1, 2, -2, 1/2, 3, -3, inf` | `(1, 0, 0, 0, 0, 0, 0, 0, 0); (-2, -3/4, -1/4, 1/20, 3/100, 512/175, -1/300, -1/420, 18); (-49/36, 3/4, 3/4, -3/40, -3/40, 0, 1/180, 1/180, -36); (49/18, 85/48, -59/144, -19/180, -1/300, -896/225, 23/3600, 1/720, -49/2); (7/18, -13/48, -13/48, 1/12, 1/12, 0, -1/144, -1/144, 49); (-7/9, -9/16, 25/144, 11/180, -3/100, 256/225, -13/3600, 1/720, 7); (-1/36, 1/48, 1/48, -1/120, -1/120, 0, 1/720, 1/720, -14); (1/18, 1/24, -1/72, -1/180, 1/300, -128/1575, 1/1800, -1/2520, -1/2); (0, 0, 0, 0, 0, 0, 0, 0, 1)` |


### Part P05 — WINOGRAD MINIMAL FILTERING F(m,r): EXACT MATRICES, COUNTS AND ERROR GROWTH  (leaves 247..288)


#### P05.C01 Definitions and the transposition principle  (leaves 247..253, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 247 | `c40f3360` | `Rule` | `Minimal filtering F(m,r)` | `computes m consecutive outputs y[i] = sum_(j=0..r-1) d[i+j]*g[j], i = 0..m-1 (correlation of an input tile of length m + r - 1 with an r-tap filter) with exactly m + r - 1 multiplications, written y = A**T * ((G*g) times (B**T*d)) with times = componentwise product` |
| 248 | `e3f3f0e2` | `Rule` | `Multiplication count theorem (Winograd 1980)` | `the minimal number of multiplications for F(m,r) over the rationals (multiplications by rational constants not counted) is m + r - 1 and Cook-Toom with m + r - 1 distinct points attains it` |
| 249 | `7afd52da` | `Rule` | `Transposition principle` | `the matrices of F(m,r) come from the Cook-Toom algorithm for the linear convolution of lengths m and r by transposing the product-reconstruction map: with E_a, E_b, V**-1 the Cook-Toom matrices, A**T = E_a**T, G = E_b, B**T = (V**-1)**T (exact identity; verified for F(2,3), F(3,2), F(4,3), F(6,3))` |
| 250 | `e1445669` | `Rule` | `Convolution versus correlation` | `CNN layers compute correlation; true convolution with the same tile is obtained by flipping g; the algorithm is identical after reversing the filter order` |
| 251 | `943f0fc4` | `Rule` | `Scaling freedom` | `each row of B**T can be scaled by a constant c_j if the corresponding row of G is scaled by 1/c_j (the product is unchanged); the published matrices put fractions in G and integers in B**T to make the data transform integer-only` |
| 252 | `15204bac` | `Rule` | `Point set for F(m,r)` | `m + r - 2 finite points plus infinity; the standard small set is 0, 1, -1, 2, -2, 1/2, -1/2, then larger values (Lavin-Gray, Barabasz)` |
| 253 | `87fcfd93` | `Rule` | `Rows of E_b (the unscaled G) are the powers of the points` | `for finite point p the row is (1, p, p**2, ..., p**(r-1)) and for infinity (0, ..., 0, 1)` |


#### P05.C02 F(2,3) (points 0, 1, -1, infinity), exact matrices  (leaves 254..260, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 254 | `67f2bbba` | `Rule` | `F(2,3) matrix B**T` | `[[1, 0, -1, 0], [0, 1, 1, 0], [0, -1, 1, 0], [0, 1, 0, -1]] (4 x 4; data transform costs 4 additions)` |
| 255 | `d399d385` | `Rule` | `F(2,3) matrix G` | `[[1, 0, 0], [1/2, 1/2, 1/2], [1/2, -1/2, 1/2], [0, 0, 1]] (4 x 3; filter transform costs 3 additions and 3 scalings by 1/2 with the shared sum g0 + g2)` |
| 256 | `d941bf35` | `Rule` | `F(2,3) matrix A**T` | `[[1, 1, 1, 0], [0, 1, -1, -1]] (2 x 4; output transform costs 4 additions)` |
| 257 | `f3c341aa` | `Rule` | `F(2,3) explicit formulas` | `m1 = (d0 - d2)*g0; m2 = (d1 + d2)*(g0 + g1 + g2)/2; m3 = (d2 - d1)*(g0 - g1 + g2)/2; m4 = (d1 - d3)*g2; y0 = m1 + m2 + m3; y1 = m2 - m3 - m4 (4 multiplications instead of 6)` |
| 258 | `55530d89` | `Rule` | `F(2,3) counts` | `4 multiplications versus 6 for direct (ratio 1.5), plus 4 + 4 data/output additions per tile and 3 filter additions amortised over all tiles` |
| 259 | `f1e194d2` | `Rule` | `F(2,3) verification` | `A**T*((G*g) times (B**T*d)) equals the direct correlation exactly for 50 random integer tiles (Fraction arithmetic)` |
| 260 | `511a8ae9` | `Rule` | `F(3,2) (generic Cook-Toom, points 0, 1, -1, infinity)` | `4 multiplications for a 2-tap filter and 3 outputs (ratio 6/4 = 1.5), exact check passed` |


#### P05.C03 F(4,3) (points 0, 1, -1, 2, -2, infinity), exact matrices  (leaves 261..265, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 261 | `feb0ec34` | `Rule` | `F(4,3) matrix B**T` | `[[4, 0, -5, 0, 1, 0], [0, -4, -4, 1, 1, 0], [0, 4, -4, -1, 1, 0], [0, -2, -1, 2, 1, 0], [0, 2, -1, -2, 1, 0], [0, 4, 0, -5, 0, 1]] (6 x 6)` |
| 262 | `71081113` | `Rule` | `F(4,3) matrix G` | `[[1/4, 0, 0], [-1/6, -1/6, -1/6], [-1/6, 1/6, -1/6], [1/24, 1/12, 1/6], [1/24, -1/12, 1/6], [0, 0, 1]] (6 x 3)` |
| 263 | `ece37e73` | `Rule` | `F(4,3) matrix A**T` | `[[1, 1, 1, 1, 1, 0], [0, 1, -1, 2, -2, 0], [0, 1, 1, 4, 4, 0], [0, 1, -1, 8, -8, 1]] (4 x 6)` |
| 264 | `c4cb2523` | `Rule` | `F(4,3) counts` | `6 multiplications versus 12 for direct (ratio 2.0); entries of B**T up to 5, of A**T up to 8, of G down to 1/24 (verified exactly on 50 random tiles)` |
| 265 | `0307d0c2` | `Rule` | `F(4,3) transform sparsity` | `B**T has 22 nonzero entries (counted), G has 14 and A**T has 18; the transforms are small but not free, which is why F(4,3) pays only when the channel counts C and K amortise them (Lavin-Gray analysis)` |


#### P05.C04 F(6,3) (points 0, 1, -1, 2, -2, 1/2, -1/2, infinity), exact matrices  (leaves 266..270, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 266 | `a388a07c` | `Rule` | `F(6,3) matrix G (Vandermonde scaling in G, remainder in B**T)` | `rows (1,0,0); (1,1,1); (1,-1,1); (1,2,4); (1,-2,4); (1,1/2,1/4); (1,-1/2,1/4); (0,0,1) (8 x 3, verified)` |
| 267 | `e762bc34` | `Rule` | `F(6,3) matrix A**T (scaling variant of the transposed Cook-Toom matrix)` | `rows (1,1,1,1,1,1,1,0); (0,1,-1,2,-2,1/2,-1/2,0); (0,1,1,4,4,1/4,1/4,0); (0,1,-1,8,-8,1/8,-1/8,0); (0,1,1,16,16,1/16,1/16,0); (0,1,-1,32,-32,1/32,-1/32,1) (6 x 8, verified with the Vandermonde-scaled G and B**T = (V**-1)**T)` |
| 268 | `f30a2115` | `Rule` | `F(6,3) counts` | `8 multiplications versus 18 for direct (ratio 2.25), 2D F(6x6,3x3): 64 versus 324 (ratio 5.06)` |
| 269 | `c9e5bc4c` | `Rule` | `F(m,r) multiplication ratio` | `m*r/(m + r - 1); table (m,r): (2,3) 6/4 = 1.5; (4,3) 12/6 = 2.0; (6,3) 18/8 = 2.25; (2,5) 10/6 = 1.67; (4,5) 20/8 = 2.5; (2,7) 14/8 = 1.75` |
| 270 | `e48a4221` | `Rule` | `Tile size alpha = m + r - 1` | `the input tile has alpha samples, the Winograd domain has alpha products; the tile overlap is r - 1 samples` |


#### P05.C05 Nested 2D Winograd algorithms  (leaves 271..280, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 271 | `151a586e` | `Rule` | `Nested 2D formula` | `Y = A**T [ (G g G**T) times (B**T d B) ] A where d is an alpha x alpha input tile, g an r x r filter, Y an m x m output tile; the 1D matrices are applied along rows and columns; equal to the Kronecker form (A kron A)**T ((G kron G) vec(g) times (B kron B)**T vec(d))` |
| 272 | `cf572ee4` | `Rule` | `F(2x2,3x3)` | `16 multiplications versus 36 for direct (reduction 2.25), input tile 4 x 4, verified exactly on 20 random tiles` |
| 273 | `f8363774` | `Rule` | `F(4x4,3x3)` | `36 multiplications versus 144 for direct (reduction 4.0), input tile 6 x 6, verified exactly on 20 random tiles` |
| 274 | `1eb323e8` | `Rule` | `F(m x m, r x r) counts` | `(m + r - 1)**2 multiplications versus (m*r)**2; reduction (m*r/(m + r - 1))**2 (F(6x6,3x3): 64 versus 324, 5.06)` |
| 275 | `3a7e48a3` | `Rule` | `Winograd convolution layer cost (Lavin-Gray)` | `multiplication stage M = N*ceil(H/m)*ceil(W/n)*C*K*(m + R - 1)*(n + S - 1) for batch N, C input channels, K output channels, image H x W, filter R x S; for m = n = 1 this is the direct count N*H*W*C*K*R*S` |
| 276 | `b7e6e0f5` | `Rule` | `Winograd as batched GEMM` | `for each of the alpha**2 tile positions (xi, nu) a matrix product of size K x C times C x (N*tiles) is computed, so the multiplication stage is alpha**2 small GEMMs (the standard GPU/CPU implementation)` |
| 277 | `4ad5b69d` | `Rule` | `Winograd memory` | `transformed filters need alpha**2*C*K values (larger than the r**2*C*K of the spatial filters by (alpha/r)**2) and transformed inputs alpha**2*C*N*tiles` |
| 278 | `d5f409c4` | `Rule` | `Transform overheads (Lavin-Gray Table 1, normalised arithmetic complexity versus tile size, Winograd column)` | `tile 4: multiply 4.00, data transform 2.00, filter transform 1.75, inverse transform 1.50; tile 6: 2.25, 4.33, 2.00, 2.78; tile 8: 1.78, 6.50, 2.23, 4.38 (values from the paper)` |
| 279 | `ee6e175c` | `Rule` | `Supported strides and sizes` | `standard Winograd tiles apply to stride-1 filters; stride 2 is handled by decomposing into four stride-1 sub-filters (polyphase) or by direct convolution; 1x1 filters gain nothing (m*r/(m+r-1) = 1)` |
| 280 | `9855bc36` | `Rule` | `Small kernels` | `F(2x2,3x3) is the default tile in Winograd-based GPU libraries; in the Lavin-Gray fp32 table for layer 1.2 the maximum errors are direct 4.01e-5, F(2x2,3x3) 1.53e-5 and F(4x4,3x3) 2.84e-4 (paper values: F(2x2,3x3) is slightly more accurate than direct, F(4x4,3x3) about 7 times worse)` |


#### P05.C06 Numerical error growth of Winograd/Toom-Cook convolution  (leaves 281..288, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 281 | `e84ab8c2` | `Rule` | `Error structure` | `the computed y satisfies a normwise bound proportional to kappa-type products \|\|A**T\|\| * \|\|G\|\| * \|\|B**T\|\| times the unit roundoff times the norms of d and g (Barabasz et al.: the worst-case floating-point error bound grows at least exponentially with the tile size)` |
| 282 | `67000d66` | `Rule` | `Entry growth (measured with the exact matrices above)` | `max abs entry of A**T / G / B**T is 1/1/1 for F(2,3), 8/4/5 for F(4,3) and 32/4/5.25 for F(6,3) with the point set 0, +-1, +-2, +-1/2, infinity` |
| 283 | `27a42a7d` | `Rule` | `Vandermonde conditioning` | `infinity-norm condition number of the Vandermonde evaluation matrix on those point sets is 8 for 4 points, 346 for 6 points and 3640 for 8 points (machine-computed), growing exponentially with the number of points` |
| 284 | `0b4b8f33` | `Rule` | `Measured fp32 error (random uniform data in [-1,1], max over 300 tiles, rounding every operation to single precision)` | `F(2,3) 1.92e-7 versus direct 1.30e-7 (ratio 1.5); F(4,3) 6.66e-7 versus 1.52e-7 (ratio 4.4); F(6,3) 1.47e-6 versus 1.34e-7 (ratio 11.0)` |
| 285 | `ec55b34a` | `Rule` | `Point-set sensitivity at F(6,3)` | `points 0, +-1, +-2, +-3, infinity give maximum fp32 error 1.94e-5 while 0, +-1, +-2, +-1/2, infinity give 1.14e-6 to 1.47e-6 (13 to 17 times better in the measurement; the two orderings of the same set differ only by summation order)` |
| 286 | `54705d3d` | `Rule` | `Reduction in error by better points` | `symmetric sets with small magnitudes and fractions (1/2, 2) rather than integers growing linearly give much smaller transform norms; Barabasz et al. report empirically good point sets for the most important sizes` |
| 287 | `a8de9a42` | `Rule` | `Huffman ordering and pairwise summation` | `summing the products of the Winograd domain in a canonical Huffman-tree order and pairwise across input channels reduces the summation error (Barabasz et al.)` |
| 288 | `d16bb220` | `Rule` | `Mixed precision remedy` | `computing the transforms and the Hadamard product stage in higher precision than the stored tensors (for example fp32 accumulate for fp16 data) restores accuracy at modest cost` |


### Part P06 — BILINEAR FRAMEWORK, MULTIPLICATIVE COMPLEXITY, AGARWAL-COOLEY AND WINOGRAD NESTED ALGORITHMS  (leaves 289..332)


#### P06.C01 Bilinear algorithms and multiplicative complexity  (leaves 289..306, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 289 | `0838976a` | `Rule` | `Bilinear algorithm` | `c = W*((U*a) times (V*b)) with U, V of size R x P and R x Q and W of size (P+Q-1) x R; R is the number of (non-scalar) multiplications; the polynomial-product tensor T in R**P x R**Q x R**(P+Q-1) has tensor rank equal to the minimal R` |
| 290 | `df95de3d` | `Rule` | `Multiplicative complexity mu(P,Q) of the linear convolution of lengths P and Q over an infinite field` | `mu(P,Q) = P + Q - 1 (lower bound by degrees of freedom and counting of independent products; attained by Cook-Toom)` |
| 291 | `63ba036a` | `Rule` | `Square case` | `mu(n,n) = 2n - 1 over any field with at least 2n - 2 elements (finite points plus infinity); examples mu(2,2) = 3 (Karatsuba), mu(3,3) = 5 (Toom-3), mu(4,4) = 7` |
| 292 | `6742eb7a` | `Rule` | `Over small fields the count is larger` | `over GF(2) mu(n,n) is linear in n (Chudnovsky-Chudnovsky construction by algebraic curves) with the lower bound 3.52n (Brown-Dobkin) for large n; mu(3,3) = 6 over GF(2)` |
| 293 | `b0014f58` | `Rule` | `Winograd optimality` | `over an infinite field every bilinear algorithm for P x Q polynomial multiplication with P + Q - 1 multiplications is of Cook-Toom (evaluation and interpolation) type, up to the choice of P + Q - 1 distinct points in the projective line (Winograd, classification by De Groote)` |
| 294 | `39c4a3ca` | `Rule` | `Multiplications by constants are free` | `in the Winograd counting model only multiplications between two data-dependent quantities count; rational constants in U, V, W do not` |
| 295 | `564dcac6` | `Rule` | `Cyclic convolution complexity (Winograd)` | `the minimal number of multiplications for the cyclic convolution of length n over Q is 2n - d(n), d(n) = number of divisors of n; the first values 1, 2, 4, 5, 8, 8, 12, 12, 15, 16, 20, 18, 24, 24, 26, 27 for n = 1..16 (machine-computed table above)` |
| 296 | `f73961c9` | `Rule` | `Derivation of 2n - d(n)` | `by the CRT z**n - 1 = product of Phi_d over d dividing n, each product modulo an irreducible Phi_d of degree phi(d) needs 2*phi(d) - 1 multiplications, and sum_(d divides n) (2*phi(d) - 1) = 2n - d(n) because sum phi(d) = n (verified for n = 1..24)` |
| 297 | `675812d7` | `Rule` | `Negacyclic complexity` | `product modulo z**n + 1 needs 2n - c(n) multiplications where c(n) is the number of irreducible factors of z**n + 1 over Q (c = 1 for n a power of two, hence 2n - 1)` |
| 298 | `60e167da` | `Rule` | `Complex cyclic convolution` | `over C the polynomial z**n - 1 splits into n linear factors, so n data-by-data multiplications suffice when multiplications by the fixed roots of unity inside the transforms are free (Winograd counting model), but the transforms then cost additions and constant multiplications` |
| 299 | `6241ef88` | `Rule` | `Real versus complex counting` | `one complex product costs 3 real multiplications (Gauss) or 4; algorithms optimal over Q do not transfer to the real field counts with irrational constants` |
| 300 | `476e8757` | `Rule` | `Additions matter` | `algorithms with the minimal number of multiplications can have many more additions than a Karatsuba or Toom nesting; the practical figure of merit is the total operation count weighted by the relative cost of a multiplication and an addition (statement-level)` |
| 301 | `c7e52cd5` | `Rule` | `Additive complexity trade-off` | `a bilinear algorithm has U, V, W with total nonzero count that determines additions; sparse factorisations of the matrices (as in the F(4,3) matrices) reduce additions` |
| 302 | `b58b67ef` | `Rule` | `Strassen-type lower bounds` | `for convolutions the rank bound 2n - 1 is tight, in contrast to matrix multiplication where the exponent is open` |
| 303 | `68578332` | `Rule` | `Toeplitz matrix-vector product complexity` | `n x n Toeplitz matrix times vector is a middle product of lengths 2n - 1 and n, bilinear rank 2n - 1 (over fields with enough points), the same as the n-term polynomial product` |
| 304 | `62c1a615` | `Rule` | `Transposition principle (Tellegen)` | `a linear algorithm computing y = M x with L multiplications gives an algorithm for M**T with L + (rows - cols) multiplications; used to turn polynomial multiplication into the middle product and Winograd F(m,r) from Cook-Toom` |
| 305 | `0fa66787` | `Rule` | `Middle product` | `for a of length 2n - 1 and b of length n the middle n coefficients of the product (the Toeplitz matrix-vector product) cost no more than a full n x n product; transposition shows M_middle(n) <= M(n)` |
| 306 | `a13f8d3c` | `Rule` | `Short product` | `the first n coefficients of the product of two length-n polynomials (power series product mod z**n) cost about 0.8 M(n) with Mulders-type splitting at the Karatsuba exponent (see the Mulders entry in the fallback part)` |


#### P06.C02 Agarwal-Cooley and Winograd nested algorithms  (leaves 307..318, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 307 | `e67addee` | `Rule` | `Agarwal-Cooley theorem: if gcd(N1, N2) = 1 then a cyclic convolution of length N1*N2 equals a two-dimensional N1 x N2 cyclic convolution under the CRT index map n` | `(n mod N1, n mod N2) (checked exactly for N = 15 and 3 x 5)` |
| 308 | `af1437b7` | `Rule` | `Agarwal-Cooley algorithm` | `compute the 2D cyclic convolution by nesting a short algorithm for length N1 inside one for length N2: the number of multiplications is the product M(N1)*M(N2) of the short counts, additions come from both levels` |
| 309 | `c8d8b174` | `Rule` | `Agarwal-Cooley example` | `cyclic convolution of length 15 = 3 x 5 with Winograd short algorithms (4 mults for n = 3 and 8 mults for n = 5) uses 4*8 = 32 multiplications versus the minimum 26 and versus 225 directly` |
| 310 | `72354118` | `Rule` | `Winograd's nested (CRT of polynomials) algorithm` | `factor z**N - 1 over Q, reduce both inputs modulo each factor, multiply modulo each factor with a minimal Toom-Cook style algorithm, reconstruct by CRT; attains the optimum 2N - d(N) multiplications at the cost of many additions` |
| 311 | `a50e6262` | `Rule` | `Winograd nested for N = 15 count` | `factors Phi_1, Phi_3, Phi_5, Phi_15 of degrees 1, 2, 4, 8 need 1 + 3 + 7 + 15 = 26 multiplications (the optimum 2*15 - 4)` |
| 312 | `2270a70a` | `Rule` | `Nested versus polynomial-CRT trade-off` | `Agarwal-Cooley has more multiplications but a regular structure and fewer additions; Winograd's polynomial CRT has the fewest multiplications and the most additions; a hybrid uses the prime-factor split with short Winograd modules for each factor` |
| 313 | `3d96bc45` | `Rule` | `Prime-power lengths` | `z**(p**k) - 1 = product of Phi_(p**j) for j = 0..k with degrees 1, p - 1, p*(p - 1), ..., so the cyclic convolution of length p**k is handled by polynomial algorithms modulo each Phi (Toom-type or Nussbaumer) and has no Agarwal-Cooley index map` |
| 314 | `1c25a1dd` | `Rule` | `Good-Thomas mapping dual` | `the index map n = (N2*n1 + N1*n2) mod N for cyclic convolution of the data and the same for the filter; the output uses the same map (CRT map for all three)` |
| 315 | `182a93ea` | `Rule` | `Multidimensional lift` | `the CRT index map also converts a 2D cyclic convolution N1 x N2 with gcd = 1 into a 1D cyclic convolution of length N1*N2 (the reverse direction of Agarwal-Cooley); when p - 1 has coprime factors the Rader length-(p - 1) convolution of a prime-length DFT is split this way (T02)` |
| 316 | `92d22f95` | `Rule` | `Rader's convolution link` | `a DFT of prime length p is a cyclic convolution of length p - 1, whose Winograd algorithm gives the WFTA multiplication counts (T02)` |
| 317 | `128dff7f` | `Rule` | `Overlap with nested for linear convolution` | `a linear convolution of lengths P, Q can be embedded in a cyclic one of length >= P + Q - 1 with coprime factors to use Agarwal-Cooley, at the price of padding waste` |
| 318 | `a99b2ad4` | `Rule` | `Short linear convolution modules used in practice` | `Karatsuba (2 x 2: 3 mults), Toom 3 x 3 (5 mults), 4 x 4 (7), and nested Karatsuba of lengths 2**k; Winograd modules of lengths 2, 3, 4, 5 for cyclic` |


#### P06.C03 Schonhage-Strassen, Kronecker substitution and integer multiplication  (leaves 319..332, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 319 | `68da145c` | `Rule` | `Kronecker substitution (polynomials to integers)` | `pack coefficients a_i into the integer A = sum a_i * 2**(b*i) with b > log2(min(P,Q)) + 2*log2(max coefficient) (nonnegative coefficients); one big integer product then gives all coefficients as b-bit fields (verified for n = 20, coefficients below 1000, b = 26)` |
| 320 | `20e1512e` | `Rule` | `Kronecker bit rule` | `for nonnegative coefficients below B and P, Q terms each field must hold min(P,Q)*(B - 1)**2 so b >= ceil(log2(min(P,Q)*(B - 1)**2 + 1)); with signed coefficients add one sign bit and a borrow correction` |
| 321 | `642a7524` | `Rule` | `Kronecker substitution for multivariate polynomials: substitute x1` | `z, x2 -> z**(2*d1 + 1), ... to reduce multivariate to univariate (degree bounds d_i needed)` |
| 322 | `dbc9b4c7` | `Rule` | `Integer multiplication as convolution` | `the product of two integers with base-B digits is the convolution of the digit sequences followed by carry propagation; the largest convolution coefficient is at most min(P,Q)*(B - 1)**2` |
| 323 | `eaf5b177` | `Rule` | `Schonhage-Strassen principle` | `multiply numbers modulo 2**N + 1 by splitting into K = 2**k pieces of length L bits and computing a cyclic (or negacyclic) convolution of length K with an NTT over the ring Z/(2**M + 1) with M >= 2L + k, where the number w = 2**(2M/K) is a K-th root of unity (powers of 2 give multiplication-free twiddles)` |
| 324 | `aef00219` | `Rule` | `Fermat-ring root of unity` | `in Z/(2**m + 1) the element 2 has order 2*m (since 2**m = -1), so 2**(2m/K) is a primitive K-th root of unity for every K dividing 2m; verified by an NTT-based cyclic convolution mod 2**64 + 1 with K = 8` |
| 325 | `dddce2d9` | `Rule` | `Schonhage-Strassen complexity` | `M(n) = O(n log n log log n) bit operations for n-bit integers (1971); recurrence M(n) = O(sqrt(n)*M(sqrt(n)) + n log n) for the pointwise products and transform` |
| 326 | `9c81c092` | `Rule` | `Schonhage-Strassen pieces` | `with K ~ sqrt(n) pieces of ~ sqrt(n) bits the K pointwise products are multiplications modulo 2**M + 1 of size M ~ 2*sqrt(n) bits solved recursively; the transform needs only additions and shifts` |
| 327 | `5502b45c` | `Rule` | `Negacyclic Schonhage-Strassen variant` | `a product modulo z**K + 1 needs a 2K-th root of unity (2**(M/K) has order 2K in Z/(2**M + 1) when K divides M) and avoids padding the pieces to double length` |
| 328 | `8086207b` | `Rule` | `Furer (2007)` | `M(n) = O(n log n * 2**(O(log* n))) using complex roots of unity in a ring with small multiplication cost` |
| 329 | `4b8e1f79` | `Rule` | `Harvey-van der Hoeven (2019)` | `M(n) = O(n log n) bit operations, matching the conjectured optimal complexity of integer multiplication; the algorithm needs astronomically large n to beat Schonhage-Strassen, so libraries use FFT/NTT or SS multiplication` |
| 330 | `8fa6d4a1` | `Rule` | `Polynomial multiplication over any ring` | `the Cantor-Kaltofen algorithm multiplies polynomials of degree < n over an arbitrary (even nonassociative) algebra in O(n log n log log n) ring operations by embedding the product in an auxiliary ring built with the Schonhage-Strassen device (no roots of unity in the ground ring are needed)` |
| 331 | `e049829c` | `Rule` | `Polynomial multiplication over fields with an NTT-friendly modulus` | `O(n log n) with three NTTs (T10); over arbitrary moduli, multi-prime CRT with three or more NTT primes and reconstruction (T10)` |
| 332 | `5db8b1b2` | `Rule` | `Practical size ladder for integer multiplication in libraries` | `schoolbook, Karatsuba, Toom-3, Toom-4 and higher, then FFT-based (SS or NTT with CRT); thresholds measured per machine (statement of the structure used in GMP-style libraries)` |


### Part P07 — TOEPLITZ, HANKEL, CIRCULANT, VANDERMONDE AND CAUCHY MATRICES: FAST PRODUCTS AND SOLVERS  (leaves 333..380)


#### P07.C01 Toeplitz and circulant embeddings (exact)  (leaves 333..347, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 333 | `ce6b5d36` | `Rule` | `Toeplitz matrix in the fast-product chapter` | `T[i][j] = t[i - j], first column c = (t[0], ..., t[n-1]) and first row r = (t[0], t[-1], ..., t[-(n-1)]); 2n - 1 parameters` |
| 334 | `a887f783` | `Rule` | `Circulant embedding of a Toeplitz matrix` | `T embeds in the top-left block of the circulant of order 2n - 1 with first column (c_0, ..., c_(n-1), r_(n-1), ..., r_1); then T*v is the first n entries of C*(v, 0, ..., 0) (verified exactly for n = 5)` |
| 335 | `720b85c0` | `Rule` | `Padded embedding` | `the circulant order may be any m >= 2n - 1 (insert m - 2n + 1 arbitrary entries between c and reversed r) so that m is a fast FFT size such as 2**k` |
| 336 | `12ab55be` | `Rule` | `Cost of Toeplitz matrix-vector product` | `two FFTs plus one inverse FFT of size m >= 2n - 1 (the transform of the circulant first column can be reused across products), O(n log n); against n**2 for the dense product` |
| 337 | `76134122` | `Rule` | `Toeplitz as convolution` | `the product of a Toeplitz matrix with a vector is the middle part of the linear convolution of the vector of 2n - 1 diagonal entries with the vector (a middle product)` |
| 338 | `156b5a90` | `Rule` | `Linear convolution as matrix-vector product` | `the full convolution y = T_h x uses the (P+Q-1) x P Toeplitz matrix of h; the valid mode is the Toeplitz matrix with only complete overlaps (Q x P - Q + 1 block rows)` |
| 339 | `9ba8785b` | `Rule` | `Triangular Toeplitz algebra` | `lower triangular Toeplitz n x n matrices form a commutative algebra isomorphic to R[z]/(z**n); products and inverses are truncated power series products and inverses` |
| 340 | `9e336db0` | `Rule` | `Circulant matrix facts` | `C = sum_k c_k*P**k with P the cyclic shift; C is normal; eigenvectors are the Fourier vectors e**(2*pi*i*j*k/N)/sqrt(N); eigenvalues lambda_k = sum_m c_m*e**(-2*pi*i*k*m/N) (verified numerically for N = 8)` |
| 341 | `be9fff14` | `Rule` | `Circulant determinant and inverse: det C` | `product_k lambda_k; C**-1 exists iff all lambda_k != 0 and then it is the circulant with first column IDFT(1/lambda_k)` |
| 342 | `16f737f3` | `Rule` | `Circulant singular values` | `sigma_k = abs(lambda_k) so the 2-norm condition number is max abs(lambda_k)/min abs(lambda_k) (example: first column (4,1,0,0,0,1) has eigenvalues 6,5,3,2,3,5 and condition number 3)` |
| 343 | `5034a9b4` | `Rule` | `Circulant polynomial identity` | `C_a*C_b = C_(a (*) b) and C_a + C_b = C_(a+b), so circulants form the group algebra of Z/N` |
| 344 | `424970d0` | `Rule` | `Skew-circulant (negacyclic) matrices` | `eigenvectors the psi-weighted Fourier vectors with psi = e**(i*pi/N), eigenvalues sum_m c_m*psi**m*e**(-2*pi*i*k*m/N); product by 2 FFTs of length N with chirp weights` |
| 345 | `f3397b87` | `Rule` | `Toeplitz as a sum of circulant and skew-circulant` | `every n x n Toeplitz matrix is T = C + S with C circulant of first column (t_0/2, (t_k + t_(k-n))/2) and S skew-circulant of first column (t_0/2, (t_k - t_(k-n))/2), k = 1..n-1 (verified exactly for n = 4..7), so T*v costs two length-n circulant-type products (about 2 times 3 FFTs of length n) instead of one of length 2n - 1` |
| 346 | `30bf64bb` | `Rule` | `Block Toeplitz with Toeplitz blocks (BTTB)` | `the matrix of 2D linear convolution; embeds in a block circulant with circulant blocks of size (2n1 - 1)(2n2 - 1) and is applied with 2D FFTs (T03)` |
| 347 | `cb462741` | `Rule` | `Toeplitz-plus-Hankel and Toeplitz-block systems` | `the DCT/DST (discrete trigonometric) transforms diagonalise symmetric Toeplitz-plus-Hankel matrices that arise from reflective boundary conditions (T06)` |


#### P07.C02 Hankel and displacement structure  (leaves 348..357, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 348 | `25497c87` | `Rule` | `Hankel matrix in the displacement chapter` | `H[i][j] = h[i + j]; the product H*v is a correlation: H = T*J with J the reversal matrix and T Toeplitz, so H*v costs the same as a Toeplitz product (verified exactly for n = 5)` |
| 349 | `a1386c54` | `Rule` | `Hankel determinants` | `Hankel determinants of moment sequences encode orthogonal polynomials and Pade approximants; the Hilbert matrix 1/(i + j + 1) is Hankel, Cauchy and totally positive with condition number growing like (1 + sqrt(2))**(4n)/sqrt(n) up to a constant (about e**(3.53*n))` |
| 350 | `19a7d6fa` | `Rule` | `Displacement rank (Kailath-Kung-Morf)` | `for the shift matrix Z (ones on the first subdiagonal) a Toeplitz matrix has rank(Z*T - T*Z) <= 2 (verified rank 2 on random 6 x 6 Toeplitz matrices); a matrix with small displacement rank alpha is stored with alpha generator pairs of length n` |
| 351 | `a7334479` | `Rule` | `Cauchy displacement` | `the Cauchy matrix C[i][j] = 1/(x_i - y_j) satisfies D_x*C - C*D_y = ones*ones**T (rank 1; verified exactly); Toeplitz, Hankel, Vandermonde and Cauchy matrices are connected by displacement-preserving transforms (Pan)` |
| 352 | `cadd23c3` | `Rule` | `Transformation of structures` | `Toeplitz matrices are transformed to Cauchy-like matrices by the DFT (scaled), so Toeplitz-like systems can be solved by Cauchy-like algorithms with partial pivoting (Gohberg-Kailath-Olshevsky, GKO algorithm)` |
| 353 | `431d0fc8` | `Rule` | `Generalised Schur algorithm` | `LU factorisation of a matrix with displacement rank alpha in O(alpha*n**2) operations; Levinson-Durbin solves Toeplitz systems in O(n**2)` |
| 354 | `e393303c` | `Rule` | `Levinson-Durbin recursion` | `for a symmetric positive definite Toeplitz system, orders 1..n are solved recursively with reflection coefficients k_m = -(r_m + sum_(j=1..m-1) a_j r_(m-j))/E_(m-1), prediction error E_m = E_(m-1)*(1 - k_m**2), n**2 operations (the autocorrelation method of linear prediction)` |
| 355 | `3cbb0931` | `Rule` | `Superfast Toeplitz solvers` | `O(M(n)*log n) algorithms (Bitmead-Anderson, Brent-Gustavson-Yun, Morf) based on divide and conquer with fast polynomial multiplication; the constants and weak stability make them rarely used below n of order thousands` |
| 356 | `08e7b963` | `Rule` | `Gohberg-Semencul inversion` | `the inverse of a nonsingular Toeplitz matrix with a nonvanishing leading entry of the solution of T*x = e_1 is a difference of products of two pairs of triangular Toeplitz matrices built from the first and last columns of the inverse; applying T**-1 therefore costs four convolutions` |
| 357 | `e73633ed` | `Rule` | `Toeplitz inverse storage` | `T**-1 has displacement rank at most 2, so it is described by two vectors (first and last columns) although it is generally dense and not Toeplitz` |


#### P07.C03 Szego theory and preconditioning  (leaves 358..367, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 358 | `81eae9cc` | `Rule` | `Toeplitz symbol` | `for t in l1 the symbol f(theta) = sum_k t[k]*e**(i*k*theta); the n x n Toeplitz matrices T_n(f) with entries (1/(2*pi))*integral f(theta) e**(-i(j-k)theta) dtheta have spectra contained in [ess inf f, ess sup f] for real f` |
| 359 | `eed01aa3` | `Rule` | `Szego first limit theorem: for continuous F, (1/n)*sum_j F(lambda_j(T_n(f)))` | `(1/(2*pi))*integral(0..2*pi) F(f(theta)) dtheta as n -> infinity for real f in L**infinity (eigenvalue distribution equals the distribution of f)` |
| 360 | `8b07509e` | `Rule` | `Szego determinant theorem: if f > 0 and log f in L1 then det(T_n(f))**(1/n)` | `exp((1/(2*pi))*integral log f(theta) dtheta) (geometric mean of the symbol)` |
| 361 | `0839f8f2` | `Rule` | `Strong Szego theorem: det T_n(f)/G(f)**n` | `exp(sum_(k>=1) k*(log f)_k*(log f)_(-k)) for smooth positive f with G the geometric mean (statement level)` |
| 362 | `cbe5c97c` | `Rule` | `Grenander-Szego` | `for f in the Wiener class the singular values and eigenvalues of T_n(f) and the circulant with the same first column are asymptotically equivalent` |
| 363 | `797bbe17` | `Rule` | `Condition number of Toeplitz sections` | `for real f with min f > 0 the condition number of T_n(f) is at most max f/min f uniformly in n; for f(theta) = 2 - 2*cos(theta) (tridiagonal matrix with 2 on the diagonal and -1 off it) the condition number is (2 - 2cos(n*pi/(n+1)))/(2 - 2cos(pi/(n+1))) ~ 4*(n + 1)**2/pi**2 (n = 12: 67.83 versus 68.49 asymptotic; eigenvalues 2 - 2cos(k*pi/(n+1)) verified)` |
| 364 | `5745759e` | `Rule` | `Strang circulant preconditioner` | `the circulant whose first column copies the central band of T (c_k = t_k for k <= n/2 and c_k = t_(k-n) otherwise); eigenvalues of C**-1*T cluster at 1 for positive symbols in the Wiener class so CG converges in a number of steps independent of n` |
| 365 | `f2ed3cb7` | `Rule` | `T. Chan optimal circulant preconditioner` | `the circulant minimising \|\|C - T\|\|_F has first column c_k = ((n - k)*t_k + k*t_(k-n))/n (average along each cyclic diagonal)` |
| 366 | `638bc28d` | `Rule` | `Preconditioned conjugate gradients for Toeplitz systems` | `each CG step costs one Toeplitz matrix-vector product (FFT) and one circulant solve (FFT), O(n log n) per iteration with a mesh-independent iteration count for well-conditioned symbols` |
| 367 | `d44efd4c` | `Rule` | `Multilevel and block extensions` | `BTTB systems are preconditioned by block-circulant-circulant-block matrices with 2D FFT application (statement level)` |


#### P07.C04 Vandermonde, Cauchy and related fast products  (leaves 368..380, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 368 | `b1ebe489` | `Rule` | `Vandermonde matrix-vector product V*a (multipoint evaluation)` | `evaluate a polynomial of degree < n at n points x_j; V*a = (A(x_0), ..., A(x_(n-1))); the subproduct tree gives O(M(n)*log n) operations` |
| 369 | `8add6cfc` | `Rule` | `Subproduct-tree algorithm` | `build the tree of products prod (x - x_j), reduce A modulo the tree nodes from the top down (remainder tree); each level costs O(M(n)) so the total is O(M(n)*log n)` |
| 370 | `3896c152` | `Rule` | `Vandermonde system solving (interpolation)` | `compute the master polynomial prod (x - x_j) and its derivative values by multipoint evaluation, then sum A_j/(x - x_j) weighted by y_j/m'(x_j) with the tree; O(M(n)*log n)` |
| 371 | `f0016202` | `Rule` | `Transposed Vandermonde product V**T*b` | `transposition of the evaluation algorithm, same complexity (power sums sum_j b_j*x_j**k, k = 0..n-1)` |
| 372 | `329c9994` | `Rule` | `Vandermonde with geometric nodes x_j = z**j` | `V*a is a chirp transform; with j*k = C(j+k,2) - C(j,2) - C(k,2) one has y_j = z**(-C(j,2)) * sum_k (a_k*z**(-C(k,2))) * z**(C(j+k,2)), a correlation computable by FFT convolution (verified exactly with z = 3/2, n = 6)` |
| 373 | `81fb1e52` | `Rule` | `Vandermonde at roots of unity` | `V = DFT matrix F_N, unitary up to the factor sqrt(N) (condition number 1 for the normalised matrix); Vandermonde matrices on real nodes are exponentially ill conditioned in n (Gautschi)` |
| 374 | `d04657a7` | `Rule` | `Bluestein as chirp Vandermonde` | `the DFT of arbitrary length N is the Vandermonde product at x_j = e**(-2*pi*i*j/N) via the same chirp identity (T02)` |
| 375 | `51d0ff2c` | `Rule` | `Cauchy matrix-vector product` | `C*v with C[i][j] = 1/(x_i - y_j) evaluates the rational function sum_j v_j/(x - y_j) at the x_i, computable in O(M(n)*log n) by combining a subproduct tree with fast division` |
| 376 | `f919abd4` | `Rule` | `Cauchy-like and generalized Cauchy products` | `displacement rank alpha costs alpha times as much; the fast multipole method gives an approximate O(n log(1/eps)) Cauchy product (fallback part)` |
| 377 | `5f5ffdff` | `Rule` | `Lagrange interpolation structure` | `the barycentric weights w_j = 1/prod_(k != j)(x_j - x_k) and the Cauchy-matrix identity relate the evaluation of the interpolating polynomial to a Cauchy matrix-vector product` |
| 378 | `f8408cc0` | `Rule` | `Generalised Vandermonde (Chebyshev, orthogonal polynomial bases)` | `evaluation and interpolation in an orthogonal polynomial basis cost O(M(n)*log n) with basis-conversion algorithms (Bostan-Salvy-Schost); on Chebyshev nodes they reduce to a DCT` |
| 379 | `a2af30f7` | `Rule` | `Companion and Frobenius matrices` | `multiplication by z in R[z]/m(z); powers of the companion matrix applied to vectors are polynomial multiplications modulo m(z)` |
| 380 | `5824bf95` | `Rule` | `Total positivity` | `Vandermonde matrices with 0 < x_0 < ... < x_(n-1) and Cauchy matrices 1/(x_i + y_j) with 0 < x_0 < ... < x_(n-1), 0 < y_0 < ... < y_(n-1) are totally positive and admit accurate bidiagonal decompositions (Koev-Demmel); statement level` |


### Part P08 — CORRELATION, AUTOCORRELATION, SPECTRA AND SEQUENCE FAMILIES  (leaves 381..434)


#### P08.C01 Definitions and the cross-correlation theorem  (leaves 381..409, 29 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 381 | `3ea7eb4b` | `Rule` | `Deterministic cross-correlation: r_xy[m]` | `sum_n conj(x[n])*y[n + m] over all n (finite sums for finite sequences); for real data drop the conjugate; r_xy[m] = conj(r_yx[-m])` |
| 382 | `6373ad13` | `Rule` | `Correlation as convolution` | `r_xy = (x_rev conj) * y with x_rev[n] = conj(x[-n]); so any convolution routine computes correlations after flipping and conjugating one input` |
| 383 | `010b4c22` | `Rule` | `Autocorrelation: r_xx[m]` | `sum_n conj(x[n])*x[n + m]; Hermitian symmetry r_xx[-m] = conj(r_xx[m]); real data give an even sequence` |
| 384 | `e06e046e` | `Rule` | `Maximum at lag zero` | `abs(r_xx[m]) <= r_xx[0] = \|\|x\|\|_2**2 for all m (Cauchy-Schwarz)` |
| 385 | `7bbd4494` | `Rule` | `Autocorrelation sum rule: for a finite real sequence sum_(m=-(n-1)..n-1) r_xx[m]` | `(sum_k x[k])**2 (value of X(z)*X(1/z) at z = 1; verified for random length 9)` |
| 386 | `98e6a007` | `Rule` | `Aperiodic autocorrelation as polynomial product: sum_m r_xx[m]*z**m` | `X(z)*X(1/z) (real coefficients); on the unit circle it equals abs(X(e**(i*w)))**2, a nonnegative trigonometric polynomial` |
| 387 | `914b5d0f` | `Rule` | `Fejer-Riesz theorem` | `a trigonometric polynomial sum_(m=-n..n) c_m*e**(i*m*w) that is nonnegative on the circle equals abs(P(e**(i*w)))**2 for a polynomial P of degree n; hence every nonnegative autocorrelation-type spectrum has a spectral factor (spectral factorisation, minimum-phase choice)` |
| 388 | `490e4a5b` | `Rule` | `Positive semidefiniteness` | `the Toeplitz matrix [r_xx[j - k]] is positive semidefinite; a sequence is an autocorrelation iff its Toeplitz matrices are positive semidefinite for all sizes (Herglotz/Bochner)` |
| 389 | `e46f538c` | `Rule` | `Circular cross-correlation: r_xy[m]` | `sum_(n=0..N-1) conj(x[n])*y[(n + m) mod N]` |
| 390 | `69425371` | `Rule` | `Cross-correlation theorem (DFT): DFT(r_xy)[k]` | `conj(X[k])*Y[k] for the circular correlation with the DFT convention X[k] = sum x[n] e**(-2*pi*i*k*n/N) (verified numerically for N = 8 complex data)` |
| 391 | `fa76adb6` | `Rule` | `Autocorrelation theorem (DFT): DFT(r_xx)[k]` | `abs(X[k])**2, so the circular autocorrelation is IDFT(abs(X)**2) and is real and even for real x` |
| 392 | `896c3ff7` | `Rule` | `Linear correlation by FFT` | `zero-pad both sequences to a length N >= P + Q - 1 (lags from -(P-1) to Q-1 are alias-free), take three transforms; for a single sequence autocorrelation N >= 2P - 1 and two transforms suffice` |
| 393 | `61bca1f1` | `Rule` | `Lag layout` | `the result of IFFT(conj(X)*Y) stores lag m at index m mod N, negative lags in the upper half (fftshift reorders)` |
| 394 | `d04aecbc` | `Rule` | `Normalisations` | `unbiased estimator r[m]/(N - abs(m)); biased estimator r[m]/N (guaranteed positive semidefinite); coefficient (correlation) normalisation r[m]/r[0]; normalised cross-correlation r_xy[m]/sqrt(r_xx[0]*r_yy[0]) in [-1, 1]` |
| 395 | `ed553910` | `Rule` | `Biased versus unbiased` | `the biased estimator has bias -abs(m)/N times the true value but lower variance and a valid (positive semidefinite) spectrum; the unbiased one can give negative spectral estimates` |
| 396 | `06ce1f8b` | `Rule` | `Local normalised cross-correlation (template matching)` | `requires running sums of x and x**2 (integral images) in addition to one FFT correlation per template; formula r[u] = (sum (f - mean_f)(t - mean_t))/sqrt(sum (f - mean_f)**2 * sum (t - mean_t)**2) over the window` |
| 397 | `6785a36c` | `Rule` | `Phase correlation` | `with R = X*conj(Y)/abs(X*conj(Y)) the inverse transform is a delta at the shift for a circular shift between two signals (exact for pure circular shift, Kuglin-Hines method)` |
| 398 | `7019cb11` | `Rule` | `Matched filter` | `the filter h[n] = conj(s[N0 - 1 - n]) maximises the peak signal-to-noise ratio at time N0 - 1 in white noise; its output is the autocorrelation of s and the peak value is the energy \|\|s\|\|_2**2` |
| 399 | `48d8371d` | `Rule` | `Matched-filter SNR` | `with white noise of variance sigma**2 per sample the peak output SNR is \|\|s\|\|_2**2/sigma**2 (power) for real signals, independent of the waveform shape` |
| 400 | `996d2408` | `Rule` | `Pulse compression` | `correlating with a transmitted code of length N turns a long low-power waveform into a peak of height N and sidelobes given by the aperiodic autocorrelation (processing gain N)` |
| 401 | `69b15499` | `Rule` | `Time-delay estimation` | `the maximiser of the cross-correlation of two noisy copies estimates their delay; generalised cross-correlation (GCC-PHAT) whitens the cross-spectrum by its magnitude before the inverse transform (statement level)` |
| 402 | `a6d805cd` | `Rule` | `Correlation matrix of a stationary sequence` | `Toeplitz [r[j - k]]; its Cholesky factors and Levinson recursion give the linear prediction (autoregressive) models (Yule-Walker equations)` |
| 403 | `22e335b8` | `Rule` | `Yule-Walker equations` | `for an AR(p) process with coefficients a_1..a_p the autocorrelations satisfy r[m] = sum_(j=1..p) a_j*r[m - j] for m >= 1 and r[0] = sum a_j r[j] + sigma**2` |
| 404 | `b3b41a63` | `Rule` | `Autocorrelation of standard processes` | `white noise r[m] = sigma**2*delta[m]; MA(q) has r[m] = 0 for abs(m) > q; AR(1) with coefficient a has r[m] = sigma**2*a**abs(m)/(1 - a**2)` |
| 405 | `f8026ae1` | `Rule` | `Sample autocorrelation bounds` | `for white noise the sample autocorrelations at nonzero lags are asymptotically normal with variance 1/N (Bartlett), giving the usual 1.96/sqrt(N) bands` |
| 406 | `224c9753` | `Rule` | `Wiener-Khinchin theorem (discrete time): for a wide-sense stationary sequence the power spectral density is S(w)` | `sum_k r[k]*e**(-i*w*k), the DTFT of the autocorrelation, and r[k] -> (1/(2*pi))*integral(-pi..pi) S(w)*e**(i*w*k) dw` |
| 407 | `4ae821c9` | `Rule` | `Periodogram: I(w)` | `(1/N)*abs(sum_(n=0..N-1) x[n]*e**(-i*w*n))**2 equals the DTFT of the biased autocorrelation estimate sum_m r_hat[m] e**(-i*w*m) (exact identity); its expectation is the Bartlett-window smoothing of S` |
| 408 | `6f3bcb13` | `Rule` | `Blackman-Tukey estimator` | `the DTFT of a windowed biased autocorrelation estimate (lag window w[m]) with window length M << N; variance reduction by a factor of about N/M at the price of resolution 1/M` |
| 409 | `43e9e4dd` | `Rule` | `Cross-spectrum` | `S_xy(w) = sum_m r_xy[m] e**(-i*w*m) and the coherence abs(S_xy)**2/(S_xx*S_yy) lies in [0, 1] (statement-level)` |


#### P08.C02 Sequences with controlled correlation  (leaves 410..434, 25 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 410 | `6226ca6a` | `Rule` | `Barker sequences` | `binary (+-1) sequences of length N with aperiodic autocorrelation abs(r[m]) <= 1 for all m != 0; the known ones have lengths 2, 3, 4, 5, 7, 11, 13 (nine sequences up to negation and reversal, two of length 2 and two of length 4); exhaustive search over all binary sequences of length 2..22 finds exactly these nine classes and none else` |
| 411 | `ff11ec50` | `Rule` | `Barker 13` | `(1,1,1,1,1,-1,-1,1,1,-1,1,-1,1) with sidelobes 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1 for m = 1..12 (peak 13, sidelobe ratio 13 to 1)` |
| 412 | `0111ef76` | `Rule` | `Barker 11` | `(1,1,1,-1,-1,-1,1,-1,-1,1,-1) with sidelobes 0, -1, 0, -1, 0, -1, 0, -1, 0, -1; Barker 7: (1,1,1,-1,-1,1,-1); Barker 5: (1,1,1,-1,1); Barker 4: (1,1,-1,1) and (1,1,1,-1); Barker 3: (1,1,-1); Barker 2: (1,-1) and (1,1)` |
| 413 | `081e197a` | `Rule` | `Barker non-existence` | `no Barker sequence of odd length greater than 13 exists (Turyn-Storer 1961); no further sequence of any length is known (Barker conjecture), so the list above is believed complete` |
| 414 | `ab2a09d5` | `Rule` | `Merit factor` | `F = N**2/(2*sum_(m=1..N-1) r[m]**2); Barker 13 has sum of squared sidelobes 6 and F = 169/12 = 14.08; Barker 11 has F = 12.10; Barker 7 has F = 8.17 (computed)` |
| 415 | `fa06d6cf` | `Rule` | `Merit factor of long binary sequences` | `the best known asymptotic merit factors are about 6.34 for explicit constructions (Jedwab-Katz-Schmidt) and Golay conjectured an upper limit near 12.32 (statement from literature)` |
| 416 | `e064570f` | `Rule` | `Golay complementary pair` | `binary sequences a, b of equal length N whose aperiodic autocorrelations sum to zero at all nonzero lags (r_aa[m] + r_bb[m] = 0 for m != 0, 2N at m = 0)` |
| 417 | `d74b65cc` | `Rule` | `Golay doubling construction` | `from a pair (a, b) of length N the pair (a\|b, a\|-b) of length 2N is a Golay pair (\| denotes concatenation); starting from (1),(1) this gives lengths 2**k, verified for length 32` |
| 418 | `9a4501e4` | `Rule` | `Golay lengths` | `known lengths are of the form 2**a*10**b*26**c; a Golay length N > 1 must be even, a sum of two squares and has no prime factor congruent to 3 mod 4 (Golay; Eliahou-Kervaire-Saffari)` |
| 419 | `b06d599e` | `Rule` | `Golay spectral property` | `abs(A(w))**2 + abs(B(w))**2 = 2N for all w; hence each member has peak-to-mean envelope power ratio at most 2 (Davis-Jedwab observation for Golay-based OFDM codes)` |
| 420 | `3f7abbbb` | `Rule` | `Rudin-Shapiro polynomials` | `P_(k+1) = P_k + z**(2**k)*Q_k and Q_(k+1) = P_k - z**(2**k)*Q_k with P_0 = Q_0 = 1 satisfy abs(P_k)**2 + abs(Q_k)**2 = 2**(k+1) on the unit circle, hence abs(P_k) <= sqrt(2**(k+1)) (flat sup-norm for +-1 coefficients of length 2**k)` |
| 421 | `a26a5f00` | `Rule` | `Maximal-length sequences (m-sequences)` | `sequences of period 2**n - 1 from a primitive polynomial LFSR; periodic autocorrelation is N = 2**n - 1 at lag 0 and -1 at all other lags (verified for n = 3..7 by explicit LFSR enumeration)` |
| 422 | `3ddb81c2` | `Rule` | `m-sequence counts` | `the number of distinct m-sequences (primitive polynomials) of degree n over GF(2) is phi(2**n - 1)/n: n = 3: 2, n = 4: 2, n = 5: 6, n = 6: 6, n = 7: 18 (verified n = 3..6 by LFSR period search)` |
| 423 | `fe4e3f3a` | `Rule` | `m-sequence balance` | `an m-sequence of degree n has 2**(n-1) ones and 2**(n-1) - 1 zeros; the run-length distribution and shift-and-add property (the sum of a sequence and a shift is another shift) hold` |
| 424 | `c12f661b` | `Rule` | `Gold codes` | `for a preferred pair of m-sequences of degree n (n not 0 mod 4) the cross-correlation takes only the three values -1, -t(n), t(n) - 2 with t(n) = 1 + 2**((n+1)/2) for odd n and 1 + 2**((n+2)/2) for even n; verified for n = 5 with the pair x**5+x**2+1 and x**5+x**4+x**3+x**2+1 (values -9, -1, 7, t = 9)` |
| 425 | `80885992` | `Rule` | `Gold family size` | `the set {u, v, u + shift_k(v)} has 2**n + 1 sequences of period 2**n - 1 with maximum cross-correlation magnitude t(n) (about sqrt(2*N) for odd n)` |
| 426 | `dd3cd3b4` | `Rule` | `Welch bound` | `for M sequences of length N with unit-modulus entries the maximum nontrivial correlation magnitude C_max satisfies C_max**2 >= N**2*(M - 1)/(N*M - 1) (hence about sqrt(N) for large M)` |
| 427 | `2a5f27f3` | `Rule` | `Kasami sequences` | `small and large sets for even n with maximum correlation 2**(n/2) + 1 (small set) meeting the Welch bound; statement from the literature` |
| 428 | `e1e1148b` | `Rule` | `Legendre (quadratic residue) sequences` | `for a prime p set s[n] = Legendre symbol (n/p) (s[0] = 1); for p = 3 mod 4 the periodic autocorrelation is -1 off the peak (a Paley difference set), verified for p = 7, 11, 19, 23; for p = 1 mod 4 it takes the values 1 and -3 (verified for p = 5, 13, 17)` |
| 429 | `001b59e0` | `Rule` | `Zadoff-Chu sequences` | `x_u[n] = exp(-i*pi*u*n*(n + c)/N), c = N mod 2, gcd(u, N) = 1 give constant amplitude and ideal (zero off-peak) periodic autocorrelation; verified for N = 13 (u = 1, 5), N = 15 (u = 2) and N = 7 (u = 3) (CAZAC property)` |
| 430 | `8c6eeb57` | `Rule` | `Frank and Chu polyphase codes` | `constant-amplitude polyphase sequences with zero periodic autocorrelation sidelobes (Frank length M**2, Chu any length); the Zadoff-Chu form is the Chu sequence` |
| 431 | `b4e432d2` | `Rule` | `Ideal periodic autocorrelation equals flat DFT magnitude` | `a sequence has zero periodic autocorrelation off the peak iff abs(DFT)**2 is constant (consequence of the autocorrelation theorem)` |
| 432 | `14732bbe` | `Rule` | `Aperiodic versus periodic` | `a sequence with ideal periodic autocorrelation generally has nonzero aperiodic sidelobes; Barker sequences are the aperiodic analogue of perfect sequences for binary alphabets` |
| 433 | `0bd22cba` | `Rule` | `Peak sidelobe level and integrated sidelobe level` | `PSL = max over m != 0 of abs(r[m]), ISL = sum over m != 0 of r[m]**2; Barker 13 has PSL 1, ISL 12 (counting both signs of lag)` |
| 434 | `ea4558f8` | `Rule` | `Autocorrelation and ambiguity` | `the ambiguity function of a pulse train generalises the autocorrelation to Doppler shifts; at zero Doppler it equals the autocorrelation (statement level)` |


### Part P09 — DECONVOLUTION, INVERSE FILTERING AND CONDITIONING OF CONVOLUTION OPERATORS  (leaves 435..482)


#### P09.C01 Exact deconvolution and inverse filters  (leaves 435..445, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 435 | `b9a3dc23` | `Rule` | `Deconvolution problem` | `given y = h * x (+ noise) and h, recover x; for finite sequences y = T_h x with T_h the (P+Q-1) x P Toeplitz matrix, full column rank whenever h != 0` |
| 436 | `0b36bc4d` | `Rule` | `Exact polynomial deconvolution` | `if h[0] != 0 the first P outputs of x satisfy the recursion x[n] = (y[n] - sum_(j=1..min(n,Q-1)) h[j]*x[n-j])/h[0], exact for y = h * x (verified with Fractions on random data; O(P*Q) operations)` |
| 437 | `bc2e3a8d` | `Rule` | `Polynomial division view` | `x = y/h is exact division of the polynomials Y(z) and H(z); the remainder vanishes iff y lies in the range of T_h (consistent data)` |
| 438 | `0a4d48d4` | `Rule` | `Recursive deconvolution instability` | `if H(z) has a zero inside the unit disc then 1/H has coefficients growing like abs(root)**(-n) and perturbations are amplified geometrically; example h = (1, 2): a perturbation 1e-6 of y[0] becomes 2**14*1e-6 = 0.016384 at n = 14 (verified exactly)` |
| 439 | `89922583` | `Rule` | `Stable inverse condition` | `1/H(z) has absolutely summable coefficients iff H has no zero in the closed unit disc (minimum-phase FIR); otherwise use the anticausal inverse for zeros outside the disc (two-sided stable inverse exists iff H has no zero on the unit circle)` |
| 440 | `f83df26b` | `Rule` | `Wiener lemma` | `if h is absolutely summable and H(e**(i*w)) != 0 for all w then the convolution inverse of h is also absolutely summable (invertibility in the Wiener algebra of absolutely convergent Fourier series)` |
| 441 | `54de25ce` | `Rule` | `Circular inverse filter` | `for the circular convolution y = x (*) h the inverse is X[k] = Y[k]/H[k], exact iff H[k] != 0 for all k; if some H[k] = 0 the circulant is singular and x is determined only up to the corresponding Fourier modes` |
| 442 | `208e68cf` | `Rule` | `Singularity examples (verified by DFT of the first column for N = 2..24)` | `a box filter of length L has a singular circulant iff gcd(N, L) > 1; the first difference (1, -1) is always singular (H[0] = 0); the 2-point average (1/2, 1/2) is singular exactly when N is even (H[N/2] = 0)` |
| 443 | `274c16c0` | `Rule` | `Inverse of a circulant` | `C**-1 is the circulant with first column IDFT(1/H[k]); its entries are the periodised coefficients of 1/H(z) (aliasing of the infinite inverse)` |
| 444 | `024dd2b7` | `Rule` | `Zero-padded (linear) deconvolution` | `with y = h * x of full length the circular inverse filter on N >= P + Q - 1 points returns x exactly when no H[k] vanishes` |
| 445 | `db05a5d7` | `Rule` | `Deconvolution by Toeplitz solve` | `normal equations T**T*T x = T**T y with a symmetric positive definite Toeplitz matrix of size P solved by Levinson-Durbin (O(P**2)) or by preconditioned CG with circulant preconditioners and FFT products (O(P log P) per iteration)` |


#### P09.C02 Conditioning of convolution operators  (leaves 446..454, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 446 | `d0e72b38` | `Rule` | `Singular value bounds for linear convolution` | `for the full (P+Q-1) x P matrix T_h, min_w abs(H(e**(i*w))) <= sigma_min(T_h) and sigma_max(T_h) <= max_w abs(H(e**(i*w))) (Parseval); verified for h = (1, 0.8, 0.3): sigma_min 0.518, 0.490, 0.482 and sigma_max 1.971, 2.071, 2.092 for P = 5, 12, 25 against min abs(H) = 0.478 and max abs(H) = 2.100` |
| 447 | `af2c6b70` | `Rule` | `Condition number bound: cond_2(T_h) <= max abs(H)/min abs(H) for every P, and equality is approached as P` | `infinity; for the circulant of size N the condition number equals max abs(H[k])/min abs(H[k]) exactly` |
| 448 | `47ad578f` | `Rule` | `Singular values of circulants` | `sigma_k = abs(H[k]) (circulants are normal, eigenvalues H[k]), so conditioning is read off the DFT of the filter` |
| 449 | `bad063fd` | `Rule` | `Error propagation` | `if y has error e then the deconvolved x has error bounded by \|\|e\|\|/sigma_min(T_h) (and for the circular inverse filter by \|\|e\|\|/min abs(H[k]))` |
| 450 | `8bebade8` | `Rule` | `Noise gain of the inverse filter` | `for white noise of variance sigma**2 the output variance of X[k] = Y[k]/H[k] is sigma**2*(1/N)*sum_k 1/abs(H[k])**2 per sample (Parseval; predicted 1.344 versus measured 1.348 for h = (1, 0.5) at N = 8 over 20000 trials)` |
| 451 | `b4d215c0` | `Rule` | `Toeplitz tridiagonal example` | `the matrix with 2 on the diagonal and -1 off it has eigenvalues 2 - 2*cos(k*pi/(n+1)) and condition number (1 - cos(n*pi/(n+1)))/(1 - cos(pi/(n+1))) ~ 4*(n+1)**2/pi**2 (second-difference operator; ill conditioning is polynomial, not exponential)` |
| 452 | `b8dca9d8` | `Rule` | `Gaussian blur conditioning` | `a sampled Gaussian kernel with variance s**2 has a DFT with magnitude about exp(-s**2*w**2/2), so the smallest DFT value over the band up to w = pi is about exp(-s**2*pi**2/2) and the condition number grows like exp(s**2*pi**2/2) (statement from the continuous Gaussian; exponential ill-posedness)` |
| 453 | `5e2a66b8` | `Rule` | `Discrete Picard condition` | `for a convolution operator with singular values sigma_k and data coefficients c_k = u_k**T y, a stable regularised solution needs the c_k to decay faster than sigma_k on average (Hansen); this is the practical test that the problem is solvable by regularisation` |
| 454 | `b3437701` | `Rule` | `Singular-value expansion of the circular problem` | `x = sum_k (c_k/sigma_k) v_k with c_k from the DFT; every regularisation replaces 1/sigma_k by a filter factor phi_k/sigma_k` |


#### P09.C03 Regularised and statistical deconvolution (circular, frequency domain)  (leaves 455..468, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 455 | `5ec49e70` | `Rule` | `Tikhonov deconvolution` | `the minimiser of \|\|y - C x\|\|**2 + lambda*\|\|x\|\|**2 is X[k] = conj(H[k])*Y[k]/(abs(H[k])**2 + lambda) (verified against the normal equations (C**T C + lambda I) x = C**T y for a random circulant, lambda = 0.3)` |
| 456 | `28f38631` | `Rule` | `Filter factors` | `Tikhonov phi_k = abs(H)**2/(abs(H)**2 + lambda); truncated SVD/spectral cutoff phi_k = 1 for abs(H[k]) >= tau and 0 otherwise; Landweber after t steps phi_k = 1 - (1 - tau*abs(H)**2)**t` |
| 457 | `a9225334` | `Rule` | `Wiener deconvolution` | `G[k] = conj(H[k])*S_xx[k]/(abs(H[k])**2*S_xx[k] + S_nn[k]) = (1/H[k])*abs(H[k])**2/(abs(H[k])**2 + 1/SNR[k]) minimises the mean square error for uncorrelated stationary signal and noise; zero noise gives the inverse filter, zero signal gives zero` |
| 458 | `8eeb65ab` | `Rule` | `Wiener mean square error` | `per frequency S_xx*S_nn/(abs(H)**2*S_xx + S_nn); the total MSE is the mean over k and is never larger than that of Tikhonov filtering with any real lambda` |
| 459 | `38fd30eb` | `Rule` | `Wiener versus Tikhonov` | `Wiener equals Tikhonov with lambda = S_nn/S_xx when the ratio is constant over frequency (white signal and noise)` |
| 460 | `c45955de` | `Rule` | `Constrained least squares (CLS) deconvolution` | `G[k] = conj(H[k])/(abs(H[k])**2 + gamma*abs(P[k])**2) with P the DFT of a Laplacian (smoothness) kernel, gamma set so that \|\|y - Hx\|\|**2 = \|\|noise\|\|**2 (discrepancy principle)` |
| 461 | `58f1b889` | `Rule` | `Discrepancy principle: choose the regularisation parameter such that the residual norm equals the expected noise norm (delta*sqrt(N) for white noise of standard deviation delta); resulting estimates converge as delta` | `0 for the Landweber, Tikhonov and TSVD families` |
| 462 | `f13047a9` | `Rule` | `Generalised cross validation for circular Tikhonov` | `GCV(lambda) = (1/N)*sum_k (lambda/(abs(H[k])**2 + lambda))**2*abs(Y[k])**2 divided by ((1/N)*sum_k lambda/(abs(H[k])**2 + lambda))**2 (up to normalisation), minimised over lambda; costs one DFT of y and one of h for all lambda` |
| 463 | `4717b090` | `Rule` | `L-curve criterion` | `the corner of the curve (log residual norm, log solution norm) over lambda picks a balance point (heuristic; Hansen)` |
| 464 | `7b703484` | `Rule` | `Landweber iteration` | `x_(k+1) = x_k + tau*T**T*(y - T*x_k) converges to the pseudoinverse solution for 0 < tau < 2/sigma_max**2 and acts as the filter 1 - (1 - tau*sigma**2)**k (verified in the Fourier domain for 7 steps, tau = 1/max abs(H)**2); each step costs two convolutions` |
| 465 | `eb5e30f5` | `Rule` | `CGLS and semi-convergence` | `conjugate gradients on the normal equations (CGLS) gives faster iteration than Landweber with the same two convolutions per step; semi-convergence (early stopping) acts as regularisation` |
| 466 | `3bebb166` | `Rule` | `Van Cittert iteration` | `x_(k+1) = x_k + (y - h * x_k) (Landweber for symmetric h with tau = 1); converges iff 0 < H(w) < 2 for all frequencies` |
| 467 | `4d1d1951` | `Rule` | `Total variation and sparsity regularisation` | `minimise \|\|y - h * x\|\|**2 + lambda*TV(x) or lambda*\|\|x\|\|_1; solved by FISTA, ADMM or primal-dual iterations whose steps are convolutions and proximal maps (statement level)` |
| 468 | `bd972053` | `Rule` | `Gerchberg-Papoulis and constrained extrapolation` | `alternating projections between known time support and known spectrum; a convolution/deconvolution pair per iteration (statement level)` |


#### P09.C04 Richardson-Lucy and blind deconvolution  (leaves 469..477, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 469 | `b2ddd573` | `Rule` | `Richardson-Lucy iteration (Poisson noise, nonnegative data, PSF p normalised to sum 1)` | `x_(k+1) = x_k * ( (y / (p (*) x_k)) correlated with p ), with products and quotients pointwise; each step costs two convolutions (one with p, one with the flipped p)` |
| 470 | `d57f322d` | `Rule` | `Richardson-Lucy invariants` | `the iteration keeps x_k >= 0 and preserves the total flux sum(x_k) = sum(y) for a normalised PSF with periodic boundary (verified over 200 iterations); it is the expectation-maximisation algorithm for the Poisson likelihood` |
| 471 | `375a8a87` | `Rule` | `Richardson-Lucy behaviour` | `iterates increase the Poisson likelihood monotonically; for noisy data they amplify noise as the iteration count grows, so the stopping index or a regulariser (damping, total variation RL) is needed; isolated point sources converge slowly (statement from the literature)` |
| 472 | `04f82218` | `Rule` | `Blind deconvolution ambiguity` | `for 1D finite sequences y = h * x, any splitting of the zeros of Y(z) between X(z) and H(z) reproduces y, so the factorisation is unique only up to scale, shift and the assignment of the zeros; a generic bivariate polynomial is irreducible, so a generic 2D convolution has only the trivial factorisations, which is why 2D blind deconvolution is better posed` |
| 473 | `41c6dfe3` | `Rule` | `Blind deconvolution scalings: x` | `c*x and h -> h/c and joint shifts x[n - m], h[n + m] are always ambiguities; additional constraints (nonnegativity, finite support, sparsity of gradients, known PSF family) resolve them` |
| 474 | `b20b8a44` | `Rule` | `Alternating-minimisation blind deconvolution` | `alternate a deconvolution step for x with h fixed and a kernel estimation step with x fixed, with normalisation sum h = 1 and h >= 0 (statement level; no convergence guarantee to the true pair)` |
| 475 | `0c094844` | `Rule` | `Ayers-Dainty iterative blind deconvolution` | `alternate projections in the Fourier domain with Wiener-type updates of X and H under support and positivity constraints (statement level)` |
| 476 | `143c733a` | `Rule` | `Homomorphic (cepstral) deconvolution` | `the complex cepstrum of y = h * x is the sum of the cepstra, so separable parts are removed by liftering when cepstral supports differ (requires phase unwrapping; statement level)` |
| 477 | `5bfe7070` | `Rule` | `Blind deconvolution lower bound principle` | `for N-length x and Q-length h the data have N + Q - 1 numbers against N + Q unknowns up to scale, so the problem is determined only with structure or sparsity (counting argument)` |


#### P09.C05 Boundary conditions for finite deconvolution  (leaves 478..482, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 478 | `80bcbef2` | `Rule` | `Periodic boundary` | `the blurring matrix is circulant, diagonalised by the DFT; inverse by pointwise division (fast, but the periodic assumption causes ringing at borders)` |
| 479 | `59e49f7a` | `Rule` | `Zero (Dirichlet) boundary` | `the matrix is Toeplitz (the true linear convolution restricted to the field of view); fast products by circulant embedding, solves by PCG` |
| 480 | `66770e2f` | `Rule` | `Reflective (Neumann) boundary` | `for a symmetric PSF the matrix is Toeplitz-plus-Hankel and is diagonalised by the DCT-II (T06); inverse costs two DCTs and a pointwise division` |
| 481 | `efed1cfb` | `Rule` | `Anti-reflective boundary` | `reflection about the boundary value with slope continuity gives a structured matrix diagonalised by the antireflective transform (Serra Capizzano); fewer border artefacts for smooth images (statement level)` |
| 482 | `77b8673c` | `Rule` | `Edge tapering and padding` | `padding to N >= P + Q - 1 with the true values unknown makes the problem a linear deconvolution with unknowns outside the frame; boundary artefacts are the dominant error for small images` |


### Part P10 — TWO-DIMENSIONAL AND N-DIMENSIONAL CONVOLUTION  (leaves 483..512)


#### P10.C01 Definitions, sizes and separability  (leaves 483..493, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 483 | `6c19d75e` | `Rule` | `2D linear convolution: (x * h)[n1,n2]` | `sum_(k1,k2) x[k1,k2]*h[n1-k1, n2-k2]; sizes (P1+Q1-1) x (P2+Q2-1); direct cost P1*P2*Q1*Q2 multiplications` |
| 484 | `763e1964` | `Rule` | `nD linear convolution` | `same with n indices; output size prod_i (P_i + Q_i - 1); the polynomial view is multiplication of polynomials in n variables (Kronecker substitution reduces it to 1D, see above)` |
| 485 | `d6b39c08` | `Rule` | `2D circular convolution` | `indices modulo (N1, N2); the ring R[z1,z2]/(z1**N1 - 1, z2**N2 - 1); matrix block circulant with circulant blocks (BCCB); diagonalised by the 2D DFT (T03)` |
| 486 | `0bc65265` | `Rule` | `Separable kernel` | `h[n1,n2] = u[n1]*v[n2] gives x * h = columns convolved with u after rows convolved with v (verified exactly on 5 x 6 data with 3 x 4 kernel); direct cost P1*P2*(Q1 + Q2) instead of P1*P2*Q1*Q2` |
| 487 | `3fcc081e` | `Rule` | `Rank-one test` | `a kernel is separable iff its matrix has rank 1; an arbitrary kernel is a sum of r separable terms where r = rank (SVD expansion K = sum_i sigma_i*u_i*v_i**T), costing r*(Q1 + Q2) per pixel` |
| 488 | `6592cfbf` | `Rule` | `Sobel kernel` | `[[-1,0,1],[-2,0,2],[-1,0,1]] = [1,2,1]**T times [-1,0,1], rank 1 (verified); Prewitt kernels likewise rank 1` |
| 489 | `87eaef9d` | `Rule` | `Laplacian kernel rank` | `the kernel [[0,1,0],[1,-4,1],[0,1,0]] has rank 2 (not separable) and equals the sum of the two separable second-difference kernels [1,-2,1] along each axis (verified)` |
| 490 | `ec316004` | `Rule` | `Box and binomial kernels` | `the 3 x 3 box filter and the binomial 3 x 3 kernel (1/16)*[1,2,1]**T*[1,2,1] are rank one; repeated [1,2,1] convolutions give binomial rows (1,4,6,4,1) (verified) which approximate a Gaussian` |
| 491 | `4cf60d99` | `Rule` | `Gaussian kernels are separable` | `exp(-(x**2 + y**2)/(2*s**2)) = exp(-x**2/(2*s**2))*exp(-y**2/(2*s**2)); isotropic Gaussian blur of an n1 x n2 image costs n1*n2*2*(2*R + 1) multiplications for kernel radius R` |
| 492 | `b23bfe0d` | `Rule` | `Row-column algorithm` | `a 2D transform or a separable operation is computed as 1D operations along one axis then the other; total cost n2 times the 1D cost along rows plus n1 times along columns` |
| 493 | `f0d9f7ac` | `Rule` | `nD separability` | `a kernel that is a product of n 1D factors costs sum of the factor lengths per voxel instead of their product; low-rank tensor (CP) decompositions give sums of such separable terms` |


#### P10.C02 Fast moving sums and box filters  (leaves 494..499, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 494 | `d8cd14c9` | `Rule` | `Running sum (moving average)` | `y[n] = y[n-1] + x[n] - x[n-L] computes a length-L box filter with 2 additions per sample independent of L; exact for integers and subject to drift for floating point (use a block restart)` |
| 495 | `59c2b15e` | `Rule` | `Cumulative-sum form` | `with S[n] = sum_(k<=n) x[k] the box sum over a window is S[n] - S[n-L]; the same for 2D by the summed-area table S[i+1][j+1] = x[i][j] + S[i][j+1] + S[i+1][j] - S[i][j] with rectangle sum S[i1][j1] - S[i0][j1] - S[i1][j0] + S[i0][j0] (verified exactly)` |
| 496 | `2c3b7e36` | `Rule` | `Box filter cascade` | `k passes of a length-L box filter have the variance k*(L**2 - 1)/12 and tend to a Gaussian (central limit theorem); the exact variance identity was verified for L = 5, k = 1..4; the cascade replaces a Gaussian of s**2 = k*(L**2 - 1)/12 at cost 2*k additions per sample` |
| 497 | `5f631f7a` | `Rule` | `Recursive (IIR) Gaussian approximations (Deriche, Young-van Vliet, Alvarez-Mazorra)` | `causal plus anticausal recursions of order 3 to 5 with cost independent of the scale s (statement-level; accuracy depends on the order)` |
| 498 | `23b281f0` | `Rule` | `Integral-image and wavelet-free multiscale` | `sums over rectangles of any size cost 4 lookups, the basis of box-filter feature detectors (statement-level)` |
| 499 | `f47acd4d` | `Rule` | `Sliding DFT` | `the DFT of a sliding window updates in O(N) per sample by S_k[n] = (S_k[n-1] - x[n-N] + x[n])*e**(2*pi*i*k/N) (exact recurrence; numerically marginally stable)` |


#### P10.C03 2D and nD algorithms  (leaves 500..512, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 500 | `a1377ecd` | `Rule` | `2D FFT convolution` | `pad both arrays to M1 >= P1 + Q1 - 1 and M2 >= P2 + Q2 - 1 (fast sizes), compute three 2D FFTs (the kernel transform is reusable) and a pointwise product; cost about 3*5*M1*M2*log2(M1*M2) real flops in the 5*N*log2 N model` |
| 501 | `571eb4de` | `Rule` | `2D overlap-add and overlap-save` | `tile the image into blocks of size L1 x L2 and convolve each with FFT size (L1 + Q1 - 1) x (L2 + Q2 - 1); the same bookkeeping as 1D, applied per axis (exactness as in the 1D formulas)` |
| 502 | `17a6ab6f` | `Rule` | `2D cyclic convolution via polynomial transforms (Nussbaumer)` | `write x[n1][n2] as polynomials in z along n2, apply a polynomial transform along n1 with the root z of order N in R[z]/Phi_N(z) (needs only additions and index shifts), multiply N pairs of polynomials modulo Phi_N and invert` |
| 503 | `d6ef2ba9` | `Rule` | `Nussbaumer verification` | `for N = 3, 5, 7 the polynomial-transform algorithm (components modulo z - 1 and modulo Phi_N, CRT reconstruction with exact fractions) reproduces the direct N x N cyclic convolution exactly` |
| 504 | `076c5630` | `Rule` | `Polynomial transform definition` | `X_k(z) = sum_(n=0..N-1) X_n(z)*z**(n*k) mod (z**N - 1) (or mod Phi_N for prime N); it is invertible when N is invertible and the sum of z**(n*k) vanishes for k != 0, which holds modulo Phi_N for prime N and modulo z**M + 1 for N = 2**m with the root z**(2M/N)` |
| 505 | `59c3db04` | `Rule` | `Nussbaumer cost advantage` | `the transform steps need no multiplications, so the multiplication count of the 2D cyclic convolution is that of N polynomial products rather than of N**2 complex pointwise products plus 2D FFT twiddles; used for 2D convolutions of power-of-two size (statement-level; T03 has the 2D polynomial transform definitions)` |
| 506 | `4180c13e` | `Rule` | `Agarwal-Cooley in 2D and nD` | `for coprime lengths the 1D cyclic convolution maps to a multi-dimensional one and conversely; convolution along each axis uses an optimal short algorithm (nested Winograd), the total multiplication count being the product of the 1D counts` |
| 507 | `c96f78d1` | `Rule` | `Winograd nested 2D algorithms` | `Y = A**T[(G g G**T) times (B**T d B)]A for F(m x m, r x r) with (m+r-1)**2 multiplications (details in the Winograd chapter)` |
| 508 | `27ef09e7` | `Rule` | `Vector-radix FFT convolution` | `using a vector-radix FFT instead of row-column reduces multiplications by about 25 percent for 2D (statement; mechanism in T03)` |
| 509 | `fb9447a6` | `Rule` | `Convolution by sparse kernels` | `a kernel with s nonzeros costs s multiplications per output; kernels with s below about log of the FFT size are faster directly (statement-level rule)` |
| 510 | `ad58e63a` | `Rule` | `Dilated and strided 2D kernels` | `these are 2D convolutions with zero-stuffed kernels or subsampled outputs; both are covered by the neural-network chapter formulas` |
| 511 | `1d4b8ef7` | `Rule` | `Lattice and hexagonal convolution` | `convolution on a non-rectangular lattice is a group convolution on Z**2 with a different basis; sampling-lattice change maps it to rectangular convolution (statement-level)` |
| 512 | `5affcae3` | `Rule` | `Convolution on the sphere and other groups` | `group convolution on G = SO(3) or on finite groups uses the group Fourier transform; for finite abelian groups it is the nD circular convolution` |


### Part P11 — POLYNOMIAL, POWER-SERIES AND STRUCTURED ALGORITHMS BUILT ON CONVOLUTION  (leaves 513..540)


#### P11.C01 Power series and division  (leaves 513..527, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 513 | `0eeb6709` | `Rule` | `Multiplication-time notation` | `M(n) denotes the cost of multiplying two polynomials of degree < n; algorithms below cost a constant times M(n) or M(n)*log n (superlinear M assumed: M(n)/n nondecreasing)` |
| 514 | `7999a46b` | `Rule` | `Newton inversion of a power series` | `g_(k+1) = g_k*(2 - f*g_k) mod z**(2**(k+1)) doubles the number of correct coefficients per step when f[0] is invertible; total cost O(M(n)) (verified exactly with Fractions for n = 10)` |
| 515 | `76bf4c22` | `Rule` | `Division with remainder by reversal` | `for deg a = n and deg b = m, rev(q) = rev(a)*rev(b)**-1 mod z**(n-m+1) and r = a - q*b; cost O(M(n)) (verified against schoolbook division)` |
| 516 | `396f9a8b` | `Rule` | `Series logarithm` | `log f = integral(f'/f) for f(0) = 1, one inversion and one product, O(M(n))` |
| 517 | `106aca17` | `Rule` | `Series exponential` | `Newton step g_(k+1) = g_k*(1 - log g_k + f) mod z**(2**(k+1)) with g_0 = 1 and f(0) = 0 doubles the precision, O(M(n)) (verified: exp' = f'*exp for random f)` |
| 518 | `f71c6e69` | `Rule` | `Series square root and powers: sqrt by Newton g` | `(g + f/g)/2; f**s = exp(s*log f) for f(0) = 1` |
| 519 | `07ac061e` | `Rule` | `Series composition and reversion` | `composition f(g(z)) mod z**n costs O(sqrt(n*log n)*M(n)) by Brent-Kung baby-step giant-step and quasi-linear in special cases (g = z + c shift, g = exp, rational g); reversion by Newton on the equation f(h(z)) = z (statement level)` |
| 520 | `a4704aea` | `Rule` | `Taylor shift` | `f(z + a) coefficients are obtained by one convolution of the sequences f_j*j! and a**i/i! (reversed), then division by k!; exact check for degree 7 with a = 3/2; cost M(n) over a field of characteristic 0 or > n` |
| 521 | `744bc7e5` | `Rule` | `Power sums to elementary symmetric functions` | `exp((sum_(k>=1) (-1)**(k-1)*p_k*z**k/k)) = sum e_k*z**k (verified for the roots 2, 3, -1, 5/2); reverse conversion by log; both O(M(n)) in characteristic 0 (Newton identities in bulk)` |
| 522 | `fb071155` | `Rule` | `Product of many polynomials` | `the product of k polynomials of total degree n is computed by a balanced product tree in O(M(n)*log k); verified for the linear factors (z - 1)...(z - 8)` |
| 523 | `00e0170e` | `Rule` | `Multipoint evaluation by remainder tree` | `evaluate at n points in O(M(n)*log n) by reducing the polynomial modulo the product-tree nodes top down (verified for 8 points)` |
| 524 | `a0fa3767` | `Rule` | `Fast interpolation` | `Lagrange interpolation in O(M(n)*log n) by computing the derivative of the node polynomial at the nodes with multipoint evaluation and combining with a second tree pass (Moenck-Borodin, Borodin-Moenck)` |
| 525 | `d841f84e` | `Rule` | `Chirp z-transform` | `evaluating a polynomial at the geometric progression a*w**k uses one convolution of length about 2n (Bluestein form), cost O(M(n))` |
| 526 | `9bfc6089` | `Rule` | `Binomial and Stirling transforms by convolution` | `the binomial transform b_n = sum_k C(n,k)*a_k is the exponential generating function product with e**x (one convolution after scaling by factorials); Stirling transforms use series composition with exp(z) - 1 or log(1 + z)` |
| 527 | `d7698228` | `Rule` | `Divided powers and factorial sequences` | `n! for n = 0..N and falling-factorial changes of basis cost O(M(N)) or O(M(N)*log N) via convolutions` |


#### P11.C02 GCD, resultants and Hensel lifting (statement level)  (leaves 528..535, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 528 | `518697a0` | `Rule` | `Polynomial GCD (Euclid)` | `O(n**2) operations over a field; the half-GCD algorithm (Knuth, Schonhage, Moenck) computes gcd, cofactors and the remainder sequence in O(M(n)*log n)` |
| 529 | `5977e2d7` | `Rule` | `Resultant and subresultants` | `the resultant of polynomials of degree n over a field is computed in O(M(n)*log n) via the half-GCD; over Z the coefficient growth requires modular (CRT) methods` |
| 530 | `56d6861a` | `Rule` | `Extended Euclid by 2 x 2 matrix products` | `the quotient sequence defines a product of 2 x 2 polynomial matrices; the half-GCD recursion multiplies them in a balanced tree` |
| 531 | `4a6ad5ac` | `Rule` | `Hensel lifting by Newton iteration` | `lifting a root or a factorisation from mod p**(2**k) doubles the exponent per step; the inversion and division primitives above are used at every step` |
| 532 | `7e09b31c` | `Rule` | `Rational reconstruction and Pade approximants` | `computed by the extended Euclid or half-GCD on (z**n, series), O(M(n)*log n) for the whole table of approximants of a given order pair` |
| 533 | `984a58d5` | `Rule` | `Sparse polynomial multiplication` | `output-sensitive algorithms cost O(s_a*s_b*log(min(s_a, s_b))) (Johnson heap) for polynomials with s_a and s_b terms; FFT-based sparse algorithms depend on the output size (statement level)` |
| 534 | `3574e3a4` | `Rule` | `Kronecker substitution for multivariate products` | `reduction to a univariate product with degree bound doubling per variable plus 1, so the product size grows like prod(2*d_i + 1)` |
| 535 | `c8424d9e` | `Rule` | `Online (relaxed) multiplication` | `computing the product coefficient c_n as soon as a_0..a_n and b_0..b_n are known costs O(M(n)*log n) (van der Hoeven), the primitive for implicit series equations` |


#### P11.C03 Linear recurrences and structured sequences  (leaves 536..540, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 536 | `ccdca71a` | `Rule` | `Linear recurrence term by polynomial arithmetic (Fiduccia)` | `the n-th term of a linear recurrence of order d is computed with O(M(d)*log n) operations by computing z**n mod the characteristic polynomial through repeated squaring with fast multiplication` |
| 537 | `ca4f93c5` | `Rule` | `Kitamasa and Bostan-Mori variant` | `Bostan-Mori computes the n-th coefficient of P(z)/Q(z) by repeated multiplication with Q(-z) and parity extraction, O(M(d)*log n) with only polynomial products` |
| 538 | `d13de791` | `Rule` | `Counting partitions and binomial sums` | `the first N values of the partition numbers by Euler's pentagonal number theorem need O(N**1.5) additions, or O(M(N)) by inverting the series prod (1 - z**k) with Newton (Euler product)` |
| 539 | `cda00a76` | `Rule` | `Subset-sum and knapsack counting by convolution` | `the number of subsets with sum s is the coefficient of prod (1 + z**a_i); each factor is an O(S) update or the product tree uses fast multiplication` |
| 540 | `eb6fe23b` | `Rule` | `Convolution-based number theory` | `the number of ways to write n as a sum of two elements of sets A and B is (1_A * 1_B)(n); counting sums by FFT convolution is the standard 'sum of two sets' primitive` |


### Part P12 — CONVOLUTION IN NEURAL NETWORKS: EXACT SIZES, RECEPTIVE FIELDS, COST MODELS AND ALGORITHM CHOICE  (leaves 541..588)


#### P12.C01 Layer definitions and output sizes  (leaves 541..564, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 541 | `33a51c19` | `Rule` | `Layer convention` | `deep-learning libraries compute cross-correlation Y[n,k,i,j] = b[k] + sum_(c,u,v) X[n,c,i*s + d*u - p, j*s + d*v - p]*W[k,c,u,v] (weights W of shape K x C x R x S, stride s, dilation d, padding p, zero outside the input); true convolution flips W` |
| 542 | `a6edf8ca` | `Rule` | `Effective kernel size` | `a kernel of size R with dilation d covers R_eff = d*(R - 1) + 1 input samples` |
| 543 | `859128f3` | `Rule` | `Output size (1D per axis)` | `n_out = floor((n + 2*p - d*(R - 1) - 1)/s) + 1 (verified against explicit index enumeration)` |
| 544 | `dfe7a8c5` | `Rule` | `Output size examples: (n,R,s,p,d) = (224,7,2,3,1)` | `112; (56,3,1,1,1) -> 56; (56,3,2,1,1) -> 28; (56,1,2,0,1) -> 28; (224,3,1,1,2) -> 222; (32,5,1,0,1) -> 28; (100,3,1,2,2) -> 100; (17,4,2,1,1) -> 8; (7,3,2,0,1) -> 3` |
| 545 | `3cc20240` | `Rule` | `Same padding` | `for stride 1 the output size equals n iff 2*p = d*(R - 1), i.e. p = d*(R - 1)/2 (possible symmetrically only when d*(R - 1) is even); asymmetric padding is used otherwise` |
| 546 | `5ab93c48` | `Rule` | `Valid and full padding` | `valid p = 0 gives n - R_eff + 1 outputs; full padding p = R_eff - 1 gives n + R_eff - 1 outputs (the length of the linear convolution)` |
| 547 | `fb71fd4e` | `Rule` | `Stride and polyphase` | `a stride-s convolution equals the stride-1 convolution evaluated at every s-th output, or equivalently the sum of s convolutions of the polyphase components of input and kernel; the output size above is the number of retained positions` |
| 548 | `9fdfd96c` | `Rule` | `Floor effect` | `when (n + 2*p - R_eff) is not divisible by s the last (n + 2*p - R_eff) mod s input samples are never used (typical for stride 2 with even inputs)` |
| 549 | `e19db60c` | `Rule` | `Pooling size` | `same formula with R the window size and d = 1; with ceil mode the floor is replaced by ceil, then dropped by one if the last window would start entirely in the right padding (examples: n = 7, window 2, stride 2 gives 3 floor, 4 ceil; n = 112, window 3, stride 2, padding 1 gives 56)` |
| 550 | `9a49e219` | `Rule` | `Transposed convolution output size: n_out = (n - 1)*s - 2*p + d*(R - 1) + p_out + 1 where p_out (output padding) resolves the floor ambiguity of the forward map with 0 <= p_out < max(s, d); examples: (56, R=3, s=2, p=1, p_out=1)` | `112; (7, R=4, s=2, p=1) -> 14; (8, R=2, s=2) -> 16` |
| 551 | `55533d99` | `Rule` | `Transposed convolution as adjoint` | `the forward map with matrix A (size n_out x n) has the transposed convolution as A**T; the same weights, the same stride and padding, and the transposed convolution's output has the size of the forward input (verified by building A explicitly for six parameter sets and finding p_out in 0..s-1 in every case)` |
| 552 | `8a7fc363` | `Rule` | `Transposed convolution equals convolution of the zero-stuffed input` | `insert s - 1 zeros between input samples, pad with d*(R - 1) - p on each side and convolve with the flipped kernel at stride 1 (identity for the output size above)` |
| 553 | `eb65e043` | `Rule` | `Checkerboard artefacts` | `when R is not a multiple of s the number of kernel taps landing on an output sample varies periodically with period s, giving uneven overlap; the standard remedy is R divisible by s or resize-then-convolve` |
| 554 | `57256126` | `Rule` | `Sub-pixel convolution (pixel shuffle)` | `a stride-1 convolution producing C*r**2 channels followed by the depth-to-space rearrangement equals a transposed convolution with stride r and a suitably structured kernel (statement level)` |
| 555 | `e936f97b` | `Rule` | `Gradient identities` | `the input gradient of a convolution layer is the transposed convolution of the output gradient with the same weights; the weight gradient is the cross-correlation of the input with the output gradient (both are convolutions of the same size classes)` |
| 556 | `4a5fd91c` | `Rule` | `Depthwise convolution` | `groups = C, each channel convolved with its own R x S filter; parameters C*R*S and multiply-accumulates C*R*S*H_out*W_out (example: C = 64, 3 x 3, 56 x 56 gives 1,806,336)` |
| 557 | `6867ad29` | `Rule` | `Pointwise (1 x 1) convolution: a matrix multiplication of the K x C weight matrix with the C x (H*W) input; example 256` | `64 channels at 56 x 56 costs 51,380,224 multiply-accumulates; no spatial overlap, so Winograd and FFT bring nothing` |
| 558 | `0d74c1c4` | `Rule` | `Depthwise-separable cost ratio` | `(C*R*S + C*K)/(C*K*R*S) = 1/K + 1/(R*S) of the standard convolution (example K = 64, 3 x 3: 14,651,392 against 115,605,504, ratio 0.1267 = 1/64 + 1/9)` |
| 559 | `72990ecd` | `Rule` | `Grouped convolution` | `g groups divide the parameter and multiply-accumulate counts by g (each output channel sees C/g input channels)` |
| 560 | `6728872d` | `Rule` | `Batch-norm folding` | `w'[k] = w[k]*gamma[k]/sqrt(var[k] + eps) and b'[k] = (b[k] - mean[k])*gamma[k]/sqrt(var[k] + eps) + beta[k] gives a single convolution with identical outputs in inference (exact algebra)` |
| 561 | `6fd94154` | `Rule` | `Separable 2D convolution in networks` | `R x R filters replaced by R x 1 followed by 1 x R cost 2*R instead of R**2 per output channel pair (rank-one filters; low-rank factorisations generalise)` |
| 562 | `e37dbc01` | `Rule` | `Dilated convolution (atrous)` | `a convolution with the kernel zero-stuffed by d - 1 zeros between taps; enlarges the receptive field without added parameters and equals a standard convolution on the d**2 interleaved subsampled sub-images` |
| 563 | `2ed3ba78` | `Rule` | `Causal temporal convolution` | `pad d*(R - 1) zeros on the left only so that y[n] depends on x[n - d*(R - 1)..n]; with kernel size R and dilations 1, 2, 4, ..., 2**(L-1) the receptive field is 1 + (R - 1)*(2**L - 1) (R = 3, L = 4 gives 31; verified)` |
| 564 | `3f699665` | `Rule` | `Circular padding and periodic boundary` | `pad with wrap-around so that the layer is a circular convolution; translation-equivariant exactly on the periodic grid` |


#### P12.C02 Receptive field and stride arithmetic  (leaves 565..570, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 565 | `336db608` | `Rule` | `Receptive field recurrence` | `r_l = r_(l-1) + (R_l - 1)*j_(l-1) with jump (cumulative stride) j_l = j_(l-1)*s_l, r_0 = 1, j_0 = 1; dilation replaces R_l - 1 by d_l*(R_l - 1)` |
| 566 | `5f7e9206` | `Rule` | `Receptive field examples (verified)` | `five 3 x 3 stride-1 layers give r = 11, j = 1; the stack 7 x 7 stride 2, 3 x 3 stride 2, 3 x 3, 3 x 3 gives r = 27 with jump 4` |
| 567 | `2d397447` | `Rule` | `Stacking identity` | `n stride-1 layers of kernel R have receptive field n*(R - 1) + 1, so two 3 x 3 layers cover 5 x 5 with 18 weights per channel pair against 25 for one 5 x 5, and three 3 x 3 layers cover 7 x 7 with 27 against 49` |
| 568 | `1eaed8a1` | `Rule` | `Center and offset of the receptive field` | `the center of the unit at output position i of layer l is at input coordinate i*j_l + start_l with start_l = start_(l-1) + ((R_l - 1)/2 - p_l)*j_(l-1) (with dilation d_l use d_l*(R_l - 1)/2)` |
| 569 | `5244b01d` | `Rule` | `Effective receptive field` | `gradient-based studies show the influence inside the theoretical field is approximately Gaussian with width growing like the square root of the depth for uniform weights (statement from the literature)` |
| 570 | `dca8f6af` | `Rule` | `Output size after a layer stack` | `apply the size formula layer by layer; for stride-1 same-padded layers the size is unchanged, each stride-2 layer halves it (with floor)` |


#### P12.C03 FLOP and memory models for each method  (leaves 571..588, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 571 | `36c7c552` | `Rule` | `Direct convolution cost: multiply-accumulates N*K*C*R*S*H_out*W_out (FLOPs twice that); example 3 x 3, 64` | `64, 56 x 56: 115,605,504 MACs (231,211,008 FLOPs); 7 x 7 stride 2, 3 -> 64 on 224 x 224: 118,013,952 MACs` |
| 572 | `fe888049` | `Rule` | `im2col plus GEMM` | `the lowered matrix has C*R*S rows and N*H_out*W_out columns; the GEMM (K x C*R*S) times (C*R*S x N*H_out*W_out) costs 2*K*C*R*S*H_out*W_out FLOPs per image, the same as direct; extra memory C*R*S*H_out*W_out elements (a blow-up of R*S for stride 1: 1,806,336 against 200,704 input elements for the 3 x 3 example)` |
| 573 | `59bd06d0` | `Rule` | `Implicit GEMM` | `the same GEMM with the lowering done on the fly in registers or shared memory (no materialised matrix); memory traffic equals direct` |
| 574 | `1975e555` | `Rule` | `Winograd cost: multiplication stage N*ceil(H/m)*ceil(W/m)*C*K*(m + R - 1)*(m + S - 1); for 3 x 3, 64` | `64, 56 x 56: F(2x2,3x3) 51,380,224 multiplications (ratio 2.25), F(4x4,3x3) 28,901,376 (ratio 4.00), F(6x6,3x3) 26,214,400 (ratio 4.41, the ratio is below the ideal 5.06 because 100 tiles of 6 x 6 cover 60 x 60 > 56 x 56) (computed)` |
| 575 | `76cb8e76` | `Rule` | `Winograd transformed filter storage` | `C*K*(m + R - 1)**2 values against C*K*R*S; for C = K = 64 the F(2x2,3x3) filters take 65,536 values (1.78 times the 36,864 spatial), F(4x4,3x3) 147,456 (4 times), F(6x6,3x3) 262,144 (7.1 times)` |
| 576 | `ea36e14a` | `Rule` | `Winograd transform overhead` | `data and inverse transforms are O(C + K) per tile against O(C*K) multiplications, so the transforms are negligible for C and K of at least several tens and dominate for small channel counts (Lavin-Gray)` |
| 577 | `529fa10a` | `Rule` | `FFT convolution cost` | `for padded image size M x M (M >= H + R - 1 to avoid wrap-around for a full convolution, M >= H for circular-compatible valid outputs with discard) there are N*C input transforms, K*C filter transforms (reusable across the batch), N*K inverse transforms and N*K*C*M*(M/2 + 1) complex multiply-adds in the frequency domain (real-input half spectrum)` |
| 578 | `4db13644` | `Rule` | `FFT cost example (count model, radix-2 transform with M**2*log2(M**2)/2 complex multiplications per 2D FFT)` | `56 x 56 padded to 64 x 64, C = K = 64, batch 1 gives about 1.12e8 complex multiplications (each 3 to 4 real multiplications), more than the 1.16e8 real multiply-accumulates of direct convolution, so FFT does not pay for 3 x 3 kernels at this size` |
| 579 | `c8337e76` | `Rule` | `Crossover rule FFT versus direct` | `the frequency-domain product replaces R*S multiply-accumulates per input-output channel pair by about M**2 complex multiplications per tile of M**2 outputs, so FFT wins only when R*S is large compared with the per-output transform cost, typically for kernels of 7 x 7 and above or when FFT tiling amortises the transforms over large C and K (measured thresholds vary by hardware; statement-level rule)` |
| 580 | `4854f157` | `Rule` | `FFT tiling (overlap-add in 2D)` | `fixed tile of size T x T with T >= 2*R reuses the filter transforms and bounds memory; the 2D analogue of the 1D block formulas` |
| 581 | `0361dfbc` | `Rule` | `Algorithm selection by kernel` | `3 x 3 stride 1 with C, K >= 32 uses Winograd F(2x2,3x3) or F(4x4,3x3); large kernels (7 x 7 to 31 x 31) use FFT; 1 x 1 uses GEMM; depthwise and strided kernels use direct or implicit GEMM (statement of the usual library policy)` |
| 582 | `79db5399` | `Rule` | `cuDNN-style algorithm families (names from library documentation, from memory)` | `implicit GEMM, implicit precomputed GEMM, explicit GEMM, direct, FFT, FFT tiling, Winograd and non-fused Winograd; selection by heuristics or autotuning per layer shape` |
| 583 | `2574000c` | `Rule` | `Memory-bound regime` | `a depthwise convolution performs 2*R*S FLOPs per output element while moving about one input and one output element, an arithmetic intensity near R*S FLOPs per element, far below the balance of current processors, so its time follows memory traffic, not the FLOP count` |
| 584 | `e3feef92` | `Rule` | `Arithmetic intensity of the dense layer` | `2*K*C*R*S*H_out*W_out FLOPs over (N*C*H*W + K*C*R*S + N*K*H_out*W_out) elements moved; high intensity for large C and K, which is why Winograd (fewer FLOPs, more traffic) pays mainly in compute-bound layers` |
| 585 | `580023c7` | `Rule` | `Transposed convolution cost` | `the same MAC count as the forward convolution it adjoints, N*K*C*R*S*H_in*W_in; with stride s the zero-stuffed formulation wastes a factor s**2 unless the zero multiplications are skipped (all libraries skip them)` |
| 586 | `410e74ce` | `Rule` | `Training cost` | `the forward, input-gradient and weight-gradient convolutions each cost the MACs of the forward pass, giving three times the forward FLOPs per training step for the convolution layers` |
| 587 | `894e6e45` | `Rule` | `Quantised convolution` | `int8 convolution accumulates in int32 and rescales; Winograd on integer data needs higher-bit transforms (F(2x2,3x3) matrices are integer except the 1/2 factors in G, which can be pre-scaled), and F(4x4,3x3) transforms grow beyond int8 range (statement level)` |
| 588 | `4d451a79` | `Rule` | `Complex convolution layers` | `a convolution with complex weights costs 4 real convolutions directly or 3 with the Gauss trick (the same identity as the complex product)` |


### Part P13 — CONVOLUTION IN OTHER ALGEBRAS: BITWISE, SUBSET, GCD AND TROPICAL CONVOLUTIONS  (leaves 589..609)


#### P13.C01 Lattice and bitwise convolutions  (leaves 589..598, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 589 | `38f1194e` | `Rule` | `OR convolution` | `c[s] = sum_(i OR j = s) a[i]*b[j] on indices 0..2**m-1; with the subset-sum (zeta) transform A_hat[s] = sum_(t subset of s) a[t] one has c_hat = a_hat times b_hat pointwise and c is recovered by Moebius inversion; O(m*2**m) operations (verified for m = 4)` |
| 590 | `38ad1748` | `Rule` | `AND convolution` | `c[s] = sum_(i AND j = s) a[i]*b[j]; same with the superset-sum transform A_hat[s] = sum_(t superset of s) a[t] (verified for m = 4)` |
| 591 | `d215dea0` | `Rule` | `XOR convolution` | `diagonalised by the Walsh-Hadamard transform, c = W**-1 (W a times W b) with W**-1 = W/2**m (verified in the algebra chapter)` |
| 592 | `0f8b04bf` | `Rule` | `Subset (disjoint union) convolution` | `c[s] = sum_(A subset of s) a[A]*b[s minus A] computed by ranked zeta transforms: transform a_r[s] = a[s] restricted to popcount r, multiply ranks r1 + r2 = r pointwise, Moebius-invert and keep the entries of rank popcount(s); O(m**2*2**m) (verified for m = 4)` |
| 593 | `37e7366f` | `Rule` | `Equivalence of the three` | `the OR, AND and XOR convolutions are the group algebras of the semilattice (2**m, union), (2**m, intersection) and the group (Z/2)**m; only the last has inverses for all-invertible spectra` |
| 594 | `df2a19c1` | `Rule` | `GCD convolution` | `c[g] = sum_(gcd(i,j) = g) a[i]*b[j] for 1 <= i, j <= N; with F_a(d) = sum_(d divides k) a[k] one has F_c(d) = F_a(d)*F_b(d) so c is the Moebius inversion over multiples of F_a times F_b; O(N log log N) using prime-by-prime sweeps (verified for N = 30)` |
| 595 | `bf756f57` | `Rule` | `LCM convolution` | `c[l] = sum_(lcm(i,j) = l) a[i]*b[j]; the zeta transform over divisors (G_a(d) = sum_(k divides d) a[k]) is multiplicative: G_c = G_a times G_b; the same prime sweeps give O(N log log N)` |
| 596 | `8deccee8` | `Rule` | `Dirichlet convolution fast algorithm` | `(f * g)(n) for all n <= N costs O(N log N) by the divisor-sieve loop; the single value of the summatory function sum_(n <= x) (f * g)(n) costs O(x**(2/3)) by the hyperbola method after sieving f and g up to x**(2/3) (statement level)` |
| 597 | `8a6018bb` | `Rule` | `Dirichlet hyperbola identity` | `sum_(n <= x) (f * g)(n) = sum_(a <= y) f(a)*G(x/a) + sum_(b <= x/y) g(b)*F(x/b) - F(y)*G(x/y) for F, G the summatory functions and 1 <= y <= x` |
| 598 | `735d82e2` | `Rule` | `Cyclic convolution over Z/N versus semilattice convolutions` | `the transform that diagonalises the cyclic case is the DFT (characters of Z/N), for OR the zeta transform (no characters), so no unitary FFT exists for OR` |


#### P13.C02 Tropical (min-plus, max-plus) convolution  (leaves 599..604, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 599 | `3dd44c3f` | `Rule` | `(min,+) convolution` | `c[k] = min_(i + j = k) (a[i] + b[j]); the convolution in the tropical semiring; direct cost O(n**2)` |
| 600 | `7265f760` | `Rule` | `Convex sequences` | `if a and b are convex then c = a min-plus b is obtained by merging the slopes (differences) of a and b in sorted order, c[0] = a[0] + b[0]; O(n) (verified on random convex sequences of length 7 and 5)` |
| 601 | `c15cd438` | `Rule` | `General (min,+) convolution has no known truly subquadratic algorithm` | `the best known bound is slightly subquadratic n**2/2**(Omega(sqrt(log n))) (Williams 2014, Chan-Williams 2016), and a truly subquadratic algorithm would imply breakthroughs for APSP and related problems (conditional hardness statement)` |
| 602 | `26ecf9d4` | `Rule` | `Bounded-integer min-plus convolution` | `for integer entries bounded by M the convolution reduces to an ordinary convolution of the polynomials x**a[i] by a degree-M weighting, cost O(M*n*log n) (statement level)` |
| 603 | `2acb20ed` | `Rule` | `(max,+) convolution` | `the same after negation; used in dynamic programming (knapsack, pooling of concave profit functions), where concavity gives the linear merge` |
| 604 | `6ab83a51` | `Rule` | `Viterbi and dynamic programming` | `the (max,+) matrix-vector product of a Toeplitz matrix is a (max,+) convolution; speedups need Monge or convexity structure (SMAWK, divide-and-conquer optimisation)` |


#### P13.C03 Additive combinatorics and support of convolutions  (leaves 605..609, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 605 | `44452fc1` | `Rule` | `Support of a convolution of nonnegative sequences` | `supp(a * b) = supp(a) + supp(b) (sumset) for nonnegative entries; with cancellation the support can be smaller` |
| 606 | `e0fbca5c` | `Rule` | `Cauchy-Davenport theorem` | `for a prime p and nonempty A, B in Z/p the sumset satisfies abs(A + B) >= min(p, abs(A) + abs(B) - 1); hence the cyclic convolution of nonzero nonnegative sequences of length p with supports A and B has at least that many nonzero entries (verified exhaustively for p = 7, A of size up to 7 and B up to size 3)` |
| 607 | `af06c476` | `Rule` | `Kneser's theorem and Freiman` | `for subsets of an abelian group the sumset size is at least abs(A) + abs(B) - abs(H) with H the stabiliser of A + B (statement-level, structure of small doubling)` |
| 608 | `37608d08` | `Rule` | `Convolution of indicator functions counts representations` | `(1_A * 1_B)(n) is the number of pairs (a, b) in A x B with a + b = n; the number of solutions of x + y = z with x in A, y in B, z in C is the inner product of 1_A * 1_B with 1_C (Fourier counting)` |
| 609 | `8e6d3850` | `Rule` | `Sum-free and Sidon sets via convolution` | `A is a Sidon set iff (1_A * 1_(-A))(m) <= 1 for all m != 0` |


### Part P14 — CONVOLUTION IDENTITIES AND BOUNDS: YOUNG, PARSEVAL, KERNELS, POSITIVITY AND VARIATION  (leaves 610..647)


#### P14.C01 Norm inequalities  (leaves 610..632, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 610 | `95bf3a42` | `Rule` | `Young's inequality (discrete form)` | `for f in l**p(Z) and g in l**q(Z) with 1/p + 1/q = 1 + 1/r and 1 <= p, q, r <= infinity, \|\|f * g\|\|_r <= \|\|f\|\|_p*\|\|g\|\|_q; the constant 1 cannot be improved on Z (take f = g = delta); verified numerically on 200 random pairs for exponent triples (p,q,r) = (1,1,1), (1,2,2), (2,1,2), (2,2,infinity), (1.5,1.5,3), (1.2,3,6), (4/3,4/3,2), (1,5,5)` |
| 611 | `5461c4cf` | `Rule` | `Young special cases` | `\|\|f * g\|\|_1 <= \|\|f\|\|_1*\|\|g\|\|_1; \|\|f * g\|\|_p <= \|\|f\|\|_1*\|\|g\|\|_p; \|\|f * g\|\|_infinity <= \|\|f\|\|_p*\|\|g\|\|_(p') with 1/p + 1/p' = 1 (Holder); \|\|f * g\|\|_2 <= \|\|f\|\|_1*\|\|g\|\|_2` |
| 612 | `b1006c00` | `Rule` | `Holder form of Young` | `the trilinear form sum_(m,n) f(m)*g(n)*h(m + n) is bounded by \|\|f\|\|_p*\|\|g\|\|_q*\|\|h\|\|_s whenever 1/p + 1/q + 1/s = 2` |
| 613 | `d5ab6392` | `Rule` | `Equality in the l1 bound` | `\|\|f * g\|\|_1 = \|\|f\|\|_1*\|\|g\|\|_1 for nonnegative f, g (or when f and g have constant sign); strict inequality in general` |
| 614 | `93845f7c` | `Rule` | `Operator norms of convolution: the operator x` | `h * x has norm \|\|h\|\|_1 on l**1(Z) and on l**infinity(Z), norm max_w abs(H(w)) on l**2(Z), and norm at most \|\|h\|\|_1 on every l**p (Riesz-Thorin interpolation)` |
| 615 | `fac2b38e` | `Rule` | `Banach algebra` | `(l**1(Z), +, *) with norm \|\|.\|\|_1 is a commutative unital Banach algebra; its maximal ideal space is the unit circle and the Gelfand transform is the Fourier series (Wiener algebra)` |
| 616 | `5f1004dd` | `Rule` | `Adjoint identity: sum_n (f * g)[n]*conj(h[n])` | `sum_n f[n]*conj((g_rev * h)[n]) with g_rev[n] = conj(g[-n]); the adjoint of convolution by g is correlation (convolution by g_rev)` |
| 617 | `b7c4dcc3` | `Rule` | `Hausdorff-Young inequality (discrete)` | `\|\|F\|\|_(L**p'(T)) <= \|\|f\|\|_(l**p) for 1 <= p <= 2, relating coefficient and function norms; Young is its convolution dual by the convolution theorem` |
| 618 | `429508e8` | `Rule` | `Parseval for convolution` | `sum_n abs((f * g)[n])**2 = (1/(2*pi))*integral(-pi..pi) abs(F)**2*abs(G)**2 dw; for the circular case sum_n abs(c[n])**2 = (1/N)*sum_k abs(F_k)**2*abs(G_k)**2` |
| 619 | `9b425354` | `Rule` | `Plancherel inner product` | `sum_n f[n]*conj(g[n]) = (1/(2*pi))*integral(-pi..pi) F(w)*conj(G(w)) dw and for the DFT sum_n f[n]*conj(g[n]) = (1/N)*sum_k F_k*conj(G_k)` |
| 620 | `7df1310e` | `Rule` | `Cauchy-Schwarz for convolution` | `abs((f * g)[n]) <= \|\|f\|\|_2*\|\|g\|\|_2 for every n, so f * g is bounded and tends to zero when f, g in l**2 (a convolution of two l**2 sequences is in c_0)` |
| 621 | `2c26eba4` | `Rule` | `Fourier amplitude bound` | `abs(F(w)) <= \|\|f\|\|_1, hence abs((f * g)^(w)) <= \|\|f\|\|_1*\|\|g\|\|_1 and the spectrum of an l1 convolution is bounded by the product of norms` |
| 622 | `cab8808e` | `Rule` | `Wiener's lemma consequence` | `if f in l**1 and F has no zero on the circle then 1/F is the Fourier series of an l**1 sequence, so the convolution inverse exists in l**1 (statement of Wiener-Levy)` |
| 623 | `39708e0e` | `Rule` | `Total variation bound` | `TV(f * g) = sum_n abs((f * g)[n+1] - (f * g)[n]) <= TV(f)*\|\|g\|\|_1 because the difference of a convolution is the convolution of the difference with the other factor` |
| 624 | `5b539843` | `Rule` | `Maximum principle` | `if g >= 0 with sum g = 1 then min f <= (f * g)[n] <= max f for bounded f (convolution with a probability kernel averages)` |
| 625 | `b5d2c699` | `Rule` | `Smoothing is contractive in total variation distance between probability vectors` | `TV(P * R, Q * R) <= TV(P, Q) for every probability vector R (verified on random vectors)` |
| 626 | `dd682282` | `Rule` | `Entropy monotonicity` | `H(P * Q) >= max(H(P), H(Q)) for probability vectors (adding an independent variable cannot reduce the Shannon entropy; verified on random vectors)` |
| 627 | `b28ea577` | `Rule` | `Entropy power inequality (continuous statement)` | `N(X + Y) >= N(X) + N(Y) for independent real random variables with entropy power N; the discrete analogues require modifications (statement level)` |
| 628 | `bbef4867` | `Rule` | `Variation diminishing` | `convolution with a Polya frequency sequence (a totally positive kernel, such as (1,1) or a binomial row) does not increase the number of sign changes of the sequence (Schoenberg); Polya frequency sequences are exactly those whose generating polynomial has only real nonpositive zeros (Aissen-Schoenberg-Whitney-Edrei, finite case)` |
| 629 | `6ef5039a` | `Rule` | `Log-concavity` | `the convolution of two log-concave nonnegative sequences without internal zeros is log-concave (verified on 2000 random pairs); hence binomial, Poisson and their convolutions are log-concave and unimodal` |
| 630 | `5e07bceb` | `Rule` | `Unimodality is not preserved by convolution in general` | `(0,1,1,2) and (0,1,1,3) are unimodal-type input sequences whose convolution (0,0,1,2,6,5,6) has an interior dip (verified); log-concavity (strong unimodality) is the closed class` |
| 631 | `c646b774` | `Rule` | `Positive definite sequences` | `the pointwise product of spectra means the convolution of two positive definite sequences (nonnegative spectrum) has a nonnegative spectrum, hence is positive definite` |
| 632 | `2e5beb56` | `Rule` | `Spectral radius of a convolution operator on l**2: the operator norm of the n-th power of x` | `h * x is max_w abs(H(w))**n, so the spectral radius equals the sup norm of the spectrum` |


#### P14.C02 Classical kernels and exact convolution identities  (leaves 633..647, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 633 | `1235ccd4` | `Rule` | `Dirichlet kernel` | `D_N(x) = sum_(k=-N..N) e**(i*k*x) = sin((N + 1/2)*x)/sin(x/2) (verified numerically for N = 1, 3, 7); the partial Fourier sum is S_N f = f * D_N (circular convolution on the circle)` |
| 634 | `b9c5f7d4` | `Rule` | `Lebesgue constants` | `L_N = (1/(2*pi))*integral abs(D_N(x)) dx = (4/pi**2)*ln N + O(1) with limit offset 1.2703...; computed L_1 = 1.4360, L_2 = 1.6422, L_5 = 1.9614, L_10 = 2.2234, L_50 = 2.8599, L_100 = 3.1388 against the asymptotic 3.1367 at N = 100 (midpoint rule)` |
| 635 | `fd6d0df7` | `Rule` | `Dirichlet kernel unboundedness` | `\|\|D_N\|\|_1 grows like ln N, so the partial-sum operators are not uniformly bounded on C(T) or L**1 (leading to divergent Fourier series of continuous functions)` |
| 636 | `74cf87d0` | `Rule` | `Fejer kernel` | `F_N(x) = (1/N)*sum_(n=0..N-1) D_n(x) = (1/N)*(sin(N*x/2)/sin(x/2))**2 >= 0 (verified for N = 1, 3, 7); its Fourier coefficients are (1 - abs(k)/N) for abs(k) < N (triangle window)` |
| 637 | `235813f8` | `Rule` | `Fejer approximation` | `f * F_N (Cesaro mean sigma_N f) satisfies \|\|sigma_N f\|\|_infinity <= \|\|f\|\|_infinity and converges uniformly to f for continuous periodic f (Fejer theorem); positivity and unit mass make it an approximate identity` |
| 638 | `19053356` | `Rule` | `Triangle (Bartlett) window` | `the convolution of two length-L boxes is the triangular sequence (1,2,...,L,...,2,1) with DFT equal to the squared Dirichlet-type factor, which is why its transform is nonnegative` |
| 639 | `a3ee313f` | `Rule` | `de la Vallee-Poussin kernel` | `V_N = 2*F_(2N) - F_N has Fourier coefficients equal to 1 for abs(k) <= N and linear decay to 0 at abs(k) = 2N; V_N * p = p for every trigonometric polynomial p of degree <= N` |
| 640 | `9052f301` | `Rule` | `Poisson kernel` | `P_r(x) = sum_k r**abs(k)*e**(i*k*x) = (1 - r**2)/(1 - 2*r*cos(x) + r**2) >= 0 for 0 <= r < 1 (verified at r = 0.6); convolution with P_r gives the Abel mean and the harmonic extension` |
| 641 | `455df76f` | `Rule` | `Jackson kernel` | `J_N = c*(sin(N*x/2)/sin(x/2))**4 normalised to mass 1 gives the best order of approximation by trigonometric polynomials of degree 2N - 2 for smooth f (statement level)` |
| 642 | `d59ae5d6` | `Rule` | `Binomial kernels` | `the n-fold convolution of (1/2, 1/2) is the binomial distribution with mean n/2 and variance n/4 (verified n = 10); the de Moivre-Laplace theorem gives the Gaussian limit` |
| 643 | `76ff9eac` | `Rule` | `Vandermonde identity` | `sum_k C(m,k)*C(n,r-k) = C(m+n, r), the convolution of two binomial rows (verified for m = 7, n = 9)` |
| 644 | `ba177227` | `Rule` | `Catalan recurrence` | `C_(n+1) = sum_(k=0..n) C_k*C_(n-k) (the Catalan sequence is the self-convolution shifted by one; verified for n < 11); central binomial convolution sum_(k=0..n) C(2k,k)*C(2n-2k, n-k) = 4**n (verified for n < 12)` |
| 645 | `f0b6193b` | `Rule` | `Fibonacci convolution` | `sum_(k=0..n) F_k*F_(n-k) = (n*L_n - F_n)/5 with L the Lucas numbers (verified n < 15)` |
| 646 | `bd5024f2` | `Rule` | `Exponential convolution` | `e**x * e**y = e**(x+y) in generating function form, i.e. sum_k x**k/k! * y**(n-k)/(n-k)! = (x + y)**n/n!` |
| 647 | `7c6af643` | `Rule` | `Convolution square roots` | `a sequence has a convolution square root in R[z] only if its polynomial is a perfect square; power series with f(0) = 1 always have a unique series square root with value 1 at 0` |


### Part P15 — PROBABILITY USES OF CONVOLUTION  (leaves 648..670)


#### P15.C01 Sums of independent variables  (leaves 648..658, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 648 | `cfbe1116` | `Rule` | `Sum of independent integer variables` | `P(X + Y = n) = sum_k P(X = k)*P(Y = n - k), the linear convolution of the probability mass functions; the support of the sum is the sumset of the supports` |
| 649 | `3020c6c0` | `Rule` | `Probability generating function: G_(X+Y)(z)` | `G_X(z)*G_Y(z); characteristic function phi_(X+Y)(t) = phi_X(t)*phi_Y(t); mean and variance add, and all cumulants add` |
| 650 | `abc551fb` | `Rule` | `n-fold convolution` | `the pmf of a sum of n iid variables is the n-th convolution power, computed by repeated squaring with O(log n) convolutions or by raising the transform to the n-th power (FFT length at least n*(support - 1) + 1)` |
| 651 | `d401a842` | `Rule` | `Dice counts` | `the number of ways to roll total s with 3 six-sided dice is the coefficient of z**s in (z + ... + z**6)**3: 1, 3, 6, 10, 15, 21, 25, 27, 27, 25, 21, 15, 10, 6, 3, 1 for s = 3..18, total 216 (verified)` |
| 652 | `6e649bc5` | `Rule` | `Closed families` | `Binomial(n,p) * Binomial(m,p) = Binomial(n+m,p); Poisson(lambda) * Poisson(mu) = Poisson(lambda + mu) (verified exactly with truncated series); NegativeBinomial(r,p) * NegativeBinomial(s,p) = NegativeBinomial(r+s,p); Geometric sums give negative binomial; Normal and Gamma(k, theta) (same theta) are closed in the continuous setting` |
| 653 | `3c82f98d` | `Rule` | `Bernoulli sums (Poisson-binomial)` | `the pmf of a sum of independent Bernoulli(p_i) variables is the coefficient vector of prod (1 - p_i + p_i*z); divide-and-conquer products with FFT give O(n log**2 n), the direct dynamic programme O(n**2); verified normalisation for 8 random p_i` |
| 654 | `83d0943b` | `Rule` | `Random walk` | `the position after n steps with step pmf f is f**(*n); the first-passage and return probabilities satisfy convolution (renewal-type) identities` |
| 655 | `68aab971` | `Rule` | `Renewal equation` | `u[n] = delta[n] + sum_(k=1..n) f[k]*u[n-k] (u the renewal sequence, f the inter-arrival pmf), i.e. U(z) = 1/(1 - F(z)); the defective case (sum f < 1) gives a finite expected number of renewals` |
| 656 | `85ec8dc9` | `Rule` | `Convolution and ruin or queueing recursions` | `discrete-time Lindley and ruin probabilities satisfy Volterra convolution equations; numerical solution by the same fast convolution (statement level)` |
| 657 | `2116f201` | `Rule` | `Lattice distribution modulo N` | `the pmf of (X + Y) mod N is the circular convolution of the residue pmfs; used in checksum, hashing and finite-group random walks (mixing time via the DFT eigenvalues of the step circulant)` |
| 658 | `3c09424d` | `Rule` | `Random walk on Z/N` | `with step pmf f the transition matrix is the circulant of f, with eigenvalues the DFT F_k; the distance to uniformity is bounded by (1/2)*sqrt(sum_(k != 0) abs(F_k)**(2t)) (Diaconis-Shahshahani upper bound lemma)` |


#### P15.C02 Compound distributions and recursions  (leaves 659..670, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 659 | `1238ab4f` | `Rule` | `Compound sum` | `S = X_1 + ... + X_N with N independent of the iid X_i; pmf g = sum_n P(N = n)*f**(*n), pgf G(z) = G_N(F(z)) (composition of generating functions)` |
| 660 | `c0dc1612` | `Rule` | `Compound Poisson pmf` | `g = e**(-lambda)*sum_n (lambda**n/n!)*f**(*n), pgf exp(lambda*(F(z) - 1)); the cumulants of S are lambda times the raw moments of the severity` |
| 661 | `99ec0e71` | `Rule` | `Panjer recursion (a,b,0 class)` | `for a claim-number law with p_k = (a + b/k)*p_(k-1), k >= 1, and a severity pmf f on {0,1,...} with f_0 = 0: g_0 = P(N = 0) and g_k = (1/(1 - a*f_0))*sum_(j=1..k) (a + b*j/k)*f_j*g_(k-j); O(k**2) for the first k values` |
| 662 | `73ead74a` | `Rule` | `Panjer class members` | `Poisson(lambda) is a = 0, b = lambda; Binomial(n,p) is a = -p/(1-p), b = (n+1)*p/(1-p) (verified the recursion reproduces the binomial pmf exactly for n = 4, p = 1/3); Negative binomial has a = 1 - p, b = (r - 1)*(1 - p) in the (r,p) convention` |
| 663 | `e7f4d77e` | `Rule` | `Panjer verification` | `for Poisson lambda = 3/2 and severity pmf (1/2, 1/3, 1/6) on {1,2,3} the recursion (scaled by e**(-lambda)) agrees exactly with sum_n lambda**n/n!*f**(*n) for k = 0..11 (verified with Fractions)` |
| 664 | `74a9f9f5` | `Rule` | `Fast compound distributions` | `the pgf form allows the compound pmf to be computed by FFT: take the FFT of f, evaluate G_N at each frequency, invert (Heckman-Meyers); the wrap-around error is controlled by choosing the length so that the tail beyond it is negligible` |
| 665 | `56ad8535` | `Rule` | `Mixed Poisson and thinning` | `a Poisson(lambda) variable thinned with retention probability p is Poisson(lambda*p); a compound of Poisson counts with Bernoulli marks splits into independent Poisson processes` |
| 666 | `6dcbf91a` | `Rule` | `Aggregate loss tails` | `FFT-based convolution has absolute error about the unit roundoff times the maximum of the pmf, so probabilities below about 1e-16 relative to the mode are not resolved; tail probabilities need exponential tilting or exact (NTT, rational) arithmetic (see the fallback part)` |
| 667 | `12b312d3` | `Rule` | `Convolution of discretised densities` | `for densities sampled with step h the Riemann sum h*sum f(kh)*g(t - kh) equals the exact convolution integral up to aliasing terms of the Fourier transforms at frequencies 2*pi/h, which are spectrally small for smooth (analytic) densities and of order h**2 at kinks (statement-level)` |
| 668 | `ab590a28` | `Rule` | `Sum of uniform variables` | `the sum of n iid Uniform{0,...,m} has pmf the coefficients of ((1 - z**(m+1))/(1 - z))**n, with closed form sum_j (-1)**j*C(n,j)*C(s - j*(m+1) + n - 1, n - 1) (inclusion-exclusion); central limit behaviour with variance n*m*(m+2)/12` |
| 669 | `8ef8f8c5` | `Rule` | `Edgeworth and Berry-Esseen` | `the pmf of a sum of n iid lattice variables with finite third moment is Gaussian within O(1/sqrt(n)) uniformly (Berry-Esseen with a constant below 0.48 for the cdf, Shevtsova); Edgeworth corrections add O(1/n) terms (statement from the literature)` |
| 670 | `4b051c7d` | `Rule` | `Large deviations for convolution powers` | `for the n-th convolution power at the point n*x, the exponential decay rate is given by the Legendre transform of the log moment generating function (Cramer), the basis for exponential tilting in tail computations` |


### Part P16 — DIRICHLET CONVOLUTION, CYCLOTOMIC IDEMPOTENTS AND SHORT EXACT MODULES  (leaves 671..714)


#### P16.C01 Dirichlet convolution of classical arithmetic functions (all identities machine-checked for n up to 60 or 120)  (leaves 671..688, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 671 | `19a71283` | `Rule` | `Arithmetic functions used` | `eps(n) = 1 if n = 1 else 0; 1(n) = 1; id(n) = n; id_k(n) = n**k; mu Moebius; phi Euler; tau(n) = number of divisors; sigma_k(n) = sum of d**k over d dividing n; lambda Liouville; Lambda von Mangoldt; omega(n) distinct prime factors; Omega(n) prime factors with multiplicity` |
| 672 | `f5f421ee` | `Rule` | `Moebius inversion` | `G = g * 1 holds iff g = G * mu, i.e. G(n) = sum_(d divides n) g(d) for all n iff g(n) = sum_(d divides n) mu(n/d)*G(d) (verified on random g, n <= 60)` |
| 673 | `5e5c4e3b` | `Rule` | `Basic inverse pair` | `1 * mu = eps (the Dirichlet inverse of 1 is mu, by the Dirichlet inverse recursion)` |
| 674 | `53f3e575` | `Rule` | `Euler totient` | `phi * 1 = id, equivalently phi = mu * id (sum_(d divides n) phi(d) = n; verified n <= 60)` |
| 675 | `d0b08716` | `Rule` | `Divisor functions` | `tau = 1 * 1 and sigma_k = id_k * 1, hence sigma = id * 1 and the inversions tau * mu = 1 and sigma * mu = id (verified)` |
| 676 | `4718897e` | `Rule` | `Jordan totient` | `J_k = mu * id_k counts k-tuples in (Z/n)**k with gcd of entries and n equal to 1; verified for k = 2, n < 20` |
| 677 | `7a96b006` | `Rule` | `Von Mangoldt` | `Lambda * 1 = log (sum_(d divides n) Lambda(d) = log n) and mu * log = Lambda (verified numerically)` |
| 678 | `36b3a16a` | `Rule` | `Liouville function` | `lambda * 1 = indicator of the squares (sum_(d divides n) lambda(d) = 1 if n is a perfect square, 0 otherwise; verified n <= 120)` |
| 679 | `c5c7d3e9` | `Rule` | `Squarefree kernel` | `mu**2 * 1 = 2**omega, i.e. the number of squarefree divisors of n is 2**omega(n) (verified n <= 120)` |
| 680 | `1963afe7` | `Rule` | `Ramanujan sum` | `c_q(n) = sum_(d divides gcd(q,n)) mu(q/d)*d = sum over k coprime to q of e**(2*pi*i*k*n/q); verified against the exponential sum for q <= 12, n <= 24` |
| 681 | `65082dd7` | `Rule` | `Dirichlet series of the standard functions (Re(s) large)` | `sum 1/n**s = zeta(s); sum mu(n)/n**s = 1/zeta(s); sum tau(n)/n**s = zeta(s)**2; sum sigma(n)/n**s = zeta(s)*zeta(s-1); sum phi(n)/n**s = zeta(s-1)/zeta(s); sum Lambda(n)/n**s = -zeta'(s)/zeta(s); sum lambda(n)/n**s = zeta(2*s)/zeta(s)` |
| 682 | `2a042d57` | `Rule` | `Inverse of a completely multiplicative function` | `if f is completely multiplicative then f**-1 = mu*f (pointwise product); verified for f(n) = n**2` |
| 683 | `aa63b0af` | `Rule` | `Euler product (Bell series) view` | `for multiplicative f and g the convolution has the Bell series (sum_a f(p**a)*x**a)*(sum_a g(p**a)*x**a) at every prime p; for 1 * 1 the series is 1/(1 - x)**2 giving tau(p**a) = a + 1` |
| 684 | `cfe3b415` | `Rule` | `Multiplicativity closure` | `f * g is multiplicative when f and g are, and the multiplicative functions form an abelian group under * with inverse computed prime by prime` |
| 685 | `057966ba` | `Rule` | `Values table n = 1..12 (n` | `tau, sigma, phi, mu): 1: 1, 1, 1, 1; 2: 2, 3, 1, -1; 3: 2, 4, 2, -1; 4: 3, 7, 2, 0; 5: 2, 6, 4, -1; 6: 4, 12, 2, 1; 7: 2, 8, 6, -1; 8: 4, 15, 4, 0; 9: 3, 13, 6, 0; 10: 4, 18, 4, 1; 11: 2, 12, 10, -1; 12: 6, 28, 4, 0 (computed from the definitions)` |
| 686 | `42f2e393` | `Rule` | `Unitary convolution` | `(f x g)(n) = sum over unitary divisors d of n (gcd(d, n/d) = 1) f(d)*g(n/d); it is commutative, associative, with unit eps; the unitary inverse of 1 is (-1)**omega(n) (verified n <= 60)` |
| 687 | `8d78b6b1` | `Rule` | `Dirichlet convolution as a matrix` | `the lower triangular (in divisor order) matrix [f(n/d) if d divides n] represents f *; products correspond to Dirichlet convolution and inverses to Dirichlet inverses, giving O(N log N) multiplications by the divisor sieve` |
| 688 | `f6383c84` | `Rule` | `Hyperbola method summary` | `sum_(n <= x) tau(n) = 2*sum_(a <= sqrt(x)) floor(x/a) - floor(sqrt(x))**2 (the identity from the hyperbola formula with f = g = 1; classical Dirichlet divisor problem)` |


#### P16.C02 Cyclotomic idempotents and short exact cyclic modules  (leaves 689..697, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 689 | `bd917d55` | `Rule` | `Fourier idempotents` | `in C[z]/(z**N - 1) the elements e_k = (1/N)*sum_(j=0..N-1) e**(-2*pi*i*j*k/N)*z**j are orthogonal idempotents summing to 1; convolving with e_k extracts the k-th Fourier component` |
| 690 | `4c380627` | `Rule` | `Primitive idempotents over Q` | `Q[z]/(z**N - 1) has one primitive idempotent per divisor d of N (one per cyclotomic factor Phi_d); for N = 4 they are e_1 = (1 + z + z**2 + z**3)/4, e_2 = (1 - z + z**2 - z**3)/4 and e_4 = (1 - z**2)/2 (verified: each is idempotent, products vanish, sum 1)` |
| 691 | `6505a942` | `Rule` | `CRT reconstruction coefficients` | `the reconstruction of a polynomial from its residues modulo the cyclotomic factors uses these idempotents, so the final additions of a Winograd short cyclic convolution have the matrix of the idempotents (all entries in (1/N)*Z)` |
| 692 | `5a808bf1` | `Rule` | `Cyclic length 2 with 2 multiplications` | `with m1 = (a0 + a1)*(b0 + b1) and m2 = (a0 - a1)*(b0 - b1): c0 = (m1 + m2)/2 and c1 = (m1 - m2)/2 (verified); the halving can be folded into the precomputed filter transform` |
| 693 | `7ee29fcc` | `Rule` | `Cyclic length 3 with 4 multiplications` | `with r1 = (a0 + a1 + a2)*(b0 + b1 + b2) (modulo z - 1) and, for x = a - a2 and y = b - b2 componentwise on the first two entries, m0 = x0*y0, m1 = x1*y1, m2 = (x0 + x1)*(y0 + y1) giving the residue modulo z**2 + z + 1 as (m0 - m1) + (m2 - m0 - 2*m1)*z; reconstruction c = r1/3 * (1, 1, 1) + (s0, s1, 0) - mean(s0, s1, 0)*(1, 1, 1) (verified, 4 multiplications versus 9)` |
| 694 | `93c1b120` | `Rule` | `Cyclic length 4 with 5 multiplications` | `residues modulo z - 1, z + 1 and z**2 + 1 take 1, 1 and 3 multiplications (the last by the Gauss/Karatsuba 3-multiplication identity for complex products); c = ((r1 + r2)/4 + r3_0/2, (r1 - r2)/4 + r3_1/2, (r1 + r2)/4 - r3_0/2, (r1 - r2)/4 - r3_1/2) (verified, 5 versus 16 multiplications)` |
| 695 | `9bbac2d4` | `Rule` | `Cyclic length N = 2**k` | `the factorisation z**N - 1 = (z - 1)(z + 1)(z**2 + 1)...(z**(N/2) + 1) gives 1 + 1 + 3 + 7 + ... + (N - 1) multiplications (2*d - 1 for the factors of degree d = 1, 1, 2, 4, ..., N/2); total 2*N - (k + 1), matching Winograd's bound 2*n - d(n) for n = 2**k (d(n) = k + 1)` |
| 696 | `37e8c644` | `Rule` | `Negacyclic length 2 (complex multiplication)` | `modulo z**2 + 1 the product (x0 + x1*z)(y0 + y1*z) takes 3 multiplications by Gauss (verified earlier for the complex product); modulo z**4 + 1 over Q the product needs 7 (irreducible factor of degree 4)` |
| 697 | `650f81e9` | `Rule` | `Why the idempotent bookkeeping matters` | `Winograd modules of lengths 2, 3, 4 and 5 are tabulated with pre-additions on the inputs, a diagonal scaling of the filter, and post-additions with idempotent coefficients; in the WFTA the filter-side scalings are precomputed constants` |


#### P16.C03 Counting formulas for block convolution and Toom tables  (leaves 698..703, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 698 | `a7473f2e` | `Rule` | `Block counts` | `overlap-add with block length L over n_x samples uses ceil(n_x/L) blocks; overlap-save with window N = L + M - 1 over the full output length n_x + M - 1 uses ceil((n_x + M - 1)/L) windows (n_x = 100, L = 8, M = 5: 13 and 13; n_x = 37, L = 3, M = 7: 13 and 15; n_x = 64, L = 16, M = 5: 4 and 5)` |
| 699 | `ce44e7cd` | `Rule` | `Total outputs` | `overlap-add produces n_x + M - 1 samples including the filter tail of M - 1 samples; overlap-save in streaming mode drops the tail unless the input is padded with M - 1 zeros` |
| 700 | `45587900` | `Rule` | `Toom-3 multiplication counts for n = 3**k pieces recursively` | `5**k products versus 9**k for the schoolbook (k = 1..5: 5, 25, 125, 625, 3125 versus 9, 81, 729, 6561, 59049)` |
| 701 | `4992f086` | `Rule` | `Toom-4 multiplication counts for n = 4**k` | `7**k products versus 16**k (k = 1..3: 7, 49, 343 versus 16, 256, 4096)` |
| 702 | `8a565d79` | `Rule` | `Toom-k exponent versus Karatsuba composition` | `three levels of Karatsuba give 27 products for 8 pieces (exponent 1.585); one level of Toom-3 plus one of Toom-2 gives 15 products for 6 pieces (exponent 1.511 at that size); mixed schemes are chosen by measured cost` |
| 703 | `a847524b` | `Rule` | `Unbalanced Toom counts` | `toom32 (3 x 2 pieces) 4 products, toom43 (4 x 3 pieces) 6 products, toom42 (4 x 2 pieces) 5 products; in general k + l - 1 products for k x l pieces` |


#### P16.C04 Winograd minimal filtering F(m,r): further exact matrices (points 0, 1, -1, 2, ..., infinity; all verified exactly on random tiles)  (leaves 704..709, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 704 | `0e3e5891` | `Rule` | `F(2,2) (points 0, 1, infinity)` | `A**T = (1,1,0),(0,1,1); G = (1,0),(1,1),(0,1); B**T = (1,-1,0),(0,1,0),(0,-1,1); 3 multiplications for 2 outputs of a 2-tap filter (versus 4), the Karatsuba form of the correlation` |
| 705 | `78776b94` | `Rule` | `F(3,2) (points 0, 1, -1, infinity)` | `A**T = (1,1,1,0),(0,1,-1,0),(0,1,1,1); G = (1,0),(1,1),(1,-1),(0,1); B**T = (1,0,-1,0),(0,1/2,1/2,0),(0,-1/2,1/2,0),(0,-1,0,1); 4 multiplications for 3 outputs of a 2-tap filter (versus 6)` |
| 706 | `134c90c5` | `Rule` | `F(3,3) (points 0, 1, -1, 2, infinity)` | `A**T = (1,1,1,1,0),(0,1,-1,2,0),(0,1,1,4,1); G = (1,0,0),(1,1,1),(1,-1,1),(1,2,4),(0,0,1); B**T = (1,-1/2,-1,1/2,0),(0,1,1/2,-1/2,0),(0,-1/3,1/2,-1/6,0),(0,-1/6,0,1/6,0),(0,2,-1,-2,1); 5 multiplications for 3 outputs of a 3-tap filter (versus 9)` |
| 707 | `d0393e49` | `Rule` | `F(2,5) (points 0, 1, -1, 2, -2, infinity)` | `A**T = (1,1,1,1,1,0),(0,1,-1,2,-2,1); G = Vandermonde rows (1,p,p**2,p**3,p**4) for p = 0, 1, -1, 2, -2 and (0,0,0,0,1); B**T = (1,0,-5/4,0,1/4,0),(0,2/3,2/3,-1/6,-1/6,0),(0,-2/3,2/3,1/6,-1/6,0),(0,-1/12,-1/24,1/12,1/24,0),(0,1/12,-1/24,-1/12,1/24,0),(0,4,0,-5,0,1); 6 multiplications for 2 outputs of a 5-tap filter (versus 10)` |
| 708 | `bf86cfa9` | `Rule` | `Scaling convention of the generic matrices above` | `G holds the plain Vandermonde evaluation rows and B**T holds the inverse-Vandermonde transpose (all fractions in B**T); the published F(2,3) and F(4,3) forms move the fractions into G; both give identical outputs` |
| 709 | `abd8dda3` | `Rule` | `Generating any F(m,r)` | `choose m + r - 2 distinct finite points and infinity, build the evaluation matrices E_a (m columns), E_b (r columns) and V = Vandermonde of size m + r - 1; then A**T = E_a**T, G = E_b, B**T = (V**-1)**T; the algorithm is exact over Q and verified by multiplying with random integer tiles` |


#### P16.C05 Generating-function convolution identities  (leaves 710..714, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 710 | `0013ccc3` | `Rule` | `Geometric kernels: (a**k) * (b**k)` | `(a**(n+1) - b**(n+1))/(a - b) for a != b (verified for a = 3, b = 5) and (n + 1)*a**n for a = b` |
| 711 | `b60542c2` | `Rule` | `Repeated summation` | `the k-fold convolution of the all-ones sequence is C(n + k - 1, k - 1) (verified for k = 4: 1, 4, 10, 20, ...) and the first convolution gives n + 1; the triple convolution of ones is the triangular numbers C(n + 2, 2)` |
| 712 | `c5787021` | `Rule` | `Euler's partition product` | `the partition numbers are the coefficients of prod_(k >= 1) 1/(1 - z**k); computed by successive cumulative sums with stride k (verified p(0..10) = 1, 1, 2, 3, 5, 7, 11, 15, 22, 30, 42)` |
| 713 | `5b85e2ef` | `Rule` | `Convolution with the cumulative-sum filter` | `x * u (u = all ones) is the running total, x * (1, -1) the difference, and the two are inverse operations on causal sequences` |
| 714 | `81ba21df` | `Rule` | `Convolution of alternating and geometric sequences` | `(-1)**k * (-1)**k = (-1)**n*(n + 1); a * b generally keeps the supports additive; the generating function view is 1/((1 + z)**2) = sum (-1)**n*(n + 1)*z**n` |


### Part P17 — FALLBACK AND APPROXIMATION METHODS: DISCRETE CONVOLUTION  (leaves 715..820)


#### P17.C01 Diagnosis and algorithm selection  (leaves 715..723, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 715 | `86b0fda3` | `Rule` | `Selection by lengths and structure` | `direct for min(P,Q) of a few tens or sparse kernels; Karatsuba/Toom or Winograd tiles for small dense kernels in exact arithmetic; FFT (overlap-add or partitioned) for medium to large kernels in floating point; NTT with CRT or Kronecker plus big-integer multiplication for exact large integer or modular data; structured methods (separable, recursive, low-rank, FMM) when the kernel has structure; decision order follows these criteria in turn` |
| 716 | `dc7a41b5` | `Rule` | `Count-model crossover, equal lengths (real flops, 5*N*log2 N per complex FFT, three FFTs plus 6*N for the pointwise product, direct 2*n**2)` | `FFT convolution beats direct from n = 127 with complex FFTs and from n = 60 when real-input transforms halve the FFT cost (machine-evaluated model; measured library crossovers are higher because of memory traffic and vectorised direct loops, typically 50 to 200)` |
| 717 | `7737dd8a` | `Rule` | `Count-model crossover, long signal with Q-tap filter (overlap-add, best power-of-two N, filter transform amortised, two FFTs plus 6*N per block)` | `FFT beats direct 2*Q flops per output from Q = 54 (N = 512, 107.1 versus 108) with complex FFTs and from Q = 23 (N = 128, 45.9 versus 46) with the real-input halving; at Q = 32 the model FFT cost is 97.8 flops per output against 64 for direct` |
| 718 | `6fae1e6d` | `Rule` | `Karatsuba crossover in the count model` | `first n where full-recursion Karatsuba undercuts schoolbook is 2, 8 and 16 for addition-to-multiplication cost ratios alpha = 0.25, 0.5 and 1.0 (see Karatsuba chapter); the optimal recursion floor for n = 1024 is 2 to 4 in the model, 16 to 64 words on real machines` |
| 719 | `49e1e63a` | `Rule` | `Precision criterion` | `the double-precision FFT product is trustworthy for integer data only while c1*eps*log2(N)*\|\|a\|\|_2*\|\|b\|\|_2 stays below 1/2 (the error law below), i.e. \|\|a\|\|_2*\|\|b\|\|_2*log2(N) well below 2**52; beyond that choose digit splitting, multi-prime NTT or direct integer arithmetic; if data are floating point and componentwise relative accuracy is required (tails, positive data spanning many decades) FFT is unsuitable and only direct or structured methods keep relative accuracy` |
| 720 | `26ce569d` | `Rule` | `Componentwise relative accuracy` | `direct summation of nonnegative terms has relative error at most gamma_n = n*eps/(1 - n*eps) for every output, while FFT convolution has absolute error about eps*log2(N)*norms and loses all relative accuracy in small coefficients: for a = b = (0.5**k, k < 64) the FFT relative error at lag 20, 40, 62, 80, 100, 120 is 2.8e-13, 4.4e-7, 2.3, 5.2e5, 1.4e12, 8.1e18 while direct summation is exact (measured)` |
| 721 | `bbd1bc4a` | `Rule` | `Memory and latency criteria` | `partitioned convolution when latency must stay below the block size, in-place or FFT tiling when memory is limited; Winograd needs alpha**2 times the filter storage` |
| 722 | `60cc6c0a` | `Rule` | `Selection by kernel structure` | `separable (rank 1) kernels use two 1D passes; low rank r uses r separable terms; sums of exponentials or rational transfer functions use recurrences; smooth kernels with far-field low rank use hierarchical or FMM-type products; sparse kernels use direct or hashing methods` |
| 723 | `96527ebf` | `Rule` | `Failure cases of the FFT method` | `wrap-around if the transform length is below P + Q - 1; loss of integer exactness when 2*t + log2(N) for t-bit uniform digits approaches about 50 (measured: passes at 2*t + log2(N) = 48, fails at 52); denormal slowdowns for pmfs with tiny tails; sizes with large prime factors needing Bluestein or Rader; catastrophic loss of relative accuracy in small outputs` |


#### P17.C02 Floating-point FFT convolution: error laws, digit splitting and compensated variants  (leaves 724..739, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 724 | `c759999f` | `Rule` | `Error law` | `the computed FFT convolution satisfies max_k abs(c_hat[k] - c[k]) <= c1*eps*log2(N)*\|\|a\|\|_2*\|\|b\|\|_2 with a modest constant; the measured ratio of the maximum error to eps*log2(2n)*\|\|a\|\|_2*\|\|b\|\|_2 is 0.13 to 0.26 for uniform integer data of size 64 to 4096 (eps = 2**-53; pure-Python double FFT)` |
| 725 | `cdd164f2` | `Rule` | `Exactness criterion` | `integer coefficients are recovered exactly by rounding iff the maximum error is below 1/2; with digits uniform on [0, 2**t) the measured maximum errors (pure-Python double FFT) are: N = 256: 0.001 (t = 18), 0.0195 (t = 20), 0.5 (t = 22); N = 1024: 0.0049, 0.0938, 2.0; N = 4096: 0.0391, 0.5625 (fails), 12.0; N = 16384: 0.1875, 2.5 (fails), 56.0; each two extra bits multiply the error by about 16 to 20` |
| 726 | `3c80a695` | `Rule` | `Passing digit sizes from the measurements (uncentred uniform digits, error below 1/2)` | `t = 20 for N = 256 and 1024 and t = 18 for N = 4096 and 16384; for larger N the passing size falls roughly one bit per 4 to 8-fold increase in N; keep a margin of at least a factor 10 below the 0.5 threshold` |
| 727 | `79d95f50` | `Rule` | `Centred digits` | `representing digits in [-2**(t-1), 2**(t-1)) instead of [0, 2**t) reduces the error by a factor of 16 to 64 in the measurements (N = 4096, t = 20: 0.0078 against 0.56; N = 16384, t = 22: 0.28 against 56), gaining about 2 bits of digit size, because the mean (DC) component no longer dominates the norms` |
| 728 | `4b6c4f66` | `Rule` | `Digit splitting for large coefficients` | `split each coefficient into base-2**t digits, convolve digit sequences pairwise (s digits give s**2 products, or 2*s - 1 with the Karatsuba-type scheme of convolving sums of digit sequences) and recombine with shifts; the number of FFTs is 2*s forward and 2*s - 1 or s**2 inverse` |
| 729 | `37413bcc` | `Rule` | `Modular convolution by 15-bit splitting` | `for modulus p below 2**30 split a = a0 + 2**15*a1 and b likewise, four real convolutions (three with Karatsuba) of 15-bit digits give the exact product after rounding; verified exact for n = 2048 and p = 998244353 with maximum pre-rounding deviation 2.4e-4` |
| 730 | `5e6049eb` | `Rule` | `Packing two real transforms` | `a and b real can be transformed with one complex FFT of a + i*b and separated by the Hermitian symmetry; the four digit convolutions of a modular product then need two forward and two inverse complex FFTs (statement-level; standard in competitive-programming and Python big-integer libraries)` |
| 731 | `d84301f6` | `Rule` | `Compensated and error-free variants` | `Dekker-Veltkamp splitting and two-product transformations make pointwise products and summations error free at twice the working precision (double-double), multiplying the FFT cost by a small constant; used for high-accuracy or verified polynomial multiplication (statement level)` |
| 732 | `a7fb9993` | `Rule` | `Higher-precision FFT multiplication` | `with p-bit floating point (p >> 53) the digit size is chosen from p and N, with (p - log2(N) - 8)/2 a conservative guide (15 bits for p = 53 and N = 2**14 against 18 measured); arbitrary-precision libraries run the same algorithm with this choice (statement of the standard design)` |
| 733 | `d6974d34` | `Rule` | `Accuracy of twiddle factors` | `error of the convolution grows like the twiddle error times log2(N); tables with correct rounding (or recurrence-free evaluation) keep the bound; recursive twiddle recurrences degrade it to O(N*eps)` |
| 734 | `a2bfc3b9` | `Rule` | `Alternative to double FFT for exactness` | `number-theoretic transforms over several word-size primes with CRT reconstruction (T10) have no rounding error, with cost about 3 transforms per prime and enough primes so that their product exceeds N*max(a)*max(b)` |
| 735 | `895a4bc8` | `Rule` | `Required number of primes` | `coefficients bounded by M = min(P,Q)*A*B need primes with product above M (above 2*M for signed data); for 32-bit unsigned inputs and N up to 2**20 one has M < 2**84 and three 31-bit primes (product about 2**93) suffice; for 64-bit inputs and N up to 2**20, M < 2**148 and three 62-bit primes (product about 2**186) suffice` |
| 736 | `4abba3fe` | `Rule` | `Error estimate for a posteriori control` | `run the convolution with two different digit splittings or transform sizes and compare (disagreement above 1e-3 signals trouble); or compute the maximum deviation of the pre-rounding values from the nearest integers (it estimates the error; here 2.4e-4 for the modular example)` |
| 737 | `ee93e4ad` | `Rule` | `FFT convolution of long positive sequences with small tails` | `remedy by exponential tilting, since tilting by theta commutes with convolution ((p * q) scaled by e**(theta*k) equals the convolution of the scaled sequences, verified exactly), so a tilt that moves the mass of the target tail to the middle of the pmf restores relative accuracy at that point; the result is untilted afterwards` |
| 738 | `4ff2244a` | `Rule` | `Log-domain convolution` | `computing log of the convolution of log-pmfs by logsumexp keeps relative accuracy but costs O(N**2); used only for short sequences (statement level)` |
| 739 | `b248fab1` | `Rule` | `Scaling and normalisation` | `dividing inputs by their max norms and multiplying back avoids overflow for extreme dynamic ranges; blockwise scaling per overlap-add block limits the dynamic range inside each transform` |


#### P17.C03 Exact-structure shortcuts and sparse convolution  (leaves 740..747, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 740 | `1f9daac8` | `Rule` | `Sparse convolution by dictionary` | `for inputs with s_a and s_b nonzeros the product costs s_a*s_b multiplications and an associative-array merge; preferable to FFT when s_a*s_b is below about N*log2(N) times a constant (statement-level rule)` |
| 741 | `58c5be9f` | `Rule` | `Output-sensitive sparse nonnegative convolution` | `Las Vegas algorithms of cost O(t*log**2 n) for t nonzeros in the output (Cole-Hariharan 2002), improved to near-linear in t by Nakos and Bringmann-Fischer-Nakos (statement-level); based on hashing indices modulo random primes and recovering supports by dense FFT convolutions of small size` |
| 742 | `55b75fa0` | `Rule` | `Exponential-sum kernels` | `if h[m] = sum_(j=1..r) c_j*lam_j**m for m >= 0 then the causal convolution is y[n] = sum_j c_j*s_j[n] with s_j[n] = lam_j*s_j[n-1] + x[n], r recurrences and 2*r multiplications per sample independent of the kernel length (verified exactly for r = 3, n = 25); equivalent to an IIR state-space realisation` |
| 743 | `7ec68a28` | `Rule` | `Hankel rank and state dimension` | `the order of the minimal recursive realisation of a causal kernel equals the rank of the Hankel matrix [h[i + j + 1]] (Kronecker; Ho-Kalman realisation); for the 3-exponential kernel the exact Hankel rank is 3 (verified)` |
| 744 | `0c18d07a` | `Rule` | `Exponential-sum approximation of general kernels` | `a smooth or algebraic kernel is approximated to tolerance eps on [1, N] by an exponential sum with O(log(1/eps)*log N) terms (Beylkin-Monzon, Prony-type fits), converting the convolution to O(N*r) recurrences with r of that order (statement level; stability depends on pole placement)` |
| 745 | `21326b94` | `Rule` | `Piecewise-constant and piecewise-polynomial kernels` | `a box or piecewise-polynomial kernel is a finite difference operator times a cumulative sum, giving O(1) or O(degree) operations per sample (box cascade chapter)` |
| 746 | `25e9e2e7` | `Rule` | `Gaussian approximation by recursive filters` | `causal and anticausal recursions of order 3 to 5 (Deriche, Young-van Vliet, Alvarez-Mazorra) with cost independent of sigma and accuracy improving with the order (statement-level)` |
| 747 | `08c67b64` | `Rule` | `Lifting-style and structured kernels` | `kernels that factor as products of short filters (cascade or Kronecker structure) cost the sum of factor lengths per output (for example (1 + z)**m as m passes of length 2, or z-transform factorisations into minimum-phase sections)` |


#### P17.C04 Low-rank, hierarchical, multipole and butterfly methods for non-uniform and smooth kernels  (leaves 748..756, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 748 | `aaa3a85f` | `Rule` | `Low-rank off-diagonal blocks` | `for smooth or asymptotically smooth kernels the off-diagonal blocks of a Toeplitz or general kernel matrix have small numerical rank; for a 64 x 64 block separated by 64 from the diagonal the numerical rank at tolerance 1e-8 / 1e-12 is 5 / 8 for the kernel 1/m, 1 / 1 for exp(-m/20), 6 / 8 for 1/(1 + m**2) and 64 / 64 for a random kernel (measured by pivoted elimination)` |
| 749 | `0634b09a` | `Rule` | `Chebyshev (interpolation-based) far-field expansion` | `K(x,y) ~ sum_i l_i(x)*K(x_i,y) with l_i the Lagrange polynomials at p Chebyshev nodes of the source box; for 1/(x - y) with x in [-1,1] and y in [3,5] the maximum relative error is 5.7e-2, 1.6e-3, 4.8e-5, 1.4e-6, 3.9e-8, 1.2e-9 for p = 2, 4, 6, 8, 10, 12 (measured), geometric convergence: the error falls about 34-fold per two extra nodes (ratio about 0.17 per node)` |
| 750 | `fd82bb91` | `Rule` | `HODLR and H-matrix products` | `recursively partitioning the kernel matrix into low-rank off-diagonal blocks and dense diagonal blocks gives matrix-vector products in O(r*n*log n) operations with rank r set by the tolerance; the same structure supports fast direct solvers` |
| 751 | `a6e13f96` | `Rule` | `Fast multipole method (FMM)` | `for sums sum_j q_j*K(x_i - y_j) with Coulomb/harmonic or Gaussian kernels at arbitrary (non-uniform) points, hierarchical box decompositions with multipole and local expansions reduce cost to O(N) or O(N log(1/eps)) with accuracy controlled by the expansion order p (error roughly proportional to rho**p with rho set by the well-separatedness criterion; statement level)` |
| 752 | `ca74cb64` | `Rule` | `Fast Gauss transform` | `for Gaussian kernel sums at scattered points, Hermite-series expansions with the (improved) fast Gauss transform need a number of expansion terms growing like p**d in d dimensions, which restricts practical use to small d (statement level)` |
| 753 | `c6260baf` | `Rule` | `Non-uniform convolution by NUFFT` | `a convolution of scattered samples with a smooth kernel is computed by spreading to a grid, one FFT convolution and interpolating back (NUFFT types 1, 2, 3 in T02), cost O(N + M log M) with accuracy set by the spreading kernel (exponential of semicircle, Kaiser-Bessel)` |
| 754 | `1cd7d936` | `Rule` | `Butterfly factorisation for oscillatory kernels` | `matrices whose blocks are low rank after a suitable Fourier-type reordering (kernels like exp(i*w(x,y))) are applied with O(N log N) butterfly factors (complementary low-rank property; statement level)` |
| 755 | `3348de75` | `Rule` | `Toeplitz matrices as hierarchical matrices` | `a Toeplitz matrix generated by a smooth or asymptotically smooth kernel has low-rank off-diagonal blocks (HODLR structure, measured ranks above), so hierarchical matrix-vector products and solvers apply (statement level)` |
| 756 | `8ea7b67d` | `Rule` | `Choice rule among the three` | `use FFT when the kernel is stationary on a regular grid; use FMM/H-matrix when points are scattered or the kernel is smooth but not stationary; use NUFFT when the geometry is a regular kernel with non-uniform samples; use butterfly for oscillatory kernels` |


#### P17.C05 Approximate and randomised convolution  (leaves 757..763, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 757 | `0fa242e9` | `Rule` | `Truncated spectral (band-limited) approximation` | `keep only the K largest DFT coefficients of the kernel; the convolution then costs one FFT, K multiplications and one inverse FFT, with error bounded by the l2 mass of the discarded coefficients (Parseval)` |
| 758 | `81d7e182` | `Rule` | `Tensor sketch of convolutions (Pham-Pagh)` | `the count sketch of the outer product u (x) v with hash (h1(i) + h2(j)) mod D and sign s1(i)*s2(j) equals the circular convolution of the two count sketches of u and v (verified exactly), so polynomial-kernel features are sketched in O(d + D log D)` |
| 759 | `7363d290` | `Rule` | `Compressed matrix multiplication (Pagh)` | `the product A*B of sparse matrices is sketched as a sum of circular convolutions of count sketches of columns and rows, recovering heavy entries in O(N + nnz*log N) after FFT (statement level)` |
| 760 | `77e04c71` | `Rule` | `Random Fourier-type approximations` | `convolution with a shift-invariant kernel inside an attention or kernel layer is replaced by random features (Rahimi-Recht) with error O(1/sqrt(D)) in D features (statement level)` |
| 761 | `be1cb042` | `Rule` | `Low-rank plus sparse kernel decomposition` | `split a kernel into a smooth part (low rank) and a localized part (sparse); apply the smooth part by SVD or Chebyshev and the sparse part directly` |
| 762 | `bf2304e8` | `Rule` | `Truncated or short kernels` | `for a rapidly decaying kernel keep the central M taps; the output error in the maximum norm is at most (l1 mass of the discarded taps) times the maximum of the data` |
| 763 | `f0e441ea` | `Rule` | `Subsampled and multiscale approximation` | `convolution with a very wide smooth kernel is evaluated on a downsampled signal (Gaussian pyramid) and interpolated, giving error governed by the aliasing of the discarded band (statement level)` |


#### P17.C06 Short, middle and truncated products (Mulders, transposition)  (leaves 764..772, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 764 | `62c92e09` | `Rule` | `Short product in the fallback part` | `the first n coefficients of the product of two length-n polynomials (power series product mod z**n); Mulders' algorithm splits at k > n/2: low n coefficients = (a0*b0 full product of the first k terms) + z**k*(short(a0, b1) + short(a1, b0)) with short products of size n - k (verified correct for n = 3, 8, 17, 64, 100)` |
| 765 | `fc9488b0` | `Rule` | `Mulders cost law` | `with M(n) = n**a the short product costs about r*M(n) where r = x**a/(1 - 2*(1 - x)**a) minimised over the split fraction x = k/n; r = 0.8078 at x = 0.694 for a = log2(3), 0.8881 at x = 0.775 for a = log3(5) (Toom-3), and 0.5 for a = 2 (schoolbook; machine-evaluated)` |
| 766 | `90d57645` | `Rule` | `Count-model short product with Karatsuba leaves (schoolbook below 5 terms, optimal split per size by dynamic programming)` | `short-product count over full-Karatsuba count is 0.701, 0.718, 0.722, 0.723, 0.723 for n = 16, 64, 256, 1024, 4096 (exact multiplication counts)` |
| 767 | `c6cfabbd` | `Rule` | `Use of short products` | `Newton iteration for reciprocal and quotient needs only the low half of products (division, square root, series exp), and fast modular reduction (Barrett, Montgomery) needs the high or low half of products; the saving is a constant factor 0.7 to 0.8 below the Karatsuba range and tends to 1 in the FFT range (where truncation barely helps)` |
| 768 | `b775320c` | `Rule` | `Middle product in the fallback part` | `the middle n coefficients of the product of a length 2n - 1 vector and a length n vector equal the Toeplitz matrix-vector product; by the transposition principle it costs M(n) and not M(2n); Karatsuba transposes to the 3-multiplication Toeplitz formula m1 = t1*(v0 + v1), m2 = (t0 - t1)*v1, m3 = (t2 - t1)*v0 with y0 = m1 + m2 and y1 = m1 + m3 (verified)` |
| 769 | `7ad22f3d` | `Rule` | `Middle-product Newton iteration (Hanrot-Quercia-Zimmermann)` | `replacing the full products inside Newton inversion and division by middle products and reusing transforms lowers the constant in front of M(n) for power series inversion and division in the FFT range (statement from the paper)` |
| 770 | `dbbe9f15` | `Rule` | `Balanced FFT middle product` | `with transform length N = 2n - 1 (cyclic wrap) the middle product needs only transforms of length 2n - 1 for both operands instead of 3n - 2, because the wrapped coefficients are not used (the wrap-around falls exactly in the discarded part)` |
| 771 | `7b49bd95` | `Rule` | `High short product and truncated multiplication of integers` | `the top n digits of a product of two n-digit numbers (with an error bounded by a few units in the last place) cost about 0.8 to 1.0 times the full product at Karatsuba sizes and are used in floating-point multiplication (MPFR) with proved error bounds (statement level)` |
| 772 | `93d19e91` | `Rule` | `Squaring` | `a squaring costs about 2/3 of a product in the FFT range (two transforms instead of three) and 2/3 to 4/5 in Karatsuba/Toom ranges` |


#### P17.C07 Mixed-precision and quantised convolution error laws  (leaves 773..780, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 773 | `a331b303` | `Rule` | `Quantisation noise law` | `uniform rounding with step Delta contributes error variance Delta**2/12; for a K-term dot product with independent activations x (variance sx**2) and weights w (variance sw**2) the output error variance is K*(sw**2*Dx**2 + sx**2*Dw**2)/12 to first order; measured 0.00598 versus predicted 0.00595 (ratio 1.005) for K = 64, int8 symmetric with 3-sigma clipping, relative rms error 1.9 percent` |
| 774 | `69497b97` | `Rule` | `Signal-to-quantisation-noise` | `for a b-bit uniform quantiser covering plus or minus 3 sigma of a Gaussian signal the step is 6*sigma/2**b, the noise variance 3*sigma**2/4**b and the SQNR 4**b/3, i.e. 6.02*b - 4.77 dB (43.3 dB at b = 8) ignoring clipping; a convolution passes the input SQNR through (noise power adds with the kernel energy on both signal and noise)` |
| 775 | `ff0ba45d` | `Rule` | `int8 accumulation` | `products of two int8 values need 15 bits and a K-term sum needs 15 + ceil(log2(K)) bits; int32 accumulators are exact as long as 127*127*K < 2**31, i.e. K up to 133143 (computed); the only errors are then the quantisation of inputs and the final requantisation` |
| 776 | `586d055b` | `Rule` | `fp16 accumulation` | `naive summation of K positive values in half precision (eps = 4.9e-4) has relative error growing like K*eps/2 in the worst case (measured 1.4e-3, 4.6e-3, 4.2e-3 for K = 256, 1024, 4096) while pairwise summation and Kahan summation keep about eps/2 (measured 3.9e-4, 2.5e-4, 2.9e-4); accumulate in fp32 whenever K exceeds about 100` |
| 777 | `f4b7a923` | `Rule` | `Summation error bounds` | `naive gamma_(K-1) = (K - 1)*eps/(1 - (K - 1)*eps) times the sum of absolute values; pairwise ceil(log2 K)*eps; Kahan about 2*eps + O(K*eps**2); block-wise (blocks of 32 to 64 elements accumulated naively, then added pairwise) is the usual high-performance compromise` |
| 778 | `8aa98e50` | `Rule` | `Winograd with low precision` | `the transform matrix magnitudes (up to 8 for F(4,3) and 32 for F(6,3)) amplify the rounding of the operands, so F(4x4,3x3) in fp16 is not safe while F(2x2,3x3) is (measured and reported in the literature); integer Winograd needs wider accumulators and scaled G` |
| 779 | `bf111850` | `Rule` | `Stochastic rounding` | `rounding up or down with probability proportional to the fractional part makes the rounding error unbiased, so the summation error grows like sqrt(K)*eps instead of K*eps (statement-level; used in low-precision training)` |
| 780 | `a97578de` | `Rule` | `Block floating point and shared-exponent formats` | `a block of K values shares one exponent; the dot-product error is dominated by the largest element of each block, with quantisation variance Delta_block**2/12 per element (same law as above with Delta set by the block maximum)` |


#### P17.C08 Polyphase, Farrow and FIR decomposition schemes  (leaves 781..791, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 781 | `bcb2c649` | `Rule` | `Polyphase decomposition` | `H(z) = sum_(p=0..M-1) z**(-p)*H_p(z**M) with H_p the subsequences h[M*m + p]; a filter followed by decimation by M equals the sum of M sub-filters operating at the low rate on the input phases (verified exactly for M = 3, 30-sample input, 10-tap filter), reducing the multiplications by the factor M` |
| 782 | `90665469` | `Rule` | `Noble identities` | `decimation by M followed by a filter G(z) equals the filter G(z**M) followed by decimation; interpolation by L preceded by G(z) equals G(z**L) preceded by interpolation; they let filters be moved to the lower rate` |
| 783 | `f98c1179` | `Rule` | `Interpolation (upsampling by L) with polyphase filters` | `L sub-filters of length Q/L produce the L output phases, each output sample needing Q/L multiplications instead of Q (zeros are never multiplied)` |
| 784 | `fb5e0d67` | `Rule` | `Rational rate conversion L/M` | `the polyphase filter bank with L phases of length Q/L evaluated only at the required phases; cost Q/L per output sample; the polyphase index sequence is (n*M) mod L` |
| 785 | `739c4359` | `Rule` | `Two-stage and multistage decimation` | `decimation by M = M1*M2 with a cascade of two filters needs far fewer taps in total than the single filter because the transition bands of the first stage relax (design statement; the saving grows with M)` |
| 786 | `4af9964b` | `Rule` | `Farrow structure` | `a fractional-delay interpolator with polynomial dependence on the delay mu is y(n + mu) = sum_(k=0..K) mu**k*(c_k * x)[n], K + 1 fixed FIR filters evaluated once and a Horner evaluation in mu; the cubic Lagrange filters on the four samples x[-1], x[0], x[1], x[2] have coefficient matrix rows (0,1,0,0), (-1/3,-1/2,1,-1/6), (1/2,-1,1/2,0), (-1/6,1/2,-1/2,1/6) (verified exactly against Lagrange interpolation at mu = 1/3, 3/4, 1/10)` |
| 787 | `380ae297` | `Rule` | `Farrow advantage` | `a time-varying delay mu changes without redesign or filter-bank switching: cost K + 1 FIR filters plus K multiplications per sample, independent of the delay resolution` |
| 788 | `83f75eda` | `Rule` | `FIR decomposition by frequency-response masking` | `a sharp narrow-transition filter is built from a sparse (interpolated) prototype with all zeros stuffed by L and two masking filters; total taps are far fewer than a direct design (design statement)` |
| 789 | `192f7ba9` | `Rule` | `Half-band and Nyquist filters` | `for a filter with every second coefficient zero except the center, half the multiplications are saved; used in factor-of-two stages of the multistage decimators` |
| 790 | `9172ea49` | `Rule` | `Symmetric (linear-phase) filters` | `h[n] = h[Q-1-n] allows pre-adding mirrored input samples and halves the multiplications (Q/2 instead of Q); the saving combines with polyphase and FFT methods` |
| 791 | `10e124d5` | `Rule` | `Fast FIR algorithms (parallel FIR)` | `Karatsuba-style two- and three-parallel FIR structures (Parhi, Mou-Duhamel) compute 2 or 3 outputs per cycle with 3 (resp. 6) sub-filters of half (resp. third) length instead of 4 (resp. 9), trading multipliers for adders (statement level)` |


#### P17.C09 GPU tiling, implicit GEMM and hardware facts  (leaves 792..802, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 792 | `5d81bd4b` | `Rule` | `Convolution as GEMM dimensions: forward pass GEMM has M = N*H_out*W_out, N_gemm = K_out and K_gemm = C*R*S (example 3 x 3, 64` | `64, 56 x 56, batch 1: M = 3136, N = 64, K = 576); input-gradient GEMM has K_gemm = K_out*R*S; weight-gradient GEMM has M = K_out, N_gemm = C*R*S and reduction N*H_out*W_out` |
| 793 | `c09f09e5` | `Rule` | `Implicit GEMM in the GPU chapter` | `each thread block computes an output tile of the GEMM, loads its A (activation) elements with the address computation (n, h, w, r, s, c) <-> GEMM index done in registers, and never materialises the lowered matrix; the memory traffic equals direct convolution with filter reuse across the tile` |
| 794 | `dfb065ea` | `Rule` | `Tile arithmetic intensity` | `a thread-block tile of Mt x Nt outputs advancing along K by Kt loads (Mt + Nt)*Kt elements for 2*Mt*Nt*Kt FLOPs; for 128 x 128 x 8 tiles this is 64 FLOPs per element loaded (computed), so arithmetic intensity grows linearly with the tile edge` |
| 795 | `8c6c950c` | `Rule` | `Layout choice` | `NHWC (channels last) makes the K_gemm = C*R*S axis contiguous for each tap, which suits tensor cores and vectorised loads; NCHW needs strided gathers for the lowering` |
| 796 | `ac0d8b50` | `Rule` | `Tensor-core shapes (from vendor documentation, from memory)` | `fp16 warp-level multiply-accumulate fragments of 16 x 16 x 16 (WMMA) and instruction shapes such as m16n8k16 on recent GPUs; channel counts are padded to multiples of 8 (fp16) or 16 (int8) so that K_gemm and N_gemm tile exactly` |
| 797 | `397a2998` | `Rule` | `Split-K and stream-K` | `when K_gemm is large and M*N is small (few output tiles) the reduction is split across thread blocks and combined, which fills the machine at the price of a reduction pass (statement-level)` |
| 798 | `3fe9812b` | `Rule` | `Winograd on GPU` | `the alpha**2 independent GEMMs (one per tile position) are batched; a fused kernel keeps the transformed tile in shared memory, a non-fused pipeline runs input transform, batched GEMM and output transform as three kernels with extra global traffic (Lavin-Gray)` |
| 799 | `553ba0bc` | `Rule` | `FFT convolution on GPU` | `complex GEMM-like multiplication over channels in the frequency domain per frequency bin (a batch of C x K matrices), plus the transforms; memory is the limit: N*C*(M*(M/2+1))*8 bytes of complex data for transformed activations` |
| 800 | `9f8580e1` | `Rule` | `Occupancy and bank-conflict facts` | `shared memory tiles are padded by one element to avoid bank conflicts in the transposed access; register blocking of 8 x 8 outputs per thread is the classical choice for fp32 SGEMM-like kernels (statement-level engineering)` |
| 801 | `aecea022` | `Rule` | `Roofline for depthwise convolutions` | `with arithmetic intensity near R*S FLOPs per element they are memory bound on every current GPU, so fusion with the neighbouring pointwise and activation layers matters more than FLOP reductions` |
| 802 | `708c2f65` | `Rule` | `Operator fusion` | `bias add, activation and batch-norm folding are fused into the epilogue of the convolution kernel; folding batch-norm weights into the filters (exact algebra above) removes the layer entirely at inference` |


#### P17.C10 Winograd numerical-stability remedies  (leaves 803..812, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 803 | `df9d39c9` | `Rule` | `Point selection (measured fp32, 120 random tiles, symmetric sets 0, +-1, +-p ..., infinity)` | `F(4,3) with +-1/2 gives 7.4e-7, with +-2 8.2e-7, +-3/2 8.6e-7, +-1/3 1.5e-6 and +-4 3.4e-6 (direct: 1.5e-7); F(6,3) with {+-2, +-1/2} gives 9.3e-7, {+-1/2, +-3/2} 1.3e-6, {+-2, +-2/3} 1.3e-6, {+-2, +-4} 2.3e-5 and {+-3, +-4} 6.4e-5` |
| 804 | `3e0ff1aa` | `Rule` | `Point-selection rule from the measurements` | `use points of small magnitude balanced around 1 (1/2, 1, 2, 3/2, 2/3) and avoid points of magnitude 3 or more and very small points (1/3); reciprocal pairs (p and 1/p) are good because they balance the powers in A, G and B (Barabasz et al. identify good sets experimentally for the practically important sizes)` |
| 805 | `11a523d9` | `Rule` | `Norm proxy` | `the Frobenius norm product \|\|A\|\|_F*\|\|G\|\|_F*\|\|B\|\|_F (105 for the best F(4,3) set, 5.2e4 for +-4; 1e3 to 1e7 for F(6,3) sets) correlates with the measured error only weakly (log-log correlation 0.79 over 7 sets for F(4,3) and 0.53 over 21 sets for F(6,3)), so the sets should be validated by direct error measurement` |
| 806 | `020b4817` | `Rule` | `Modified Toom-Cook (Barabasz et al.)` | `use n - 1 finite points plus the pseudo-point infinity for the n-th evaluation, which removes the largest Vandermonde row growth for the last output and gives a smaller error bound than n finite points (statement from the paper; the exact matrices above all use the infinity point)` |
| 807 | `ebb175c2` | `Rule` | `Operand ordering and summation` | `the Hadamard-product sums over input channels are accumulated in Huffman-tree or pairwise order (smallest magnitudes first) to reduce summation error; pairwise accumulation across the C channels reduces the channel-sum error from C*eps to log2(C)*eps (Barabasz et al.)` |
| 808 | `f70f5246` | `Rule` | `Mixed-precision Winograd` | `computing the filter and data transforms and the inverse transform in higher precision and rounding only the Hadamard-product operands to fp32 gives 6.8e-7 for F(6,3) with {+-2, +-1/2} against 1.5e-6 when everything is rounded to fp32 (single measured run, 150 tiles; the remaining error is dominated by rounding of the transformed operands)` |
| 809 | `0225d2ff` | `Rule` | `Row-scale balancing` | `rescaling matching rows of B**T and G so that their maximum entries are equal does not improve the error (1.7e-6 versus 1.5e-6 measured), so integer-friendly scaling (fractions in G, integers in B**T) can be kept` |
| 810 | `71ff57df` | `Rule` | `Tile-size policy` | `use F(2x2,3x3) as the default (error comparable to direct), F(4x4,3x3) in fp32 with good points, and larger tiles only with mixed-precision transforms or in fp64; at fp16 restrict to F(2x2,3x3) (statement-level policy supported by the measurements above)` |
| 811 | `e7dade69` | `Rule` | `Splitting large filters` | `a 5 x 5 or 7 x 7 filter is handled by F(2x2,5x5) (36 multiplications versus 100) or by decomposing into 3 x 3 pieces (nine pieces for 7 x 7 with padding to 9 x 9) to keep tiles small and accurate (statement level)` |
| 812 | `0f537ae7` | `Rule` | `Hybrid FFT-Winograd and exact integer alternatives` | `for exact results use integer Winograd over Z or NTT-based convolution over a prime field, where no rounding error exists and larger points are harmless (statement level)` |


#### P17.C11 Certification and error control  (leaves 813..820, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 813 | `c40c5173` | `Rule` | `Evaluation check (Schwartz-Zippel)` | `a claimed product c = a * b is verified by comparing c(r) with a(r)*b(r) at a random point r modulo a large prime (here 2**61 - 1) in O(P + Q) operations; an error in one coefficient is detected with probability at least 1 - (P + Q)/p per test (verified: a correct product passes and a product with one coefficient changed by 1 fails)` |
| 814 | `5141437c` | `Rule` | `Checksum identities` | `sum_k c[k] = (sum a)*(sum b) (value at 1) and sum_k (-1)**k c[k] = (alternating sums) (value at -1) detect many hardware errors at O(P + Q) cost; the two checks together detect any single-coefficient error` |
| 815 | `a188d2ca` | `Rule` | `Modular and casting-out checks for integer multiplication` | `compare the product modulo small primes (3, 5, 7, 2**32 - 1) with the product of the residues; a standard cheap verifier for big-integer multiplication` |
| 816 | `d654273a` | `Rule` | `Algorithm-based fault tolerance (Huang-Abraham)` | `carrying row and column checksums through convolution-as-matrix-product detects and locates a single silent error in GEMM-based convolution layers at low overhead (statement level)` |
| 817 | `892ece74` | `Rule` | `Residual and backward error of deconvolution` | `for an estimate x_hat check \|\|y - h * x_hat\|\| against the noise level; for exact inverse filtering report the condition number max abs(H)/min abs(H) alongside the result` |
| 818 | `2878460c` | `Rule` | `Interval and ball arithmetic` | `ball arithmetic (midpoint-radius) implementations of FFT multiplication carry rigorous error radii of size about eps*log2(N)*norms; used in certified polynomial arithmetic libraries (statement level)` |
| 819 | `a616f644` | `Rule` | `Two-method comparison` | `compute the same convolution by FFT and by an independent method (direct on a random subset of output indices) and compare; the direct evaluation of s outputs costs s*min(P,Q) operations and catches systematic errors` |
| 820 | `3eb1f695` | `Rule` | `Heuristic exactness certificate for FFT integer products` | `if the maximum distance of the pre-rounding values to the nearest integer stays far below 1/2 (a factor 10 margin) the rounded result is accepted; with the measurements above this accepts t = 18 digits at N = 16384 (0.19 observed against the 0.5 limit is marginal, so t = 16 with 0.0098 is the safe choice); a rigorous certificate needs the proven bound c1*eps*log2(N)*\|\|a\|\|*\|\|b\|\|` |


# 17. REGENERATION
Rebuild `.vconv` from `discrete-convolution-algorithms.md` whenever the embedded SHA-256 (§16.3) changes.
