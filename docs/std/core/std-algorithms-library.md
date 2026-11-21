# STANDARD ALGORITHMS & COMPUTATIONAL GEOMETRY LIBRARY SPECIFICATION ($std::algo)

- **NOTE (merged document)**: this document holds three former documents as one library, `$std::algo` / `vetra/std/core/algorithms/`. Sections 1 to 13 are the native element type algorithms (former `std-algorithms-library.md`); section 14 and the sections 15 to 22 are the closure based and STL style algorithms over generic slices (former `std-dsa-algorithms-library.md`, offset 14, its sections 1 to 8); section 23 and the sections 24 to 36 are the graph algorithms and generators over the CSR stores (former `std-graphs-algorithms-library.md`, offset 23, its sections 1 to 13; the unnumbered catalog and `graphlib` addenda keep their titles). The data structures these algorithms work on are in [`std-data-structures-library.md`](std-data-structures-library.md).
- **NOTE (code layout)**: the facade is `vetra/std/core/algorithms/base/vpi.vtra` (`$import: $sc::algorithms::base;`). Parts: `errors sort search linear_sort dp text range_tree graph_basic geo rand generic` (first document), `closure_search closure_sort closure_graph closure_misc` (second), `graph_errors graph_traversal graph_paths graph_float_paths graph_centrality graph_connectivity graph_layout graph_spanning graph_flow graph_structure graph_generators graph_stubs` (third). Names that would have collided were renamed: the dense matrix forms of the second document are `dense_bellman_ford`, `dense_bfs_order`, `dense_floyd_warshall`; the union find of the spanning tree part is `spanning_find`.

- **NOTE**: This specification defines the complete Standard Algorithms Library (`$std::algo`, aliased as `$std::algorithm`). It encompasses high-throughput sorting, searching, selection, graph routing, tree indexing, multi-pattern string automata, dynamic programming, combinatorics, randomized algorithms and computational geometry. For the full **NetworkX/igraph/Boost-parity graph & tree containers, advanced algorithms (Dinic, Edmonds Blossom, Boykov-Kolmogorov, Louvain/Leiden, Boyer-Myrvold planarity, VF2/Bliss, Link-Cut/Persistent/Merkle/Suffix/vEB/Wavelet trees), and store formats** (`.vgr`, `GraphML`, `DOT`, `Newick`), see the [`std-graph-tree`](std-data-structures-library.md) package ([`std-data-structures-library.md`](std-data-structures-library.md), [`std-algorithms-library.md`](std-algorithms-library.md)). The generic C++ `<algorithm>` / `<numeric>` / `<execution>` sequence algorithms (find, transform, partition, merge, set operations, heap operations, `accumulate`, `iota`, scans, execution policies) live in [`std-algorithms-library.md`](std-algorithms-library.md); this document owns the *domain* algorithms (sorting engines, selection, graph/tree/spatial indexes, string automata, DP, geometry, optimisation kernels).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: every error is the typed `$enum` [`AlgoError`](#134-error-enum-algoerror-e13380e13399) (section 13.4); the former ordinals `ERR_ALGO_001`..`ERR_ALGO_010` survive only as the *legacy ordinal* column of that table. The receiver notation of methods is the dominant `$class` form of this file (implicit receiver); the owner has not chosen the final notation (gap `R2-A5-02`).

## 0.0 Table of contents

1. Architecture & sub-namespace layout (execution classes, tier policy, numeric/ordering contracts)
2. High-performance sorting & selection (`$std::algo::sort`, `$std::algo::search`)
3. Graph & network routing algorithms (`$std::algo::graph`)
4. Spatial & range-query data structures (`$std::algo::tree`)
5. String automata & pattern matching (`$std::algo::string`)
6. Dynamic programming & combinatorics (`$std::algo::dp`, `$std::algo::comb`)
7. Randomized algorithms (`$std::algo::rand`)
8. Computational geometry & optimisation (`$std::algo::geo`, `$std::algo::opt`)
9. Formal state machine: graph pathfinding lifecycle (`$stmac`)
10. Parallel work-stealing algorithms (`$std::algo::parallel`)
11. Export declarations (`$export`)
12. Practical ingestion & usage examples
13. Extended API reference: complexity, errors, safety & parity

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::algo` is organized into modular algorithmic domains designed for maximum instruction-level parallelism, zero-allocation iterators, and cache-line locality:

| Sub-Namespace | Algorithmic Scope | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::algo::sort`** | Dual-Pivot Quicksort/pdq-introsort, Timsort, RadixSort (LSD/MSD), counting/bucket sort, SIMD BlockSort, Heapsort, in-place MergeSort, sample sort, sorting networks, top-k / partial sort | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |
| **`$std::algo::search`** | Binary Search, Exponential Search, Interpolation Search, `lower_bound`, `upper_bound`, `partition_point`, QuickSelect, Median-of-Medians | `$vmem.$tier0_cache` |
| **`$std::algo::graph`** | Dijkstra (Fibonacci/4-ary Heap), A* Heuristic, Tarjan SCC, Kahn Topological Sort, Bellman-Ford, Floyd-Warshall, Johnson, Kruskal/Prim MST, Hopcroft-Karp, BFS/DFS, bridges/articulation points, `DisjointSet` | `$vmem.$tier2_dram` |
| **`$std::algo::tree`** | KD-Tree ($k$-NN search), R-Tree (spatial bounding boxes), Interval Tree, Fenwick (BIT), Segment Tree (lazy propagation), Sparse Table (RMQ) | `$vmem.$tier2_dram` |
| **`$std::algo::string`** | Aho-Corasick Multi-Pattern Automaton, Knuth-Morris-Pratt (KMP), Boyer-Moore-Horspool, Rabin-Karp, Z-function, Manacher, suffix array + LCP, Levenshtein/Damerau/Hamming/Jaro-Winkler, LCS, Myers diff | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |
| **`$std::algo::dp`** / **`$std::algo::comb`** | LIS, 0/1 and unbounded knapsack, subset-sum, coin change, matrix-chain order; `next_permutation`, combinations/permutations generators, binomials | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |
| **`$std::algo::rand`** | Fisher-Yates shuffle, reservoir sampling, weighted alias sampling (Walker/Vose) over a caller-supplied `$std::random` engine | `$vmem.$tier0_cache` |
| **`$std::algo::geo`** | Graham Scan / Andrew Monotone Chain Convex Hull, robust orientation predicates, closest pair, point-in-polygon, segment intersection, rotating calipers, Welzl enclosing circle, Delaunay | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |
| **`$std::algo::opt`** | Simplex Linear Programming, Nelder-Mead, golden-section/Brent line search | `$vmem.$tier0_cache` |
| **`$std::algo::parallel`** | `par_sort`, `par_map`, `par_reduce`, `par_scan`, `par_filter` (work stealing under `$tc`) | `$vmem.$tier2_dram` + per-worker `$tier0_cache` |

## 1.1 Execution classes of the library

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | every sequential API in sections 2-8 (`Sorter.*`, `Searcher.*`, `Graph.*`, trees, string/geo/dp/opt functions) | runs on the calling `$routine`; never parks it, never takes a lock, never touches a `SYNC-GATE`. A call that is expected to exceed the `$tc` preempt quantum (default `preempt_quantum_us <- 250`) is *cooperative*: the library inserts `$yield` points every `2^14` element-steps (sort partitions, relaxation rounds, DP rows), so a long sort never starves peers. |
| **ASYNC** | `par_*` in section 10 and every `*_async` variant (`Sorter.timsort_async`, `Graph.dijkstra_async`) | return `$handle[T]` immediately; completion is delivered via `$intr_cycle`; `await` parks only the awaiting routine. |
| **SYNC-GATE** | none | the library owns no top-half ISR, page-table commit, or durability fence. Scratch memory comes from the caller's `$tc` arena (section 13.5); the TLB commit of a fresh slab is the allocator's gate, not this library's. |

## 1.2 Ordering, equality and numeric contracts (apply to every section)

- **Comparable**: a type is `Comparable` when it implements the `$std::concepts` `Ord` trait (`cmp(&T) -> Ordering`, a *strict weak order* on the sort key). A comparator closure `fn(T, T) -> bool less` MUST satisfy irreflexivity (`less(a,a) == false`), asymmetry, transitivity, and transitivity of incomparability. `debug` profile spot-checks `less(a,a)` and `less(a,b) && less(b,a)` and raises `ERR_ALGO_COMPARATOR_INCONSISTENT`.
- **Floating point**: float keys use IEEE-754 `totalOrder` (`-NaN < -inf < ... < -0.0 < +0.0 < ... < +inf < +NaN`); `Sorter` never calls `<` on floats. Weights in graph algorithms are compared with the plain `<` operator, so a `NaN` weight is rejected (`ERR_ALGO_INVALID_ARGUMENT`) at insertion time rather than silently corrupting heap order.
- **Indices** are `u64`; ranges are half-open `[lo, hi)`; `hi == len` is valid and means "end".
- **Determinism**: all sequential algorithms are deterministic for equal inputs and equal comparator; randomized algorithms (pivot choice, sampling, shuffle) take an explicit `Rng` (`$std::random`), and their default seed under `vetra test` is the fixed test seed `0x5EED_C0DE_5EED_C0DE`; unstable sorts are deterministic but their order of equal keys is unspecified and may change between compiler versions.
- **Memory**: sort scratch comes from the thread-local `$std::mem` arena of section 13.5; no algorithm calls the general heap on its hot path except where its row in the complexity matrix lists `O(n)` extra space, in which case one allocation of `n * size_of[T]()` bytes is made (`$tier2_dram`, 64-byte aligned) and released before return.

---

# 2. HIGH-PERFORMANCE SORTING & SELECTION ($std::algo::sort & $std::algo::search)

## 2.1 Supported Sorting Paradigms

| # | Algorithm (`fn`) | Stable | Time (avg / worst) | Extra space | Selected when |
| :-: | :--- | :-: | :--- | :-: | :--- |
| 1 | **Timsort (`timsort`)**: adaptive, stable hybrid; identifies natural monotonic runs (min-run 32..64, galloping mode after 7 consecutive wins), merges with the `A > B + C`, `B > C` stack invariant | Yes | O(n) best / O(n log n) | O(n/2) | stable + `Comparable` objects; presorted or runs-heavy data |
| 2 | **Dual-Pivot Quicksort (`quicksort`)**: Yaroslavskiy partitioning, insertion sort at `n <= 32`, median-of-5 pivot sample (ninther for `n > 1024`), introsort depth guard `2*floor(log2 n)` falling back to `heapsort` | No | O(n log n) / O(n log n) with guard | O(log n) | default unstable sort for scalars |
| 3 | **pdq-introsort (`pdqsort`)**: pattern-defeating quicksort (block partition with branchless histogram, pattern detection for already-sorted/reverse/equal-heavy, bounded `shuffle` of 8 positions after a bad partition) | No | O(n) on patterns / O(n log n) | O(log n) | adversarial or low-cardinality inputs; the `sort_unstable` default of `Sorter.sort` |
| 4 | **RadixSort (`radix_sort`)**: non-comparative LSD/MSD linear-time sort `O(n * W/B)` for integers and (via order-preserving bit transform) floats, 8-bit or 11-bit digit histograms; MSD switches to `insertion` below 64 elements | Yes (LSD) | O(w n) | O(n + 2^B) | fixed-width integer/float keys with `n >= 4096` |
| 5 | **Counting sort (`counting_sort`)** / **bucket sort (`bucket_sort`)** | Yes | O(n + k) | O(n + k) | small key range `k <= 4n` / uniformly distributed `f64` in `[lo, hi)` |
| 6 | **SIMD BlockSort (`simd_sort`)**: AVX-512/AVX2/NEON/SVE2 bitonic sorting network for short contiguous vectors (up to 128 elements per pass, no branch mispredictions) merged by a vectorised bitonic merge | No | O(n log n) | O(1) per pass | `$buf[f32/f64/i32/u32/i64/u64]` of `n >= 16` |
| 7 | **Heapsort (`heapsort`)**: bottom-up sift-down, 4-ary heap layout | No | O(n log n) | O(1) | memory-constrained or worst-case-guaranteed contexts, `$baremetal` |
| 8 | **In-place MergeSort (`merge_sort_inplace`)**: SymMerge with rotations (Kim-Kutzner) | Yes | O(n log n) (O(n log^2 n) moves) | O(1) | stable sort without allocation |
| 9 | **Sample sort (`sample_sort`)**: oversampled splitters (`p * 16`), classification into `p` buckets, parallel bucket sort; backs `par_sort` | optional | O((n/p) log n) | O(n) | `par_sort` |
| 10 | **Sorting networks (`sort_network_N`)** `N in {2..16}` (Knuth/Batcher optimal sizes: 2:1, 3:3, 4:5, 5:9, 6:12, 7:16, 8:19, 9:25, 10:29, 11:35, 12:39, 13:45, 14:51, 15:56, 16:60 comparators) | No | O(1) | O(1) | leaf kernel of quicksort/blocksort; fixed-size arrays |
| 11 | **Shell sort (`shellsort`)** (Ciura gaps `1,4,10,23,57,132,301,701,1750`, then `x*2.25`) | No | ~O(n^1.3) | O(1) | `$baremetal` / seed (stage0) compilers without recursion |

Algorithm choice by `Sorter.sort[T]` (the default entry point) is a pure function of `(T, n, stable)`: `n <= 16` -> network/insertion; `stable == true` -> `timsort` (or `radix_sort` for `u8..u64/i8..i64/f32/f64` keys with `n >= 4096`); otherwise `pdqsort` (or `simd_sort` for float/int keys when the CPU reports the required SIMD feature through `$std::simd`). The selected algorithm is reported in `SortMetrics.algorithm`.

## 2.2 Selection & Range Search Paradigms

1. **QuickSelect (`quickselect`)**: in-place O(n) average selection of the k-th smallest element with Floyd-Rivest sampling acceleration (`n > 600`); after return the slice is partitioned around the k-th element.
2. **Median-of-Medians (`select_deterministic`)**: worst-case O(n) deterministic order statistics (groups of 5, Blum-Floyd-Pratt-Rivest-Tarjan) for adversarial workloads; the fallback of `quickselect` after `3*log2(n)` bad pivots (introselect).
3. **Interpolation Search (`interpolation_search`)**: O(log log n) expected on uniformly distributed sorted arrays; falls back to bisection when interpolation fails to halve the interval twice in a row (guarantees O(log n) worst case).
4. **Exponential / galloping search (`exponential_search`)**: O(log i) where `i` is the answer index; the primitive under Timsort galloping and merge of very unbalanced runs.
5. **Binary-search family (`binary_search`, `lower_bound`, `upper_bound`, `equal_range`, `partition_point`)**: branchless implementation (conditional-move) with software prefetch of both candidate midpoints for slices larger than the L2 cache; `equal_range` returns `(lower_bound, upper_bound)` in one 2 log n pass.
6. **Top-k / partial sort (`partial_sort`, `top_k`, `nth_element`)**: `partial_sort(data, k)` leaves the `k` smallest in sorted order (heap-select, O(n log k)); `top_k` returns an owned `$list` of the `k` largest in descending order; `nth_element` is the name of `quickselect` for C++ parity.
7. **Order-statistics predicates**: `is_sorted`, `is_sorted_until`, `is_sorted_by`, `is_strictly_sorted` (O(n), early exit, SIMD compare of adjacent lanes for scalars).

```vetra
$struct: SortMetrics {
    u64 element_count;
    u64 comparisons;
    u64 swaps;
    u64 elapsed_nanoseconds;
    str algorithm;          # "timsort", "pdqsort", "radix_lsd8", "simd_avx512", ...
    u64 scratch_bytes;      # peak extra memory drawn from the arena
}

$enum: SortOrder : u8 { Ascending = 0, Descending = 1 }

$class: "Sorter" {
    # default entry point: algorithm selected as described above
    $fn:"sort"[T: Comparable](&mut $list[T] data, bool stable <- false) -> SortMetrics;
    $fn:"sort_by"[T](&mut $list[T] data, fn(T, T) -> bool less, bool stable <- false) -> Result[SortMetrics, AlgoError];
    $fn:"sort_by_key"[T, K: Comparable](&mut $list[T] data, fn(&T) -> K key) -> SortMetrics;          # key evaluated O(n log n) times
    $fn:"sort_by_cached_key"[T, K: Comparable](&mut $list[T] data, fn(&T) -> K key) -> SortMetrics;   # key evaluated exactly n times, O(n) extra space

    $fn:"timsort"[T: Comparable](&mut $list[T] data) -> SortMetrics;
    $fn:"quicksort"[T: Comparable](&mut $list[T] data) -> SortMetrics;
    $fn:"pdqsort"[T: Comparable](&mut $list[T] data) -> SortMetrics;
    $fn:"heapsort"[T: Comparable](&mut $list[T] data) -> SortMetrics;
    $fn:"merge_sort_inplace"[T: Comparable](&mut $list[T] data) -> SortMetrics;
    $fn:"shellsort"[T: Comparable](&mut $list[T] data) -> SortMetrics;
    $fn:"radix_sort"(mut $buf[u64] data) -> SortMetrics;
    $fn:"radix_sort_by_key"[T](&mut $list[T] data, fn(&T) -> u64 key) -> SortMetrics;
    $fn:"counting_sort"(mut $buf[u32] data, u32 max_key) -> Result[SortMetrics, AlgoError];
    $fn:"bucket_sort"(mut $buf[f64] data, f64 lo, f64 hi) -> Result[SortMetrics, AlgoError];
    $fn:"simd_sort_f32"(mut $buf[f32] data) -> SortMetrics;
    $fn:"simd_sort_f64"(mut $buf[f64] data) -> SortMetrics;
    $fn:"simd_sort_i32"(mut $buf[i32] data) -> SortMetrics;

    # indirect sorting: leaves `data` untouched and returns the permutation (numpy argsort / C++ iota + sort)
    $fn:"argsort"[T: Comparable](&$list[T] data, SortOrder order <- SortOrder::Ascending) -> $list[u64];

    # partial results
    $fn:"partial_sort"[T: Comparable](&mut $list[T] data, u64 k) -> Result[void, AlgoError];
    $fn:"top_k"[T: Comparable](&$list[T] data, u64 k) -> $list[T];

    # predicates
    $fn:"is_sorted"[T: Comparable](&$list[T] data) -> bool;
    $fn:"is_sorted_until"[T: Comparable](&$list[T] data) -> u64;

    # ASYNC variants return a handle; the output is the same slice once the handle completes
    $fn:"timsort_async"[T: Comparable](&mut $list[T] data) -> $handle[SortMetrics];

    # order-preserving key transform used by radix sort and cached composite keys (IEEE totalOrder as unsigned bits)
    $fn:"total_order_bits"(f64 x) -> u64;
}

$fn:"total_order_bits"(f64 x) -> u64;       # free-function alias of Sorter.total_order_bits

$class: "Searcher" {
    $fn:"binary_search"[T: Comparable](&$list[T] data, T key) -> Result[u64, u64];   # Ok(found index) / Err(insertion point)
    $fn:"lower_bound"[T: Comparable](&$list[T] data, T key) -> u64;
    $fn:"upper_bound"[T: Comparable](&$list[T] data, T key) -> u64;
    $fn:"equal_range"[T: Comparable](&$list[T] data, T key) -> (u64, u64);
    $fn:"partition_point"[T](&$list[T] data, fn(&T) -> bool pred) -> u64;
    $fn:"binary_search_by"[T](&$list[T] data, fn(&T) -> Ordering probe) -> Result[u64, u64];
    $fn:"exponential_search"[T: Comparable](&$list[T] data, T key) -> Result[u64, u64];
    $fn:"quickselect"[T: Comparable](&mut $list[T] data, u64 k) -> Result[T, AlgoError];
    $fn:"select_deterministic"[T: Comparable](&mut $list[T] data, u64 k) -> Result[T, AlgoError];
    $fn:"interpolation_search"(&$buf[u64] data, u64 key) -> Result[u64, u64];
}
```

> The former `binary_search -> Option[u64]` is replaced by the C++/Rust-compatible `Result[u64, u64]` (found index / insertion point); the edge-case text of section 13.2 always described this form. `radix_sort` and `interpolation_search` take `$buf[u64]`; typed variants for narrower integer widths are monomorphisations selected by the digit width (`W/B` passes).

## 2.3 Worked example: stable multi-key sort with cached keys

```vetra
$struct: Order { u64 id; str customer; f64 total_eur; u32 priority; }

# sort by priority descending, then by total ascending; stable so equal rows keep arrival order
$fn:"rank_orders"(&mut $list[Order] orders) -> SortMetrics {
    $ret Sorter.sort_by_cached_key[Order, (u32, u64)](
        orders,
        # cached key: (inverted priority, order-preserving f64 bits)
        $lambda(o): (0xFFFF_FFFFu32 - o.priority, total_order_bits(o.total_eur))
    );
}

$test: "rank_orders_is_stable_and_total" {
    $var: $list[Order] xs <- $list::new();
    xs.push(Order { id: 1, customer: "a", total_eur: 10.0, priority: 1 });
    xs.push(Order { id: 2, customer: "b", total_eur: 10.0, priority: 2 });
    xs.push(Order { id: 3, customer: "c", total_eur: 10.0, priority: 2 });
    xs.push(Order { id: 4, customer: "d", total_eur: f64::NAN, priority: 1 });
    rank_orders(&mut xs);
    assert_eq(xs[0].id, 2u64);       # priority 2 first, arrival order kept (ids 2,3)
    assert_eq(xs[1].id, 3u64);
    assert_eq(xs[3].id, 4u64);       # NaN sorts last under totalOrder
}

$bench: "pdqsort_1m_u64_random"(iterations: 20, warmup: 3) {
    $var: $list[u64] v <- random_u64_list(1000000u64, seed <- 0x5EEDu64);
    black_box(Sorter.pdqsort[u64](&mut v));
}
```

---

# 3. GRAPH & NETWORK ROUTING ALGORITHMS ($std::algo::graph)

Provides industrial-grade routing, topological analysis, and flow optimization over sparse and dense graphs. The `Graph[V, E]` class here is the *lightweight adjacency-list kernel* used by routing code; the richer property-graph containers (multigraphs, attribute maps, `.vgr` I/O) and the algorithms below Edmonds/Dinic/Louvain are specified in [`std-algorithms-library.md`](std-algorithms-library.md).

```vetra
$struct: Edge[V, E] {
    V source;
    V target;
    E weight;
}

$struct: PathResult[V] {
    bool found;
    f64 total_cost;
    $list[V]: path_nodes;
    u64 nodes_explored;
}

$struct: ComponentLabels {
    u64 count;                 # number of components
    $list[u64]: label_of;      # label_of[i] = component id of the i-th inserted vertex
}

$class: "DisjointSet" {
    # union by size + path halving: amortised O(alpha(n)) per operation
    $fn:"new"(u64 n) -> DisjointSet;
    $fn:"find"(u64 x) -> u64;
    $fn:"union"(u64 a, u64 b) -> bool;         # false if already joined
    $fn:"connected"(u64 a, u64 b) -> bool;
    $fn:"component_size"(u64 x) -> u64;
    $fn:"count"() -> u64;
}

$class: "Graph"[V: Hashable, E: Numeric] {
    $field: $dict[V, $list[Edge[V, E]]]: adjacency_list;

    $fn:"new"() -> Graph[V, E];
    $fn:"with_capacity"(u64 vertices, u64 edges) -> Graph[V, E];
    $fn:"add_node"(V node) -> void;
    $fn:"add_edge"(V src, V dst, E weight) -> Result[void, AlgoError];   # rejects NaN weight
    $fn:"add_undirected_edge"(V a, V b, E weight) -> Result[void, AlgoError];
    $fn:"remove_edge"(V src, V dst) -> bool;
    $fn:"node_count"() -> u64;
    $fn:"edge_count"() -> u64;

    # Shortest path & traversal
    $fn:"dijkstra"(V start, V goal) -> Result[PathResult[V], AlgoError];
    $fn:"dijkstra_all"(V start) -> Result[$dict[V, f64], AlgoError];             # single-source, all targets
    $fn:"bidirectional_dijkstra"(V start, V goal) -> Result[PathResult[V], AlgoError];
    $fn:"a_star"(V start, V goal, fn(V, V) -> f64 heuristic) -> Result[PathResult[V], AlgoError];
    $fn:"bellman_ford"(V start) -> Result[$dict[V, f64], AlgoError];             # Detects negative cycles
    $fn:"floyd_warshall"() -> Result[$dict[(V, V), f64], AlgoError];             # O(V^3), all pairs
    $fn:"johnson"() -> Result[$dict[(V, V), f64], AlgoError];                    # O(V E log V), negative edges allowed
    $fn:"bfs"(V start, fn(V) -> bool visit) -> void;                             # visit returns false to stop
    $fn:"dfs"(V start, fn(V) -> bool visit) -> void;

    # Structural decomposition
    $fn:"tarjan_scc"() -> $list[$list[V]];                                       # Strongly connected components (reverse topological order)
    $fn:"connected_components"() -> ComponentLabels;                             # undirected view
    $fn:"bridges"() -> $list[(V, V)];                                            # Tarjan low-link, O(V+E)
    $fn:"articulation_points"() -> $list[V];
    $fn:"topological_sort"() -> Result[$list[V], AlgoError];                     # Kahn's algorithm
    $fn:"is_bipartite"() -> Option[($list[V], $list[V])];
    $fn:"kruskal_mst"() -> Result[$list[Edge[V, E]], AlgoError];                 # Minimum Spanning Forest
    $fn:"prim_mst"(V root) -> Result[$list[Edge[V, E]], AlgoError];
    $fn:"hopcroft_karp"() -> u64;                                                # Maximum bipartite matching
    $fn:"dijkstra_async"(V start, V goal) -> $handle[Result[PathResult[V], AlgoError]];   # ASYNC variant for very large graphs (cooperative, cancellable)
    $fn:"to_csr"() -> CsrGraph[E];                                               # immutable compressed-sparse-row snapshot (section 13.5)
}

$struct: CsrGraph[E] {
    $buf[u64]: row_offsets;
    $buf[u32]: targets;
    $buf[E]: weights;
}
```

## 3.1 Behaviour contract

- **Heap**: `dijkstra`/`a_star`/`prim_mst` use an indexed 4-ary min-heap with decrease-key (O(log_4 V) sift-up), falling back to lazy-deletion binary heap when `E` is not totally ordered (`f64` with `-0.0`).
- **`a_star`** requires a consistent (monotone) heuristic for optimality; with an admissible-but-inconsistent heuristic the closed set is *re-opened*, so the result is still optimal but `nodes_explored` may exceed `V`. `heuristic(v, goal)` is called at most once per pushed vertex.
- **`bellman_ford`** runs `V-1` relaxation rounds with an early exit when a round changes nothing, then one detection round: a still-relaxable edge reachable from `start` returns `Err(ERR_ALGO_NEGATIVE_CYCLE)`.
- **`topological_sort`** is Kahn's algorithm with a FIFO queue of zero-in-degree vertices in insertion order (deterministic); a cycle returns `Err(ERR_ALGO_GRAPH_HAS_CYCLE)` and the offending vertices are available from `tarjan_scc` (components with `len > 1` or a self loop).
- **Output ordering**: `tarjan_scc` returns components in reverse topological order of the condensation DAG; vertices inside a component are in discovery order.
- **Bound on memory**: adjacency stored as `$dict` (insertion-ordered, see [`collections`](../../conventions/collections-and-data-structures.md)); for dense integer-labelled graphs a CSR snapshot (`Graph.to_csr()`, section 13.5) halves traversal time.
- **Parallel edges and self loops**: allowed; shortest-path routines keep the minimum parallel weight; MST routines ignore self loops.

```vetra
# Dijkstra with typed errors and unreachable handling
$fn:"hop_cost"(&Graph[str, f64] g, str a, str b) -> Result[f64, AlgoError] {
    $var: PathResult[str] r <- g.dijkstra(a, b)?;
    if (!r.found) { $ret Err(AlgoError::ERR_ALGO_INVALID_ARGUMENT); }
    $ret Ok(r.total_cost);
}

$test: "dijkstra_negative_weight_rejected" {
    $var: Graph[u32, f64] g <- Graph[u32, f64].new();
    g.add_edge(1u32, 2u32, 4.0).unwrap();
    g.add_edge(2u32, 3u32, -1.0).unwrap();
    assert_eq(g.dijkstra(1u32, 3u32), Err(AlgoError::ERR_ALGO_NEGATIVE_EDGE_WEIGHT));
    assert(g.bellman_ford(1u32).is_ok());          # negative edge without negative cycle is fine
}
```

---

# 4. SPATIAL & RANGE QUERY DATA STRUCTURES ($std::algo::tree)

Multi-dimensional spatial queries and dynamic range operations. All structures are *owned* by the caller, allocate from `$vmem.$tier2_dram`, and are COMPUTE (no parking).

## 4.1 KD-Tree (Multi-Dimensional Nearest Neighbors)

Median-split KD-tree: at depth `d` the splitting axis is `d mod D` (or the axis of largest spread when `SplitRule::MaxSpread`), the pivot is the median chosen by `quickselect`; leaves hold up to `leaf_size <- 16` points in a contiguous `$buf` (cache-friendly brute-force scan). Metrics: `Euclidean` (default, compared on squared distance), `Manhattan`, `Chebyshev`; `NaN` coordinates are rejected at build time.

```vetra
$struct: SpatialPoint[D: u32] {
    $arr[f64, D]: coordinates;
}

$enum: SplitRule : u8 { Cycle = 0, MaxSpread = 1 }
$enum: Metric : u8 { Euclidean = 0, Manhattan = 1, Chebyshev = 2 }

$class: "KDTree"[T, D: u32] {
    $fn:"build"($list[(SpatialPoint[D], T)] points, u32 leaf_size <- 16, SplitRule rule <- SplitRule::Cycle) -> Result[KDTree[T, D], AlgoError];
    $fn:"nearest_neighbor"(SpatialPoint[D] query_point, Metric metric <- Metric::Euclidean) -> Option[(SpatialPoint[D], T, f64)];
    $fn:"k_nearest_neighbors"(SpatialPoint[D] query_point, u32 k, Metric metric <- Metric::Euclidean) -> $list[(SpatialPoint[D], T, f64)];
    $fn:"radius_search"(SpatialPoint[D] query_point, f64 radius, Metric metric <- Metric::Euclidean) -> $list[(SpatialPoint[D], T, f64)];
    $fn:"range_search"(SpatialPoint[D] min_bounds, SpatialPoint[D] max_bounds) -> $list[T];
    $fn:"len"() -> u64;
}
```

`k_nearest_neighbors` keeps a bounded max-heap of size `k` and prunes any subtree whose splitting hyperplane distance exceeds the current k-th best: O(log n + k) average for `D <= 8`; beyond `D ~ 16` the pruning ratio collapses and the cost approaches O(n) (use the approximate indexes of [`std-machine-learning-library`](../ml-dl/std-machine-learning-library.md) instead). Results are ordered by increasing distance, ties by insertion order. A query point whose dimension differs from `D` is a *compile-time* error when `D` is a const parameter; for runtime-dimension wrappers it is `Err(ERR_ALGO_DIMENSION_MISMATCH)`.

## 4.2 Segment Tree with Lazy Propagation

A segment tree over a *monoid* `(T, combine, identity)` plus a lazy tag monoid; the numeric specialisation provides range-add / range-sum. Layout: iterative bottom-up array of `2*n` nodes for point-update/range-query trees and a recursive `4*n` array for lazy trees.

```vetra
$class: "SegmentTree"[T: Numeric] {
    $field: $buf[T]: tree_buffer;
    $field: $buf[T]: lazy_buffer;
    $field: u64 length;

    $fn:"build"($list[T] initial_values) -> SegmentTree[T];
    $fn:"range_query"(u64 start_idx, u64 end_idx) -> Result[T, AlgoError];                 # sum over [start_idx, end_idx)
    $fn:"range_update"(u64 start_idx, u64 end_idx, T add_val) -> Result[void, AlgoError];   # lazy range add
    $fn:"point_set"(u64 idx, T value) -> Result[void, AlgoError];
    $fn:"range_assign"(u64 start_idx, u64 end_idx, T value) -> Result[void, AlgoError];    # lazy assignment tag
    $fn:"find_first"(u64 start_idx, fn(T) -> bool pred) -> Option[u64];                      # descent in O(log n), pred monotone on prefix aggregates
}

# generic monoid form: min / max / gcd / matrix product ...
$class: "MonoidSegmentTree"[T] {
    $fn:"build"($list[T] values, T identity, fn(T, T) -> T combine) -> MonoidSegmentTree[T];
    $fn:"query"(u64 lo, u64 hi) -> Result[T, AlgoError];
    $fn:"set"(u64 idx, T v) -> Result[void, AlgoError];
}
```

## 4.3 R-Tree Spatial Bounding Hierarchy, Interval Tree, Fenwick BIT & Sparse Table (`$std::algo::tree`)

Implements `RTree`, `IntervalTree`, `FenwickTree` (Binary Indexed Tree) and `SparseTable` promised in Section 1:

```vetra
$struct: BoundingBox2D {
    f64 min_x; f64 min_y;
    f64 max_x; f64 max_y;
}

$enum: RTreeSplit : u8 { Quadratic = 0, RStar = 1, Linear = 2 }

$class: "RTree"[T] {
    $fn:"new"(u32 max_entries_per_node, RTreeSplit split <- RTreeSplit::RStar) -> RTree[T];     # min fill = 40% of max
    $fn:"bulk_load"($list[(BoundingBox2D, T)] items, u32 max_entries_per_node) -> RTree[T];     # STR (sort-tile-recursive), O(n log n)
    $fn:"insert"(BoundingBox2D bbox, T payload) -> void;
    $fn:"remove"(BoundingBox2D bbox, &T payload) -> bool;
    $fn:"query_intersecting"(BoundingBox2D region) -> $list[T];
    $fn:"query_contained"(BoundingBox2D region) -> $list[T];
    $fn:"nearest"(f64 x, f64 y, u32 k) -> $list[(T, f64)];                                    # best-first branch and bound on MINDIST
}

$class: "IntervalTree"[T] {
    # augmented balanced BST (AVL), each node stores max high of its subtree
    $fn:"new"() -> IntervalTree[T];
    $fn:"insert"(i64 low, i64 high, T payload) -> Result[void, AlgoError];                      # low <= high required
    $fn:"remove"(i64 low, i64 high, &T payload) -> bool;
    $fn:"query_overlapping"(i64 low, i64 high) -> $list[T];                                    # closed intervals; O(log n + k)
    $fn:"query_point"(i64 x) -> $list[T];
}

$class: "FenwickTree"[T: Numeric] {
    $field: $buf[T]: bit_array;
    $fn:"new"(u64 size) -> FenwickTree[T];
    $fn:"from_slice"(&$list[T] values) -> FenwickTree[T];                                    # O(n) build
    $fn:"add"(u64 idx, T delta) -> Result[void, AlgoError];
    $fn:"prefix_sum"(u64 idx) -> Result[T, AlgoError];                                       # sum of [0, idx]
    $fn:"range_sum"(u64 left, u64 right) -> Result[T, AlgoError];
    $fn:"lower_bound"(T target) -> u64;                                                      # smallest idx with prefix_sum >= target (non-negative deltas); binary lifting O(log n)
}

$class: "SparseTable"[T] {
    # idempotent monoid (min, max, gcd, bit-and): O(n log n) build, O(1) query
    $fn:"build"(&$list[T] values, fn(T, T) -> T combine) -> SparseTable[T];
    $fn:"query"(u64 lo, u64 hi) -> Result[T, AlgoError];                                     # [lo, hi), hi > lo
}
```

Invariants: R-tree nodes keep `min_fill <= entries <= max_entries` except the root; `RStar` split chooses the axis by minimum margin sum then the distribution by minimum overlap (ties by minimum area) and applies one forced-reinsert pass (30% farthest entries) per level per insertion. Interval-tree intervals are closed `[low, high]`; point-intervals (`low == high`) are legal; empty or inverted intervals return `Err(ERR_ALGO_RANGE_OUT_OF_BOUNDS)`.

```vetra
$test: "fenwick_matches_naive_prefix_sums" {
    $var: $list[i64] v <- [3, -1, 4, 1, -5, 9, 2, -6];
    $var: FenwickTree[i64] t <- FenwickTree[i64].from_slice(&v);
    $var: i64 naive <- 0;
    for (i in 0..v.len()) {
        naive += v[i];
        assert_eq(t.prefix_sum(i as u64).unwrap(), naive);
    }
    t.add(2u64, 10).unwrap();
    assert_eq(t.range_sum(2u64, 2u64).unwrap(), 14);
}
```

---

# 5. STRING AUTOMATA & PATTERN MATCHING ($std::algo::string)

Provides multi-pattern string matching and edit distance computations. All matchers operate on UTF-8 *bytes* (offsets are byte offsets) unless a function says `_chars`, in which case input is decoded to Unicode scalar values and offsets are scalar indices; the regular-expression engine lives in [`std-regex-library.md`](std-regex-library.md).

```vetra
$struct: MatchSpan {
    u32 pattern_index;
    u64 start_offset;
    u64 end_offset;
    string matched_text;
}

$enum: MatchKind : u8 { All = 0, LeftmostFirst = 1, LeftmostLongest = 2 }

$class: "AhoCorasick" {
    $field: *void automaton_trie_root;

    # trie + failure links + output links; dense transition table for <= 64K states, sparse otherwise
    $fn:"compile"($list[string] patterns, MatchKind kind <- MatchKind::All, bool ascii_case_insensitive <- false) -> Result[AhoCorasick, AlgoError];
    $fn:"find_all"(string text) -> $list[MatchSpan];
    $fn:"is_match"(string text) -> bool;
    $fn:"replace_all"(string text, &$list[string] replacements) -> Result[string, AlgoError];
    $fn:"stream_search"(&mut $buf[u8] stream_chunk) -> $list[MatchSpan];     # keeps automaton state across chunks; spans use absolute stream offsets
    $fn:"reset_stream"() -> void;
    $fn:"state_count"() -> u64;
    $fn:"clone_automaton"() -> AhoCorasick;                                  # shares the immutable tables, copies only the stream state
}

# single-pattern searchers (byte offsets)
$fn:"kmp_search"(string pattern, string text) -> $list[u64];                     # all (overlapping) occurrences, O(n+m)
$fn:"kmp_failure_table"(string pattern) -> $list[u64];
$fn:"boyer_moore"(string pattern, string text) -> Option[u64];                   # first occurrence; bad-char + good-suffix
$fn:"boyer_moore_horspool"(string pattern, string text) -> Option[u64];
$fn:"rabin_karp"(string pattern, string text, u64 modulus <- 0x1FFF_FFFF_FFFF_FFFFu64) -> $list[u64];   # rolling hash mod 2^61-1, verified on hit
$fn:"z_function"(string s) -> $list[u64];                                        # z[i] = LCP(s, s[i..])
$fn:"manacher"(string s) -> (u64 start, u64 len);                                # longest palindromic substring, O(n)

# suffix structures
$fn:"suffix_array"(string s) -> $list[u64];                                      # SA-IS, O(n)
$fn:"lcp_array"(string s, &$list[u64] sa) -> $list[u64];                         # Kasai, O(n)
$fn:"longest_repeated_substring"(string s) -> string;

# distances & alignments
$fn:"levenshtein_distance"(string s1, string s2) -> u64;                         # two-row DP (Myers bit-parallel when |pattern| <= 64)
$fn:"damerau_levenshtein"(string s1, string s2) -> u64;                          # optimal string alignment with adjacent transposition
$fn:"hamming_distance"(string s1, string s2) -> Result[u64, AlgoError];          # equal-length required (ERR_ALGO_DIMENSION_MISMATCH)
$fn:"jaro_winkler"(string s1, string s2, f64 prefix_scale <- 0.1) -> f64;        # in [0.0, 1.0]
$fn:"longest_common_subsequence"(string s1, string s2) -> string;                # Hirschberg linear-space reconstruction
$fn:"longest_common_substring"(string s1, string s2) -> string;                  # suffix-automaton, O(n+m)
$fn:"myers_diff"(&$list[string] a, &$list[string] b) -> $list[DiffOp];           # O(ND) shortest edit script

$enum: DiffOpKind : u8 { Keep = 0, Insert = 1, Delete = 2 }
$struct: DiffOp { DiffOpKind kind; u64 a_index; u64 b_index; }
```

Contracts: `kmp_search` returns overlapping hits in increasing order (`"aa"` in `"aaaa"` -> `[0,1,2]`); an empty pattern matches at every index `0..=len` (C++ `find("")` semantics) and is reported as one hit at `0` by `boyer_moore*` (first occurrence). `AhoCorasick.compile` with zero patterns, or any empty pattern while `kind != All`, is `Err(ERR_ALGO_PATTERN_SET_EMPTY)`. With `LeftmostLongest`, overlapping matches are suppressed and at each start offset the longest pattern wins (the lexer/tokeniser mode). `stream_search` never allocates per chunk after the first call (the output `$list` reuses its capacity); a match straddling two chunks is reported exactly once with absolute offsets.

```vetra
$test: "aho_corasick_streaming_split_match" {
    $var: AhoCorasick ac <- AhoCorasick.compile(["abcd", "cd"]).unwrap();
    $var: $buf[u8] c1 <- $buf::from_slice(b"xxab");
    $var: $buf[u8] c2 <- $buf::from_slice(b"cdyy");
    $var: $list[MatchSpan] h1 <- ac.stream_search(&mut c1);
    $var: $list[MatchSpan] h2 <- ac.stream_search(&mut c2);
    assert_eq(h1.len(), 0u64);
    assert_eq(h2.len(), 2u64);               # "abcd" at [2,6) and "cd" at [4,6)
    assert_eq(h2[0].start_offset, 2u64);
}
```

---

# 6. DYNAMIC PROGRAMMING & COMBINATORICS ($std::algo::dp, $std::algo::comb)

The opening scope of this library promises dynamic programming; the kernels are deliberately small, allocation-light, and exact (integer arithmetic checked, `ERR_ALGO_PATH_COST_OVERFLOW` on overflow).

```vetra
# --- $std::algo::dp ---
$fn:"longest_increasing_subsequence"[T: Comparable](&$list[T] data) -> $list[u64];        # indices, patience sorting O(n log n)
$fn:"knapsack_01"(&$list[u64] weights, &$list[u64] values, u64 capacity) -> Result[(u64 best, $list[u64] chosen), AlgoError];   # O(n*capacity) time, O(capacity) space (+bitset for reconstruction)
$fn:"knapsack_unbounded"(&$list[u64] weights, &$list[u64] values, u64 capacity) -> u64;
$fn:"subset_sum"(&$list[u64] items, u64 target) -> Option[$list[u64]];                    # bitset DP (u64 words), O(n*target/64)
$fn:"coin_change_min"(&$list[u64] coins, u64 amount) -> Option[u64];
$fn:"coin_change_count"(&$list[u64] coins, u64 amount) -> Result[u64, AlgoError];          # overflow -> ERR_ALGO_PATH_COST_OVERFLOW
$fn:"matrix_chain_order"(&$list[u64] dims) -> (u64 cost, $list[u64] split_table);          # O(n^3)
$fn:"max_subarray_sum"(&$list[i64] data) -> Result[(i64 sum, u64 lo, u64 hi), AlgoError];  # Kadane, ERR_ALGO_EMPTY_INPUT on empty

# --- $std::algo::comb ---
$fn:"next_permutation"[T: Comparable](&mut $list[T] data) -> bool;                        # false when wrapped to the first (sorted) permutation
$fn:"prev_permutation"[T: Comparable](&mut $list[T] data) -> bool;
$fn:"permutations"[T: Clone](&$list[T] data) -> $iter[$list[T]];                          # generator, lexicographic by index, n! items
$fn:"combinations"[T: Clone](&$list[T] data, u64 k) -> $iter[$list[T]];                   # C(n,k) items in lexicographic index order
$fn:"binomial"(u64 n, u64 k) -> Result[u64, AlgoError];                                   # exact, multiplicative form with gcd reduction
$fn:"factorial"(u32 n) -> Result[u64, AlgoError];                                         # n <= 20
```

`next_permutation` treats equal elements as indistinguishable (it enumerates *distinct* multiset permutations, as C++ `std::next_permutation` does). `permutations`/`combinations` are generator `$fn`s using `$yld` (COMPUTE per pull; see [`struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) section 3.1).

```vetra
$fn:"count_distinct_arrangements"(&$list[u8] letters) -> u64 {
    $var: $list[u8] work <- letters.clone();
    Sorter.sort[u8](&mut work);
    $var: u64 n <- 1u64;
    while (next_permutation[u8](&mut work)) { n += 1u64; }
    $ret n;
}

$test: "lis_and_permutations" {
    assert_eq(longest_increasing_subsequence[i32](&[10, 9, 2, 5, 3, 7, 101, 18]).len(), 4u64);
    assert_eq(count_distinct_arrangements(&[1u8, 1u8, 2u8]), 3u64);
    assert_eq(binomial(52u64, 5u64).unwrap(), 2598960u64);
    assert_eq(binomial(100u64, 50u64), Err(AlgoError::ERR_ALGO_PATH_COST_OVERFLOW));
}
```

---

# 7. RANDOMIZED ALGORITHMS ($std::algo::rand)

Pure algorithms over a caller-supplied generator; no hidden global state (the global `thread_rng` convenience is in [`$std::random`](../math/std-advanced-math-library.md)).

```vetra
$fn:"shuffle"[T, R: Rng](&mut $list[T] data, &mut R rng) -> void;                        # Fisher-Yates, unbiased via rejection-sampled index
$fn:"partial_shuffle"[T, R: Rng](&mut $list[T] data, u64 k, &mut R rng) -> void;          # first k positions uniformly random
$fn:"sample_indices"[R: Rng](u64 population, u64 k, &mut R rng) -> Result[$list[u64], AlgoError];   # Floyd's algorithm, O(k) expected
$fn:"reservoir_sample"[T, R: Rng](&mut $iter[T] source, u64 k, &mut R rng) -> $list[T];  # Algorithm L, O(k (1 + log(n/k)))

$class: "AliasSampler" {
    # Vose alias method: O(n) build, O(1) sample, exact for the given f64 weights (normalised internally)
    $fn:"new"(&$list[f64] weights) -> Result[AliasSampler, AlgoError];                     # empty/all-zero/negative/NaN -> ERR_ALGO_INVALID_ARGUMENT
    $fn:"sample"[R: Rng](&mut R rng) -> u64;
}
```

The `Rng` trait (`next_u64`) and the integer-range rejection (`Lemire` nearly-divisionless method) are defined in `$std::random`; `shuffle` consumes exactly `n-1` bounded draws, so a fixed seed reproduces the same permutation on every platform.

---

# 8. COMPUTATIONAL GEOMETRY & OPTIMIZATION ($std::algo::geo, $std::algo::opt)

## 8.1 Geometry kernels

```vetra
$struct: Point2D {
    f64 x;
    f64 y;
}

$struct: ConvexHullResult {
    $list[Point2D]: hull_vertices;     # counter-clockwise, no repeated first vertex, collinear points dropped
    f64 perimeter;
    f64 area;
}

$struct: Circle2D { Point2D center; f64 radius; }
$struct: Triangle { u64 a; u64 b; u64 c; }     # indices into the input point list

$enum: Orientation : i8 { Clockwise = -1, Collinear = 0, CounterClockwise = 1 }
$enum: PolygonLocation : u8 { Outside = 0, Boundary = 1, Inside = 2 }

# robust predicates (Shewchuk adaptive-precision: exact sign even for nearly collinear input)
$fn:"orient2d"(Point2D a, Point2D b, Point2D c) -> Orientation;
$fn:"in_circle"(Point2D a, Point2D b, Point2D c, Point2D d) -> i8;   # +1 if d strictly inside circumcircle of CCW (a,b,c)

$fn:"graham_scan"($list[Point2D] points) -> Result[ConvexHullResult, AlgoError];
$fn:"monotone_chain"($list[Point2D] points) -> Result[ConvexHullResult, AlgoError];     # Andrew; O(n log n), robust with orient2d
$fn:"closest_pair"(&$list[Point2D] points) -> Result[(u64, u64, f64), AlgoError];       # divide & conquer O(n log n)
$fn:"convex_diameter"(&ConvexHullResult hull) -> (u64, u64, f64);                       # rotating calipers O(h)
$fn:"min_enclosing_circle"(&$list[Point2D] points) -> Result[Circle2D, AlgoError];      # Welzl, expected O(n)
$fn:"point_in_polygon"(Point2D p, &$list[Point2D] polygon) -> PolygonLocation;          # winding number, handles boundary exactly
$fn:"polygon_area"(&$list[Point2D] polygon) -> f64;                                     # signed shoelace (CCW positive)
$fn:"polygon_centroid"(&$list[Point2D] polygon) -> Result[Point2D, AlgoError];
$fn:"segments_intersect"(Point2D a1, Point2D a2, Point2D b1, Point2D b2) -> bool;       # proper, endpoint-touching and collinear overlap all true
$fn:"segment_intersection"(Point2D a1, Point2D a2, Point2D b1, Point2D b2) -> Option[Point2D];
$fn:"delaunay_triangulation"(&$list[Point2D] points) -> Result[$list[Triangle], AlgoError];   # Bowyer-Watson with walk location, O(n log n) expected
```

Degenerate input: fewer than 3 distinct points, or all points collinear, make hull routines return `Ok` with the 1-2 extreme vertices, `area == 0.0`; `delaunay_triangulation` returns `Err(ERR_ALGO_SINGULAR_GEOMETRY)`. Duplicate input points are collapsed (first occurrence kept). Coordinates must be finite (`ERR_ALGO_INVALID_ARGUMENT` otherwise).

## 8.2 Optimisation kernels

```vetra
$fn:"simplex_optimize"(mut $buf[f64] objective, mut $buf[f64] constraints_matrix, mut $buf[f64] rhs) -> Result[$list[f64], AlgoError];
$fn:"nelder_mead"(fn(&$buf[f64]) -> f64 objective, &$buf[f64] x0, f64 tol <- 1.0e-8, u32 max_iter <- 2000u32) -> Result[NelderMeadResult, AlgoError];
$fn:"golden_section"(fn(f64) -> f64 f, f64 lo, f64 hi, f64 tol <- 1.0e-8) -> Result[f64, AlgoError];   # unimodal minimisation

$struct: NelderMeadResult { $list[f64]: x; f64 fx; u32 iterations; bool converged; }
```

`simplex_optimize` maximises `c^T x` subject to `A x <= b`, `x >= 0` by the two-phase revised simplex with Bland's anti-cycling rule after 50 degenerate pivots; infeasible or unbounded programs return `Err(ERR_ALGO_LP_INFEASIBLE_OR_UNBOUNDED)`. The tableau is row-major `$buf[f64]` in `$tier0_cache` when it fits in L2, else tiled. `nelder_mead` uses the standard coefficients (reflection 1, expansion 2, contraction 0.5, shrink 0.5), initial simplex step `5%` of each coordinate (or `0.00025` for zero coordinates), and stops when the simplex diameter and function spread are both below `tol`; the result carries `converged == false` at `max_iter` instead of an error. Large-scale constrained solvers, interior point, SQP and global optimisers belong to [`std-advanced-math-library.md`](../math/std-advanced-math-library.md).

## 8.3 Decision-tree histogram split & manifold affinity graph kernels (backing `$std::ml`)

```vetra
$cls: "FeatureHistogramSplitter" {
    $mtd: "quantize_bins_256"(&Mat[f64] X, u32 max_bins <- 256u) -> (Mat[u8] X_binned, $list[$arr[f64]] bin_thresholds);
    $mtd: "find_best_split_histogram"(&$arr[f64] gradients, &$arr[f64] hessians, &Mat[u8] X_binned, &$arr[u64] sample_indices, f64 l2_reg <- 1.0) -> (u32 best_feat, u8 best_bin, f64 best_gain);
    $mtd: "find_best_split_exact"(&$arr[f64] col_sorted, &$arr[f64] y_target, str criterion <- "gini") -> (f64 threshold, f64 impurity_decrease);
}

$cls: "AffinityGraphBuilder" {
    $mtd: "kneighbors_graph"(&Mat[f64] X, u32 n_neighbors, str mode <- "connectivity", str metric <- "minkowski") -> SparseMat[f64];
    $mtd: "radius_neighbors_graph"(&Mat[f64] X, f64 radius, str mode <- "connectivity") -> SparseMat[f64];
    $mtd: "floyd_warshall_geodesic"(&Mat[f64] dist_graph) -> Mat[f64];
}
```

`find_best_split_histogram` is the LightGBM/XGBoost-`hist` kernel: per feature it accumulates `(sum_grad, sum_hess, count)` into 256 bins (parallel over features, per-worker private histograms merged by the subtraction trick `child = parent - sibling`), then scans bins for the gain `0.5 * (G_L^2/(H_L+l2) + G_R^2/(H_R+l2) - G^2/(H+l2))`. `criterion` accepts `"gini"`, `"entropy"`, `"mse"`; any other string is rejected by `$std::ml` before the kernel is called (the kernel itself raises `ERR_ALGO_INVALID_ARGUMENT` as a `$panic` in the `debug` profile).

---

# 9. FORMAL STATE MACHINE: GRAPH PATHFINDING LIFECYCLE ($stmac)

The lifecycle of an exploratory A*/Dijkstra search is modeled by **`graph_pathfinding_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_path_uninit {
    $id: 0;
    $name: "PATH_UNINITIALIZED";
    $desc: "Graph, start node, and heuristic parameters unassigned";
}

$struct: $state_path_frontier_queued {
    $id: 1;
    $name: "FRONTIER_QUEUED";
    $desc: "Start node evaluated; initial priority queue frontier populated";
}

$struct: $state_path_relaxing_edges {
    $id: 2;
    $name: "RELAXING_EDGES";
    $desc: "Popping minimum cost node; evaluating and relaxing incident edges";
}

$struct: $state_path_goal_reached {
    $id: 3;
    $name: "GOAL_REACHED";
    $desc: "Goal node dequeued; reconstructing optimal path backwards";
}

$struct: $state_path_exhausted {
    $id: 4;
    $name: "FRONTIER_EXHAUSTED";
    $desc: "Frontier empty without reaching goal; no valid path exists";
}

$struct: $state_path_negative_cycle {
    $id: 5;
    $name: "NEGATIVE_CYCLE_DETECTED";
    $desc: "Bellman-Ford V-th relaxation detected negative-weight cycle";
}

# State machine declaration
$stmac: ($name <- "graph_pathfinding_fsm"; $model <- "graph-algorithms") {
    $current_state: &$state_path_uninit;

    $transition: ($from <- &$state_path_uninit, $to <- &$state_path_frontier_queued, $guard <- (start_node_valid == true)) {
        $current_state <- &$state_path_frontier_queued;
    }

    $transition: ($from <- &$state_path_frontier_queued, $to <- &$state_path_relaxing_edges, $guard <- (queue_non_empty == true)) {
        $current_state <- &$state_path_relaxing_edges;
    }

    $transition: ($from <- &$state_path_relaxing_edges, $to <- &$state_path_relaxing_edges, $guard <- (has_more_neighbors == true)) {
        $current_state <- &$state_path_relaxing_edges;
    }

    $transition: ($from <- &$state_path_relaxing_edges, $to <- &$state_path_goal_reached, $guard <- (current_node == goal_node)) {
        $current_state <- &$state_path_goal_reached;
    }

    $transition: ($from <- &$state_path_relaxing_edges, $to <- &$state_path_exhausted, $guard <- (queue_empty == true)) {
        $current_state <- &$state_path_exhausted;
    }

    $transition: ($from <- &$state_path_relaxing_edges, $to <- &$state_path_negative_cycle, $guard <- (negative_cycle_hit == true)) {
        $current_state <- &$state_path_negative_cycle;
    }
}
```

---

# 10. PARALLEL WORK-STEALING ALGORITHMS (`$std::algo::parallel`)

Provides high-throughput parallel divide-and-conquer and streaming algorithms accelerated across `$worker_pool` `$micro_routine` and `$nano_routine` workers under `$tc` work-stealing governance. **Execution class: ASYNC** - every entry point returns a `$handle` immediately; `await h` parks only the awaiting routine (the blocking-looking `par_sort(...)` of other languages never blocks an OS thread here). Result memory is owned by the caller.

| Algorithm | Execution Mode | Pipelining | Worker Decomposition |
| :--- | :--- | :--- | :--- |
| **`par_sort`** | `MIME` + `SIME` leaf sort | `parallel` | Sample-sort pivot partitioning via Chase-Lev `$micro_routine` forks + AVX-512 bitonic leaf `$pico_routine` |
| **`par_map`** | `SIME` / `MIME` | `parallel` | Adaptive work-stealing range splitting (`$par_for`) + SIMD chunk vectorization |
| **`par_reduce`** | Tree reduction | `serial` / `parallel` | Per-worker cache-padded partial accumulators combined via `$chan` tree |
| **`par_scan`** | Blelloch parallel prefix | `parallel` | Up-sweep / down-sweep staged across synchronized `$worker_pool` barriers |
| **`par_filter`** | Compaction pipeline | `parallel` | Parallel predicate evaluation (`$nano_routine`) then prefix-sum scatter write |

```vetra
$class: "ParallelPoolRunner" {
    $attr: pool_name: string;
    $attr: min_split_grain: uint32;       # smallest range handed to one worker (default 2048 elements)
}

$fn:"par_sort"[T: Comparable](&mut $list[T] slice, string tc_name, bool stable <- false) -> $handle[Result[SortMetrics, AlgoError]] {}
$fn:"par_map"[T, U](&$list[T] src, $nano_routine f, string tc_name) -> $handle[$list[U]] {}
$fn:"par_reduce"[T](&$list[T] src, T identity, $nano_routine op) -> $handle[T] {}
$fn:"par_scan"[T](&$list[T] src, $nano_routine op) -> $handle[$list[T]] {}
$fn:"par_filter"[T](&$list[T] src, $nano_routine pred) -> $handle[$list[T]] {}
```

Semantics: `par_reduce` requires `op` associative; it is **deterministic** (fixed left-to-right chunk tree, independent of steal order), so floating-point results are bit-reproducible across runs with the same `min_split_grain`; `par_scan` is exclusive/inclusive per `op` flag of the `$nano_routine` and has `O(n/p + log p)` span; `par_filter` is order-preserving. All five observe the enclosing routine's stop token between chunks: cancellation completes the handle with `Err(ERR_ALGO_CANCELLED)` (the output is valid-but-unspecified for `par_sort`, absent for the others). Work stealing victim order and watermarks are the `$tc` policy named by `tc_name`; see [`std-routines-library.md`](std-routines-library.md).

```vetra
$async $fn:"sorted_top_ten"(&mut $list[f64] samples) -> Result[$list[f64], AlgoError] {
    $var: $handle[Result[SortMetrics, AlgoError]] h <- par_sort[f64](samples, "tc_default_bulk");
    await h?;
    $ret Ok(samples.slice(samples.len() - 10u64, samples.len()).to_list());
}

$bench: "par_sort_vs_pdqsort_16m_f64"(iterations: 5, warmup: 1) {
    $var: $list[f64] v <- random_f64_list(16000000u64, seed <- 7u64);
    black_box(await par_sort[f64](&mut v, "tc_default_bulk"));
}
```

---

# 11. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy (one authoritative block; no duplicate symbols):

```vetra
$export: {
    $obj: {
        Sorter,
        Searcher,
        Graph,
        DisjointSet,
        KDTree,
        RTree,
        IntervalTree,
        FenwickTree,
        SegmentTree,
        MonoidSegmentTree,
        SparseTable,
        AhoCorasick,
        AliasSampler,
        ParallelPoolRunner,
        FeatureHistogramSplitter,
        AffinityGraphBuilder
    };
    $fn: {
        kmp_search,
        kmp_failure_table,
        boyer_moore,
        boyer_moore_horspool,
        rabin_karp,
        z_function,
        manacher,
        suffix_array,
        lcp_array,
        longest_repeated_substring,
        levenshtein_distance,
        damerau_levenshtein,
        hamming_distance,
        jaro_winkler,
        longest_common_subsequence,
        longest_common_substring,
        myers_diff,
        longest_increasing_subsequence,
        knapsack_01,
        knapsack_unbounded,
        subset_sum,
        coin_change_min,
        coin_change_count,
        matrix_chain_order,
        max_subarray_sum,
        next_permutation,
        prev_permutation,
        permutations,
        combinations,
        binomial,
        factorial,
        shuffle,
        partial_shuffle,
        sample_indices,
        reservoir_sample,
        orient2d,
        in_circle,
        graham_scan,
        monotone_chain,
        closest_pair,
        convex_diameter,
        min_enclosing_circle,
        point_in_polygon,
        polygon_area,
        polygon_centroid,
        segments_intersect,
        segment_intersection,
        delaunay_triangulation,
        simplex_optimize,
        nelder_mead,
        golden_section,
        par_sort,
        par_map,
        par_reduce,
        par_scan,
        par_filter,
        total_order_bits
    };
    $struct: {
        SortMetrics,
        Edge,
        PathResult,
        ComponentLabels,
        CsrGraph,
        SpatialPoint,
        BoundingBox2D,
        MatchSpan,
        DiffOp,
        Point2D,
        Circle2D,
        Triangle,
        ConvexHullResult,
        NelderMeadResult,
        $state_path_uninit,
        $state_path_frontier_queued,
        $state_path_relaxing_edges,
        $state_path_goal_reached,
        $state_path_exhausted,
        $state_path_negative_cycle
    };
    $enum: {
        AlgoError,
        SortOrder,
        SplitRule,
        Metric,
        RTreeSplit,
        MatchKind,
        DiffOpKind,
        Orientation,
        PolygonLocation
    };
    $stmac: {
        graph_pathfinding_fsm
    }
}
```

---

# 12. PRACTICAL INGESTION & USAGE EXAMPLES

## 12.1 High-Performance Multi-Pattern Matching (Aho-Corasick)
```vetra
at $env:$path::$default <- "std.algo" get { "AhoCorasick", "MatchSpan" }

$fn:"scan_security_tokens"(string source_code) -> void {
    $var: $list[string] threat_signatures <- [
        "AWS_SECRET_ACCESS_KEY",
        "PRIVATE_KEY",
        "BEGIN_RSA_PRIVATE_KEY",
        "DATABASE_PASSWORD"
    ];

    $var: AhoCorasick matcher <- AhoCorasick.compile(threat_signatures).unwrap();
    $var: $list[MatchSpan] hits <- matcher.find_all(source_code);

    for (h in hits) {
        $std::io::println("Security Alert: Found token '{h.matched_text}' at offset [{h.start_offset}:{h.end_offset}]");
    }
}
```

## 12.2 A* Pathfinding Over a Spatial Waypoint Network
```vetra
at $env:$path::$default <- "std.algo" get { "Graph", "PathResult" }

$fn:"calculate_fastest_route"() -> void {
    $var: Graph[string, f64] network <- Graph[string, f64].new();
    network.add_edge("Station_Alpha", "Station_Beta", 14.5).unwrap();
    network.add_edge("Station_Beta", "Station_Gamma", 22.0).unwrap();
    network.add_edge("Station_Alpha", "Station_Gamma", 40.0).unwrap();

    $match (network.dijkstra("Station_Alpha", "Station_Gamma")) {
        Ok(result) => {
            if (result.found) {
                $std::io::println("Optimal route found: Total cost = {result.total_cost}");
                for (node in result.path_nodes) {
                    $std::io::println(" -> {node}");
                }
            }
        },
        Err(e) => $std::io::eprintln("routing failed: {e}")
    }
}
```

## 12.3 Geometry: convex hull of a sensor cloud and a containment test
```vetra
at $env:$path::$default <- "std.algo" get { "monotone_chain", "point_in_polygon", "Point2D", "PolygonLocation" }

$fn:"is_inside_coverage"(&$list[Point2D] sensors, Point2D probe) -> Result[bool, AlgoError] {
    $var: ConvexHullResult hull <- monotone_chain(sensors.clone())?;
    $ret Ok(point_in_polygon(probe, &hull.hull_vertices) != PolygonLocation::Outside);
}

$test: "hull_of_square_with_interior_point" {
    $var: $list[Point2D] pts <- [
        Point2D { x: 0.0, y: 0.0 }, Point2D { x: 4.0, y: 0.0 },
        Point2D { x: 4.0, y: 4.0 }, Point2D { x: 0.0, y: 4.0 },
        Point2D { x: 2.0, y: 2.0 }
    ];
    $var: ConvexHullResult h <- monotone_chain(pts).unwrap();
    assert_eq(h.hull_vertices.len(), 4u64);
    assert_eq(h.area, 16.0);
    assert_eq(h.perimeter, 16.0);
}
```

## 12.4 Text diff of two configuration files
```vetra
at $env:$path::$default <- "std.algo" get { "myers_diff", "DiffOpKind" }

$fn:"summarize_change"(&$list[string] old_lines, &$list[string] new_lines) -> (u64, u64) {
    $var: u64 ins <- 0u64; $var: u64 del <- 0u64;
    for (op in myers_diff(old_lines, new_lines)) {
        $match (op.kind) {
            DiffOpKind::Insert => { ins += 1u64; },
            DiffOpKind::Delete => { del += 1u64; },
            DiffOpKind::Keep   => {}
        }
    }
    $ret (ins, del);
}
```

---

# 13. EXTENDED API REFERENCE: COMPLEXITY, ERRORS, SAFETY & PARITY (`$std::algo`)

## 13.1 Complexity & Stability Matrix

| API | Time (avg / worst) | Extra space | Stable | Notes |
| :--- | :--- | :-: | :-: | :--- |
| `Sorter.timsort` | O(n log n) / O(n log n) | O(n/2) | Yes | Run-detecting merge sort; O(n) on presorted input (C++ `std::stable_sort`, Python `list.sort`, Java `Arrays.sort(Object[])`) |
| `Sorter.quicksort` | O(n log n) / O(n log n) (introsort fallback to `heapsort` at depth 2*floor(log2 n)) | O(log n) | No | C++ `std::sort` |
| `Sorter.pdqsort` | O(n) on patterns / O(n log n) | O(log n) | No | Rust `sort_unstable`, Go `slices.Sort` |
| `Sorter.heapsort` | O(n log n) / O(n log n) | O(1) | No | |
| `Sorter.merge_sort_inplace` | O(n log n) / O(n log^2 n) | O(1) | Yes | SymMerge |
| `Sorter.radix_sort` | O(w n) | O(n) | Yes | LSD, 8-bit digits |
| `Sorter.counting_sort` / `bucket_sort` | O(n + k) / O(n) expected | O(n + k) | Yes | |
| `Sorter.simd_sort_*` | O(n log n) | O(1) | No | NaNs ordered last (total order) |
| `Sorter.argsort` | O(n log n) | O(n) | Yes | returns permutation; input untouched |
| `Searcher.binary_search` / `lower_bound` / `upper_bound` / `equal_range` | O(log n) | O(1) | - | C++ `std::lower_bound`, Rust `slice::binary_search`, Java `Arrays.binarySearch` |
| `Searcher.quickselect` | O(n) / O(n^2) (introselect with median-of-medians fallback gives O(n)) | O(1) | No | C++ `std::nth_element` |
| `Graph.dijkstra` | O((V+E) log V) | O(V) | - | requires non-negative weights |
| `Graph.bellman_ford` | O(V E) | O(V) | - | detects negative cycles |
| `Graph.floyd_warshall` / `johnson` | O(V^3) / O(V E log V) | O(V^2) | - | |
| `Graph.tarjan_scc` / `topological_sort` / `bridges` | O(V+E) | O(V) | - | |
| `Graph.kruskal_mst` / `prim_mst` | O(E log E) / O(E log V) | O(V) | - | |
| `Graph.hopcroft_karp` | O(E sqrt(V)) | O(V) | - | |
| `DisjointSet.find/union` | O(alpha(n)) amortised | O(n) | - | |
| `KDTree.build` / `nearest_neighbor` | O(n log n) / O(log n) avg | O(n) | - | degrades toward O(n) in high D |
| `RTree.insert` / `query_intersecting` | O(log_M n) / O(log n + k) typical | O(n) | - | `bulk_load` O(n log n) |
| `SegmentTree.range_query` / `range_update` | O(log n) | O(n) | - | lazy propagation |
| `FenwickTree.add` / `prefix_sum` | O(log n) | O(n) | - | |
| `SparseTable.query` | O(1) (build O(n log n)) | O(n log n) | - | idempotent ops only |
| `AhoCorasick.compile` / `find_all` | O(sum \|pattern\|) / O(\|text\| + matches) | O(sum \|pattern\|) | - | |
| `kmp_search` / `boyer_moore` / `rabin_karp` | O(n+m) / O(n/m) best, O(nm) worst / O(n+m) expected | O(m) | - | |
| `suffix_array` / `lcp_array` | O(n) / O(n) | O(n) | - | SA-IS / Kasai |
| `levenshtein_distance` / `longest_common_subsequence` | O(n m) | O(min(n,m)) | - | two-row DP; Hirschberg for LCS reconstruction |
| `graham_scan` / `monotone_chain` | O(n log n) | O(n) | - | |
| `closest_pair` / `delaunay_triangulation` | O(n log n) | O(n) | - | |
| `simplex_optimize` | exponential worst, polynomial typical | O(m n) | - | Bland fallback prevents cycling |
| `par_*` | O(n/p + log p) span | O(n) | `par_sort` optional | ASYNC |

## 13.2 Preconditions & Edge Cases

- **Comparator contract**: a user comparator MUST define a strict weak ordering. A violating comparator produces a deterministic but unspecified permutation and, in `debug` profile, raises `ERR_ALGO_COMPARATOR_INCONSISTENT`.
- **Empty and single-element input**: every sort and search returns immediately; `binary_search` on an empty slice returns `Err(0)` (insertion point 0, the `Err` arm of `Result[u64, u64]`).
- **`lower_bound` / `upper_bound`** return indices in `[0, len]`; `len` means "past the end".
- **NaN handling**: floating-point keys use IEEE-754 `totalOrder`; `-0.0 < +0.0`, NaN sorts last.
- **Graphs**: `dijkstra` on a graph with a negative edge returns `Err(ERR_ALGO_NEGATIVE_EDGE_WEIGHT)`; unreachable vertices report `PathResult.found == false` rather than an infinite sentinel; self-loops are permitted and parallel edges keep the minimum weight for shortest paths.
- **Overflow**: path sums use checked arithmetic for integer weights and raise `ERR_ALGO_PATH_COST_OVERFLOW` instead of wrapping; `f64` costs follow IEEE (overflow to `+inf` is reported as overflow too).
- **Cancellation**: all `par_*` entry points observe the enclosing `$routine` stop token between chunks; a cancelled call completes with `Err(ERR_ALGO_CANCELLED)` and leaves the output range in a valid-but-unspecified order. Sequential algorithms are not cancellable except through the cooperative `$yield` points of section 1.1.
- **Aliasing**: sorting takes `&mut`, so aliasing the input with a comparator capture is a borrow-check error, not UB; `sort_by_key` keys borrow elements immutably for the key call only.
- **Allocation failure**: algorithms that need `O(n)` scratch return `Err(ERR_ALGO_ALLOC_FAILED)` on `$vmem` exhaustion where their signature returns `Result`; `Sorter.timsort/radix_sort` (plain `SortMetrics`) degrade to `merge_sort_inplace`/`pdqsort` instead of failing.

## 13.3 Platform & numerics notes

- **x86-64**: `simd_sort_*` uses AVX-512 `vpcompressd`/`vpermt2d` bitonic stages when `avx512f+avx512vl` are present, AVX2 `vpmin/vpmax` otherwise, SSE4.1 as the floor; **ARM64**: NEON `smin/smax` and SVE2 `sel`/`compact`; **GPU/TPU**: not provided (sorting on accelerators is `$std::tensor::sort`).
- `radix_sort` on `f32/f64` maps bits `b -> b ^ ((b >> 63) * 0x7FFF_FFFF_FFFF_FFFF | 0x8000_0000_0000_0000)` (sign-flip transform) so the unsigned digit order equals `totalOrder`; the transform is inverted after the last pass.
- `orient2d`/`in_circle` use floating-point filters (error bounds `3.33e-16`, `1.11e-16`) before escalating to expansion arithmetic; their result is exact, hence independent of FMA contraction and `-ffast-math`-style flags (fast-math style optimisation options never apply inside `$std::algo::geo`).
- Graph path sums: for `f64` weights Dijkstra relaxes with `d[u] + w < d[v]`; the result is *not* required to equal a left-to-right re-summation of the returned path when `E = f32`/`f64` and weights span many orders of magnitude (ULP differences up to `(path_len)*eps`).

## 13.4 Error enum `AlgoError` (`E13380..E13399`)

> **Registry note (was R2-C2-01)**: band `E13380..E13399` (`AlgoError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

```vetra
@error_band("E13380..E13399")
$enum: AlgoError : u16 {
    ERR_ALGO_RANGE_OUT_OF_BOUNDS = 13380,
    ERR_ALGO_COMPARATOR_INCONSISTENT = 13381,
    ERR_ALGO_NEGATIVE_EDGE_WEIGHT = 13382,
    ERR_ALGO_PATH_COST_OVERFLOW = 13383,
    ERR_ALGO_NEGATIVE_CYCLE = 13384,
    ERR_ALGO_GRAPH_HAS_CYCLE = 13385,
    ERR_ALGO_CANCELLED = 13386,
    ERR_ALGO_DIMENSION_MISMATCH = 13387,
    ERR_ALGO_PATTERN_SET_EMPTY = 13388,
    ERR_ALGO_LP_INFEASIBLE_OR_UNBOUNDED = 13389,
    ERR_ALGO_EMPTY_INPUT = 13390,
    ERR_ALGO_INVALID_ARGUMENT = 13391,
    ERR_ALGO_ALLOC_FAILED = 13392,
    ERR_ALGO_SINGULAR_GEOMETRY = 13393,
    ERR_ALGO_NOT_SORTED = 13394
}
```

| Legacy ordinal | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_ALGO_001` | `ERR_ALGO_RANGE_OUT_OF_BOUNDS` | query range exceeds container length or `lo > hi` |
| `ERR_ALGO_002` | `ERR_ALGO_COMPARATOR_INCONSISTENT` | detected non-strict-weak ordering (debug profile) |
| `ERR_ALGO_003` | `ERR_ALGO_NEGATIVE_EDGE_WEIGHT` | `dijkstra` / `a_star` / `bidirectional_dijkstra` / Prim with invalid weights |
| `ERR_ALGO_004` | `ERR_ALGO_PATH_COST_OVERFLOW` | integer path / DP / binomial accumulation overflow |
| `ERR_ALGO_005` | `ERR_ALGO_NEGATIVE_CYCLE` | `bellman_ford` / `johnson` / `floyd_warshall` found a reachable negative cycle |
| `ERR_ALGO_006` | `ERR_ALGO_GRAPH_HAS_CYCLE` | `topological_sort` on a cyclic graph |
| `ERR_ALGO_007` | `ERR_ALGO_CANCELLED` | cooperative cancellation of a parallel algorithm |
| `ERR_ALGO_008` | `ERR_ALGO_DIMENSION_MISMATCH` | `KDTree` query dimension != `D`; `hamming_distance` unequal lengths |
| `ERR_ALGO_009` | `ERR_ALGO_PATTERN_SET_EMPTY` | `AhoCorasick.compile` given no patterns |
| `ERR_ALGO_010` | `ERR_ALGO_LP_INFEASIBLE_OR_UNBOUNDED` | `simplex_optimize` has no finite optimum |
| (new) | `ERR_ALGO_EMPTY_INPUT` | reduction over an empty list (`max_subarray_sum`, `min_enclosing_circle`, hull of 0 points) |
| (new) | `ERR_ALGO_INVALID_ARGUMENT` | NaN/non-finite weight or coordinate, `k > n`, zero/negative alias weights |
| (new) | `ERR_ALGO_ALLOC_FAILED` | scratch allocation failed on a `Result`-returning API |
| (new) | `ERR_ALGO_SINGULAR_GEOMETRY` | `delaunay_triangulation` on collinear/co-circular-degenerate input; zero-area polygon centroid |
| (new) | `ERR_ALGO_NOT_SORTED` | debug-profile check of a sortedness precondition (`binary_search` family, `merge`) failed |

Slots `E13395..E13399` are reserved for growth. The ordinals are **names only** (error document section 8.9): they never appear as numeric codes.

## 13.5 Thread-Safety & Memory Ownership

- Free functions (`kmp_search`, `levenshtein_distance`, ...) are pure and re-entrant.
- Immutable structures after `build` / `compile` (`KDTree`, `AhoCorasick` outside `stream_search`, `SparseTable`) are `Send + Sync`; mutating structures (`SegmentTree.range_update`, `FenwickTree.add`, `Graph.add_edge`, `DisjointSet.union`) are `Send` only and require external synchronisation (`$std::sync::RwLock`). `AhoCorasick.stream_search` mutates the stream state and is `Send` only; use one clone (`AhoCorasick.clone_automaton()` shares the immutable tables, copies only the 8-byte state) per stream.
- Sorting is **in-place** over a `&mut` slice borrow; scratch buffers are taken from the thread-local `$std::mem` arena ([`ArenaAllocator`](std-mem-library.md)) and released before return (arena `reset()` to the entry marker, so no per-call heap traffic).
- Result types (`PathResult`, `ConvexHullResult`, `MatchSpan` vectors) are **owned** by the caller.
- `Graph.to_csr()` snapshots adjacency into `(row_offsets: $buf[u64], targets: $buf[u32], weights: $buf[E])` in `$tier2_dram`; the snapshot is immutable and `Send + Sync`.

## 13.6 Parity with Other Standard Libraries

| Feature | C | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Sort | `qsort` | `std::sort`, `stable_sort`, `partial_sort` | `sorted`, `list.sort` | `sort`, `sort_unstable`, `sort_by_cached_key` | `Arrays.sort`, `Collections.sort` | `Sorter.*` |
| Binary search | `bsearch` | `lower_bound`, `binary_search`, `equal_range` | `bisect` | `binary_search`, `partition_point` | `Arrays.binarySearch` | `Searcher.*` |
| n-th element | - | `nth_element` | `heapq.nsmallest` | `select_nth_unstable` | - | `Searcher.quickselect` |
| Heap ops | - | `make_heap`, `push_heap` | `heapq` | `BinaryHeap` | `PriorityQueue` | [`BinaryHeap`](std-data-structures-library.md) |
| Permutations | - | `next_permutation` | `itertools.permutations` | `itertools` (3rd-party) | - | `next_permutation`, `permutations` |
| Shuffle / sample | - | `std::shuffle`, `std::sample` | `random.shuffle`, `random.sample` | `rand::seq::SliceRandom` | `Collections.shuffle` | `shuffle`, `reservoir_sample` |
| Shortest path | - | Boost.Graph | `networkx` (3rd-party) | `petgraph` (3rd-party) | JGraphT (3rd-party) | `Graph.dijkstra` |
| Union-find | - | Boost `disjoint_sets` | `scipy.cluster.hierarchy` (internal) | `petgraph::unionfind` | JGraphT `UnionFind` | `DisjointSet` |
| KD-tree / R-tree | - | Boost.Geometry `rtree` | `scipy.spatial.KDTree` | `kiddo`, `rstar` (3rd-party) | JTS `STRtree` | `KDTree`, `RTree` |
| Aho-Corasick | - | - | `pyahocorasick` | `aho-corasick` crate | - | `AhoCorasick` |
| Suffix array | - | - | `pydivsufsort` | `suffix_array` crate | - | `suffix_array` |
| Edit distance | - | - | `difflib`, `rapidfuzz` | `strsim` | Commons Text | `levenshtein_distance`, `jaro_winkler` |
| Convex hull / Delaunay | - | Boost.Geometry / CGAL | `scipy.spatial.ConvexHull`, `Delaunay` | `geo`, `spade` | JTS | `monotone_chain`, `delaunay_triangulation` |
| Simplex / Nelder-Mead | GSL | - | `scipy.optimize.linprog`, `minimize` | `argmin` | Commons Math | `simplex_optimize`, `nelder_mead` |
| Parallel algorithms | - | `std::execution::par` | `multiprocessing.Pool.map` | `rayon` (3rd-party) | `parallelStream` | `par_*` |

**Migration (equivalent -> Vetra):** `std::sort(v.begin(), v.end())` -> `Sorter.sort[T](&mut v)`; `std::stable_sort` -> `Sorter.sort[T](&mut v, stable <- true)`; `std::lower_bound(v.begin(), v.end(), x) - v.begin()` -> `Searcher.lower_bound[T](&v, x)`; Python `bisect.bisect_left(a, x)` -> `lower_bound`; Python `sorted(xs, key=f)` -> `Sorter.sort_by_cached_key` on a copy; Rust `v.sort_unstable_by_key(f)` -> `Sorter.sort_by_key`; Rust `v.select_nth_unstable(k)` -> `Searcher.quickselect`; Java `Arrays.parallelSort` -> `await par_sort(...)`; Boost `dijkstra_shortest_paths` -> `Graph.dijkstra_all`.

**Not provided (N-A):** Python GIL-bound `multiprocessing` pools (replaced by `par_*`); Java `Collections.synchronizedList` sorting (use `RwLock`); C `qsort_s` runtime-constraint handlers (errors are `Result`); `std::sort` on non-random-access ranges (Vetra sorts `$list`/`$buf` slices only, linked structures are sorted through `merge`-based `Sorter`-free routines in [`std-data-structures-library.md`](std-data-structures-library.md)).

## 13.7 Test & Benchmark Guidance

- **Differential testing**: compare `timsort`, `quicksort`, `pdqsort`, `heapsort`, `radix_sort` outputs on 10^6 random keys; stable sorts must preserve original index order for equal keys.
- **Adversarial inputs**: sorted, reverse-sorted, all-equal, organ-pipe, saw-tooth, and median-of-3 killer sequences must stay within 2x the random-input time for `quicksort` (introsort guard) and within 1.2x for `pdqsort` on the patterned inputs.
- **Property tests**: `lower_bound(x) <= upper_bound(x)`; `upper_bound - lower_bound == count(x)`; `Dijkstra == Bellman-Ford` distances on non-negative graphs; `AhoCorasick.find_all` equals the union of per-pattern `kmp_search`; hull is convex and contains all inputs (`orient2d >= 0` for each consecutive triple and every point left-of-or-on every edge).
- **Fuzzing**: `vetra fuzz` targets `sort_by` with random (possibly inconsistent) comparators - the result must be a permutation of the input with no crash and, in `debug`, `ERR_ALGO_COMPARATOR_INCONSISTENT` or success.
- **Benchmark protocol**: warm up 3 iterations, report the median of 11; pin to one core with `$std::concurrency` affinity; report cycles/element using [`$std::time::cycle`](std-time-library.md).

```vetra
at $env:$path::$default <- "std.algo" get { "Sorter", "Searcher" }

$fn:"verify_sorted_and_searchable"(&mut $list[i64] data) -> Result[bool, AlgoError] {
    Sorter.timsort[i64](data);
    $var: u64 i <- 1u;
    while (i < data.len()) {
        if (data[i - 1u] > data[i]) { $ret Err(AlgoError::ERR_ALGO_NOT_SORTED); }
        i <- i + 1u;
    }
    $var: Result[u64, u64] hit <- Searcher.binary_search[i64](data, data[data.len() / 2u]);
    $ret Ok(hit.is_ok());
}

$test: "radix_matches_pdq_on_random_u64" {
    $var: $list[u64] a <- random_u64_list(100000u64, seed <- 99u64);
    $var: $list[u64] b <- a.clone();
    Sorter.radix_sort_by_key[u64](&mut a, $lambda(x): *x);
    Sorter.pdqsort[u64](&mut b);
    assert_eq(a, b);
}
```

---

# 14. STANDARD `std::dsa` ALGORITHMS & STL `<algorithm>`/`<numeric>` LIBRARY SPECIFICATION (`$std::dsa::algorithms`)

- **NOTE**: Member #3 of the **`std::dsa`** package ([`std-data-structures-library.md`](std-data-structures-library.md)). Provides complete, exhaustive Vetra APIs (`$struct` + `$impl` + `$cls` stateful engines and `$fn` pure kernels), asymptotic time/space complexities, and `COMPUTE` / `ASYNC` Hyper-Async variants for every algorithm, design paradigm, mathematical/number-theoretic method, geometry solver, and C++ STL `<algorithm>`/`<numeric>` primitive in [`dsa.pdf`](../../../.dmp/.oth/.docs/dsa.pdf).
- **NOTE**: All methods adhere to Rule `R3-1` (implicit `$cslf` receiver inside `$impl`), strict weak ordering (`Ord`) / IEEE-754 `totalOrder` for floats (`NaN` rejected on graph/heap weights with `ERR_DATA_STRUCTURE_NAN_WEIGHT`), cooperative `$yield` every `2^14` element-steps in long sequential `COMPUTE` calls, and `$deque[work_steal]` execution for `*_async` / parallel variants.

---

## 14.0 Table of Contents

15. [Searching & Order-Statistic Algorithms (`$std::dsa::search`)](#15-searching--order-statistic-algorithms-stddsasearch)
16. [Sorting Algorithms (`$std::dsa::sort`)](#16-sorting-algorithms-stddsasort)
17. [Graph & Network Algorithms (`$std::dsa::graph_algo`)](#17-graph--network-algorithms-stddsagraph_algo)
18. [String, Pattern Matching & Compression Algorithms (`$std::dsa::string_algo`)](#18-string-pattern-matching--compression-algorithms-stddsastring_algo)
19. [Algorithmic Design Paradigms & DP Optimizations (`$std::dsa::paradigm`)](#19-algorithmic-design-paradigms--dp-optimizations-stddsaparadigm)
20. [Mathematical, Number-Theoretic, Numerical & Randomized Algorithms (`$std::dsa::math_nt`)](#20-mathematical-number-theoretic-numerical--randomized-algorithms-stddsamath_nt)
21. [Computational Geometry Algorithms (`$std::dsa::geo`)](#21-computational-geometry-algorithms-stddsageo)
22. [Exhaustive C++ STL `<algorithm>` & `<numeric>` Reference (`$std::dsa::stl_algo`)](#22-exhaustive-c-stl-algorithm--numeric-reference-stddsastl_algo)

---

# 15. Searching & Order-Statistic Algorithms (`$std::dsa::search`)

## 15.1 Linear & Interval Search

| Algorithm / Vetra API | Time Complexity | Space | Description & Mechanics |
| :--- | :---: | :---: | :--- |
| **Linear Search (Sequential)** `linear_search[T](s: &[T], target: &T)` | $O(n)$ | $O(1)$ | Sequential scan over unsorted sequences. |
| **Sentinel Linear Search** `sentinel_linear_search[T](s: &mut [T], target: T)` | $O(n)$ | $O(1)$ | Temporarily places `target` in trailing sentinel slot to eliminate loop-bounds branch on each step. |
| **Binary Search** `binary_search[T: Ord](s: &[T], target: &T)` *(+ `lower_bound`, `upper_bound`)* | $O(\log n)$ | $O(1)$ | Halves sorted range via branchless conditional-move index advancement. |
| **Meta Binary Search** `meta_binary_search[T: Ord](s: &[T], target: &T)` | $O(\log n)$ | $O(1)$ | One-sided / bitwise binary search building target index bit-by-bit from MSB to LSB. |
| **Ternary Search** `ternary_search(lo: f64, hi: f64, fn_u: fn(f64)->f64)` *(+ discrete)* | $O(\log_3 n)$ / $O(\log(W/\varepsilon))$ | $O(1)$ | Splits unimodal domain into thirds to locate maximum/minimum. |
| **Jump Search (Block Search)** `jump_search[T: Ord](s: &[T], target: &T)` | $O(\sqrt{n})$ | $O(1)$ | Steps ahead in fixed $\lfloor \sqrt{n} \rfloor$ blocks followed by localized linear scan. |
| **Interpolation Search** `interpolation_search[T](s: &[T], key: T)` | $O(\log \log n)$ avg, $O(n)$ worst | $O(1)$ | Proportional key-value probe estimation on uniformly distributed sorted numeric slices. |
| **Exponential Search (Galloping)** `exponential_search[T: Ord](s: &[T], target: &T)` | $O(\log i)$ | $O(1)$ | Galloping $1, 2, 4, 8 \dots$ range doubling until overshoot, then `binary_search` (`i` = target index). |
| **Fibonacci Search** `fibonacci_search[T: Ord](s: &[T], target: &T)` | $O(\log n)$ | $O(1)$ | Addition/subtraction-only partitioning along adjacent Fibonacci sequence intervals (no division/shift). |
| **Ubiquitous Binary Search & Fractional Cascading** (`FractionalCascadingCatalog`) | $O(k + \log n)$ | $O(\sum \|L_i\|)$ | Preprocesses $k$ cataloged sorted lists so multi-list lookup drops from $O(k \log n)$ to $O(k + \log n)$. |

## 15.2 Selection & Order Statistics

| Algorithm / Vetra API | Time Complexity | Space | Description & Mechanics |
| :--- | :---: | :---: | :--- |
| `quickselect[T: Ord](s: &mut [T], k: uint64) -> &T` | $O(n)$ avg, $O(n^2)$ worst | $O(1)$ | Hoare's partitioning algorithm selecting $k$-th smallest element in-place. |
| `median_of_medians[T: Ord](s: &mut [T], k: uint64) -> &T` | Worst $O(n)$ | $O(n)$ / $O(\log n)$ | BFPRT algorithm splitting arrays into groups of 5 to guarantee deterministic linear-time pivot. |
| `introselect[T: Ord](s: &mut [T], k: uint64) -> &T` | Worst $O(n)$ | $O(1)$ | Hybrid Quickselect falling back to Median-of-Medians (`BFPRT`) or Heapselect upon recursion depth limit. |
| `floyd_rivest_select[T: Ord](s: &mut [T], k: uint64) -> &T` | $n + \min(k, n-k) + o(n)$ cmp | $O(1)$ | Statistically sampled pivot bounds minimizing comparison count on large arrays. |
| `boyer_moore_majority[T: Eq](s: &[T]) -> Option[&T]` | $O(n)$ | $O(1)$ | Locates candidate occurring $> \lfloor n/2 \rfloor$ times via streaming counter cancellation. |
| `misra_gries_heavy_hitters[T: Eq](s: &[T], k: uint64) -> $list[(T, u64)]` | $O(n)$ | $O(k)$ | Generalizes Boyer-Moore to track all elements occurring $> n/k$ times in a stream. |

---

# 16. Sorting Algorithms (`$std::dsa::sort`)

## 16.1 Comparison-Based Elementary Sorts

| Algorithm / Vetra API | Best | Average / Worst | Space | Key Property / Variant Details |
| :--- | :---: | :---: | :---: | :--- |
| **Bubble Sort & Optimized Bubble Sort** (`bubble_sort`, `optimized_bubble_sort`) | $O(n)$ | $O(n^2)$ | $O(1)$ | Adjacent swap with early-exit clean-pass termination (`optimized`). |
| **Cocktail Shaker Sort (Bidirectional Bubble Sort)** (`cocktail_shaker_sort`) | $O(n)$ | $O(n^2)$ | $O(1)$ | Bidirectional pass clearing both large "rabbits" and small "turtles". |
| **Comb Sort** (`comb_sort`) | $O(n \log n)$ | $O(n^2)$ | $O(1)$ | Eliminates tail turtles using diminishing gap shrink factor `1.3`. |
| **Selection Sort & Double Selection Sort** (`selection_sort`, `double_selection_sort`) | $\Theta(n^2)$ | $\Theta(n^2)$ | $O(1)$ | Unstable $\Theta(n^2)$ compares with $O(n)$ swaps (`double`: min + max per pass). |
| **Insertion Sort & Binary Insertion Sort** (`insertion_sort`, `binary_insertion_sort`) | $O(n)$ | $O(n^2)$ | $O(1)$ | Stable shift sort; `binary_insertion_sort` uses binary search for insertion offset. |
| **Shell Sort** (`shell_sort(s, gap_seq)`) | $O(n \log n)$ | $O(n^{4/3})$ / $O(n \log^2 n)$ | $O(1)$ | Configurable gap schedule: `Shell`, `Hibbard`, `Knuth`, `Sedgewick`, `Ciura`, `Tokuda`. |
| **Gnome Sort & Odd-Even (Brick) Sort** (`gnome_sort`, `odd_even_brick_sort`) | $O(n)$ | $O(n^2)$ | $O(1)$ | Minimal local swap sort (`gnome`) and parallel-hardware odd/even phase sort (`brick`). |
| **Cycle Sort** (`cycle_sort`) | $\Theta(n^2)$ | $\Theta(n^2)$ | $O(1)$ | In-place permutation cycle decomposition achieving theoretical **minimum memory writes**. |

## 16.2 Comparison-Based Efficient & Hybrid Sorts ($O(n \log n)$)

| Algorithm / Vetra API | Time (Best / Avg / Worst) | Extra Space | Mechanics & Parity |
| :--- | :---: | :---: | :--- |
| **Merge Sort** (`merge_sort`: Top-Down, Bottom-Up, Natural, In-Place) | $\Theta(n \log n)$ | $O(n)$ ($O(1)$ in-place block) | Stable divide-and-conquer variants (`Natural` detects pre-sorted runs). |
| **Quicksort** (`quicksort`: Lomuto, Hoare, Dutch National Flag 3-Way) | $O(n \log n)$ / $O(n \log n)$ / $O(n^2)$ | $O(\log n)$ stack | Partition strategies (`3-Way Dutch National Flag` collapses duplicate-heavy inputs). |
| **Dual-Pivot Quicksort** (`dual_pivot_quicksort` — Yaroslavskiy's Algorithm) | $O(n \log n)$ | $O(\log n)$ | Splits range into 3 partitions with 2 pivots (Java `Arrays.sort` primitives parity). |
| **Heapsort & Smoothsort** (`heapsort`, `smoothsort`) | $\Theta(n \log n)$ ($O(n)$ Smoothsort best) | $O(1)$ | In-place binary heap or Leonardo-number heap (`Smoothsort` adapts to sortedness). |
| **Introsort (Introspective Sort)** (`introsort`) | $O(n \log n)$ | $O(\log n)$ | Hybrid Quicksort + Heapsort fallback (depth $> 2\lfloor \log_2 n \rfloor$) + Insertion Sort (`std::sort`). |
| **Pdqsort (Pattern-Defeating Quicksort)** (`pdqsort`) | $O(n)$ best / $O(n \log n)$ worst | $O(\log n)$ | Branchless block-partitioned hybrid accelerating sorted, reversed & duplicates (Rust `sort_unstable`). |
| **Timsort & Powersort** (`timsort`, `powersort`) | $O(n)$ best / $O(n \log n)$ worst | $O(n)$ | Stable adaptive Natural Merge + Binary Insertion + Galloping Mode (Python `sort` / Rust `sort`). |
| **Tree Sort & Patience Sorting** (`tree_sort`, `patience_sort`) | $O(n \log n)$ | $O(n)$ | Balanced-BST in-order dump (`TreeSort`) or greedy pile merge (`PatienceSort`, also computes LIS). |
| **Block Sort (WikiSort / GrailSort)** (`block_sort`) | $O(n \log n)$ | $O(1)$ | Stable internal-buffer block merge sort operating in strict constant auxiliary memory. |
| **Tournament Sort & Library Sort (Gapped Insertion Sort)** (`tournament_sort`, `library_sort`) | $O(n \log n)$ | $O(n)$ | Priority knockout tree (`Tournament`) & gapped high-probability insertion array (`Library`). |

## 16.3 Non-Comparison, Parallel & External Sorting

| Algorithm / Vetra API | Execution Class | Time / Depth | Space | Scope & Notes |
| :--- | :---: | :---: | :---: | :--- |
| **Counting Sort** (`counting_sort`), **Pigeonhole Sort** (`pigeonhole_sort`) | `COMPUTE` | $O(n + k)$ | $O(n + k)$ | Stable integer-frequency / auxiliary pigeonhole redistribution over range $[0, k]$. |
| **Radix Sort (LSD & MSD)** (`radix_sort_lsd`, `radix_sort_msd`) | `COMPUTE` | $O(d \cdot (n + b))$ | $O(n + b)$ | Byte-by-byte / digit-by-digit LSD & string/MSB MSD distribution sort. |
| **Bucket Sort (Bin Sort)** (`bucket_sort`), **Spreadsort** (`spreadsort`), **American Flag Sort** (`american_flag_sort`) | `COMPUTE` | $O(n)$ avg / hybrid | $O(n)$ / $O(1)$ in-place | Uniform distribution bins (`Bucket`), radix-comparison hybrids (`Spreadsort`, in-place `AmericanFlag`). |
| **Flashsort** (`flashsort`), **Bead Sort (Gravity Sort)** (`bead_sort`), **Burstsort** (`burstsort`) | `COMPUTE` | $O(n)$ uniform / $O(n \log n)$ | $O(m)$ / trie | In-place CDF classification (`Flashsort`), gravity sort (`BeadSort`), trie-bucket string sort (`Burstsort`). |
| **Bitonic Merge Sort** (`bitonic_merge_sort_async`), **Batcher's Odd-Even Mergesort** (`batcher_odd_even_mergesort_async`) | `ASYNC` | $O(\log^2 n)$ parallel depth | $O(1)$ device shared | Data-oblivious GPU (`$tier1_vram`) / FPGA / SIMD sorting networks. |
| **Sample Sort** (`sample_sort_async`) | `ASYNC` | $O(\frac{n}{p} \log \frac{n}{p})$ | $O(n)$ | Parallel Quicksort across $p$ cores using $p - 1$ global splitters. |
| **External $k$-Way Merge Sort** (`external_kway_merge_sort_async`) | `ASYNC` | $O(n \log n)$ (`k`-way merge) | Bounded RAM slab | Sorts multi-TB `$tier5_storage` datasets via sorted runs merged by $k$-way Min-Heap or **Loser Tree**. |

---

# 17. Graph & Network Algorithms (`$std::dsa::graph_algo`)

## 17.1 Traversal, Connectivity, SCC & DAG / Topological Sort

* **Traversal & Connectivity:**
  - `bfs(g, src)`, `zero_one_bfs(g, src)` ($O(V + E)$ using `$queue` or `$deque` for `{0, 1}` weights)
  - `bidirectional_bfs(g, src, dst)` ($O(b^d) \to O(b^{d/2})$ simultaneous meet-in-the-middle)
  - `dfs(g, src)` (classifies `tree`, `back`, `forward`, `cross` edges in $O(V + E)$) & `iterative_deepening_dfs` (`IDDFS`: DFS $O(d)$ space + BFS $O(b^d)$ completeness)
  - `kosaraju_scc(g)` (two DFS passes + transpose), `tarjan_scc(g)` (single DFS + low-link `$stack`), `gabow_scc(g)` (path-based dual `$stack` without explicit low-link) — all $O(V + E)$
  - `tarjan_bridges_and_articulation_points(g)` ($O(V + E)$ cut edges & cut vertices), `hopcroft_tarjan_biconnected_components(g)` ($O(V + E)$ edge stack partitioning), `solve_2sat(clauses)` (Implication Graph + SCC in $O(V + E)$)
* **Topological Sort & DAGs:**
  - `kahn_toposort(g)` (in-degree queue + cycle detection in $O(V + E)$), `dfs_postorder_toposort(g)`, `lex_smallest_toposort(g)` (Min-Heap in $O(V \log V + E)$), `critical_path_method(dag)` (Longest Path in DAG in $O(V + E)$).

## 17.2 Shortest Path Algorithms

| Algorithm / API | Edge Constraint | Time Complexity | Mechanics |
| :--- | :--- | :---: | :--- |
| `dijkstra(g, src)` *(+ `dijkstra_async`)* | Non-negative $w \ge 0$ | $O((V + E) \log V)$ (Binary Heap) / $O(E + V \log V)$ (Fib Heap) | Greedy priority-queue relaxation. |
| `dial_shortest_path(g, src, max_w)` | Integer $0 \le w \le W$ | $O(E + V \cdot W)$ | Circular bucketed queues avoiding log-factor heap overhead. |
| `astar_search(g, src, dst, h)` | Admissible/consistent heuristic $h$ | Best-first $f(n)=g(n)+h(n)$ | Informed heuristic search (w/ `ida_star`, `jump_point_search` symmetry breaking, `dstar_lite` incremental replanning). |
| `bellman_ford(g, src)` | Arbitrary signed $w$ | $O(V \cdot E)$ | Supports negative weights + detects reachable negative cycles (`ERR_DATA_STRUCTURE_NEGATIVE_CYCLE`). |
| `spfa(g, src)` | Arbitrary signed $w$ | $O(E)$ avg, $O(V \cdot E)$ worst | Queue-optimized Shortest Path Faster Algorithm. |
| `yen_k_shortest_paths(g, s, t, k)` & `eppstein(g, s, t, k)` | Non-negative | $O(k V (E + V \log V))$ / $O(E + V \log V + k)$ | Top $k$ loopless (`Yen`) or arbitrary (`Eppstein`) shortest paths. |
| `floyd_warshall(g)` | Negative edges allowed | $\Theta(V^3)$ time, $O(V^2)$ space | Dynamic programming All-Pairs Shortest Paths (APSP). |
| `johnson_apsp(g)` | Sparse w/ negative edges | $O(V^2 \log V + V E)$ | Reweights via Bellman-Ford potentials then runs $V$ Dijkstras. |
| `suurballe(g, s, t)` | Non-negative | $O((V + E) \log V)$ | Finds two edge-disjoint or vertex-disjoint paths of minimum combined cost. |

## 17.3 Minimum Spanning Trees, Directed Arborescences, Network Flows & Matching

* **MST & Steiner Trees:** `kruskal_mst(g)` ($O(E \log E)$ w/ DSU), `prim_mst(g)` ($O(E \log V)$ / $O(E + V \log V)$), `boruvka_mst(g)` ($O(E \log V)$ data-parallel), `reverse_delete_mst(g)`, `edmonds_chu_liu_arborescence(g, root)` (directed MST in $O(VE)$ or $O(E + V \log V)$), `karger_klein_tarjan_mst(g)` (expected linear $O(E)$ randomized MST), `dreyfus_wagner_steiner(g, terminals)` ($O(3^k V + 2^k V^2 + V E)$ Minimum Steiner Tree).
* **Network Flow, Cuts & Matching:**
  - `ford_fulkerson(g, s, t)` ($O(E \cdot |f^*|)$), `edmonds_karp(g, s, t)` ($O(V E^2)$), `dinic_maxflow(g, s, t)` ($O(V^2 E)$, $O(E \sqrt{V})$ unit nets), `push_relabel(g, s, t)` (Goldberg-Tarjan: $O(V^2 E)$ general, $O(V^3)$ FIFO, $O(V^2 \sqrt{E})$ Highest-Label), `isap_maxflow` & `mpm_maxflow`
  - **Min-Cut:** $s$-$t$ Min-Cut (Max-Flow Min-Cut theorem), `stoer_wagner_mincut(g)` (deterministic global min-cut $O(V E + V^2 \log V)$), `karger_stein_mincut(g)` (randomized $O(V^2 \log^3 V)$), `gomory_hu_tree(g)` ($V - 1$ max-flows encoding all $\binom{V}{2}$ cuts)
  - **Min-Cost Max-Flow (MCMF):** `successive_shortest_path_mcmf` (SPFA / Johnson potentials + Dijkstra) & `cycle_canceling_mcmf`
  - **Matching & Stable Marriage:** `hopcroft_karp(bip_g)` ($O(E \sqrt{V})$), `kuhn_bipartite(bip_g)` ($O(V E)$), `hungarian_assignment(cost_mat)` (Kuhn-Munkres $O(V^3)$), `edmonds_blossom(general_g)` ($O(V^2 E)$ general non-bipartite matching via odd-cycle blossom contraction), `gale_shapley_stable_matching(prefs)` ($O(V^2)$).

## 17.4 Cycles, Coloring, Tree Isomorphism & Advanced Tree Queries

* **Cycles, Tours & Coloring:** `hierholzer_eulerian(g)` ($O(E)$), `fleury_eulerian(g)` ($O(E^2)$), `floyd_cycle_detect` & `brent_cycle_detect` ($O(n)$ time, $O(1)$ space), `johnson_elementary_cycles(g)` ($O((V + E)(c + 1))$), `karp_min_mean_cycle(g)` ($O(V E)$), `welsh_powell_coloring`, `dsatur_coloring`, `bron_kerbosch_cliques(g)` (w/ pivoting), `prufer_encode` / `prufer_decode`, `ahu_tree_isomorphism(t1, t2)` ($O(V)$).
* **Advanced Tree Queries:**
  - `BinaryLiftingLca` ($O(n \log n)$ build, $O(\log n)$ query), `EulerTourRmqLca` / `FarachColtonBenderLca` ($O(n)$ build, $O(1)$ query), `tarjan_offline_lca` ($O(n \alpha(n))$ w/ DSU)
  - `HeavyLightDecomposition` (`HLD`, $O(\log^2 n)$ path queries/updates), `CentroidDecomposition` ($O(n \log n)$ path counting), `dsu_on_tree_sack` ($O(n \log n)$ offline small-to-large subtree queries), `LinkCutTree` (Sleator-Tarjan) & `EulerTourTree` ($O(\log n)$ amortized dynamic trees).

---

# 18. String, Pattern Matching & Compression Algorithms (`$std::dsa::string_algo`)

| Category | Algorithm / API | Complexity | Notes & Mechanics |
| :--- | :--- | :---: | :--- |
| **Exact Match** | `naive_match`, `kmp_search`, `z_algorithm`, `boyer_moore`, `boyer_moore_horspool`, `rabin_karp`, `aho_corasick_match`, `bitap_match`, `two_way_match` | $O(nm)$ naive; $\Theta(n+m)$ KMP/Z/Two-Way; $O(n+m+z)$ Aho-Corasick; sublinear $O(n/m)$ avg BM/BMH | `Bitap` supports bit-parallel $k$-mismatch queries; `Two-Way` matches in $O(n+m)$ time & $O(1)$ space (glibc `strstr`/Rust). |
| **Palindromes, Suffixes & Lex** | `manacher_palindromes`, `PalindromicTree` (`Eertree`), `ukkonen_suffix_tree`, `sais_suffix_array` / `dc3_skew`, `kasai_lcp`, `booth_min_rotation`, `duval_lyndon` | $\Theta(n)$ Manacher/Ukkonen/SA-IS/Kasai/Booth/Duval; $O(n \log \|\Sigma\|)$ Eertree | Linear-time suffix tree/array, LCP construction, minimal cyclic rotation, and Lyndon factorization. |
| **Approx, Phonetics & Compression** | `needleman_wunsch`, `smith_waterman`, `hirschberg_lcs_edit`, `myers_diff`, `soundex`, `metaphone`, `jaro_winkler`, `huffman_codec`, `arithmetic_codec`, `ans_codec`, `lz77`/`lz78`/`lzw`/`lzss`/`lzma`, `bwt_transform`, `mtf_transform` | $O(nm)$ / $O(\min(n,m))$ space (`Hirschberg`); $O((n+m)D)$ (`Myers`) / bit-parallel $O(\lceil m/w \rceil n)$ | Sequence alignment (`NW`/`SW`), linear-space diff (`Hirschberg`/`Myers`), phonetic/fuzzy metrics, entropy (`Huffman`/`Arithmetic`/`ANS` powering Zstd/LZFSE), Lempel-Ziv compressors, `BWT` + `MTF` (`bzip2`/FM-index). |

---

# 19. Algorithmic Design Paradigms & DP Optimizations (`$std::dsa::paradigm`)

* **Divide & Conquer:** `MasterTheoremSolver` & `AkraBazziSolver` ($T(n) = aT(n/b) + f(n)$); Fast Multiplication (`karatsuba_mul` $O(n^{\log_2 3})$, `toom_cook_mul` $O(n^{1.465})$, `schonhage_strassen_mul` / `harvey_hoeven_mul` $O(n \log n)$); Fast Matrix Mul (`strassen_matmul` $O(n^{\log_2 7}) \approx O(n^{2.807})$, `coppersmith_winograd_variants`); Transforms (`cooley_tukey_fft`, `ntt_convolve`, `fwht_convolve`, `sos_dp` $O(n \log n)$ XOR/AND/OR); `cdq_divide_and_conquer` ($O(n \log^2 n)$ offline 3D partial order & dynamic-to-static queries).
* **Dynamic Programming Catalog:**
  - *Sequence & Subarray:* Kadane's Maximum Subarray (`kadane_max_subarray` $O(n)$), Longest Increasing Subsequence (`lis_patience` $O(n \log n)$), Longest Common Subsequence (`lcs_dp` $O(nm)$), Levenshtein Edit Distance (`levenshtein_edit_distance`), Egg Dropping (`egg_dropping`), Word Break (`word_break`), Interleaving Strings (`interleaving_strings`).
  - *Knapsack Family:* 0/1 Knapsack (`knapsack_01`), Unbounded Knapsack (`unbounded_knapsack`), Bounded Knapsack (`bounded_knapsack`: binary lifting & monotonic queue), Subset Sum (`subset_sum_bitset`), Fractional Knapsack (`fractional_knapsack`).
  - *Interval & Partition:* Matrix Chain Multiplication (`matrix_chain_mul`), Optimal Binary Search Tree (`optimal_bst`: Knuth $O(n^2)$), Burst Balloons (`burst_balloons`), Minimum Cost Polygon Triangulation (`min_polygon_triangulation`), Palindrome Partitioning (`palindrome_partitioning`).
  - *Tree DP & Rerooting:* All-Roots Tree DP / Rerooting Technique — Independent Set (`independent_set`), Tree Diameter (`tree_diameter`), Subtree Distances (`subtree_distances`).
  - *Bitmask & Broken Profile:* Held-Karp Traveling Salesperson (`held_karp_tsp`, $O(n^2 2^n)$), Minimum Weight Perfect Matching (`min_weight_perfect_matching`), Domino Tiling on grids (`domino_tiling_profile`).
  - *Digit DP:* bounded $[L, R]$ counting with tight-bound flag.
* **DP Optimizations:**
  - `ConvexHullTrick` & `LiChaoTree` ($O(n^2) \to O(n \log n)$ or $O(n)$ for $dp[i] = \min_{j < i}(m_j x_i + c_j)$)
  - Divide and Conquer DP Optimization (`divide_and_conquer_dp`: $O(k n^2) \to O(k n \log n)$ via monotonic split $opt[i][j] \le opt[i][j+1]$)
  - Knuth-Yao Quadrangle Inequality Optimization (`knuth_yao_dp`: $O(n^3) \to O(n^2)$ under quadrangle inequality & monotonicity)
  - Aliens Trick / WQS Binary Search / Lagrangian Relaxation (`aliens_trick_wqs_search`: removes exact $k$-cardinality constraint by binary searching penalty $\lambda$)
  - `SlopeTrick` (convex piecewise-linear functions via dual priority queues of slope-change points).
* **Greedy, Backtracking, Exact Cover & Game-Tree Search:**
  - Activity Selection (`activity_selection`), Interval Scheduling (`interval_scheduling`), Interval Partitioning (`interval_partitioning`), Job Sequencing with Deadlines (`job_sequencing_deadlines`: DSU/priority queue), Matroid & Greedoid Optimization (`matroid_intersection` / `greedoid_optimize`).
  - `n_queens_solver`, `sudoku_solver`, `knights_tour_solver`, `algorithm_x_dlx` (**Algorithm X & Dancing Links (DLX)** via toroidal doubly-linked lists with $O(1)$ pointer restoration), `meet_in_the_middle` ($O(2^n) \to O(2^{n/2} \log(2^{n/2}))$ for $n \le 40$), `branch_and_bound`, `minimax_alpha_beta`, `monte_carlo_tree_search` (`MCTS`).

---

# 20. Mathematical, Number-Theoretic, Numerical & Randomized Algorithms (`$std::dsa::math_nt`)

* **Number Theory & Cryptography:** Euclidean & Extended Euclidean (`gcd_euclid`, `extended_euclid` $ax + by = \gcd(a,b)$), Binary GCD / Stein's Algorithm (`binary_gcd_stein`); Sieve of Eratosthenes (`sieve_eratosthenes` $O(N \log \log N)$), Linear Sieve / Euler's Sieve (`linear_sieve_euler` $O(N)$ + $\phi(n), \mu(n)$), Sieve of Atkin (`sieve_atkin`); Binary Exponentiation & Montgomery Multiplication (`mod_pow_binary` $a^b \bmod m$, `montgomery_mul`); Chinese Remainder Theorem & Garner's Algorithm (`chinese_remainder`, `garner_crt`); Miller-Rabin, Solovay-Strassen & AKS Primality (`is_prime_miller_rabin`, `solovay_strassen`, `aks_primality`); Pollard's Rho, Pollard's $p-1$, Dixon's & Quadratic Sieve Factorization (`pollard_rho_factor`, `pollard_p_minus_1`, `dixon_factor`, `quadratic_sieve`); Baby-Step Giant-Step (Shanks), Pollard's Rho for Logarithms & Pohlig-Hellman (`bsgs_discrete_log`, `pollard_rho_log`, `pohlig_hellman`); Tonelli-Shanks & Cipolla's Modular Square Root (`tonelli_shanks_sqrt`, `cipolla_mod_sqrt` $x^2 \equiv n \pmod p$).
* **Linear Algebra & Numerical Methods:** `gaussian_elimination` / `gauss_jordan` (Real, Modular, and **`gf2_xor_basis`**), `lu_decomp`, `cholesky_decomp`, `qr_gram_schmidt` / `qr_householder`, `svd_decomp`; `newton_raphson`, `secant_method`, `bisection_root`; `simpson_integrate`, `adaptive_simpson`, `gaussian_quadrature`; `simplex_lp` (Dantzig) & `interior_point_lp`.
* **Randomized, Streaming & Offline Range:** `fisher_yates_shuffle` ($\Theta(n)$), `reservoir_sampling_r` ($O(n)$) & `reservoir_sampling_l` ($O(k(1 + \log(n/k)))$); `freivalds_matmul_verify` ($O(n^2)$), `schwartz_zippel_pit`, `simulated_annealing`, `genetic_algorithm`; `sqrt_decomposition`, `mo_algorithm`, `mo_with_updates`, `mo_on_trees` ($O((N + Q)\sqrt{N})$ offline block query reordering).

---

# 21. Computational Geometry Algorithms (`$std::dsa::geo`)

| Algorithm / API | Time Complexity | Semantics |
| :--- | :---: | :--- |
| `orient_ccw(a, b, c)`, `segments_intersect`, `bentley_ottmann_intersections` | $O(1)$ / $O((n+k)\log n)$ | Orientation cross-product predicate + sweep-line segment intersection enumeration. |
| `convex_hull_graham`, `convex_hull_andrew_monotone`, `convex_hull_jarvis`, `convex_hull_quickhull`, `convex_hull_chan` | $O(n \log n)$ / $O(nh)$ / **$O(n \log h)$ Chan** | Planar convex hull construction (sorted, gift-wrapping, D&C, optimal output-sensitive). |
| `rotating_calipers_diameter` *(Shamos)* | $O(n)$ post-hull | Diameter (farthest point pair), minimum bounding box area/perimeter, and convex polygon separation distance. |
| `closest_pair_of_points` | $O(n \log n)$ | Divide-and-conquer strip merge or plane-sweep closest pair. |
| `point_in_polygon_ray` / `winding_number`, `polygon_area_shoelace` | $O(n)$ ($O(\log n)$ convex) | Even-odd ray casting, winding number inclusion test, and signed polygon area (`Shoelace`). |
| `fortune_voronoi_diagram`, `bowyer_watson_delaunay` | $O(n \log n)$ | Sweep-line Voronoi tessellation & dual Delaunay triangulation. |
| `ear_clipping_triangulate`, `seidel_triangulate`, `monotone_triangulate`, `welzl_min_enclosing_circle` | $O(n^2)$..$O(n \log n)$ / **$O(n)$ expected Welzl** | Polygon triangulation variants and randomized linear-time Minimum Enclosing Circle. |
| `minkowski_sum_convex`, `half_plane_intersection` | $O(n + m)$ / $O(n \log n)$ | Convex configuration-space obstacle sums & half-plane linear feasible region construction. |

---

# 22. Exhaustive C++ STL `<algorithm>` & `<numeric>` Reference (`$std::dsa::stl_algo`)

Every standardized function template across `<algorithm>`, `<numeric>`, and `std::ranges` (C++98 through C++23) is exported in `$std::dsa::stl_algo` with identical names (`COMPUTE` sequential; `ASYNC` when invoked with `ParPolicy` execution policy):

| Category | Exhaustive Function Surface Exported in `$std::dsa::stl_algo` |
| :--- | :--- |
| **Non-Modifying Sequence (19)** | `all_of`, `any_of`, `none_of`, `for_each`, `for_each_n`, `count`, `count_if`, `mismatch`, `find`, `find_if`, `find_if_not`, `find_end`, `find_first_of`, `adjacent_find`, `search`, `search_n`, `starts_with` *(C++23)*, `ends_with` *(C++23)*, `contains` *(C++23)* |
| **Modifying Sequence (32)** | `copy`, `copy_if`, `copy_n`, `copy_backward`, `move`, `move_backward`, `fill`, `fill_n`, `transform`, `generate`, `generate_n`, `remove`, `remove_if`, `remove_copy`, `remove_copy_if`, `replace`, `replace_if`, `replace_copy`, `replace_copy_if`, `swap`, `swap_ranges`, `iter_swap`, `reverse`, `reverse_copy`, `rotate`, `rotate_copy`, `shift_left` *(C++20)*, `shift_right` *(C++20)*, `shuffle`, `sample` *(C++17)*, `unique`, `unique_copy` |
| **Partitioning (5)** | `is_partitioned`, `partition`, `partition_copy`, `stable_partition`, `partition_point` |
| **Sorting (7)** | `is_sorted`, `is_sorted_until`, `sort`, `partial_sort`, `partial_sort_copy`, `stable_sort`, `nth_element` |
| **Binary Search (4)** | `lower_bound`, `upper_bound`, `binary_search`, `equal_range` |
| **Set & Merge (7)** | `merge`, `inplace_merge`, `includes`, `set_difference`, `set_intersection`, `set_symmetric_difference`, `set_union` |
| **Heap Operations (6)** | `is_heap`, `is_heap_until`, `make_heap`, `push_heap`, `pop_heap`, `sort_heap` |
| **Min / Max / Comparison (10)** | `max`, `max_element`, `min`, `min_element`, `minmax`, `minmax_element`, `clamp` *(C++17)*, `equal`, `lexicographical_compare`, `lexicographical_compare_three_way` *(C++20)* |
| **Permutations (3)** | `is_permutation`, `next_permutation`, `prev_permutation` |
| **Numeric `<numeric>` (14)** | `iota`, `accumulate`, `reduce` *(C++17)*, `transform_reduce` *(C++17)*, `inner_product`, `adjacent_difference`, `partial_sum`, `inclusive_scan` *(C++17)*, `exclusive_scan` *(C++17)*, `transform_inclusive_scan` *(C++17)*, `transform_exclusive_scan` *(C++17)*, `gcd` *(C++17)*, `lcm` *(C++17)*, `midpoint` *(C++20)* |

---

# 23. STANDARD EXHAUSTIVE GRAPH ALGORITHMS & GENERATORS ($std::graph::algo & gen)

- **NOTE**: Member #3 of the **`std-graph-tree`** (`$std::graph` / `$std::tree`) Standard Library Package ([`std-data-structures-library.md`](std-data-structures-library.md), `$default` scope).
- **NOTE**: Delivers complete Vetra parity across **NetworkX**, **igraph**, **graph-tool / NetworKit**, **Boost Graph**, **petgraph**, **JGraphT** and **Guava Graph**: **Traversals**, **Shortest Paths & Routing** (`Dijkstra`, `A*`, `0-1 BFS`, `Dial`, `Bellman-Ford`, `SPFA`, `Goldberg-Radzik`, `Floyd-Warshall`, `Johnson`, `Yen/Eppstein K-Shortest`, `Delta-Stepping`, `Contraction Hierarchies`, `ALT`), **MST / Directed Arborescence / Steiner / DAGs / Cycles** (`Kruskal`, `Prim`, `Boruvka`, `Chu-Liu/Edmonds`, `Kahn`, `Johnson Simple Cycles`, `Cycle Basis`, `Transitive Closure/Reduction`), **Connectivity & Decompositions** (`Tarjan/Kosaraju SCC`, `Articulation`, `Bridges`, `Block-Cut Tree`, `SPQR Tree`, `K-Core`, `K-Truss`, `Stoer-Wagner`, `Karger-Stein`, `Gomory-Hu Cut Tree`, `Lengauer-Tarjan Dominators`, `Chordal MCS / Treewidth`), **Network Flows & Matchings** (`Edmonds-Karp`, `Dinic`, `HLPP Push-Relabel`, `Boykov-Kolmogorov`, `MCMF SSP`, `Capacity Scaling`, `Network Simplex`, `Hopcroft-Karp`, **Edmonds' Blossom**, `Hungarian`, `Jonker-Volgenant`, `Gale-Shapley`), **Centrality & Metrics** (`PageRank`, `Personalized PageRank`, `HITS`, `Brandes Betweenness`, `Eigenvector`, `Katz`, `Closeness`, `Harmonic`, `Subgraph`, `Communicability`, `VoteRank`, `Wiener Index`), **Community Detection, Coloring, Planarity, Isomorphism, Cliques, Eulerian/Hamiltonian, TSP & Link Prediction** (`Louvain`, `Leiden`, `Girvan-Newman`, `LPA`, `Infomap`, `MCL`, `DSATUR`, `Boyer-Myrvold Planarity`, `VF2/VF2++`, `Bliss`, `Weisfeiler-Lehman Hash`, `GED`, `Bron-Kerbosch`, `Held-Karp`, `Christofides`, `Hierholzer`, `Chinese Postman`), **Synthetic Graph & Tree Generators and graph operators** (`$std::graph::gen`, `$std::graph::ops`) and **graph layout** (`$std::graph::layout`).
- **NOTE**: Sparse matrix linear-algebra graph kernels (`SparseCSGraph`) live in [`$std::linalg::csgraph`](../math/std-linalg-vectors-matrices-library.md); dynamic/spatial/persistent trees live in [`std-data-structures-library.md`](std-data-structures-library.md); and the graph exceptions `E8101..E8116` (legacy struct set: `GraphError`, `NetworkXNoPath`, `NetworkXUnfeasible`, `NetworkXNoCycle`, `NodeNotFound`, `EdgeNotFound`, `AmbiguousSolution`, `CycleDetectedError`, `NegativeCycleError`, ..., see Section 2.4) live in [`std-errors-library.md`](../core/std-errors-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Traditional dunder syntax is strictly forbidden in runtime scopes.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE (execution model, Hyper-Async)**: every algorithm in this document is class **`COMPUTE`** (runs on the calling routine; never parks; never a `SYNC-GATE`) and yields cooperatively to the `$tc` every `4096` edge relaxations / frontier expansions (`$yield`), so even a `10^9`-edge run does not starve other routines. Algorithms whose cost is super-linear or that need off-host graph data have an **`*_async` twin** returning `$handle[Result[T, E]]` completing via `$intr_cycle`: the twin takes the identical parameters plus a trailing `AlgoCtx ctx <- AlgoCtx::default()` (Section 2.2). Graph data that lives on `$tier3_cxl`/`$tier5_storage` (mmap'd `.vgr`) is staged through a `$tier2_dram` bounce buffer by the `*_async` form only; calling the plain form on such a store is permitted but returns `ERR_GALGO_INVALID_ARGUMENT` if a page fault would be required inside a `COMPUTE` section. The `*_async` twins are listed per sub-namespace in Section 1.1; trivial `O(V)` helpers have none.
- **NOTE (error band)**: this document owns the numeric enum `GraphAlgoError` (`@error_band("E8130..E8159")`, graph band `E8100..E8199`; `E8101..E8116` stay the reserved legacy struct set, `E8117..E8128` are proposed for the gradient-tree catalogue, `E8160..E8179` belong to `GraphStoreError`). See Section 2.4.

> **Round-2 coverage**: NetworkX algorithms index (traversal, shortest paths, flow, matching, centrality, community, clique, coloring, cycles/DAG, isomorphism, link prediction, distance measures, Eulerian, similarity, structural/approximation, operators, generators), igraph analytics (motifs, coreness, hub score, rewire, layouts), Boost.Graph algorithm list (bandwidth orderings, `r_c_shortest_paths`, `howard_cycle_ratio`, planar drawing, `maximum_adjacency_search`), petgraph `algo` (`feedback_arc_set`, `has_path_connecting`, `k_shortest_path`, `tred`), JGraphT (`ContractionHierarchy`, `Eppstein`, `TreeSkeleton`), Guava (`Graphs.reachableNodes`, `transitiveClosure`).

## 23.0 TABLE OF CONTENTS

24. Sub-namespace layout, complexity overview, execution classes
25. Result structs, `AlgoCtx`, determinism, error enum (`GraphAlgoError`)
26. Traversals and shortest-path routing
27. Spanning trees, DAGs, cycles, connectivity and decompositions
28. Network flows, min-cost flows and matchings
29. Centrality and structural metrics
30. Community detection, clustering, similarity
31. Coloring, cliques, planarity, isomorphism, Eulerian/Hamiltonian, TSP, link prediction
32. Generators and graph operators
33. Layout (`$std::graph::layout`)
34. Formal state machine
35. Export and worked example
36. Reference addendum: parity map, contracts, edge cases, examples, tests

---

# 24. SUB-NAMESPACE LAYOUT & ASYMPTOTIC COMPLEXITY OVERVIEW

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

## 24.1 Execution classes and `*_async` twins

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

# 25. RESULT STRUCTS, `AlgoCtx` & ERRORS

## 25.1 Result structs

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

## 25.2 `AlgoCtx` and determinism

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

- **Determinism contract**: with `deterministic <- true` (default) every algorithm returns bit-identical results for equal `(graph, params, seed)` independent of `n_jobs`, platform (x86-64 / ARM64) and hash seed: vertex iteration order is the graph's `NodeOrder_Policy` (insertion order by default, see [`std-data-structures-library.md`](std-data-structures-library.md)), ties in priority queues break by smaller vertex index, parallel float reductions are pairwise over fixed blocks.
- **Randomized algorithms** (`louvain`, `karger_stein`, `label_propagation`, generators, layouts, `random_spanning_tree`) draw from a counter-based generator keyed by `(seed, stream, index)`; the legacy default seeds quoted in signatures (`42u64`, `1u64`) are the `seed` defaults.
- **Weights**: edge weights are the `E` payload read through the trait `EdgeWeight` (`f64`-convertible); `NaN` weight => `ERR_GALGO_WEIGHT_NAN`; negative weights are legal only for algorithms that say so.

## 25.3 Vertex-index conventions

Algorithms taking `StaticCsrGraph`/`DirectedCsrGraph` use dense `u32` vertex ids and return `$arr[T]` indexed by id (zero-allocation hot path); algorithms over `Graph`/`DiGraph` use the user vertex type `V` and return `$dict[V, T]`. `V > 2^32 - 2` vertices => `ERR_GALGO_VERTEX_LIMIT` for CSR algorithms.

## 25.4 Error model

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

# 26. TRAVERSALS & SHORTEST-PATH ROUTING (`$std::graph::algo::traversal` & `paths`)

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

## 26.1 Semantics and guarantees (traversal and routing)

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

# 27. SPANNING TREES, DAGS, CYCLES, CONNECTIVITY & DECOMPOSITIONS (`mst`, `connectivity`)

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

## 27.1 Semantics (selected)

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

# 28. NETWORK FLOWS, MIN-COST FLOWS & MATCHINGS (`$std::graph::algo::flow` & `matching`)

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

## 28.1 Flow semantics

- **Capacities** are `f64` with a `capacity_eps` of `1e-12 * max_capacity` for saturation tests; integer capacities (`u64` payloads via the `IntFlow` specialisation `dinic_max_flow_int`) avoid float drift and are exact.
- **`s == t`**, negative or `NaN` capacity, or a missing endpoint: `NetworkXUnfeasible` (`s == t`) or `ERR_GALGO_CAPACITY_INVALID`; parallel arcs are summed.
- **Min-cut recovery**: `FlowResult.min_cut_partition = (S, T)` where `S` is the set reachable from `s` in the residual graph after the final augmentation; its capacity equals `max_flow_value` (strong duality; testable).
- **Network simplex**: strongly feasible spanning-tree bases (Cunningham) prevent cycling; `sum(node_demands) != 0` is `ERR_GALGO_DEMAND_IMBALANCE`; infeasible supply/demand is `NetworkXUnfeasible`.
- **Complexities**: Edmonds-Karp `O(V E^2)`, Dinic `O(V^2 E)` (`O(E min(V^{2/3}, E^{1/2}))` unit capacity), HLPP `O(V^2 sqrt(E))` with global relabeling every `V` relabels and the gap heuristic, Boykov-Kolmogorov has no good worst case but dominates on vision grids, capacity scaling `O(E log U (E + V log V))`.
- **Bipartite matching**: `hopcroft_karp_bipartite` returns a maximum-cardinality matching, deterministic (left vertices scanned in index order).
- **Blossom**: `edmonds_blossom_general_matching` is Edmonds' blossom algorithm in the `O(V E)` formulation (each of the `<= V/2` augmentations is one `O(E)` search with union-find blossom contraction; the textbook adjacency-matrix form is `O(V^3)`; Micali-Vazirani reaches `O(E sqrt(V))`). `max_weight_blossom_matching` is the primal-dual weighted algorithm: `O(V^3)` dense (Gabow) and `O(V E log V)` with the Galil-Micali-Gabow priority-queue formulation on sparse graphs.
- **`gale_shapley_stable_matching`**: proposer-optimal; incomplete lists are allowed; output `$arr[u32]` maps each `a` to its partner index (`u32::MAX` = unmatched).

---

# 29. CENTRALITY & STRUCTURAL METRICS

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

## 29.1 Numerical notes

- **Power iteration** (eigenvector, Katz, HITS, PageRank): `tol` is an `l1` norm on successive iterates; `max_iter` exhaustion returns `ERR_GALGO_ITERATION_LIMIT` in `strict` mode, otherwise the last iterate with a `W_GRAPH_NOT_CONVERGED` diagnostic. PageRank handles dangling nodes by uniform redistribution (`personalization` overrides), and `damping` outside `(0,1)` is `ERR_GALGO_PARAM_RANGE`.
- **Eigenvector centrality** on a disconnected or bipartite (periodic) graph is non-unique and returns `AmbiguousSolution` (`E8107`); `eigenvector_centrality_ctx(g, max_iter, tol, ctx)` accepts an `AlgoCtx` for deadline/`n_jobs`.
- **Betweenness**: Brandes accumulation `delta_s(v) = sum_w (sigma_sv/sigma_sw)(1 + delta_s(w))`; normalization `2/((V-1)(V-2))` undirected, `1/((V-1)(V-2))` directed. Per-source tasks are independent; results are summed in source order (deterministic) when `deterministic` is true.
- **Closeness** with `wf_improved` scales by `(reachable-1)/(V-1)` (Wasserman-Faust) so disconnected graphs are comparable.
- **`subgraph_centrality`/`communicability`** use the symmetric eigendecomposition (`O(V^3)`) or Krylov/Lanczos for sparse graphs above `V > 5000` (`expm_multiply`).
- **`current_flow_betweenness`, `resistance_distance`, `kemeny_constant`** use the Laplacian pseudo-inverse (`O(V^3)`) via `$std::linalg`; require a connected graph (`ERR_GALGO_NOT_CONNECTED`).
- **Small-world `sigma`/`omega`** rewire with degree-preserving double edge swaps (`niter * E` swaps) seeded by `seed`.
- **Triad census** returns counts in the canonical order `003, 012, 102, 021D, 021U, 021C, 111D, 111U, 030T, 030C, 201, 120D, 120U, 120C, 210, 300`.

---

# 30. COMMUNITY DETECTION, CLUSTERING & SIMILARITY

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

# 31. COLORING, CLIQUES, PLANARITY, ISOMORPHISM, EULERIAN/HAMILTONIAN, TSP & LINK PREDICTION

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

## 31.1 Semantics (selected)

- **Planarity**: Boyer-Myrvold with the PQ-free implementation (vertex addition, short-circuiting); returns a rotation-system embedding or a Kuratowski subdivision (`K_5` or `K_{3,3}`) as witness; self-loops and parallel edges are ignored. `planar_canonical_ordering` + `straight_line_drawing` realise the FPP shift algorithm for triangulated graphs after `make_maximal_planar`.
- **`vf2pp_isomorphism`**: node ordering by rarest-label-first/BFS with the VF2++ feasibility cuts; worst case exponential, typical near-linear on non-regular graphs; `could_be_isomorphic` is a fast necessary test (sorted degree sequence, triangle counts, clique counts) used as a pre-filter.
- **`bliss_canonical_labeling`**: partition refinement + search tree with automorphism pruning; `canon_hash` is invariant (equal for isomorphic graphs) and collision resistance is that of a 128-bit hash (use the permutation to confirm).
- **`graph_edit_distance`**: exact A* over the edit-path search space with a bipartite LSAP lower bound; costs default `1` per node/edge insert/delete/substitute (custom costs via `GedCosts` struct in `ged_with_costs`); returns the best bound found when `timeout_s` expires (an *anytime* algorithm; the exact value is returned if the search completes), never an error.
- **Exact NP-hard solvers** guard on size: `held_karp_exact_tsp` `n <= 24` (memory `n 2^n * 8 B` = 3 GiB at `n = 24`; guard `ERR_GALGO_SIZE_LIMIT`), `hamiltonian_path_exact` `V <= 24`, `chromatic_number_exact` `V <= 64` or a deadline.
- **Christofides**: requires a complete graph satisfying the triangle inequality (checked `O(V^3)` in strict mode, `ERR_GALGO_NOT_METRIC`); MST + minimum-weight perfect matching on odd-degree vertices + Euler tour + shortcutting; ratio `1.5`.
- **Eulerian** tests follow undirected (all degrees even, connected edge set) and directed (in = out) rules; `hierholzer` is `O(E)` iterative.
- **Link-prediction scores**: Jaccard `|N(u)∩N(v)| / |N(u)∪N(v)|`, Adamic-Adar `sum_{w in N(u)∩N(v)} 1/ln(deg(w))` (degree-1 common neighbors skipped), resource allocation `sum 1/deg(w)`, preferential attachment `deg(u) deg(v)`; pairs already adjacent are scored normally (the caller filters).

---

# 32. GENERATORS & GRAPH OPERATORS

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

## 32.1 Generator contracts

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

# 33. LAYOUT (`$std::graph::layout`)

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

# 34. FORMAL STATE MACHINE (`$stmac`): GRAPH ALGORITHM EXECUTION (`graph_algorithm_execution_fsm`)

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

# 35. COMPLETE EXPORT DECLARATIONS (`$export`) & WORKED EXAMPLE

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

# 36. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 36.1 Cross-Language Parity Map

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

## 36.2 Contract Matrix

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

## 36.3 Edge Cases & Error Invariants (`E8101`–`E8116`, `E8130`–`E8159`)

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

## 36.4 Worked Examples

### 36.4.1 Negative-cycle detection, planarity witness & Contraction Hierarchies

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

### 36.4.2 Road routing: build CH asynchronously, query in parallel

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

### 36.4.3 Flow with min-cut certificate, matching and community detection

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

### 36.4.4 Generator -> metric -> layout pipeline

```vetra
$fn: scale_free_report(u64 n, u64 seed) -> Result[(f64, Layout2D[u64]), GraphAlgoError] {
    $var: Graph[u64, f64] g <- barabasi_albert_graph(n, 3u64, seed)?;
    $var: f64 c <- average_clustering(&g, true);
    $var: Layout2D[u64] lay <- spring_layout_async(&g, &SpringConfig{ iterations: 80u, seed: seed }, AlgoCtx::default()).await?;
    $ret Ok((c, lay));
}
```

## 36.5 Migration table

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

## 36.6 Performance, Platform & Test Guidance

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
- **Cross-links**: [`std-data-structures-library.md`](std-data-structures-library.md), [`std-data-structures-library.md`](std-data-structures-library.md), [`std-errors-library.md`](../core/std-errors-library.md), [`std-flowchart-library.md`](../core/std-flowchart-library.md) (Sugiyama layout, dominators/SCC used by `$flowchart` validation), [`std-graphics-library.md`](../graphics-flow/std-graphics-library.md), [`std-linalg-vectors-matrices-library.md`](../math/std-linalg-vectors-matrices-library.md).

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `GraphAlgoError` -> `@error_band("E8130..E8159")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

> **PENDING CONVENTION (R2-E1-03)**: `*_async` twin naming plus the trailing `AlgoCtx` parameter follow the execution-model pattern of the other std libraries (e.g. `std-physics-library.md`); `AlgoCtx` itself is a library struct proposed here. `$par_for` usage follows `conditional,control-and-loops.md` Section 10.3. Logged in `gaps/E1.md`.

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advanced-math-library.md`](std-advanced-math-library.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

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

---

# 37. ITERATORS, STL ALGORITHMS, NUMERIC SCANS & EXECUTION POLICIES ($std::iter / $std::algorithms)

- **NOTE**: This specification defines the complete Iterator & Algorithm Standard Library covering `<iterator>` categories/adaptors/sentinels, `<algorithm>` (non-modifying, modifying, partitioning, sorting, binary search, merge, set, heap, min/max, permutations), `<numeric>` (`accumulate`, `reduce`, `inclusive_scan`/`+++`, `exclusive_scan`, `transform_reduce`, `adjacent_difference`/`---`, `iota`, `gcd`/`/*`, `lcm`/`*/`, `midpoint`), and `<execution>` (`seq`, `unseq`, `par`, `par_unseq` mapped natively to `SISE`, `SIME`, `MIME`, `$par_for`, and `$tc`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE**: Complements domain graph/spatial algorithms in [`std-algorithms-library.md`](std-algorithms-library.md).
- **NOTE (execution model)**: iterators, adaptors and `seq`/`unseq` algorithms are pure-local `COMPUTE`; `par`/`par_unseq` algorithms and `par_*` adaptors are `ASYNC` (return `$handle[R]`, join via `$intr_cycle`); stream iterators are `AsyncIterator`. No algorithm in this file is a SYNC-GATE. Errors: `IterError` (`E13300..E13319`), Section 45.2.
- **NOTE (hosts)**: Vetra's native iterator protocol is `Iterator[T]`/`$iter[T]` of the conventions; the C++ category tags remain as capability markers (Section 39.2).

## Table of Contents

1. Architecture & sub-namespace layout
2. Iterator taxonomy (39.1), Vetra traits (39.2), invalidation (39.2.1), sources (39.3), adaptors (39.4), consumers & collectors (39.5)
3. Execution policies, policy semantics (40.1)
4. Algorithms: non-modifying (41.1), modifying (41.2), partition/sort/search/set/heap (41.3), reference table (41.4), worked example (41.5)
5. Numeric algorithms, details (42.1)
6. State machine
7. Export & usage
8. Extended reference: edge cases (45.1), errors (45.2), thread-safety & parity (45.3), migration (45.4), tests (45.5, 45.6)

---

# 38. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Components | Execution Tier / Lowering |
| :--- | :--- | :--- | :--- |
| **`$std::iter`** | `<iterator>` | Iterator traits/concepts, `ReverseIterator`, `BackInsertIterator`, `FrontInsertIterator`, `MoveIterator`, `DefaultSentinel`, `advance`, `distance`, `next`, `prev` | Zero-cost inline pointer/index arith |
| **`$std::algorithms::ops`** | `<algorithm>` | 75+ sequence algorithms (search, transform, partition, sort, binary search, merge, set ops, heap ops, permutations) | SIMD + `$routine` parallel split |
| **`$std::algorithms::numeric`** | `<numeric>` | `accumulate`, `reduce`, `transform_reduce`, `inclusive_scan`, `exclusive_scan`, `adjacent_difference`, `inner_product`, `iota`, `gcd`, `lcm`, `midpoint` | `+++` / `---` / `/*` / `*/` & AVX-512 |
| **`$std::algorithms::exec`** | `<execution>` | `SequencedPolicy`, `UnsequencedPolicy`, `ParallelPolicy`, `ParallelUnsequencedPolicy` | `SISE` / `SIME` / `MIME` + `$worker_pool` |

---

# 39. ITERATOR TAXONOMY, CONCEPTS & ADAPTORS (`$std::iter` — `<iterator>`)

## 39.1 Iterator Concept Hierarchy & Tag Structs
| Category Tag / Concept | Capabilities | Advance Complexity | Typical Backing Containers |
| :--- | :--- | :---: | :--- |
| `InputIteratorTag` | Single-pass dereference read + `++` | $O(1)$ amortized | Stream readers, `istream_iterator` |
| `OutputIteratorTag` | Single-pass write dereference + `++` | $O(1)$ amortized | `BackInsertIterator`, `FrontInsertIterator` |
| `ForwardIteratorTag` | Multi-pass read/write + `++` | $O(1)$ | `ForwardList`, `UnorderedMap`, `UnorderedSet` |
| `BidirectionalIteratorTag` | Forward + `--` reverse traversal | $O(1)$ | `DoublyList`, `OrderedMap`, `OrderedSet` |
| `RandomAccessIteratorTag` | Bidirectional + `+ n`, `- n`, `[i]`, `<` | $O(1)$ | `ChunkedDeque`, `BTreeMap` |
| `ContiguousIteratorTag` | RandomAccess + contiguous physical memory | $O(1)$ | `Vector`, `StaticArray`, `Span`, `Arr`, `String` |

```vetra
$struct: InputIteratorTag        {}
$struct: OutputIteratorTag       {}
$struct: ForwardIteratorTag      {}
$struct: BidirectionalIteratorTag {}
$struct: RandomAccessIteratorTag {}
$struct: ContiguousIteratorTag   {}
$struct: DefaultSentinel         {}

$struct: IteratorTraits[Iter] {
    $type: ValueType;
    $type: DifferenceType;
    $type: Pointer;
    $type: Reference;
    $type: IteratorCategory;
}

$class: "ReverseIterator"[Iter] {
    $field: Iter current;
    $fn:"new"(Iter it) -> ReverseIterator[Iter];
    $fn:"base"() -> Iter;
    $fn:"next"() -> void;
    $fn:"deref"() -> &Iter::ValueType;
}

$class: "BackInsertIterator"[Container] {
    $field: *mut Container ctr_ptr;
    $fn:"assign_push"(Container::ValueType val) -> &$cslf;
}

$class: "FrontInsertIterator"[Container] {
    $field: *mut Container ctr_ptr;
    $fn:"assign_push_front"(Container::ValueType val) -> &$cslf;
}

$class: "MoveIterator"[Iter] {
    $field: Iter current;
    $fn:"deref_move"() -> Iter::ValueType;
}

# Iterator advancement primitives
$fn:"advance"[Iter](&mut Iter it, i64 n) -> void;
$fn:"distance"[Iter](Iter first, Iter last) -> i64;
$fn:"next"[Iter](Iter it, i64 n <- 1) -> Iter;
$fn:"prev"[Iter](Iter it, i64 n <- 1) -> Iter;
```


## 39.2 Vetra iterator traits and the mapping from C++ iterator categories

The conventions define the single-pass protocol `$trait: Iterator[T] { next() -> Option[T]; size_hint() -> ($tuple[uint64, Option[uint64]]) }` and the opaque `$iter[T]` produced by `$yld` generators ([`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md) Section 12). The category tags of Section 38 are *capability markers* layered on top of it: a type's category is derived from the traits it implements, so generic algorithms can be written either C++-style (`[Iter]` + category concept) or Rust-style (`[I: Iterator[T]]`).

| Capability trait | Adds | Category it corresponds to | Implemented by |
| :--- | :--- | :--- | :--- |
| `Iterator[T]` | `next`, `size_hint` | `InputIteratorTag` | every generator, every adaptor |
| `FusedIterator[T]` | after the first `None`, `next` keeps returning `None` | (extra guarantee) | `fuse()`, slices, ranges, collections |
| `DoubleEndedIterator[T]` | `next_back`, `nth_back`, `rfold`, `rfind`, `rev()` | `BidirectionalIteratorTag` | slices, `Deque`, `BTreeMap`, ranges, `chars()` on valid UTF-8 |
| `ExactSizeIterator[T]` | `len()` exact, `size_hint == (n, Some(n))` | (size guarantee) | slices, ranges, `Vector`, `HashMap` iterators |
| `RandomAccessIterator[T]` | `nth(n)` in `O(1)`, `get(i)`, `+`/`-` offsets | `RandomAccessIteratorTag` | slice/`Vector`/`Deque` iterators, `Range[int]` |
| `ContiguousIterator[T]` | `as_slice() -> &[T]` | `ContiguousIteratorTag` | `Vector`, `$arr`, `$vec`, `String` byte iterators |
| `OutputIterator[T]` | `put(T)` | `OutputIteratorTag` | `BackInsertIterator`, `FrontInsertIterator`, `InsertIterator`, `SliceWriter` |
| `IntoIterator` | `into_iter() -> I` | range-for entry | all collections (`&c` -> `iter()`, `&mut c` -> `iter_mut()`) |
| `FromIterator[T]` | `from_iter(I it) -> Self` | `collect[C]()` target | every collection, `str`, `Result[C, E]`, `Option[C]` |
| `Extend[T]` | `extend(I it)` | | every growable collection |
| `Sum[T]`, `Product[T]` | `sum()`, `product()` targets | | all numeric types, `Option`/`Result` of them |

```vetra
$trait: FusedIterator[T]: Iterator[T] {}
$trait: DoubleEndedIterator[T]: Iterator[T] {
    $fn:"next_back"() -> Option[T];
    $fn:"nth_back"(u64 n) -> Option[T];
}
$trait: ExactSizeIterator[T]: Iterator[T] { $fn:"len"() -> u64; }
$trait: IntoIterator[T] { $fn:"into_iter"() -> $iter[T]; }
$trait: FromIterator[T] { $fn:"from_iter"[I: Iterator[T]](I it) -> Self; }
$trait: Extend[T] { $fn:"extend"[I: Iterator[T]](I it) -> void; }
$trait: OutputIterator[T] { $fn:"put"(T value) -> void; }

# Generator form: any $yld function is an Iterator + FusedIterator; the compiler derives size_hint = (0, None) unless bounded by an @size_hint attribute.
$fn:"collatz"(u64 start) -> $iter[u64] {
    $var: u64 n <- start;
    while (n != 1u) {
        $yld n;
        n <- if (n % 2u == 0u) { n / 2u } else { 3u * n + 1u };
    }
    $yld 1u;
}
```

Execution class: iterator adaptors and consumers over in-memory data are pure-local `COMPUTE`. An iterator whose `next` must wait for data (stream readers, channel receivers, `$std::io` line iterators) implements `$trait: AsyncIterator[T] { next() -> $handle[Option[T]] }`, is consumed with `for await (x in s)` or `s.next().await`, and every adaptor below has an `async_` twin only where the semantics differ (`async_map` with an async closure, `buffered(n)`, `merge`); there is no hidden blocking `next`.

### 39.2.1 Iterator invalidation rules (compile-time borrow errors, `E2000` range)

| Container | Operation | Invalidates | Rule enforced by |
| :--- | :--- | :--- | :--- |
| `Vector`, `SmallVec` | `push`/`insert`/`reserve` growth, `remove`, `sort`, `clear` | all iterators and element borrows | borrow checker (exclusive borrow needed) |
| `Deque` | `push_*` growth, `make_contiguous`, middle `insert`/`remove` | all | same |
| `HashMap`/`HashSet` | `insert` that rehashes, `remove`, `clear`, `reserve` | all | same |
| `BTreeMap`/`BTreeSet` | any structural mutation | all (except through `CursorMut`) | same |
| `Slab` | `insert`/`remove` | borrows only; `SlabKey`s stay valid | same / generation check |
| `$linked_list` | `remove` of the element | only borrows of that element (cursor API) | cursor ownership |
| dynamic (`$any`/FFI) | any | detected at run time: `ERR_ITER_INVALIDATED` | debug profile version stamp |

## 39.3 Sources (constructors of iterators)

| Source | Signature | Notes |
| :--- | :--- | :--- |
| `iota` (range) | `a..b`, `a..=b`, `(a..b).step_by(s)`, `iota_from(T start) -> $iter[T]` (unbounded; `$panic` on integer overflow in debug, wraps only via `iota_wrapping`) | `Range[int]` is `RandomAccess + ExactSize + DoubleEnded`; float ranges are not iterators (use `linspace`) |
| `repeat` | `repeat[T: Clone](T v) -> $iter[T]`, `repeat_n(T v, u64 n)`, `repeat_with(Fn() -> T)` | `itertools.repeat`, `views::repeat` |
| `once` / `empty` | `once(T v)`, `once_with(f)`, `empty[T]()` | `views::single`, `views::empty` |
| `from_fn` | `from_fn(Fn() -> Option[T])` | stateful closure |
| `successors` | `successors(Option[T] first, Fn(&T) -> Option[T])` | Rust `successors`, `itertools.accumulate` over a generator |
| `unfold` | `unfold(S state, Fn(&mut S) -> Option[T])` | itertools `unfold` |
| `cycle` | `it.cycle()` requires `Clone` iterator | `itertools.cycle` |
| `zip_longest` fill | see 2.4 | |
| streams | `lines(&mut Reader) -> AsyncIterator[Result[String, IoError]]`, `chars()`, `bytes()`, `split(sep)` | ASYNC; see [`std-io-library.md`](std-io-library.md) |

## 39.4 Adaptor catalogue (lazy; no allocation unless stated)

Notation: `I` = a `Iterator[T]`; "buffers" = needs `O(window)` storage, allocated once on `$tier0_cache`/`$tier2_dram`; "needs `Clone`" = requires `I: Clone`.

| Adaptor | Signature | Semantics / complexity | Upstream |
| :--- | :--- | :--- | :--- |
| `map(f)` | `Fn(T) -> U` | `O(1)` per item | Rust, `views::transform`, Java `map`, Python `map` |
| `filter(p)` / `filter_map(f)` / `filter_not(p)` | `Fn(&T) -> bool` / `Fn(T) -> Option[U]` | | `views::filter`, `itertools.filterfalse` |
| `flat_map(f)` / `flatten()` / `flatten_ok()` | nested iterator to flat | `O(1)` amortised | Java `flatMap`, `itertools.chain.from_iterable` |
| `enumerate()` | `$iter[(u64, T)]` | | Python/Rust/`views::enumerate` |
| `zip(o)` / `zip_eq(o)` / `zip_longest(o, fill)` / `unzip()` | stops at the shorter / `$panic` on length mismatch (`zip_eq`) / pads | `zip_eq` raises `ERR_ITER_LENGTH_MISMATCH` via `try_zip_eq` | Python `zip(strict=True)`, `itertools.zip_longest`, itertools `zip_eq` |
| `chain(o)` / `interleave(o)` / `interleave_shortest(o)` / `intersperse(sep)` | concatenation / alternation | | `itertools.chain`, itertools |
| `take(n)` / `skip(n)` / `take_while(p)` / `skip_while(p)` / `step_by(n)` / `map_while(f)` | | `skip(n)` on `RandomAccess` is `O(1)` | `itertools.islice/takewhile/dropwhile` |
| `peekable()` | `peek() -> Option[&T]`, `next_if(p)`, `next_if_eq(&T)`, `peek_mut()` | one-element lookahead | Rust `Peekable`, `put_back` |
| `rev()` | requires `DoubleEndedIterator` | | `views::reverse` |
| `cloned()` / `copied()` / `by_ref()` | `&T -> T` | | |
| `inspect(f)` | side effect per item | | Java `peek` |
| `scan(init, f)` / `accumulate(f)` | running fold; `accumulate` yields every partial result | | `itertools.accumulate`, Rust `scan` |
| `fuse()` | `FusedIterator` | | |
| `cycle()` | needs `Clone` | endless | |
| `windows(n)` / `tuple_windows[N]()` / `slide(n)` | overlapping views (`&[T]`) / `$tuple` of `N` | buffers `n` items for non-slice sources | `views::slide`, `itertools.pairwise`, `tuple_windows` |
| `chunks(n)` / `chunk_by(pred)` / `batched(n)` | non-overlapping groups | last chunk may be short | `views::chunk`, `chunk_by`, `itertools.batched` |
| `group_by(key_fn)` | consecutive runs `$iter[(K, $iter[T])]` | buffers one run | `itertools.groupby`, itertools `chunk_by` |
| `dedup()` / `dedup_by_key(f)` / `unique()` / `unique_by(f)` | consecutive dedup / global dedup (hash set, allocates) | `unique` is `O(n)` extra memory | itertools |
| `coalesce(f)` / `batching(f)` | merge adjacent items | | itertools |
| `merge(o)` / `merge_by(o, cmp)` / `kmerge(iters)` / `merge_join_by(o, cmp)` | merge sorted inputs | `kmerge` uses a `BinaryHeap` of heads, `O(log k)` per item | `heapq.merge`, itertools |
| `product(o)` / `multi_cartesian_product()` / `cartesian_product` | Cartesian product | buffers the inner iterator (`Clone`) | `itertools.product`, `views::cartesian_product` |
| `combinations(k)` / `combinations_with_replacement(k)` / `permutations(k)` / `powerset()` | emits fresh `$list[T]` per item (or `$arr` for const `k`) | `C(n,k)` items | `itertools.*`, itertools |
| `pairwise()` | `(a0,a1),(a1,a2)...` | | `itertools.pairwise` |
| `compress(sel)` | keep where selector true | | `itertools.compress` |
| `starmap(f)` | apply `f(*tuple)` | | `itertools.starmap` |
| `tee(n)` | `n` independent iterators over one source | buffers the lag between the fastest and slowest | `itertools.tee` |
| `sorted()` / `sorted_by(cmp)` / `sorted_by_key(f)` | eager: collects and sorts, returns `$iter[T]` | `O(n log n)`, allocates `Vector` | itertools `sorted` |
| `with_position()` | `First/Middle/Last/Only` tags | | itertools |
| `update(f)` / `map_ok(f)` / `map_err(f)` | on `Result` items | | itertools |
| `join(sep)` / `format(fmt)` | string building (eager) | allocates `String` | itertools `join` |
| `chunk_by_key` / `counts()` / `counts_by(f)` | eager `HashMap[T, u64]` | allocates | itertools `counts` |
| `buffered(n)` (async only) | prefetch up to `n` futures from `AsyncIterator` | ASYNC; preserves order | `futures::StreamExt::buffered` |
| `merge_async(o)` (async only) | interleave two streams by readiness | ASYNC | `futures::stream::select` |
| `par_*` family | `par_map`, `par_filter`, `par_for_each`, `par_chunks(n)`, `par_sum`, `par_collect` | ASYNC (`$handle[...]`) | rayon, Java parallel streams |

## 39.5 Consumers and collectors

| Consumer | Signature | Notes |
| :--- | :--- | :--- |
| `collect[C]()` | `C: FromIterator[T]` | targets: `Vector`, `$list`, `Deque`, `HashMap`, `BTreeMap`, `HashSet`, `BTreeSet`, `String`, `Result[C, E]` (stops at first `Err`), `Option[C]` |
| `fold(init, f)` / `rfold` / `try_fold(init, f)` / `fold_while(init, f)` | | `try_fold` short-circuits on `Err`/`None` |
| `reduce(f)` / `tree_fold1(f)` | no initial value; `tree_fold1` is balanced (better float error) | |
| `sum()` / `product()` | integer: `$panic` on overflow in debug, wraps in `$release` only through `wrapping_sum()`; `checked_sum() -> Option[T]`; floats: pairwise summation by default, `kahan_sum()` explicit | determinism: sequential order unless `par_sum` |
| `count()`, `last()`, `nth(n)`, `min()`, `max()`, `min_by(cmp)`, `max_by(cmp)`, `min_by_key(f)`, `max_by_key(f)`, `minmax()`, `k_smallest(k)`, `k_largest(k)`, `k_smallest_by_key(k, f)`, `k_largest_by_key(k, f)` | `k_*` use a size-`k` heap, `O(n log k)` | itertools |
| `all(p)`, `any(p)`, `none(p)`, `find(p)`, `find_map(f)`, `position(p)`, `rposition(p)`, `positions(p)`, `contains(&T)`, `all_equal()`, `exactly_one()`, `at_most_one()` | short-circuit | Java `anyMatch/allMatch/noneMatch/findFirst` |
| `for_each(f)`, `try_for_each(f)` | | |
| `partition(p)`, `partition_map(f)`, `unzip()` | two collections | |
| `is_sorted()`, `is_sorted_by(cmp)`, `is_sorted_by_key(f)`, `eq(o)`, `cmp(o)`, `partial_cmp(o)`, `lt/le/gt/ge` | lexicographic | |
| `group_into[C]` (Java `Collectors.groupingBy`) | `HashMap[K, C]` keyed by `f`, downstream collector argument | see below |

Java `Collectors` equivalents (expressed as downstream collector values passed to `collect_with`): `to_list()`, `to_set()`, `to_map(kf, vf, merge)`, `grouping_by(kf, downstream)`, `partitioning_by(p, downstream)`, `joining(sep, prefix, suffix)`, `counting()`, `summing(f)`, `averaging(f)`, `min_by(cmp)`, `max_by(cmp)`, `mapping(f, downstream)`, `filtering(p, downstream)`, `flat_mapping(f, downstream)`, `reducing(init, f)`, `teeing(c1, c2, merge)`, `summarizing(f) -> Stats { count, sum, min, max, mean }`.

```vetra
# Worked example: per-user summary in one pass using group_by on sorted input, then top-3 by spend.
$struct: Purchase { $field: u64 user; $field: u64 cents; $field: str sku; }

$fn:"top_spenders"(Vector[Purchase] purchases) -> Vector[(u64, u64)] {
    purchases.sort_by_key($lambda(p): p.user);
    $var: Vector[(u64, u64)] totals <- purchases
        .iter()
        .group_by($lambda(p): p.user)
        .map($lambda(user, run): (user, run.map($lambda(p): p.cents).sum()))
        .collect[Vector[(u64, u64)]]();
    $ret totals.into_iter().k_largest_by_key(3u, $lambda(t): t.1).collect[Vector[(u64, u64)]]();
}

$test: "group_by_sums_runs" {
    $var: Vector[u32] v <- Vector[u32]::from_slice(&[1u32, 1u32, 2u32, 3u32, 3u32, 3u32]);
    $var: Vector[(u32, u64)] runs <- v.iter().group_by($lambda(x): *x).map($lambda(k, r): (k, r.count())).collect[Vector[(u32, u64)]]();
    $assert(runs == Vector[(u32, u64)]::from_slice(&[(1u32, 2u64), (2u32, 1u64), (3u32, 3u64)]));
}
```

---

# 40. EXECUTION POLICIES (`$std::algorithms::exec` — `<execution>`)

Maps `<execution>` tags directly onto the compiler's 4 hardware concurrency architectures (`SISE`, `SIME`, `MIME`) and H-T-W-R scheduler (`$tc`):

```vetra
$enum: ExecutionPolicyKind : uint8 {
    Sequenced           = 0,  # SISE: single-thread strict in-order execution
    Unsequenced         = 1,  # SIME: vectorized across CPU AVX-512 / GPU SIMD lanes
    Parallel            = 2,  # MIME: partitioned across $worker_pool ($routine/$micro_routine)
    ParallelUnsequenced = 3   # MIME + SIME: multi-worker + SIMD vectorization ($par_for + $pico_routine)
}

$struct: SequencedPolicy           { $const: ExecutionPolicyKind kind <- ExecutionPolicyKind::Sequenced; }
$struct: UnsequencedPolicy         { $const: ExecutionPolicyKind kind <- ExecutionPolicyKind::Unsequenced; }
$struct: ParallelPolicy            { $const: ExecutionPolicyKind kind <- ExecutionPolicyKind::Parallel; }
$struct: ParallelUnsequencedPolicy { $const: ExecutionPolicyKind kind <- ExecutionPolicyKind::ParallelUnsequenced; }

$const: SequencedPolicy           seq       <- SequencedPolicy {};
$const: UnsequencedPolicy         unseq     <- UnsequencedPolicy {};
$const: ParallelPolicy            par       <- ParallelPolicy {};
$const: ParallelUnsequencedPolicy par_unseq <- ParallelUnsequencedPolicy {};
```


## 40.1 Execution-policy semantics

| Policy | Threads | Vectorisation | Element-access functions may | Return form | Exec class |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `seq` | caller only | none; strict program order | throw/`$panic`, allocate, take locks | `R` | pure-local `COMPUTE` |
| `unseq` | caller only | SIMD lanes (AVX2/AVX-512, NEON/SVE2, GPU lanes via `$tc`) | not take locks, not `$panic` between lanes, not allocate; may be interleaved within one thread | `R` | pure-local `COMPUTE` |
| `par` | `$tc` worker pool (`$routine` per chunk) | none required | run concurrently on disjoint sub-ranges; data-race-free | `$handle[R]` | ASYNC (completes via `$intr_cycle` join) |
| `par_unseq` | worker pool | SIMD within each chunk | as `unseq` + concurrent | `$handle[R]` | ASYNC |

- **Chunking**: the range is split into `min(workers * 4, ceil(n / grain))` chunks, `grain = max(4096 elements, 64 KiB / size_of[T])`; ranges below one grain run inline and return an already-completed handle (no scheduling cost). Idle workers steal chunks from `ChaseLevWorkStealingDeque`s ([`std-data-structures-library.md`](std-data-structures-library.md) 5.4).
- **Exceptions / panics**: a `$panic` in a user closure under `par` cancels the remaining chunks cooperatively, joins the running ones, and completes the handle with `Err(IterError::ERR_ITER_WORKER_FAULT)` (unwind payload attached). Under `unseq` a `$panic` is a contract violation (undefined which lanes ran) and aborts the routine with a contract-violation diagnostic in debug.
- **Determinism**: `sort`/`stable_sort`/`transform`/`copy`/`find` results are identical for every policy (`find` returns the *first* match for all policies; `find_any` is the unordered variant). `reduce` and `transform_reduce` change float association under `par*`; use `reduce_ordered` (fixed balanced tree over fixed chunk boundaries, independent of worker count) when bitwise reproducibility is required, and `accumulate` for strict left-to-right.
- **Aliasing**: `par*` over a range that overlaps its output (other than exactly in-place for `transform`) is a compile-time borrow error.
- **Cancellation**: dropping the returned `$handle` cancels outstanding chunks (cooperative at chunk boundaries).
- **Custom policies**: `$trait: ExecutionPolicy { $const: ExecutionPolicyKind KIND; $fn:"grain"() -> u64; $fn:"max_workers"() -> u32; }`; `par.with_grain(1024u)`, `par.on(&worker_pool)`, `par_unseq.with_max_workers(8u)` build derived policies. A GPU offload policy `gpu(stream)` is provided by the device libraries (`$std::gpu`) and also returns `$handle[R]`.


---

# 41. COMPLETE STL ALGORITHM SUITE (`$std::algorithms::ops` — `<algorithm>`)

Every function below accepts both sequential bounds and optional `ExecutionPolicy` first arguments:

## 41.1 Non-Modifying Sequence Operations
`for_each`, `for_each_n`, `all_of`, `any_of`, `none_of`, `count`, `count_if`, `find`, `find_if`, `find_if_not`, `find_end`, `find_first_of`, `adjacent_find`, `mismatch`, `equal`, `lexicographical_compare`, `search`, `search_n`.

## 41.2 Modifying, Copy, Move, Fill & Permutation Operations
`copy`, `copy_if`, `copy_n`, `move_range`, `fill`, `fill_n`, `transform`, `generate`, `generate_n`, `remove`, `remove_if`, `replace`, `replace_if`, `swap_ranges`, `iter_swap`, `reverse`, `rotate`, `shift_left`, `shift_right`, `unique`, `unique_copy`, `shuffle`, `sample`, `next_permutation`, `prev_permutation`, `is_permutation`.

## 41.3 Partitioning, Sorting, Binary Search, Set & Heap Operations
- **Partitioning**: `is_partitioned`, `partition`, `stable_partition`, `partition_copy`, `partition_point`.
- **Sorting**: `sort` (Introsort / Radix), `stable_sort` (Timsort), `partial_sort`, `is_sorted`, `is_sorted_until`, `nth_element` (Introselect $O(N)$).
- **Binary Search**: `lower_bound`, `upper_bound`, `equal_range`, `binary_search`.
- **Merge & Sorted Set Algebra**: `merge`, `inplace_merge`, `includes`, `set_union`, `set_intersection`, `set_difference`, `set_symmetric_difference`.
- **Heap & Bounds**: `make_heap`, `push_heap`, `pop_heap`, `sort_heap`, `is_heap`, `min`, `max`, `minmax`, `clamp`, `min_element`, `max_element`, `minmax_element`.

```vetra
# Core representative STL signatures (policy-enabled)
$fn:"sort"[Iter, Policy <- SequencedPolicy](Policy pol, Iter first, Iter last) -> void;
$fn:"stable_sort"[Iter](Iter first, Iter last) -> void;
$fn:"nth_element"[Iter](Iter first, Iter nth, Iter last) -> void;
$fn:"find_if"[Iter, Pred](Iter first, Iter last, Pred p) -> Iter;
$fn:"transform"[Policy, InIter, OutIter, Fn](Policy pol, InIter first, InIter last, OutIter dst, Fn op) -> OutIter;
$fn:"lower_bound"[Iter, T](Iter first, Iter last, &T val) -> Iter;
$fn:"binary_search"[Iter, T](Iter first, Iter last, &T val) -> bool;
$fn:"make_heap"[Iter](Iter first, Iter last) -> void;
$fn:"clamp"[T](&T v, &T lo, &T hi) -> &T;                    # $panic if lo > hi
$fn:"try_clamp"[T](&T v, &T lo, &T hi) -> Result[&T, IterError];   # ERR_ITER_CLAMP_BOUNDS
```

## 41.4 Algorithm reference: signature, complexity, stability, policy support

All algorithms exist in three forms: iterator-pair (`first, last`), range (`&[T]` / any `Range[I, S]` with sentinel), and projection (`..._by_key(f)` / trailing `proj` argument, ranges-style: `sort_by_key(&mut v, |p| { $ret p.age; })`). Without a policy argument the algorithm runs as `seq`. Column "Policy" says whether `par`/`par_unseq` overloads exist. Exec class is pure-local `COMPUTE` for `seq`/`unseq` and ASYNC (`$handle[R]`) for `par`/`par_unseq` (Section 40.1).

| Algorithm | Complexity | Stable | Policy | Notes |
| :--- | :--- | :-: | :-: | :--- |
| `for_each`, `for_each_n`, `all_of`, `any_of`, `none_of`, `count`, `count_if` | `O(n)` | n/a | yes | `all_of`/`any_of` short-circuit (not required to under `par`) |
| `find`, `find_if`, `find_if_not`, `find_last`, `find_last_if`, `find_end`, `find_first_of`, `adjacent_find`, `search`, `search_n` | `O(n)`; `search` uses two-way/Boyer-Moore-Horspool for byte ranges (`O(n + m)`, no worst-case blowup) | n/a | yes | `find_last*` are C++23 ranges |
| `mismatch`, `equal`, `lexicographical_compare`, `lexicographical_compare_three_way`, `starts_with`, `ends_with`, `contains`, `contains_subrange` | `O(n)` | n/a | yes | |
| `copy`, `copy_if`, `copy_n`, `copy_backward`, `move_range`, `move_backward`, `fill`, `fill_n`, `generate`, `generate_n`, `transform`, `replace`, `replace_if`, `replace_copy`, `swap_ranges`, `iter_swap`, `reverse`, `reverse_copy` | `O(n)`; `copy`/`fill` of `Pod` lower to `mem_move`/`mem_fill` ([`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md)) | n/a | yes | overlapping ranges: `copy` requires `dst` outside `[first, last)`, `copy_backward`/`move_backward` for right shifts |
| `remove`, `remove_if`, `remove_copy`, `unique`, `unique_copy` | `O(n)` | yes | yes | returns new logical end; call `truncate` to shrink |
| `rotate`, `rotate_copy`, `shift_left`, `shift_right` | `O(n)` | yes | yes | `rotate` uses three-reversal / block-swap; `shift_*` return the new range |
| `shuffle`, `sample` | `O(n)` | n/a | no | take a `$std::random` generator by `&mut`; deterministic for a fixed seed |
| `next_permutation`, `prev_permutation`, `is_permutation` | `O(n)` / `O(n^2)` worst (`is_permutation` is `O(n)` with hashing when `T: Hashable`) | n/a | no | |
| `is_partitioned`, `partition`, `stable_partition`, `partition_copy`, `partition_point` | `O(n)`; `stable_partition` `O(n log n)` without extra memory, `O(n)` with a buffer | `stable_partition` yes | yes | `partition_point` is `O(log n)` |
| `sort` | `O(n log n)` worst (introsort heritage: pattern-defeating quicksort `ipnsort`, heapsort fallback); integral keys with `n >= 256` may use an LSD radix path (`O(n * w)`) | no | yes | not stable; deterministic for a given input |
| `stable_sort` | `O(n log n)`, `O(n)` auxiliary buffer (drift/timsort hybrid, adaptive on presorted runs) | yes | yes | falls back to in-place merge `O(n log^2 n)` if allocation fails (never errors) |
| `partial_sort`, `partial_sort_copy`, `nth_element` | `O(n log k)` / expected `O(n)` (introselect, worst `O(n)` via median-of-medians fallback) | no | yes | |
| `is_sorted`, `is_sorted_until`, `is_heap`, `is_heap_until` | `O(n)` | n/a | yes | |
| `lower_bound`, `upper_bound`, `equal_range`, `binary_search` | `O(log n)` comparisons; `O(log n)` steps on random access, `O(n)` steps on forward iterators | n/a | no | requires partitioned range; unsorted input is a logic error (checked in debug: `ERR_ITER_UNSORTED_INPUT`) |
| `merge`, `inplace_merge`, `includes`, `set_union`, `set_intersection`, `set_difference`, `set_symmetric_difference` | `O(n + m)`; `inplace_merge` `O(n)` with buffer else `O(n log n)` | yes | yes | inputs must be sorted by the same comparator |
| `make_heap`, `push_heap`, `pop_heap`, `sort_heap` | `O(n)`, `O(log n)`, `O(log n)`, `O(n log n)` | no | no | binary-heap layout for the free functions (collections `BinaryHeap` is 4-ary) |
| `min`, `max`, `minmax`, `clamp`, `min_element`, `max_element`, `minmax_element` | `O(1)` / `O(n)` | n/a | yes (elements) | `clamp` with `lo > hi` is `ERR_ITER_CLAMP_BOUNDS` via `try_clamp`, else `$panic` |
| `uninitialized_*` | see [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) | n/a | yes | |
| ranges `fold_left`, `fold_right`, `fold_left_first`, `fold_right_last`, `fold_left_with_iter` | `O(n)` | n/a | no | identical to `fold`/`rfold`/`reduce` consumers |
| `iota` | `O(n)` | n/a | no | numeric section |

Comparator contract: every comparison argument must be a strict weak ordering (`irreflexive`, `transitive`, equivalence transitive). A violating comparator is a logic error: memory-safe (no out-of-bounds, no double drop), the result order is unspecified, and the debug profile may report `ERR_ITER_BAD_COMPARATOR`. Floats are not `Comparable`; use `total_cmp` or `OrderedFloat`.

## 41.5 Worked example: policy-aware pipeline

```vetra
$async $fn:"normalise_and_rank"(Vector[f32] samples) -> Result[Vector[u32], IterError] {
    $var: f32 mean <- reduce(par, samples.begin(), samples.end(), 0.0f32).await? / samples.len() as f32;
    transform(par_unseq, samples.begin(), samples.end(), samples.begin(), $lambda(x): x - mean).await?;
    $var: Vector[u32] order <- Vector[u32]::with_capacity(samples.len());
    order.resize(samples.len(), 0u32);
    iota(order.begin(), order.end(), 0u32);
    # sort indices by value, stable so equal samples keep input order
    stable_sort_by_key(par, order.begin(), order.end(), $lambda(i): OrderedFloat[f32]::new(samples[*i as u64])).await?;
    $ret Ok(order);
}
```

---

# 42. NUMERIC ALGORITHMS (`$std::algorithms::numeric` — `<numeric>`)

Bridges hardware prefix operators (**`+++`**, **`---`**, **`/*`**, **`*/`**) and parallel associative reductions:

| Function | C++ Origin | Native Acceleration / Semantics |
| :--- | :--- | :--- |
| `accumulate(first, last, init, binop)` | `<numeric>` | Strict left-to-right fold ($O(N)$) |
| `reduce(pol, first, last, init, binop)` | `<numeric>` | Associative/commutative SIMD & parallel `$par_for` reduction |
| `transform_reduce(pol, ...)` | `<numeric>` | Fused map + tree reduction |
| `inclusive_scan(pol, first, last, out, ...)` | `<numeric>` | Lowers directly to hardware SIMD prefix sum `+++` |
| `exclusive_scan(pol, first, last, out, init)` | `<numeric>` | Shifted hardware prefix scan excluding current lane |
| `transform_inclusive_scan` / `transform_exclusive_scan` | `<numeric>` | Fused transform + prefix scan |
| `adjacent_difference(pol, first, last, out)` | `<numeric>` | Lowers directly to hardware prefix difference `---` |
| `inner_product(first1, last1, first2, init)` | `<numeric>` | Dot product via FMA lanes |
| `partial_sum(first, last, out)` | `<numeric>` | Sequential inclusive prefix sum |
| `iota(first, last, start_val)` | `<numeric>` | Monotonic fill `[start_val, start_val+1, ...]` |
| `gcd(a, b)` / `lcm(a, b)` | `<numeric>` | Evaluates natively via `a /* b` and `a */ b` (`$comptime` capable) |
| `midpoint(a, b)` | `<numeric>` | Overflow-free midpoint `(a, b)` for integers, floats, and pointers |

```vetra
$fn:"iota"[Iter, T](Iter first, Iter last, T value) -> void;
$fn:"reduce"[Policy, Iter, T](Policy pol, Iter first, Iter last, T init) -> T;
$fn:"inclusive_scan"[Policy, InIter, OutIter](Policy pol, InIter first, InIter last, OutIter d_first) -> OutIter;
$fn:"exclusive_scan"[Policy, InIter, OutIter, T](Policy pol, InIter first, InIter last, OutIter d_first, T init) -> OutIter;
$fn:"transform_reduce"[Policy, InIter1, InIter2, T](Policy pol, InIter1 f1, InIter1 l1, InIter2 f2, T init) -> T;
$fn:"gcd"[T: Integral](T m, T n) -> T { $ret m /* n; }
$fn:"lcm"[T: Integral](T m, T n) -> T { $ret m */ n; }
$fn:"midpoint"[T](T a, T b) -> T;
```

## 42.1 Numeric algorithm details

| Function | Precondition on `binop` | Order / determinism | Overflow behaviour | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `accumulate(first, last, init, binop)` | none | strict left-to-right | per `binop` (integers `$panic` in debug, wrap only with explicit `wrapping_add`) | |
| `reduce(pol, first, last, init, binop)` | associative **and** commutative | unspecified under `par*` | as above | `reduce_ordered` is the deterministic variant |
| `transform_reduce(pol, f1, l1, f2, init, reduce_op, transform_op)` | `reduce_op` associative + commutative | unspecified under `par*` | | default ops: `+`, `*` (dot product); 1-range form with unary transform |
| `inclusive_scan` / `exclusive_scan` (+ `transform_*`) | associative (not necessarily commutative) | result independent of policy for integers; float result may differ in last ulps | | work-efficient two-pass parallel prefix; `unseq` lowers to in-register Hillis-Steele then carry propagation |
| `adjacent_difference(first, last, out, binop)` | none | `out[0] = in[0]`, `out[i] = binop(in[i], in[i-1])` | | `out` may alias `in` exactly (in-place) |
| `partial_sum` | none | sequential | | alias of `inclusive_scan(seq, ...)` |
| `inner_product(f1, l1, f2, init, op1, op2)` | none | sequential left-to-right | | `transform_reduce` is the parallel form |
| `iota(first, last, v)` | `T: Incrementable` | | integer overflow `$panic` in debug | |
| `gcd(m, n)` / `lcm(m, n)` | `T: Integral` (not `bool`) | | `lcm` overflow -> `Err` via `checked_lcm`, `$panic` otherwise | operators `/*` and `*/` are the same functions on integers (constants-and-operators doc) |
| `midpoint(a, b)` | `T` integral, floating-point or pointer | | never overflows; integers round toward `a`, pointers must lie in the same allocation | |
| `lerp(a, b, t)` | floats | exact at `t == 0` and `t == 1`, monotonic | | defined in `$std::math`, re-exported here for `<numeric>` parity |
| `add_sat`, `sub_sat`, `mul_sat`, `div_sat`, `saturate_cast` (C++26 `<numeric>`) | integers | | clamp to `MIN`/`MAX` | in [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) as `saturating_cast` family |

`gcd(0, 0) == 0`, `lcm(0, x) == 0`; for signed `T`, `gcd(T::MIN, 0)` and `lcm` of `T::MIN` are unrepresentable: they return `Err(ERR_ITER_NUMERIC_OVERFLOW)` from the `checked_*` forms and `$panic` otherwise.

```vetra
# Worked example: parallel histogram prefix (CDF) of 8-bit pixels, deterministic.
$async $fn:"cdf_of_image"(&[u8] pixels) -> Result[$arr[u64, 256], IterError] {
    $var: $arr[u64, 256] hist <- [0u64; 256];
    for (p in pixels.iter()) { hist[*p as u64] <- hist[*p as u64] + 1u; }
    $var: $arr[u64, 256] cdf <- [0u64; 256];
    inclusive_scan(par_unseq, hist.begin(), hist.end(), cdf.begin()).await?;     # integer scan: policy-independent result
    $assert(cdf[255] == pixels.len());
    $ret Ok(cdf);
}
```


---

# 43. FORMAL STATE MACHINE: PARALLEL POLICY EXECUTION & WORK-STEALING DISPATCH ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

```vetra
$struct: $state_alg_policy_eval   { $id: 0; $name: "ALG_POLICY_EVALUATED"; }
$struct: $state_alg_sequential    { $id: 1; $name: "ALG_SEQUENTIAL_SISE"; }
$struct: $state_alg_simd_chunked  { $id: 2; $name: "ALG_UNSEQ_SIMD_SIME"; }
$struct: $state_alg_worker_forked { $id: 3; $name: "ALG_PARALLEL_MIME_FORKED"; $chunk_count: uint32; }
$struct: $state_alg_tree_joined   { $id: 4; $name: "ALG_REDUCTION_JOINED"; }
$struct: $state_alg_work_stolen   { $id: 5; $name: "ALG_THIEF_WORK_STOLEN"; }

$stmac: ($name <- "parallel_exec_policy_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_alg_policy_eval;

    $transition: ($from <- &$state_alg_policy_eval, $to <- &$state_alg_sequential, $guard <- (policy == ExecutionPolicyKind::Sequenced)) {
        $current_state <- &$state_alg_sequential;
    }
    $transition: ($from <- &$state_alg_policy_eval, $to <- &$state_alg_simd_chunked, $guard <- (policy == ExecutionPolicyKind::Unsequenced)) {
        $current_state <- &$state_alg_simd_chunked;
    }
    $transition: ($from <- &$state_alg_policy_eval, $to <- &$state_alg_worker_forked, $guard <- (policy == ExecutionPolicyKind::Parallel || policy == ExecutionPolicyKind::ParallelUnsequenced)) {
        $current_state <- &$state_alg_worker_forked;
    }
    $transition: ($from <- &$state_alg_worker_forked, $to <- &$state_alg_work_stolen, $guard <- (idle_worker_stole_chunk == true)) {
        $current_state <- &$state_alg_work_stolen;
    }
    $transition: ($from <- &$state_alg_work_stolen, $to <- &$state_alg_tree_joined, $guard <- (all_chunks_complete == true)) {
        $current_state <- &$state_alg_tree_joined;
    }
    $transition: ($from <- &$state_alg_worker_forked, $to <- &$state_alg_tree_joined, $guard <- (all_chunks_complete == true)) {
        $current_state <- &$state_alg_tree_joined;
    }
}
```

---

# 44. EXPORT DECLARATIONS ($export) & USAGE EXAMPLE

```vetra
$export: {
    $const: { seq, unseq, par, par_unseq },
    $trait: { FusedIterator, DoubleEndedIterator, ExactSizeIterator, IntoIterator, FromIterator, Extend, OutputIterator, ExecutionPolicy },
    $enum:  { ExecutionPolicyKind, IterError },
    $struct: { InputIteratorTag, OutputIteratorTag, ForwardIteratorTag, BidirectionalIteratorTag, RandomAccessIteratorTag, ContiguousIteratorTag, DefaultSentinel, IteratorTraits, SequencedPolicy, UnsequencedPolicy, ParallelPolicy, ParallelUnsequencedPolicy, $state_alg_policy_eval, $state_alg_sequential, $state_alg_simd_chunked, $state_alg_worker_forked, $state_alg_tree_joined, $state_alg_work_stolen },
    $obj:   { ReverseIterator, BackInsertIterator, FrontInsertIterator, MoveIterator },
    $fn:    { advance, distance, next, prev, sort, stable_sort, nth_element, find_if, transform, lower_bound, binary_search, make_heap, clamp, iota, reduce, inclusive_scan, exclusive_scan, transform_reduce, gcd, lcm, midpoint },
    $stmac: { parallel_exec_policy_fsm }
}
```

```vetra
at $env:$path::$default <- "std.stl"        get { "Vector" }
at $env:$path::$default <- "std.algorithms" get { "par_unseq", "iota", "inclusive_scan", "reduce", "sort" }

$fn:"parallel_prefix_pipeline"() -> i64 {
    $var: Vector[i64] data <- Vector[i64].with_capacity(4096);
    data.resize(4096, 0);
    iota(data.begin(), data.end(), 1);

    $var: Vector[i64] prefix <- Vector[i64].with_capacity(4096);
    prefix.resize(4096, 0);
    inclusive_scan(par_unseq, data.begin(), data.end(), prefix.begin());

    $ret reduce(par, prefix.begin(), prefix.end(), 0);
}
```

---

# 45. EXTENDED API REFERENCE: EDGE CASES, ERRORS, SAFETY & PARITY (`$std::iter` / `$std::algorithms`)

## 45.1 Mathematical & Iterator Edge Cases

- **`accumulate` vs `reduce`**: `accumulate` evaluates strictly left-to-right (`O(N)` sequential), preserving floating-point non-associativity. `reduce(par, ...)` may reorder and tree-reduce chunks in any order; the binary operator MUST be associative and commutative.
- **`midpoint(a, b)`**: never overflows `T::MAX` or underflows `T::MIN`; rounds half-way cases toward `a` (integers) and avoids overflow/underflow near `DBL_MAX`/`DBL_MIN` (floats).
- **`gcd` / `lcm`**: `gcd(0, 0) == 0`; `lcm(0, x) == 0`; negative signed inputs take absolute value in wider unsigned arithmetic (`ERR_ITER_NUMERIC_OVERFLOW` from `checked_lcm`/`checked_gcd`).
- **`unique` / `remove_if`**: compacts surviving elements to the front and returns the new logical `end` iterator without shrinking container capacity; callers must call `vec.truncate(new_end)` to drop trailing elements.
- **`advance` / `next` / `prev`**: `O(1)` for `RandomAccessIteratorTag` / `ContiguousIteratorTag`, `O(|n|)` for `Forward` / `Bidirectional`; passing negative `n` to a `ForwardIteratorTag` is a compile-time concept error (`ERR_ITER_CATEGORY_UNSUPPORTED`).

## 45.2 Error codes (`IterError`)

The legacy `ERR_ITER_001`-`ERR_ITER_006` ids are replaced by the registered enum below (band `E13300..E13319`, inside the core-std block `E13000`-`E13999`; registry row logged as `R2-C3-01`). Compile-time concept violations are diagnostics, not runtime codes (`E1000` range: unsatisfied trait bound; the legacy `ERR_ITER_001` for forward-only `advance(-n)` is such a compile-time diagnostic and also exists as a runtime variant for the dynamic path).

```vetra
@error_band("E13300..E13319")
$enum: IterError : u16 {
    ERR_ITER_CATEGORY_UNSUPPORTED = 13300,   # legacy ERR_ITER_001
    ERR_ITER_UNSORTED_INPUT       = 13301,   # legacy ERR_ITER_002 (binary_search/merge/set_* on unsorted input, debug profile)
    ERR_ITER_NUMERIC_OVERFLOW     = 13302,   # legacy ERR_ITER_003 (lcm/gcd/iota/sum overflow)
    ERR_ITER_CLAMP_BOUNDS         = 13303,   # legacy ERR_ITER_004 (lo > hi)
    ERR_ITER_WORKER_FAULT         = 13304,   # legacy ERR_ITER_005 (worker $routine panicked under par/par_unseq)
    ERR_ITER_INVALIDATED          = 13305,   # legacy ERR_ITER_006 (dynamic/FFI path: container reallocated)
    ERR_ITER_LENGTH_MISMATCH      = 13306,   # try_zip_eq
    ERR_ITER_BAD_COMPARATOR       = 13307,   # debug detection of a non-strict-weak ordering
    ERR_ITER_EMPTY                = 13308,   # exactly_one/reduce-with-checked on empty input
    ERR_ITER_MULTIPLE             = 13309,   # exactly_one/at_most_one with more than one element
    ERR_ITER_CANCELLED            = 13310    # par* handle dropped before completion (observed only through try_join)
}
```

| Variant | Raised by | Returns / panics |
| :--- | :--- | :--- |
| `ERR_ITER_CATEGORY_UNSUPPORTED` | `advance`/`prev` with negative `n` on a forward iterator, `sort` over a non-random-access iterator (dynamic path) | compile error on the static path; `Err` on the dynamic path |
| `ERR_ITER_UNSORTED_INPUT` | `binary_search`, `lower_bound`, `merge`, `set_*`, `includes` (debug) | `$panic` in debug; no check in `$release` (logic error, memory-safe) |
| `ERR_ITER_NUMERIC_OVERFLOW` | `checked_lcm`, `checked_sum`, `iota` past `T::MAX` | `Result` |
| `ERR_ITER_CLAMP_BOUNDS` | `try_clamp(v, lo, hi)` with `lo > hi` | `Result`; `clamp` `$panic`s |
| `ERR_ITER_WORKER_FAULT` | `par*` closure panicked | handle completes with `Err` |
| `ERR_ITER_INVALIDATED` | iterator dereferenced after container growth, dynamic path | `Result` |
| `ERR_ITER_LENGTH_MISMATCH` | `try_zip_eq` | `Result` |
| `ERR_ITER_BAD_COMPARATOR` | sort family in debug when `cmp(a, a) != Equal` or a 3-cycle is observed | `$panic` (debug only) |
| `ERR_ITER_EMPTY`, `ERR_ITER_MULTIPLE` | `try_exactly_one` | `Result` |
| `ERR_ITER_CANCELLED` | `try_join` on a cancelled `par*` handle | `Result` |

## 45.3 Thread-Safety, Memory Ownership & Parity

- **Thread-safety**: `seq` / `unseq` run on the calling thread; `par` / `par_unseq` require element access and user predicates/operators to be `Sync` and free of data races across disjoint subranges.
- **`MoveIterator`**: dereferencing moves ownership out of the source range; source elements are left in a moved-from state and not double-dropped.

| Feature | C | C++20 | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Iterator adaptors | – | `<iterator>` | `itertools` | `Iterator` adaptors | `Iterator` | `$std::iter` |
| Sequence algorithms | `qsort` / `bsearch` | `<algorithm>` | `sorted`, `bisect` | `slice` / `Iterator` | `Collections`, `Arrays` | `$std::algorithms::ops` |
| Prefix scans / gcd | – | `<numeric>` | `itertools.accumulate`, `math.gcd` | `scan`, `num::integer` | `Arrays.parallelPrefix` | `inclusive_scan` (`+++`), `gcd` (`/*`) |
| Execution policies | – | `<execution>` (`par_unseq`) | `multiprocessing` | `rayon` | `parallelStream` | `seq`, `unseq`, `par`, `par_unseq` |

## 45.6 Test & Benchmark Guidance

- **Differential policy tests**: assert `sort(seq, ...)` == `sort(par_unseq, ...)` and `inclusive_scan(seq, ...)` == `inclusive_scan(par_unseq, ...)` across sizes `0, 1, 15, 16, 17, 4096, 1_000_000`.
- **Edge-value tests**: test `midpoint(i64::MAX, i64::MAX - 2)` and `gcd(0, 0)` for zero overflow.

## 45.4 Migration table: C / C++ / Java / Python / Rust to Vetra

| Upstream | Symbol | Vetra | Status |
| :--- | :--- | :--- | :--- |
| C | `qsort`, `bsearch`, `qsort_s`, `lfind`, `lsearch` | `sort`/`sort_by`, `binary_search`, `find` (type-safe, no `void*`/callback ABI) | mapped |
| C++ `<iterator>` | `advance`, `distance`, `next`, `prev`, `begin/end/rbegin/cbegin/size/empty/data`, `reverse_iterator`, `move_iterator`, `back_insert_iterator`, `front_insert_iterator`, `insert_iterator`, `istream_iterator`, `ostream_iterator`, `istreambuf_iterator`, `counted_iterator`, `common_iterator`, `default_sentinel`, `unreachable_sentinel`, `basic_const_iterator` | Section 39/2.2: `ReverseIterator`, `MoveIterator`, `BackInsertIterator`, `FrontInsertIterator`, `InsertIterator`, `lines`/`bytes` stream sources (ASYNC), `DefaultSentinel`, `UnreachableSentinel`, `CountedIterator` via `take(n)`; `basic_const_iterator` = `iter()` over `&T` | mapped / N-A (`istream_iterator` is replaced by ASYNC stream sources) |
| C++ `<ranges>` | `views::iota/take/drop/filter/transform/reverse/split/lazy_split/join/join_with/elements/keys/values/enumerate/zip/zip_transform/adjacent/adjacent_transform/slide/chunk/chunk_by/stride/repeat/cartesian_product/take_while/drop_while/counted/common/as_const/as_rvalue/single/empty`, `ranges::to` | `iota`, `take`, `skip`, `filter`, `map`, `rev`, `split`, `flatten`, `intersperse`, `enumerate`, `zip`, `windows`, `chunks`, `chunk_by`, `step_by`, `repeat`, `product`, `collect[C]` (see 2.2/2.3) | mapped |
| C++ `<algorithm>` | all non-modifying, modifying, partitioning, sorting, binary search, set, heap, min/max, permutation algorithms incl. `ranges::` variants and projections | Section 41/4.1 | covered/added |
| C++ `<numeric>` | `accumulate`, `inner_product`, `adjacent_difference`, `partial_sum`, `iota`, `reduce`, `transform_reduce`, `*_scan`, `gcd`, `lcm`, `midpoint`, `lerp`, saturating ops | Section 42/5.1 | covered/added |
| C++ `<execution>` | `seq`, `par`, `par_unseq`, `unseq`, `execution::sender`-based schedulers (P2300) | Section 40/3.1; senders map to `$handle[T]` + `$tc` | mapped |
| Java | `Iterator`, `ListIterator`, `Spliterator`, `Iterable`, `Stream`/`IntStream`/`LongStream`/`DoubleStream`, `Collectors`, `Collections.sort/binarySearch/shuffle/reverse/rotate/swap/fill/frequency/disjoint/nCopies/max/min`, `Arrays.sort/parallelSort/parallelPrefix/binarySearch/fill/setAll/equals/mismatch/compare` | `Iterator`/`DoubleEndedIterator` (`ListIterator` = `CursorMut`), `Spliterator` = chunking of `par_*` (not exposed), 2.3-2.4 collectors, 4.1 algorithms | mapped |
| Python | `iter`, `next`, `enumerate`, `zip`, `map`, `filter`, `reversed`, `sorted`, `min`, `max`, `sum`, `any`, `all`, `itertools.*` (all 20 functions), `functools.reduce`, `heapq.merge`, `bisect.*`, `statistics` scan helpers | 2.3-2.4 | covered |
| Rust | `Iterator` (all provided methods), `DoubleEndedIterator`, `ExactSizeIterator`, `FusedIterator`, `Peekable`, `slice::{sort*, binary_search*, chunks*, windows, rotate_*, split*, select_nth_unstable, partition_point}`, `itertools` crate (adaptors listed in 2.3), `rayon::prelude`, `num_integer::{gcd, lcm}` | 2.1-2.4, 4.1, 3.1 | covered |

| Not provided | Reason |
| :--- | :--- |
| C++ `std::sort` on `std::list`/forward iterators | not random access; use `$linked_list::sort` or collect to `Vector` |
| C++ `std::execution::sender` pipelines as a separate model | Hyper-Async `$handle[T]` + `$tc` already is the sender/receiver model |
| Java `Stream.parallel()` common-pool implicit sharing | explicit `par_*` / `par` policy with named worker pool avoids hidden global state |
| Python generator `send()`/`throw()` | generators are `$iter[T]` pull-only; two-way coroutines are `$routine` + channels |
| Rust `Iterator::by_ref` lifetimes beyond borrow rules | covered by borrow checker (`by_ref()` exists) |

## 45.5 Tests and benchmarks (`$test:` / `$bench:`)

```vetra
$test: "sort_policies_agree" {
    for (n in [0u64, 1u64, 15u64, 16u64, 17u64, 4096u64, 1_000_000u64]) {
        $var: Vector[u64] a <- pseudo_random_vec(n, 42u);
        $var: Vector[u64] b <- a.clone();
        sort(seq, a.begin(), a.end());
        sort(par_unseq, b.begin(), b.end()).await_blocking_in_test();
        $assert(a == b);
    }
}

$test: "stable_sort_preserves_equal_key_order" {
    $var: Vector[(u8, u32)] v <- Vector[(u8, u32)]::from_slice(&[(1u8, 0u32), (0u8, 1u32), (1u8, 2u32), (0u8, 3u32)]);
    stable_sort_by_key(&mut v, $lambda(p): p.0);
    $assert(v == Vector[(u8, u32)]::from_slice(&[(0u8, 1u32), (0u8, 3u32), (1u8, 0u32), (1u8, 2u32)]));
}

$test: "scan_matches_sequential_for_all_policies" {
    $var: Vector[i64] d <- Vector[i64]::from_iter(1I64..=5000I64);
    $var: Vector[i64] s1 <- Vector[i64]::with_capacity(5000u); s1.resize(5000u, 0I64);
    $var: Vector[i64] s2 <- s1.clone();
    inclusive_scan(seq, d.begin(), d.end(), s1.begin());
    inclusive_scan(par_unseq, d.begin(), d.end(), s2.begin()).await_blocking_in_test();
    $assert(s1 == s2);
}

$test: "midpoint_no_overflow_and_gcd_zero" {
    $assert(midpoint(i64::MAX, i64::MAX - 2I64) == i64::MAX - 1I64);
    $assert(gcd(0I64, 0I64) == 0I64);
    $assert(lcm(0u32, 7u32) == 0u32);
}

$test: "par_panic_surfaces_as_worker_fault" {
    $var: Vector[u32] v <- Vector[u32]::from_iter(0u32..100000u32);
    $var: Result[$void, IterError] r <- for_each(par, v.begin(), v.end(), $lambda(x): if (*x == 77777u32) { $panic("boom"); }).await_blocking_in_test();
    $assert(r == Err(IterError::ERR_ITER_WORKER_FAULT));
}

$bench: "inclusive_scan_par_unseq_64mi"(iterations: 20, warmup: 3) {
    $var: Vector[i64] d <- Vector[i64]::with_capacity(1u << 26); d.resize(1u << 26, 1I64);
    $var: Vector[i64] o <- d.clone();
    inclusive_scan(par_unseq, d.begin(), d.end(), o.begin()).await_blocking_in_test();
    black_box(&o);
}

$bench: "sort_u64_1m_random"(iterations: 50, warmup: 5) {
    $var: Vector[u64] a <- pseudo_random_vec(1_000_000u, 7u);
    sort(seq, a.begin(), a.end());
    black_box(&a);
}
```

> **PENDING CONVENTION (R2-C3-02)**: a test-only blocking wait on `$handle[T]` is not defined in `docs/conventions/` (C: `pthread_join`; C++: `std::future::get`; Java: `CompletableFuture.join`; Python: `asyncio.run`/`Future.result`; Rust: `futures::executor::block_on`). Proposed form: `$test`/`$bench` bodies may call `h.await_blocking_in_test()`; rejected (E-class diagnostic) outside `$test`/`$bench`.

`await_blocking_in_test()` is the `$test`-only adaptor that drives the `$handle` to completion on the test scheduler (tests are the one place a blocking wait is allowed; production code uses `.await`). Property tests additionally check: `sort` output is a permutation of the input and non-decreasing; `stable_sort` equals `sort_by_key` with the original index as tie-break; `partition_point` agrees with a linear scan; `reduce(par)` equals `accumulate` for associative integer ops; comparator-violation detection only triggers in debug.



## Additional source libraries: iteration utils (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `more-itertools` | extra iterator recipes (chunked, windowed, partition) | iterators and algorithms module recipes |
| `toolz` | functional helpers (pipe, compose, groupby) | functional dataclasses and iterators modules |
| `lodash-es` | utility functions for collections | iterators and algorithms module (map, filter, groupBy, chunk, uniq) |
| `es-toolkit` | modern utility functions | same |
| `samber/lo` | generic helpers over slices for Go | same |

---

# 46. SORTED SEQUENCE BISECTION LIBRARY ($std::algorithms, sorted sequence part)

- **NOTE**: Covers Python `bisect` (public functions only). Pure `COMPUTE`: no blocking, no allocation beyond the caller's container, wait-free. The heap half of the former heap queue and bisection document is section 86 of [`std-data-structures-library.md`](std-data-structures-library.md).
- **NOTE**: Snake_case, no dunder names. Comparison uses `T: Ord`; the `key` parameter is `Option[Fn[(&T) -> K]]` with `K: Ord`. The functions carry the prefix `sorted_sequence_`.

# 47. Purpose and dependencies

Binary search and insertion into sorted slices. Depends on the search part of this document (`lower_bound`, `upper_bound`).

# 48. Python-to-Vetra mapping

## 48.3 bisect (functions)

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `bisect_left(a, x, lo, hi, key)` | `sorted_sequence_left[T: Ord, K: Ord](&[T] a, K x, uint64 lo, Option[uint64] hi, Option[Fn[(&T) -> K]] key) -> Result[uint64, SortedSequenceError]` | `ERR_BISECT_BAD_RANGE` if `lo > hi` or `hi > len`; `key` applies to elements only |
| `bisect_right(a, x, lo, hi, key)` | `sorted_sequence_right[...]` same shape | insertion point after equals |
| `bisect(a, x, ...)` | `sorted_sequence_point[...]` | alias of `sorted_sequence_right` |
| `insort_left(a, x, lo, hi, key)` | `sorted_sequence_insert_left[T: Ord, K: Ord](&$list[T] a, T x, uint64 lo, Option[uint64] hi, Option[Fn[(&T) -> K]] key) -> Result[void, SortedSequenceError]` | key applied to `x` too, as Python |
| `insort_right(a, x, ...)` | `sorted_sequence_insert_right[...]` | |
| `insort(a, x, ...)` | `sorted_sequence_insert[...]` | alias of `sorted_sequence_insert_right` |

`bisect` has no public variables or classes.

# 49. Error band

Band `SortedSequenceError`: numbers PENDING.

| Name | Meaning |
| :--- | :--- |
| `ERR_BISECT_BAD_RANGE` | `lo`/`hi` outside the slice |

# 50. Decisions

| Item | Decision |
| :--- | :--- |
| `key` on `sorted_sequence_*` | folded into `less` by the caller in the closure forms |
| mixed-type items | rejected at compile time by `T: Ord` |
| float elements | allowed only when the float gate is open; NaN ordering follows total order of std-numerics |

# 51. Examples

```vetra
$var: $list[int64] a <- [1, 2, 4, 4, 9];
assert_eq(sorted_sequence_left(&a, 4, 0, None, None).unwrap(), 2);
assert_eq(sorted_sequence_right(&a, 4, 0, None, None).unwrap(), 4);
sorted_sequence_insert(&a, 5, 0, None, None);
```

# 52. Tests

1. `sorted_sequence_left/right` at both ends, duplicates, `lo`/`hi` bounds and `ERR_BISECT_BAD_RANGE`.
2. `sorted_sequence_insert_*` keeps the slice sorted and places equal items left/right of equals.

---

# 53. TOPOLOGICAL SORTER LIBRARY ($std::algorithms_topological)

- **NOTE**: Covers Python `graphlib` (public constants, functions, classes only): `TopologicalSorter` and `CycleError`. Pure `COMPUTE`: no blocking, no allocation beyond the caller's buffers.
- **NOTE**: Snake_case, no dunder names. The reference is CPython `Lib/graphlib.py` (Kahn's algorithm with a per-node predecessor counter, a `_ready_nodes` list in insertion order, and a depth-first `_find_cycle`).

# 54. Purpose, layering, internals

Topological ordering of a dependency graph with an incremental protocol (`prepare`, `get_ready`, `done`) so that independent nodes can be processed in parallel. Depends only on `std-data-structures-library.md` slices. How the reference works: `add(node, *preds)` registers `node` first and then each predecessor in order (this fixes the node order), stores `npredecessors` on the node and appends `node` to each predecessor's successor list; `prepare` runs `_find_cycle` and fills the ready list with every node whose counter is zero in node order; `get_ready` returns and clears the ready list and counts the nodes as passed out; `done` marks a passed-out node finished and decrements its successors, appending those that reach zero to the ready list in successor order. `static_order` repeats `get_ready` and `done` until inactive.

# 55. Python-to-Vetra mapping

## 55.1 Variables and constants
Python `graphlib` has no public variables. Vetra status constants: `TOPOLOGICAL_OK` (0), `TOPOLOGICAL_ERR_FULL`, `TOPOLOGICAL_ERR_PREPARED`, `TOPOLOGICAL_ERR_NOT_PREPARED`, `TOPOLOGICAL_ERR_CYCLE`, `TOPOLOGICAL_ERR_NOT_READY`, `TOPOLOGICAL_ERR_UNKNOWN_NODE` (section 56).

## 55.2 Class TopologicalSorter

| Python | Vetra (built, level one, `int64` node values) | Notes |
| :--- | :--- | :--- |
| `TopologicalSorter(graph=None)` | `topo_init(&TopoSorter, nodes, edge_node, edge_pred, indeg, state, ready, work, cycle) -> int64` | caller buffers replace the dicts; `graph` is loaded by `topo_add_edge` calls |
| `add(node, *predecessors)` | `topo_add_node(&s, node)` and one `topo_add_edge(&s, node, pred)` per predecessor, in order | `ERR_TOPOLOGICAL_PREPARED` after `prepare` (Python `ValueError`); duplicate edges count twice as in Python |
| `prepare()` | `topo_prepare(&s) -> int64` | `ERR_TOPOLOGICAL_CYCLE` (Python `CycleError`); `ERR_TOPOLOGICAL_PREPARED` on a second call |
| `is_active()`, `__bool__` | `topo_is_active(&s, &bool out) -> int64` | `ERR_TOPOLOGICAL_NOT_PREPARED` before `prepare` |
| `done(*nodes)` | `topo_done(&s, node) -> int64`, call per node | `ERR_TOPOLOGICAL_NOT_READY` (not passed out or done twice), `ERR_TOPOLOGICAL_UNKNOWN_NODE` |
| `get_ready()` | `topo_get_ready(&s, out, &count) -> int64` | copies and clears the ready list; `ERR_TOPOLOGICAL_FULL` when `out` is short |
| `static_order()` | `topo_static_order(&s, out, &count) -> int64` | eager, writes the whole order instead of a generator; same order as the reference |
| node of any hashable type | `int64` | arbitrary keys need hashing and generics: stub, see GAPS.md |
| `__class_getitem__`, `_NodeInfo`, `_ready_nodes`, `_find_cycle` and other underscore names | internal; `_find_cycle` is built as `topo_find_cycle` (not exported), the report is `topo_cycle_len(&s)`, `topo_cycle_at(&s, i)` | |
| (extra) `len(node2info)` | `topo_node_count(&s)` | |

## 55.3 Exception CycleError

`CycleError(ValueError)`: `args[1]` is the list of nodes of one cycle with the first node repeated at the end. Vetra: status `ERR_TOPOLOGICAL_CYCLE` and the list through `topo_cycle_len` / `topo_cycle_at` (`[1,3,2,1]` for `add(1,2) add(2,3) add(3,1)`, `[1,1]` for a self loop, both as in CPython).

# 56. Error band

Band `GraphlibError`, numbers assigned by the registry tool. `ERR_TOPOLOGICAL_FULL` 1 (a caller buffer is too small), `_PREPARED` 2, `_NOT_PREPARED` 3, `_CYCLE` 4, `_NOT_READY` 5, `_UNKNOWN_NODE` 6.

# 57. Reverse engineered design in Vetra code format

```vetra
$class: "TopologicalSorter"[N: Hash + Eq] {
    $fn:"new"(Option[&Map[N, $list[N]]] graph) -> TopologicalSorter[N];
    $method: "add"(N node, slice[N] predecessors) -> Result[void, GraphlibError];
    $method: "prepare"() -> Result[void, GraphlibError];          # CycleError carries $list[N]
    $method: "is_active"() -> Result[bool, GraphlibError];
    $method: "done"(slice[N] nodes) -> Result[void, GraphlibError];
    $method: "get_ready"() -> Result[$list[N], GraphlibError];
    $method: "static_order"() -> Result[$list[N], GraphlibError];
}
```
The built subset is the `int64` instance with explicit buffers (one node lookup is a linear scan: node counts are small in dependency use; a hashed variant needs the generics rung).

# 58. Edge cases, platform and security notes

- Duplicate `add` of the same edge raises the predecessor counter twice and the successor list gets two entries: the node still becomes ready once.
- A self loop is a cycle. `done` of a node twice is an error, not a no-op.
- Buffers are bounded by the caller: no unbounded allocation from untrusted graphs. Cycle search is iterative (explicit stack), so deep chains cannot overflow the call stack.
- No platform dependence.

# 59. Test plan

Known answers from CPython (`tests/stdlib/misc_modules/graphlib_basic`): static order `[1,5,2,3,4,6]`, cycle lists, self loop, not-prepared, not-ready, unknown node, add after prepare. Rigorous pass later: random DAG against a reference order, 1000 node chain, buffer-full paths, duplicate edges.
