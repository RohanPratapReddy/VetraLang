# SEQUENCE TREE CONTAINER — `SequenceTree` (`$std::tree::sequence`) : A FROZEN, ASYNC-ACCESSIBLE SEQUENCE, RECURRENCE & CONVERGENCE TREE OVER `sequences.md`

- **NOTE**: New **sub-namespace member** `$std::tree::sequence` of the **`std-graph-tree`** package (`$default` scope), complementing `$std::tree::z_transform` and `$std::tree::partial_fraction`.
- **NOTE**: Its leaves are **exactly the 1444 entries** of [`sequences.md`](./sequences.md) (783 table rows + 661 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"given a sequence, series, recurrence, orthogonal family, or stochastic process, what is its closed form, generating function (OGF/EGF/DGF), asymptotic growth, or convergence test?"*

```mermaid
flowchart LR
    CAT["sequences.md<br/>(1444 entries)"] --> BLD["SequenceTreeBuilder"] --> VSEQ[".vseq (mmap, CRC32C)"] --> TREE["SequenceTree"] --> EMIT["SequenceEmitter / RecurrenceSolver"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **16 Parts**, **42 Chapters**, **63 Groups**, **1444 Leaves** (661 rules + 783 rows), **122 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **23856 B (~23.3 KiB)**; Cold (Tier 4) = 16N: 23104 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$enum: SequenceKind : u8 { ConvergenceRule = 0, ClosedFormSum = 1, LinearRecurrence = 2, CombinatorialGF = 3, NumberTheoretic = 4, Orthogonal3Term = 5, DynamicalIterative = 6, StochasticLimit = 7 }
$struct: SeqLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: SeqBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: SeqLeafCold { u32 expr_str_off; u32 seq_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP, RECURRENCE / OGF EMISSION & `.vseq` FORMAT
- `O(1)` CHD PHF lookup; `O(1)` subtree slice; wait-free EBR readers (`SeqEpochGuard`); `.vseq` magic `"VSEQ"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E8205..E8212`)
```vetra
$struct: $state_seqtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_seqtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_seqtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_seqtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_seqtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_seqtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_seqtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "sequence_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_seqtree_empty;
    $transition: ($from <- &$state_seqtree_empty,          $to <- &$state_seqtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_seqtree_ingesting; }
    $transition: ($from <- &$state_seqtree_ingesting,      $to <- &$state_seqtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_seqtree_canonicalizing; }
    $transition: ($from <- &$state_seqtree_canonicalizing, $to <- &$state_seqtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_seqtree_phf_building; }
    $transition: ($from <- &$state_seqtree_phf_building,   $to <- &$state_seqtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_seqtree_frozen_ready; }
    $transition: ($from <- &$state_seqtree_empty,          $to <- &$state_seqtree_mmap_readonly,  $guard <- (vseq_opened == true))            { $current_state <- &$state_seqtree_mmap_readonly; }
    $transition: ($from <- &$state_seqtree_mmap_readonly,  $to <- &$state_seqtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_seqtree_corrupted; }
}
$struct: SeqRuleNotFound        { u32 code <- 8205u; str error_id <- "E8205"; str head; str message; }
$struct: SeqDivergentSeries     { u32 code <- 8206u; str error_id <- "E8206"; u32 leaf; str message; }
$struct: SeqCatalogCorruptError { u32 code <- 8212u; str error_id <- "E8212"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind, SequenceKind },
    $struct: { SeqLeafHot, SeqBranchRecord, SeqLeafCold,
               $state_seqtree_empty, $state_seqtree_ingesting, $state_seqtree_canonicalizing, $state_seqtree_phf_building, $state_seqtree_frozen_ready, $state_seqtree_mmap_readonly, $state_seqtree_corrupted,
               SeqRuleNotFound, SeqDivergentSeries, SeqCatalogCorruptError },
    $stmac:  { sequence_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`z-transforms.md`](../z-tranform/z-transforms.md), [`partial-fractions.md`](../partial-fractions/partial-fractions.md), [`sequences.md`](./sequences.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **Foundations (Limits, Series, Convergence Tests)** | 0 | 37 | 37 |
| P01.C01 | Core Sequence & Convergence Rules | 0 | 19 | 19 |
| P01.C02 | Sequences & Series Table | 19 | 37 | 18 |
| **P02** | **COMBINATORIAL, RECURSIVE, AND NUMBER-THEORETIC SEQUENCES** | 37 | 66 | 29 |
| P02.C01 | Recurrence & Number-Theoretic Rules | 37 | 44 | 7 |
| P02.C02 | Combinatorial & Number-Theoretic Sequences Table | 44 | 66 | 22 |
| **P03** | **ORTHOGONAL, CONTINUED FRACTIONS, DYNAMICAL, AND STOCHASTIC SEQUENCES** | 66 | 83 | 17 |
| P03.C01 | Orthogonal, Numerical, Dynamical & Stochastic Sequences Table | 66 | 83 | 17 |
| **P04** | **SEQUENCE FOUNDATIONS: DEFINITIONS, TYPES, AND CONVERGENCE CONCEPTS** | 83 | 264 | 181 |
| P04.C01 | Definitions and Types of Sequences | 83 | 113 | 30 |
| P04.C02 | Convergence Criteria and Theorems for Sequences | 113 | 176 | 63 |
| P04.C03 | Limits of Sequences Table (Explicit, Recursive, and Classical) | 176 | 264 | 88 |
| **P05** | **FINITE SUMS, PRODUCTS, AND CLOSED FORMS** | 264 | 367 | 103 |
| P05.C01 | Finite Sums Table | 264 | 367 | 103 |
| **P06** | **INFINITE SERIES SUMS AND CLASSICAL SERIES REPRESENTATIONS** | 367 | 496 | 129 |
| P06.C01 | Infinite Series Table | 367 | 496 | 129 |
| **P07** | **CLASSICAL SEQUENCES: CLOSED FORMS, GENERATING FUNCTIONS, ASYMPTOTICS, AND INITIAL TERMS** | 496 | 609 | 113 |
| P07.C01 | Classical Sequences Table | 496 | 609 | 113 |
| **P08** | **LINEAR RECURRENCES, GENERATING FUNCTIONS, AND Z-TRANSFORMS** | 609 | 682 | 73 |
| P08.C01 | Linear Recurrence Theory | 609 | 647 | 38 |
| P08.C02 | Solved Linear Recurrences Table | 647 | 682 | 35 |
| **P09** | **DIVIDE-AND-CONQUER RECURRENCES AND NONLINEAR ITERATIONS** | 682 | 769 | 87 |
| P09.C01 | Divide-and-Conquer and Nonlinear Recurrence Rules | 682 | 703 | 21 |
| P09.C02 | Fixed Points, Stability, and Iteration Rules | 703 | 743 | 40 |
| P09.C03 | Divide-and-Conquer and Iteration Examples Table | 743 | 769 | 26 |
| **P10** | **SEQUENCE TRANSFORMATIONS AND CONVERGENCE ACCELERATION** | 769 | 819 | 50 |
| P10.C01 | Sequence Transformation and Acceleration Rules | 769 | 808 | 39 |
| P10.C02 | Convergence Acceleration Examples Table | 808 | 819 | 11 |
| **P11** | **DIFFERENCE CALCULUS ON SEQUENCES** | 819 | 871 | 52 |
| P11.C01 | Difference Calculus Rules | 819 | 845 | 26 |
| P11.C02 | Difference Calculus Identities Table | 845 | 871 | 26 |
| **P12** | **ASYMPTOTICS OF SEQUENCES AND SUMS** | 871 | 938 | 67 |
| P12.C01 | Asymptotic Methods for Sequences | 871 | 896 | 25 |
| P12.C02 | Asymptotic Expansions Table | 896 | 938 | 42 |
| **P13** | **SEQUENCES OF FUNCTIONS** | 938 | 1027 | 89 |
| P13.C01 | Sequences of Functions: Modes of Convergence and Theorems | 938 | 983 | 45 |
| P13.C02 | Sequences of Functions Examples Table | 983 | 1027 | 44 |
| **P14** | **STOCHASTIC SEQUENCES: RANDOM WALKS, MARTINGALES, MARKOV CHAINS, ERGODIC AVERAGES** | 1027 | 1122 | 95 |
| P14.C01 | Stochastic Sequence Rules | 1027 | 1080 | 53 |
| P14.C02 | Stochastic Sequences Table | 1080 | 1122 | 42 |
| **P15** | **Q-SEQUENCES AND Q-ANALOGUES** | 1122 | 1177 | 55 |
| P15.C01 | q-Sequence Definitions | 1122 | 1144 | 22 |
| P15.C02 | q-Sequence Identities Table | 1144 | 1177 | 33 |
| **P16** | **SEQUENCES IN MACHINE LEARNING AND OPTIMIZATION** | 1177 | 1444 | 267 |
| P16.C01 | Machine-Learning Sequence Rules | 1177 | 1231 | 54 |
| P16.C02 | Machine-Learning Sequences Table | 1231 | 1256 | 25 |
| P16.C03 | Sequence Fallback Diagnosis and Method Selection | 1256 | 1266 | 10 |
| P16.C04 | Recurrence and Formula Guessing From Terms | 1266 | 1285 | 19 |
| P16.C05 | Limit Extrapolation by Convergence Class | 1285 | 1319 | 34 |
| P16.C06 | Rate and Order of Convergence of Iterative Sequences | 1319 | 1325 | 6 |
| P16.C07 | Error Propagation in Recursions and Stability | 1325 | 1341 | 16 |
| P16.C08 | Integer Relation and Constant Identification | 1341 | 1349 | 8 |
| P16.C09 | Automatic Sequences and Finite-Automaton Detection | 1349 | 1359 | 10 |
| P16.C10 | Pseudorandom and Chaotic Sequence Diagnostics | 1359 | 1384 | 25 |
| P16.C11 | Statistical and Pseudorandom Diagnostics Counterexamples and Failure Modes | 1384 | 1397 | 13 |
| P16.C12 | Asymptotics of Recurrences and Perron-Type Fallbacks | 1397 | 1413 | 16 |
| P16.C13 | Monte Carlo and Stochastic Sequence Diagnostics | 1413 | 1426 | 13 |
| P16.C14 | Growth-Law Probes and Special Asymptotic Fallbacks for Sequences | 1426 | 1444 | 18 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `sequences.md`, 1657 lines, SHA-256 `f96b9837dce1e703e2265933eec403fcd5054016e88730ca6fae5db53473b5e3` |
| Table rows parsed | 783 |
| Rule lines parsed | 661 |
| **Leaves emitted below** | **1444** |
| Source pipe-lines accounted for | 846 = 783 rows + 661 rule rows + 17 header rows + 17 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1444 of 1444 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — Foundations (Limits, Series, Convergence Tests)  (leaves 0..36)


#### P01.C01 Core Sequence & Convergence Rules  (leaves 0..18, 19 leaves)

> Scope: Exhaustive catalog of mathematical sequences and series: definitions and types (explicit, recursive, implicit, subsequences), convergence concepts (monotone convergence, Cauchy, Bolzano-Weierstrass, limsup/liminf, Stolz-Cesaro, Cesaro/Toeplitz means, subsequence criteria, ratio/root tests, Banach contraction), standard limits and recursively defined limits, finite sums and products, infinite series sums and Fourier/Dirichlet/q-series, classical and combinatorial sequences (Fibonacci-type, polygonal/figurate, Catalan, Motzkin, Schroeder, Delannoy, Bell, Stirling, Lah, Eulerian, zigzag, Bernoulli/Euler/Genocchi, partitions, derangements), number-theoretic and self-referential sequences (primes, arithmetic functions, Collatz, look-and-say, Thue-Morse, Kolakoski, Golomb, Ulam, Hofstadter, Recaman, Stern, Sylvester), linear recurrences (characteristic roots, matrix form, generating functions, Z-transform, D-finite), divide-and-conquer recurrences (Master theorem, Akra-Bazzi), nonlinear iterations and dynamics (fixed points, Newton, AGM, continued fractions, logistic/Feigenbaum), sequence transformations (Aitken, Richardson, Shanks, epsilon/rho, Euler, Levin, summability methods), difference calculus, asymptotics (Stirling, Hardy-Ramanujan, Euler-Maclaurin, singularity analysis), sequences of functions (pointwise/uniform/L**p convergence, Dini, Arzela-Ascoli, M-test), stochastic sequences (random walks, martingales, Markov chains, ergodic averages, equidistribution), q-sequences and q-series, and sequences in machine learning (learning-rate schedules, EMA/momentum, Adam bias correction, Robbins-Monro, discounting, diffusion schedules).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `593e2153` | `Rule` | `Monotone Convergence Theorem: bounded & monotone sequence (a_n)` | `converges to sup(a_n) (increasing) or inf(a_n) (decreasing)` |
| 1 | `3a83f758` | `Rule` | `Squeeze (Sandwich) Theorem: b_n <= a_n <= c_n and lim b_n = lim c_n = L` | `lim a_n = L` |
| 2 | `d29e9e73` | `Rule` | `Bolzano-Weierstrass Theorem` | `every bounded sequence in R**k has a convergent subsequence` |
| 3 | `506baa45` | `Rule` | `Cauchy Completeness Criterion` | `(a_n) converges in R/C <=> forall eps>0 exists N: \|a_n - a_m\| < eps for n, m >= N` |
| 4 | `02298a6c` | `Rule` | `Stolz-Cesaro Theorem: b_n strictly increasing to +inf` | `lim (a_(n+1) - a_n)/(b_(n+1) - b_n) = L => lim a_n/b_n = L` |
| 5 | `22aef624` | `Rule` | `Cesaro Mean Theorem: lim a_n = L` | `lim (1/n)*sum_(k=1..n) a_k = L` |
| 6 | `e6828064` | `Rule` | `nth-Term Divergence Test: lim a_n != 0` | `sum a_n diverges` |
| 7 | `893a5673` | `Rule` | `Ratio Test (d'Alembert): L = lim \|a_(n+1) / a_n\|` | `converges abs. if L < 1, diverges if L > 1` |
| 8 | `5827931d` | `Rule` | `Root Test (Cauchy): L = limsup \|a_n\|**(1/n)` | `converges abs. if L < 1, diverges if L > 1` |
| 9 | `51a11856` | `Rule` | `Integral Test (Maclaurin-Cauchy): f >= 0 decreasing` | `sum_(n>=N) f(n) converges <=> integral(N..inf) f(x) dx < inf` |
| 10 | `7223fe5b` | `Rule` | `Alternating Series Test (Leibniz): b_n >= 0 decreasing to 0` | `sum (-1)**n * b_n converges; \|R_N\| <= b_(N+1)` |
| 11 | `c11e35bf` | `Rule` | `Dirichlet Test: partial sums of a_n bounded and b_n monotone` | `0 => sum a_n * b_n converges` |
| 12 | `7a73af97` | `Rule` | `Abel Test` | `sum a_n converges and b_n monotone bounded => sum a_n * b_n converges` |
| 13 | `f23a9416` | `Rule` | `Raabe's Test: L = lim n*(\|a_n / a_(n+1)\| - 1)` | `converges abs. if L > 1, diverges if L < 1` |
| 14 | `f36d1623` | `Rule` | `Cauchy Condensation Test: a_n >= 0 non-increasing` | `sum a_n converges <=> sum 2**n * a_(2**n) converges` |
| 15 | `21d67b43` | `Rule` | `Mertens Cauchy Product Theorem: sum a_n abs. conv. to A, sum b_n conv. to B` | `sum_(n>=0) (sum_(k=0..n) a_k*b_(n-k)) = A*B` |
| 16 | `19984738` | `Rule` | `Riemann Rearrangement Theorem` | `conditionally convergent real series can be rearranged to converge to any L in [-inf, +inf]` |
| 17 | `8414dd36` | `Rule` | `Weierstrass M-Test (Function Sequences): \|f_n(x)\| <= M_n and sum M_n < inf` | `sum f_n(x) converges uniformly & absolutely` |
| 18 | `f5ea1716` | `Rule` | `Banach Contraction Principle: d(g(x), g(y)) <= q*d(x, y) (0 <= q < 1)` | `x_(n+1) = g(x_n) converges linearly to unique fixed point` |


#### P01.C02 Sequences & Series Table  (leaves 19..36, 18 leaves)

| ord | key | kind | expression | closed form / limit / generating function / asymptotic |
|---:|:---|:---|:---|:---|
| | | | **Classical sequences, sums, and fundamental limits** | |
| 19 | `43dcabec` | `Row` | `Arithmetic progression a_n = a_0 + n*d` | `sum_(k=0..n-1) a_k = (n/2)*(2*a_0 + (n-1)*d)` |
| 20 | `5fcff61a` | `Row` | `Geometric progression a_n = a_0 * r**n` | `sum_(k=0..n-1) a_0*r**k = a_0*(1 - r**n)/(1 - r); inf sum a_0/(1 - r) for \|r\| < 1` |
| 21 | `8b976e0b` | `Row` | `Arithmetico-geometric sum sum_(k=0..n) (a + k*d)*r**k` | `closed form via (1 - r)**2 denominator; inf sum a/(1-r) + d*r/(1-r)**2 (\|r\| < 1)` |
| 22 | `afb20340` | `Row` | `Power sum sum_(k=1..n) k` | `n*(n + 1) / 2` |
| 23 | `7ff1a6ea` | `Row` | `Square sum sum_(k=1..n) k**2` | `n*(n + 1)*(2*n + 1) / 6` |
| 24 | `5a4859f7` | `Row` | `Cube sum sum_(k=1..n) k**3` | `(n*(n + 1) / 2)**2` |
| 25 | `4648f592` | `Row` | `Faulhaber formula sum_(k=1..n) k**p` | `(1/(p+1)) * sum_(j=0..p) (-1)**j * C(p+1, j) * B_j * n**(p+1-j)` |
| 26 | `0a8667d2` | `Row` | `Harmonic sequence H_n = sum_(k=1..n) 1/k` | `H_n = ln(n) + gamma_E + 1/(2*n) - 1/(12*n**2) + ... (diverges)` |
| 27 | `f8ebd224` | `Row` | `Alternating harmonic sum_(n=1..inf) (-1)**(n-1) / n` | `ln(2)` |
| 28 | `7835b16f` | `Row` | `p-Series sum_(n=1..inf) 1 / n**p` | `zeta(p) (converges iff p > 1); zeta(2) = pi**2/6, zeta(4) = pi**4/90` |
| 29 | `ea613676` | `Row` | `Telescoping sum sum_(n=1..N) (f(n) - f(n+1))` | `f(1) - f(N + 1)` |
| 30 | `d1635ae0` | `Row` | `(1 + 1/n)**n` | `lim_(n->inf) = e` |
| 31 | `809f661b` | `Row` | `(1 + x/n)**n` | `lim_(n->inf) = e**x` |
| 32 | `e6f578fa` | `Row` | `n**(1/n)` | `lim_(n->inf) = 1` |
| 33 | `f4d26def` | `Row` | `a**(1/n) (a > 0)` | `lim_(n->inf) = 1` |
| 34 | `f4130fa9` | `Row` | `n! (Factorial) & Stirling's approximation` | `n! ~ sqrt(2*pi*n) * (n/e)**n * (1 + 1/(12*n) + ...)` |
| 35 | `f4f5eb11` | `Row` | `Double factorial n!!` | `n*(n-2)*(n-4)...; (2k)!! = 2**k*k!, (2k-1)!! = (2k)!/(2**k*k!)` |
| 36 | `b54f4f57` | `Row` | `Subfactorial / Derangements !n` | `n! * sum_(k=0..n) (-1)**k / k! = round(n! / e) (n >= 1)` |


### Part P02 — COMBINATORIAL, RECURSIVE, AND NUMBER-THEORETIC SEQUENCES  (leaves 37..65)


#### P02.C01 Recurrence & Number-Theoretic Rules  (leaves 37..43, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 37 | `022c5e03` | `Rule` | `Linear Homogeneous Recurrence (constant coeff.): a_n + c_1*a_(n-1) + ... + c_k*a_(n-k) = 0` | `characteristic roots r_i with mult. m_i => a_n = sum P_i(n) * r_i**n` |
| 38 | `a5989096` | `Rule` | `Matrix Power Recurrence: v_(n+1) = A * v_n` | `v_n = A**n * v_0 (O(k**3 log n) via binary exponentiation)` |
| 39 | `8f2a2c4a` | `Rule` | `Ordinary Generating Function (OGF)` | `A(x) = sum_(n>=0) a_n * x**n` |
| 40 | `749c4b99` | `Rule` | `Exponential Generating Function (EGF)` | `E(x) = sum_(n>=0) a_n * x**n / n!` |
| 41 | `6832ae5f` | `Rule` | `Dirichlet Generating Function (DGF)` | `D(s) = sum_(n>=1) a_n / n**s` |
| 42 | `43d4d124` | `Rule` | `Prime Number Theorem (PNT)` | `p_n ~ n * ln(n), pi(x) ~ x / ln(x) ~ li(x)` |
| 43 | `eb88c95e` | `Rule` | `Weyl Equidistribution Theorem: x_n = {n * alpha} (alpha irrational)` | `equidistributed in [0, 1)` |


#### P02.C02 Combinatorial & Number-Theoretic Sequences Table  (leaves 44..65, 22 leaves)

| ord | key | kind | expression | recurrence / closed form / generating function / asymptotic |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 44 | `626ac997` | `Row` | `Fibonacci F_n (F_0=0, F_1=1, F_n=F_(n-1)+F_(n-2))` | `Binet: (phi**n - psi**n)/sqrt(5); OGF: x/(1 - x - x**2)` |
| 45 | `32953525` | `Row` | `Lucas L_n (L_0=2, L_1=1, L_n=L_(n-1)+L_(n-2))` | `phi**n + psi**n; OGF: (2 - x)/(1 - x - x**2)` |
| 46 | `4fc44256` | `Row` | `Pell P_n (P_n = 2*P_(n-1) + P_(n-2))` | `((1+sqrt(2))**n - (1-sqrt(2))**n)/(2*sqrt(2)); OGF: x/(1 - 2*x - x**2)` |
| 47 | `7e918fc6` | `Row` | `Tribonacci T_n (T_n = T_(n-1)+T_(n-2)+T_(n-3))` | `OGF: x**2 / (1 - x - x**2 - x**3)` |
| 48 | `7fc8daa3` | `Row` | `Catalan C_n` | `C(2n, n)/(n + 1); OGF: (1 - sqrt(1 - 4*x))/(2*x); C_n ~ 4**n / (sqrt(pi)*n**(3/2))` |
| 49 | `6cc28347` | `Row` | `Bell B_n (set partitions)` | `B_(n+1) = sum_(k=0..n) C(n,k)*B_k; EGF: e**(e**x - 1)` |
| 50 | `88d8efc8` | `Row` | `Stirling 2nd kind S(n, k)` | `S(n, k) = k*S(n-1, k) + S(n-1, k-1); (1/k!)*sum_(j=0..k) (-1)**(k-j)*C(k,j)*j**n` |
| 51 | `e3a28366` | `Row` | `Stirling 1st kind (unsigned) \|s(n, k)\|` | `\|s(n,k)\| = (n-1)*\|s(n-1,k)\| + \|s(n-1,k-1)\|` |
| 52 | `8fc49033` | `Row` | `Integer Partitions p(n)` | `OGF: prod_(k=1..inf) 1/(1 - x**k); Hardy-Ramanujan: p(n) ~ (1/(4*n*sqrt(3)))*e**(pi*sqrt(2*n/3))` |
| 53 | `aaeef16e` | `Row` | `Bernoulli numbers B_n` | `EGF: x / (e**x - 1) = sum_(n>=0) B_n * x**n / n!` |
| 54 | `5d8958fe` | `Row` | `Euler numbers E_n` | `EGF: sech(x) = sum_(n>=0) E_(2n) * x**(2n) / (2n)!` |
| 55 | `e9814fbf` | `Row` | `Motzkin M_n` | `OGF: (1 - x - sqrt(1 - 2*x - 3*x**2)) / (2*x**2)` |
| 56 | `ebf43b60` | `Row` | `Prime sequence p_n (2, 3, 5, 7, ...)` | `p_n ~ n*(ln(n) + ln(ln(n)) - 1)` |
| 57 | `fa8ce785` | `Row` | `Euler Totient phi(n)` | `n * prod_(p\|n) (1 - 1/p); DGF: zeta(s - 1) / zeta(s)` |
| 58 | `58eed81f` | `Row` | `Mobius mu(n)` | `(-1)**k if n product of k distinct primes, 0 if p**2 \| n; DGF: 1 / zeta(s)` |
| 59 | `25072181` | `Row` | `Divisor sum sigma_k(n) = sum_(d\|n) d**k` | `DGF: zeta(s) * zeta(s - k)` |
| 60 | `2efe0056` | `Row` | `Von Mangoldt Lambda(n)` | `ln(p) if n = p**k, 0 else; DGF: -zeta'(s) / zeta(s)` |
| 61 | `babc205d` | `Row` | `Thue-Morse t_n (parity of popcount(n))` | `t_(2n) = t_n, t_(2n+1) = 1 - t_n; OGF of (-1)**t_n: prod_(k>=0) (1 - x**(2**k))` |
| 62 | `d1c78ff4` | `Row` | `Farey sequence F_n` | `ordered rationals a/b in [0,1] with b <= n; \|F_n\| = 1 + sum_(k=1..n) phi(k) ~ 3*n**2/pi**2` |
| 63 | `1e822861` | `Row` | `Collatz sequence (3n+1)` | `a_(k+1) = a_k/2 (even), 3*a_k + 1 (odd); conjectured to reach 1` |
| 64 | `5d51fe3d` | `Row` | `Look-and-Say sequence` | `Conway constant lambda ≈ 1.303577269 (degree-71 algebraic growth rate)` |
| 65 | `65353b31` | `Row` | `Recaman sequence` | `a_0=0; a_n = a_(n-1)-n if >0 and unvisited else a_(n-1)+n` |


### Part P03 — ORTHOGONAL, CONTINUED FRACTIONS, DYNAMICAL, AND STOCHASTIC SEQUENCES  (leaves 66..82)


#### P03.C01 Orthogonal, Numerical, Dynamical & Stochastic Sequences Table  (leaves 66..82, 17 leaves)

| ord | key | kind | expression | recurrence / convergence / law |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 66 | `d3abf199` | `Row` | `Legendre P_n(x)` | `(n+1)*P_(n+1) = (2n+1)*x*P_n - n*P_(n-1)` |
| 67 | `ae2bbae6` | `Row` | `Chebyshev 1st kind T_n(x)` | `T_(n+1) = 2*x*T_n - T_(n-1); T_n(cos(t)) = cos(n*t)` |
| 68 | `71c5f363` | `Row` | `Chebyshev 2nd kind U_n(x)` | `U_(n+1) = 2*x*U_n - U_(n-1); U_n(cos(t)) = sin((n+1)*t)/sin(t)` |
| 69 | `4c00ccbc` | `Row` | `Hermite H_n(x) (physicist)` | `H_(n+1) = 2*x*H_n - 2*n*H_(n-1)` |
| 70 | `d85bdf1c` | `Row` | `Laguerre L_n(x)` | `(n+1)*L_(n+1) = (2n + 1 - x)*L_n - n*L_(n-1)` |
| 71 | `f7cb2203` | `Row` | `Continued fraction convergents p_n/q_n = [a_0; a_1..a_n]` | `p_n = a_n*p_(n-1) + p_(n-2), q_n = a_n*q_(n-1) + q_(n-2); \|x - p_n/q_n\| < 1/(q_n*q_(n+1))` |
| 72 | `bb7b3312` | `Row` | `Van der Corput / Halton / Sobol sequence` | `low-discrepancy quasi-Monte Carlo: star discrepancy D_N* = O((log N)**d / N)` |
| 73 | `d4003425` | `Row` | `Newton-Raphson x_(n+1) = x_n - f(x_n)/f'(x_n)` | `quadratic convergence \|e_(n+1)\| <= C*\|e_n\|**2 near simple root` |
| 74 | `eb4f4a52` | `Row` | `Secant method` | `superlinear convergence order phi = (1 + sqrt(5))/2 ≈ 1.618` |
| 75 | `9b93a5b3` | `Row` | `Halley's method` | `cubic convergence order 3` |
| 76 | `456a2c63` | `Row` | `Aitken's Delta**2 acceleration` | `x'_n = x_n - (x_(n+1) - x_n)**2 / (x_(n+2) - 2*x_(n+1) + x_n)` |
| 77 | `5e4bd9bb` | `Row` | `Logistic map x_(n+1) = r * x_n * (1 - x_n)` | `period-doubling cascade to chaos; Feigenbaum delta ≈ 4.6692016` |
| 78 | `c6933b5f` | `Row` | `Mandelbrot orbit z_(n+1) = z_n**2 + c` | `bounded iff \|z_n\| <= 2 for all n >= 0` |
| 79 | `33f04fac` | `Row` | `Markov Chain X_(n+1) ~ P(X_n, .)` | `pi_n = pi_0 * P**n -> stationary pi = pi*P (ergodic / Perron-Frobenius)` |
| 80 | `f771d7a7` | `Row` | `Martingale (M_n, F_n)` | `E[\|M_n\|] < inf, E[M_(n+1) \| F_n] = M_n; Doob convergence if sup E[\|M_n\|] < inf` |
| 81 | `a0747e9c` | `Row` | `Strong Law of Large Numbers (SLLN)` | `X_bar_n = (1/n)*sum_(k=1..n) X_k -> E[X] almost surely` |
| 82 | `0f338b31` | `Row` | `Central Limit Theorem (CLT)` | `sqrt(n)*(X_bar_n - mu)/sigma -> N(0, 1) in distribution` |


### Part P04 — SEQUENCE FOUNDATIONS: DEFINITIONS, TYPES, AND CONVERGENCE CONCEPTS  (leaves 83..263)


#### P04.C01 Definitions and Types of Sequences  (leaves 83..112, 30 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 83 | `6ad61443` | `Rule` | `Sequence Definition: a sequence is a function a: N` | `X (or Z_(>=k) -> X), written (a_n); the values a_n are terms and n is the index; X = R, C, R**d, a metric space, a function space, or any set` |
| 84 | `74edfbd2` | `Rule` | `Explicit (Closed-Form) Sequence` | `a_n = f(n) for an explicit expression f (a_n = n**2, a_n = (-1)**n/n)` |
| 85 | `c6481817` | `Rule` | `Recursive Sequence (Recurrence Relation)` | `a_(n+k) = F(n, a_n, ..., a_(n+k-1)) with k initial values a_0, ..., a_(k-1); order k is the number of initial values needed` |
| 86 | `d31a23a7` | `Rule` | `Implicit Sequence` | `a_n defined as the unique solution of an equation G(n, x) = 0 (the n-th root, the n-th prime, the root x_n in (0, 1) of x**n + x = 1)` |
| 87 | `027d0c5e` | `Rule` | `Sequence Defined by a Property` | `a_n is the n-th element of a set listed increasingly (primes, squares, triangular numbers) or the n-th value of an arithmetic function` |
| 88 | `f128e099` | `Rule` | `Subsequence Definition` | `(a_(n_k)) with n_1 < n_2 < ... strictly increasing indices; a subsequence of a subsequence is a subsequence; tails are subsequences` |
| 89 | `b1c91b68` | `Rule` | `Tail of a Sequence` | `(a_n)_(n>=N); convergence, boundedness and monotonicity eventually are properties of tails; changing finitely many terms does not change the limit` |
| 90 | `52c85d23` | `Rule` | `Bounded Sequence` | `exists M with \|a_n\| <= M for all n; every convergent sequence is bounded (converse false: (-1)**n)` |
| 91 | `29478ac0` | `Rule` | `Monotone Sequence Types` | `increasing (a_n <= a_(n+1)), strictly increasing, decreasing, strictly decreasing; eventually monotone sequences have the same convergence behaviour as monotone ones` |
| 92 | `a369224a` | `Rule` | `Sequence Limit Definition: a_n` | `L <=> forall eps>0 exists N: n >= N => \|a_n - L\| < eps (in a metric space d(a_n, L) < eps)` |
| 93 | `52358a76` | `Rule` | `Divergence to Infinity: a_n` | `+inf <=> forall K exists N: n >= N => a_n > K; \|a_n\| -> inf means divergence in modulus without sign` |
| 94 | `95f1a3ee` | `Rule` | `Oscillating Divergence: a bounded sequence with two distinct subsequential limits diverges; an unbounded sequence with terms of both signs and \|a_n\|` | `inf diverges without a limit in the extended reals` |
| 95 | `b7d4cc0c` | `Rule` | `Uniqueness of Sequence Limit` | `a convergent sequence in a Hausdorff space has exactly one limit; every subsequence converges to the same limit` |
| 96 | `537f4e3e` | `Rule` | `Limit Laws for Sequences: a_n` | `A, b_n -> B => a_n +- b_n -> A +- B, a_n b_n -> AB, a_n/b_n -> A/B (B != 0), c a_n -> cA, \|a_n\| -> \|A\|, a_n**p -> A**p (A > 0)` |
| 97 | `53490fa5` | `Rule` | `Preservation of Order: a_n <= b_n for n >= N and a_n` | `A, b_n -> B => A <= B (strict inequalities become non-strict)` |
| 98 | `e3597c69` | `Rule` | `Sandwich for Sequences: b_n <= a_n <= c_n, b_n` | `L, c_n -> L => a_n -> L` |
| 99 | `0ce4e54b` | `Rule` | `Null Sequence Multiplication: a_n` | `0 and (b_n) bounded => a_n b_n -> 0` |
| 100 | `2acad2d5` | `Rule` | `Limit Point (Cluster Value) of a Sequence` | `x is a cluster value if every neighbourhood of x contains a_n for infinitely many n <=> x is the limit of some subsequence (metric spaces)` |
| 101 | `98e69bbb` | `Rule` | `Set of Subsequential Limits` | `for a bounded real sequence it is a nonempty compact set with maximum limsup a_n and minimum liminf a_n` |
| 102 | `6850e0fc` | `Rule` | `Supremum and Infimum of a Sequence` | `sup a_n = least upper bound, inf a_n = greatest lower bound (completeness axiom guarantees existence for bounded sequences)` |
| 103 | `59b38dd7` | `Rule` | `Epsilon-N Computation (Example): a_n = n/(n + 1)` | `1 because \|a_n - 1\| = 1/(n + 1) < eps for n > 1/eps - 1` |
| 104 | `9be73ecf` | `Rule` | `Rate of Convergence Notation: a_n = O(b_n), o(b_n), Theta(b_n) for n` | `inf with the same meaning as for functions as x -> inf` |
| 105 | `419d38ad` | `Rule` | `Order of Convergence of Iterates` | `lim \|e_(n+1)\|/\|e_n\|**q = C in (0, inf) with q = 1 (C < 1: linear), q > 1 (superlinear/quadratic: q = 2/cubic: q = 3)` |
| 106 | `13152a08` | `Rule` | `Convergence Acceleration Concept: a sequence transformation T maps (s_n) to (t_n) with t_n converging faster: (t_n - L)/(s_n - L)` | `0 for the sequences in its domain of acceleration` |
| 107 | `72915e40` | `Rule` | `Sequence Space Notation` | `R**N all real sequences; l**p (sum \|a_n\|**p < inf), l**inf (bounded), c (convergent), c_0 (null), with norms \|a\|_p = (sum \|a_n\|**p)**(1/p), \|a\|_inf = sup \|a_n\|` |
| 108 | `36337771` | `Rule` | `Sequence Space Inclusions` | `l**1 subset l**p subset l**q subset c_0 subset l**inf for 1 <= p <= q < inf, all strict` |
| 109 | `f7db65df` | `Rule` | `Diagonal Argument (Cantor)` | `a sequence of sequences (a**(k)) has a diagonal subsequence converging coordinatewise if each coordinate is bounded` |
| 110 | `390f8c25` | `Rule` | `Series as Sequence of Partial Sums` | `sum a_k converges <=> the partial sums s_n = a_1 + ... + a_n converge; sum a_k = lim s_n` |
| 111 | `1f6838ea` | `Rule` | `Sequence versus Set` | `a sequence repeats terms and keeps order; the range {a_n} may be finite while the sequence is infinite` |
| 112 | `3746beac` | `Rule` | `Index Shift Invariance: a_(n + k)` | `L <=> a_n -> L for any fixed integer k` |


#### P04.C02 Convergence Criteria and Theorems for Sequences  (leaves 113..175, 63 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 113 | `6311c49e` | `Rule` | `Monotone Convergence Theorem (Sequences)` | `bounded and monotone => convergent: increasing => lim = sup a_n, decreasing => lim = inf a_n; unbounded monotone => +-inf` |
| 114 | `154ed72e` | `Rule` | `Cauchy Sequence Definition` | `forall eps>0 exists N: m, n >= N => \|a_m - a_n\| < eps` |
| 115 | `4c64d441` | `Rule` | `Cauchy Criterion` | `a sequence in R or C converges <=> it is Cauchy; a metric space is complete iff all Cauchy sequences converge (R, C, R**d, l**p, L**p, C[a,b] with sup norm are complete; Q is not)` |
| 116 | `d4615b63` | `Rule` | `Cauchy Sequences Are Bounded` | `every Cauchy sequence is bounded; a Cauchy sequence with a convergent subsequence converges` |
| 117 | `7e512b8d` | `Rule` | `Contractive Sequence Criterion` | `\|a_(n+2) - a_(n+1)\| <= c \|a_(n+1) - a_n\| with 0 <= c < 1 => (a_n) is Cauchy hence convergent; error bound \|a_n - L\| <= c**n \|a_1 - a_0\|/(1 - c)` |
| 118 | `fdd97efe` | `Rule` | `Bolzano-Weierstrass Theorem (Compactness Form)` | `every bounded sequence in R**d has a convergent subsequence (equivalent to the completeness of R)` |
| 119 | `2ae13baa` | `Rule` | `Heine-Borel Property` | `a subset of R**d is compact <=> closed and bounded <=> every sequence in it has a subsequence converging in it` |
| 120 | `96582421` | `Rule` | `Nested Interval Theorem: nested closed bounded intervals [a_n, b_n] have nonempty intersection; if b_n - a_n` | `0 the intersection is a single point` |
| 121 | `9e1a6065` | `Rule` | `Limsup/Liminf Definitions` | `limsup a_n = inf_n sup_(k>=n) a_k; liminf a_n = sup_n inf_(k>=n) a_k; both exist in [-inf, +inf]` |
| 122 | `ac520b04` | `Rule` | `Limsup Characterisations` | `limsup a_n = L <=> for every eps>0 only finitely many a_n exceed L + eps and infinitely many exceed L - eps` |
| 123 | `c3f3da34` | `Rule` | `Convergence via Limsup and Liminf: a_n` | `L (in extended reals) <=> limsup a_n = liminf a_n = L` |
| 124 | `19868548` | `Rule` | `Limsup Inequalities` | `limsup (a_n + b_n) <= limsup a_n + limsup b_n; liminf (a_n + b_n) >= liminf a_n + liminf b_n; limsup(-a_n) = -liminf a_n` |
| 125 | `505ee983` | `Rule` | `Subsequence Criterion for Convergence: a_n` | `L <=> every subsequence has a further subsequence converging to L` |
| 126 | `eb8b57fc` | `Rule` | `Even-Odd Subsequence Criterion: a_(2n)` | `L and a_(2n+1) -> L => a_n -> L; if a_(2n) -> L_1 != L_2 <- a_(2n+1) then a_n diverges` |
| 127 | `144cf591` | `Rule` | `Subsequence Divergence Criterion` | `two subsequences with different limits, or an unbounded subsequence combined with a bounded one, prove that (a_n) diverges` |
| 128 | `8b2da4b1` | `Rule` | `Stolz-Cesaro (inf/inf Form)` | `b_n strictly increasing to +inf, lim (a_(n+1) - a_n)/(b_(n+1) - b_n) = L (finite or +-inf) => lim a_n/b_n = L` |
| 129 | `833696a1` | `Rule` | `Stolz-Cesaro (0/0 Form): a_n` | `0, b_n -> 0 strictly decreasing, lim (a_(n+1) - a_n)/(b_(n+1) - b_n) = L => lim a_n/b_n = L` |
| 130 | `246df70b` | `Rule` | `Stolz-Cesaro Converse Failure: a_n = n + (-1)**n, b_n = n has a_n/b_n` | `1 but (a_(n+1) - a_n)/(b_(n+1) - b_n) = 1 + 2*(-1)**(n+1) oscillates between 3 and -1` |
| 131 | `e2ef019e` | `Rule` | `Cesaro Mean Theorem (Arithmetic): a_n` | `L => (a_1 + ... + a_n)/n -> L (also for L = +-inf); converse false ((-1)**n has mean -> 0)` |
| 132 | `71b23bb3` | `Rule` | `Cesaro Mean Failure Example: a_n = (-1)**n has (a_1 + ... + a_n)/n equal to -1/n (n odd) or 0 (n even), so the Cesaro mean` | `0 although (a_n) diverges` |
| 133 | `24d43bf4` | `Rule` | `Geometric Cesaro Mean: a_n` | `L > 0 => (a_1 a_2 ... a_n)**(1/n) -> L (also L = +inf; L = 0 gives 0)` |
| 134 | `2fec4664` | `Rule` | `Harmonic Cesaro Mean: a_n` | `L > 0 => n/(1/a_1 + ... + 1/a_n) -> L` |
| 135 | `0fefde7c` | `Rule` | `Power Mean Chain: harmonic mean <= geometric mean <= arithmetic mean <= quadratic mean for positive terms, with equality iff all terms are equal; all converge to L if a_n` | `L > 0` |
| 136 | `4455d2d6` | `Rule` | `Cesaro Mean of Differences: a_(n+1) - a_n` | `d => a_n/n -> d (consequence of Stolz-Cesaro)` |
| 137 | `7b48bb40` | `Rule` | `Ratio Criterion for Limits: a_n > 0, a_(n+1)/a_n` | `L => a_n**(1/n) -> L; the root limit may exist when the ratio limit does not (a_n = 2**(-n + (-1)**n))` |
| 138 | `d9436853` | `Rule` | `Ratio Test for Sequence Behaviour: a_(n+1)/a_n` | `L < 1 => a_n -> 0 geometrically; L > 1 => a_n -> inf; L = 1 inconclusive` |
| 139 | `1b06e5db` | `Rule` | `Root Test for Sequences: \|a_n\|**(1/n)` | `L < 1 => a_n -> 0; L > 1 => \|a_n\| -> inf` |
| 140 | `3e7e7886` | `Rule` | `Toeplitz (Silverman-Toeplitz) Theorem: for a lower-triangular array (t_(nk)) the transform s_n = sum_(k<=n) t_(nk) a_k maps every convergent sequence to a convergent sequence with the same limit <=> (i) sum_k \|t_(nk)\| <= M, (ii) t_(nk)` | `0 for each k, (iii) sum_k t_(nk) -> 1` |
| 141 | `07959d75` | `Rule` | `Toeplitz Lemma (Weighted Cesaro): w_k >= 0, W_n = w_1 + ... + w_n` | `inf, a_n -> L => (w_1 a_1 + ... + w_n a_n)/W_n -> L` |
| 142 | `3b9c3147` | `Rule` | `Kronecker's Lemma: b_n >= 0 increasing to inf and sum a_n/b_n converges => (a_1 + ... + a_n)/b_n` | `0` |
| 143 | `b5b3d1e7` | `Rule` | `Abel Summation by Parts` | `sum_(k=m..n) a_k b_k = A_n b_n - A_(m-1) b_m - sum_(k=m..n-1) A_k (b_(k+1) - b_k), A_n = a_1 + ... + a_n` |
| 144 | `e29d7c19` | `Rule` | `Dirichlet Test for Series` | `partial sums of a_n bounded, b_n decreasing to 0 => sum a_n b_n converges` |
| 145 | `8bd8a3db` | `Rule` | `Abel Test for Series` | `sum a_n converges, b_n monotone and bounded => sum a_n b_n converges` |
| 146 | `7e2073c2` | `Rule` | `Convergence via Differences` | `if sum \|a_(n+1) - a_n\| < inf then (a_n) converges (bounded variation implies convergence)` |
| 147 | `6e010b20` | `Rule` | `Banach Fixed-Point Theorem: (X, d) complete, g: X` | `X with d(g(x), g(y)) <= q d(x, y), q < 1 => unique fixed point x*, iteration x_(n+1) = g(x_n) converges for every x_0 with d(x_n, x*) <= q**n d(x_0, x_1)/(1 - q) (a priori) and <= q d(x_n, x_(n-1))/(1 - q) (a posteriori)` |
| 148 | `607899c0` | `Rule` | `Fixed-Point Iteration in R` | `g differentiable, \|g'\| <= q < 1 on an interval invariant under g => convergence to the unique fixed point with linear rate \|g'(x*)\|` |
| 149 | `0ca20a0a` | `Rule` | `Local Convergence of Fixed-Point Iteration: \|g'(x*)\| < 1 => x_n` | `x* for x_0 close; \|g'(x*)\| > 1 => repelling; g'(x*) = 0 and g''(x*) != 0 => quadratic convergence` |
| 150 | `aa546021` | `Rule` | `Monotone Iteration (Tarski/Knaster Form)` | `g continuous and increasing on [a, b], g(a) >= a, g(b) <= b => x_(n+1) = g(x_n) starting at a (or b) converges monotonically to the least (greatest) fixed point` |
| 151 | `97f7718d` | `Rule` | `Brouwer-Type Bound for Recursive Sequences` | `if x_(n+1) = g(x_n) is monotone and bounded, then lim x_n = L solves L = g(L); choose the root in the invariant interval consistent with monotonicity` |
| 152 | `2ce5eacf` | `Rule` | `Limit Superior of Ratios (Cauchy-Hadamard)` | `radius of convergence of sum a_n z**n is R = 1/limsup \|a_n\|**(1/n) = lim \|a_n/a_(n+1)\| when the latter limit exists` |
| 153 | `fed22b71` | `Rule` | `Raabe-Duhamel Type Criterion: a_n > 0, n(a_n/a_(n+1) - 1)` | `R: R > 1 => sum a_n converges; R < 1 => diverges; a_n ~ C n**(-R) when more precise expansions hold` |
| 154 | `700bb0a6` | `Rule` | `Gauss Test` | `a_n/a_(n+1) = 1 + h/n + O(1/n**(1 + delta)) => sum a_n converges iff h > 1` |
| 155 | `92be2d6e` | `Rule` | `Kummer's Test` | `a_n, c_n > 0, K = lim (c_n a_n/a_(n+1) - c_(n+1)): K > 0 and sum 1/c_n = inf => sum a_n converges; K < 0 and sum 1/c_n = inf => diverges` |
| 156 | `5ddd5b33` | `Rule` | `Bertrand's Test` | `sum 1/(n (ln n)**p) converges iff p > 1; a_n/a_(n+1) = 1 + 1/n + B/(n ln n) + o(1/(n ln n)) => converges iff B > 1` |
| 157 | `db5b5f60` | `Rule` | `Comparison Test` | `0 <= a_n <= b_n eventually, sum b_n < inf => sum a_n < inf; sum a_n = inf => sum b_n = inf` |
| 158 | `a9017d52` | `Rule` | `Limit Comparison Test: a_n, b_n > 0, a_n/b_n` | `c in (0, inf) => sum a_n and sum b_n converge or diverge together` |
| 159 | `fa402340` | `Rule` | `Cauchy Condensation Test (Series Comparison)` | `a_n >= 0 non-increasing => sum a_n and sum 2**n a_(2**n) converge or diverge together` |
| 160 | `a1e545cd` | `Rule` | `Integral Test` | `f positive decreasing => sum f(n) converges <=> integral(1..inf) f < inf; remainder bounds integral(N+1..inf) f <= sum_(n>N) f(n) <= integral(N..inf) f` |
| 161 | `5d8c2fdb` | `Rule` | `Absolute versus Conditional Convergence` | `sum \|a_n\| < inf => sum a_n converges; the converse fails (alternating harmonic series)` |
| 162 | `987eaea8` | `Rule` | `Riemann Rearrangement` | `a conditionally convergent real series can be rearranged to converge to any real number, or to +-inf, or to diverge by oscillation; absolutely convergent series are invariant under rearrangement` |
| 163 | `f6900d06` | `Rule` | `Cauchy Product and Mertens Theorem` | `sum a_n abs. convergent, sum b_n convergent => Cauchy product converges to AB; both only conditionally convergent => may diverge` |
| 164 | `f8c98b39` | `Rule` | `Abel's Continuity Theorem` | `sum a_n converges => lim_(x->1-) sum a_n x**n = sum a_n; converse needs Tauber's condition` |
| 165 | `41650cbf` | `Rule` | `Tauber's Theorem: lim_(x->1-) sum a_n x**n = S and n a_n` | `0 => sum a_n = S` |
| 166 | `465a276e` | `Rule` | `Cesaro Summation (C,1)` | `s_n = a_0 + ... + a_n, sigma_n = (s_0 + ... + s_n)/(n + 1); (C,1) sum = lim sigma_n; regular (convergent series keep their sum)` |
| 167 | `cbb4e7ea` | `Rule` | `Hardy's Tauberian Theorem for (C,1)` | `(C,1)-summable and a_n = O(1/n) => convergent to the same sum` |
| 168 | `192db4c7` | `Rule` | `Euler Transform of a Series` | `sum_(n>=0) (-1)**n a_n = sum_(n>=0) (-1)**n Delta**n a_0/2**(n+1) (Delta forward difference), accelerating alternating series` |
| 169 | `59386682` | `Rule` | `Leibniz Alternating Series Test (Remainder Bound)` | `b_n decreasing to 0 => sum (-1)**n b_n converges and the remainder satisfies \|R_N\| <= b_(N+1) with the sign of the first omitted term` |
| 170 | `51dae8e8` | `Rule` | `Uniform Convergence of Sequences of Functions: f_n` | `f uniformly on E <=> sup_E \|f_n - f\| -> 0; implies pointwise convergence, preserves continuity, allows integration under the limit on compact intervals` |
| 171 | `9430afa1` | `Rule` | `Egorov and Pointwise Convergence` | `pointwise convergence on a finite measure space is uniform off sets of arbitrarily small measure` |
| 172 | `d249fcc0` | `Rule` | `Sequential Compactness in Metric Spaces` | `compact <=> sequentially compact <=> complete and totally bounded` |
| 173 | `c18a7ed2` | `Rule` | `Equivalent Forms of Completeness of R` | `monotone convergence theorem, nested interval property, Bolzano-Weierstrass, Cauchy criterion with the Archimedean property, supremum axiom` |
| 174 | `857dd751` | `Rule` | `Continued Fraction Convergence (Seidel-Stern)` | `[b_0; b_1, b_2, ...] with b_n > 0 converges <=> sum b_n = inf` |
| 175 | `82111b69` | `Rule` | `Worpitzky and Pringsheim Criteria (Continued Fractions)` | `K(a_n/1) converges if \|a_n\| <= 1/4 (Worpitzky: all tails stay in the disc \|z\| <= 1/2); K(a_n/b_n) converges if \|b_n\| >= \|a_n\| + 1 (Pringsheim)` |


#### P04.C03 Limits of Sequences Table (Explicit, Recursive, and Classical)  (leaves 176..263, 88 leaves)

| ord | key | kind | expression | limit (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Elementary explicit sequences** | |
| 176 | `ae3e66f0` | `Row` | `1/n**p (p > 0)` | `0` |
| 177 | `86f9d823` | `Row` | `n/(n + 1)` | `1` |
| 178 | `b4177d52` | `Row` | `(n**2 + 3n)/(2n**2 + 1)` | `1 / 2` |
| 179 | `de2f23ab` | `Row` | `(-1)**n / n` | `0` |
| 180 | `47fc53f2` | `Row` | `(-1)**n` | `DNE (limsup 1, liminf -1)` |
| 181 | `ba6eaede` | `Row` | `sin(n)` | `DNE (limsup 1, liminf -1: n mod 2*pi is dense)` |
| 182 | `66908e24` | `Row` | `sin(n*pi/2)` | `DNE (period 4: 0, 1, 0, -1)` |
| 183 | `6580e77b` | `Row` | `cos(n*pi) / n` | `0` |
| 184 | `34cc5946` | `Row` | `sqrt(n + 1) - sqrt(n)` | `0` |
| 185 | `e1c96b7c` | `Row` | `sqrt(n**2 + n) - n` | `1 / 2` |
| 186 | `49a34cdc` | `Row` | `n * (sqrt(n**2 + 1) - n)` | `1 / 2` |
| 187 | `e6f578fa` | `Row` | `n**(1/n)` | `1` |
| 188 | `f4d26def` | `Row` | `a**(1/n) (a > 0)` | `1` |
| 189 | `3f977d5c` | `Row` | `n**(1/n) - 1 ~ ln(n)/n` | `0` |
| 190 | `1e725562` | `Row` | `q**n` | `0 (\|q\| < 1); 1 (q = 1); +inf (q > 1); DNE (q <= -1)` |
| 191 | `f37cd60b` | `Row` | `n**k * q**n` | `0 (\|q\| < 1, k fixed)` |
| 192 | `b3ba6595` | `Row` | `n! / n**n` | `0` |
| 193 | `925bb9de` | `Row` | `a**n / n!` | `0 (a real)` |
| 194 | `68e7225c` | `Row` | `n**k / a**n` | `0 (a > 1)` |
| 195 | `eb6b05e3` | `Row` | `ln(n) / n**p` | `0 (p > 0)` |
| 196 | `9e496bf5` | `Row` | `n / ln(n)` | `+inf` |
| 197 | `d1635ae0` | `Row` | `(1 + 1/n)**n` | `e (increasing, bounded above by 3)` |
| 198 | `380d8527` | `Row` | `(1 + 1/n)**(n + 1)` | `e (decreasing)` |
| 199 | `f62461a2` | `Row` | `(1 - 1/n)**n` | `1 / e` |
| 200 | `809f661b` | `Row` | `(1 + x/n)**n` | `e**x` |
| 201 | `38536948` | `Row` | `(1 + 1/n**2)**n` | `1` |
| 202 | `9c9b1c1e` | `Row` | `(n/(n + 1))**n` | `1 / e` |
| 203 | `16ad46dc` | `Row` | `n * (e**(1/n) - 1)` | `1` |
| 204 | `4b3a4eb8` | `Row` | `n * ln(1 + 1/n)` | `1` |
| 205 | `476bd6d2` | `Row` | `n * sin(1/n)` | `1` |
| 206 | `81e6e6fc` | `Row` | `n * (1 - cos(1/n))` | `0` |
| 207 | `d4d946a4` | `Row` | `n**2 * (1 - cos(1/n))` | `1 / 2` |
| 208 | `a60c3488` | `Row` | `n * (a**(1/n) - 1)` | `ln(a) (a > 0)` |
| 209 | `1da07536` | `Row` | `sqrt(n) * (n**(1/n) - 1)` | `0 (n**(1/n) - 1 ~ ln(n)/n)` |
| 210 | `231ac2d0` | `Row` | `H_n - ln(n)` | `gamma_E = 0.5772156649...` |
| 211 | `9d77e69a` | `Row` | `(1 + 1/2 + ... + 1/n)/ln(n)` | `1` |
| 212 | `7af1b982` | `Row` | `sum_(k=1..n) 1/(n + k)` | `ln(2)` |
| 213 | `f4ad7182` | `Row` | `(1/n) * sum_(k=1..n) k/n` | `1 / 2` |
| 214 | `77984172` | `Row` | `(1**p + 2**p + ... + n**p)/n**(p + 1)` | `1/(p + 1) (p > -1)` |
| 215 | `054d1fc7` | `Row` | `(1 + 2 + ... + n)/n**2` | `1 / 2` |
| 216 | `0efb15b5` | `Row` | `n!/(sqrt(2*pi*n)*(n/e)**n)` | `1` |
| 217 | `33ec8e6f` | `Row` | `(n!)**(1/n)/n` | `1 / e` |
| 218 | `3a2ed3d6` | `Row` | `((2n)!/(n!)**2)**(1/n)` | `4` |
| 219 | `b7dda38e` | `Row` | `binomial(2n, n)/4**n * sqrt(pi*n)` | `1` |
| 220 | `538f249a` | `Row` | `(a**n + b**n)**(1/n) (a, b >= 0)` | `max(a, b)` |
| 221 | `b176bf94` | `Row` | `(n**2 + n)**(1/2) - (n**2 - n)**(1/2)` | `1` |
| 222 | `d0359a82` | `Row` | `n**3 / (n**3 + 2**n)` | `0` |
| 223 | `c9a1e42d` | `Row` | `(1 + 1/2 + 1/4 + ... + 1/2**n)` | `2` |
| 224 | `8ea8e0f1` | `Row` | `sum_(k=0..n) x**k` | `1/(1 - x) (\|x\| < 1)` |
| 225 | `dbe38f60` | `Row` | `sum_(k=0..n) 1/k!` | `e` |
| 226 | `f27e972e` | `Row` | `sum_(k=1..n) 1/k**2` | `pi**2/6` |
| 227 | `72ece65d` | `Row` | `sum_(k=0..n) (-1)**k/(2k + 1)` | `pi/4` |
| 228 | `1cbdcfa0` | `Row` | `prod_(k=2..n) (1 - 1/k**2)` | `1/2` |
| 229 | `be883ff7` | `Row` | `prod_(k=1..n) (1 + 1/k**2)` | `sinh(pi)/pi` |
| | | | **Recursively defined sequences** | |
| 230 | `8e172429` | `Row` | `a_(n+1) = (a_n + 2/a_n)/2, a_0 > 0` | `sqrt(2) (Babylonian)` |
| 231 | `4b26ac4f` | `Row` | `a_(n+1) = (a_n + c/a_n)/2, a_0 > 0, c > 0` | `sqrt(c) (monotone from n = 1)` |
| 232 | `57f1df2a` | `Row` | `a_(n+1) = sqrt(2 + a_n), a_0 = 0` | `2` |
| 233 | `e0ab8456` | `Row` | `a_(n+1) = sqrt(c + a_n), a_0 >= 0, c > 0` | `(1 + sqrt(1 + 4c))/2` |
| 234 | `76591c63` | `Row` | `a_(n+1) = 1 + 1/a_n, a_0 = 1` | `(1 + sqrt(5))/2 (ratios F_(n+1)/F_n)` |
| 235 | `0e090ffc` | `Row` | `a_(n+1) = 1/(1 + a_n), a_0 = 1` | `(sqrt(5) - 1)/2 = 0.6180339...` |
| 236 | `9eb08226` | `Row` | `a_(n+1) = a_n/2 + 1, a_0 arbitrary` | `2` |
| 237 | `88b19b2b` | `Row` | `a_(n+1) = (a_n + a_(n-1))/2` | `(a_0 + 2*a_1)/3` |
| 238 | `7c83a8f2` | `Row` | `a_(n+1) = a_n**2, \|a_0\| < 1` | `0` |
| 239 | `08890284` | `Row` | `a_(n+1) = a_n**2, \|a_0\| > 1` | `+inf` |
| 240 | `1088358b` | `Row` | `a_(n+1) = a_n**2 + 1/4, a_0 = 0` | `1/2` |
| 241 | `4d557859` | `Row` | `a_(n+1) = cos(a_n), a_0 arbitrary real` | `0.7390851332... (Dottie number)` |
| 242 | `c6c0f3eb` | `Row` | `a_(n+1) = sin(a_n), a_0 in (0, pi)` | `0 (a_n ~ sqrt(3/n))` |
| 243 | `fb1ed9b2` | `Row` | `a_(n+1) = ln(1 + a_n), a_0 > 0` | `0 (a_n ~ 2/n)` |
| 244 | `e0f93e13` | `Row` | `a_(n+1) = a_n - a_n**2, a_0 in (0, 1)` | `0 (a_n ~ 1/n)` |
| 245 | `09f425ea` | `Row` | `a_(n+1) = e**(-a_n)` | `0.5671432904... (omega constant, W(1))` |
| 246 | `789d05de` | `Row` | `a_(n+1) = a_n + 1/a_n, a_0 = 1` | `+inf (a_n ~ sqrt(2n))` |
| 247 | `7c2173a4` | `Row` | `a_(n+1) = a_n + 1/a_n**2, a_0 = 1` | `+inf (a_n ~ (3n)**(1/3))` |
| 248 | `a2a6fa2a` | `Row` | `a_(n+1) = a_n**2 - 2, a_0 = 3` | `+inf (a_n = x**(2**n) + x**(-2**n) with x + 1/x = 3)` |
| 249 | `6a9c0c06` | `Row` | `a_(n+1) = 2*a_n mod 1` | `no limit for a.e. start (chaotic doubling map)` |
| 250 | `4958a1e5` | `Row` | `a_(n+1) = r*a_n*(1 - a_n) (logistic)` | `0 (r <= 1); 1 - 1/r (1 < r < 3); period-2 cycle (3 < r < 1 + sqrt(6)); chaos near r = 4` |
| 251 | `76ec2f8a` | `Row` | `a_(n+1) = (1 + a_n)/(2 + a_n), a_0 = 0` | `(sqrt(5) - 1)/2` |
| 252 | `3d4d1a53` | `Row` | `a_(n+1) = 1/(2 - a_n), a_0 in [0, 1)` | `1 (error ~ 1/n)` |
| 253 | `43472b06` | `Row` | `x_(n+1) = x_n - f(x_n)/f'(x_n) (Newton)` | `root of f; quadratic convergence at simple roots` |
| 254 | `11ecd6c4` | `Row` | `x_(n+1) = (2*x_n + a/x_n**2)/3` | `cbrt(a) (Newton for x**3 = a)` |
| 255 | `9680e756` | `Row` | `x_(n+1) = x_n*(2 - a*x_n), x_0 in (0, 2/a)` | `1/a (Newton reciprocal iteration, division-free)` |
| 256 | `86357902` | `Row` | `x_(n+1) = x_n*(3 - a*x_n**2)/2, x_0 in (0, sqrt(3/a))` | `1/sqrt(a) (Newton for inverse square root)` |
| 257 | `f0f3e31e` | `Row` | `a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n)` | `M(a_0, b_0), the arithmetic-geometric mean (common limit, quadratic)` |
| 258 | `c71a5593` | `Row` | `a_(n+1) = (a_n + b_n)/2, b_(n+1) = 2*a_n*b_n/(a_n + b_n)` | `sqrt(a_0*b_0) (arithmetic-harmonic)` |
| 259 | `e87925d0` | `Row` | `p_n/q_n of [a_0; a_1, a_2, ...]` | `the continued fraction value (converges at rate ~ 1/(q_n q_(n+1)))` |
| 260 | `b51a2f1f` | `Row` | `a_n = (1 + 1/n)**n, b_n = (1 + 1/n)**(n + 1)` | `a_n increases, b_n decreases to e, a_n < e < b_n` |
| 261 | `320b72a2` | `Row` | `a_n = sum_(k=0..n) 1/k!, b_n = a_n + 1/(n*n!)` | `a_n increases, b_n decreases to e (nested interval proof of irrationality)` |
| 262 | `9190671b` | `Row` | `a_n = (1 + 1/n)**n, c_n = sum 1/k!` | `c_n - a_n -> 0 (both -> e)` |
| 263 | `54a83783` | `Row` | `x_n = x_(n-1) + (-1)**n/n (partial sums of ln 2)` | `ln 2` |


### Part P05 — FINITE SUMS, PRODUCTS, AND CLOSED FORMS  (leaves 264..366)


#### P05.C01 Finite Sums Table  (leaves 264..366, 103 leaves)

| ord | key | kind | expression | closed form (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Power sums and Faulhaber polynomials** | |
| 264 | `bad20e23` | `Row` | `sum_(k=1..n) (2k - 1) (odd numbers)` | `n**2` |
| 265 | `b75de55d` | `Row` | `sum_(k=1..n) 2k (even numbers)` | `n*(n + 1)` |
| 266 | `5d7369f4` | `Row` | `sum_(k=1..n) k**4` | `n*(n + 1)*(2n + 1)*(3n**2 + 3n - 1)/30` |
| 267 | `5e736b87` | `Row` | `sum_(k=1..n) k**5` | `n**2*(n + 1)**2*(2n**2 + 2n - 1)/12` |
| 268 | `5f736d1a` | `Row` | `sum_(k=1..n) k**6` | `n*(n + 1)*(2n + 1)*(3n**4 + 6n**3 - 3n + 1)/42` |
| 269 | `60736ead` | `Row` | `sum_(k=1..n) k**7` | `n**2*(n + 1)**2*(3n**4 + 6n**3 - n**2 - 4n + 2)/24` |
| 270 | `7e6e13f7` | `Row` | `sum_(k=1..n) (2k - 1)**2` | `n*(2n - 1)*(2n + 1)/3` |
| 271 | `7d6e1264` | `Row` | `sum_(k=1..n) (2k - 1)**3` | `n**2*(2n**2 - 1)` |
| 272 | `acf4b9c1` | `Row` | `sum_(k=1..n) (2k)**2` | `2n*(n + 1)*(2n + 1)/3` |
| 273 | `ab80249a` | `Row` | `sum_(k=1..n) k*(k + 1)` | `n*(n + 1)*(n + 2)/3` |
| 274 | `b844805f` | `Row` | `sum_(k=1..n) k*(k + 1)*(k + 2)` | `n*(n + 1)*(n + 2)*(n + 3)/4` |
| 275 | `c19ad86b` | `Row` | `sum_(k=1..n) k*(k + 1)*(k + 2)*(k + 3)` | `n*(n + 1)*(n + 2)*(n + 3)*(n + 4)/5` |
| 276 | `563b9866` | `Row` | `sum_(k=1..n) k*(k + 1)/2 (tetrahedral numbers)` | `n*(n + 1)*(n + 2)/6` |
| 277 | `e18f6f58` | `Row` | `sum_(k=1..n) k**2*(k + 1)` | `n*(n + 1)*(n + 2)*(3n + 1)/12` |
| 278 | `edd7290e` | `Row` | `sum_(k=1..n) k * k!` | `(n + 1)! - 1` |
| 279 | `ca84b8dc` | `Row` | `sum_(k=1..n) (k**3 - (k - 1)**3)` | `n**3 (telescoping)` |
| 280 | `254fecce` | `Row` | `sum_(k=1..n) floor(k/2)` | `floor(n**2/4)` |
| 281 | `7129e5ba` | `Row` | `sum_(k=1..n) floor(n/k)` | `sum_(m=1..n) d(m) (number of divisors summed; = number of lattice points under the hyperbola; ~ n*ln(n) + (2*gamma_E - 1)*n)` |
| 282 | `558866fb` | `Row` | `sum_(k=1..n) k*floor(n/k)` | `sum_(m=1..n) sigma(m) (sigma = sum of divisors)` |
| 283 | `24fb25f7` | `Row` | `sum_(k=1..n) gcd(k, n)` | `sum_(d\\|n) d*phi(n/d) (Pillai arithmetical function)` |
| 284 | `5d914116` | `Row` | `sum_(k=1..n) phi(k) (Euler totient summatory)` | `~ 3*n**2/pi**2` |
| | | | **Geometric, arithmetico-geometric, and related finite sums** | |
| 285 | `8ea8e0f1` | `Row` | `sum_(k=0..n) x**k` | `(1 - x**(n + 1))/(1 - x) (x != 1)` |
| 286 | `45d4e536` | `Row` | `sum_(k=m..n) x**k` | `(x**m - x**(n + 1))/(1 - x) (x != 1)` |
| 287 | `fda47784` | `Row` | `sum_(k=0..n) k*x**k` | `x*(1 - (n + 1)*x**n + n*x**(n + 1))/(1 - x)**2 (x != 1)` |
| 288 | `d087ebb4` | `Row` | `sum_(k=0..n) k**2*x**k` | `x*(1 + x - (n + 1)**2*x**n + (2n**2 + 2n - 1)*x**(n + 1) - n**2*x**(n + 2))/(1 - x)**3 (x != 1)` |
| 289 | `79184e4e` | `Row` | `sum_(k=1..n) k/2**k` | `2 - (n + 2)/2**n` |
| 290 | `06cae6d5` | `Row` | `sum_(k=1..n) k*2**k` | `(n - 1)*2**(n + 1) + 2` |
| 291 | `3fb15d9f` | `Row` | `sum_(k=1..n) k**2*2**k` | `(n**2 - 2n + 3)*2**(n + 1) - 6` |
| 292 | `d49a5d69` | `Row` | `sum_(k=0..n) (2k + 1)*x**k` | `(1 + x - (2n + 3)*x**(n + 1) + (2n + 1)*x**(n + 2))/(1 - x)**2 (x != 1)` |
| 293 | `111ddc37` | `Row` | `sum_(k=0..n) 2**k` | `2**(n + 1) - 1` |
| 294 | `65d717da` | `Row` | `sum_(k=0..n) 3**k` | `(3**(n + 1) - 1)/2` |
| 295 | `5257836a` | `Row` | `sum_(k=0..n) (-1)**k` | `(1 + (-1)**n)/2` |
| 296 | `beb75e30` | `Row` | `sum_(k=1..n) (-1)**k * k` | `(-1)**n*floor((n + 1)/2)` |
| 297 | `4433baa1` | `Row` | `sum_(k=1..n) (-1)**(k+1) * k**2` | `(-1)**(n+1)*n*(n + 1)/2` |
| 298 | `46f3c60c` | `Row` | `sum_(k=1..n) (-1)**(k+1) * (2k - 1)` | `(-1)**(n+1)*n` |
| | | | **Telescoping and partial-fraction sums** | |
| 299 | `74096ac7` | `Row` | `sum_(k=1..n) 1/(k*(k + 1))` | `n/(n + 1)` |
| 300 | `913282d2` | `Row` | `sum_(k=1..n) 1/(k*(k + 2))` | `3/4 - (2n + 3)/(2*(n + 1)*(n + 2))` |
| 301 | `6efd4f28` | `Row` | `sum_(k=1..n) 1/(k*(k + 1)*(k + 2))` | `1/4 - 1/(2*(n + 1)*(n + 2))` |
| 302 | `ce880a42` | `Row` | `sum_(k=1..n) 1/((2k - 1)*(2k + 1))` | `n/(2n + 1)` |
| 303 | `c00411ab` | `Row` | `sum_(k=1..n) 1/((3k - 2)*(3k + 1))` | `n/(3n + 1)` |
| 304 | `abe10456` | `Row` | `sum_(k=1..n) k/(k + 1)!` | `1 - 1/(n + 1)!` |
| 305 | `62082eb2` | `Row` | `sum_(k=1..n) (k**2 + k - 1)/(k + 2)!` | `1/2 - (n + 1)/(n + 2)!` |
| 306 | `88954e5b` | `Row` | `sum_(k=1..n) 1/(sqrt(k) + sqrt(k + 1))` | `sqrt(n + 1) - 1` |
| 307 | `59924333` | `Row` | `sum_(k=1..n) ln(1 + 1/k)` | `ln(n + 1)` |
| 308 | `10ce1f56` | `Row` | `sum_(k=1..n) ln(1 - 1/(k + 1)**2)` | `ln((n + 2)/(2*(n + 1)))` |
| 309 | `197b80ca` | `Row` | `sum_(k=1..n) atan(1/(2k**2))` | `atan(n/(n + 1))` |
| 310 | `d5d3f947` | `Row` | `sum_(k=1..n) (1/k - 1/(k + 2))` | `3/2 - 1/(n + 1) - 1/(n + 2)` |
| 311 | `614cba34` | `Row` | `sum_(k=2..n) 1/(k**2 - 1)` | `3/4 - (2n + 1)/(2n*(n + 1))` |
| 312 | `087bcb87` | `Row` | `sum_(k=1..n) 1/(4k**2 - 1)` | `n/(2n + 1)` |
| 313 | `7abf222b` | `Row` | `sum_(k=1..n) k/(k**4 + k**2 + 1)` | `n*(n + 1)/(2*(n**2 + n + 1))` |
| 314 | `08ea40dc` | `Row` | `sum_(k=1..n) 1/(k*(k + 1)*(k + 2)*(k + 3))` | `1/18 - 1/(3*(n + 1)*(n + 2)*(n + 3))` |
| | | | **Binomial-coefficient sums** | |
| 315 | `b5369a79` | `Row` | `sum_(k=0..n) C(n, k)` | `2**n` |
| 316 | `fb4f98bc` | `Row` | `sum_(k=0..n) k*C(n, k)` | `n*2**(n - 1)` |
| 317 | `cf8ad54c` | `Row` | `sum_(k=0..n) k**2*C(n, k)` | `n*(n + 1)*2**(n - 2)` |
| 318 | `7ca28b75` | `Row` | `sum_(k=0..n) (-1)**k*C(n, k)` | `0 (n >= 1)` |
| 319 | `331acb51` | `Row` | `sum_(k=0..n) C(n, k)**2` | `C(2n, n) (Vandermonde)` |
| 320 | `de0f6288` | `Row` | `sum_(k=0..r) C(m, k)*C(n, r - k)` | `C(m + n, r) (Vandermonde convolution)` |
| 321 | `ee132df7` | `Row` | `sum_(k=r..n) C(k, r)` | `C(n + 1, r + 1) (hockey stick)` |
| 322 | `9b29702b` | `Row` | `sum_(k=0..n) C(r + k, k)` | `C(r + n + 1, n)` |
| 323 | `4563fdc9` | `Row` | `sum_(k=0..floor(n/2)) C(n, 2k)` | `2**(n - 1) (n >= 1)` |
| 324 | `9800ebee` | `Row` | `sum_(k=0..n) (-1)**k*C(n, k)/(k + 1)` | `1/(n + 1)` |
| 325 | `2b85e10a` | `Row` | `sum_(k=0..n) C(n, k)/(k + 1)` | `(2**(n + 1) - 1)/(n + 1)` |
| 326 | `0f34132c` | `Row` | `sum_(k=0..n) (-1)**k*C(n, k)*k**j (0 <= j < n)` | `0 (n-th difference of a polynomial of degree < n)` |
| 327 | `9cb31658` | `Row` | `sum_(k=0..n) (-1)**k*C(n, k)*k**n` | `(-1)**n*n!` |
| 328 | `51e7ffc8` | `Row` | `sum_(k=0..n) C(n, k)*x**k` | `(1 + x)**n (binomial theorem)` |
| 329 | `b3e91097` | `Row` | `sum_(k=0..n) C(2k, k)*C(2(n - k), n - k)` | `4**n` |
| 330 | `a93381d6` | `Row` | `sum_(k=0..n) C(n, k)*F_k (Fibonacci)` | `F_(2n)` |
| 331 | `7552b0d8` | `Row` | `sum_(k=0..n) C(n, k)*L_k (Lucas)` | `L_(2n)` |
| 332 | `9840beae` | `Row` | `sum_(k=0..n) C(n, k)*C(n + k, k)` | `sum_(k) C(n,k) C(n+k,k) = central Delannoy number D(n,n)` |
| 333 | `7da5cb00` | `Row` | `sum_(k=0..n) C(k, m)*C(n - k, r)` | `C(n + 1, m + r + 1) (Chu-Vandermonde, upper index)` |
| 334 | `89e2467b` | `Row` | `sum_(k=0..n) k*C(n, k)*x**k` | `n*x*(1 + x)**(n - 1)` |
| 335 | `9f5022fe` | `Row` | `sum_(k=0..n) C(n, k)*(-1)**k*(x - k)**n` | `n! (n-th finite difference of x**n)` |
| | | | **Fibonacci, Lucas, and recurrence-sequence sums (F_0 = 0, F_1 = 1; L_0 = 2, L_1 = 1)** | |
| 336 | `9f74d955` | `Row` | `sum_(k=1..n) F_k` | `F_(n + 2) - 1` |
| 337 | `01e20608` | `Row` | `sum_(k=1..n) F_(2k - 1)` | `F_(2n)` |
| 338 | `456d718e` | `Row` | `sum_(k=1..n) F_(2k)` | `F_(2n + 1) - 1` |
| 339 | `230ba855` | `Row` | `sum_(k=1..n) F_k**2` | `F_n*F_(n + 1)` |
| 340 | `09c754fb` | `Row` | `sum_(k=1..n) L_k` | `L_(n + 2) - 3` |
| 341 | `e1d8703b` | `Row` | `sum_(k=1..n) L_k**2` | `L_n*L_(n + 1) - 2` |
| 342 | `4efb02b6` | `Row` | `sum_(k=0..n) F_k*F_(n - k)` | `(n*L_n - F_n)/5` |
| 343 | `61e15016` | `Row` | `sum_(k=1..n) k*F_k` | `n*F_(n + 2) - F_(n + 3) + 2` |
| 344 | `6f00f2bc` | `Row` | `sum_(k=1..n) (-1)**(k+1)*F_k` | `1 + (-1)**(n+1)*F_(n - 1)` |
| 345 | `fae3ddd5` | `Row` | `sum_(k=0..n) F_(k + m)` | `F_(n + m + 2) - F_(m + 1)` |
| | | | **Harmonic-number sums** | |
| 346 | `a5c4c49f` | `Row` | `sum_(k=1..n) H_k` | `(n + 1)*H_n - n` |
| 347 | `12210d53` | `Row` | `sum_(k=1..n) 1/k**2 (H_n^(2))` | `pi**2/6 - 1/n + O(1/n**2)` |
| 348 | `93a3fb16` | `Row` | `sum_(k=1..n) (-1)**(k-1)/k` | `H_n - H_(floor(n/2))` |
| 349 | `d7d134a1` | `Row` | `sum_(k=1..n) H_k/k` | `(H_n**2 + H_n^(2))/2 where H_n^(2) = sum 1/k**2` |
| 350 | `ff665dfd` | `Row` | `sum_(k=1..n) C(n, k)*(-1)**(k+1)/k` | `H_n` |
| 351 | `8ba0a4fd` | `Row` | `sum_(k=1..n) H_k*(-1)**(k+1)*C(n,k)` | `1/n` |
| 352 | `df3a5d94` | `Row` | `sum_(k=1..n) 1/(k*C(n, k))` | `(1/2**n)*sum_(j=1..n) 2**j/j` |
| 353 | `ee6c8765` | `Row` | `sum_(k=0..n) 1/C(n, k)` | `(n + 1)/2**(n + 1) * sum_(j=1..n+1) 2**j/j` |
| | | | **Trigonometric and root-of-unity finite sums** | |
| 354 | `43493f3e` | `Row` | `sum_(k=0..n-1) e**(2*pi*i*j*k/n)` | `n if n divides j, else 0 (orthogonality of roots of unity)` |
| 355 | `2320ba7c` | `Row` | `sum_(k=1..n) cos(k*t)` | `sin(n*t/2)*cos((n + 1)*t/2)/sin(t/2) (t not a multiple of 2*pi)` |
| 356 | `940ec34b` | `Row` | `sum_(k=1..n) sin(k*t)` | `sin(n*t/2)*sin((n + 1)*t/2)/sin(t/2) (t not a multiple of 2*pi)` |
| 357 | `1922567b` | `Row` | `1 + 2*sum_(k=1..n) cos(k*t) (Dirichlet kernel D_n)` | `sin((n + 1/2)*t)/sin(t/2)` |
| 358 | `d38a6021` | `Row` | `sum_(k=0..n-1) cos(2*pi*k/n)` | `0 (n >= 2)` |
| 359 | `ebf917eb` | `Row` | `sum_(k=1..n-1) sin(k*pi/n)**2` | `n/2` |
| 360 | `e7c8ec8f` | `Row` | `sum_(k=1..n-1) cot(k*pi/n)**2` | `(n - 1)*(n - 2)/3` |
| 361 | `1cc2cab4` | `Row` | `sum_(k=1..n-1) csc(k*pi/n)**2` | `(n**2 - 1)/3` |
| 362 | `abd39ed7` | `Row` | `prod_(k=1..n-1) 2*sin(k*pi/n)` | `n` |
| 363 | `98117d23` | `Row` | `prod_(k=1..n) cos(t/2**k)` | `sin(t)/(2**n*sin(t/2**n))` |
| 364 | `cb72b07a` | `Row` | `sum_(k=1..n) sin((2k - 1)*t)` | `sin(n*t)**2/sin(t)` |
| 365 | `9fe466de` | `Row` | `sum_(k=1..n) cos(k*t)**2` | `n/2 + sin(n*t)*cos((n + 1)*t)/(2*sin(t))` |
| 366 | `22a7a913` | `Row` | `sum_(k=0..n-1) (x + e**(2*pi*i*k/n)*y)**n` | `n*(x**n + y**n)` |


### Part P06 — INFINITE SERIES SUMS AND CLASSICAL SERIES REPRESENTATIONS  (leaves 367..495)


#### P06.C01 Infinite Series Table  (leaves 367..495, 129 leaves)

| ord | key | kind | expression | sum (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **Zeta and Dirichlet-eta values** | |
| 367 | `25c7e863` | `Row` | `sum_(n=1..inf) 1/n**2` | `pi**2/6 (Basel)` |
| 368 | `2bc7f1d5` | `Row` | `sum_(n=1..inf) 1/n**4` | `pi**4/90` |
| 369 | `29c7eeaf` | `Row` | `sum_(n=1..inf) 1/n**6` | `pi**6/945` |
| 370 | `2fc7f821` | `Row` | `sum_(n=1..inf) 1/n**8` | `pi**8/9450` |
| 371 | `d2b502b2` | `Row` | `sum_(n=1..inf) 1/n**10` | `pi**10/93555` |
| 372 | `24c7e6d0` | `Row` | `sum_(n=1..inf) 1/n**3` | `zeta(3) = 1.2020569031... (Apery constant, irrational)` |
| 373 | `2ac7f042` | `Row` | `sum_(n=1..inf) 1/n**5` | `zeta(5) = 1.0369277551...` |
| 374 | `e4c78210` | `Row` | `sum_(n=1..inf) 1/n**s` | `zeta(s) (Re s > 1; zeta(2k) = (-1)**(k+1)*B_(2k)*(2*pi)**(2k)/(2*(2k)!))` |
| 375 | `dc7a1594` | `Row` | `sum_(n=1..inf) (-1)**(n-1)/n` | `ln(2)` |
| 376 | `d7e2da06` | `Row` | `sum_(n=1..inf) (-1)**(n-1)/n**2` | `pi**2/12` |
| 377 | `d8e2db99` | `Row` | `sum_(n=1..inf) (-1)**(n-1)/n**3` | `3*zeta(3)/4` |
| 378 | `d9e2dd2c` | `Row` | `sum_(n=1..inf) (-1)**(n-1)/n**4` | `7*pi**4/720` |
| 379 | `18e34059` | `Row` | `sum_(n=1..inf) (-1)**(n-1)/n**s` | `eta(s) = (1 - 2**(1 - s))*zeta(s) (Re s > 0)` |
| 380 | `48a6653c` | `Row` | `sum_(n=1..inf) 1/(2n - 1)**2` | `pi**2/8` |
| 381 | `46a66216` | `Row` | `sum_(n=1..inf) 1/(2n - 1)**4` | `pi**4/96` |
| 382 | `09a6020f` | `Row` | `sum_(n=1..inf) 1/(2n - 1)**s` | `(1 - 2**(-s))*zeta(s) (Re s > 1)` |
| 383 | `30193175` | `Row` | `sum_(n=0..inf) (-1)**n/(2n + 1)` | `pi/4 (Gregory-Leibniz)` |
| 384 | `e0813c75` | `Row` | `sum_(n=0..inf) (-1)**n/(2n + 1)**2` | `Catalan constant G = 0.9159655941...` |
| 385 | `df813ae2` | `Row` | `sum_(n=0..inf) (-1)**n/(2n + 1)**3` | `pi**3/32` |
| 386 | `38ab3404` | `Row` | `sum_(n=1..inf) 1/(4n**2 - 1)` | `1/2` |
| 387 | `c74a6ca9` | `Row` | `sum_(n=1..inf) 1/(n*(n + 1))` | `1` |
| 388 | `82fd9a9d` | `Row` | `sum_(n=1..inf) 1/(n*(n + 1)*(n + 2))` | `1/4` |
| 389 | `9c9be0af` | `Row` | `sum_(n=1..inf) 1/(n**2*(n + 1)**2)` | `pi**2/3 - 3` |
| 390 | `14ef2464` | `Row` | `sum_(n=1..inf) 1/(n**2 + 1)` | `(pi*coth(pi) - 1)/2` |
| 391 | `3bce2af4` | `Row` | `sum_(n=1..inf) 1/(n**2 + a**2)` | `(pi*a*coth(pi*a) - 1)/(2*a**2) (a != 0)` |
| 392 | `3b36c593` | `Row` | `sum_(n=-inf..inf) 1/(n**2 + a**2)` | `pi*coth(pi*a)/a (a > 0)` |
| 393 | `c7ab65b2` | `Row` | `sum_(n=1..inf) (-1)**n/(n**2 + a**2)` | `(pi*a/sinh(pi*a) - 1)/(2*a**2) (a != 0)` |
| 394 | `090f3412` | `Row` | `sum_(n=1..inf) 1/(n**2 - a**2)` | `(1 - pi*a*cot(pi*a))/(2*a**2) (a not an integer)` |
| 395 | `77896bc0` | `Row` | `sum_(n=1..inf) mu(n)/n**s` | `1/zeta(s) (Re s > 1)` |
| 396 | `0928292b` | `Row` | `sum_(n=1..inf) phi(n)/n**s` | `zeta(s - 1)/zeta(s) (Re s > 2)` |
| 397 | `b9db3eeb` | `Row` | `sum_(n=1..inf) sigma(n)/n**s` | `zeta(s)*zeta(s - 1) (Re s > 2)` |
| 398 | `32989ed8` | `Row` | `sum_(n=1..inf) d(n)/n**s` | `zeta(s)**2 (Re s > 1)` |
| 399 | `807bfaa3` | `Row` | `sum_(n=1..inf) lambda(n)/n**s (Liouville)` | `zeta(2s)/zeta(s) (Re s > 1)` |
| 400 | `41571130` | `Row` | `sum_(n=1..inf) \|mu(n)\|/n**s` | `zeta(s)/zeta(2s) (Re s > 1)` |
| 401 | `3f471bc9` | `Row` | `sum_(n=1..inf) Lambda(n)/n**s` | `-zeta'(s)/zeta(s) (Re s > 1)` |
| 402 | `de498f95` | `Row` | `prod_(p prime) 1/(1 - p**(-s))` | `zeta(s) (Euler product, Re s > 1)` |
| 403 | `89b22201` | `Row` | `sum_(p prime) 1/p**2` | `0.4522474200... (prime zeta P(2))` |
| 404 | `402d0569` | `Row` | `sum_(p prime) 1/p` | `+inf (diverges like ln ln x over p <= x)` |
| 405 | `f63e29e9` | `Row` | `sum_(twin primes p, p + 2) (1/p + 1/(p + 2))` | `B_2 = 1.9021605831... (Brun constant, converges)` |
| | | | **Geometric, power, and exponential series** | |
| 406 | `447f2916` | `Row` | `sum_(n=0..inf) x**n` | `1/(1 - x) (\|x\| < 1)` |
| 407 | `c413e015` | `Row` | `sum_(n=1..inf) n*x**n` | `x/(1 - x)**2 (\|x\| < 1)` |
| 408 | `f8fad5e5` | `Row` | `sum_(n=1..inf) n**2*x**n` | `x*(1 + x)/(1 - x)**3 (\|x\| < 1)` |
| 409 | `5f837e48` | `Row` | `sum_(n=1..inf) n**3*x**n` | `x*(1 + 4x + x**2)/(1 - x)**4 (\|x\| < 1)` |
| 410 | `7f191cdd` | `Row` | `sum_(n=0..inf) C(n + k, k)*x**n` | `1/(1 - x)**(k + 1) (\|x\| < 1)` |
| 411 | `fb056118` | `Row` | `sum_(n=1..inf) n/2**n` | `2` |
| 412 | `59cd3328` | `Row` | `sum_(n=1..inf) n**2/2**n` | `6` |
| 413 | `43d987e9` | `Row` | `sum_(n=1..inf) n**3/2**n` | `26` |
| 414 | `cd8a8e2a` | `Row` | `sum_(n=0..inf) x**n/n!` | `e**x` |
| 415 | `f7d92205` | `Row` | `sum_(n=0..inf) 1/n!` | `e` |
| 416 | `25cba31b` | `Row` | `sum_(n=0..inf) (-1)**n/n!` | `1/e` |
| 417 | `b1fd80ee` | `Row` | `sum_(n=0..inf) n/n!` | `e` |
| 418 | `b5ce1b3c` | `Row` | `sum_(n=0..inf) n**2/n!` | `2*e` |
| 419 | `eeb9d041` | `Row` | `sum_(n=0..inf) n**3/n!` | `5*e` |
| 420 | `aa8787fa` | `Row` | `sum_(n=0..inf) n**4/n!` | `15*e` |
| 421 | `c5dfdef9` | `Row` | `sum_(n=0..inf) n**k/n!` | `B_k*e (Bell number B_k; Dobinski formula)` |
| 422 | `7d5db3ca` | `Row` | `sum_(n=0..inf) 1/(2n)!` | `cosh(1) = 1.5430806348...` |
| 423 | `36eaa8da` | `Row` | `sum_(n=0..inf) 1/(2n + 1)!` | `sinh(1) = 1.1752011936...` |
| 424 | `dc039507` | `Row` | `sum_(n=1..inf) 1/(n*n!)` | `Ei(1) - gamma_E = 1.3179021514...` |
| 425 | `81ebbb80` | `Row` | `sum_(n=0..inf) 1/(n + 1)!` | `e - 1` |
| 426 | `1fbe7088` | `Row` | `sum_(n=1..inf) n/(n + 1)!` | `1` |
| 427 | `a1b71d3c` | `Row` | `sum_(n=1..inf) x**n/n` | `-ln(1 - x) (-1 <= x < 1)` |
| 428 | `3ded76e4` | `Row` | `sum_(n=1..inf) 1/(n*2**n)` | `ln(2)` |
| 429 | `36aaf96f` | `Row` | `sum_(n=1..inf) 1/(n*3**n)` | `ln(3/2)` |
| 430 | `7a999380` | `Row` | `sum_(n=1..inf) (-1)**(n+1)*x**n/n` | `ln(1 + x) (-1 < x <= 1)` |
| 431 | `d65246bb` | `Row` | `sum_(n=0..inf) x**(2n+1)/(2n + 1)` | `atanh(x) (\|x\| < 1)` |
| 432 | `a2d677ea` | `Row` | `sum_(n=0..inf) (-1)**n*x**(2n+1)/(2n + 1)` | `atan(x) (\|x\| <= 1)` |
| 433 | `7cd67690` | `Row` | `sum_(n=0..inf) C(2n, n)*x**(2n + 1)/(4**n*(2n + 1))` | `asin(x) (\|x\| <= 1)` |
| 434 | `997d7a2c` | `Row` | `sum_(n=0..inf) C(2n, n)*x**n` | `1/sqrt(1 - 4x) (\|x\| < 1/4)` |
| 435 | `16ae2705` | `Row` | `sum_(n=0..inf) Catalan_n*x**n` | `(1 - sqrt(1 - 4x))/(2x) (\|x\| <= 1/4)` |
| 436 | `169e8ba5` | `Row` | `sum_(n=0..inf) (-1)**n*x**(2n)/(2n)!` | `cos(x)` |
| 437 | `229e9491` | `Row` | `sum_(n=0..inf) (-1)**n*x**(2n+1)/(2n+1)!` | `sin(x)` |
| 438 | `d0678d95` | `Row` | `sum_(n=0..inf) C(a, n)*x**n` | `(1 + x)**a (\|x\| < 1, generalized binomial series)` |
| | | | **Binomial-reciprocal, harmonic-number, and Fibonacci series** | |
| 439 | `de4f3ee8` | `Row` | `sum_(n=0..inf) 1/C(2n, n)` | `4/3 + 2*pi*sqrt(3)/27` |
| 440 | `fe668192` | `Row` | `sum_(n=1..inf) 1/(n*C(2n, n))` | `pi*sqrt(3)/9` |
| 441 | `e2d96e1a` | `Row` | `sum_(n=1..inf) 1/(n**2*C(2n, n))` | `pi**2/18` |
| 442 | `2cd2391c` | `Row` | `sum_(n=1..inf) (-1)**(n+1)/(n**3*C(2n, n))` | `2*zeta(3)/5 (Apery series: zeta(3) = (5/2)*sum)` |
| 443 | `5a591581` | `Row` | `sum_(n=1..inf) H_n/n**2` | `2*zeta(3)` |
| 444 | `595913ee` | `Row` | `sum_(n=1..inf) H_n/n**3` | `pi**4/72` |
| 445 | `1d158d2d` | `Row` | `sum_(n=1..inf) (-1)**(n+1)*H_n/n` | `pi**2/12 - ln(2)**2/2` |
| 446 | `a1624272` | `Row` | `sum_(n=1..inf) H_n/(n*2**n)` | `pi**2/12` |
| 447 | `94560e58` | `Row` | `sum_(n=1..inf) H_n*x**n` | `-ln(1 - x)/(1 - x) (\|x\| < 1)` |
| 448 | `3d2c6aa3` | `Row` | `sum_(n=1..inf) H_n/(n*(n + 1))` | `pi**2/6 = zeta(2)` |
| 449 | `8be790f3` | `Row` | `sum_(n=1..inf) H_n**2/n**2` | `17*pi**4/360` |
| 450 | `b13534ef` | `Row` | `sum_(n=1..inf) F_n/2**n` | `2` |
| 451 | `d367eea5` | `Row` | `sum_(n=0..inf) F_n*x**n` | `x/(1 - x - x**2) (\|x\| < 1/phi)` |
| 452 | `2aee31f7` | `Row` | `sum_(n=1..inf) F_n/10**(n+1)` | `1/89` |
| 453 | `713b6ee0` | `Row` | `sum_(n=1..inf) 1/(F_n*F_(n + 2))` | `1` |
| 454 | `e1253d25` | `Row` | `sum_(n=2..inf) 1/(F_(n - 1)*F_(n + 1))` | `1` |
| 455 | `5b7b2496` | `Row` | `sum_(n=1..inf) 1/F_n` | `3.3598856662... (reciprocal Fibonacci constant, irrational)` |
| 456 | `cdaa2e04` | `Row` | `sum_(n=0..inf) 1/F_(2**n)` | `(7 - sqrt(5))/2 (Millin series)` |
| 457 | `3f2bbfa2` | `Row` | `sum_(n=1..inf) 1/(2**n - 1)` | `1.6066951524... (Erdos-Borwein constant, irrational)` |
| | | | **Euler constant and zeta-value series** | |
| 458 | `1ca60192` | `Row` | `gamma_E (Euler-Mascheroni)` | `1 - sum_(k=2..inf) (zeta(k) - 1)/k` |
| 459 | `1ca60192` | `Row` | `gamma_E (Euler-Mascheroni)` | `sum_(k=2..inf) (-1)**k*zeta(k)/k (conditionally convergent partial sums via Abel summation)` |
| 460 | `0602d818` | `Row` | `sum_(k=2..inf) (zeta(k) - 1)` | `1` |
| 461 | `4b655efd` | `Row` | `sum_(k=1..inf) (zeta(2k) - 1)` | `3/4` |
| 462 | `b024c8f1` | `Row` | `sum_(k=1..inf) (zeta(2k + 1) - 1)` | `1/4` |
| 463 | `35ca3f24` | `Row` | `sum_(k=2..inf) (-1)**k*(zeta(k) - 1)` | `1/2` |
| 464 | `6eb3f914` | `Row` | `sum_(k=1..inf) zeta(2k)*x**(2k)` | `(1 - pi*x*cot(pi*x))/2 (\|x\| < 1)` |
| 465 | `55669f27` | `Row` | `sum_(k=2..inf) zeta(k)*x**(k - 1)` | `-gamma_E - psi(1 - x) (\|x\| < 1, psi digamma)` |
| | | | **Trigonometric (Fourier) series** | |
| 466 | `f2fa132b` | `Row` | `sum_(n=1..inf) sin(n*x)/n` | `(pi - x)/2 (0 < x < 2*pi; Abel-convergent sawtooth)` |
| 467 | `41988940` | `Row` | `sum_(n=1..inf) cos(n*x)/n` | `-ln(2*sin(x/2)) (0 < x < 2*pi)` |
| 468 | `5738016a` | `Row` | `sum_(n=1..inf) cos(n*x)/n**2` | `pi**2/6 - pi*x/2 + x**2/4 (0 <= x <= 2*pi)` |
| 469 | `ccd11f98` | `Row` | `sum_(n=1..inf) sin(n*x)/n**3` | `pi**2*x/6 - pi*x**2/4 + x**3/12 (0 <= x <= 2*pi)` |
| 470 | `397c9a97` | `Row` | `sum_(n=1..inf) (-1)**(n+1)*sin(n*x)/n` | `x/2 (-pi < x < pi)` |
| 471 | `1c2f0899` | `Row` | `sum_(n=1..inf) (-1)**n*cos(n*x)/n**2` | `(3*x**2 - pi**2)/12 (-pi <= x <= pi)` |
| 472 | `627b72ef` | `Row` | `sum_(n=1..inf) sin((2n - 1)*x)/(2n - 1)` | `pi/4 (0 < x < pi)` |
| 473 | `05b067c2` | `Row` | `sum_(n=1..inf) cos((2n - 1)*x)/(2n - 1)**2` | `pi*(pi - 2*x)/8 (0 <= x <= pi)` |
| 474 | `3233a880` | `Row` | `sum_(n=0..inf) r**n*cos(n*x)` | `(1 - r*cos(x))/(1 - 2*r*cos(x) + r**2) (\|r\| < 1)` |
| 475 | `b52f5766` | `Row` | `sum_(n=1..inf) r**n*sin(n*x)` | `r*sin(x)/(1 - 2*r*cos(x) + r**2) (\|r\| < 1)` |
| 476 | `22428a91` | `Row` | `1 + 2*sum_(n=1..inf) r**n*cos(n*x)` | `(1 - r**2)/(1 - 2*r*cos(x) + r**2) (Poisson kernel, \|r\| < 1)` |
| 477 | `469fa452` | `Row` | `sum_(n=-inf..inf) delta(x - n)` | `sum_(k=-inf..inf) e**(2*pi*i*k*x) (Poisson summation identity in the sense of distributions)` |
| | | | **Famous pi, e, and logarithm series** | |
| 478 | `484e4bf2` | `Row` | `pi` | `4*sum_(n=0..inf) (-1)**n/(2n + 1) (Madhava-Leibniz; slow, error ~ 1/N)` |
| 479 | `484e4bf2` | `Row` | `pi` | `4*(4*atan(1/5) - atan(1/239)) (Machin formula)` |
| 480 | `484e4bf2` | `Row` | `pi` | `3 + 4*sum_(n=1..inf) (-1)**(n+1)/((2n)*(2n + 1)*(2n + 2)) (Nilakantha)` |
| 481 | `484e4bf2` | `Row` | `pi` | `sum_(k=0..inf) 16**(-k)*(4/(8k + 1) - 2/(8k + 4) - 1/(8k + 5) - 1/(8k + 6)) (Bailey-Borwein-Plouffe)` |
| 482 | `61482296` | `Row` | `1/pi` | `(2*sqrt(2)/9801)*sum_(n=0..inf) (4n)!*(1103 + 26390n)/((n!)**4*396**(4n)) (Ramanujan)` |
| 483 | `61482296` | `Row` | `1/pi` | `12*sum_(n=0..inf) (-1)**n*(6n)!*(13591409 + 545140134n)/((3n)!*(n!)**3*640320**(3n + 3/2)) (Chudnovsky)` |
| 484 | `4bfe534f` | `Row` | `pi/2` | `prod_(n=1..inf) 4n**2/(4n**2 - 1) (Wallis product)` |
| 485 | `85a780c9` | `Row` | `2/pi` | `prod_(k=1..inf) cos(pi/2**(k + 1)) (Vieta)` |
| 486 | `66c0a12d` | `Row` | `pi**2/6` | `prod_(p prime) 1/(1 - p**(-2)) = zeta(2) (Euler product)` |
| 487 | `e00c22e0` | `Row` | `e` | `sum_(n=0..inf) 1/n! = lim (1 + 1/n)**n = 2 + 1/(2 + 2/(3 + 3/(4 + ...))) (continued fraction)` |
| 488 | `e00c22e0` | `Row` | `e` | `[2; 1, 2, 1, 1, 4, 1, 1, 6, 1, 1, 8, ...] (simple continued fraction)` |
| 489 | `05d55d84` | `Row` | `ln(2)` | `sum_(n=1..inf) 1/(n*2**n) = sum_(n=1..inf) (-1)**(n+1)/n = (2/3)*sum_(k=0..inf) 1/((2k + 1)*9**k)` |
| 490 | `29453cfa` | `Row` | `ln(x)` | `2*sum_(k=0..inf) ((x - 1)/(x + 1))**(2k + 1)/(2k + 1) (x > 0; fast for x near 1)` |
| 491 | `0f153894` | `Row` | `sqrt(2)` | `1 + 1/(2 + 1/(2 + 1/(2 + ...))) = [1; 2, 2, 2, ...]` |
| 492 | `48ad7727` | `Row` | `phi = (1 + sqrt(5))/2` | `[1; 1, 1, 1, ...] = 1 + 1/(1 + 1/(1 + ...)) (slowest-converging continued fraction)` |
| 493 | `e99edbc1` | `Row` | `zeta(3)` | `(5/2)*sum_(n=1..inf) (-1)**(n+1)/(n**3*C(2n, n))` |
| 494 | `4da1b7c4` | `Row` | `zeta(2)` | `3*sum_(n=1..inf) 1/(n**2*C(2n, n))` |
| 495 | `ccf43ebf` | `Row` | `G (Catalan constant)` | `sum_(n=0..inf) (-1)**n/(2n + 1)**2 = (pi/8)*ln(2 + sqrt(3)) + (3/8)*sum_(n=0..inf) 1/((2n + 1)**2*C(2n, n))` |


### Part P07 — CLASSICAL SEQUENCES: CLOSED FORMS, GENERATING FUNCTIONS, ASYMPTOTICS, AND INITIAL TERMS  (leaves 496..608)


#### P07.C01 Classical Sequences Table  (leaves 496..608, 113 leaves)

| ord | key | kind | expression | recurrence / closed form / generating function / asymptotic / initial terms |
|---:|:---|:---|:---|:---|
| | | | **Linear recurrence sequences with closed forms** | |
| 496 | `626ac997` | `Row` | `Fibonacci F_n (F_0 = 0, F_1 = 1, F_n = F_(n-1) + F_(n-2))` | `Binet F_n = (phi**n - psi**n)/sqrt(5), phi = (1 + sqrt(5))/2, psi = (1 - sqrt(5))/2; OGF x/(1 - x - x**2); F_n ~ phi**n/sqrt(5); Cassini F_(n-1)*F_(n+1) - F_n**2 = (-1)**n; gcd(F_m, F_n) = F_gcd(m,n); terms (n = 0, 1, ...): 0, 1, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, ...` |
| 497 | `32953525` | `Row` | `Lucas L_n (L_0 = 2, L_1 = 1, L_n = L_(n-1) + L_(n-2))` | `L_n = phi**n + psi**n = F_(n-1) + F_(n+1); OGF (2 - x)/(1 - x - x**2); L_n**2 - 5*F_n**2 = 4*(-1)**n; F_(2n) = F_n*L_n; L_n ~ phi**n; terms (n = 0, 1, ...): 2, 1, 3, 4, 7, 11, 18, 29, 47, 76, 123, 199, ...` |
| 498 | `3959e622` | `Row` | `Pell P_n (P_0 = 0, P_1 = 1, P_n = 2*P_(n-1) + P_(n-2))` | `P_n = ((1 + sqrt(2))**n - (1 - sqrt(2))**n)/(2*sqrt(2)); OGF x/(1 - 2x - x**2); P_n ~ (1 + sqrt(2))**n/(2*sqrt(2)); P_(n+1)/P_n -> 1 + sqrt(2); convergents of sqrt(2) are (P_n + P_(n-1))/P_n; terms (n = 0, 1, ...): 0, 1, 2, 5, 12, 29, 70, 169, 408, 985, 2378, 5741, ...` |
| 499 | `127f08a8` | `Row` | `Pell-Lucas (companion Pell) Q_n (Q_0 = 2, Q_1 = 2, Q_n = 2*Q_(n-1) + Q_(n-2))` | `Q_n = (1 + sqrt(2))**n + (1 - sqrt(2))**n; OGF (2 - 2x)/(1 - 2x - x**2); Q_n**2 - 8*P_n**2 = 4*(-1)**n; numerators of sqrt(2) convergents are Q_n/2; terms (n = 0, 1, ...): 2, 2, 6, 14, 34, 82, 198, 478, 1154, 2786, 6726, 16238, ...` |
| 500 | `90193e94` | `Row` | `Jacobsthal J_n (J_0 = 0, J_1 = 1, J_n = J_(n-1) + 2*J_(n-2))` | `J_n = (2**n - (-1)**n)/3; OGF x/((1 + x)*(1 - 2x)); J_n = round(2**n/3); J_(n+1) = 2*J_n + (-1)**n; terms (n = 0, 1, ...): 0, 1, 1, 3, 5, 11, 21, 43, 85, 171, 341, 683, ...` |
| 501 | `5e27c4a3` | `Row` | `Jacobsthal-Lucas j_n (j_0 = 2, j_1 = 1, j_n = j_(n-1) + 2*j_(n-2))` | `j_n = 2**n + (-1)**n; OGF (2 - x)/((1 + x)*(1 - 2x)); terms (n = 0, 1, ...): 2, 1, 5, 7, 17, 31, 65, 127, 257, 511, 1025, 2047, ...` |
| 502 | `a39ce6d6` | `Row` | `Padovan P_n (P_0 = 1, P_1 = P_2 = 0, P_n = P_(n-2) + P_(n-3))` | `characteristic x**3 = x + 1 with real root rho = 1.3247179572... (plastic number); OGF (1 - x**2)/(1 - x**2 - x**3); P_n ~ c*rho**n (the shifted variant starting 1, 1, 1 has OGF (1 + x)/(1 - x**2 - x**3)); terms (n = 0, 1, ...): 1, 0, 0, 1, 0, 1, 1, 1, 2, 2, 3, 4, 5, 7, ...` |
| 503 | `415dc015` | `Row` | `Perrin R_n (R_0 = 3, R_1 = 0, R_2 = 2, R_n = R_(n-2) + R_(n-3))` | `R_n = alpha**n + beta**n + gamma**n over the roots of x**3 = x + 1; OGF (3 - x**2)/(1 - x**2 - x**3); every prime p divides R_p (Perrin pseudoprime test); R_n ~ rho**n; terms (n = 0, 1, ...): 3, 0, 2, 3, 2, 5, 5, 7, 10, 12, 17, 22, 29, 39, ...` |
| 504 | `fee3403a` | `Row` | `Tribonacci T_n (T_0 = T_1 = 0, T_2 = 1, T_n = T_(n-1) + T_(n-2) + T_(n-3))` | `OGF x**2/(1 - x - x**2 - x**3); T_(n+1)/T_n -> 1.8392867552... (real root of x**3 = x**2 + x + 1); terms (n = 0, 1, ...): 0, 0, 1, 1, 2, 4, 7, 13, 24, 44, 81, 149, 274, 504, ...` |
| 505 | `595ab25b` | `Row` | `Tetranacci (0, 0, 0, 1, a_n = a_(n-1) + a_(n-2) + a_(n-3) + a_(n-4))` | `OGF x**3/(1 - x - x**2 - x**3 - x**4); ratio -> 1.9275619754... (real root of x**4 = x**3 + x**2 + x + 1); terms (n = 0, 1, ...): 0, 0, 0, 1, 1, 2, 4, 8, 15, 29, 56, 108, 208, 401, ...` |
| 506 | `c9a25708` | `Row` | `Narayana's cows (a_0 = a_1 = a_2 = 1, a_n = a_(n-1) + a_(n-3))` | `OGF 1/(1 - x - x**3); ratio -> 1.4655712319... (real root of x**3 = x**2 + 1); terms (n = 0, 1, ...): 1, 1, 1, 2, 3, 4, 6, 9, 13, 19, 28, 41, 60, 88, ...` |
| 507 | `e2631630` | `Row` | `Leonardo numbers (L_0 = L_1 = 1, L_n = L_(n-1) + L_(n-2) + 1)` | `L_n = 2*F_(n+1) - 1; OGF (1 - x + x**2)/((1 - x)*(1 - x - x**2)); terms (n = 0, 1, ...): 1, 1, 3, 5, 9, 15, 25, 41, 67, 109, 177, 287, ...` |
| 508 | `39173f4c` | `Row` | `Powers of two 2**n` | `OGF 1/(1 - 2x); 2**n = sum_(k) C(n,k); sum_(k=0..n-1) 2**k = 2**n - 1; terms (n = 0, 1, ...): 1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, ...` |
| 509 | `eb37f953` | `Row` | `Mersenne numbers M_n = 2**n - 1` | `OGF x/((1 - x)*(1 - 2x)); M_p prime for p = 2, 3, 5, 7, 13, 17, 19, 31, 61, 89, 107, 127, ... (Mersenne primes; M_n prime requires n prime); even perfect numbers are 2**(p-1)*M_p; terms (n = 0, 1, ...): 0, 1, 3, 7, 15, 31, 63, 127, 255, 511, 1023, 2047, ...` |
| 510 | `02ecdd71` | `Row` | `Fermat numbers F(n) = 2**(2**n) + 1` | `F(n) = F(0)*F(1)*...*F(n-1) + 2; pairwise coprime; prime for n = 0, 1, 2, 3, 4 (3, 5, 17, 257, 65537), composite for 5 <= n <= 32; no closed OGF; terms (n = 0, 1, ...): 3, 5, 17, 257, 65537, 4294967297, ...` |
| 511 | `90587177` | `Row` | `Cullen numbers C_n = n*2**n + 1` | `OGF 1/(1 - x) + 2x/(1 - 2x)**2; C_n is composite for almost all n (Hooley); prime for n = 1, 141, 4713, 5795, 6611, 18496, ... (Cullen primes); terms (n = 0, 1, ...): 1, 3, 9, 25, 65, 161, 385, 897, 2049, 4609, 10241, 22529, ...` |
| 512 | `0338e416` | `Row` | `Woodall numbers W_n = n*2**n - 1` | `W_n prime for n = 2, 3, 6, 30, 75, 81, 115, 123, 249, ...; OGF 2x/(1 - 2x)**2 - 1/(1 - x); terms (n = 0, 1, ...): -1, 1, 7, 23, 63, 159, 383, 895, 2047, 4607, 10239, 22527, ...` |
| 513 | `48e181d7` | `Row` | `Powers of three 3**n` | `OGF 1/(1 - 3x); (3**n - 1)/2 = sum_(k<n) 3**k; terms (n = 0, 1, ...): 1, 3, 9, 27, 81, 243, 729, 2187, 6561, 19683, 59049, 177147, ...` |
| 514 | `5d80a19d` | `Row` | `Repunits R_n = (10**n - 1)/9` | `OGF x/((1 - x)*(1 - 10x)); R_n prime only for n = 2, 19, 23, 317, 1031 (R_n prime requires n prime); terms (n = 0, 1, ...): 0, 1, 11, 111, 1111, 11111, 111111, 1111111, 11111111, 111111111, 1111111111, 11111111111, ...` |
| 515 | `a27d79c7` | `Row` | `Lucas sequence U_n(P, Q) (U_0 = 0, U_1 = 1, U_n = P*U_(n-1) - Q*U_(n-2))` | `U_n = (alpha**n - beta**n)/(alpha - beta), alpha, beta roots of t**2 - P*t + Q, D = P**2 - 4Q; OGF x/(1 - P*x + Q*x**2); U_(2n) = U_n*V_n; Fibonacci = U_n(1, -1), Pell = U_n(2, -1), Jacobsthal = U_n(1, -2), n = U_n(2, 1); terms (n = 0, 1, ...): 0, 1, 3, 7, 15, 31, 63, 127, 255, 511, 1023, 2047, ...` |
| 516 | `48e34a62` | `Row` | `Lucas sequence V_n(P, Q) (V_0 = 2, V_1 = P, V_n = P*V_(n-1) - Q*V_(n-2))` | `V_n = alpha**n + beta**n; V_n**2 - D*U_n**2 = 4*Q**n; OGF (2 - P*x)/(1 - P*x + Q*x**2); V_(2n) = V_n**2 - 2*Q**n; Lucas = V_n(1, -1), Pell-Lucas = V_n(2, -1); terms (n = 0, 1, ...): 2, 3, 5, 9, 17, 33, 65, 129, 257, 513, 1025, 2049, ...` |
| 517 | `d388bd08` | `Row` | `Triangular numbers T_n = n(n + 1)/2` | `OGF x/(1 - x)**3; T_n = C(n+1, 2); T_n + T_(n-1) = n**2; 8*T_n + 1 is a perfect square; sum 1/T_n = 2; terms (n = 0, 1, ...): 0, 1, 3, 6, 10, 15, 21, 28, 36, 45, 55, 66, ...` |
| 518 | `44bd4d24` | `Row` | `Square numbers n**2` | `OGF x*(1 + x)/(1 - x)**3; n**2 = T_n + T_(n-1); sum_(k=1..n) (2k - 1) = n**2; terms (n = 0, 1, ...): 0, 1, 4, 9, 16, 25, 36, 49, 64, 81, 100, 121, ...` |
| 519 | `30777e85` | `Row` | `Cube numbers n**3` | `OGF x*(1 + 4x + x**2)/(1 - x)**4; n**3 = (sum_(k=1..n) k)**2 - (sum_(k=1..n-1) k)**2; terms (n = 0, 1, ...): 0, 1, 8, 27, 64, 125, 216, 343, 512, 729, 1000, 1331, ...` |
| 520 | `d0d21eca` | `Row` | `Tetrahedral numbers Te_n = n(n + 1)(n + 2)/6` | `OGF x/(1 - x)**4; Te_n = C(n+2, 3); sum_(k=1..n) T_k; terms (n = 0, 1, ...): 0, 1, 4, 10, 20, 35, 56, 84, 120, 165, 220, 286, ...` |
| 521 | `892a7db5` | `Row` | `Pentatope numbers C(n + 3, 4)` | `OGF x/(1 - x)**5; fourth diagonal of Pascal triangle; terms (n = 0, 1, ...): 0, 1, 5, 15, 35, 70, 126, 210, 330, 495, 715, 1001, ...` |
| 522 | `ddd593d5` | `Row` | `Pronic (oblong) numbers n(n + 1)` | `OGF 2x/(1 - x)**3; n(n + 1) = 2*T_n; product of consecutive integers; terms (n = 0, 1, ...): 0, 2, 6, 12, 20, 30, 42, 56, 72, 90, 110, 132, ...` |
| 523 | `2c5aad5f` | `Row` | `Pentagonal numbers P_5(n) = n(3n - 1)/2` | `OGF x*(1 + 2x)/(1 - x)**3; generalised pentagonal numbers 0, 1, 2, 5, 7, 12, 15, 22, 26, ... (n(3n -+ 1)/2) appear in Euler pentagonal theorem; terms (n = 0, 1, ...): 0, 1, 5, 12, 22, 35, 51, 70, 92, 117, 145, 176, ...` |
| 524 | `d3ef859f` | `Row` | `Hexagonal numbers H_n = n(2n - 1)` | `OGF x*(1 + 3x)/(1 - x)**3; H_n = T_(2n-1); every hexagonal number is triangular; terms (n = 0, 1, ...): 0, 1, 6, 15, 28, 45, 66, 91, 120, 153, 190, 231, ...` |
| 525 | `97e3ca2d` | `Row` | `Heptagonal numbers n(5n - 3)/2` | `OGF x*(1 + 4x)/(1 - x)**3; terms (n = 0, 1, ...): 0, 1, 7, 18, 34, 55, 81, 112, 148, 189, 235, 286, ...` |
| 526 | `54221b20` | `Row` | `Octagonal numbers n(3n - 2)` | `OGF x*(1 + 5x)/(1 - x)**3; terms (n = 0, 1, ...): 0, 1, 8, 21, 40, 65, 96, 133, 176, 225, 280, 341, ...` |
| 527 | `8bfefcbc` | `Row` | `Polygonal numbers P(s, n) = ((s - 2)*n**2 - (s - 4)*n)/2` | `OGF x*(1 + (s - 3)*x)/(1 - x)**3; s = 3 triangular, 4 square, 5 pentagonal, 6 hexagonal, 7 heptagonal, 8 octagonal; P(s, n) = (s - 2)*T_(n-1) + n; every positive integer is a sum of at most s s-gonal numbers (Fermat polygonal number theorem, proved by Cauchy)` |
| 528 | `49b422fa` | `Row` | `Centered hexagonal numbers 3n(n + 1) + 1` | `OGF (1 + 4x + x**2)/(1 - x)**3; differences of consecutive cubes: n**3 - (n-1)**3 = 3n(n-1) + 1; terms (n = 0, 1, ...): 1, 7, 19, 37, 61, 91, 127, 169, 217, 271, 331, 397, ...` |
| 529 | `c06fc519` | `Row` | `Centered square numbers 2n(n + 1) + 1` | `OGF (1 + x)**2/(1 - x)**3; sum of two consecutive squares n**2 + (n+1)**2; terms (n = 0, 1, ...): 1, 5, 13, 25, 41, 61, 85, 113, 145, 181, 221, 265, ...` |
| 530 | `46404c7a` | `Row` | `Centered triangular numbers (3n**2 + 3n + 2)/2` | `OGF (1 + x + x**2)/(1 - x)**3; terms (n = 0, 1, ...): 1, 4, 10, 19, 31, 46, 64, 85, 109, 136, 166, 199, ...` |
| 531 | `e97da5f6` | `Row` | `Square pyramidal numbers n(n + 1)(2n + 1)/6` | `OGF x*(1 + x)/(1 - x)**4; sum_(k=1..n) k**2; only n = 1, 24 give a perfect square (cannonball problem); terms (n = 0, 1, ...): 0, 1, 5, 14, 30, 55, 91, 140, 204, 285, 385, 506, ...` |
| 532 | `f8f36c93` | `Row` | `Octahedral numbers n(2n**2 + 1)/3` | `OGF x*(1 + x)**2/(1 - x)**4; terms (n = 0, 1, ...): 0, 1, 6, 19, 44, 85, 146, 231, 344, 489, 670, 891, ...` |
| 533 | `8f7ef4be` | `Row` | `Star (centered 12-gonal) numbers 6n(n - 1) + 1` | `OGF x*(1 + 10x + x**2)/(1 - x)**3 (n >= 1); central hexagram numbers; stella octangula numbers n*(2n**2 - 1) are a different sequence; terms (n = 1, 2, ...): 1, 13, 37, 73, 121, 181, 253, 337, 433, 541, 661, 793, ...` |
| 534 | `6600dd03` | `Row` | `Pentagonal pyramidal numbers n**2*(n + 1)/2` | `OGF x*(1 + 2x)/(1 - x)**4; terms (n = 0, 1, ...): 0, 1, 6, 18, 40, 75, 126, 196, 288, 405, 550, 726, ...` |
| 535 | `a939d0f9` | `Row` | `Dodecahedral numbers n(3n - 1)(3n - 2)/2` | `third-order figurate numbers: 0, 1, 20, 84, 220, ...; terms (n = 0, 1, ...): 0, 1, 20, 84, 220, 455, 816, 1330, 2024, 2925, 4060, 5456, ...` |
| 536 | `37f2fdb8` | `Row` | `Icosahedral numbers n(5n**2 - 5n + 2)/2` | `0, 1, 12, 48, 124, 255, ...; terms (n = 0, 1, ...): 0, 1, 12, 48, 124, 255, 456, 742, 1128, 1629, 2260, 3036, ...` |
| | | | **Combinatorial sequences (counting objects)** | |
| 537 | `c1311829` | `Row` | `Factorial n!` | `EGF 1/(1 - x); n! = Gamma(n + 1); Stirling n! ~ sqrt(2*pi*n)*(n/e)**n; number of permutations of n objects; terms (n = 0, 1, ...): 1, 1, 2, 6, 24, 120, 720, 5040, 40320, 362880, 3628800, 39916800, ...` |
| 538 | `5c724585` | `Row` | `Double factorial n!! (n!! = n*(n - 2)!!, 0!! = (-1)!! = 1)` | `(2n)!! = 2**n*n!, (2n - 1)!! = (2n)!/(2**n*n!); n!!*(n - 1)!! = n!; (2n - 1)!! counts perfect matchings of 2n points; terms (n = 0, 1, ...): 1, 1, 2, 3, 8, 15, 48, 105, 384, 945, 3840, 10395, 46080, 135135, ...` |
| 539 | `40493932` | `Row` | `Primorial p_n# = product of the first n primes` | `n = 0, 1, 2, ...: product of primes <= p_n; ln(p_n#) = theta(p_n) ~ p_n (prime number theorem); terms (n = 0, 1, ...): 1, 2, 6, 30, 210, 2310, 30030, 510510, 9699690, 223092870, ...` |
| 540 | `f9e9c31f` | `Row` | `Derangements (subfactorial) !n` | `!n = (n - 1)*(!(n-1) + !(n-2)) = n*!(n-1) + (-1)**n; !n = n!*sum_(k=0..n) (-1)**k/k! = round(n!/e); EGF e**(-x)/(1 - x); !n/n! -> 1/e; terms (n = 0, 1, ...): 1, 0, 1, 2, 9, 44, 265, 1854, 14833, 133496, 1334961, 14684570, ...` |
| 541 | `cc6fff30` | `Row` | `Left factorial !n = sum_(k=0..n-1) k!` | `!n = 0, 1, 2, 4, 10, 34, ...; Kurepa conjecture: gcd(!n, n!) = 2 for n >= 2; terms (n = 0, 1, ...): 0, 1, 2, 4, 10, 34, 154, 874, 5914, 46234, ...` |
| 542 | `e2eba59f` | `Row` | `Catalan numbers C_n` | `C_n = C(2n, n)/(n + 1) = C(2n, n) - C(2n, n+1); C_(n+1) = sum_(i=0..n) C_i*C_(n-i); C_(n+1) = 2(2n + 1)*C_n/(n + 2); OGF (1 - sqrt(1 - 4x))/(2x); C_n ~ 4**n/(n**(3/2)*sqrt(pi)); terms (n = 0, 1, ...): 1, 1, 2, 5, 14, 42, 132, 429, 1430, 4862, 16796, 58786, ...` |
| 543 | `b53a0f1f` | `Row` | `Central binomial coefficients C(2n, n)` | `OGF 1/sqrt(1 - 4x); n*C(2n, n) = 2(2n - 1)*C(2n - 2, n - 1); C(2n, n) ~ 4**n/sqrt(pi*n); sum_(k) C(n,k)**2; terms (n = 0, 1, ...): 1, 2, 6, 20, 70, 252, 924, 3432, 12870, 48620, 184756, 705432, ...` |
| 544 | `aca75557` | `Row` | `Motzkin numbers M_n` | `M_(n+1) = M_n + sum_(k=0..n-1) M_k*M_(n-1-k); (n + 2)*M_n = (2n + 1)*M_(n-1) + 3(n - 1)*M_(n-2); OGF (1 - x - sqrt(1 - 2x - 3x**2))/(2x**2); M_n ~ 3**(n + 3/2)/(2*sqrt(pi)*n**(3/2)); counts lattice paths with steps U, D, H not below the axis; terms (n = 0, 1, ...): 1, 1, 2, 4, 9, 21, 51, 127, 323, 835, 2188, 5798, ...` |
| 545 | `3ccd05f5` | `Row` | `Large Schroeder numbers S_n` | `S_n = sum_(k) Narayana-type: number of lattice paths from (0,0) to (n,n) with steps (1,0), (0,1), (1,1) staying weakly below the diagonal; (n + 1)*S_n = 3(2n - 1)*S_(n-1) - (n - 2)*S_(n-2); OGF (1 - x - sqrt(1 - 6x + x**2))/(2x); growth (3 + 2*sqrt(2))**n; terms (n = 0, 1, ...): 1, 2, 6, 22, 90, 394, 1806, 8558, 41586, 206098, 1037718, 5293446, ...` |
| 546 | `0c5d380b` | `Row` | `Little (small) Schroeder numbers s_n = S_n/2 (n >= 1)` | `1, 1, 3, 11, 45, 197, 903, ...: number of bracketings of n + 1 symbols with each bracket having at least two entries; s_n = (S_n)/2; terms (n = 0, 1, ...): 1, 1, 3, 11, 45, 197, 903, 4279, 20793, 103049, ...` |
| 547 | `6315cf47` | `Row` | `Central Delannoy numbers D(n, n)` | `D(n, n) = sum_(k) C(n,k)*C(n+k,k) = sum_(k) C(n,k)**2*2**k; OGF 1/sqrt(1 - 6x + x**2); D(n, n) ~ (3 + 2*sqrt(2))**n/(2*sqrt(pi*n*(3*sqrt(2) - 4))), growth rate 3 + 2*sqrt(2) = 5.8284...; terms (n = 0, 1, ...): 1, 3, 13, 63, 321, 1683, 8989, 48639, 265729, 1462563, 8097453, 45046719, ...` |
| 548 | `a8e2a1c1` | `Row` | `Bell numbers B_n (set partitions of n elements)` | `B_(n+1) = sum_(k=0..n) C(n,k)*B_k; EGF exp(e**x - 1); Dobinski B_n = (1/e)*sum_(k>=0) k**n/k!; B_n = sum_(k) S(n,k); ln(B_n) ~ n*(ln n - ln ln n - 1 + ...); terms (n = 0, 1, ...): 1, 1, 2, 5, 15, 52, 203, 877, 4140, 21147, 115975, 678570, ...` |
| 549 | `a9ac94e8` | `Row` | `Stirling numbers of the second kind S(n, k), row n = 5` | `S(n, k) = k*S(n-1, k) + S(n-1, k-1); S(n, k) = (1/k!)*sum_(j=0..k) (-1)**(k-j)*C(k,j)*j**n; EGF (e**x - 1)**k/k!; x**n = sum_(k) S(n,k)*x(x-1)...(x-k+1); S(n, 2) = 2**(n-1) - 1; S(n, n-1) = C(n, 2); terms (n = 0, 1, ...): 0, 1, 15, 25, 10, 1, ...` |
| 550 | `a92886c2` | `Row` | `Stirling numbers of the first kind (unsigned) \|s(n, k)\|, row n = 5` | `\|s(n, k)\| = (n - 1)*\|s(n-1, k)\| + \|s(n-1, k-1)\|; counts permutations of n with k cycles; sum_(k) \|s(n,k)\| = n!; rising factorial x(x+1)...(x+n-1) = sum_(k) \|s(n,k)\|*x**k; \|s(n, 1)\| = (n-1)!; \|s(n, n-1)\| = C(n, 2); \|s(n,2)\| = (n-1)!*H_(n-1); terms (n = 0, 1, ...): 0, 24, 50, 35, 10, 1, ...` |
| 551 | `65d666c1` | `Row` | `Lah numbers L(n, k), row n = 4 (k = 1..4)` | `L(n, k) = C(n-1, k-1)*n!/k!; x(x+1)...(x+n-1) = sum_(k) L(n,k)*x(x-1)...(x-k+1) (rising factorial in terms of falling factorials); row sums 1, 3, 13, 73, 501 (n = 1..5), the involution-related numbers of Laguerre-type; terms (n = 1, 2, ...): 24, 36, 12, 1, ...` |
| 552 | `a4c4d3b3` | `Row` | `Eulerian numbers A(n, k), row n = 4 (permutations of 4 with k descents)` | `A(n, k) = (k + 1)*A(n-1, k) + (n - k)*A(n-1, k-1); sum_(k) A(n, k) = n!; symmetric A(n, k) = A(n, n-1-k); sum_(k) A(n,k)*C(x+k, n) = x**n (Worpitzky); terms (n = 0, 1, ...): 1, 11, 11, 1, ...` |
| 553 | `cd85584f` | `Row` | `Euler zigzag (up/down) numbers A_n` | `EGF sec(x) + tan(x); A_n counts alternating permutations; A_(n+1) = (1/2)*sum_(k=0..n) C(n,k)*A_k*A_(n-k) (n >= 1); A_n ~ 2*(2/pi)**(n+1)*n!; terms (n = 0, 1, ...): 1, 1, 1, 2, 5, 16, 61, 272, 1385, 7936, 50521, 353792, 2702765, 22368256, ...` |
| 554 | `f7fbf408` | `Row` | `Euler (secant) numbers \|E_(2n)\|` | `EGF sec(x) = sum_(n) \|E_(2n)\|*x**(2n)/(2n)!; signed Euler numbers E_(2n) = (-1)**n*\|E_(2n)\| have EGF sech(x); \|E_(2n)\| ~ 8*sqrt(n/pi)*(4n/(pi*e))**(2n); E_(2n+1) = 0; terms (n = 0, 1, ...): 1, 1, 5, 61, 1385, 50521, 2702765, 199360981, ...` |
| 555 | `24e61fc6` | `Row` | `Tangent numbers T_(2n+1) = A_(2n+1)` | `1, 2, 16, 272, 7936, 353792, ...: EGF tan(x) = sum_(n>=0) T_(2n+1)*x**(2n+1)/(2n+1)!; T_(2n-1) = (-1)**(n-1)*2**(2n)*(2**(2n) - 1)*B_(2n)/(2n); terms (n = 0, 1, ...): 1, 2, 16, 272, 7936, 353792, 22368256, 1903757312, ...` |
| 556 | `857bafda` | `Row` | `Bernoulli numbers B_n (B_1 = -1/2 convention)` | `sum_(k=0..m) C(m+1, k)*B_k = 0 (m >= 1); EGF x/(e**x - 1); B_(2n) = (-1)**(n+1)*2*(2n)!*zeta(2n)/(2*pi)**(2n); B_(2n+1) = 0 (n >= 1); \|B_(2n)\| ~ 4*sqrt(pi*n)*(n/(pi*e))**(2n); von Staudt-Clausen: B_(2n) + sum_(p-1 \| 2n) 1/p is an integer; terms (n = 0, 1, ...): 1, -1/2, 1/6, 0, -1/30, 0, 1/42, 0, -1/30, 0, 5/66, 0, -691/2730, 0, ...` |
| 557 | `c61d77d4` | `Row` | `Bernoulli polynomial values B_n(0), B_n(1), B_n(1/2)` | `B_n(0) = B_n; B_n(1) = (-1)**n*B_n (B_1(1) = +1/2); B_n(1/2) = (2**(1-n) - 1)*B_n; B_n(x + 1) - B_n(x) = n*x**(n-1); EGF t*e**(x*t)/(e**t - 1); sum_(k=0..m-1) k**n = (B_(n+1)(m) - B_(n+1))/(n + 1); terms (n = 0, 1, ...): 1, 0, -1/12, 0, 7/240, 0, -31/1344, 0, 127/3840, 0, ...` |
| 558 | `147f4099` | `Row` | `Genocchi numbers G_n` | `G_n = 2*(1 - 2**n)*B_n: 0, 1, -1, 0, 1, 0, -3, 0, 17, 0, -155, 0, 2073, ...; EGF 2*x/(e**x + 1) = sum G_n x**n/n!; terms (n = 0, 1, ...): 0, 1, -1, 0, 1, 0, -3, 0, 17, 0, -155, 0, 2073, ...` |
| 559 | `bc7031e8` | `Row` | `Partition numbers p(n)` | `p(n) = sum_(k>=1) (-1)**(k+1)*(p(n - k(3k-1)/2) + p(n - k(3k+1)/2)) (Euler pentagonal); OGF prod_(k>=1) 1/(1 - x**k); p(n) ~ e**(pi*sqrt(2n/3))/(4*n*sqrt(3)) (Hardy-Ramanujan); Ramanujan congruences p(5n + 4) = 0 mod 5, p(7n + 5) = 0 mod 7, p(11n + 6) = 0 mod 11; terms (n = 0, 1, ...): 1, 1, 2, 3, 5, 7, 11, 15, 22, 30, 42, 56, 77, 101, 135, 176, 231, 297, 385, 490, ...` |
| 560 | `6f59813a` | `Row` | `Partitions into distinct parts q(n)` | `OGF prod_(k>=1) (1 + x**k) = prod_(k>=1) 1/(1 - x**(2k-1)) (Euler: equals partitions into odd parts); q(n) ~ e**(pi*sqrt(n/3))/(4*3**(1/4)*n**(3/4)); terms (n = 0, 1, ...): 1, 1, 1, 2, 2, 3, 4, 5, 6, 8, 10, 12, 15, 18, 22, 27, ...` |
| 561 | `81ba364f` | `Row` | `Fubini (ordered Bell) numbers a_n` | `number of weak orderings of n elements; a_n = sum_(k) k!*S(n,k); EGF 1/(2 - e**x); a_n ~ n!/(2*(ln 2)**(n+1)); terms (n = 0, 1, ...): 1, 1, 3, 13, 75, 541, 4683, 47293, 545835, 7087261, 102247563, 1622632573, ...` |
| 562 | `5c8e24bf` | `Row` | `Involution numbers I_n (permutations with sigma**2 = id)` | `I_n = I_(n-1) + (n - 1)*I_(n-2); EGF exp(x + x**2/2); also number of Young tableaux with n cells; I_n ~ (n/e)**(n/2)*e**(sqrt(n) - 1/4)/sqrt(2); terms (n = 0, 1, ...): 1, 1, 2, 4, 10, 26, 76, 232, 764, 2620, 9496, 35696, ...` |
| 563 | `5a527719` | `Row` | `Riordan numbers R_n` | `(n + 1)*R_n = (n - 1)*(2*R_(n-1) + 3*R_(n-2)); OGF (1 + x - sqrt(1 - 2x - 3x**2))/(2*x*(1 + x)); Motzkin paths without horizontal steps at height 0; M_n = R_n + R_(n+1); terms (n = 0, 1, ...): 1, 0, 1, 1, 3, 6, 15, 36, 91, 232, 603, 1585, ...` |
| 564 | `168e0c60` | `Row` | `Fine numbers F_n` | `OGF 2/(1 + 2x + sqrt(1 - 4x)); C_n = 2*F_n + F_(n-1); counts Dyck paths with no hills; terms (n = 0, 1, ...): 1, 0, 1, 2, 6, 18, 57, 186, 622, 2120, 7338, ...` |
| 565 | `abc986c1` | `Row` | `Narayana numbers N(n, k), row n = 5 (k = 1..5)` | `N(n, k) = (1/n)*C(n,k)*C(n,k-1); row sums are the Catalan numbers C_n; N(n,k) = N(n, n+1-k); number of Dyck paths of semilength n with k peaks; terms (n = 1, 2, ...): 1, 10, 20, 10, 1, ...` |
| 566 | `4f066399` | `Row` | `Ballot numbers B(n, k) = (n - k + 1)/(n + 1)*C(n + k, k), column k = 3` | `number of lattice paths with n up-steps and k down-steps (k <= n) never going below the axis; B(n, n) = C_n; Bertrand ballot: probability candidate A stays strictly ahead is (a - b)/(a + b); terms (n = 3, 4, ...): 5, 14, 28, 48, 75, 110, 154, 208, 273, ...` |
| | | | **Arithmetic functions and number-theoretic sequences** | |
| 567 | `e9659d8b` | `Row` | `Prime numbers p_n` | `p_n ~ n*ln(n) (prime number theorem); p_n = n*(ln n + ln ln n - 1 + (ln ln n - 2)/ln n - ... ); Bertrand: p_(n+1) < 2*p_n; Dusart bounds n*(ln n + ln ln n - 1) < p_n < n*(ln n + ln ln n) for n >= 6; terms (n = 1, 2, ...): 2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61, 67, 71, ...` |
| 568 | `318f2b2f` | `Row` | `Prime counting function pi(10**k)` | `pi(x) ~ x/ln(x) ~ li(x) = integral(2..x) dt/ln(t); pi(x) = li(x) + O(x*e**(-c*sqrt(ln x))); under RH \|pi(x) - li(x)\| < sqrt(x)*ln(x)/(8*pi) for x >= 2657; values for k = 1..8; terms (n = 1, 2, ...): 4, 25, 168, 1229, 9592, 78498, 664579, 5761455, ...` |
| 569 | `80e0dc65` | `Row` | `Euler totient phi(n)` | `phi(n) = n*prod_(p\|n) (1 - 1/p); sum_(d\|n) phi(d) = n; DGF zeta(s - 1)/zeta(s); sum_(k<=n) phi(k) ~ 3*n**2/pi**2; phi(n) >= n/(e**gamma_E*ln ln n + 3/ln ln n); terms (n = 1, 2, ...): 1, 1, 2, 2, 4, 2, 6, 4, 6, 4, 10, 4, 12, 6, 8, 8, 16, 6, 18, 8, 12, 10, 22, 8, ...` |
| 570 | `f29c6a57` | `Row` | `Mobius function mu(n)` | `mu(n) = (-1)**k if n is a product of k distinct primes, 0 if n has a square factor; sum_(d\|n) mu(d) = [n = 1]; DGF 1/zeta(s); Mobius inversion f = sum g <=> g(n) = sum_(d\|n) mu(n/d) f(d); terms (n = 1, 2, ...): 1, -1, -1, 0, -1, 1, -1, 0, 0, 1, -1, 0, -1, 1, 1, 0, -1, 0, -1, 0, 1, 1, -1, 0, 0, 1, 0, 0, -1, -1, ...` |
| 571 | `8e4482e9` | `Row` | `Mertens function M(n) = sum_(k<=n) mu(k)` | `M(n) = o(n) is equivalent to the prime number theorem; M(n) = O(n**(1/2 + eps)) for every eps iff the Riemann hypothesis holds; \|M(n)\| < sqrt(n) for n < 10**14 but the Mertens conjecture is false (Odlyzko-te Riele); terms (n = 1, 2, ...): 1, 0, -1, -1, -2, -1, -2, -2, -2, -1, -2, -2, -3, -2, -1, -1, -2, -2, -3, -3, -2, -1, -2, -2, -2, -1, -1, -1, -2, -3, ...` |
| 572 | `57d3fcde` | `Row` | `Divisor sum sigma(n) = sum_(d\|n) d` | `multiplicative; sigma(p**a) = (p**(a+1) - 1)/(p - 1); DGF zeta(s)*zeta(s - 1); n is perfect if sigma(n) = 2n; sum_(k<=n) sigma(k) ~ pi**2*n**2/12; Robin: sigma(n) < e**gamma_E*n*ln ln n (n > 5040) iff RH; terms (n = 1, 2, ...): 1, 3, 4, 7, 6, 12, 8, 15, 13, 18, 12, 28, 14, 24, 24, 31, 18, 39, 20, 42, 32, 36, 24, 60, ...` |
| 573 | `798c7091` | `Row` | `Number of divisors d(n) = tau(n) = sigma_0(n)` | `multiplicative; d(p**a) = a + 1; DGF zeta(s)**2; sum_(k<=n) d(k) = n*ln n + (2*gamma_E - 1)*n + O(sqrt(n)) (Dirichlet divisor problem); d(n) = O(n**eps); terms (n = 1, 2, ...): 1, 2, 2, 3, 2, 4, 2, 4, 3, 4, 2, 6, 2, 4, 4, 5, 2, 6, 2, 6, 4, 4, 2, 8, ...` |
| 574 | `c4869398` | `Row` | `Number of distinct prime factors omega(n)` | `additive; average order ln ln n (Hardy-Ramanujan); Erdos-Kac: (omega(n) - ln ln n)/sqrt(ln ln n) -> N(0, 1) in distribution; terms (n = 1, 2, ...): 0, 1, 1, 1, 1, 2, 1, 1, 1, 2, 1, 2, 1, 2, 2, 1, 1, 2, 1, 2, 2, 2, 1, 2, 1, 2, 1, 2, 1, 3, ...` |
| 575 | `12bd6e13` | `Row` | `Number of prime factors with multiplicity Omega(n)` | `completely additive; Liouville lambda(n) = (-1)**Omega(n); sum_(k<=n) Omega(k) = n*ln ln n + O(n); terms (n = 1, 2, ...): 0, 1, 1, 2, 1, 2, 1, 3, 2, 2, 1, 3, 1, 2, 2, 4, 1, 3, 1, 3, 2, 2, 1, 4, 2, 2, 3, 3, 1, 3, ...` |
| 576 | `4bd461d4` | `Row` | `Liouville function lambda(n) = (-1)**Omega(n)` | `completely multiplicative; DGF zeta(2s)/zeta(s); sum_(d\|n) lambda(d) = 1 if n is a square, else 0; Polya conjecture L(n) = sum_(k<=n) lambda(k) <= 0 fails first at n = 906150257; terms (n = 1, 2, ...): 1, -1, -1, 1, -1, 1, -1, -1, 1, 1, -1, -1, -1, 1, 1, 1, -1, -1, -1, -1, 1, 1, -1, 1, 1, 1, -1, -1, -1, -1, ...` |
| 577 | `fa1a3fc2` | `Row` | `Von Mangoldt function Lambda(n)` | `Lambda(n) = ln(p) if n = p**k (k >= 1), 0 otherwise; sum_(d\|n) Lambda(d) = ln n; DGF -zeta'(s)/zeta(s); psi(x) = sum_(n<=x) Lambda(n) ~ x (PNT); terms (n = 1, 2, ...): 0.0, 0.6931, 1.0986, 0.6931, 1.6094, 0.0, 1.9459, 0.6931, 1.0986, 0.0, 2.3979, 0.0, 2.5649, 0.0, 0.0, 0.6931, ...` |
| 578 | `663ea70e` | `Row` | `Radical rad(n) = product of distinct primes dividing n` | `rad(n) = n/prod p**(a-1); abc conjecture: c < K_eps*rad(abc)**(1 + eps) for coprime a + b = c; terms (n = 1, 2, ...): 1, 2, 3, 2, 5, 6, 7, 2, 3, 10, 11, 6, 13, 14, 15, 2, 17, 6, 19, 10, 21, 22, 23, 6, ...` |
| 579 | `97a1d9d1` | `Row` | `Ramanujan tau function tau(n)` | `q*prod_(k>=1) (1 - q**k)**24 = sum tau(n)*q**n (discriminant modular form Delta); multiplicative: tau(m*n) = tau(m)*tau(n) for gcd(m,n) = 1; Deligne: \|tau(p)\| <= 2*p**(11/2); tau(n) = sigma_11(n) mod 691; terms (n = 1, 2, ...): 1, -24, 252, -1472, 4830, -6048, -16744, 84480, -113643, -115920, 534612, -370944, ...` |
| 580 | `de8785e6` | `Row` | `Sums of two squares r_2(n)` | `r_2(n) = 4*(d_1(n) - d_3(n)) (divisors = 1, 3 mod 4); theta**2: sum r_2(n) q**n; average (1/N)*sum_(n<=N) r_2(n) -> pi (Gauss circle); terms (n = 0, 1, ...): 1, 4, 4, 0, 4, 8, 0, 0, 4, 4, 8, 0, 0, 8, 0, 0, 4, 8, 4, 0, ...` |
| 581 | `e71afeb7` | `Row` | `Collatz total stopping time (steps to reach 1) of n` | `number of steps of the map n -> n/2 (n even), 3n + 1 (n odd) until 1 is reached; the Collatz conjecture says it is always finite; record holders: n = 1, 2, 3, 6, 7, 9, 18, 25, 27, 54, 73, 97, 129, 171, 231, 313, 327, 649, 703, 871 (27 needs 111 steps with maximum 9232); terms (n = 1, 2, ...): 0, 1, 7, 2, 5, 8, 16, 3, 19, 6, 14, 9, 9, 17, 17, 4, 12, 20, 20, 7, 7, 15, 15, 10, 23, 10, 111, 18, 18, 18, ...` |
| 582 | `9ca8ef3f` | `Row` | `Look-and-say sequence (Conway)` | `a_(n+1) = description of a_n: 1, 11, 21, 1211, 111221, 312211, 13112221, ...; length L_n ~ lambda**n with Conway constant lambda = 1.3035772690... (the unique real root of a degree-71 polynomial); terms (n = 1, 2, ...): 1, 11, 21, 1211, 111221, 312211, 13112221, 1113213211, ...` |
| 583 | `7b8ec99d` | `Row` | `Look-and-say lengths` | `1, 2, 2, 4, 6, 6, 8, 10, 14, 20, 26, 34, 46, 62, 78: ratio L_(n+1)/L_n -> 1.30357726903...; terms (n = 1, 2, ...): 1, 2, 2, 4, 6, 6, 8, 10, 14, 20, 26, 34, 46, 62, 78, ...` |
| 584 | `5ba92bd8` | `Row` | `Thue-Morse sequence t_n = (number of 1 bits of n) mod 2` | `t_(2n) = t_n, t_(2n+1) = 1 - t_n; OGF prod_(k>=0) (1 - x**(2**k)) generates (-1)**t_n; cube-free and overlap-free; its Hankel/Prouhet property: sums of equal powers over the 0 and 1 classes agree for 2**m blocks; terms (n = 0, 1, ...): 0, 1, 1, 0, 1, 0, 0, 1, 1, 0, 0, 1, 0, 1, 1, 0, 1, 0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1, 0, 0, 1, ...` |
| 585 | `73cd548a` | `Row` | `Fibonacci word f (limit of S_n = S_(n-1) S_(n-2), S_0 = 0, S_1 = 01)` | `limit word 0100101001001...; f_n = floor((n + 2)/phi**2) - floor((n + 1)/phi**2) for n >= 0; Sturmian, aperiodic, frequency of the letter 0 is 1/phi; the n-th prefix S_n has length F_(n+2); terms (n = 0, 1, ...): 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, ...` |
| 586 | `2ff3a54f` | `Row` | `Kolakoski sequence (self-describing run lengths of 1s and 2s)` | `1, 2, 2, 1, 1, 2, 1, 2, 2, 1, 2, 2, 1, 1, 2, ...: the sequence equals its own run-length encoding; the density of 1s is conjectured to be 1/2 (open); terms (n = 1, 2, ...): 1, 2, 2, 1, 1, 2, 1, 2, 2, 1, 2, 2, 1, 1, 2, 1, 1, 2, 2, 1, 2, 1, 1, 2, 1, 2, 2, 1, 1, 2, ...` |
| 587 | `d63e2980` | `Row` | `Golomb sequence (a_n = number of times n appears; a_1 = 1, a_(n+1) = 1 + a_(n + 1 - a(a_n)))` | `1, 2, 2, 3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 6, ...; non-decreasing, a_n ~ phi**(2 - phi)*n**(phi - 1); terms (n = 1, 2, ...): 1, 2, 2, 3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 6, 7, 7, 7, 7, 8, 8, 8, 8, 9, ...` |
| 588 | `2966a87f` | `Row` | `Ulam numbers (1, 2; next term is the least integer that is uniquely a sum of two earlier distinct terms)` | `1, 2, 3, 4, 6, 8, 11, 13, 16, 18, 26, 28, 36, 38, 47, 48, 53, 57, 62, 69, 72, 77, 82, 87, 97, 99, ...; density about 0.074 (empirical); Ulam sequence behaviour is unproven; terms (n = 1, 2, ...): 1, 2, 3, 4, 6, 8, 11, 13, 16, 18, 26, 28, 36, 38, 47, 48, 53, 57, 62, 69, 72, 77, 82, 87, 97, 99, ...` |
| 589 | `58ddc2ba` | `Row` | `Hofstadter Q-sequence (Q(1) = Q(2) = 1, Q(n) = Q(n - Q(n-1)) + Q(n - Q(n-2)))` | `1, 1, 2, 3, 3, 4, 5, 5, 6, 6, 6, 8, 8, 8, 10, 9, 10, 11, 11, 12, ...; chaotic; well-definedness for all n is open; terms (n = 1, 2, ...): 1, 1, 2, 3, 3, 4, 5, 5, 6, 6, 6, 8, 8, 8, 10, 9, 10, 11, 11, 12, 12, 12, 12, 16, ...` |
| 590 | `bf407cc6` | `Row` | `Hofstadter G-sequence (G(0) = 0, G(n) = n - G(G(n-1)))` | `G(n) = floor((n + 1)/phi); 0, 1, 1, 2, 3, 3, 4, 4, 5, 6, 6, 7, 8, 8, 9, 9, ...; terms (n = 0, 1, ...): 0, 1, 1, 2, 3, 3, 4, 4, 5, 6, 6, 7, 8, 8, 9, 9, 10, 11, 11, 12, 12, 13, 14, 14, ...` |
| 591 | `bb1622f4` | `Row` | `Hofstadter H-sequence (H(0) = 0, H(n) = n - H(H(H(n-1))))` | `H(n)/n appears numerically to converge to 0.6823278038... (real root of x**3 + x = 1); the limit is not proved; terms (n = 0, 1, ...): 0, 1, 1, 2, 3, 4, 4, 5, 5, 6, 7, 7, 8, 9, 10, 10, 11, 12, 13, 13, 14, 14, ...` |
| 592 | `b0d299e2` | `Row` | `Hofstadter-Conway $10000 sequence a(n) = a(a(n - 1)) + a(n - a(n - 1)), a(1) = a(2) = 1` | `1, 1, 2, 2, 3, 4, 4, 4, 5, 6, 7, 7, 8, 8, 8, 8, 9, ...; a(n)/n -> 1/2; a(2**k) = 2**(k-1) for all k (Conway; the limit a(n)/n -> 1/2 is a theorem); terms (n = 1, 2, ...): 1, 1, 2, 2, 3, 4, 4, 4, 5, 6, 7, 7, 8, 8, 8, 8, 9, 10, 11, 12, 12, 13, ...` |
| 593 | `da7b566e` | `Row` | `Recaman sequence (a_0 = 0, a_n = a_(n-1) - n if positive and unused, else a_(n-1) + n)` | `0, 1, 3, 6, 2, 7, 13, 20, 12, 21, 11, 22, 10, 23, 9, 24, 8, 25, 43, 62, ...; conjectured to contain every nonnegative integer; terms (n = 0, 1, ...): 0, 1, 3, 6, 2, 7, 13, 20, 12, 21, 11, 22, 10, 23, 9, 24, 8, 25, 43, 62, 42, 63, 41, 18, ...` |
| 594 | `5b5b39fa` | `Row` | `Stern's diatomic sequence s(n) (s(0) = 0, s(1) = 1, s(2n) = s(n), s(2n + 1) = s(n) + s(n + 1))` | `0, 1, 1, 2, 1, 3, 2, 3, 1, 4, 3, 5, 2, 5, 3, 4, ...; s(n)/s(n+1) enumerates every positive rational exactly once (Calkin-Wilf tree); max over [2**k, 2**(k+1)] is F_(k+2); terms (n = 0, 1, ...): 0, 1, 1, 2, 1, 3, 2, 3, 1, 4, 3, 5, 2, 5, 3, 4, 1, 5, 4, 7, 3, 8, 5, 7, ...` |
| 595 | `5797571b` | `Row` | `Sylvester sequence s_(n+1) = s_n**2 - s_n + 1, s_0 = 2` | `2, 3, 7, 43, 1807, 3263443, 10650056950807, ...; s_n = 1 + s_0*s_1*...*s_(n-1); sum_(n>=0) 1/s_n = 1; s_n ~ c**(2**(n+1)) with c = 1.2640847353...; closest greedy Egyptian fraction expansion of 1; terms (n = 0, 1, ...): 2, 3, 7, 43, 1807, 3263443, 10650056950807, ...` |
| 596 | `e86c22e0` | `Row` | `Euclid-Mullin sequence (a_1 = 2, a_(n+1) = least prime factor of a_1*...*a_n + 1)` | `2, 3, 7, 43, 13, 53, 5, 6221671, 38709183810571, ...; conjectured to contain every prime; terms (n = 1, 2, ...): 2, 3, 7, 43, 13, 53, 5, 6221671, ...` |
| 597 | `b9fd4eba` | `Row` | `Josephus problem J(n) (every 2nd person eliminated, survivor position)` | `J(2**m + l) = 2*l + 1 (0 <= l < 2**m); J(n) = 1 + 2*n - 2**(floor(log2 n) + 1) = binary rotation left of n; J(1), J(2), ...; terms (n = 1, 2, ...): 1, 1, 3, 1, 3, 5, 7, 1, 3, 5, 7, 9, 11, 13, 15, 1, 3, 5, 7, 9, 11, 13, 15, 17, 19, 21, 23, 25, 27, 29, 31, ...` |
| 598 | `e1efcc4d` | `Row` | `Hamming (regular, 5-smooth) numbers 2**a*3**b*5**c` | `1, 2, 3, 4, 5, 6, 8, 9, 10, 12, 15, 16, 18, 20, 24, 25, 27, 30, ...; counting function ~ (ln x)**3/(6*ln 2*ln 3*ln 5); terms (n = 1, 2, ...): 1, 2, 3, 4, 5, 6, 8, 9, 10, 12, 15, 16, 18, 20, 24, 25, 27, 30, 32, 36, 40, 45, 48, 50, ...` |
| 599 | `98b2afc4` | `Row` | `Lucky numbers (sieve: remove every k-th survivor, k the next surviving number)` | `1, 3, 7, 9, 13, 15, 21, 25, 31, 33, 37, 43, 49, 51, 63, 67, 69, 73, 75, 79, 87, 93, 99, ...; asymptotic density like primes: n-th lucky ~ n*ln(n); terms (n = 1, 2, ...): 1, 3, 7, 9, 13, 15, 21, 25, 31, 33, 37, 43, 49, 51, 63, 67, 69, 73, 75, 79, 87, 93, 99, ...` |
| 600 | `df18e0a3` | `Row` | `Happy numbers (iterating the sum of squares of digits reaches 1)` | `1, 7, 10, 13, 19, 23, 28, 31, 32, 44, 49, 68, 70, 79, 82, 86, 91, 94, 97, 100, ...; unhappy numbers enter the cycle 4, 16, 37, 58, 89, 145, 42, 20, 4; terms (n = 1, 2, ...): 1, 7, 10, 13, 19, 23, 28, 31, 32, 44, 49, 68, 70, 79, 82, 86, 91, 94, 97, 100, ...` |
| 601 | `74bb2972` | `Row` | `Perfect numbers (sigma(n) = 2n)` | `6, 28, 496, 8128, 33550336, 8589869056, ...; every even perfect number is 2**(p-1)*(2**p - 1) with 2**p - 1 prime (Euclid-Euler); odd perfect numbers unknown; terms (n = 1, 2, ...): 6, 28, 496, 8128, 33550336, 8589869056, ...` |
| 602 | `4253cf32` | `Row` | `Amicable pairs (sigma(m) - m = n, sigma(n) - n = m)` | `(220, 284), (1184, 1210), (2620, 2924), (5020, 5564), (6232, 6368), (10744, 10856), ...; terms (n = 0, 1, ...): 220, 284, 1184, 1210, 2620, 2924, ...` |
| 603 | `abba0a84` | `Row` | `Farey sequence F_n lengths \|F_n\| = 1 + sum_(k=1..n) phi(k)` | `2, 3, 5, 7, 11, 13, 19, 23, 29, 33, ...; \|F_n\| ~ 3*n**2/pi**2; consecutive terms a/b < c/d satisfy b*c - a*d = 1; mediant property; terms (n = 1, 2, ...): 2, 3, 5, 7, 11, 13, 19, 23, 29, 33, ...` |
| 604 | `c4fc13cf` | `Row` | `Continued fraction of e (simple)` | `[2; 1, 2, 1, 1, 4, 1, 1, 6, 1, 1, 8, ...] = [2; 1, 2k, 1]_(k>=1); convergents p_n/q_n: 2, 3, 8/3, 11/4, 19/7, 87/32, 106/39, 193/71, ...; terms (n = 0, 1, ...): 2, 1, 2, 1, 1, 4, 1, 1, 6, 1, 1, 8, 1, 1, 10, 1, 1, 12, 1, 1, ...` |
| 605 | `5b89a5c9` | `Row` | `Continued fraction of pi (simple)` | `[3; 7, 15, 1, 292, 1, 1, 1, 2, 1, 3, 1, 14, 2, 1, 1, 2, 2, 2, 2, ...]; convergents 3, 22/7, 333/106, 355/113, 103993/33102, 104348/33215, ...; no pattern known; terms (n = 0, 1, ...): 3, 7, 15, 1, 292, 1, 1, 1, 2, 1, 3, 1, 14, 2, 1, 1, 2, 2, 2, 2, ...` |
| 606 | `9b34372a` | `Row` | `Continued fraction of sqrt(2) and the golden ratio` | `sqrt(2) = [1; 2, 2, 2, ...] with convergents 1, 3/2, 7/5, 17/12, 41/29, 99/70, ...; phi = [1; 1, 1, 1, ...] with convergents F_(n+1)/F_n: 1, 2, 3/2, 5/3, 8/5, ...; both periodic (quadratic irrationals, Lagrange); terms (n = 0, 1, ...): 1, 2, 2, 2, 2, 2, 2, 2, ...` |
| 607 | `85480197` | `Row` | `Euler constant partial sums and harmonic numbers H_n (numerators/denominators)` | `H_n = sum_(k=1..n) 1/k = 1, 3/2, 11/6, 25/12, 137/60, 49/20, 363/140, 761/280, ...; H_n = ln(n) + gamma_E + 1/(2n) - 1/(12n**2) + 1/(120n**4) - ...; H_n is never an integer for n >= 2; terms (n = 1, 2, ...): 1, 3/2, 11/6, 25/12, 137/60, 49/20, 363/140, 761/280, ...` |
| 608 | `de99f453` | `Row` | `Gregory-Leibniz partial sums 4*sum_(k=0..n) (-1)**k/(2k + 1)` | `4, 8/3, 52/15, 304/105, ... -> pi; the error alternates in sign and is ~ 1/n; Euler-transformed or Richardson-accelerated versions converge much faster; terms (n = 0, 1, ...): 4, 8/3, 52/15, 304/105, ...` |


### Part P08 — LINEAR RECURRENCES, GENERATING FUNCTIONS, AND Z-TRANSFORMS  (leaves 609..681)


#### P08.C01 Linear Recurrence Theory  (leaves 609..646, 38 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 609 | `12185c7c` | `Rule` | `Linear Recurrence with Constant Coefficients` | `a_(n+k) = c_1*a_(n+k-1) + ... + c_k*a_n + g(n) (homogeneous when g = 0); order k, characteristic polynomial chi(r) = r**k - c_1*r**(k-1) - ... - c_k` |
| 610 | `9ef53121` | `Rule` | `Characteristic Equation Method (Distinct Roots)` | `chi has distinct roots r_1, ..., r_k => a_n = A_1*r_1**n + ... + A_k*r_k**n with A_i fixed by the initial values (Vandermonde system)` |
| 611 | `b47ad42c` | `Rule` | `Repeated Roots` | `a root r of multiplicity m contributes (A_0 + A_1*n + ... + A_(m-1)*n**(m-1))*r**n` |
| 612 | `cc66fd78` | `Rule` | `Complex Roots` | `a conjugate pair r = rho*e**(+-i*theta) contributes rho**n*(A*cos(n*theta) + B*sin(n*theta)) for real sequences` |
| 613 | `3fccafce` | `Rule` | `Second-Order Closed Form` | `a_(n+2) = p*a_(n+1) + q*a_n, roots r_1, r_2 = (p +- sqrt(p**2 + 4q))/2; distinct => a_n = A*r_1**n + B*r_2**n; double root r = p/2 => a_n = (A + B*n)*r**n` |
| 614 | `06dc4066` | `Rule` | `Non-Homogeneous Recurrence` | `general solution = general homogeneous solution + any particular solution; particular solutions by undetermined coefficients or variation of parameters (generating functions)` |
| 615 | `b299becc` | `Rule` | `Undetermined Coefficients (Polynomial Forcing)` | `g(n) = polynomial of degree d and 1 not a root of chi => try a polynomial of degree d; if 1 is a root of multiplicity m multiply the trial by n**m` |
| 616 | `da5c6b9b` | `Rule` | `Undetermined Coefficients (Exponential Forcing)` | `g(n) = c*s**n and s not a root of chi => particular solution A*s**n; if s is a root of multiplicity m use A*n**m*s**n` |
| 617 | `01a86821` | `Rule` | `Resonance Rule` | `forcing term that solves the homogeneous recurrence produces secular growth by a factor n**m, m = multiplicity of the matching root` |
| 618 | `ea9a1692` | `Rule` | `Asymptotic Growth of Solutions` | `a_n = Theta(n**(m-1)*rho**n) where rho is the largest root modulus and m the multiplicity of the dominant root(s) (if no cancellation by initial values)` |
| 619 | `123e0607` | `Rule` | `Stability of a Linear Recurrence: a_n` | `0 for all initial data <=> all roots satisfy \|r_i\| < 1 (Schur-Cohn / Jury criteria for polynomials); bounded for all data <=> all \|r_i\| <= 1 with those on the unit circle simple` |
| 620 | `710e3901` | `Rule` | `Matrix Form of a Linear Recurrence` | `v_n = (a_(n+k-1), ..., a_n)**T satisfies v_(n+1) = C*v_n with the companion matrix C of chi; v_n = C**n*v_0; det(r*I - C) = chi(r)` |
| 621 | `ae5fe8b1` | `Rule` | `Cayley-Hamilton and Recurrences` | `every entry of A**n satisfies the linear recurrence with characteristic polynomial equal to the characteristic polynomial of A` |
| 622 | `ef18a3b6` | `Rule` | `Fast Evaluation by Matrix Power` | `a_n in O(k**3*log n) arithmetic operations by repeated squaring of the companion matrix; for Fibonacci [[1,1],[1,0]]**n = [[F_(n+1), F_n], [F_n, F_(n-1)]]` |
| 623 | `cdfbe984` | `Rule` | `Fast Doubling for Fibonacci` | `F_(2n) = F_n*(2*F_(n+1) - F_n), F_(2n+1) = F_n**2 + F_(n+1)**2 (O(log n) multiplications)` |
| 624 | `08d6736c` | `Rule` | `Generating Function Method (Homogeneous)` | `A(x) = sum a_n x**n = P(x)/Q(x) with Q(x) = 1 - c_1*x - ... - c_k*x**k (reciprocal characteristic polynomial) and deg P < k determined by the initial values` |
| 625 | `49947a01` | `Rule` | `Rational Generating Function Theorem` | `(a_n) satisfies a linear recurrence with constant coefficients <=> sum a_n x**n is a rational function` |
| 626 | `62654b3e` | `Rule` | `Partial Fractions to Closed Form` | `A(x) = sum_i sum_j C_(ij)/(1 - r_i*x)**j => a_n = sum_i sum_j C_(ij)*C(n + j - 1, j - 1)*r_i**n` |
| 627 | `32fcd3f2` | `Rule` | `Coefficient Extraction from Rational Functions` | `[x**n] 1/(1 - r*x)**j = C(n + j - 1, j - 1)*r**n` |
| 628 | `9f7fe695` | `Rule` | `Z-Transform Definition` | `Z{a_n}(z) = sum_(n>=0) a_n*z**(-n) (region of convergence \|z\| > R); the shift property Z{a_(n+1)} = z*A(z) - z*a_0` |
| 629 | `df56cba7` | `Rule` | `Z-Transform Method for Recurrences` | `transform a_(n+2) = p*a_(n+1) + q*a_n to A(z)*(z**2 - p*z - q) = a_0*z**2 + (a_1 - p*a_0)*z, then invert by partial fractions` |
| 630 | `ebae4a49` | `Rule` | `Z-Transform Pairs` | `Z{1} = z/(z - 1); Z{r**n} = z/(z - r); Z{n} = z/(z - 1)**2; Z{n*r**n} = r*z/(z - r)**2; Z{cos(n*w)} = z*(z - cos w)/(z**2 - 2*z*cos(w) + 1); Z{sin(n*w)} = z*sin(w)/(z**2 - 2*z*cos(w) + 1)` |
| 631 | `2e6fffd1` | `Rule` | `Z-Transform Properties` | `linearity; Z{r**n*a_n}(z) = A(z/r); Z{n*a_n} = -z*A'(z); convolution Z{a * b} = A(z)*B(z); initial value a_0 = lim_(z->inf) A(z); final value lim a_n = lim_(z->1) (z - 1)*A(z) when it exists` |
| 632 | `3424762a` | `Rule` | `Inverse Z-Transform` | `a_n = (1/(2*pi*i)) integral over \|z\| = R of A(z)*z**(n-1) dz = sum of residues of A(z)*z**(n-1)` |
| 633 | `4f91132b` | `Rule` | `Linear Recurrence with Variable Coefficients (Holonomic/P-Recursive)` | `sum_(i=0..k) p_i(n)*a_(n+i) = 0 with polynomial p_i; generating function satisfies a linear ODE with polynomial coefficients (D-finite)` |
| 634 | `0961943f` | `Rule` | `Closure of D-Finite Sequences` | `sums, Hadamard products and Cauchy products of D-finite (P-recursive) sequences are D-finite; algebraic generating functions are D-finite` |
| 635 | `2fc5d556` | `Rule` | `Birkhoff-Trjitzinsky Asymptotics` | `P-recursive sequences have asymptotic expansions of the form rho**n*n**alpha*(ln n)**beta*exp(c*n**gamma)*(1 + O(1/n))` |
| 636 | `c0d34f8c` | `Rule` | `Poincare-Perron Theorem: a_(n+k) + p_1(n)*a_(n+k-1) + ... + p_k(n)*a_n = 0 with p_i(n)` | `c_i has roots r_j of lim chi of distinct moduli => a_(n+1)/a_n -> r_j for some root r_j` |
| 637 | `52937a3e` | `Rule` | `Berlekamp-Massey Algorithm` | `from 2k terms of a linear recurring sequence over a field it finds the shortest linear recurrence in O(k**2) operations` |
| 638 | `e8247d71` | `Rule` | `Rational Roots and Integer Sequences` | `integer sequences satisfying a linear recurrence with monic integer characteristic polynomial; the dominant root is an algebraic integer (Perron number if positive coefficients)` |
| 639 | `736ae399` | `Rule` | `Skolem-Mahler-Lech Theorem` | `the zero set {n : a_n = 0} of a linear recurrence over a field of characteristic 0 is a finite union of arithmetic progressions and a finite set` |
| 640 | `4bd670fb` | `Rule` | `Pisot Numbers and Fractional Parts: if the dominant root is a Pisot number theta > 1 then \|\|theta**n\|\|` | `0 (distance to nearest integer), e.g. phi**n is close to L_n` |
| 641 | `79eb6175` | `Rule` | `Binet-Type Closed Form via Roots` | `for a_n = sum_i A_i r_i**n the A_i = -r_i*P(1/r_i)/Q'(1/r_i) in terms of the generating function numerator P and denominator Q (simple roots)` |
| 642 | `57e77fef` | `Rule` | `Convolution of Recurrences` | `if a_n has characteristic roots {r_i} and b_n has {s_j} then a_n*b_n has roots {r_i*s_j} and a_n + b_n has roots {r_i} union {s_j}` |
| 643 | `82204c4d` | `Rule` | `Order of a Product of Sequences` | `product of recurrences of orders k and l has order at most k*l; the sum has order at most k + l` |
| 644 | `276c3bbe` | `Rule` | `Sequence of Partial Sums` | `s_n = a_0 + ... + a_n satisfies a recurrence with characteristic polynomial (r - 1)*chi(r)` |
| 645 | `1d38ccc3` | `Rule` | `Subsequence of a Linear Recurrence` | `a_(m*n + j) satisfies a linear recurrence of order k with characteristic roots r_i**m` |
| 646 | `90073d1d` | `Rule` | `Linear Recurrence mod m` | `any linear recurrence modulo m with invertible last coefficient is purely periodic; the period divides the order of the companion matrix in GL_k(Z/m); Pisano period pi(m) for Fibonacci mod m (pi(10) = 60, pi(2) = 3, pi(5) = 20)` |


#### P08.C02 Solved Linear Recurrences Table  (leaves 647..681, 35 leaves)

| ord | key | kind | expression | closed form / generating function (and first terms) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 647 | `d49f2dc3` | `Row` | `a_n = 5*a_(n-1) - 6*a_(n-2), a_0 = 1, a_1 = 4` | `roots 2, 3: a_n = 2*3**n - 2**n; OGF (1 - x)/((1 - 2x)*(1 - 3x)); terms (n = 0, 1, ...): 1, 4, 14, 46, 146, 454, 1394, 4246, 12866, 38854, ...` |
| 648 | `51cf04d7` | `Row` | `a_n = 4*a_(n-1) - 4*a_(n-2), a_0 = 1, a_1 = 3` | `double root 2: a_n = (n + 2)*2**(n-1); OGF (1 - x)/(1 - 2x)**2; terms (n = 0, 1, ...): 1, 3, 8, 20, 48, 112, 256, 576, 1280, 2816, ...` |
| 649 | `1319f5da` | `Row` | `a_n = 2*a_(n-1) - 2*a_(n-2), a_0 = 0, a_1 = 1` | `complex roots 1 +- i = sqrt(2)*e**(+-i*pi/4): a_n = 2**(n/2)*sin(n*pi/4); OGF x/(1 - 2x + 2x**2); terms (n = 0, 1, ...): 0, 1, 2, 2, 0, -4, -8, -8, 0, 16, ...` |
| 650 | `3294f5a2` | `Row` | `a_n = a_(n-1) + 2*a_(n-2), a_0 = 2, a_1 = 1` | `roots 2, -1: a_n = 2**n + (-1)**n (Jacobsthal-Lucas); terms (n = 0, 1, ...): 2, 1, 5, 7, 17, 31, 65, 127, 257, 511, ...` |
| 651 | `13a65e0a` | `Row` | `a_n = a_(n-1) - a_(n-2), a_0 = 0, a_1 = 1` | `roots e**(+-i*pi/3): a_n = (2/sqrt(3))*sin(n*pi/3), period 6; terms (n = 0, 1, ...): 0, 1, 1, 0, -1, -1, 0, 1, 1, 0, ...` |
| 652 | `8efed97d` | `Row` | `a_n = -a_(n-2), a_0 = 1, a_1 = 0` | `roots +-i: a_n = cos(n*pi/2), period 4; terms (n = 0, 1, ...): 1, 0, -1, 0, 1, 0, -1, 0, 1, 0, ...` |
| 653 | `244cfc97` | `Row` | `a_n = 3*a_(n-1) - 3*a_(n-2) + a_(n-3), a_0 = 0, a_1 = 1, a_2 = 4` | `triple root 1: a_n = A + B*n + C*n**2 = n**2; sequences with (E - 1)**3 a = 0 are quadratic polynomials in n; terms (n = 0, 1, ...): 0, 1, 4, 9, 16, 25, 36, 49, 64, 81, ...` |
| 654 | `cc9d108f` | `Row` | `a_n = 6*a_(n-1) - 9*a_(n-2), a_0 = 1, a_1 = 0` | `double root 3: a_n = (1 - n)*3**n; terms (n = 0, 1, ...): 1, 0, -9, -54, -243, -972, -3645, -13122, -45927, -157464, ...` |
| 655 | `80191270` | `Row` | `a_n = 2*a_(n-1) + 1 (Tower of Hanoi), a_0 = 0` | `a_n = 2**n - 1; terms (n = 0, 1, ...): 0, 1, 3, 7, 15, 31, 63, 127, 255, 511, ...` |
| 656 | `99f90dfa` | `Row` | `a_n = 3*a_(n-1) - 2, a_0 = 0` | `fixed point 1: a_n - 1 = 3**n*(a_0 - 1) so a_n = 1 - 3**n; terms (n = 0, 1, ...): 0, -2, -8, -26, -80, -242, -728, -2186, -6560, -19682, ...` |
| 657 | `58ab5ee3` | `Row` | `a_n = a_(n-1) + n, a_0 = 0` | `telescoping: a_n = n*(n + 1)/2; terms (n = 0, 1, ...): 0, 1, 3, 6, 10, 15, 21, 28, 36, 45, ...` |
| 658 | `0e398cd4` | `Row` | `a_n = 2*a_(n-1) + n, a_0 = 1` | `particular solution -n - 2: a_n = 3*2**n - n - 2; terms (n = 0, 1, ...): 1, 3, 8, 19, 42, 89, 184, 375, 758, 1525, ...` |
| 659 | `4d75df81` | `Row` | `a_n = 2*a_(n-1) + 2**n (resonance), a_0 = 1` | `a_n = (n + 1)*2**n; terms (n = 0, 1, ...): 1, 4, 12, 32, 80, 192, 448, 1024, 2304, 5120, ...` |
| 660 | `b9f00d0a` | `Row` | `a_n = 3*a_(n-1) + 3**n (resonance), a_0 = 0` | `a_n = n*3**n; terms (n = 0, 1, ...): 0, 3, 18, 81, 324, 1215, 4374, 15309, 52488, 177147, ...` |
| 661 | `469511c3` | `Row` | `a_n = 2*a_(n-1) + n*2**n (double resonance), a_0 = 0` | `a_n = n*(n + 1)*2**(n-1); terms (n = 0, 1, ...): 0, 2, 12, 48, 160, 480, 1344, 3584, 9216, 23040, ...` |
| 662 | `1a341306` | `Row` | `a_n = a_(n-1) + 2**n, a_0 = 1` | `a_n = 2**(n+1) - 1; terms (n = 0, 1, ...): 1, 3, 7, 15, 31, 63, 127, 255, 511, 1023, ...` |
| 663 | `5187c8ec` | `Row` | `a_n = a_(n-1) + a_(n-2), a_0 = a_1 = 1` | `a_n = F_(n+1) = number of compositions of n into parts 1 and 2 (also tilings of a 1 x n strip by squares and dominoes); terms (n = 0, 1, ...): 1, 1, 2, 3, 5, 8, 13, 21, 34, 55, ...` |
| 664 | `6cf341ca` | `Row` | `a_n = a_(n-1) + a_(n-2), a_0 = 1, a_1 = 2` | `a_n = F_(n+2) = number of binary strings of length n with no two consecutive 1s; terms (n = 0, 1, ...): 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, ...` |
| 665 | `6ed16398` | `Row` | `a_n = a_(n-1) + 2*a_(n-2), a_0 = a_1 = 1` | `a_n = (2**(n+1) + (-1)**n)/3 = J_(n+1): tilings of a 2 x n board by dominoes and 2 x 2 squares; terms (n = 0, 1, ...): 1, 1, 3, 5, 11, 21, 43, 85, 171, 341, ...` |
| 666 | `81cc8932` | `Row` | `a_n = a_(n-1) + a_(n-3), a_0 = a_1 = a_2 = 1` | `Narayana's cows; real root of x**3 = x**2 + 1 is 1.4655712...; terms (n = 0, 1, ...): 1, 1, 1, 2, 3, 4, 6, 9, 13, 19, ...` |
| 667 | `de30e5cf` | `Row` | `a_n = a_0 + a_1 + ... + a_(n-1) (full history), a_0 = 1` | `a_n = 2**(n-1) (n >= 1): the number of compositions of n; terms (n = 0, 1, ...): 1, 1, 2, 4, 8, 16, 32, 64, 128, 256, ...` |
| 668 | `d5767047` | `Row` | `a_n = 1 + a_0 + ... + a_(n-1), a_0 = 1` | `a_n = 2**n; terms (n = 0, 1, ...): 1, 2, 4, 8, 16, 32, 64, 128, 256, 512, ...` |
| 669 | `a4ac3589` | `Row` | `a_n = n*a_(n-1), a_0 = 1` | `a_n = n! (first-order variable-coefficient recurrence: product of coefficients); terms (n = 0, 1, ...): 1, 1, 2, 6, 24, 120, 720, 5040, 40320, 362880, ...` |
| 670 | `31ce1032` | `Row` | `a_n = (2n - 1)*a_(n-1), a_0 = 1` | `a_n = (2n - 1)!! = (2n)!/(2**n*n!); terms (n = 0, 1, ...): 1, 1, 3, 15, 105, 945, 10395, 135135, 2027025, 34459425, ...` |
| 671 | `919ffef1` | `Row` | `a_n = n*a_(n-1) + 1, a_0 = 1` | `a_n = n!*sum_(k=0..n) 1/k! = floor(e*n!) for n >= 1; terms (n = 0, 1, ...): 1, 2, 5, 16, 65, 326, 1957, 13700, 109601, 986410, ...` |
| 672 | `7eff842b` | `Row` | `a_n = (4n - 2)*a_(n-1)/(n + 1) (P-recursive), a_0 = 1` | `a_n = C_n = C(2n, n)/(n + 1) (Catalan numbers); terms (n = 0, 1, ...): 1, 1, 2, 5, 14, 42, 132, 429, 1430, 4862, ...` |
| 673 | `d78018f6` | `Row` | `a_n = (n - 1)*(a_(n-1) + a_(n-2)) (P-recursive), a_0 = 1, a_1 = 0` | `a_n = !n = n!*sum_(k=0..n) (-1)**k/k! (derangements); terms (n = 0, 1, ...): 1, 0, 1, 2, 9, 44, 265, 1854, 14833, 133496, ...` |
| 674 | `70350149` | `Row` | `a_n = 3*a_(n-1) - a_(n-2), a_0 = 0, a_1 = 1` | `roots (3 +- sqrt(5))/2 = phi**(+-2): a_n = F_(2n); terms (n = 0, 1, ...): 0, 1, 3, 8, 21, 55, 144, 377, 987, 2584, ...` |
| 675 | `093fa864` | `Row` | `a_n = 2*a_(n-1) + a_(n-2), a_0 = 0, a_1 = 1` | `roots 1 +- sqrt(2): a_n = ((1 + sqrt(2))**n - (1 - sqrt(2))**n)/(2*sqrt(2)) (Pell numbers); terms (n = 0, 1, ...): 0, 1, 2, 5, 12, 29, 70, 169, 408, 985, ...` |
| 676 | `1b613e36` | `Row` | `h_i = p*h_(i+1) + q*h_(i-1) (gambler's ruin), h_0 = 0, h_N = 1, p + q = 1` | `h_i = (1 - (q/p)**i)/(1 - (q/p)**N) for p != q; h_i = i/N for p = q = 1/2 (probability of reaching N before 0 from i)` |
| 677 | `af40142f` | `Row` | `D_i = 1 + p*D_(i+1) + q*D_(i-1), D_0 = D_N = 0 (expected duration of the gambler's ruin)` | `D_i = i/(q - p) - (N/(q - p))*(1 - (q/p)**i)/(1 - (q/p)**N) for p != q; D_i = i*(N - i) for p = q = 1/2` |
| 678 | `4256ac81` | `Row` | `A**n for A = [[2, 1], [1, 2]] (eigenvalues 3 and 1)` | `A**n = [[(3**n + 1)/2, (3**n - 1)/2], [(3**n - 1)/2, (3**n + 1)/2]]; entries satisfy a_(n+2) = 4*a_(n+1) - 3*a_n` |
| 679 | `6d4ba388` | `Row` | `A**n for A = [[1, 1], [1, 0]]` | `A**n = [[F_(n+1), F_n], [F_n, F_(n-1)]]; det = (-1)**n gives Cassini's identity F_(n+1)*F_(n-1) - F_n**2 = (-1)**n` |
| 680 | `1f4b43b6` | `Row` | `Fibonacci sequence modulo m (Pisano period pi(m))` | `pi(2) = 3, pi(3) = 8, pi(4) = 6, pi(5) = 20, pi(10) = 60; pi(m) <= 6m with equality iff m = 2*5**k; Fibonacci mod 10 repeats with period 60` |
| 681 | `42a4bcdc` | `Row` | `a_n = 2*cos(t)*a_(n-1) - a_(n-2), a_0 = 1, a_1 = cos(t)` | `a_n = cos(n*t) = T_n(cos t) (Chebyshev polynomial of the first kind); with a_0 = 0, a_1 = 1 the solution is sin(n*t)/sin(t) = U_(n-1)(cos t)` |


### Part P09 — DIVIDE-AND-CONQUER RECURRENCES AND NONLINEAR ITERATIONS  (leaves 682..768)


#### P09.C01 Divide-and-Conquer and Nonlinear Recurrence Rules  (leaves 682..702, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 682 | `1d1b87e6` | `Rule` | `Divide-and-Conquer Recurrence` | `T(n) = a*T(n/b) + f(n), a >= 1, b > 1, T(1) = Theta(1); the recursion tree has log_b(n) levels with a**k nodes of cost f(n/b**k)` |
| 683 | `48e265a0` | `Rule` | `Master Theorem Case 1` | `f(n) = O(n**(log_b(a) - eps)) for some eps > 0 => T(n) = Theta(n**(log_b a))` |
| 684 | `4be26a59` | `Rule` | `Master Theorem Case 2` | `f(n) = Theta(n**(log_b a)*(log n)**k), k >= 0 => T(n) = Theta(n**(log_b a)*(log n)**(k+1))` |
| 685 | `4ae268c6` | `Rule` | `Master Theorem Case 3` | `f(n) = Omega(n**(log_b(a) + eps)) and a*f(n/b) <= c*f(n) for some c < 1 (regularity) => T(n) = Theta(f(n))` |
| 686 | `53c6842b` | `Rule` | `Master Theorem Failure Gap` | `f(n) = n**(log_b a)/log n lies between cases 1 and 2 and is not covered; T(n) = 2*T(n/2) + n/log n has T(n) = Theta(n*log log n)` |
| 687 | `465e4127` | `Rule` | `Akra-Bazzi Theorem` | `T(x) = g(x) + sum_(i=1..k) a_i*T(b_i*x + h_i(x)), a_i > 0, 0 < b_i < 1, \|h_i(x)\| = O(x/(log x)**2), g polynomially bounded => T(x) = Theta(x**p*(1 + integral(1..x) g(u)/u**(p+1) du)) where sum a_i*b_i**p = 1` |
| 688 | `80273ee0` | `Rule` | `Akra-Bazzi Special Case` | `T(n) = a*T(n/b) + n**c gives p = log_b(a) and recovers the Master Theorem (T = Theta(n**p) if c < p, Theta(n**p*log n) if c = p, Theta(n**c) if c > p)` |
| 689 | `32798d3e` | `Rule` | `Recursion Tree Sum` | `T(n) = sum_(k=0..log_b n) a**k*f(n/b**k) + Theta(n**(log_b a)) (leaves)` |
| 690 | `5a9a377a` | `Rule` | `Unrolling (Iteration) Method` | `expand the recurrence repeatedly and sum the series; for T(n) = T(n-1) + f(n) get T(n) = T(0) + sum f(k)` |
| 691 | `877c11d1` | `Rule` | `Substitution Method` | `guess T(n) = O(g(n)) and prove by induction with a strengthened hypothesis (subtract a lower-order term) when the naive hypothesis fails` |
| 692 | `0bfb4399` | `Rule` | `Change of Variables` | `T(2**m) = S(m) converts T(n) = 2*T(sqrt n) + log n to S(m) = 2*S(m/2) + m giving T(n) = Theta(log n*log log n)` |
| 693 | `d74c1a2a` | `Rule` | `Linear Decrease Recurrence` | `T(n) = T(n - 1) + f(n) => T(n) = Theta(sum f(k)); T(n) = a*T(n - 1) + f(n) with a > 1 => T(n) = Theta(a**n)` |
| 694 | `9e5a4915` | `Rule` | `Fibonacci-Type Recurrence in Algorithms` | `T(n) = T(n-1) + T(n-2) + c grows as phi**n (naive Fibonacci recursion makes 2*F_(n+1) - 1 calls)` |
| 695 | `81251b68` | `Rule` | `Master Theorem for Subtractive Recurrence` | `T(n) = a*T(n - b) + f(n) with f = Theta(n**d): a < 1 => Theta(n**d), a = 1 => Theta(n**(d+1)), a > 1 => Theta(n**d*a**(n/b))` |
| 696 | `72a44a30` | `Rule` | `Recurrences with Floors and Ceilings` | `T(n) = T(floor(n/2)) + T(ceil(n/2)) + n has the same order Theta(n*log n); exact solution sum_(k) ... = n*ceil(log2 n) + n - 2**ceil(log2 n) (merge sort comparisons bound)` |
| 697 | `d9b4db35` | `Rule` | `Randomised Recurrence (Quicksort)` | `C_n = n + 1 + (2/n)*sum_(k=0..n-1) C_k, C_0 = 0 => C_n = 2(n + 1)*H_n - 2n ~ 2n*ln n - 0.846n` |
| 698 | `87f48433` | `Rule` | `Median-of-Medians Recurrence` | `T(n) <= T(n/5) + T(7n/10) + c*n gives T(n) = O(n) since 1/5 + 7/10 < 1 (Akra-Bazzi p < 1)` |
| 699 | `d739d6af` | `Rule` | `Karatsuba Recurrence` | `T(n) = 3*T(n/2) + O(n) => T(n) = Theta(n**(log2 3)) = Theta(n**1.585)` |
| 700 | `71e64324` | `Rule` | `Strassen Recurrence` | `T(n) = 7*T(n/2) + O(n**2) => T(n) = Theta(n**(log2 7)) = Theta(n**2.807)` |
| 701 | `5ae78988` | `Rule` | `Schonhage-Strassen / FFT Recurrence` | `T(n) = 2*T(n/2) + Theta(n) => T(n) = Theta(n*log n)` |
| 702 | `7b364eb5` | `Rule` | `Cache-Oblivious and Parallel Recurrences` | `work W(n) = a*W(n/b) + f(n) and span S(n) = S(n/b) + g(n) analysed separately; parallelism W/S` |


#### P09.C02 Fixed Points, Stability, and Iteration Rules  (leaves 703..742, 40 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 703 | `701079b0` | `Rule` | `Fixed Point Definition` | `x* with g(x*) = x*; the sequence x_(n+1) = g(x_n) converging (g continuous) has limit a fixed point` |
| 704 | `5bde6635` | `Rule` | `Stability of a Fixed Point (Scalar Map)` | `g'(x*) with \|g'(x*)\| < 1 => attracting (locally asymptotically stable); \|g'(x*)\| > 1 => repelling; \|g'(x*)\| = 1 inconclusive (second-order test)` |
| 705 | `933431e1` | `Rule` | `Neutral Fixed Point Cases` | `g'(x*) = 1 and g''(x*) != 0 => semi-stable (attracting on one side); g'(x*) = -1 with Schwarzian derivative S g(x*) < 0 => attracting, > 0 => repelling` |
| 706 | `e3068841` | `Rule` | `Cobweb Analysis` | `staircase between y = g(x) and y = x; monotone convergence for 0 < g' < 1, spiral for -1 < g' < 0, divergence for \|g'\| > 1` |
| 707 | `b2f3dbe7` | `Rule` | `Periodic Orbit Stability` | `an n-cycle {x_1, ..., x_n} has multiplier lambda = product g'(x_i); attracting iff \|lambda\| < 1` |
| 708 | `d760bb5c` | `Rule` | `Sharkovsky's Theorem: continuous g: R` | `R with a point of period 3 has points of every period; order 3 > 5 > 7 > ... > 2*3 > 2*5 > ... > 2**2*3 > ... > 2**3 > 2**2 > 2 > 1` |
| 709 | `b4d1de4b` | `Rule` | `Li-Yorke Theorem` | `period three implies chaos (uncountable scrambled set)` |
| 710 | `9b83f5ff` | `Rule` | `Period-Doubling Cascade: as the parameter r increases, a stable period 2**k orbit loses stability at r_k with (r_k - r_(k-1))/(r_(k+1) - r_k)` | `delta = 4.669201609... (Feigenbaum constant, universal for unimodal maps with quadratic maximum)` |
| 711 | `83a72451` | `Rule` | `Feigenbaum Constants` | `delta = 4.66920160910299..., alpha = 2.50290787509589... (scaling of the width of the bifurcation fork), universal across smooth unimodal maps` |
| 712 | `4c11d0f0` | `Rule` | `Lyapunov Exponent of an Orbit` | `lambda = lim_(n->inf) (1/n)*sum_(k=0..n-1) ln\|g'(x_k)\|; lambda > 0 indicates sensitive dependence on initial conditions (chaos); lambda < 0 stable periodic behaviour` |
| 713 | `962c18c6` | `Rule` | `Invariant Density (Ergodic Theory)` | `the logistic map at r = 4 has invariant density 1/(pi*sqrt(x*(1 - x))) with Lyapunov exponent ln 2` |
| 714 | `8690e84d` | `Rule` | `Banach Fixed-Point Rate` | `x_(n+1) = g(x_n) with Lipschitz constant q < 1 converges with \|x_n - x*\| <= q**n*\|x_0 - x*\|` |
| 715 | `455e67a9` | `Rule` | `Newton Iteration` | `x_(n+1) = x_n - f(x_n)/f'(x_n); simple root => e_(n+1) ~ (f''(x*)/(2f'(x*)))*e_n**2 (quadratic); root of multiplicity m => linear with ratio (m - 1)/m; modified Newton x_n - m*f/f' restores quadratic convergence` |
| 716 | `6b00bf8b` | `Rule` | `Newton Basin of Attraction` | `for f(z) = z**n - 1 the Newton map has n basins with a fractal Julia boundary (Cayley's problem)` |
| 717 | `e42188d3` | `Rule` | `Halley's Method` | `x_(n+1) = x_n - 2*f*f'/(2*f'**2 - f*f''), cubic convergence; Householder methods of order d + 1 use d derivatives` |
| 718 | `d8aa8772` | `Rule` | `Secant Method` | `x_(n+1) = x_n - f(x_n)*(x_n - x_(n-1))/(f(x_n) - f(x_(n-1))); order (1 + sqrt(5))/2 = 1.618...` |
| 719 | `c6911ba3` | `Rule` | `Steffensen's Method` | `x_(n+1) = x_n - f(x_n)**2/(f(x_n + f(x_n)) - f(x_n)), derivative-free quadratic convergence (Aitken applied to fixed-point iteration)` |
| 720 | `aa9b3923` | `Rule` | `Bisection` | `interval halving, x_n within (b - a)/2**n of a root; one bit of accuracy per step; linear convergence ratio 1/2` |
| 721 | `c724adf3` | `Rule` | `Regula Falsi and Illinois Method` | `false position converges linearly (one endpoint can stall); Illinois halves the stagnant function value restoring superlinear order about 1.442` |
| 722 | `683b1d05` | `Rule` | `Brent's Method` | `combines bisection, secant and inverse quadratic interpolation with guaranteed convergence` |
| 723 | `32fd93e4` | `Rule` | `Babylonian (Heron) Square Root` | `x_(n+1) = (x_n + a/x_n)/2 converges quadratically to sqrt(a): e_(n+1) = e_n**2/(2*x_n), monotone decreasing from n = 1` |
| 724 | `1ff099f1` | `Rule` | `Newton for Reciprocal` | `x_(n+1) = x_n*(2 - a*x_n) => 1 - a*x_(n+1) = (1 - a*x_n)**2 (quadratic, division-free)` |
| 725 | `6ee3f2b0` | `Rule` | `Newton for Inverse Square Root` | `x_(n+1) = x_n*(3 - a*x_n**2)/2 => converges to 1/sqrt(a) for 0 < x_0 < sqrt(3/a)` |
| 726 | `4ac84838` | `Rule` | `Arithmetic-Geometric Mean Iteration: a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n) => a_n, b_n` | `M(a_0, b_0); a_n - b_n decreases quadratically; M(1, sqrt(2)) = 1.19814023473... (Gauss constant 1/M(1, sqrt 2) = 0.8346268...)` |
| 727 | `8e217e6c` | `Rule` | `Gauss AGM and Elliptic Integral` | `1/M(a, b) = (2/pi)*integral(0..pi/2) dtheta/sqrt(a**2*cos**2(theta) + b**2*sin**2(theta)); K(k) = pi/(2*M(1, sqrt(1 - k**2)))` |
| 728 | `d3a26528` | `Rule` | `Brent-Salamin / Gauss-Legendre Algorithm for pi` | `a_0 = 1, b_0 = 1/sqrt(2), t_0 = 1/4, p_0 = 1; a_(n+1) = (a_n + b_n)/2, b_(n+1) = sqrt(a_n*b_n), t_(n+1) = t_n - p_n*(a_n - a_(n+1))**2, p_(n+1) = 2*p_n; pi ~ (a_(n+1) + b_(n+1))**2/(4*t_(n+1)); digits double each step` |
| 729 | `35e18462` | `Rule` | `Continued Fraction Convergents` | `p_n = a_n*p_(n-1) + p_(n-2), q_n = a_n*q_(n-1) + q_(n-2), p_(-1) = 1, q_(-1) = 0, p_0 = a_0, q_0 = 1; p_n*q_(n-1) - p_(n-1)*q_n = (-1)**(n-1)` |
| 730 | `c9281f23` | `Rule` | `Continued Fraction Approximation Bound` | `\|x - p_n/q_n\| < 1/(q_n*q_(n+1)) < 1/q_n**2; convergents are best rational approximations of the second kind; \|x - p_n/q_n\| > 1/(q_n*(q_(n+1) + q_n))` |
| 731 | `62177447` | `Rule` | `Lagrange Theorem on Continued Fractions` | `the continued fraction of x is eventually periodic iff x is a quadratic irrational; sqrt(d) has a purely periodic tail with palindromic period` |
| 732 | `15643044` | `Rule` | `Pell Equation Solutions via Convergents` | `the smallest solution of x**2 - d*y**2 = 1 is the convergent p_k/q_k of sqrt(d) at the end of the first period (k = period length - 1 if even, 2*period - 1 if odd)` |
| 733 | `1e4f8896` | `Rule` | `Hurwitz Theorem` | `for irrational x infinitely many p/q satisfy \|x - p/q\| < 1/(sqrt(5)*q**2), and sqrt(5) is best possible (golden ratio is hardest to approximate)` |
| 734 | `2efd0d8b` | `Rule` | `Khinchin-Levy Theorems: for almost every x the geometric mean of the partial quotients converges to Khinchin's constant K = 2.6854520010...; q_n**(1/n)` | `e**(pi**2/(12*ln 2)) = 3.2758... (Levy constant)` |
| 735 | `20035b1d` | `Rule` | `Gauss-Kuzmin Distribution` | `for almost every x the partial quotient a_n has asymptotic frequency P(a = k) = -log2(1 - 1/(k + 1)**2)` |
| 736 | `9b5bfb79` | `Rule` | `Chaos in the Doubling Map` | `x_(n+1) = 2*x_n mod 1 has Lyapunov exponent ln 2, periodic points dense, binary expansion shift` |
| 737 | `975df8df` | `Rule` | `Rotation Map` | `x_(n+1) = x_n + alpha mod 1 is periodic for rational alpha and equidistributed (Weyl) for irrational alpha` |
| 738 | `012c9eb9` | `Rule` | `Mandelbrot Orbit` | `z_(n+1) = z_n**2 + c, z_0 = 0; c is in the Mandelbrot set iff the orbit stays bounded iff \|z_n\| <= 2 for all n; escape radius 2` |
| 739 | `71a202e8` | `Rule` | `Julia Set Escape Criterion` | `for z_(n+1) = z_n**2 + c escape iff \|z_n\| > max(2, \|c\|) at some step` |
| 740 | `d59acc76` | `Rule` | `Collatz-Type Maps and Cycles: n` | `n/2 or 3n + 1 has the trivial cycle 4, 2, 1; all tested n < 2**68 reach it (no proof)` |
| 741 | `353f64dc` | `Rule` | `Quadratic Map Conjugacy: x` | `x**2 + c is conjugate to the logistic map r*x*(1 - x) with c = r/2*(1 - r/2)` |
| 742 | `0bb8cb88` | `Rule` | `Henon Map Iteration: (x, y)` | `(1 - a*x**2 + y, b*x) with a = 1.4, b = 0.3 has a strange attractor of fractal dimension about 1.26` |


#### P09.C03 Divide-and-Conquer and Iteration Examples Table  (leaves 743..768, 26 leaves)

| ord | key | kind | expression | solution / limit / order |
|---:|:---|:---|:---|:---|
| | | | **Divide-and-conquer recurrences** | |
| 743 | `49f8f395` | `Row` | `T(n) = T(n/2) + 1` | `Theta(log n) (binary search)` |
| 744 | `7af940b8` | `Row` | `T(n) = T(n/2) + n` | `Theta(n)` |
| 745 | `fe2951ad` | `Row` | `T(n) = 2*T(n/2) + 1` | `Theta(n)` |
| 746 | `1f2985a0` | `Row` | `T(n) = 2*T(n/2) + n` | `Theta(n*log n) (merge sort, FFT)` |
| 747 | `251d3fca` | `Row` | `T(n) = 2*T(n/2) + n**2` | `Theta(n**2)` |
| 748 | `fb71750e` | `Row` | `T(n) = 2*T(n/2) + n*log n` | `Theta(n*(log n)**2)` |
| 749 | `2021f575` | `Row` | `T(n) = 2*T(n/2) + n/log n` | `Theta(n*log log n) (gap case)` |
| 750 | `ed1a77cd` | `Row` | `T(n) = 3*T(n/2) + n` | `Theta(n**(log2 3)) (Karatsuba)` |
| 751 | `26d8412e` | `Row` | `T(n) = 4*T(n/2) + n` | `Theta(n**2)` |
| 752 | `e2a95ce0` | `Row` | `T(n) = 4*T(n/2) + n**2` | `Theta(n**2*log n)` |
| 753 | `7566c599` | `Row` | `T(n) = 7*T(n/2) + n**2` | `Theta(n**(log2 7)) (Strassen)` |
| 754 | `8939c49c` | `Row` | `T(n) = 8*T(n/2) + n**2` | `Theta(n**3) (naive recursive matrix multiplication)` |
| 755 | `81bc2fc7` | `Row` | `T(n) = T(n/3) + T(2n/3) + n` | `Theta(n*log n) (Akra-Bazzi, p = 1)` |
| 756 | `73951a18` | `Row` | `T(n) = T(n/5) + T(7n/10) + n` | `Theta(n) (median of medians, p < 1)` |
| 757 | `d6ae80fd` | `Row` | `T(n) = T(sqrt(n)) + 1` | `Theta(log log n)` |
| 758 | `9f6fba16` | `Row` | `T(n) = 2*T(sqrt(n)) + log n` | `Theta(log n*log log n)` |
| 759 | `2796fbfd` | `Row` | `T(n) = T(n - 1) + n` | `Theta(n**2) (n*(n + 1)/2 for T(0) = 0)` |
| 760 | `40054539` | `Row` | `T(n) = T(n - 1) + 1/n` | `H_n = ln n + gamma_E + o(1)` |
| 761 | `b26b4ae8` | `Row` | `T(n) = 2*T(n - 1) + 1` | `2**n - 1 (Tower of Hanoi)` |
| 762 | `0ca37641` | `Row` | `T(n) = T(n - 1) + T(n - 2)` | `Theta(phi**n) (naive Fibonacci)` |
| 763 | `da2fd631` | `Row` | `T(n) = sum_(k=0..n-1) T(k) + 1, T(0) = 1` | `2**n` |
| 764 | `ad30ecd1` | `Row` | `T(n) = (2/n)*sum_(k=0..n-1) T(k) + n` | `2*n*ln n + O(n) (quicksort average)` |
| 765 | `e2e278aa` | `Row` | `C_n = n + 1 + (2/n)*sum_(k=0..n-1) C_k, C_0 = 0` | `C_n = 2*(n + 1)*H_n - 2*n ~ 2*n*ln n - 0.846*n (quicksort average comparisons)` |
| 766 | `602ac12f` | `Row` | `T(n) = T(floor(n/2)) + T(ceil(n/2)) + n - 1, T(1) = 0` | `n*ceil(log2 n) - 2**ceil(log2 n) + 1 (merge sort comparisons, worst case)` |
| 767 | `9d857f52` | `Row` | `T(n) = T(floor(n/2)) + 1, T(1) = 1` | `floor(log2 n) + 1 (number of bits of n)` |
| 768 | `0777c4a7` | `Row` | `J(2n) = 2*J(n) - 1, J(2n + 1) = 2*J(n) + 1, J(1) = 1` | `J(n) = 2*(n - 2**floor(log2 n)) + 1 (Josephus)` |


### Part P10 — SEQUENCE TRANSFORMATIONS AND CONVERGENCE ACCELERATION  (leaves 769..818)


#### P10.C01 Sequence Transformation and Acceleration Rules  (leaves 769..807, 39 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 769 | `e2a5c0ab` | `Rule` | `Sequence Transformation: a map T: (s_n)` | `(t_n); regular if lim s_n = L implies lim t_n = L; accelerates (s_n) if (t_n - L)/(s_n - L) -> 0` |
| 770 | `196e4d92` | `Rule` | `Aitken Delta-Squared Process` | `t_n = s_n - (s_(n+1) - s_n)**2/(s_(n+2) - 2*s_(n+1) + s_n) = (s_n*s_(n+2) - s_(n+1)**2)/(s_(n+2) - 2*s_(n+1) + s_n)` |
| 771 | `94e068b7` | `Rule` | `Aitken Exactness` | `A(s)_n = L for all n if s_n = L + c*r**n (r != 1, c != 0): the process annihilates one geometric error term` |
| 772 | `695c01c1` | `Rule` | `Aitken Acceleration Theorem: s_n` | `L linearly with (s_(n+1) - L)/(s_n - L) -> r, \|r\| < 1 => the Aitken sequence t_n -> L and (t_n - L)/(s_n - L) -> 0` |
| 773 | `a1e71d40` | `Rule` | `Aitken Failure Cases: Aitken does not accelerate logarithmically convergent sequences (ratio` | `1) in general and can be unstable when the denominator is small` |
| 774 | `037a54ca` | `Rule` | `Steffensen's Method (Acceleration Form): apply Aitken within the fixed-point iteration x_(n+1) = g(x_n): x` | `x - (g(x) - x)**2/(g(g(x)) - 2*g(x) + x); quadratic convergence for simple fixed points` |
| 775 | `26911bca` | `Rule` | `Shanks Transformation` | `e_k(s_n) = det[[s_n, ..., s_(n+k)], [Delta s_n, ..., Delta s_(n+k)], ..., [Delta s_(n+k-1), ..., Delta s_(n+2k-1)]]/det[[Delta**2 s_n, ..., Delta**2 s_(n+k-1)], ..., [Delta**2 s_(n+k-1), ..., Delta**2 s_(n+2k-2)]]; e_1 = Aitken` |
| 776 | `426f2335` | `Rule` | `Shanks Exactness` | `e_k(s_n) = L exactly if s_n = L + sum_(i=1..k) c_i*r_i**n (distinct r_i != 1): e_k annihilates k exponential terms` |
| 777 | `5b690984` | `Rule` | `Wynn's Epsilon Algorithm` | `epsilon_(-1)**(n) = 0, epsilon_0**(n) = s_n, epsilon_(k+1)**(n) = epsilon_(k-1)**(n+1) + 1/(epsilon_k**(n+1) - epsilon_k**(n)); then epsilon_(2k)**(n) = e_k(s_n) (Shanks) and odd columns are auxiliary` |
| 778 | `d996d616` | `Rule` | `Wynn Epsilon Singular Rule` | `when two entries coincide the division is singular; use the singular-rule modification or skip the column` |
| 779 | `3f3f54f1` | `Rule` | `Pade Connection` | `epsilon_(2k)**(n) is the [n + k / k] Pade approximant value of the series evaluated at the point whose partial sums are s_n` |
| 780 | `4e7c4932` | `Rule` | `Richardson Extrapolation` | `if A(h) = A + a_1*h**p_1 + a_2*h**p_2 + ... (p_1 < p_2) then (2**(p_1)*A(h/2) - A(h))/(2**(p_1) - 1) = A + O(h**(p_2)); iterating removes successive powers` |
| 781 | `2c3a1bbf` | `Rule` | `Richardson for Sequences with Power Errors` | `s_n = L + c/n + O(1/n**2) => 2*s_(2n) - s_n = L + O(1/n**2); s_n = L + c/n**p + ... => (2**p*s_(2n) - s_n)/(2**p - 1)` |
| 782 | `2fa920d7` | `Rule` | `Romberg Integration` | `T_(k,0) = trapezoid with 2**k panels, T_(k,m) = (4**m*T_(k,m-1) - T_(k-1,m-1))/(4**m - 1); T_(k,m) has error O(h**(2m+2)); exact for polynomials up to degree 2m + 1` |
| 783 | `e2a3c2b5` | `Rule` | `Bulirsch-Stoer` | `Richardson extrapolation in h**2 of the modified midpoint rule for ODEs with rational extrapolation` |
| 784 | `2dc5f57f` | `Rule` | `Euler-Maclaurin Basis of Richardson` | `the trapezoid error has an expansion in even powers of h, justifying Romberg` |
| 785 | `9bd4e9ba` | `Rule` | `Euler Transform` | `sum_(n>=0) (-1)**n*a_n = sum_(n>=0) (-1)**n*Delta**n a_0/2**(n+1), Delta**n a_0 = sum_(k) (-1)**(n-k)*C(n,k)*a_k; accelerates alternating series with smooth a_n` |
| 786 | `f1e4f051` | `Rule` | `Van Wijngaarden Transformation` | `partial averaging of consecutive partial sums repeatedly (Euler transform on partial sums) for alternating series` |
| 787 | `18451405` | `Rule` | `Cohen-Villegas-Zagier Acceleration` | `for alternating sum (-1)**k*a_k with a_k = integral x**k dmu, the algorithm d = (3 + sqrt 8)**n, ... gives error O((3 + sqrt 8)**(-n)) = O(5.83**(-n)) with n terms` |
| 788 | `847fe34f` | `Rule` | `Kummer's Transformation` | `replace sum a_n by sum (a_n - lambda*b_n) + lambda*sum b_n with b_n ~ a_n/lambda and sum b_n known (e.g. telescoping), improving the decay of the terms` |
| 789 | `3d8d164f` | `Rule` | `Levin Transformations` | `t, u and v transforms L_k^(n)(beta, s, omega) = sum_(j) (-1)**j*C(k,j)*((beta + n + j)/(beta + n + k))**(k-1)*s_(n+j)/omega_(n+j) / sum_(j) (-1)**j*C(k,j)*((beta + n + j)/(beta + n + k))**(k-1)/omega_(n+j); t: omega_n = a_n, u: omega_n = (beta + n)*a_n, v: omega_n = a_n*a_(n+1)/(a_n - a_(n+1))` |
| 790 | `5610aca6` | `Rule` | `Levin-Type Model Sequence` | `s_n = L + omega_n*(c_0 + c_1/(n + beta) + ... + c_(k-1)/(n + beta)**(k-1)) is annihilated exactly by L_k^(n)` |
| 791 | `c9911acd` | `Rule` | `Brezinski theta and Iterated Aitken` | `theta-algorithm theta_(2k+1)**(n) = theta_(2k-1)**(n+1) + 1/Delta theta_(2k)**(n), theta_(2k+2)**(n) = theta_(2k)**(n+1) + (Delta theta_(2k)**(n+1)*Delta theta_(2k+1)**(n+1))/Delta**2 theta_(2k+1)**(n); good for logarithmic convergence` |
| 792 | `8623c59e` | `Rule` | `Rho Algorithm (Wynn)` | `rho_(-1)**(n) = 0, rho_0**(n) = s_n, rho_(k+1)**(n) = rho_(k-1)**(n+1) + (k + 1)/(rho_k**(n+1) - rho_k**(n)); accelerates logarithmically convergent sequences with s_n = L + sum c_j/n**j` |
| 793 | `c38950fc` | `Rule` | `Cesaro Means` | `(C,1) sigma_n = (s_0 + ... + s_n)/(n + 1); (C,k) iterates; regular; Cesaro summability implies Abel summability with the same value` |
| 794 | `3a49f093` | `Rule` | `Holder Means` | `H_1 = Cesaro; H_k = k-fold iterated arithmetic mean; (H,k) summability is equivalent to (C,k) summability` |
| 795 | `c9433b97` | `Rule` | `Abel Summation Method` | `A(sum a_n) = lim_(x->1-) sum a_n*x**n when it exists; regular; stronger than all Cesaro methods` |
| 796 | `e3c8c2ec` | `Rule` | `Borel Summation` | `B(sum a_n) = lim_(t->inf) e**(-t)*sum s_n*t**n/n! (exponential means of partial sums) or integral(0..inf) e**(-t)*sum a_n*t**n/n! dt` |
| 797 | `cc504551` | `Rule` | `Euler (E, q) Means` | `t_n = (1 + q)**(-n)*sum_(k=0..n) C(n,k)*q**(n-k)*s_k; regular; Euler (E,1) mean averages binomially` |
| 798 | `e6f4a110` | `Rule` | `Silverman-Toeplitz Regularity: a triangular matrix method (t_(nk)) is regular iff sup_n sum_k \|t_(nk)\| < inf, t_(nk)` | `0 for each k, sum_k t_(nk) -> 1` |
| 799 | `43da856a` | `Rule` | `Tauberian Theorems: conditions on the terms (a_n = O(1/n), a_n >= 0 with slow variation, n*a_n` | `0) under which summability by a regular method implies convergence; Hardy-Littlewood: Abel summable with a_n = O(1/n) => convergent` |
| 800 | `7e85d524` | `Rule` | `Lacunary Series and Hardy` | `a_n = 0 except for n = n_k with n_(k+1)/n_k > q > 1 => Abel summable implies convergent (Hardy-Littlewood gap theorem)` |
| 801 | `20f75511` | `Rule` | `Pade Approximants as Transformations` | `the [n/m] Pade approximant of f(x) = sum a_k x**k matches the first n + m + 1 coefficients; epsilon algorithm computes the staircase sequence; Stieltjes series have convergent Pade sequences` |
| 802 | `74205f39` | `Rule` | `Continued-Fraction Acceleration` | `the even part of a continued fraction K(a_n/b_n) corresponds to the Euler-type contraction of the convergents; Stern-Stolz and Pringsheim theorems control convergence` |
| 803 | `c9d7fc6b` | `Rule` | `Anderson Acceleration` | `for fixed-point iterations x_(k+1) = g(x_k) form x_(k+1) = sum_i alpha_i*g(x_(k-m+i)) with alpha minimising the combined residual \|sum alpha_i*(g(x_i) - x_i)\|, sum alpha_i = 1; equivalent to a multi-secant quasi-Newton method and related to GMRES for linear g` |
| 804 | `ff07f5b2` | `Rule` | `Nesterov Acceleration of Gradient Descent` | `x_(k+1) = y_k - (1/L)*grad f(y_k), y_(k+1) = x_(k+1) + (k/(k + 3))*(x_(k+1) - x_k), y_0 = x_0; f(x_k) - f* = O(L*\|x_0 - x*\|**2/k**2) for convex L-smooth f (optimal among first-order methods); for mu-strongly convex f with constant momentum (sqrt(L) - sqrt(mu))/(sqrt(L) + sqrt(mu)) the rate is (1 - sqrt(mu/L))**k` |
| 805 | `56ef7f99` | `Rule` | `Chebyshev Semi-Iterative Method` | `the polynomial acceleration x_k = p_k(A)*x_0 with p_k = T_k((b + a - 2t)/(b - a))/T_k((b + a)/(b - a)) minimises the worst residual over spectrum [a, b]; rate ((sqrt(kappa) - 1)/(sqrt(kappa) + 1))**k` |
| 806 | `9bf3dbea` | `Rule` | `Dekker-Type Convergence Acceleration for Sums` | `sum_(k=1..n) a_k with a_k ~ c/k**2: s_n = L - c/n + O(1/n**2); correct by adding c/n (or the Euler-Maclaurin tail integral(n..inf) a(x) dx)` |
| 807 | `80e4651b` | `Rule` | `Euler-Maclaurin Tail Estimate` | `sum_(k>n) f(k) = integral(n..inf) f - f(n)/2 - sum_(j>=1) B_(2j)*f^(2j-1)(n)/(2j)! (asymptotic)` |


#### P10.C02 Convergence Acceleration Examples Table  (leaves 808..818, 11 leaves)

| ord | key | kind | expression | result |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 808 | `9ab4b5f3` | `Row` | `Leibniz series pi/4 = sum (-1)**k/(2k + 1): partial sums s_0..s_11` | `s_11 = 0.7646006915 (error 2.1e-02); Aitken delta-squared A(s) at n = 9: 0.7853516796 (error 4.6e-05); twice-iterated Aitken at n = 7: 0.7853977157 (error 4.5e-07)` |
| 809 | `c6eb1589` | `Row` | `Wynn epsilon algorithm on the same partial sums s_0..s_11` | `epsilon_8 (Shanks e_4 transform of s_3..s_11) = 0.7853981601 (error 3.3e-09) versus unaccelerated error 2.1e-02` |
| 810 | `de4aaa62` | `Row` | `Alternating harmonic series ln(2) = sum (-1)**k/(k + 1): s_0..s_11` | `s_11 = 0.6532106782 (error 4.0e-02); Aitken at n = 9: 0.6930657507 (error 8.1e-05)` |
| 811 | `7bb04eae` | `Row` | `Euler transform of ln(2) = sum (-1)**n/(n + 1) = sum (-1)**n*Delta**n a_0/2**(n+1)` | `with a_n = 1/(n + 1): Delta**n a_0 = (-1)**n/(n + 1), so the transformed series is sum 1/((n + 1)*2**(n+1)) = ln 2; 15 terms give 0.6931453746 (error 1.8e-06)` |
| 812 | `1d1af9c7` | `Row` | `Fixed-point iteration x_(n+1) = cos(x_n), x_0 = 1 (limit 0.7390851332)` | `x_8 = 0.7504177618 (error 1.1e-02); Aitken at n = 6: 0.7389922430 (error 9.3e-05); Steffensen (Aitken applied inside the iteration) from x_0 = 1 reaches machine precision within 5 steps` |
| 813 | `c45df033` | `Row` | `Richardson extrapolation for sum_(k<=n) 1/k**2 (error ~ 1/n - 1/(2n**2) + ...): R(n) = 2*s_(2n) - s_n` | `R(10) = 1.64255876, R(20) = 1.64432468, R(40) = 1.64477977 vs pi**2/6 = 1.64493407; error O(1/n**2)` |
| 814 | `b54e44d9` | `Row` | `Romberg integration of integral(0..1) e**x dx = e - 1 (trapezoid T_k with 2**k panels, k = 0..4, then Richardson columns)` | `T_4 = 1.7188411286 (error 5.6e-04); R(4,4) = 1.718281828459 (error 3.3e-14)` |
| 815 | `09a4f4e5` | `Row` | `s_n = 2*(1 - 2**(-n)) (partial sums of a geometric series)` | `Aitken is exact: A(s)_n = 2 for every n (Shanks e_1 annihilates one exponential term)` |
| 816 | `827661df` | `Row` | `s_n = 1 + 2**(-n) + 4**(-n)` | `Shanks e_2 (epsilon_4) is exact: e_2(s_n) = 1 for every n; in general e_k annihilates k exponential terms` |
| 817 | `e2239327` | `Row` | `Cesaro (C,1) mean of s_n = 1 - 1 + 1 - ... (Grandi), partial sums 1, 0, 1, 0, ...` | `(s_0 + ... + s_n)/(n + 1) -> 1/2; Abel sum lim_(x->1-) 1/(1 + x) = 1/2` |
| 818 | `196f1c15` | `Row` | `Levin u-transform of partial sums s_n (a_n the n-th term, remainder estimate omega_n = (n + 1)*a_n)` | `L_k^(n) = sum_(j=0..k) w_j*s_(n+j) / sum_(j=0..k) w_j with w_j = (-1)**j*C(k,j)*((n + j + 1)/(n + k + 1))**(k-1)/((n + j + 1)*a_(n+j)); effective for logarithmically convergent series: for zeta(2) = sum 1/m**2 with n = 0, k = 10 (11 partial sums) the error is about 3e-10` |


### Part P11 — DIFFERENCE CALCULUS ON SEQUENCES  (leaves 819..870)


#### P11.C01 Difference Calculus Rules  (leaves 819..844, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 819 | `a679b024` | `Rule` | `Difference Operators on Sequences` | `Delta a_n = a_(n+1) - a_n (forward), nabla a_n = a_n - a_(n-1) (backward), E a_n = a_(n+1) (shift), delta a_n = a_(n+1/2) - a_(n-1/2) (central), mu a_n = (a_(n+1/2) + a_(n-1/2))/2 (average)` |
| 820 | `d5d8ac33` | `Rule` | `Operator Identities` | `E = 1 + Delta = (1 - nabla)**(-1); Delta = E*nabla; delta = E**(1/2) - E**(-1/2); Delta**n = (E - 1)**n = sum_(k) (-1)**(n-k)*C(n,k)*E**k` |
| 821 | `13e7d7f9` | `Rule` | `Linearity of Delta` | `Delta(c*a + d*b) = c*Delta a + d*Delta b; Delta commutes with E and with itself; Delta is a bounded operator on l**inf with norm 2` |
| 822 | `deea9dd4` | `Rule` | `Characterisation of Polynomial Sequences` | `a_n is a polynomial of degree d in n iff Delta**(d+1) a = 0 and Delta**d a != 0; then Delta**d a_n = d!*(leading coefficient)` |
| 823 | `53ae5694` | `Rule` | `Newton Series Expansion` | `a_n = sum_(k>=0) C(n, k)*Delta**k a_0 (finite sum for polynomial sequences; formal otherwise); the coefficients Delta**k a_0 are the binomial transform of a` |
| 824 | `56c57a18` | `Rule` | `Binomial Transform` | `b_n = sum_(k) C(n,k)*a_k, a_n = sum_(k) (-1)**(n-k)*C(n,k)*b_k; EGF B(x) = e**x*A(x); OGF B(x) = A(x/(1 - x))/(1 - x)` |
| 825 | `c80cb00f` | `Rule` | `Stirling Transform` | `b_n = sum_(k) S(n,k)*a_k with S the Stirling numbers of the second kind (EGF B(x) = A(e**x - 1)); inverse uses signed Stirling numbers of the first kind` |
| 826 | `9d107b0b` | `Rule` | `Difference Equation Order and Solutions` | `a linear difference equation of order k has a k-dimensional solution space; the homogeneous equation sum_(i) p_i(n)*E**i a_n = 0 with p_0, p_k nonvanishing has solutions determined by k initial values` |
| 827 | `bc6a2bbc` | `Rule` | `Casoratian (Discrete Wronskian)` | `C(n) = det[y_j(n + i - 1)]_(i,j=1..k); solutions y_1, ..., y_k are linearly independent iff C(0) != 0; C(n + 1) = (-1)**k*p_0(n)/p_k(n)*C(n)` |
| 828 | `b964b601` | `Rule` | `Variation of Parameters (Discrete)` | `particular solution of a_(n+1) = p(n)*a_n + g(n) is a_n = P(n)*(a_0 + sum_(k<n) g(k)/P(k + 1)) with P(n) = product_(j<n) p(j)` |
| 829 | `cbf66b98` | `Rule` | `First-Order Linear Difference Equation` | `a_(n+1) = p*a_n + q has solution a_n = p**n*(a_0 - q/(1 - p)) + q/(1 - p) (p != 1) and a_n = a_0 + n*q (p = 1)` |
| 830 | `ee759e18` | `Rule` | `Abel's Transformation` | `sum_(k=m..n) a_k*Delta b_k = a_(n+1)*b_(n+1) - a_m*b_m - sum_(k=m..n) b_(k+1)*Delta a_k; summation by parts for series tests (Dirichlet, Abel)` |
| 831 | `4d92674a` | `Rule` | `Summability by the Antidifference` | `sum f(k) is Gosper-summable if there is a hypergeometric antidifference; Gosper's algorithm decides this: t_(k+1)/t_k = rational function => find polynomial solution of a linear equation` |
| 832 | `9df08e77` | `Rule` | `Zeilberger's Algorithm` | `finds a recurrence in n for definite sums F(n) = sum_k t(n, k) with t hypergeometric in both arguments (creative telescoping)` |
| 833 | `5dff32e8` | `Rule` | `Hypergeometric Term` | `t_(k+1)/t_k is a rational function of k; Delta-closed form sums exist for C(n,k)-type terms only in special cases (Gosper-summable: sum k*k!, sum 1/(k(k+1)); not Gosper-summable: sum C(n,k), sum 1/k)` |
| 834 | `47d4a660` | `Rule` | `Wilf-Zeilberger Pairs` | `F(n+1,k) - F(n,k) = G(n,k+1) - G(n,k) proves identities sum_k F(n,k) = const; example: sum_k C(n,k) = 2**n with F(n,k) = C(n,k)/2**n` |
| 835 | `75076b7c` | `Rule` | `Chebyshev and Orthogonal Difference Equations` | `Hahn, Krawtchouk, Meixner, Charlier polynomials are eigenfunctions of second-order difference operators (discrete classical orthogonal polynomials)` |
| 836 | `5099f5ab` | `Rule` | `Discrete Laplacian` | `(L a)_n = a_(n+1) - 2*a_n + a_(n-1) = Delta nabla a_n; eigenvectors e**(i*n*theta) with eigenvalue -4*sin**2(theta/2); on a cycle Z/NZ the eigenvalues are -4*sin**2(pi*k/N)` |
| 837 | `00a401d2` | `Rule` | `Discrete Heat Equation` | `u_n(t + dt) = u_n + (dt/h**2)*(u_(n+1) - 2*u_n + u_(n-1)) is stable iff dt/h**2 <= 1/2 (von Neumann)` |
| 838 | `41f11e4f` | `Rule` | `Discrete Fourier Transform of a Sequence` | `A_k = sum_(n=0..N-1) a_n*e**(-2*pi*i*n*k/N), a_n = (1/N)*sum_k A_k*e**(2*pi*i*n*k/N); circular convolution <-> product; Delta a corresponds to multiplication by (e**(2*pi*i*k/N) - 1)` |
| 839 | `7bff6230` | `Rule` | `Summation of Series via Differences` | `sum_(n>=0) a_n x**n with Delta**k a eventually zero is rational with denominator (1 - x)**k` |
| 840 | `e05a8dba` | `Rule` | `Mean Value Theorem for Differences` | `a_n = f(n) with f in C**1 => Delta a_n = f'(xi) for some xi in (n, n + 1); Delta**k a_n = f^(k)(xi) for some xi in (n, n + k)` |
| 841 | `be3195f4` | `Rule` | `Gregory-Newton Interpolation Error` | `f(x) - sum_(k<=m) C(s,k)*Delta**k f(x_0) = f^(m+1)(xi)*h**(m+1)*C(s, m + 1) with s = (x - x_0)/h` |
| 842 | `5a3dd149` | `Rule` | `Difference Tables and Error Detection` | `for data equal to a polynomial plus noise the k-th differences amplify noise by up to 2**k; used to locate outliers` |
| 843 | `8dafd300` | `Rule` | `Cardinal Series (Sampling)` | `band-limited f(t) = sum_n f(n*T)*sinc((t - n*T)/T) (Shannon-Whittaker); the sampling sequence determines f uniquely when the bandwidth < 1/(2T)` |
| 844 | `3bfec975` | `Rule` | `Discrete Calculus Analogies` | `Delta <-> d/dx; n^(k) <-> x**k; 2**n <-> e**x; sum <-> integral; summation by parts <-> integration by parts; Newton series <-> Taylor series` |


#### P11.C02 Difference Calculus Identities Table  (leaves 845..870, 26 leaves)

| ord | key | kind | expression | statement (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 845 | `2afc5bd2` | `Row` | `Forward difference operator Delta f(n)` | `Delta f(n) = f(n + 1) - f(n); Delta**k f(n) = sum_(j=0..k) (-1)**(k-j)*C(k,j)*f(n + j)` |
| 846 | `6f433a8f` | `Row` | `Shift, backward and central operators` | `E f(n) = f(n + 1) = (1 + Delta) f(n); nabla f(n) = f(n) - f(n - 1); delta f(n) = f(n + 1/2) - f(n - 1/2); E = e**D (D = d/dx for functions of a real variable); Delta = e**D - 1, so D = ln(1 + Delta) = Delta - Delta**2/2 + Delta**3/3 - ...` |
| 847 | `9838b4d5` | `Row` | `Newton forward-difference formula` | `f(n) = sum_(k=0..n) C(n,k)*Delta**k f(0) (n a nonnegative integer); f(x) = sum_(k>=0) C(x,k)*Delta**k f(0) for polynomial f (finite sum)` |
| 848 | `517c956c` | `Row` | `Falling factorial n^(k) = n*(n - 1)*...*(n - k + 1)` | `Delta n^(k) = k*n^(k-1); n^(0) = 1; n^(k) = k!*C(n,k); x**n = sum_(k) S(n,k)*x^(k) (Stirling numbers of the second kind)` |
| 849 | `89ab014c` | `Row` | `Rising factorial n^[k] = n*(n + 1)*...*(n + k - 1)` | `Delta n^[k] = k*(n + 1)^[k-1]; n^[k] = (n + k - 1)^(k); x^[n] = sum_(k) \|s(n,k)\|*x**k (unsigned Stirling numbers of the first kind)` |
| 850 | `a632d917` | `Row` | `Indefinite sum of falling factorials` | `sum_(n=a..b-1) n^(k) = (b^(k+1) - a^(k+1))/(k + 1) (discrete analogue of integral x**k dx)` |
| 851 | `c3c68c48` | `Row` | `Antidifference of binomial coefficients` | `Delta C(n, k) = C(n, k - 1); sum_(j=0..n-1) C(j, k) = C(n, k + 1) (hockey stick)` |
| 852 | `913231ef` | `Row` | `Difference of an exponential` | `Delta a**n = (a - 1)*a**n; sum_(n=0..N-1) a**n = (a**N - 1)/(a - 1) (a != 1)` |
| 853 | `ef39096f` | `Row` | `Product rule for differences` | `Delta(u*v)(n) = u(n)*Delta v(n) + v(n + 1)*Delta u(n) = u(n + 1)*Delta v(n) + v(n)*Delta u(n)` |
| 854 | `0b978583` | `Row` | `Quotient rule for differences` | `Delta(u/v)(n) = (v(n)*Delta u(n) - u(n)*Delta v(n))/(v(n)*v(n + 1))` |
| 855 | `cd1ef2ac` | `Row` | `Leibniz rule for higher differences` | `Delta**n(u*v)(m) = sum_(k=0..n) C(n,k)*Delta**k u(m)*Delta**(n-k) v(m + k)` |
| 856 | `cf38619c` | `Row` | `Summation by parts (Abel)` | `sum_(n=a..b-1) u(n)*Delta v(n) = u(b)*v(b) - u(a)*v(a) - sum_(n=a..b-1) v(n + 1)*Delta u(n)` |
| 857 | `e5b7a4b6` | `Row` | `Fundamental theorem of finite calculus` | `sum_(n=a..b-1) Delta F(n) = F(b) - F(a); if Delta F = f then F is an antidifference (indefinite sum) of f, unique up to a periodic function of period 1` |
| 858 | `4ec6e319` | `Row` | `Differences of polynomials` | `deg P = d => deg Delta P = d - 1 and Delta**d P = d!*(leading coefficient); Delta**(d+1) P = 0; conversely a sequence with Delta**(d+1) a = 0 is a polynomial of degree <= d in n` |
| 859 | `a632ec60` | `Row` | `Difference of a power n**k` | `Delta n**k = sum_(j=0..k-1) C(k,j)*n**j; Delta n**2 = 2n + 1, Delta n**3 = 3n**2 + 3n + 1` |
| 860 | `fef33cdd` | `Row` | `Difference of factorial, harmonic, and alternating sequences` | `Delta n! = n*n!; Delta H_n = 1/(n + 1); Delta (-1)**n = -2*(-1)**n; Delta 2**n = 2**n; Delta F_n = F_(n-1) (Fibonacci)` |
| 861 | `d6792d41` | `Row` | `Difference of trigonometric sequences` | `Delta sin(a*n + b) = 2*sin(a/2)*cos(a*n + a/2 + b); Delta cos(a*n + b) = -2*sin(a/2)*sin(a*n + a/2 + b)` |
| 862 | `383d9769` | `Row` | `Difference of logarithm and Gamma functions` | `Delta ln n = ln(1 + 1/n); Delta ln Gamma(n) = ln n; Delta psi(n) = 1/n (digamma); sum_(n=1..N-1) ln n = ln((N - 1)!)` |
| 863 | `573e3294` | `Row` | `Euler-Maclaurin summation formula` | `sum_(k=a..b) f(k) = integral(a..b) f(x) dx + (f(a) + f(b))/2 + sum_(j=1..m) B_(2j)/(2j)!*(f^(2j-1)(b) - f^(2j-1)(a)) + R_m, R_m = -integral(a..b) B_(2m)(x - floor(x))/(2m)!*f^(2m)(x) dx (periodic Bernoulli polynomial)` |
| 864 | `32b3b8ed` | `Row` | `Gregory-Newton / Stirling interpolation` | `Newton interpolation through equally spaced nodes x_0 + k*h: p(x) = sum_(k) C((x - x_0)/h, k)*Delta**k f(x_0); the error is f^(n+1)(xi)*h**(n+1)*C(s, n+1) with s = (x - x_0)/h` |
| 865 | `006faee2` | `Row` | `Finite difference approximations of derivatives` | `f'(x) ~ (f(x + h) - f(x))/h (O(h)); (f(x + h) - f(x - h))/(2h) (O(h**2)); f''(x) ~ (f(x + h) - 2f(x) + f(x - h))/h**2 (O(h**2)); D**k f = h**(-k)*Delta**k f + O(h)` |
| 866 | `83f754df` | `Row` | `Difference equation analogues` | `Delta a_n = r*a_n => a_n = a_0*(1 + r)**n; Delta**2 a = 0 => a_n = A + B*n; a_(n+1) - a_n = c => arithmetic progression; Delta**2 a_n = c => a_n = a_0 + n*Delta a_0 + c*n*(n - 1)/2` |
| 867 | `f3d539c8` | `Row` | `Bernoulli polynomials and sums of powers` | `Delta B_(k+1)(n)/(k + 1) = n**k; sum_(j=0..n-1) j**k = (B_(k+1)(n) - B_(k+1)(0))/(k + 1) (Faulhaber)` |
| 868 | `2fbb3376` | `Row` | `Sum of consecutive integers via the antidifference` | `sum_(n=a..b) n = ((b + 1)^(2) - a^(2))/2 = ((b + 1)*b - a*(a - 1))/2` |
| 869 | `1a6cf428` | `Row` | `Differences of Fibonacci numbers` | `Delta F_n = F_(n+1) - F_n = F_(n-1) (n >= 1); sum_(n=0..N-1) F_n = F_(N+1) - 1 = F_(N+1) - F_1; so F_(n+1) is an antidifference of F_n up to a constant` |
| 870 | `a6a6af4e` | `Row` | `Euler-Maclaurin as an operator identity` | `sum_(k=0..n-1) f(k) = Delta**(-1) f(n) - Delta**(-1) f(0) with Delta**(-1) = (e**D - 1)**(-1) = D**(-1) - 1/2 + sum_(j>=1) B_(2j)/(2j)!*D**(2j-1); applying to f gives the Euler-Maclaurin formula` |


### Part P12 — ASYMPTOTICS OF SEQUENCES AND SUMS  (leaves 871..937)


#### P12.C01 Asymptotic Methods for Sequences  (leaves 871..895, 25 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 871 | `425f2a63` | `Rule` | `Asymptotic Equivalence of Sequences: a_n ~ b_n <=> a_n/b_n` | `1; a_n = b_n*(1 + o(1)); preserved under products, quotients and powers but not under sums, differences or exponentials` |
| 872 | `234c648e` | `Rule` | `Asymptotic Expansion of a Sequence` | `a_n ~ sum_k c_k*phi_k(n) with phi_(k+1) = o(phi_k) means a_n - sum_(k<K) c_k*phi_k(n) = O(phi_K(n)) for each K; typical scales n**(-k), n**(-k/2), (ln n)**(-k)` |
| 873 | `78ef1878` | `Rule` | `Landau Symbols for Sequences` | `O, o, Theta, Omega as in the function case; a_n = O(b_n) iff limsup \|a_n/b_n\| < inf` |
| 874 | `bfe24ead` | `Rule` | `Euler-Maclaurin Summation for Sequences` | `sum_(k=1..n) f(k) = integral(1..n) f + (f(1) + f(n))/2 + C + sum_(j=1..m) B_(2j)/(2j)!*f^(2j-1)(n) + R_m with C a constant determined by f (gamma_E for 1/x, zeta(s) type constants for powers)` |
| 875 | `919f73ad` | `Rule` | `Integral Comparison Bounds` | `f decreasing positive => integral(1..n+1) f <= sum_(k=1..n) f(k) <= f(1) + integral(1..n) f; the difference sum_(k<=n) f(k) - integral(1..n) f converges` |
| 876 | `8f918ea6` | `Rule` | `Stirling's Formula (Derivation via Laplace/Wallis)` | `n! = Gamma(n + 1) = integral(0..inf) t**n*e**(-t) dt ~ sqrt(2*pi*n)*(n/e)**n; the constant sqrt(2*pi) follows from Wallis' product` |
| 877 | `687ee0fd` | `Rule` | `Laplace's Method for Sequences` | `a_n = integral e**(n*phi(x)) g(x) dx ~ g(x_0)*sqrt(2*pi/(n*\|phi''(x_0)\|))*e**(n*phi(x_0)) with a nondegenerate interior maximum x_0` |
| 878 | `e407edb1` | `Rule` | `Saddle-Point Method for Coefficients` | `[z**n] f(z) = (1/(2*pi*i)) contour integral f(z)/z**(n+1) dz; deform through the saddle z = r solving r*f'(r)/f(r) = n` |
| 879 | `245c0b8c` | `Rule` | `Hayman Admissibility` | `f with nonnegative coefficients satisfying Hayman's conditions has a_n ~ f(r)/(r**n*sqrt(2*pi*b(r))), r*f'(r)/f(r) = n, b = r*(r*f'/f)'; entire functions e**z, e**(e**z - 1), e**(z + z**2/2) are admissible` |
| 880 | `2958f72f` | `Rule` | `Darboux Method` | `if f(z) = (1 - z/rho)**alpha*g(z) with g analytic in a larger disc and alpha not a nonnegative integer then [z**n] f ~ g(rho)*rho**(-n)*n**(-alpha-1)/Gamma(-alpha)` |
| 881 | `e151897b` | `Rule` | `Singularity Analysis (Flajolet-Odlyzko)` | `for Delta-analytic f near the dominant singularity rho, f(z) ~ (1 - z/rho)**(-alpha) transfers to [z**n] f ~ rho**(-n)*n**(alpha-1)/Gamma(alpha); O- and o-transfers hold similarly` |
| 882 | `8b8c209d` | `Rule` | `Exponential Growth Rate` | `limsup \|a_n\|**(1/n) = 1/R with R the radius of convergence (Cauchy-Hadamard); subexponential factors n**beta given by the type of the dominant singularity` |
| 883 | `851870bb` | `Rule` | `Pringsheim's Theorem` | `a power series with nonnegative coefficients has a singularity at z = R on the positive real axis (R = radius of convergence)` |
| 884 | `397e6ecb` | `Rule` | `Meinardus Theorem` | `partition-type products prod (1 - x**n)**(-a_n) with Dirichlet series D(s) = sum a_n/n**s having abscissa alpha give asymptotics of the coefficients: ln r(n) ~ (1 + 1/alpha)*(Gamma(alpha + 1)*zeta(alpha + 1)*A)**(1/(alpha+1))*n**(alpha/(alpha+1))` |
| 885 | `d7504466` | `Rule` | `Hardy-Ramanujan-Rademacher Formula` | `p(n) is the integer nearest to the sum of the first O(sqrt(n)) terms of the Rademacher series (exact convergent series, circle method)` |
| 886 | `bcd4c5bc` | `Rule` | `Circle Method` | `coefficients a_n = (1/(2*pi*i)) contour integral F(z)/z**(n+1) dz evaluated on a circle of radius r(n) at the saddle point (r = e**(-pi/sqrt(6n)) for partitions), split into major arcs near roots of unity and minor arcs` |
| 887 | `d809515f` | `Rule` | `Tauberian Theorems for Sequences: Hardy-Littlewood-Karamata: a_n >= 0, sum a_n*e**(-n*s) ~ C*s**(-rho) as s` | `0+ => sum_(k<=n) a_k ~ C*n**rho/Gamma(rho + 1); Wiener-Ikehara for Dirichlet series` |
| 888 | `c3b596e1` | `Rule` | `Abel-Plana and Boole Formulae` | `sum_(k>=0) f(k) = integral(0..inf) f + f(0)/2 + i*integral(0..inf) (f(i*t) - f(-i*t))/(e**(2*pi*t) - 1) dt for f analytic in the right half-plane with growth conditions` |
| 889 | `dd2ad787` | `Rule` | `Poisson Summation` | `sum_(n in Z) f(n) = sum_(k in Z) f^(k) with f^(k) = integral f(x)*e**(-2*pi*i*k*x) dx (f Schwartz); gives exponentially small corrections to Euler-Maclaurin for Gaussians` |
| 890 | `6ed8fa09` | `Rule` | `Dominant Balance for Recurrences` | `for a_(n+1) = F(n, a_n) assume a_n ~ c*n**alpha and balance the dominant terms; example a_(n+1) = a_n + 1/a_n gives a_n**2 ~ 2n` |
| 891 | `5c5c9c7f` | `Rule` | `Asymptotics of Solutions of Linear Recurrences with Polynomial Coefficients` | `Birkhoff-Adams: solutions behave like (n!)**s*rho**n*n**beta*exp(c*n**gamma)*(ln n)**delta with formal series corrections; Newton polygon determines (s, rho, gamma)` |
| 892 | `68047138` | `Rule` | `Large Deviations for Sums of Sequences` | `ln P(S_n >= n*a) ~ -n*I(a) with I(a) = sup_t (t*a - ln E e**(t*X)) (Cramer); exponential rate in a, not polynomial` |
| 893 | `7a21efd7` | `Rule` | `Berry-Esseen for Sequences of Sums` | `sup_x \|P(S_n/(sigma*sqrt(n)) <= x) - Phi(x)\| <= C*E\|X\|**3/(sigma**3*sqrt(n)); Edgeworth expansions refine with terms in n**(-1/2), n**(-1)` |
| 894 | `8919495c` | `Rule` | `Zeta-Function Regularisation of Divergent Sums` | `sum_(k>=1) k**p := zeta(-p), giving zeta(0) = -1/2, zeta(-1) = -1/12, zeta(-3) = 1/120, zeta(-2k) = 0; these are analytic-continuation values, not limits of partial sums` |
| 895 | `0a0a451b` | `Rule` | `Ramanujan Summation Constant` | `sum_(k=1..n) f(k) = C(f) + integral(1..n) f + f(n)/2 + sum B_(2j)*f^(2j-1)(n)/(2j)! with C(f) the Ramanujan-regularised value; for f(k) = k**p it equals zeta(-p) (p != -1)` |


#### P12.C02 Asymptotic Expansions Table  (leaves 896..937, 42 leaves)

| ord | key | kind | expression | asymptotic expansion (and conditions) |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 896 | `e705a6e8` | `Row` | `n! (Stirling series)` | `n! ~ sqrt(2*pi*n)*(n/e)**n*(1 + 1/(12n) + 1/(288n**2) - 139/(51840n**3) - 571/(2488320n**4) + ...); the series is asymptotic (divergent) with error smaller than the first omitted term` |
| 897 | `d8040813` | `Row` | `ln(n!) (Stirling series)` | `ln(n!) = n*ln(n) - n + (1/2)*ln(2*pi*n) + 1/(12n) - 1/(360n**3) + 1/(1260n**5) - 1/(1680n**7) + ...` |
| 898 | `edfa1da1` | `Row` | `ln Gamma(x) (Stirling, x -> +inf)` | `ln Gamma(x) = (x - 1/2)*ln(x) - x + (1/2)*ln(2*pi) + sum_(k>=1) B_(2k)/(2k*(2k - 1)*x**(2k-1)) = ... + 1/(12x) - 1/(360x**3) + 1/(1260x**5) - ...; valid for \|arg x\| < pi` |
| 899 | `6c4c5f75` | `Row` | `Gamma(x + a)/Gamma(x + b) (x -> +inf)` | `~ x**(a - b)*(1 + (a - b)*(a + b - 1)/(2x) + O(1/x**2))` |
| 900 | `67e01641` | `Row` | `Harmonic numbers H_n` | `H_n = ln(n) + gamma_E + 1/(2n) - 1/(12n**2) + 1/(120n**4) - 1/(252n**6) + ...` |
| 901 | `025a2dc3` | `Row` | `sum_(k=1..n) 1/sqrt(k)` | `2*sqrt(n) + zeta(1/2) + 1/(2*sqrt(n)) - 1/(24*n**(3/2)) + ..., zeta(1/2) = -1.4603545088...` |
| 902 | `1210f585` | `Row` | `sum_(k=1..n) k**p (p > -1, p != 0)` | `n**(p+1)/(p + 1) + n**p/2 + p*n**(p-1)/12 + ... + zeta(-p) (Euler-Maclaurin; for p a positive integer the series terminates: Faulhaber)` |
| 903 | `66d4ce34` | `Row` | `sum_(k=1..n) k*ln(k) (hyperfactorial)` | `(n**2/2 + n/2 + 1/12)*ln(n) - n**2/4 + ln(A) + O(1/n**2), A = 1.2824271291... (Glaisher-Kinkelin constant); prod_(k=1..n) k**k ~ A*n**(n**2/2 + n/2 + 1/12)*e**(-n**2/4)` |
| 904 | `d0325c94` | `Row` | `Central binomial coefficient C(2n, n)` | `4**n/sqrt(pi*n)*(1 - 1/(8n) + 1/(128n**2) + 5/(1024n**3) - 21/(32768n**4) + ...)` |
| 905 | `6f178b9c` | `Row` | `Catalan number C_n` | `4**n/(sqrt(pi)*n**(3/2))*(1 - 9/(8n) + 145/(128n**2) - ...)` |
| 906 | `f04a2305` | `Row` | `Binomial coefficient C(n, k) for k = alpha*n` | `C(n, alpha*n) ~ e**(n*H(alpha))/sqrt(2*pi*n*alpha*(1 - alpha)), H(alpha) = -alpha*ln(alpha) - (1 - alpha)*ln(1 - alpha) (entropy)` |
| 907 | `08dee204` | `Row` | `Binomial coefficient C(n, k) for fixed k` | `C(n, k) ~ n**k/k! (n -> inf, k fixed); C(n, k) ~ n**k/k!*e**(-k**2/(2n)) for k = o(n**(2/3))` |
| 908 | `3e54de53` | `Row` | `Gaussian (de Moivre-Laplace) local asymptotic` | `C(n, k)*2**(-n) ~ sqrt(2/(pi*n))*e**(-(2k - n)**2/(2n)) for \|k - n/2\| = O(sqrt(n))` |
| 909 | `f1e6e023` | `Row` | `Wallis ratio / central binomial` | `(2n)!!/(2n - 1)!! ~ sqrt(pi*n)*(1 + 1/(8n) + 1/(128n**2) - ...); (2n - 1)!!/(2n)!! ~ 1/sqrt(pi*n)*(1 - 1/(8n) + ...)` |
| 910 | `9d3f4519` | `Row` | `Bell numbers B_n (saddle point)` | `B_n ~ n!*exp(e**r - 1)/(r**n*sqrt(2*pi*n*(1 + r))) where r*e**r = n, i.e. r = W(n) (Lambert W; Hayman admissibility of exp(e**z - 1)); ln(B_n) = n*(ln n - ln ln n - 1 + (ln ln n)/ln n + ...)` |
| 911 | `a05b5632` | `Row` | `Euler zigzag numbers A_n` | `A_n ~ 2*(2/pi)**(n+1)*n! (n -> inf); \|E_(2n)\| ~ 8*sqrt(n/pi)*(4n/(pi*e))**(2n)` |
| 912 | `714c0e27` | `Row` | `Bernoulli numbers B_(2n)` | `\|B_(2n)\| ~ 4*sqrt(pi*n)*(n/(pi*e))**(2n); more precisely B_(2n) = (-1)**(n+1)*2*(2n)!*zeta(2n)/(2*pi)**(2n)` |
| 913 | `9936f91d` | `Row` | `Partition numbers p(n) (Hardy-Ramanujan)` | `p(n) ~ e**(pi*sqrt(2n/3))/(4*n*sqrt(3)) (n -> inf); ln p(n) ~ pi*sqrt(2n/3); the relative error is O(1/sqrt(n))` |
| 914 | `23d24f0d` | `Row` | `Partition numbers p(n) (Rademacher exact series)` | `p(n) = (1/(pi*sqrt(2)))*sum_(k>=1) A_k(n)*sqrt(k)*d/dn [sinh((pi/k)*sqrt((2/3)*(n - 1/24)))/sqrt(n - 1/24)], A_k(n) = sum_(h mod k, gcd(h,k)=1) e**(pi*i*s(h,k) - 2*pi*i*n*h/k), s(h,k) Dedekind sum; the series converges, truncation after k = O(sqrt(n)) terms and rounding gives p(n)` |
| 915 | `affedece` | `Row` | `Distinct-part partitions q(n)` | `q(n) ~ e**(pi*sqrt(n/3))/(4*3**(1/4)*n**(3/4))` |
| 916 | `e481909e` | `Row` | `Derangements !n and permutations without long cycles` | `!n = n!/e + O(1/n); more precisely !n = n!/e*(1 + O(1/n!)) rounding: !n = round(n!/e) for n >= 1` |
| 917 | `ff2d7ca9` | `Row` | `Prime counting function pi(x)` | `pi(x) ~ x/ln(x)*(1 + 1/ln x + 2/ln(x)**2 + 6/ln(x)**3 + ...) ~ li(x) = integral(2..x) dt/ln t (prime number theorem); pi(x) - li(x) = O(x*e**(-c*sqrt(ln x))) (Vinogradov-Korobov form); for x = 10**5: pi = 9592, li = 9629.8...` |
| 918 | `7bc558a5` | `Row` | `Chebyshev functions` | `theta(x) = sum_(p<=x) ln p ~ x, psi(x) = sum_(n<=x) Lambda(n) ~ x (equivalent to the PNT); psi(x) = x - sum_rho x**rho/rho - ln(2*pi) - (1/2)*ln(1 - x**(-2)) (von Mangoldt explicit formula)` |
| 919 | `ddcddf16` | `Row` | `Mertens theorems` | `sum_(p<=x) ln(p)/p = ln(x) + O(1); sum_(p<=x) 1/p = ln ln x + M + O(1/ln x) with M = 0.2614972128...; prod_(p<=x) (1 - 1/p) ~ e**(-gamma_E)/ln x` |
| 920 | `321e28bd` | `Row` | `Dirichlet divisor problem: sum_(n<=x) d(n)` | `x*ln(x) + (2*gamma_E - 1)*x + Delta(x), Delta(x) = O(x**(131/416)) (Huxley); conjectured O(x**(1/4 + eps)); Omega(x**(1/4))` |
| 921 | `c77fdd9f` | `Row` | `sum_(n<=x) sigma(n)` | `pi**2*x**2/12 + O(x*ln x)` |
| 922 | `16f6f09f` | `Row` | `sum_(n<=x) phi(n)` | `3*x**2/pi**2 + O(x*ln x); average order phi(n) ~ 6n/pi**2` |
| 923 | `659a54b6` | `Row` | `Squarefree numbers up to x` | `Q(x) = 6*x/pi**2 + O(sqrt(x)); density 1/zeta(2) = 6/pi**2 = 0.6079...` |
| 924 | `bd363fff` | `Row` | `Number of integers n <= x coprime to a fixed m` | `x*phi(m)/m + O(2**omega(m)); sum_(n<=x) 1_(gcd(n,m)=1) ~ (phi(m)/m)*x` |
| 925 | `e0cce74e` | `Row` | `Average order of omega(n) and Omega(n)` | `sum_(n<=x) omega(n) = x*ln ln x + B_1*x + O(x/ln x) with B_1 = M = 0.2614972...; sum_(n<=x) Omega(n) = x*ln ln x + B_2*x + O(x/ln x) with B_2 = M + sum_p 1/(p*(p - 1)) = 1.0346538...` |
| 926 | `851d843a` | `Row` | `Hardy-Ramanujan inequality` | `#{n <= x : omega(n) = k} <= C*x/ln x*(ln ln x + C')**(k-1)/(k - 1)!; typical n has ln ln n prime factors (Hardy-Ramanujan theorem; Erdos-Kac gives normality)` |
| 927 | `06a84783` | `Row` | `Stirling number and Bell asymptotic (fixed k)` | `S(n, k) ~ k**n/k! (n -> inf, k fixed); \|s(n, k)\| ~ (n - 1)!*(ln n)**(k-1)/(k - 1)! (n -> inf, k fixed)` |
| 928 | `d5aeef7e` | `Row` | `Darboux / Flajolet-Odlyzko transfer` | `if f(z) = (1 - z/rho)**(-alpha) with alpha not in {0, -1, -2, ...} then [z**n] f(z) ~ rho**(-n)*n**(alpha-1)/Gamma(alpha)*(1 + a_1/n + ...); for log factors [z**n] (1 - z/rho)**(-alpha)*(ln(1/(1 - z/rho)))**beta ~ rho**(-n)*n**(alpha-1)*(ln n)**beta/Gamma(alpha)` |
| 929 | `d4d37760` | `Row` | `Square-root singularity` | `[z**n] sqrt(1 - z/rho) ~ -rho**(-n)/(2*sqrt(pi)*n**(3/2)); [z**n] 1/sqrt(1 - z/rho) ~ rho**(-n)/sqrt(pi*n)` |
| 930 | `7fe4637b` | `Row` | `Hayman admissible functions (saddle point)` | `if f(z) = sum a_n z**n is Hayman-admissible then a_n ~ f(r_n)/(r_n**n*sqrt(2*pi*b(r_n))) where r_n solves r*f'(r)/f(r) = n and b(r) = r*d/dr(r*f'/f); examples: e**z (a_n = 1/n!), e**(e**z - 1) (Bell numbers), polynomial exponentials` |
| 931 | `b0a4a63d` | `Row` | `Saddle point method for n!` | `1/n! = (1/(2*pi*i))*contour integral e**z/z**(n+1) dz; the saddle point is z = n and gives n! ~ sqrt(2*pi*n)*(n/e)**n` |
| 932 | `d770f632` | `Row` | `Laplace method (discrete) / Gaussian approximation of sums` | `sum_k e**(-n*phi(k/n)) ~ n*integral e**(-n*phi(t)) dt ~ n*sqrt(2*pi/(n*phi''(t_0)))*e**(-n*phi(t_0)) near the minimum t_0 (Euler-Maclaurin with exponentially small corrections)` |
| 933 | `3c7ab31d` | `Row` | `Convolution asymptotics (subexponential)` | `a_n ~ c*rho**(-n)*n**beta, B(z) analytic in \|z\| < rho + eps => [z**n] A(z)*B(z) ~ B(rho)*a_n; [z**n] A(z)**2 ~ 2*A(rho)*a_n for beta < -1 (one big jump principle)` |
| 934 | `a6e08833` | `Row` | `Bell numbers: logarithmic asymptotics (de Bruijn)` | `ln(B_n) = n*ln(n) - n*ln ln n - n + n*ln ln n/ln n + n/ln n + O(n*(ln ln n)**2/(ln n)**2)` |
| 935 | `831675e3` | `Row` | `Integer partitions into at most k parts / fixed k` | `p_k(n) ~ n**(k-1)/(k!*(k - 1)!) (n -> inf, k fixed); partitions into parts of size at most k have OGF prod_(j=1..k) 1/(1 - x**j)` |
| 936 | `d61c1889` | `Row` | `Random permutation statistics` | `expected number of cycles H_n ~ ln n + gamma_E; variance ~ ln n; P(random permutation of n is a derangement) -> 1/e; longest cycle ~ 0.6243*n (Golomb-Dickman constant)` |
| 937 | `37c7d254` | `Row` | `Fibonacci and linear recurrences` | `a_n = sum c_i*r_i**n ~ c_1*r_1**n for the dominant root r_1; F_n = round(phi**n/sqrt(5)); error \|F_n - phi**n/sqrt(5)\| = \|psi\|**n/sqrt(5) < 1/2 for n >= 0` |


### Part P13 — SEQUENCES OF FUNCTIONS  (leaves 938..1026)


#### P13.C01 Sequences of Functions: Modes of Convergence and Theorems  (leaves 938..982, 45 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 938 | `d9e0f41b` | `Rule` | `Pointwise Convergence: f_n` | `f pointwise on E <=> forall x in E, forall eps>0 exists N(x, eps): n >= N => \|f_n(x) - f(x)\| < eps` |
| 939 | `deac0f89` | `Rule` | `Uniform Convergence: f_n` | `f uniformly on E <=> forall eps>0 exists N(eps): n >= N => sup_(x in E) \|f_n(x) - f(x)\| < eps <=> \|f_n - f\|_inf -> 0` |
| 940 | `0cc0d4af` | `Rule` | `Uniform Cauchy Criterion` | `(f_n) converges uniformly on E <=> forall eps exists N: m, n >= N => sup_E \|f_m - f_n\| < eps (C_b(E) with the sup norm is complete)` |
| 941 | `da98e0f4` | `Rule` | `Uniform Limit Theorem: f_n continuous on E and f_n` | `f uniformly => f continuous; pointwise limits of continuous functions need not be continuous (x**n on [0, 1])` |
| 942 | `f3d3301d` | `Rule` | `Interchange of Limit and Integral: f_n` | `f uniformly on [a, b] with f_n Riemann integrable => f integrable and lim integral f_n = integral f; (bounded convergence for Riemann integrals needs f Riemann integrable)` |
| 943 | `a44f7143` | `Rule` | `Interchange of Limit and Derivative: f_n differentiable on [a, b], f_n(x_0) converges, f_n'` | `g uniformly => f_n -> f uniformly and f' = g` |
| 944 | `a8926a0d` | `Rule` | `Dini's Theorem: K compact, f_n continuous, f_n monotone in n for every x, f_n` | `f pointwise with f continuous => f_n -> f uniformly` |
| 945 | `28107457` | `Rule` | `Dini for Series` | `continuous nonnegative terms with sum convergent pointwise to a continuous function on compact K => uniform convergence` |
| 946 | `8d1637fd` | `Rule` | `Weierstrass M-Test` | `\|f_k(x)\| <= M_k on E and sum M_k < inf => sum f_k converges absolutely and uniformly on E` |
| 947 | `2ee634dd` | `Rule` | `Abel Uniform Test` | `sum a_k(x) uniformly convergent and b_k(x) uniformly bounded monotone in k => sum a_k*b_k uniformly convergent` |
| 948 | `58d23192` | `Rule` | `Dirichlet Uniform Test: partial sums of a_k(x) uniformly bounded and b_k(x) monotone with b_k` | `0 uniformly => sum a_k*b_k converges uniformly` |
| 949 | `d1bbe35b` | `Rule` | `Equicontinuity` | `a family F is equicontinuous at x_0 if forall eps exists delta independent of f in F: \|x - x_0\| < delta => \|f(x) - f(x_0)\| < eps` |
| 950 | `f08067e2` | `Rule` | `Arzela-Ascoli Theorem` | `K compact metric, F subset C(K) is relatively compact in the sup norm <=> F is uniformly bounded and equicontinuous; every uniformly bounded equicontinuous sequence has a uniformly convergent subsequence` |
| 951 | `1ebec5e1` | `Rule` | `Montel Theorem (Analytic Functions)` | `a locally uniformly bounded family of holomorphic functions on a domain is normal (relatively compact in the topology of locally uniform convergence)` |
| 952 | `d6334424` | `Rule` | `Weierstrass Convergence Theorem (Analytic): f_n holomorphic, f_n` | `f locally uniformly => f holomorphic and f_n^(k) -> f^(k) locally uniformly; Hurwitz: zeros converge` |
| 953 | `c47671aa` | `Rule` | `Stone-Weierstrass Approximation` | `a subalgebra of C(K, R) that separates points and contains constants is dense in the sup norm; polynomials are dense in C[a, b] (Weierstrass), trigonometric polynomials in C(T)` |
| 954 | `161d0d17` | `Rule` | `Bernstein Polynomial Convergence: B_n f(x) = sum_(k=0..n) f(k/n)*C(n,k)*x**k*(1 - x)**(n-k)` | `f(x) uniformly on [0, 1] for continuous f; error O(omega_f(1/sqrt(n))), and B_n f -> f in C**k when f in C**k` |
| 955 | `ac515829` | `Rule` | `Fejer's Theorem` | `for continuous 2*pi-periodic f the Cesaro means sigma_N f = F_N * f converge uniformly to f` |
| 956 | `a5c260de` | `Rule` | `Dirichlet Kernel Divergence` | `continuous functions can have Fourier series diverging at a point (du Bois-Reymond; Kolmogorov: L**1 functions with a.e. divergent series); Carleson: L**2 functions have a.e. convergent Fourier series` |
| 957 | `ef25d230` | `Rule` | `Pointwise Convergence of Fourier Series (Dini Test): f 2*pi-periodic integrable and integral (f(x + t) + f(x - t) - 2*S)/t dt absolutely convergent near 0 => S_N f(x)` | `S; at a jump S = (f(x+) + f(x-))/2` |
| 958 | `7def3d27` | `Rule` | `Gibbs Phenomenon: Fourier partial sums of a step function overshoot by about 8.95 percent of the jump (2*Si(pi)/pi - 1 = 0.17898...) near the discontinuity, the overshoot does not vanish as N` | `inf` |
| 959 | `01d954d3` | `Rule` | `L**p Convergence: f_n` | `f in L**p iff \|f_n - f\|_p -> 0; L**p is complete (Riesz-Fischer); convergence in L**p implies a subsequence converging a.e.` |
| 960 | `1bc319b2` | `Rule` | `Convergence in Measure: f_n` | `f in measure iff mu(\|f_n - f\| > eps) -> 0; a.e. convergence on finite measure spaces implies convergence in measure (Egorov); in measure implies a.e. convergence of a subsequence (Riesz)` |
| 961 | `10911fb2` | `Rule` | `Relations Between Modes (Finite Measure)` | `uniform => pointwise => a.e. => in measure; uniform => L**p; L**p => in measure; none of the converses holds without extra conditions (domination, uniform integrability, passing to a subsequence)` |
| 962 | `c85e7ab7` | `Rule` | `Dominated Convergence in L**p: f_n` | `f a.e. and \|f_n\| <= g in L**p => f_n -> f in L**p` |
| 963 | `654cc106` | `Rule` | `Vitali Convergence Theorem: f_n` | `f in measure and (\|f_n\|**p) uniformly integrable (finite measure) <=> f_n -> f in L**p` |
| 964 | `4770a910` | `Rule` | `Weak Convergence in L**p: f_n` | `f weakly iff integral f_n*g -> integral f*g for all g in L**q; bounded sequences in L**p (1 < p < inf) have weakly convergent subsequences (reflexivity); Radon-Riesz: weak convergence plus norm convergence gives strong convergence` |
| 965 | `f4ca7432` | `Rule` | `Mazur's Lemma` | `weak limit of f_n is a strong limit of convex combinations of the f_n` |
| 966 | `54996489` | `Rule` | `Lusin and Egorov` | `measurable functions are nearly continuous; pointwise convergence is nearly uniform` |
| 967 | `572959fb` | `Rule` | `Riemann-Lebesgue Lemma for Function Sequences: integral f(x)*sin(n*x) dx` | `0 for f in L**1 (oscillation destroys the integral: sin(n x) -> 0 weakly, not strongly)` |
| 968 | `3989ce3c` | `Rule` | `Weak-* Limits of Oscillations: sin(n*x)**2` | `1/2 weak-*, cos(n*x) -> 0, f(n*x) -> mean of f for 1-periodic f; the weak limit of a nonlinear image is not the image of the weak limit` |
| 969 | `deb57ba4` | `Rule` | `Pointwise Limits of Continuous Functions` | `Baire class 1 functions are limits of continuous functions; a pointwise limit is continuous on a dense G_delta set (Baire)` |
| 970 | `e7f26a60` | `Rule` | `Taylor Polynomial Convergence: p_n(x) = sum_(k<=n) f^(k)(a)*(x - a)**k/k!` | `f(x) uniformly on \|x - a\| <= r iff the Taylor remainder R_n -> 0 uniformly (analytic functions with radius > r)` |
| 971 | `5d410a1a` | `Rule` | `Power Series Uniform Convergence` | `sum c_k*(x - a)**k converges uniformly on every closed subdisc of the open disc of convergence \|x - a\| < R; at \|x - a\| = R behaviour varies (Abel's theorem on the endpoint)` |
| 972 | `f1a8c56e` | `Rule` | `Cesaro Means of Fourier Series Converge in L**p: sigma_N f` | `f in L**p (1 <= p < inf) and uniformly for continuous f; S_N f -> f in L**p for 1 < p < inf (M. Riesz)` |
| 973 | `3876b2fd` | `Rule` | `Approximate Identities: phi_eps >= 0, integral phi_eps = 1, mass outside every ball` | `0 => phi_eps * f -> f in L**p (p < inf) and locally uniformly for continuous f` |
| 974 | `b9049fdb` | `Rule` | `Mollification` | `f * rho_eps is C**inf and converges to f in L**p, locally uniformly for continuous f, and in C**k when f in C**k` |
| 975 | `923d24f0` | `Rule` | `Compactness in L**p (Kolmogorov-Riesz-Frechet)` | `a bounded F in L**p(R**n) is relatively compact iff translations are equicontinuous in L**p-norm and tails are uniformly small` |
| 976 | `54288120` | `Rule` | `Sobolev Compactness (Rellich-Kondrachov): the embedding W**(1,p)(Omega)` | `L**q(Omega) is compact for q < p* = n*p/(n - p) on bounded Lipschitz Omega` |
| 977 | `89d72264` | `Rule` | `Gamma-Convergence of Function Sequences: F_n Gamma-> F if (liminf) f_n` | `f => F(f) <= liminf F_n(f_n) and (recovery) exists f_n -> f with limsup F_n(f_n) <= F(f); minimisers converge to minimisers under equicoercivity` |
| 978 | `037ff455` | `Rule` | `Hausdorff Distance Between Graphs` | `uniform convergence implies convergence of graphs in the Hausdorff metric; the converse requires monotone functions` |
| 979 | `1f2d7d59` | `Rule` | `Convergence Radius for Sequences of Polynomials` | `Chebyshev, Legendre, Hermite expansions converge in ellipses (Bernstein ellipses) in the complex plane determined by the singularities of f` |
| 980 | `a74868c8` | `Rule` | `Spectral Convergence Rate` | `for analytic f the Chebyshev coefficients decay as rho**(-n) (rho = sum of semi-axes of the Bernstein ellipse of analyticity), for f in C**k as n**(-k)` |
| 981 | `8f6227f6` | `Rule` | `Borel-Cantelli for Functions: sum mu(\|f_n\| > eps) < inf => f_n` | `0 a.e.; used to extract a.e. convergent subsequences from convergence in measure` |
| 982 | `5cfb9805` | `Rule` | `Law of Large Numbers as Function-Sequence Limit: (1/n)*sum f(x_k)` | `integral f for equidistributed sequences x_k (Weyl) and f Riemann integrable; for iid samples a.s.` |


#### P13.C02 Sequences of Functions Examples Table  (leaves 983..1026, 44 leaves)

| ord | key | kind | expression | pointwise limit, and mode of convergence |
|---:|:---|:---|:---|:---|
| | | | **Pointwise but not uniform** | |
| 983 | `8a472699` | `Row` | `x**n on [0, 1]` | `0 for x < 1, 1 at x = 1 (pointwise; not uniform: sup_x f_n(x) = 1; uniform on [0, a], a < 1; converges in L**p to 0 for all p < inf)` |
| 984 | `be477875` | `Row` | `x**n on [0, 1)` | `0 pointwise; not uniform on [0, 1); uniform on [0, a] for each a < 1` |
| 985 | `2a1176b1` | `Row` | `x**n on [-1, 1]` | `0 on (-1, 1), 1 at x = 1, divergent at x = -1` |
| 986 | `110530be` | `Row` | `n*x*e**(-n*x**2) on [0, inf)` | `0 pointwise; sup = sqrt(n/(2e)) -> inf so not uniform; integral(0..inf) = 1/2 for every n (limit of integrals 1/2 != integral of limit 0)` |
| 987 | `dda7a156` | `Row` | `n*x*(1 - x**2)**n on [0, 1]` | `0 pointwise; integral = n/(2n + 2) -> 1/2 (no interchange)` |
| 988 | `128455b2` | `Row` | `x/(1 + n*x**2) on R` | `0 uniformly (sup = 1/(2*sqrt(n)) -> 0); derivatives f_n'(0) = 1 do not converge to 0'(0) = 0` |
| 989 | `767cb3e1` | `Row` | `sin(n*x)/sqrt(n) on R` | `0 uniformly (sup <= 1/sqrt(n)); the derivatives sqrt(n)*cos(n*x) are unbounded and have no limit: uniform convergence of f_n does not give convergence of f_n'` |
| 990 | `2601f892` | `Row` | `sin(n*x)/n on R` | `0 uniformly (sup <= 1/n); the derivatives f_n'(x) = cos(n*x) have no pointwise limit for x != 0 mod 2*pi: derivative interchange needs uniform convergence of f_n'` |
| 991 | `a15696fe` | `Row` | `n**2*x*(1 - x)**n on [0, 1]` | `0 pointwise; integral = n**2/((n + 1)*(n + 2)) -> 1 (concentration at 0)` |
| 992 | `7c2b0bfb` | `Row` | `x**n - x**(2n) on [0, 1]` | `0 pointwise; sup = 1/4 (at x**n = 1/2) so not uniform (Dini fails: not monotone in n)` |
| 993 | `146d1cc8` | `Row` | `f_n(x) = max(0, 1 - n*\|x - 1/n\|) on [0, 1] (tent)` | `0 pointwise; sup = 1 so not uniform; integral = 1/n -> 0` |
| 994 | `38ccfa83` | `Row` | `f_n(x) = 1_([n, n + 1])(x) on R` | `0 pointwise (and in measure on bounded sets), integral 1 for each n (escape to infinity)` |
| 995 | `7573ce7c` | `Row` | `f_n(x) = n*1_([0, 1/n])(x) on [0, 1]` | `0 for x > 0 (a.e.), integral 1 for each n (concentration; not uniformly integrable)` |
| 996 | `f825fc72` | `Row` | `f_n(x) = (1/n)*1_([0, n])(x) on R` | `0 uniformly; integral = 1 (spreading out)` |
| | | | **Uniform convergence** | |
| 997 | `0c5b1cd6` | `Row` | `x/n on [0, a]` | `0 uniformly (sup = a/n); not uniform on R` |
| 998 | `19876112` | `Row` | `x**n/n on [0, 1]` | `0 uniformly (sup = 1/n)` |
| 999 | `3bc5e398` | `Row` | `x**n*(1 - x) on [0, 1]` | `0 uniformly (max at x = n/(n+1): ~ 1/(e*n))` |
| 1000 | `fa5969c1` | `Row` | `(1 + x/n)**n on [-a, a]` | `e**x uniformly (error O(a**2*e**a/n)); not uniform on R` |
| 1001 | `b5152000` | `Row` | `sum_(k=0..n) x**k/k! on [-a, a]` | `e**x uniformly (tail <= a**(n+1)*e**a/(n + 1)!)` |
| 1002 | `d20ab0db` | `Row` | `sum_(k=0..n) x**k on [-a, a], a < 1` | `1/(1 - x) uniformly (error a**(n+1)/(1 - a)); not uniform on (-1, 1)` |
| 1003 | `a0be532a` | `Row` | `sqrt(x**2 + 1/n) on R` | `\|x\| uniformly (error <= 1/sqrt(n)); smooth approximations of \|x\|` |
| 1004 | `d15dee0a` | `Row` | `\|x\|**(1 + 1/n) on [-1, 1]` | `\|x\| uniformly` |
| 1005 | `32651a78` | `Row` | `x**(1/n) on [a, 1], a > 0` | `1 uniformly; on (0, 1] pointwise limit 1 (x > 0) but not uniform (inf = 0 near 0): sup_(0 < x <= 1) (1 - x**(1/n)) = 1` |
| 1006 | `7abcbb2b` | `Row` | `(1 - x/n)**n on [0, a]` | `e**(-x) uniformly` |
| 1007 | `f85c68cd` | `Row` | `n*sin(x/n) on [-a, a]` | `x uniformly` |
| 1008 | `0f0a7682` | `Row` | `n*(x**(1/n) - 1) on [a, b], 0 < a < b` | `ln(x) uniformly` |
| 1009 | `b508f8a7` | `Row` | `arctan(n*x) on [a, inf), a > 0` | `pi/2 uniformly; on R pointwise limit (pi/2)*sign(x), not uniform` |
| 1010 | `4f68ebb6` | `Row` | `tanh(n*x) on \|x\| >= a` | `sign(x) uniformly; on R not uniform (limit discontinuous at 0)` |
| 1011 | `363af3e0` | `Row` | `e**(-n*x) on [a, inf), a > 0` | `0 uniformly; on [0, inf) pointwise limit 1_(x = 0), not uniform` |
| 1012 | `c6526769` | `Row` | `(sin(x))**n on [0, pi]` | `0 a.e.; at x = pi/2 equals 1: not uniform` |
| 1013 | `0c9fa169` | `Row` | `Bernstein polynomial B_n f of a continuous f on [0, 1]` | `f uniformly (Weierstrass approximation)` |
| 1014 | `ef305e29` | `Row` | `Fejer mean sigma_N f of continuous 2*pi-periodic f` | `f uniformly` |
| 1015 | `aeb84faf` | `Row` | `Fourier partial sum S_N f of piecewise C**1 periodic f` | `f uniformly on closed intervals of continuity; Gibbs overshoot (about 9% of the jump) near discontinuities` |
| 1016 | `633b0feb` | `Row` | `Chebyshev interpolant p_n of analytic f on [-1, 1]` | `f uniformly, error O(rho**(-n))` |
| 1017 | `7472e802` | `Row` | `polynomial interpolant of 1/(1 + 25*x**2) at equispaced nodes on [-1, 1]` | `diverges for \|x\| > 0.726 (Runge phenomenon); Chebyshev nodes converge` |
| | | | **L**p and other modes** | |
| 1018 | `a06e6951` | `Row` | `f_n = n**(1/p)*1_([0, 1/n]) on [0, 1]` | `0 a.e. and in measure; \|f_n\|_p = 1, so no convergence in L**p` |
| 1019 | `fd8ead04` | `Row` | `typewriter sequence f_(2**k + j) = 1_([j/2**k, (j + 1)/2**k])` | `0 in L**p (p < inf) and in measure, but no pointwise convergence anywhere` |
| 1020 | `a7bdc883` | `Row` | `f_n(x) = sin(n*x) on [0, 2*pi]` | `0 weakly in L**2 (Riemann-Lebesgue) but \|f_n\|_2**2 = pi: no strong convergence` |
| 1021 | `81839693` | `Row` | `f_n(x) = sqrt(n)*phi(n*x) with phi in C_c**inf` | `0 weakly in L**2, not strongly; \|f_n\|_2 = \|phi\|_2` |
| 1022 | `6a18489b` | `Row` | `f_n(x) = e**(i*n*x) on [0, 2*pi]` | `0 weakly in L**p (1 < p < inf), not in norm` |
| 1023 | `a77c635c` | `Row` | `f_n(x) = r_n(x) (Rademacher functions) on [0, 1]` | `0 weakly in L**2; r_n**2 = 1 so no strong convergence; Khinchin inequalities` |
| 1024 | `c3297da1` | `Row` | `f_n(x) = f(x + n) for f in L**p(R)` | `0 weakly (1 < p < inf) by translation to infinity; no norm convergence` |
| 1025 | `a0506d1d` | `Row` | `f_n(x) = f(n*x) for f in L**1(R)` | `0 in L**1 (norm = \|f\|_1/n)` |
| 1026 | `069b9a68` | `Row` | `f_n(x) = n**(1/p)*f(n*x), f in L**p(R)` | `norm-preserving rescaling; converges weakly to 0 (1 < p < inf)` |


### Part P14 — STOCHASTIC SEQUENCES: RANDOM WALKS, MARTINGALES, MARKOV CHAINS, ERGODIC AVERAGES  (leaves 1027..1121)


#### P14.C01 Stochastic Sequence Rules  (leaves 1027..1079, 53 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1027 | `03fce05b` | `Rule` | `Random Walk` | `S_n = X_1 + ... + X_n with iid steps; simple random walk has X_i = +-1 with probability 1/2; E S_n = n*mu, Var S_n = n*sigma**2` |
| 1028 | `e34c8cfd` | `Rule` | `Simple Random Walk Distribution: P(S_(2n) = 0) = C(2n, n)/4**n ~ 1/sqrt(pi*n); P(S_n = k) = C(n, (n + k)/2)/2**n; S_n/sqrt(n)` | `N(0, 1)` |
| 1029 | `6b557550` | `Rule` | `Polya Recurrence Theorem` | `simple random walk on Z**d is recurrent for d = 1, 2 and transient for d >= 3; return probabilities p_d: 1, 1, 0.3405 (d = 3), 0.1932 (d = 4), 0.1352 (d = 5)` |
| 1030 | `eb58736d` | `Rule` | `Gambler's Ruin` | `walk with up-probability p and down-probability q = 1 - p from i, absorbing at 0 and N: P(hit N first) = (1 - (q/p)**i)/(1 - (q/p)**N) (p != q), i/N (p = q = 1/2); expected duration i*(N - i) for p = 1/2` |
| 1031 | `8f7a81d8` | `Rule` | `Reflection Principle` | `P(max_(k<=n) S_k >= a) = 2*P(S_n > a) + P(S_n = a) for the simple symmetric walk (a > 0); arcsine laws for the last zero and the time spent positive` |
| 1032 | `e8e27dde` | `Rule` | `Arcsine Law` | `for the simple symmetric random walk P(last zero before time 2n is at 2k) = C(2k,k)*C(2n-2k,n-k)/4**n ~ 1/(pi*sqrt(k*(n - k))); the fraction of time spent positive converges to the arcsine distribution` |
| 1033 | `2b1d0871` | `Rule` | `Ballot Theorem` | `in an election where A gets a votes and B gets b < a votes, the probability A is strictly ahead throughout the count is (a - b)/(a + b)` |
| 1034 | `68ce8292` | `Rule` | `Strong Law of Large Numbers: X_i iid, E\|X_1\| < inf => S_n/n` | `E X_1 almost surely; for E\|X_1\| = inf, limsup \|S_n\|/n = inf a.s.` |
| 1035 | `c6d546f8` | `Rule` | `Central Limit Theorem and Donsker: (S_n - n*mu)/(sigma*sqrt(n))` | `N(0, 1); the path S_(floor(nt))/(sigma*sqrt(n)) -> Brownian motion in C[0, 1]` |
| 1036 | `cdf30352` | `Rule` | `Law of the Iterated Logarithm` | `limsup S_n/sqrt(2*n*ln ln n) = sigma, liminf = -sigma a.s. (Hartman-Wintner); the cluster set of S_n/sqrt(2 n ln ln n) is [-sigma, sigma]` |
| 1037 | `8cc6a215` | `Rule` | `Sparre Andersen / Spitzer Theory` | `P(S_1 > 0, ..., S_n > 0) = C(2n, n)/4**n for symmetric continuous steps (distribution-free); generating function exp(sum_(k) P(S_k > 0) x**k/k)` |
| 1038 | `340bbe83` | `Rule` | `Kolmogorov Zero-One Law` | `tail events of independent sequences have probability 0 or 1; {S_n converges}, {limsup S_n/n > c} are tail events` |
| 1039 | `6be437d5` | `Rule` | `Hewitt-Savage Zero-One Law` | `exchangeable events of iid sequences have probability 0 or 1` |
| 1040 | `5a4325e5` | `Rule` | `Three-Series Theorem` | `sum X_n of independent terms converges a.s. iff for some c: sum P(\|X_n\| > c) < inf, sum E[X_n; \|X_n\| <= c] converges, sum Var(X_n; \|X_n\| <= c) < inf` |
| 1041 | `8c501376` | `Rule` | `Kolmogorov's Maximal Inequality` | `P(max_(k<=n) \|S_k\| >= t) <= Var(S_n)/t**2 for independent mean-zero summands` |
| 1042 | `1eb95d91` | `Rule` | `Martingale` | `(M_n, F_n) with E\|M_n\| < inf, M_n F_n-measurable and E[M_(n+1) \| F_n] = M_n; sub/supermartingales with >= and <=` |
| 1043 | `4dde5b62` | `Rule` | `Martingale Examples` | `S_n of a fair walk; S_n**2 - n; e**(t*S_n)/(cosh t)**n; product of iid mean-1 factors; Polya urn fraction; likelihood ratios; Doob martingale E[X \| F_n]` |
| 1044 | `63a1133a` | `Rule` | `Doob's Decomposition` | `submartingale X_n = M_n + A_n with M martingale and A predictable nondecreasing (A_0 = 0); unique` |
| 1045 | `825bac6b` | `Rule` | `Optional Stopping Theorem` | `M martingale, T stopping time with E T < inf and bounded increments (or T bounded, or M uniformly integrable) => E M_T = E M_0` |
| 1046 | `54bcc4e0` | `Rule` | `Doob's Martingale Convergence Theorem` | `sup_n E M_n^+ < inf => M_n converges a.s. to an integrable M_inf; uniformly integrable martingales converge also in L**1; L**p-bounded (p > 1) converge in L**p` |
| 1047 | `12504147` | `Rule` | `Doob's Maximal Inequalities` | `P(max_(k<=n) M_k >= t) <= E M_n^+/t for submartingales; \|max_(k<=n) \|M_k\|\|_p <= (p/(p - 1))*\|M_n\|_p for p > 1` |
| 1048 | `e8e731c9` | `Rule` | `Azuma-Hoeffding Inequality` | `martingale with \|M_k - M_(k-1)\| <= c_k => P(M_n - M_0 >= t) <= exp(-t**2/(2*sum c_k**2))` |
| 1049 | `626fcaa7` | `Rule` | `Doob-Meyer and Quadratic Variation: for a square-integrable martingale <M>_n = sum E[(M_k - M_(k-1))**2 \| F_(k-1)] makes M**2 - <M> a martingale; M_n/<M>_n` | `0 a.s. on {<M>_inf = inf}` |
| 1050 | `88a169a6` | `Rule` | `Martingale Strong Law: sum E[(M_k - M_(k-1))**2]/k**2 < inf => M_n/n` | `0 a.s.` |
| 1051 | `c18bd648` | `Rule` | `Galton-Watson Process` | `Z_(n+1) = sum_(i=1..Z_n) xi_i with mean m; Z_n/m**n is a martingale converging a.s.; extinction probability q is the smallest root of f(q) = q (f offspring pgf); extinction a.s. iff m <= 1` |
| 1052 | `858c2341` | `Rule` | `Polya Urn` | `start with a red and b blue balls, add one ball of the drawn color; the fraction of red converges a.s. to a Beta(a, b) random variable` |
| 1053 | `cc768902` | `Rule` | `Markov Chain` | `P(X_(n+1) = j \| X_0..X_n) = P_(ij) with transition matrix P; n-step probabilities P**n; Chapman-Kolmogorov P**(m+n) = P**m*P**n` |
| 1054 | `c56edfce` | `Rule` | `Markov Chain Classification` | `states communicate if mutually reachable; recurrent if P(return) = 1, transient otherwise; positive recurrent if the expected return time is finite; period d(i) = gcd{n : P**n_(ii) > 0}` |
| 1055 | `0b392659` | `Rule` | `Stationary Distribution` | `pi = pi*P with sum pi_i = 1; for an irreducible chain it exists iff positive recurrent and then pi_i = 1/E_i[T_i] (unique)` |
| 1056 | `95727e30` | `Rule` | `Markov Chain Convergence Theorem: irreducible, aperiodic, positive recurrent => \|P**n(i, .) - pi\|_TV` | `0 for every start i; periodic chains converge in Cesaro mean` |
| 1057 | `456ef3bb` | `Rule` | `Perron-Frobenius for Stochastic Matrices` | `P irreducible and aperiodic => eigenvalue 1 is simple and dominates, \|P**n(i,j) - pi_j\| <= C*lambda_2**n with lambda_2 the second-largest eigenvalue modulus` |
| 1058 | `24d8991f` | `Rule` | `Ergodic Theorem for Markov Chains: irreducible positive recurrent => (1/n)*sum_(k<n) f(X_k)` | `sum_i pi_i*f(i) a.s. for every f in L**1(pi)` |
| 1059 | `34493bf9` | `Rule` | `Mixing Time and Spectral Gap` | `for reversible chains t_mix(eps) <= (1/gamma)*ln(1/(eps*pi_min)), gamma = 1 - lambda_2; lower bound t_mix >= (1/gamma - 1)*ln(1/(2*eps))` |
| 1060 | `63e38a47` | `Rule` | `Reversibility (Detailed Balance)` | `pi_i*P_ij = pi_j*P_ji => pi stationary; Metropolis-Hastings chains are constructed this way` |
| 1061 | `796dadfe` | `Rule` | `Absorbing Chains` | `fundamental matrix N = (I - Q)**(-1), expected steps to absorption t = N*1, absorption probabilities B = N*R` |
| 1062 | `46c522a7` | `Rule` | `Hitting Times and Commute Times` | `for a reversible chain E_i T_j + E_j T_i = 2*\|E\|*R_eff(i, j) (graph with effective resistance R_eff)` |
| 1063 | `bc9c0e3c` | `Rule` | `Cover Time Bounds` | `simple random walk on a connected graph has cover time <= 2*\|E\|*(\|V\| - 1); on the complete graph K_n it is (n - 1)*H_(n-1) ~ n*ln n` |
| 1064 | `3ad14012` | `Rule` | `Birkhoff Ergodic Theorem: T measure preserving, f in L**1 => (1/n)*sum_(k<n) f(T**k x)` | `E[f \| I] a.e. and in L**1; for ergodic T the limit is integral f dmu` |
| 1065 | `afbef8e5` | `Rule` | `von Neumann Mean Ergodic Theorem: (1/n)*sum_(k<n) U**k f` | `P f in L**2 (P projection onto invariant vectors)` |
| 1066 | `8ce9aa2e` | `Rule` | `Weyl Equidistribution Theorem (Discrepancy Form): x_n = {n*alpha} (alpha irrational) is equidistributed on [0, 1): (1/N)*sum_(n<=N) f(x_n)` | `integral(0..1) f for Riemann integrable f; discrepancy D_N = O((ln N)**(1 + eps)/N) for almost every alpha, D_N -> 0 for every irrational alpha` |
| 1067 | `22d20102` | `Rule` | `Kronecker Theorem and Weyl Criterion: (x_n) equidistributed mod 1 iff (1/N)*sum e**(2*pi*i*h*x_n)` | `0 for every integer h != 0` |
| 1068 | `ec394e29` | `Rule` | `Van der Corput Sequence` | `x_n = radical inverse of n in base b; star discrepancy D_N* <= C*ln N/N (optimal order for one-dimensional sequences); Halton and Sobol sequences have D_N* = O((ln N)**d/N) in d dimensions (low-discrepancy, quasi-Monte Carlo)` |
| 1069 | `0904d4b1` | `Rule` | `Koksma-Hlawka Inequality` | `\|(1/N)*sum f(x_n) - integral f\| <= V_HK(f)*D_N* with V_HK the Hardy-Krause variation` |
| 1070 | `91769fbd` | `Rule` | `Kakutani-Type and Rotation Sequences` | `{n*alpha}, {n**2*alpha} (Weyl for polynomials) equidistributed for irrational alpha; {log n} is not equidistributed mod 1` |
| 1071 | `75f77257` | `Rule` | `Benford's Law` | `for a_n = 2**n the leading digit d has asymptotic frequency log10(1 + 1/d) (equidistribution of n*log10 2 mod 1); also for n!, Fibonacci numbers and many geometric-type sequences` |
| 1072 | `1859a12a` | `Rule` | `Birkhoff Averages for the Logistic Map r = 4: (1/n)*sum f(x_k)` | `integral f(x)/(pi*sqrt(x*(1 - x))) dx for almost every x_0` |
| 1073 | `c2846b84` | `Rule` | `Stationary Process Limits` | `for stationary ergodic sequences the sample mean converges a.s. to E X; the CLT requires mixing (strong mixing with summable coefficients) and variance sigma**2 = sum_(k in Z) Cov(X_0, X_k)` |
| 1074 | `572dfd1e` | `Rule` | `Autoregressive Sequence` | `X_n = phi*X_(n-1) + eps_n with \|phi\| < 1 has stationary variance sigma**2/(1 - phi**2) and autocorrelation phi**k; unit root phi = 1 is the random walk` |
| 1075 | `ae5614e3` | `Rule` | `Moving Average Sequence` | `X_n = eps_n + theta*eps_(n-1) has autocorrelation theta/(1 + theta**2) at lag 1 and 0 beyond` |
| 1076 | `cf70b8cd` | `Rule` | `Branching and Coalescent Limits` | `Wright-Fisher frequencies converge to the Wright-Fisher diffusion; Kingman coalescent has pairwise coalescence rate 1 and expected time to the MRCA 2*(1 - 1/n)` |
| 1077 | `ee211c04` | `Rule` | `Stochastic Approximation (Robbins-Monro): x_(n+1) = x_n - a_n*(h(x_n) + noise_n), sum a_n = inf, sum a_n**2 < inf => x_n` | `root of h a.s. under standard conditions; a_n = c/n gives sqrt(n)*(x_n - x*) -> N(0, c**2*sigma**2/(2*c*h'(x*) - 1)) when 2*c*h'(x*) > 1` |
| 1078 | `b6c714e3` | `Rule` | `Kiefer-Wolfowitz and SPSA` | `finite-difference stochastic approximation for minimisation with a_n, c_n satisfying sum a_n = inf, sum a_n*c_n < inf, sum (a_n/c_n)**2 < inf` |
| 1079 | `4a596e7e` | `Rule` | `Stochastic Gradient Descent as a Markov Chain` | `x_(k+1) = x_k - eta*g(x_k, xi_k) is a time-homogeneous Markov chain; for constant eta the law of x_k converges to a stationary distribution around the minimiser with variance O(eta)` |


#### P14.C02 Stochastic Sequences Table  (leaves 1080..1121, 42 leaves)

| ord | key | kind | expression | limit / law / rate |
|---:|:---|:---|:---|:---|
| | | | **Random walks** | |
| 1080 | `ad7ac513` | `Row` | `simple symmetric random walk S_n, P(S_(2n) = 0)` | `C(2n, n)/4**n ~ 1/sqrt(pi*n); sum over n diverges, so the walk is recurrent in d = 1` |
| 1081 | `1516eaa2` | `Row` | `S_n/sqrt(n) for simple symmetric walk` | `N(0, 1) in distribution` |
| 1082 | `79bfe8ad` | `Row` | `E\|S_n\| for simple symmetric walk` | `sqrt(2*n/pi) (1 + O(1/n))` |
| 1083 | `22954354` | `Row` | `max_(k<=n) S_k / sqrt(n)` | `\|N(0, 1)\| in distribution (reflection principle)` |
| 1084 | `b356afca` | `Row` | `number of returns to 0 up to time 2n` | `~ sqrt(2n)*\|N(0,1)\| in distribution; expected number sqrt(4n/pi)` |
| 1085 | `868df315` | `Row` | `P(S_k > 0 for all 1 <= k <= 2n)` | `C(2n, n)/2**(2n + 1) ~ 1/(2*sqrt(pi*n))` |
| 1086 | `f5d74e70` | `Row` | `S_n for steps with mean mu > 0` | `S_n/n -> mu a.s.; S_n -> +inf a.s.` |
| 1087 | `d0dae5d4` | `Row` | `S_n for Cauchy steps` | `S_n/n has the same Cauchy law as X_1 (no LLN)` |
| 1088 | `79223419` | `Row` | `S_n for steps with infinite mean (Pareto alpha < 1)` | `S_n/n**(1/alpha) -> stable law of index alpha` |
| 1089 | `50651308` | `Row` | `E[T] for gambler's ruin with p = 1/2, start i, boundaries 0 and N` | `i*(N - i)` |
| 1090 | `0258b3e3` | `Row` | `P(simple walk hits +a before -b)` | `b/(a + b) (symmetric); martingale optional stopping` |
| 1091 | `8cce3fb3` | `Row` | `E[T] for symmetric walk to exit (-a, b)` | `a*b` |
| 1092 | `66836e76` | `Row` | `Brownian scaling limit of random walk` | `sqrt(n)**(-1)*S_(floor(nt)) -> B_t (Donsker)` |
| | | | **Markov chains** | |
| 1093 | `9f040595` | `Row` | `two-state chain P = [[1 - a, a], [b, 1 - b]]` | `pi = (b/(a + b), a/(a + b)); P**n(i, .) -> pi geometrically with ratio \|1 - a - b\|` |
| 1094 | `876dc270` | `Row` | `lazy random walk on the cycle Z/NZ` | `uniform stationary law, spectral gap (1 - cos(2*pi/N))/2 ~ pi**2/N**2, mixing time of order N**2` |
| 1095 | `0e06dd41` | `Row` | `random walk on hypercube {0,1}**d (lazy)` | `uniform; mixing time (1/2)*d*ln d, cutoff phenomenon` |
| 1096 | `1f8f8705` | `Row` | `riffle shuffle of 52 cards` | `seven shuffles needed for total variation distance < 1/2 (Bayer-Diaconis: (3/2)*log2 n)` |
| 1097 | `33a268eb` | `Row` | `top-to-random shuffle of n cards` | `mixing time n*ln n (coupon collector)` |
| 1098 | `08d9cdb2` | `Row` | `Ehrenfest urn with N balls` | `binomial(N, 1/2) stationary law; relaxation time N/2` |
| 1099 | `b4932dd8` | `Row` | `birth-death chain with rates p_i, q_i` | `pi_i proportional to prod_(j=1..i) p_(j-1)/q_j (detailed balance)` |
| 1100 | `5b7a9f85` | `Row` | `M/M/1 queue with rates lambda < mu` | `geometric stationary law pi_n = (1 - rho)*rho**n, rho = lambda/mu; E L = rho/(1 - rho)` |
| 1101 | `9bb41a8a` | `Row` | `PageRank chain P_alpha = alpha*P + (1 - alpha)*(1/n)*1*1**T` | `unique stationary vector; power iteration converges at rate alpha**k` |
| 1102 | `d384896c` | `Row` | `Metropolis chain for target pi with symmetric proposal` | `stationary pi (detailed balance); geometric ergodicity needs drift and minorisation` |
| 1103 | `ee66b9be` | `Row` | `Gibbs sampler on a Gaussian with correlation rho` | `converges geometrically with rate rho**2 per sweep` |
| | | | **Martingales and urns** | |
| 1104 | `ef69fcaf` | `Row` | `M_n = S_n**2 - n for simple walk` | `martingale; E M_n = 0` |
| 1105 | `f88d9093` | `Row` | `M_n = exp(t*S_n)/cosh(t)**n` | `positive martingale; converges a.s. to 0 for t != 0` |
| 1106 | `a0122de4` | `Row` | `Z_n/m**n for Galton-Watson with mean m > 1` | `converges a.s. to W with E W = 1 if E[xi log xi] < inf (Kesten-Stigum)` |
| 1107 | `cf903c4f` | `Row` | `Polya urn fraction of red balls from (a, b)` | `converges a.s. to Beta(a, b)` |
| 1108 | `d7005744` | `Row` | `likelihood ratio L_n = prod f_1(X_i)/f_0(X_i) under f_0` | `martingale converging a.s. to 0 (if f_1 != f_0)` |
| 1109 | `0363032e` | `Row` | `X_n = prod_(i<=n) U_i with E U = 1, U positive nondegenerate` | `converges a.s. to 0 although E X_n = 1 (not uniformly integrable)` |
| 1110 | `e8fbe83d` | `Row` | `Doob martingale E[X \| F_n]` | `converges a.s. and in L**1 to E[X \| F_inf] (Levy upward theorem)` |
| | | | **Ergodic averages and equidistribution** | |
| 1111 | `0c790a16` | `Row` | `(1/N)*sum_(n<=N) f({n*alpha}), alpha irrational` | `integral(0..1) f (f Riemann integrable)` |
| 1112 | `4912cd76` | `Row` | `(1/N)*sum_(n<=N) e**(2*pi*i*h*n*alpha)` | `(e**(2*pi*i*h*alpha*(N+1)) - e**(2*pi*i*h*alpha))/(N*(e**(2*pi*i*h*alpha) - 1)) = O(1/(N*\|\|h*alpha\|\|)) -> 0` |
| 1113 | `027bd03f` | `Row` | `leading digit of 2**n` | `digit d has frequency log10(1 + 1/d) (Benford)` |
| 1114 | `de221dba` | `Row` | `{sqrt(n)} (fractional parts)` | `equidistributed on [0, 1)` |
| 1115 | `c58a7ab5` | `Row` | `{n**2*alpha} (alpha irrational)` | `equidistributed (Weyl)` |
| 1116 | `f4511959` | `Row` | `{ln n}` | `not equidistributed (no limit distribution: the empirical measure oscillates)` |
| 1117 | `6e360672` | `Row` | `van der Corput sequence base 2` | `D_N* <= (1 + log2 N)/N (low discrepancy)` |
| 1118 | `a3356656` | `Row` | `(1/n)*sum_(k<n) 1_(A)(T**k x)` | `mu(A) for ergodic T and a.e. x` |
| 1119 | `6e8f4aa5` | `Row` | `Collatz-type orbit averages` | `no limit theorem known` |
| 1120 | `28f194b6` | `Row` | `Birkhoff average of x for the doubling map` | `1/2 for almost every x (frequency of binary digits)` |
| 1121 | `f5235df9` | `Row` | `Borel normal number theorem` | `almost every x has digit frequencies 1/b in every base b` |


### Part P15 — Q-SEQUENCES AND Q-ANALOGUES  (leaves 1122..1176)


#### P15.C01 q-Sequence Definitions  (leaves 1122..1143, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1122 | `33b08f65` | `Rule` | `q-Number: [n]_q = (1 - q**n)/(1 - q) = 1 + q + ... + q**(n-1); [n]_q` | `n as q -> 1; the symmetric form (q**(n/2) - q**(-n/2))/(q**(1/2) - q**(-1/2)) equals q**(-(n-1)/2)*[n]_q` |
| 1123 | `8c66c382` | `Rule` | `q-Factorial` | `[n]_q! = [1]_q [2]_q ... [n]_q = (q; q)_n/(1 - q)**n; [0]_q! = 1; [n]_q! = sum over permutations of n of q**inv(sigma)` |
| 1124 | `09a8e09b` | `Rule` | `q-Pochhammer Symbol` | `(a; q)_n = prod_(k=0..n-1) (1 - a*q**k); (a; q)_infinity = prod_(k>=0) (1 - a*q**k) for \|q\| < 1; (a; q)_(m+n) = (a; q)_m*(a*q**m; q)_n` |
| 1125 | `172e52a1` | `Rule` | `q-Binomial (Gaussian) Coefficient` | `[n, k]_q = (q; q)_n/((q; q)_k*(q; q)_(n-k)); a polynomial in q of degree k*(n - k) with nonnegative integer coefficients, palindromic and unimodal` |
| 1126 | `148fdaf2` | `Rule` | `Euler's Partition Generating Function` | `sum_n p(n)*q**n = 1/(q; q)_infinity = prod_(k>=1) 1/(1 - q**k) (\|q\| < 1)` |
| 1127 | `d7e67683` | `Rule` | `Geometric q-Series and Convergence` | `sum_(n>=0) q**n = 1/(1 - q) for \|q\| < 1; (a; q)_infinity converges absolutely for \|q\| < 1 and defines an analytic function of a` |
| 1128 | `725da48a` | `Rule` | `q-Sequences and Orthogonal Polynomials` | `q-Hermite, q-Laguerre, little q-Jacobi and Askey-Wilson polynomials satisfy three-term recurrences whose coefficients are q-numbers; Askey scheme (q-version) organises them` |
| 1129 | `d1d7f504` | `Rule` | `Rogers-Ramanujan Continued Fraction` | `R(q) = q**(1/5)/(1 + q/(1 + q**2/(1 + q**3/(1 + ...)))) = q**(1/5)*(q; q**5)_infinity*(q**4; q**5)_infinity/((q**2; q**5)_infinity*(q**3; q**5)_infinity)` |
| 1130 | `ab990b93` | `Rule` | `Basic Hypergeometric Series` | `r_phi_s(a_1, ..., a_r; b_1, ..., b_s; q, z) = sum_(n>=0) (a_1, ..., a_r; q)_n/((b_1, ..., b_s; q)_n*(q; q)_n)*((-1)**n*q**(n(n-1)/2))**(1 + s - r)*z**n` |
| 1131 | `4d4c9fda` | `Rule` | `Heine Transformations` | `2phi1(a, b; c; q, z) = ((b; q)_infinity*(a*z; q)_infinity)/((c; q)_infinity*(z; q)_infinity)*2phi1(c/b, z; a*z; q, b)` |
| 1132 | `ebdf6ffa` | `Rule` | `q-Analogue of the Binomial Theorem` | `sum_(n>=0) (a; q)_n/(q; q)_n*z**n = (a*z; q)_infinity/(z; q)_infinity for \|z\| < 1; a = q**(-N) gives the finite q-binomial theorem` |
| 1133 | `f9ebccf1` | `Rule` | `Cauchy Binomial Theorem` | `prod_(k=0..n-1) (1 + q**k*z) = sum_(k=0..n) q**(k*(k-1)/2)*[n, k]_q*z**k` |
| 1134 | `597c96e5` | `Rule` | `q-Lucas and Fibonacci Polynomials` | `q-analogues F_n(q), L_n(q) of Fibonacci and Lucas numbers (Carlitz, Schur) with F_n(1) = F_n; Schur's polynomials relate to Rogers-Ramanujan` |
| 1135 | `ab23fbe3` | `Rule` | `Heine Limit: q-hypergeometric series reduce to ordinary hypergeometric series as q` | `1 after the substitution (q**a; q)_n/(1 - q)**n -> (a)_n` |
| 1136 | `e28ba166` | `Rule` | `Modular Forms and q-Series` | `the Dedekind eta function eta(tau) = q**(1/24)*(q; q)_infinity with q = e**(2*pi*i*tau) satisfies eta(-1/tau) = sqrt(-i*tau)*eta(tau) and eta(tau + 1) = e**(pi*i/12)*eta(tau)` |
| 1137 | `ae15b11d` | `Rule` | `Ramanujan Tau as q-Series` | `Delta(tau) = q*(q; q)_infinity**24 = sum tau(n)*q**n; Jacobi: (q; q)_infinity**3 = sum_(n>=0) (-1)**n*(2n + 1)*q**(n(n+1)/2)` |
| 1138 | `faf85183` | `Rule` | `Lambert Series` | `sum_(n>=1) a_n*q**n/(1 - q**n) = sum_(m>=1) (sum_(d \| m) a_d)*q**m; with a_n = 1 gives the divisor function d(m), with a_n = n gives sigma(m), with a_n = mu(n) gives q` |
| 1139 | `b0b8f71d` | `Rule` | `Eisenstein Series` | `E_k(q) = 1 - (2k/B_k)*sum_(n>=1) sigma_(k-1)(n)*q**n (k even >= 4); E_4 = 1 + 240*sum sigma_3(n)*q**n, E_6 = 1 - 504*sum sigma_5(n)*q**n` |
| 1140 | `26142ad2` | `Rule` | `Theta Series` | `theta_3(q) = sum_(n in Z) q**(n**2) = (q**2; q**2)_infinity*(-q; q**2)_infinity**2; theta_3(q)**2 = 1 + 4*sum_(n>=1) (d_1(n) - d_3(n))*q**n (sums of two squares)` |
| 1141 | `b5ab44ab` | `Rule` | `q-Difference Equations` | `f(q*x) = A(x)*f(x); the q-exponential e_q(x) solves D_q e_q(x) = e_q(x); linear q-difference equations have meromorphic solutions (Birkhoff-Guenther theory)` |
| 1142 | `b4369f62` | `Rule` | `Quantum Calculus Limits` | `lim_(q->1-) D_q f(x) = f'(x) for differentiable f; lim_(q->1-) integral(0..a) f d_q x = integral(0..a) f dx for Riemann integrable f` |
| 1143 | `e197311a` | `Rule` | `q-Series Identities as Partition Bijections` | `Euler's distinct-equals-odd parts, Glaisher's theorem and Rogers-Ramanujan counting use Franklin's involution and Garsia-Milne bijections` |


#### P15.C02 q-Sequence Identities Table  (leaves 1144..1176, 33 leaves)

| ord | key | kind | expression | statement / values |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1144 | `485a0dc4` | `Row` | `Gaussian binomial [2, 1]_q` | `1 + q; value at q = 1 is C(2,1) = 2; palindromic of degree 1` |
| 1145 | `6cca885d` | `Row` | `Gaussian binomial [3, 1]_q` | `1 + q + q**2; value at q = 1 is C(3,1) = 3; palindromic of degree 2` |
| 1146 | `ff2d79da` | `Row` | `Gaussian binomial [4, 1]_q` | `1 + q + q**2 + q**3; value at q = 1 is C(4,1) = 4; palindromic of degree 3` |
| 1147 | `c230c5b1` | `Row` | `Gaussian binomial [4, 2]_q` | `1 + q + 2*q**2 + q**3 + q**4; value at q = 1 is C(4,2) = 6; palindromic of degree 4` |
| 1148 | `55557d50` | `Row` | `Gaussian binomial [5, 2]_q` | `1 + q + 2*q**2 + 2*q**3 + 2*q**4 + q**5 + q**6; value at q = 1 is C(5,2) = 10; palindromic of degree 6` |
| 1149 | `65d96af2` | `Row` | `Gaussian binomial [6, 3]_q` | `1 + q + 2*q**2 + 3*q**3 + 3*q**4 + 3*q**5 + 3*q**6 + 2*q**7 + q**8 + q**9; value at q = 1 is C(6,3) = 20; palindromic of degree 9` |
| 1150 | `53d4205a` | `Row` | `Galois numbers G_n(q) = sum_k [n, k]_q (number of subspaces of F_q**n), q = 2` | `1, 2, 5, 16, 67, 374, 2825, ... (n = 0, 1, ...); q = 3: 1, 2, 6, 28, 212, ...; G_n(1) = 2**n` |
| 1151 | `65665656` | `Row` | `q-Fibonacci (Carlitz-Schur) F_n(q) = F_(n-1)(q) + q**(n-2)*F_(n-2)(q), F_0 = 0, F_1 = 1` | `F_3 = 1 + q, F_4 = 1 + q + q**2, F_5 = 1 + q + q**2 + q**3 + q**4, F_6 = 1 + q + q**2 + q**3 + 2*q**4 + q**5 + q**6; F_n(1) = F_n (Fibonacci)` |
| 1152 | `b7b4c082` | `Row` | `(q; q)_infinity = prod_(k>=1) (1 - q**k) (Euler function)` | `1 - q - q**2 + q**5 + q**7 - q**12 - q**15 + q**22 + q**26 - ... = sum_(k in Z) (-1)**k*q**(k*(3k - 1)/2) (Euler pentagonal number theorem)` |
| 1153 | `8bbde4aa` | `Row` | `1/(q; q)_infinity` | `sum p(n)*q**n = 1 + q + 2q**2 + 3q**3 + 5q**4 + 7q**5 + 11q**6 + 15q**7 + 22q**8 + 30q**9 + 42q**10 + ...` |
| 1154 | `2b1823e0` | `Row` | `prod_(k>=1) (1 + q**k)` | `sum q(n)*q**n = 1 + q + q**2 + 2q**3 + 2q**4 + 3q**5 + 4q**6 + 5q**7 + 6q**8 + 8q**9 + ... (partitions into distinct parts = odd parts)` |
| 1155 | `96fce35a` | `Row` | `Jacobi theta identity at z = 1` | `prod_(n>=1) (1 - q**(2n))*(1 + q**(2n-1))**2 = sum_(n in Z) q**(n**2) = 1 + 2q + 2q**4 + 2q**9 + ...` |
| 1156 | `f56d9e0a` | `Row` | `Rogers-Ramanujan identity (first)` | `sum_(n>=0) q**(n**2)/(q; q)_n = prod_(k>=0) 1/((1 - q**(5k+1))*(1 - q**(5k+4))) = 1 + q + q**2 + q**3 + 2q**4 + 2q**5 + 3q**6 + ...: partitions with parts differing by at least 2 = partitions into parts = 1, 4 mod 5` |
| 1157 | `ba982b16` | `Row` | `Rogers-Ramanujan identity (second)` | `sum_(n>=0) q**(n**2 + n)/(q; q)_n = prod_(k>=0) 1/((1 - q**(5k+2))*(1 - q**(5k+3))): partitions with parts >= 2 differing by at least 2 = partitions into parts = 2, 3 mod 5` |
| 1158 | `aa4872cf` | `Row` | `Euler identity for the q-exponential e_q(z)` | `sum_(n>=0) z**n/(q; q)_n = 1/(z; q)_infinity (\|q\| < 1, \|z\| < 1)` |
| 1159 | `757a3703` | `Row` | `Euler identity for the second q-exponential E_q(z)` | `sum_(n>=0) q**(n*(n-1)/2)*z**n/(q; q)_n = (-z; q)_infinity` |
| 1160 | `c953272c` | `Row` | `q-binomial theorem (finite)` | `prod_(k=0..n-1) (1 + q**k*z) = sum_(k=0..n) q**(k*(k-1)/2)*[n, k]_q*z**k (Gauss)` |
| 1161 | `00506556` | `Row` | `q-Vandermonde convolution` | `[m + n, r]_q = sum_k [m, k]_q*[n, r - k]_q*q**((m - k)*(r - k))` |
| 1162 | `58b062ba` | `Row` | `q-Pascal recurrences` | `[n, k]_q = [n-1, k-1]_q + q**k*[n-1, k]_q = q**(n-k)*[n-1, k-1]_q + [n-1, k]_q` |
| 1163 | `fa548bf5` | `Row` | `q-binomial product formula` | `[n, k]_q = (q; q)_n/((q; q)_k*(q; q)_(n-k)) = prod_(j=1..k) (1 - q**(n - k + j))/(1 - q**j)` |
| 1164 | `31545d2b` | `Row` | `Limit q -> 1` | `[n]_q = (1 - q**n)/(1 - q) -> n; [n]_q! -> n!; [n, k]_q -> C(n, k); (q**a; q)_n/(1 - q)**n -> (a)_n (Pochhammer rising factorial); q-exponential e_q(z*(1 - q)) -> e**z` |
| 1165 | `63325782` | `Row` | `Jacobi triple product` | `sum_(n in Z) z**n*q**(n**2) = prod_(m>=1) (1 - q**(2m))*(1 + z*q**(2m-1))*(1 + q**(2m-1)/z) (\|q\| < 1, z != 0)` |
| 1166 | `81acd4d5` | `Row` | `Euler pentagonal recurrence` | `p(n) = p(n-1) + p(n-2) - p(n-5) - p(n-7) + p(n-12) + p(n-15) - ...; the exponents are the generalised pentagonal numbers k(3k -+ 1)/2` |
| 1167 | `23079174` | `Row` | `q-Catalan (Carlitz-Riordan) C_n(q) = sum_(k=0..n-1) q**((k+1)*(n-k-1))*C_k(q)*C_(n-k-1)(q), C_0 = 1` | `C_n(1) = C_n; C_n(q) = sum over Dyck paths of q**(area statistic); first values C_0 = C_1 = 1, C_2 = 1 + q, C_3 = 1 + q + 2*q**2 + q**3 (Carlitz-Riordan convention)` |
| 1168 | `465c49b3` | `Row` | `MacMahon q-analogue of n!` | `[n]_q! = prod_(k=1..n) (1 - q**k)/(1 - q) = sum_(sigma in S_n) q**inv(sigma) (inversion generating function); majorindex has the same distribution (MacMahon)` |
| 1169 | `d15f121e` | `Row` | `Gaussian polynomial as partition generating function` | `[m + n, n]_q = sum_(lambda in box m x n) q**\|lambda\| (partitions fitting inside an m x n rectangle); coefficients are unimodal (Sylvester) and sum to C(m + n, n)` |
| 1170 | `bdc0e4b0` | `Row` | `q-Gamma function` | `Gamma_q(x) = (q; q)_infinity/(q**x; q)_infinity*(1 - q)**(1 - x) (0 < q < 1) satisfies Gamma_q(x + 1) = [x]_q*Gamma_q(x) and Gamma_q(x) -> Gamma(x) as q -> 1-` |
| 1171 | `3b867089` | `Row` | `q-derivative and q-integral` | `D_q f(x) = (f(q*x) - f(x))/((q - 1)*x) -> f'(x); D_q x**n = [n]_q*x**(n-1); integral(0..a) f(x) d_q x = (1 - q)*a*sum_(k>=0) q**k*f(a*q**k) (Jackson integral)` |
| 1172 | `6d22837b` | `Row` | `q-Taylor and q-binomial series` | `(1 - z)**(-a)-analogue: sum_(n>=0) (a; q)_n/(q; q)_n*z**n = (a*z; q)_infinity/(z; q)_infinity (q-binomial theorem, \|z\| < 1)` |
| 1173 | `aa51da36` | `Row` | `Heine hypergeometric series 2phi1` | `2phi1(a, b; c; q, z) = sum_(n>=0) (a; q)_n*(b; q)_n/((c; q)_n*(q; q)_n)*z**n; Gauss summation at z = c/(a*b): (c/a; q)_infinity*(c/b; q)_infinity/((c; q)_infinity*(c/(a*b); q)_infinity)` |
| 1174 | `0f9999ba` | `Row` | `Ramanujan partition congruence generating functions` | `sum p(5n + 4)*q**n = 5*prod (1 - q**(5k))**5/(1 - q**k)**6; hence p(5n + 4) = 0 mod 5` |
| 1175 | `02b8c1a5` | `Row` | `Number of F_q-points and subspaces` | `the number of k-dimensional subspaces of F_q**n (q a prime power) is [n, k]_q; the number of invertible n x n matrices is q**(n(n-1)/2)*prod_(k=1..n) (q**k - 1)` |
| 1176 | `18313917` | `Row` | `q-Lucas theorem at roots of unity` | `for omega a primitive d-th root of unity, [n, k]_omega = C(floor(n/d), floor(k/d))*[n mod d, k mod d]_omega` |


### Part P16 — SEQUENCES IN MACHINE LEARNING AND OPTIMIZATION  (leaves 1177..1443)


#### P16.C01 Machine-Learning Sequence Rules  (leaves 1177..1230, 54 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1177 | `a987b8ad` | `Rule` | `Learning-Rate Schedule` | `a sequence eta_t > 0 used by an iterative optimiser; common families constant, step decay, exponential decay, polynomial decay, cosine annealing, inverse square root, linear warmup then decay` |
| 1178 | `3e6bd28c` | `Rule` | `Robbins-Monro Conditions` | `sum_t eta_t = inf and sum_t eta_t**2 < inf guarantee convergence of stochastic approximation; satisfied by eta_t = c/t**alpha for 1/2 < alpha <= 1` |
| 1179 | `ecffee3a` | `Rule` | `Harmonic Step Sizes: eta_t = c/t gives sum eta_t = c*H_T ~ c*ln T` | `inf and sum eta_t**2 = c**2*zeta(2) = c**2*pi**2/6 < inf` |
| 1180 | `fa541739` | `Rule` | `Polynomial Step Sizes` | `eta_t = c/t**alpha: sum_(t<=T) t**(-alpha) ~ T**(1-alpha)/(1 - alpha) (alpha < 1), ~ ln T (alpha = 1), converges (alpha > 1); sum of squares converges iff alpha > 1/2` |
| 1181 | `98e7d1e6` | `Rule` | `Constant Step Size` | `eta_t = eta violates sum eta_t**2 < inf; iterates of SGD hover around the optimum with stationary variance O(eta*sigma**2/mu)` |
| 1182 | `c231e2b1` | `Rule` | `Step-Decay Schedule` | `eta_t = eta_0*gamma**floor(t/s); piecewise constant; sum_(t<=T) eta_t = O(eta_0*s/(1 - gamma)) for gamma < 1 (finite total movement)` |
| 1183 | `39ee9a6e` | `Rule` | `Exponential Decay` | `eta_t = eta_0*gamma**t has sum eta_t = eta_0/(1 - gamma) < inf: the iterates cannot travel further than (G*eta_0)/(1 - gamma) from the start` |
| 1184 | `58335e69` | `Rule` | `Inverse Square-Root Schedule (Transformers)` | `eta_t = eta_0*min(t/T_w, sqrt(T_w/t)) with warmup length T_w; sum eta_t diverges, sum eta_t**2 ~ eta_0**2*T_w*ln(T/T_w) diverges logarithmically` |
| 1185 | `795fc1ff` | `Rule` | `Cosine Annealing` | `eta_t = eta_min + (eta_max - eta_min)*(1 + cos(pi*t/T))/2, decreasing from eta_max to eta_min over t in [0, T]; warm restarts reset t every period` |
| 1186 | `33446ba0` | `Rule` | `Linear Warmup` | `eta_t = eta_max*min(1, t/T_w); avoids early instability of adaptive methods (variance of second-moment estimate)` |
| 1187 | `b8a75f1a` | `Rule` | `One-Cycle and Triangular Policies` | `eta cycles linearly between bounds eta_min and eta_max with step length s; used with momentum cycled in the opposite direction` |
| 1188 | `52a9cb4b` | `Rule` | `Exponential Moving Average (EMA)` | `m_t = beta*m_(t-1) + (1 - beta)*g_t, m_0 = 0; m_t = (1 - beta)*sum_(k=1..t) beta**(t-k)*g_k; effective window 1/(1 - beta); weights sum to 1 - beta**t` |
| 1189 | `ff5cb977` | `Rule` | `EMA Bias Correction` | `m_hat_t = m_t/(1 - beta**t) makes the weights sum to 1; m_hat_1 = g_1; for constant gradients m_hat_t = g exactly` |
| 1190 | `cb2e0354` | `Rule` | `Debiased EMA Variance: for iid g_t with variance sigma**2 the variance of m_t is sigma**2*(1 - beta)/(1 + beta)*(1 - beta**(2t))` | `sigma**2*(1 - beta)/(1 + beta)` |
| 1191 | `10301344` | `Rule` | `Momentum (Heavy Ball)` | `v_(t+1) = beta*v_t + g_t, x_(t+1) = x_t - eta*v_(t+1) (Polyak); with constant gradient g the velocity converges to g/(1 - beta): effective step eta/(1 - beta)` |
| 1192 | `c6b9ae68` | `Rule` | `Heavy-Ball on Quadratics` | `optimal parameters eta = 4/(sqrt(L) + sqrt(mu))**2, beta = ((sqrt(L) - sqrt(mu))/(sqrt(L) + sqrt(mu)))**2 give rate (sqrt(kappa) - 1)/(sqrt(kappa) + 1) per iteration` |
| 1193 | `5ff1a103` | `Rule` | `Nesterov Momentum` | `v_(t+1) = beta*v_t - eta*grad f(x_t + beta*v_t), x_(t+1) = x_t + v_(t+1); optimal O(1/t**2) for convex L-smooth f` |
| 1194 | `d7fd1402` | `Rule` | `Adam` | `m_t = beta_1*m_(t-1) + (1 - beta_1)*g_t, v_t = beta_2*v_(t-1) + (1 - beta_2)*g_t**2, update x_t = x_(t-1) - eta*m_hat_t/(sqrt(v_hat_t) + eps) with bias corrections m_hat_t = m_t/(1 - beta_1**t), v_hat_t = v_t/(1 - beta_2**t)` |
| 1195 | `d1064b20` | `Rule` | `Adam Bias-Correction Factors: 1/(1 - beta_1**t) and 1/(1 - beta_2**t) equal 10 and 1000 at t = 1 for beta_1 = 0.9, beta_2 = 0.999 and tend to 1 as t` | `inf (about 1 + beta**t for large t)` |
| 1196 | `6854c04f` | `Rule` | `Adam Update Bound (Kingma-Ba)` | `the bias-corrected step satisfies \|m_hat_t/sqrt(v_hat_t)\| <= (1 - beta_1)/sqrt(1 - beta_2) when (1 - beta_1) > sqrt(1 - beta_2), and <= 1 otherwise; so the per-coordinate step is bounded by eta times these constants` |
| 1197 | `6d8b034d` | `Rule` | `Adam Divergence (Reddi et al.)` | `Adam with constant beta_2 can fail to converge on simple convex problems; AMSGrad uses v_hat_t = max(v_hat_(t-1), v_t) to restore monotone second moments` |
| 1198 | `01feb6df` | `Rule` | `RMSprop and Adagrad` | `Adagrad v_t = sum_(k<=t) g_k**2, step eta*g_t/sqrt(v_t + eps) (effective rate eta/sqrt(t) for iid gradients); RMSprop replaces the sum by an EMA so the effective rate does not vanish` |
| 1199 | `fb80582a` | `Rule` | `Adagrad Regret` | `for convex losses with bounded gradients regret R_T = O(sqrt(T)) coordinatewise: sum_(t<=T) g_t**2/sqrt(sum_(k<=t) g_k**2) <= 2*sqrt(sum_(t<=T) g_t**2)` |
| 1200 | `92ab79c9` | `Rule` | `Weight Decay and L2 Regularisation` | `decoupled weight decay x_(t+1) = (1 - eta*lambda)*x_t - eta*update; the multiplier (1 - eta*lambda)**t decays exponentially: after t steps the contribution of x_0 is scaled by (1 - eta*lambda)**t ~ e**(-eta*lambda*t)` |
| 1201 | `0e3bda88` | `Rule` | `Polyak-Ruppert Averaging` | `x_bar_T = (1/T)*sum_(t<=T) x_t with eta_t = c*t**(-alpha), 1/2 < alpha < 1 attains the optimal asymptotic covariance H**(-1)*Sigma*H**(-1)/T` |
| 1202 | `a9a9a41c` | `Rule` | `Exponential Moving Average of Weights (Model EMA)` | `theta_ema <- decay*theta_ema + (1 - decay)*theta; decay 0.999 averages over about 1000 steps; stabilises generalisation` |
| 1203 | `42813b69` | `Rule` | `SGD Convergence Rates` | `convex L-smooth: E f(x_bar_T) - f* = O(1/sqrt(T)) with eta ~ 1/sqrt(T); strongly convex: O(1/T) with eta_t ~ 1/(mu*t); constant eta gives linear convergence to a noise ball of radius O(eta)` |
| 1204 | `eb7b8f2c` | `Rule` | `Gradient Descent Rates` | `L-smooth convex: f(x_T) - f* <= L*\|x_0 - x*\|**2/(2T) (eta = 1/L); mu-strongly convex: \|x_T - x*\|**2 <= (1 - mu/L)**T*\|x_0 - x*\|**2` |
| 1205 | `0879789d` | `Rule` | `Sum of Learning Rates and Distance Travelled` | `\|x_T - x_0\| <= G*sum_(t<T) eta_t for gradients bounded by G; schedules with finite sum limit how far the iterate can move` |
| 1206 | `847f3f09` | `Rule` | `Loss Curve Sequences` | `validation losses typically follow a power law L(t) ~ L_inf + a*t**(-b); Chinchilla form L(N, D) = E + A/N**alpha + B/D**beta in parameters N and tokens D` |
| 1207 | `bf6deebf` | `Rule` | `Scaling-Law Limits: as N, D` | `inf the loss approaches the irreducible entropy E; compute-optimal allocations N_opt ~ C**a, D_opt ~ C**b with a + b = 1` |
| 1208 | `bf38dfe8` | `Rule` | `Training Sequence of Weights` | `W_t in R**(d x d) under gradient flow with small initialisation shows sequential saddle-to-saddle learning of singular modes (Saxe et al.): mode i is learned at time ~ (1/(s_i))*ln(s_i/u_0)` |
| 1209 | `ccc3a5c8` | `Rule` | `Lottery Ticket and Pruning Sequences` | `iterative magnitude pruning keeps a fraction (1 - p)**k of weights after k rounds of pruning rate p` |
| 1210 | `1cd4af78` | `Rule` | `Quantisation Error Sequence` | `b-bit uniform quantisation has error <= Delta/2 with step Delta = range/(2**b - 1), mean squared error Delta**2/12; error halves per additional bit` |
| 1211 | `353a2820` | `Rule` | `Beam Search and Sampling Sequences` | `sequence log-probabilities sum_t log p(y_t \| y_<t) decrease with length; length normalisation divides by T**alpha` |
| 1212 | `8a2a6172` | `Rule` | `Temperature Sampling Sequences: softmax(z/T) with T` | `0 concentrates on argmax (greedy decoding); T -> inf gives uniform; top-p / top-k truncations restrict support` |
| 1213 | `f535bd29` | `Rule` | `Attention Weight Sequences` | `softmax(q.k_i/sqrt(d)) are positive and sum to 1; as the scale grows the attention becomes one-hot on the maximal score (hard attention); entropy bounded by ln n` |
| 1214 | `a6ca6cec` | `Rule` | `Positional Encoding Sequences` | `sin(pos/10000**(2i/d)), cos(pos/10000**(2i/d)): geometric progression of wavelengths from 2*pi to 10000*2*pi; relative offsets are rotations (linear maps) of the encoding` |
| 1215 | `e24ce3b2` | `Rule` | `Discount Sequences in Reinforcement Learning` | `return G_t = sum_(k>=0) gamma**k*r_(t+k) with 0 <= gamma < 1 is a geometric series bounded by r_max/(1 - gamma); effective horizon 1/(1 - gamma)` |
| 1216 | `2d2bf446` | `Rule` | `Bellman Iteration as a Contraction` | `value iteration V_(k+1) = T V_k with \|T V - T W\|_inf <= gamma*\|V - W\|_inf converges linearly to V*; error \|V_k - V*\|_inf <= gamma**k*\|V_0 - V*\|_inf` |
| 1217 | `b255676b` | `Rule` | `Temporal-Difference Step Sizes` | `Q-learning converges a.s. if sum alpha_t(s, a) = inf and sum alpha_t(s, a)**2 < inf for every state-action pair and all pairs are visited infinitely often` |
| 1218 | `eb4ef240` | `Rule` | `Eligibility Traces` | `e_t = gamma*lambda*e_(t-1) + grad v; the lambda-return is an exponentially weighted average of n-step returns with weights (1 - lambda)*lambda**(n-1)` |
| 1219 | `e14bf9c9` | `Rule` | `GAE Weights` | `advantage estimator A_t = sum_(l>=0) (gamma*lambda)**l*delta_(t+l) with delta_t = r_t + gamma*V(s_(t+1)) - V(s_t); an exponentially weighted sum, effective horizon 1/(1 - gamma*lambda)` |
| 1220 | `279f2057` | `Rule` | `Cumulative Regret Sequences` | `UCB has regret O(sqrt(K*T*ln T)) (gap-free) and O(sum ln T/Delta_i) (gap-dependent); Thompson sampling has comparable bounds; exponential weights regret O(sqrt(T*ln K))` |
| 1221 | `9bbc74dd` | `Rule` | `Exponential-Weights (Hedge) Update` | `w_(t+1, i) = w_(t, i)*e**(-eta*loss_(t,i)); regret <= ln K/eta + eta*T/8 for losses in [0, 1]; optimal eta = sqrt(8*ln K/T) gives sqrt(T*ln(K)/2)` |
| 1222 | `ccea3655` | `Rule` | `Online Gradient Descent Regret` | `eta_t = D/(G*sqrt(t)) gives regret <= (3/2)*D*G*sqrt(T) for convex G-Lipschitz losses on a domain of diameter D` |
| 1223 | `570a281a` | `Rule` | `Stochastic Gradient Langevin Dynamics` | `x_(t+1) = x_t - eta_t*grad f + sqrt(2*eta_t)*noise with sum eta_t = inf and sum eta_t**2 < inf samples the posterior asymptotically (Welling-Teh)` |
| 1224 | `f5ded195` | `Rule` | `Diffusion Model Noise Schedules` | `forward process x_t = sqrt(abar_t)*x_0 + sqrt(1 - abar_t)*eps with abar_t = prod_(s<=t) (1 - beta_s); linear beta_t from 1e-4 to 0.02 gives abar_T ~ 4e-5 for T = 1000; cosine schedule abar_t = cos**2((t/T + s)/(1 + s)*pi/2)/cos**2(s/(1 + s)*pi/2)` |
| 1225 | `2c9670d4` | `Rule` | `Signal-to-Noise Ratio Sequence` | `SNR(t) = abar_t/(1 - abar_t) decreases monotonically from large values to about 0; log-SNR is the natural time variable in continuous-time diffusion` |
| 1226 | `3c92ce1c` | `Rule` | `Batch Norm Running Statistics: running mean mu_t = (1 - m)*mu_(t-1) + m*mu_batch (EMA with momentum m); converges to the population mean as t` | `inf when batches are iid` |
| 1227 | `7d8d6247` | `Rule` | `Initialisation Variance Sequences` | `Xavier variance 2/(n_in + n_out), He variance 2/n_in keep activation variance constant across layers; layer-wise variance obeys q_(l+1) = sigma_w**2*E[phi(sqrt(q_l)*z)**2] + sigma_b**2` |
| 1228 | `348884db` | `Rule` | `Vanishing and Exploding Sequences` | `norms of back-propagated gradients \|J_l ... J_1\| behave like lambda_max**l: decay (lambda < 1) or growth (lambda > 1) geometrically; residual connections give J = I + small` |
| 1229 | `b3ed8cea` | `Rule` | `Loss Spikes and Gradient Clipping: clipping g_t` | `g_t*min(1, c/\|g_t\|) bounds the step size by eta*c and preserves direction` |
| 1230 | `783775db` | `Rule` | `Training Sequence Metrics` | `perplexity = exp(mean negative log-likelihood); bits per character = ln-loss/ln 2; both are monotone transforms of the cross-entropy sequence` |


#### P16.C02 Machine-Learning Sequences Table  (leaves 1231..1255, 25 leaves)

| ord | key | kind | expression | value / limit / bound |
|---:|:---|:---|:---|:---|
| | | | **General** | |
| 1231 | `a365066b` | `Row` | `Adam bias-correction factors 1/(1 - beta_1**t), beta_1 = 0.9 for t = 1, 2, 3, 10, 50` | `10.0000, 5.2632, 3.6900, 1.5353, 1.0052 -> 1` |
| 1232 | `fa3ba7fe` | `Row` | `Adam bias-correction factors 1/(1 - beta_2**t), beta_2 = 0.999 for t = 1, 10, 100, 1000, 10000` | `1000.0000, 100.4508, 10.5033, 1.5815, 1.0000 -> 1` |
| 1233 | `4594ca88` | `Row` | `Adam bias-corrected first moment for constant gradient g, m_0 = 0` | `m_t = (1 - beta_1**t)*g so m_hat_t = g for every t >= 1 (exact)` |
| 1234 | `0c52f0fc` | `Row` | `Adam second moment with g_t = g constant` | `v_t = (1 - beta_2**t)*g**2 and v_hat_t = g**2 for every t; the Adam step is eta*g/(\|g\| + eps)` |
| 1235 | `199125b1` | `Row` | `EMA weights (1 - beta)*beta**(t - k), beta = 0.9, window of the last 10 steps` | `sum_(j=0..9) (1 - beta)*beta**j = 1 - beta**10 = 0.6513 of total mass; half-life ln(2)/ln(1/beta) = 6.58 steps` |
| 1236 | `0b0f2e61` | `Row` | `EMA effective sample size N_eff = (sum w)**2/sum w**2` | `(1 + beta)/(1 - beta) as t -> inf (beta = 0.9 gives 19; beta = 0.999 gives 1999)` |
| 1237 | `90f9853b` | `Row` | `Warmup + inverse square root schedule at t = T_w, 4*T_w, 100*T_w` | `eta_0*(1, 1/2, 1/10) (value eta_0*sqrt(T_w/t) after warmup)` |
| 1238 | `d5fc71bc` | `Row` | `Harmonic partial sums of eta_t = 1/t` | `sum_(t<=T) 1/t = H_T: H_10 = 2.9290, H_100 = 5.1874, H_1000 = 7.4855, H_(10**6) = 14.3927; grows like ln T + 0.5772` |
| 1239 | `58fb393c` | `Row` | `Sum of squares of harmonic steps` | `sum_(t=1..inf) 1/t**2 = pi**2/6 = 1.6449340668...; tail sum_(t>T) 1/t**2 ~ 1/T` |
| 1240 | `3135ab88` | `Row` | `Sum of eta_t = t**(-alpha) for alpha = 1/2, 2/3, 1, 3/2` | `T**(1/2)*2, 3*T**(1/3), ln T + gamma_E, zeta(3/2) = 2.6124 (converges): divergent for alpha <= 1, convergent for alpha > 1` |
| 1241 | `13c3a50e` | `Row` | `Step decay eta_t = eta_0*gamma**floor(t/s), gamma = 0.1, s = 30 epochs` | `total learning rate mass sum ~ eta_0*s/(1 - gamma) = 33.3*eta_0 (finite)` |
| 1242 | `b0a3b3f7` | `Row` | `Cosine schedule eta_t = (eta_max/2)*(1 + cos(pi*t/T))` | `eta_0 = eta_max, eta_(T/2) = eta_max/2, eta_T = 0; average over [0, T] is eta_max/2; derivative zero at both ends` |
| 1243 | `27b7b37f` | `Row` | `Discounted return with constant reward r and discount gamma` | `G = r/(1 - gamma); gamma = 0.99 gives horizon 100, gamma = 0.999 gives 1000; truncated at H steps: r*(1 - gamma**H)/(1 - gamma)` |
| 1244 | `2d4f5d5b` | `Row` | `Value iteration contraction error` | `\|V_k - V*\|_inf <= gamma**k*\|V_0 - V*\|_inf; reaching accuracy eps needs k >= ln(\|V_0 - V*\|/eps)/ln(1/gamma) ~ ln(1/eps)/(1 - gamma) iterations` |
| 1245 | `5f5c0321` | `Row` | `GD on f(x) = (1/2)*lambda*x**2 with step eta` | `x_t = (1 - eta*lambda)**t*x_0: converges iff 0 < eta*lambda < 2; fastest at eta*lambda = 1 (one step); oscillates for 1 < eta*lambda < 2` |
| 1246 | `a57a79b7` | `Row` | `GD with momentum on f(x) = (1/2)*lambda*x**2` | `x_(t+1) = (1 + beta - eta*lambda)*x_t - beta*x_(t-1); characteristic roots modulus sqrt(beta) when (1 + beta - eta*lambda)**2 < 4*beta (critical damping at equality): rate sqrt(beta)` |
| 1247 | `aac502b6` | `Row` | `Heavy-ball optimal rate for condition number kappa` | `(sqrt(kappa) - 1)/(sqrt(kappa) + 1) per step versus (kappa - 1)/(kappa + 1) for gradient descent; kappa = 100 gives 0.818 vs 0.980` |
| 1248 | `21cb533c` | `Row` | `Hedge (exponential weights) regret bound` | `R_T <= ln(K)/eta + eta*T/8; eta = sqrt(8*ln(K)/T) gives R_T <= sqrt(T*ln(K)/2)` |
| 1249 | `0c5c528a` | `Row` | `Diffusion alpha-bar for a linear beta schedule 1e-4 to 0.02 over T = 1000` | `abar_T = prod (1 - beta_t) ~ 4.0e-5; abar_(T/2) ~ 0.0786; sqrt(abar_T) ~ 0.0064: almost pure noise at t = T` |
| 1250 | `e24d3492` | `Row` | `Quantisation: b-bit uniform quantiser with range R` | `step Delta = R/(2**b - 1); error <= Delta/2; MSE = Delta**2/12; SQNR ~ 6.02*b + 1.76 dB for a full-scale sinusoid` |
| 1251 | `2babd654` | `Row` | `Positional encoding wavelengths 2*pi*10000**(2i/d), i = 0..d/2 - 1` | `geometric progression from 2*pi to nearly 2*pi*10000; ratio 10000**(2/d) between consecutive frequencies` |
| 1252 | `97bf6915` | `Row` | `Xavier / He initialisation variances` | `Var(W) = 2/(n_in + n_out) (Glorot, tanh/linear), 2/n_in (He, ReLU); keeps Var(a_(l+1)) = Var(a_l) to first order` |
| 1253 | `b851f1c3` | `Row` | `Chinchilla scaling law` | `L(N, D) = E + A/N**alpha + B/D**beta with fitted alpha ~ 0.34, beta ~ 0.28, E ~ 1.69 (Hoffmann et al.); compute-optimal N and D scale roughly equally with compute` |
| 1254 | `b5089780` | `Row` | `Label smoothing / softmax temperature sequences` | `softmax(z/T) entropy increases monotonically in T from 0 (T -> 0) to ln n (T -> inf)` |
| | | | **Rules** | |
| 1255 | `da2787ef` | `Rule` | `==== FALLBACK AND APPROXIMATION METHODS` | `SEQUENCES ====` |


#### P16.C03 Sequence Fallback Diagnosis and Method Selection  (leaves 1256..1265, 10 leaves)

| ord | key | kind | expression | method and decision rule |
|---:|:---|:---|:---|:---|
| | | | **Decide which fallback applies** | |
| 1256 | `e473eb79` | `Row` | `Exact terms (integers or rationals), no known rule` | `try in order: constant-recursive guess by Berlekamp-Massey, P-recursive guess by Hankel/Beckermann-Labahn, algebraic or D-finite guess, automatic-sequence kernel test, OEIS-style lookup of differences and transforms, integer relation among the limit constants` |
| 1257 | `ea0f8848` | `Row` | `Floating terms of a convergent sequence` | `classify convergence by the ratio probe, then extrapolate with the transformation of that class (below), then identify the limit by PSLQ/LLL` |
| 1258 | `645273d7` | `Row` | `Terms of a divergent sequence` | `fit growth law n**g*c**n (ratio method), exp-polylog growth by log-log fits, or Borel/Pade on the generating function (see series catalog)` |
| 1259 | `ad1f21b1` | `Row` | `Chaotic, pseudorandom or noisy sequence` | `Lyapunov exponent, correlation dimension, spectral test, statistical test batteries (Statistical and Pseudorandom Diagnostics chapter)` |
| | | | **Convergence-class probe on d_n = s_(n+1) - s_n** | |
| 1260 | `3199df99` | `Row` | `ratio d_n/d_(n-1) -> q, abs(q) < 1` | `linear: Aitken/Steffensen/Wynn epsilon; checked Steffensen on x = cos(x) from x0 = 1: one Aitken pass lands on 0.7390851332151607 to double precision (the fixed-point is a linear contraction)` |
| 1261 | `ec375023` | `Row` | `ratio -> 1 with n*(1 - ratio) -> p + 1` | `logarithmic with s_n - S ~ c*n**-p: Richardson in 1/n (checked below), Levin u, Wynn rho` |
| 1262 | `b13509b5` | `Row` | `ratio -> -q` | `alternating: Levin t, Euler/Cohen-Villegas-Zagier, epsilon` |
| 1263 | `54fdc67a` | `Row` | `ratio erratic` | `several modes or noise: Levin u/v with a long window, Pade/Prony fit of modes, or the mode-fitting by Hankel SVD` |
| 1264 | `9b30e73b` | `Row` | `Exponent probe p ~ log2((s_n - s_(n/2))/(s_(2n) - s_n))` | `measured 0.4996, 0.9995, 1.9992 for p = 0.5, 1, 2 (series sum k**(-1-p)) at n = 2000; the estimate feeds the exponent list of generalised Richardson` |
| 1265 | `a927f563` | `Row` | `Rate (order) probe for iterations` | `e_n = abs(x_n - x*): estimate order q = ln(e_(n+1)/e_n)/ln(e_n/e_(n-1)); measured q = 2.00 for Newton on x**2 = 2 within three steps; for unknown x* use d_n = abs(x_(n+1) - x_n) instead` |


#### P16.C04 Recurrence and Formula Guessing From Terms  (leaves 1266..1284, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1266 | `9880e9cb` | `Rule` | `Berlekamp-Massey Algorithm (fallback)` | `from 2L terms of a linear recurrence of order L over a field it returns the shortest recurrence by iterated discrepancy updates; cost O(N**2) field operations for N terms, O(M(N)*log N) with half-gcd; checked over the rationals: terms 1, 2, 5, 13, ... of a(n) = 3a(n-1) - a(n-2) + 2a(n-3) recovered L = 3 with connection polynomial 1 - 3x + x**2 - 2x**3 from 7 terms` |
| 1267 | `33c9240b` | `Rule` | `Berlekamp-Massey Termination Rule` | `accept order L only when the discrepancy is 0 for the last N - 2L terms with N - 2L >= 5 spare confirmations; with exactly 2L terms the result is always a recurrence (no verification); failure mode: the sequence has a larger true order than N/2, then BM returns spurious L ~ N/2` |
| 1268 | `ff598e10` | `Rule` | `Berlekamp-Massey Over Finite Fields and Modular Reconstruction` | `run mod several primes p and reconstruct rational coefficients by CRT plus rational reconstruction (Wang); avoids coefficient swell; cost O(N**2) mod p per prime; use p of 31 to 63 bits and 2 extra primes as check` |
| 1269 | `a78ac266` | `Rule` | `Linear Complexity Profile Diagnostic` | `BM's L_n versus n should follow n/2 for random sequences with fluctuation O(1); a profile with L_n stuck below n/2 indicates structure (an LFSR of that order); used as pseudo-random test (see statistical chapter)` |
| 1270 | `ed581a88` | `Rule` | `Hankel Determinant Order Detection` | `the rank of the Hankel matrix H = (a_(i+j)) equals the order of a linear recurrence; numerical rank by SVD with threshold 1e-10 times largest singular value; for exact data use fraction-free determinant or modular rank; a sharp gap in singular values locates the order` |
| 1271 | `62c8dcd9` | `Rule` | `Pade Approximant Guessing of Rational Generating Functions` | `the diagonal Pade [L/L] of sum a_n x**n with a rank-L Hankel matrix gives P/Q exactly; a_n = (coefficient of 1/Q) satisfy the recurrence from Q; cost O(L**2) with Levinson-type recursions; checked numerically in exact fractions for Fibonacci with L = 2` |
| 1272 | `a7cccd03` | `Rule` | `Prony and Matrix Pencil Method` | `fit a_n = sum_ c_j*z_j**n from 2K values: the z_j are roots of the Prony polynomial or eigenvalues of the shifted Hankel pencil; cost O(K**3); condition number grows when roots cluster; with noise use Hankel SVD truncation (ESPRIT, matrix pencil) which achieves near Cramer-Rao accuracy` |
| 1273 | `6908dbaa` | `Rule` | `Holonomic Guessing of P-Recursive Sequences` | `find polynomials p_0..p_r of degree at most d with sum_ p_j(n)*a_(n+j) = 0 by solving a linear system of size (r+1)(d+1) with at least (r+1)(d+1) + margin equations; cost O(((r+1)(d+1))**omega); recovers Catalan numbers (order 1, degree 1) and Apery numbers (order 2, degree 3) as classical tests` |
| 1274 | `6590337e` | `Rule` | `Guessing by Modular Linear Algebra and Hankel Lattice (Kauers Guess Package Style)` | `solve over F_p, lift by CRT, verify with extra terms; for order r and degree d needs N > (r+1)(d+2) terms; failures: sequences needing high degree (d > 20) or non-holonomic like partition numbers or the primes` |
| 1275 | `8ab7b71b` | `Rule` | `Beckermann-Labahn Fraction-Free Order Basis` | `computes simultaneous Hermite-Pade and matrix Pade approximants in O(m**omega*M(n)*log n)-type cost without division; yields all recurrences of bounded order and degree as a basis; used to guess systems of P-recurrences and coupled sequences` |
| 1276 | `ebbb025f` | `Rule` | `Hermite-Pade Guessing of Algebraic Generating Functions` | `find P_j(x) with sum_ P_j(x)*F(x)**j = O(x**N), degree d in x and k in F; needs N > (k+1)(d+1) terms; algebraic gf of Catalan numbers (x*C**2 - C + 1 = 0) recovered from 8 terms` |
| 1277 | `d2cb538e` | `Rule` | `Guessing Differential Equations for Generating Functions` | `find sum_ q_j(x)*F**(j)(x) = 0 with polynomial q_j; equivalent to P-recursive guess via the transform x**k*d/dx <-> n; use whichever side has smaller degree` |
| 1278 | `bba34a69` | `Rule` | `Guessing Algebraic Differential Equations (Non-Holonomic)` | `for partition-type series use nonlinear ADEs F'**2 etc. only with specific templates (Klazar style); largest unknown; no general guarantee` |
| 1279 | `c61c877b` | `Rule` | `Guessing Quasi-Polynomial and Rational Sequences by Finite Differences` | `the difference table of a polynomial sequence of degree d has constant d-th difference; quasi-polynomials (periodic coefficients) produce repeated pattern in differences of lag m; cost one table and O(N**2) with N terms` |
| 1280 | `2bc80c3e` | `Rule` | `Rational Generating Function from Transfer Matrix Guess` | `assume a_n = u*M**n*v, with M an r x r unknown; the Hankel SVD gives a realisation (Ho-Kalman, balanced truncation of the Hankel matrix) with exact minimal order for noise-free data` |
| 1281 | `c8206bca` | `Rule` | `Symbolic Regression Alternatives for Closed Forms` | `fit a_n = P(n)*c**n + ... exponential-polynomial by BM roots and the Vandermonde solve for coefficient polynomials; leads to closed form without symbolic solvers; check by two extra terms` |
| 1282 | `0067a394` | `Rule` | `Combinatorial Species and Transfer-Method Guess` | `if terms count words avoiding patterns, the sequence is C-finite (finite automaton transfer matrix); detect by BM and by minimal DFA construction from small cases` |
| 1283 | `53f567d2` | `Rule` | `Inverse Symbolic Identification of Terms (OEIS-Style Lookup)` | `canonical keys are the sequence, its differences, partial sums, binomial transform and Euler transform; hash the first 10 to 15 terms with offset normalisation; a unique hit at length 12 is strong evidence, collisions at length 6 are common` |
| 1284 | `259bc457` | `Rule` | `Binomial and Euler Transforms as Normal Forms` | `b_n = sum_k C(n,k) a_k, Euler transform from the product prod (1 - x**k)**(-a_k); removing them often turns a guess target into a C-finite or algebraic one; each transform costs O(N**2)` |


#### P16.C05 Limit Extrapolation by Convergence Class  (leaves 1285..1318, 34 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1285 | `fd01f372` | `Rule` | `Aitken Delta-Squared on Sequences` | `A_n = s_n - (delta s_n)**2/delta2 s_n; exact for s_n = S + c*q**n; error ratio of A_n to s_n tends to 0 for linear convergence q != 1 and tends to 1 for logarithmic convergence (no gain); checked on fixed-point iterations` |
| 1286 | `9d0d66f3` | `Rule` | `Steffensen Iteration` | `x_(n+1) = x_n - (g(x_n) - x_n)**2/(g(g(x_n)) - 2*g(x_n) + x_n) turns a linearly convergent fixed-point map into a quadratically convergent iteration with two evaluations of g per step; fails when g'(x*) = 1 (logarithmic) and when the second difference vanishes; checked: cos fixed point 0.7390851332151607 in 4 steps` |
| 1287 | `57a2839d` | `Rule` | `Wynn Epsilon Algorithm for Sequences` | `eps_(k+1)^(n) = eps_(k-1)^(n+1) + 1/(eps_k^(n+1) - eps_k^(n)); even columns equal Shanks transforms e_k(s_n); exact for sums of k geometric modes; cost O(k**2); checked on ln2 partial sums: eps_10 from 13 terms error 4.4e-9 versus raw 3.7e-2` |
| 1288 | `00cb3fd9` | `Rule` | `Epsilon on Oscillating Sequences` | `for s_n = S + sum c_j*q_j**n with complex-conjugate q_j (oscillation) the epsilon algorithm with k = 2 modes is exact; use even columns only; breakdown near equal consecutive entries (apply singular rule)` |
| 1289 | `48f4da60` | `Rule` | `Brezinski Theta Algorithm for Sequences` | `theta_(2k+1)^(n) = theta_(2k-1)^(n+1) + 1/delta theta_(2k)^(n), theta_(2k+2)^(n) = theta_(2k)^(n+1) + delta theta_(2k)^(n+1)*delta theta_(2k+1)^(n+1)/delta2 theta_(2k+1)^(n); accelerates some logarithmic sequences where epsilon fails` |
| 1290 | `8a9a64aa` | `Rule` | `Wynn Rho Algorithm for Sequences` | `rho_(k+1)^(n) = rho_(k-1)^(n+1) + (n + k + 1)/(rho_k^(n+1) - rho_k^(n)); exact for sequences with rational tail in n; accelerates logarithmic convergence s_n ~ S + c/n**p; cost O(k**2)` |
| 1291 | `75787b9b` | `Rule` | `Richardson Extrapolation on Sequences` | `with nodes N, 2N, 4N, ... T_k = (2**k*T_(k-1)(2N) - T_(k-1)(N))/(2**k - 1) removes powers of 1/N one at a time; checked: partial sums of 1/k**2 at N = 10, 20, ..., 160 give error 3.2e-10 after 4 columns versus 9.5e-2 raw` |
| 1292 | `2d82fe83` | `Rule` | `Richardson with Geometric Node Ratio Choice` | `doubling nodes (ratio 2) make weights bounded (sum abs weights < 3) and stable; ratio close to 1 (n, n+1, n+2) makes weights grow like n**k and amplifies noise by 10**k; always use geometric node growth unless data comes in sequence` |
| 1293 | `c02c44c8` | `Rule` | `Generalised Richardson (Bulirsch-Stoer) for Mixed Powers` | `error model sum c_j*h**(p_j) with arbitrary exponents p_j: Neville recursion T_(j,k) = (h_j**(p_k)*T_(j+1,k-1) - h_(j+k)**(p_k)*T_(j,k-1))/(...) (Stoer-Bulirsch); exponent list from probe or from theory (Euler-Maclaurin with endpoint singularity)` |
| 1294 | `d160d275` | `Rule` | `Levin u, t, v Transformations for Sequences` | `L_k^(n) with remainder estimate omega_n = (n+beta)*delta s_(n-1) (u), delta s_(n-1) (t), delta s_(n-1)*delta s_n/(delta s_(n-1) - delta s_n) (v); u for logarithmic, t for alternating, v for mixed; checked: Levin u on ln2 N=10 error 2.3e-13; on zeta(2) N=12 error 1.6e-10; cost O(k) per entry` |
| 1295 | `b47586a7` | `Rule` | `Weniger Transformations for Sequences` | `delta (Levin u with Pochhammer weights) and variants for factorially divergent input (Weniger 1989 Computer Physics Reports); accelerates the partial sums of Stieltjes-type divergent series; cost O(k) per entry` |
| 1296 | `48e8a14a` | `Rule` | `Sidi W and mW Algorithm for Sequences` | `recursion in two arrays with cost O(k**2) per row and no binomial weights, stable; mW for sequences with slowly growing node sets n_l = 2**l or Gauss points; use when abs(delta s_n) has different magnitude scales` |
| 1297 | `a2941cb1` | `Rule` | `Brezinski-Redivo-Zaglia E-Algorithm for Sequences` | `general linear extrapolation with auxiliary sequences g_j(n); contains Richardson, Shanks, Levin, Overholt, Germain-Bronne; solves the (k+1)-dimensional system by O(k**2) recursion per entry; use when the error model is known but not covered by one named method` |
| 1298 | `79f7a662` | `Rule` | `Overholt and Germain-Bronne Methods: sequences whose error ratio is asymptotically known (rho_n` | `rho) are accelerated with T_n = (s_(n+1) - rho_n*s_n)/(1 - rho_n); cost O(1); gain depends on how fast rho_n converges` |
| 1299 | `3c6fa473` | `Rule` | `Iterated Methods and Nested Transformations` | `apply Aitken repeatedly (A**k) for linear, Levin after Aitken for combined classes; each layer removes one error mode but doubles noise amplification` |
| 1300 | `2bb725f3` | `Rule` | `Chebyshev Extrapolation Through Noise` | `with noisy s_n choose the extrapolation order k by the plateau of column differences; stop when two consecutive columns increase in difference by factor above 2` |
| 1301 | `211a51a2` | `Rule` | `Stability and Noise Floor of Extrapolation` | `error amplification of column k equals sum abs weights; Levin t on alternating data ~ 1; Levin u on positive data ~ 2**k (digits lost 0.3*k); Richardson ratio 2: below 3; epsilon odd columns: unbounded; reported digits cannot exceed data digits minus log10 amplification` |
| 1302 | `2d815e37` | `Rule` | `Convergence Acceleration by Cohen-Villegas-Zagier on Alternating Sequences` | `for s_n partial sums of sum (-1)**k a_k with a_k a Hausdorff moment sequence the n-term algorithm gives error below 2*(3+sqrt(8))**-n = 2*5.828**-n times a_0; checked: n = 10 error 3.4e-10 on ln2` |
| 1303 | `0f723961` | `Rule` | `Euler Transform of Alternating Sequence Sums` | `replace the alternating sum by sum delta**n a_0/2**(n+1); convergent for completely monotone a_k; effective rate about 1/2 per difference; (unchecked) combine with van Wijngaarden averaging to remove log tails` |
| 1304 | `00914a3f` | `Rule` | `Limit by Trapezoid Rule Analogy for Sums` | `for s_N = sum_(k<=N) f(k) use the Euler-Maclaurin expansion to extract s_infinity - s_N ~ sum of Bernoulli terms at N; error order f**(2m) at N; replaces extrapolation if f analytic` |
| 1305 | `111dd3f4` | `Rule` | `Padé Extrapolation of Sequences in a Parameter` | `a sequence s(h) with analytic dependence on h = 1/n is extrapolated to h = 0 by rational interpolation (Bulirsch-Stoer rational extrapolation, rho-form of Thiele) beating polynomial Richardson when s has poles near h = 0` |
| 1306 | `8cca20bf` | `Rule` | `Bulirsch-Stoer Rational Extrapolation` | `Neville-type recursion with the rational (Stoer-Bulirsch) update in h**2 on the step sequence 2, 4, 6, 8, 12, ...; cost like polynomial Richardson; wins when the sequence has poles in h near 0 (textbook statement, recursion not rechecked here)` |
| 1307 | `6512fa48` | `Rule` | `Anderson Acceleration of Vector Fixed-Point Sequences` | `x_(k+1) = sum_ alpha_j g(x_(k-m+j)) with alpha minimising the residual of the last m differences (least squares); equals a quasi-Newton or GMRES-like method; memory m vectors, cost O(m**2 n) per step; for linear g it matches GMRES(m) (Walker-Ni); failure: stagnation at too small m` |
| 1308 | `60f63af4` | `Rule` | `Vector Epsilon and Topological Epsilon Algorithms` | `for vector sequences use the vector epsilon (Samuelson inverse of vector) or the topological epsilon (scalar product with fixed vector y); the minimal polynomial extrapolation (MPE) and reduced rank extrapolation (RRE) are the Krylov versions: cost O(k**2 n) for window k; exact for linear iterations after k steps where k is the minimal polynomial degree` |
| 1309 | `03d4e247` | `Rule` | `Minimal Polynomial Extrapolation and Reduced Rank Extrapolation` | `from differences u_j = x_(j+1) - x_j solve a least-squares problem of the Krylov subspace of dimension k; MPE exact if k >= degree of minimal polynomial of the iteration matrix; restarts every k+1 steps; for nonlinear fixed point they behave like quasi-Newton` |
| 1310 | `a09b68bf` | `Rule` | `Ratio Method for Radius of Convergence and Growth of Sequences` | `for a_n ~ c*n**g*mu**n use r_n = a_n/a_(n-1) = mu*(1 + g/n + O(1/n**2)); linear fit in 1/n gives mu and g; checked: a_n = 2.5**n*n**(-1.5): from n = 100 and 200 the fit gives mu = 2.49995, g = -1.4944` |
| 1311 | `7964d8e9` | `Rule` | `Domb-Sykes Plot Method` | `plot ratio r_n against 1/n and extrapolate to 1/n = 0 for mu; the slope over mu gives g; use Richardson in 1/n for more digits; with alternating ratios (complex singularity pair) fit with two-step ratio or use Pade` |
| 1312 | `e5bbe6c5` | `Rule` | `Neville Extrapolation of Ratio Estimators` | `apply Richardson to r_n in 1/n; each stage removes one correction in 1/n and halves the error 4-fold; measure by two successive estimates` |
| 1313 | `c7b06d8b` | `Rule` | `Fit of n**g*c**n Form by Least Squares on Logs` | `ln a_n = ln C + g*ln n + n*ln c solve the three-parameter linear least squares on a window n0..n1; unbiased if corrections O(1/n) are included with extra column 1/n; error in g ~ 1/n0 without correction; failure for oscillating signs (take abs, handle sign pattern separately)` |
| 1314 | `d6ad57e7` | `Rule` | `Differential Approximants for Sequences` | `fit the generating function with a linear ODE with polynomial coefficients (degree K, order d) from the first N coefficients; singularity locations and exponents come out of the ODE; error in the critical exponent 1e-3 to 1e-5 for lattice series of order 20 to 40; cost small linear system` |
| 1315 | `18088582` | `Rule` | `Biased Fits for Known Singularity` | `if the singular point z_c is known a priori the sequence a_n/c**n is fitted with exponent g from n*(r_n/mu - 1) which converges at O(1/n) with a single parameter, reducing noise` |
| 1316 | `a0437dfc` | `Rule` | `Asymptotic Series Fit for a_n (Richardson on Gamma-Type Ratios): when a_n ~ n!*c**n*n**g the ratio a_n/(n*a_(n-1))` | `c*(1 + g/n); same linear fit; find C by Richardson on a_n/(n!*c**n*n**g)` |
| 1317 | `24d9369b` | `Rule` | `Coefficient Asymptotics by Singularity Analysis of Generating Function` | `if the gf has a unique dominant singularity z0 with local form (1 - z/z0)**(-alpha) then a_n ~ z0**-n*n**(alpha-1)/Gamma(alpha); detection by Pade pole position; correction O(1/n)` |
| 1318 | `f0985587` | `Rule` | `Saddle-Point Asymptotics for Sequences from Generating Functions` | `a_n ~ f(r)/(r**n*sqrt(2*pi*b(r))) with r from r*f'(r)/f(r) = n; for entire-function gf (Bell-type numbers); error O(1/n); fails when saddle merge or oscillating contributions (several saddles)` |


#### P16.C06 Rate and Order of Convergence of Iterative Sequences  (leaves 1319..1324, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1319 | `157e2db5` | `Rule` | `Order Estimator by Three Errors` | `q ~ ln(e_(n+1)/e_n)/ln(e_n/e_(n-1)) with e_n = abs(x_n - x*); for unknown x* use d_n = abs(x_(n+1) - x_n); checked: Newton for sqrt(2) estimated order 1.9 to 2.1 over three steps; errors below 1e-12 produce rounding noise, so stop estimating earlier` |
| 1320 | `6b720820` | `Rule` | `Asymptotic Error Constant Estimator` | `C = e_(n+1)/e_n**q; for linear convergence C = abs(g'(x*)) and equals the ratio probe limit; for Newton C = abs(f''/(2f')); report both order and constant together` |
| 1321 | `a182af97` | `Rule` | `Computational Order of Convergence (COC)` | `rho ~ ln(abs((x_(n+1) - x*)/(x_n - x*)))/ln(abs((x_n - x*)/(x_(n-1) - x*))) with x* replaced by x_(n+1) from the sequence; biased low by a factor 1 - 1/n-like for fixed truncation` |
| 1322 | `3ccdd8cd` | `Rule` | `Efficiency Index of Iterations` | `E = q**(1/w) with w evaluations per step (Ostrowski); Newton sqrt(2) = 1.414, Halley 3**(1/3) = 1.442, Steffensen sqrt(2) = 1.414 (derivative-free); choose by the efficiency index; high-order schemes pay only when f evaluation cost dominates` |
| 1323 | `27f74f4a` | `Rule` | `Secant and Muller Order Laws` | `secant order (1 + sqrt(5))/2 = 1.618, Muller 1.839 (largest root of t**3 = t**2 + t + 1), Steffensen 2; observed order estimator distinguishes them in 5 steps from 1e-2` |
| 1324 | `e6e5d781` | `Rule` | `Convergence Region Diagnostics for Iterations` | `compute the spectral radius of the Jacobian at the fixed point (linear rate); probes of basin through random starts; failure to converge with period-2 cycle means abs(g') >= 1` |


#### P16.C07 Error Propagation in Recursions and Stability  (leaves 1325..1340, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1325 | `0d73e56b` | `Rule` | `Miller Backward Recurrence` | `for the minimal solution of a three-term recurrence start at large N with arbitrary values f_(N+1) = 0, f_N = 1 and recur downward, then normalise by a known sum; error of the result falls like the dominance ratio to the power N - n; checked for J_n(1) via f_(n-1) = 2n*f_n/x - f_(n+1) with N = 40: J_21(1) = 9.2276e-27 (forward recurrence gave -9.7e7 for the same value)` |
| 1326 | `673aef86` | `Rule` | `Miller Starting Index Rule` | `choose N by increase until the normalised value stabilises to the target digits; verify by doubling N; starting too low gives error of the order of the dominance ratio to the power N - n` |
| 1327 | `f59f1726` | `Rule` | `Forward Recurrence Instability Law` | `for a recurrence with solutions y_dominant and y_minimal the forward error amplification of the minimal solution is y_dominant(n)/y_minimal(n) times eps; Bessel J_21(1) forward: relative error 1e43; always compute minimal solutions backward` |
| 1328 | `a79c2a33` | `Rule` | `Olver Algorithm for Inhomogeneous Three-Term Recurrences` | `solve the boundary-value problem by Gaussian elimination of the tridiagonal system with stopping criterion on the pivot sequence; cost O(N) with automatic choice of N by a bound on the error; handles inhomogeneous terms where Miller fails` |
| 1329 | `50c1b1a4` | `Rule` | `Gautschi Backward Algorithms for Minimal Solutions` | `continued fraction ratio r_n = y_(n+1)/y_n by the Steed or modified Lentz algorithm; the minimal solution is y_n = r_(n-1)*...*r_0*y_0; cost O(N); Lentz modified with tiny = 1e-30 guards against division by zero` |
| 1330 | `68448494` | `Rule` | `Modified Lentz Algorithm` | `f_0 = b_0 or tiny; C_0 = f_0, D_0 = 0; D_j = 1/(b_j + a_j*D_(j-1)), C_j = b_j + a_j/C_(j-1), f_j = f_(j-1)*C_j*D_j; stop when abs(C_j*D_j - 1) < eps; cost two divisions per term; checked pattern for tan and ratios of Bessel functions` |
| 1331 | `fa353b92` | `Rule` | `Recurrence Stability Check by Condition of Linear Recurrence` | `for y_(n+1) = a_n*y_n + b_n*y_(n-1) estimate the growth ratio of two independent solutions; if the target solution is the slower one the forward recurrence is unstable (loses digits n*log10 ratio)` |
| 1332 | `663ae9ba` | `Rule` | `Error Propagation by Linearised Recurrence` | `perturbation delta_(n+1) = (partial map) delta_n; amplification product of derivatives; for the logistic map at r = 4 the error doubles each step (Lyapunov exponent ln 2 = 0.693, measured 0.693143); the forward-computed orbit loses all digits after about 52 iterations in double precision` |
| 1333 | `c2d1a099` | `Rule` | `Compensated Recurrence Evaluation (Shadowing)` | `chaotic orbits computed numerically follow a true orbit (shadowing) for the whole length though not the orbit of the initial value; use multiple-precision with about L*lambda/ln(2) extra bits to track a specific orbit of length L (L bits at Lyapunov ln 2)` |
| 1334 | `344875a3` | `Rule` | `Stable Evaluation of Partial Sums by Compensated or Pairwise Schemes` | `see Compensated and Accurate Summation (series part); for sequences defined by prefix sums use Kahan/Neumaier carried through the recursion` |
| 1335 | `b41c6ea5` | `Rule` | `Condition Number of Linear Recurrence Initial Values` | `for the characteristic roots r_j the sensitivity of a_n to the initial conditions grows like max abs(r_j)**n times Vandermonde conditioning; use exact rational or integer arithmetic for the first terms` |
| 1336 | `7fe01f58` | `Rule` | `Exact Integer Arithmetic for Recurrences` | `use big integers or modular arithmetic with CRT for recurrences with integer coefficients; matrix power by squaring O(r**3 log n) multiplications for the n-th term of C-finite sequence; Fiduccia O(r**2 log n) by polynomial x**n mod characteristic polynomial; with FFT O(M(r) log r log n)` |
| 1337 | `6fff85f6` | `Rule` | `Kitamasa and Fiduccia Method for n-th Term` | `compute x**n mod charpoly(x) by repeated squaring and read off the combination of initial terms; cost O(r**2 log n) naive or O(M(r)*log n) with FFT; checked on Fibonacci (r = 2), F_100 recovered exactly` |
| 1338 | `d1b1be56` | `Rule` | `Binary Splitting for P-Recursive Sequences` | `evaluate a_n for P-recursive recurrences with polynomial coefficients in O(M(n)*log n) bit operations via matrix products arranged as a product tree; fast for factorial-like sequences (n! and Apery numbers)` |
| 1339 | `35312d72` | `Rule` | `Baby-Step Giant-Step Factorial Algorithm (Chudnovsky-Chudnovsky)` | `n! mod p and holonomic a_N mod p in O(sqrt(N)*log N) operations by evaluating the matrix product at sqrt(N) equally spaced points; used for large-index modular terms` |
| 1340 | `ed64edc1` | `Rule` | `Lucas and Matrix Methods for Linear Recurrences Modulo m` | `period via Pisano; fast doubling for Fibonacci F_(2n) = F_n*(2*F_(n+1) - F_n); cost O(log n) arithmetic steps; checked F_10 = 55` |


#### P16.C08 Integer Relation and Constant Identification  (leaves 1341..1348, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1341 | `2e9fb8f8` | `Rule` | `PSLQ Algorithm` | `finds integer vector m with m.x = 0 for a real vector x using partial sums and Hermite reduction; terminates with a relation of norm below any bound if exists, with working precision at least n*d digits for a relation among n numbers with coefficients of d digits; cost O(n**3 + n**2 log(bound)); checked toy case: relation among 1, sqrt(2), 3 + 2*sqrt(2) is (3, 2, -1) (brute force over small integers returns (-3, -2, 1) up to sign)` |
| 1342 | `8759eda2` | `Rule` | `LLL Integer Relation Method` | `lattice basis of identity rows with last column scaled by 10**D times x; the shortest reduced vector gives the relation; cost polynomial in n and D; lattice dimension 10 to 50 typical; proceeds with Z-lattice reduction by LLL with delta = 0.99 for sharper short vectors` |
| 1343 | `97b46665` | `Rule` | `Precision Law for Integer Relation Detection` | `a relation with n terms and coefficient height H is detected only if the working precision exceeds n*log10(H) digits plus a margin of about 10 digits; relation with 5 terms and H = 100 needs 20 digits; a failure at lower precision gives only spurious 'relations' of large norm` |
| 1344 | `1c2b27f1` | `Rule` | `Fraction Detection by Continued Fractions` | `for a single real x take the continued fraction with convergents p/q and accept when abs(x - p/q) < 10**(-2*digits(q) - margin); error of convergent bound 1/(q*q_(n+1)); used to recognise rational limits from numerical extrapolations` |
| 1345 | `5b801639` | `Rule` | `Algebraic Number Recognition by Minimal Polynomial Search` | `apply PSLQ to the powers 1, x, ..., x**d for d up to a bound; degree d and height H require (d+1)*log10(H) digits; checked: sqrt(2) + sqrt(3) satisfies x**4 - 10*x**2 + 1 (coefficients 1, 0, -10, 0, 1)` |
| 1346 | `47236a35` | `Rule` | `Limit Recognition Using Basis of Constants` | `express limit as rational combination of a basis such as 1, pi, pi**2, ln 2, zeta(3), Catalan G; select the basis by weight and structure of the problem (Bailey-Borwein); tolerance 10**-(n*d); verify by recomputation at higher precision` |
| 1347 | `b87e02aa` | `Rule` | `BBP-Type Formula Discovery` | `PSLQ on 1 and a vector of base-b hypergeometric sums finds digit-extraction formulas pi = sum_ (4/(8k+1) - 2/(8k+4) - 1/(8k+5) - 1/(8k+6))/16**k; each relation needs at least 100 digits for 8 to 10 terms` |
| 1348 | `0798d49f` | `Rule` | `Euler-Mascheroni and Other Constants by Extrapolation plus Relation` | `sequence H_n - ln n - gamma ~ 1/(2n) - 1/(12n**2) + ...; Richardson in 1/n with subtracted ln n accelerates to 30 digits with n = 2**j*100; then check relation search` |


#### P16.C09 Automatic Sequences and Finite-Automaton Detection  (leaves 1349..1358, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1349 | `f1440144` | `Rule` | `Automatic Sequence Definition and Kernel Test` | `sequence a(n) is k-automatic iff its k-kernel (set of subsequences a(k**e*n + r), 0 <= r < k**e) is finite; test by computing kernel elements up to length bound and checking that the number of distinct subsequences stabilises; checked: Thue-Morse t(2n) = t(n), t(2n+1) = 1 - t(n) hold for n < 32 (kernel size 2)` |
| 1350 | `22f4de40` | `Rule` | `Cobham Theorem for Base Dependence` | `a sequence automatic in two multiplicatively independent bases k, l is eventually periodic; test base dependence by checking the two kernels; excludes automatic detection for sequences already known periodic` |
| 1351 | `083911bf` | `Rule` | `Automata Inference from Terms (Angluin-Style DFAO Guess)` | `infer the minimal deterministic finite automaton with output from the first k**m terms by merging indistinguishable states (Myhill-Nerode on suffixes of base-k digits); cost O(k**m*m) states bounded; reliable if the actual automaton has fewer than k**(m/2) states` |
| 1352 | `50f1e350` | `Rule` | `Christol Theorem for Algebraic over Finite Fields` | `a sequence over F_q is q-automatic iff its generating function is algebraic over F_q(x); gives a polynomial equation check by Hermite-Pade over F_p to detect hidden automata (Rudin-Shapiro, paperfolding)` |
| 1353 | `74e76d75` | `Rule` | `Morphic and Substitutive Sequence Detection` | `sequences a = coding of fixed point of a uniform or non-uniform morphism; detect by factor complexity p(n) (number of distinct length-n factors): automatic sequences have p(n) = O(n); Sturmian have p(n) = n + 1; check by suffix automaton` |
| 1354 | `2406fa3f` | `Rule` | `Factor Complexity and Subword Complexity Test` | `p(n) <= n for some n implies eventual periodicity (Morse-Hedlund); p(n) = n + 1 for all n means Sturmian (quasi-periodic like Fibonacci word); count factors up to length L = log2(length) to avoid sampling saturation` |
| 1355 | `dd00f508` | `Rule` | `Rudin-Shapiro, Paperfolding and Thue-Morse Fingerprints` | `Thue-Morse has 2-kernel size 2, Rudin-Shapiro kernel size 4, regular paperfolding kernel size 4; distinct fingerprint by kernel counts; spectrum: Thue-Morse is singular continuous, Rudin-Shapiro absolutely continuous (flat) Fourier spectrum` |
| 1356 | `ce80f137` | `Rule` | `Regular Sequences (Allouche-Shallit)` | `k-regular sequences (finitely generated Z-module of the k-kernel) include binary digit sums, ruler function, Stern diatomic; guess by a linear representation (Hankel rank of the matrix indexed by words) with O(rank**3) cost; recurrences a(2n) = a(n), a(2n+1) = a(n) + a(n+1) for Stern checked pattern` |
| 1357 | `fa4fb6ec` | `Rule` | `Hankel Matrix Rank for Regular Sequences` | `the rank of the infinite Hankel-like matrix (a(k**e*n + r)) over the words equals the dimension of the minimal linear representation; compute numerically on n < k**m with SVD; gap detects regularity` |
| 1358 | `a8900b9a` | `Rule` | `Skew and Morphic Words to Complexity` | `for sequences from non-uniform morphisms Cobham-type tests are replaced by Durand's results on return words; detect by growth of the number of return words; cost small` |


#### P16.C10 Pseudorandom and Chaotic Sequence Diagnostics  (leaves 1359..1383, 25 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1359 | `a045ae1a` | `Rule` | `Lyapunov Exponent Estimation for 1D Maps` | `lambda = lim (1/N) sum ln abs f'(x_n); N = 10**5 gives error ~ 1/sqrt N times variance 0.01 to 0.05; checked: logistic r = 4 gives 0.693143 against ln2 = 0.693147; failure at periodic windows (tiny lambda sign ambiguity)` |
| 1360 | `881b932d` | `Rule` | `Lyapunov Exponent from Time Series (Rosenstein, Wolf)` | `estimate divergence rate of nearest-neighbour pairs after embedding with delay tau and dimension m; cost O(N log N) with kd-tree; sensitivity to noise: bias toward 0 when noise amplitude is above the divergence scale` |
| 1361 | `45785a7c` | `Rule` | `Embedding Dimension and Delay Selection` | `delay tau from the first minimum of the average mutual information or the first zero of the autocorrelation; embedding dimension from false nearest neighbours (fraction below 1 percent) or Cao's method; typical m = 3 to 7; Takens theorem needs m >= 2d + 1` |
| 1362 | `4b7b5a9f` | `Rule` | `Correlation Dimension (Grassberger-Procaccia)` | `C(r) = fraction of pairs closer than r scales as r**D2; slope in log-log region; needs N > 10**(D2/2) points (Eckmann-Ruelle); noise saturates slopes at small r; fail when D2 estimated above 2*log10 N` |
| 1363 | `10454cf3` | `Rule` | `Entropy Estimators for Sequences (Block, Lempel-Ziv, Approximate and Sample Entropy): block entropy H_L/L` | `h; Lempel-Ziv complexity c(n)*log2(n)/n -> h for ergodic sources; ApEn and SampEn with m = 2 and r = 0.2 times standard deviation; sample size at least 10**m to 30**m` |
| 1364 | `e7571fe7` | `Rule` | `Kolmogorov Complexity Proxy by Compression` | `compress the sequence with LZMA/bzip2 and report length ratio; length ratio below 0.9 on 10**6 bits indicates structure; not a proof of randomness, only a lower detection` |
| 1365 | `de6fc224` | `Rule` | `Poincare Recurrence and Return-Time Statistics` | `for mixing sequences the return time to an epsilon cylinder is exponentially distributed with mean 1/mu (Kac); deviation detects periodic structure` |
| 1366 | `231552a8` | `Rule` | `Power Spectrum and Periodogram Tests` | `FFT of the sequence: white noise has flat spectrum with chi-squared (2 dof) fluctuations; peaks above 3 times mean at false-alarm probability e**-3 per frequency (Fisher g-test for the largest peak); cost O(N log N)` |
| 1367 | `ee5ace73` | `Rule` | `Autocorrelation and Ljung-Box Test` | `Q = N(N+2) sum_(k=1..h) r_k**2/(N-k) is chi-squared with h dof under independence; choose h = ln N; false-positive rate controlled by the level` |
| 1368 | `6f93e357` | `Rule` | `Serial and Gap Tests of Marsaglia` | `chi-squared tests on overlapping m-tuples (serial), gap lengths between visits to a window, and poker/coupon collector; for a generator pass requires p-values uniform in (0.001, 0.999)` |
| 1369 | `3fd368b2` | `Rule` | `Birthday Spacings and Collision Tests` | `for N points in a cell space of size M with N**3/M**2 about 1, spacings between sorted birthdays collisions are Poisson with mean N**3/(4M); detects lattice structure in linear congruential generators` |
| 1370 | `78810b49` | `Rule` | `Spectral Test for Linear Congruential Generators (Knuth)` | `compute the shortest dual lattice vector nu_t via the Fincke-Pohst or Dieter algorithm for each dimension t; figure of merit nu_t/nu_t* above 0.4; failure at nu_2 small (bad multiplier); cost small for t <= 8` |
| 1371 | `874e395d` | `Rule` | `Diehard, TestU01 (SmallCrush, Crush, BigCrush) and NIST SP 800-22 Batteries` | `collections of p-value tests; quality rule: failures with p < 1e-10 or > 1 - 1e-10 are definitive, p in (1e-4, 1e-2) retest with new seeds; cost BigCrush needs about 10**12 bits and hours` |
| 1372 | `8cb7b3f0` | `Rule` | `Monobit, Runs and Longest-Run Tests (NIST)` | `monobit statistic S_n/sqrt(n) with erfc(abs(s)/sqrt 2) p-value; runs test on number of runs versus 2 n pi (1 - pi); longest-run-of-ones tests block frequency; each test needs n >= 100 bits (monobit) and n >= 128 for runs` |
| 1373 | `435b587c` | `Rule` | `Linear Complexity Test with Berlekamp-Massey` | `the linear complexity of a random binary sequence of length N is N/2 + O(1); deviation T = (-1)**M*(L - mu) + 2/9 distribution chi-squared over blocks; detects LFSR-based generators with L < N/2; for N = 10**6 detect LFSR of length 10**4 from 2*10**4 bits` |
| 1374 | `eb391e04` | `Rule` | `Matrix Rank Test (Binary Rank)` | `rank of 32 x 32 binary matrices from the sequence: probabilities 0.2888, 0.5776, 0.1336 for ranks 32, 31, below 31; detects linear dependence; cost small` |
| 1375 | `22371959` | `Rule` | `Discrete Fourier (Spectral) Test` | `count of peaks in the DFT above threshold sqrt(2.995732274 n) for bits +-1; expected 95 percent below; detects periodic features` |
| 1376 | `98891bd0` | `Rule` | `Approximate Entropy and Cumulative Sums Test` | `tests of random-walk excursions in the sequence of +-1; maximum excursion z satisfies Kolmogorov-type distribution; used to detect drift` |
| 1377 | `51c8691d` | `Rule` | `Random Excursion and Variant Tests` | `counts visits to states -4..4 in cycles of the walk; chi-squared of the visits distribution per state; requires at least 500 cycles` |
| 1378 | `20fa881b` | `Rule` | `Maurer Universal Statistical Test` | `mean log2 of distances between repeated L-bit blocks (L = 6 to 16, Q = 10*2**L initialisation blocks); expected value tabulated (L = 6: 5.2177052); detects compressibility` |
| 1379 | `922454c1` | `Rule` | `Kolmogorov-Smirnov and Anderson-Darling for Uniformity` | `for real-valued pseudorandom outputs compare the empirical cdf with uniform; KS statistic D sqrt(n) below 1.36 at 5 percent; Anderson-Darling more sensitive in tails; sample sizes at least 100` |
| 1380 | `ab5ddf69` | `Rule` | `Randomness Reliability Rule for Test Batteries` | `apply Bonferroni or Benjamini-Hochberg adjustment over the number of tests; 100 independent tests at level 0.01 produce one expected failure so do not reject on a single failure` |
| 1381 | `3b62cb48` | `Rule` | `Random Walk and Level Crossing Tests of Sequences` | `record maximum and number of returns of the walk of +-1 steps; expected sqrt(2n/pi) maximum scale; used with long-run tests` |
| 1382 | `d2498da8` | `Rule` | `Weyl Equidistribution and Discrepancy Test for Fractional Parts` | `sequence frac(n*alpha) is equidistributed for irrational alpha with discrepancy bounded by O(log N/N) for alpha of bounded type (Fibonacci ratio 0.618); test D_N for general sequences with KS; (Koksma-Hlawka links to integration error)` |
| 1383 | `e1cb301a` | `Rule` | `Low-Discrepancy Sequence Fallback Generators` | `when a sequence must fill space evenly use Halton (bases primes), Sobol (direction numbers), Niederreiter, or Kronecker (frac(n*(alpha_1,...,alpha_d))) with alpha_j = frac(sqrt(p_j)); discrepancy O(log**d N/N) versus O(N**-1/2) random` |


#### P16.C11 Statistical and Pseudorandom Diagnostics Counterexamples and Failure Modes  (leaves 1384..1396, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1384 | `c290c061` | `Rule` | `Counterexample to Berlekamp-Massey Inference` | `the sequence of primes or partitions has no short recurrence; BM returns L about N/2 and a recurrence with no predictive power; reject when predicted next term fails on 5 holdout terms` |
| 1385 | `de9b959c` | `Rule` | `Counterexample to Levin Extrapolation` | `oscillating sequence with two incommensurate frequencies and decay n**-1 is poorly handled by t with one mode; use u/v or the Prony fit with 2 complex modes` |
| 1386 | `7faa3f2f` | `Rule` | `Counterexample to Richardson` | `s_n = S + c*n**-0.5*sin(ln n) (log-periodic correction) has no power expansion; Richardson ladders converge to the wrong value up to the log-periodic amplitude; detect by differences with alternating sign of the extrapolated column` |
| 1387 | `955d7560` | `Rule` | `Counterexample to Ratio Method` | `a_n = n**g*c**n*(1 + (-1)**n/2) has two interleaved subsequences; ratio oscillates 3 to 1/3; analyse even and odd terms separately before fitting` |
| 1388 | `3b077f15` | `Rule` | `Counterexample to PSLQ with Insufficient Digits` | `relation of 6 terms with coefficients of 20 digits requires 120 digits; 60-digit input returns bounded-norm junk; always verify with 10 extra digits` |
| 1389 | `8f61f9bf` | `Rule` | `Counterexample to Aitken on Slowly Varying Ratios` | `s_n = sum 1/k**2 tail ratio r_n = (n/(n+1))**2 near 1; Aitken error remains O(1/n) not smaller` |
| 1390 | `384956a0` | `Rule` | `Counterexample for Miller Recurrence Without Normalisation Sum` | `using a wrong normalisation (e.g. J_0 only when J_0(x) = 0 near root) divides by tiny number; for x near a zero of J_0 use the sum relation 1 = J_0 + 2*sum J_(2k) instead` |
| 1391 | `d53fc98e` | `Rule` | `Counterexample to Correlation Dimension on Small Data` | `N = 1000 points of a 6-dimensional chaotic attractor yield D2 near 2.5 only; the bound N >= 10**(D2/2) fails at D2 = 6` |
| 1392 | `bb7970ed` | `Rule` | `Counterexample to Spectral Test Alone` | `RANDU (multiplier 65539 modulo 2**31) passes one-dimensional tests but all triples lie on 15 planes; the spectral test with t = 3 detects it (textbook statement, figure not rechecked)` |
| 1393 | `27accb13` | `Rule` | `Diagnostics for Extrapolation Reports` | `report the extrapolated value, the last two column differences, the class assumed, the order k and the noise floor; accept when differences decrease monotonically and agree to the target for three columns` |
| 1394 | `c27d70a7` | `Rule` | `Cross-Validation of Guessed Recurrences` | `hold out the last 20 percent of terms; a guessed recurrence is accepted only if it predicts all held-out terms exactly (integer) or to relative 1e-12 (floating); use at least 5 held-out terms` |
| 1395 | `30fddf09` | `Rule` | `Information Criterion for Order Selection` | `choose the order r of a fitted recurrence or mode model by the knee of the singular values or by AIC/BIC computed from residual norm; use for noisy Prony fits` |
| 1396 | `44d4f1dd` | `Rule` | `Limit Certification by Interval Arithmetic of Tail` | `for monotone bounded sequences certify the limit enclosure [s_n, s_n + bound] using a rigorous bound on the next-difference ratio (contraction rate q < 1: error <= abs(d_n)*q/(1 - q)); for log convergence use the integral tail bound` |


#### P16.C12 Asymptotics of Recurrences and Perron-Type Fallbacks  (leaves 1397..1412, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1397 | `3ae6c4ba` | `Rule` | `Poincare-Perron Theorem (fallback): for a_(n+k) + c_1(n)*a_(n+k-1) + ... + c_k(n)*a_n = 0 with c_j(n)` | `c_j and characteristic roots of distinct moduli, the ratio a_(n+1)/a_n tends to a characteristic root; first test for growth rate of a recurrence without closed form; fails when root moduli coincide (use Birkhoff-Trjitzinsky)` |
| 1398 | `7e4d45b2` | `Rule` | `Birkhoff-Trjitzinsky Asymptotic Series for Recurrences` | `solutions of linear recurrences with polynomial coefficients have formal series a_n ~ Gamma(n)**r * mu**n * n**g * (ln n)**q * sum_j c_j*n**(-j/p); coefficients solve by substitution and Newton polygon of the recurrence; cost O(order**3) per exponent; Wimp-Zeilberger and Kauers-Zeilberger algorithms implement it` |
| 1399 | `8402158c` | `Rule` | `Wimp-Zeilberger Asymptotics` | `for holonomic recurrence determine growth by Newton polygon of the indicial polynomial; each polygon edge slope gives exponent r (factorial) and root mu; dominant solution may not be the actual sequence, so the initial values must be projected by numerics (compute 200 terms, fit constants by least squares on dominant terms)` |
| 1400 | `253c00d0` | `Rule` | `Minimal Solution Identification for Three-Term Recurrences` | `the pair of solutions with ratio y_dominant/y_minimal growing; the sequence given by a continued fraction is minimal (Pincherle theorem: continued fraction converges iff a minimal solution exists); gives algorithmic criterion for backward computation` |
| 1401 | `1542e283` | `Rule` | `Pincherle Theorem Check` | `the continued fraction b_0 + K(a_n/b_n) converges to -y_1/y_0 for the minimal solution; test numerically by comparing modified Lentz at truncations N and 2N; difference below 1e-12 certifies minimal behaviour` |
| 1402 | `71e071bb` | `Rule` | `Zeilberger Creative Telescoping for Sums as Sequences` | `when a_n = sum_k F(n, k) with hypergeometric F, the algorithm returns a recurrence for a_n of minimal order; cost solves a linear system whose size grows like (order*degree); fails when F is not proper hypergeometric` |
| 1403 | `df3fd5e0` | `Rule` | `Petkovsek Hyper Algorithm for Hypergeometric Solutions` | `decides whether a linear recurrence with polynomial coefficients has hypergeometric solutions (ratio rational in n) by enumerating leading/trailing coefficient factorisations; cost exponential in worst case for polynomial degrees; fallback when none exists is Abramov d'Alembertian or numerics` |
| 1404 | `eb506367` | `Rule` | `Abramov-Petkovsek Rational Solution Search` | `find rational solutions via denominator bound from the leading coefficient dispersion; cost polynomial; tested on a_(n+1) = (n+1)*a_n/n type` |
| 1405 | `5bf37821` | `Rule` | `Richardson on Recurrence Terms for Hidden Asymptotics` | `compute a_n for n = N, 2N, ..., take ratio a_n/(n**g*mu**n) and extrapolate in 1/n; successive refinement achieves 8 to 12 digits for the constant C with N = 50 to 100 terms` |
| 1406 | `0ca0634e` | `Rule` | `Method of Differences for Polynomial Sequences` | `finite difference table to degree d with constant dth difference identifies polynomial; Newton forward form gives closed form; exact rational arithmetic; detect polynomial of degree 5 from 7 terms with the last difference zero check` |
| 1407 | `9b100779` | `Rule` | `Sequence Acceleration by Continued Fraction Conversion (Quotient-Difference Algorithm)` | `e_k^(n), q_k^(n) from Rutishauser recurrences q_(k+1)^(n) = q_k^(n+1) + e_k^(n+1) - e_k^(n), e_(k+1)^(n) = e_k^(n+1)*q_(k+1)^(n+1)/q_(k+1)^(n); gives continued-fraction (S-fraction or J-fraction) of the generating function and poles by q_k limits (Hadamard detection of poles); unstable for ill-conditioned data` |
| 1408 | `41fdc5c7` | `Rule` | `Stieltjes and Chebyshev Algorithms for Moment Sequences` | `from moments mu_k compute J-fraction coefficients alpha_k, beta_k; condition grows like 10**(1.5 n) for monomial moments on [0,1]; use modified moments with Chebyshev basis or discretised Stieltjes procedure to recover accuracy; for Hamburger or Stieltjes sequences the results are the Jacobi matrix of the measure` |
| 1409 | `c028530c` | `Rule` | `Gauss Quadrature from Moments (Golub-Welsch Reuse)` | `the eigenvalues of the n x n Jacobi matrix (alpha_k, beta_k) give nodes and eigenvector first components squared give weights; cost O(n**2) with QR; applied to estimate limits of moment sequences and to bracket Stieltjes sums` |
| 1410 | `76b8f05f` | `Rule` | `Continued Fraction Acceleration of Limits` | `the convergents of a continued fraction (Wallis, Euler, Gauss) converge for a larger domain than series; evaluate by modified Lentz with tiny = 1e-30; Euler-Wallis recurrence forward; error bound via the tail: convergence rate set by minimal solution ratio` |
| 1411 | `34f5717a` | `Rule` | `Stern-Brocot and Farey Search for Rational Limits` | `bounded denominators q <= Q reach best rational approximations within 1/(q*Q); use for detecting rational limits from numerical data with 12 digits: Q up to 10**5` |
| 1412 | `0d52af69` | `Rule` | `Padé Acceleration of Slowly Convergent Fixed-Point Sequences (Anderson-Shanks Hybrid)` | `for vector sequences use the Anderson window m = 5 to 10 on the residual differences; for scalar use Wynn` |


#### P16.C13 Monte Carlo and Stochastic Sequence Diagnostics  (leaves 1413..1425, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1413 | `275e6da5` | `Rule` | `Integrated Autocorrelation Time and Effective Sample Size` | `tau_int = 1/2 + sum_(k>=1) rho_k with windowing (Sokal: cut at k > c*tau_int with c = 5 to 6); N_eff = N/(2*tau_int); standard error of the mean sqrt(2*tau_int*var/N); failure for heavy-tailed or non-stationary chains` |
| 1414 | `ec70a8f9` | `Rule` | `Batch Means and Overlapping Batch Means` | `split the chain into b batches of length N/b with b = N**(1/2); the variance of batch means estimates asymptotic variance with error O(N**(-1/3)) per Chien-Goldsman-Melamed; consistent without parametric model; cost O(N)` |
| 1415 | `0ed62173` | `Rule` | `Gelman-Rubin R-hat and Split R-hat` | `compare between-chain and within-chain variance: R-hat = sqrt(((n-1)/n*W + B/n)/W); require split R-hat < 1.01 with at least 4 chains of 1000 or more; failure when chains share the same bias` |
| 1416 | `9787b9a8` | `Rule` | `Geweke Diagnostic for Stationarity` | `compare the means of the first 10 percent and last 50 percent of a chain with spectral-density variance estimates; z-score within +-2 for convergence; a drift gives a large value` |
| 1417 | `35c581a5` | `Rule` | `Heidelberger-Welch Stationarity and Half-Width Test` | `iterate discarding initial fractions until a Cramer-von Mises test passes; half-width of the mean confidence interval below a target relative error (0.1); standard in coda` |
| 1418 | `56a690f0` | `Rule` | `Cumulative Sum (CUSUM) Change Point Detection` | `S_k = sum (x_i - mean) with maximum of abs(S_k)/(sigma*sqrt n) distributed as Kolmogorov (sup of Brownian bridge); change point at argmax; level 1.36 for 5 percent` |
| 1419 | `6c2c7300` | `Rule` | `Hill Estimator for Heavy-Tailed Sequences` | `alpha_hat^-1 = (1/k)*sum_(i=1..k) ln(x_(i)/x_(k+1)) over top-k order statistics; choose k by plateau in Hill plot (about sqrt N); infinite-variance cases show alpha below 2 (sample variance diverges); bias for slowly varying correction` |
| 1420 | `3581121a` | `Rule` | `Fit of Extreme Value Distribution to Block Maxima or Exceedances (Pickands-Balkema-de Haan)` | `generalised Pareto fit for excesses over a high threshold u (the 90 to 99 percent quantile); shape xi from maximum likelihood with cost O(N); threshold stability plot to select u` |
| 1421 | `fdd78727` | `Rule` | `Bootstrap Error Estimate for Sequence Limits` | `block bootstrap for dependent data with block length N**(1/3); estimates the standard error of the extrapolated limit with 200 to 1000 resamples; cost 1000 times the extrapolation` |
| 1422 | `ca6bc7a8` | `Rule` | `Martingale Convergence Rate Check` | `for sequences satisfying E(x_(n+1)\|F_n) = x_n use the Azuma-Hoeffding bound P(abs(x_n - x_0) > t) <= 2*exp(-t**2/(2*sum c_k**2)) with bounded increments c_k; gives explicit tails for the limit` |
| 1423 | `e740756b` | `Rule` | `Law of Iterated Logarithm Envelope` | `abs(S_n - n*mu) <= sigma*sqrt(2*n*ln ln n) infinitely often with equality; used as an envelope diagnostic for random walks; useless for finite deterministic sequences` |
| 1424 | `1b1f4a90` | `Rule` | `Stochastic Approximation Step-Size Fallback (Robbins-Monro, Polyak-Ruppert Averaging)` | `x_(n+1) = x_n - a_n*g_n with a_n = a/n**gamma, gamma in (1/2, 1); averaging gives asymptotically optimal variance with rate 1/sqrt(n); the rate of the last iterate is n**(-gamma/2)` |
| 1425 | `66ee43cf` | `Rule` | `Quasi-Monte Carlo Error Rate Estimate by Randomised Shifts` | `Cranley-Patterson random shift with 8 to 32 shifts of a Sobol or lattice rule gives an unbiased estimator and an error estimate from the sample standard deviation across shifts; error O(N**-1*(ln N)**d) for smooth integrands` |


#### P16.C14 Growth-Law Probes and Special Asymptotic Fallbacks for Sequences  (leaves 1426..1443, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1426 | `a1da8f4c` | `Rule` | `Growth Class Probe by Log Transforms` | `slope of ln a_n against ln n constant means polynomial n**g; slope of ln a_n against n constant means exponential; slope of ln ln a_n against n constant means doubly exponential (Sylvester, Fermat numbers); curvature of ln a_n against n*ln n constant means factorial; choose the plot whose slope stabilises first` |
| 1427 | `b6cbc3c0` | `Rule` | `Doubly Exponential Sequence Fit: a_(n+1) ~ a_n**2 gives ln a_n ~ c*2**n; estimate c from ln a_n/2**n` | `c converging with error O(2**-n); example Sylvester: ln a_n/2**n converges quickly because the correction is a_n**-1-sized` |
| 1428 | `d9d5feab` | `Rule` | `Factorial and Stirling Fallback` | `n! ~ sqrt(2*pi*n)*(n/e)**n*(1 + 1/(12n) + 1/(288 n**2) - ...); checked n = 10: relative error of leading term 8.37e-3 against 1/(12n) = 8.33e-3; use Gamma ratios Gamma(n+a)/Gamma(n+b) ~ n**(a-b) with Bernoulli-polynomial corrections` |
| 1429 | `cc0a4df9` | `Rule` | `Hardy-Ramanujan-Rademacher Expansion for Partition-Type Sequences` | `p(n) ~ exp(pi*sqrt(2n/3))/(4*n*sqrt 3) with relative error O(n**-1/2); the improved argument n - 1/24 and Rademacher's convergent series sum_k A_k(n)*(...) give exact values after about sqrt(n) terms; checked n = 100: p = 190569292, leading form 1.99281e8, shifted form 1.98301e8 (both overshoot, convergent series needed for exactness)` |
| 1430 | `d795fe9f` | `Rule` | `Prime Counting Fallback Approximations` | `pi(x) ~ li(x) with error O(sqrt(x)*ln x) under RH; Riemann R(x) = sum mu(k)/k*li(x**(1/k)) improves it to a few units for x up to 10**10; for exact need sieving or Meissel-Lehmer-Lagarias-Miller-Odlyzko with O(x**(2/3)) cost` |
| 1431 | `db0938d5` | `Rule` | `Smoothing by Cesaro, Abel and Riesz Means for Oscillating Sequences` | `the (C,1) mean (1/n)*sum s_k of a bounded oscillating sequence converges when the sequence is Cesaro summable; higher-order (C,k) for polynomially growing amplitude; regular and consistent; slow: error of order 1/n for linear oscillations` |
| 1432 | `9b8bed9f` | `Rule` | `Subtract-Leading-Term-Then-Extrapolate: remove a known asymptotic leading term (like ln n in H_n - ln n) before Richardson to turn a divergent sequence into a convergent one; for H_n - ln n` | `0.5772156649 the error expansion is 1/(2n) - 1/(12n**2) + ..., so 1/n Richardson applies (digit count not rechecked here)` |
| 1433 | `22ade557` | `Rule` | `Even-Odd Subsequence Splitting for Two-Frequency Errors` | `if the error has terms in (-1)**n split into even and odd subsequences, extrapolate each (both converge to the same limit) and compare; difference measures the oscillating amplitude; cheaper than a Levin t with a high order` |
| 1434 | `451a8ecb` | `Rule` | `Variable Change to Fit Algebraic Exponents (h = n**(-1/p))` | `when the error is c*n**(-1/p)*(1 + d/n**(1/p) + ...) use h = n**(-1/p) so that Richardson with integer powers of h applies; need p from the exponent probe` |
| 1435 | `f61da258` | `Rule` | `Power Method Convergence Law` | `x_(k+1) = A*x_k/norm gives eigenvector error O(abs(lambda_2/lambda_1)**k) and Rayleigh quotient error O(abs(lambda_2/lambda_1)**(2k)) for symmetric A; Aitken on the Rayleigh sequence gains a further factor; stagnation when lambda_2 is close to lambda_1 (use Lanczos)` |
| 1436 | `41698106` | `Rule` | `Lanczos Ritz Value Convergence Law` | `for symmetric matrices the extreme Ritz value error after k steps is bounded by (tan(angle)/T_(k-1)(1 + 2*gap))**2; convergence rate (1 - sqrt(gap))-like per step; better than the power method by a square root of the gap ratio` |
| 1437 | `1656c83a` | `Rule` | `Inverse Iteration Shift Law` | `(A - sigma I)**-1 gives rate abs((lambda_1 - sigma)/(lambda_2 - sigma)); Rayleigh quotient iteration is cubic for symmetric A; choose sigma by Gershgorin or by the previous Ritz value` |
| 1438 | `f8d97a93` | `Rule` | `Sequences Generated by Newton-Type Iterations` | `error recurrence e_(n+1) ~ C*e_n**q gives log(1/e_n) doubling for q = 2; count correct digits d_n and check d_(n+1) = q*d_n; checked: Newton on x**2 = 2 doubles digits per step` |
| 1439 | `4a15a8bd` | `Rule` | `Contractive Error Bound for Fixed-Point Sequences (A Posteriori)` | `if g is a contraction with constant L < 1 then abs(x_n - x*) <= L/(1 - L)*abs(x_n - x_(n-1)); needs a certified L (interval derivative bound); Aitken estimate replaces L by observed ratio when not certified` |
| 1440 | `3db3cb7e` | `Rule` | `Kantorovich and Smale alpha-Theory Certification` | `if abs of Newton's first step times a Lipschitz constant satisfies alpha = beta*gamma <= (13 - 3*sqrt 17)/4 = 0.1577 then Newton converges quadratically from x_0; gives certified sequences without exact root knowledge` |
| 1441 | `e0596d81` | `Rule` | `Hankel SVD Denoising (Cadzow Iteration)` | `alternate projection of a noisy sequence onto Hankel matrices of rank r: SVD truncation then anti-diagonal averaging; converges to a rank-r Hankel structure; cost O(N**2 r) per sweep with Lanczos; recovers modes under 10 to 20 dB noise` |
| 1442 | `ce438ce0` | `Rule` | `Gaussian Process and Spline Extrapolation of Limits (Not Recommended Without Model)` | `extrapolation outside the sample window has unbounded error; allowed only when a convergence model (Richardson, Levin) fails and only with reported error from the posterior; prefer a model-based fit` |
| 1443 | `28bbb61f` | `Rule` | `Window Choice for Asymptotic Fits (Stability Plot)` | `repeat the fit on windows n0..N for several n0 and check the parameter against n0; plateau in n0 indicates asymptotic regime; the trend 1/n0 indicates missing correction terms, add an extra term` |


# 17. REGENERATION
Rebuild `.vseq` from `sequences.md` whenever the embedded SHA-256 (§16.3) changes.
