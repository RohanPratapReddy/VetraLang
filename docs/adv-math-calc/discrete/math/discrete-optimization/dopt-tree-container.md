# DISCRETE OPTIMISATION TREE CONTAINER — `DoptTree` (`$std::tree::dopt`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `discrete-optimization.md`

- **NOTE**: New **sub-namespace member** `$std::tree::dopt` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 942 entries** of [`discrete-optimization.md`](./discrete-optimization.md) (0 table rows + 942 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16561..E16568` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"discrete optimisation: integer programming, flows, matching, routing, approximation and practical fallbacks"*

```mermaid
flowchart LR
    CAT["discrete-optimization.md<br/>(942 entries)"] --> BLD["DoptTreeBuilder"] --> V[".vdopt (mmap, CRC32C)"] --> TREE["DoptTree"] --> EMIT["DoptEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **13 Parts**, **39 Chapters**, **39 Groups**, **942 Leaves** (942 rules + 0 rows), **92 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **15762 B (~15.4 KiB)**; Cold (Tier 4) = 16N: 15072 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: DoptLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: DoptBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: DoptLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vdopt` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`DoptEpochGuard`); `.vdopt` magic `"VDOPT"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16561..E16568`)
```vetra
$struct: $state_dopttree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_dopttree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_dopttree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_dopttree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_dopttree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_dopttree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_dopttree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "dopt_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dopttree_empty;
    $transition: ($from <- &$state_dopttree_empty,          $to <- &$state_dopttree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_dopttree_ingesting; }
    $transition: ($from <- &$state_dopttree_ingesting,      $to <- &$state_dopttree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_dopttree_canonicalizing; }
    $transition: ($from <- &$state_dopttree_canonicalizing, $to <- &$state_dopttree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_dopttree_phf_building; }
    $transition: ($from <- &$state_dopttree_phf_building,   $to <- &$state_dopttree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_dopttree_frozen_ready; }
    $transition: ($from <- &$state_dopttree_empty,          $to <- &$state_dopttree_mmap_readonly,  $guard <- (vdopt_opened == true))            { $current_state <- &$state_dopttree_mmap_readonly; }
    $transition: ($from <- &$state_dopttree_mmap_readonly,  $to <- &$state_dopttree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_dopttree_corrupted; }
}
$struct: DoptRuleNotFound        { u32 code <- 16561u; str error_id <- "E16561"; str head; str message; }
$struct: DoptOutsideValidity     { u32 code <- 16562u; str error_id <- "E16562"; u32 leaf; str validity_note; str message; }
$struct: DoptCatalogCorruptError { u32 code <- 16568u; str error_id <- "E16568"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { DoptLeafHot, DoptBranchRecord, DoptLeafCold,
               $state_dopttree_empty, $state_dopttree_ingesting, $state_dopttree_canonicalizing, $state_dopttree_phf_building, $state_dopttree_frozen_ready, $state_dopttree_mmap_readonly, $state_dopttree_corrupted,
               DoptRuleNotFound, DoptOutsideValidity, DoptCatalogCorruptError },
    $stmac:  { dopt_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`discrete-optimization.md`](./discrete-optimization.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **LINEAR PROGRAMMING** | 0 | 53 | 53 |
| P01.C01 | Forms and Geometry | 0 | 13 | 13 |
| P01.C02 | Duality | 13 | 28 | 15 |
| P01.C03 | Algorithms and Complexity | 28 | 53 | 25 |
| **P02** | **INTEGER PROGRAMMING** | 53 | 150 | 97 |
| P02.C01 | Formulations and Complexity | 53 | 74 | 21 |
| P02.C02 | Total Unimodularity | 74 | 90 | 16 |
| P02.C03 | Cutting Planes | 90 | 119 | 29 |
| P02.C04 | Branching and Search | 119 | 150 | 31 |
| **P03** | **NETWORK FLOWS** | 150 | 237 | 87 |
| P03.C01 | Maximum Flow Theory | 150 | 176 | 26 |
| P03.C02 | Max-Flow Algorithms | 176 | 198 | 22 |
| P03.C03 | Min-Cost Flow and Circulations | 198 | 237 | 39 |
| **P04** | **MATCHING AND ASSIGNMENT** | 237 | 329 | 92 |
| P04.C01 | Bipartite Matching Theory | 237 | 252 | 15 |
| P04.C02 | Assignment Algorithms | 252 | 267 | 15 |
| P04.C03 | Cardinality Matching Algorithms | 267 | 296 | 29 |
| P04.C04 | Stable Matching | 296 | 317 | 21 |
| P04.C05 | Matroid Intersection and Matching Generalisations | 317 | 329 | 12 |
| **P05** | **SHORTEST PATHS** | 329 | 396 | 67 |
| P05.C01 | Single Source Algorithms | 329 | 364 | 35 |
| P05.C02 | All-Pairs and Special Cases | 364 | 396 | 32 |
| **P06** | **SPANNING TREES AND MATROIDS** | 396 | 447 | 51 |
| P06.C01 | Minimum Spanning Tree | 396 | 447 | 51 |
| **P07** | **TSP AND VEHICLE ROUTING** | 447 | 525 | 78 |
| P07.C01 | Travelling Salesman Problem | 447 | 501 | 54 |
| P07.C02 | Vehicle Routing | 501 | 525 | 24 |
| **P08** | **KNAPSACK, PACKING, SCHEDULING AND COVERING** | 525 | 620 | 95 |
| P08.C01 | Knapsack Problems | 525 | 546 | 21 |
| P08.C02 | Bin Packing | 546 | 562 | 16 |
| P08.C03 | Scheduling | 562 | 594 | 32 |
| P08.C04 | Covering and Packing | 594 | 620 | 26 |
| **P09** | **SUBMODULAR OPTIMISATION** | 620 | 675 | 55 |
| P09.C01 | Submodular Functions | 620 | 675 | 55 |
| **P10** | **CONSTRAINT SATISFACTION** | 675 | 713 | 38 |
| P10.C01 | CSP Theory and Algorithms | 675 | 713 | 38 |
| **P11** | **FINITE GAMES** | 713 | 807 | 94 |
| P11.C01 | Normal Form Games | 713 | 741 | 28 |
| P11.C02 | Zero-Sum Games | 741 | 762 | 21 |
| P11.C03 | Cooperative Games | 762 | 785 | 23 |
| P11.C04 | Mechanism Design and Price of Anarchy | 785 | 807 | 22 |
| **P12** | **DYNAMIC PROGRAMMING ON DISCRETE STRUCTURES** | 807 | 845 | 38 |
| P12.C01 | Core Principles | 807 | 818 | 11 |
| P12.C02 | Classical DP Problems | 818 | 845 | 27 |
| **P13** | **FALLBACK AND APPROXIMATION METHODS: DISCRETE OPTIMISATION** | 845 | 942 | 97 |
| P13.C01 | Diagnosis and Method Selection | 845 | 851 | 6 |
| P13.C02 | LP and SDP Relaxation with Rounding | 851 | 870 | 19 |
| P13.C03 | Lagrangian Relaxation and Decomposition | 870 | 887 | 17 |
| P13.C04 | Local Search, Metaheuristics and Large Neighbourhoods | 887 | 909 | 22 |
| P13.C05 | Primal Heuristics for MIP | 909 | 920 | 11 |
| P13.C06 | Bounds, Gaps and Certification | 920 | 930 | 10 |
| P13.C07 | Parallel, GPU and Distributed Variants | 930 | 942 | 12 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `discrete-optimization.md`, 1048 lines, SHA-256 `9c49a913bc3a790c53aa493a4ef179cd06b6a5c9f5077e46e056a751b811cc32` |
| Table rows parsed | 0 |
| Rule lines parsed | 942 |
| **Leaves emitted below** | **942** |
| Source pipe-lines accounted for | 0 = 0 rows + 942 rule rows + 0 header rows + 0 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 942 of 942 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — LINEAR PROGRAMMING  (leaves 0..52)


#### P01.C01 Forms and Geometry  (leaves 0..12, 13 leaves)

> Scope: Discrete optimisation handbook: linear programming (forms, duality, complementary slackness, Farkas, simplex/ellipsoid/interior point complexities, sensitivity), integer programming (formulations, total unimodularity, integrality gaps, Chvatal-Gomory/Gomory/MIR/lift-and-project and combinatorial cuts, branch and bound/cut/price, Lagrangian and Dantzig-Wolfe/Benders decompositions, lattice methods), network flows (max-flow min-cut, augmenting-path/Dinic/push-relabel/capacity-scaling/King-Rao-Tarjan/Orlin complexities, min-cost flow, circulations, Hoffman, Gomory-Hu, multicommodity), matching and assignment (Konig, Hall, Tutte, Berge, Hungarian, Hopcroft-Karp, Edmonds blossom, stable marriage and its lattice, matroid and polymatroid intersection), shortest paths (Dijkstra, Bellman-Ford, Floyd-Warshall, Johnson, A*, bidirectional, hub labels, contraction hierarchies, k-shortest), spanning trees (Kruskal, Prim, Boruvka, Chu-Liu/Edmonds, Steiner), TSP and vehicle routing (bounds, Held-Karp, Christofides, Arora, Concorde-class cuts, Clarke-Wright, Lin-Kernighan), knapsack/bin packing/scheduling/covering/packing/clustering (complexities and approximation ratios), submodular optimisation (greedy 1-1/e, Lovasz and multilinear extensions, minimisation, matroid and knapsack constraints), constraint satisfaction, finite game theory (Nash, minimax, correlated equilibrium, Shapley value, core, nucleolus, Gale-Shapley, auctions, price of anarchy), discrete dynamic programming, and a final part of fallback and approximation methods (LP/SDP relaxation and rounding, Lagrangian relaxation, column generation, local search with guarantees, large neighbourhood search, feasibility pump, bounds and gaps, warm starts, parallel/GPU variants). Pointers by name: graph-theory (flow and matching theorems at structure level), algorithm-analysis-complexity (generic approximation ratios and NP-complete list), discrete-linear-algebra, logic (SAT/MaxSAT), combinatorics, discrete-probability, and the continuous optimisation catalogs.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `912fae82` | `Rule` | `LP Standard Form` | `min c'x subject to Ax = b, x >= 0 with A in R**(m x n); every LP converts to it by slack variables (inequality rows), splitting free variables x = x+ - x-, and negating max` |
| 1 | `a10d9233` | `Rule` | `LP Canonical Form` | `max c'x subject to Ax <= b, x >= 0; dual is min b'y subject to A'y >= c, y >= 0` |
| 2 | `20c6d864` | `Rule` | `LP Feasible Region` | `the feasible set {x : Ax <= b} is a polyhedron (finite intersection of halfspaces); bounded polyhedron = polytope = convex hull of its vertices (Minkowski-Weyl)` |
| 3 | `59841a05` | `Rule` | `Minkowski-Weyl Theorem` | `every polyhedron is P = conv(V) + cone(R) for finite V, R; V-description and H-description are equivalent but conversion can be exponential in size` |
| 4 | `3ba0372b` | `Rule` | `Basic Feasible Solution` | `x is a vertex of {Ax = b, x >= 0} iff its support columns of A are linearly independent iff x is a basic feasible solution; at most C(n,m) of them` |
| 5 | `6cd628b5` | `Rule` | `Fundamental Theorem of LP` | `if an LP in standard form is feasible and bounded then an optimal basic feasible solution exists; feasible and bounded below objective means optimum attained` |
| 6 | `42b48655` | `Rule` | `LP Trichotomy` | `every LP is exactly one of infeasible, unbounded, or has an optimal vertex (when the polyhedron has a vertex, i.e. contains no line)` |
| 7 | `66ca9ec7` | `Rule` | `Degenerate Vertex` | `a basic feasible solution with some basic variable equal to 0; several bases represent the same vertex; source of simplex stalling and cycling` |
| 8 | `b6523ddb` | `Rule` | `Helly Theorem` | `a finite family of convex sets in R**d with every d+1 intersecting has a common point; used in LP-type problem combinatorial dimension` |
| 9 | `e95a1dc4` | `Rule` | `Hirsch Conjecture Status` | `the bound (n - d) on polytope diameter is false for d >= 4 (Santos 2010, counterexample in dimension 43); polynomial Hirsch bound open; best known quasi-polynomial n**(log d + 2) (Kalai-Kleitman) and improved (Sukegawa)` |
| 10 | `938ede35` | `Rule` | `Polyhedron Dimension Formula` | `dim P = n - rank of the implicit equalities of Ax <= b; a face is the intersection with a supporting hyperplane; facets have dimension dim P - 1` |
| 11 | `322fe40f` | `Rule` | `Klee-Minty Cube` | `deformed d-cube on which Dantzig's pivot rule visits all 2**d vertices; shows exponential worst case of the simplex method for several pivot rules` |
| 12 | `0ccf07c3` | `Rule` | `Simplex Hirsch-Type Diameter Bounds` | `diameter of a 0/1 polytope is at most the dimension d (Naddef); diameter of a TU polyhedron is O(m**2 n**4 log) (Dyer-Frieze, Bonifas et al. improvements)` |


#### P01.C02 Duality  (leaves 13..27, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 13 | `a364f563` | `Rule` | `LP Duality Theorem` | `if the primal has an optimum then so does the dual and min c'x = max b'y (strong duality); both infeasible, one infeasible and one unbounded, or both optimal are the only possibilities` |
| 14 | `111438bd` | `Rule` | `Weak Duality` | `for primal-feasible x and dual-feasible y in standard pair, c'x >= b'y; gives certificates of optimality and bounds` |
| 15 | `c7291df2` | `Rule` | `Dual Construction Table` | `primal min with constraint >= gives dual variable >= 0; constraint = gives free dual variable; primal variable >= 0 gives dual constraint <=; free variable gives dual equality` |
| 16 | `13f23174` | `Rule` | `Complementary Slackness` | `feasible x, y are both optimal iff x_j*(c_j - A_j'y) = 0 for all j and y_i*(A_i x - b_i) = 0 for all i` |
| 17 | `1af996b7` | `Rule` | `Strict Complementarity Theorem` | `if both LPs are feasible there is an optimal pair with exactly one of x_j and the j-th dual slack positive for each j (Goldman-Tucker); interior point methods converge to the analytic centre of the optimal faces` |
| 18 | `dc607dbd` | `Rule` | `Farkas Lemma` | `exactly one holds: Ax = b has a solution x >= 0, or there is y with A'y >= 0 and b'y < 0` |
| 19 | `0e044857` | `Rule` | `Farkas Variant Inequalities` | `exactly one of Ax <= b solvable, or exists y >= 0 with A'y = 0 and b'y < 0` |
| 20 | `f4ac1f9a` | `Rule` | `Gordan Theorem` | `exactly one of: Ax < 0 has a solution, or A'y = 0, y >= 0, y != 0 has a solution` |
| 21 | `fdad7770` | `Rule` | `Motzkin Transposition Theorem` | `general alternative theorem for mixed strict and weak inequality systems; implies Farkas, Gordan and Stiemke` |
| 22 | `2c287d39` | `Rule` | `Stiemke Theorem` | `exactly one of: Ax = 0 with x > 0 has a solution, or A'y >= 0 with A'y != 0 has a solution` |
| 23 | `6a40cf16` | `Rule` | `Dual Simplex Meaning` | `the dual simplex method keeps dual feasibility and drives primal infeasibility to zero; standard re-optimisation after adding a cut or changing b` |
| 24 | `7695e6bf` | `Rule` | `Shadow Price: optimal dual y_i = partial of the optimal value with respect to b_i where the optimal basis is nondegenerate; the value function b` | `z(b) is piecewise linear convex (min) in b` |
| 25 | `d355e942` | `Rule` | `Sensitivity Ranging` | `with optimal basis B, reduced cost c_N - c_B B**-1 N >= 0 stays optimal for c ranges; B**-1 b >= 0 stays feasible for b ranges; ranges are intervals computed per component` |
| 26 | `f5b62a62` | `Rule` | `Parametric Cost LP` | `z(lambda) = min (c + lambda d)'x is concave piecewise linear in lambda; number of breakpoints can be exponential for shortest path (Carstensen) and n**(log n) for general LP families` |
| 27 | `d060173e` | `Rule` | `Minimax from LP Duality` | `von Neumann minimax theorem for matrix games is equivalent to LP strong duality; see the game theory part` |


#### P01.C03 Algorithms and Complexity  (leaves 28..52, 25 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 28 | `728ba536` | `Rule` | `Simplex Method Pivot Step` | `choose entering j with negative reduced cost, ratio test min over rows with positive entries of B**-1 b / B**-1 A_j, update the basis; revised simplex costs O(m**2) with product-form or LU updates per iteration` |
| 29 | `5f450f6e` | `Rule` | `Simplex Pivot Rules` | `Dantzig largest coefficient, steepest edge (price by norm of the edge direction), devex (approximate reference framework), Bland smallest index (cycle-free, slow); dual steepest edge is the default in modern dual simplex` |
| 30 | `397639c2` | `Rule` | `Bland Rule` | `with the smallest-index rule for both entering and leaving variable the simplex method never cycles` |
| 31 | `f3100d7b` | `Rule` | `Lexicographic Rule` | `choose leaving row by lexicographically smallest row of [B**-1 b, B**-1]; prevents cycling; equals perturbation b + (eps, eps**2, ..)` |
| 32 | `043f1b3e` | `Rule` | `Simplex Smoothed Complexity` | `expected number of pivots is polynomial under Gaussian perturbation of the data (Spielman-Teng 2004, O(n**86 sigma**-30) improved to O(d**(5/2) log n over sigma) by Dadush-Huiberts and then Huiberts et al.); average case under rotational symmetry is polynomial (Borgwardt, Smale)` |
| 33 | `3e3b9a66` | `Rule` | `Simplex Practical Iteration Count` | `typically between 2m and 3m pivots on real instances; dual simplex with bound flipping ratio test and presolve is the workhorse` |
| 34 | `bab1e433` | `Rule` | `Ellipsoid Method` | `Khachiyan 1979; polynomial O(n**2 L) iterations with O(n**2) arithmetic each, total about O(n**4 L) with L the bit size; proves LP in P but is impractical` |
| 35 | `23e745cf` | `Rule` | `Karmarkar Interior Point` | `projective method with O(n L) iterations and O(n**3.5 L) arithmetic; basis of modern barrier methods` |
| 36 | `a45b6de9` | `Rule` | `Primal-Dual Path Following` | `Newton on the perturbed KKT system XSe = mu e with mu reduced by factor (1 - 1/sqrt(n)) gives O(sqrt(n) L) iterations; each iteration solves a normal-equation system A D A' dy = r` |
| 37 | `1059ae63` | `Rule` | `Mehrotra Predictor-Corrector` | `practical interior point step: affine predictor, adaptive centring sigma = (mu_aff/mu)**3, second-order corrector; typically 20-60 iterations independent of size` |
| 38 | `d8b7976c` | `Rule` | `Interior Point Cost` | `per iteration a sparse Cholesky of A D A' (cost depends on fill; 3D-like structure O(n**2)); crossover to a basic solution via pivoting recovers a vertex` |
| 39 | `1c6fecfe` | `Rule` | `Homogeneous Self-Dual Embedding` | `embeds LP in a self-dual feasible problem so infeasibility and unboundedness are detected from the limit (Ye-Todd-Mizuno, used by MOSEK and Clarabel)` |
| 40 | `0ee7b8c8` | `Rule` | `LP Current Theoretical Bound` | `LP solvable in O~(n**omega) time for omega the matrix multiplication exponent (Cohen-Lee-Song 2019, Jiang et al.), O~(n**2.37) for dense square instances; Lee-Sidford O~(sqrt(rank)) linear systems` |
| 41 | `ff4780ad` | `Rule` | `Strongly Polynomial LP Status` | `whether LP admits an algorithm with running time polynomial in n and m only (Smale's 9th problem) is open; Tardos gives time independent of b and c for combinatorial matrices; Megiddo and Seidel solve fixed dimension d in O(d! m) expected (Seidel) and O(2**(2**d) m) deterministic (Megiddo)` |
| 42 | `dc12076f` | `Rule` | `Seidel Randomised LP` | `incremental randomised algorithm for d variables and m constraints with expected time O(d! m); Clarkson/Matousek-Sharir-Welzl give O(d**2 m + e**(O(sqrt(d log d)))) subexponential` |
| 43 | `d21714c8` | `Rule` | `LP-Type Problems` | `problems with monotonicity and locality (smallest enclosing ball, polytope distance) solved in expected time O(delta m + e**(O(sqrt(delta log delta)))) by Matousek-Sharir-Welzl, delta the combinatorial dimension` |
| 44 | `214b0cf7` | `Rule` | `Presolve Reductions` | `remove empty/singleton rows and fixed columns, tighten bounds by activity, dual fixing, dominated columns, aggregate doubletons, coefficient tightening; can shrink real models by 20-60 percent` |
| 45 | `83ebc0c0` | `Rule` | `First-Order LP Solvers` | `PDLP (primal-dual hybrid gradient with restarts, adaptive step, diagonal preconditioning); iteration is matrix-vector products only, linear convergence with Hoffman-constant rate under restarts (Applegate et al. 2021)` |
| 46 | `40a5ef78` | `Rule` | `Hoffman Bound` | `for a feasible polyhedron there is H(A) with dist(x, P) <= H * \|\|(Ax - b)+\|\|; controls sharpness constants of first-order LP methods` |
| 47 | `e64db0c2` | `Rule` | `LP Bit-Size Bound` | `vertices of {Ax <= b} with integer data have coordinates that are ratios of subdeterminants bounded by (n * max\|a\|)**n; encoding length L polynomial` |
| 48 | `dfc7b5a5` | `Rule` | `Cramer Bound for Vertices` | `coordinates of a basic solution are det(B_j)/det(B), with \|det\| <= Hadamard bound prod of column norms` |
| 49 | `98a604d8` | `Rule` | `LP Rank Formulas` | `number of vertices of a polytope with m facets in R**d is at most O(m**floor(d/2)) (Upper Bound Theorem, McMullen), attained by cyclic polytopes` |
| 50 | `e3c4bd85` | `Rule` | `Network Simplex` | `specialisation of the simplex method to flows where bases are spanning trees; pivots cost O(n) per iteration with strongly feasible trees; polynomial variants (Orlin) O(n**2 m log(nC))` |
| 51 | `204e8efd` | `Rule` | `Total Dual Integrality` | `system Ax <= b is TDI if for every integer c with finite optimum the dual has an integer optimal solution; TDI with integer b implies P integral (Edmonds-Giles)` |
| 52 | `c4714a81` | `Rule` | `Integer Decomposition Property` | `P has IDP if every integer point of kP is a sum of k integer points of P; TU polyhedra have it (Baum-Trotter)` |


### Part P02 — INTEGER PROGRAMMING  (leaves 53..149)


#### P02.C01 Formulations and Complexity  (leaves 53..73, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 53 | `9ab4c496` | `Rule` | `ILP General Form` | `min c'x subject to Ax <= b, x in Z**n; MILP allows some continuous coordinates; 0-1 programming has x in {0,1}**n` |
| 54 | `5d34c23b` | `Rule` | `ILP NP-Hardness` | `0-1 integer programming feasibility is NP-complete (Karp 1972); ILP is in NP (Papadimitriou 1981 bounds solution size by polynomial bits)` |
| 55 | `6bf5536a` | `Rule` | `ILP Fixed Dimension` | `ILP with n variables is solvable in time n**O(n) * poly(L) (Lenstra 1983, Kannan, Frank-Tardos); improved to n**n * 2**O(n) by Reis-Rothvoss (log n)**O(n)` |
| 56 | `a8178ecb` | `Rule` | `Lenstra Algorithm` | `find in the polytope a lattice-width-small direction by LLL/Korkine-Zolotarev reduction and branch on hyperplanes; flatness theorem bounds the width of lattice-free convex bodies by O(n**(4/3) polylog n)` |
| 57 | `bcca008f` | `Rule` | `Flatness Theorem` | `a convex body K in R**n with no integer point has lattice width at most Flt(n) = O(n**(4/3) polylog n) (Rudelson, Banaszczyk-Litvak-Pajor-Szarek); lower bound Omega(n)` |
| 58 | `26b7b5bb` | `Rule` | `Integer Programming Gap Types` | `integrality gap = z_IP / z_LP (min), worst case over instances; tight values: vertex cover 2, set cover ln n, metric TSP subtour LP between 4/3 and 3/2` |
| 59 | `f92e27d6` | `Rule` | `Proximity Theorem Cook et al` | `for A with max subdeterminant Delta an optimal integer solution lies within n*Delta (infinity-norm) of some LP optimum (Cook-Gerards-Schrijver-Tardos 1986)` |
| 60 | `4f537e73` | `Rule` | `Eisenbrand-Weismantel Proximity` | `ILP in standard form with \|\|A\|\|_inf <= Delta has an integer optimum within l1 distance m*(2*m*Delta+1)**m of an LP vertex; leads to ILP in (m*Delta)**O(m) + O(n) via Steinitz` |
| 61 | `0bb3b63d` | `Rule` | `Steinitz Lemma` | `vectors v_1..v_n in R**d with sum zero and norm <= 1 can be reordered so every prefix sum has norm <= d; used for proximity and dynamic programming over columns` |
| 62 | `9849a2ed` | `Rule` | `Big-M Formulation` | `x <= M*y with y in {0,1} models fixed-charge/indicator logic; tight M is crucial, weak M gives bad LP bounds and numerical issues` |
| 63 | `556bce05` | `Rule` | `Disjunctive Formulation` | `union of polytopes conv(P_1 union P_2) has extended formulation x = x1 + x2, lambda*, with size linear in the pieces (Balas)` |
| 64 | `436b8c40` | `Rule` | `Fixed-Charge Network Design` | `min sum f_e y_e + c_e x_e, x_e <= u_e y_e; flow cover inequalities strengthen the LP bound` |
| 65 | `59f9aab1` | `Rule` | `Uncapacitated Facility Location` | `min sum f_i y_i + sum c_ij x_ij, sum_i x_ij = 1, x_ij <= y_i; metric case has 1.488-approximation (Li) and hardness 1.463 (Guha-Khuller)` |
| 66 | `b3773922` | `Rule` | `Set Covering Formulation` | `min sum c_j x_j subject to sum over j containing i of x_j >= 1; matrix has 0/1 entries; balanced matrices have integral polytopes` |
| 67 | `22da65f3` | `Rule` | `Set Packing and Partitioning Formulation` | `max or min sum c_j x_j with <=1 or =1 rows; perfect matrix/clique constraints give stronger formulations` |
| 68 | `418bcc14` | `Rule` | `Assignment Formulation` | `x_ij in {0,1}, row and column sums 1; LP relaxation integral (Birkhoff-von Neumann)` |
| 69 | `d17c567b` | `Rule` | `MTZ Subtour Elimination` | `u_i - u_j + n x_ij <= n-1 for i, j >= 2, with 1 <= u_i <= n-1; compact formulation, weak LP bound compared with DFJ exponential constraints` |
| 70 | `a58c408d` | `Rule` | `Piecewise Linear Modelling` | `SOS2, incremental and logarithmic (Gray code) formulations use O(log k) binaries for k breakpoints` |
| 71 | `c9972e68` | `Rule` | `Indicator and Logical Constraints: x` | `y as x <= y; OR of k as sum >= 1; XOR parity needs auxiliary integer variables` |
| 72 | `2dbddf2f` | `Rule` | `Symmetry in ILP` | `orbitopes, orbital fixing and isomorphism pruning remove symmetric nodes; ILP with many equivalent assignments (graph colouring) benefits strongly` |
| 73 | `71fbb06b` | `Rule` | `Lattice Methods for ILP` | `Lagarias-Odlyzko and Brickell-Lagarias reduce low-density subset-sum to shortest vectors; density below 0.9408 solvable with an SVP oracle` |


#### P02.C02 Total Unimodularity  (leaves 74..89, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 74 | `8fe2e23b` | `Rule` | `Totally Unimodular Matrix` | `every square submatrix has determinant in {0, 1, -1}; entries then are in {0, 1, -1}` |
| 75 | `914f87e2` | `Rule` | `Hoffman-Kruskal Theorem` | `A is TU iff {x : Ax <= b, x >= 0} is integral for every integral b` |
| 76 | `efa291c9` | `Rule` | `TU Closure Operations` | `TU preserved by transpose, negating a row or column, appending identity column, deleting a row or column, pivoting on a nonzero entry, duplicating rows or columns` |
| 77 | `83f8d982` | `Rule` | `Network Matrix Example` | `node-arc incidence matrix of a directed graph is TU; interval matrices (consecutive ones in columns) are TU` |
| 78 | `8993e772` | `Rule` | `Ghouila-Houri Characterisation` | `A is TU iff every subset R of rows splits into R1 and R2 with the row-sum vector difference in {0, 1, -1}**n` |
| 79 | `7fa564d5` | `Rule` | `Incidence Matrix of Bipartite Graph` | `bipartite graph vertex-edge incidence matrix is TU; an undirected graph's is TU iff it is bipartite` |
| 80 | `6faa0fd6` | `Rule` | `Seymour Decomposition Theorem` | `every TU matrix is obtained from network matrices, transposed network matrices and the 5x5 and 5x7 special matrices by 1-, 2- and 3-sums; recognition in polynomial time` |
| 81 | `d44254b9` | `Rule` | `TU Recognition` | `Truemper and Seymour give polynomial algorithm; Walter-Truemper O(n+m)**3` |
| 82 | `c5d09556` | `Rule` | `Unimodular Matrix Contrast` | `unimodular (all max-rank minors in {0, +-1}) differs from TU; used for integral polyhedra in standard form` |
| 83 | `739feeb4` | `Rule` | `Balanced Matrix` | `0/1 matrix with no odd cycle submatrix (row/column sum 2) is balanced; set packing and set covering polytopes are integral for balanced matrices (Berge, Fulkerson-Hoffman-Oppenheim)` |
| 84 | `e73a32dd` | `Rule` | `Perfect Matrix and Clique Constraints` | `a 0/1 matrix is perfect iff the set packing polytope equals the clique-constraint polytope; perfect graphs (Strong Perfect Graph Theorem) give polynomial weighted stable set via the theta function` |
| 85 | `1e202e57` | `Rule` | `Ideal Clutter` | `a clutter is ideal if its blocker-covering polyhedron is integral; Lehman theorem characterises minimally non-ideal clutters` |
| 86 | `24a0f592` | `Rule` | `Mengerian Clutter` | `set covering system is TDI in the max-flow min-cut sense; Seymour conjectured max-flow min-cut property for binary clutters iff no Q6 minor (proved case Seymour 1977 for matroids)` |
| 87 | `d9fa75f2` | `Rule` | `Edmonds-Giles Theorem` | `for a submodular intersecting function system on a directed graph, the dual of the flow-like cut system is TDI; gives Lucchesi-Younger theorem on dijoins` |
| 88 | `ad7f3357` | `Rule` | `Lucchesi-Younger Theorem` | `in a digraph, the minimum size of a dijoin equals the maximum number of disjoint directed cuts` |
| 89 | `e87a4eb7` | `Rule` | `Woodall Conjecture` | `min size of dicut equals the max number of disjoint dijoins; open (planar case known by Lucchesi-Younger duality)` |


#### P02.C03 Cutting Planes  (leaves 90..118, 29 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 90 | `c70ccd45` | `Rule` | `Valid Inequality and Cut` | `an inequality satisfied by all integer feasible points; a cut additionally violated by the current fractional LP optimum` |
| 91 | `8eec7c8c` | `Rule` | `Chvatal-Gomory Cut` | `for u >= 0, (u'A) x <= floor(u'b) is valid for integer x when u'A is integer; one round gives the first CG closure` |
| 92 | `16412a76` | `Rule` | `Chvatal Rank` | `number of CG rounds to reach conv(P_I); polytope-dependent, finite for rational polyhedra (Chvatal 1973); can be as large as Omega(n) even for 0/1 polytopes in dimension n (Eisenbrand-Schulz O(n**2 log n) upper bound)` |
| 93 | `915cb01e` | `Rule` | `CG Closure Polyhedral` | `the CG closure of a rational polyhedron is a rational polyhedron (Schrijver 1980)` |
| 94 | `2d022df3` | `Rule` | `Gomory Fractional Cut` | `from a tableau row x_i + sum a_ij x_j = b_i with fractional b_i, sum frac(a_ij) x_j >= frac(b_i); finite convergence with lexicographic dual simplex (Gomory 1958)` |
| 95 | `930bb22a` | `Rule` | `Gomory Mixed-Integer Cut` | `for row x_B + sum a_j x_j = b, f0 = frac(b): sum_{j int, f_j<=f0} f_j/f0 x_j + sum_{j int, f_j>f0} (1-f_j)/(1-f0) x_j + sum_{j cont, a_j>0} a_j/f0 x_j - sum_{j cont, a_j<0} a_j/(1-f0) x_j >= 1` |
| 96 | `ca695546` | `Rule` | `Mixed Integer Rounding Cut` | `for the set sum a_j x_j + s >= b with x integer and s >= 0, f = frac(b), f_j = frac(a_j): sum (floor(a_j) + (f_j - f)+/(1 - f)) x_j + s/(1 - f) >= ceil(b); equivalent to the GMI cut on tableau rows (Nemhauser-Wolsey)` |
| 97 | `37370281` | `Rule` | `Split Cut` | `cut from disjunction (pi'x <= pi0) or (pi'x >= pi0 + 1) with integer pi; GMI, MIR, lift-and-project are split cuts; split rank can be infinite for mixed-integer sets (Cook-Kannan-Schrijver)` |
| 98 | `c43e56e8` | `Rule` | `Intersection Cut` | `from a lattice-free convex set S containing the LP vertex in its interior and the cone from the vertex; Balas 1971; multi-row cuts via maximal lattice-free sets (Basu-Conforti-Cornuejols-Zambelli)` |
| 99 | `4522f7e8` | `Rule` | `Lift-and-Project` | `Balas-Ceria-Cornuejols cut from the disjunction x_j = 0 or x_j = 1 solved by a cut-generating LP of double size` |
| 100 | `8758d5aa` | `Rule` | `Lovasz-Schrijver Operators` | `N(K) and N+(K) lift-and-project hierarchies; n rounds give conv(P_I) for 0/1; N+ includes semidefinite constraints` |
| 101 | `62273339` | `Rule` | `Sherali-Adams Hierarchy` | `level-t relaxation with all products of t variables; level n is the integer hull; size n**O(t) variables` |
| 102 | `1a29cd3d` | `Rule` | `Lasserre Hierarchy` | `sum-of-squares moment relaxations, level t is a semidefinite program of size n**O(t); level n exact; gives subexponential approximations for Unique Games-type instances` |
| 103 | `5d75c491` | `Rule` | `Disjunctive Rank` | `Balas-Ceria-Cornuejols: n rounds of disjunctive cuts on binary variables yield conv(P_I)` |
| 104 | `e572bbcb` | `Rule` | `Cover Inequality` | `for knapsack sum a_j x_j <= b and a minimal cover C (sum_C a_j > b): sum_{j in C} x_j <= \|C\| - 1` |
| 105 | `83ec7ba3` | `Rule` | `Lifted Cover Inequality` | `sequential or simultaneous lifting extends a cover inequality to coefficients on variables outside C; extended cover uses x_j for j with a_j >= max_C a` |
| 106 | `978a5685` | `Rule` | `Clique Inequality` | `for stable set, sum over a clique of x_v <= 1; odd-cycle inequality sum_C x <= (\|C\|-1)/2; Padberg 1973 lifting and facet conditions` |
| 107 | `03096548` | `Rule` | `Odd Hole and Antihole Inequalities` | `odd hole C gives sum_C x_v <= (\|C\|-1)/2; antihole gives sum <= 2; facet-defining under lifting` |
| 108 | `2d23c465` | `Rule` | `Blossom Inequality` | `for matching, x(E(S)) <= (\|S\|-1)/2 for odd S; Edmonds' matching polytope = degree constraints plus blossom inequalities` |
| 109 | `84214697` | `Rule` | `Comb Inequality` | `Chvatal comb with handle H and odd teeth T_1..T_k (k odd): x(delta(H)) + sum x(delta(T_i)) >= 3k+1; valid for TSP; generalised by clique-tree and bipartition inequalities` |
| 110 | `61928f1f` | `Rule` | `Subtour Elimination Constraint` | `for TSP, x(delta(S)) >= 2 for all nonempty proper S; separation by min cut in O(n**3) via Gomory-Hu or Stoer-Wagner` |
| 111 | `2c76fe2b` | `Rule` | `Path and Cut Cover Inequalities` | `capacitated network design metric inequalities; separation by multicommodity flow LP (Japanese theorem / Iri, Onaga-Kakusho metric)` |
| 112 | `1037606d` | `Rule` | `Zero-Half Cut` | `CG cut with multipliers in {0, 1/2}; separation NP-hard (Caprara-Fischetti); heuristics via GF(2) elimination` |
| 113 | `2bd4a2cd` | `Rule` | `Multi-Row and Cut Closure Effectiveness` | `GMI cuts close roughly 20-30 percent of the root gap in MIPLIB-style sets; about 5-10 rounds of mixed cut families are typical in solvers` |
| 114 | `dddd82d8` | `Rule` | `Cut Management` | `parallelism filter (cos angle < 0.99 or similar), efficacy (violation over norm), sparsity, numerical safety (dynamism ratio < 1e6); aging and pool removal` |
| 115 | `3ea2d22d` | `Rule` | `Facet and Strength Notion` | `valid inequality is facet-defining iff it is satisfied with equality by dim P affinely independent points; strong cuts are facets` |
| 116 | `c3fc0752` | `Rule` | `Polyhedral Combinatorics Routine` | `prove facet via dimension count plus tight points; prove validity via CG derivation or combinatorial argument; lift to larger instance via sequence independent lifting` |
| 117 | `66fd6130` | `Rule` | `Gomory Corner Relaxation` | `group relaxation obtained by dropping nonnegativity of basic variables; master cyclic group polyhedron P(G, r) facets by Gomory-Johnson subadditive functions` |
| 118 | `db72ac73` | `Rule` | `Gomory-Johnson Infinite Group` | `minimal valid functions are subadditive with symmetry pi(x)+pi(r-x)=1; extreme functions include the Gomory function and the two-slope fill-in; Dey-Richard-Li-Miller study` |


#### P02.C04 Branching and Search  (leaves 119..149, 31 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 119 | `9d1b3e75` | `Rule` | `Branch and Bound Scheme` | `solve LP relaxation; if fractional pick x_j and create x_j <= floor(v) and x_j >= ceil(v) children; prune by bound, infeasibility or integrality; correct since union covers all integers` |
| 120 | `5795c708` | `Rule` | `Node Selection Strategies` | `best-first minimises node count for given branching; depth-first saves memory and finds incumbents; best-estimate and hybrid with plunging common` |
| 121 | `dbb4da42` | `Rule` | `Branching Rules` | `most-fractional (weak), pseudo-cost (history of objective change per unit), strong branching (solve LPs for candidates), reliability branching (strong branching until pseudo-costs reliable, Achterberg-Koch-Martin), hybrid with inference/conflict scores` |
| 122 | `6a3792bf` | `Rule` | `Strong Branching Cost` | `with k candidates and lookahead t simplex iterations costs about k*t pivots per node; reduces tree size by typically 3-10 times on hard sets` |
| 123 | `a34750bf` | `Rule` | `Full Strong Branching Optimality` | `for the smallest tree among single-variable branching; tree sizes with strong branching are within polylog factors of optimal for some families (Dey-Dubey-Molinaro 2021 statement for set covering)` |
| 124 | `b3d523de` | `Rule` | `Branch and Cut` | `add cut rounds at nodes; cuts locally valid or globally valid; root node does 90 percent of cuts` |
| 125 | `293cfeb7` | `Rule` | `Branch and Price` | `column generation at each node with branching that respects the pricing problem (Ryan-Foster for set partitioning, arc-flow branching); Barnhart et al. 1998` |
| 126 | `8fd9e7f7` | `Rule` | `Ryan-Foster Branching` | `for set partitioning, choose rows r and s and branch on whether they are covered by the same column; keeps pricing a standard shortest path with side constraint` |
| 127 | `f1f4d4d1` | `Rule` | `Reduced Cost Fixing` | `if z_LP + reduced cost_j * (u_j - l_j) > incumbent then fix x_j at its bound; valid at any node` |
| 128 | `55b57971` | `Rule` | `Conflict Analysis` | `infeasible or bound-exceeding nodes generate conflict constraints (nogoods) using implication graph as in SAT; learned constraints prune later nodes (Achterberg 2007)` |
| 129 | `2047f112` | `Rule` | `Knapsack-Cover Probing` | `probing sets x_j to 0 and 1 to derive implications, clique tables and fixings; clique table also used in conflict graphs` |
| 130 | `dace8ea6` | `Rule` | `Orbital Branching` | `branching on orbits of variables under the symmetry group of the node problem (Ostrowski-Linderoth-Rossi-Smriglio)` |
| 131 | `378b5ce9` | `Rule` | `Special Ordered Set Branching` | `SOS1/SOS2 branch on sets of variables instead of single ones; essential for piecewise linear models` |
| 132 | `42e1c22a` | `Rule` | `GUB and Disjunction Branching` | `general upper bound branching splits a set sum x_j = 1 into two halves; Ryan-Foster is its relative` |
| 133 | `3ef4e731` | `Rule` | `Branch and Bound Tree Size Models` | `with random binary branching and depth d the tree has up to 2**d nodes; the Knuth estimator samples random root-to-leaf paths and averages product of fan-outs (unbiased)` |
| 134 | `3c811ba3` | `Rule` | `Knuth Tree-Size Estimator` | `unbiased estimate of tree size from probes: sum over depths of product of branching factors; used to predict B&B effort` |
| 135 | `8f375ea4` | `Rule` | `Primal Heuristics in MIP` | `rounding, diving, RINS (relaxation induced neighbourhood), local branching, feasibility pump; see fallback part` |
| 136 | `1071f867` | `Rule` | `Local Branching Constraint` | `sum_{j in S} (1 - x_j) + sum_{j not in S} x_j <= k around a reference solution, adding a Hamming ball to B&B (Fischetti-Lodi)` |
| 137 | `42baf4dc` | `Rule` | `Optimality Gap Definition` | `gap = (z_incumbent - z_bound) / \|z_incumbent\| (relative), solver stops at default 1e-4 or 1e-6` |
| 138 | `16afd11e` | `Rule` | `MIP Presolve Techniques` | `bound tightening, coefficient tightening, probing, implied integer detection, dual reductions, clique merging, symmetry detection` |
| 139 | `3f9e2c1a` | `Rule` | `MIP Solver Performance Variability` | `random seeds change running time by factors of 10 or more on hard sets (performance variability, Lodi-Tramontani); evaluate with geometric means over seeds` |
| 140 | `f4c8492f` | `Rule` | `MIPLIB Benchmark` | `MIPLIB 2017 collection of 1065 instances, 240 benchmark set; instance sets by difficulty (easy/hard/open) with solver-independent status` |
| 141 | `c12b660e` | `Rule` | `Lazy Constraints and Callbacks` | `separation inside B&B at integer nodes (lazy), user cuts at fractional nodes; used for SEC in TSP and Benders feasibility cuts` |
| 142 | `21dad191` | `Rule` | `Benders Decomposition` | `split variables x (complicating), y: master min c'x + eta, subproblem LP for fixed x gives optimality cuts eta >= u'(b - Bx) and feasibility cuts from extreme rays; converges finitely` |
| 143 | `0a55575c` | `Rule` | `Combinatorial Benders` | `logic-based cuts on indicator variables (Codato-Fischetti) for big-M models` |
| 144 | `90f7c787` | `Rule` | `Dantzig-Wolfe Decomposition` | `reformulate in terms of extreme points and rays of a substructure polyhedron; restricted master LP with duals pi, mu; reduced cost c_j - pi' A_j - mu of columns found by pricing` |
| 145 | `8d3afe64` | `Rule` | `Dantzig-Wolfe Bound Theorem` | `z_DW = min over conv(X) intersect Ax = b of c'x, equal to the Lagrangian dual bound; at least as strong as LP bound, equal only if X has the integrality property` |
| 146 | `91946723` | `Rule` | `Lagrangian Dual Bound` | `L(u) = min over x in X of c'x + u'(b - Ax), concave piecewise linear in u; max_u L(u) = min c'x over conv(X) intersect {Ax = b} (Geoffrion); integrality property means no gain over LP` |
| 147 | `e4c3e011` | `Rule` | `Subgradient Method for Lagrangian` | `u_(k+1) = u_k + t_k (b - A x_k) with Polyak step t_k = lambda (z_UB - L(u_k)) / \|\|g_k\|\|**2, lambda in (0, 2]; converges at O(1/eps**2) iterations; slow in practice` |
| 148 | `59549f12` | `Rule` | `Bundle and Volume Algorithms` | `proximal bundle methods stabilise Lagrangian dual; volume algorithm of Barahona-Anbil gives primal estimates by averaging` |
| 149 | `8b88ece5` | `Rule` | `Column Generation Tailing-Off` | `LP value converges slowly near optimum; stabilisation (dual boxes, smoothing, in-out) reduces iterations 2 to 10 times` |


### Part P03 — NETWORK FLOWS  (leaves 150..236)


#### P03.C01 Maximum Flow Theory  (leaves 150..175, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 150 | `c2291e30` | `Rule` | `Flow Network Definition` | `directed graph G=(V,E) with capacities u(e) >= 0, source s, sink t; flow f satisfies 0 <= f <= u and conservation at v not in {s,t}; value \|f\| = net outflow of s` |
| 151 | `ce536c93` | `Rule` | `Max-Flow Min-Cut Theorem` | `max value of an s-t flow equals min capacity of an s-t cut (Ford-Fulkerson 1956, Elias-Feinstein-Shannon); machine-checked on random 6-node networks` |
| 152 | `08c779b8` | `Rule` | `Flow Decomposition Theorem` | `any s-t flow decomposes into at most m path and cycle flows (paths from s to t and cycles); acyclic flows decompose into at most m-n+2 paths` |
| 153 | `585fa44b` | `Rule` | `Integral Flow Theorem` | `with integer capacities there is an integral maximum flow; follows from TU of the incidence matrix` |
| 154 | `2f2bb3fe` | `Rule` | `Residual Graph` | `edges with residual capacity u(e) - f(e) forward and f(e) backward; f is maximum iff no s-t path exists in the residual graph` |
| 155 | `cff612d6` | `Rule` | `Min Cut from Residual Graph` | `S = vertices reachable from s in the residual graph of a max flow gives a minimum cut` |
| 156 | `84195826` | `Rule` | `Cut Uniqueness and Lattice` | `min cuts form a distributive lattice under union and intersection (Picard-Queyranne); minimum cuts closest to s and to t are computed by two reachability searches` |
| 157 | `fa436e63` | `Rule` | `Circulation Theorem Hoffman` | `feasible circulation with lower bounds l and upper bounds u exists iff for every vertex set S, l(into S) <= u(out of S)` |
| 158 | `9bef2cf1` | `Rule` | `Supply-Demand Theorem Gale` | `supplies exist feasible iff for every S the demand in S is at most supply plus capacity into S` |
| 159 | `85f5e94e` | `Rule` | `Max-Flow Dual LP` | `maximise sum f(s,v) subject to conservation, capacity; dual minimise sum u(e) d(e) with potentials p(s)=1, p(t)=0 and d(u,v) >= p(u) - p(v)` |
| 160 | `d4ea4dfa` | `Rule` | `Menger Theorem Edge Form` | `max number of edge-disjoint s-t paths equals min number of edges whose removal separates s from t (unit capacities)` |
| 161 | `f7631a0d` | `Rule` | `Menger Theorem Vertex Form` | `max number of internally vertex-disjoint s-t paths equals min size of an s-t vertex separator (non-adjacent s, t); implemented by vertex splitting` |
| 162 | `3e4150a2` | `Rule` | `Fan Lemma` | `in a k-connected graph a vertex and any k-subset have k paths sharing only the vertex; consequence of Menger` |
| 163 | `3a7788a3` | `Rule` | `Konig-Egervary via Flow` | `in bipartite graphs max matching equals min vertex cover (unit capacity flow with source and sink attached)` |
| 164 | `bae231aa` | `Rule` | `Path Packing with Lengths` | `min-cost k disjoint paths found by k augmentations in successive shortest path; Suurballe algorithm for two disjoint paths in O(m log n)` |
| 165 | `08097a58` | `Rule` | `Max-Flow on Planar Graphs` | `s-t max flow equals shortest dual path (undirected planar, Hassin); O(n log n) by Borradaile-Klein; O(n log n) for directed (Erickson, Borradaile-Klein 2009)` |
| 166 | `0faa3652` | `Rule` | `Gomory-Hu Tree` | `for undirected graph, a tree T on V such that the min u-v cut equals min edge weight on the u-v path of T; constructed with n-1 max-flow computations (Gomory-Hu 1961); Gusfield without contraction; Abboud et al. almost-linear 2023` |
| 167 | `62d5cfda` | `Rule` | `Global Min Cut Karger` | `random edge contraction until two vertices remain succeeds with probability at least 2/(n(n-1)); O(n**2 log n) contractions with Karger-Stein recursion give O(n**2 log**3 n) total` |
| 168 | `a34fbdb2` | `Rule` | `Stoer-Wagner Algorithm` | `deterministic global min cut by maximum adjacency ordering in O(nm + n**2 log n)` |
| 169 | `4a5b8547` | `Rule` | `Karger Near-Linear Min Cut` | `randomised O(m log**3 n) via tree packing (Karger 2000); deterministic near-linear for simple graphs (Kawarabayashi-Thorup)` |
| 170 | `25c6664e` | `Rule` | `Number of Min Cuts` | `an undirected graph has at most C(n,2) minimum cuts and at most O(n**(2 alpha)) alpha-approximate cuts (Karger)` |
| 171 | `751d1701` | `Rule` | `Steiner Cut Packing Nash-Williams` | `a 2k-edge-connected graph has k edge-disjoint spanning trees iff partition condition: for each partition of V into p parts, at least k(p-1) crossing edges (Nash-Williams-Tutte)` |
| 172 | `9073abbe` | `Rule` | `Edmonds Arborescence Packing` | `in a digraph with root r the max number of edge-disjoint spanning r-arborescences equals the min in-degree-cut min over S containing no r of d_in(S)` |
| 173 | `3ad8b9d8` | `Rule` | `Max-Flow Applications Reduction Table` | `bipartite matching, project selection (closure), image segmentation, baseball elimination, survey design, airline scheduling, and densest subgraph reduce to flows` |
| 174 | `40b390df` | `Rule` | `Project Selection Problem` | `max-weight closure of a precedence digraph equals sum of positive weights minus min cut in the network with s->v (w>0), v->t (w<0), infinite precedence edges` |
| 175 | `f8646a80` | `Rule` | `Densest Subgraph by Flow` | `Goldberg 1984, binary search on density g with a min cut network; Charikar greedy peeling gives 1/2-approximation, LP is exact` |


#### P03.C02 Max-Flow Algorithms  (leaves 176..197, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 176 | `a032f9d9` | `Rule` | `Ford-Fulkerson Method` | `augment along any path; with integer capacities runs O(m \|f*\|) augmentations; may fail to terminate with irrational capacities (Zwick example)` |
| 177 | `aa16c095` | `Rule` | `Edmonds-Karp Algorithm` | `shortest augmenting path by BFS; at most O(nm) augmentations, O(n m**2) total; each edge critical at most n/2 times` |
| 178 | `f89accf5` | `Rule` | `Dinic Algorithm` | `blocking flows on level graphs; at most n-1 phases, each O(nm) with DFS and current-arc pointers, total O(n**2 m); unit capacity O(m min(n**(2/3), m**(1/2))); bipartite unit O(m sqrt n)` |
| 179 | `29f50f2e` | `Rule` | `Dinic with Dynamic Trees` | `O(nm log n) via Sleator-Tarjan link-cut trees` |
| 180 | `f352b7f0` | `Rule` | `Push-Relabel Goldberg-Tarjan` | `preflow with height labels; generic O(n**2 m); FIFO O(n**3); highest-label O(n**2 sqrt m); with dynamic trees O(nm log(n**2/m))` |
| 181 | `da3b20c4` | `Rule` | `Push-Relabel Heuristics` | `global relabelling and gap heuristic make push-relabel fastest in practice (Cherkassky-Goldberg); two-phase variant first finds min cut` |
| 182 | `24ce34d5` | `Rule` | `Capacity Scaling Algorithm Gabow` | `scale Delta from 2**floor(log U) down, augment on paths of residual capacity >= Delta; O(m**2 log U)` |
| 183 | `10267af7` | `Rule` | `Shortest Augmenting Path Ahuja-Orlin` | `distance labels and current arcs; O(n**2 m); scaling version O(nm log U)` |
| 184 | `e27ac44c` | `Rule` | `Binary Blocking Flow Goldberg-Rao` | `O(min(n**(2/3), m**(1/2)) m log(n**2/m) log U) with integer length-function dynamic` |
| 185 | `08339142` | `Rule` | `Orlin Max-Flow` | `O(nm) for all graph densities (Orlin 2013, combined with King-Rao-Tarjan for m = O(n**(1+eps)))` |
| 186 | `42542891` | `Rule` | `King-Rao-Tarjan Algorithm` | `O(nm log_{m/(n log n)} n) via parametric dynamic trees; with Orlin gives O(nm)` |
| 187 | `d9fc03fc` | `Rule` | `Max-Flow Almost-Linear` | `m**(1+o(1)) via interior point plus data structures (Chen-Kyng-Liu-Peng-Probst Gutenberg-Sachdeva 2022); deterministic version by van den Brand et al 2023` |
| 188 | `38ffaee7` | `Rule` | `Max-Flow Electrical and Approximate` | `(1+eps)-approximate undirected max flow in m**(1+o(1)) / eps**2 (Kelner-Lee-Orecchia-Sidford, Sherman, Peng); Christiano et al. electrical flows O~(m n**(1/3) eps**-11/3)` |
| 189 | `65ec659a` | `Rule` | `Unit Capacity Flow Even-Tarjan` | `Dinic runs O(min(n**(2/3), m**(1/2)) m) on unit-capacity networks; Karzanov-type for unit networks O(m n**(2/3))` |
| 190 | `a6adc997` | `Rule` | `Parallel Max-Flow` | `push-relabel parallelises with asynchronous pushes; Shiloach-Vishkin O(n**2 log n) with n processors; practical GPU push-relabel and lock-free implementations` |
| 191 | `62a36932` | `Rule` | `Boykov-Kolmogorov Algorithm` | `bidirectional search tree reuse, no worst case guarantee better than O(m n**2 \|C\|), but fastest on vision grids` |
| 192 | `a88c1253` | `Rule` | `Hao-Orlin Algorithm` | `global min cut in directed graphs with source set growth in time of one push-relabel max flow O(nm log(n**2/m))` |
| 193 | `36a94d87` | `Rule` | `Max Flow Lower Bounds` | `no known superlinear lower bounds; Omega(m) trivial; conditional bounds from OMv for dynamic max flow` |
| 194 | `ada74940` | `Rule` | `Dynamic and Incremental Max-Flow` | `(1+eps)-approx decremental max flow in n**(2+o(1)) amortised; incremental unit-capacity matching algorithms with sqrt(n) updates` |
| 195 | `379a87f0` | `Rule` | `Time-Expanded Network` | `dynamic flow over T steps as a static flow in graph of size T times n; Ford-Fulkerson temporally repeated flows are optimal for max flow over time` |
| 196 | `de10aadc` | `Rule` | `Quickest Flow` | `min time to ship a given amount; solved by min-cost flow with transit times (Fleischer-Skutella)` |
| 197 | `3b3bef2d` | `Rule` | `Flow Rounding` | `fractional flow with integral capacities can be rounded to integral flow without decreasing value (augmenting cycles on fractional edges)` |


#### P03.C03 Min-Cost Flow and Circulations  (leaves 198..236, 39 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 198 | `6c3ccbca` | `Rule` | `Min-Cost Flow Problem` | `min sum c(e) f(e) subject to conservation with supplies b(v), 0 <= f <= u; TU constraint matrix gives integral optimum for integer data` |
| 199 | `ac69a146` | `Rule` | `Negative Cycle Optimality` | `a feasible flow is optimal iff its residual graph has no negative-cost cycle (Klein 1967)` |
| 200 | `98860c1e` | `Rule` | `Reduced Cost Optimality` | `f optimal iff there are potentials p with c_p(u,v) = c(u,v) + p(u) - p(v) >= 0 for all residual edges` |
| 201 | `b17b2557` | `Rule` | `Successive Shortest Path` | `send flow along a shortest path from excess to deficit node maintaining reduced costs >= 0; O(nU) augmentations, O(nU (m + n log n)) with Dijkstra` |
| 202 | `6eae3829` | `Rule` | `Cycle Canceling` | `cancel negative cycles; O(m C U) iterations; with minimum-mean cycle cancelling O(m**2 n log n) strongly polynomial (Goldberg-Tarjan)` |
| 203 | `3504a286` | `Rule` | `Minimum Mean Cycle Karp` | `lambda* = min over v of max over k of (D_n(v) - D_k(v))/(n - k) in O(nm); Howard policy iteration faster in practice` |
| 204 | `a53f2882` | `Rule` | `Primal-Dual Algorithm for Flows` | `alternate dual updates of potentials with max-flow on admissible subnetwork (Ford-Fulkerson); equals Hungarian method on bipartite graphs` |
| 205 | `f7402d68` | `Rule` | `Capacity Scaling Min-Cost Flow` | `Edmonds-Karp scaling O(m log U (m + n log n)); first weakly polynomial algorithm for min-cost flow (1972)` |
| 206 | `639766ec` | `Rule` | `Cost Scaling Goldberg-Tarjan` | `epsilon-optimality refinements with push-relabel; O(nm log(n C)) or O(n**3 log(nC)); implemented in CS2` |
| 207 | `46c72f86` | `Rule` | `Tardos Strongly Polynomial Min-Cost Flow` | `first strongly polynomial algorithm 1985, O(m**4); Orlin enhanced capacity scaling O(m log n (m + n log n)) (1988)` |
| 208 | `0b99f9e9` | `Rule` | `Network Simplex Complexity` | `Orlin O(n**2 m log(nC)) using strongly feasible trees and Dantzig-like pivots; generic exponential for some pivot rules; fast in practice` |
| 209 | `1db390f9` | `Rule` | `Min-Cost Flow Almost-Linear` | `m**(1+o(1)) log U C (Chen et al 2022, extending to min-cost flow)` |
| 210 | `65e0c8cd` | `Rule` | `Transshipment and Transportation Problem` | `transportation is min-cost flow on complete bipartite graph; Hitchcock; Monge arrays solved faster by greedy northwest corner rule` |
| 211 | `8ccf4198` | `Rule` | `Monge Property` | `c(i,j) + c(k,l) <= c(i,l) + c(k,j) for i<k, j<l; northwest corner rule is optimal; shortest path and DP speed-ups (SMAWK finds row minima in O(n+m))` |
| 212 | `a8974e07` | `Rule` | `Minimum Cost Circulation Dual` | `min cost circulation dual is a potential problem with convex piecewise linear costs, equals the optimal transport problem on discrete measures` |
| 213 | `562828df` | `Rule` | `Earth Mover Distance` | `discrete Wasserstein-1 distance between histograms equals min-cost flow value; entropic regularisation Sinkhorn gives O(n**2 / eps**2)-ish approximation` |
| 214 | `b0e00024` | `Rule` | `Optimal Transport LP Sinkhorn` | `iterate row and column scaling of K = exp(-C/eps); linear convergence in Hilbert metric; complexity O~(n**2 \|\|C\|\|inf**2 / eps**2) for eps-approximation (Altschuler et al.)` |
| 215 | `a6110978` | `Rule` | `Assignment as Flow` | `the assignment problem is min-cost perfect matching on bipartite graph; see Hungarian algorithm in the matching part` |
| 216 | `ad0ec038` | `Rule` | `Out-of-Kilter Method` | `primal-dual flow algorithm tracking kilter numbers per arc (Fulkerson 1961, Minty); finite` |
| 217 | `41aff4e7` | `Rule` | `Convex Cost Flow` | `separable convex edge costs reduce to min-cost flow with piecewise linear parallel arcs; cost scaling and capacity scaling generalise (Hochbaum)` |
| 218 | `309f821e` | `Rule` | `Generalised Flow with Gains` | `edge flow multipliers gamma(e); optimum found by combinatorial algorithms (Goldberg-Plotkin-Tardos, Wayne) in strongly polynomial time; LP approach also works` |
| 219 | `a16eddef` | `Rule` | `Multicommodity Flow LP` | `k commodities with shared capacities; fractional solved by LP in polynomial time but integral version is NP-hard even for two commodities directed` |
| 220 | `4c23bde7` | `Rule` | `Max Concurrent Flow Approximation` | `Garg-Konemann/Fleischer multiplicative weights give (1+eps)-approximation in O~(eps**-2 m (m + k)) time without LP solver` |
| 221 | `2464b1e1` | `Rule` | `Multicommodity Max-Flow Min-Cut Gap` | `sparsest cut / max concurrent flow gap is O(log k) (Linial-London-Rabinovich, Aumann-Rabani) and tight for expanders; O(1) for planar graphs (Klein-Plotkin-Rao conj)` |
| 222 | `b75f5075` | `Rule` | `Leighton-Rao Sparsest Cut` | `O(log n)-approximation via LP and metric embedding; ARV gives O(sqrt(log n)) via SDP (Arora-Rao-Vazirani 2004)` |
| 223 | `d3c0ac71` | `Rule` | `Uniform Sparsest Cut Cheeger` | `lambda_2 / 2 <= phi(G) <= sqrt(2 lambda_2) for d-regular normalised Laplacian; spectral partitioning of Fiedler vector achieves the upper bound` |
| 224 | `8ec32c4d` | `Rule` | `Cut Sparsifier` | `Benczur-Karger: (1 + eps) cut sparsifier with O(n log n / eps**2) edges; spectral sparsifier Spielman-Teng and BSS with O(n/eps**2) edges` |
| 225 | `eda4abdf` | `Rule` | `Hoffman Circulation Theorem Integrality` | `with integer l and u there is an integer feasible circulation if any` |
| 226 | `2789cd0e` | `Rule` | `Max-Flow with Vertex Capacities` | `split each vertex into v_in, v_out with arc of capacity c(v); preserves max-flow min-cut for node cuts` |
| 227 | `2bb9ee69` | `Rule` | `Bipartite b-Matching and Degree-Constrained Subgraph` | `reduces to flow; polynomial; general b-matching via Edmonds blossom generalisations` |
| 228 | `231c6599` | `Rule` | `Min-Cut Based Segmentation (Graph Cuts)` | `energies sum of unary and submodular pairwise terms minimised exactly by s-t min cut (Kolmogorov-Zabih condition E(0,0)+E(1,1) <= E(0,1)+E(1,0))` |
| 229 | `c8d147e8` | `Rule` | `Min-Cost Flow Applications` | `transportation, assignment, caterpillar, circulation, flow time, lot sizing, convex isotonic regression, dual of potentials; solved by CS2 or LEMON network simplex` |
| 230 | `987b9444` | `Rule` | `Flow Lower Bound Matrices Rank` | `rank of vertex-arc incidence matrix of a connected digraph is n-1; basis = spanning tree arcs` |
| 231 | `0bb4681a` | `Rule` | `Max-Flow Min-Cut for Planar Duality` | `s-t cuts in planar G correspond to cycles separating s from t in the dual; min cut equals shortest separating cycle` |
| 232 | `dc927f91` | `Rule` | `Edge Connectivity Algorithms` | `Gabow O(m + lambda**2 n log(n/lambda)); Nagamochi-Ibaraki sparse certificate with at most k n edges preserving k-connectivity in O(m)` |
| 233 | `3e4abfbc` | `Rule` | `Nagamochi-Ibaraki Forest Decomposition` | `maximum adjacency ordering partitions edges into forests F_1..F_m such that F_1 + .. + F_k is a k-edge-connectivity certificate with at most k(n-1) edges` |
| 234 | `ff33718c` | `Rule` | `Vertex Connectivity` | `kappa(G) computed with O(n) max flows (Even) or O(min(k,sqrt n) m) flows ; Henzinger-Rao-Gabow O(min(k n**3, ...)) variants` |
| 235 | `2a752aa0` | `Rule` | `Arc-Disjoint Paths Directed Hardness` | `two disjoint paths with fixed endpoints pair in directed graphs is NP-complete (Fortune-Hopcroft-Wyllie); undirected fixed number polynomial (Robertson-Seymour)` |
| 236 | `9eaee63f` | `Rule` | `Disjoint Paths Undirected Fixed k` | `polynomial O(n**3) (Robertson-Seymour) with enormous constants; NP-complete if k is part of the input (Karp)` |


### Part P04 — MATCHING AND ASSIGNMENT  (leaves 237..328)


#### P04.C01 Bipartite Matching Theory  (leaves 237..251, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 237 | `bdf9986d` | `Rule` | `Konig Theorem` | `in a bipartite graph the max matching size equals the min vertex cover size` |
| 238 | `9871caf2` | `Rule` | `Konig Edge Colouring Theorem` | `bipartite graph with max degree Delta has chromatic index Delta` |
| 239 | `6e681d36` | `Rule` | `Hall Marriage Theorem` | `bipartite G=(A,B) has a matching covering A iff \|N(S)\| >= \|S\| for all S subset of A` |
| 240 | `5c96d76f` | `Rule` | `Defect Hall Formula` | `max matching size = \|A\| - max over S subset A of (\|S\| - \|N(S)\|) (Konig-Ore)` |
| 241 | `70c99e45` | `Rule` | `Regular Bipartite Perfect Matching` | `a k-regular bipartite multigraph has a perfect matching and decomposes into k perfect matchings` |
| 242 | `3fea2e0a` | `Rule` | `Birkhoff-von Neumann Theorem` | `doubly stochastic matrices form the convex hull of permutation matrices; polytope has n! vertices and dimension (n-1)**2` |
| 243 | `81503334` | `Rule` | `Birkhoff Decomposition Size` | `a doubly stochastic n x n matrix is a convex combination of at most n**2 - 2n + 2 permutation matrices (Marcus-Ree)` |
| 244 | `3c321ad3` | `Rule` | `Egervary Theorem Weighted` | `max weight matching in bipartite graph equals min sum of dual weights with u_i + v_j >= w_ij` |
| 245 | `44216a95` | `Rule` | `Permanent and Perfect Matchings` | `the permanent of the biadjacency matrix counts perfect matchings; #P-complete (Valiant), FPRAS by Jerrum-Sinclair-Vigoda for nonnegative matrices` |
| 246 | `45ba59e9` | `Rule` | `Van der Waerden Conjecture` | `permanent of a doubly stochastic matrix is at least n!/n**n (Egorychev-Falikman); Bregman-Minc upper bound prod (r_i!)**(1/r_i) for 0/1 matrices` |
| 247 | `508e78a4` | `Rule` | `Rado Theorem on Transversals` | `set families have an independent transversal in a matroid iff rank(union of any k sets) >= k` |
| 248 | `0cc89f1a` | `Rule` | `Dilworth Theorem` | `poset's max antichain size equals min chain cover; follows from Konig applied to the comparability bipartite graph` |
| 249 | `773207d8` | `Rule` | `Mirsky Theorem` | `longest chain length equals min antichain cover size` |
| 250 | `cb74e299` | `Rule` | `Greene-Kleitman Theorem` | `sizes of maximal k-families of chains and antichains give the shape of the RSK partition; generalises Dilworth` |
| 251 | `99b25741` | `Rule` | `Gallai-Milgram Theorem` | `vertices of a digraph can be covered by alpha(G) vertex-disjoint paths` |


#### P04.C02 Assignment Algorithms  (leaves 252..266, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 252 | `9259f3fa` | `Rule` | `Assignment Problem Definition` | `min sum c_ij x_ij over permutation matrices; dual max sum u_i + sum v_j with u_i + v_j <= c_ij` |
| 253 | `86b774ed` | `Rule` | `Hungarian Method Kuhn-Munkres` | `row/column reduction and alternating tree updates; O(n**3) with slack arrays; checked against brute-force on random 5x5 integer matrices` |
| 254 | `3da35000` | `Rule` | `Hungarian Potential Version` | `maintain potentials u, v with c_ij - u_i - v_j >= 0; add rows one at a time with Dijkstra-like search for an augmenting path; O(n**2) per row` |
| 255 | `a9a5b97e` | `Rule` | `Jonker-Volgenant Algorithm` | `shortest augmenting path with column reduction and reduction transfer initialisation; fastest dense assignment code in practice, O(n**3) worst` |
| 256 | `b3745cdd` | `Rule` | `Auction Algorithm Bertsekas` | `bidding with price increments eps; terminates with solution within n eps of optimum; exact if eps < 1/n for integer costs; O(n**2 log(nC) over eps scaling) cost scaling` |
| 257 | `e0d6ddf8` | `Rule` | `Sparse Assignment Complexity` | `Gabow-Tarjan scaling O(sqrt(n) m log(nC)); Goldberg-Kennedy O(sqrt(n) m log(nC)) with push-relabel; Duan-Su and Chuzhoy faster for small cost` |
| 258 | `8fe37da0` | `Rule` | `Assignment Almost-Linear` | `m**(1+o(1)) for min-cost bipartite matching (via min-cost flow, 2022)` |
| 259 | `55a0326a` | `Rule` | `Linear Bottleneck Assignment` | `minimise the max cost; threshold plus bipartite matching O(m sqrt(n) log n), or Gabow-Tarjan O(m sqrt(n log n))` |
| 260 | `090a6d6b` | `Rule` | `Quadratic Assignment Problem` | `min sum f_ij d_pi(i)pi(j); NP-hard, not approximable within any constant unless P = NP; instances n > 30 hard; Gilmore-Lawler bound and level-1 RLT are standard` |
| 261 | `14c66f58` | `Rule` | `Gilmore-Lawler Bound QAP` | `lower bound from solving n**2 small assignment problems of products of sorted rows then one outer assignment; weak for large n` |
| 262 | `e7796a66` | `Rule` | `Three-Dimensional Assignment` | `axial 3DM maximisation NP-hard; APX-hard; approximations O(1/ k) for k-dimensional matching by local search` |
| 263 | `5f76d6f2` | `Rule` | `Rectangular and Unbalanced Assignment` | `pad with dummy rows of zero cost (or large cost with forbidden edges); cost-scaled JV handles it directly` |
| 264 | `a1f2b45a` | `Rule` | `k-Best Assignments Murty` | `partition solution space and solve one assignment per subspace; O(k n**3) simple, O(k n**2) with sensitivity analysis (Miller-Stone-Cox)` |
| 265 | `eb4b0d25` | `Rule` | `Linear Sum Assignment Shortest Path Equivalence` | `assignment equals shortest-path problem in residual with reduced costs; same potentials as Johnson's algorithm` |
| 266 | `ffe7b0b1` | `Rule` | `Min Weight Perfect Matching Bipartite Polytope` | `x(delta(v)) = 1 and x >= 0 describes the perfect matching polytope exactly (TU); extreme points = permutation matrices` |


#### P04.C03 Cardinality Matching Algorithms  (leaves 267..295, 29 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 267 | `10da3a96` | `Rule` | `Augmenting Path Theorem Berge` | `a matching M in a graph is maximum iff there is no M-augmenting path` |
| 268 | `ba2b1c71` | `Rule` | `Alternating Path Search` | `bipartite augmenting path via DFS/BFS from free vertices in O(m); repeated n times gives Ford-Fulkerson-style O(nm) bipartite matching` |
| 269 | `9f7bcaf2` | `Rule` | `Hopcroft-Karp Algorithm` | `phases of BFS layering plus vertex-disjoint shortest augmenting paths; O(m sqrt n); number of phases at most 2 sqrt n` |
| 270 | `ad102de8` | `Rule` | `Hopcroft-Karp Phase Bound` | `after sqrt(n) phases shortest augmenting path has length > sqrt n so at most sqrt n further augmentations are needed` |
| 271 | `7168bc28` | `Rule` | `Micali-Vazirani Algorithm` | `O(m sqrt n) for general graphs; Blum 1990 and Gabow-Tarjan variants` |
| 272 | `16d74e1d` | `Rule` | `Edmonds Blossom Algorithm` | `contract odd cycles (blossoms) found by alternating tree search; O(n**2 m) naive, O(n m) with careful implementation; O(n**3) Gabow, Lawler` |
| 273 | `1d260782` | `Rule` | `Blossom Contraction Lemma` | `M is maximum in G iff M/C is maximum in G/C for a blossom C reachable from the root of the alternating tree` |
| 274 | `51c42085` | `Rule` | `Tutte-Berge Formula` | `max matching size = (1/2) min over U subset V of (\|V\| + \|U\| - odd(G - U)) where odd counts odd components` |
| 275 | `2179bdf3` | `Rule` | `Tutte Theorem` | `a graph has a perfect matching iff odd(G - U) <= \|U\| for every vertex set U` |
| 276 | `1a30f87d` | `Rule` | `Gallai-Edmonds Decomposition` | `V = D + A + C with D vertices missed by some max matching, A its neighbours, C the rest; each component of D is factor-critical; computed from one max matching in O(m)` |
| 277 | `fafa4828` | `Rule` | `Factor-Critical Graph` | `G - v has a perfect matching for every v; odd cycles and odd ear decompositions (Lovasz) characterise them` |
| 278 | `ab45b25b` | `Rule` | `Petersen Theorem` | `every cubic bridgeless graph has a perfect matching; Plesnik: regular graphs of degree k-1 and edge-connectivity k-2... factor-existence under conditions` |
| 279 | `68a36d5a` | `Rule` | `Number of Perfect Matchings Lower Bounds` | `cubic bridgeless graph has at least 2**(n/3656) perfect matchings (Esperet et al.) exponential; Lovasz-Plummer conjecture` |
| 280 | `d28c7906` | `Rule` | `Matching Polytope Edmonds` | `conv of matchings = {x >= 0 : x(delta(v)) <= 1, x(E(S)) <= (\|S\|-1)/2 for S odd}; separation by Padberg-Rao min odd cut` |
| 281 | `c307f2ff` | `Rule` | `Perfect Matching Polytope Edmonds` | `x(delta(v)) = 1, x(delta(S)) >= 1 for odd S, x >= 0; vertex exact; Padberg-Rao separation via Gomory-Hu tree on odd cut` |
| 282 | `098377c5` | `Rule` | `Weighted Matching Blossom Algorithm` | `Edmonds 1965; dual variables on vertices and odd sets; O(n**3) (Gabow, Lawler), O(nm + n**2 log n) (Gabow 1990)` |
| 283 | `cb7e764d` | `Rule` | `Matching Strongly Polynomial Scaling` | `Gabow-Tarjan scaling gives O(sqrt(n) m log(nW)) for weighted general matching` |
| 284 | `9cb6a188` | `Rule` | `Matching Algebraic Algorithms` | `Tutte matrix rank over a random field element gives maximum matching size with high probability; Lovasz 1979; rank computation in O(n**omega); Mucha-Sankowski O(n**omega) deterministic structure` |
| 285 | `cc5f9de7` | `Rule` | `Randomised Perfect Matching in NC` | `Mulmuley-Vazirani-Vazirani isolating lemma gives RNC algorithm; deterministic NC for bipartite via quasi-NC (Fenner-Gurjar-Thierauf 2016)` |
| 286 | `8fa1600b` | `Rule` | `Isolating Lemma` | `random integer weights in {1..2m} on m elements isolate a unique minimum-weight set of any fixed set family with probability at least 1/2` |
| 287 | `cbc91c9d` | `Rule` | `Online Bipartite Matching Karp-Vazirani-Vazirani` | `RANKING achieves competitive ratio 1 - 1/e in expectation, optimal for randomised algorithms; deterministic greedy 1/2` |
| 288 | `c959d0f9` | `Rule` | `Edge Colouring Vizing Theorem` | `chromatic index of a simple graph is Delta or Delta + 1; deciding which is NP-complete (Holyer) for cubic graphs` |
| 289 | `d87244f1` | `Rule` | `Maximal Matching Greedy` | `any maximal matching is at least half a maximum; its vertex set gives a 2-approximate vertex cover` |
| 290 | `5c43a55c` | `Rule` | `Streaming Matching` | `single pass greedy for 1/2-approximation with O(n) memory; semi-streaming (1 - eps)-approx with eps**-O(1/eps) passes` |
| 291 | `f6081681` | `Rule` | `Perfect Matching in Regular Graphs Randomised` | `Goel-Kapralov-Khanna O(n log n) for regular bipartite via random walks` |
| 292 | `2864758e` | `Rule` | `Matching Minimum Edge Cover` | `n - nu(G) edges (Gallai identity: alpha'(G) + rho(G) = n for graphs without isolated vertices)` |
| 293 | `724ba96d` | `Rule` | `Gallai Identities` | `alpha(G) + tau(G) = n; nu(G) + rho(G) = n; mnemonic for stable sets and vertex covers` |
| 294 | `0174e908` | `Rule` | `T-Join and Chinese Postman` | `min weight T-join found by min-weight perfect matching on odd vertices (Edmonds-Johnson); route inspection O(n**3)` |
| 295 | `4f7875e6` | `Rule` | `Max-Cut vs Min-Cut Contrast` | `planar graph max-cut polynomial via T-join in the dual (Hadlock); general max-cut NP-hard, Goemans-Williamson 0.878 via SDP` |


#### P04.C04 Stable Matching  (leaves 296..316, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 296 | `33fc83cd` | `Rule` | `Stable Marriage Problem` | `n men, n women with strict preference lists; matching is stable if no blocking pair prefers each other to their partners` |
| 297 | `e28a8f31` | `Rule` | `Gale-Shapley Theorem` | `a stable matching always exists and deferred acceptance finds one in at most n**2 - n + 1 proposals; checked on random n=5 instances` |
| 298 | `cb1a989d` | `Rule` | `Gale-Shapley Optimality` | `the man-proposing algorithm yields the man-optimal stable matching, which is woman-pessimal (every man gets his best stable partner)` |
| 299 | `71aa7371` | `Rule` | `Stable Matching Lattice` | `the set of stable matchings is a distributive lattice under men-preference dominance (Conway-Knuth); rotations give a poset representation` |
| 300 | `f4535279` | `Rule` | `Rotation Poset Gusfield-Irving` | `stable matchings correspond to closed subsets of a poset of at most n(n-1)/2 rotations; all stable matchings enumerated in O(n**2 + n \|M\|)` |
| 301 | `454ce61f` | `Rule` | `Rural Hospital Theorem` | `the set of unmatched agents is the same in every stable matching (Roth, McVitie-Wilson)` |
| 302 | `4b2ae088` | `Rule` | `Stable Matching Counting` | `counting stable matchings is #P-complete (Irving-Leather); the maximum number over instances is at least 2**(n-1) and grows as c**n with c about 2.28 (Karlin et al.)` |
| 303 | `a64658dd` | `Rule` | `Expected Proposals Random Instances` | `with uniform random lists expected number of proposals is about n ln n (Wilson); men-optimal avg rank n/ln n versus women ln n` |
| 304 | `1ec36b54` | `Rule` | `Strategyproofness of Deferred Acceptance` | `truthful reporting is dominant for proposing side; no stable mechanism is strategyproof for both sides (Roth impossibility)` |
| 305 | `97d5a738` | `Rule` | `Stable Roommates Problem` | `Irving algorithm decides existence and finds a stable matching in O(n**2); instances may have none; Tan characterises via stable partitions` |
| 306 | `b6a1a92e` | `Rule` | `Stable Matching with Ties` | `weakly stable always exists, finding maximum size weakly stable is NP-hard (Iwama et al.), 3/2-approximation by Mcdermid; super-stability and strong stability checkable in polynomial time` |
| 307 | `9beefb9b` | `Rule` | `Hospitals-Residents Problem` | `many-to-one extension; capacities; deferred acceptance O(sum of list lengths); couples make the existence question NP-complete (Ronn)` |
| 308 | `e1f43e0e` | `Rule` | `College Admissions Nash` | `Gale-Shapley as a many-to-one matching; stable outcomes form lattice with a median structure (Teo-Sethuraman)` |
| 309 | `3d127553` | `Rule` | `Stable Matching Polytope Vande Vate` | `convex hull of stable matching incidence vectors equals constraints x(i,j) with rank-dominance inequalities; Rothblum 1992` |
| 310 | `1a1532bf` | `Rule` | `Median Stable Matching` | `for 2k+1... the generalised median assignment of each man's k-th best stable partner is a stable matching (Teo-Sethuraman)` |
| 311 | `500609cb` | `Rule` | `Stable Matching Complexity Lower Bounds` | `Omega(n**2) preference accesses necessary and sufficient to find a stable matching` |
| 312 | `14f6d9cf` | `Rule` | `Stable Matching Housing Market Top Trading Cycles` | `Shapley-Scarf housing market; TTC gives the unique core allocation and is strategyproof (Roth-Postlewaite)` |
| 313 | `8cf29605` | `Rule` | `Kidney Exchange Cycle Packing` | `max weight cycle packing with cycles of length <= L; polynomial for L = 2 (matching), NP-hard for L >= 3; PICEF and cycle-formulation IPs scale to 1000s of pairs` |
| 314 | `54337d20` | `Rule` | `Serial Dictatorship Mechanism` | `agents choose in priority order; strategyproof and Pareto efficient; equals TTC with ownership by priority` |
| 315 | `85091f8b` | `Rule` | `Random Priority Mechanism` | `random permutation serial dictatorship; ex post efficient, not ex ante efficient; probabilistic serial (Bogomolnaia-Moulin) is ordinally efficient and envy-free` |
| 316 | `a1843153` | `Rule` | `Matching Markets Assignment Game Shapley-Shubik` | `core of the assignment game equals the dual polytope of the LP; core is a lattice with buyer-optimal and seller-optimal points` |


#### P04.C05 Matroid Intersection and Matching Generalisations  (leaves 317..328, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 317 | `1f7d6272` | `Rule` | `Matroid Intersection Theorem Edmonds` | `max \|I\| common independent set of M1 and M2 equals min over A of r1(A) + r2(E - A)` |
| 318 | `d7473293` | `Rule` | `Matroid Intersection Algorithm` | `augmenting path in exchange graph D(I) with edges (y,x) if I - y + x in M1 and (x,y) if I - y + x in M2; shortest path augment; O(r**2 n) oracle calls naive; Cunningham O(n r**1.5) independence calls` |
| 319 | `16a842dd` | `Rule` | `Weighted Matroid Intersection` | `shortest-path with length weights on exchange graph with Bellman-Ford; polynomial, also via weight splitting theorem of Frank` |
| 320 | `c8c5cb52` | `Rule` | `Matroid Intersection Polytope` | `P(M1) intersect P(M2) is integral (Edmonds); with rank-function inequalities x(A) <= r(A); TDI` |
| 321 | `d1eec096` | `Rule` | `Matroid Union Theorem` | `max size of union I1 + I2 of independent sets equals min over A of r1(A) + r2(A) + \|E - A\|; reduces to matroid intersection via copies (Nash-Williams)` |
| 322 | `13d1b503` | `Rule` | `Rado-Hall for Matroids` | `a family of subsets A_1..A_k has an independent transversal in M iff r(union over J of A_j) >= \|J\| for all J` |
| 323 | `2b7266a6` | `Rule` | `Matroid Parity` | `given pairs, find the max number of pairs whose union is independent; polynomial for linear matroids (Lovasz 1980), exponentially many oracle calls for general (Jensen-Korte)` |
| 324 | `84bfe9bd` | `Rule` | `Spanning Tree Packing and Covering via Matroid Union` | `Nash-Williams covering by k forests iff \|E(S)\| <= k(\|S\|-1) for all S; arboricity formula` |
| 325 | `36058547` | `Rule` | `Matroid Base Exchange` | `for bases B1, B2 and x in B1 - B2 there is y in B2 - B1 with B1 - x + y a base (and symmetric versions strong exchange)` |
| 326 | `958be0b8` | `Rule` | `Greedy Algorithm for Matroids` | `sort by weight and add elements preserving independence; optimal for every weight function iff the family is a matroid (Rado-Edmonds)` |
| 327 | `87878e8c` | `Rule` | `Polymatroid Intersection Theorem` | `for submodular monotone f1, f2: max x(E) over x in P(f1) intersect P(f2) = min over A of f1(A) + f2(E - A) (Edmonds)` |
| 328 | `294526e2` | `Rule` | `Submodular Flow Edmonds-Giles` | `generalises min-cost flow and polymatroid intersection; algorithm polynomial; Frank, Fujishige, Iwata` |


### Part P05 — SHORTEST PATHS  (leaves 329..395)


#### P05.C01 Single Source Algorithms  (leaves 329..363, 35 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 329 | `c43dffb7` | `Rule` | `Shortest Path Problem` | `find min-weight path in a weighted digraph; well defined iff no negative cycle is reachable; shortest walks may repeat vertices only with zero cycles` |
| 330 | `d63b3b94` | `Rule` | `Shortest Path Optimality Conditions` | `d(v) = dist(s,v) for all v iff d(s) = 0 and d(v) <= d(u) + w(u,v) with equality on a tree of predecessor arcs (Bellman)` |
| 331 | `f7c79fd7` | `Rule` | `Triangle Inequality for Distances` | `dist(s,v) <= dist(s,u) + w(u,v); relaxation never increases d and never goes below the true distance` |
| 332 | `d38abf40` | `Rule` | `Dijkstra Algorithm` | `nonnegative weights; extract minimum label vertex and relax; binary heap O((n+m) log n); Fibonacci heap O(m + n log n) (Fredman-Tarjan); checked against Bellman-Ford on random digraphs` |
| 333 | `7e8a8a10` | `Rule` | `Dijkstra Correctness Invariant` | `when v is extracted d(v) = dist(s,v) because nonnegative weights cannot shorten a path through the frontier` |
| 334 | `76de0a0e` | `Rule` | `Dijkstra Universal Optimality` | `Haeupler et al. 2024 prove a working-set bound for Dijkstra with a specialised heap so it is optimal for each graph topology over all weight assignments` |
| 335 | `13ea6719` | `Rule` | `Dijkstra Weight Variants` | `Dial buckets O(m + nC); radix heap O(m + n log C); Thorup undirected integer weights O(m) via component hierarchy` |
| 336 | `e176cb78` | `Rule` | `Duan-Mao-Mao-Shu-Yin Sorting Barrier` | `deterministic O(m log**(2/3) n) single-source shortest paths in directed graphs with real weights (2025), breaking the Dijkstra sorting bound m + n log n for sparse graphs` |
| 337 | `a1aa2723` | `Rule` | `Bellman-Ford Algorithm` | `n-1 passes relaxing all edges, O(nm); a further improving relaxation certifies a negative cycle reachable from s` |
| 338 | `e5cd4a11` | `Rule` | `Bellman-Ford Early Termination` | `stop when a pass makes no change; queue-based SPFA has worst case O(nm) and bad cases on adversarial grids` |
| 339 | `02e2cdcf` | `Rule` | `Negative Cycle Detection` | `Bellman-Ford with parent-pointer cycle extraction, or Karp minimum mean cycle; tarjan subtree disassembly in O(nm)` |
| 340 | `224cb6e2` | `Rule` | `Goldberg Scaling` | `negative weights integers >= -N: O(sqrt(n) m log N) (Goldberg 1995)` |
| 341 | `d0c884af` | `Rule` | `Bernstein-Nanongkai-Wulff-Nilsen` | `near-linear m log**8 n log W negative-weight single-source shortest paths (2022), randomised; later improved logs (Bringmann-Cassis-Fischer)` |
| 342 | `73af1cdc` | `Rule` | `Negative Edge Weights Exponential Mean Cycle Relation` | `tree of potentials found via LP dual of shortest path; potentials p with w + p(u) - p(v) >= 0 exist iff no negative cycle` |
| 343 | `6139f9af` | `Rule` | `DAG Shortest Paths` | `topological order and one pass, O(n+m), valid with negative weights; also longest path and critical path method` |
| 344 | `bbe01ad6` | `Rule` | `Critical Path Method` | `longest path in a project DAG gives earliest finish; slack = latest start minus earliest start; critical edges have zero slack` |
| 345 | `ed6d174e` | `Rule` | `0-1 BFS` | `weights in {0,1} solved with a deque in O(n+m)` |
| 346 | `f4e818fd` | `Rule` | `Shortest Paths in Grid Graphs and Planar Graphs` | `Henzinger-Klein-Rao-Subramanian O(n) for planar nonnegative; Klein, Mozes-Wulff-Nilsen O(n log**2 n / log log n) with negative weights` |
| 347 | `eb4b3a5a` | `Rule` | `A* Search` | `best-first by f(v) = g(v) + h(v) with heuristic h; admissible h (h <= true distance) gives optimality with re-expansion; consistent h (h(u) <= w(u,v) + h(v)) makes A* expand each vertex once and equals Dijkstra with reduced weights` |
| 348 | `45f3fd3e` | `Rule` | `A* Consistency Equivalence` | `consistent heuristic gives nonnegative reduced weights w' = w + h(v) - h(u), so A* is Dijkstra on the reweighted graph` |
| 349 | `dda89484` | `Rule` | `ALT Landmark Heuristic` | `h(v) = max over landmarks l of \|d(l,t) - d(l,v)\| (and the reverse), admissible and consistent; 16 landmarks cut road-network search spaces 10-30 times (Goldberg-Harrelson)` |
| 350 | `38c5383f` | `Rule` | `Weighted A* and Bounded Suboptimality` | `f = g + w h with w >= 1 yields solutions within factor w of optimum for admissible h` |
| 351 | `3272fcb4` | `Rule` | `IDA* Memory` | `iterative deepening A* with threshold on f; O(depth) memory, node regeneration overhead bounded by branching factor for exponential trees` |
| 352 | `ce24407c` | `Rule` | `Bidirectional Search` | `run two searches from s and t; stop when top keys sum >= best path found mu (Dijkstra stopping condition d_f + d_b >= mu), not at first meeting; reduces search area to about half for road networks` |
| 353 | `1f0db0ca` | `Rule` | `Contraction Hierarchies` | `order nodes by importance, contract adding shortcuts only if the witness search fails; query is bidirectional upward search; road networks of 20 million nodes query in about 100 microseconds (Geisberger et al.)` |
| 354 | `37ad3a5e` | `Rule` | `Hub Labelling` | `label L(v) of hubs with distances so that dist(u,v) = min over common hubs; query O(\|L\|) merging; labels average 50-100 hubs on road networks (Abraham et al.); optimal labelling NP-hard, O(log n)-approximation (Cohen et al.)` |
| 355 | `d629f596` | `Rule` | `Transit Node Routing` | `precomputed distance table between about 10**4 access nodes; far queries answered by 3 table lookups` |
| 356 | `30452a00` | `Rule` | `Highway Dimension` | `Abraham-Fiat-Goldberg-Werneck: graphs with highway dimension h admit hub labels of size O(h log D); explains empirical speed-ups` |
| 357 | `153a8982` | `Rule` | `Customizable Contraction Hierarchies` | `metric-independent order from nested dissection; supports fast weight updates (traffic) in about a second for continental networks` |
| 358 | `cca052f1` | `Rule` | `Delta-Stepping Parallel SSSP Meyer-Sanders` | `bucketed relaxations with bucket width delta; work O(n + m + d_c max l) expected for random weights, parallel time O(d log n/ log log n)` |
| 359 | `3316902f` | `Rule` | `Parallel SSSP Complexity` | `work-efficient polylog-depth exact SSSP is open for sparse general digraphs; Klein-Subramanian hopset approach gives O~(sqrt n) depth` |
| 360 | `34987eef` | `Rule` | `Approximate Shortest Paths via Hopsets` | `(1+eps)-approximate SSSP in polylog depth and O~(m) work (Andoni-Stein-Zhong, Li); uses l1 embedding and spanners` |
| 361 | `8a8844d0` | `Rule` | `Distance Oracles Thorup-Zwick` | `stretch 2k-1 with O(k n**(1+1/k)) space and O(k) query; tight under the girth conjecture` |
| 362 | `45672be2` | `Rule` | `Spanners Althofer et al.` | `every weighted graph has a (2k-1)-spanner with O(n**(1+1/k)) edges, constructed greedily; girth > 2k argument` |
| 363 | `935d31d8` | `Rule` | `Landmark and Stretch Trade-offs` | `stretch below 2 requires dense oracles: stretch less than 3 needs Omega(n**2) space for dense graphs (Thorup-Zwick)` |


#### P05.C02 All-Pairs and Special Cases  (leaves 364..395, 32 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 364 | `d6aba08d` | `Rule` | `Floyd-Warshall Algorithm` | `d_ij^(k) = min(d_ij^(k-1), d_ik^(k-1) + d_kj^(k-1)) in O(n**3); handles negative weights without negative cycles; negative diagonal certifies a negative cycle` |
| 365 | `75d60864` | `Rule` | `Floyd-Warshall Blocked Version` | `tiled 3-phase loops reach cache-optimal O(n**3 / sqrt(M)) memory traffic; GPU implementations are among standard benchmarks` |
| 366 | `38f6e893` | `Rule` | `Floyd-Warshall Path Reconstruction` | `next[i][j] matrix updated with next[i][k] on improvement; reconstructs path in O(length)` |
| 367 | `2e085345` | `Rule` | `Johnson Algorithm` | `reweight with Bellman-Ford potentials and run n Dijkstras: O(nm + n**2 log n); negative weights allowed` |
| 368 | `669a5c72` | `Rule` | `All-Pairs Shortest Paths Subcubic` | `Williams O(n**3 / 2**(Omega(sqrt(log n)))) (2014) and Chan-Williams derandomisation; no truly subcubic known; APSP conjecture states n**(3-o(1)) needed` |
| 369 | `fdb9f9fe` | `Rule` | `APSP Equivalences` | `negative triangle, min-plus matrix product, radius, replacement paths and others are subcubically equivalent to APSP (Vassilevska Williams-Williams)` |
| 370 | `a7f8d25d` | `Rule` | `Min-Plus Product Complexity` | `min-plus matrix product conjectured n**(3-o(1)); for bounded integer entries M, Alon-Galil-Margalit give O(M n**omega) for unweighted APSP via Seidel` |
| 371 | `0f861cee` | `Rule` | `Seidel Algorithm` | `unweighted undirected APSP in O(n**omega log n) by matrix multiplication; Zwick for directed with weights in {-M..M} in O(M**(0.68) n**2.58)` |
| 372 | `ef334ad3` | `Rule` | `Transitive Closure` | `reachability matrix via Warshall in O(n**3), via boolean matrix multiplication O(n**omega), via DFS from each vertex O(nm), via SCC condensation plus bit sets O(nm/w)` |
| 373 | `29466eae` | `Rule` | `Boolean Matrix Multiplication Four Russians` | `Arlazarov et al. O(n**3 / log n) combinatorial; Williams O(n**3 / log**2 n) at best combinatorially` |
| 374 | `ae2ad1a0` | `Rule` | `Distance Product in Bounded Integers` | `for matrices with entries in 0..M min-plus product computed in O~(M n**omega) via polynomial encoding` |
| 375 | `90837bf6` | `Rule` | `Metric Closure` | `all-pairs shortest-path matrix of a weighted graph is the smallest metric below the edge weights; used in Steiner tree and TSP heuristics` |
| 376 | `d804e023` | `Rule` | `Eccentricity Radius and Diameter` | `diameter computable in O(nm) via APSP; approximations 3/2 (Roditty-Williams) in O~(m sqrt n); under SETH no (3/2 - eps)-approx in O(m**(2-delta)) (Roditty-VW)` |
| 377 | `ab1c2d7c` | `Rule` | `k Shortest Paths Yen` | `loopless k shortest simple paths, O(k n (m + n log n)); Eppstein finds k shortest walks in O(m + n log n + k)` |
| 378 | `f3664f9f` | `Rule` | `Replacement Paths and Second Shortest Path` | `fault-tolerant shortest paths; undirected O(m log n) via Malik-Mittal-Gupta; directed Omega(nm)-ish conditional` |
| 379 | `c3eee38e` | `Rule` | `Constrained Shortest Path` | `resource-constrained path is weakly NP-hard (reduce from knapsack); pseudo-polynomial label-correcting DP, FPTAS (Hassin, Lorenz-Raz) with O(m n / eps) style time` |
| 380 | `f6fbf68a` | `Rule` | `Bicriteria Shortest Path Pareto Frontier` | `the number of Pareto-optimal paths can be exponential (Hansen); label-setting algorithms (Martins) enumerate; epsilon-Pareto sets are polynomial` |
| 381 | `82e92473` | `Rule` | `Minimum Mean Cycle Karp O(nm)` | `see Min-Cost Flow; Dasdan-Gupta and Howard variants are the fast practical ones` |
| 382 | `a30ca2e6` | `Rule` | `Longest Path` | `NP-hard in general graphs (Hamiltonian path); polynomial on DAGs; trees O(n); color coding finds paths of length k in 2**O(k) poly(n) (Alon-Yuster-Zwick)` |
| 383 | `ae9fb116` | `Rule` | `Color Coding` | `random k-colouring makes a given k-path colourful with probability k!/k**k >= e**-k; DP over colour subsets finds colourful paths in 2**k m; derandomised with k-perfect hash families in 2**O(k) log n` |
| 384 | `fc89c36a` | `Rule` | `Widest Path and Bottleneck Shortest Paths` | `maximise the minimum edge capacity; modified Dijkstra or maximum spanning tree path; all-pairs bottleneck in O(n**((3+omega)/2)) (Duan-Pettie)` |
| 385 | `1d3655d1` | `Rule` | `Minimax Path and Bottleneck Equals MST Path` | `path in the minimum spanning tree minimises the maximum edge between any two vertices` |
| 386 | `dbe6c367` | `Rule` | `Fastest Path on Time-Dependent Networks` | `FIFO networks allow Dijkstra with time-dependent arc functions; non-FIFO is NP-hard in general (waiting forbidden)` |
| 387 | `37ec9ca0` | `Rule` | `Shortest Path Matrix Properties` | `d_ij forms a metric for symmetric nonnegative weights; shortest path distance matrices of trees are those satisfying the four-point condition` |
| 388 | `2bafe254` | `Rule` | `Tropical Semiring View` | `shortest path = matrix power in (min, +); Floyd-Warshall = Kleene star; Mohri generalises to closed semirings (Aho-Hopcroft-Ullman)` |
| 389 | `081a161d` | `Rule` | `Max-Plus Eigenvalue` | `the max-plus eigenvalue of a matrix is the maximum cycle mean (Karp); cyclicity theorem describes the periodic regime of A**(k) x` |
| 390 | `f84bb3e7` | `Rule` | `Difference Constraints System` | `x_j - x_i <= w_ij is feasible iff the constraint graph has no negative cycle; solution = shortest path distances from a virtual source with zero-weight edges (Bellman-Ford solves in O(nm))` |
| 391 | `9556d816` | `Rule` | `Chinese Postman and Route Inspection` | `min length closed walk traversing all edges: Eulerian after duplicating a minimum T-join of odd-degree vertices (Edmonds-Johnson); directed case by min-cost flow` |
| 392 | `5de08f27` | `Rule` | `Rural Postman` | `NP-hard in general; Frederickson 3/2-approximation for the undirected metric case when required edges are connected into components` |
| 393 | `f5bf444b` | `Rule` | `Steiner Tree in Graphs` | `min weight tree spanning terminals; NP-hard (Karp); Dreyfus-Wagner O(3**k n + 2**k n**2 + n m); Bjorklund et al. O(2**k poly) via subset convolution; 1.39-approximation by Byrka et al. (LP iterative rounding); ln 4 + eps by Goemans et al.` |
| 394 | `e5936d9b` | `Rule` | `Steiner Tree Hardness` | `no (96/95)-approximation unless P = NP (Chlebik-Chlebikova); 2-approximation by MST of metric closure (Kou-Markowsky-Berman, Takahashi-Matsuyama)` |
| 395 | `6f483e03` | `Rule` | `Steiner Directed Hardness` | `directed Steiner tree O(k**eps) approximation (Charikar et al. quasi-polynomial O(log**2 k)), hardness log**(2 - eps) n` |


### Part P06 — SPANNING TREES AND MATROIDS  (leaves 396..446)


#### P06.C01 Minimum Spanning Tree  (leaves 396..446, 51 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 396 | `3f19345e` | `Rule` | `Spanning Tree Count Kirchhoff` | `number of spanning trees of G equals any cofactor of the Laplacian = (1/n) product of nonzero Laplacian eigenvalues; Cayley n**(n-2) for K_n` |
| 397 | `cb03c8ca` | `Rule` | `Cut Property` | `the minimum weight edge across any cut belongs to some MST (strictly unique if the minimum is unique)` |
| 398 | `e02fd48c` | `Rule` | `Cycle Property` | `the maximum weight edge in any cycle is in no MST when it is the unique maximum` |
| 399 | `f169d92d` | `Rule` | `Kruskal Algorithm` | `sort edges, add if no cycle (union-find); O(m log n) sorting plus O(m alpha(m,n)) union-find` |
| 400 | `29c6a74a` | `Rule` | `Prim Algorithm` | `grow a tree by minimum crossing edge; O(m log n) binary heap, O(m + n log n) Fibonacci heap, O(n**2) dense array` |
| 401 | `26f33ad4` | `Rule` | `Boruvka Algorithm` | `each component picks its lightest outgoing edge; at most log2 n rounds, O(m log n); parallel friendly` |
| 402 | `0985a1aa` | `Rule` | `Karger-Klein-Tarjan Randomised MST` | `expected O(m) via Boruvka steps and random sampling with MST verification (1995)` |
| 403 | `c3df9c99` | `Rule` | `Chazelle MST` | `deterministic O(m alpha(m,n)) with soft heaps (2000)` |
| 404 | `d06db5b7` | `Rule` | `Pettie-Ramachandran Optimal MST` | `deterministic algorithm with running time matching the decision-tree complexity of MST, between Omega(m) and O(m alpha)` |
| 405 | `479db878` | `Rule` | `MST Verification` | `check whether T is an MST in O(m) (Dixon-Rauch-Tarjan, King, Komlos)` |
| 406 | `1fe025b8` | `Rule` | `Uniqueness of MST` | `if all edge weights are distinct the MST is unique; the multiset of MST edge weights is the same for all MSTs` |
| 407 | `fcbaf1bd` | `Rule` | `MST Bottleneck Property` | `MST minimises the maximum edge weight among all spanning trees (minimum bottleneck spanning tree)` |
| 408 | `cf558ff9` | `Rule` | `Euclidean MST` | `subgraph of the Delaunay triangulation; computed in O(n log n) in the plane; in higher dimension O(n**(2 - 2/(ceil(d/2)+1) + eps)) (Agarwal et al.)` |
| 409 | `6713a4de` | `Rule` | `Second-Best MST` | `found by swapping an edge: for each non-tree edge, replace the heaviest tree edge on its path; O(m log n)` |
| 410 | `b2a0446a` | `Rule` | `MST Sensitivity` | `tolerance of a tree edge or non-tree edge computed in O(m alpha) (Pettie); MST of a dynamic graph updated in O(sqrt n) per change (Eppstein et al.), polylog (Holm et al., fully dynamic O(log**4 n))` |
| 411 | `20e231b4` | `Rule` | `Degree-Constrained MST` | `NP-hard; Furer-Raghavachari gives an additive +1 approximation for minimum degree spanning tree` |
| 412 | `a91f3615` | `Rule` | `Minimum Degree Spanning Tree` | `NP-hard (Hamiltonian path); local search gives a tree of degree at most OPT + 1 (Furer-Raghavachari 1994)` |
| 413 | `07f1555b` | `Rule` | `Bounded Diameter and Hop MST` | `NP-hard; minimum diameter spanning tree by absolute center O(nm); shallow-light trees (Awerbuch-Baratz-Peleg, Khuller-Raghavachari-Young) trade root distance and weight` |
| 414 | `a911d67b` | `Rule` | `Maximum Leaf Spanning Tree` | `NP-hard; 2-approximation (Solis-Oba) via local expansion` |
| 415 | `af13152d` | `Rule` | `Minimum Spanning Tree Randomness` | `expected MST weight of complete graph with uniform [0,1] edge weights tends to zeta(3) = 1.2020569 (Frieze 1985)` |
| 416 | `bbdc4b9b` | `Rule` | `Minimum Arborescence Chu-Liu/Edmonds` | `directed MST rooted at r: for each non-root pick min incoming edge, contract cycles with reduced weights; O(nm), O(m + n log n) (Gabow-Galil-Spencer-Tarjan)` |
| 417 | `45c8058b` | `Rule` | `Arborescence Polytope Edmonds` | `system x(delta_in(v)) = 1 for v != r and x(delta_in(S)) >= 1 for S subset V - r nonempty is integral for min arborescence` |
| 418 | `5f9c9556` | `Rule` | `Optimum Branching` | `max weight branching (forest of in-degree <= 1) solved by the same contraction method` |
| 419 | `c431c776` | `Rule` | `Minimum Cost Spanning Tree Directed Dual` | `dual of arborescence LP via packing of directed cuts; Frank proves algorithmic aspects of the Lucchesi-Younger theorem` |
| 420 | `2b1ac44d` | `Rule` | `Matroid Greedy Optimality` | `see Greedy Algorithm for Matroids (matching part); applies to spanning trees as graphic matroid bases` |
| 421 | `e8c5ef5d` | `Rule` | `Graphic Matroid` | `independent sets = forests; bases = spanning trees; rank r(A) = n - c(A) where c is the number of components of (V, A)` |
| 422 | `7c698a45` | `Rule` | `Cographic and Bond Matroid` | `dual of graphic matroid; bases are complements of spanning trees; planar graphs have dual graph matroid` |
| 423 | `7236de6e` | `Rule` | `Uniform Matroid U(k,n)` | `independent sets are all subsets of size <= k; number of bases C(n,k); dual U(n-k,n)` |
| 424 | `2eccb16a` | `Rule` | `Linear and Representable Matroids` | `independent sets = linearly independent columns of a matrix; binary, ternary, regular (representable over all fields) classes` |
| 425 | `c4eae54d` | `Rule` | `Regular Matroid and TU` | `a matroid is regular iff it is representable by a TU matrix (Tutte); Seymour decomposition` |
| 426 | `a747f35c` | `Rule` | `Binary Matroid Characterisation` | `Tutte: binary iff no U(2,4) minor; regular iff binary without F7 and F7* minors; graphic iff no U(2,4), F7, F7*, M*(K5), M*(K3,3) minors` |
| 427 | `719c1e81` | `Rule` | `Rota Conjecture` | `for every finite field F_q the excluded minors of F_q-representable matroids are finite in number; proved by Geelen-Gerards-Whittle (announcement 2014)` |
| 428 | `67d6e3a8` | `Rule` | `Matroid Rank Axioms` | `r(A) <= \|A\|, monotone, submodular; independent iff r(A) = \|A\|; circuit elimination axiom for circuits` |
| 429 | `78a16cf8` | `Rule` | `Matroid Union and Truncation` | `union of matroids is a matroid, truncation to rank k and direct sum preserve matroid structure` |
| 430 | `4bcbf88e` | `Rule` | `Transversal and Gammoid Matroids` | `independent sets are matchable subsets (transversal) or linkable subsets in a digraph (gammoid; strict gammoid duals); matroids by Edmonds-Fulkerson and Mason` |
| 431 | `82fdab18` | `Rule` | `Laminar and Partition Matroid` | `partition matroid independent sets have at most b_i from block B_i; laminar generalises; common in assignment and diversity constraints` |
| 432 | `63cd642f` | `Rule` | `Matroid Basis Exchange Graph and Polytope` | `base polytope P_B = {x in P(M) : x(E) = r(E)} has edges between bases differing by one exchange; integer decomposition property holds` |
| 433 | `ed989cd9` | `Rule` | `Matroid Polytope Edmonds` | `independent set polytope is {x >= 0 : x(A) <= r(A) for all A}; separation via submodular minimisation, for graphic matroid through min cut (Padberg-Wolsey, Cunningham)` |
| 434 | `d0cb1f29` | `Rule` | `Submodular Matroid Rank Greedy` | `greedy gives 1/2 for max weight of intersection of two matroids and 1/p for p matroids; local search gives 1/(p - 1 + eps) (Lee-Sviridenko-Vondrak)` |
| 435 | `ecefc6d8` | `Rule` | `k-Matroid Intersection Hardness` | `NP-hard for k >= 3 (three-dimensional matching), local search ratio k/2 + eps for max cardinality of k-matroid intersection (Hurkens-Schrijver)` |
| 436 | `14defb3d` | `Rule` | `Hurkens-Schrijver Local Search` | `for k-set packing local search with swaps of size t gives ratio k/2 + eps; for k-dimensional matching ratio (k + 1)/2 improved to k/2 + eps with Cygan` |
| 437 | `891f52e6` | `Rule` | `Gammoid and Path Cover Duality` | `Pym: max flow structure of linkages gives matroid structure; strict gammoids are duals of transversal matroids` |
| 438 | `f9370e3d` | `Rule` | `Spanning Tree Polytope Edmonds` | `x(E) = n - 1, x(E(S)) <= \|S\| - 1 for S, x >= 0; extended formulations of polynomial size exist (Martin) using flow variables or n**3 variables` |
| 439 | `548cb14c` | `Rule` | `Spanning Tree Polytope Extension Complexity` | `polynomial extended formulation exists for spanning tree but for the perfect matching polytope any extended formulation has size 2**Omega(n) (Rothvoss 2014)` |
| 440 | `9eb27c32` | `Rule` | `Extension Complexity` | `smallest LP describing a polytope as projection; TSP polytope has 2**Omega(n) (Fiorini-Massar-Pokutta-Tiwary-de Wolf; Rothvoss for matching); lower bounds via nonnegative rank of slack matrix (Yannakakis)` |
| 441 | `7014b400` | `Rule` | `Steiner Forest and Prize-Collecting` | `primal-dual 2-approximation (Agrawal-Klein-Ravi, Goemans-Williamson 2 - 1/(n-1)); Prize-collecting Steiner tree 1.79 (Ahmadi et al.)` |
| 442 | `d9f8034a` | `Rule` | `Network Design Survivability` | `Jain iterative rounding gives 2-approximation for survivable network design (edge connectivity requirements); basic LP solutions have an edge of value >= 1/2` |
| 443 | `e52ddec1` | `Rule` | `Iterative Rounding Method` | `exploit that extreme points of the LP have a variable with value at least 1/2 (or a degree-bounded property) and recurse; Lau-Ravi-Singh book` |
| 444 | `ccbabe67` | `Rule` | `Bounded Degree Spanning Tree Iterative Rounding` | `Singh-Lau obtain a tree of cost at most OPT with degree at most b + 1; Steiner tree plus one` |
| 445 | `30e3ede7` | `Rule` | `Thin Trees` | `a spanning tree crossing every cut in at most an alpha fraction of the cut capacity; Asadpour et al. get O(log n / log log n) for asymmetric TSP; Anari-Oveis Gharan show the ATSP integrality gap is O(polyloglog n); constant-factor approximation by Svensson-Tarnawski-Vegh` |
| 446 | `aaa37d6b` | `Rule` | `Tree Packing Greedy Thorup-Karger` | `greedy packing of spanning trees gives near-optimal fractional tree packing, used for min cut and for network reliability bounds` |


### Part P07 — TSP AND VEHICLE ROUTING  (leaves 447..524)


#### P07.C01 Travelling Salesman Problem  (leaves 447..500, 54 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 447 | `bade5121` | `Rule` | `TSP Definition` | `min weight Hamiltonian cycle in a complete weighted graph; symmetric, asymmetric, metric (triangle inequality) and Euclidean variants` |
| 448 | `77b91bf5` | `Rule` | `TSP NP-Hardness and Inapproximability` | `general TSP has no polynomial approximation of any ratio unless P = NP; metric TSP not approximable below 123/122 (Karpinski-Lampis-Schmied) unless P = NP` |
| 449 | `c23872a0` | `Rule` | `Held-Karp Dynamic Program` | `D(S, j) = min over i in S - {j} of D(S - {j}, i) + c_ij; time O(2**n n**2), space O(2**n n); checked against brute force for n <= 8 in textbook tests` |
| 450 | `611ae4c9` | `Rule` | `Hamiltonian Cycle Counting Inclusion-Exclusion` | `Karp, Bellman: O(2**n poly) time and polynomial space using inclusion-exclusion over vertex subsets` |
| 451 | `8cecb9ec` | `Rule` | `Subtour Elimination LP Held-Karp Bound` | `min sum c_e x_e with x(delta(v)) = 2, x(delta(S)) >= 2, 0 <= x <= 1; value within factor 3/2 of optimum for metric TSP (Wolsey, Shmoys-Williamson), conjectured 4/3` |
| 452 | `b2301174` | `Rule` | `Held-Karp Integrality Gap Lower Bound` | `at least 4/3 for metric symmetric TSP (graph with two triangle-like gadgets); 4/3 conjecture (Goemans)` |
| 453 | `ec1bb22a` | `Rule` | `One-Tree Bound` | `minimum 1-tree (MST on n-1 nodes plus two cheapest edges at the removed node) is a lower bound; with Lagrangian node penalties pi it equals the Held-Karp bound (Held-Karp 1970)` |
| 454 | `fa186acd` | `Rule` | `Held-Karp Ascent` | `subgradient optimisation of node potentials pi where degree deviation d_i - 2 gives the subgradient; produces bounds within 0.7-0.8 percent of optimal on random Euclidean instances` |
| 455 | `f5e9bd78` | `Rule` | `Double Tree Heuristic` | `depth-first walk on MST doubles edges and shortcuts; ratio 2 for metric TSP` |
| 456 | `1773b085` | `Rule` | `Christofides Algorithm` | `MST plus min-weight perfect matching on odd-degree vertices, Euler tour, shortcut; ratio 3/2 for metric TSP (Christofides 1976, Serdyukov); time O(n**3)` |
| 457 | `27c05b3f` | `Rule` | `Christofides Tightness` | `ratio 3/2 is tight for the algorithm on a graph with an MST and shortcut structure (n odd path-like example)` |
| 458 | `87d41f52` | `Rule` | `Karlin-Klein-Oveis Gharan Improvement` | `randomised algorithm with ratio 3/2 - 10**-36 for metric TSP via max-entropy sampling of spanning trees (2021)` |
| 459 | `b1540337` | `Rule` | `Path TSP and Zenklusen` | `s-t path TSP has 3/2 ratio by Zenklusen 2019; Sebo-van Zuylen earlier 8/5` |
| 460 | `45983dc5` | `Rule` | `Asymmetric TSP Approximation` | `O(log n / log log n) (Asadpour et al. 2010), then O(1) factor by Svensson-Tarnawski-Vegh (506), improved to 17 + eps, then 22 by Traub-Vygen; via reduction to local connectivity` |
| 461 | `8c3cb7aa` | `Rule` | `ATSP Lower Bound Hardness` | `no better than 75/74 unless P = NP (Karpinski et al.)` |
| 462 | `3404f513` | `Rule` | `Euclidean TSP PTAS Arora` | `(1 + eps)-approximation in n (log n)**O((sqrt 2 / eps)**(d-1)) time via dissection and portal DP with random shifts; Mitchell similar; Rao-Smith n log n` |
| 463 | `d769570d` | `Rule` | `Arora Structure Theorem` | `with random shift quadtree dissection there is a (1+eps)-approximate tour that crosses cell boundaries only at m portals and at most r times with m = O(log n / eps), r = O(1/eps)` |
| 464 | `6e31019b` | `Rule` | `Euclidean TSP Constants` | `for n uniform random points in the unit square the optimal tour length is about beta sqrt(n A) with beta approx 0.7124 (Beardwood-Halton-Hammersley theorem, limit exists almost surely)` |
| 465 | `43565876` | `Rule` | `Space-Filling Curve Heuristic` | `Platzman-Bartholdi tour from Sierpinski curve ordering, O(n log n), ratio O(log n) worst case and about 25 percent over optimal on random instances` |
| 466 | `ded2c444` | `Rule` | `Nearest Neighbour Heuristic` | `ratio Theta(log n) worst case for metric TSP (Rosenkrantz-Stearns-Lewis); about 25 percent above Held-Karp bound on random Euclidean` |
| 467 | `f697a4d8` | `Rule` | `Greedy Edge Heuristic` | `ratio O(log n) worst case; about 14-18 percent above optimum on random instances (Johnson-McGeoch)` |
| 468 | `ee3b4227` | `Rule` | `Insertion Heuristics` | `nearest, farthest, cheapest insertion; farthest insertion about 10 percent above on random instances; nearest and cheapest insertion have ratio 2` |
| 469 | `35aaa438` | `Rule` | `Savings Heuristic Clarke-Wright for TSP` | `ratio Theta(log n) worst case; about 12 percent over on random instances; basis of vehicle routing savings` |
| 470 | `2135dca0` | `Rule` | `2-Opt Move` | `replace two edges (a,b),(c,d) by (a,c),(b,d) when it shortens; local optimum within 5 percent of Held-Karp on random Euclidean with neighbour lists and don't-look bits` |
| 471 | `2d2991dc` | `Rule` | `2-Opt Worst Case` | `exponential number of steps possible (Lueker, Englert-Roglin-Voecking), smoothed polynomial (Manthey-Veenstra O(n**4 phi))` |
| 472 | `ec97eba2` | `Rule` | `3-Opt and Or-Opt` | `segment insertion and exchange of three edges; O(n**3) neighbourhood; 3-opt average 3 percent above Held-Karp bound` |
| 473 | `55c8c7c6` | `Rule` | `Lin-Kernighan` | `variable-depth sequence of exchanges with positive gain criterion; about 2 percent above Held-Karp on random instances; O(n**2.2) empirical` |
| 474 | `a8b2c0fc` | `Rule` | `Chained Lin-Kernighan` | `kicks (double-bridge) then LK; 1 percent over optimum within N steps (Applegate-Cook-Rohe)` |
| 475 | `6e49f608` | `Rule` | `Or-Opt Double Bridge` | `double bridge is a non-sequential 4-exchange that LK cannot undo; used as a kick` |
| 476 | `639ced84` | `Rule` | `LKH Algorithm Helsgaun` | `5-opt basic move with alpha-nearness candidate sets (1-tree sensitivity) and Held-Karp ascent; typically optimum on instances of thousands of nodes` |
| 477 | `728d0387` | `Rule` | `Alpha-Nearness` | `alpha(i,j) = c_ij - largest edge on the path in the minimum 1-tree between i and j; five alpha-nearest neighbours contain the optimal tour edges for almost all edges on random sets` |
| 478 | `103dfd6a` | `Rule` | `Edge Assembly Crossover` | `best-known genetic algorithm EAX (Nagata-Kobayashi) solves instances up to 200,000 cities to within 0.01 percent` |
| 479 | `c69e0bdd` | `Rule` | `Concorde Solver` | `branch and cut with cuts from subtour, 2-matching/blossom, comb, path, star, and clique tree, plus local cuts, Chained LK for tours; optimal solutions up to 85,900 cities (pla85900, 2006) and large instances over 10**5 cities solved with LKH bounds` |
| 480 | `37483e1d` | `Rule` | `Cutting Plane Separation for TSP` | `subtour by min cut (Padberg-Rinaldi), blossoms by Padberg-Rao on odd cuts in O(n**2 ... ), combs heuristically via fractional connected components (Grotschel-Holland)` |
| 481 | `2e1bde47` | `Rule` | `Blossom Inequality for TSP` | `2-matching x(delta(H)) + x(T) >= 3 with handle H and odd family of teeth edges; special case of comb` |
| 482 | `599c5fa6` | `Rule` | `Clique-Tree Inequalities` | `Grotschel-Pulleyblank; generalised combs with intersecting handles and teeth in a tree structure` |
| 483 | `a990838f` | `Rule` | `Hypohamiltonian Facets of TSP` | `Naddef-Rinaldi; facet classes known: comb, clique tree, path, ladder, crown, domino parity (Letchford-Lodi)` |
| 484 | `e5f842f8` | `Rule` | `TSP Polytope Dimension` | `dimension of the symmetric TSP polytope on n >= 3 nodes is n(n-3)/2; the asymmetric one is n**2 - 3n + 1` |
| 485 | `ebfce0fa` | `Rule` | `TSP Polytope Adjacency` | `the TSP polytope has diameter at most 2 (Papadimitriou) but vertex adjacency NP-complete` |
| 486 | `adafb087` | `Rule` | `2-Matching and Degree Relaxation` | `assignment relaxation (ATSP) gives bound often 1-2 percent below; Patching (Karp) heuristics reconstruct tours from cycle covers` |
| 487 | `74a68bfe` | `Rule` | `Karp Partitioning Algorithm` | `partition the plane into cells of about t points, solve each exactly, patch; ratio 1 + O(1/sqrt t) asymptotically optimal for random uniform` |
| 488 | `7ca47c2c` | `Rule` | `Euclidean TSP with Neighbourhoods` | `no PTAS in general; PTAS for fat unit disks (Mitchell, Dumitrescu-Mitchell)` |
| 489 | `6da9eb2d` | `Rule` | `Bottleneck TSP` | `min max edge; ratio 2 via square of a 2-connected graph (Parker-Rardin); no better than 2 for general unless P = NP` |
| 490 | `c24edbde` | `Rule` | `Graphic TSP` | `Momke-Svensson 1.461; Sebo-Vygen 7/5 for graph metric TSP via ear decompositions of cubic bipartite structure` |
| 491 | `ed84d93b` | `Rule` | `Max TSP and Max Weight Hamiltonian` | `7/9-approx by Paluch et al; 3/4 is simple matching-based` |
| 492 | `44e1a826` | `Rule` | `TSP with Time Windows` | `even feasibility is NP-complete; exact pseudo-polynomial DP of Dumas et al. with state (set, last, time); label-correcting` |
| 493 | `4ce3b32d` | `Rule` | `Prize-Collecting TSP and Orienteering` | `orienteering admits 2 + eps approximation (Chekuri-Korula-Pal) in the rooted case; points-collecting TSP with penalties 1.915` |
| 494 | `08de6683` | `Rule` | `k-TSP and Minimum Latency` | `k-TSP 2-approx (Garg), minimum latency (travelling repairman) 3.59 (Chaudhuri et al.), 3.03 by Archer-Levin-Williamson` |
| 495 | `565a9885` | `Rule` | `Hamiltonian Cycle Thresholds Random Graphs` | `G(n,p) is Hamiltonian w.h.p. if p >= (ln n + ln ln n + omega(1))/n (Komlos-Szemeredi, Bollobas); Posa rotation-extension technique; delivers a poly-time algorithm w.h.p.` |
| 496 | `6ec50f9e` | `Rule` | `Posa Rotation` | `given a longest path P = v1..vk, a chord v_k v_i yields a new path v1..v_i v_k .. v_(i+1) with a different endpoint; expansion of the endpoint set implies Hamiltonicity` |
| 497 | `2d1f86f4` | `Rule` | `Dirac Theorem` | `min degree >= n/2 (n >= 3) implies Hamiltonian; Ore: d(u) + d(v) >= n for non-adjacent u, v; Chvatal-Erdos: connectivity at least independence number` |
| 498 | `f81bd51d` | `Rule` | `Chvatal Closure` | `G is Hamiltonian iff its closure (add edges between pairs with d(u)+d(v) >= n repeatedly) is; used for degree conditions (Bondy-Chvatal)` |
| 499 | `8af0b5b5` | `Rule` | `Tutte Theorem on 4-Connected Planar Graphs` | `every 4-connected planar graph is Hamiltonian; Tait conjecture on 3-connected cubic planar graphs is false (Tutte graph)` |
| 500 | `731268ef` | `Rule` | `Hamiltonian Cycle Complexity` | `NP-complete even for planar cubic 3-connected graphs (Garey-Johnson-Tarjan); polynomial on interval graphs, cographs, bounded treewidth in 2**O(tw) via rank-based (Bodlaender et al. cut and count)` |


#### P07.C02 Vehicle Routing  (leaves 501..524, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 501 | `4ae8c627` | `Rule` | `Vehicle Routing Problem Definition` | `depot, customers with demands q_i, k vehicles of capacity Q; CVRP minimises total route length; generalises TSP` |
| 502 | `29c66291` | `Rule` | `CVRP Approximation` | `Christofides-based iterated tour partitioning: ratio 1 + alpha for TSP ratio alpha with unlimited... Haimovich-Rinnooy Kan tour partitioning ratio 1 + (1 - 1/Q) alpha; Euclidean PTAS (Das-Mathieu) for fixed capacity quasi-polynomial` |
| 503 | `528e5c40` | `Rule` | `Tour Partitioning Heuristic Haimovich-Rinnooy Kan` | `cut a TSP tour into segments of total demand <= Q; length at most (1 + 1 - 1/Q) alpha OPT with 2 sum d(0,i) q_i / Q lower bound` |
| 504 | `758b8641` | `Rule` | `Clarke-Wright Savings Algorithm` | `s_ij = c_0i + c_0j - c_ij merged in decreasing order subject to capacity; O(n**2 log n); typically 5-10 percent above best known on benchmark sets` |
| 505 | `3e011753` | `Rule` | `Sweep Algorithm Gillett-Miller` | `order customers by polar angle and cut into capacity routes; about 10-20 percent worse than savings` |
| 506 | `9cf48022` | `Rule` | `Set Partitioning Formulation for VRP` | `columns = feasible routes with cost c_r, rows = customers; LP via column generation with pricing = elementary shortest path problem with resource constraints (ESPPRC), strongly NP-hard; ng-route relaxation (Baldacci-Mingozzi-Roberti) and Decremental State Space Relaxation strengthen` |
| 507 | `727f46d2` | `Rule` | `Resource Constrained Shortest Path RCSPP` | `label setting with dominance (cost <= and resource <= ), pseudo-polynomial; bidirectional labelling (Righini-Salani) halves effort; completion bounds` |
| 508 | `f309ee8f` | `Rule` | `Cut-and-Column Generation Branch-Cut-and-Price` | `robust capacity cuts and rounded capacity inequalities plus subset-row cuts (Jepsen et al.) closed large CVRP sets (Pecin-Pessoa-Poggi-Uchoa 2017) up to hundreds of customers` |
| 509 | `8497b735` | `Rule` | `Rounded Capacity Inequality` | `x(delta(S)) >= 2 ceil(q(S)/Q) for every customer set S; separation heuristics (connected components, greedy shrinking) and exact for tree-like (Lysgaard) via CVRPSEP` |
| 510 | `c0cf2c57` | `Rule` | `Subset-Row Cuts` | `Jepsen-Petersen-Spoorendonk 3-row subset-row inequalities sum floor(k/2 ...) for set partitioning, rank-1 Chvatal-Gomory with multipliers 1/2; strongly improve the root bound` |
| 511 | `90336647` | `Rule` | `Two-Index and Three-Index Formulations` | `vehicle flow x_e (undirected) with capacity cuts, versus x_ijk with vehicle index; two-index is weaker per cut but compact` |
| 512 | `f42d2e99` | `Rule` | `Vehicle Routing Heuristic HGS` | `hybrid genetic search with split algorithm decoding and local search (Vidal) is state of the art for CVRP, within 0.2 percent on X instances at n in 100-1000` |
| 513 | `14ae72ee` | `Rule` | `Split Algorithm Prins` | `given a giant tour, optimal partition into capacity-feasible routes by shortest path on the auxiliary DAG in O(n B) with B maximum number of customers per route, O(n) with monotone queue for unconstrained length` |
| 514 | `ff81927e` | `Rule` | `Adaptive Large Neighbourhood Search for VRP` | `destroy by random, worst or related removal, repair by greedy/regret insertion with adaptive weights (Ropke-Pisinger); handles pickup-delivery, time windows` |
| 515 | `9067e339` | `Rule` | `Regret Insertion` | `regret-k value for customer i is sum over j=2..k of (cost of j-th best insertion - cost of best); insert maximum regret first` |
| 516 | `859a134f` | `Rule` | `Cross-Exchange and Relocate Moves` | `inter-route neighbourhood exchanging tails or segments, 2-opt*, swap*; SWAP* evaluates exchange of two customers reinserted in best positions (Vidal 2022)` |
| 517 | `532d9aba` | `Rule` | `Fast Neighbourhood Evaluation` | `sequence concatenation with preprocessed time, load and duration data gives O(1) feasibility checks for 2-opt* and relocate in VRPTW (Vidal et al.)` |
| 518 | `e15bd783` | `Rule` | `Vehicle Routing with Time Windows` | `routes must visit customers in windows; branch and price on ng-route relaxation solves Solomon instances of 100 customers routinely; heuristic solution quality tracked with Gehring-Homberger sets up to 1000` |
| 519 | `f1a404f8` | `Rule` | `Pickup and Delivery and Dial-a-Ride` | `precedence and pairing; LP via PDPTW set partitioning; LNS with shaw-removal` |
| 520 | `98ee80ab` | `Rule` | `Capacitated Arc Routing Problem` | `edges with demands; NP-hard even on a tree; Golden-Wong 1/2 hardness of 0.5 + eps approximation; relaxed with branch-and-cut (Belenguer-Benavent, Longo)` |
| 521 | `dc08207f` | `Rule` | `Inventory Routing and Location Routing` | `combined problems; metaheuristics dominate; exact methods only up to small sizes` |
| 522 | `d0a0fc28` | `Rule` | `Stochastic and Robust VRP` | `a priori optimisation with probabilistic customers; recourse via restocking; adjustable robust formulations` |
| 523 | `42f81f26` | `Rule` | `Dynamic Vehicle Routing Competitive Ratio` | `online TSP on the line with release times has competitive ratio 1.64 (Ausiello et al.) for closed, tight 1.5 variants; online algorithms: replan and ignore` |
| 524 | `5ec8ee13` | `Rule` | `Quantum and ML Methods for Routing` | `neural construction heuristics (attention model, Kool et al.) approach 1-3 percent gap on n=100 TSP; guarantee-free; used to warm start local search` |


### Part P08 — KNAPSACK, PACKING, SCHEDULING AND COVERING  (leaves 525..619)


#### P08.C01 Knapsack Problems  (leaves 525..545, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 525 | `7303ced6` | `Rule` | `0-1 Knapsack Problem` | `max sum v_j x_j subject to sum w_j x_j <= W, x in {0,1}; weakly NP-hard; DP in O(nW) pseudo-polynomial time; checked against brute force on random n=8 instances` |
| 526 | `a6574e65` | `Rule` | `Knapsack DP Recurrence` | `F(j, c) = max(F(j-1, c), F(j-1, c - w_j) + v_j); profit-indexed DP G(j, p) = min weight for profit p gives O(n P) with P = sum v` |
| 527 | `3403ae49` | `Rule` | `Knapsack Greedy Half Approximation` | `the better of the density-sorted greedy fill and the best single item has value at least OPT/2` |
| 528 | `232d384e` | `Rule` | `Knapsack LP Bound Dantzig` | `sort by v/w, fractional break item s gives bound z_LP = sum_(j<s) v_j + (W - sum w) v_s/w_s; z_LP - z_IP < v_s` |
| 529 | `f9242654` | `Rule` | `Knapsack FPTAS Ibarra-Kim` | `scale profits by K = eps P_max / n and run profit DP: (1 - eps)-approximation in O(n**2 / eps) time; Lawler improves to O(n log(1/eps) + 1/eps**4)` |
| 530 | `81dd4a39` | `Rule` | `Knapsack FPTAS State of the Art` | `O~(n + 1/eps**(9/4)) by Jin 2019 via (max,+) convolution, matching conditional lower bounds up to subpolynomial factors under (min,+)-convolution hypothesis` |
| 531 | `d13bbb91` | `Rule` | `Knapsack Core Algorithm` | `Balas-Zemel: only items near the break item (the core) matter; Pisinger's Expknap/Minknap solve most random instances of n=10**4 in milliseconds` |
| 532 | `714b1cd2` | `Rule` | `Knapsack Hard Instances` | `strongly correlated (v = w + c), subset-sum (v = w) and inverse strongly correlated instances are hard for B&B; Pisinger classes` |
| 533 | `6da27c26` | `Rule` | `Subset Sum` | `given integers decide a subset with sum t; Bellman DP O(n t); Horowitz-Sahni meet in the middle O(2**(n/2) poly); Schroeppel-Shamir O(2**(n/2)) time and O(2**(n/4)) space; Bringmann O~(n + t) randomised` |
| 534 | `f842460d` | `Rule` | `Subset Sum Bounded Improvement` | `Koiliaris-Xu deterministic O~(sqrt(n) t); Bringmann O~(n + t); no t**(1-eps) 2**o(n) unless SETH fails` |
| 535 | `b7633f41` | `Rule` | `Unbounded Knapsack` | `items with unlimited copies, F(c) = max over j of F(c - w_j) + v_j in O(nW); Dantzig bound with best density; periodicity of optimal solutions for large W (Gilmore-Gomory)` |
| 536 | `ec4045cb` | `Rule` | `Bounded Knapsack Binary Splitting` | `copies b_j represented by items of multiplicities 1, 2, 4, ..., remainder, O(sum log b_j) items` |
| 537 | `0b662b42` | `Rule` | `Multiple Knapsack Problem` | `m knapsacks; NP-hard in the strong sense; no FPTAS unless P = NP; PTAS by Chekuri-Khanna; EPTAS by Jansen` |
| 538 | `116f6755` | `Rule` | `Multidimensional Knapsack` | `d resource constraints; no FPTAS for d >= 2 unless P = NP (Kulik-Shachnai); PTAS by Frieze-Clarke; LP-based heuristics common` |
| 539 | `78904043` | `Rule` | `Quadratic Knapsack` | `max sum over pairs; NP-hard in strong sense; no PTAS under hypotheses (planted clique-like); O(n**(2/5)) approximation (Taylor)` |
| 540 | `ace619f9` | `Rule` | `Knapsack Cover Inequalities` | `for the minimum knapsack and for capacitated covering, sum_(j not in A) min(u_j, D(A)) x_j >= D(A) with D(A) the residual demand of A; cuts the LP gap from unbounded to 2 (Carr et al.)` |
| 541 | `1769c4b2` | `Rule` | `Knapsack Cover Rounding` | `Carnes-Shmoys primal-dual 2-approx for min-knapsack; Bansal-Pruhs for general capacitated covering with such inequalities; Wolsey flow cover is a relative` |
| 542 | `a16b4b83` | `Rule` | `Knapsack Polytope Facets` | `minimal cover and lifted cover inequalities; 0-1 knapsack polytope has many facets (Balas, Wolsey, Zemel); separation NP-hard (Klabjan-Nemhauser-Tovey)` |
| 543 | `0f0dfa3e` | `Rule` | `Frobenius Coin Problem` | `largest integer not representable as nonnegative combination of coprime a_1..a_k; g(a,b) = ab - a - b; computing the Frobenius number is NP-hard in general (Ramirez Alfonsin) but polynomial for fixed k (Kannan)` |
| 544 | `aab38e54` | `Rule` | `Change-Making Problem` | `min number of coins; DP in O(nV); greedy optimal for canonical coin systems (checked in O(n**3) by Pearson); NP-hard for general input` |
| 545 | `f5a9af8a` | `Rule` | `Online Knapsack Competitive Ratio` | `for removable items competitive ratio 1/ phi = 0.618 where phi is the golden ratio; no better for general deterministic; with size-to-value bound ratio ln(U/L) + 1 (Zhou-Chakrabarty-Lukose)` |


#### P08.C02 Bin Packing  (leaves 546..561, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 546 | `cec77770` | `Rule` | `Bin Packing Problem` | `pack items of size in (0,1] into the fewest unit bins; strongly NP-hard; partition reduction shows no approximation better than 3/2 unless P = NP` |
| 547 | `c922daf8` | `Rule` | `First Fit Bound` | `FF(L) <= floor(17 OPT / 10) (Dosa-Sgall tight, exact bound 1.7 OPT), asymptotic ratio 17/10 (Johnson-Demers-Ullman-Garey-Graham)` |
| 548 | `fa2dcbc5` | `Rule` | `First Fit Decreasing Bound` | `FFD(L) <= 11/9 OPT + 6/9 (Dosa 2007 tight); asymptotic ratio 11/9 = 1.2222` |
| 549 | `8c0a980d` | `Rule` | `Best Fit and Next Fit Ratios` | `BF asymptotic ratio 17/10 like FF; NF ratio exactly 2; Next Fit Decreasing 1.691 (harmonic series 1 + 1/2 + 1/6 + 1/42 + ... = 1.69103)` |
| 550 | `d9517734` | `Rule` | `Harmonic Algorithm Lee-Lee` | `online with classes (1/(k+1), 1/k]; asymptotic ratio 1.69103 as k grows; Super Harmonic by Seiden 1.58889; best known online lower bound 1.54278 (Balogh et al.)` |
| 551 | `dcc77b9f` | `Rule` | `Online Bin Packing Bounds` | `best known online algorithm ratio 1.57829 (Balogh-Bekesi-Dosa-Epstein-Levin), lower bound 1.54278; offline hardness 3/2 for absolute ratio` |
| 552 | `44b207f9` | `Rule` | `Offline Bin Packing Asymptotic` | `Karmarkar-Karp 1982 gives OPT + O(log**2 OPT) via rounding and configuration LP; Hoberg-Rothvoss OPT + O(log OPT) (2017)` |
| 553 | `bcfd687d` | `Rule` | `Fernandez de la Vega-Lueker Scheme` | `for any eps asymptotic (1 + eps) PTAS: group large items into 1/eps**2 rounds sizes, solve exactly, add small items by first fit` |
| 554 | `b8dd1b23` | `Rule` | `Bin Packing Gap Results` | `Rothvoss showed OPT_LP-gap at most O(log OPT) from the pattern LP; Eisenbrand-Palvolgyi-Rothvoss discrepancy approach; Beck's three-permutations` |
| 555 | `ca30f242` | `Rule` | `Beck Three Permutations Problem` | `discrepancy of three permutations of [n] is O(1) if the Beck-Fiala type conjecture holds; Newman-Neiman-Nikolov show Omega(log n) lower bound` |
| 556 | `20a7e163` | `Rule` | `Bin Covering` | `maximise the number of bins filled to at least 1; asymptotic PTAS (Csirik-Johnson-Kenyon), APTAS and no AFPTAS; online ratio 1/2 asymptotic worst` |
| 557 | `5e360386` | `Rule` | `Vector Bin Packing` | `d-dimensional; no APTAS for d >= 2 unless P = NP; O(ln d) approximation by Bansal-Caprara-Sviridenko; improved to ~1.405 + ln d in some regimes` |
| 558 | `58a796c9` | `Rule` | `Cutting Stock Problem Gilmore-Gomory` | `pattern LP with column generation (knapsack pricing); LP rounding gives OPT + O(1) nearly always (modified round-up property)` |
| 559 | `3345e06f` | `Rule` | `Guillotine Cutting and Strip Packing` | `strip packing NF-DH ratio 2, FFDH 1.7, Steinberg's algorithm 2 absolute; Kenyon-Remila APTAS for 2D strip; Harren et al. 5/3 + eps` |
| 560 | `31047071` | `Rule` | `2D Bin Packing Hardness` | `asymptotic approximation ratio below 1.0 .. does not admit APTAS (Bansal-Sviridenko); best ratio about 1.405 (Bansal-Khan)` |
| 561 | `5f6600a6` | `Rule` | `Rectangle Packing Landscape` | `Maximum independent set of rectangles O(log log n) approximation (Chalermsook-Chuzhoy) and constant for squares via PTAS; polynomial time constant 2 + eps for packing axis-parallel rectangles in some regimes (Mitchell, Adamaszek-Wiese QPTAS)` |


#### P08.C03 Scheduling  (leaves 562..593, 32 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 562 | `d876b113` | `Rule` | `Scheduling Notation Graham` | `alpha \| beta \| gamma triple of machine environment, job characteristics, objective; examples P\|\|Cmax, 1\|prec\|sum wjCj, R\|\|sum Cj` |
| 563 | `1ece1355` | `Rule` | `Identical Machines Makespan P\|\|Cmax` | `strongly NP-hard; List Scheduling ratio 2 - 1/m (Graham 1966); LPT ratio 4/3 - 1/(3m) (Graham 1969)` |
| 564 | `6a4c8127` | `Rule` | `LPT Tight Instances` | `with m machines and jobs 2m, 2m-1, 2m-1, ..., m+1, m+1, m the LPT makespan is 4m-1 versus optimum 3m, ratio 4/3 - 1/(3m)` |
| 565 | `b380de19` | `Rule` | `PTAS for P\|\|Cmax` | `Hochbaum-Shmoys dual approximation with binary search and bin packing rounding in O((n/eps)**(1/eps**2)); EPTAS by Alon et al., Jansen-Klein-Verschae 2**O(1/eps log**3(1/eps)) + poly` |
| 566 | `2110d5c6` | `Rule` | `MULTIFIT Algorithm` | `bin packing with FFD and binary search on capacity; ratio 13/11 (Yue), conjectured 1.2 originally, tight at 13/11` |
| 567 | `b86c737a` | `Rule` | `Unrelated Machines R\|\|Cmax` | `Lenstra-Shmoys-Tardos 2-approximation by LP rounding; no ratio below 3/2 unless P = NP; Shchepin-Vakhania 2 - 1/m improvements` |
| 568 | `68eac26e` | `Rule` | `Lenstra-Shmoys-Tardos Rounding` | `the LP with threshold T has an extreme point with at most m + n nonzero variables so the bipartite support is a pseudoforest and jobs can be assigned with extra at most T` |
| 569 | `44f9f042` | `Rule` | `Santa Claus Max-Min Fairness` | `restricted assignment; configuration LP gives O(1)-approx (Feige, Asadpour-Feige-Saberi; Bamas et al. 4 + eps constructive); general unrelated O(sqrt(m) log**3 m)-type` |
| 570 | `731059cb` | `Rule` | `Scheduling Weighted Completion Time 1\|\|sum wjCj` | `Smith ratio rule (Wj/pj decreasing) is optimal; with precedence constraints NP-hard, 2-approximation by LP (Hall-Schulz-Shmoys-Wein, Schulz, Chudak-Hochbaum)` |
| 571 | `fcc1b48b` | `Rule` | `Precedence-Constrained Single Machine Hardness` | `2 - eps hardness under a variant of the unique games conjecture (Bansal-Khot); the problem is a vertex cover relative` |
| 572 | `57f4d0a3` | `Rule` | `Shortest Processing Time Rule` | `SPT minimises total completion time on one machine and on identical parallel machines (P\|\|sum Cj, optimal by round-robin assignment of jobs sorted ascending in blocks)` |
| 573 | `a536ef13` | `Rule` | `EDD Rule Jackson` | `earliest due date minimises maximum lateness on one machine; Moore-Hodgson minimises number of late jobs in O(n log n)` |
| 574 | `ded06edf` | `Rule` | `Moore-Hodgson Algorithm` | `process in EDD order; when a job is late remove the longest job processed so far; gives max number of on-time jobs` |
| 575 | `13f739c7` | `Rule` | `Release Dates and Preemption` | `1\|rj,pmtn\|Lmax solved by preemptive EDD; 1\|rj\|Lmax strongly NP-hard; 1\|rj,pmtn\|sum Cj solved by SRPT` |
| 576 | `932a8b1e` | `Rule` | `Open Shop and Flow Shop` | `O\|\|Cmax with m=2 polynomial (Gonzalez-Sahni), NP-hard m >= 3; F2\|\|Cmax solved by Johnson's rule in O(n log n); F3\|\|Cmax strongly NP-hard` |
| 577 | `ec592bb6` | `Rule` | `Johnson Rule` | `in two-machine flow shop sequence jobs with p1j <= p2j first by ascending p1j, then others by descending p2j; minimises makespan` |
| 578 | `63d6d3e2` | `Rule` | `Job Shop Hardness of Approximation` | `no (5/4 - eps) approximation unless P = NP (Williamson et al.); Shmoys-Stein-Wein O(log**2(m mu)/log log) approximations` |
| 579 | `87cb62e7` | `Rule` | `Resource-Constrained Project Scheduling RCPSP` | `NP-hard; serial and parallel schedule generation schemes; time-indexed IP with strong bounds; constraint programming and lazy clause generation (CP-SAT) dominate exact methods` |
| 580 | `7dd5a32c` | `Rule` | `Time-Indexed Formulation` | `x_jt = 1 if job j starts at t; LP bound strong (dominates others) with O(nT) variables; Dyer-Wolsey; Sousa-Wolsey` |
| 581 | `f9743482` | `Rule` | `Parallel Machine Preemptive Scheduling McNaughton` | `P\|pmtn\|Cmax optimal makespan max(max p_j, sum p_j / m) via wrap-around rule, at most m-1 preemptions` |
| 582 | `21e58ade` | `Rule` | `Gonzalez-Sahni Preemptive Open Shop` | `O\|pmtn\|Cmax = max(max machine load, max job load); constructive by edge colouring a bipartite multigraph` |
| 583 | `87d3f057` | `Rule` | `Hu Algorithm for Tree Precedences` | `P\|intree, pj=1\|Cmax optimal by critical path list scheduling; Coffman-Graham for two machines P2\|prec,pj=1\|Cmax` |
| 584 | `c75da07f` | `Rule` | `Coffman-Graham Algorithm` | `optimal for two identical machines with unit tasks and precedence; ratio 2 - 2/m for m machines` |
| 585 | `8f504938` | `Rule` | `Graham Anomalies` | `increasing machines or reducing processing times may lengthen a list schedule; list scheduling with precedences has ratio 2 - 1/m for any priority list` |
| 586 | `f82bc023` | `Rule` | `Online Scheduling Competitive Ratios` | `List scheduling 2 - 1/m is optimal for m = 2 and 3; for large m best known 1.9201 (Fleischer-Wahl) and lower bound 1.88 (Rudin); Albers 1.923 initially` |
| 587 | `83d56542` | `Rule` | `Scheduling with Machine Speeds Q\|\|Cmax` | `LPT-type ratio 1.5 for uniform machines; PTAS by Hochbaum-Shmoys 1988` |
| 588 | `1b9046f6` | `Rule` | `Minimising Total Tardiness` | `1\|\|sum Tj NP-hard in the ordinary sense (Du-Leung), pseudo-polynomial DP by Lawler in O(n**4 sum p); Lawler decomposition` |
| 589 | `4e729d0a` | `Rule` | `Minimising Weighted Number of Late Jobs` | `1\|\|sum wjUj weakly NP-hard, knapsack DP O(n P); FPTAS exists` |
| 590 | `0934a8f2` | `Rule` | `Parallel Machine Total Weighted Completion Time P\|\|sum wjCj` | `Smith ratio then list; PTAS (Skutella-Woeginger); ratio (1 + sqrt 2)/2 for the WSPT list (Kawaguchi-Kyan)` |
| 591 | `f5a86f02` | `Rule` | `Real-Time Scheduling Liu-Layland: rate monotonic is feasible if utilisation U <= n (2**(1/n) - 1)` | `ln 2 = 0.693; EDF optimal for implicit-deadline uniprocessor if U <= 1` |
| 592 | `195e834e` | `Rule` | `Hyperbolic Bound` | `tasks schedulable by RM if the product of (U_i + 1) <= 2 (Bini-Buttazzo-Buttazzo)` |
| 593 | `3695e55d` | `Rule` | `Gang and Moldable Scheduling` | `parallel tasks with processor counts; moldable 3/2-approx (Mounie-Rapine-Trystram), PTAS for rigid with fixed m (Jansen-Thole)` |


#### P08.C04 Covering and Packing  (leaves 594..619, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 594 | `652c3b49` | `Rule` | `Set Cover Problem` | `choose fewest sets covering a universe; NP-hard (Karp); greedy ratio H_n = 1 + 1/2 + ... + 1/n <= ln n + 1; no (1 - eps) ln n approximation unless P = NP (Dinur-Steurer)` |
| 595 | `616acd69` | `Rule` | `Greedy Set Cover Analysis Lovasz-Johnson-Chvatal` | `weighted greedy by cost per newly covered element has ratio H_d for max set size d; dual fitting or LP charging` |
| 596 | `e13347f2` | `Rule` | `Set Cover LP Rounding` | `randomised rounding yields ln n + O(1) factor; deterministic f-approximation where f is max element frequency (round x_S >= 1/f)` |
| 597 | `97392921` | `Rule` | `Vertex Cover Approximation` | `2 by maximal matching or LP half-integrality (Nemhauser-Trotter); no 1.3606 unless P = NP (Dinur-Safra), no 2 - eps under the Unique Games Conjecture (Khot-Regev)` |
| 598 | `14888402` | `Rule` | `Nemhauser-Trotter Theorem` | `the vertex cover LP has half-integral optimal solutions; variables with value 1 (0) can be fixed to be in (out of) some minimum cover; kernel of 2k vertices` |
| 599 | `911292ae` | `Rule` | `Max Coverage Problem` | `choose k sets maximising covered elements; greedy 1 - (1 - 1/k)**k >= 1 - 1/e; no better unless P = NP (Feige 1998); greedy ratio checked on random instances` |
| 600 | `f0bfad73` | `Rule` | `Dominating Set and Set Cover Equivalence` | `same approximation threshold ln n; Slavik refinement ln n - ln ln n + O(1) for greedy` |
| 601 | `10ab8260` | `Rule` | `Hitting Set Duality` | `transposing the incidence matrix converts set cover to hitting set with same ratios; epsilon-nets give O(log OPT)-approximation for geometric hitting sets (Bronnimann-Goodrich, Even-Rawitz-Shahar)` |
| 602 | `419ea7f4` | `Rule` | `Bronnimann-Goodrich Net Finder` | `if range space has VC-dimension d there exist eps-nets of size O(d/eps log 1/eps), found with multiplicative weights` |
| 603 | `dd9fcb98` | `Rule` | `Packing Integer Programs Raghavan-Thompson` | `randomised rounding with Chernoff bounds achieves O(log m / log log m) violation; derandomised by pessimistic estimators` |
| 604 | `c809cfd8` | `Rule` | `Lovasz Local Lemma Algorithmic Moser-Tardos` | `if events have probability p and dependency degree d with e p (d+1) <= 1 then resampling finds an assignment avoiding all events in expected O(m) rounds` |
| 605 | `94fe73f4` | `Rule` | `Facility Location Primal-Dual Jain-Vazirani` | `3-approximation for metric uncapacitated facility location in O(n**2 log n); 1.61 by Jain-Mahdian-Markakis-Saberi-Vazirani greedy dual fitting; 1.488 (Li); no better than 1.463 (Guha-Khuller, Sviridenko)` |
| 606 | `7afc60c6` | `Rule` | `k-Median Approximation` | `local search with p swaps gives 3 + 2/p (Arya et al.); Byrka et al. 2.675 + eps via LP; Li-Svensson 1 + sqrt 3 + eps by pseudo-approximation; hardness 1 + 2/e` |
| 607 | `bfe732ac` | `Rule` | `k-Center Greedy Gonzalez` | `farthest-first traversal is a 2-approximation for metric k-center; no (2 - eps) unless P = NP (Hochbaum-Shmoys); runs O(nk)` |
| 608 | `db502550` | `Rule` | `k-Means Approximation` | `k-means++ seeding is O(log k) in expectation (Arthur-Vassilvitskii); local search constant factor 9 + eps (Kanungo et al.); 5.912 (Grandoni et al.); APX-hard` |
| 609 | `aceae4d9` | `Rule` | `Correlation Clustering` | `Pivot algorithm gives 3-approx on complete graph (Ailon-Charikar-Newman); LP rounding 2.06 by Chawla et al; 2.06 - eps by Cohen-Addad et al. 1.994 (2022)` |
| 610 | `ab4a9bd0` | `Rule` | `Multicut and Sparsest Cut LP Gap` | `multicut LP integrality gap O(log k) (Garg-Vazirani-Yannakakis); region growing technique` |
| 611 | `ab30bfb0` | `Rule` | `Max-Cut Goemans-Williamson` | `SDP with hyperplane rounding, ratio alpha_GW = min_theta 2 theta / (pi (1 - cos theta)) = 0.87856; optimal under UGC (Khot-Kindler-Mossel-O'Donnell)` |
| 612 | `7d66975e` | `Rule` | `Max-Cut Hardness` | `16/17-hardness by Hastad (0.941); trivial random cut 1/2; Trevisan et al. 0.5328 for linear programs; Max-cut is APX-hard` |
| 613 | `f414508b` | `Rule` | `Max-k-Cut and Max-2-Sat` | `Max-2-SAT 0.9401 by Lewin-Livnat-Zwick (SDP); Max-3-SAT 7/8 randomised with optimal hardness 7/8 (Hastad); see logic catalog for SAT` |
| 614 | `63d34af7` | `Rule` | `Feedback Vertex Set Approximation` | `2 by Bafna-Berman-Fujito and Becker-Geiger (weighted); fixed-parameter O(3.62**k), O*(2.7**k) randomised by cut and count` |
| 615 | `abb0c7dd` | `Rule` | `Densest k-Subgraph` | `approximations n**(1/4 + eps) (Bhaskara et al.); hardness under planted clique and SSE; Charikar's greedy and LP are baselines` |
| 616 | `780081a2` | `Rule` | `Minimum Bisection and Balanced Cut` | `O(log n) approximation (Racke 2008), improved to O(log n) tree decomposition; hardness conditional on planted dense subgraph` |
| 617 | `b645286d` | `Rule` | `Graph Colouring Optimisation` | `chromatic number not approximable within n**(1-eps) unless P = NP (Zuckerman); Wigderson O(n (log log n)**2 / log**3 n)... Halldorsson O(n (log log n)**2 / log**3 n); 3-colourable graphs coloured with n**0.19996 colours (Kawarabayashi-Thorup)` |
| 618 | `f8c92454` | `Rule` | `Wigderson Algorithm` | `3-colourable graph is coloured with O(sqrt n) colours by neighbourhood 2-colouring and greedy` |
| 619 | `1ae0d472` | `Rule` | `Euclidean Packing and Covering` | `Kepler conjecture (Hales): densest sphere packing in R**3 has density pi/sqrt 18 = 0.7405; Viazovska dimension 8 (E8, density pi**4/384) and dimension 24 (Leech lattice, with Cohn-Kumar-Miller-Radchenko-Viazovska)` |


### Part P09 — SUBMODULAR OPTIMISATION  (leaves 620..674)


#### P09.C01 Submodular Functions  (leaves 620..674, 55 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 620 | `1e2b07a2` | `Rule` | `Submodular Function Definition: f: 2**V` | `R is submodular iff f(A) + f(B) >= f(A union B) + f(A intersect B) iff marginal gains f(A + e) - f(A) are nonincreasing in A (diminishing returns)` |
| 621 | `294ade2a` | `Rule` | `Submodular Examples` | `coverage functions, graph cut functions, matroid rank, entropy H(X_A), log det of principal submatrices of PSD matrices, facility location sum_i max_(j in A) w_ij, concave of modular` |
| 622 | `bc5a8635` | `Rule` | `Monotone and Normalised` | `f monotone if f(A) <= f(B) for A subset of B; normalised f(empty) = 0; most guarantees assume both` |
| 623 | `1da28fef` | `Rule` | `Supermodular and Modular` | `f supermodular iff -f submodular; modular iff both, f(A) = sum of weights` |
| 624 | `06a194cf` | `Rule` | `Closure Properties` | `nonnegative combinations, restriction, contraction f(A + S) - f(S), and the concave composition g(f(A)) with g concave nondecreasing and f monotone modular preserve submodularity; the minimum of two submodular functions need not be` |
| 625 | `545bbdd0` | `Rule` | `Symmetric Submodular Function` | `f(A) = f(V - A), e.g. graph cut; global minimisation nontrivial (Queyranne O(n**3) oracle calls)` |
| 626 | `78b81e05` | `Rule` | `Posimodular and Fractional Subadditive Hierarchy` | `submodular < XOS < subadditive in the complement-free valuation hierarchy (Lehmann-Lehmann-Nisan): gross substitutes < submodular < XOS < subadditive` |
| 627 | `91999a24` | `Rule` | `Gross Substitutes` | `valuation where item demand is monotone in prices; equivalent to M-natural concave functions (Murota), valuated matroids; guarantee Walrasian equilibrium` |
| 628 | `f6c5f29d` | `Rule` | `Lovasz Extension` | `f^(x) = sum_i (x_(i) - x_(i+1)) f({1..i} sorted by decreasing x) with x_(n+1) = 0; convex iff f submodular (Lovasz 1983); equals the Choquet integral` |
| 629 | `abe3cf16` | `Rule` | `Lovasz Extension Minimisation` | `min f(S) over sets equals min f^(x) over [0,1]**n; rounding by thresholding any minimiser gives optimal sets; Lovasz extension is the support function of the base polytope B(f)` |
| 630 | `afe10e73` | `Rule` | `Polymatroid and Base Polytope` | `P(f) = {x >= 0 : x(A) <= f(A)} and B(f) = {x in P(f) : x(V) = f(V)}; vertices of B(f) are greedy vectors x_(sigma(i)) = f(S_i) - f(S_(i-1)) for orderings sigma (Edmonds)` |
| 631 | `859e360b` | `Rule` | `Greedy Algorithm for Polymatroid Edmonds` | `max w'x over P(f) with w sorted descending and x = marginal vector is optimal for monotone submodular f; equals Lovasz extension evaluation O(n log n + n EO)` |
| 632 | `2bf2f114` | `Rule` | `Multilinear Extension` | `F(x) = E[f(R(x))] with R(x) including i independently with probability x_i; coordinatewise multilinear, concave along nonnegative directions for submodular f; computed by sampling` |
| 633 | `09191224` | `Rule` | `Concave Closure and Convex Closure` | `concave closure f+ (max over distributions with marginal x) upper-bounds F; convex closure equals Lovasz extension iff f submodular` |
| 634 | `224e3371` | `Rule` | `Correlation Gap` | `F(x) >= (1 - 1/e) f+(x) for monotone submodular f (Agrawal-Ding-Saberi-Ye, Calinescu et al.); basis of contention resolution and rounding` |
| 635 | `2666f3ca` | `Rule` | `Continuous Greedy` | `increases x along direction maximising grad F(x)'s linear form over a matroid polytope; (1 - 1/e - o(1)) for monotone submodular under matroid constraint (Calinescu-Chekuri-Pal-Vondrak), pipage or swap rounding finishes` |
| 636 | `785b6815` | `Rule` | `Pipage Rounding and Swap Rounding` | `Ageev-Sviridenko pipage rounding moves along directions e_i - e_j; Chekuri-Vondrak-Zenklusen swap rounding for matroids keep F's expectation not decreased; negative correlation yields Chernoff bounds` |
| 637 | `a539dbda` | `Rule` | `Contention Resolution Schemes` | `(b, c)-balanced scheme rounds a fractional point to a feasible set with each element kept w.p. at least c; gives (b c) approximation for non-monotone via multilinear extension` |
| 638 | `886b885e` | `Rule` | `Submodular Welfare Problem` | `allocate items to agents with submodular valuations; 1 - 1/e achievable by Vondrak continuous greedy over a partition matroid; no better with value oracle; greedy gives 1/2` |
| 639 | `6a641893` | `Rule` | `Submodular Maximisation Cardinality Constraint` | `greedy (1 - 1/e) for monotone (Nemhauser-Wolsey-Fisher 1978), tight under oracle model (Nemhauser-Wolsey) and unless P = NP (Feige)` |
| 640 | `605ae2d8` | `Rule` | `Greedy Tight Instance` | `for coverage with k sets partitions of ground set elements the greedy picks k sets covering 1 - (1 - 1/k)**k of the optimum; verified on random coverage instances up to small k` |
| 641 | `a6c0fe3e` | `Rule` | `Greedy Curvature Bound` | `with total curvature c = 1 - min_j (f(V) - f(V - j))/f({j}), greedy has ratio (1 - e**-c)/c (Conforti-Cornuejols)` |
| 642 | `0c14879c` | `Rule` | `Greedy Under Matroid Constraint` | `ratio 1/2 for monotone submodular (Fisher-Nemhauser-Wolsey), tight for greedy; continuous greedy gets 1 - 1/e` |
| 643 | `783b791b` | `Rule` | `Greedy Under p-System` | `1/(p+1) for monotone submodular (Fisher et al.); p-extendible and p-matroid intersection local search gives 1/(p + eps)` |
| 644 | `d086e9c8` | `Rule` | `Greedy Knapsack Constraint` | `partial enumeration (Sviridenko) of triples plus density greedy gives 1 - 1/e in O(n**5) oracle calls; Khuller-Moss-Naor for budgeted max coverage` |
| 645 | `14754a8b` | `Rule` | `Lazy Greedy Minoux` | `keep marginal gains in a priority queue and re-evaluate only the top; same output; speedups 100-1000 times in practice because gains only decrease` |
| 646 | `163e5a89` | `Rule` | `Stochastic Greedy Mirzasoleiman` | `sample a random subset of size (n/k) log(1/eps) per step; ratio 1 - 1/e - eps in expectation with O(n log 1/eps) oracle calls total` |
| 647 | `74839097` | `Rule` | `Threshold Greedy Badanidiyuru-Vondrak` | `descend thresholds by factor (1 - eps) adding elements with marginal at least the threshold; (1 - 1/e - eps) in O((n/eps) log(n/eps)) calls` |
| 648 | `ed463e61` | `Rule` | `Non-Monotone Submodular Maximisation` | `unconstrained 1/2 by double greedy (Buchbinder-Feldman-Naor-Schwartz randomised), tight (Feige-Mirrokni-Vondrak, Dobzinski-Vondrak)` |
| 649 | `05eb6ded` | `Rule` | `Double Greedy Algorithm` | `maintain X growing from empty and Y shrinking from V; for each element compute a = marginal of adding to X and b = marginal of removing from Y; randomised version takes it with probability a+/(a+ + b+); gives 1/2 expected` |
| 650 | `999fadb6` | `Rule` | `Non-Monotone Under Constraints` | `cardinality/matroid best 0.385 (Buchbinder-Feldman 0.385 for general matroid via multilinear), hardness 0.478 (Gharan-Vondrak) for matroid, 0.491 for cardinality` |
| 651 | `54e40ff8` | `Rule` | `Random Greedy for Non-Monotone` | `choose uniformly from the top k marginal elements; 1/e for cardinality-constrained non-monotone (Buchbinder et al.), 1/4 for general matroid` |
| 652 | `16f411ac` | `Rule` | `Streaming Submodular Maximisation Sieve` | `threshold-based Sieve-Streaming achieves 1/2 - eps with O(k log k / eps) memory (Badanidiyuru et al.); no better than 1/2 for single-pass algorithms with o(n) memory (Feldman et al.)` |
| 653 | `1722da46` | `Rule` | `Distributed Submodular GreeDi` | `two-round MapReduce greedy gives (1 - 1/e)/ min(sqrt k, m)-type ratio; randomised composable core-sets give 1/2 - eps` |
| 654 | `cc779c84` | `Rule` | `Submodular Cover and Wolsey` | `min cost to reach f(S) = f(V) greedy ratio 1 + ln (max f(e)/ min positive marginal) (Wolsey 1982) generalises set cover` |
| 655 | `eeeb4f93` | `Rule` | `Submodular Minimisation Theory` | `f minimisation is polynomial via ellipsoid on the Lovasz extension (Grotschel-Lovasz-Schrijver 1981); combinatorial strongly polynomial algorithms Iwata-Fleischer-Fujishige and Schrijver 2000` |
| 656 | `709d1319` | `Rule` | `Iwata-Fleischer-Fujishige Algorithm` | `O(n**5 EO + n**6) submodular function minimisation by scaling or fully combinatorial; Orlin O(n**5 EO + n**6) improved; Iwata-Orlin O(n**5 EO)` |
| 657 | `6c0ab33a` | `Rule` | `Lee-Sidford-Wong Submodular Minimisation` | `cutting plane with O(n**2 log n) oracle calls total running O(n**3 log**2 n EO + n**4 log**O(1) n); Jiang improves O(n**2 log n) (Axelrod et al.)` |
| 658 | `5b9c2591` | `Rule` | `Fujishige-Wolfe Minimum-Norm Point Algorithm` | `min over base polytope of \|\|x\|\|_2 gives minimiser via negative support (Fujishige 1984); finite convergence of Wolfe's algorithm; fast in practice, worst case unknown` |
| 659 | `3126678d` | `Rule` | `Submodular Minimisation Lower Bound` | `Omega(n log n) queries (Harvey), Omega(n) trivial; Graur et al. show Omega(n**2 / ... ) conditional lower bounds in the strongly polynomial query model Omega(n log n) / (n**(2))` |
| 660 | `a2d8a4e8` | `Rule` | `Submodular Function Minimisation by Graph Cuts` | `decomposable f = sum of sparse submodular functions solved via cut reductions (Kolmogorov, Jegelka-Bach-Sra); cut functions represent pairwise energy` |
| 661 | `be27442e` | `Rule` | `Min-Cut Representable Energies` | `Kolmogorov-Zabih: a binary pairwise energy is minimised by a graph cut iff each pairwise term is submodular; higher-order terms with cardinality-based forms are graph-representable (Kohli)` |
| 662 | `aed7ce7a` | `Rule` | `Dilworth Truncation and Lovasz Intersection` | `f^ (A) = min over partitions of A of sum f(A_i) is submodular when f is intersecting submodular (Dilworth truncation); used for arborescence packing` |
| 663 | `8d6ef350` | `Rule` | `Submodular Flows and Edmonds-Giles Theorem` | `min cost submodular flow solvable in strongly polynomial time; includes lattice polyhedra of Hoffman-Schwartz` |
| 664 | `5ffd514f` | `Rule` | `Base Polytope Decomposition` | `every point of B(f) is a convex combination of at most n vertices (greedy vectors) by Caratheodory; the Lovasz extension value is an inner product with the Edmonds greedy vector` |
| 665 | `0c97ea76` | `Rule` | `Matroid Rank Sums and Welfare Equilibrium` | `Walrasian equilibrium exists for gross substitutes valuations and the welfare maximisation is solved by a matroid-based assignment (valuated matroid intersection)` |
| 666 | `08abbac7` | `Rule` | `M-Convex Functions Murota` | `discrete convex analysis; M-convex minimisation by steepest descent; Fenchel duality for L-convex/M-convex; L-natural convex functions of integer variables minimised by scaling in O(n log(range)) steps` |
| 667 | `dfdca863` | `Rule` | `L-Convexity and Discrete Midpoint` | `g(p) + g(q) >= g(ceil((p+q)/2)) + g(floor((p+q)/2)); L-convex functions minimised by steepest descent with submodular set minimisation steps` |
| 668 | `3cedf73b` | `Rule` | `Online Submodular Maximisation` | `secretary-type competitive ratio 1/e for monotone with cardinality (Bateni-Hajiaghayi-Zadimoghaddam, Gupta et al.)` |
| 669 | `15fc60c6` | `Rule` | `Submodular Maximisation Hardness` | `no (1 - 1/e + eps) for monotone with cardinality under value-oracle (Nemhauser-Wolsey) or for max coverage unless P = NP (Feige)` |
| 670 | `fb31fde4` | `Rule` | `Learning and Testing Submodularity` | `submodular functions on {0,1}**n cannot be learned within factor o(sqrt n / log n) with polynomially many queries (Goemans-Harvey-Iwata-Mirrokni); PMAC learning bounds` |
| 671 | `e8e9e140` | `Rule` | `Submodular Applications in ML` | `sensor placement (Krause-Guestrin: mutual information is submodular under conditional independence), summarisation, influence maximisation (Kempe-Kleinberg-Tardos: independent cascade influence is monotone submodular, greedy 1 - 1/e - eps)` |
| 672 | `66475f19` | `Rule` | `Influence Maximisation Complexity` | `NP-hard; evaluating influence spread is #P-hard; RIS (reverse influence sampling) gives (1 - 1/e - eps) in O~((k + l)(n + m)/eps**2) expected time (Tang et al. TIM+/IMM)` |
| 673 | `47c626c7` | `Rule` | `Determinantal Point Processes and MAP` | `log det L_A is submodular; greedy gives 1/4 for general (non-monotone) with log-det normalisation; Gillenwater et al.; Nikolov: e**-k-approximation for MAP via convex relaxation with cardinality k is tight (Civril-Magdon-Ismail)` |
| 674 | `95c9ee8f` | `Rule` | `Submodular Dimensions Distance` | `Lovasz extension sub-gradient oracle and total variation: for f = cut function the Lovasz extension is graph total variation sum w_ij \|x_i - x_j\|` |


### Part P10 — CONSTRAINT SATISFACTION  (leaves 675..712)


#### P10.C01 CSP Theory and Algorithms  (leaves 675..712, 38 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 675 | `9bd8951c` | `Rule` | `CSP Definition` | `variables X with finite domains D, constraints as relations on scopes; solve decides existence of a satisfying assignment; NP-complete in general (3-colouring, 3-SAT)` |
| 676 | `4c652149` | `Rule` | `Arc Consistency AC-3` | `remove from D(x) values with no support in each constraint; O(e d**3) time, O(e d**2) with AC-4 (Mohr-Henderson) and O(e d**2) optimal AC-2001` |
| 677 | `a95452a9` | `Rule` | `Path Consistency and k-Consistency` | `strong k-consistency with k greater than treewidth of the constraint graph guarantees backtrack-free search (Freuder); i-consistency enforcement costs O(n**i d**i)` |
| 678 | `285e2aca` | `Rule` | `Freuder Theorem` | `a tree-structured binary CSP is solved in O(n d**2) by directional arc consistency followed by backtrack-free assignment` |
| 679 | `619419f2` | `Rule` | `Treewidth and CSP` | `solvable in O(n d**(w+1)) via tree decomposition of width w; finding an optimal decomposition NP-hard, Bodlaender fixed-parameter linear time in n for fixed w` |
| 680 | `903cc6ac` | `Rule` | `Backtracking with Forward Checking` | `assign variable, delete conflicting values from future domains; MAC maintains arc consistency during search; dom/wdeg heuristic uses failure counts per constraint` |
| 681 | `d772a19b` | `Rule` | `Conflict-Directed Backjumping` | `jump to the deepest variable in the conflict set; generalised nogood learning is the CSP version of CDCL (see logic catalog)` |
| 682 | `c74ad562` | `Rule` | `Global Constraints` | `alldifferent (Regin matching-based filtering O(n**1.5 d)), cumulative (edge-finding O(n log n), time-table), element, table (compact-table), circuit, regular (via automaton layered graph); GAC on alldifferent via Hall sets` |
| 683 | `9cc33bf4` | `Rule` | `Regin Alldifferent Filtering` | `build the variable-value bipartite graph, find a maximum matching; delete edges that are neither in the matching nor in an even alternating cycle or path from a free vertex (strongly connected components of the residual orientation)` |
| 684 | `6f9527e7` | `Rule` | `Hall Sets and Bounds Consistency` | `bounds-consistency for alldifferent in O(n log n) (Lopez-Ortiz et al.) by Hall intervals` |
| 685 | `0debca10` | `Rule` | `Dichotomy Theorem CSP Boolean Schaefer` | `Boolean CSP(Gamma) is in P if Gamma is 0-valid, 1-valid, Horn, dual Horn, bijunctive or affine; otherwise NP-complete (Schaefer 1978)` |
| 686 | `2ef1844c` | `Rule` | `Feder-Vardi Conjecture Resolved` | `CSP(Gamma) on finite template is in P or NP-complete (Bulatov 2017, Zhuk 2017); the polynomial case iff Gamma has a Siggers/weak near-unanimity polymorphism` |
| 687 | `fe5d0afe` | `Rule` | `Siggers Polymorphism` | `finite core graph/structure with a 4-ary s satisfying s(a,r,e,a) = s(r,a,r,e) is tractable; NU, Maltsev, semilattice and majority polymorphisms yield tractable CSPs` |
| 688 | `f39a4962` | `Rule` | `Polymorphism Algebraic Approach` | `CSP(Gamma) complexity depends only on the clone Pol(Gamma) (Jeavons-Cohen-Gyssens, Bulatov-Jeavons-Krokhin); tractable via few subpowers (Idziak et al.)` |
| 689 | `8f4a5f45` | `Rule` | `Graph Homomorphism Dichotomy Hell-Nesetril` | `H-colouring is in P if H is bipartite (or has a loop), NP-complete otherwise (undirected graphs)` |
| 690 | `2e549d82` | `Rule` | `Valued CSP Dichotomy` | `finite-valued VCSP is in P iff the template has a fractional polymorphism (Kolmogorov-Krokhin-Rolinek); Thapper-Zivny; Kozik-Ochremiak; Basic LP and Sherali-Adams solve exactly those of bounded width` |
| 691 | `e6648427` | `Rule` | `Minimum CSP and Approximation` | `MAX-CSP(Gamma) approximation threshold characterised under UGC by Raghavendra: the optimal ratio equals the SDP integrality gap (2008)` |
| 692 | `93721a91` | `Rule` | `Unique Games Conjecture` | `for every eps, delta there is k such that distinguishing a (1 - eps)-satisfiable unique game over k labels from delta-satisfiable is NP-hard (Khot 2002); implies tight ratios for Max-Cut, Vertex Cover; 2-to-2 theorem proved (Khot-Minzer-Safra) gives hardness at 1/2` |
| 693 | `f48c0c20` | `Rule` | `Probabilistically Checkable Proofs PCP Theorem` | `NP = PCP(log n, O(1)); every constraint satisfaction maximisation problem can be gap-amplified; Hastad 3-bit PCP gives Max-3SAT 7/8 and 3LIN 1/2 + eps hardness` |
| 694 | `39a3d450` | `Rule` | `Hastad Hardness Results` | `Max-3LIN over GF(2) cannot be approximated beyond 1/2 + eps unless P = NP; Max-3SAT beyond 7/8 + eps` |
| 695 | `d243a078` | `Rule` | `Local Search CSP WalkSAT/Min-Conflicts` | `pick a violated constraint and flip a variable; min-conflicts solves n-queens of million size in about 50 steps; WalkSAT random walk in O((4/3)**n) Schoning` |
| 696 | `4ca27c79` | `Rule` | `Schoning Algorithm` | `random restart plus 3n steps random walk on 3-SAT; success per restart (3/4)**n so expected O(1.3334**n); derandomised by Moser-Scheder 1.3303**n` |
| 697 | `06e513bd` | `Rule` | `PPSZ Algorithm` | `Paturi-Pudlak-Saks-Zane randomised 3-SAT in O(1.307**n), Hertli removes unique-solution assumption, 1.30704**n; belongs to the SAT catalog and is cited here for CSP completeness` |
| 698 | `bf807037` | `Rule` | `Exponential Time Hypothesis` | `3-SAT cannot be solved in 2**(o(n)) time (Impagliazzo-Paturi); implies CSP lower bounds n**Omega(w) for treewidth w (Marx), no 2**o(n) algorithms for many NP-hard problems; SETH for CNF-SAT with k clause width` |
| 699 | `a5bd4d40` | `Rule` | `Marx Treewidth Lower Bound` | `assuming ETH binary CSP cannot be solved in f(w) n**(o(w / log w)) for graphs of treewidth w; tight up to log factors` |
| 700 | `99a4d014` | `Rule` | `Constraint Optimisation Bucket Elimination Dechter` | `variable elimination processes buckets in a chosen order; time and space exponential in the induced width of the order; solves bayesian MPE, max-sum, max-product` |
| 701 | `bec99565` | `Rule` | `Max-Sum and MAP Inference` | `MAP in graphical model is a VCSP; tree decomposition junction tree exact; LP relaxation over the local polytope (TRW, dual decomposition) exact on trees and submodular pairwise energies` |
| 702 | `692dd03b` | `Rule` | `Local Polytope Relaxation` | `pairwise marginals mu_ij(x_i, x_j) consistent with node marginals; integral on trees; tightened by cycle inequalities and cluster consistency (Sontag et al.)` |
| 703 | `4ee75eac` | `Rule` | `Dual Decomposition Komodakis` | `split a model into tractable subproblems with shared variables and optimise the Lagrangian dual by subgradient or ADMM; gap detects non-exactness` |
| 704 | `a1bf8045` | `Rule` | `Sudoku and Latin Squares Exact Cover` | `Sudoku is an exact cover problem solved by Algorithm X with dancing links (Knuth); 9x9 by constraint propagation needs little search; generalised n**2 x n**2 Sudoku is NP-complete (Yato-Seta)` |
| 705 | `a720f3ef` | `Rule` | `Dancing Links Algorithm X` | `exact cover by recursion choosing the column with fewest 1s; linked list removal and reinsertion in O(1) gives fast backtracking; Knuth 2000` |
| 706 | `a6b9c65f` | `Rule` | `n-Queens Counts` | `number of solutions for n = 1..12 is 1, 0, 0, 2, 10, 4, 40, 92, 352, 724, 2680, 14200 (OEIS A000170); symmetry classes A002562` |
| 707 | `8affd4a3` | `Rule` | `Graph Colouring Exact DSATUR and Zykov` | `DSATUR picks the vertex with max saturation degree; exact branch-and-bound up to ~100 vertices; chromatic polynomial deletion-contraction P(G,k) = P(G-e,k) - P(G/e,k)` |
| 708 | `827840c0` | `Rule` | `Chromatic Number Exponential Algorithm` | `inclusion-exclusion by Bjorklund-Husfeldt-Koivisto gives O*(2**n) time and space; Zykov O(2.44**n) combinatorial improvements earlier by Lawler (O(2.4423**n))` |
| 709 | `93ad4d32` | `Rule` | `SAT-Based and CP-SAT Hybrid Solvers` | `lazy clause generation combines propagation with CDCL (Chuffed, OR-Tools CP-SAT) and wins MiniZinc Challenge categories` |
| 710 | `198dc7d1` | `Rule` | `MaxSAT Algorithms` | `core-guided (Fu-Malik, OLL, RC2), implicit hitting set, and branch-and-bound; see the logic catalog for SAT and MaxSAT proper` |
| 711 | `2bc1675f` | `Rule` | `Cutting Planes Proof System` | `derives from linear 0-1 inequalities by addition and division with rounding; polynomial proofs of the pigeonhole principle exist; exponential lower bounds for clique-coclique formulas (Pudlak 1997)` |
| 712 | `59005a1c` | `Rule` | `Resolution Lower Bounds Haken` | `pigeonhole principle PHP(n+1,n) requires exponential-size resolution refutation 2**Omega(n) (Haken 1985); Urquhart for Tseitin formulas on expanders` |


### Part P11 — FINITE GAMES  (leaves 713..806)


#### P11.C01 Normal Form Games  (leaves 713..740, 28 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 713 | `246406ce` | `Rule` | `Normal Form Game` | `players N, finite pure strategy sets S_i, payoffs u_i; mixed strategy sigma_i in simplex Delta(S_i); expected payoffs multilinear` |
| 714 | `d7445fe1` | `Rule` | `Nash Equilibrium` | `profile sigma where no player gains by unilateral deviation; equivalently every pure strategy in the support is a best response (support characterisation); exists in every finite game (Nash 1950, Brouwer or Kakutani)` |
| 715 | `c88d98a1` | `Rule` | `Nash Existence Proof Sketch` | `best-response correspondence is upper hemicontinuous, convex-valued; Kakutani fixed point; Nash's map via gain functions on Brouwer` |
| 716 | `99fecad5` | `Rule` | `Support Enumeration for Bimatrix Games` | `for each support pair solve the indifference linear system and check nonnegativity; exponential in min(m,n) in worst case; the number of equilibria of a nondegenerate game is odd (Wilson, Harsanyi)` |
| 717 | `472ffed8` | `Rule` | `Nondegenerate Game Oddness` | `a nondegenerate finite game has an odd number of Nash equilibria; generically finite (Wilson 1971)` |
| 718 | `b5653d77` | `Rule` | `Lemke-Howson Algorithm` | `complementary pivoting on the polytopes of a bimatrix game finds one Nash equilibrium; exponentially many pivots in the worst case for some games (Savani-von Stengel); graph argument gives parity` |
| 719 | `5b0dd4ea` | `Rule` | `Lemke-Howson Path Structure` | `from the artificial equilibrium follow a path of almost-completely-labelled vertices to a Nash equilibrium; each of the 2(m+n) initial labels gives a path; PPAD argument` |
| 720 | `1e67098f` | `Rule` | `PPAD Completeness of Nash` | `finding a Nash equilibrium of a bimatrix game is PPAD-complete (Daskalakis-Goldberg-Papadimitriou for 3 players, Chen-Deng for 2 players); even approximate to 1/poly` |
| 721 | `e72384d7` | `Rule` | `Brouwer and Sperner` | `Sperner's lemma on triangulated simplex has a fully labelled cell; the search for it is PPAD-complete; basis for Scarf and Lemke algorithms` |
| 722 | `8f4e1edf` | `Rule` | `Quint-Shubik Conjecture` | `an n x n nondegenerate bimatrix game has at most 2**n - 1 equilibria; false for n >= 6 (von Stengel 1999) with asymptotic count about 0.949 * 2.414**n / sqrt n` |
| 723 | `4903242c` | `Rule` | `Pure Nash in Congestion Games` | `every congestion game has a pure Nash equilibrium via Rosenthal's potential function; finding one is PLS-complete (Fabrikant-Papadimitriou-Talwar)` |
| 724 | `53bbaee1` | `Rule` | `Rosenthal Potential` | `Phi(s) = sum over resources r of sum_(k=1..n_r(s)) c_r(k); a unilateral deviation changes Phi by exactly the deviator's cost change; so best-response dynamics terminate` |
| 725 | `bc1a7957` | `Rule` | `Potential Games Monderer-Shapley` | `a game is an exact potential game iff there is a potential Phi with u_i(s_i', s_-i) - u_i(s) = Phi(s_i', s_-i) - Phi(s); finite improvement property` |
| 726 | `b06e4363` | `Rule` | `Dominance` | `strictly dominated pure strategies are never played in equilibrium; iterated elimination of strictly dominated strategies is order independent; weakly dominated elimination is order dependent` |
| 727 | `d786b5d4` | `Rule` | `Rationalizability and Correlated Equilibrium` | `correlated equilibrium (Aumann) is a joint distribution mu with incentive constraints sum over s_-i mu(s_i, s_-i)(u_i(s_i, s_-i) - u_i(s_i', s_-i)) >= 0; a polytope solvable by LP; contains Nash equilibria; no-regret dynamics converge to it` |
| 728 | `db22516f` | `Rule` | `Correlated Equilibrium LP Size` | `number of variables prod \|S_i\|, constraints sum \|S_i\|(\|S_i\| - 1); polynomial for explicit games and for compact representations (Papadimitriou-Roughgarden)` |
| 729 | `e8a82ced` | `Rule` | `Coarse Correlated Equilibrium` | `no player gains by committing to a fixed deviation before the draw; larger than CE; empirical distribution of external no-regret play converges to it` |
| 730 | `82f090ca` | `Rule` | `No-Regret Dynamics` | `Hedge/multiplicative weights with learning rate sqrt(8 ln n / T) has average external regret at most sqrt(ln n / (2T)) ... standard bound 2 sqrt(ln n / T) so time-average play converges to CCE at O(1/sqrt T); swap-regret algorithms (Blum-Mansour) converge to CE` |
| 731 | `deab6660` | `Rule` | `Trembling-Hand Perfect and Proper Equilibria` | `refinements of Nash via limits of completely mixed equilibria; perfect equilibria exist in every finite game (Selten 1975); proper equilibrium (Myerson) exists` |
| 732 | `1c3a10aa` | `Rule` | `Evolutionary Stable Strategy` | `sigma is ESS if for every mutant tau != sigma, u(sigma, sigma) > u(tau, sigma) or equality and u(sigma, tau) > u(tau, tau) (Maynard Smith); every ESS is a symmetric Nash equilibrium; deciding existence is NP-hard (Etessami-Lochbihler)` |
| 733 | `e40ea916` | `Rule` | `Replicator Dynamics` | `x_i' = x_i ((Ax)_i - x'Ax); rest points include all Nash equilibria; ESS are asymptotically stable (Taylor-Jonker); Folk theorem of evolutionary game theory` |
| 734 | `8a1d8286` | `Rule` | `Stag Hunt Prisoner's Dilemma Hawk-Dove Table` | `Prisoner's Dilemma has unique Nash (defect, defect) as dominant strategies; Stag Hunt has two pure Nash and one mixed; Hawk-Dove (Chicken) has two pure asymmetric Nash and one mixed ESS` |
| 735 | `3ef35c89` | `Rule` | `Matching Pennies Mixed Equilibrium` | `payoff matrix [[1,-1],[-1,1]]; unique Nash both play (1/2, 1/2) with value 0; checked by indifference` |
| 736 | `9737e652` | `Rule` | `Battle of the Sexes Mixed Equilibrium` | `payoffs (2,1),(0,0),(0,0),(1,2): two pure Nash plus mixed (2/3, 1/3) and (1/3, 2/3) with payoff 2/3 each` |
| 737 | `f7b212df` | `Rule` | `Rock Paper Scissors Equilibrium` | `the unique equilibrium is uniform 1/3 each with value 0; replicator dynamics cycle around it (neutral stability) in the zero-sum case` |
| 738 | `d2063500` | `Rule` | `Bimatrix Game Reduction` | `any bimatrix game with payoff matrices A, B can be shifted to positive matrices without changing equilibria; Nash equilibria then correspond to symmetric equilibria of the symmetrised game` |
| 739 | `93315d83` | `Rule` | `Imitation and Support Size in Approximate Nash` | `Lipton-Markakis-Mehta: every game has eps-Nash with support O(log n / eps**2) giving n**O(log n / eps**2) quasi-polynomial algorithm; PTAS exists only for special classes; best known additive 0.3393 (Tsaknakis-Spirakis) for two players` |
| 740 | `705aee02` | `Rule` | `Hardness of Approximation for Nash` | `Rubinstein: constant eps approximation of Nash in bimatrix games requires quasi-polynomial time under ETH for PPAD (2016); matching the LMM algorithm` |


#### P11.C02 Zero-Sum Games  (leaves 741..761, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 741 | `e81413fc` | `Rule` | `Zero-Sum Game Value` | `matrix game A with row maximiser x in Delta_m and column minimiser y in Delta_n; v = max_x min_y x'Ay` |
| 742 | `0c3fc5df` | `Rule` | `Von Neumann Minimax Theorem` | `max_x min_y x'Ay = min_y max_x x'Ay for every real matrix A (1928); equivalent to LP strong duality (Dantzig); checked via LP duality with Fractions on small instances` |
| 743 | `ce075834` | `Rule` | `Minimax LP Formulation` | `max v subject to A'x >= v e, e'x = 1, x >= 0; dual min w subject to A y <= w e, e'y = 1, y >= 0; solved in polynomial time` |
| 744 | `11ca6c99` | `Rule` | `Optimal Strategies Convexity` | `sets of optimal strategies are compact polytopes; the value is unique even if equilibria are not` |
| 745 | `fde88f45` | `Rule` | `Saddle Point Condition` | `pure saddle point exists iff max_i min_j a_ij = min_j max_i a_ij; otherwise mixed strategies are needed` |
| 746 | `f0024e41` | `Rule` | `Fundamental Games 2x2 Formula` | `for matrix [[a,b],[c,d]] with no saddle point, value (ad - bc)/(a + d - b - c), row mix p = (d - c)/(a + d - b - c) on the first row` |
| 747 | `d820080f` | `Rule` | `Fictitious Play Brown-Robinson` | `empirical frequencies of best-reply play converge to optimal strategies in zero-sum games; rate O(t**(-1/(m+n-2))) (Robinson), slow in worst case; Karlin conjecture O(t**-1/2) disproved for adversarial tie-breaking (Daskalakis-Pan)` |
| 748 | `0f082e8b` | `Rule` | `Multiplicative Weights for Zero-Sum` | `Freund-Schapire: after T = O(ln n / eps**2) rounds the average strategy is an eps-optimal minimax strategy; basis for boosting` |
| 749 | `9a2938c7` | `Rule` | `Optimistic Mirror Descent and Fast Convergence` | `optimistic Hedge reaches O(1/T) convergence rate to equilibrium in zero-sum games (Rakhlin-Sridharan, Daskalakis et al.); last-iterate guarantees for extragradient` |
| 750 | `781a67ff` | `Rule` | `Extensive Form Games` | `game tree with information sets; perfect recall allows behavioural strategies; Kuhn theorem: mixed and behavioural strategies equivalent under perfect recall` |
| 751 | `63db4439` | `Rule` | `Sequence Form Koller-Megiddo-von Stengel` | `realisation plans r over sequences with linear flow constraints E r = e; zero-sum extensive game equilibrium by LP of size linear in the tree; general two-player by Lemke on the sequence form` |
| 752 | `849bc903` | `Rule` | `Backward Induction and Subgame Perfect Equilibrium` | `finite perfect information games have a pure subgame perfect equilibrium (Zermelo, Kuhn); complexity linear in the tree size; chess/checkers solving relies on retrograde analysis` |
| 753 | `ea2c2024` | `Rule` | `Counterfactual Regret Minimisation CFR` | `self-play regret matching at each information set converges to Nash in zero-sum extensive games at O(1/sqrt T) average regret, Poker AI: Libratus, Pluribus and DeepStack; CFR+ and Discounted CFR faster in practice` |
| 754 | `8a941ec2` | `Rule` | `Excessive Gap Technique` | `first-order smoothing method for the sequence-form saddle problem converges at O(1/eps) iterations (Hoda et al.)` |
| 755 | `89c0b2b6` | `Rule` | `Blackwell Approachability` | `a set C is approachable by vector payoffs iff each halfspace containing C is approachable; equivalent to no-regret algorithms (Abernethy-Bartlett-Hazan)` |
| 756 | `110e87f0` | `Rule` | `Repeated Games Folk Theorem` | `any feasible and individually rational payoff vector of a stage game is a subgame perfect equilibrium payoff of the infinitely repeated game with patient players (Fudenberg-Maskin); finitely repeated version needs multiple stage equilibria (Benoit-Krishna)` |
| 757 | `42c2471d` | `Rule` | `Stochastic Games Shapley` | `zero-sum stochastic games with discounting have a value given by a contraction operator; solved by value iteration; undiscounted games Mertens-Neyman and Bewley-Kohlberg Puiseux series values` |
| 758 | `46d16adf` | `Rule` | `Combinatorial Games Sprague-Grundy` | `every impartial game position is equivalent to a nim-heap of size mex of followers' values; sums of games XOR; nim position P iff XOR of heap sizes is zero (Bouton)` |
| 759 | `5c355790` | `Rule` | `Mex and Nim-Sum` | `grundy(P) = mex{grundy(Q): Q follower}; nim sum a xor b; games Kayles, Dawson, subtraction games have periodic Grundy sequences (octal games)` |
| 760 | `0bcfd204` | `Rule` | `Partizan Games Conway` | `games with Left and Right options form a partially ordered group with surreal numbers as the number games; Hackenbush values are dyadic rationals; Winning Ways` |
| 761 | `28bf0f00` | `Rule` | `Zero-Sum Complexity of Solving` | `Hex and generalised geography are PSPACE-complete; Go with Japanese ko is EXPTIME-complete; checkers on n x n is EXPTIME-complete` |


#### P11.C03 Cooperative Games  (leaves 762..784, 23 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 762 | `43d78e17` | `Rule` | `Transferable Utility Game: coalitional function v: 2**N` | `R with v(empty) = 0; imputation x with x(N) = v(N) and x_i >= v({i})` |
| 763 | `73b0d49f` | `Rule` | `Core of a TU Game` | `C(v) = {x : x(N) = v(N), x(S) >= v(S) for all S}; nonempty iff v is balanced (Bondareva-Shapley theorem); balanced means for every balanced collection weights the weighted sum of v(S) is at most v(N)` |
| 764 | `57a112fa` | `Rule` | `Bondareva-Shapley Theorem` | `the core is nonempty iff for all balanced collections B with weights lambda_S, sum lambda_S v(S) <= v(N); proof by LP duality; checking balancedness is an LP with exponentially many constraints` |
| 765 | `1617b113` | `Rule` | `Convex Games Shapley` | `v supermodular (v(S) + v(T) <= v(S union T) + v(S intersect T)) implies the core is the convex hull of the n! marginal vectors and the Shapley value is its barycentre` |
| 766 | `93960234` | `Rule` | `Shapley Value` | `phi_i(v) = sum over S not containing i of \|S\|!(n - \|S\| - 1)!/n! * (v(S + i) - v(S)); average of marginal contributions over random orderings; unique solution satisfying efficiency, symmetry, null player and additivity` |
| 767 | `1c85a0f6` | `Rule` | `Shapley Axioms` | `efficiency sum phi_i = v(N); symmetry; dummy/null player phi_i = 0 if marginal contributions are zero; additivity phi(v + w) = phi(v) + phi(w); Young: strong monotonicity characterisation` |
| 768 | `d7529acf` | `Rule` | `Shapley Value Computation Complexity` | `exact computation is #P-hard in general (Deng-Papadimitriou) but polynomial for weighted voting games with small weights by DP, and approximable by permutation sampling with error O(1/sqrt m); additive Monte Carlo estimators use stratified sampling` |
| 769 | `2563e37a` | `Rule` | `Shapley Value in ML` | `SHAP uses Shapley values of a conditional expectation game over features; exact for trees via TreeSHAP O(T L D**2) per sample; KernelSHAP regression with the Shapley kernel (M-1)/(C(M,\|z\|)\|z\|(M-\|z\|))` |
| 770 | `6b21b1f8` | `Rule` | `Banzhaf Power Index` | `beta_i = (number of coalitions where i is a swing)/2**(n-1); weighted voting; computed by generating functions in pseudo-polynomial time; NP-hard in general` |
| 771 | `0df02669` | `Rule` | `Shapley-Shubik Power Index` | `Shapley value of the simple game; counts pivotal positions in permutations; UN Security Council computed values; Penrose square-root law for equal voting power` |
| 772 | `9d89d1c9` | `Rule` | `Nucleolus Schmeidler` | `unique imputation lexicographically minimising the sorted vector of coalition excesses e(S, x) = v(S) - x(S); lies in the core when the core is nonempty; computed by sequence of LPs (Maschler-Peleg-Shapley); NP-hard in general (Faigle et al.)` |
| 773 | `930df8d5` | `Rule` | `Kernel and Bargaining Set` | `Davis-Maschler kernel contains nucleolus; bargaining set M1 of objections and counterobjections; intersections with the core` |
| 774 | `984af4e2` | `Rule` | `Weighted Voting Games Complexity` | `core nonemptiness polynomial (veto player existence), Shapley value computation #P-complete, power indices computed by dynamic programming over weights (Matsui-Matsui)` |
| 775 | `2eab7a92` | `Rule` | `Simple Games` | `v in {0,1} monotone; the core is the set of weight vectors over veto players; Nakamura number bounds Condorcet cycles` |
| 776 | `44ff4e0d` | `Rule` | `Matching Games and Assignment Game` | `core of the assignment game is the dual LP polytope (Shapley-Shubik 1971); min-cost spanning tree games and flow games have nonempty cores (Kalai-Zemel)` |
| 777 | `9d2e16ac` | `Rule` | `Cost Sharing Core for Facility Location` | `metric facility location games have core approximate within 1.52; core may be empty for set cover games; cost allocation by LP duality` |
| 778 | `2d545944` | `Rule` | `Aumann-Maschler Talmud Bankruptcy Problem` | `contested garment rule and the Talmud rule correspond to the nucleolus of the bankruptcy game; proportional rule as a baseline` |
| 779 | `1dcd261a` | `Rule` | `Bargaining Nash Solution` | `unique solution maximising the product (u1 - d1)(u2 - d2) subject to Pareto efficiency, symmetry, scale invariance and IIA (Nash 1950); Kalai-Smorodinsky replaces IIA by individual monotonicity` |
| 780 | `6ffb60b0` | `Rule` | `Rubinstein Alternating Offers` | `unique subgame perfect equilibrium of the infinite horizon alternating offers game with discount factors delta_1, delta_2 gives player 1 the share (1 - delta_2)/(1 - delta_1 delta_2)` |
| 781 | `dd45460c` | `Rule` | `Fair Division Cake Cutting` | `proportional division by Dubins-Spanier moving knife; envy-free for n=3 by Selfridge-Conway; bounded protocols for envy-free division by Aziz-Mackenzie in n**n**n**n**n**n queries; Omega(n**2) lower bound for proportional (Edmonds-Pruhs)` |
| 782 | `3dd12db4` | `Rule` | `Maximin Share and EF1 Allocation` | `indivisible goods; envy-freeness up to one good (EF1) always exists by round robin or envy-cycle elimination (Lipton et al.); EFX existence open for 4 agents; maximin share guarantees 3/4 + 3/(3836 n) (Garg-Taki) with counterexamples to full MMS (Kurokawa-Procaccia-Wang)` |
| 783 | `011e2701` | `Rule` | `Nash Social Welfare Maximisation` | `maximising product of valuations is APX-hard, 1.45-approximation for additive valuations (Barman et al.), Fisher market convex program Eisenberg-Gale: max sum B_i log u_i subject to supply constraints gives competitive equilibrium` |
| 784 | `be2cbe56` | `Rule` | `Fisher Market Eisenberg-Gale` | `CE prices are Lagrange multipliers of the convex program max sum_i B_i log u_i; for linear utilities computed in strongly polynomial time (Orlin, Vegh) and by tatonnement/proportional response dynamics converging at rate O(1/t)` |


#### P11.C04 Mechanism Design and Price of Anarchy  (leaves 785..806, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 785 | `cf4a5f03` | `Rule` | `Price of Anarchy` | `PoA = max over equilibria of cost / optimum cost (min problems); price of stability uses the best equilibrium` |
| 786 | `c9db913d` | `Rule` | `Pigou Network PoA` | `linear costs give PoA 4/3 (Roughgarden-Tardos); for polynomials of degree p, PoA = (1 - p (p+1)**(-(p+1)/p))**-1 (about p/ln p for large p); for arbitrary latency functions unbounded` |
| 787 | `d9916fb5` | `Rule` | `Selfish Routing Nonatomic` | `Wardrop equilibrium minimises the Beckmann potential sum_e integral_0^(f_e) c_e(x) dx; unique edge flows when costs are strictly increasing` |
| 788 | `9eb412be` | `Rule` | `Braess Paradox` | `adding a zero-cost edge can raise equilibrium travel time from 1.5 to 2 in the standard 4-node example; PoA 4/3 is attained` |
| 789 | `54998db6` | `Rule` | `Atomic Congestion Games PoA` | `for affine costs PoA = 5/2 (unweighted, Awerbuch et al., Christodoulou-Koutsoupias), 1 + phi = 2.618 weighted; for polynomials of degree d, Theta((d / ln d)**(d+1))` |
| 790 | `1090ff24` | `Rule` | `Smoothness Framework Roughgarden` | `a game is (lambda, mu)-smooth if sum_i C_i(s_i*, s_-i) <= lambda C(s*) + mu C(s); then PoA of pure, mixed, correlated and CCE and no-regret outcomes is at most lambda/(1 - mu)` |
| 791 | `47c1ad8e` | `Rule` | `Smoothness Example` | `affine congestion games are (5/3, 1/3)-smooth, giving 5/2; cost-sharing network design games have price of stability H_n (Anshelevich et al.)` |
| 792 | `3cab33b6` | `Rule` | `Price of Stability Network Design` | `Shapley cost sharing network design games have pure Nash equilibria (potential) with price of stability at most H_n = O(log n); Omega(log n / log log n) lower bound for directed` |
| 793 | `7c18d2e8` | `Rule` | `Auctions Vickrey` | `second-price sealed bid auction is dominant-strategy truthful (Vickrey 1961); generalised to VCG with payments p_i = externality imposed on others` |
| 794 | `40c1cfac` | `Rule` | `VCG Mechanism` | `choose allocation maximising reported social welfare, charge each agent the harm to others; truthful, efficient, individually rational; computing the allocation is NP-hard for combinatorial auctions` |
| 795 | `a490e1a3` | `Rule` | `Revenue Equivalence Theorem` | `in independent private values with the same allocation rule at the same lowest type payoff, expected revenue of any two auctions are equal; first-price symmetric equilibrium bid b(v) = (n-1)/n v for uniform [0,1]` |
| 796 | `0cb84cd3` | `Rule` | `Myerson Optimal Auction` | `allocate to the highest nonnegative virtual value phi(v) = v - (1 - F(v))/f(v) for regular F; for uniform [0,1] two bidders the reserve price is 1/2 and expected revenue 5/12` |
| 797 | `516a375c` | `Rule` | `Bulow-Klemperer Theorem` | `a second price auction with n + 1 bidders raises at least as much revenue as the optimal auction with n bidders (i.i.d. regular)` |
| 798 | `de07a8da` | `Rule` | `Combinatorial Auction Winner Determination` | `NP-hard; no m**(1/2 - eps) approximation for general bids (Lehmann-O'Callaghan-Shoham, Sandholm); IP solvers handle hundreds of items; XOR/OR bids languages` |
| 799 | `174aa35b` | `Rule` | `Truthful Approximation for Submodular Valuations` | `maximal-in-range mechanisms; Dobzinski-Vondrak show a polynomial-communication gap for truthful versus nontruthful in the value oracle model` |
| 800 | `05946259` | `Rule` | `Myerson Characterisation of Truthful Single-Parameter Mechanisms` | `truthful iff the allocation x_i(b_i) is monotone and payment p_i = b_i x_i(b_i) - integral_0^(b_i) x_i(z) dz` |
| 801 | `1390c0aa` | `Rule` | `Knapsack Auction and Archer-Tardos` | `monotone approximation algorithm yields a truthful mechanism with Myerson payments; the knapsack FPTAS can be made monotone (Briest-Krysta-Vocking)` |
| 802 | `911eb986` | `Rule` | `Gibbard-Satterthwaite Theorem` | `any deterministic onto social choice function over at least 3 alternatives that is strategyproof is dictatorial` |
| 803 | `f4725361` | `Rule` | `Arrow Impossibility Theorem` | `no rank-order voting with at least 3 alternatives satisfies unrestricted domain, Pareto, IIA and non-dictatorship` |
| 804 | `04176e8e` | `Rule` | `Roberts Theorem` | `affine maximisers are the only truthful, unrestricted-domain, onto mechanisms for 3 or more outcomes with quasi-linear utilities` |
| 805 | `69e6312d` | `Rule` | `Condorcet Winner and Kemeny Rule` | `Kemeny ranking minimises Kendall-tau distance to votes; NP-hard even for 4 voters (Dwork et al.), 2-approximation by Borda-like or 1.5 by Ailon-Charikar-Newman pivot on tournaments` |
| 806 | `b1838cc1` | `Rule` | `Social Choice Computational` | `manipulation of plurality is easy, of STV NP-hard (Bartholdi-Orlin), Dodgson score NP-hard (Hemaspaandra); Copeland and Borda manipulation complexities by Faliszewski and Procaccia` |


### Part P12 — DYNAMIC PROGRAMMING ON DISCRETE STRUCTURES  (leaves 807..844)


#### P12.C01 Core Principles  (leaves 807..817, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 807 | `b7867042` | `Rule` | `Bellman Optimality Principle` | `an optimal policy for a multistage decision problem has the property that remaining decisions are optimal for the state resulting from the first decision` |
| 808 | `90ca7e28` | `Rule` | `Optimal Substructure and Overlapping Subproblems` | `DP applies when subproblem solutions compose and subproblems recur; memoisation visits only reachable states` |
| 809 | `ed133a16` | `Rule` | `DP Recurrence on DAG` | `value of a state is the best over outgoing decisions of cost plus value of successor; solved in reverse topological order in O(states + transitions)` |
| 810 | `551766b6` | `Rule` | `Finite Horizon Bellman Equation` | `V_t(s) = min_a [c(s,a) + E V_(t+1)(s')], V_T given; backward induction complexity O(T \|S\|\|A\|)` |
| 811 | `54e4d36a` | `Rule` | `Discounted Infinite Horizon Contraction` | `Bellman operator is a gamma-contraction in sup norm so value iteration converges linearly with ratio gamma to the unique fixed point; iteration count about log(1/eps)/(1 - gamma)` |
| 812 | `3456d55e` | `Rule` | `Policy Iteration` | `evaluate policy by solving linear system then improve greedily; terminates in a finite number of steps; at most O(\|A\|**\|S\| / \|S\|) iterations; for discounted MDP strongly polynomial O(m n/(1-gamma) log(n/(1-gamma))) (Ye, Hansen-Miltersen-Zwick)` |
| 813 | `8b92c5d0` | `Rule` | `MDP as LP` | `min sum_s V(s) s.t. V(s) >= r(s,a) + gamma sum P V for all (s,a); dual is occupation measure LP; solved by ellipsoid in polynomial time; Ye shows simplex strongly polynomial for fixed gamma` |
| 814 | `8c911a34` | `Rule` | `Optimal Stopping Secretary Problem` | `reject the first n/e candidates then pick the first better than all; success probability tends to 1/e = 0.3679 (Lindley, Dynkin); exact for n=10 is 0.3987` |
| 815 | `3e2ae486` | `Rule` | `Prophet Inequality` | `for independent random variables a single threshold rule achieves at least half the expected maximum (Krengel-Sucheston-Garling) and 1/2 is tight; with i.i.d. variables 0.745 (Correa et al.)` |
| 816 | `84381012` | `Rule` | `Multi-Armed Bandit Gittins Index` | `optimal policy for discounted bandits plays the arm with the highest Gittins index (Gittins-Jones 1974); indexes computed by calibration or restart-in-state in O(n**3)` |
| 817 | `14ac7662` | `Rule` | `UCB and Regret Bounds` | `UCB1 has regret O(sum_i log T / Delta_i) and Lai-Robbins lower bound sum_i log T / KL(p_i, p*); EXP3 gives O(sqrt(T K log K)) adversarial regret` |


#### P12.C02 Classical DP Problems  (leaves 818..844, 27 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 818 | `c8204827` | `Rule` | `Longest Common Subsequence` | `L[i][j] = L[i-1][j-1] + 1 or max(L[i-1][j], L[i][j-1]); O(mn) time, Hirschberg O(min(m,n)) space; conditional lower bound n**(2-o(1)) under SETH (Abboud et al.; Bringmann-Kunnemann)` |
| 819 | `383b22d7` | `Rule` | `Edit Distance Wagner-Fischer` | `O(mn) DP; see algorithm-analysis-complexity for lower bounds and speedups` |
| 820 | `0314ebe3` | `Rule` | `Matrix Chain Multiplication` | `M[i][j] = min_k M[i][k] + M[k+1][j] + p_(i-1) p_k p_j in O(n**3); Hu-Shing O(n log n) via polygon triangulation` |
| 821 | `3d31aaf0` | `Rule` | `Optimal Binary Search Tree Knuth` | `DP with root monotonicity r[i][j-1] <= r[i][j] <= r[i+1][j] gives O(n**2) instead of O(n**3); Hu-Tucker for alphabetic trees O(n log n)` |
| 822 | `eea2f5d2` | `Rule` | `Knuth-Yao Quadrangle Inequality Speedup` | `if the cost satisfies the quadrangle inequality w(a,c) + w(b,d) <= w(a,d) + w(b,c) for a<=b<=c<=d then optimal split indices are monotone and DP runs in O(n**2); for 1D recurrences Monge gives O(n log n)` |
| 823 | `ecf87502` | `Rule` | `Divide and Conquer DP Optimisation` | `dp[i][j] = min_k dp[i-1][k] + C(k,j) with monotone argmin computes a layer in O(n log n); total O(K n log n) for K layers` |
| 824 | `2bff40c8` | `Rule` | `Convex Hull Trick` | `dp[j] = min_k (dp[k] + b_k a_j) with monotone slopes handled by a deque in amortised O(n); Li Chao tree O(n log n) for arbitrary` |
| 825 | `cd40fd56` | `Rule` | `Aliens Trick Lagrangian Optimisation` | `remove the cardinality constraint by penalty lambda per piece and binary search lambda; valid when the optimal value is convex in the count; gives O(n log(range) * T) instead of O(K T)` |
| 826 | `df2320c3` | `Rule` | `SMAWK Algorithm` | `row minima of a totally monotone matrix in O(n + m) time (Aggarwal-Klawe-Moran-Shor-Wilber); drives concave Monge DP in linear time` |
| 827 | `66eed181` | `Rule` | `Coin Change and Partition Counts` | `number of ways to make n from coins counted by DP O(n k); integer partitions p(n) by Euler pentagonal recurrence p(n) = sum_k (-1)**(k+1) (p(n - k(3k-1)/2) + p(n - k(3k+1)/2)) in O(n**1.5)` |
| 828 | `b6e90697` | `Rule` | `Rod Cutting and Unbounded Knapsack` | `r_n = max_(1<=i<=n) p_i + r_(n-i) in O(n**2); standard in CLRS` |
| 829 | `4c210cf3` | `Rule` | `Weighted Interval Scheduling` | `sort by finish time, OPT(j) = max(OPT(j-1), w_j + OPT(p(j))) with p(j) the last compatible job, O(n log n); greedy earliest-finish is optimal for the unweighted case (Kleinberg-Tardos)` |
| 830 | `70316335` | `Rule` | `Sequence Alignment Needleman-Wunsch and Smith-Waterman` | `global and local alignment DP O(mn); affine gap penalties by Gotoh in three matrices; banded variants and bit-parallel Myers O(mn/w)` |
| 831 | `d6894933` | `Rule` | `Viterbi Algorithm` | `most likely hidden state path O(T N**2) in a hidden Markov model; max-product on a chain; log-domain to avoid underflow; beam search as approximation` |
| 832 | `bab7884c` | `Rule` | `Forward-Backward and Baum-Welch` | `sum-product on a chain computes posterior marginals in O(T N**2); EM for HMM parameters; scaling or log-sum-exp for stability` |
| 833 | `7b2295a3` | `Rule` | `Bitmask DP and Subset Convolution` | `TSP, assignment of tasks and set partition DPs over 2**n subsets; Bjorklund-Husfeldt-Kaski-Koivisto subset convolution computes the ranked zeta transform in O(2**n n**2) time versus 3**n naive` |
| 834 | `e1a85579` | `Rule` | `Zeta and Mobius Transform on Subsets` | `fast zeta transform f^(S) = sum_(T subset S) f(T) in O(2**n n); inverse by Mobius; basis for inclusion-exclusion DPs and Hamiltonicity counts` |
| 835 | `a10061ae` | `Rule` | `Tree DP and Treewidth DP` | `independent set on tree O(n); on tree decomposition of width w with nice decompositions O(2**w n); counting colourings and Steiner tree by rank-based approach` |
| 836 | `28405c1b` | `Rule` | `Bellman-Held-Karp for Hamiltonian Path and Set Cover` | `O(2**n n**2) DP; exact set cover via inclusion-exclusion in O*(2**n) and polynomial space (Bjorklund-Husfeldt-Koivisto)` |
| 837 | `d6ba822e` | `Rule` | `Digit DP and Counting` | `count integers in [0, N] with a digit property by a DP over position, tight flag and state; complexity O(L * states * base)` |
| 838 | `ef17ccd4` | `Rule` | `Interval DP and Optimal Triangulation` | `dp over [i,j] splitting at k, O(n**3); polygon triangulation min weight, matrix chain isomorphism; parenthesisation counts are Catalan numbers` |
| 839 | `473d8c8c` | `Rule` | `Profile DP on Grids` | `broken-profile DP counts domino tilings of an m x n board in O(m n 2**m); the number of domino tilings of 8 x 8 is 12988816 (Kasteleyn, Temperley-Fisher)` |
| 840 | `8c7cdb0a` | `Rule` | `Parametric and Monotone Matrix Searching` | `Monge DP, Knuth speedup and SMAWK-based algorithms unify through the quadrangle inequality; conditions listed above` |
| 841 | `b4668f33` | `Rule` | `Dynamic Programming Lower Bound Fine-Grained` | `LCS, edit distance and Frechet distance need quadratic time under SETH; k-SUM needs n**ceil(k/2) time under the k-SUM conjecture; APSP/3SUM conjectures give cubic and quadratic barriers` |
| 842 | `769bb1da` | `Rule` | `Approximate DP and Rounding` | `rounding state values to geometric grids converts pseudo-polynomial DPs to FPTASs (subset sum, knapsack, scheduling) with (1 + eps)**n error accumulation controlled by trimming (Ibarra-Kim, Woeginger scheme)` |
| 843 | `2946e800` | `Rule` | `Woeginger FPTAS Framework` | `a DP over an n-step process with state-vector trimming yields an FPTAS when the transitions satisfy a standard monotone-with-bounded-error condition (benevolent DP, Woeginger 2000)` |
| 844 | `e7101225` | `Rule` | `Reinforcement-Style DP Approximation` | `neural fitted value iteration approximates V without guarantees; error bound \|\|V_k - V*\|\|_inf <= 2 gamma eps / (1 - gamma)**2 for per-step approximation error eps (Bertsekas-Tsitsiklis)` |


### Part P13 — FALLBACK AND APPROXIMATION METHODS: DISCRETE OPTIMISATION  (leaves 845..941)


#### P13.C01 Diagnosis and Method Selection  (leaves 845..850, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 845 | `d015ae25` | `Rule` | `Fallback Decision Ladder` | `try in order special structure (TU, flow, matching, matroid, DP with small state), exact MIP with a good formulation, decomposition (Benders/Dantzig-Wolfe), then relaxation plus rounding with a certificate, then metaheuristic with a bound; stop at the first level whose gap and time are acceptable` |
| 846 | `75b03ceb` | `Rule` | `Structure Detection Checklist` | `network matrix detection (row/column scaling to a graph incidence), interval and consecutive-ones test O(n+m) (Booth-Lueker PQ-tree), bipartiteness, treewidth heuristics (min-degree/min-fill) for DP, submodularity of the objective, Monge arrays for DP speed-ups` |
| 847 | `e64f0a05` | `Rule` | `Formulation Strength Diagnostic` | `compare root LP bound to best known solution; gap above 10 percent after cuts signals a weak formulation (big-M, aggregated flows); disaggregate x_ij <= y_i in facility location and use tight M from bound propagation` |
| 848 | `321e6205` | `Rule` | `Gap and Hardness Diagnostic` | `if the LP is integral on random objectives the problem is likely TU or matching-like; if the SDP/LP integrality gap is known (vertex cover 2, set cover ln n, Max-Cut 0.878) no rounding scheme can beat it` |
| 849 | `31ee9393` | `Rule` | `Time-to-Solution Predictors` | `estimate B&B tree size with the Knuth probe estimator (average of products of fan-outs over random dives) after 50-100 probes; relative standard deviation is large (heavy tails) so use the median of probes` |
| 850 | `6a9b5bb4` | `Rule` | `Heavy-Tail Phenomena` | `B&B and CSP runtimes follow heavy tails (Gomes-Selman); randomised restarts with geometric or Luby schedules (1,1,2,1,1,2,4,..) cut the expected time with unit-time restarts within log factor of optimal` |


#### P13.C02 LP and SDP Relaxation with Rounding  (leaves 851..869, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 851 | `f8679cc0` | `Rule` | `Randomised Rounding Raghavan-Thompson` | `round x_i* to 1 with probability x_i*; Chernoff bound gives constraint violation at most O(log m / log log m) times; set cover needs ln n repetitions for coverage with probability 1 - 1/n` |
| 852 | `33408ab4` | `Rule` | `Randomised Rounding Set Cover` | `pick each set with prob min(1, x_S ln n * c); expected cost <= (c ln n) LP; remaining uncovered elements fixed greedily; ratio ln n + O(1)` |
| 853 | `7ffb0820` | `Rule` | `Threshold and Deterministic Rounding: vertex cover x_v >= 1/2` | `include, 2-approximation; f-approximation for set cover with frequency f; half-integrality lets Nemhauser-Trotter reduce the instance first` |
| 854 | `999d847a` | `Rule` | `Dependent Rounding Pipage and Swap` | `preserves cardinality or matroid constraints exactly and gives negative correlation (Gandhi-Khuller-Parthasarathy-Srinivasan), so Chernoff-type tail bounds still hold` |
| 855 | `305be0a0` | `Rule` | `Iterative Rounding` | `solve LP, fix variables at 0 or 1, drop constraints with few variables, resolve; relies on extreme-point structure (a variable >= 1/2 or constraint with 2 variables); Jain 2-approx survivable network design, spanning tree with degree +1` |
| 856 | `b5749cbf` | `Rule` | `Iterated Randomised Rounding Gap` | `each round must preserve feasibility in expectation; Lau-Ravi-Singh give method templates; solve each LP with warm starts (dual simplex) for speed` |
| 857 | `b0f1fefd` | `Rule` | `SDP Relaxation Goemans-Williamson` | `max sum w_ij (1 - v_i.v_j)/2 over unit vectors; hyperplane rounding E[cut] >= 0.87856 SDP; integrality gap exactly 0.87856 on the worst instances (Feige-Schechtman)` |
| 858 | `9a4b815c` | `Rule` | `SDP Solvers Costs` | `interior point O(n**6) worst for n x n matrix (n**3.5 iterations dense), first-order Burer-Monteiro low-rank factorisation X = V V' with rank r > sqrt(2m) has no spurious local minima generically (Boumal-Voroninski-Bandeira) and costs O(m r) per gradient` |
| 859 | `8850370a` | `Rule` | `Burer-Monteiro Max-Cut` | `block coordinate "mixing method" v_i <- -normalise(sum_j w_ij v_j) converges linearly locally; rank r about sqrt(2n); beats interior-point by orders of magnitude for n >= 10**4 (Wang-Chang-Kolter)` |
| 860 | `999e934e` | `Rule` | `SDP Rounding for Colouring and Clustering` | `vector colouring Karger-Motwani-Sudan gives O(n**0.2072) colours for 3-colourable graphs; Lovasz theta rounding; cut norm and Grothendieck rounding with constant 1.67696 (Davie-Reeds, Krivine bound)` |
| 861 | `519e972c` | `Rule` | `Lovasz Theta Function` | `theta(G) = max sum B_ij s.t. B PSD, trace B = 1, B_ij = 0 on edges; sandwiches alpha(G) <= theta(G) <= chi(G complement); computed by SDP to precision eps in polynomial time` |
| 862 | `e86063f9` | `Rule` | `Sum-of-Squares Rounding Barak-Raghavendra-Steurer` | `degree-t SoS relaxation gives subexponential algorithms for Unique Games in time 2**O(n**eps); rounding via global correlation and conditioning` |
| 863 | `d2849110` | `Rule` | `Lasserre Hierarchy Practicalities` | `level-2 relaxation on n variables has O(n**2) dimensional moment matrices; used up to n of few hundreds; exploit sparsity (correlative, term) to scale; solved by SDP solvers or by first-order sketching` |
| 864 | `32735dea` | `Rule` | `Cutting-Plane Rounding Hybrid` | `solve LP with cut loop, then round by diving with propagation; compare to the dual bound to compute proven gap; round only when fractional entries below 0.3 or above 0.7 are fixed first` |
| 865 | `78f421ec` | `Rule` | `LP-Based Primal-Dual Schema` | `start with a dual feasible y, raise duals until a constraint becomes tight, add the primal element; relaxed complementary slackness with factors alpha for primal, beta for dual gives ratio alpha beta; Jain-Vazirani, Goemans-Williamson` |
| 866 | `8e642c18` | `Rule` | `Dual Fitting Analysis` | `show the greedy cost is at most gamma times a dual solution scaled to feasibility; ratio H_d for set cover, 1.61 for facility location (JMMSV factor-revealing LP)` |
| 867 | `5b21e830` | `Rule` | `Factor-Revealing LP` | `the approximation ratio of a greedy algorithm equals the optimum of an LP over a family of parametrised instances; solved numerically to verify constants (Jain et al. 2003)` |
| 868 | `25294996` | `Rule` | `Multiplicative Weights Fractional Packing and Covering` | `Plotkin-Shmoys-Tardos and Garg-Konemann give (1 + eps) approximate fractional solutions in O(eps**-2 m log n) oracle calls without solving the LP exactly; width-independent variants (Young, Luby-Nisan, Allen-Zhu-Orecchia) reach O~(eps**-1 nnz) via accelerated methods` |
| 869 | `830abc07` | `Rule` | `Solving Mixed Packing-Covering by Nearly Linear Time Algorithms` | `positive LP in O~(nnz / eps) (Allen-Zhu-Orecchia, Wang-Rubinstein-Ma); parallel versions with polylog depth; used for matching, flows, k-clustering relaxations` |


#### P13.C03 Lagrangian Relaxation and Decomposition  (leaves 870..886, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 870 | `38f07665` | `Rule` | `Lagrangian Relaxation Procedure` | `dualise complicating rows with multipliers u >= 0; each evaluation is an easy subproblem; the bound equals the LP of the convex hull of the easy part; use subgradient with Polyak steps then switch to bundle for the last digits` |
| 871 | `54b3f9ef` | `Rule` | `Subgradient Step Rules: t_k = lambda_k (UB - L(u_k)) / \|\|g_k\|\|**2 with lambda_k halved after K non-improving steps (Held-Wolfe-Crowder); convergence guarantee for sum t_k = infinity, t_k` | `0; typical lambda_0 = 2 and 30-60 iterations between halvings` |
| 872 | `93a3260a` | `Rule` | `Bundle and Level Methods` | `solve a quadratic proximal master with cutting-plane model; serious/null step test with parameter m_L in (0,1/2); O(1/eps**2) worst case but linear in practice; level bundle needs no step-size parameter` |
| 873 | `e83c7f8f` | `Rule` | `Volume Algorithm Barahona-Anbil` | `convex combination of subproblem solutions x_bar = alpha x_k + (1 - alpha) x_bar approximates the primal LP solution; used to seed cuts and heuristics for big set partitioning and UFL` |
| 874 | `22d4f8d6` | `Rule` | `Lagrangian Heuristics` | `repair the relaxed solution into a feasible one (greedy fixing, matching on residual) at each iterate; the best feasible value gives the upper bound, giving a gap certificate without a MIP solver` |
| 875 | `e571d88e` | `Rule` | `Lagrangian Decomposition Variable Splitting: copy variables x` | `(x1, x2) with x1 = x2 dualised; each part solved separately (e.g. knapsack and assignment parts of generalised assignment); bound dominates single relaxation when both parts lack integrality` |
| 876 | `2a2f91c1` | `Rule` | `ADMM for Combinatorial Relaxations` | `alternating minimisation of augmented Lagrangian, convergence O(1/k) ergodic rate for convex relaxations; used for LP decoding, MAP-MRF and QAP relaxations; penalty rho adaptive (residual balancing)` |
| 877 | `f540fe89` | `Rule` | `Dual Decomposition for MAP` | `tree-structured subproblems with agreement dual variables; zero duality gap iff LP local polytope tight; sub-gradient or accelerated smoothing (Jojic et al.) dual ascent; certificate: primal-dual gap` |
| 878 | `481b9668` | `Rule` | `Column Generation Method` | `restricted master LP with subset of columns; price out columns with negative reduced cost c_j - pi'a_j via the pricing subproblem; terminates when none; Lagrangian bound z_RMP + k * min reduced cost (Farley, Lubbecke-Desrosiers) available for early termination` |
| 879 | `64691fb9` | `Rule` | `Column Generation Stabilisation` | `dual smoothing (Wentges, Neame), dual boxes (du Merle et al. 1999), in-out separation (Ben-Ameur-Neto); reduce iterations 2-10 times on degenerate cutting stock and VRP` |
| 880 | `7b0b27c1` | `Rule` | `Dual Ascent and Dual Box Parameters` | `keep duals within epsilon of the stability centre; update the centre on improvement in Lagrangian bound; box width reduces to zero when the centre is optimal` |
| 881 | `df281271` | `Rule` | `Heuristic Pricing and Pricing Rules` | `solve pricing heuristically first (many columns per iteration via pool, restricted dynamic programming) and exactly only to prove optimality; partial pricing for network problems` |
| 882 | `1ec0f83d` | `Rule` | `Branch-Price-and-Cut Practicalities` | `robust cuts do not change the pricing structure; non-robust cuts (subset-row) require extended labels; limited-memory rank-1 cuts (Pecin et al.) keep labelling tractable; ng-route relaxation neighbourhood size 8-16` |
| 883 | `0269d4b9` | `Rule` | `Benders Decomposition Acceleration` | `Magnanti-Wong Pareto-optimal cuts via core points; in-out stabilisation; Benders with callbacks and reverse; multicut versus single cut (Birge-Louveaux) trade master size and iterations` |
| 884 | `5d135ebd` | `Rule` | `Logic-Based and Combinatorial Benders` | `when the subproblem is a feasibility check on integers, add no-good cuts derived from minimal infeasible subsets (IIS) found by deletion filter; cut strength depends on IIS size` |
| 885 | `915d3e84` | `Rule` | `Dantzig-Wolfe versus Lagrangian Equivalence` | `same bound; DW solves master LP exactly via simplex, Lagrangian by subgradient; bundle produces primal solutions; use DW when the master LP is small and duals are stable` |
| 886 | `edafb0b2` | `Rule` | `Diving and Rounding Heuristics Dual Bound Interaction` | `always report the best bound from the root LP with cuts, and best incumbent from heuristics; reduce the LP-gap with reduced-cost fixing using incumbent after each improvement` |


#### P13.C04 Local Search, Metaheuristics and Large Neighbourhoods  (leaves 887..908, 22 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 887 | `0dd254ef` | `Rule` | `Local Search with Guarantees` | `swap local search for k-median gives 3 + 2/p (Arya et al.); k-means 9 + eps; max-k-coverage and p-set packing k/2 + eps (Hurkens-Schrijver); matroid intersection 1/(p) type ratios; Chandra-Halldorsson independent sets of bounded degree` |
| 888 | `d7e598b3` | `Rule` | `Local Search Hardness PLS` | `finding a local optimum of 2-opt-like neighbourhoods is PLS-complete in general (Johnson-Papadimitriou-Yannakakis) but typically polynomial iterations; smoothed analysis gives polynomial bounds (Englert-Roglin-Voecking)` |
| 889 | `5f848d45` | `Rule` | `Simulated Annealing Guarantees` | `with logarithmic cooling T_k = c / ln k and c at least the maximum depth of local minima (Hajek) converges to a global optimum in probability; in practice geometric cooling alpha 0.95-0.99 with restarts` |
| 890 | `6b30373a` | `Rule` | `Hajek Critical Depth` | `the critical depth d* of the landscape is the largest depth of a non-global local minimum; annealing with c >= d* converges almost surely in distribution; the expected time is exp(d*/T)-like` |
| 891 | `0f0c089f` | `Rule` | `Tabu Search Tenure Rules` | `tenure t = t0 + rand(0, delta) with t0 about 10 + n/100 (Glover); aspiration by best-so-far; reactive tabu (Battiti-Tecchiolli) adapts tenure on cycling; strategic oscillation across feasibility boundary` |
| 892 | `c382a206` | `Rule` | `Iterated Local Search and Basin-Hopping` | `local search then perturbation of strength tuned to escape basins (double-bridge for TSP, k random moves for QAP); acceptance criterion better-or-restart; Lourenco-Martin-Stutzle framework` |
| 893 | `c1bf4556` | `Rule` | `Variable Neighbourhood Search` | `systematic change of neighbourhood N_1 .. N_kmax when stuck (shaking then local search); reduced VNS skips local search; general VNS uses variable neighbourhood descent as local search (Hansen-Mladenovic)` |
| 894 | `17d8e464` | `Rule` | `GRASP` | `greedy randomised adaptive search with restricted candidate list alpha in [0,1] and local search, with path relinking; reactive alpha learned from solution quality (Resende)` |
| 895 | `f676f143` | `Rule` | `Genetic Algorithms with Crossover Guarantees` | `EAX for TSP, OX/PMX for permutations, partition crossover for pseudo-Boolean; population diversity control by niching; runtime analysis for (1+1) EA on OneMax Theta(n log n) (Droste-Jansen-Wegener), on linear functions O(n log n) (Doerr)` |
| 896 | `54b97e63` | `Rule` | `Runtime Analysis of Evolutionary Algorithms` | `expected optimisation time of the (1+1) EA on any pseudo-Boolean function with unique optimum is O(n**n) and Omega(n log n) for functions with unique optimum (Droste); on MST and shortest path O(m**2 (log n + log wmax)) (Neumann-Wegener, Scharnow et al.)` |
| 897 | `e38d86d9` | `Rule` | `Drift Analysis Tools` | `multiplicative drift theorem: if E[X_t - X_(t+1) \| X_t] >= delta X_t then expected time <= (1 + ln(X_0/x_min))/delta; additive and variable drift (Johannsen) used to bound heuristic running time` |
| 898 | `0b352009` | `Rule` | `Large Neighbourhood Search` | `destroy a portion of the incumbent and re-optimise exactly by MIP/CP; ALNS adapts operator weights by roulette wheel with scores sigma1 > sigma2 > sigma3 for new best, improved, accepted; destroy size 10-40 percent of the variables` |
| 899 | `34a529e3` | `Rule` | `Very Large Scale Neighbourhood Search` | `neighbourhoods exponential in size searched by polynomial algorithms (assignment, shortest path, cyclic exchange via negative cycle on improvement graph; Ahuja-Ergun-Orlin-Punnen survey)` |
| 900 | `ff398515` | `Rule` | `Relaxation Induced Neighbourhood Search RINS` | `fix variables where the incumbent and the node LP agree and solve the sub-MIP (Danna-Rothberg-Le Pape); applied every 10-100 nodes with node limit 500` |
| 901 | `9c7a0870` | `Rule` | `Local Branching` | `add Hamming ball constraint of radius k = 10-20 around the incumbent and solve the restricted MIP; used as primal heuristic and for diversification (Fischetti-Lodi 2003)` |
| 902 | `b8ab3d4a` | `Rule` | `Proximity Search` | `replace the objective by distance to the incumbent while demanding an objective improvement by theta (Fischetti-Monaci); useful when the solver struggles to improve` |
| 903 | `7c9f8511` | `Rule` | `Polishing and Solution Merging` | `crossover of population of MIP solutions by fixing agreeing variables and mutation by random fixing; used in CPLEX solution polishing (Rothberg 2007)` |
| 904 | `66ceac61` | `Rule` | `Fix-and-Propagate and Relax-and-Fix` | `fix integer variables in blocks (time periods) solving relaxed rest; produces a feasible start in seconds for lot sizing and scheduling; Pochet-Wolsey` |
| 905 | `567a104d` | `Rule` | `Kernel Search and Iterative Fixing` | `choose kernel of promising variables by LP duals, solve sub-MIP with buckets of remaining variables (Angelelli et al.); good for portfolio and facility location` |
| 906 | `5191eb37` | `Rule` | `Ant Colony and Swarm Methods` | `pheromone update tau <- (1 - rho) tau + sum Delta tau; MAX-MIN ant system bounds tau in [tau_min, tau_max]; convergence proofs exist for value (Gutjahr) but no approximation guarantee; competitive on routing and QAP` |
| 907 | `50304362` | `Rule` | `Memetic and Hybrid Metaheuristics` | `genetic search with local search per offspring; HGS for VRP uses population management by biased fitness with diversity contribution; state-of-the-art on CVRP benchmarks` |
| 908 | `a7420e49` | `Rule` | `Quality Diagnostics for Metaheuristics` | `run-time distributions (RTD) across seeds, time-to-target plots (Aiex-Resende-Ribeiro) fit shifted exponential; report best, median, success rate to target, and gap to the best bound` |


#### P13.C05 Primal Heuristics for MIP  (leaves 909..919, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 909 | `126aaf94` | `Rule` | `Feasibility Pump Fischetti-Glover-Lodi` | `alternate rounding x~ = round(x*) and LP projection min \|\|x - x~\|\|_1 over the LP polytope; stops when x* integral; random flips on cycling; objective feasibility pump blends the original objective with weight alpha decayed by 0.9; finds a feasible solution on about 98 percent of MIPLIB 2003` |
| 910 | `caf63234` | `Rule` | `Feasibility Pump Cycling Handling` | `if the rounded point repeats flip the T entries with highest \|x*_j - x~_j\| (T random in [10,30]); after 20 stalls restart from a random perturbation; for general integers use auxiliary variables for L1 distance` |
| 911 | `621876e1` | `Rule` | `Diving Heuristics` | `repeatedly fix the variable by fractional, guided, coefficient, vector-length or pseudo-cost rules, propagate, resolve LP with warm start; limit backtracks to one or two; basic scheme costs 10-50 LP warm starts` |
| 912 | `07731e58` | `Rule` | `Rounding Heuristics` | `simple rounding (lock-based, always feasible if rounding variable respects its locks), Shift-and-Propagate (Berthold-Hendel) and ZI round, which rounds to reduce integrality gap without changing feasibility` |
| 913 | `6edd5863` | `Rule` | `Variable Locks` | `number of rows that can become violated when rounding up (up-locks) or down (down-locks); a variable with zero down-locks can be rounded down without feasibility loss` |
| 914 | `64d3fff5` | `Rule` | `Octane and Pivot-and-Complement` | `heuristics enumerating facets of the octahedron/hypercube hit by ray from LP optimum; useful on pure binary problems (Balas et al.)` |
| 915 | `c6dd021b` | `Rule` | `Sub-MIP Heuristics Limits` | `node limit 500-5000, work limit proportional to nodes in the main tree (10-20 percent of effort); success rate per call of several percent` |
| 916 | `60036b74` | `Rule` | `Solution Pool and Warm Start` | `supply the incumbent as MIP start; solvers complete partial starts by fixing and solving the rest; start can be shifted into the objective cutoff to prune` |
| 917 | `d502a377` | `Rule` | `Primal Bound Cutoff and Objective Cut` | `after a heuristic finds z_inc add c'x <= z_inc - delta (delta = 1 for integral objective), improving pruning; for symmetric problems add orbital cuts` |
| 918 | `c0c80785` | `Rule` | `Warm Starting LP and MIP` | `after bound or cut changes use dual simplex from the stored basis; re-solve after fixing needs about 10-50 pivots instead of thousands; basis stored per node with compression` |
| 919 | `63dfdde7` | `Rule` | `Reoptimisation of Combinatorial Problems` | `after small instance changes use previous solution as start and local repair; for shortest paths dynamic algorithms (Ramalingam-Reps) update in time proportional to the changed region; MST under edge update in O(log n) amortised (Holm et al.)` |


#### P13.C06 Bounds, Gaps and Certification  (leaves 920..929, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 920 | `a3ba338c` | `Rule` | `Dual Bound Sources Hierarchy` | `combinatorial bounds (1-tree, Gilmore-Lawler, Lagrangian) <= LP+cuts <= SDP-based; strengthen by adding cuts or switching to a tighter formulation (extended formulation, arc-flow, Dantzig-Wolfe)` |
| 921 | `a852acc1` | `Rule` | `Optimality Gap Reporting` | `gap_rel = (UB - LB)/max(\|UB\|, 1e-10) in minimisation; solvers default 1e-4; certificates are the primal solution and the dual bound proof; report both with the tolerance` |
| 922 | `c6b038fa` | `Rule` | `Exact Verification of MIP Results` | `rational arithmetic verification (SCIP exact, Cook-Koch-Steffy-Wolter) and VIPR certificates replay the branch-and-cut proof with exact LP duals; numerical errors in floating LP may produce false optima with gaps beyond 1e-9` |
| 923 | `bc07c25d` | `Rule` | `Numerical Safeguards for MIP` | `scale to coefficient range under 1e4-1e6, bound magnitudes of big-M below 1e6, integrality tolerance 1e-6, feasibility tolerance 1e-6; check solutions by recomputing residual in extended precision` |
| 924 | `f41dd6a1` | `Rule` | `Safe Lower Bounds from Inexact Duals Neumaier-Shcherbina` | `given any dual vector y compute rigorous bound b'y - sum_j (reduced cost)^- * (upper bound of variable j) in interval arithmetic; valid even for approximate LP solutions` |
| 925 | `c826b33b` | `Rule` | `Proof Logging and Certificates` | `DRAT/VeriPB certificates for SAT and pseudo-Boolean; VIPR for MIP; Kleinberg Edmonds matching certificates are duals (Tutte-Berge odd set cover) checkable in O(m)` |
| 926 | `9f4227ce` | `Rule` | `Combinatorial Certificate Checking` | `max-flow value verified by a cut of equal capacity, shortest paths by potentials, matching optimality by dual potentials or odd-set cover; any optimal solution of a combinatorial problem should be checked by its min-max dual in linear time` |
| 927 | `a9e2b49f` | `Rule` | `Approximation Ratio Verification by Experiments` | `compute exact optimum on small instances (n <= 12) by brute force/DP, compare to algorithm output; worst-case family generation by LP factor-revealing programs; certify ratios empirically with 95 percent confidence intervals over seeds` |
| 928 | `a9f89af9` | `Rule` | `Sampling-Based Bound Estimation` | `upper bound confidence intervals for stochastic programs by Sample Average Approximation (Mak-Morton-Wood) using batch means; gap estimate with sample size N, bias O(1/N)` |
| 929 | `e73e7286` | `Rule` | `Sample Average Approximation Convergence` | `optimal values of SAA are biased downward (min) with E[v_N] <= v*; optimality gap estimator needs independent evaluation sample; rate O(N**-1/2) with exponential tails for finite feasible sets of size K requiring N of order log K / eps**2` |


#### P13.C07 Parallel, GPU and Distributed Variants  (leaves 930..941, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 930 | `436fe421` | `Rule` | `Parallel Branch and Bound` | `ramp-up with racing (different settings concurrently) then tree distribution by work stealing; UG framework, ParaSCIP solved MIPLIB open instances on 80,000 cores; load balancing by node bound priority; deterministic mode via synchronisation barriers` |
| 931 | `7ef19f87` | `Rule` | `Racing Ramp-Up` | `all solvers run the root with different parameter sets; the winner's setting determines the initial tree; typically improves time to ramp-up phase by 2-5x` |
| 932 | `efa20218` | `Rule` | `Parallel Simplex Limits` | `dual simplex parallelises by column-subset pricing and by solving several bound flips; speedups of 1.5-3x at most; interior-point barrier parallelises through Cholesky (supernodal), 10x on 16 threads; PDLP on GPU uses SpMV only and reaches 10-100x speedups for big LPs to 1e-4 accuracy` |
| 933 | `2dab73e8` | `Rule` | `GPU First-Order LP and QP` | `PDHG with restarts (cuPDLP), iterations about 10**3-10**5 each costing 2 SpMVs; memory bandwidth bound; failures on ill-conditioned LPs stagnate at 1e-4-1e-6 relative error; crossover needed for vertex solutions` |
| 934 | `8176da93` | `Rule` | `GPU Shortest Paths and BFS` | `direction-optimising BFS (Beamer) switches to bottom-up when frontier exceeds n/14... (alpha 14, beta 24 parameters), delta-stepping on GPU in Gunrock, near-linear scaling in edges; Floyd-Warshall blocked in 3 phases` |
| 935 | `3d54635f` | `Rule` | `Parallel Max-Flow and Matching` | `push-relabel with global relabelling on GPU; parallel Hopcroft-Karp; auction algorithm parallelises naturally with Jacobi bidding and eps-scaling; Karp-Sipser for sparse random graphs` |
| 936 | `f4ec6a99` | `Rule` | `GPU Local Search for TSP and VRP` | `2-opt/Or-opt neighbourhood evaluation in parallel (all O(n**2) moves scored, best applied) giving 100-1000x over serial; ACO on GPU; population-level parallelism for GA` |
| 937 | `aaad8bf7` | `Rule` | `Distributed Submodular Maximisation` | `two-round GreeDi and randomised core-sets with 1/2 - eps; MapReduce rounds O(1/eps) for threshold greedy; memory per machine O~(sqrt(nk))` |
| 938 | `641d8ff3` | `Rule` | `Massively Parallel Computation Matching` | `(1 + eps) maximum matching in O(log log n) rounds with O(n) memory per machine (Assadi-Bateni-Bernstein-Mirrokni-Stein); connectivity O(log D) rounds` |
| 939 | `0abaa13c` | `Rule` | `Parallel Metaheuristic Layouts` | `island model with migration every 50-200 generations, cooperative tabu with solution pool, independent multi-start; speedup near linear for independent restarts since heavy tails mean the minimum runtime scales as 1/p for exponential RTD` |
| 940 | `ba9493e1` | `Rule` | `Failure Modes Summary` | `weak big-M leads to LP gaps beyond 50 percent, symmetric formulations create huge trees (use orbital fixing or symmetry-breaking constraints), degeneracy stalls the simplex (perturb), numerical instability from coefficient ranges above 1e9, cut loops stagnating (stop when 3 rounds improve bound under 0.1 percent)` |
| 941 | `4b595196` | `Rule` | `Time-Limited Practice Protocol` | `set a time limit and gap target; log (time, bound, incumbent) trace; if bound stalls after cut rounds switch to heuristics (RINS, local branching); if incumbent stalls and gap large improve formulation or decompose; always output the certified gap not just the solution` |


# 17. REGENERATION
Rebuild `.vdopt` from `discrete-optimization.md` whenever the embedded SHA-256 (§16.3) changes.
