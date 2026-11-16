# COMBINATORICS TREE CONTAINER — `CombTree` (`$std::tree::comb`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `combinatorics.md`

- **NOTE**: New **sub-namespace member** `$std::tree::comb` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1504 entries** of [`combinatorics.md`](./combinatorics.md) (807 table rows + 697 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16441..E16448` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"combinatorics: counting, enumeration, extremal results, designs and counting fallbacks"*

```mermaid
flowchart LR
    CAT["combinatorics.md<br/>(1504 entries)"] --> BLD["CombTreeBuilder"] --> V[".vcomb (mmap, CRC32C)"] --> TREE["CombTree"] --> EMIT["CombEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **16 Parts**, **70 Chapters**, **125 Groups**, **1504 Leaves** (697 rules + 807 rows), **212 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **26208 B (~25.6 KiB)**; Cold (Tier 4) = 16N: 24064 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: CombLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: CombBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: CombLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vcomb` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`CombEpochGuard`); `.vcomb` magic `"VCOMB"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16441..E16448`)
```vetra
$struct: $state_combtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_combtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_combtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_combtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_combtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_combtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_combtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "comb_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_combtree_empty;
    $transition: ($from <- &$state_combtree_empty,          $to <- &$state_combtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_combtree_ingesting; }
    $transition: ($from <- &$state_combtree_ingesting,      $to <- &$state_combtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_combtree_canonicalizing; }
    $transition: ($from <- &$state_combtree_canonicalizing, $to <- &$state_combtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_combtree_phf_building; }
    $transition: ($from <- &$state_combtree_phf_building,   $to <- &$state_combtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_combtree_frozen_ready; }
    $transition: ($from <- &$state_combtree_empty,          $to <- &$state_combtree_mmap_readonly,  $guard <- (vcomb_opened == true))            { $current_state <- &$state_combtree_mmap_readonly; }
    $transition: ($from <- &$state_combtree_mmap_readonly,  $to <- &$state_combtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_combtree_corrupted; }
}
$struct: CombRuleNotFound        { u32 code <- 16441u; str error_id <- "E16441"; str head; str message; }
$struct: CombOutsideValidity     { u32 code <- 16442u; str error_id <- "E16442"; u32 leaf; str validity_note; str message; }
$struct: CombCatalogCorruptError { u32 code <- 16448u; str error_id <- "E16448"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { CombLeafHot, CombBranchRecord, CombLeafCold,
               $state_combtree_empty, $state_combtree_ingesting, $state_combtree_canonicalizing, $state_combtree_phf_building, $state_combtree_frozen_ready, $state_combtree_mmap_readonly, $state_combtree_corrupted,
               CombRuleNotFound, CombOutsideValidity, CombCatalogCorruptError },
    $stmac:  { comb_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`combinatorics.md`](./combinatorics.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **COUNTING PRINCIPLES, PERMUTATIONS AND COMBINATIONS** | 0 | 156 | 156 |
| P01.C01 | Basic Counting Principles | 0 | 15 | 15 |
| P01.C02 | Twelvefold Way | 15 | 27 | 12 |
| P01.C03 | Factorials, Falling and Rising Factorials | 27 | 40 | 13 |
| P01.C04 | Permutations and Arrangements | 40 | 54 | 14 |
| P01.C05 | Combinations and Binomial Coefficient Basics | 54 | 93 | 39 |
| P01.C06 | Multisets, Subsets and Restricted Selections | 93 | 108 | 15 |
| P01.C07 | Multinomial Coefficients and Theorem | 108 | 119 | 11 |
| P01.C08 | Pascal Triangle Rows | 119 | 143 | 24 |
| P01.C09 | Gaussian Binomial Coefficients (q-Binomials) | 143 | 156 | 13 |
| **P02** | **INCLUSION-EXCLUSION, DERANGEMENTS AND RESTRICTED PERMUTATIONS** | 156 | 207 | 51 |
| P02.C01 | Inclusion-Exclusion Principle | 156 | 175 | 19 |
| P02.C02 | Derangement Recurrences and Closed Forms | 175 | 188 | 13 |
| P02.C03 | Rencontres Triangle | 188 | 199 | 11 |
| P02.C04 | Rook Polynomials, Menage Numbers and Permanent Counts | 199 | 207 | 8 |
| **P03** | **STIRLING, BELL, LAH AND RELATED NUMBERS** | 207 | 313 | 106 |
| P03.C01 | Stirling Numbers of the Second Kind - Definitions and Identities | 207 | 235 | 28 |
| P03.C02 | Bell Numbers and Relatives | 235 | 254 | 19 |
| P03.C03 | Stirling and Lah Triangles | 254 | 302 | 48 |
| P03.C04 | Bell, Fubini and Related Sequences | 302 | 313 | 11 |
| **P04** | **CATALAN, SCHROEDER, MOTZKIN AND LATTICE-PATH NUMBER FAMILIES** | 313 | 416 | 103 |
| P04.C01 | Catalan Numbers - Definitions and Interpretations | 313 | 335 | 22 |
| P04.C02 | Schroeder, Motzkin, Delannoy and Related Path Numbers | 335 | 352 | 17 |
| P04.C03 | Path Number Triangles | 352 | 402 | 50 |
| P04.C04 | Catalan-Family Sequences | 402 | 416 | 14 |
| **P05** | **PARTITIONS AND COMPOSITIONS** | 416 | 483 | 67 |
| P05.C01 | Integer Partitions - Counting and Generating Functions | 416 | 439 | 23 |
| P05.C02 | Compositions | 439 | 451 | 12 |
| P05.C03 | Partition Tables | 451 | 483 | 32 |
| **P06** | **BURNSIDE, POLYA ENUMERATION, NECKLACES AND CYCLIC STRUCTURES** | 483 | 513 | 30 |
| P06.C01 | Burnside Lemma and Polya Enumeration Theorem | 483 | 501 | 18 |
| P06.C02 | Necklaces, Bracelets, Lyndon Words and de Bruijn Sequences | 501 | 513 | 12 |
| **P07** | **PERMUTATION STATISTICS, PATTERNS AND YOUNG TABLEAUX** | 513 | 642 | 129 |
| P07.C01 | Descents, Excedances and Eulerian Numbers | 513 | 524 | 11 |
| P07.C02 | Eulerian and Mahonian Triangles | 524 | 551 | 27 |
| P07.C03 | Inversions, Major Index and Other Statistics | 551 | 564 | 13 |
| P07.C04 | Pattern Containment and Avoidance | 564 | 573 | 9 |
| P07.C05 | Young Tableaux, Hook Length Formula and RSK | 573 | 590 | 17 |
| P07.C06 | Tableau and Pattern Tables | 590 | 620 | 30 |
| P07.C07 | Signed Permutations and Type B Statistics | 620 | 624 | 4 |
| P07.C08 | Pattern Avoidance Tables | 624 | 642 | 18 |
| **P08** | **MATCHINGS, TILINGS, TREES AND ALTERNATING SIGN MATRICES** | 642 | 676 | 34 |
| P08.C01 | Matchings and Perfect Matchings | 642 | 656 | 14 |
| P08.C02 | Domino Tilings and Dimers | 656 | 667 | 11 |
| P08.C03 | Alternating Sign Matrices and Labelled Trees | 667 | 676 | 9 |
| **P09** | **RAMSEY THEORY, TURAN-TYPE EXTREMAL GRAPH THEORY AND ARITHMETIC RAMSEY RESULTS** | 676 | 719 | 43 |
| P09.C01 | Ramsey Numbers - Theorem, Recurrences and Bounds | 676 | 694 | 18 |
| P09.C02 | Turan Theory and Extremal Graph Numbers | 694 | 708 | 14 |
| P09.C03 | Schur, van der Waerden, Szemeredi and Related Arithmetic Ramsey Results | 708 | 719 | 11 |
| **P10** | **EXTREMAL SET THEORY AND SET SYSTEMS** | 719 | 741 | 22 |
| P10.C01 | Antichains, Chains and Intersecting Families | 719 | 741 | 22 |
| **P11** | **BLOCK DESIGNS, FINITE GEOMETRIES, LATIN SQUARES AND HADAMARD MATRICES** | 741 | 789 | 48 |
| P11.C01 | Block Designs and Steiner Systems | 741 | 757 | 16 |
| P11.C02 | Projective and Affine Planes, Finite Geometry | 757 | 767 | 10 |
| P11.C03 | Latin Squares and Mutually Orthogonal Latin Squares | 767 | 780 | 13 |
| P11.C04 | Hadamard Matrices and Conference Matrices | 780 | 789 | 9 |
| **P12** | **THE PROBABILISTIC METHOD** | 789 | 815 | 26 |
| P12.C01 | First Moment, Linearity of Expectation and Alteration | 789 | 802 | 13 |
| P12.C02 | Second Moment, Local Lemma and Concentration | 802 | 815 | 13 |
| **P13** | **ENUMERATION TABLES AND RECREATIONAL COUNTING** | 815 | 1330 | 515 |
| P13.C01 | Enumeration Tables of Structures | 815 | 840 | 25 |
| P13.C02 | Recreational and Algorithmic Enumeration | 840 | 855 | 15 |
| P13.C03 | Exact Values of Counting Sequences Beyond the First Terms | 855 | 1144 | 289 |
| P13.C04 | Further Triangles and Large Rows | 1144 | 1194 | 50 |
| P13.C05 | q-Binomial and Necklace Tables | 1194 | 1227 | 33 |
| P13.C06 | Symmetric Design Parameters | 1227 | 1232 | 5 |
| P13.C07 | Extended Triangles and Arrays | 1232 | 1296 | 64 |
| P13.C08 | Mappings, Functional Graphs and Idempotent Functions | 1296 | 1304 | 8 |
| P13.C09 | Cycle-Restricted Permutations and Word Tables | 1304 | 1330 | 26 |
| **P14** | **ADDITIONAL IDENTITIES, LEMMAS AND COUNTING PRINCIPLES** | 1330 | 1354 | 24 |
| P14.C01 | Additional Identities for Stirling, Eulerian, Catalan and Related Numbers | 1330 | 1344 | 14 |
| P14.C02 | Lemmas and Principles - Reflection, Cycle Lemma, Lindstrom-Gessel-Viennot and BEST | 1344 | 1354 | 10 |
| **P15** | **COMBINATORICS ON WORDS, PATTERN-AVOIDING WORDS AND CLASSICAL COUNTING TABLES** | 1354 | 1388 | 34 |
| P15.C01 | Words Avoiding a Pattern and Combinatorics on Words | 1354 | 1364 | 10 |
| P15.C02 | Contingency Tables, Birkhoff Polytope Lattice Points and Cards | 1364 | 1369 | 5 |
| P15.C03 | Classical Counting Tables | 1369 | 1388 | 19 |
| **P16** | **FALLBACK AND APPROXIMATION METHODS: COMBINATORICS** | 1388 | 1504 | 116 |
| P16.C01 | Fallback Diagnosis - When Exact Counting Fails | 1388 | 1399 | 11 |
| P16.C02 | Exact Methods Beyond Brute Force - Profiles, Subsets and Planar Structure | 1399 | 1419 | 20 |
| P16.C03 | Asymptotic and Analytic Approximation of Counts | 1419 | 1434 | 15 |
| P16.C04 | Monte Carlo, Importance Sampling and the Knuth Estimator | 1434 | 1447 | 13 |
| P16.C05 | MCMC Counting and the Theory of Approximate Counting | 1447 | 1461 | 14 |
| P16.C06 | Model Counting, SAT and Knowledge Compilation | 1461 | 1471 | 10 |
| P16.C07 | Series Extrapolation, Bounds, Certification and Failure Modes | 1471 | 1481 | 10 |
| P16.C08 | Further Exact Algorithms and Exact Samplers for Counting | 1481 | 1496 | 15 |
| P16.C09 | Tutte Polynomial Evaluations of K4 | 1496 | 1504 | 8 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `combinatorics.md`, 1866 lines, SHA-256 `f36edd5e340a7971a0d1f5adbf5bfe6b34e9b0783476cc7d288809cc41e330a7` |
| Table rows parsed | 807 |
| Rule lines parsed | 697 |
| **Leaves emitted below** | **1504** |
| Source pipe-lines accounted for | 925 = 807 rows + 697 rule rows + 21 header rows + 21 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1504 of 1504 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — COUNTING PRINCIPLES, PERMUTATIONS AND COMBINATIONS  (leaves 0..155)


#### P01.C01 Basic Counting Principles  (leaves 0..14, 15 leaves)

> Scope: Exhaustive discrete-mathematics catalog of combinatorics: counting principles (sum, product, bijection, double counting, pigeonhole) and the twelvefold way, factorials, falling and rising factorials, permutations, circular and multiset arrangements, cycle types, combinations and multisets, binomial and multinomial coefficients and identities (Vandermonde, hockey stick, Lucas, Kummer, Dixon, Franel, Abel, Hagen-Rothe), Gaussian binomials and subspace counts, inclusion-exclusion and Bonferroni, derangements, rencontres, rook polynomials, menage numbers and permanents, Stirling numbers of both kinds, Lah, Bell, Fubini and set-partition families, Catalan, Narayana, Schroeder, Motzkin, Riordan, Fine, Delannoy and Baxter numbers with lattice-path interpretations, integer partitions (Euler, Rogers-Ramanujan, Hardy-Ramanujan-Rademacher, Ramanujan congruences) and compositions, plane partitions, Burnside and Polya counting, necklaces, bracelets, Lyndon words and de Bruijn sequences, permutation statistics (inversions, descents, major index, Eulerian and Mahonian numbers, records, longest increasing subsequences), pattern avoidance and Wilf classes, Young tableaux, hook length formula, RSK, Greene and Schensted theorems, matchings, permanents, domino and lozenge tilings, Kasteleyn, alternating sign matrices, labelled and unlabelled trees, Ramsey theory (graph, multicolour, hypergraph, Erdos-Szekeres), Turan and Zarankiewicz extremal graph theory, Schur, van der Waerden, Szemeredi and cap-set results, extremal set theory (Sperner, LYM, Erdos-Ko-Rado, Kruskal-Katona, Frankl-Wilson, Sauer-Shelah, Bollobas), block designs, Steiner systems, projective and affine planes, Latin squares and orthogonal arrays, Hadamard and conference matrices, the probabilistic method (first and second moment, Lovasz local lemma, concentration, Moser-Tardos), combinatorics on words and pattern-avoiding words (Guibas-Odlyzko), mappings and functional graphs, classical counting tables and exact value tables of counting sequences, and a final part of fallback and approximation methods for counting problems that cannot be solved exactly (transfer matrices and profile dynamic programming, subset convolution, Kasteleyn and Pfaffian methods, permanent algorithms, saddle point and singularity analysis, Knuth estimator and sequential importance sampling, MCMC and FPRAS, hashing-based approximate model counting, #SAT, d-DNNF and BDD knowledge compilation, series extrapolation, bounds and failure diagnostics).

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `602620d7` | `Rule` | `Rule of Sum: \|A union B\|` | `\|A\| + \|B\| for disjoint finite sets; for pairwise disjoint A_1..A_m the size of the union is sum \|A_i\|` |
| 1 | `4a834855` | `Rule` | `Rule of Product: \|A_1 x ... x A_m\|` | `prod \|A_i\|; a task done in m successive stages with n_i choices at stage i (independent of earlier choices) has n_1*...*n_m outcomes` |
| 2 | `0b7d6950` | `Rule` | `Rule of Division: if a map f: A` | `B is exactly d-to-1 then \|A\| -> d*\|B\|; used for ordered-to-unordered counts such as C(n,k) = n!/(k!*(n-k)!) and circular arrangements (n-1)!` |
| 3 | `4947b0ef` | `Rule` | `Bijection Principle: a bijection f: A` | `B gives \|A\| = \|B\|; a bijective proof of an identity exhibits sets counted by both sides` |
| 4 | `74053aba` | `Rule` | `Complement Principle: \|A\|` | `\|U\| - \|U minus A\| for A subset of a finite universe U; counts 'at least one' as total minus 'none'` |
| 5 | `94d8b783` | `Rule` | `Pigeonhole Principle` | `a function from an (n+1)-set to an n-set is not injective; generalised: m objects in n boxes force a box with at least ceil(m/n) objects` |
| 6 | `8163a0ad` | `Rule` | `Divisible Subset Sum` | `among any n integers some nonempty subset (in fact some block of consecutive terms) has sum divisible by n (pigeonhole on the n partial sums mod n, with the empty sum included)` |
| 7 | `604d7435` | `Rule` | `Pigeonhole in 1..2n` | `any n+1 numbers chosen from {1,...,2n} contain two that are coprime (consecutive pair) and two with one dividing the other (write x = 2**e * odd, n odd parts)` |
| 8 | `2a332f74` | `Rule` | `Handshake Lemma: sum_(v) deg(v)` | `2*e(G) for a finite graph; hence the number of odd-degree vertices is even (double counting of incident vertex-edge pairs)` |
| 9 | `7c452225` | `Rule` | `Double Counting Principle: if a finite incidence relation R subset A x B is counted by rows and by columns then sum_(a in A) r(a)` | `sum_(b in B) c(b); example sum_(k=0..n) k*C(n,k) -> n*2**(n-1)` |
| 10 | `053ecb0e` | `Rule` | `Dirichlet Box Principle for Reals` | `for real alpha and integer N >= 1 there are integers 1 <= q <= N and p with \|q*alpha - p\| < 1/N (Dirichlet approximation, pigeonhole on fractional parts {k*alpha}, k = 0..N)` |
| 11 | `a619ca6d` | `Rule` | `Subsets of a Finite Set: number of subsets of an n-set` | `2**n; number of subsets of even size -> 2**(n-1) for n >= 1; number of k-subsets -> C(n,k)` |
| 12 | `9a34f81e` | `Rule` | `Counting Functions: functions from an m-set to an n-set` | `n**m; injections -> n!/(n-m)!; bijections (m = n) -> n!; surjections -> n!*S(m,n) = sum_(j=0..n) (-1)**j*C(n,j)*(n-j)**m` |
| 13 | `15d4925b` | `Rule` | `Multiplication Principle with Dependent Stages` | `if stage i has n_i(x_1..x_(i-1)) choices depending on earlier choices only through their count (constant per stage) the product formula holds; otherwise sum over branches (decision tree leaf count)` |
| 14 | `fee9f15a` | `Rule` | `Counting Divisors by Product Rule: number of divisors of n = p_1**a_1*...*p_r**a_r` | `(a_1+1)*...*(a_r+1); the number of ordered factorisations n = x*y equals this value` |


#### P01.C02 Twelvefold Way  (leaves 15..26, 12 leaves)

| ord | key | kind | expression | number of ways, formula |
|---:|:---|:---|:---|:---|
| | | | **Labelled balls** | |
| 15 | `6803bfdc` | `Row` | `labelled boxes, any number per box` | `k**n` |
| 16 | `e6bf7749` | `Row` | `labelled boxes, at most one per box` | `n!/(n-k)! = (k)_n falling factorial (0 if n > k)` |
| 17 | `cb7f65b3` | `Row` | `labelled boxes, at least one per box` | `k!*S(n,k) = sum_(j=0..k) (-1)**j*C(k,j)*(k-j)**n` |
| 18 | `3e4bf215` | `Row` | `unlabelled boxes, any number per box` | `sum_(j=0..k) S(n,j) (set partitions into at most k blocks)` |
| 19 | `e0d72530` | `Row` | `unlabelled boxes, at most one per box` | `1 if n <= k else 0` |
| 20 | `94528cec` | `Row` | `unlabelled boxes, at least one per box` | `S(n,k) (Stirling number of the second kind)` |
| | | | **Unlabelled balls** | |
| 21 | `6803bfdc` | `Row` | `labelled boxes, any number per box` | `C(n+k-1,n) (multisets of size n from k types)` |
| 22 | `e6bf7749` | `Row` | `labelled boxes, at most one per box` | `C(k,n) (subsets of size n)` |
| 23 | `cb7f65b3` | `Row` | `labelled boxes, at least one per box` | `C(n-1,k-1) (compositions of n into k positive parts)` |
| 24 | `3e4bf215` | `Row` | `unlabelled boxes, any number per box` | `p_k(n) = number of partitions of n into at most k parts` |
| 25 | `e0d72530` | `Row` | `unlabelled boxes, at most one per box` | `1 if n <= k else 0` |
| 26 | `94528cec` | `Row` | `unlabelled boxes, at least one per box` | `p(n,k) = number of partitions of n into exactly k parts` |


#### P01.C03 Factorials, Falling and Rising Factorials  (leaves 27..39, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 27 | `5778c6e8` | `Rule` | `Factorial` | `n! = prod_(k=1..n) k, 0! = 1; recurrence n! = n*(n-1)!; counts permutations of an n-set` |
| 28 | `81f8e57b` | `Rule` | `Falling Factorial` | `(x)_k = x*(x-1)*...*(x-k+1) = k!*C(x,k), (x)_0 = 1; counts injections from a k-set into an x-set` |
| 29 | `a5d5663a` | `Rule` | `Rising Factorial` | `x^(k) = x*(x+1)*...*(x+k-1) = (x+k-1)_k = k!*C(x+k-1,k); (x)_k = (-1)**k*(-x)^(k)` |
| 30 | `73727858` | `Rule` | `Vandermonde for Falling Factorials` | `(x+y)_n = sum_(k=0..n) C(n,k)*(x)_k*(y)_(n-k) (binomial type of the falling factorial)` |
| 31 | `2ec97889` | `Rule` | `Legendre Formula: exponent of a prime p in n!` | `sum_(i>=1) floor(n/p**i) = (n - s_p(n))/(p-1) with s_p the base-p digit sum` |
| 32 | `38207557` | `Rule` | `Stirling Approximation: n!` | `sqrt(2*pi*n)*(n/e)**n*(1 + 1/(12*n) + 1/(288*n**2) - 139/(51840*n**3) + ...) as n -> inf; sqrt(2*pi*n)*(n/e)**n < n! < e*sqrt(n)*(n/e)**n for n >= 2` |
| 33 | `6bff49db` | `Rule` | `Double Factorial` | `n!! = n*(n-2)*(n-4)*... down to 1 or 2, (-1)!! = 0!! = 1; (2n)!! = 2**n*n!, (2n-1)!! = (2n)!/(2**n*n!) = number of perfect matchings of 2n points` |
| 34 | `d0191501` | `Rule` | `Superfactorial and Hyperfactorial` | `sf(n) = prod_(k=1..n) k! (Barnes G(n+2)), H(n) = prod_(k=1..n) k**k; sf: 1, 1, 2, 12, 288, 34560; H: 1, 1, 4, 108, 27648` |
| 35 | `72c75759` | `Rule` | `Subfactorial Pointer` | `!n = number of derangements, see Derangement Recurrences` |
| 36 | `73fcfec3` | `Rule` | `Primorial and Central Factorial Products` | `n# = product of primes <= n; 2*n*(2*n-1)*...*(n+1) = (2n)!/n! = n!*C(2n,n)` |
| 37 | `caff139f` | `Rule` | `Wilson and Factorial Congruences` | `(p-1)! = -1 (mod p) iff p prime (n > 1); ((p-1)/2)!**2 = (-1)**((p+1)/2) (mod p) for odd prime p` |
| 38 | `82bbd9de` | `Rule` | `Factorial Digit and Trailing Zero Counts: trailing zeros of n! in base 10` | `floor(n/5)+floor(n/25)+floor(n/125)+...; n! has floor(log10(n!))+1 digits; 25! = 15511210043330985984000000` |
| 39 | `8103fb8c` | `Rule` | `Factorial Table` | `n!: 1, 1, 2, 6, 24, 120, 720, 5040, 40320, 362880, 3628800, 39916800, 479001600 for n = 0..12` |


#### P01.C04 Permutations and Arrangements  (leaves 40..53, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 40 | `8be24239` | `Rule` | `Permutations of an n-set` | `n! orderings; r-permutations P(n,r) = n!/(n-r)! = (n)_r` |
| 41 | `56e3e904` | `Rule` | `Permutations with Repetition: words of length r over n letters` | `n**r; words with letter i used exactly m_i times (sum m_i = r) -> r!/(m_1!*...*m_n!)` |
| 42 | `f882e79f` | `Rule` | `Circular Permutations: arrangements of n distinct objects around a circle up to rotation` | `(n-1)! (n >= 1); up to rotation and reflection -> (n-1)!/2 for n >= 3` |
| 43 | `f5efeadc` | `Rule` | `Permutations of a Multiset with Restrictions` | `arrangements of a multiset with no two equal letters adjacent: for n_1 = ... = n_k = 2 the count is sum_(j=0..k) (-1)**j*C(k,j)*(2k-j)!/2**(k-j)` |
| 44 | `9e9c23ae` | `Rule` | `Permutations with Prescribed Cycle Type: number of permutations of [n] with m_j cycles of length j (sum j*m_j = n)` | `n!/prod_j (j**m_j * m_j!)` |
| 45 | `09f6b66a` | `Rule` | `Permutations with Exactly k Fixed Points` | `C(n,k)*D(n-k) where D is the derangement number; hence the number is n!/k! * sum_(j=0..n-k) (-1)**j/j!` |
| 46 | `e4cb94c7` | `Rule` | `Permutations by Order` | `number of permutations of [n] with p**2 = identity (involutions) a(n) = a(n-1) + (n-1)*a(n-2) = sum_(k) n!/(2**k*k!*(n-2k)!) : 1, 1, 2, 4, 10, 26, 76, 232, 764, 2620` |
| 47 | `ce7ea955` | `Rule` | `Permutations with All Cycles Odd` | `e.g.f. sqrt((1+x)/(1-x)); counts 1, 1, 1, 3, 9, 45, 225, 1575, 11025 for n = 0..8 (equals number of permutations with all cycles even for even n of form ((n-1)!!)**2 when n is even)` |
| 48 | `17043ba4` | `Rule` | `Permutations with All Cycles Even` | `e.g.f. 1/sqrt(1-x**2); count is ((n-1)!!)**2 for n even, 0 for n odd: 1, 0, 1, 0, 9, 0, 225` |
| 49 | `cbbb722f` | `Rule` | `Cycle Containing a Given Element` | `the cycle containing element 1 has length k for exactly (n-1)! permutations of [n], for each k = 1..n (uniform cycle length of a fixed element)` |
| 50 | `e27064b9` | `Rule` | `Connected (Indecomposable) Permutations` | `permutations of [n] with no proper prefix [1..j] mapped onto itself: a(n) = n! - sum_(k=1..n-1) k!*a(n-k): 1, 1, 3, 13, 71, 461, 3447 for n = 1..7` |
| 51 | `cbb7d60c` | `Rule` | `Cyclic Permutation Count: n-cycles in S_n` | `(n-1)!; permutations with no fixed point and no 2-cycle: e.g.f. exp(-x-x**2/2)/(1-x): 1, 0, 0, 2, 6, 24, 160` |
| 52 | `ebe922f3` | `Rule` | `Permutations Avoiding Adjacent Consecutive Values` | `permutations of [n] with no i followed immediately by i+1: 1, 1, 3, 11, 53, 309, 2119 for n = 1..7 (A000255 shifted: b(n) = (n-1)*b(n-1) + (n-2)*b(n-2))` |
| 53 | `31517f43` | `Rule` | `Alternating Permutations` | `up-down permutations p_1 < p_2 > p_3 < ... of [n] are counted by the Euler zigzag numbers E_n: 1, 1, 1, 2, 5, 16, 61, 272, 1385 for n = 0..8 (e.g.f. sec(x)+tan(x))` |


#### P01.C05 Combinations and Binomial Coefficient Basics  (leaves 54..92, 39 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 54 | `a985b1ed` | `Rule` | `Binomial Coefficient` | `C(n,k) = n!/(k!*(n-k)!) = (n)_k/k! for integers 0 <= k <= n, 0 otherwise; counts k-subsets of an n-set` |
| 55 | `fa3abcfc` | `Rule` | `Generalised Binomial Coefficient` | `C(x,k) = x*(x-1)*...*(x-k+1)/k! for any complex x and integer k >= 0, C(x,0) = 1; polynomial of degree k in x with C(x,k) integer-valued exactly on integers` |
| 56 | `1b2f8433` | `Rule` | `Symmetry` | `C(n,k) = C(n,n-k) (n >= 0 integer, all k)` |
| 57 | `ca38d5d2` | `Rule` | `Absorption Identity` | `k*C(n,k) = n*C(n-1,k-1); also C(n,k) = (n/k)*C(n-1,k-1) (k >= 1)` |
| 58 | `6f8aebff` | `Rule` | `Pascal Recurrence` | `C(n,k) = C(n-1,k) + C(n-1,k-1) (n >= 1), C(n,0) = C(n,n) = 1` |
| 59 | `132a2bef` | `Rule` | `Trinomial Revision` | `C(n,m)*C(m,k) = C(n,k)*C(n-k,m-k) (0 <= k <= m <= n)` |
| 60 | `2571fe5c` | `Rule` | `Upper Negation` | `C(-x,k) = (-1)**k*C(x+k-1,k); in particular C(-1,k) = (-1)**k and C(-n,k) = (-1)**k*C(n+k-1,k)` |
| 61 | `716bb01c` | `Rule` | `Binomial Theorem` | `(x+y)**n = sum_(k=0..n) C(n,k)*x**k*y**(n-k) (n >= 0 integer, commuting x, y)` |
| 62 | `73088306` | `Rule` | `Newton Binomial Series` | `(1+z)**a = sum_(k>=0) C(a,k)*z**k for complex a and abs(z) < 1 (principal branch); terminates when a is a nonnegative integer; converges absolutely on abs(z) = 1 when Re(a) > 0` |
| 63 | `64c3b6ce` | `Rule` | `Row Sum` | `sum_(k=0..n) C(n,k) = 2**n; alternating sum sum_(k=0..n) (-1)**k*C(n,k) = 0 for n >= 1` |
| 64 | `0dcc48b1` | `Rule` | `Even and Odd Index Sums` | `sum_(k) C(n,2k) = sum_(k) C(n,2k+1) = 2**(n-1) (n >= 1); sum_(k) C(n,4k) = (2**n + 2*2**(n/2)*cos(n*pi/4))/4` |
| 65 | `0ae161a5` | `Rule` | `Sum of k times Binomial` | `sum_(k=0..n) k*C(n,k) = n*2**(n-1); sum_(k) k**2*C(n,k) = n*(n+1)*2**(n-2) (n >= 2)` |
| 66 | `5e3ca16c` | `Rule` | `Sum of Falling Factorial Moments` | `sum_(k) (k)_m*C(n,k) = (n)_m*2**(n-m) (0 <= m <= n)` |
| 67 | `b2c67ab0` | `Rule` | `Moments via Stirling Numbers` | `sum_(k) k**m*C(n,k) = sum_(j=0..m) S(m,j)*(n)_j*2**(n-j) (S = Stirling numbers of the second kind)` |
| 68 | `90ba673a` | `Rule` | `Hockey Stick (Upper Summation)` | `sum_(k=m..n) C(k,m) = C(n+1,m+1) (0 <= m <= n)` |
| 69 | `c8d0a08d` | `Rule` | `Parallel Summation` | `sum_(k=0..n) C(m+k,k) = C(m+n+1,n) (m, n >= 0)` |
| 70 | `528da8f0` | `Rule` | `Vandermonde Convolution` | `sum_(k) C(m,k)*C(n,r-k) = C(m+n,r) (m, n, r >= 0)` |
| 71 | `1551d57d` | `Rule` | `Chu-Vandermonde, General Upper Index` | `sum_(k) C(x,k)*C(y,n-k) = C(x+y,n) for all complex x, y and integer n >= 0 (polynomial identity in x, y)` |
| 72 | `5bd5a2a0` | `Rule` | `Sum of Squares of Binomials` | `sum_(k=0..n) C(n,k)**2 = C(2n,n); more generally sum_(k) C(n,k)*C(n,k+r) = C(2n,n+r)` |
| 73 | `adb31273` | `Rule` | `Franel Numbers` | `f_n = sum_(k) C(n,k)**3: 1, 2, 10, 56, 346, 2252, 15184; recurrence (n+1)**2*f_(n+1) = (7*n**2+7*n+2)*f_n + 8*n**2*f_(n-1)` |
| 74 | `3f9a34e5` | `Rule` | `Dixon Identity` | `sum_(k=0..2a) (-1)**k*C(2a,k)**3 = (-1)**a*(3a)!/(a!)**3 (a >= 0)` |
| 75 | `774efb0f` | `Rule` | `Alternating Sum with Weight 1/(k+1)` | `sum_(k=0..n) (-1)**k*C(n,k)/(k+1) = 1/(n+1); sum_(k) C(n,k)/(k+1) = (2**(n+1)-1)/(n+1)` |
| 76 | `dd2c8564` | `Rule` | `Alternating Sums with Polynomial Weight` | `sum_(k=0..n) (-1)**k*C(n,k)*k**m = 0 for 0 <= m < n and (-1)**n*n! for m = n (n-th finite difference of x**m at 0)` |
| 77 | `6d1ab38a` | `Rule` | `Partial Alternating Sum` | `sum_(k=0..m) (-1)**k*C(n,k) = (-1)**m*C(n-1,m) (n >= 1, 0 <= m <= n-1)` |
| 78 | `7c10af87` | `Rule` | `Fibonacci Diagonal Sum` | `sum_(k=0..floor(n/2)) C(n-k,k) = F_(n+1) with F_1 = F_2 = 1` |
| 79 | `2d96d24f` | `Rule` | `Chebyshev-Type Diagonal Sum` | `sum_(k) (-1)**k*C(n-k,k)*2**(n-2k) = n+1 (so U_n(1) = n+1 with Chebyshev U_n(x) = sum (-1)**k*C(n-k,k)*(2x)**(n-2k))` |
| 80 | `25e1fe9e` | `Rule` | `Catalan-Type Binomial Difference` | `C(2n,n) - C(2n,n+1) = C(2n,n)/(n+1) = C_n (Catalan number)` |
| 81 | `9eed6a8e` | `Rule` | `Central Binomial Bounds: 4**n/(2*n+1) <= C(2n,n) <= 4**n/sqrt(3*n+1) for n >= 1, and C(2n,n) ~ 4**n/sqrt(pi*n) as n` | `inf` |
| 82 | `c312fe40` | `Rule` | `Entropy Bound for Binomial Sums` | `sum_(k <= a*n) C(n,k) <= 2**(n*H(a)) for 0 < a <= 1/2 with H(a) = -a*log2(a) - (1-a)*log2(1-a); C(n,k) <= (e*n/k)**k` |
| 83 | `ed68b043` | `Rule` | `Binomial Coefficient Extremal Index` | `C(n,k) is increasing in k for k <= n/2 and the maximum over k is C(n,floor(n/2)); the sequence C(n,k) is log-concave in k and unimodal` |
| 84 | `151c4528` | `Rule` | `Binomial Convolution Inverse (Binomial Transform)` | `if b_n = sum_(k) C(n,k)*a_k then a_n = sum_(k) (-1)**(n-k)*C(n,k)*b_k; e.g.f. relation B(x) = e**x*A(x)` |
| 85 | `ac8c9bb9` | `Rule` | `Lucas Theorem` | `for a prime p with n = sum n_i*p**i and k = sum k_i*p**i in base p: C(n,k) = prod_i C(n_i,k_i) (mod p)` |
| 86 | `d5f9e39c` | `Rule` | `Kummer Theorem` | `the exponent of a prime p in C(n,k) equals the number of carries when adding k and n-k in base p, equivalently (s_p(k) + s_p(n-k) - s_p(n))/(p-1)` |
| 87 | `8fee0822` | `Rule` | `Glaisher Odd Entries Count: the number of odd entries in row n of Pascal's triangle` | `2**s_2(n) where s_2(n) is the number of 1 bits of n (Sierpinski gasket mod 2)` |
| 88 | `2672ed52` | `Rule` | `Wolstenholme Theorem` | `for a prime p >= 5: C(2p-1,p-1) = 1 (mod p**3) and sum_(k=1..p-1) 1/k = 0 (mod p**2) as a p-adic statement; Babbage: C(2p-1,p-1) = 1 (mod p**2) for odd primes p` |
| 89 | `78ab830f` | `Rule` | `Prime Row Divisibility` | `p divides C(p,k) for 0 < k < p (p prime); (x+y)**p = x**p + y**p (mod p); C(n,k) is divisible by n/gcd(n,k)` |
| 90 | `0346da1e` | `Rule` | `Product of Consecutive Integers` | `the product of k consecutive integers is divisible by k! (it equals k!*C(n+k-1,k)); gcd of C(n,1),...,C(n,n-1) is p if n is a power of the prime p and 1 otherwise` |
| 91 | `0fbdad83` | `Rule` | `Singmaster Multiplicities` | `3003 = C(3003,1) = C(78,2) = C(15,5) = C(14,6) (and symmetric partners) is the only known number appearing eight times in Pascal's triangle; checked: its entries with k <= n/2 are exactly these four` |
| 92 | `364776b3` | `Rule` | `Middle Binomial Table` | `C(2n,n): 1, 2, 6, 20, 70, 252, 924, 3432, 12870, 48620, 184756, 705432 for n = 0..11` |


#### P01.C06 Multisets, Subsets and Restricted Selections  (leaves 93..107, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 93 | `63fbe2a9` | `Rule` | `Multisets of Size k: number of k-multisets drawn from n types` | `C(n+k-1,k) = C(n+k-1,n-1) (stars and bars)` |
| 94 | `9f5e54ef` | `Rule` | `Nonnegative Solutions: x_1 + ... + x_n = k with x_i >= 0` | `C(n+k-1,n-1); with x_i >= a_i substitute y_i = x_i - a_i to get C(k - sum a_i + n - 1, n-1)` |
| 95 | `82fac14f` | `Rule` | `Positive Solutions: x_1 + ... + x_n = k with x_i >= 1` | `C(k-1,n-1) (compositions of k into n parts)` |
| 96 | `da04941d` | `Rule` | `Bounded Solutions by Inclusion-Exclusion: number of solutions of x_1+...+x_n = k with 0 <= x_i <= m` | `sum_(j) (-1)**j*C(n,j)*C(k-j*(m+1)+n-1,n-1) (j up to floor(k/(m+1)))` |
| 97 | `7a812b53` | `Rule` | `Subsets with No Two Consecutive Elements: k-subsets of {1..n} containing no two consecutive integers` | `C(n-k+1,k) (Kaplansky); total over k is F_(n+2)` |
| 98 | `8dfb6af2` | `Rule` | `Circular Subsets with No Two Adjacent: k-subsets of the cycle Z_n with no two cyclically adjacent` | `n/(n-k)*C(n-k,k) (n > k >= 0); total over k is the Lucas number L_n` |
| 99 | `fbb8e8dd` | `Rule` | `k-Subsets with Prescribed Gaps: k-subsets of [n] with every gap between consecutive elements at least g+1` | `C(n-(k-1)*g, k)` |
| 100 | `3738f93e` | `Rule` | `Subsets of Z_p with Sum Zero: for an odd prime p the number of subsets of Z_p (including the empty set) with element sum 0 mod p` | `(2**p + 2*(p-1))/p` |
| 101 | `8a4e9c41` | `Rule` | `Number of Integer Points in a Simplex: number of (x_1..x_n) in Z>=0**n with x_1+...+x_n <= k` | `C(n+k,n); number of lattice points with sum_i \|x_i\| <= k (cross-polytope, Delannoy-type) -> sum_j 2**j*C(n,j)*C(k,j)` |
| 102 | `750d1c37` | `Rule` | `Chessboard and Grid Counts: rectangles in an m x n grid of cells` | `C(m+1,2)*C(n+1,2); squares -> sum_(i=1..min(m,n)) (m-i+1)*(n-i+1); monotone paths from corner to corner -> C(m+n,m)` |
| 103 | `20a0cab0` | `Rule` | `Diagonals of a Convex Polygon: diagonals of a convex n-gon` | `n*(n-3)/2 = C(n,2) - n (n >= 3); triangulation-free count; number of intersection points of diagonals in general position -> C(n,4)` |
| 104 | `f73cbb82` | `Rule` | `Regions Formed by Chords of a Circle (Moser)` | `n points on a circle with all chords drawn, no three concurrent, cut the disc into 1 + C(n,2) + C(n,4) regions: 1, 2, 4, 8, 16, 31, 57, 99, 163, 256 for n = 1..10` |
| 105 | `e3e048d5` | `Rule` | `Regions of Space by Planes` | `n planes in general position cut R**3 into C(n,0)+C(n,1)+C(n,2)+C(n,3) regions; n hyperplanes in general position cut R**d into sum_(i=0..d) C(n,i) regions (Schlaefli); n lines in the plane give 1 + n + C(n,2)` |
| 106 | `8db52ae2` | `Rule` | `Lattice Points on Simplex Faces: number of monomials of degree k in n variables` | `C(n+k-1,k); dimension of homogeneous polynomials of degree k in n variables; number of terms of (x_1+...+x_n)**k after expansion` |
| 107 | `69d86b46` | `Rule` | `Binomial Number System (Combinadic)` | `every integer 0 <= N < C(n,k) has a unique representation N = C(c_k,k) + ... + C(c_1,1) with c_k > ... > c_1 >= 0; lexicographic rank of a k-subset` |


#### P01.C07 Multinomial Coefficients and Theorem  (leaves 108..118, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 108 | `9126a507` | `Rule` | `Multinomial Coefficient` | `C(n; m_1,...,m_r) = n!/(m_1!*...*m_r!) for m_1+...+m_r = n, m_i >= 0; counts words with m_i letters of type i and ordered partitions of an n-set into blocks of sizes m_i` |
| 109 | `cea99556` | `Rule` | `Multinomial Theorem` | `(x_1+...+x_r)**n = sum over m_1+...+m_r = n of C(n; m_1,...,m_r)*x_1**m_1*...*x_r**m_r; number of terms C(n+r-1,r-1)` |
| 110 | `9ca51ac6` | `Rule` | `Multinomial as Product of Binomials` | `C(n; m_1,...,m_r) = C(m_1,m_1)*C(m_1+m_2,m_2)*...*C(n,m_r) (choose positions block by block)` |
| 111 | `e21e10e5` | `Rule` | `Multinomial Sum` | `sum over compositions m of n into r nonnegative parts of C(n; m) = r**n` |
| 112 | `7262eb1c` | `Rule` | `Multinomial Pascal Recurrence` | `C(n; m_1..m_r) = sum_i C(n-1; m_1..m_i-1..m_r) (decrement each index with m_i >= 1)` |
| 113 | `b036658c` | `Rule` | `Multinomial Maximum` | `the largest multinomial coefficient for fixed n and r has m_i in {floor(n/r), ceil(n/r)}` |
| 114 | `3ddb70e9` | `Rule` | `Multinomial Number of Distinct Anagrams: distinct rearrangements of the letters of a word with letter multiplicities m_i` | `n!/prod m_i!; e.g. MISSISSIPPI -> 34650` |
| 115 | `5a4ed90c` | `Rule` | `Ordered Set Partitions with Block Sizes: number of ways to split an n-set into labelled blocks of sizes m_1..m_r` | `multinomial coefficient; into unlabelled blocks of equal size m (n = r*m) -> n!/((m!)**r * r!)` |
| 116 | `589d00cc` | `Rule` | `Multinomial Coefficient Divisibility` | `the gcd of all multinomial coefficients C(n; m) with all m_i < n is p when n = p**e is a prime power and 1 otherwise` |
| 117 | `af0f77c0` | `Rule` | `Trinomial Coefficients` | `[x**k] (1+x+x**2)**n: central trinomial coefficients 1, 1, 3, 7, 19, 51, 141, 393, 1107, 3139 for n = 0..9; sum_(j) C(n,2j)*C(2j,j)` |
| 118 | `b9fec2d1` | `Rule` | `Multinomial Entropy Bound` | `C(n; m_1..m_r) <= exp(n*H(m_1/n,...,m_r/n)) (natural log entropy) and >= exp(nH)/(n+1)**(r-1)` |


#### P01.C08 Pascal Triangle Rows  (leaves 119..142, 24 leaves)

| ord | key | kind | expression | C(n,0), C(n,1), ..., C(n,n) |
|---:|:---|:---|:---|:---|
| | | | **Rows 0 to 16** | |
| 119 | `58e6f7bc` | `Row` | `n = 0` | `1` |
| 120 | `59e6f94f` | `Row` | `n = 1` | `1, 1` |
| 121 | `5ae6fae2` | `Row` | `n = 2` | `1, 2, 1` |
| 122 | `5be6fc75` | `Row` | `n = 3` | `1, 3, 3, 1` |
| 123 | `54e6f170` | `Row` | `n = 4` | `1, 4, 6, 4, 1` |
| 124 | `55e6f303` | `Row` | `n = 5` | `1, 5, 10, 10, 5, 1` |
| 125 | `56e6f496` | `Row` | `n = 6` | `1, 6, 15, 20, 15, 6, 1` |
| 126 | `57e6f629` | `Row` | `n = 7` | `1, 7, 21, 35, 35, 21, 7, 1` |
| 127 | `60e70454` | `Row` | `n = 8` | `1, 8, 28, 56, 70, 56, 28, 8, 1` |
| 128 | `61e705e7` | `Row` | `n = 9` | `1, 9, 36, 84, 126, 126, 84, 36, 9, 1` |
| 129 | `059ac2ed` | `Row` | `n = 10` | `1, 10, 45, 120, 210, 252, 210, 120, 45, 10, 1` |
| 130 | `049ac15a` | `Row` | `n = 11` | `1, 11, 55, 165, 330, 462, 462, 330, 165, 55, 11, 1` |
| 131 | `039abfc7` | `Row` | `n = 12` | `1, 12, 66, 220, 495, 792, 924, 792, 495, 220, 66, 12, 1` |
| 132 | `029abe34` | `Row` | `n = 13` | `1, 13, 78, 286, 715, 1287, 1716, 1716, 1287, 715, 286, 78, 13, 1` |
| 133 | `019abca1` | `Row` | `n = 14` | `1, 14, 91, 364, 1001, 2002, 3003, 3432, 3003, 2002, 1001, 364, 91, 14, 1` |
| 134 | `009abb0e` | `Row` | `n = 15` | `1, 15, 105, 455, 1365, 3003, 5005, 6435, 6435, 5005, 3003, 1365, 455, 105, 15, 1` |
| 135 | `ff9ab97b` | `Row` | `n = 16` | `1, 16, 120, 560, 1820, 4368, 8008, 11440, 12870, 11440, 8008, 4368, 1820, 560, 120, 16, 1` |
| | | | **Diagonals (fixed k)** | |
| 136 | `8b41a825` | `Row` | `C(n,0) = 1` | `1, 1, 1, 1, 1, 1, 1, 1, 1, 1 for n = 0..9` |
| 137 | `a63e0124` | `Row` | `C(n,1) = n natural numbers` | `1, 2, 3, 4, 5, 6, 7, 8, 9, 10 for n = 1..10` |
| 138 | `a5a2a036` | `Row` | `C(n,2) triangular numbers` | `1, 3, 6, 10, 15, 21, 28, 36, 45, 55 for n = 2..11` |
| 139 | `cded0d9a` | `Row` | `C(n,3) tetrahedral numbers` | `1, 4, 10, 20, 35, 56, 84, 120, 165, 220 for n = 3..12` |
| 140 | `22771632` | `Row` | `C(n,4) pentatopic numbers` | `1, 5, 15, 35, 70, 126, 210, 330, 495, 715 for n = 4..13` |
| 141 | `9aabe48c` | `Row` | `C(n,5) 5-simplex numbers` | `1, 6, 21, 56, 126, 252, 462, 792, 1287, 2002 for n = 5..14` |
| 142 | `9443b7bc` | `Row` | `C(n,6) 6-simplex numbers` | `1, 7, 28, 84, 210, 462, 924, 1716, 3003, 5005 for n = 6..15` |


#### P01.C09 Gaussian Binomial Coefficients (q-Binomials)  (leaves 143..155, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 143 | `acb6e7ba` | `Rule` | `q-Integer, q-Factorial` | `[n]_q = (1-q**n)/(1-q) = 1+q+...+q**(n-1); [n]_q! = [1]_q*...*[n]_q; [n choose k]_q = [n]_q!/([k]_q!*[n-k]_q!)` |
| 144 | `bd78765a` | `Rule` | `q-Pascal Recurrences` | `[n choose k]_q = [n-1 choose k-1]_q + q**k*[n-1 choose k]_q = q**(n-k)*[n-1 choose k-1]_q + [n-1 choose k]_q` |
| 145 | `fb5d49c7` | `Rule` | `Gaussian Polynomial Degree and Symmetry` | `[n choose k]_q has degree k*(n-k), is palindromic, has value C(n,k) at q = 1, and q-coefficients sum to C(n,k)` |
| 146 | `dadfa3d9` | `Rule` | `Partitions in a Box` | `[n choose k]_q = sum_m p(m; at most k parts, each <= n-k)*q**m: the coefficient of q**m counts partitions of m fitting in a k x (n-k) rectangle` |
| 147 | `4a7ea7bb` | `Rule` | `Inversions and q-Binomial` | `[n choose k]_q = sum over binary words with k ones and n-k zeros of q**inv(w), inv = number of pairs (1 before 0)` |
| 148 | `d0473d4a` | `Rule` | `q-Binomial Theorem (Finite, Rothe)` | `prod_(i=0..n-1) (1 + q**i*x) = sum_(k=0..n) q**(k*(k-1)/2)*[n choose k]_q*x**k` |
| 149 | `c9b64d4c` | `Rule` | `q-Vandermonde` | `[m+n choose k]_q = sum_(j) q**((k-j)*(m-j))*[m choose j]_q*[n choose k-j]_q` |
| 150 | `0a19e894` | `Rule` | `Subspace Counting over a Finite Field: the number of k-dimensional subspaces of F_q**n` | `[n choose k]_q evaluated at the prime power q; total number of subspaces is the Galois number G_n(q) = sum_k [n choose k]_q: for q = 2: 1, 2, 5, 16, 67, 374, 2825` |
| 151 | `53d4fbe3` | `Rule` | `Number of Invertible Matrices over F_q` | `\|GL_n(F_q)\| = prod_(i=0..n-1) (q**n - q**i) = q**(n(n-1)/2)*(q-1)**n*[n]_q!; \|GL_2(F_2)\| = 6, \|GL_3(F_2)\| = 168, \|GL_4(F_2)\| = 20160` |
| 152 | `978cfbea` | `Rule` | `q-Binomial at Roots of Unity` | `if q is a primitive d-th root of unity and n = a*d + r, k = b*d + s (0 <= r, s < d) then [n choose k]_q = C(a,b)*[r choose s]_q (q-Lucas theorem)` |
| 153 | `d46168c3` | `Rule` | `q = -1 Evaluation` | `[n choose k]_(-1) = C(floor(n/2),floor(k/2)) unless n is even and k odd, when it is 0` |
| 154 | `52786bd1` | `Rule` | `Limit q -> infinity and q -> 1: [n choose k]_q ~ q**(k*(n-k)) as q` | `inf (leading coefficient 1); at q = 1 equals C(n,k); the q -> 0 value is 1` |
| 155 | `57add2ee` | `Rule` | `Major Index Generating Function` | `sum over permutations p in S_n of q**maj(p) = [n]_q! (Mahonian distribution; maj and inversion number are equidistributed, MacMahon)` |


### Part P02 — INCLUSION-EXCLUSION, DERANGEMENTS AND RESTRICTED PERMUTATIONS  (leaves 156..206)


#### P02.C01 Inclusion-Exclusion Principle  (leaves 156..174, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 156 | `d3461459` | `Rule` | `Inclusion-Exclusion Union Form` | `\|A_1 u ... u A_n\| = sum_(nonempty S subseteq [n]) (-1)**(\|S\|+1)*\|intersection_(i in S) A_i\|` |
| 157 | `2a88a718` | `Rule` | `Inclusion-Exclusion Complement Form: number of elements of U in none of A_1..A_n` | `sum_(S subseteq [n]) (-1)**\|S\|*\|A_S\| with A_empty = U` |
| 158 | `5ce37713` | `Rule` | `Inclusion-Exclusion Symmetric Case` | `if \|A_S\| depends only on \|S\| = j and equals N_j then the count in none is sum_(j=0..n) (-1)**j*C(n,j)*N_j` |
| 159 | `ac1e6685` | `Rule` | `Exactly m Properties (Sieve Form): number of elements with exactly m of the n properties` | `sum_(j=m..n) (-1)**(j-m)*C(j,m)*S_j with S_j = sum_(\|S\|=j) \|A_S\|; at least m: sum_(j>=m) (-1)**(j-m)*C(j-1,m-1)*S_j` |
| 160 | `f296ae2d` | `Rule` | `Mobius Inversion on the Boolean Lattice` | `if g(S) = sum_(T subseteq S) f(T) for all S then f(S) = sum_(T subseteq S) (-1)**\|S minus T\|*g(T)` |
| 161 | `b3bbbfef` | `Rule` | `Euler Totient by Inclusion-Exclusion` | `phi(n) = n*prod_(p prime, p divides n) (1 - 1/p) = sum_(d divides n) mu(d)*n/d` |
| 162 | `ea54f02a` | `Rule` | `Surjections by Inclusion-Exclusion: number of surjections from an m-set onto an n-set` | `sum_(j=0..n) (-1)**j*C(n,j)*(n-j)**m = n!*S(m,n)` |
| 163 | `d05dfc2c` | `Rule` | `Coprime Pairs and Squarefree Counts: number of squarefree integers <= x` | `sum_(d>=1) mu(d)*floor(x/d**2) ~ 6*x/pi**2; number of pairs (a,b) in [n]**2 with gcd 1 -> sum_(d) mu(d)*floor(n/d)**2` |
| 164 | `263d8e20` | `Rule` | `Number of Divisible-by Counts: integers in [1,N] divisible by none of the pairwise coprime numbers a_1..a_k` | `sum_(S) (-1)**\|S\|*floor(N/prod_(i in S) a_i); example: numbers <= 100 coprime to 30 -> 26` |
| 165 | `afb2ee88` | `Rule` | `Bonferroni Inequalities` | `truncating the inclusion-exclusion sum for the union after an odd number of terms gives an upper bound and after an even number of terms a lower bound` |
| 166 | `4e1bb5bc` | `Rule` | `Menage Numbers` | `U_n = number of permutations p of Z_n with p(i) != i and p(i) != i+1 (mod n) = sum_(k=0..n) (-1)**k*2n/(2n-k)*C(2n-k,k)*(n-k)!: 1, 2, 13, 80, 579, 4738 for n = 3..8` |
| 167 | `001685cc` | `Rule` | `Rook Reciprocity for Ferrers Boards` | `for a Ferrers board B with n columns the numbers r_k(B) determine the factorial polynomial sum_k r_k(B)*(x)_(n-k); two Ferrers boards have equal rook numbers iff their multisets of (b_i - i + 1) agree (Goldman-Joichi-White)` |
| 168 | `8474fcab` | `Rule` | `Latin Rectangles of Three Rows` | `number of 3 x n Latin rectangles (rows are permutations of [n]) L(3,n) = n!*(number with first row fixed); L(3,3) = 12, L(3,4) = 576, L(3,5) = 66240; L(2,n) = n!*D(n): 12, 216, 5280 for n = 3, 4, 5` |
| 169 | `6b3c9399` | `Rule` | `Permutations of Order Three` | `number of p in S_n with p**3 = identity (e.g.f. exp(x + x**3/3)): 1, 1, 1, 3, 9, 21, 81, 351 for n = 0..7` |
| 170 | `2285a3c3` | `Rule` | `Derangement Poisson Limit: for fixed k, R(n,k)/n!` | `e**(-1)/k! as n -> inf (Poisson(1) limit of the fixed-point count)` |
| 171 | `178e8146` | `Rule` | `Hat-Check Probability Limit: probability that a uniform random permutation of n elements has no fixed point` | `D(n)/n! = sum_(k=0..n) (-1)**k/k! -> 1/e (error < 1/(n+1)!)` |
| 172 | `40b5a15c` | `Rule` | `Stable Partition Counting with Forbidden Positions: number of permutations avoiding a board B of forbidden cells` | `sum_(k=0..n) (-1)**k*r_k(B)*(n-k)! where r_k(B) is the number of ways to place k non-attacking rooks on B` |
| 173 | `dc25b748` | `Rule` | `Jordan Totient and Generalised Counts` | `J_k(n) = n**k*prod_(p prime, p divides n) (1 - p**(-k)) = number of k-tuples in [n]**k with gcd(a_1..a_k,n) = 1; J_1 = phi, J_2(6) = 24` |
| 174 | `4202959c` | `Rule` | `Probability a Random Surjection: a uniformly random function [m]` | `[n] is surjective with probability n!*S(m,n)/n**m; coupon collector expected time n*H_n` |


#### P02.C02 Derangement Recurrences and Closed Forms  (leaves 175..187, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 175 | `3c4d990e` | `Rule` | `Derangement Definition` | `D(n) = !n = number of permutations of [n] with no fixed point = n!*sum_(k=0..n) (-1)**k/k!` |
| 176 | `08ad2296` | `Rule` | `Derangement Two-Term Recurrence` | `D(n) = (n-1)*(D(n-1) + D(n-2)), D(0) = 1, D(1) = 0` |
| 177 | `d1607a04` | `Rule` | `Derangement One-Term Recurrence` | `D(n) = n*D(n-1) + (-1)**n` |
| 178 | `843d26f7` | `Rule` | `Derangement Nearest Integer` | `D(n) = round(n!/e) for n >= 1 (the error is less than 1/(n+1))` |
| 179 | `04fa989e` | `Rule` | `Derangement Exponential Generating Function` | `sum_(n>=0) D(n)*x**n/n! = e**(-x)/(1-x) for abs(x) < 1` |
| 180 | `17ba37a4` | `Rule` | `Derangement Sum Identity` | `sum_(k=0..n) C(n,k)*D(k) = n! (classify permutations by fixed point set); equivalently D = binomial transform inverse of factorial` |
| 181 | `cd6d362e` | `Rule` | `Derangement Parity` | `D(n) is even iff n is odd; D(n) = (-1)**n (mod n); D(p) = -1 (mod p) for p prime` |
| 182 | `b85bab0b` | `Rule` | `Derangement Cycle Formula` | `D(n) = number of permutations with all cycles of length >= 2; e.g.f. exp(-x)/(1-x); D(n) = (n-1)*[sum over derangements of n-1 and n-2]` |
| 183 | `965c0572` | `Rule` | `Derangements of a Multiset-Free Matching (Hat Problem Variant): number of ways n people can each receive a hat other than their own and no restriction else` | `D(n); number of Latin rectangles with 2 rows and n columns -> n!*D(n)` |
| 184 | `01b91f4e` | `Rule` | `Rencontres Numbers` | `R(n,k) = C(n,k)*D(n-k) = number of permutations of [n] with exactly k fixed points; sum_k R(n,k) = n!; sum_k k*R(n,k) = n! (expected fixed points 1)` |
| 185 | `04630c2e` | `Rule` | `Fixed Point Variance` | `the number of fixed points of a uniform random permutation has mean 1 and variance 1 for n >= 2, and its distribution tends to Poisson(1); factorial moments E[(F)_j] = 1 for j <= n` |
| 186 | `a66f64d2` | `Rule` | `Derangements with Restricted Cycle Lengths` | `permutations with no cycle of length <= m: e.g.f. exp(-sum_(j=1..m) x**j/j)/(1-x); m = 2 gives 1, 0, 0, 2, 6, 24, 160, 1140` |
| 187 | `89824ff5` | `Rule` | `Derangement Table` | `D(n): 1, 0, 1, 2, 9, 44, 265, 1854, 14833, 133496, 1334961, 14684570, 176214841 for n = 0..12` |


#### P02.C03 Rencontres Triangle  (leaves 188..198, 11 leaves)

| ord | key | kind | expression | R(n,k) for k = 0..n (permutations with exactly k fixed points) |
|---:|:---|:---|:---|:---|
| | | | **Rows n = 0 to 10** | |
| 188 | `58e6f7bc` | `Row` | `n = 0` | `1` |
| 189 | `59e6f94f` | `Row` | `n = 1` | `0, 1` |
| 190 | `5ae6fae2` | `Row` | `n = 2` | `1, 0, 1` |
| 191 | `5be6fc75` | `Row` | `n = 3` | `2, 3, 0, 1` |
| 192 | `54e6f170` | `Row` | `n = 4` | `9, 8, 6, 0, 1` |
| 193 | `55e6f303` | `Row` | `n = 5` | `44, 45, 20, 10, 0, 1` |
| 194 | `56e6f496` | `Row` | `n = 6` | `265, 264, 135, 40, 15, 0, 1` |
| 195 | `57e6f629` | `Row` | `n = 7` | `1854, 1855, 924, 315, 70, 21, 0, 1` |
| 196 | `60e70454` | `Row` | `n = 8` | `14833, 14832, 7420, 2464, 630, 112, 28, 0, 1` |
| 197 | `61e705e7` | `Row` | `n = 9` | `133496, 133497, 66744, 22260, 5544, 1134, 168, 36, 0, 1` |
| 198 | `059ac2ed` | `Row` | `n = 10` | `1334961, 1334960, 667485, 222480, 55650, 11088, 1890, 240, 45, 0, 1` |


#### P02.C04 Rook Polynomials, Menage Numbers and Permanent Counts  (leaves 199..206, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 199 | `018e1fac` | `Rule` | `Rook Numbers and Rook Polynomial` | `r_k(B) = number of placements of k non-attacking rooks on board B; rook polynomial R_B(x) = sum_k r_k(B)*x**k; for the full n x n board r_k = C(n,k)**2*k!` |
| 200 | `926396ae` | `Rule` | `Rook Polynomial of Disjoint Boards` | `R_(B1 u B2)(x) = R_B1(x)*R_B2(x) when B1 and B2 share no row or column` |
| 201 | `02f5af36` | `Rule` | `Rook Recurrence` | `R_B(x) = R_(B minus c)(x) + x*R_(B minus row and column of c)(x) for any cell c of B` |
| 202 | `9c69ed38` | `Rule` | `Ferrers Board Factorisation` | `for a Ferrers board with column heights b_1 <= ... <= b_n: sum_k r_k(B)*(x)_(n-k) = prod_(i=1..n) (x + b_i - i + 1)` |
| 203 | `1d049f58` | `Rule` | `Menage Recurrence` | `Touchard recurrence: (n-2)*U_n = n*(n-2)*U_(n-1) + n*U_(n-2) + 4*(-1)**(n-1) for n >= 5` |
| 204 | `68ef6024` | `Rule` | `Lucas Menage Count and Full Seating` | `full seatings of n couples = 2*n!*U_n (choose which sex occupies even seats and arrangement of the women then the men)` |
| 205 | `d08f1069` | `Rule` | `Permanent and Permutations Avoiding a Board` | `per(A) for a 0-1 matrix A counts permutations p with A[i][p(i)] = 1; number avoiding forbidden cells = per(J - F); per of the n x n all-ones minus identity = D(n)` |
| 206 | `4ea327f7` | `Rule` | `Ryser Formula for Permanent` | `per(A) = (-1)**n*sum_(S subseteq [n]) (-1)**\|S\|*prod_(i=1..n) sum_(j in S) a_ij; cost O(2**n*n) operations with Gray-code updates` |


### Part P03 — STIRLING, BELL, LAH AND RELATED NUMBERS  (leaves 207..312)


#### P03.C01 Stirling Numbers of the Second Kind - Definitions and Identities  (leaves 207..234, 28 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 207 | `80c89405` | `Rule` | `Definition S(n,k)` | `S(n,k) = number of partitions of an n-set into k nonempty unlabelled blocks; S(0,0) = 1, S(n,0) = 0 (n >= 1), S(n,1) = S(n,n) = 1` |
| 208 | `17275dce` | `Rule` | `S2 Recurrence` | `S(n,k) = k*S(n-1,k) + S(n-1,k-1) (n, k >= 1)` |
| 209 | `426a1ef6` | `Rule` | `S2 Explicit Formula` | `S(n,k) = (1/k!)*sum_(j=0..k) (-1)**(k-j)*C(k,j)*j**n` |
| 210 | `2dd9c08a` | `Rule` | `Powers as Falling Factorials` | `x**n = sum_(k=0..n) S(n,k)*(x)_k (S2 converts powers to falling factorials)` |
| 211 | `d2f0e7a6` | `Rule` | `Falling Factorials as Powers` | `(x)_n = sum_(k=0..n) s(n,k)*x**k with s the signed Stirling numbers of the first kind, s(n,k) = (-1)**(n-k)*c(n,k)` |
| 212 | `83cf3fcc` | `Rule` | `Rising Factorial and Unsigned First Kind` | `x^(n) = x*(x+1)*...*(x+n-1) = sum_(k) c(n,k)*x**k with c(n,k) unsigned Stirling numbers of the first kind` |
| 213 | `3a694346` | `Rule` | `S2 Special Columns` | `S(n,2) = 2**(n-1) - 1; S(n,3) = (3**(n-1) - 2**n + 1)/2; S(n,n-1) = C(n,2); S(n,n-2) = C(n,3) + 3*C(n,4)` |
| 214 | `3445c6fd` | `Rule` | `S2 Row Convolution (Vandermonde-Type)` | `S(n+1,k+1) = sum_(j=k..n) C(n,j)*S(j,k); also S(n+1,k+1) = sum_(j=k..n) (k+1)**(n-j)*S(j,k)` |
| 215 | `4e0df660` | `Rule` | `S2 Binomial Product` | `C(l+m,l)*S(n,l+m) = sum_k C(n,k)*S(k,l)*S(n-k,m)` |
| 216 | `eb5fe248` | `Rule` | `S2 Exponential Generating Functions` | `sum_n S(n,k)*x**n/n! = (e**x - 1)**k/k!; sum_(n,k) S(n,k)*y**k*x**n/n! = exp(y*(e**x-1))` |
| 217 | `eb5e4eae` | `Rule` | `S2 Ordinary Generating Function` | `sum_(n>=k) S(n,k)*x**n = x**k/((1-x)*(1-2x)*...*(1-kx)) (formal power series, k >= 1)` |
| 218 | `f2d51c9c` | `Rule` | `S2 Unimodality and Maximum` | `for fixed n the sequence S(n,k) in k is log-concave, hence unimodal, with one or two maxima; the maximising k is about n/ln(n)` |
| 219 | `19293c7c` | `Rule` | `S2 Dobinski-Type Formula` | `S(n,k) = (1/k!)*sum_(j=0..k) (-1)**(k-j)*C(k,j)*j**n; Dobinski: sum_k S(n,k)*x**k (Touchard polynomial) = e**(-x)*sum_(m>=0) m**n*x**m/m!` |
| 220 | `904ed116` | `Rule` | `Stirling Inversion` | `if a_n = sum_k S(n,k)*b_k then b_n = sum_k s(n,k)*a_k (matrices (S(n,k)) and (s(n,k)) are mutually inverse): sum_k S(n,k)*s(k,m) = delta_(nm)` |
| 221 | `0f4c69d5` | `Rule` | `Eulerian Polynomial via S2` | `A_n(t) = sum_(k=0..n) k!*S(n,k)*(t-1)**(n-k) where A_n(t) = sum_k A(n,k)*t**k is the Eulerian polynomial (A(n,k) = permutations with k descents)` |
| 222 | `c2c0bc53` | `Rule` | `Moment Interpretation` | `for Y ~ Poisson(1): E[Y**n] = Bell number B_n; for Y ~ Poisson(x): E[Y**n] = sum_k S(n,k)*x**k (Touchard polynomial)` |
| 223 | `0fa904e1` | `Rule` | `Stirling Numbers of the First Kind as Cycle Counts` | `c(n,k) = number of permutations of [n] with exactly k cycles; c(n,k) = (n-1)*c(n-1,k) + c(n-1,k-1); sum_k c(n,k) = n!` |
| 224 | `3a2bb197` | `Rule` | `S1 Special Columns` | `c(n,1) = (n-1)!; c(n,2) = (n-1)!*H_(n-1); c(n,n-1) = C(n,2); c(n,n-2) = (3n-1)*C(n,3)/4` |
| 225 | `62bd9b42` | `Rule` | `S1 Generating Functions` | `sum_k c(n,k)*x**k = x*(x+1)*...*(x+n-1); sum_n c(n,k)*t**n/n! = (-ln(1-t))**k/k!; sum_(n,k) c(n,k)*x**k*t**n/n! = (1-t)**(-x)` |
| 226 | `073074e1` | `Rule` | `S1 Explicit Sum over Compositions` | `c(n,k) = sum_(1 <= j_1 < ... < j_(n-k) <= n-1) j_1*j_2*...*j_(n-k) (elementary symmetric polynomial e_(n-k)(1,...,n-1))` |
| 227 | `5834be73` | `Rule` | `Cycles of a Random Permutation` | `the number of cycles of a uniform random permutation of [n] has mean H_n = sum_(j=1..n) 1/j and variance H_n - sum_(j=1..n) 1/j**2; sum_k k*c(n,k) = n!*H_n` |
| 228 | `7c558903` | `Rule` | `S1 Signed Row Sums` | `sum_k s(n,k) = 1 for n = 0, 1 and 0 for n >= 2 (the falling factorial (x)_n vanishes at x = 1 for n >= 2), where s(n,k) = (-1)**(n-k)*c(n,k)` |
| 229 | `71b85ca5` | `Rule` | `S1 and Harmonic Numbers` | `c(n+1,2) = n!*H_n; c(n+1,3) = n!*(H_n**2 - H_n**(2))/2 with H_n**(2) = sum 1/j**2` |
| 230 | `7c44de34` | `Rule` | `Lah Numbers` | `L(n,k) = C(n-1,k-1)*n!/k! = number of ways to partition [n] into k nonempty linearly ordered lists; recurrence L(n+1,k) = (n+k)*L(n,k) + L(n,k-1)` |
| 231 | `eb49197f` | `Rule` | `Lah Numbers as Factorial Conversion` | `x^(n) = sum_k L(n,k)*(x)_k: rising factorial in terms of falling factorials` |
| 232 | `35499929` | `Rule` | `Lah Number Row Sums` | `sum_k L(n,k) = number of sets of lists: 1, 1, 3, 13, 73, 501, 4051, 37633, 394353 for n = 0..8; recurrence a(n) = (2n-1)*a(n-1) - (n-1)*(n-2)*a(n-2)` |
| 233 | `db70ce3f` | `Rule` | `Lah Inversion` | `the signed Lah matrix ((-1)**(n-k)*L(n,k)) is the inverse of (L(n,k)); the Lah matrix is an involution up to the sign twist` |
| 234 | `06d82165` | `Rule` | `Lah and Stirling Factorisation` | `L(n,k) = sum_j c(n,j)*S(j,k): the Lah triangle is the product of the unsigned first-kind and second-kind Stirling triangles` |


#### P03.C02 Bell Numbers and Relatives  (leaves 235..253, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 235 | `a17c204c` | `Rule` | `Bell Number Definition` | `B_n = sum_k S(n,k) = number of partitions of an n-set; B_0 = 1` |
| 236 | `1b6069e6` | `Rule` | `Bell Recurrence` | `B_(n+1) = sum_(k=0..n) C(n,k)*B_k` |
| 237 | `81f45f33` | `Rule` | `Bell Exponential Generating Function` | `sum_n B_n*x**n/n! = exp(e**x - 1)` |
| 238 | `1b00b5b0` | `Rule` | `Dobinski Formula` | `B_n = (1/e)*sum_(k>=0) k**n/k! (n >= 0)` |
| 239 | `db84f042` | `Rule` | `Touchard Congruence` | `B_(n+p) = B_n + B_(n+1) (mod p) for every prime p; hence the Bell numbers mod p are periodic with period dividing (p**p - 1)/(p - 1)` |
| 240 | `eab31f40` | `Rule` | `Bell Triangle (Aitken Array)` | `rows start with the last entry of the previous row and each entry is left neighbour plus entry above-left; first entries are B_n and row ends are B_(n+1)` |
| 241 | `75b6a4b4` | `Rule` | `Bell Numbers by Lattice Moments` | `B_n is the n-th moment of the Poisson distribution with mean 1; the Hankel determinants det(B_(i+j))_(0..n) = prod_(k=0..n) k!` |
| 242 | `769d339f` | `Rule` | `Bell Asymptotics: ln B_n = n*(ln n - ln ln n - 1 + (ln ln n)/ln n + 1/ln n + O((ln ln n/ln n)**2)) as n` | `inf (de Bruijn); the saddle point lambda solves lambda*e**lambda = n, i.e. lambda = W(n)` |
| 243 | `450c9066` | `Rule` | `Bell Parity and Prime Bell Numbers` | `B_n mod 2 has period 3: B_n is even iff n = 2 (mod 3); the Bell numbers B_n that are prime for n <= 15 are B_2 = 2, B_3 = 5, B_7 = 877, B_13 = 27644437` |
| 244 | `f1f251ce` | `Rule` | `Complete Bell Polynomials` | `B_n(x_1..x_n) = sum_k B_(n,k)(x_1..x_(n-k+1)) over set partitions of [n]; x_i = 1 gives the Bell number B_n, x_i = (i-1)! gives n! (permutations by cycles), x_i = 1 for i <= 2 and 0 otherwise gives the involution number` |
| 245 | `d3fde583` | `Rule` | `Faa di Bruno via Set Partitions` | `(f o g)^(n)(t) = sum over set partitions P of [n] of f^(\|P\|)(g(t))*prod_(B in P) g^(\|B\|)(t); the number of terms is the Bell number B_n` |
| 246 | `9e4ccdd3` | `Rule` | `Ordered Bell (Fubini) Numbers` | `a(n) = sum_k k!*S(n,k) = number of weak orders (ordered set partitions) on [n]: 1, 1, 3, 13, 75, 541, 4683, 47293; e.g.f. 1/(2 - e**x); a(n) = sum_k C(n,k)*a(n-k)` |
| 247 | `b9ab5bb3` | `Rule` | `Fubini Asymptotics: a(n) ~ n!/(2*(ln 2)**(n+1)) as n` | `inf (dominant singularity x = ln 2); a(n) is odd for all n >= 0` |
| 248 | `90f9b908` | `Rule` | `Set Partitions into Blocks of Size at Most 2` | `involution numbers I_n = sum_k n!/(2**k*k!*(n-2k)!): 1, 1, 2, 4, 10, 26, 76, 232 (e.g.f. exp(x + x**2/2))` |
| 249 | `f97700b1` | `Rule` | `Set Partitions with No Singletons` | `number of partitions of [n] with all blocks of size >= 2 (e.g.f. exp(e**x - 1 - x)): 1, 0, 1, 1, 4, 11, 41, 162 for n = 0..7` |
| 250 | `e1002e37` | `Rule` | `Set Partitions with No Two Consecutive Integers in a Block` | `partitions of [n] in which no block contains two consecutive integers: 1, 1, 2, 5, 15, 52, 203 for n = 1..7, equal to B_(n-1) (Bell numbers)` |
| 251 | `b3329813` | `Rule` | `Noncrossing Partitions` | `noncrossing partitions of [n] counted by Catalan numbers C_n = C(2n,n)/(n+1); partitions with k blocks by Narayana numbers N(n,k) = C(n,k)*C(n,k-1)/n` |
| 252 | `b5404789` | `Rule` | `Nonnesting Partitions` | `set partitions with no nesting arcs are also counted by Catalan numbers (Stanley); partitions avoiding both crossings and nestings are the 'both' class counted by Motzkin-type numbers` |
| 253 | `4886a948` | `Rule` | `Set Partitions into Odd/Even-Sized Blocks` | `partitions of [n] with all blocks of odd size: e.g.f. exp(sinh x): 1, 1, 1, 2, 5, 12, 37, 128, 457; all blocks even: e.g.f. exp(cosh x - 1): 1, 0, 1, 0, 4, 0, 31` |


#### P03.C03 Stirling and Lah Triangles  (leaves 254..301, 48 leaves)

| ord | key | kind | expression | entries k = 0..n (or k = 1..n where noted) |
|---:|:---|:---|:---|:---|
| | | | **Stirling numbers of the second kind S(n,k), k = 1..n** | |
| 254 | `a53bea6c` | `Row` | `S(n,k), n = 1` | `1` |
| 255 | `a83bef25` | `Row` | `S(n,k), n = 2` | `1, 1` |
| 256 | `a73bed92` | `Row` | `S(n,k), n = 3` | `1, 3, 1` |
| 257 | `a23be5b3` | `Row` | `S(n,k), n = 4` | `1, 7, 6, 1` |
| 258 | `a13be420` | `Row` | `S(n,k), n = 5` | `1, 15, 25, 10, 1` |
| 259 | `a43be8d9` | `Row` | `S(n,k), n = 6` | `1, 31, 90, 65, 15, 1` |
| 260 | `a33be746` | `Row` | `S(n,k), n = 7` | `1, 63, 301, 350, 140, 21, 1` |
| 261 | `ae3bf897` | `Row` | `S(n,k), n = 8` | `1, 127, 966, 1701, 1050, 266, 28, 1` |
| 262 | `ad3bf704` | `Row` | `S(n,k), n = 9` | `1, 255, 3025, 7770, 6951, 2646, 462, 36, 1` |
| 263 | `7951eed4` | `Row` | `S(n,k), n = 10` | `1, 511, 9330, 34105, 42525, 22827, 5880, 750, 45, 1` |
| 264 | `7a51f067` | `Row` | `S(n,k), n = 11` | `1, 1023, 28501, 145750, 246730, 179487, 63987, 11880, 1155, 55, 1` |
| 265 | `7b51f1fa` | `Row` | `S(n,k), n = 12` | `1, 2047, 86526, 611501, 1379400, 1323652, 627396, 159027, 22275, 1705, 66, 1` |
| 266 | `7c51f38d` | `Row` | `S(n,k), n = 13` | `1, 4095, 261625, 2532530, 7508501, 9321312, 5715424, 1899612, 359502, 39325, 2431, 78, 1` |
| 267 | `7551e888` | `Row` | `S(n,k), n = 14` | `1, 8191, 788970, 10391745, 40075035, 63436373, 49329280, 20912320, 5135130, 752752, 66066, 3367, 91, 1` |
| | | | **Unsigned Stirling numbers of the first kind c(n,k), k = 0..n** | |
| 268 | `d39779cf` | `Row` | `c(n,k), n = 0` | `1` |
| 269 | `d297783c` | `Row` | `c(n,k), n = 1` | `0, 1` |
| 270 | `d5977cf5` | `Row` | `c(n,k), n = 2` | `0, 1, 1` |
| 271 | `d4977b62` | `Row` | `c(n,k), n = 3` | `0, 2, 3, 1` |
| 272 | `cf977383` | `Row` | `c(n,k), n = 4` | `0, 6, 11, 6, 1` |
| 273 | `ce9771f0` | `Row` | `c(n,k), n = 5` | `0, 24, 50, 35, 10, 1` |
| 274 | `d19776a9` | `Row` | `c(n,k), n = 6` | `0, 120, 274, 225, 85, 15, 1` |
| 275 | `d0977516` | `Row` | `c(n,k), n = 7` | `0, 720, 1764, 1624, 735, 175, 21, 1` |
| 276 | `db978667` | `Row` | `c(n,k), n = 8` | `0, 5040, 13068, 13132, 6769, 1960, 322, 28, 1` |
| 277 | `da9784d4` | `Row` | `c(n,k), n = 9` | `0, 40320, 109584, 118124, 67284, 22449, 4536, 546, 36, 1` |
| 278 | `9071fae4` | `Row` | `c(n,k), n = 10` | `0, 362880, 1026576, 1172700, 723680, 269325, 63273, 9450, 870, 45, 1` |
| 279 | `9171fc77` | `Row` | `c(n,k), n = 11` | `0, 3628800, 10628640, 12753576, 8409500, 3416930, 902055, 157773, 18150, 1320, 55, 1` |
| 280 | `9271fe0a` | `Row` | `c(n,k), n = 12` | `0, 39916800, 120543840, 150917976, 105258076, 45995730, 13339535, 2637558, 357423, 32670, 1925, 66, 1` |
| | | | **Lah numbers L(n,k), k = 1..n** | |
| 281 | `cec3aa1f` | `Row` | `L(n,k), n = 1` | `1` |
| 282 | `cfc3abb2` | `Row` | `L(n,k), n = 2` | `2, 1` |
| 283 | `d0c3ad45` | `Row` | `L(n,k), n = 3` | `6, 6, 1` |
| 284 | `c9c3a240` | `Row` | `L(n,k), n = 4` | `24, 36, 12, 1` |
| 285 | `cac3a3d3` | `Row` | `L(n,k), n = 5` | `120, 240, 120, 20, 1` |
| 286 | `cbc3a566` | `Row` | `L(n,k), n = 6` | `720, 1800, 1200, 300, 30, 1` |
| 287 | `ccc3a6f9` | `Row` | `L(n,k), n = 7` | `5040, 15120, 12600, 4200, 630, 42, 1` |
| 288 | `d5c3b524` | `Row` | `L(n,k), n = 8` | `40320, 141120, 141120, 58800, 11760, 1176, 56, 1` |
| 289 | `d6c3b6b7` | `Row` | `L(n,k), n = 9` | `362880, 1451520, 1693440, 846720, 211680, 28224, 2016, 72, 1` |
| 290 | `ad04e7fd` | `Row` | `L(n,k), n = 10` | `3628800, 16329600, 21772800, 12700800, 3810240, 635040, 60480, 3240, 90, 1` |
| | | | **Bell triangle rows** | |
| 291 | `eca77909` | `Row` | `Aitken row 0` | `1` |
| 292 | `eba77776` | `Row` | `Aitken row 1` | `1, 2` |
| 293 | `eaa775e3` | `Row` | `Aitken row 2` | `2, 3, 5` |
| 294 | `e9a77450` | `Row` | `Aitken row 3` | `5, 7, 10, 15` |
| 295 | `f0a77f55` | `Row` | `Aitken row 4` | `15, 20, 27, 37, 52` |
| 296 | `efa77dc2` | `Row` | `Aitken row 5` | `52, 67, 87, 114, 151, 203` |
| 297 | `eea77c2f` | `Row` | `Aitken row 6` | `203, 255, 322, 409, 523, 674, 877` |
| 298 | `eda77a9c` | `Row` | `Aitken row 7` | `877, 1080, 1335, 1657, 2066, 2589, 3263, 4140` |
| 299 | `f4a785a1` | `Row` | `Aitken row 8` | `4140, 5017, 6097, 7432, 9089, 11155, 13744, 17007, 21147` |
| 300 | `f3a7840e` | `Row` | `Aitken row 9` | `21147, 25287, 30304, 36401, 43833, 52922, 64077, 77821, 94828, 115975` |
| 301 | `3ea0c332` | `Row` | `Aitken row 10` | `115975, 137122, 162409, 192713, 229114, 272947, 325869, 389946, 467767, 562595, 678570` |


#### P03.C04 Bell, Fubini and Related Sequences  (leaves 302..312, 11 leaves)

| ord | key | kind | expression | formula and terms |
|---:|:---|:---|:---|:---|
| | | | **Set-partition families (first terms, n = 0, 1, 2, ...)** | |
| 302 | `97a6bbdd` | `Row` | `Bell numbers B_n` | `sum_k S(n,k): 1, 1, 2, 5, 15, 52, 203, 877, 4140, 21147, 115975, 678570, 4213597, 27644437, 190899322, 1382958545, 10480142147, 82864869804, 682076806159, 5832742205057, 51724158235372 for n = 0..20` |
| 303 | `93425275` | `Row` | `Fubini numbers (ordered set partitions)` | `sum_k k!*S(n,k): 1, 1, 3, 13, 75, 541, 4683, 47293, 545835, 7087261, 102247563, 1622632573, 28091567595, 526858348381 for n = 0..13` |
| 304 | `ac11a378` | `Row` | `Partitions of [n] into pairs and singletons (involutions)` | `I_n = I_(n-1) + (n-1)*I_(n-2): 1, 1, 2, 4, 10, 26, 76, 232, 764, 2620, 9496, 35696, 140152, 568504 for n = 0..13` |
| 305 | `54b87a30` | `Row` | `Sets of lists (Lah row sums)` | `sum_k L(n,k): 1, 1, 3, 13, 73, 501, 4051, 37633, 394353, 4596553, 58941091, 824073141 for n = 0..11` |
| 306 | `b12f2114` | `Row` | `Bell numbers of second order, sum_k k*S(n,k)` | `sum_k k*S(n,k) = B_(n+1) - B_n: 0, 1, 3, 10, 37, 151, 674, 3263, 17007, 94828, 562595, 3535027 for n = 0..11` |
| 307 | `63c47b4a` | `Row` | `Number of equivalence relations with exactly 2 classes` | `S(n,2) = 2**(n-1) - 1: 1, 3, 7, 15, 31, 63, 127, 255, 511, 1023, 2047, 4095, 8191 for n = 2..14` |
| 308 | `ea195ba4` | `Row` | `Stirling numbers S(n,3)` | `(3**(n-1) - 2**n + 1)/2: 1, 6, 25, 90, 301, 966, 3025, 9330, 28501, 86526, 261625, 788970 for n = 3..14` |
| 309 | `e20805eb` | `Row` | `Stirling numbers S(n,4)` | `(4**n - 4*3**n + 6*2**n - 4)/24: 1, 10, 65, 350, 1701, 7770, 34105, 145750, 611501, 2532530 for n = 4..13` |
| 310 | `03646e47` | `Row` | `Unsigned Stirling c(n,2) (permutations with two cycles)` | `(n-1)!*H_(n-1): 1, 3, 11, 50, 274, 1764, 13068, 109584, 1026576, 10628640, 120543840, 1486442880 for n = 2..13` |
| 311 | `16e0c413` | `Row` | `Unsigned Stirling c(n,3)` | `coefficient of x**3 in x(x+1)...(x+n-1): 1, 6, 35, 225, 1624, 13132, 118124, 1172700, 12753576, 150917976 for n = 3..12` |
| 312 | `f5469c70` | `Row` | `Number of partitions of [n] into blocks of size at most 3` | `e.g.f. exp(x + x**2/2 + x**3/6): 1, 1, 2, 5, 14, 46, 166, 652, 2780 for n = 0..8` |


### Part P04 — CATALAN, SCHROEDER, MOTZKIN AND LATTICE-PATH NUMBER FAMILIES  (leaves 313..415)


#### P04.C01 Catalan Numbers - Definitions and Interpretations  (leaves 313..334, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 313 | `d2da6713` | `Rule` | `Catalan Number Formulas` | `C_n = C(2n,n)/(n+1) = C(2n,n) - C(2n,n+1) = (2n)!/(n!*(n+1)!); C_0 = 1` |
| 314 | `b5e3689c` | `Rule` | `Catalan Recurrences` | `C_(n+1) = sum_(k=0..n) C_k*C_(n-k); C_(n+1) = 2*(2n+1)/(n+2)*C_n; C_n = (4n-2)/(n+1)*C_(n-1)` |
| 315 | `5b71c7a1` | `Rule` | `Catalan Generating Function` | `sum_n C_n*x**n = (1 - sqrt(1-4x))/(2x) = 2/(1 + sqrt(1-4x)), radius of convergence 1/4; C(x) = 1 + x*C(x)**2` |
| 316 | `761e46c1` | `Rule` | `Catalan Asymptotics: C_n ~ 4**n/(n**(3/2)*sqrt(pi)) * (1 - 9/(8n) + 145/(128*n**2) - ...) as n` | `inf` |
| 317 | `16351752` | `Rule` | `Catalan Divisibility and Parity` | `C_n is odd iff n = 2**k - 1; C_n = 1 (mod 2) count; the 2-adic valuation of C_n equals s_2(n+1) - 1; C_n prime only for n = 2, 3 (values 2, 5)` |
| 318 | `1ed9e6a0` | `Rule` | `Dyck Paths` | `lattice paths from (0,0) to (2n,0) with steps (1,1), (1,-1) never going below the x-axis, equivalently balanced parenthesisations of n pairs, are counted by C_n` |
| 319 | `abcc3371` | `Rule` | `Binary Trees and Plane Trees` | `C_n = number of binary trees with n internal nodes = plane (ordered) trees with n+1 nodes = full binary trees with n+1 leaves = triangulations of a convex (n+2)-gon` |
| 320 | `f7101482` | `Rule` | `Triangulations of a Convex Polygon: number of triangulations of a convex (n+2)-gon` | `C_n (Euler-Segner recurrence T(m) = sum T(i)*T(m-1-i))` |
| 321 | `0aa66df0` | `Rule` | `Noncrossing Matchings: noncrossing perfect matchings of 2n points on a circle` | `C_n; noncrossing partitions of [n] -> C_n` |
| 322 | `da826260` | `Rule` | `Stack-Sortable and 231-Avoiding Permutations` | `permutations of [n] sortable by one stack are exactly those avoiding 231 and number C_n; all six patterns of length 3 are avoided by C_n permutations` |
| 323 | `48681ef5` | `Rule` | `Standard Young Tableaux of Two Rows: SYT of shape (n,n)` | `C_n; ballot sequences of length 2n with two candidates` |
| 324 | `3cfe870c` | `Rule` | `Catalan Monotone Paths Below the Diagonal: monotone lattice paths from (0,0) to (n,n) staying weakly below the diagonal` | `C_n; paths staying strictly below except endpoints -> C_(n-1)` |
| 325 | `b1a1efad` | `Rule` | `Non-Crossing Handshakes and Rooted Plane Trees: ways 2n people seated at a round table can shake hands without crossing` | `C_n` |
| 326 | `aba43d85` | `Rule` | `Catalan and Mountain Ranges: Dyck-path peaks: number of Dyck paths of semilength n with k peaks` | `Narayana N(n,k) = C(n,k)*C(n,k-1)/n; total height sums relate to 4**n` |
| 327 | `6a9ebd91` | `Rule` | `Hankel Determinants of Catalan Numbers` | `det(C_(i+j))_(0..n) = 1 and det(C_(i+j+1))_(0..n) = 1 for all n >= 0` |
| 328 | `68d86e99` | `Rule` | `Catalan Sum of Squares and Moments` | `sum_(k=0..n) C_k*C_(n-k) = C_(n+1); C_n = (1/(2*pi))*integral(0..4) x**n*sqrt((4-x)/x) dx (Catalan numbers are moments of the Marchenko-Pastur law with ratio 1)` |
| 329 | `80060252` | `Rule` | `Ballot Problem: number of sequences with a votes for A and b votes for B (a > b) in which A is strictly ahead throughout` | `(a-b)/(a+b)*C(a+b,a); probability (a-b)/(a+b)` |
| 330 | `d86f3994` | `Rule` | `Catalan Triangle (Ballot Numbers)` | `B(n,k) = C(n+k,k)*(n-k+1)/(n+1) = C(n+k,k) - C(n+k,k-1) counts paths with n up and k down steps never below the axis; B(n,n) = C_n; B(n,k) = B(n-1,k) + B(n,k-1)` |
| 331 | `68774019` | `Rule` | `Chung-Feller Theorem` | `among the C(2n,n) paths with n up and n down steps, the number with exactly k steps above the axis is C_n for every k = 0..n (uniform)` |
| 332 | `65aae399` | `Rule` | `Fuss-Catalan Numbers` | `C_n^(p) = C(p*n,n)/((p-1)*n+1) counts p-ary trees with n internal nodes; p = 2 gives Catalan, p = 3: 1, 1, 3, 12, 55, 273, 1428` |
| 333 | `5ca50176` | `Rule` | `Raney Numbers` | `R_(p,r)(n) = r*C(n*p+r,n)/(n*p+r) is the coefficient of x**n in B_p(x)**r where B_p(x) = 1 + x*B_p(x)**p; r = 1 gives Fuss-Catalan` |
| 334 | `09da6494` | `Rule` | `Lagrange Inversion Origin of Catalan` | `the tree function T(x) = x*e**T(x) and the Catalan series C(x) = 1 + x*C(x)**2 satisfy [x**n] C(x)**r = r/(2n+r)*C(2n+r,n) (ballot form of Lagrange inversion)` |


#### P04.C02 Schroeder, Motzkin, Delannoy and Related Path Numbers  (leaves 335..351, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 335 | `8c27d2c7` | `Rule` | `Large Schroeder Numbers` | `S_n = sum_k C(n,k)*C(n+k,k)/(k+1) counts Schroeder paths from (0,0) to (n,n) with steps (1,0), (0,1), (1,1) staying weakly below the diagonal: 1, 2, 6, 22, 90, 394, 1806, 8558` |
| 336 | `a988c8ff` | `Rule` | `Large Schroeder Recurrence: (n+1)*S_n = 3*(2n-1)*S_(n-1) - (n-2)*S_(n-2) (n >= 2); S_n grows like (3+2*sqrt(2))**n, the ratio S_(n+1)/S_n` | `3+2*sqrt(2) = 5.8284...` |
| 337 | `85501c32` | `Rule` | `Little Schroeder Numbers` | `s_n = S_n/2 for n >= 1: 1, 3, 11, 45, 197, 903, 4279 for n = 1..7 (dissections of a convex (n+2)-gon by non-crossing diagonals); (n+1)*s_n = 3*(2n-1)*s_(n-1) - (n-2)*s_(n-2) (n >= 3)` |
| 338 | `0a099fb0` | `Rule` | `Schroeder Generating Function` | `S(x) = sum S_n*x**n satisfies x*S**2 - (1-x)*S + 1 = 0, so S(x) = (1 - x - sqrt(1 - 6x + x**2))/(2x), radius of convergence 3 - 2*sqrt(2) = 0.17157...` |
| 339 | `f503a2d7` | `Rule` | `Motzkin Numbers` | `M_n = sum_k C(n,2k)*C_k counts Motzkin paths (steps up, down, level, never below 0, ending at 0): 1, 1, 2, 4, 9, 21, 51, 127, 323, 835` |
| 340 | `e4bd77d9` | `Rule` | `Motzkin Recurrence` | `(n+2)*M_n = (2n+1)*M_(n-1) + 3*(n-1)*M_(n-2) (n >= 2); M_n grows like 3**n/n**(3/2): M_n ~ 3**(n+1)*sqrt(3)/(2*sqrt(pi)*n**(3/2))` |
| 341 | `87084f8a` | `Rule` | `Motzkin Chords and Noncrossing Matching Count` | `M_n = number of ways to draw any number of non-intersecting chords joining n points on a circle (no point in two chords); also noncrossing partitions of [n] with blocks of size at most 2` |
| 342 | `b95f4eb4` | `Rule` | `Motzkin and Catalan Binomial Relations` | `C_(n+1) = sum_k C(n,k)*M_k and C_n = sum_k C(n,k)*R_k (binomial transforms of Motzkin and Riordan numbers)` |
| 343 | `f841db72` | `Rule` | `Riordan Numbers` | `R_n = number of Motzkin paths of length n with no level step at height 0 = sum_k (-1)**(n-k)*C(n,k)*C_k: 1, 0, 1, 1, 3, 6, 15, 36, 91, 232; M_n = R_n + R_(n+1)` |
| 344 | `03cd8101` | `Rule` | `Fine Numbers` | `F_n = number of Dyck paths of semilength n with no hill (no peak at height 1): 1, 0, 1, 2, 6, 18, 57, 186; C_n = 2*F_n + F_(n-1)` |
| 345 | `ced665dc` | `Rule` | `Central Delannoy Numbers` | `D(n) = sum_k C(n,k)*C(n+k,k) = sum_k C(n,k)**2*2**k counts lattice paths (0,0) to (n,n) with steps (1,0), (0,1), (1,1): 1, 3, 13, 63, 321, 1683, 8989` |
| 346 | `8b91fb19` | `Rule` | `Delannoy Recurrence and Array` | `D(m,n) = D(m-1,n) + D(m,n-1) + D(m-1,n-1), D(m,0) = D(0,n) = 1; D(m,n) = sum_k C(m,k)*C(n,k)*2**k; central: n*D(n) = 3*(2n-1)*D(n-1) - (n-1)*D(n-2)` |
| 347 | `450bb7ed` | `Rule` | `Delannoy and Schroeder` | `S_n = sum of Delannoy paths staying weakly below the diagonal; central Delannoy numbers are the coefficients of 1/sqrt(1-6x+x**2), Schroeder numbers those of (1-x-sqrt(1-6x+x**2))/(2x)` |
| 348 | `b8c2ec10` | `Rule` | `Narayana Numbers` | `N(n,k) = C(n,k)*C(n,k-1)/n (1 <= k <= n) counts Dyck paths of semilength n with k peaks and noncrossing partitions of [n] with k blocks; symmetric N(n,k) = N(n,n+1-k); sum_k N(n,k) = C_n` |
| 349 | `8954b329` | `Rule` | `Narayana Polynomials` | `N_n(t) = sum_k N(n,k)*t**k is palindromic, real-rooted (all roots negative), N_n(1) = C_n and N_n(2) = S_n (large Schroeder number)` |
| 350 | `8484e287` | `Rule` | `Baxter Numbers` | `Baxter permutations (avoiding the vincular patterns 2-41-3 and 3-14-2) number B(n) = sum_k C(n+1,k-1)*C(n+1,k)*C(n+1,k+1)/(C(n+1,1)*C(n+1,2)): 1, 2, 6, 22, 92, 422, 2074` |
| 351 | `9e7f962b` | `Rule` | `Lattice Paths with Given Steps` | `paths of length n from 0 to 0 with step set {+1,-1} never below 0: C(n,n/2)-C(n,n/2+1); step set {+1,0,-1}: Motzkin; step set {+1,-1} unrestricted: C(n,n/2); step set {+1,+1',-1}: Schroeder-type` |


#### P04.C03 Path Number Triangles  (leaves 352..401, 50 leaves)

| ord | key | kind | expression | entries |
|---:|:---|:---|:---|:---|
| | | | **Narayana triangle N(n,k), k = 1..n** | |
| 352 | `cc78220d` | `Row` | `N(n,k), n = 1` | `1` |
| 353 | `c9781d54` | `Row` | `N(n,k), n = 2` | `1, 1` |
| 354 | `ca781ee7` | `Row` | `N(n,k), n = 3` | `1, 3, 1` |
| 355 | `c7781a2e` | `Row` | `N(n,k), n = 4` | `1, 6, 6, 1` |
| 356 | `c8781bc1` | `Row` | `N(n,k), n = 5` | `1, 10, 20, 10, 1` |
| 357 | `c5781708` | `Row` | `N(n,k), n = 6` | `1, 15, 50, 50, 15, 1` |
| 358 | `c678189b` | `Row` | `N(n,k), n = 7` | `1, 21, 105, 175, 105, 21, 1` |
| 359 | `c37813e2` | `Row` | `N(n,k), n = 8` | `1, 28, 196, 490, 490, 196, 28, 1` |
| 360 | `c4781575` | `Row` | `N(n,k), n = 9` | `1, 36, 336, 1176, 1764, 1176, 336, 36, 1` |
| 361 | `1e1de607` | `Row` | `N(n,k), n = 10` | `1, 45, 540, 2520, 5292, 5292, 2520, 540, 45, 1` |
| 362 | `1d1de474` | `Row` | `N(n,k), n = 11` | `1, 55, 825, 4950, 13860, 19404, 13860, 4950, 825, 55, 1` |
| | | | **Catalan (ballot) triangle B(n,k), k = 0..n** | |
| 363 | `d9ee6ebe` | `Row` | `B(n,k), n = 0` | `1` |
| 364 | `daee7051` | `Row` | `B(n,k), n = 1` | `1, 1` |
| 365 | `d7ee6b98` | `Row` | `B(n,k), n = 2` | `1, 2, 2` |
| 366 | `d8ee6d2b` | `Row` | `B(n,k), n = 3` | `1, 3, 5, 5` |
| 367 | `ddee750a` | `Row` | `B(n,k), n = 4` | `1, 4, 9, 14, 14` |
| 368 | `deee769d` | `Row` | `B(n,k), n = 5` | `1, 5, 14, 28, 42, 42` |
| 369 | `dbee71e4` | `Row` | `B(n,k), n = 6` | `1, 6, 20, 48, 90, 132, 132` |
| 370 | `dcee7377` | `Row` | `B(n,k), n = 7` | `1, 7, 27, 75, 165, 297, 429, 429` |
| 371 | `d1ee6226` | `Row` | `B(n,k), n = 8` | `1, 8, 35, 110, 275, 572, 1001, 1430, 1430` |
| 372 | `d2ee63b9` | `Row` | `B(n,k), n = 9` | `1, 9, 44, 154, 429, 1001, 2002, 3432, 4862, 4862` |
| 373 | `065ae8b3` | `Row` | `B(n,k), n = 10` | `1, 10, 54, 208, 637, 1638, 3640, 7072, 11934, 16796, 16796` |
| | | | **Delannoy array D(m,n), n = 0..8** | |
| 374 | `65d30feb` | `Row` | `D(m,n), m = 0` | `1, 1, 1, 1, 1, 1, 1, 1, 1` |
| 375 | `64d30e58` | `Row` | `D(m,n), m = 1` | `1, 3, 5, 7, 9, 11, 13, 15, 17` |
| 376 | `67d31311` | `Row` | `D(m,n), m = 2` | `1, 5, 13, 25, 41, 61, 85, 113, 145` |
| 377 | `66d3117e` | `Row` | `D(m,n), m = 3` | `1, 7, 25, 63, 129, 231, 377, 575, 833` |
| 378 | `69d31637` | `Row` | `D(m,n), m = 4` | `1, 9, 41, 129, 321, 681, 1289, 2241, 3649` |
| 379 | `68d314a4` | `Row` | `D(m,n), m = 5` | `1, 11, 61, 231, 681, 1683, 3653, 7183, 13073` |
| 380 | `6bd3195d` | `Row` | `D(m,n), m = 6` | `1, 13, 85, 377, 1289, 3653, 8989, 19825, 40081` |
| 381 | `6ad317ca` | `Row` | `D(m,n), m = 7` | `1, 15, 113, 575, 2241, 7183, 19825, 48639, 108545` |
| 382 | `5dd30353` | `Row` | `D(m,n), m = 8` | `1, 17, 145, 833, 3649, 13073, 40081, 108545, 265729` |
| | | | **Motzkin triangle T(n,k): paths of length n from 0 to height k** | |
| 383 | `747b31d4` | `Row` | `T(n,k), n = 0` | `1` |
| 384 | `757b3367` | `Row` | `T(n,k), n = 1` | `1, 1` |
| 385 | `767b34fa` | `Row` | `T(n,k), n = 2` | `2, 2, 1` |
| 386 | `777b368d` | `Row` | `T(n,k), n = 3` | `4, 5, 3, 1` |
| 387 | `707b2b88` | `Row` | `T(n,k), n = 4` | `9, 12, 9, 4, 1` |
| 388 | `717b2d1b` | `Row` | `T(n,k), n = 5` | `21, 30, 25, 14, 5, 1` |
| 389 | `727b2eae` | `Row` | `T(n,k), n = 6` | `51, 76, 69, 44, 20, 6, 1` |
| 390 | `737b3041` | `Row` | `T(n,k), n = 7` | `127, 196, 189, 133, 70, 27, 7, 1` |
| 391 | `6c7b253c` | `Row` | `T(n,k), n = 8` | `323, 512, 518, 392, 230, 104, 35, 8, 1` |
| 392 | `6d7b26cf` | `Row` | `T(n,k), n = 9` | `835, 1353, 1422, 1140, 726, 369, 147, 44, 9, 1` |
| | | | **Trinomial triangle: coefficients of (1+x+x**2)**n** | |
| 393 | `58e6f7bc` | `Row` | `n = 0` | `1` |
| 394 | `59e6f94f` | `Row` | `n = 1` | `1, 1, 1` |
| 395 | `5ae6fae2` | `Row` | `n = 2` | `1, 2, 3, 2, 1` |
| 396 | `5be6fc75` | `Row` | `n = 3` | `1, 3, 6, 7, 6, 3, 1` |
| 397 | `54e6f170` | `Row` | `n = 4` | `1, 4, 10, 16, 19, 16, 10, 4, 1` |
| 398 | `55e6f303` | `Row` | `n = 5` | `1, 5, 15, 30, 45, 51, 45, 30, 15, 5, 1` |
| 399 | `56e6f496` | `Row` | `n = 6` | `1, 6, 21, 50, 90, 126, 141, 126, 90, 50, 21, 6, 1` |
| 400 | `57e6f629` | `Row` | `n = 7` | `1, 7, 28, 77, 161, 266, 357, 393, 357, 266, 161, 77, 28, 7, 1` |
| 401 | `60e70454` | `Row` | `n = 8` | `1, 8, 36, 112, 266, 504, 784, 1016, 1107, 1016, 784, 504, 266, 112, 36, 8, 1` |


#### P04.C04 Catalan-Family Sequences  (leaves 402..415, 14 leaves)

| ord | key | kind | expression | formula and terms |
|---:|:---|:---|:---|:---|
| | | | **Terms for n = 0, 1, 2, ...** | |
| 402 | `e2eba59f` | `Row` | `Catalan numbers C_n` | `C(2n,n)/(n+1): 1, 1, 2, 5, 14, 42, 132, 429, 1430, 4862, 16796, 58786, 208012, 742900, 2674440, 9694845, 35357670, 129644790, 477638700, 1767263190, 6564120420, 24466267020, 91482563640, 343059613650, 1289904147324, 4861946401452 for n = 0..25` |
| 403 | `bcd0ae67` | `Row` | `Large Schroeder numbers` | `sum_k C(n,k)*C(n+k,k)/(k+1): 1, 2, 6, 22, 90, 394, 1806, 8558, 41586, 206098, 1037718, 5293446, 27297738, 142078746, 745387038, 3937603038, 20927156706, 111818026018 for n = 0..17` |
| 404 | `b3a78c77` | `Row` | `Motzkin numbers` | `sum_k C(n,2k)*C_k: 1, 1, 2, 4, 9, 21, 51, 127, 323, 835, 2188, 5798, 15511, 41835, 113634, 310572, 853467, 2356779, 6536382, 18199284, 50852019 for n = 0..20` |
| 405 | `9bb3213c` | `Row` | `Central Delannoy numbers` | `sum_k C(n,k)*C(n+k,k): 1, 3, 13, 63, 321, 1683, 8989, 48639, 265729, 1462563, 8097453, 45046719, 251595969, 1409933619, 7923848253, 44642381823 for n = 0..15` |
| 406 | `28ec4a12` | `Row` | `Riordan numbers` | `sum_k (-1)**(n-k)*C(n,k)*C_k: 1, 0, 1, 1, 3, 6, 15, 36, 91, 232, 603, 1585, 4213, 11298, 30537, 83097 for n = 0..15` |
| 407 | `d0aa3c61` | `Row` | `Fine numbers` | `Dyck paths with no hill: 1, 0, 1, 2, 6, 18, 57, 186 for n = 0..7` |
| 408 | `8f110211` | `Row` | `Central binomial coefficients` | `C(2n,n): 1, 2, 6, 20, 70, 252, 924, 3432, 12870, 48620, 184756, 705432, 2704156, 10400600 for n = 0..13` |
| 409 | `0f7717c3` | `Row` | `Fuss-Catalan numbers p = 3` | `C(3n,n)/(2n+1) (ternary trees): 1, 1, 3, 12, 55, 273, 1428, 7752, 43263, 246675, 1430715, 8414640 for n = 0..11` |
| 410 | `14771fa2` | `Row` | `Fuss-Catalan numbers p = 4` | `C(4n,n)/(3n+1): 1, 1, 4, 22, 140, 969, 7084, 53820, 420732, 3362260 for n = 0..9` |
| 411 | `9920c527` | `Row` | `Baxter numbers` | `sum_k C(n+1,k-1)*C(n+1,k)*C(n+1,k+1)/(C(n+1,1)*C(n+1,2)): 1, 2, 6, 22, 92, 422, 2074 for n = 1..7` |
| 412 | `b3223699` | `Row` | `Dyck paths of semilength n and height at most 2` | `2**(n-1) (n >= 1): 1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024 for n = 1..11` |
| 413 | `b2223506` | `Row` | `Dyck paths of semilength n and height at most 3` | `F_(2n-1) (odd-index Fibonacci numbers, n >= 1): 1, 2, 5, 13, 34, 89, 233, 610, 1597, 4181, 10946 for n = 1..11` |
| 414 | `caa2e8ad` | `Row` | `Number of central trinomial coefficients` | `[x**n](1+x+x**2)**n: 1, 1, 3, 7, 19, 51, 141, 393, 1107, 3139, 8953, 25653, 73789, 212941 for n = 0..13` |
| 415 | `cc474f46` | `Row` | `Schroeder paths little numbers` | `S_n/2 for n >= 1: 1, 3, 11, 45, 197, 903, 4279, 20793, 103049, 518859, 2646723 for n = 1..11` |


### Part P05 — PARTITIONS AND COMPOSITIONS  (leaves 416..482)


#### P05.C01 Integer Partitions - Counting and Generating Functions  (leaves 416..438, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 416 | `ff6cbf80` | `Rule` | `Partition Function p(n)` | `p(n) = number of multisets of positive integers with sum n; p(0) = 1: 1, 1, 2, 3, 5, 7, 11, 15, 22, 30, 42, 56, 77, 101, 135, 176, 231, 297, 385, 490, 627` |
| 417 | `bfb21383` | `Rule` | `Euler Product for Partitions` | `sum_n p(n)*x**n = prod_(k>=1) 1/(1 - x**k) (formal power series, convergent for abs(x) < 1)` |
| 418 | `897afdbe` | `Rule` | `Euler Pentagonal Number Theorem` | `prod_(k>=1) (1 - x**k) = sum_(j in Z) (-1)**j*x**(j*(3j-1)/2) = 1 - x - x**2 + x**5 + x**7 - x**12 - x**15 + ...` |
| 419 | `1f485a35` | `Rule` | `Partition Recurrence (Euler)` | `p(n) = sum_(j>=1) (-1)**(j+1)*(p(n - j(3j-1)/2) + p(n - j(3j+1)/2)) with p(m) = 0 for m < 0` |
| 420 | `3c7ce697` | `Rule` | `Divisor-Sum Recurrence for Partitions` | `n*p(n) = sum_(k=1..n) sigma(k)*p(n-k) with sigma the sum of divisors` |
| 421 | `66cfec8d` | `Rule` | `Hardy-Ramanujan Asymptotic: p(n) ~ exp(pi*sqrt(2n/3))/(4*n*sqrt(3)) as n` | `inf; relative error about 1 - pi/(sqrt(24n)) at leading order` |
| 422 | `bc763c3c` | `Rule` | `Rademacher Series` | `p(n) = (1/(pi*sqrt(2)))*sum_(k>=1) A_k(n)*sqrt(k)*d/dn [sinh((pi/k)*sqrt(2/3*(n-1/24)))/sqrt(n-1/24)] with Kloosterman-type sums A_k(n); the series converges and about sqrt(n) terms plus rounding give p(n) exactly` |
| 423 | `b46cf204` | `Rule` | `Ramanujan Congruences` | `p(5n+4) = 0 (mod 5), p(7n+5) = 0 (mod 7), p(11n+6) = 0 (mod 11); Ono: for every prime m >= 5 there are congruences p(An+B) = 0 (mod m)` |
| 424 | `f5cf530d` | `Rule` | `Partitions into Exactly k Parts` | `p(n,k) = p(n-1,k-1) + p(n-k,k); p(n,k) = number of partitions of n into exactly k parts = partitions of n with largest part k; p(n,1) = 1, p(n,2) = floor(n/2), p(n,3) = round(n**2/12)` |
| 425 | `8bdb634f` | `Rule` | `Partitions into At Most k Parts` | `number of partitions of n into at most k parts = coefficient of x**n in prod_(j=1..k) 1/(1-x**j) = partitions with all parts <= k` |
| 426 | `8aaa714e` | `Rule` | `Conjugation Symmetry` | `reflecting the Ferrers diagram gives a bijection between partitions with largest part k and partitions with exactly k parts; number of self-conjugate partitions of n equals the number of partitions into distinct odd parts` |
| 427 | `84806dae` | `Rule` | `Euler Distinct-Odd Theorem` | `number of partitions of n into distinct parts q(n) = number of partitions of n into odd parts: 1, 1, 1, 2, 2, 3, 4, 5, 6, 8, 10, 12, 15, 18, 22, 27` |
| 428 | `8c9a9da4` | `Rule` | `Glaisher Theorem` | `the number of partitions of n in which no part is divisible by m equals the number of partitions in which no part occurs m or more times (generalising Euler, m = 2)` |
| 429 | `65b53581` | `Rule` | `Distinct Parts Generating Function` | `sum_n q(n)*x**n = prod_(k>=1) (1 + x**k) = prod_(k>=1) 1/(1 - x**(2k-1)) = prod (1-x**(2k))/(1-x**k)` |
| 430 | `02ed06b7` | `Rule` | `Partitions into Parts of Bounded Size and Number` | `partitions of n fitting in a k x m box are the coefficients of the Gaussian binomial [k+m choose k]_q (see Gaussian Binomial Coefficients)` |
| 431 | `39191fa9` | `Rule` | `Partitions with Parts from a Set` | `number of partitions of n with parts in S = [x**n] prod_(s in S) 1/(1-x**s); coin change: ways to make 100 from {1,5,10,25,50} = 292` |
| 432 | `fd52bcc4` | `Rule` | `Partitions into Primes` | `number of partitions of n into prime parts: 1, 0, 1, 1, 1, 2, 2, 3, 3, 4, 5, 6, 7, 9, 10 for n = 0..14` |
| 433 | `cfd1c947` | `Rule` | `Partitions into Powers of 2` | `binary partitions b(n): b(2n+1) = b(2n), b(2n) = b(2n-1) + b(n): 1, 1, 2, 2, 4, 4, 6, 6, 10, 10, 14, 14, 20, 20, 26` |
| 434 | `a539f476` | `Rule` | `Durfee Square Decomposition` | `sum_n p(n)*x**n = sum_(k>=0) x**(k*k)/((1-x)*(1-x**2)*...*(1-x**k))**2 (a partition splits into a k x k Durfee square and two partitions with at most k parts)` |
| 435 | `b4508629` | `Rule` | `Frobenius Coordinates` | `a partition with Durfee square of size r corresponds to Frobenius symbol (a_1 > ... > a_r >= 0 / b_1 > ... > b_r >= 0) with n = r + sum a_i + sum b_i; the number of partitions of n with Durfee size r is the coefficient of x**n in x**(r*r)/prod_(j<=r)(1-x**j)**2` |
| 436 | `86b9ffa7` | `Rule` | `Partitions of n with Largest Part at Most k and Gaussian Symmetry: number of partitions of n into at most k parts each at most m is symmetric under n` | `k*m - n and unimodal (Sylvester)` |
| 437 | `4cc06465` | `Rule` | `Rogers-Ramanujan Identities` | `sum_(n>=0) q**(n*n)/((1-q)...(1-q**n)) = prod_(k>=0) 1/((1-q**(5k+1))*(1-q**(5k+4))); sum_(n>=0) q**(n*(n+1))/((1-q)...(1-q**n)) = prod_(k>=0) 1/((1-q**(5k+2))*(1-q**(5k+3)))` |
| 438 | `53011061` | `Rule` | `Rogers-Ramanujan Partition Form` | `partitions of n into parts differing by at least 2 are equinumerous with partitions of n into parts congruent to 1 or 4 mod 5; with parts >= 2 and differing by at least 2: parts congruent to 2 or 3 mod 5` |


#### P05.C02 Compositions  (leaves 439..450, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 439 | `50c9d6d4` | `Rule` | `Compositions of n: number of ordered sums of positive integers equal to n` | `2**(n-1) (n >= 1); with exactly k parts -> C(n-1,k-1)` |
| 440 | `80a855c5` | `Rule` | `Weak Compositions: ordered k-tuples of nonnegative integers with sum n` | `C(n+k-1,k-1)` |
| 441 | `f8faa0a4` | `Rule` | `Compositions with Parts in {1,2}` | `count F_(n+1): 1, 2, 3, 5, 8, 13 for n = 1..6 (Fibonacci)` |
| 442 | `324825ee` | `Rule` | `Compositions with Odd Parts: number of compositions of n into odd parts` | `F_n (Fibonacci, F_1 = F_2 = 1)` |
| 443 | `4ac49833` | `Rule` | `Compositions with Parts at Least 2: number of compositions of n into parts >= 2` | `F_(n-1) (n >= 2)` |
| 444 | `81e6db5f` | `Rule` | `Compositions with Parts at Most m (m-bonacci)` | `compositions of n into parts of size at most m satisfy a(n) = a(n-1) + ... + a(n-m): m = 3 gives tribonacci 1, 2, 4, 7, 13, 24, 44` |
| 445 | `08f04196` | `Rule` | `Palindromic Compositions: number of palindromic compositions of n` | `2**floor(n/2) (n >= 1)` |
| 446 | `4a952260` | `Rule` | `Compositions without Equal Adjacent Parts (Carlitz)` | `number of compositions of n with no two adjacent parts equal: 1, 1, 1, 3, 4, 7, 14, 23, 39, 71, 124 (n = 0..10)` |
| 447 | `90806b44` | `Rule` | `Compositions with Distinct Parts` | `number of compositions of n into distinct parts = sum_k k!*q(n,k) (q(n,k) = partitions into k distinct parts): 1, 1, 1, 3, 3, 5, 11, 13` |
| 448 | `87f4f5c5` | `Rule` | `Total Number of Parts in All Compositions: sum over compositions of n of the number of parts` | `(n+1)*2**(n-2) (n >= 2)` |
| 449 | `4e849199` | `Rule` | `Compositions with Parts at Least m` | `compositions of n with every part >= m satisfy a(n) = a(n-1) + a(n-m) (n >= m), a(0) = 1, a(1..m-1) = 0` |
| 450 | `0bcfcd8f` | `Rule` | `Compositions versus Partitions` | `each partition of n into k parts yields between 1 and k! compositions, so p(n,k) <= C(n-1,k-1) <= k!*p(n,k)` |


#### P05.C03 Partition Tables  (leaves 451..482, 32 leaves)

| ord | key | kind | expression | values |
|---:|:---|:---|:---|:---|
| | | | **Triangle p(n,k): partitions of n into exactly k parts, k = 1..n** | |
| 451 | `59e6f94f` | `Row` | `n = 1` | `1` |
| 452 | `5ae6fae2` | `Row` | `n = 2` | `1, 1` |
| 453 | `5be6fc75` | `Row` | `n = 3` | `1, 1, 1` |
| 454 | `54e6f170` | `Row` | `n = 4` | `1, 2, 1, 1` |
| 455 | `55e6f303` | `Row` | `n = 5` | `1, 2, 2, 1, 1` |
| 456 | `56e6f496` | `Row` | `n = 6` | `1, 3, 3, 2, 1, 1` |
| 457 | `57e6f629` | `Row` | `n = 7` | `1, 3, 4, 3, 2, 1, 1` |
| 458 | `60e70454` | `Row` | `n = 8` | `1, 4, 5, 5, 3, 2, 1, 1` |
| 459 | `61e705e7` | `Row` | `n = 9` | `1, 4, 7, 6, 5, 3, 2, 1, 1` |
| 460 | `059ac2ed` | `Row` | `n = 10` | `1, 5, 8, 9, 7, 5, 3, 2, 1, 1` |
| 461 | `049ac15a` | `Row` | `n = 11` | `1, 5, 10, 11, 10, 7, 5, 3, 2, 1, 1` |
| 462 | `039abfc7` | `Row` | `n = 12` | `1, 6, 12, 15, 13, 11, 7, 5, 3, 2, 1, 1` |
| 463 | `029abe34` | `Row` | `n = 13` | `1, 6, 14, 18, 18, 14, 11, 7, 5, 3, 2, 1, 1` |
| 464 | `019abca1` | `Row` | `n = 14` | `1, 7, 16, 23, 23, 20, 15, 11, 7, 5, 3, 2, 1, 1` |
| 465 | `009abb0e` | `Row` | `n = 15` | `1, 7, 19, 27, 30, 26, 21, 15, 11, 7, 5, 3, 2, 1, 1` |
| 466 | `ff9ab97b` | `Row` | `n = 16` | `1, 8, 21, 34, 37, 35, 28, 22, 15, 11, 7, 5, 3, 2, 1, 1` |
| | | | **Number of partitions p(n)** | |
| 467 | `f1de48a0` | `Row` | `p(n) for n = 0..20` | `1, 1, 2, 3, 5, 7, 11, 15, 22, 30, 42, 56, 77, 101, 135, 176, 231, 297, 385, 490, 627` |
| 468 | `a86f1d77` | `Row` | `p(n) for n = 21..40` | `792, 1002, 1255, 1575, 1958, 2436, 3010, 3718, 4565, 5604, 6842, 8349, 10143, 12310, 14883, 17977, 21637, 26015, 31185, 37338` |
| 469 | `9994833f` | `Row` | `p(n) for n = 41..60` | `44583, 53174, 63261, 75175, 89134, 105558, 124754, 147273, 173525, 204226, 239943, 281589, 329931, 386155, 451276, 526823, 614154, 715220, 831820, 966467` |
| 470 | `5b303703` | `Row` | `p(n) for n = 70, 80` | `4087968, 15796476` |
| 471 | `b4e609f6` | `Row` | `p(100), p(200) (via Euler recurrence)` | `190569292, 3972999029388` |
| | | | **Partition variants (n = 0, 1, 2, ...)** | |
| 472 | `6f59813a` | `Row` | `Partitions into distinct parts q(n)` | `prod (1+x**k): 1, 1, 1, 2, 2, 3, 4, 5, 6, 8, 10, 12, 15, 18, 22, 27, 32, 38, 46, 54, 64, 76, 89, 104, 122, 142, 165, 192, 222, 256, 296 for n = 0..30` |
| 473 | `263bd5cf` | `Row` | `Self-conjugate partitions` | `equal to distinct odd parts: 1, 1, 0, 1, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 4, 5, 5, 5, 6, 7 for n = 0..20` |
| 474 | `e21e8adf` | `Row` | `Partitions with no part 1 (p(n) - p(n-1))` | `prod_(k>=2) 1/(1-x**k): 1, 0, 1, 1, 2, 2, 4, 4, 7, 8, 12, 14, 21, 24, 34, 41, 55, 66, 88, 105, 137 for n = 0..20` |
| 475 | `b39273a2` | `Row` | `Partitions into at most 2 parts` | `floor(n/2) + 1: 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10 for n = 0..19` |
| 476 | `8ad7abb7` | `Row` | `Partitions into at most 3 parts` | `round((n+3)**2/12): 1, 1, 2, 3, 4, 5, 7, 8, 10, 12, 14, 16, 19, 21, 24, 27, 30, 33, 37, 40 for n = 0..19` |
| 477 | `de828f50` | `Row` | `Partitions into at most 4 parts` | `generating function 1/((1-x)(1-x**2)(1-x**3)(1-x**4)): 1, 1, 2, 3, 5, 6, 9, 11, 15, 18, 23, 27, 34, 39, 47, 54, 64, 72, 84, 94 for n = 0..19` |
| 478 | `3d4dca77` | `Row` | `Plane partitions (MacMahon)` | `prod_(k>=1) (1-x**k)**(-k): 1, 1, 3, 6, 13, 24, 48, 86, 160, 282, 500, 859, 1479, 2485, 4167, 6879, 11297, 18334 for n = 0..17` |
| 479 | `122e89b1` | `Row` | `Partitions of n into parts of two kinds` | `prod 1/(1-x**k)**2: 1, 2, 5, 10, 20, 36, 65, 110, 185, 300, 481, 752, 1165, 1770, 2665, 3956 for n = 0..15` |
| 480 | `9c70f598` | `Row` | `Overpartitions` | `prod (1+x**k)/(1-x**k): 1, 2, 4, 8, 14, 24, 40, 64, 100, 154, 232, 344, 504, 728, 1040, 1472 for n = 0..15` |
| 481 | `aec48aaa` | `Row` | `Pentagonal numbers` | `j*(3j-1)/2: 0, 1, 5, 12, 22, 35, 51, 70, 92, 117, 145, 176 for n = 0..11` |
| 482 | `cf2f7d5d` | `Row` | `Compositions into odd parts` | `F_n: 1, 1, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233 for n = 0..13` |


### Part P06 — BURNSIDE, POLYA ENUMERATION, NECKLACES AND CYCLIC STRUCTURES  (leaves 483..512)


#### P06.C01 Burnside Lemma and Polya Enumeration Theorem  (leaves 483..500, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 483 | `8df27bae` | `Rule` | `Burnside Lemma: number of orbits of a finite group G acting on a finite set X` | `(1/abs(G))*sum_(g in G) abs(Fix(g)) (average number of fixed points)` |
| 484 | `a90c32ad` | `Rule` | `Orbit-Stabilizer Theorem` | `for x in X the orbit of x has size abs(G)/abs(Stab(x)); orbits partition X, so abs(X) = sum over orbit representatives of abs(G)/abs(Stab(x))` |
| 485 | `a97fbe9b` | `Rule` | `Polya Enumeration Theorem` | `colorings of X by colors with weights, counted up to G: the generating function is Z(G; x_1,x_2,...) with each variable p_j replaced by sum_c w(c)**j; with k colors the number of orbits is Z(G; k,k,...,k)` |
| 486 | `061082a7` | `Rule` | `Cycle Index` | `Z(G) = (1/abs(G))*sum_(g in G) prod_j p_j**(c_j(g)) where c_j(g) is the number of j-cycles of g acting on the points; Z(S_n) = sum over partitions with m_j cycles of prod_j p_j**m_j/(j**m_j*m_j!)` |
| 487 | `81af0e89` | `Rule` | `Cycle Index of the Symmetric Group Recurrence` | `Z(S_n) = (1/n)*sum_(k=1..n) p_k*Z(S_(n-k)), Z(S_0) = 1; e.g.f. exp(sum_(j>=1) p_j*x**j/j)` |
| 488 | `8c83dd41` | `Rule` | `Cycle Index of the Cyclic Group` | `Z(C_n) = (1/n)*sum_(d divides n) phi(d)*p_d**(n/d); Z(C_4) = (p_1**4 + p_2**2 + 2*p_4)/4` |
| 489 | `38b04be5` | `Rule` | `Cycle Index of the Dihedral Group` | `Z(D_n) = Z(C_n)/2 + (1/2)*p_1*p_2**((n-1)/2) for n odd; Z(D_n) = Z(C_n)/2 + (1/4)*(p_2**(n/2) + p_1**2*p_2**((n-2)/2)) for n even` |
| 490 | `54650a4d` | `Rule` | `Cycle Index of the Alternating Group` | `Z(A_n)(p_1,p_2,...) = Z(S_n)(p_1,p_2,...) + Z(S_n)(p_1,-p_2,p_3,-p_4,...) (the second term is the sign-twisted cycle index since sign = prod (-1)**(j-1) over cycles)` |
| 491 | `205395e5` | `Rule` | `Unlabeled Structures from Cycle Index` | `number of unlabeled structures on n points from an e.g.f.-type species with cycle index series Z_F(p_1,p_2,...) is the coefficient of x**n in Z_F(x,x**2,x**3,...); labeled count is n!*[x**n] Z_F(x,0,0,...)` |
| 492 | `f9bf0654` | `Rule` | `Number of Unlabeled Graphs` | `g(n) = (1/n!)*sum_(p in S_n) 2**(number of cycles of p on 2-subsets): 1, 2, 4, 11, 34, 156, 1044, 12346, 274668 for n = 1..9` |
| 493 | `8b57e6f1` | `Rule` | `Number of Graphs on n Labelled Vertices` | `2**C(n,2) labelled graphs; connected labelled graphs: 1, 1, 4, 38, 728, 26704 (n = 1..6) via c(n) = 2**C(n,2) - sum_(k=1..n-1) C(n-1,k-1)*c(k)*2**C(n-k,2)` |
| 494 | `baa53c70` | `Rule` | `Colorings of the Cube Faces: number of colorings of the 6 faces of a cube with k colors up to rotation` | `(k**6 + 3*k**4 + 12*k**3 + 8*k**2)/24; k = 2: 10, k = 3: 57` |
| 495 | `62262963` | `Rule` | `Colorings of the Cube Vertices: number of colorings of the 8 vertices of a cube with k colors up to rotations` | `(k**8 + 17*k**4 + 6*k**2)/24; k = 2: 23` |
| 496 | `7b4bd2b0` | `Rule` | `Colorings of the Cube Edges: number of colorings of the 12 edges of a cube with k colors up to rotations` | `(k**12 + 6*k**7 + 3*k**6 + 8*k**4 + 6*k**3)/24; k = 2: 218` |
| 497 | `1f2ff8df` | `Rule` | `Colorings of Regular Polygon Vertices: k-colorings of the vertices of a regular n-gon up to rotation only` | `necklaces; up to rotation and reflection -> bracelets (see Necklaces and Bracelets)` |
| 498 | `576683b2` | `Rule` | `Number of Orbits of S_n on Words: S_n acting on words of length n by position permutation has p-many orbits: the orbits are determined by letter content; number of k-letter content multisets` | `C(n+k-1,k-1)` |
| 499 | `6b5aa49e` | `Rule` | `Frobenius-Burnside Weighted Version` | `orbits of G on X counted with weights: sum_(orbits) w(orbit) = (1/abs(G))*sum_(g) sum_(x in Fix(g)) w(x) for G-invariant w` |
| 500 | `d77c77c7` | `Rule` | `Burnside Count of Rotating Binary Strings: number of orbits of cyclic shifts on binary strings of length n` | `A000031 (necklaces): 1, 2, 3, 4, 6, 8, 14, 20, 36, 60, 108` |


#### P06.C02 Necklaces, Bracelets, Lyndon Words and de Bruijn Sequences  (leaves 501..512, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 501 | `c5da1ae1` | `Rule` | `Necklace Count: number of k-ary necklaces of length n (rotation classes of words)` | `N(n,k) = (1/n)*sum_(d divides n) phi(d)*k**(n/d)` |
| 502 | `42e9001f` | `Rule` | `Bracelet Count: number of k-ary bracelets of length n (rotation and reflection classes)` | `(N(n,k) + R(n,k))/2 with R = k**((n+1)/2) for n odd and (k**(n/2+1) + k**(n/2))/2 for n even` |
| 503 | `8be5be2b` | `Rule` | `Lyndon Words Count: number of aperiodic necklaces (Lyndon words) of length n over k letters` | `L(n,k) = (1/n)*sum_(d divides n) mu(d)*k**(n/d); N(n,k) = sum_(d divides n) L(d,k)` |
| 504 | `6a662f67` | `Rule` | `Lyndon Factorisation (Chen-Fox-Lyndon)` | `every word factors uniquely as a nonincreasing concatenation of Lyndon words w = l_1*l_2*...*l_m with l_1 >= l_2 >= ... >= l_m; computed in O(n) time by Duval algorithm` |
| 505 | `616b0441` | `Rule` | `Binary Necklace Sequence` | `N(n,2): 2, 3, 4, 6, 8, 14, 20, 36, 60, 108, 188, 352, 632, 1182 for n = 1..14 (A000031)` |
| 506 | `ccc95319` | `Rule` | `Binary Lyndon Word Sequence` | `L(n,2): 2, 1, 2, 3, 6, 9, 18, 30, 56, 99, 186, 335, 630, 1161 for n = 1..14` |
| 507 | `d5d53969` | `Rule` | `De Bruijn Sequence Count: number of cyclic binary de Bruijn sequences B(2,n) (every n-bit word exactly once)` | `2**(2**(n-1) - n); for k letters (k!)**(k**(n-1))/k**n; n = 3 gives 2` |
| 508 | `72b01e81` | `Rule` | `de Bruijn Graph Eulerian Cycles (BEST Theorem)` | `the number of Eulerian circuits of the de Bruijn graph B(k,n-1) is (k!)**(k**(n-1))/k**n, each is a de Bruijn sequence of order n; ec(G) = t_w(G)*prod_v (deg(v)-1)!` |
| 509 | `f5f07f2c` | `Rule` | `Prefer-One and Lyndon Construction of de Bruijn Sequences` | `concatenating, in lexicographic order, all Lyndon words over k letters whose length divides n gives a de Bruijn sequence B(k,n) (Fredricksen-Maiorana, Ruskey)` |
| 510 | `73e093a1` | `Rule` | `Primitive Necklaces and Irreducible Polynomials` | `the number of monic irreducible polynomials of degree n over GF(q) is L(n,q) = (1/n)*sum_(d divides n) mu(d)*q**(n/d)` |
| 511 | `fef5fef1` | `Rule` | `Necklaces with Fixed Content: number of necklaces with n_i beads of color i (sum n_i = n)` | `(1/n)*sum_(d divides gcd(n_i)) phi(d)*(n/d)!/prod (n_i/d)!` |
| 512 | `7d03fb2a` | `Rule` | `Number of Aperiodic Binary Words and Moebius: number of primitive (aperiodic) words of length n over k letters` | `sum_(d divides n) mu(d)*k**(n/d) = n*L(n,k)` |


### Part P07 — PERMUTATION STATISTICS, PATTERNS AND YOUNG TABLEAUX  (leaves 513..641)


#### P07.C01 Descents, Excedances and Eulerian Numbers  (leaves 513..523, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 513 | `c07996ac` | `Rule` | `Eulerian Numbers` | `A(n,k) = number of permutations of [n] with k descents (k = 0..n-1); A(n,k) = (k+1)*A(n-1,k) + (n-k)*A(n-1,k-1); A(n,k) = A(n,n-1-k)` |
| 514 | `825ae0dc` | `Rule` | `Eulerian Explicit Formula` | `A(n,k) = sum_(j=0..k+1) (-1)**j*C(n+1,j)*(k+1-j)**n` |
| 515 | `0f6a758c` | `Rule` | `Worpitzky Identity` | `x**n = sum_(k=0..n-1) A(n,k)*C(x+k,n) (x integer or indeterminate, n >= 1)` |
| 516 | `2831bf8a` | `Rule` | `Eulerian Generating Function` | `sum_(n>=0) A_n(t)*x**n/n! = (t-1)/(t - e**((t-1)*x)) with A_n(t) = sum_k A(n,k)*t**k; equivalently A_n(t) = sum_k k!*S(n,k)*(t-1)**(n-k)` |
| 517 | `46853901` | `Rule` | `Eulerian Number Row Sums` | `sum_k A(n,k) = n!; the alternating sum sum_k (-1)**k*A(n,k) is 0 for even n >= 2 and equals (-1)**((n-1)/2) times the tangent number T_n for odd n: 1, -2, 16, -272 for n = 1, 3, 5, 7` |
| 518 | `27eb5e96` | `Rule` | `Eulerian Numbers of Power Sums` | `sum_(k=1..m) k**n = sum_(j=0..n-1) A(n,j)*C(m+j+1,n+1) (Worpitzky sum form)` |
| 519 | `53d0a85e` | `Rule` | `Peaks, Valleys and Double Descents: number of permutations of [n] with no double descents (no p_i > p_(i+1) > p_(i+2))` | `1, 1, 2, 5, 17, 70, 349 for n = 0..6` |
| 520 | `e0603c09` | `Rule` | `Excedances Are Eulerian` | `the number of permutations of [n] with k excedances (p(i) > i) is also A(n,k) (Foata transform maps descents to excedances equidistributed)` |
| 521 | `bac59113` | `Rule` | `Ascending Runs: number of permutations of [n] with exactly k maximal ascending runs` | `A(n,k-1) (runs = descents + 1)` |
| 522 | `ff15c981` | `Rule` | `Eulerian Polynomial Real-Rootedness` | `A_n(t) = sum_k A(n,k)*t**k has only simple real nonpositive roots (Frobenius), hence the sequence A(n,k) is log-concave; recurrence A_n(t) = t*(1-t)*A_(n-1)'(t) + (1+(n-1)t)*A_(n-1)(t)` |
| 523 | `4b1516cf` | `Rule` | `Second-Order Eulerian Numbers` | `<<n,k>> = (k+1)*<<n-1,k>> + (2n-1-k)*<<n-1,k-1>> counts Stirling permutations (multiset permutations of {1,1,2,2,...,n,n} with all entries between two equal values larger) with k descents; row sums (2n-1)!!` |


#### P07.C02 Eulerian and Mahonian Triangles  (leaves 524..550, 27 leaves)

| ord | key | kind | expression | entries |
|---:|:---|:---|:---|:---|
| | | | **Eulerian numbers A(n,k), k = 0..n-1** | |
| 524 | `f7817b66` | `Row` | `A(n,k), n = 1` | `1` |
| 525 | `f68179d3` | `Row` | `A(n,k), n = 2` | `1, 1` |
| 526 | `f5817840` | `Row` | `A(n,k), n = 3` | `1, 4, 1` |
| 527 | `fc818345` | `Row` | `A(n,k), n = 4` | `1, 11, 11, 1` |
| 528 | `fb8181b2` | `Row` | `A(n,k), n = 5` | `1, 26, 66, 26, 1` |
| 529 | `fa81801f` | `Row` | `A(n,k), n = 6` | `1, 57, 302, 302, 57, 1` |
| 530 | `f9817e8c` | `Row` | `A(n,k), n = 7` | `1, 120, 1191, 2416, 1191, 120, 1` |
| 531 | `00818991` | `Row` | `A(n,k), n = 8` | `1, 247, 4293, 15619, 15619, 4293, 247, 1` |
| 532 | `ff8187fe` | `Row` | `A(n,k), n = 9` | `1, 502, 14608, 88234, 156190, 88234, 14608, 502, 1` |
| 533 | `f6d52862` | `Row` | `A(n,k), n = 10` | `1, 1013, 47840, 455192, 1310354, 1310354, 455192, 47840, 1013, 1` |
| 534 | `f7d529f5` | `Row` | `A(n,k), n = 11` | `1, 2036, 152637, 2203488, 9738114, 15724248, 9738114, 2203488, 152637, 2036, 1` |
| 535 | `f4d5253c` | `Row` | `A(n,k), n = 12` | `1, 4083, 478271, 10187685, 66318474, 162512286, 162512286, 66318474, 10187685, 478271, 4083, 1` |
| | | | **Mahonian numbers T(n,k) = permutations of [n] with k inversions** | |
| 536 | `59e6f94f` | `Row` | `n = 1` | `1` |
| 537 | `5ae6fae2` | `Row` | `n = 2` | `1, 1` |
| 538 | `5be6fc75` | `Row` | `n = 3` | `1, 2, 2, 1` |
| 539 | `54e6f170` | `Row` | `n = 4` | `1, 3, 5, 6, 5, 3, 1` |
| 540 | `55e6f303` | `Row` | `n = 5` | `1, 4, 9, 15, 20, 22, 20, 15, 9, 4, 1` |
| 541 | `56e6f496` | `Row` | `n = 6` | `1, 5, 14, 29, 49, 71, 90, 101, 101, 90, 71, 49, 29, 14, 5, 1` |
| 542 | `57e6f629` | `Row` | `n = 7` | `1, 6, 20, 49, 98, 169, 259, 359, 455, 531, 573, 573, 531, 455, 359, 259, 169, 98, 49, 20, 6, 1` |
| 543 | `60e70454` | `Row` | `n = 8` | `1, 7, 27, 76, 174, 343, 602, 961, 1415, 1940, 2493, 3017, 3450, 3736, 3836, 3736, 3450, 3017, 2493, 1940, 1415, 961, 602, 343, 174, 76, 27, 7, 1` |
| | | | **Second-order Eulerian numbers (Stirling permutations)** | |
| 544 | `59e6f94f` | `Row` | `n = 1` | `1` |
| 545 | `5ae6fae2` | `Row` | `n = 2` | `1, 2` |
| 546 | `5be6fc75` | `Row` | `n = 3` | `1, 8, 6` |
| 547 | `54e6f170` | `Row` | `n = 4` | `1, 22, 58, 24` |
| 548 | `55e6f303` | `Row` | `n = 5` | `1, 52, 328, 444, 120` |
| 549 | `56e6f496` | `Row` | `n = 6` | `1, 114, 1452, 4400, 3708, 720` |
| 550 | `57e6f629` | `Row` | `n = 7` | `1, 240, 5610, 32120, 58140, 33984, 5040` |


#### P07.C03 Inversions, Major Index and Other Statistics  (leaves 551..563, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 551 | `160c2d72` | `Rule` | `Inversion Generating Function` | `sum_(p in S_n) q**inv(p) = [n]_q! = prod_(i=1..n) (1+q+...+q**(i-1)); mean n(n-1)/4, variance n(n-1)(2n+5)/72` |
| 552 | `2a85c9c4` | `Rule` | `Lehmer Code Bijection: p` | `(c_1..c_n) with c_i = #{j > i: p_j < p_i} is a bijection from S_n onto {0..n-1} x ... x {0}; inv(p) = sum c_i; factorial number system rank` |
| 553 | `250f0514` | `Rule` | `Foata Fundamental Transformation` | `there is a bijection of S_n carrying the major index to the inversion number (MacMahon) and descents/exc to Eulerian statistic; maj and inv are equidistributed with generating function [n]_q!` |
| 554 | `2d3e3bff` | `Rule` | `Kendall Tau Distance` | `d(p,q) = inv(p**(-1)*q) = number of discordant pairs; maximum n(n-1)/2 attained by the reversal; Mahonian numbers give its null distribution` |
| 555 | `42f61c13` | `Rule` | `Descent Set Counts` | `number of permutations of [n] with descent set contained in S = {s_1 < ... < s_k} is the multinomial n!/(s_1!*(s_2-s_1)!*...*(n-s_k)!)` |
| 556 | `9ce37a4b` | `Rule` | `Records (Left-to-Right Maxima)` | `number of permutations of [n] with k left-to-right maxima = c(n,k) unsigned Stirling number of the first kind; expected number H_n` |
| 557 | `92cc6843` | `Rule` | `Longest Increasing Subsequence Distribution: number of permutations of [n] with longest increasing subsequence of length k: n = 4: k=1..4` | `1, 13, 9, 1; sum over k = n!; Baik-Deift-Johansson: (LIS_n - 2*sqrt(n))/n**(1/6) converges to Tracy-Widom GUE` |
| 558 | `20caca37` | `Rule` | `Erdos-Szekeres Theorem` | `every sequence of at least (a-1)*(b-1)+1 distinct reals contains an increasing subsequence of length a or a decreasing one of length b; the bound is sharp (a permutation of length (a-1)*(b-1) avoiding both exists)` |
| 559 | `1e3e544c` | `Rule` | `Expected LIS of Random Permutations` | `E[LIS_n] ~ 2*sqrt(n) (Vershik-Kerov, Logan-Shepp) with fluctuations of order n**(1/6) (Baik-Deift-Johansson, Tracy-Widom GUE); exact values E[LIS_n] for n = 1..7: 1, 3/2, 2, 29/12, 67/24, 2261/720, 499/144` |
| 560 | `982fdb86` | `Rule` | `Cycle Type Statistics` | `number of cycles has mean H_n; the number of fixed points tends to Poisson(1); the longest cycle has mean about 0.6243*n (Golomb-Dickman constant)` |
| 561 | `04bf1524` | `Rule` | `Order of a Random Permutation (Landau)` | `g(n) = maximal order of an element of S_n = max lcm of partitions of n: 1, 2, 3, 4, 6, 6, 12, 15, 20, 30, 30, 60; ln g(n) ~ sqrt(n ln n)` |
| 562 | `ed30f218` | `Rule` | `Parity of Permutations` | `sign(p) = (-1)**inv(p) = (-1)**(n - number of cycles); A_n has n!/2 elements; every permutation is a product of transpositions, minimal count n - cycles` |
| 563 | `ab3c3be0` | `Rule` | `Transposition Distance and Cayley Distance: minimal number of transpositions to sort p` | `n - c(p) (c = number of cycles); minimal adjacent transpositions -> inv(p); minimal block moves differ` |


#### P07.C04 Pattern Containment and Avoidance  (leaves 564..572, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 564 | `870a6650` | `Rule` | `Pattern Avoidance Definition` | `permutation p contains pattern q if some subsequence of p is order-isomorphic to q, otherwise p avoids q; Av_n(q) is the set of n-permutations avoiding q (checked: 32415 contains 213, 51342 avoids 213)` |
| 565 | `095515c6` | `Rule` | `Length-3 Patterns Are Catalan` | `for every pattern q in S_3 the number of permutations of [n] avoiding q equals the Catalan number C_n: 1, 2, 5, 14, 42, 132, 429` |
| 566 | `4f5ab0f3` | `Rule` | `Knuth Stack Sorting` | `a permutation can be sorted by a single stack (pop-push rule) iff it avoids 231; the number is C_n` |
| 567 | `40969672` | `Rule` | `Simion-Schmidt Pairs of Length-3 Patterns: number of permutations avoiding both 123 and 132` | `2**(n-1); avoiding both 123 and 321 -> 0 for n >= 5 (Erdos-Szekeres); avoiding 132 and 213 -> 2**(n-1); avoiding 123 and 231 -> C(n,2)+1` |
| 568 | `e90b702e` | `Rule` | `Wilf Classes of Length-4 Patterns` | `the 24 patterns of length 4 form three Wilf classes: {1234, 1243, 2143, 1432, 3214, 4321, ...} with \|Av_n\| = 1, 2, 6, 23, 103, 513, 2761, 15767; {1324} with 1, 2, 6, 23, 103, 513, 2762, 15793; {1342, 2413, 1423, ...} with 1, 2, 6, 23, 103, 512, 2740, 15485` |
| 569 | `3a011368` | `Rule` | `Stanley-Wilf (Marcus-Tardos) Theorem` | `for every pattern q the growth rate L(q) = lim \|Av_n(q)\|**(1/n) exists and is finite (Marcus-Tardos 2004, Arratia: limit exists); L(123) = 4, L(1342) = 8, L(1324) is between 10.27 and 13.74` |
| 570 | `bb1db215` | `Rule` | `Number of Permutations Avoiding 1342` | `Bona: the generating function of Av(1342) is algebraic and the growth rate is exactly 8; \|Av_n(1342)\| = 1, 2, 6, 23, 103, 512, 2740, 15485, 91245 for n = 1..9 (n <= 8 machine-checked)` |
| 571 | `62a74a07` | `Rule` | `Pattern Containment Order Fact` | `the permutation pattern order is a partial order with infinite antichains (Laver, Higman-type fails) but is a well-quasi-order on 321-avoiders; the number of permutations avoiding a set of patterns of length 3 is polynomial/exponential by Simion-Schmidt tables` |
| 572 | `d9472bd9` | `Rule` | `Number of Permutations Avoiding Consecutive Pattern 123` | `consecutive (vincular-adjacent) avoidance of 123 (no three consecutive increasing entries): 1, 1, 2, 5, 17, 70, 349, 2017 (n = 0..7), egf 1/(sum_(k>=0) (x**(3k)/(3k)! - x**(3k+1)/(3k+1)!))` |


#### P07.C05 Young Tableaux, Hook Length Formula and RSK  (leaves 573..589, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 573 | `0fcfc3ee` | `Rule` | `Standard Young Tableau` | `a filling of the Ferrers diagram of lambda \|- n with 1..n, increasing along rows and columns; f(lambda) = number of SYT of shape lambda; f(n) = f(1^n) = 1` |
| 574 | `d96fc851` | `Rule` | `Hook Length Formula (Frame-Robinson-Thrall)` | `f(lambda) = n!/prod_(cells c) h(c) with hook length h(c) = arm + leg + 1; example f(3,2) = 5, f(2,2,1) = 5, f(4,3,2,1) = 768` |
| 575 | `b63bcd36` | `Rule` | `Sum of Squares of SYT Counts` | `sum over lambda \|- n of f(lambda)**2 = n!` |
| 576 | `575f37b0` | `Rule` | `Sum of SYT Counts (Involutions)` | `sum over lambda \|- n of f(lambda) = number of involutions of S_n: 1, 2, 4, 10, 26, 76, 232, 764 for n = 1..8` |
| 577 | `24545b27` | `Rule` | `Robinson-Schensted Correspondence: permutations p of [n] <-> pairs (P,Q) of SYT of the same shape lambda \|- n by row insertion; bijection with n! = sum f(lambda)**2; p` | `p**(-1) swaps P and Q` |
| 578 | `4ce4fd48` | `Rule` | `Schensted Theorem` | `the shape lambda = (lambda_1, lambda_2, ...) of RSK(p) satisfies: lambda_1 = length of the longest increasing subsequence of p and the number of rows = length of the longest decreasing subsequence` |
| 579 | `a6b7a12d` | `Rule` | `Greene Theorem` | `lambda_1 + ... + lambda_k = maximum size of a union of k increasing subsequences of p; conjugate shape gives unions of decreasing subsequences` |
| 580 | `624e6ecc` | `Rule` | `Schutzenberger Involution Property` | `RSK(p**(-1)) = (Q,P) and p is an involution iff P = Q; the number of fixed points of an involution equals the number of odd columns of the shape` |
| 581 | `8c4f9817` | `Rule` | `Two-Row Shapes and 321-Avoiders` | `permutations whose RSK shape has at most two rows are exactly the 321-avoiding permutations (longest decreasing subsequence at most 2), counted by C_n` |
| 582 | `0cdd31f6` | `Rule` | `Number of SYT with Two Rows` | `f(n-k,k) = C(n,k) - C(n,k-1); f(n,n) = C_n; total SYT with at most two rows = C(n,floor(n/2))` |
| 583 | `fb485a0a` | `Rule` | `Number of SYT of Hook Shape` | `f(n-k,1^k) = C(n-1,k); sum over hooks = 2**(n-1)` |
| 584 | `954b98df` | `Rule` | `Number of SYT of Rectangular Shape` | `f(m x n rectangle) = (m*n)!*prod_(i=0..m-1) i!/(n+i)!; f(3,3,3) = 42, f(4,4,4,4) = 24024 (3-dimensional Catalan numbers 1, 5, 42, 462, 6006 for square shapes with m = 3)` |
| 585 | `fcc65192` | `Rule` | `Young Lattice and Branching Rule` | `f(lambda) = sum over mu obtained by removing one corner of f(mu); the Young lattice is a differential poset: D*U - U*D = I` |
| 586 | `6b5d882f` | `Rule` | `Frobenius Formula for Characters` | `f(lambda) = n!*prod_(i<j) (l_i - l_j)/prod_i l_i! with l_i = lambda_i + k - i (k rows) = dimension of the irreducible representation of S_n labelled lambda` |
| 587 | `807e83d7` | `Rule` | `Semistandard Tableaux and Hook Content Formula` | `number of semistandard Young tableaux of shape lambda with entries in [m] = prod_(cells) (m + c(cell))/h(cell) with content c = j - i (Stanley); equals dimension of the GL_m Schur module` |
| 588 | `9aee7815` | `Rule` | `MacMahon Box Formula: number of plane partitions fitting in an a x b x c box` | `prod_(i=1..a) prod_(j=1..b) (i+j+c-1)/(i+j-1); box 2x2x2: 20, box 3x3x3: 980` |
| 589 | `7c73670e` | `Rule` | `Domino Tilings of an Aztec Diamond` | `the Aztec diamond of order n has 2**(n(n+1)/2) domino tilings: 2, 8, 64, 1024 for n = 1..4` |


#### P07.C06 Tableau and Pattern Tables  (leaves 590..619, 30 leaves)

| ord | key | kind | expression | values |
|---:|:---|:---|:---|:---|
| | | | **SYT counts f(lambda) over all partitions of n (lexicographically decreasing)** | |
| 590 | `59e6f94f` | `Row` | `n = 1` | `1: 1` |
| 591 | `5ae6fae2` | `Row` | `n = 2` | `2: 1; 11: 1` |
| 592 | `5be6fc75` | `Row` | `n = 3` | `3: 1; 21: 2; 111: 1` |
| 593 | `54e6f170` | `Row` | `n = 4` | `4: 1; 31: 3; 22: 2; 211: 3; 1111: 1` |
| 594 | `55e6f303` | `Row` | `n = 5` | `5: 1; 41: 4; 32: 5; 311: 6; 221: 5; 2111: 4; 11111: 1` |
| 595 | `56e6f496` | `Row` | `n = 6` | `6: 1; 51: 5; 42: 9; 411: 10; 33: 5; 321: 16; 3111: 10; 222: 5; 2211: 9; 21111: 5; 111111: 1` |
| 596 | `57e6f629` | `Row` | `n = 7` | `7: 1; 61: 6; 52: 14; 511: 15; 43: 14; 421: 35; 4111: 20; 331: 21; 322: 21; 3211: 35; 31111: 15; 2221: 14; 22111: 14; 211111: 6; 1111111: 1` |
| 597 | `60e70454` | `Row` | `n = 8` | `8: 1; 71: 7; 62: 20; 611: 21; 53: 28; 521: 64; 5111: 35; 44: 14; 431: 70; 422: 56; 4211: 90; 41111: 35; 332: 42; 3311: 56; 3221: 70; 32111: 64; 311111: 21; 2222: 14; 22211: 28; 221111: 20; 2111111: 7; 11111111: 1` |
| 598 | `61e705e7` | `Row` | `n = 9` | `9: 1; 81: 8; 72: 27; 711: 28; 63: 48; 621: 105; 6111: 56; 54: 42; 531: 162; 522: 120; 5211: 189; 51111: 70; 441: 84; 432: 168; 4311: 216; 4221: 216; 42111: 189; 411111: 56; 333: 42; 3321: 168; 33111: 120; 3222: 84; 32211: 162; 321111: 105; 3111111: 28; 22221: 42; 222111: 48; 2211111: 27; 21111111: 8; 111111111: 1` |
| 599 | `059ac2ed` | `Row` | `n = 10` | `10: 1; 91: 9; 82: 35; 811: 36; 73: 75; 721: 160; 7111: 84; 64: 90; 631: 315; 622: 225; 6211: 350; 61111: 126; 55: 42; 541: 288; 532: 450; 5311: 567; 5221: 525; 52111: 448; 511111: 126; 442: 252; 4411: 300; 433: 210; 4321: 768; 43111: 525; 4222: 300; 42211: 567; 421111: 350; 4111111: 84; 3331: 210; 3322: 252; 33211: 450; 331111: 225; 32221: 288; 322111: 315; 3211111: 160; 31111111: 36; 22222: 42; 222211: 90; 2221111: 75; 22111111: 35; 211111111: 9; 1111111111: 1` |
| | | | **Permutations of [n] by length of longest increasing subsequence (k = 1..n)** | |
| 600 | `59e6f94f` | `Row` | `n = 1` | `1` |
| 601 | `5ae6fae2` | `Row` | `n = 2` | `1, 1` |
| 602 | `5be6fc75` | `Row` | `n = 3` | `1, 4, 1` |
| 603 | `54e6f170` | `Row` | `n = 4` | `1, 13, 9, 1` |
| 604 | `55e6f303` | `Row` | `n = 5` | `1, 41, 61, 16, 1` |
| 605 | `56e6f496` | `Row` | `n = 6` | `1, 131, 381, 181, 25, 1` |
| 606 | `57e6f629` | `Row` | `n = 7` | `1, 428, 2332, 1821, 421, 36, 1` |
| 607 | `60e70454` | `Row` | `n = 8` | `1, 1429, 14337, 17557, 6105, 841, 49, 1` |
| | | | **Pattern avoidance counts \|Av_n(q)\|, n = 1..8** | |
| 608 | `58fc496b` | `Row` | `Av_n(123 (any length-3 pattern))` | `1, 2, 5, 14, 42, 132, 429, 1430` |
| 609 | `5cb42904` | `Row` | `Av_n(1234)` | `1, 2, 6, 23, 103, 513, 2761, 15767` |
| 610 | `5caa454e` | `Row` | `Av_n(1324)` | `1, 2, 6, 23, 103, 513, 2762, 15793` |
| 611 | `303488fe` | `Row` | `Av_n(1342)` | `1, 2, 6, 23, 103, 512, 2740, 15485` |
| 612 | `78e0d51c` | `Row` | `Av_n(4321)` | `1, 2, 6, 23, 103, 513, 2761, 15767` |
| 613 | `da378c60` | `Row` | `Av_n(2143)` | `1, 2, 6, 23, 103, 513, 2761, 15767` |
| | | | **Permutation statistics sequences (n = 0, 1, 2, ...)** | |
| 614 | `847900ca` | `Row` | `Alternating (up-down) permutations E_n` | `1, 1, 1, 2, 5, 16, 61, 272, ...: 1, 1, 1, 2, 5, 16, 61, 272, 1385 for n = 0..8` |
| 615 | `404f4514` | `Row` | `Permutations with no fixed point and no 2-cycle` | `e.g.f. exp(-x-x**2/2)/(1-x): 1, 0, 0, 2, 6, 24, 160, 1140, 8988 for n = 0..8` |
| 616 | `a55e3d6a` | `Row` | `Involutions without fixed points (perfect matchings)` | `(2m-1)!! for n = 2m: 1, 0, 1, 0, 3, 0, 15, 0, 105 for n = 0..8` |
| 617 | `a076bf97` | `Row` | `Permutations of [n] with exactly one descent` | `A(n,1) = 2**n - n - 1: 0, 1, 4, 11, 26, 57, 120, 247 for n = 1..8` |
| 618 | `690f5f39` | `Row` | `Permutations with inv(p) = 2` | `(n-2)*(n+1)/2 for n >= 3: 2, 5, 9, 14, 20, 27 for n = 3..8` |
| 619 | `929e7300` | `Row` | `Number of permutations with p(i) != i+1 (cyclic menage numbers)` | `U_n: 1, 2, 13, 80, 579, 4738 for n = 3..8` |


#### P07.C07 Signed Permutations and Type B Statistics  (leaves 620..623, 4 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 620 | `fa430beb` | `Rule` | `Hyperoctahedral Group` | `the group B_n of signed permutations of {+-1,...,+-n} has 2**n*n! elements (symmetries of the n-cube); signed permutations with no fixed point number sum_k (-1)**k*C(n,k)*2**(n-k)*(n-k)!: 1, 1, 5, 29, 233` |
| 621 | `798b9ce4` | `Rule` | `Type B Eulerian Numbers` | `B(n,k) = number of signed permutations with k descents (descent at i if w_(i-1) > w_i with w_0 = 0): B(n,k) = (2k+1)*B(n-1,k) + (2n-2k+1)*B(n-1,k-1); row sums 2**n*n!; rows 1, 1; 1, 6, 1; 1, 23, 23, 1; 1, 76, 230, 76, 1` |
| 622 | `3bb7ccaf` | `Rule` | `Type B Worpitzky and Stirling Link` | `(2x+1)**n = sum_(k=0..n) B(n,k)*C(x+n-k,n) (type B analogue of the Worpitzky identity, x a nonnegative integer or indeterminate)` |
| 623 | `c692ce9e` | `Rule` | `Coxeter Group Orders by Type` | `\|S_n\| = n!, \|B_n\| = 2**n*n!, \|D_n\| = 2**(n-1)*n!, \|I_2(m)\| = 2*m (dihedral), \|H_3\| = 120, \|H_4\| = 14400, \|F_4\| = 1152, \|E_6\| = 51840, \|E_7\| = 2903040, \|E_8\| = 696729600` |


#### P07.C08 Pattern Avoidance Tables  (leaves 624..641, 18 leaves)

| ord | key | kind | expression | counts for n = 1..7 |
|---:|:---|:---|:---|:---|
| | | | **Pairs of length-3 patterns (Simion-Schmidt), classes as listed** | |
| 624 | `52bb44aa` | `Row` | `123 and 132` | `1, 2, 4, 8, 16, 32, 64` |
| 625 | `285c2e26` | `Row` | `123 and 213` | `1, 2, 4, 8, 16, 32, 64` |
| 626 | `3a57cd4e` | `Row` | `123 and 231` | `1, 2, 4, 7, 11, 16, 22` |
| 627 | `9bef05d2` | `Row` | `123 and 312` | `1, 2, 4, 7, 11, 16, 22` |
| 628 | `2af6a2b4` | `Row` | `123 and 321` | `1, 2, 4, 4, 0, 0, 0` |
| 629 | `66c38ab4` | `Row` | `132 and 213` | `1, 2, 4, 8, 16, 32, 64` |
| 630 | `54c7eb8c` | `Row` | `132 and 231` | `1, 2, 4, 8, 16, 32, 64` |
| 631 | `3a556680` | `Row` | `132 and 312` | `1, 2, 4, 8, 16, 32, 64` |
| 632 | `5553526a` | `Row` | `132 and 321` | `1, 2, 4, 7, 11, 16, 22` |
| 633 | `6bd3c75c` | `Row` | `213 and 231` | `1, 2, 4, 8, 16, 32, 64` |
| 634 | `529e76d0` | `Row` | `213 and 312` | `1, 2, 4, 8, 16, 32, 64` |
| 635 | `ed9b993a` | `Row` | `213 and 321` | `1, 2, 4, 7, 11, 16, 22` |
| 636 | `5956d48c` | `Row` | `231 and 312` | `1, 2, 4, 8, 16, 32, 64` |
| 637 | `54548e16` | `Row` | `231 and 321` | `1, 2, 4, 8, 16, 32, 64` |
| 638 | `5487752e` | `Row` | `312 and 321` | `1, 2, 4, 8, 16, 32, 64` |
| | | | **Involutions avoiding one pattern of length 3** | |
| 639 | `2b876126` | `Row` | `involutions avoiding 123` | `1, 2, 3, 6, 10, 20, 35, 70` |
| 640 | `428546c4` | `Row` | `involutions avoiding 132` | `1, 2, 3, 6, 10, 20, 35, 70` |
| 641 | `d311d846` | `Row` | `involutions avoiding 321` | `1, 2, 3, 6, 10, 20, 35, 70` |


### Part P08 — MATCHINGS, TILINGS, TREES AND ALTERNATING SIGN MATRICES  (leaves 642..675)


#### P08.C01 Matchings and Perfect Matchings  (leaves 642..655, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 642 | `731c549b` | `Rule` | `Perfect Matchings of the Complete Graph` | `K_(2n) has (2n-1)!! = (2n)!/(2**n*n!) perfect matchings: 1, 1, 3, 15, 105, 945, 10395` |
| 643 | `8e499ae5` | `Rule` | `Perfect Matchings of the Complete Bipartite Graph` | `K_(n,n) has n! perfect matchings; K_(m,n) has (n)_m = n!/(n-m)! matchings saturating the side of size m (m <= n)` |
| 644 | `8aba3115` | `Rule` | `All Matchings of the Complete Graph` | `number of matchings (of every size) in K_n is the involution number I_n = I_(n-1) + (n-1)*I_(n-2): 1, 1, 2, 4, 10, 26, 76, 232` |
| 645 | `e0f7fcd4` | `Rule` | `Matchings of k Edges in K_n` | `m_k(K_n) = n!/(2**k*k!*(n-2k)!) = C(n,2k)*(2k-1)!!` |
| 646 | `a563f33b` | `Rule` | `Hosoya Index of Paths: number of matchings (including the empty one) of the path P_n (n vertices)` | `F_(n+1): 1, 1, 2, 3, 5, 8, 13, 21 for n = 0..7` |
| 647 | `1d35d1cf` | `Rule` | `Matchings of Cycles: number of matchings of the cycle C_n` | `L_n (Lucas number) = F_(n-1) + F_(n+1) for n >= 3` |
| 648 | `4be51c2a` | `Rule` | `Matching Polynomial Recurrence` | `m(G;x) = x*m(G - v;x) - sum_(u adjacent to v) m(G - u - v;x) with m(G;x) = sum_k (-1)**k*m_k(G)*x**(n-2k); all roots are real (Heilmann-Lieb)` |
| 649 | `6e681d36` | `Rule` | `Hall Marriage Theorem` | `a bipartite graph with sides A, B has a matching saturating A iff abs(N(S)) >= abs(S) for every S subset of A; a k-regular bipartite graph has a perfect matching and k edge-disjoint ones (Konig)` |
| 650 | `bdf9986d` | `Rule` | `Konig Theorem` | `in a bipartite graph the maximum matching size equals the minimum vertex cover size; max independent set = number of vertices minus max matching (Gallai)` |
| 651 | `2179bdf3` | `Rule` | `Tutte Theorem` | `a graph G has a perfect matching iff for every S subset of V the graph G - S has at most abs(S) odd components; Tutte matrix determinant is nonzero iff a perfect matching exists` |
| 652 | `f7790305` | `Rule` | `Counting Matchings is Hard` | `counting perfect matchings of a bipartite graph equals the permanent of its biadjacency matrix and is #P-complete (Valiant 1979); for planar graphs the FKT algorithm computes the number in O(n**3) via a Pfaffian` |
| 653 | `73fc1084` | `Rule` | `Bregman-Minc Inequality` | `per(A) <= prod_i (r_i!)**(1/r_i) for a 0-1 matrix with row sums r_i; equality for direct sums of all-ones blocks` |
| 654 | `506b3c5b` | `Rule` | `Van der Waerden Permanent Bound` | `for a doubly stochastic n x n matrix per(A) >= n!/n**n with equality only for the matrix with all entries 1/n (Falikman 1979, Egorychev 1980)` |
| 655 | `5831b8b2` | `Rule` | `Permanent of the All-Ones and Identity-Complement Matrices` | `per(J_n) = n!; per(J_n - I_n) = D(n) (derangements); per of the circulant of 1s with two consecutive ones per row = 2 for n >= 3` |


#### P08.C02 Domino Tilings and Dimers  (leaves 656..666, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 656 | `32067d71` | `Rule` | `Domino Tilings of 2 x n: number of domino tilings of a 2 x n rectangle` | `F_(n+1): 1, 2, 3, 5, 8, 13 for n = 1..6` |
| 657 | `6e4339e9` | `Rule` | `Domino Tilings of 3 x n` | `zero for n odd; t_n = 4*t_(n-2) - t_(n-4) for n even: 1, 3, 11, 41, 153, 571 for n = 0, 2, 4, 6, 8, 10` |
| 658 | `26a5fbb4` | `Rule` | `Domino Tilings of 4 x n` | `T(4,n): 1, 5, 11, 36, 95, 281, 781 for n = 1..7, recurrence a(n) = a(n-1) + 5*a(n-2) + a(n-3) - a(n-4)` |
| 659 | `d1ff0d21` | `Rule` | `Kasteleyn-Temperley-Fisher Formula` | `domino tilings of an m x n rectangle: T(m,n) = prod_(j=1..ceil(m/2)) prod_(k=1..ceil(n/2)) (4*cos(pi*j/(m+1))**2 + 4*cos(pi*k/(n+1))**2); product over all j<=m, k<=n of the 1/4 power also valid; the 8 x 8 board has 12988816 tilings` |
| 660 | `5334411d` | `Rule` | `Entropy of Domino Tilings` | `the number of tilings of an n x n square grows as exp(G*n**2/pi) with G = Catalan constant 0.915965...: entropy per site G/pi = 0.2915609 per cell` |
| 661 | `675696eb` | `Rule` | `Domino Tilings and Perfect Matchings of Grid Graphs` | `tilings of a region = perfect matchings of its dual grid graph; counted by a Pfaffian (Kasteleyn orientation) or, for bipartite planar graphs, by abs(det) of a signed biadjacency matrix` |
| 662 | `0afe6dbe` | `Rule` | `Aztec Diamond Theorem` | `the Aztec diamond of order n has 2**(n(n+1)/2) domino tilings (Elkies-Kuperberg-Larsen-Propp)` |
| 663 | `2ec73dd8` | `Rule` | `Mutilated Chessboard` | `a chessboard with two opposite corners removed has no domino tiling (colour count 30 vs 32); a board with any square pair of opposite colours removed is tileable (Gomory)` |
| 664 | `2338e7b5` | `Rule` | `Lozenge Tilings and Plane Partitions` | `lozenge tilings of an a x b x c hexagon correspond bijectively to plane partitions in an a x b x c box, counted by MacMahon prod (i+j+k-1)/(i+j+k-2)` |
| 665 | `a0f15a28` | `Rule` | `Trominoes and Deficient Boards` | `a 2**n x 2**n board with one square removed can be tiled by L-trominoes (induction); an a x b rectangle is tileable by L-trominoes iff 3 divides ab, a, b >= 2, and (a,b) not in {(3, odd)}` |
| 666 | `4c26cbf1` | `Rule` | `Monomer-Dimer Count of the 2 x n Grid` | `number of matchings (monomer-dimer coverings) of the 2 x n grid graph: 2, 7, 22, 71, 228 for n = 1..5, satisfying a(n) = 3*a(n-1) + a(n-2) - a(n-3)` |


#### P08.C03 Alternating Sign Matrices and Labelled Trees  (leaves 667..675, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 667 | `7c5b41cb` | `Rule` | `Alternating Sign Matrices` | `n x n matrices over {0,1,-1} with every row and column sum 1 and the nonzero entries alternating in each row and column: A_n = prod_(k=0..n-1) (3k+1)!/(n+k)! : 1, 2, 7, 42, 429, 7436, 218348` |
| 668 | `fe817fac` | `Rule` | `Cayley Formula: number of labelled trees on n vertices` | `n**(n-2): 1, 1, 3, 16, 125, 1296 for n = 1..6; spanning trees of K_n` |
| 669 | `05003037` | `Rule` | `Prufer Sequences` | `labelled trees on [n] <-> sequences in [n]**(n-2) (repeatedly delete the smallest leaf and record its neighbour); the degree of vertex i equals 1 + occurrences of i` |
| 670 | `a4e224d3` | `Rule` | `Spanning Trees of Complete Bipartite Graphs` | `tau(K_(m,n)) = m**(n-1)*n**(m-1); tau(K_n minus an edge) = (n-2)*n**(n-3)` |
| 671 | `109f3b01` | `Rule` | `Matrix-Tree Theorem` | `the number of spanning trees of a connected graph G equals any cofactor of its Laplacian L = D - A, equivalently (1/n)*product of the nonzero eigenvalues of L (Kirchhoff)` |
| 672 | `974cbfd2` | `Rule` | `Labelled Rooted Trees and Forests: rooted labelled trees on n vertices` | `n**(n-1); rooted forests -> (n+1)**(n-1); trees with prescribed degrees d_i -> (n-2)!/prod (d_i - 1)!` |
| 673 | `1088a382` | `Rule` | `Unlabelled Rooted Trees (Otter)` | `number of rooted trees with n nodes: 1, 1, 2, 4, 9, 20, 48, 115, 286, 719 (A000081); asymptotically c*alpha**n*n**(-3/2) with alpha = 2.9557652856...` |
| 674 | `dde127dc` | `Rule` | `Unlabelled Free Trees` | `number of unlabelled trees on n nodes: 1, 1, 1, 2, 3, 6, 11, 23 for n = 1..8 (A000055 continues 47, 106, 235)` |
| 675 | `c7a800e7` | `Rule` | `Plane Trees and Catalan` | `ordered (plane) rooted trees with n edges are counted by C_n; binary trees with n internal nodes by C_n; plane trees by number of leaves by Narayana numbers` |


### Part P09 — RAMSEY THEORY, TURAN-TYPE EXTREMAL GRAPH THEORY AND ARITHMETIC RAMSEY RESULTS  (leaves 676..718)


#### P09.C01 Ramsey Numbers - Theorem, Recurrences and Bounds  (leaves 676..693, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 676 | `e03f7a30` | `Rule` | `Ramsey Recurrence` | `R(r,s) <= R(r-1,s) + R(r,s-1) (r, s >= 3), with R(r,s) <= R(r-1,s) + R(r,s-1) - 1 when both terms on the right are even` |
| 677 | `98b88e1c` | `Rule` | `Ramsey Theorem for Graphs` | `for all r, s >= 1 there is a least R(r,s) such that every red-blue edge colouring of K_n, n >= R(r,s), contains a blue K_r or a red K_s; R(r,s) = R(s,r), R(1,s) = 1, R(2,s) = s` |
| 678 | `a7d139ee` | `Rule` | `Erdos-Szekeres Ramsey Bound` | `R(r,s) <= C(r+s-2,r-1); hence R(k,k) <= C(2k-2,k-1) ~ 4**(k-1)/sqrt(pi*k)` |
| 679 | `6fd06b3e` | `Rule` | `Exact Values R(3,3) and R(3,4)` | `R(3,3) = 6 and R(3,4) = 9 (exhaustive search: K5 and K8 admit colourings, K6 and K9 do not)` |
| 680 | `a444ad60` | `Rule` | `R(3,5) = 14` | `lower bound: circulant graph on Z_13 with connection set {1,5} (blue) has no blue triangle and its complement no K5; upper bound R(3,5) <= R(2,5) + R(3,4) = 5 + 9 = 14` |
| 681 | `45d80826` | `Rule` | `R(4,4) = 18` | `lower bound: the Paley graph on 17 vertices (quadratic residues mod 17) and its complement contain no K4; upper bound R(4,4) <= R(3,4) + R(4,3) = 18` |
| 682 | `1525ae8f` | `Rule` | `Table of Exactly Known Two-Colour Ramsey Numbers` | `R(3,3) = 6, R(3,4) = 9, R(3,5) = 14, R(3,6) = 18, R(3,7) = 23, R(3,8) = 28, R(3,9) = 36, R(4,4) = 18, R(4,5) = 25 (McKay-Radziszowski 1995); R(3,10) is 40 or 41 (upper bound 41 by Angeltveit 2024); 43 <= R(5,5) <= 46` |
| 683 | `167fdef0` | `Rule` | `Three-Colour Triangle Ramsey Number` | `R(3,3,3) = 17: the field GF(16) with edge x-y coloured by log(x - y) mod 3 gives a 3-colouring of K16 without monochromatic triangle; 51 <= R(3,3,3,3) <= 62` |
| 684 | `813950b0` | `Rule` | `Erdos Probabilistic Lower Bound` | `if C(n,k)*2**(1 - C(k,2)) < 1 then R(k,k) > n; this gives R(k,k) > n for n = 3, 6, 11, 17, 27, 42, 65, 100 at k = 3..10 and R(k,k) >= (1 + o(1))*k/(e*sqrt(2))*2**(k/2)` |
| 685 | `2e24399a` | `Rule` | `Lovasz Local Lemma Ramsey Bound` | `R(k,k) > (sqrt(2)/e)*(1 + o(1))*k*2**(k/2) (Spencer 1975, factor 2 over Erdos); off-diagonal: R(3,k) >= c*k**2/log(k)` |
| 686 | `d42ba352` | `Rule` | `Campos-Griffiths-Morris-Sahasrabudhe Upper Bound` | `R(k) <= (4 - eps)**k for some constant eps > 0 (arXiv 2303.09521), the first exponential improvement over the Erdos-Szekeres bound 4**k; later improved to about 3.8**k` |
| 687 | `0c61c638` | `Rule` | `Off-Diagonal Asymptotics R(3,k) and R(4,k)` | `(1/4 + o(1))*k**2/log k <= R(3,k) <= (1 + o(1))*k**2/log k (Shearer, Kim, Bohman-Keevash, Fiz Pontiveros-Griffiths-Morris); R(4,k) lies between c*k**3/log(k)**4 and c'*k**3/log(k)**2 (Mattheus-Verstraete)` |
| 688 | `c4030625` | `Rule` | `Ramsey Numbers of Trees and Paths` | `R(T_n,K_m) = (n-1)*(m-1) + 1 for any tree T_n on n vertices (Chvatal); R(P_n,P_m) = n + floor(m/2) - 1 for n >= m >= 2 (Gerencser-Gyarfas)` |
| 689 | `d3c4fba6` | `Rule` | `Ramsey Numbers of Cycles` | `R(C_n,C_n) = 2n - 1 for odd n >= 5 and 3n/2 - 1 for even n >= 6 (Bondy-Erdos, Faudree-Schelp, Rosta); R(C_3,C_3) = 6 and R(C_4,C_4) = 6` |
| 690 | `e2a73137` | `Rule` | `Multicolour Ramsey Recurrence` | `R(n_1,...,n_c) <= R(n_1,...,n_(c-2), R(n_(c-1),n_c)) (merge two colours); R_c(3) <= c*(R_(c-1)(3) - 1) + 2` |
| 691 | `2db76341` | `Rule` | `Ramsey Number of Hypergraphs` | `for 3-uniform hypergraphs R(4,4;3) = 13 (McKay-Radziszowski) and Erdos-Hajnal-Rado: 2**(c*k**2) <= R_3(k,k) <= 2**(2**(c'*k))` |
| 692 | `2dedc916` | `Rule` | `Infinite Ramsey Theorem` | `every colouring of the r-subsets of an infinite set with finitely many colours has an infinite monochromatic subset; this implies the finite theorem by compactness` |
| 693 | `81cee319` | `Rule` | `Happy Ending Problem` | `ES(n) = least number of points in general position in the plane guaranteeing a convex n-gon: ES(3) = 3, ES(4) = 5, ES(5) = 9, ES(6) = 17 (Szekeres-Peters 2006); the Erdos-Szekeres conjecture ES(n) = 2**(n-2) + 1 is proved up to 2**(n + o(n)) (Suk 2017)` |


#### P09.C02 Turan Theory and Extremal Graph Numbers  (leaves 694..707, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 694 | `e4ceba65` | `Rule` | `Turan Graph` | `T(n,r) = complete r-partite graph on n vertices with part sizes floor(n/r) or ceil(n/r); e(T(n,r)) = (n**2 - sum part sizes**2)/2 ~ (1 - 1/r)*n**2/2; e(T(n,2)) = floor(n**2/4)` |
| 695 | `df66f4f0` | `Rule` | `Mantel Theorem` | `a triangle-free graph on n vertices has at most floor(n**2/4) edges, with equality only for K_(floor(n/2),ceil(n/2))` |
| 696 | `6abde549` | `Rule` | `Turan Theorem` | `the maximum number of edges of a K_(r+1)-free graph on n vertices is e(T(n,r)), attained only by T(n,r); e.g. ex(6,K4) = 12` |
| 697 | `ae50626f` | `Rule` | `Turan Theorem, Independence Form (Caro-Wei)` | `alpha(G) >= sum_v 1/(d(v)+1) >= n/(d_avg + 1) (Caro-Wei); applied to the complement graph this gives Turan theorem` |
| 698 | `69d203d4` | `Rule` | `Erdos-Stone Theorem` | `ex(n,H) = (1 - 1/(chi(H)-1) + o(1))*n**2/2 for every graph H with chromatic number chi(H) >= 3; for bipartite H the order is o(n**2) (Kovari-Sos-Turan for K_(s,t))` |
| 699 | `dd2d6004` | `Rule` | `Kovari-Sos-Turan Theorem` | `ex(n,K_(s,t)) <= (1/2)*(t-1)**(1/s)*n**(2-1/s) + (s-1)*n/2 for 2 <= s <= t; z(n,n;2,2) <= (n/2)*(1 + sqrt(4n-3))` |
| 700 | `18ff2243` | `Rule` | `Zarankiewicz Values for K_(2,2)` | `z(n;2) = maximum 1s in an n x n 0-1 matrix with no 2 x 2 all-ones submatrix: 3, 6, 9, 12, 16, 21 for n = 2..7; n = 2, 3, 4 checked (3, 6, 9)` |
| 701 | `9e8e9d93` | `Rule` | `Projective Plane Extremal Graphs` | `for n = q**2 + q + 1 the point-line incidence graph of PG(2,q) attains z(n;2) = (q+1)*(q**2+q+1) and is the extremal C4-free bipartite graph; ex(n,C4) ~ (1/2)*n**(3/2)` |
| 702 | `cc1df113` | `Rule` | `Erdos-Simonovits Cycle Bounds` | `ex(n,C_(2k)) = O(n**(1+1/k)) (Bondy-Simonovits); the bounds are tight for k = 2, 3, 5 (Benson, Wenger); ex(n,{C3,C4,...,C_(2k)}) relates to the Moore bound and girth` |
| 703 | `6a7efbff` | `Rule` | `Turan Density and Hypergraph Turan Problem` | `pi(F) = lim ex(n,F)/C(n,k) exists for every k-uniform F; Turan conjecture for K_4^(3): pi = 5/9 (unproved); pi(K_4^(3)-) >= 2/7 (Frankl-Furedi), best known upper 0.2871 (Baber-Talbot flag algebras)` |
| 704 | `92e68b10` | `Rule` | `Turan Numbers of Paths and Trees` | `ex(n,P_k) <= (k-2)*n/2 (Erdos-Gallai) with equality for disjoint copies of K_(k-1); Erdos-Sos conjecture ex(n,T) <= (k-2)*n/2 for every tree T with k vertices` |
| 705 | `96ada422` | `Rule` | `Complement Form of Turan Theorem` | `the minimum number of edges of a graph on n vertices with independence number at most r is attained by r disjoint cliques of near-equal sizes (complement form of Turan theorem): 6 and 9 edges for n = 6, 7 and r = 2` |
| 706 | `97bfe250` | `Rule` | `Rainbow and Anti-Ramsey Numbers` | `ar(n,K_3) = n - 1 (maximum colours without a rainbow triangle); ar(n,K_k) = ex(n,K_(k-1)) + 1 (Erdos-Simonovits-Sos)` |
| 707 | `808f246a` | `Rule` | `Ramsey-Turan Theory` | `RT(n,K_3,o(n)) = o(n**2) and RT(n,K_4,o(n)) = n**2/8 + o(n**2) (Szemeredi, Bollobas-Erdos); the Ruzsa-Szemeredi (6,3) theorem gives n**2/e**(O(sqrt(log n))) edges` |


#### P09.C03 Schur, van der Waerden, Szemeredi and Related Arithmetic Ramsey Results  (leaves 708..718, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 708 | `9ca7ceb6` | `Rule` | `Schur Theorem` | `for every k there is S(k) such that any k-colouring of {1..S(k)+1} contains monochromatic x + y = z; Schur numbers S(k) (largest sum-free k-colourable initial segment) are 1, 4, 13, 44, 160 for k = 1..5 (S(5) = 160 by Heule 2017)` |
| 709 | `c50d5a52` | `Rule` | `Schur Number Bounds` | `S(k) >= (321**(k/5) - 1)/2 (Ageron et al.), S(k) <= floor(e*k!) - 1; weak Schur numbers WS(k) = 2, 8, 23, 66, 196 (k = 1..5; WS(5) computed 2017)` |
| 710 | `bd0c7d73` | `Rule` | `Rado Theorem` | `a linear system Ax = 0 is partition regular iff A satisfies the columns condition; x + y = z is partition regular, x + y = 3z is not, and ax + by = cz is regular iff some nonempty subset of {a,b,-c} sums to zero` |
| 711 | `805fb9e3` | `Rule` | `Van der Waerden Theorem` | `for all k, r there is W(k;r) such that any r-colouring of {1..W} contains a monochromatic k-term arithmetic progression; W(3;2) = 9 (checked), W(4;2) = 35, W(5;2) = 178, W(6;2) = 1132, W(3;3) = 27, W(4;3) = 293, W(3;4) = 76` |
| 712 | `26d500d8` | `Rule` | `Van der Waerden Bounds` | `Gowers: W(k;r) <= 2**(2**(r**(2**(2**(k+9))))); Berlekamp: W(p+1;2) > p*2**p for prime p; Szabo/Lovasz local lemma: W(k;r) > r**(k-1)/(2*e*k)` |
| 713 | `f0ad8c40` | `Rule` | `Hales-Jewett Theorem` | `for all t, r there is HJ(t,r) such that every r-colouring of [t]**n, n >= HJ(t,r), contains a monochromatic combinatorial line; implies van der Waerden; HJ(2,r) = r` |
| 714 | `9e54446d` | `Rule` | `Szemeredi Theorem` | `every subset A of the integers with positive upper density contains arbitrarily long arithmetic progressions; quantitative version r_k(N) = o(N); Roth: r_3(N) = O(N/log log N), Kelley-Meka 2023: r_3(N) <= N*exp(-c*(log N)**(1/12))` |
| 715 | `51b68f39` | `Rule` | `Behrend Construction and Salem-Spencer Sets` | `r_3(N) >= N*exp(-c*sqrt(log N)) (Behrend 1946, 3-AP-free sets from spheres); r_3(N) for small N: 1, 2, 2, 3, 4, 4, 4, 4, 5, 5, 6, 6, 7, 8, 8, 8 for N = 1..16` |
| 716 | `98b27bc7` | `Rule` | `Green-Tao Theorem` | `the primes contain arbitrarily long arithmetic progressions; the longest known has 27 terms; they contain 3-APs with common difference d (e.g. 3, 5, 7)` |
| 717 | `59a8f428` | `Rule` | `Cap Set Problem` | `the largest subset of F_3**n without a 3-term progression (cap set) has size r_n; r_1..r_6 = 2, 4, 9, 20, 45, 112; Ellenberg-Gijswijt: r_n <= c**n with c = 2.756... < 3 (polynomial method of Croot-Lev-Pach)` |
| 718 | `060cc0ea` | `Rule` | `Sunflower Lemma` | `a family of more than (p-1)**k * k! sets of size at most k contains a sunflower (Delta-system) with p petals (Erdos-Rado); Erdos-Rado conjecture: (C*p)**k suffices; Alweiss-Lovett-Wu-Zhang: (C*p*log k)**k` |


### Part P10 — EXTREMAL SET THEORY AND SET SYSTEMS  (leaves 719..740)


#### P10.C01 Antichains, Chains and Intersecting Families  (leaves 719..740, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 719 | `34a8aa6a` | `Rule` | `Sperner Theorem` | `an antichain in the Boolean lattice 2**[n] has at most C(n,floor(n/2)) sets, with equality only for all sets of size floor(n/2) (or ceil(n/2) when n is odd)` |
| 720 | `d2104426` | `Rule` | `LYM Inequality` | `for an antichain F in 2**[n]: sum_(A in F) 1/C(n,abs(A)) <= 1 (Lubell-Yamamoto-Meshalkin), which implies Sperner theorem; equality iff F consists of all k-sets` |
| 721 | `0cc89f1a` | `Rule` | `Dilworth Theorem` | `in a finite poset the maximum antichain size equals the minimum number of chains covering the poset; Mirsky: the maximum chain length equals the minimum number of antichains partitioning it` |
| 722 | `a821bbe4` | `Rule` | `Symmetric Chain Decomposition` | `the Boolean lattice 2**[n] partitions into C(n,floor(n/2)) symmetric chains (de Bruijn-Tengbergen-Kruyswijk); e.g. n = 3 gives chains of lengths 4 and 2, 2` |
| 723 | `e7187f90` | `Rule` | `Erdos-Ko-Rado Theorem` | `if F is a family of r-subsets of [n] with n >= 2r in which any two sets intersect then abs(F) <= C(n-1,r-1); for n > 2r equality only for stars (all sets containing a fixed element)` |
| 724 | `86e12377` | `Rule` | `Erdos-Ko-Rado for n < 2r and n = 2r` | `for n < 2r every two r-sets intersect so the maximum is C(n,r); for n = 2r the maximum is C(2r-1,r-1) = C(2r,r)/2 (choose one of each complementary pair); Kneser graph K(n,r) independence number C(n-1,r-1) for n >= 2r` |
| 725 | `1dc8a43b` | `Rule` | `Hilton-Milner Theorem` | `for n > 2r the largest non-trivial intersecting family (no common element) of r-sets has C(n-1,r-1) - C(n-r-1,r-1) + 1 sets` |
| 726 | `c41d7b80` | `Rule` | `Katona Cycle Method` | `an intersecting family of r-subsets arranged around a cycle of [n] has at most r arcs; averaging over all cyclic orders gives the Erdos-Ko-Rado bound abs(F) <= (r/n)*C(n,r) = C(n-1,r-1)` |
| 727 | `a1bb5679` | `Rule` | `Kruskal-Katona Theorem` | `if N = C(a_k,k) + C(a_(k-1),k-1) + ... + C(a_j,j) (cascade, a_k > ... > a_j >= j >= 1) then the minimum size of the shadow of a family of N k-sets is C(a_k,k-1) + ... + C(a_j,j-1); attained by initial segments of the colexicographic order` |
| 728 | `c87c09ef` | `Rule` | `Lovasz Version of Kruskal-Katona` | `if abs(F) = C(x,k) with real x >= k then the shadow has at least C(x,k-1) sets; implies the Erdos-Ko-Rado bound and Sperner via shadow chains` |
| 729 | `435f95ed` | `Rule` | `Kleitman Theorem on Union-Free and Intersecting Families` | `a family F subset of 2**[n] such that any two sets intersect has at most 2**(n-1) sets (maximum attained by all sets containing a fixed element, or all sets of size > n/2 for odd n); an intersecting and co-intersecting (union not [n]) family has at most 2**(n-2) sets` |
| 730 | `4d581c0c` | `Rule` | `Frankl-Wilson Theorem` | `if q is a prime power and F is a family of k-subsets of [n] such that abs(A cap B) is not congruent to k modulo q for all distinct A, B in F, then abs(F) <= C(n,q-1); used for explicit Ramsey graphs and counterexamples to the Borsuk conjecture (Kahn-Kalai)` |
| 731 | `41fe6e0e` | `Rule` | `Ray-Chaudhuri-Wilson Theorem` | `if F is a family of k-subsets of [n] and abs(A cap B) takes only s distinct values for distinct A, B then abs(F) <= C(n,s)` |
| 732 | `b8761bcb` | `Rule` | `Fisher Inequality` | `in a 2-(v,k,lambda) design (lambda >= 1, k < v) the number of blocks satisfies b >= v; more generally for any family with all pairwise intersections of size exactly lambda > 0 (Fisher-type, Majumdar) abs(F) <= n` |
| 733 | `029cbbde` | `Rule` | `Oddtown and Eventown Theorems` | `if F is a family of subsets of [n] with every set of odd size and every pairwise intersection of even size then abs(F) <= n (Berlekamp); for even sizes and even intersections abs(F) <= 2**floor(n/2) counting the empty set (attained by pairing the points)` |
| 734 | `c629575a` | `Rule` | `Bollobas Set-Pairs Inequality` | `if (A_i,B_i) i = 1..m are pairs of sets with A_i cap B_i empty and A_i cap B_j nonempty for i != j then sum_i 1/C(abs(A_i)+abs(B_i),abs(A_i)) <= 1; in particular m <= C(a+b,a) for abs(A_i) = a, abs(B_i) = b` |
| 735 | `db098193` | `Rule` | `Sunflower (Delta-System) Lemma` | `a family of more than k!*(p-1)**k sets each of size at most k contains p sets whose pairwise intersections are all equal (kernel); minimal bounds sharp for k = 1 and conjectural exponentially in k` |
| 736 | `bdd4a165` | `Rule` | `Helly-Type Theorem for Set Systems` | `if every k+1 members of a finite family of convex sets in R**k intersect then all intersect; for intervals k = 1: pairwise intersecting intervals have a common point` |
| 737 | `34363cf7` | `Rule` | `Sauer-Shelah Lemma` | `a family F of subsets of an n-set with VC dimension d has at most sum_(i=0..d) C(n,i) members; the bound is attained by all sets of size at most d; the family shatters at least abs(F) sets` |
| 738 | `f2af786a` | `Rule` | `Frankl Union-Closed Sets Conjecture` | `every finite union-closed family F with a non-empty member has an element in at least half of its members; best known constant about 0.38234 (Gilmer 2022, Sawin, Chase-Lovett, Alweiss-Huang-Sellke improved to (3 - sqrt(5))/2 = 0.382)` |
| 739 | `a8e2fdb9` | `Rule` | `Kleitman-Rothschild and Counting Antichains` | `the number of antichains of 2**[n] is the Dedekind number M(n): 2, 3, 6, 20, 168, 7581, 7828354, 2414682040998, 56130437228687557907788 for n = 0..8; M(n) = 2**((1+o(1))*C(n,n/2)) (Korshunov, Kleitman)` |
| 740 | `bc26d2cb` | `Rule` | `Number of Intersecting Families Bounds` | `Erdos-Ko-Rado extends to t-intersecting families: for n > (t+1)*(r-t+1) a family of r-sets with pairwise intersections at least t has at most C(n-t,r-t) sets (Frankl, Wilson); the extremal examples are 'all sets containing a fixed t-set'` |


### Part P11 — BLOCK DESIGNS, FINITE GEOMETRIES, LATIN SQUARES AND HADAMARD MATRICES  (leaves 741..788)


#### P11.C01 Block Designs and Steiner Systems  (leaves 741..756, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 741 | `1bea6985` | `Rule` | `t-Design Definition` | `a t-(v,k,lambda) design is a set of v points with a collection of k-subsets (blocks) such that every t-subset lies in exactly lambda blocks; then every i-subset (i <= t) lies in lambda_i = lambda*C(v-i,t-i)/C(k-i,t-i) blocks, which must be integers` |
| 742 | `228726aa` | `Rule` | `2-Design Parameter Relations` | `b*k = v*r and r*(k-1) = lambda*(v-1) with r = number of blocks through a point, b = lambda*v*(v-1)/(k*(k-1)); Fisher inequality b >= v for 1 < k < v` |
| 743 | `b3a79e36` | `Rule` | `Symmetric Design` | `a 2-(v,k,lambda) design with b = v (so r = k) satisfies k*(k-1) = lambda*(v-1) and any two blocks meet in exactly lambda points; complement is a 2-(v,v-k,v-2k+lambda) design` |
| 744 | `2eebd81d` | `Rule` | `Bruck-Ryser-Chowla Theorem` | `if a symmetric 2-(v,k,lambda) design exists then: for v even k - lambda is a perfect square; for v odd the equation x**2 = (k-lambda)*y**2 + (-1)**((v-1)/2)*lambda*z**2 has a nontrivial integer solution` |
| 745 | `e278741f` | `Rule` | `Fano Plane` | `the projective plane of order 2: 2-(7,3,1) design, 7 points, 7 lines, 3 points per line, automorphism group PSL(2,7) = GL(3,2) of order 168; unique up to isomorphism` |
| 746 | `b72f55c9` | `Rule` | `Steiner Triple Systems` | `an STS(v) = S(2,3,v) exists iff v = 1 or 3 mod 6 (Kirkman 1847); number of blocks v(v-1)/6; numbers of isomorphism classes for v = 7, 9, 13, 15, 19: 1, 1, 2, 80, 11084874829; labelled counts 30 for v = 7 and 840 for v = 9` |
| 747 | `bdda2c4a` | `Rule` | `Affine Plane of Order 3 as STS(9)` | `AG(2,3) is the unique STS(9): 9 points, 12 lines, 4 parallel classes (resolvable: a Kirkman-type structure); automorphism group of order 432` |
| 748 | `a7ef35d6` | `Rule` | `Kirkman Triple Systems and Schoolgirl Problem` | `a resolvable STS(v) (Kirkman triple system) exists iff v = 3 mod 6 (Ray-Chaudhuri-Wilson 1971); KTS(15) solves Kirkman's schoolgirl problem (7 days, 5 triples per day) and has 7 isomorphism classes` |
| 749 | `52a2d2b8` | `Rule` | `Steiner Quadruple Systems` | `an SQS(v) = S(3,4,v) exists iff v = 2 or 4 mod 6 (Hanani); number of blocks v(v-1)(v-2)/24; SQS(8) and SQS(10) are unique, 4 SQS(14), 1054163 SQS(16)` |
| 750 | `bca3101c` | `Rule` | `Witt Designs` | `the Steiner systems S(5,6,12), S(5,8,24), S(4,5,11), S(3,6,22), S(4,7,23) have automorphism groups M12, M24, M11, Aut(M22) = M22:2, M23; S(5,8,24) has 759 octads, S(5,6,12) has 132 hexads` |
| 751 | `be0398b6` | `Rule` | `Keevash Existence Theorem` | `for fixed 1 <= t < k, S(t,k,v) exists for all sufficiently large v satisfying the divisibility conditions that C(k-i,t-i) divides C(v-i,t-i) for 0 <= i < t (Keevash 2014, arXiv 1401.3665; randomised algebraic construction)` |
| 752 | `7fc7dfc7` | `Rule` | `Hadamard 3-Design and Hadamard 2-Design` | `a Hadamard matrix of order 4n gives a symmetric 2-(4n-1,2n-1,n-1) design and a 3-(4n,2n,n-1) design; order 12 gives the 2-(11,5,2) biplane and 3-(12,6,2)` |
| 753 | `38dcfae1` | `Rule` | `Biplanes and Higher Symmetric Designs` | `symmetric designs with lambda = 2: known k = 3, 4, 5, 6, 9, 11, 13; lambda = 1 gives projective planes; Paley-type symmetric designs 2-(q,(q-1)/2,(q-3)/4) for prime power q = 3 mod 4` |
| 754 | `f1cdad79` | `Rule` | `Resolvable and Affine Designs` | `a 2-(v,k,1) design is resolvable if blocks split into parallel classes; affine plane of order q is a resolvable 2-(q**2,q,1) design with q+1 parallel classes; Bose: a resolvable 2-(v,k,1) design has b >= v + r - 1` |
| 755 | `071bb206` | `Rule` | `Pairwise Balanced Designs and Erdos-De Bruijn` | `a pairwise balanced design with lambda = 1 on v points, not all points on one block, has at least v blocks (Erdos-De Bruijn), with equality iff a projective plane or a near-pencil` |
| 756 | `d486d825` | `Rule` | `Ray-Chaudhuri-Wilson Block Bound` | `a 2s-(v,k,lambda) design has at least C(v,s) blocks (generalised Fisher); equality holds for tight designs, e.g. S(5,8,24) at s = 2 gives 759 >= C(24,2) = 276` |


#### P11.C02 Projective and Affine Planes, Finite Geometry  (leaves 757..766, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 757 | `3cc90f8b` | `Rule` | `Finite Projective Plane` | `order q: q**2+q+1 points, q**2+q+1 lines, q+1 points per line, q+1 lines per point, any two points on one line and any two lines meeting in one point; exists for q = prime power (PG(2,q)); equivalent to a symmetric 2-(q**2+q+1,q+1,1) design` |
| 758 | `a2c37e35` | `Rule` | `Nonexistence of Order 6 and 10` | `no projective plane of order 6 (Bruck-Ryser: 6 = 2 mod 4 is not a sum of two squares) and none of order 10 (Lam-Thiel-Swiercz 1989, computer search); order 12 is open, and 10 = 1 + 9 is a sum of two squares so Bruck-Ryser alone does not exclude it; Bruck-Ryser: order n = 1 or 2 mod 4 requires n to be a sum of two squares` |
| 759 | `ecd19ff8` | `Rule` | `Affine Plane` | `order q: q**2 points, q**2+q lines, q points per line, q+1 parallel classes; obtained from a projective plane by deleting a line; AG(2,q) for prime powers q; a projective plane of order q exists iff an affine plane of order q exists` |
| 760 | `65b280b5` | `Rule` | `Projective Space PG(n,q) Counts` | `points (q**(n+1) - 1)/(q - 1); number of k-dimensional projective subspaces = Gaussian binomial [n+1 choose k+1]_q; lines through a point in PG(2,q): q+1` |
| 761 | `6f71997b` | `Rule` | `Desargues and Pappus Theorems` | `PG(2,F) coordinatised over a field satisfies Desargues and (if F is commutative) Pappus; a projective plane is Desarguesian iff it is coordinatised by a division ring; Hall: non-Desarguesian planes exist for orders 9, 16, 25, ...` |
| 762 | `0408a266` | `Rule` | `Hyperovals and Arcs` | `a (k,2)-arc in PG(2,q) has at most q+2 points for even q (hyperoval) and q+1 for odd q (oval; Segre: oval = conic, q odd); maximum k-arcs are connected with MDS codes` |
| 763 | `2245547e` | `Rule` | `Generalized Quadrangles and Polygons` | `generalized quadrangle GQ(s,t) has (s+1)(st+1) points and (t+1)(st+1) lines; Feit-Higman: finite generalised n-gons with s,t >= 2 exist only for n = 2, 3, 4, 6, 8` |
| 764 | `72035453` | `Rule` | `Moore Bound and Cages` | `a k-regular graph of girth 5 has at least k**2+1 vertices (Moore graphs: k = 2, 3, 7, possibly 57); the Petersen graph (k = 3, 10 vertices) and Hoffman-Singleton graph (k = 7, 50 vertices) attain it` |
| 765 | `58fdf215` | `Rule` | `Number of Lines and Planes in Finite Spaces` | `number of lines in AG(n,q) = q**(n-1)*(q**n - 1)/(q - 1); in PG(2,q): q**2+q+1; number of k-dim subspaces of F_q**n = [n choose k]_q; of 2-dim subspaces of F_2**4 = 35` |
| 766 | `301ffae3` | `Rule` | `Spreads and Partial Spreads` | `a spread of PG(3,q) is a set of q**2+1 pairwise skew lines partitioning the points; PG(2n-1,q) has a spread of (n-1)-subspaces; used for translation planes and Kirkman-type resolutions` |


#### P11.C03 Latin Squares and Mutually Orthogonal Latin Squares  (leaves 767..779, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 767 | `b75a4732` | `Rule` | `Latin Square` | `an n x n array over n symbols with each symbol once in each row and column; Cayley table of a finite group (quasigroup) is a Latin square; reduced if first row and column are in natural order` |
| 768 | `b5332f67` | `Rule` | `Number of Latin Squares` | `L_n = n!*(n-1)!*R_n with R_n the number of reduced squares: R_n = 1, 1, 1, 4, 56, 9408, 16942080, 535281401856; L_n = 1, 2, 12, 576, 161280, 812851200 for n = 1..6` |
| 769 | `32928cdd` | `Rule` | `Latin Square Counting Bounds: prod_(k=1..n) (k!)**(n/k) >= L_n >= (n!)**(2n)/n**(n**2) (van der Waerden permanent lower bound); ln L_n ~ n**2*ln n - 2*n**2 as n` | `inf` |
| 770 | `ed2718b0` | `Rule` | `Isotopy and Main Classes` | `numbers of isotopy classes of Latin squares of order n = 1..8: 1, 1, 1, 2, 2, 22, 564, 1676267; main classes (isotopy up to conjugation) 1, 1, 1, 2, 2, 12, 147, 283657` |
| 771 | `ea09d5f0` | `Rule` | `Orthogonal Latin Squares` | `two Latin squares of order n are orthogonal if superimposing them gives all n**2 ordered pairs; N(n) = maximum size of a set of MOLS of order n, N(n) <= n - 1 with equality iff a projective plane of order n exists` |
| 772 | `218bb696` | `Rule` | `MOLS from Finite Fields` | `for a prime power q the squares L_a(i,j) = a*i + j in GF(q), a != 0, are q - 1 mutually orthogonal Latin squares of order q; verified for q = 5, 7 (prime)` |
| 773 | `dbf9fccb` | `Rule` | `MacNeish Bound and Construction` | `N(mn) >= min(N(m),N(n)) (direct product); N(n) >= p_1**(a_1) - 1 where n = p_1**a_1*...*p_r**a_r with p_1**a_1 the smallest prime power factor` |
| 774 | `d26a5827` | `Rule` | `Euler 36 Officers Problem` | `no pair of orthogonal Latin squares of order 6 exists (Tarry 1900, exhaustive); Bose-Shrikhande-Parker 1960: pairs of orthogonal Latin squares exist for every order n except 2 and 6` |
| 775 | `93c3ad91` | `Rule` | `Known MOLS Counts` | `N(2) = 1, N(3) = 2, N(4) = 3, N(5) = 4, N(6) = 1, N(7) = 6, N(8) = 7, N(9) = 8, N(10) >= 2, N(12) >= 5, N(14) >= 3, N(15) >= 4` |
| 776 | `0ec9b4b1` | `Rule` | `Transversals and Ryser-Brualdi-Stein Conjecture` | `a transversal of a Latin square of order n is a set of n cells, one per row, column and symbol; a square has an orthogonal mate iff it decomposes into n disjoint transversals; Ryser: every odd-order Latin square has a transversal; every square has a partial transversal of length n - 1 (conjecture)` |
| 777 | `65d64185` | `Rule` | `Cayley Tables of Cyclic Groups` | `the Cayley table of Z_n has an orthogonal mate iff n is odd; Z_n has transversals iff n is odd (Hall-Paige: a finite group has a complete mapping iff its Sylow 2-subgroups are trivial or non-cyclic)` |
| 778 | `0635be6e` | `Rule` | `Completion of Latin Rectangles` | `every k x n Latin rectangle (k < n) extends to a Latin square (Hall 1945); Evans conjecture: every partial Latin square of order n with at most n - 1 filled cells can be completed (Smetaniuk 1981, Andersen-Hilton 1983)` |
| 779 | `6f42d950` | `Rule` | `Orthogonal Arrays` | `OA(N,k,s,t) is an N x k array over s symbols in which every t columns contain every t-tuple equally often (lambda = N/s**t times); k - 2 MOLS of order n give OA(n**2,k,n,2); Rao bound N >= sum_(i=0..t/2) C(k,i)*(s-1)**i for t even` |


#### P11.C04 Hadamard Matrices and Conference Matrices  (leaves 780..788, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 780 | `3fea5b98` | `Rule` | `Hadamard Matrix` | `an n x n matrix H with entries +-1 and H*H**T = n*I; det(H) = +-n**(n/2) (Hadamard bound \|det\| <= n**(n/2)); order n is 1, 2 or a multiple of 4` |
| 781 | `911e781b` | `Rule` | `Sylvester Construction` | `H_(2n) = [[H_n, H_n],[H_n, -H_n]] gives Hadamard matrices of order 2**k (the Walsh-Hadamard matrices); H_4 verified` |
| 782 | `3778a100` | `Rule` | `Paley Construction I` | `for a prime power q = 3 mod 4: H = I + S with S the Jacobsthal-type skew matrix (Legendre symbol chi(j - i), border row/column of 1, -1) is a Hadamard matrix of order q + 1: orders 12 (q = 11), 20 (q = 19), 24 (q = 23), 28 (q = 27)` |
| 783 | `9be5e5eb` | `Rule` | `Paley Construction II` | `for a prime power q = 1 mod 4 the symmetric conference matrix of order q+1 yields a Hadamard matrix of order 2*(q+1): orders 12 (q = 5), 20 (q = 9), 28 (q = 13), 36 (q = 17)` |
| 784 | `667deb95` | `Rule` | `Hadamard Conjecture` | `a Hadamard matrix of every order 4n exists; smallest unresolved order is 668 (and 716, 892 are the next open orders below 1000 in recent tables); Williamson, Goethals-Seidel and Turyn constructions give many orders` |
| 785 | `2895d761` | `Rule` | `Hadamard Equivalence Classes` | `numbers of inequivalent Hadamard matrices of orders 1, 2, 4, 8, 12, 16, 20, 24, 28, 32: 1, 1, 1, 1, 1, 5, 3, 60, 487, 13710027` |
| 786 | `986f2eeb` | `Rule` | `Conference Matrices` | `a conference matrix of order n is C with zero diagonal, +-1 off-diagonal and C*C**T = (n-1)*I; symmetric ones exist only if n = 2 mod 4 and n - 1 is a sum of two squares; Paley: n = q+1 for prime power q = 1 mod 4 (n = 6, 10, 14, 18, 26, 30)` |
| 787 | `3b6b9375` | `Rule` | `Hadamard Matrices and Error-Correcting Codes` | `rows of a normalised Hadamard matrix of order n and their negatives form a binary code (n, 2n, n/2) (Hadamard code); Reed-Muller RM(1,m) is the Sylvester Hadamard code with parameters (2**m, m+1, 2**(m-1)); Plotkin bound met with equality` |
| 788 | `4d9337fc` | `Rule` | `Maximal Determinant Problem` | `maximal determinant of an n x n matrix with entries +-1: 1, 2, 4, 16, 48, 160, 576 for n = 1..7; equals n**(n/2) iff a Hadamard matrix of order n exists; Barba bound sqrt(2n-1)*(n-1)**((n-1)/2) for odd n` |


### Part P12 — THE PROBABILISTIC METHOD  (leaves 789..814)


#### P12.C01 First Moment, Linearity of Expectation and Alteration  (leaves 789..801, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 789 | `06740ad8` | `Rule` | `Basic Probabilistic Principle` | `if a random object from a finite space has E[X] >= t then some object has X >= t (and some has X <= E[X]); if Pr(object has property) > 0 then an object with the property exists` |
| 790 | `6bf3c7ff` | `Rule` | `Max-Cut Lower Bound` | `every graph with m edges has a cut with at least m/2 edges (each edge is cut with probability 1/2); in fact at least m/2 + (n-1)/4 (Edwards bound for connected graphs); verified: the triangle has max cut 2 >= 3/2 and K4 has max cut 4 >= 3` |
| 791 | `76336257` | `Rule` | `Satisfiability by Random Assignment` | `a CNF formula with m clauses each of exactly k distinct literals has an assignment satisfying at least (1 - 2**(-k))*m clauses; if m < 2**k it is satisfiable` |
| 792 | `87a72cee` | `Rule` | `Tournaments with Many Hamiltonian Paths (Szele)` | `there is a tournament on n players with at least n!/2**(n-1) Hamiltonian paths; checked n = 4: the maximum over all 64 tournaments is 5 >= 24/8 = 3` |
| 793 | `278e09b1` | `Rule` | `Erdos Lower Bound for Ramsey Numbers` | `if C(n,k)*2**(1 - C(k,2)) < 1 then R(k,k) > n; consequently R(k,k) > 2**(k/2) for k >= 3 (take n = floor(2**(k/2)))` |
| 794 | `b82bf763` | `Rule` | `Alteration Method for Independent Sets` | `a graph with n vertices and average degree d >= 1 has an independent set of at least n/(2d) vertices (delete one endpoint of each edge after sampling each vertex with probability 1/d); Turan sharpens it to n/(d+1) (Caro-Wei)` |
| 795 | `7742b4ea` | `Rule` | `Existence of Large Sum-Free Subsets (Erdos)` | `every set of n nonzero integers contains a sum-free subset of size more than n/3 (random dilation modulo a prime p = 3k+2); Bourgain improved the constant to (n+2)/3` |
| 796 | `1cc8ff2a` | `Rule` | `Crossing Number Inequality (Ajtai-Chvatal-Newborn-Szemeredi, Leighton)` | `every graph with n vertices and e >= 4n edges has crossing number cr(G) >= e**3/(64*n**2); amplification of cr >= e - 3n + 6 by random vertex sampling; implies the Szemeredi-Trotter incidence bound I(P,L) = O(n**(2/3)*m**(2/3) + n + m)` |
| 797 | `ba58e717` | `Rule` | `Graphs with Large Girth and Chromatic Number (Erdos 1959)` | `for all g, k there is a graph with girth > g and chromatic number > k (G(n,p) with p = n**(theta - 1), delete short cycles, independence number small); explicit constructions by Lovasz and Lubotzky-Phillips-Sarnak` |
| 798 | `0b1c923c` | `Rule` | `Property B and Hypergraph Two-Colouring` | `an n-uniform hypergraph with fewer than 2**(n-1) edges is 2-colourable; m(n) = minimum number of edges of a non-2-colourable n-uniform hypergraph satisfies 2**(n-1) <= m(n) <= O(n**2*2**n) (Erdos), m(2) = 3, m(3) = 7 (Fano plane)` |
| 799 | `404f45ff` | `Rule` | `Probabilistic Method for Discrepancy` | `for any n subsets of an n-element set there is a 2-colouring of the points with discrepancy at most 6*sqrt(n) (Spencer, six standard deviations); random colouring gives O(sqrt(n*log n))` |
| 800 | `4f560d44` | `Rule` | `Method of Conditional Expectations` | `the existence argument for E[X] >= t becomes a deterministic algorithm by fixing random bits one at a time, always choosing the value that keeps the conditional expectation >= t; e.g. a cut of at least m/2 edges in O(n+m) time` |
| 801 | `293422dd` | `Rule` | `Pairwise Independence and Derandomisation` | `n pairwise independent unbiased bits can be generated from O(log n) truly random bits (e.g. a*x + b over GF(2**m) inner products); the Chebyshev bound applies, so one gets deterministic algorithms with 2**O(log n) = poly(n) sample space` |


#### P12.C02 Second Moment, Local Lemma and Concentration  (leaves 802..814, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 802 | `3b2b67c0` | `Rule` | `Second Moment Method` | `for a nonnegative integer random variable X: Pr(X = 0) <= Var(X)/E[X]**2; and Pr(X > 0) >= E[X]**2/E[X**2] (Paley-Zygmund form)` |
| 803 | `70977630` | `Rule` | `Thresholds in the Random Graph G(n,p)` | `properties have sharp or coarse thresholds: containing a triangle at p = 1/n; connectivity at p = ln(n)/n (isolated vertices vanish); Hamilton cycle at p = (ln n + ln ln n)/n; giant component at p = 1/n (emergence at c = np = 1); clique number about 2*log2(n) for p = 1/2` |
| 804 | `a394a7b9` | `Rule` | `Chromatic Number of G(n,1/2)` | `chi(G(n,1/2)) = (1/2 + o(1))*n/log2(n) with high probability (Bollobas 1988); independence number alpha = (2 + o(1))*log2(n) (matched by Matula)` |
| 805 | `2b21afef` | `Rule` | `Lovasz Local Lemma (Symmetric Form)` | `if events A_1..A_n each have probability at most p and each is independent of all but at most d others, and e*p*(d+1) <= 1, then with positive probability none of the events occurs; Shearer: p < (d-1)**(d-1)/d**d is sufficient and optimal` |
| 806 | `7352cb86` | `Rule` | `Asymmetric Local Lemma` | `if there exist x_i in [0,1) with Pr(A_i) <= x_i*prod_(j adjacent i) (1 - x_j) then Pr(no A_i) >= prod_i (1 - x_i) > 0 (Spencer's version)` |
| 807 | `b2f1e8a5` | `Rule` | `Local Lemma Application to k-SAT` | `a k-CNF formula in which each clause shares variables with at most d other clauses and e*(d+1) <= 2**k is satisfiable; so every variable occurring in at most 2**k/(e*k) clauses guarantees satisfiability` |
| 808 | `d6efecf0` | `Rule` | `Moser-Tardos Algorithm` | `resample the variables of any violated bad event until none is violated; under the asymmetric LLL condition the expected number of resamplings of event A_i is at most x_i/(1 - x_i) (algorithmic LLL, Moser-Tardos 2010, Godel Prize 2020)` |
| 809 | `9bcf5d4e` | `Rule` | `Chernoff Bounds for Binomial Tails` | `for X ~ Bin(n,p), mu = n*p: Pr(X >= (1+d)*mu) <= exp(-d**2*mu/(2+d)) and Pr(X <= (1-d)*mu) <= exp(-d**2*mu/2) (0 < d <= 1)` |
| 810 | `b3c8abef` | `Rule` | `Hoeffding and Azuma Inequalities` | `for independent X_i in [a_i,b_i]: Pr(S - E[S] >= t) <= exp(-2*t**2/sum (b_i-a_i)**2); for a martingale with bounded differences c_i: Pr(abs(M_n - M_0) >= t) <= 2*exp(-t**2/(2*sum c_i**2))` |
| 811 | `7dfba959` | `Rule` | `McDiarmid Bounded Differences Inequality` | `if f changes by at most c_i when only coordinate i of independent inputs changes then Pr(f - E[f] >= t) <= exp(-2*t**2/sum c_i**2); gives concentration of the chromatic number of G(n,p) within sqrt(n) (Shamir-Spencer)` |
| 812 | `d6557b49` | `Rule` | `Janson Inequality` | `for sums of indicators of events B_i that are monotone and sparsely dependent: Pr(no B_i occurs) <= exp(-mu + Delta/2) with mu = sum Pr(B_i) and Delta = sum over dependent ordered pairs Pr(B_i and B_j); used for the lower tail of triangle counts` |
| 813 | `c8ada946` | `Rule` | `Talagrand Convex Distance Inequality` | `for a product probability space and a set A: Pr(A)*Pr(d_T(x,A) >= t) <= exp(-t**2/4) where d_T is the convex distance; yields concentration of the longest increasing subsequence and of Lipschitz functions with small certificates` |
| 814 | `b58c532c` | `Rule` | `Entropy Compression` | `entropy compression arguments (Moser) show that the resampling algorithm terminates by proving that a long execution would compress the random input below its entropy; underlies Moser-Tardos and many constructive local-lemma results` |


### Part P13 — ENUMERATION TABLES AND RECREATIONAL COUNTING  (leaves 815..1329)


#### P13.C01 Enumeration Tables of Structures  (leaves 815..839, 25 leaves)

| ord | key | kind | expression | sequence (first terms) |
|---:|:---|:---|:---|:---|
| | | | **Graphs, tournaments and orders** | |
| 815 | `7495c72b` | `Row` | `Labelled graphs` | `2**C(n,2): 1, 1, 2, 8, 64, 1024, 32768, 2097152, 268435456 for n = 0..8` |
| 816 | `91d6fc92` | `Row` | `Unlabelled graphs g(n)` | `Burnside over S_n acting on pairs: 1, 2, 4, 11, 34, 156, 1044 for n = 1..7` |
| 817 | `213300b2` | `Row` | `Connected labelled graphs` | `c(n) = 2**C(n,2) - sum_k C(n-1,k-1)*c(k)*2**C(n-k,2): 1, 1, 4, 38, 728, 26704, 1866256 for n = 1..7` |
| 818 | `02c6f097` | `Row` | `Labelled trees` | `n**(n-2): 1, 1, 3, 16, 125, 1296, 16807, 262144 for n = 1..8` |
| 819 | `fb2f5a6d` | `Row` | `Unlabelled rooted trees` | `Otter recurrence: 1, 1, 2, 4, 9, 20, 48, 115, 286, 719, 1842, 4766 for n = 1..12` |
| 820 | `b21006dc` | `Row` | `Unlabelled free trees` | `A000055: 1, 1, 1, 2, 3, 6, 11, 23 for n = 1..8` |
| 821 | `1d643fd2` | `Row` | `Labelled partial orders` | `A001035: 1, 3, 19, 219 for n = 1..4` |
| 822 | `7c3a1823` | `Row` | `Labelled topologies on n points` | `A000798 (equals labelled preorders): 1, 4, 29, 355 for n = 1..4` |
| 823 | `378f7783` | `Row` | `Unlabelled tournaments` | `A000568: 1, 1, 2, 4, 12 for n = 1..5` |
| 824 | `d27290ca` | `Row` | `Labelled tournaments` | `2**C(n,2): 1, 2, 8, 64, 1024, 32768, 2097152 for n = 1..7` |
| | | | **Matrices, words and arithmetic structures** | |
| 825 | `a81087c7` | `Row` | `0-1 matrices with all row and column sums 2` | `A001499: 1, 6, 90, 2040 for n = 2..5` |
| 826 | `b677fad9` | `Row` | `0-1 matrices with all row and column sums 1 (permutation matrices)` | `n!: 1, 2, 6, 24, 120, 720 for n = 1..6` |
| 827 | `2f8834f9` | `Row` | `Multiplicative partitions of n` | `number of ways to write n as an unordered product of integers > 1: 1, 1, 1, 2, 1, 2, 1, 3, 2, 2, 1, 4, 1, 2, 2, 5, 1, 4, 1, 4, 2, 2, 1, 7 for n = 1..24` |
| 828 | `5904a0f0` | `Row` | `Ordered factorisations of n` | `A074206: 1, 1, 1, 2, 1, 3, 1, 4, 2, 3, 1, 8, 1, 3, 3, 8, 1, 8, 1, 8, 3, 3, 1, 20 for n = 1..24` |
| 829 | `1130ba13` | `Row` | `Binary words of length n with no two adjacent 1s` | `F_(n+2): 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233 for n = 0..11` |
| 830 | `65cfa4c6` | `Row` | `Binary words of length n avoiding 111` | `tribonacci: a(n) = a(n-1)+a(n-2)+a(n-3): 1, 2, 4, 7, 13, 24, 44, 81, 149, 274, 504, 927 for n = 0..11` |
| 831 | `553e77b9` | `Row` | `Binary words of length n with equal numbers of 0s and 1s` | `C(n,n/2) (n even): 1, 0, 2, 0, 6, 0, 20, 0, 70, 0, 252 for n = 0..10` |
| | | | **Lattice walks and polyominoes** | |
| 832 | `27fc8c88` | `Row` | `Self-avoiding walks on Z**2` | `c_n, growth rate mu = 2.63815853...: 4, 12, 36, 100, 284, 780, 2172, 5916, 16268, 44100, 120292 for n = 1..11` |
| 833 | `53e263f1` | `Row` | `Fixed polyominoes` | `A001168: 1, 2, 6, 19, 63, 216, 760 for n = 1..7` |
| 834 | `0f029c73` | `Row` | `Free polyominoes` | `A000105 (up to rotations and reflections): 1, 1, 2, 5, 12, 35, 108 for n = 1..7` |
| 835 | `46904976` | `Row` | `Walks of length n on Z returning to the origin (+-1 steps)` | `C(n,n/2) (n even), 0 otherwise: 1, 0, 2, 0, 6, 0, 20, 0, 70, 0, 252 for n = 0..10` |
| 836 | `8f9b5439` | `Row` | `Walks of length 2n on Z**2 returning to the origin` | `C(2n,n)**2: 1, 4, 36, 400 for n = 0..3` |
| | | | **Placement problems** | |
| 837 | `d8435191` | `Row` | `n-queens solutions` | `A000170: 1, 0, 0, 2, 10, 4, 40, 92, 352 for n = 1..9` |
| 838 | `13da64eb` | `Row` | `n-queens solutions up to symmetry` | `A002562: 1, 0, 0, 1, 2, 1, 6, 12 for n = 1..8` |
| 839 | `28d953d6` | `Row` | `Placements of 2 non-attacking kings on an n x n board` | `C(n**2,2) - (2*n*(n-1) + 2*(n-1)**2) (pairs not at king distance 1): 0, 16, 78, 228, 520, 1020, 1806 for n = 2..8` |


#### P13.C02 Recreational and Algorithmic Enumeration  (leaves 840..854, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 840 | `2549cf05` | `Rule` | `Josephus Problem` | `n people in a circle, every second one eliminated: survivor J(n) = 2*(n - 2**floor(log2 n)) + 1; J(2n) = 2*J(n) - 1, J(2n+1) = 2*J(n) + 1 (left rotation of the binary expansion); J(41) = 19 for k = 2` |
| 841 | `db931e76` | `Rule` | `Josephus for General Step k` | `J_k(n) = (J_k(n-1) + k) mod n with J_k(1) = 0 (0-indexed), computed in O(n) time or O(k*log n) by skipping blocks; k = 3, n = 41 gives survivor position 31` |
| 842 | `f8436152` | `Rule` | `Tower of Hanoi` | `the minimum number of moves for n discs is 2**n - 1; the optimal solution is unique; the Frame-Stewart conjecture for four pegs (proved optimal for 4 pegs by Bousch 2014) gives 1, 3, 5, 9, 13, 17, 25, 33 for n = 1..8` |
| 843 | `0f0dfa3e` | `Rule` | `Frobenius Coin Problem` | `for coprime a, b the largest integer not representable as x*a + y*b with x, y >= 0 is a*b - a - b; the number of non-representable integers is (a-1)*(b-1)/2; Chicken McNugget numbers 6, 9, 20 give largest non-representable 43` |
| 844 | `fed3672c` | `Rule` | `Gray Codes` | `the binary reflected Gray code g(i) = i xor (i >> 1) lists all n-bit words with consecutive words (cyclically) differing in one bit: a Hamiltonian cycle of the n-cube; the number of such cyclic Gray codes up to symmetry for n = 1..5: 1, 1, 1, 9, 237675 (n = 4: 9)` |
| 845 | `14e41797` | `Rule` | `Birthday Problem: probability that among n people with d equally likely birthdays two coincide` | `1 - prod_(i=0..n-1) (1 - i/d); smallest n with probability >= 1/2 for d = 365 is 23 (0.5073); approximation 1 - exp(-n*(n-1)/(2d))` |
| 846 | `81a18c4a` | `Rule` | `Coupon Collector: expected number of draws to collect all n coupons` | `n*H_n; for n = 10: 29.2897; the number is concentrated: Pr(T > n*ln n + c*n) ~ 1 - exp(-e**(-c))` |
| 847 | `a6b9c65f` | `Rule` | `n-Queens Counts` | `number of ways to place n non-attacking queens on an n x n board: 1, 0, 0, 2, 10, 4, 40, 92, 352, 724, 2680, 14200, 73712, 365596, 2279184 for n = 1..15; no closed form, growth about (0.143*n)**n` |
| 848 | `a5741f88` | `Rule` | `Magic Squares` | `number of normal magic squares (rows, columns, both diagonals sum to n*(n**2+1)/2) of order 3 is 8 (one up to symmetry), order 4 is 7040 (880 up to symmetry), order 5 is 275305224 (up to symmetry); the number of semimagic squares of order 3 is 72` |
| 849 | `661c8b4c` | `Rule` | `Frobenius-Type Count of Partitions into Two Parts (Sylvester)` | `the number of nonnegative integer solutions of a*x + b*y = n for coprime a, b is floor(n/(a*b)) or floor(n/(a*b)) + 1` |
| 850 | `6d9fc136` | `Rule` | `Fifteen Puzzle` | `exactly half of the 16! arrangements (10461394944000 = 16!/2) of the 15 puzzle are reachable, those with the correct permutation parity combined with the blank position parity` |
| 851 | `06871e8e` | `Rule` | `Rubik Cube Group Order` | `\|G\| = 8!*3**7*12!*2**11/2 = 43252003274489856000 (permutations and orientations of 8 corners and 12 edges modulo the three constraints: permutation parity, corner twist sum, edge flip sum)` |
| 852 | `795909e9` | `Rule` | `Closed Knight Tours on the Chessboard` | `the 8 x 8 board has 26534728821064 directed closed knight tours (13267364410532 undirected), found by exhaustive search (Loebbing-Wegener 1996, McKay 1997 for the count 13267364410532); boards smaller than 6 x 6 have none` |
| 853 | `6f615b41` | `Rule` | `Langford Pairings` | `arrangements of 1,1,2,2,...,n,n with exactly k numbers between the two copies of k exist iff n = 0 or 3 mod 4; counts L(n) of solutions up to reversal: 0, 0, 1, 1, 0, 0, 26, 150, 0 for n = 1..9` |
| 854 | `eaa7ae61` | `Rule` | `Sudoku Counting` | `the number of completed 9 x 9 Sudoku grids is 6670903752021072936960 (about 6.67e21), 5472730538 essentially different ones under symmetries (Felgenhauer-Jarvis, Russell-Jarvis)` |


#### P13.C03 Exact Values of Counting Sequences Beyond the First Terms  (leaves 855..1143, 289 leaves)

| ord | key | kind | expression | exact value |
|---:|:---|:---|:---|:---|
| | | | **Bell numbers B_n** | |
| 855 | `284bb63f` | `Row` | `B_21` | `474869816156751` |
| 856 | `294bb7d2` | `Row` | `B_22` | `4506715738447323` |
| 857 | `2a4bb965` | `Row` | `B_23` | `44152005855084346` |
| 858 | `234bae60` | `Row` | `B_24` | `445958869294805289` |
| 859 | `244baff3` | `Row` | `B_25` | `4638590332229999353` |
| 860 | `254bb186` | `Row` | `B_26` | `49631246523618756274` |
| 861 | `264bb319` | `Row` | `B_27` | `545717047936059989389` |
| 862 | `2f4bc144` | `Row` | `B_28` | `6160539404599934652455` |
| 863 | `304bc2d7` | `Row` | `B_29` | `71339801938860275191172` |
| 864 | `2d4dfcb5` | `Row` | `B_30` | `846749014511809332450147` |
| 865 | `2c4dfb22` | `Row` | `B_31` | `10293358946226376485095653` |
| 866 | `2b4df98f` | `Row` | `B_32` | `128064670049908713818925644` |
| 867 | `2a4df7fc` | `Row` | `B_33` | `1629595892846007606764728147` |
| 868 | `294df669` | `Row` | `B_34` | `21195039388640360462388656799` |
| 869 | `284df4d6` | `Row` | `B_35` | `281600203019560266563340426570` |
| 870 | `274df343` | `Row` | `B_36` | `3819714729894818339975525681317` |
| 871 | `264df1b0` | `Row` | `B_37` | `52868366208550447901945575624941` |
| 872 | `354e094d` | `Row` | `B_38` | `746289892095625330523099540639146` |
| 873 | `344e07ba` | `Row` | `B_39` | `10738823330774692832768857986425209` |
| 874 | `bb468d7a` | `Row` | `B_40` | `157450588391204931289324344702531067` |
| 875 | `bc468f0d` | `Row` | `B_41` | `2351152507740617628200694077243788988` |
| 876 | `b9468a54` | `Row` | `B_42` | `35742549198872617291353508656626642567` |
| 877 | `ba468be7` | `Row` | `B_43` | `552950118797165484321714693280737767385` |
| 878 | `b746872e` | `Row` | `B_44` | `8701963427387055089023600531855797148876` |
| 879 | `b84688c1` | `Row` | `B_45` | `139258505266263669602347053993654079693415` |
| 880 | `b5468408` | `Row` | `B_46` | `2265418219334494002928484444705392276158355` |
| 881 | `b646859b` | `Row` | `B_47` | `37450059502461511196505342096431510120174682` |
| 882 | `b34680e2` | `Row` | `B_48` | `628919796303118415420210454071849537746015761` |
| 883 | `b4468275` | `Row` | `B_49` | `10726137154573358400342215518590002633917247281` |
| 884 | `21496ca3` | `Row` | `B_50` | `185724268771078270438257767181908917499221852770` |
| 885 | `20496b10` | `Row` | `B_51` | `3263983870004111524856951830191582524419255819477` |
| 886 | `23496fc9` | `Row` | `B_52` | `58205338024195872785464627063218599149503972126463` |
| 887 | `22496e36` | `Row` | `B_53` | `1052928518014714166107781298021583534928402714242132` |
| 888 | `254972ef` | `Row` | `B_54` | `19317287589145618265728950069285503257349832850302011` |
| 889 | `2449715c` | `Row` | `B_55` | `359334085968622831041960188598043661065388726959079837` |
| 890 | `27497615` | `Row` | `B_56` | `6775685320645824322581483068371419745979053216268760300` |
| 891 | `26497482` | `Row` | `B_57` | `129482661947506964462616580633806000917491602609372517195` |
| 892 | `2949793b` | `Row` | `B_58` | `2507136358984296114560786627437574942253015623445622326263` |
| 893 | `284977a8` | `Row` | `B_59` | `49176743336309621659000944152624896853591018248919168867818` |
| 894 | `af41fd68` | `Row` | `B_60` | `976939307467007552986994066961675455550246347757474482558637` |
| | | | **Catalan numbers C_n** | |
| 895 | `7aa6796b` | `Row` | `C_26` | `18367353072152` |
| 896 | `79a677d8` | `Row` | `C_27` | `69533550916004` |
| 897 | `78a67645` | `Row` | `C_28` | `263747951750360` |
| 898 | `77a674b2` | `Row` | `C_29` | `1002242216651368` |
| 899 | `7aa43ad4` | `Row` | `C_30` | `3814986502092304` |
| 900 | `7ba43c67` | `Row` | `C_31` | `14544636039226909` |
| 901 | `7ca43dfa` | `Row` | `C_32` | `55534064877048198` |
| 902 | `7da43f8d` | `Row` | `C_33` | `212336130412243110` |
| 903 | `76a43488` | `Row` | `C_34` | `812944042149730764` |
| 904 | `77a4361b` | `Row` | `C_35` | `3116285494907301262` |
| 905 | `78a437ae` | `Row` | `C_36` | `11959798385860453492` |
| 906 | `79a43941` | `Row` | `C_37` | `45950804324621742364` |
| 907 | `72a42e3c` | `Row` | `C_38` | `176733862787006701400` |
| 908 | `73a42fcf` | `Row` | `C_39` | `680425371729975800390` |
| 909 | `74a1f2cb` | `Row` | `C_40` | `2622127042276492108820` |
| 910 | `73a1f138` | `Row` | `C_41` | `10113918591637898134020` |
| 911 | `76a1f5f1` | `Row` | `C_42` | `39044429911904443959240` |
| 912 | `75a1f45e` | `Row` | `C_43` | `150853479205085351660700` |
| 913 | `78a1f917` | `Row` | `C_44` | `583300119592996693088040` |
| 914 | `77a1f784` | `Row` | `C_45` | `2257117854077248073253720` |
| 915 | `7aa1fc3d` | `Row` | `C_46` | `8740328711533173390046320` |
| 916 | `79a1faaa` | `Row` | `C_47` | `33868773757191046886429490` |
| 917 | `6ca1e633` | `Row` | `C_48` | `131327898242169365477991900` |
| 918 | `6ba1e4a0` | `Row` | `C_49` | `509552245179617138054608572` |
| 919 | `6e9faac2` | `Row` | `C_50` | `1978261657756160653623774456` |
| 920 | `6f9fac55` | `Row` | `C_51` | `7684785670514316385230816156` |
| 921 | `6c9fa79c` | `Row` | `C_52` | `29869166945772625950142417512` |
| 922 | `6d9fa92f` | `Row` | `C_53` | `116157871455782434250553845880` |
| 923 | `6a9fa476` | `Row` | `C_54` | `451959718027953471447609509424` |
| 924 | `6b9fa609` | `Row` | `C_55` | `1759414616608818870992479875972` |
| 925 | `689fa150` | `Row` | `C_56` | `6852456927844873497549658464312` |
| 926 | `699fa2e3` | `Row` | `C_57` | `26700952856774851904245220912664` |
| 927 | `769fb75a` | `Row` | `C_58` | `104088460289122304033498318812080` |
| 928 | `779fb8ed` | `Row` | `C_59` | `405944995127576985730643443367112` |
| 929 | `e89c9939` | `Row` | `C_60` | `1583850964596120042686772779038896` |
| | | | **Derangement numbers D(n)** | |
| 930 | `cfc9edf0` | `Row` | `D(13)` | `2290792932` |
| 931 | `37ccd03f` | `Row` | `D(14)` | `32071101049` |
| 932 | `5bcf4782` | `Row` | `D(15)` | `481066515734` |
| 933 | `53d17981` | `Row` | `D(16)` | `7697064251745` |
| 934 | `b7d45584` | `Row` | `D(17)` | `130850092279664` |
| 935 | `cfd6b9e3` | `Row` | `D(18)` | `2355301661033953` |
| 936 | `b3d8cc66` | `Row` | `D(19)` | `44750731559645106` |
| 937 | `1ac64a76` | `Row` | `D(20)` | `895014631192902121` |
| 938 | `f6c3d333` | `Row` | `D(21)` | `18795307255050944540` |
| 939 | `76cb5878` | `Row` | `D(22)` | `413496759611120779881` |
| 940 | `02c86345` | `Row` | `D(23)` | `9510425471055777937262` |
| 941 | `82cfe88a` | `Row` | `D(24)` | `228250211305338670494289` |
| 942 | `9ecdd607` | `Row` | `D(25)` | `5706255282633466762357224` |
| 943 | `fed528ec` | `Row` | `D(26)` | `148362637348470135821287825` |
| 944 | `9ad24ce9` | `Row` | `D(27)` | `4005791208408693667174771274` |
| 945 | `fab2905e` | `Row` | `D(28)` | `112162153835443422680893595673` |
| 946 | `96afb45b` | `Row` | `D(29)` | `3252702461227859257745914274516` |
| 947 | `ae2f00a1` | `Row` | `D(30)` | `97581073836835777732377428235481` |
| 948 | `92311324` | `Row` | `D(31)` | `3025013288941909109703700275299910` |
| 949 | `12298ddf` | `Row` | `D(32)` | `96800425246141091510518408809597121` |
| 950 | `362c0522` | `Row` | `D(33)` | `3194414033122656019847107490716704992` |
| 951 | `162516fd` | `Row` | `D(34)` | `108610077126170304674801654684367969729` |
| 952 | `2a277510` | `Row` | `D(35)` | `3801352699415960663618057913952878940514` |
| 953 | `8a1fbd6b` | `Row` | `D(36)` | `136848697178974583890250084902303641858505` |
| 954 | `ae2234ae` | `Row` | `D(37)` | `5063401795622059603939253141385234748764684` |
| 955 | `8e4255f9` | `Row` | `D(38)` | `192409268233638264949691619372638920453057993` |
| 956 | `b244cd3c` | `Row` | `D(39)` | `7503961461111892333037973155532917897669261726` |
| 957 | `d931e68c` | `Row` | `D(40)` | `300158458444475693321518926221316715906770469041` |
| | | | **Factorials n!** | |
| 958 | `883ac454` | `Row` | `13!` | `6227020800` |
| 959 | `80296e9b` | `Row` | `14!` | `87178291200` |
| 960 | `e42c4a9e` | `Row` | `15!` | `1307674368000` |
| 961 | `0c2ec82d` | `Row` | `16!` | `20922789888000` |
| 962 | `f030dab0` | `Row` | `17!` | `355687428096000` |
| 963 | `e81f84f7` | `Row` | `18!` | `6402373705728000` |
| 964 | `0c21fc3a` | `Row` | `19!` | `121645100408832000` |
| 965 | `d2e76efa` | `Row` | `20!` | `2432902008176640000` |
| 966 | `aee4f7b7` | `Row` | `21!` | `51090942171709440000` |
| 967 | `1eec63cc` | `Row` | `22!` | `1124000727777607680000` |
| 968 | `3aea5149` | `Row` | `23!` | `25852016738884976640000` |
| 969 | `3add8556` | `Row` | `24!` | `620448401733239439360000` |
| 970 | `16db0e13` | `Row` | `25!` | `15511210043330985984000000` |
| 971 | `c6e2dee8` | `Row` | `26!` | `403291461126605635584000000` |
| 972 | `a2e067a5` | `Row` | `27!` | `10888869450418352160768000000` |
| 973 | `42fba702` | `Row` | `28!` | `304888344611713860501504000000` |
| 974 | `1ef92fbf` | `Row` | `29!` | `8841761993739701954543616000000` |
| 975 | `56500bf5` | `Row` | `30!` | `265252859812191058636308480000000` |
| 976 | `ba52e7f8` | `Row` | `31!` | `8222838654177922817725562880000000` |
| 977 | `4a4b7be3` | `Row` | `32!` | `263130836933693530167218012160000000` |
| 978 | `2e4d8e66` | `Row` | `33!` | `8683317618811886495518194401280000000` |
| 979 | `2e5a5a59` | `Row` | `34!` | `295232799039604140847618609643520000000` |
| 980 | `525cd19c` | `Row` | `35!` | `10333147966386144929666651337523200000000` |
| 981 | `e2556587` | `Row` | `36!` | `371993326789901217467999448150835200000000` |
| 982 | `c657780a` | `Row` | `37!` | `13763753091226345046315979581580902400000000` |
| 983 | `c66443fd` | `Row` | `38!` | `523022617466601111760007224100074291200000000` |
| 984 | `aa665680` | `Row` | `39!` | `20397882081197443358640281739902897356800000000` |
| 985 | `992fee18` | `Row` | `40!` | `815915283247897734345611269596115894272000000000` |
| | | | **Partition numbers p(n)** | |
| 986 | `419aec93` | `Row` | `p(61)` | `1121505` |
| 987 | `c1a271d8` | `Row` | `p(62)` | `1300156` |
| 988 | `cda04625` | `Row` | `p(63)` | `1505499` |
| 989 | `4da7cb6a` | `Row` | `p(64)` | `1741630` |
| 990 | `e9a4ef67` | `Row` | `p(65)` | `2012558` |
| 991 | `49ac424c` | `Row` | `p(66)` | `2323520` |
| 992 | `65aa2fc9` | `Row` | `p(67)` | `2679689` |
| 993 | `4589a9be` | `Row` | `p(68)` | `3087735` |
| 994 | `6187973b` | `Row` | `p(69)` | `3554345` |
| 995 | `f7c8e581` | `Row` | `p(70)` | `4087968` |
| 996 | `5bcbc184` | `Row` | `p(71)` | `4697205` |
| 997 | `dbc43c3f` | `Row` | `p(72)` | `5392783` |
| 998 | `ffc6b382` | `Row` | `p(73)` | `6185689` |
| 999 | `5fbefbdd` | `Row` | `p(74)` | `7089500` |
| 1000 | `73c159f0` | `Row` | `p(75)` | `8118264` |
| 1001 | `53ba6bcb` | `Row` | `p(76)` | `9289091` |
| 1002 | `77bce30e` | `Row` | `p(77)` | `10619863` |
| 1003 | `57dd0459` | `Row` | `p(78)` | `12132164` |
| 1004 | `7bdf7b9c` | `Row` | `p(79)` | `13848650` |
| 1005 | `2aa0e2b4` | `Row` | `p(80)` | `15796476` |
| 1006 | `069e6b71` | `Row` | `p(81)` | `18004327` |
| 1007 | `8e9b6ff2` | `Row` | `p(82)` | `20506255` |
| 1008 | `aa995d6f` | `Row` | `p(83)` | `23338469` |
| 1009 | `8296dfe0` | `Row` | `p(84)` | `26543660` |
| 1010 | `2e941d0d` | `Row` | `p(85)` | `30167357` |
| 1011 | `06919f7e` | `Row` | `p(86)` | `34262962` |
| 1012 | `228f8cfb` | `Row` | `p(87)` | `38887673` |
| 1013 | `0ab4380c` | `Row` | `p(88)` | `44108109` |
| 1014 | `26b22589` | `Row` | `p(89)` | `49995925` |
| 1015 | `9ccc31ff` | `Row` | `p(90)` | `56634173` |
| 1016 | `c0cea942` | `Row` | `p(91)` | `64112359` |
| 1017 | `b8d0db41` | `Row` | `p(92)` | `72533807` |
| 1018 | `1cd3b744` | `Row` | `p(93)` | `82010177` |
| 1019 | `14c2618b` | `Row` | `p(94)` | `92669720` |
| 1020 | `38c4d8ce` | `Row` | `p(95)` | `104651419` |
| 1021 | `20c6f19d` | `Row` | `p(96)` | `118114304` |
| 1022 | `34c94fb0` | `Row` | `p(97)` | `133230930` |
| 1023 | `9cdfb9b7` | `Row` | `p(98)` | `150198136` |
| 1024 | `c0e230fa` | `Row` | `p(99)` | `169229875` |
| 1025 | `8ff6b56f` | `Row` | `p(100)` | `190569292` |
| | | | **Motzkin numbers M_n** | |
| 1026 | `38e1d8ec` | `Row` | `M_21` | `142547559` |
| 1027 | `3be1dda5` | `Row` | `M_22` | `400763223` |
| 1028 | `3ae1dc12` | `Row` | `M_23` | `1129760415` |
| 1029 | `35e1d433` | `Row` | `M_24` | `3192727797` |
| 1030 | `34e1d2a0` | `Row` | `M_25` | `9043402501` |
| 1031 | `37e1d759` | `Row` | `M_26` | `25669818476` |
| 1032 | `36e1d5c6` | `Row` | `M_27` | `73007772802` |
| 1033 | `41e1e717` | `Row` | `M_28` | `208023278209` |
| 1034 | `40e1e584` | `Row` | `M_29` | `593742784829` |
| 1035 | `33df9276` | `Row` | `M_30` | `1697385471211` |
| 1036 | `34df9409` | `Row` | `M_31` | `4859761676391` |
| 1037 | `31df8f50` | `Row` | `M_32` | `13933569346707` |
| 1038 | `32df90e3` | `Row` | `M_33` | `40002464776083` |
| 1039 | `37df98c2` | `Row` | `M_34` | `114988706524270` |
| 1040 | `38df9a55` | `Row` | `M_35` | `330931069469828` |
| 1041 | `35df959c` | `Row` | `M_36` | `953467954114363` |
| 1042 | `36df972f` | `Row` | `M_37` | `2750016719520991` |
| 1043 | `3bdf9f0e` | `Row` | `M_38` | `7939655757745265` |
| 1044 | `3cdfa0a1` | `Row` | `M_39` | `22944749046030949` |
| 1045 | `35d2c9a9` | `Row` | `M_40` | `66368199913921497` |
| 1046 | `34d2c816` | `Row` | `M_41` | `192137918101841817` |
| 1047 | `33d2c683` | `Row` | `M_42` | `556704809728838604` |
| 1048 | `32d2c4f0` | `Row` | `M_43` | `1614282136160911722` |
| 1049 | `39d2cff5` | `Row` | `M_44` | `4684478925507420069` |
| 1050 | `38d2ce62` | `Row` | `M_45` | `13603677110519480289` |
| | | | **Large Schroeder numbers S_n** | |
| 1051 | `21ecee0e` | `Row` | `S_18` | `600318853926` |
| 1052 | `22ecefa1` | `Row` | `S_19` | `3236724317174` |
| 1053 | `b3ea024d` | `Row` | `S_20` | `17518619320890` |
| 1054 | `b2ea00ba` | `Row` | `S_21` | `95149655201962` |
| 1055 | `b1e9ff27` | `Row` | `S_22` | `518431875418926` |
| 1056 | `b0e9fd94` | `Row` | `S_23` | `2832923350929742` |
| 1057 | `afe9fc01` | `Row` | `S_24` | `15521467648875090` |
| 1058 | `aee9fa6e` | `Row` | `S_25` | `85249942588971314` |
| 1059 | `ade9f8db` | `Row` | `S_26` | `469286147871837366` |
| 1060 | `ace9f748` | `Row` | `S_27` | `2588758890960637798` |
| 1061 | `abe9f5b5` | `Row` | `S_28` | `14308406109097843626` |
| 1062 | `aae9f422` | `Row` | `S_29` | `79228031819993134650` |
| 1063 | `ade7ba44` | `Row` | `S_30` | `439442782615614361662` |
| 1064 | `aee7bbd7` | `Row` | `S_31` | `2441263009246175852478` |
| 1065 | `afe7bd6a` | `Row` | `S_32` | `13582285614213903189954` |
| 1066 | `b0e7befd` | `Row` | `S_33` | `75672545337796460900418` |
| 1067 | `a9e7b3f8` | `Row` | `S_34` | `422158527806921249683014` |
| 1068 | `aae7b58b` | `Row` | `S_35` | `2358045034996817096518614` |
| 1069 | `abe7b71e` | `Row` | `S_36` | `13186762229969911326195738` |
| 1070 | `ace7b8b1` | `Row` | `S_37` | `73825509266803210054176714` |
| 1071 | `a5e7adac` | `Row` | `S_38` | `413744003711584755242223438` |
| 1072 | `a6e7af3f` | `Row` | `S_39` | `2321083025362608992223726894` |
| 1073 | `a7e5723b` | `Row` | `S_40` | `13033522069997514889215092274` |
| | | | **Central Delannoy numbers D_n** | |
| 1074 | `cdbcf78f` | `Row` | `Delannoy D_16` | `252055236609` |
| 1075 | `ccbcf5fc` | `Row` | `Delannoy D_17` | `1425834724419` |
| 1076 | `d3bd0101` | `Row` | `Delannoy D_18` | `8079317057869` |
| 1077 | `d2bcff6e` | `Row` | `Delannoy D_19` | `45849429914943` |
| 1078 | `d1bf3c72` | `Row` | `Delannoy D_20` | `260543813797441` |
| 1079 | `d2bf3e05` | `Row` | `Delannoy D_21` | `1482376214227923` |
| 1080 | `cfbf394c` | `Row` | `Delannoy D_22` | `8443414161166173` |
| 1081 | `d0bf3adf` | `Row` | `Delannoy D_23` | `48141245001931263` |
| 1082 | `cdbf3626` | `Row` | `Delannoy D_24` | `274738209148561921` |
| 1083 | `cebf37b9` | `Row` | `Delannoy D_25` | `1569245074591690083` |
| 1084 | `cbbf3300` | `Row` | `Delannoy D_26` | `8970232353223635949` |
| 1085 | `ccbf3493` | `Row` | `Delannoy D_27` | `51313576749006450879` |
| 1086 | `d9bf490a` | `Row` | `Delannoy D_28` | `293733710358893793729` |
| 1087 | `dabf4a9d` | `Row` | `Delannoy D_29` | `1682471873186160624243` |
| 1088 | `57c24dfb` | `Row` | `Delannoy D_30` | `9642641465118083682429` |
| | | | **Fubini (ordered Bell) numbers** | |
| 1089 | `943f8c7b` | `Row` | `Fubini a(14)` | `10641342970443` |
| 1090 | `78419efe` | `Row` | `Fubini a(15)` | `230283190977853` |
| 1091 | `a0441c8d` | `Row` | `Fubini a(16)` | `5315654681981355` |
| 1092 | `f446df60` | `Row` | `Fubini a(17)` | `130370767029135901` |
| 1093 | `1c5ce4a7` | `Row` | `Fubini a(18)` | `3385534663256845323` |
| 1094 | `805fc0aa` | `Row` | `Fubini a(19)` | `92801587319328411133` |
| 1095 | `660f40ba` | `Row` | `Fubini a(20)` | `2677687796244384203115` |
| 1096 | `420cc977` | `Row` | `Fubini a(21)` | `81124824998504073881821` |
| 1097 | `e214811c` | `Row` | `Fubini a(22)` | `2574844419803190384544203` |
| 1098 | `be1209d9` | `Row` | `Fubini a(23)` | `85438451336745709294580413` |
| 1099 | `be053de6` | `Row` | `Fubini a(24)` | `2958279121074145472650648875` |
| 1100 | `da032b63` | `Row` | `Fubini a(25)` | `106697365438475775825583498141` |
| 1101 | `5a0ab0a8` | `Row` | `Fubini a(26)` | `4002225759844168492486127539083` |
| 1102 | `e607bb75` | `Row` | `Fubini a(27)` | `155897763918621623249276226253693` |
| 1103 | `65fbb902` | `Row` | `Fubini a(28)` | `6297562064950066033518373935334635` |
| 1104 | `41f941bf` | `Row` | `Fubini a(29)` | `263478385263023690020893329044576861` |
| 1105 | `d977c485` | `Row` | `Fubini a(30)` | `11403568794011880483742464196184901963` |
| | | | **Euler zigzag numbers E_n (up/down)** | |
| 1106 | `d1b9ac0c` | `Row` | `E_10` | `50521` |
| 1107 | `d2b9ad9f` | `Row` | `E_11` | `353792` |
| 1108 | `d3b9af32` | `Row` | `E_12` | `2702765` |
| 1109 | `d4b9b0c5` | `Row` | `E_13` | `22368256` |
| 1110 | `cdb9a5c0` | `Row` | `E_14` | `199360981` |
| 1111 | `ceb9a753` | `Row` | `E_15` | `1903757312` |
| 1112 | `cfb9a8e6` | `Row` | `E_16` | `19391512145` |
| 1113 | `d0b9aa79` | `Row` | `E_17` | `209865342976` |
| 1114 | `d9b9b8a4` | `Row` | `E_18` | `2404879675441` |
| 1115 | `dab9ba37` | `Row` | `E_19` | `29088885112832` |
| 1116 | `63c14da7` | `Row` | `E_20` | `370371188237525` |
| 1117 | `62c14c14` | `Row` | `E_21` | `4951498053124096` |
| 1118 | `65c150cd` | `Row` | `E_22` | `69348874393137901` |
| 1119 | `64c14f3a` | `Row` | `E_23` | `1015423886506852352` |
| 1120 | `5fc1475b` | `Row` | `E_24` | `15514534163557086905` |
| 1121 | `5ec145c8` | `Row` | `E_25` | `246921480190207983616` |
| 1122 | `61c14a81` | `Row` | `E_26` | `4087072509293123892361` |
| 1123 | `60c148ee` | `Row` | `E_27` | `70251601603943959887872` |
| 1124 | `5bc1410f` | `Row` | `E_28` | `1252259641403629865468285` |
| 1125 | `5ac13f7c` | `Row` | `E_29` | `23119184187809597841473536` |
| 1126 | `5dbf059e` | `Row` | `E_30` | `441543893249023104553682821` |
| | | | **Central binomial coefficients C(2n,n)** | |
| 1127 | `a34df66c` | `Row` | `C(28,14)` | `40116600` |
| 1128 | `4c8e0888` | `Row` | `C(30,15)` | `155117520` |
| 1129 | `cf034e59` | `Row` | `C(32,16)` | `601080390` |
| 1130 | `d44e824a` | `Row` | `C(34,17)` | `2333606220` |
| 1131 | `9b33a147` | `Row` | `C(36,18)` | `9075135300` |
| 1132 | `0836026c` | `Row` | `C(38,19)` | `35345263800` |
| 1133 | `edd6484b` | `Row` | `C(40,20)` | `137846528820` |
| 1134 | `bce5edec` | `Row` | `C(42,21)` | `538257874440` |
| 1135 | `8ddc0c59` | `Row` | `C(44,22)` | `2104098963720` |
| 1136 | `d4922fa6` | `Row` | `C(46,23)` | `8233430727600` |
| 1137 | `cd6604c7` | `Row` | `C(48,24)` | `32247603683100` |
| 1138 | `a126db63` | `Row` | `C(50,25)` | `126410606437752` |
| 1139 | `697739ce` | `Row` | `C(52,26)` | `495918532948104` |
| 1140 | `8aa8b9a1` | `Row` | `C(54,27)` | `1946939425648112` |
| 1141 | `29c02bc0` | `Row` | `C(56,28)` | `7648690600760440` |
| 1142 | `f2fbae67` | `Row` | `C(58,29)` | `30067266499541040` |
| 1143 | `1179818a` | `Row` | `C(60,30)` | `118264581564861424` |


#### P13.C04 Further Triangles and Large Rows  (leaves 1144..1193, 50 leaves)

| ord | key | kind | expression | entries |
|---:|:---|:---|:---|:---|
| | | | **Narayana triangle N(n,k), rows 12 to 20** | |
| 1144 | `201de92d` | `Row` | `N(n,k), n = 12` | `1, 66, 1210, 9075, 32670, 60984, 60984, 32670, 9075, 1210, 66, 1` |
| 1145 | `1f1de79a` | `Row` | `N(n,k), n = 13` | `1, 78, 1716, 15730, 70785, 169884, 226512, 169884, 70785, 15730, 1716, 78, 1` |
| 1146 | `1a1ddfbb` | `Row` | `N(n,k), n = 14` | `1, 91, 2366, 26026, 143143, 429429, 736164, 736164, 429429, 143143, 26026, 2366, 91, 1` |
| 1147 | `191dde28` | `Row` | `N(n,k), n = 15` | `1, 105, 3185, 41405, 273273, 1002001, 2147145, 2760615, 2147145, 1002001, 273273, 41405, 3185, 105, 1` |
| 1148 | `1c1de2e1` | `Row` | `N(n,k), n = 16` | `1, 120, 4200, 63700, 496860, 2186184, 5725720, 9202050, 9202050, 5725720, 2186184, 496860, 63700, 4200, 120, 1` |
| 1149 | `1b1de14e` | `Row` | `N(n,k), n = 17` | `1, 136, 5440, 95200, 866320, 4504864, 14158144, 27810640, 34763300, 27810640, 14158144, 4504864, 866320, 95200, 5440, 136, 1` |
| 1150 | `161dd96f` | `Row` | `N(n,k), n = 18` | `1, 153, 6936, 138720, 1456560, 8836464, 32821152, 77364144, 118195220, 118195220, 77364144, 32821152, 8836464, 1456560, 138720, 6936, 153, 1` |
| 1151 | `151dd7dc` | `Row` | `N(n,k), n = 19` | `1, 171, 8721, 197676, 2372112, 16604784, 71954064, 200443464, 367479684, 449141836, 367479684, 200443464, 71954064, 16604784, 2372112, 197676, 8721, 171, 1` |
| 1152 | `8c16446c` | `Row` | `N(n,k), n = 20` | `1, 190, 10830, 276165, 3755844, 30046752, 150233760, 488259720, 1057896060, 1551580888, 1551580888, 1057896060, 488259720, 150233760, 30046752, 3755844, 276165, 10830, 190, 1` |
| | | | **Eulerian numbers A(n,k), rows 13 to 20** | |
| 1153 | `f5d526cf` | `Row` | `A(n,k), n = 13` | `1, 8178, 1479726, 45533450, 423281535, 1505621508, 2275172004, 1505621508, 423281535, 45533450, 1479726, 8178, 1` |
| 1154 | `f2d52216` | `Row` | `A(n,k), n = 14` | `1, 16369, 4537314, 198410786, 2571742175, 12843262863, 27971176092, 27971176092, 12843262863, 2571742175, 198410786, 4537314, 16369, 1` |
| 1155 | `f3d523a9` | `Row` | `A(n,k), n = 15` | `1, 32752, 13824739, 848090912, 15041229521, 102776998928, 311387598411, 447538817472, 311387598411, 102776998928, 15041229521, 848090912, 13824739, 32752, 1` |
| 1156 | `f0d51ef0` | `Row` | `A(n,k), n = 16` | `1, 65519, 41932745, 3572085255, 85383238549, 782115518299, 3207483178157, 6382798925475, 6382798925475, 3207483178157, 782115518299, 85383238549, 3572085255, 41932745, 65519, 1` |
| 1157 | `f1d52083` | `Row` | `A(n,k), n = 17` | `1, 131054, 126781020, 14875399450, 473353301060, 5717291972382, 31055652948388, 83137223185370, 114890380658550, 83137223185370, 31055652948388, 5717291972382, 473353301060, 14875399450, 126781020, 131054, 1` |
| 1158 | `fed534fa` | `Row` | `A(n,k), n = 18` | `1, 262125, 382439924, 61403313100, 2575022097600, 40457344748072, 285997074307300, 1006709967915228, 1865385657780650, 1865385657780650, 1006709967915228, 285997074307300, 40457344748072, 2575022097600, 61403313100, 382439924, 262125, 1` |
| 1159 | `ffd5368d` | `Row` | `A(n,k), n = 19` | `1, 524268, 1151775897, 251732291184, 13796160184500, 278794377854832, 2527925001876036, 11485644635009424, 27862280567093358, 37307713155613000, 27862280567093358, 11485644635009424, 2527925001876036, 278794377854832, 13796160184500, 251732291184, 1151775897, 524268, 1` |
| 1160 | `f0d2e059` | `Row` | `A(n,k), n = 20` | `1, 1048555, 3464764515, 1026509354985, 73008517581444, 1879708669896492, 21598596303099900, 124748182104463860, 388588260723953310, 679562217794156938, 679562217794156938, 388588260723953310, 124748182104463860, 21598596303099900, 1879708669896492, 73008517581444, 1026509354985, 3464764515, 1048555, 1` |
| | | | **Stirling numbers of the second kind S(n,k), rows 15 to 25 (k = 1..n)** | |
| 1161 | `7651ea1b` | `Row` | `S(n,k), n = 15` | `1, 16383, 2375101, 42355950, 210766920, 420693273, 408741333, 216627840, 67128490, 12662650, 1479478, 106470, 4550, 105, 1` |
| 1162 | `7751ebae` | `Row` | `S(n,k), n = 16` | `1, 32767, 7141686, 171798901, 1096190550, 2734926558, 3281882604, 2141764053, 820784250, 193754990, 28936908, 2757118, 165620, 6020, 120, 1` |
| 1163 | `7851ed41` | `Row` | `S(n,k), n = 17` | `1, 65535, 21457825, 694337290, 5652751651, 17505749898, 25708104786, 20415995028, 9528822303, 2758334150, 512060978, 62022324, 4910178, 249900, 7820, 136, 1` |
| 1164 | `7151e23c` | `Row` | `S(n,k), n = 18` | `1, 131071, 64439010, 2798806985, 28958095545, 110687251039, 197462483400, 189036065010, 106175395755, 37112163803, 8391004908, 1256328866, 125854638, 8408778, 367200, 9996, 153, 1` |
| 1165 | `7251e3cf` | `Row` | `S(n,k), n = 19` | `1, 262143, 193448101, 11259666950, 147589284710, 693081601779, 1492924634839, 1709751003480, 1144614626805, 477297033785, 129413217791, 23466951300, 2892439160, 243577530, 13916778, 527136, 12597, 171, 1` |
| 1166 | `eb595e0f` | `Row` | `S(n,k), n = 20` | `1, 524287, 580606446, 45232115901, 749206090500, 4306078895384, 11143554045652, 15170932662679, 12011282644725, 5917584964655, 1900842429486, 411016633391, 61068660380, 6302524580, 452329200, 22350954, 741285, 15675, 190, 1` |
| 1167 | `ea595c7c` | `Row` | `S(n,k), n = 21` | `1, 1048575, 1742343625, 181509070050, 3791262568401, 26585679462804, 82310957214948, 132511015347084, 123272476465204, 71187132291275, 26826851689001, 6833042030178, 1204909218331, 149304004500, 13087462580, 809944464, 34952799, 1023435, 19285, 210, 1` |
| 1168 | `ed596135` | `Row` | `S(n,k), n = 22` | `1, 2097151, 5228079450, 727778623825, 19137821912055, 163305339345225, 602762379967440, 1142399079991620, 1241963303533920, 835143799377954, 366282500870286, 108823356051137, 22496861868481, 3295165281331, 345615943200, 26046574004, 1404142047, 53374629, 1389850, 23485, 231, 1` |
| 1169 | `ec595fa2` | `Row` | `S(n,k), n = 23` | `1, 4194303, 15686335501, 2916342574750, 96416888184100, 998969857983405, 4382641999117305, 9741955019900400, 12320068811796900, 9593401297313460, 4864251308951100, 1672162773483930, 401282560341390, 68629175807115, 8479404429331, 762361127264, 49916988803, 2364885369, 79781779, 1859550, 28336, 253, 1` |
| 1170 | `e75957c3` | `Row` | `S(n,k), n = 24` | `1, 8388607, 47063200806, 11681056634501, 485000783495250, 6090236036084530, 31677463851804540, 82318282158320505, 120622574326072500, 108254081784931500, 63100165695775560, 24930204590758260, 6888836057922000, 1362091021641000, 195820242247080, 20677182465555, 1610949936915, 92484925445, 3880739170, 116972779, 2454606, 33902, 276, 1` |
| 1171 | `e6595630` | `Row` | `S(n,k), n = 25` | `1, 16777215, 141197991025, 46771289738810, 2436684974110751, 37026417000002430, 227832482998716310, 690223721118368580, 1167921451092973005, 1203163392175387500, 802355904438462660, 362262620784874680, 114485073343744260, 25958110360896000, 4299394655347200, 526655161695960, 48063331393110, 3275678594925, 166218969675, 6220194750, 168519505, 3200450, 40250, 300, 1` |
| | | | **Unsigned Stirling numbers of the first kind c(n,k), rows 13 to 20 (k = 1..n)** | |
| 1172 | `9371ff9d` | `Row` | `c(n,k), n = 13` | `479001600, 1486442880, 1931559552, 1414014888, 657206836, 206070150, 44990231, 6926634, 749463, 55770, 2717, 78, 1` |
| 1173 | `8c71f498` | `Row` | `c(n,k), n = 14` | `6227020800, 19802759040, 26596717056, 20313753096, 9957703756, 3336118786, 790943153, 135036473, 16669653, 1474473, 91091, 3731, 91, 1` |
| 1174 | `8d71f62b` | `Row` | `c(n,k), n = 15` | `87178291200, 283465647360, 392156797824, 310989260400, 159721605680, 56663366760, 14409322928, 2681453775, 368411615, 37312275, 2749747, 143325, 5005, 105, 1` |
| 1175 | `8e71f7be` | `Row` | `c(n,k), n = 16` | `1307674368000, 4339163001600, 6165817614720, 5056995703824, 2706813345600, 1009672107080, 272803210680, 54631129553, 8207628000, 928095740, 78558480, 4899622, 218400, 6580, 120, 1` |
| 1176 | `8f71f951` | `Row` | `c(n,k), n = 17` | `20922789888000, 70734282393600, 102992244837120, 87077748875904, 48366009233424, 18861567058880, 5374523477960, 1146901283528, 185953177553, 23057159840, 2185031420, 156952432, 8394022, 323680, 8500, 136, 1` |
| 1177 | `8871ee4c` | `Row` | `c(n,k), n = 18` | `355687428096000, 1223405590579200, 1821602444624640, 1583313975727488, 909299905844112, 369012649234384, 110228466184200, 24871845297936, 4308105301929, 577924894833, 60202693980, 4853222764, 299650806, 13896582, 468180, 10812, 153, 1` |
| 1178 | `8971efdf` | `Row` | `c(n,k), n = 19` | `6402373705728000, 22376988058521600, 34012249593822720, 30321254007719424, 17950712280921504, 7551527592063024, 2353125040549984, 557921681547048, 102417740732658, 14710753408923, 1661573386473, 147560703732, 10246937272, 549789282, 22323822, 662796, 13566, 171, 1` |
| 1179 | `02796a1f` | `Row` | `c(n,k), n = 20` | `121645100408832000, 431565146817638400, 668609730341153280, 610116075740491776, 371384787345228000, 161429736530118960, 52260903362512720, 12953636989943896, 2503858755467550, 381922055502195, 46280647751910, 4465226757381, 342252511900, 20692933630, 973941900, 34916946, 920550, 16815, 190, 1` |
| | | | **Lah numbers L(n,k), rows 11 to 18 (k = 1..n)** | |
| 1180 | `ac04e66a` | `Row` | `L(n,k), n = 11` | `39916800, 199584000, 299376000, 199584000, 69854400, 13970880, 1663200, 118800, 4950, 110, 1` |
| 1181 | `ab04e4d7` | `Row` | `L(n,k), n = 12` | `479001600, 2634508800, 4390848000, 3293136000, 1317254400, 307359360, 43908480, 3920400, 217800, 7260, 132, 1` |
| 1182 | `aa04e344` | `Row` | `L(n,k), n = 13` | `6227020800, 37362124800, 68497228800, 57081024000, 25686460800, 6849722880, 1141620480, 122316480, 8494200, 377520, 10296, 156, 1` |
| 1183 | `a904e1b1` | `Row` | `L(n,k), n = 14` | `87178291200, 566658892800, 1133317785600, 1038874636800, 519437318400, 155831195520, 29682132480, 3710266560, 309188880, 17177160, 624624, 14196, 182, 1` |
| 1184 | `a804e01e` | `Row` | `L(n,k), n = 15` | `1307674368000, 9153720576000, 19833061248000, 19833061248000, 10908183686400, 3636061228800, 779155977600, 111307996800, 10821610800, 721440720, 32792760, 993720, 19110, 210, 1` |
| 1185 | `a704de8b` | `Row` | `L(n,k), n = 16` | `20922789888000, 156920924160000, 366148823040000, 396661224960000, 237996734976000, 87265469491200, 20777492736000, 3339239904000, 371026656000, 28857628800, 1574052480, 59623200, 1528800, 25200, 240, 1` |
| 1186 | `a604dcf8` | `Row` | `L(n,k), n = 17` | `355687428096000, 2845499424768000, 7113748561920000, 8299373322240000, 5394592659456000, 2157837063782400, 565147802419200, 100919250432000, 12614906304000, 1121325004800, 71357045760, 3243502080, 103958400, 2284800, 32640, 272, 1` |
| 1187 | `a504db65` | `Row` | `L(n,k), n = 18` | `6402373705728000, 54420176498688000, 145120470663168000, 181400588328960000, 126980411830272000, 55024845126451200, 15721384321843200, 3088129063219200, 428906814336000, 42890681433600, 3119322286080, 165418606080, 6362254080, 174787200, 3329280, 41616, 306, 1` |
| | | | **Partitions into exactly k parts p(n,k), rows 17 to 22** | |
| 1188 | `78856e3c` | `Row` | `p(n,k), n = 17` | `1, 8, 24, 39, 47, 44, 38, 29, 22, 15, 11, 7, 5, 3, 2, 1, 1` |
| 1189 | `7f857941` | `Row` | `p(n,k), n = 18` | `1, 9, 27, 47, 57, 58, 49, 40, 30, 22, 15, 11, 7, 5, 3, 2, 1, 1` |
| 1190 | `7e8577ae` | `Row` | `p(n,k), n = 19` | `1, 9, 30, 54, 70, 71, 65, 52, 41, 30, 22, 15, 11, 7, 5, 3, 2, 1, 1` |
| 1191 | `7d87b4b2` | `Row` | `p(n,k), n = 20` | `1, 10, 33, 64, 84, 90, 82, 70, 54, 42, 30, 22, 15, 11, 7, 5, 3, 2, 1, 1` |
| 1192 | `7e87b645` | `Row` | `p(n,k), n = 21` | `1, 10, 37, 72, 101, 110, 105, 89, 73, 55, 42, 30, 22, 15, 11, 7, 5, 3, 2, 1, 1` |
| 1193 | `7b87b18c` | `Row` | `p(n,k), n = 22` | `1, 11, 40, 84, 119, 136, 131, 116, 94, 75, 56, 42, 30, 22, 15, 11, 7, 5, 3, 2, 1, 1` |


#### P13.C05 q-Binomial and Necklace Tables  (leaves 1194..1226, 33 leaves)

| ord | key | kind | expression | values |
|---:|:---|:---|:---|:---|
| | | | **Gaussian binomial coefficients [n choose k]_q: coefficient lists of q**0, q**1, ...** | |
| 1194 | `04d75a92` | `Row` | `[4 choose 2]_q` | `1, 1, 2, 1, 1` |
| 1195 | `81ac5989` | `Row` | `[5 choose 2]_q` | `1, 1, 2, 2, 2, 1, 1` |
| 1196 | `668c21fc` | `Row` | `[6 choose 2]_q` | `1, 1, 2, 2, 3, 2, 2, 1, 1` |
| 1197 | `8facd785` | `Row` | `[6 choose 3]_q` | `1, 1, 2, 3, 3, 3, 3, 2, 1, 1` |
| 1198 | `874903ab` | `Row` | `[7 choose 2]_q` | `1, 1, 2, 2, 3, 3, 3, 2, 2, 1, 1` |
| 1199 | `11adc6aa` | `Row` | `[7 choose 3]_q` | `1, 1, 2, 3, 4, 4, 5, 4, 4, 3, 2, 1, 1` |
| 1200 | `331ac946` | `Row` | `[8 choose 2]_q` | `1, 1, 2, 2, 3, 3, 4, 3, 3, 2, 2, 1, 1` |
| 1201 | `03a10967` | `Row` | `[8 choose 3]_q` | `1, 1, 2, 3, 4, 5, 6, 6, 6, 6, 5, 4, 3, 2, 1, 1` |
| 1202 | `23b5c4f0` | `Row` | `[8 choose 4]_q` | `1, 1, 2, 3, 5, 5, 7, 7, 8, 7, 7, 5, 5, 3, 2, 1, 1` |
| 1203 | `c886d3fd` | `Row` | `[9 choose 2]_q` | `1, 1, 2, 2, 3, 3, 4, 4, 4, 3, 3, 2, 2, 1, 1` |
| 1204 | `a142b6b4` | `Row` | `[9 choose 3]_q` | `1, 1, 2, 3, 4, 5, 7, 7, 8, 8, 8, 7, 7, 5, 4, 3, 2, 1, 1` |
| 1205 | `b1392763` | `Row` | `[9 choose 4]_q` | `1, 1, 2, 3, 5, 6, 8, 9, 11, 11, 12, 11, 11, 9, 8, 6, 5, 3, 2, 1, 1` |
| 1206 | `5691705f` | `Row` | `[10 choose 2]_q` | `1, 1, 2, 2, 3, 3, 4, 4, 5, 4, 4, 3, 3, 2, 2, 1, 1` |
| 1207 | `a60b629e` | `Row` | `[10 choose 3]_q` | `1, 1, 2, 3, 4, 5, 7, 8, 9, 10, 10, 10, 10, 9, 8, 7, 5, 4, 3, 2, 1, 1` |
| 1208 | `bcaeda11` | `Row` | `[10 choose 4]_q` | `1, 1, 2, 3, 5, 6, 9, 10, 13, 14, 16, 16, 18, 16, 16, 14, 13, 10, 9, 6, 5, 3, 2, 1, 1` |
| 1209 | `96088d88` | `Row` | `[10 choose 5]_q` | `1, 1, 2, 3, 5, 7, 9, 11, 14, 16, 18, 19, 20, 20, 19, 18, 16, 14, 11, 9, 7, 5, 3, 2, 1, 1` |
| | | | **Galois numbers G_n(q) = number of subspaces of F_q**n** | |
| 1210 | `dd889215` | `Row` | `q = 2, n = 0..7` | `1, 2, 5, 16, 67, 374, 2825, 29212` |
| 1211 | `ed43761c` | `Row` | `q = 3, n = 0..7` | `1, 2, 6, 28, 212, 2664, 56632, 2052656` |
| 1212 | `b97d742b` | `Row` | `q = 4, n = 0..7` | `1, 2, 7, 44, 529, 12278, 565723, 51409856` |
| 1213 | `ad477ca2` | `Row` | `q = 5, n = 0..7` | `1, 2, 8, 64, 1120, 42176, 3583232, 666124288` |
| | | | **Necklaces N(n,k) with k colours, n = 1..12** | |
| 1214 | `834a1f8a` | `Row` | `k = 2 colours` | `2, 3, 4, 6, 8, 14, 20, 36, 60, 108, 188, 352` |
| 1215 | `8fc93f5f` | `Row` | `k = 3 colours` | `3, 6, 11, 24, 51, 130, 315, 834, 2195, 5934, 16107, 44368` |
| 1216 | `8354c500` | `Row` | `k = 4 colours` | `4, 10, 24, 70, 208, 700, 2344, 8230, 29144, 104968, 381304, 1398500` |
| 1217 | `179274d5` | `Row` | `k = 5 colours` | `5, 15, 45, 165, 629, 2635, 11165, 48915, 217045, 976887, 4438925, 20346485` |
| 1218 | `7283c8b6` | `Row` | `k = 6 colours` | `6, 21, 76, 336, 1560, 7826, 39996, 210126, 1119796, 6047412, 32981556, 181402676` |
| | | | **Bracelets with k colours, n = 1..12** | |
| 1219 | `834a1f8a` | `Row` | `k = 2 colours` | `2, 3, 4, 6, 8, 13, 18, 30, 46, 78, 126, 224` |
| 1220 | `8fc93f5f` | `Row` | `k = 3 colours` | `3, 6, 10, 21, 39, 92, 198, 498, 1219, 3210, 8418, 22913` |
| 1221 | `8354c500` | `Row` | `k = 4 colours` | `4, 10, 20, 55, 136, 430, 1300, 4435, 15084, 53764, 192700, 704370` |
| 1222 | `179274d5` | `Row` | `k = 5 colours` | `5, 15, 35, 120, 377, 1505, 5895, 25395, 110085, 493131, 2227275, 10196680` |
| | | | **Lyndon words L(n,k), n = 1..12** | |
| 1223 | `bd9ddc6a` | `Row` | `k = 2 letters` | `2, 1, 2, 3, 6, 9, 18, 30, 56, 99, 186, 335` |
| 1224 | `3d772d67` | `Row` | `k = 3 letters` | `3, 3, 8, 18, 48, 116, 312, 810, 2184, 5880, 16104, 44220` |
| 1225 | `4c92bafc` | `Row` | `k = 4 letters` | `4, 6, 20, 60, 204, 670, 2340, 8160, 29120, 104754, 381300, 1397740` |
| 1226 | `984dbc89` | `Row` | `k = 5 letters` | `5, 10, 40, 150, 624, 2580, 11160, 48750, 217000, 976248, 4438920, 20343700` |


#### P13.C06 Symmetric Design Parameters  (leaves 1227..1231, 5 leaves)

| ord | key | kind | expression | parameters (v, k, lambda) with k <= v/2 |
|---:|:---|:---|:---|:---|
| | | | **Parameters passing divisibility and Bruck-Ryser-Chowla (necessary conditions only)** | |
| 1227 | `4e29da0c` | `Row` | `lambda = 1` | `(7,3,1); (13,4,1); (21,5,1); (31,6,1); (57,8,1)` |
| 1228 | `5129dec5` | `Row` | `lambda = 2` | `(11,5,2); (16,6,2); (37,9,2); (56,11,2)` |
| 1229 | `5029dd32` | `Row` | `lambda = 3` | `(15,7,3); (25,9,3); (31,10,3); (45,12,3)` |
| 1230 | `4b29d553` | `Row` | `lambda = 4` | `(19,9,4); (40,13,4); (61,16,4)` |
| | | | **Parameters satisfying k(k-1) = lambda(v-1) but excluded by Bruck-Ryser-Chowla (v <= 61)** | |
| 1231 | `108508c1` | `Row` | `excluded triples (v, k, lambda)` | `(22,7,2); (29,8,2); (34,12,4); (43,7,1); (43,15,5); (46,10,2); (52,18,6); (53,13,3); (58,19,6); (61,21,7)` |


#### P13.C07 Extended Triangles and Arrays  (leaves 1232..1295, 64 leaves)

| ord | key | kind | expression | entries |
|---:|:---|:---|:---|:---|
| | | | **Pascal triangle rows 17 to 30** | |
| 1232 | `fe9ab7e8` | `Row` | `n = 17` | `1, 17, 136, 680, 2380, 6188, 12376, 19448, 24310, 24310, 19448, 12376, 6188, 2380, 680, 136, 17, 1` |
| 1233 | `fd9ab655` | `Row` | `n = 18` | `1, 18, 153, 816, 3060, 8568, 18564, 31824, 43758, 48620, 43758, 31824, 18564, 8568, 3060, 816, 153, 18, 1` |
| 1234 | `fc9ab4c2` | `Row` | `n = 19` | `1, 19, 171, 969, 3876, 11628, 27132, 50388, 75582, 92378, 92378, 75582, 50388, 27132, 11628, 3876, 969, 171, 19, 1` |
| 1235 | `eb9cd896` | `Row` | `n = 20` | `1, 20, 190, 1140, 4845, 15504, 38760, 77520, 125970, 167960, 184756, 167960, 125970, 77520, 38760, 15504, 4845, 1140, 190, 20, 1` |
| 1236 | `ec9cda29` | `Row` | `n = 21` | `1, 21, 210, 1330, 5985, 20349, 54264, 116280, 203490, 293930, 352716, 352716, 293930, 203490, 116280, 54264, 20349, 5985, 1330, 210, 21, 1` |
| 1237 | `e99cd570` | `Row` | `n = 22` | `1, 22, 231, 1540, 7315, 26334, 74613, 170544, 319770, 497420, 646646, 705432, 646646, 497420, 319770, 170544, 74613, 26334, 7315, 1540, 231, 22, 1` |
| 1238 | `ea9cd703` | `Row` | `n = 23` | `1, 23, 253, 1771, 8855, 33649, 100947, 245157, 490314, 817190, 1144066, 1352078, 1352078, 1144066, 817190, 490314, 245157, 100947, 33649, 8855, 1771, 253, 23, 1` |
| 1239 | `ef9cdee2` | `Row` | `n = 24` | `1, 24, 276, 2024, 10626, 42504, 134596, 346104, 735471, 1307504, 1961256, 2496144, 2704156, 2496144, 1961256, 1307504, 735471, 346104, 134596, 42504, 10626, 2024, 276, 24, 1` |
| 1240 | `f09ce075` | `Row` | `n = 25` | `1, 25, 300, 2300, 12650, 53130, 177100, 480700, 1081575, 2042975, 3268760, 4457400, 5200300, 5200300, 4457400, 3268760, 2042975, 1081575, 480700, 177100, 53130, 12650, 2300, 300, 25, 1` |
| 1241 | `ed9cdbbc` | `Row` | `n = 26` | `1, 26, 325, 2600, 14950, 65780, 230230, 657800, 1562275, 3124550, 5311735, 7726160, 9657700, 10400600, 9657700, 7726160, 5311735, 3124550, 1562275, 657800, 230230, 65780, 14950, 2600, 325, 26, 1` |
| 1242 | `ee9cdd4f` | `Row` | `n = 27` | `1, 27, 351, 2925, 17550, 80730, 296010, 888030, 2220075, 4686825, 8436285, 13037895, 17383860, 20058300, 20058300, 17383860, 13037895, 8436285, 4686825, 2220075, 888030, 296010, 80730, 17550, 2925, 351, 27, 1` |
| 1243 | `f39ce52e` | `Row` | `n = 28` | `1, 28, 378, 3276, 20475, 98280, 376740, 1184040, 3108105, 6906900, 13123110, 21474180, 30421755, 37442160, 40116600, 37442160, 30421755, 21474180, 13123110, 6906900, 3108105, 1184040, 376740, 98280, 20475, 3276, 378, 28, 1` |
| 1244 | `f49ce6c1` | `Row` | `n = 29` | `1, 29, 406, 3654, 23751, 118755, 475020, 1560780, 4292145, 10015005, 20030010, 34597290, 51895935, 67863915, 77558760, 77558760, 67863915, 51895935, 34597290, 20030010, 10015005, 4292145, 1560780, 475020, 118755, 23751, 3654, 406, 29, 1` |
| 1245 | `f19f209f` | `Row` | `n = 30` | `1, 30, 435, 4060, 27405, 142506, 593775, 2035800, 5852925, 14307150, 30045015, 54627300, 86493225, 119759850, 145422675, 155117520, 145422675, 119759850, 86493225, 54627300, 30045015, 14307150, 5852925, 2035800, 593775, 142506, 27405, 4060, 435, 30, 1` |
| | | | **Catalan (ballot) triangle B(n,k), rows 11 to 18** | |
| 1246 | `055ae720` | `Row` | `B(n,k), n = 11` | `1, 11, 65, 273, 910, 2548, 6188, 13260, 25194, 41990, 58786, 58786` |
| 1247 | `085aebd9` | `Row` | `B(n,k), n = 12` | `1, 12, 77, 350, 1260, 3808, 9996, 23256, 48450, 90440, 149226, 208012, 208012` |
| 1248 | `075aea46` | `Row` | `B(n,k), n = 13` | `1, 13, 90, 440, 1700, 5508, 15504, 38760, 87210, 177650, 326876, 534888, 742900, 742900` |
| 1249 | `0a5aeeff` | `Row` | `B(n,k), n = 14` | `1, 14, 104, 544, 2244, 7752, 23256, 62016, 149226, 326876, 653752, 1188640, 1931540, 2674440, 2674440` |
| 1250 | `095aed6c` | `Row` | `B(n,k), n = 15` | `1, 15, 119, 663, 2907, 10659, 33915, 95931, 245157, 572033, 1225785, 2414425, 4345965, 7020405, 9694845, 9694845` |
| 1251 | `0c5af225` | `Row` | `B(n,k), n = 16` | `1, 16, 135, 798, 3705, 14364, 48279, 144210, 389367, 961400, 2187185, 4601610, 8947575, 15967980, 25662825, 35357670, 35357670` |
| 1252 | `0b5af092` | `Row` | `B(n,k), n = 17` | `1, 17, 152, 950, 4655, 19019, 67298, 211508, 600875, 1562275, 3749460, 8351070, 17298645, 33266625, 58929450, 94287120, 129644790, 129644790` |
| 1253 | `0e5af54b` | `Row` | `B(n,k), n = 18` | `1, 18, 170, 1120, 5775, 24794, 92092, 303600, 904475, 2466750, 6216210, 14567280, 31865925, 65132550, 124062000, 218349120, 347993910, 477638700, 477638700` |
| | | | **Motzkin triangle rows 10 to 16** | |
| 1254 | `47f1d1f5` | `Row` | `T(n,k), n = 10` | `2188, 3610, 3915, 3288, 2235, 1242, 560, 200, 54, 10, 1` |
| 1255 | `46f1d062` | `Row` | `T(n,k), n = 11` | `5798, 9713, 10813, 9438, 6765, 4037, 2002, 814, 264, 65, 11, 1` |
| 1256 | `45f1cecf` | `Row` | `T(n,k), n = 12` | `15511, 26324, 29964, 27016, 20240, 12804, 6853, 3080, 1143, 340, 77, 12, 1` |
| 1257 | `44f1cd3c` | `Row` | `T(n,k), n = 13` | `41835, 71799, 83304, 77220, 60060, 39897, 22737, 11076, 4563, 1560, 429, 90, 13, 1` |
| 1258 | `43f1cba9` | `Row` | `T(n,k), n = 14` | `113634, 196938, 232323, 220584, 177177, 122694, 73710, 38376, 17199, 6552, 2079, 532, 104, 14, 1` |
| 1259 | `42f1ca16` | `Row` | `T(n,k), n = 15` | `310572, 542895, 649845, 630084, 520455, 373581, 234780, 129285, 62127, 25830, 9163, 2715, 650, 119, 15, 1` |
| 1260 | `41f1c883` | `Row` | `T(n,k), n = 16` | `853467, 1503312, 1822824, 1800384, 1524120, 1128816, 737646, 426192, 217242, 97120, 37708, 12528, 3484, 784, 135, 16, 1` |
| | | | **Delannoy array D(m,n), n = 0..10, rows 9 to 14** | |
| 1261 | `5cd301c0` | `Row` | `D(m,n), m = 9` | `1, 19, 181, 1159, 5641, 22363, 75517, 224143, 598417, 1462563, 3317445` |
| 1262 | `203fadb8` | `Row` | `D(m,n), m = 10` | `1, 21, 221, 1561, 8361, 36365, 134245, 433905, 1256465, 3317445, 8097453` |
| 1263 | `213faf4b` | `Row` | `D(m,n), m = 11` | `1, 23, 265, 2047, 11969, 56695, 227305, 795455, 2485825, 7059735, 18474633` |
| 1264 | `223fb0de` | `Row` | `D(m,n), m = 12` | `1, 25, 313, 2625, 16641, 85305, 369305, 1392065, 4673345, 14218905, 39753273` |
| 1265 | `233fb271` | `Row` | `D(m,n), m = 13` | `1, 27, 365, 3303, 22569, 124515, 579125, 2340495, 8405905, 27298155, 81270333` |
| 1266 | `243fb404` | `Row` | `D(m,n), m = 14` | `1, 29, 421, 4089, 29961, 177045, 880685, 3800305, 14546705, 50250765, 158819253` |
| | | | **Trinomial triangle rows 9 to 14** | |
| 1267 | `61e705e7` | `Row` | `n = 9` | `1, 9, 45, 156, 414, 882, 1554, 2304, 2907, 3139, 2907, 2304, 1554, 882, 414, 156, 45, 9, 1` |
| 1268 | `059ac2ed` | `Row` | `n = 10` | `1, 10, 55, 210, 615, 1452, 2850, 4740, 6765, 8350, 8953, 8350, 6765, 4740, 2850, 1452, 615, 210, 55, 10, 1` |
| 1269 | `049ac15a` | `Row` | `n = 11` | `1, 11, 66, 275, 880, 2277, 4917, 9042, 14355, 19855, 24068, 25653, 24068, 19855, 14355, 9042, 4917, 2277, 880, 275, 66, 11, 1` |
| 1270 | `039abfc7` | `Row` | `n = 12` | `1, 12, 78, 352, 1221, 3432, 8074, 16236, 28314, 43252, 58278, 69576, 73789, 69576, 58278, 43252, 28314, 16236, 8074, 3432, 1221, 352, 78, 12, 1` |
| 1271 | `029abe34` | `Row` | `n = 13` | `1, 13, 91, 442, 1651, 5005, 12727, 27742, 52624, 87802, 129844, 171106, 201643, 212941, 201643, 171106, 129844, 87802, 52624, 27742, 12727, 5005, 1651, 442, 91, 13, 1` |
| 1272 | `019abca1` | `Row` | `n = 14` | `1, 14, 105, 546, 2184, 7098, 19383, 45474, 93093, 168168, 270270, 388752, 502593, 585690, 616227, 585690, 502593, 388752, 270270, 168168, 93093, 45474, 19383, 7098, 2184, 546, 105, 14, 1` |
| | | | **Mahonian triangle rows 9 to 12** | |
| 1273 | `61e705e7` | `Row` | `n = 9` | `1, 8, 35, 111, 285, 628, 1230, 2191, 3606, 5545, 8031, 11021, 14395, 17957, 21450, 24584, 27073, 28675, 29228, 28675, 27073, 24584, 21450, 17957, 14395, 11021, 8031, 5545, 3606, 2191, 1230, 628, 285, 111, 35, 8, 1` |
| 1274 | `059ac2ed` | `Row` | `n = 10` | `1, 9, 44, 155, 440, 1068, 2298, 4489, 8095, 13640, 21670, 32683, 47043, 64889, 86054, 110010, 135853, 162337, 187959, 211089, 230131, 243694, 250749, 250749, 243694, 230131, 211089, 187959, 162337, 135853, 110010, 86054, 64889, 47043, 32683, 21670, 13640, 8095, 4489, 2298, 1068, 440, 155, 44, 9, 1` |
| 1275 | `049ac15a` | `Row` | `n = 11` | `1, 10, 54, 209, 649, 1717, 4015, 8504, 16599, 30239, 51909, 84591, 131625, 196470, 282369, 391939, 526724, 686763, 870233, 1073227, 1289718, 1511742, 1729808, 1933514, 2112319, 2256396, 2357475, 2409581, 2409581, 2357475, 2256396, 2112319, 1933514, 1729808, 1511742, 1289718, 1073227, 870233, 686763, 526724, 391939, 282369, 196470, 131625, 84591, 51909, 30239, 16599, 8504, 4015, 1717, 649, 209, 54, 10, 1` |
| 1276 | `039abfc7` | `Row` | `n = 12` | `1, 11, 65, 274, 923, 2640, 6655, 15159, 31758, 61997, 113906, 198497, 330121, 526581, 808896, 1200626, 1726701, 2411747, 3277965, 4342688, 5615807, 7097310, 8775209, 10624132, 12604826, 14664752, 16739858, 18757500, 20640357, 22311069, 23697232, 24736324, 25380120, 25598186, 25380120, 24736324, 23697232, 22311069, 20640357, 18757500, 16739858, 14664752, 12604826, 10624132, 8775209, 7097310, 5615807, 4342688, 3277965, 2411747, 1726701, 1200626, 808896, 526581, 330121, 198497, 113906, 61997, 31758, 15159, 6655, 2640, 923, 274, 65, 11, 1` |
| | | | **Second-order Eulerian numbers rows 8 to 11** | |
| 1277 | `60e70454` | `Row` | `n = 8` | `1, 494, 19950, 195800, 644020, 785304, 341136, 40320` |
| 1278 | `61e705e7` | `Row` | `n = 9` | `1, 1004, 67260, 1062500, 5765500, 12440064, 11026296, 3733920, 362880` |
| 1279 | `059ac2ed` | `Row` | `n = 10` | `1, 2026, 218848, 5326160, 44765000, 155357384, 238904904, 162186912, 44339040, 3628800` |
| 1280 | `049ac15a` | `Row` | `n = 11` | `1, 4072, 695038, 25243904, 314369720, 1648384304, 4002695088, 4642163952, 2507481216, 568356480, 39916800` |
| | | | **Partitions of n into at most k parts, n = 0..24** | |
| 1281 | `a3c77dc5` | `Row` | `k = 2` | `1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13` |
| 1282 | `a2c77c32` | `Row` | `k = 3` | `1, 1, 2, 3, 4, 5, 7, 8, 10, 12, 14, 16, 19, 21, 24, 27, 30, 33, 37, 40, 44, 48, 52, 56, 61` |
| 1283 | `9dc77453` | `Row` | `k = 4` | `1, 1, 2, 3, 5, 6, 9, 11, 15, 18, 23, 27, 34, 39, 47, 54, 64, 72, 84, 94, 108, 120, 136, 150, 169` |
| 1284 | `9cc772c0` | `Row` | `k = 5` | `1, 1, 2, 3, 5, 7, 10, 13, 18, 23, 30, 37, 47, 57, 70, 84, 101, 119, 141, 164, 192, 221, 255, 291, 333` |
| 1285 | `9fc77779` | `Row` | `k = 6` | `1, 1, 2, 3, 5, 7, 11, 14, 20, 26, 35, 44, 58, 71, 90, 110, 136, 163, 199, 235, 282, 331, 391, 454, 532` |
| 1286 | `9ec775e6` | `Row` | `k = 7` | `1, 1, 2, 3, 5, 7, 11, 15, 21, 28, 38, 49, 65, 82, 105, 131, 164, 201, 248, 300, 364, 436, 522, 618, 733` |
| 1287 | `a9c78737` | `Row` | `k = 8` | `1, 1, 2, 3, 5, 7, 11, 15, 22, 29, 40, 52, 70, 89, 116, 146, 186, 230, 288, 352, 434, 525, 638, 764, 919` |
| | | | **Partitions of n into distinct parts of size at most k, n = 0..20** | |
| 1288 | `a2c77c32` | `Row` | `k = 3` | `1, 1, 1, 2, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0` |
| 1289 | `9dc77453` | `Row` | `k = 4` | `1, 1, 1, 2, 2, 2, 2, 2, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0` |
| 1290 | `9cc772c0` | `Row` | `k = 5` | `1, 1, 1, 2, 2, 3, 3, 3, 3, 3, 3, 2, 2, 1, 1, 1, 0, 0, 0, 0, 0` |
| 1291 | `9fc77779` | `Row` | `k = 6` | `1, 1, 1, 2, 2, 3, 4, 4, 4, 5, 5, 5, 5, 4, 4, 4, 3, 2, 2, 1, 1` |
| | | | **Compositions of n with parts in a set, n = 1..14** | |
| 1292 | `053bf5b8` | `Row` | `parts in {1,2,3}` | `1, 2, 4, 7, 13, 24, 44, 81, 149, 274, 504, 927, 1705, 3136` |
| 1293 | `0e214d71` | `Row` | `parts in {2,3}` | `0, 1, 1, 1, 2, 2, 3, 4, 5, 7, 9, 12, 16, 21` |
| 1294 | `beb5f02f` | `Row` | `parts in {1,3,5}` | `1, 1, 2, 3, 5, 8, 12, 19, 30, 47, 74, 116, 182, 286` |
| 1295 | `65eb6154` | `Row` | `parts in {2,4,6,8}` | `0, 1, 0, 2, 0, 4, 0, 8, 0, 15, 0, 29, 0, 56` |


#### P13.C08 Mappings, Functional Graphs and Idempotent Functions  (leaves 1296..1303, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1296 | `13c09bbb` | `Rule` | `Number of Mappings: functions [n]` | `[n]: n**n; those with no fixed point: (n-1)**n; permutations: n!; functions with image of size k: C(n,k)*k!*S(n,k)` |
| 1297 | `48bb4eb3` | `Rule` | `Idempotent Functions` | `functions f with f o f = f: sum_(k=0..n) C(n,k)*k**(n-k): 1, 1, 3, 10, 41, 196, 1057, 6322 for n = 0..7 (choose the image of size k, send the rest anywhere into it)` |
| 1298 | `071ecfad` | `Rule` | `Mappings by Number of Cyclic Points: the number of functions [n]` | `[n] with exactly k cyclic (recurrent) points is (n)_k*k*n**(n-k-1) for k < n (arrange the cyclic points in cycles, attach a rooted forest) and n! for k = n; checked for n <= 5` |
| 1299 | `18affdd6` | `Rule` | `Acyclic Mappings and Rooted Forests: the number of rooted forests on n labelled vertices is (n+1)**(n-1); equivalently maps [n]` | `{0,...,n} (parent pointers, 0 = virtual root) with no cycles` |
| 1300 | `238a5097` | `Rule` | `Connected Mappings` | `connected functional graphs on [n] number sum_(k=1..n) (n-1)!/(n-k)!*n**(n-k): 1, 3, 17, 142, 1569 for n = 1..5; the total n**n is the exponential-formula image of the connected count` |
| 1301 | `4a981cd8` | `Rule` | `Expected Parameters of Random Mappings` | `for a uniform random function on [n]: expected number of cyclic points ~ sqrt(pi*n/2), expected number of components ~ (1/2)*ln n, expected tail (rho) length ~ sqrt(pi*n/8), expected rho size ~ sqrt(pi*n/2) (Rho method analysis of Pollard); checked mean number of cyclic points for n = 5` |
| 1302 | `3440d7e5` | `Rule` | `Nilpotent and Epimorphic Functions: functions [n]` | `[n] with some iterate constant (single fixed point attractor) number n**(n-1) (rooted labelled trees, Cayley); surjective maps are permutations; bijective maps number n!` |
| 1303 | `7ebb5e3a` | `Rule` | `Involutions as Mappings` | `functions with f o f = identity: I_n (involutions): 1, 2, 4, 10, 26, 76 for n = 1..6` |


#### P13.C09 Cycle-Restricted Permutations and Word Tables  (leaves 1304..1329, 26 leaves)

| ord | key | kind | expression | values for n = 0, 1, 2, ... |
|---:|:---|:---|:---|:---|
| | | | **Permutations whose cycle lengths lie in a set (n = 0..8)** | |
| 1304 | `a7fe3287` | `Row` | `cycles of length 1 or 2` | `1, 1, 2, 4, 10, 26, 76, 232, 764` |
| 1305 | `43788362` | `Row` | `cycles of length 1, 2 or 3` | `1, 1, 2, 6, 18, 66, 276, 1212, 5916` |
| 1306 | `62db885f` | `Row` | `cycles of length at most 4` | `1, 1, 2, 6, 24, 96, 456, 2472, 14736` |
| 1307 | `31e9e25f` | `Row` | `cycles of length at least 2 and at most 3` | `1, 0, 1, 2, 3, 20, 55, 210, 1225` |
| 1308 | `6ff43e7c` | `Row` | `cycles of odd length` | `1, 1, 1, 3, 9, 45, 225, 1575, 11025` |
| 1309 | `790575ab` | `Row` | `cycles of even length` | `1, 0, 1, 0, 9, 0, 225, 0, 11025` |
| 1310 | `a6fe30f4` | `Row` | `cycles of length 1 or 3` | `1, 1, 1, 3, 9, 21, 81, 351, 1233` |
| 1311 | `eaeb10e4` | `Row` | `cycles of length 3 or more` | `1, 0, 0, 2, 6, 24, 160, 1140, 8988` |
| | | | **Permutations of order dividing d (p**d = identity), n = 0..8** | |
| 1312 | `21e45868` | `Row` | `d = 2` | `1, 1, 2, 4, 10, 26, 76, 232, 764` |
| 1313 | `22e459fb` | `Row` | `d = 3` | `1, 1, 1, 3, 9, 21, 81, 351, 1233` |
| 1314 | `27e461da` | `Row` | `d = 4` | `1, 1, 2, 4, 16, 56, 256, 1072, 6224` |
| 1315 | `28e4636d` | `Row` | `d = 5` | `1, 1, 1, 1, 1, 25, 145, 505, 1345` |
| 1316 | `25e45eb4` | `Row` | `d = 6` | `1, 1, 2, 6, 18, 66, 396, 2052, 12636` |
| 1317 | `267e84e9` | `Row` | `d = 12` | `1, 1, 2, 6, 24, 96, 576, 3312, 21456` |
| | | | **Words of length n over k letters using exactly j distinct letters: C(k,j)*j!*S(n,j)** | |
| 1318 | `0e43277a` | `Row` | `k = 3, n = 5, j = 0..3` | `0, 3, 90, 150` |
| 1319 | `8c730389` | `Row` | `k = 3, n = 6, j = 0..3` | `0, 3, 186, 540` |
| 1320 | `1ed75548` | `Row` | `k = 4, n = 5, j = 0..4` | `0, 4, 180, 600, 240` |
| 1321 | `b3be96b7` | `Row` | `k = 4, n = 6, j = 0..4` | `0, 4, 372, 2160, 1560` |
| 1322 | `87c100da` | `Row` | `k = 5, n = 5, j = 0..5` | `0, 5, 300, 1500, 1200, 120` |
| 1323 | `eac8f8e5` | `Row` | `k = 5, n = 6, j = 0..5` | `0, 5, 620, 5400, 7800, 1800` |
| | | | **Surjections from an m-set onto an n-set: n!*S(m,n), m = 0..9** | |
| 1324 | `59e6f94f` | `Row` | `n = 1` | `0, 1, 1, 1, 1, 1, 1, 1, 1, 1` |
| 1325 | `5ae6fae2` | `Row` | `n = 2` | `0, 0, 2, 6, 14, 30, 62, 126, 254, 510` |
| 1326 | `5be6fc75` | `Row` | `n = 3` | `0, 0, 0, 6, 36, 150, 540, 1806, 5796, 18150` |
| 1327 | `54e6f170` | `Row` | `n = 4` | `0, 0, 0, 0, 24, 240, 1560, 8400, 40824, 186480` |
| 1328 | `55e6f303` | `Row` | `n = 5` | `0, 0, 0, 0, 0, 120, 1800, 16800, 126000, 834120` |
| 1329 | `56e6f496` | `Row` | `n = 6` | `0, 0, 0, 0, 0, 0, 720, 15120, 191520, 1905120` |


### Part P14 — ADDITIONAL IDENTITIES, LEMMAS AND COUNTING PRINCIPLES  (leaves 1330..1353)


#### P14.C01 Additional Identities for Stirling, Eulerian, Catalan and Related Numbers  (leaves 1330..1343, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1330 | `111194ee` | `Rule` | `Alternating Sum of Stirling Numbers` | `sum_(k=0..n) (-1)**k*k!*S(n,k) = (-1)**n (equivalent to the surjection count at x = -1)` |
| 1331 | `d2ce96e9` | `Rule` | `Stirling Diagonal Polynomials` | `S(n,n-3) = C(n,4) + 10*C(n,5) + 15*C(n,6) and c(n,n-3) = C(n,2)*C(n,4): the near-diagonal entries are polynomials in n of degree 2*j for the j-th diagonal` |
| 1332 | `679109c2` | `Rule` | `First-Kind Stirling Convolution Recurrence` | `c(n+1,k+1) = sum_(j=k..n) (n!/j!)*c(j,k) (choose the cycle containing element n+1 to have n-j other elements)` |
| 1333 | `885db0c1` | `Rule` | `Parity of Stirling Numbers of the Second Kind` | `S(n,k) = C(n-1-floor(k/2), n-k) (mod 2) for 1 <= k <= n (Davis-Sun, Lengyel)` |
| 1334 | `6645d543` | `Rule` | `Spivey Bell Number Formula` | `B_(n+m) = sum_(k=0..n) sum_(j=0..m) j**(n-k)*S(m,j)*C(n,k)*B_k (generalises the recurrence B_(n+1) = sum C(n,k)*B_k)` |
| 1335 | `ec6e46d5` | `Rule` | `Fubini Numbers via Eulerian Numbers` | `the ordered Bell number a(n) = sum_(k=0..n-1) A(n,k)*2**k (n >= 1)` |
| 1336 | `38c10652` | `Rule` | `Touchard Identity for Catalan Numbers` | `C_(n+1) = sum_(k=0..floor(n/2)) C(n,2k)*2**(n-2k)*C_k` |
| 1337 | `87fa1c2d` | `Rule` | `Catalan as Normalised Sum of Squares` | `(n+1)*C_n = sum_(k=0..n) C(n,k)**2 (central binomial coefficient C(2n,n))` |
| 1338 | `c6e024f5` | `Rule` | `Schroeder-Catalan Identity` | `S_n = sum_(k=0..n) C(n+k,2k)*C_k (large Schroeder numbers from Catalan numbers)` |
| 1339 | `1da618a4` | `Rule` | `Abel Binomial Identity` | `sum_(k=0..n) C(n,k)*x*(x+k)**(k-1)*(y+n-k)**(n-k) = (x+y+n)**n (x != 0); with y = 0 gives Cayley-type counts` |
| 1340 | `cca69f35` | `Rule` | `Hagen-Rothe Identity` | `sum_(k=0..n) x/(x+k*z)*C(x+k*z,k)*C(y-k*z,n-k) = C(x+y,n) (generalised Vandermonde, x + k*z != 0, binomials of arbitrary upper index)` |
| 1341 | `b2a18b00` | `Rule` | `Partition Number Upper Bound` | `p(n) < pi/sqrt(6*n)*exp(pi*sqrt(2*n/3)) for all n >= 1 (Apostol), and p(n) < exp(pi*sqrt(2*n/3)) (Erdos)` |
| 1342 | `da75d49d` | `Rule` | `Jacobi Triple Product at z = 1 (Gauss Theta Identity)` | `prod_(m>=1) (1 - q**(2m))*(1 + q**(2m-1))**2 = sum_(n in Z) q**(n*n) = 1 + 2*q + 2*q**4 + 2*q**9 + ... (identity of formal power series; Jacobi triple product prod (1-q**(2m))(1+q**(2m-1)*z)(1+q**(2m-1)/z) = sum q**(n*n)*z**n)` |
| 1343 | `005c0673` | `Rule` | `Sums of Two Squares via Theta Series` | `the number of integer solutions r_2(n) of x**2 + y**2 = n has generating function theta(q)**2 = 1 + 4*q + 4*q**2 + 4*q**4 + 8*q**5 + ...; r_2(n) = 4*(d_1(n) - d_3(n)) (Jacobi), the number of divisors congruent to 1 minus 3 mod 4` |


#### P14.C02 Lemmas and Principles - Reflection, Cycle Lemma, Lindstrom-Gessel-Viennot and BEST  (leaves 1344..1353, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1344 | `8f7a81d8` | `Rule` | `Reflection Principle` | `the number of +-1 paths of n steps from 0 to e < k that touch level k > 0 equals the number of paths from 0 to 2k - e (reflect after the first touching); ballot and Dyck counts follow` |
| 1345 | `b529ebbc` | `Rule` | `Cycle Lemma (Dvoretzky-Motzkin, Raney)` | `for any sequence of integers each at most 1 with sum 1 exactly one of its cyclic shifts has all partial sums positive; hence the number of lattice paths with steps in {+1,0,-1,-2,...} from 0 to -1 first reaching -1 at the end is (1/n) of the unrestricted count` |
| 1346 | `0505e3a3` | `Rule` | `Lindstrom-Gessel-Viennot Lemma: in an acyclic directed graph with sources A_1..A_k and sinks B_1..B_k the determinant of the path-count matrix M_ij = number of paths A_i` | `B_j equals the signed count of vertex-disjoint path systems; if only the identity pairing is possible it counts them; checked on a lattice (steps right/up): det = number of disjoint pairs` |
| 1347 | `e18ca734` | `Rule` | `BEST Theorem (de Bruijn, van Aardenne-Ehrenfest, Smith, Tutte)` | `for a connected Eulerian digraph G the number of Eulerian circuits is ec(G) = t_w(G)*prod_(v) (deg(v) - 1)! where t_w is the number of arborescences rooted at any vertex (matrix-tree determinant); for de Bruijn graphs on binary words of length 2, 3, 4 it gives 2, 16, 2048 circuits` |
| 1348 | `5c44e582` | `Rule` | `Exponential Formula` | `if a(n) counts labelled structures (a(0) = 1) and c(n) counts connected ones then sum a(n)*x**n/n! = exp(sum c(n)*x**n/n!), equivalently a(n) = sum_(k=1..n) C(n-1,k-1)*c(k)*a(n-k); graphs: a(n) = 2**C(n,2), c(n) = 1, 1, 4, 38, 728, 26704` |
| 1349 | `a7f4eaab` | `Rule` | `Euler Transform for Unlabelled Structures` | `if c(n) counts connected unlabelled structures then the number a(n) of all unlabelled structures (multisets of connected components) satisfies n*a(n) = sum_(k=1..n) (sum_(d divides k) d*c(d))*a(n-k); connected unlabelled graphs 1, 1, 2, 6, 21 give all graphs 1, 2, 4, 11, 34` |
| 1350 | `e15d1b11` | `Rule` | `Pascal Triangle Modulo a Prime` | `the number of entries of row n of Pascal's triangle not divisible by a prime p is prod_i (n_i + 1) over the base-p digits n_i of n; rows 0..p**k - 1 contain (p(p+1)/2)**k such entries; p = 2: 3**k (Sierpinski gasket)` |
| 1351 | `99b02fb4` | `Rule` | `Zeckendorf Theorem` | `every positive integer is uniquely a sum of non-consecutive Fibonacci numbers F_2, F_3, ... (F_2 = 1, F_3 = 2); the greedy algorithm finds it; the number of terms is at most about log_phi(n)/2` |
| 1352 | `2951c0ee` | `Rule` | `Catalan Numbers from the Cycle Lemma` | `C_n = C(2n+1,n)/(2n+1): of the 2n+1 cyclic shifts of a sequence of n up steps and n+1 down steps exactly one is a path staying nonnegative until its last step` |
| 1353 | `06dcaf13` | `Rule` | `Erdos-Ginzburg-Ziv Theorem` | `any 2n-1 integers contain n of them whose sum is divisible by n; sharp because n-1 zeros and n-1 ones contain no such n-subset (checked over all residue multisets for n = 2, 3, 4)` |


### Part P15 — COMBINATORICS ON WORDS, PATTERN-AVOIDING WORDS AND CLASSICAL COUNTING TABLES  (leaves 1354..1387)


#### P15.C01 Words Avoiding a Pattern and Combinatorics on Words  (leaves 1354..1363, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1354 | `7d8ab358` | `Rule` | `Autocorrelation Polynomial` | `for a word p of length k over an alphabet of size m the autocorrelation c_i = 1 if p_(i+1..k) = p_(1..k-i) (i = 0..k-1) and c(z) = sum c_i*z**i; c_0 = 1 always` |
| 1355 | `56a157eb` | `Rule` | `Guibas-Odlyzko Generating Function` | `the generating function of m-ary words with no occurrence of the word p of length k is c(z)/(z**k + (1 - m*z)*c(z)) with c the autocorrelation polynomial; consequently words avoiding p grow like r**(-n) with r the smallest positive root of the denominator; verified for p = 11, 101, 1001, 0110, 111 over a binary alphabet up to length 10` |
| 1356 | `3ad65918` | `Rule` | `Binary Words Avoiding 11` | `number of binary words of length n with no two adjacent 1s is F_(n+2): 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144 (autocorrelation 1 + z)` |
| 1357 | `c869c3ad` | `Rule` | `Squarefree Words` | `a word is squarefree if it has no factor of the form uu; there are infinite squarefree words over 3 letters (Thue 1906) but none of length > 3 over 2 letters; counts of ternary squarefree words: 3, 6, 12, 18, 30, 42, 60, 78, 108, 144 for n = 1..10 growing like 1.3017597**n` |
| 1358 | `ca88414d` | `Rule` | `Overlap-Free Binary Words` | `a binary word is overlap-free if it has no factor axaxa (a letter, x a word); counts 2, 4, 6, 10, 14, 20, 24, 30, 36, 44 for n = 1..10 (polynomial growth n**1.2 to n**1.3, Restivo-Salemi); the Thue-Morse word is overlap-free` |
| 1359 | `74f3d3ab` | `Rule` | `Thue-Morse Sequence: t_n = parity of the number of 1 bits of n: 0, 1, 1, 0, 1, 0, 0, 1, ...; it is overlap-free and cube-free, is generated by the morphism 0` | `01, 1 -> 10, and the product prod (1 - x**(2**k)) relates to its generating function` |
| 1360 | `6547950c` | `Rule` | `Balanced and Sturmian Words` | `a binary word is balanced if any two factors of equal length differ in the number of 1s by at most 1; the number of balanced words of length n is 1 + sum_(k=1..n) (n - k + 1)*phi(k): 2, 4, 8, 14, 24, 36, 54, 76, 104, 136; infinite balanced aperiodic words are Sturmian (complexity n + 1)` |
| 1361 | `474de09e` | `Rule` | `Factor Complexity and Morse-Hedlund Theorem` | `an infinite word is eventually periodic iff its factor complexity p(n) (number of distinct factors of length n) satisfies p(n) <= n for some n; Sturmian words have p(n) = n + 1, the minimal complexity of aperiodic words` |
| 1362 | `6b957396` | `Rule` | `Fine-Wilf Theorem` | `if a word of length at least p + q - gcd(p,q) has periods p and q then it has period gcd(p,q); the bound is sharp (Fibonacci-like central words of length p + q - gcd(p,q) - 1 exist)` |
| 1363 | `2096df4f` | `Rule` | `Lyndon-Schutzenberger Equation` | `two words x, y commute (xy = yx) iff they are powers of a common word; the defect theorem says n words satisfying a nontrivial relation generate a free monoid of rank at most n - 1` |


#### P15.C02 Contingency Tables, Birkhoff Polytope Lattice Points and Cards  (leaves 1364..1368, 5 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1364 | `14a4cc82` | `Rule` | `Semimagic Squares of Order 3` | `number of 3 x 3 nonnegative integer matrices with all row and column sums r: H_3(r) = (r+1)*(r+2)*(r**2+3r+4)/8: 1, 6, 21, 55, 120, 231 for r = 0..5 (Ehrhart polynomial of the Birkhoff polytope B_3)` |
| 1365 | `29bb09f4` | `Rule` | `Ehrhart Polynomial of the Birkhoff Polytope` | `H_n(r) = number of n x n nonnegative integer matrices with all line sums r is a polynomial in r of degree (n-1)**2 (Ehrhart polynomial of the Birkhoff polytope B_n), with H_n(1) = n! and H_n(0) = 1; for n = 3 the degree is 4` |
| 1366 | `3fea2e0a` | `Rule` | `Birkhoff-von Neumann Theorem` | `every doubly stochastic matrix is a convex combination of permutation matrices; the polytope B_n has n! vertices, dimension (n-1)**2 and (n-1)**2 + 1 permutation matrices suffice (Caratheodory); vertices are the permutation matrices` |
| 1367 | `148ce155` | `Rule` | `Number of Contingency Tables with Given Margins` | `counting nonnegative integer matrices with prescribed row and column sums is #P-complete (Dyer-Kannan-Mount) for 2 x n tables with large entries; exact counting by Barvinok's algorithm for fixed dimensions, approximate by sequential importance sampling (Chen-Diaconis-Holmes-Liu)` |
| 1368 | `71a03136` | `Rule` | `Stable Marriage and Linear Extensions Pointers` | `number of linear extensions of a poset is #P-complete (Brightwell-Winkler) and counted by subset DP in O(2**n*n); the counting of stable matchings is #P-complete (Irving-Leather); see the discrete-optimisation and sets-relations-functions catalogs for algorithms` |


#### P15.C03 Classical Counting Tables  (leaves 1369..1387, 19 leaves)

| ord | key | kind | expression | value and checks |
|---:|:---|:---|:---|:---|
| | | | **Five-card poker hands from a 52-card deck (C(52,5) = 2598960 hands)** | |
| 1369 | `2e354ca1` | `Row` | `Straight flush including royal flush` | `40 (royal flush 4)` |
| 1370 | `e1488201` | `Row` | `Four of a kind` | `624 = 13*12*4` |
| 1371 | `1b4a0ca0` | `Row` | `Full house` | `3744 = 13*C(4,3)*12*C(4,2)` |
| 1372 | `59d07efd` | `Row` | `Flush (not straight)` | `5108 = 4*(C(13,5) - 10)` |
| 1373 | `d2bee9b7` | `Row` | `Straight (not flush)` | `10200 = 10*(4**5 - 4)` |
| 1374 | `9ebe73c3` | `Row` | `Three of a kind` | `54912 = 13*C(4,3)*C(12,2)*4**2` |
| 1375 | `ce693695` | `Row` | `Two pair` | `123552 = C(13,2)*C(4,2)**2*44` |
| 1376 | `b82c565f` | `Row` | `One pair` | `1098240 = 13*C(4,2)*C(12,3)*4**3` |
| 1377 | `0539dd77` | `Row` | `High card` | `1302540 = (C(13,5) - 10)*(4**5 - 4)` |
| | | | **Lotteries, bridge and combinatorial odds** | |
| 1378 | `b9acac7f` | `Row` | `Lottery 6 of 49 (jackpot odds 1 in ...)` | `13983816` |
| 1379 | `e289b3a9` | `Row` | `Lottery 5 of 69 plus 1 of 26 (Powerball style)` | `292201338` |
| 1380 | `b9f7a70d` | `Row` | `Bridge hands (13 cards from 52)` | `635013559600` |
| 1381 | `fbb9a060` | `Row` | `Bridge deals (four hands)` | `53644737765488792839237440000` |
| 1382 | `15734e3e` | `Row` | `Distinct 5-card hands after suit symmetry` | `134459` |
| 1383 | `7b1b001f` | `Row` | `Orderings of a 52-card deck` | `80658175170943878571660636856403766975289505440883277824000000000000` |
| | | | **Dice: number of ways to roll each sum with n six-sided dice (coefficients of (x + ... + x**6)**n)** | |
| 1384 | `db1e63dc` | `Row` | `n = 2 dice, sums 2..12` | `1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1` |
| 1385 | `73102aee` | `Row` | `n = 3 dice, sums 3..18` | `1, 3, 6, 10, 15, 21, 25, 27, 27, 25, 21, 15, 10, 6, 3, 1` |
| 1386 | `7093aea9` | `Row` | `n = 4 dice, sums 4..24` | `1, 4, 10, 20, 35, 56, 80, 104, 125, 140, 146, 140, 125, 104, 80, 56, 35, 20, 10, 4, 1` |
| 1387 | `174e2bb0` | `Row` | `n = 5 dice, sums 5..30` | `1, 5, 15, 35, 70, 126, 205, 305, 420, 540, 651, 735, 780, 780, 735, 651, 540, 420, 305, 205, 126, 70, 35, 15, 5, 1` |


### Part P16 — FALLBACK AND APPROXIMATION METHODS: COMBINATORICS  (leaves 1388..1503)


#### P16.C01 Fallback Diagnosis - When Exact Counting Fails  (leaves 1388..1398, 11 leaves)

| ord | key | kind | expression | decision and method |
|---:|:---|:---|:---|:---|
| | | | **Decide the regime first** | |
| 1388 | `17acf3b4` | `Row` | `A closed form, recurrence or generating function exists in the catalog` | `use it; verify with a brute-force count for n <= 8 and an OEIS prefix before trusting a new formula` |
| 1389 | `63f9c9be` | `Row` | `Structure is a path-like or bounded-width object (strip, grid of width w, bounded treewidth)` | `transfer matrix or profile DP: cost O(poly(n)*b**w) with b the per-column state count; exact big-integer counts; e.g. independent sets of the m x n grid with F_(m+2) profile states` |
| 1390 | `a95474b6` | `Row` | `Planar bipartite or planar graph perfect matchings, spanning trees, Ising partition functions at zero field` | `FKT/Kasteleyn Pfaffian or determinant in O(n**3) (or O(n**(3/2)) with nested dissection): exact, no sampling needed` |
| 1391 | `7f5f05ff` | `Row` | `Subset-structured counts with n <= about 30 to 45 (permanent, Hamiltonian cycles, set covers, colourings)` | `inclusion-exclusion or DP over subsets: O(2**n * poly(n)) time, O(2**n) memory; fast zeta/Moebius and subset convolution give O(2**n*n**2)` |
| 1392 | `11aeb819` | `Row` | `Counting problem is #P-hard (permanent, #SAT, independent sets, perfect matchings in general graphs, colourings)` | `no polynomial exact algorithm unless P = #P; use exact exponential methods when n is small, otherwise FPRAS/MCMC when self-reducible and rapidly mixing, else hashing-based approximate model counting with SAT oracle` |
| 1393 | `c444123c` | `Row` | `Only an asymptotic growth law is needed (counts of size n objects for large n)` | `singularity analysis or saddle point on the generating function; relative error O(1/n) and a full asymptotic series; check against exact values for n <= 30` |
| 1394 | `bb218824` | `Row` | `Search tree is irregular and huge (backtracking counts, self-avoiding walks, queens)` | `Knuth estimator for tree size (unbiased, heavy-tailed) or sequential importance sampling with resampling (PERM, pruned-enriched Rosenbluth) with effective sample size monitoring` |
| | | | **Choose by accuracy requirement** | |
| 1395 | `ac9b868c` | `Row` | `Exact integer needed (certificates, identities)` | `exact big-integer DP or modular counting with CRT (count mod several primes, reconstruct by CRT): cost multiplies by the number of moduli but memory stays word-size` |
| 1396 | `e54ec5d4` | `Row` | `Relative error eps with confidence 1 - delta, problem self-reducible` | `FPRAS by MCMC (rapid mixing) or Karp-Luby for DNF: samples O(m*eps**(-2)*log(1/delta)) for m clauses` |
| 1397 | `4ae672e9` | `Row` | `Order of magnitude or log-count only` | `annealed bounds (Bregman-Minc, Egorychev-Falikman for permanents), entropy bounds, Bethe approximation, or ratio-method extrapolation of exact series` |
| 1398 | `48a49aa5` | `Row` | `Only existence or lower bound of a count is needed` | `probabilistic method / local lemma lower bounds, Lovasz local lemma counting, or explicit constructions; the algorithmic LLL (Moser-Tardos) also yields an object` |


#### P16.C02 Exact Methods Beyond Brute Force - Profiles, Subsets and Planar Structure  (leaves 1399..1418, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1399 | `29932512` | `Rule` | `Transfer Matrix Method` | `for configurations on a strip of width w the count over length n is u**T * T**n * v where T is the (b**w x b**w) compatibility matrix of column states with b local states; growth rate = Perron eigenvalue lambda_1(T), count ~ c*lambda_1**n; hard-square independent sets: 4 x 4 gives 1234, 8 x 8 gives 660647962955, entropy per site 1.5030480824...` |
| 1400 | `2bbad3b6` | `Rule` | `Broken-Profile (Frontier) Dynamic Programming` | `process cells one at a time keeping a bit-mask of the w cells of the frontier: states 2**w (or b**w), transitions O(1) per cell, total O(n*w*2**w) for an n x w board instead of O(2**w) per whole column; domino tilings of 8 x 8: 12988816 in 64 steps over at most 256 masks` |
| 1401 | `41c50895` | `Rule` | `Frontier Method (Simpath, ZDD Construction)` | `build a ZDD of all simple s-t paths or other edge subsets by processing edges in a fixed order and keeping, for the frontier vertices, only connectivity/degree states (Knuth's Simpath, Iwashita-Minato); size of the ZDD is bounded by the number of frontier states, exponential in pathwidth only, and then counting is a linear pass` |
| 1402 | `3cc3e731` | `Rule` | `Treewidth Dynamic Programming` | `for a graph with a tree decomposition of width tw, independent sets, matchings, colourings (q colours), Potts/Tutte partition function are computed in O(n*b**(tw+1)) arithmetic operations (b local states); Tutte polynomial needs Bell(tw+1)-sized connectivity partitions per bag` |
| 1403 | `0d5584d7` | `Rule` | `Ryser Formula Cost and Gray-Code Evaluation` | `per(A) = (-1)**n*sum_(S) (-1)**\|S\|*prod_i sum_(j in S) a_ij needs n*2**n additions with row-sum updates in Gray-code order (Nijenhuis-Wilf: n*2**(n-1)); matrices up to n about 30 to 40 are feasible in double precision with cancellation caveats` |
| 1404 | `ac842023` | `Rule` | `Glynn Formula for the Permanent` | `per(A) = (1/2**(n-1))*sum over delta in {+1,-1}**n with delta_1 = 1 of (prod_k delta_k)*prod_(j=1..n) sum_(i=1..n) delta_i*a_ij; the same 2**(n-1)*n cost as Ryser but numerically better behaved with Gray-code updates (Glynn 2010); verified equal to Ryser on a 3 x 3 matrix` |
| 1405 | `25a369ed` | `Rule` | `Held-Karp Subset DP` | `counting Hamiltonian cycles (or tours by length) over subsets: states n*2**(n-1), time O(n**2*2**n), memory O(n*2**n); K_7 has 360 = (n-1)!/2 cycles; the Bjorklund inclusion-exclusion variant counts Hamiltonian cycles in O(1.657**n) time and polynomial space for general graphs` |
| 1406 | `ea783e1d` | `Rule` | `Fast Zeta and Moebius Transforms` | `zeta f^(S) = sum_(T subseteq S) f(T) and its inverse in O(n*2**n) operations by processing one coordinate at a time (instead of 3**n naive); the basis of subset convolution, covering/packing counts, chromatic number by inclusion-exclusion in O(2**n*n)` |
| 1407 | `a984af54` | `Rule` | `Fast Subset Convolution (Bjorklund-Husfeldt-Kaski-Koivisto)` | `(f*g)(S) = sum_(T subseteq S) f(T)*g(S minus T) in O(2**n*n**2) ring operations by ranked zeta transform (rank = popcount), pointwise polynomial product in the rank variable, ranked Moebius transform; used for counting k-colourings, set partitions, Steiner trees in O(2**n*poly) time` |
| 1408 | `45ab247c` | `Rule` | `k-Colourability by Inclusion-Exclusion over Independent Sets` | `the number of k-tuples of independent sets covering V is c_k = sum_(S subseteq V) (-1)**(n-abs(S))*i(S)**k where i(S) = number of independent subsets of S (zeta transform of the independent-set indicator); G is k-colourable iff c_k > 0, giving O*(2**n) time with polynomial space (Bjorklund-Husfeldt-Koivisto); checked on C5: c_2 = 0 and c_3 > 0 matching brute force` |
| 1409 | `5ae7bb06` | `Rule` | `Kasteleyn-FKT Counting for Planar Graphs` | `orient edges of a planar graph so that every inner face has an odd number of clockwise edges; then the number of perfect matchings = abs(Pf(A)) = sqrt(abs(det A)) with A the signed skew adjacency matrix: O(n**3) exact (O(n**1.5) with sparse nested dissection); 8 x 8 grid gives 12988816 and the 4 x 6 grid 281` |
| 1410 | `74bf997e` | `Rule` | `Hafnian and Pfaffian Costs` | `the hafnian (perfect matchings of a general weighted graph, #P-hard) is computed in O(n**3*2**(n/2)) time by the Bjorklund-Gupt-Quesada algorithm; the Pfaffian in O(n**3) by Parlett-Reid or Aasen elimination; sign-structured planar cases reduce hafnian to Pfaffian` |
| 1411 | `1cf6c85c` | `Rule` | `Pfaffian Orientation Limits` | `a Pfaffian orientation exists for planar graphs and K_(3,3)-free bipartite graphs (Little, Robertson-Seymour-Thomas); for general bipartite graphs perfect-matching counting is #P-hard, equivalent to the permanent (Valiant)` |
| 1412 | `43a4c127` | `Rule` | `Orderly Generation and Canonical Augmentation` | `to list unlabelled objects (graphs, designs, codes) without duplicates build objects one extension at a time and accept an extension only if it is canonical (McKay's canonical augmentation, Read-Faradzev orderly algorithm), with canonical labelling by nauty/bliss; exhaustive counts up to isomorphism for graphs n <= 11 (1018997864 graphs on 11 vertices)` |
| 1413 | `eda3b9dd` | `Rule` | `Redelmeier Enumeration of Polyominoes` | `enumerate fixed polyominoes of n cells by a depth-first search with an untried-cell set, each polyomino generated exactly once in O(1) amortised time and O(n) memory; counts 1, 2, 6, 19, 63, 216, 760, 2725 for n = 1..8; Jensen's transfer-matrix algorithm reaches n = 56 (growth rate about 4.0626)` |
| 1414 | `67b24bcb` | `Rule` | `Finite-Lattice and Transfer-Matrix Series for Self-Avoiding Walks` | `Enting's finite lattice method and Jensen's improved transfer matrix count SAWs on Z**2 up to 79 steps (Jensen 2004) by cutting walks along a moving line and storing connectivity of partial walks; cost grows like 1.3**n instead of 2.64**n of direct enumeration` |
| 1415 | `152528ba` | `Rule` | `Burnside-Polya with Large Groups` | `orbit counts for large groups use cycle-index recursion instead of enumerating group elements: \|G\| = n! is replaced by a sum over partitions of n (p(n) terms, p(30) = 5604); Schreier-Sims and conjugacy-class tables handle matrix and permutation groups of size 10**20` |
| 1416 | `5e0aed37` | `Rule` | `Inclusion-Exclusion with Truncation (Bonferroni, Brun Sieve)` | `truncating the inclusion-exclusion sum at depth k gives an upper or lower bound (alternating); for sparse dependency structure terms beyond depth O(log n) are negligible (Janson-Luczak-Rucinski), so counts are approximated with additive error equal to the first omitted term` |
| 1417 | `3a7fc08c` | `Rule` | `Meet in the Middle Counting` | `split the structure into two halves, tabulate each half and combine by hashing or sorting: count subset sums, k-SUM or exact covers in O(2**(n/2)) time and memory instead of 2**n; Schroeppel-Shamir lowers memory to O(2**(n/4)); verified by counting subsets of {1..16} with sum 68` |
| 1418 | `10bb70a6` | `Rule` | `Hankel and Pade Recovery of Generating Functions from Exact Terms` | `given N exact terms, Hankel determinants and Berlekamp-Massey find a rational or algebraic GF (guessing a recurrence with polynomial coefficients needs about (d+1)*(r+1) terms for order r degree d); used to conjecture then prove counts, e.g. Catalan numbers satisfy (n+2)*C_(n+1) = 2*(2n+1)*C_n` |


#### P16.C03 Asymptotic and Analytic Approximation of Counts  (leaves 1419..1433, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1419 | `e151897b` | `Rule` | `Singularity Analysis (Flajolet-Odlyzko)` | `if f(z) has a dominant singularity at rho with f(z) ~ c*(1 - z/rho)**(-alpha) (alpha not in {0,-1,-2,...}) in a Delta-domain then [z**n] f ~ c*rho**(-n)*n**(alpha-1)/Gamma(alpha); square-root singularities (alpha = -1/2) give n**(-3/2): Catalan C_n ~ 4**n/(sqrt(pi)*n**(3/2))` |
| 1420 | `b4177ac5` | `Rule` | `Saddle Point Method for Entire GFs` | `[z**n] f(z) = (1/2 pi i) oint f(z) z**(-n-1) dz ~ f(r)/(r**n*sqrt(2*pi*b(r))) with r solving r*f'(r)/f(r) = n and b(r) = the second derivative of log f(e**t) at t = log r (Hayman admissible f); relative error O(1/n); applies to Bell numbers (f = exp(e**z - 1)), involutions, set partitions with restricted block sizes` |
| 1421 | `30874d6d` | `Rule` | `Bell Number Saddle Point Value` | `B_n ~ n!*exp(e**r - 1)/(r**n*sqrt(2*pi*n*(1+r))) where r*e**r = n (r = W(n), Lambert W), i.e. ln B_n = ln n! + n/r - 1 - n*ln r - (1/2)*ln(2*pi*n*(1+r)) + o(1); for n = 100 the absolute error in ln B_n is below 0.01` |
| 1422 | `245c0b8c` | `Rule` | `Hayman Admissibility` | `an entire function f with nonnegative coefficients is Hayman admissible if its saddle-point contour estimates are Gaussian near the real axis and negligible away from it; then the saddle point formula holds; exp(z), exp(e**z - 1), exp(z + z**2/2) are admissible, products and sums of admissible functions with polynomial multipliers are admissible` |
| 1423 | `d544e7d1` | `Rule` | `Hardy-Ramanujan-Rademacher Circle Method` | `p(n) = (1/(pi*sqrt(2)))*sum_(k>=1) A_k(n)*sqrt(k)*d/dn[sinh((pi/k)*sqrt(2/3*(n-1/24)))/sqrt(n-1/24)] with Kloosterman sums A_k(n); the k = 1 term alone gives p(100) with relative error below 1e-4 and about sqrt(n) terms suffice for exact value after rounding; the error after K terms is O(n**(1/2)*K**(-1/2))` |
| 1424 | `397e6ecb` | `Rule` | `Meinardus Theorem` | `for partitions with part-multiset Dirichlet series D(s) = sum a_n*n**(-s) having a simple pole at s = alpha with residue A, r_n ~ C*n**kappa*exp(n**(alpha/(alpha+1))*(1 + 1/alpha)*(A*Gamma(alpha+1)*zeta(alpha+1))**(1/(alpha+1))); alpha = 1, A = 1 gives the Hardy-Ramanujan law exp(pi*sqrt(2n/3))` |
| 1425 | `bc665fed` | `Rule` | `Bender Theorem and Central Limit Theorems` | `if the bivariate coefficient array a_(n,k) has GF F(z,u) with a smooth family of dominant singularities rho(u) then the parameter is asymptotically normal with mean n*mu and variance n*sigma**2, mu = -rho'(1)/rho(1); e.g. Eulerian numbers A(n,k) are normal with mean (n-1)/2 and variance (n+1)/12` |
| 1426 | `40d25720` | `Rule` | `Local Limit Law for Stirling and Eulerian Numbers` | `c(n,k)/n! has a Poisson-binomial profile with mean H_n and variance H_n - sum 1/j**2; A(n,k)/n! follows the Irwin-Hall profile with mean (n-1)/2 and variance (n+1)/12: A(30,14)/30! = 0.2356 versus the normal value 0.2365 at offset 0.5 from the mean 14.5` |
| 1427 | `2cdaca20` | `Rule` | `Laplace Method for Binomial and Multinomial Sums` | `sum_k C(n,k)*a**k*b**(n-k) f(k/n) ~ (a+b)**n*f(a/(a+b)) when f is smooth; the term ratio C(n,k+1)/C(n,k) = (n-k)/(k+1) locates the maximum at k = a*n/(a+b) with Gaussian width sqrt(n*a*b)/(a+b)` |
| 1428 | `6e17de9a` | `Rule` | `Stirling Series with Error Bound` | `ln n! = n*ln n - n + (1/2)*ln(2*pi*n) + 1/(12n) - 1/(360 n**3) + 1/(1260 n**5) - ...; Robbins: ln n! - (n*ln n - n + (1/2)*ln(2*pi*n)) lies strictly between 1/(12n+1) and 1/(12n); truncation errors of the series are bounded by the first omitted term; use ln-gamma and log-sum-exp when counts overflow double precision` |
| 1429 | `5cca175f` | `Rule` | `Large Deviation and Entropy Estimates for Counts` | `the number of words with composition (p_1..p_r) is exp(n*H(p) - (r-1)/2*ln(2*pi*n) - (1/2)*sum ln p_i + o(1)); the number of 0-1 n x n matrices with all row and column sums k is about C(n,k)**(2n)/C(n**2,k*n) (Canfield-McKay asymptotics for regular bipartite structures)` |
| 1430 | `2e564de6` | `Rule` | `Permanent Bounds for Doubly Stochastic and 0-1 Matrices` | `n!/n**n <= per(A) for doubly stochastic A (van der Waerden-Egorychev-Falikman); per(A) <= prod (r_i!)**(1/r_i) for 0-1 A (Bregman-Minc); Schrijver: per(A) >= ((k-1)**(k-1)/k**(k-2))**n for the biadjacency matrix of a k-regular bipartite graph; Gurvits-Samorodnitsky approximate per within 2**n deterministically` |
| 1431 | `8e8e1872` | `Rule` | `Bethe Permanent Approximation` | `per_B(A) = maximum over doubly stochastic gamma of prod (a_ij/gamma_ij)**gamma_ij*(1 - gamma_ij)**(1 - gamma_ij) satisfies per_B <= per <= sqrt(2)**n*per_B (Gurvits, Anari-Rezaei); computed by belief propagation or Sinkhorn-type iterations in O(n**3) per sweep` |
| 1432 | `eaf52350` | `Rule` | `Asymptotic Counting of Latin Squares and Regular Graphs` | `ln L_n = n**2*ln(n) - 2*n**2 + O(n*ln n) (van Lint-Wilson bounds); the number of labelled d-regular graphs on n vertices ~ sqrt(2)*exp(-(d**2-1)/4)*(d**d/(e**(d/2)*d!))**n*n**(dn/2) (Bender-Canfield, Bollobas) for fixed d` |
| 1433 | `9cf6fdc0` | `Rule` | `Wilf-Zeilberger and Holonomic Guessing for Exact Large Values` | `once a P-recursive recurrence of order r is known, the n-th term costs O(n*r) big-integer operations (or O(M(n)*log n) with binary splitting); p(10**9) via Hardy-Ramanujan-Rademacher in O(n**(1/2+eps)) time` |


#### P16.C04 Monte Carlo, Importance Sampling and the Knuth Estimator  (leaves 1434..1446, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1434 | `3c811ba3` | `Rule` | `Knuth Tree-Size Estimator` | `walk from the root choosing a uniform child at each node, let d_i be the number of children at depth i; the estimate X = 1 + d_0 + d_0*d_1 + d_0*d_1*d_2 + ... is unbiased for the number of nodes of the tree: E[X] = sum over nodes of (probability of reaching it)*(product of degrees) = tree size; 6-queens search tree has 153 nodes and the mean of 20000 samples is within 1 percent` |
| 1435 | `fe8c50fa` | `Rule` | `Knuth Estimator Variance and Failure Mode` | `Var(X) can be exponentially large in the depth because heavy branches are reached with tiny probability: use many independent probes (median-of-means), stratify the first levels, or combine with importance sampling; the relative standard deviation per probe is the diagnostic, and a log-histogram of probes revealing a heavy tail means the estimate is unreliable` |
| 1436 | `471f62fd` | `Rule` | `Sequential Importance Sampling (Rosenbluth-Rosenbluth)` | `build a configuration step by step with proposal probability q(x_t \| x_<t) and weight w = prod 1/q; for self-avoiding walks the weight of a length-n walk is the product of the numbers of free neighbours, and E[w] = c_n; the effective sample size (sum w)**2/sum w**2 diagnoses weight degeneracy` |
| 1437 | `7cd8c2f8` | `Rule` | `Pruned-Enriched Rosenbluth Method (PERM)` | `clone walks whose weight exceeds an upper threshold and prune (with probability 1/2 and doubled weight) those below a lower threshold, keeping the estimator unbiased while controlling weight variance (Grassberger 1997); reaches self-avoiding walk lengths of thousands in polymer physics` |
| 1438 | `4bb2b9b2` | `Rule` | `Sequential Monte Carlo with Resampling` | `maintain N weighted particles through intermediate targets pi_t, multiply by incremental weights, resample when effective sample size drops below N/2; the normalising-constant estimate prod_t (1/N)*sum_i w_t^i is unbiased with variance O(T/N); counts appear as ratios of normalising constants` |
| 1439 | `2b4f1c4f` | `Rule` | `Importance Sampling for Rare Event Counts` | `estimate N = sum_x 1[x in A] by sampling from a proposal q and averaging 1[x in A]/q(x); optimal q is uniform on A (zero variance), so tilt the proposal toward A (exponential tilting, cross-entropy method of Rubinstein with iterative parameter updates)` |
| 1440 | `898d9a5b` | `Rule` | `Stockmeyer Approximate Counting with an NP Oracle` | `any #P function can be approximated within factor (1 + eps) in randomised polynomial time with an NP oracle (Stockmeyer 1983): pairwise independent hash h to m bits, find the largest m for which a solution survives; O(n) hash levels and O(1/eps**2) repetitions with median amplification` |
| 1441 | `f0e2239e` | `Rule` | `Hashing-Based Approximate Model Counting (ApproxMC, UniGen)` | `add m random XOR (parity) constraints, each variable included with probability 1/2: by pairwise independence the expected number of surviving solutions is N/2**m (checked exactly for n = 3: averages 3/2 and 3/4 for N = 3 and m = 1, 2); ApproxMC outputs a (1 + eps)-approximation with confidence 1 - delta using O(log n*log(1/delta)/eps**2 ...) SAT-oracle calls` |
| 1442 | `8310b7c9` | `Rule` | `Karp-Luby-Madras FPRAS for DNF Counting` | `to count satisfying assignments of a DNF with m clauses, sample a clause i proportionally to its number of satisfying assignments 2**(n - \|C_i\|), then a uniform assignment satisfying C_i, and score 1 if i is the first clause it satisfies; the estimator U*hit/N with U = sum of clause sizes is unbiased, and N = 3*m*ln(2/delta)/eps**2 samples give relative error eps; checked on a 4-clause DNF over 8 variables` |
| 1443 | `7f048642` | `Rule` | `Random Sampling of Combinatorial Objects (Recursive Method)` | `Nijenhuis-Wilf recursive method: precompute counts of completions, then generate a uniform object by choosing each part with probability proportional to its completion count: uniform random set partition, compositions and Dyck paths in O(n**2) preprocessing and O(n) per sample; Boltzmann samplers (Duchon-Flajolet-Louchard-Schaeffer) give approximate-size sampling in linear time from the GF` |
| 1444 | `dd689edf` | `Rule` | `Rejection and Boltzmann Sampling` | `Boltzmann sampler for a class with GF A(x) draws each atom independently with weight x; the size is random with E[N] = x*A'(x)/A(x); tune x to hit target size n, then reject sizes outside [n(1-eps), n(1+eps)] (expected O(1/eps) trials for standard tree-like classes)` |
| 1445 | `1dbd52f8` | `Rule` | `Coupling from the Past (Propp-Wilson)` | `perfect sampling from the stationary law of a monotone (or bounding-chain) Markov chain by running coupled chains from the past until all trajectories coalesce: output is exactly distributed; for the Ising model, domino tilings (height function) and linear extensions the coalescence time is O(mixing time * log)` |
| 1446 | `f81261c0` | `Rule` | `Quasi-Monte Carlo and Antithetic Variates for Counting` | `for counts expressed as integrals over [0,1]**d (volume of polytopes, number of lattice points via Ehrhart) QMC lattice rules or Sobol points give error O((log N)**d/N); in sampling-based counts antithetic coupling reduces variance only for monotone indicators` |


#### P16.C05 MCMC Counting and the Theory of Approximate Counting  (leaves 1447..1460, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1447 | `a8995e92` | `Rule` | `Self-Reducibility and Counting by Sampling (Jerrum-Valiant-Vazirani)` | `for self-reducible relations, approximate counting within (1 + eps) is polynomially equivalent to almost-uniform sampling: N = prod of ratios N_i/N_(i-1) of nested sub-instances, each ratio estimated from O(n/eps**2) uniform samples; the product of n ratios with relative error eps/n each gives overall eps` |
| 1448 | `039ab780` | `Rule` | `Glauber Dynamics and Detailed Balance` | `pick a uniform vertex and resample its colour uniformly among colours not used by its neighbours: the transition matrix is symmetric on proper colourings (verified exactly on the path with 3 vertices and q = 3: 12 states, symmetric and stochastic), hence the stationary distribution is uniform` |
| 1449 | `cac06007` | `Rule` | `Rapid Mixing for Colourings` | `Glauber dynamics for proper q-colourings of a graph with maximum degree D mixes in O(n*log n) steps if q > 2*D (Jerrum 1995, path coupling), q > (11/6)*D (Vigoda 2000), and q >= (11/6 - eps0)*D with a small constant improvement (Chen-Delcourt-Moitra-Perarnau-Postle); the FPRAS count then costs O*(n**2) per ratio estimate` |
| 1450 | `c4d24738` | `Rule` | `Path Coupling and Coupling Bounds` | `if for every pair of colourings differing at one vertex the expected Hamming distance contracts (E[d'] <= (1 - 1/(c*n))*d) then total variation distance is at most n*exp(-t/(c*n)) after t steps, giving mixing time c*n*ln(n/eps)` |
| 1451 | `814be9b3` | `Rule` | `Conductance and Canonical Paths` | `the mixing time of a reversible chain with spectral gap gamma satisfies (1/gamma - 1)*ln(1/(2 eps)) <= t_mix(eps) <= (1/gamma)*ln(1/(eps*pi_min)); Cheeger: Phi**2/2 <= gamma <= 2*Phi; the canonical path method bounds Phi from below by 1/(rho) with rho the edge congestion (Sinclair-Jerrum)` |
| 1452 | `f483f983` | `Rule` | `Jerrum-Sinclair-Vigoda Permanent FPRAS` | `for a non-negative matrix the permanent has a randomised polynomial-time approximation scheme: simulated annealing on edge weights with a Markov chain on perfect and near-perfect matchings (Jerrum-Sinclair-Vigoda 2004); the chain mixes in O(n**7) in the original analysis and the total cost is O*(n**7) (Bezakova-Stefankovic-Vazirani-Vigoda: O*(n**7) with improved cooling)` |
| 1453 | `770ea674` | `Rule` | `Matching and Independent Set Counting Approximations` | `monomer-dimer systems (matchings with activity lambda) are approximable for all lambda via the Jerrum-Sinclair chain; the hard-core model on graphs of maximum degree D has an FPTAS (Weitz, correlation decay) for lambda < lambda_c(D) = (D-1)**(D-1)/(D-2)**D, and approximating the partition function is NP-hard for lambda > lambda_c (Sly, Galanis-Stefankovic-Vigoda)` |
| 1454 | `7986779b` | `Rule` | `Ising and Potts Partition Function Approximation` | `the ferromagnetic Ising partition function has an FPRAS for all graphs (Jerrum-Sinclair 1993, high-temperature expansion); the Tutte polynomial has an FPRAS on the positive quadrant region q >= 1 only via specific chains; approximating it elsewhere is #P-hard (Goldberg-Jerrum)` |
| 1455 | `0ed8e485` | `Rule` | `Dyer-Frieze-Kannan Volume and Lattice Point Counting` | `volume of a convex body in R**n by multiphase Monte Carlo with a ball random walk and telescoping product of O(n*log n) ratios; Lovasz-Vempala hit-and-run gives O*(n**4); lattice points of polytopes (Ehrhart counts) by Barvinok's algorithm exactly in polynomial time for fixed dimension and by volume approximation otherwise` |
| 1456 | `ded7ea98` | `Rule` | `Adaptive Annealing for Partition Functions` | `Stefankovic-Vempala-Vigoda: estimate Z(beta_max)/Z(0) by a cooling schedule with O(sqrt(ln Z)*ln ln Z) intermediate temperatures chosen adaptively from sampled energies; total number of samples O*((ln Z)*eps**(-2)) per ratio, optimal up to logs` |
| 1457 | `72cb4553` | `Rule` | `Wang-Landau and Multicanonical Sampling` | `estimate the density of states g(E) (number of configurations per energy) with a random walk in energy space and a modification factor f reduced when the visit histogram is flat: counts are obtained up to normalisation, error saturates at about sqrt(ln f) so f is annealed toward 1 + 10**(-8)` |
| 1458 | `092b314b` | `Rule` | `Mixing Diagnostics for Counting Chains` | `run several chains from dispersed starts: Gelman-Rubin R-hat < 1.01, effective sample size ESS = N/(1 + 2*sum rho_k) with integrated autocorrelation time tau_int, and compare an exactly countable instance (small n) with the sampler; slow mixing signs are bimodal energy histograms and drifting ratio estimates` |
| 1459 | `9db73e2d` | `Rule` | `Approximate Counting Complexity Landscape` | `FPRAS exists for DNF counting, matchings in general graphs, permanent of non-negative matrices, ferromagnetic Ising; no FPRAS unless NP = RP for #IS with degree >= 6 beyond the uniqueness threshold, #BIS is the canonical intermediate problem; #P-complete problems still have additive-error approximations for dense instances (Arora-Karger-Karpinski, Frieze-Kannan regularity)` |
| 1460 | `93653476` | `Rule` | `Barvinok Interpolation and Zero-Free Regions` | `if the partition polynomial Z(x) = sum_k a_k x**k has no zeros in a complex neighbourhood of [0,1] then ln Z(1) is approximated by the degree-O(ln(n/eps)) Taylor coefficients computable in n**O(ln n) time (Barvinok 2016; Patel-Regts for bounded-degree hard-core, matching and colourings)` |


#### P16.C06 Model Counting, SAT and Knowledge Compilation  (leaves 1461..1470, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1461 | `977d94a9` | `Rule` | `Exact Model Counting with Component Caching (sharpSAT, Cachet)` | `DPLL branching plus unit propagation where, after each assignment, the residual formula is split into variable-disjoint components that are counted independently and cached under a canonical key (the set of residual clauses): cost can be exponential in treewidth only; the counter reproduces brute force on test formulas` |
| 1462 | `61dfc3a3` | `Rule` | `Binary Decision Diagrams and Model Counting` | `the number of models of a function given as a reduced ordered BDD is computed in time linear in the BDD size by one bottom-up pass count(node) = 2**(gap_low)*count(low) + 2**(gap_high)*count(high); size depends on the variable order (n-bit adder: linear for interleaved order, exponential for separated order); memoised Shannon expansion here gives 10 models with 16 memo entries` |
| 1463 | `f923e45d` | `Rule` | `d-DNNF and SDD Compilation` | `a deterministic decomposable negation normal form circuit allows model counting in time linear in its size (AND nodes multiply because children share no variables, OR nodes add because children are mutually exclusive); compilers c2d, D4 and miniC2D (SDD) build them by tracing a DPLL search with component decomposition; size is exponential in treewidth in the worst case` |
| 1464 | `52fa20f0` | `Rule` | `Knowledge Compilation Map` | `representation languages ordered by succinctness: NNF > DNNF > d-DNNF > SDD > OBDD; queries supported in polynomial time: DNNF supports consistency, clause entailment and forgetting; d-DNNF adds model counting and probability; OBDD adds equivalence testing and polynomial conjunction with a fixed order (Darwiche-Marquis 2002)` |
| 1465 | `e104a3b3` | `Rule` | `Weighted Model Counting and Probabilistic Inference` | `WMC sums prod of literal weights over models; Bayesian-network inference and probabilistic logic programs reduce to WMC by encoding CPTs with indicator and parameter variables; exact via d-DNNF in time exponential in treewidth, approximately via hashing with weight rounding (WeightMC)` |
| 1466 | `18e39aaf` | `Rule` | `Projected and Quantified Counting` | `projected model counting (count distinct assignments to a subset of variables) is #P-hard and harder in practice (needs enumerate-or-decompose on the projection set); #SAT for formulas of treewidth tw is solvable in O(2**tw*n) by dynamic programming over a tree decomposition` |
| 1467 | `5698989d` | `Rule` | `Random k-SAT Solution Counts` | `for a random k-CNF with m = alpha*n clauses the expected number of solutions is 2**n*(1 - 2**(-k))**m; the first-moment bound on the satisfiability threshold is alpha_c <= ln 2/(-ln(1 - 2**(-k))), equal to 5.191 for k = 3 and about 2**k*ln 2 - (ln 2)/2 for large k; the second-moment method with weights gives alpha_c >= 2**k*ln 2 - O(k) (Achlioptas-Peres)` |
| 1468 | `e6489520` | `Rule` | `Belief Propagation and Bethe Entropy for Counting` | `for tree-like factor graphs belief propagation is exact (sum-product); on loopy graphs the Bethe free energy gives log Z estimates that are exact on trees, an upper/lower bound for attractive/log-supermodular models (Ruozzi, Vontobel for permanents), and is the heart of survey propagation` |
| 1469 | `c5d4a08b` | `Rule` | `Sharp-P Completeness Landscape` | `#SAT, #Hamiltonian cycles, permanent of 0-1 matrices, perfect matchings in bipartite graphs, independent sets, graph colourings, linear extensions of a poset (Brightwell-Winkler), and Tutte polynomial evaluations off the hyperbolas are #P-complete; counting spanning trees, perfect matchings in planar graphs, and Eulerian orientations in 2-regular structures are in P (matrix-tree, FKT)` |
| 1470 | `4b7f8faa` | `Rule` | `Valiant-Vazirani Isolation and Parity Counting` | `randomly adding XOR constraints isolates a unique solution with probability at least 1/(8n); this shows #P is as hard as unique-solution counting under randomised reductions and gives parity counting (is the number of solutions odd, in the class parity-P)` |


#### P16.C07 Series Extrapolation, Bounds, Certification and Failure Modes  (leaves 1471..1480, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1471 | `6e5af150` | `Rule` | `Ratio Method for Growth Constants` | `from exact terms c_n estimate mu in c_n ~ A*mu**n*n**(gamma-1) by mu_n = n*c_n/c_(n-1) - (n-1)*c_(n-1)/c_(n-2), which cancels the leading 1/n correction; on the square lattice the estimates oscillate (odd-even effect, antiferromagnetic singularity at -1/mu) so average successive values: for self-avoiding walks mu_11 = 2.896 and mu_12 = 2.410 average to 2.653 versus the accepted 2.6381585...` |
| 1472 | `af219ae4` | `Rule` | `Differential Approximants and Pade for Series Singularities` | `fit a first-order inhomogeneous ODE Q(z)*f' = P(z)*f + R(z) to the exact series (differential approximant) to locate singularities and exponents beyond the radius of exact data; Pade approximants of the logarithmic derivative f'/f have poles at singularities with residue -gamma; used to estimate critical exponents of lattice enumeration` |
| 1473 | `92976acf` | `Rule` | `Wynn Epsilon and Richardson for Counting Sequences` | `apply the epsilon algorithm to ratios c_(n+1)/c_n or Richardson extrapolation in 1/n when the correction expansion is c_(n+1)/c_n = mu*(1 + g/n + O(1/n**2)); exponent estimates g = gamma - 1 from the slope of n*(c_n/c_(n-1)/mu - 1)` |
| 1474 | `5d2d1a07` | `Rule` | `Interval Certification of Counts` | `certified brackets: lower bounds by explicit constructions or local-lemma/Lovasz-type counting, upper bounds by Bregman-Minc (permanents), Shearer entropy (independent sets, homomorphisms), or Kahn-Zhao for the number of independent sets i(G) <= (2**(d+1) - 1)**(n/(2d)) in d-regular graphs` |
| 1475 | `54ac60fd` | `Rule` | `Kahn-Zhao and Galvin-Tetali Bounds` | `the number of independent sets of a d-regular graph on n vertices is at most (2**(d+1) - 1)**(n/(2d)) with equality for disjoint copies of K_(d,d) (Kahn for bipartite, Zhao for all d-regular graphs); Galvin-Tetali extend the principle to graph homomorphism counts hom(G,H) for bipartite regular G` |
| 1476 | `b9db8d17` | `Rule` | `Exact Checks Before Approximating` | `for any sampler or asymptotic formula check the method against exact brute-force or DP counts at small parameters (n <= 10 for samplers, n <= 30 for asymptotics) and against an independent identity such as total mass n! or 2**n; accept only if the relative error shrinks as the method order predicts` |
| 1477 | `da6bd27e` | `Rule` | `Cancellation in Alternating Counts` | `inclusion-exclusion and Ryser sums have alternating terms of size up to 2**n*(max entry)**n, so double precision loses about n*log10(2) digits or more: use exact integers, Fractions or modular CRT; Gray-code updates with compensated summation delay but do not remove the loss; for the all-ones 18 x 18 matrix the naive double-precision Ryser sum is not equal to 18!` |
| 1478 | `4ce9e9c3` | `Rule` | `Heavy Tails and Rare Dominant Configurations` | `importance and Knuth estimators with infinite or huge variance look converged until a rare dominant configuration appears; check the empirical coefficient of variation and the maximum weight fraction max_i w_i/sum w_i (should be below 1/ESS); bootstrap the median of means` |
| 1479 | `cabad7e3` | `Rule` | `Metastability and Slow Mixing` | `Glauber dynamics for colourings below the threshold, Ising chains at low temperature and hard-core chains above the uniqueness threshold have exponentially slow mixing (bottleneck sets of tiny conductance); symptoms are runs that never cross between modes, so use tempering, cluster moves (Swendsen-Wang) or switch to exact/hashing methods` |
| 1480 | `50d94e9e` | `Rule` | `Counting Method Order Laws and Cost Summary` | `profile DP O(n*w*2**w); treewidth DP O(n*b**(tw+1)); subset DP O(2**n*n**2) and subset convolution O(2**n*n**2); Ryser/Glynn O(n*2**n); Knuth estimator O(depth) per probe with variance exponential in depth; FPRAS by MCMC O*(n**7) for the permanent; hashing counters use O(log(n)*log(1/delta)/eps**2) SAT calls; component-caching #SAT is exponential in treewidth` |


#### P16.C08 Further Exact Algorithms and Exact Samplers for Counting  (leaves 1481..1495, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1481 | `ab4809e6` | `Rule` | `Inclusion-Exclusion for Hamiltonian Cycles (Karp, Bax)` | `the number of directed Hamiltonian cycles through a fixed vertex 0 is sum over subsets S containing 0 of (-1)**(n-abs(S)) times the number of closed walks of length n from 0 inside G[S]; time O(2**n*n**3) naively, O(2**n*n**2) with vector-matrix products, polynomial space; K_5 and K_6 give 24 and 120 = (n-1)!` |
| 1482 | `035a6cfc` | `Rule` | `Colour Coding for Counting Paths (Alon-Yuster-Zwick)` | `colour vertices uniformly with k colours; a fixed k-vertex path is colourful with probability k!/k**k (>= e**(-k)); the number of colourful paths is counted by DP over colour subsets in O(2**k*m) time and the estimate is divided by k!/k**k; repeat O(e**k*log(1/delta)) times for a (1 + eps) estimate with eps**(-2) factors` |
| 1483 | `7b99499a` | `Rule` | `Wilson Algorithm for Uniform Spanning Trees` | `loop-erased random walks from each vertex until the current tree is hit generate a uniformly random spanning tree in expected time equal to the mean hitting time (O(n) average cases up to O(n**3) worst); checked on K_4: in 32000 samples all 16 labelled trees appear within 10 percent of the expected 2000 occurrences` |
| 1484 | `93f9d6c0` | `Rule` | `Uniform Dyck Paths by the Cycle Lemma` | `shuffle n up steps and n+1 down steps uniformly, rotate to the unique cyclic shift whose partial sums stay nonnegative until the last step, drop that step: the result is a uniform Dyck path of semilength n in O(n) time; checked for n = 4: all 14 Dyck words appear within 10 percent of the expected 2000 occurrences in 28000 samples` |
| 1485 | `212ef6ff` | `Rule` | `Sattolo Algorithm and Fisher-Yates` | `Fisher-Yates shuffle (swap position i with a uniform j <= i) outputs each of the n! permutations exactly once over all random choices; Sattolo (j < i) outputs exactly the (n-1)! cyclic permutations, each once (checked exhaustively for n = 4: 6 outputs each reached once)` |
| 1486 | `399b6f1a` | `Rule` | `Floyd Algorithm for Uniform k-Subsets` | `for j = n-k+1..n draw t uniform in 1..j and insert t unless it is already present, in which case insert j: every k-subset of [n] results from exactly (n-k+1)*...*n/C(n,k) = k! sequences of random draws, hence uniformly, in O(k) draws and no n-sized array (checked for n = 5, k = 3: each of 10 subsets from 6 draws)` |
| 1487 | `e16ae953` | `Rule` | `Linear Extension Counting by Downset DP` | `the number of linear extensions of an n-element poset is counted by DP over its order ideals (downsets): time O(n*e(P)) with e(P) the number of ideals, which is at most 2**n and often far smaller (width-w posets have O(n**w) ideals); the Boolean lattice B_3 has 48 linear extensions, an antichain of 3 elements 6` |
| 1488 | `0e46e969` | `Rule` | `Tutte Polynomial by Deletion-Contraction` | `T(G) = T(G - e) + T(G / e) for e neither bridge nor loop, T = x*T(G/e) for a bridge, y*T(G - e) for a loop; cost O(2**m) edge operations (memoised on isomorphism classes of minors it becomes O(1.6**m) for dense graphs); evaluations count spanning trees T(1,1), forests T(2,1), connected spanning subgraphs T(1,2), all spanning subgraphs T(2,2) = 2**m` |
| 1489 | `d59703f6` | `Rule` | `Tutte Polynomial Treewidth Algorithm` | `for graphs of treewidth tw the Tutte polynomial is computed by DP over a tree decomposition in time exp(O(tw*log tw))*n (Noble, Andrzejak), and for the chromatic polynomial in O(n*B_(tw+1)) with B_k the Bell number of partitions of the bag` |
| 1490 | `9f90e27f` | `Rule` | `Modular Kirchhoff and Exact Determinants` | `spanning-tree counts, Kasteleyn counts and Hankel determinants are computed exactly by determinants modulo several word-size primes with Chinese remaindering (cost O(n**3) per prime, number of primes about log2(det)/62 by Hadamard bound), or by fraction-free Bareiss elimination in O(n**3) multi-precision operations; K_8 has 8**6 = 262144 spanning trees` |
| 1491 | `6a640d55` | `Rule` | `Sparse Permanent by Row-Subset DP` | `for a 0-1 matrix with at most d ones per row the permanent is computed by processing rows in order and keeping the set of occupied columns: states C(n,i) at step i, time O(n*2**n) worst case but only the reachable sets are stored; for band matrices of bandwidth b time O(n*2**b)` |
| 1492 | `76623094` | `Rule` | `Bitboard Backtracking with Symmetry Reduction (n-Queens)` | `represent columns and diagonals as bit masks and pick free squares with avail & -avail: about 10**8 nodes per second per core; Somers/Rivin symmetry reduction by reflecting the first row halves the work; counts through n = 27 (234907967154122528) were computed by distributed search; the bitboard counter reproduces the classical counts for n <= 9` |
| 1493 | `5beb8e91` | `Rule` | `Orbit Counting to Reduce Exhaustive Search` | `when a symmetry group G of order g acts on solutions, search only orbit representatives (canonical or lexicographically minimal under G) and recover the total by summing orbit sizes \|G\|/\|Stab\|; for 8 queens the 12 solutions up to symmetry have orbit sizes eleven 8s and one 4 giving 92` |
| 1494 | `913eefba` | `Rule` | `Parallel and Distributed Exact Counting` | `split the search tree at depth d into independent subproblems (cubes) handed to workers with work stealing; the counts add exactly (no communication beyond the final sum); cube-and-conquer for SAT instances and counting uses a lookahead solver to choose the cubes; speedup is limited by the largest cube so make cubes of size about 1/(100*workers) of the total` |
| 1495 | `9daf2942` | `Rule` | `Jacobson-Matthews Chain for Latin Squares` | `a Markov chain on Latin squares extended with improper squares (one cell with a -1 entry) connects all Latin squares of order n with each move changing at most 8 cells and has the uniform distribution on proper squares; used to sample random Latin squares and estimate their counts when exact enumeration (n >= 10) is infeasible` |


#### P16.C09 Tutte Polynomial Evaluations of K4  (leaves 1496..1503, 8 leaves)

| ord | key | kind | expression | value and counting meaning |
|---:|:---|:---|:---|:---|
| | | | **T(K4; x, y) for the complete graph on 4 vertices (6 edges)** | |
| 1496 | `dccc4bb2` | `Row` | `T(1,1)` | `16: spanning trees (Cayley 4**2)` |
| 1497 | `1b347489` | `Row` | `T(2,1)` | `38: spanning forests (acyclic edge subsets)` |
| 1498 | `54cf4731` | `Row` | `T(1,2)` | `38: connected spanning subgraphs` |
| 1499 | `0332102a` | `Row` | `T(2,2)` | `64 = 2**6: all spanning subgraphs` |
| 1500 | `ff36870c` | `Row` | `T(2,0)` | `24: acyclic orientations (equals n! for K_n)` |
| 1501 | `125ccfac` | `Row` | `T(0,2)` | `24: totally cyclic (strongly connected) orientations` |
| 1502 | `f8ca392f` | `Row` | `T(1,0)` | `6: acyclic orientations with a unique fixed source, (n-1)! for K_n` |
| 1503 | `5742745b` | `Row` | `Chromatic polynomial at q = 4: (-1)**(n-1)*q*T(1-q,0)` | `24 = 4*3*2*1 proper 4-colourings` |


# 17. REGENERATION
Rebuild `.vcomb` from `combinatorics.md` whenever the embedded SHA-256 (§16.3) changes.
