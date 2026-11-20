# algo: status of std-algo-library.md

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
