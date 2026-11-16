# DISCRETE PROBABILITY TREE CONTAINER — `DprobTree` (`$std::tree::dprob`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `discrete-probability.md`

- **NOTE**: New **sub-namespace member** `$std::tree::dprob` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1074 entries** of [`discrete-probability.md`](./discrete-probability.md) (188 table rows + 886 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16491..E16498` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"discrete probability: distributions, concentration, Markov chains, walks and probability fallbacks"*

```mermaid
flowchart LR
    CAT["discrete-probability.md<br/>(1074 entries)"] --> BLD["DprobTreeBuilder"] --> V[".vdprob (mmap, CRC32C)"] --> TREE["DprobTree"] --> EMIT["DprobEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **17 Parts**, **65 Chapters**, **95 Groups**, **1074 Leaves** (886 rules + 188 rows), **178 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **19142 B (~18.7 KiB)**; Cold (Tier 4) = 16N: 17184 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: DprobLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: DprobBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: DprobLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vdprob` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`DprobEpochGuard`); `.vdprob` magic `"VDPROB"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16491..E16498`)
```vetra
$struct: $state_dprobtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_dprobtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_dprobtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_dprobtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_dprobtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_dprobtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_dprobtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "dprob_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dprobtree_empty;
    $transition: ($from <- &$state_dprobtree_empty,          $to <- &$state_dprobtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_dprobtree_ingesting; }
    $transition: ($from <- &$state_dprobtree_ingesting,      $to <- &$state_dprobtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_dprobtree_canonicalizing; }
    $transition: ($from <- &$state_dprobtree_canonicalizing, $to <- &$state_dprobtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_dprobtree_phf_building; }
    $transition: ($from <- &$state_dprobtree_phf_building,   $to <- &$state_dprobtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_dprobtree_frozen_ready; }
    $transition: ($from <- &$state_dprobtree_empty,          $to <- &$state_dprobtree_mmap_readonly,  $guard <- (vdprob_opened == true))            { $current_state <- &$state_dprobtree_mmap_readonly; }
    $transition: ($from <- &$state_dprobtree_mmap_readonly,  $to <- &$state_dprobtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_dprobtree_corrupted; }
}
$struct: DprobRuleNotFound        { u32 code <- 16491u; str error_id <- "E16491"; str head; str message; }
$struct: DprobOutsideValidity     { u32 code <- 16492u; str error_id <- "E16492"; u32 leaf; str validity_note; str message; }
$struct: DprobCatalogCorruptError { u32 code <- 16498u; str error_id <- "E16498"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { DprobLeafHot, DprobBranchRecord, DprobLeafCold,
               $state_dprobtree_empty, $state_dprobtree_ingesting, $state_dprobtree_canonicalizing, $state_dprobtree_phf_building, $state_dprobtree_frozen_ready, $state_dprobtree_mmap_readonly, $state_dprobtree_corrupted,
               DprobRuleNotFound, DprobOutsideValidity, DprobCatalogCorruptError },
    $stmac:  { dprob_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`discrete-probability.md`](./discrete-probability.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **SAMPLE SPACES, AXIOMS, CONDITIONAL PROBABILITY AND INDEPENDENCE** | 0 | 72 | 72 |
| P01.C01 | Probability Axioms and Elementary Consequences | 0 | 16 | 16 |
| P01.C02 | Conditional Probability, Total Probability and Bayes | 16 | 38 | 22 |
| P01.C03 | Independence Notions | 38 | 53 | 15 |
| P01.C04 | Exact Probability Tables From Exhaustive Enumeration | 53 | 72 | 19 |
| **P02** | **DISCRETE RANDOM VARIABLES, GENERATING FUNCTIONS AND EXPECTATION TOOLS** | 72 | 134 | 62 |
| P02.C01 | Random Variables, pmf, cdf and Moments | 72 | 99 | 27 |
| P02.C02 | Expectation Tools and Identities | 99 | 122 | 23 |
| P02.C03 | Sums, Compounds and Mixtures | 122 | 134 | 12 |
| **P03** | **STANDARD DISCRETE DISTRIBUTIONS** | 134 | 290 | 156 |
| P03.C01 | Single-Trial And Uniform Families | 134 | 140 | 6 |
| P03.C02 | Binomial Family And Its Relatives | 140 | 177 | 37 |
| P03.C03 | Heavy-Tailed And Power-Law Families | 177 | 186 | 9 |
| P03.C04 | Poisson-Based And Compound Families | 186 | 202 | 16 |
| P03.C05 | Permutation-Statistic And Occupancy Distributions | 202 | 215 | 13 |
| P03.C06 | Relations, Conjugacy And Limits Between Discrete Laws | 215 | 241 | 26 |
| P03.C07 | Machine-Computed Discrete Distribution Tables | 241 | 259 | 18 |
| P03.C08 | Exact Sampling Algorithms For Discrete Laws | 259 | 290 | 31 |
| **P04** | **CONCENTRATION INEQUALITIES AND TAIL BOUNDS** | 290 | 340 | 50 |
| P04.C01 | Moment-Based Bounds | 290 | 300 | 10 |
| P04.C02 | Chernoff-Type Bounds For Sums Of Independent Variables | 300 | 319 | 19 |
| P04.C03 | Martingale And Bounded-Difference Concentration | 319 | 335 | 16 |
| P04.C04 | Tail Bound Comparison Table (Exact Binomial Sums) | 335 | 340 | 5 |
| **P05** | **DISCRETE MARKOV CHAINS** | 340 | 427 | 87 |
| P05.C01 | Definitions, Classification And Stationary Distributions | 340 | 371 | 31 |
| P05.C02 | Mixing Times And Convergence Bounds | 371 | 405 | 34 |
| P05.C03 | Exact Results For Hitting, Commute, Cover Times And Small Chains (Machine Computed) | 405 | 427 | 22 |
| **P06** | **RANDOM WALKS ON INTEGER LATTICES AND GRAPHS** | 427 | 484 | 57 |
| P06.C01 | Simple Random Walk On Z And Z**d | 427 | 456 | 29 |
| P06.C02 | Random Walks On Graphs And Electrical Networks | 456 | 477 | 21 |
| P06.C03 | Exact Random Walk Values (Machine Computed) | 477 | 484 | 7 |
| **P07** | **BRANCHING PROCESSES, URNS AND POPULATION MODELS** | 484 | 523 | 39 |
| P07.C01 | Galton-Watson Branching Processes | 484 | 506 | 22 |
| P07.C02 | Urn And Population Models | 506 | 523 | 17 |
| **P08** | **BIRTHDAY, COUPON COLLECTOR, OCCUPANCY AND RANDOM STRUCTURE PROBLEMS** | 523 | 604 | 81 |
| P08.C01 | Birthday Problem Family | 523 | 534 | 11 |
| P08.C02 | Coupon Collector And Variants | 534 | 542 | 8 |
| P08.C03 | Occupancy And Balls In Bins | 542 | 554 | 12 |
| P08.C04 | Random Permutation And Selection Problems | 554 | 570 | 16 |
| P08.C05 | Exact Occupancy, Birthday, Coupon And Stopping Values (Machine Computed) | 570 | 604 | 34 |
| **P09** | **ENTROPY AND INFORMATION MEASURES ON DISCRETE SPACES** | 604 | 646 | 42 |
| P09.C01 | Entropy, Divergences And Inequalities | 604 | 630 | 26 |
| P09.C02 | Source Coding, Channels And Types | 630 | 646 | 16 |
| **P10** | **LIMIT THEOREMS, MARTINGALES AND STOPPING IN DISCRETE PROBABILITY** | 646 | 692 | 46 |
| P10.C01 | Limit Theorems And Approximation Error Laws | 646 | 672 | 26 |
| P10.C02 | Martingales, Stopping Times And Wald-Type Identities | 672 | 692 | 20 |
| **P11** | **EXTENDED DISCRETE DISTRIBUTION FAMILIES** | 692 | 724 | 32 |
| P11.C01 | Zero-Modified, Truncated And Shifted Variants | 692 | 701 | 9 |
| P11.C02 | Mixed And Heavy-Tailed Families | 701 | 715 | 14 |
| P11.C03 | Extremes And Order Statistics Of Discrete Variables | 715 | 719 | 4 |
| P11.C04 | Sampling Methods For The Extended Families | 719 | 724 | 5 |
| **P12** | **EXTENDED OCCUPANCY, URN, COUPON AND BIRTHDAY RESULTS** | 724 | 754 | 30 |
| P12.C01 | Occupancy Distribution Formulas | 724 | 732 | 8 |
| P12.C02 | Coupon Collector Variants And Exact Values | 732 | 740 | 8 |
| P12.C03 | Birthday And Collision Variants | 740 | 747 | 7 |
| P12.C04 | Urn Models And Their Exact Laws | 747 | 754 | 7 |
| **P13** | **EXTENDED CONCENTRATION AND ANTI-CONCENTRATION RESULTS** | 754 | 789 | 35 |
| P13.C01 | Refined Sub-Gaussian And Bernstein-Type Statements | 754 | 762 | 8 |
| P13.C02 | Anti-Concentration Results | 762 | 770 | 8 |
| P13.C03 | Sampling Without Replacement And Empirical Processes | 770 | 775 | 5 |
| P13.C04 | Correlation Inequalities And Dependence | 775 | 783 | 8 |
| P13.C05 | Martingale Concentration Details | 783 | 789 | 6 |
| **P14** | **EXTENDED MARKOV CHAIN, MIXING AND RANDOM WALK RESULTS** | 789 | 839 | 50 |
| P14.C01 | Named Chains With Exact Stationary Distributions | 789 | 800 | 11 |
| P14.C02 | Hitting And Commute Times On Standard Graphs | 800 | 811 | 11 |
| P14.C03 | Mixing, Spectral And Cutoff Facts | 811 | 821 | 10 |
| P14.C04 | Random Walks On Lattices And Graphs, Further Results | 821 | 839 | 18 |
| **P15** | **EXTENDED BRANCHING PROCESS AND INFORMATION MEASURE RESULTS** | 839 | 883 | 44 |
| P15.C01 | Branching Process Generating Functions And Limit Laws | 839 | 854 | 15 |
| P15.C02 | Entropy Of Named Discrete Distributions | 854 | 863 | 9 |
| P15.C03 | Mutual Information, Divergences And Channels | 863 | 875 | 12 |
| P15.C04 | Source Coding Details And Codes | 875 | 883 | 8 |
| **P16** | **EXTENDED EXACT TABLES (MACHINE COMPUTED)** | 883 | 966 | 83 |
| P16.C01 | Exact Tables For Occupancy, Walks, Chains And Channels | 883 | 966 | 83 |
| **P17** | **FALLBACK AND APPROXIMATION METHODS: DISCRETE PROBABILITY** | 966 | 1074 | 108 |
| P17.C01 | Diagnosis And Method Selection | 966 | 974 | 8 |
| P17.C02 | Poisson, Binomial And Compound Approximations With Error Laws | 974 | 985 | 11 |
| P17.C03 | Normal, Edgeworth And Saddlepoint Approximations | 985 | 1000 | 15 |
| P17.C04 | Importance Sampling, Splitting And Rare Events | 1000 | 1017 | 17 |
| P17.C05 | MCMC And Perfect Sampling With Diagnostics | 1017 | 1040 | 23 |
| P17.C06 | Markov Chain Numerical Linear Algebra And Certification | 1040 | 1062 | 22 |
| P17.C07 | Additional Fallback Methods For Distributions, Chains And Information Measures | 1062 | 1074 | 12 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `discrete-probability.md`, 1310 lines, SHA-256 `325a4de083dcb23d9b5d81727e0c0f864fd98a18268feaa1acea60ab3a0d5f07` |
| Table rows parsed | 188 |
| Rule lines parsed | 886 |
| **Leaves emitted below** | **1074** |
| Source pipe-lines accounted for | 239 = 188 rows + 886 rule rows + 7 header rows + 7 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1074 of 1074 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — SAMPLE SPACES, AXIOMS, CONDITIONAL PROBABILITY AND INDEPENDENCE  (leaves 0..71)


#### P01.C01 Probability Axioms and Elementary Consequences  (leaves 0..15, 16 leaves)

> Scope: Discrete probability: finite and countable sample spaces, axioms, conditional probability, Bayes, independence notions; random variables with pmf/cdf/moment/factorial-moment/cumulant/generating-function toolkit; expectation tools (linearity, indicator method, tail sums, conditioning, Wald, martingale and stopping facts); every standard discrete distribution family (pmf, support, mean, variance, skewness, pgf/mgf, relations, limits, conjugacy, sampling algorithms with costs); concentration and tail bounds (Markov, Chebyshev, Cantelli, Chernoff in all forms, Hoeffding, Bernstein, Bennett, Azuma, McDiarmid, Freedman, Janson, Talagrand, local lemma, second moment) with exact statements and numerical comparisons; discrete Markov chains (classification, stationary laws, reversibility, absorbing chains, hitting/commute/cover times, spectral and coupling bounds on mixing, named chains with exact results and machine-computed tables); random walks on Z**d and graphs (recurrence, return probabilities, reflection, arcsine laws, gambler ruin, electrical networks); branching processes, urns and population models; birthday, coupon-collector, occupancy and balls-and-bins results; random permutation statistics; entropy and information measures on discrete spaces (Shannon, Renyi, KL, TV, mutual information, source and channel coding facts, method of types); limit theorems and approximation error laws; and a final part of fallback and approximation methods when exact probabilities are infeasible (Poisson, normal, Edgeworth and saddlepoint approximations with error laws, Stein-Chen and Le Cam, importance sampling, MCMC with diagnostics, coupling from the past, rare-event splitting, concentration-bound selection, exact and fast samplers).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `f5e3e7bd` | `Rule` | `Kolmogorov Axioms (Discrete)` | `A probability on a countable sample space Omega is a function P on subsets with P(A) >= 0, P(Omega) = 1 and countable additivity P(union_i A_i) = sum_i P(A_i) for pairwise disjoint A_i; equivalently a pmf p(w) >= 0 with sum_(w in Omega) p(w) = 1 and P(A) = sum_(w in A) p(w)` |
| 1 | `2e852bde` | `Rule` | `Uniform Law on Finite Sets` | `P(A) = \|A\| / \|Omega\| when all outcomes are equally likely (classical probability); the counting rules (product, sum, bijection, double counting) are in the Basic Counting Principles chapter of the Combinatorics catalogue` |
| 2 | `28145abb` | `Rule` | `Complement Rule` | `P(A**c) = 1 - P(A); P(empty set) = 0; monotone: A subset B implies P(A) <= P(B)` |
| 3 | `d5c588d6` | `Rule` | `Inclusion-Exclusion for Probabilities` | `P(A_1 union ... union A_n) = sum_(k=1..n) (-1)**(k+1) sum_(i_1<...<i_k) P(A_(i_1) intersect ... intersect A_(i_k)); counting form in Inclusion-Exclusion Principle (Combinatorics)` |
| 4 | `afb2ee88` | `Rule` | `Bonferroni Inequalities` | `truncating the inclusion-exclusion sum after an odd number of terms gives an upper bound and after an even number a lower bound; S_1 - S_2 <= P(union A_i) <= S_1 where S_k = sum over k-subsets of P(intersection)` |
| 5 | `1e45fd50` | `Rule` | `Boole and Union Bound` | `P(union_i A_i) <= sum_i P(A_i) (countable subadditivity); the workhorse of the first-moment method` |
| 6 | `9a336ecd` | `Rule` | `Continuity From Below and Above: A_n increasing` | `P(union A_n) = lim P(A_n); A_n decreasing -> P(intersect A_n) = lim P(A_n) (finite measure)` |
| 7 | `b4edae3b` | `Rule` | `Borel-Cantelli Lemma 1` | `sum_n P(A_n) < inf implies P(A_n infinitely often) = 0 (no independence needed)` |
| 8 | `b5edafce` | `Rule` | `Borel-Cantelli Lemma 2` | `if the A_n are independent and sum_n P(A_n) = inf then P(A_n infinitely often) = 1` |
| 9 | `340bbe83` | `Rule` | `Kolmogorov Zero-One Law` | `for independent X_1, X_2, ... every tail event (determined by the sequence beyond any finite index) has probability 0 or 1` |
| 10 | `6be437d5` | `Rule` | `Hewitt-Savage Zero-One Law` | `for iid X_i every event invariant under finite permutations of the indices has probability 0 or 1` |
| 11 | `4f673909` | `Rule` | `Symmetric Difference Bound` | `P(A xor B) = P(A) + P(B) - 2*P(A and B); \|P(A) - P(B)\| <= P(A xor B)` |
| 12 | `aea1423e` | `Rule` | `Finite Additivity Does Not Imply Countable Additivity` | `a finitely additive set function on all subsets of N that vanishes on finite sets (density-like, Banach limit) is not a probability measure; natural density is not a probability on N` |
| 13 | `231bac08` | `Rule` | `No Uniform Distribution on Countably Infinite Set` | `no countably additive P on N makes all P({n}) equal; the pmf p(n) = c would need c = 0 and sum = 0 or sum = inf` |
| 14 | `63232860` | `Rule` | `Probability Space Construction For Sequences` | `for any family of pmfs the infinite product measure on Omega**N exists (Kolmogorov extension, Ionescu-Tulcea for dependent kernels), so infinite coin-flipping experiments are well defined` |
| 15 | `14037783` | `Rule` | `Union Versus Independent Union` | `for independent events P(union A_i) = 1 - prod(1 - P(A_i)) >= 1 - e**(-sum P(A_i)) (since 1-p <= e**(-p)) and always P(union A_i) <= sum P(A_i); hence for N independent events of probability p the union probability lies in [1 - e**(-N*p), min(1, N*p)]` |


#### P01.C02 Conditional Probability, Total Probability and Bayes  (leaves 16..37, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 16 | `1e99c9d7` | `Rule` | `Conditional Probability Definition` | `P(A \| B) = P(A intersect B) / P(B) for P(B) > 0; P(. \| B) is itself a probability measure on B` |
| 17 | `238a7619` | `Rule` | `Multiplication Rule (Chain Rule)` | `P(A_1 intersect ... intersect A_n) = P(A_1) * P(A_2 \| A_1) * P(A_3 \| A_1 intersect A_2) * ... * P(A_n \| A_1 intersect ... intersect A_(n-1))` |
| 18 | `f732ece7` | `Rule` | `Law of Total Probability` | `for a countable partition B_1, B_2, ... of Omega with P(B_i) > 0, P(A) = sum_i P(A \| B_i) * P(B_i)` |
| 19 | `1c0399a9` | `Rule` | `Bayes Theorem` | `P(B_j \| A) = P(A \| B_j) * P(B_j) / sum_i P(A \| B_i) * P(B_i) (P(A) > 0, partition B_i)` |
| 20 | `42cbda60` | `Rule` | `Odds Form of Bayes` | `posterior odds = prior odds * likelihood ratio; P(H \| E) / P(not H \| E) = [P(H) / P(not H)] * [P(E \| H) / P(E \| not H)]` |
| 21 | `71856f9f` | `Rule` | `Log-Odds Update` | `log-odds add independent evidence: log O(H \| E_1,...,E_k) = log O(H) + sum_j log LR_j when the E_j are conditionally independent given H and given not H` |
| 22 | `0d68cb41` | `Rule` | `Conditional Probability Given Partition Is A Random Variable` | `P(A \| G) for a finite partition G is the function on Omega equal to P(A \| B_i) on block B_i; E[P(A \| G)] = P(A)` |
| 23 | `c889ce7c` | `Rule` | `Base Rate Formula` | `with prevalence pi, sensitivity s and specificity c, the positive predictive value is s*pi / (s*pi + (1-c)*(1-pi)); for pi = 0.01, s = 0.99, c = 0.95 it equals 0.99*0.01 / (0.99*0.01 + 0.05*0.99) = 1/6` |
| 24 | `eecd7aa2` | `Rule` | `Simpson Paradox Condition` | `P(A \| B, C) > P(A \| not B, C) and P(A \| B, not C) > P(A \| not B, not C) can coexist with P(A \| B) < P(A \| not B) when the confounder C is unevenly distributed across B; reversal is possible for 2x2x2 count tables` |
| 25 | `6be21c80` | `Rule` | `Conditional Independence Definition` | `A and B are conditionally independent given C when P(A intersect B \| C) = P(A \| C) * P(B \| C); neither implies the other: A, B independent does not give independence given C (explaining away), and conversely` |
| 26 | `5cef7790` | `Rule` | `Explaining Away Example` | `two fair independent coins X, Y with C = (X xor Y): X and Y independent, but given C = 0 they are perfectly dependent (X = Y)` |
| 27 | `8224a85f` | `Rule` | `Prosecutor Fallacy` | `confusing P(evidence \| innocent) with P(innocent \| evidence); with N possible suspects and a match probability r among innocents, P(guilty \| unique match) = 1/(1 + (N-1)*r) under uniform prior` |
| 28 | `eab130d5` | `Rule` | `Bayes Update for Beta-Bernoulli Parameter` | `prior Beta(a,b) on p, observed s successes and f failures give posterior Beta(a+s, b+f); posterior predictive P(next success) = (a+s)/(a+b+s+f) (Laplace rule of succession with a = b = 1)` |
| 29 | `903f0ec1` | `Rule` | `Rule of Succession` | `after s successes in n trials with uniform prior on p, P(next trial succeeds) = (s+1)/(n+2) (Laplace)` |
| 30 | `6d4cbe44` | `Rule` | `Monty Hall Problem` | `with the host always opening a goat door among the two not chosen, switching wins with probability 2/3 and staying with 1/3; if the host opens at random and happens to show a goat, switching and staying are each 1/2` |
| 31 | `e29d2522` | `Rule` | `Boy or Girl Problems` | `two children, equally likely sexes; P(both boys \| at least one boy) = 1/3, P(both boys \| the elder is a boy) = 1/2, P(both boys \| at least one boy born on Tuesday) = 13/27 (answers depend on the sampling protocol that produced the information)` |
| 32 | `921cd5c3` | `Rule` | `Two Envelope Resolution` | `the paradox arises from an improper prior; for any proper prior on the smaller amount the conditional expectation of switching is not positive for all observed values` |
| 33 | `090dba9f` | `Rule` | `Sleeping Beauty Probabilities` | `halfer answer 1/2 and thirder answer 1/3 follow from different (both self-consistent) choices of what is conditioned on; no counting error is involved` |
| 34 | `12d751d9` | `Rule` | `Bertrand Box Problem` | `three boxes (gold-gold, silver-silver, gold-silver); having drawn a gold coin the other coin is gold with probability 2/3` |
| 35 | `ad691c29` | `Rule` | `Gambler Fallacy And Exchangeability` | `for iid trials past outcomes do not change the next outcome probability; for exchangeable but not iid sequences (mixtures of iid, de Finetti) past outcomes are informative through the mixing parameter` |
| 36 | `d07e34ff` | `Rule` | `De Finetti Theorem` | `an infinite exchangeable sequence of 0-1 variables is a mixture of iid Bernoulli(p) sequences with a unique mixing law on [0,1]; for a finite exchangeable 0-1 sequence of length n the first k variables are within total variation 2k/n of such a mixture (Diaconis-Freedman)` |
| 37 | `dee2a49d` | `Rule` | `Sampling Without Replacement Is Exchangeable` | `draws from a finite urn are exchangeable but not independent; any n of N draws have the same joint law under permutation` |


#### P01.C03 Independence Notions  (leaves 38..52, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 38 | `e5f19e97` | `Rule` | `Independence of Events` | `A_1,...,A_n are mutually independent if P(intersect_(i in S) A_i) = prod_(i in S) P(A_i) for every subset S; this requires 2**n - n - 1 equations, pairwise independence requires C(n,2)` |
| 39 | `763fb57e` | `Rule` | `Pairwise Does Not Imply Mutual` | `X, Y independent fair bits and Z = X xor Y are pairwise independent but P(X=Y=Z=1) = 0 not 1/8; the generalisation gives n-1 independent bits and their parity checks, 2**(n-1) outcomes making any n-1 of n variables independent` |
| 40 | `3b95beda` | `Rule` | `Independence Of Random Variables` | `discrete X, Y independent iff p(x,y) = p_X(x)*p_Y(y) for all x, y; then E[f(X) g(Y)] = E[f(X)] E[g(Y)] for all bounded f, g` |
| 41 | `0275e5c0` | `Rule` | `Independence Closure` | `functions of disjoint blocks of mutually independent variables are mutually independent (grouping lemma)` |
| 42 | `9c2dd22d` | `Rule` | `Independence And Zero Probability` | `an event independent of itself has probability 0 or 1; a constant is independent of everything` |
| 43 | `13e5bc7a` | `Rule` | `Mutually Exclusive Versus Independent` | `events with positive probabilities that are disjoint are dependent (P(A and B) = 0 != P(A)*P(B))` |
| 44 | `728683e7` | `Rule` | `k-wise Independence` | `variables are k-wise independent if every k of them are mutually independent; n unbiased k-wise independent bits can be generated from a sample space of size of order n**floor(k/2) (BCH-code construction; matching lower bound of Chor et al. and Alon-Babai-Itai) while full independence needs 2**n points` |
| 45 | `ef190039` | `Rule` | `Pairwise Independent Hash Family` | `h_(a,b)(x) = (a*x + b) mod p for a, b uniform in Z_p, x in Z_p is a pairwise independent family: P(h(x)=u, h(y)=v) = 1/p**2 for x != y; variance of a sum of pairwise independent variables is the sum of variances` |
| 46 | `90756356` | `Rule` | `Universal Hash Collision Bound` | `for a 2-universal family with range size m, P(h(x) = h(y)) <= 1/m for x != y; expected collisions among n keys <= C(n,2)/m` |
| 47 | `ef605223` | `Rule` | `Chebyshev For Pairwise Independent` | `Var(sum X_i) = sum Var(X_i) holds under pairwise independence, so the weak law and the second moment method need only pairwise independence` |
| 48 | `5d457112` | `Rule` | `Dependent Events And Lovasz Dependency Graph` | `an event is mutually independent of all events outside its neighbourhood in a dependency graph; the local lemma (see Concentration part) uses this` |
| 49 | `e248cc85` | `Rule` | `Conditional Independence In Graphical Models` | `for a Bayesian network the joint pmf factorises as prod_v P(x_v \| parents(v)); d-separation gives all implied conditional independences` |
| 50 | `ce41b7b2` | `Rule` | `Markov Property Is Conditional Independence` | `a sequence has the Markov property iff the future is conditionally independent of the past given the present` |
| 51 | `12a30211` | `Rule` | `Independent Increments And Stationarity` | `the Bernoulli process and the simple random walk have independent, stationary increments; the Poisson process is the continuous-time analogue with the same two properties` |
| 52 | `460a4fdf` | `Rule` | `Coupling Definition` | `a coupling of distributions P and Q is a joint law of (X,Y) with marginals P and Q; the maximal coupling attains P(X != Y) = TV(P,Q); see Total Variation Distance (Entropy part) and Coupling (Markov part)` |


#### P01.C04 Exact Probability Tables From Exhaustive Enumeration  (leaves 53..71, 19 leaves)

| ord | key | kind | expression | Exact count and probability |
|---:|:---|:---|:---|:---|
| | | | **Five-card poker hands from a 52-card deck (exhaustive enumeration of all 2598960 hands, 13 ranks, ace high or low in straights)** | |
| 53 | `64cc3eb2` | `Row` | `Straight flush (including royal)` | `count 40, probability 40/2598960 = 0.00001539` |
| 54 | `e1488201` | `Row` | `Four of a kind` | `count 624, probability 624/2598960 = 0.00024010` |
| 55 | `1b4a0ca0` | `Row` | `Full house` | `count 3744, probability 3744/2598960 = 0.00144058` |
| 56 | `59d07efd` | `Row` | `Flush (not straight)` | `count 5108, probability 5108/2598960 = 0.00196540` |
| 57 | `d2bee9b7` | `Row` | `Straight (not flush)` | `count 10200, probability 10200/2598960 = 0.00392465` |
| 58 | `9ebe73c3` | `Row` | `Three of a kind` | `count 54912, probability 54912/2598960 = 0.02112845` |
| 59 | `ce693695` | `Row` | `Two pair` | `count 123552, probability 123552/2598960 = 0.04753902` |
| 60 | `b82c565f` | `Row` | `One pair` | `count 1098240, probability 1098240/2598960 = 0.42256903` |
| 61 | `0539dd77` | `Row` | `High card` | `count 1302540, probability 1302540/2598960 = 0.50117739` |
| | | | **Sum of k fair dice (counts out of 6 to the power k, exhaustive)** | |
| 62 | `cc00b5c0` | `Row` | `k = 2, sums 2..12` | `1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1 (out of 36)` |
| 63 | `6e668982` | `Row` | `k = 3, sums 3..18` | `1, 3, 6, 10, 15, 21, 25, 27, 27, 25, 21, 15, 10, 6, 3, 1 (out of 216)` |
| 64 | `64b98cc9` | `Row` | `k = 4, sums 4..24` | `1, 4, 10, 20, 35, 56, 80, 104, 125, 140, 146, 140, 125, 104, 80, 56, 35, 20, 10, 4, 1 (out of 1296)` |
| | | | **Five dice: multiplicity patterns (out of 7776, exhaustive)** | |
| 65 | `6529a73e` | `Row` | `Five of a kind (Yahtzee)` | `6/7776 = 0.000772` |
| 66 | `ad9b5dd3` | `Row` | `Four of a kind pattern 4+1` | `150/7776 = 0.019290` |
| 67 | `ac277376` | `Row` | `Full house pattern 3+2` | `300/7776 = 0.038580` |
| 68 | `e81c21a8` | `Row` | `Three of a kind pattern 3+1+1` | `1200/7776 = 0.154321` |
| 69 | `68d2b6d4` | `Row` | `Two pair pattern 2+2+1` | `1800/7776 = 0.231481` |
| 70 | `a352eaff` | `Row` | `One pair pattern 2+1+1+1` | `3600/7776 = 0.462963` |
| 71 | `b78374d5` | `Row` | `All different` | `720/7776 = 0.092593` |


### Part P02 — DISCRETE RANDOM VARIABLES, GENERATING FUNCTIONS AND EXPECTATION TOOLS  (leaves 72..133)


#### P02.C01 Random Variables, pmf, cdf and Moments  (leaves 72..98, 27 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 72 | `70774279` | `Rule` | `Discrete Random Variable: a function X: Omega` | `R with countable range; pmf p_X(x) = P(X = x), cdf F_X(x) = P(X <= x) is a right-continuous step function; p_X(x) = F_X(x) - F_X(x-)` |
| 73 | `fe96bf00` | `Rule` | `Expectation Definition` | `E[X] = sum_x x*P(X = x), defined when sum_x \|x\|*P(X = x) < inf; if X >= 0 it may equal inf` |
| 74 | `841398fe` | `Rule` | `Law Of The Unconscious Statistician` | `E[g(X)] = sum_x g(x)*P(X = x) with absolute convergence; for pairs E[g(X,Y)] = sum_(x,y) g(x,y) p(x,y)` |
| 75 | `41f345a9` | `Rule` | `Variance And Standard Deviation` | `Var(X) = E[(X - E X)**2] = E[X**2] - (E X)**2; Var(a*X + b) = a**2 * Var(X); Var(X) = 0 iff X is almost surely constant` |
| 76 | `c4b7ad03` | `Rule` | `Covariance And Correlation` | `Cov(X,Y) = E[X*Y] - E[X]*E[Y]; rho = Cov/(sd X * sd Y) lies in [-1,1]; independent implies uncorrelated, not conversely (X uniform on {-1,0,1}, Y = X**2 has Cov = 0)` |
| 77 | `c5180cb5` | `Rule` | `Variance Of A Sum` | `Var(sum_i X_i) = sum_i Var(X_i) + 2*sum_(i<j) Cov(X_i, X_j); additive exactly for pairwise uncorrelated variables` |
| 78 | `2a35f540` | `Rule` | `Raw, Central, Factorial Moments` | `mu'_k = E[X**k], mu_k = E[(X - mean)**k], E[(X)_k] = E[X(X-1)...(X-k+1)] = G**(k)(1) where G is the pgf` |
| 79 | `2b3fcaee` | `Rule` | `Raw Moments From Factorial Moments` | `E[X**n] = sum_(k=1..n) S(n,k) * E[(X)_k] with S(n,k) the Stirling numbers of the second kind (Stirling Numbers of the Second Kind - Definitions and Identities in the Combinatorics catalogue)` |
| 80 | `f9907c21` | `Rule` | `Skewness And Kurtosis` | `skewness = mu_3 / sigma**3, kurtosis = mu_4 / sigma**4, excess kurtosis = kurtosis - 3; for sums of n iid variables skewness scales as 1/sqrt(n) and excess kurtosis as 1/n` |
| 81 | `cb0a4cc9` | `Rule` | `Mean Median Distance` | `\|mean - median\| <= sigma for every distribution with finite variance; E\|X - m\| is minimised at a median m and E[(X-c)**2] at c = E[X]` |
| 82 | `7db5a612` | `Rule` | `Tail Sum Formula (Nonnegative Integers)` | `for X in {0,1,2,...}, E[X] = sum_(k>=1) P(X >= k) = sum_(k>=0) P(X > k); E[X**2] = sum_(k>=1) (2k-1) P(X >= k); E[C(X,r)] = sum_(k>=r) C(k-1,r-1) P(X >= k)` |
| 83 | `e09c3e1b` | `Rule` | `Layer Cake Identity: E[f(X)] = f(0) + sum_(k>=1) (f(k) - f(k-1)) * P(X >= k) for X in N_0 and f: N_0` | `R with absolute convergence` |
| 84 | `46400bb1` | `Rule` | `Moment Problem Criteria` | `moments determine the law when the mgf is finite in a neighbourhood of 0 or when Carleman holds, sum_k mu'_(2k)**(-1/(2k)) = inf; the lognormal law has all moments but is not determined by them (Stieltjes, Heyde)` |
| 85 | `74097bdd` | `Rule` | `Probability Generating Function Definition` | `G_X(z) = E[z**X] = sum_(k>=0) P(X = k) z**k for X in N_0; converges for \|z\| <= 1, G(1) = 1, P(X = k) = G**(k)(0)/k!` |
| 86 | `5c063d09` | `Rule` | `pgf Moment Formulas` | `E[X] = G'(1), E[(X)_k] = G**(k)(1), Var(X) = G''(1) + G'(1) - G'(1)**2` |
| 87 | `e5df46a9` | `Rule` | `pgf Of Sums Of Independent Variables` | `G_(X+Y)(z) = G_X(z) * G_Y(z) for independent X, Y; the pmf of the sum is the convolution of the pmfs` |
| 88 | `6a4c032f` | `Rule` | `pgf Of Random Sum (Compound)` | `for S = X_1 + ... + X_N with N independent of iid X_i, G_S(z) = G_N(G_X(z)); E[S] = E[N] E[X]; Var(S) = E[N] Var(X) + Var(N) (E X)**2` |
| 89 | `a4640e21` | `Rule` | `Moment Generating Function` | `M_X(t) = E[e**(t X)], defined where finite; M(t) = G(e**t); cumulant generating function K(t) = log M(t)` |
| 90 | `e5bc90a4` | `Rule` | `Characteristic Function` | `phi_X(t) = E[e**(i t X)] exists for every discrete X, \|phi\| <= 1, determines the law; for X in Z, P(X = k) = (1/(2 pi)) integral(-pi..pi) phi(t) e**(-i t k) dt` |
| 91 | `fc67428b` | `Rule` | `Cumulants` | `kappa_n = K**(n)(0); kappa_1 = mean, kappa_2 = variance, kappa_3 = mu_3, kappa_4 = mu_4 - 3*sigma**4; additive over independent summands; all cumulants of Poisson(lambda) equal lambda` |
| 92 | `47a2028e` | `Rule` | `Moments From Cumulants` | `mu'_2 = kappa_2 + kappa_1**2, mu'_3 = kappa_3 + 3*kappa_2*kappa_1 + kappa_1**3, mu'_4 = kappa_4 + 4*kappa_3*kappa_1 + 3*kappa_2**2 + 6*kappa_2*kappa_1**2 + kappa_1**4 (Bell polynomial relation)` |
| 93 | `71435d48` | `Rule` | `Factorial Cumulants` | `log G(1 + u) = sum_k kappa_[k] u**k / k!; for Poisson(lambda) kappa_[1] = lambda and kappa_[k] = 0 for k >= 2` |
| 94 | `857ba901` | `Rule` | `Dispersion Index` | `Var/mean equals 1 for Poisson, < 1 for binomial (under-dispersed), > 1 for negative binomial and Poisson mixtures (over-dispersed)` |
| 95 | `73861421` | `Rule` | `Lattice Span` | `a distribution on Z has span h if h is the largest integer with support contained in a + h*Z; span 1 (aperiodic) is the condition in local limit and renewal theorems` |
| 96 | `daa530d1` | `Rule` | `Renewal Generating Function Identity` | `if f_n is the pmf of the first return time and u_n the return probability then U(z) = 1/(1 - F(z)) and sum_n u_n < inf iff F(1) < 1 (transience)` |
| 97 | `8575416d` | `Rule` | `Convolution Formula` | `P(X + Y = n) = sum_k P(X = k) P(Y = n - k) for independent integer-valued X, Y; for the difference P(X - Y = n) = sum_k P(X = k + n) P(Y = k)` |
| 98 | `3b731518` | `Rule` | `pgf Singularity And Asymptotics` | `if G has radius of convergence R > 1 all moments are finite and P(X = n) decays like R**(-n); coefficient asymptotics follow from the dominant singularity (transfer theorems, see the Recurrences and Generating Functions catalogue M09 once written)` |


#### P02.C02 Expectation Tools and Identities  (leaves 99..121, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 99 | `b0fc634d` | `Rule` | `Linearity Of Expectation` | `E[sum a_i X_i] = sum a_i E[X_i] whenever each E[X_i] exists, with no independence assumption; for countable sums it needs sum E\|X_i\| < inf (Fubini)` |
| 100 | `fc90a133` | `Rule` | `Indicator Method` | `write X = sum_i 1_(A_i); then E[X] = sum_i P(A_i), E[X(X-1)] = sum_(i != j) P(A_i intersect A_j), E[C(X,r)] = sum over r-subsets of P(intersection)` |
| 101 | `f7bdb505` | `Rule` | `Variance By Indicators` | `Var(X) = sum_i P(A_i)(1 - P(A_i)) + sum_(i != j) (P(A_i A_j) - P(A_i) P(A_j))` |
| 102 | `acb5a2b3` | `Rule` | `Linearity Examples` | `for a uniform random permutation of n the expected number of fixed points is 1, of cycles H_n, of left-to-right records H_n, of inversions n(n-1)/4; n fair coin flips have (n+1)/2 runs on average` |
| 103 | `a008cfa2` | `Rule` | `Law Of Total Expectation` | `E[X] = E[E[X \| Y]] = sum_y E[X \| Y = y] P(Y = y)` |
| 104 | `bdef01f3` | `Rule` | `Law Of Total Variance` | `Var(X) = E[Var(X \| Y)] + Var(E[X \| Y]) (Eve law)` |
| 105 | `90126832` | `Rule` | `Conditional Expectation As Projection` | `E[X \| G] minimises E[(X - Z)**2] over G-measurable Z (finite variance); Var(E[X \| G]) <= Var(X)` |
| 106 | `30f14963` | `Rule` | `Wald Identity` | `if N is a stopping time with E[N] < inf for iid X_i with E\|X\| < inf, then E[sum_(i<=N) X_i] = E[N] E[X]; if also Var(X) = sigma**2 < inf then E[(S_N - N mu)**2] = sigma**2 E[N]` |
| 107 | `97d96463` | `Rule` | `Wald Identity Requires A Stopping Time` | `for N depending on the future the identity fails, for example N = index of the maximum of the first n partial sums` |
| 108 | `84d0fb47` | `Rule` | `Jensen Inequality` | `for convex phi, phi(E[X]) <= E[phi(X)]; equality for strictly convex phi iff X is constant; applications E\|X\| >= \|E X\|, E[X**2] >= (E X)**2, E[log X] <= log E[X]` |
| 109 | `558c5767` | `Rule` | `Cauchy-Schwarz For Expectations` | `(E[X Y])**2 <= E[X**2] E[Y**2] with equality iff X, Y are linearly dependent a.s.; Cov(X,Y)**2 <= Var(X) Var(Y)` |
| 110 | `2bfb63bb` | `Rule` | `Holder And Lyapunov Inequalities` | `E\|XY\| <= (E\|X\|**p)**(1/p) (E\|Y\|**q)**(1/q) for 1/p + 1/q = 1; (E\|X\|**r)**(1/r) is nondecreasing in r` |
| 111 | `0c09d778` | `Rule` | `Paley-Zygmund Inequality` | `for X >= 0 with finite variance and 0 <= theta <= 1, P(X > theta E[X]) >= (1 - theta)**2 (E[X])**2 / E[X**2]` |
| 112 | `3b2b67c0` | `Rule` | `Second Moment Method` | `P(X = 0) <= Var(X) / (E X)**2 for X >= 0 integer-valued, equivalently P(X > 0) >= (E X)**2 / E[X**2]; the standard existence argument for thresholds (Erdos-Renyi Models And Thresholds in the Graph Theory catalogue)` |
| 113 | `b4df24ec` | `Rule` | `First Moment Method` | `P(X >= 1) <= E[X] for X in N_0; if E[X] < 1 then P(X = 0) > 0 (existence by expectation)` |
| 114 | `84aebb12` | `Rule` | `Efron-Stein Inequality` | `Var(f(X_1,...,X_n)) <= (1/2) sum_(i=1..n) E[(f(X) - f(X_1,..,X_i',..,X_n))**2] for independent X_i with X_i' an independent copy; also Var(E[X \| Y]) <= Var(X)` |
| 115 | `439b5c7a` | `Rule` | `Stratified Sampling Variance` | `a stratified estimate with proportional allocation has variance at most that of simple random sampling, the reduction being the between-strata variance divided by n` |
| 116 | `6d7e79e5` | `Rule` | `Max And Min Of Discrete Uniform Samples: for n iid uniform on {1,...,m}, E[max] = m - sum_(k=1..m-1) (k/m)**n and E[min] = sum_(k=1..m) ((m-k+1)/m)**n; E[max] ~ n*m/(n+1) as m` | `inf` |
| 117 | `7c776586` | `Rule` | `Order Statistics Distribution` | `for iid X_i with cdf F, P(X_(k) <= x) = sum_(j>=k) C(n,j) F(x)**j (1 - F(x))**(n-j)` |
| 118 | `97f914a1` | `Rule` | `Distinct Values Template` | `the expected number of distinct values in n draws from a pmf p equals sum_x (1 - (1 - p_x)**n) and the expected number of unseen values sum_x (1 - p_x)**n` |
| 119 | `bd752922` | `Rule` | `Expectation Of A Product` | `E[prod X_i] = prod E[X_i] for mutually independent integrable X_i; pairwise zero correlation is not enough` |
| 120 | `db03882d` | `Rule` | `Negative Association` | `variables are negatively associated if Cov(f(X_I), g(X_J)) <= 0 for disjoint index sets I, J and nondecreasing f, g; holds for multinomial counts, urn draws and permutation distributions; Var(sum) <= sum Var and Chernoff bounds for the independent case remain valid (Dubhashi-Ranjan)` |
| 121 | `f95b30ea` | `Rule` | `Positive Association And FKG` | `product measures on {0,1}**n are positively associated (Harris inequality: increasing events are positively correlated); Holley and FKG inequalities extend this to log-supermodular measures` |


#### P02.C03 Sums, Compounds and Mixtures  (leaves 122..133, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 122 | `9690f44a` | `Rule` | `Closure Under Independent Sums` | `Binomial(n_1,p) + Binomial(n_2,p) = Binomial(n_1+n_2,p); Poisson(a) + Poisson(b) = Poisson(a+b); NegBin(r_1,p) + NegBin(r_2,p) = NegBin(r_1+r_2,p); a sum of independent Bernoulli(p_i) with different p_i is Poisson-binomial (no closed form)` |
| 123 | `60475d95` | `Rule` | `Poisson Thinning` | `if N is Poisson(lambda) and each point is kept independently with probability p, the kept and discarded counts are independent Poisson(lambda p) and Poisson(lambda (1-p))` |
| 124 | `4b324cb5` | `Rule` | `Binomial Thinning` | `Binomial(n,p) thinned with retention q is Binomial(n, p q); the thinning operator replaces scalar multiplication in INAR models` |
| 125 | `d05b335a` | `Rule` | `Poisson Splitting By Types` | `N ~ Poisson(lambda) split into k types with probabilities p_i gives independent Poisson(lambda p_i) counts; conversely independent Poisson counts conditioned on their sum n are Multinomial(n, lambda_i / sum lambda_j)` |
| 126 | `b2b61d96` | `Rule` | `Conditioning Poisson On The Sum` | `if X ~ Poisson(a), Y ~ Poisson(b) are independent then X given X + Y = n is Binomial(n, a/(a+b))` |
| 127 | `3f3df044` | `Rule` | `Mixture Of Poisson Laws` | `if Lambda has a random law then N given Lambda ~ Poisson(Lambda) has pgf E[e**(Lambda (z-1))]; Lambda ~ Gamma(shape r, scale theta) gives NegBin(r, p = 1/(1+theta)); Var(N) = E[Lambda] + Var(Lambda) exceeds E[N] unless Lambda is constant` |
| 128 | `c31ca60f` | `Rule` | `Compound Poisson` | `S = sum_(i<=N) X_i with N ~ Poisson(lambda) has pgf exp(lambda (G_X(z) - 1)), mean lambda E[X], variance lambda E[X**2]; closed under independent sums` |
| 129 | `b24814e7` | `Rule` | `Panjer Recursion` | `if P(N = k) = (a + b/k) P(N = k-1) for k >= 1 (Poisson a = 0, binomial a < 0, negative binomial 0 < a < 1) and X in {1,2,...} with pmf f then the compound pmf obeys g_0 = P(N = 0) and g_s = (1/(1 - a f_0)) sum_(j=1..s) (a + b j/s) f_j g_(s-j), costing O(s**2)` |
| 130 | `bfdbb3e0` | `Rule` | `Infinite Divisibility Of Laws On N_0` | `a law on N_0 is infinitely divisible iff its pgf equals exp(sum_(k>=1) lambda_k (z**k - 1)) with lambda_k >= 0 and sum lambda_k < inf (compound Poisson, Feller); Poisson and negative binomial are, Bernoulli and binomial are not` |
| 131 | `a2b017ea` | `Rule` | `Geometric Sum Of Geometric Variables` | `if N is Geometric(p) on {1,2,...} and X_i are iid Geometric(q) on {1,2,...} independent of N then sum_(i<=N) X_i is Geometric(p*q) on {1,2,...}` |
| 132 | `997ec07d` | `Rule` | `Randomly Stopped Sums And Branching` | `S_N with N independent of iid X has G_S = G_N(G_X); iterating gives the generation sizes of a Galton-Watson process (see the Branching Processes part)` |
| 133 | `cb50cce3` | `Rule` | `Total Variation Of Sums` | `for independent X_i and Y_i, TV(sum X_i, sum Y_i) <= sum TV(X_i, Y_i); the basic tool of Poisson approximation` |


### Part P03 — STANDARD DISCRETE DISTRIBUTIONS  (leaves 134..289)


#### P03.C01 Single-Trial And Uniform Families  (leaves 134..139, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 134 | `91fbeded` | `Rule` | `Bernoulli Distribution` | `P(X=1) = p, P(X=0) = 1-p (0 <= p <= 1); mean p, variance p(1-p), skewness (1-2p)/sqrt(p(1-p)), excess kurtosis (1-6p(1-p))/(p(1-p)), pgf 1-p+p*z, entropy -p*log(p)-(1-p)*log(1-p); X**k = X for all k >= 1` |
| 135 | `a6516b83` | `Rule` | `Discrete Uniform On An Integer Interval` | `P(X=k) = 1/n for k = a, a+1, ..., a+n-1; mean a+(n-1)/2, variance (n**2-1)/12, excess kurtosis -6(n**2+1)/(5(n**2-1)), pgf z**a (1-z**n)/(n(1-z)), entropy log n (maximum entropy on n points)` |
| 136 | `ec917957` | `Rule` | `Rademacher Distribution` | `P(X=1) = P(X=-1) = 1/2; mean 0, variance 1, E[X**(2k)] = 1, mgf cosh(t), subgaussian with variance proxy 1 (cosh t <= e**(t**2/2)); sum of n has law 2*Binomial(n,1/2)-n` |
| 137 | `138aff4a` | `Rule` | `Degenerate And Two-Point Distributions` | `a two-point law on {a,b} with P(a) = q is a + (b-a)*Bernoulli(1-q); variance (b-a)**2 q (1-q), at most (b-a)**2/4` |
| 138 | `6547bb95` | `Rule` | `Categorical Distribution` | `P(X=i) = p_i, i = 1..k, sum p_i = 1; the indicator vector is Multinomial(1,p); mean vector p, covariance diag(p) - p*p**T (singular, rank k-1)` |
| 139 | `338b1326` | `Rule` | `Uniform On First n Integers Moments` | `for X uniform on {1,...,n}, E[X] = (n+1)/2, E[X**2] = (n+1)(2n+1)/6, E[X**3] = n(n+1)**2/4` |


#### P03.C02 Binomial Family And Its Relatives  (leaves 140..176, 37 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 140 | `6349992e` | `Rule` | `Binomial Distribution` | `P(X=k) = C(n,k) p**k (1-p)**(n-k), k = 0..n; mean n*p, variance n*p*(1-p), skewness (1-2p)/sqrt(n p (1-p)), excess kurtosis (1-6p(1-p))/(n p (1-p)), pgf (1-p+p*z)**n, mgf (1-p+p*e**t)**n, Fisher information n/(p(1-p))` |
| 141 | `5badcc06` | `Rule` | `Binomial Mode And Median` | `mode floor((n+1)p) (also (n+1)p - 1 when (n+1)p is an integer); a median is floor(n p) or ceil(n p) (Kaas-Buhrman); the pmf is log-concave and unimodal, ratio P(k+1)/P(k) = (n-k) p / ((k+1)(1-p))` |
| 142 | `4e894a69` | `Rule` | `Binomial cdf As Beta Integral` | `P(X <= k) = I_(1-p)(n-k, k+1) = (n-k) C(n,k) integral(0..1-p) t**(n-k-1) (1-t)**k dt (regularised incomplete beta); equivalently P(X >= k) = I_p(k, n-k+1)` |
| 143 | `36e3fb39` | `Rule` | `Binomial Recurrence In n` | `P_n,p(k) = p P_(n-1),p(k-1) + (1-p) P_(n-1),p(k); the pmf rows are weighted Pascal triangles (Pascal Triangle Rows in the Combinatorics catalogue)` |
| 144 | `61cc324d` | `Rule` | `Binomial Sum Identities` | `sum_k k*C(n,k) p**k q**(n-k) = n p; sum_k C(n,k)**2 = C(2n,n) gives P(Binomial(2n,1/2) = n) = C(2n,n)/4**n ~ 1/sqrt(pi n)` |
| 145 | `2ae65b55` | `Rule` | `Binomial Even-Parity Probability` | `P(X even) = (1 + (1-2p)**n)/2 and P(X odd) = (1 - (1-2p)**n)/2, the exact bias of a parity of n independent biased bits` |
| 146 | `2a6fb321` | `Rule` | `Symmetric Binomial Central Probability` | `P(Binomial(2n,1/2) = n) = C(2n,n)/4**n = (1/sqrt(pi n)) (1 - 1/(8n) + 1/(128 n**2) + O(n**(-3))) (Stirling)` |
| 147 | `8507490e` | `Rule` | `Poisson Distribution` | `P(X=k) = e**(-lambda) lambda**k / k!, k >= 0, lambda > 0; mean lambda, variance lambda, skewness lambda**(-1/2), excess kurtosis 1/lambda, pgf e**(lambda (z-1)), mode ceil(lambda)-1 and floor(lambda) (two modes when lambda is an integer), median approximately floor(lambda + 1/3 - 1/(50 lambda))` |
| 148 | `a0bd3f4a` | `Rule` | `Poisson cdf As Gamma Tail` | `P(Poisson(lambda) <= k) = Q(k+1, lambda) = Gamma(k+1, lambda)/k! = P(Gamma(k+1, 1) > lambda); also P(Poisson(lambda) >= k) = P(Gamma(k,1) <= lambda) (Poisson process duality)` |
| 149 | `d8c6465d` | `Rule` | `Poisson Entropy` | `H = lambda (1 - ln lambda) + e**(-lambda) sum_k lambda**k ln(k!) / k!, asymptotically (1/2) ln(2 pi e lambda) - 1/(12 lambda) - 1/(24 lambda**2) - 19/(360 lambda**3) + O(lambda**(-4))` |
| 150 | `7ec44a62` | `Rule` | `Poisson Moments And Touchard` | `E[X**n] = sum_k S(n,k) lambda**k = T_n(lambda) (Touchard polynomial); E[(X)_k] = lambda**k; E[X**n] at lambda = 1 equals the Bell number B_n` |
| 151 | `66cfc143` | `Rule` | `Poisson Recurrences` | `P(k+1) = lambda P(k)/(k+1); k P(k) = lambda P(k-1); the Chen-Stein identity E[lambda f(X+1) - X f(X)] = 0 characterises Poisson(lambda) among laws on N_0` |
| 152 | `9bf376d1` | `Rule` | `Poisson Distribution Maximum Entropy` | `among laws on N_0 with prescribed mean the Poisson is not the max-entropy law (that is the geometric); the Poisson maximises entropy among sums of independent Bernoulli variables with fixed mean (Harremoes, Johnson)` |
| 153 | `7aa62f10` | `Rule` | `Geometric Distribution On Trials` | `P(X=k) = (1-p)**(k-1) p, k >= 1, 0 < p <= 1; mean 1/p, variance (1-p)/p**2, skewness (2-p)/sqrt(1-p), excess kurtosis 6 + p**2/(1-p), pgf p z/(1-(1-p) z), median ceil(-1/log2(1-p)), memoryless: P(X > m+n \| X > m) = P(X > n)` |
| 154 | `a6539c16` | `Rule` | `Geometric Distribution On Failures` | `P(Y=k) = (1-p)**k p, k >= 0 (Y = X - 1); mean (1-p)/p, variance (1-p)/p**2, pgf p/(1-(1-p) z); the only memoryless laws on N_0 are geometric` |
| 155 | `eaad6be9` | `Rule` | `Geometric Maximum Entropy` | `among laws on N_0 with mean m the geometric with p = 1/(1+m) has maximal entropy (1+m) log(1+m) - m log m` |
| 156 | `80a0117c` | `Rule` | `Minimum Of Geometrics` | `min of independent Geometric(p_i) variables on trials is Geometric(1 - prod(1 - p_i)); max has cdf prod (1-(1-p_i)**k)` |
| 157 | `f54bc4db` | `Rule` | `Negative Binomial Distribution (Failures)` | `P(X=k) = C(k+r-1,k) p**r (1-p)**k, k >= 0, r > 0 real; mean r(1-p)/p, variance r(1-p)/p**2, skewness (2-p)/sqrt(r(1-p)), pgf (p/(1-(1-p) z))**r; for integer r it is the count of failures before the r-th success` |
| 158 | `70e2d2f5` | `Rule` | `Negative Binomial Distribution (Trials)` | `P(N=n) = C(n-1,r-1) p**r (1-p)**(n-r), n >= r; mean r/p, variance r(1-p)/p**2, pgf (p z/(1-(1-p) z))**r; N = X + r` |
| 159 | `d79ff072` | `Rule` | `Negative Binomial As Sum And Mixture: sum of r iid Geometric(p) variables; Poisson(Lambda) mixture with Lambda ~ Gamma(r, scale (1-p)/p); the limit r` | `inf with r(1-p)/p = mu fixed is Poisson(mu)` |
| 160 | `13551dd0` | `Rule` | `Binomial Negative Binomial Duality` | `P(NB trials N <= n) = P(Binomial(n,p) >= r); equivalently the r-th success occurs by trial n iff at least r successes occur in the first n trials` |
| 161 | `b01c7a7e` | `Rule` | `Negative Binomial Mean Variance Parametrisation: with mean mu and dispersion r the variance is mu + mu**2/r (NB2, quadratic), the Poisson limit is r` | `inf; the linear NB1 form has variance (1+delta) mu` |
| 162 | `96152938` | `Rule` | `Hypergeometric Distribution` | `P(X=k) = C(K,k) C(N-K,n-k)/C(N,n), max(0,n+K-N) <= k <= min(n,K); mean n K/N, variance n (K/N)(1-K/N)(N-n)/(N-1), skewness (N-2K)(N-1)**(1/2)(N-2n)/([n K (N-K)(N-n)]**(1/2) (N-2))` |
| 163 | `cec9be38` | `Rule` | `Hypergeometric Symmetries` | `C(K,k)C(N-K,n-k)/C(N,n) is symmetric in (K,n) swapped and in (k, n-k) with K, N-K swapped; mode floor((n+1)(K+1)/(N+2))` |
| 164 | `0cdb0d13` | `Rule` | `Hypergeometric To Binomial: for fixed n and K/N = p the pmf approaches Binomial(n,p) as N` | `inf; the total variation distance is at most the repeat probability 1 - N!/((N-n)! N**n) <= n(n-1)/(2N) (coupling of draws with and without replacement)` |
| 165 | `a260eef5` | `Rule` | `Finite Population Correction` | `sampling without replacement multiplies the variance of the sample sum by (N-n)/(N-1) relative to sampling with replacement; the mean is the same` |
| 166 | `45115561` | `Rule` | `Multivariate Hypergeometric` | `P(x_1..x_c) = prod_i C(K_i,x_i)/C(N,n) with sum x_i = n; mean n K_i/N, variance n (K_i/N)(1-K_i/N)(N-n)/(N-1), covariance -n (K_i K_j/N**2)(N-n)/(N-1)` |
| 167 | `97539df3` | `Rule` | `Negative Hypergeometric Distribution` | `successes before the r-th failure when sampling without replacement from N items with K successes: P(X=k) = C(k+r-1,k) C(N-r-k, K-k)/C(N,K), k = 0..K; mean r K/(N-K+1), variance r K (N+1)(N-K-r+1)/((N-K+1)**2 (N-K+2))` |
| 168 | `429f7039` | `Rule` | `Noncentral Hypergeometric Distributions` | `Fisher form P(k) proportional to C(K,k) C(N-K,n-k) omega**k (conditional on the total of independent binomials), Wallenius form from biased sequential urn draws with weights omega and 1 (not equal to Fisher unless omega = 1)` |
| 169 | `365d807d` | `Rule` | `Beta-Binomial Distribution` | `P(X=k) = C(n,k) B(k+alpha, n-k+beta)/B(alpha,beta), alpha, beta > 0; mean n alpha/(alpha+beta), variance n alpha beta (alpha+beta+n)/((alpha+beta)**2 (alpha+beta+1)); a Binomial(n,P) with P ~ Beta(alpha,beta); pgf 2F1(-n,alpha;alpha+beta;1-z)` |
| 170 | `a2bf289e` | `Rule` | `Beta-Binomial Overdispersion: variance equals binomial variance times 1 + (n-1) rho with intraclass correlation rho = 1/(alpha+beta+1); alpha, beta` | `inf with fixed ratio gives Binomial, alpha = beta = 1 gives discrete uniform on 0..n` |
| 171 | `41e3f877` | `Rule` | `Polya Urn Distribution` | `drawing n balls from an urn with a red and b black, returning each ball with c extra of the same colour, gives the Beta-Binomial(n, a/c, b/c) law of the number of reds` |
| 172 | `71e1603b` | `Rule` | `Beta-Negative-Binomial Distribution` | `P(X=k) = Gamma(r+k)/(k! Gamma(r)) B(alpha+r, beta+k)/B(alpha,beta), k >= 0; mean r beta/(alpha-1) for alpha > 1, variance r beta (r+alpha-1)(beta+alpha-1)/((alpha-2)(alpha-1)**2) for alpha > 2; a NB(r,P) with P ~ Beta(alpha,beta)` |
| 173 | `4dbab0f0` | `Rule` | `Multinomial Distribution` | `P(x) = n!/(x_1!...x_k!) prod p_i**x_i on sum x_i = n; mean n p_i, variance n p_i(1-p_i), covariance -n p_i p_j, pgf (sum p_i z_i)**n, marginals Binomial(n,p_i), conditionals Binomial(n - x_j, p_i/(1-p_j))` |
| 174 | `c16115fa` | `Rule` | `Multinomial As Conditioned Poissons` | `independent Poisson(lambda_i) counts conditioned on sum n are Multinomial(n, lambda_i/sum lambda); the Poissonisation trick turns balls-in-bins into independent counts with factor sqrt(n) loss at most` |
| 175 | `f486f3bb` | `Rule` | `Dirichlet-Multinomial Distribution` | `P(x) = n! Gamma(A)/Gamma(n+A) prod_i Gamma(x_i+alpha_i)/(x_i! Gamma(alpha_i)), A = sum alpha_i; mean n alpha_i/A, variance n (alpha_i/A)(1-alpha_i/A)(n+A)/(1+A), covariance -n (alpha_i alpha_j/A**2)(n+A)/(1+A); a Multinomial with p ~ Dirichlet(alpha)` |
| 176 | `908143c8` | `Rule` | `Multinomial Coefficient Counting Identity` | `sum over compositions of n into k parts of n!/(x_1!...x_k!) = k**n, the total number of words; this normalises the multinomial law with p_i = 1/k` |


#### P03.C03 Heavy-Tailed And Power-Law Families  (leaves 177..185, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 177 | `09ef2489` | `Rule` | `Zeta Distribution` | `P(X=k) = k**(-s)/zeta(s), k >= 1, s > 1; mean zeta(s-1)/zeta(s) for s > 2, variance zeta(s-2)/zeta(s) - (zeta(s-1)/zeta(s))**2 for s > 3, pgf Li_s(z)/zeta(s); m-th moment finite iff s > m+1; exact tail P(X >= k) ~ k**(1-s)/((s-1) zeta(s))` |
| 178 | `539c69be` | `Rule` | `Zipf Distribution (Finite)` | `P(X=k) = k**(-s)/H_(N,s), k = 1..N, H_(N,s) = sum_(j=1..N) j**(-s); mean H_(N,s-1)/H_(N,s), variance H_(N,s-2)/H_(N,s) - (H_(N,s-1)/H_(N,s))**2, defined for every real s >= 0 (s = 0 uniform)` |
| 179 | `6decb482` | `Rule` | `Zipf Mandelbrot Distribution` | `P(X=k) = (k+q)**(-s)/H_(N,q,s), k = 1..N, H_(N,q,s) = sum_j (j+q)**(-s), q >= 0; with N = inf and s > 1 the normaliser is the Hurwitz zeta function zeta(s, 1+q)` |
| 180 | `292c4cf1` | `Rule` | `Yule-Simon Distribution` | `P(X=k) = rho B(k, rho+1) = rho Gamma(k) Gamma(rho+1)/Gamma(k+rho+1), k >= 1, rho > 0; mean rho/(rho-1) for rho > 1, variance rho**2/((rho-1)**2 (rho-2)) for rho > 2, tail P(X > k) = k B(k, rho+1) ~ k**(-rho)` |
| 181 | `4a8dd798` | `Rule` | `Sibuya Distribution` | `P(X=k) = alpha (1-alpha)_(k-1)/k! = (-1)**(k+1) C(alpha,k), k >= 1, 0 < alpha < 1; pgf 1-(1-z)**alpha, infinite mean, tail P(X > k) ~ k**(-alpha)/Gamma(1-alpha); the first-success time of Bernoulli trials with success probability alpha/k at trial k` |
| 182 | `20035b1d` | `Rule` | `Gauss-Kuzmin Distribution` | `P(X=k) = -log2(1 - 1/(k+1)**2), k >= 1, the limiting law of a partial quotient of the continued fraction of a uniform real in (0,1); infinite mean (tail ~ 1/(k ln 2)); see Continued Fraction Expansions and Convergents in the Number Theory catalogue` |
| 183 | `4b3764c1` | `Rule` | `Benford Distribution` | `P(d) = log10(1 + 1/d), d = 1..9, mean 3.4402, the leading digit law of scale-invariant data; generalised to the first n digits P(d_1...d_n) = log10(1 + 1/(d_1...d_n))` |
| 184 | `97b39251` | `Rule` | `Logarithmic Distribution: P(X=k) = -p**k/(k ln(1-p)), k >= 1, 0 < p < 1; mean -p/((1-p) ln(1-p)), variance -p (p + ln(1-p))/((1-p)**2 ln(1-p)**2), pgf ln(1-p z)/ln(1-p); the limit of zero-truncated NB as r` | `0 (Fisher log-series species model)` |
| 185 | `f1f0ff1f` | `Rule` | `Discrete Pareto Law` | `P(X >= k) = k**(-alpha) for k >= 1, alpha > 0, has pmf k**(-alpha) - (k+1)**(-alpha) and mean zeta(alpha) for alpha > 1 (tail-sum formula)` |


#### P03.C04 Poisson-Based And Compound Families  (leaves 186..201, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 186 | `586f0516` | `Rule` | `Skellam Distribution` | `difference of independent Poisson(mu1) and Poisson(mu2); P(X=k) = e**(-(mu1+mu2)) (mu1/mu2)**(k/2) I_k(2 sqrt(mu1 mu2)) for k in Z; mean mu1-mu2, variance mu1+mu2, mgf exp(mu1 (e**t-1) + mu2 (e**(-t)-1)); symmetric when mu1 = mu2` |
| 187 | `bf329e73` | `Rule` | `Poisson Binomial Distribution` | `sum of independent Bernoulli(p_i); mean sum p_i, variance sum p_i(1-p_i), pgf prod (1-p_i+p_i z) (real roots, hence log-concave and ultra-log-concave), variance at most the binomial with the same mean (Hoeffding 1956); pmf in O(n**2) by convolution or O(n log**2 n) by FFT` |
| 188 | `af9a0537` | `Rule` | `Zero-Truncated Poisson` | `P(X=k) = lambda**k/((e**lambda - 1) k!), k >= 1; mean lambda/(1 - e**(-lambda)), variance mean*(lambda + 1 - mean); the conditional law of Poisson given X >= 1` |
| 189 | `f0b79862` | `Rule` | `Zero-Inflated Poisson` | `P(0) = pi + (1-pi) e**(-lambda), P(k) = (1-pi) e**(-lambda) lambda**k/k! for k >= 1; mean (1-pi) lambda, variance (1-pi) lambda (1 + pi lambda); overdispersed relative to Poisson for pi > 0` |
| 190 | `f8003247` | `Rule` | `Hermite Distribution` | `X = Y_1 + 2 Y_2 with independent Poisson(a_1), Poisson(a_2); pgf exp(a_1 (z-1) + a_2 (z**2-1)), mean a_1 + 2 a_2, variance a_1 + 4 a_2, pmf by the recursion (k+1) P(k+1) = a_1 P(k) + 2 a_2 P(k-1)` |
| 191 | `d5e2ceaa` | `Rule` | `Neyman Type A Distribution` | `compound Poisson(lambda) of Poisson(phi) clusters; pgf exp(lambda (e**(phi (z-1)) - 1)), mean lambda phi, variance lambda phi (1+phi), contagious clustering model` |
| 192 | `98fab596` | `Rule` | `Polya-Aeppli Distribution` | `compound Poisson(lambda) of Geometric(1-rho) on {1,2,...}; pgf exp(lambda ((1-rho) z/(1-rho z) - 1)), mean lambda/(1-rho), variance lambda (1+rho)/(1-rho)**2` |
| 193 | `803379bb` | `Rule` | `Delaporte Distribution` | `sum of an independent Poisson(lambda) and a NB variable; mean and variance add; a Poisson mixture with shifted-gamma intensity, variance exceeds the mean by the gamma part` |
| 194 | `9e2baf31` | `Rule` | `Generalised Poisson Distribution (Consul-Jain)` | `P(X=k) = theta (theta + lambda k)**(k-1) e**(-theta - lambda k)/k!, theta > 0, 0 <= lambda < 1; mean theta/(1-lambda), variance theta/(1-lambda)**3; lambda = 0 is Poisson, a Lagrangian distribution from the Lagrange expansion` |
| 195 | `25a2cba3` | `Rule` | `Borel Distribution` | `P(X=n) = e**(-mu n) (mu n)**(n-1)/n!, n >= 1, 0 <= mu <= 1; the total progeny of a Galton-Watson process with Poisson(mu) offspring; mean 1/(1-mu), variance mu/(1-mu)**3 for mu < 1; pgf -W_0(-mu e**(-mu) z)/mu (Lambert W)` |
| 196 | `0d50faa6` | `Rule` | `Borel-Tanner Distribution` | `P(X=k) = (n/k) e**(-mu k) (mu k)**(k-n)/(k-n)!, k >= n; total progeny of Poisson(mu) branching started from n ancestors; mean n/(1-mu), variance n mu/(1-mu)**3, a subcritical queue busy-period count` |
| 197 | `5aa8f61a` | `Rule` | `Conway-Maxwell-Poisson Distribution: P(X=k) = lambda**k/((k!)**nu Z(lambda,nu)), Z = sum_j lambda**j/(j!)**nu, nu >= 0; nu = 1 Poisson, nu = 0 geometric (lambda < 1), nu` | `inf Bernoulli with success probability lambda/(1+lambda); nu < 1 over-dispersed and nu > 1 under-dispersed; mean and variance by derivatives of log Z` |
| 198 | `290e259f` | `Rule` | `Discrete Gaussian Distribution` | `P(X=k) proportional to exp(-k**2/(2 sigma**2)) on Z; variance equals sigma**2 up to an error exponentially small in sigma**2 (Poisson summation, theta function), tails sub-Gaussian; the noise law of lattice-based cryptography` |
| 199 | `17d212d8` | `Rule` | `Two-Sided Geometric (Discrete Laplace)` | `P(X=k) = ((1-p)/(1+p)) p**\|k\|, k in Z, 0 <= p < 1; mean 0, variance 2p/(1-p)**2, the difference of two iid Geometric(1-p) variables on N_0 and the noise of the geometric mechanism in differential privacy` |
| 200 | `fcca2b72` | `Rule` | `Discrete Weibull Distribution` | `P(X >= k) = q**(k**beta), k >= 0, 0 < q < 1, beta > 0; hazard P(X=k \| X >= k) = 1 - q**((k+1)**beta - k**beta); beta = 1 is geometric` |
| 201 | `b8d7c74a` | `Rule` | `Planck Distribution` | `P(X=k) = (1-e**(-a)) e**(-a k), k >= 0, a > 0 (geometric with p = 1 - e**(-a)); occupation-number law of a bosonic mode at inverse temperature a` |


#### P03.C05 Permutation-Statistic And Occupancy Distributions  (leaves 202..214, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 202 | `88e35c82` | `Rule` | `Fixed Points Of Random Permutation: P(X=k) = (1/k!) sum_(j=0..n-k) (-1)**j/j!` | `e**(-1)/k! as n -> inf; for n >= 2 the mean and variance are both 1 and the first n moments equal those of Poisson(1) (rencontres numbers in the Combinatorics catalogue)` |
| 203 | `ecdf738c` | `Rule` | `Cycles Of Random Permutation` | `number of cycles has pgf z(z+1)...(z+n-1)/n! = sum_k c(n,k) z**k/n! (unsigned Stirling numbers of the first kind), mean H_n, variance H_n - H_n**(2), asymptotically normal with mean and variance ln n; a sum of independent Bernoulli(1/i), i = 1..n` |
| 204 | `4becf367` | `Rule` | `Inversions Of Random Permutation` | `pgf prod_(i=1..n) (1 + z + ... + z**(i-1))/i, mean n(n-1)/4, variance n(n-1)(2n+5)/72, the Mahonian distribution; under the Mallows measure weights q**inv with Mahonian generating function prod [i]_q` |
| 205 | `a404be88` | `Rule` | `Descents Of Random Permutation` | `Eulerian distribution P(k descents) = A(n,k)/n!, mean (n-1)/2, variance (n+1)/12 for n >= 2, asymptotically normal; the same law as the integer part of a sum of n uniform variables` |
| 206 | `17e58c33` | `Rule` | `Records In Random Order` | `number of left-to-right maxima in a uniform permutation is a sum of independent Bernoulli(1/i), same law as the cycle count; mean H_n, variance H_n - H_n**(2)` |
| 207 | `c7007ad4` | `Rule` | `Ewens Sampling Formula` | `P(a_1,...,a_n) = n!/(theta (theta+1)...(theta+n-1)) prod_(j=1..n) (theta/j)**(a_j)/a_j! with sum j a_j = n, the cycle-count law under the weight theta**(cycles); expected number of cycles sum_(i=1..n) theta/(theta+i-1); theta = 1 is the uniform permutation` |
| 208 | `b562beef` | `Rule` | `Chinese Restaurant Cycle Counts` | `the number of tables after n customers with parameter theta has pgf prod_(i=0..n-1) (theta z + i)/(theta + i); mean sum_(i<n) theta/(theta+i)` |
| 209 | `8f0023ed` | `Rule` | `Occupancy Number Distribution` | `for m balls into n bins uniformly, P(exactly j bins occupied) = C(n,j) j! S(m,j)/n**m with S the Stirling numbers of the second kind; P(no empty bin) = n! S(m,n)/n**m` |
| 210 | `c33ab62c` | `Rule` | `Number Of Empty Bins` | `m balls into n bins: E = n (1-1/n)**m, Var = n (1-1/n)**m + n(n-1)(1-2/n)**m - n**2 (1-1/n)**(2m); Poisson(n e**(-m/n)) limit when m = n log n + c n` |
| 211 | `dd3c1da4` | `Rule` | `Coupon Collector Waiting Time Law` | `the time T to see all n equally likely types is a sum of independent Geometric((n-i)/n), i = 0..n-1; P(T = k) = n! S(k-1,n-1)/n**k and pgf prod_(i=0..n-1) ((n-i) z/n)/(1 - i z/n)` |
| 212 | `f91e49ee` | `Rule` | `Discrete Phase-Type Distribution` | `time to absorption of a finite Markov chain with substochastic transient block T and initial vector alpha: P(X=k) = alpha T**(k-1) t with t = 1 - T*1, pgf alpha z (I - zT)**(-1) t, mean alpha (I-T)**(-1) 1` |
| 213 | `1fe5f1d2` | `Rule` | `Maximum Of Geometric Variables` | `the maximum of n iid Geometric(p) variables on trials has cdf (1-(1-p)**k)**n and mean sum_(k>=0) (1 - (1-(1-p)**k)**n) = (ln n + gamma)/lambda + 1/2 + small periodic term, lambda = -ln(1-p) (Gumbel-type fluctuation with lattice correction)` |
| 214 | `d59698c1` | `Rule` | `Longest Head Run: in n fair flips the longest run of heads has mean log2(n) - 2/3 up to a tiny periodic term, and P(L_n < k) obeys a linear recurrence of order k; L_n / log2 n` | `1 almost surely (Erdos-Renyi law)` |


#### P03.C06 Relations, Conjugacy And Limits Between Discrete Laws  (leaves 215..240, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 215 | `9938e39f` | `Rule` | `Poisson Limit Theorem: if n*p_n` | `lambda then C(n,k) p_n**k (1-p_n)**(n-k) -> e**(-lambda) lambda**k/k! for each k (law of rare events); for independent Bernoulli(p_i) with sum lambda the total variation distance to Poisson(lambda) is at most min(1, 1/lambda) sum p_i**2 (Le Cam; the l1 form sum_k \|.\| is twice this)` |
| 216 | `827d3fd7` | `Rule` | `De Moivre-Laplace Theorem: for Binomial(n,p) with k = n p + x sqrt(n p q), x = O(1), P(X=k) = (1/sqrt(2 pi n p q)) e**(-x**2/2) (1 + O(1/sqrt(n))), and P(X <= n p + x sqrt(n p q))` | `Phi(x); local and integral forms of the central limit theorem for Bernoulli sums` |
| 217 | `14572033` | `Rule` | `Poisson Normal Limit: (Poisson(lambda) - lambda)/sqrt(lambda)` | `N(0,1) as lambda -> inf; for integer lambda the Berry-Esseen bound for lambda iid Poisson(1) summands (rho = E\|X-1\|**3, sigma = 1) gives Kolmogorov distance at most 0.4748 rho/sqrt(lambda), with a visible continuity-correction effect of order 1/sqrt(lambda)` |
| 218 | `0ed10a07` | `Rule` | `Negative Binomial To Poisson And Gamma: r` | `inf with r(1-p)/p = mu gives Poisson(mu); p -> 0 with r fixed gives p*X -> Gamma(r,1) in distribution (waiting time scaling)` |
| 219 | `46ee5811` | `Rule` | `Geometric To Exponential: if p` | `0 then p*Geometric(p) -> Exponential(1) in distribution; discrete memorylessness becomes continuous memorylessness` |
| 220 | `9ec86843` | `Rule` | `Binomial To Poisson Process: placing n points uniformly on [0,1] and counting those in [0,t/n] gives Binomial(n,t/n)` | `Poisson(t), the finite-dimensional laws of a Poisson process` |
| 221 | `3b5f7475` | `Rule` | `Hypergeometric To Binomial To Poisson: Hypergeometric(N,K,n)` | `Binomial(n,p) as N -> inf with K/N -> p, -> Poisson(lambda) when additionally n p -> lambda` |
| 222 | `1f68f70b` | `Rule` | `Beta-Binomial To Binomial And Mixing: as alpha + beta` | `inf with alpha/(alpha+beta) = p the law tends to Binomial(n,p); with alpha + beta -> 0 mass concentrates on {0,n} (perfect correlation)` |
| 223 | `d924121d` | `Rule` | `Binomial Conjugacy` | `Beta(a,b) prior with Binomial(n,p) likelihood gives Beta(a+x, b+n-x) posterior and Beta-Binomial predictive; Gamma(a,b) prior with Poisson(lambda t) likelihood gives Gamma(a+x, b+t) and NB predictive` |
| 224 | `b7b81c66` | `Rule` | `Dirichlet-Multinomial Conjugacy` | `Dirichlet(alpha) prior with Multinomial(n,p) counts x gives Dirichlet(alpha+x) posterior and Dirichlet-Multinomial predictive; Geometric with Beta prior gives Beta posterior (a+1, b+x)` |
| 225 | `5c63106b` | `Rule` | `Negative Binomial Poisson-Gamma Representation` | `N given Lambda ~ Poisson(Lambda), Lambda ~ Gamma(r, rate p/(1-p)) is NB(r,p), the standard overdispersion model for count data` |
| 226 | `6787dd43` | `Rule` | `Binomial And Poisson Order Statistics Link` | `for a Poisson process of rate 1 the number of points in [0,t] given n points in [0,T] is Binomial(n, t/T); arrival times are uniform order statistics` |
| 227 | `eea4ce6b` | `Rule` | `Sum Of Geometrics Is Negative Binomial, Sum Of Bernoullis Is Binomial` | `generating functions multiply, (p z/(1-q z))**r and (q+p z)**n respectively` |
| 228 | `67626c3b` | `Rule` | `Hypergeometric As Conditional Binomial` | `if X ~ Binomial(K,p), Y ~ Binomial(N-K,p) independent then X given X+Y = n is Hypergeometric(N,K,n) for every p` |
| 229 | `441e94f8` | `Rule` | `Binomial From Poisson Conditioning` | `the same statement with Poisson in place of binomials gives Binomial(n, a/(a+b)) (see Conditioning Poisson On The Sum)` |
| 230 | `3aca1c3a` | `Rule` | `Log-Concavity` | `Bernoulli sums, binomial, Poisson, geometric, negative binomial (r >= 1) and hypergeometric laws are log-concave; Poisson-binomial, binomial, Poisson are ultra-log-concave (P(k)**2 >= (1+1/k) P(k-1) P(k+1)); log-concave laws on Z are unimodal with exponentially decaying tails` |
| 231 | `914f3de9` | `Rule` | `Ultra-Log-Concave Poisson Domination` | `an ultra-log-concave law with mean lambda has entropy at most that of Poisson(lambda) (Johnson) and variance at most lambda` |
| 232 | `68cf1cf1` | `Rule` | `Stochastic Ordering Of Families` | `Binomial(n,p) increases in p and in n in the usual stochastic order; Poisson(lambda) increases in lambda; NB(r,p) decreases in p; the ordering gives monotone couplings` |
| 233 | `c29df8c5` | `Rule` | `Hazard Rate And Memorylessness` | `the hazard h(k) = P(X=k)/P(X >= k) is constant for the geometric, increasing for binomial and negative binomial with r > 1 (IFR), decreasing for logarithmic and Yule-Simon laws` |
| 234 | `cda0e01e` | `Rule` | `Exponential Family Form` | `Bernoulli, binomial (n fixed), Poisson, geometric, negative binomial (r fixed), multinomial (n fixed) and logarithmic laws are exponential families with natural parameters logit(p), logit(p), log(lambda), log(1-p), log(1-p), log(p_i) and log(p) respectively; moments are derivatives of the log-partition function` |
| 235 | `4d55e3d0` | `Rule` | `Sufficient Statistics And Fisher Information` | `Fisher information for p in Binomial(n,p) is n/(p(1-p)); for lambda in Poisson it is 1/lambda; for p in Geometric (trials) 1/(p**2 (1-p)); for p in NB (failures, r fixed) r/(p**2 (1-p))` |
| 236 | `920c1fc4` | `Rule` | `Maximum Likelihood Estimators` | `Binomial p_hat = x/n (unbiased), Poisson lambda_hat = sample mean (unbiased), geometric on trials p_hat = 1/(sample mean) (biased), multinomial p_hat = counts/n (unbiased), negative binomial with r known p_hat = r/(r + mean of failures) (biased)` |
| 237 | `7b4caff6` | `Rule` | `Unbiased Estimation Of Poisson Probabilities` | `for a sample of n iid Poisson(lambda) with sum T, the UMVU estimator of P(X=0) = e**(-lambda) is (1 - 1/n)**T, of lambda**2 is T(T-1)/n**2` |
| 238 | `bef139b6` | `Rule` | `Method Of Moments For Count Models` | `NB2 with mean mu and dispersion r: r_hat = mu**2/(s**2 - mu) when the sample variance s**2 exceeds the mean, no finite estimate otherwise (Poisson limit)` |
| 239 | `474d5f5d` | `Rule` | `Falling Factorial Moments Of Standard Laws` | `E[(X)_j] = (n)_j p**j for Binomial(n,p), lambda**j for Poisson(lambda), and r(r+1)...(r+j-1) ((1-p)/p)**j for NB(r,p) on failures` |
| 240 | `ddc7ea1d` | `Rule` | `Probability Integral And Randomised Transform` | `for any discrete F and U uniform on (0,1) independent, F(X-) + U (F(X) - F(X-)) is uniform on (0,1); used for exact randomised tests and for continuity corrections` |


#### P03.C07 Machine-Computed Discrete Distribution Tables  (leaves 241..258, 18 leaves)

| ord | key | kind | expression | Computed values |
|---:|:---|:---|:---|:---|
| | | | **Poisson pmf values exp(-lambda) lambda to the k over k factorial (8 decimals)** | |
| 241 | `cb0d2936` | `Row` | `lambda = 0.5, k = 0..8` | `0.60653066, 0.30326533, 0.07581633, 0.01263606, 0.00157951, 0.00015795, 0.00001316, 0.00000094, 0.00000006` |
| 242 | `68fabb90` | `Row` | `lambda = 1, k = 0..8` | `0.36787944, 0.36787944, 0.18393972, 0.06131324, 0.01532831, 0.00306566, 0.00051094, 0.00007299, 0.00000912` |
| 243 | `f75f4c5f` | `Row` | `lambda = 2, k = 0..8` | `0.13533528, 0.27067057, 0.27067057, 0.18044704, 0.09022352, 0.03608941, 0.01202980, 0.00343709, 0.00085927` |
| 244 | `7b8fe23f` | `Row` | `lambda = 5, k = 0..12` | `0.00673795, 0.03368973, 0.08422434, 0.14037390, 0.17546737, 0.17546737, 0.14622281, 0.10444486, 0.06527804, 0.03626558, 0.01813279, 0.00824218, 0.00343424` |
| 245 | `cedb1402` | `Row` | `lambda = 10, k = 0..15` | `0.00004540, 0.00045400, 0.00227000, 0.00756665, 0.01891664, 0.03783327, 0.06305546, 0.09007923, 0.11259903, 0.12511004, 0.12511004, 0.11373640, 0.09478033, 0.07290795, 0.05207710, 0.03471807` |
| | | | **Binomial tail versus Poisson and normal approximations (exact sums)** | |
| 246 | `4b458520` | `Row` | `P(Binomial(100,0.05) <= 3)` | `exact 0.257839, Poisson(5.0) 0.265026, normal with continuity correction 0.245649, normal without 0.179398` |
| 247 | `cb518793` | `Row` | `P(Binomial(100,0.05) <= 8)` | `exact 0.936910, Poisson(5.0) 0.931906, normal with continuity correction 0.945853, normal without 0.915666` |
| 248 | `4b3aba05` | `Row` | `P(Binomial(50,0.5) <= 20)` | `exact 0.101319, Poisson(25.0) 0.185492, normal with continuity correction 0.101546, normal without 0.078650` |
| 249 | `006614c1` | `Row` | `P(Binomial(1000,0.001) <= 2)` | `exact 0.919791, Poisson(1.0) 0.919699, normal with continuity correction 0.933290, normal without 0.841466` |
| 250 | `36196bf8` | `Row` | `P(Binomial(20,0.3) <= 4)` | `exact 0.237508, Poisson(6.0) 0.285057, normal with continuity correction 0.232107, normal without 0.164557` |
| | | | **Entropy in bits of named laws (exact sums)** | |
| 251 | `ea65f6de` | `Row` | `Binomial(10,1/2)` | `2.706429` |
| 252 | `657e8b34` | `Row` | `Binomial(100,1/2)` | `4.369011; normal approximation 0.5*log2(2*pi*e*25) = 4.369024` |
| 253 | `541f9ed6` | `Row` | `Poisson(5)` | `3.180270` |
| 254 | `95da8bcb` | `Row` | `Geometric(1/2) on trials` | `2.000000 (exactly 2 bits)` |
| 255 | `4b8d3542` | `Row` | `Geometric(1/10) on trials` | `4.689956; formula (-(1-p)log2(1-p) - p log2 p)/p = 4.689956` |
| 256 | `5e3daf48` | `Row` | `Uniform on 52 cards` | `5.700440 = log2(52)` |
| 257 | `1b7f8140` | `Row` | `Benford leading digit` | `2.875916` |
| | | | **Poisson median versus the approximation floor(lambda + 1/3 - 1/(50 lambda))** | |
| 258 | `fc6f5ec5` | `Row` | `lambda = 0.1, 0.2, ..., 39.9` | `median equals the approximation for 399 of 399 grid values; the median is the smallest k with P(X<=k) >= 1/2` |


#### P03.C08 Exact Sampling Algorithms For Discrete Laws  (leaves 259..289, 31 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 259 | `1b3f82d0` | `Rule` | `Inversion By Sequential Search` | `draw U uniform, return the least k with F(k) >= U; expected number of comparisons E[X] + 1 on support {0,1,...} (visit in decreasing probability order to minimise); exact in real arithmetic, float64 resolves only multiples of 2**(-53) so tail events below 1e-16 are never produced` |
| 260 | `3a47006b` | `Rule` | `Inversion By Binary Search On A Cdf Table` | `O(n) setup, O(log n) per draw; a Fenwick (binary indexed) tree supports O(log n) draw and O(log n) probability update for dynamic weights` |
| 261 | `0b12c614` | `Rule` | `Walker Alias Method` | `tables U_i and K_i of size n built in O(n) time (Vose version pairs each underfull entry with an overfull one, at most n-1 steps and numerically stable); a draw uses i = floor(n*x) and one comparison y < U_i, so O(1) per sample with 2 uniforms or 1 uniform split into index and fractional part; the induced law equals p exactly` |
| 262 | `6d6a5623` | `Rule` | `Alias Table Construction Stability` | `Vose processes small and large worklists, and entries left over by rounding are set to U = 1; the naive Walker construction can loop incorrectly in floating point; the table memory is 2n words` |
| 263 | `ec0fe526` | `Rule` | `Knuth-Yao Optimal DDG Tree Sampler` | `a discrete distribution generating tree whose level k has one leaf for each outcome whose binary expansion has a 1 in position k; draws a sample from fair bits with expected number of bits E, H(p) <= E < H(p) + 2, and E = H(p) exactly when all p_i are dyadic (entropy bound in Entropy part); space O(n k) for k-bit probabilities` |
| 264 | `5bdb5dc1` | `Rule` | `Fast Loaded Dice Roller` | `with integer weights summing to m (padded to the next power of two 2**k with an extra outcome) a DDG-tree sampler of size linear in the bits of the input uses on average at most H(p) + 6 fair bits per sample (Saad, Freer, Rinard, Mansinghka 2020) and is exact` |
| 265 | `78ce8ac0` | `Rule` | `Fast Dice Roller (Lumbroso)` | `uniform integer in [0,n) from fair bits by the state (v,c): v := 2v, c := 2c + bit, if v >= n then (if c < n return c else v -= n, c -= n); exact, no division, expected number of bits < log2(n) + 2 and equal to log2 n for n a power of two (verified by exact state enumeration)` |
| 266 | `314be92c` | `Rule` | `Nearly Divisionless Bounded Integer (Lemire)` | `for w-bit random words, the product x*n gives the integer in the high word and the low word is checked against (2**w - n) mod n, so a division is needed only with probability < n/2**w; exact uniform` |
| 267 | `3e873c79` | `Rule` | `Naive Modulo Bias` | `rand() mod n over 2**w equally likely words is not uniform unless n divides 2**w; the relative bias of any value is at most n/2**w; Fisher-Yates with a biased index is not uniform (n**n not divisible by n! for n = 5: 3125 versus 120)` |
| 268 | `50b62bae` | `Rule` | `Rejection Sampling For Discrete Laws` | `with proposal q and M >= sup_k p_k/q_k, accept with probability p_k/(M q_k); expected number of proposals M, exact; for unnormalised weights only ratios are needed` |
| 269 | `db288681` | `Rule` | `Binomial Sampling` | `inversion costs O(n p) expected (n p <= 10 recommended); sum of n Bernoulli is O(n); the waiting-time (geometric skip) method costs O(n p + 1); BTPE (Kachitvichyanukul-Schmeiser) and BTRS (Hormann) transformed-rejection give O(1) expected time for n p >= 10 to 30` |
| 270 | `7534e561` | `Rule` | `Poisson Sampling` | `Knuth multiplication multiplies uniforms until the product falls below e**(-lambda), using lambda + 1 uniforms on average (verified), safe only while e**(-lambda) is representable (lambda below about 700 in float64); for lambda >= 10 use PTRS (Hormann) or Atkinson rejection with O(1) expected time; Poisson(lambda) is also a sum of m independent Poisson(lambda/m) variables` |
| 271 | `ee332d07` | `Rule` | `Geometric Sampling` | `X = 1 + floor(ln U/ln(1-p)) on trials is exactly Geometric(p) in real arithmetic because P(floor(ln U/ln q) >= k) = P(U <= q**k) = q**k; for very small p use a log1p based implementation` |
| 272 | `b28e4046` | `Rule` | `Negative Binomial Sampling` | `draw Lambda ~ Gamma(r, scale (1-p)/p) then Poisson(Lambda) (exact for real r > 0), or sum r geometrics for small integer r in O(r)` |
| 273 | `6c7cfbb3` | `Rule` | `Hypergeometric Sampling` | `sequential urn simulation O(n); inversion from the mode (HIN) for small variance; H2PE (Kachitvichyanukul-Schmeiser) and ratio-of-uniforms (HRUA, Stadlober) have O(1) expected time for large parameters` |
| 274 | `13a81a7b` | `Rule` | `Multinomial Sampling` | `draw X_1 ~ Binomial(n,p_1), X_2 ~ Binomial(n-X_1, p_2/(1-p_1)), ... for k-1 binomial draws (exact, verified identity on small cases); for n << k use sorted uniforms with an alias or cumulative table in O(n log k)` |
| 275 | `f402a3df` | `Rule` | `Dirichlet-Multinomial And Beta-Binomial Sampling` | `draw the mixing Beta or Dirichlet variate and then the binomial or multinomial draw, or run the Polya urn directly n steps; both exact` |
| 276 | `9576a9e8` | `Rule` | `Zipf And Zeta Sampling` | `Devroye rejection with the Pareto-type proposal X = floor(U**(-1/(s-1))): draw V uniform, T = (1+1/X)**(s-1), accept when V*X*(T-1)/(2**(s-1)-1) <= T/2**(s-1); measured acceptance rate 0.72 to 0.999 for s between 1.05 and 10 (about 0.745 at s = 2.5, pmf checked by chi-square on 10**6 draws); for finite Zipf with large N use alias or the rejection-inversion method of Hormann-Derflinger` |
| 277 | `cb3a65ac` | `Rule` | `Logarithmic Series Sampling` | `Kemp chop-down inversion on pmf recursion P(k+1) = P(k) p k/(k+1), or the compound method with a uniform and a geometric variate (Devroye) in O(1) expected time` |
| 278 | `970f013b` | `Rule` | `Discrete Gaussian Exact Sampling (Canonne-Kamath-Steinke)` | `sample a discrete Laplace proposal with scale t = floor(sigma) + 1, accept with Bernoulli(exp(-(\|y\| - sigma**2/t)**2/(2 sigma**2))); the Bernoulli(exp(-gamma)) for rational gamma in [0,1] uses the process A_k ~ Bernoulli(gamma/k) and P(first failure index K is odd) = e**(-gamma) (verified); no floating point, exact, expected O(1) iterations` |
| 279 | `0bae73ab` | `Rule` | `Gumbel-Max Trick` | `argmax_i (log w_i + G_i) with iid standard Gumbel G_i selects i with probability w_i/sum w (verified by quadrature); the exponential-race form argmin E_i/w_i is the same; the basis of parallel categorical sampling and of the Gumbel-top-k trick for sampling k items without replacement` |
| 280 | `6580fcec` | `Rule` | `Weighted Sampling Without Replacement (Efraimidis-Spirakis)` | `key_i = U_i**(1/w_i), take the k largest keys; one pass, O(n log k) or O(k log(n/k)) with exponential jumps (A-ExpJ); the first selection has probability w_i/sum w (verified)` |
| 281 | `19463363` | `Rule` | `Fisher-Yates (Knuth) Shuffle` | `for i = n-1 down to 1 swap a[i] with a[j], j uniform on {0,...,i}; each of the n! permutations arises from exactly one choice sequence (exhaustively verified for n = 5), n-1 swaps, needs at least log2(n!) = n log2 n - 1.443 n + O(log n) random bits` |
| 282 | `7db68d5c` | `Rule` | `Sattolo Algorithm` | `the same loop with j uniform on {0,...,i-1} produces a uniform random n-cycle ((n-1)! outcomes, each exactly once; verified for n = 5), a derangement but not uniform over derangements` |
| 283 | `5ef210a2` | `Rule` | `Reservoir Sampling Algorithm R` | `keep the first k items, then for item i > k draw j uniform on {1,...,i} and replace slot j if j <= k; every k-subset is equally likely (exactly verified for n = 7, k = 3), one pass, O(n) time, O(k) space, unknown stream length` |
| 284 | `8a9fe9d3` | `Rule` | `Reservoir Sampling Algorithm L And Vitter Z` | `skip lengths drawn directly from their distribution reduce the expected random draws and time to O(k (1 + log(n/k))) (Li 1994, Vitter 1985)` |
| 285 | `d0ff7142` | `Rule` | `Floyd Subset Sampling` | `for j = n-k+1..n draw t uniform on {1,...,j}, add j if t is already chosen else add t; uniform k-subset with exactly k random integers and O(k) space (exhaustively verified for n = 7, k = 3)` |
| 286 | `616f763e` | `Rule` | `Von Neumann Extractor` | `from pairs of independent biased bits output the first bit when the two differ; each output bit is exactly unbiased and a pair yields an output with probability 2p(1-p), so p(1-p) bits per input bit against the entropy limit h(p) (binary entropy); Elias and Peres schemes approach h(p) per input bit` |
| 287 | `3c91af5f` | `Rule` | `Bernoulli Factory` | `from independent Bernoulli(p) coins with p unknown simulate Bernoulli(f(p)); possible iff f is continuous and satisfies polynomial bounds away from 0 and 1 (Keane-O'Brien), e.g. f(p) = 2p is achievable on p <= 1/2 - eps (Nacu-Peres) while f(p) = 2p on all [0,1/2] is not` |
| 288 | `cfe916cc` | `Rule` | `Poissonisation And De-Poissonisation` | `replacing a fixed sample size n by Poisson(n) makes bin counts independent Poisson(n p_i); a statement of probability at most delta under Poisson sampling holds under fixed n with probability at most delta*e*sqrt(n) (monotone events: at most 2 delta)` |
| 289 | `757c82fa` | `Rule` | `Counter-Based Reproducible Streams` | `Philox/Threefry-type generators index the random stream by (key, counter) giving independent substreams for parallel Monte Carlo without state sharing; a discrete sampler must consume a deterministic number of words per draw to stay reproducible` |


### Part P04 — CONCENTRATION INEQUALITIES AND TAIL BOUNDS  (leaves 290..339)


#### P04.C01 Moment-Based Bounds  (leaves 290..299, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 290 | `4f387856` | `Rule` | `Markov Inequality` | `P(X >= a) <= E[X]/a for X >= 0 and a > 0; tight for the two-point law on {0,a}; for nondecreasing nonnegative f, P(X >= a) <= E[f(X)]/f(a)` |
| 291 | `04a2b01f` | `Rule` | `Chebyshev Inequality` | `P(\|X - mu\| >= k*sigma) <= 1/k**2 (k > 0); tight only for a three-point law on mu-k sigma, mu, mu+k sigma with masses 1/(2k**2), 1-1/k**2, 1/(2k**2)` |
| 292 | `6687f038` | `Rule` | `Cantelli One-Sided Inequality` | `P(X - mu >= t) <= sigma**2/(sigma**2 + t**2) for t > 0, and the same for P(X - mu <= -t); attained by a two-point law` |
| 293 | `1ed062c6` | `Rule` | `Higher Moment Markov Bound` | `P(\|X - mu\| >= t) <= E\|X - mu\|**k / t**k for every k > 0; the best k balances moment growth against t**k (k of order t**2/sigma**2 for sub-Gaussian laws)` |
| 294 | `388cbae9` | `Rule` | `Chebyshev For Sample Means` | `P(\|mean_n - mu\| >= eps) <= sigma**2/(n*eps**2); the weak law of large numbers for iid finite variance; pairwise independence suffices` |
| 295 | `930a662f` | `Rule` | `Bhatia-Davis And Popoviciu Variance Bounds` | `for X in [m,M], Var(X) <= (M - mu)(mu - m) <= (M - m)**2/4` |
| 296 | `51826aec` | `Rule` | `Kolmogorov Maximal Inequality` | `for independent mean-zero X_i with finite variances, P(max_(k<=n) \|S_k\| >= lambda) <= Var(S_n)/lambda**2` |
| 297 | `7dc57331` | `Rule` | `Doob Maximal Inequalities` | `for a nonnegative submartingale lambda*P(max_(k<=n) M_k >= lambda) <= E[M_n]; for p > 1, E[max_(k<=n) \|M_k\|**p] <= (p/(p-1))**p E\|M_n\|**p` |
| 298 | `0d9aba5f` | `Rule` | `Chung-Erdos Inequality` | `P(union A_i) >= (sum_i P(A_i))**2 / sum_(i,j) P(A_i intersect A_j), a second-moment lower bound for unions` |
| 299 | `6ec1e2b9` | `Rule` | `Union Bound For Binomial Tails` | `P(Binomial(n,p) >= k) <= C(n,k) p**k <= (e*n*p/k)**k, useful when n*p << k` |


#### P04.C02 Chernoff-Type Bounds For Sums Of Independent Variables  (leaves 300..318, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 300 | `740e24c7` | `Rule` | `Chernoff Method` | `P(X >= a) <= inf_(t>0) e**(-t a) E[e**(t X)] and P(X <= a) <= inf_(t<0) e**(-t a) E[e**(t X)]; for sums the mgf factorises; the optimum t solves K'(t) = a and the exponent is the Legendre transform I(a) = sup_t (t a - K(t)) (Cramer rate function)` |
| 301 | `e131da6c` | `Rule` | `Chernoff Bound Binomial Exponent` | `for X ~ Binomial(n,p) and p < a < 1, P(X >= n a) <= exp(-n D(a \|\| p)) with D(a \|\| p) = a ln(a/p) + (1-a) ln((1-a)/(1-p)) (verified against exact tails on a grid)` |
| 302 | `07551bfa` | `Rule` | `Chernoff Bound Multiplicative Upper Tail` | `for independent {0,1} variables with mean mu and delta > 0, P(X >= (1+delta) mu) <= (e**delta/(1+delta)**(1+delta))**mu <= exp(-delta**2 mu/(2+delta))` |
| 303 | `39adf22f` | `Rule` | `Chernoff Bound Multiplicative Lower Tail` | `for 0 < delta < 1, P(X <= (1-delta) mu) <= (e**(-delta)/(1-delta)**(1-delta))**mu <= exp(-delta**2 mu/2)` |
| 304 | `ebfe665a` | `Rule` | `Chernoff Two-Sided Simplified` | `P(\|X - mu\| >= delta mu) <= 2 exp(-delta**2 mu/3) for 0 < delta <= 1; and P(X >= R) <= 2**(-R) for R >= 6 mu` |
| 305 | `6c821f93` | `Rule` | `Chernoff Bound Poisson Tail` | `P(Poisson(lambda) >= k) <= e**(-lambda) (e lambda/k)**k for k > lambda and P(Poisson(lambda) <= k) <= e**(-lambda) (e lambda/k)**k for k < lambda; equivalently exp(-lambda h(t/lambda)) with h(u) = (1+u) ln(1+u) - u` |
| 306 | `4482bb7c` | `Rule` | `Chernoff Bound Poisson Binomial Domination` | `the Chernoff bounds for Binomial(n,p) hold for any Poisson-binomial sum with the same mean mu (replace mu by sum p_i) and, by negative association, for balls-in-bins counts and sampling without replacement` |
| 307 | `a40d9409` | `Rule` | `Hoeffding Lemma` | `for a random variable X in [a,b] with E[X] = 0, E[e**(t X)] <= exp(t**2 (b-a)**2/8)` |
| 308 | `913aa9a8` | `Rule` | `Hoeffding Inequality` | `independent X_i in [a_i,b_i], S = sum X_i: P(S - E S >= t) <= exp(-2 t**2/sum (b_i - a_i)**2), two-sided with factor 2; for Bernoulli sums exp(-2 t**2/n), equivalently P(mean - E mean >= s) <= exp(-2 n s**2)` |
| 309 | `0686d8d2` | `Rule` | `Hoeffding Sampling Without Replacement` | `the Hoeffding bound holds for sums of draws without replacement from a finite population (Hoeffding 1963); Serfling improves the exponent to 2 n t**2/(1 - (n-1)/N) for n draws from N with ranges [0,1] (verified on a hypergeometric case)` |
| 310 | `a83fbcc6` | `Rule` | `Bernstein Inequality` | `independent X_i with \|X_i - E X_i\| <= M and sigma**2 = sum Var(X_i): P(S - E S >= t) <= exp(-t**2/(2 (sigma**2 + M t/3))); sharper than Hoeffding when sigma**2 << n M**2` |
| 311 | `40047b9c` | `Rule` | `Bennett Inequality` | `under the Bernstein conditions P(S - E S >= t) <= exp(-(sigma**2/M**2) h(M t/sigma**2)), h(u) = (1+u) ln(1+u) - u; implies Bernstein since h(u) >= u**2/(2(1+u/3))` |
| 312 | `cf350e08` | `Rule` | `Sub-Gaussian Random Variable` | `E[e**(t X)] <= e**(sigma**2 t**2/2) for all t (variance proxy sigma**2) gives P(X >= t) <= e**(-t**2/(2 sigma**2)); sums of independent sub-Gaussians add proxies; bounded variables in [a,b] have proxy (b-a)**2/4, Rademacher proxy 1` |
| 313 | `5a171690` | `Rule` | `Sub-Exponential Random Variable` | `E[e**(t (X - mu))] <= e**(nu**2 t**2/2) for \|t\| < 1/b gives P(X - mu >= t) <= exp(-min(t**2/(2 nu**2), t/(2 b))); Poisson, geometric and chi-square counts are sub-exponential, not sub-Gaussian` |
| 314 | `6b9268da` | `Rule` | `Bernstein Moment Condition` | `if E\|X - mu\|**k <= (k!/2) sigma**2 b**(k-2) for k >= 2 then P(sum (X_i - mu) >= t) <= exp(-t**2/(2 (n sigma**2 + b t)))` |
| 315 | `4d8c28fd` | `Rule` | `Tail Bound For Sums Of Geometric Variables (Janson)` | `S a sum of independent geometric variables on trials with minimum success probability p_* and mean mu: P(S >= lambda mu) <= exp(-p_* mu (lambda - 1 - ln lambda)) for lambda >= 1 and the same bound for P(S <= lambda mu), lambda <= 1 (verified for negative binomial)` |
| 316 | `b27a01ac` | `Rule` | `Anti-Concentration Slud Inequality` | `for X ~ Binomial(n,p) with p <= 1/4 and n p <= k <= n, P(X >= k) >= 1 - Phi((k - n p)/sqrt(n p (1-p))) (verified on a grid)` |
| 317 | `d5d97668` | `Rule` | `Binomial Point Probability Bounds` | `(n+1)**(-1) exp(-n D(k/n \|\| p)) <= P(Binomial(n,p) = k) <= exp(-n D(k/n \|\| p)) (method of types; verified)` |
| 318 | `8f18edd2` | `Rule` | `Pinsker Form Of Hoeffding` | `D(p+t \|\| p) >= 2 t**2, so the KL Chernoff bound is never worse than Hoeffding; D(p+t \|\| p) >= t**2/(2 (p + t/3)) gives the Bernstein-like form` |


#### P04.C03 Martingale And Bounded-Difference Concentration  (leaves 319..334, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 319 | `e8e731c9` | `Rule` | `Azuma-Hoeffding Inequality` | `martingale M_k with \|M_k - M_(k-1)\| <= c_k satisfies P(M_n - M_0 >= eps) <= exp(-eps**2/(2 sum c_k**2)); if only A_k <= M_k - M_(k-1) <= B_k with predictable A_k, B_k and B_k - A_k <= c_k the exponent improves to 2 eps**2/sum c_k**2; two-sided with factor 2` |
| 320 | `0d33afe6` | `Rule` | `Azuma For Supermartingales` | `the one-sided upper bound holds for supermartingales and the lower bound for submartingales with the same exponents` |
| 321 | `7dfba959` | `Rule` | `McDiarmid Bounded Differences Inequality` | `if changing coordinate i of f(x_1..x_n) changes f by at most c_i and the X_i are independent then P(f - E f >= eps) <= exp(-2 eps**2/sum c_i**2), two-sided with factor 2 (Doob martingale plus Azuma-Hoeffding; verified on occupancy numbers)` |
| 322 | `ed6259ec` | `Rule` | `Doob Martingale Construction` | `M_k = E[f(X_1..X_n) \| X_1..X_k] has M_0 = E f, M_n = f and increments bounded by c_k under bounded differences; the standard route from McDiarmid to the chromatic number and occupancy concentration` |
| 323 | `129693eb` | `Rule` | `McDiarmid Variants` | `unbalanced version exp(-eps**2/(2 p (2-p) sum c_i**2 + 2 eps max c_i/3)) when each variable equals a fixed value with probability 1-p; differences bounded with high probability via typical bounded differences (Warnke)` |
| 324 | `82e38240` | `Rule` | `Freedman Inequality` | `martingale increments <= R and predictable quadratic variation V_n <= b: P(M_n - M_0 >= a and V_n <= b) <= exp(-(b/R**2) h(a R/b)) <= exp(-a**2/(2 (b + R a/3))) (martingale Bennett)` |
| 325 | `91c775c2` | `Rule` | `Efron-Stein And Poincare Inequalities` | `Var(f) <= (1/2) sum_i E[(f - f_i')**2] and for self-bounding f the upper tail P(Z >= E Z + t) <= exp(-t**2/(2 E Z + 2 t/3)), lower tail exp(-t**2/(2 E Z)) (Boucheron-Lugosi-Massart)` |
| 326 | `c8ada946` | `Rule` | `Talagrand Convex Distance Inequality` | `for a product measure P on Omega**n and a set A, with d_T the convex distance, P(A) E[exp(d_T(X,A)**2/4)] <= 1, hence P(d_T >= t) <= exp(-t**2/4)/P(A); gives sharp concentration of the longest increasing subsequence, bin packing and TSP functionals` |
| 327 | `d6557b49` | `Rule` | `Janson Inequality` | `X = sum I_i of indicators of increasing events determined by independent coordinates, mu = E X, Delta = sum over ordered dependent pairs i != j of P(A_i and A_j): P(X = 0) <= exp(-mu + Delta/2) and if Delta >= mu then P(X = 0) <= exp(-mu**2/(2 Delta))` |
| 328 | `66c57548` | `Rule` | `Lovasz Local Lemma Symmetric` | `events with P(A_i) <= p each dependent on at most d others and e p (d+1) <= 1 satisfy P(no A_i) > 0` |
| 329 | `3ca2d407` | `Rule` | `Lovasz Local Lemma Asymmetric` | `if x_i in [0,1) exist with P(A_i) <= x_i prod_(j adjacent to i) (1 - x_j) then P(no A_i) >= prod (1 - x_i) > 0; Moser-Tardos resampling finds an assignment in expected sum x_i/(1 - x_i) resamplings` |
| 330 | `910faf88` | `Rule` | `Large Deviations Cramer Theorem For Discrete Sums` | `for iid X_i with finite mgf near 0, P(S_n >= n a) = exp(-n I(a) + o(n)) for a above the mean; Bahadur-Rao refines it to exp(-n I(a))/(theta sigma_theta sqrt(2 pi n)) (non-lattice) and with an extra factor 1/(1 - e**(-theta)) for span 1 lattice laws (ratio 0.88, 0.96, 0.989, 0.997 at n = 100, 400, 1600, 6400 in a binomial check)` |
| 331 | `1306c28a` | `Rule` | `Sanov And Method Of Types` | `the number of types of length n over k letters is C(n+k-1,k-1) <= (n+1)**k; a type class T(Q) satisfies (n+1)**(-k) e**(n H(Q)) <= \|T(Q)\| <= e**(n H(Q)); P(empirical type in E) <= (n+1)**k exp(-n min_(Q in E) D(Q \|\| P))` |
| 332 | `fa5e918e` | `Rule` | `Balls-In-Bins Max Load Bound By Union` | `for n balls in n bins P(max load >= k) <= n C(n,k) n**(-k) <= n (e/k)**k, so max load is below 3 ln n/ln ln n with probability 1 - O(1/n) (sharp value in the Occupancy part)` |
| 333 | `e124693f` | `Rule` | `Coupon Collector Tail: P(T > n ln n + c n) <= e**(-c) by the union bound over unseen types, and P(T <= n ln n + c n)` | `exp(-e**(-c)) (Gumbel), so T = n ln n + O(n) with sharp window width n` |
| 334 | `48305e0a` | `Rule` | `Concentration Selection Table Rule` | `use Chebyshev if only variance is known, Hoeffding for bounded summands with unknown variance, Bernstein or Bennett when the variance is known and small, KL Chernoff for Bernoulli sums near 0 or 1, Azuma or McDiarmid for functions of independent inputs, Freedman for adaptive sums, Talagrand or self-bounding bounds for monotone combinatorial functions, local lemma when events are rare and weakly dependent` |


#### P04.C04 Tail Bound Comparison Table (Exact Binomial Sums)  (leaves 335..339, 5 leaves)

| ord | key | kind | expression | Exact tail and bounds |
|---:|:---|:---|:---|:---|
| | | | **Exact upper tail versus bounds for Binomial(n,p), P(X >= k), k = ceil((1+delta) n p)** | |
| 335 | `3aaec0b1` | `Row` | `n = 100, p = 0.1, delta = 1.0, k = 20` | `exact 1.979e-03; Chernoff KL 1.179e-02; Chernoff multiplicative 2.101e-02; Bennett 1.504e-02; Bernstein 1.735e-02; Hoeffding 1.353e-01; Cantelli 8.257e-02; Chebyshev 9.000e-02` |
| 336 | `f39b4112` | `Row` | `n = 100, p = 0.3, delta = 0.5, k = 45` | `exact 1.086e-03; Chernoff KL 6.860e-03; Chernoff multiplicative 3.893e-02; Bennett 1.223e-02; Bernstein 1.321e-02; Hoeffding 1.111e-02; Cantelli 8.537e-02; Chebyshev 9.333e-02` |
| 337 | `ddfea769` | `Row` | `n = 400, p = 0.5, delta = 0.1, k = 221` | `exact 2.012e-02; Chernoff KL 1.098e-01; Chernoff multiplicative 3.798e-01; Bennett 1.268e-01; Bernstein 1.274e-01; Hoeffding 1.103e-01; Cantelli 1.848e-01; Chebyshev 2.268e-01` |
| 338 | `5c60d219` | `Row` | `n = 1000, p = 0.01, delta = 2.0, k = 30` | `exact 2.060e-07; Chernoff KL 1.923e-06; Chernoff multiplicative 2.356e-06; Bennett 2.152e-06; Bernstein 5.715e-06; Hoeffding 4.493e-01; Cantelli 2.415e-02; Chebyshev 2.475e-02` |
| 339 | `9bc62b40` | `Row` | `n = 50, p = 0.5, delta = 0.4, k = 35` | `exact 3.300e-03; Chernoff KL 1.634e-02; Chernoff multiplicative 1.692e-01; Bennett 3.975e-02; Bernstein 4.252e-02; Hoeffding 1.832e-02; Cantelli 1.111e-01; Chebyshev 1.250e-01` |


### Part P05 — DISCRETE MARKOV CHAINS  (leaves 340..426)


#### P05.C01 Definitions, Classification And Stationary Distributions  (leaves 340..370, 31 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 340 | `e91fff73` | `Rule` | `Markov Chain Definition` | `a sequence X_0, X_1, ... on a countable state space S with P(X_(t+1) = y \| X_t = x, X_(t-1), ..., X_0) = P(x,y); P is a stochastic matrix (nonnegative entries, rows summing to 1); the law of X_t is mu_0 P**t` |
| 341 | `790dee32` | `Rule` | `Chapman-Kolmogorov Equations` | `P**(s+t)(x,z) = sum_y P**s(x,y) P**t(y,z); n-step probabilities are entries of the matrix power` |
| 342 | `192b1c79` | `Rule` | `Random Mapping Representation` | `every chain has the form X_(t+1) = f(X_t, Z_(t+1)) with iid Z; the representation is not unique and is the basis of coupling and coupling from the past` |
| 343 | `8f96c96b` | `Rule` | `Communicating Classes` | `x leads to y if P**t(x,y) > 0 for some t; classes of mutually leading states partition S; a class is closed if no transition leaves it; the chain is irreducible if there is one class` |
| 344 | `7dfbd721` | `Rule` | `Period Of A State` | `gcd of {t >= 1 : P**t(x,x) > 0}; constant on a communicating class; aperiodic if 1; a lazy chain (P + I)/2 is always aperiodic` |
| 345 | `790d29fe` | `Rule` | `Recurrence And Transience` | `x is recurrent if P_x(return to x) = 1, equivalently sum_t P**t(x,x) = inf; transient otherwise with expected number of visits 1/(1 - P_x(return)); recurrence is a class property and finite closed classes are recurrent` |
| 346 | `eecda454` | `Rule` | `Positive And Null Recurrence` | `a recurrent state is positive if E_x[return time] < inf; in an irreducible chain stationary distribution exists iff positive recurrent, and then pi(x) = 1/E_x[return time] (Kac formula)` |
| 347 | `0b392659` | `Rule` | `Stationary Distribution` | `pi P = pi with pi >= 0, sum pi = 1; a finite chain has at least one; unique iff exactly one closed communicating class; for an irreducible finite chain pi > 0 componentwise and is the normalised left Perron eigenvector` |
| 348 | `f773459f` | `Rule` | `Stationary Distribution Of Two-State Chain` | `for P = [[1-a,a],[b,1-b]] with a + b > 0, pi = (b/(a+b), a/(a+b)) and P**t(0,0) = pi_0 + pi_1 (1-a-b)**t (verified exactly)` |
| 349 | `d36b494f` | `Rule` | `Detailed Balance And Reversibility` | `pi(x) P(x,y) = pi(y) P(y,x) for all x,y implies pi is stationary and the chain is reversible; every birth-death chain, every random walk on a weighted graph (pi proportional to weighted degree) and every Metropolis chain is reversible` |
| 350 | `5f0c480c` | `Rule` | `Birth-Death Chain Stationary Law` | `with up-probabilities p_i and down-probabilities q_i, pi_k proportional to prod_(i=1..k) p_(i-1)/q_i when the sum converges; hitting times and duration formulas follow from this product` |
| 351 | `cd9497f7` | `Rule` | `Random Walk On A Graph` | `P(x,y) = 1/deg(x) for neighbours; pi(x) = deg(x)/(2m); reversible; aperiodic iff the graph is non-bipartite; eigenvalues are those of D**(-1) A and lie in [-1,1]` |
| 352 | `204b928a` | `Rule` | `Convergence Theorem` | `an irreducible aperiodic finite chain satisfies max_x \|P**t(x,.) - pi\|_TV <= C alpha**t for some alpha < 1; the limit is independent of the start (Levin-Peres-Wilmer Theorem 4.9)` |
| 353 | `7f6e415d` | `Rule` | `Ergodic Theorem For Markov Chains: for an irreducible positive recurrent chain and bounded f, (1/n) sum_(t<n) f(X_t)` | `pi(f) almost surely, regardless of aperiodicity; the Markov chain CLT has variance sigma**2 = Var_pi(f) + 2 sum_(k>=1) Cov_pi(f(X_0), f(X_k))` |
| 354 | `300120fa` | `Rule` | `Markov Chain Tree Theorem` | `pi(i) is proportional to the total weight of spanning trees directed towards i, where a tree weighs the product of P(j, parent(j)) (verified on a three-state chain)` |
| 355 | `a75d7e91` | `Rule` | `Kac Return Time Formula` | `E_x[T_x^+] = 1/pi(x) for irreducible positive recurrent chains (verified on a three-state chain); the expected return time to a set A started from pi restricted to A is 1/pi(A)` |
| 356 | `32613543` | `Rule` | `Doeblin Condition` | `if P**r(x,.) >= delta*nu(.) for all x and some probability nu then TV(P**t(x,.), pi) <= (1 - delta)**floor(t/r), uniformly geometric ergodicity` |
| 357 | `0f68afea` | `Rule` | `Dobrushin Contraction Coefficient` | `delta(P) = max_(x,y) TV(P(x,.), P(y,.)) = 1 - min_(x,y) sum_z min(P(x,z), P(y,z)); TV(mu P, nu P) <= delta(P) TV(mu, nu), so delta is submultiplicative and d(t) <= delta(P)**t` |
| 358 | `79cb08be` | `Rule` | `Time Reversal` | `the reversed chain P*(x,y) = pi(y) P(y,x)/pi(x) has the same stationary law; P is reversible iff P* = P; the reversal of a random walk on a group is the walk with the inverse step distribution` |
| 359 | `10825ac3` | `Rule` | `Lumpability` | `a partition is strongly lumpable if sum_(y in B) P(x,y) depends only on the block of x; the lumped chain is Markov with the same stationary mass on blocks; the Ehrenfest chain lumps the hypercube walk by Hamming weight` |
| 360 | `013c99db` | `Rule` | `Perron-Frobenius For Stochastic Matrices` | `for irreducible P the eigenvalue 1 is simple, all eigenvalues satisfy \|lambda\| <= 1, the number of eigenvalues of modulus 1 equals the period d and they are the d-th roots of unity` |
| 361 | `b3329b9c` | `Rule` | `Spectral Representation Reversible Chain` | `P**t(x,y)/pi(y) = 1 + sum_(j>=2) f_j(x) f_j(y) lambda_j**t with f_j orthonormal eigenfunctions in L2(pi); eigenvalues are real and 1 = lambda_1 > lambda_2 >= ... >= lambda_n >= -1` |
| 362 | `cbc924bc` | `Rule` | `Absorbing Chains Fundamental Matrix` | `with transient block Q, N = (I - Q)**(-1) has entries E[visits to j starting from i]; expected absorption time t = N*1; absorption probabilities B = N R; variance of time (2N - I) t - t_sq (verified for gambler ruin: sum of row i of N equals i(M-i))` |
| 363 | `df7f5820` | `Rule` | `Mean First Passage Via Fundamental Matrix` | `with Z = (I - P + 1 pi)**(-1), E_i T_j = (Z_jj - Z_ij)/pi_j for i != j and Kemeny constant sum_j pi_j E_i T_j = trace(Z) - 1 independent of i` |
| 364 | `b73eba26` | `Rule` | `Kemeny Constant` | `K = sum_j pi_j E_i T_j equals sum_(j>=2) 1/(1 - lambda_j) for every start i (verified on a three-state chain: 5/2)` |
| 365 | `4bd514f5` | `Rule` | `Expected Hitting Time Recurrence` | `h(x) = E_x T_A satisfies h = 0 on A and h(x) = 1 + sum_y P(x,y) h(y) off A; the minimal nonnegative solution is the hitting time; harmonic functions solve h(x) = sum_y P(x,y) h(y)` |
| 366 | `0d94328c` | `Rule` | `Commute Time Identity` | `for the simple random walk on a graph with m edges E_a T_b + E_b T_a = 2 m R_eff(a,b) (Chandra et al.; verified on complete, cycle, path, Petersen and cube graphs)` |
| 367 | `61b4c750` | `Rule` | `Matthews Bounds For Cover Time` | `with t_hit = max_(x,y) E_x T_y, the cover time satisfies C <= t_hit (1 + 1/2 + ... + 1/(n-1)) and a lower bound t_hit' H_(k-1) for a subset of k states with minimal hitting time t_hit'` |
| 368 | `0b58cb96` | `Rule` | `Cover Time Bounds For Graphs` | `C <= 2 m (n - 1) (Aleliunas et al., from the commute time identity along a spanning tree) for simple random walks and C >= (1+o(1)) n ln n (Feige); the maximum over graphs is (4/27 + o(1)) n**3 attained by the lollipop (Brightwell-Winkler)` |
| 369 | `f8ffc2f7` | `Rule` | `Hitting Time Maximum` | `max over graphs of max_(x,y) E_x T_y is (4/27) n**3 + O(n**2) (lollipop graph with clique of size 2n/3, Brightwell-Winkler)` |
| 370 | `42ad2cec` | `Rule` | `Cover Time Of The Torus` | `for simple random walk on the n x n discrete torus the cover time is (4/pi) n**2 (ln n)**2 (1 + o(1)) (Dembo-Peres-Rosen-Zeitouni)` |


#### P05.C02 Mixing Times And Convergence Bounds  (leaves 371..404, 34 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 371 | `95d5b40d` | `Rule` | `Total Variation Distance` | `TV(mu,nu) = max_A \|mu(A) - nu(A)\| = (1/2) sum_x \|mu(x) - nu(x)\| = 1 - sum_x min(mu(x), nu(x)); d(t) = max_x TV(P**t(x,.), pi), dbar(t) = max_(x,y) TV(P**t(x,.), P**t(y,.))` |
| 372 | `59bed1a7` | `Rule` | `Mixing Time Definition` | `t_mix(eps) = min{t : d(t) <= eps}, t_mix = t_mix(1/4); d(t) <= dbar(t) <= 2 d(t); dbar is submultiplicative, giving t_mix(eps) <= ceil(log2(1/eps)) t_mix` |
| 373 | `40418bf2` | `Rule` | `Separation Distance` | `s(t) = max_x (1 - P**t(x,y)/pi(y) minimised over y); TV <= s and d(t) <= s(t); a strong stationary time tau gives s(t) <= P(tau > t)` |
| 374 | `d1ecd715` | `Rule` | `Strong Stationary Time` | `a randomised stopping time tau with X_tau ~ pi independent of tau; d(t) <= P(tau > t); example top-to-random shuffle with tau one step after the original bottom card reaches the top, E[tau] = n ln n + O(n) and P(tau > n ln n + c n) <= e**(-c)` |
| 375 | `bbef9065` | `Rule` | `Coupling Inequality` | `for any coupling (X_t, Y_t) of two copies started at x and y, TV(P**t(x,.), P**t(y,.)) <= P(X_t != Y_t); with Markovian coupled chains that stay together after meeting d(t) <= max_(x,y) P(tau_couple > t)` |
| 376 | `98bc318c` | `Rule` | `Relaxation Time And Spectral Gap` | `gamma = 1 - lambda_2, gamma_* = 1 - max(lambda_2, \|lambda_n\|), t_rel = 1/gamma_*; lazy chains have lambda_n >= 0 and gamma_* = gamma` |
| 377 | `dcce1876` | `Rule` | `Spectral Mixing Bounds` | `for a reversible irreducible chain (t_rel - 1) ln(1/(2 eps)) <= t_mix(eps) <= t_rel ln(1/(eps pi_min)) (Levin-Peres-Wilmer Theorems 12.4 and 12.5); l-infinity mixing t_mix_inf(eps) <= t_rel ln(1/(eps pi_min))` |
| 378 | `dcb2684a` | `Rule` | `Cheeger Inequality For Chains` | `with bottleneck ratio Phi_star = min_(pi(S) <= 1/2) Q(S,S^c)/pi(S), Q(x,y) = pi(x)P(x,y), reversible chains satisfy Phi_star**2/2 <= gamma <= 2 Phi_star (Sinclair-Jerrum, Lawler-Sokal; verified on cycles)` |
| 379 | `6ea9f001` | `Rule` | `Bottleneck Lower Bound` | `t_mix >= 1/(4 Phi_star) (Levin-Peres-Wilmer Theorem 7.4) with Phi_star the bottleneck ratio; also t_mix >= diam/2 style bounds from the graph diameter for walks that move one step at a time` |
| 380 | `96186a77` | `Rule` | `Distinguishing Statistic Lower Bound` | `if f has \|E_mu f - E_nu f\| >= r sigma_star with sigma_star**2 = max(Var_mu f, Var_nu f) then TV(mu,nu) >= 1 - 4/(4 + r**2) (Levin-Peres-Wilmer Section 7.3); applied with f = number of fixed points or Hamming weight to locate cutoffs` |
| 381 | `cb89d832` | `Rule` | `Hitting Time Bound On Mixing` | `for a reversible lazy chain t_mix_inf(1/4) <= 4 max_x E_pi[T_x] + 1 (Levin-Peres-Wilmer Theorem 10.22); t_mix <= 2 t_hit up to constants` |
| 382 | `d004708d` | `Rule` | `Canonical Paths Bound` | `with a path gamma_xy per ordered pair and congestion rho = max_e (1/Q(e)) sum_(gamma_xy through e) pi(x) pi(y) \|gamma_xy\|, the spectral gap satisfies gamma >= 1/rho (Diaconis-Stroock, Sinclair)` |
| 383 | `9475fad4` | `Rule` | `Comparison Theorem` | `if edge sets and paths embed the chain P~ into P with congestion A then gamma(P) >= gamma(P~)/A; used to compare random transpositions with the complete-graph walk` |
| 384 | `03e5583d` | `Rule` | `Cutoff Phenomenon` | `a family of chains has cutoff when d_n(c t_mix) goes from near 1 to near 0 in a window of width o(t_mix); examples: hypercube walk at (1/4) n ln n (lazy form), riffle shuffle at (3/2) log2 n, random transposition at (1/2) n ln n, top-to-random at n ln n, Ehrenfest urn; the cycle and path walks have no cutoff` |
| 385 | `3e5e8a52` | `Rule` | `Product Chains` | `for Markov chains P_1, P_2 the product chain that updates a uniformly random coordinate has eigenvalues (lambda_i + mu_j)/2 and mixes in about t_1 + t_2 up to constants; used for the hypercube` |
| 386 | `fdd370b1` | `Rule` | `Hypercube Lazy Walk Mixing` | `for the lazy walk on {0,1}**n t_mix(eps) = (1/2) n ln n + O(n) with cutoff, eigenvalues 1 - j/n with multiplicity C(n,j); relaxation time n` |
| 387 | `6a2bca4d` | `Rule` | `Ehrenfest Urn Spectrum` | `the N-ball Ehrenfest chain on {0,...,N} has stationary law Binomial(N,1/2) and eigenvalues 1 - 2j/N, j = 0..N, each simple (Krawtchouk eigenfunctions; traces of P**t verified exactly)` |
| 388 | `5c48dc78` | `Rule` | `Random Walk On Cycle` | `eigenvalues cos(2 pi j/n) (traces of powers verified); for the lazy walk t_rel = 2/(1 - cos(2 pi/n)) about n**2/pi**2 and the measured t_mix is 6, 25, 98, 389 for n = 8, 16, 32, 64 (about 0.095 n**2, order n**2, below t_rel ln(4 n))` |
| 389 | `58d16c0a` | `Rule` | `Random Walk On Complete Graph With Loops` | `P(x,y) = 1/n; one-step mixing; with no loops eigenvalues 1 and -1/(n-1) (multiplicity n-1) and t_mix of order 1` |
| 390 | `1202a618` | `Rule` | `Random Walk On Path With Reflection` | `eigenvalues cos(pi j/(n-1)), t_mix of order n**2, E_end T_other = (n-1)**2 (verified)` |
| 391 | `88f650bf` | `Rule` | `Top-To-Random Shuffle` | `t_mix <= n ln n + O(n) with strong stationary time bound, and lower bound n ln n - O(n) (cutoff at n ln n, Aldous-Diaconis, Levin-Peres-Wilmer Section 6.1 and 7.4)` |
| 392 | `24ebda00` | `Rule` | `Random Transposition Shuffle` | `pick two cards independently and uniformly and swap (identity with probability 1/n); t_rel = n/2, cutoff at (1/2) n ln n (Diaconis-Shahshahani, character theory of S_n), coupling upper bound of order n ln n` |
| 393 | `e9f2f6c0` | `Rule` | `Riffle Shuffle (Gilbert-Shannon-Reeds)` | `after k riffles P(pi) = C(2**k + n - r, n)/2**(kn) with r the number of rising sequences of pi (Bayer-Diaconis); total variation to uniform for n = 52 is 1.0000, 1.0000, 1.0000, 1.0000, 0.9237, 0.6135, 0.3341, 0.1672, 0.0854, 0.0429 for k = 1..10 (exact computation), so seven shuffles drop it below 0.34 and the cutoff is at (3/2) log2 n` |
| 394 | `ef358c8f` | `Rule` | `Glauber Dynamics For Colourings` | `with q > 2 Delta colours the chain that recolours a uniform vertex mixes in O(n log n) (Jerrum coupling); the Metropolis and heat-bath variants have the same stationary law` |
| 395 | `9613da76` | `Rule` | `Metropolis-Hastings Chain` | `from proposal Q accept y with probability min(1, pi(y) Q(y,x)/(pi(x) Q(x,y))); reversible with respect to pi, needs pi only up to a constant; acceptance of symmetric proposals min(1, pi(y)/pi(x))` |
| 396 | `99a039c4` | `Rule` | `Gibbs Sampler / Heat Bath` | `resample a coordinate from its conditional law; stationary law pi, each update acceptance is 1; systematic scan is not reversible but preserves pi` |
| 397 | `73d7508a` | `Rule` | `Mixing Of Ising Glauber Dynamics` | `O(n log n) above the uniqueness threshold (high temperature) on bounded-degree graphs and exp(Omega(n)) below the critical temperature on the complete graph (Curie-Weiss, bottleneck at zero magnetisation)` |
| 398 | `dfebbe67` | `Rule` | `Wright-Fisher Chain` | `X_(t+1) ~ Binomial(N, X_t/N) on {0..N}, martingale, absorbed at 0 and N with fixation probability i/N, expected absorption time about -2N (x ln x + (1-x) ln(1-x)) generations for allele frequency x` |
| 399 | `eb01055b` | `Rule` | `Moran Process` | `birth-death chain on {0..N} with up and down probabilities i(N-i) r/(i r + N - i) / N and i(N-i)/((i r + N - i) N) for fitness r; fixation probability of a single mutant (1 - 1/r)/(1 - 1/r**N)` |
| 400 | `1da81a59` | `Rule` | `Pagerank Chain` | `P_alpha = alpha P + (1-alpha) 1 v**T has second eigenvalue of modulus at most alpha, so power iteration error decays like alpha**t; the stationary vector is unique for any v > 0` |
| 401 | `46895bcf` | `Rule` | `Queue Embedded Chain` | `the M/M/1 queue embedded at event times is a birth-death chain with up-probability lambda/(lambda+mu), stationary law geometric (1 - rho) rho**k for rho = lambda/mu < 1` |
| 402 | `0b1d9712` | `Rule` | `Polya Urn Chain` | `red fraction is a martingale converging a.s. to Beta(a/c, b/c); see the Urns and Branching part` |
| 403 | `47b25b89` | `Rule` | `Random Walk On Group` | `step law Q on a finite group G, P(x,y) = Q(y x**(-1)); stationary uniform; eigenvalues are eigenvalues of the matrices sum_g Q(g) rho(g) over irreducible representations rho with multiplicity dim rho (Fourier analysis on groups)` |
| 404 | `c3f93ee4` | `Rule` | `Continuous-Time And Uniformisation` | `the rate matrix Q with q_max gives P = I + Q/q_max; the continuous chain is the discrete chain run at Poisson(q_max t) steps; e**(tQ) is computed by uniformisation with truncation error controlled by a Poisson tail` |


#### P05.C03 Exact Results For Hitting, Commute, Cover Times And Small Chains (Machine Computed)  (leaves 405..426, 22 leaves)

| ord | key | kind | expression | Exact result |
|---:|:---|:---|:---|:---|
| | | | **Exact expected hitting times of simple random walk (linear system solved in rational arithmetic)** | |
| 405 | `aa7b6d29` | `Row` | `Complete graph K_n, any x != y` | `E_x T_y = n - 1 (checked n = 4, 7)` |
| 406 | `8dd05937` | `Row` | `Cycle C_n, distance k` | `E T = k (n - k) (checked n = 6, 9)` |
| 407 | `1e4a5449` | `Row` | `Path on n vertices, end to end` | `E T = (n-1)**2 (checked n = 5, 8); from vertex i to the far end (n-1)**2 - i**2` |
| 408 | `6137712f` | `Row` | `Hypercube Q_3, antipodal` | `E T = 10; Q_4 antipodal 64/3 (computed)` |
| 409 | `90ec4406` | `Row` | `Star K_{1,4}, leaf to another leaf` | `E T = 8 (computed; leaf to centre is 1, centre to a given leaf is 2*edges-1 = 7)` |
| | | | **Commute time identity E_a T_b + E_b T_a = 2 m R_eff(a,b) (m edges, unit resistors)** | |
| 410 | `14da930e` | `Row` | `K_5` | `m = 10, R_eff(0,1) = 2/5, commute time 8 = 2 m R_eff (verified for two vertex pairs)` |
| 411 | `9a3fe820` | `Row` | `C_7` | `m = 7, R_eff(0,1) = 6/7, commute time 12 = 2 m R_eff (verified for two vertex pairs)` |
| 412 | `054e1133` | `Row` | `Path P_6` | `m = 5, R_eff(0,1) = 1, commute time 10 = 2 m R_eff (verified for two vertex pairs)` |
| 413 | `e5301ecf` | `Row` | `Petersen graph` | `m = 15, R_eff(0,1) = 3/5, commute time 18 = 2 m R_eff (verified for two vertex pairs)` |
| 414 | `1aac329e` | `Row` | `Q_3` | `m = 12, R_eff(0,1) = 7/12, commute time 14 = 2 m R_eff (verified for two vertex pairs)` |
| | | | **Exact cover times of simple random walk (dynamic programme over visited sets)** | |
| 415 | `9e8257ae` | `Row` | `Complete graph K_n` | `C = (n-1) H_(n-1) (checked n = 4,5,6; K_6 gives 137/12)` |
| 416 | `2dc41cdf` | `Row` | `Cycle C_n` | `C = n(n-1)/2 (checked n = 4,5,7)` |
| 417 | `1b04ff18` | `Row` | `Path from an end vertex` | `C = (n-1)**2 (checked n = 4, 6)` |
| 418 | `e5301ecf` | `Row` | `Petersen graph` | `C = 11964221/393484 = 30.405864 (exact, 10 vertices, start vertex 0 by symmetry any start)` |
| | | | **Small Markov chain with P = [[1/2,1/4,1/4],[1/3,1/3,1/3],[0,1/2,1/2]] (exact)** | |
| 419 | `ffd1d839` | `Row` | `Stationary distribution` | `pi = (1/4, 3/8, 3/8); Kac: E_x[return time] = 1/pi_x verified for all x` |
| 420 | `4757689a` | `Row` | `Markov chain tree theorem` | `pi_i proportional to the total weight of spanning trees directed towards i: weights 1/6, 1/4, 1/4 (verified)` |
| 421 | `58596846` | `Row` | `Kemeny constant` | `sum_j pi_j E_i T_j = 5/2 for every starting state i (verified), equal to sum over non-unit eigenvalues of 1/(1-lambda)` |
| 422 | `77ee866a` | `Row` | `Dobrushin contraction coefficient` | `delta(P) = max_(i,j) TV(P(i,.),P(j,.)) = 1/2; d(t) <= delta**t` |
| | | | **Gambler ruin on {0..N} with up-probability p (exact)** | |
| 423 | `94e7b09f` | `Row` | `N = 10, p = 1/2, start 3` | `P(hit N before 0) = 0.300000, E[duration] = 21.0000 (matches closed forms i/N, i(N-i) or (1-r**i)/(1-r**N) and i/(q-p) - (N/(q-p))(1-r**i)/(1-r**N), r = q/p)` |
| 424 | `6e29136f` | `Row` | `N = 10, p = 18/37, start 5` | `P(hit N before 0) = 0.432825, E[duration] = 24.8549 (matches closed forms i/N, i(N-i) or (1-r**i)/(1-r**N) and i/(q-p) - (N/(q-p))(1-r**i)/(1-r**N), r = q/p)` |
| 425 | `0234a57f` | `Row` | `N = 20, p = 1/3, start 10` | `P(hit N before 0) = 0.000976, E[duration] = 29.9415 (matches closed forms i/N, i(N-i) or (1-r**i)/(1-r**N) and i/(q-p) - (N/(q-p))(1-r**i)/(1-r**N), r = q/p)` |
| | | | **Riffle shuffle total variation distance from uniform, 52 cards (Bayer-Diaconis exact formula)** | |
| 426 | `8b712949` | `Row` | `k = 1..10 riffle shuffles` | `1: 1.0000, 2: 1.0000, 3: 1.0000, 4: 1.0000, 5: 0.9237, 6: 0.6135, 7: 0.3341, 8: 0.1672, 9: 0.0854, 10: 0.0429` |


### Part P06 — RANDOM WALKS ON INTEGER LATTICES AND GRAPHS  (leaves 427..483)


#### P06.C01 Simple Random Walk On Z And Z**d  (leaves 427..455, 29 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 427 | `a871fe94` | `Rule` | `Simple Random Walk Definition` | `S_n = X_1 + ... + X_n with X_i iid uniform on the 2d unit vectors of Z**d (d = 1: X_i = +1 or -1 with probability 1/2); a reversible Markov chain with uniform stationary measure and period 2` |
| 428 | `5f347606` | `Rule` | `Position Distribution d = 1` | `P(S_n = k) = C(n,(n+k)/2)/2**n for n + k even and \|k\| <= n; the mean is 0, the variance n, and (S_n + n)/2 is Binomial(n,1/2)` |
| 429 | `e2c8adac` | `Rule` | `Return Probability d = 1` | `P(S_(2n) = 0) = C(2n,n)/4**n = u_(2n) ~ 1/sqrt(pi n); generating function sum_n u_(2n) z**n = (1 - z)**(-1/2) (n = 1..5 gives 1/2, 3/8, 5/16, 35/128, 63/256, verified exactly)` |
| 430 | `d1a6b441` | `Rule` | `First Return Distribution d = 1` | `P(first return at 2n) = u_(2n)/(2n-1) = C(2n,n)/((2n-1) 4**n) = C_(n-1)/2**(2n-1) with C_k the Catalan numbers; generating function 1 - sqrt(1 - z); the expected return time is infinite (tail ~ 1/sqrt(pi n)); verified by enumeration for n <= 5` |
| 431 | `3b7126c3` | `Rule` | `First Passage Hitting Time Theorem` | `for the walk with +-1 steps P(first hit of level a > 0 occurs at time n) = (a/n) C(n,(n+a)/2)/2**n (verified by enumeration for a = 3, n <= 11); the Catalan case a = 1` |
| 432 | `2b1d0871` | `Rule` | `Ballot Theorem` | `if candidate A gets a votes and B gets b < a votes in uniformly random order, P(A strictly ahead throughout) = (a - b)/(a + b) (verified a = 6, b = 3: 1/3); the number of such sequences is (a-b)/(a+b) C(a+b,a)` |
| 433 | `8f7a81d8` | `Rule` | `Reflection Principle` | `P(max_(k<=n) S_k >= m) = P(S_n >= m) + P(S_n > m) = 2 P(S_n >= m) - P(S_n = m) for m >= 1 (verified exhaustively for n = 10); the paths from 0 to k touching level m biject with paths ending at 2m - k` |
| 434 | `ee19571b` | `Rule` | `Maximum Of Walk Distribution` | `P(max_(k<=n) S_k = m) = P(S_n = m) + P(S_n = m+1) for m >= 0, the exact law of the running maximum (from the reflection principle)` |
| 435 | `2918aeaa` | `Rule` | `Ruin Probabilities For Fair Walk` | `from i in {0,...,N} the walk hits N before 0 with probability i/N and the expected exit time is i (N - i); one-sided hitting of -1 happens with probability 1 but E[time] = inf` |
| 436 | `1ddd728e` | `Rule` | `Gambler Ruin Biased Walk` | `with up-probability p != 1/2, q = 1-p, r = q/p: P(hit N before 0 from i) = (1 - r**i)/(1 - r**N) and E[duration] = i/(q-p) - (N/(q-p)) (1 - r**i)/(1 - r**N) (verified exactly for N = 10, 20)` |
| 437 | `25bd8507` | `Rule` | `Ruin Against An Infinite Bank` | `with p <= 1/2 ruin is certain; with p > 1/2 the ruin probability from i is (q/p)**i` |
| 438 | `9582e014` | `Rule` | `Expected Number Of Returns` | `E[number of visits to 0 in 2n steps, counting step 0 excluded] = (2n+1) u_(2n) - 1 ~ 2 sqrt(n/pi) (verified n = 5); also E\|S_(2n)\| = 2n u_(2n) ~ sqrt(4n/pi)` |
| 439 | `f1affd24` | `Rule` | `Arcsine Law For Last Zero: P(last zero before 2n is at 2k) = u_(2k) u_(2n-2k) and the same law governs the number of steps with positive position (Chung-Feller, verified exhaustively for n = 6); as n` | `inf the fraction has density 1/(pi sqrt(x (1-x)))` |
| 440 | `219d543d` | `Rule` | `Levy Arcsine Laws` | `the fraction of time positive, the time of the maximum and the last zero of a long symmetric walk all converge to the arcsine law, with mean 1/2 and variance 1/8, so the walk is mostly on one side` |
| 441 | `be18a501` | `Rule` | `Sparre-Andersen Theorem` | `for any symmetric continuous step law P(S_1 > 0, ..., S_n > 0) = C(2n,n)/4**n, independent of the step distribution; for general laws the fluctuation identities of Spitzer and Baxter hold` |
| 442 | `73a2f124` | `Rule` | `Recurrence Of Walk On Z` | `P(return to origin) = 1 since sum_n u_(2n) = inf; the walk is null recurrent (infinite expected return time)` |
| 443 | `d7015526` | `Rule` | `Biased Walk Return` | `with up-probability p the probability of ever returning is 1 - \|2p - 1\| and the expected number of visits is 1/\|2p-1\|; drift makes the walk transient for p != 1/2` |
| 444 | `77a8be2c` | `Rule` | `Range Of Simple Walk` | `E[R_n] ~ sqrt(8n/pi) for d = 1, ~ pi n/ln n for d = 2 (Dvoretzky-Erdos), ~ (1 - p(d)) n for d >= 3 with p(d) the return probability (the walk escapes with probability 1 - p(d) per visit)` |
| 445 | `e5c8b265` | `Rule` | `Return Probability d = 2` | `P(S_(2n) = 0) = u_(2n)**2 = (C(2n,n)/4**n)**2 ~ 1/(pi n) (rotation by 45 degrees decouples the coordinates; verified exactly n <= 5); sum diverges so the planar walk is recurrent` |
| 446 | `e4c8b0d2` | `Rule` | `Return Probability d = 3` | `P(S_(2n) = 0) = C(2n,n)/4**n * sum_(i+j+k=n) (n!/(i! j! k!)/3**n)**2 ~ 2 (3/(4 pi n))**(3/2) (verified exactly n <= 4); the sum converges so the walk is transient` |
| 447 | `6b557550` | `Rule` | `Polya Recurrence Theorem` | `simple random walk on Z**d is recurrent for d = 1, 2 and transient for d >= 3 (Polya 1921); more generally a mean-zero walk with finite variance is recurrent for d = 1, 2 (in d = 1 mean zero suffices) and a genuinely d-dimensional walk is transient for d >= 3 (Chung-Fuchs)` |
| 448 | `ad7f7233` | `Rule` | `Polya Return Probabilities` | `p(3) = 0.3405, p(4) = 0.1932, p(5) = 0.1352, p(6) = 0.1047 from p(d) = 1 - 1/u(d), u(d) = integral(0..inf) I_0(t/d)**d e**(-t) dt (quadrature verification; u(3) = 1.51639 is Watson integral)` |
| 449 | `b294cfb3` | `Rule` | `Local Limit Theorem Z**d` | `P(S_n = x) = (d/(2 pi n))**(d/2) 2 e**(-d \|x\|**2/(2n)) (1 + o(1)) for x of parity matching n (factor 2 from parity), uniformly for \|x\| = o(n**(2/3))` |
| 450 | `12c70405` | `Rule` | `Expected Exit Time From Ball` | `for simple walk in Z**d started at 0 the expected exit time from the ball of radius R is R**2 (1 + o(1)) (E\|S_n\|**2 = n gives optional stopping); in d = 1 the exit time of (-a,b) has expectation a b` |
| 451 | `fca19264` | `Rule` | `Random Walk Hitting Probabilities Via Green Function` | `for transient walks P_x(hit y) = G(x,y)/G(y,y) with G the Green function; harmonic measure and capacity follow` |
| 452 | `4819ee83` | `Rule` | `Walk Conditioned To Stay Positive` | `the Doob h-transform with h(x) = x gives the Bessel-3-like walk on {1,2,...} with up-probability (x+1)/(2x); it is transient and arises as the limit of conditioning on {S_1,...,S_n > 0}` |
| 453 | `d07d1f49` | `Rule` | `Self-Avoiding And Loop-Erased Walks` | `loop-erased random walk on Z**d is the spine of uniform spanning trees (Wilson algorithm); self-avoiding walk counts c_n grow like mu**n n**(gamma-1) with connective constant mu(Z**2) about 2.638 (rigorous bounds, hexagonal lattice sqrt(2 + sqrt(2)) by Duminil-Copin and Smirnov)` |
| 454 | `c2d53fd9` | `Rule` | `Lattice Path Counting Identities` | `the number of +-1 paths of length n from 0 to k staying nonnegative is (k+1)/(n+1) C(n+1,(n-k)/2) (Catalan triangle); Dyck paths of length 2n number C_n = C(2n,n)/(n+1), see Catalan Numbers in the Combinatorics catalogue` |
| 455 | `49cf0fa9` | `Rule` | `Continuous Limit Donsker Theorem` | `the rescaled interpolated walk S_(floor(n t))/sqrt(n) converges in distribution to Brownian motion; functionals (maximum, arcsine, exit times) converge to their Brownian counterparts with errors of order n**(-1/2)` |


#### P06.C02 Random Walks On Graphs And Electrical Networks  (leaves 456..476, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 456 | `236006f1` | `Rule` | `Network Walk Definition` | `a weighted graph with conductances c(x,y) = c(y,x) defines P(x,y) = c(x,y)/c(x), c(x) = sum_y c(x,y), reversible with pi(x) proportional to c(x); resistances r = 1/c` |
| 457 | `9254d47b` | `Rule` | `Harmonic Functions And Voltages` | `h(x) = sum_y P(x,y) h(y) off a boundary; the voltage with unit potential at a and zero at b is h(x) = P_x(T_a < T_b); the unique solution of the discrete Dirichlet problem` |
| 458 | `5b03ca03` | `Rule` | `Effective Resistance` | `R_eff(a,b) = 1/(c(a) P_a(T_b < T_a^+)) = (voltage difference for unit current); the escape probability P_a(T_b < T_a^+) = 1/(c(a) R_eff(a,b))` |
| 459 | `d6f1c897` | `Rule` | `Series And Parallel Laws` | `resistances add in series and conductances add in parallel; the star-triangle (Y-Delta) transformation reduces planar networks; verified values R_eff(0,1) are 2/5 on K_5, 6/7 on C_7, 1 on a path edge, 3/5 on the Petersen graph, 7/12 on the cube Q_3` |
| 460 | `d43bfebf` | `Rule` | `Thomson And Dirichlet Principles` | `R_eff = min over unit flows of the energy sum r(e) i(e)**2 = (min over potentials with unit difference of energy sum c(e)(df)**2)**(-1)` |
| 461 | `b7e3d4a8` | `Rule` | `Rayleigh Monotonicity Law` | `increasing any conductance (or adding an edge) cannot increase any effective resistance; shorting decreases and cutting increases it` |
| 462 | `68ad44f7` | `Rule` | `Nash-Williams Inequality` | `if Pi_k are disjoint edge cutsets separating a from infinity or from b, then R_eff >= sum_k (sum_(e in Pi_k) c(e))**(-1); a recurrence criterion: sum_k 1/c(Pi_k) = inf implies recurrence (Z**2 shells have cuts of size about 8k)` |
| 463 | `b511a202` | `Rule` | `Foster Theorem` | `for a finite connected unit-resistor graph sum over edges of R_eff(e) = n - 1 (verified: Petersen 15 edges * 3/5 = 9 for n = 10)` |
| 464 | `5feee44f` | `Rule` | `Recurrence Criterion By Resistance To Infinity` | `an infinite connected network is recurrent iff R_eff(a, infinity) = inf; Z**d is recurrent iff d <= 2; the binary tree is transient; quasi-isometric networks have the same type (Kanai)` |
| 465 | `bfdb1fff` | `Rule` | `Escape Probability And Edge Cutset` | `P_a(never return) = 1/(c(a) R_eff(a,inf)) for transient networks` |
| 466 | `470b5716` | `Rule` | `Cover And Hitting Times On Trees` | `on a tree E_a T_b equals the sum over edges of the path of (2 m_e + 1) with m_e the number of edges on a's side; the commute time is 2 m d(a,b) (R_eff = distance); the cover time of a tree is at most 2 m (n-1)` |
| 467 | `8d6ef3f4` | `Rule` | `Tetali Hitting Time Formula` | `E_a T_b = (1/2) sum_x c(x) (R_eff(a,b) + R_eff(b,x) - R_eff(a,x)) with c(x) the conductance sum at x (verified on Petersen, path, cycle, complete and star graphs)` |
| 468 | `b96cf373` | `Rule` | `Spectral Hitting Time Formula` | `for a reversible chain E_pi[T_x] = sum_(j>=2) f_j(x)**2/(1 - lambda_j) with f_j orthonormal in L2(pi), hence E_pi[T_x] <= (1/gamma)(1/pi(x) - 1); on K_n this gives (n-1)**2/n (verified)` |
| 469 | `6e9544b1` | `Rule` | `Random Walk Mean Hitting Times Table` | `complete graph K_n E T = n - 1, cycle k(n-k), path end to end (n-1)**2, hypercube Q_3 antipodal 10, Q_4 antipodal 64/3, star leaf to leaf 8 (n = 5), all verified in the Exact Results table` |
| 470 | `0b6733ae` | `Rule` | `Wilson Algorithm` | `loop-erased random walks from vertices in an arbitrary order produce a uniform random spanning tree; expected running time is the mean commute time sum_x pi(x) (E_x T_r + E_r T_x) (Propp-Wilson 1996), at most O(n**3) worst case` |
| 471 | `c93a7751` | `Rule` | `Aldous-Broder Algorithm` | `run the walk until all vertices are visited and keep the first-entrance edges; this is a uniform spanning tree in expected time equal to the cover time` |
| 472 | `a0f297b5` | `Rule` | `Random Walk And Graph Laplacian` | `P = I - D**(-1) L; harmonic functions are Laplacian null vectors; the Green function on a finite graph is the pseudo-inverse of L; effective resistance R_eff(a,b) = (e_a - e_b)**T L**+ (e_a - e_b) (see Laplacian And Related Spectra in the Graph Theory catalogue)` |
| 473 | `6d87d968` | `Rule` | `Return Probability Spectral Formula` | `P**t(x,x) = sum_j f_j(x)**2 pi(x) lambda_j**t; for vertex-transitive graphs the average over x is (1/n) sum_j lambda_j**t, which is the trace formula used for cycles, hypercubes and Cayley graphs` |
| 474 | `ee34a836` | `Rule` | `Escape Rate And Speed On Trees` | `simple random walk on the infinite d-regular tree has speed (d-2)/d and return probability 1/(d-1) (for d >= 3)` |
| 475 | `fa3ca205` | `Rule` | `Walks On The Infinite Regular Tree` | `the spectral radius of the d-regular tree walk is 2 sqrt(d-1)/d (Kesten) and the return probability decays like (2 sqrt(d-1)/d)**t; Ramanujan graphs match this spectral radius` |
| 476 | `b0bcf2a0` | `Rule` | `Random Walk On Random Graphs` | `simple walk on G(n, c ln n/n) above connectivity has cover time (1 + o(1)) c ln(c/(c-1)) n ln n (Cooper-Frieze); on random d-regular graphs cover time is (d-1)/(d-2) n ln n (Cooper-Frieze)` |


#### P06.C03 Exact Random Walk Values (Machine Computed)  (leaves 477..483, 7 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Polya return probability: probability that simple random walk on Z to the power d ever returns to the origin** | |
| 477 | `22e459fb` | `Row` | `d = 3` | `u(d) = expected visits to the origin = 1.51639, return probability 1 - 1/u(d) = 0.3405 (u(d) = integral(0..inf) (I_0(t/d))**d e**(-t) dt, computed by quadrature with analytic tail)` |
| 478 | `27e461da` | `Row` | `d = 4` | `u(d) = expected visits to the origin = 1.23947, return probability 1 - 1/u(d) = 0.1932 (u(d) = integral(0..inf) (I_0(t/d))**d e**(-t) dt, computed by quadrature with analytic tail)` |
| 479 | `28e4636d` | `Row` | `d = 5` | `u(d) = expected visits to the origin = 1.15631, return probability 1 - 1/u(d) = 0.1352 (u(d) = integral(0..inf) (I_0(t/d))**d e**(-t) dt, computed by quadrature with analytic tail)` |
| 480 | `25e45eb4` | `Row` | `d = 6` | `u(d) = expected visits to the origin = 1.11696, return probability 1 - 1/u(d) = 0.1047 (u(d) = integral(0..inf) (I_0(t/d))**d e**(-t) dt, computed by quadrature with analytic tail)` |
| | | | **Exact return probabilities after 2n steps P(S_2n = 0) (exhaustive dynamic programme, rational)** | |
| 481 | `db5bf4b8` | `Row` | `n = 1..5, d = 1` | `1/2, 3/8, 5/16, 35/128, 63/256` |
| 482 | `651fa14e` | `Row` | `n = 1..5, d = 2 (equal to the square of the d = 1 value)` | `1/4, 9/64, 25/256, 1225/16384, 3969/65536` |
| 483 | `1d78bde5` | `Row` | `n = 1..4, d = 3` | `1/6, 5/72, 155/3888, 2485/93312` |


### Part P07 — BRANCHING PROCESSES, URNS AND POPULATION MODELS  (leaves 484..522)


#### P07.C01 Galton-Watson Branching Processes  (leaves 484..505, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 484 | `016e98c9` | `Rule` | `Galton-Watson Process Definition` | `Z_0 = 1, Z_(n+1) = sum_(i=1..Z_n) xi_(n,i) with iid offspring xi of pmf p_k, mean m = E xi, variance sigma**2; the generation pgf is the n-fold composition f_n = f o ... o f` |
| 485 | `7f000ed3` | `Rule` | `Generation Size Moments` | `E[Z_n] = m**n and Var(Z_n) = sigma**2 m**(n-1) (m**n - 1)/(m - 1) for m != 1 (n sigma**2 for m = 1); verified by exact convolution for an offspring law (1/4,1/4,1/2)` |
| 486 | `8d4bc3b5` | `Rule` | `Extinction Probability` | `the probability of eventual extinction is the smallest root q in [0,1] of f(q) = q and equals lim f_n(0); q = 1 iff m <= 1 (excluding the degenerate p_1 = 1); for offspring (1/4,1/4,1/2) q = 1/2 and for Poisson(1.5) q = 0.4172 (iteration check)` |
| 487 | `fc6356e4` | `Rule` | `Criticality Classification` | `subcritical m < 1 (extinction certain, P(Z_n > 0) ~ c m**n), critical m = 1 (extinction certain, P(Z_n > 0) ~ 2/(sigma**2 n)), supercritical m > 1 (survival with probability 1 - q)` |
| 488 | `d77ecf3f` | `Rule` | `Kolmogorov Estimate Critical Case: if m = 1 and sigma**2 < inf then n P(Z_n > 0)` | `2/sigma**2 and, conditionally on survival, Z_n/n converges to an exponential with mean sigma**2/2 (Yaglom); numerical check for Poisson(1): n(1 - f_n(0)) = 2.000 at n = 2*10**5` |
| 489 | `ad93f2be` | `Rule` | `Yaglom Limit Subcritical Case` | `for m < 1 the law of Z_n given Z_n > 0 converges to a proper limit with pgf B satisfying B(f(s)) = m B(s) + 1 - m; the limit has finite mean iff E[xi log xi] < inf` |
| 490 | `8e73c36f` | `Rule` | `Martingale Convergence W` | `W_n = Z_n/m**n is a nonnegative martingale converging a.s. to W; E W = 1 iff E[xi log^+ xi] < inf (Kesten-Stigum), otherwise W = 0 a.s.; P(W = 0) = q` |
| 491 | `4cb71844` | `Rule` | `Functional Equation For The Limit W` | `the Laplace transform phi(s) = E[e**(-s W)] satisfies phi(m s) = f(phi(s)); for m > 1 and finite variance E W = 1 and Var W = sigma**2/(m (m - 1))` |
| 492 | `59f902d9` | `Rule` | `Total Progeny` | `the total number of individuals T = sum_n Z_n obeys the Otter-Dwass formula P(T = n) = (1/n) P(S_n = n - 1) with S_n the sum of n iid offspring counts (verified by exact power series for offspring (1/4,1/4,1/2) up to n = 9); T has pgf z f(T(z)) and finite mean 1/(1-m) for m < 1` |
| 493 | `19722d93` | `Rule` | `Borel Law For Poisson Offspring` | `Poisson(mu) offspring gives P(T = n) = e**(-mu n)(mu n)**(n-1)/n! (Borel distribution) and Borel-Tanner for k ancestors; the Lagrange inversion theorem is the generating-function proof` |
| 494 | `fd6a6d4d` | `Rule` | `Lagrange Inversion Connection` | `T(z) = z f(T(z)) gives [z**n] T = (1/n) [w**(n-1)] f(w)**n; counting plane trees gives Catalan numbers for the offspring law with pgf f(w) = (1+w)**2 or the geometric case (see Recurrences and Generating Functions M09 once written)` |
| 495 | `a500b80a` | `Rule` | `Simply Generated Trees And Random Tree Statistics` | `conditioning a critical Galton-Watson tree on T = n gives uniform random Cayley trees for Poisson(1) offspring and uniform plane trees for geometric(1/2); the height is of order sqrt(n) and the profile converges to Brownian excursion local time (Aldous)` |
| 496 | `f3e39f54` | `Rule` | `Geometric Offspring Explicit Iterate` | `for f(s) = p/(1 - q s) type (linear fractional) f_n is again linear fractional so P(Z_n = k) has a closed form and q, W are explicit` |
| 497 | `6e6ac801` | `Rule` | `Linear Fractional Offspring` | `for f(s) = 1 - m(1-s)/(1 + c(1-s)) type laws the iterates are f_n(s) = 1 - m**n (1-s)/(1 + c_n (1-s)), c_n = c (m**n - 1)/(m - 1); an exactly solvable subcritical, critical and supercritical family` |
| 498 | `efcf299f` | `Rule` | `Branching With Immigration` | `Z_(n+1) = sum xi + I_(n+1); subcritical m < 1 has a stationary limit iff E[log^+ I] < inf; the mean is E[I]/(1 - m) in the limit` |
| 499 | `a89fcd5b` | `Rule` | `Multitype Branching Processes` | `mean matrix M with entries m_ij; with M positive regular the Perron-Frobenius root rho decides: extinction certain iff rho <= 1 (nonsingular case), and Z_n/rho**n converges to W v for the right eigenvector v` |
| 500 | `baf69d79` | `Rule` | `Continuous-Time Markov Branching And Yule Process` | `individuals split at rate lambda, the Yule process Z_t is geometric with success probability e**(-lambda t) (P(Z_t = k) = e**(-lambda t)(1 - e**(-lambda t))**(k-1)), E Z_t = e**(lambda t)` |
| 501 | `8950ccd1` | `Rule` | `Birth-Death Process Extinction` | `linear birth rate lambda and death rate mu per individual: extinction probability min(1, mu/lambda) from one individual and P(Z_t = 0) = mu(e**((lambda-mu)t) - 1)/(lambda e**((lambda-mu)t) - mu)` |
| 502 | `7269969b` | `Rule` | `Bellman-Harris Age-Dependent Branching` | `lifetime distribution G and offspring pgf f give the Malthusian parameter alpha with m integral e**(-alpha t) dG(t) = 1; the population grows like e**(alpha t)` |
| 503 | `178b6bb8` | `Rule` | `Branching Random Walk And Maximum` | `n generations of binary splitting with Gaussian or Bernoulli displacements have maximal displacement n v - (3/(2 theta)) ln n + O(1) (Bramson); the speed v follows from the log-mgf Legendre condition` |
| 504 | `2912644c` | `Rule` | `Percolation Branching Approximation` | `the cluster of the origin in bond percolation on a tree with degree d+1 and retention p is a Galton-Watson process with binomial(d,p) offspring, critical at p_c = 1/d; G(n,c/n) components explore like Poisson(c) branching (Erdos-Renyi Models And Thresholds in the Graph Theory catalogue)` |
| 505 | `9c6bac73` | `Rule` | `Extinction Probability For Binomial Offspring` | `with offspring Binomial(d,p) the extinction probability is the smallest root of q = (1 - p + p q)**d; for d = 2, p = 3/4 the roots are 1/9 and 1, so q = 1/9` |


#### P07.C02 Urn And Population Models  (leaves 506..522, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 506 | `858c2341` | `Rule` | `Polya Urn` | `urn with a red and b black balls, each draw returns the ball plus c balls of the same colour; the number of reds in n draws is Beta-Binomial(n, a/c, b/c) (verified by exact enumeration for a = 2, b = 3, c = 1, n = 6); the draws are exchangeable and P(red at draw k) = a/(a+b) for every k` |
| 507 | `58d699a0` | `Rule` | `Polya Urn Limit` | `the red fraction is a bounded martingale converging almost surely to a Beta(a/c, b/c) variable; by de Finetti the draws are a mixture of iid Bernoulli(p) with p ~ Beta(a/c, b/c); with c = 0 the draws are iid with replacement` |
| 508 | `5e5dcf12` | `Rule` | `Friedman Urn` | `add alpha balls of the drawn colour and beta of the other; for alpha > beta the fraction converges to 1/2 with Gaussian fluctuations of order n**(-1/2) when alpha - beta < (alpha + beta)/2 (Freedman) and a non-Gaussian limit otherwise` |
| 509 | `4e64e262` | `Rule` | `Generalised Urn And Stochastic Approximation` | `for a replacement matrix with Perron root s and second eigenvalue lambda_2, fluctuations of the ball counts are of order n**(1/2) if Re(lambda_2)/s < 1/2 (Gaussian limit) and of order n**(Re(lambda_2)/s) otherwise (Janson); the proportion process is a stochastic approximation of the ODE x' = g(x) - x` |
| 510 | `47965752` | `Rule` | `Ehrenfest Urn` | `N balls in two urns, each step moves a uniformly chosen ball; lumped chain with stationary Binomial(N,1/2); see Discrete Markov Chains for the spectrum` |
| 511 | `5ef30ddc` | `Rule` | `Chinese Restaurant Process` | `customer n+1 sits at an existing table with probability (size)/(theta + n) or at a new table with probability theta/(theta + n); tables after n customers have mean sum_(i<n) theta/(theta+i) (verified for theta = 3/2, n = 7), the induced partition has the Ewens law` |
| 512 | `e6e9ee7f` | `Rule` | `Pitman-Yor Process Tables` | `with discount d in [0,1) and strength theta > -d, the next customer joins a table of size k with probability (k - d)/(theta + n) and a new table with probability (theta + d K_n)/(theta + n); the number of tables grows like n**d (power law) when d > 0` |
| 513 | `d84e38d6` | `Rule` | `Hoppe Urn` | `an urn with a single black ball of weight theta; draw a ball, return it with a new ball of a fresh colour if the black one is drawn, else with another of the same colour; the colour classes give the Chinese restaurant partition` |
| 514 | `414cbead` | `Rule` | `Preferential Attachment (Barabasi-Albert, Yule-Simon Mechanism)` | `a new vertex attaches with probability proportional to degree; the limiting degree law has tail k**(-3) (exponent 3), and the Simon model with innovation probability alpha has the Yule-Simon law with rho = 1/(1-alpha)` |
| 515 | `86ee0327` | `Rule` | `Wright-Fisher Model` | `X_(t+1) ~ Binomial(N, X_t/N), a martingale (E[X_(t+1) \| X_t] = X_t exactly, verified), absorbed at 0 or N with fixation probability i/N from i copies; lineages of the whole population coalesce within about 2N generations (Kingman Coalescent)` |
| 516 | `3b795305` | `Rule` | `Moran Process Fixation Law` | `birth-death chain with up-probability i r/(i r + N - i) (N-i)/N and down-probability (N-i)/(i r + N - i) i/N; the fixation probability of a single mutant of relative fitness r is (1 - 1/r)/(1 - 1/r**N) (verified exactly for N = 6, r = 2), 1/N for r = 1` |
| 517 | `db751e67` | `Rule` | `Kingman Coalescent` | `lineages merge pairwise at rate C(k,2) when k remain; the time to the most recent common ancestor of n samples has expectation 2(1 - 1/n) in coalescent units and the total tree length 2 H_(n-1); the number of segregating sites with mutation rate theta/2 has mean theta H_(n-1)` |
| 518 | `97ac8c65` | `Rule` | `Wright-Fisher With Mutation` | `the stationary allele frequency under symmetric two-allele mutation is Beta in the diffusion limit (samples are beta-binomial); the infinite-alleles model gives the Ewens sampling formula with theta = 4 N u for diploid or 2 N u for haploid populations` |
| 519 | `59a8575e` | `Rule` | `Epidemic Final Size (Reed-Frost)` | `chain-binomial epidemic with infection probability p per contact; final size distribution follows from the recursion on susceptible counts; the branching approximation has offspring Binomial(s, p) and threshold s p = 1` |
| 520 | `337c13f1` | `Rule` | `SIS Birth-Death Chain On Complete Graph` | `infection rate beta i (N-i)/N and recovery rate gamma i; the quasi-stationary distribution is concentrated near N (1 - gamma/beta) for beta > gamma and the extinction time is exponential in N` |
| 521 | `ebd3b1da` | `Rule` | `Random Recursive Tree` | `attach vertex n+1 to a uniform earlier vertex; the depth of vertex n has mean H_(n-1), the height is (e + o(1)) ln n, and the degree of the root is H_(n-1) on average` |
| 522 | `ff9834ed` | `Rule` | `Records And Secretary Chain` | `the probability that item i is a record in a random order is 1/i independently over i, so the record indicators are independent Bernoulli(1/i); this underlies the secretary problem and the cycle count of random permutations` |


### Part P08 — BIRTHDAY, COUPON COLLECTOR, OCCUPANCY AND RANDOM STRUCTURE PROBLEMS  (leaves 523..603)


#### P08.C01 Birthday Problem Family  (leaves 523..533, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 523 | `45428582` | `Rule` | `Birthday Problem Exact` | `for n people and d equally likely birthdays P(no shared birthday) = d!/((d-n)! d**n) = prod_(i=0..n-1) (1 - i/d); for d = 365 the first n with collision probability above 1/2 is 23 (0.5073)` |
| 524 | `2f647903` | `Rule` | `Birthday Approximation` | `P(collision) = 1 - exp(-n(n-1)/(2d) - n**3/(6 d**2) - ...) ~ 1 - e**(-n**2/(2d)); the n for probability p is about sqrt(2 d ln(1/(1-p))) (table in the computed section), the median about 1.1774 sqrt(d)` |
| 525 | `4758301d` | `Rule` | `Birthday Bounds` | `1 - e**(-n(n-1)/(2d)) <= P(collision) <= n(n-1)/(2d) (union bound); the lower bound uses 1 - x <= e**(-x)` |
| 526 | `cabd61d7` | `Rule` | `Expected Time To First Collision` | `E[N] = sum_(n>=0) prod_(i<n)(1 - i/d) = sqrt(pi d/2) + 2/3 + O(d**(-1/2)) (24.6166 for d = 365 against 24.6112)` |
| 527 | `9da40b79` | `Rule` | `Birthday Paradox For Hash Collisions` | `a b-bit hash gives a collision with probability 1/2 after about 1.1774 * 2**(b/2) values; 2**32 needs about 77164 values, 2**64 about 5.06 * 10**9 (computed table)` |
| 528 | `0f7d8cf9` | `Rule` | `Multiple Collision Birthday Problem` | `the count of k-fold coincidences among n draws from d values is asymptotically Poisson with mean C(n,k)/d**(k-1), so the 50 percent threshold is n of order (k! d**(k-1) ln 2)**(1/k); for k = 3 and d = 365 it is 88 (exact dynamic programme)` |
| 529 | `34f66625` | `Rule` | `Non-Uniform Birthdays` | `collision probability is minimised by the uniform law; with probabilities p_i the expected number of colliding pairs is C(n,2) sum p_i**2 (collision probability), so the effective d is 1/sum p_i**2` |
| 530 | `5997cc53` | `Rule` | `Birthday Problem With Two Groups` | `for n boys and m girls with d days, P(no boy shares a day with a girl) = d**(-n-m) sum_k S(n,k) (d)_k (d-k)**m (S Stirling numbers of the second kind), approximately exp(-n m/d)` |
| 531 | `63fb1965` | `Rule` | `Almost Birthday Problem` | `for n values placed uniformly on a circle of d positions, P(no two within circular distance k) = (d - n k - 1)!/(d**(n-1) (d - n(k+1))!) (Abramson-Moser); the threshold is n of order sqrt(d/(2k+1))` |
| 532 | `85476e64` | `Rule` | `Birthday Attack And Pollard Rho` | `for a random function on d points the tail plus cycle length (rho length) has mean sqrt(pi d/2), so Floyd or Brent cycle detection finds a collision in order sqrt(d) evaluations (Integer Factorisation Algorithms and Complexities in the Number Theory catalogue)` |
| 533 | `64aeb917` | `Rule` | `Random Mapping Statistics` | `for a uniform random function on n points the expected number of cyclic points is sqrt(pi n/2), of components (1/2) ln n, of image points n(1 - 1/e), and the expected rho length sqrt(pi n/2)` |


#### P08.C02 Coupon Collector And Variants  (leaves 534..541, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 534 | `5e4384ba` | `Rule` | `Coupon Collector Expectation And Variance` | `E[T] = n H_n = n ln n + gamma n + 1/2 + O(1/n), Var(T) = n**2 H_n^(2) - n H_n ~ pi**2 n**2/6 (computed values: n = 52 gives 235.98 with sd 64.50, n = 365 gives 2364.65, sd 465.21)` |
| 535 | `85152633` | `Rule` | `Coupon Collector Limit Law` | `(T - n ln n)/n converges in distribution to the Gumbel law with cdf exp(-e**(-c)); the upper tail P(T > n ln n + c n) <= e**(-c)` |
| 536 | `da8b6877` | `Rule` | `Coupon Collector Partial Collection` | `the expected time to collect r distinct of n types is n (H_n - H_(n-r)); collecting half takes about n ln 2 draws` |
| 537 | `5a17b7b2` | `Rule` | `Coupon Collector Unequal Probabilities` | `E[T] = integral(0..inf) (1 - prod_i (1 - e**(-p_i t))) dt = sum_(S nonempty) (-1)**(\|S\|+1)/(sum_(i in S) p_i) (Flajolet-Gardy-Thimonier); minimised by the uniform law` |
| 538 | `36e9d9ec` | `Rule` | `Double Dixie Cup Problem` | `the time to collect m copies of each of n types is n (ln n + (m-1) ln ln n + C_m + o(1)) with C_m = gamma - ln((m-1)!) (Newman-Shepp 1960)` |
| 539 | `0f376f78` | `Rule` | `Coupon Collector With Group Draws` | `drawing k distinct coupons per box at once has expected boxes about (n/k) ln n for k << n; sampling without replacement within a box changes only lower-order terms` |
| 540 | `8038aaea` | `Rule` | `Coupon Collector Expectation Via Stirling Numbers` | `P(T = k) = n! S(k-1,n-1)/n**k and E[T] = sum_k k P(T = k) = n H_n (verified exactly for n = 6)` |
| 541 | `48cb243b` | `Rule` | `Stopping Time Of Last Coupon` | `the last type collected is uniform among types, and given the collection times the order of first appearance is a uniform random permutation` |


#### P08.C03 Occupancy And Balls In Bins  (leaves 542..553, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 542 | `a1a8ac31` | `Rule` | `Maximum Load Of n Balls In n Bins` | `max load = (1 + o(1)) ln n/ln ln n with high probability (Gonnet: E = Gamma^(-1)(n) - 3/2 + o(1)); exact E[max] for n = m = 6, 8, 10 is 2.408, 2.597, 2.749 (computed)` |
| 543 | `0e02d766` | `Rule` | `Maximum Load For m >= n ln n Balls` | `max load = m/n + sqrt(2 (m/n) ln n)(1 + o(1)) with high probability (Raab-Steger); the heavy-load regime concentrates around the mean` |
| 544 | `7506f5c2` | `Rule` | `Two Choices Paradigm` | `placing each ball in the less loaded of two random bins gives max load ln ln n/ln 2 + O(1) w.h.p. (Azar-Broder-Karlin-Upfal), exponentially better; d choices give ln ln n/ln d + O(1); Vocking asymmetric d-left gives ln ln n/(d ln phi_d)` |
| 545 | `6a6d7290` | `Rule` | `Empty Bins Poisson Regime` | `m = n ln n + c n balls leave a Poisson(e**(-c)) number of empty bins; with m = alpha n balls the fraction of empty bins concentrates at e**(-alpha) with variance of order 1/n (McDiarmid bound exp(-2 eps**2/m) on the count deviation)` |
| 546 | `14c311d8` | `Rule` | `Occupancy Expected Values` | `E[bins with exactly k balls] = n C(m,k) (1/n)**k (1-1/n)**(m-k) ~ n e**(-alpha) alpha**k/k! for alpha = m/n fixed` |
| 547 | `9872a689` | `Rule` | `Poissonisation Of Occupancy` | `the bin counts of m balls equal independent Poisson(alpha) conditioned on total m; probabilities of monotone events change by at most a factor 2 (and by e sqrt(m) in general)` |
| 548 | `3a7878ae` | `Rule` | `Birthday-Type Collision Count Distribution` | `the number of colliding pairs among n draws from d values has mean C(n,2)/d and is asymptotically Poisson when n = O(sqrt(d)) (Chen-Stein, error O(n**3/d**2 + ...))` |
| 549 | `35c081a2` | `Rule` | `Linear Probing Expected Probes` | `at load factor alpha the expected probes are (1 + 1/(1-alpha))/2 for a successful and (1 + 1/(1-alpha)**2)/2 for an unsuccessful search (Knuth; Monte Carlo check at alpha = 0.5 gives 1.499 and 2.560 against 1.5 and 2.5, tolerance 0.1); separate chaining averages 1 + alpha/2 and alpha` |
| 550 | `033d624f` | `Rule` | `Cuckoo Hashing Thresholds` | `with 2 hash functions insertion succeeds with high probability up to load 1/2; with 3 and 4 functions the thresholds are 0.9179 and 0.9768 (orientability thresholds of random hypergraphs)` |
| 551 | `a5854048` | `Rule` | `Bloom Filter False Positive Rate` | `with m bits, n items, k hashes the rate is (1 - e**(-k n/m))**k approximately, minimised at k = (m/n) ln 2 with rate 2**(-k) = (0.6185)**(m/n); see Bloom Filter Family in the Sets catalogue` |
| 552 | `15bea809` | `Rule` | `Random Allocation Bounds` | `for any fixed bin the load is Binomial(m,1/n) and the loads are negatively associated, so all Chernoff bounds apply to sums over any subset of bins` |
| 553 | `a75adb11` | `Rule` | `Occupancy Distribution Moments` | `with N_j the number of bins with load j, E[N_0] = n(1-1/n)**m, Var(N_0) = n(1-1/n)**m + n(n-1)(1-2/n)**m - n**2 (1-1/n)**(2m) (formula used for the computed expected empty bins)` |


#### P08.C04 Random Permutation And Selection Problems  (leaves 554..569, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 554 | `5c344072` | `Rule` | `Matching Problem: P(random permutation of n has no fixed point) = sum_(k=0..n) (-1)**k/k!` | `1/e, with error at most 1/(n+1)! (computed: 1/3, 3/8, 11/30, 53/144, 2119/5760 ...); the derangement count D_n = round(n!/e)` |
| 555 | `702aa60b` | `Rule` | `Number Of Fixed Points Asymptotics: for fixed k, P(exactly k fixed points)` | `e**(-1)/k! as n -> inf; the first n moments of the fixed-point count equal those of Poisson(1)` |
| 556 | `0bee5834` | `Rule` | `Longest Cycle Of A Random Permutation` | `the expected longest cycle length is about 0.6243 n (Golomb-Dickman constant lambda = 0.62433); the proportion of permutations with a cycle longer than n/2 is ln 2` |
| 557 | `3b5e0d3a` | `Rule` | `Cycle Type Poisson-Dirichlet Limit` | `the normalised cycle lengths in decreasing order converge to Poisson-Dirichlet(1); the number of cycles of length j converges to independent Poisson(1/j)` |
| 558 | `1e482a1b` | `Rule` | `Order Of Random Permutation` | `ln(order) is asymptotically normal with mean (ln n)**2/2 and variance (ln n)**3/3 (Erdos-Turan)` |
| 559 | `532f7480` | `Rule` | `Record Counts` | `the number of records in a random order of length n is Bernoulli sum with mean H_n and variance H_n - H_n**(2); the probability that the last item is a record is 1/n` |
| 560 | `26a24f44` | `Rule` | `Secretary Problem` | `observing the first r-1 of n candidates and then choosing the first better one succeeds with probability (r-1)/n sum_(j=r..n) 1/(j-1), maximised near r = n/e with value approaching 1/e (computed: 0.43333 for n = 5, 0.37104 for n = 100)` |
| 561 | `004cde09` | `Rule` | `Odds Theorem` | `for independent indicators with success probabilities p_i the optimal rule stops at the first success from the largest index s with sum_(i>=s) p_i/(1-p_i) >= 1, winning with probability prod_(i>=s) (1-p_i) sum_(i>=s) p_i/(1-p_i) (Bruss)` |
| 562 | `3e2ae486` | `Rule` | `Prophet Inequality` | `for independent nonnegative values a threshold rule achieves at least half of E[max] (Krengel-Sucheston), and 1/2 is best possible` |
| 563 | `5d685529` | `Rule` | `Longest Increasing Subsequence` | `for a uniform permutation E[L_n] = 2 sqrt(n) - 1.7711 n**(1/6) + o(n**(1/6)) (Baik-Deift-Johansson, Tracy-Widom fluctuations); see Young Tableaux, Hook Length Formula and RSK in the Combinatorics catalogue` |
| 564 | `eb4fb48f` | `Rule` | `Runs In Random Sequences` | `the number of runs in n fair flips has mean (n+1)/2 and variance (n-1)/4; the expected waiting time for pattern HH is 6 and for HT is 4 (Conway leading number formula, Penney game nontransitivity)` |
| 565 | `c9c8eeff` | `Rule` | `Waiting Time For A Pattern` | `for a pattern of length k the expected waiting time in fair flips is sum over self-overlaps j (prefix = suffix of length j) of 2**j (Conway correlation); HHH 14, HTH 10, HHT 8; ABRACADABRA needs 26**11 + 26**4 + 26 by the same overlap rule` |
| 566 | `b8f20fb6` | `Rule` | `Penney Game` | `for length-3 patterns the second player can always choose a reply that beats the first with probability between 2/3 and 7/8, so the relation beats is non-transitive` |
| 567 | `0a4fd77d` | `Rule` | `Random Bits And Shuffles` | `a procedure generating all n! orders must consume at least log2(n!) bits; 52 cards need 225.58 bits, so a 32-bit seed reaches at most 2**32 of the 52! orders` |
| 568 | `31f1a4fc` | `Rule` | `Sampling Without Replacement Distinct Counts` | `drawing k from N items, the expected number of items of a marked class of size K is k K/N and the variance carries factor (N-k)/(N-1) (Hypergeometric Distribution)` |
| 569 | `a0806c63` | `Rule` | `Expected Number Of Distinct Values` | `n draws from d equally likely values give d (1 - (1-1/d)**n) distinct values on average, approaching d (1 - e**(-n/d)); the unseen fraction e**(-n/d) is the occupancy estimate of Good-Turing type` |


#### P08.C05 Exact Occupancy, Birthday, Coupon And Stopping Values (Machine Computed)  (leaves 570..603, 34 leaves)

| ord | key | kind | expression | Value |
|---:|:---|:---|:---|:---|
| | | | **Birthday problem: smallest group size n with collision probability at least p among d equally likely values (exact product, p = 1/2, 0.9, 0.99, 0.999)** | |
| 570 | `0f0e33a6` | `Row` | `d = 365` | `n = 23, 41, 57, 70; sqrt(2 d ln(1/(1-p))) = 22.5, 41.0, 58.0, 71.0 (exact product)` |
| 571 | `87b7663b` | `Row` | `d = 1000` | `n = 38, 68, 95, 116; sqrt(2 d ln(1/(1-p))) = 37.2, 67.9, 96.0, 117.5 (exact product)` |
| 572 | `68915ced` | `Row` | `d = 2^16` | `n = 302, 550, 776, 950; sqrt(2 d ln(1/(1-p))) = 301.4, 549.4, 776.9, 951.5 (exact product)` |
| 573 | `d48bf6c3` | `Row` | `d = 2^32` | `n = 77164, 140638, 198892, 243591; sqrt(2 d ln(1/(1-p))) = 77162.7, 140638.0, 198892.2, 243592.2 (cubic-corrected log product, error of a few units)` |
| 574 | `64939538` | `Row` | `d = 2^64` | `n = 5056937541, 9216853901, 13034599789, 15964059242; sqrt(2 d ln(1/(1-p))) = 5056937540.7, 9216853901.2, 13034599789.5, 15964059242.9 (cubic-corrected log product, error of a few units)` |
| 575 | `ec613f81` | `Row` | `Expected number of draws until the first repeat, d = 365` | `24.6166 (exact sum of P(no repeat among n)); sqrt(pi d/2) + 2/3 = 24.6112` |
| 576 | `f1834ad1` | `Row` | `Triple birthday (three people sharing a birthday), d = 365` | `smallest n with probability at least 1/2 is 88 (exact dynamic programme)` |
| | | | **Coupon collector: expected time n H_n and standard deviation for n equally likely types** | |
| 577 | `56e6f496` | `Row` | `n = 6` | `E[T] = 14.700, sd = 6.244, n ln n + gamma n + 1/2 = 14.714` |
| 578 | `059ac2ed` | `Row` | `n = 10` | `E[T] = 29.290, sd = 11.211, n ln n + gamma n + 1/2 = 29.298` |
| 579 | `ed9cdbbc` | `Row` | `n = 26` | `E[T] = 100.215, sd = 31.405, n ln n + gamma n + 1/2 = 100.218` |
| 580 | `6b90d623` | `Row` | `n = 52` | `E[T] = 235.978, sd = 64.501, n ln n + gamma n + 1/2 = 235.980` |
| 581 | `afa0c1e7` | `Row` | `n = 100` | `E[T] = 518.738, sd = 125.822, n ln n + gamma n + 1/2 = 518.739` |
| 582 | `837b1ea4` | `Row` | `n = 365` | `E[T] = 2364.646, sd = 465.207, n ln n + gamma n + 1/2 = 2364.646` |
| 583 | `51112575` | `Row` | `n = 1000` | `E[T] = 7485.471, sd = 1279.238, n ln n + gamma n + 1/2 = 7485.471` |
| 584 | `4a454dbc` | `Row` | `Exact pmf check, n = 6` | `P(T = k) = 6! S(k-1,5)/6**k verified for k = 6, 7, 10, 15; mean 14.7000` |
| | | | **Balls in bins: exact expected maximum load for m balls in n bins (exhaustive over multinomial counts)** | |
| 585 | `560475d4` | `Row` | `m = 6 balls, n = 6 bins` | `E[max load] = 2.40818; E[empty bins] = 2.00939 = n(1-1/n)**m` |
| 586 | `1b4b85ec` | `Row` | `m = 8 balls, n = 8 bins` | `E[max load] = 2.59723; E[empty bins] = 2.74887 = n(1-1/n)**m` |
| 587 | `9d2f9dd2` | `Row` | `m = 10 balls, n = 10 bins` | `E[max load] = 2.74869; E[empty bins] = 3.48678 = n(1-1/n)**m` |
| 588 | `bf1e2025` | `Row` | `m = 12 balls, n = 6 bins` | `E[max load] = 3.92920; E[empty bins] = 0.67294 = n(1-1/n)**m` |
| | | | **Secretary problem: optimal cutoff r and success probability for n candidates (exact)** | |
| 589 | `5be6fc75` | `Row` | `n = 3` | `skip the first r - 1 = 1, success probability 0.50000 (limit 1/e = 0.36788, r - 1 ~ n/e)` |
| 590 | `55e6f303` | `Row` | `n = 5` | `skip the first r - 1 = 2, success probability 0.43333 (limit 1/e = 0.36788, r - 1 ~ n/e)` |
| 591 | `059ac2ed` | `Row` | `n = 10` | `skip the first r - 1 = 3, success probability 0.39869 (limit 1/e = 0.36788, r - 1 ~ n/e)` |
| 592 | `eb9cd896` | `Row` | `n = 20` | `skip the first r - 1 = 7, success probability 0.38421 (limit 1/e = 0.36788, r - 1 ~ n/e)` |
| 593 | `6d90d949` | `Row` | `n = 50` | `skip the first r - 1 = 18, success probability 0.37428 (limit 1/e = 0.36788, r - 1 ~ n/e)` |
| 594 | `afa0c1e7` | `Row` | `n = 100` | `skip the first r - 1 = 37, success probability 0.37104 (limit 1/e = 0.36788, r - 1 ~ n/e)` |
| 595 | `51112575` | `Row` | `n = 1000` | `skip the first r - 1 = 368, success probability 0.36820 (limit 1/e = 0.36788, r - 1 ~ n/e)` |
| | | | **Matching (rencontres) problem: P(no fixed point) for a uniform permutation of n** | |
| 596 | `5ae6fae2` | `Row` | `n = 2` | `1/2 = 0.50000000 (1/e = 0.36787944)` |
| 597 | `5be6fc75` | `Row` | `n = 3` | `1/3 = 0.33333333 (1/e = 0.36787944)` |
| 598 | `54e6f170` | `Row` | `n = 4` | `3/8 = 0.37500000 (1/e = 0.36787944)` |
| 599 | `55e6f303` | `Row` | `n = 5` | `11/30 = 0.36666667 (1/e = 0.36787944)` |
| 600 | `56e6f496` | `Row` | `n = 6` | `53/144 = 0.36805556 (1/e = 0.36787944)` |
| 601 | `60e70454` | `Row` | `n = 8` | `2119/5760 = 0.36788194 (1/e = 0.36787944)` |
| 602 | `059ac2ed` | `Row` | `n = 10` | `16481/44800 = 0.36787946 (1/e = 0.36787944)` |
| | | | **Linear probing at load factor 0.5 in a table of 20000 slots (Monte Carlo sanity, tolerance 0.05 and 0.1)** | |
| 603 | `0fc08fcd` | `Row` | `Measured versus Knuth formula` | `successful search 1.499 versus (1 + 1/(1-a))/2 = 1.5; unsuccessful 2.560 versus (1 + 1/(1-a)**2)/2 = 2.5` |


### Part P09 — ENTROPY AND INFORMATION MEASURES ON DISCRETE SPACES  (leaves 604..645)


#### P09.C01 Entropy, Divergences And Inequalities  (leaves 604..629, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 604 | `28283949` | `Rule` | `Shannon Entropy` | `H(X) = -sum_x p(x) log p(x) with 0 log 0 = 0; 0 <= H(X) <= log \|support\|, equality iff degenerate resp. uniform; base 2 gives bits, base e nats (1 nat = 1.4427 bits)` |
| 605 | `16df5b44` | `Rule` | `Binary Entropy Function: h(p) = -p log2 p - (1-p) log2(1-p), concave, symmetric, h(1/2) = 1, h(0.11) = 0.4999, h(p) ~ p log2(1/p) + 1.4427 p as p` | `0, h(p) <= 2 sqrt(p(1-p)) and h(p) >= 4 p (1-p)` |
| 606 | `b134f359` | `Rule` | `Joint And Conditional Entropy` | `H(X,Y) = -sum p(x,y) log p(x,y), H(Y \| X) = H(X,Y) - H(X) = sum_x p(x) H(Y \| X = x) >= 0; conditioning reduces entropy H(Y \| X) <= H(Y)` |
| 607 | `44c4e38c` | `Rule` | `Chain Rule For Entropy` | `H(X_1,...,X_n) = sum_i H(X_i \| X_1,...,X_(i-1)) <= sum_i H(X_i) with equality iff independent` |
| 608 | `7adf4b69` | `Rule` | `Mutual Information` | `I(X;Y) = H(X) + H(Y) - H(X,Y) = D(p(x,y) \|\| p(x)p(y)) >= 0, zero iff independent; I(X;Y) = H(X) - H(X \| Y); conditional I(X;Y \| Z) with chain rule I(X;Y,Z) = I(X;Z) + I(X;Y \| Z)` |
| 609 | `b60b13a5` | `Rule` | `Data Processing Inequality` | `for a Markov chain X - Y - Z, I(X;Z) <= I(X;Y) and I(X;Z) <= I(Y;Z); applies to all f-divergences` |
| 610 | `2ce85be6` | `Rule` | `Kullback-Leibler Divergence` | `D(P \|\| Q) = sum_x P(x) log(P(x)/Q(x)) >= 0 with equality iff P = Q (Gibbs inequality); infinite if P is not absolutely continuous with respect to Q; not symmetric, no triangle inequality; D(P \|\| uniform on n) = log n - H(P)` |
| 611 | `550ae900` | `Rule` | `Log-Sum Inequality` | `sum a_i log(a_i/b_i) >= (sum a_i) log(sum a_i/sum b_i), the source of convexity of D and of Gibbs inequality` |
| 612 | `6469931c` | `Rule` | `Jensen-Shannon Divergence` | `JSD(P,Q) = (1/2) D(P \|\| M) + (1/2) D(Q \|\| M) with M = (P+Q)/2, bounded by log 2 (1 bit), symmetric, and its square root is a metric` |
| 613 | `39a68026` | `Rule` | `Total Variation Distance And Mixing Definitions` | `TV(P,Q) = (1/2) sum \|P(x) - Q(x)\| = max_A (P(A) - Q(A)) = 1 - sum min(P,Q); an f-divergence with f(t) = \|t-1\|/2; the maximal coupling attains P(X != Y) = TV` |
| 614 | `cf2b5ada` | `Rule` | `Pinsker Inequality` | `TV(P,Q) <= sqrt(D(P \|\| Q)/2) with D in nats (equivalently TV <= sqrt((ln 2/2) D_bits)); tight up to constants; the reverse bounds need the minimum probability (Sason-Verdu)` |
| 615 | `bb71ff5a` | `Rule` | `Hellinger Distance` | `H**2(P,Q) = (1/2) sum (sqrt P - sqrt Q)**2 = 1 - sum sqrt(P Q); H**2 <= TV <= sqrt(2) H and H**2 <= D(P \|\| Q)/2 with D in nats` |
| 616 | `10725bd5` | `Rule` | `Chi-Square Divergence` | `chi2(P \|\| Q) = sum (P-Q)**2/Q >= D(P \|\| Q) (nats), and D <= ln(1 + chi2); additive over product measures as 1 + chi2 multiplies` |
| 617 | `4c9e4926` | `Rule` | `f-Divergence` | `D_f(P \|\| Q) = sum Q(x) f(P(x)/Q(x)) for convex f with f(1) = 0: KL f = t ln t, reverse KL f = -ln t, TV f = \|t-1\|/2, chi-square f = (t-1)**2, Hellinger f = (sqrt t - 1)**2/2; all satisfy data processing and joint convexity` |
| 618 | `be6d87b9` | `Rule` | `Renyi Entropy` | `H_alpha(X) = (1/(1-alpha)) log sum p(x)**alpha, alpha >= 0, alpha != 1; H_0 = log \|support\| (Hartley), H_1 = Shannon, H_2 = -log sum p**2 (collision entropy), H_inf = -log max p (min-entropy); nonincreasing in alpha` |
| 619 | `14ffaa82` | `Rule` | `Renyi Divergence` | `D_alpha(P \|\| Q) = (1/(alpha-1)) log sum P**alpha Q**(1-alpha), nondecreasing in alpha, D_1 = KL; used in differential privacy composition and in analysing sampling error (replacing Q by P changes expectations by at most the Renyi factor)` |
| 620 | `7cbd9027` | `Rule` | `Tsallis Entropy: S_q = (1 - sum p**q)/(q - 1), q` | `1 gives Shannon (nats); nonadditive on independent systems` |
| 621 | `c959c5ba` | `Rule` | `Collision Probability Relation` | `sum p(x)**2 = 2**(-H_2) is the probability that two iid draws agree; the birthday effective domain size is 2**H_2 (Birthday Problem Family)` |
| 622 | `eddc5a73` | `Rule` | `Entropy Of Standard Laws` | `Bernoulli h(p); uniform log n; Binomial(n,p) ~ (1/2) log(2 pi e n p(1-p)) (computed exact 4.3690 bits for n = 100, p = 1/2 against 4.3690); Poisson(lambda) ~ (1/2) ln(2 pi e lambda) - 1/(12 lambda) + ... ; geometric on trials (h(p))/p (2 bits for p = 1/2)` |
| 623 | `2a4c5351` | `Rule` | `Maximum Entropy Principle Discrete` | `on a finite set the uniform law maximises H; with constraints E[f_i(X)] = c_i the maximiser is p(x) proportional to exp(sum lambda_i f_i(x)) (Gibbs); on N_0 with fixed mean the geometric law; on {0,...,n} with fixed mean the truncated geometric (Gibbs form)` |
| 624 | `d345c451` | `Rule` | `Subadditivity And Han Inequality` | `H(X_1..X_n)/n is nonincreasing in the block size of the conditional entropy rates; Shearer lemma: if each coordinate is covered at least k times by sets S_j then sum_j H(X_(S_j)) >= k H(X_1..X_n); used for counting (triangles, Loomis-Whitney)` |
| 625 | `075fb2c0` | `Rule` | `Fano Inequality` | `for any estimator X_hat(Y) of X over alphabet size \|X\|, H(X \| Y) <= h(P_e) + P_e log(\|X\| - 1), so P_e >= (H(X \| Y) - 1)/log(\|X\| - 1); the basis of minimax lower bounds` |
| 626 | `658e86c0` | `Rule` | `Entropy Continuity Bound` | `if TV(P,Q) = epsilon then \|H(P) - H(Q)\| <= epsilon log(n - 1) + h(epsilon) over n outcomes (Fannes-Audenaert); entropy is continuous but not uniformly over countable alphabets` |
| 627 | `ed447013` | `Rule` | `Maximum Entropy Of Sums` | `for independent integer-valued sums the entropy power inequality has a discrete analogue only in modified forms (Tao, Harremoes); Poisson is the maximum entropy law among ultra-log-concave laws with given mean` |
| 628 | `29b86f9c` | `Rule` | `Entropy Of A Random Permutation And Sorting` | `H = log2(n!) = n log2 n - 1.4427 n + O(log n); this is the information-theoretic lower bound ceil(log2 n!) on comparisons to sort (n = 52 gives 225.58 bits)` |
| 629 | `5b21ccdf` | `Rule` | `Typical Sets: for iid X_i the AEP -(1/n) log p(X^n)` | `H(X) in probability; the typical set A_eps^(n) has probability > 1 - eps and size at most 2**(n(H+eps)) and at least (1-eps) 2**(n(H-eps)) for large n` |


#### P09.C02 Source Coding, Channels And Types  (leaves 630..645, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 630 | `4e153f4e` | `Rule` | `Kraft Inequality` | `a binary prefix code with lengths l_i exists iff sum 2**(-l_i) <= 1; uniquely decodable codes satisfy the same inequality (McMillan)` |
| 631 | `104273af` | `Rule` | `Shannon Source Coding Bound: the expected length of any prefix code satisfies L >= H(X) and the Shannon code l_i = ceil(-log2 p_i) achieves L < H + 1; coding blocks of n symbols gives L/n` | `H` |
| 632 | `75438823` | `Rule` | `Huffman Code` | `merging the two least probable symbols repeatedly gives an optimal prefix code with H <= L < H + 1, O(n log n) time (O(n) when sorted), and L < H + p_max + 0.086 (Gallager)` |
| 633 | `a70b533f` | `Rule` | `Shannon-Fano-Elias And Arithmetic Coding` | `coding with cumulative probabilities gives length ceil(log2(1/p)) + 1 per symbol; arithmetic coding approaches H within 2 bits per whole message with O(n) operations` |
| 634 | `9fc527ca` | `Rule` | `Knuth-Yao Sampling And Entropy` | `the expected number of fair coin flips of any exact sampler for P is at least H(P) and the optimal DDG-tree sampler uses less than H + 2 (Exact Sampling Algorithms)` |
| 635 | `bf7ed902` | `Rule` | `Binary Symmetric Channel Capacity` | `C = 1 - h(p) bits per use for crossover probability p (0.5310 bits at p = 0.1); the binary erasure channel has C = 1 - epsilon and the Z-channel with crossover p has C = log2(1 + (1-p) p**(p/(1-p)))` |
| 636 | `b5f2bf4e` | `Rule` | `Channel Coding Theorem` | `rates R < C are achievable with error probability to 0 and R > C are not (strong converse via Fano and type counting); the finite-blocklength expansion is n R <= n C - sqrt(n V) Q**(-1)(epsilon) + O(log n) (Polyanskiy-Poor-Verdu)` |
| 637 | `2060d48a` | `Rule` | `Method Of Types Counts` | `the number of types of length n over k symbols is C(n+k-1,k-1) <= (n+1)**k and the size of a type class T satisfies (n+1)**(-k) 2**(n H(T)) <= \|T\| <= 2**(n H(T)); probability of a type class under iid Q is 2**(-n D(T \|\| Q)) up to polynomial factors` |
| 638 | `56ca92ab` | `Rule` | `Binomial Coefficient Entropy Bounds` | `2**(n h(k/n))/sqrt(8 n (k/n)(1 - k/n)) <= C(n,k) <= 2**(n h(k/n))/sqrt(2 pi n (k/n)(1 - k/n)) for 0 < k < n` |
| 639 | `df8d5711` | `Rule` | `Stirling Entropy Approximation` | `ln n! = n ln n - n + (1/2) ln(2 pi n) + 1/(12 n) - ...; the correction brackets: sqrt(2 pi n)(n/e)**n e**(1/(12 n+1)) < n! < sqrt(2 pi n)(n/e)**n e**(1/(12 n))` |
| 640 | `5aedc4fb` | `Rule` | `Min-Entropy And Guessing` | `the best single guess succeeds with probability 2**(-H_inf); Massey bound E[guesses] >= 2**(H - 2) + 1 when H >= 2 bits` |
| 641 | `60e63526` | `Rule` | `Leftover Hash Lemma` | `a 2-universal hash of m bits applied to a source with min-entropy k >= m + 2 log2(1/epsilon) is within statistical distance epsilon (TV) of uniform jointly with the hash function` |
| 642 | `06b68b01` | `Rule` | `Differential Privacy Discrete Mechanisms` | `the geometric mechanism adds two-sided geometric noise with parameter e**(-epsilon/Delta) for epsilon-DP of integer queries of sensitivity Delta; randomised response with truth probability e**epsilon/(1+e**epsilon) is epsilon-DP; Renyi divergence composes additively` |
| 643 | `27447daa` | `Rule` | `Information Bottleneck Discrete: minimise I(X;T) - beta I(T;Y) over stochastic maps X` | `T; self-consistent equations p(t \| x) proportional to p(t) exp(-beta D(p(y \| x) \|\| p(y \| t))) solved by alternating Blahut-Arimoto-type iteration` |
| 644 | `d2575986` | `Rule` | `Blahut-Arimoto Algorithm` | `alternating maximisation computes channel capacity C = max_p I(X;Y) and rate-distortion functions with monotone convergence at rate O(1/t) in capacity value; each iteration costs O(\|X\| \|Y\|)` |
| 645 | `74779c88` | `Rule` | `Estimating Entropy From Samples` | `the plug-in estimate is biased low with E[H_hat] - H ~ -(k-1)/(2n) (Miller-Madow correction adds (k-1)/(2n) nats); for k >> n consistent estimation needs n of order k/log k samples (Valiant-Valiant, Wu-Yang)` |


### Part P10 — LIMIT THEOREMS, MARTINGALES AND STOPPING IN DISCRETE PROBABILITY  (leaves 646..691)


#### P10.C01 Limit Theorems And Approximation Error Laws  (leaves 646..671, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 646 | `53e2151e` | `Rule` | `Weak Law Of Large Numbers: for iid X_i with finite mean mu, mean_n` | `mu in probability; with finite variance P(\|mean_n - mu\| >= eps) <= sigma**2/(n eps**2)` |
| 647 | `74563bbb` | `Rule` | `Strong Law Of Large Numbers: for iid X_i with E\|X\| < inf, mean_n` | `mu almost surely (Kolmogorov); fails for Cauchy-type laws without a mean` |
| 648 | `8512c287` | `Rule` | `Central Limit Theorem` | `for iid X_i with mean mu and variance sigma**2 in (0,inf), (S_n - n mu)/(sigma sqrt(n)) converges in distribution to N(0,1); Lindeberg-Feller gives the condition for independent non-identical summands` |
| 649 | `c28df0f3` | `Rule` | `Berry-Esseen Theorem` | `sup_x \|F_n(x) - Phi(x)\| <= C rho/(sigma**3 sqrt(n)) with rho = E\|X - mu\|**3 for iid summands; the best known constant is below 0.4748 (Shevtsova 2011, read in arXiv 1111.6554) and at least 0.40973; for non-identical independent summands the bound is C sum rho_i/(sum sigma_i**2)**(3/2)` |
| 650 | `56aa1548` | `Rule` | `Berry-Esseen For Bernoulli Sums` | `for Binomial(n,p) the Kolmogorov distance to the normal is at most 0.4748 (p**2 + q**2)/sqrt(n p q) and the lattice jump of size 1/sqrt(2 pi n p q) at the mean shows the rate n**(-1/2) cannot be improved without a continuity correction` |
| 651 | `e9612bdf` | `Rule` | `Continuity Correction` | `for integer-valued S, P(S <= k) is approximated by Phi((k + 1/2 - mu)/sigma) with error O(1/n) (Edgeworth with lattice term) instead of O(n**(-1/2)); computed example Binomial(20,0.3) <= 4 gives exact 0.2375, corrected 0.2321, uncorrected 0.1646` |
| 652 | `7c529d89` | `Rule` | `Edgeworth Expansion Lattice` | `for lattice sums P(S_n = k) = (1/(sigma sqrt(n))) phi(x) (1 + (kappa_3/(6 sigma**3 sqrt(n))) (x**3 - 3x) + O(1/n)) with x = (k - n mu)/(sigma sqrt(n)), and the cdf expansion adds the span-dependent term -(h/(sigma sqrt(n))) S_1(...) with S_1 the sawtooth function` |
| 653 | `fb532576` | `Rule` | `Local Limit Theorem: for iid integer-valued X with span 1, sup_k \|sigma sqrt(n) P(S_n = k) - phi((k - n mu)/(sigma sqrt(n)))\|` | `0 (Gnedenko); with finite third moment the error is O(n**(-1/2))` |
| 654 | `b8a681e8` | `Rule` | `Poisson Approximation Total Variation` | `for a sum W of independent indicators with sum lambda, d_TV(W, Poisson(lambda)) <= min(1, 1/lambda) sum p_i**2 (Le Cam, Barbour-Hall via Stein-Chen); and <= sum p_i**2 trivially; for dependent indicators the Chen-Stein bound is min(1,1/lambda) (b_1 + b_2) + min(1, 1.4 lambda**(-1/2)) b_3` |
| 655 | `84c9901c` | `Rule` | `Chen-Stein Method` | `with neighbourhoods B_i, b_1 = sum_i sum_(j in B_i) p_i p_j, b_2 = sum_i sum_(j in B_i, j != i) E[I_i I_j], b_3 = sum_i E\|E[I_i - p_i \| sigma(I_j : j not in B_i)]\|: d_TV(W, Poisson(lambda)) <= min(1, 1/lambda)(b_1 + b_2) + min(1, 1.4/sqrt(lambda)) b_3 (Arratia-Goldstein-Gordon)` |
| 656 | `dfaf28aa` | `Rule` | `Stein Identity For Poisson` | `W ~ Poisson(lambda) iff E[lambda f(W+1) - W f(W)] = 0 for all bounded f; the Stein factor bounds are \|Delta f\| <= min(1, 1/lambda) for test functions of total variation` |
| 657 | `54406330` | `Rule` | `Stein Method For Normal Approximation` | `E[f'(W) - W f(W)] = 0 characterises N(0,1); for sums of locally dependent variables the Wasserstein distance is bounded by sum E\|X_i\|**3 plus dependence terms (O(n**(-1/2)))` |
| 658 | `dd949903` | `Rule` | `Binomial Approximation` | `d_TV(sum of independent Bernoulli(p_i), Binomial(n, pbar)) <= (sum (p_i - pbar)**2)/(2 (n+1) pbar (1 - pbar)) (Ehm), better than Poisson when pbar is not small` |
| 659 | `9808359c` | `Rule` | `Poisson Approximation For Dependent Events` | `counts of rare patterns, triangles in G(n,p) with n**3 p**3 bounded, and matches between sequences are Poisson in the limit with error computed by Chen-Stein with local dependence neighbourhoods` |
| 660 | `50c467be` | `Rule` | `Compound Poisson Approximation` | `sums of rare clustered events (runs, clumps) are approximated by a compound Poisson law with the Chen-Stein-Barbour-Chryssaphinou method; error bounds are of order of the clump overlap probability` |
| 661 | `57126aca` | `Rule` | `Large Deviations Cramer Rate` | `P(S_n >= n a) = exp(-n I(a) + o(n)), I the Legendre transform of the cumulant function; exact lattice refinement of Bahadur-Rao with factor 1/((1 - e**(-theta)) sigma_theta sqrt(2 pi n))` |
| 662 | `4375002a` | `Rule` | `Moderate Deviations: for x_n` | `inf with x_n = o(sqrt(n)), P(S_n - n mu >= x_n sigma sqrt(n)) = exp(-x_n**2/2 (1 + o(1))) (under exponential moments), bridging CLT and Cramer regimes` |
| 663 | `85b5833f` | `Rule` | `Saddlepoint Approximation Lattice` | `P(S_n = k) = (1/sqrt(2 pi n K''(theta))) exp(n (K(theta) - theta a)) (1 + O(1/n)), theta solving K'(theta) = a = k/n; relative error uniform in the large deviation range` |
| 664 | `bb4f78e4` | `Rule` | `Lugannani-Rice Formula` | `P(S >= x) = 1 - Phi(w) + phi(w) (1/u - 1/w) (1 + O(1/n)) with w = sgn(theta) sqrt(2 (theta x - K(theta))), u = theta sqrt(K''(theta)); lattice versions replace u by (1 - e**(-theta)) sqrt(K''(theta))` |
| 665 | `adb62a14` | `Rule` | `Stirling Series` | `n! = sqrt(2 pi n)(n/e)**n (1 + 1/(12 n) + 1/(288 n**2) - 139/(51840 n**3) - ...); C(2n,n) ~ 4**n/sqrt(pi n) (1 - 1/(8 n) + 1/(128 n**2) + ...) (series checked numerically)` |
| 666 | `920b7bae` | `Rule` | `Hoeffding Combinatorial CLT` | `for a random permutation pi of n and matrix a_ij, sum_i a_(i,pi(i)) is asymptotically normal under a Lindeberg-type condition; Berry-Esseen bound of order n**(-1/2) (Bolthausen)` |
| 667 | `cdd6e1a7` | `Rule` | `CLT For Markov Chains` | `for an ergodic chain (1/sqrt(n)) sum_(t<n) (f(X_t) - pi f) converges to N(0, sigma_as**2) with sigma_as**2 = Var_pi f + 2 sum_(k>=1) Cov_pi(f(X_0), f(X_k)); for a two-state-like geometric autocorrelation lambda^k this is Var_pi f (1 + lambda)/(1 - lambda); the effective sample size is n Var_pi(f)/sigma_as**2` |
| 668 | `2d1b9e0e` | `Rule` | `Functional CLT And Donsker` | `the rescaled walk converges to Brownian motion; the Komlos-Major-Tusnady strong approximation couples iid steps having exponential moments with a Brownian path to within O(log n) almost surely` |
| 669 | `35a18212` | `Rule` | `Law Of The Iterated Logarithm` | `limsup S_n/sqrt(2 n log log n) = sigma almost surely for iid mean-zero finite-variance steps; the walk exceeds sqrt(n) infinitely often but stays below sqrt(2 n log log n)(1 + eps) eventually` |
| 670 | `4069d8b5` | `Rule` | `Extreme Value Limits For Discrete Laws` | `the maximum of n iid geometric variables has no non-degenerate limit because of lattice effects (Gumbel fluctuation plus a periodic term, see Maximum Of Geometric Variables); heavy-tailed zeta laws give a Frechet limit after scaling by n**(1/(s-1))` |
| 671 | `e875aae8` | `Rule` | `Random Sums Limit Theorems: for S_N with N geometric with mean 1/p and p` | `0, p S_N converges to an exponential law (Renyi); with Poisson N the CLT holds with variance lambda E[X**2]` |


#### P10.C02 Martingales, Stopping Times And Wald-Type Identities  (leaves 672..691, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 672 | `137906d4` | `Rule` | `Martingale Definition` | `M_n adapted integrable with E[M_(n+1) \| F_n] = M_n; sub and supermartingales with <= and >=; Doob decomposition X_n = M_n + A_n with predictable increasing A_n for submartingales` |
| 673 | `825bac6b` | `Rule` | `Optional Stopping Theorem` | `E[M_tau] = E[M_0] when tau is a stopping time and (a) tau is bounded, or (b) E tau < inf and increments are bounded, or (c) M stopped is uniformly integrable; the standard route to ruin probabilities and expected stopping times` |
| 674 | `9f4dfc6e` | `Rule` | `Martingale Convergence Theorem` | `an L1-bounded supermartingale converges almost surely; an L2-bounded martingale converges in L2; uniform integrability gives L1 convergence` |
| 675 | `2b4a3b27` | `Rule` | `Doob Upcrossing Inequality` | `the expected number of upcrossings of [a,b] by a submartingale is at most E[(M_n - a)^+]/(b - a); it implies almost sure convergence` |
| 676 | `7edb1eff` | `Rule` | `Gambler Ruin By Martingales` | `S_n and S_n**2 - n are martingales for the fair walk; optional stopping at the exit time T of (0,N) gives P(hit N) = i/N and E T = i (N - i); for p != 1/2 the martingale (q/p)**(S_n) gives (1 - r**i)/(1 - r**N)` |
| 677 | `a42efb72` | `Rule` | `Abracadabra Martingale Method` | `a gambler betting on each successive letter creates a martingale whose payoff at the stopping time gives the expected waiting time as the sum over self-overlaps of A**j (Li); HH needs 6, HHH needs 14 flips on average` |
| 678 | `3f54e44b` | `Rule` | `Wald Equation` | `E S_tau = E[tau] mu for iid steps and stopping time tau with finite mean; Wald second identity E[(S_tau - tau mu)**2] = sigma**2 E tau; used for sequential tests and random walk exit times` |
| 679 | `60c24afa` | `Rule` | `Azuma Bound For Gambler` | `a martingale with increments bounded by c reaches height eps after n steps with probability at most exp(-eps**2/(2 n c**2)); the typical position is O(c sqrt n)` |
| 680 | `f89d276d` | `Rule` | `Polya Urn Martingale` | `the red fraction is a bounded martingale and converges to a Beta limit (Urn And Population Models); the number of draws until all balls of one colour is bounded by martingale optional stopping` |
| 681 | `0fa2d5aa` | `Rule` | `Product Martingales And Exponential Tilt` | `for iid X with mgf M, e**(t S_n)/M(t)**n is a positive martingale; stopping at the exit from (-a,b) gives Wald identity and exponential bounds; for the biased walk (q/p)**S_n is the harmonic function` |
| 682 | `283d4e0e` | `Rule` | `Martingale CLT` | `martingale differences with conditional variances summing to sigma**2 in probability and a Lindeberg condition give convergence to N(0,sigma**2) (McLeish, Hall-Heyde); the error is bounded using Stein and Lindeberg replacement` |
| 683 | `190721c0` | `Rule` | `Kolmogorov Three-Series Theorem` | `sum X_n of independent variables converges a.s. iff for some truncation level c the three series sum P(\|X_n\| > c), sum E[X_n 1(\|X_n\| <= c)] and sum Var(X_n 1(\|X_n\| <= c)) all converge` |
| 684 | `cfb20e61` | `Rule` | `Kolmogorov Zero-One And Tail Events` | `events determined by the tail of an independent sequence have probability 0 or 1; convergence of sum X_n and the limsup of averages are tail events` |
| 685 | `bb23b472` | `Rule` | `Doob h-Transform` | `for a Markov chain and positive harmonic function h the chain with P_h(x,y) = P(x,y) h(y)/h(x) is conditioned to the event driving h; used for walks conditioned to stay positive and quasi-stationary distributions` |
| 686 | `d58ea989` | `Rule` | `Quasi-Stationary Distribution` | `for an absorbing chain with substochastic transient block Q the Yaglom limit of the law given survival is the normalised left Perron eigenvector of Q, with survival decaying like lambda_Q**t` |
| 687 | `f7b03541` | `Rule` | `Renewal Theorem Discrete: for iid positive integer interarrivals with mean m and span 1, u_n = P(renewal at n)` | `1/m (Erdos-Feller-Pollard); the renewal function U(n) = sum_(k<=n) u_k ~ n/m and the age and residual lifetime have limit laws proportional to the tail` |
| 688 | `4bfb2653` | `Rule` | `Renewal Reward And Elementary Renewal: the long-run average reward per unit time equals E[reward per cycle]/E[cycle length]; N_n/n` | `1/m a.s.; inspection paradox: the cycle covering a fixed time has size-biased length` |
| 689 | `bb1ccfc3` | `Rule` | `Poisson Process Discrete Embedding` | `independent Bernoulli(p) trials at times k/n with p = lambda/n converge to a rate lambda Poisson process; interarrival times are geometric and converge to exponential` |
| 690 | `685ca30f` | `Rule` | `Bernoulli Process Facts` | `successes at i.i.d. Bernoulli(p) trials; the k-th success time is negative binomial, the gaps are geometric, and the number of successes in a window is binomial; splitting and merging preserve the form` |
| 691 | `2927784f` | `Rule` | `Cycle Lemma` | `for integers x_1..x_n with each x_i <= 1 and sum k > 0 exactly k cyclic shifts have all partial sums positive; it proves the hitting time theorem P(first passage to k at time n) = (k/n) P(S_n = k) (verified in Random Walks)` |


### Part P11 — EXTENDED DISCRETE DISTRIBUTION FAMILIES  (leaves 692..723)


#### P11.C01 Zero-Modified, Truncated And Shifted Variants  (leaves 692..700, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 692 | `4533f17e` | `Rule` | `Zero-Inflated Binomial` | `P(0) = pi + (1-pi)(1-p)**n, P(k) = (1-pi) C(n,k) p**k (1-p)**(n-k) for k >= 1; mean (1-pi) n p, variance (1-pi) n p (1 - p + pi n p), pgf pi + (1-pi)(1-p+p z)**n; sampling is a Bernoulli(pi) gate followed by a binomial draw` |
| 693 | `4cd9825f` | `Rule` | `Zero-Inflated Poisson Moments` | `mean (1-pi) lambda, variance (1-pi) lambda (1 + pi lambda), index of dispersion 1 + pi lambda > 1 for pi > 0 (overdispersion), pgf pi + (1-pi) e**(lambda (z-1)); the zero probability exceeds e**(-lambda) by pi (1 - e**(-lambda)) (machine checked by direct summation)` |
| 694 | `ca694403` | `Rule` | `Zero-Inflated Negative Binomial: base NB with mean m and size r (variance m + m**2/r): mean (1-pi) m, variance (1-pi) m (1 + m/r + pi m); the Poisson and binomial cases are the limits r` | `inf and the integer-r Pascal form` |
| 695 | `e44e0ec5` | `Rule` | `Zero-Truncated Binomial` | `P(k) = C(n,k) p**k q**(n-k)/(1 - q**n), k = 1..n, q = 1-p; mean n p/(1 - q**n); arises when only nonempty groups are observed (ascertainment bias in family-size data)` |
| 696 | `f2d95e6c` | `Rule` | `Zero-Truncated Negative Binomial: P(k) = C(k+r-1,k) p**r q**k/(1 - p**r), k >= 1; mean r q/(p (1 - p**r)); the limit r` | `0 is the logarithmic series with parameter q (Fisher)` |
| 697 | `e4584432` | `Rule` | `Hurdle Poisson` | `P(0) = pi, P(k) = (1-pi) e**(-lambda) lambda**k/(k! (1 - e**(-lambda))), k >= 1; mean (1-pi) lambda/(1 - e**(-lambda)); the zero part and the positive part are separately parametrised, unlike zero inflation where zeros also come from the base law` |
| 698 | `a843caa5` | `Rule` | `Truncated Geometric On 0..N` | `P(k) = (1-q) q**k/(1 - q**(N+1)); mean q/(1-q) - (N+1) q**(N+1)/(1 - q**(N+1)) (machine checked); the maximum-entropy law on 0..N for a given mean is of this form for any q > 0 including q > 1` |
| 699 | `d69b44f6` | `Rule` | `Memoryless Truncation Of Geometric` | `if X is geometric on {0,1,...} then X given X >= j equals j + an independent copy of X in law; hence the zero-truncation of a geometric law is 1 + the same geometric` |
| 700 | `24d13eca` | `Rule` | `(a,b,1) Class Of Zero-Modified Laws` | `p_k = (a + b/k) p_(k-1) for k >= 2 with p_0 and p_1 free; the logarithmic law is a = q, b = -q (since p_k proportional to q**k/k), and zero-truncated and zero-modified versions of the (a,b,0) laws all belong to it` |


#### P11.C02 Mixed And Heavy-Tailed Families  (leaves 701..714, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 701 | `aa533b5a` | `Rule` | `Zeta Distribution Raw Moments` | `P(X=k) = k**(-s)/zeta(s), k >= 1, s > 1; E[X**m] = zeta(s-m)/zeta(s), finite exactly when s > m + 1, so the mean needs s > 2 and the variance s > 3; pgf Li_s(z)/zeta(s)` |
| 702 | `dd765637` | `Rule` | `Zeta Divisibility Independence Property` | `for a zeta(s) variable the events {p divides X} for distinct primes p are independent with probability p**(-s) (Golomb), because P(d divides X) = d**(-s) for every d; hence the prime factorisation exponents are independent geometric variables with ratio p**(-s)` |
| 703 | `8815f65f` | `Rule` | `Zeta Coprime Pair Probability` | `for independent zeta(s) variables P(gcd(X,Y) = 1) = prod_p (1 - p**(-2 s)) = 1/zeta(2 s); for the uniform law on 1..N the limit is 6/pi**2 = 0.6079` |
| 704 | `671c590d` | `Rule` | `Beta-Geometric Distribution` | `r = 1 case, P(X=k) = B(alpha+1, beta+k)/B(alpha,beta), k >= 0; mean beta/(alpha-1) for alpha > 1; models heterogeneous per-trial success probability (machine checked: sums to 1, mean beta/(alpha-1))` |
| 705 | `fc9482ab` | `Rule` | `Beta-Binomial Intraclass Correlation Form` | `with rho = 1/(alpha+beta+1) and p = alpha/(alpha+beta) the variance is n p (1-p) (1 + (n-1) rho) = n p (1-p)(alpha+beta+n)/(alpha+beta+1); rho is the correlation between any two trials of the exchangeable Bernoulli sequence` |
| 706 | `eb8ca784` | `Rule` | `Dirichlet-Multinomial Covariance: with A = sum alpha_i and p_i = alpha_i/A, Var(X_i) = n p_i (1-p_i)(n+A)/(1+A) and Cov(X_i,X_j) = -n p_i p_j (n+A)/(1+A); the factor (n+A)/(1+A) exceeds 1 and tends to 1 as A` | `inf (multinomial limit)` |
| 707 | `d51bc663` | `Rule` | `Polya Urn Sequence Probability` | `drawing with replacement of one extra ball of the drawn colour from an urn with a red and b black, a specific sequence with k reds in n draws has probability a**(k rising) b**((n-k) rising)/(a+b)**(n rising), the same for every ordering (exchangeability), and the red fraction converges to Beta(a,b) (de Finetti)` |
| 708 | `4ef8f7b9` | `Rule` | `Logarithmic-Poisson Compound Identity` | `a Poisson number with mean -r log(1-theta) of independent log-series(theta) summands is NB(r, 1-theta); in pgf terms exp(-r log(1-theta) (log(1-theta z)/log(1-theta) - 1)) = ((1-theta)/(1-theta z))**r (Fisher, Williams)` |
| 709 | `8648cdd2` | `Rule` | `Logarithmic Series Geometric Mixture Sampler` | `if U is uniform on (0,1), Q = 1 - (1-theta)**U and X is geometric on {1,2,...} with P(X=k) = Q**(k-1)(1-Q) then X is logarithmic with parameter theta (machine checked numerically for k = 1,2,3)` |
| 710 | `b239f1f5` | `Rule` | `Generalized Poisson Distribution (Consul)` | `P(k) = theta (theta + lambda k)**(k-1) e**(-theta - lambda k)/k!, 0 <= lambda < 1; mean theta/(1-lambda), variance theta/(1-lambda)**3 (machine checked); lambda = 0 is Poisson and the Borel family is a limiting case` |
| 711 | `ecae53e3` | `Rule` | `Discrete Weibull Type I` | `P(X >= k) = q**(k**beta), k >= 0, 0 < q < 1, beta > 0; hazard 1 - q**((k+1)**beta - k**beta); beta = 1 is geometric; inversion X = floor((log U/log q)**(1/beta)) for U uniform on (0,1)` |
| 712 | `76a9fcba` | `Rule` | `Discrete Laplace Distribution` | `P(k) = (1-a)/(1+a) a**abs(k), k in Z, 0 < a < 1; mean 0, variance 2 a/(1-a)**2; equals the difference of two independent geometric variables with ratio a, and with a = e**(-epsilon) it is the noise of the epsilon-differentially-private geometric mechanism for integer counts` |
| 713 | `02e7cc1a` | `Rule` | `Noncentral Hypergeometric (Fisher)` | `P(X=x) proportional to C(K,x) C(N-K,n-x) omega**x with odds ratio omega, the conditional law of the first of two independent binomials given their sum; omega = 1 recovers the central hypergeometric law` |
| 714 | `aa6a6de4` | `Rule` | `Multivariate Hypergeometric Covariance` | `for n draws without replacement from N items with K_i of type i, Cov(X_i,X_j) = -n (K_i/N)(K_j/N)(N-n)/(N-1) and Var(X_i) = n (K_i/N)(1 - K_i/N)(N-n)/(N-1); the finite population factor (N-n)/(N-1) applies to every covariance` |


#### P11.C03 Extremes And Order Statistics Of Discrete Variables  (leaves 715..718, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 715 | `28bc5f96` | `Rule` | `Minimum Of Independent Geometric Variables` | `the minimum of independent geometric variables on {1,2,...} with ratios q_i is geometric with ratio prod q_i, since P(min > k) = prod q_i**k; the identity fails for the maximum` |
| 716 | `9dd89496` | `Rule` | `Expected Maximum Of Geometric Variables` | `n iid geometric variables on {1,2,...} with ratio q have E[max] = sum_(j=1..n) (-1)**(j+1) C(n,j)/(1 - q**j) (machine checked against the tail sum), approximately log(n)/log(1/q) + 1/2 + gamma/log(1/q) up to a bounded oscillating term` |
| 717 | `ae244824` | `Rule` | `Discrete Order Statistic Law` | `for iid variables with cdf F the k-th smallest of n has P(X_(k) <= x) = sum_(j=k..n) C(n,j) F(x)**j (1-F(x))**(n-j), a binomial tail, and its pmf follows by differencing; ties make the pmf differ from the continuous beta formula` |
| 718 | `da897e88` | `Rule` | `Maximum Of Uniform Discrete Variables` | `for n iid uniform on {1..m} P(max <= x) = (x/m)**n and E[max] = m - sum_(x=1..m-1) (x/m)**n, tending to m - m/(n+1) for large m` |


#### P11.C04 Sampling Methods For The Extended Families  (leaves 719..723, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 719 | `a70a97fb` | `Rule` | `Sampling Zero-Modified Laws` | `draw the Bernoulli gate first, then the base law only when needed; for truncated laws use inversion from the truncated cdf (renormalise by 1 - P0) rather than rejection when P0 is close to 1` |
| 720 | `27f3983f` | `Rule` | `Sampling Skellam And Discrete Laplace` | `Skellam is the difference of two independent Poisson draws, discrete Laplace the difference of two independent geometric draws, both exact; cost is two base-law draws` |
| 721 | `1b119683` | `Rule` | `Sampling Compound And Mixture Laws` | `draw the mixing parameter (gamma, beta, Dirichlet) then the conditional law; Beta-Binomial and Dirichlet-Multinomial need one beta or Dirichlet draw and one binomial or multinomial draw, which avoids tabulating the pmf` |
| 722 | `f8bcc91e` | `Rule` | `Sampling Polya Urn Sequences Exactly` | `simulate the urn directly in O(n) or draw the Beta(a,b) limit fraction and then iid Bernoulli (exact by de Finetti for the exchangeable infinite sequence, exact for finite n with the Beta-Binomial draw)` |
| 723 | `4245b239` | `Rule` | `Sampling Truncated And Bounded Laws` | `for a pmf bounded by a constant M on 0..N use rejection with acceptance rate 1/(M (N+1)); prefer alias tables when the support is below 10**6 and the draw count is large` |


### Part P12 — EXTENDED OCCUPANCY, URN, COUPON AND BIRTHDAY RESULTS  (leaves 724..753)


#### P12.C01 Occupancy Distribution Formulas  (leaves 724..731, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 724 | `944d9794` | `Rule` | `Probability Of No Empty Bin` | `m balls into n bins uniformly at random fill every bin with probability n! S(m,n)/n**m = sum_(j=0..n) (-1)**j C(n,j) (1 - j/n)**m, with S the Stirling number of the second kind (see combinatorics for S(m,n))` |
| 725 | `00e56bad` | `Rule` | `Occupancy Of Exactly k Empty Bins` | `P(exactly k bins empty) = C(n,k) sum_(j=0..n-k) (-1)**j C(n-k,j) (1 - (k+j)/n)**m; the number of empty bins has mean n (1-1/n)**m and variance n (1-1/n)**m + n (n-1)(1-2/n)**m - n**2 (1-1/n)**(2 m)` |
| 726 | `c74c96a3` | `Rule` | `Expected Number Of Occupied Bins` | `n (1 - (1-1/n)**m), the same as the expected number of distinct values in m uniform draws from n values; for m = n it is n (1 - (1-1/n)**n), approaching n (1 - 1/e) = 0.6321 n` |
| 727 | `7c4aada8` | `Rule` | `Occupancy Poisson Limit Regimes` | `for m = n log n + c n the number of empty bins converges to Poisson(e**(-c)); for m = alpha n the number of empty bins is asymptotically normal with mean n e**(-alpha); for m = o(sqrt n) there are no collisions with high probability` |
| 728 | `b3bd6412` | `Rule` | `Maximum Load Single Choice` | `for m = n balls the maximum load is (1 + o(1)) ln n/ln ln n with high probability (Gonnet gives the expectation Gamma**(-1)(n) - 3/2 + o(1)); for m >> n log n it is m/n + sqrt(2 (m/n) ln n) (1 + o(1))` |
| 729 | `48621f2d` | `Rule` | `Power Of Two Choices` | `placing each of n balls in the less loaded of two random bins gives maximum load ln ln n/ln 2 + O(1) with high probability (Azar-Broder-Karlin-Upfal); d choices give ln ln n/ln d + O(1); the heavily loaded case m >> n keeps the gap m-independent (Berenbrink-Czumaj-Steger-Vocking)` |
| 730 | `256c2886` | `Rule` | `Always-Go-Left Choice` | `with d choices from d groups and ties broken to the left (Voecking) the maximum load is ln ln n/(d ln phi_d) + O(1) where phi_d is the growth rate of the d-step Fibonacci recurrence, below ln ln n/ln d` |
| 731 | `c0fb0d88` | `Rule` | `Multiple-Choice Hashing Load Threshold` | `cuckoo hashing with two choices and one item per bucket is feasible when the load factor is below 1/2, with d >= 3 choices the thresholds are 0.9179 (d=3) and 0.9768 (d=4), and 2 items per bucket with two choices 0.8970` |


#### P12.C02 Coupon Collector Variants And Exact Values  (leaves 732..739, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 732 | `d676ab5f` | `Rule` | `Coupon Collector Exact Distribution` | `for n equally likely types P(T <= m) = sum_(j=0..n) (-1)**j C(n,j) (1 - j/n)**m = n! S(m,n)/n**m; the variance is n**2 sum_(k=1..n) 1/k**2 - n H_n` |
| 733 | `819c8e4b` | `Rule` | `Coupon Collector Gumbel Limit: P(T <= n ln n + c n)` | `exp(-e**(-c)) as n -> inf (Erdos-Renyi), so the fluctuation of T around n ln n is n times a standard Gumbel variable with mean gamma` |
| 734 | `56e9a489` | `Rule` | `Double Coupon Collector` | `expected time to see every one of n equally likely types at least twice is n (ln n + ln ln n + gamma + o(1)) (Erdos-Renyi, Newman-Shepp); the exact Poissonised form is the integral over t >= 0 of 1 - (1 - e**(-t)(1+t))**n, expanded exactly in the table below` |
| 735 | `f4f8cfb1` | `Rule` | `Collecting m Copies Of Each Coupon` | `expected time n (ln n + (m-1) ln ln n + C_m + o(1)) with C_m = gamma - ln((m-1)!) (Newman-Shepp); the first-order term n ln n is unchanged by m` |
| 736 | `2718f6d6` | `Rule` | `Coupon Collector With Unequal Probabilities` | `E[T] = integral_0^inf (1 - prod_i (1 - e**(-p_i t))) dt = sum_(nonempty S) (-1)**(abs(S)+1)/sum_(i in S) p_i (Flajolet-Gardy-Thimonier); equal probabilities minimise E[T]` |
| 737 | `e4310bec` | `Rule` | `Coupon Collector Zipf Probabilities` | `for p_i proportional to 1/i the expected completion time is of order n (ln n)**2 (and for p_i proportional to i**(-s) with s > 1 of order n**s); rare coupons dominate` |
| 738 | `675ddcb6` | `Rule` | `Coupon Collector Batch Version` | `drawing a uniform set of s distinct types per step needs about (n/s) ln n steps; exactly E[T] = sum_(j=1..n) (-1)**(j+1) C(n,j)/(1 - C(n-j,s)/C(n,s)) since j given types are all absent from one step with probability C(n-j,s)/C(n,s)` |
| 739 | `9984a8e4` | `Rule` | `Good-Turing Missing Mass Estimate` | `the probability of types unseen in m draws is estimated by N_1/m with N_1 the number of types seen exactly once; its expectation is the exact expected probability mass of types seen once among m+1 draws minus nothing, so the estimator is nearly unbiased (bias at most the mass seen once at m+1 draws)` |


#### P12.C03 Birthday And Collision Variants  (leaves 740..746, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 740 | `22e5a6e3` | `Rule` | `Birthday Problem Exact And Approximate` | `P(no collision among n of d) = prod_(k=0..n-1)(1 - k/d) and the smallest n with collision probability at least 1/2 is about 1.1774 sqrt d (d = 365 gives 23); expected number of colliding pairs is C(n,2)/d` |
| 741 | `adaafb2a` | `Rule` | `Birthday Expected First Collision` | `the number of draws until the first repeat has E = sum_(n>=0) prod_(k<n)(1-k/d) = sqrt(pi d/2) + 2/3 + O(1/sqrt d) (Ramanujan Q-function); for d = 365 the exact value is 24.617` |
| 742 | `e5169fe8` | `Rule` | `Birthday Problem k-Fold Coincidence` | `the smallest n for which some value is hit k times with probability 1/2 is about (k! d**(k-1) ln 2)**(1/k); k = 3 gives 88 for d = 365 (machine value in the exact tables above)` |
| 743 | `ca62d23b` | `Rule` | `Birthday Problem Two Groups` | `for independent groups of sizes m and n drawn uniformly from d values the probability of a shared value is 1 - prod over group-A distinct values of (1-1/d)**n-type terms, approximately 1 - exp(-m n/d) when m n << d**2; sqrt d draws each give probability about 1 - 1/e` |
| 744 | `3c695b36` | `Rule` | `Birthday Uniform Minimises Collision` | `among all laws on d values the uniform law has the smallest collision probability (sum p_i**2 >= 1/d by Cauchy-Schwarz, and the probability of at least one coincidence among n draws is Schur-concave in the vector p reversed), so uniform is the best case for avoiding collisions` |
| 745 | `0044dec9` | `Rule` | `Birthday Paradox For Hash Functions` | `a b-bit hash gives a collision among n items with probability about n**2/2**(b+1) for n << 2**(b/2); 50 percent at n = 1.177 * 2**(b/2); the cost of a generic collision attack is 2**(b/2)` |
| 746 | `77b0dadc` | `Rule` | `Matching Problems Beyond Rencontres` | `the number of fixed points of a uniform permutation has factorial moments all equal to 1 (E[X(X-1)...(X-k+1)] = 1 for k <= n), so it converges to Poisson(1) in total variation with error at most 2**n/n! (see Random Permutation And Selection Problems for the exact table)` |


#### P12.C04 Urn Models And Their Exact Laws  (leaves 747..753, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 747 | `303b688d` | `Rule` | `Ehrenfest Urn Exact Transition Law: with d balls the number in urn A moves j` | `j-1 with probability j/d and j -> j+1 with probability (d-j)/d; the stationary law is Binomial(d,1/2), the eigenvalues are 1 - 2 i/d with multiplicity 1 each, and the mean decays as (1 - 2/d)**t` |
| 748 | `f47c5290` | `Rule` | `Bernoulli-Laplace Diffusion Model` | `two urns of n balls each (n red, n white overall) swap one random ball per step; the number of red balls in the first urn has stationary law hypergeometric C(n,j)**2/C(2n,n) (reversible birth-death chain with rates ((n-j)/n)**2 up and (j/n)**2 down)` |
| 749 | `33ac6727` | `Rule` | `Hypergeometric Draws Without Versus With Replacement` | `the total variation distance between n ordered draws without replacement from N items and with replacement is at most n(n-1)/(2N) (the birthday union bound for a repeated index)` |
| 750 | `78bdb901` | `Rule` | `Sampling Without Replacement Exchangeability` | `the sequence of draws is exchangeable, each position has the same marginal, and Cov(X_i, X_j) = -sigma**2/(N-1) for population variance sigma**2; the sample mean variance is (sigma**2/n)(N-n)/(N-1)` |
| 751 | `5b77ec1f` | `Rule` | `Random Allocation Of Indistinguishable Balls` | `Bose-Einstein statistics place m balls in n bins with all C(m+n-1, n-1) arrangements equally likely; the occupancy of a bin is geometric-like with P(load = j) = C(m-j+n-2, n-2)/C(m+n-1,n-1)` |
| 752 | `47faa6b9` | `Rule` | `Maxwell-Boltzmann Versus Bose-Einstein Versus Fermi-Dirac` | `distinguishable balls give n**m equally likely allocations, indistinguishable balls C(m+n-1,m), and at most one ball per bin C(n,m); the birthday collision probability under Bose-Einstein for m = 2 is 2/(n+1) instead of 1/n` |
| 753 | `08258eb3` | `Rule` | `Polya Urn Predictive Probability` | `after observing k reds in n draws from an urn starting with a red and b black balls, the next ball is red with probability (a+k)/(a+b+n); under Dirichlet(alpha) the next category i has probability (alpha_i + n_i)/(sum alpha + n) (the Chinese restaurant predictive rule is the alpha-theta limit)` |


### Part P13 — EXTENDED CONCENTRATION AND ANTI-CONCENTRATION RESULTS  (leaves 754..788)


#### P13.C01 Refined Sub-Gaussian And Bernstein-Type Statements  (leaves 754..761, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 754 | `360ed970` | `Rule` | `Bennett Function Lower Bound` | `with h(u) = (1+u) ln(1+u) - u one has h(u) >= u**2/(2 (1 + u/3)) for u >= 0 (machine checked at u = 0.1, 1, 5, 50), which turns Bennett into Bernstein: P(S >= t) <= exp(-t**2/(2 (v + b t/3)))` |
| 755 | `3ee4b389` | `Rule` | `Bennett Inequality Statement` | `for independent X_i <= b with mean 0 and total variance v, P(sum X_i >= t) <= exp(-(v/b**2) h(b t/v)); the Poisson regime is visible since h(u) ~ u ln u for large u, giving tails like (e v/(b t))**(t/b)` |
| 756 | `3c5c983b` | `Rule` | `Sub-Exponential Tail Regimes` | `Bernstein bounds exhibit a Gaussian regime exp(-t**2/(4 v)) for t <= v/c and an exponential regime exp(-t/(4 c)) beyond; chi-square variables with k degrees of freedom have v = 4 k, c = 4 (Laurent-Massart gives the sharper P(X - k >= 2 sqrt(k x) + 2 x) <= e**(-x))` |
| 757 | `71ffc686` | `Rule` | `Empirical Bernstein Inequality (Maurer-Pontil)` | `for iid X_i in [0,1] with sample variance V_n, with probability at least 1 - delta, E X - mean <= sqrt(2 V_n ln(2/delta)/n) + 7 ln(2/delta)/(3 (n-1)), replacing the unknown variance by its empirical estimate` |
| 758 | `3b690f11` | `Rule` | `Hoeffding Lemma Constant` | `a bounded random variable with range [a,b] and mean 0 has E e**(s X) <= e**(s**2 (b-a)**2/8), the constant 1/8 being attained by the symmetric two-point law on {a,b} with a = -b` |
| 759 | `222c91b4` | `Rule` | `Sub-Gaussian Binomial Optimal Proxy` | `Bernoulli(p) is sub-Gaussian with optimal variance proxy (1-2p)/(2 ln((1-p)/p)) for p != 1/2 and 1/4 at p = 1/2; tails of Bin(n,p) near p small are therefore better than Hoeffding by a factor of order 1/(4 p) in the exponent for small p (Kearns-Saul; Bernstein/Chernoff regime)` |
| 760 | `518a5dd3` | `Rule` | `Chernoff Bound Multiplicative Forms` | `for S a sum of independent Bernoulli variables with mean mu, P(S >= (1+d) mu) <= exp(-d**2 mu/(2+d)) for d > 0 and P(S <= (1-d) mu) <= exp(-d**2 mu/2) for 0 < d < 1, and P(S >= R) <= 2**(-R) for R >= 6 mu` |
| 761 | `3a35dacf` | `Rule` | `Chernoff Poisson Upper Tail Closed Form` | `P(Poisson(lambda) >= k) <= e**(-lambda) (e lambda/k)**k for k > lambda, and P(Poisson(lambda) <= k) <= e**(-lambda) (e lambda/k)**k for k < lambda; the same exponent as Bennett with v = b = 1` |


#### P13.C02 Anti-Concentration Results  (leaves 762..769, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 762 | `479a6bf6` | `Rule` | `Littlewood-Offord Erdos Bound` | `for nonzero reals with abs(a_i) >= 1 and independent signs, every open interval of length 2 contains sum a_i epsilon_i with probability at most C(n, floor(n/2))/2**n ~ sqrt(2/(pi n)), attained for a_i = 1` |
| 763 | `a1e7972a` | `Rule` | `Kolmogorov-Rogozin Inequality` | `for independent X_i with concentration function Q(X;L) = sup_x P(x <= X <= x + L), Q(S_n; L) <= C L/sqrt(sum_i (1 - Q(X_i; L_i)) L_i**2) for L >= max L_i; sums of many spread-out terms are spread out` |
| 764 | `47e55c22` | `Rule` | `Berry-Esseen Constants` | `sup_x abs(P(S_n/(sigma sqrt n) <= x) - Phi(x)) <= C rho/(sigma**3 sqrt n) with C <= 0.4748 for iid (Shevtsova) and C <= 0.56 for non-identically distributed summands; the lower bound on the best constant is 0.4097 (Esseen)` |
| 765 | `0a0224fa` | `Rule` | `Khintchine Inequality Optimal Constants` | `for Rademacher sums E abs(sum a_i epsilon_i) >= (1/sqrt 2) (sum a_i**2)**(1/2) with the constant 1/sqrt 2 sharp (Szarek), and E abs(...)**p <= (sum a_i**2)**(p/2) E abs(g)**p for p >= 2 with g standard normal (Haagerup)` |
| 766 | `1fb34aa9` | `Rule` | `Paley-Zygmund Variants` | `P(X > theta E X) >= (1-theta)**2 (E X)**2/E[X**2] for 0 <= theta <= 1, the Chung-Erdos form P(union A_i) >= (sum P(A_i))**2/sum_(i,j) P(A_i and A_j), and the Kochen-Stone liminf form for infinitely occurring events` |
| 767 | `3bd97f2d` | `Rule` | `Second Moment Method For Subgraph Counts: for a nonnegative count X with E X` | `inf, P(X > 0) >= (E X)**2/E[X**2] = 1/(1 + Var X/(E X)**2), so X > 0 with high probability when Var X = o((E X)**2); applied to threshold results of random graphs` |
| 768 | `78592df0` | `Rule` | `Bretagnolle-Huber Two-Point Bound` | `for distributions P, Q, the sum of the two error probabilities of any test is at least (1/2) exp(-D(P \|\| Q)), giving minimax lower bounds that are not weaker than Pinsker for small distances` |
| 769 | `b9dd5741` | `Rule` | `Le Cam Two-Point Lower Bound` | `the minimax risk over two hypotheses theta_0, theta_1 with loss separation delta is at least (delta/2)(1 - TV(P_0,P_1)); with n iid samples TV is bounded by sqrt(n D/2) (Pinsker)` |


#### P13.C03 Sampling Without Replacement And Empirical Processes  (leaves 770..774, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 770 | `b18353ce` | `Rule` | `Serfling Inequality` | `for a sample of size n without replacement from N values in [a,b] the mean deviates by t with probability at most exp(-2 n t**2/((1 - (n-1)/N)(b-a)**2)), a Hoeffding bound with the finite population correction in the exponent` |
| 771 | `65191252` | `Rule` | `Hoeffding Reduction For Sampling Without Replacement` | `any convex function of the sum of a without-replacement sample is bounded in expectation by the same function of the with-replacement sum, so all Chernoff and Hoeffding bounds for independent draws also hold for hypergeometric variables` |
| 772 | `ab06befb` | `Rule` | `Hypergeometric Chvatal Bound` | `for H hypergeometric with n draws and success fraction p = K/N, P(H >= (p + t) n) <= exp(-n D(p + t \|\| p)) <= exp(-2 t**2 n)` |
| 773 | `67201ffb` | `Rule` | `Dvoretzky-Kiefer-Wolfowitz Inequality` | `for the empirical cdf F_n of n iid samples P(sup_x abs(F_n(x) - F(x)) > epsilon) <= 2 exp(-2 n epsilon**2) with the sharp constant 2 (Massart); for lattice laws the bound is conservative` |
| 774 | `9845fed3` | `Rule` | `Kolmogorov Distribution Limit` | `sqrt n sup abs(F_n - F) converges to the Kolmogorov law with P(K <= x) = 1 - 2 sum_(k>=1) (-1)**(k-1) e**(-2 k**2 x**2) for continuous F; discrete F makes the statistic stochastically smaller than this law` |


#### P13.C04 Correlation Inequalities And Dependence  (leaves 775..782, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 775 | `06786d74` | `Rule` | `Harris-FKG Inequality` | `for product measure on {0,1}**n and increasing events A, B, P(A and B) >= P(A) P(B); decreasing events likewise, and one increasing with one decreasing event are negatively correlated` |
| 776 | `46618e79` | `Rule` | `Holley Inequality` | `if mu_1 and mu_2 are distributions on {0,1}**n with mu_2(x or y) mu_1(x and y) >= mu_2(x) mu_1(y) for all x, y then mu_1 is stochastically dominated by mu_2; the lattice condition proves FKG for the Ising model` |
| 777 | `33d51855` | `Rule` | `van den Berg-Kesten Inequality` | `for events A, B on a product space, the probability that A and B occur disjointly (witnessed on disjoint coordinate sets, A box B) is at most P(A) P(B) (proved for all events by Reimer)` |
| 778 | `5fc25a5c` | `Rule` | `Negative Association And Negative Dependence` | `multinomial counts, hypergeometric indicators, and permutation-sampling indicators are negatively associated, so Chernoff-Hoeffding upper tails for sums of nondecreasing functions of disjoint subsets hold as for independent variables (Dubhashi-Ranjan)` |
| 779 | `3c49e071` | `Rule` | `Suen Inequality` | `for indicators with dependency graph G, P(no event) <= exp(-mu + Delta e**(2 delta)) with Delta the sum over unordered adjacent pairs of P(A_i and A_j) and delta the maximum over i of the sum over neighbours j of P(A_j); a Janson-type bound that tolerates dependence graphs` |
| 780 | `80248d16` | `Rule` | `Janson Lower Tail Statement` | `for X sum of indicators of increasing events with mean mu and Delta = sum over dependent ordered pairs (i != j) P(A_i and A_j), P(X <= (1-t) mu) <= exp(-t**2 mu**2/(2 (mu + Delta))); the probability of X = 0 is at most exp(-mu + Delta/2)` |
| 781 | `10b16ea0` | `Rule` | `Lovasz Local Lemma Algorithmic Form` | `the Moser-Tardos resampling algorithm finds a point avoiding all bad events whenever the asymmetric LLL condition holds with weights x_i, with expected number of resamplings of event i at most x_i/(1 - x_i)` |
| 782 | `9b2d12df` | `Rule` | `Shearer Bound` | `the optimal condition for the lopsided/dependency-graph LLL is that the independence polynomial of the dependency graph at -p is positive on every induced subgraph; for degree d and p <= 1/(e (d+1)) it is implied, and p <= (d-1)**(d-1)/d**d is the exact threshold for trees` |


#### P13.C05 Martingale Concentration Details  (leaves 783..788, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 783 | `2bd20b1b` | `Rule` | `Doob Maximal Inequality For Submartingales` | `for a nonnegative submartingale P(max_(k<=n) X_k >= t) <= E[X_n; max >= t]/t <= E X_n/t, and in L**p form E[max_k X_k**p] <= (p/(p-1))**p E[X_n**p] for p > 1` |
| 784 | `a2e46e11` | `Rule` | `Azuma-Hoeffding With Predictable Ranges` | `for a martingale with differences bounded by c_k, P(M_n - M_0 >= t) <= exp(-t**2/(2 sum c_k**2)); with one-sided differences in [A_k, A_k + c_k] (A_k predictable) the bound is exp(-2 t**2/sum c_k**2)` |
| 785 | `5933f5de` | `Rule` | `Doob Martingale Edge And Vertex Exposure` | `exposing the edges (or vertices) of G(n,p) one by one gives a martingale for a graph parameter; the chromatic number has vertex-exposure differences at most 1 (Shamir-Spencer), so it is concentrated in about sqrt n values` |
| 786 | `cba0e666` | `Rule` | `Bounded Differences Application To Occupancy` | `the number of empty bins as a function of m ball positions has Lipschitz constant 1, so McDiarmid gives P(abs(Z - E Z) >= t) <= 2 exp(-2 t**2/m)` |
| 787 | `37683ec1` | `Rule` | `Lipschitz Concentration On The Permutation Group` | `for f on S_n with abs(f(sigma) - f(sigma tau)) <= 1 for every transposition tau, the martingale exposing sigma(1), sigma(2), ... has differences at most 2, so P(f - E f >= t) <= exp(-t**2/(8 n)) by Azuma (the sharper Maurey constant is not claimed)` |
| 788 | `f43635a8` | `Rule` | `Talagrand Inequality For Certifiable Functions` | `if f is c-Lipschitz and (r)-certifiable with certificate size r f(x) then for the median M, P(f <= M - t) <= 2 exp(-t**2/(4 c**2 r M)) and P(f >= M + t) <= 2 exp(-t**2/(4 c**2 r (M + t))); this gives sqrt(n) concentration for the longest increasing subsequence` |


### Part P14 — EXTENDED MARKOV CHAIN, MIXING AND RANDOM WALK RESULTS  (leaves 789..838)


#### P14.C01 Named Chains With Exact Stationary Distributions  (leaves 789..799, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 789 | `b8b48e50` | `Rule` | `Random Walk On Graph Stationary Law` | `the simple random walk on a connected graph has pi(v) = deg(v)/(2 m), is reversible, and is unique; the expected return time to v is 2 m/deg(v) (Kac)` |
| 790 | `f845f8d3` | `Rule` | `Knight Walk On The Chessboard` | `the knight graph on 8 by 8 has 168 edges (2 m = 336), pi(v) = deg(v)/336, corner degree 2 so the expected return time to a corner is 168 (machine checked edge count)` |
| 791 | `5fc4b209` | `Rule` | `King Walk On The Chessboard` | `the king graph on 8 by 8 has 210 edges (2 m = 420), corner degree 3 and the expected return time to a corner is 140 (machine checked edge count)` |
| 792 | `d11be367` | `Rule` | `Rook Walk And Regular Graphs` | `the rook graph on 8 by 8 is regular of degree 14 so the stationary law is uniform and every expected return time is 64; the bishop graph on 8 by 8 has two components (one per square colour)` |
| 793 | `a34cea7a` | `Rule` | `Reflecting Walk On A Path` | `SRW on {0..N} with reflection (hold at ends with probability 1/2) has uniform stationary law, whereas the graph walk on the path P_(N+1) has pi(i) = 1/N for 0 < i < N and 1/(2N) at the endpoints` |
| 794 | `d51d77c5` | `Rule` | `Ehrenfest Chain Eigenstructure` | `eigenvalues 1 - 2 j/d (j = 0..d) with Krawtchouk polynomial eigenvectors, stationary Binomial(d,1/2); the lazy version has eigenvalues 1 - j/d and relaxation time d` |
| 795 | `47644986` | `Rule` | `Moran Process Neutral Fixation` | `for the neutral Moran process on N individuals the number of copies of a type is a martingale, so a type with i copies fixes with probability i/N (optional stopping at absorption)` |
| 796 | `5e553f85` | `Rule` | `Wright-Fisher Neutral Fixation` | `with population size N and neutral alleles the allele count is a martingale, so the fixation probability from i copies is i/N and the expected heterozygosity decays by the factor 1 - 1/N per generation` |
| 797 | `2d24351c` | `Rule` | `Discrete-Time M/M/1/K Queue` | `the embedded chain on {0..K} with up probability a and down probability b (a + b <= 1) has truncated geometric stationary law pi(i) proportional to (a/b)**i; blocking probability pi(K) = (1 - r) r**K/(1 - r**(K+1)) with r = a/b` |
| 798 | `ac5be751` | `Rule` | `Two-State Chain Closed Forms` | `P = [[1-a, a],[b, 1-b]] has eigenvalues 1 and 1 - a - b, stationary law (b, a)/(a+b), and P**n(0,0) = b/(a+b) + a (1-a-b)**n/(a+b); total variation from stationarity decays exactly as max(a,b)/(a+b) abs(1-a-b)**n` |
| 799 | `f222727b` | `Rule` | `Top-To-Random Shuffle Strong Stationary Time` | `the time for the original bottom card to reach the top plus one more step is a strong stationary time with expectation n H_(n-1) + 1; the mixing time is n ln n (1 + o(1)) with cutoff` |


#### P14.C02 Hitting And Commute Times On Standard Graphs  (leaves 800..810, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 800 | `e1dba8ba` | `Rule` | `Hitting Times On The Cycle` | `SRW on the n-cycle has E_0 T_k = k (n - k); the commute time between antipodal vertices is n**2/2 and the cover time is n (n - 1)/2` |
| 801 | `9a56a073` | `Rule` | `Hitting Times On The Path` | `SRW on the path 0..n started at 0 with reflection at 0 has E_0 T_n = n**2 and the commute time between the endpoints is 2 n**2; started in the middle E_(n/2) T_(0 or n) = (n/2)**2` |
| 802 | `316a9559` | `Rule` | `Hitting Times On The Complete Graph` | `on K_n every hitting time between distinct vertices is n - 1 (geometric), the commute time is 2 (n - 1), and the cover time is (n - 1) H_(n-1), a coupon collector` |
| 803 | `1262ce8c` | `Rule` | `Hypercube Antipodal Hitting Time Formula` | `for SRW on the d-cube E_(0) T_(1...1) = 2**(d-1) sum_(i=0..d-1) 1/C(d-1,i) (machine checked against the lumped chain for d = 1..7, e.g. 1, 4, 10, 64/3, 128/3), asymptotically 2**d (1 + 1/d + O(1/d**2))` |
| 804 | `180e3ca6` | `Rule` | `Star Graph Hitting Times` | `on the star with n leaves, E_leaf T_centre = 1, E_centre T_leaf = 2 n - 1, so the commute time is 2 n (matching 2 m R_eff = 2 n)` |
| 805 | `fa43a496` | `Rule` | `Lollipop Extremal Hitting Time` | `the maximum expected hitting time over graphs with n vertices is attained by the lollipop (clique of about 2n/3 vertices attached to a path of about n/3) and equals (4/27) n**3 (1 + o(1)) (Brightwell-Winkler)` |
| 806 | `bafe79ad` | `Rule` | `Aleliunas Cover Time Bound` | `the cover time of any connected graph with m edges and n vertices is at most 2 m (n - 1) (spanning-tree traversal argument via commute times), hence O(n**3), and Feige proved a lower bound (1 - o(1)) n ln n for every graph` |
| 807 | `692eaca0` | `Rule` | `Cover Time Of The Two-Dimensional Torus` | `the cover time of the n-vertex discrete torus Z_k**2 (n = k**2) is (4/pi) n (ln n)**2 (1 + o(1)) (Dembo-Peres-Rosen-Zeitouni)` |
| 808 | `6dffa82a` | `Rule` | `Cover Time Of Random Regular Graphs And Trees` | `random regular graphs have cover time (1 + o(1)) n ln n (Cooper-Frieze), and the complete binary tree on n vertices has cover time of order n (ln n)**2 (Aldous)` |
| 809 | `858a8c9e` | `Rule` | `Return And Hitting Time Identities` | `E_pi T_x = Z_(xx)/pi(x) (fundamental matrix), E_x T_y = (Z_(yy) - Z_(xy))/pi(y), and the random target lemma says sum_y pi(y) E_x T_y does not depend on x (Kemeny constant)` |
| 810 | `1a545a27` | `Rule` | `Kemeny Constant Value` | `K = sum_(i>=2) 1/(1 - lambda_i) over the nonunit eigenvalues of an ergodic chain (independent of the start by the random target lemma); for the SRW on K_n the eigenvalue -1/(n-1) has multiplicity n-1, so K = (n-1)**2/n` |


#### P14.C03 Mixing, Spectral And Cutoff Facts  (leaves 811..820, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 811 | `53f033f4` | `Rule` | `Relaxation Time Mixing Bounds` | `for a reversible chain with relaxation time t_rel = 1/gamma_star, (t_rel - 1) ln(1/(2 eps)) <= t_mix(eps) <= t_rel ln(1/(eps pi_min)); the lower bound is attained by two-state chains` |
| 812 | `e29929b9` | `Rule` | `Spectral Gap Of Standard Graph Walks` | `lazy SRW gaps are 1/d on the d-cube, (1 - cos(2 pi/n))/2 ~ pi**2/n**2 on the n-cycle; for the non-lazy SRW on K_n the second eigenvalue is -1/(n-1) so 1 - lambda_2 = 1 + 1/(n-1)` |
| 813 | `761fa868` | `Rule` | `Eigenvalues Of Simple Walks On Basic Graphs` | `cycle C_n: cos(2 pi j/n), j = 0..n-1; path on n vertices (nonlazy): cos(pi j/(n-1)), j = 0..n-1; complete graph K_n: 1 and -1/(n-1) (multiplicity n-1); complete bipartite K_(a,b): 1, -1 and 0 (multiplicity a+b-2); d-cube: 1 - 2 j/d with multiplicity C(d,j)` |
| 814 | `b42d665d` | `Rule` | `Cutoff Phenomenon Definition And Known Cases` | `a family has cutoff at t_n with window w_n = o(t_n) if the distance to stationarity drops from near 1 to near 0 within t_n +- O(w_n); known cutoffs: hypercube coordinate-refresh walk (1/2) d ln d, Ehrenfest urn (1/4) d ln d, random transpositions (1/2) n ln n, riffle shuffle (3/2) log_2 n, top-to-random n ln n` |
| 815 | `2bff5866` | `Rule` | `Conductance And Cheeger Inequality For Chains` | `with Phi_star = min over S with pi(S) <= 1/2 of Q(S, S**c)/pi(S), a lazy reversible chain has spectral gap gamma with Phi_star**2/2 <= gamma <= 2 Phi_star (Jerrum-Sinclair, Lawler-Sokal), and t_mix = O(ln(1/pi_min)/Phi_star**2)` |
| 816 | `a3d3e8c8` | `Rule` | `Comparison Of Dirichlet Forms` | `if E_P(f) >= c E_P'(f) for all f and pi, pi' are comparable then the gaps and mixing times of P and P' compare; used to transfer exact results on the complete-graph walk to other walks (Diaconis-Saloff-Coste)` |
| 817 | `37bda6d5` | `Rule` | `Lumpability Conditions` | `a function f(X) is a Markov chain for every initial law iff the partition is strongly lumpable (rows sums into each block constant within blocks); weak lumpability holds only for specific initial laws; Ehrenfest and hypercube Hamming-weight chains are lumpings of the hypercube walk` |
| 818 | `cd7dc53a` | `Rule` | `Absorbing Chain Formulas Table` | `fundamental matrix N = (I - Q)**(-1), absorption probabilities B = N R, expected steps t = N 1, variance of steps (2 N - I) t - t squared entrywise, expected visits N(i,j), and probability of visiting j before absorption from i is (N(i,j) - delta_(ij))/N(j,j)` |
| 819 | `f3b38d1a` | `Rule` | `Perturbation Of Stationary Laws` | `if P~ = P + E is again stochastic with stationary law pi~ then pi~ - pi = pi~ E Z with Z = (I - P + 1 pi)**(-1) the fundamental matrix of P (exact identity), so sensitivity is governed by the size of Z, which is controlled by the mixing time` |
| 820 | `a0930d1b` | `Rule` | `Pagerank Convergence Rate` | `power iteration for P_alpha = alpha P + (1 - alpha) 1 v**T converges as alpha**t in 1-norm, so about log(eps)/log(alpha) iterations suffice (about 57 for alpha = 0.85 and eps = 1e-4); the second eigenvalue is at most alpha in modulus (Haveliwala-Kamvar)` |


#### P14.C04 Random Walks On Lattices And Graphs, Further Results  (leaves 821..838, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 821 | `7cb3f13f` | `Rule` | `Return Probability Asymptotics On Z**d` | `P(S_2n = 0) ~ 2 (d/(4 pi n))**(d/2) for the SRW on Z**d, which is (pi n)**(-1/2) for d = 1 and (pi n)**(-1) for d = 2, summable for d >= 3 (transient)` |
| 822 | `76a81e6c` | `Rule` | `Probability Of First Return On Z` | `P(first return to 0 at step 2n) = C(2n,n)/((2n-1) 4**n) = u_(2n-2)/(2n) (machine checked n = 1: 1/2), with tail P(first return > 2n) = u_(2n) = C(2n,n)/4**n` |
| 823 | `cd8847ee` | `Rule` | `Reflection Principle Maximum Law` | `P(max_(k<=n) S_k >= r) = 2 P(S_n > r) + P(S_n = r) for the SRW and r >= 1 (machine checked exhaustively for n = 10, r = 3)` |
| 824 | `df12ac27` | `Rule` | `Ballot Probability With Ties Allowed` | `in a count of a votes for A against b votes for B (a >= b) the probability that A is never behind equals (a - b + 1)/(a + 1); strictly ahead throughout it is (a - b)/(a + b)` |
| 825 | `58d6536a` | `Rule` | `Catalan Path Counts` | `paths of 2n steps from 0 to 0 never going below 0 number C_n = C(2n,n)/(n+1), and the probability a SRW of length 2n is nonnegative throughout is u_(2n) = C(2n,n)/4**n (Sparre Andersen, Feller)` |
| 826 | `f40b087e` | `Rule` | `Arcsine Law For The Last Zero` | `P(last zero up to time 2n occurs at time 2k) = u_(2k) u_(2n-2k) = C(2k,k) C(2n-2k,n-k)/4**n, converging to the arcsine density 1/(pi sqrt(x(1-x))); the fraction of time spent positive has the same limit law (Levy; exact table below)` |
| 827 | `2f6e346e` | `Rule` | `Arcsine Law Time Spent Positive` | `the number of the first 2n steps spent on the positive side has the discrete arcsine law u_(2k) u_(2n-2k) (Chung-Feller), so the most likely fractions are 0 and 1, and the median is 1/2` |
| 828 | `65bb6486` | `Rule` | `Gambler Ruin Duration Unfair` | `starting at i with absorbing barriers 0 and N and up probability p != q = 1 - p, expected duration is i/(q-p) - (N/(q-p)) (1 - (q/p)**i)/(1 - (q/p)**N) (machine checked against exact linear solve for p = 2/5, N = 6, i = 2); for p = 1/2 it is i (N - i)` |
| 829 | `a4a9de2b` | `Rule` | `Gambler Ruin Against An Infinite Bank` | `starting from i with up probability p > 1/2 the ruin probability is (q/p)**i, and for p <= 1/2 ruin is certain with finite mean time i/(q - p) when p < 1/2 and infinite mean at p = 1/2` |
| 830 | `2650fdbd` | `Rule` | `Lazy Gambler Ruin` | `adding a hold probability r (move up p, down q, hold r with p + q + r = 1) leaves the ruin probabilities as in the (p/(p+q), q/(p+q)) walk and multiplies the expected duration by 1/(1 - r)` |
| 831 | `fa184388` | `Rule` | `Random Walk Maximum Of Biased Walks` | `for SRW with up probability p < 1/2 the all-time maximum is geometric with P(M >= k) = (p/q)**k, so E M = p/(q - p)` |
| 832 | `6083beb5` | `Rule` | `Walk On Z With Reflecting Barrier` | `reflected SRW on N has \|S_n\| as its law (Levy), so P(R_n = k) = P(S_n = k) + P(S_n = -k) for k >= 1 and P(R_n = 0) = P(S_n = 0)` |
| 833 | `2e6400de` | `Rule` | `Local Time At Zero` | `the number of returns to 0 of the SRW in 2n steps is asymptotically sqrt(2n) times the absolute value of a standard normal, so its mean is about sqrt(4 n/pi) (Chung-Hunt, Levy)` |
| 834 | `92c7c1b3` | `Rule` | `Distinct Sites Visited` | `the expected number of distinct sites after n steps of the SRW is sqrt(8 n/pi) in d = 1, pi n/ln n in d = 2 and gamma_d n in d >= 3 with gamma_d the escape probability 1 - F_d (Dvoretzky-Erdos)` |
| 835 | `f5f21003` | `Rule` | `Electrical Network Facts For Walk Probabilities` | `for conductances c_xy the probability from x to reach a before b is the voltage v(x) with v(a) = 1, v(b) = 0, and P_a(hit b before returning to a) = 1/(c_a R_eff(a,b)) with c_a = sum_y c_ay; Thomson and Rayleigh principles bound R_eff above and below` |
| 836 | `fac96b30` | `Rule` | `Rayleigh Monotonicity` | `raising any conductance cannot raise an effective resistance, so a subgraph of a recurrent graph is recurrent and a supergraph of a transient graph is transient` |
| 837 | `8dc3522b` | `Rule` | `Recurrence Criteria For Walks On Trees And Graphs` | `a network is recurrent iff R_eff to infinity is infinite (Nash-Williams: if disjoint cutsets Pi_n separate the root from infinity and sum 1/c(Pi_n) = inf then recurrent), so Z and Z**2 are recurrent, Z**3 and binary trees transient` |
| 838 | `ca8b1576` | `Rule` | `Tree Random Walk Speed` | `the SRW on the regular tree of degree d+1 escapes to infinity at speed (d-1)/(d+1) per step with a deterministic limit (law of large numbers)` |


### Part P15 — EXTENDED BRANCHING PROCESS AND INFORMATION MEASURE RESULTS  (leaves 839..882)


#### P15.C01 Branching Process Generating Functions And Limit Laws  (leaves 839..853, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 839 | `5b3dbdae` | `Rule` | `Total Progeny Functional Equation` | `the pgf T(z) of the total progeny of a Galton-Watson tree satisfies T(z) = z f(T(z)) with f the offspring pgf, and by Lagrange inversion P(T=n) = (1/n) [s**(n-1)] f(s)**n (Otter-Dwass)` |
| 840 | `6a40a8e7` | `Rule` | `Dwass Hitting Time Formula` | `P(T = n) = (1/n) P(X_1 + ... + X_n = n - 1) for iid offspring counts X_i; this is the cycle lemma applied to the Lukasiewicz path of the tree` |
| 841 | `148a867c` | `Rule` | `Binary Branching Total Progeny` | `offspring 0 with probability 1-p and 2 with probability p gives P(T = 2n+1) = C_n p**n (1-p)**(n+1) where C_n = C(2n,n)/(n+1) is the Catalan number, and extinction probability min(1, (1-p)/p)` |
| 842 | `7898ffb8` | `Rule` | `Geometric Offspring Critical Case Iterates` | `offspring law P(k) = 2**(-(k+1)) has f(s) = 1/(2 - s) and n-th iterate f_n(s) = (n - (n-1) s)/((n+1) - n s), so P(Z_n > 0) = 1/(n+1) (machine checked in the table below)` |
| 843 | `ebd0df0f` | `Rule` | `Linear Fractional Offspring Law` | `for offspring pgf a linear fractional function (a zero-modified geometric law) every iterate f_n is again linear fractional with explicit coefficients, so the law of Z_n, the extinction probabilities and the conditioned limit laws are available in closed form, with convergence at geometric speed m**(-n) in the supercritical case` |
| 844 | `bae0cad3` | `Rule` | `Kolmogorov Critical Survival Estimate` | `for a critical process with variance sigma**2 < inf, P(Z_n > 0) ~ 2/(n sigma**2) (Kolmogorov), and given survival Z_n/n converges in law to an exponential with mean sigma**2/2 (Yaglom)` |
| 845 | `92d6def6` | `Rule` | `Subcritical Branching Survival` | `for m < 1, P(Z_n > 0) <= m**n (Markov), and P(Z_n > 0) ~ c m**n with c > 0 iff E[Z_1 ln Z_1] < inf (Heathcote-Seneta-Vere-Jones)` |
| 846 | `60ea9dcc` | `Rule` | `Kesten-Stigum Theorem: for m > 1 the martingale W_n = Z_n/m**n converges a.s. to W with E W = 1 (nondegenerate) iff E[Z_1 ln Z_1] < inf, and W = 0 a.s. otherwise; the Seneta-Heyde norming constants c_n with Z_n/c_n` | `W nondegenerate always exist` |
| 847 | `d9b70c03` | `Rule` | `Extinction Probability Equation` | `the extinction probability q is the smallest root in [0,1] of s = f(s); with Poisson(c) offspring q solves q = e**(c (q-1)), so the survival probability rho = 1 - q solves rho = 1 - e**(-c rho) with rho = 0.7968 for c = 2 (machine checked)` |
| 848 | `9fcb87b6` | `Rule` | `Multi-Type Branching Threshold` | `with mean offspring matrix M and Perron root rho, extinction is certain iff rho <= 1 for positively regular nonsingular processes; the extinction probabilities are the smallest solutions of s_i = f_i(s)` |
| 849 | `669843e8` | `Rule` | `Branching In Random Environment` | `with iid random offspring pgfs, the process survives with positive probability iff E ln m > 0 (supercritical) and dies a.s. if E ln m < 0 or = 0 (nondegenerate); criticality can occur with annealed mean above 1 (Smith-Wilkinson)` |
| 850 | `b1c5cf4a` | `Rule` | `Total Progeny Mean And Variance` | `for m < 1 the total progeny has mean 1/(1-m) and variance sigma**2/(1-m)**3 (machine checkable from T = 1 + sum of T_i over the first generation); for m = 1 the mean is infinite and P(T > n) ~ c n**(-1/2)` |
| 851 | `0ac0b722` | `Rule` | `Critical Total Progeny Tail` | `for a critical offspring law with variance sigma**2 < inf, P(T = n) ~ n**(-3/2)/(sigma sqrt(2 pi)) along lattice points n; the height of the tree has tail P(height >= n) ~ 2/(sigma**2 n)` |
| 852 | `f6ce15aa` | `Rule` | `Branching Process Extinction Time` | `P(extinct by generation n) = f_n(0), increasing to q; with m > 1 the convergence is geometric at rate f'(q) < 1, and with m = 1 it is of order 1 - 2/(n sigma**2)` |
| 853 | `a9646b86` | `Rule` | `Poisson Galton-Watson And Erdos-Renyi Components` | `exploring a component of G(n, c/n) is dominated by a Poisson(c) branching process and for c > 1 the giant component has size rho n with rho the survival probability above (see graph-theory for components)` |


#### P15.C02 Entropy Of Named Discrete Distributions  (leaves 854..862, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 854 | `5abffea1` | `Rule` | `Entropy Of The Geometric Law` | `for P(k) = (1-q) q**k on k >= 0, H = (-(1-q) log(1-q) - q log q)/(1-q) = h(q)/(1-q) with h the binary entropy function, which is maximal among laws on N with mean q/(1-q)` |
| 855 | `0ad3e53f` | `Rule` | `Maximum Entropy On Naturals With Given Mean` | `among distributions on {0,1,2,...} with mean mu the geometric law with ratio mu/(1+mu) has maximum entropy (1+mu) log(1+mu) - mu log mu; on {1..N} with a mean constraint the maximiser is the truncated geometric (Gibbs) law` |
| 856 | `97035191` | `Rule` | `Maximum Entropy With Constraints Gibbs Form` | `the maximiser of H subject to E f_j(X) = c_j has pmf proportional to exp(sum lambda_j f_j(x)); uniform without constraints, geometric (truncated geometric on a finite support) with a mean constraint, discrete Gaussian-type with a second moment constraint` |
| 857 | `d6b3afcc` | `Rule` | `Entropy Of Binomial And Poisson Asymptotics` | `H(Bin(n,p)) = (1/2) log(2 pi e n p q) + O(1/n) and H(Poisson(lambda)) = (1/2) log(2 pi e lambda) - 1/(12 lambda) + O(lambda**(-2)) in nats; both are below the Gaussian value (1/2) log(2 pi e sigma**2)` |
| 858 | `d2394ecc` | `Rule` | `Entropy Of The Zeta Law` | `H = ln zeta(s) + s (-zeta'(s)/zeta(s)) in nats, finite for every s > 1, because sum (ln k) k**(-s) converges` |
| 859 | `3d518083` | `Rule` | `Entropy Of A Poisson Binomial Sum` | `for a sum of independent Bernoulli(p_i) with fixed mean the entropy is maximal when all p_i are equal, i.e. at the binomial law (Shepp-Olkin, Schur-concavity); concavity of the entropy along affine paths of success probabilities is the Shepp-Olkin conjecture proved by Hillion-Johnson` |
| 860 | `d4a72a74` | `Rule` | `Entropy Power And Sum Inequalities` | `H(X + Y) >= max(H(X), H(Y)) for independent discrete X, Y, with equality iff one is a point mass; for the sum of n iid Bernoulli(1/2), H = (1/2) log(pi e n/2) + o(1)` |
| 861 | `ed45b44e` | `Rule` | `Entropy Of The Maximum Of Independent Variables` | `no general formula; for iid uniform on {1..m}, the maximum has pmf (x**n - (x-1)**n)/m**n and entropy computed by direct summation, bounded by log m` |
| 862 | `6aab997e` | `Rule` | `Shearer And Han Inequalities` | `for a family of subsets of [n] covering each index at least k times, k H(X_[n]) <= sum_(S) H(X_S) (Shearer); Han's inequality gives H(X_[n])/n <= (average of H over (n-1)-subsets)/(n-1), the basis of the Loomis-Whitney and Kruskal-Katona-type counting bounds` |


#### P15.C03 Mutual Information, Divergences And Channels  (leaves 863..874, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 863 | `58b10e7c` | `Rule` | `Mutual Information Of The Binary Symmetric Channel` | `with input Bernoulli(a) and crossover p, I = h(a (1-p) + (1-a) p) - h(p), maximised at a = 1/2 giving capacity C = 1 - h(p) bits` |
| 864 | `8ea7d9c8` | `Rule` | `Capacity Of The Binary Erasure Channel` | `C = 1 - epsilon bits per use, attained by the uniform input, and linear codes achieve it with decoding complexity linear in n (LDPC, Luby et al.)` |
| 865 | `6b237b5d` | `Rule` | `Z-Channel Capacity: the binary channel with 1` | `1 always and 0 -> 1 with probability p has capacity log2(1 + (1-p) p**(p/(1-p))) bits, attained at a non-uniform input` |
| 866 | `bf4798d1` | `Rule` | `q-ary Symmetric Channel Capacity` | `C = log q - p log(q-1) - h(p) bits (logs base 2 throughout), reducing to 1 - h(p) for q = 2 and maximised by the uniform input` |
| 867 | `ad77660c` | `Rule` | `Mrs. Gerber Lemma` | `for X binary and Y the output of a BSC(p), the output entropy satisfies h**(-1)(H(Y)) >= p + (1-2p) h**(-1)(H(X)) with h**(-1) the inverse of the binary entropy on [0,1/2], a key step in converse proofs of multiterminal source and channel coding` |
| 868 | `ed7fdb13` | `Rule` | `Chain Rules And Basic Inequalities` | `H(X,Y) = H(X) + H(Y given X), I(X;Y,Z) = I(X;Y) + I(X;Z given Y), conditioning reduces entropy H(X given Y) <= H(X), and data processing I(X;Z) <= I(X;Y) for X - Y - Z; all follow from nonnegativity of KL divergence` |
| 869 | `14eb35e1` | `Rule` | `Total Variation Hellinger Sandwich` | `with H**2 = 1 - sum sqrt(p q) one has H**2 <= TV <= sqrt(H**2 (2 - H**2)) (Le Cam), and TV <= sqrt(D/2) (Pinsker), D >= -2 ln(1 - H**2) (the Hellinger lower bound for KL)` |
| 870 | `0ac51480` | `Rule` | `KL Chi-Square Bound` | `D(P \|\| Q) <= ln(1 + chi2(P \|\| Q)) <= chi2(P \|\| Q) with chi2 = sum (p-q)**2/q, since D <= D_2 = ln(1 + chi2) by monotonicity of Renyi divergence in the order` |
| 871 | `18180e61` | `Rule` | `Jensen-Shannon Divergence Properties` | `JS(P,Q) = (D(P \|\| M) + D(Q \|\| M))/2 with M = (P+Q)/2 is bounded by ln 2 nats (1 bit), and the square root of JS is a metric (Endres-Schindelin, Ostebo)` |
| 872 | `c10436a9` | `Rule` | `Chernoff Information And Hypothesis Testing` | `the best error exponent for equal-prior testing between P and Q on n iid samples is C(P,Q) = -min_(0<=s<=1) ln sum p**s q**(1-s); Stein's lemma gives the type-II exponent D(P \|\| Q) for a fixed type-I level` |
| 873 | `ae9237d3` | `Rule` | `Sanov Theorem Discrete` | `for iid samples with law Q on a finite alphabet and a set E of types, P(empirical type in E) = exp(-n min_(P in E) D(P \|\| Q) + o(n)); upper bound (n+1)**k exp(-n D) holds for every n` |
| 874 | `21e2b7ce` | `Rule` | `Number Of Types` | `the number of types (empirical distributions) of length-n sequences over alphabet size k is C(n+k-1, k-1) <= (n+1)**k; the type class of P has size at least (n+1)**(-k) 2**(n H(P)) and at most 2**(n H(P))` |


#### P15.C04 Source Coding Details And Codes  (leaves 875..882, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 875 | `fa9ce317` | `Rule` | `Huffman Redundancy Bound` | `expected Huffman length is below H + 1 and the redundancy is at most p_max + log2((2 log2 e)/e) = p_max + 0.0860713 (Gallager) when p_max < 1/2` |
| 876 | `59097d9b` | `Rule` | `Kraft And McMillan` | `any uniquely decodable code with lengths l_i satisfies sum 2**(-l_i) <= 1 and any such lengths are realised by a prefix code; Shannon code lengths ceil(log2(1/p_i)) achieve expected length below H + 1` |
| 877 | `1418df35` | `Rule` | `Elias Gamma And Delta Codes` | `the gamma code of n >= 1 has length 2 floor(log2 n) + 1 and the delta code floor(log2 n) + 2 floor(log2(floor(log2 n) + 1)) + 1; both are universal for sources with a decreasing pmf with finite entropy` |
| 878 | `4e9747a6` | `Rule` | `Golomb Code For Geometric Sources` | `for geometric P(k) = (1-q) q**k the optimal prefix code is a Golomb code with parameter m = ceil(-ln(1+q)/ln q) (Gallager-Van Voorhis); Rice codes are the case m = 2**r` |
| 879 | `9604162c` | `Rule` | `Run-Length And Arithmetic Coding Overhead` | `arithmetic coding achieves expected length at most H + 2 bits per sequence with finite precision overhead of order n 2**(-precision); adaptive Krichevsky-Trofimov estimation has redundancy (1/2) log n + O(1) per parameter` |
| 880 | `4a72208c` | `Rule` | `Minimum Description Length Redundancy` | `universal coding of iid sequences over an alphabet of size k (k-1 free parameters) has minimax redundancy ((k-1)/2) log2(n/(2 pi)) + log2(pi**(k/2)/Gamma(k/2)) + o(1) bits (Rissanen, Clarke-Barron)` |
| 881 | `59bd79dd` | `Rule` | `Fano Inequality Statement` | `for X over alphabet size M estimated from Y with error probability P_e, H(X given Y) <= h(P_e) + P_e log(M-1); with M = 2 this is an equality case (the BSC)` |
| 882 | `a43cc01e` | `Rule` | `Information-Theoretic Sorting Lower Bound` | `any comparison sort distinguishes n! orderings so needs at least ceil(log2 n!) comparisons in the worst case (machine values 7 for n = 5 and 10 for n = 6), about n log2 n - 1.4427 n` |


### Part P16 — EXTENDED EXACT TABLES (MACHINE COMPUTED)  (leaves 883..965)


#### P16.C01 Exact Tables For Occupancy, Walks, Chains And Channels  (leaves 883..965, 83 leaves)

| ord | key | kind | expression | Computed values |
|---:|:---|:---|:---|:---|
| | | | **Probability that all 6 faces of a fair die appear in m rolls (inclusion-exclusion, exact)** | |
| 883 | `a210550b` | `Row` | `m = 6` | `0.015432` |
| 884 | `a01051e5` | `Row` | `m = 8` | `0.114026` |
| 885 | `d8c22b2e` | `Row` | `m = 10` | `0.271812` |
| 886 | `d6c22808` | `Row` | `m = 12` | `0.437816` |
| 887 | `ddc2330d` | `Row` | `m = 15` | `0.644213` |
| 888 | `d2bfe325` | `Row` | `m = 20` | `0.847988` |
| 889 | `cdbfdb46` | `Row` | `m = 25` | `0.937698` |
| 890 | `ccbd9b1c` | `Row` | `m = 30` | `0.974802` |
| | | | **Coupon collector with 5 types: probability all types seen after m draws** | |
| 891 | `a310569e` | `Row` | `m = 5` | `0.038400 (= 5! S(m,5)/5**m)` |
| 892 | `a1105378` | `Row` | `m = 7` | `0.215040 (= 5! S(m,5)/5**m)` |
| 893 | `d8c22b2e` | `Row` | `m = 10` | `0.522547 (= 5! S(m,5)/5**m)` |
| 894 | `ddc2330d` | `Row` | `m = 15` | `0.828769 (= 5! S(m,5)/5**m)` |
| 895 | `d2bfe325` | `Row` | `m = 20` | `0.942719 (= 5! S(m,5)/5**m)` |
| 896 | `ccbd9b1c` | `Row` | `m = 30` | `0.993813 (= 5! S(m,5)/5**m)` |
| | | | **Double coupon collector: Poissonised expected time (in units of the rate-1 clock, equal to the expected number of draws divided by n) to see every one of n types twice** | |
| 897 | `59e6f94f` | `Row` | `n = 1` | `2 = 2.000000` |
| 898 | `5ae6fae2` | `Row` | `n = 2` | `11/4 = 2.750000` |
| 899 | `5be6fc75` | `Row` | `n = 3` | `347/108 = 3.212963` |
| 900 | `54e6f170` | `Row` | `n = 4` | `12259/3456 = 3.547164` |
| 901 | `56e6f496` | `Row` | `n = 6` | `390968681/97200000 = 4.022312` |
| 902 | `60e70454` | `Row` | `n = 8` | `2859481756726972261/655756325683200000 = 4.360586` |
| | | | **Six balls in six bins: P(maximum load <= c) (exact)** | |
| 903 | `ca08d264` | `Row` | `c = 1` | `5/324 = 0.015432` |
| 904 | `cd08d71d` | `Row` | `c = 2` | `205/324 = 0.632716` |
| 905 | `cc08d58a` | `Row` | `c = 3` | `3685/3888 = 0.947788` |
| 906 | `c708cdab` | `Row` | `c = 4` | `7745/7776 = 0.996013` |
| 907 | `c608cc18` | `Row` | `c = 5` | `7775/7776 = 0.999871` |
| 908 | `c908d0d1` | `Row` | `c = 6` | `1 = 1.000000` |
| | | | **Expected number of empty bins n (1-1/n)**n with m = n balls** | |
| 909 | `55e6f303` | `Row` | `n = 5` | `1.6384 (n/e = 1.8394)` |
| 910 | `059ac2ed` | `Row` | `n = 10` | `3.4868 (n/e = 3.6788)` |
| 911 | `eb9cd896` | `Row` | `n = 20` | `7.1697 (n/e = 7.3576)` |
| 912 | `6d90d949` | `Row` | `n = 50` | `18.2085 (n/e = 18.3940)` |
| 913 | `afa0c1e7` | `Row` | `n = 100` | `36.6032 (n/e = 36.7879)` |
| | | | **Expected number of distinct values in n uniform draws from d = 365 values, d (1-(1-1/d)**n)** | |
| 914 | `059ac2ed` | `Row` | `n = 10` | `9.8776` |
| 915 | `ea9cd703` | `Row` | `n = 23` | `22.3200` |
| 916 | `6d90d949` | `Row` | `n = 50` | `46.7863` |
| 917 | `afa0c1e7` | `Row` | `n = 100` | `87.5755` |
| 918 | `837b1ea4` | `Row` | `n = 365` | `230.9082` |
| 919 | `51112575` | `Row` | `n = 1000` | `341.5138` |
| | | | **Bose-Einstein occupancy: P(a given bin is empty) with m balls and n bins is C(m+n-2,m)/C(m+n-1,m) = (n-1)/(m+n-1)** | |
| 920 | `e938ea69` | `Row` | `m = 2, n = 3` | `1/2` |
| 921 | `5516c4c1` | `Row` | `m = 5, n = 4` | `3/8` |
| 922 | `5140a90e` | `Row` | `m = 10, n = 10` | `9/19` |
| | | | **Arcsine law for the last zero of a 8-step simple random walk: P(last zero at time 2k) = C(2k,k) C(8-2k,4-k)/256** | |
| 923 | `2ba048cf` | `Row` | `2k = 0` | `35/128` |
| 924 | `2da04bf5` | `Row` | `2k = 2` | `5/32` |
| 925 | `27a04283` | `Row` | `2k = 4` | `9/64` |
| 926 | `29a045a9` | `Row` | `2k = 6` | `5/32` |
| 927 | `33a05567` | `Row` | `2k = 8` | `35/128` |
| | | | **Antipodal hitting time of the simple random walk on the d-cube, 2**(d-1) sum_i 1/C(d-1,i) (exact, matches the lumped linear system)** | |
| 928 | `24e45d21` | `Row` | `d = 1` | `1 = 1.0000` |
| 929 | `21e45868` | `Row` | `d = 2` | `4 = 4.0000` |
| 930 | `22e459fb` | `Row` | `d = 3` | `10 = 10.0000` |
| 931 | `27e461da` | `Row` | `d = 4` | `64/3 = 21.3333` |
| 932 | `28e4636d` | `Row` | `d = 5` | `128/3 = 42.6667` |
| 933 | `25e45eb4` | `Row` | `d = 6` | `416/5 = 83.2000` |
| 934 | `26e46047` | `Row` | `d = 7` | `2416/15 = 161.0667` |
| 935 | `1be44ef6` | `Row` | `d = 8` | `32768/105 = 312.0762` |
| | | | **Critical geometric offspring (P(k) = 2**-(k+1)): P(Z_n > 0) = 1 - f_n(0) = 1/(n+1)** | |
| 936 | `59e6f94f` | `Row` | `n = 1` | `1/2` |
| 937 | `5ae6fae2` | `Row` | `n = 2` | `1/3` |
| 938 | `55e6f303` | `Row` | `n = 5` | `1/6` |
| 939 | `059ac2ed` | `Row` | `n = 10` | `1/11` |
| 940 | `afa0c1e7` | `Row` | `n = 100` | `1/101` |
| | | | **Survival probability of Poisson(c) branching, solution of rho = 1 - exp(-c rho)** | |
| 941 | `83693a5d` | `Row` | `c = 1.1` | `0.176134` |
| 942 | `7f693411` | `Row` | `c = 1.5` | `0.582812` |
| 943 | `cd08d71d` | `Row` | `c = 2` | `0.796812` |
| 944 | `cc08d58a` | `Row` | `c = 3` | `0.940480` |
| 945 | `c608cc18` | `Row` | `c = 5` | `0.993023` |
| | | | **Channel capacities in bits per use** | |
| 946 | `a8567fba` | `Row` | `BSC crossover 0.01` | `0.919207` |
| 947 | `a456796e` | `Row` | `BSC crossover 0.05` | `0.713603` |
| 948 | `a4543ad7` | `Row` | `BSC crossover 0.11` | `0.500084` |
| 949 | `3fa4c0d5` | `Row` | `BSC crossover 0.2` | `0.278072` |
| 950 | `90b7a625` | `Row` | `BEC erasure 0.1` | `0.90` |
| 951 | `8cb79fd9` | `Row` | `BEC erasure 0.5` | `0.50` |
| 952 | `43a32cf5` | `Row` | `Z-channel p = 0.1` | `0.762848` |
| 953 | `41a329cf` | `Row` | `Z-channel p = 0.3` | `0.503692` |
| 954 | `3fa326a9` | `Row` | `Z-channel p = 0.5` | `0.321928` |
| 955 | `b22b1a9f` | `Row` | `4-ary symmetric, p = 0.1` | `1.372508` |
| 956 | `4bdf28de` | `Row` | `8-ary symmetric, p = 0.2` | `1.716601` |
| | | | **Eigenvalues of simple random walks (small cases, exact)** | |
| 957 | `de4e3cc7` | `Row` | `cycle C_6` | `1, 1/2, -1/2, -1, -1/2, 1/2 (cos(2 pi j/6))` |
| 958 | `544a086a` | `Row` | `path on 4 vertices` | `1, 1/2, -1/2, -1 (cos(pi j/3))` |
| 959 | `ebcca9f3` | `Row` | `complete graph K_5` | `1 and -1/4 with multiplicity 4` |
| 960 | `171fa537` | `Row` | `4-cube` | `1, 1/2 (x4), 0 (x6), -1/2 (x4), -1 (x1)` |
| 961 | `c0f23f96` | `Row` | `complete bipartite K_(2,3)` | `1, -1, 0 (x3)` |
| | | | **Binomial coefficient entropy bounds C(n,k) vs 2**(n h(k/n)) and the lower bound (8 n lam (1-lam))**(-1/2) 2**(n h(lam))** | |
| 962 | `3080783b` | `Row` | `(n,k) = (20,6)` | `C = 3.8760e+04, upper 2.0226e+05, lower 3.4892e+04` |
| 963 | `84be99b5` | `Row` | `(n,k) = (50,25)` | `C = 1.2641e+14, upper 1.1259e+15, lower 1.1259e+14` |
| 964 | `6363a388` | `Row` | `(n,k) = (100,13)` | `C = 7.1105e+15, upper 6.0334e+16, lower 6.3429e+15` |
| | | | **Ceiling of log2 n! (comparison-sort lower bound)** | |
| 965 | `ca0f56f2` | `Row` | `n = 2..8` | `1, 3, 5, 7, 10, 13, 16` |


### Part P17 — FALLBACK AND APPROXIMATION METHODS: DISCRETE PROBABILITY  (leaves 966..1073)


#### P17.C01 Diagnosis And Method Selection  (leaves 966..973, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 966 | `28c55847` | `Rule` | `Decision Tree For An Intractable Probability` | `first try exact structure (pgf product, convolution, recurrence, transfer matrix, inclusion-exclusion, symmetry reduction); then deterministic approximation with an error law (Poisson for rare weakly dependent events, normal/Edgeworth for many moderate summands, saddlepoint for tails); then a rigorous bound (Chernoff, Hoeffding, Bernstein, McDiarmid) when only a certificate is needed; then simulation (importance sampling or splitting for rare events, MCMC for unnormalised targets)` |
| 967 | `8dc46593` | `Rule` | `Selection By Event Probability` | `for P >= 1e-3 plain Monte Carlo has relative standard deviation sqrt((1-P)/(P N)) (about 15.6 at P = 2e-7 and N = 20000, checked); below 1e-6 use tilting or splitting; below 1e-12 use exact or saddlepoint methods validated by one other method` |
| 968 | `1bf2704a` | `Rule` | `Selection By Dependence Structure` | `independent summands use pgf, FFT or saddlepoint; negatively associated (urns, sampling without replacement, balls in bins) use Chernoff directly; local dependence uses Chen-Stein; Markov dependence uses transfer-matrix pgf, spectral or regeneration methods; martingale structure uses Azuma-Freedman` |
| 969 | `f07014b0` | `Rule` | `Selection By Lattice Effects` | `integer-valued sums need continuity correction, lattice Edgeworth or lattice saddlepoint; the continuous formulas lose a factor n**(-1/2) accuracy at the jump size 1/sigma` |
| 970 | `ea7e907b` | `Rule` | `Exact Versus Approximate Cost Table` | `Poisson-binomial pmf O(n**2) exact or O(n log**2 n) by FFT divide and conquer; hypergeometric tail O(min(k, n-k)) by recursion; multinomial coordinates conditioned on a sum O(k n); Markov chain n-step law O(s**2 n) dense, O(nnz n) sparse, or O(s**3) once by diagonalisation then O(s) per step` |
| 971 | `b8ac3c4e` | `Rule` | `Failure Diagnosis Checklist` | `a Monte Carlo estimate with sample variance dominated by few draws (effective sample size below 1 percent of N) signals heavy-tailed weights; an MCMC chain with R-hat above 1.01 or ESS below 100 per parameter is not usable; a saddlepoint with relative error not decaying like 1/n signals a nearly lattice-degenerate or multimodal mgf` |
| 972 | `4abd76d9` | `Rule` | `Two-Method Agreement Rule` | `certify an approximation by comparing two independent methods (for example saddlepoint and exact convolution on a reduced instance, or Chernoff upper and Monte Carlo) and requiring agreement within the stated error laws; disagreement beyond the error law identifies a bug or violated hypothesis` |
| 973 | `f78c092c` | `Rule` | `Rational Exact Arithmetic Fallback` | `when floating point cancellation or underflow is suspected (probabilities below 1e-300, alternating inclusion-exclusion sums) recompute with exact rationals or with log-sum-exp; alternating sums such as derangement counts lose all digits in float beyond n about 20 but are exact in integers` |


#### P17.C02 Poisson, Binomial And Compound Approximations With Error Laws  (leaves 974..984, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 974 | `29784ede` | `Rule` | `Le Cam Bound Use` | `replace a sum of independent Bernoulli(p_i) by Poisson(lambda) when sum p_i**2 is small: d_TV <= min(1, 1/lambda) sum p_i**2; for n = 1000 and p = 0.001 the bound is 0.001 (the Poisson cdf 0.919699 against exact 0.919791 in the computed table)` |
| 975 | `570b43bd` | `Rule` | `Chen-Stein With Local Dependence: for dependent rare events (pattern counts, triangles, coincidences) bound d_TV by min(1,1/lambda)(b_1 + b_2) + min(1, 1.4/sqrt(lambda)) b_3; the three terms are computable from neighbourhood structure with cost O(n d) for neighbourhood size d; sharp when b_1 + b_2 + b_3` | `0` |
| 976 | `d1c4567d` | `Rule` | `Poisson Approximation Failure Modes` | `fails when events cluster (runs, repeated words); use compound Poisson with clump size law (Barbour-Chryssaphinou) or the Poisson clumping heuristic with clump rate from the autocorrelation of the pattern (Conway overlap polynomial)` |
| 977 | `53b2ec45` | `Rule` | `Binomial Approximation Of Poisson-Binomial` | `use Binomial(n, pbar) when p_i are of moderate size: Ehm bound sum (p_i - pbar)**2/(2 (n+1) pbar (1 - pbar)); use a translated Poisson (Rollin, Barbour-Xia) with d_TV = O(1/sqrt(sum p_i q_i)) when variance is large` |
| 978 | `d8083e0d` | `Rule` | `Translated Poisson Approximation` | `approximate an integer sum W by k + Poisson(lambda) matching mean and variance with k = floor(mu - sigma**2) and lambda = sigma**2 + frac; total variation error O(1/sigma) under local dependence (Rollin 2007), better than normal when W is skewed` |
| 979 | `c0e88e8e` | `Rule` | `Negative Binomial Approximation` | `for overdispersed counts match mean and variance with NB(r,p), r = mu**2/(sigma**2 - mu); Stein-method bounds exist for sums with positive dependence; use when sigma**2 > mu and the pgf is dominated by a pole` |
| 980 | `6bc2d994` | `Rule` | `Poisson Mixture Calibration` | `fit zero-inflated, hurdle or gamma-Poisson models by moment or EM matching; the diagnostic is the dispersion index and the zero fraction versus exp(-mu)` |
| 981 | `d7b02d39` | `Rule` | `Hypergeometric Via Binomial And Exact Recursion` | `for n << N use Binomial with finite-population correction (N-n)/(N-1) in the variance; the exact upper tail is computed in O(n) by the ratio recursion P(k+1)/P(k) = (K-k)(n-k)/((k+1)(N-K-n+k+1)) from the mode outward in log space` |
| 982 | `36de21a3` | `Rule` | `Continued Fraction For Binomial And Poisson Tails` | `the regularised incomplete beta I_x(a,b) (binomial tail) and incomplete gamma (Poisson tail) are evaluated by the modified Lentz continued fraction with convergence in O(sqrt(max(a,b))) terms; switch the continued fraction when x > (a+1)/(a+b+2) to preserve stability and avoid cancellation` |
| 983 | `e5f8c2c9` | `Rule` | `Temme Uniform Asymptotics` | `for incomplete gamma P(a,x) with large a uniformly in x/a use Temme's erfc expansion with relative error O(a**(-1)) per order, avoiding the transition-region failure of the normal and Poisson-series methods (DLMF 8.12)` |
| 984 | `82617e12` | `Rule` | `Exact Tail By Recursion In Log Space` | `compute pmf values from the mode with ratios and sum outward until terms fall below eps times the sum; error below eps, cost O(sigma sqrt(log(1/eps))); never evaluate C(n,k) directly for n above 1e3 in float` |


#### P17.C03 Normal, Edgeworth And Saddlepoint Approximations  (leaves 985..999, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 985 | `b1ffdd74` | `Rule` | `Normal Approximation With Berry-Esseen Certificate` | `P(S <= x) = Phi(z) +- 0.4748 rho/(sigma**3 sqrt n) (iid); for Binomial(100,0.05) the certificate is 0.4748 (p**2 + q**2)/sqrt(n p q) = 0.197, about 16 times the actual error and too loose to be useful, while the actual continuity-corrected error at k = 3 is 0.012; use only when n p q > 100 or when a certified bound is required` |
| 986 | `2b504101` | `Rule` | `Continuity Correction Rule` | `use Phi((k + 1/2 - mu)/sigma) for P(S <= k) and the symmetric half-integer shifts for P(S = k) and P(a <= S <= b); without it relative errors reach 61 percent (Binomial(100,0.05) <= 3: exact 0.2578, corrected 0.2456, uncorrected 0.1794)` |
| 987 | `6364dd08` | `Rule` | `Edgeworth Expansion Use` | `P(S_n <= x) = Phi(z) - phi(z) (kappa_3/(6 sigma**3 sqrt n)) (z**2 - 1) + O(1/n) (non-lattice, Cramer condition); with the next term of order 1/n involving kappa_4 and kappa_3**2; accurate near the centre, can go negative in the tails so never used for events below 1e-3` |
| 988 | `771026e9` | `Rule` | `Cornish-Fisher Quantile Expansion` | `z_p + (z_p**2 - 1) kappa_3/(6 sigma**3 sqrt n) + ... inverts the Edgeworth series for quantiles with error O(1/n); a fast quantile for count data at n of order 100` |
| 989 | `93fb8fec` | `Rule` | `Saddlepoint Approximation Of The pmf` | `p(k) = (1/sqrt(2 pi K''(theta))) exp(K(theta) - theta k) (1 + O(1/n)) with K'(theta) = k, one Newton solve for theta; valid with relative error uniformly in large deviation ranges; costs O(1) per pmf value instead of O(n) convolution` |
| 990 | `de10ed8c` | `Rule` | `Lugannani-Rice Tail Formula With Lattice Correction` | `P(S >= k) ~ 1 - Phi(w) + phi(w) (1/u - 1/w) with w = sgn(theta) sqrt(2 n (theta a - K(theta))), u = (1 - e**(-theta)) sqrt(n K''(theta)) and a = k/n for integer sums; measured relative errors 4e-4, 1e-4 and 1.5e-4 for Binomial(100,0.1) >= 20, Binomial(400,0.5) >= 221 and Binomial(1000,0.01) >= 30 against -61 percent, +0.3 percent and -99.9 percent for the continuity-corrected normal` |
| 991 | `f476f0ce` | `Rule` | `Saddlepoint Failure Modes` | `breaks down at the mean (w = 0, use the limiting form 1/2 + K'''/(6 sqrt(2 pi) K''**(3/2)) with n factors), when the mgf is infinite near the required theta (heavy tails), and for sums of few terms with multimodal laws; check by comparing with a 3-point exact convolution` |
| 992 | `88f6bced` | `Rule` | `Saddlepoint For Conditional And Multivariate Problems` | `conditional distributions (Skovgaard) and marginal tails of multinomial and contingency tables use the double saddlepoint (Booth-Butler) with relative error O(1/n); the exact conditional p-value of Fisher tests is approximated this way when enumeration is infeasible` |
| 993 | `f6c0a0f3` | `Rule` | `Large Deviation Rate Fallback` | `when only logarithmic accuracy is needed use Cramer exp(-n I(a)) with Bahadur-Rao prefactor 1/((1 - e**(-theta)) sigma_theta sqrt(2 pi n)) for lattice sums; measured ratio to the exact tail 0.88 at n = 100 and 0.997 at n = 6400 for Binomial with p = 0.3 and a = 0.4` |
| 994 | `c13f8127` | `Rule` | `Exponential Tilting Identity` | `P(S >= k) = M(theta)**n E_theta[e**(-theta S) 1(S >= k)] with tilted law Q_theta; the tilt chosen so that E_theta S = k removes the exponential factor and yields both the saddlepoint formula and the optimal importance sampler` |
| 995 | `5d854f22` | `Rule` | `Stirling And Entropy Forms For Binomial Coefficients` | `use the bracketed Stirling series or C(n,k) between 2**(n h(k/n))/sqrt(8 n x (1-x)) and 2**(n h(k/n))/sqrt(2 pi n x (1-x)) when logs are needed with relative accuracy below 5 percent on the prefactor` |
| 996 | `f3942082` | `Rule` | `Fast Fourier Transform Convolution Of Pmfs` | `the pmf of a sum of n independent integer variables supported on [0,m] is computed by DFT of each pmf, pointwise product, inverse DFT in O(N log N) with N the next power of two above the support; the characteristic-function method for Poisson-binomial (Hong 2013) evaluates the pmf at all points in O(n**2) or O(n log n) with FFT; roundoff gives absolute error about 1e-16 times log N, so tiny tails need the log-space recursion instead` |
| 997 | `229c1a22` | `Rule` | `Divide And Conquer Pgf Product` | `multiply the n linear factors (1 - p_i + p_i z) in a balanced tree with FFT polynomial products for O(n log**2 n) total; the direct dynamic programme is O(n k) when only P(S <= k) is needed` |
| 998 | `b441cf32` | `Rule` | `Transfer-Matrix Pgf For Markov-Dependent Counts` | `for counts of patterns or visits along a Markov chain the pgf is the dominant behaviour of the matrix with entries P(i,j) z**(w(i,j)); the pmf comes from the characteristic polynomial series in O(s**3 n) and the tail from the dominant eigenvalue singularity (see Recurrences and Generating Functions M09 once written)` |
| 999 | `7f1a70df` | `Rule` | `Poissonisation Fallback` | `replace a fixed n by Poisson(n) to decouple bin counts, compute the independent-count probability, then de-Poissonise with the factor e sqrt(n) (any event) or 2 (monotone events); the loss is lower order for concentration statements` |


#### P17.C04 Importance Sampling, Splitting And Rare Events  (leaves 1000..1016, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1000 | `b304984c` | `Rule` | `Importance Sampling Estimator` | `P(A) = E_Q[1_A (dP/dQ)] estimated by (1/N) sum w_i 1_A(X_i), unbiased with variance (E_Q[1_A w**2] - P(A)**2)/N; zero-variance proposal Q* = P(. \| A) is unusable directly but guides the choice` |
| 1001 | `040e98b4` | `Rule` | `Exponential Tilting For Sums` | `sample Binomial(n,q) with q = k/n and weight w = (p/q)**x ((1-p)/(1-q))**(n-x); for P(Binomial(1000,0.01) >= 30) = 2.06e-7 with N = 20000 draws the estimate is 2.11e-7 with standard error 3.7e-9 (1.8 percent), against relative standard deviation 15.6 for plain Monte Carlo` |
| 1002 | `2c9b8d80` | `Rule` | `Asymptotic Optimality Of Tilting` | `for sums of iid variables the tilted sampler has bounded relative error as n grows for the Cramer event (strong efficiency requires e.g. light tails) while plain Monte Carlo needs N of order 1/P draws` |
| 1003 | `da8ca974` | `Rule` | `Heavy-Tail Importance Sampling Failure` | `exponential tilting is infeasible for zeta or Yule-Simon summands (no mgf); use conditional Monte Carlo (Asmussen-Kroese: condition on all summands but the largest) or hazard-rate twisting, achieving bounded relative error for subexponential sums` |
| 1004 | `023d5fd8` | `Rule` | `Cross-Entropy Method For Rare Events` | `iteratively pick the proposal in a parametric family minimising KL divergence to the optimal sampler using elite samples at an adaptive level (rho about 0.1), update parameters by weighted maximum likelihood (closed form for exponential families), converge in typically 5 to 15 iterations; final estimate uses a fresh sample` |
| 1005 | `02d928ea` | `Rule` | `Effective Sample Size Diagnostic` | `ESS = (sum w_i)**2/sum w_i**2 should be at least 1 percent of N; ESS collapse indicates a mismatched proposal; the coefficient of variation of weights estimates the chi-square divergence between proposal and target` |
| 1006 | `6b487a73` | `Rule` | `Self-Normalised Importance Sampling` | `for unnormalised targets use sum w_i f(X_i)/sum w_i with bias O(1/N) and asymptotic variance E_Q[w**2 (f - mu)**2]/(E_Q w)**2; the Renyi divergence D_2 controls the needed N (N of order exp(D_2))` |
| 1007 | `b6487ac4` | `Rule` | `Multilevel Splitting Fixed Effort` | `with levels L_0 < ... < L_m and conditional level-crossing probabilities p_j the rare probability is prod p_j estimated by N particles per level (cloning survivors); variance relative to P is about sum (1 - p_j)/(N p_j), optimal p_j near 0.2 to 0.3 per level` |
| 1008 | `caaf797c` | `Rule` | `Adaptive Multilevel Splitting (AMS)` | `choose each level as the (1 - 1/k)-quantile of the maximum of the particle trajectories and kill the lowest k particles per round (Cerou-Guyader), giving an unbiased estimator of P with relative variance about (-ln P)/N for the last-particle version and no manual level design` |
| 1009 | `52ddd440` | `Rule` | `Subset Simulation` | `estimate P(F) = prod P(F_{j+1} \| F_j) with MCMC (modified Metropolis) sampling from each conditional level at p_0 = 0.1; cost per level N evaluations, levels about log P / log p_0; estimates are biased by O(1/N) and correlated, so report the coefficient of variation with the chain autocorrelation factor` |
| 1010 | `5bd1e2ac` | `Rule` | `Importance Splitting Versus Tilting` | `splitting needs only a score function and a Markov simulator, no closed-form likelihood ratio; tilting needs the mgf; splitting is the fallback for path-dependent events on Markov chains and queues` |
| 1011 | `2a797fb1` | `Rule` | `Conditional Monte Carlo And Rao-Blackwellisation` | `replace an indicator by its conditional probability given part of the randomness (for sums of exponentials or geometrics condition on all but one term); variance never increases (law of total variance) and often drops by orders of magnitude for tail probabilities` |
| 1012 | `5d77d9b3` | `Rule` | `Control Variates` | `with a control C of known mean E[C], estimate E[Y] by mean(Y - beta (C - E C)) with beta = Cov(Y,C)/Var(C); variance factor 1 - rho**2; for counts use the Poisson or binomial surrogate with known moments` |
| 1013 | `4818399d` | `Rule` | `Antithetic And Stratified Sampling` | `antithetic pairs reduce variance for monotone integrands; stratifying a discrete input with proportional allocation never increases variance; Latin hypercube for several independent discrete inputs` |
| 1014 | `ea4066cf` | `Rule` | `Quasi-Monte Carlo For Discrete Problems` | `map Sobol or Halton points through inverse cdfs; error O((log N)**d/N) for smooth d-dimensional functionals but loses the benefit for indicator functions of rare events (discontinuities give O(N**(-1/2 - 1/(2d))))` |
| 1015 | `1dab82e1` | `Rule` | `Splitting And Tilting For Gambler Ruin Type Events` | `for walks with negative drift the ruin-probability tilt is the conjugate walk with p and q exchanged (Lundberg), giving the exact unbiased estimator with weight (q/p)**(S_T) equal to a constant, i.e. zero variance` |
| 1016 | `c599afde` | `Rule` | `Cost Table For Rare Event Estimators` | `plain Monte Carlo cost 1/(P eps**2); exponential tilting 1/eps**2 with bounded relative error; cross-entropy 1/eps**2 plus tuning iterations; splitting (ln(1/P))**2/eps**2 times effort constant; subset simulation (ln(1/P))**2/eps**2 times autocorrelation factor` |


#### P17.C05 MCMC And Perfect Sampling With Diagnostics  (leaves 1017..1039, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1017 | `0a07dc94` | `Rule` | `Metropolis-Hastings Tuning` | `random-walk proposals have optimal acceptance about 0.234 in high dimensions (Roberts-Gelman-Gilks) and 0.44 in one dimension, with proposal scale 2.38/sqrt(d) times target scale; discrete targets use symmetric moves on the lattice and the same acceptance heuristics` |
| 1018 | `8ed6a9f9` | `Rule` | `Gibbs And Block Gibbs Scans` | `update strongly correlated coordinates jointly; random scan is reversible, systematic scan is not but has the same stationary law; collapsed sampling integrates out nuisance parameters for faster mixing` |
| 1019 | `9f35f014` | `Rule` | `Glauber And Swendsen-Wang For Spin Systems` | `single-spin Glauber mixes in O(n log n) at high temperature and exponentially slowly near and below criticality on the complete graph; the Swendsen-Wang and Wolff cluster updates remove critical slowing down on lattices (dynamic exponent z about 0.2 to 0.5 in 2D) but not on frustrated models` |
| 1020 | `886ff459` | `Rule` | `Parallel Tempering` | `run replicas at inverse temperatures beta_1 < ... < beta_m and swap neighbours with probability min(1, exp((beta_i - beta_j)(E_i - E_j))); the temperature ladder is spaced so swap acceptance is near 0.2 to 0.4, number of replicas of order sqrt(heat capacity); fixes multimodality at cost m` |
| 1021 | `84e7ea17` | `Rule` | `Wang-Landau And Multicanonical Sampling: estimate the density of states g(E) adaptively with a flat-histogram rule and a modification factor f` | `sqrt(f); error saturates at about sqrt(ln f) so use 1/t schedules for convergence` |
| 1022 | `4891854e` | `Rule` | `Pseudo-Marginal And Exact-Approximate MCMC` | `replacing the likelihood by an unbiased nonnegative estimate keeps the target exactly invariant (Andrieu-Roberts) provided the estimator variance is O(1) (log-likelihood variance about 1.7 at the optimum)` |
| 1023 | `aabc068c` | `Rule` | `Burn-In And Initialisation` | `discard a transient guided by the relaxation time rather than a fixed 10 percent; start from several overdispersed points; for exact initial law use a perfect sampler or a stationary draw from a short-run pilot` |
| 1024 | `57a0c2f4` | `Rule` | `Gelman-Rubin R-hat` | `with m chains of length n, W the mean within-chain variance and B/n the between-chain variance of means, R-hat = sqrt(((n-1)/n W + B/n)/W); split chains and use rank normalisation (Vehtari et al. 2021) and require R-hat < 1.01` |
| 1025 | `667c79c4` | `Rule` | `Effective Sample Size And Integrated Autocorrelation` | `ESS = N/(1 + 2 sum_k rho_k) with a Geyer initial positive sequence truncation, asymptotic variance sigma_as**2 = Var_pi(f) (1 + 2 sum rho_k); report the Monte Carlo standard error sqrt(sigma_as**2/N) not sqrt(Var/N)` |
| 1026 | `bcaa1880` | `Rule` | `Batch Means And Spectral Variance Estimators` | `batch means with batch size about N**(1/2) or N**(1/3) estimate sigma_as**2 consistently with rate N**(-1/6) to N**(-1/3); overlapping batch means reduce variance by one third; initial sequence estimators are conservative for reversible chains` |
| 1027 | `58521196` | `Rule` | `Fixed-Width Stopping Rule` | `stop when the half-width t_alpha sigma_hat/sqrt(N) falls below the target (Jones-Haran-Caffo-Neath); simultaneous relative-standard-deviation rules control multivariate error` |
| 1028 | `d099bdf7` | `Rule` | `Geweke And Heidelberger-Welch Tests` | `compare the first 10 percent with the last 50 percent by a spectral z-score; stationarity tests detect drift but cannot prove convergence, only certify its absence` |
| 1029 | `0c7c0531` | `Rule` | `Mixing Time Estimation By Coupling Experiments` | `run two copies from extreme states with a coupling (grand coupling for monotone systems) and take the 0.75 quantile of coalescence times; gives an upper bound on t_mix(1/4) up to constant; rigorous bounds need path coupling or the contraction condition` |
| 1030 | `b3ab2d50` | `Rule` | `Spectral Gap Estimation` | `estimate the second eigenvalue of a reversible chain by power iteration on a deflated operator or via the autocorrelation decay rate of a slow test function; the relaxation time t_rel = 1/(1 - lambda_2) controls autocorrelation of every L2 function` |
| 1031 | `145a2b38` | `Rule` | `Coupling From The Past (Propp-Wilson)` | `run the chain from time -T with common random maps f_t for increasing T = 1, 2, 4, ... until the composition F_(-T..0) is constant; output is exactly stationary (not biased by burn-in); expected number of steps is at most 2 E[coalescence time] times the doubling overhead (2 to 4)` |
| 1032 | `bea9c48c` | `Rule` | `Monotone Coupling From The Past` | `for a monotone chain with extremal states s_min and s_max only the two trajectories started at s_min and s_max need be tracked; coalescence of the two sandwiches all states; applied to Ising, random-cluster, permutations and queueing with cost O(number of chains steps) per sample` |
| 1033 | `dfea57d1` | `Rule` | `Dominated CFTP And Read-Once CFTP` | `dominated CFTP handles infinite or unbounded state spaces by a dominating process run backwards (Kendall); read-once CFTP (Wilson) uses forward simulation in blocks with O(1) memory and stops by a verification event` |
| 1034 | `69cd3be5` | `Rule` | `Fill Algorithm` | `an interruptible perfect sampler that decouples the output from the running time by sampling the path conditionally on coalescence (Fill 1998); avoids the bias of impatient CFTP users who abort long runs` |
| 1035 | `a7699c79` | `Rule` | `Perfect Sampling Failure Modes` | `restarting with fresh randomness instead of reusing the past maps produces bias; aborting runs longer than a cutoff biases the output; coalescence time is the mixing-time analogue, exponential in torpid regimes; verify exactness by chi-square on a small instance where pi is known` |
| 1036 | `0eb6c2d6` | `Rule` | `Unbiased MCMC With Couplings` | `run two coupled chains offset by one lag until they meet at time tau and form the telescoping estimator H = f(X_k) + sum_(t=k+1..tau-1) (f(X_t) - f(Y_(t-1))) (Jacob-O'Leary-Atchade) which is unbiased and embarrassingly parallel; finite variance if tau has a geometric tail` |
| 1037 | `1ea0dd55` | `Rule` | `Wilson Algorithm For Random Spanning Trees` | `uniform spanning tree by loop-erased walks with expected steps equal to mean commute time, O(n) to O(n**3); generalises to exact sampling of determinantal and weighted trees` |
| 1038 | `b9084d81` | `Rule` | `Exact Sampling Of Discrete Gaussian And Laplace Noise` | `use the integer-only Bernoulli(exp(-gamma)) subroutines and discrete Laplace proposals so the output has no floating-point leakage (privacy-critical samplers); expected O(1) iterations` |
| 1039 | `3657a413` | `Rule` | `Importance Resampling And Particle Filters For Discrete State Spaces` | `sequential importance resampling with ESS threshold N/2 and systematic resampling (variance below multinomial resampling) gives unbiased likelihood estimates; error of order 1/sqrt(N) uniform in time under mixing assumptions` |


#### P17.C06 Markov Chain Numerical Linear Algebra And Certification  (leaves 1040..1061, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1040 | `dce24488` | `Rule` | `GTH Algorithm For Stationary Vectors` | `Grassmann-Taksar-Heyman eliminates states with subtraction-free updates (diagonals computed as sums of off-diagonal entries), cost O(s**3) and componentwise high relative accuracy even for nearly decomposable chains; reproduced pi = (1/4, 3/8, 3/8) exactly on the three-state example` |
| 1041 | `137226ca` | `Rule` | `Power Iteration And Lazy Chains` | `iterate x P; convergence factor \|lambda_2\| per step, fails for periodic chains (lambda = -1) so use (P + I)/2; stop when the l1 residual \|\|x P - x\|\| is below tol times the gap estimate` |
| 1042 | `86adae9d` | `Rule` | `Krylov And Sparse Stationary Solvers` | `solve (I - P**T) x = 0 with normalisation by GMRES or BiCGStab with ILU preconditioner, or by Arnoldi for the unit eigenvalue; cost O(nnz) per iteration; conditioning of the stationary problem is governed by the group inverse norm` |
| 1043 | `5f6df190` | `Rule` | `Aggregation-Disaggregation And Multigrid` | `iterative aggregation-disaggregation (Koury-McAllister-Stewart) accelerates nearly completely decomposable chains by solving a coarse chain on aggregated states with convergence factor tied to the coupling strength epsilon, not to the slow mixing` |
| 1044 | `e407efee` | `Rule` | `Perturbation Bounds For Stationary Vectors` | `the stationary vector changes by \|\|pi~ - pi\|\|_1 <= kappa \|\|E\|\|_inf with condition number kappa = max_(i,j) \|(Z_ij)\| or 1/(2 (1 - tau_1)) with tau_1 the Dobrushin coefficient; mean first passage times are the sensitivity currency (Meyer, Seneta)` |
| 1045 | `eead20b8` | `Rule` | `Uniformisation For Continuous-Time Chains` | `e**(tQ) v = sum_k Poisson(q t; k) (I + Q/q)**k v with q >= max exit rate; truncate at the Fox-Glynn window with error below eps; cost O(nnz q t) and unconditionally stable (all terms nonnegative); for stiff chains use Krylov exponentials (Expokit)` |
| 1046 | `24a3fa6c` | `Rule` | `Absorption Probabilities And Hitting Times Via Linear Systems` | `solve (I - Q) h = 1 or (I - Q) b = r sparsely; for nearly-decomposable transient blocks use GTH-style state reduction; condition number of I - Q is about the largest expected absorption time` |
| 1047 | `f1bd3a84` | `Rule` | `Matrix Power By Squaring And Spectral Decomposition` | `P**t via O(s**3 log t) repeated squaring or via diagonalisation with O(s**3) setup and O(s) per entry; for reversible chains symmetrise D**(1/2) P D**(-1/2) and use a symmetric eigensolver for stable eigenvalues` |
| 1048 | `84ec19da` | `Rule` | `Exact Rational Verification Of Chains` | `stationary vectors, hitting times and fundamental matrices of small chains are exact with fraction arithmetic (all hitting-time tables of this catalogue are computed this way); denominators grow like s log s bits so use for s up to a few hundred` |
| 1049 | `2dd6c299` | `Rule` | `Lumping And State-Space Reduction` | `exploit symmetries (orbit chains, Hamming weight for hypercube, partition counts for urn models) to reduce an exponential state space to polynomial before any numerical solve; verify strong lumpability by checking row-block sums are constant` |
| 1050 | `6b647d0f` | `Rule` | `Spectral Certificate Of Mixing` | `lower and upper bounds t_mix in [(t_rel - 1) ln(1/(2 eps)), t_rel ln(1/(eps pi_min))] (reversible chains); the gap is computed to certified precision by interval Lanczos or Sturm sequences for tridiagonal birth-death chains` |
| 1051 | `d388ad39` | `Rule` | `Birth-Death Chain Exact Methods` | `stationary law by the product formula, hitting times by two-sided recursions in O(s), eigenvalues of the tridiagonal Jacobi matrix by bisection with Sturm counts; numerically stable and rigorous, the fallback for any one-dimensional chain` |
| 1052 | `505965e3` | `Rule` | `Canonical Paths And Conductance Certificates` | `certify a spectral gap lower bound 1/rho via explicit canonical paths (Diaconis-Stroock, Sinclair) or Cheeger conductance with bottleneck search over cuts (NP-hard in general; use sweep cuts of the second eigenvector with the Cheeger guarantee Phi <= sqrt(2 gamma))` |
| 1053 | `2b0e9de0` | `Rule` | `Concentration Bound Selection Guide` | `with variance known and summands bounded use Bennett or Bernstein; Bernoulli near the boundary use the KL Chernoff form which is never worse than Hoeffding (D >= 2 t**2); adaptivity or dependence use Azuma-Freedman or McDiarmid; heavy tails use truncation plus Bernstein, median-of-means or Catoni; computed example (Binomial(1000,0.01) >= 30) exact 2.06e-7, KL Chernoff 1.9e-6, Bernstein 5.7e-6, Hoeffding 0.45` |
| 1054 | `e331dc82` | `Rule` | `Median-Of-Means And Catoni Estimators` | `split N samples into k = ceil(8 ln(1/delta)) blocks and take the median of block means to achieve error sigma sqrt(ln(1/delta)/N) with probability 1 - delta under only a finite variance (sub-Gaussian-type confidence)` |
| 1055 | `8ac84073` | `Rule` | `Union Bound Budgeting` | `for M simultaneous events allocate delta/M each (inflating ln(1/delta) by ln M); chaining and Gaussian-process arguments or Bonferroni-Holm give sharper simultaneous bands when events are correlated` |
| 1056 | `ddea402d` | `Rule` | `Exact Binomial Confidence Intervals` | `Clopper-Pearson from the Beta quantiles is guaranteed conservative; Wilson and Jeffreys intervals have near-nominal average coverage; Hoeffding-width intervals are guaranteed but wide by factor about 2 for small p` |
| 1057 | `1fe99fc7` | `Rule` | `Exact Tests By Network And Monte Carlo Methods` | `exact p-values for r x c tables (network algorithm of Mehta-Patel) are feasible up to moderate totals; beyond that use Metropolis sampling on the fibre of the table (Diaconis-Sturmfels Markov bases) or the double saddlepoint with relative error O(1/n)` |
| 1058 | `25c0e842` | `Rule` | `Fast Samplers For Repeated Draws` | `alias tables give O(1) per draw after O(n) setup (Vose); use FLDR or Knuth-Yao when random bits are the cost, Fenwick trees for dynamic weights, Gumbel-top-k for sampling without replacement in parallel, Philox or Threefry counters for reproducible streams (Exact Sampling Algorithms)` |
| 1059 | `91f8d181` | `Rule` | `Rejection-Inversion For Zipf Type Laws` | `Hormann-Derflinger rejection-inversion samples monotone discrete densities with O(1) expected time and no table, acceptance probability above 0.9 on typical Zipf parameters; use alias when the draw count exceeds the setup cost n` |
| 1060 | `35d92a85` | `Rule` | `Lower-Bound Certificates For Estimators` | `Fano and Le Cam two-point methods (TV or chi-square between two hypotheses) give minimax lower bounds on estimation error; match with an upper bound to certify optimality of a method (Entropy part)` |
| 1061 | `8249c1ee` | `Rule` | `Interval And Validated Bounds For Probabilities` | `bound sums of nonnegative terms by monotone envelopes (geometric tails with explicit ratio) with outward-rounded interval arithmetic; certify tail sums of pmfs by P(X >= k) <= P(k) / (1 - r) with r the ratio bound at k` |


#### P17.C07 Additional Fallback Methods For Distributions, Chains And Information Measures  (leaves 1062..1073, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1062 | `fbf45bcf` | `Rule` | `Recursive Pmf Evaluation For Mixed And Compound Laws` | `when no closed form exists, evaluate pmfs by the Panjer (a,b,0/1) recursion at O(n**2) or by FFT of the pgf at O(n log n), with exponential tilting of the pgf to keep the relative error of tail probabilities small` |
| 1063 | `7bd3b2d3` | `Rule` | `Exact Poisson-Binomial And Occupancy Tails By Dynamic Programming` | `P(S = k) for independent Bernoulli(p_i) by the O(n k) convolution recursion or the DFT-CF method (Hong) at O(n log n) for all k; for occupancy and coupon problems use the inclusion-exclusion sum only with high precision since alternating terms cancel catastrophically` |
| 1064 | `3701f033` | `Rule` | `Truncated Series Certificates For Heavy-Tailed Laws` | `for zeta, Yule-Simon and Zipf-type laws sum the pmf to K and bound the remainder by an integral comparison (sum_(k>K) k**(-s) <= K**(1-s)/(s-1)); Euler-Maclaurin gives the sharp tail with relative error O(K**(-2))` |
| 1065 | `16b3a475` | `Rule` | `Saddlepoint With Lattice Correction For Counts` | `for sums of lattice variables use the Daniels saddlepoint pmf and the lattice (Esscher-type) tail correction in the Lugannani-Rice formula, with relative error O(1/n) uniformly over large deviation ranges` |
| 1066 | `3b65be7a` | `Rule` | `Stationary Distribution Of Large Chains By Aggregation` | `use iterative aggregation-disaggregation (Takahashi, Koury-McAllister-Stewart) for nearly completely decomposable chains, with convergence factor governed by the coupling strength epsilon, and GTH elimination for exact stationary vectors without subtraction error` |
| 1067 | `ff388433` | `Rule` | `Hitting Time And Absorption Computation By Sparse Solvers` | `solve (I - Q) t = 1 by preconditioned Krylov (GMRES, BiCGSTAB) with ILU preconditioning for large sparse chains; for nearly uncoupled states use the Grassmann-Taksar-Heyman form, and for rare absorption use importance splitting with fixed effort` |
| 1068 | `2cf85a0b` | `Rule` | `Cutoff And Mixing Time Estimation From Spectra` | `estimate t_mix from the relaxation time via Lanczos on the symmetrised chain D**(1/2) P D**(-1/2) at O(m) per matvec, and certify with the Wilson coupling or the Dirichlet-form comparison; the bounds can differ by a ln(1/pi_min) factor, so report both` |
| 1069 | `6dc0d73d` | `Rule` | `Coupling From The Past For Monotone Chains` | `exact stationary samples from monotone chains (Ising, bounded-degree lattice gases) via Propp-Wilson with doubling start times, expected cost within a logarithmic factor of the mixing time and no bias, avoiding burn-in diagnostics` |
| 1070 | `5cd7f7bf` | `Rule` | `Parallel Walk Simulation And Variance Reduction` | `antithetic and common-random-number coupling reduce the variance of hitting-time estimates; regenerative and splitting estimators give confidence intervals from independent cycles, with batch-means standard errors needing at least 30 batches of length several t_mix` |
| 1071 | `ba8764a5` | `Rule` | `Entropy And Divergence Estimation From Samples` | `plug-in entropy has bias -(K-1)/(2n) (Miller-Madow correction adds it back), Chao-Shen and Valiant-Valiant estimators handle undersampled alphabets (sample size n/log n suffices for K symbols), and bootstrap or jackknife intervals quantify the error` |
| 1072 | `866c946d` | `Rule` | `Large Deviation Probability By Exponential Tilting And Types` | `P(empirical type in E) via the Sanov rate with the polynomial prefactor from the Bahadur-Rao local expansion; tilt by the dual parameter found by Newton iteration on the log-moment generating function, certified by the Chernoff upper bound` |
| 1073 | `84c3a74f` | `Rule` | `Certified Bounds For Discrete Concentration Constants` | `bound tails by the minimum over a grid of Chernoff parameters, verify monotonicity of the exponent on the grid (convex function so grid plus Lipschitz bound is a rigorous interval), and compare against the exact binomial or Poisson tail computed by the regularised incomplete beta or gamma function` |


# 17. REGENERATION
Rebuild `.vdprob` from `discrete-probability.md` whenever the embedded SHA-256 (§16.3) changes.
