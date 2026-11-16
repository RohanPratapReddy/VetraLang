# algo module: interfaces and conventions

Facade `../algo.vtra`, parts in this folder. Import `$import: $sc::algo;` (compile with `--root sc=<vetra>/std/core/src --root stdlib=<same>`). Level 1 (`$lang: 1;`). Nothing allocates: every scratch buffer is a caller slice.

* Statuses: `int64`, 0 success, positive AlgoError code (`ALGO_E_*`, 13380 .. 13394) otherwise. Searches answer 0 found (out = first index) or 1 not found (out = insertion point).
* Element types: `sort.stamp` and `search.stamp` are expanded for `uint64` and `int64` by `tests/tools/stamp.awk` with `stamp.list` (generated parts committed, `stamp_check.sh` guards drift). Names `algo_<operation>_<u64|i64>`. Removal condition: generics.
* Comparators, key functions and closures are not available: the order is the native one; predicates are `$fn(uint64) -> bool` (partition_point).
* Parts: `sort` (insertion, heap, intro, merge, Shell, argsort, partial sort, top k, quickselect), `search`, `linear_sort` (counting, radix, interpolation), `dp`, `text`, `tree` (Fenwick, sparse table, segment tree), `graph` (disjoint set, BFS, Dijkstra, Bellman-Ford, Floyd-Warshall, topological sort, Kruskal over CSR or edge lists), `geo` (exact integer geometry, coordinates below 2^30), `rand` (over a `$fn() -> uint64` generator).

`generic` (level 8): `algo_insertion_sort_by`, `algo_sort_by` (caller scratch), `algo_is_sorted_by`, `algo_binary_search_by`, `algo_min_by`.
