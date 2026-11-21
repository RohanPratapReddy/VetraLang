# algorithms: interfaces and conventions

Facade `vpi.vtra`, parts in this folder. Import `$import: $sc::algorithms::base;` (compile with `--root sc=<vetra>/std/core --root stdlib=<same>`). Specification: `docs/std/core/std-algorithms-library.md`. Part names are listed in `vpi.vtra`; the groups below keep the conventions of the modules that were merged (native element types and status codes of the first, closures and generic slices of the second, CSR graphs of the third; then the iterator and algorithm suite, the sorted sequences and the separate level one package `algorithms_topological`). The heap queue and bisection names were renamed with the prefixes `sequence_heap` (in data_structures) and `sorted_sequence` (here). The graph algorithms import `$sc::data_structures` (the CSR stores); the data structures never import the algorithms.

## Native element types (formerly std-algo-library)

* Statuses: `int64`, 0 success, positive AlgoError code (`ALGO_E_*`, 13380 .. 13394) otherwise. Searches answer 0 found (out = first index) or 1 not found (out = insertion point).
* Element types: `sort.stamp` and `search.stamp` are expanded for `uint64` and `int64` by `tests/tools/stamp.awk` with `stamp.list` (generated parts committed, `stamp_check.sh` guards drift). Names `algo_<operation>_<u64|i64>`. Removal condition: generics.
* Comparators, key functions and closures are not available: the order is the native one; predicates are `$fn(uint64) -> bool` (partition_point).
* Parts: `sort` (insertion, heap, intro, merge, Shell, argsort, partial sort, top k, quickselect), `search`, `linear_sort` (counting, radix, interpolation), `dp`, `text`, `range_tree` (Fenwick, sparse table, segment tree), `graph_basic` (disjoint set, BFS, Dijkstra, Bellman-Ford, Floyd-Warshall, topological sort, Kruskal over CSR or edge lists), `geo` (exact integer geometry, coordinates below 2^30), `rand` (over a `$fn() -> uint64` generator).

`generic` (level 8): `algo_insertion_sort_by`, `algo_sort_by` (caller scratch), `algo_is_sorted_by`, `algo_binary_search_by`, `algo_min_by`.

## Closure based algorithms (formerly std-dsa-algorithms-library)

Generic algorithms take slices and a closure `fn(T, T) -> bool less`; scratch slices are caller supplied. Absent results are the slice length. Graph functions take a dense n * n int64 matrix (DG_INF = no edge); `dense_bellman_ford`, `dense_bfs_order` and `dense_floyd_warshall` are the matrix forms of the CSR functions of the graph group. Statuses: DataStructureError codes (14500 band, see data_structures).

## Graph algorithms (formerly std-graphs-algorithms-library)

* No generics, floats or closures at this rung: vertices and keys are `int64`, weights are `int64` (`GALGO_INF` for unreachable).
* Containers live in caller slices (`&[int64]`); counts travel as `&int64` parameters or plain `int64`; status returns are `int64` (0 success, else the registered code).
* Graph store: CSR, `off` (n+1 entries) and `cols` (one per arc), weights `w` parallel to `cols`; an undirected edge is two arcs.
* Doc spelling `Result[T, E]` maps to the status `int64` plus out parameters; `$cls` methods map to functions `prefix_verb(slices, ...)`.
* Names carry no digits; error codes are the doc codes (graph 8102..8114, 8130..8159, 8160..8179; tree 8180..8199).

Float, closure and generic parts (level eight): `graph_float_paths` (heap paths, A*, Johnson, Yen), `graph_centrality`, `graph_connectivity` (Prim, low link, cores, random model), `graph_layout`; `graph_spanning` holds Kruskal, topological layers and strongly connected components with its own `spanning_find`; weights `wf` parallel to cols, scratch slices passed by the caller, statuses as in errors.

## Iterators and standard algorithms (formerly the iterator and algorithm suite package)

Parts `iterator_*`, `execution_policy`; import `$import: $sc::algorithms::base;`. Level one parts. Algorithms work on slices (the iterator pair is a slice, a position is an index, "end" is the length); `iterator_ops.stamp` is expanded for `uint64` and `int64` (`stamp.list`), names `iter_<algorithm>_<u64|i64>`. Predicates and transforms are function pointers over the element widened to `uint64`. Statuses: IterError (13300 .. 13310, `ITER_E_*`) and `ITER_E_RANGE` 13311 for a short destination; the parallel policies answer `ITER_E_NOSYS` (-38). The sort family, binary searches, quickselect, partial sort, next permutation, shuffle and sample are the sort and search parts of this library.
Parts: `iterator_errors`, `execution_policy` (execution policy records, grain and chunk arithmetic), `iterator_cursor` (categories, index cursors, range sources, window and chunk arithmetic), `iterator_ops`, `iterator_numeric` (gcd, lcm, midpoint).

`iterator_generic` (level 8): `iter_map_into[T, U]`, `iter_filter_into`, `iter_fold[T, A]`, `iter_any_by`, `iter_all_by`, `iter_count_by`, `iter_find_by`, `iter_for_each_by`, `iter_zip_with_into`, `iter_scan_into`.

## Sorted sequences (formerly the bisection part of the heap and bisection package, document sections 46 to 52 of std-algorithms-library)

Level one part `sorted_sequence`: `int64` elements in a caller slice. Statuses: 0 ok, 3 `ERR_BISECT_BAD_RANGE`, 4 full buffer. Names: `sorted_sequence_left/right/point(a, x, lo, hi, *out)` (pass `a.len` for the default hi), `sorted_sequence_insert_left/right/insert(a, len, x, lo, hi, *out_len)`. The prefix `sorted_sequence_` replaces the `bisect_` and `insort_` names, because `bisect_left` is a stub name of the tree container part of `data_structures`.

`sorted_sequence_generic` (level eight): `sorted_sequence_left_by/right_by`, `sorted_sequence_insert_right_by` over `[T]` with `fn(T, T) -> bool less`; `key=` is folded into `less`.

## Topological sorter (package `algorithms_topological`, formerly the topological sorter package, document sections 53 to 59)

A level one package of its own (`$import: $sc::algorithms::topological;`): the facade of `algorithms` is level eight and a level one unit cannot import it. Interfaces and status are in `../algorithms_topological/INTERFACES.md` and `GAPS.md`.
