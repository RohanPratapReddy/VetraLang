# graphs_algorithms: coverage of std-graphs-algorithms-library

| Section | Status | Notes |
| :--- | :--- | :--- |
| 3 traversal | subset | bfs, dfs pre and post order, has_path, layers, components; lex_bfs, beam, iterative deepening stubs |
| 3 shortest paths | subset | dijkstra (V^2), zero_one, bellman_ford, spfa, negative_edge_cycle, floyd_warshall, dag longest path, path_extract; A*, Yen, Johnson, CH, ALT, delta stepping stubs (floats, heaps, closures) |
| 4 spanning, DAG, connectivity | subset | kruskal, topological order (graph_tree), SCC (Kosaraju); Prim, arborescence, bridges, SPQR, dominators stubs |
| 5 flows, matching | subset | Edmonds Karp max flow + min cut side on a matrix, bipartite matching; min cost flow, general and weighted matching stubs |
| 6 centrality, 7 community | subset | degree metrics, density, triangle count; all float based measures stubs (blocked: floats) |
| 8 coloring, cliques, planarity, isomorphism, euler, tsp, link prediction | subset | greedy coloring, bipartite coloring, euler odd count; rest stubs |
| 9 generators | subset | path, cycle, star, complete, grid; random models need floats and rng (blocked) |
| 10 layout, 11 state machine, async twins | blocked | floats, tasks |
| 2.4 errors | done | 8130..8156 plus 8157 not implemented, 8158 capacity |

Every other documented function exists as a stub `name() -> int64` answering ERR_GALGO_NOT_IMPLEMENTED (parts/stubs.vtra).
Later (rigorous): comparison with an oracle on random graphs, negative cycle and unreachable corpus, flow conservation checks.
