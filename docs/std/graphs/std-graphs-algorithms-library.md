# STANDARD EXHAUSTIVE GRAPH ALGORITHMS & GENERATORS ($std::graph::algo & gen)

- **NOTE**: Member #3 of the **`std-graph-tree`** (`$std::graph` / `$std::tree`) Standard Library Package ([`std-graph-tree-library.md`](std-graph-tree-library.md), `$default` scope).
- **NOTE**: Delivers complete Vetra parity across **NetworkX**, **igraph**, **graph-tool / NetworKit**, and Boost Graph: **Traversals**, **Shortest Paths & Routing** (`Dijkstra`, `A*`, `0-1 BFS`, `Dial`, `Bellman-Ford`, `SPFA`, `Floyd-Warshall`, `Johnson`, `Yen/Eppstein K-Shortest`, `Contraction Hierarchies`, `ALT`), **MST / Directed Arborescence / DAGs / Cycles** (`Kruskal`, `Prim`, `Boruvka`, `Chu-Liu/Edmonds`, `Kahn`, `Johnson Simple Cycles`, `Cycle Basis`, `Transitive Closure/Reduction`), **Connectivity & Decompositions** (`Tarjan/Kosaraju SCC`, `Articulation`, `Bridges`, `Block-Cut Tree`, `SPQR Tree`, `K-Core`, `K-Truss`, `Stoer-Wagner`, `Karger-Stein`, `Gomory-Hu Cut Tree`, `Lengauer-Tarjan Dominators`, `Chordal MCS / Treewidth`), **Network Flows & Matchings** (`Edmonds-Karp`, `Dinic`, `HLPP Push-Relabel`, `Boykov-Kolmogorov`, `MCMF SSP`, `Network Simplex`, `Hopcroft-Karp`, **Edmonds' Blossom**, `Hungarian`, `Jonker-Volgenant`, `Gale-Shapley`), **Centrality & Metrics** (`PageRank`, `Personalized PageRank`, `HITS`, `Brandes Betweenness`, `Eigenvector`, `Katz`, `Closeness`, `Harmonic`, `Wiener Index`), **Community Detection, Coloring, Planarity, Isomorphism, Cliques, TSP & Link Prediction** (`Louvain`, `Leiden`, `Girvan-Newman`, `LPA`, `Infomap`, `MCL`, `DSATUR`, `Boyer-Myrvold Planarity`, `VF2`, `Bliss`, `Weisfeiler-Lehman Hash`, `GED`, `Bron-Kerbosch`, `Held-Karp`, `Christofides`, `Hierholzer`, `Chinese Postman`), and **Synthetic Graph & Tree Generators** (`$std::graph::gen`).
- **NOTE**: Sparse matrix linear-algebra graph kernels (`SparseCSGraph`) live in [`$std::linalg::csgraph`](../math/std-linalg-vectors-matrices-library.md); dynamic/spatial/persistent trees live in [`std-trees-containers-library.md`](std-trees-containers-library.md); and graph exceptions `E8101..E8116` live in [`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Traditional dunder syntax is strictly forbidden in runtime scopes.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. SUB-NAMESPACE LAYOUT & ASYMPTOTIC COMPLEXITY OVERVIEW

| Sub-Namespace | Domain | Signature Algorithms | Asymptotic Complexity |
| :--- | :--- | :--- | :--- |
| **`$std::graph::algo::traversal`** | Traversals & Search | `bfs`, `dfs`, `bidirectional_bfs`, `iddfs`, `beam_search`, `lex_bfs` | $O(V + E)$ |
| **`$std::graph::algo::paths`** | SSSP, APSP & Speedup Routing | `dijkstra_*`, `a_star`, `zero_one_bfs`, `dial`, `bellman_ford`, `floyd_warshall`, `johnson_apsp`, `yen_k_shortest`, `contraction_hierarchies` | $O(E + V \log V)$ to $O(V E \log V)$ |
| **`$std::graph::algo::mst`** | Spanning Trees, DAG & Cycles | `kruskal_mst`, `prim_mst`, `boruvka_mst`, `edmonds_chu_liu_directed_mst`, `kahn_topo`, `johnson_simple_cycles`, `transitive_reduction` | $O(E \log V)$ / $O((V+E)(c+1))$ |
| **`$std::graph::algo::connectivity`** | Components, Cuts & Trees | `tarjan_scc`, `articulation_points`, `bridges`, `block_cut_tree`, `spqr_tree`, `k_core`, `k_truss`, `stoer_wagner`, `gomory_hu_tree`, `lengauer_tarjan` | $O(V + E)$ / $O(VE + V^2 \log V)$ |
| **`$std::graph::algo::flow`** | Flows, Circulations & Matchings | `edmonds_karp`, `dinic_max_flow`, `push_relabel_hlpp`, `min_cost_max_flow_ssp`, `network_simplex`, `hopcroft_karp`, `edmonds_blossom`, `hungarian`, `gale_shapley` | $O(E \sqrt{V})$, $O(V^2 E)$, $O(V^3)$ |
| **`$std::graph::algo::centrality`** | Centrality & Graph Invariants | `pagerank`, `personalized_pagerank`, `hits`, `brandes_betweenness`, `closeness`, `harmonic`, `eigenvector`, `katz`, `triangles`, `diameter`, `wiener_index` | $O(k(V+E))$ / $O(VE)$ |
| **`$std::graph::algo::community`** | Modularity & Clustering | `louvain`, `leiden`, `girvan_newman`, `label_propagation`, `greedy_modularity`, `infomap`, `markov_clustering_mcl` | $O(E)$–$O(V^2 E)$ |
| **`$std::graph::algo::np`** | Planarity, Isomorphism, Coloring, TSP | `boyer_myrvold_planarity`, `vf2_isomorphism`, `bliss_canonical`, `wl_graph_hash`, `bron_kerbosch`, `dsatur_coloring`, `held_karp_tsp`, `christofides_tsp`, `hierholzer` | $O(V)$ planarity to exponential exact |
| **`$std::graph::gen`** | Synthetic & Classic Generators | `erdos_renyi_gnp`, `barabasi_albert`, `watts_strogatz`, `stochastic_block_model`, `petersen_graph`, `random_labeled_tree` (Prufer) | $O(V + E)$ |

---

# 2. RESULT STRUCTS & ALGORITHM RETURN TYPES

```vetra
$enum: DfsEdgeKind : u8 { TreeEdge = 0, BackEdge = 1, ForwardEdge = 2, CrossEdge = 3 }
$enum: ColoringStrategy : u8 { Dsatur = 0, LargestFirst = 1, SmallestLast = 2, IndependentSet = 3, ConnectedSequential = 4 }

$struct: TraversalOrderResult[V] {
    $list[V] visited_order;
    $dict[V, Option[V]] parent;
    $dict[V, u32] depth;
    $list[(V, V, DfsEdgeKind)] classified_edges;
}

$struct: ShortestPathResult[V] {
    bool reachable;
    f64 total_distance;
    $list[V] path;
}

$struct: MstResult[V, E] {
    f64 total_weight;
    $list[(V, V, E)] edges;
    bool spans_all_vertices;
}

$struct: FlowResult[V] {
    f64 max_flow_value;
    Option[f64] total_min_cost;
    $dict[(V, V), f64] edge_flows;
    ($set[V], $set[V]) min_cut_partition;
}

$struct: PlanarityResult[V] {
    bool is_planar;
    Option[$dict[V, $list[V]]] combinatorial_embedding;
    Option[Graph[V, f64]] kuratowski_obstruction_subgraph; # K_5 or K_3,3 subdivision when non-planar
}
```

---

# 3. TRAVERSALS & SHORTEST-PATH ROUTING (`$std::graph::algo::traversal` & `paths`)

```vetra
# Traversals
$fn: "bfs_edges"[V, E](&Graph[V, E] g, &V source, Option[u32] depth_limit <- None) -> Result[TraversalOrderResult[V], NodeNotFound];
$fn: "dfs_edges"[V, E](&DiGraph[V, E] g, Option[V] source <- None) -> TraversalOrderResult[V];
$fn: "bidirectional_bfs"[V, E](&Graph[V, E] g, &V s, &V t) -> Result[$list[V], NetworkXNoPath];
$fn: "iterative_deepening_dfs"[V, E](&Graph[V, E] g, &V s, &V t, u32 max_depth <- 64u) -> Result[$list[V], NetworkXNoPath];
$fn: "beam_search_graph"[V, E](&DiGraph[V, E] g, &V s, &V t, u32 beam_width, fn(&V, &V) -> f64 h) -> Result[ShortestPathResult[V], NetworkXNoPath];
$fn: "lex_bfs"[V, E](&Graph[V, E] g) -> $list[V]; # Lexicographic BFS for chordal recognition O(V+E)

# Shortest Paths & Speedup Routing
$fn: "dijkstra_path"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[ShortestPathResult[V], NetworkXNoPath];
$fn: "dijkstra_bidirectional"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[ShortestPathResult[V], NetworkXNoPath];
$fn: "a_star_path"[V, E](&DiGraph[V, E] g, &V s, &V t, fn(&V, &V) -> f64 heuristic) -> Result[ShortestPathResult[V], NetworkXNoPath];
$fn: "zero_one_bfs"[V](&DiGraph[V, u8] g, &V s) -> Result[$dict[V, u64], NodeNotFound]; # Edge weights in {0, 1} -> O(V+E)
$fn: "dial_bucket_shortest_path"[V](&DiGraph[V, u32] g, &V s, u32 max_edge_w) -> Result[$dict[V, u64], NodeNotFound]; # O(E + V*W_max)
$fn: "bellman_ford_path"[V, E](&DiGraph[V, E] g, &V s) -> Result[($dict[V, f64], $dict[V, Option[V]]), NegativeCycleError];
$fn: "spfa_shortest_paths"[V, E](&DiGraph[V, E] g, &V s) -> Result[$dict[V, f64], NegativeCycleError];
$fn: "find_negative_cycle"[V, E](&DiGraph[V, E] g, &V s) -> Result[$list[V], NetworkXNoCycle];
$fn: "floyd_warshall"[V, E](&DiGraph[V, E] g) -> Result[DenseAdjMatrixGraph[V, f64], NegativeCycleError];
$fn: "johnson_apsp"[V, E](&DiGraph[V, E] g) -> Result[$dict[(V, V), ShortestPathResult[V]], NegativeCycleError];
$fn: "dag_longest_path"[V, E](&DAG[V, E] dag) -> (f64 total_weight, $list[V] critical_path);
$fn: "yen_k_shortest_paths"[V, E](&DiGraph[V, E] g, &V s, &V t, u32 k) -> Result[$list[ShortestPathResult[V]], NetworkXNoPath];
$fn: "eppstein_k_shortest_paths"[V, E](&DiGraph[V, E] g, &V s, &V t, u32 k) -> Result[$list[ShortestPathResult[V]], NetworkXNoPath];

# Road-Network Sub-Millisecond Query Indexes (CH + ALT)
$cls: "ContractionHierarchies" {
    $static $method: "preprocess"(const &DirectedCsrGraph[u32, f64] g) -> ContractionHierarchies;
    $mtd:"shortest_path_query"($self_ref, u32 s, u32 t) -> Option[(f64 dist, $list[u32] path)];
}

$cls: "AltLandmarkIndex" {
    $static $method: "build_avoid_landmarks"(const &DirectedCsrGraph[u32, f64] g, u32 num_landmarks <- 16u) -> AltLandmarkIndex;
    $mtd:"astar_query"($self_ref, u32 s, u32 t) -> Option[(f64 dist, $list[u32] path)];
}
```

---

# 4. SPANNING TREES, DAGS, CYCLES, CONNECTIVITY & DECOMPOSITIONS (`mst`, `connectivity`)

```vetra
# Spanning Trees & Directed Arborescences
$fn: "kruskal_mst"[V, E](&Graph[V, E] g) -> MstResult[V, E];
$fn: "prim_mst"[V, E](&Graph[V, E] g, Option[V] root <- None) -> MstResult[V, E];
$fn: "boruvka_mst"[V, E](&Graph[V, E] g) -> MstResult[V, E]; # Parallel-friendly O(E log V)
$fn: "edmonds_chu_liu_directed_mst"[V, E](&DiGraph[V, E] g, Option[V] root <- None) -> Result[MstResult[V, E], NetworkXUnfeasible];

# Topological Orders, Cycles & DAG Transforms
$fn: "topological_sort_kahn"[V, E](&DiGraph[V, E] g) -> Result[$list[V], CycleDetectedError];
$fn: "lexicographical_topological_sort"[V: Comparable, E](&DiGraph[V, E] g) -> Result[$list[V], CycleDetectedError];
$fn: "topological_generations"[V, E](&DiGraph[V, E] g) -> Result[$list[$list[V]], CycleDetectedError];
$fn: "all_topological_sorts"[V, E](&DiGraph[V, E] g) -> Result[$list[$list[V]], CycleDetectedError];
$fn: "johnson_simple_cycles"[V, E](&DiGraph[V, E] g) -> $list[$list[V]]; # O((V+E)(c+1))
$fn: "minimum_cycle_basis"[V, E](&Graph[V, E] g) -> $list[$list[V]];
$fn: "transitive_closure"[V, E](&DiGraph[V, E] g) -> DiGraph[V, f64];
$fn: "transitive_reduction"[V, E](&DAG[V, E] dag) -> DAG[V, f64];

# Connectivity, Cuts, SPQR & Dominators
$fn: "connected_components"[V, E](&Graph[V, E] g) -> $list[$set[V]];
$fn: "tarjan_scc"[V, E](&DiGraph[V, E] g) -> $list[$list[V]];         # Reverse topological order of SCCs
$fn: "kosaraju_scc"[V, E](&DiGraph[V, E] g) -> $list[$list[V]];
$fn: "biconnected_components"[V, E](&Graph[V, E] g) -> $list[$set[V]];
$fn: "articulation_points"[V, E](&Graph[V, E] g) -> $set[V];
$fn: "bridges"[V, E](&Graph[V, E] g) -> $list[(V, V)];
$fn: "two_edge_connected_components"[V, E](&Graph[V, E] g) -> $list[$set[V]];
$fn: "block_cut_tree"[V, E](&Graph[V, E] g) -> RoseTree[str];
$fn: "spqr_tree_decomposition"[V, E](&Graph[V, E] biconnected_g) -> RoseTree[str]; # Series/Parallel/Q/Rigid
$fn: "k_core"[V, E](&Graph[V, E] g, Option[u32] k <- None) -> Graph[V, E];
$fn: "k_truss"[V, E](&Graph[V, E] g, u32 k) -> Graph[V, E];
$fn: "core_number"[V, E](&Graph[V, E] g) -> $dict[V, u32];
$fn: "stoer_wagner_global_min_cut"[V, E](&Graph[V, E] g) -> Result[(f64 cut_weight, ($set[V], $set[V])), NetworkXUnfeasible];
$fn: "karger_stein_min_cut"[V, E](&Graph[V, E] g, u64 trials <- 10u) -> (f64 cut_weight, ($set[V], $set[V]));
$fn: "gomory_hu_cut_tree"[V, E](&Graph[V, E] g) -> Graph[V, f64];     # Exact all-pairs min-cuts via N-1 max-flows
$fn: "lengauer_tarjan_dominator_tree"[V, E](&DiGraph[V, E] cfg, &V entry) -> Result[$dict[V, Option[V]], NodeNotFound]; # SSA/Compiler CFG dominators
$fn: "chordal_max_cardinality_search"[V, E](&Graph[V, E] g) -> (bool is_chordal, $list[V] peo_order);
$fn: "treewidth_min_fill"[V, E](&Graph[V, E] g) -> (u32 approx_tw, $list[(V, $set[V])] tree_decomp);
```

---

# 5. NETWORK FLOWS, MIN-COST FLOWS & MATCHINGS (`$std::graph::algo::flow` & `matching`)

```vetra
# Max-Flow / Min-Cut & Min-Cost Flows
$fn: "edmonds_karp"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[FlowResult[V], NetworkXUnfeasible];
$fn: "dinic_max_flow"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[FlowResult[V], NetworkXUnfeasible];       # O(E sqrt(V)) unit / O(V^2 E)
$fn: "push_relabel_hlpp"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[FlowResult[V], NetworkXUnfeasible];   # Highest-label + gap heuristic
$fn: "boykov_kolmogorov_max_flow"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[FlowResult[V], NetworkXUnfeasible];
$fn: "min_cost_max_flow_ssp"[V](&DiGraph[V, (f64, f64)] g, &V s, &V t) -> Result[FlowResult[V], NetworkXUnfeasible]; # (capacity, cost_per_unit)
$fn: "network_simplex_min_cost_flow"[V](&DiGraph[V, (f64, f64)] g, &$dict[V, f64] node_demands) -> Result[FlowResult[V], NetworkXUnfeasible];
$fn: "circulation_feasible"[V](&DiGraph[V, (f64, f64, f64)] g) -> Result[bool, NetworkXUnfeasible];         # (lower_cap, upper_cap, cost)

# Bipartite, General & Weighted Matchings
$fn: "hopcroft_karp_bipartite"[U, V, E](&BipartiteGraph[U, V, E] g) -> $list[(U, V)];                       # O(E sqrt(V))
$fn: "edmonds_blossom_general_matching"[V, E](&Graph[V, E] g) -> $list[(V, V)];                           # Arbitrary non-bipartite graphs!
$fn: "max_weight_blossom_matching"[V, E](&Graph[V, E] g, bool maxcardinality <- false) -> (f64 total_w, $list[(V, V)] pairs);
$fn: "hungarian_assignment"(&Mat[f64] cost_matrix) -> (f64 min_cost, $arr[i32] col_for_row);               # O(N^3) Kuhn-Munkres
$fn: "jonker_volgenant_lap"(&Mat[f64] cost_matrix) -> (f64 min_cost, $arr[i32] col_for_row);
$fn: "gale_shapley_stable_matching"(&$list[$list[u32]] pref_a, &$list[$list[u32]] pref_b) -> $arr[u32];
$fn: "minimum_vertex_cover_bipartite"[U, V, E](&BipartiteGraph[U, V, E] g) -> ($set[U], $set[V]);          # Konig's theorem
```

---

# 6. CENTRALITY, STRUCTURAL METRICS, COMMUNITIES, COLORING, PLANARITY, ISOMORPHISM & GENERATORS

```vetra
# Centrality & Structural Graph Metrics
$fn: "degree_centrality"[V, E](&Graph[V, E] g) -> $dict[V, f64];
$fn: "eigenvector_centrality"[V, E](&Graph[V, E] g, u32 max_iter <- 200u, f64 tol <- 1e-6) -> Result[$dict[V, f64], AmbiguousSolution];
$fn: "katz_centrality"[V, E](&DiGraph[V, E] g, f64 alpha <- 0.1, f64 beta <- 1.0) -> $dict[V, f64];
$fn: "pagerank"[V, E](&StaticCsrGraph[V, E] g, f64 damping <- 0.85, f64 tol <- 1e-6, u32 max_iter <- 100u) -> $arr[f64];
$fn: "personalized_pagerank"[V, E](&StaticCsrGraph[V, E] g, u32 seed_vid, f64 damping <- 0.85, f64 eps <- 1e-5) -> $arr[f64]; # Push-based local
$fn: "hits_hubs_authorities"[V, E](&DiGraph[V, E] g, u32 max_iter <- 100u) -> ($dict[V, f64] hubs, $dict[V, f64] auth);
$fn: "closeness_centrality"[V, E](&Graph[V, E] g, bool wf_improved <- true) -> $dict[V, f64];
$fn: "harmonic_centrality"[V, E](&Graph[V, E] g) -> $dict[V, f64];
$fn: "brandes_betweenness_centrality"[V, E](&Graph[V, E] g, bool normalized <- true, bool parallel <- true) -> $dict[V, f64]; # O(VE) parallel
$fn: "edge_betweenness_centrality"[V, E](&Graph[V, E] g, bool normalized <- true) -> $dict[(V, V), f64];
$fn: "current_flow_betweenness"[V, E](&Graph[V, E] g) -> $dict[V, f64];
$fn: "clustering_coefficient"[V, E](&Graph[V, E] g) -> $dict[V, f64];
$fn: "transitivity"[V, E](&Graph[V, E] g) -> f64;
$fn: "triangles_per_vertex"[V, E](&StaticCsrGraph[V, E] g) -> $arr[u64];
$fn: "assortativity_pearson"[V, E](&Graph[V, E] g) -> f64;
$fn: "rich_club_coefficient"[V, E](&Graph[V, E] g, bool normalized <- true) -> $dict[u32, f64];
$fn: "diameter_and_radius"[V, E](&Graph[V, E] g) -> Result[(u64 diameter, u64 radius, $list[V] center, $list[V] periphery), NetworkXUnfeasible];
$fn: "wiener_index"[V, E](&Graph[V, E] g) -> f64;

# Community Detection & Clustering
$fn: "louvain_communities"[V, E](&Graph[V, E] g, f64 resolution <- 1.0, u64 seed <- 42u64) -> $list[$set[V]];
$fn: "leiden_communities"[V, E](&StaticCsrGraph[V, E] g, f64 resolution <- 1.0, f64 gamma <- 0.01) -> ($arr[u32] labels, f64 modularity);
$fn: "girvan_newman_hierarchy"[V, E](&Graph[V, E] g, u32 target_k <- 2u) -> $list[$set[V]];
$fn: "label_propagation_communities"[V, E](&Graph[V, E] g) -> $list[$set[V]];
$fn: "greedy_modularity_communities"[V, E](&Graph[V, E] g, f64 resolution <- 1.0) -> $list[$set[V]];
$fn: "infomap_communities"[V, E](&DiGraph[V, E] g, u32 num_trials <- 10u) -> (f64 codelength, $list[$set[V]]);
$fn: "markov_clustering_mcl"[V, E](&StaticCsrGraph[V, E] g, f64 inflation <- 2.0, u32 max_iter <- 50u) -> $list[$set[u32]];

# NP-Hard / Coloring / Planarity / Isomorphism / Eulerian / TSP / Link Prediction
$fn: "greedy_coloring"[V, E](&Graph[V, E] g, ColoringStrategy strategy <- ColoringStrategy::Dsatur) -> (u32 chromatic_num_ub, $dict[V, u32] colors);
$fn: "boyer_myrvold_planarity"[V, E](&Graph[V, E] g) -> Result[PlanarityResult[V], NonPlanarGraphError]; # O(V) linear planarity + Kuratowski witness
$fn: "vf2_are_isomorphic"[V1, V2, E](&Graph[V1, E] g1, &Graph[V2, E] g2) -> bool;
$fn: "vf2_subgraph_isomorphisms"[V1, V2, E](&Graph[V1, E] host, &Graph[V2, E] pattern) -> $list[$dict[V1, V2]];
$fn: "bliss_canonical_labeling"[V, E](&Graph[V, E] g) -> ($list[V] canon_perm, u128 canon_hash);
$fn: "weisfeiler_lehman_graph_hash"[V, E](&Graph[V, E] g, u32 iterations <- 3u) -> u128;
$fn: "graph_edit_distance"[V, E](&Graph[V, E] g1, &Graph[V, E] g2, f64 timeout_s <- 5.0) -> f64;
$fn: "bron_kerbosch_max_cliques"[V, E](&Graph[V, E] g) -> $list[$set[V]];
$fn: "held_karp_exact_tsp"(&Mat[f64] dist_mat) -> (f64 tour_len, $list[u32] tour); # O(n^2 2^n) bitmask DP
$fn: "christofides_tsp"[V, E](&Graph[V, E] metric_complete_g) -> (f64 tour_len, $list[V] tour); # 1.5-approximation
$fn: "hierholzer_eulerian_circuit"[V, E](&Graph[V, E] g, Option[V] source <- None) -> Result[$list[(V, V)], NetworkXUnfeasible];
$fn: "chinese_postman_tour"[V, E](&Graph[V, E] g) -> Result[(f64 tour_weight, $list[V] walk), NetworkXUnfeasible];
$fn: "jaccard_link_prediction"[V, E](&Graph[V, E] g, &$list[(V, V)] pairs) -> $list[(V, V, f64)];
$fn: "adamic_adar_index"[V, E](&Graph[V, E] g, &$list[(V, V)] pairs) -> $list[(V, V, f64)];
$fn: "resource_allocation_index"[V, E](&Graph[V, E] g, &$list[(V, V)] pairs) -> $list[(V, V, f64)];

# Synthetic & Classic Generators ($std::graph::gen)
$fn: "erdos_renyi_gnp"(u64 n, f64 p, bool directed <- false, u64 seed <- 1u64) -> Graph[u64, f64];
$fn: "barabasi_albert_graph"(u64 n, u64 m_attach, u64 seed <- 1u64) -> Graph[u64, f64];
$fn: "watts_strogatz_graph"(u64 n, u64 k_ring, f64 p_rewire, u64 seed <- 1u64) -> Graph[u64, f64];
$fn: "stochastic_block_model"(&$list[u64] sizes, &Mat[f64] p_matrix, u64 seed <- 1u64) -> Graph[u64, f64];
$fn: "random_regular_graph"(u32 d, u64 n, u64 seed <- 1u64) -> Result[Graph[u64, f64], NetworkXUnfeasible];
$fn: "complete_graph"(u64 n) -> Graph[u64, f64];
$fn: "grid_2d_graph"(u32 rows, u32 cols, bool periodic <- false) -> Graph[(u32, u32), f64];
$fn: "hypercube_graph"(u32 dim_d) -> Graph[u64, f64];
$fn: "petersen_graph"() -> Graph[u64, f64];
$fn: "karate_club_graph"() -> Graph[u64, f64];
$fn: "balanced_tree"(u32 branching_r, u32 height_h) -> Graph[u64, f64];
$fn: "random_labeled_tree"(u64 n, u64 seed <- 1u64) -> Graph[u64, f64]; # Uniform via random Prufer code O(n)
```

---

# 7. FORMAL STATE MACHINE (`$stmac`): GRAPH ALGORITHM EXECUTION (`graph_algorithm_execution_fsm`)

```vetra
$struct: $state_algo_idle              { $id: 0; str algo_name; }
$struct: $state_algo_validating_graph  { $id: 1; bool is_directed; bool has_negative_weights; }
$struct: $state_algo_csr_materializing { $id: 2; u64 csr_bytes; bool tier0_frontier_pinned; }
$struct: $state_algo_relaxing_flowing  { $id: 3; u64 iterations; u64 active_frontier_size; }
$struct: $state_algo_converged         { $id: 4; u64 elapsed_ns; f64 objective_val; }
$struct: $state_algo_unfeasible_abort  { $id: 5; str error_id; str detail; }

$stmac: ($name <- "graph_algorithm_execution_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_algo_idle;

    $transition: ($from <- &$state_algo_idle,              $to <- &$state_algo_validating_graph,  $guard <- (algo_invoked == true))          { $current_state <- &$state_algo_validating_graph; }
    $transition: ($from <- &$state_algo_validating_graph,  $to <- &$state_algo_csr_materializing, $guard <- (preconditions_ok == true))      { $current_state <- &$state_algo_csr_materializing; }
    $transition: ($from <- &$state_algo_validating_graph,  $to <- &$state_algo_unfeasible_abort,  $guard <- (precondition_failed == true))   { $current_state <- &$state_algo_unfeasible_abort; }
    $transition: ($from <- &$state_algo_csr_materializing, $to <- &$state_algo_relaxing_flowing,  $guard <- (csr_ready == true))             { $current_state <- &$state_algo_relaxing_flowing; }
    $transition: ($from <- &$state_algo_relaxing_flowing,  $to <- &$state_algo_converged,         $guard <- (convergence_or_sink_done == true)) { $current_state <- &$state_algo_converged; }
    $transition: ($from <- &$state_algo_relaxing_flowing,  $to <- &$state_algo_unfeasible_abort,  $guard <- (negative_cycle_or_unfeasible == true)) { $current_state <- &$state_algo_unfeasible_abort; }
}
```

---

# 8. COMPLETE EXPORT DECLARATIONS (`$export`) & WORKED EXAMPLE

```vetra
$export: {
    $enum:   { DfsEdgeKind, ColoringStrategy },
    $struct: { TraversalOrderResult, ShortestPathResult, MstResult, FlowResult, PlanarityResult, $state_algo_idle, $state_algo_validating_graph, $state_algo_csr_materializing, $state_algo_relaxing_flowing, $state_algo_converged, $state_algo_unfeasible_abort },
    $obj:    { ContractionHierarchies, AltLandmarkIndex },
    $fn:     { bfs_edges, dfs_edges, bidirectional_bfs, iterative_deepening_dfs, beam_search_graph, lex_bfs, dijkstra_path, dijkstra_bidirectional, a_star_path, zero_one_bfs, dial_bucket_shortest_path, bellman_ford_path, spfa_shortest_paths, find_negative_cycle, floyd_warshall, johnson_apsp, dag_longest_path, yen_k_shortest_paths, eppstein_k_shortest_paths, kruskal_mst, prim_mst, boruvka_mst, edmonds_chu_liu_directed_mst, topological_sort_kahn, lexicographical_topological_sort, topological_generations, all_topological_sorts, johnson_simple_cycles, minimum_cycle_basis, transitive_closure, transitive_reduction, connected_components, tarjan_scc, kosaraju_scc, biconnected_components, articulation_points, bridges, two_edge_connected_components, block_cut_tree, spqr_tree_decomposition, k_core, k_truss, core_number, stoer_wagner_global_min_cut, karger_stein_min_cut, gomory_hu_cut_tree, lengauer_tarjan_dominator_tree, chordal_max_cardinality_search, treewidth_min_fill, edmonds_karp, dinic_max_flow, push_relabel_hlpp, boykov_kolmogorov_max_flow, min_cost_max_flow_ssp, network_simplex_min_cost_flow, circulation_feasible, hopcroft_karp_bipartite, edmonds_blossom_general_matching, max_weight_blossom_matching, hungarian_assignment, jonker_volgenant_lap, gale_shapley_stable_matching, minimum_vertex_cover_bipartite, degree_centrality, eigenvector_centrality, katz_centrality, pagerank, personalized_pagerank, hits_hubs_authorities, closeness_centrality, harmonic_centrality, brandes_betweenness_centrality, edge_betweenness_centrality, current_flow_betweenness, clustering_coefficient, transitivity, triangles_per_vertex, assortativity_pearson, rich_club_coefficient, diameter_and_radius, wiener_index, louvain_communities, leiden_communities, girvan_newman_hierarchy, label_propagation_communities, greedy_modularity_communities, infomap_communities, markov_clustering_mcl, greedy_coloring, boyer_myrvold_planarity, vf2_are_isomorphic, vf2_subgraph_isomorphisms, bliss_canonical_labeling, weisfeiler_lehman_graph_hash, graph_edit_distance, bron_kerbosch_max_cliques, held_karp_exact_tsp, christofides_tsp, hierholzer_eulerian_circuit, chinese_postman_tour, jaccard_link_prediction, adamic_adar_index, resource_allocation_index, erdos_renyi_gnp, barabasi_albert_graph, watts_strogatz_graph, stochastic_block_model, random_regular_graph, complete_graph, grid_2d_graph, hypercube_graph, petersen_graph, karate_club_graph, balanced_tree, random_labeled_tree },
    $stmac:  { graph_algorithm_execution_fsm }
};
```

```vetra
at $env:$path::$default <- "std.graph" get { "karate_club_graph", "leiden_communities", "brandes_betweenness_centrality", "dinic_max_flow" }

$fn:"analyze_social_and_flow_networks"() -> Result[f64, NetworkXUnfeasible] {
    $var: Graph[u64, f64] karate <- karate_club_graph();
    $var: StaticCsrGraph[u64, f64] csr <- karate.freeze_to_csr();
    $var: ($arr[u32] communities, f64 q_score) <- leiden_communities(&csr, 1.0, 0.01);
    $var: $dict[u64, f64] btw <- brandes_betweenness_centrality(&karate, true, true);
    $var: DiGraph[u64, f64] flow_net <- karate.to_directed();
    $var: FlowResult[u64] cut <- dinic_max_flow(&flow_net, &0u64, &33u64)?;
    $ret Ok(q_score + cut.max_flow_value + btw[0u64]);
}
```

---

# 9. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 9.1 Cross-Language Parity Map

| Capability | C / C++ (Boost Graph / igraph / LEMON) | Python (NetworkX / NetworKit) | Rust (`petgraph` / `pathfinding`) | Java (JGraphT / Guava Graph) | Vetra `$std::graph::algo` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Traversals & SSSP | `boost::breadth_first_search`, `dijkstra_shortest_paths` | `nx.bfs_edges`, `dijkstra_path`, `astar_path`, `bellman_ford_path` | `petgraph::algo::dijkstra`, `astar`, `bellman_ford` | `DijkstraShortestPath`, `BellmanFordShortestPath` | `bfs_edges`, `dijkstra_path`, `a_star_path`, `zero_one_bfs`, `bellman_ford_path`, `ContractionHierarchies` |
| MST & DAG | `kruskal_minimum_spanning_tree`, `topological_sort` | `minimum_spanning_tree`, `topological_sort`, `simple_cycles` | `min_spanning_tree`, `toposort` | `KruskalMinimumSpanningTree`, `TopologicalOrderIterator` | `kruskal_mst`, `prim_mst`, `boruvka_mst`, `edmonds_chu_liu_directed_mst`, `topological_sort_kahn`, `johnson_simple_cycles` |
| Connectivity & Cuts | `strong_components`, `stoer_wagner_min_cut` | `strongly_connected_components`, `stoer_wagner`, `gomory_hu_tree` | `tarjan_scc`, `kosaraju_scc` | `TarjanStrongConnectivityInspector`, `StoerWagnerMinimumCut` | `tarjan_scc`, `articulation_points`, `spqr_tree_decomposition`, `stoer_wagner_global_min_cut`, `gomory_hu_cut_tree` |
| Flows & Matchings | `edmonds_karp_max_flow`, `edmonds_maximum_cardinality_matching` | `maximum_flow`, `min_cost_flow`, `max_weight_matching` | `ford_fulkerson` | `DinicMFImpl`, `EdmondsMaximumCardinalityMatching` | `dinic_max_flow`, `push_relabel_hlpp`, `network_simplex_min_cost_flow`, `edmonds_blossom_general_matching`, `hungarian_assignment` |
| Centrality & Community | `igraph_pagerank`, `igraph_community_leiden` | `pagerank`, `betweenness_centrality`, `louvain_communities` | custom | `PageRank`, `BetweennessCentrality` | `pagerank`, `personalized_pagerank`, `brandes_betweenness_centrality`, `louvain_communities`, `leiden_communities` |
| Planarity & Isomorphism | `boyer_myrvold_planarity_test`, `vf2_subgraph_iso` | `check_planarity`, `is_isomorphic` (`VF2`) | custom | `BoyerMyrvoldPlanarityInspector`, `VF2GraphIsomorphismInspector` | `boyer_myrvold_planarity`, `vf2_are_isomorphic`, `bliss_canonical_labeling`, `christofides_tsp` |

## 9.2 Contract Matrix

| Algorithm Group | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `dijkstra_*` / `a_star_path` | `O((V + E) log V)` | Allocates `dist` & `parent` maps; graph borrowed `&` | Pure; concurrent queries safe | `NetworkXNoPath`, `NodeNotFound` |
| `ContractionHierarchies::shortest_path_query` | `O(h²)` (`< 1 ms` on continental road graphs) | Owns shortcut CSR in `$vmem` | Concurrent queries safe (`&self`) | `None` if unreachable |
| `bellman_ford_path` / `floyd_warshall` | `O(VE)` / `O(V³)` | `floyd_warshall` returns `DenseAdjMatrixGraph` (`O(V²)`) | Pure; concurrent reads safe | `NegativeCycleError` |
| `dinic_max_flow` / `push_relabel_hlpp` | `O(E sqrt(V))` unit / `O(V² sqrt(E))` | Allocates residual level/excess arrays | Pure over `&DiGraph` | `NetworkXUnfeasible` (`s == t` or invalid capacity) |
| `brandes_betweenness_centrality` | `O(VE)` unweighted / `O(VE + V² log V)` weighted | Parallel per-source BFS/Dijkstra stacks on `$tc` | Parallel across sources when `parallel: true` | — |
| `boyer_myrvold_planarity` | `O(V)` | Returns embedding or Kuratowski `K_5`/`K_{3,3}` witness | Pure; thread-safe | `NonPlanarGraphError` |

## 9.3 Edge Cases & Error Invariants (`E8101`–`E8116`)

1. **Negative edge weights in Dijkstra**: `dijkstra_path` and `dijkstra_bidirectional` assume non-negative edge weights; negative weights violate the greedy invariant—use `bellman_ford_path` or `spfa_shortest_paths`, which detect and return `NegativeCycleError`.
2. **Disconnected graphs & `diameter_and_radius`**: an undirected graph with `> 1` connected component has infinite diameter and returns `Err(NetworkXUnfeasible)`.
3. **Self-loops & parallel edges**: `boyer_myrvold_planarity` ignores self-loops and parallel edges for planarity testing; `dinic_max_flow` sums parallel edge capacities unless `s == t` (which returns `NetworkXUnfeasible`).
4. **Empty graph (`V == 0`)**: `connected_components`, `tarjan_scc`, and `bron_kerbosch_max_cliques` return empty lists `[]`; `stoer_wagner_global_min_cut` requires `V >= 2` and returns `NetworkXUnfeasible` otherwise.
5. **Non-metric graphs in `christofides_tsp`**: `christofides_tsp` requires a complete metric graph satisfying the triangle inequality; non-metric inputs void the `1.5×` approximation guarantee.
6. **Determinism**: `louvain_communities`, `karger_stein_min_cut`, and `erdos_renyi_gnp` accept an explicit `seed` (`u64`) for bit-reproducible communities and random graphs.

## 9.4 Worked Example — Negative Cycle Detection, Planarity Witness & Contraction Hierarchies

```vetra
$import: { $std::graph::algo; }

$fn: routing_and_planarity_checks(&DiGraph[u32, f64] g, &Graph[u32, f64] ug) -> Result[void, NetworkXUnfeasible] {
    # 1. Negative-cycle-safe shortest paths
    $match: bellman_ford_path(g, &0u32) {
        Ok((dists, _parents)) => assert_true(dists.len() > 0u),
        Err(_neg_cyc) => {
            $var: $list[u32] cyc <- find_negative_cycle(g, &0u32).unwrap_or([]);
            assert_true(cyc.len() >= 2u);
        }
    }

    # 2. O(V) Boyer-Myrvold planarity test with Kuratowski witness
    $match: boyer_myrvold_planarity(ug) {
        Ok(res) => assert_true(res.is_planar),
        Err(_non_planar) => { /? K_5 or K_3,3 witness available in PlanarityResult ?/ }
    }
    $ret Ok(());
}
```

## 9.5 Performance, Platform & Test Guidance

- **CSR Frontier Pinning**: for graphs with `V > 10^5`, freeze mutable `Graph`/`DiGraph` into `StaticCsrGraph` (`freeze_to_csr()`); `pagerank`, `leiden_communities`, `ContractionHierarchies`, and `brandes_betweenness_centrality` pin active frontiers in `$vmem.$tier0_cache` for SIMD/cache-line locality.
- **Testing & Benchmarks**:
  - **Max-flow / min-cut duality**: verify `dinic_max_flow` `max_flow_value` equals the sum of capacities crossing `min_cut_partition` and matches `push_relabel_hlpp` and `edmonds_karp`.
  - **Matching & TSP**: verify `edmonds_blossom_general_matching` on Petersen's graph (`5` edges, perfect matching) and `held_karp_exact_tsp` vs `christofides_tsp` (`<= 1.5 × opt`) on random Euclidean instances.
  - **Benchmarks**: measure `leiden_communities` modularity/sec, `ContractionHierarchies` preprocess + query latency (`us`), and `brandes_betweenness_centrality` multi-core scaling.
- **Cross-links**: [`std-graph-tree-library.md`](std-graph-tree-library.md), [`std-trees-containers-library.md`](std-trees-containers-library.md), [`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md).

