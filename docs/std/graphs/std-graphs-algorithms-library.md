# STANDARD EXHAUSTIVE GRAPH ALGORITHMS & GENERATORS ($std::graph::algo & gen)

- **NOTE**: Member #3 of the **`std-graph-tree`** (`$std::graph` / `$std::tree`) Standard Library Package ([`std-graph-tree-library.md`](std-graph-tree-library.md), `$default` scope).
- **NOTE**: Delivers complete Vetra parity across **NetworkX**, **igraph**, **graph-tool / NetworKit**, **Boost Graph**, **petgraph**, **JGraphT** and **Guava Graph**: **Traversals**, **Shortest Paths & Routing** (`Dijkstra`, `A*`, `0-1 BFS`, `Dial`, `Bellman-Ford`, `SPFA`, `Goldberg-Radzik`, `Floyd-Warshall`, `Johnson`, `Yen/Eppstein K-Shortest`, `Delta-Stepping`, `Contraction Hierarchies`, `ALT`), **MST / Directed Arborescence / Steiner / DAGs / Cycles** (`Kruskal`, `Prim`, `Boruvka`, `Chu-Liu/Edmonds`, `Kahn`, `Johnson Simple Cycles`, `Cycle Basis`, `Transitive Closure/Reduction`), **Connectivity & Decompositions** (`Tarjan/Kosaraju SCC`, `Articulation`, `Bridges`, `Block-Cut Tree`, `SPQR Tree`, `K-Core`, `K-Truss`, `Stoer-Wagner`, `Karger-Stein`, `Gomory-Hu Cut Tree`, `Lengauer-Tarjan Dominators`, `Chordal MCS / Treewidth`), **Network Flows & Matchings** (`Edmonds-Karp`, `Dinic`, `HLPP Push-Relabel`, `Boykov-Kolmogorov`, `MCMF SSP`, `Capacity Scaling`, `Network Simplex`, `Hopcroft-Karp`, **Edmonds' Blossom**, `Hungarian`, `Jonker-Volgenant`, `Gale-Shapley`), **Centrality & Metrics** (`PageRank`, `Personalized PageRank`, `HITS`, `Brandes Betweenness`, `Eigenvector`, `Katz`, `Closeness`, `Harmonic`, `Subgraph`, `Communicability`, `VoteRank`, `Wiener Index`), **Community Detection, Coloring, Planarity, Isomorphism, Cliques, Eulerian/Hamiltonian, TSP & Link Prediction** (`Louvain`, `Leiden`, `Girvan-Newman`, `LPA`, `Infomap`, `MCL`, `DSATUR`, `Boyer-Myrvold Planarity`, `VF2/VF2++`, `Bliss`, `Weisfeiler-Lehman Hash`, `GED`, `Bron-Kerbosch`, `Held-Karp`, `Christofides`, `Hierholzer`, `Chinese Postman`), **Synthetic Graph & Tree Generators and graph operators** (`$std::graph::gen`, `$std::graph::ops`) and **graph layout** (`$std::graph::layout`).
- **NOTE**: Sparse matrix linear-algebra graph kernels (`SparseCSGraph`) live in [`$std::linalg::csgraph`](../math/std-linalg-vectors-matrices-library.md); dynamic/spatial/persistent trees live in [`std-trees-containers-library.md`](std-trees-containers-library.md); and the graph exceptions `E8101..E8116` (legacy struct set: `GraphError`, `NetworkXNoPath`, `NetworkXUnfeasible`, `NetworkXNoCycle`, `NodeNotFound`, `EdgeNotFound`, `AmbiguousSolution`, `CycleDetectedError`, `NegativeCycleError`, ..., see Section 2.4) live in [`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Traditional dunder syntax is strictly forbidden in runtime scopes.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE (execution model, Hyper-Async)**: every algorithm in this document is class **`COMPUTE`** (runs on the calling routine; never parks; never a `SYNC-GATE`) and yields cooperatively to the `$tc` every `4096` edge relaxations / frontier expansions (`$yield`), so even a `10^9`-edge run does not starve other routines. Algorithms whose cost is super-linear or that need off-host graph data have an **`*_async` twin** returning `$handle[Result[T, E]]` completing via `$intr_cycle`: the twin takes the identical parameters plus a trailing `AlgoCtx ctx <- AlgoCtx::default()` (Section 2.2). Graph data that lives on `$tier3_cxl`/`$tier5_storage` (mmap'd `.vgr`) is staged through a `$tier2_dram` bounce buffer by the `*_async` form only; calling the plain form on such a store is permitted but returns `ERR_GALGO_INVALID_ARGUMENT` if a page fault would be required inside a `COMPUTE` section. The `*_async` twins are listed per sub-namespace in Section 1.1; trivial `O(V)` helpers have none.
- **NOTE (error band)**: this document owns the numeric enum `GraphAlgoError` (`@error_band("E8130..E8159")`, graph band `E8100..E8199`; `E8101..E8116` stay the reserved legacy struct set, `E8117..E8128` are proposed for the gradient-tree catalogue, `E8160..E8179` belong to `GraphStoreError`). See Section 2.4.

> **Round-2 coverage**: NetworkX algorithms index (traversal, shortest paths, flow, matching, centrality, community, clique, coloring, cycles/DAG, isomorphism, link prediction, distance measures, Eulerian, similarity, structural/approximation, operators, generators), igraph analytics (motifs, coreness, hub score, rewire, layouts), Boost.Graph algorithm list (bandwidth orderings, `r_c_shortest_paths`, `howard_cycle_ratio`, planar drawing, `maximum_adjacency_search`), petgraph `algo` (`feedback_arc_set`, `has_path_connecting`, `k_shortest_path`, `tred`), JGraphT (`ContractionHierarchy`, `Eppstein`, `TreeSkeleton`), Guava (`Graphs.reachableNodes`, `transitiveClosure`).

## TABLE OF CONTENTS

1. Sub-namespace layout, complexity overview, execution classes
2. Result structs, `AlgoCtx`, determinism, error enum (`GraphAlgoError`)
3. Traversals and shortest-path routing
4. Spanning trees, DAGs, cycles, connectivity and decompositions
5. Network flows, min-cost flows and matchings
6. Centrality and structural metrics
7. Community detection, clustering, similarity
8. Coloring, cliques, planarity, isomorphism, Eulerian/Hamiltonian, TSP, link prediction
9. Generators and graph operators
10. Layout (`$std::graph::layout`)
11. Formal state machine
12. Export and worked example
13. Reference addendum: parity map, contracts, edge cases, examples, tests

---

# 1. SUB-NAMESPACE LAYOUT & ASYMPTOTIC COMPLEXITY OVERVIEW

| Sub-Namespace | Domain | Signature Algorithms | Asymptotic Complexity |
| :--- | :--- | :--- | :--- |
| **`$std::graph::algo::traversal`** | Traversals & Search | `bfs`, `dfs`, `bidirectional_bfs`, `iddfs`, `beam_search`, `lex_bfs`, `bfs_layers`, `dfs_preorder`/`postorder`, `edge_bfs`/`edge_dfs`, `reachable_from`, `has_path` | $O(V + E)$ |
| **`$std::graph::algo::paths`** | SSSP, APSP & Speedup Routing | `dijkstra_*`, `a_star`, `zero_one_bfs`, `dial`, `delta_stepping`, `bellman_ford`, `goldberg_radzik`, `floyd_warshall`, `johnson_apsp`, `yen_k_shortest`, `contraction_hierarchies`, `multi_source_dijkstra`, `all_shortest_paths`, `constrained_shortest_path` | $O((V + E) \log_4 V)$ for the shipped 4-ary indexed heap Dijkstra (the $O(E + V \log V)$ Fibonacci-heap bound is the theoretical optimum, not what is implemented) up to $O(V E \log V)$ (Johnson) |
| **`$std::graph::algo::mst`** | Spanning Trees, DAG & Cycles | `kruskal_mst`, `prim_mst`, `boruvka_mst`, `edmonds_chu_liu_directed_mst`, `steiner_tree`, `kahn_topo`, `johnson_simple_cycles`, `transitive_reduction`, `feedback_arc_set`, `girth` | $O(E \log V)$ / $O((V+E)(c+1))$ |
| **`$std::graph::algo::connectivity`** | Components, Cuts & Trees | `tarjan_scc`, `condensation`, `articulation_points`, `bridges`, `block_cut_tree`, `spqr_tree`, `k_core`, `k_truss`, `node_connectivity`, `edge_connectivity`, `minimum_node_cut`, `stoer_wagner`, `gomory_hu_tree`, `lengauer_tarjan` | $O(V + E)$ / $O(VE + V^2 \log V)$ |
| **`$std::graph::algo::flow`** | Flows, Circulations & Matchings | `edmonds_karp`, `dinic_max_flow`, `push_relabel_hlpp`, `capacity_scaling`, `min_cost_max_flow_ssp`, `network_simplex`, `hopcroft_karp`, `edmonds_blossom`, `hungarian`, `gale_shapley` | $O(E \sqrt{V})$, $O(V^2 E)$, $O(V^3)$ |
| **`$std::graph::algo::centrality`** | Centrality & Graph Invariants | `pagerank`, `personalized_pagerank`, `hits`, `brandes_betweenness`, `closeness`, `harmonic`, `eigenvector`, `katz`, `subgraph_centrality`, `voterank`, `triangles`, `diameter`, `wiener_index` | $O(k(V+E))$ / $O(VE)$ |
| **`$std::graph::algo::community`** | Modularity & Clustering | `louvain`, `leiden`, `girvan_newman`, `label_propagation`, `greedy_modularity`, `infomap`, `markov_clustering_mcl`, `kernighan_lin`, `k_clique_communities`, `modularity`, `simrank` | $O(E)$–$O(V^2 E)$ |
| **`$std::graph::algo::np`** | Planarity, Isomorphism, Coloring, Cliques, TSP, Eulerian | `boyer_myrvold_planarity`, `vf2_isomorphism`, `vf2pp`, `bliss_canonical`, `wl_graph_hash`, `bron_kerbosch`, `max_weight_clique`, `dsatur_coloring`, `held_karp_tsp`, `christofides_tsp`, `hierholzer`, `approx_*` | $O(V)$ planarity to exponential exact |
| **`$std::graph::algo::linkpred`** | Link prediction & similarity | `jaccard`, `adamic_adar`, `resource_allocation`, `preferential_attachment`, `common_neighbor_centrality`, `within_inter_cluster` | $O(\sum \deg^2)$ |
| **`$std::graph::gen`** | Synthetic & Classic Generators | `erdos_renyi_gnp`, `gnm`, `barabasi_albert`, `watts_strogatz`, `stochastic_block_model`, `configuration_model`, `lfr_benchmark`, `rmat`, `petersen_graph`, `random_labeled_tree` (Prufer) | $O(V + E)$ |
| **`$std::graph::ops`** | Graph operators | `union`, `compose`, `complement`, `cartesian_product`, `line_graph`, `power`, `ego_graph`, `contract`, `relabel`, `induced_subgraph` | $O(V + E)$ |
| **`$std::graph::layout`** | 2-D/3-D layout | `circular`, `spring` (Fruchterman-Reingold), `kamada_kawai`, `forceatlas2`, `spectral`, `sugiyama`, `reingold_tilford`, `tutte_planar` | $O(V + E)$ – $O(V^2)$/iter |

## 1.1 Execution classes and `*_async` twins

| Group | Class of plain form | `*_async` twin exists for | Yield granularity |
| :--- | :--- | :--- | :--- |
| traversal, `paths` (single source), `mst`, `connectivity` (linear ones) | `COMPUTE` | `delta_stepping`, `contraction_hierarchies::preprocess`, `johnson_apsp`, `floyd_warshall` | every 4096 edges |
| `flow`, `matching` | `COMPUTE` | `push_relabel_hlpp`, `network_simplex_min_cost_flow`, `max_weight_blossom_matching` | every 1024 augmentations / global relabels |
| `centrality` (all-pairs: betweenness, closeness, current-flow, eigenvector on huge graphs) | `COMPUTE` single-routine; `parallel: true` fans sources to the `$worker_pool` (then class `ASYNC`) | `brandes_betweenness_centrality`, `closeness_centrality`, `pagerank`, `eigenvector_centrality` | per source / per power iteration |
| `community` | `COMPUTE` | `louvain_communities`, `leiden_communities`, `infomap_communities`, `girvan_newman_hierarchy` | per pass / per removed edge |
| `np` exact (clique, GED, TSP, VF2, coloring exact) | `COMPUTE` with `AlgoCtx::deadline_ms` | all exponential ones | every 2^16 search nodes |
| `gen`, `ops`, `layout` | `COMPUTE` | `lfr_benchmark`, `rmat`, `spring`, `kamada_kawai`, `forceatlas2` | per edge batch / layout iteration |

No algorithm here is a `SYNC-GATE`. A dropped `$handle` cancels at the next yield point and leaves the input graph untouched (all algorithms take `&` borrows; mutation is only ever through `*_inplace` operators in Section 9).

---

# 2. RESULT STRUCTS, `AlgoCtx` & ERRORS

## 2.1 Result structs

```vetra
$enum: DfsEdgeKind : u8 { TreeEdge = 0, BackEdge = 1, ForwardEdge = 2, CrossEdge = 3 }
$enum: ColoringStrategy : u8 { Dsatur = 0, LargestFirst = 1, SmallestLast = 2, IndependentSet = 3, ConnectedSequential = 4, ConnectedSequentialBfs = 5, ConnectedSequentialDfs = 6, RandomSequential = 7 }
$enum: CentralityNorm : u8 { None = 0, Standard = 1, WfImproved = 2 }
$enum: LayoutKind : u8 { Circular = 0, Spring = 1, KamadaKawai = 2, ForceAtlas2 = 3, Spectral = 4, Sugiyama = 5, ReingoldTilford = 6, TuttePlanar = 7, Random = 8, Shell = 9, Bipartite = 10 }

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

$struct: CommunityResult[V] {
    $list[$set[V]] communities;
    f64 modularity;
    u32 passes;
    Option[$list[f64]] modularity_per_level;     # Louvain/Leiden/Girvan-Newman dendrogram levels
}

$struct: DistanceMetrics[V] { u64 diameter; u64 radius; $list[V] center; $list[V] periphery; $dict[V, u64] eccentricity; }

$struct: ConnectivityCertificate[V] { u32 value; Option[$set[V]] node_cut; Option[$list[(V, V)]] edge_cut; }

$struct: Layout2D[V] { $dict[V, (f64, f64)] pos; f64 stress; u32 iterations; }
$struct: Layout3D[V] { $dict[V, (f64, f64, f64)] pos; f64 stress; u32 iterations; }
```

## 2.2 `AlgoCtx` and determinism

```vetra
$struct: AlgoCtx {
    $var: deadline_ms: Option[u64] <- None;      # wall-clock budget; expiry => ERR_GALGO_TIMEOUT (exact algorithms) or best-so-far (anytime algorithms; see each fn)
    $var: n_jobs: Option[usize] <- None;         # None = lanes granted by $tc; Some(1) = single routine
    $var: seed: u64 <- 1u64;                     # all randomized algorithms are pure functions of (input, seed)
    $var: deterministic: bool <- true;           # forces ordered reductions; false allows lock-free float accumulation
    $var: epoch_check: bool <- true;             # fail with ERR_GALGO_GRAPH_MUTATED if the graph epoch changes during an *_async run
    $static $method: "default"() -> AlgoCtx;
}
```

- **Determinism contract**: with `deterministic <- true` (default) every algorithm returns bit-identical results for equal `(graph, params, seed)` independent of `n_jobs`, platform (x86-64 / ARM64) and hash seed: vertex iteration order is the graph's `NodeOrder_Policy` (insertion order by default, see [`std-graph-tree-library.md`](std-graph-tree-library.md)), ties in priority queues break by smaller vertex index, parallel float reductions are pairwise over fixed blocks.
- **Randomized algorithms** (`louvain`, `karger_stein`, `label_propagation`, generators, layouts, `random_spanning_tree`) draw from a counter-based generator keyed by `(seed, stream, index)`; the legacy default seeds quoted in signatures (`42u64`, `1u64`) are the `seed` defaults.
- **Weights**: edge weights are the `E` payload read through the trait `EdgeWeight` (`f64`-convertible); `NaN` weight => `ERR_GALGO_WEIGHT_NAN`; negative weights are legal only for algorithms that say so.

## 2.3 Vertex-index conventions

Algorithms taking `StaticCsrGraph`/`DirectedCsrGraph` use dense `u32` vertex ids and return `$arr[T]` indexed by id (zero-allocation hot path); algorithms over `Graph`/`DiGraph` use the user vertex type `V` and return `$dict[V, T]`. `V > 2^32 - 2` vertices => `ERR_GALGO_VERTEX_LIMIT` for CSR algorithms.

## 2.4 Error model

Legacy NetworkX-parity struct errors (reserved legacy set `E8101..E8116`, declared struct-style in the errors library) keep their meaning and are the `Err` type wherever a NetworkX exception of the same name exists:

| Code | Type | Raised when |
| :--- | :--- | :--- |
| `E8102` | `NetworkXNoPath` | no path `s -> t` |
| `E8103` | `NetworkXUnfeasible` | infeasible flow / precondition (`s == t`, disconnected diameter, no Euler circuit, ...) |
| `E8104` | `NetworkXNoCycle` | `find_negative_cycle`/`find_cycle` found none |
| `E8105` | `NodeNotFound` | vertex not in graph |
| `E8106` | `EdgeNotFound` | edge not in graph |
| `E8107` | `AmbiguousSolution` | eigenvector centrality of disconnected/periodic graph (non-unique) |
| `E8108` | `CycleDetectedError` | topological order requested on a cyclic graph |
| `E8109` | `NegativeCycleError` | negative-weight cycle reachable |
| `E8114` | `NonPlanarGraphError` | planar embedding requested for a non-planar graph |

New conditions are variants of one numeric enum:

```vetra
@error_band("E8130..E8159")
$enum: GraphAlgoError : uint16 {
    ERR_GALGO_INVALID_ARGUMENT = 8130,        # parameter out of range / unsupported store for COMPUTE section
    ERR_GALGO_NEGATIVE_WEIGHT_EDGE = 8131,    # Dijkstra/A*/Prim-style algorithm given a negative edge (strict mode)
    ERR_GALGO_NOT_BIPARTITE = 8132,
    ERR_GALGO_NOT_CONNECTED = 8133,           # connected-only algorithm (Christofides, spectral layout, eccentricity) on a disconnected graph
    ERR_GALGO_DIRECTEDNESS_MISMATCH = 8134,   # directed graph passed where undirected is required (or reverse)
    ERR_GALGO_NOT_TREE = 8135,
    ERR_GALGO_SELF_LOOP_UNSUPPORTED = 8136,
    ERR_GALGO_MULTIEDGE_UNSUPPORTED = 8137,
    ERR_GALGO_NOT_METRIC = 8138,              # triangle inequality violated (christofides strict)
    ERR_GALGO_NOT_COMPLETE = 8139,
    ERR_GALGO_CAPACITY_INVALID = 8140,        # negative/NaN capacity, lower > upper bound
    ERR_GALGO_DEMAND_IMBALANCE = 8141,        # sum of node demands != 0
    ERR_GALGO_ITERATION_LIMIT = 8142,         # power/Katz/PageRank iteration did not converge within max_iter (strict)
    ERR_GALGO_TIMEOUT = 8143,                 # AlgoCtx::deadline_ms exceeded (exact algorithms)
    ERR_GALGO_SIZE_LIMIT = 8144,              # exact algorithm beyond its guard (held_karp n > 24, exact coloring V > 64, ...)
    ERR_GALGO_GRAPH_MUTATED = 8145,           # graph epoch changed during an *_async run
    ERR_GALGO_LANDMARK_COUNT = 8146,
    ERR_GALGO_INDEX_STALE = 8147,             # CH/ALT index built for an older graph epoch
    ERR_GALGO_NOT_GRAPHICAL = 8148,           # degree sequence not graphical
    ERR_GALGO_PARAM_RANGE = 8149,             # probability not in [0,1], k > n, ...
    ERR_GALGO_WEIGHT_NAN = 8150,
    ERR_GALGO_VERTEX_LIMIT = 8151,            # V exceeds u32 vertex-id space for CSR algorithms
    ERR_GALGO_PLANAR_REQUIRED = 8152,         # planar-only algorithm (Tutte layout, canonical ordering) on non-planar input
    ERR_GALGO_NO_PERFECT_MATCHING = 8153,
    ERR_GALGO_LAYOUT_DIVERGED = 8154,         # force simulation produced NaN/Inf positions
    ERR_GALGO_NOT_DAG = 8155,                 # DAG-only algorithm (dag_longest_path, antichains) on a cyclic graph
    ERR_GALGO_UNSUPPORTED_GRAPH_KIND = 8156   # MultiGraph/HyperGraph passed to an algorithm defined on simple graphs
}
```

Legacy vs. new rule: if NetworkX raises a named exception, the Vetra function returns the legacy struct; every other failure (including all new functions of this round) is a `GraphAlgoError`. A function that can raise both declares `Result[T, GraphAlgoError]` and wraps the legacy struct via `GraphAlgoError::from_legacy(...)` (which preserves the legacy numeric code in the message and as `.legacy_code`). Dropped yields (cancellation) are not errors.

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
$fn: "bfs_layers"[V, E](&Graph[V, E] g, &$list[V] sources) -> Result[$list[$list[V]], NodeNotFound];      # NetworkX bfs_layers
$fn: "bfs_tree"[V, E](&Graph[V, E] g, &V source, bool reverse <- false) -> Result[DiGraph[V, f64], NodeNotFound];
$fn: "dfs_preorder"[V, E](&DiGraph[V, E] g, Option[V] source <- None) -> $list[V];
$fn: "dfs_postorder"[V, E](&DiGraph[V, E] g, Option[V] source <- None) -> $list[V];
$fn: "edge_bfs"[V, E](&Graph[V, E] g, Option[&$list[V]] sources <- None) -> $list[(V, V)];
$fn: "edge_dfs"[V, E](&DiGraph[V, E] g, Option[&$list[V]] sources <- None, str orientation <- "original") -> $list[(V, V)];   # "original" | "reverse" | "ignore"
$fn: "reachable_from"[V, E](&DiGraph[V, E] g, &V source) -> Result[$set[V], NodeNotFound];             # Guava Graphs.reachableNodes / nx.descendants + source
$fn: "has_path"[V, E](&Graph[V, E] g, &V s, &V t) -> bool;                                               # petgraph has_path_connecting
$fn: "ancestors"[V, E](&DiGraph[V, E] g, &V v) -> Result[$set[V], NodeNotFound];
$fn: "descendants"[V, E](&DiGraph[V, E] g, &V v) -> Result[$set[V], NodeNotFound];
$fn: "is_connected"[V, E](&Graph[V, E] g) -> bool;
$fn: "number_connected_components"[V, E](&Graph[V, E] g) -> usize;

# Shortest Paths & Speedup Routing
$fn: "dijkstra_path"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[ShortestPathResult[V], NetworkXNoPath];
$fn: "dijkstra_bidirectional"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[ShortestPathResult[V], NetworkXNoPath];
$fn: "dijkstra_sssp"[V, E](&DiGraph[V, E] g, &V s, Option[f64] cutoff <- None) -> Result[($dict[V, f64] dist, $dict[V, Option[V]] parent), NodeNotFound];   # single-source, all targets; cutoff prunes by distance
$fn: "multi_source_dijkstra"[V, E](&DiGraph[V, E] g, &$list[V] sources, Option[f64] cutoff <- None) -> Result[($dict[V, f64] dist, $dict[V, V] nearest_source), NodeNotFound];
$fn: "a_star_path"[V, E](&DiGraph[V, E] g, &V s, &V t, fn(&V, &V) -> f64 heuristic) -> Result[ShortestPathResult[V], NetworkXNoPath];
$fn: "zero_one_bfs"[V](&DiGraph[V, u8] g, &V s) -> Result[$dict[V, u64], NodeNotFound]; # Edge weights in {0, 1} -> O(V+E)
$fn: "dial_bucket_shortest_path"[V](&DiGraph[V, u32] g, &V s, u32 max_edge_w) -> Result[$dict[V, u64], NodeNotFound]; # O(E + V*W_max)
$fn: "delta_stepping"(&DirectedCsrGraph[u32, f64] g, u32 s, f64 delta, Option[usize] n_jobs <- None) -> Result[$arr[f64], GraphAlgoError];      # parallel SSSP; delta = 0 selects 1/mean_degree * mean_weight
$fn: "bellman_ford_path"[V, E](&DiGraph[V, E] g, &V s) -> Result[($dict[V, f64], $dict[V, Option[V]]), NegativeCycleError];
$fn: "goldberg_radzik"[V, E](&DiGraph[V, E] g, &V s) -> Result[($dict[V, f64], $dict[V, Option[V]]), NegativeCycleError];      # topological-scan relaxation, typically 2-3x fewer relaxations than BF
$fn: "spfa_shortest_paths"[V, E](&DiGraph[V, E] g, &V s) -> Result[$dict[V, f64], NegativeCycleError];
$fn: "find_negative_cycle"[V, E](&DiGraph[V, E] g, &V s) -> Result[$list[V], NetworkXNoCycle];
$fn: "negative_edge_cycle"[V, E](&DiGraph[V, E] g) -> bool;                                                               # whole-graph check (virtual super-source)
$fn: "floyd_warshall"[V, E](&DiGraph[V, E] g) -> Result[DenseAdjMatrixGraph[V, f64], NegativeCycleError];
$fn: "johnson_apsp"[V, E](&DiGraph[V, E] g) -> Result[$dict[(V, V), ShortestPathResult[V]], NegativeCycleError];
$fn: "dag_longest_path"[V, E](&DAG[V, E] dag) -> (f64 total_weight, $list[V] critical_path);
$fn: "dag_shortest_paths"[V, E](&DAG[V, E] dag, &V s) -> Result[$dict[V, f64], NodeNotFound];                              # Boost dag_shortest_paths O(V+E), negative weights allowed
$fn: "yen_k_shortest_paths"[V, E](&DiGraph[V, E] g, &V s, &V t, u32 k) -> Result[$list[ShortestPathResult[V]], NetworkXNoPath];
$fn: "eppstein_k_shortest_paths"[V, E](&DiGraph[V, E] g, &V s, &V t, u32 k) -> Result[$list[ShortestPathResult[V]], NetworkXNoPath];
$fn: "all_shortest_paths"[V, E](&DiGraph[V, E] g, &V s, &V t, bool weighted <- false) -> Result[$list[$list[V]], NetworkXNoPath];       # every minimum path; worst-case exponential output
$fn: "shortest_simple_paths"[V, E](&Graph[V, E] g, &V s, &V t) -> Result[$iter[$list[V]], NetworkXNoPath];                # lazy generator (Yen order)
$fn: "constrained_shortest_path"[V, E](&DiGraph[V, (f64, f64)] g, &V s, &V t, f64 resource_limit) -> Result[ShortestPathResult[V], NetworkXNoPath];   # Boost r_c_shortest_paths: (cost, resource)
$fn: "all_pairs_hop_distances"(&StaticCsrGraph[u32, f64] g) -> Result[Mat[u16], GraphAlgoError];                          # BFS from each vertex; V^2 * 2 bytes
$fn: "negative_cycle_ratio"[V, E](&DiGraph[V, (f64, f64)] g) -> Result[(f64 ratio, $list[V] cycle), GraphAlgoError];      # Boost howard_cycle_ratio: min cost/time cycle ratio
$fn: "eccentricity"[V, E](&Graph[V, E] g, Option[&V] v <- None) -> Result[$dict[V, u64], GraphAlgoError];

# Road-Network Sub-Millisecond Query Indexes (CH + ALT)
$cls: "ContractionHierarchies" {
    $static $method: "preprocess"(const &DirectedCsrGraph[u32, f64] g) -> ContractionHierarchies;
    $static $method: "preprocess_async"(const &DirectedCsrGraph[u32, f64] g, AlgoCtx ctx <- AlgoCtx::default()) -> $handle[Result[ContractionHierarchies, GraphAlgoError]];
    $mtd:"shortest_path_query"(u32 s, u32 t) -> Result[Option[(f64 dist, $list[u32] path)], GraphAlgoError];
    $mtd:"one_to_many"(u32 s, &$list[u32] targets) -> Result[$arr[f64], GraphAlgoError];                          # bucket-based, O((|T|+1) * search_space)
    $mtd:"graph_epoch"() -> u64;
}

$cls: "AltLandmarkIndex" {
    $static $method: "build_avoid_landmarks"(const &DirectedCsrGraph[u32, f64] g, u32 num_landmarks <- 16u) -> AltLandmarkIndex;
    $mtd:"astar_query"(u32 s, u32 t) -> Result[Option[(f64 dist, $list[u32] path)], GraphAlgoError];
}
```

## 3.1 Semantics and guarantees (traversal and routing)

| Algorithm | Guarantee / precondition | Tie-breaking and edge cases |
| :--- | :--- | :--- |
| `bfs_edges` | `depth_limit` stops expansion beyond the given depth; shortest hop paths | neighbor order = adjacency order (deterministic) |
| `dfs_edges` | classified edges (tree/back/forward/cross) for directed graphs; iterative (explicit stack, no recursion depth limit) | with `source = None` restarts from unvisited vertices in vertex order |
| `dijkstra_*` | requires `w >= 0`; negative edge raises `ERR_GALGO_NEGATIVE_WEIGHT_EDGE` in `strict` AlgoCtx (default) else undefined-but-terminating result flagged in `ShortestPathResult.reachable` | heap = 4-ary indexed heap with decrease-key; equal distances broken by smaller vertex index |
| `a_star_path` | heuristic must be admissible; consistent => each vertex settled once; inconsistent heuristics are re-opened (correct but slower) | `h` is `$fn` pointer (no allocation per call) |
| `zero_one_bfs` | deque BFS, `O(V + E)`; weights other than `0/1` impossible by the `u8` type | |
| `dial_bucket_shortest_path` | circular buckets of width 1, `max_edge_w + 1` buckets | `max_edge_w < max weight` raises `ERR_GALGO_INVALID_ARGUMENT` |
| `delta_stepping` | light edges (`w <= delta`) relaxed in rounds inside a bucket, heavy edges once per bucket; correct for any `delta > 0`; work `O(V + E + d_max * l_max)` | lock-free `fetch_min` on distances; result independent of `n_jobs` because final distances are unique |
| `bellman_ford_path` | detects negative cycles reachable from `s`; `V - 1` rounds with early exit | cycle witness via `find_negative_cycle` |
| `goldberg_radzik` | same contract as Bellman-Ford; relaxes in topological order of the admissible subgraph | |
| `floyd_warshall` | `O(V^3)` blocked, `V <= 20000` guard (else `ERR_GALGO_SIZE_LIMIT`; use Johnson) | diagonal negative => `NegativeCycleError` |
| `johnson_apsp` | one Bellman-Ford + `V` Dijkstras with reweighting `w'(u,v) = w + h(u) - h(v)` | `O(V E log V)` |
| `yen_k_shortest_paths` | loopless paths in non-decreasing length | `k = 0` returns empty |
| `eppstein_k_shortest_paths` | paths may repeat vertices; `O(E + V log V + k log k)` | |
| `ContractionHierarchies` | exact; node ordering by edge-difference + deleted-neighbours + search-space estimate; witness search limited to 50 settled nodes per candidate shortcut | built for one `graph_epoch`; a query after the graph changed returns `ERR_GALGO_INDEX_STALE` |

---

# 4. SPANNING TREES, DAGS, CYCLES, CONNECTIVITY & DECOMPOSITIONS (`mst`, `connectivity`)

```vetra
# Spanning Trees & Directed Arborescences
$fn: "kruskal_mst"[V, E](&Graph[V, E] g) -> MstResult[V, E];
$fn: "prim_mst"[V, E](&Graph[V, E] g, Option[V] root <- None) -> MstResult[V, E];
$fn: "boruvka_mst"[V, E](&Graph[V, E] g) -> MstResult[V, E]; # Parallel-friendly O(E log V)
$fn: "maximum_spanning_tree"[V, E](&Graph[V, E] g) -> MstResult[V, E];
$fn: "edmonds_chu_liu_directed_mst"[V, E](&DiGraph[V, E] g, Option[V] root <- None) -> Result[MstResult[V, E], NetworkXUnfeasible];
$fn: "minimum_spanning_edges"[V, E](&Graph[V, E] g, str algorithm <- "kruskal") -> $iter[(V, V, E)];                      # lazy edge stream
$fn: "partition_spanning_tree"[V, E](&Graph[V, E] g, &$list[$set[V]] partition) -> MstResult[V, E];                         # MST that respects a vertex partition (NetworkX partition_spanning_tree)
$fn: "number_of_spanning_trees"[V, E](&Graph[V, E] g) -> Result[f64, GraphAlgoError];                                       # Kirchhoff matrix-tree theorem, det of reduced Laplacian
$fn: "random_spanning_tree"[V, E](&Graph[V, E] g, u64 seed <- 1u64) -> Result[MstResult[V, E], GraphAlgoError];            # Wilson's algorithm, uniform over all spanning trees
$fn: "steiner_tree"[V, E](&Graph[V, E] g, &$list[V] terminals, str method <- "mehlhorn") -> Result[Graph[V, E], GraphAlgoError];   # 2(1-1/l) approximation (Kou-Markowsky-Berman / Mehlhorn)
$fn: "min_cost_arborescence_forest"[V, E](&DiGraph[V, E] g) -> MstResult[V, E];                                              # minimum-weight spanning forest of branchings

# Topological Orders, Cycles & DAG Transforms
$fn: "topological_sort_kahn"[V, E](&DiGraph[V, E] g) -> Result[$list[V], CycleDetectedError];
$fn: "lexicographical_topological_sort"[V: Comparable, E](&DiGraph[V, E] g) -> Result[$list[V], CycleDetectedError];
$fn: "topological_generations"[V, E](&DiGraph[V, E] g) -> Result[$list[$list[V]], CycleDetectedError];
$fn: "all_topological_sorts"[V, E](&DiGraph[V, E] g) -> Result[$list[$list[V]], CycleDetectedError];
$fn: "is_directed_acyclic_graph"[V, E](&DiGraph[V, E] g) -> bool;
$fn: "find_cycle"[V, E](&DiGraph[V, E] g, Option[&$list[V]] sources <- None) -> Result[$list[(V, V)], NetworkXNoCycle];
$fn: "johnson_simple_cycles"[V, E](&DiGraph[V, E] g) -> $list[$list[V]]; # O((V+E)(c+1))
$fn: "chordless_cycles"[V, E](&Graph[V, E] g, Option[usize] length_bound <- None) -> $list[$list[V]];
$fn: "minimum_cycle_basis"[V, E](&Graph[V, E] g) -> $list[$list[V]];
$fn: "cycle_basis"[V, E](&Graph[V, E] g, Option[&V] root <- None) -> $list[$list[V]];                                         # fundamental cycle basis from a DFS tree
$fn: "girth"[V, E](&Graph[V, E] g) -> Option[u32];                                                                          # None for forests; BFS from every vertex, O(V E)
$fn: "feedback_arc_set"[V, E](&DiGraph[V, E] g, bool exact <- false) -> Result[$list[(V, V)], GraphAlgoError];             # petgraph feedback_arc_set; heuristic (Eades-Lin-Smyth) or exact DP (V <= 24)
$fn: "transitive_closure"[V, E](&DiGraph[V, E] g) -> DiGraph[V, f64];
$fn: "transitive_reduction"[V, E](&DAG[V, E] dag) -> DAG[V, f64];
$fn: "condensation"[V, E](&DiGraph[V, E] g) -> (DAG[u32, f64] dag, $dict[V, u32] component_of);                              # SCC DAG
$fn: "antichains"[V, E](&DAG[V, E] dag) -> Result[$iter[$list[V]], GraphAlgoError];
$fn: "dag_width"[V, E](&DAG[V, E] dag) -> Result[usize, GraphAlgoError];                                                    # Dilworth: max antichain = V - max bipartite matching of the closure
$fn: "dag_to_branching"[V, E](&DAG[V, E] dag) -> Result[DiGraph[u64, f64], GraphAlgoError];                                 # node-copy unfolding; output may be exponential

# Connectivity, Cuts, SPQR & Dominators
$fn: "connected_components"[V, E](&Graph[V, E] g) -> $list[$set[V]];
$fn: "weakly_connected_components"[V, E](&DiGraph[V, E] g) -> $list[$set[V]];
$fn: "tarjan_scc"[V, E](&DiGraph[V, E] g) -> $list[$list[V]];         # Reverse topological order of SCCs
$fn: "kosaraju_scc"[V, E](&DiGraph[V, E] g) -> $list[$list[V]];
$fn: "attracting_components"[V, E](&DiGraph[V, E] g) -> $list[$set[V]];                                                     # sink SCCs
$fn: "biconnected_components"[V, E](&Graph[V, E] g) -> $list[$set[V]];
$fn: "is_biconnected"[V, E](&Graph[V, E] g) -> bool;
$fn: "articulation_points"[V, E](&Graph[V, E] g) -> $set[V];
$fn: "bridges"[V, E](&Graph[V, E] g) -> $list[(V, V)];
$fn: "local_bridges"[V, E](&Graph[V, E] g, bool with_span <- true) -> $list[(V, V, Option[u32])];
$fn: "chain_decomposition"[V, E](&Graph[V, E] g, Option[&V] root <- None) -> $list[$list[(V, V)]];                           # Schmidt chain decomposition (certifies 2-(edge)-connectivity)
$fn: "two_edge_connected_components"[V, E](&Graph[V, E] g) -> $list[$set[V]];
$fn: "block_cut_tree"[V, E](&Graph[V, E] g) -> RoseTree[str];
$fn: "spqr_tree_decomposition"[V, E](&Graph[V, E] biconnected_g) -> RoseTree[str]; # Series/Parallel/Q/Rigid
$fn: "k_core"[V, E](&Graph[V, E] g, Option[u32] k <- None) -> Graph[V, E];
$fn: "k_truss"[V, E](&Graph[V, E] g, u32 k) -> Graph[V, E];
$fn: "core_number"[V, E](&Graph[V, E] g) -> $dict[V, u32];
$fn: "k_edge_components"[V, E](&Graph[V, E] g, u32 k) -> $list[$set[V]];                                                    # maximal k-edge-connected components
$fn: "k_components"[V, E](&Graph[V, E] g) -> $dict[u32, $list[$set[V]]];                                                   # k-vertex-connected components (White-Harary)
$fn: "node_connectivity"[V, E](&Graph[V, E] g, Option[(V, V)] pair <- None) -> Result[ConnectivityCertificate[V], GraphAlgoError];
$fn: "edge_connectivity"[V, E](&Graph[V, E] g, Option[(V, V)] pair <- None) -> Result[ConnectivityCertificate[V], GraphAlgoError];
$fn: "minimum_node_cut"[V, E](&Graph[V, E] g, Option[(V, V)] pair <- None) -> Result[$set[V], GraphAlgoError];
$fn: "minimum_edge_cut"[V, E](&Graph[V, E] g, Option[(V, V)] pair <- None) -> Result[$list[(V, V)], GraphAlgoError];
$fn: "stoer_wagner_global_min_cut"[V, E](&Graph[V, E] g) -> Result[(f64 cut_weight, ($set[V], $set[V])), NetworkXUnfeasible];
$fn: "karger_stein_min_cut"[V, E](&Graph[V, E] g, u64 trials <- 10u) -> (f64 cut_weight, ($set[V], $set[V]));
$fn: "gomory_hu_cut_tree"[V, E](&Graph[V, E] g) -> Graph[V, f64];     # Exact all-pairs min-cuts via N-1 max-flows
$fn: "lengauer_tarjan_dominator_tree"[V, E](&DiGraph[V, E] cfg, &V entry) -> Result[$dict[V, Option[V]], NodeNotFound]; # SSA/Compiler CFG dominators
$fn: "dominance_frontiers"[V, E](&DiGraph[V, E] cfg, &V entry) -> Result[$dict[V, $set[V]], NodeNotFound];                   # Cytron et al., for SSA phi placement
$fn: "chordal_max_cardinality_search"[V, E](&Graph[V, E] g) -> (bool is_chordal, $list[V] peo_order);
$fn: "treewidth_min_fill"[V, E](&Graph[V, E] g) -> (u32 approx_tw, $list[(V, $set[V])] tree_decomp);
$fn: "treewidth_min_degree"[V, E](&Graph[V, E] g) -> (u32 approx_tw, $list[(V, $set[V])] tree_decomp);
$fn: "complete_to_chordal_graph"[V, E](&Graph[V, E] g) -> (Graph[V, E] chordal, $list[V] elimination_order);
$fn: "cuthill_mckee_ordering"[V, E](&Graph[V, E] g, bool reverse <- true) -> $list[V];                                      # Boost bandwidth-reducing orderings
$fn: "bandwidth"[V, E](&Graph[V, E] g, &$list[V] order) -> u64;
```

## 4.1 Semantics (selected)

- **`steiner_tree`**: builds the metric closure on the terminals (Mehlhorn: Voronoi-region based, `O(E + V log V)`), takes its MST, expands shortest paths, and prunes non-terminal leaves; approximation ratio `2(1 - 1/l)` for `l` terminals; `terminals.len() < 2` returns the trivial tree, a terminal missing from the graph is `NodeNotFound`, a terminal set not contained in one component is `ERR_GALGO_NOT_CONNECTED`.
- **`number_of_spanning_trees`**: determinant of any `(V-1)x(V-1)` cofactor of the Laplacian by LU with partial pivoting; returns `f64` (overflow to `+Inf` for `V > ~170` complete-graph-like inputs; the exact big-integer variant is `number_of_spanning_trees_exact -> BigUint`, `O(V^3)` big operations).
- **`feedback_arc_set`**: heuristic ordering (Eades-Lin-Smyth) gives a set within `O(log V log log V)` of optimal in practice; `exact <- true` runs the `O(2^V V)` subset DP and is refused for `V > 24` (`ERR_GALGO_SIZE_LIMIT`).
- **`girth`**: smallest cycle length (parallel edges count as a 2-cycle in multigraphs only; simple graphs `>= 3`).
- **`antichains` / `dag_width`**: Dilworth's theorem; width = `V - |maximum matching|` on the bipartite split of the transitive closure (uses `hopcroft_karp_bipartite`).
- **`node_connectivity` / `edge_connectivity`**: vertex connectivity via the Even-Tarjan node-splitting reduction to max-flow; the `ConnectivityCertificate` carries the witness cut. Complexity `O(min(V,E) * flow)` using Esfahanian-Hakimi pruning.
- **`k_components`**: structure for `k = 1,2,3` is linear-time; `k >= 4` uses the exact node-cut enumeration and can be exponential; `AlgoCtx` deadline applies.
- **`lengauer_tarjan_dominator_tree`**: `O(E α(E, V))` simple version with path compression; unreachable vertices map to `None`; `dominance_frontiers` is `O(E + |DF|)`.
- **`transitive_reduction`**: unique for a DAG; for graphs with cycles use `condensation` first.

---

# 5. NETWORK FLOWS, MIN-COST FLOWS & MATCHINGS (`$std::graph::algo::flow` & `matching`)

```vetra
# Max-Flow / Min-Cut & Min-Cost Flows
$fn: "edmonds_karp"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[FlowResult[V], NetworkXUnfeasible];
$fn: "dinic_max_flow"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[FlowResult[V], NetworkXUnfeasible];       # O(E sqrt(V)) unit / O(V^2 E)
$fn: "push_relabel_hlpp"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[FlowResult[V], NetworkXUnfeasible];   # Highest-label + gap heuristic
$fn: "boykov_kolmogorov_max_flow"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[FlowResult[V], NetworkXUnfeasible];
$fn: "shortest_augmenting_path"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[FlowResult[V], NetworkXUnfeasible];   # Ahuja-Orlin with distance labels
$fn: "preflow_push"[V, E](&DiGraph[V, E] g, &V s, &V t, bool global_relabel_freq_auto <- true) -> Result[FlowResult[V], NetworkXUnfeasible];
$fn: "maximum_flow_min_cut"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[(f64 cut_value, ($set[V], $set[V]) partition), NetworkXUnfeasible];
$fn: "minimum_cut_value"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[f64, NetworkXUnfeasible];
$fn: "build_residual_network"[V, E](&DiGraph[V, E] g) -> DiGraph[V, (f64, f64)];                              # (capacity, flow) per arc, reverse arcs included
$fn: "min_cost_max_flow_ssp"[V](&DiGraph[V, (f64, f64)] g, &V s, &V t) -> Result[FlowResult[V], NetworkXUnfeasible]; # (capacity, cost_per_unit)
$fn: "capacity_scaling"[V](&DiGraph[V, (f64, f64)] g, &$dict[V, f64] node_demands) -> Result[FlowResult[V], GraphAlgoError];   # Edmonds-Karp scaling, O(E log U (E + V log V))
$fn: "network_simplex_min_cost_flow"[V](&DiGraph[V, (f64, f64)] g, &$dict[V, f64] node_demands) -> Result[FlowResult[V], NetworkXUnfeasible];
$fn: "cost_of_flow"[V](&DiGraph[V, (f64, f64)] g, &$dict[(V, V), f64] flow) -> f64;
$fn: "cycle_canceling_min_cost_flow"[V](&DiGraph[V, (f64, f64)] g, &$dict[V, f64] node_demands) -> Result[FlowResult[V], GraphAlgoError];   # Boost cycle_canceling (reference implementation; O(E^2 C U))
$fn: "circulation_feasible"[V](&DiGraph[V, (f64, f64, f64)] g) -> Result[bool, NetworkXUnfeasible];         # (lower_cap, upper_cap, cost)
$fn: "edge_disjoint_paths"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[$list[$list[V]], NetworkXNoPath];  # Menger: = edge_connectivity(s,t)
$fn: "node_disjoint_paths"[V, E](&DiGraph[V, E] g, &V s, &V t) -> Result[$list[$list[V]], NetworkXNoPath];
$fn: "min_cost_flow_decompose"[V](&DiGraph[V, (f64, f64)] g, &$dict[(V, V), f64] flow, &V s, &V t) -> $list[($list[V], f64)];   # path decomposition of a flow

# Bipartite, General & Weighted Matchings
$fn: "hopcroft_karp_bipartite"[U, V, E](&BipartiteGraph[U, V, E] g) -> $list[(U, V)];                       # O(E sqrt(V))
$fn: "edmonds_blossom_general_matching"[V, E](&Graph[V, E] g) -> $list[(V, V)];                           # Arbitrary non-bipartite graphs!
$fn: "max_weight_blossom_matching"[V, E](&Graph[V, E] g, bool maxcardinality <- false) -> (f64 total_w, $list[(V, V)] pairs);
$fn: "max_weight_blossom_matching_async"[V, E](&Graph[V, E] g, bool maxcardinality, AlgoCtx ctx <- AlgoCtx::default()) -> $handle[Result[(f64, $list[(V, V)]), GraphAlgoError]];
$fn: "maximal_matching"[V, E](&Graph[V, E] g) -> $list[(V, V)];                                              # greedy maximal (1/2-approximation of maximum)
$fn: "min_weight_matching"[V, E](&Graph[V, E] g) -> Result[$list[(V, V)], GraphAlgoError];
$fn: "is_perfect_matching"[V, E](&Graph[V, E] g, &$list[(V, V)] m) -> bool;
$fn: "minimum_weight_full_matching"[U, V](&BipartiteGraph[U, V, f64] g) -> Result[$list[(U, V)], GraphAlgoError];   # rectangular assignment; ERR_GALGO_NO_PERFECT_MATCHING if infeasible
$fn: "hungarian_assignment"(&Mat[f64] cost_matrix) -> (f64 min_cost, $arr[i32] col_for_row);               # O(N^3) Kuhn-Munkres
$fn: "jonker_volgenant_lap"(&Mat[f64] cost_matrix) -> (f64 min_cost, $arr[i32] col_for_row);
$fn: "gale_shapley_stable_matching"(&$list[$list[u32]] pref_a, &$list[$list[u32]] pref_b) -> $arr[u32];
$fn: "minimum_vertex_cover_bipartite"[U, V, E](&BipartiteGraph[U, V, E] g) -> ($set[U], $set[V]);          # Konig's theorem
$fn: "maximum_independent_set_bipartite"[U, V, E](&BipartiteGraph[U, V, E] g) -> ($set[U], $set[V]);
$fn: "min_edge_cover"[V, E](&Graph[V, E] g) -> Result[$list[(V, V)], GraphAlgoError];                       # Gallai: V - max matching, needs no isolated vertex
```

`min_weight_matching` returns `ERR_GALGO_NO_PERFECT_MATCHING` when the graph has no perfect matching.

## 5.1 Flow semantics

- **Capacities** are `f64` with a `capacity_eps` of `1e-12 * max_capacity` for saturation tests; integer capacities (`u64` payloads via the `IntFlow` specialisation `dinic_max_flow_int`) avoid float drift and are exact.
- **`s == t`**, negative or `NaN` capacity, or a missing endpoint: `NetworkXUnfeasible` (`s == t`) or `ERR_GALGO_CAPACITY_INVALID`; parallel arcs are summed.
- **Min-cut recovery**: `FlowResult.min_cut_partition = (S, T)` where `S` is the set reachable from `s` in the residual graph after the final augmentation; its capacity equals `max_flow_value` (strong duality; testable).
- **Network simplex**: strongly feasible spanning-tree bases (Cunningham) prevent cycling; `sum(node_demands) != 0` is `ERR_GALGO_DEMAND_IMBALANCE`; infeasible supply/demand is `NetworkXUnfeasible`.
- **Complexities**: Edmonds-Karp `O(V E^2)`, Dinic `O(V^2 E)` (`O(E min(V^{2/3}, E^{1/2}))` unit capacity), HLPP `O(V^2 sqrt(E))` with global relabeling every `V` relabels and the gap heuristic, Boykov-Kolmogorov has no good worst case but dominates on vision grids, capacity scaling `O(E log U (E + V log V))`.
- **Bipartite matching**: `hopcroft_karp_bipartite` returns a maximum-cardinality matching, deterministic (left vertices scanned in index order).
- **Blossom**: `edmonds_blossom_general_matching` is Edmonds' blossom algorithm in the `O(V E)` formulation (each of the `<= V/2` augmentations is one `O(E)` search with union-find blossom contraction; the textbook adjacency-matrix form is `O(V^3)`; Micali-Vazirani reaches `O(E sqrt(V))`). `max_weight_blossom_matching` is the primal-dual weighted algorithm: `O(V^3)` dense (Gabow) and `O(V E log V)` with the Galil-Micali-Gabow priority-queue formulation on sparse graphs.
- **`gale_shapley_stable_matching`**: proposer-optimal; incomplete lists are allowed; output `$arr[u32]` maps each `a` to its partner index (`u32::MAX` = unmatched).

---

# 6. CENTRALITY & STRUCTURAL METRICS

```vetra
# Centrality & Structural Graph Metrics
$fn: "degree_centrality"[V, E](&Graph[V, E] g) -> $dict[V, f64];
$fn: "in_degree_centrality"[V, E](&DiGraph[V, E] g) -> $dict[V, f64];
$fn: "out_degree_centrality"[V, E](&DiGraph[V, E] g) -> $dict[V, f64];
$fn: "eigenvector_centrality"[V, E](&Graph[V, E] g, u32 max_iter <- 200u, f64 tol <- 1e-6) -> Result[$dict[V, f64], AmbiguousSolution];
$fn: "katz_centrality"[V, E](&DiGraph[V, E] g, f64 alpha <- 0.1, f64 beta <- 1.0) -> Result[$dict[V, f64], GraphAlgoError];   # alpha must be < 1/lambda_max, else ERR_GALGO_ITERATION_LIMIT
$fn: "pagerank"[V, E](&StaticCsrGraph[V, E] g, f64 damping <- 0.85, f64 tol <- 1e-6, u32 max_iter <- 100u) -> $arr[f64];
$fn: "personalized_pagerank"[V, E](&StaticCsrGraph[V, E] g, u32 seed_vid, f64 damping <- 0.85, f64 eps <- 1e-5) -> $arr[f64]; # Push-based local
$fn: "google_matrix"[V, E](&DiGraph[V, E] g, f64 alpha <- 0.85, Option[&$dict[V, f64]] personalization <- None) -> Mat[f64];
$fn: "hits_hubs_authorities"[V, E](&DiGraph[V, E] g, u32 max_iter <- 100u) -> ($dict[V, f64] hubs, $dict[V, f64] auth);
$fn: "closeness_centrality"[V, E](&Graph[V, E] g, bool wf_improved <- true) -> $dict[V, f64];
$fn: "harmonic_centrality"[V, E](&Graph[V, E] g) -> $dict[V, f64];
$fn: "brandes_betweenness_centrality"[V, E](&Graph[V, E] g, bool normalized <- true, bool parallel <- true) -> $dict[V, f64]; # O(VE) parallel
$fn: "betweenness_centrality_subset"[V, E](&Graph[V, E] g, &$list[V] sources, &$list[V] targets, bool normalized <- true) -> $dict[V, f64];
$fn: "approx_betweenness"[V, E](&Graph[V, E] g, usize k_samples, u64 seed <- 1u64) -> $dict[V, f64];                         # pivot sampling (Brandes-Pich), error O(1/sqrt(k))
$fn: "edge_betweenness_centrality"[V, E](&Graph[V, E] g, bool normalized <- true) -> $dict[(V, V), f64];
$fn: "current_flow_betweenness"[V, E](&Graph[V, E] g) -> $dict[V, f64];
$fn: "load_centrality"[V, E](&Graph[V, E] g, bool normalized <- true) -> $dict[V, f64];                                      # Newman's load (differs from betweenness on ties)
$fn: "percolation_centrality"[V, E](&Graph[V, E] g, &$dict[V, f64] percolation_state) -> $dict[V, f64];
$fn: "second_order_centrality"[V, E](&Graph[V, E] g) -> Result[$dict[V, f64], GraphAlgoError];                              # random-walk return-time std dev
$fn: "subgraph_centrality"[V, E](&Graph[V, E] g) -> $dict[V, f64];                                                          # diag(exp(A))
$fn: "communicability"[V, E](&Graph[V, E] g) -> $dict[V, $dict[V, f64]];                                                    # exp(A) entries
$fn: "voterank"[V, E](&Graph[V, E] g, Option[usize] number_of_nodes <- None) -> $list[V];                                   # influential spreaders (Zhang 2016)
$fn: "laplacian_centrality"[V, E](&Graph[V, E] g, bool normalized <- true) -> $dict[V, f64];
$fn: "group_betweenness_centrality"[V, E](&Graph[V, E] g, &$list[V] group, bool normalized <- true) -> f64;
$fn: "dispersion"[V, E](&Graph[V, E] g, Option[(V, V)] pair <- None) -> $dict[V, $dict[V, f64]];                            # Backstrom-Kleinberg
$fn: "trophic_levels"[V, E](&DiGraph[V, E] g) -> Result[$dict[V, f64], GraphAlgoError];
$fn: "clustering_coefficient"[V, E](&Graph[V, E] g) -> $dict[V, f64];
$fn: "average_clustering"[V, E](&Graph[V, E] g, bool count_zeros <- true) -> f64;
$fn: "transitivity"[V, E](&Graph[V, E] g) -> f64;
$fn: "triangles_per_vertex"[V, E](&StaticCsrGraph[V, E] g) -> $arr[u64];
$fn: "square_clustering"[V, E](&Graph[V, E] g) -> $dict[V, f64];
$fn: "assortativity_pearson"[V, E](&Graph[V, E] g) -> f64;
$fn: "attribute_assortativity"[V, E](&Graph[V, E] g, &$dict[V, u32] attr) -> f64;
$fn: "average_neighbor_degree"[V, E](&Graph[V, E] g) -> $dict[V, f64];
$fn: "rich_club_coefficient"[V, E](&Graph[V, E] g, bool normalized <- true) -> $dict[u32, f64];
$fn: "s_metric"[V, E](&Graph[V, E] g) -> f64;                                                                               # sum over edges of deg(u)deg(v)
$fn: "reciprocity"[V, E](&DiGraph[V, E] g) -> f64;
$fn: "diameter_and_radius"[V, E](&Graph[V, E] g) -> Result[DistanceMetrics[V], NetworkXUnfeasible];
$fn: "resistance_distance"[V, E](&Graph[V, E] g, Option[(V, V)] pair <- None) -> Result[$dict[V, $dict[V, f64]], GraphAlgoError];
$fn: "kemeny_constant"[V, E](&Graph[V, E] g) -> Result[f64, GraphAlgoError];
$fn: "barycenter"[V, E](&Graph[V, E] g) -> Result[$list[V], GraphAlgoError];
$fn: "wiener_index"[V, E](&Graph[V, E] g) -> f64;
$fn: "sigma_small_world"[V, E](&Graph[V, E] g, u32 niter <- 100u, u32 nrand <- 10u, u64 seed <- 1u64) -> f64;                # (C/C_r)/(L/L_r)
$fn: "omega_small_world"[V, E](&Graph[V, E] g, u32 niter <- 5u, u32 nrand <- 10u, u64 seed <- 1u64) -> f64;
$fn: "motif_counts_3"[V, E](&DiGraph[V, E] g) -> $arr[u64];                                                                  # 16 triad types (Holland-Leinhardt)
$fn: "motif_counts_4"[V, E](&Graph[V, E] g) -> $arr[u64];                                                                    # 6 connected 4-vertex graphlets
$fn: "knn_degree_correlation"[V, E](&Graph[V, E] g) -> $dict[u32, f64];                                                      # igraph knn
$fn: "dominating_set"[V, E](&Graph[V, E] g) -> $set[V];                                                                      # greedy; exact variant under np::
$fn: "is_distance_regular"[V, E](&Graph[V, E] g) -> bool;
$fn: "voronoi_cells"[V, E](&Graph[V, E] g, &$set[V] centers) -> $dict[V, $set[V]];
```

## 6.1 Numerical notes

- **Power iteration** (eigenvector, Katz, HITS, PageRank): `tol` is an `l1` norm on successive iterates; `max_iter` exhaustion returns `ERR_GALGO_ITERATION_LIMIT` in `strict` mode, otherwise the last iterate with a `W_GRAPH_NOT_CONVERGED` diagnostic. PageRank handles dangling nodes by uniform redistribution (`personalization` overrides), and `damping` outside `(0,1)` is `ERR_GALGO_PARAM_RANGE`.
- **Eigenvector centrality** on a disconnected or bipartite (periodic) graph is non-unique and returns `AmbiguousSolution` (`E8107`); `eigenvector_centrality_ctx(g, max_iter, tol, ctx)` accepts an `AlgoCtx` for deadline/`n_jobs`.
- **Betweenness**: Brandes accumulation `delta_s(v) = sum_w (sigma_sv/sigma_sw)(1 + delta_s(w))`; normalization `2/((V-1)(V-2))` undirected, `1/((V-1)(V-2))` directed. Per-source tasks are independent; results are summed in source order (deterministic) when `deterministic` is true.
- **Closeness** with `wf_improved` scales by `(reachable-1)/(V-1)` (Wasserman-Faust) so disconnected graphs are comparable.
- **`subgraph_centrality`/`communicability`** use the symmetric eigendecomposition (`O(V^3)`) or Krylov/Lanczos for sparse graphs above `V > 5000` (`expm_multiply`).
- **`current_flow_betweenness`, `resistance_distance`, `kemeny_constant`** use the Laplacian pseudo-inverse (`O(V^3)`) via `$std::linalg`; require a connected graph (`ERR_GALGO_NOT_CONNECTED`).
- **Small-world `sigma`/`omega`** rewire with degree-preserving double edge swaps (`niter * E` swaps) seeded by `seed`.
- **Triad census** returns counts in the canonical order `003, 012, 102, 021D, 021U, 021C, 111D, 111U, 030T, 030C, 201, 120D, 120U, 120C, 210, 300`.

---

# 7. COMMUNITY DETECTION, CLUSTERING & SIMILARITY

```vetra
# Community Detection & Clustering
$fn: "louvain_communities"[V, E](&Graph[V, E] g, f64 resolution <- 1.0, u64 seed <- 42u64) -> $list[$set[V]];
$fn: "louvain_partitions"[V, E](&Graph[V, E] g, f64 resolution <- 1.0, u64 seed <- 42u64) -> $list[$list[$set[V]]];          # dendrogram levels
$fn: "leiden_communities"[V, E](&StaticCsrGraph[V, E] g, f64 resolution <- 1.0, f64 gamma <- 0.01) -> ($arr[u32] labels, f64 modularity);
$fn: "girvan_newman_hierarchy"[V, E](&Graph[V, E] g, u32 target_k <- 2u) -> $list[$set[V]];
$fn: "label_propagation_communities"[V, E](&Graph[V, E] g) -> $list[$set[V]];
$fn: "asyn_label_propagation"[V, E](&Graph[V, E] g, u64 seed <- 1u64) -> $list[$set[V]];
$fn: "asyn_fluid_communities"[V, E](&Graph[V, E] g, usize k, u64 seed <- 1u64) -> Result[$list[$set[V]], GraphAlgoError];
$fn: "greedy_modularity_communities"[V, E](&Graph[V, E] g, f64 resolution <- 1.0) -> $list[$set[V]];
$fn: "infomap_communities"[V, E](&DiGraph[V, E] g, u32 num_trials <- 10u) -> (f64 codelength, $list[$set[V]]);
$fn: "markov_clustering_mcl"[V, E](&StaticCsrGraph[V, E] g, f64 inflation <- 2.0, u32 max_iter <- 50u) -> $list[$set[u32]];
$fn: "kernighan_lin_bisection"[V, E](&Graph[V, E] g, u32 max_iter <- 10u, u64 seed <- 1u64) -> ($set[V], $set[V]);
$fn: "k_clique_communities"[V, E](&Graph[V, E] g, u32 k) -> $list[$set[V]];                                                  # clique percolation (Palla)
$fn: "lukes_partitioning"[V](&RoseTree[V] t, usize max_size) -> $list[$set[V]];
$fn: "spectral_clustering_graph"[V, E](&Graph[V, E] g, usize k, u64 seed <- 1u64) -> Result[$list[$set[V]], GraphAlgoError];  # normalized Laplacian + k-means
$fn: "stochastic_block_fit"[V, E](&Graph[V, E] g, usize k, u64 seed <- 1u64) -> Result[CommunityResult[V], GraphAlgoError];   # degree-corrected SBM by variational EM
$fn: "modularity"[V, E](&Graph[V, E] g, &$list[$set[V]] communities, f64 resolution <- 1.0) -> Result[f64, GraphAlgoError];  # requires a partition (every vertex exactly once)
$fn: "partition_quality"[V, E](&Graph[V, E] g, &$list[$set[V]] communities) -> Result[(f64 coverage, f64 performance), GraphAlgoError];
$fn: "quotient_graph"[V, E](&Graph[V, E] g, &$list[$set[V]] blocks) -> Graph[u32, f64];
$fn: "is_partition"[V, E](&Graph[V, E] g, &$list[$set[V]] communities) -> bool;
$fn: "simrank_similarity"[V, E](&DiGraph[V, E] g, Option[(V, V)] pair <- None, f64 importance <- 0.9, u32 max_iter <- 100u, f64 tol <- 1e-4) -> $dict[V, $dict[V, f64]];
$fn: "panther_similarity"[V, E](&Graph[V, E] g, &V source, u32 path_length <- 5u, f64 c <- 0.5, f64 eps <- 0.1, u64 seed <- 1u64) -> $dict[V, f64];
```

| Method | Objective | Complexity | Determinism / notes |
| :--- | :--- | :--- | :--- |
| Louvain | local moving + aggregation maximizing modularity `Q = 1/2m sum (A_ij - gamma k_i k_j / 2m) delta(c_i, c_j)` | `O(E)` per level, `O(E log V)` typical | seed fixes node visit order; levels returned by `louvain_partitions` |
| Leiden | adds refinement so communities are connected (guarantee Louvain lacks) | `O(E)` per iteration | `gamma` = refinement randomness `theta`; CSR input only |
| Girvan-Newman | remove max edge betweenness repeatedly | `O(E^2 V)` | deterministic; stops at `target_k` components |
| LPA / async LPA | label majority vote; synchronous variant can oscillate on bipartite graphs, async variant converges | `O(E)` per sweep | seed fixes visit order |
| Infomap | minimise map-equation codelength `L(M)` with two-level core algorithm | `O(E log V)` | `num_trials` restarts, best codelength wins |
| MCL | alternate expansion (`M^2`) and inflation (`M^r`) on the column-stochastic matrix | `O(V k^2)` with pruning | `inflation` in `(1, 5]` controls granularity |
| `modularity` | exact `Q` for a given partition | `O(V + E)` | not a partition (overlap/missing) => `ERR_GALGO_INVALID_ARGUMENT` |
| Kernighan-Lin | pairwise swap improvement of a balanced bisection | `O(V^2 log V)` per pass | |
| Clique percolation | communities = unions of adjacent `k`-cliques | exponential worst case | deadline applies |
| SimRank | `s(a,b) = C / (|I(a)||I(b)|) sum s(i,j)` | `O(max_iter * V^2 d^2)` | memory `O(V^2)`; `pair` mode computes one value by random walks |

---

# 8. COLORING, CLIQUES, PLANARITY, ISOMORPHISM, EULERIAN/HAMILTONIAN, TSP & LINK PREDICTION

```vetra
# Coloring
$fn: "greedy_coloring"[V, E](&Graph[V, E] g, ColoringStrategy strategy <- ColoringStrategy::Dsatur) -> (u32 chromatic_num_ub, $dict[V, u32] colors);
$fn: "equitable_color"[V, E](&Graph[V, E] g, u32 num_colors) -> Result[$dict[V, u32], GraphAlgoError];                        # Hajnal-Szemeredi; needs num_colors > max degree
$fn: "chromatic_number_exact"[V, E](&Graph[V, E] g) -> Result[u32, GraphAlgoError];                                          # DSATUR branch-and-bound; ERR_GALGO_SIZE_LIMIT for V > 64 unless deadline set
$fn: "edge_coloring_vizing"[V, E](&Graph[V, E] g) -> Result[$dict[(V, V), u32], GraphAlgoError];                             # <= max_degree + 1 colors

# Planarity
$fn: "boyer_myrvold_planarity"[V, E](&Graph[V, E] g) -> Result[PlanarityResult[V], NonPlanarGraphError]; # O(V) linear planarity + Kuratowski witness
$fn: "is_planar"[V, E](&Graph[V, E] g) -> bool;
$fn: "planar_canonical_ordering"[V, E](&Graph[V, E] g) -> Result[$list[V], GraphAlgoError];                                  # de Fraysseix-Pach-Pollack; ERR_GALGO_PLANAR_REQUIRED if non-planar
$fn: "make_maximal_planar"[V, E](&Graph[V, E] g) -> Result[Graph[V, E], GraphAlgoError];
$fn: "straight_line_drawing"[V, E](&Graph[V, E] g) -> Result[Layout2D[V], GraphAlgoError];                                    # grid drawing (FPP) in (2V-4) x (V-2)
$fn: "is_bipartite"[V, E](&Graph[V, E] g) -> bool;
$fn: "bipartite_sets"[V, E](&Graph[V, E] g) -> Result[($set[V], $set[V]), GraphAlgoError];                                   # ERR_GALGO_NOT_BIPARTITE if odd cycle

# Isomorphism & structural similarity
$fn: "vf2_are_isomorphic"[V1, V2, E](&Graph[V1, E] g1, &Graph[V2, E] g2) -> bool;
$fn: "vf2pp_isomorphism"[V1, V2, E](&Graph[V1, E] g1, &Graph[V2, E] g2) -> Option[$dict[V1, V2]];                           # VF2++ ordering + cut rules, mapping witness
$fn: "could_be_isomorphic"[V1, V2, E](&Graph[V1, E] g1, &Graph[V2, E] g2) -> bool;                                          # O(V + E) degree/triangle invariants (necessary condition)
$fn: "vf2_subgraph_isomorphisms"[V1, V2, E](&Graph[V1, E] host, &Graph[V2, E] pattern) -> $list[$dict[V1, V2]];
$fn: "vf2_induced_subgraph_isomorphisms"[V1, V2, E](&Graph[V1, E] host, &Graph[V2, E] pattern) -> $list[$dict[V1, V2]];
$fn: "ismags_isomorphisms"[V1, V2, E](&Graph[V1, E] host, &Graph[V2, E] pattern) -> $list[$dict[V1, V2]];                    # symmetry-breaking subgraph isomorphism
$fn: "tree_isomorphism"[V1, V2, E](&Graph[V1, E] t1, &Graph[V2, E] t2) -> Result[bool, GraphAlgoError];                      # AHU, O(V)
$fn: "bliss_canonical_labeling"[V, E](&Graph[V, E] g) -> ($list[V] canon_perm, u128 canon_hash);
$fn: "automorphism_group_generators"[V, E](&Graph[V, E] g) -> ($list[$list[u32]] generators, u128 group_order_log2_x16);
$fn: "weisfeiler_lehman_graph_hash"[V, E](&Graph[V, E] g, u32 iterations <- 3u) -> u128;
$fn: "weisfeiler_lehman_subgraph_hashes"[V, E](&Graph[V, E] g, u32 iterations <- 3u) -> $dict[V, $list[u128]];
$fn: "graph_edit_distance"[V, E](&Graph[V, E] g1, &Graph[V, E] g2, f64 timeout_s <- 5.0) -> f64;
$fn: "optimize_graph_edit_distance"[V, E](&Graph[V, E] g1, &Graph[V, E] g2) -> $iter[f64];                                  # anytime, monotonically improving upper bounds

# Cliques, independent sets, vertex cover, dominating sets
$fn: "bron_kerbosch_max_cliques"[V, E](&Graph[V, E] g) -> $list[$set[V]];
$fn: "max_weight_clique"[V, E](&Graph[V, E] g, &$dict[V, f64] node_weight) -> ($set[V], f64);
$fn: "graph_clique_number"[V, E](&Graph[V, E] g) -> u32;
$fn: "maximal_independent_set"[V, E](&Graph[V, E] g, u64 seed <- 1u64) -> $set[V];
$fn: "approx_max_clique"[V, E](&Graph[V, E] g) -> $set[V];                                                                   # Boppana-Halldorsson
$fn: "approx_min_vertex_cover"[V, E](&Graph[V, E] g) -> $set[V];                                                             # maximal-matching 2-approx
$fn: "approx_max_cut"[V, E](&Graph[V, E] g, u64 seed <- 1u64) -> (f64 cut, $set[V] side);                                    # local search 1/2-approx; greedy
$fn: "min_weighted_dominating_set"[V, E](&Graph[V, E] g) -> $set[V];                                                         # ln(V) approximation

# Eulerian & Hamiltonian
$fn: "is_eulerian"[V, E](&Graph[V, E] g) -> bool;
$fn: "has_eulerian_path"[V, E](&Graph[V, E] g, Option[&V] source <- None) -> bool;
$fn: "eulerize"[V, E](&Graph[V, E] g) -> Graph[V, E];                                                                        # duplicate edges via min-weight perfect matching of odd vertices
$fn: "hierholzer_eulerian_circuit"[V, E](&Graph[V, E] g, Option[V] source <- None) -> Result[$list[(V, V)], NetworkXUnfeasible];
$fn: "hierholzer_eulerian_path"[V, E](&Graph[V, E] g, Option[V] source <- None) -> Result[$list[(V, V)], NetworkXUnfeasible];
$fn: "chinese_postman_tour"[V, E](&Graph[V, E] g) -> Result[(f64 tour_weight, $list[V] walk), NetworkXUnfeasible];
$fn: "hamiltonian_path_exact"[V, E](&Graph[V, E] g) -> Result[Option[$list[V]], GraphAlgoError];                             # bitmask DP, V <= 24
$fn: "hamiltonian_path_tournament"[V, E](&DiGraph[V, E] tournament) -> Result[$list[V], GraphAlgoError];                      # O(V log V) insertion; always exists

# TSP & approximations
$fn: "held_karp_exact_tsp"(&Mat[f64] dist_mat) -> Result[(f64 tour_len, $list[u32] tour), GraphAlgoError]; # O(n^2 2^n) bitmask DP; n <= 24
$fn: "christofides_tsp"[V, E](&Graph[V, E] metric_complete_g) -> Result[(f64 tour_len, $list[V] tour), GraphAlgoError]; # 1.5-approximation
$fn: "double_tree_tsp"[V, E](&Graph[V, E] metric_complete_g) -> Result[(f64 tour_len, $list[V] tour), GraphAlgoError];       # 2-approximation (Boost metric_tsp_approx)
$fn: "greedy_tsp"[V, E](&Graph[V, E] g, Option[V] source <- None) -> (f64 tour_len, $list[V] tour);
$fn: "simulated_annealing_tsp"[V, E](&Graph[V, E] g, &$list[V] init_tour, u64 seed <- 1u64, u32 max_iter <- 100000u) -> (f64, $list[V]);
$fn: "threshold_accepting_tsp"[V, E](&Graph[V, E] g, &$list[V] init_tour, u64 seed <- 1u64, u32 max_iter <- 100000u) -> (f64, $list[V]);
$fn: "two_opt_improve"[V, E](&Graph[V, E] g, &$list[V] tour, u32 max_passes <- 50u) -> (f64, $list[V]);
$fn: "lin_kernighan_tsp"[V, E](&Graph[V, E] g, &$list[V] init_tour, u64 seed <- 1u64, u32 max_iter <- 1000u) -> (f64, $list[V]);   # Or-opt + 2-opt + 3-opt-or2h moves

# Link prediction (also in $std::graph::algo::linkpred)
$fn: "jaccard_link_prediction"[V, E](&Graph[V, E] g, &$list[(V, V)] pairs) -> $list[(V, V, f64)];
$fn: "adamic_adar_index"[V, E](&Graph[V, E] g, &$list[(V, V)] pairs) -> $list[(V, V, f64)];
$fn: "resource_allocation_index"[V, E](&Graph[V, E] g, &$list[(V, V)] pairs) -> $list[(V, V, f64)];
$fn: "preferential_attachment_index"[V, E](&Graph[V, E] g, &$list[(V, V)] pairs) -> $list[(V, V, f64)];
$fn: "common_neighbor_centrality"[V, E](&Graph[V, E] g, &$list[(V, V)] pairs, f64 alpha <- 0.8) -> $list[(V, V, f64)];
$fn: "within_inter_cluster"[V, E](&Graph[V, E] g, &$list[(V, V)] pairs, &$dict[V, u32] community, f64 delta <- 0.001) -> $list[(V, V, f64)];
$fn: "common_neighbors_sh"[V, E](&Graph[V, E] g, &$list[(V, V)] pairs, &$dict[V, u32] community) -> $list[(V, V, f64)];      # Soundarajan-Hopcroft
$fn: "ra_index_sh"[V, E](&Graph[V, E] g, &$list[(V, V)] pairs, &$dict[V, u32] community) -> $list[(V, V, f64)];
```

## 8.1 Semantics (selected)

- **Planarity**: Boyer-Myrvold with the PQ-free implementation (vertex addition, short-circuiting); returns a rotation-system embedding or a Kuratowski subdivision (`K_5` or `K_{3,3}`) as witness; self-loops and parallel edges are ignored. `planar_canonical_ordering` + `straight_line_drawing` realise the FPP shift algorithm for triangulated graphs after `make_maximal_planar`.
- **`vf2pp_isomorphism`**: node ordering by rarest-label-first/BFS with the VF2++ feasibility cuts; worst case exponential, typical near-linear on non-regular graphs; `could_be_isomorphic` is a fast necessary test (sorted degree sequence, triangle counts, clique counts) used as a pre-filter.
- **`bliss_canonical_labeling`**: partition refinement + search tree with automorphism pruning; `canon_hash` is invariant (equal for isomorphic graphs) and collision resistance is that of a 128-bit hash (use the permutation to confirm).
- **`graph_edit_distance`**: exact A* over the edit-path search space with a bipartite LSAP lower bound; costs default `1` per node/edge insert/delete/substitute (custom costs via `GedCosts` struct in `ged_with_costs`); returns the best bound found when `timeout_s` expires (an *anytime* algorithm; the exact value is returned if the search completes), never an error.
- **Exact NP-hard solvers** guard on size: `held_karp_exact_tsp` `n <= 24` (memory `n 2^n * 8 B` = 3 GiB at `n = 24`; guard `ERR_GALGO_SIZE_LIMIT`), `hamiltonian_path_exact` `V <= 24`, `chromatic_number_exact` `V <= 64` or a deadline.
- **Christofides**: requires a complete graph satisfying the triangle inequality (checked `O(V^3)` in strict mode, `ERR_GALGO_NOT_METRIC`); MST + minimum-weight perfect matching on odd-degree vertices + Euler tour + shortcutting; ratio `1.5`.
- **Eulerian** tests follow undirected (all degrees even, connected edge set) and directed (in = out) rules; `hierholzer` is `O(E)` iterative.
- **Link-prediction scores**: Jaccard `|N(u)∩N(v)| / |N(u)∪N(v)|`, Adamic-Adar `sum_{w in N(u)∩N(v)} 1/ln(deg(w))` (degree-1 common neighbors skipped), resource allocation `sum 1/deg(w)`, preferential attachment `deg(u) deg(v)`; pairs already adjacent are scored normally (the caller filters).

---

# 9. GENERATORS & GRAPH OPERATORS

```vetra
# Synthetic & Classic Generators ($std::graph::gen)
$fn: "erdos_renyi_gnp"(u64 n, f64 p, bool directed <- false, u64 seed <- 1u64) -> Result[Graph[u64, f64], GraphAlgoError];   # geometric skipping (Batagelj-Brandes), O(V + E)
$fn: "gnm_random_graph"(u64 n, u64 m, bool directed <- false, u64 seed <- 1u64) -> Result[Graph[u64, f64], GraphAlgoError];
$fn: "barabasi_albert_graph"(u64 n, u64 m_attach, u64 seed <- 1u64) -> Result[Graph[u64, f64], GraphAlgoError];
$fn: "powerlaw_cluster_graph"(u64 n, u64 m_attach, f64 p_triangle, u64 seed <- 1u64) -> Result[Graph[u64, f64], GraphAlgoError];   # Holme-Kim
$fn: "watts_strogatz_graph"(u64 n, u64 k_ring, f64 p_rewire, u64 seed <- 1u64) -> Result[Graph[u64, f64], GraphAlgoError];
$fn: "stochastic_block_model"(&$list[u64] sizes, &Mat[f64] p_matrix, u64 seed <- 1u64) -> Result[Graph[u64, f64], GraphAlgoError];
$fn: "planted_partition_graph"(u32 l, u64 k, f64 p_in, f64 p_out, u64 seed <- 1u64) -> Result[Graph[u64, f64], GraphAlgoError];
$fn: "random_regular_graph"(u32 d, u64 n, u64 seed <- 1u64) -> Result[Graph[u64, f64], GraphAlgoError];
$fn: "configuration_model"(&$arr[u32] degree_sequence, u64 seed <- 1u64) -> Result[MultiGraph[u64, u64, f64], GraphAlgoError];   # ERR_GALGO_NOT_GRAPHICAL if sum odd
$fn: "havel_hakimi_graph"(&$arr[u32] degree_sequence) -> Result[Graph[u64, f64], GraphAlgoError];                          # deterministic realization of a graphical sequence
$fn: "is_graphical"(&$arr[u32] degree_sequence, str method <- "eg") -> bool;                                               # "eg" Erdos-Gallai | "hh" Havel-Hakimi
$fn: "expected_degree_graph"(&$arr[f64] w, u64 seed <- 1u64) -> Graph[u64, f64];                                           # Chung-Lu
$fn: "random_geometric_graph"(u64 n, f64 radius, u32 dim <- 2u, u64 seed <- 1u64) -> Result[Graph[u64, f64], GraphAlgoError];   # k-d tree range queries, O(n log n + E)
$fn: "rmat_graph"(u32 scale, u64 edge_factor, f64 a <- 0.57, f64 b <- 0.19, f64 c <- 0.19, u64 seed <- 1u64) -> Result[Graph[u64, f64], GraphAlgoError];   # Graph500 Kronecker/R-MAT
$fn: "lfr_benchmark_graph"(u64 n, f64 tau1, f64 tau2, f64 mu, Option[f64] average_degree <- None, u64 seed <- 1u64) -> Result[(Graph[u64, f64], $list[$set[u64]]), GraphAlgoError];
$fn: "random_k_out_graph"(u64 n, u32 k, f64 alpha, bool self_loops <- false, u64 seed <- 1u64) -> DiGraph[u64, f64];
$fn: "duplication_divergence_graph"(u64 n, f64 p, u64 seed <- 1u64) -> Result[Graph[u64, f64], GraphAlgoError];
$fn: "complete_graph"(u64 n) -> Graph[u64, f64];
$fn: "complete_bipartite_graph"(u64 n1, u64 n2) -> Graph[u64, f64];
$fn: "path_graph"(u64 n) -> Graph[u64, f64];
$fn: "cycle_graph"(u64 n) -> Graph[u64, f64];
$fn: "star_graph"(u64 n) -> Graph[u64, f64];
$fn: "wheel_graph"(u64 n) -> Graph[u64, f64];
$fn: "ladder_graph"(u64 n) -> Graph[u64, f64];
$fn: "barbell_graph"(u64 m1, u64 m2) -> Graph[u64, f64];
$fn: "lollipop_graph"(u64 m, u64 n) -> Graph[u64, f64];
$fn: "turan_graph"(u64 n, u32 r) -> Graph[u64, f64];
$fn: "grid_2d_graph"(u32 rows, u32 cols, bool periodic <- false) -> Graph[(u32, u32), f64];
$fn: "hypercube_graph"(u32 dim_d) -> Graph[u64, f64];
$fn: "petersen_graph"() -> Graph[u64, f64];
$fn: "karate_club_graph"() -> Graph[u64, f64];
$fn: "les_miserables_graph"() -> Graph[str, f64];
$fn: "florentine_families_graph"() -> Graph[str, f64];
$fn: "balanced_tree"(u32 branching_r, u32 height_h) -> Graph[u64, f64];
$fn: "random_labeled_tree"(u64 n, u64 seed <- 1u64) -> Graph[u64, f64]; # Uniform via random Prufer code O(n)
$fn: "prufer_encode"(&Graph[u64, f64] tree) -> Result[$arr[u64], GraphAlgoError];
$fn: "prufer_decode"(&$arr[u64] code) -> Result[Graph[u64, f64], GraphAlgoError];

# Operators ($std::graph::ops)
$fn: "graph_union"[V, E](&Graph[V, E] a, &Graph[V, E] b, bool rename <- false) -> Result[Graph[V, E], GraphAlgoError];        # rename = disjoint union (prefixes "a:"/"b:" in string-keyed graphs)
$fn: "compose"[V, E](&Graph[V, E] a, &Graph[V, E] b) -> Graph[V, E];
$fn: "complement"[V, E](&Graph[V, E] g) -> Graph[V, E];
$fn: "cartesian_product"[V1, V2, E](&Graph[V1, E] g, &Graph[V2, E] h) -> Graph[(V1, V2), E];
$fn: "tensor_product"[V1, V2, E](&Graph[V1, E] g, &Graph[V2, E] h) -> Graph[(V1, V2), E];
$fn: "strong_product"[V1, V2, E](&Graph[V1, E] g, &Graph[V2, E] h) -> Graph[(V1, V2), E];
$fn: "lexicographic_product"[V1, V2, E](&Graph[V1, E] g, &Graph[V2, E] h) -> Graph[(V1, V2), E];
$fn: "line_graph"[V, E](&Graph[V, E] g) -> Graph[(V, V), E];
$fn: "graph_power"[V, E](&Graph[V, E] g, u32 k) -> Graph[V, E];
$fn: "ego_graph"[V, E](&Graph[V, E] g, &V center, u32 radius <- 1u, bool undirected <- false) -> Result[Graph[V, E], NodeNotFound];
$fn: "induced_subgraph"[V, E](&Graph[V, E] g, &$set[V] nodes) -> Graph[V, E];
$fn: "contract_nodes"[V, E](&Graph[V, E] g, &$list[V] nodes, V into) -> Result[Graph[V, E], NodeNotFound];
$fn: "relabel_nodes"[V1, V2, E](&Graph[V1, E] g, &$dict[V1, V2] mapping) -> Result[Graph[V2, E], GraphAlgoError];            # mapping must be injective on touched nodes
$fn: "convert_to_integer_labels"[V, E](&Graph[V, E] g, str ordering <- "default") -> (Graph[u64, E], $dict[V, u64]);
$fn: "rewire_double_edge_swap"[V, E](mut &Graph[V, E] g, u64 nswap, u64 max_tries, u64 seed <- 1u64) -> Result[u64, GraphAlgoError];   # degree-preserving randomization (in place; returns swaps done)
```

## 9.1 Generator contracts

| Generator | Model / parameters | Properties | Guards |
| :--- | :--- | :--- | :--- |
| `erdos_renyi_gnp` | each pair independently with probability `p` | expected edges `p n(n-1)/2` | `p` outside `[0,1]` => `ERR_GALGO_PARAM_RANGE` |
| `gnm_random_graph` | uniform among graphs with exactly `m` edges | | `m > n(n-1)/2` => `ERR_GALGO_PARAM_RANGE` |
| `barabasi_albert_graph` | preferential attachment, `m_attach` edges per new node, seeded with a star of `m_attach+1` nodes | degree tail `~ k^-3` | `m_attach < 1 or >= n` |
| `watts_strogatz_graph` | ring lattice with `k_ring` neighbors, rewire prob `p_rewire` | small-world | `k_ring` even, `k_ring < n` |
| `configuration_model` | stub matching of the degree sequence | may contain self-loops/multi-edges (returns `MultiGraph`) | sum of degrees odd => `ERR_GALGO_NOT_GRAPHICAL` |
| `havel_hakimi_graph` / `is_graphical` | Erdos-Gallai: for all `k`, `sum_{i<=k} d_i <= k(k-1) + sum_{i>k} min(d_i, k)` | deterministic | non-graphical => `ERR_GALGO_NOT_GRAPHICAL` |
| `rmat_graph` | recursive quadrant probabilities `(a,b,c,1-a-b-c)`, `2^scale` vertices, `edge_factor * 2^scale` edges | Graph500 | `a+b+c > 1` => `ERR_GALGO_PARAM_RANGE`; async variant `rmat_graph_async` for `scale >= 26` |
| `lfr_benchmark_graph` | power-law degrees (`tau1`) and community sizes (`tau2`), mixing `mu` | ground-truth communities returned | infeasible parameters => `ERR_GALGO_INVALID_ARGUMENT` |
| `random_labeled_tree` | uniform over `n^{n-2}` labeled trees via Prufer | | `n < 2` returns trivial tree |

Every random generator is `COMPUTE` with a seed default of `1`; with equal `(params, seed)` the edge set is identical on every platform; adjacency iteration order of the produced graph is vertex-id order.

---

# 10. LAYOUT (`$std::graph::layout`)

```vetra
$struct: SpringConfig { $var: iterations: u32 <- 50u; $var: k: Option[f64] <- None; $var: temperature: f64 <- 0.1; $var: seed: u64 <- 1u64; $var: fixed: $set[u64]; }
$struct: ForceAtlas2Config { $var: iterations: u32 <- 100u; $var: gravity: f64 <- 1.0; $var: scaling_ratio: f64 <- 2.0; $var: lin_log_mode: bool <- false; $var: barnes_hut_theta: f64 <- 1.2; $var: seed: u64 <- 1u64; }

$fn: "circular_layout"[V, E](&Graph[V, E] g, f64 scale <- 1.0) -> Layout2D[V];
$fn: "shell_layout"[V, E](&Graph[V, E] g, &$list[$list[V]] shells) -> Result[Layout2D[V], GraphAlgoError];
$fn: "bipartite_layout"[V, E](&Graph[V, E] g, &$set[V] left_nodes) -> Result[Layout2D[V], GraphAlgoError];
$fn: "random_layout"[V, E](&Graph[V, E] g, u64 seed <- 1u64) -> Layout2D[V];
$fn: "spring_layout"[V, E](&Graph[V, E] g, &SpringConfig cfg) -> Result[Layout2D[V], GraphAlgoError];                         # Fruchterman-Reingold, grid-bucketed repulsion O(V) per iteration when V > 700
$fn: "spring_layout_async"[V, E](&Graph[V, E] g, &SpringConfig cfg, AlgoCtx ctx <- AlgoCtx::default()) -> $handle[Result[Layout2D[V], GraphAlgoError]];
$fn: "kamada_kawai_layout"[V, E](&Graph[V, E] g, u32 max_iter <- 1000u, f64 tol <- 1e-4) -> Result[Layout2D[V], GraphAlgoError];   # stress majorization on all-pairs distances, O(V^2) memory
$fn: "forceatlas2_layout"[V, E](&Graph[V, E] g, &ForceAtlas2Config cfg) -> Result[Layout2D[V], GraphAlgoError];            # Barnes-Hut approximated repulsion, O(V log V) per iteration
$fn: "spectral_layout"[V, E](&Graph[V, E] g, u32 dim <- 2u) -> Result[Layout2D[V], GraphAlgoError];                          # Fiedler vectors of the Laplacian; ERR_GALGO_NOT_CONNECTED if disconnected
$fn: "sugiyama_layout"[V, E](&DiGraph[V, E] g, f64 layer_sep <- 1.0, f64 node_sep <- 1.0) -> Layout2D[V];                    # layered: cycle removal (feedback arc set), longest-path ranking, barycenter crossing reduction, Brandes-Kopf coordinates
$fn: "reingold_tilford_layout"[V](&RoseTree[V] tree, f64 sep <- 1.0) -> Layout2D[u32];                                         # tidy tree
$fn: "radial_tree_layout"[V](&RoseTree[V] tree) -> Layout2D[u32];
$fn: "tutte_planar_layout"[V, E](&Graph[V, E] g) -> Result[Layout2D[V], GraphAlgoError];                                      # barycentric embedding of a 3-connected planar graph, ERR_GALGO_PLANAR_REQUIRED otherwise
$fn: "layout_stress"[V, E](&Graph[V, E] g, &Layout2D[V] layout) -> f64;                                                       # sum w_ij (|x_i - x_j| - d_ij)^2
```

- `sugiyama_layout` is the same algorithm family the flowchart renderer uses (see [`std-flowchart-library.md`](../core/std-flowchart-library.md) `LayoutEngine::Auto`, and the dagre/ELK modes it emulates); `FlowchartGraph::to_svg` calls it for DAG-shaped inputs, so graph-library and flowchart-library layouts agree coordinate-for-coordinate when the same `AlgoCtx.seed` and separations are used.
- Force-directed layouts require finite weights; a simulation that produces `NaN`/`Inf` (e.g. coincident nodes with zero repulsion distance) is repaired by a deterministic `1e-6` jitter first and raises `ERR_GALGO_LAYOUT_DIVERGED` only if the second attempt also diverges.
- Output coordinates are normalised to the unit square (`[-1, 1]^2` for `circular`); `Layout2D::stress` and `iterations` report convergence.
- Rendering of the resulting positions is the job of [`std-graphics-library.md`](../graphics-flow/std-graphics-library.md) / `FlowchartGraph::to_svg`; this module only computes coordinates (`COMPUTE`).

---

# 11. FORMAL STATE MACHINE (`$stmac`): GRAPH ALGORITHM EXECUTION (`graph_algorithm_execution_fsm`)

```vetra
$struct: $state_algo_idle              { $id: 0; str algo_name; }
$struct: $state_algo_validating_graph  { $id: 1; bool is_directed; bool has_negative_weights; }
$struct: $state_algo_csr_materializing { $id: 2; u64 csr_bytes; bool tier0_frontier_pinned; }
$struct: $state_algo_relaxing_flowing  { $id: 3; u64 iterations; u64 active_frontier_size; }
$struct: $state_algo_converged         { $id: 4; u64 elapsed_ns; f64 objective_val; }
$struct: $state_algo_unfeasible_abort  { $id: 5; str error_id; str detail; }
$struct: $state_algo_timed_out         { $id: 6; u64 elapsed_ns; f64 best_bound; }

$stmac: ($name <- "graph_algorithm_execution_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_algo_idle;

    $transition: ($from <- &$state_algo_idle,              $to <- &$state_algo_validating_graph,  $guard <- (algo_invoked == true))          { $current_state <- &$state_algo_validating_graph; }
    $transition: ($from <- &$state_algo_validating_graph,  $to <- &$state_algo_csr_materializing, $guard <- (preconditions_ok == true))      { $current_state <- &$state_algo_csr_materializing; }
    $transition: ($from <- &$state_algo_validating_graph,  $to <- &$state_algo_unfeasible_abort,  $guard <- (precondition_failed == true))   { $current_state <- &$state_algo_unfeasible_abort; }
    $transition: ($from <- &$state_algo_csr_materializing, $to <- &$state_algo_relaxing_flowing,  $guard <- (csr_ready == true))             { $current_state <- &$state_algo_relaxing_flowing; }
    $transition: ($from <- &$state_algo_relaxing_flowing,  $to <- &$state_algo_converged,         $guard <- (convergence_or_sink_done == true)) { $current_state <- &$state_algo_converged; }
    $transition: ($from <- &$state_algo_relaxing_flowing,  $to <- &$state_algo_unfeasible_abort,  $guard <- (negative_cycle_or_unfeasible == true)) { $current_state <- &$state_algo_unfeasible_abort; }
    $transition: ($from <- &$state_algo_relaxing_flowing,  $to <- &$state_algo_timed_out,         $guard <- (deadline_expired == true))       { $current_state <- &$state_algo_timed_out; }
}
```

A cancelled `*_async` handle returns the machine to `$state_algo_idle` without visiting an abort state. `$state_algo_timed_out` carries the best bound for anytime algorithms (`graph_edit_distance`, local-search TSP); exact solvers map it to `ERR_GALGO_TIMEOUT`.

---

# 12. COMPLETE EXPORT DECLARATIONS (`$export`) & WORKED EXAMPLE

```vetra
$export: {
    $enum:   { DfsEdgeKind, ColoringStrategy, CentralityNorm, LayoutKind, GraphAlgoError },
    $struct: { TraversalOrderResult, ShortestPathResult, MstResult, FlowResult, PlanarityResult, CommunityResult, DistanceMetrics, ConnectivityCertificate, Layout2D, Layout3D, AlgoCtx, SpringConfig, ForceAtlas2Config,
               $state_algo_idle, $state_algo_validating_graph, $state_algo_csr_materializing, $state_algo_relaxing_flowing, $state_algo_converged, $state_algo_unfeasible_abort, $state_algo_timed_out },
    $obj:    { ContractionHierarchies, AltLandmarkIndex },
    $fn:     {
        bfs_edges, dfs_edges, bidirectional_bfs, iterative_deepening_dfs, beam_search_graph, lex_bfs, bfs_layers, bfs_tree, dfs_preorder, dfs_postorder, edge_bfs, edge_dfs,
        reachable_from, has_path, ancestors, descendants, is_connected, number_connected_components,
        dijkstra_path, dijkstra_bidirectional, dijkstra_sssp, multi_source_dijkstra, a_star_path, zero_one_bfs, dial_bucket_shortest_path, delta_stepping, bellman_ford_path, goldberg_radzik,
        spfa_shortest_paths, find_negative_cycle, negative_edge_cycle, floyd_warshall, johnson_apsp, dag_longest_path, dag_shortest_paths, yen_k_shortest_paths, eppstein_k_shortest_paths,
        all_shortest_paths, shortest_simple_paths, constrained_shortest_path, all_pairs_hop_distances, negative_cycle_ratio, eccentricity,
        kruskal_mst, prim_mst, boruvka_mst, maximum_spanning_tree, edmonds_chu_liu_directed_mst, minimum_spanning_edges, partition_spanning_tree, number_of_spanning_trees, random_spanning_tree, steiner_tree, min_cost_arborescence_forest,
        topological_sort_kahn, lexicographical_topological_sort, topological_generations, all_topological_sorts, is_directed_acyclic_graph, find_cycle, johnson_simple_cycles, chordless_cycles,
        minimum_cycle_basis, cycle_basis, girth, feedback_arc_set, transitive_closure, transitive_reduction, condensation, antichains, dag_width, dag_to_branching,
        connected_components, weakly_connected_components, tarjan_scc, kosaraju_scc, attracting_components, biconnected_components, is_biconnected, articulation_points, bridges, local_bridges, chain_decomposition,
        two_edge_connected_components, block_cut_tree, spqr_tree_decomposition, k_core, k_truss, core_number, k_edge_components, k_components, node_connectivity, edge_connectivity, minimum_node_cut, minimum_edge_cut,
        stoer_wagner_global_min_cut, karger_stein_min_cut, gomory_hu_cut_tree, lengauer_tarjan_dominator_tree, dominance_frontiers, chordal_max_cardinality_search, treewidth_min_fill, treewidth_min_degree,
        complete_to_chordal_graph, cuthill_mckee_ordering, bandwidth,
        edmonds_karp, dinic_max_flow, push_relabel_hlpp, boykov_kolmogorov_max_flow, shortest_augmenting_path, preflow_push, maximum_flow_min_cut, minimum_cut_value, build_residual_network,
        min_cost_max_flow_ssp, capacity_scaling, network_simplex_min_cost_flow, cost_of_flow, cycle_canceling_min_cost_flow, circulation_feasible, edge_disjoint_paths, node_disjoint_paths, min_cost_flow_decompose,
        hopcroft_karp_bipartite, edmonds_blossom_general_matching, max_weight_blossom_matching, maximal_matching, min_weight_matching, is_perfect_matching, minimum_weight_full_matching, hungarian_assignment,
        jonker_volgenant_lap, gale_shapley_stable_matching, minimum_vertex_cover_bipartite, maximum_independent_set_bipartite, min_edge_cover,
        degree_centrality, in_degree_centrality, out_degree_centrality, eigenvector_centrality, katz_centrality, pagerank, personalized_pagerank, google_matrix, hits_hubs_authorities, closeness_centrality,
        harmonic_centrality, brandes_betweenness_centrality, betweenness_centrality_subset, approx_betweenness, edge_betweenness_centrality, current_flow_betweenness, load_centrality, percolation_centrality,
        second_order_centrality, subgraph_centrality, communicability, voterank, laplacian_centrality, group_betweenness_centrality, dispersion, trophic_levels, clustering_coefficient, average_clustering,
        transitivity, triangles_per_vertex, square_clustering, assortativity_pearson, attribute_assortativity, average_neighbor_degree, rich_club_coefficient, s_metric, reciprocity, diameter_and_radius,
        resistance_distance, kemeny_constant, barycenter, wiener_index, sigma_small_world, omega_small_world, motif_counts_3, motif_counts_4, knn_degree_correlation, dominating_set, is_distance_regular, voronoi_cells,
        louvain_communities, louvain_partitions, leiden_communities, girvan_newman_hierarchy, label_propagation_communities, asyn_label_propagation, asyn_fluid_communities, greedy_modularity_communities,
        infomap_communities, markov_clustering_mcl, kernighan_lin_bisection, k_clique_communities, lukes_partitioning, spectral_clustering_graph, stochastic_block_fit, modularity, partition_quality,
        quotient_graph, is_partition, simrank_similarity, panther_similarity,
        greedy_coloring, equitable_color, chromatic_number_exact, edge_coloring_vizing, boyer_myrvold_planarity, is_planar, planar_canonical_ordering, make_maximal_planar, straight_line_drawing, is_bipartite, bipartite_sets,
        vf2_are_isomorphic, vf2pp_isomorphism, could_be_isomorphic, vf2_subgraph_isomorphisms, vf2_induced_subgraph_isomorphisms, ismags_isomorphisms, tree_isomorphism, bliss_canonical_labeling,
        automorphism_group_generators, weisfeiler_lehman_graph_hash, weisfeiler_lehman_subgraph_hashes, graph_edit_distance, optimize_graph_edit_distance,
        bron_kerbosch_max_cliques, max_weight_clique, graph_clique_number, maximal_independent_set, approx_max_clique, approx_min_vertex_cover, approx_max_cut, min_weighted_dominating_set,
        is_eulerian, has_eulerian_path, eulerize, hierholzer_eulerian_circuit, hierholzer_eulerian_path, chinese_postman_tour, hamiltonian_path_exact, hamiltonian_path_tournament,
        held_karp_exact_tsp, christofides_tsp, double_tree_tsp, greedy_tsp, simulated_annealing_tsp, threshold_accepting_tsp, two_opt_improve, lin_kernighan_tsp,
        jaccard_link_prediction, adamic_adar_index, resource_allocation_index, preferential_attachment_index, common_neighbor_centrality, within_inter_cluster, common_neighbors_sh, ra_index_sh,
        erdos_renyi_gnp, gnm_random_graph, barabasi_albert_graph, powerlaw_cluster_graph, watts_strogatz_graph, stochastic_block_model, planted_partition_graph, random_regular_graph, configuration_model,
        havel_hakimi_graph, is_graphical, expected_degree_graph, random_geometric_graph, rmat_graph, lfr_benchmark_graph, random_k_out_graph, duplication_divergence_graph, complete_graph, complete_bipartite_graph,
        path_graph, cycle_graph, star_graph, wheel_graph, ladder_graph, barbell_graph, lollipop_graph, turan_graph, grid_2d_graph, hypercube_graph, petersen_graph, karate_club_graph, les_miserables_graph,
        florentine_families_graph, balanced_tree, random_labeled_tree, prufer_encode, prufer_decode,
        graph_union, compose, complement, cartesian_product, tensor_product, strong_product, lexicographic_product, line_graph, graph_power, ego_graph, induced_subgraph, contract_nodes, relabel_nodes,
        convert_to_integer_labels, rewire_double_edge_swap,
        circular_layout, shell_layout, bipartite_layout, random_layout, spring_layout, kamada_kawai_layout, forceatlas2_layout, spectral_layout, sugiyama_layout, reingold_tilford_layout, radial_tree_layout,
        tutte_planar_layout, layout_stress
    },
    $stmac:  { graph_algorithm_execution_fsm }
};
```

Each `$fn` with an `*_async` twin exports it implicitly under the same name plus the `_async` suffix (one export entry covers the pair).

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

# 13. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 13.1 Cross-Language Parity Map

| Capability | C / C++ (Boost Graph / igraph / LEMON) | Python (NetworkX / NetworKit / igraph) | Rust (`petgraph` / `pathfinding`) | Java (JGraphT / Guava Graph) | Vetra `$std::graph::algo` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Traversals & SSSP | `boost::breadth_first_search`, `dijkstra_shortest_paths`, `dag_shortest_paths` | `nx.bfs_edges`, `dijkstra_path`, `astar_path`, `bellman_ford_path`, `goldberg_radzik` | `petgraph::algo::dijkstra`, `astar`, `bellman_ford`, `spfa` | `DijkstraShortestPath`, `BellmanFordShortestPath`, Guava `Graphs.reachableNodes` | `bfs_edges`, `dijkstra_path`, `a_star_path`, `zero_one_bfs`, `bellman_ford_path`, `goldberg_radzik`, `delta_stepping`, `ContractionHierarchies` |
| APSP & k-shortest | `johnson_all_pairs_shortest_paths`, `floyd_warshall_all_pairs_shortest_paths` | `johnson`, `floyd_warshall`, `shortest_simple_paths` | `petgraph::algo::floyd_warshall`, `johnson`, `k_shortest_path` | `FloydWarshallShortestPaths`, `YenKShortestPath`, `EppsteinKShortestPath` | `johnson_apsp`, `floyd_warshall`, `yen_k_shortest_paths`, `eppstein_k_shortest_paths` |
| MST & DAG | `kruskal_minimum_spanning_tree`, `prim_minimum_spanning_tree`, `topological_sort` | `minimum_spanning_tree`, `topological_sort`, `simple_cycles`, `steiner_tree` | `min_spanning_tree`, `toposort`, `feedback_arc_set`, `tred` | `KruskalMinimumSpanningTree`, `TopologicalOrderIterator`, `SzwarcfiterLauerSimpleCycles` | `kruskal_mst`, `prim_mst`, `boruvka_mst`, `edmonds_chu_liu_directed_mst`, `steiner_tree`, `topological_sort_kahn`, `johnson_simple_cycles`, `feedback_arc_set` |
| Connectivity & Cuts | `strong_components`, `biconnected_components`, `stoer_wagner_min_cut` | `strongly_connected_components`, `stoer_wagner`, `gomory_hu_tree`, `node_connectivity` | `tarjan_scc`, `kosaraju_scc`, `condensation` | `TarjanStrongConnectivityInspector`, `StoerWagnerMinimumCut`, `GusfieldGomoryHuCutTree` | `tarjan_scc`, `condensation`, `articulation_points`, `spqr_tree_decomposition`, `stoer_wagner_global_min_cut`, `gomory_hu_cut_tree`, `node_connectivity` |
| Flows & Matchings | `edmonds_karp_max_flow`, `boykov_kolmogorov_max_flow`, `successive_shortest_path_nonnegative_weights`, `edmonds_maximum_cardinality_matching` | `maximum_flow`, `min_cost_flow`, `capacity_scaling`, `max_weight_matching` | `ford_fulkerson`, `dinics`, `maximum_matching` | `DinicMFImpl`, `PushRelabelMFImpl`, `EdmondsMaximumCardinalityMatching`, `KolmogorovWeightedMatching` | `dinic_max_flow`, `push_relabel_hlpp`, `capacity_scaling`, `network_simplex_min_cost_flow`, `edmonds_blossom_general_matching`, `hungarian_assignment` |
| Centrality & Community | `igraph_pagerank`, `igraph_community_leiden`, `boost::brandes_betweenness_centrality` | `pagerank`, `betweenness_centrality`, `louvain_communities`, `voterank` | `petgraph::algo::page_rank` | `PageRank`, `BetweennessCentrality`, `LeidenClustering` | `pagerank`, `personalized_pagerank`, `brandes_betweenness_centrality`, `louvain_communities`, `leiden_communities`, `voterank` |
| Planarity & Isomorphism | `boyer_myrvold_planarity_test`, `vf2_subgraph_iso`, `bliss` | `check_planarity`, `is_isomorphic` (`VF2`, `vf2pp`), `ISMAGS` | `petgraph::algo::is_isomorphic_matching` | `BoyerMyrvoldPlanarityInspector`, `VF2GraphIsomorphismInspector` | `boyer_myrvold_planarity`, `vf2_are_isomorphic`, `vf2pp_isomorphism`, `bliss_canonical_labeling`, `ismags_isomorphisms` |
| TSP & NP-hard approximations | `metric_tsp_approx`, `sequential_vertex_coloring` | `christofides`, `simulated_annealing_tsp`, `approximation.maximum_independent_set` | custom | `HeldKarpTSP`, `ChristofidesThreeHalvesApproxMetricTSP`, `TwoOptHeuristicTSP` | `held_karp_exact_tsp`, `christofides_tsp`, `double_tree_tsp`, `lin_kernighan_tsp`, `greedy_coloring` |
| Generators | `boost::erdos_renyi_iterator`, `small_world_iterator` | `erdos_renyi_graph`, `barabasi_albert_graph`, `LFR_benchmark_graph` | custom | `GnpRandomGraphGenerator`, `BarabasiAlbertGraphGenerator` | `erdos_renyi_gnp`, `barabasi_albert_graph`, `lfr_benchmark_graph`, `rmat_graph`, `configuration_model` |
| Layout | `boost::fruchterman_reingold_force_directed_layout`, `kamada_kawai_spring_layout`, `igraph_layout_*` | `spring_layout`, `kamada_kawai_layout`, `forceatlas2_layout`, Graphviz `dot` | `layout-rs` | JGraphT `JGraphXAdapter` | `spring_layout`, `kamada_kawai_layout`, `forceatlas2_layout`, `sugiyama_layout` |
| Not provided | GraphML-RPC style distributed BGL (`Parallel BGL`) | NetworkX `drawing.nx_pylab` (rendering lives in graphics docs), `networkx.algorithms.tournament` full set (only `hamiltonian_path_tournament`) | -- | JGraphT `Graph` listeners (live in the container library) | -- |

## 13.2 Contract Matrix

| Algorithm Group | Exec class | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `dijkstra_*` / `a_star_path` | `COMPUTE` | `O((V + E) log V)` | Allocates `dist` & `parent` maps; graph borrowed `&` | Pure; concurrent queries safe | `NetworkXNoPath`, `NodeNotFound`, `ERR_GALGO_NEGATIVE_WEIGHT_EDGE` |
| `delta_stepping` | `ASYNC` (`n_jobs != 1`) | `O(V + E + d_max l_max)` | Per-lane bucket arrays in `$tier0_cache`; `dist` shared atomics | Lock-free; result deterministic | `ERR_GALGO_INVALID_ARGUMENT` |
| `ContractionHierarchies::shortest_path_query` | `COMPUTE` | `O(h²)` (`< 1 ms` on continental road graphs) | Owns shortcut CSR in `$vmem` | Concurrent queries safe (read-only operation) | `None` if unreachable; `ERR_GALGO_INDEX_STALE` |
| `bellman_ford_path` / `floyd_warshall` | `COMPUTE` (`floyd_warshall_async` for `V > 4096`) | `O(VE)` / `O(V³)` | `floyd_warshall` returns `DenseAdjMatrixGraph` (`O(V²)`) | Pure; concurrent reads safe | `NegativeCycleError`, `ERR_GALGO_SIZE_LIMIT` |
| `dinic_max_flow` / `push_relabel_hlpp` | `COMPUTE` / `ASYNC` | `O(E sqrt(V))` unit / `O(V² sqrt(E))` | Allocates residual level/excess arrays | Pure over `&DiGraph` | `NetworkXUnfeasible` (`s == t` or invalid capacity), `ERR_GALGO_CAPACITY_INVALID` |
| `network_simplex_min_cost_flow` | `COMPUTE` | pseudo-polynomial in practice, `O(V E log V)` typical | Spanning-tree basis arrays | Pure | `ERR_GALGO_DEMAND_IMBALANCE`, `NetworkXUnfeasible` |
| `brandes_betweenness_centrality` | `ASYNC` when `parallel` | `O(VE)` unweighted / `O(VE + V² log V)` weighted | Parallel per-source BFS/Dijkstra stacks on `$tc` | Parallel across sources when `parallel: true` | `ERR_GALGO_NOT_CONNECTED` (current-flow variants) |
| `pagerank`, `eigenvector_centrality`, `katz_centrality` | `COMPUTE`/`ASYNC` | `O(k(V+E))` | Two `f64` vectors | Pure | `ERR_GALGO_ITERATION_LIMIT`, `AmbiguousSolution` |
| `louvain` / `leiden` / `infomap` | `COMPUTE` / `ASYNC` | `O(E)` – `O(E log V)` per pass | Aggregated graph per level | Seeded; deterministic | -- |
| `boyer_myrvold_planarity` | `COMPUTE` | `O(V)` | Returns embedding or Kuratowski `K_5`/`K_{3,3}` witness | Pure; thread-safe | `NonPlanarGraphError` |
| `vf2_*`, `graph_edit_distance`, `bron_kerbosch_*` | `COMPUTE` with deadline | exponential worst case | search stacks `O(V)` | Pure | `ERR_GALGO_TIMEOUT` / anytime best-so-far |
| Generators | `COMPUTE` | `O(V + E)` | Builds the graph in a `CsrBuilder` then freezes | Pure given seed | `ERR_GALGO_PARAM_RANGE`, `ERR_GALGO_NOT_GRAPHICAL` |
| Layouts | `COMPUTE` / `ASYNC` | `O(V + E)`–`O(V²)` per iteration | Position arrays `O(V)` | Seeded; deterministic | `ERR_GALGO_LAYOUT_DIVERGED`, `ERR_GALGO_NOT_CONNECTED` |

## 13.3 Edge Cases & Error Invariants (`E8101`–`E8116`, `E8130`–`E8159`)

1. **Negative edge weights in Dijkstra**: `dijkstra_path` and `dijkstra_bidirectional` assume non-negative edge weights; negative weights violate the greedy invariant—use `bellman_ford_path` or `spfa_shortest_paths`, which detect and return `NegativeCycleError`.
2. **Disconnected graphs & `diameter_and_radius`**: an undirected graph with `> 1` connected component has infinite diameter and returns `Err(NetworkXUnfeasible)`.
3. **Self-loops & parallel edges**: `boyer_myrvold_planarity` ignores self-loops and parallel edges for planarity testing; `dinic_max_flow` sums parallel edge capacities unless `s == t` (which returns `NetworkXUnfeasible`); shortest-path algorithms use the minimum parallel edge; `MultiGraph`/`HyperGraph` inputs to simple-graph algorithms are `ERR_GALGO_UNSUPPORTED_GRAPH_KIND`.
4. **Empty graph (`V == 0`)**: `connected_components`, `tarjan_scc`, and `bron_kerbosch_max_cliques` return empty lists `[]`; `stoer_wagner_global_min_cut` requires `V >= 2` and returns `NetworkXUnfeasible` otherwise; centralities return empty maps; `girth` is `None`.
5. **Non-metric graphs in `christofides_tsp`**: requires a complete metric graph satisfying the triangle inequality; strict mode (default) rejects violations with `ERR_GALGO_NOT_METRIC` (the `1.5x` guarantee would be void), non-strict computes anyway and tags the result `guarantee: false`.
6. **Determinism**: `louvain_communities`, `karger_stein_min_cut`, and `erdos_renyi_gnp` accept an explicit `seed` (`u64`) for bit-reproducible communities and random graphs (Section 2.2).
7. **Stale indexes**: `ContractionHierarchies`/`AltLandmarkIndex` record the graph epoch; any `add_edge`/`remove_edge` after `preprocess` makes queries fail with `ERR_GALGO_INDEX_STALE` (never a wrong distance).
8. **Concurrent mutation during `*_async`**: with `epoch_check` the run aborts at the next yield with `ERR_GALGO_GRAPH_MUTATED`; algorithms never observe a half-mutated adjacency (graph mutation takes the store's write epoch).
9. **Float ties and `NaN`**: any `NaN` weight is `ERR_GALGO_WEIGHT_NAN` up front (one `O(E)` scan, skipped for integer-weight graphs); `-0.0` is treated as `0.0`; weights summing past `f64::MAX` saturate to `+Inf` and path lengths report `reachable: false` only for true disconnection.
10. **Large outputs**: `all_shortest_paths`, `all_topological_sorts`, `johnson_simple_cycles`, `k_clique_communities`, `dag_to_branching` can be exponential; each has a lazy form (`$iter[...]`) or honors `AlgoCtx::deadline_ms` and an `output_limit` (default `10^7` items, then `ERR_GALGO_SIZE_LIMIT`).
11. **Graphs with `V > 2^32 - 2`** use only `Graph`/`DiGraph` APIs with `u64` vertex types; CSR-based algorithms are `ERR_GALGO_VERTEX_LIMIT`.
12. **Directedness**: an algorithm defined on undirected graphs (`kruskal_mst`, `biconnected_components`) refuses a `DiGraph` at the type level; views (`UndirectedView`) convert explicitly.

## 13.4 Worked Examples

### 13.4.1 Negative-cycle detection, planarity witness & Contraction Hierarchies

```vetra
$import: { $std::graph::algo; }

$fn: routing_and_planarity_checks(&DiGraph[u32, f64] g, &Graph[u32, f64] ug) -> Result[void, NetworkXUnfeasible] {
    # 1. Negative-cycle-safe shortest paths
    $match (bellman_ford_path(g, &0u32)) {
        Ok((dists, _parents)) => assert_true(dists.len() > 0u),
        Err(_neg_cyc) => {
            $var: $list[u32] cyc <- find_negative_cycle(g, &0u32).unwrap_or([]);
            assert_true(cyc.len() >= 2u);
        }
    }

    # 2. O(V) Boyer-Myrvold planarity test with Kuratowski witness
    $match (boyer_myrvold_planarity(ug)) {
        Ok(res) => assert_true(res.is_planar),
        Err(_non_planar) => { /? K_5 or K_3,3 witness available in PlanarityResult ?/ }
    }
    $ret Ok(());
}
```

### 13.4.2 Road routing: build CH asynchronously, query in parallel

```vetra
$fn: route_batch(&DirectedCsrGraph[u32, f64] road, &$list[(u32, u32)] queries) -> Result[$arr[f64], GraphAlgoError] {
    $var: ContractionHierarchies ch <- ContractionHierarchies::preprocess_async(road, AlgoCtx::default()).await?;
    $var: $arr[f64] out <- $arr[f64]::filled(queries.len(), -1.0);
    # queries are read-only on &ch => concurrent-safe; run them as a $par_for over the worker pool
    $par_for: ($idx in 0..queries.len(); $chunk <- 256) {
        $var: usize i <- $idx;
        $match (ch.shortest_path_query(queries[i].0, queries[i].1)?) {
            Some((d, _path)) => { out[i] <- d; },
            None => { out[i] <- -1.0; }
        }
    }
    $ret Ok(out);
}
```

### 13.4.3 Flow with min-cut certificate, matching and community detection

```vetra
$fn: flow_match_communities(&DiGraph[u32, f64] net, &Graph[u32, f64] social) -> Result[f64, GraphAlgoError] {
    $var: FlowResult[u32] fr <- dinic_max_flow(net, &0u32, &9u32).map_err(GraphAlgoError::from_legacy)?;
    # strong duality: max flow equals the capacity crossing the returned cut
    $var: f64 cut_cap <- 0.0;
    for ($var: (u32, u32, f64) e in net.edges_with_weight()) {
        $if (fr.min_cut_partition.0.contains(&e.0) && fr.min_cut_partition.1.contains(&e.1)) { cut_cap += e.2; }
    }
    assert_close(cut_cap, fr.max_flow_value, 1e-9, 1e-9);

    $var: $list[(u32, u32)] m <- edmonds_blossom_general_matching(social);
    $var: $list[$set[u32]] comms <- louvain_communities(social, 1.0, 42u64);
    $ret Ok(fr.max_flow_value + (m.len() as f64) + modularity(social, &comms, 1.0)?);
}
```

### 13.4.4 Generator -> metric -> layout pipeline

```vetra
$fn: scale_free_report(u64 n, u64 seed) -> Result[(f64, Layout2D[u64]), GraphAlgoError] {
    $var: Graph[u64, f64] g <- barabasi_albert_graph(n, 3u64, seed)?;
    $var: f64 c <- average_clustering(&g, true);
    $var: Layout2D[u64] lay <- spring_layout_async(&g, &SpringConfig{ iterations: 80u, seed: seed }, AlgoCtx::default()).await?;
    $ret Ok((c, lay));
}
```

## 13.5 Migration table

| From | Snippet | Vetra |
| :--- | :--- | :--- |
| NetworkX | `nx.shortest_path(G, s, t, weight="w")` | `dijkstra_path(&g, &s, &t)?` (negative weights: `bellman_ford_path`) |
| NetworkX | `nx.maximum_flow(G, s, t)` | `dinic_max_flow(&g, &s, &t)?` (`FlowResult.max_flow_value`, `.edge_flows`) |
| NetworkX | `nx.community.louvain_communities(G, seed=42)` | `louvain_communities(&g, 1.0, 42u64)` |
| NetworkX | `nx.pagerank(G, alpha=0.85)` | `pagerank(&csr, 0.85, 1e-6, 100u)` (CSR) |
| igraph | `g.community_leiden("modularity")` | `leiden_communities(&csr, 1.0, 0.01)` |
| Boost.Graph | `boost::dijkstra_shortest_paths(g, s, ...)` | `dijkstra_sssp(&g, &s, None)?` |
| Boost.Graph | `boost::stoer_wagner_min_cut(g, weights)` | `stoer_wagner_global_min_cut(&g)?` |
| petgraph | `petgraph::algo::tarjan_scc(&g)` | `tarjan_scc(&g)` |
| petgraph | `petgraph::algo::feedback_arc_set(&g)` | `feedback_arc_set(&g, false)?` |
| JGraphT | `new ChristofidesThreeHalvesApproxMetricTSP<>().getTour(g)` | `christofides_tsp(&g)?` |
| Guava | `Graphs.reachableNodes(g, n)` | `reachable_from(&g, &n)?` |
| C (LEMON) | `lemon::dijkstra(g, len).run(s)` | `dijkstra_sssp(&g, &s, None)?` |

## 13.6 Performance, Platform & Test Guidance

- **CSR Frontier Pinning**: for graphs with `V > 10^5`, freeze mutable `Graph`/`DiGraph` into `StaticCsrGraph` (`freeze_to_csr()`); `pagerank`, `leiden_communities`, `ContractionHierarchies`, and `brandes_betweenness_centrality` pin active frontiers in `$vmem.$tier0_cache` for SIMD/cache-line locality.
- **Platform**: BFS/SSSP frontier expansion uses AVX2/AVX-512 gather + compress-store on x86-64 and SVE2 `COMPACT`/gather loads (NEON fallback with scalar compaction) on ARM64; direction-optimizing BFS (top-down / bottom-up switch at `frontier > E/20`) is applied automatically on CSR; GPU (`$tier1_vram`) frontier kernels exist for BFS/SSSP/PageRank/connected components over `StaticCsrGraph` and are selected by the `$tc` when the graph already resides in VRAM; results equal the host results (deterministic reductions).
- **Tests (`$test:`)**:

```vetra
$test: "maxflow_equals_mincut_capacity" {
    $var: DiGraph[u32, f64] g <- random_capacitated_digraph(200u, 1200u, 11u64);
    $var: FlowResult[u32] a <- dinic_max_flow(&g, &0u32, &199u32)?;
    $var: FlowResult[u32] b <- push_relabel_hlpp(&g, &0u32, &199u32)?;
    $var: FlowResult[u32] c <- edmonds_karp(&g, &0u32, &199u32)?;
    assert_close(a.max_flow_value, b.max_flow_value, 1e-9, 1e-9);
    assert_close(a.max_flow_value, c.max_flow_value, 1e-9, 1e-9);
}

$test: "petersen_blossom_matching_is_perfect" {
    $var: Graph[u64, f64] p <- petersen_graph();
    assert_eq(edmonds_blossom_general_matching(&p).len(), 5u);
}

$test: "ch_matches_dijkstra" {
    $var: DirectedCsrGraph[u32, f64] g <- grid_road_graph(100u, 100u, 5u64);
    $var: ContractionHierarchies ch <- ContractionHierarchies::preprocess(&g);
    for ($var: u32 i <- 0u; i < 500u; i++) {
        $var: (u32, u32) q <- random_pair(10000u, i as u64);
        assert_close(ch.shortest_path_query(q.0, q.1)?.unwrap().0, dijkstra_ref(&g, q.0, q.1), 1e-9, 1e-9);
    }
}

$test: "gnp_is_seed_deterministic" {
    assert_eq(erdos_renyi_gnp(1000u64, 0.01, false, 5u64)?.edges_sorted(), erdos_renyi_gnp(1000u64, 0.01, false, 5u64)?.edges_sorted());
}

$test: "non_graphical_sequence_rejected" {
    $match (havel_hakimi_graph(&[3u32, 3u32, 1u32])) {
        Err(GraphAlgoError::ERR_GALGO_NOT_GRAPHICAL) => (),
        _ => $fail("sequence [3,3,1] is not graphical"),
    }
}
```

  - **Max-flow / min-cut duality**: verify `dinic_max_flow` `max_flow_value` equals the sum of capacities crossing `min_cut_partition` and matches `push_relabel_hlpp` and `edmonds_karp`.
  - **Matching & TSP**: verify `edmonds_blossom_general_matching` on Petersen's graph (`5` edges, perfect matching) and `held_karp_exact_tsp` vs `christofides_tsp` (`<= 1.5 × opt`) on random Euclidean instances.
  - **Property tests**: `tarjan_scc` equals `kosaraju_scc` (as sets); `topological_sort_kahn` respects every edge; `transitive_reduction` then `transitive_closure` reproduces the closure; `girth` equals the shortest cycle from `minimum_cycle_basis`; `modularity` of Louvain output is `>=` modularity of singletons; Erdos-Gallai agrees with Havel-Hakimi on all sequences with `n <= 8`.
- **Benchmarks (`$bench:`)**:

```vetra
$bench: "leiden_1m_edges"(iterations: 3, warmup: 1) { black_box(leiden_communities(&csr_1m, 1.0, 0.01)); }
$bench: "ch_query_continental"(iterations: 100000, warmup: 1000) { black_box(ch.shortest_path_query(q_s, q_t)); }
$bench: "bfs_direction_optimizing_rmat26"(iterations: 5, warmup: 1) { black_box(bfs_edges_csr(&rmat26, 0u32)); }
```

  Measure `leiden_communities` modularity/sec, `ContractionHierarchies` preprocess + query latency (`us`), `brandes_betweenness_centrality` multi-core scaling, BFS GTEPS on RMAT-26, `delta_stepping` vs Dijkstra scaling.
- **Cross-links**: [`std-graph-tree-library.md`](std-graph-tree-library.md), [`std-trees-containers-library.md`](std-trees-containers-library.md), [`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md), [`std-flowchart-library.md`](../core/std-flowchart-library.md) (Sugiyama layout, dominators/SCC used by `$flowchart` validation), [`std-graphics-library.md`](../graphics-flow/std-graphics-library.md), [`std-linalg-vectors-matrices-library.md`](../math/std-linalg-vectors-matrices-library.md).

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `GraphAlgoError` -> `@error_band("E8130..E8159")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

> **PENDING CONVENTION (R2-E1-03)**: `*_async` twin naming plus the trailing `AlgoCtx` parameter follow the execution-model pattern of the other std libraries (e.g. `std-science-thermodynamics-library.md`); `AlgoCtx` itself is a library struct proposed here. `$par_for` usage follows `conditional,control-and-loops.md` Section 10.3. Logged in `gaps/E1.md`.

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advmath-catalog-index.md`](std-advmath-catalog-index.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `matroid_greedy`, `flow_min_cost`, `graph_spectrum` | graph | result | `Infeasible` | heuristic | [graph-theory](../../adv-math-calc/discrete/math/graph-theory/), [discrete-optimization](../../adv-math-calc/discrete/math/discrete-optimization/) |

---

# ADDENDUM: `graphlib` PARITY (add-only)

Python `graphlib` public names: class `TopologicalSorter`, exception `CycleError`. No public variables or functions.

```vetra
$class: "TopologicalSorter"[N: Hash + Eq] {
    $fn:"new"() -> TopologicalSorter[N];
    $fn:"from_graph"(&map[N, slice[N]] graph) -> TopologicalSorter[N];        # node -> predecessors
    $method: "add"(N node, slice[N] predecessors) -> Result[void, GraphError];   # ERR_GRAPH_ADD_AFTER_PREPARE after prepare
    $method: "prepare"() -> Result[void, GraphError];                          # ERR_GRAPH_CYCLE with the cycle path; ERR_GRAPH_ALREADY_PREPARED on second call
    $method: "is_active"() -> Result[bool, GraphError];                        # ERR_GRAPH_NOT_PREPARED before prepare
    $method: "get_ready"() -> Result[$list[N], GraphError];                    # nodes whose predecessors are all done
    $method: "done"(slice[N] nodes) -> Result[void, GraphError];               # ERR_GRAPH_NODE_NOT_READY / ERR_GRAPH_NODE_ALREADY_DONE
    $method: "static_order"() -> Result[$list[N], GraphError];                 # prepare + drain; deterministic by insertion order
    $method: "is_nonempty"() -> bool;                                          # Python truthiness (__bool__)
}
$struct: "CycleError" { $list[N] cycle; }     # payload of ERR_GRAPH_CYCLE; subclass of ValueError in the exception tree
```

Names ERR_GRAPH_* are added to the existing graph error enum; numbers PENDING. Decisions: the sorter is single-owner; for parallel use wrap in `Mutex` (std-sync); `get_ready`/`done` model a worker loop. The existing Kahn-style functions of this library are the algorithmic core.

Tests: diamond graph order, cycle reports a closed path, `done` before `get_ready` fails, adding after `prepare` fails, parallel-worker simulation completes all nodes once.

- **Storage format `.vgr`**: graphs and trees are stored by the binary format of [`std-graphs-vgr-format.md`](std-graphs-vgr-format.md) (struct nodes and edges, search-order levels, inode form in memory, LOUDS/BP/delta-CSR only as storage and transport encoding); module `vetra/std/graphs/vgr`.


## Additional source libraries: graph analysis (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `rustworkx` | fast graph algorithms | graphs algorithms module |
