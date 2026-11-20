# algorithms: status of std-algorithms-library.md

One section per merged module; section numbers are those of the merged document (`docs/std/core/std-algorithms-library.md`). `done`, `subset`, `blocked` as in the former lists.

## Native element types (formerly std-algo-library, offset 0)

`done`, `subset`, `blocked` (needs generics, traits, closures, async, floats, SIMD or threads). Rigorous tests still to write: differential tests against awk or Python oracles on random inputs for every sort and search, stability of merge sort and argsort with duplicate keys, adversarial quicksort inputs, overflow edges of dp and binomial, every error code of every function, graph tests on random graphs against brute force, hull and containment on random integer points.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 architecture, execution classes | informative | cooperative `$yield` points and async variants are blocked |
| 2.1 sorting | subset | `algo_sort_by` (stable merge sort with a `less` closure, generic) and `algo_insertion_sort_by` in `generic`; insertion, heap, introsort, merge (caller scratch), Shell (Ciura), radix LSD, counting, argsort, partial sort, top k; not built: Timsort, pdqsort, sample sort, SIMD sort, sorting networks, bucket sort (floats), in-place SymMerge, `SortMetrics` |
| 2.2 search and selection | subset | `algo_binary_search_by` (closure) in `generic`; binary family, exponential, interpolation, partition_point, quickselect; not built: median of medians, `binary_search_by` (closures) |
| 3 graph | subset | DSU, BFS, Dijkstra (array scan, int64 weights), Bellman-Ford, Floyd-Warshall, Kahn, Kruskal; not built: A*, Tarjan, Johnson, Prim, Hopcroft-Karp, bridges, `Graph` type |
| 4 trees | subset | Fenwick, sparse table (min), segment tree (sum, min, max, point update); not built: lazy propagation, KD-tree, R-tree, interval tree |
| 5 string | subset | KMP, Horspool, Rabin-Karp, Z, Manacher, Hamming, Levenshtein, LCS, suffix array (quadratic merge), LCP; not built: Aho-Corasick, Damerau, Jaro-Winkler, Myers diff |
| 6 dp, combinatorics | subset | LIS, knapsack, coin change, subset sum, matrix chain, binomial, factorial, Kadane, permutations; not built: unbounded knapsack, combination generators |
| 7 randomized | subset | Fisher-Yates, reservoir over a caller generator; alias sampling not built |
| 8 geometry, optimisation | subset | integer predicates, hull, area, containment, segment intersection, closest pair (quadratic); floats, Shewchuk predicates, Delaunay, enclosing circle, simplex, Nelder-Mead blocked by floats |
| 9 state machine | blocked | `$stmac` |
| 10 parallel | blocked | threads, `$handle` |
| 13.4 AlgoError | done | numbers and names; produced by the built functions except 13381, 13386, 13388, 13389, 13392, 13393 |

## Closure based algorithms (formerly std-dsa-algorithms-library, offset 14)

| Section | Status |
| :--- | :--- |
| 15 search, selection | subset: linear, binary, exponential, jump, interpolation, fibonacci, ternary, quickselect, majority |
| 16 sorts | subset: 9 sorts; timsort, pdqsort, parallel and external sorts stub |
| 17 graph | subset: shortest paths, bfs, topo; flows, matching, MST, SCC stub |
| 18 string | subset: kmp, edit distance, lcs, palindrome |
| 19 to 7 paradigms, math, geometry | subset: kadane, gcd, mod_pow, sieve, orient, area |
| 22 STL | subset: numeric and a dozen sequence algorithms |
Rigorous tests later: every sort vs oracle fuzz, shortest paths vs brute force, NaN handling.

## Graph algorithms (formerly std-graphs-algorithms-library, offset 23)

Compiled at language level eight (floats, generics, closures); callers build with `--lang 8` (see tests/stdlib/graphs/build_unit.sh).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 26 traversal | subset | bfs, dfs pre and post order, has_path, layers, components; lex_bfs, beam, iterative deepening stubs |
| 26 shortest paths | subset | int64: dijkstra (V^2), zero_one, bellman_ford, spfa, negative_edge_cycle, floyd_warshall, dag longest path. float64 (fpaths): index heap, dijkstra_float, multi_source_dijkstra, dijkstra_path, a_star_path (closure heuristic, reopening), bellman_ford_float and _path, johnson_apsp, yen_k_shortest_paths. CH, ALT, delta stepping, bidirectional, Eppstein stubs |
| 27 spanning, DAG, connectivity | subset | kruskal, prim_mst and maximum_spanning_tree (heap), topological order, SCC (Kosaraju), articulation_points, bridges, is_biconnected, core_number; arborescence, SPQR, dominators stubs |
| 28 flows, matching | subset | Edmonds Karp max flow + min cut side on a matrix, bipartite matching; min cost flow, general and weighted matching stubs |
| 29 centrality | subset | degree, in/out degree, closeness, harmonic, Brandes betweenness, pagerank, personalized pagerank, hits, eigenvector, katz, clustering, average_clustering, transitivity, eccentricity, diameter_and_radius, wiener_index; edge, current flow, group, load, percolation measures stubs |
| 30 community | subset | modularity, louvain_communities (local moving pass only, no aggregation levels), label_propagation_communities; Leiden, Infomap, Girvan Newman, k-clique, spectral, greedy modularity stubs |
| 31 coloring, cliques, planarity, isomorphism, euler, tsp, link prediction | subset | greedy coloring, bipartite coloring, euler odd count; rest stubs |
| 32 generators | subset | path, cycle, star, complete, grid, erdos_renyi_gnp (xorshift); other random models stubs |
| 33 layout | subset | circular_layout, spring_layout (Fruchterman Reingold); the rest stubs |
| 34 state machine, async twins | blocked | tasks |
| 25.4 errors | done | 8130..8156 plus 8157 not implemented, 8158 capacity |

Every other documented function exists as a stub `name() -> int64` answering ERR_GALGO_NOT_IMPLEMENTED (parts/stubs.vtra). Weights are slices parallel to cols (int64 `w`, float64 `wf`).
Later (rigorous): comparison with an oracle on random graphs, negative cycle and unreachable corpus, flow conservation checks, Louvain aggregation levels, directed modularity, weighted centrality.
