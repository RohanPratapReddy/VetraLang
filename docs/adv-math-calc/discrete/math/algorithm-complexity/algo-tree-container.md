# ALGORITHM ANALYSIS AND COMPLEXITY TREE CONTAINER — `AlgoTree` (`$std::tree::algo`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `algorithm-analysis-complexity.md`

- **NOTE**: New **sub-namespace member** `$std::tree::algo` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1135 entries** of [`algorithm-analysis-complexity.md`](./algorithm-analysis-complexity.md) (1135 table rows + 0 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16531..E16538` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"algorithm analysis and complexity: bounds, data structures, approximation, lower bounds and practical fallbacks"*

```mermaid
flowchart LR
    CAT["algorithm-analysis-complexity.md<br/>(1135 entries)"] --> BLD["AlgoTreeBuilder"] --> V[".valgo (mmap, CRC32C)"] --> TREE["AlgoTree"] --> EMIT["AlgoEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **17 Parts**, **42 Chapters**, **80 Groups**, **1135 Leaves** (0 rules + 1135 rows), **140 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **19460 B (~19.0 KiB)**; Cold (Tier 4) = 16N: 18160 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: AlgoLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: AlgoBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: AlgoLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.valgo` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`AlgoEpochGuard`); `.valgo` magic `"VALGO"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16531..E16538`)
```vetra
$struct: $state_algotree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_algotree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_algotree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_algotree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_algotree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_algotree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_algotree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "algo_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_algotree_empty;
    $transition: ($from <- &$state_algotree_empty,          $to <- &$state_algotree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_algotree_ingesting; }
    $transition: ($from <- &$state_algotree_ingesting,      $to <- &$state_algotree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_algotree_canonicalizing; }
    $transition: ($from <- &$state_algotree_canonicalizing, $to <- &$state_algotree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_algotree_phf_building; }
    $transition: ($from <- &$state_algotree_phf_building,   $to <- &$state_algotree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_algotree_frozen_ready; }
    $transition: ($from <- &$state_algotree_empty,          $to <- &$state_algotree_mmap_readonly,  $guard <- (valgo_opened == true))            { $current_state <- &$state_algotree_mmap_readonly; }
    $transition: ($from <- &$state_algotree_mmap_readonly,  $to <- &$state_algotree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_algotree_corrupted; }
}
$struct: AlgoRuleNotFound        { u32 code <- 16531u; str error_id <- "E16531"; str head; str message; }
$struct: AlgoOutsideValidity     { u32 code <- 16532u; str error_id <- "E16532"; u32 leaf; str validity_note; str message; }
$struct: AlgoCatalogCorruptError { u32 code <- 16538u; str error_id <- "E16538"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { AlgoLeafHot, AlgoBranchRecord, AlgoLeafCold,
               $state_algotree_empty, $state_algotree_ingesting, $state_algotree_canonicalizing, $state_algotree_phf_building, $state_algotree_frozen_ready, $state_algotree_mmap_readonly, $state_algotree_corrupted,
               AlgoRuleNotFound, AlgoOutsideValidity, AlgoCatalogCorruptError },
    $stmac:  { algo_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`algorithm-analysis-complexity.md`](./algorithm-analysis-complexity.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **COST MODELS AND ASYMPTOTIC NOTATION** | 0 | 68 | 68 |
| P01.C01 | Cost Models | 0 | 20 | 20 |
| P01.C02 | Asymptotic Notation Algebra | 20 | 54 | 34 |
| P01.C03 | Growth Rate Tables | 54 | 68 | 14 |
| **P02** | **RECURRENCES AND DIVIDE AND CONQUER** | 68 | 122 | 54 |
| P02.C01 | Cost Recurrences and Solutions (general solution theory is in recurrences-genfuncs and difference-equations; only algorithm-specific forms here) | 68 | 95 | 27 |
| P02.C02 | Divide and Conquer Principles | 95 | 114 | 19 |
| P02.C03 | Recurrence Solving Techniques for Algorithms | 114 | 122 | 8 |
| **P03** | **AMORTISED, AVERAGE-CASE AND PROBABILISTIC ANALYSIS** | 122 | 192 | 70 |
| P03.C01 | Amortised Analysis | 122 | 154 | 32 |
| P03.C02 | Average-Case Counts with Exact Values | 154 | 192 | 38 |
| **P04** | **SORTING, SELECTION AND ORDER STATISTICS** | 192 | 255 | 63 |
| P04.C01 | Comparison Sorting Bounds | 192 | 209 | 17 |
| P04.C02 | Named Sorting Algorithms | 209 | 244 | 35 |
| P04.C03 | Selection and Order Statistics | 244 | 255 | 11 |
| **P05** | **SEARCHING AND DATA STRUCTURES** | 255 | 349 | 94 |
| P05.C01 | Searching Algorithms | 255 | 276 | 21 |
| P05.C02 | Binary Search Trees and Balanced Trees | 276 | 315 | 39 |
| P05.C03 | Heaps, Queues and Disjoint Sets | 315 | 349 | 34 |
| **P06** | **GRAPH AND NETWORK ALGORITHMS** | 349 | 429 | 80 |
| P06.C01 | Graph Traversal and Shortest Paths (graph-theoretic definitions are in graph-theory) | 349 | 376 | 27 |
| P06.C02 | Minimum Spanning Trees, Matching and Flows | 376 | 407 | 31 |
| P06.C03 | Further Graph Algorithms | 407 | 429 | 22 |
| **P07** | **STRING AND TEXT ALGORITHMS** | 429 | 490 | 61 |
| P07.C01 | Pattern Matching | 429 | 458 | 29 |
| P07.C02 | Suffix Structures and Compression | 458 | 490 | 32 |
| **P08** | **DYNAMIC PROGRAMMING AND GREEDY ALGORITHMS** | 490 | 559 | 69 |
| P08.C01 | Dynamic Programming Recurrences | 490 | 535 | 45 |
| P08.C02 | Greedy Algorithms and Matroids | 535 | 559 | 24 |
| **P09** | **ALGEBRAIC AND NUMERIC ALGORITHMS** | 559 | 616 | 57 |
| P09.C01 | Integer Arithmetic and Number-Theoretic Algorithms (number-theory holds the theorems; here costs) | 559 | 584 | 25 |
| P09.C02 | Matrix and Polynomial Algorithms | 584 | 616 | 32 |
| **P10** | **RANDOMISED ALGORITHMS** | 616 | 658 | 42 |
| P10.C01 | Randomised Algorithm Principles | 616 | 658 | 42 |
| **P11** | **APPROXIMATION ALGORITHMS AND INAPPROXIMABILITY** | 658 | 713 | 55 |
| P11.C01 | Approximation Ratios of Named Problems | 658 | 694 | 36 |
| P11.C02 | Approximation Schemes and Techniques | 694 | 713 | 19 |
| **P12** | **PARAMETERISED COMPLEXITY** | 713 | 751 | 38 |
| P12.C01 | Parameterised Complexity Basics | 713 | 751 | 38 |
| **P13** | **LOWER BOUNDS AND COMPLEXITY CLASSES** | 751 | 797 | 46 |
| P13.C01 | Lower Bound Techniques (hierarchy theorems, Cook-Levin and Turing-machine classes are in automata-languages; only algorithmic use here) | 751 | 772 | 21 |
| P13.C02 | Complexity Class Inclusions and Facts | 772 | 797 | 25 |
| **P14** | **NP-COMPLETE PROBLEMS AND REDUCTIONS** | 797 | 894 | 97 |
| P14.C01 | NP-Completeness Foundations (Cook-Levin proof is in automata-languages) | 797 | 811 | 14 |
| P14.C02 | Karp-Style Reduction Chain | 811 | 837 | 26 |
| P14.C03 | Standard List of NP-Complete Problems (Garey-Johnson categories) | 837 | 894 | 57 |
| **P15** | **GEOMETRIC AND PARALLEL ALGORITHMS** | 894 | 950 | 56 |
| P15.C01 | Computational Geometry Costs | 894 | 923 | 29 |
| P15.C02 | Parallel and Distributed Algorithm Costs | 923 | 950 | 27 |
| **P16** | **CACHE-OBLIVIOUS AND EXTERNAL MEMORY** | 950 | 984 | 34 |
| P16.C01 | External Memory and Cache-Oblivious Bounds | 950 | 984 | 34 |
| **P17** | **FALLBACK AND APPROXIMATION METHODS: ALGORITHM ANALYSIS** | 984 | 1135 | 151 |
| P17.C01 | Decision Criteria When Exact or Optimal Algorithms Are Infeasible | 984 | 996 | 12 |
| P17.C02 | Approximation Schemes and Rounding with Constants | 996 | 1018 | 22 |
| P17.C03 | Heuristics and Metaheuristics with Guarantees or Diagnostics | 1018 | 1043 | 25 |
| P17.C04 | FPT, Kernel and Exact Exponential Practice | 1043 | 1062 | 19 |
| P17.C05 | Sketching, Sampling and Streaming with Error Laws | 1062 | 1095 | 33 |
| P17.C06 | Cache-Aware Tuning and Memory-Hierarchy Methods | 1095 | 1115 | 20 |
| P17.C07 | Parallel and GPU Variants with Costs and Failure Modes | 1115 | 1135 | 20 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `algorithm-analysis-complexity.md`, 1476 lines, SHA-256 `77e0997d682433e82f52fb63d41a62884cd5cc954f099044ed3e8daa0ebbbf4e` |
| Table rows parsed | 1135 |
| Rule lines parsed | 0 |
| **Leaves emitted below** | **1135** |
| Source pipe-lines accounted for | 1299 = 1135 rows + 0 rule rows + 42 header rows + 42 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1135 of 1135 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — COST MODELS AND ASYMPTOTIC NOTATION  (leaves 0..67)


#### P01.C01 Cost Models  (leaves 0..19, 20 leaves)

> Scope: Algorithm analysis and complexity, the discrete counterpart of asymptotics and numerical cost: cost models (RAM, word-RAM, comparison, decision tree, external memory, cache-oblivious, PRAM), asymptotic notation algebra (pointers to discrete-asymptotics for the analytic theory), recurrences and divide and conquer (master theorem proper lives in recurrences-genfuncs), amortised and expected analysis, sorting and selection with exact counts, searching and data-structure bounds, graph, string and geometric algorithms, dynamic programming recurrences, greedy and matroid results, algebraic divide and conquer (Karatsuba, Strassen, FFT), randomised algorithms, approximation ratios, parameterised complexity, lower bounds, complexity-class inclusions and NP-complete problems with reductions, cache and external-memory bounds, and a closing part of fallback and approximation methods for when exact or optimal algorithms are infeasible.

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Machine models** | |
| 0 | `be30b9dd` | `Row` | `Unit-cost RAM` | `Each arithmetic, comparison, load, store and jump costs 1 regardless of operand size; unsound if numbers can grow beyond O(log n) bits without charge (repeated squaring gives 2**(2**k) in k steps)` |
| 1 | `942179fa` | `Row` | `Logarithmic-cost RAM` | `An operation on integer x costs Theta(log\|x\|); multiplication of b-bit numbers costs M(b); the honest model for big-integer work` |
| 2 | `2120edf8` | `Row` | `Word-RAM` | `Words of w >= log2 n bits, constant-time +,-,*, AND, OR, shifts on words; basis of fusion trees, van Emde Boas, radix sort bounds` |
| 3 | `09953d03` | `Row` | `Pointer machine` | `Memory is a graph of records reached by pointers; no address arithmetic; lower bounds for union-find (Tarjan) hold here, Theta(alpha(n)) amortised per operation` |
| 4 | `bba6d68f` | `Row` | `Cell-probe model` | `Only memory accesses are charged; lower bounds Omega(log n / log log n) for dynamic connectivity-type problems (Patrascu-Demaine Omega(log n))` |
| 5 | `876f64d1` | `Row` | `Comparison model` | `Only comparisons of keys are charged and keys are opaque; sorting needs ceil(log2 n!) comparisons in the worst case` |
| 6 | `11e3b559` | `Row` | `Algebraic decision tree` | `Nodes test sign of a polynomial of bounded degree in the inputs; Ben-Or: a set with W connected components needs Omega(log W - n) steps; element distinctness Omega(n log n)` |
| 7 | `8ff07447` | `Row` | `PRAM (EREW, CREW, CRCW)` | `Synchronous shared-memory processors; work W, span (depth) D, Brent bound T_p <= W/p + D; CRCW variants Common, Arbitrary, Priority` |
| 8 | `d127dfa8` | `Row` | `Work-span (fork-join) model` | `Parallelism = W/D; greedy scheduler time T_p <= W/p + D; randomised work stealing gives expected T_p = W/p + O(D)` |
| 9 | `a0650598` | `Row` | `External memory (I/O) model` | `Memory M words, block size B, cost = block transfers; scan(N)=N/B, sort(N)=(N/B) log_(M/B) (N/B) (Aggarwal-Vitter 1988)` |
| 10 | `72fc1be5` | `Row` | `Cache-oblivious model` | `I/O model with unknown M,B and ideal optimal replacement; tall-cache assumption M = Omega(B**2) needed for optimal sorting` |
| 11 | `ffe13d18` | `Row` | `Streaming model` | `One or few passes, memory o(n); lower bounds from communication complexity` |
| 12 | `1fc1103b` | `Row` | `Quantum query model` | `Cost is queries to an oracle; Grover search Theta(sqrt(n)), collision Theta(n**(1/3))` |
| | | | **Input-size conventions** | |
| 13 | `480bdaed` | `Row` | `Size of integer` | `Input size of integer N is ceil(log2(N+1)) bits; an algorithm polynomial in N is pseudo-polynomial, not polynomial` |
| 14 | `97a33941` | `Row` | `Pseudo-polynomial time` | `Polynomial in the numeric value of the input; knapsack O(nW) and subset-sum O(nT) are pseudo-polynomial, problems remain NP-hard (weakly NP-hard)` |
| 15 | `722c8c85` | `Row` | `Strong NP-hardness` | `NP-hard even when numbers are bounded by a polynomial in the input length; 3-Partition and bin packing are strongly NP-hard, no pseudo-polynomial algorithm unless P=NP` |
| 16 | `e05909e7` | `Row` | `Worst, average, best case` | `T_worst(n)=max over inputs of size n, T_avg(n)=E over a stated input distribution, T_best(n)=min; the distribution must be stated for an average-case claim` |
| 17 | `8397358c` | `Row` | `Smoothed analysis` | `Max over inputs of expected cost under small random perturbation (Spielman-Teng); explains simplex polynomial smoothed complexity` |
| 18 | `81bef3a7` | `Row` | `Competitive ratio` | `Online algorithm cost / offline optimum, worst over sequences; LRU and FIFO are k-competitive with cache size k` |
| 19 | `2c485f2f` | `Row` | `Instance-optimality` | `Cost within constant factor of best algorithm on every instance (up to permutation); Fagin-Lotem-Naor threshold algorithm` |


#### P01.C02 Asymptotic Notation Algebra  (leaves 20..53, 34 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Definitions** | |
| 20 | `c83a9729` | `Row` | `Big-O` | `f=O(g) iff exists c>0, n0 with 0<=f(n)<=c g(n) for all n>=n0` |
| 21 | `174fe63f` | `Row` | `Big-Omega` | `f=Omega(g) iff g=O(f) (Knuth convention); Hardy-Littlewood Omega means limsup f/g > 0, not the same as Knuth` |
| 22 | `2a7ac360` | `Row` | `Big-Theta` | `f=Theta(g) iff f=O(g) and f=Omega(g)` |
| 23 | `0714e111` | `Row` | `Little-o` | `f=o(g) iff lim f/g = 0` |
| 24 | `454298f7` | `Row` | `Little-omega` | `f=omega(g) iff g=o(f), equivalently lim f/g = inf` |
| 25 | `fdc13e19` | `Row` | `Tilde-O` | `f=O~(g) iff f=O(g log**k g) for some constant k; hides polylog factors` |
| 26 | `fd629414` | `Row` | `Soft-theta and O*` | `O*(g) hides polynomial factors in the input length, used for exponential-time algorithms such as O*(1.2**n)` |
| 27 | `6308985c` | `Row` | `Asymptotic equivalence` | `f ~ g iff f/g -> 1; stronger than Theta (see discrete-asymptotics for expansion theory)` |
| | | | **Algebra of O** | |
| 28 | `522a23d6` | `Row` | `Sum rule` | `O(f)+O(g) = O(max(f,g)) for nonnegative functions` |
| 29 | `36a4e292` | `Row` | `Product rule` | `O(f) O(g) = O(f g) and f O(g) = O(f g)` |
| 30 | `75956725` | `Row` | `Transitivity` | `f=O(g), g=O(h) imply f=O(h); same for Omega, Theta, o, omega` |
| 31 | `5fe0338f` | `Row` | `Reflexivity and symmetry` | `f=Theta(f); f=Theta(g) iff g=Theta(f); O and Omega are not symmetric` |
| 32 | `6986ee01` | `Row` | `Duality` | `f=O(g) iff g=Omega(f); f=o(g) iff g=omega(f)` |
| 33 | `2f581690` | `Row` | `Limit test` | `lim f/g exists finite nonzero gives Theta; lim = 0 gives o (and O); lim = inf gives omega (and Omega); a failing limit says nothing (oscillation, e.g. n(2+sin n))` |
| 34 | `ffbdeb59` | `Row` | `Max-sum equivalence` | `f+g = Theta(max(f,g)) for f,g>=0` |
| 35 | `3362b9d2` | `Row` | `Exponent change` | `f=O(g) does not imply 2**f=O(2**g) (f=2n, g=n); true for polynomial and logarithmic bases only with Theta of the exponent difference bounded` |
| 36 | `c75c75ce` | `Row` | `Logarithm bases` | `log_a n = Theta(log_b n) for fixed a,b>1; but a**n and b**n are not Theta-equivalent for a!=b` |
| 37 | `5cd3c5a6` | `Row` | `Polylog vs polynomial` | `(log n)**k = o(n**eps) for all k and eps>0` |
| 38 | `2177b32b` | `Row` | `Polynomial vs exponential` | `n**k = o(c**n) for all k and c>1` |
| 39 | `9338ac2a` | `Row` | `Exponential vs factorial` | `c**n = o(n!) for any constant c; n! = o(n**n); log n! = Theta(n log n)` |
| 40 | `7ead9c97` | `Row` | `Stirling bound` | `n! = sqrt(2*pi*n) (n/e)**n (1+1/(12n)+O(1/n**2)); (n/e)**n <= n! <= e n (n/e)**n` |
| 41 | `d703fcd0` | `Row` | `Harmonic numbers` | `H_n = ln n + gamma + 1/(2n) - 1/(12 n**2) + O(1/n**4), gamma = 0.5772156649...` |
| 42 | `2333d052` | `Row` | `Iterated logarithm` | `log* n = number of times log2 applied until value <= 1; log* 65536 = 4, log* 2**65536 = 5` |
| 43 | `406a46d1` | `Row` | `Inverse Ackermann` | `alpha(n) = min k with A(k,k) >= n; alpha(n) <= 4 for all n below 2**(2**(2**65536)) of practical size` |
| 44 | `dbe9365f` | `Row` | `Slow-growing hierarchy` | `1 < log* n < log log n < log n < sqrt(n) < n < n log n < n**2 < n**3 < 2**n < n! < n**n < 2**(2**n)` |
| 45 | `356436c5` | `Row` | `Ordering of fractional powers` | `n**(1/log log n) = omega(polylog) and o(n**eps); quasi-polynomial 2**(log n)**k lies strictly between polynomial and sub-exponential` |
| 46 | `040aa098` | `Row` | `Subexponential` | `2**o(n); L_n[a,c] = exp((c+o(1)) (ln n)**a (ln ln n)**(1-a)), a=1/3 for the number field sieve, a=1/2 for the quadratic sieve` |
| | | | **Pitfalls** | |
| 47 | `abad55d6` | `Row` | `Hidden constants` | `O(n) with constant 10**6 loses to O(n log n) with constant 1 for every n below 2**(10**6); galactic algorithms (Coppersmith-Winograd family, Lipton-Regan) are not practical` |
| 48 | `145bf250` | `Row` | `Induction pitfall` | `Proving T(n)=O(n) from T(n)=2T(n/2)+n by assuming T(k)<=ck gives T(n)<=cn+n, which does not close the induction; the constant must be stated before induction` |
| 49 | `f60fbcac` | `Row` | `O inside a sum` | `sum_(i=1..n) O(i) is O(n**2) only when the constant is uniform over i; O(i) with i-dependent constants may be larger` |
| 50 | `698e78a5` | `Row` | `Tilde sloppiness` | `n log n = O~(n) is true, but O~ hides factors up to every polylog; never compare two O~ bounds without stating k` |
| 51 | `16ca58f6` | `Row` | `Amortised vs worst-case` | `O(1) amortised does not bound a single operation; a dynamic array append can take Theta(n)` |
| 52 | `acfcef44` | `Row` | `Fine print on Omega` | `f=Omega(g) is a lower bound on the function, not on the problem; a problem lower bound needs every algorithm` |
| 53 | `57481b10` | `Row` | `Problem upper vs lower` | `Problem complexity T(n) is O(f) if some algorithm achieves f, Omega(g) if every algorithm needs g; tight when f=Theta(g)` |


#### P01.C03 Growth Rate Tables  (leaves 54..67, 14 leaves)

| ord | key | kind | expression | Value or comparison |
|---:|:---|:---|:---|:---|
| | | | **Concrete values** | |
| 54 | `03bc4c48` | `Row` | `n=10, 100, 1000 for log2 n` | `3.32, 6.64, 9.97` |
| 55 | `4f5307ee` | `Row` | `n=10, 100, 1000 for n log2 n` | `33, 664, 9966` |
| 56 | `f2ebd6ef` | `Row` | `n=20, 30, 40, 50 for 2**n` | `1.05e6, 1.07e9, 1.10e12, 1.13e15` |
| 57 | `39b52fa1` | `Row` | `n=10, 15, 20 for n!` | `3628800, 1.31e12, 2.43e18` |
| 58 | `d7104512` | `Row` | `Doubling n effect` | `n: x2; n log n: x2+; n**2: x4; n**3: x8; 2**n: squared; n!: grows by factor 2n` |
| 59 | `898403f3` | `Row` | `Tenfold machine speedup effect` | `Largest solvable n multiplies by 10 (n), about 3.16 (n**2), about 2.15 (n**3), adds log2 10 = 3.3 (2**n)` |
| | | | **Common run-time classes** | |
| 60 | `0c566140` | `Row` | `Constant O(1)` | `Array index, hash probe (expected), stack push (amortised)` |
| 61 | `064a60e2` | `Row` | `Logarithmic O(log n)` | `Binary search, balanced-tree operations, heap insertion` |
| 62 | `6c39dbae` | `Row` | `Linear O(n)` | `Scan, selection (median of medians), KMP, BFS and DFS O(V+E)` |
| 63 | `b0d7e240` | `Row` | `Linearithmic O(n log n)` | `Merge sort, heap sort, FFT, convex hull, closest pair, sweep-line segment intersection counting` |
| 64 | `00811881` | `Row` | `Quadratic O(n**2)` | `Insertion sort, edit distance DP, all-pairs naive, Dijkstra with array` |
| 65 | `a8503980` | `Row` | `Cubic O(n**3)` | `Floyd-Warshall, naive matrix multiply, Gaussian elimination, Hungarian method` |
| 66 | `8ccbbad1` | `Row` | `Exponential O(c**n)` | `Subset-sum meet in the middle O*(2**(n/2)), TSP Held-Karp O(n**2 2**n), 3-SAT best known O*(1.307**n) randomised (PPSZ-type, Hertli)` |
| 67 | `ead382a5` | `Row` | `Factorial O(n!)` | `Brute-force permutations; TSP naive` |


### Part P02 — RECURRENCES AND DIVIDE AND CONQUER  (leaves 68..121)


#### P02.C01 Cost Recurrences and Solutions (general solution theory is in recurrences-genfuncs and difference-equations; only algorithm-specific forms here)  (leaves 68..94, 27 leaves)

| ord | key | kind | expression | Solution |
|---:|:---|:---|:---|:---|
| | | | **Standard algorithm recurrences** | |
| 68 | `68976250` | `Row` | `T(n)=T(n-1)+1` | `Theta(n); linear scan, recursion depth n` |
| 69 | `2796fbfd` | `Row` | `T(n)=T(n-1)+n` | `n(n+1)/2 + T(0) = Theta(n**2); selection sort comparisons, worst quicksort` |
| 70 | `49f8f395` | `Row` | `T(n)=T(n/2)+1` | `floor(log2 n)+1 with T(1)=1; binary search worst case` |
| 71 | `7af940b8` | `Row` | `T(n)=T(n/2)+n` | `Theta(n); geometric series 2n, quickselect average with halving` |
| 72 | `c948b875` | `Row` | `T(n)=2T(n/2)+1` | `Theta(n); tree traversal; T(n)=2n-1 for n=2**k, T(1)=1` |
| 73 | `7a483c18` | `Row` | `T(n)=2T(n/2)+n` | `n log2 n + n for n=2**k, T(1)=1; merge sort shape` |
| 74 | `02fdf28c` | `Row` | `T(n)=2T(n/2)+n log n` | `Theta(n log**2 n); Master theorem case 2 with k=1 (see Master theorem in recurrences-genfuncs)` |
| 75 | `50fcedeb` | `Row` | `T(n)=3T(n/2)+n` | `Theta(n**(log2 3)) = Theta(n**1.585); Karatsuba` |
| 76 | `49185b56` | `Row` | `T(n)=4T(n/2)+n` | `Theta(n**2); schoolbook-by-halves multiplication` |
| 77 | `e6ea2acf` | `Row` | `T(n)=7T(n/2)+n**2` | `Theta(n**(log2 7)) = Theta(n**2.807); Strassen` |
| 78 | `85702eec` | `Row` | `T(n)=8T(n/2)+n**2` | `Theta(n**3); block matrix multiplication` |
| 79 | `81bc2fc7` | `Row` | `T(n)=T(n/3)+T(2n/3)+n` | `Theta(n log n); unbalanced split with sum of fractions 1 (Akra-Bazzi)` |
| 80 | `73951a18` | `Row` | `T(n)=T(n/5)+T(7n/10)+n` | `Theta(n); median-of-medians selection, 1/5+7/10 < 1` |
| 81 | `44fbf85c` | `Row` | `T(n)=T(sqrt n)+1` | `Theta(log log n); van Emde Boas, interpolation search; substitute n=2**m` |
| 82 | `259bd5cd` | `Row` | `T(n)=2T(sqrt n)+log n` | `Theta(log n log log n); substitution m=log n gives S(m)=2S(m/2)+m` |
| 83 | `71b48af8` | `Row` | `T(n)=sqrt(n) T(sqrt n)+n` | `Theta(n log log n); van Emde Boas style sqrt split with linear combine` |
| 84 | `cf4e303d` | `Row` | `T(n)=T(n-1)+T(n-2)+1` | `Fibonacci-like, Theta(phi**n) with phi=(1+sqrt 5)/2; naive Fibonacci recursion makes 2F(n+1)-1 calls` |
| 85 | `729d89b0` | `Row` | `T(n)=2T(n-1)+1` | `2**n - 1; Towers of Hanoi minimal moves` |
| 86 | `38d3e9c9` | `Row` | `T(n)=T(n-1)+log n` | `log n! = Theta(n log n)` |
| 87 | `a776570c` | `Row` | `T(n)=n T(n-1)` | `n!; recursion enumerating permutations` |
| 88 | `8e7048e6` | `Row` | `T(n)=T(n-a)+T(a)+n` | `Theta(n**2/a) for constant a>=1; unbalanced split cost` |
| | | | **Closed forms for powers of two** | |
| 89 | `9067fa51` | `Row` | `Merge sort worst-case comparisons` | `W(n)=W(ceil(n/2))+W(floor(n/2))+n-1 -> n ceil(log2 n) - 2**ceil(log2 n) + 1` |
| 90 | `523026fe` | `Row` | `Merge sort best-case comparisons` | `sum over levels of floor(n/2) = (n/2) log2 n for n=2**k; in general Theta(n log n)` |
| 91 | `7fdee0b5` | `Row` | `Binary insertion sort` | `Comparisons n log2 n - Theta(n) in every case (about ceil(log2 (i+1)) for the i-th item) but moves Theta(n**2) worst and average` |
| 92 | `284f0430` | `Row` | `Karatsuba multiplications` | `M(2**k)=3**k single-digit multiplications for 2**k-digit operands` |
| 93 | `eba457ca` | `Row` | `Strassen flop count` | `7 n**(log2 7) - 6 n**2 arithmetic operations for the 18-addition form recursing to 1x1 blocks (Higham); 7**k scalar multiplications` |
| 94 | `5d73cedb` | `Row` | `Hanoi minimal moves` | `2**n - 1 (Lucas), proved by induction; optimal for the three-peg problem` |


#### P02.C02 Divide and Conquer Principles  (leaves 95..113, 19 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Master theorem usage** | |
| 95 | `1b5e3f46` | `Row` | `Master theorem cases` | `T(n)=aT(n/b)+f(n), a>=1,b>1: f=O(n**(log_b a - eps)) -> Theta(n**log_b a); f=Theta(n**log_b a log**k n) -> Theta(n**log_b a log**(k+1) n); f=Omega(n**(log_b a + eps)) with regularity a f(n/b)<=c f(n), c<1 -> Theta(f); proof in recurrences-genfuncs` |
| 96 | `b32ec5f4` | `Row` | `Gaps in the master theorem` | `Between cases (f=n**log_b a / log n) the theorem does not apply; use Akra-Bazzi or recursion tree: T(n)=2T(n/2)+n/log n -> Theta(n log log n)` |
| 97 | `a8a258a9` | `Row` | `Akra-Bazzi` | `T(x)=g(x)+sum a_i T(b_i x + h_i(x)), find p with sum a_i b_i**p = 1; T(x)=Theta(x**p (1+ integral(1..x) g(u)/u**(p+1) du)) given polynomial growth of g and \|h_i\|=O(x/log**2 x)` |
| 98 | `d57856c7` | `Row` | `Floors and ceilings` | `Replacing n/b by floor or ceiling does not change the Theta of master-theorem recurrences (Cormen et al., Section 4.6)` |
| 99 | `cd68f20a` | `Row` | `Recursion tree method` | `Total = sum over levels of (number of subproblems) x (cost per subproblem); level i has a**i nodes of size n/b**i; leaves count a**(log_b n) = n**(log_b a)` |
| 100 | `80741d0f` | `Row` | `Combine cost dominates` | `Root-heavy trees (case 3) give Theta(f(n)); leaf-heavy trees (case 1) give Theta(n**log_b a); balanced (case 2) log factor` |
| 101 | `220302df` | `Row` | `Unbalanced splits` | `Quicksort with split ratio alpha:(1-alpha) costs n log n / H(alpha) with H(alpha) = -alpha ln alpha - (1-alpha) ln(1-alpha) comparisons` |
| 102 | `9148503f` | `Row` | `Reducing the number of subproblems` | `Karatsuba (3 not 4), Strassen (7 not 8), Toom-Cook-k (2k-1 not k**2) trade extra additions for fewer multiplications` |
| 103 | `ddb57c40` | `Row` | `Cutoff` | `Switching to the iterative base case below size n0 (insertion sort at 8-32, schoolbook at 16-64 words, naive matmul at ~64-128) is a constant-factor optimisation, leaving Theta unchanged` |
| 104 | `7b695a2a` | `Row` | `Parallel merge sort` | `Sequential merge gives span Theta(n); merge by binary-search splitting gives span O(log**2 n) and work O(n log n) for the sort` |
| 105 | `c7651b15` | `Row` | `Closest-pair recurrence` | `T(n)=2T(n/2)+O(n) with strip check of at most 7 (or 6) points ahead sorted by y -> Theta(n log n)` |
| 106 | `e73f18db` | `Row` | `Maximum-subarray D and C` | `T(n)=2T(n/2)+Theta(n) -> Theta(n log n); Kadane's scan is Theta(n)` |
| 107 | `b793d15c` | `Row` | `Skyline` | `T(n)=2T(n/2)+Theta(n) -> Theta(n log n)` |
| 108 | `f6babf72` | `Row` | `Counting inversions` | `Merge-sort based, Theta(n log n); lower bound Omega(n log n) in comparison model, O(n sqrt(log n)) word-RAM` |
| 109 | `768ebe89` | `Row` | `Convex hull D and C` | `T(n)=2T(n/2)+O(n) with linear-time bridge merge -> Theta(n log n); Kirkpatrick-Seidel marriage-before-conquest O(n log h) in output size h` |
| 110 | `107afd58` | `Row` | `Chan's algorithm` | `Convex hull in O(n log h) using guessing m=2**(2**t) and grouping in n/m hulls; time sum_t n 2**t over t <= log log h` |
| 111 | `b50a1cd7` | `Row` | `Fast polynomial multiplication` | `FFT-based, O(n log n) operations; Schonhage-Strassen O(n log n log log n) bits for integers, Harvey-van der Hoeven O(n log n) bit complexity` |
| 112 | `751e6316` | `Row` | `Karatsuba exponent` | `log2 3 = 1.58496...; Toom-3 gives log3 5 = 1.46497; Toom-k gives log_k (2k-1)` |
| 113 | `2f04e9a2` | `Row` | `Matrix exponent omega` | `Best known upper bound omega < 2.3714 (Alman-Duan-Vassilevska Williams-Xu-Xu-Zhou 2024); lower bound only trivial omega>=2; Strassen omega<=2.807` |


#### P02.C03 Recurrence Solving Techniques for Algorithms  (leaves 114..121, 8 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Methods** | |
| 114 | `d618ad02` | `Row` | `Substitution (guess and verify)` | `Guess T(n)<=c g(n) - lower-order term, verify by induction; subtract a lower-order term to rescue induction (T(n)=2T(n/2)+1 -> T(n)<=cn-1)` |
| 115 | `651ef7f0` | `Row` | `Change of variable` | `n=2**m turns T(n)=2T(sqrt n)+log n into S(m)=2S(m/2)+m; solve for S then return` |
| 116 | `431d84a3` | `Row` | `Iteration (unrolling)` | `Expand T(n)=T(n-1)+f(n) to T(0)+sum f(k); for T(n)=aT(n/b)+f(n) get sum_(i=0..log_b n -1) a**i f(n/b**i) + Theta(n**log_b a)` |
| 117 | `1c6168ba` | `Row` | `Characteristic equation` | `Linear homogeneous constant coefficients: roots r_i with multiplicity m_i give sum P_i(n) r_i**n with deg P_i < m_i; e.g. T(n)=T(n-1)+T(n-2)` |
| 118 | `f4ccf611` | `Row` | `Generating-function method` | `Expected-cost recurrences (quicksort) turn into ODEs for the generating function; see Generating functions in recurrences-genfuncs` |
| 119 | `70dfaeb6` | `Row` | `Amortised recurrences` | `Potential-function bound sum c_i <= sum c^_i + Phi(0) - Phi(end); see AMORTISED part` |
| 120 | `2f7072c3` | `Row` | `Probabilistic recurrences` | `Karp: T(n)=1+T(n-X), E[X]>=m(n)... with n -> reduction E[X] >= m(n): expected T <= integral(1..n) dx/m(x), and tail bounds hold (Karp 1994)` |
| 121 | `6261bc6d` | `Row` | `Exact randomised quicksort` | `C(n)=n-1+(2/n) sum_(k=0..n-1) C(k), C(0)=C(1)=0; solution C(n)=2(n+1)H_n - 4n` |


### Part P03 — AMORTISED, AVERAGE-CASE AND PROBABILISTIC ANALYSIS  (leaves 122..191)


#### P03.C01 Amortised Analysis  (leaves 122..153, 32 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Methods (2)** | |
| 122 | `41922db9` | `Row` | `Aggregate method` | `Total cost of n operations is T(n); amortised cost per operation T(n)/n` |
| 123 | `afae1cdf` | `Row` | `Accounting (banker's) method` | `Charge each operation an amortised cost c^; excess credit is stored on objects and pays later expensive steps; credit must never go negative` |
| 124 | `76238120` | `Row` | `Potential method` | `c^_i = c_i + Phi(D_i) - Phi(D_(i-1)) with Phi(D_0)=0 and Phi>=0; sum c_i <= sum c^_i` |
| 125 | `c27aabdd` | `Row` | `Physicist vs banker` | `Potential Phi equals total stored credit; the two methods are equivalent in power` |
| 126 | `d59dee00` | `Row` | `Amortised vs expected` | `Amortised: worst sequence, no randomness; expected: over coin flips; both can combine (randomised amortised)` |
| 127 | `93859e28` | `Row` | `Persistence pitfall` | `Amortised bounds break under persistence (old versions reused repeatedly); fix by lazy evaluation (Okasaki)` |
| | | | **Classic structures** | |
| 128 | `b401913d` | `Row` | `Binary counter increment` | `Amortised 2 bit flips; n increments cost exactly 2n - popcount(n) flips; potential Phi = number of ones` |
| 129 | `1f776ed1` | `Row` | `Binary counter with decrement` | `Increments and decrements mixed cost Theta(log n) each; fix with redundant (signed-digit or skew) representations` |
| 130 | `d47e8d39` | `Row` | `Dynamic array doubling append` | `Amortised 3 writes per append (1 write plus at most 2 copies); copies total < 2n; potential Phi=2*size - capacity` |
| 131 | `c493f9ab` | `Row` | `Growth factor g for dynamic array` | `Amortised copy cost g/(g-1) per append; shrinking at 1/4 full (halve) keeps O(1) amortised, shrinking at 1/2 does not` |
| 132 | `0d0a5e67` | `Row` | `Stack with multipop` | `Amortised O(1) per push, pop, multipop; potential = stack size` |
| 133 | `7cbd7f13` | `Row` | `Queue from two stacks` | `Amortised O(1) enqueue and dequeue; potential = size of input stack` |
| 134 | `dd193202` | `Row` | `Hash table rehashing` | `Table doubling at load factor alpha_max: amortised O(1) insert; resize cost sum 2**i < 2n` |
| 135 | `b48981f6` | `Row` | `Splay tree access` | `Amortised O(log n) per operation; potential Phi = sum log2 (subtree size); total m accesses O(m log n + n log n)` |
| 136 | `dc4c1c0b` | `Row` | `Splay tree theorems (conjectured and proved)` | `Static optimality (cost O(sum f_i log(m/f_i))), static finger, working set theorem proven; dynamic optimality conjecture open` |
| 137 | `a63fb38a` | `Row` | `Union-find with rank and path compression` | `m operations on n elements in O(m alpha(m,n)) (Tarjan 1975); tight by Fredman-Saks cell-probe bound` |
| 138 | `b8b9bb61` | `Row` | `Union-find path halving or splitting` | `Same O(m alpha(m,n)) bound, one pass, no recursion` |
| 139 | `72d45e15` | `Row` | `Fibonacci heap` | `insert, meld, find-min, decrease-key O(1) amortised; delete-min O(log n) amortised; potential Phi = trees + 2 marked nodes` |
| 140 | `e4ae8600` | `Row` | `Fibonacci-heap degree bound` | `A node of degree k has subtree size >= F(k+2) >= phi**k, so max degree D(n) <= floor(log_phi n)` |
| 141 | `9b27e1f9` | `Row` | `Pairing heap` | `Insert and meld O(1); delete-min O(log n) amortised; decrease-key O(2**(2 sqrt(log log n))) amortised (Pettie) and not O(1) (Fredman lower bound Omega(log log n))` |
| 142 | `02758321` | `Row` | `Skew heap` | `Amortised O(log n) for merge, insert, delete-min; potential counts heavy right nodes` |
| 143 | `e6e76c4a` | `Row` | `Binomial heap` | `Worst-case O(log n) insert, merge, delete-min; amortised O(1) insert` |
| 144 | `1c669112` | `Row` | `Leftist heap` | `O(log n) merge with rank defined by shortest path to a null child; right spine length <= log2(n+1)` |
| 145 | `9c9d3d3b` | `Row` | `Red-black tree restructuring` | `Amortised O(1) rotations per insertion or deletion (at most 2 for insert, 3 for delete)` |
| 146 | `a50757b2` | `Row` | `Scapegoat tree` | `Amortised O(log n) update by rebuilding the highest alpha-weight-unbalanced ancestor; alpha in (1/2,1)` |
| 147 | `c1b8c9c8` | `Row` | `Lazy deletion with rebuilding` | `Rebuild when half the entries are tombstones: amortised O(1) overhead per delete` |
| 148 | `3346ffd7` | `Row` | `Global rebuilding` | `Convert amortised bounds into worst-case by building a new copy incrementally (Overmars)` |
| 149 | `b28f67e4` | `Row` | `Move-to-front list` | `Competitive ratio 2 against any static or dynamic offline list-update algorithm (Sleator-Tarjan), total cost <= 2 OPT` |
| 150 | `37ccd34a` | `Row` | `Online paging (LRU, FIFO)` | `k-competitive with k cache slots, optimal among deterministic algorithms (Sleator-Tarjan); randomised marking is 2H_k-competitive, lower bound H_k` |
| 151 | `3df806c2` | `Row` | `k-server conjecture` | `Deterministic competitive ratio k conjectured for every metric space; work-function algorithm is (2k-1)-competitive (Koutsoupias-Papadimitriou)` |
| 152 | `8ca4d164` | `Row` | `Ski rental` | `Deterministic 2-competitive (buy when paid rent = buy price); randomised e/(e-1) = 1.582-competitive optimal` |
| 153 | `5a2b65b8` | `Row` | `Lower bound for deletions` | `Dynamic array without shrinking has memory Omega(max size) after deletions, not O(current size)` |


#### P03.C02 Average-Case Counts with Exact Values  (leaves 154..191, 38 leaves)

| ord | key | kind | expression | Exact or asymptotic value |
|---:|:---|:---|:---|:---|
| | | | **Sorting** | |
| 154 | `b1bc1ce5` | `Row` | `Insertion sort average comparisons` | `(n**2 + 3n)/4 - H_n; verified n=2..7 against all permutations; average inversions n(n-1)/4` |
| 155 | `b9c7bac0` | `Row` | `Insertion sort average moves (swaps)` | `n(n-1)/4 = expected inversions` |
| 156 | `afc4a0d9` | `Row` | `Selection sort comparisons` | `Exactly n(n-1)/2 for all inputs; swaps at most n-1` |
| 157 | `a1b9b7aa` | `Row` | `Bubble sort comparisons (plain)` | `n(n-1)/2 for the fixed double-loop form; with early exit the best case is n-1 and the worst case n(n-1)/2; swaps equal inversions` |
| 158 | `df940c95` | `Row` | `Quicksort with first pivot, average comparisons` | `C_n = 2(n+1)H_n - 4n ~ 2 n ln n = 1.386 n log2 n; verified n=1..7 by full enumeration` |
| 159 | `0a7ad5ff` | `Row` | `Quicksort median-of-3 average` | `(12/7) n ln n = 1.188 n log2 n (Sedgewick)` |
| 160 | `f75c6f59` | `Row` | `Quicksort median-of-(2t+1) average` | `n ln n / (H_(2t+2) - H_(t+1)) -> n log2 n as t grows` |
| 161 | `dd4e48e7` | `Row` | `Quicksort worst case` | `n(n-1)/2 comparisons on sorted input with first or last pivot` |
| 162 | `1186c898` | `Row` | `Quicksort expected swaps (Hoare partition)` | `About (1/3) n ln n exchanges for the classical partition` |
| 163 | `d21e7cdc` | `Row` | `Randomised quicksort tail` | `Running time is O(n log n) with probability at least 1 - n**(-c) for any fixed c (via Chernoff on recursion depth O(log n))` |
| 164 | `d1e11476` | `Row` | `Probability two elements compared` | `Elements of rank i<j compared in randomised quicksort with probability 2/(j-i+1)` |
| 165 | `317131f0` | `Row` | `Merge sort average comparisons` | `n log2 n - 1.2645 n + O(1) average (top-down); worst n log2 n - n + 1 for n=2**k` |
| 166 | `49f2e487` | `Row` | `Binary insertion sort (Average-Case Counts with Exact)` | `Comparisons n log2 n - Theta(n) in every case (about ceil(log2 (i+1)) for the i-th item) but moves Theta(n**2) worst and average` |
| 167 | `1bb0bf3f` | `Row` | `Heap sort comparisons` | `2n log2 n - O(n) worst; bottom-up heap sort n log2 n + O(n) average (Wegener)` |
| 168 | `c667d763` | `Row` | `Heap construction (Floyd)` | `At most 2n comparisons in total (sum over heights of h n/2**(h+1) <= n) and Theta(n) work; repeated insertion costs Theta(n log n) worst case` |
| 169 | `ad893b08` | `Row` | `Random BST expected height` | `2.9882 ln n asymptotically (Reed); expected depth of node ~ 2 ln n = 1.386 log2 n` |
| 170 | `781f1be3` | `Row` | `Random BST average search cost` | `Successful 2(1+1/n) H_n - 3 comparisons; unsuccessful 2 H_(n+1) - 2` |
| 171 | `c4d6639b` | `Row` | `Treap` | `Expected O(log n) operations, expected depth of node k is H_k + H_(n-k+1) - 1` |
| 172 | `115885de` | `Row` | `Skip list` | `Expected O(log n) search, expected space 2n pointers at p=1/2; expected search path length log_(1/p) n/p` |
| | | | **Hashing** | |
| 173 | `b0162eb9` | `Row` | `Chaining expected probes` | `Unsuccessful: 1+alpha; successful: 1+alpha/2 - alpha/(2n) under simple uniform hashing` |
| 174 | `64902c02` | `Row` | `Linear probing expected probes` | `Successful (1/2)(1+1/(1-alpha)); unsuccessful (1/2)(1+1/(1-alpha)**2) (Knuth); needs 5-wise independence for these (Patrascu-Thorup)` |
| 175 | `fdac6fde` | `Row` | `Uniform (ideal double) hashing` | `Unsuccessful 1/(1-alpha); successful (1/alpha) ln(1/(1-alpha))` |
| 176 | `3b37d78e` | `Row` | `Quadratic probing` | `Not the same as ideal; clustering approximately like linear probing at high load` |
| 177 | `ef66986b` | `Row` | `Cuckoo hashing` | `Two tables, lookup 2 probes worst case; insertion expected O(1) while load < 1/2 (d=2); d>=3 hash functions support load up to 0.918 (d=3), 0.977 (d=4)` |
| 178 | `810c573b` | `Row` | `Robin Hood hashing` | `Same average as linear probing, variance of probe length greatly reduced` |
| 179 | `b5348c4a` | `Row` | `Universal hash family` | `Pr[h(x)=h(y)] <= 1/m for x!=y; ((a x + b) mod p) mod m with prime p>=U is universal; 2-universal pairs give chaining expected O(1)` |
| 180 | `41ecdd81` | `Row` | `Perfect hashing (FKS)` | `Two-level scheme, O(n) space, worst-case O(1) lookup; second-level size n_i**2 and expected total space < 2n` |
| 181 | `1fde535c` | `Row` | `Birthday bound` | `Expected collisions in n items over m slots ~ n**2/(2m); first collision after about sqrt(pi m / 2) items` |
| 182 | `c6aaa096` | `Row` | `Load balancing, balls into bins` | `n balls in n bins: max load (1+o(1)) ln n / ln ln n w.h.p.; with d>=2 choices ln ln n / ln d + O(1) (Azar et al.)` |
| 183 | `68c7f0fe` | `Row` | `Coupon collector` | `n ln n + gamma n + 1/2 expected draws to see all n coupons; variance ~ (pi**2/6) n**2` |
| 184 | `2c1238e7` | `Row` | `Occupancy: empty bins` | `n balls into n bins leaves n/e bins empty in expectation` |
| 185 | `61ce9b00` | `Row` | `Random permutation generation` | `Fisher-Yates (Knuth shuffle) uses n-1 random integers, exactly uniform; naive swap-with-any is not uniform (n**n outcomes vs n! not divisible)` |
| 186 | `4742d367` | `Row` | `Reservoir sampling` | `Algorithm R: item i replaces a random reservoir entry with probability k/i; uniform sample of size k in one pass, O(n) time` |
| 187 | `7e29ee83` | `Row` | `Expected maximum of n uniform keys by comparisons` | `Finding the max needs exactly n-1 comparisons; expected number of record updates in a scan is H_n` |
| 188 | `d053b6da` | `Row` | `Expected number of left-to-right maxima` | `H_n ~ ln n + 0.5772` |
| 189 | `4eb1b0a4` | `Row` | `Secretary problem` | `Optimal stopping rule rejects the first n/e items then takes the next best-so-far; success probability -> 1/e` |
| 190 | `0758ce0d` | `Row` | `Linearity of expectation` | `E[sum X_i] = sum E[X_i] without independence; used for quicksort comparisons, hashing collisions, records` |
| 191 | `5f0db26d` | `Row` | `Markov, Chebyshev and Chernoff for algorithms` | `P[X>=a]<=E[X]/a; P[\|X-mu\|>=t]<=var/t**2; multiplicative Chernoff P[X>=(1+d)mu]<=exp(-d**2 mu/(2+d)) for sums of independent 0/1 variables` |


### Part P04 — SORTING, SELECTION AND ORDER STATISTICS  (leaves 192..254)


#### P04.C01 Comparison Sorting Bounds  (leaves 192..208, 17 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Lower bounds** | |
| 192 | `343ed145` | `Row` | `Information-theoretic bound` | `Any comparison sort needs at least ceil(log2 n!) comparisons in the worst case: 0,1,3,5,7,10,13,16,19,22 for n=1..10` |
| 193 | `e9200b3e` | `Row` | `log2 n! asymptotics` | `log2 n! = n log2 n - n log2 e + (1/2) log2 n + O(1) = n log2 n - 1.4427 n + O(log n)` |
| 194 | `54256e99` | `Row` | `Average-case bound` | `Average comparisons >= log2 n! - O(1) since sum of leaf depths >= n! log2 n! (Kraft); expected also Omega(n log n) for randomised algorithms` |
| 195 | `50274f3e` | `Row` | `Minimum known comparisons S(n)` | `S(n)=ceil(log2 n!) for n<=11, n=20, 21; S(12)=30 (Wells), S(13)=34, S(14)=38, S(15)=42, S(16)=46 versus ceil(log2 n!) 29,33,37,41,45` |
| 196 | `d28e225f` | `Row` | `Ford-Johnson merge insertion` | `Uses sum_(k=1..n) ceil(log2(3k/4)) comparisons; optimal for n<=11; not optimal for n=47 (Manacher, Schulte Monroe)` |
| 197 | `8ab6dfd3` | `Row` | `Merge two sorted lists` | `m+n-1 comparisons worst case, optimal for m=n (adversary); Hwang-Lin uses about m log2(n/m) when m<<n` |
| 198 | `f2531f7b` | `Row` | `Merging lower bound` | `ceil(log2 C(m+n,n)) information-theoretic; exact M(m,n)=m+n-1 for \|m-n\|<=1` |
| 199 | `130aa317` | `Row` | `Sorting networks, depth and size` | `Optimal size known for n<=12 (n=1..12: 0,1,3,5,9,12,16,19,25,29,35,39); optimal depth for n<=17 (n=1..17: 0,1,3,3,5,5,6,6,7,7,8,8,9,9,9,9,10)` |
| 200 | `7bc3d22d` | `Row` | `Sorting network 0-1 principle` | `A comparator network sorts all inputs iff it sorts all 2**n binary inputs` |
| 201 | `f0e2d040` | `Row` | `AKS network` | `O(log n) depth and O(n log n) comparators; large constant makes Batcher bitonic or odd-even merge sort (depth Theta(log**2 n)) preferred in practice` |
| 202 | `7d5f08c4` | `Row` | `Batcher odd-even merge sort` | `Depth log n (log n + 1)/2 and about n log**2 n / 4 comparators for n=2**k` |
| 203 | `d6f9b316` | `Row` | `Bitonic sorter` | `Depth log n (log n + 1)/2, comparators (n/4) log n (log n + 1)` |
| 204 | `36e8fce0` | `Row` | `Zero-one principle for sorting by exchanges` | `Used to prove correctness of shear sort, Shellsort gap sequences, mesh sorts` |
| 205 | `f2b021c7` | `Row` | `Decision tree depth for problems` | `Maximum of n elements needs n-1 comparisons; second largest needs n + ceil(log2 n) - 2 (tournament, Kislitsyn); max and min together ceil(3n/2) - 2` |
| 206 | `13910246` | `Row` | `Selecting median lower bound` | `At least (2+eps) n comparisons (Dor-Zwick 2.01n); upper bound 2.95 n (Dor-Zwick); expected 1.5n + o(n) by Floyd-Rivest randomised select` |
| 207 | `252e7313` | `Row` | `k-th smallest lower bound` | `Blum-Floyd-Pratt-Rivest-Tarjan: at least (1+...) n comparisons; median-of-medians selection uses at most about 5.43 n comparisons (n/5 groups, T(n)<=T(n/5)+T(7n/10)+O(n))` |
| 208 | `83881725` | `Row` | `Sorting n numbers in the word RAM` | `O(n sqrt(log log n)) expected (Han-Thorup), O(n log log n) deterministic (Han); O(n) conjecture for w=Theta(log n) open` |


#### P04.C02 Named Sorting Algorithms  (leaves 209..243, 35 leaves)

| ord | key | kind | expression | Complexity and properties |
|---:|:---|:---|:---|:---|
| | | | **Quadratic sorts** | |
| 209 | `da9d0d7e` | `Row` | `Insertion sort` | `Worst n(n-1)/2 comparisons, best n-1, average (n**2+3n)/4 - H_n; stable, in-place, adaptive: O(n+inv)` |
| 210 | `0187cd21` | `Row` | `Selection sort` | `n(n-1)/2 comparisons always, at most n-1 swaps; not stable in array form; in-place` |
| 211 | `1a862787` | `Row` | `Bubble sort` | `O(n**2); stable; cocktail-shaker variant same order` |
| 212 | `b0505ffd` | `Row` | `Gnome sort and odd-even transposition sort` | `Theta(n**2); odd-even transposition on a linear array sorts in n rounds` |
| 213 | `06efda0d` | `Row` | `Shellsort` | `Gap sequences: Shell n/2**k O(n**2); Hibbard 2**k-1 gives Theta(n**1.5); Pratt 2**p 3**q gives Theta(n log**2 n); Sedgewick sequences O(n**(4/3)); Ciura gaps empirical; lower bound Omega(n log**2 n / (log log n)**2) (Poonen)` |
| 214 | `88dfecb0` | `Row` | `Comb sort` | `Gap shrink factor about 1.3; heuristic, average good, worst O(n**2)` |
| | | | **Linearithmic sorts** | |
| 215 | `f703828f` | `Row` | `Merge sort` | `Theta(n log n) all cases; worst-case comparisons n ceil(log2 n) - 2**ceil(log2 n) + 1; stable; O(n) extra space for arrays` |
| 216 | `bcedfcac` | `Row` | `In-place merge (Kronrod, Huang-Langston)` | `O(n) time, O(1) extra space; stable block merge sort (Wikisort, Grailsort) at O(n log n)` |
| 217 | `266f99e5` | `Row` | `Timsort` | `Detects natural runs, minrun 32-64, galloping merges; O(n) on sorted input, O(n log n) worst, O(n + n log r) for r runs; stable` |
| 218 | `00bac4c6` | `Row` | `Powersort` | `Merge policy with near-optimal run merging (Munro-Wild), adopted by CPython 3.11` |
| 219 | `eb17293c` | `Row` | `Quicksort (Hoare)` | `Average 2n ln n, worst n**2 with bad pivots; in-place with O(log n) stack when recursing into the smaller part first` |
| 220 | `13f25c5d` | `Row` | `Introsort` | `Quicksort with depth limit 2 log2 n then heapsort fallback: O(n log n) worst, used by C++ std::sort in common libraries` |
| 221 | `283bd1ae` | `Row` | `Pattern-defeating quicksort (pdqsort)` | `Introsort with pattern detection and branchless partitioning; O(n) on many patterns; used in Rust and Go` |
| 222 | `c8f26a8d` | `Row` | `Dual-pivot quicksort` | `Yaroslavskiy: average 1.9 n ln n comparisons vs 2 n ln n, but more swaps; Java Arrays.sort for primitives` |
| 223 | `1451b6bf` | `Row` | `Three-way (Dutch flag) quicksort` | `O(n H) with H the entropy of key multiplicities; handles many duplicates in O(n) when constant distinct keys` |
| 224 | `ac3e3497` | `Row` | `Heap sort` | `Worst 2n log2 n comparisons, in place, not stable; bottom-up variant about n log2 n + O(n) average; poor cache behaviour` |
| 225 | `4cfc9dc7` | `Row` | `Smoothsort` | `Leonardo-number heaps, O(n) on sorted input, O(n log n) worst, in-place` |
| 226 | `c6b0da61` | `Row` | `Tree sort` | `Insertion into balanced BST then in-order walk: O(n log n); adaptive variants (Cartesian tree sort) O(n log k) for k-local disorder` |
| 227 | `72bf388c` | `Row` | `Library sort` | `Gapped insertion sort expected O(n log n)` |
| 228 | `67275c69` | `Row` | `Strand and patience sort` | `Patience sort piles = length of longest increasing subsequence, O(n log n)` |
| | | | **Non-comparison sorts** | |
| 229 | `095b8780` | `Row` | `Counting sort` | `Theta(n+k) time and space for keys in 0..k-1; stable; basis of radix sort` |
| 230 | `4cc8c15c` | `Row` | `Radix sort LSD` | `Theta(d (n+b)) for d digits base b; stable passes required; with b=n and d=log_n U gives O(n log_n U)` |
| 231 | `b0653467` | `Row` | `Radix sort MSD` | `Recursion on digits, early termination, O(n + total distinguishing prefix length); American-flag in place` |
| 232 | `df1ea0bf` | `Row` | `Bucket sort` | `Expected Theta(n) for uniform keys in [0,1) with n buckets (E sum n_i**2 < 2n)` |
| 233 | `8fcfb269` | `Row` | `Flash sort and spreadsort` | `Distribution based, expected O(n) for smooth inputs, hybrid fallback to comparison sort` |
| 234 | `13eab945` | `Row` | `Ska-sort and IPS4o` | `In-place radix and samplesort variants that reach memory-bandwidth bound speed; IPS4o is parallel in-place super-scalar samplesort` |
| 235 | `57b8f68f` | `Row` | `Samplesort` | `Oversample splitters (a=O(log n) per splitter) to get buckets within factor 2 of equal w.h.p.; basis of distributed sort (sample sort)` |
| 236 | `ffbe882f` | `Row` | `Sorting by bitonic network on GPU` | `Radix sort on GPUs (onesweep) reaches several Gkeys/s; bitonic only for small tiles` |
| 237 | `c254a0f0` | `Row` | `Pigeonhole sort and gravity sort` | `Theta(n+R) with range R` |
| 238 | `f48f2de8` | `Row` | `Bogosort` | `Expected n! shuffles to sort; Theta(n n!) expected comparisons; illustrates the factorial scale` |
| 239 | `30152e34` | `Row` | `Stability and in-place` | `Stable: merge, insertion, counting, Timsort; unstable: heap, quick, selection (array); a stable sort can be obtained from any by tagging with index at cost log n bits` |
| 240 | `30eb02f2` | `Row` | `Adaptive measures of presortedness` | `Inv, Runs, Rem, Osc, Enc; sorting in O(n log(Inv/n)) comparisons (Estivill-Castro and Wood survey); Timsort and natural merge sort are Runs-optimal` |
| 241 | `6001bb72` | `Row` | `External merge sort` | `Run formation then (M/B - 1)-way merge: Theta((N/B) log_(M/B) (N/B)) I/Os; replacement selection gives runs of about 2M` |
| 242 | `877ae112` | `Row` | `Sorting permutations by reversals` | `Pancake sorting needs at most (18/11) n + O(1) flips (Chitturi et al.), at least 15n/14` |
| 243 | `328226be` | `Row` | `Stack and queue sortable permutations` | `Permutations sortable by one stack avoid pattern 231 and number the Catalan number C_n; two stacks in series have no finite basis` |


#### P04.C03 Selection and Order Statistics  (leaves 244..254, 11 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Selection algorithms** | |
| 244 | `c8616284` | `Row` | `Quickselect` | `Expected 2n + 2k ln(n/k) + 2(n-k) ln(n/(n-k)) comparisons for rank k; at most 3.386 n expected for the median; worst case Theta(n**2)` |
| 245 | `d3f525bb` | `Row` | `Floyd-Rivest select` | `Expected n + min(k,n-k) + o(n) comparisons; samples about n**(2/3) elements to choose two close pivots` |
| 246 | `ffd0c6b2` | `Row` | `Median of medians (BFPRT)` | `Worst-case O(n) with groups of 5 (groups of 3 gives T(n)<=T(n/3)+T(2n/3)+O(n)=O(n log n), groups of 7 also linear); constant about 5.4 n` |
| 247 | `c17e0a7f` | `Row` | `Schonhage-Paterson-Pippenger` | `Median in at most 3n + o(n) comparisons; Dor-Zwick improve to 2.95 n` |
| 248 | `6a7ffbdb` | `Row` | `Heap-based k smallest` | `O(n + k log n) by heapify then k extractions; or O(n log k) with bounded max-heap` |
| 249 | `63d2da40` | `Row` | `Selecting k largest in sorted-matrix` | `Frederickson-Johnson O(m) for m x n sorted matrix, rows and columns sorted` |
| 250 | `89df41ef` | `Row` | `Tournament selection of second best` | `n + ceil(log2 n) - 2 comparisons, optimal` |
| 251 | `2d21cea6` | `Row` | `Top-k of streams` | `Space-saving, Misra-Gries: k counters find all items with frequency > n/(k+1); error <= n/(k+1)` |
| 252 | `87aaef3e` | `Row` | `Median maintenance` | `Two heaps, O(log n) per insertion; order-statistic tree O(log n) for rank queries` |
| 253 | `c18685f1` | `Row` | `Approximate quantiles` | `Greenwald-Khanna eps-approximate quantile summary in O((1/eps) log(eps n)) words; KLL sketch O((1/eps) log log(1/delta)) words, optimal` |
| 254 | `39e2807e` | `Row` | `Streaming median lower bound` | `Selecting exact median in p passes needs Omega(n**(1/p)) memory (Munro-Paterson)` |


### Part P05 — SEARCHING AND DATA STRUCTURES  (leaves 255..348)


#### P05.C01 Searching Algorithms  (leaves 255..275, 21 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Search in sorted data** | |
| 255 | `70687bdc` | `Row` | `Linear search` | `n comparisons worst, (n+1)/2 average for successful uniform target; sentinel version saves one test per step` |
| 256 | `e0734d5f` | `Row` | `Binary search worst case` | `floor(log2 n) + 1 three-way comparisons for successful or unsuccessful search; exactly this for n=2**k-1 successful` |
| 257 | `d7a6a77e` | `Row` | `Binary search average (successful)` | `About log2 n - 1 comparisons for n=2**k-1: (n+1)/n log2(n+1) - 1` |
| 258 | `12cf6acb` | `Row` | `Binary search lower bound` | `ceil(log2(n+1)) comparisons in the decision-tree model, so binary search is optimal` |
| 259 | `9c1ce7db` | `Row` | `Fibonacci search` | `Uses Fibonacci splits, additions only, about 1.44 log2 n comparisons worst case (log_phi n)` |
| 260 | `849a81d1` | `Row` | `Interpolation search` | `Expected O(log log n) probes for keys drawn uniformly at random, worst case Theta(n)` |
| 261 | `d098f518` | `Row` | `Exponential (galloping) search` | `O(log i) comparisons when target at position i; used in Timsort and set intersection` |
| 262 | `95acdaee` | `Row` | `Ternary search on unimodal function` | `About log_(3/2) n evaluations; golden-section search needs one evaluation per step with ratio 0.618` |
| 263 | `55623306` | `Row` | `Search in sorted matrix (staircase)` | `O(m+n) comparisons for m x n matrix with rows and columns sorted; lower bound Omega(m+n) (Saxe)` |
| 264 | `a3568660` | `Row` | `Searching with errors (Ulam game)` | `With e lies among q answers, need roughly q so that sum_(i<=e) C(q,i) >= n/2**(q-e); Berlekamp volume bound` |
| 265 | `8b753969` | `Row` | `Searching in unbounded array` | `2 log2 i probes by doubling then binary search; optimal within factor 2` |
| 266 | `a1722277` | `Row` | `Hash lookup` | `Expected O(1) for universal hashing at bounded load; worst case O(n) for naive chaining` |
| 267 | `32c0449e` | `Row` | `Bloom filter` | `m bits, k hash functions, false-positive rate (1-e**(-kn/m))**k, optimal k=(m/n) ln 2 giving 0.6185**(m/n); 1.44 log2(1/eps) bits per item vs lower bound log2(1/eps)` |
| 268 | `13d938da` | `Row` | `Cuckoo and xor filters` | `Cuckoo filter about log2(1/eps)+3 bits per item; xor filter 1.23 log2(1/eps) bits, static; ribbon and binary-fuse filters near 1.08 log2(1/eps)` |
| 269 | `5159d391` | `Row` | `Counting Bloom filter` | `4-bit counters support deletion at 4x space` |
| 270 | `5ff3fc22` | `Row` | `Quotient filter` | `Compact hash with metadata bits, cache-friendly, supports merge and resize` |
| 271 | `848dd871` | `Row` | `Count-Min sketch` | `Width ceil(e/eps), depth ceil(ln(1/delta)); estimate overcounts by at most eps \|\|f\|\|_1 with probability 1-delta; point query O(ln(1/delta))` |
| 272 | `985af210` | `Row` | `Count sketch` | `Median over d = O(log(1/delta)) rows of signed bucket sums; error eps \|\|f_tail\|\|_2 with width O(1/eps**2); unbiased, linear, supports deletions` |
| 273 | `f5f18351` | `Row` | `HyperLogLog` | `m registers, relative standard error 1.04/sqrt(m), memory 6 bits x m (5 in compact forms); cardinality of billions in kilobytes` |
| 274 | `4dd4e8cb` | `Row` | `Locality-sensitive hashing` | `(c,r)-near neighbour in O(n**rho) query time and O(n**(1+rho)) space with rho = ln(1/p1)/ln(1/p2); for l1 rho=1/c, for l2 rho=1/c**2 (Indyk-Motwani, Andoni-Indyk); optimal data-dependent rho = 1/(2c**2-1)` |
| 275 | `65218771` | `Row` | `Minwise hashing` | `Pr[min h(A) = min h(B)] = Jaccard similarity J(A,B); k permutations give std error sqrt(J(1-J)/k)` |


#### P05.C02 Binary Search Trees and Balanced Trees  (leaves 276..314, 39 leaves)

| ord | key | kind | expression | Complexity and properties |
|---:|:---|:---|:---|:---|
| | | | **Search trees** | |
| 276 | `f4b6c8a9` | `Row` | `BST unbalanced` | `Search, insert, delete O(h), h from log2 n to n; random insertion order gives expected depth about 1.386 log2 n` |
| 277 | `baa2c72a` | `Row` | `AVL tree` | `Height <= 1.4405 log2(n+2) - 0.3277; insert at most 1 rotation (single or double), delete O(log n) rotations; worst-case O(log n)` |
| 278 | `4311d82f` | `Row` | `AVL minimum nodes` | `N(h)=N(h-1)+N(h-2)+1 with N(0)=0,N(1)=1 so N(h)=F(h+2)-1` |
| 279 | `9683f726` | `Row` | `Red-black tree` | `Height <= 2 log2(n+1); at most 2 rotations on insert and 3 on delete; amortised O(1) restructuring` |
| 280 | `1362a8ee` | `Row` | `Left-leaning red-black tree` | `Sedgewick simplification, same bounds, 2-3 tree encoding` |
| 281 | `1c5d3dc5` | `Row` | `2-3 tree and 2-3-4 tree` | `All leaves same depth, height between log4 n and log2 n; B-tree of minimum degree 2 and 3` |
| 282 | `b4aaa30f` | `Row` | `B-tree order m` | `Height <= log_(ceil(m/2)) ((n+1)/2) + 1; search, insert, delete O(log n) with O(log_B n) I/Os for block-size B; node fill >= ceil(m/2)-1 keys except root` |
| 283 | `afa8b2c6` | `Row` | `B+ tree` | `Keys in leaves linked for range scans: O(log_B n + k/B) I/Os for k outputs; internal nodes store separators only; standard in databases` |
| 284 | `464f6fee` | `Row` | `B-epsilon tree` | `Buffered B-tree with insert O((log_B N)/(eps B**(1-eps))) amortised I/Os and query O((log_B N)/eps); eps=1/2 gives write optimisation` |
| 285 | `a0ec6843` | `Row` | `LSM tree` | `Writes buffered in levels with size ratio T; amortised write O((T/B) log_T (N/M)) leveled I/Os, read O(log_T (N/M)) runs with Bloom filters` |
| 286 | `4ae6839d` | `Row` | `Weight-balanced tree (BB[alpha])` | `Rebalance when weight ratio outside [alpha, 1-alpha]; valid range alpha in (2/11, 1 - 1/sqrt 2]; O(log n) updates` |
| 287 | `60ebb5d6` | `Row` | `Treap (Binary Search Trees and Balanc)` | `Priority-random BST; expected O(log n) height; split and join in O(log n) expected; supports union in O(m log(n/m))` |
| 288 | `03b49f5c` | `Row` | `Splay tree` | `No balance info; amortised O(log n) per access; self-adjusting; dynamic optimality conjecture; sequential access theorem O(n)` |
| 289 | `30469ac3` | `Row` | `Scapegoat tree (Binary Search Trees and Balanc)` | `Height <= log_(1/alpha) n + 1, amortised O(log n) update, worst-case O(n) rebuild` |
| 290 | `816968d7` | `Row` | `Skip list (Binary Search Trees and Balanc)` | `Randomised, expected O(log n) search, insertion, deletion; expected space n/(1-p) pointers; deterministic variants exist` |
| 291 | `051b0cc5` | `Row` | `Finger tree and rope` | `Finger tree: O(log min(i,n-i)) split and concatenate, O(1) amortised ends; rope: O(log n) concatenation and index for strings` |
| 292 | `f109a098` | `Row` | `Order-statistic tree` | `Augment with subtree size: rank and select in O(log n)` |
| 293 | `92fe3c00` | `Row` | `Interval tree` | `Augment with max endpoint: stabbing queries O(log n + k), insert and delete O(log n); static centered interval tree O(n) space` |
| 294 | `87b0c52a` | `Row` | `Segment tree` | `O(n) space for n elementary intervals; range query and point or lazy range update O(log n); persistent version O(log n) per update new nodes` |
| 295 | `9d43750a` | `Row` | `Fenwick tree (BIT)` | `Prefix sums and point update O(log n) with n words; range update point query by difference array; build in O(n)` |
| 296 | `42be285f` | `Row` | `Sparse table` | `Idempotent range queries (min, gcd) in O(1) after O(n log n) preprocessing; disjoint sparse table handles any associative operation in O(1)` |
| 297 | `5020a29a` | `Row` | `Range minimum query` | `O(n) preprocessing O(1) query (Bender and Farach-Colton via Cartesian tree and LCA); 2n+o(n) bits succinct (Fischer-Heun)` |
| 298 | `a0769d87` | `Row` | `Lowest common ancestor` | `Euler tour plus RMQ: O(n) preprocess, O(1) query; Schieber-Vishkin; binary lifting O(n log n) and O(log n) query` |
| 299 | `3de04664` | `Row` | `van Emde Boas tree` | `Predecessor, insert, delete in O(log log U) with O(U) space (O(n) with hashing); T(U)=T(sqrt U)+O(1)` |
| 300 | `f57a3685` | `Row` | `x-fast trie and y-fast trie` | `x-fast: O(log log U) predecessor, O(n log U) space; y-fast: O(n) space, amortised O(log log U) updates` |
| 301 | `9b4f1e8d` | `Row` | `Fusion tree` | `Predecessor in O(log_w n) for word size w; combined with vEB gives O(min(log log U, log_w n)) and sqrt(log n/log log n) bound` |
| 302 | `e5072901` | `Row` | `Predecessor lower bound` | `Patrascu-Thorup (2006): static predecessor time is tight up to constants as a minimum of four expressions in n, word size w and space; fusion trees and van Emde Boas are optimal in their regimes` |
| 303 | `fdc09481` | `Row` | `Trie` | `Search in O(m) for key length m; space O(total key length alphabet); compressed (Patricia, radix) trie O(n) nodes` |
| 304 | `f1c88f12` | `Row` | `Burst trie, HAT-trie, ART` | `Cache-conscious tries; adaptive radix tree uses node sizes 4, 16, 48, 256` |
| 305 | `cd92b00c` | `Row` | `Ternary search tree` | `Search in O(m + log n) average; space-efficient string dictionary` |
| 306 | `39ee4d2f` | `Row` | `k-d tree` | `Build O(n log n); orthogonal range search O(n**(1-1/d) + k) worst case for d dimensions; nearest neighbour expected O(log n) in low dimension, degrades with dimension` |
| 307 | `6850a66e` | `Row` | `Range tree` | `O(n log**(d-1) n) space, query O(log**d n + k); fractional cascading reduces to O(log**(d-1) n + k)` |
| 308 | `028723a5` | `Row` | `Quadtree and octree` | `Depth log(spread); compressed quadtree O(n) size, supports approximate nearest neighbour in O(log n)` |
| 309 | `db624369` | `Row` | `R-tree and R* tree` | `Overlapping bounding boxes for rectangle data; query cost unbounded worst case, practical; priority R-tree achieves optimal O(sqrt(n/B) + k/B)` |
| 310 | `3db80193` | `Row` | `BVH and cover tree` | `BVH for ray tracing, cover tree gives O(c**12 log n) nearest-neighbour with expansion constant c (Beygelzimer et al.)` |
| 311 | `4147e487` | `Row` | `Ball tree and VP tree` | `Metric trees for nearest neighbour; performance governed by intrinsic dimension` |
| 312 | `0e399563` | `Row` | `Merkle tree` | `Authenticated structure, O(log n) proof size, update O(log n) hashes` |
| 313 | `81ff3ea2` | `Row` | `Persistent structures` | `Fat node and path copying give O(1) amortised space per update (O(log n) for trees by path copying); full persistence by node splitting (Driscoll et al.) O(1) amortised` |
| 314 | `04fcd3bb` | `Row` | `Fractional cascading` | `k lists of total size n searched in O(log n + k) instead of O(k log n)` |


#### P05.C03 Heaps, Queues and Disjoint Sets  (leaves 315..348, 34 leaves)

| ord | key | kind | expression | Complexity table |
|---:|:---|:---|:---|:---|
| | | | **Priority queues** | |
| 315 | `7a53043a` | `Row` | `Binary heap` | `Insert O(log n) worst (O(1) average), find-min O(1), delete-min O(log n), build O(n), decrease-key O(log n)` |
| 316 | `af14b256` | `Row` | `d-ary heap` | `Insert O(log_d n), delete-min O(d log_d n); optimum d = 2 + m/n for Dijkstra with m edges and n vertices giving O(m log_(2+m/n) n)` |
| 317 | `2c6d6563` | `Row` | `Binomial queue` | `Insert, meld, delete-min O(log n) worst; amortised O(1) insert` |
| 318 | `32157b50` | `Row` | `Fibonacci heap (Heaps, Queues and Disjoint Set)` | `O(1) amortised insert, meld, decrease-key; O(log n) amortised delete-min; Dijkstra in O(m + n log n)` |
| 319 | `a7120cee` | `Row` | `Strict Fibonacci heap` | `Same bounds worst-case (Brodal-Lagogiannis-Tarjan 2012)` |
| 320 | `f86755b2` | `Row` | `Brodal queue` | `Worst-case O(1) insert, meld, find-min, decrease-key, O(log n) delete-min (optimal)` |
| 321 | `9b26b9b0` | `Row` | `Rank-pairing heap` | `Haeupler-Sen-Tarjan, Fibonacci-heap bounds with simpler structure` |
| 322 | `be01a1a3` | `Row` | `Radix heap` | `Monotone priority queue for integer keys up to C: O(log C) amortised extract-min, O(1) amortised insert; Dijkstra O(m + n log C)` |
| 323 | `816b2857` | `Row` | `Bucket queue (Dial)` | `Dijkstra with integer weights <= C in O(m + nC)` |
| 324 | `123d7513` | `Row` | `Van Emde Boas priority queue` | `Insert, delete-min O(log log U)` |
| 325 | `a74895c4` | `Row` | `Thorup integer priority queue` | `Dijkstra in O(m + n log log n) (randomised sorting based), undirected SSSP in O(m) (Thorup 1999)` |
| 326 | `d36dcd8f` | `Row` | `Soft heap` | `Corrupts eps fraction of keys, amortised O(log(1/eps)) per operation; basis of Chazelle's MST in O(m alpha(m,n))` |
| 327 | `7ad24a70` | `Row` | `Interval heap and min-max heap` | `Double-ended priority queues in O(log n)` |
| 328 | `8f37fd91` | `Row` | `Monotone priority queue` | `Extracted keys non-decreasing; allows radix heaps and buckets` |
| | | | **Disjoint set union** | |
| 329 | `20edb4fe` | `Row` | `Union by rank alone` | `O(log n) per find, tree height <= log2 n` |
| 330 | `61f3f4a7` | `Row` | `Path compression alone` | `O(log n) amortised per operation; O(m log_(1+m/n) n) for m operations` |
| 331 | `33c0b72e` | `Row` | `Union by rank with path compression` | `O(alpha(n)) amortised, tight (Tarjan 1975, Tarjan and van Leeuwen 1984)` |
| 332 | `2419cdeb` | `Row` | `Offline LCA (Tarjan)` | `Union-find in a DFS, O((n+q) alpha) for q queries` |
| 333 | `021f6519` | `Row` | `Persistent union-find` | `O(log n) per operation via persistent arrays` |
| 334 | `ec87a4cd` | `Row` | `Dynamic connectivity` | `Holm-de Lichtenberg-Thorup O(log**2 n) amortised update, O(log n / log log n) query; lower bound Omega(log n) (Patrascu-Demaine); worst-case O(n**o(1)) (Chuzhoy et al.)` |
| 335 | `dc8d59d4` | `Row` | `Link-cut tree` | `O(log n) amortised path queries, link, cut on forests (Sleator-Tarjan); via splay trees on preferred paths` |
| 336 | `bca4e55c` | `Row` | `Euler tour tree` | `O(log n) dynamic forest connectivity and subtree aggregates using balanced BST over Euler tour` |
| 337 | `6fcfac2c` | `Row` | `Top tree` | `O(log n) per operation, generalises path and subtree queries` |
| 338 | `aaa23d0e` | `Row` | `Dynamic MST (fully dynamic)` | `O(log**4 n) amortised (Holm et al.); polylog worst-case via Wulff-Nilsen` |
| 339 | `c90be5e6` | `Row` | `Dynamic transitive closure` | `Update O(n**2) amortised (King-Sagert), query O(1); conditional lower bounds from OMv` |
| 340 | `8ad99891` | `Row` | `OMv conjecture` | `Online Boolean matrix-vector product needs n**(3-o(1)) total time for n rounds; yields lower bounds for many dynamic problems (Henzinger et al.)` |
| | | | **Other** | |
| 341 | `49bd5d27` | `Row` | `Stack and queue` | `Push, pop, enqueue, dequeue O(1) each; circular buffer or linked list; deque O(1) at both ends` |
| 342 | `55341101` | `Row` | `Linked lists` | `Insert after node O(1), search O(n); XOR list and unrolled list trade space and cache; skip list improves search` |
| 343 | `acc0612c` | `Row` | `Dynamic arrays` | `Index O(1), append amortised O(1), insert middle O(n); sqrt-decomposition arrays give O(sqrt n) insert with O(1) index` |
| 344 | `24618265` | `Row` | `Hash table summary` | `Expected O(1) insert, delete, lookup; worst case O(n) unless perfect or cuckoo hashing; deterministic worst-case dictionaries O(log log n) via predecessor structures` |
| 345 | `22c92f85` | `Row` | `Succinct data structures` | `Rank and select on n-bit vectors in o(n) extra bits with O(1) time (Jacobson, Clark, Munro); balanced parentheses tree in 2n+o(n) bits; wavelet tree O(log sigma) access, rank, select` |
| 346 | `f7aed693` | `Row` | `Compressed suffix array and FM-index` | `Nearly nH_k(T) bits, locate O(log**eps n) per occurrence, count O(m) with backward search` |
| 347 | `d82a8d2d` | `Row` | `Cartesian tree` | `Build from array in O(n) with a stack; supports RMQ via LCA` |
| 348 | `7c9ca2e3` | `Row` | `Union-find lower bound` | `Fredman and Saks: Omega(alpha(n)) amortised in the cell-probe model` |


### Part P06 — GRAPH AND NETWORK ALGORITHMS  (leaves 349..428)


#### P06.C01 Graph Traversal and Shortest Paths (graph-theoretic definitions are in graph-theory)  (leaves 349..375, 27 leaves)

| ord | key | kind | expression | Complexity and conditions |
|---:|:---|:---|:---|:---|
| | | | **Traversal** | |
| 349 | `d27294fa` | `Row` | `BFS and DFS` | `O(V+E) with adjacency lists, O(V**2) with matrix; BFS gives shortest hop distance; DFS gives edge classification, finish times` |
| 350 | `0eea87ec` | `Row` | `Topological sort` | `O(V+E) by DFS finish order or Kahn's algorithm; exists iff acyclic` |
| 351 | `abac4118` | `Row` | `Strongly connected components` | `Tarjan (low-link) and Kosaraju (two DFS) in O(V+E); Gabow path-based variant` |
| 352 | `2864d605` | `Row` | `Biconnected components, bridges, articulation points` | `O(V+E) by DFS low-link (Hopcroft-Tarjan)` |
| 353 | `f39a955c` | `Row` | `2-SAT` | `O(V+E) via implication-graph SCC; satisfiable iff no x and not-x in the same component` |
| 354 | `8fb1891d` | `Row` | `Euler circuit` | `Hierholzer O(E); exists iff all degrees even and edges connected (undirected)` |
| 355 | `e6166ed0` | `Row` | `Bipartiteness test` | `O(V+E) by BFS 2-colouring; odd cycle certificate` |
| | | | **Single-source shortest paths** | |
| 356 | `8a70e8fc` | `Row` | `Dijkstra with binary heap` | `O((V+E) log V); nonnegative weights required; failure with negative edges` |
| 357 | `0e78982f` | `Row` | `Dijkstra with Fibonacci heap` | `O(E + V log V)` |
| 358 | `f324efd9` | `Row` | `Dijkstra for integer weights` | `Word-RAM: O(E + V log log V) via integer priority queues (Thorup); Dial buckets O(E + VC) for weights <= C` |
| 359 | `10ead176` | `Row` | `Bellman-Ford` | `O(VE); detects negative cycles reachable from source; V-1 rounds suffice; Yen and queue-based (SPFA) improve practice but keep O(VE) worst case` |
| 360 | `ae033a9c` | `Row` | `Negative weights: Goldberg-Radzik, BFCT` | `Practical O(VE) worst-case heuristics; Bernstein-Nanongkai-Wulff-Nilsen O(E log**8 V log W) (2022) near-linear` |
| 361 | `49fef6af` | `Row` | `DAG shortest paths` | `O(V+E) in topological order; also longest path in DAG` |
| 362 | `ed6d174e` | `Row` | `0-1 BFS` | `O(V+E) with deque for weights in {0,1}` |
| 363 | `84d5ac12` | `Row` | `A*` | `Optimal with admissible heuristic (consistent heuristic avoids reopening); exponential in solution depth worst case; IDA* uses O(d) memory` |
| 364 | `fd67019c` | `Row` | `Bidirectional search` | `Two frontiers each to depth d/2, reduces b**d to 2 b**(d/2)` |
| 365 | `3930c686` | `Row` | `Contraction hierarchies, hub labels` | `Road networks: preprocess minutes, queries microseconds; labels size about 100 per vertex` |
| 366 | `723238ce` | `Row` | `Delta-stepping` | `Parallel SSSP with bucket width delta; average work O(n + m + d_max L) for random weights` |
| | | | **All-pairs shortest paths** | |
| 367 | `c614e7d0` | `Row` | `Floyd-Warshall` | `Theta(V**3); handles negative edges without negative cycles; d_ij**(k)=min(d_ij**(k-1), d_ik**(k-1)+d_kj**(k-1)); negative cycle iff some d_ii<0` |
| 368 | `c901afa7` | `Row` | `Johnson's algorithm` | `O(VE + V**2 log V): Bellman-Ford reweighting w'(u,v)=w+h(u)-h(v) then V Dijkstras` |
| 369 | `ad26e898` | `Row` | `Seidel's algorithm` | `Unweighted undirected APSP in O(V**omega log V) with matrix multiplication` |
| 370 | `05c23a5e` | `Row` | `Zwick and Williams` | `APSP for general weights in O(n**3 / 2**Omega(sqrt(log n))) (Williams 2014)` |
| 371 | `f6ef8441` | `Row` | `APSP hypothesis` | `No O(n**(3-eps)) algorithm for real-weighted APSP; equivalent to min-plus product, negative triangle, replacement paths` |
| 372 | `74cadb8e` | `Row` | `Min-plus matrix product` | `O(n**3 / 2**(Omega(sqrt(log n)))) general; O~(n**((3+omega)/2)) for bounded weights (Zwick)` |
| 373 | `3c536533` | `Row` | `Transitive closure` | `O(V*E) by BFS or O(V**omega) via Boolean matrix multiplication; Warshall O(V**3)` |
| 374 | `c7df1f6d` | `Row` | `Diameter approximation` | `Roditty-Vassilevska Williams: 3/2-approximation in O~(m sqrt n); no 3/2 - eps in O(m**(2-eps)) under SETH` |
| 375 | `79efa1c7` | `Row` | `Shortest paths in planar graphs` | `O(n) SSSP (Henzinger et al. 1997); distance oracles O(n log n) space, O(log n) query for exact planar` |


#### P06.C02 Minimum Spanning Trees, Matching and Flows  (leaves 376..406, 31 leaves)

| ord | key | kind | expression | Complexity and conditions |
|---:|:---|:---|:---|:---|
| | | | **Minimum spanning tree** | |
| 376 | `a8ecfc30` | `Row` | `Kruskal` | `O(E log E) = O(E log V), sort plus union-find; O(E alpha) after sorting` |
| 377 | `50e8ea8b` | `Row` | `Prim with heap` | `O(E log V) binary; O(E + V log V) Fibonacci; O(V**2) dense array` |
| 378 | `6f18c337` | `Row` | `Boruvka` | `O(E log V), at least halves components per round; parallel friendly` |
| 379 | `f136e3b8` | `Row` | `Karger-Klein-Tarjan` | `Expected O(E) randomised MST using sampling and verification` |
| 380 | `73657d27` | `Row` | `Chazelle` | `O(E alpha(E,V)) deterministic with soft heaps; Pettie-Ramachandran optimal deterministic, complexity unknown` |
| 381 | `f902be58` | `Row` | `MST verification` | `Linear time (Dixon-Rauch-Tarjan, King)` |
| 382 | `a2df60b6` | `Row` | `MST properties` | `Cut property (lightest crossing edge in some MST), cycle property (heaviest edge of cycle excluded); unique if distinct weights; MST minimises bottleneck` |
| 383 | `1feb17be` | `Row` | `Second-best MST` | `O(E + V log V)` |
| 384 | `f87576d4` | `Row` | `Directed MST (arborescence)` | `Chu-Liu/Edmonds O(VE), Gabow et al. O(E + V log V)` |
| 385 | `34bb8421` | `Row` | `Steiner tree` | `NP-hard; 2-approx by MST on metric closure, 1.39-approx (Byrka et al.), ln 4 + eps ~ 1.386; Dreyfus-Wagner O(3**k n) with k terminals` |
| | | | **Maximum flow** | |
| 386 | `bf514c48` | `Row` | `Ford-Fulkerson` | `O(E f) with integer capacities and maximum flow value f; may fail to terminate with irrational capacities` |
| 387 | `1bb9c478` | `Row` | `Edmonds-Karp` | `O(V E**2); shortest augmenting paths, each edge critical O(V) times` |
| 388 | `68b98d18` | `Row` | `Dinic` | `O(V**2 E) general, O(E min(V**(2/3), E**(1/2))) for unit capacities, O(E sqrt V) for unit networks (each vertex one in or out edge of capacity 1)` |
| 389 | `e6110976` | `Row` | `Capacity scaling` | `O(E**2 log U) (Edmonds-Karp scaling), O(VE log U) with Gabow` |
| 390 | `9d1c058d` | `Row` | `Push-relabel (Goldberg-Tarjan)` | `O(V**2 E) generic, O(V**3) FIFO, O(V**2 sqrt E) highest-label; global relabeling and gap heuristic essential in practice` |
| 391 | `5ddfbad8` | `Row` | `King-Rao-Tarjan, Orlin` | `O(VE) max flow (Orlin 2013 with Malhotra-Kumar-Maheshwari for dense)` |
| 392 | `2ab2bf13` | `Row` | `Almost-linear max flow` | `Chen-Kyng-Liu-Peng-Probst Gutenberg-Sachdeva 2022: m**(1+o(1)) time for min-cost flow, hence max flow` |
| 393 | `b9d2ca93` | `Row` | `Max-flow min-cut theorem` | `Value of maximum s-t flow equals capacity of minimum s-t cut; integral capacities give integral maximum flow` |
| 394 | `bc623f51` | `Row` | `Min-cut global` | `Stoer-Wagner O(VE + V**2 log V); Karger contraction succeeds with probability >= 2/(n(n-1)); Karger-Stein O(n**2 log**3 n)` |
| 395 | `9250eb72` | `Row` | `Gomory-Hu tree` | `n-1 max-flow computations (Gusfield) give a tree encoding all-pairs min cuts; min s-t cut for any pair is the minimum edge on the tree path` |
| 396 | `aa88532b` | `Row` | `Min-cost flow` | `Successive shortest paths O(f (E+V log V)); cost scaling O(VE log(VC)); network simplex practical; strongly polynomial Orlin O(E log V (E+V log V))` |
| 397 | `2764be33` | `Row` | `Circulations with demands` | `Reduce to max flow via super-source and super-sink; Hoffman's circulation theorem feasibility` |
| 398 | `2f4cb4a6` | `Row` | `Multi-commodity flow` | `LP; fractional versions solved by Garg-Konemann (1+eps)-approx in O~(m**2/eps**2)` |
| | | | **Matching** | |
| 399 | `4e89807e` | `Row` | `Bipartite matching Hopcroft-Karp` | `O(E sqrt V) maximum cardinality; phases of shortest augmenting paths, O(sqrt V) phases` |
| 400 | `450b4057` | `Row` | `Hungarian algorithm` | `O(n**3) for n x n assignment; Kuhn-Munkres with potentials` |
| 401 | `2ead0390` | `Row` | `Bipartite matching in near-linear time` | `Chuzhoy and others: m**(1+o(1)) via max flow; Mucha-Sankowski O(n**omega)` |
| 402 | `ebaf8c20` | `Row` | `Edmonds blossom` | `O(V**3) general matching; Micali-Vazirani O(E sqrt V)` |
| 403 | `29b65225` | `Row` | `Tutte-Berge formula` | `Maximum matching size = (1/2) min over U of (n + \|U\| - odd(G-U))` |
| 404 | `8279a812` | `Row` | `Perfect matching via determinant` | `Tutte matrix: perfect matching iff det of random-substitution Tutte matrix nonzero w.h.p. (Lovasz), RNC algorithm (Mulmuley-Vazirani-Vazirani)` |
| 405 | `45b85d0c` | `Row` | `Stable matching (Gale-Shapley)` | `O(n**2); man-optimal and woman-pessimal; at most n**2 - 2n + 2 proposals; stable matchings can number exponentially many` |
| 406 | `32b9ac77` | `Row` | `Weighted general matching` | `O(V E + V**2 log V) (Gabow), O(V**3) Edmonds; blossom algorithm LP duality` |


#### P06.C03 Further Graph Algorithms  (leaves 407..428, 22 leaves)

| ord | key | kind | expression | Algorithm and complexity |
|---:|:---|:---|:---|:---|
| | | | **Coloring, cliques, independent sets** | |
| 407 | `b51ff898` | `Row` | `Graph colouring exact` | `Chromatic number by inclusion-exclusion in O*(2**n) (Bjorklund-Husfeldt-Koivisto)` |
| 408 | `834dcc7f` | `Row` | `Greedy colouring` | `Uses at most Delta+1 colours; Brooks: at most Delta unless complete or odd cycle` |
| 409 | `7d89782d` | `Row` | `Maximum clique exact` | `Bron-Kerbosch worst case O(3**(n/3)) maximal cliques (Moon-Moser tight); O*(1.2109**n) (Robson) for independent set` |
| 410 | `deac77b7` | `Row` | `Maximum independent set` | `Not approximable within n**(1-eps) unless P=NP (Hastad, Zuckerman); exact O*(1.1996**n) (Xiao-Nagamochi)` |
| 411 | `088abf83` | `Row` | `Planar graph problems` | `Four-colour theorem O(n**2) colouring (Robertson et al.); linear planarity test (Hopcroft-Tarjan); Baker's approximation schemes on planar graphs` |
| | | | **Connectivity and decomposition** | |
| 412 | `47f18d73` | `Row` | `Tree decomposition and treewidth` | `Computing treewidth NP-hard; Bodlaender O(2**O(k**3) n) for fixed k; many NP-hard problems solvable in O(f(k) n) on tree decompositions` |
| 413 | `45c771b0` | `Row` | `Cographs, chordal graphs` | `Chordal recognition O(V+E) by maximum cardinality search; perfect elimination ordering; colouring, clique, independent set in polynomial time on perfect graphs` |
| 414 | `8bf6d77d` | `Row` | `Interval graphs` | `Colouring by earliest end-time greedy, number of colours = max clique; interval scheduling by EDF is optimal` |
| 415 | `7d463a68` | `Row` | `Planar separator` | `Lipton-Tarjan: every planar graph has separator of O(sqrt n) vertices dividing into parts of size at most 2n/3; gives O(n**1.5) nested-dissection fill` |
| 416 | `094736eb` | `Row` | `Spectral partitioning` | `Fiedler vector; Cheeger inequality lambda2/2 <= h <= sqrt(2 lambda2) for conductance h` |
| | | | **Other classics** | |
| 417 | `71c8fe7d` | `Row` | `Travelling salesman` | `Held-Karp O(n**2 2**n) time, O(n 2**n) space; Christofides 3/2-approx (metric); Karlin-Klein-Oveis Gharan 3/2 - 10**(-36); Euclidean PTAS (Arora, Mitchell)` |
| 418 | `4724965b` | `Row` | `Hamiltonian cycle` | `Exact O*(2**n) DP; randomised O*(1.657**n) (Bjorklund) for undirected` |
| 419 | `2065edc6` | `Row` | `Longest path` | `Colour coding finds simple path of length k in O(2**O(k) n) expected` |
| 420 | `c99577f3` | `Row` | `Eulerian vs Hamiltonian` | `Euler circuit polynomial; Hamiltonian cycle NP-complete` |
| 421 | `210ca179` | `Row` | `Graph isomorphism` | `Babai quasipolynomial n**O(log**c n) (2016); polynomial for bounded degree (Luks), planar (Hopcroft-Wong), bounded treewidth` |
| 422 | `8db29409` | `Row` | `Subgraph isomorphism` | `NP-complete in general; O(n**(k omega/3 + O(1))) detect k-clique-like patterns (Nesetril-Poljak)` |
| 423 | `0a091844` | `Row` | `Triangle counting` | `O(n**omega) or O(m**(2 omega/(omega+1))) (Alon-Yuster-Zwick); O(m**1.5) by degree ordering` |
| 424 | `3aa92044` | `Row` | `Minimum vertex cover` | `NP-hard; 2-approx by maximal matching; FPT O(1.2738**k + kn)` |
| 425 | `a26a3a25` | `Row` | `Network simplex` | `Pivot over spanning-tree bases for min-cost flow, exponential worst case, fast in practice` |
| 426 | `70a657e0` | `Row` | `PageRank power iteration` | `Convergence rate alpha (damping), error alpha**t, O(m) per iteration` |
| 427 | `a9c0997f` | `Row` | `Betweenness centrality` | `Brandes O(VE) unweighted, O(VE + V**2 log V) weighted` |
| 428 | `97f1a04d` | `Row` | `Random walks and cover time` | `Cover time between (1+o(1)) n ln n and (4/27) n**3 for a general connected graph; hitting time <= 2 m R_eff` |


### Part P07 — STRING AND TEXT ALGORITHMS  (leaves 429..489)


#### P07.C01 Pattern Matching  (leaves 429..457, 29 leaves)

| ord | key | kind | expression | Complexity and conditions |
|---:|:---|:---|:---|:---|
| | | | **Exact matching** | |
| 429 | `fff73bd9` | `Row` | `Naive matching` | `O(nm) worst case, n text and m pattern length; average O(n) for random text over alphabet of size >= 2` |
| 430 | `816cf00a` | `Row` | `Knuth-Morris-Pratt` | `O(n+m) time, O(m) space; failure function f[i]= length of longest proper border of P[0..i]; at most 2n-m comparisons; verified failure function against brute-force borders` |
| 431 | `c7eaa3c6` | `Row` | `KMP failure function construction` | `Amortised O(m): k only increases by 1 per character and decreases via f; total character comparisons <= 2m-3` |
| 432 | `3060ed61` | `Row` | `Border and period` | `Pattern has period p iff it has a border of length m-p; shortest period = m - f[m-1]` |
| 433 | `9c3e4f36` | `Row` | `Fine-Wilf theorem` | `If string has periods p and q and length >= p+q-gcd(p,q) then gcd(p,q) is a period; bound tight` |
| 434 | `f44c2fe7` | `Row` | `Boyer-Moore` | `Bad-character and good-suffix rules; O(n/m) best case, worst O(nm) (O(n+m) with Galil rule); at most 3n comparisons (Cole 1994 with strong good suffix)` |
| 435 | `62e72fba` | `Row` | `Boyer-Moore-Horspool` | `Bad-character shift on last character only; average sublinear O(n/m) for large alphabets, worst O(nm)` |
| 436 | `1a4c222d` | `Row` | `Sunday and Raita` | `Variants shifting by the character after the window; practical` |
| 437 | `cb8844ca` | `Row` | `Rabin-Karp` | `Rolling hash, expected O(n+m), worst O(nm); hash h = sum P[i] b**(m-1-i) mod q; false positive probability about m/q for random prime q; multi-pattern O(n + k) expected` |
| 438 | `6f65c99d` | `Row` | `Z-algorithm` | `Z-array in O(n): Z[i] = longest common prefix of S and S[i..]; matching via Z on P + $ + T` |
| 439 | `c43380f7` | `Row` | `Two-way algorithm (Crochemore-Perrin)` | `O(n+m) time with O(1) extra space, uses critical factorisation; basis of glibc memmem` |
| 440 | `7b16e232` | `Row` | `Galil-Seiferas and Crochemore-Perrin` | `Constant-space linear-time matching` |
| 441 | `3529c13d` | `Row` | `Aho-Corasick` | `Multi-pattern matching in O(n + m_total + z) for z occurrences; trie plus failure links and output links; build O(m_total sigma) with automaton` |
| 442 | `33bfcb64` | `Row` | `Commentz-Walter` | `Boyer-Moore-style multi-pattern with sublinear average` |
| 443 | `b51e59d9` | `Row` | `Wu-Manber` | `Shift tables for multiple patterns, used in agrep` |
| 444 | `f915a4c4` | `Row` | `Bitap (shift-or, Baeza-Yates-Gonnet)` | `O(n ceil(m/w)) with bit-parallel states; supports k mismatches or edits (Wu-Manber) in O(k n ceil(m/w))` |
| 445 | `04adf0cc` | `Row` | `BNDM and BDM` | `Backward nondeterministic dawg matching, average O(n log_sigma m / m)` |
| 446 | `9e5475d1` | `Row` | `Pattern matching with wildcards` | `Fischer-Paterson via FFT, O(n log m) (O(n log n)); no known linear time` |
| 447 | `4aac50ca` | `Row` | `Matching with mismatches (k)` | `Landau-Vishkin O(nk) with suffix tree LCE; Amir-Lewenstein-Porat O(n sqrt(k log k)); Galil-Giancarlo` |
| 448 | `44cfcb17` | `Row` | `Approximate matching (k edits)` | `Ukkonen cutoff O(kn) DP, Myers bit-vector O(n ceil(m/w)), Landau-Vishkin O(kn)` |
| 449 | `e491ea3d` | `Row` | `Parameterised and order-preserving matching` | `Baker's p-match via parent encoding, O(n log sigma); order-preserving via rank encoding O(n log m)` |
| 450 | `a5adf9ec` | `Row` | `2D pattern matching` | `Baker and Bird O(n**2 + m**2 log sigma) with Aho-Corasick on rows and KMP on columns` |
| 451 | `a11dbfc3` | `Row` | `Lyndon factorisation` | `Duval's algorithm O(n) time O(1) space; unique decomposition into non-increasing Lyndon words (Chen-Fox-Lyndon)` |
| 452 | `e60652f2` | `Row` | `Minimal rotation of string` | `Booth O(n), Duval or Lyndon-based; also lexicographically smallest rotation` |
| 453 | `09d21652` | `Row` | `Manacher` | `Longest palindromic substring in O(n); all palindromic substrings radii in Theta(n) time` |
| 454 | `80181e12` | `Row` | `Palindromic tree (eertree)` | `O(n) time and space, at most n distinct palindromic substrings in a string of length n` |
| 455 | `69e1557f` | `Row` | `Run counting` | `Number of runs (maximal repetitions) is < n (runs theorem, Bannai et al.); sum of exponents < 3n` |
| 456 | `caf70e52` | `Row` | `Squares in strings` | `Crochemore: all primitively rooted squares in O(n log n) time; their number is Theta(n log n) in the worst case (Fibonacci words)` |
| 457 | `da48d25b` | `Row` | `Number of distinct squares` | `At most 2n distinct square substrings in a word of length n (Fraenkel-Simpson 1998); conjectured n` |


#### P07.C02 Suffix Structures and Compression  (leaves 458..489, 32 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Suffix structures** | |
| 458 | `8ff0f03c` | `Row` | `Suffix tree` | `Compacted trie of all suffixes, at most 2n nodes; built in O(n) (Weiner 1973, McCreight 1976, Ukkonen 1995) over constant or integer alphabet; O(n log sigma) comparison-based` |
| 459 | `2aa52fa1` | `Row` | `Suffix array` | `Sorted suffix indices; construct in O(n) (Karkkainen-Sanders, Ko-Aluru, SA-IS Nong-Zhang-Chan); DC3 skew algorithm T(n)=T(2n/3)+O(n)` |
| 460 | `61a4bb75` | `Row` | `LCP array` | `Kasai O(n) from SA and rank arrays; sum of Phi array argument gives amortised 2n` |
| 461 | `6634915a` | `Row` | `Burrows-Wheeler transform` | `Last column of sorted rotations; invertible with LF mapping; basis of bzip2 and FM-index; computed from SA in O(n)` |
| 462 | `0ab30b59` | `Row` | `FM-index` | `BWT + rank structure; count occurrences of P in O(m) steps (backward search), space nH_k + o(n log sigma)` |
| 463 | `23e24be6` | `Row` | `Suffix automaton (DAWG)` | `Minimal DFA of all suffixes, at most 2n-1 states and 3n-4 transitions (n>=3); online O(n) build` |
| 464 | `c60e61b5` | `Row` | `Number of distinct substrings` | `Sum over suffixes of n - i - LCP[i]; computable in O(n) from SA and LCP` |
| 465 | `3ffab72a` | `Row` | `Longest repeated substring` | `Maximum LCP value, O(n) from SA` |
| 466 | `18a0cab7` | `Row` | `Longest common substring` | `Generalised suffix tree or SA in O(n+m); lower bound by sorting model Omega(n)` |
| 467 | `937adc3c` | `Row` | `Longest common extension (LCE)` | `O(1) query after O(n) preprocessing via SA, LCP and RMQ` |
| 468 | `c343ca27` | `Row` | `Longest common subsequence` | `O(nm) DP; Hunt-Szymanski O((r+n) log n) with r matches; Masek-Paterson O(n**2/log n); no O(n**(2-eps)) algorithm under SETH (Abboud et al., Bringmann-Kunnemann)` |
| 469 | `abb895e9` | `Row` | `Longest increasing subsequence` | `O(n log n) by patience sorting with binary search; Omega(n log n) in comparison model (Fredman)` |
| 470 | `3342f5f8` | `Row` | `Shortest common superstring` | `NP-hard; greedy is 3.5-approx proven, 2-approx conjectured (Blum et al., Kaplan-Shafrir); best 2.466 approx (Englert et al.)` |
| 471 | `054be81b` | `Row` | `Suffix sorting lower bound` | `Omega(n log n) in comparison model, O(n) for integer alphabet` |
| 472 | `ad584dec` | `Row` | `Burrows-Wheeler compression` | `Move-to-front plus run-length plus Huffman or arithmetic coding after BWT; compression to n H_k + o(n) bits` |
| | | | **Compression** | |
| 473 | `30b01164` | `Row` | `Huffman coding` | `Optimal prefix code in O(n log n), O(n) for presorted weights with two queues; average length L satisfies H <= L < H + 1` |
| 474 | `e254d16e` | `Row` | `Kraft inequality` | `Prefix code lengths l_i exist iff sum 2**(-l_i) <= 1; equality for complete codes` |
| 475 | `36bb0ac1` | `Row` | `Arithmetic and range coding` | `Within 2 bits of entropy total for the whole message; ANS achieves arithmetic-coding efficiency with table speed (tANS, rANS)` |
| 476 | `5c1c2d3e` | `Row` | `Lempel-Ziv LZ77 and LZ78` | `Asymptotically optimal for stationary ergodic sources; LZ77 parse in O(n) with suffix tree; LZ78 trie dictionary` |
| 477 | `9ee87897` | `Row` | `LZ complexity` | `Number of LZ78 phrases c(n) satisfies c log2 c <= n H(1+o(1)) for entropy rate H` |
| 478 | `f63f7fda` | `Row` | `Grammar-based compression` | `Smallest grammar problem is NP-hard, approximation ratio O(log(n/g)) (Charikar et al.; Rytter), within APX-hardness 8569/8568` |
| 479 | `9c63edc2` | `Row` | `Kolmogorov complexity` | `K(x) = shortest program length for x; uncomputable; incompressibility method gives average-case lower bounds (Li-Vitanyi)` |
| 480 | `968c76cb` | `Row` | `Edit distance by DP` | `Levenshtein O(nm) time, O(min(n,m)) space for the value; Hirschberg recovers alignment in O(nm) time and O(n+m) space` |
| 481 | `2d91913a` | `Row` | `Edit distance Ukkonen band` | `O(k min(n,m)) when distance <= k; O(n + k**2) by Landau-Vishkin with suffix-tree LCE` |
| 482 | `610e5fb8` | `Row` | `Edit distance conditional hardness` | `No O(n**(2-eps)) algorithm unless SETH fails (Backurs-Indyk 2015); best O(n**2 / log**2 n) (Masek-Paterson four Russians)` |
| 483 | `b8ba285e` | `Row` | `Damerau-Levenshtein` | `Adds adjacent transposition; optimal string alignment variant is not a metric, true variant is` |
| 484 | `7baef2ed` | `Row` | `Needleman-Wunsch and Smith-Waterman` | `Global and local alignment DP O(nm); affine gap penalty Gotoh with three matrices O(nm); banded versions O(kn)` |
| 485 | `2f56d453` | `Row` | `Hamming distance` | `Theta(n); nearest codeword search problems` |
| 486 | `42487d17` | `Row` | `Dynamic time warping` | `O(nm) DP; Sakoe-Chiba band; also SETH-hard for strongly subquadratic (Bringmann-Kunnemann)` |
| 487 | `f52d80de` | `Row` | `Regular expression matching` | `Thompson NFA simulation O(nm) time, O(m) space; DFA construction can be exponential; backtracking engines exponential worst-case` |
| 488 | `776e7ebb` | `Row` | `Context-free parsing` | `CYK O(n**3 \|G\|) (Chomsky normal form); Earley O(n**3), O(n**2) unambiguous, O(n) for LR(k); Valiant O(M(n)) via matrix multiplication; Lee: subcubic CFG parsing equals matrix multiplication` |
| 489 | `15a0e5fe` | `Row` | `Tree edit distance` | `Zhang-Shasha O(n**4) worst; Demaine et al. O(n**3) worst-case optimal in decomposition strategies` |


### Part P08 — DYNAMIC PROGRAMMING AND GREEDY ALGORITHMS  (leaves 490..558)


#### P08.C01 Dynamic Programming Recurrences  (leaves 490..534, 45 leaves)

| ord | key | kind | expression | Recurrence and complexity |
|---:|:---|:---|:---|:---|
| | | | **Sequences and strings** | |
| 490 | `f3f4eda3` | `Row` | `Fibonacci` | `F(n)=F(n-1)+F(n-2); memoised O(n) additions; matrix power or fast doubling O(log n) multiplications (F(2k)=F(k)(2F(k+1)-F(k)))` |
| 491 | `cf6f7340` | `Row` | `Longest common subsequence (Dynamic Programming Recurrence)` | `L[i][j]=L[i-1][j-1]+1 if a_i=b_j else max(L[i-1][j], L[i][j-1]); Theta(nm)` |
| 492 | `e84cfd8e` | `Row` | `Edit distance` | `D[i][j]=min(D[i-1][j]+1, D[i][j-1]+1, D[i-1][j-1]+[a_i!=b_j]); D[i][0]=i, D[0][j]=j; verified against recursion on random strings over {a,b}` |
| 493 | `ae22963a` | `Row` | `Longest increasing subsequence (Dynamic Programming Recurrence)` | `tails array with binary search O(n log n); DP O(n**2): L[i]=1+max L[j], j<i, a_j<a_i` |
| 494 | `0cefc88a` | `Row` | `Longest palindromic subsequence` | `P[i][j]=P[i+1][j-1]+2 if s_i=s_j else max(P[i+1][j], P[i][j-1]); O(n**2)` |
| 495 | `c755d0cb` | `Row` | `Maximum subarray (Kadane)` | `best_end=max(a_i, best_end+a_i); O(n); also prefix sum minimum` |
| 496 | `413ce050` | `Row` | `Word break and text justification` | `O(n**2) DP over break positions; Knuth-Plass minimum raggedness with monotone (SMAWK) speedups O(n)` |
| 497 | `78ab9815` | `Row` | `Optimal alignment with gap affine` | `Three-state DP M, Ix, Iy, O(nm) Gotoh` |
| 498 | `baa8e726` | `Row` | `Viterbi` | `delta_t(j)=max_i delta_(t-1)(i) a_ij b_j(o_t); O(T N**2) for N states, T observations; forward algorithm replaces max by sum` |
| 499 | `fae8c719` | `Row` | `CKY and inside-outside` | `O(n**3 \|G\|) over spans; Bellman equation over splits` |
| | | | **Knapsack and subset problems** | |
| 500 | `f975d0cf` | `Row` | `0-1 knapsack` | `K[i][w]=max(K[i-1][w], K[i-1][w-w_i]+v_i); Theta(nW) pseudo-polynomial; FPTAS in O(n**2/eps) or O(n log(1/eps)+1/eps**2)` |
| 501 | `c0ed2921` | `Row` | `Unbounded knapsack` | `K[w]=max_i K[w-w_i]+v_i; O(nW)` |
| 502 | `0b17e486` | `Row` | `Subset sum` | `Bitset DP O(nT/w); meet in the middle O(2**(n/2)) time and space; Horowitz-Sahni; Schroeppel-Shamir O(2**(n/2)) time, O(2**(n/4)) space; Bringmann O~(n+T) randomised` |
| 503 | `e80ac7c8` | `Row` | `Partition and 3-partition` | `Partition weakly NP-hard (pseudo-poly O(nS)), 3-Partition strongly NP-hard` |
| 504 | `e3254f63` | `Row` | `Coin change count` | `ways[a]+=ways[a-c] per coin; O(nA); minimum coins O(nA)` |
| 505 | `2115c743` | `Row` | `Bounded knapsack with binary splitting` | `Split count c into 1,2,4,...,remainder: O(nW log c); monotone queue O(nW)` |
| 506 | `a2e18544` | `Row` | `Multi-dimensional knapsack` | `O(n W1 W2 ... Wd); no FPTAS unless P=NP for d>=2` |
| | | | **Chains and trees** | |
| 507 | `5a4c9e23` | `Row` | `Matrix chain multiplication` | `M[i][j]=min_k M[i][k]+M[k+1][j]+p_(i-1) p_k p_j; Theta(n**3) time; Hu-Shing O(n log n)` |
| 508 | `eea53bfc` | `Row` | `Optimal binary search tree` | `e[i][j]=min_r e[i][r-1]+e[r+1][j]+w(i,j); O(n**3), Knuth monotonicity O(n**2) since root[i][j-1]<=root[i][j]<=root[i+1][j]` |
| 509 | `f8b97f18` | `Row` | `Optimal polygon triangulation` | `T[i][j]=min_k T[i][k]+T[k][j]+cost(i,k,j); O(n**3)` |
| 510 | `c4dc119e` | `Row` | `Tree DP (independent set, dominating set)` | `Post-order DP with states (selected, not selected), O(n) on trees; O(2**k n) on tree decompositions of width k (more for dominating set 3**k)` |
| 511 | `153d09b4` | `Row` | `Counting binary trees, parenthesisations` | `C_n = (1/(n+1)) C(2n,n); DP C_(n+1)=sum C_i C_(n-i) in O(n**2)` |
| | | | **Paths and graphs** | |
| 512 | `295b94b3` | `Row` | `Bellman equation shortest path` | `d[v]=min_(u->v) d[u]+w(u,v) over DAG order; O(V+E)` |
| 513 | `acd60293` | `Row` | `Floyd-Warshall (Dynamic Programming Recurrence)` | `See graph part, DP over intermediate vertex set` |
| 514 | `8a799822` | `Row` | `Held-Karp TSP` | `C[S][j]=min_(i in S\{j}) C[S\{j}][i]+d(i,j); O(n**2 2**n) time, O(n 2**n) space` |
| 515 | `1ad1e31c` | `Row` | `Bitmask DP` | `State set of up to 20-25 items, O(2**n n) states typical; subset convolution O(2**n n**2) (Bjorklund et al.)` |
| 516 | `5cf40fd3` | `Row` | `Counting paths in grid` | `P[i][j]=P[i-1][j]+P[i][j-1], P=C(i+j,i) closed form; with obstacles DP O(RC)` |
| 517 | `1ae5655b` | `Row` | `Steiner tree DP (Dreyfus-Wagner)` | `O(3**k n + 2**k n**2 + n**3) for k terminals; Bjorklund et al. O*(2**k) for small weights` |
| 518 | `ed788bdc` | `Row` | `Chromatic polynomial and #colourings` | `Deletion-contraction exponential; Tutte polynomial #P-hard in general, O*(2**n) DP` |
| | | | **Optimisation of the DP itself** | |
| 519 | `6277bc6b` | `Row` | `Knuth optimisation` | `Quadrangle inequality and monotone opt: reduces O(n**3) interval DP to O(n**2); requires w(a,c)+w(b,d)<=w(a,d)+w(b,c) for a<=b<=c<=d` |
| 520 | `7b8f8ee6` | `Row` | `Divide and conquer optimisation` | `dp[i][j]=min_k dp[i-1][k]+C(k,j) with monotone opt: O(m n log n) for m layers` |
| 521 | `0c3045c8` | `Row` | `Convex hull trick` | `dp[j]=min_i (dp[i]+b_i*x_j) with sorted slopes: O(n) or O(n log n) with Li Chao tree` |
| 522 | `08a9b983` | `Row` | `SMAWK and totally monotone matrices` | `Row minima of n x m totally monotone matrix in O(n+m); Aggarwal-Klawe-Moran-Shor-Wilber` |
| 523 | `efe164bf` | `Row` | `Monge arrays` | `A[i][j]+A[k][l] <= A[i][l]+A[k][j] for i<k, j<l; row minima monotone; used in LARSCH, matrix-chain speedups, concave 1D/1D DP` |
| 524 | `8bddbeaf` | `Row` | `Four Russians` | `Block of size log n / 2 precomputed tables: edit distance O(n**2/log n), Boolean matrix product O(n**3/log n), transitive closure` |
| 525 | `9a1859e4` | `Row` | `Bit-parallel DP` | `Myers bit-vector edit distance O(n ceil(m/w)); LCS bit-parallel O(n ceil(m/w)) (Crochemore et al., Hyyro)` |
| 526 | `94cc6df2` | `Row` | `Space reduction` | `Rolling rows O(min(n,m)) values; Hirschberg divide and conquer recovers solution in O(n+m) space at a constant factor 2 more time` |
| 527 | `68af682c` | `Row` | `Memoisation vs tabulation` | `Both Theta(number of states x transition cost); memoisation computes only reachable states; recursion depth may overflow` |
| 528 | `9a864f7e` | `Row` | `Overlapping subproblems test` | `Number of distinct subproblems polynomial but recursion tree exponential: DP applies; optimal substructure plus overlapping` |
| 529 | `b8feda00` | `Row` | `Principle of optimality` | `Bellman: an optimal policy has the property that, whatever the initial state and decision, remaining decisions are optimal for the resulting state` |
| 530 | `66d63ce5` | `Row` | `Pseudo-polynomial table size` | `Knapsack table nW can be exponential in input size log W` |
| 531 | `b828e010` | `Row` | `Aliens trick (Lagrangian relaxation)` | `For concave g(k), replace the constraint of exactly k items by penalty lambda and binary search lambda; O(n log C) instead of O(nk)` |
| 532 | `5d18ff37` | `Row` | `Slope trick` | `Maintain convex piecewise linear function by heaps of breakpoints; O(n log n) for DP with convex costs` |
| 533 | `cd206292` | `Row` | `Digit DP` | `Count numbers up to N with a digit property by DP over positions with a tight flag: O(digits x states x base)` |
| 534 | `d1a75ced` | `Row` | `Zobrist and transposition tables` | `Hash game states to reuse subproblems in alpha-beta search` |


#### P08.C02 Greedy Algorithms and Matroids  (leaves 535..558, 24 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Greedy-correct problems** | |
| 535 | `453712be` | `Row` | `Interval scheduling` | `Pick earliest finish time: maximum number of non-overlapping intervals; O(n log n)` |
| 536 | `dc74d8e2` | `Row` | `Interval partitioning` | `Sort by start; number of rooms = maximum depth; O(n log n)` |
| 537 | `b1262624` | `Row` | `Scheduling to minimise lateness` | `Earliest deadline first optimal for one machine (Jackson's rule)` |
| 538 | `76757ebd` | `Row` | `Huffman coding (Greedy Algorithms and Matroids)` | `Merge two least-weight trees; optimal prefix code by exchange argument` |
| 539 | `03688a8c` | `Row` | `Fractional knapsack` | `Sort by value density; optimal; 0-1 version not greedy-solvable` |
| 540 | `f7e652ff` | `Row` | `Activity selection with weights` | `Not greedy; weighted interval scheduling by DP O(n log n)` |
| 541 | `6c5d50f1` | `Row` | `Kruskal and Prim` | `Greedy MST via cut and cycle properties` |
| 542 | `68066aa3` | `Row` | `Dijkstra` | `Greedy settle-the-closest with nonnegative weights` |
| 543 | `f8fe1ac4` | `Row` | `Coin change greedy` | `Optimal for canonical systems (US coins, powers of c); counterexample {1,3,4} amount 6 gives 4+1+1 vs 3+3; canonical test O(n**3) (Pearson)` |
| 544 | `76a86b21` | `Row` | `Gas station and jump game` | `Single-pass greedy proofs via exchange` |
| 545 | `bb2f7af7` | `Row` | `Job sequencing with deadlines` | `Unit-time jobs maximise profit: greedy by profit with union-find slots, O(n alpha(n)); matroid structure` |
| 546 | `becfe1c3` | `Row` | `Optimal merge pattern` | `Greedy two smallest files: same as Huffman` |
| | | | **Matroid theory** | |
| 547 | `ba392082` | `Row` | `Matroid axioms` | `(E, I): empty set independent; hereditary; exchange: A,B in I, \|A\|>\|B\| implies exists x in A\B with B+x in I` |
| 548 | `86323ac6` | `Row` | `Greedy algorithm on matroids` | `Sorting by weight and adding when independent yields max-weight basis; characterises matroids (Rado-Edmonds): greedy optimal for all weights iff matroid` |
| 549 | `64bdf756` | `Row` | `Examples of matroids` | `Graphic (forests), linear (vector independence), uniform U(k,n), partition, transversal, laminar, gammoid` |
| 550 | `76965d65` | `Row` | `Rank and closure` | `r(A)=max independent subset size; submodular, monotone, r(A)<=\|A\|; flats are closed sets` |
| 551 | `76dc23e6` | `Row` | `Matroid intersection` | `Maximum common independent set of two matroids in polynomial time (Edmonds, Lawler), O(n r**1.5 ) oracle calls (Cunningham); three-matroid intersection NP-hard` |
| 552 | `16f166ff` | `Row` | `Matroid union and partition` | `Max size of union of independent sets of k matroids polynomial; arboricity via Nash-Williams` |
| 553 | `718773c6` | `Row` | `Matroid parity` | `Linear matroid parity polynomial (Lovasz), general oracle matroid parity needs exponentially many queries` |
| 554 | `6747fa7c` | `Row` | `Submodular maximisation` | `Greedy is (1-1/e)-approx for monotone submodular under cardinality constraint (Nemhauser-Wolsey-Fisher), tight unless P=NP (Feige); 1/2 for matroid constraint greedy, 1-1/e continuous greedy (Calinescu et al.)` |
| 555 | `9f0a583f` | `Row` | `Unconstrained submodular maximisation` | `Double greedy 1/2 (randomised, Buchbinder et al.), tight in value-oracle model` |
| 556 | `48001f82` | `Row` | `Set cover greedy` | `H_n approx (ln n + 1), tight up to lower order unless P=NP (Dinur-Steurer: (1-eps) ln n hard)` |
| 557 | `42edacaa` | `Row` | `Exchange argument and stays-ahead` | `Two standard proof schemata for greedy correctness` |
| 558 | `3e499523` | `Row` | `Polymatroids and greedy` | `Edmonds: max linear function over polymatroid base polytope solved by greedy` |


### Part P09 — ALGEBRAIC AND NUMERIC ALGORITHMS  (leaves 559..615)


#### P09.C01 Integer Arithmetic and Number-Theoretic Algorithms (number-theory holds the theorems; here costs)  (leaves 559..583, 25 leaves)

| ord | key | kind | expression | Complexity and facts |
|---:|:---|:---|:---|:---|
| | | | **Multiplication** | |
| 559 | `47c09f4e` | `Row` | `Schoolbook multiplication` | `Theta(n**2) digit operations for n-digit numbers` |
| 560 | `11fef0b5` | `Row` | `Karatsuba` | `x y = (a b-split) with three half-size products: M(n)=3M(n/2)+O(n), Theta(n**1.585); crossover near 16-32 words` |
| 561 | `bb9600b7` | `Row` | `Toom-Cook-k` | `2k-1 products of size n/k, exponent log_k(2k-1); Toom-3 1.465, Toom-4 1.404 (evaluate at 0, 1, -1, 2, inf)` |
| 562 | `61ff6095` | `Row` | `Schonhage-Strassen` | `O(n log n log log n) via FFT modulo 2**N+1; used in GMP for operands above about 10**4 digits` |
| 563 | `2249c56b` | `Row` | `Furer and Harvey-van der Hoeven` | `O(n log n 2**(O(log* n))) (Furer 2007); O(n log n) (Harvey-van der Hoeven 2019)` |
| 564 | `56cc3ea3` | `Row` | `Fast doubling Fibonacci` | `O(M(n)) per level, F(n) with O(log n) steps` |
| 565 | `6a90db43` | `Row` | `Division and reciprocal` | `Newton iteration x_(k+1)=x_k(2-d x_k) doubles precision each step; division cost D(n)=O(M(n)) (about 2-4 M(n))` |
| 566 | `b77a6c64` | `Row` | `Square root and root finding` | `Newton for 1/sqrt(a): x_(k+1)=x_k(3-a x_k**2)/2, cost O(M(n)); integer sqrt in O(M(n))` |
| 567 | `e71570d8` | `Row` | `Binary splitting` | `Compute sum of rational terms (e, pi series) in O(M(n) log n); Chudnovsky pi to n digits in O(M(n) log**2 n)` |
| 568 | `a6d87568` | `Row` | `Fast powering` | `Square-and-multiply: floor(log2 e) squarings plus popcount(e)-1 multiplications; addition chains shorter; sliding window about log2 e + log2 e/(w+1)` |
| 569 | `e710210b` | `Row` | `Addition chains` | `l(n) >= log2 n + log2 popcount(n) - 2.13 (Schonhage); l(2**k - 1) <= k-1+l(k); Scholz-Brauer conjecture` |
| 570 | `f3f0b11a` | `Row` | `Montgomery and Barrett reduction` | `Modular multiplication without division; Montgomery REDC with R=2**k; Barrett precomputes floor(2**(2k)/m)` |
| 571 | `398c224c` | `Row` | `Euclid's algorithm` | `O(log min(a,b)) division steps; worst case on consecutive Fibonacci numbers (Lame: steps <= 5 digits(b)); average (12 ln 2/pi**2) ln n = 0.584 ln n steps` |
| 572 | `93ab71bf` | `Row` | `Extended Euclid and modular inverse` | `O(log**2) bit operations; inverse exists iff gcd=1` |
| 573 | `971d442a` | `Row` | `Binary GCD (Stein)` | `O(n**2) bit operations, no divisions; half-GCD (Schonhage) O(M(n) log n)` |
| 574 | `c969a768` | `Row` | `Primality: Miller-Rabin` | `k rounds, error <= 4**(-k) for composite; deterministic with first 12 prime bases for n < 3.3e24 (Sorenson-Webster); under GRH bases up to 2 ln**2 n` |
| 575 | `645bdf2f` | `Row` | `Primality: AKS` | `Deterministic O~(log**6 n) (Lenstra-Pomerance, O~(log**6)), proving PRIMES in P (2002)` |
| 576 | `2ba62492` | `Row` | `Primality: ECPP` | `Heuristic O~(log**4 n), produces certificates; used for records` |
| 577 | `0df86f1f` | `Row` | `Sieve of Eratosthenes` | `O(n log log n) time, O(n) space; linear sieve O(n); segmented sieve O(sqrt n) space and cache-friendly` |
| 578 | `08720e8a` | `Row` | `Integer factoring` | `Trial division O(sqrt n); Pollard rho O(n**(1/4)) expected; Pollard p-1; ECM L[1/2]; quadratic sieve L[1/2,1]; number field sieve L[1/3, (64/9)**(1/3)] = 1.923; Shor polynomial on quantum computer` |
| 579 | `4bc60c9d` | `Row` | `Discrete logarithm` | `Baby-step giant-step O(sqrt(n)) time and memory; Pollard rho O(sqrt n) O(1) memory; Pohlig-Hellman reduces to prime-power factors; index calculus L[1/2] for F_p and L[1/3] with NFS` |
| 580 | `9d40eeb1` | `Row` | `Chinese remaindering` | `Garner mixed-radix O(k**2); fast CRT O(M(n) log k); used for modular matrix and determinant computations` |
| 581 | `5a225c72` | `Row` | `Modular exponentiation` | `O(log e) modular multiplications; Chinese remainder speed-up by 4 for RSA decryption` |
| 582 | `ca2bea97` | `Row` | `Fast Fourier transform` | `See FFT entry; radix-2 uses (n/2) log2 n complex multiplications and n log2 n additions; split-radix 4 n log2 n - 6 n + 8 real operations` |
| 583 | `66cb32ea` | `Row` | `Number-theoretic transform` | `FFT over Z_p with p = c 2**k + 1 (998244353 = 119 2**23 + 1, primitive root 3); exact convolution for lengths up to 2**23; three-prime NTT with CRT for large coefficients` |


#### P09.C02 Matrix and Polynomial Algorithms  (leaves 584..615, 32 leaves)

| ord | key | kind | expression | Complexity and facts |
|---:|:---|:---|:---|:---|
| | | | **Matrix multiplication** | |
| 584 | `bdd7d20c` | `Row` | `Naive multiplication` | `n**3 multiplications and n**3 - n**2 additions` |
| 585 | `4d9d982e` | `Row` | `Strassen` | `7 multiplications for 2x2 blocks, verified numerically on random integer 2x2 matrices; O(n**2.807); additions 18 (Winograd form 15)` |
| 586 | `63933bde` | `Row` | `Winograd form of Strassen` | `7 multiplications and 15 additions per level (Winograd 1971); numerically same exponent, slightly larger error constants` |
| 587 | `c1d1b93d` | `Row` | `Strassen stability` | `Forward error bound normwise \|\|C^-C\|\| <= c n**(log2 12) u \|\|A\|\| \|\|B\|\|, weaker than componentwise error of naive; practical cutoff n0 about 64-512` |
| 588 | `4fedd570` | `Row` | `Pan, Bini, Schonhage, Coppersmith-Winograd` | `omega < 2.796 (Pan), 2.55 (Schonhage), 2.376 (CW 1990), 2.3728596 (Alman-Vassilevska Williams), 2.371866 (2024); only the first few are practical` |
| 589 | `dea95117` | `Row` | `Laser method and recent exponents` | `Alman et al. omega < 2.371339 (2024) via asymmetric hashing; improvements are galactic` |
| 590 | `b4913d53` | `Row` | `Tensor rank view` | `2x2 matrix multiplication has tensor rank 7 (Winograd, Hopcroft-Kerr), border rank 7; 3x3 rank between 19 and 23 (Laderman 23); AlphaTensor found 47 multiplications for 4x4 mod 2 and later 48 for complex` |
| 591 | `f89f90ba` | `Row` | `Strassen-like bound` | `Recursive algorithm using r multiplications on k x k blocks gives exponent log_k r; Laderman 3x3 with 23 gives 2.854` |
| 592 | `f748935f` | `Row` | `Matrix inversion, LU, determinant` | `All O(n**omega) equivalent to matrix multiplication (Bunch-Hopcroft); Gaussian elimination n**3/3 multiplications; Bareiss fraction-free O(n**3) integer operations` |
| 593 | `77872d11` | `Row` | `Parallel matrix multiplication` | `2.5D algorithms reduce communication to O(n**2 / p**(2/3)) words per processor at cost of 3x memory; Cannon 2D uses O(n**2 / sqrt p)` |
| 594 | `9aac6468` | `Row` | `Boolean matrix multiplication` | `O(n**omega) via integers; combinatorial O(n**3 / log**4 n) (Yu); Four Russians O(n**3 / log n)` |
| 595 | `b06aa9ff` | `Row` | `Matrix-vector product` | `n**2 operations; online version needs n**(3-o(1)) under OMv` |
| 596 | `48e870df` | `Row` | `Sparse matrix-vector product` | `O(nnz) with CSR; memory-bound, intensity about 0.25 flops per byte` |
| 597 | `5d806185` | `Row` | `Determinant over integers` | `O~(n**omega) bit-operations scale (Storjohann); characteristic polynomial O(n**omega) (Keller-Gehrig, Pernet-Storjohann)` |
| 598 | `ac21b2f1` | `Row` | `Fast linear system solving` | `Dixon p-adic lifting O(n**3 log) for exact rational solutions; Wiedemann and Lanczos for sparse systems O(n nnz)` |
| 599 | `7c47b92c` | `Row` | `Smith and Hermite normal form` | `Polynomial time with coefficient control (Kannan-Bachem); modular methods` |
| | | | **Polynomials and FFT** | |
| 600 | `2aabff75` | `Row` | `Polynomial multiplication` | `Schoolbook n**2; Karatsuba n**1.585; FFT O(n log n) with n log2 n butterfly count` |
| 601 | `ef02cea9` | `Row` | `Polynomial evaluation` | `Horner n multiplications and n additions, optimal for general polynomials (Pan, Winograd); Estrin parallel scheme depth log n` |
| 602 | `1632b6be` | `Row` | `Multipoint evaluation` | `O(M(n) log n) via subproduct tree (Borodin-Moenck); inverse by interpolation O(M(n) log n)` |
| 603 | `1e6c23f1` | `Row` | `Polynomial division and GCD` | `Newton inversion O(M(n)); fast GCD O(M(n) log n) (half-GCD)` |
| 604 | `0c55b794` | `Row` | `Polynomial factoring over finite fields` | `Berlekamp, Cantor-Zassenhaus O(n**2 log q) expected; Kaltofen-Shoup subquadratic; Lenstra-Lenstra-Lovasz for Q[x] polynomial time` |
| 605 | `ead58dbc` | `Row` | `Resultants and subresultants` | `Computed by Euclidean-like algorithm, O(M(n) log n) fast` |
| 606 | `cb8f2228` | `Row` | `Chebyshev and Fast cosine transform` | `DCT via FFT in O(n log n)` |
| 607 | `eb9bec77` | `Row` | `Fast convolution` | `Overlap-add and overlap-save for long signals; Bluestein chirp-z for prime lengths O(n log n)` |
| 608 | `a9afa2ab` | `Row` | `Number-theoretic FFT lengths` | `Cooley-Tukey radix-2 n=2**k; mixed radix factors; Rader for prime length via cyclic convolution; Winograd short transforms` |
| 609 | `0ec5eb79` | `Row` | `FFT lower bounds` | `n log2 n / 2 additions in linear model with bounded coefficients (Morgenstern); no better than Theta(n log n) known for general case` |
| 610 | `1093b753` | `Row` | `Polynomial interpolation` | `Newton divided differences O(n**2); Lagrange barycentric O(n) evaluation; Fast O(M(n) log n)` |
| 611 | `c840da5f` | `Row` | `Karatsuba for polynomials` | `Same T(n)=3T(n/2)+O(n); Kronecker substitution packs polynomial multiplication into integer multiplication` |
| 612 | `984a58d5` | `Row` | `Sparse polynomial multiplication` | `Output-sensitive O(t log t) or randomised (Cole-Hariharan, Roche)` |
| 613 | `514bf37f` | `Row` | `Symbolic algorithms` | `Groebner basis doubly exponential worst case in the number of variables, singly exponential for zero-dimensional systems (Lazard, F4/F5 degree bounds)` |
| 614 | `5a66b752` | `Row` | `Lattice reduction` | `LLL: O(n**2 log B) swaps in dimension n for basis vectors of norm <= B, output first vector within 2**((n-1)/2) of the shortest; BKZ and sieving give better quality at higher cost` |
| 615 | `d8e69bd5` | `Row` | `Linear programming` | `Simplex exponential worst case (Klee-Minty), polynomial smoothed; ellipsoid Khachiyan polynomial; interior point O(sqrt(n) L) iterations; Lee-Sidford O~(sqrt(rank)) iterations` |


### Part P10 — RANDOMISED ALGORITHMS  (leaves 616..657)


#### P10.C01 Randomised Algorithm Principles  (leaves 616..657, 42 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Classes of randomised algorithms** | |
| 616 | `54a3918b` | `Row` | `Las Vegas` | `Always correct, running time random; expected time bound; convert to Monte Carlo by stopping and returning arbitrary answer` |
| 617 | `53953ab1` | `Row` | `Monte Carlo` | `Fixed time, error probability bounded; one-sided (RP, co-RP) or two-sided (BPP) error` |
| 618 | `95e54186` | `Row` | `Error reduction` | `k independent runs: one-sided error p becomes p**k; two-sided error 1/3 becomes exp(-Omega(k)) by majority (Chernoff)` |
| 619 | `37dfec13` | `Row` | `Yao's minimax principle` | `Worst-case expected cost of best randomised algorithm >= expected cost of best deterministic algorithm under any input distribution; used for lower bounds` |
| 620 | `e8633a38` | `Row` | `Derandomisation methods` | `Conditional expectations, pairwise independence (O(log n) bits), small-bias spaces, expander walks, Nisan-Wigderson generators` |
| 621 | `4fc662eb` | `Row` | `Pairwise independent hashing` | `h(x)=(a x + b) mod p gives pairwise independent values using 2 log p random bits; Chebyshev suffices for many variance arguments` |
| 622 | `24990407` | `Row` | `k-wise independence` | `Polynomials of degree k-1 over F_p; k log p bits` |
| 623 | `3ca0e99a` | `Row` | `Probabilistic recurrences (Karp)` | `If a step reduces size n to n-X with E[X] >= m(n) for increasing m, expected number of steps is at most integral(1..n) dx/m(x) and the number of steps is concentrated around this value` |
| 624 | `de42643c` | `Row` | `Principle of deferred decisions` | `Reveal random bits only when needed; used in analysis of quicksort, hashing, random graphs` |
| 625 | `1cb17fa5` | `Row` | `Probabilistic method` | `Existence by P>0; Lovasz local lemma: events with dependency degree d and probability p, e p (d+1) <= 1 gives positive probability none occurs; algorithmic by Moser-Tardos` |
| 626 | `0724007f` | `Row` | `Random sampling and sparsification` | `Karger edge sampling preserves all cuts within 1 +- eps using O(n log n/eps**2) edges; spectral sparsifiers O(n/eps**2) edges (Batson-Spielman-Srivastava)` |
| 627 | `52d7b7b3` | `Row` | `Random walks and mixing` | `Ergodic chain with spectral gap gamma mixes in O((1/gamma) log(1/(pi_min eps))); coupling and conductance bounds` |
| 628 | `ead77e84` | `Row` | `MCMC counting` | `FPRAS from rapidly mixing chain via self-reducibility: permanent of nonneg matrices (Jerrum-Sinclair-Vigoda), matchings, volume of convex bodies O*(n**3) membership calls` |
| 629 | `5061ed39` | `Row` | `Monte Carlo integration` | `Error O(1/sqrt N) independent of dimension; quasi-Monte Carlo O((log N)**d / N) (Koksma-Hlawka)` |
| | | | **Named randomised algorithms** | |
| 630 | `e6233a4a` | `Row` | `Randomised quicksort` | `Expected 2 n ln n - O(n) comparisons for any input; see AVERAGE-CASE table` |
| 631 | `13c9f947` | `Row` | `Randomised select` | `Expected at most 3.39 n comparisons for the median; Floyd-Rivest n + min(k,n-k) + o(n)` |
| 632 | `c3eb2cae` | `Row` | `Karger min-cut` | `Contraction until two vertices remain; success probability >= 2/(n(n-1)); O(n**2 log n) repetitions give high probability; at most C(n,2) minimum cuts` |
| 633 | `808110c9` | `Row` | `Karger-Stein` | `Recursive contraction to n/sqrt 2: success probability Omega(1/log n), total O(n**2 log**3 n)` |
| 634 | `a20526d5` | `Row` | `Freivalds' algorithm` | `Verify AB=C in O(n**2) per trial with random 0/1 vector, error <= 1/2 per trial` |
| 635 | `57d914ce` | `Row` | `Schwartz-Zippel lemma` | `Nonzero polynomial of total degree d over a set S: probability of zero at random point <= d/\|S\|; basis of identity testing, Tutte matching test` |
| 636 | `3b174293` | `Row` | `Polynomial identity testing` | `In RP via Schwartz-Zippel; deterministic algorithm in P unknown (Kabanets-Impagliazzo: implies circuit lower bounds)` |
| 637 | `4bbce4c3` | `Row` | `Rabin-Karp and fingerprinting` | `Equality by random prime mod: error probability about (log n)/ #primes in range` |
| 638 | `edc634c7` | `Row` | `Miller-Rabin` | `One-sided error at most 1/4 per base; RP algorithm for COMPOSITES` |
| 639 | `56ac2236` | `Row` | `Solovay-Strassen` | `Error at most 1/2 per round via Jacobi symbol and Euler criterion` |
| 640 | `5144adcb` | `Row` | `Randomised rounding` | `LP solution x_i taken as probability: set cover O(log n) ratio, MAX-SAT 1-1/e (with random x), combined 3/4 (Goemans-Williamson)` |
| 641 | `98d95920` | `Row` | `Goemans-Williamson MAX-CUT` | `SDP rounding by random hyperplane: ratio alpha_GW = min 2 theta/(pi(1-cos theta)) = 0.87856...; optimal under UGC (Khot et al.)` |
| 642 | `494f43d0` | `Row` | `Randomised incremental construction` | `Expected O(n log n) for Delaunay triangulation, convex hull in 2D/3D, O(n) for linear programming in fixed dimension (Seidel O(d! n), Clarkson, Matousek-Sharir-Welzl subexponential O(d n + e**(O(sqrt(d log n)))))` |
| 643 | `777390e1` | `Row` | `Random sampling for geometric algorithms` | `epsilon-nets of size O((d/eps) log(1/eps)) (Haussler-Welzl) for VC-dimension d` |
| 644 | `9a6f36c5` | `Row` | `Skip list and treap` | `Randomised balancing replaces rotations` |
| 645 | `f79ae5e1` | `Row` | `Randomised hashing` | `Universal, perfect, cuckoo; see hashing table` |
| 646 | `513ff727` | `Row` | `Randomised primality and identity testing` | `RP and co-RP algorithms, now derandomised for primality (AKS), not for PIT` |
| 647 | `1bc9b3f5` | `Row` | `Monte Carlo tree search` | `UCT picks arm maximising mean + c sqrt(ln N / n); regret bound O(sqrt(K T log T)) for UCB1 in bandit setting` |
| 648 | `17dd9d3a` | `Row` | `Randomised 2-SAT and WalkSAT` | `Papadimitriou: random walk fixes a violated clause; expected O(n**2) steps for satisfiable 2-SAT; 3-SAT walk in O((4/3)**n) (Schoning)` |
| 649 | `36c84b04` | `Row` | `Schoning 3-SAT` | `Restart random assignment then 3n flips: success per try >= (3/4)**n/ poly, total O*((4/3)**n) = O*(1.3334**n); PPSZ improves to O*(1.308**n)` |
| 650 | `896f66a3` | `Row` | `Random hyperplane projection` | `Johnson-Lindenstrauss: m = O(log n / eps**2) dimensions preserve all pairwise distances within 1 +- eps; Gaussian, sparse (Achlioptas), fast JL (FFT) variants` |
| 651 | `966ac8c2` | `Row` | `Random walks in graphs` | `s-t connectivity in undirected graphs in RL via random walk (Aleliunas et al.), deterministically in L (Reingold 2005)` |
| 652 | `1244f7ba` | `Row` | `Randomised parallel algorithms` | `RNC: Tutte-matrix perfect matching, Luby's MIS in O(log n) rounds expected, O(log**2 n) depth` |
| 653 | `f528c0e8` | `Row` | `Luby's maximal independent set` | `Each round random priorities; expected constant fraction of edges removed; O(log n) rounds w.h.p.` |
| 654 | `58864811` | `Row` | `Sample complexity of property testing` | `Testing dense graph properties with poly(1/eps) queries (Goldreich-Goldwasser-Ron); testing sortedness O(log n/eps) queries` |
| 655 | `bb97410f` | `Row` | `Online algorithms and randomisation` | `Randomisation helps against oblivious adversary (marking H_k vs k), no help against adaptive online adversary beyond deterministic (Ben-David et al.)` |
| 656 | `24aa8e91` | `Row` | `Streaming algorithms` | `Morris counter approximates count in O(log log n) bits; AMS F2 estimator O(1/eps**2 log(1/delta)) words; distinct elements O(1/eps**2 + log n) bits (Kane-Nelson-Woodruff)` |
| 657 | `95d7e1d2` | `Row` | `Equality in communication complexity` | `Deterministic Theta(n) bits for n-bit equality; private-coin randomised Theta(log n); public-coin randomised O(1)` |


### Part P11 — APPROXIMATION ALGORITHMS AND INAPPROXIMABILITY  (leaves 658..712)


#### P11.C01 Approximation Ratios of Named Problems  (leaves 658..693, 36 leaves)

| ord | key | kind | expression | Best known ratio and conditions |
|---:|:---|:---|:---|:---|
| | | | **Covering and packing** | |
| 658 | `a23acaee` | `Row` | `Vertex cover` | `2 by maximal matching or LP rounding; 2 - Theta(1/sqrt(log n)) (Karakostas); hard below 1.3606 (Dinur-Safra) and below 2 - eps under UGC (Khot-Regev)` |
| 659 | `7f9efe6a` | `Row` | `Set cover` | `H_n <= ln n + 1 greedy; no (1-eps) ln n unless P=NP (Dinur-Steurer); f-approximation via LP for frequency f` |
| 660 | `d59e5143` | `Row` | `Hitting set and dominating set` | `Equivalent to set cover; ln n + 1 greedy` |
| 661 | `89592c47` | `Row` | `Max coverage` | `1 - 1/e = 0.632 by greedy, tight (Feige)` |
| 662 | `baba99d1` | `Row` | `Bin packing` | `First Fit Decreasing 11/9 OPT + 6/9; First Fit 1.7 OPT; asymptotic FPTAS (de la Vega-Lueker); Karmarkar-Karp OPT + O(log**2 OPT) additive; NP-hard to better than 3/2 absolute` |
| 663 | `e86b51ff` | `Row` | `Knapsack` | `FPTAS in O(n**2/eps) or O(n log(1/eps) + 1/eps**2); greedy by density with best single item is 2-approximate` |
| 664 | `9e726ed3` | `Row` | `Maximum independent set and clique` | `n**(1-eps) hard (Hastad, Zuckerman); O(n (log log n)**2 / log**3 n) (Feige) upper` |
| 665 | `77bee8b6` | `Row` | `Scheduling makespan P\|\|Cmax` | `List scheduling 2-1/m (Graham); LPT 4/3 - 1/(3m); PTAS (Hochbaum-Shmoys), EPTAS (Jansen)` |
| 666 | `76da7d9a` | `Row` | `Unrelated machines R\|\|Cmax` | `2 by LP rounding (Lenstra-Shmoys-Tardos), hard below 3/2` |
| | | | **Routing and tours** | |
| 667 | `82019f6c` | `Row` | `Metric TSP` | `Christofides-Serdyukov 3/2; Karlin-Klein-Oveis Gharan 3/2 - 10**(-36); hardness 123/122 (Karpinski-Lampis-Schmied)` |
| 668 | `da3d2312` | `Row` | `Asymmetric TSP` | `O(1) approximation (Svensson-Tarnawski-Vegh, 506); Omega(1) hardness 75/74` |
| 669 | `b4885a3a` | `Row` | `Euclidean TSP` | `PTAS (Arora; Mitchell): (1+eps) in n (log n)**O(1/eps) time in the plane` |
| 670 | `92623223` | `Row` | `TSP without triangle inequality` | `No constant ratio unless P=NP (gap reduction from Hamiltonian cycle)` |
| 671 | `85034fb3` | `Row` | `Steiner tree (Approximation Ratios of Named )` | `2 by MST on terminals; 1.39 via iterative LP randomised rounding (Byrka et al.); APX-hard (hardness 96/95)` |
| 672 | `968aec04` | `Row` | `k-center` | `2 by farthest-first traversal (Gonzalez, Hochbaum-Shmoys); hard below 2` |
| 673 | `a5cc6017` | `Row` | `k-median` | `2.675 (Byrka et al.), 2.611 with Cohen-Addad et al. improvements; hard below 1+2/e` |
| 674 | `20c9bd78` | `Row` | `Facility location (metric)` | `1.488 (Li), hard below 1.463 (Guha-Khuller)` |
| 675 | `3f6832e5` | `Row` | `k-means` | `9+eps local search (Kanungo et al.), 6.357 (Ahmadian et al.); k-means++ expected O(log k)` |
| | | | **Cuts and constraint satisfaction** | |
| 676 | `3f437cb4` | `Row` | `MAX-CUT` | `Goemans-Williamson 0.87856 via SDP, random cut 1/2; optimal under UGC; NP-hard to better than 16/17 (Hastad)` |
| 677 | `61f780a0` | `Row` | `MAX-SAT` | `Johnson 1/2, Yannakakis 3/4, Goemans-Williamson 3/4, Avidor et al. 0.8434; max-3-SAT 7/8 by random assignment, tight unless P=NP (Hastad)` |
| 678 | `766c51d7` | `Row` | `MAX-2-SAT` | `0.9401 (Lewin-Livnat-Zwick), hard 21/22` |
| 679 | `3939bd6a` | `Row` | `Sparsest cut and balanced separator` | `O(sqrt(log n)) (Arora-Rao-Vazirani); UGC hard for any constant` |
| 680 | `5443a9ef` | `Row` | `Multiway cut` | `1.2965 (Sharma-Vondrak), 2 - 2/k simple` |
| 681 | `fb3fcba2` | `Row` | `Multicut` | `O(log n) (Garg-Vazirani-Yannakakis)` |
| 682 | `cfa2ee8d` | `Row` | `Minimum bisection` | `O(log n) (Racke) via oblivious routing and tree decompositions` |
| 683 | `93721a91` | `Row` | `Unique Games Conjecture` | `For every eps, delta it is NP-hard to distinguish 1-eps satisfiable from delta satisfiable unique games; implies tight bounds for vertex cover (2), MAX-CUT, sparsest cut` |
| 684 | `49813290` | `Row` | `Label cover and PCP theorem` | `PCP theorem: NP = PCP(log n, O(1)); implies no PTAS for MAX-3SAT unless P=NP (Arora et al.)` |
| 685 | `9cdbe734` | `Row` | `Hastad's 3-bit PCP` | `Linear equations mod 2 with 3 variables: 1/2 + eps is hard to beat; 7/8 + eps hard for MAX-3SAT` |
| | | | **Graph problems** | |
| 686 | `2525cb55` | `Row` | `3-dimensional matching and 3-set packing` | `4/3 + eps (Cygan 2013), NP-hard to approximate within 95/94` |
| 687 | `8cd32491` | `Row` | `Graph colouring` | `O(n (log log n)**2 / log**3 n) (Halldorsson), hard n**(1-eps) (Zuckerman)` |
| 688 | `49adc130` | `Row` | `Feedback vertex set` | `2 (Bafna-Berman-Fujito); FPT O(3.46**k)` |
| 689 | `68e47335` | `Row` | `Minimum degree spanning tree` | `OPT+1 (Furer-Raghavachari)` |
| 690 | `2bb89903` | `Row` | `Shortest superstring` | `2.466 via cycle cover + reduction; greedy 3.5; conjectured 2 for greedy` |
| 691 | `6d5e0393` | `Row` | `Disjoint paths` | `Edge-disjoint paths in directed graphs O(sqrt n)-approx, no n**(1/2 - eps) hardness` |
| 692 | `2baa9b89` | `Row` | `Minimum Steiner network (survivable)` | `2 by Jain's iterative rounding on the cut LP (half-integral extreme point); matched by primal-dual (Williamson et al.)` |
| 693 | `6625d542` | `Row` | `Maximum cut in dense graphs` | `PTAS via sampling (Arora-Karger-Karpinski)` |


#### P11.C02 Approximation Schemes and Techniques  (leaves 694..712, 19 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Scheme classes** | |
| 694 | `4766c734` | `Row` | `PTAS, EPTAS, FPTAS` | `PTAS: time n**f(1/eps); EPTAS: f(1/eps) n**c; FPTAS: poly(n,1/eps); FPTAS implies pseudo-polynomial and weak NP-hardness; strongly NP-hard has no FPTAS unless P=NP` |
| 695 | `5de67660` | `Row` | `APX and MaxSNP` | `APX: constant ratio; APX-hard problems have no PTAS unless P=NP (via L-reductions and PCP)` |
| 696 | `5d7d3d3f` | `Row` | `Gap reduction and gap introduction` | `Reduce SAT to instance with OPT >= a or OPT <= a/rho; hardness of rho-approximation` |
| 697 | `32d7fa2f` | `Row` | `L-reduction` | `Maps instances x -> x' with OPT' <= alpha OPT and solutions back with error <= beta times error; preserves PTAS` |
| 698 | `6d5fa6a8` | `Row` | `PTAS for Euclidean problems` | `Quadtree dissection with portals and dynamic programming (Arora); Mitchell guillotine subdivision` |
| 699 | `999cfb86` | `Row` | `Baker's technique` | `Planar graph problems with (1+eps) via outerplanar of treewidth O(1/eps): k=1/eps shifts, take best of k layer-deletion; O(2**O(1/eps) n) time` |
| 700 | `be50253b` | `Row` | `Bidimensionality` | `PTAS and subexponential FPT on H-minor-free graphs via grid theorems` |
| 701 | `96ead457` | `Row` | `Scaling and rounding` | `Knapsack FPTAS: scale values by eps v_max/n, DP on rounded values, loss <= eps OPT` |
| 702 | `8d65c628` | `Row` | `Shifting for geometric packing` | `Hochbaum-Maass shifting PTAS for unit-disk covering and packing` |
| 703 | `704343c7` | `Row` | `Linear programming relaxations` | `Integrality gap bounds the best LP-based ratio: vertex cover 2 on complete graphs, set cover ln n, TSP 4/3 conjectured` |
| 704 | `aed0466c` | `Row` | `Primal-dual method` | `Dual feasibility maintained while raising dual variables; Steiner forest 2, facility location 3 (Jain-Vazirani)` |
| 705 | `add9b254` | `Row` | `Local search` | `Single-swap local search: k-median 5, k-means 25 (swap), max-cut 1/2, 2-opt TSP O(log n), Euclidean k-means PTAS (Cohen-Addad et al.)` |
| 706 | `fc7d74ac` | `Row` | `Semidefinite programming` | `Goemans-Williamson max-cut, Arora-Rao-Vazirani sparsest cut, Lasserre/SoS hierarchies for constraint problems; SDP solving to precision eps in poly(n, log(1/eps)) (ellipsoid)` |
| 707 | `0db771fa` | `Row` | `Sum-of-squares hierarchy` | `Degree-d SoS needs n**O(d) time; certifies refutations of random CSPs; integrality gaps of 3-XOR and Knapsack cover` |
| 708 | `2a2d38c0` | `Row` | `Iterative rounding` | `Extreme-point properties give constant approximation for degree-bounded and network design (Jain); additive OPT+O(1) for bounded-degree MST` |
| 709 | `46f61ec9` | `Row` | `Randomised rounding with correlation` | `Dependent rounding, pipage rounding preserves cardinality and marginals; Chekuri-Vondrak-Zenklusen contention resolution` |
| 710 | `65278256` | `Row` | `Online algorithms and competitive analysis` | `Competitive ratio in place of approximation ratio; set cover online O(log m log n); bipartite matching online Ranking 1-1/e optimal` |
| 711 | `088a7ac5` | `Row` | `Inapproximability via PCP` | `Hastad: MAX-3-LIN 1/2 + eps; Raz parallel repetition; Dinur's combinatorial PCP proof; label cover with soundness 2**(-log**(1-eps) n)` |
| 712 | `00d1333d` | `Row` | `Approximation preserving reductions` | `AP-reduction, E-reduction, strict reduction: class equivalences within APX and Log-APX` |


### Part P12 — PARAMETERISED COMPLEXITY  (leaves 713..750)


#### P12.C01 Parameterised Complexity Basics  (leaves 713..750, 38 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Classes** | |
| 713 | `07ad6ccd` | `Row` | `FPT` | `Solvable in f(k) n**c time for parameter k; kernelisation equivalent to FPT (Downey-Fellows: FPT iff decidable with a kernel)` |
| 714 | `7113f555` | `Row` | `XP` | `Solvable in n**f(k) time; FPT subset XP strictly (under standard assumptions); k-Clique in n**k via brute force, n**(omega k/3)` |
| 715 | `7fb50464` | `Row` | `W-hierarchy` | `FPT <= W[1] <= W[2] <= ... <= W[P] <= XP; k-Clique and k-Independent Set W[1]-complete, k-Dominating Set W[2]-complete` |
| 716 | `93d8ebac` | `Row` | `para-NP` | `Problems NP-hard for constant parameter (3-colouring with k=3); FPT=para-NP iff P=NP` |
| 717 | `818aa5cb` | `Row` | `FPT reductions` | `Parameterised many-one reduction k' <= g(k) with time f(k) poly(n); W[1]-hardness implies no FPT unless FPT=W[1]` |
| 718 | `0753271c` | `Row` | `ETH` | `3-SAT has no 2**o(n) algorithm (Impagliazzo-Paturi); implies k-Clique has no f(k) n**o(k) algorithm` |
| 719 | `9860b331` | `Row` | `SETH` | `For every eps there is k with k-SAT not in O(2**((1-eps) n)); implies orthogonal vectors, edit distance, LCS quadratic lower bounds` |
| 720 | `edbdde9d` | `Row` | `Kernelisation` | `Polynomial-time reduction to instance of size g(k); vertex cover kernel 2k vertices (Nemhauser-Trotter crown), O(k**2) edges Buss` |
| 721 | `80198f90` | `Row` | `Kernel lower bounds` | `Composition + polynomial parameter transformation: no polynomial kernel unless NP subset coNP/poly (Bodlaender-Downey-Fellows-Hermelin, Fortnow-Santhanam); k-Path has no polynomial kernel` |
| 722 | `34d48dcf` | `Row` | `Colour coding` | `Alon-Yuster-Zwick: random colouring finds simple k-path in O((2e)**k poly(n)) expected, deterministic 4.32**k` |
| 723 | `06bab9ae` | `Row` | `Treewidth parameter` | `Courcelle's theorem: MSO2 properties decidable in f(k,formula) n on graphs of treewidth k (non-elementary f); dynamic programming over nice tree decompositions` |
| 724 | `962358fa` | `Row` | `Iterative compression` | `Reed-Smith-Vetta: odd cycle transversal O(3**k m n); used for feedback vertex set, directed FVS 4**k k!` |
| 725 | `adb03a37` | `Row` | `Bounded search trees` | `Branch on small obstruction: vertex cover O(2**k n) (edge branch), O(1.2738**k + kn) (Chen-Kanj-Xia)` |
| 726 | `ddb315dd` | `Row` | `Important separators` | `Marx: number of important separators of size <= k is at most 4**k; used for multiway cut O(4**k), multicut` |
| 727 | `c74d2761` | `Row` | `Randomised contraction` | `Chitnis et al. for cut problems, k-way cut and almost 2-SAT` |
| 728 | `a6df616d` | `Row` | `Representative sets` | `Matroid representative families give 2**O(k) for k-Path (2.619**k, Fomin et al.), k-Partial cover` |
| 729 | `402b6e3b` | `Row` | `Algebraic methods` | `Koutis, Williams: k-path in O*(2**k) by multilinear detection; Bjorklund: Hamiltonicity by determinants O*(1.657**n)` |
| 730 | `01e97c0c` | `Row` | `Inclusion-exclusion` | `Bjorklund-Husfeldt-Koivisto: chromatic number and set partitioning O*(2**n) time and poly space` |
| 731 | `9ab9752b` | `Row` | `Subset convolution` | `Fast zeta transform O(2**n n), subset convolution O(2**n n**2) (Bjorklund et al.)` |
| 732 | `35c72f8d` | `Row` | `Meet in the middle` | `Subset sum O*(2**(n/2)); knapsack Horowitz-Sahni; used in cryptanalysis` |
| | | | **Examples** | |
| 733 | `b8f9a5d9` | `Row` | `Vertex cover (Parameterised Complexity Basic)` | `FPT, O(1.2738**k + kn); kernel 2k vertices; no 2**o(k) algorithm under ETH` |
| 734 | `e61a84ff` | `Row` | `Independent set and Clique` | `W[1]-complete in k; FPT on planar graphs (independent set in 2**O(sqrt k) n)` |
| 735 | `3e8b5011` | `Row` | `Dominating set` | `W[2]-complete in k; no n**(k-eps) algorithm under SETH (Patrascu-Williams); FPT on planar graphs 2**O(sqrt k) n` |
| 736 | `08738503` | `Row` | `Feedback vertex set (Parameterised Complexity Basic)` | `O(3.619**k n) deterministic, O(3**k k n**O(1)) randomised; kernel O(k**2)` |
| 737 | `57edb9fd` | `Row` | `Odd cycle transversal` | `O(2.3146**k) (Lokshtanov et al.) randomised; kernel polynomial via matroids (Kratsch-Wahlstrom)` |
| 738 | `cab05fd6` | `Row` | `k-Path` | `O*(1.657**k) randomised (Bjorklund et al.), O*(2.619**k) deterministic` |
| 739 | `96307a1e` | `Row` | `Steiner tree (Parameterised Complexity Basic)` | `Dreyfus-Wagner O(3**k n); O*(2**k) with small weights; no polynomial kernel` |
| 740 | `03874f5c` | `Row` | `Multiway cut (Parameterised Complexity Basic)` | `O(2**k m n) (Chen-Liu-Lu), O(1.84**k)` |
| 741 | `877ee45e` | `Row` | `Edge clique cover` | `Kernel 2**k vertices, no polynomial kernel; double exponential lower bound under ETH` |
| 742 | `944bccb7` | `Row` | `Cluster editing` | `Kernel 2k vertices; O*(1.62**k) branching` |
| 743 | `3abeba4f` | `Row` | `Planar graphs and bidimensionality` | `Many problems solvable in 2**O(sqrt k) n via bounded treewidth O(sqrt k)` |
| 744 | `e134c49f` | `Row` | `Graph minors theorem` | `Robertson-Seymour: every minor-closed graph class has finitely many forbidden minors; H-minor containment decidable in O(f(H) n**2) (Kawarabayashi-Kobayashi-Reed)` |
| 745 | `bd58bab0` | `Row` | `Subexponential lower bounds` | `Under ETH: no 2**o(k) for vertex cover; no 2**o(n) for 3-colouring; no 2**o(sqrt n) for planar variants (planar 3-colouring has 2**O(sqrt n))` |
| 746 | `43065864` | `Row` | `Strong exponential time hypothesis consequences` | `k-Dominating set no n**(k-eps); Edit distance and LCS no O(n**(2-eps)); Frechet distance no strongly subquadratic` |
| 747 | `b8fe386a` | `Row` | `Fine-grained complexity` | `3SUM conjecture (no O(n**(2-eps))), APSP conjecture (n**(3-eps)), OV, Hitting set; reductions explain many quadratic and cubic barriers` |
| 748 | `cec71a42` | `Row` | `3SUM-hardness` | `Many geometric problems (collinear points, point on three lines) 3SUM-hard: no O(n**(2-eps)) unless 3SUM easier` |
| 749 | `8ed29c00` | `Row` | `OV conjecture` | `No O(n**(2-eps)) for orthogonal vectors in dimension d = omega(log n); implied by SETH` |
| 750 | `a11550e2` | `Row` | `Exponential algorithms` | `Exact algorithms for NP-hard problems with small base: vertex cover O*(1.2738**k), independent set O*(1.1996**n), TSP O*(2**n), colouring O*(2**n), SAT O*(1.307**n)` |


### Part P13 — LOWER BOUNDS AND COMPLEXITY CLASSES  (leaves 751..796)


#### P13.C01 Lower Bound Techniques (hierarchy theorems, Cook-Levin and Turing-machine classes are in automata-languages; only algorithmic use here)  (leaves 751..771, 21 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Methods (3)** | |
| 751 | `b28c401e` | `Row` | `Information-theoretic bound (Lower Bound Techniques)` | `A problem with N possible outputs needs at least ceil(log2 N) binary comparisons; sorting log2 n!, searching log2(n+1)` |
| 752 | `3eacce91` | `Row` | `Decision-tree lower bound` | `Depth >= log_d(leaves) for d-way tests; Omega(n log n) for sorting, element distinctness, convex hull in algebraic decision tree (Ben-Or)` |
| 753 | `033a632f` | `Row` | `Adversary argument` | `Adversary answers consistently to maximise remaining possibilities; max of n needs n-1 comparisons; max and min ceil(3n/2)-2; second largest n+ceil(log2 n)-2; merging m+n-1` |
| 754 | `5ea0285f` | `Row` | `Potential-function adversary` | `Track weight of consistent inputs; Fredman-Saks for union-find; Patrascu-Demaine chronogram for dynamic problems` |
| 755 | `3c4b736c` | `Row` | `Reduction-based lower bounds` | `If X reduces to Y in linear time then T_Y >= T_X - O(n): closest pair, convex hull, element uniqueness and sorting transform Omega(n log n)` |
| 756 | `afbfd777` | `Row` | `Communication complexity` | `Disjointness needs Omega(n) bits randomised (Kalyanasundaram-Schnitger, Razborov); lower bounds streaming space, data structure and circuit depth` |
| 757 | `3f8c205a` | `Row` | `Cell-probe lower bounds` | `Predecessor (Patrascu-Thorup), dynamic prefix sums Omega(log n) (Patrascu-Demaine), dynamic connectivity Omega(log n)` |
| 758 | `b88932df` | `Row` | `Algebraic complexity` | `Strassen: additions needed; Baur-Strassen: gradient costs at most 4x function cost; permanent vs determinant (VP vs VNP)` |
| 759 | `6051c064` | `Row` | `Circuit lower bounds` | `Parity not in AC0 (Furst-Saxe-Sipser, Ajtai, Hastad: size exp(Omega(n**(1/(d-1))))); Razborov-Smolensky: MOD_p not in AC0[q]; monotone clique requires exp size (Razborov, Alon-Boppana)` |
| 760 | `1e532554` | `Row` | `Natural proofs barrier` | `Razborov-Rudich: natural circuit lower-bound proofs against P/poly would break strong pseudorandom generators` |
| 761 | `22a16682` | `Row` | `Relativisation and algebrisation` | `Baker-Gill-Solovay oracles with P=NP and P!=NP; diagonalisation alone cannot settle; Aaronson-Wigderson algebrisation barrier` |
| 762 | `62cbcb61` | `Row` | `Time-space tradeoffs` | `Sorting needs T S = Omega(n**2) on branching programs (Borodin-Cook); SAT cannot be solved in n**1.8 time and n**o(1) space (Williams)` |
| 763 | `963bf182` | `Row` | `Fine-grained conditional lower bounds` | `Under SETH, 3SUM, APSP, OV hypotheses; examples edit distance Omega(n**(2-eps)), LCS, Frechet` |
| 764 | `62c4c32f` | `Row` | `Query complexity of Boolean functions` | `Deterministic D(f) <= bs(f)**3-type polynomial relations; D(f) <= R0(f)**2, D(f) <= Q(f)**6 (Beals et al.)` |
| 765 | `e52eae5c` | `Row` | `Sensitivity theorem` | `s(f) and deg(f) polynomially related: bs(f) <= s(f)**4 (Huang 2019)` |
| 766 | `bb2d7ec7` | `Row` | `Sorting networks lower bound` | `Depth >= log2 n; size Omega(n log n); AKS matches` |
| 767 | `c1d3ac5a` | `Row` | `Parallel lower bounds` | `Computing OR of n bits on CREW PRAM takes Omega(log n) steps (Cook-Dwork-Reischuk); parity on CRCW needs Omega(log n / log log n) with poly processors` |
| 768 | `054c60af` | `Row` | `Memory and streaming lower bounds` | `Exact distinct count needs Omega(n) bits, exact median multi-pass trade-offs` |
| 769 | `f1215cd5` | `Row` | `Proof complexity` | `Resolution needs exp size for pigeonhole (Haken) and random 3-CNF; cutting planes and Frege open` |
| 770 | `d3551336` | `Row` | `Kolmogorov and counting arguments` | `Shannon: almost all Boolean functions need circuits of size Omega(2**n / n); explicit hard function unknown` |
| 771 | `a12e4b76` | `Row` | `Space hierarchy and speedups` | `Linear speedup theorem: constant factors can be absorbed for Turing machines; only order classes matter` |


#### P13.C02 Complexity Class Inclusions and Facts  (leaves 772..796, 25 leaves)

| ord | key | kind | expression | Detail |
|---:|:---|:---|:---|:---|
| | | | **Basic inclusions** | |
| 772 | `74e65695` | `Row` | `Chain of classes` | `L <= NL <= P <= NP <= PSPACE <= EXP <= NEXP <= EXPSPACE; NL=coNL (Immerman-Szelepcsenyi); PSPACE=NPSPACE (Savitch)` |
| 773 | `cd3d42a5` | `Row` | `Time and space` | `DTIME(t) subset DSPACE(t) subset DTIME(2**O(t)); NSPACE(s) subset DSPACE(s**2)` |
| 774 | `9a84e133` | `Row` | `Proper separations known` | `P != EXP, NL != PSPACE, NP != NEXP (time and space hierarchy theorems), AC0 != NC1 via parity` |
| 775 | `207b3835` | `Row` | `Randomised classes` | `P <= ZPP <= RP <= NP; P <= BPP <= PSPACE; BPP in Sigma_2 intersect Pi_2 (Sipser-Gacs-Lautemann); BPP=P if E needs exponential circuits (Impagliazzo-Wigderson)` |
| 776 | `cfb05cf6` | `Row` | `Polynomial hierarchy` | `PH = union of Sigma_k, Pi_k; collapse to level k if Sigma_k = Pi_k; PH <= PSPACE and PH <= P**#P (Toda)` |
| 777 | `ddbb7aa0` | `Row` | `Interactive proofs` | `IP = PSPACE (Shamir); MIP = NEXP; PCP theorem NP = PCP(log n, 1); AM, MA in PH` |
| 778 | `7503fea8` | `Row` | `Counting classes` | `#P, PP, GapP; PP contains NP and BQP; P**#P contains PH; permanent is #P-complete (Valiant)` |
| 779 | `c3f88418` | `Row` | `Circuit classes` | `AC0 < ACC0 <= TC0 <= NC1 <= L <= NL <= AC1 <= NC2 <= ... <= NC <= P; NC^i uses depth O(log**i n) with bounded fan-in` |
| 780 | `624c3bd2` | `Row` | `P-completeness` | `Circuit value, linear programming, max-flow, Horn-SAT are P-complete under log-space reductions; unlikely to be in NC` |
| 781 | `b6876422` | `Row` | `Quantum` | `BPP <= BQP <= PP <= PSPACE; factoring in BQP (Shor); Grover Theta(sqrt N)` |
| 782 | `e2cd1c09` | `Row` | `Descriptive complexity` | `Fagin: NP = existential second-order logic; Immerman-Vardi: P = FO(LFP) on ordered structures; NL = FO(TC)` |
| 783 | `781d4953` | `Row` | `Parameterised classes` | `FPT subset W[1] subset W[2] subset ... subset XP` |
| 784 | `de517552` | `Row` | `Fine-grained` | `Edit distance, LCS equivalent under SETH to quadratic; 3SUM; APSP` |
| 785 | `4690f837` | `Row` | `Ladner's theorem` | `If P != NP then NP-intermediate problems exist; candidates graph isomorphism, factoring, discrete log` |
| 786 | `86e3f72a` | `Row` | `Mahaney's theorem` | `No sparse NP-complete set unless P=NP` |
| 787 | `04cc1fb0` | `Row` | `Berman-Hartmanis isomorphism conjecture` | `All NP-complete sets are polynomial-time isomorphic; sparse NP-complete sets would refute` |
| 788 | `1a649eb8` | `Row` | `Karp-Lipton theorem` | `NP in P/poly implies PH collapses to second level` |
| 789 | `d442ad00` | `Row` | `Time hierarchy with log factor` | `DTIME(f(n)) is strictly inside DTIME(f(n) log f(n)) (Hartmanis-Stearns); nondeterministic version strict for f(n+1) = o(g(n))` |
| 790 | `eef94385` | `Row` | `Complexity of problems in P` | `Linear programming, max-flow, matching, primality (AKS) are in P; linear programming is P-complete` |
| 791 | `4a583cd6` | `Row` | `Natural NP-intermediate` | `Graph isomorphism in quasi-polynomial time (Babai), factoring in subexponential time` |
| 792 | `efe8cd4d` | `Row` | `Savitch consequences` | `s-t connectivity solvable in O(log**2 n) space deterministic; Reingold's log-space algorithm for undirected` |
| 793 | `5c4d8523` | `Row` | `Game complexity` | `generalised geography, QBF, Go on n x n board with ko are PSPACE or EXP complete` |
| 794 | `309b7244` | `Row` | `Exponential classes` | `Presburger arithmetic in 2**2**O(n) time and NEXP-hard; generalized chess EXP-complete` |
| 795 | `87f7da3b` | `Row` | `Undecidability` | `Halting problem undecidable; Rice's theorem; Post correspondence; Hilbert's tenth problem (Matiyasevich); not algorithmic cost but boundary` |
| 796 | `e68d118d` | `Row` | `Busy beaver` | `BB(n) grows faster than any computable function; BB(5)=47176870 (2024)` |


### Part P14 — NP-COMPLETE PROBLEMS AND REDUCTIONS  (leaves 797..893)


#### P14.C01 NP-Completeness Foundations (Cook-Levin proof is in automata-languages)  (leaves 797..810, 14 leaves)

| ord | key | kind | expression | Statement |
|---:|:---|:---|:---|:---|
| | | | **Definitions (2)** | |
| 797 | `24e65e13` | `Row` | `NP` | `Decision problems with polynomial-time verifiable certificates, equivalently decided by nondeterministic polynomial-time machines` |
| 798 | `a4eed5d9` | `Row` | `Polynomial-time many-one (Karp) reduction` | `A <=_p B iff polynomial-time computable f with x in A iff f(x) in B; transitive` |
| 799 | `2a81a6c8` | `Row` | `Turing (Cook) reduction` | `Polynomial-time algorithm for A with oracle for B; used for NP-hardness of search and counting versions` |
| 800 | `04b9fa11` | `Row` | `NP-complete` | `In NP and every NP problem Karp-reduces to it; SAT is the first (Cook 1971, Levin 1973)` |
| 801 | `dce0f025` | `Row` | `Self-reducibility` | `Search from decision for SAT, clique, colouring by polynomially many oracle calls` |
| 802 | `c719d942` | `Row` | `NP-hard vs NP-complete` | `NP-hard need not be in NP (halting problem, optimisation versions, QBF)` |
| 803 | `56714752` | `Row` | `Reduction design recipe` | `Show in NP; choose known NP-complete problem; construct polynomial-time map; prove both directions` |
| 804 | `3c35433b` | `Row` | `Gadget reductions` | `Local replacement preserving satisfiability: variable gadgets, clause gadgets, consistency edges` |
| 805 | `129ef52f` | `Row` | `Parsimonious reduction` | `Preserves number of solutions; shows #P-completeness of counting versions (#SAT, #Perfect matching needs permanent)` |
| 806 | `df5dadeb` | `Row` | `Polynomial vs pseudo-polynomial` | `See cost models; weak vs strong NP-hardness` |
| 807 | `54065724` | `Row` | `Dichotomy theorems` | `Schaefer: Boolean CSP(Gamma) is in P iff Gamma is 0-valid, 1-valid, Horn, dual-Horn, bijunctive, or affine, else NP-complete; Hell-Nesetril for graph homomorphism; Bulatov-Zhuk CSP dichotomy (2017)` |
| 808 | `b0c33d17` | `Row` | `Valiant-Vazirani` | `Randomised reduction from SAT to unique-SAT with probability 1/(8n)` |
| 809 | `1b6409d5` | `Row` | `Co-NP and complementary problems` | `TAUTOLOGY is coNP-complete; NP = coNP would collapse PH` |
| 810 | `81be3809` | `Row` | `NP-intermediate candidates` | `Integer factoring, graph isomorphism, discrete logarithm, minimum circuit size problem` |


#### P14.C02 Karp-Style Reduction Chain  (leaves 811..836, 26 leaves)

| ord | key | kind | expression | Construction |
|---:|:---|:---|:---|:---|
| | | | **Core chain** | |
| 811 | `fbc678ae` | `Row` | `SAT to 3-SAT` | `Split clause (l1 or ... or lk) into (l1 or l2 or y1), (not y1 or l3 or y2), ..., (not y_(k-3) or l_(k-1) or lk); equisatisfiable, linear size` |
| 812 | `0e3bcd20` | `Row` | `3-SAT to Independent Set` | `Triangle per clause, edges between complementary literals; formula with m clauses satisfiable iff independent set of size m` |
| 813 | `420196a7` | `Row` | `Independent Set to Vertex Cover` | `S independent iff V \ S is a vertex cover; k <-> n-k` |
| 814 | `0c93a2fd` | `Row` | `Independent Set to Clique` | `Complement graph` |
| 815 | `99a585cc` | `Row` | `Vertex Cover to Set Cover` | `Elements are edges, sets are vertices' incident edges` |
| 816 | `e5d10f5a` | `Row` | `3-SAT to 3-Colouring` | `Palette triangle (T, F, B), variable edges, OR gadget of 6 vertices; satisfiable iff 3-colourable` |
| 817 | `9ea95003` | `Row` | `3-SAT to Subset Sum` | `Digits for variables and clauses in base 10 (or 7), numbers per literal and slack numbers; target digits 1 and 3` |
| 818 | `8314202f` | `Row` | `Subset Sum to Partition` | `Add numbers S+... : numbers a_i plus two extras so that total halves partition` |
| 819 | `fb3e35f1` | `Row` | `Subset Sum to Knapsack` | `Weights equal values equal a_i, capacity and target equal T` |
| 820 | `1927d2b0` | `Row` | `3-SAT to Hamiltonian cycle` | `Variable diamond chains traversed left-right or right-left, clause vertices attached; satisfiable iff Hamiltonian cycle` |
| 821 | `ca1df5cd` | `Row` | `Hamiltonian Cycle to TSP` | `Edge weights 1 and 2 with threshold n` |
| 822 | `f0540d11` | `Row` | `Hamiltonian cycle to Hamiltonian path` | `Split a vertex; equivalent` |
| 823 | `fd58a9c3` | `Row` | `3-Dimensional Matching from 3-SAT` | `Variable gadgets with rings of triples and clause triples; first Karp problem list` |
| 824 | `a74042a7` | `Row` | `3-Dimensional Matching to Exact Cover and X3C` | `X3C is exact cover by 3-sets; Subset-Sum reduces from X3C` |
| 825 | `399cc1d3` | `Row` | `Exact Cover to Subset Sum` | `Encode sets as base-(n+1) numbers` |
| 826 | `22330e81` | `Row` | `3-Partition strongly NP-complete` | `From 3DM with numbers polynomially bounded; basis for strong NP-hardness of scheduling and packing` |
| 827 | `208de955` | `Row` | `Bin Packing from Partition` | `Bin capacity S/2 with two bins decision` |
| 828 | `1f1f6802` | `Row` | `Max-Cut from 3-SAT variants` | `NAE-3SAT to Max-Cut via gadgets, cut weight threshold` |
| 829 | `5f5b5397` | `Row` | `Max-2-SAT` | `NP-hard by gadgets from 3-SAT` |
| 830 | `1263e01f` | `Row` | `Clique to Subgraph Isomorphism` | `Pattern is complete graph` |
| 831 | `9c12306e` | `Row` | `Hamiltonian Path to Longest Path` | `Longest path of length n-1` |
| 832 | `8d664eed` | `Row` | `Graph Colouring k-col` | `3-col NP-complete; 2-col in P (bipartite); k-colouring for k>=3 NP-complete` |
| 833 | `726c6ef9` | `Row` | `3-SAT variants` | `3-SAT, 4-SAT NP-complete; 2-SAT in P; 1-in-3-SAT and NAE-3-SAT NP-complete; Horn-SAT P; XOR-SAT P; planar 3-SAT NP-complete; 3-SAT with each variable in at most 3 clauses NP-complete (5-occurrence free)` |
| 834 | `9c22c508` | `Row` | `Planar versions` | `Planar Hamiltonian cycle, planar vertex cover, planar independent set NP-complete; planar 3-colouring NP-complete; planar 4-colouring trivial answer yes` |
| 835 | `bce207c3` | `Row` | `Directed and bounded-degree versions` | `Hamiltonian cycle NP-complete for cubic planar bipartite graphs; independent set for cubic graphs` |
| 836 | `1c6fc136` | `Row` | `Satisfiability variants` | `Max-SAT, Weighted Max-SAT, QBF PSPACE-complete, #SAT #P-complete, MinUNSAT` |


#### P14.C03 Standard List of NP-Complete Problems (Garey-Johnson categories)  (leaves 837..893, 57 leaves)

| ord | key | kind | expression | Statement and source |
|---:|:---|:---|:---|:---|
| | | | **Logic** | |
| 837 | `b883baf2` | `Row` | `SAT, 3-SAT, NAE-SAT` | `NP-complete; source Cook-Levin, Karp` |
| 838 | `05bff95d` | `Row` | `Circuit-SAT` | `Satisfiability of Boolean circuit; NP-complete` |
| 839 | `050104ef` | `Row` | `3-Dimensional Matching, Exact cover, X3C` | `NP-complete; Karp 1972` |
| 840 | `01efd76f` | `Row` | `Max-2-SAT and Max-Cut` | `NP-hard decision versions NP-complete` |
| | | | **Graph theory** | |
| 841 | `2dc4dbed` | `Row` | `Clique, Independent set, Vertex cover` | `Karp` |
| 842 | `4ac86fa1` | `Row` | `Hamiltonian path and cycle` | `Karp; also for planar cubic` |
| 843 | `12074d6a` | `Row` | `Graph k-colouring, k>=3` | `Karp` |
| 844 | `9b5c43da` | `Row` | `Dominating set, Total dominating set, Connected dominating set` | `NP-complete` |
| 845 | `e1ba6472` | `Row` | `Feedback vertex set and feedback arc set` | `Karp` |
| 846 | `7f74828b` | `Row` | `Steiner tree in graphs` | `Karp` |
| 847 | `bdaf3bfe` | `Row` | `Bandwidth, Cutwidth, Treewidth` | `NP-complete (treewidth: Arnborg-Corneil-Proskurowski)` |
| 848 | `2fa7a847` | `Row` | `Subgraph isomorphism, induced subgraph` | `NP-complete` |
| 849 | `08815086` | `Row` | `Longest path, longest cycle` | `NP-hard` |
| 850 | `b86316d3` | `Row` | `Partition into triangles and cliques` | `NP-complete` |
| 851 | `df289ba7` | `Row` | `Maximum cut` | `Karp` |
| 852 | `f92e778c` | `Row` | `Minimum bisection and graph partitioning` | `NP-complete` |
| 853 | `d8c4234c` | `Row` | `Minimum degree spanning tree (Standard List of NP-Complete P)` | `NP-hard; Hamiltonian path special case` |
| 854 | `e09087d0` | `Row` | `Graph isomorphism (Standard List of NP-Complete P)` | `Not known NP-complete; in quasipolynomial time` |
| 855 | `028c8634` | `Row` | `Edge dominating set, minimum maximal matching` | `NP-complete` |
| 856 | `caeefe6a` | `Row` | `Cubic planar vertex cover` | `NP-complete` |
| | | | **Sets and numbers** | |
| 857 | `96cad5a7` | `Row` | `Subset sum (Standard List of NP-Complete P)` | `Karp; weakly NP-complete` |
| 858 | `b7682ca9` | `Row` | `Partition` | `Karp` |
| 859 | `c5c609c5` | `Row` | `Knapsack decision` | `NP-complete, weakly` |
| 860 | `7e903091` | `Row` | `3-Partition` | `Strongly NP-complete` |
| 861 | `71d1f5b8` | `Row` | `Set cover, Hitting set, Set packing` | `Karp` |
| 862 | `f33143cc` | `Row` | `Integer programming 0-1` | `Karp; general ILP in NP via small certificates` |
| 863 | `416b2638` | `Row` | `Bin packing (Standard List of NP-Complete P)` | `NP-hard strongly` |
| 864 | `9ca95bf7` | `Row` | `Sum of square roots` | `Not known in NP` |
| 865 | `fec831c3` | `Row` | `Numerical matching with target sums` | `Strongly NP-complete` |
| | | | **Scheduling and sequencing** | |
| 866 | `f542ed8a` | `Row` | `Job-shop scheduling and open-shop with k>=3 machines` | `NP-complete` |
| 867 | `c60419e2` | `Row` | `Minimum makespan on identical machines P\|\|Cmax` | `Strongly NP-hard for m part of input` |
| 868 | `0ba6efd0` | `Row` | `Sequencing with release times and deadlines` | `Strongly NP-complete` |
| 869 | `79572790` | `Row` | `Weighted tardiness 1\|\|sum w_j T_j` | `Strongly NP-hard` |
| 870 | `d718e276` | `Row` | `Precedence-constrained scheduling` | `NP-complete for arbitrary m with unit tasks (Ullman)` |
| | | | **Geometry and puzzles** | |
| 871 | `65c664b0` | `Row` | `Euclidean TSP, planar Steiner tree` | `NP-hard` |
| 872 | `570528ed` | `Row` | `Minimum-weight triangulation` | `NP-hard (Mulzer-Rote)` |
| 873 | `482cc170` | `Row` | `Polygon packing, rectangle packing` | `NP-hard` |
| 874 | `d11e22bf` | `Row` | `Sudoku, Latin square completion` | `NP-complete (generalised n x n)` |
| 875 | `3c471d77` | `Row` | `Minesweeper consistency` | `NP-complete (Kaye)` |
| 876 | `f5d0a0c9` | `Row` | `Tetris, Super Mario Bros., Candy Crush` | `NP-hard` |
| 877 | `eebf8eec` | `Row` | `Generalised Rubik's cube` | `Optimal solution NP-hard (Demaine et al.)` |
| 878 | `7b67ced2` | `Row` | `Nonogram` | `NP-complete` |
| | | | **Algebra and number theory** | |
| 879 | `dd01a892` | `Row` | `Quadratic Diophantine equations ax**2+by=c` | `NP-complete (Manders-Adleman)` |
| 880 | `95763a7b` | `Row` | `Integer factorisation` | `In NP and coNP, not known complete` |
| 881 | `7443352a` | `Row` | `Polynomial system solving over F_2 (MQ)` | `NP-complete; basis for multivariate cryptography` |
| 882 | `e33ed9c3` | `Row` | `Shortest vector problem` | `NP-hard under randomised reductions (Ajtai)` |
| 883 | `acfdc27a` | `Row` | `Closest vector problem` | `NP-hard` |
| 884 | `d18ec980` | `Row` | `Hilbert-type problems` | `Hilbert's 10th undecidable` |
| 885 | `b0b434a8` | `Row` | `Matrix and tensor problems` | `Tensor rank over Q NP-hard (Hastad); matrix permanent #P-complete` |
| | | | **Databases and automata** | |
| 886 | `433d3be7` | `Row` | `Conjunctive query containment` | `NP-complete (Chandra-Merlin)` |
| 887 | `1855f1e7` | `Row` | `Regular expression equivalence with squaring` | `EXPSPACE-complete` |
| 888 | `94749457` | `Row` | `NFA minimisation` | `PSPACE-complete (and NP-hard for DFA to minimal NFA)` |
| 889 | `10284028` | `Row` | `Shortest common supersequence` | `NP-complete` |
| 890 | `aac1bee2` | `Row` | `Longest common subsequence of k strings, k variable` | `NP-complete (Maier)` |
| | | | **Optimisation versions** | |
| 891 | `f94108b0` | `Row` | `TSP optimisation` | `NP-hard, decision NP-complete` |
| 892 | `985ef52f` | `Row` | `Max independent set` | `NP-hard to approximate within n**(1-eps)` |
| 893 | `84ef2629` | `Row` | `Min-sum set cover and k-median` | `NP-hard, approximable` |


### Part P15 — GEOMETRIC AND PARALLEL ALGORITHMS  (leaves 894..949)


#### P15.C01 Computational Geometry Costs  (leaves 894..922, 29 leaves)

| ord | key | kind | expression | Complexity and conditions |
|---:|:---|:---|:---|:---|
| | | | **Planar problems** | |
| 894 | `016ce48f` | `Row` | `Convex hull 2D` | `Theta(n log n) comparison-based (sorting reduction); Graham scan, Andrew monotone chain O(n log n) after sorting; Jarvis march O(nh); Chan O(n log h)` |
| 895 | `536b270e` | `Row` | `Convex hull 3D` | `Theta(n log n); randomised incremental expected O(n log n); output size O(n) facets` |
| 896 | `4f018b91` | `Row` | `Convex hull dimension d` | `Output size Theta(n**floor(d/2)) (upper bound theorem); Chazelle optimal O(n log n + n**floor(d/2))` |
| 897 | `96296e0a` | `Row` | `Closest pair of points` | `Theta(n log n) algebraic decision tree; randomised expected O(n) (Rabin, Khuller-Matias, Golin et al.)` |
| 898 | `41e7f6fb` | `Row` | `Segment intersection reporting` | `Bentley-Ottmann O((n+k) log n); Chazelle-Edelsbrunner O(n log n + k); k up to O(n**2)` |
| 899 | `d04c1dc5` | `Row` | `Line-segment intersection detection` | `Shamos-Hoey O(n log n)` |
| 900 | `b780a9b5` | `Row` | `Voronoi diagram and Delaunay triangulation` | `O(n log n) by Fortune sweep or divide and conquer; complexity O(n) edges; Theta(n log n) lower bound via sorting` |
| 901 | `19570eeb` | `Row` | `Delaunay in dimension d` | `O(n**ceil(d/2)) worst-case size` |
| 902 | `41aaa58d` | `Row` | `Triangulation of polygon` | `Chazelle linear time O(n); practical ear clipping O(n**2), sweep O(n log n)` |
| 903 | `ae16fc84` | `Row` | `Art gallery theorem` | `floor(n/3) guards suffice and sometimes needed for simple polygon with n vertices (Chvatal, Fisk); minimising guards is NP-hard` |
| 904 | `bf5fc72a` | `Row` | `Point location` | `O(log n) query, O(n) space (Kirkpatrick, trapezoidal map, persistent search trees)` |
| 905 | `1e45e566` | `Row` | `Range searching` | `Orthogonal 2D: range tree O(log n + k), O(n log n) space; simplex range searching O(n**(1-1/d)) with linear space (Chan)` |
| 906 | `9487a954` | `Row` | `Nearest neighbour exact in dimension d` | `Voronoi diagrams give O(log n) in 2D; curse of dimension: O(n) practical beyond about d=20` |
| 907 | `4772c3ce` | `Row` | `Smallest enclosing circle` | `Welzl's randomised algorithm expected O(n), deterministic Megiddo O(n)` |
| 908 | `45f5a1f1` | `Row` | `Diameter of point set` | `2D Theta(n log n) by hull plus rotating calipers; 3D O(n log n) randomised; approximations in near-linear time` |
| 909 | `f0e9681e` | `Row` | `Rotating calipers` | `O(n) after hull for width, diameter, minimum-area rectangle` |
| 910 | `32fdac84` | `Row` | `Linear programming in fixed dimension` | `Megiddo O(n) for fixed d (constant 2**2**d), Seidel O(d! n), Matousek-Sharir-Welzl subexponential expected` |
| 911 | `7cb9dcd6` | `Row` | `Minkowski sum` | `Convex polygons of m and n vertices in O(m+n); nonconvex in O((mn)**2) worst-case complexity` |
| 912 | `79acc0f0` | `Row` | `Arrangements of lines` | `Theta(n**2) vertices, edges, faces; constructed in optimal O(n**2) (Edelsbrunner et al.)` |
| 913 | `34b5fd42` | `Row` | `Visibility graph shortest path` | `O(n**2) via visibility graph or O(n log n) by continuous Dijkstra (Hershberger-Suri)` |
| 914 | `d1fce57b` | `Row` | `Epsilon-nets and VC-dimension` | `Net of size O((d/eps) log(1/eps)); lower bound Omega((d/eps) log(1/eps)) for general set systems (Pach-Woeginger)` |
| 915 | `d615f162` | `Row` | `Hardness in computational geometry` | `3SUM-hard: collinearity, point on 3 lines; Euclidean TSP NP-hard; minimum weight triangulation NP-hard` |
| 916 | `3726b39c` | `Row` | `Geometric spanners` | `Theta graphs and Yao graphs give stretch 1+eps with O(n/eps**(d-1)) edges; greedy spanner has O(n) edges for fixed eps` |
| 917 | `6222faf6` | `Row` | `Well-separated pair decomposition` | `O(n) pairs (s=constant), builds approximate nearest-neighbour, spanners, MST in O(n log n) (Callahan-Kosaraju)` |
| 918 | `cf558ff9` | `Row` | `Euclidean MST` | `Theta(n log n) via Delaunay triangulation in plane; subquadratic in higher dimension (Yao, Agarwal et al.)` |
| 919 | `8b33aa39` | `Row` | `Delaunay properties` | `Empty circumcircle property; maximises minimum angle among triangulations; contains the EMST, Gabriel graph and relative neighbourhood graph` |
| 920 | `e7bad203` | `Row` | `Minimum enclosing ball in high dimension` | `SOCP O(n d); approximate (1+eps) in O(nd/eps) (Badoiu-Clarkson core-sets)` |
| 921 | `4a5c0584` | `Row` | `Core-sets` | `Epsilon core-sets of size O(1/eps) for minimum enclosing ball, O(1/eps**((d-1)/2)) for width/diameter` |
| 922 | `f98d82b5` | `Row` | `Frechet distance` | `O(n**2 log n) (Alt-Godau), no strongly subquadratic under SETH (Bringmann)` |


#### P15.C02 Parallel and Distributed Algorithm Costs  (leaves 923..949, 27 leaves)

| ord | key | kind | expression | Cost in PRAM or work-span model |
|---:|:---|:---|:---|:---|
| | | | **PRAM algorithms** | |
| 923 | `1be2a2f5` | `Row` | `Prefix sums (scan)` | `Work O(n), span O(log n) (Blelloch up-sweep and down-sweep); n/2 + n/4 + ... adds; Hillis-Steele has work O(n log n), span O(log n)` |
| 924 | `e8398d0f` | `Row` | `Parallel reduction` | `Work O(n), span O(log n)` |
| 925 | `ab87d18d` | `Row` | `List ranking` | `Pointer jumping O(log n) steps with n processors (work n log n); optimal work O(n) by Cole-Vishkin, O(log n) with n/log n processors` |
| 926 | `79554e8d` | `Row` | `Parallel merge sort (Parallel and Distributed Algor)` | `Work O(n log n), span O(log**2 n) or Cole's O(log n) with n processors` |
| 927 | `59507ad5` | `Row` | `Parallel samplesort and bitonic sort` | `Bitonic: O(log**2 n) depth on n/2 comparators` |
| 928 | `e0639ec1` | `Row` | `Parallel quicksort` | `Expected span O(log**2 n) with parallel partition via scan` |
| 929 | `3c69f844` | `Row` | `Connected components` | `Shiloach-Vishkin O(log n) CRCW time, O((n+m) log n) work; randomised optimal O(n+m) work (Karger-Klein-Tarjan)` |
| 930 | `ee30a643` | `Row` | `Parallel BFS` | `Work O(m + n), depth O(D log n) with D the diameter; direction-optimising BFS switches bottom-up on large frontiers` |
| 931 | `03326068` | `Row` | `Parallel matrix multiplication (Parallel and Distributed Algor)` | `Span O(log n) with n**3 / log n processors (CREW)` |
| 932 | `b57a66ee` | `Row` | `Parallel FFT` | `Span O(log n), work O(n log n); binary-exchange and transpose algorithms communication analysis` |
| 933 | `6cc78111` | `Row` | `Parallel maximal independent set` | `Luby randomised O(log n) rounds, work O(m) per round` |
| 934 | `664293d4` | `Row` | `Parallel maximal matching` | `Israeli-Itai randomised O(log n) rounds` |
| 935 | `661fe918` | `Row` | `NC and P-completeness` | `Problems in NC have polylog span with poly work; P-complete problems (circuit value, DFS order lexicographic, Horn-SAT) believed inherently sequential` |
| 936 | `20baab3c` | `Row` | `Brent's theorem` | `Time with p processors T_p <= W/p + D; efficient when p <= W/D` |
| 937 | `b7d04602` | `Row` | `Amdahl's law` | `Speedup <= 1/(s + (1-s)/p) with sequential fraction s; Gustafson scaled speedup s + p(1-s)` |
| 938 | `ec89152d` | `Row` | `Work stealing` | `Randomised stealing runs in expected T_1/p + O(T_inf) with O(p T_inf) steal attempts (Blumofe-Leiserson)` |
| 939 | `09cf20ab` | `Row` | `Isoefficiency` | `Problem size W must grow as f(p) to keep efficiency; sum reduction on p processors requires W = Theta(p log p)` |
| 940 | `f8270103` | `Row` | `BSP model` | `Superstep cost w + g h + l; algorithms analysed by supersteps S, work and communication volume` |
| 941 | `f8561ae9` | `Row` | `LogP and LogGP` | `Latency L, overhead o, gap g, processors P; broadcast optimal schedules Fibonacci-like (Karp et al.)` |
| 942 | `50071983` | `Row` | `MapReduce and MPC model` | `Rounds with memory s = O(n**delta) per machine; connectivity in O(log D) rounds, sorting in O(1/delta) rounds` |
| 943 | `df521e58` | `Row` | `Distributed models` | `LOCAL: time = rounds with unbounded messages; CONGEST: O(log n)-bit messages; MIS O(log n) rounds randomised (Luby), O(log**2 n) deterministic; colouring Delta+1 in O(Delta + log* n)` |
| 944 | `ba7cc447` | `Row` | `Cole-Vishkin colouring` | `3-colouring of a ring/oriented tree in O(log* n) rounds; matching lower bound Omega(log* n) (Linial)` |
| 945 | `15cccf97` | `Row` | `Leader election and consensus` | `Ring O(n log n) messages (Hirschberg-Sinclair), Omega(n log n) lower bound; FLP impossibility of asynchronous deterministic consensus with one crash` |
| 946 | `c1d9ba11` | `Row` | `Byzantine agreement` | `Needs n >= 3f+1 processes and f+1 rounds (deterministic)` |
| 947 | `32b5eb4b` | `Row` | `Communication-avoiding algorithms` | `Lower bounds Omega(flops / sqrt(M)) words moved (Hong-Kung, Irony-Toledo-Tiskin) matched by blocked/2.5D/3D algorithms` |
| 948 | `e3390008` | `Row` | `GPU algorithm costs` | `Scan, reduce, sort (radix) and histogram are memory-bound at 70-90 percent of peak bandwidth; warp-level shuffle reductions O(log 32) steps` |
| 949 | `f0287854` | `Row` | `Tensor-core and systolic cost` | `Matrix multiply peak with mixed precision; arithmetic intensity 2n/3 flops per word for n x n tiles` |


### Part P16 — CACHE-OBLIVIOUS AND EXTERNAL MEMORY  (leaves 950..983)


#### P16.C01 External Memory and Cache-Oblivious Bounds  (leaves 950..983, 34 leaves)

| ord | key | kind | expression | I/O complexity |
|---:|:---|:---|:---|:---|
| | | | **Basic bounds** | |
| 950 | `6d148508` | `Row` | `Scan` | `Theta(N/B) I/Os; permuting Theta(min(N, (N/B) log_(M/B) (N/B)))` |
| 951 | `afaef1ef` | `Row` | `Sorting` | `Theta((N/B) log_(M/B) (N/B)) = sort(N); lower bound by Aggarwal-Vitter; tight for merge sort with (M/B)-way merging` |
| 952 | `8c5ceb17` | `Row` | `Searching` | `Theta(log_B N) with B-trees; lower bound from decision-tree argument with B-way comparisons` |
| 953 | `257efa89` | `Row` | `Matrix transposition` | `Cache-oblivious recursive transposition of an n x n matrix incurs O(1 + n**2/B) misses under the tall-cache assumption M = Omega(B**2) (Frigo et al.); row-by-row access incurs Theta(n**2) misses for large n` |
| 954 | `f180ed4e` | `Row` | `Matrix multiplication` | `Blocked O(n**3/(B sqrt M)) (Hong-Kung bound Omega(n**3/(B sqrt M))); cache-oblivious recursive achieves it with tall cache` |
| 955 | `43e3e53b` | `Row` | `FFT` | `Theta((N/B) log_(M/B) (N/B)); cache-oblivious funnel-like six-step FFT (Frigo et al.)` |
| 956 | `310aa955` | `Row` | `Funnelsort` | `Cache-oblivious optimal sorting with k-funnel of O(k**2) space incurring O((k**3/B) log_M k) I/Os; needs tall cache M = Omega(B**(1+eps))` |
| 957 | `bd0fabb6` | `Row` | `Distribution sort (oblivious)` | `sqrt(n)-way recursive distribution with bucket splitting: optimal with tall cache` |
| 958 | `18026011` | `Row` | `Cache-oblivious B-tree` | `O(log_B N) search with van Emde Boas layout (Bender-Demaine-Farach-Colton); packed memory array for updates` |
| 959 | `9319e83a` | `Row` | `van Emde Boas layout` | `Recursive layout of a complete binary tree: height h tree split at h/2, top and bottom subtrees stored contiguously; each root-leaf path touches O(log_B N) blocks` |
| 960 | `0a58f15b` | `Row` | `Packed memory array` | `Maintains sorted order with O(log**2 N) amortised element moves per insert, O(1 + log**2 N/B) I/Os` |
| 961 | `0ef4f5d5` | `Row` | `Priority queues` | `External: buffer trees amortised O((1/B) log_(M/B) (N/B)) per operation (Arge); cache-oblivious priority queue (Arge et al., Brodal-Fagerberg) same bound` |
| 962 | `c6380024` | `Row` | `External graph algorithms` | `List ranking O(sort(N)) I/Os; BFS O(V + sort(E)) (Munagala-Ranade); connected components and MST O(sort(E) log(V/M))-type bounds; DFS has no known O(sort(E)) bound` |
| 963 | `72fd6d5f` | `Row` | `Buffer tree technique` | `Batch operations through internal nodes lazily: sort(N) for batched dictionary and priority queue operations` |
| 964 | `994fa273` | `Row` | `Time-forward processing` | `Evaluate DAG circuits in O(sort(N)) I/Os with external priority queue` |
| 965 | `e2ef7fa7` | `Row` | `Tall cache assumption` | `M >= B**2; Brodal-Fagerberg: cache-oblivious sorting optimal needs tall cache (impossibility without it)` |
| 966 | `cbc6d332` | `Row` | `Ideal-cache model` | `Fully associative, optimal replacement; LRU with cache of size 2M differs by factor 2 (Sleator-Tarjan) so bounds transfer with constant factor loss` |
| 967 | `cfc7592a` | `Row` | `Regularity condition` | `Q(n; M, B) = O(Q(n; 2M, B)) allows simulation of ideal cache by LRU with constant factor` |
| 968 | `d97b3df4` | `Row` | `Cache-oblivious stencil` | `Frigo-Strumpen trapezoidal decomposition: O(N T/(B M**(1/d))) misses for d-dimensional stencils` |
| 969 | `5de16f27` | `Row` | `Cache-oblivious LCS and DP` | `Recursive divide of DP table in quadrants: O(nm/(B M)) misses; Chowdhury-Ramachandran for Floyd-Warshall, Gaussian elimination (GEP)` |
| 970 | `e428e461` | `Row` | `Cache-oblivious algorithms catalog` | `Matrix multiply, transpose, FFT, sort, B-tree, priority queue, LU, stencils, string matching, shortest paths` |
| 971 | `907fa31b` | `Row` | `Cache-aware tuning` | `Blocking tile b = sqrt(M/3) for matmul; padding to avoid conflict misses (stride powers of two)` |
| 972 | `628d6bab` | `Row` | `Cache associativity` | `Direct-mapped conflicts: strides multiple of cache size / associativity thrash; array padding by one line cures` |
| 973 | `443b8746` | `Row` | `TLB and virtual memory` | `Pages of 4 KiB/2 MiB: TLB misses add to cache misses; huge pages cut TLB misses for large working sets` |
| 974 | `52724416` | `Row` | `NUMA` | `Remote access latency about 1.5-2x local; first-touch placement; interleave for bandwidth-bound` |
| 975 | `eb44ee22` | `Row` | `Roofline model` | `Attainable perf = min(peak flops, intensity x bandwidth); machine balance = peak flops / bandwidth` |
| 976 | `c66843ef` | `Row` | `Sorting on disk` | `Number of passes ceil(log_(M/B - 1) (N/M)); two passes enough if N <= M**2/B` |
| 977 | `de4c51e3` | `Row` | `Replacement selection` | `Initial runs average 2M on random data, one pass on sorted input` |
| 978 | `e31aab8c` | `Row` | `Hashing in external memory` | `Extendible hashing and linear hashing: 1-2 I/Os per lookup; directory doubles at overflow` |
| 979 | `35f1f47c` | `Row` | `Bloom filters in LSM` | `Skip disk lookups for absent keys; false-positive rate 1% needs about 9.6 bits per key` |
| 980 | `972f3b90` | `Row` | `Cache-oblivious lower bounds` | `Brodal-Fagerberg: no cache-oblivious algorithm can match optimal I/O sorting without tall cache; separation between cache-aware and cache-oblivious dictionaries for tradeoffs` |
| 981 | `044c1058` | `Row` | `Streaming with limited memory` | `One-pass algorithms use o(N) memory; sorting-based external algorithms require Omega(sort(N))` |
| 982 | `69518974` | `Row` | `Parallel disk model` | `D disks: scan N/(DB), sort (N/(DB)) log_(M/B) (N/B) (Vitter-Shriver); randomised striping` |
| 983 | `f766e795` | `Row` | `Write-efficient (asymmetric) models` | `Reads cost 1 and writes cost omega >> 1 (non-volatile memory); algorithms trade extra reads for fewer writes (Blelloch et al.)` |


### Part P17 — FALLBACK AND APPROXIMATION METHODS: ALGORITHM ANALYSIS  (leaves 984..1134)


#### P17.C01 Decision Criteria When Exact or Optimal Algorithms Are Infeasible  (leaves 984..995, 12 leaves)

| ord | key | kind | expression | Method to use |
|---:|:---|:---|:---|:---|
| | | | **Choosing the route** | |
| 984 | `d9fb2f45` | `Row` | `Problem in P but n**2 or n**3 too slow` | `Check conditional lower bounds (SETH, APSP, 3SUM, OMv); if tight, use approximation (1+eps in O~(n/eps)), sparsification, sampling, or exploit structure (bounded weights, low rank, sparsity, planarity)` |
| 985 | `01600e52` | `Row` | `NP-hard, small structural parameter` | `Fixed-parameter route: kernel then branching or DP over tree decomposition; diagnostic: measure treewidth by min-fill or min-degree heuristic, vertex cover size, feedback vertex set, solution size` |
| 986 | `84abdda7` | `Row` | `NP-hard with weights and a pseudo-polynomial DP` | `Scale and round to an FPTAS: error eps OPT in time poly(n,1/eps); applies only if no strong NP-hardness` |
| 987 | `b820f33f` | `Row` | `NP-hard, geometric or planar` | `PTAS by quadtree shifting (Arora) or Baker layering; practical constant: time 2**O(1/eps) n, use eps >= 0.1 only; otherwise local search` |
| 988 | `e5c0e513` | `Row` | `NP-hard, metric with known constant ratio` | `Use the ratio algorithm as initialiser then local search (2-opt/Or-opt, Lin-Kernighan); ratio is worst-case, observed gap 1-5 percent` |
| 989 | `7877e8c0` | `Row` | `Hard to approximate (n**(1-eps) clique, colouring)` | `Use exact exponential algorithms on subproblems, SAT/ILP solvers with learning, or heuristics without guarantees with certified bounds from relaxations` |
| 990 | `fa4d572b` | `Row` | `Needed answer is a statistic of huge data` | `Sampling or sketching: error eps with probability 1-delta in O(eps**-2 log(1/delta)) space or samples` |
| 991 | `0b4b069a` | `Row` | `Predicting the cost before running` | `Time a small instance family, fit log-log slope; compare slope with predicted exponent; residual outside 15 percent signals cache or branching effects` |
| 992 | `f9fc3d87` | `Row` | `Anytime requirement` | `Iterative improvement with certified lower bound (dual, LP, Lagrangian) so the gap is reported at every stop` |
| 993 | `91936fd5` | `Row` | `Optimality certificate wanted` | `Branch-and-bound with LP/SDP relaxation, or Lagrangian bound; dual bound proves gap; gap closing rates depend on integrality gap` |
| 994 | `a3fb8105` | `Row` | `Exponential algorithm base too large` | `Reduce base by measure-and-conquer branching analysis, preprocessing reductions (degree-1, domination, crown), or randomised O*(1.3**n) algorithms` |
| 995 | `ffd840cb` | `Row` | `Test for reduction safety` | `Apply data reduction rules exhaustively; check each rule is safe by brute force on all graphs up to 8 vertices` |


#### P17.C02 Approximation Schemes and Rounding with Constants  (leaves 996..1017, 22 leaves)

| ord | key | kind | expression | Order law, constants, failure mode |
|---:|:---|:---|:---|:---|
| | | | **FPTAS recipes** | |
| 996 | `4c338ccf` | `Row` | `Knapsack FPTAS (profit scaling)` | `K = eps v_max / n; value v_i/K rounded down; DP over profit O(n**2 / eps) time; error <= eps OPT; failure: dense profits with v_max huge relative to total value make n**2/eps memory large, use Lawler variant O(n log(1/eps) + 1/eps**2)` |
| 997 | `91ecfd20` | `Row` | `Subset sum FPTAS (trimming)` | `Keep list trimmed with delta = eps/(2n): each element within factor (1+delta) of neighbour; O(n**2 log T / eps) time, list size O((n/eps) log T)` |
| 998 | `068a9d6f` | `Row` | `Bin packing asymptotic scheme` | `Linear grouping and rounding: OPT(1+eps) + O(1/eps**2) bins (Fernandez de la Vega-Lueker); Karmarkar-Karp OPT + O(log**2 OPT) via configuration LP column generation` |
| 999 | `35aa4b43` | `Row` | `Scheduling PTAS (Hochbaum-Shmoys)` | `Dual approximation: binary search target T, big jobs rounded to multiples eps T and packed by DP over configurations (1/eps)**(1/eps**2) states; run time double-exponential in 1/eps, use only eps >= 0.2` |
| 1000 | `d11b4802` | `Row` | `Euclidean TSP PTAS (Arora)` | `Randomly shifted quadtree, portals m = O(log n/eps) per cell side, DP over crossing patterns: (1+eps) in n (log n)**O(1/eps) time; constants huge, practical only via Lin-Kernighan variants` |
| 1001 | `de9d8037` | `Row` | `Maximum cut in dense graphs (Approximation Schemes and Roun)` | `Sampling PTAS (Arora-Karger-Karpinski): n**O(1/eps**2) time; replace by SDP rounding for general graphs` |
| 1002 | `e63041ad` | `Row` | `Planar independent set PTAS (Baker)` | `Delete every k-th BFS layer (k = 1/eps), solve exactly on treewidth <= 3k components; loses <= OPT/k; time 8**k n` |
| 1003 | `19bbecfb` | `Row` | `EPTAS via enumeration of large items` | `f(1/eps) n**c with f = 2**O((1/eps) log**3 (1/eps)) for makespan (Jansen); makes eps small feasible` |
| | | | **LP and SDP rounding** | |
| 1004 | `1c96eb85` | `Row` | `Randomised rounding of set cover` | `Include each set independently with probability min(1, x_S ln n), repeat O(1) rounds and patch uncovered elements: O(log n) ratio in expectation; derandomise by conditional expectation` |
| 1005 | `7f5de4c9` | `Row` | `LP rounding of vertex cover` | `x_v >= 1/2 round up gives 2-approx; half-integrality (Nemhauser-Trotter) persistent: variables at 0 or 1 are optimal` |
| 1006 | `ffc1922a` | `Row` | `Primal-dual (Agrawal-Klein-Ravi, Goemans-Williamson)` | `Steiner forest and prize-collecting problems: 2 - 1/(n-1) ratio, time O(n**2 log n); needs reverse-delete cleanup` |
| 1007 | `bcb6cb8d` | `Row` | `Pipage and swap rounding` | `Round fractional point in matroid base polytope keeping cardinality: 1-1/e for submodular maximisation (continuous greedy); needs multilinear extension sampled to eps accuracy, O(n**8) naive time` |
| 1008 | `3599bb8d` | `Row` | `Iterative rounding (Approximation Schemes and Roun)` | `Extreme points of LP with at most n non-zero variables; constant factor for survivable network design (Jain 2), additive +1 for bounded-degree MST (Singh-Lau)` |
| 1009 | `9a381ea3` | `Row` | `Multiplicative weights for covering LPs` | `(1+eps)-approximate packing or covering LP in O(m log m / eps**2) (Plotkin-Shmoys-Tardos, Young); width-independent versions` |
| 1010 | `17ef1d79` | `Row` | `Fractional packing and Garg-Konemann` | `Multicommodity flow within (1+eps) using O(m eps**-2 log m) shortest path computations; no LP solve` |
| 1011 | `f5e34ebd` | `Row` | `Matrix multiplicative weights and SDP` | `MMW solves SDP relaxations in near-linear time to (1+eps) (Arora-Kale), used for sparsest cut and max-cut; gaps appear when SDP is not tight` |
| 1012 | `09cebea2` | `Row` | `Lasserre/SoS hierarchy as stronger relaxation` | `Level d costs n**O(d); integrality gaps shrink; use for dense/structured instances; fails on knapsack cover-type gaps for small d` |
| 1013 | `f493f00d` | `Row` | `Rounding with LP duality certificates` | `Dual solution gives lower bound; ratio observed = primal/dual, print it; gap > ratio claimed indicates bug` |
| 1014 | `376aefb0` | `Row` | `Metric embedding for approximation` | `Bourgain O(log n) distortion embedding into l1 (n log n dimensions); FRT tree embedding expected O(log n) distortion; used for k-median and group Steiner` |
| 1015 | `94a929b8` | `Row` | `Tree-metric DP` | `Solve on a random FRT/Bartal tree exactly; expected cost within O(log n) of optimum for problems monotone in metric` |
| 1016 | `f331d960` | `Row` | `Low-stretch spanning trees` | `Average stretch O(log n log log n) (Abraham-Neiman); basis for near-linear Laplacian solvers` |
| 1017 | `ab71945f` | `Row` | `Cut and spectral sparsification` | `Benczur-Karger cut sparsifier O(n log n / eps**2) edges; BSS spectral sparsifier O(n / eps**2) edges (deterministic poly time); effective-resistance sampling in near-linear time` |


#### P17.C03 Heuristics and Metaheuristics with Guarantees or Diagnostics  (leaves 1018..1042, 25 leaves)

| ord | key | kind | expression | Statement and failure mode |
|---:|:---|:---|:---|:---|
| | | | **Local search with guarantees** | |
| 1018 | `a99ccc45` | `Row` | `Local search for k-median` | `p-swap local search: ratio 3 + 2/p (Arya et al.); time n**O(p) per improvement round` |
| 1019 | `2669a948` | `Row` | `Local search k-means (Kanungo et al.)` | `9 + eps via single swap with candidate centres; practical k-means++ seeding gives O(log k) expected ratio; failure: Lloyd stalls at local minima` |
| 1020 | `bf6d0bb4` | `Row` | `Local search for set packing` | `Hurkens-Schrijver t-improvements: ratio k/2 + eps for k-set packing, n**O(t) time` |
| 1021 | `302a4daa` | `Row` | `Local search for max-cut` | `Flip any improving vertex until none: cut >= m/2 (1/2 approx); at most m flips unweighted, exponentially many possible with weights` |
| 1022 | `c020a9e9` | `Row` | `2-opt and Or-opt for TSP` | `Euclidean 2-opt local optima within O(log n) of optimum (Chandra-Karloff-Tovey), about 5 percent above optimum on random uniform; neighbour lists plus don't-look bits make each pass near O(n)` |
| 1023 | `7623dad8` | `Row` | `Lin-Kernighan-Helsgaun` | `5-opt moves with alpha-nearness candidate sets (5 neighbours); within about 1 percent of optimum on 100k-city instances in minutes` |
| 1024 | `8be2231d` | `Row` | `Concorde / branch-and-cut TSP` | `Exact solutions to millions of vertices for special instances; LP bound Held-Karp within 0.7-0.8 percent of optimum on random Euclidean` |
| 1025 | `78feabca` | `Row` | `Simulated annealing` | `Converges to a global optimum with logarithmic cooling T_k = c/ln k (Hajek, c >= depth of deepest local minimum); in practice geometric cooling alpha = 0.95-0.999, reheats; failure: freezing, poor c` |
| 1026 | `6c80e2f1` | `Row` | `Tabu search and iterated local search` | `Memory or perturbation to escape local minima; no worst-case ratio; diagnose by plateau width and restart-yield curve` |
| 1027 | `ff59af00` | `Row` | `Genetic algorithms and evolutionary runtime analysis` | `Expected runtime Theta(n log n) for (1+1) EA on OneMax, Theta(n**n) on Trap; Droste-Jansen-Wegener tools: fitness-level method, drift analysis` |
| 1028 | `2d5c7006` | `Row` | `Drift analysis` | `Multiplicative drift: if E[X_t - X_(t+1) \| X_t] >= delta X_t then E[T] <= (1 + ln(X_0/x_min))/delta; additive and variable drift theorems` |
| 1029 | `ec7ab8e1` | `Row` | `Ant colony and particle swarm` | `Runtime bounds exist for simple pseudo-Boolean functions; practical but no general guarantee` |
| 1030 | `f17a6a92` | `Row` | `Beam search` | `Width w keeps top-w partial solutions: O(w b d) time; not complete or optimal; diversity via stochastic beams` |
| 1031 | `17d8e464` | `Row` | `GRASP` | `Greedy randomised construction (restricted candidate list alpha) plus local search, iterated; time to target distribution is shifted exponential, test by run-time distribution plots` |
| 1032 | `b808ac49` | `Row` | `Large neighbourhood search` | `Destroy-and-repair with ILP/CP repair; effective for vehicle routing (up to 10**4 customers)` |
| 1033 | `2ca8b7cd` | `Row` | `SAT solving: CDCL` | `Conflict-driven clause learning with VSIDS, restarts (Luby or glucose-style), phase saving: handles 10**6-10**8 variables on structured instances; exponential on random hard 3-SAT near ratio 4.267 and pigeonhole` |
| 1034 | `cbf47b87` | `Row` | `Survey propagation and WalkSAT` | `Local search for random k-SAT near threshold; probSAT with polynomial break-probability; fails on structured instances` |
| 1035 | `7da89d68` | `Row` | `Phase transitions` | `Random 3-SAT threshold alpha_c about 4.267 clauses per variable; hardest instances cluster there; difficulty peaks, diagnose by satisfiable fraction` |
| 1036 | `3eb5e2fa` | `Row` | `Constraint propagation and CP search` | `Arc-consistency AC-3 O(e d**3), AC-2001 O(e d**2); dom/wdeg heuristics; nogood learning` |
| 1037 | `b7d5a2a5` | `Row` | `ILP branch-and-cut` | `Cuts (Gomory, MIR, cover, clique) tighten LP; best-bound search; presolve and conflict analysis; gap tolerance 1e-4; exponential worst case, solved to optimality on structured n up to 10**5` |
| 1038 | `1da95635` | `Row` | `Column generation and Dantzig-Wolfe` | `Pricing subproblem generates improving columns; stabilisation (dual smoothing, in-out) needed; LP bound strictly stronger than compact LP for cutting stock` |
| 1039 | `8128a4a0` | `Row` | `Lagrangian relaxation` | `Subgradient step size s_k = (UB - L_k)/\|g\|**2 times theta in (0,2); converges O(1/eps**2) iterations; bundle methods faster` |
| 1040 | `17851220` | `Row` | `Dynamic programming with state-space relaxation` | `Replace exact state by ng-route or dominance-pruned labels; labelling algorithms with bidirectional extension halve label counts` |
| 1041 | `499240f7` | `Row` | `Bounded-suboptimality search` | `Weighted A* (f = g + w h) returns solution within w of optimal, expansions drop exponentially in w; focal search, ARA* anytime` |
| 1042 | `21de9e94` | `Row` | `Monte Carlo and randomised greedy` | `Repeated randomised greedy constructs with best-of-m selection; guarantee improves as 1-(1-p)**m for success probability p per trial` |


#### P17.C04 FPT, Kernel and Exact Exponential Practice  (leaves 1043..1061, 19 leaves)

| ord | key | kind | expression | Cost law and practical notes |
|---:|:---|:---|:---|:---|
| | | | **Reduction and kernelisation** | |
| 1043 | `2c908230` | `Row` | `Vertex cover reductions` | `Degree-0/1/2 folding, domination, crown decomposition, LP (Nemhauser-Trotter) kernel to <= 2k vertices; implemented in solvers (Akiba-Iwata branch-and-reduce) solving 10**6 vertex sparse graphs` |
| 1044 | `bd2f29cb` | `Row` | `Crown decomposition` | `Crown (I, H, J) with matching saturating H gives k-Vertex-cover kernel 3k; LP-based 2k; time O(m sqrt n)` |
| 1045 | `799e044a` | `Row` | `Sunflower lemma` | `Family of > (p-1)**k k! sets of size <= k contains a sunflower with p petals; d-hitting set kernel O(k**d) (Abu-Khzam)` |
| 1046 | `078be542` | `Row` | `Expansion lemma` | `Bipartite graph with matching saturation yields q-expansion; kernels for Max-Internal spanning tree and feedback vertex set (Thomasse O(k**2))` |
| 1047 | `99137928` | `Row` | `Protrusion replacement` | `Replace bounded-treewidth boundary-small regions: linear kernels on planar and H-minor-free graphs (Bodlaender et al.)` |
| 1048 | `a247839c` | `Row` | `Branch-and-reduce with measure and conquer` | `Weighted measure (n_3, n_4 degrees) refines analysis: independent set O*(1.2210**n) improved to O*(1.1996**n); tight analyses via quasi-convex programs` |
| 1049 | `400a8c49` | `Row` | `Dynamic programming over tree decompositions` | `Cost f(k) n with f = 2**k (independent set), 3**k (dominating set), k**O(k) (Hamiltonian cycle naive) vs 2**O(k) (cut and count, Cygan et al.)` |
| 1050 | `ba878e2b` | `Row` | `Cut and count` | `Randomised 2**O(k) n for connectivity problems (Steiner tree 3**k n, Hamiltonian cycle 4**k n, FVS 3**k n); isolation lemma weights; failure probability 1/2 per run` |
| 1051 | `88bd4d19` | `Row` | `Rank-based approach` | `Deterministic 2**O(k) via Gaussian elimination over F_2 for connectivity DP (Bodlaender et al.)` |
| 1052 | `a72eeeda` | `Row` | `Treewidth heuristics` | `Min-fill, min-degree and separator-based upper bounds, QuickBB / PACE solvers; exact for up to about 50 vertices of treewidth 10` |
| 1053 | `d7c9bcfe` | `Row` | `Branchwidth and clique-width` | `Courcelle with clique-width (MSO1) f(cw) n; computing cw NP-hard, rank-width 3-approx algorithm (Oum-Seymour) exponential` |
| 1054 | `b3fea2ac` | `Row` | `Colour coding derandomisation` | `Naor-Schulman-Srinivasan splitters: 2**O(k) log n deterministic family of size e**k k**O(log k) log n` |
| 1055 | `a9ff796a` | `Row` | `Algebraic fingerprints` | `k-path O*(2**k): evaluate multilinear polynomial over extension field of F_2 with random group algebra labelling (Koutis, Williams)` |
| 1056 | `467c8cc5` | `Row` | `Inclusion-exclusion practice` | `Hamiltonian cycle count in O*(2**n) poly space, subset sum counting; Moebius inversion over subset lattices; numeric cancellation requires exact integers` |
| 1057 | `887dabc1` | `Row` | `Fast subset convolution` | `Ranked zeta transform: O(2**n n**2) vs naive 3**n; only wins for n >= about 14 due to constants` |
| 1058 | `061f3d53` | `Row` | `Meet in the middle for hard instances` | `Subset sum O(2**(n/2)) with Schroeppel-Shamir space O(2**(n/4)); Howgrave-Graham-Joux for knapsack O(2**(0.337 n))` |
| 1059 | `df7a40fe` | `Row` | `Hybrid exact: SAT or ILP encodings` | `Encode as CNF/MaxSAT; modern solvers (core-guided OLL, RC2) handle 10**5-10**6 clauses; certificates DRAT proofs verified by DRAT-trim` |
| 1060 | `c87961e3` | `Row` | `Parameter estimation` | `Compute k-approximation (vertex cover by matching gives k <= 2 OPT) to pick FPT algorithm runtime branching: run 2-approx first for k upper bound` |
| 1061 | `1c853588` | `Row` | `Randomised kernel and sparsification lemma` | `Impagliazzo-Paturi-Zane: k-SAT reduces to 2**(eps n) instances with O(n) clauses, makes density-based arguments valid` |


#### P17.C05 Sketching, Sampling and Streaming with Error Laws  (leaves 1062..1094, 33 leaves)

| ord | key | kind | expression | Space, error law, failure mode |
|---:|:---|:---|:---|:---|
| | | | **Frequency and cardinality sketches** | |
| 1062 | `d997668d` | `Row` | `Count-Min` | `Width w = ceil(e/eps), depth d = ceil(ln(1/delta)): estimate f^ >= f and f^ <= f + eps N with probability 1-delta; space O((1/eps) log(1/delta)) counters; fails on heavy turnstile deletions (use Count sketch)` |
| 1063 | `fcab73dc` | `Row` | `AMS F2 sketch` | `Random signs, mean of O(1/eps**2) estimators and median of O(log(1/delta)); unbiased; fast AGMS uses hashing to reduce update to O(log(1/delta))` |
| 1064 | `19c226d6` | `Row` | `HyperLogLog (Sketching, Sampling and Stream)` | `m = 2**p registers, std error 1.04/sqrt(m); bias correction (HLL++ with sparse mode and empirical bias tables); range 0 to 2**64 with 6-bit registers; small-range linear counting below 2.5 m` |
| 1065 | `38da47dd` | `Row` | `KMV and bottom-k` | `Keep k smallest hash values: distinct estimate (k-1)/v_k, relative error 1/sqrt(k-2); supports set union and Jaccard intersection estimate` |
| 1066 | `0a2afeea` | `Row` | `Theta sketches and sampling for set operations` | `KMV generalisation with union, intersection, difference; error bounded by sample size` |
| 1067 | `a14cddc3` | `Row` | `Morris counter` | `Approximate count with O(log log N) bits, relative variance 1/(2a); Morris+ averaging reduces` |
| 1068 | `ea3969a7` | `Row` | `Misra-Gries and SpaceSaving` | `k counters: every item with frequency > N/(k+1) found, error <= N/(k+1); mergeable summaries` |
| 1069 | `3bf8ab3a` | `Row` | `Frequent items lower bound` | `Any deterministic algorithm requires Omega(1/eps) counters for eps N error` |
| 1070 | `f448c2d9` | `Row` | `F_p moment estimation` | `p in (0,2]: Indyk stable-distribution sketch O(eps**-2 log) space; p > 2 needs n**(1-2/p) space (Bar-Yossef et al., Indyk-Woodruff)` |
| 1071 | `a4c358f9` | `Row` | `l_0 sampling` | `Sample uniformly from the support of a turnstile vector in O(log**2 n log(1/delta)) space; basis of graph sketching` |
| 1072 | `8ffc39a9` | `Row` | `Graph sketching` | `AGM sketch: connectivity and spanning forest of dynamic graph streams in O(n log**3 n) space; sparsification O(n log n / eps**2)` |
| 1073 | `b8b54b3f` | `Row` | `Streaming triangle and subgraph counting` | `Edge sampling with probability p: unbiased count scaled by 1/p**3; variance depends on triangle overlap; use wedge sampling` |
| 1074 | `63a4d484` | `Row` | `Quantile sketches` | `KLL: space O((1/eps) log log(1/delta)); t-digest: clusters with size proportional to q(1-q), relative accuracy at tails, no worst-case guarantee; DDSketch relative error alpha with log-spaced buckets` |
| 1075 | `b3ba645b` | `Row` | `Mergeability` | `Sketches linear in the input (Count-Min, Count sketch, AMS, l_0) are mergeable; KLL and Misra-Gries mergeable with bounded loss` |
| | | | **Dimension reduction and similarity** | |
| 1076 | `0854841c` | `Row` | `Johnson-Lindenstrauss` | `Target dimension k >= 4 ln n/(eps**2/2 - eps**3/3) preserves pairwise distances within 1 +- eps with positive probability; Achlioptas sparse +-1/0 entries, FJLT time O(d log d + k**3), Ailon-Chazelle` |
| 1077 | `766b2c18` | `Row` | `JL lower bound` | `k = Omega(eps**-2 log n) is optimal (Larsen-Nelson)` |
| 1078 | `3f781ed9` | `Row` | `Sparse embeddings and OSE` | `CountSketch oblivious subspace embedding with O(d**2/eps**2) rows in input-sparsity time O(nnz); sparse JL with s = O(1/eps) nonzeros per column` |
| 1079 | `afca0ca9` | `Row` | `Randomised sketching for regression` | `Sketch-and-solve: min \|S A x - S b\| with S of O(d/eps**2) rows gives (1+eps) residual; sketch-and-precondition (Blendenpik, LSRN) gives high precision with iterative solver` |
| 1080 | `da25d2ad` | `Row` | `SimHash and random hyperplane LSH` | `Pr[bit equal] = 1 - theta/pi; Hamming distance estimates angle; bits needed O(eps**-2 log n)` |
| 1081 | `c45ef100` | `Row` | `MinHash and b-bit minwise` | `Std error sqrt(J(1-J)/k); b-bit variants store low bits with variance inflation factor about 1/(1-2**-b)` |
| 1082 | `8877171e` | `Row` | `One-permutation hashing with densification` | `Single hash pass, bins filled by rotation densification (Shrivastava-Li); same variance as k-permutation minhash up to constants` |
| 1083 | `3891b698` | `Row` | `LSH tradeoffs` | `rho = ln(1/p1)/ln(1/p2): query n**rho, space n**(1+rho); amplification by AND of k hashes, OR of L tables with L = n**rho; failure on high intrinsic dimension` |
| 1084 | `893214a7` | `Row` | `Graph-based ANN (HNSW, NSG)` | `Practical recall 0.95+ with sublinear time in 10**8 points; no worst-case guarantee; failure modes are clustered duplicates and adversarial queries` |
| 1085 | `f218e3e4` | `Row` | `Product quantisation and IVF` | `Memory m bytes per vector with k-means subquantisers, asymmetric distance computation O(m) per vector with lookup tables; IVF probes nprobe lists` |
| 1086 | `5166575b` | `Row` | `Sampling for aggregation` | `Reservoir (Algorithm R, Vitter Algorithm Z skipping O(k(1+log(n/k)))), weighted reservoir A-Res with keys u**(1/w), Chao's pivotal sampling` |
| 1087 | `c1cc75f0` | `Row` | `Importance and stratified sampling` | `Variance reduction ratio (sum sigma_h w_h)**2 vs plain, Neyman allocation n_h proportional to N_h sigma_h` |
| 1088 | `1a082ede` | `Row` | `Sample size for estimation` | `Hoeffding: n >= ln(2/delta)/(2 eps**2) for [0,1] values within eps; Bernstein with variance; empirical-Bernstein with unknown variance; DKW for CDF: n >= ln(2/delta)/(2 eps**2)` |
| 1089 | `2f5a57e8` | `Row` | `Median-of-means` | `Heavy-tailed mean estimation with only finite variance: error sigma sqrt(ln(1/delta)/n) with k = 8 ln(1/delta) blocks` |
| 1090 | `be6715ac` | `Row` | `Property testing` | `Test dense-graph properties with poly(1/eps) queries independent of n (Goldreich-Goldwasser-Ron); regularity-based testing tower-type bounds` |
| 1091 | `4ad3dfba` | `Row` | `Sublinear algorithms` | `Estimate average degree in O~(sqrt n / eps) queries; MST weight in O~(sqrt n) for bounded degree; matching size estimation; Chazelle-Rubinfeld-Trevisan` |
| 1092 | `71625ccf` | `Row` | `Coresets` | `Weighted subsets preserving objective within 1+eps: k-means size O(k eps**-2 min(k, eps**-2)) (Cohen-Addad et al.); sensitivity sampling: size O(S d/eps**2), S total sensitivity` |
| 1093 | `74c1c6ef` | `Row` | `Online learning and streaming optimisation` | `Streaming submodular maximisation by sieve-streaming (1/2 - eps) with O((k log k)/eps) memory` |
| 1094 | `20f13b9e` | `Row` | `Differential-privacy-compatible sketches` | `Add Laplace noise calibrated to sensitivity 1 per user; Count-Min with noise error eps N plus O(log(1/delta)/epsilon_dp)` |


#### P17.C06 Cache-Aware Tuning and Memory-Hierarchy Methods  (leaves 1095..1114, 20 leaves)

| ord | key | kind | expression | Law, constants, diagnostic |
|---:|:---|:---|:---|:---|
| | | | **Blocking and layout** | |
| 1095 | `1642dc68` | `Row` | `Loop tiling` | `Tile size b with 3 b**2 w <= M (L1 of 32-48 KiB: b about 32-64 doubles); reduces misses by factor b; verify with hardware counters (L1-dcache-load-misses)` |
| 1096 | `2b1602cf` | `Row` | `Register blocking` | `Micro-kernel mr x nr (for AVX2 FMA 6 x 16 or 8 x 6 doubles) fills 16 vector registers; peak 2 FMA/cycle; BLIS/GotoBLAS five loops around micro-kernel with packing` |
| 1097 | `e832eee2` | `Row` | `Goto algorithm packing` | `Pack A panel in L2 (mc x kc) and B panel in L3 (kc x nc); microkernel loops over registers; reaches 90+ percent of peak` |
| 1098 | `dead83bb` | `Row` | `Data layout transformations` | `AoS to SoA to cut cache lines touched, AoSoA tile of 8 or 16 for SIMD; Morton (Z-order) and Hilbert layout for 2D locality` |
| 1099 | `ecd9bd47` | `Row` | `Cache-oblivious layouts` | `van Emde Boas tree layout, recursive blocked matrix (Z-Morton) O(n**3/(B sqrt M)) misses without tuning` |
| 1100 | `1fb1ed66` | `Row` | `Prefetching` | `Software prefetch distance d = ceil(latency / loop-iteration time); hardware prefetchers fail on irregular pointer chasing; prefetch batches for hash joins and B-trees (group prefetch, AMAC)` |
| 1101 | `0c431a0a` | `Row` | `Pointer chasing and memory-level parallelism` | `Interleave k independent traversals to overlap latency; throughput up to k-fold until line-fill-buffers (about 10-12 per core) saturate` |
| 1102 | `f0ead8be` | `Row` | `False sharing and alignment` | `Pad per-thread counters to 64 bytes (128 on Apple/ARM pairs); detect with perf c2c; use thread-local accumulation` |
| 1103 | `7caa9bc6` | `Row` | `Cache associativity conflicts` | `Power-of-two leading dimensions collide in sets; pad lda by 8 to 16 elements; verify with miss rate versus stride sweep` |
| 1104 | `86a6c351` | `Row` | `Branch misprediction costs` | `About 15-20 cycles per mispredict; branchless selection (cmov, SIMD masks) in quicksort partition (BlockQuicksort, pdqsort) gives 1.5-2x` |
| 1105 | `b6aa8902` | `Row` | `Sorting networks in SIMD` | `Bitonic/odd-even networks of 16-64 keys in registers (AVX-512 vqsort); then merge; 5-10x faster than scalar for small tiles` |
| 1106 | `69b73dfe` | `Row` | `SIMD string matching` | `Vectorised first and last character filters (SSE4/AVX2) and memchr/two-way in libc reach 10+ GB/s` |
| 1107 | `3528564a` | `Row` | `Hash table engineering` | `Swiss tables with 8-bit control bytes and SIMD group probing (16 slots), load factor 7/8; robin-hood variants; failure from weak hash (use wyhash, xxh3)` |
| 1108 | `56708358` | `Row` | `B-tree vs binary search layout` | `Eytzinger (BFS) layout with prefetching speeds up binary search 2-4x on arrays above L2 size; S-trees with 16-ary SIMD nodes up to 15x faster` |
| 1109 | `1539b25c` | `Row` | `Radix sort tuning` | `Digit width 8 or 11 bits to stay in L1/TLB (256-2048 buckets); software write-combining buffers; MSD with insertion sort below 64 elements` |
| 1110 | `a1610fcc` | `Row` | `Memory-bound diagnostic` | `Operational intensity below machine balance (flops/byte) means bandwidth limited; STREAM triad bandwidth as ceiling; compute roofline via perf counters` |
| 1111 | `3d0f1ccd` | `Row` | `Huge pages and NUMA tuning` | `2 MiB pages cut TLB misses by up to 512x; first-touch parallel initialisation; numactl --interleave for bandwidth` |
| 1112 | `70f11481` | `Row` | `Compression for bandwidth` | `Delta, frame-of-reference, bit-packing with SIMD decode (SIMD-BP128 at several billion integers/s) turns memory-bound scans faster` |
| 1113 | `8fd32fe7` | `Row` | `Out-of-core streaming` | `Process in chunks of M/2 with double buffering to overlap I/O and compute; sequential scans at disk bandwidth` |
| 1114 | `a594a159` | `Row` | `Performance model validation` | `Predict time = flops/peak + bytes/bandwidth (max of the two); error > 30 percent indicates unmodelled latency, TLB or branch effects` |


#### P17.C07 Parallel and GPU Variants with Costs and Failure Modes  (leaves 1115..1134, 20 leaves)

| ord | key | kind | expression | Cost law and notes |
|---:|:---|:---|:---|:---|
| | | | **Shared-memory and GPU** | |
| 1115 | `d2d04117` | `Row` | `Parallel prefix on GPU` | `Decoupled look-back single-pass scan (Merrill-Garland) achieves memory-copy speed: 2N memory operations; Blelloch version 2x work` |
| 1116 | `3712f9ad` | `Row` | `GPU radix sort` | `Onesweep (Adinets-Merrill) 4 passes for 32-bit keys with decoupled look-back, > 10 Gkeys/s on recent GPUs; merge sort with merge-path partitioning for general comparators` |
| 1117 | `12f725f0` | `Row` | `Merge path` | `Partition two sorted arrays by binary search on diagonals so each thread merges equal output: O(log n) per partition, perfect load balance (Green et al.)` |
| 1118 | `c1742aa3` | `Row` | `GPU reductions` | `Warp shuffle O(log 32) steps, block shared memory, atomics at the end; atomics contention serialises (use hierarchical)` |
| 1119 | `deda316f` | `Row` | `GPU graph traversal` | `BFS with direction optimisation and frontier compaction; load imbalance on power-law graphs fixed by merge-path or Gunrock advance operators; work-efficiency vs parallelism trade` |
| 1120 | `67651c6e` | `Row` | `SpMV on GPU` | `CSR-vector (warp per row), ELL/SELL-C-sigma for regularised rows; bandwidth-bound at 60-80 percent of peak` |
| 1121 | `c9c9232e` | `Row` | `Parallel sparse triangular solve` | `Level-set scheduling depth = longest dependency chain; colour-based and sync-free algorithms; failure: depth n for chain-like matrices` |
| 1122 | `aa1a9dad` | `Row` | `Parallel connected components` | `Label propagation O(D) rounds; Shiloach-Vishkin hooking-shortcutting O(log n); FastSV and Afforest sample-then-link skip most edges with 2 samples per vertex` |
| 1123 | `ca80253b` | `Row` | `Parallel SSSP` | `Delta-stepping: work O(n+m+d_max L) average, buckets width delta about average edge weight/degree; large delta wastes work, small delta limits parallelism` |
| 1124 | `418164f6` | `Row` | `Parallel DP` | `Anti-diagonal wavefront O(n+m) steps with min(n,m) parallelism; blocked tile dependencies; bit-parallel + SIMD (Parasail, Striped Smith-Waterman Farrar)` |
| 1125 | `572cf7dc` | `Row` | `Parallel dense linear algebra` | `2D block-cyclic ScaLAPACK, communication-avoiding (CALU, TSQR) with Omega(n**2/sqrt(P)) words lower bound` |
| 1126 | `f21047a6` | `Row` | `Randomised parallel methods` | `Luby MIS, random-mate contraction; high probability bounds with O(log n) rounds; reproducibility needs counter-based RNG (Philox, Threefry)` |
| 1127 | `72b57cf8` | `Row` | `Load balancing` | `Work stealing with chunk sizes grain >= overhead / per-element cost; guided/dynamic OpenMP schedules; static fails on skewed work` |
| 1128 | `3441166d` | `Row` | `Determinism and floating point` | `Parallel reductions change summation order; use compensated or reproducible algorithms (ReproBLAS, Kahan), tree reduction fixed topology` |
| 1129 | `f46f0eef` | `Row` | `Speedup diagnostics` | `Measure strong and weak scaling; efficiency = T1/(p Tp); serial fraction by Karp-Flatt metric e = (1/S - 1/p)/(1 - 1/p)` |
| 1130 | `04e64a40` | `Row` | `Distributed exact vs approximate` | `Replace exact global aggregation by gossip or sketch merge: O(log n) rounds, error eps; fault tolerance via mergeable sketches` |
| 1131 | `4106656d` | `Row` | `Approximate computing and early termination` | `Loop perforation, sampling and precision scaling trade accuracy for 2-10x speed; certify with error bound or a validation run on a held-out subsample` |
| 1132 | `585ca7bb` | `Row` | `Autotuning` | `Empirical search over tile sizes, unroll factors, algorithm variants (ATLAS, FFTW planner with measure mode, Halide autoscheduler); cost: minutes, gain 1.2-3x; failure: tuned on non-representative inputs` |
| 1133 | `a2973278` | `Row` | `FFTW planner` | `Plans radix, split and codelets by timing (FFTW_MEASURE) or heuristics (ESTIMATE); wisdom reuse; cost n log n with constants 5 n log2 n flops convention` |
| 1134 | `dc1eb1ac` | `Row` | `Algorithm selection` | `Portfolio solvers (SATzilla, algorithm selection with instance features): 2-10x speedup over single best solver; failure on distribution shift` |


# 17. REGENERATION
Rebuild `.valgo` from `algorithm-analysis-complexity.md` whenever the embedded SHA-256 (§16.3) changes.
