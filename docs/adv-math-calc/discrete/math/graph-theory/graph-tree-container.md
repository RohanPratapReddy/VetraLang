# GRAPH THEORY TREE CONTAINER — `GraphTree` (`$std::tree::graph`) : A FROZEN, ASYNC-ACCESSIBLE TREE OVER `graph-theory.md`

- **NOTE**: New **sub-namespace member** `$std::tree::graph` of the **`std-graph-tree`** package (`$default` scope), part of the discrete-mathematics tree (`discrete/DISCRETE-INDEX.md`), complementing the continuous catalog trees.
- **NOTE**: Its leaves are **exactly the 1676 entries** of [`graph-theory.md`](./graph-theory.md) (802 table rows + 874 rule lines), verified against the source by SHA-256 (§16.3).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`), and `$stmac` defines each state as `$struct: $state_*`.
- **NOTE**: Error codes `E16451..E16458` are an unused block chosen for this container; the spelling is a **PENDING CONVENTION** until the error documents list it.

---

# 1. PURPOSE, DESIGN GOALS & POSITION IN THE STACK
Answers *"graph theory: invariants, colouring, matching, planarity, spectra, algorithms and fallbacks"*

```mermaid
flowchart LR
    CAT["graph-theory.md<br/>(1676 entries)"] --> BLD["GraphTreeBuilder"] --> V[".vgraph (mmap, CRC32C)"] --> TREE["GraphTree"] --> EMIT["GraphEmitter"]
```

# 2–5. ARCHITECTURE, TAXONOMY, DATA MODEL & BUDGET (*computed*)
- 4 levels below root: **20 Parts**, **69 Chapters**, **96 Groups**, **1676 Leaves** (874 rules + 802 rows), **186 branch records**.
- Total Hot Index (Tier 0) = 8N + 16B + HeadIndex(6 B/slot at load 0.9 + 2 B/4 leaves): **28400 B (~27.7 KiB)**; Cold (Tier 4) = 16N: 26816 B.

```vetra
$enum: LeafKind : u8 { Rule = 0, Row = 1 }
$struct: GraphLeafHot { u32 key32; u16 branch_id; u16 prog_id; } # 8 bytes
$struct: GraphBranchRecord { u32 leaf_lo; u32 leaf_hi; u16 parent_id; u16 first_child_id; u16 next_sibling_id; u16 meta_id; } # 16 bytes
$struct: GraphLeafCold { u32 expr_str_off; u32 desc_str_off; u32 source_line; u16 flags; u8 arg_shape; u8 kind; } # 16 bytes
```

# 6–12. API, LOOKUP & `.vgraph` FORMAT
- `O(1)` CHD PHF lookup by name; `O(1)` subtree slice by chapter; wait-free EBR readers (`GraphEpochGuard`); `.vgraph` magic `"VGRAPH"` with CRC32C and SHA-256 verification.

# 13. STATE MACHINE (`$stmac`) & ERRORS (`E16451..E16458`)
```vetra
$struct: $state_graphtree_empty          { $id: 0; u64 allocated_bytes; }
$struct: $state_graphtree_ingesting      { $id: 1; u32 parsed_entries; u32 source_line; }
$struct: $state_graphtree_canonicalizing { $id: 2; u32 programs_pooled; u32 programs_deduped; }
$struct: $state_graphtree_phf_building   { $id: 3; u32 attempt; u64 seed; }
$struct: $state_graphtree_frozen_ready   { $id: 4; u32 epoch; u32 leaf_count; }
$struct: $state_graphtree_mmap_readonly  { $id: 5; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_graphtree_corrupted      { $id: 6; str error_code; str detail; }
$stmac: ($name <- "graph_tree_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_graphtree_empty;
    $transition: ($from <- &$state_graphtree_empty,          $to <- &$state_graphtree_ingesting,      $guard <- (catalog_path_given == true))     { $current_state <- &$state_graphtree_ingesting; }
    $transition: ($from <- &$state_graphtree_ingesting,      $to <- &$state_graphtree_canonicalizing, $guard <- (all_entries_parsed == true))     { $current_state <- &$state_graphtree_canonicalizing; }
    $transition: ($from <- &$state_graphtree_canonicalizing, $to <- &$state_graphtree_phf_building,   $guard <- (programs_hash_consed == true))   { $current_state <- &$state_graphtree_phf_building; }
    $transition: ($from <- &$state_graphtree_phf_building,   $to <- &$state_graphtree_frozen_ready,   $guard <- (phf_built_and_verified == true)) { $current_state <- &$state_graphtree_frozen_ready; }
    $transition: ($from <- &$state_graphtree_empty,          $to <- &$state_graphtree_mmap_readonly,  $guard <- (vgraph_opened == true))            { $current_state <- &$state_graphtree_mmap_readonly; }
    $transition: ($from <- &$state_graphtree_mmap_readonly,  $to <- &$state_graphtree_corrupted,      $guard <- (crc_mismatch_detected == true))  { $current_state <- &$state_graphtree_corrupted; }
}
$struct: GraphRuleNotFound        { u32 code <- 16451u; str error_id <- "E16451"; str head; str message; }
$struct: GraphOutsideValidity     { u32 code <- 16452u; str error_id <- "E16452"; u32 leaf; str validity_note; str message; }
$struct: GraphCatalogCorruptError { u32 code <- 16458u; str error_id <- "E16458"; u32 expected_crc; u32 actual_crc; str message; }
```

# 14. EXPORTS (`$export`)
```vetra
$export: {
    $enum:   { LeafKind },
    $struct: { GraphLeafHot, GraphBranchRecord, GraphLeafCold,
               $state_graphtree_empty, $state_graphtree_ingesting, $state_graphtree_canonicalizing, $state_graphtree_phf_building, $state_graphtree_frozen_ready, $state_graphtree_mmap_readonly, $state_graphtree_corrupted,
               GraphRuleNotFound, GraphOutsideValidity, GraphCatalogCorruptError },
    $stmac:  { graph_tree_lifecycle_fsm }
};
```

# 15. CROSS-LINKS
- [`DISCRETE-INDEX.md`](../../DISCRETE-INDEX.md), [`graph-theory.md`](./graph-theory.md)

# 16. THE COMPLETE CATALOG TREE

## 16.1 Branch outline (*computed*)
| branch | chapter | leaf_lo | leaf_hi | leaves |
|:---|:---|---:|---:|---:|
| **P01** | **DEFINITIONS, CONVENTIONS AND BASIC IDENTITIES** | 0 | 47 | 47 |
| P01.C01 | Graph Objects And Conventions | 0 | 47 | 47 |
| **P02** | **ENUMERATION OF GRAPHS, TREES AND DIGRAPHS** | 47 | 122 | 75 |
| P02.C01 | Labelled Counting Formulas | 47 | 60 | 13 |
| P02.C02 | Unlabelled Counting Via Polya And Burnside | 60 | 75 | 15 |
| P02.C03 | Counts By Class | 75 | 107 | 32 |
| P02.C04 | Counts By Number Of Edges | 107 | 122 | 15 |
| **P03** | **NAMED GRAPHS AND PARAMETRIC FAMILIES** | 122 | 258 | 136 |
| P03.C01 | Closed Forms For Standard Families | 122 | 156 | 34 |
| P03.C02 | Strongly Regular Graphs, Moore Graphs And Cages | 156 | 183 | 27 |
| P03.C03 | Named Graph Invariant Table (Machine-Computed, Exact) | 183 | 223 | 40 |
| P03.C04 | Chromatic Polynomials Of Named Graphs (Exact, Frontier Dynamic Programme) | 223 | 258 | 35 |
| **P04** | **TREES, SPANNING TREES AND DEGREE SEQUENCES** | 258 | 305 | 47 |
| P04.C01 | Tree Characterisations And Parameters | 258 | 270 | 12 |
| P04.C02 | Cayley Formula And Pruefer Codes | 270 | 281 | 11 |
| P04.C03 | Matrix-Tree Theorem And Eulerian Circuits | 281 | 293 | 12 |
| P04.C04 | Degree Sequences And Graphicality | 293 | 305 | 12 |
| **P05** | **CONNECTIVITY, EULERIAN AND HAMILTONIAN GRAPHS** | 305 | 369 | 64 |
| P05.C01 | Connectivity Parameters And Theorems | 305 | 331 | 26 |
| P05.C02 | Eulerian Graphs And Trails | 331 | 342 | 11 |
| P05.C03 | Hamiltonian Graphs: Sufficient Conditions | 342 | 369 | 27 |
| **P06** | **MATCHINGS, COVERS AND FACTORS** | 369 | 409 | 40 |
| P06.C01 | Matchings And Covers | 369 | 396 | 27 |
| P06.C02 | Stable Matching And Factors | 396 | 409 | 13 |
| **P07** | **COLOURING: VERTEX, EDGE, LIST, TOTAL, POLYNOMIALS AND FLOWS** | 409 | 475 | 66 |
| P07.C01 | Vertex Colouring Bounds And Theorems | 409 | 435 | 26 |
| P07.C02 | Chromatic Polynomial Theory | 435 | 455 | 20 |
| P07.C03 | Edge, Total, List And Flow Colouring | 455 | 472 | 17 |
| P07.C04 | Chromatic Polynomial Counts From Exhaustive Enumeration | 472 | 475 | 3 |
| **P08** | **PLANARITY, SURFACES, MINORS AND TREEWIDTH** | 475 | 528 | 53 |
| P08.C01 | Planar Graphs: Characterisations And Counts | 475 | 494 | 19 |
| P08.C02 | Surfaces, Genus And Crossing Numbers | 494 | 509 | 15 |
| P08.C03 | Graph Minors, Excluded Minors And Treewidth | 509 | 528 | 19 |
| **P09** | **EXTREMAL GRAPH THEORY, RAMSEY NUMBERS AND REGULARITY** | 528 | 566 | 38 |
| P09.C01 | Turan-Type Extremal Results | 528 | 547 | 19 |
| P09.C02 | Ramsey Numbers Of Graphs (Small Values; Theory In The Combinatorics Catalogue) | 547 | 556 | 9 |
| P09.C03 | Regularity Lemma And Quasirandomness | 556 | 566 | 10 |
| **P10** | **GRAPH SPECTRA: ADJACENCY, LAPLACIAN, SIGNLESS AND DISTANCE** | 566 | 615 | 49 |
| P10.C01 | Adjacency Spectrum Theory | 566 | 586 | 20 |
| P10.C02 | Cospectral Graphs And Determination By Spectrum | 586 | 594 | 8 |
| P10.C03 | Laplacian And Related Spectra | 594 | 608 | 14 |
| P10.C04 | Spectral Methods For Graph Parameters | 608 | 615 | 7 |
| **P11** | **RANDOM GRAPHS AND PROBABILISTIC STRUCTURE** | 615 | 653 | 38 |
| P11.C01 | Erdos-Renyi Models And Thresholds | 615 | 639 | 24 |
| P11.C02 | Random Regular Graphs, Trees And Network Models | 639 | 653 | 14 |
| **P12** | **DIRECTED GRAPHS AND TOURNAMENTS** | 653 | 683 | 30 |
| P12.C01 | Digraph Connectivity And Structure | 653 | 668 | 15 |
| P12.C02 | Tournament Theory | 668 | 683 | 15 |
| **P13** | **PERFECT GRAPHS AND STRUCTURED GRAPH CLASSES** | 683 | 711 | 28 |
| P13.C01 | Perfect Graphs | 683 | 711 | 28 |
| **P14** | **ALGORITHMS WITH EXACT COMPLEXITIES** | 711 | 763 | 52 |
| P14.C01 | Traversal, Connectivity And Shortest Paths | 711 | 725 | 14 |
| P14.C02 | Spanning Trees, Flows, Cuts And Matchings | 725 | 743 | 18 |
| P14.C03 | Planarity, Isomorphism And Structure Algorithms | 743 | 754 | 11 |
| P14.C04 | Hardness And Parameterised Complexity | 754 | 763 | 9 |
| **P15** | **AUTOMORPHISMS, ISOMORPHISM AND ALGEBRAIC GRAPH THEORY** | 763 | 793 | 30 |
| P15.C01 | Automorphism Groups | 763 | 777 | 14 |
| P15.C02 | Further Verified Counts By Number Of Vertices | 777 | 793 | 16 |
| **P16** | **ATLAS OF SMALL GRAPHS AND TREES (EXACT COMPUTED TABLES)** | 793 | 1202 | 409 |
| P16.C01 | Atlas Of All Graphs On Up To Six Vertices | 793 | 1001 | 208 |
| P16.C02 | Atlas Of All Unlabelled Trees On Up To Ten Vertices | 1001 | 1202 | 201 |
| **P17** | **COMPUTED COUNTING TABLES, PARAMETER DISTRIBUTIONS AND SMALLEST EXAMPLES** | 1202 | 1414 | 212 |
| P17.C01 | Counting Invariants Of Named Graphs | 1202 | 1242 | 40 |
| P17.C02 | Counting Sequences Of Standard Graph Families | 1242 | 1271 | 29 |
| P17.C03 | Parameter Distributions Over All Graphs With At Most Eight Vertices | 1271 | 1394 | 123 |
| P17.C04 | Smallest Graphs With Prescribed Properties | 1394 | 1414 | 20 |
| **P18** | **DOMINATION, DISTANCE, LABELLING AND TOPOLOGICAL INDICES** | 1414 | 1482 | 68 |
| P18.C01 | Domination And Independence Parameters | 1414 | 1422 | 8 |
| P18.C02 | Distance And Diameter Bounds | 1422 | 1430 | 8 |
| P18.C03 | Graph Labelling | 1430 | 1436 | 6 |
| P18.C04 | Topological Indices And Chemical Graph Theory | 1436 | 1482 | 46 |
| **P19** | **DERIVED GRAPHS, HAMMING SCHEMES, HYPERGRAPHS AND MATROID LINKS** | 1482 | 1504 | 22 |
| P19.C01 | Derived And Product Constructions | 1482 | 1494 | 12 |
| P19.C02 | Hypergraphs And Matroid Links | 1494 | 1504 | 10 |
| **P20** | **FALLBACK AND APPROXIMATION METHODS: GRAPH THEORY** | 1504 | 1676 | 172 |
| P20.C01 | Diagnosis: Choosing Between Exact And Approximate Graph Computation | 1504 | 1512 | 8 |
| P20.C02 | Exact Algorithm Extensions That Stay Exponential But Practical | 1512 | 1530 | 18 |
| P20.C03 | Colouring, Clique And Independent Set Heuristics With Measured Behaviour | 1530 | 1546 | 16 |
| P20.C04 | Cuts, Partitioning And Spectral And Semidefinite Methods | 1546 | 1564 | 18 |
| P20.C05 | Approximation Algorithms With Ratios And Failure Modes | 1564 | 1581 | 17 |
| P20.C06 | Sampling, Markov Chains And Randomised Algorithms | 1581 | 1594 | 13 |
| P20.C07 | Sketching, Sparsification, Streaming And Sublinear Methods | 1594 | 1608 | 14 |
| P20.C08 | Integer Programming, SAT And Symmetry Methods For Graph Problems | 1608 | 1615 | 7 |
| P20.C09 | Isomorphism And Canonical Forms In Practice | 1615 | 1621 | 6 |
| P20.C10 | Planarity, Treewidth And Minor Heuristics In Practice | 1621 | 1628 | 7 |
| P20.C11 | Certification, Error Control And Validation | 1628 | 1638 | 10 |
| P20.C12 | Approximation Of Graph Parameters By Simpler Objects And Pointers To Sibling Catalogues | 1638 | 1645 | 7 |
| P20.C13 | High-Performance Graph Kernels And Numerical Eigen-Methods | 1645 | 1666 | 21 |
| P20.C14 | Colouring, Matching And Path Constructions With Constructive Guarantees | 1666 | 1676 | 10 |

## 16.3 Coverage proof
| Check | Result (*computed at generation*) |
| :--- | :--- |
| Source file | `graph-theory.md`, 1999 lines, SHA-256 `f034a45ac3c7f30b61683b31d832d4381f8805adbdf21a68836314b17c31e0f8` |
| Table rows parsed | 802 |
| Rule lines parsed | 874 |
| **Leaves emitted below** | **1676** |
| Source pipe-lines accounted for | 869 = 802 rows + 874 rule rows + 14 header rows + 14 separator rows |
| Unparsed / dropped lines | 0 |
| Entries present in the output | 1676 of 1676 |

## 16.2 Reading the catalog

Text is reproduced verbatim from the catalog (pipes escaped as `\|`; only the backtick wrapper is added). A `Rule` leaf shows `Name: lhs` as the expression and the right-hand side of the first ` -> ` as the result (or the full statement when the rule has no ` -> `). `key` = 32-bit FNV-1a of the whitespace-free expression (equal keys across rows = duplicate-key case, resolved by branch scope).

### Part P01 — DEFINITIONS, CONVENTIONS AND BASIC IDENTITIES  (leaves 0..46)


#### P01.C01 Graph Objects And Conventions  (leaves 0..46, 47 leaves)

> Scope: Graph theory as a handbook of statements: definitions, conventions and parameters (degree, distance, connectivity, independence, domination, colouring, matching, treewidth), counting and enumeration of graphs (labelled and unlabelled, by class, with machine-computed tables for small n), named graphs with computed invariants (order, size, diameter, girth, clique/independence/chromatic numbers, connectivity, automorphism group order, chromatic polynomial, spanning-tree count, Hamiltonicity, planarity, chromatic index, spectrum), parametric families with closed forms (complete, bipartite, cycles, hypercubes, Kneser, Johnson, Paley, strongly regular, Moore graphs, cages), trees (Cayley, Prufer, Otter, degree sequences, centres), connectivity (Whitney, Menger, blocks, ear decompositions), Eulerian and Hamiltonian theory (Dirac, Ore, Chvatal, Chvatal-Erdos, Posa, Tutte, Grinberg), matchings and covers (Hall, Konig, Tutte, Berge, Tutte-Berge, Gallai, Petersen, Edmonds, Birkhoff-von Neumann), colouring (Brooks, Vizing, Four Colour, chromatic polynomial theory, Tutte polynomial, list and total colouring, Hadwiger, Mycielski, Kneser, Lovasz), planarity and surfaces (Euler, Kuratowski, Wagner, Steinitz, Fary, genus, crossing numbers, separators), graph minors and treewidth (Robertson-Seymour, Courcelle, grid theorem), extremal results (Turan, Erdos-Stone, Zarankiewicz, Mantel, cages, Moore bound; Ramsey and extremal set theory are in the combinatorics catalogue M03), graph spectra (Perron-Frobenius, interlacing, Hoffman, Hong, Wilf, Cheeger; graph Laplacian and signal processing are in the graph-signal transforms catalogue), random graphs (Erdos-Renyi thresholds, giant component, connectivity, clique and chromatic number, random regular graphs), directed graphs and tournaments (Landau, Redei, Camion, Menger for digraphs, Gallai-Roy, Caccetta-Haggkvist), perfect graphs and graph classes (Berge, Lovasz, chordal, interval, comparability, cographs, split, threshold, line graphs, Beineke), algorithms stated with exact complexities (BFS/DFS, shortest paths, spanning trees, flows, matching, connectivity, planarity, isomorphism, minors, hardness classes; the optimisation viewpoint is in the discrete optimisation catalogue M15), and a final fallback part (approximation algorithms, heuristics, SDP and LP relaxations, spectral partitioning, sampling and MCMC, parameterised algorithms and treewidth dynamic programming, sketching, certification). Statements marked checked, verified or computed were machine-verified in pure Python (exhaustive enumeration of all graphs with up to 8 vertices and counts to 9, exact Fractions, exact integer characteristic polynomials, Jacobi eigenvalues, brute force); the remaining statements are standard theorems stated with their conditions.

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 0 | `a7c7d30d` | `Rule` | `Simple Graph` | `G = (V, E) with V a finite set of vertices and E a set of 2-element subsets of V (edges); n = \|V\| is the order, m = \|E\| the size; no loops and no parallel edges; 0 <= m <= C(n,2)` |
| 1 | `ddae210a` | `Rule` | `Multigraph` | `G = (V, E, ends) allowing parallel edges (multiplicity function) and, for a pseudograph, loops; a loop adds 2 to the degree of its vertex` |
| 2 | `87fd622f` | `Rule` | `Directed Graph` | `D = (V, A) with A a set of ordered pairs (u, v) of distinct vertices (arcs); out-degree d+(v) = \|{w: (v,w) in A}\|, in-degree d-(v); sum_v d+(v) = sum_v d-(v) = \|A\|` |
| 3 | `f43e2aa7` | `Rule` | `Oriented Graph` | `a digraph with no pair of opposite arcs, equivalently an orientation of a simple graph; a tournament is an orientation of K_n` |
| 4 | `4b3c30bb` | `Rule` | `Hypergraph` | `H = (V, E) with E a set of non-empty subsets of V; k-uniform if every edge has k vertices; graphs are the 2-uniform case` |
| 5 | `aca44486` | `Rule` | `Weighted Graph: a graph with a weight function w: E` | `R (or R+); weighted degree d_w(v) = sum of w(e) over edges at v; the weighted adjacency matrix has entries w(uv)` |
| 6 | `82d91217` | `Rule` | `Subgraph` | `H = (V', E') with V' subset of V and E' subset of E restricted to V'; spanning if V' = V; induced (G[S]) if E' is all edges of G inside S` |
| 7 | `8b1176eb` | `Rule` | `Isomorphism: a bijection f: V(G)` | `V(H) with uv in E(G) iff f(u)f(v) in E(H); Aut(G) is the group of automorphisms; the number of labelled copies of G on n labelled vertices is n!/\|Aut(G)\|` |
| 8 | `3a40fc3d` | `Rule` | `Complement` | `the complement of G has the same vertices and exactly the non-edges of G; m(G) + m(complement) = C(n,2); degrees satisfy d_c(v) = n - 1 - d(v)` |
| 9 | `e42c16fb` | `Rule` | `Degree And Neighbourhood` | `N(v) is the set of neighbours, d(v) = \|N(v)\|, N[v] = N(v) union {v}; delta(G) minimum degree, Delta(G) maximum degree, average degree 2m/n` |
| 10 | `2941f25e` | `Rule` | `Handshake Lemma` | `sum_(v in V) d(v) = 2m; hence the number of odd-degree vertices is even; delta <= 2m/n <= Delta` |
| 11 | `2686ebe5` | `Rule` | `Regular Graph` | `a graph with delta = Delta = k; then nk = 2m so nk is even; the number of k-regular labelled graphs is given in the enumeration part` |
| 12 | `b40f29fb` | `Rule` | `Walk Trail Path` | `a walk is a sequence v0 e1 v1 ... ek vk of incident vertices and edges; a trail has distinct edges; a path has distinct vertices (length = number of edges)` |
| 13 | `f71bd0d5` | `Rule` | `Cycle And Circuit` | `a cycle C_k (k >= 3) is a closed path with k distinct vertices; a circuit is a closed trail; the circumference c(G) is the length of a longest cycle and the girth g(G) of a shortest` |
| 14 | `d3d96082` | `Rule` | `Distance` | `d(u,v) = length of a shortest u-v path (infinity if none); eccentricity ecc(v) = max_u d(v,u); radius = min ecc, diameter = max ecc; rad <= diam <= 2*rad` |
| 15 | `95c70a4d` | `Rule` | `Centre And Periphery` | `centre = vertices of minimum eccentricity, periphery = vertices of maximum eccentricity; a tree has centre of 1 or 2 adjacent vertices (Jordan)` |
| 16 | `8e340abb` | `Rule` | `Wiener Index` | `W(G) = sum over unordered pairs of d(u,v); W(P_n) = C(n+1,3), W(K_n) = C(n,2), W(C_n) = n**3/8 for even n and n(n**2-1)/8 for odd n` |
| 17 | `493bdfbf` | `Rule` | `Connected Component` | `maximal connected subgraph; c(G) denotes the number of components; a graph is connected iff c(G) = 1; a connected graph has m >= n - 1` |
| 18 | `359789bf` | `Rule` | `Cut Vertex And Bridge` | `a cut vertex is a vertex whose removal increases c(G); a bridge is an edge whose removal increases c(G); an edge is a bridge iff it lies on no cycle` |
| 19 | `bd074002` | `Rule` | `Block` | `a maximal connected subgraph without a cut vertex (a maximal 2-connected subgraph, a bridge or an isolated vertex); the block-cut tree of a connected graph is a tree` |
| 20 | `0ae36d55` | `Rule` | `Clique And Independent Set` | `a clique is a set of pairwise adjacent vertices, an independent set a set of pairwise non-adjacent ones; omega(G) clique number, alpha(G) independence number, omega(G) = alpha(complement of G)` |
| 21 | `08a77cf3` | `Rule` | `Vertex Cover And Gallai Identity` | `tau(G) = minimum size of a vertex cover (set meeting every edge); a set is a cover iff its complement is independent so alpha(G) + tau(G) = n` |
| 22 | `84cd45db` | `Rule` | `Edge Cover And Matching Gallai Identity` | `rho(G) minimum edge cover, nu(G) maximum matching; for a graph without isolated vertices nu(G) + rho(G) = n` |
| 23 | `977f72e0` | `Rule` | `Clique Cover Number` | `theta(G) = minimum number of cliques covering V = chi(complement of G); alpha(G) <= theta(G)` |
| 24 | `dc00b871` | `Rule` | `Dominating Set` | `gamma(G) = minimum size of a set D with N[D] = V; gamma(G) >= n/(Delta+1); for no isolated vertex gamma(G) <= n/2 (Ore)` |
| 25 | `f0dba9bc` | `Rule` | `Chromatic Number` | `chi(G) = minimum number of colours in a proper vertex colouring; omega(G) <= chi(G) <= Delta(G) + 1; chi(G) >= n/alpha(G)` |
| 26 | `ed878a07` | `Rule` | `Chromatic Index` | `chi'(G) = minimum number of colours in a proper edge colouring; Delta(G) <= chi'(G) <= Delta(G) + 1 (Vizing); chi'(G) = chi(L(G))` |
| 27 | `32055cd5` | `Rule` | `Line Graph` | `L(G) has a vertex for every edge of G, two adjacent when the edges share an endpoint; n(L) = m, m(L) = sum_v C(d(v),2)` |
| 28 | `7133f744` | `Rule` | `Cartesian Product` | `G box H has vertex set V(G) x V(H), (g,h) ~ (g',h') iff g = g' and h ~ h' or h = h' and g ~ g'; m = n(G) m(H) + n(H) m(G); chi(G box H) = max(chi(G), chi(H))` |
| 29 | `4278a95b` | `Rule` | `Tensor Product` | `G x H has (g,h) ~ (g',h') iff g ~ g' and h ~ h'; m = 2 m(G) m(H); connected iff both connected and at least one non-bipartite` |
| 30 | `c6673839` | `Rule` | `Strong Product` | `G boxtimes H has (g,h) ~ (g',h') iff the pairs are equal or adjacent in each coordinate and not both equal; m = n(G) m(H) + n(H) m(G) + 2 m(G) m(H)` |
| 31 | `352194c4` | `Rule` | `Lexicographic Product` | `G[H] has (g,h) ~ (g',h') iff g ~ g' or g = g' and h ~ h'; n = n(G) n(H), m = n(H)**2 m(G) + n(G) m(H); alpha(G[H]) = alpha(G) alpha(H)` |
| 32 | `30025399` | `Rule` | `Join` | `G + H is the disjoint union plus all edges between V(G) and V(H); n = n(G) + n(H), m = m(G) + m(H) + n(G) n(H); chi(G + H) = chi(G) + chi(H)` |
| 33 | `285ee9f0` | `Rule` | `Disjoint Union` | `n and m add; c adds; chi = max; chromatic polynomial multiplies` |
| 34 | `3672eae3` | `Rule` | `Edge Deletion Contraction Subdivision` | `G - e deletes e; G/e merges its endpoints and removes loops (keeping parallel edges in the multigraph version); subdividing e inserts a vertex of degree 2 on it` |
| 35 | `d12ae54e` | `Rule` | `Minor` | `H is a minor of G if H is obtained from a subgraph of G by contracting edges; a topological minor is a subgraph that is a subdivision of H; every topological minor is a minor` |
| 36 | `064ae6e2` | `Rule` | `Cyclomatic Number` | `m - n + c(G) is the dimension of the cycle space over GF(2) and the number of independent cycles; the cut space has dimension n - c(G)` |
| 37 | `8e7387d6` | `Rule` | `Oriented Incidence Matrix Rank` | `rank over R of the oriented vertex-edge incidence matrix is n - c(G); it is totally unimodular; over GF(2) the rank is n - c(G) as well` |
| 38 | `0f9ea479` | `Rule` | `Walk Counting` | `the (u,v) entry of A**k counts walks of length k; trace(A**2) = 2m, trace(A**3) = 6 t(G) with t the number of triangles; the number of closed walks of length k is trace(A**k)` |
| 39 | `c8620321` | `Rule` | `Bipartite Graph` | `a graph whose vertices split into two independent sets; equivalent to chi <= 2 and to having no odd cycle (Konig); a bipartite graph on n vertices has at most floor(n**2/4) edges` |
| 40 | `ec22ae88` | `Rule` | `Complete Graph And Complete Bipartite Graph` | `K_n has C(n,2) edges, K_{a,b} has a*b edges; K_n is the unique graph on n vertices with m = C(n,2)` |
| 41 | `357702b9` | `Rule` | `Cycle Path Star Wheel` | `C_n has n edges, P_n has n-1, the star K_{1,n} has n, the wheel W_n = C_n + K_1 has 2n edges` |
| 42 | `bbb61eb4` | `Rule` | `Hypercube` | `Q_d has 2**d vertices, d*2**(d-1) edges, is d-regular bipartite with diameter d and girth 4 (d >= 2); Q_d = K_2 box ... box K_2` |
| 43 | `9524f6b1` | `Rule` | `Graph Powers` | `the k-th power G**k joins vertices at distance at most k; G**1 = G and for a connected graph diam(G**k) = ceil(diam(G)/k)` |
| 44 | `4677bf30` | `Rule` | `Cube Of Connected Graph` | `the cube G**3 of every connected graph with at least 3 vertices is Hamiltonian (Sekanina, Karaganis); the square of a 2-connected graph is Hamiltonian (Fleischner)` |
| 45 | `34ec7ec4` | `Rule` | `Degree Sequence` | `the non-increasing list of degrees; a sequence is graphical iff it is the degree sequence of a simple graph (Erdos-Gallai and Havel-Hakimi below)` |
| 46 | `6b76f830` | `Rule` | `Isolated Vertex Leaf` | `an isolated vertex has degree 0, a leaf (pendant vertex) degree 1; every tree with at least 2 vertices has at least 2 leaves` |


### Part P02 — ENUMERATION OF GRAPHS, TREES AND DIGRAPHS  (leaves 47..121)


#### P02.C01 Labelled Counting Formulas  (leaves 47..59, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 47 | `5afb790b` | `Rule` | `Labelled Graphs` | `the number of graphs on the vertex set [n] is 2**C(n,2); with exactly m edges it is C(C(n,2), m)` |
| 48 | `60a10da8` | `Rule` | `Connected Labelled Graphs Recurrence: c_n = 2**C(n,2) - sum_(k=1..n-1) C(n-1,k-1) * c_k * 2**C(n-k,2)` | `1, 1, 4, 38, 728, 26704, 1866256, 251548592, 66296291072, 34496488594816 for n = 1..10 (A001187, machine-checked)` |
| 49 | `582496a9` | `Rule` | `Exponential Formula For Connected Graphs` | `sum_(n>=0) 2**C(n,2) x**n/n! = exp(sum_(n>=1) c_n x**n/n!) (divergent formal series identity)` |
| 50 | `65823307` | `Rule` | `Probability Of Connectivity Of A Uniform Labelled Graph` | `P(G is connected) = 1 - n*2**(1-n) + o(n*2**(-n)); almost all labelled graphs are connected with diameter 2` |
| 51 | `f5d79ac3` | `Rule` | `Labelled Graphs Without Isolated Vertices: a(n) = sum_(k=0..n) (-1)**(n-k) C(n,k) 2**C(k,2)` | `1, 0, 1, 4, 41, 768, 27449, 1887284, 252522481 for n = 0..8 (A006129, machine-checked)` |
| 52 | `d4801bef` | `Rule` | `Labelled Digraphs And Tournaments` | `the number of digraphs on [n] is 2**(n(n-1)), of oriented graphs 3**C(n,2), of labelled tournaments 2**C(n,2)` |
| 53 | `7ffb53d7` | `Rule` | `Labelled Acyclic Digraphs Recurrence: a_n = sum_(k=1..n) (-1)**(k+1) C(n,k) 2**(k(n-k)) a_(n-k)` | `1, 1, 3, 25, 543, 29281, 3781503, 1138779265 for n = 0..7 (Robinson-Stanley, A003024, checked by brute force n <= 4)` |
| 54 | `97adf9d4` | `Rule` | `Labelled Trees Cayley` | `the number of labelled trees on n vertices is n**(n-2); rooted labelled trees n**(n-1); equivalently tau(K_n) = n**(n-2) (checked via determinants n <= 8)` |
| 55 | `382fa748` | `Rule` | `Labelled Forests` | `rooted labelled forests on [n] number (n+1)**(n-1); the number of labelled forests (unrooted) is 1, 2, 7, 38, 291, 2932 for n = 1..6 (A001858, brute force); forests with k trees whose roots are k given vertices number k*n**(n-k-1) (checked n <= 5)` |
| 56 | `bbfdd920` | `Rule` | `Labelled Two-Regular Graphs` | `EGF exp(-x/2 - x**2/4)/sqrt(1-x); counts 1, 3, 12, 70, 465, 3507, 30016 for n = 3..9 (disjoint unions of cycles, A001205; machine-checked)` |
| 57 | `e7a67f97` | `Rule` | `Labelled Regular Graphs` | `labelled cubic graphs on 4, 6, 8 vertices number 1, 70, 19355; labelled 4-regular graphs on 5, 6, 7 vertices number 1, 15, 465 (backtracking enumeration)` |
| 58 | `13104fbd` | `Rule` | `Labelled Bipartite Count Remark` | `the number of labelled graphs with a fixed bipartition (A,B) is 2**(\|A\|*\|B\|); two-colourings of n labelled vertices give sum_k C(n,k) 2**(k(n-k)) bicoloured graphs` |
| 59 | `81787717` | `Rule` | `Hamilton Cycle Count Of Complete Graphs` | `K_n has (n-1)!/2 Hamilton cycles (n >= 3) and K_{n,n} has n!(n-1)!/2 (n >= 2) (checked n <= 7 and n <= 6)` |


#### P02.C02 Unlabelled Counting Via Polya And Burnside  (leaves 60..74, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 60 | `ffe4b3be` | `Rule` | `Burnside Count Of Unlabelled Graphs` | `g_n = (1/n!) sum over sigma in S_n of 2**(number of orbits of sigma on the C(n,2) pairs)` |
| 61 | `c82da84c` | `Rule` | `Redfield-Polya Cycle Type Formula` | `for sigma with c_k cycles of length k the number of pair orbits is sum_k floor(k/2)*c_k + sum_k k*C(c_k,2) + sum_(j<k) gcd(j,k)*c_j*c_k; g_n = sum over partitions of n of 2**(orbits)/z_lambda with z_lambda = prod k**c_k * c_k! (checked n = 1..12)` |
| 62 | `8a1b2595` | `Rule` | `Unlabelled Graph Counts n = 10 To 12` | `12005168, 1018997864, 165091172592 (A000088, reproduced by the cycle-type formula)` |
| 63 | `7e0d6f15` | `Rule` | `Polya-Read Asymptotics` | `g_n ~ 2**C(n,2)/n! (almost all graphs are asymmetric); ratio g_n/(2**C(n,2)/n!) = 3.43, 2.51, 1.85 for n = 6, 7, 8 decreasing to 1` |
| 64 | `3b4713da` | `Rule` | `Euler Transform Relation` | `with c_k connected unlabelled graphs, sum_n g_n x**n = prod_(k>=1) (1 - x**k)**(-c_k); verified for n <= 8 from enumerated data` |
| 65 | `196cd7b2` | `Rule` | `Unlabelled Digraph Counts` | `1, 3, 16, 218, 9608, 1540944, 882033440 for n = 1..7 (A000273; n <= 5 reproduced by Burnside over S_n acting on ordered pairs)` |
| 66 | `2b3b3ce2` | `Rule` | `Unlabelled Tournament Counts: T_n = sum over partitions of n into odd parts of 2**(pair orbits)/z_lambda` | `1, 1, 2, 4, 12, 56, 456, 6880, 191536 for n = 1..9 (A000568; machine-checked)` |
| 67 | `5e52ed72` | `Rule` | `Unlabelled Tournament Score Sequences` | `the number of distinct score sequences of tournaments on n vertices is 1, 2, 4, 9, 22 for n = 2..6 (A000571, brute force)` |
| 68 | `7aa826e9` | `Rule` | `Number Of Degree Sequences` | `the number of distinct degree sequences of graphs on n vertices is 1, 2, 4, 11, 31, 102, 342, 1213 for n = 1..8 (A004251, enumeration; sequences are the Erdos-Gallai sequences)` |
| 69 | `2494f941` | `Rule` | `Unlabelled Rooted Trees: r_(n+1) = (1/n) sum_(k=1..n) (sum_(d \| k) d*r_d) * r_(n-k+1) with r_1 = 1` | `1, 1, 2, 4, 9, 20, 48, 115, 286, 719, 1842, 4766, 12486 (A000081, checked)` |
| 70 | `41195b7e` | `Rule` | `Otter Unrooted Tree Formula: t_n = r_n - sum_(i=1..floor((n-1)/2)) r_i*r_(n-i) - [n even]*C(r_(n/2), 2)` | `1, 1, 1, 2, 3, 6, 11, 23, 47, 106, 235, 551, 1301 for n = 1..13 (A000055, checked)` |
| 71 | `86d9cd09` | `Rule` | `Otter Asymptotics` | `r_n ~ c*alpha**n*n**(-3/2) with c = 0.43992 and alpha = 2.955765285652; t_n ~ 0.53495*alpha**n*n**(-5/2) (numerically confirmed for n = 40, 55)` |
| 72 | `c392e080` | `Rule` | `Graphs With Few Edges` | `the number of graphs with m edges and no isolated vertices is 1, 1, 2, 5, 11, 26, 68, 177, 497, 1476, 4613 for m = 0..10 (A000664; m <= 4 checked)` |
| 73 | `c590f657` | `Rule` | `Connected Cubic Graphs` | `the number of connected cubic graphs on 2k vertices is 1, 2, 5, 19, 85, 509, 4060, 41301 for 2k = 4, 6, ..., 18 (A002851; 4, 6, 8 vertices checked)` |
| 74 | `24aae10d` | `Rule` | `Planar Triangulations` | `the number of maximal planar graphs (3n-6 edges) with n vertices is 1, 1, 1, 2, 5, 14, 50, 233, 1249 for n = 3..11 (A000109; n <= 8 checked by planarity test)` |


#### P02.C03 Counts By Class  (leaves 75..106, 32 leaves)

| ord | key | kind | expression | counts for n = 1, 2, 3, ... (n = 9 added where computed; machine-enumerated) |
|---:|:---|:---|:---|:---|
| | | | **Counts of unlabelled graphs by class, n = 1 upwards** | |
| 75 | `dc835305` | `Row` | `all graphs (A000088)` | `1, 2, 4, 11, 34, 156, 1044, 12346, 274668` |
| 76 | `5306c0c4` | `Row` | `connected graphs (A001349)` | `1, 1, 2, 6, 21, 112, 853, 11117, 261080` |
| 77 | `5af697b2` | `Row` | `disconnected graphs (A000719)` | `0, 1, 2, 5, 13, 44, 191, 1229, 13588` |
| 78 | `3257346a` | `Row` | `trees (A000055)` | `1, 1, 1, 2, 3, 6, 11, 23, 47` |
| 79 | `b0cd3be9` | `Row` | `forests` | `1, 2, 3, 6, 10, 20, 37, 76, 153` |
| 80 | `81841999` | `Row` | `bipartite graphs (A033995)` | `1, 2, 3, 7, 13, 35, 88, 303, 1119` |
| 81 | `c82c5041` | `Row` | `connected bipartite graphs (A005142)` | `1, 1, 1, 3, 5, 17, 44, 182, 730` |
| 82 | `0ae75aeb` | `Row` | `graphs with all degrees even (A002854 shifted by one index)` | `1, 1, 2, 3, 7, 16, 54, 243, 2038` |
| 83 | `2e03938a` | `Row` | `regular graphs (all degrees equal, including the empty and complete graph)` | `1, 2, 2, 4, 3, 8, 6, 22, 26` |
| 84 | `f9f8013c` | `Row` | `self-complementary graphs (A000171)` | `1, 0, 0, 1, 2, 0, 0, 10` |
| 85 | `64b1caef` | `Row` | `triangle-free graphs (A006785)` | `1, 2, 3, 7, 14, 38, 107, 410, 1897` |
| 86 | `1f89d825` | `Row` | `chordal graphs` | `1, 2, 4, 10, 27, 94, 393, 2119, 14524` |
| 87 | `e714afac` | `Row` | `planar graphs (A005470)` | `1, 2, 4, 11, 33, 142, 822, 6966, 79853` |
| 88 | `3cec4753` | `Row` | `connected planar graphs (A003094)` | `1, 1, 2, 6, 20, 99, 646, 5974, 71885` |
| 89 | `695223ca` | `Row` | `non-planar graphs` | `0, 0, 0, 0, 1, 14, 222, 5380` |
| 90 | `855559bf` | `Row` | `graphs with a Hamilton cycle` | `0, 0, 1, 3, 8, 48, 383, 6196` |
| 91 | `6eb58e57` | `Row` | `graphs with a perfect matching` | `0, 1, 0, 6, 0, 101, 0, 10413` |
| 92 | `49560eb0` | `Row` | `perfect graphs (A052431)` | `1, 2, 4, 11, 33, 148, 906, 8887` |
| 93 | `8c04badc` | `Row` | `biconnected graphs (A002218, K2 counted as a block)` | `0, 1, 1, 3, 10, 56, 468, 7123` |
| 94 | `32fb43a5` | `Row` | `3-connected graphs (n >= 4)` | `0, 0, 0, 1, 3, 17, 136, 2388` |
| 95 | `d242c488` | `Row` | `graphs with a Hamilton path` | `1, 1, 2, 5, 18, 91, 734, 10030` |
| 96 | `d45f8020` | `Row` | `graphs without isolated vertices` | `0, 1, 2, 7, 23, 122, 888, 11302` |
| 97 | `69b8e376` | `Row` | `cographs (no induced P4)` | `1, 2, 4, 10, 24, 66, 180, 522` |
| 98 | `a0534188` | `Row` | `threshold (no induced 2K2, C4, P4)` | `1, 2, 4, 8, 16, 32, 64, 128` |
| 99 | `ec92ab67` | `Row` | `split (no induced 2K2, C4, C5)` | `1, 2, 4, 9, 21, 56, 164, 557` |
| 100 | `4722df13` | `Row` | `claw-free` | `1, 2, 4, 10, 26, 85, 302, 1285` |
| 101 | `298eedc8` | `Row` | `outerplanar graphs (G plus an apex vertex is planar)` | `1, 2, 4, 10, 25, 80, 277, 1150` |
| 102 | `3af05af0` | `Row` | `graphs of treewidth at most 2 (K4-minor-free)` | `1, 2, 4, 10, 27, 92, 360, 1715` |
| 103 | `d96c1c7d` | `Row` | `connected graphs of diameter at most 2` | `1, 1, 2, 5, 15, 60, 374, 4155` |
| 104 | `79778247` | `Row` | `graphs of girth at least 5 or acyclic` | `1, 2, 3, 6, 11, 23, 48, 114` |
| 105 | `1f00e6a4` | `Row` | `bridgeless graphs (no bridge; isolated vertices allowed)` | `1, 1, 3, 8, 24, 104, 693, 8632` |
| 106 | `3b1d38b4` | `Row` | `graphs containing K4 as a subgraph` | `0, 0, 0, 1, 5, 36, 359, 5915` |


#### P02.C04 Counts By Number Of Edges  (leaves 107..121, 15 leaves)

| ord | key | kind | expression | numbers with m = 0, 1, ..., C(n,2) edges (symmetric under m <-> C(n,2)-m; machine-enumerated) |
|---:|:---|:---|:---|:---|
| | | | **Graphs by number of edges** | |
| 107 | `8eb2fdfd` | `Row` | `n = 2 (total 2)` | `1, 1` |
| 108 | `c56a8208` | `Row` | `n = 3 (total 4)` | `1, 1, 1, 1` |
| 109 | `c50d0c03` | `Row` | `n = 4 (total 11)` | `1, 1, 2, 3, 2, 1, 1` |
| 110 | `c7f8bb5d` | `Row` | `n = 5 (total 34)` | `1, 1, 2, 4, 6, 6, 6, 4, 2, 1, 1` |
| 111 | `83c0b763` | `Row` | `n = 6 (total 156)` | `1, 1, 2, 5, 9, 15, 21, 24, 24, 21, 15, 9, 5, 2, 1, 1` |
| 112 | `e7fbf4d1` | `Row` | `n = 7 (total 1044)` | `1, 1, 2, 5, 10, 21, 41, 65, 97, 131, 148, 148, 131, 97, 65, 41, 21, 10, 5, 2, 1, 1` |
| 113 | `fc6cf3ff` | `Row` | `n = 8 (total 12346)` | `1, 1, 2, 5, 11, 24, 56, 115, 221, 402, 663, 980, 1312, 1557, 1646, 1557, 1312, 980, 663, 402, 221, 115, 56, 24, 11, 5, 2, 1, 1` |
| | | | **Connected graphs by number of edges** | |
| 114 | `0b91c6c1` | `Row` | `connected, n = 2` | `1   (m = 1 .. 1)` |
| 115 | `0a91c52e` | `Row` | `connected, n = 3` | `1, 1   (m = 2 .. 3)` |
| 116 | `0d91c9e7` | `Row` | `connected, n = 4` | `2, 2, 1, 1   (m = 3 .. 6)` |
| 117 | `0c91c854` | `Row` | `connected, n = 5` | `3, 5, 5, 4, 2, 1, 1   (m = 4 .. 10)` |
| 118 | `0f91cd0d` | `Row` | `connected, n = 6` | `6, 13, 19, 22, 20, 14, 9, 5, 2, 1, 1   (m = 5 .. 15)` |
| 119 | `0e91cb7a` | `Row` | `connected, n = 7` | `11, 33, 67, 107, 132, 138, 126, 95, 64, 40, 21, 10, 5, 2, 1, 1   (m = 6 .. 21)` |
| 120 | `0191b703` | `Row` | `connected, n = 8` | `23, 89, 236, 486, 814, 1169, 1454, 1579, 1515, 1290, 970, 658, 400, 220, 114, 56, 24, 11, 5, 2, 1, 1   (m = 7 .. 28)` |
| | | | **Degree sequences realised (graphical sequences)** | |
| 121 | `d70acf65` | `Row` | `number of distinct degree sequences n = 1..8 (A004251)` | `1, 2, 4, 11, 31, 102, 342, 1213` |


### Part P03 — NAMED GRAPHS AND PARAMETRIC FAMILIES  (leaves 122..257)


#### P03.C01 Closed Forms For Standard Families  (leaves 122..155, 34 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 122 | `28b85aef` | `Rule` | `Complete Graph Invariants` | `K_n has C(n,2) edges, diameter 1, kappa = lambda = n-1, chi = n, alpha = 1, \|Aut\| = n!, tau = n**(n-2), chi' = n-1 for even n and n for odd n, P(K_n,x) = x(x-1)...(x-n+1), adjacency spectrum (n-1)**1, (-1)**(n-1), (n-1)!/2 Hamilton cycles` |
| 123 | `caa65a9f` | `Rule` | `Complete Bipartite Invariants` | `K_{a,b} has ab edges, diameter 2 (a,b >= 2), kappa = lambda = min(a,b), chi = 2, alpha = max(a,b), chi' = max(a,b), \|Aut\| = a!b! (doubled if a = b), tau = a**(b-1)*b**(a-1), spectrum +-sqrt(ab) and 0 with multiplicity a+b-2 (machine-checked)` |
| 124 | `0424c0a5` | `Rule` | `Chromatic Polynomial Of Complete Bipartite Graph` | `P(K_{a,b},x) = sum_(k=0..a) S(a,k)*x(x-1)...(x-k+1)*(x-k)**b with S the Stirling numbers of the second kind (checked a, b <= 4)` |
| 125 | `bdb50477` | `Rule` | `Complete Multipartite Invariants` | `K_{n_1,...,n_k} with n = sum n_i has chi = k, tau = n**(k-2)*prod_i (n-n_i)**(n_i-1) and exactly one positive adjacency eigenvalue (checked); K_{2,2,2} is the octahedron` |
| 126 | `d0ffe5b0` | `Rule` | `Octahedron Chromatic Polynomial` | `P(K_{2,2,2},x) = x(x-1)(x-2)(x**3-9x**2+29x-32) (checked)` |
| 127 | `4532c740` | `Rule` | `Cycle Invariants` | `C_n has n edges, diameter floor(n/2), girth n, \|Aut\| = 2n, tau = n, chi = 2 (even n) or 3 (odd n), chi' = 2 (even) or 3 (odd), P(C_n,x) = (x-1)**n + (-1)**n*(x-1), spectrum 2cos(2*pi*k/n) k = 0..n-1 (checked)` |
| 128 | `c837f52b` | `Rule` | `Path Invariants` | `P_n has n-1 edges, diameter n-1, \|Aut\| = 2, P(P_n,x) = x(x-1)**(n-1) (same for every tree on n vertices), spectrum 2cos(pi*k/(n+1)) k = 1..n (checked)` |
| 129 | `1260a1ff` | `Rule` | `Tree Chromatic Polynomial` | `every tree on n vertices has P(T,x) = x(x-1)**(n-1); conversely a connected graph with this polynomial is a tree (chromatic polynomial determines tree-ness)` |
| 130 | `5036fd40` | `Rule` | `Star Invariants` | `K_{1,n} has n edges, diameter 2, chi = 2, chi' = n, \|Aut\| = n!, tau = 1` |
| 131 | `d5b252b5` | `Rule` | `Wheel Invariants` | `W_n = C_n + K_1 (n rim vertices) has 2n edges, diameter 2 (n >= 4), kappa = 3, chi = 3 for even n and 4 for odd n, \|Aut\| = 2n (n >= 4), tau(W_n) = L_(2n) - 2 with L the Lucas numbers, P(W_n,x) = x((x-2)**n + (-1)**n*(x-2)) (all checked)` |
| 132 | `b1041bfe` | `Rule` | `Ladder Graph Invariants` | `P_n box K_2 has 3n-2 edges, P(x) = x(x-1)(x**2-3x+3)**(n-1), tau = 1, 4, 15, 56, 209, 780, 2911, 10864 for n = 1..8 with t_n = 4*t_(n-1) - t_(n-2) (checked)` |
| 133 | `c9e56fcf` | `Rule` | `Prism Graph Invariants` | `C_n box K_2 is 3-regular on 2n vertices, planar, Hamiltonian, tau = (n/2)((2+sqrt3)**n + (2-sqrt3)**n - 2), \|Aut\| = 4n for n != 4 (the 4-prism is the cube Q3 with 48) (checked n = 3, 5, 6, 7)` |
| 134 | `79ef4014` | `Rule` | `Moebius Ladder Invariants` | `M_(2n) = circulant(2n; 1, n) is cubic, bipartite iff n is odd (M_6 = K_{3,3}), non-planar for n >= 3, M_8 is the Wagner graph, tau = (n/2)((2+sqrt3)**n + (2-sqrt3)**n + 2) (checked n = 3..8)` |
| 135 | `ac7f2b6d` | `Rule` | `Hypercube Invariants` | `Q_d has d*2**(d-1) edges, diameter d, kappa = lambda = d, girth 4 (d >= 2), \|Aut\| = 2**d*d!, spectrum d-2k with multiplicity C(d,k), tau(Q_d) = 2**(2**d-d-1)*prod_(k=1..d) k**C(d,k), Hamiltonian for d >= 2, planar iff d <= 3, chi = 2 (all checked d <= 4)` |
| 136 | `d0c8c496` | `Rule` | `Hypercube Cycle Counts` | `Q3 has 6 cycles of length 4, 16 of length 6 and 6 of length 8 (the Hamilton cycles); Q4 = C4 box C4 has 16 vertices and 32 edges` |
| 137 | `53d1d0c6` | `Rule` | `Grid Graph Invariants` | `P_m box P_n has m(n-1)+n(m-1) edges, diameter m+n-2, planar, bipartite, treewidth min(m,n), Hamiltonian path always and Hamilton cycle iff mn is even and m,n >= 2` |
| 138 | `cc65d0bf` | `Rule` | `Torus Graph Invariants` | `C_m box C_n is 4-regular (m,n >= 3) with mn vertices, 2mn edges, diameter floor(m/2)+floor(n/2), and bipartite iff m and n are even; C_4 box C_4 is isomorphic to Q4` |
| 139 | `31d82c87` | `Rule` | `Cocktail Party Graph` | `K_{n x 2} = complement of a perfect matching on 2n vertices is K_{2,...,2}, (2n-2)-regular, spectrum 2n-2, 0**n, (-2)**(n-1), chi = n, K_{3 x 2} is the octahedron` |
| 140 | `e4ceba65` | `Rule` | `Turan Graph` | `T_r(n) is the complete r-partite graph with parts of sizes floor(n/r) or ceil(n/r); e(T_r(n)) = (r-1)*n**2/(2r) - s(r-s)/(2r) with s = n mod r; the unique extremal K_{r+1}-free graph (checked n < 30, r < 8)` |
| 141 | `79109ce5` | `Rule` | `Friendship Graph Windmill` | `F_k = k triangles sharing one vertex has 2k+1 vertices, 3k edges, tau = 3**k, P(F_k,x) = x((x-1)(x-2))**k (checked k <= 5)` |
| 142 | `cd5f7459` | `Rule` | `Friendship Theorem` | `a finite graph in which every two distinct vertices have exactly one common neighbour is a windmill F_k (Erdos-Renyi-Sos); the graphs on n <= 8 vertices with this property are F_1, F_2, F_3 only (exhaustive check)` |
| 143 | `d392df1a` | `Rule` | `Mycielski Construction` | `M(G) has 2n+1 vertices and 3m+n edges, omega(M(G)) = omega(G), chi(M(G)) = chi(G)+1 so repeated Mycielskians give triangle-free graphs of arbitrary chromatic number; M(K_2) = C5, M(C5) = Groetzsch graph (checked)` |
| 144 | `f759896c` | `Rule` | `Kneser Graph Invariants` | `K(n,k) (n >= 2k) has C(n,k) vertices, is C(n-k,k)-regular, alpha = C(n-1,k-1) (Erdos-Ko-Rado), chi = n-2k+2 (Lovasz 1978), eigenvalues (-1)**i*C(n-k-i,k-i) with multiplicity C(n,i)-C(n,i-1) (i = 0..k), \|Aut\| = n! for n > 2k (all checked small n)` |
| 145 | `23406306` | `Rule` | `Odd Graph` | `O_k = K(2k-1,k-1) is k-regular with C(2k-1,k-1) vertices and diameter k-1; O_3 is the Petersen graph, O_4 = K(7,3) has 35 vertices, degree 4 and girth 6 (checked); O_k has girth 6 for k >= 4; every Kneser graph K(n,k) with n >= 2k+1 other than the Petersen graph is Hamiltonian (Merino-Mutze-Namrata 2023)` |
| 146 | `c926e265` | `Rule` | `Johnson Graph Invariants` | `J(n,k) has C(n,k) vertices, regular of degree k(n-k), distance-regular of diameter min(k,n-k), eigenvalues (k-i)(n-k-i)-i with multiplicity C(n,i)-C(n,i-1), \|Aut\| = n! for n != 2k and 2*n! for n = 2k (all checked); J(n,2) is the triangular graph T(n) = L(K_n)` |
| 147 | `7a6905d0` | `Rule` | `Triangular Graph` | `T(n) = L(K_n) = J(n,2) is strongly regular srg(C(n,2), 2(n-2), n-2, 4) for n >= 4; its complement is the Kneser graph K(n,2); T(5) is the complement of the Petersen graph` |
| 148 | `e8d8c22c` | `Rule` | `Rook Graph` | `K_m box K_n; for m = n it is srg(n**2, 2(n-1), n-2, 2) (Latin square graph L_2(n)); K_3 box K_3 is the Paley graph on 9 vertices; K_4 box K_4 and the Shrikhande graph are the two srg(16,6,2,2)` |
| 149 | `790233f8` | `Rule` | `Paley Graph` | `for a prime power q = 1 mod 4 the graph on GF(q) with x ~ y iff x-y is a non-zero square is srg(q, (q-1)/2, (q-5)/4, (q-1)/4), self-complementary, with eigenvalues (q-1)/2 and (-1+-sqrt q)/2 each (q-1)/2 times (checked q = 5, 13, 17); omega = alpha = 3 for q = 13, 17 (computed), theta = sqrt q` |
| 150 | `8437b360` | `Rule` | `Paley Graph Automorphisms: for q = p**r the automorphism group of the Paley graph on GF(q) has order q(q-1)r/2 (maps x` | `a**2 x**sigma + b with sigma a field automorphism); computed 78 for q = 13, 136 for q = 17 and 72 for q = 9` |
| 151 | `1d5ff29e` | `Rule` | `Generalised Petersen Graph` | `GP(n,k) has 2n vertices (outer cycle u_i, inner u_i'-u_(i+k)', spokes u_i-u_i'); GP(5,2) is the Petersen graph, GP(n,1) the prism, GP(4,1) the cube, GP(8,3) Moebius-Kantor, GP(10,2) dodecahedron, GP(10,3) Desargues, GP(12,5) Nauru; vertex-transitive iff k**2 = +-1 mod n or (n,k) = (10,2) (Frucht-Graver-Watkins); GP(7,2) has \|Aut\| = 14 (invariants checked)` |
| 152 | `515b71e4` | `Rule` | `Circulant Graph` | `C_n(S) joins i and i+s mod n for s in S; vertex-transitive with eigenvalues sum_(s in S) 2cos(2*pi*s*j/n) (for s != n/2), j = 0..n-1` |
| 153 | `893d9fd6` | `Rule` | `Cayley Graph` | `Cay(Gamma,S) with S = S**(-1) generating the group Gamma is vertex-transitive and \|S\|-regular; Gamma acts regularly; every vertex-transitive graph with a regular group of automorphisms is of this form` |
| 154 | `f2aa69d1` | `Rule` | `Dutch Windmill` | `k copies of C_m sharing one vertex has km-k+1 vertices, tau = m**k and P(x) = P(C_m,x)**k/x**(k-1); the case m = 3 is the windmill F_k` |
| 155 | `1ff00cec` | `Rule` | `Chromatic Polynomial Of Blocks` | `if G is the union of G_1 and G_2 meeting in a clique K_r then P(G) = P(G_1)P(G_2)/P(K_r); in particular for graphs sharing a single vertex P(G) = P(G_1)P(G_2)/x, and for graphs sharing an edge P(G) = P(G_1)P(G_2)/(x(x-1))` |


#### P03.C02 Strongly Regular Graphs, Moore Graphs And Cages  (leaves 156..182, 27 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 156 | `ff2daa3c` | `Rule` | `Strongly Regular Graph Definition` | `srg(v,k,lambda,mu) is a k-regular graph on v vertices (not complete or empty) in which adjacent vertices have lambda common neighbours and non-adjacent vertices have mu; equivalently A**2 = kI + lambda*A + mu*(J-I-A)` |
| 157 | `b9b5a004` | `Rule` | `Strongly Regular Counting Identity` | `k(k-lambda-1) = (v-k-1)*mu (count paths of length 2 from a vertex to its non-neighbours); checked for all parameter sets listed here` |
| 158 | `25877d94` | `Rule` | `Strongly Regular Spectrum` | `eigenvalue k once, and r,s = ((lambda-mu) +- sqrt((lambda-mu)**2 + 4(k-mu)))/2 with multiplicities f,g = ((v-1) -+ (2k+(v-1)(lambda-mu))/sqrt((lambda-mu)**2+4(k-mu)))/2; r+s = lambda-mu, r*s = mu-k (verified on Petersen, Clebsch, Hoffman-Singleton)` |
| 159 | `3b7a3f0c` | `Rule` | `Strongly Regular Complement: the complement of srg(v,k,lambda,mu) is srg(v, v-k-1, v-2-2k+mu, v-2k+lambda) with eigenvalues -1-s and -1-r; srg(10,3,0,1)` | `srg(10,6,3,4)` |
| 160 | `1705e771` | `Rule` | `Conference Graph` | `srg with 2k + (v-1)(lambda-mu) = 0 has parameters (v, (v-1)/2, (v-5)/4, (v-1)/4), eigenvalues (-1 +- sqrt v)/2 each of multiplicity (v-1)/2, and v is a sum of two squares; Paley graphs are examples` |
| 161 | `4da34d22` | `Rule` | `Strongly Regular Feasibility Conditions` | `integrality of f,g; Krein conditions (v-k-1)**2 (k**2+r**3) >= (r+1)**3 k**2 and the same with s; absolute bound v <= f(f+3)/2 and v <= g(g+3)/2; frame quotient vk(v-k-1) = f g (r-s)**2 (all conditions hold for the 22 listed known parameter sets, machine-checked)` |
| 162 | `bf45f44d` | `Rule` | `Non-Existence Example` | `srg(28,9,0,4) satisfies the counting identity but violates the Krein and absolute-bound conditions, so it does not exist (checked)` |
| 163 | `a0fe7f9c` | `Rule` | `Hoffman-Singleton Theorem` | `a Moore graph of diameter 2 and degree d is srg(d**2+1, d, 0, 1) and exists only for d = 2 (C5), 3 (Petersen), 7 (Hoffman-Singleton, 50 vertices), and possibly 57 (open); integrality of the multiplicities forces d in {2,3,7,57}` |
| 164 | `59f4e4d9` | `Rule` | `Moore Bound` | `a graph of maximum degree d >= 3 and diameter k has at most 1 + d*((d-1)**k - 1)/(d-2) vertices (3, k = 2..5: 10, 22, 46, 94; 4, k = 2..4: 17, 53, 161); Moore graphs attaining it exist only for k = 1 (K_(d+1)), d = 2 (odd cycles), and diameter 2 with d = 3, 7 (and possibly 57) (Bannai-Ito, Damerell)` |
| 165 | `66afbb38` | `Rule` | `Cage Definition` | `an (r,g)-cage is a smallest r-regular graph of girth g; cages exist for all r >= 2, g >= 3 (Erdos-Sachs); Moore lower bound n >= 1 + r*sum_(i=0..(g-3)/2)(r-1)**i for odd g and 2*sum_(i=0..(g-2)/2)(r-1)**i for even g` |
| 166 | `28160223` | `Rule` | `Known Cubic Cages` | `(3,3) K4 with 4 vertices, (3,4) K_{3,3} with 6, (3,5) Petersen 10, (3,6) Heawood 14, (3,7) McGee 24, (3,8) Tutte-Coxeter 30, (3,9) 58 (18 cages), (3,10) Balaban 10-cage 70 (3 cages), (3,11) Balaban 11-cage 112, (3,12) Tutte 12-cage 126 (girth and orders of the first five checked by computation)` |
| 167 | `53db5aff` | `Rule` | `Known Cage Orders For Higher Degree` | `(4,5) 19 Robertson, (4,6) 26, (4,7) 67, (4,8) 80, (5,5) 30, (5,6) 42, (5,8) 170, (6,5) 40, (6,6) 62, (6,8) 312, (7,5) 50 Hoffman-Singleton, (7,6) 90; the (r,6), (r,8), (r,12) cages for r-1 a prime power are incidence graphs of projective planes and generalised quadrangles/hexagons with 2(q**2+q+1), 2(q+1)(q**2+1) and 2(q+1)(q**4+q**2+1) vertices (q = r-1)` |
| 168 | `3ed6abc5` | `Rule` | `Cage Asymptotics` | `girth of an r-regular graph on n vertices satisfies g <= 2*log_(r-1)(n) + O(1); explicit constructions (Lubotzky-Phillips-Sarnak Ramanujan graphs) give g >= (4/3)*log_(r-1)(n) + O(1)` |
| 169 | `b0fe12d6` | `Rule` | `Degree-Diameter Problem` | `the largest known graphs of maximum degree d and diameter k, e.g. (d,k) = (3,2) 10, (3,3) 20, (3,4) 38, (3,5) 70, (3,6) 132, (4,2) 15, (4,3) 41, (4,4) 104, (5,2) 24, (5,3) 72, (6,2) 32, (7,2) 50, (8,2) 57, (9,2) 74; only a few are proven optimal (Combinatorics Wiki table as of 2026, values quoted)` |
| 170 | `0fdca0e5` | `Rule` | `Known Strongly Regular Graphs` | `srg(5,2,0,1) = C5; (9,4,1,2) Paley 9; (10,3,0,1) Petersen; (13,6,2,3) Paley 13; (15,6,1,3) = Kneser K(6,2); (16,5,0,2) Clebsch; (16,6,2,2) Shrikhande and rook 4x4; (17,8,3,4) Paley 17; (21,10,3,6) T(7); (25,12,5,6) Paley 25 and Latin squares; (27,16,10,8) Schlaefli graph and (27,10,1,5) its complement; (28,12,6,4) T(8) and three Chang graphs; (40,12,2,4) GQ(3,3) point graph; (50,7,0,1) Hoffman-Singleton; (56,10,0,2) Gewirtz; (77,16,0,4) M22 graph; (81,20,1,6) Brouwer-Haemers; (100,22,0,6) Higman-Sims` |
| 171 | `5beaff47` | `Rule` | `Triangle-Free Strongly Regular Graphs` | `the only known srg with lambda = 0 are C5, Petersen, Clebsch, Hoffman-Singleton, Gewirtz (56,10,0,2), M22 (77,16,0,4) and Higman-Sims (100,22,0,6); further existence is open (Hoffman-Singleton theorem handles mu = 1)` |
| 172 | `5849b8fd` | `Rule` | `Distance-Regular Graph` | `a connected graph is distance-regular if for all vertices u,v at distance i the numbers of neighbours of v at distance i-1, i, i+1 from u depend only on i (intersection array); examples are Johnson, Hamming, Kneser, odd graphs, Petersen, Heawood, Tutte-Coxeter, icosahedron, dodecahedron, Pappus` |
| 173 | `ef7c9b20` | `Rule` | `Distance-Regular Intersection Arrays` | `Petersen {3,2;1,1}, Heawood {3,2,2;1,1,3}, Pappus {3,2,2,1;1,1,2,3}, Desargues {3,2,2,1,1;1,1,2,2,3}, Tutte-Coxeter {3,2,2,2;1,1,1,3}, dodecahedron {3,2,1,1,1;1,1,1,2,3}, icosahedron {5,2,1;1,2,5}, Hoffman-Singleton {7,6;1,1}` |
| 174 | `89e3f054` | `Rule` | `Platonic Graphs` | `tetrahedron K4 (4,6), cube Q3 (8,12), octahedron K_{2,2,2} (6,12), dodecahedron (20,30) and icosahedron (12,30); all are planar, 3-connected and vertex-transitive with \|Aut\| = 24, 48, 48, 120, 120` |
| 175 | `2cd0face` | `Rule` | `Petersen Graph Facts` | `srg(10,3,0,1) = K(5,2) = complement of L(K5); 10 vertices, 15 edges, girth 5, diameter 2, kappa = lambda = 3, chi = 3, chi' = 4, alpha = 4, \|Aut\| = 120 = \|S_5\|, tau = 2000, 12 five-cycles, 10 six-cycles, 0 seven-cycles, 15 eight-cycles, 20 nine-cycles (computed); not Hamiltonian but has a Hamilton path, hypohamiltonian; non-planar with a K_{3,3} subdivision and a K5 minor; crossing number 2, genus 1, Moore graph and (3,5)-cage` |
| 176 | `5ff54e5f` | `Rule` | `Petersen Graph Counts` | `independent sets of size 0..4 number 1, 10, 30, 30, 5 (5 maximum independent sets), 6 perfect matchings, P(3) = 120 proper 3-colourings, P(4) = 12960, 16680 acyclic orientations (= \|P(-1)\|); adjacency eigenvalues 3, 1**5, (-2)**4 (all computed)` |
| 177 | `1c1f4dfc` | `Rule` | `Heawood Graph` | `incidence graph of the Fano plane, cubic bipartite on 14 vertices with girth 6, diameter 3, \|Aut\| = 336 = \|PGL(2,7)\|, tau = 50421, the (3,6)-cage, toroidal (embeds in the torus as a 7-hexagon map), crossing number 3` |
| 178 | `2498cb30` | `Rule` | `Groetzsch Graph` | `Mycielskian of C5 with 11 vertices, 20 edges, triangle-free with chi = 4, the smallest triangle-free 4-chromatic graph, \|Aut\| = 10, tau = 38642 (computed)` |
| 179 | `6fa5d6c3` | `Rule` | `Frucht Graph` | `cubic, planar, Hamiltonian on 12 vertices with trivial automorphism group (smallest cubic graphs with trivial group have 12 vertices); Frucht's theorem: every finite group is the automorphism group of some graph (indeed of a cubic graph)` |
| 180 | `202ff0fb` | `Rule` | `Clebsch Graph` | `srg(16,5,0,2), folded 5-cube, 40 edges, triangle-free with alpha = 5, chi = 4, \|Aut\| = 1920, tau = 2147483648 = 2**31, eigenvalues 5, 1**10, (-3)**5 (computed); its complement is srg(16,10,6,6)` |
| 181 | `56687510` | `Rule` | `Tutte-Coxeter Graph` | `Levi graph of the generalised quadrangle GQ(2,2) (the Cremona-Richmond configuration), cubic bipartite on 30 vertices, girth 8, diameter 4, \|Aut\| = 1440, tau = 23066015625, the (3,8)-cage (all computed)` |
| 182 | `c442b1e0` | `Rule` | `Hoffman-Singleton Graph` | `srg(50,7,0,1), Moore graph of diameter 2, girth 5, \|Aut\| = 252000 = \|PSigmaU(3,5)\|, spectrum 7, 2**28, (-3)**21, chi = 4, 175 edges, kappa = 7 (all computed from the Robertson pentagon-pentagram construction)` |


#### P03.C03 Named Graph Invariant Table (Machine-Computed, Exact)  (leaves 183..222, 40 leaves)

| ord | key | kind | expression | invariants (machine-computed: order n, size m, degrees, diameter, radius, girth, clique omega, independence alpha, chromatic chi, chromatic index chi', vertex connectivity kappa, edge connectivity lambda, domination gamma, \|Aut\|, spanning trees tau, Hamiltonian, planar) |
|---:|:---|:---|:---|:---|
| | | | **Named graphs with computed invariants** | |
| 183 | `30f91349` | `Row` | `K4 (tetrahedron)` | `n=4, m=6, deg 3, diam 1, rad 1, girth 3, omega 4, alpha 1, chi 4, chi' 3, kappa 3, lambda 3, gamma 1, \|Aut\|=24, tau=16, Hamiltonian yes, planar yes` |
| 184 | `1bee9ead` | `Row` | `K5` | `n=5, m=10, deg 4, diam 1, rad 1, girth 3, omega 5, alpha 1, chi 5, chi' 5, kappa 4, lambda 4, gamma 1, \|Aut\|=120, tau=125, Hamiltonian yes, planar no` |
| 185 | `18ee99f4` | `Row` | `K6` | `n=6, m=15, deg 5, diam 1, rad 1, girth 3, omega 6, alpha 1, chi 6, chi' 5, kappa 5, lambda 5, gamma 1, \|Aut\|=720, tau=1296, Hamiltonian yes, planar no` |
| 186 | `1715d272` | `Row` | `K3,3` | `n=6, m=9, deg 3, diam 2, rad 2, girth 4, omega 2, alpha 3, chi 2, chi' 3, kappa 3, lambda 3, gamma 2, \|Aut\|=72, tau=81, Hamiltonian yes, planar no` |
| 187 | `1215ca93` | `Row` | `K3,4` | `n=7, m=12, deg 3/4, diam 2, rad 2, girth 4, omega 2, alpha 4, chi 2, chi' 4, kappa 3, lambda 3, gamma 2, \|Aut\|=144, tau=432, Hamiltonian no, planar no` |
| 188 | `8bda3445` | `Row` | `C5` | `n=5, m=5, deg 2, diam 2, rad 2, girth 5, omega 2, alpha 2, chi 3, chi' 3, kappa 2, lambda 2, gamma 2, \|Aut\|=10, tau=5, Hamiltonian yes, planar yes` |
| 189 | `88da2f8c` | `Row` | `C6` | `n=6, m=6, deg 2, diam 3, rad 3, girth 6, omega 2, alpha 3, chi 2, chi' 2, kappa 2, lambda 2, gamma 2, \|Aut\|=12, tau=6, Hamiltonian yes, planar yes` |
| 190 | `89da311f` | `Row` | `C7` | `n=7, m=7, deg 2, diam 3, rad 3, girth 7, omega 2, alpha 3, chi 3, chi' 3, kappa 2, lambda 2, gamma 3, \|Aut\|=14, tau=7, Hamiltonian yes, planar yes` |
| 191 | `1bffe7ce` | `Row` | `P5` | `n=5, m=4, deg 1/2, diam 4, rad 2, girth acyclic, omega 2, alpha 3, chi 2, chi' 2, kappa 1, lambda 1, gamma 2, \|Aut\|=2, tau=1, Hamiltonian no, planar yes` |
| 192 | `647ea772` | `Row` | `Star K1,5` | `n=6, m=5, deg 1/5, diam 2, rad 1, girth acyclic, omega 2, alpha 5, chi 2, chi' 5, kappa 1, lambda 1, gamma 1, \|Aut\|=120, tau=1, Hamiltonian no, planar yes` |
| 193 | `d1329705` | `Row` | `W5 (wheel, 5-cycle rim)` | `n=6, m=10, deg 3/5, diam 2, rad 1, girth 3, omega 3, alpha 2, chi 4, chi' 5, kappa 3, lambda 3, gamma 1, \|Aut\|=10, tau=121, Hamiltonian yes, planar yes` |
| 194 | `469c8b6d` | `Row` | `W6 (wheel, 6-cycle rim)` | `n=7, m=12, deg 3/6, diam 2, rad 1, girth 3, omega 3, alpha 3, chi 3, chi' 6, kappa 3, lambda 3, gamma 1, \|Aut\|=12, tau=320, Hamiltonian yes, planar yes` |
| 195 | `0adae17d` | `Row` | `Octahedron K2,2,2` | `n=6, m=12, deg 4, diam 2, rad 2, girth 3, omega 3, alpha 2, chi 3, chi' 4, kappa 4, lambda 4, gamma 2, \|Aut\|=48, tau=384, Hamiltonian yes, planar yes` |
| 196 | `64355dd0` | `Row` | `Cube Q3` | `n=8, m=12, deg 3, diam 3, rad 3, girth 4, omega 2, alpha 4, chi 2, chi' 3, kappa 3, lambda 3, gamma 2, \|Aut\|=48, tau=384, Hamiltonian yes, planar yes` |
| 197 | `96fcd7d8` | `Row` | `Q4` | `n=16, m=32, deg 4, diam 4, rad 4, girth 4, omega 2, alpha 8, chi 2, chi' 4, kappa 4, lambda 4, gamma 4, \|Aut\|=384, tau=42467328, Hamiltonian yes, planar no` |
| 198 | `2b76966a` | `Row` | `Icosahedron graph` | `n=12, m=30, deg 5, diam 3, rad 3, girth 3, omega 3, alpha 3, chi 4, chi' 5, kappa 5, lambda 5, gamma 2, \|Aut\|=120, tau=5184000, Hamiltonian yes, planar yes` |
| 199 | `ebd5a3d1` | `Row` | `Dodecahedron graph` | `n=20, m=30, deg 3, diam 5, rad 5, girth 5, omega 2, alpha 8, chi 3, chi' 3, kappa 3, lambda 3, gamma 6, \|Aut\|=120, tau=5184000, Hamiltonian yes, planar yes` |
| 200 | `e5301ecf` | `Row` | `Petersen graph` | `n=10, m=15, deg 3, diam 2, rad 2, girth 5, omega 2, alpha 4, chi 3, chi' 4, kappa 3, lambda 3, gamma 3, \|Aut\|=120, tau=2000, Hamiltonian no, planar no` |
| 201 | `f5b1ae66` | `Row` | `Complement of Petersen = L(K5)` | `n=10, m=30, deg 6, diam 2, rad 2, girth 3, omega 4, alpha 2, chi 5, chi' 6, kappa 6, lambda 6, gamma 2, \|Aut\|=120, tau=2048000, Hamiltonian yes, planar no` |
| 202 | `9b721e7f` | `Row` | `Kneser K(6,2)` | `n=15, m=45, deg 6, diam 2, rad 2, girth 3, omega 3, alpha 5, chi 4, chi' 7, kappa 6, lambda 6, gamma 3, \|Aut\|=720, tau=7688671875, Hamiltonian yes, planar no` |
| 203 | `b361da98` | `Row` | `Johnson J(6,3)` | `n=20, m=90, deg 9, diam 3, rad 3, girth 3, omega 4, alpha 4, chi 6, chi' not computed, kappa 9, lambda 9, gamma 2, \|Aut\|=1440, tau=96745881600000000, Hamiltonian yes, planar no` |
| 204 | `4a24cb5c` | `Row` | `Heawood graph` | `n=14, m=21, deg 3, diam 3, rad 3, girth 6, omega 2, alpha 7, chi 2, chi' 3, kappa 3, lambda 3, gamma 4, \|Aut\|=336, tau=50421, Hamiltonian yes, planar no` |
| 205 | `7dc58ce1` | `Row` | `Moebius-Kantor graph` | `n=16, m=24, deg 3, diam 4, rad 4, girth 6, omega 2, alpha 8, chi 2, chi' 3, kappa 3, lambda 3, gamma 4, \|Aut\|=96, tau=248832, Hamiltonian yes, planar no` |
| 206 | `8f223b42` | `Row` | `Pappus graph` | `n=18, m=27, deg 3, diam 4, rad 4, girth 6, omega 2, alpha 9, chi 2, chi' 3, kappa 3, lambda 3, gamma 5, \|Aut\|=216, tau=1259712, Hamiltonian yes, planar no` |
| 207 | `e5a9f4dc` | `Row` | `Desargues graph` | `n=20, m=30, deg 3, diam 5, rad 5, girth 6, omega 2, alpha 10, chi 2, chi' 3, kappa 3, lambda 3, gamma 6, \|Aut\|=240, tau=6144000, Hamiltonian yes, planar no` |
| 208 | `847543fe` | `Row` | `Franklin graph` | `n=12, m=18, deg 3, diam 3, rad 3, girth 4, omega 2, alpha 6, chi 2, chi' 3, kappa 3, lambda 3, gamma 4, \|Aut\|=48, tau=9216, Hamiltonian yes, planar no` |
| 209 | `e3371a23` | `Row` | `Frucht graph` | `n=12, m=18, deg 3, diam 4, rad 3, girth 3, omega 3, alpha 5, chi 3, chi' 3, kappa 3, lambda 3, gamma 3, \|Aut\|=1, tau=6235, Hamiltonian yes, planar yes` |
| 210 | `3c6ce5cb` | `Row` | `Wagner (Moebius ladder M8)` | `n=8, m=12, deg 3, diam 2, rad 2, girth 4, omega 2, alpha 3, chi 3, chi' 3, kappa 3, lambda 3, gamma 3, \|Aut\|=16, tau=392, Hamiltonian yes, planar no` |
| 211 | `044faace` | `Row` | `Nauru graph` | `n=24, m=36, deg 3, diam 4, rad 4, girth 6, omega 2, alpha 12, chi 2, chi' 3, kappa 3, lambda 3, gamma not computed, \|Aut\|=144, tau=162000000, Hamiltonian not computed, planar no` |
| 212 | `d75dc194` | `Row` | `McGee graph` | `n=24, m=36, deg 3, diam 4, rad 4, girth 7, omega 2, alpha 10, chi 3, chi' 3, kappa 3, lambda 3, gamma not computed, \|Aut\|=32, tau=168664320, Hamiltonian not computed, planar no` |
| 213 | `f817e007` | `Row` | `Tutte-Coxeter graph (Levi graph of the Cremona-Richmond configuration)` | `n=30, m=45, deg 3, diam 4, rad 4, girth 8, omega 2, alpha 15, chi 2, chi' 3, kappa 3, lambda 3, gamma not computed, \|Aut\|=1440, tau=23066015625, Hamiltonian not computed, planar no` |
| 214 | `ca55cfd0` | `Row` | `Groetzsch graph` | `n=11, m=20, deg 3/4/5, diam 2, rad 2, girth 4, omega 2, alpha 5, chi 4, chi' 5, kappa 3, lambda 3, gamma 3, \|Aut\|=10, tau=38642, Hamiltonian yes, planar no` |
| 215 | `59bafba6` | `Row` | `Mycielskian of the Groetzsch graph (23 vertices)` | `n=23, m=71, deg 4/5/6/8/10/11, diam 2, rad 2, girth 4, omega 2, alpha 11, chi 5, chi' 11, kappa 4, lambda 4, gamma not computed, \|Aut\|=10, tau=3568248132106250, Hamiltonian not computed, planar no` |
| 216 | `bbaacef7` | `Row` | `Clebsch graph (folded 5-cube)` | `n=16, m=40, deg 5, diam 2, rad 2, girth 4, omega 2, alpha 5, chi 4, chi' 5, kappa 5, lambda 5, gamma 4, \|Aut\|=1920, tau=2147483648, Hamiltonian yes, planar no` |
| 217 | `ad96fe48` | `Row` | `Paley graph 9 (= rook graph K3 x K3)` | `n=9, m=18, deg 4, diam 2, rad 2, girth 3, omega 3, alpha 3, chi 3, chi' 5, kappa 4, lambda 4, gamma 3, \|Aut\|=72, tau=11664, Hamiltonian yes, planar no` |
| 218 | `32558628` | `Row` | `Paley graph 13` | `n=13, m=39, deg 6, diam 2, rad 2, girth 3, omega 3, alpha 3, chi 5, chi' 7, kappa 6, lambda 6, gamma 3, \|Aut\|=78, tau=270672597, Hamiltonian yes, planar no` |
| 219 | `36558c74` | `Row` | `Paley graph 17` | `n=17, m=68, deg 8, diam 2, rad 2, girth 3, omega 3, alpha 3, chi 6, chi' 9, kappa 8, lambda 8, gamma 3, \|Aut\|=136, tau=26891955273728, Hamiltonian yes, planar no` |
| 220 | `552097c8` | `Row` | `Torus C4 x C4 (isomorphic to Q4)` | `n=16, m=32, deg 4, diam 4, rad 4, girth 4, omega 2, alpha 8, chi 2, chi' 4, kappa 4, lambda 4, gamma 4, \|Aut\|=384, tau=42467328, Hamiltonian yes, planar no` |
| 221 | `0fd33701` | `Row` | `Grid P3 x P3` | `n=9, m=12, deg 2/3/4, diam 4, rad 2, girth 4, omega 2, alpha 5, chi 2, chi' 4, kappa 2, lambda 2, gamma 3, \|Aut\|=8, tau=192, Hamiltonian no, planar yes` |
| 222 | `37d3f540` | `Row` | `Hoffman-Singleton graph` | `n=50, m=175, deg 7, diam 2, rad 2, girth 5, omega 2, alpha not computed, chi 4, chi' not computed, kappa 7, lambda 7, gamma not computed, \|Aut\|=252000, tau=not computed, Hamiltonian not computed, planar no` |


#### P03.C04 Chromatic Polynomials Of Named Graphs (Exact, Frontier Dynamic Programme)  (leaves 223..257, 35 leaves)

| ord | key | kind | expression | chromatic polynomial P(G,x): coefficients of x**n, x**(n-1), ..., x**1 (constant term 0) |
|---:|:---|:---|:---|:---|
| | | | **Exact chromatic polynomials** | |
| 223 | `30f91349` | `Row` | `K4 (tetrahedron)` | `1, -6, 11, -6` |
| 224 | `1bee9ead` | `Row` | `K5` | `1, -10, 35, -50, 24` |
| 225 | `18ee99f4` | `Row` | `K6` | `1, -15, 85, -225, 274, -120` |
| 226 | `1715d272` | `Row` | `K3,3` | `1, -9, 36, -75, 78, -31` |
| 227 | `1215ca93` | `Row` | `K3,4` | `1, -12, 66, -202, 351, -319, 115` |
| 228 | `8bda3445` | `Row` | `C5` | `1, -5, 10, -10, 4` |
| 229 | `88da2f8c` | `Row` | `C6` | `1, -6, 15, -20, 15, -5` |
| 230 | `89da311f` | `Row` | `C7` | `1, -7, 21, -35, 35, -21, 6` |
| 231 | `1bffe7ce` | `Row` | `P5` | `1, -4, 6, -4, 1` |
| 232 | `647ea772` | `Row` | `Star K1,5` | `1, -5, 10, -10, 5, -1` |
| 233 | `d1329705` | `Row` | `W5 (wheel, 5-cycle rim)` | `1, -10, 40, -80, 79, -30` |
| 234 | `469c8b6d` | `Row` | `W6 (wheel, 6-cycle rim)` | `1, -12, 60, -160, 240, -191, 62` |
| 235 | `0adae17d` | `Row` | `Octahedron K2,2,2` | `1, -12, 58, -137, 154, -64` |
| 236 | `64355dd0` | `Row` | `Cube Q3` | `1, -12, 66, -214, 441, -572, 423, -133` |
| 237 | `96fcd7d8` | `Row` | `Q4` | `1, -32, 496, -4936, 35264, -191600, 818036, -2794896, 7701952, -17100952, 30276984, -41821924, 43389646, -31680240, 14412776, -3040575` |
| 238 | `2b76966a` | `Row` | `Icosahedron graph` | `1, -30, 415, -3500, 20023, -81622, 241605, -517360, 780286, -782108, 463310, -121020` |
| 239 | `ebd5a3d1` | `Row` | `Dodecahedron graph` | `1, -30, 435, -4060, 27393, -142194, 589875, -2004600, 5673571, -13518806, 27292965, -46805540, 68090965, -83530946, 85371335, -71159652, 46655060, -22594964, 7171160, -1111968` |
| 240 | `e5301ecf` | `Row` | `Petersen graph` | `1, -15, 105, -455, 1353, -2861, 4275, -4305, 2606, -704` |
| 241 | `f5b1ae66` | `Row` | `Complement of Petersen = L(K5)` | `1, -30, 405, -3215, 16428, -55559, 123110, -170300, 131496, -42336` |
| 242 | `4a24cb5c` | `Row` | `Heawood graph` | `1, -21, 210, -1330, 5985, -20321, 53816, -112927, 188020, -245133, 242494, -171318, 76685, -16161` |
| 243 | `7dc58ce1` | `Row` | `Moebius-Kantor graph` | `1, -24, 276, -2024, 10626, -42480, 134140, -341986, 712041, -1213696, 1682052, -1861008, 1587752, -981492, 389859, -74037` |
| 244 | `8f223b42` | `Row` | `Pappus graph` | `1, -27, 351, -2925, 17550, -80712, 295614, -883818, 2191329, -4546083, 7913106, -11514312, 13848696, -13475745, 10226049, -5679480, 2046915, -356509` |
| 245 | `e5a9f4dc` | `Row` | `Desargues graph` | `1, -30, 435, -4060, 27405, -142486, 593275, -2029770, 5806295, -14047858, 28942903, -50912200, 76328405, -96864050, 102660272, -88808037, 60384665, -30272495, 9922451, -1585121` |
| 246 | `847543fe` | `Row` | `Franklin graph` | `1, -18, 153, -813, 3015, -8233, 16954, -26370, 30316, -24398, 12232, -2839` |
| 247 | `e3371a23` | `Row` | `Frucht graph` | `1, -18, 150, -767, 2686, -6799, 12768, -17902, 18476, -13412, 6143, -1326` |
| 248 | `3c6ce5cb` | `Row` | `Wagner (Moebius ladder M8)` | `1, -12, 66, -216, 451, -592, 442, -140` |
| 249 | `044faace` | `Row` | `Nauru graph` | `1, -36, 630, -7140, 58905, -376980, 1947420, -8342046, 30204834, -93743776, 251950914, -590695446, 1213813356, -2191326354, 3475182501, -4827246650, 5836375389, -6077039874, 5359715531, -3903770946, 2257439008, -971449308, 275921598, -38611531` |
| 250 | `d75dc194` | `Row` | `McGee graph` | `1, -36, 630, -7140, 58905, -376992, 1947760, -8346686, 30245418, -93999140, 253180660, -595401630, 1228477234, -2229115744, 3556493741, -4973964734, 6058278383, -6356758192, 5650054983, -4146754706, 2415720549, -1046958944, 299392840, -42167160` |
| 251 | `f817e007` | `Row` | `Tutte-Coxeter graph (Levi graph of the Cremona-Richmond configuration)` | `1, -45, 990, -14190, 148995, -1221759, 8145060, -45379530, 215549775, -886099793, 3189425574, -10143911580, 28714411485, -72754429695, 165716335841, -340379666835, 631649660595, -1059695941005, 1606062587021, -2193946401123, 2690139367971, -2941870019235, 2842645627185, -2395149923590, 1727156333706, -1037572912125, 498710054365, -179700698265, 43072277935, -5133307729` |
| 252 | `ca55cfd0` | `Row` | `Groetzsch graph` | `1, -20, 190, -1130, 4644, -13693, 29080, -43455, 43185, -25402, 6600` |
| 253 | `bbaacef7` | `Row` | `Clebsch graph (folded 5-cube)` | `1, -40, 780, -9840, 89718, -624856, 3423400, -14966420, 52409081, -146275504, 320950404, -540248540, 670404830, -573961940, 299904066, -71095140` |
| 254 | `ad96fe48` | `Row` | `Paley graph 9 (= rook graph K3 x K3)` | `1, -18, 147, -711, 2220, -4545, 5878, -4308, 1336` |
| 255 | `32558628` | `Row` | `Paley graph 13` | `1, -39, 715, -8138, 63895, -363311, 1527006, -4752657, 10796396, -17314245, 18424159, -11537630, 3163848` |
| 256 | `552097c8` | `Row` | `Torus C4 x C4 (isomorphic to Q4)` | `1, -32, 496, -4936, 35264, -191600, 818036, -2794896, 7701952, -17100952, 30276984, -41821924, 43389646, -31680240, 14412776, -3040575` |
| 257 | `0fd33701` | `Row` | `Grid P3 x P3` | `1, -12, 66, -216, 459, -648, 594, -323, 79` |


### Part P04 — TREES, SPANNING TREES AND DEGREE SEQUENCES  (leaves 258..304)


#### P04.C01 Tree Characterisations And Parameters  (leaves 258..269, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 258 | `0a049a69` | `Rule` | `Tree Equivalent Definitions` | `for a graph T on n vertices the following are equivalent: T is connected and acyclic; T is connected with n-1 edges; T is acyclic with n-1 edges; any two vertices are joined by a unique path; T is minimally connected; T is maximally acyclic` |
| 259 | `24ecd5e4` | `Rule` | `Forest Edge Count` | `a forest with c components has n-c edges; a graph with m = n-c edges is a forest iff it is acyclic` |
| 260 | `5b7e52cb` | `Rule` | `Leaves Of A Tree` | `a tree with n >= 2 vertices has at least 2 leaves and number of leaves = 2 + sum_(d >= 3) (d-2)*n_d (checked n <= 9)` |
| 261 | `0df7abe4` | `Rule` | `Tree Centre Jordan` | `the centre of a tree is one vertex or two adjacent vertices, diam(T) = 2 rad(T) in the first case and 2 rad(T) - 1 in the second (checked n <= 9)` |
| 262 | `7dd8d545` | `Rule` | `Tree Degree Sequences` | `a sequence of positive integers (d_1,...,d_n) is the degree sequence of a tree iff sum d_i = 2(n-1) (checked n <= 8)` |
| 263 | `62893f62` | `Rule` | `Tree Bipartition` | `every tree is bipartite with a unique bipartition into parts of sizes p and n-p, and is a spanning subgraph of K_{p,n-p}` |
| 264 | `0a643825` | `Rule` | `Subtree Counts Extremal` | `among trees on n vertices the path has the fewest subtrees n(n+1)/2 and the star the most 2**(n-1)+n-1 (Szekely-Wang; checked n <= 9)` |
| 265 | `bc9b2667` | `Rule` | `Wiener Index Of Trees Extremal` | `among trees on n vertices W(star) = (n-1)**2 is the minimum and W(path) = C(n+1,3) the maximum (checked n <= 9); the Wiener index of a tree equals sum over edges of n_1(e)*n_2(e) (product of component sizes after deleting e)` |
| 266 | `11bce408` | `Rule` | `Tree Edge Contribution Formula` | `for a tree T, W(T) = sum_(e in E) n_1(e)*n_2(e); distance matrix determinant det D(T) = (-1)**(n-1)*(n-1)*2**(n-2) depends only on n (Graham-Pollak)` |
| 267 | `bd695a51` | `Rule` | `Graham-Pollak Theorem` | `the edges of K_n cannot be partitioned into fewer than n-1 complete bipartite subgraphs (Graham-Pollak 1971); proof via the inertia of the distance matrix and eigenvalue signature` |
| 268 | `82269b34` | `Rule` | `Tree Isomorphism Algorithm` | `isomorphism of rooted or unrooted trees is decidable in O(n) time by canonical parenthesisations (Aho-Hopcroft-Ullman) with centre rooting` |
| 269 | `da863c8c` | `Rule` | `Number Of Subtrees Via Path Count` | `a path P_n has n(n+1)/2 subtrees, a star K_{1,n} has 2**n + n; the number of connected induced subgraphs of K_n is 2**n - 1` |


#### P04.C02 Cayley Formula And Pruefer Codes  (leaves 270..280, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 270 | `eeb92b14` | `Rule` | `Pruefer Code: the map T` | `(a_1,...,a_(n-2)) where a_i is the neighbour of the smallest leaf removed at step i is a bijection from labelled trees on [n] to sequences in [n]**(n-2); vertex v has degree 1 + (number of occurrences of v in the sequence) (verified n = 3..6)` |
| 271 | `def5a2c3` | `Rule` | `Pruefer Decoding` | `repeatedly attach the smallest vertex not appearing in the remaining sequence and not yet used to the next sequence entry, then join the last two vertices; linear time O(n) by a pointer scan` |
| 272 | `c0ea3ce0` | `Rule` | `Cayley Formula` | `n**(n-2) labelled trees on n vertices (Cayley 1889, Pruefer 1918); also tau(K_n) = n**(n-2) and the number of rooted labelled trees is n**(n-1) (verified)` |
| 273 | `b2a194ec` | `Rule` | `Trees With Prescribed Degrees` | `the number of labelled trees on [n] with degree d_i at vertex i is (n-2)!/prod_i (d_i-1)! (checked n = 6); summing gives sum over compositions = n**(n-2)` |
| 274 | `1e79bf8b` | `Rule` | `Trees With k Leaves` | `the number of labelled trees on [n] with exactly k leaves is n!/k! * S(n-2,n-k) with S the Stirling numbers of the second kind (checked n = 3..7)` |
| 275 | `ad926bbe` | `Rule` | `Expected Leaves Of Random Tree: a uniform labelled tree has n*(1-1/n)**(n-2)` | `n/e leaves on average (a vertex is a leaf iff it does not occur in the Pruefer sequence; exact check n <= 7)` |
| 276 | `c7983a32` | `Rule` | `Spanning Trees Containing A Forest` | `the number of spanning trees of K_n containing a given spanning forest with components of sizes a_1,...,a_k is n**(k-2)*prod_i a_i (Moon; checked for 7 forests)` |
| 277 | `87c0fbe6` | `Rule` | `Spanning Trees Of K_n Containing A Given Edge` | `2*n**(n-3) spanning trees of K_n contain a fixed edge, hence tau(K_n - e) = n**(n-2) - 2*n**(n-3) = (n-2)*n**(n-3)` |
| 278 | `d92cddd4` | `Rule` | `Rooted Forest Count` | `the number of rooted labelled forests on [n] is (n+1)**(n-1), by attaching all roots to an extra vertex` |
| 279 | `8360b2c1` | `Rule` | `Random Tree Height Renyi-Szekeres` | `the expected height of a uniform rooted labelled tree on n vertices is asymptotically sqrt(2*pi*n)` |
| 280 | `608fc9da` | `Rule` | `Bipartite Cayley Formula` | `the number of spanning trees of K_{a,b} is a**(b-1)*b**(a-1) (checked a, b <= 4); spanning trees of K_{n_1,...,n_k} number n**(k-2)*prod (n-n_i)**(n_i-1) (checked)` |


#### P04.C03 Matrix-Tree Theorem And Eulerian Circuits  (leaves 281..292, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 281 | `0187c697` | `Rule` | `Kirchhoff Matrix-Tree Theorem` | `tau(G) = det of the Laplacian L = D - A with any one row and the same column deleted = (1/n)*prod of the n-1 non-zero Laplacian eigenvalues (verified on all connected graphs n <= 7)` |
| 282 | `38525cec` | `Rule` | `Weighted Matrix-Tree Theorem` | `sum over spanning trees of the product of edge weights = det of the reduced weighted Laplacian (30 random weightings of K5 checked)` |
| 283 | `50fb5112` | `Rule` | `Matrix-Tree For Digraphs Tutte` | `the number of spanning arborescences oriented towards the root r equals det of the reduced out-degree Laplacian with row and column r removed` |
| 284 | `b93db739` | `Rule` | `BEST Theorem` | `for an Eulerian digraph D the number of Eulerian circuits (counted as cyclic sequences of arcs) is ec(D) = t_r(D)*prod_(v in V) (d+(v)-1)! where t_r(D) is the number of spanning arborescences towards any fixed root r (van Aardenne-Ehrenfest, de Bruijn, Smith, Tutte; machine-checked on six digraphs)` |
| 285 | `6dc54306` | `Rule` | `BEST Checked Values` | `complete digraph K3 has 3 Eulerian circuits, de Bruijn graph B(2,2) has 2, B(2,3) has 16, the bidirected C4 has 4 and the bidirected K_{2,3} has 48` |
| 286 | `336f8681` | `Rule` | `De Bruijn Sequences Count` | `the number of binary de Bruijn sequences of order k is 2**(2**(k-1)-k), 1, 2, 16, 2048 for k = 2, 3, 4, 5 (k = 2..4 checked)` |
| 287 | `e39bcac2` | `Rule` | `Spanning Tree Count Of Grids: the k x k grid has 1, 4, 192, 100352, 557568000 spanning trees for k = 1..5 (A007341, computed); ln(tau)/(number of vertices)` | `4G/pi = 1.1662 with G Catalan's constant` |
| 288 | `9f247783` | `Rule` | `Spanning Trees And Effective Resistance` | `the probability that an edge e belongs to a uniform spanning tree equals its effective resistance R_e; sum_e R_e = n-1 (Foster; exact check on all connected graphs n <= 7)` |
| 289 | `535eb33b` | `Rule` | `Kirchhoff Spanning Tree Edge Probability` | `for a uniform spanning tree P(e in T) = R_e and the edge indicators form a determinantal point process with kernel B L^+ B**T (Burton-Pemantle transfer current theorem)` |
| 290 | `d0bf1c4e` | `Rule` | `Minimum Spanning Tree Cut Property` | `for any cut the lightest crossing edge belongs to some MST; for distinct weights the MST is unique; Kruskal and Prim totals agree (300 random graphs)` |
| 291 | `5faeef50` | `Rule` | `Minimum Spanning Tree Cycle Property` | `the heaviest edge of any cycle (unique maximum) belongs to no MST; the bottleneck path between two vertices lies in the MST` |
| 292 | `25fc2b0a` | `Rule` | `Number Of Minimum Spanning Trees` | `with equal weights partitioned by Kruskal into classes the number of MSTs is the product of the spanning tree counts of the contracted class graphs` |


#### P04.C04 Degree Sequences And Graphicality  (leaves 293..304, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 293 | `c3790153` | `Rule` | `Erdos-Gallai Theorem` | `a non-increasing sequence d_1 >= ... >= d_n of non-negative integers is graphical iff sum d_i is even and sum_(i=1..k) d_i <= k(k-1) + sum_(i=k+1..n) min(d_i,k) for all k = 1..n (verified n <= 7)` |
| 294 | `a22a7087` | `Rule` | `Havel-Hakimi Theorem` | `d is graphical iff deleting the largest entry d_1 and subtracting 1 from the next d_1 largest entries gives a graphical sequence; decides graphicality in O(n log n) after sorting (agrees with Erdos-Gallai for all sequences n <= 7)` |
| 295 | `21b0afe2` | `Rule` | `Gale-Ryser Theorem` | `nonnegative integer vectors a (rows) and b (columns) with equal sums are the row and column sums of a 0-1 matrix iff the conjugate partition satisfies sum_(i<=k) a*_i >= sum_(i<=k) b_i, equivalently b is majorised by a* (verified for all pairs with at most 3 rows and 3 columns)` |
| 296 | `ff2c22cc` | `Rule` | `Kleitman-Wang Theorem` | `a sequence of pairs (d+_i, d-_i) is the in/out-degree sequence of a simple digraph iff a Havel-Hakimi style reduction on the pair with largest out-degree (breaking ties by in-degree) succeeds; Fulkerson-Chen-Anstee gives the inequality form` |
| 297 | `bc18709d` | `Rule` | `Threshold Graphs` | `graphs built from a single vertex by repeatedly adding an isolated or a dominating vertex; equivalently no induced 2K2, C4 or P4; there are 2**(n-1) unlabelled and 1, 2, 8, 46, 332, 2874 labelled ones for n = 1..6 (checked); their degree vectors have a unique labelled realisation (Hammer-Ibaraki-Simeone)` |
| 298 | `e58389e7` | `Rule` | `Unigraph Degree Sequences` | `the number of degree sequences with a unique realisation up to isomorphism is 1, 2, 4, 11, 28, 72, 170, 407 for n = 1..8 (computed; Tyshkevich decomposition); every graph on at most 4 vertices is a unigraph` |
| 299 | `e0c4d440` | `Rule` | `Number Of Graphical Sequences` | `1, 2, 4, 11, 31, 102, 342, 1213 non-increasing graphical sequences for n = 1..8 (A004251, enumerated)` |
| 300 | `20477f99` | `Rule` | `Threshold Sequence Polytope` | `the extreme points of the convex hull of the degree sequences of graphs on n vertices are exactly the threshold sequences (Koren 1973; Peled-Srinivasan)` |
| 301 | `602e448c` | `Rule` | `Switching Operation` | `any two graphs with the same degree sequence are connected by a sequence of 2-switches (replace ab, cd by ac, bd) (Berge, Fulkerson-Hoffman-McAndrew); the switch graph of graphs with a given degree sequence is connected` |
| 302 | `d923d19c` | `Rule` | `Realisations Of Regular Sequences` | `the number of labelled k-regular graphs on n vertices for k = 2 and 3: 1, 3, 12, 70, 465, 3507, 30016 (n = 3..9, k = 2); 1, 70, 19355 (n = 4, 6, 8, k = 3)` |
| 303 | `0be2a394` | `Rule` | `Number Of Edges Bounds` | `a graph with n vertices and degree sequence d has m = (sum d_i)/2 <= C(n,2); the largest degree D satisfies D <= n-1 and a graph with D = n-1 has no isolated vertex` |
| 304 | `89905e9c` | `Rule` | `Repeated Degrees` | `every simple graph with at least two vertices has two vertices of equal degree (degrees 0 and n-1 cannot both occur); for every n >= 2 exactly two graphs, complements of each other and one of them connected, have exactly one pair of equal-degree vertices (antiregular graphs, Behzad-Chartrand; both are threshold graphs; counts for n = 2..8 verified)` |


### Part P05 — CONNECTIVITY, EULERIAN AND HAMILTONIAN GRAPHS  (leaves 305..368)


#### P05.C01 Connectivity Parameters And Theorems  (leaves 305..330, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 305 | `ff33718c` | `Rule` | `Vertex Connectivity` | `kappa(G) = minimum size of a vertex set whose deletion disconnects G or leaves a single vertex; kappa(K_n) = n-1; G is k-connected if n > k and kappa(G) >= k` |
| 306 | `79ccaa9b` | `Rule` | `Edge Connectivity` | `lambda(G) = minimum size of an edge set whose deletion disconnects G; lambda(K_n) = n-1; G is k-edge-connected if lambda(G) >= k` |
| 307 | `ceee50fe` | `Rule` | `Whitney Inequality` | `kappa(G) <= lambda(G) <= delta(G) (all connected graphs n <= 7 checked); any triple (a,b,c) with 0 < a <= b <= c is realised by some graph (Chartrand-Harary)` |
| 308 | `7ac18803` | `Rule` | `Chartrand Edge Connectivity Condition` | `a connected graph with delta >= floor(n/2) has lambda = delta (checked n <= 7); a graph of diameter at most 2 has lambda = delta` |
| 309 | `1bfae497` | `Rule` | `Mader Vertex-Transitive Connectivity` | `every connected vertex-transitive graph has lambda = d (its degree) and kappa >= 2(d+1)/3 (Mader, Watkins); the computed table shows kappa = lambda = d for all listed vertex-transitive graphs` |
| 310 | `8ca19027` | `Rule` | `Menger Vertex Form` | `for non-adjacent u,v the maximum number of internally vertex-disjoint u-v paths equals the minimum size of a u-v separating vertex set (checked on 200 random graphs)` |
| 311 | `ed3d9b48` | `Rule` | `Menger Edge Form` | `the maximum number of edge-disjoint u-v paths equals the minimum number of edges separating u from v; global form: G is k-edge-connected iff any two vertices are joined by k edge-disjoint paths` |
| 312 | `712811c4` | `Rule` | `Whitney Global Menger` | `G with n > k is k-connected iff any two vertices are joined by k internally disjoint paths; for k = 2 equivalently any two vertices lie on a common cycle (checked n <= 7)` |
| 313 | `9750e169` | `Rule` | `Fan Lemma And Dirac Cycles` | `in a k-connected graph (k >= 2) any k vertices lie on a common cycle (Dirac); checked for k = 3 on all 3-connected graphs n <= 7` |
| 314 | `45ea396b` | `Rule` | `Block Structure` | `every edge lies in exactly one block, two blocks share at most one vertex (a cut vertex), and the block-cut graph of a connected graph is a tree; a connected graph with b blocks and c cut vertices has b >= c+1` |
| 315 | `2f56b222` | `Rule` | `Ear Decomposition` | `a graph is 2-edge-connected iff it has an ear decomposition (cycle then paths or cycles with endpoints in the previous part) and 2-connected iff it has an open ear decomposition (Whitney); the number of ears is m-n+1` |
| 316 | `80a5e3ec` | `Rule` | `Tutte Wheel Theorem` | `every 3-connected graph can be obtained from a wheel by repeatedly adding edges and splitting vertices of degree >= 4` |
| 317 | `48a2fb1e` | `Rule` | `Contractible Edge Theorem` | `every 3-connected graph with at least 5 vertices has an edge whose contraction leaves a 3-connected graph (Thomassen 1980; Tutte's wheel theorem is the construction form)` |
| 318 | `1f0f0536` | `Rule` | `Robbins Theorem` | `a connected graph has a strongly connected orientation iff it is bridgeless (2-edge-connected); verified n <= 6 by testing all orientations` |
| 319 | `1453867a` | `Rule` | `Nash-Williams Orientation Theorem` | `every 2k-edge-connected graph has a k-arc-connected orientation` |
| 320 | `2bbeaaa1` | `Rule` | `Mader Dense Subgraph Theorem` | `every graph with average degree at least 4k contains a (k+1)-connected subgraph` |
| 321 | `255239da` | `Rule` | `Linkage Thomas-Wollan` | `every 10k-connected graph is k-linked (for any 2k terminals there are k disjoint paths pairing them); Bollobas-Thomason had 22k` |
| 322 | `60c503d5` | `Rule` | `Minimum Edges For Connectivity` | `a k-connected graph on n vertices has at least ceil(kn/2) edges, attained by the Harary graphs H_{k,n} (checked k = 2, 3, 4, n <= 9)` |
| 323 | `a40d40c0` | `Rule` | `Planar Graph Connectivity` | `a planar graph has a vertex of degree at most 5 so is at most 5-connected; the icosahedron is 5-connected planar` |
| 324 | `7cf4a2fd` | `Rule` | `Bridge And Cycle Characterisation` | `an edge is a bridge iff it lies on no cycle; a connected graph is a tree iff every edge is a bridge (checked n <= 7)` |
| 325 | `3d4ed862` | `Rule` | `Tutte-Nash-Williams Tree Packing` | `G has k edge-disjoint spanning trees iff for every partition P of V the number of edges crossing P is at least k(\|P\|-1); G is the union of k forests iff every subgraph H has \|E(H)\| <= k(\|V(H)\|-1)` |
| 326 | `71d45fae` | `Rule` | `Arboricity Formula Nash-Williams` | `arboricity a(G) = max over subgraphs H with at least 2 vertices of ceil(\|E(H)\|/(\|V(H)\|-1)); a(K_n) = ceil(n/2) and every planar graph has arboricity at most 3` |
| 327 | `2b252c00` | `Rule` | `Cut Space And Cycle Space` | `the cycle space has dimension m-n+c and the cut space n-c over GF(2) and they are orthogonal complements in GF(2)**m; fundamental cycles of a spanning tree form a basis` |
| 328 | `171cb14b` | `Rule` | `Connectivity Of Products` | `kappa(G box H) = min(kappa(G)\|H\|, kappa(H)\|G\|, delta(G)+delta(H)) for connected G, H (Spacapan); the hypercube has kappa = lambda = d` |
| 329 | `d06dfe6d` | `Rule` | `Algorithmic Connectivity` | `global edge connectivity in O(m log**3 n) randomised time (Karger 2000), near-linear deterministic for simple graphs (Kawarabayashi-Thorup 2015); vertex connectivity via max-flow with O(n) flow computations; sparse k-connectivity certificates with at most k*n edges in linear time (Nagamochi-Ibaraki)` |
| 330 | `700adbff` | `Rule` | `Ear Decomposition Algorithm` | `open ear decomposition, bridges and 2-connected components of a graph are computed in O(n+m) time by one DFS (Tarjan low-point); 3-connected components in O(n+m) (Hopcroft-Tarjan, Gutwenger-Mutzel)` |


#### P05.C02 Eulerian Graphs And Trails  (leaves 331..341, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 331 | `a257b70b` | `Rule` | `Euler Circuit Theorem` | `a connected graph (ignoring isolated vertices) has a closed trail through every edge iff every vertex has even degree (Euler 1736; checked with Hierholzer circuits and exhaustive search n <= 7)` |
| 332 | `08f19162` | `Rule` | `Euler Trail Theorem` | `a connected graph has a trail containing every edge and not closed iff exactly two vertices have odd degree` |
| 333 | `100d456b` | `Rule` | `Seven Bridges Of Koenigsberg` | `the multigraph has four odd-degree vertices (degrees 5, 3, 3, 3), hence no Euler trail` |
| 334 | `67c0d177` | `Rule` | `Veblen Theorem` | `a graph is edge-disjoint union of cycles iff all degrees are even; an Eulerian graph with at least one edge has an edge decomposition into cycles` |
| 335 | `811a0b1b` | `Rule` | `Odd Vertex Trail Decomposition` | `a connected graph with 2k > 0 odd-degree vertices decomposes into k trails and not fewer` |
| 336 | `ea25d406` | `Rule` | `Directed Euler Theorem` | `a digraph with all non-isolated vertices in one weak component has an Eulerian circuit iff d+(v) = d-(v) for all v` |
| 337 | `44fd2d62` | `Rule` | `Hierholzer Algorithm` | `builds an Euler circuit in O(m) time by splicing closed trails; Fleury's algorithm (do not cross a bridge unless forced) is O(m**2)` |
| 338 | `c5bedbf5` | `Rule` | `Chinese Postman Problem` | `a minimum closed walk through all edges of a connected weighted graph has length = total weight + minimum weight perfect matching on odd vertices by shortest path distances; solved in O(n**3) by Edmonds (Edmonds-Johnson 1973)` |
| 339 | `30ff683c` | `Rule` | `Eulerian Orientation` | `a graph has an orientation with d+(v) = d-(v) for all v iff all degrees are even (orient the edges along an Euler circuit)` |
| 340 | `1bb9cd39` | `Rule` | `Number Of Eulerian Circuits Of Complete Digraph` | `by the BEST theorem the complete digraph K_n* has (n-2)!**n * n**(n-2) Eulerian circuits (n**(n-2) arborescences, out-degree n-1): 3 for n = 3 and 256 for n = 4, confirmed by brute force` |
| 341 | `cbf8cbee` | `Rule` | `Eulerian Graph Counts` | `the number of unlabelled graphs on n vertices with all degrees even is 1, 1, 2, 3, 7, 16, 54, 243, 2038 for n = 1..9 (enumerated; A002854 is the same sequence shifted by one index)` |


#### P05.C03 Hamiltonian Graphs: Sufficient Conditions  (leaves 342..368, 27 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 342 | `1b14c336` | `Rule` | `Hamiltonian Cycle Definition` | `a cycle through all vertices; a graph is traceable if it has a Hamilton path and Hamilton-connected if every pair of vertices is joined by a Hamilton path` |
| 343 | `2d1f86f4` | `Rule` | `Dirac Theorem` | `a graph with n >= 3 vertices and delta >= n/2 is Hamiltonian (checked n <= 7)` |
| 344 | `bce44a45` | `Rule` | `Ore Theorem` | `if d(u)+d(v) >= n for every non-adjacent pair then G is Hamiltonian (checked n <= 7)` |
| 345 | `2c46c5c8` | `Rule` | `Posa Theorem` | `a graph is Hamiltonian if for each k < (n-1)/2 the number of vertices of degree at most k is less than k, and for odd n the number of vertices of degree at most (n-1)/2 is at most (n-1)/2` |
| 346 | `67d36a08` | `Rule` | `Chvatal Theorem` | `if the degree sequence d_1 <= ... <= d_n satisfies d_i <= i < n/2 implies d_(n-i) >= n-i then G is Hamiltonian; the condition is best possible among degree-sequence conditions (checked n <= 7)` |
| 347 | `afc5d54e` | `Rule` | `Bondy-Chvatal Closure` | `define the closure by adding all edges uv with d(u)+d(v) >= n repeatedly (well defined); G is Hamiltonian iff its closure is (verified n <= 7); the closure of a graph is complete iff Dirac/Ore/Chvatal type conditions hold` |
| 348 | `3ccbaf56` | `Rule` | `Chvatal-Erdos Theorem` | `if kappa(G) >= alpha(G) (n >= 3) then G is Hamiltonian (checked n <= 7); kappa(G) >= alpha(G) - 1 gives a Hamilton path` |
| 349 | `707f867d` | `Rule` | `Bondy Pancyclicity Theorem` | `a Hamiltonian graph with at least n**2/4 edges is pancyclic or is K_{n/2,n/2}` |
| 350 | `45e801c3` | `Rule` | `Tutte Theorem On Planar Graphs` | `every 4-connected planar graph is Hamiltonian (Tutte 1956) and Hamilton-connected (Thomassen 1983); Whitney: every 4-connected planar triangulation is Hamiltonian` |
| 351 | `f872d93a` | `Rule` | `Fleischner Theorem` | `the square of every 2-connected graph is Hamiltonian; Sekanina: the cube of every connected graph is Hamiltonian-connected (both checked n <= 7)` |
| 352 | `4472a96f` | `Rule` | `Tait Conjecture Disproved` | `Tait's conjecture that every 3-connected cubic planar graph is Hamiltonian (which would imply Four Colour Theorem) fails: Tutte graph (46 vertices, 1946) is a counterexample; smallest counterexample has 38 vertices (Lederberg, Bosak, Barnette; minimality by Holton-McKay)` |
| 353 | `6b8c7193` | `Rule` | `Grinberg Theorem` | `if a plane graph with faces F has a Hamilton cycle with f_k faces of degree k inside and g_k outside then sum_k (k-2)(f_k - g_k) = 0; used to show the Herschel graph (11 vertices, bipartite, 18 edges) and Grinberg graph are non-Hamiltonian` |
| 354 | `e604b29d` | `Rule` | `Herschel Graph` | `the smallest polyhedral (3-connected planar) graph without a Hamilton cycle, 11 vertices and 18 edges, bipartite with parts of sizes 5 and 6` |
| 355 | `5211dc8a` | `Rule` | `Barnette Conjecture` | `every cubic 3-connected planar bipartite graph is Hamiltonian (open; true for small orders by exhaustive search)` |
| 356 | `5fd22729` | `Rule` | `Petersen Non-Hamiltonicity` | `the Petersen graph is the smallest 3-connected cubic non-Hamiltonian graph and is hypohamiltonian: every vertex-deleted subgraph is Hamiltonian (checked)` |
| 357 | `7a87abe8` | `Rule` | `Lovasz Conjecture` | `every connected vertex-transitive graph has a Hamilton path (open); only four connected vertex-transitive graphs with at least 3 vertices are known to lack a Hamilton cycle: Petersen, Coxeter and their truncations` |
| 358 | `f65abe15` | `Rule` | `Kneser Hamiltonicity` | `every Kneser graph K(n,k) with n >= 2k+1 except the Petersen graph K(5,2) has a Hamilton cycle (Merino-Mutze-Namrata 2023); odd graphs O_k are Hamiltonian for k >= 4` |
| 359 | `f2854287` | `Rule` | `Bipartite Hamiltonicity Balance` | `a bipartite graph with a Hamilton cycle has colour classes of equal size and one with a Hamilton path has classes differing by at most 1 (checked n <= 8); K_{3,4} has a Hamilton path but no Hamilton cycle` |
| 360 | `b70a3ab1` | `Rule` | `Hamilton Cycle Counts` | `K_n has (n-1)!/2, K_{n,n} has n!(n-1)!/2, Q3 has 6, Q4 has 1344 (A066037) and Q5 has 906545760 Hamilton cycles; the Petersen graph has none (K_n, K_{n,n}, Q3, Q4, Petersen checked)` |
| 361 | `0359d7c8` | `Rule` | `Hamilton Cycles In Tournaments Camion` | `every strong tournament on n >= 3 vertices has a Hamilton cycle (Camion 1959) and is vertex-pancyclic (Moon 1966); verified for n <= 6 over all labelled tournaments` |
| 362 | `8ceb8912` | `Rule` | `Redei Theorem` | `every tournament has an odd number of Hamilton paths, in particular at least one (verified for all labelled tournaments n <= 6)` |
| 363 | `2cde2c98` | `Rule` | `Hamiltonicity Of Random Graphs` | `G(n,p) is Hamiltonian almost surely when p >= (ln n + ln ln n + omega(1))/n (Komlos-Szemeredi, Bollobas), i.e. exactly when minimum degree reaches 2 (hitting time result)` |
| 364 | `731268ef` | `Rule` | `Hamiltonian Cycle Complexity` | `deciding Hamiltonicity is NP-complete (Karp 1972), even for cubic planar 3-connected graphs (Garey-Johnson-Tarjan 1976); exact O(2**n n**2) Held-Karp dynamic programme and O(1.657**n) randomised (Bjorklund) via determinants over GF(2) algebra` |
| 365 | `0db903e3` | `Rule` | `Path And Cycle Extremal Erdos-Gallai` | `a graph on n vertices with no path of k edges has at most (k-1)n/2 edges (equality for disjoint K_k) (checked n <= 8); Erdos-Gallai circumference: a 2-connected graph has a cycle of length at least min(n, 2 delta) (checked)` |
| 366 | `ad372347` | `Rule` | `Path Lengths Via Minimum Degree` | `a connected graph has a path with at least min(n-1, 2 delta) edges (Dirac; checked n <= 7)` |
| 367 | `99b25741` | `Rule` | `Gallai-Milgram Theorem` | `the vertices of a digraph can be partitioned into at most alpha(D) directed paths; undirected form checked n <= 7` |
| 368 | `9aa26738` | `Rule` | `Longest Path Hardness` | `finding a longest path is NP-hard; color-coding finds a path of k vertices in 2**O(k) poly(n) time (Alon-Yuster-Zwick) with the 2**k * n**O(1) improvement by Williams (algebraic)` |


### Part P06 — MATCHINGS, COVERS AND FACTORS  (leaves 369..408)


#### P06.C01 Matchings And Covers  (leaves 369..395, 27 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 369 | `9cd733a8` | `Rule` | `Matching Definitions` | `a matching is a set of pairwise disjoint edges, maximal if not extendable, maximum if of largest size nu(G), perfect if it covers all vertices; an alternating path alternates between matching and non-matching edges, an augmenting path joins two unmatched vertices` |
| 370 | `f6df0f9e` | `Rule` | `Berge Theorem` | `a matching is maximum iff there is no augmenting path (verified for all matchings of all graphs on at most 6 vertices)` |
| 371 | `6e681d36` | `Rule` | `Hall Marriage Theorem` | `a bipartite graph with parts A,B has a matching saturating A iff \|N(S)\| >= \|S\| for all S subset of A (Hall 1935; verified on 3000 random bipartite graphs)` |
| 372 | `e856cd47` | `Rule` | `Hall Regular Corollary` | `a k-regular bipartite graph (k >= 1) has a perfect matching and decomposes into k perfect matchings, hence chi' = k (Konig)` |
| 373 | `bde3400c` | `Rule` | `Konig Egervary Theorem` | `in a bipartite graph nu(G) = tau(G) (maximum matching equals minimum vertex cover) and alpha(G) = rho(G) when there is no isolated vertex (verified on all bipartite graphs n <= 8)` |
| 374 | `6e425a67` | `Rule` | `Konig-Ore Defect Formula` | `for a bipartite graph with parts A,B, nu(G) = \|A\| - max_(S subset of A) (\|S\| - \|N(S)\|) (checked on 300 random graphs)` |
| 375 | `9871caf2` | `Rule` | `Konig Edge Colouring Theorem` | `every bipartite graph has chi'(G) = Delta(G) (all bipartite graphs without isolated vertices on at most 8 vertices checked)` |
| 376 | `ee56905c` | `Rule` | `Tutte 1-Factor Theorem` | `G has a perfect matching iff for every S subset of V the number o(G-S) of odd components of G-S is at most \|S\| (Tutte 1947)` |
| 377 | `51c42085` | `Rule` | `Tutte-Berge Formula` | `nu(G) = (1/2) min_(S subset of V) (n + \|S\| - o(G-S)) (verified on all graphs n <= 7); the deficiency is def(G) = max_S (o(G-S) - \|S\|)` |
| 378 | `6e338399` | `Rule` | `Gallai-Edmonds Structure Theorem` | `with D the vertices missed by some maximum matching, A = N(D) minus D and C the rest, every component of G[D] is factor-critical, G[C] has a perfect matching, and every maximum matching matches A into distinct components of D` |
| 379 | `8bb0728e` | `Rule` | `Gallai Identities Matching Version` | `for a graph without isolated vertices nu(G) + rho(G) = n and alpha(G) + tau(G) = n (verified n <= 7)` |
| 380 | `61c3f26e` | `Rule` | `Petersen Matching Theorem` | `every connected bridgeless cubic graph has a perfect matching (Petersen 1891; checked n <= 8); the smallest connected cubic graph without a perfect matching has 16 vertices` |
| 381 | `412bab37` | `Rule` | `Plesnik Theorem` | `a (k-1)-edge-connected k-regular graph on an even number of vertices has a perfect matching even after deleting any k-1 edges` |
| 382 | `4814e261` | `Rule` | `Number Of Perfect Matchings Closed Forms` | `K_{2n} has (2n-1)!! = 1, 3, 15, 105, 945; K_{n,n} has n!; C_{2n} has 2; the ladder P_n box K_2 has F_(n+1) (Fibonacci); Q_d has 1, 2, 9, 272, 589185 for d = 1..5 (d <= 4 computed); Petersen has 6` |
| 383 | `a3ade06b` | `Rule` | `Domino Tilings Kasteleyn-Temperley-Fisher` | `the number of perfect matchings of the m x n grid is prod_(j=1..ceil(m/2)) prod_(k=1..ceil(n/2)) (4cos**2(pi*j/(m+1)) + 4cos**2(pi*k/(n+1))); 2 x 2 = 2, 4 x 4 = 36, 6 x 6 = 6728, 8 x 8 = 12988816 (checked against exact dynamic programming for all boards up to 8 x 8)` |
| 384 | `23476a94` | `Rule` | `Kasteleyn Determinant` | `for a planar bipartite graph with a Kasteleyn weighting (grid: horizontal 1, vertical i) the number of perfect matchings equals the absolute value of the determinant of the weighted biadjacency matrix (checked on 6 boards); planar graphs have Pfaffian orientations so counting perfect matchings is polynomial there` |
| 385 | `d2e68175` | `Rule` | `Permanent And Perfect Matchings` | `the number of perfect matchings of a bipartite graph equals the permanent of its biadjacency matrix; Ryser formula perm(A) = sum_(S) (-1)**(n-\|S\|) prod_i sum_(j in S) a_ij needs O(2**n n) operations (checked on 40 matrices); counting is #P-complete (Valiant 1979)` |
| 386 | `a2b64667` | `Rule` | `Van der Waerden Egorychev-Falikman` | `for a doubly stochastic n x n matrix perm(A) >= n!/n**n with equality only for J/n (Egorychev, Falikman 1981); Schrijver: a k-regular bipartite graph on 2n vertices has at least ((k-1)**(k-1)/k**(k-2))**n perfect matchings` |
| 387 | `3fea2e0a` | `Rule` | `Birkhoff-von Neumann Theorem` | `the set of doubly stochastic matrices is the convex hull of the n! permutation matrices, equivalently the bipartite perfect matching polytope of K_{n,n}; every k-regular bipartite multigraph is a sum of k perfect matchings` |
| 388 | `814234f7` | `Rule` | `Tutte Matrix Rank Lovasz` | `the rank of the skew-symmetric Tutte matrix (entries +-x_uv on edges) equals 2 nu(G); random evaluation modulo a large prime gives a randomised O(n**omega) matching algorithm (verified on all graphs n <= 7 modulo 1000003)` |
| 389 | `1f288604` | `Rule` | `Matching Polynomial` | `m(G,x) = sum_k (-1)**k m_k(G) x**(n-2k) with m_k the number of k-matchings; m(G) = m(G-e) - m(G-u-v) and all roots are real (Heilmann-Lieb 1972); for a tree m(T,x) equals the characteristic polynomial (all trees n <= 8 checked)` |
| 390 | `9a02a194` | `Rule` | `Hosoya Index` | `Z(G) = sum_k m_k(G) = number of matchings; Z(P_n) = F_(n+1), Z(C_n) = L_n (Lucas), Z(K_n) = 1, 2, 4, 10, 26, 76, 232, 764 (involution numbers) for n = 1..8 (all checked)` |
| 391 | `fd970d20` | `Rule` | `Maximum Matching Algorithms` | `Edmonds blossom algorithm O(n**3) (O(nm) per phase with union-find), Micali-Vazirani and Gabow-Tarjan O(m*sqrt(n)), Hopcroft-Karp for bipartite graphs O(m*sqrt(n)), Mucha-Sankowski O(n**omega) via the Tutte matrix, Duan-Pettie approximate weighted matching in near-linear time` |
| 392 | `9c16c3ed` | `Rule` | `Weighted Matching Algorithms` | `Hungarian method for assignment in O(n**3) (Kuhn-Munkres), Edmonds weighted blossom O(n(m + n log n)) (Gabow), scaling algorithm O(m*sqrt(n)*log(nW)) (Gabow-Tarjan); matching polytope description is Edmonds 1965 (degree and odd-set constraints x(E[S]) <= (\|S\|-1)/2)` |
| 393 | `950dcf20` | `Rule` | `Random Graph Perfect Matching` | `G(n,p) with n even has a perfect matching almost surely when p >= (ln n + omega(1))/n, the same threshold as having no isolated vertex (Erdos-Renyi 1966)` |
| 394 | `c8ecbc51` | `Rule` | `Matchings In Regular Graphs` | `every k-regular k-edge-connected graph on an even number of vertices has a perfect matching and a regular bipartite graph has exponentially many; cubic bridgeless graphs have at least 2**(n/3656) perfect matchings (Esperet et al. Lovasz-Plummer conjecture)` |
| 395 | `3622d651` | `Rule` | `Dulmage-Mendelsohn Decomposition` | `a bipartite graph with a perfect matching has a canonical decomposition into elementary (strongly connected bipartite) blocks; for a general bipartite graph the fine decomposition gives the block triangular form of sparse matrices` |


#### P06.C02 Stable Matching And Factors  (leaves 396..408, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 396 | `4dd9acdc` | `Rule` | `Gale-Shapley Stable Marriage` | `for n men and n women with strict preference lists a stable matching always exists and the proposal algorithm finds the man-optimal one in at most n**2-n+1 proposals; the output is men-optimal and women-pessimal (checked on 200 random instances n <= 6 against all stable matchings)` |
| 397 | `73ab9d86` | `Rule` | `Gale-Shapley Proposal Count Example` | `with identical preference lists on both sides the algorithm makes n(n+1)/2 proposals (21 for n = 6, verified); the bound n**2-n+1 was never exceeded on random instances (maximum seen 16 for n <= 6)` |
| 398 | `7a6d1503` | `Rule` | `Lattice And Rural Hospitals Theorem` | `the stable matchings form a distributive lattice under men's preferences; every stable matching leaves the same agents unmatched and the same hospitals under-filled (McVitie-Wilson, Roth); an instance can have at least 2.28**n stable matchings (Karlin-Oveis Gharan-Weber 2018, improving 2**(n-1) of Irving-Leather) and counting them is #P-complete` |
| 399 | `462a4b79` | `Rule` | `Stable Roommates` | `an instance may have no stable matching; Irving's algorithm decides and finds one in O(n**2) time` |
| 400 | `c482d906` | `Rule` | `Matching Polytope Integrality` | `the bipartite matching polytope {x >= 0: x(delta(v)) <= 1} is integral because the incidence matrix is totally unimodular; the fractional matching polytope of a general graph has half-integral vertices` |
| 401 | `2fbeab4f` | `Rule` | `Fractional Vertex Cover And Matching` | `the LP relaxations satisfy tau_f = nu_f, tau_f(G) equals half the maximum matching of the bipartite double cover, and all optimal basic solutions are half-integral (Nemhauser-Trotter; the half-integral identity was checked for all graphs n <= 6)` |
| 402 | `efb7d146` | `Rule` | `One-Factorisation Of K_(2n)` | `K_(2n) decomposes into 2n-1 perfect matchings (Kirkman 1847) e.g. by the circle method; the numbers of 1-factorisations of K_4, K_6, K_8 are 1, 6, 6240 (checked), then 1225566720 for K_10 (A000438)` |
| 403 | `38699e15` | `Rule` | `Petersen 2-Factor Theorem` | `every 2k-regular multigraph has a 2-factorisation into k 2-factors (Petersen 1891); every k-regular graph with k even is 2-factorisable` |
| 404 | `58785b89` | `Rule` | `Tutte f-Factor Theorem` | `a graph has a spanning subgraph with deg(v) = f(v) for all v iff for all disjoint S,T subset of V: f(S) - f(T) + sum_(v in T) d_(G-S)(v) - q(S,T) >= 0 where q counts the odd components C of G-S-T with f(C) + e(C,T) odd; the f-factor problem is polynomial (Tutte reduction to perfect matching)` |
| 405 | `247a3ea6` | `Rule` | `Baranyai Theorem` | `the complete k-uniform hypergraph on n vertices with k dividing n decomposes into perfect matchings (Baranyai 1975); for k = 2 this is the one-factorisation of K_n` |
| 406 | `4c567753` | `Rule` | `Walecki Hamilton Decompositions` | `K_(2n+1) decomposes into n Hamilton cycles and K_(2n) into n-1 Hamilton cycles plus a perfect matching (Walecki 1892); the Oberwolfach problem (decompose K_n into copies of a given 2-factor) is solved for all sufficiently large n (Glock-Joos-Kuhn-Osthus; Keevash-Staden)` |
| 407 | `0c00ddf3` | `Rule` | `Cycle Decomposition Of Complete Graphs` | `K_n decomposes into triangles iff n = 1 or 3 mod 6 (Kirkman triple systems, Steiner triple systems); K_n (n odd) decomposes into k-cycles iff 3 <= k <= n and k divides C(n,2) (Alspach conjecture, settled by Alspach-Gavlas-Sajna and Bryant-Horsley-Pettersson)` |
| 408 | `e1cbffd1` | `Rule` | `Alspach And Ringel Conjecture` | `K_(2n+1) can be decomposed into copies of any tree with n edges (Ringel's conjecture, proved for large n by Montgomery-Pokrovskiy-Sudakov and Keevash-Staden 2020)` |


### Part P07 — COLOURING: VERTEX, EDGE, LIST, TOTAL, POLYNOMIALS AND FLOWS  (leaves 409..474)


#### P07.C01 Vertex Colouring Bounds And Theorems  (leaves 409..434, 26 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 409 | `0f89f01c` | `Rule` | `Basic Chromatic Bounds` | `omega(G) <= chi(G) <= Delta(G)+1 and chi(G) >= n/alpha(G); chi(G) <= 1 + max over subgraphs H of delta(H) (Szekeres-Wilf, degeneracy bound); Welsh-Powell chi(G) <= max_i min(d_i + 1, i) for degrees d_1 >= ... >= d_n (all checked on every graph n <= 7)` |
| 410 | `24d5883f` | `Rule` | `Brooks Theorem` | `a connected graph that is neither complete nor an odd cycle has chi <= Delta (Brooks 1941; Lovasz proof; list-colouring version holds); verified on all connected graphs n <= 7` |
| 411 | `8e8c402e` | `Rule` | `Brooks Near-Extremal` | `Delta-1 colours suffice iff there is no K_Delta when Delta is large (Borodin-Kostochka conjecture: chi <= max(omega, Delta-1) for Delta >= 9; proved for Delta >= 10**14 by Reed)` |
| 412 | `e5873625` | `Rule` | `Reed Conjecture` | `chi <= ceil((Delta+1+omega)/2) (open; known with a weaker constant; true for line graphs and quasi-line graphs)` |
| 413 | `e04014ff` | `Rule` | `Nordhaus-Gaddum Inequalities` | `2*sqrt(n) <= chi(G) + chi(complement) <= n+1 and n <= chi(G)*chi(complement) <= ((n+1)/2)**2 (verified on all graphs n <= 8)` |
| 414 | `338e95be` | `Rule` | `Hoffman And Wilf Spectral Bounds` | `chi(G) >= 1 - lambda_1/lambda_n and chi(G) <= 1 + lambda_1 (Hoffman 1970, Wilf 1967; verified on all graphs n <= 7)` |
| 415 | `10818fd0` | `Rule` | `Lovasz Sandwich For Colouring` | `omega(G) <= theta(complement G) <= chi(G) where theta is the Lovasz number computable in polynomial time by semidefinite programming; verified on circulants: theta(C5) = sqrt 5, theta(C_n) = n cos(pi/n)/(1+cos(pi/n)) for odd n, theta(Paley q) = sqrt q (q = 5, 13, 17)` |
| 416 | `b3c6ca7c` | `Rule` | `Kneser Colouring Lovasz` | `chi(K(n,k)) = n - 2k + 2 (Lovasz 1978 via Borsuk-Ulam; Barany, Greene short proofs); computed values 3 for K(5,2), 4 for K(6,2), 5 for K(7,2), 3 for K(7,3)` |
| 417 | `1fefb524` | `Rule` | `Mycielski Chromatic Growth` | `chi(M(G)) = chi(G) + 1 and omega(M(G)) = omega(G); Groetzsch graph chi = 4 with 11 vertices is the smallest triangle-free 4-chromatic graph` |
| 418 | `f1cff97d` | `Rule` | `Large Girth And Chromatic Number Erdos` | `for all g, k there are graphs of girth > g and chromatic number > k (Erdos 1959, probabilistic); explicit constructions by Lovasz 1968 and Nesetril-Rodl` |
| 419 | `3a49f32b` | `Rule` | `Four Colour Theorem` | `every loopless planar graph is 4-colourable (Appel-Haken 1976, computer proof; Robertson-Sanders-Seymour-Thomas 1997 with 633 reducible configurations and 32 discharging rules; formally verified in Coq by Gonthier 2005)` |
| 420 | `d1302cfb` | `Rule` | `Five Colour Theorem` | `every planar graph is 5-colourable (Heawood 1890, by Kempe chains); 5-list-colourable (Thomassen 1994); Voigt: there are planar graphs that are not 4-choosable` |
| 421 | `c21197ec` | `Rule` | `Groetzsch Theorem` | `every triangle-free planar graph is 3-colourable (Groetzsch 1959); Steinberg's conjecture (no 4- or 5-cycles implies 3-colourable) was disproved (Cohen-Addad et al. 2017)` |
| 422 | `d77dde30` | `Rule` | `Heawood Map Colouring Formula` | `the chromatic number of a surface of orientable genus g >= 1 is floor((7 + sqrt(1+48g))/2): 7, 8, 9, 10 for g = 1, 2, 3, 4 (Ringel-Youngs 1968); K_7 embeds in the torus; the Klein bottle needs 6 colours (Franklin), the exception to the Euler-genus formula` |
| 423 | `921c7d7c` | `Rule` | `Hadwiger Conjecture` | `every K_t-minor-free graph is (t-1)-colourable; true for t <= 6 (t = 4 Dirac, t = 5 equivalent to the Four Colour Theorem by Wagner, t = 6 by Robertson-Seymour-Thomas); best general bound O(t log log t) colours (Delcourt-Postle)` |
| 424 | `41b1f5a2` | `Rule` | `Hajos Conjecture` | `every graph with chi >= k contains a subdivision of K_k; true for k <= 4, false for k >= 7 (Catlin 1979), open for k = 5, 6` |
| 425 | `7419bc13` | `Rule` | `Hedetniemi Conjecture Disproved` | `chi(G x H) = min(chi(G), chi(H)) fails (Shitov 2019); Cartesian product satisfies chi(G box H) = max(chi(G), chi(H)) (Sabidussi, checked)` |
| 426 | `e5fb24a6` | `Rule` | `Chromatic Number Of The Plane` | `5 <= chi(R**2) <= 7 where points at unit distance are adjacent (de Grey 2018 lower bound 5 via a 1581-vertex unit-distance graph, since reduced to 509 vertices; Moser spindle gives 4; the hexagonal 7-colouring gives the upper bound)` |
| 427 | `8ecbf230` | `Rule` | `Gallai-Roy Theorem` | `every orientation of G contains a directed path with at least chi(G) vertices; chi(G) equals the minimum over orientations of the longest directed path vertex count` |
| 428 | `78516b26` | `Rule` | `Equitable Colouring Hajnal-Szemeredi` | `a graph with maximum degree at most r has an equitable (r+1)-colouring, one with colour classes of sizes differing by at most 1 (Hajnal-Szemeredi 1970); Chen-Lih-Wu conjecture: a connected graph with Delta >= 3 other than K_(Delta+1) and odd K_(Delta,Delta) has an equitable Delta-colouring (proved for Delta <= 4)` |
| 429 | `a3614495` | `Rule` | `Fractional Chromatic Number` | `chi_f(G) is the LP optimum of min sum_I x_I over independent sets I with sum_(I containing v) x_I >= 1; chi_f >= n/alpha, chi_f >= omega, chi_f(C_(2k+1)) = 2 + 1/k, chi_f(K(n,k)) = n/k, and chi_f = n/alpha for vertex-transitive graphs; chi <= chi_f (1 + ln alpha) (Lovasz)` |
| 430 | `db64cdc7` | `Rule` | `Mycielski Fractional Growth` | `chi_f(M(G)) = chi_f(G) + 1/chi_f(G) (Larsen-Propp-Ullman 1995); chi_f(C5) = 5/2 so chi_f(Groetzsch) = 29/10` |
| 431 | `9afdbc4f` | `Rule` | `Circular Chromatic Number` | `chi_c(G) is the infimum of r such that G has a circular r-colouring; chi_c(K_n) = n, chi_c(C_(2k+1)) = 2 + 1/k, chi_f <= chi_c <= chi and chi = ceil(chi_c) (Vince 1988; Zhu survey)` |
| 432 | `9486f191` | `Rule` | `Acyclic Colouring` | `every planar graph has an acyclic 5-colouring (Borodin 1979, tight), vertex arboricity at most 3 (Chartrand-Kronk) and star chromatic number at most 20 (Albertson-Chappell-Kierstead-Kundgen-Ramamurthi)` |
| 433 | `908e3266` | `Rule` | `Chi-Boundedness` | `a class is chi-bounded if chi <= f(omega) on all induced subgraphs of members; perfect graphs (f(w) = w), circle graphs (Gyarfas) and graphs without odd holes (Scott-Seymour) are chi-bounded; Gyarfas-Sumner conjecture: forbidding any tree gives a chi-bounded class (open); chi is not bounded by a function of omega in general (Mycielski, Tutte)` |
| 434 | `0cfb9817` | `Rule` | `Triangle-Free Colouring Bounds` | `a triangle-free graph of maximum degree Delta has chi <= (1+o(1))*Delta/ln(Delta) (Johansson 1996; sharp constant by Molloy 2019); this matches R(3,t) = Theta(t**2/log t) (Ajtai-Komlos-Szemeredi; Kim) up to constants` |


#### P07.C02 Chromatic Polynomial Theory  (leaves 435..454, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 435 | `5bad3bd3` | `Rule` | `Deletion-Contraction For P` | `P(G,x) = P(G-e,x) - P(G/e,x) and P(edgeless on n vertices) = x**n; hence P(G,x) is a monic polynomial of degree n with integer coefficients (Birkhoff 1912, Whitney 1932; verified for all graphs n <= 6)` |
| 436 | `c3351856` | `Rule` | `Subgraph Expansion Whitney` | `P(G,x) = sum over A subset E of (-1)**\|A\| x**c(A) with c(A) the number of components of (V,A) (verified n <= 6)` |
| 437 | `1eba0339` | `Rule` | `Whitney Broken Circuit Theorem` | `with edges linearly ordered, P(G,x) = sum_i (-1)**i b_i x**(n-i) where b_i counts i-edge subsets containing no broken circuit (a cycle minus its largest edge); every b_i is positive for i <= n-c (verified n <= 6)` |
| 438 | `5fc492e1` | `Rule` | `Coefficient Facts` | `the coefficient of x**(n-1) is -m, of x**(n-2) is C(m,2) - t (t triangles); coefficients alternate in sign from x**c to x**n and the lowest non-zero term is x**c (c components) (all verified n <= 6)` |
| 439 | `5b5ebb0e` | `Rule` | `Chromatic Roots 0 And 1` | `the multiplicity of the root 0 equals the number of components; for connected G the multiplicity of the root 1 equals the number of blocks (all verified n <= 6); chi(G) = min{k : P(G,k) > 0}` |
| 440 | `495cf322` | `Rule` | `Acyclic Orientations Stanley` | `the number of acyclic orientations of G is \|P(G,-1)\| (verified n <= 6) and (-1)**n P(G,-q) equals the number of pairs (acyclic orientation, compatible q-colouring) (verified q = 1, 2, n <= 4); the number with a unique source at a fixed vertex is \|coefficient of x\| (Greene-Zaslavsky, verified)` |
| 441 | `f4a7bb20` | `Rule` | `Coefficient Unimodality Huh` | `the absolute values of the coefficients of P(G,x) form a log-concave and hence unimodal sequence (Read-Hoggar conjecture proved by Huh 2012 and Adiprasito-Huh-Katz 2018); the maximum coefficient is near x**(n/2)` |
| 442 | `55407723` | `Rule` | `Chromatic Roots Real Axis` | `P(G,x) has no roots in (-inf,0), (0,1) and (1,32/27] (Jackson 1993); real chromatic roots are dense in [32/27, inf) (Thomassen 1997); no roots in (1,32/27] is sharp via a family of generalised theta graphs` |
| 443 | `60aea8b8` | `Rule` | `Chromatic Roots Planar And Beraha` | `chromatic roots of planar triangulations accumulate at the Beraha numbers B_n = 4cos**2(pi/n) (B_5 = 2.618 = golden ratio squared); Tutte's golden identity \|P(T,phi+1)\| <= phi**(5-n) for planar triangulations on n vertices (phi the golden ratio); Birkhoff-Lewis: P(G,x) > 0 for real x >= 5 for planar graphs` |
| 444 | `15334eba` | `Rule` | `Chromatic Root Bounds Sokal` | `every complex root z of P(G,x) satisfies \|z\| <= 7.963907*Delta(G) (Sokal 2001; improved constant by Fernandez-Procacci), while chromatic roots of graphs are dense in the whole complex plane (Sokal 2004)` |
| 445 | `8fb4437b` | `Rule` | `Chromatic Equivalence` | `graphs are chromatically equivalent if they have equal polynomials; all trees on n vertices are equivalent; cycles, complete graphs and K_n minus an edge are chromatically unique; Read 1968 asked which polynomials are chromatic (open); the numbers of distinct chromatic polynomials and chromatically unique graphs are in the table below` |
| 446 | `cf0da4dc` | `Rule` | `Chromatic Polynomial Of Joins And Unions` | `P(G1 U G2) = P(G1)P(G2) for disjoint union; gluing at a clique K_r multiplies and divides by P(K_r); gluing at a vertex divides by x (checked on Dutch windmills and two K4 sharing a triangle)` |
| 447 | `565ea206` | `Rule` | `K_n Minus Edge Polynomial` | `P(K_n - e, x) = x(x-1)...(x-n+2)(x-n+2) (verified n = 3..7)` |
| 448 | `bdac193a` | `Rule` | `Chordal Graph Polynomial` | `a chordal graph with a perfect elimination ordering in which vertex v_i has k_i earlier neighbours has P(G,x) = prod_i (x - k_i) (Dirac, checked n <= 7); the converse is false: exhaustive search finds non-chordal graphs on 7 vertices (none on fewer) whose chromatic polynomial splits into integer linear factors` |
| 449 | `34322a3e` | `Rule` | `Tutte Polynomial Definition` | `T(G;x,y) = sum over A subset E of (x-1)**(r(E)-r(A)) (y-1)**(\|A\|-r(A)) with r the rank function; T(G) = T(G-e) + T(G/e) for e neither bridge nor loop, = x*T(G/e) for a bridge, = y*T(G-e) for a loop` |
| 450 | `f5a1d399` | `Rule` | `Tutte Polynomial Of K4` | `T(K_4;x,y) = x**3 + 3x**2 + 2x + 4xy + 2y + 3y**2 + y**3 (checked at 7 points)` |
| 451 | `30d57004` | `Rule` | `Tutte Evaluations` | `T(1,1) = number of spanning trees, T(2,1) = number of forests, T(1,2) = number of connected spanning subgraphs, T(2,2) = 2**m (verified n <= 6), T(2,0) = number of acyclic orientations, T(1,0) = acyclic orientations with unique source, T(0,2) = strongly connected orientations (verified)` |
| 452 | `5c5b2530` | `Rule` | `Chromatic And Flow From Tutte` | `P(G,x) = (-1)**(n-c) x**c T(G;1-x,0) (verified n <= 6) and the flow polynomial F(G,x) = (-1)**(m-n+c) T(G;0,1-x); for a plane graph F(G,x) = P(G*,x)/x with G* the dual` |
| 453 | `a28a9b17` | `Rule` | `Tutte Polynomial Complexity` | `evaluating T at (a,b) is #P-hard unless (a-1)(b-1) = 1 or (a,b) in {(1,1), (-1,-1), (0,-1), (-1,0), (i,-i), (j,j**2), (j**2,j)} with j = exp(2*pi*i/3) (Jaeger-Vertigan-Welsh 1990); it is the Potts model partition function Z = sum_A q**c(A) v**\|A\| with v = e**(beta J) - 1` |
| 454 | `6e8c88fa` | `Rule` | `Potts And Ising Link` | `Z_Potts(G;q,v) = q**c(G) v**(n-c) T(G; 1+q/v, 1+v); q = 2 is the Ising model and q = 3 relates to nowhere-zero Z_3-flows by duality on plane graphs` |


#### P07.C03 Edge, Total, List And Flow Colouring  (leaves 455..471, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 455 | `c1823f8e` | `Rule` | `Vizing Theorem` | `Delta(G) <= chi'(G) <= Delta(G)+1 for every simple graph (Vizing 1964, Gupta 1966); class one graphs have chi' = Delta, class two chi' = Delta+1; the Vizing fan/Kempe-chain proof gives an O(nm) algorithm (Misra-Gries, O(nm) edge colouring with Delta+1 colours)` |
| 456 | `3574cb43` | `Rule` | `Vizing Multigraph Bound And Shannon` | `chi'(G) <= Delta + mu for multiplicity mu (Vizing); Shannon: chi'(G) <= floor(3*Delta/2) for multigraphs` |
| 457 | `b1be3797` | `Rule` | `Class Two Counts` | `the numbers of connected class-two graphs on n = 2..7 vertices are 0, 1, 0, 4, 3, 32 (computed); a graph with Delta = 2 is class one iff it has no odd cycle component; every regular graph of odd order is class two (verified)` |
| 458 | `2bdcffa3` | `Rule` | `Overfull Graphs` | `if m > Delta*floor(n/2) the graph is class two (verified n <= 7); the Chetwynd-Hilton conjecture says dense graphs (Delta > n/3) are class two iff they contain an overfull subgraph of the same maximum degree` |
| 459 | `81a34a56` | `Rule` | `Vizing Planar Graph Conjecture` | `planar graphs with Delta >= 6 are class one (Sanders-Zhao: Delta >= 7); Delta = 6 open; for Delta = 2..5 class two planar graphs exist` |
| 460 | `786bbea0` | `Rule` | `Chromatic Index Of Complete Graphs` | `chi'(K_n) = n-1 for even n and n for odd n (verified n <= 8); chi'(K_{a,b}) = max(a,b) (Konig)` |
| 461 | `670c5a58` | `Rule` | `Goldberg-Seymour Theorem` | `chi'(G) <= max(Delta+1, ceil(chi'_f(G))) for multigraphs, the fractional chromatic index bound (Chen-Jing-Zang 2019, solving the Goldberg-Seymour conjecture); chi'_f(G) = max(Delta, max_H m(H)/floor(\|V(H)\|/2))` |
| 462 | `13447ed8` | `Rule` | `Edge Colouring Of Cubic Graphs` | `a bridgeless cubic graph is class one iff it has a nowhere-zero 4-flow; Petersen graph is class two (chi' = 4 computed) and the smallest snark; a snark is a bridgeless cubic graph with girth >= 5, cyclic edge-connectivity >= 4 and chi' = 4: Petersen (10 vertices), the two Blanusa snarks (18), flower snark J5 (20)` |
| 463 | `7f377aa5` | `Rule` | `Tait Equivalence` | `the Four Colour Theorem is equivalent to every bridgeless planar cubic graph being 3-edge-colourable (Tait 1880)` |
| 464 | `a3c65287` | `Rule` | `Total Colouring Conjecture` | `chi''(G) <= Delta + 2 (Behzad-Vizing); true for Delta <= 5 (Kostochka), for Delta large chi'' <= Delta + 10**26 (Molloy-Reed); chi''(K_n) = n for odd n and n+1 for even n` |
| 465 | `240059e4` | `Rule` | `List Colouring Basics` | `the list chromatic number ch(G) >= chi(G); ch(K_{3,3}) = 3 > chi = 2; ch(K_{n,n}) = (1+o(1)) log_2 n and Alon: ch(G) >= (1/2 - o(1)) log_2 d for every graph of average degree d; Erdos-Rubin-Taylor: a connected graph is 2-choosable iff its core (repeatedly delete leaves) is K_1, an even cycle or theta_{2,2,2m}` |
| 466 | `7e9df415` | `Rule` | `Alon-Tarsi Theorem` | `if G has an orientation with out-degrees d+(v) < k for all v in which the numbers of even and odd Eulerian subgraphs differ then G is k-choosable (Alon-Tarsi 1992); consequently every planar bipartite graph is 3-choosable` |
| 467 | `db29ed1c` | `Rule` | `Galvin Theorem` | `ch'(G) = chi'(G) for bipartite multigraphs (Galvin 1995); the list colouring conjecture ch'(G) = chi'(G) for all graphs is open (Vizing, Gupta, Albertson-Collins)` |
| 468 | `edbe8889` | `Rule` | `Kernel-Perfect Orientation Criterion` | `if G has an orientation in which every induced subdigraph has a kernel and \|L(v)\| > d+(v) for all v then G is L-colourable (Bondy-Boppana-Siegel); Galvin's theorem uses it, Thomassen's 5-choosability proof uses an outer-cycle induction instead` |
| 469 | `f30acc13` | `Rule` | `Nowhere-Zero Flows` | `G has a nowhere-zero k-flow iff F(G,k) > 0; Jaeger: every bridgeless graph has a nowhere-zero 8-flow, Seymour: 6-flow (Seymour 1981); Tutte 5-flow conjecture (open), 4-flow conjecture (a bridgeless graph with no Petersen minor has a 4-flow; Robertson-Sanders-Seymour-Thomas), 3-flow conjecture (4-edge-connected graphs have a 3-flow; Lovasz-Thomassen-Wu-Zhang: 6-edge-connected suffice)` |
| 470 | `5f230fd6` | `Rule` | `Planar Duality Colouring-Flow` | `a plane graph G is k-colourable iff its dual G* has a nowhere-zero k-flow; hence the Four Colour Theorem equals the 4-flow property of bridgeless planar graphs; the Petersen graph has no nowhere-zero 4-flow (it is not 3-edge-colourable)` |
| 471 | `835963ba` | `Rule` | `Chromatic Polynomial Of Petersen Graph` | `P(x) = x(x-1)(x-2)(x**7-12x**6+67x**5-230x**4+529x**3-814x**2+775x-352) (computed); P(2) = 0 and P(3) = 120 > 0 so chi = 3, while the Petersen graph has no 3-edge-colouring (chi' = 4)` |


#### P07.C04 Chromatic Polynomial Counts From Exhaustive Enumeration  (leaves 472..474, 3 leaves)

| ord | key | kind | expression | values for n = 1, 2, ..., 8 (computed with the exact chromatic polynomial) |
|---:|:---|:---|:---|:---|
| | | | **Chromatic equivalence classes** | |
| 472 | `30e382e0` | `Row` | `number of distinct chromatic polynomials` | `1, 2, 4, 9, 23, 73, 304, 1954` |
| 473 | `7c69e87e` | `Row` | `number of chromatically unique graphs (no other graph shares the polynomial)` | `1, 2, 4, 7, 16, 41, 139, 704` |
| | | | **Edge colouring classes** | |
| 474 | `1263fcdd` | `Row` | `connected class-two graphs (chi' = Delta + 1), n = 2..7` | `0, 1, 0, 4, 3, 32` |


### Part P08 — PLANARITY, SURFACES, MINORS AND TREEWIDTH  (leaves 475..527)


#### P08.C01 Planar Graphs: Characterisations And Counts  (leaves 475..493, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 475 | `27b17af4` | `Rule` | `Euler Formula` | `for a connected plane graph n - m + f = 2; for c components n - m + f = 1 + c; the face count is f = m - n + 2` |
| 476 | `c6937b99` | `Rule` | `Planar Edge Bounds` | `a simple planar graph with n >= 3 has m <= 3n - 6, with equality iff it is a triangulation; with girth g, m <= g(n-2)/(g-2); a planar bipartite graph has m <= 2n - 4 (all verified on every planar graph n <= 7)` |
| 477 | `384ce803` | `Rule` | `Planar Degree Bound` | `every simple planar graph has a vertex of degree at most 5 so is 5-degenerate and 6-colourable by greedy colouring; outerplanar graphs have a vertex of degree at most 2 and m <= 2n - 3` |
| 478 | `b01a4949` | `Rule` | `Kuratowski Theorem` | `a graph is planar iff it contains no subdivision of K5 or K_{3,3} (Kuratowski 1930)` |
| 479 | `03119391` | `Rule` | `Wagner Theorem` | `a graph is planar iff it has no K5 or K_{3,3} minor (Wagner 1937); independent computation of planarity by the Demoucron-Malgrange-Pertuiset algorithm and by K5/K_{3,3} minor search agrees on all graphs n <= 7 (counts 1, 2, 4, 11, 33, 142, 822, 6966, 79853 for n = 1..9)` |
| 480 | `3af0ac03` | `Rule` | `Fary Theorem` | `every simple planar graph has a straight-line embedding (Fary, Wagner, Stein 1948); Tutte spring embedding of a 3-connected planar graph with a convex outer face is planar and convex (Tutte 1963)` |
| 481 | `478a47c1` | `Rule` | `Whitney Uniqueness` | `a 3-connected planar graph has a unique embedding on the sphere up to reflection (Whitney 1932); embeddings of 2-connected planar graphs are related by flips of 2-cuts (SPQR trees count them)` |
| 482 | `c9694cbd` | `Rule` | `Steinitz Theorem` | `a graph is the skeleton of a convex 3-polytope iff it is planar and 3-connected (Steinitz 1922); there are 1, 2, 7, 34, 257, 2606 polyhedral graphs with 4 to 9 vertices (n <= 8 recomputed from the enumeration with the planarity test and connectivity; n = 9 quoted from A002840)` |
| 483 | `29b9a913` | `Rule` | `Planar Dual` | `every connected plane graph G has a dual G* with n* = f, m* = m, f* = n and G** = G; cycles of G correspond to bonds of G*, spanning trees to complements of spanning trees of G*; wheels and K4 are self-dual` |
| 484 | `f05f680c` | `Rule` | `Planar Drawing Grid Size` | `every planar graph with n >= 3 vertices has a straight-line drawing on the (n-2) x (n-2) grid (Schnyder 1990; de Fraysseix-Pach-Pollack 1990 used (2n-4) x (n-2)); Schnyder woods decompose the edges of a triangulation into three trees` |
| 485 | `1c3f9758` | `Rule` | `Planar Separator Theorem` | `every planar graph on n vertices has a vertex set S of at most sqrt(8n) = 2*sqrt(2)*sqrt(n) vertices whose removal leaves components with at most 2n/3 vertices each (Lipton-Tarjan 1979; Miller gives a simple cycle separator of size sqrt(8n) for triangulations); the constant 2/3 can be replaced by any number in (1/2, 1)` |
| 486 | `39f33e35` | `Rule` | `Planarity Algorithms` | `Demoucron-Malgrange-Pertuiset O(n**2) (implemented and checked), Hopcroft-Tarjan path addition O(n) (1974), left-right planarity test (de Fraysseix-Rosenstiehl) O(n), Boyer-Myrvold edge addition O(n) which also extracts Kuratowski subgraphs` |
| 487 | `11115f8d` | `Rule` | `Planar Graph Isomorphism` | `testable in linear time (Hopcroft-Wong 1974) via the SPQR tree and canonical embeddings of 3-connected components` |
| 488 | `ded20c4a` | `Rule` | `Maximal Planar Graph Counts` | `the numbers of triangulations with n vertices are 1, 1, 1, 2, 5, 14, 50, 233, 1249 for n = 3..11 (A000109; n <= 8 recomputed with the planarity test); each triangulation with n >= 4 is 3-connected` |
| 489 | `a336df55` | `Rule` | `Outerplanar Graphs` | `a graph is outerplanar iff it has no K4 or K_{2,3} minor iff G + K_1 is planar (verified by counting 1, 2, 4, 10, 25, 80, 277, 1150 for n = 1..8 via the apex criterion); outerplanar graphs are 3-colourable, 2-degenerate and have at most 2n-3 edges` |
| 490 | `42ba2b45` | `Rule` | `Series-Parallel Graphs` | `K4-minor-free graphs have treewidth at most 2 and at most 2n-3 edges; they are obtained from K2 by series and parallel compositions; counts of graphs of treewidth at most 2: 1, 2, 4, 10, 27, 92, 360, 1715 for n = 1..8` |
| 491 | `0fe3c8c9` | `Rule` | `K5-Minor-Free Edge Bound` | `every K5-minor-free graph has at most 3n-6 edges (Wagner 1937/Mader); every K_{3,3}-minor-free graph has at most 3n-5 edges; every K4-minor-free graph has at most 2n-3 edges (Dirac)` |
| 492 | `b482d4bc` | `Rule` | `Planar Triangulation Hamiltonicity` | `every 4-connected planar triangulation is Hamiltonian (Whitney 1931); there are non-Hamiltonian triangulations such as the Goldner-Harary graph (11 vertices, 27 edges)` |
| 493 | `cf1e8463` | `Rule` | `Planar Graph Colouring Summary` | `4-colourable (Appel-Haken), 5-choosable (Thomassen), triangle-free implies 3-colourable (Groetzsch), girth 5 implies 3-choosable (Thomassen), acyclic 5-colourable (Borodin)` |


#### P08.C02 Surfaces, Genus And Crossing Numbers  (leaves 494..508, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 494 | `807ce08e` | `Rule` | `Euler Characteristic Of Surfaces` | `the sphere has chi = 2, torus 0, projective plane 1, Klein bottle 0; orientable surface of genus g has chi = 2-2g and non-orientable of genus k has chi = 2-k; a cellular embedding satisfies n - m + f = chi` |
| 495 | `8f3be5c9` | `Rule` | `Genus Of Complete Graphs Ringel-Youngs` | `gamma(K_n) = ceil((n-3)(n-4)/12) for n >= 3, giving 1, 1, 1, 2, 3, 4, 5, 6 for n = 5..12 (Ringel-Youngs 1968, the Heawood conjecture); K7 triangulates the torus` |
| 496 | `03be73f7` | `Rule` | `Genus Of Complete Bipartite Graphs Ringel` | `gamma(K_{m,n}) = ceil((m-2)(n-2)/4); K_{3,3} and K_{4,4} are toroidal and K_{5,5} has genus 3` |
| 497 | `8767b4e8` | `Rule` | `Genus Of Hypercubes` | `gamma(Q_d) = 1 + (d-4)*2**(d-3) for d >= 2 (Ringel, Beineke-Harary); Q4 is toroidal (genus 1) and Q5 has genus 5` |
| 498 | `362f3ce8` | `Rule` | `Genus Of Named Graphs` | `Petersen graph genus 1 (not planar, embeds in the torus), Heawood graph genus 1 (7 hexagonal faces), Moebius-Kantor graph genus 1, Pappus graph genus 1, Tutte-Coxeter graph genus 4` |
| 499 | `a545a0c2` | `Rule` | `Genus Additivity Battle-Harary-Kodama-Youngs` | `the genus of a graph is the sum of the genera of its blocks; genus computation is NP-hard (Thomassen 1989) but fixed-parameter tractable (Mohar, Kawarabayashi-Mohar-Reed linear time for fixed g)` |
| 500 | `0d875993` | `Rule` | `Forbidden Minors For Surfaces` | `the projective plane has exactly 35 minor-minimal obstructions (Archdeacon 1981); the torus has at least 17523 known obstructions (Myrvold-Woodcock 2018) and the complete list is open` |
| 501 | `8b6400d2` | `Rule` | `Heawood Number Of A Surface` | `the maximum chromatic number of graphs embeddable in the orientable surface of genus g >= 1 is floor((7 + sqrt(1+48g))/2) (Ringel-Youngs), e.g. 7 on the torus and 8 on the double torus` |
| 502 | `96fb0f07` | `Rule` | `Crossing Number Basics` | `cr(G) is the minimum number of crossings in a drawing; cr(K5) = cr(K_{3,3}) = 1, cr(Petersen) = 2, cr(Heawood) = 3, cr(K6) = 3, cr(K7) = 9, cr(K8) = 18, cr(K9) = 36, cr(K10) = 60` |
| 503 | `784fcbcf` | `Rule` | `Guy Conjecture And Complete Graphs` | `cr(K_n) <= Z(n) = (1/4) floor(n/2) floor((n-1)/2) floor((n-2)/2) floor((n-3)/2) with 1, 3, 9, 18, 36, 60, 100, 150 for n = 5..12 (formula checked), equality proven for n <= 12 (Pan-Richter 2007 for n = 11, 12), open for n >= 13` |
| 504 | `2ef4993d` | `Rule` | `Zarankiewicz Crossing Conjecture` | `cr(K_{m,n}) = floor(m/2) floor((m-1)/2) floor(n/2) floor((n-1)/2) is proven for min(m,n) <= 6 (Kleitman 1970) and for K_{7,n}, K_{8,n} with n <= 10 (Woodall); cr(K_{3,n}) = floor(n/2) floor((n-1)/2)` |
| 505 | `130cbfb3` | `Rule` | `Crossing Number Inequality` | `for a graph with m >= 4n edges cr(G) >= m**3/(64 n**2) (Ajtai-Chvatal-Newborn-Szemeredi, Leighton); the constant 1/64 was improved to 1/31.1 (Pach-Radoicic-Tardos-Toth); it yields the Szemeredi-Trotter incidence bound I(P,L) = O((\|P\|\|L\|)**(2/3) + \|P\| + \|L\|)` |
| 506 | `6bdfea76` | `Rule` | `Rectilinear Crossing Number` | `the straight-line crossing number cr-bar(K_n) equals cr(K_n) for n <= 7 and cr-bar(K_8) = 19 > 18 = cr(K_8); cr-bar(K_9) = 36, cr-bar(K_10) = 62, cr-bar(K_11) = 102 (cr(K_10) = 60)` |
| 507 | `cf1ae65f` | `Rule` | `Thickness And Skewness` | `the thickness of K_n is floor((n+7)/6) except n = 9, 10 where it is 3 (Alekseev-Gonchakov, Beineke-Harary); planar graphs have arboricity at most 3; skewness measures edges whose removal gives a planar graph` |
| 508 | `873151e5` | `Rule` | `Book Embedding` | `a planar graph has page number at most 2 iff it is subhamiltonian (Bernhart-Kainen); every planar graph has page number at most 4 (Yannakakis 1989) and four pages are necessary for some planar graphs (Bekos et al. 2020)` |


#### P08.C03 Graph Minors, Excluded Minors And Treewidth  (leaves 509..527, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 509 | `343eb826` | `Rule` | `Minor Relation` | `H is a minor of G if H is obtained from a subgraph of G by contracting edges; the minor order is a partial order on isomorphism classes of finite graphs` |
| 510 | `55c70c16` | `Rule` | `Robertson-Seymour Theorem` | `finite graphs are well-quasi-ordered by the minor relation: every infinite set of graphs contains two graphs one a minor of the other (Robertson-Seymour, Graph Minors I-XX, 1983-2004, over 500 pages); equivalently every minor-closed family has a finite set of excluded minors` |
| 511 | `0dd3a7e8` | `Rule` | `Kruskal Tree Theorem` | `finite trees are well-quasi-ordered by topological embedding (Kruskal 1960, Tarkowski; conjectured by Vazsonyi 1937); the Robertson-Seymour theorem is not provable in the system Pi^1_1-CA_0 (Friedman-Robertson-Seymour 1987)` |
| 512 | `15c95ff7` | `Rule` | `Minor Testing Algorithm` | `for fixed H, whether H is a minor of G is decidable in O(n**3) (Robertson-Seymour), improved to O(n**2) (Kawarabayashi-Kobayashi-Reed) and almost-linear (Korhonen-Pilipczuk-Stamoulis 2024); hence every minor-closed property is decidable in quadratic time, but the finite obstruction sets are non-constructively known` |
| 513 | `0989321b` | `Rule` | `Excluded Minors Of Small Families` | `forests exclude K3; outerplanar graphs exclude K4 and K_{2,3}; series-parallel graphs (treewidth <= 2) exclude K4; planar graphs exclude K5 and K_{3,3}; linklessly embeddable graphs exclude the seven graphs of the Petersen family (K6, K_{3,3,1}, Petersen and four more; Robertson-Seymour-Thomas 1995); graphs of treewidth <= 3 exclude K5, the octahedron, the Wagner graph V8 and the pentagonal prism` |
| 514 | `c68817e0` | `Rule` | `Treewidth Excluded Minors Checked` | `K5, K_{2,2,2}, V8 and C5 box K2 each have treewidth 4 and every single edge deletion, edge contraction and vertex deletion drops it to at most 3 (machine-verified); K4 for treewidth 2 and K3 for treewidth 1 are minor-minimal as well` |
| 515 | `10976368` | `Rule` | `Tree Decomposition` | `a pair (T, bags) with each vertex in a connected subtree of bags and each edge inside some bag; width = max bag size - 1; tw(G) = minimum width (Robertson-Seymour; also partial k-trees, Arnborg-Proskurowski, and chordal completions with clique size tw+1)` |
| 516 | `6f482f54` | `Rule` | `Treewidth Values Of Standard Graphs` | `tw(tree) = 1, tw(C_n) = 2, tw(K_n) = n-1, tw(K_{m,n}) = min(m,n), tw(k x k grid) = k, tw(Petersen) = 4, tw(Q3) = 3, tw(Q4) = 6, tw(wheel W_n) = 3, tw(Wagner graph) = 4 (all computed by subset dynamic programming; grid up to 4 x 4)` |
| 517 | `cd76ee20` | `Rule` | `Treewidth Brambles Seymour-Thomas` | `tw(G) + 1 equals the maximum order of a bramble (a set of pairwise touching connected subgraphs, order = minimum hitting set size); equivalently the maximum order of a haven (cops and robber game: tw+1 cops needed)` |
| 518 | `5a1508ea` | `Rule` | `Treewidth Bounds` | `tw(G) <= pw(G) = O(tw(G) log n); tw(G) >= h(G)-1 for the Hadwiger number h; tw(G) >= delta(G) and more strongly tw(G) >= max over minors H of delta(H) (contraction degeneracy); tw(G) <= n - alpha(G); a planar graph on n vertices has treewidth at most 3.182*sqrt(n) (Fomin-Thilikos)` |
| 519 | `07a74e8d` | `Rule` | `Treewidth Algorithms` | `deciding tw <= k is NP-complete (Arnborg-Corneil-Proskurowski 1987); Bodlaender 1996 gives 2**(O(k**3)) n, Korhonen-Lokshtanov 2023 gives k**O(k**2) n**4; a 2-approximation in 2**O(k) n (Korhonen 2021); Feige-Hajiaghayi-Lee polynomial O(sqrt(log tw)) approximation; exact O*(1.7347**n) (Fomin-Villanger 2012); the min-degree elimination width is never below the exact treewidth (verified n <= 7)` |
| 520 | `313b88f1` | `Rule` | `Courcelle Theorem` | `every graph property expressible in monadic second-order logic MSO2 can be decided in time f(tw, \|phi\|)*n on graphs of treewidth tw (Courcelle 1990, Arnborg-Lagergren-Seese); the function f is a tower of exponentials in the formula size in the worst case (Frick-Grohe), and there are no elementary bounds unless P = NP` |
| 521 | `573203d9` | `Rule` | `Treewidth DP Complexity Table` | `maximum independent set, vertex cover, dominating set and 3-colouring solve in 2**tw n, 2**tw n, 3**tw n and 3**tw n; Hamiltonian cycle in (2+sqrt2)**tw n (Cygan-Nederlof-Pilipczuk-Pilipczuk-van Rooij-Wojtaszczyk with cut and count); these are optimal under the Strong Exponential Time Hypothesis (Lokshtanov-Marx-Saurabh)` |
| 522 | `3b567366` | `Rule` | `Grid Minor Theorem` | `every graph of treewidth at least f(r) has an r x r grid minor (Robertson-Seymour 1986); f is polynomial (Chekuri-Chuzhoy 2014; best known O(r**9 polylog r) by Chuzhoy-Tan 2019); for planar graphs tw >= 9r/2 suffices (Gu-Tamaki 2012) and for graphs excluding a fixed minor f is linear` |
| 523 | `a00395e3` | `Rule` | `Pathwidth Cliquewidth Rankwidth` | `pathwidth of trees is O(log n); cliquewidth cw(G) <= 3*2**(tw-1) and rankwidth rw <= cw <= 2**(rw+1) - 1 (Oum-Seymour); MSO1 problems are FPT in cliquewidth (Courcelle-Makowsky-Rotics) while NP-hard deciding cliquewidth (Fellows et al.)` |
| 524 | `10025798` | `Rule` | `Treedepth And Bandwidth` | `treedepth td(G) >= pw(G)+1 and a path in G has fewer than 2**td vertices; bandwidth b(G) >= pw(G) and computing bandwidth is NP-hard even on caterpillars with hair length 3 (Monien)` |
| 525 | `a0734b08` | `Rule` | `Hadwiger Number Bounds` | `planar graphs have Hadwiger number at most 4; K_t-minor-free graphs have at most (alpha+o(1))*t*sqrt(ln t)*n edges with alpha = 0.319... (Kostochka, Thomason), sharp up to the constant by random graphs` |
| 526 | `730c900b` | `Rule` | `Graph Minor Structure Theorem` | `every graph excluding a fixed minor H is built by clique-sums from graphs that are almost embeddable in a surface of bounded genus after removing a bounded number of apex vertices and attaching bounded-width vortices (Robertson-Seymour, Graph Minors XVI-XVII)` |
| 527 | `f20f8018` | `Rule` | `Planar Treewidth And Separators` | `planar graphs have treewidth O(sqrt n); planar graphs of radius r have treewidth at most 3r (Robertson-Seymour); Baker's technique gives a PTAS for independent set and dominating set on planar graphs in 2**O(1/eps) n time` |


### Part P09 — EXTREMAL GRAPH THEORY, RAMSEY NUMBERS AND REGULARITY  (leaves 528..565)


#### P09.C01 Turan-Type Extremal Results  (leaves 528..546, 19 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 528 | `df66f4f0` | `Rule` | `Mantel Theorem` | `a triangle-free graph on n vertices has at most floor(n**2/4) edges with equality only for K_{floor(n/2),ceil(n/2)} (verified n <= 11 by search over complete bipartite graphs and n <= 8 exhaustively)` |
| 529 | `6abde549` | `Rule` | `Turan Theorem` | `ex(n,K_(r+1)) = e(T_r(n)) = (1-1/r) n**2/2 - s(r-s)/(2r) with s = n mod r, uniquely attained by the Turan graph T_r(n) (verified for all graphs n <= 8, r = 2..4)` |
| 530 | `3a7812f8` | `Rule` | `Erdos-Stone-Simonovits Theorem` | `ex(n,H) = (1 - 1/(chi(H)-1) + o(1)) C(n,2); the Turan density of H is pi(H) = 1 - 1/(chi(H)-1), so non-bipartite H have positive density and bipartite H have ex(n,H) = o(n**2)` |
| 531 | `e23043b7` | `Rule` | `Erdos-Simonovits Stability` | `a K_(r+1)-free graph with e(T_r(n)) - o(n**2) edges differs from T_r(n) in o(n**2) edges; Andrasfai-Erdos-Sos: a K_(r+1)-free graph with minimum degree > (3r-4)n/(3r-1) is r-partite` |
| 532 | `dd2d6004` | `Rule` | `Kovari-Sos-Turan Theorem` | `ex(n,K_{s,t}) <= (1/2)(t-1)**(1/s) n**(2-1/s) + (1/2)(s-1) n for s <= t; matched for K_{2,t} and K_{3,3}: ex(n,K_{2,2}) = (1/2 + o(1)) n**(3/2) and ex(n,K_{3,3}) = (1/2 + o(1)) n**(5/3) (Brown 1966)` |
| 533 | `714112db` | `Rule` | `Extremal Number Of The Four-Cycle` | `ex(n,C4) = 1, 3, 4, 6, 7, 9, 11 for n = 2..8 (A006855, exhaustive search) and ex(q**2+q+1, C4) = q(q+1)**2/2 for prime powers q (Erdos-Renyi-Sos, Brown, Furedi; polarity graph of PG(2,q)); q = 2 gives 9 at n = 7 (the Fano polarity graph)` |
| 534 | `2676dab8` | `Rule` | `Zarankiewicz Problem` | `z(n;2) = maximum ones in an n x n 0-1 matrix without a 2 x 2 all-ones submatrix = 1, 3, 6, 9, 12, 16, 21 for n = 1..7 (A001197; n <= 6 by exhaustive search, z(7) = 21 is the Fano incidence matrix) and z(q**2+q+1; 2) = (q+1)(q**2+q+1)` |
| 535 | `b54410fa` | `Rule` | `Even Cycles Bondy-Simonovits` | `ex(n,C_(2k)) = O(n**(1+1/k)) (Bondy-Simonovits 1974); matching lower bounds known only for k = 2, 3, 5; ex(n,C_(2k+1)) = floor(n**2/4) for large n (Erdos-Simonovits, Bollobas)` |
| 536 | `8b4e53d0` | `Rule` | `Moore Bound For Irregular Graphs` | `a graph with average degree d >= 2 and girth g has at least n_0(d,g) vertices where n_0 is the Moore bound for d-regular graphs (Alon-Hoory-Linial 2002); Bondy-Simonovits: more than 100k*n**(1+1/k) edges force a cycle of length 2k` |
| 537 | `9220131e` | `Rule` | `Erdos-Gallai Path Theorem Extremal` | `a graph with no path of k edges has at most (k-1)n/2 edges (equality for disjoint K_k, checked n <= 8); the Erdos-Sos conjecture ex(n,T) <= (k-1)n/2 for every tree T with k edges is open (announced for large k by Ajtai-Komlos-Simonovits-Szemeredi)` |
| 538 | `89d6cd3f` | `Rule` | `Rademacher Theorem` | `a graph with floor(n**2/4)+1 edges has at least floor(n/2) triangles (verified n = 3..8); Lovasz-Simonovits determine the minimum number of triangles for all edge counts up to n**2/4 + n/2` |
| 539 | `fdd88f8f` | `Rule` | `Triangle Count Inequalities` | `t <= (sqrt 2/3) m**(3/2) (Kruskal-Katona, Rivin), t >= m(4m-n**2)/(3n) (Moon-Moser, Goodman) and t <= (1/3) sum_v C(d_v,2); all verified for every graph n <= 8; t = tr(A**3)/6 = (sum lambda_i**3)/6` |
| 540 | `595e405c` | `Rule` | `Goodman Theorem` | `in any 2-colouring of the edges of K_n the number of monochromatic triangles is C(n,3) - (1/2) sum_v d_v(n-1-d_v) >= n(n-2)(n-4)/24 for even n; minima 0, 0, 0, 2, 4, 8 for n = 3..8 (all graphs n <= 8 checked)` |
| 541 | `86e356ce` | `Rule` | `Razborov Flag Algebra Triangle Density` | `the minimum density g_3(rho) of triangles among graphs of edge density rho is attained by complete multipartite graphs with all parts equal except one smaller part, giving a concave scalloped curve between the Turan densities 1-1/r (Razborov 2008, flag algebras)` |
| 542 | `3d9c3d0b` | `Rule` | `Sidorenko Conjecture` | `for every bipartite graph H the number of homomorphisms from H into G is at least n**v(H) p**e(H) with p the edge density (open; true for trees, even cycles, hypercubes, K_{s,t}, and graphs with a dominating vertex)` |
| 543 | `d7469b9b` | `Rule` | `Erdos-Faber-Lovasz Conjecture` | `the union of n edge-disjoint copies of K_n, any two sharing at most one vertex, has chromatic number n (proved for large n by Kang-Kelly-Kuhn-Methuku-Osthus 2021)` |
| 544 | `2d9a03d6` | `Rule` | `Erdos-Posa Theorem` | `a graph without k vertex-disjoint cycles has a feedback vertex set of size O(k log k) (Erdos-Posa 1965); this is tight and the analogous statement fails for odd cycles in general` |
| 545 | `2b4f38aa` | `Rule` | `Moore Bound For Girth Five` | `n >= d**2 + 1 for d-regular graphs of girth 5 with equality for the Moore graphs C5, Petersen, Hoffman-Singleton (and possibly a 57-regular graph on 3250 vertices)` |
| 546 | `07a82aa6` | `Rule` | `Brown-Erdos-Sos And Ruzsa-Szemeredi (6,3)` | `any graph on n vertices in which every edge lies in exactly one triangle has o(n**2) edges (Ruzsa-Szemeredi 1978); constructions from Behrend sets give n**2/e**(O(sqrt(log n))) edges; implies Roth's theorem on 3-term progressions` |


#### P09.C02 Ramsey Numbers Of Graphs (Small Values; Theory In The Combinatorics Catalogue)  (leaves 547..555, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 547 | `43419b22` | `Rule` | `Ramsey Number Definition` | `R(s,t) is the smallest n such that every graph on n vertices has a clique of size s or an independent set of size t; R(s,t) = R(t,s) and R(s,2) = s` |
| 548 | `939a7d08` | `Rule` | `Classical Ramsey Bounds` | `R(s,t) <= R(s-1,t) + R(s,t-1) <= C(s+t-2,s-1); Erdos probabilistic lower bound R(k,k) > 2**(k/2); Campos-Griffiths-Morris-Sahasrabudhe: R(k,k) <= (4-epsilon)**k and Gupta-Ndiaye-Norin-Wei: R(k,k) <= 3.8**(k+o(k))` |
| 549 | `f673f3f5` | `Rule` | `R(3,3) Equals 6` | `every graph on 6 vertices contains a triangle or an independent triple (every 2-colouring of the 15 edges of K6 has a monochromatic triangle, exhaustive check) while the pentagon C5 on 5 vertices avoids both` |
| 550 | `4fd55141` | `Rule` | `R(3,4) Equals 9` | `the Wagner graph (circulant 8; 1, 4) is triangle-free with independence number 3, and an exhaustive extension search finds 2, 3, 6, 9, 15, 9, 3, 0 triangle-free graphs with alpha <= 3 on 2..9 vertices (three on 8 vertices, none on 9)` |
| 551 | `7d033e0d` | `Rule` | `Small Ramsey Table` | `R(3,3) = 6, R(3,4) = 9, R(3,5) = 14, R(3,6) = 18, R(3,7) = 23, R(3,8) = 28, R(3,9) = 36, R(4,4) = 18, R(4,5) = 25; R(3,10) lies in [40, 41]; R(5,5) lies in [43, 46] (Angeltveit-McKay 2024)` |
| 552 | `d76337c5` | `Rule` | `Ramsey Lower Bound Constructions` | `the circulant on 13 vertices with connections {1,5} is triangle-free with alpha = 4 (so R(3,5) >= 14, computed); the Paley graph on 17 vertices has omega = alpha = 3 (so R(4,4) >= 18, computed)` |
| 553 | `9733e0d8` | `Rule` | `Ramsey Numbers Of Trees And Cycles` | `R(T_n,K_m) = (n-1)(m-1)+1 for a tree T_n on n vertices (Chvatal 1977); R(C_n,C_n) = 2n-1 for odd n >= 5 and 3n/2-1 for even n >= 6 (Bondy-Erdos, Rosta, Faudree-Schelp); R(K_{1,n},K_{1,m}) = n+m-epsilon with epsilon = 1 if both n and m are even and 0 otherwise` |
| 554 | `c38116d8` | `Rule` | `Asymptotic Off-Diagonal Ramsey` | `(1/4 + o(1)) t**2/ln t <= R(3,t) <= (1 + o(1)) t**2/ln t (Bohman-Keevash and Fiz Pontiveros-Griffiths-Morris lower; Shearer, Ajtai-Komlos-Szemeredi upper) and R(4,t) = Omega(t**3/log**4 t) (Mattheus-Verstraete 2023)` |
| 555 | `4d1527fd` | `Rule` | `Erdos-Hajnal Conjecture` | `for every graph H there is epsilon > 0 such that every H-free graph on n vertices has a clique or independent set of size n**epsilon (open); true for H = P4 (cographs) and for graphs obtained from smaller solved cases by substitution; the general bound is exp(c*sqrt(log n)) (Erdos-Hajnal 1989)` |


#### P09.C03 Regularity Lemma And Quasirandomness  (leaves 556..565, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 556 | `fff8ae35` | `Rule` | `Szemeredi Regularity Lemma` | `for every epsilon > 0 and m there is M such that every large graph has a partition into k parts (m <= k <= M) of near equal size in which all but at most epsilon k**2 pairs are epsilon-regular (for X,Y with density d(X,Y) and every X',Y' with sizes >= epsilon \|X\|,\|Y\|: \|d(X',Y') - d(X,Y)\| <= epsilon); M must be a tower of height poly(1/epsilon) (Gowers 1997)` |
| 557 | `6543ed62` | `Rule` | `Graph Counting Lemma` | `in epsilon-regular triples of densities d_12, d_13, d_23 the number of triangles is (d_12 d_13 d_23 + O(epsilon)) \|V_1\|\|V_2\|\|V_3\|, and likewise for any fixed H` |
| 558 | `9b37ca51` | `Rule` | `Triangle Removal Lemma` | `for every epsilon there is delta such that a graph on n vertices with at most delta n**3 triangles can be made triangle-free by deleting epsilon n**2 edges (Ruzsa-Szemeredi); delta is only tower-type for general proofs and Fox's bound gives a tower of height log(1/epsilon)` |
| 559 | `c3f2fe6a` | `Rule` | `Roth Theorem From Triangle Removal` | `every subset of [N] of positive density contains a 3-term arithmetic progression; follows from the triangle removal lemma via the tripartite graph on x, x+a, x+2a (Ruzsa-Szemeredi)` |
| 560 | `749e8b65` | `Rule` | `Quasirandom Graphs Chung-Graham-Wilson` | `the following are equivalent for graph sequences with density 1/2: every large set S has about \|S\|**2/4 internal edges, the number of 4-cycles is about n**4/16, the second eigenvalue of the adjacency matrix is o(n), and the codegree of most pairs is n/4 (CGW 1989)` |
| 561 | `15d51caf` | `Rule` | `Graphons And Graph Limits: a graphon is a symmetric measurable W: [0,1]**2` | `[0,1]; a graph sequence converges if all homomorphism densities t(F,G_n) converge (Lovasz-Szegedy 2006); the cut norm and cut distance metrise convergence and the space of graphons is compact (Lovasz-Szegedy via regularity)` |
| 562 | `d24f2ac8` | `Rule` | `Expander Mixing Lemma` | `in a d-regular graph with second largest absolute adjacency eigenvalue lambda and any vertex sets S,T the edge count satisfies \|e(S,T) - d\|S\|\|T\|/n\| <= lambda*sqrt(\|S\|\|T\|); Alon-Boppana: lambda_2 >= 2*sqrt(d-1) - o(1); Ramanujan graphs have lambda <= 2*sqrt(d-1)` |
| 563 | `9d4bf50f` | `Rule` | `Ramanujan Graph Examples` | `Petersen (nontrivial eigenvalues 1, -2 with 2 <= 2 sqrt 2 = 2.83), Clebsch (1, -3 with 3 <= 4), Hoffman-Singleton (2, -3 with 3 <= 2 sqrt 6 = 4.90) and Paley graphs ((1+sqrt q)/2 <= 2*sqrt((q-3)/2)) are Ramanujan (spectra computed above); bipartite Ramanujan graphs exist for every degree d >= 3 (Marcus-Spielman-Srivastava 2015)` |
| 564 | `688c5139` | `Rule` | `Lubotzky-Phillips-Sarnak Graphs` | `the Cayley graphs X**(p,q) of PSL(2,q) (or PGL) with p+1 generators from quaternions are (p+1)-regular Ramanujan graphs with girth at least 4 log_p q - log_p 4 (LPS 1988, Margulis 1988)` |
| 565 | `65cb8bad` | `Rule` | `Friedman Theorem` | `a random d-regular graph on n vertices has second eigenvalue at most 2*sqrt(d-1) + epsilon with probability 1 - o(1) (Friedman 2008; Bordenave simpler proof 2020), so almost all regular graphs are almost Ramanujan` |


### Part P10 — GRAPH SPECTRA: ADJACENCY, LAPLACIAN, SIGNLESS AND DISTANCE  (leaves 566..614)


#### P10.C01 Adjacency Spectrum Theory  (leaves 566..585, 20 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 566 | `d2f4545b` | `Rule` | `Spectrum Definition` | `the adjacency matrix A (symmetric, zero diagonal) has real eigenvalues lambda_1 >= ... >= lambda_n; sum lambda_i = 0, sum lambda_i**2 = 2m, sum lambda_i**3 = 6t (t triangles), sum lambda_i**k = number of closed walks of length k (all verified for graphs n <= 7 and triangles n <= 8)` |
| 567 | `a86ca0f7` | `Rule` | `Perron-Frobenius For Graphs` | `for connected G the largest eigenvalue lambda_1 is simple with a positive eigenvector and \|lambda_i\| <= lambda_1; lambda_n = -lambda_1 iff G is bipartite; lambda_1 increases strictly when an edge is added or a subgraph is replaced by a supergraph of a connected graph (all consequences verified n <= 7)` |
| 568 | `8cb542f2` | `Rule` | `Spectral Radius Bounds` | `average degree 2m/n <= lambda_1 <= Delta, lambda_1 >= sqrt(Delta); lambda_1 <= sqrt(2m-n+1) (Hong, no isolated vertex); lambda_1 <= (-1+sqrt(1+8m))/2 (Stanley); lambda_1 <= sqrt(m) for triangle-free graphs (Nosal); all verified n <= 7 for the stated hypotheses` |
| 569 | `1c6d628a` | `Rule` | `Hoffman Independence And Chromatic Bounds` | `for a d-regular graph alpha(G) <= n(-lambda_n)/(d-lambda_n) and for any graph chi(G) >= 1 - lambda_1/lambda_n (Hoffman 1970); Wilf: chi(G) <= 1 + lambda_1 (all verified n <= 7); the independence bound is tight for the Petersen graph (bound 4 = alpha) but not for the Clebsch graph (bound 6, alpha 5)` |
| 570 | `61c3eacf` | `Rule` | `Cvetkovic Independence Bound` | `alpha(G) <= min(n_0 + n_-, n_0 + n_+) where n_+, n_0, n_- count positive, zero and negative eigenvalues (verified n <= 7)` |
| 571 | `2ab64ecb` | `Rule` | `Diameter And Distinct Eigenvalues` | `a connected graph with diameter D has at least D+1 distinct adjacency eigenvalues (verified n <= 7); a connected regular graph with exactly 3 distinct eigenvalues is strongly regular; J = p(A) for a polynomial p iff G is connected and regular (Hoffman 1963)` |
| 572 | `5c8b52b0` | `Rule` | `Cauchy Interlacing For Induced Subgraphs` | `if H is an induced subgraph of G on n-1 vertices then lambda_i(G) >= lambda_i(H) >= lambda_(i+1)(G) (verified for all vertex deletions n <= 7); the same holds for principal submatrices and equitable partition quotients` |
| 573 | `0f4e2f22` | `Rule` | `Equitable Partition Quotient` | `for an equitable partition with quotient matrix B every eigenvalue of B is an eigenvalue of A and the Perron vector is constant on parts; the Petersen graph partitioned as vertex, neighbours, non-neighbours has quotient [[0,3,0],[1,0,2],[0,1,2]] with eigenvalues 3, 1, -2` |
| 574 | `076c25c6` | `Rule` | `Bipartite Spectrum Symmetry` | `G is bipartite iff its spectrum is symmetric about 0; the characteristic polynomial then has only terms of one parity (verified n <= 7)` |
| 575 | `2cbfb02c` | `Rule` | `Sachs Coefficient Theorem` | `the coefficient c_k of x**(n-k) in det(xI - A) equals sum over elementary subgraphs H on k vertices (components K2 or cycles) of (-1)**comp(H) 2**cyc(H); in particular c_2 = -m and c_3 = -2t (verified for all graphs n <= 6)` |
| 576 | `87182d25` | `Rule` | `Smith Graphs` | `the connected graphs with lambda_1 < 2 are the Dynkin diagrams A_n, D_n, E_6, E_7, E_8 and those with lambda_1 = 2 are the cycles, the affine diagrams D~_n, E~_6, E~_7, E~_8 (Smith 1970); counts for n = 2..8: 1, 1, 2, 2, 3, 3, 3 with lambda_1 < 2 and 0, 1, 1, 2, 2, 3, 3 with lambda_1 = 2 (verified by enumeration)` |
| 577 | `264b97f5` | `Rule` | `Graphs With Least Eigenvalue At Least -2` | `a connected graph has lambda_n >= -2 iff it is a line graph, a generalised line graph, or an exceptional graph represented in E_8 (at most 36 vertices) (Cameron-Goethals-Seidel-Shult 1976); line graphs have lambda_n >= -2 because A(L(G)) + 2I = B**T B (verified spectra of line graphs)` |
| 578 | `ca7264fa` | `Rule` | `Line Graph Spectrum` | `the eigenvalues of L(G) are q_i - 2 for the non-zero eigenvalues q_i of the signless Laplacian Q = D + A of G together with -2 of multiplicity m - n + b where b is the number of bipartite components (verified for five graphs)` |
| 579 | `93d52aa8` | `Rule` | `Product Spectra` | `the Cartesian product has eigenvalues lambda_i(G) + mu_j(H), the tensor (Kronecker) product lambda_i mu_j, the strong product (lambda_i+1)(mu_j+1) - 1 (verified for Cartesian and tensor products)` |
| 580 | `e9634f72` | `Rule` | `Complement Spectrum` | `for a d-regular graph the complement has eigenvalues n-1-d and -1-lambda_i (i >= 2); for general graphs there is no simple relation (A + A~ = J - I)` |
| 581 | `2eac6f53` | `Rule` | `Graph Energy` | `E(G) = sum \|lambda_i\| satisfies 2*sqrt(m) <= E <= (n/2)(1+sqrt n) with the upper bound attained by conference-type strongly regular graphs (Koolen-Moulton 2001; verified n <= 7); E(K_n) = 2(n-1), E(K_{a,b}) = 2 sqrt(ab)` |
| 582 | `bbdf8b1e` | `Rule` | `Nullity Of Trees` | `the adjacency nullity of a tree equals n - 2*nu(T) with nu the matching number (verified all trees n <= 8); for bipartite graphs rank A <= 2 nu` |
| 583 | `89db321a` | `Rule` | `Walk Matrix And Determinants` | `det A = sum over spanning elementary subgraphs (-1)**(n-comp) 2**cyc; for a tree det A = (-1)**(n/2) if it has a perfect matching and 0 otherwise` |
| 584 | `d815b41f` | `Rule` | `Friendship And Moore Spectral Proofs` | `the friendship graph F_k has spectrum (1 +- sqrt(1+8k))/2, 1**(k-1), (-1)**k; spectral integrality arguments prove the friendship theorem and the Hoffman-Singleton theorem (d in {2, 3, 7, 57})` |
| 585 | `8c8b115c` | `Rule` | `Strongly Regular Spectrum Check` | `srg(n,k,lambda,mu) has eigenvalues k, r, s with r+s = lambda-mu and rs = mu-k; computed spectra of Petersen (3, 1**5, -2**4), Clebsch (5, 1**10, -3**5), Paley 13, rook K3 x K3 (4, 1**4, -2**4), Kneser K(6,2) (6, 1**9, -3**5) and Hoffman-Singleton (7, 2**28, -3**21) match the formulas` |


#### P10.C02 Cospectral Graphs And Determination By Spectrum  (leaves 586..593, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 586 | `4bec6b82` | `Rule` | `Cospectral Graphs` | `graphs with equal adjacency spectra but not isomorphic; the smallest pair is K_{1,4} and C4 + K_1 on 5 vertices (the smallest connected cospectral pair has 6 vertices) (enumeration: 2 graphs with a cospectral mate for n = 5, 10 for n = 6, 110 for n = 7, 1722 for n = 8)` |
| 587 | `548576f7` | `Rule` | `Cospectral Mate Counts Table Source` | `the number of graphs with an adjacency-cospectral mate is 0, 0, 0, 0, 2, 10, 110, 1722 and with a Laplacian-cospectral mate 0, 0, 0, 0, 0, 4, 130, 1767 for n = 1..8 (computed from exact integer characteristic polynomials); graphs in classes of at least two connected cospectral graphs: 0, 2, 63, 1365 for n = 5..8` |
| 588 | `9566c8ea` | `Rule` | `Schwenk Theorem` | `the fraction of trees on n vertices that are determined by their adjacency spectrum tends to 0, i.e. almost all trees have a cospectral mate (Schwenk 1973); Haemers' conjecture that almost all graphs are determined by their spectrum is open` |
| 589 | `6b214803` | `Rule` | `Godsil-McKay Switching` | `if V splits into C and D with every vertex of D having 0, \|C\|/2 or \|C\| neighbours in C and C inducing a regular graph with regular quotient, switching the neighbourhoods gives a cospectral graph (Godsil-McKay 1982)` |
| 590 | `c9d9bb39` | `Rule` | `Graphs Determined By Their Spectrum` | `complete graphs, paths and cycles are determined by their adjacency spectrum (van Dam-Haemers survey 2003); K_{1,4} is not (cospectral with C4 + K_1) and the Petersen graph, Hoffman-Singleton graph and many strongly regular graphs are determined only among strongly regular graphs with the same parameters` |
| 591 | `4e9305ef` | `Rule` | `Constructions Of Cospectral Strongly Regular Graphs` | `the two srg(16,6,2,2) (Shrikhande and rook K4 x K4) are cospectral (spectrum 6, 2**6, -2**9) as are Chang graphs with T(8); Seidel switching preserves the Seidel spectrum` |
| 592 | `6dd14106` | `Rule` | `Sunada Construction` | `two non-isomorphic coverings of a base graph built from almost conjugate subgroups of a finite group are isospectral (Sunada 1985 for manifolds; graph analogue by Brooks and others)` |
| 593 | `1557e4d1` | `Rule` | `Complement Cospectrality` | `complements of cospectral regular graphs are cospectral; complements of general adjacency-cospectral graphs need not be, but Laplacian-cospectral graphs have Laplacian-cospectral complements because the Laplacian spectrum of the complement is {0} and n - mu_i (verified)` |


#### P10.C03 Laplacian And Related Spectra  (leaves 594..607, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 594 | `e00846f5` | `Rule` | `Laplacian Basics` | `L = D - A is positive semidefinite with L 1 = 0; the multiplicity of the eigenvalue 0 equals the number of components; sum mu_i = 2m, mu_n <= n and mu_n >= Delta + 1 for graphs with an edge (verified n <= 7)` |
| 595 | `f3b76b83` | `Rule` | `Algebraic Connectivity Fiedler` | `a(G) = mu_(n-1) > 0 iff G is connected; a(G) <= kappa(G) for non-complete graphs (verified n <= 7), a(G) <= n delta/(n-1), a(K_n) = n, a(star) = 1; a(P_n) = 2(1 - cos(pi/n)), a(C_n) = 2(1 - cos(2 pi/n)) (verified)` |
| 596 | `5a15bbd1` | `Rule` | `Laplacian Spectra Of Paths And Cycles` | `P_n has eigenvalues 2 - 2cos(pi k/n), k = 0..n-1; C_n has 2 - 2cos(2 pi k/n) (verified n <= 9)` |
| 597 | `962fbf1c` | `Rule` | `Laplacian Of Complement And Join` | `the complement has Laplacian eigenvalues 0 and n - mu_i (i = 1..n-1) and the join G + H has 0, n_G + n_H, mu_i(G) + n_H, mu_j(H) + n_G (verified); Cartesian product eigenvalues are sums mu_i + nu_j (verified)` |
| 598 | `ed18f51a` | `Rule` | `Matrix-Tree Via Spectrum` | `tau(G) = (1/n) prod_(i<=n-1) mu_i (verified for all connected graphs n <= 7); for the complete graph this gives n**(n-2) and for the Petersen graph (1/10) * 2**5 * 5**4 = 2000` |
| 599 | `27be5b89` | `Rule` | `Kirchhoff Index` | `Kf(G) = sum over pairs of R_eff = n sum_(i<=n-1) 1/mu_i (exact check on all connected graphs n = 3..6); Foster theorem sum over edges R_e = n-1` |
| 600 | `83f5ad5d` | `Rule` | `Commute And Hitting Times` | `for the simple random walk H(u,v) + H(v,u) = 2m R_eff(u,v) (Chandra-Raghavan-Ruzzo-Smolensky; exact check n = 3..6); the cover time is at most 2m(n-1) (Aleliunas et al.) and at most (1+o(1)) (4/27) n**3 in the worst case (lollipop graph; Feige)` |
| 601 | `168df433` | `Rule` | `Normalised Laplacian Spectrum` | `eigenvalues of I - D**(-1/2) A D**(-1/2) lie in [0,2] with 2 attained once for each bipartite component; the first non-zero eigenvalue lambda_2 satisfies lambda_2/2 <= phi(G) <= sqrt(2 lambda_2) (Cheeger-Alon-Milman; verified on 994 connected graphs)` |
| 602 | `c00d70a4` | `Rule` | `Cheeger Edge Expansion` | `the edge expansion h(G) = min_(\|S\| <= n/2) \|E(S,S^c)\|/\|S\| satisfies mu_2/2 <= h(G) <= sqrt(2 Delta mu_2) (verified n <= 7); Mohar's sharper h <= sqrt(mu_2 (2 Delta - mu_2)) holds for all connected graphs with n >= 4 up to n = 7 and fails for K_3 (h = 2 > sqrt 3)` |
| 603 | `7484dfde` | `Rule` | `Signless Laplacian` | `Q = D + A is positive semidefinite and the multiplicity of the eigenvalue 0 equals the number of bipartite components (verified n <= 7); lambda_1(Q) >= 4m/n` |
| 604 | `43d9266f` | `Rule` | `Distance Matrix` | `for a tree det D(T) = (-1)**(n-1)(n-1)2**(n-2) independent of the tree shape (Graham-Pollak, verified for all trees n <= 8); the distance matrix has exactly one positive eigenvalue for trees and n-1 negative ones` |
| 605 | `7409a41c` | `Rule` | `Graham-Pollak Inertia Argument` | `D(T) has inertia (1, 0, n-1) for a tree, forcing at least n-1 bicliques to partition the edges of K_n` |
| 606 | `dbdf9190` | `Rule` | `Seidel Matrix` | `S = J - I - 2A; switching classes of graphs correspond to two-graphs; the maximum number of equiangular lines in R**d is at most d(d+1)/2 (Gerzon) and for a fixed angle arccos(alpha) it equals floor(k(d-1)/(k-1)) for large d where k is the spectral radius order of lambda = (1-alpha)/(2 alpha) (Jiang-Tidor-Yao-Zhang-Zhao 2021)` |
| 607 | `4456a288` | `Rule` | `Magnetic And Signed Spectra` | `a signed graph is balanced iff its signed adjacency spectrum equals that of the underlying graph; Huang proved the sensitivity conjecture by showing any induced subgraph of Q_n on 2**(n-1)+1 vertices has a vertex of degree at least sqrt n via a signing of Q_n with A**2 = nI (Huang 2019)` |


#### P10.C04 Spectral Methods For Graph Parameters  (leaves 608..614, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 608 | `0dcc9c04` | `Rule` | `Lovasz Theta And Shannon Capacity` | `theta(C5) = sqrt 5 and the Shannon capacity Theta(C5) = sqrt 5 because alpha(C5 boxtimes C5) = 5 (verified); theta(C_n) = n cos(pi/n)/(1+cos(pi/n)) for odd n (verified n = 5,7,9,11: 2.236068, 3.317667, 4.360090, 5.386303); alpha(C7 boxtimes C7) = 10 (verified), alpha(C7**3) = 33 (Baumert et al.) and alpha(C7**5) >= 367 (Polak-Schrijver 2018) so Theta(C7) >= 367**(1/5) = 3.2578` |
| 609 | `84b2b100` | `Rule` | `Lovasz Theta Of Vertex-Transitive Graphs` | `theta(G) theta(complement G) = n and theta(Paley q) = sqrt q (verified q = 5, 13, 17); for a regular graph theta(G) <= n(-lambda_n)/(d-lambda_n) (the Hoffman bound) with equality for edge-transitive graphs (Lovasz 1979)` |
| 610 | `fa7f9ccf` | `Rule` | `Sandwich Verification` | `alpha(G) <= theta(G) <= chi(complement G) holds for the checked circulants (8; 1, 4): 3 <= 3.4142 <= 4; (9; 1, 2): 3 <= 3.0000 <= 3; (10; 1, 5): 5 <= 5.0000 <= 5; (12; 1, 5): 6 <= 6.0000 <= 6` |
| 611 | `096c72ca` | `Rule` | `Spectral Clustering And Partitioning` | `the Fiedler vector sign pattern splits two K5 joined by a bridge exactly into the two cliques (lambda_2 = 0.298438, verified); the sweep cut of the second normalised eigenvector achieves conductance at most sqrt(2 lambda_2) (verified on 994 graphs); details in the fallback part` |
| 612 | `10ab00a7` | `Rule` | `Expander Graph Spectral Definition` | `a d-regular graph is a spectral expander if max(\|lambda_2\|, \|lambda_n\|) <= (1 - epsilon) d; optimal two-sided expansion for lambda <= 2*sqrt(d-1) (Ramanujan, Alon-Boppana)` |
| 613 | `0da1e27c` | `Rule` | `Eigenvalue Interlacing Chromatic` | `the Hoffman ratio bound chi >= 1 + (-lambda_1/lambda_n) and the Lovasz theta bound chi >= theta(complement G) are the two spectral lower bounds; for the Petersen graph Hoffman gives chi >= 1 + 3/2 = 2.5 so chi >= 3` |
| 614 | `39439277` | `Rule` | `Colin de Verdiere Invariant` | `mu(G) <= 1 iff G is a disjoint union of paths, mu(G) <= 2 iff G is outerplanar, mu(G) <= 3 iff G is planar (Colin de Verdiere 1990) and mu(G) <= 4 iff G is linklessly embeddable (Lovasz-Schrijver 1998)` |


### Part P11 — RANDOM GRAPHS AND PROBABILISTIC STRUCTURE  (leaves 615..652)


#### P11.C01 Erdos-Renyi Models And Thresholds  (leaves 615..638, 24 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 615 | `eb58cba1` | `Rule` | `Binomial And Uniform Models` | `G(n,p) includes each of the C(n,2) edges independently with probability p; G(n,m) is uniform over graphs with m edges; for monotone properties they are asymptotically equivalent when m = C(n,2) p (Luczak, Bollobas); G(n,1/2) is the uniform distribution on labelled graphs` |
| 616 | `5a2ff60f` | `Rule` | `Degree Distribution` | `deg(v) is Binomial(n-1,p), mean (n-1)p, variance (n-1)p(1-p); for p = c/n the degree distribution converges to Poisson(c) and the number of vertices of degree k is about n e**(-c) c**k/k!` |
| 617 | `cc09eeb7` | `Rule` | `Expected Subgraph Counts: the expected number of copies of H in G(n,p) is n!/((n-v)! aut(H)) p**e(H); triangles have expectation C(n,3) p**3 (exact check for n = 5, p = 1/3: 10/27); with np` | `c the number of triangles converges to Poisson(c**3/6)` |
| 618 | `01db545c` | `Rule` | `Threshold Functions Bollobas-Thomason: every monotone increasing graph property has a threshold p*(n): P(property)` | `0 for p << p* and -> 1 for p >> p*; sharp thresholds hold for properties with no local obstruction (Friedgut-Bourgain), coarse thresholds for properties like containing a fixed subgraph` |
| 619 | `c1e438ef` | `Rule` | `Appearance Of A Fixed Subgraph` | `the threshold for containing H is n**(-1/m(H)) with m(H) = max over subgraphs H' of e(H')/v(H') (Erdos-Renyi 1960, Bollobas 1981); K_k appears at n**(-2/(k-1)), a tree on k vertices at n**(-k/(k-1)), cycles at 1/n, so K4 at n**(-2/3)` |
| 620 | `97bf11d5` | `Rule` | `Poisson Count Of Balanced Subgraphs: for strictly balanced H and p = c n**(-v/e) the number of copies of H converges to Poisson(c**e/aut(H)), hence P(H appears)` | `1 - exp(-c**e/aut(H))` |
| 621 | `9b47a7cd` | `Rule` | `Connectivity Threshold` | `at p = (ln n + c)/n the probability that G(n,p) is connected tends to exp(-e**(-c)); the same limit holds for having no isolated vertex; simulation n = 150, 1500 trials gives 0.071, 0.374, 0.713 for c = -1, 0, 1 against 0.066, 0.368, 0.692` |
| 622 | `6cbc69b1` | `Rule` | `Hitting Time Theorem` | `in the random graph process the graph becomes connected at exactly the moment the last isolated vertex disappears (Bollobas-Thomason 1985); the hitting times of connectivity, minimum degree 1 and (for even n) a perfect matching coincide almost surely (Erdos-Renyi)` |
| 623 | `6ceafbf7` | `Rule` | `Minimum Degree Thresholds: P(delta(G(n,p)) >= k)` | `exp(-e**(-c)/(k-1)!) at p = (ln n + (k-1) ln ln n + c)/n; Hamiltonicity occurs at the time delta reaches 2 almost surely (Komlos-Szemeredi, Bollobas)` |
| 624 | `7ec91457` | `Rule` | `Diameter Of Random Graphs: G(n,p) has diameter 2 almost surely if p >= sqrt(2 ln n/n) (more precisely p**2 n` | `2 ln n + omega), and diameter d almost surely when p**d n**(d-1)/ln n -> 2 and p**(d-1) n**(d-2)/ln n -> 0 (Bollobas 1981)` |
| 625 | `55e1e215` | `Rule` | `Phase Transition At p = 1/n` | `for p = c/n with c < 1 almost surely every component is a tree or unicyclic with size O(log n); for c = 1 the largest component has size of order n**(2/3); for c > 1 there is a unique giant component of size (rho + o(1)) n and all other components have size O(log n) (Erdos-Renyi 1960)` |
| 626 | `17f0b94b` | `Rule` | `Giant Component Fraction` | `rho = rho(c) is the positive solution of 1 - rho = exp(-c rho); simulation n = 4000 gives 0.598 (c = 1.5, prediction 0.583), 0.790 (c = 2.0, prediction 0.797), 0.004 (c = 0.5, prediction 0)` |
| 627 | `5af7e6e1` | `Rule` | `Subcritical And Critical Windows` | `for c < 1 the largest component has size (1/alpha)(ln n - (5/2) ln ln n) + O(1) with alpha = c - 1 - ln c; in the critical window p = 1/n + lambda n**(-4/3) component sizes scale as n**(2/3) with the Aldous Brownian excursion limit; for c = 1 + epsilon the giant has size about 2 epsilon n` |
| 628 | `582e88d8` | `Rule` | `Component Sizes Of Trees` | `the expected number of tree components of order k in G(n,c/n) is about n (k**(k-2)/k!) c**(k-1) e**(-ck), so the size of the component of a vertex is the total progeny of a Poisson(c) Galton-Watson process (mean 1/(1-c) for c < 1)` |
| 629 | `0c538cee` | `Rule` | `Core Thresholds` | `the k-core of G(n,c/n) appears at c_k = min_(lambda > 0) lambda/P(Poisson(lambda) >= k-1) with c_2 = 1 and c_3 = 3.351 (Pittel-Spencer-Wormald 1996); the peeling process behind these thresholds underlies XORSAT, cuckoo hashing and low-density parity-check decoders` |
| 630 | `3caefc64` | `Rule` | `Clique And Independence Number` | `omega(G(n,1/2)) = 2 log_2 n - 2 log_2 log_2 n + 2 log_2(e/2) + 1 + o(1) almost surely with two-point concentration (Matula 1976, Bollobas-Erdos 1976), and alpha has the same value by complementation; the greedy algorithm finds cliques of size only log_2 n` |
| 631 | `512f25fa` | `Rule` | `Chromatic Number Of Dense Random Graphs` | `chi(G(n,1/2)) = (1/2 + o(1)) n/log_2 n (Bollobas 1988) while the greedy algorithm uses (1 + o(1)) n/log_2 n colours (Grimmett-McDiarmid); chi is concentrated in a window of width O(sqrt n) by Azuma and Shamir-Spencer, and on two values for p <= n**(-1/2-epsilon) (Alon-Krivelevich 1997)` |
| 632 | `c5b8c423` | `Rule` | `Chromatic Number Of Sparse Random Graphs` | `for p = d/n the chromatic number is k or k+1 where k is the smallest integer with 2k ln k > d (Luczak 1991, Achlioptas-Naor 2005); the k-colourability threshold d_k satisfies 2k ln k - ln k - 2 ln 2 + o_k(1) <= d_k <= 2k ln k - ln k - 1 + o_k(1) (Achlioptas-Naor; Coja-Oghlan)` |
| 633 | `64edcf11` | `Rule` | `Independence Number Of Sparse Random Graphs` | `alpha(G(n,c/n)) = (2 ln c/c)(1 + o(1)) n for large c (Frieze 1990); the greedy algorithm achieves half of that and no polynomial algorithm is known to beat it` |
| 634 | `cc5d2009` | `Rule` | `Concentration Inequalities` | `Azuma (vertex or edge exposure martingales) gives P(\|chi - E chi\| >= t) <= 2 exp(-t**2/(2n)); Janson inequalities bound the probability that no copy of H appears; Talagrand's inequality gives sharper concentration for Lipschitz convex functionals such as the independence number` |
| 635 | `01c55242` | `Rule` | `Zero-One Law` | `every first-order sentence in the language of graphs holds almost surely or fails almost surely in G(n,1/2) (Glebskii et al. 1969, Fagin 1976); the extension axioms characterise the theory of the countable random (Rado) graph, unique up to isomorphism; for p = n**(-alpha) with alpha irrational a zero-one law holds (Shelah-Spencer 1988)` |
| 636 | `d3cacebe` | `Rule` | `Rado Graph Properties` | `the countable random graph R has every finite graph as an induced subgraph, is homogeneous (every isomorphism between finite induced subgraphs extends to an automorphism), universal for countable graphs and is the Fraisse limit of the class of finite graphs` |
| 637 | `24ad3a5e` | `Rule` | `Asymmetry And Isomorphism Of Random Graphs` | `almost all graphs are asymmetric (trivial automorphism group); isomorphism of G(n,1/2) is decided by degree-ordering canonical labelling in linear expected time (Babai-Erdos-Selkow 1980)` |
| 638 | `0e5aa907` | `Rule` | `Random Graph Process` | `adding edges one at a time uniformly at random, the Hamiltonian cycle appears exactly when minimum degree becomes 2 and the perfect matching when minimum degree becomes 1 (even n), both at time (1/2) n ln n (1 + o(1)) (Bollobas, Erdos-Renyi)` |


#### P11.C02 Random Regular Graphs, Trees And Network Models  (leaves 639..652, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 639 | `108c82ce` | `Rule` | `Configuration Model` | `choose a uniform perfect matching of the dn stubs of a d-regular multigraph; the probability of a simple graph tends to exp((1-d**2)/4) (Bender-Canfield, Bollobas); simulation n = 60, d = 3, 20000 trials gives 0.1300 against exp(-2) = 0.1353` |
| 640 | `6ddc406b` | `Rule` | `Random Regular Graph Properties` | `a uniform random d-regular graph (d >= 3) is d-connected, Hamiltonian and has a perfect matching almost surely (Bollobas, Robinson-Wormald 1992), has diameter (1+o(1)) log_(d-1) n and girth distribution with the number of k-cycles Poisson with mean (d-1)**k/(2k)` |
| 641 | `1290cf47` | `Rule` | `Random Regular Graph Spectrum Friedman` | `lambda_2 <= 2 sqrt(d-1) + epsilon almost surely (Friedman 2008) so random regular graphs are almost Ramanujan; the empirical spectral density of large random d-regular graphs tends to the Kesten-McKay law rho(x) = d sqrt(4(d-1)-x**2)/(2 pi (d**2 - x**2)) on [-2 sqrt(d-1), 2 sqrt(d-1)]` |
| 642 | `79d547d8` | `Rule` | `Contiguity` | `the random regular graph model G_(n,d) is contiguous to the union of a random Hamilton cycle and perfect matchings (Janson, Robinson-Wormald, Molloy-Robalewska-Robinson-Wormald); events of probability 1-o(1) transfer between these models` |
| 643 | `ed7682ae` | `Rule` | `Random Trees: the uniform labelled tree on n vertices has Prufer code uniform in [n]**(n-2), degree of a vertex 1 + Binomial(n-2,1/n)` | `1 + Poisson(1), height of a random rooted tree (1+o(1)) sqrt(2 pi n) in expectation (Renyi-Szekeres) and converges after rescaling to Aldous's Brownian continuum random tree` |
| 644 | `87ab5294` | `Rule` | `Galton-Watson Trees` | `a critical Galton-Watson tree conditioned on size n has height of order sqrt(n); the total progeny of Poisson(1) has distribution P(T = k) = e**(-k) k**(k-1)/k! (Borel distribution); the extinction probability for offspring mean m > 1 is the smallest root of q = f(q)` |
| 645 | `a13ad567` | `Rule` | `Preferential Attachment` | `the Barabasi-Albert model gives a degree distribution with tail P(deg = k) ~ k**(-3) and diameter ln n/ln ln n (Bollobas-Riordan 2001); general linear attachment gives exponent 3 + delta/m` |
| 646 | `7c5e18ee` | `Rule` | `Small-World Model` | `Watts-Strogatz rewiring of a ring lattice keeps clustering high while average distance drops to O(log n) for any positive rewiring probability; Newman-Watts adds shortcuts` |
| 647 | `e1fa4bda` | `Rule` | `Random Geometric Graphs` | `n uniform points on the unit torus joined at distance <= r give a connected graph with probability tending to exp(-e**(-c)) when n pi r**2 = ln n + c (Penrose 1997, Gupta-Kumar threshold); the minimum degree 1 and connectivity thresholds coincide` |
| 648 | `7ce17ac6` | `Rule` | `Stochastic Block Model` | `two communities with edge probabilities a/n inside and b/n between can be detected better than chance iff (a-b)**2 > 2(a+b) (Kesten-Stigum threshold; Mossel-Neeman-Sly, Massoulie 2014); exact recovery at probabilities a ln n/n and b ln n/n iff sqrt a - sqrt b >= sqrt 2 (Abbe-Bandeira-Hall, Mossel-Neeman-Sly)` |
| 649 | `9073062f` | `Rule` | `Random Graph Spectrum Wigner: the empirical spectral distribution of the adjacency matrix of G(n,p) scaled by sqrt(n p(1-p)) converges to the semicircle law on [-2,2] when np` | `infinity; lambda_1 = (1+o(1)) np and the second largest eigenvalue is (2+o(1)) sqrt(np(1-p)) (Furedi-Komlos 1981, Erdos-Knowles-Yau-Yin)` |
| 650 | `c2222553` | `Rule` | `Percolation Thresholds` | `bond percolation on Z**2 has p_c = 1/2 (Kesten 1980); on Z**3 p_c is about 0.2488; on the d-regular tree p_c = 1/(d-1); on the hypercube Q_d the giant component appears at p = 1/d (Ajtai-Komlos-Szemeredi 1982); for random d-regular graphs it appears at 1/(d-1)` |
| 651 | `63652774` | `Rule` | `Expected Hamilton Cycle Count` | `the expected number of Hamilton cycles in G(n,p) is (n-1)!/2 * p**n which crosses 1 near p = e/n, but Hamiltonicity only appears at the (ln n)/n scale because of low-degree obstructions` |
| 652 | `99290666` | `Rule` | `Probabilistic Method Standard Results` | `Erdos 1947 R(k,k) > 2**(k/2); graphs with girth > g and chromatic number > k exist (Erdos 1959); random graphs have expansion and are Ramsey graphs with clique and independence number below 2 log_2 n` |


### Part P12 — DIRECTED GRAPHS AND TOURNAMENTS  (leaves 653..682)


#### P12.C01 Digraph Connectivity And Structure  (leaves 653..667, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 653 | `25cf46d1` | `Rule` | `Strong Connectivity` | `a digraph is strongly connected if every vertex is reachable from every other; the strong components partition V and the condensation (contract each component) is a directed acyclic graph; Tarjan's algorithm finds them in O(n+m) and emits them in reverse topological order (verified against transitive closure on 300 random digraphs)` |
| 654 | `00ccac05` | `Rule` | `Acyclic Digraphs` | `D is acyclic iff it has a topological ordering iff every induced subdigraph has a vertex with in-degree 0; the number of labelled acyclic digraphs on n vertices is 1, 1, 3, 25, 543, 29281, 3781503, 1138779265 for n = 0..7 (A003024; brute force n <= 4)` |
| 655 | `93be39f4` | `Rule` | `Menger For Digraphs` | `the maximum number of arc-disjoint (internally vertex-disjoint) s-t paths equals the minimum size of an s-t arc cut (vertex separator for non-adjacent s,t); k-arc-connected means k arc-disjoint paths between every ordered pair` |
| 656 | `3a612bef` | `Rule` | `Edmonds Branching Theorem` | `a digraph with a root r has k arc-disjoint spanning arborescences rooted at r iff every vertex set not containing r has at least k entering arcs (Edmonds 1973; Lovasz short proof); equivalent to the directed edge-connectivity condition lambda(r,v) >= k for all v` |
| 657 | `ad7f3357` | `Rule` | `Lucchesi-Younger Theorem` | `in a digraph the minimum size of a dijoin (arc set meeting every directed cut) equals the maximum number of disjoint directed cuts (Lucchesi-Younger 1978), an instance of total dual integrality` |
| 658 | `54a778fc` | `Rule` | `Robbins Orientation And Nash-Williams` | `a graph has a strongly connected orientation iff it is 2-edge-connected (verified n <= 6); a 2k-edge-connected graph has a k-arc-connected orientation (Nash-Williams 1960)` |
| 659 | `1e438592` | `Rule` | `Directed Euler Circuits` | `a digraph has an Eulerian circuit iff it is connected on its non-isolated vertices and d+ = d- at every vertex; the number of Eulerian circuits is given by the BEST theorem (verified on six digraphs)` |
| 660 | `39b4dcf8` | `Rule` | `Directed Hamiltonicity Ghouila-Houri` | `a strongly connected digraph in which every vertex has d+(v) + d-(v) >= n is Hamiltonian (Ghouila-Houri 1960); Meyniel: strong digraphs with d(u) + d(v) >= 2n-1 for all non-adjacent pairs are Hamiltonian` |
| 661 | `80458e98` | `Rule` | `Directed Girth Caccetta-Haggkvist` | `every digraph with minimum out-degree at least n/k is conjectured to have a directed cycle of length at most k (open for k >= 3; for triangles the best known minimum out-degree is 0.3465 n by Hladky-Kral-Norine)` |
| 662 | `fb68c58c` | `Rule` | `Seymour Second Neighbourhood Conjecture` | `every oriented graph has a vertex whose second out-neighbourhood is at least as large as its out-neighbourhood (open; true for tournaments by Fisher 1996 and Havet-Thomasse via median orders; Chen-Shen-Yuster 2003 prove a vertex with \|N++\| >= 0.657 \|N+\|)` |
| 663 | `05d7478e` | `Rule` | `Feedback Arc Set` | `minimum feedback arc set is NP-hard (Karp 1972), NP-hard even for tournaments (Alon 2006, Charbit-Thomasse-Yeo 2007), fixed-parameter tractable in the solution size and has a PTAS on tournaments (Kenyon-Mathieu-Schudy 2007)` |
| 664 | `bc697ecb` | `Rule` | `Counting Linear Extensions` | `counting topological orderings of a DAG is #P-complete (Brightwell-Winkler 1991); acyclic orientation counts are chromatic polynomial evaluations at -1` |
| 665 | `022d47c0` | `Rule` | `De Bruijn And Kautz Digraphs` | `the de Bruijn graph B(d,k) has d**k vertices, in/out-degree d and diameter k, Eulerian and Hamiltonian; the number of Eulerian circuits of B(2,k-1) equals the number of binary de Bruijn sequences of order k, 2**(2**(k-1)-k) (1, 2, 16 for k = 2, 3, 4, checked); the Kautz graph K(d,k) has d**k + d**(k-1) vertices and diameter k and is the best known construction for the degree-diameter digraph problem` |
| 666 | `fff30abe` | `Rule` | `Digraph Moore Bound` | `a digraph of out-degree d >= 2 and diameter k has at most (d**(k+1)-1)/(d-1) vertices, attained only for k = 1 (Plesnik-Znam 1974, Bridges-Toueg 1980); Kautz digraphs reach d**k + d**(k-1)` |
| 667 | `349c42aa` | `Rule` | `Cayley Digraphs: Cay(Gamma,S) has arcs g` | `gs for s in S; vertex-transitive with out-degree \|S\|; Cayley tournaments exist for odd order groups (Paley tournaments from quadratic residues mod p, p = 3 mod 4)` |


#### P12.C02 Tournament Theory  (leaves 668..682, 15 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 668 | `b912c9a1` | `Rule` | `Tournament Basics` | `an orientation of K_n has C(n,2) arcs and score vector s_v = d+(v) with sum s_v = C(n,2); there are 2**C(n,2) labelled and 1, 1, 2, 4, 12, 56, 456, 6880, 191536 unlabelled tournaments for n = 1..9 (Burnside; n <= 5 brute force)` |
| 669 | `cf0c62b4` | `Rule` | `Landau Score Theorem` | `a non-decreasing sequence s_1 <= ... <= s_n is the score sequence of a tournament iff sum_(i<=k) s_i >= C(k,2) for all k with equality at k = n (Landau 1953; verified over all labelled tournaments n <= 6)` |
| 670 | `21ce0015` | `Rule` | `Number Of Score Sequences` | `the numbers of distinct score sequences are 1, 2, 4, 9, 22 for n = 2..6 (A000571; brute force) and 59, 167, 490 for n = 7, 8, 9` |
| 671 | `2a43a70d` | `Rule` | `Transitive Tournament` | `a tournament is transitive iff it is acyclic iff its score sequence is (0,1,...,n-1); the number of labelled transitive tournaments is n!` |
| 672 | `7000e5e6` | `Rule` | `Cyclic Triples Count` | `the number of cyclic triangles in a tournament is C(n,3) - sum_v C(s_v,2) (verified all labelled tournaments n <= 6); it is maximised by regular tournaments with (n**3 - n)/24 cyclic triples for odd n` |
| 673 | `5c8d1925` | `Rule` | `Redei Odd Hamilton Paths` | `every tournament has an odd number of Hamilton paths, hence at least one (Redei 1934; verified for all labelled tournaments n <= 6) and the average number over tournaments is n!/2**(n-1) (Szele)` |
| 674 | `ab630ea4` | `Rule` | `Szele And Alon Bounds` | `some tournament on n vertices has at least n!/2**(n-1) Hamilton paths (Szele 1943, first application of the probabilistic method) and every tournament has at most c*n**(3/2)*n!/2**(n-1) of them for an absolute constant c (Alon 1990)` |
| 675 | `ce349086` | `Rule` | `Camion Theorem` | `a tournament is strongly connected iff it has a Hamilton cycle (Camion 1959); Moon: a strong tournament on n vertices is vertex-pancyclic, with a cycle of every length 3..n through every vertex (Moon 1966; verified for all labelled strong tournaments n <= 6)` |
| 676 | `437514f5` | `Rule` | `Strong Tournament Counts` | `the numbers of labelled strong tournaments are 1, 0, 2, 24, 544, 22320 for n = 1..6 (A054946; brute force)` |
| 677 | `7fbac40c` | `Rule` | `Kings In Tournaments` | `a king reaches every vertex within 2 arcs; every tournament has a king, a vertex of maximum score is a king (Landau), and no tournament has exactly two kings (Maurer 1980); both verified for all labelled tournaments n <= 6` |
| 678 | `cb3b4775` | `Rule` | `Regular Tournaments` | `regular tournaments (all scores (n-1)/2) exist exactly for odd n; there are 1, 1, 1, 3, 15, 1223 unlabelled ones for n = 1, 3, 5, 7, 9, 11 (n = 3, 5, 7 recomputed: 2, 24, 2640 labelled and 1, 1, 3 unlabelled); the Paley tournament on GF(7) (quadratic residues) is regular with automorphism group of order 21 (computed)` |
| 679 | `484c9b21` | `Rule` | `Paley Tournaments And Quasi-Randomness` | `for a prime p = 3 mod 4 the quadratic residue tournament is regular, self-converse and quasi-random, with every set of k vertices dominated by some vertex when p is large (Graham-Spencer 1971), the first explicit tournament with property S_k` |
| 680 | `74a8b663` | `Rule` | `Feedback Arc Sets Of Random Tournaments` | `the minimum number of arcs to reverse to make a random tournament transitive is C(n,2)/2 - Theta(n**(3/2)) (de la Vega 1983); Kemeny rankings correspond to minimum feedback arc sets` |
| 681 | `0354e8d8` | `Rule` | `Tournament Domination And Median Orders` | `a median order (maximises the number of forward arcs) of a tournament has the feedback property that each vertex dominates at least half of the following vertices in every interval; used by Havet-Thomasse for the second neighbourhood conjecture` |
| 682 | `3e988ae8` | `Rule` | `Erdos-Moser Dominating Sets` | `every tournament on n vertices has a dominating set of size at most log_2 n + 1 and there exist tournaments needing 2 log_2 n - 5 log_2 log_2 n + 1 vertices (Erdos-Moser 1964, Graham-Spencer)` |


### Part P13 — PERFECT GRAPHS AND STRUCTURED GRAPH CLASSES  (leaves 683..710)


#### P13.C01 Perfect Graphs  (leaves 683..710, 28 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 683 | `1701020f` | `Rule` | `Perfect Graph Definition` | `G is perfect if chi(H) = omega(H) for every induced subgraph H; bipartite graphs, chordal graphs, comparability graphs, line graphs of bipartite graphs, their complements, interval graphs and permutation graphs are perfect` |
| 684 | `3aa134de` | `Rule` | `Weak Perfect Graph Theorem` | `the complement of a perfect graph is perfect (Lovasz 1972); equivalently G is perfect iff alpha(H) omega(H) >= \|V(H)\| for every induced subgraph H (both verified for all graphs n <= 7)` |
| 685 | `b77d7efb` | `Rule` | `Strong Perfect Graph Theorem` | `G is perfect iff it has no odd hole (induced odd cycle of length >= 5) and no odd antihole (complement of an odd hole) (Chudnovsky-Robertson-Seymour-Thomas 2002, published 2006, Berge's conjecture 1961); verified for all graphs n <= 7 by comparing the Berge criterion with the definition and counted to n = 8` |
| 686 | `324298e2` | `Rule` | `Perfect Graph Counts` | `the numbers of perfect graphs on n vertices are 1, 2, 4, 11, 33, 148, 906, 8887, 136756 for n = 1..9 (A052431; n <= 8 recomputed through the Berge criterion)` |
| 687 | `6dafa2c1` | `Rule` | `Structure Of Berge Graphs` | `every Berge graph is basic (bipartite, complement of bipartite, line graph of a bipartite graph, its complement, or double split) or has a 2-join, complement 2-join, balanced skew partition or homogeneous pair (Chudnovsky-Robertson-Seymour-Thomas)` |
| 688 | `b7999bcd` | `Rule` | `Perfect Graph Recognition` | `perfect graphs can be recognised in O(n**9) time (Chudnovsky-Cornuejols-Liu-Seymour-Vuskovic 2005); maximum clique, colouring and maximum independent set are polynomial on perfect graphs via the Lovasz theta function (Grotschel-Lovasz-Schrijver 1981)` |
| 689 | `0a5bdc37` | `Rule` | `Perfect Graph Polytope Lovasz` | `the stable set polytope of a graph equals {x >= 0: x(K) <= 1 for every clique K} iff G is perfect (Fulkerson-Chvatal); this implies the weak perfect graph theorem` |
| 690 | `04c7fe4f` | `Rule` | `Minimally Imperfect Graphs` | `odd holes and odd antiholes are minimally imperfect; C5 is the smallest imperfect graph and the only one on 5 vertices; the numbers of imperfect graphs for n = 5..8 are 1, 8, 138, 3459 (computed from the perfect-graph counts)` |
| 691 | `c8ce60a5` | `Rule` | `Chordal Graphs` | `a graph is chordal (every cycle of length >= 4 has a chord) iff it has a perfect elimination ordering iff it is the intersection graph of subtrees of a tree (Dirac 1961, Fulkerson-Gross, Buneman, Gavril); chordal graphs are perfect and have at most n maximal cliques` |
| 692 | `e81d6176` | `Rule` | `Chordal Graph Algorithms` | `maximum cardinality search recognises chordal graphs in O(n+m) (Tarjan-Yannakakis 1984); colouring, maximum clique, maximum independent set and clique cover are linear-time on chordal graphs by processing a perfect elimination ordering; chordal completion (minimum fill-in) is NP-hard` |
| 693 | `7952149d` | `Rule` | `Interval Graphs` | `intersection graphs of intervals on a line; characterised as chordal graphs without asteroidal triples (Lekkerkerker-Boland 1962) and by a consecutive clique arrangement (Fulkerson-Gross); the numbers on n = 1..8 vertices are 1, 2, 4, 10, 27, 92, 369, 1807 (A005975, recomputed from the characterisation)` |
| 694 | `096b86a3` | `Rule` | `Comparability And Permutation Graphs` | `a graph is a comparability graph of a partial order iff it has a transitive orientation (Gallai forbidden list); permutation graphs are exactly graphs that are both comparability and co-comparability (Pnueli-Lempel-Even, Dushnik-Miller); Dilworth: in a poset the maximum antichain equals the minimum chain partition, equivalent to perfection of comparability graphs` |
| 695 | `39358312` | `Rule` | `Cographs` | `graphs with no induced P4, constructed from single vertices by disjoint union and join; every cograph has a unique cotree; there are 1, 2, 4, 10, 24, 66, 180, 522 cographs for n = 1..8 (computed); recognition in linear time (Corneil-Perl-Stewart); every connected cograph with at least 2 vertices has a disconnected complement (Seinsche)` |
| 696 | `3521a937` | `Rule` | `Trivially Perfect Graphs` | `the graphs with no induced P4 or C4 are the comparability graphs of rooted forests; there are 1, 2, 4, 9, 20, 48, 115, 286 on n = 1..8 vertices, and the connected ones number 1, 1, 2, 4, 9, 20, 48, 115 equal to the unlabelled rooted trees (A000081, both verified)` |
| 697 | `da8d0804` | `Rule` | `Threshold Graph Class` | `G is threshold iff there are vertex weights w_v and a bound t such that a vertex set is independent iff its total weight is at most t (Chvatal-Hammer 1977); the class has 2**(n-1) unlabelled members on n vertices (verified for n = 1..8) and is closed under complement` |
| 698 | `049f80e6` | `Rule` | `Split Graphs` | `vertex set partitions into a clique and an independent set; characterised by no induced 2K2, C4, C5 (Foldes-Hammer) and by the degree sequence condition sum_(i<=m) d_i = m(m-1) + sum_(i>m) d_i for m = max{i: d_i >= i-1} (Hammer-Simeone; both agree for all graphs n <= 7); there are 1, 2, 4, 9, 21, 56, 164, 557 for n = 1..8` |
| 699 | `6943b474` | `Rule` | `Distance-Hereditary And Ptolemaic Graphs` | `distance-hereditary graphs are exactly those without induced house, hole (C_k, k >= 5), domino or gem; they are built from K1 by adding pendant vertices and true or false twins (Bandelt-Mulder 1986); ptolemaic graphs are chordal distance-hereditary (no induced gem)` |
| 700 | `b0a79933` | `Rule` | `Strongly Chordal And Block Graphs` | `strongly chordal graphs (Farber) are chordal with no induced trampoline (sun) S_k, k >= 3 and have polynomial dominating-set algorithms; block graphs are graphs whose blocks are cliques; trees are block graphs` |
| 701 | `6470d952` | `Rule` | `Line Graphs` | `L(G) is perfect iff G has no odd cycle of length at least 5 as a subgraph (Trotter 1977), so line graphs of bipartite graphs are perfect (Konig's edge colouring theorem is the perfection of such line graphs); Krausz: G is a line graph iff its edges partition into cliques with each vertex in at most two` |
| 702 | `75a4e3c0` | `Rule` | `Beineke Line Graph Characterisation` | `a graph is a line graph iff it contains none of nine specific graphs (the claw K_{1,3}, K_5 minus an edge and seven others) as an induced subgraph (Beineke 1970); line graphs are claw-free and line graph recognition takes linear time (Roussopoulos, Lehot)` |
| 703 | `e2e65e0b` | `Rule` | `Whitney Line Graph Isomorphism` | `if G and H are connected graphs with L(G) isomorphic to L(H) then G and H are isomorphic unless {G,H} = {K_3, K_{1,3}}; verified on all connected graphs with at most 6 vertices` |
| 704 | `01657ed6` | `Rule` | `Claw-Free Graphs` | `structure theorem of Chudnovsky-Seymour describes connected claw-free graphs with independence number at least 4 via strips; maximum independent sets in claw-free graphs are polynomial (Minty, Sbihi, 1980)` |
| 705 | `507e1638` | `Rule` | `Kneser Imperfection` | `the Kneser graphs K(n,2) with n >= 5 are imperfect because their complements L(K_n) contain odd holes (Trotter); K(5,2) is the Petersen graph with induced 5-cycles` |
| 706 | `2036c8d6` | `Rule` | `Cactus And Series-Parallel Classes` | `cacti (every edge in at most one cycle), outerplanar graphs and series-parallel graphs form nested minor-closed classes with treewidth 2; numbers of outerplanar and treewidth <= 2 graphs are 1, 2, 4, 10, 25, 80, 277, 1150 and 1, 2, 4, 10, 27, 92, 360, 1715 for n = 1..8` |
| 707 | `98e1a8e3` | `Rule` | `Vertex-Transitive Graph Counts` | `the numbers of vertex-transitive graphs (all, including disconnected) on n vertices are 1, 2, 2, 4, 3, 8, 4, 14 for n = 1..8 and of connected ones 1, 1, 1, 2, 2, 5, 3, 10 (A006799, recomputed with an automorphism search)` |
| 708 | `1a4c0944` | `Rule` | `Homomorphism Duality Lovasz` | `G and H are isomorphic iff hom(F,G) = hom(F,H) for every graph F (Lovasz 1967); the homomorphism count vector with F over all graphs on at most 4 vertices already separates the 34 graphs on 5 vertices (verified); hom(G,K_k) = P(G,k) the chromatic polynomial (verified n = 5, k = 2..4)` |
| 709 | `8f4a5f45` | `Rule` | `Graph Homomorphism Dichotomy Hell-Nesetril` | `H-colouring is polynomial if H has a loop or is bipartite and NP-complete otherwise (Hell-Nesetril 1990); the CSP dichotomy theorem (Bulatov, Zhuk 2017) extends this to all finite templates` |
| 710 | `9a72be5f` | `Rule` | `Cores And Homomorphic Equivalence` | `every finite graph has a unique core (smallest homomorphically equivalent retract) up to isomorphism; bipartite graphs with an edge have core K2; odd cycles are cores; deciding whether a graph is a core is coNP-complete (Hell-Nesetril)` |


### Part P14 — ALGORITHMS WITH EXACT COMPLEXITIES  (leaves 711..762)


#### P14.C01 Traversal, Connectivity And Shortest Paths  (leaves 711..724, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 711 | `c05e154b` | `Rule` | `Graph Representations` | `adjacency lists need O(n+m) space and give O(deg v) neighbour iteration; adjacency matrices need Theta(n**2) bits and O(1) edge queries; bit-packed rows give word-parallel BFS and clique search in O(n**2/w); incidence and edge-list forms suit sorting-based algorithms such as Kruskal` |
| 712 | `a6a6cce2` | `Rule` | `Breadth-First Search` | `visits all vertices and edges in O(n+m) time and computes unweighted shortest path distances from the source; the BFS tree of an undirected graph has only tree and cross edges between adjacent levels` |
| 713 | `06a8489d` | `Rule` | `Depth-First Search` | `O(n+m); classifies edges as tree, back, forward and cross in digraphs (only tree and back edges in undirected graphs); the finishing order gives a topological sort of a DAG and the discovery/finish intervals nest (parenthesis theorem)` |
| 714 | `bd4044f4` | `Rule` | `Topological Sort And DAG Tests` | `Kahn's algorithm or DFS finishing order in O(n+m); a digraph is acyclic iff the DFS has no back edge iff Kahn's algorithm removes every vertex` |
| 715 | `07ea9358` | `Rule` | `Strongly Connected Components` | `Tarjan, Kosaraju and Gabow's path-based algorithm all run in O(n+m); Tarjan emits components in reverse topological order of the condensation (verified on 300 random digraphs)` |
| 716 | `2738c53a` | `Rule` | `Biconnected Components And Bridges` | `one DFS with low-point values finds all cut vertices, bridges and blocks in O(n+m) (Hopcroft-Tarjan 1973; verified against brute force on all connected graphs n <= 7); 3-connected components in O(n+m) (Gutwenger-Mutzel)` |
| 717 | `d38abf40` | `Rule` | `Dijkstra Algorithm` | `single-source shortest paths with non-negative weights in O((n+m) log n) with binary heaps and O(m + n log n) with Fibonacci heaps (Fredman-Tarjan 1984); Thorup's O(m) for undirected integer weights; Duan-Mao-Mao-Shu-Yin 2025 give O(m log**(2/3) n) breaking the sorting barrier for directed graphs` |
| 718 | `10ead176` | `Rule` | `Bellman-Ford` | `single-source shortest paths with negative weights in O(nm) and detects negative cycles; Johnson's reweighting gives all-pairs in O(nm + n**2 log n); Bernstein-Nanongkai-Wulff-Nilsen 2022 solve negative weights in near-linear O(m log**8 n log W)` |
| 719 | `c614e7d0` | `Rule` | `Floyd-Warshall` | `all-pairs shortest paths in Theta(n**3) time and Theta(n**2) space by relaxing through intermediate vertices 1..k; (min,+) matrix product view; verified equal to Dijkstra and Bellman-Ford on 300 random digraphs` |
| 720 | `669a5c72` | `Rule` | `All-Pairs Shortest Paths Subcubic` | `Seidel's algorithm solves unweighted undirected APSP in O(n**omega log n); Zwick gives subcubic directed algorithms for small integer weights; Williams 2014 O(n**3/2**(Omega(sqrt(log n)))) for general weights; truly subcubic APSP is equivalent to the negative triangle and min-plus product problems (Vassilevska Williams-Williams)` |
| 721 | `373374ba` | `Rule` | `A-Star And Goal-Directed Search` | `A* with a consistent heuristic expands each vertex at most once and returns optimal paths; bidirectional Dijkstra, ALT landmarks and contraction hierarchies answer road network queries in microseconds after preprocessing` |
| 722 | `8f5f1d91` | `Rule` | `Matrix Multiplication Exponent` | `omega < 2.371339 (Alman-Duan-Vassilevska Williams-Xu-Xu-Zhou 2024) governs triangle detection, transitive closure and unweighted APSP via fast matrix multiplication; the number of triangles is tr(A**3)/6 (verified)` |
| 723 | `ba454e93` | `Rule` | `Transitive Closure And Reachability` | `transitive closure in O(n**omega) or O(nm) by BFS from each vertex; single-pair directed reachability is NL-complete and undirected connectivity is in L (Reingold 2008)` |
| 724 | `eea2fd48` | `Rule` | `Graph Algorithm Complexity Classes` | `2-colourability and connectivity are in L, directed reachability NL-complete, planarity in L (Allender-Mahajan), perfect matching in quasi-NC (Fenner-Gurjar-Thierauf) and RNC (Mulmuley-Vazirani-Vazirani), Hamiltonicity, clique, 3-colourability NP-complete` |


#### P14.C02 Spanning Trees, Flows, Cuts And Matchings  (leaves 725..742, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 725 | `f169d92d` | `Rule` | `Kruskal Algorithm` | `minimum spanning tree in O(m log n) by sorting edges and union-find with path compression and union by rank costing O(m alpha(m,n)) after sorting; correctness by the cut property (Kruskal and Prim totals agree on 300 random graphs)` |
| 726 | `29c6a74a` | `Rule` | `Prim Algorithm` | `O(m log n) with binary heaps, O(m + n log n) with Fibonacci heaps, O(n**2) with arrays for dense graphs; grows a tree by the lightest crossing edge` |
| 727 | `26f33ad4` | `Rule` | `Boruvka Algorithm` | `each round every component picks its lightest outgoing edge and merges, at most ceil(log2 n) rounds, O(m log n) total; parallelises well (verified rounds and totals on 200 random graphs)` |
| 728 | `37f9e284` | `Rule` | `MST Faster Algorithms` | `Chazelle 2000 gives O(m alpha(m,n)); Pettie-Ramachandran 2002 give a provably optimal algorithm of unknown complexity; Karger-Klein-Tarjan 1995 give expected O(m) with random sampling and verification; MST verification is linear (King, Dixon-Rauch-Tarjan)` |
| 729 | `ce536c93` | `Rule` | `Max-Flow Min-Cut Theorem` | `the maximum s-t flow equals the minimum capacity s-t cut (Ford-Fulkerson 1956, Elias-Feinstein-Shannon); integral capacities give integral maximum flows (checked on 300 random networks against brute-force cuts)` |
| 730 | `dff9bcdc` | `Rule` | `Ford-Fulkerson And Edmonds-Karp` | `Ford-Fulkerson takes O(m F) with F the flow value; Edmonds-Karp (shortest augmenting paths) uses at most nm/2 augmentations and O(nm**2) time (instrumented maximum ratio of augmentations to nm/2 was 0.25 on 400 random networks)` |
| 731 | `f89accf5` | `Rule` | `Dinic Algorithm` | `blocking flows in level graphs, at most n-1 phases, O(n**2 m) time (phases never exceeded n on 300 random networks); O(m min(m**(1/2), n**(2/3))) phases-based bound for unit capacity networks (Even-Tarjan) and O(m sqrt n) for unit networks of bipartite type (Hopcroft-Karp)` |
| 732 | `21c7e3d1` | `Rule` | `Push-Relabel` | `Goldberg-Tarjan 1988 generic O(n**2 m), FIFO selection O(n**3), highest-label O(n**2 sqrt m) (Cheriyan-Maheshwari); practical heuristics are global relabelling and gap relabelling` |
| 733 | `51fb5692` | `Rule` | `Max-Flow Theory Landmarks` | `Orlin 2013 O(nm); King-Rao-Tarjan O(nm log_(m/(n log n)) n); Chen-Kyng-Liu-Peng-Probst Gutenberg-Sachdeva 2022 give the almost-linear m**(1+o(1)) algorithm for max-flow and min-cost flow via interior point methods and dynamic data structures; planar max-flow in O(n log n) (Borradaile-Klein)` |
| 734 | `f16501eb` | `Rule` | `Min-Cost Flow` | `successive shortest paths O(F (m + n log n)); capacity scaling O(m log U (m + n log n)); cost scaling O(n m log(nC)) (Goldberg-Tarjan); Orlin's strongly polynomial O(m log n (m + n log n))` |
| 735 | `b8d71a32` | `Rule` | `Global Minimum Cut` | `Stoer-Wagner O(nm + n**2 log n) (verified against brute force on 200 weighted graphs); Karger contraction succeeds with probability at least 2/(n(n-1)) (observed 0.437 on a two-K4 instance versus the bound 0.0357); Karger-Stein O(n**2 log**3 n) with success probability Omega(1/log n); Karger 2000 O(m log**3 n) randomised near-linear; at most C(n,2) minimum cuts (tight for cycles, verified n = 4..8)` |
| 736 | `0faa3652` | `Rule` | `Gomory-Hu Tree` | `all-pairs minimum cuts are encoded by a tree with n-1 edges computed by n-1 max-flows (Gomory-Hu 1961; Gusfield's variant avoids contractions); the min cut between u and v is the lightest edge on their tree path (verified on 100 random graphs)` |
| 737 | `f4ebbd9e` | `Rule` | `Bipartite Matching Hopcroft-Karp` | `O(m sqrt n) with at most 2 sqrt(V) + 2 phases (observed worst phases/sqrt V = 0.63 on 200 random bipartite graphs up to 40 + 40 vertices); alternating BFS layering plus DFS blocking sets` |
| 738 | `e7cce7b1` | `Rule` | `General Matching Edmonds Blossom` | `maximum matching in O(n**3) and by Micali-Vazirani O(m sqrt n); Mucha-Sankowski O(n**omega) via Tutte matrix inversion; Gabow 1990 weighted matching O(n(m + n log n))` |
| 739 | `4c93c2f7` | `Rule` | `Hungarian Algorithm` | `assignment problem in O(n**3) (Kuhn-Munkres, Jonker-Volgenant); equivalent to min-cost perfect matching in bipartite graphs and to the primal-dual LP of the assignment polytope (Birkhoff-von Neumann)` |
| 740 | `331957f7` | `Rule` | `Gale-Shapley Stable Matching` | `O(n**2) proposals with at most n**2 - n + 1 (never exceeded in 200 random instances), men-optimal output; all stable matchings are enumerated through the rotation poset (Irving-Leather 1986)` |
| 741 | `01322ed3` | `Rule` | `Matroid Intersection And Greedy` | `the greedy algorithm finds a maximum weight basis of any matroid (Rado-Edmonds), in particular the MST; maximum weight common independent set of two matroids is polynomial (Edmonds 1970); three-matroid intersection is NP-hard (see discrete optimisation catalogue)` |
| 742 | `30543279` | `Rule` | `Tutte Matrix Randomised Matching` | `rank of the random-entry Tutte matrix over GF(p) equals 2 nu(G) with failure probability at most n/p (Schwartz-Zippel; verified for all graphs n <= 7 modulo 1000003)` |


#### P14.C03 Planarity, Isomorphism And Structure Algorithms  (leaves 743..753, 11 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 743 | `1d80da9b` | `Rule` | `Planarity Testing Algorithms` | `Demoucron-Malgrange-Pertuiset O(n**2) (implemented and matched with minor search for all graphs n <= 7 and counts to n = 9), Hopcroft-Tarjan O(n) 1974, left-right criterion (de Fraysseix-Rosenstiehl), Boyer-Myrvold O(n) with Kuratowski subgraph extraction` |
| 744 | `356944a9` | `Rule` | `Planar Graph Algorithms` | `single-source shortest paths in O(n) (Henzinger-Klein-Rao-Subramanian), max-flow O(n log n), separators O(n), triangulation, Fary straight-line drawing on an O(n) x O(n) grid, Baker's PTAS in time 2**O(1/eps) n, exact maximum independent set via treewidth O(n 2**(O(sqrt n)))` |
| 745 | `04ca5565` | `Rule` | `Graph Isomorphism Complexity` | `Babai 2016 gives quasi-polynomial time exp(log**O(1) n); Luks 1982 polynomial for bounded degree; Babai-Luks exp(O(sqrt(n log n))); linear for trees, planar graphs (Hopcroft-Wong) and interval graphs, polynomial for bounded genus and bounded treewidth (Bodlaender); GI is not NP-complete unless the polynomial hierarchy collapses (Goldreich-Micali-Wigderson, Boppana-Hastad-Zachos)` |
| 746 | `ca22fd5d` | `Rule` | `Colour Refinement 1-WL` | `iterated colour refinement runs in O((n+m) log n) (Cardon-Crochemore, Paige-Tarjan) and identifies almost all graphs; it cannot distinguish regular graphs of equal degree and order (C6 versus 2 C3 verified); 2-WL (pair refinement) cannot distinguish the two srg(16,6,2,2) Shrikhande and rook graphs (verified by equal colour histograms)` |
| 747 | `95d758a6` | `Rule` | `Weisfeiler-Leman Hierarchy And CFI` | `k-WL needs O(n**(k+1) log n) time; Cai-Furer-Immerman 1992 constructed graphs requiring k-WL dimension Omega(n) to distinguish; k-WL equivalence equals equivalence in the (k+1)-variable counting logic C**(k+1) (Immerman-Lander)` |
| 748 | `ddf6c580` | `Rule` | `Canonical Labelling Practice` | `nauty, Traces, bliss and saucy use individualisation-refinement with automorphism pruning; the automorphism group order is computed by orbit-stabiliser chains (verified order of the automorphism group for hypercubes, cycles, Kneser, Johnson and Paley graphs)` |
| 749 | `272e4c59` | `Rule` | `Subgraph Isomorphism And Clique` | `subgraph isomorphism, clique and independent set are NP-complete (Karp, Cook); k-clique in O(n**(omega k/3)) (Nesetril-Poljak) and W[1]-hard (no n**o(k) algorithm under ETH, Chen et al.); maximal cliques enumerated by Bron-Kerbosch in O(3**(n/3)) matching the Moon-Moser maximum` |
| 750 | `5f6af8ff` | `Rule` | `Moon-Moser Bound On Maximal Cliques` | `a graph on n vertices has at most 3**(n/3), 4*3**((n-4)/3) or 2*3**((n-2)/3) maximal cliques for n = 0, 1, 2 mod 3, attained by complete multipartite graphs with parts of size 3 (plus one part of size 4 or 2 as needed); computed maxima 1, 2, 3, 4, 6, 9, 12, 18 for n = 1..8; the same bound holds for maximal independent sets (disjoint triangles)` |
| 751 | `b65108b7` | `Rule` | `Clique Enumeration Algorithms` | `Bron-Kerbosch with pivoting O(3**(n/3)) (Tomita-Tanaka-Takahashi), Eppstein-Loffler-Strash O(d n 3**(d/3)) for degeneracy d, output-sensitive Tsukiyama-Ide-Ariyoshi-Shirakawa O(nm) delay per clique` |
| 752 | `0f3b595f` | `Rule` | `Triangle Counting And Listing` | `counting in O(n**omega) or O(m**(2 omega/(omega+1))) (Alon-Yuster-Zwick); listing in O(m alpha(G)) by degeneracy ordering (Chiba-Nishizeki; verified that each triangle is found once for all graphs n <= 8) and O(m**(3/2)) generally` |
| 753 | `ecc4ee30` | `Rule` | `Dynamic Graph Algorithms` | `union-find O(alpha(n)) amortised; dynamic connectivity in O(log**2 n) amortised (Holm-de Lichtenberg-Thorup); link-cut trees O(log n); LCA queries O(1) after O(n) preprocessing (Harel-Tarjan, Bender-Farach-Colton); dominator trees O(m alpha(m,n)) (Lengauer-Tarjan)` |


#### P14.C04 Hardness And Parameterised Complexity  (leaves 754..762, 9 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 754 | `1cf76f33` | `Rule` | `NP-Complete Graph Problems` | `clique, independent set, vertex cover, dominating set, Hamiltonian cycle, 3-colourability (even for planar graphs of maximum degree 4, Garey-Johnson-Stockmeyer), max-cut, minimum bisection, feedback vertex set, Steiner tree, TSP and bandwidth are NP-complete (Karp 1972 and later); 2-colourability, connectivity, matching, Euler tours, min cut are polynomial` |
| 755 | `c52db998` | `Rule` | `Vertex Cover Fixed-Parameter Algorithms` | `bounded search tree with branching on an edge runs in 2**k n (decides VC <= k correctly, calls <= 2**(k+1) on 200 random graphs); Chen-Kanj-Xia 2010 give O(1.2738**k + kn); the Nemhauser-Trotter LP kernel has at most 2k vertices (half-integrality verified for n <= 6)` |
| 756 | `44bf7a63` | `Rule` | `Other FPT Algorithms` | `feedback vertex set 3**k n**O(1) deterministic via cut and count (Cygan et al.), odd cycle transversal 2.3146**k (Lokshtanov-Narayanaswamy-Raman-Ramanujan-Saurabh), k-path 2**k (Williams) and 1.657**k for undirected graphs (Bjorklund-Husfeldt-Kaski-Koivisto), dominating set on planar graphs 2**O(sqrt k) (bidimensionality, Demaine-Fomin-Hajiaghayi-Thilikos)` |
| 757 | `020f558b` | `Rule` | `W-Hierarchy Examples` | `clique and independent set are W[1]-complete, dominating set W[2]-complete, vertex cover and feedback vertex set FPT; under the Exponential Time Hypothesis there is no 2**o(n) algorithm for 3-colouring, Hamiltonian cycle or independent set and no n**o(k) algorithm for k-clique` |
| 758 | `e96c5afc` | `Rule` | `Approximation Landmarks For Graph Problems` | `vertex cover 2 by maximal matching (verified: cover at most 2 OPT on all graphs n <= 7, worst ratio exactly 2), hard within 1.3606 (Dinur-Safra) and within 2 - epsilon under the Unique Games Conjecture (Khot-Regev); max-cut 0.878567 by semidefinite programming (Goemans-Williamson; constant verified), hard within 16/17 (Hastad) and optimal under UGC; independent set and chromatic number hard within n**(1-epsilon) (Hastad, Zuckerman); metric TSP 1.5 (Christofides; verified on 60 instances) improved to 1.5 - 10**(-36) (Karlin-Klein-Oveis Gharan); Steiner tree 1.39 (Byrka et al.); dominating set ln n (Johnson), hard within (1-epsilon) ln n (Dinur-Steurer); sparsest cut O(sqrt(log n)) (Arora-Rao-Vazirani)` |
| 759 | `df1b7d51` | `Rule` | `Exact Exponential Algorithms` | `chromatic number in O*(2**n) by inclusion-exclusion over independent sets (Bjorklund-Husfeldt-Koivisto 2009; verified on all graphs n <= 6), Lawler's 2.4423**n, independent set in O(1.1996**n) (Xiao-Nagamochi), Hamiltonian cycle O(2**n n**2) Held-Karp and O*(1.657**n) randomised (Bjorklund), treewidth O*(1.7347**n)` |
| 760 | `122e2ce2` | `Rule` | `Counting And Sampling Hardness` | `counting perfect matchings, independent sets, Hamilton cycles, colourings and linear extensions is #P-complete (Valiant 1979 and later); the permanent has an FPRAS (Jerrum-Sinclair-Vigoda 2004), counting independent sets has an FPTAS for Delta <= 5 (Weitz 2006) and approximating it for Delta >= 6 is NP-hard (Sly 2010)` |
| 761 | `679559a6` | `Rule` | `Distributed And Parallel Graph Algorithms` | `connected components in O(log n) PRAM time (Shiloach-Vishkin), maximal independent set in O(log n) rounds (Luby 1986), (Delta+1)-colouring and MIS on rings in O(log* n) rounds (Cole-Vishkin) with a matching lower bound Omega(log* n) (Linial 1992); minimum spanning tree in the CONGEST model needs Omega~(sqrt n + D) rounds (Peleg-Rubinovich)` |
| 762 | `ea3318aa` | `Rule` | `Streaming And Sketching Algorithms` | `connectivity and spanning forests in dynamic streams with O(n log**3 n) bits via linear L0-sampling sketches (Ahn-Guha-McGregor 2012); cut sparsifiers with O(n log n/epsilon**2) edges (Benczur-Karger 1996); spectral sparsifiers with O(n log n/epsilon**2) edges by effective-resistance sampling (Spielman-Srivastava; Foster sum n-1 verified) and O(n/epsilon**2) by Batson-Spielman-Srivastava; greedy matching 1/2-approximation in one semi-streaming pass` |


### Part P15 — AUTOMORPHISMS, ISOMORPHISM AND ALGEBRAIC GRAPH THEORY  (leaves 763..792)


#### P15.C01 Automorphism Groups  (leaves 763..776, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 763 | `26bc11e5` | `Rule` | `Automorphism Group Basics` | `Aut(G) acts faithfully on V; the number of labelled graphs isomorphic to G is n!/\|Aut(G)\| so sum over isomorphism classes of n!/\|Aut(G)\| = 2**C(n,2) (verified for n <= 8); Aut(G) = Aut(complement of G)` |
| 764 | `4329620a` | `Rule` | `Asymmetric Graphs` | `graphs with trivial automorphism group number 1, 0, 0, 0, 0, 8, 152, 3696 for n = 1..8 (A003400); the smallest has 6 vertices, and almost all graphs are asymmetric (Erdos-Renyi 1963)` |
| 765 | `9ec1145f` | `Rule` | `Frucht Theorem` | `every finite group is the automorphism group of some finite graph (Frucht 1938), indeed of a cubic graph (Frucht 1949) and of graphs with prescribed chromatic number, connectivity or genus (Sabidussi, Babai)` |
| 766 | `3da5ae50` | `Rule` | `Vertex-Transitive Graphs` | `Aut(G) acts transitively on V; the number of vertex-transitive graphs on n = 1..8 vertices is 1, 2, 2, 4, 3, 8, 4, 14 and connected ones 1, 1, 1, 2, 2, 5, 3, 10 (A006799; recomputed); the Petersen graph is the smallest connected vertex-transitive graph that is not a Cayley graph (verified: no regular subgroup of order 10 in the automorphism group of order 120)` |
| 767 | `6d769301` | `Rule` | `Edge-Transitive And Arc-Transitive` | `symmetric (arc-transitive) cubic graphs include K4, K_{3,3}, the cube, Petersen, Heawood, Pappus, Desargues, Coxeter, Tutte-Coxeter; Foster census lists connected symmetric cubic graphs (Tutte: stabiliser of an arc has order dividing 48, so s <= 5 for s-arc-regular cubic graphs)` |
| 768 | `40787859` | `Rule` | `Automorphism Orders Table Facts` | `\|Aut(K_n)\| = n!, \|Aut(C_n)\| = 2n, \|Aut(P_n)\| = 2, \|Aut(K_{a,b})\| = a!b! (times 2 if a = b), \|Aut(Q_d)\| = 2**d d!, \|Aut(K(n,k))\| = n! for n > 2k, \|Aut(J(n,k))\| = n! (n != 2k) or 2 n! (n = 2k), \|Aut(Paley(q))\| = q(q-1)r/2 for q = p**r, Petersen 120, dodecahedron and icosahedron 120, Heawood 336, Hoffman-Singleton 252000 (all computed)` |
| 769 | `600f719d` | `Rule` | `Automorphisms Of Products` | `Aut(G box H) = Aut(G) x Aut(H) when G and H are connected and relatively prime with respect to the Cartesian product (Sabidussi-Vizing); K_n box K_n has \|Aut\| = 2 (n!)**2; Aut(G) of a line graph L(G) is isomorphic to Aut(G) for connected G with at least 5 vertices (Whitney, Jung)` |
| 770 | `4f680ee8` | `Rule` | `Graph Isomorphism Invariants` | `degree sequence, spectrum, chromatic polynomial, number of triangles, distance distribution, Tutte polynomial and the vector of homomorphism counts hom(F,G) are invariants; complete sets are the homomorphism counts over all F (Lovasz) and, for fixed n, the canonical code` |
| 771 | `eafb5631` | `Rule` | `Reconstruction Conjecture` | `a graph on n >= 3 vertices is determined up to isomorphism by the multiset of its vertex-deleted subgraphs (Kelly-Ulam); verified for all graphs n = 3..8 (no two non-isomorphic graphs share a deck); known true for trees, regular graphs, disconnected graphs, graphs up to 11 vertices (McKay 1997) and almost all graphs` |
| 772 | `331de234` | `Rule` | `Edge Reconstruction And Degree Sequence` | `the degree sequence and the number of edges are reconstructible from the vertex-deleted deck (Kelly); the edge reconstruction conjecture (a graph with at least 4 edges is determined by its edge-deleted subgraphs, Harary) is true when m > C(n,2)/2 (Lovasz 1972) and when m >= n log_2 n (Muller 1977) and open in general` |
| 773 | `1325b95d` | `Rule` | `Cayley Graph Facts` | `Cay(Gamma,S) is vertex-transitive and connected iff S generates Gamma; the spectrum for abelian Gamma is sum_(s in S) chi(s) over characters chi; circulants have eigenvalues sum_(s in S) 2cos(2 pi s j/n) (verified for C_n, Moebius ladders and Paley graphs)` |
| 774 | `8ebeb13b` | `Rule` | `Graph Homomorphism Counts` | `hom(G,K_k) = P(G,k) (verified n = 5, k = 2..4); hom(F,G) over all graphs F on at most 4 vertices separates the 34 graphs on 5 vertices (verified); Lovasz: G and H are isomorphic iff hom(F,G) = hom(F,H) for all F` |
| 775 | `ec2cddbb` | `Rule` | `Pattern Of Cospectral And Chromatic Counts` | `the number of distinct adjacency spectra and the number of distinct Laplacian spectra on n = 1..8 vertices are 1, 2, 4, 11, 33, 151, 988, 11453 and 1, 2, 4, 11, 34, 154, 976, 11398 respectively (computed from exact integer characteristic polynomials)` |
| 776 | `0702f686` | `Rule` | `Symmetry Of Named Graphs` | `the Frucht graph has trivial group and is cubic, planar and Hamiltonian on 12 vertices; the McGee graph has \|Aut\| = 32 and the Nauru graph 144; the Groetzsch graph has \|Aut\| = 10 (computed)` |


#### P15.C02 Further Verified Counts By Number Of Vertices  (leaves 777..792, 16 leaves)

| ord | key | kind | expression | values for n = 1, 2, ..., 8 (exhaustive enumeration) |
|---:|:---|:---|:---|:---|
| | | | **Symmetry and spectra** | |
| 777 | `3ae4bc1f` | `Row` | `asymmetric graphs (trivial automorphism group)` | `1, 0, 0, 0, 0, 8, 152, 3696` |
| 778 | `937b9df0` | `Row` | `vertex-transitive graphs` | `1, 2, 2, 4, 3, 8, 4, 14` |
| 779 | `9b8627bf` | `Row` | `connected vertex-transitive graphs` | `1, 1, 1, 2, 2, 5, 3, 10` |
| 780 | `a194222d` | `Row` | `graphs with an adjacency-cospectral mate` | `0, 0, 0, 0, 2, 10, 110, 1722` |
| 781 | `d658c5dc` | `Row` | `graphs with a Laplacian-cospectral mate` | `0, 0, 0, 0, 0, 4, 130, 1767` |
| 782 | `ece83aff` | `Row` | `distinct adjacency spectra` | `1, 2, 4, 11, 33, 151, 988, 11453` |
| 783 | `350a934a` | `Row` | `distinct Laplacian spectra` | `1, 2, 4, 11, 34, 154, 976, 11398` |
| | | | **Structured classes** | |
| 784 | `4e63f08f` | `Row` | `trivially perfect graphs (no induced P4 or C4)` | `1, 2, 4, 9, 20, 48, 115, 286` |
| 785 | `f74cb28a` | `Row` | `connected trivially perfect graphs` | `1, 1, 2, 4, 9, 20, 48, 115` |
| 786 | `eee5505d` | `Row` | `interval graphs` | `1, 2, 4, 10, 27, 92, 369, 1807` |
| 787 | `d314a391` | `Row` | `connected graphs with spectral radius below 2 (Dynkin diagrams), n = 2..8` | `1, 1, 2, 2, 3, 3, 3` |
| 788 | `65f2cbb1` | `Row` | `connected graphs with spectral radius exactly 2 (Smith graphs), n = 2..8` | `0, 1, 1, 2, 2, 3, 3` |
| | | | **Automorphism group order distribution (exact, from exhaustive enumeration)** | |
| 789 | `54e6f170` | `Row` | `n = 4` | `2 x 3, 4 x 2, 6 x 2, 8 x 2, 24 x 2` |
| 790 | `55e6f303` | `Row` | `n = 5` | `2 x 11, 4 x 6, 6 x 2, 8 x 4, 10 x 1, 12 x 6, 24 x 2, 120 x 2` |
| 791 | `56e6f496` | `Row` | `n = 6` | `1 x 8, 2 x 46, 4 x 36, 6 x 8, 8 x 14, 10 x 2, 12 x 18, 16 x 6, 24 x 2, 36 x 2, 48 x 8, 72 x 2, 120 x 2, 720 x 2` |
| 792 | `57e6f629` | `Row` | `n = 7` | `1 x 152, 2 x 354, 4 x 248, 6 x 38, 8 x 74, 10 x 2, 12 x 70, 14 x 2, 16 x 20, 20 x 4, 24 x 24, 36 x 6, 48 x 28, 72 x 4, 120 x 2, 144 x 6, 240 x 6, 720 x 2, 5040 x 2` |


### Part P16 — ATLAS OF SMALL GRAPHS AND TREES (EXACT COMPUTED TABLES)  (leaves 793..1201)


#### P16.C01 Atlas Of All Graphs On Up To Six Vertices  (leaves 793..1000, 208 leaves)

| ord | key | kind | expression | invariants (all computed exactly) |
|---:|:---|:---|:---|:---|
| | | | **Atlas, n = 1 vertices: 1 graphs ordered by edges and degree sequence** | |
| 793 | `5066e0bd` | `Row` | `n=1: edges none` | `m=0, deg 0, \|Aut\|=1, comp 1, diam 0, girth none, omega 1, alpha 1, chi 1, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**1..x**1: 1` |
| | | | **Atlas, n = 2 vertices: 2 graphs ordered by edges and degree sequence** | |
| 794 | `3d1c1710` | `Row` | `n=2: edges none` | `m=0, deg 00, \|Aut\|=2, comp 2, diam inf, girth none, omega 1, alpha 2, chi 1, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**2..x**1: 1, 0` |
| 795 | `1a5c9c18` | `Row` | `n=2: edges 0-1` | `m=1, deg 11, \|Aut\|=2, comp 1, diam 1, girth none, omega 2, alpha 1, chi 2, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**2..x**1: 1, -1` |
| | | | **Atlas, n = 3 vertices: 4 graphs ordered by edges and degree sequence** | |
| 796 | `a07ae7bb` | `Row` | `n=3: edges none` | `m=0, deg 000, \|Aut\|=6, comp 3, diam inf, girth none, omega 1, alpha 3, chi 1, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**3..x**1: 1, 0, 0` |
| 797 | `6f63a3dc` | `Row` | `n=3: edges 0-2` | `m=1, deg 110, \|Aut\|=2, comp 2, diam inf, girth none, omega 2, alpha 2, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**3..x**1: 1, -1, 0` |
| 798 | `5b14c234` | `Row` | `n=3: edges 0-2 1-2` | `m=2, deg 211, \|Aut\|=2, comp 1, diam 2, girth none, omega 2, alpha 2, chi 2, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**3..x**1: 1, -2, 1` |
| 799 | `9ca66324` | `Row` | `n=3: edges 0-1 0-2 1-2` | `m=3, deg 222, \|Aut\|=6, comp 1, diam 1, girth 3, omega 3, alpha 1, chi 3, tau=3 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**3..x**1: 1, -3, 2` |
| | | | **Atlas, n = 4 vertices: 11 graphs ordered by edges and degree sequence** | |
| 800 | `a21b028e` | `Row` | `n=4: edges none` | `m=0, deg 0000, \|Aut\|=24, comp 4, diam inf, girth none, omega 1, alpha 4, chi 1, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**4..x**1: 1, 0, 0, 0` |
| 801 | `f1935698` | `Row` | `n=4: edges 0-3` | `m=1, deg 1100, \|Aut\|=4, comp 3, diam inf, girth none, omega 2, alpha 3, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**4..x**1: 1, -1, 0, 0` |
| 802 | `f9b623fe` | `Row` | `n=4: edges 0-2 1-3` | `m=2, deg 1111, \|Aut\|=8, comp 2, diam inf, girth none, omega 2, alpha 2, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**4..x**1: 1, -2, 1, 0` |
| 803 | `a6db8f33` | `Row` | `n=4: edges 0-3 1-3` | `m=2, deg 2110, \|Aut\|=2, comp 2, diam inf, girth none, omega 2, alpha 3, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**4..x**1: 1, -2, 1, 0` |
| 804 | `214d63a0` | `Row` | `n=4: edges 0-2 0-3 1-3` | `m=3, deg 2211, \|Aut\|=2, comp 1, diam 3, girth none, omega 2, alpha 2, chi 2, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**4..x**1: 1, -3, 3, -1` |
| 805 | `f82438b1` | `Row` | `n=4: edges 0-2 0-3 2-3` | `m=3, deg 2220, \|Aut\|=6, comp 2, diam inf, girth 3, omega 3, alpha 2, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**4..x**1: 1, -3, 2, 0` |
| 806 | `91a13f8b` | `Row` | `n=4: edges 0-3 1-3 2-3` | `m=3, deg 3111, \|Aut\|=6, comp 1, diam 2, girth none, omega 2, alpha 3, chi 2, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**4..x**1: 1, -3, 3, -1` |
| 807 | `74d62f46` | `Row` | `n=4: edges 0-2 0-3 1-2 1-3` | `m=4, deg 2222, \|Aut\|=8, comp 1, diam 2, girth 4, omega 2, alpha 2, chi 2, tau=4 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle yes, P(x) coeffs x**4..x**1: 1, -4, 6, -3` |
| 808 | `1ed2db56` | `Row` | `n=4: edges 0-2 0-3 1-3 2-3` | `m=4, deg 3221, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=3 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**4..x**1: 1, -4, 5, -2` |
| 809 | `c359efb0` | `Row` | `n=4: edges 0-2 0-3 1-2 1-3 2-3` | `m=5, deg 3322, \|Aut\|=4, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=8 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**4..x**1: 1, -5, 8, -4` |
| 810 | `9c519196` | `Row` | `n=4: edges 0-1 0-2 0-3 1-2 1-3 2-3` | `m=6, deg 3333, \|Aut\|=24, comp 1, diam 1, girth 3, omega 4, alpha 1, chi 4, tau=16 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**4..x**1: 1, -6, 11, -6` |
| | | | **Atlas, n = 5 vertices: 34 graphs ordered by edges and degree sequence** | |
| 811 | `8639cb71` | `Row` | `n=5: edges none` | `m=0, deg 00000, \|Aut\|=120, comp 5, diam inf, girth none, omega 1, alpha 5, chi 1, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, 0, 0, 0, 0` |
| 812 | `2001cd1c` | `Row` | `n=5: edges 0-4` | `m=1, deg 11000, \|Aut\|=12, comp 4, diam inf, girth none, omega 2, alpha 4, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -1, 0, 0, 0` |
| 813 | `c7f1ad71` | `Row` | `n=5: edges 0-3 1-4` | `m=2, deg 11110, \|Aut\|=8, comp 3, diam inf, girth none, omega 2, alpha 3, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -2, 1, 0, 0` |
| 814 | `3dc294ce` | `Row` | `n=5: edges 0-4 1-4` | `m=2, deg 21100, \|Aut\|=4, comp 3, diam inf, girth none, omega 2, alpha 4, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -2, 1, 0, 0` |
| 815 | `c1c99898` | `Row` | `n=5: edges 0-3 1-4 2-4` | `m=3, deg 21111, \|Aut\|=4, comp 2, diam inf, girth none, omega 2, alpha 3, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -3, 3, -1, 0` |
| 816 | `aa9b64a8` | `Row` | `n=5: edges 0-3 0-4 1-4` | `m=3, deg 22110, \|Aut\|=2, comp 2, diam inf, girth none, omega 2, alpha 3, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -3, 3, -1, 0` |
| 817 | `d593e6ba` | `Row` | `n=5: edges 0-3 0-4 3-4` | `m=3, deg 22200, \|Aut\|=12, comp 3, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -3, 2, 0, 0` |
| 818 | `1a53103d` | `Row` | `n=5: edges 0-4 1-4 2-4` | `m=3, deg 31110, \|Aut\|=6, comp 2, diam inf, girth none, omega 2, alpha 4, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -3, 3, -1, 0` |
| 819 | `32268cdd` | `Row` | `n=5: edges 0-2 0-4 1-3 2-4` | `m=4, deg 22211, \|Aut\|=12, comp 2, diam inf, girth 3, omega 3, alpha 2, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -4, 5, -2, 0` |
| 820 | `489ee37c` | `Row` | `n=5: edges 0-3 0-4 1-3 2-4` | `m=4, deg 22211, \|Aut\|=2, comp 1, diam 4, girth none, omega 2, alpha 3, chi 2, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -4, 6, -4, 1` |
| 821 | `1817329d` | `Row` | `n=5: edges 0-3 0-4 1-3 1-4` | `m=4, deg 22220, \|Aut\|=8, comp 2, diam inf, girth 4, omega 2, alpha 3, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -4, 6, -3, 0` |
| 822 | `c2cf5237` | `Row` | `n=5: edges 0-3 0-4 1-4 2-4` | `m=4, deg 32111, \|Aut\|=2, comp 1, diam 3, girth none, omega 2, alpha 3, chi 2, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -4, 6, -4, 1` |
| 823 | `1e8baf50` | `Row` | `n=5: edges 0-3 0-4 1-4 3-4` | `m=4, deg 32210, \|Aut\|=2, comp 2, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -4, 5, -2, 0` |
| 824 | `d56b3c83` | `Row` | `n=5: edges 0-4 1-4 2-4 3-4` | `m=4, deg 41111, \|Aut\|=24, comp 1, diam 2, girth none, omega 2, alpha 4, chi 2, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -4, 6, -4, 1` |
| 825 | `2e0cd784` | `Row` | `n=5: edges 0-2 0-3 1-3 1-4 2-4` | `m=5, deg 22222, \|Aut\|=10, comp 1, diam 2, girth 5, omega 2, alpha 2, chi 3, tau=5 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**5..x**1: 1, -5, 10, -10, 4` |
| 826 | `a9f21103` | `Row` | `n=5: edges 0-2 0-4 1-3 1-4 2-4` | `m=5, deg 32221, \|Aut\|=2, comp 1, diam 3, girth 3, omega 3, alpha 2, chi 3, tau=3 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -5, 9, -7, 2` |
| 827 | `58066c8c` | `Row` | `n=5: edges 0-3 0-4 1-3 1-4 2-4` | `m=5, deg 32221, \|Aut\|=2, comp 1, diam 3, girth 4, omega 2, alpha 3, chi 2, tau=4 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -5, 10, -9, 3` |
| 828 | `a0a60a6c` | `Row` | `n=5: edges 0-3 0-4 1-3 2-4 3-4` | `m=5, deg 33211, \|Aut\|=2, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=3 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -5, 9, -7, 2` |
| 829 | `ed390be3` | `Row` | `n=5: edges 0-3 0-4 1-3 1-4 3-4` | `m=5, deg 33220, \|Aut\|=4, comp 2, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -5, 8, -4, 0` |
| 830 | `a2e19885` | `Row` | `n=5: edges 0-3 0-4 1-4 2-4 3-4` | `m=5, deg 42211, \|Aut\|=4, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=3 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -5, 9, -7, 2` |
| 831 | `afaf99bf` | `Row` | `n=5: edges 0-2 0-3 0-4 1-3 1-4 2-4` | `m=6, deg 33222, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=11 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**5..x**1: 1, -6, 14, -15, 6` |
| 832 | `46597840` | `Row` | `n=5: edges 0-3 0-4 1-3 1-4 2-3 2-4` | `m=6, deg 33222, \|Aut\|=12, comp 1, diam 2, girth 4, omega 2, alpha 3, chi 2, tau=12 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -6, 15, -17, 7` |
| 833 | `2a7d1398` | `Row` | `n=5: edges 0-2 0-3 0-4 1-3 1-4 3-4` | `m=6, deg 33321, \|Aut\|=2, comp 1, diam 3, girth 3, omega 3, alpha 2, chi 3, tau=8 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -6, 13, -12, 4` |
| 834 | `aadc7d8e` | `Row` | `n=5: edges 0-2 0-3 0-4 2-3 2-4 3-4` | `m=6, deg 33330, \|Aut\|=24, comp 2, diam inf, girth 3, omega 4, alpha 2, chi 4, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -6, 11, -6, 0` |
| 835 | `f77f62c9` | `Row` | `n=5: edges 0-2 0-4 1-3 1-4 2-4 3-4` | `m=6, deg 42222, \|Aut\|=8, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=9 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -6, 13, -12, 4` |
| 836 | `c316365c` | `Row` | `n=5: edges 0-3 0-4 1-3 1-4 2-4 3-4` | `m=6, deg 43221, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=8 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -6, 13, -12, 4` |
| 837 | `13b009f5` | `Row` | `n=5: edges 0-2 0-3 0-4 1-3 1-4 2-3 2-4` | `m=7, deg 33332, \|Aut\|=4, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=24 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**5..x**1: 1, -7, 19, -23, 10` |
| 838 | `0e53e40d` | `Row` | `n=5: edges 0-2 0-3 0-4 1-3 1-4 2-4 3-4` | `m=7, deg 43322, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=21 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**5..x**1: 1, -7, 18, -20, 8` |
| 839 | `998d2032` | `Row` | `n=5: edges 0-2 0-3 0-4 1-4 2-3 2-4 3-4` | `m=7, deg 43331, \|Aut\|=6, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=16 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -7, 17, -17, 6` |
| 840 | `2b037c48` | `Row` | `n=5: edges 0-3 0-4 1-3 1-4 2-3 2-4 3-4` | `m=7, deg 44222, \|Aut\|=12, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=20 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**5..x**1: 1, -7, 18, -20, 8` |
| 841 | `48613817` | `Row` | `n=5: edges 0-2 0-3 0-4 1-2 1-3 1-4 2-4 3-4` | `m=8, deg 43333, \|Aut\|=8, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=45 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**5..x**1: 1, -8, 24, -31, 14` |
| 842 | `f11d7e7b` | `Row` | `n=5: edges 0-2 0-3 0-4 1-3 1-4 2-3 2-4 3-4` | `m=8, deg 44332, \|Aut\|=4, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=40 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**5..x**1: 1, -8, 23, -28, 12` |
| 843 | `49898ca9` | `Row` | `n=5: edges 0-2 0-3 0-4 1-2 1-3 1-4 2-3 2-4 3-4` | `m=9, deg 44433, \|Aut\|=12, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=75 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**5..x**1: 1, -9, 29, -39, 18` |
| 844 | `869883ad` | `Row` | `n=5: edges 0-1 0-2 0-3 0-4 1-2 1-3 1-4 2-3 2-4 3-4` | `m=10, deg 44444, \|Aut\|=120, comp 1, diam 1, girth 3, omega 5, alpha 1, chi 5, tau=125 (0 if disconnected), bipartite no, planar no, Hamilton cycle yes, P(x) coeffs x**5..x**1: 1, -10, 35, -50, 24` |
| | | | **Atlas, n = 6 vertices: 156 graphs ordered by edges and degree sequence** | |
| 845 | `9fd02d44` | `Row` | `n=6: edges none` | `m=0, deg 000000, \|Aut\|=720, comp 6, diam inf, girth none, omega 1, alpha 6, chi 1, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, 0, 0, 0, 0, 0` |
| 846 | `e6b16060` | `Row` | `n=6: edges 0-5` | `m=1, deg 110000, \|Aut\|=48, comp 5, diam inf, girth none, omega 2, alpha 5, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -1, 0, 0, 0, 0` |
| 847 | `c95b7eac` | `Row` | `n=6: edges 0-4 1-5` | `m=2, deg 111100, \|Aut\|=16, comp 4, diam inf, girth none, omega 2, alpha 4, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -2, 1, 0, 0, 0` |
| 848 | `1a80590d` | `Row` | `n=6: edges 0-5 1-5` | `m=2, deg 211000, \|Aut\|=12, comp 4, diam inf, girth none, omega 2, alpha 5, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -2, 1, 0, 0, 0` |
| 849 | `7af1ad94` | `Row` | `n=6: edges 0-3 1-4 2-5` | `m=3, deg 111111, \|Aut\|=48, comp 3, diam inf, girth none, omega 2, alpha 3, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -3, 3, -1, 0, 0` |
| 850 | `95f38280` | `Row` | `n=6: edges 0-4 1-5 2-5` | `m=3, deg 211110, \|Aut\|=4, comp 3, diam inf, girth none, omega 2, alpha 4, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -3, 3, -1, 0, 0` |
| 851 | `fedf8da4` | `Row` | `n=6: edges 0-4 0-5 1-5` | `m=3, deg 221100, \|Aut\|=4, comp 3, diam inf, girth none, omega 2, alpha 4, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -3, 3, -1, 0, 0` |
| 852 | `8ffae90f` | `Row` | `n=6: edges 0-4 0-5 4-5` | `m=3, deg 222000, \|Aut\|=36, comp 4, diam inf, girth 3, omega 3, alpha 4, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -3, 2, 0, 0, 0` |
| 853 | `792c016f` | `Row` | `n=6: edges 0-5 1-5 2-5` | `m=3, deg 311100, \|Aut\|=12, comp 3, diam inf, girth none, omega 2, alpha 5, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -3, 3, -1, 0, 0` |
| 854 | `cad273da` | `Row` | `n=6: edges 0-3 0-5 1-4 2-5` | `m=4, deg 221111, \|Aut\|=4, comp 2, diam inf, girth none, omega 2, alpha 3, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -4, 6, -4, 1, 0` |
| 855 | `b28700dc` | `Row` | `n=6: edges 0-4 1-4 2-5 3-5` | `m=4, deg 221111, \|Aut\|=8, comp 2, diam inf, girth none, omega 2, alpha 4, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -4, 6, -4, 1, 0` |
| 856 | `b7b428e1` | `Row` | `n=6: edges 0-3 0-5 1-4 3-5` | `m=4, deg 222110, \|Aut\|=12, comp 3, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -4, 5, -2, 0, 0` |
| 857 | `9b2c2af9` | `Row` | `n=6: edges 0-4 0-5 1-4 2-5` | `m=4, deg 222110, \|Aut\|=2, comp 2, diam inf, girth none, omega 2, alpha 4, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -4, 6, -4, 1, 0` |
| 858 | `93b546a8` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5` | `m=4, deg 222200, \|Aut\|=16, comp 3, diam inf, girth 4, omega 2, alpha 4, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -4, 6, -3, 0, 0` |
| 859 | `e8cf3e9b` | `Row` | `n=6: edges 0-4 1-5 2-5 3-5` | `m=4, deg 311111, \|Aut\|=12, comp 2, diam inf, girth none, omega 2, alpha 4, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -4, 6, -4, 1, 0` |
| 860 | `bd135878` | `Row` | `n=6: edges 0-4 0-5 1-5 2-5` | `m=4, deg 321110, \|Aut\|=2, comp 2, diam inf, girth none, omega 2, alpha 4, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -4, 6, -4, 1, 0` |
| 861 | `23aaf256` | `Row` | `n=6: edges 0-4 0-5 1-5 4-5` | `m=4, deg 322100, \|Aut\|=4, comp 3, diam inf, girth 3, omega 3, alpha 4, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -4, 5, -2, 0, 0` |
| 862 | `16db244a` | `Row` | `n=6: edges 0-5 1-5 2-5 3-5` | `m=4, deg 411110, \|Aut\|=24, comp 2, diam inf, girth none, omega 2, alpha 5, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -4, 6, -4, 1, 0` |
| 863 | `b5c9d370` | `Row` | `n=6: edges 0-3 0-4 1-4 1-5 2-5` | `m=5, deg 222211, \|Aut\|=2, comp 1, diam 5, girth none, omega 2, alpha 3, chi 2, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 10, -10, 5, -1` |
| 864 | `add60cc0` | `Row` | `n=6: edges 0-3 0-5 1-4 2-4 3-5` | `m=5, deg 222211, \|Aut\|=12, comp 2, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 9, -7, 2, 0` |
| 865 | `37ec7d88` | `Row` | `n=6: edges 0-3 1-4 1-5 2-4 2-5` | `m=5, deg 222211, \|Aut\|=16, comp 2, diam inf, girth 4, omega 2, alpha 3, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 10, -9, 3, 0` |
| 866 | `a29800bf` | `Row` | `n=6: edges 0-3 0-4 1-4 1-5 3-5` | `m=5, deg 222220, \|Aut\|=10, comp 2, diam inf, girth 5, omega 2, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 10, -10, 4, 0` |
| 867 | `27a7f361` | `Row` | `n=6: edges 0-3 0-5 1-4 1-5 2-5` | `m=5, deg 322111, \|Aut\|=2, comp 1, diam 4, girth none, omega 2, alpha 3, chi 2, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 10, -10, 5, -1` |
| 868 | `3b4cea65` | `Row` | `n=6: edges 0-3 0-5 1-4 2-5 3-5` | `m=5, deg 322111, \|Aut\|=4, comp 2, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 9, -7, 2, 0` |
| 869 | `45ed2314` | `Row` | `n=6: edges 0-4 0-5 1-4 2-5 3-5` | `m=5, deg 322111, \|Aut\|=2, comp 1, diam 4, girth none, omega 2, alpha 4, chi 2, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 10, -10, 5, -1` |
| 870 | `3ac63e5a` | `Row` | `n=6: edges 0-3 0-5 1-4 1-5 3-5` | `m=5, deg 322210, \|Aut\|=2, comp 2, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 9, -7, 2, 0` |
| 871 | `316a86a4` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5 2-5` | `m=5, deg 322210, \|Aut\|=2, comp 2, diam inf, girth 4, omega 2, alpha 4, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 10, -9, 3, 0` |
| 872 | `ac49034e` | `Row` | `n=6: edges 0-4 1-4 2-5 3-5 4-5` | `m=5, deg 331111, \|Aut\|=8, comp 1, diam 3, girth none, omega 2, alpha 4, chi 2, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 10, -10, 5, -1` |
| 873 | `10c3e541` | `Row` | `n=6: edges 0-4 0-5 1-4 2-5 4-5` | `m=5, deg 332110, \|Aut\|=2, comp 2, diam inf, girth 3, omega 3, alpha 4, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 9, -7, 2, 0` |
| 874 | `8ffe2e0a` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5 4-5` | `m=5, deg 332200, \|Aut\|=8, comp 3, diam inf, girth 3, omega 3, alpha 4, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 8, -4, 0, 0` |
| 875 | `98338e53` | `Row` | `n=6: edges 0-4 0-5 1-5 2-5 3-5` | `m=5, deg 421111, \|Aut\|=6, comp 1, diam 3, girth none, omega 2, alpha 4, chi 2, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 10, -10, 5, -1` |
| 876 | `986d04ba` | `Row` | `n=6: edges 0-4 0-5 1-5 2-5 4-5` | `m=5, deg 422110, \|Aut\|=4, comp 2, diam inf, girth 3, omega 3, alpha 4, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 9, -7, 2, 0` |
| 877 | `9333ba20` | `Row` | `n=6: edges 0-5 1-5 2-5 3-5 4-5` | `m=5, deg 511111, \|Aut\|=120, comp 1, diam 2, girth none, omega 2, alpha 5, chi 2, tau=1 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -5, 10, -10, 5, -1` |
| 878 | `8ca5a9c8` | `Row` | `n=6: edges 0-2 0-4 1-3 1-5 2-4 3-5` | `m=6, deg 222222, \|Aut\|=72, comp 2, diam inf, girth 3, omega 3, alpha 2, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 13, -12, 4, 0` |
| 879 | `be8ee166` | `Row` | `n=6: edges 0-3 0-4 1-3 1-5 2-4 2-5` | `m=6, deg 222222, \|Aut\|=12, comp 1, diam 3, girth 6, omega 2, alpha 3, chi 2, tau=6 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -6, 15, -20, 15, -5` |
| 880 | `b7aebc2b` | `Row` | `n=6: edges 0-3 0-4 1-4 1-5 2-5 3-5` | `m=6, deg 322221, \|Aut\|=2, comp 1, diam 3, girth 5, omega 2, alpha 3, chi 3, tau=5 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 15, -20, 14, -4` |
| 881 | `428c4daa` | `Row` | `n=6: edges 0-3 0-5 1-4 1-5 2-4 2-5` | `m=6, deg 322221, \|Aut\|=2, comp 1, diam 4, girth 4, omega 2, alpha 3, chi 2, tau=4 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 15, -19, 12, -3` |
| 882 | `b00c9cf1` | `Row` | `n=6: edges 0-3 0-5 1-4 1-5 2-4 3-5` | `m=6, deg 322221, \|Aut\|=2, comp 1, diam 4, girth 3, omega 3, alpha 3, chi 3, tau=3 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 14, -16, 9, -2` |
| 883 | `f6fd64f0` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-5` | `m=6, deg 332211, \|Aut\|=2, comp 1, diam 3, girth 4, omega 2, alpha 3, chi 2, tau=4 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 15, -19, 12, -3` |
| 884 | `ba8854e0` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 2-5 3-5` | `m=6, deg 332211, \|Aut\|=1, comp 1, diam 4, girth 3, omega 3, alpha 3, chi 3, tau=3 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 14, -16, 9, -2` |
| 885 | `65305da2` | `Row` | `n=6: edges 0-3 0-5 1-4 2-4 3-5 4-5` | `m=6, deg 332211, \|Aut\|=4, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=3 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 14, -16, 9, -2` |
| 886 | `4dd87eea` | `Row` | `n=6: edges 0-3 1-4 1-5 2-4 2-5 4-5` | `m=6, deg 332211, \|Aut\|=8, comp 2, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 13, -12, 4, 0` |
| 887 | `5f1c68f2` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5 2-4 3-5` | `m=6, deg 332211, \|Aut\|=4, comp 1, diam 4, girth 4, omega 2, alpha 4, chi 2, tau=4 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 15, -19, 12, -3` |
| 888 | `e3cb923f` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 3-5` | `m=6, deg 332220, \|Aut\|=2, comp 2, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 14, -15, 6, 0` |
| 889 | `4bfe1df9` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5 2-4 2-5` | `m=6, deg 332220, \|Aut\|=12, comp 2, diam inf, girth 4, omega 2, alpha 4, chi 2, tau=0 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 15, -17, 7, 0` |
| 890 | `9d6322b5` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 2-5 4-5` | `m=6, deg 333111, \|Aut\|=6, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=3 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 14, -16, 9, -2` |
| 891 | `7d95312e` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 4-5` | `m=6, deg 333210, \|Aut\|=2, comp 2, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 13, -12, 4, 0` |
| 892 | `196c4ea2` | `Row` | `n=6: edges 0-3 0-4 0-5 3-4 3-5 4-5` | `m=6, deg 333300, \|Aut\|=48, comp 3, diam inf, girth 3, omega 4, alpha 3, chi 4, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 11, -6, 0, 0` |
| 893 | `f65e3bbc` | `Row` | `n=6: edges 0-3 0-5 1-4 1-5 2-5 3-5` | `m=6, deg 422211, \|Aut\|=2, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=3 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 14, -16, 9, -2` |
| 894 | `5ab378c7` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5 2-5 3-5` | `m=6, deg 422211, \|Aut\|=4, comp 1, diam 3, girth 4, omega 2, alpha 4, chi 2, tau=4 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 15, -19, 12, -3` |
| 895 | `8938bb90` | `Row` | `n=6: edges 0-3 0-5 1-4 1-5 3-5 4-5` | `m=6, deg 422220, \|Aut\|=8, comp 2, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 13, -12, 4, 0` |
| 896 | `93994126` | `Row` | `n=6: edges 0-4 0-5 1-4 2-5 3-5 4-5` | `m=6, deg 432111, \|Aut\|=2, comp 1, diam 3, girth 3, omega 3, alpha 4, chi 3, tau=3 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 14, -16, 9, -2` |
| 897 | `d47ce556` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5 2-5 4-5` | `m=6, deg 432210, \|Aut\|=2, comp 2, diam inf, girth 3, omega 3, alpha 4, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 13, -12, 4, 0` |
| 898 | `4cef0057` | `Row` | `n=6: edges 0-4 0-5 1-5 2-5 3-5 4-5` | `m=6, deg 522111, \|Aut\|=12, comp 1, diam 2, girth 3, omega 3, alpha 4, chi 3, tau=3 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -6, 14, -16, 9, -2` |
| 899 | `6d063bf6` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 1-5 2-4 3-5` | `m=7, deg 332222, \|Aut\|=8, comp 1, diam 3, girth 3, omega 3, alpha 2, chi 3, tau=9 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 19, -25, 16, -4` |
| 900 | `a06701e6` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-5 2-4 2-5` | `m=7, deg 332222, \|Aut\|=4, comp 1, diam 3, girth 4, omega 2, alpha 3, chi 2, tau=15 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -7, 21, -33, 27, -9` |
| 901 | `c2f7cf89` | `Row` | `n=6: edges 0-3 0-4 1-3 1-5 2-4 2-5 3-5` | `m=7, deg 332222, \|Aut\|=2, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=14 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -7, 20, -30, 24, -8` |
| 902 | `42dc3e00` | `Row` | `n=6: edges 0-3 0-4 1-4 1-5 2-4 2-5 3-5` | `m=7, deg 332222, \|Aut\|=4, comp 1, diam 2, girth 4, omega 2, alpha 3, chi 3, tau=16 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 21, -34, 29, -10` |
| 903 | `35ee9467` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 2-5 3-5` | `m=7, deg 333221, \|Aut\|=2, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=11 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 20, -29, 21, -6` |
| 904 | `9d48d01d` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-5 2-4 3-5` | `m=7, deg 333221, \|Aut\|=2, comp 1, diam 4, girth 3, omega 3, alpha 3, chi 3, tau=8 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 19, -25, 16, -4` |
| 905 | `0ddd21ad` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-4 2-5` | `m=7, deg 333221, \|Aut\|=4, comp 1, diam 3, girth 4, omega 2, alpha 3, chi 2, tau=12 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 21, -32, 24, -7` |
| 906 | `9199edb6` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-4 3-5` | `m=7, deg 333221, \|Aut\|=1, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=11 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 20, -29, 21, -6` |
| 907 | `0d68cf24` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 2-4 2-5 4-5` | `m=7, deg 333311, \|Aut\|=48, comp 2, diam inf, girth 3, omega 4, alpha 2, chi 4, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 17, -17, 6, 0` |
| 908 | `fc2f9a86` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 2-5 3-4 3-5` | `m=7, deg 333311, \|Aut\|=4, comp 1, diam 4, girth 3, omega 3, alpha 3, chi 3, tau=8 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 19, -25, 16, -4` |
| 909 | `ffcb900f` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 3-4 3-5` | `m=7, deg 333320, \|Aut\|=4, comp 2, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 19, -23, 10, 0` |
| 910 | `9615f355` | `Row` | `n=6: edges 0-3 0-5 1-4 1-5 2-4 2-5 3-5` | `m=7, deg 422222, \|Aut\|=4, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=12 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 20, -29, 21, -6` |
| 911 | `9986dcab` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-5 3-5` | `m=7, deg 432221, \|Aut\|=1, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=11 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 20, -29, 21, -6` |
| 912 | `31fd2780` | `Row` | `n=6: edges 0-3 0-5 1-4 1-5 2-4 2-5 4-5` | `m=7, deg 432221, \|Aut\|=2, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=8 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 19, -25, 16, -4` |
| 913 | `937c7239` | `Row` | `n=6: edges 0-3 0-5 1-4 1-5 2-4 3-5 4-5` | `m=7, deg 432221, \|Aut\|=2, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=9 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 19, -25, 16, -4` |
| 914 | `32585414` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5 2-4 2-5 3-5` | `m=7, deg 432221, \|Aut\|=6, comp 1, diam 3, girth 4, omega 2, alpha 4, chi 2, tau=12 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 21, -32, 24, -7` |
| 915 | `7afd5532` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-5 4-5` | `m=7, deg 433211, \|Aut\|=1, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=8 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 19, -25, 16, -4` |
| 916 | `73487f2d` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 2-4 3-5 4-5` | `m=7, deg 433211, \|Aut\|=4, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=8 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 19, -25, 16, -4` |
| 917 | `230db993` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 3-5 4-5` | `m=7, deg 433220, \|Aut\|=2, comp 2, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 18, -20, 8, 0` |
| 918 | `4ab6e8d7` | `Row` | `n=6: edges 0-3 0-4 0-5 1-5 3-4 3-5 4-5` | `m=7, deg 433310, \|Aut\|=6, comp 2, diam inf, girth 3, omega 4, alpha 3, chi 4, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 17, -17, 6, 0` |
| 919 | `294a51e8` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5 2-4 3-5 4-5` | `m=7, deg 442211, \|Aut\|=4, comp 1, diam 3, girth 3, omega 3, alpha 4, chi 3, tau=8 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 19, -25, 16, -4` |
| 920 | `fd2f1641` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5 2-4 2-5 4-5` | `m=7, deg 442220, \|Aut\|=12, comp 2, diam inf, girth 3, omega 3, alpha 4, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 18, -20, 8, 0` |
| 921 | `b6b345ae` | `Row` | `n=6: edges 0-3 0-5 1-4 1-5 2-5 3-5 4-5` | `m=7, deg 522221, \|Aut\|=8, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=9 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 19, -25, 16, -4` |
| 922 | `83bb235b` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5 2-5 3-5 4-5` | `m=7, deg 532211, \|Aut\|=4, comp 1, diam 2, girth 3, omega 3, alpha 4, chi 3, tau=8 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -7, 19, -25, 16, -4` |
| 923 | `0ecf742a` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 1-4 1-5 2-4 3-5` | `m=8, deg 333322, \|Aut\|=4, comp 1, diam 3, girth 3, omega 3, alpha 2, chi 3, tau=30 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -8, 26, -43, 36, -12` |
| 924 | `4debc1e5` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 1-4 2-4 2-5 3-5` | `m=8, deg 333322, \|Aut\|=4, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=32 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -8, 26, -44, 39, -14` |
| 925 | `4fc66238` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-4 2-5` | `m=8, deg 333322, \|Aut\|=8, comp 1, diam 3, girth 4, omega 2, alpha 3, chi 2, tau=36 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -8, 28, -51, 47, -17` |
| 926 | `8f81c4b4` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 2-4 2-5 3-5` | `m=8, deg 333322, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=35 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -8, 27, -48, 44, -16` |
| 927 | `3c948f87` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-4 3-5` | `m=8, deg 333331, \|Aut\|=4, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=24 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 26, -42, 33, -10` |
| 928 | `8fd8f040` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 1-5 2-4 2-5 3-5` | `m=8, deg 433222, \|Aut\|=4, comp 1, diam 3, girth 3, omega 3, alpha 2, chi 3, tau=24 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 25, -38, 28, -8` |
| 929 | `3f02d509` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-5 2-4 2-5 3-5` | `m=8, deg 433222, \|Aut\|=1, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=29 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -8, 26, -43, 36, -12` |
| 930 | `bee74380` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-4 2-5 3-5` | `m=8, deg 433222, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=32 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 27, -47, 41, -14` |
| 931 | `0dffd431` | `Row` | `n=6: edges 0-3 0-4 1-3 1-5 2-4 2-5 3-5 4-5` | `m=8, deg 433222, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=30 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -8, 26, -43, 36, -12` |
| 932 | `f3f1bc15` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 1-5 2-4 2-5 4-5` | `m=8, deg 433321, \|Aut\|=6, comp 1, diam 3, girth 3, omega 4, alpha 2, chi 4, tau=16 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 24, -34, 23, -6` |
| 933 | `40fd7fb2` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-5 3-5` | `m=8, deg 433321, \|Aut\|=2, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=24 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 26, -42, 33, -10` |
| 934 | `07fab125` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-5 2-4 3-5 4-5` | `m=8, deg 433321, \|Aut\|=1, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=21 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 25, -38, 28, -8` |
| 935 | `3c2f5073` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-5 3-4 3-5` | `m=8, deg 433321, \|Aut\|=2, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=24 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 26, -42, 33, -10` |
| 936 | `41888b4a` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 3-5 4-5` | `m=8, deg 433330, \|Aut\|=8, comp 2, diam inf, girth 3, omega 3, alpha 3, chi 3, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 24, -31, 14, 0` |
| 937 | `21f08b62` | `Row` | `n=6: edges 0-3 0-4 1-4 1-5 2-4 2-5 3-5 4-5` | `m=8, deg 442222, \|Aut\|=4, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=28 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 26, -43, 36, -12` |
| 938 | `5a454f02` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5 2-4 2-5 3-4 3-5` | `m=8, deg 442222, \|Aut\|=48, comp 1, diam 2, girth 4, omega 2, alpha 4, chi 2, tau=32 (0 if disconnected), bipartite yes, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 28, -50, 44, -15` |
| 939 | `23000f55` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-4 2-5 4-5` | `m=8, deg 443221, \|Aut\|=4, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=20 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 25, -38, 28, -8` |
| 940 | `38b3afec` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-4 3-5 4-5` | `m=8, deg 443221, \|Aut\|=1, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=21 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 25, -38, 28, -8` |
| 941 | `73c62f5c` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 2-5 3-4 3-5 4-5` | `m=8, deg 443311, \|Aut\|=4, comp 1, diam 3, girth 3, omega 4, alpha 3, chi 4, tau=16 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 24, -34, 23, -6` |
| 942 | `f44a59c3` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 3-4 3-5 4-5` | `m=8, deg 443320, \|Aut\|=4, comp 2, diam inf, girth 3, omega 4, alpha 3, chi 4, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 23, -28, 12, 0` |
| 943 | `2f8cd21d` | `Row` | `n=6: edges 0-3 0-5 1-4 1-5 2-4 2-5 3-5 4-5` | `m=8, deg 532222, \|Aut\|=4, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=24 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 25, -38, 28, -8` |
| 944 | `c6ced40f` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-5 3-5 4-5` | `m=8, deg 533221, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=21 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 25, -38, 28, -8` |
| 945 | `649c69b3` | `Row` | `n=6: edges 0-3 0-4 0-5 1-5 2-5 3-4 3-5 4-5` | `m=8, deg 533311, \|Aut\|=12, comp 1, diam 2, girth 3, omega 4, alpha 3, chi 4, tau=16 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 24, -34, 23, -6` |
| 946 | `d0439c26` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5 2-4 2-5 3-5 4-5` | `m=8, deg 542221, \|Aut\|=6, comp 1, diam 2, girth 3, omega 3, alpha 4, chi 3, tau=20 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -8, 25, -38, 28, -8` |
| 947 | `9b4b5f48` | `Row` | `n=6: edges 0-2 0-3 0-4 1-3 1-4 1-5 2-4 2-5 3-5` | `m=9, deg 333333, \|Aut\|=12, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=75 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -9, 34, -67, 67, -26` |
| 948 | `7fe1d914` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-3 2-4 2-5` | `m=9, deg 333333, \|Aut\|=72, comp 1, diam 2, girth 4, omega 2, alpha 3, chi 2, tau=81 (0 if disconnected), bipartite yes, planar no, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -9, 36, -75, 78, -31` |
| 949 | `c85fc743` | `Row` | `n=6: edges 0-2 0-3 0-5 1-3 1-4 1-5 2-4 2-5 3-5` | `m=9, deg 433332, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=66 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -9, 33, -62, 59, -22` |
| 950 | `aaee8f2c` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 1-4 1-5 2-4 2-5 3-5` | `m=9, deg 433332, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=64 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -9, 33, -61, 56, -20` |
| 951 | `04f8a993` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-4 2-5 3-5` | `m=9, deg 433332, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=69 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -9, 34, -66, 64, -24` |
| 952 | `9494ef00` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 1-4 1-5 2-4 3-5 4-5` | `m=9, deg 443322, \|Aut\|=2, comp 1, diam 3, girth 3, omega 3, alpha 2, chi 3, tau=55 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -9, 32, -56, 48, -16` |
| 953 | `c3c7698d` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 1-4 2-4 2-5 3-5 4-5` | `m=9, deg 443322, \|Aut\|=4, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=56 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -9, 32, -57, 51, -18` |
| 954 | `05321ffa` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-4 2-5 4-5` | `m=9, deg 443322, \|Aut\|=4, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=60 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -9, 33, -61, 56, -20` |
| 955 | `0bd9a746` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 2-4 2-5 3-5 4-5` | `m=9, deg 443322, \|Aut\|=1, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=61 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -9, 33, -61, 56, -20` |
| 956 | `c1a73726` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-4 2-5 3-4 3-5` | `m=9, deg 443322, \|Aut\|=8, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=64 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -9, 34, -65, 61, -22` |
| 957 | `f61439b9` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 1-4 1-5 2-4 2-5 4-5` | `m=9, deg 443331, \|Aut\|=4, comp 1, diam 3, girth 3, omega 4, alpha 2, chi 4, tau=40 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -9, 31, -51, 40, -12` |
| 958 | `04150d9b` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-4 3-5 4-5` | `m=9, deg 443331, \|Aut\|=2, comp 1, diam 3, girth 3, omega 3, alpha 3, chi 3, tau=45 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -9, 32, -55, 45, -14` |
| 959 | `14a42e01` | `Row` | `n=6: edges 0-3 0-4 1-3 1-5 2-4 2-5 3-4 3-5 4-5` | `m=9, deg 444222, \|Aut\|=6, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=54 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -9, 32, -56, 48, -16` |
| 960 | `6b3e340b` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 2-5 3-4 3-5 4-5` | `m=9, deg 444321, \|Aut\|=2, comp 1, diam 3, girth 3, omega 4, alpha 3, chi 4, tau=40 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -9, 31, -51, 40, -12` |
| 961 | `5598f5e4` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 3-4 3-5 4-5` | `m=9, deg 444330, \|Aut\|=12, comp 2, diam inf, girth 3, omega 4, alpha 3, chi 4, tau=0 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -9, 29, -39, 18, 0` |
| 962 | `061b8422` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 1-5 2-4 2-5 3-5 4-5` | `m=9, deg 533322, \|Aut\|=12, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=48 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -9, 31, -51, 40, -12` |
| 963 | `0b12f0b1` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-5 2-4 2-5 3-5 4-5` | `m=9, deg 533322, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=55 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -9, 32, -56, 48, -16` |
| 964 | `a9a43c28` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-5 3-5 4-5` | `m=9, deg 533331, \|Aut\|=8, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=45 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -9, 32, -55, 45, -14` |
| 965 | `1f03a7e2` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-4 2-5 3-5 4-5` | `m=9, deg 543222, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=52 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -9, 32, -56, 48, -16` |
| 966 | `101ea277` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-5 3-4 3-5 4-5` | `m=9, deg 543321, \|Aut\|=2, comp 1, diam 2, girth 3, omega 4, alpha 3, chi 4, tau=40 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -9, 31, -51, 40, -12` |
| 967 | `a0a427d8` | `Row` | `n=6: edges 0-4 0-5 1-4 1-5 2-4 2-5 3-4 3-5 4-5` | `m=9, deg 552222, \|Aut\|=48, comp 1, diam 2, girth 3, omega 3, alpha 4, chi 3, tau=48 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -9, 32, -56, 48, -16` |
| 968 | `ae713946` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-3 1-4 1-5 2-4 2-5 3-5` | `m=10, deg 443333, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=130 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -10, 41, -85, 87, -34` |
| 969 | `e47b3f7a` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 1-4 1-5 2-4 2-5 3-4 3-5` | `m=10, deg 443333, \|Aut\|=16, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=128 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -10, 41, -84, 84, -32` |
| 970 | `b3c32697` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-3 2-4 2-5 3-5` | `m=10, deg 443333, \|Aut\|=12, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=135 (0 if disconnected), bipartite no, planar no, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -10, 42, -90, 95, -38` |
| 971 | `b4a70337` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-3 1-4 1-5 2-4 2-5 4-5` | `m=10, deg 444332, \|Aut\|=2, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=115 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -10, 40, -80, 79, -30` |
| 972 | `f137b086` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-3 1-4 1-5 2-4 3-5 4-5` | `m=10, deg 444332, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=114 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -10, 40, -79, 76, -28` |
| 973 | `6e89bb1b` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-4 2-5 3-4 3-5` | `m=10, deg 444332, \|Aut\|=4, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=120 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -10, 41, -84, 84, -32` |
| 974 | `a6c6a5da` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-3 1-4 2-5 3-4 3-5 4-5` | `m=10, deg 444422, \|Aut\|=8, comp 1, diam 3, girth 3, omega 4, alpha 2, chi 4, tau=100 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -10, 39, -74, 68, -24` |
| 975 | `764ac75d` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-3 1-4 1-5 3-4 3-5 4-5` | `m=10, deg 444431, \|Aut\|=6, comp 1, diam 3, girth 3, omega 4, alpha 2, chi 4, tau=75 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -10, 38, -68, 57, -18` |
| 976 | `3c6b54b4` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 2-3 2-4 2-5 3-4 3-5 4-5` | `m=10, deg 444440, \|Aut\|=120, comp 2, diam inf, girth 3, omega 5, alpha 2, chi 5, tau=0 (0 if disconnected), bipartite no, planar no, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -10, 35, -50, 24, 0` |
| 977 | `dac84fe7` | `Row` | `n=6: edges 0-2 0-3 0-5 1-3 1-4 1-5 2-4 2-5 3-5 4-5` | `m=10, deg 533333, \|Aut\|=10, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 4, tau=121 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -10, 40, -80, 79, -30` |
| 978 | `5ac93e7e` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 1-4 1-5 2-4 2-5 3-5 4-5` | `m=10, deg 543332, \|Aut\|=2, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=104 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -10, 39, -74, 68, -24` |
| 979 | `f83bbc17` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-4 2-5 3-5 4-5` | `m=10, deg 543332, \|Aut\|=2, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=111 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -10, 40, -79, 76, -28` |
| 980 | `312b0781` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-5 2-4 2-5 3-4 3-5 4-5` | `m=10, deg 544322, \|Aut\|=2, comp 1, diam 2, girth 3, omega 4, alpha 3, chi 4, tau=99 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -10, 39, -74, 68, -24` |
| 981 | `594a57da` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-5 3-4 3-5 4-5` | `m=10, deg 544331, \|Aut\|=4, comp 1, diam 2, girth 3, omega 4, alpha 3, chi 4, tau=75 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -10, 38, -68, 57, -18` |
| 982 | `ef0654fc` | `Row` | `n=6: edges 0-3 0-4 0-5 1-4 1-5 2-4 2-5 3-4 3-5 4-5` | `m=10, deg 553322, \|Aut\|=8, comp 1, diam 2, girth 3, omega 4, alpha 3, chi 4, tau=96 (0 if disconnected), bipartite no, planar yes, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -10, 39, -74, 68, -24` |
| 983 | `90e521d0` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-3 1-4 1-5 2-3 2-4 2-5 3-5` | `m=11, deg 444433, \|Aut\|=8, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=225 (0 if disconnected), bipartite no, planar no, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -11, 49, -109, 118, -48` |
| 984 | `7dce3b74` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-3 1-4 1-5 2-4 2-5 3-4 3-5` | `m=11, deg 444433, \|Aut\|=4, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=224 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -11, 49, -108, 115, -46` |
| 985 | `a8b62b1f` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-4 1-5 2-3 2-4 2-5 3-4 3-5` | `m=11, deg 444442, \|Aut\|=12, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=200 (0 if disconnected), bipartite no, planar no, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -11, 48, -103, 107, -42` |
| 986 | `af7ff19c` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-3 1-4 1-5 2-4 2-5 3-5 4-5` | `m=11, deg 544333, \|Aut\|=2, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=209 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -11, 48, -103, 107, -42` |
| 987 | `5de5484b` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-3 2-4 2-5 3-5 4-5` | `m=11, deg 544333, \|Aut\|=12, comp 1, diam 2, girth 3, omega 3, alpha 3, chi 3, tau=216 (0 if disconnected), bipartite no, planar no, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -11, 49, -108, 115, -46` |
| 988 | `bcc025e1` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-3 1-4 1-5 2-5 3-4 3-5 4-5` | `m=11, deg 544432, \|Aut\|=2, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=185 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -11, 47, -97, 96, -36` |
| 989 | `ffbbedb1` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-5 2-3 2-4 2-5 3-4 3-5 4-5` | `m=11, deg 544441, \|Aut\|=24, comp 1, diam 2, girth 3, omega 5, alpha 2, chi 5, tau=125 (0 if disconnected), bipartite no, planar no, Hamilton cycle no, P(x) coeffs x**6..x**1: 1, -11, 45, -85, 74, -24` |
| 990 | `1abad2b0` | `Row` | `n=6: edges 0-2 0-4 0-5 1-3 1-4 1-5 2-4 2-5 3-4 3-5 4-5` | `m=11, deg 553333, \|Aut\|=16, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=192 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -11, 47, -97, 96, -36` |
| 991 | `6505eb9f` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-4 2-5 3-4 3-5 4-5` | `m=11, deg 554332, \|Aut\|=4, comp 1, diam 2, girth 3, omega 4, alpha 3, chi 4, tau=180 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -11, 47, -97, 96, -36` |
| 992 | `9597cd8c` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-2 1-3 1-4 1-5 2-4 2-5 3-4 3-5` | `m=12, deg 444444, \|Aut\|=48, comp 1, diam 2, girth 3, omega 3, alpha 2, chi 3, tau=384 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -12, 58, -137, 154, -64` |
| 993 | `0540e812` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-3 1-4 1-5 2-3 2-4 2-5 3-5 4-5` | `m=12, deg 544443, \|Aut\|=4, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=360 (0 if disconnected), bipartite no, planar no, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -12, 57, -132, 146, -60` |
| 994 | `83c8b186` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-3 1-4 1-5 2-4 2-5 3-4 3-5 4-5` | `m=12, deg 554433, \|Aut\|=4, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=336 (0 if disconnected), bipartite no, planar yes, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -12, 56, -126, 135, -54` |
| 995 | `eefbc073` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-4 1-5 2-3 2-4 2-5 3-4 3-5 4-5` | `m=12, deg 554442, \|Aut\|=12, comp 1, diam 2, girth 3, omega 5, alpha 2, chi 5, tau=300 (0 if disconnected), bipartite no, planar no, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -12, 55, -120, 124, -48` |
| 996 | `a390f13b` | `Row` | `n=6: edges 0-3 0-4 0-5 1-3 1-4 1-5 2-3 2-4 2-5 3-4 3-5 4-5` | `m=12, deg 555333, \|Aut\|=36, comp 1, diam 2, girth 3, omega 4, alpha 3, chi 4, tau=324 (0 if disconnected), bipartite no, planar no, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -12, 56, -126, 135, -54` |
| 997 | `344a41de` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-2 1-3 1-4 1-5 2-4 2-5 3-4 3-5 4-5` | `m=13, deg 554444, \|Aut\|=16, comp 1, diam 2, girth 3, omega 4, alpha 2, chi 4, tau=576 (0 if disconnected), bipartite no, planar no, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -13, 66, -161, 185, -78` |
| 998 | `e8a1dacc` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-3 1-4 1-5 2-3 2-4 2-5 3-4 3-5 4-5` | `m=13, deg 555443, \|Aut\|=12, comp 1, diam 2, girth 3, omega 5, alpha 2, chi 5, tau=540 (0 if disconnected), bipartite no, planar no, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -13, 65, -155, 174, -72` |
| 999 | `d19da644` | `Row` | `n=6: edges 0-2 0-3 0-4 0-5 1-2 1-3 1-4 1-5 2-3 2-4 2-5 3-4 3-5 4-5` | `m=14, deg 555544, \|Aut\|=48, comp 1, diam 2, girth 3, omega 5, alpha 2, chi 5, tau=864 (0 if disconnected), bipartite no, planar no, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -14, 75, -190, 224, -96` |
| 1000 | `33ea4f82` | `Row` | `n=6: edges 0-1 0-2 0-3 0-4 0-5 1-2 1-3 1-4 1-5 2-3 2-4 2-5 3-4 3-5 4-5` | `m=15, deg 555555, \|Aut\|=720, comp 1, diam 1, girth 3, omega 6, alpha 1, chi 6, tau=1296 (0 if disconnected), bipartite no, planar no, Hamilton cycle yes, P(x) coeffs x**6..x**1: 1, -15, 85, -225, 274, -120` |


#### P16.C02 Atlas Of All Unlabelled Trees On Up To Ten Vertices  (leaves 1001..1201, 201 leaves)

| ord | key | kind | expression | invariants (all computed exactly) |
|---:|:---|:---|:---|:---|
| | | | **Atlas of unlabelled trees on n = 1..10 vertices (1, 1, 1, 2, 3, 6, 11, 23, 47, 106 trees)** | |
| 1001 | `5066e0bd` | `Row` | `n=1: edges none` | `leaves 0, deg 0, diam 0, centre size 1, \|Aut\|=1, Wiener index 0, subtrees 1, matching number 0, alpha 1` |
| 1002 | `1a5c9c18` | `Row` | `n=2: edges 0-1` | `leaves 2, deg 11, diam 1, centre size 2, \|Aut\|=2, Wiener index 1, subtrees 3, matching number 1, alpha 1` |
| 1003 | `0bec58ec` | `Row` | `n=3: edges 0-1 0-2` | `leaves 2, deg 211, diam 2, centre size 1, \|Aut\|=2, Wiener index 4, subtrees 6, matching number 1, alpha 2` |
| 1004 | `19733440` | `Row` | `n=4: edges 0-1 0-2 1-3` | `leaves 2, deg 2211, diam 3, centre size 2, \|Aut\|=2, Wiener index 10, subtrees 10, matching number 2, alpha 2` |
| 1005 | `0e54f5df` | `Row` | `n=4: edges 0-1 0-2 0-3` | `leaves 3, deg 3111, diam 2, centre size 1, \|Aut\|=6, Wiener index 9, subtrees 11, matching number 1, alpha 3` |
| 1006 | `0140b8b4` | `Row` | `n=5: edges 0-1 0-2 1-3 2-4` | `leaves 2, deg 22211, diam 4, centre size 1, \|Aut\|=2, Wiener index 20, subtrees 15, matching number 2, alpha 3` |
| 1007 | `1c2a639c` | `Row` | `n=5: edges 0-1 0-2 0-3 1-4` | `leaves 3, deg 32111, diam 3, centre size 2, \|Aut\|=2, Wiener index 18, subtrees 17, matching number 2, alpha 3` |
| 1008 | `b1fad3b3` | `Row` | `n=5: edges 0-1 0-2 0-3 0-4` | `leaves 4, deg 41111, diam 2, centre size 1, \|Aut\|=24, Wiener index 16, subtrees 20, matching number 1, alpha 4` |
| 1009 | `ab4b09a0` | `Row` | `n=6: edges 0-1 0-2 1-3 2-4 3-5` | `leaves 2, deg 222211, diam 5, centre size 2, \|Aut\|=2, Wiener index 35, subtrees 21, matching number 3, alpha 3` |
| 1010 | `20b24c02` | `Row` | `n=6: edges 0-1 0-2 0-3 1-4 1-5` | `leaves 4, deg 331111, diam 3, centre size 2, \|Aut\|=8, Wiener index 29, subtrees 28, matching number 2, alpha 4` |
| 1011 | `f3891ac7` | `Row` | `n=6: edges 0-1 0-2 0-3 1-4 2-5` | `leaves 3, deg 322111, diam 4, centre size 1, \|Aut\|=2, Wiener index 31, subtrees 25, matching number 3, alpha 3` |
| 1012 | `ead2efcd` | `Row` | `n=6: edges 0-1 0-2 0-3 1-4 4-5` | `leaves 3, deg 322111, diam 4, centre size 1, \|Aut\|=2, Wiener index 32, subtrees 24, matching number 2, alpha 4` |
| 1013 | `9c92dfa7` | `Row` | `n=6: edges 0-1 0-2 0-3 0-4 1-5` | `leaves 4, deg 421111, diam 3, centre size 2, \|Aut\|=6, Wiener index 28, subtrees 30, matching number 2, alpha 4` |
| 1014 | `afc4b258` | `Row` | `n=6: edges 0-1 0-2 0-3 0-4 0-5` | `leaves 5, deg 511111, diam 2, centre size 1, \|Aut\|=120, Wiener index 25, subtrees 37, matching number 1, alpha 5` |
| 1015 | `52475e5c` | `Row` | `n=7: edges 0-1 0-2 1-3 2-4 3-5 4-6` | `leaves 2, deg 2222211, diam 6, centre size 1, \|Aut\|=2, Wiener index 56, subtrees 28, matching number 3, alpha 4` |
| 1016 | `62cf63ac` | `Row` | `n=7: edges 0-1 0-2 0-3 1-4 2-5 3-6` | `leaves 3, deg 3222111, diam 4, centre size 1, \|Aut\|=6, Wiener index 48, subtrees 36, matching number 3, alpha 4` |
| 1017 | `4f2a6ca8` | `Row` | `n=7: edges 0-1 0-2 0-3 1-4 1-5 2-6` | `leaves 4, deg 3321111, diam 4, centre size 1, \|Aut\|=2, Wiener index 46, subtrees 40, matching number 3, alpha 4` |
| 1018 | `2d7a99b3` | `Row` | `n=7: edges 0-1 0-2 0-3 1-4 4-5 4-6` | `leaves 4, deg 3321111, diam 4, centre size 1, \|Aut\|=8, Wiener index 48, subtrees 37, matching number 2, alpha 5` |
| 1019 | `84b76ac9` | `Row` | `n=7: edges 0-1 0-2 0-3 1-4 2-5 4-6` | `leaves 3, deg 3222111, diam 5, centre size 2, \|Aut\|=1, Wiener index 50, subtrees 34, matching number 3, alpha 4` |
| 1020 | `285c64c4` | `Row` | `n=7: edges 0-1 0-2 0-3 1-4 4-5 5-6` | `leaves 3, deg 3222111, diam 5, centre size 2, \|Aut\|=2, Wiener index 52, subtrees 32, matching number 3, alpha 4` |
| 1021 | `58da94a6` | `Row` | `n=7: edges 0-1 0-2 0-3 0-4 1-5 1-6` | `leaves 5, deg 4311111, diam 3, centre size 2, \|Aut\|=12, Wiener index 42, subtrees 49, matching number 2, alpha 5` |
| 1022 | `a403f51b` | `Row` | `n=7: edges 0-1 0-2 0-3 0-4 1-5 2-6` | `leaves 4, deg 4221111, diam 4, centre size 1, \|Aut\|=4, Wiener index 44, subtrees 44, matching number 3, alpha 4` |
| 1023 | `0c3a5952` | `Row` | `n=7: edges 0-1 0-2 0-3 0-4 1-5 5-6` | `leaves 4, deg 4221111, diam 4, centre size 1, \|Aut\|=6, Wiener index 46, subtrees 41, matching number 2, alpha 5` |
| 1024 | `a793dde3` | `Row` | `n=7: edges 0-1 0-2 0-3 0-4 0-5 1-6` | `leaves 5, deg 5211111, diam 3, centre size 2, \|Aut\|=24, Wiener index 40, subtrees 55, matching number 2, alpha 5` |
| 1025 | `21d70eb4` | `Row` | `n=7: edges 0-1 0-2 0-3 0-4 0-5 0-6` | `leaves 6, deg 6111111, diam 2, centre size 1, \|Aut\|=720, Wiener index 36, subtrees 70, matching number 1, alpha 6` |
| 1026 | `3dceb308` | `Row` | `n=8: edges 0-1 0-2 1-3 2-4 3-5 4-6 5-7` | `leaves 2, deg 22222211, diam 7, centre size 2, \|Aut\|=2, Wiener index 84, subtrees 36, matching number 4, alpha 4` |
| 1027 | `2aaa61fe` | `Row` | `n=8: edges 0-1 0-2 0-3 1-4 1-5 2-6 3-7` | `leaves 4, deg 33221111, diam 4, centre size 1, \|Aut\|=4, Wiener index 67, subtrees 57, matching number 3, alpha 5` |
| 1028 | `17788f4d` | `Row` | `n=8: edges 0-1 0-2 0-3 1-4 1-5 2-6 2-7` | `leaves 5, deg 33311111, diam 4, centre size 1, \|Aut\|=8, Wiener index 65, subtrees 63, matching number 3, alpha 5` |
| 1029 | `a21605d7` | `Row` | `n=8: edges 0-1 0-2 0-3 1-4 2-5 3-6 4-7` | `leaves 3, deg 32222111, diam 5, centre size 2, \|Aut\|=2, Wiener index 72, subtrees 48, matching number 4, alpha 4` |
| 1030 | `8985f307` | `Row` | `n=8: edges 0-1 0-2 0-3 1-4 1-5 2-6 4-7` | `leaves 4, deg 33221111, diam 5, centre size 2, \|Aut\|=2, Wiener index 68, subtrees 56, matching number 4, alpha 4` |
| 1031 | `e3c9e241` | `Row` | `n=8: edges 0-1 0-2 0-3 1-4 1-5 2-6 6-7` | `leaves 4, deg 33221111, diam 5, centre size 2, \|Aut\|=2, Wiener index 70, subtrees 53, matching number 3, alpha 5` |
| 1032 | `d25efc2c` | `Row` | `n=8: edges 0-1 0-2 0-3 1-4 2-5 4-6 4-7` | `leaves 4, deg 33221111, diam 5, centre size 2, \|Aut\|=2, Wiener index 71, subtrees 51, matching number 3, alpha 5` |
| 1033 | `d8df7f9c` | `Row` | `n=8: edges 0-1 0-2 0-3 1-4 4-5 5-6 5-7` | `leaves 4, deg 33221111, diam 5, centre size 2, \|Aut\|=8, Wiener index 74, subtrees 47, matching number 3, alpha 5` |
| 1034 | `bf40b133` | `Row` | `n=8: edges 0-1 0-2 0-3 1-4 2-5 4-6 5-7` | `leaves 3, deg 32222111, diam 6, centre size 1, \|Aut\|=2, Wiener index 75, subtrees 45, matching number 3, alpha 5` |
| 1035 | `3d063e2e` | `Row` | `n=8: edges 0-1 0-2 0-3 1-4 2-5 4-6 6-7` | `leaves 3, deg 32222111, diam 6, centre size 1, \|Aut\|=1, Wiener index 76, subtrees 44, matching number 4, alpha 4` |
| 1036 | `afb654ad` | `Row` | `n=8: edges 0-1 0-2 0-3 1-4 4-5 5-6 6-7` | `leaves 3, deg 32222111, diam 6, centre size 1, \|Aut\|=2, Wiener index 79, subtrees 41, matching number 3, alpha 5` |
| 1037 | `4c1b3286` | `Row` | `n=8: edges 0-1 0-2 0-3 0-4 1-5 1-6 1-7` | `leaves 6, deg 44111111, diam 3, centre size 2, \|Aut\|=72, Wiener index 58, subtrees 86, matching number 2, alpha 6` |
| 1038 | `c1ccdcdf` | `Row` | `n=8: edges 0-1 0-2 0-3 0-4 1-5 2-6 3-7` | `leaves 4, deg 42221111, diam 4, centre size 1, \|Aut\|=6, Wiener index 64, subtrees 64, matching number 4, alpha 4` |
| 1039 | `ef435a8b` | `Row` | `n=8: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7` | `leaves 5, deg 43211111, diam 4, centre size 1, \|Aut\|=4, Wiener index 62, subtrees 71, matching number 3, alpha 5` |
| 1040 | `286c9eaa` | `Row` | `n=8: edges 0-1 0-2 0-3 0-4 1-5 1-6 5-7` | `leaves 5, deg 43211111, diam 4, centre size 1, \|Aut\|=6, Wiener index 63, subtrees 69, matching number 3, alpha 5` |
| 1041 | `a596df5e` | `Row` | `n=8: edges 0-1 0-2 0-3 0-4 1-5 5-6 5-7` | `leaves 5, deg 43211111, diam 4, centre size 1, \|Aut\|=12, Wiener index 66, subtrees 62, matching number 2, alpha 6` |
| 1042 | `cfc042a5` | `Row` | `n=8: edges 0-1 0-2 0-3 0-4 1-5 2-6 5-7` | `leaves 4, deg 42221111, diam 5, centre size 2, \|Aut\|=2, Wiener index 67, subtrees 59, matching number 3, alpha 5` |
| 1043 | `290e86e3` | `Row` | `n=8: edges 0-1 0-2 0-3 0-4 1-5 5-6 6-7` | `leaves 4, deg 42221111, diam 5, centre size 2, \|Aut\|=6, Wiener index 71, subtrees 53, matching number 3, alpha 5` |
| 1044 | `6d508e61` | `Row` | `n=8: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7` | `leaves 6, deg 53111111, diam 3, centre size 2, \|Aut\|=48, Wiener index 57, subtrees 90, matching number 2, alpha 6` |
| 1045 | `16c8a1b0` | `Row` | `n=8: edges 0-1 0-2 0-3 0-4 0-5 1-6 2-7` | `leaves 5, deg 52211111, diam 4, centre size 1, \|Aut\|=12, Wiener index 59, subtrees 81, matching number 3, alpha 5` |
| 1046 | `ca28665c` | `Row` | `n=8: edges 0-1 0-2 0-3 0-4 0-5 1-6 6-7` | `leaves 5, deg 52211111, diam 4, centre size 1, \|Aut\|=24, Wiener index 62, subtrees 74, matching number 2, alpha 6` |
| 1047 | `2ec6e988` | `Row` | `n=8: edges 0-1 0-2 0-3 0-4 0-5 0-6 1-7` | `leaves 6, deg 62111111, diam 3, centre size 2, \|Aut\|=120, Wiener index 54, subtrees 104, matching number 2, alpha 6` |
| 1048 | `8b09eb1f` | `Row` | `n=8: edges 0-1 0-2 0-3 0-4 0-5 0-6 0-7` | `leaves 7, deg 71111111, diam 2, centre size 1, \|Aut\|=5040, Wiener index 49, subtrees 135, matching number 1, alpha 7` |
| 1049 | `8a59eb54` | `Row` | `n=9: edges 0-1 0-2 1-3 2-4 3-5 4-6 5-7 6-8` | `leaves 2, deg 222222211, diam 8, centre size 1, \|Aut\|=2, Wiener index 120, subtrees 45, matching number 4, alpha 5` |
| 1050 | `e4cfdbf4` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 1-5 2-6 2-7 3-8` | `leaves 5, deg 333211111, diam 4, centre size 1, \|Aut\|=8, Wiener index 90, subtrees 90, matching number 3, alpha 6` |
| 1051 | `24b5e224` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 1-5 2-6 3-7 4-8` | `leaves 4, deg 332221111, diam 5, centre size 2, \|Aut\|=2, Wiener index 94, subtrees 79, matching number 4, alpha 5` |
| 1052 | `c6223abe` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 1-5 2-6 3-7 6-8` | `leaves 4, deg 332221111, diam 5, centre size 2, \|Aut\|=2, Wiener index 96, subtrees 75, matching number 4, alpha 5` |
| 1053 | `5712cfbb` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 2-5 3-6 4-7 4-8` | `leaves 4, deg 332221111, diam 5, centre size 2, \|Aut\|=4, Wiener index 98, subtrees 71, matching number 4, alpha 5` |
| 1054 | `cfa70079` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 1-5 2-6 2-7 4-8` | `leaves 5, deg 333211111, diam 5, centre size 2, \|Aut\|=2, Wiener index 92, subtrees 87, matching number 4, alpha 5` |
| 1055 | `9a904e4b` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 1-5 2-6 6-7 6-8` | `leaves 5, deg 333211111, diam 5, centre size 2, \|Aut\|=4, Wiener index 96, subtrees 78, matching number 3, alpha 6` |
| 1056 | `4a7ed73c` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 2-5 3-6 4-7 5-8` | `leaves 3, deg 322222111, diam 6, centre size 1, \|Aut\|=2, Wiener index 102, subtrees 63, matching number 4, alpha 5` |
| 1057 | `ec3ae1b6` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 2-5 3-6 4-7 7-8` | `leaves 3, deg 322222111, diam 6, centre size 1, \|Aut\|=2, Wiener index 104, subtrees 61, matching number 4, alpha 5` |
| 1058 | `2896b37d` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 1-5 2-6 4-7 6-8` | `leaves 4, deg 332221111, diam 6, centre size 1, \|Aut\|=1, Wiener index 98, subtrees 73, matching number 4, alpha 5` |
| 1059 | `0d5dbb8c` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 1-5 2-6 6-7 7-8` | `leaves 4, deg 332221111, diam 6, centre size 1, \|Aut\|=2, Wiener index 102, subtrees 67, matching number 4, alpha 5` |
| 1060 | `77c27dd5` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 2-5 4-6 4-7 5-8` | `leaves 4, deg 332221111, diam 6, centre size 1, \|Aut\|=2, Wiener index 102, subtrees 66, matching number 3, alpha 6` |
| 1061 | `38993044` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 2-5 4-6 4-7 6-8` | `leaves 4, deg 332221111, diam 6, centre size 1, \|Aut\|=2, Wiener index 100, subtrees 69, matching number 4, alpha 5` |
| 1062 | `7ec522aa` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 2-5 4-6 6-7 6-8` | `leaves 4, deg 332221111, diam 6, centre size 1, \|Aut\|=2, Wiener index 104, subtrees 63, matching number 4, alpha 5` |
| 1063 | `a550ea73` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 4-5 5-6 6-7 6-8` | `leaves 4, deg 332221111, diam 6, centre size 1, \|Aut\|=8, Wiener index 108, subtrees 58, matching number 3, alpha 6` |
| 1064 | `00f01625` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 2-5 4-6 5-7 6-8` | `leaves 3, deg 322222111, diam 7, centre size 2, \|Aut\|=1, Wiener index 108, subtrees 57, matching number 4, alpha 5` |
| 1065 | `8be36431` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 2-5 4-6 6-7 7-8` | `leaves 3, deg 322222111, diam 7, centre size 2, \|Aut\|=1, Wiener index 110, subtrees 55, matching number 4, alpha 5` |
| 1066 | `97cf6f54` | `Row` | `n=9: edges 0-1 0-2 0-3 1-4 4-5 5-6 6-7 7-8` | `leaves 3, deg 322222111, diam 7, centre size 2, \|Aut\|=2, Wiener index 114, subtrees 51, matching number 4, alpha 5` |
| 1067 | `a498b163` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 2-6 3-7 4-8` | `leaves 4, deg 422221111, diam 4, centre size 1, \|Aut\|=24, Wiener index 88, subtrees 93, matching number 4, alpha 5` |
| 1068 | `41bb9c22` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 3-8` | `leaves 5, deg 432211111, diam 4, centre size 1, \|Aut\|=4, Wiener index 86, subtrees 103, matching number 4, alpha 5` |
| 1069 | `daa45876` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 1-6 5-7 6-8` | `leaves 5, deg 432211111, diam 4, centre size 1, \|Aut\|=12, Wiener index 88, subtrees 98, matching number 3, alpha 6` |
| 1070 | `4ed9dda9` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 2-8` | `leaves 6, deg 433111111, diam 4, centre size 1, \|Aut\|=16, Wiener index 84, subtrees 114, matching number 3, alpha 6` |
| 1071 | `457c467b` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 1-6 5-7 5-8` | `leaves 6, deg 433111111, diam 4, centre size 1, \|Aut\|=12, Wiener index 86, subtrees 108, matching number 3, alpha 6` |
| 1072 | `9b768e76` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 1-6 1-7 2-8` | `leaves 6, deg 442111111, diam 4, centre size 1, \|Aut\|=12, Wiener index 82, subtrees 124, matching number 3, alpha 6` |
| 1073 | `3ff2d8df` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 5-6 5-7 5-8` | `leaves 6, deg 442111111, diam 4, centre size 1, \|Aut\|=72, Wiener index 88, subtrees 103, matching number 2, alpha 7` |
| 1074 | `97173644` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 2-6 3-7 5-8` | `leaves 4, deg 422221111, diam 5, centre size 2, \|Aut\|=2, Wiener index 92, subtrees 85, matching number 4, alpha 5` |
| 1075 | `64a089e4` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 5-8` | `leaves 5, deg 432211111, diam 5, centre size 2, \|Aut\|=2, Wiener index 88, subtrees 99, matching number 4, alpha 5` |
| 1076 | `060ce27e` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 7-8` | `leaves 5, deg 432211111, diam 5, centre size 2, \|Aut\|=4, Wiener index 90, subtrees 94, matching number 3, alpha 6` |
| 1077 | `78614d6d` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 1-6 5-7 7-8` | `leaves 5, deg 432211111, diam 5, centre size 2, \|Aut\|=6, Wiener index 92, subtrees 90, matching number 3, alpha 6` |
| 1078 | `54c60b4a` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 2-6 5-7 5-8` | `leaves 5, deg 432211111, diam 5, centre size 2, \|Aut\|=4, Wiener index 92, subtrees 88, matching number 3, alpha 6` |
| 1079 | `d42d683a` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 5-6 5-7 6-8` | `leaves 5, deg 432211111, diam 5, centre size 2, \|Aut\|=6, Wiener index 94, subtrees 84, matching number 3, alpha 6` |
| 1080 | `a121a975` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 5-6 6-7 6-8` | `leaves 5, deg 432211111, diam 5, centre size 2, \|Aut\|=12, Wiener index 98, subtrees 76, matching number 3, alpha 6` |
| 1081 | `3f4f10ef` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 2-6 5-7 6-8` | `leaves 4, deg 422221111, diam 6, centre size 1, \|Aut\|=4, Wiener index 96, subtrees 78, matching number 3, alpha 6` |
| 1082 | `22baff40` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 2-6 5-7 7-8` | `leaves 4, deg 422221111, diam 6, centre size 1, \|Aut\|=2, Wiener index 98, subtrees 75, matching number 4, alpha 5` |
| 1083 | `0364b47e` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 1-5 5-6 6-7 7-8` | `leaves 4, deg 422221111, diam 6, centre size 1, \|Aut\|=6, Wiener index 104, subtrees 66, matching number 3, alpha 6` |
| 1084 | `e11e025e` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7 1-8` | `leaves 7, deg 541111111, diam 3, centre size 2, \|Aut\|=144, Wiener index 76, subtrees 159, matching number 2, alpha 7` |
| 1085 | `8dae6973` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 0-5 1-6 2-7 3-8` | `leaves 5, deg 522211111, diam 4, centre size 1, \|Aut\|=12, Wiener index 82, subtrees 119, matching number 4, alpha 5` |
| 1086 | `4bf5f063` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7 2-8` | `leaves 6, deg 532111111, diam 4, centre size 1, \|Aut\|=12, Wiener index 80, subtrees 132, matching number 3, alpha 6` |
| 1087 | `07060fc7` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7 6-8` | `leaves 6, deg 532111111, diam 4, centre size 1, \|Aut\|=24, Wiener index 82, subtrees 126, matching number 3, alpha 6` |
| 1088 | `25e24ccc` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 0-5 1-6 6-7 6-8` | `leaves 6, deg 532111111, diam 4, centre size 1, \|Aut\|=48, Wiener index 86, subtrees 111, matching number 2, alpha 7` |
| 1089 | `2b8ca668` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 0-5 1-6 2-7 6-8` | `leaves 5, deg 522211111, diam 5, centre size 2, \|Aut\|=6, Wiener index 86, subtrees 108, matching number 3, alpha 6` |
| 1090 | `b314df8b` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 0-5 1-6 6-7 7-8` | `leaves 5, deg 522211111, diam 5, centre size 2, \|Aut\|=24, Wiener index 92, subtrees 94, matching number 3, alpha 6` |
| 1091 | `e0d7937d` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 0-5 0-6 1-7 1-8` | `leaves 7, deg 631111111, diam 3, centre size 2, \|Aut\|=240, Wiener index 74, subtrees 171, matching number 2, alpha 7` |
| 1092 | `20bff9cc` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 0-5 0-6 1-7 2-8` | `leaves 6, deg 622111111, diam 4, centre size 1, \|Aut\|=48, Wiener index 76, subtrees 154, matching number 3, alpha 6` |
| 1093 | `e9a1462f` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 0-5 0-6 1-7 7-8` | `leaves 6, deg 622111111, diam 4, centre size 1, \|Aut\|=120, Wiener index 80, subtrees 139, matching number 2, alpha 7` |
| 1094 | `7e05d24c` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 0-5 0-6 0-7 1-8` | `leaves 7, deg 721111111, diam 3, centre size 2, \|Aut\|=720, Wiener index 70, subtrees 201, matching number 2, alpha 7` |
| 1095 | `0b38650b` | `Row` | `n=9: edges 0-1 0-2 0-3 0-4 0-5 0-6 0-7 0-8` | `leaves 8, deg 811111111, diam 2, centre size 1, \|Aut\|=40320, Wiener index 64, subtrees 264, matching number 1, alpha 8` |
| 1096 | `e0f29b95` | `Row` | `n=10: edges 0-1 0-2 1-3 2-4 3-5 4-6 5-7 6-8 7-9` | `leaves 2, deg 2222222211, diam 9, centre size 2, \|Aut\|=2, Wiener index 165, subtrees 55, matching number 5, alpha 5` |
| 1097 | `dc0819c9` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 2-7 3-8 3-9` | `leaves 6, deg 3333111111, diam 4, centre size 1, \|Aut\|=48, Wiener index 117, subtrees 143, matching number 3, alpha 7` |
| 1098 | `8d7f7e67` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 3-7 4-8 5-9` | `leaves 4, deg 3322221111, diam 5, centre size 2, \|Aut\|=8, Wiener index 125, subtrees 111, matching number 5, alpha 5` |
| 1099 | `812c8f0c` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 2-7 3-8 4-9` | `leaves 5, deg 3332211111, diam 5, centre size 2, \|Aut\|=2, Wiener index 122, subtrees 124, matching number 4, alpha 6` |
| 1100 | `2c8c4720` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 2-7 3-8 8-9` | `leaves 5, deg 3332211111, diam 5, centre size 2, \|Aut\|=8, Wiener index 124, subtrees 118, matching number 4, alpha 6` |
| 1101 | `75d2feec` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 2-7 4-8 5-9` | `leaves 5, deg 3332211111, diam 5, centre size 2, \|Aut\|=4, Wiener index 123, subtrees 122, matching number 4, alpha 6` |
| 1102 | `d2f4b278` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 3-7 6-8 6-9` | `leaves 5, deg 3332211111, diam 5, centre size 2, \|Aut\|=4, Wiener index 127, subtrees 110, matching number 4, alpha 6` |
| 1103 | `5aa11fa3` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 2-7 4-8 4-9` | `leaves 6, deg 3333111111, diam 5, centre size 2, \|Aut\|=8, Wiener index 121, subtrees 134, matching number 4, alpha 6` |
| 1104 | `5526f81a` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 3-6 4-7 5-8 6-9` | `leaves 3, deg 3222222111, diam 6, centre size 1, \|Aut\|=6, Wiener index 138, subtrees 82, matching number 4, alpha 6` |
| 1105 | `caa8c8d2` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 3-7 4-8 6-9` | `leaves 4, deg 3322221111, diam 6, centre size 1, \|Aut\|=1, Wiener index 129, subtrees 103, matching number 5, alpha 5` |
| 1106 | `eda13e4c` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 3-7 4-8 8-9` | `leaves 4, deg 3322221111, diam 6, centre size 1, \|Aut\|=2, Wiener index 130, subtrees 102, matching number 4, alpha 6` |
| 1107 | `47c222df` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 3-7 6-8 7-9` | `leaves 4, deg 3322221111, diam 6, centre size 1, \|Aut\|=4, Wiener index 131, subtrees 98, matching number 4, alpha 6` |
| 1108 | `17f767d6` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 3-7 6-8 8-9` | `leaves 4, deg 3322221111, diam 6, centre size 1, \|Aut\|=2, Wiener index 134, subtrees 94, matching number 4, alpha 6` |
| 1109 | `e11ed362` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 3-6 4-7 4-8 5-9` | `leaves 4, deg 3322221111, diam 6, centre size 1, \|Aut\|=2, Wiener index 134, subtrees 92, matching number 4, alpha 6` |
| 1110 | `ae39cc70` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 3-6 4-7 4-8 7-9` | `leaves 4, deg 3322221111, diam 6, centre size 1, \|Aut\|=2, Wiener index 133, subtrees 95, matching number 5, alpha 5` |
| 1111 | `5e5a46a7` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 3-6 4-7 7-8 7-9` | `leaves 4, deg 3322221111, diam 6, centre size 1, \|Aut\|=4, Wiener index 138, subtrees 86, matching number 4, alpha 6` |
| 1112 | `0d4ac5ed` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 2-7 4-8 6-9` | `leaves 5, deg 3332211111, diam 6, centre size 1, \|Aut\|=2, Wiener index 125, subtrees 119, matching number 5, alpha 5` |
| 1113 | `16ee7387` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 2-7 4-8 8-9` | `leaves 5, deg 3332211111, diam 6, centre size 1, \|Aut\|=2, Wiener index 128, subtrees 112, matching number 4, alpha 6` |
| 1114 | `de2de0e1` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 4-7 6-8 6-9` | `leaves 5, deg 3332211111, diam 6, centre size 1, \|Aut\|=2, Wiener index 130, subtrees 106, matching number 4, alpha 6` |
| 1115 | `ac004a6c` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 6-7 6-8 7-9` | `leaves 5, deg 3332211111, diam 6, centre size 1, \|Aut\|=2, Wiener index 131, subtrees 104, matching number 4, alpha 6` |
| 1116 | `4a68ae15` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 6-7 7-8 7-9` | `leaves 5, deg 3332211111, diam 6, centre size 1, \|Aut\|=4, Wiener index 136, subtrees 94, matching number 4, alpha 6` |
| 1117 | `9cd26a0c` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 4-6 4-7 5-8 5-9` | `leaves 5, deg 3332211111, diam 6, centre size 1, \|Aut\|=8, Wiener index 135, subtrees 95, matching number 3, alpha 7` |
| 1118 | `b96a0649` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 3-6 4-7 5-8 7-9` | `leaves 3, deg 3222222111, diam 7, centre size 2, \|Aut\|=1, Wiener index 141, subtrees 79, matching number 5, alpha 5` |
| 1119 | `e07371ae` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 3-6 4-7 7-8 8-9` | `leaves 3, deg 3222222111, diam 7, centre size 2, \|Aut\|=2, Wiener index 145, subtrees 75, matching number 5, alpha 5` |
| 1120 | `794b6ef2` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 4-7 6-8 7-9` | `leaves 4, deg 3322221111, diam 7, centre size 2, \|Aut\|=2, Wiener index 135, subtrees 94, matching number 4, alpha 6` |
| 1121 | `ffd59a23` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 4-7 6-8 8-9` | `leaves 4, deg 3322221111, diam 7, centre size 2, \|Aut\|=1, Wiener index 137, subtrees 91, matching number 5, alpha 5` |
| 1122 | `90836d98` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 1-5 2-6 6-7 7-8 8-9` | `leaves 4, deg 3322221111, diam 7, centre size 2, \|Aut\|=2, Wiener index 143, subtrees 82, matching number 4, alpha 6` |
| 1123 | `330cfc8d` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 4-6 4-7 5-8 6-9` | `leaves 4, deg 3322221111, diam 7, centre size 2, \|Aut\|=1, Wiener index 138, subtrees 88, matching number 4, alpha 6` |
| 1124 | `3cb0aa27` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 4-6 4-7 5-8 8-9` | `leaves 4, deg 3322221111, diam 7, centre size 2, \|Aut\|=2, Wiener index 142, subtrees 82, matching number 4, alpha 6` |
| 1125 | `1b8d79d9` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 4-6 5-7 6-8 6-9` | `leaves 4, deg 3322221111, diam 7, centre size 2, \|Aut\|=2, Wiener index 143, subtrees 80, matching number 4, alpha 6` |
| 1126 | `bccf3e6b` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 4-6 6-7 6-8 7-9` | `leaves 4, deg 3322221111, diam 7, centre size 2, \|Aut\|=2, Wiener index 141, subtrees 83, matching number 5, alpha 5` |
| 1127 | `bab1f29a` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 4-6 6-7 7-8 7-9` | `leaves 4, deg 3322221111, diam 7, centre size 2, \|Aut\|=2, Wiener index 146, subtrees 76, matching number 4, alpha 6` |
| 1128 | `0f757011` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 4-5 5-6 6-7 7-8 7-9` | `leaves 4, deg 3322221111, diam 7, centre size 2, \|Aut\|=8, Wiener index 151, subtrees 70, matching number 4, alpha 6` |
| 1129 | `36abd16a` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 4-6 5-7 6-8 7-9` | `leaves 3, deg 3222222111, diam 8, centre size 1, \|Aut\|=2, Wiener index 149, subtrees 71, matching number 5, alpha 5` |
| 1130 | `0befe74b` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 4-6 5-7 6-8 8-9` | `leaves 3, deg 3222222111, diam 8, centre size 1, \|Aut\|=1, Wiener index 150, subtrees 70, matching number 4, alpha 6` |
| 1131 | `0f576e3b` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 2-5 4-6 6-7 7-8 8-9` | `leaves 3, deg 3222222111, diam 8, centre size 1, \|Aut\|=1, Wiener index 153, subtrees 67, matching number 5, alpha 5` |
| 1132 | `4cee6c5c` | `Row` | `n=10: edges 0-1 0-2 0-3 1-4 4-5 5-6 6-7 7-8 8-9` | `leaves 3, deg 3222222111, diam 8, centre size 1, \|Aut\|=2, Wiener index 158, subtrees 62, matching number 4, alpha 6` |
| 1133 | `693040a2` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 3-8 4-9` | `leaves 5, deg 4322211111, diam 4, centre size 1, \|Aut\|=12, Wiener index 114, subtrees 150, matching number 4, alpha 6` |
| 1134 | `d24b8e22` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 2-8 3-9` | `leaves 6, deg 4332111111, diam 4, centre size 1, \|Aut\|=8, Wiener index 112, subtrees 166, matching number 4, alpha 6` |
| 1135 | `3bed9f1f` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 5-7 5-8 6-9` | `leaves 6, deg 4332111111, diam 4, centre size 1, \|Aut\|=12, Wiener index 115, subtrees 155, matching number 3, alpha 7` |
| 1136 | `3c0f81bb` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 1-7 2-8 3-9` | `leaves 6, deg 4422111111, diam 4, centre size 1, \|Aut\|=12, Wiener index 110, subtrees 180, matching number 4, alpha 6` |
| 1137 | `d7dffb44` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 1-7 2-8 2-9` | `leaves 7, deg 4431111111, diam 4, centre size 1, \|Aut\|=24, Wiener index 108, subtrees 199, matching number 3, alpha 7` |
| 1138 | `fa0535aa` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 5-7 5-8 5-9` | `leaves 7, deg 4431111111, diam 4, centre size 1, \|Aut\|=72, Wiener index 111, subtrees 185, matching number 3, alpha 7` |
| 1139 | `0697624a` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 2-6 3-7 4-8 5-9` | `leaves 4, deg 4222221111, diam 5, centre size 2, \|Aut\|=6, Wiener index 121, subtrees 123, matching number 5, alpha 5` |
| 1140 | `cd734ed1` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 3-8 5-9` | `leaves 5, deg 4322211111, diam 5, centre size 2, \|Aut\|=2, Wiener index 117, subtrees 143, matching number 5, alpha 5` |
| 1141 | `2c06f637` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 3-8 7-9` | `leaves 5, deg 4322211111, diam 5, centre size 2, \|Aut\|=2, Wiener index 119, subtrees 136, matching number 4, alpha 6` |
| 1142 | `ae715f96` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 5-8 6-9` | `leaves 5, deg 4322211111, diam 5, centre size 2, \|Aut\|=4, Wiener index 118, subtrees 140, matching number 4, alpha 6` |
| 1143 | `870f366f` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 5-7 6-8 7-9` | `leaves 5, deg 4322211111, diam 5, centre size 2, \|Aut\|=6, Wiener index 122, subtrees 128, matching number 4, alpha 6` |
| 1144 | `9075a417` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 2-6 3-7 5-8 5-9` | `leaves 5, deg 4322211111, diam 5, centre size 2, \|Aut\|=4, Wiener index 122, subtrees 126, matching number 4, alpha 6` |
| 1145 | `3d3409b3` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 5-6 5-7 6-8 7-9` | `leaves 5, deg 4322211111, diam 5, centre size 2, \|Aut\|=12, Wiener index 126, subtrees 116, matching number 4, alpha 6` |
| 1146 | `5bb3db14` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 2-8 5-9` | `leaves 6, deg 4332111111, diam 5, centre size 2, \|Aut\|=4, Wiener index 115, subtrees 158, matching number 4, alpha 6` |
| 1147 | `7197c70b` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 5-8 5-9` | `leaves 6, deg 4332111111, diam 5, centre size 2, \|Aut\|=4, Wiener index 116, subtrees 154, matching number 4, alpha 6` |
| 1148 | `09bac213` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 7-8 7-9` | `leaves 6, deg 4332111111, diam 5, centre size 2, \|Aut\|=8, Wiener index 120, subtrees 139, matching number 3, alpha 7` |
| 1149 | `c7202eb8` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 5-7 5-8 7-9` | `leaves 6, deg 4332111111, diam 5, centre size 2, \|Aut\|=6, Wiener index 118, subtrees 148, matching number 4, alpha 6` |
| 1150 | `7354ba6e` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 5-7 7-8 7-9` | `leaves 6, deg 4332111111, diam 5, centre size 2, \|Aut\|=12, Wiener index 123, subtrees 131, matching number 3, alpha 7` |
| 1151 | `d904833c` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 5-6 5-7 6-8 6-9` | `leaves 6, deg 4332111111, diam 5, centre size 2, \|Aut\|=12, Wiener index 124, subtrees 127, matching number 3, alpha 7` |
| 1152 | `b2babc81` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 1-7 2-8 5-9` | `leaves 6, deg 4422111111, diam 5, centre size 2, \|Aut\|=8, Wiener index 111, subtrees 178, matching number 4, alpha 6` |
| 1153 | `12c8f4ae` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 1-7 2-8 8-9` | `leaves 6, deg 4422111111, diam 5, centre size 2, \|Aut\|=12, Wiener index 115, subtrees 163, matching number 3, alpha 7` |
| 1154 | `8567313d` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 2-6 5-7 5-8 5-9` | `leaves 6, deg 4422111111, diam 5, centre size 2, \|Aut\|=12, Wiener index 119, subtrees 145, matching number 3, alpha 7` |
| 1155 | `c4a26761` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 5-6 6-7 6-8 6-9` | `leaves 6, deg 4422111111, diam 5, centre size 2, \|Aut\|=72, Wiener index 127, subtrees 121, matching number 3, alpha 7` |
| 1156 | `cd9eee82` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 2-6 3-7 5-8 6-9` | `leaves 4, deg 4222221111, diam 6, centre size 1, \|Aut\|=2, Wiener index 126, subtrees 112, matching number 4, alpha 6` |
| 1157 | `f09763fc` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 2-6 3-7 5-8 8-9` | `leaves 4, deg 4222221111, diam 6, centre size 1, \|Aut\|=2, Wiener index 129, subtrees 107, matching number 5, alpha 5` |
| 1158 | `a3532135` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 5-8 7-9` | `leaves 5, deg 4322211111, diam 6, centre size 1, \|Aut\|=2, Wiener index 122, subtrees 130, matching number 4, alpha 6` |
| 1159 | `696eaa38` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 5-8 8-9` | `leaves 5, deg 4322211111, diam 6, centre size 1, \|Aut\|=2, Wiener index 123, subtrees 128, matching number 4, alpha 6` |
| 1160 | `8292c622` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 2-7 7-8 8-9` | `leaves 5, deg 4322211111, diam 6, centre size 1, \|Aut\|=4, Wiener index 127, subtrees 118, matching number 4, alpha 6` |
| 1161 | `f13b8f67` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 1-6 5-7 7-8 8-9` | `leaves 5, deg 4322211111, diam 6, centre size 1, \|Aut\|=6, Wiener index 130, subtrees 112, matching number 4, alpha 6` |
| 1162 | `ef2c9ebc` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 2-6 5-7 5-8 6-9` | `leaves 5, deg 4322211111, diam 6, centre size 1, \|Aut\|=4, Wiener index 127, subtrees 115, matching number 3, alpha 7` |
| 1163 | `535c2533` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 2-6 5-7 5-8 7-9` | `leaves 5, deg 4322211111, diam 6, centre size 1, \|Aut\|=2, Wiener index 126, subtrees 118, matching number 4, alpha 6` |
| 1164 | `41d59a55` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 2-6 5-7 7-8 7-9` | `leaves 5, deg 4322211111, diam 6, centre size 1, \|Aut\|=4, Wiener index 131, subtrees 106, matching number 4, alpha 6` |
| 1165 | `b60c0dc2` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 5-6 5-7 6-8 8-9` | `leaves 5, deg 4322211111, diam 6, centre size 1, \|Aut\|=6, Wiener index 131, subtrees 107, matching number 3, alpha 7` |
| 1166 | `5fbff572` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 5-6 6-7 6-8 7-9` | `leaves 5, deg 4322211111, diam 6, centre size 1, \|Aut\|=6, Wiener index 134, subtrees 100, matching number 4, alpha 6` |
| 1167 | `63211f03` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 5-6 6-7 7-8 7-9` | `leaves 5, deg 4322211111, diam 6, centre size 1, \|Aut\|=12, Wiener index 139, subtrees 91, matching number 3, alpha 7` |
| 1168 | `a36d36ac` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 2-6 5-7 6-8 7-9` | `leaves 4, deg 4222221111, diam 7, centre size 2, \|Aut\|=2, Wiener index 134, subtrees 98, matching number 4, alpha 6` |
| 1169 | `87f059d8` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 2-6 5-7 7-8 8-9` | `leaves 4, deg 4222221111, diam 7, centre size 2, \|Aut\|=2, Wiener index 138, subtrees 92, matching number 4, alpha 6` |
| 1170 | `5b5a88d2` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 1-5 5-6 6-7 7-8 8-9` | `leaves 4, deg 4222221111, diam 7, centre size 2, \|Aut\|=6, Wiener index 146, subtrees 80, matching number 4, alpha 6` |
| 1171 | `40d4ad69` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7 1-8 1-9` | `leaves 8, deg 5511111111, diam 3, centre size 2, \|Aut\|=1152, Wiener index 97, subtrees 296, matching number 2, alpha 8` |
| 1172 | `fccc14f9` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 2-7 3-8 4-9` | `leaves 5, deg 5222211111, diam 4, centre size 1, \|Aut\|=24, Wiener index 109, subtrees 175, matching number 5, alpha 5` |
| 1173 | `5ded3038` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7 2-8 3-9` | `leaves 6, deg 5322111111, diam 4, centre size 1, \|Aut\|=8, Wiener index 107, subtrees 194, matching number 4, alpha 6` |
| 1174 | `efbd58d0` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7 6-8 7-9` | `leaves 6, deg 5322111111, diam 4, centre size 1, \|Aut\|=48, Wiener index 111, subtrees 179, matching number 3, alpha 7` |
| 1175 | `d2baa09f` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7 2-8 2-9` | `leaves 7, deg 5331111111, diam 4, centre size 1, \|Aut\|=48, Wiener index 105, subtrees 215, matching number 3, alpha 7` |
| 1176 | `e43be0d7` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7 6-8 6-9` | `leaves 7, deg 5331111111, diam 4, centre size 1, \|Aut\|=48, Wiener index 109, subtrees 197, matching number 3, alpha 7` |
| 1177 | `a9ac9848` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7 1-8 2-9` | `leaves 7, deg 5421111111, diam 4, centre size 1, \|Aut\|=36, Wiener index 103, subtrees 233, matching number 3, alpha 7` |
| 1178 | `64bcb7ac` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7 1-8 6-9` | `leaves 7, deg 5421111111, diam 4, centre size 1, \|Aut\|=48, Wiener index 104, subtrees 229, matching number 3, alpha 7` |
| 1179 | `956b6482` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 6-7 6-8 6-9` | `leaves 7, deg 5421111111, diam 4, centre size 1, \|Aut\|=144, Wiener index 112, subtrees 184, matching number 2, alpha 8` |
| 1180 | `db10d3ff` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 2-7 3-8 6-9` | `leaves 5, deg 5222211111, diam 5, centre size 2, \|Aut\|=4, Wiener index 114, subtrees 158, matching number 4, alpha 6` |
| 1181 | `7f07db53` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7 2-8 6-9` | `leaves 6, deg 5322111111, diam 5, centre size 2, \|Aut\|=6, Wiener index 110, subtrees 184, matching number 4, alpha 6` |
| 1182 | `5c22ed91` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7 2-8 8-9` | `leaves 6, deg 5322111111, diam 5, centre size 2, \|Aut\|=12, Wiener index 112, subtrees 175, matching number 3, alpha 7` |
| 1183 | `da98333d` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 1-7 6-8 8-9` | `leaves 6, deg 5322111111, diam 5, centre size 2, \|Aut\|=24, Wiener index 116, subtrees 163, matching number 3, alpha 7` |
| 1184 | `fcde86ee` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 2-7 6-8 6-9` | `leaves 6, deg 5322111111, diam 5, centre size 2, \|Aut\|=12, Wiener index 115, subtrees 161, matching number 3, alpha 7` |
| 1185 | `faeba731` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 6-7 6-8 7-9` | `leaves 6, deg 5322111111, diam 5, centre size 2, \|Aut\|=24, Wiener index 119, subtrees 149, matching number 3, alpha 7` |
| 1186 | `9cbc05d8` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 6-7 7-8 7-9` | `leaves 6, deg 5322111111, diam 5, centre size 2, \|Aut\|=48, Wiener index 124, subtrees 133, matching number 3, alpha 7` |
| 1187 | `7121ae4d` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 2-7 6-8 7-9` | `leaves 5, deg 5222211111, diam 6, centre size 1, \|Aut\|=12, Wiener index 119, subtrees 143, matching number 3, alpha 7` |
| 1188 | `8646d3e0` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 2-7 6-8 8-9` | `leaves 5, deg 5222211111, diam 6, centre size 1, \|Aut\|=6, Wiener index 122, subtrees 136, matching number 4, alpha 6` |
| 1189 | `56a14655` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 1-6 6-7 7-8 8-9` | `leaves 5, deg 5222211111, diam 6, centre size 1, \|Aut\|=24, Wiener index 131, subtrees 115, matching number 3, alpha 7` |
| 1190 | `2215bad4` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 0-6 1-7 1-8 1-9` | `leaves 8, deg 6411111111, diam 3, centre size 2, \|Aut\|=720, Wiener index 96, subtrees 304, matching number 2, alpha 8` |
| 1191 | `3a885071` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 0-6 1-7 2-8 3-9` | `leaves 6, deg 6222111111, diam 4, centre size 1, \|Aut\|=36, Wiener index 102, subtrees 228, matching number 4, alpha 6` |
| 1192 | `389f35b5` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 0-6 1-7 1-8 2-9` | `leaves 7, deg 6321111111, diam 4, centre size 1, \|Aut\|=48, Wiener index 100, subtrees 253, matching number 3, alpha 7` |
| 1193 | `98ad6de2` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 0-6 1-7 1-8 7-9` | `leaves 7, deg 6321111111, diam 4, centre size 1, \|Aut\|=120, Wiener index 103, subtrees 239, matching number 3, alpha 7` |
| 1194 | `2df01560` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 0-6 1-7 7-8 7-9` | `leaves 7, deg 6321111111, diam 4, centre size 1, \|Aut\|=240, Wiener index 108, subtrees 208, matching number 2, alpha 8` |
| 1195 | `76370a15` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 0-6 1-7 2-8 7-9` | `leaves 6, deg 6222111111, diam 5, centre size 2, \|Aut\|=24, Wiener index 107, subtrees 205, matching number 3, alpha 7` |
| 1196 | `18caefcd` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 0-6 1-7 7-8 8-9` | `leaves 6, deg 6222111111, diam 5, centre size 2, \|Aut\|=120, Wiener index 115, subtrees 175, matching number 3, alpha 7` |
| 1197 | `ccb20b43` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 0-6 0-7 1-8 1-9` | `leaves 8, deg 7311111111, diam 3, centre size 2, \|Aut\|=1440, Wiener index 93, subtrees 332, matching number 2, alpha 8` |
| 1198 | `09db55ae` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 0-6 0-7 1-8 2-9` | `leaves 7, deg 7221111111, diam 4, centre size 1, \|Aut\|=240, Wiener index 95, subtrees 299, matching number 3, alpha 7` |
| 1199 | `cef25c44` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 0-6 0-7 1-8 8-9` | `leaves 7, deg 7221111111, diam 4, centre size 1, \|Aut\|=720, Wiener index 100, subtrees 268, matching number 2, alpha 8` |
| 1200 | `15844896` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 0-6 0-7 0-8 1-9` | `leaves 8, deg 8211111111, diam 3, centre size 2, \|Aut\|=5040, Wiener index 88, subtrees 394, matching number 2, alpha 8` |
| 1201 | `0a660a35` | `Row` | `n=10: edges 0-1 0-2 0-3 0-4 0-5 0-6 0-7 0-8 0-9` | `leaves 9, deg 9111111111, diam 2, centre size 1, \|Aut\|=362880, Wiener index 81, subtrees 521, matching number 1, alpha 9` |


### Part P17 — COMPUTED COUNTING TABLES, PARAMETER DISTRIBUTIONS AND SMALLEST EXAMPLES  (leaves 1202..1413)


#### P17.C01 Counting Invariants Of Named Graphs  (leaves 1202..1241, 40 leaves)

| ord | key | kind | expression | counting invariants (all computed exactly; cliques counted without the empty clique) |
|---:|:---|:---|:---|:---|
| | | | **Counting invariants of named graphs** | |
| 1202 | `30f91349` | `Row` | `K4 (tetrahedron)` | `independent sets (Merrifield-Simmons) 5, matchings (Hosoya) 10, perfect matchings 3, Hamilton cycles 3, cliques 15, maximal cliques 1, P(3) 0, P(4) 24, acyclic orientations 24` |
| 1203 | `1bee9ead` | `Row` | `K5` | `independent sets (Merrifield-Simmons) 6, matchings (Hosoya) 26, Hamilton cycles 12, cliques 31, maximal cliques 1, P(3) 0, P(4) 0, acyclic orientations 120` |
| 1204 | `18ee99f4` | `Row` | `K6` | `independent sets (Merrifield-Simmons) 7, matchings (Hosoya) 76, perfect matchings 15, Hamilton cycles 60, cliques 63, maximal cliques 1, P(3) 0, P(4) 0, acyclic orientations 720` |
| 1205 | `1715d272` | `Row` | `K3,3` | `independent sets (Merrifield-Simmons) 15, matchings (Hosoya) 34, perfect matchings 6, Hamilton cycles 6, cliques 15, maximal cliques 9, P(3) 42, P(4) 420, acyclic orientations 230` |
| 1206 | `1215ca93` | `Row` | `K3,4` | `independent sets (Merrifield-Simmons) 23, matchings (Hosoya) 73, Hamilton cycles 0, cliques 19, maximal cliques 12, P(3) 66, P(4) 924, acyclic orientations 1066` |
| 1207 | `8bda3445` | `Row` | `C5` | `independent sets (Merrifield-Simmons) 11, matchings (Hosoya) 11, Hamilton cycles 1, cliques 10, maximal cliques 5, P(3) 30, P(4) 240, acyclic orientations 30` |
| 1208 | `88da2f8c` | `Row` | `C6` | `independent sets (Merrifield-Simmons) 18, matchings (Hosoya) 18, perfect matchings 2, Hamilton cycles 1, cliques 12, maximal cliques 6, P(3) 66, P(4) 732, acyclic orientations 62` |
| 1209 | `89da311f` | `Row` | `C7` | `independent sets (Merrifield-Simmons) 29, matchings (Hosoya) 29, Hamilton cycles 1, cliques 14, maximal cliques 7, P(3) 126, P(4) 2184, acyclic orientations 126` |
| 1210 | `1bffe7ce` | `Row` | `P5` | `independent sets (Merrifield-Simmons) 13, matchings (Hosoya) 8, Hamilton cycles 0, cliques 9, maximal cliques 4, P(3) 48, P(4) 324, acyclic orientations 16` |
| 1211 | `647ea772` | `Row` | `Star K1,5` | `independent sets (Merrifield-Simmons) 33, matchings (Hosoya) 6, perfect matchings 0, Hamilton cycles 0, cliques 11, maximal cliques 5, P(3) 96, P(4) 972, acyclic orientations 32` |
| 1212 | `d1329705` | `Row` | `W5 (wheel, 5-cycle rim)` | `independent sets (Merrifield-Simmons) 12, matchings (Hosoya) 36, perfect matchings 5, Hamilton cycles 5, cliques 21, maximal cliques 5, P(3) 0, P(4) 120, acyclic orientations 240` |
| 1213 | `469c8b6d` | `Row` | `W6 (wheel, 6-cycle rim)` | `independent sets (Merrifield-Simmons) 19, matchings (Hosoya) 66, Hamilton cycles 6, cliques 25, maximal cliques 6, P(3) 6, P(4) 264, acyclic orientations 726` |
| 1214 | `64355dd0` | `Row` | `Cube Q3` | `independent sets (Merrifield-Simmons) 35, matchings (Hosoya) 108, perfect matchings 9, Hamilton cycles 6, cliques 20, maximal cliques 12, P(3) 114, P(4) 2652, acyclic orientations 1862` |
| 1215 | `96fcd7d8` | `Row` | `Q4` | `independent sets (Merrifield-Simmons) 743, matchings (Hosoya) 41025, perfect matchings 272, Hamilton cycles 1344, cliques 48, maximal cliques 32, P(3) 2970, P(4) 1321860, acyclic orientations 193270310` |
| 1216 | `0adae17d` | `Row` | `Octahedron K2,2,2` | `independent sets (Merrifield-Simmons) 10, matchings (Hosoya) 51, perfect matchings 8, Hamilton cycles 16, cliques 26, maximal cliques 8, P(3) 6, P(4) 96, acyclic orientations 426` |
| 1217 | `2b76966a` | `Row` | `Icosahedron graph` | `independent sets (Merrifield-Simmons) 69, matchings (Hosoya) 5888, perfect matchings 125, Hamilton cycles 1280, cliques 62, maximal cliques 20, P(3) 0, P(4) 240, acyclic orientations 3011280` |
| 1218 | `e5301ecf` | `Row` | `Petersen graph` | `independent sets (Merrifield-Simmons) 76, matchings (Hosoya) 332, perfect matchings 6, Hamilton cycles 0, cliques 25, maximal cliques 15, P(3) 120, P(4) 12960, acyclic orientations 16680` |
| 1219 | `4a24cb5c` | `Row` | `Heawood graph` | `independent sets (Merrifield-Simmons) 458, matchings (Hosoya) 3462, perfect matchings 24, Hamilton cycles 24, cliques 35, maximal cliques 21, P(3) 2106, P(4) 719052, acyclic orientations 1134422` |
| 1220 | `7dc58ce1` | `Row` | `Moebius-Kantor graph` | `independent sets (Merrifield-Simmons) 1091, matchings (Hosoya) 11068, perfect matchings 33, Hamilton cycles 6, cliques 40, maximal cliques 24, P(3) 5634, P(4) 4805724, acyclic orientations 9033494` |
| 1221 | `8f223b42` | `Row` | `Pappus graph` | `independent sets (Merrifield-Simmons) 2598, matchings (Hosoya) 35368, perfect matchings 42, cliques 45, maximal cliques 27, P(3) 15306, P(4) 32118972, acyclic orientations 73079222` |
| 1222 | `e5a9f4dc` | `Row` | `Desargues graph` | `independent sets (Merrifield-Simmons) 6212, matchings (Hosoya) 113192, perfect matchings 60, cliques 50, maximal cliques 30, P(3) 42258, P(4) 217727724, acyclic orientations 569332214` |
| 1223 | `ebd5a3d1` | `Row` | `Dodecahedron graph` | `independent sets (Merrifield-Simmons) 5828, matchings (Hosoya) 111376, perfect matchings 36, cliques 50, maximal cliques 30, P(3) 7200, P(4) 168506880, acyclic orientations 481745520` |
| 1224 | `847543fe` | `Row` | `Franklin graph` | `independent sets (Merrifield-Simmons) 196, matchings (Hosoya) 1092, perfect matchings 17, Hamilton cycles 12, cliques 30, maximal cliques 18, P(3) 834, P(4) 114852, acyclic orientations 125342` |
| 1225 | `e3371a23` | `Row` | `Frucht graph` | `independent sets (Merrifield-Simmons) 169, matchings (Hosoya) 1026, perfect matchings 8, Hamilton cycles 3, cliques 33, maximal cliques 12, P(3) 144, P(4) 67128, acyclic orientations 80448` |
| 1226 | `3c6ce5cb` | `Row` | `Wagner (Moebius ladder M8)` | `independent sets (Merrifield-Simmons) 33, matchings (Hosoya) 106, perfect matchings 7, Hamilton cycles 5, cliques 20, maximal cliques 12, P(3) 48, P(4) 2160, acyclic orientations 1920` |
| 1227 | `044faace` | `Row` | `Nauru graph` | `independent sets (Merrifield-Simmons) 35219, matchings (Hosoya) 1157484, perfect matchings 120, cliques 60, maximal cliques 36, P(3) 292866, P(4) 9663370164, acyclic orientations 37405220174` |
| 1228 | `d75dc194` | `Row` | `McGee graph` | `independent sets (Merrifield-Simmons) 34305, matchings (Hosoya) 1151304, perfect matchings 60, cliques 60, maximal cliques 36, P(3) 94752, P(4) 8671263648, acyclic orientations 38987702208` |
| 1229 | `9dbaa770` | `Row` | `Tutte-Coxeter graph` | `independent sets (Merrifield-Simmons) 476187, cliques 75, maximal cliques 45, P(3) 5514234, P(4) 2883040542828, acyclic orientations 20474559852998` |
| 1230 | `ca55cfd0` | `Row` | `Groetzsch graph` | `independent sets (Merrifield-Simmons) 103, matchings (Hosoya) 968, Hamilton cycles 10, cliques 31, maximal cliques 20, P(3) 0, P(4) 12480, acyclic orientations 167400` |
| 1231 | `bbaacef7` | `Row` | `Clebsch graph (folded 5-cube)` | `independent sets (Merrifield-Simmons) 393, matchings (Hosoya) 115536, perfect matchings 705, Hamilton cycles 23760, cliques 56, maximal cliques 40, P(3) 0, P(4) 28560, acyclic orientations 2694364560` |
| 1232 | `ad96fe48` | `Row` | `Paley graph 9 (= rook graph K3 x K3)` | `independent sets (Merrifield-Simmons) 34, matchings (Hosoya) 370, Hamilton cycles 48, cliques 33, maximal cliques 6, P(3) 12, P(4) 1056, acyclic orientations 19164` |
| 1233 | `32558628` | `Row` | `Paley graph 13` | `independent sets (Merrifield-Simmons) 79, matchings (Hosoya) 25949, Hamilton cycles 31008, cliques 78, maximal cliques 26, P(3) 0, P(4) 0, acyclic orientations 67952040` |
| 1234 | `36558c74` | `Row` | `Paley graph 17` | `independent sets (Merrifield-Simmons) 154, matchings (Hosoya) 3005652, Hamilton cycles 82779056, cliques 153, maximal cliques 68` |
| 1235 | `9b721e7f` | `Row` | `Kneser K(6,2)` | `independent sets (Merrifield-Simmons) 192, matchings (Hosoya) 127168, Hamilton cycles 155328, cliques 75, maximal cliques 15` |
| 1236 | `b361da98` | `Row` | `Johnson J(6,3)` | `independent sets (Merrifield-Simmons) 271, matchings (Hosoya) 93742496, perfect matchings 490761, cliques 260, maximal cliques 30` |
| 1237 | `f5b1ae66` | `Row` | `Complement of Petersen = L(K5)` | `independent sets (Merrifield-Simmons) 26, matchings (Hosoya) 2460, perfect matchings 144, Hamilton cycles 3216, cliques 75, maximal cliques 15, P(3) 0, P(4) 0, acyclic orientations 542880` |
| 1238 | `552097c8` | `Row` | `Torus C4 x C4 (isomorphic to Q4)` | `independent sets (Merrifield-Simmons) 743, matchings (Hosoya) 41025, perfect matchings 272, Hamilton cycles 1344, cliques 48, maximal cliques 32, P(3) 2970, P(4) 1321860, acyclic orientations 193270310` |
| 1239 | `0fd33701` | `Row` | `Grid P3 x P3` | `independent sets (Merrifield-Simmons) 63, matchings (Hosoya) 131, Hamilton cycles 0, cliques 21, maximal cliques 12, P(3) 246, P(4) 9612, acyclic orientations 2398` |
| 1240 | `37d3f540` | `Row` | `Hoffman-Singleton graph` | `independent sets (Merrifield-Simmons) 14134826, cliques 225, maximal cliques 175` |
| 1241 | `59bafba6` | `Row` | `Mycielskian of the Groetzsch graph (23 vertices)` | `independent sets (Merrifield-Simmons) 7407, matchings (Hosoya) 37270256, cliques 94, maximal cliques 71` |


#### P17.C02 Counting Sequences Of Standard Graph Families  (leaves 1242..1270, 29 leaves)

| ord | key | kind | expression | values (computed exactly) |
|---:|:---|:---|:---|:---|
| | | | **Counting sequences of standard graph families** | |
| 1242 | `436fad82` | `Row` | `spanning trees of the wheel W_n (n rim vertices), n = 3..10` | `16, 45, 121, 320, 841, 2205, 5776, 15125` |
| 1243 | `a4d39aaf` | `Row` | `spanning trees of the ladder P_n box K_2, n = 1..10` | `1, 4, 15, 56, 209, 780, 2911, 10864, 40545, 151316` |
| 1244 | `ecc7f9fb` | `Row` | `spanning trees of the prism C_n box K_2, n = 3..10` | `75, 384, 1805, 8100, 35287, 150528, 632025, 2620860` |
| 1245 | `c09fa86f` | `Row` | `spanning trees of the Moebius ladder circulant(2n; 1, n), n = 3..10` | `81, 392, 1815, 8112, 35301, 150544, 632043, 2620880` |
| 1246 | `80eb8799` | `Row` | `spanning trees of K_{n,n}, n = 1..8` | `1, 4, 81, 4096, 390625, 60466176, 13841287201, 4398046511104` |
| 1247 | `f4eb3e9a` | `Row` | `spanning trees of the hypercube Q_d, d = 1..5` | `1, 4, 384, 42467328, 20776019874734407680` |
| 1248 | `f49b53bb` | `Row` | `spanning trees of the k x k grid, k = 1..6` | `1, 4, 192, 100352, 557568000, 32565539635200` |
| 1249 | `442cf792` | `Row` | `spanning trees of the complete graph minus an edge K_n - e, n = 3..9` | `1, 8, 75, 864, 12005, 196608, 3720087` |
| 1250 | `aced9b65` | `Row` | `spanning trees of the triangular graph T(n) = L(K_n), n = 3..7` | `3, 384, 2048000, 518400000000, 7192939211224252416` |
| 1251 | `767a6f43` | `Row` | `spanning trees of the Kneser graph K(n,2), n = 5..7` | `2000, 7688671875, 8202458683531296576` |
| 1252 | `42c2ca7d` | `Row` | `independent sets of the path P_n (Fibonacci F_(n+2)), n = 1..12` | `2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233, 377` |
| 1253 | `eebf6c5b` | `Row` | `independent sets of the cycle C_n (Lucas L_n), n = 3..12` | `4, 7, 11, 18, 29, 47, 76, 123, 199, 322` |
| 1254 | `34ca2a18` | `Row` | `independent sets of the hypercube Q_d, d = 1..4 (A027624 continues 254475 for d = 5)` | `3, 7, 35, 743` |
| 1255 | `fe94d304` | `Row` | `independent sets of the grid P_k x P_k, k = 1..5 (A006506: 2, 7, 63, 1234, 55447)` | `2, 7, 63, 1234, 55447` |
| 1256 | `f6f71b5d` | `Row` | `independent sets of K_{n,n}, n = 1..8 (2**(n+1) - 1)` | `3, 7, 15, 31, 63, 127, 255, 511` |
| 1257 | `42b233e2` | `Row` | `independent sets of the star K_{1,n}, n = 1..8 (2**n + 1)` | `3, 5, 9, 17, 33, 65, 129, 257` |
| 1258 | `221ad0d7` | `Row` | `matchings of the path P_n (Fibonacci F_(n+1)), n = 1..12` | `1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233` |
| 1259 | `58762f72` | `Row` | `matchings of the hypercube Q_d, d = 1..4` | `2, 7, 108, 41025` |
| 1260 | `9ce3d896` | `Row` | `matchings of the grid P_k x P_k, k = 1..6` | `1, 7, 131, 10012, 2810694, 2989126727` |
| 1261 | `6b9942fd` | `Row` | `perfect matchings of the 2k x 2k grid, k = 1..4` | `2, 36, 6728, 12988816` |
| 1262 | `1c2db149` | `Row` | `perfect matchings of the hypercube Q_d, d = 1..4 (589185 for d = 5)` | `1, 2, 9, 272` |
| 1263 | `88374551` | `Row` | `perfect matchings of the Moebius ladder circulant(2n; 1, n), n = 2..8` | `3, 6, 7, 13, 18, 31, 47` |
| 1264 | `ed022a03` | `Row` | `perfect matchings of the prism C_n box K_2 for even n = 4..12` | `9, 20, 49, 125, 324` |
| 1265 | `c488bbe9` | `Row` | `3-colourings P(G,3) of the cycle C_n (2**n + 2(-1)**n), n = 3..12` | `6, 18, 30, 66, 126, 258, 510, 1026, 2046, 4098` |
| 1266 | `be32d4d9` | `Row` | `3-colourings P(G,3) of the wheel W_n (3 * (1 + (-1)**n)), n = 3..10` | `0, 6, 0, 6, 0, 6, 0, 6` |
| 1267 | `f674e6db` | `Row` | `3-colourings of the ladder P_n box K_2 (6 * 3**(n-1)), n = 1..8` | `6, 18, 54, 162, 486, 1458, 4374, 13122` |
| 1268 | `9246b012` | `Row` | `3-colourings of the k x k grid, k = 1..5` | `3, 18, 246, 7812, 580986` |
| 1269 | `90be93e5` | `Row` | `acyclic orientations of the k x k grid, k = 1..4` | `1, 14, 2398, 5015972` |
| 1270 | `11770491` | `Row` | `number of cycles (all lengths) of the complete graph K_n, n = 3..8 (sum_k C(n,k)(k-1)!/2)` | `1, 7, 37, 197, 1172, 8018` |


#### P17.C03 Parameter Distributions Over All Graphs With At Most Eight Vertices  (leaves 1271..1393, 123 leaves)

| ord | key | kind | expression | numbers of graphs on n = 1, 2, ..., 8 vertices with that value (exhaustive, exact) |
|---:|:---|:---|:---|:---|
| | | | **Chromatic number distribution (all graphs)** | |
| 1271 | `ce1fce06` | `Row` | `chromatic number = 1` | `1, 1, 1, 1, 1, 1, 1, 1` |
| 1272 | `cd1fcc73` | `Row` | `chromatic number = 2` | `0, 1, 2, 6, 12, 34, 87, 302` |
| 1273 | `cc1fcae0` | `Row` | `chromatic number = 3` | `0, 0, 1, 3, 16, 84, 579, 5721` |
| 1274 | `d31fd5e5` | `Row` | `chromatic number = 4` | `0, 0, 0, 1, 4, 31, 318, 5366` |
| 1275 | `d21fd452` | `Row` | `chromatic number = 5` | `0, 0, 0, 0, 1, 5, 52, 867` |
| 1276 | `d11fd2bf` | `Row` | `chromatic number = 6` | `0, 0, 0, 0, 0, 1, 6, 81` |
| 1277 | `d01fd12c` | `Row` | `chromatic number = 7` | `0, 0, 0, 0, 0, 0, 1, 7` |
| 1278 | `d71fdc31` | `Row` | `chromatic number = 8` | `0, 0, 0, 0, 0, 0, 0, 1` |
| | | | **Clique number distribution (all graphs)** | |
| 1279 | `f84d1d01` | `Row` | `clique number = 1` | `1, 1, 1, 1, 1, 1, 1, 1` |
| 1280 | `f54d1848` | `Row` | `clique number = 2` | `0, 1, 2, 6, 13, 37, 106, 409` |
| 1281 | `f64d19db` | `Row` | `clique number = 3` | `0, 0, 1, 3, 15, 82, 578, 6021` |
| 1282 | `fb4d21ba` | `Row` | `clique number = 4` | `0, 0, 0, 1, 4, 30, 301, 4985` |
| 1283 | `fc4d234d` | `Row` | `clique number = 5` | `0, 0, 0, 0, 1, 5, 51, 842` |
| 1284 | `f94d1e94` | `Row` | `clique number = 6` | `0, 0, 0, 0, 0, 1, 6, 80` |
| 1285 | `fa4d2027` | `Row` | `clique number = 7` | `0, 0, 0, 0, 0, 0, 1, 7` |
| 1286 | `ef4d0ed6` | `Row` | `clique number = 8` | `0, 0, 0, 0, 0, 0, 0, 1` |
| | | | **Independence number distribution (all graphs)** | |
| 1287 | `4de7f698` | `Row` | `independence number = 1` | `1, 1, 1, 1, 1, 1, 1, 1` |
| 1288 | `50e7fb51` | `Row` | `independence number = 2` | `0, 1, 2, 6, 13, 37, 106, 409` |
| 1289 | `4fe7f9be` | `Row` | `independence number = 3` | `0, 0, 1, 3, 15, 82, 578, 6021` |
| 1290 | `52e7fe77` | `Row` | `independence number = 4` | `0, 0, 0, 1, 4, 30, 301, 4985` |
| 1291 | `51e7fce4` | `Row` | `independence number = 5` | `0, 0, 0, 0, 1, 5, 51, 842` |
| 1292 | `54e8019d` | `Row` | `independence number = 6` | `0, 0, 0, 0, 0, 1, 6, 80` |
| 1293 | `53e8000a` | `Row` | `independence number = 7` | `0, 0, 0, 0, 0, 0, 1, 7` |
| 1294 | `46e7eb93` | `Row` | `independence number = 8` | `0, 0, 0, 0, 0, 0, 0, 1` |
| | | | **Maximum degree distribution (all graphs)** | |
| 1295 | `20ab8080` | `Row` | `maximum degree = 0` | `1, 1, 1, 1, 1, 1, 1, 1` |
| 1296 | `21ab8213` | `Row` | `maximum degree = 1` | `0, 1, 1, 2, 2, 3, 3, 4` |
| 1297 | `22ab83a6` | `Row` | `maximum degree = 2` | `0, 0, 2, 4, 8, 15, 25, 41` |
| 1298 | `23ab8539` | `Row` | `maximum degree = 3` | `0, 0, 0, 4, 12, 43, 121, 378` |
| 1299 | `24ab86cc` | `Row` | `maximum degree = 4` | `0, 0, 0, 0, 11, 60, 360, 2166` |
| 1300 | `25ab885f` | `Row` | `maximum degree = 5` | `0, 0, 0, 0, 0, 34, 378, 4869` |
| 1301 | `26ab89f2` | `Row` | `maximum degree = 6` | `0, 0, 0, 0, 0, 0, 156, 3843` |
| 1302 | `27ab8b85` | `Row` | `maximum degree = 7` | `0, 0, 0, 0, 0, 0, 0, 1044` |
| | | | **Minimum degree distribution (all graphs)** | |
| 1303 | `94c233a6` | `Row` | `minimum degree = 0` | `1, 1, 2, 4, 11, 34, 156, 1044` |
| 1304 | `95c23539` | `Row` | `minimum degree = 1` | `0, 1, 1, 4, 12, 60, 378, 3843` |
| 1305 | `92c23080` | `Row` | `minimum degree = 2` | `0, 0, 1, 2, 8, 43, 360, 4869` |
| 1306 | `93c23213` | `Row` | `minimum degree = 3` | `0, 0, 0, 1, 2, 15, 121, 2166` |
| 1307 | `98c239f2` | `Row` | `minimum degree = 4` | `0, 0, 0, 0, 1, 3, 25, 378` |
| 1308 | `99c23b85` | `Row` | `minimum degree = 5` | `0, 0, 0, 0, 0, 1, 3, 41` |
| 1309 | `96c236cc` | `Row` | `minimum degree = 6` | `0, 0, 0, 0, 0, 0, 1, 4` |
| 1310 | `97c2385f` | `Row` | `minimum degree = 7` | `0, 0, 0, 0, 0, 0, 0, 1` |
| | | | **Matching number distribution (all graphs)** | |
| 1311 | `44ba4e9a` | `Row` | `matching number = 0` | `1, 1, 1, 1, 1, 1, 1, 1` |
| 1312 | `45ba502d` | `Row` | `matching number = 1` | `0, 1, 3, 4, 5, 6, 7, 8` |
| 1313 | `42ba4b74` | `Row` | `matching number = 2` | `0, 0, 0, 6, 28, 48, 73, 106` |
| 1314 | `43ba4d07` | `Row` | `matching number = 3` | `0, 0, 0, 0, 0, 101, 963, 1818` |
| 1315 | `40ba484e` | `Row` | `matching number = 4` | `0, 0, 0, 0, 0, 0, 0, 10413` |
| | | | **Domination number distribution (all graphs)** | |
| 1316 | `aaf23652` | `Row` | `domination number = 1` | `1, 1, 2, 4, 11, 34, 156, 1044` |
| 1317 | `a9f234bf` | `Row` | `domination number = 2` | `0, 1, 1, 5, 16, 94, 708, 9384` |
| 1318 | `a8f2332c` | `Row` | `domination number = 3` | `0, 0, 1, 1, 5, 21, 152, 1724` |
| 1319 | `a7f23199` | `Row` | `domination number = 4` | `0, 0, 0, 1, 1, 5, 21, 166` |
| 1320 | `a6f23006` | `Row` | `domination number = 5` | `0, 0, 0, 0, 1, 1, 5, 21` |
| 1321 | `a5f22e73` | `Row` | `domination number = 6` | `0, 0, 0, 0, 0, 1, 1, 5` |
| 1322 | `a4f22ce0` | `Row` | `domination number = 7` | `0, 0, 0, 0, 0, 0, 1, 1` |
| 1323 | `b3f2447d` | `Row` | `domination number = 8` | `0, 0, 0, 0, 0, 0, 0, 1` |
| | | | **Treewidth distribution (all graphs)** | |
| 1324 | `403b52b2` | `Row` | `treewidth = 0` | `1, 1, 1, 1, 1, 1, 1, 1` |
| 1325 | `413b5445` | `Row` | `treewidth = 1` | `0, 1, 2, 5, 9, 19, 36, 75` |
| 1326 | `3e3b4f8c` | `Row` | `treewidth = 2` | `0, 0, 1, 4, 17, 72, 323, 1639` |
| 1327 | `3f3b511f` | `Row` | `treewidth = 3` | `0, 0, 0, 1, 6, 53, 501, 5889` |
| 1328 | `3c3b4c66` | `Row` | `treewidth = 4` | `0, 0, 0, 0, 1, 10, 168, 4163` |
| 1329 | `3d3b4df9` | `Row` | `treewidth = 5` | `0, 0, 0, 0, 0, 1, 14, 557` |
| 1330 | `3a3b4940` | `Row` | `treewidth = 6` | `0, 0, 0, 0, 0, 0, 1, 21` |
| 1331 | `3b3b4ad3` | `Row` | `treewidth = 7` | `0, 0, 0, 0, 0, 0, 0, 1` |
| | | | **Number of components distribution (all graphs)** | |
| 1332 | `92c97a83` | `Row` | `number of components = 1` | `1, 1, 2, 6, 21, 112, 853, 11117` |
| 1333 | `93c97c16` | `Row` | `number of components = 2` | `0, 1, 1, 3, 8, 30, 145, 1028` |
| 1334 | `94c97da9` | `Row` | `number of components = 3` | `0, 0, 1, 1, 3, 9, 32, 154` |
| 1335 | `95c97f3c` | `Row` | `number of components = 4` | `0, 0, 0, 1, 1, 3, 9, 33` |
| 1336 | `96c980cf` | `Row` | `number of components = 5` | `0, 0, 0, 0, 1, 1, 3, 9` |
| 1337 | `97c98262` | `Row` | `number of components = 6` | `0, 0, 0, 0, 0, 1, 1, 3` |
| 1338 | `98c983f5` | `Row` | `number of components = 7` | `0, 0, 0, 0, 0, 0, 1, 1` |
| 1339 | `99c98588` | `Row` | `number of components = 8` | `0, 0, 0, 0, 0, 0, 0, 1` |
| | | | **Diameter distribution (connected graphs)** | |
| 1340 | `32d3935c` | `Row` | `diameter = 1` | `0, 1, 1, 1, 1, 1, 1, 1` |
| 1341 | `35d39815` | `Row` | `diameter = 2` | `0, 0, 1, 4, 14, 59, 373, 4154` |
| 1342 | `34d39682` | `Row` | `diameter = 3` | `0, 0, 0, 1, 5, 43, 387, 5797` |
| 1343 | `2fd38ea3` | `Row` | `diameter = 4` | `0, 0, 0, 0, 1, 8, 82, 1027` |
| 1344 | `2ed38d10` | `Row` | `diameter = 5` | `0, 0, 0, 0, 0, 1, 9, 125` |
| 1345 | `31d391c9` | `Row` | `diameter = 6` | `0, 0, 0, 0, 0, 0, 1, 12` |
| 1346 | `30d39036` | `Row` | `diameter = 7` | `0, 0, 0, 0, 0, 0, 0, 1` |
| | | | **Radius distribution (connected graphs)** | |
| 1347 | `48015f61` | `Row` | `radius = 1` | `0, 1, 2, 4, 11, 34, 156, 1044` |
| 1348 | `45015aa8` | `Row` | `radius = 2` | `0, 0, 0, 2, 10, 76, 682, 9864` |
| 1349 | `46015c3b` | `Row` | `radius = 3` | `0, 0, 0, 0, 0, 2, 15, 207` |
| 1350 | `4b01641a` | `Row` | `radius = 4` | `0, 0, 0, 0, 0, 0, 0, 2` |
| | | | **Vertex connectivity distribution (connected graphs, n >= 2)** | |
| 1351 | `d45c2e96` | `Row` | `vertex connectivity = 1` | `0, 1, 1, 3, 11, 56, 385, 3994` |
| 1352 | `d35c2d03` | `Row` | `vertex connectivity = 2` | `0, 0, 1, 2, 7, 39, 332, 4735` |
| 1353 | `d25c2b70` | `Row` | `vertex connectivity = 3` | `0, 0, 0, 1, 2, 13, 111, 2004` |
| 1354 | `d95c3675` | `Row` | `vertex connectivity = 4` | `0, 0, 0, 0, 1, 3, 21, 345` |
| 1355 | `d85c34e2` | `Row` | `vertex connectivity = 5` | `0, 0, 0, 0, 0, 1, 3, 34` |
| 1356 | `d75c334f` | `Row` | `vertex connectivity = 6` | `0, 0, 0, 0, 0, 0, 1, 4` |
| 1357 | `d65c31bc` | `Row` | `vertex connectivity = 7` | `0, 0, 0, 0, 0, 0, 0, 1` |
| | | | **Edge connectivity distribution (connected graphs, n >= 2)** | |
| 1358 | `7a0e1399` | `Row` | `edge connectivity = 1` | `0, 1, 1, 3, 10, 52, 351, 3714` |
| 1359 | `770e0ee0` | `Row` | `edge connectivity = 2` | `0, 0, 1, 2, 8, 41, 352, 4820` |
| 1360 | `780e1073` | `Row` | `edge connectivity = 3` | `0, 0, 0, 1, 2, 15, 121, 2159` |
| 1361 | `7d0e1852` | `Row` | `edge connectivity = 4` | `0, 0, 0, 0, 1, 3, 25, 378` |
| 1362 | `7e0e19e5` | `Row` | `edge connectivity = 5` | `0, 0, 0, 0, 0, 1, 3, 41` |
| 1363 | `7b0e152c` | `Row` | `edge connectivity = 6` | `0, 0, 0, 0, 0, 0, 1, 4` |
| 1364 | `7c0e16bf` | `Row` | `edge connectivity = 7` | `0, 0, 0, 0, 0, 0, 0, 1` |
| | | | **Circumference distribution (connected graphs, n >= 2, 0 means a tree)** | |
| 1365 | `9b7cbd1b` | `Row` | `circumference = 0` | `0, 1, 1, 2, 3, 6, 11, 23` |
| 1366 | `9c7cbeae` | `Row` | `circumference = 3` | `0, 0, 1, 1, 4, 10, 30, 83` |
| 1367 | `9f7cc367` | `Row` | `circumference = 4` | `0, 0, 0, 3, 6, 24, 87, 342` |
| 1368 | `9e7cc1d4` | `Row` | `circumference = 5` | `0, 0, 0, 0, 8, 24, 116, 527` |
| 1369 | `a17cc68d` | `Row` | `circumference = 6` | `0, 0, 0, 0, 0, 48, 226, 1283` |
| 1370 | `a07cc4fa` | `Row` | `circumference = 7` | `0, 0, 0, 0, 0, 0, 383, 2663` |
| 1371 | `937cb083` | `Row` | `circumference = 8` | `0, 0, 0, 0, 0, 0, 0, 6196` |
| | | | **Edge colouring class (connected graphs, n >= 2: 0 = class one, 1 = class two)** | |
| 1372 | `c9901368` | `Row` | `chromatic index minus maximum degree = 0` | `0, 1, 1, 6, 17, 109, 821, 11050` |
| 1373 | `ca9014fb` | `Row` | `chromatic index minus maximum degree = 1` | `0, 0, 1, 0, 4, 3, 32, 67` |
| | | | **Girth distribution (all graphs)** | |
| 1374 | `80f0870d` | `Row` | `girth = 3` | `0, 0, 1, 4, 20, 118, 937, 11936` |
| 1375 | `79f07c08` | `Row` | `girth = 4` | `0, 0, 0, 1, 3, 15, 59, 296` |
| 1376 | `7af07d9b` | `Row` | `girth = 5` | `0, 0, 0, 0, 1, 2, 8, 26` |
| 1377 | `7bf07f2e` | `Row` | `girth = 6` | `0, 0, 0, 0, 0, 1, 2, 9` |
| 1378 | `7cf080c1` | `Row` | `girth = 7` | `0, 0, 0, 0, 0, 0, 1, 2` |
| 1379 | `75f075bc` | `Row` | `girth = 8` | `0, 0, 0, 0, 0, 0, 0, 1` |
| 1380 | `2aaac6f5` | `Row` | `girth = none (acyclic)` | `1, 2, 3, 6, 10, 20, 37, 76` |
| | | | **Number of triangles distribution (all graphs)** | |
| 1381 | `4a89973b` | `Row` | `number of triangles = 0` | `1, 2, 3, 7, 14, 38, 107, 410` |
| 1382 | `498995a8` | `Row` | `number of triangles = 1` | `0, 0, 1, 2, 7, 23, 102, 526` |
| 1383 | `4c899a61` | `Row` | `number of triangles = 2` | `0, 0, 0, 1, 5, 28, 141, 926` |
| 1384 | `4b8998ce` | `Row` | `number of triangles = 3` | `0, 0, 0, 0, 2, 14, 117, 1001` |
| 1385 | `4e899d87` | `Row` | `number of triangles = 4` | `0, 0, 0, 1, 3, 18, 123, 1207` |
| 1386 | `4d899bf4` | `Row` | `number of triangles = 5` | `0, 0, 0, 0, 1, 9, 92, 1087` |
| 1387 | `5089a0ad` | `Row` | `number of triangles = 6` | `0, 0, 0, 0, 0, 7, 80, 1122` |
| 1388 | `4f899f1a` | `Row` | `number of triangles = 7` | `0, 0, 0, 0, 1, 5, 63, 960` |
| 1389 | `42898aa3` | `Row` | `number of triangles = 8` | `0, 0, 0, 0, 0, 4, 49, 899` |
| 1390 | `41898910` | `Row` | `number of triangles = 9` | `0, 0, 0, 0, 0, 1, 35, 724` |
| 1391 | `5b967e48` | `Row` | `number of triangles = 10` | `0, 0, 0, 0, 1, 4, 35, 667` |
| 1392 | `5c967fdb` | `Row` | `number of triangles = 11` | `0, 0, 0, 0, 0, 1, 23, 524` |
| 1393 | `5d96816e` | `Row` | `number of triangles = 12` | `0, 0, 0, 0, 0, 1, 15, 452` |


#### P17.C04 Smallest Graphs With Prescribed Properties  (leaves 1394..1413, 20 leaves)

| ord | key | kind | expression | smallest order n with an example and the number of such graphs of that order (exhaustive for n <= 8) |
|---:|:---|:---|:---|:---|
| | | | **Smallest graphs with a given property** | |
| 1394 | `137a34c7` | `Row` | `chromatic number exceeds clique number` | `n = 5 (1 graph)` |
| 1395 | `68a3afb7` | `Row` | `triangle-free with chromatic number 4` | `none with at most 8 vertices` |
| 1396 | `95b4b3a0` | `Row` | `connected without a Hamilton path` | `n = 4 (1 graph)` |
| 1397 | `3a82244f` | `Row` | `2-connected and not Hamiltonian` | `n = 5 (2 graphs)` |
| 1398 | `64c8e162` | `Row` | `3-connected and not Hamiltonian` | `n = 7 (4 graphs)` |
| 1399 | `27361e4c` | `Row` | `cubic, connected and not Hamiltonian` | `none with at most 8 vertices` |
| 1400 | `7ddf8d8f` | `Row` | `non-planar` | `n = 5 (1 graph)` |
| 1401 | `7270cca8` | `Row` | `planar with chromatic number 4` | `n = 4 (1 graph)` |
| 1402 | `5a6a7dbb` | `Row` | `connected class-two (chromatic index = Delta + 1)` | `n = 3 (1 graph)` |
| 1403 | `178595c4` | `Row` | `connected with kappa < lambda < delta` | `n = 8 (2 graphs)` |
| 1404 | `14001041` | `Row` | `connected with kappa < lambda = delta` | `n = 5 (1 graph)` |
| 1405 | `d887b7f7` | `Row` | `connected with kappa = lambda < delta` | `n = 6 (1 graph)` |
| 1406 | `27f50c5b` | `Row` | `connected, Eulerian and not Hamiltonian` | `n = 5 (2 graphs)` |
| 1407 | `d54ad90a` | `Row` | `Hamiltonian and not Eulerian (some odd degree)` | `n = 4 (2 graphs)` |
| 1408 | `ac6ce057` | `Row` | `connected bipartite, 2-connected, not Hamiltonian` | `n = 5 (1 graph)` |
| 1409 | `2891c294` | `Row` | `connected without a perfect matching and with even order` | `n = 4 (1 graph)` |
| 1410 | `c5bf55e9` | `Row` | `regular of degree 3 or more and not vertex-transitive` | `n = 7 (1 graph)` |
| 1411 | `c70490a5` | `Row` | `connected strongly regular (non-complete, non-empty)` | `n = 4 (1 graph)` |
| 1412 | `82947182` | `Row` | `imperfect (contains an odd hole or odd antihole)` | `n = 5 (1 graph)` |
| 1413 | `3a9a2750` | `Row` | `girth at least 5 and minimum degree at least 3` | `none with at most 8 vertices` |


### Part P18 — DOMINATION, DISTANCE, LABELLING AND TOPOLOGICAL INDICES  (leaves 1414..1481)


#### P18.C01 Domination And Independence Parameters  (leaves 1414..1421, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1414 | `11de00e6` | `Rule` | `Domination Chain` | `gamma(G) <= i(G) <= alpha(G) where i is the independent domination number (the smallest maximal independent set); gamma(G) <= n - Delta(G) and gamma(G) >= n/(Delta+1) (all verified on every graph n <= 8)` |
| 1415 | `e54e905d` | `Rule` | `Ore And Reed Domination Bounds` | `gamma <= n/2 for graphs without isolated vertices (Ore 1962); gamma <= 3n/8 if delta >= 3 (Reed 1996, verified n <= 8) and gamma <= 2n/5 if delta >= 2 except for seven small graphs (McCuaig-Shepherd 1989); delta >= 3 and connected gives gamma <= 3n/8 sharp for a family of cubic graphs with 8 vertices per block` |
| 1416 | `1070b47d` | `Rule` | `Total Domination` | `gamma_t(G) <= 2n/3 for connected graphs with n >= 3 (Cockayne-Dawes-Hedetniemi) and gamma_t <= 4n/7 if delta >= 3 (Thomasse-Yeo); gamma_t >= gamma and gamma_t <= 2 gamma` |
| 1417 | `95f7d434` | `Rule` | `Domination Of Standard Graphs` | `gamma(P_n) = gamma(C_n) = ceil(n/3) (verified n <= 12), gamma(K_n) = 1, gamma(K_{a,b}) = 2 for a,b >= 2, gamma(Q_d) = 1, 2, 2, 4 for d = 1..4, gamma(P_k box P_k) = 1, 2, 3, 4, 7 for k = 1..5 and floor((k+2)**2/5) - 4 for k >= 16 (Goncalves-Pinlou-Rao-Thomasse 2011)` |
| 1418 | `181bebca` | `Rule` | `Vizing Domination Conjecture` | `gamma(G box H) >= gamma(G) gamma(H) for all graphs (open; verified for all G with at most 6 vertices and H = P_1..P_4; proved gamma(G box H) >= gamma(G) gamma(H)/2 by Clark-Suen)` |
| 1419 | `ad83dd39` | `Rule` | `Domination Complexity` | `minimum dominating set is NP-hard, W[2]-complete, approximable within ln n + 1 (Johnson; greedy) and not within (1-epsilon) ln n unless P = NP (Dinur-Steurer 2014); on planar graphs it has a PTAS (Baker) and a 2**O(sqrt k) FPT algorithm; on trees it is linear time` |
| 1420 | `d8fdd855` | `Rule` | `Independent Sets And Cliques In Sparse Graphs` | `alpha(G) >= sum_v 1/(d_v+1) (Caro-Wei; attained by the greedy minimum-degree algorithm; verified n <= 8) so alpha >= n/(d+1) for average degree d (Turan); triangle-free graphs have alpha >= n ln d/d roughly (Shearer, Ajtai-Komlos-Szemeredi)` |
| 1421 | `55734f2e` | `Rule` | `Kernels And Grundy Number` | `a kernel of a digraph is an independent absorbing set; every digraph without odd directed cycles has a kernel (Richardson); the Grundy number of a graph satisfies chi <= Gamma(G) <= Delta + 1 and equals the maximum number of colours the first-fit algorithm can be forced to use (checked greedy on the crown graph: n colours versus chi = 2)` |


#### P18.C02 Distance And Diameter Bounds  (leaves 1422..1429, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1422 | `c38d80b0` | `Rule` | `Diameter Versus Minimum Degree` | `a connected graph on n vertices with minimum degree delta has diameter at most 3n/(delta+1) - 1 (Erdos-Pach-Pollack-Tuza 1989; verified on all connected graphs n = 3..8)` |
| 1423 | `48eab447` | `Rule` | `Radius And Diameter` | `rad <= diam <= 2 rad and every pair of values with rad <= diam <= 2 rad is realised by a connected graph (Buckley-Harary); a tree has diam = 2 rad or 2 rad - 1 (verified n <= 9)` |
| 1424 | `ed183131` | `Rule` | `Moore Bound And Diameter` | `a graph of maximum degree Delta and diameter D has at most 1 + Delta((Delta-1)**D - 1)/(Delta-2) vertices; the best known larger graphs are listed in the degree-diameter table above` |
| 1425 | `3c9990c7` | `Rule` | `Distance Distribution And Wiener Index` | `W(G) = sum_(k>=1) k n_k with n_k pairs at distance k; among trees W ranges from (n-1)**2 (star) to C(n+1,3) (path) (verified n <= 9); W(K_n) = C(n,2), W(C_n) = n**3/8 (even) or n(n**2-1)/8 (odd); the Wiener index of a hypercube Q_d is d 4**(d-1)` |
| 1426 | `4aa911a5` | `Rule` | `Wiener Index Of Hypercube` | `W(Q_d) = d*4**(d-1) since there are 2**d C(d,k)/2 pairs at distance k; W(Q_3) = 48 and W(Q_4) = 256 (computed)` |
| 1427 | `0bfcb2c1` | `Rule` | `Distance-Regular Graph Parameters` | `intersection array {b_0,...,b_(D-1); c_1,...,c_D}; Petersen {3,2;1,1}, Heawood {3,2,2;1,1,3}, icosahedron {5,2,1;1,2,5}, Hoffman-Singleton {7,6;1,1}; classification: Odd graphs, Johnson, Hamming, Kneser (Biggs-Boshier-Shawe-Taylor: finitely many cubic ones, 13)` |
| 1428 | `cf2aa462` | `Rule` | `Resolving Sets And Metric Dimension` | `the metric dimension dim(G) is the least size of a vertex set distinguishing all vertices by distance vectors; dim(P_n) = 1, dim(K_n) = n-1, dim(C_n) = 2, dim(Q_d) grows like 2d/log_2 d (Erdos-Renyi, Lindstrom)` |
| 1429 | `7d75a5b6` | `Rule` | `Bandwidth And Cutwidth Bounds` | `bandwidth(G) >= ceil((n-1)/diam), >= max over subgraphs ceil((\|V'\|-1)/diam(G')); bandwidth(P_n) = 1, bandwidth(C_n) = 2, bandwidth(K_n) = n-1, bandwidth(grid k x k) = k (Chvatal 1970 for grids)` |


#### P18.C03 Graph Labelling  (leaves 1430..1435, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1430 | `f1eca592` | `Rule` | `Graceful Labelling: an injective labelling f: V` | `{0..m} such that the edge labels \|f(u)-f(v)\| are exactly {1..m}; K_n is graceful iff n <= 4 (Golomb rulers), cycles C_n iff n = 0 or 3 mod 4 (Rosa 1967), wheels and K_{a,b} are graceful (all checked)` |
| 1431 | `65ce4560` | `Rule` | `Graceful Tree Conjecture Ringel-Kotzig` | `every tree is graceful (open; verified by exhaustive backtracking search for all 95 trees on at most 9 vertices; known for caterpillars, trees with at most 35 vertices and many families; Ringel's decomposition conjecture would follow)` |
| 1432 | `53bf177d` | `Rule` | `Ringel Conjecture Via Graceful Labelling` | `a graceful labelling of a tree T with n edges gives a cyclic decomposition of K_(2n+1) into 2n+1 copies of T (Rosa); proved for large n regardless of gracefulness (Montgomery-Pokrovskiy-Sudakov, Keevash-Staden)` |
| 1433 | `453a4118` | `Rule` | `Harmonious And Antimagic Labellings: a graph is harmonious if there is an injective f: V` | `Z_m with edge labels f(u)+f(v) distinct mod m; Hartsfield-Ringel antimagic conjecture: every connected graph other than K_2 has an antimagic labelling (proved for regular graphs by Chang-Liang-Pan-Zhu 2016 and for minimum degree Omega(log n) by Alon-Kaplan-Lev-Roditty-Yuster)` |
| 1434 | `6fb7d5a3` | `Rule` | `Golomb Rulers And Difference Sets` | `a Golomb ruler with k marks has all pairwise differences distinct; optimal rulers of lengths 0, 1, 3, 6, 11, 17, 25, 34, 44, 55, 72, 85 for k = 1..12 marks (computer search, Dollas-Rankin-McCracken); K_n graceful iff n <= 4 corresponds to rulers of length C(n,2) which only exist for n <= 4` |
| 1435 | `b5bcfb37` | `Rule` | `Magic Labellings` | `a vertex-magic total labelling assigns 1..n+m to vertices and edges with constant vertex sums; the Kotzig-Rosa conjecture says every tree is edge-magic (open)` |


#### P18.C04 Topological Indices And Chemical Graph Theory  (leaves 1436..1481, 46 leaves)

| ord | key | kind | expression | Wiener index W, Zagreb M1 = sum d_v**2, Zagreb M2 = sum over edges d_u d_v, Randic index sum 1/sqrt(d_u d_v), Estrada index sum exp(lambda_i), maximum cut, minimum bisection width (n even) |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1436 | `4ed62f9f` | `Rule` | `Zagreb Indices` | `M1 = sum_v d_v**2 = sum_(uv in E) (d_u + d_v) and M2 = sum_(uv in E) d_u d_v; M1 <= m(2m/(n-1) + n - 2) (de Caen) and M1 >= 4m**2/n (Cauchy-Schwarz); for regular graphs M1 = n d**2 and M2 = m d**2 (see the computed table)` |
| 1437 | `464b8e7e` | `Rule` | `Randic Index` | `R(G) = sum_(uv in E) (d_u d_v)**(-1/2) satisfies R >= sqrt(n-1) for connected graphs with equality for the star (Bollobas-Erdos 1998) and R <= n/2 with equality for regular graphs; R(K_n) = R(C_n) = n/2 (both recomputed in the table)` |
| 1438 | `2c4a7627` | `Rule` | `Estrada Index` | `EE(G) = sum_i exp(lambda_i) = sum_k (closed walks of length k)/k!; EE(K_n) = e**(n-1) + (n-1) e**(-1); among connected graphs the path has the minimum and K_n the maximum, among trees the path is minimal and the star maximal (Deng; verified over all trees n <= 10)` |
| 1439 | `f5b027dc` | `Rule` | `Hosoya And Merrifield-Simmons Indices` | `the Hosoya index Z counts matchings and the Merrifield-Simmons index sigma counts independent sets; among trees on n vertices Z ranges from n (star) to F_(n+1) (path) and sigma from F_(n+2) (path) to 2**(n-1)+1 (star) (Gutman; verified for all trees n <= 10)` |
| 1440 | `67e3e4a9` | `Rule` | `Chemical Tree Counts` | `the numbers of trees with maximum degree at most 4 (alkane carbon skeletons) are 1, 1, 1, 2, 3, 5, 9, 18, 35, 75 for n = 1..10 (verified) and 159 for n = 11 (A000602, Cayley's enumeration of paraffins)` |
| 1441 | `9cb26c9e` | `Rule` | `Hueckel Energy` | `the pi-electron energy of a conjugated hydrocarbon is E = sum of the absolute values of the adjacency eigenvalues of its carbon graph; benzene C6 has E = 8 and E(K_n) = 2(n-1); the Gutman bounds 2 sqrt(m) <= E <= n(1+sqrt n)/2 hold (verified n <= 7)` |
| | | | **Topological indices, maximum cut and bisection width of named graphs** | |
| 1442 | `30f91349` | `Row` | `K4 (tetrahedron)` | `W=6, M1=36, M2=54, Randic 2.0000, Estrada 21.1892, max cut 4, bisection width 4` |
| 1443 | `1bee9ead` | `Row` | `K5` | `W=10, M1=80, M2=160, Randic 2.5000, Estrada 56.0697, max cut 6` |
| 1444 | `18ee99f4` | `Row` | `K6` | `W=15, M1=150, M2=375, Randic 3.0000, Estrada 150.2526, max cut 9, bisection width 9` |
| 1445 | `1715d272` | `Row` | `K3,3` | `W=21, M1=54, M2=81, Randic 3.0000, Estrada 24.1353, max cut 9, bisection width 5` |
| 1446 | `1215ca93` | `Row` | `K3,4` | `W=30, M1=84, M2=144, Randic 3.4641, Estrada 36.9790, max cut 12` |
| 1447 | `8bda3445` | `Row` | `C5` | `W=15, M1=20, M2=20, Randic 2.5000, Estrada 11.4962, max cut 4` |
| 1448 | `88da2f8c` | `Row` | `C6` | `W=27, M1=24, M2=24, Randic 3.0000, Estrada 13.6967, max cut 6, bisection width 2` |
| 1449 | `89da311f` | `Row` | `C7` | `W=42, M1=28, M2=28, Randic 3.5000, Estrada 15.9602, max cut 6` |
| 1450 | `1bffe7ce` | `Row` | `P5` | `W=20, M1=14, M2=12, Randic 2.4142, Estrada 9.9153, max cut 4` |
| 1451 | `647ea772` | `Row` | `Star K1,5` | `W=25, M1=30, M2=25, Randic 2.2361, Estrada 13.4634, max cut 5, bisection width 3` |
| 1452 | `d1329705` | `Row` | `W5 (wheel, 5-cycle rim)` | `W=20, M1=70, M2=120, Randic 2.9577, Estrada 35.8261, max cut 7, bisection width 5` |
| 1453 | `469c8b6d` | `Row` | `W6 (wheel, 6-cycle rim)` | `W=30, M1=90, M2=162, Randic 3.4142, Estrada 44.8120, max cut 9` |
| 1454 | `64355dd0` | `Row` | `Cube Q3` | `W=48, M1=72, M2=108, Randic 4.0000, Estrada 29.3938, max cut 12, bisection width 4` |
| 1455 | `96fcd7d8` | `Row` | `Q4` | `W=256, M1=256, M2=512, Randic 8.0000, Estrada 90.7140, max cut 32, bisection width 8` |
| 1456 | `0adae17d` | `Row` | `Octahedron K2,2,2` | `W=18, M1=96, M2=192, Randic 3.0000, Estrada 57.8688, max cut 8, bisection width 6` |
| 1457 | `2b76966a` | `Row` | `Icosahedron graph` | `W=108, M1=300, M2=750, Randic 6.0000, Estrada 178.6427, max cut 20, bisection width 10` |
| 1458 | `e5301ecf` | `Row` | `Petersen graph` | `W=75, M1=90, M2=135, Randic 5.0000, Estrada 34.2183, max cut 12, bisection width 5` |
| 1459 | `4a24cb5c` | `Row` | `Heawood graph` | `W=189, M1=126, M2=189, Randic 7.0000, Estrada 46.2734, max cut 21, bisection width 7` |
| 1460 | `7dc58ce1` | `Row` | `Moebius-Kantor graph` | `W=272, M1=144, M2=216, Randic 8.0000, Estrada 52.7104, max cut 24, bisection width 6` |
| 1461 | `8f223b42` | `Row` | `Pappus graph` | `W=369, M1=162, M2=243, Randic 9.0000, Estrada 59.1102, max cut 27, bisection width 7` |
| 1462 | `e5a9f4dc` | `Row` | `Desargues graph` | `W=500, M1=180, M2=270, Randic 10.0000, Estrada 65.6637, max cut 30, bisection width 6` |
| 1463 | `ebd5a3d1` | `Row` | `Dodecahedron graph` | `W=500, M1=180, M2=270, Randic 10.0000, Estrada 66.6084, max cut 24, bisection width 6` |
| 1464 | `847543fe` | `Row` | `Franklin graph` | `W=132, M1=108, M2=162, Randic 6.0000, Estrada 41.0521, max cut 18, bisection width 6` |
| 1465 | `e3371a23` | `Row` | `Frucht graph` | `W=139, M1=108, M2=162, Randic 6.0000, Estrada 44.9599, max cut 15, bisection width 4` |
| 1466 | `3c6ce5cb` | `Row` | `Wagner (Moebius ladder M8)` | `W=44, M1=72, M2=108, Randic 4.0000, Estrada 29.0952, max cut 10, bisection width 4` |
| 1467 | `044faace` | `Row` | `Nauru graph` | `W=744, M1=216, M2=324, Randic 12.0000, Estrada 78.5402` |
| 1468 | `d75dc194` | `Row` | `McGee graph` | `W=708, M1=216, M2=324, Randic 12.0000, Estrada 78.3799` |
| 1469 | `9dbaa770` | `Row` | `Tutte-Coxeter graph` | `W=1245, M1=270, M2=405, Randic 15.0000, Estrada 97.8548` |
| 1470 | `ca55cfd0` | `Row` | `Groetzsch graph` | `W=90, M1=150, M2=275, Randic 5.4277, Estrada 55.6799, max cut 16` |
| 1471 | `bbaacef7` | `Row` | `Clebsch graph (folded 5-cube)` | `W=200, M1=400, M2=1000, Randic 8.0000, Estrada 175.8449, max cut 32, bisection width 16` |
| 1472 | `ad96fe48` | `Row` | `Paley graph 9 (= rook graph K3 x K3)` | `W=54, M1=144, M2=288, Randic 4.5000, Estrada 66.0126, max cut 12` |
| 1473 | `32558628` | `Row` | `Paley graph 13` | `W=117, M1=468, M2=1404, Randic 6.5000, Estrada 426.1057, max cut 26` |
| 1474 | `36558c74` | `Row` | `Paley graph 17` | `W=204, M1=1088, M2=4352, Randic 8.5000, Estrada 3019.7051, max cut 44` |
| 1475 | `9b721e7f` | `Row` | `Kneser K(6,2)` | `W=165, M1=540, M2=1620, Randic 7.5000, Estrada 428.1423, max cut 30` |
| 1476 | `b361da98` | `Row` | `Johnson J(6,3)` | `W=300, M1=1620, M2=7290, Randic 10.0000, Estrada 8207.0715, max cut 60, bisection width 30` |
| 1477 | `f5b1ae66` | `Row` | `Complement of Petersen = L(K5)` | `W=60, M1=360, M2=1080, Randic 5.0000, Estrada 414.9786, max cut 20, bisection width 14` |
| 1478 | `552097c8` | `Row` | `Torus C4 x C4 (isomorphic to Q4)` | `W=256, M1=256, M2=512, Randic 8.0000, Estrada 90.7140, max cut 32, bisection width 8` |
| 1479 | `0fd33701` | `Row` | `Grid P3 x P3` | `W=72, M1=68, M2=96, Randic 4.4207, Estrada 28.6907, max cut 12` |
| 1480 | `37d3f540` | `Row` | `Hoffman-Singleton graph` | `W=2275, M1=2450, M2=8575, Randic 25.0000, Estrada 1304.5723` |
| 1481 | `59bafba6` | `Row` | `Mycielskian of the Groetzsch graph (23 vertices)` | `W=435, M1=962, M2=3061, Randic 11.0635, Estrada 733.7944` |


### Part P19 — DERIVED GRAPHS, HAMMING SCHEMES, HYPERGRAPHS AND MATROID LINKS  (leaves 1482..1503)


#### P19.C01 Derived And Product Constructions  (leaves 1482..1493, 12 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1482 | `9c5fb55c` | `Rule` | `Hamming Graph` | `H(d,q) on q**d words with adjacency at Hamming distance 1 is the Cartesian power K_q**d, degree d(q-1), diameter d, distance-regular, eigenvalues (q-1)d - qj with multiplicity C(d,j)(q-1)**j (j = 0..d), \|Aut\| = d!(q!)**d; H(d,2) = Q_d and H(2,q) is the rook graph (all verified for five parameter pairs)` |
| 1483 | `4dedc96f` | `Rule` | `Folded Cube And Clebsch` | `the folded n-cube is the hypercube Q_(n-1) with every vertex joined to its antipode, with 2**(n-1) vertices, degree n and diameter floor(n/2); it is bipartite iff n is even (the folded 4-cube is K_{4,4}) and the folded 5-cube is the Clebsch graph srg(16,5,0,2) (verified: diameter 2, girth 4)` |
| 1484 | `3fa8b19d` | `Rule` | `Bipartite Double Cover` | `G x K_2 has vertices (v,0),(v,1) with (u,0) ~ (v,1) iff u ~ v; its spectrum is {+-lambda_i}, it is connected iff G is connected and non-bipartite, and the double cover of the Petersen graph is the Desargues graph (spectrum symmetric; verified for all graphs n <= 6)` |
| 1485 | `1e28c3fe` | `Rule` | `Subdivision Graph` | `S(G) inserts a vertex on every edge; it is bipartite with n+m vertices and 2m edges and its adjacency spectrum consists of +-sqrt(q_i) for the non-zero signless Laplacian eigenvalues q_i of G together with zeros (verified for all graphs n = 3..6)` |
| 1486 | `c2a40b67` | `Rule` | `Total Graph And Square` | `the total graph T(G) joins elements (vertices and edges) that are adjacent or incident, chi(T(G)) = chi''(G) the total chromatic number; the square G**2 joins vertices at distance at most 2; chi(G**2) <= Delta**2 + 1 with Moore graphs attaining it` |
| 1487 | `a23eacf1` | `Rule` | `Complement Closure Of Classes` | `the complement of a self-complementary graph is isomorphic to it and these graphs have n = 0 or 1 mod 4 vertices (numbers 1, 0, 0, 1, 2, 0, 0, 10 for n = 1..8, A000171); paths P4 and C5 are the first examples` |
| 1488 | `bdc89df1` | `Rule` | `Self-Complementary Graph Structure` | `a self-complementary graph on 4k vertices has an antimorphism of order dividing a power of 2 with cycle lengths divisible by 4 and on 4k+1 vertices exactly one fixed vertex; the Paley graphs of order q = 1 mod 4 are self-complementary (verified counts to n = 8)` |
| 1489 | `ad2bc69f` | `Rule` | `Cartesian Product Distance And Connectivity` | `d_(G box H)((g,h),(g',h')) = d_G(g,g') + d_H(h,h'); diameter and radius add; G box H is connected iff both are; the Cartesian product is the only product for which this holds without parity conditions` |
| 1490 | `21918055` | `Rule` | `Strong Product Capacity` | `alpha(G boxtimes H) >= alpha(G) alpha(H) with strict inequality for C5 (5 versus 4, verified) and theta(G boxtimes H) = theta(G) theta(H); Theta(G) = sup_k alpha(G**k)**(1/k) is the Shannon capacity` |
| 1491 | `df6a2ec4` | `Rule` | `Kneser Subgraphs And Schrijver Graphs` | `the Schrijver graph SG(n,k) is the subgraph of K(n,k) on stable (no two cyclically consecutive elements) k-subsets; it is vertex-critical with chi = n-2k+2 (Schrijver 1978); SG(5,2) = C5` |
| 1492 | `1e0b692b` | `Rule` | `Tensor Product Chromatic Number Bounds` | `chi(G x H) <= min(chi(G), chi(H)); equality was conjectured by Hedetniemi, holds for complete graphs (Greenwell-Lovasz 1974) and 4-chromatic graphs (El-Zahar-Sauer 1985) and fails in general (Shitov 2019)` |
| 1493 | `5ed47313` | `Rule` | `Iterated Mycielskians` | `iterating the Mycielski construction from K_2 gives C5 (5 vertices), the Groetzsch graph (11) and a 23-vertex 5-chromatic triangle-free graph (computed: chi = 5, order of the automorphism group 10, 71 edges); the k-th iterate has 3*2**(k-1) - 1 vertices` |


#### P19.C02 Hypergraphs And Matroid Links  (leaves 1494..1503, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1494 | `fd3fc15f` | `Rule` | `Hypergraph Definitions` | `a hypergraph has vertex set V and edge family E of non-empty subsets; the incidence graph is bipartite; the dual hypergraph swaps vertices and edges; the 2-section (clique graph) joins vertices lying in a common edge; Berge cycles generalise cycles` |
| 1495 | `465310f1` | `Rule` | `Hypergraph Colouring And Matching` | `a hypergraph is 2-colourable (has property B) if some colouring has no monochromatic edge; Erdos: every k-uniform hypergraph with fewer than 2**(k-1) edges is 2-colourable; the Fano plane is the smallest non-2-colourable 3-uniform hypergraph (7 edges on 7 vertices)` |
| 1496 | `5d5f3316` | `Rule` | `Ryser Conjecture` | `tau(H) <= (r-1) nu(H) for r-partite hypergraphs (open; true for r = 2 by Konig and r = 3 by Aharoni 2001); here tau is the covering number and nu the matching number` |
| 1497 | `f78555af` | `Rule` | `Matroid Of A Graph` | `the cycle matroid M(G) has the edges as ground set, rank n - c(G), circuits the cycles and bases the spanning forests (their number is tau(G) for connected G by the matrix-tree theorem); the bond matroid M*(G) is its dual with circuits the minimal edge cuts` |
| 1498 | `d7378108` | `Rule` | `Whitney Two-Isomorphism` | `two graphs have the same cycle matroid iff they are related by Whitney twists and vertex identifications and splittings; for 3-connected graphs M(G) determines G (Whitney 1933); planar graphs have M*(G) = M(G*)` |
| 1499 | `6e9c2fcc` | `Rule` | `Graphic Matroid Facts` | `a matroid is graphic iff it has no minor among U_{2,4}, F_7, F_7*, M*(K_5), M*(K_{3,3}) (Tutte 1959); graphic matroids are regular, representable over every field, and totally unimodular; the Tutte polynomial of the matroid equals that of the graph` |
| 1500 | `388e1303` | `Rule` | `Tutte Polynomial Of Matroids` | `T(M;x,y) = sum_(A subset E) (x-1)**(r(E)-r(A)) (y-1)**(\|A\|-r(A)) with the graph evaluations above; independence polynomial counts independent sets (forests) T(M;2,1) and bases T(M;1,1) (verified for graphs n <= 6)` |
| 1501 | `35ef53ef` | `Rule` | `Rigidity And Laman Graphs` | `a graph on n >= 2 vertices is generically minimally rigid in the plane iff it has 2n-3 edges and every subgraph on k vertices has at most 2k-3 edges (Laman 1970); generic rigidity matroid of rank 2n-3 (K_n for n <= 3, K_4 is rigid with 5 of 6 edges needed)` |
| 1502 | `818e529d` | `Rule` | `Matching And Transversal Matroids` | `the sets of vertices coverable by a matching form a matroid (matching matroid); transversal matroids from bipartite graphs are the independent sets of A matched into B (Edmonds-Fulkerson); matroid union and intersection give edge-disjoint spanning tree packing (Nash-Williams-Tutte, verified in the connectivity part)` |
| 1503 | `4a98a0b6` | `Rule` | `Greedy Algorithm And Matroids` | `a set system is a matroid iff the greedy algorithm finds a maximum weight independent set for every weight function (Rado-Edmonds); Kruskal's MST is greedy on the cycle matroid and the number of MSTs equals the number of bases of minimum weight` |


### Part P20 — FALLBACK AND APPROXIMATION METHODS: GRAPH THEORY  (leaves 1504..1675)


#### P20.C01 Diagnosis: Choosing Between Exact And Approximate Graph Computation  (leaves 1504..1511, 8 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1504 | `f9d8a140` | `Rule` | `Fallback Decision Ladder For Graph Problems` | `first test whether a catalogue closed form applies (named family, product, line graph, tree, cograph, chordal); then whether the instance is polynomial by structure (bipartite, perfect, chordal, planar, bounded treewidth, claw-free); then exact exponential or parameterised search; only then heuristics with certificates and approximation algorithms with ratios` |
| 1505 | `9de99f87` | `Rule` | `Structure Probes In Near-Linear Time` | `degeneracy by peeling in O(m), connected and biconnected components in O(n+m), bipartiteness by BFS, chordality by maximum cardinality search in O(n+m), planarity in O(n), cograph and modular decomposition in O(n+m), treewidth upper bound by min-degree or min-fill elimination; each probe either unlocks an exact polynomial method or bounds the exponent of a parameterised one` |
| 1506 | `85ef22d2` | `Rule` | `Parameter Selection Table` | `independent set, vertex cover, dominating set and colouring on treewidth w cost 2**w n, 2**w n, 3**w n and w**O(w) n or 3**w n respectively; on degeneracy d clique enumeration costs O(d n 3**(d/3)); on solution size k vertex cover costs 1.2738**k + kn; choose by the smallest of w, d, k that the probes report` |
| 1507 | `b417a330` | `Rule` | `Size Thresholds For Exact Solvers In Practice` | `colour-bounded branch and bound solves the DIMACS brock400 instances (400 vertices, density 0.75) within minutes to hours and random graphs of density 0.9 become hard near 200 vertices; branch and cut solves maximum cut and Held-Karp-type TSP far beyond 25 cities (Concorde solved a 85900-city instance), so test the actual instance before assuming infeasibility` |
| 1508 | `e7be12b0` | `Rule` | `When Exactness Is Hopeless` | `no polynomial algorithm is expected for NP-hard problems; ETH rules out 2**o(n) for 3-colouring, independent set and Hamiltonian cycle and rules out n**o(k) for k-clique, so average-case structure (sparsity, bounded width, planarity) or approximation are the only fallbacks` |
| 1509 | `104efcd6` | `Rule` | `Cost Of Exactness Versus Quality Table` | `a maximal matching 2-approximation for vertex cover is linear time and at most 2 OPT (worst ratio exactly 2 observed on all graphs n <= 7); the LP and Nemhauser-Trotter kernel fix a subset of vertices in polynomial time; branch and reduce then closes the rest` |
| 1510 | `d253666d` | `Rule` | `Diagnostic For Graph Density And Regime` | `sparse (m = O(n)) favours adjacency lists, BFS-based and peeling methods and treewidth DP; dense (m = Theta(n**2)) favours bit-parallel and matrix methods (n**omega) and the regularity-lemma style sampling; mid-density random graphs are the hardest for clique and colouring branch and bound` |
| 1511 | `65b62d5f` | `Rule` | `Failure Modes To Test Before Trusting A Heuristic Output` | `verify colourings and covers directly (linear time), compare against a fast lower bound (clique, Hoffman, Lovasz theta, LP), and re-run with a second method; greedy and local search can be arbitrarily bad (the crown graph forces greedy to use n colours versus 2, verified n = 4, 6, 8)` |


#### P20.C02 Exact Algorithm Extensions That Stay Exponential But Practical  (leaves 1512..1529, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1512 | `08d180e8` | `Rule` | `Branch And Reduce Maximum Independent Set` | `branch on a maximum degree vertex v (take v, or delete v and decide among its neighbours), apply reductions for degree 0, 1, 2 vertices, domination and folding; O(1.2210**n) (Xiao-Nagamochi 2013) improved to O(1.1996**n) (Xiao-Nagamochi 2017), and in practice reductions plus branching solve sparse graphs with 10**5 vertices exactly` |
| 1513 | `a9569ffd` | `Rule` | `Reduction Rules For Vertex Cover` | `degree 1 (take the neighbour), degree 2 folding, domination, LP/crown reduction (Nemhauser-Trotter keeps a kernel with at most 2k vertices; half-integrality of the LP verified for all graphs n <= 6) and Buss' rule (a vertex of degree > k is forced; afterwards at most k**2 edges remain, verified to preserve the optimum on 150 random graphs)` |
| 1514 | `4d175ae7` | `Rule` | `Bounded Search Tree Vertex Cover` | `pick an edge uv and branch on putting u or v in the cover, depth k, 2**k leaves; measured calls <= 2**(k+1) on 200 random graphs; improved branching on degree-3 vertices gives 1.2738**k (Chen-Kanj-Xia) and the combination with kernels gives O(1.2738**k + kn)` |
| 1515 | `92d1cbc8` | `Rule` | `Inclusion-Exclusion Colouring` | `a graph is k-colourable iff sum_(S subset V) (-1)**(n-\|S\|) i(S)**k > 0 where i(S) counts independent subsets of S; computed by zeta transform in O*(2**n) time and space (Bjorklund-Husfeldt-Koivisto 2009); verified against the chromatic polynomial for all graphs n <= 6 and on Petersen (chi = 3) and the 11-vertex Groetzsch graph (chi = 4)` |
| 1516 | `5d4083b7` | `Rule` | `Lawler And Subset Convolution Colouring` | `Lawler's dynamic programme over maximal independent sets gives O(2.4423**n) (3**n/2.44**n refinement), Eppstein 2.4150**n, Byskov 2.4023**n; the O*(2**n) inclusion-exclusion method dominates and needs exponential memory, so in practice use treewidth or branch and bound below n = 60` |
| 1517 | `39bc196a` | `Rule` | `Chromatic Polynomial Frontier DP` | `processing vertices in a good order and tracking the partition of the active frontier into colour classes counts k-colourings exactly with state size Bell(frontier width); implemented for all named graphs of at most 20 vertices (Petersen polynomial reproduced exactly) and cost grows like Bell(w)*n; useless for dense graphs of width above about 14` |
| 1518 | `3dc410f0` | `Rule` | `Held-Karp And Subset DP Template` | `Hamiltonian cycle, TSP and Steiner tree dynamic programmes over subsets cost O(2**n n**2) time and O(2**n n) space (Held-Karp, Dreyfus-Wagner O(3**k n)); the Hamiltonian cycle count of K_n, Q_3, Q_4 was reproduced by the same DP (n-1)!/2, 6, 1344` |
| 1519 | `d754146b` | `Rule` | `Treewidth Dynamic Programming Recipe` | `build an elimination ordering by min-fill or min-degree, form bags of size w+1 and run table DP per bag; maximum independent set uses tables of 2**(w+1) entries (verified against brute force on 80 random graphs with min-degree orderings); costs 2**w n for independent set and vertex cover, 3**w n for dominating set and 3-colouring, (2+sqrt 2)**w n for Hamiltonian cycle by cut-and-count (Cygan et al.)` |
| 1520 | `d39b7d0d` | `Rule` | `Elimination Ordering Quality Table` | `exact treewidth versus heuristics over all graphs n <= 8: min-degree elimination is optimal on all but 1 of 1044 graphs for n = 7 and all but 90 of 12346 for n = 8; min-fill is optimal on all but 1 and 32 respectively; both never underestimate (verified n <= 8)` |
| 1521 | `7da2eb58` | `Rule` | `Cut-And-Count And Algebraic Methods` | `cut-and-count turns connectivity constraints into counting modulo 2 so that Steiner tree, feedback vertex set and Hamiltonian cycle run in c**w n with small c (Cygan et al. 2011); the algebraic k-path algorithm detects a k-vertex path in O*(2**k) (Williams) and O*(1.657**k) for undirected graphs (Bjorklund-Husfeldt-Kaski-Koivisto)` |
| 1522 | `9b8e1cb0` | `Rule` | `Color-Coding For Short Paths And Cycles` | `colour vertices randomly with k colours; a fixed k-path is colourful with probability k!/k**k (24/625 = 0.0384 for k = 5, verified), a colourful path is found by DP over colour subsets in O(2**k m), so e**k repetitions give constant success; derandomised by perfect hash families of size e**k k**O(log k) log n (Alon-Yuster-Zwick, Naor-Schulman-Srinivasan)` |
| 1523 | `e464447c` | `Rule` | `Colour-Coding Implementation Check` | `the colourful-path DP with 300 random colourings detected a 4-path exactly when one existed on 60 random graphs n <= 9 (failure probability per trial is 1 - k!/k**k, so about 1/p log(1/delta) trials give error delta)` |
| 1524 | `806d8567` | `Rule` | `Kernelisation Beyond Vertex Cover` | `feedback vertex set has a quadratic kernel (Thomasse), cluster editing and k-path have polynomial or no polynomial kernel (k-path has no polynomial kernel unless NP is in coNP/poly, Bodlaender et al.); crown decompositions give 3k vertex kernels for several problems` |
| 1525 | `2d912da7` | `Rule` | `Exact Counting By Transfer Matrix And Kasteleyn` | `planar perfect matchings by a Pfaffian determinant in O(n**3), domino tilings of the 8 x 8 board 12988816 reproduced by both the transfer matrix DP and the Kasteleyn product formula; independent sets and colourings of grid strips by transfer matrices in O(c**w) per column` |
| 1526 | `1fa6f843` | `Rule` | `Tutte Polynomial Deletion-Contraction With Memoisation` | `exponential in the worst case (O(1.6**m) with tree-width tricks); the Fortuin-Kasteleyn spanning-subgraph sum is #P-hard except on the hyperbola (x-1)(y-1) = 1; for graphs of treewidth w the Tutte polynomial costs O(2**O(w log w) n) (Noble; Bjorklund-Husfeldt-Kaski-Koivisto subset methods O*(2**n))` |
| 1527 | `2d4b09d6` | `Rule` | `Hamiltonicity And Matching By Algebra` | `determinant and Pfaffian formulations count perfect matchings of planar graphs exactly; the permanent of a 0-1 matrix equals the number of bipartite perfect matchings and Ryser's formula costs O(2**n n) (verified on 40 matrices)` |
| 1528 | `962da311` | `Rule` | `Exact Subgraph Isomorphism And Clique Via Colour Bounds` | `Tomita-Seki and San Segundo bit-parallel algorithms bound the clique by greedy colouring of the candidate set; verified on 10 random G(60,0.6) with 46 times fewer search nodes than size-bounded search and identical answers (omega = clique number computed independently)` |
| 1529 | `ceb484ce` | `Rule` | `Algorithm Engineering Constants` | `bitsets pack n vertices into n/64 words giving 64-fold speed-ups for neighbourhood intersection; degeneracy ordering reduces the clique search width; preprocessing by peeling vertices of degree < k - 1 removes most of a sparse real-world graph before an exact clique search` |


#### P20.C03 Colouring, Clique And Independent Set Heuristics With Measured Behaviour  (leaves 1530..1545, 16 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1530 | `264e6c4a` | `Rule` | `Greedy Colouring Orders And Bounds` | `any order uses at most Delta+1 colours; smallest-last (degeneracy) order uses at most d+1 colours with d the degeneracy (Szekeres-Wilf, verified n <= 7); largest-degree-first (Welsh-Powell) uses at most max_i min(d_i+1, i); measured suboptimality of largest-first greedy: 11 of 1044 graphs for n = 7 and 374 of 12346 for n = 8` |
| 1531 | `c9d147c0` | `Rule` | `Adversarial Greedy Orders` | `the crown graph (K_{n,n} minus a perfect matching) is bipartite but the order a1 b1 a2 b2 ... forces greedy to use n colours (verified n = 4, 6, 8); orders by decreasing degree or DSATUR avoid this and give 2 colours` |
| 1532 | `cdc94cb1` | `Rule` | `DSATUR Brelaz Algorithm` | `repeatedly colour the vertex of maximum saturation degree (ties by degree) with the smallest feasible colour; exact on bipartite graphs, cycles and wheels; costs O(n**2) or O(m log n); measured on all graphs: optimal on every graph with n <= 7 and suboptimal on 19 of 12346 graphs for n = 8 (tie rule saturation, then degree, then index)` |
| 1533 | `1d80f9b1` | `Rule` | `DSATUR As Branch And Bound` | `using DSATUR as the branching order with the incumbent colouring as bound gives an exact colouring algorithm (Brelaz 1979; San Segundo 2012 with PASS tie-breaking) practical to about 100 vertices of mid density; saturation-based ordering gives the tightest pruning` |
| 1534 | `830157c1` | `Rule` | `Recursive Largest First` | `RLF builds colour classes one at a time as maximal independent sets chosen to maximise the number of neighbours already excluded; it usually uses fewer colours than DSATUR on dense random graphs, but all fast heuristics stay near n/log_2 n colours on G(n,1/2) while chi is about n/(2 log_2 n), a factor 2 gap that no polynomial algorithm is known to close (Bollobas 1988; Grimmett-McDiarmid)` |
| 1535 | `8e655dd2` | `Rule` | `TabuCol Local Search` | `fix k, minimise the number of monochromatic edges over k-colourings by moves (v, c) with tabu tenure about 0.6 * (number of conflicting vertices) + U(0,9) (Hertz-de Werra, Galinier-Hao); on a planted 4-colourable graph G(60, 0.2) a proper 4-colouring was found in 85 iterations and the Petersen graph was 3-coloured but never 2-coloured` |
| 1536 | `6f6a8e3e` | `Rule` | `Hybrid Evolutionary Colouring` | `the HEA of Galinier-Hao combines the greedy partition crossover (GPX) with TabuCol and holds many DIMACS colouring records; the diagnostic is that the best-known k is reached repeatedly from random starts, otherwise a lower bound (clique, Hoffman, theta) is not yet matched` |
| 1537 | `69bab4de` | `Rule` | `Lower Bounds For Colouring` | `certificates include a clique (omega), Hoffman 1 - lambda_1/lambda_n (verified n <= 7), Lovasz theta of the complement (verified on circulants and Paley graphs), fractional chromatic number n/alpha for vertex-transitive graphs and the colouring-LP of independent sets solved by column generation` |
| 1538 | `b634a4be` | `Rule` | `Gap Statistics For Bounds` | `on the Petersen graph Hoffman gives chi >= 2.5 so chi >= 3 matching chi = 3, on K(6,2) theta/Hoffman give 4 matching chi = 4, on C5 theta(C5) = sqrt 5 = 2.236 gives chi >= 3; for the Paley graph on 17 vertices omega = 3 but chi = 6 so clique bounds can be far from chi` |
| 1539 | `ad4159cb` | `Rule` | `Maximum Clique Heuristics` | `greedy colouring bound plus incumbent branch and bound (verified exact), reactive local search RLS and dynamic local search DLS-MC find the DIMACS cliques of brock800 only with long runs, because planted brock cliques have degrees below average; failure mode is deceptive hidden cliques` |
| 1540 | `cd418464` | `Rule` | `Minimum-Degree Greedy Independent Set` | `repeatedly pick a minimum degree vertex and delete its closed neighbourhood; it achieves at least sum_v 1/(d_v+1) >= n/(d+1) (Caro-Wei, Turan) and is within a factor (Delta+2)/3 of the optimum on graphs of maximum degree Delta (Halldorsson-Radhakrishnan); verified that the Caro-Wei bound holds and is attained by the greedy output on all graphs n <= 8` |
| 1541 | `836f2482` | `Rule` | `Local Search Independent Set ARW` | `the Andrade-Resende-Werneck iterated local search with (1,2)-swaps (remove one vertex, insert two non-adjacent free neighbours) in O(m) per pass is the practical default for large sparse graphs` |
| 1542 | `c0728872` | `Rule` | `Independent Set Via Reductions And Kernels` | `KaMIS applies degree-2 folding, twin, domination and unconfined-vertex reductions then evolutionary search; the kernelised graph is often small enough for exact branch and bound` |
| 1543 | `bec5b8b9` | `Rule` | `Vertex Cover Local Search` | `NuMVC and FastVC use edge weighting with configuration checking and linear-time construction; the 2-approximation by maximal matching gives at most 2 OPT (verified ratio 2.000 attained on all graphs n <= 7) and the LP lower bound is half-integral (verified)` |
| 1544 | `73ff5224` | `Rule` | `Dominating Set Heuristics` | `greedy picks the vertex covering most uncovered vertices and has ratio H(Delta+1) <= ln n + 1; local search with swap neighbourhoods (1-2 swaps) improves it; exact ILP with domination constraints solves graphs of a few hundred vertices` |
| 1545 | `a13f33ad` | `Rule` | `Greedy Set Cover Ratio` | `greedy for set cover and dominating set gives H_n = 1 + 1/2 + ... + 1/n <= 1 + ln n, tight up to lower order terms and optimal under P != NP (Feige 1998, Dinur-Steurer 2014)` |


#### P20.C04 Cuts, Partitioning And Spectral And Semidefinite Methods  (leaves 1546..1563, 18 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1546 | `2a9d9d7a` | `Rule` | `Spectral Bisection Fiedler` | `split vertices by the sign (or median) of the second Laplacian eigenvector; for two K5 joined by a bridge edge the sign pattern recovers both cliques exactly (lambda_2 = 0.298438, verified); guarantees come from Cheeger: lambda_2/2 <= h <= sqrt(2 Delta lambda_2) (verified n <= 7)` |
| 1547 | `7e0ccf70` | `Rule` | `Sweep Cut Of The Normalised Eigenvector` | `sort vertices by D**(-1/2) v_2 and take the best prefix; its conductance is at most sqrt(2 lambda_2) where lambda_2 is the second normalised Laplacian eigenvalue and at least phi* >= lambda_2/2 (all checked on 994 connected graphs n <= 7); this is the Alon-Milman-Cheeger rounding` |
| 1548 | `d20d7b9e` | `Rule` | `Cheeger Bound Tightness Examples` | `the cycle C_n has phi ~ 4/n and lambda_2 ~ 4 pi**2/n**2 so the sqrt(2 lambda_2) side is tight, while the hypercube Q_d has h = 1 and lambda_2 = 2 so the lambda_2/2 side is tight (Mohar's sharper h <= sqrt(lambda_2(2 Delta - lambda_2)) fails only for K_3 up to n = 7)` |
| 1549 | `b9cf2771` | `Rule` | `Spectral Clustering Pipeline` | `compute the k smallest eigenvectors of the normalised Laplacian (Lanczos or LOBPCG, cost O(k m) per iteration), embed vertices, run k-means; guarantees under a gap condition lambda_(k+1) >> lambda_k (Peng-Sun-Zanetti, Lee-Oveis Gharan-Trevisan higher-order Cheeger with O(k**2) factor); failure modes are missing gap and degree heterogeneity (use the normalised or regularised Laplacian)` |
| 1550 | `93ceb2d8` | `Rule` | `Higher-Order Cheeger` | `lambda_k/2 <= rho(k) <= O(k**2) sqrt(lambda_k) and rho(k) <= O(sqrt(lambda_(2k) log k)) for the k-way expansion constant rho(k) (Lee-Oveis Gharan-Trevisan 2012)` |
| 1551 | `1e260074` | `Rule` | `Multilevel Partitioning METIS` | `coarsen by heavy-edge matching until the graph has about 100 vertices, partition, then project back with Kernighan-Lin/Fiduccia-Mattheyses refinement; cost O(m) per level and total O(m log k) for k parts, producing bisections within a few percent of the best known for meshes; fails on graphs without geometric structure and on very skewed degrees` |
| 1552 | `7e63eb41` | `Rule` | `Kernighan-Lin And Fiduccia-Mattheyses` | `pass-based swap heuristics for bisection with O(m) per pass using gain buckets (FM); only local optimality is guaranteed, so use multiple random starts and multilevel coarsening` |
| 1553 | `99be28a0` | `Rule` | `Bisection Width Reference Values` | `the minimum bisection widths computed exactly are 8 for Q4, 16 for the Clebsch graph, 14 for the complement of the Petersen graph, 30 for the Johnson graph J(6,3) (all in the table above); Q_d has bisection width 2**(d-1) (Harper, edge-isoperimetric)` |
| 1554 | `5d4100b5` | `Rule` | `Max-Cut Semidefinite Relaxation Goemans-Williamson` | `maximise sum_(uv) (1 - x_u . x_v)/2 over unit vectors, round with a random hyperplane; expected cut at least alpha_GW = min_theta (2/pi) theta/(1 - cos theta) = 0.878567 times the SDP value (constant recomputed numerically), tight under the Unique Games Conjecture` |
| 1555 | `5884ceec` | `Rule` | `Max-Cut C5 Integrality Gap` | `the SDP optimum for C5 is 5(5+sqrt 5)/8 = 4.5225 with vectors at angle 4 pi/5, the true maximum cut is 4, so the gap ratio is 0.8845; hyperplane rounding of this solution has expected cut exactly 5 * (4 pi/5)/pi = 4 (verified by simulation)` |
| 1556 | `4372941b` | `Rule` | `Burer-Monteiro Low-Rank Max-Cut` | `replace the PSD matrix by n unit vectors in R**r with r(r+1)/2 > n (Barvinok-Pataki), r about sqrt(2n); the mixing method x_i <- -normalise(sum_(j ~ i) x_j) is block coordinate ascent with linear convergence (Wang-Chang-Kolter); it reached the exact SDP optimum 4.522542 on C5 with r = 2 and values at least the exact maximum cut on 12 random graphs with n = 12..18 and r = floor(sqrt(2n))+1` |
| 1557 | `5d6fcecf` | `Rule` | `Rounding Statistics For GW` | `on 12 random graphs (n = 12..18) the mean hyperplane-rounded cut was at least 0.913 times the SDP value and the best of 200 roundings equalled the exact maximum cut on every instance; cost per rounding is O(r m)` |
| 1558 | `920c7fed` | `Rule` | `Lovasz Theta By SDP Or Symmetry` | `theta(G) = min lambda_max(A) over symmetric A with a_ij = 1 on non-edges and on the diagonal; generic interior point methods are high-order polynomial (about n**6 operations), first-order and low-rank methods reach n in the thousands; for circulants it reduces to a small optimisation over characters (computed theta(C5) = 2.236068, theta(C7) = 3.317667, theta(Paley 17) = 4.123106)` |
| 1559 | `17d30964` | `Rule` | `Theta Sandwich And Verification` | `alpha <= theta <= chi-bar always; checked on circulants (8; 1,4): 3 <= 3.4142 <= 4 and (9; 1,2): 3 = 3 = 3; for perfect graphs theta equals alpha and chi-bar so rounding theta gives the exact answers in polynomial time (Grotschel-Lovasz-Schrijver)` |
| 1560 | `6e991482` | `Rule` | `Sparsest Cut Approximations` | `Leighton-Rao LP gives O(log n), Arora-Rao-Vazirani SDP with triangle inequalities gives O(sqrt(log n)), and spectral partitioning gives O(sqrt(OPT)) only; hardness beyond constants under UGC (Chawla-Krauthgamer-Kumar-Rabani-Sivakumar); ARV runs in O(n**2 polylog) with matrix multiplicative weights (Arora-Kale, Sherman)` |
| 1561 | `51ac6cbc` | `Rule` | `Local Graph Clustering Push Methods` | `approximate personalised PageRank by the push algorithm of Andersen-Chung-Lang computes a vector with residual at most epsilon d_v in O(1/(epsilon alpha)) operations independent of graph size; a sweep cut finds a cluster of conductance O(sqrt(phi)) around a seed in a cluster of conductance phi; failure mode is seeds on the boundary of poorly separated clusters` |
| 1562 | `bdb2312a` | `Rule` | `Modularity And Community Detection Louvain` | `greedy modularity maximisation in O(m) per pass has a resolution limit sqrt(2m) (Fortunato-Barthelemy) and may produce disconnected communities (fixed by Leiden, Traag-Waltman-van Eck 2019); modularity maximisation is NP-hard (Brandes et al.)` |
| 1563 | `531b1749` | `Rule` | `Densest Subgraph` | `Goldberg's flow algorithm finds the exact densest subgraph in O(n m log n); Charikar's greedy peeling gives a 1/2-approximation in O(m) time and Greedy++ converges to (1 - epsilon) by iterated peeling; the degeneracy d satisfies d/2 <= max density <= d` |


#### P20.C05 Approximation Algorithms With Ratios And Failure Modes  (leaves 1564..1580, 17 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1564 | `29eacbd0` | `Rule` | `Vertex Cover Maximal Matching` | `take both endpoints of a greedily built maximal matching; ratio 2 because OPT >= matching size (verified: cover <= 2 OPT and matching <= OPT on all graphs n <= 7); tight on K_{n,n} and perfect matchings; best known ratio 2 - Theta(1/sqrt(log n)) (Karakostas) and hardness 1.3606 (Dinur-Safra), 2 - epsilon under UGC` |
| 1565 | `55f2447e` | `Rule` | `Vertex Cover LP Rounding` | `the LP relaxation has half-integral optimal vertices (Nemhauser-Trotter; the optimum over half-integral points equals half the maximum matching of the bipartite double cover, verified n <= 6); rounding x_v >= 1/2 up gives ratio 2 and the integral part of any optimal LP solution lies in some optimal cover` |
| 1566 | `98192bc6` | `Rule` | `Maximum Independent Set Approximation` | `no n**(1-epsilon) approximation unless P = NP (Hastad, Zuckerman); best known O(n (log log n)**2/log**3 n) (Feige 2004); on bounded degree Delta greedy and local search give (Delta+2)/3 and Delta/ln**2 Delta type ratios; on planar graphs Baker's technique gives a PTAS 1 + epsilon in time 2**O(1/epsilon) n` |
| 1567 | `e140eb5f` | `Rule` | `Metric TSP Double Tree And Christofides` | `the MST doubled gives ratio 2 (observed worst 1.306 on 60 random Euclidean instances n <= 9), Christofides adds a minimum perfect matching on odd-degree vertices and gives ratio 1.5 (observed worst 1.177; the matching weighs at most OPT/2, verified); Karlin-Klein-Oveis Gharan improved to 1.5 - 10**(-36); the integrality gap of the Held-Karp LP is at most 3/2 conjecturally 4/3` |
| 1568 | `e818d38c` | `Rule` | `TSP Special Cases` | `Euclidean TSP has a PTAS (Arora 1998, Mitchell: (1+epsilon) in n (log n)**O(1/epsilon) after structure theorem), planar graph TSP has a PTAS (Klein), asymmetric TSP has an O(1)-approximation (Svensson-Tarnawski-Vegh 2018); general TSP admits no constant ratio unless P = NP` |
| 1569 | `96699306` | `Rule` | `Lin-Kernighan And 2-Opt Local Search` | `2-opt and Or-opt local search give about 5 percent above the Held-Karp bound on random Euclidean instances and Lin-Kernighan-Helsgaun about 1 percent (Johnson-McGeoch); worst-case local optima are far from constant ratio (Chandra-Karloff-Tovey), so use the Held-Karp bound as the certificate` |
| 1570 | `b5564aad` | `Rule` | `Steiner Tree Approximations` | `MST of the metric closure gives 2(1 - 1/t), Zelikovsky 11/6, Robins-Zelikovsky 1.55 and the LP-based algorithm of Byrka-Grandoni-Rothvoss-Sanita 1.39 (ln 4 + epsilon); hardness 96/95 (Chlebik-Chlebikova); primal-dual Goemans-Williamson gives 2 for Steiner forest` |
| 1571 | `9fb7f461` | `Rule` | `Steiner Network Design Jain` | `the iterative rounding algorithm for survivable network design finds a solution of cost at most 2 OPT (Jain 2001); the key lemma is that every basic LP solution has an edge with x_e >= 1/2` |
| 1572 | `7c5b0895` | `Rule` | `Facility Location And k-Center Ratios` | `metric k-center has a 2-approximation (Hochbaum-Shmoys, Gonzalez farthest-first) and is NP-hard within 2 - epsilon; k-median 2.611 (Byrka-Pensyl-Rybicki-Srinivasan-Trinh); uncapacitated facility location 1.488 (Li 2013) with hardness 1.463 (Guha-Khuller)` |
| 1573 | `8b19d246` | `Rule` | `Maximum Cut Local Search` | `single-vertex flip local search gives at least half the edges and runs in O(m) per improving pass (at most m flips); random assignment also gives 1/2; Goemans-Williamson improves to 0.878567 and the Trevisan spectral algorithm achieves 0.531` |
| 1574 | `e0bd57e9` | `Rule` | `Maximum Cut Hardness` | `NP-hard to approximate within 16/17 + epsilon (Hastad, Trevisan-Sorkin-Sudan-Williamson), and within alpha_GW + epsilon under the Unique Games Conjecture (Khot-Kindler-Mossel-O'Donnell); max-cut is polynomial on planar graphs by T-join matching (Hadlock)` |
| 1575 | `830830bc` | `Rule` | `Graph Colouring Approximation` | `n**(1-epsilon) hardness (Zuckerman); the best polynomial algorithm uses O(n (log log n)**2/log**3 n) colours (Halldorsson); 3-colourable graphs are coloured with O(n**0.19996) colours (Kawarabayashi-Thorup 2017) while colouring a 3-colourable graph with 4 colours is NP-hard (Khanna-Linial-Safra 2000) and with 5 colours is NP-hard (Bulin-Krokhin-Oprsal 2019)` |
| 1576 | `4154356a` | `Rule` | `Chromatic Number Of Perfect Graphs By Theta` | `for perfect graphs theta(complement) = omega = chi so an additive-error 1/2 approximation of theta rounds exactly; the Grotschel-Lovasz-Schrijver ellipsoid method then colours perfect graphs in polynomial time` |
| 1577 | `c3e83ffd` | `Rule` | `Dominating Set And Set Cover Greedy` | `greedy achieves H(Delta+1) <= 1 + ln(Delta+1) and cannot be improved to (1 - epsilon) ln n unless P = NP (Dinur-Steurer); on planar graphs there is a PTAS (Baker) and a 2**O(sqrt k) FPT algorithm` |
| 1578 | `60d6632d` | `Rule` | `Feedback Vertex And Arc Set` | `feedback vertex set has a 2-approximation (Bafna-Berman-Fujito, Becker-Geiger) via local ratio and weight-splitting; minimum feedback arc set has an O(log n log log n) approximation (Even-Naor-Schieber-Sudan) and is hard within constants under UGC; PTAS for tournaments (Kenyon-Mathieu-Schudy)` |
| 1579 | `042bcaff` | `Rule` | `Densest k-Subgraph And Clique Hardness` | `densest k-subgraph has an n**(1/4 + epsilon) approximation (Bhaskara et al.) and no PTAS under standard assumptions; planted clique of size c sqrt n is found by spectral methods (Alon-Krivelevich-Sudakov) while size log n cliques are information-theoretically present and computationally hidden` |
| 1580 | `ffd7c5de` | `Rule` | `Bin Packing And Scheduling Graph Models` | `first-fit decreasing gives 11/9 OPT + 6/9 and asymptotic PTAS exist (Fernandez de la Vega-Lueker); makespan scheduling has a PTAS (Hochbaum-Shmoys); both appear through interval graph colouring and conflict graphs` |


#### P20.C06 Sampling, Markov Chains And Randomised Algorithms  (leaves 1581..1593, 13 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1581 | `1a9e5be3` | `Rule` | `Wilson Uniform Spanning Tree Sampler` | `loop-erased random walks from vertices in any order produce a uniformly random spanning tree in expected time equal to the mean hitting time of the graph (O(n**3) worst case, O(n log n) on expanders); on K4 it hit all 16 trees with chi-square 13.5 (15 degrees of freedom, 99.9 percent point 37.7) over 32000 samples` |
| 1582 | `798f0798` | `Rule` | `Aldous-Broder And Determinantal Sampling` | `the first-entrance tree of a random walk is uniform and takes the cover time (2 m (n-1) worst case); the tree edge indicators form a determinantal process with kernel given by effective resistances P(e in T) = R_e, sum_e R_e = n-1 (Foster; verified exactly for all connected graphs n <= 7 and for K_24 where every R_e = 2/24)` |
| 1583 | `fd371278` | `Rule` | `Glauber Dynamics For Colourings Jerrum` | `single-site Metropolis or heat-bath chain on proper q-colourings is rapidly mixing for q > 2 Delta (path coupling, Jerrum 1995), improved to q > 11 Delta/6 (Vigoda 1999) and below via Chen-Delcourt-Moitra-Perarnau-Postle (q > (11/6 - epsilon0) Delta); the chain is not irreducible for q <= Delta + 1 (C6 with q = 3 and K4 with q = 4 are frozen, verified)` |
| 1584 | `b4c40a1f` | `Rule` | `Glauber Measured Contraction` | `for 5-colourings of C5 (q = 2 Delta + 1, 1020 states) the total variation distance from the uniform distribution falls 0.328, 0.093, 0.0075, 0.0006 at t = 10, 20, 40, 60 steps, a contraction of about 0.88 per step; path coupling gives mixing time O(n log n) for q > 2 Delta (Jerrum 1995)` |
| 1585 | `4cad19e1` | `Rule` | `Coupling From The Past` | `Propp-Wilson monotone coupling from the past samples exactly from the stationary law of the Ising model and of random monotone systems with cost about the mixing time times log; for general colourings it needs bounding chains (Huber, Bhandari-Chakraborty)` |
| 1586 | `96ab28b1` | `Rule` | `Jerrum-Sinclair-Vigoda Permanent` | `a fully polynomial randomised approximation scheme for the permanent of non-negative matrices, hence for the number of perfect matchings of a bipartite graph (Jerrum-Sinclair-Vigoda 2004), by a Markov chain on perfect and near-perfect matchings with adaptive weights; the running time is a high-degree polynomial (about O~(n**7) after Bezakova-Stefankovic-Vazirani-Vigoda)` |
| 1587 | `118d5777` | `Rule` | `Counting Independent Sets Spin Systems` | `the hard-core model with fugacity lambda has uniqueness threshold lambda_c(Delta) = (Delta-1)**(Delta-1)/(Delta-2)**Delta and approximate counting is polynomial for lambda < lambda_c (Weitz 2006 FPTAS, Anari-Liu-Oveis Gharan spectral independence) and NP-hard to approximate beyond it (Sly 2010, Galanis-Stefankovic-Vigoda); for lambda = 1 the threshold is Delta = 5` |
| 1588 | `e8058678` | `Rule` | `Spectral Independence And Glauber Mixing` | `if the influence matrix has bounded largest eigenvalue eta then Glauber dynamics mixes in O(n**(1+O(eta))) steps (Anari-Liu-Oveis Gharan 2020); gives optimal O(n log n) mixing for the hard-core model up to the uniqueness threshold (Chen-Liu-Vigoda)` |
| 1589 | `d687fb2f` | `Rule` | `Karger Contraction Min Cut` | `contracting random edges until two super-vertices remain finds a fixed minimum cut with probability at least 2/(n(n-1)); observed 0.437 on two K4 joined by a bridge (bound 0.0357) and the number of minimum cuts is at most C(n,2) with equality for cycles (verified n = 4..8); O(n**2 log n) repetitions give high probability, Karger-Stein recursion O(n**2 log**3 n)` |
| 1590 | `0906e6a7` | `Rule` | `Random Sampling For Cuts` | `sampling each edge with probability p = Theta(log n/(epsilon**2 lambda)) preserves all cuts within 1 +- epsilon (Karger) where lambda is the min cut; Benczur-Karger importance sampling by edge strength gives O(n log n/epsilon**2) edges preserving all cuts` |
| 1591 | `87df6b2b` | `Rule` | `Monte Carlo Estimates With Error Control` | `estimate subgraph counts by wedge sampling (triangles via sampled wedges with relative error epsilon after O(1/epsilon**2 log(1/delta)) samples times the closure rate) or colour-coding with sampling probability k!/k**k per trial; Chernoff and Hoeffding bounds give the sample sizes and the empirical triangle count identity t = tr(A**3)/6 verified exactly` |
| 1592 | `2648d830` | `Rule` | `Random Walk Estimates Of Centrality` | `PageRank with damping alpha by power iteration needs about log(1/epsilon)/log(1/alpha) iterations to reach error epsilon; Monte Carlo PageRank with R walks per vertex has relative error O(sqrt(log n/R)); personalised PageRank by the push algorithm is local` |
| 1593 | `536cac67` | `Rule` | `Randomised Matching By Algebra` | `random evaluation of the Tutte matrix over a large prime field gives rank 2 nu (verified on all graphs n <= 7 modulo 1000003) with failure probability at most n/p by Schwartz-Zippel and yields RNC matching algorithms` |


#### P20.C07 Sketching, Sparsification, Streaming And Sublinear Methods  (leaves 1594..1607, 14 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1594 | `7c4b0cfe` | `Rule` | `Spectral Sparsification By Effective Resistances` | `sample q edges with probabilities proportional to w_e R_e and reweight by 1/(q p_e); q = O(n log n/epsilon**2) gives (1 +- epsilon) quadratic form preservation with high probability (Spielman-Srivastava 2008); measured on K_24: worst relative eigenvalue error 0.693, 0.323, 0.155 for q = 200, 800, 3200, a ratio 4.48 for a 16-fold increase in q, consistent with the 1/sqrt(q) law (about 9/sqrt(q))` |
| 1595 | `8044bd9c` | `Rule` | `Batson-Spielman-Srivastava Sparsifiers` | `deterministic barrier-function selection gives sparsifiers with O(n/epsilon**2) edges (twice as many as Ramanujan graphs would suggest) in O(m n**3/epsilon**2) time; practical use is the randomised effective-resistance version` |
| 1596 | `ff49188a` | `Rule` | `Effective Resistance Computation` | `exact all-edge resistances cost O(n**3) by the pseudoinverse (done here with exact Fractions); approximate resistances use Johnson-Lindenstrauss projection of B L**(+1/2) and a nearly-linear Laplacian solver, O~(m log(1/epsilon)) (Spielman-Teng 2004, Koutis-Miller-Peng, Kyng-Sachdeva); failure mode is ill-conditioned weights` |
| 1597 | `e0bd22cf` | `Rule` | `Cut Sparsifier Benczur-Karger` | `sampling edges with probability proportional to 1/strength preserves all cut values within 1 +- epsilon with O(n log n/epsilon**2) edges and runs in near-linear time; for unweighted dense graphs random sampling at a uniform rate suffices when the minimum cut is large` |
| 1598 | `b756f0d6` | `Rule` | `Graph Sketches AGM` | `a vertex is represented by the L0-sketch (linear sketch of the signed incidence vector); sums of sketches over a vertex set give a sketch of the cut, so Boruvka merging uses fresh independent sketches per round: O(n log**3 n) bits recover a spanning forest in a dynamic stream (Ahn-Guha-McGregor 2012); the XOR variant implemented here recovered the exact components in 57 of 60 random graphs with floor(log2 n) + 3 rounds` |
| 1599 | `d65d06eb` | `Rule` | `Sketch Failure Modes` | `L0 samplers fail with probability delta using O(log**2 n log(1/delta)) bits per sketch; rounds must use independent randomness because components are chosen adaptively; the number of Boruvka rounds is at most ceil(log2 n) (verified for exact Boruvka on 200 random graphs)` |
| 1600 | `dea031ff` | `Rule` | `Streaming Matching And Spanners` | `the greedy semi-streaming algorithm keeps a maximal matching, a 1/2-approximation using O(n) space; (2k-1)-spanners with O(k n**(1+1/k)) edges by the Baswana-Sen or greedy algorithm preserve all distances within stretch 2k-1; the girth conjecture says this size is optimal` |
| 1601 | `db5240a5` | `Rule` | `Approximate Distance Oracles` | `Thorup-Zwick oracles of stretch 2k-1 use O(k n**(1+1/k)) space and answer queries in O(k) time; for exact distances in road-like graphs contraction hierarchies and hub labelling give microsecond queries after near-linear preprocessing` |
| 1602 | `7660a7a2` | `Rule` | `Property Testing Dense Graphs` | `bipartiteness and triangle-freeness are testable with queries independent of n using the regularity lemma, but triangle-freeness needs tower-type dependence on epsilon in general (Alon, Fox); on sparse graphs bounded-degree testing of expansion needs n**(1/2) queries` |
| 1603 | `3d138b32` | `Rule` | `Sampling Based Diameter And Centrality` | `betweenness centrality exactly by Brandes in O(nm) and approximately with Riondato-Kornaropoulos sampling in O(r m) with r = O((log VD + log(1/delta))/epsilon**2) shortest paths (VD the vertex diameter); diameter lower bound by double-sweep BFS is exact on trees and usually tight on real networks` |
| 1604 | `b2894319` | `Rule` | `Neighbourhood Function Estimation` | `approximate the ball sizes N(v,r) with HyperLogLog or Flajolet-Martin counters in O(m D) time and O(n log log n) bits (ANF, HyperBall); relative standard error about 1.04/sqrt(registers)` |
| 1605 | `810b055c` | `Rule` | `Triangle And Clique Counting By Sampling` | `doulion (keep each edge with probability p, scale by p**-3) is unbiased with variance O(t p**-3) triangles; colour-coding estimates k-cliques; exact counting is O(m alpha) by degeneracy ordering (each triangle found once, verified all graphs n <= 8)` |
| 1606 | `ff2792ac` | `Rule` | `Core Decomposition And Peeling` | `k-cores are computed in O(m) by Batagelj-Zaversnik bucket peeling; the degeneracy d bounds the chromatic number by d+1 (verified) and the maximum clique by d+1; core numbers are a cheap proxy for centrality and for pruning clique searches` |
| 1607 | `92c80c29` | `Rule` | `Low-Rank And Randomised Linear Algebra For Graph Matrices` | `randomised SVD or Nystrom approximations of the adjacency matrix cost O(m r) and give eigenvalue error roughly sigma_(r+1) plus oversampling terms; combined with Chebyshev filters they implement approximate spectral clustering without full eigendecomposition (see the graph-signal catalogue for filter polynomials)` |


#### P20.C08 Integer Programming, SAT And Symmetry Methods For Graph Problems  (leaves 1608..1614, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1608 | `59476934` | `Rule` | `ILP Formulations Of Colouring` | `assignment variables x_vc with edge constraints x_uc + x_vc <= 1 are weak (LP bound 2 on any graph); the set-partition formulation with independent-set columns has LP value chi_f(G) and is solved by branch and price with maximum weight independent set pricing (Mehrotra-Trick), the state of the art for exact colouring of mid-size graphs` |
| 1609 | `f997cf10` | `Rule` | `Clique Cut Strengthening` | `adding clique inequalities x(K) <= 1 for maximal cliques K raises the stable set LP to the clique-constrained polytope which equals the stable set polytope exactly for perfect graphs (Fulkerson-Chvatal); odd-cycle inequalities give the t-perfect graphs` |
| 1610 | `70a307e0` | `Rule` | `Branch And Cut For Max-Cut And TSP` | `cut polytope inequalities (triangle, odd-cycle, clique-web) and subtour elimination constraints separated by min cut computations (Gomory-Hu trees, Stoer-Wagner verified above) are the engine of Concorde and BiqMac; separation of subtour constraints costs one min cut` |
| 1611 | `ddaabad9` | `Rule` | `SAT Encodings Of Colouring And Hamiltonicity` | `the direct encoding uses n k variables and n + k m clauses; symmetry between colours is broken by fixing an omega-clique to colours 1..omega and by forcing colour c at a vertex only if c-1 occurs earlier; CDCL solvers decide colourability of graphs with a few hundred vertices, random instances near the colourability threshold are the hardest` |
| 1612 | `edcef69c` | `Rule` | `Symmetry Breaking With Automorphism Groups` | `compute generators of Aut(G) (nauty, Saucy; order verified for hypercubes, Kneser, Johnson and Paley graphs) and add lex-leader constraints; orbit-stabiliser pruning reduces search by factors up to \|Aut\|; failure mode is a huge group with no useful lex-leader encoding` |
| 1613 | `df636f6a` | `Rule` | `Isomorph Rejection In Exhaustive Generation` | `orderly generation (Read, Faradzev) and canonical augmentation (McKay) enumerate graphs up to isomorphism without storing them; counts reproduced here by vertex extension plus canonical forms: 1, 2, 4, 11, 34, 156, 1044, 12346, 274668 for n = 1..9 (matching A000088)` |
| 1614 | `5ffa0017` | `Rule` | `Cayley And Vertex-Transitive Compression` | `a vertex-transitive graph has chi_f = n/alpha, theta(G) theta(complement) = n and independent set bounds from character sums; computing with the quotient by Aut reduces n variables to the number of orbits (Petersen: automorphism group of order 120 acting transitively)` |


#### P20.C09 Isomorphism And Canonical Forms In Practice  (leaves 1615..1620, 6 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1615 | `43dc7d82` | `Rule` | `Colour Refinement Pre-Filter` | `1-WL is a polynomial test that separates almost all graphs; a failure to separate (regular graphs of equal degree) requires individualisation-refinement; C6 versus 2 C3 are 1-WL-equivalent (verified) as are all pairs of regular graphs with equal n and degree` |
| 1616 | `6972db0b` | `Rule` | `Higher-Dimensional WL Diagnostics` | `the Shrikhande and rook 4 x 4 graphs (both srg(16,6,2,2)) have identical 2-WL colour histograms (verified) but different clique numbers 3 versus 4, so they are separated by 3-WL; Cai-Furer-Immerman graphs need WL dimension Omega(n)` |
| 1617 | `bc66a980` | `Rule` | `Canonical Form By Individualisation-Refinement` | `choose a non-singleton cell by a target rule, individualise each vertex in it, refine to equitable partitions and prune by automorphisms; the search tree size is bounded by \|Aut\| times the number of discrete leaves; implemented for the exhaustive generation here with degree and neighbour-degree refinement` |
| 1618 | `6b277560` | `Rule` | `Isomorphism Heuristics Failure Modes` | `strongly regular graphs, CFI constructions and Cayley graphs defeat refinement and force deep backtracking; for these use Babai's group-theoretic methods or SAT with symmetry; trees and planar graphs have linear time exact tests` |
| 1619 | `f939dd84` | `Rule` | `Spectral Fingerprints And Cospectral Pairs` | `equal adjacency spectrum is necessary for isomorphism; non-isomorphic cospectral mates exist for 2, 10, 110, 1722 graphs on 5, 6, 7, 8 vertices (computed), so a spectrum is a filter and not an identifier; combining adjacency, Laplacian and signless Laplacian spectra still leaves mates` |
| 1620 | `528153b1` | `Rule` | `Hashing And Invariants` | `degree sequence, triangle count (tr A**3/6, verified), characteristic polynomial, Tutte polynomial and homomorphism counts hom(F,G) for small F form a hierarchy of invariants; hom counts for all graphs F on at most 4 vertices separate all 34 graphs on 5 vertices (verified)` |


#### P20.C10 Planarity, Treewidth And Minor Heuristics In Practice  (leaves 1621..1627, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1621 | `579218a4` | `Rule` | `Planarity Test Plus Kuratowski Certificate` | `Boyer-Myrvold returns an embedding or a Kuratowski subdivision in O(n); a returned K5 or K_{3,3} subdivision is a certificate verifiable in linear time, and the DMP implementation here agrees with the minor test for all graphs n <= 7` |
| 1622 | `6b513596` | `Rule` | `Heuristic Treewidth Upper Bounds` | `min-degree, min-fill and minimum separator orderings give elimination widths at least the treewidth (verified), measured optimal on all but 1 of 1044 graphs (n = 7) and all but 90 of 12346 graphs (n = 8) for min-degree; combine with lower bounds (contraction degeneracy, minor-min-width) to bracket tw` |
| 1623 | `7a12d0d5` | `Rule` | `Treewidth Lower Bounds` | `tw >= max over minors of the minimum degree (contraction degeneracy), tw >= delta, tw >= clique number - 1 and bramble orders (Seymour-Thomas); the exact subset DP of Bodlaender et al. is feasible to about 25 vertices and gave tw(Q4) = 6, tw(Petersen) = 4 here` |
| 1624 | `36cb8759` | `Rule` | `Positive Instance Driven Treewidth` | `PID algorithms (Tamaki 2017) and dynamic programming over minimal separators decide treewidth at the PACE challenge scale (thousands of vertices on sparse instances); failure mode is dense graphs where potential maximal cliques are numerous` |
| 1625 | `13e7a7d0` | `Rule` | `Minor Testing In Practice` | `contraction-deletion search with memoisation proved K5 and K_{3,3} minor tests exact for n <= 8 here; Robertson-Seymour algorithms are impractical (astronomical constants), so use planarity, treewidth bounds and forbidden minors of the specific family` |
| 1626 | `96b4ff22` | `Rule` | `Graph Coarsening And Multilevel Methods` | `heavy-edge matching coarsening with spectral guarantees (Loukas) preserves the first k eigenvalues within epsilon by restricted spectral approximation; failure mode is graphs without clustering structure` |
| 1627 | `48dfc787` | `Rule` | `Sparsification By Planar Or Treewidth Embedding` | `minor-free graph families allow separator-based divide and conquer (planar separator sqrt(8n), verified statement) and Baker-type shifting for PTAS; low-treewidth surrogates are obtained by deleting vertex sets of bounded size` |


#### P20.C11 Certification, Error Control And Validation  (leaves 1628..1637, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1628 | `5fb1f76e` | `Rule` | `Certificates For Colourings And Covers` | `a colouring, vertex cover, clique, independent set and matching are verified in O(n+m); lower bounds are certified by a clique, Hoffman or theta dual matrix, Hall violator or LP dual; always return the pair (solution, bound) with the gap` |
| 1629 | `99be8604` | `Rule` | `Matching Certificates Tutte-Berge` | `a maximum matching M is certified by a set S with n + \|S\| - o(G-S) = 2\|M\| (Tutte-Berge formula verified on all graphs n <= 7), found by Edmonds' blossom algorithm; bipartite graphs use a Konig vertex cover of size \|M\| (verified n <= 8) or a Hall violator when no perfect matching exists` |
| 1630 | `0a02260e` | `Rule` | `Flow And Cut Certificates` | `a max-flow value is certified by a minimum cut of equal capacity (checked against brute force on 300 networks) and a min-cost flow by feasible node potentials (reduced costs non-negative); Gomory-Hu trees certify all pairwise cuts with n-1 flows (verified)` |
| 1631 | `0653bde6` | `Rule` | `Planarity And Non-Planarity Certificates` | `planar graphs are certified by an embedding with Euler characteristic n - m + f = 2 or by a Schnyder wood; non-planar graphs by a Kuratowski subgraph; for 3-connected planar graphs Tutte spring embeddings give straight-line certificates` |
| 1632 | `ac5e3805` | `Rule` | `Colouring Optimality Certificates` | `chi >= k is certified by a (k)-clique, by a Mycielski-type k-critical subgraph, by the Hoffman bound (computed 2.5 for Petersen), by Lovasz theta, or by a resolution proof from the SAT solver; chi <= k by a colouring; the Groetzsch graph has chi = 4 certified by exhaustive search and no triangle (omega = 2) so clique bounds alone are insufficient` |
| 1633 | `e403ea13` | `Rule` | `Spectral Bound Certification` | `eigenvalues from Jacobi or Lanczos carry rounding error of order eps_mach * norm; certify with interval arithmetic or exact characteristic polynomials (computed with exact integers for all graphs n <= 8 to count cospectral mates) and verify trace identities sum lambda**k = closed walks (verified k = 1, 2, 3)` |
| 1634 | `b6c65513` | `Rule` | `Two-Method Agreement Test` | `confirm any graph computation with an independent method: chromatic polynomial by frontier DP versus subgraph expansion versus brute-force colour counts (all three agreed for all graphs n <= 6), planarity by DMP versus K5/K_{3,3} minor search (agreed n <= 7), spanning trees by determinant versus Kirchhoff eigenvalues (agreed n <= 7)` |
| 1635 | `2b0f1f67` | `Rule` | `Randomised Algorithm Error Control` | `amplify one-sided error by independent repetition (colour-coding, Karger, Tutte-matrix rank with failure probability n/p), use Hoeffding or Chernoff bounds for estimators and Markov chain diagnostics (total variation decay measured above: 0.328 to 0.0006 over 50 steps on 1020 states); report confidence 1 - delta and the repetition count` |
| 1636 | `008261b0` | `Rule` | `Numerical Stability Notes For Graph Spectra` | `use symmetric Jacobi or Lanczos with reorthogonalisation for adjacency and Laplacian spectra; deflate the all-ones eigenvector for connected graphs, work with the normalised Laplacian when degrees vary strongly, and prefer the pseudoinverse (L + J/n)**(-1) for resistances (used here with exact Fractions to confirm Foster's sum n-1)` |
| 1637 | `0256f5a1` | `Rule` | `Verification Of Combinatorial Counts` | `confirm enumeration formulas by two routes: Burnside/Polya cycle-type sums versus orderly generation (1, 2, 4, 11, 34, 156, 1044, 12346 agreed), Euler transform of connected counts versus all counts (agreed n <= 8), and matrix-tree counts versus recurrences (agreed for wheels, ladders, prisms and hypercubes)` |


#### P20.C12 Approximation Of Graph Parameters By Simpler Objects And Pointers To Sibling Catalogues  (leaves 1638..1644, 7 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1638 | `a8ab8dc7` | `Rule` | `Graph Signal And Spectral Filtering Pointer` | `spectral clustering, polynomial and rational graph filters, Chebyshev approximation, Lanczos and graph wavelets for large graphs are catalogued in the graph-signal transforms catalogue; use them when the task is to compute f(L) x without eigendecomposition` |
| 1639 | `eb16a13b` | `Rule` | `Discrete Optimisation Pointer` | `min-cost flow, matching polytopes, matroid intersection, TSP bounds, knapsack-like conflict graph problems and cutting-plane details are in the discrete optimisation catalogue (M15); this part keeps only graph-structural fallbacks` |
| 1640 | `75334585` | `Rule` | `Combinatorics Pointer` | `Ramsey numbers and bounds, extremal set theory, designs and Latin squares referenced above (Fano plane, projective planes, Steiner systems) are in the combinatorics catalogue (M03); here only graph-specific small cases are verified` |
| 1641 | `827e37b2` | `Rule` | `Discrete Vector Calculus And Hodge Pointer` | `graph gradient, divergence, Hodge Laplacians, cut and cycle spaces, Helmholtz decomposition and effective resistance networks are treated in the discrete vector calculus catalogue; the matrix-tree and Kirchhoff facts above are the graph-theoretic counterpart` |
| 1642 | `bd75d863` | `Rule` | `Replace A Hard Graph Function By An Easy One` | `replace chromatic number by the fractional chromatic number (LP), clique number by the Lovasz theta function or Hoffman bound (SDP and spectrum), independence number by the Caro-Wei sum, minimum bisection width by the spectral bound n*lambda_2/4, treewidth by min-fill width, and the permanent of a non-negative matrix by the matrix-scaling approximation within a factor e**n (Linial-Samorodnitsky-Wigderson); each replacement is a one-sided bound whose gap is reported` |
| 1643 | `523523b4` | `Rule` | `Sandwich Principle For Graph Invariants` | `for every hard invariant keep a certified lower and upper bound from easy invariants, for example omega <= theta(complement) <= chi, alpha <= theta <= chi-bar, nu <= tau <= 2 nu, lambda_2/2 <= h <= sqrt(2 Delta lambda_2), tw >= contraction degeneracy and tw <= min-fill width; the examples above show where each sandwich is tight` |
| 1644 | `e01a68a7` | `Rule` | `Empirical Calibration Table` | `on all graphs with at most 8 vertices DSATUR is suboptimal for 19 of 12346 graphs, min-degree treewidth is suboptimal for 90, min-fill for 32, largest-first greedy colouring for 374, maximal matching vertex cover has worst ratio exactly 2.000, Christofides averaged well below 1.5 (worst 1.177 on 60 instances), and Goemans-Williamson rounding averaged at least 0.913 of the SDP value on 12 random graphs` |


#### P20.C13 High-Performance Graph Kernels And Numerical Eigen-Methods  (leaves 1645..1665, 21 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1645 | `56e4c3cd` | `Rule` | `Direction-Optimising BFS` | `top-down frontier expansion switches to bottom-up (each unvisited vertex scans for any frontier neighbour and stops at the first hit) when the frontier edge count m_f exceeds m_u/alpha and returns when the frontier size drops below n/beta, with the standard constants alpha = 14 and beta = 24 (Beamer-Asanovic-Patterson 2012); it examines up to an order of magnitude fewer edges on low-diameter graphs and gains nothing on high-diameter meshes` |
| 1646 | `9e103498` | `Rule` | `BFS As Sparse Matrix-Vector Product` | `with the Boolean (or, and) semiring one BFS level is y = A**T x masked by the unvisited set; GraphBLAS implementations choose push or pull per level by density, giving O(n + m) total work and bit-parallel O(n m/w) multi-source BFS for reachability and closeness` |
| 1647 | `89a4d104` | `Rule` | `Delta-Stepping Shortest Paths` | `buckets of width Delta relax light edges (weight at most Delta) repeatedly inside the current bucket and heavy edges once per bucket; for random edge weights Delta of order 1/(average degree) gives linear expected work and parallelism per bucket (Meyer-Sanders 2003); Delta tiny degenerates to Dijkstra and Delta large to Bellman-Ford` |
| 1648 | `383bf14c` | `Rule` | `Contraction Hierarchies And Hub Labelling` | `preprocessing orders vertices by importance and adds shortcuts so queries explore only upward edges; road networks with 10**7 vertices answer exact queries in about 100 microseconds and hub labels in under a microsecond at the price of memory proportional to the label size (Abraham-Delling-Goldberg-Werneck)` |
| 1649 | `85fc40fe` | `Rule` | `Landmark Distance Bounds ALT` | `precompute BFS or Dijkstra from k landmarks; then d(u,v) <= min_l (d(u,l) + d(l,v)) and d(u,v) >= max_l \|d(u,l) - d(v,l)\| give certified upper and lower bounds; exact when some landmark lies on a shortest u-v path, so choose landmarks by farthest-first sampling` |
| 1650 | `2f3d40c1` | `Rule` | `Reverse Cuthill-McKee And Fill-Reducing Orderings` | `breadth-first numbering from a pseudo-peripheral vertex reduces bandwidth of sparse matrices; approximate minimum degree (Amestoy-Davis-Duff) and nested dissection minimise fill in sparse Cholesky, giving O(n log n) fill and O(n**(3/2)) flops for planar graphs via separators of size O(sqrt n) (George 1973, Lipton-Rose-Tarjan 1979)` |
| 1651 | `f170740e` | `Rule` | `Sparse Triangle Counting Kernels` | `the forward algorithm over a degeneracy or degree ordering with merge or hash intersection runs in O(m**(3/2)) (Schank-Wagner, Latapy) and O(m d) with degeneracy d; bit-vector rows cost O(n**2/64 + m n/64); every triangle is found exactly once (verified on all graphs n <= 8)` |
| 1652 | `af81cd9d` | `Rule` | `Connected Components Union-Find` | `path halving and union by size give O(m alpha(n)) and are the fastest sequential kernel; parallel label propagation takes O(D) rounds and Shiloach-Vishkin hooking O(log n) rounds; sampling-based variants first link a few neighbours per vertex to find the giant component and skip its edges` |
| 1653 | `f9e9bc67` | `Rule` | `Strongly Connected Components Parallel` | `forward-backward trimming (FW-BW with trimming of degree-0 vertices) is effective on real digraphs with one giant component but worst-case linear depth; sequential Tarjan is O(n+m) and the reference for correctness (verified on 300 random digraphs)` |
| 1654 | `310045da` | `Rule` | `External Memory And Compressed Graphs` | `BFS in O(n + sort(m)) I/Os (Munagala-Ranade) and connected components in O(sort(m)); WebGraph compression with gap coding, reference copy and intervals reaches about 2 bits per link on web crawls (Boldi-Vigna) while supporting neighbour iteration` |
| 1655 | `5d11d7ee` | `Rule` | `Power Iteration For The Perron Vector` | `converges with ratio max(\|lambda_2\|, \|lambda_n\|)/lambda_1 per step; measured on the Petersen graph: 55 iterations to 1e-10 for the plain iteration (ratio 2/3) and 31 with the shift A + I (ratio (1+1)/(3+1) = 1/2); the shift is mandatory for bipartite graphs where plain iteration oscillates between two vectors forever (verified on Q3: iterates alternate between (0, 1/2, 1/2, 0, 1/2, 0, 0, 1/2) and its complement pattern)` |
| 1656 | `de83c8a9` | `Rule` | `Lanczos Versus Power Iteration` | `Lanczos with full reorthogonalisation finds extreme eigenvalues in O(sqrt(lambda_1/gap) log(1/epsilon)) steps; it is exact in k steps when the start vector meets only k distinct eigenspaces, verified on the Petersen graph (3 distinct eigenvalues, Ritz values 0.7778, 1.9688, 3.0000 after 1, 2, 3 steps); on C40 (gap 0.0246) the largest Ritz error falls 8.4e-2, 3.7e-2, 1.7e-2, 8.0e-3 over 5, 10, 15, 20 steps while plain power iteration needs about 1858 steps for 1e-10` |
| 1657 | `a0050d8d` | `Rule` | `Lanczos Failure Modes` | `loss of orthogonality produces spurious copies of converged Ritz values (ghosts) unless full or selective reorthogonalisation is used; restarts (thick-restart, implicit restart ARPACK) bound memory; clustered eigenvalues, as in highly symmetric graphs, converge together and the multiplicity is invisible to single-vector Lanczos (use block Lanczos)` |
| 1658 | `ede0962a` | `Rule` | `LOBPCG And Preconditioned Eigensolvers` | `locally optimal block preconditioned conjugate gradients compute the smallest Laplacian eigenpairs for spectral clustering with an algebraic multigrid preconditioner, cost O(k m) per iteration and convergence independent of the graph size for well-preconditioned problems; failure mode is rank deficiency of the block, fixed by orthogonalising the search directions` |
| 1659 | `4cad5991` | `Rule` | `Laplacian System Solvers` | `conjugate gradients on L x = b needs O(sqrt(kappa) log(1/epsilon)) iterations; nearly-linear time solvers use low-stretch spanning tree preconditioners and sparsification (Spielman-Teng O(m log**c n), Koutis-Miller-Peng O(m log n log log n), Cohen et al. O(m sqrt(log n) poly(log log n)) and Kyng-Sachdeva practical approximate Cholesky O(m log**3 n))` |
| 1660 | `f492121c` | `Rule` | `Condition Number Of Graph Laplacians` | `kappa(L) = mu_n/mu_2 and is at most n/mu_2; path P_n has mu_2 ~ pi**2/n**2 so CG needs O(n) iterations while expanders have kappa = O(1); the commute-time and resistance computations in this catalogue used exact Fractions to avoid ill-conditioning` |
| 1661 | `cb9648d5` | `Rule` | `Personalised PageRank Push` | `Andersen-Chung-Lang forward push keeps a residual vector r and estimate p, pushing any vertex with r_v >= epsilon d_v; the work is O(1/(epsilon alpha)) independent of n and the output satisfies p <= pi <= p + epsilon d; failure mode is a seed whose cluster has conductance above sqrt(epsilon) scale` |
| 1662 | `e308f0ba` | `Rule` | `Chebyshev And Polynomial Filters For Graph Spectral Quantities` | `f(L) x is approximated by a degree-K Chebyshev expansion costing K matrix-vector products with error decaying geometrically for analytic f and algebraically for jumps (see the graph-signal catalogue for coefficient and error laws); use it to avoid O(n**3) eigendecompositions on graphs with more than a few thousand vertices` |
| 1663 | `c228adac` | `Rule` | `Randomised Trace And Spectral Density Estimators` | `Hutchinson probing with Rademacher vectors estimates tr f(A) = sum f(lambda_i) with variance 2 (\|f(A)\|_F**2 - sum diag**2)/m after m probes, combined with Lanczos quadrature to get Estrada indices, spectral densities and triangle counts tr(A**3)/6 without diagonalisation; number of triangles identity verified exactly` |
| 1664 | `91badb5e` | `Rule` | `Eigenvalue Perturbation Bounds For Noisy Graphs` | `Weyl and Davis-Kahan bound eigenvalue shifts by the spectral norm of the perturbation and eigenvector rotation by norm/gap; for G(n,p) perturbations the spectral norm is about 2 sqrt(n p (1-p)) (Furedi-Komlos), which is why spectral partitioning works above the Kesten-Stigum threshold (a-b)**2 > 2(a+b)` |
| 1665 | `f4e9ce58` | `Rule` | `Floating Point And Exact Arithmetic Choice` | `spanning-tree counts, chromatic polynomial values and effective resistances should be computed exactly (Fractions or integer Bareiss) because they reach 10**19 and beyond (tau(Q5) = 20776019874734407680); eigenvalue questions about multiplicities need exact characteristic polynomials or tolerance-aware clustering, as used here to count cospectral mates` |


#### P20.C14 Colouring, Matching And Path Constructions With Constructive Guarantees  (leaves 1666..1675, 10 leaves)

| ord | key | kind | expression | result / statement |
|---:|:---|:---|:---|:---|
| | | | **Rules** | |
| 1666 | `b9d034ab` | `Rule` | `Planar Graph Colouring Algorithms` | `5-colouring in linear time by degeneracy ordering and Kempe chain recolouring (Chiba-Nishizeki-Saito 1981), 4-colouring in O(n**2) time following the Robertson-Sanders-Seymour-Thomas proof, and 3-colouring of triangle-free planar graphs in linear time (Dvorak-Kawarabayashi-Thomas 2009) with the Groetzsch guarantee` |
| 1667 | `245b47bb` | `Rule` | `Misra-Gries Edge Colouring` | `a constructive proof of Vizing's theorem that colours any simple graph with Delta + 1 colours in O(nm) time by maximal fans and cd-path inversions; Delta + 1 is sufficient and exactly Delta is needed for class one graphs (counts of connected class-two graphs for n = 2..7: 0, 1, 0, 4, 3, 32); deciding class one is NP-complete (Holyer, even for cubic graphs)` |
| 1668 | `7d9ace6e` | `Rule` | `Bipartite Edge Colouring` | `a bipartite graph is coloured with exactly Delta colours in O(m log Delta) (Cole-Ost-Schirra) by repeated Euler partitions for powers of 2 and matching removal otherwise, matching Konig's theorem (verified chi' = Delta on all bipartite graphs n <= 8)` |
| 1669 | `4cf4d14e` | `Rule` | `Hamiltonian Cycle Heuristics` | `Posa rotation-extension finds a Hamilton cycle in G(n,p) above the (ln n + ln ln n)/n threshold in O(n**(3+o(1))) expected time (Bollobas-Fenner-Frieze) and backtracking with degree-2 forcing and connectivity pruning is the standard exact fallback; failure mode is non-Hamiltonian instances with symmetric structure such as the Petersen graph (no Hamilton cycle, hypohamiltonian, verified)` |
| 1670 | `5c339fad` | `Rule` | `Greedy Maximal Matching Guarantee` | `any maximal matching has size at least nu/2 and its endpoints form a vertex cover of size at most 2 tau (verified on all graphs n <= 7); augmenting-path improvement to size (1 - 1/(k+1)) nu needs only paths of length at most 2k+1, so truncating Hopcroft-Karp phases after k rounds gives a (1 - 1/(k+1))-approximation in O(k m) time` |
| 1671 | `fdc0c6b6` | `Rule` | `Edge Contraction And Spanning Tree Counting` | `spanning tree counts as determinants of the reduced Laplacian cost O(n**3) exactly with fractions or fraction-free elimination (verified against closed forms for wheels, ladders, prisms, hypercubes up to tau(Q5) = 20776019874734407680) and nearly-linear time numerically via Laplacian solvers; planar graphs also use Temperley-Fisher dual formulas` |
| 1672 | `49648295` | `Rule` | `Euler Tour Based Algorithms` | `Hierholzer builds Eulerian circuits in O(m) (verified on every even-degree connected graph n <= 7) and Chinese postman reduces to a minimum weight perfect matching on odd vertices in O(n**3); the T-join view gives a certificate by dual potentials` |
| 1673 | `57ada904` | `Rule` | `Maximum Weight Matching Dual Certificates` | `Edmonds' blossom algorithm maintains vertex duals and odd-set duals and returns an optimal matching with a feasible dual of equal value; checking complementary slackness is linear, so a returned matching is certified without trusting the code` |
| 1674 | `b75dc920` | `Rule` | `Packing And Covering Approximations` | `Steiner forest and survivable network design are handled by LP rounding (Jain's iterative rounding, ratio 2) and primal-dual methods (Goemans-Williamson, ratio 2); the greedy algorithm solves matroid problems exactly, including minimum spanning trees (Kruskal and Prim totals agreed on 300 random graphs)` |
| 1675 | `341b322b` | `Rule` | `Planted Structure Recovery Thresholds` | `recovering a planted clique of size k in G(n,1/2) is spectral-easy for k >= c sqrt n (Alon-Krivelevich-Sudakov), conjectured hard in between log n and sqrt n; planted bisection and block models are recovered above the thresholds (a-b)**2 > 2(a+b) (weak) and sqrt a - sqrt b >= sqrt 2 (exact), so heuristics fail provably below them` |


# 17. REGENERATION
Rebuild `.vgraph` from `graph-theory.md` whenever the embedded SHA-256 (§16.3) changes.
