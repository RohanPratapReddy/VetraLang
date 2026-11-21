# algorithms: status of std-algorithms-library.md

One section per merged module; section numbers are those of the merged document (`docs/std/core/std-algorithms-library.md`). `done`, `subset`, `blocked` as in the former lists.

## Native element types (formerly std-algo-library, offset 0)

`done`, `subset`, `blocked` (needs generics, traits, closures, async, floats, SIMD or threads). Rigorous tests still to write: differential tests against awk or Python oracles on random inputs for every sort and search, stability of merge sort and argsort with duplicate keys, adversarial quicksort inputs, overflow edges of dp and binomial, every error code of every function, graph tests on random graphs against brute force, hull and containment on random integer points.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 architecture, execution classes | informative | cooperative `$yield` points and async variants are blocked |
| 2.1 sorting | subset | `algo_sort_by` (stable merge sort with a `less` closure, generic) and `algo_insertion_sort_by` in `generic`; insertion, heap, introsort, merge (caller scratch), Shell (Ciura), radix LSD, counting, argsort, partial sort, top k; not built: Timsort, pdqsort, sample sort, SIMD sort, sorting networks, bucket sort (floats), in-place SymMerge, `SortMetrics` |
| 2.2 search and selection | subset | `algo_binary_search_by` (closure) in `generic`; binary family, exponential, interpolation, partition_point, quickselect; not built: median of medians, `binary_search_by` (closures) |
| 3 graph | subset | DSU, BFS, Dijkstra (array scan, int64 weights), Bellman-Ford, Floyd-Warshall, Kahn, Kruskal; the full csr graph library (traversal, paths, trees, flows, matching, cuts, cycles, cliques, colouring, tours, similarity, centrality, community, layout) is the section Graph algorithms below; not built: A* over int64 weights (float64 form exists), the `Graph` type |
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
| 17 graph | subset: shortest paths, bfs, topo (dense forms); the csr forms are in the section Graph algorithms |
| 18 string | subset: kmp, edit distance, lcs, palindrome |
| 19 to 7 paradigms, math, geometry | subset: kadane, gcd, mod_pow, sieve, orient, area |
| 22 STL | subset: numeric and a dozen sequence algorithms |
Rigorous tests later: every sort vs oracle fuzz, shortest paths vs brute force, NaN handling.

## Graph algorithms (formerly std-graphs-algorithms-library, offset 23)

Compiled at language level eight (floats, generics, closures); callers build with `--lang 8` (see tests/stdlib/graphs/build_unit.sh). Graphs are csr stores (`n, off, cols`) with weights parallel to `cols`; scratch comes in caller slices (nothing allocates); results are counts / statuses or the negated error code (`0 - ERR_GALGO_...`). Function groups and files: `docs/.vetra/std/core/algorithms/base/graph/INTERFACES.md`.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 26 traversal | done | bfs layers / tree / edges, dfs edges, edge bfs / dfs, reachability, ancestors and descendants, bidirectional bfs, iterative deepening, beam search, lexicographic bfs (analysis/walk); topological generations, lexicographic and all topological sorts, dag branching, transitive closure and reduction, antichains and width, dag shortest paths, goldberg radzik (analysis/dag) |
| 26 shortest paths | done | int64: dijkstra (V^2), zero_one, bellman_ford, spfa, floyd_warshall, dag paths, bidirectional dijkstra, dial, delta stepping, constrained (resource) paths, k shortest walks, Yen k shortest simple paths, all shortest paths, hop distance matrix, minimum cost / time cycle ratio (routing/paths_more); float64: fpaths (dijkstra, multi source, a star, bellman ford, johnson, yen). Contraction hierarchies, ALT and Eppstein heaps are not built (the k shortest walks use the k pop Dijkstra scheme instead of Eppstein sidetrack heaps, same output) |
| 27 spanning, DAG, connectivity | done | kruskal, prim, boruvka, minimum spanning edges, Chu-Liu Edmonds arborescence and forest, steiner tree (KMB), forced / forbidden edge trees, spanning tree counts (Kirchhoff, Bareiss), random spanning trees (Wilson), scc (tarjan, kosaraju, condensation), weak components, attracting components, biconnected blocks and block cut tree, bridges, two edge components, local bridges, k core, k truss, bipartite sets, girth, cycles (Johnson, cycle basis, minimum cycle basis, chordless), chain decomposition, dominator tree (Lengauer-Tarjan) and frontiers, feedback arc sets. SPQR trees are not built (see Not built) |
| 28 flows, matching | subset | max flow: Edmonds Karp, Dinic, shortest augmenting path, FIFO and highest label push relabel (flow_net), residual network, min cut; min cost flow: successive shortest paths, cycle canceling, network simplex, capacity scaling, circulation, decomposition (flow_cost); edge and node connectivity, cuts, disjoint paths, Gomory-Hu tree, Stoer-Wagner, Karger-Stein, k edge components (cuts); matching: Hopcroft-Karp, Konig covers, Hungarian, Jonker-Volgenant, stable marriage, Edmonds blossom, weighted blossom, edge cover (matching, matching_weighted). Not built: Boykov-Kolmogorov max flow, k_components (node connectivity classes), the async twin of the weighted matching |
| 29 centrality | done | degree, closeness, harmonic, Brandes betweenness, pagerank, hits, eigenvector, katz, clustering, transitivity, eccentricity, wiener (centrality); edge betweenness, load, subset, sampled, group and percolation betweenness (brandes); resistance distance, Kemeny constant, google matrix, communicability, subgraph, second order, current flow, laplacian and trophic measures (spectral); voterank, voronoi cells, barycenter, partition quality, distance regularity, isomorphism invariants, Weisfeiler-Lehman hashes, SimRank (measures); link prediction and assortativity statistics (similarity) |
| 30 community | subset | modularity, louvain_communities (single level), label_propagation_communities, greedy modularity, Louvain with aggregation levels, Girvan-Newman hierarchy, asynchronous label propagation, fluid communities, Markov clustering, Kernighan-Lin, clique percolation, spectral clustering (community). Not built: Leiden refinement, Infomap, stochastic block model fit, LFR benchmark graphs |
| 31 coloring, cliques, planarity, isomorphism, euler, tsp, link prediction | subset | greedy, exact (DSATUR search), equitable and Vizing edge colouring; maximal and maximum (weighted) cliques, Ramsey approximation, independent / dominating sets, covers, cuts, treewidth heuristics, chordality (sets); Euler trails, Chinese postman, Hamiltonian paths, held-karp, greedy, double tree, Christofides, 2-opt, annealing, threshold accepting, Lin-Kernighan tours (tours); tree isomorphism and invariants (measures). Not built: planarity (boyer_myrvold, is_planar, make_maximal_planar, planar canonical ordering), SPQR trees, canonical labeling, automorphism generators, ISMAGS, graph edit distance (see Not built) |
| 32 generators | subset | path, cycle, star, complete, grid, erdos_renyi_gnp, wheel, ladder, barbell, lollipop, turan, hypercube, petersen, balanced trees, karate club, florentine families, havel_hakimi and graphical tests, operators (complement, union, products, line graph, power, ego, induced, contraction, relabel, quotient, integer labels), gnm, regular, preferential attachment, power law cluster, watts strogatz, block models, chung lu, configuration model, k out, rmat, duplication divergence, geometric, labelled and spanning trees, double edge swaps, small world indices, Panther similarity. Not built: les_miserables_graph (the 254 edge data set is not in the repository), lfr_benchmark_graph |
| 33 layout | subset | circular_layout, spring_layout (Fruchterman Reingold), random, shell, bipartite, radial tree, Reingold-Tilford, spectral, Kamada-Kawai, stress. Not built: sugiyama, tutte, straight line drawings (planarity and layering), spring_layout_async |
| 34 state machine, async twins | blocked | tasks (`$handle`): spring_layout_async, max_weight_blossom_matching_async |
| 25.4 errors | done | 8130..8156 plus 8157 not implemented (the 23 stubs below), 8158 capacity |

## Not built (the 23 names answering ERR_GALGO_NOT_IMPLEMENTED, parts/stubs: construction/stubs.vtra, pinned by tests/stdlib/core/algorithms/graphs/stubs_remaining)

| Name | Reason |
| :--- | :--- |
| boyer_myrvold_planarity, is_planar, make_maximal_planar, planar_canonical_ordering, tutte_planar_layout, straight_line_drawing, spqr_tree_decomposition | need a planar embedding (left right planarity or Boyer-Myrvold with PQ trees); no embedding data type exists in the graph module yet |
| automorphism_group_generators, bliss_canonical_labeling, ismags_isomorphisms | need a partition refinement search tree (Bliss / nauty / ISMAGS symmetry breaking); only the invariants (Weisfeiler-Lehman hashes, could_be_isomorphic, tree_isomorphism) are built |
| graph_edit_distance, optimize_graph_edit_distance | exact edit distance needs the A* search over partial node mappings with an admissible bipartite heuristic; not built |
| boykov_kolmogorov_max_flow | search tree growth / adoption flow algorithm not built (the other five max flow algorithms are) |
| k_components | Moody-White cohesive blocks (node connectivity hierarchy) not built; node_connectivity, minimum_node_cut and k_edge_components are |
| leiden_communities, infomap_communities, stochastic_block_fit, lfr_benchmark_graph | refinement phase of Leiden, the map equation optimiser, the degree corrected SBM variational EM and the LFR sampler are not built (greedy modularity, Louvain with levels, Girvan-Newman, clique percolation, Markov clustering, spectral clustering and Kernighan-Lin are) |
| lukes_partitioning, sugiyama_layout, les_miserables_graph | Lukes tree knapsack, layered drawing (cycle removal, ranking, crossing reduction, coordinates) and the 77 vertex data set are not built |
| spring_layout_async, max_weight_blossom_matching_async | async twins need `$handle` tasks (blocked, see section 34) |

Language level blockers met while building (see docs/std/language-feature-requests.md): compound assignment on `float64` slice elements (`a[i] += x`) produces NaN, so float accumulations are written `a[i] <- a[i] + x`; float literals above 53 bits or exponents below -22 are rejected (small constants are written as products); only `sqrt` and `fabs` exist as float intrinsics (`gln`, `gexp`, `gjacobi` are in graph/kit/fmath).

Weights are slices parallel to cols (int64 `w`, float64 `wf`). Rigorous tests (random graphs against brute force oracles written in the test) are in tests/stdlib/core/algorithms/graphs/*_oracles.vtra.
## Iterators and standard algorithms (formerly std-algorithms-library, offset 37)

Rigorous tests still to write: differential tests of every algorithm against awk oracles on random data, aliasing cases of copy and adjacent_difference, overflow edges, set operations on multisets with long runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 39.1 iterator taxonomy | subset | category numbers and index cursors; tag structs and traits blocked (traits) |
| 39.3 to 39.5 sources, adaptors, consumers | subset | range source, size arithmetic, windows, chunks; eager closure adaptors in `iterator_generic` (map, filter, fold, any, all, count, find, for_each, zip_with, scan into caller slices); lazy adaptor chains need traits on generic instances |
| 40 execution policies | subset | policy records and chunking arithmetic; seq and unseq run inline, par and par_unseq answer ENOSYS (no worker pool) |
| 41.1 non-modifying | done | all names but `for_each_n`, `find_last_if`, `lexicographical_compare` returns -1, 0, 1 |
| 41.2 modifying | subset | copy, copy_if, fill, transform, generate, replace, remove, swap_ranges, reverse, rotate, shift, unique, is_permutation; `copy_n`, `move_range`, `sample`, `shuffle` (see algo) not here |
| 41.3 partition, sort, set, heap | subset | partition family, merge, set algebra, binary heap functions, min/max element, clamp; the sort and search functions are in algo |
| 42 numeric | subset | accumulate (checked), scans with a function pointer, adjacent_difference, inner_product, iota, gcd, lcm, midpoint; `reduce`/`transform_reduce` policies, `lerp` blocked |
| 43 state machine | blocked | `$stmac` |
| 45.2 IterError | done | numbers and names |

## Sorted sequences (formerly the bisect part of std-algorithms-library, offset 46)

| Doc section | Status | Note |
| :--- | :--- | :--- |
| 48.1 bisect functions | done | int64, and any type with a `less` closure (`sorted_sequence_left_by`, `sorted_sequence_right_by`, `sorted_sequence_insert_right_by`); `key=` is folded into `less` |
| 49 errors | subset | local code for a bad range; band numbers pending |

## Topological sorter (package algorithms_topological, formerly std-algorithms-library, offset 53)

Status table in `../algorithms_topological/GAPS.md` (section numbers 54 to 59 of this document).
