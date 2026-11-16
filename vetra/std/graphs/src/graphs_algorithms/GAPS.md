# graphs_algorithms: coverage of std-graphs-algorithms-library

Compiled at language level eight (floats, generics, closures); callers build with `--lang 8` (see tests/stdlib/graphs/build_unit.sh).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 3 traversal | subset | bfs, dfs pre and post order, has_path, layers, components; lex_bfs, beam, iterative deepening stubs |
| 3 shortest paths | subset | int64: dijkstra (V^2), zero_one, bellman_ford, spfa, negative_edge_cycle, floyd_warshall, dag longest path. float64 (fpaths): index heap, dijkstra_float, multi_source_dijkstra, dijkstra_path, a_star_path (closure heuristic, reopening), bellman_ford_float and _path, johnson_apsp, yen_k_shortest_paths. CH, ALT, delta stepping, bidirectional, Eppstein stubs |
| 4 spanning, DAG, connectivity | subset | kruskal, prim_mst and maximum_spanning_tree (heap), topological order, SCC (Kosaraju), articulation_points, bridges, is_biconnected, core_number; arborescence, SPQR, dominators stubs |
| 5 flows, matching | subset | Edmonds Karp max flow + min cut side on a matrix, bipartite matching; min cost flow, general and weighted matching stubs |
| 6 centrality | subset | degree, in/out degree, closeness, harmonic, Brandes betweenness, pagerank, personalized pagerank, hits, eigenvector, katz, clustering, average_clustering, transitivity, eccentricity, diameter_and_radius, wiener_index; edge, current flow, group, load, percolation measures stubs |
| 7 community | subset | modularity, louvain_communities (local moving pass only, no aggregation levels), label_propagation_communities; Leiden, Infomap, Girvan Newman, k-clique, spectral, greedy modularity stubs |
| 8 coloring, cliques, planarity, isomorphism, euler, tsp, link prediction | subset | greedy coloring, bipartite coloring, euler odd count; rest stubs |
| 9 generators | subset | path, cycle, star, complete, grid, erdos_renyi_gnp (xorshift); other random models stubs |
| 10 layout | subset | circular_layout, spring_layout (Fruchterman Reingold); the rest stubs |
| 11 state machine, async twins | blocked | tasks |
| 2.4 errors | done | 8130..8156 plus 8157 not implemented, 8158 capacity |

Every other documented function exists as a stub `name() -> int64` answering ERR_GALGO_NOT_IMPLEMENTED (parts/stubs.vtra). Weights are slices parallel to cols (int64 `w`, float64 `wf`).
Later (rigorous): comparison with an oracle on random graphs, negative cycle and unreachable corpus, flow conservation checks, Louvain aggregation levels, directed modularity, weighted centrality.
