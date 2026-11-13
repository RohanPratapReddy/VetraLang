# STANDARD ALGORITHMS & COMPUTATIONAL GEOMETRY LIBRARY SPECIFICATION ($std::algo)

- **NOTE**: This specification defines the complete Standard Algorithms Library (`$std::algo`, aliased as `$std::algorithm`). It encompasses high-throughput sorting, searching, selection, graph routing, tree indexing, multi-pattern string automata, dynamic programming, combinatorics, randomized algorithms and computational geometry. For the full **NetworkX/igraph/Boost-parity graph & tree containers, advanced algorithms (Dinic, Edmonds Blossom, Boykov-Kolmogorov, Louvain/Leiden, Boyer-Myrvold planarity, VF2/Bliss, Link-Cut/Persistent/Merkle/Suffix/vEB/Wavelet trees), and store formats** (`.vgr`, `GraphML`, `DOT`, `Newick`), see the [`std-graph-tree`](../graphs/std-graph-tree-library.md) package ([`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md), [`std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md)). The generic C++ `<algorithm>` / `<numeric>` / `<execution>` sequence algorithms (find, transform, partition, merge, set operations, heap operations, `accumulate`, `iota`, scans, execution policies) live in [`std-iterators-and-algorithms-library.md`](std-iterators-and-algorithms-library.md); this document owns the *domain* algorithms (sorting engines, selection, graph/tree/spatial indexes, string automata, DP, geometry, optimisation kernels).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: every error is the typed `$enum` [`AlgoError`](#134-error-enum-algoerror-e13380e13399) (section 13.4); the former ordinals `ERR_ALGO_001`..`ERR_ALGO_010` survive only as the *legacy ordinal* column of that table. The receiver notation of methods is the dominant `$class` form of this file (implicit receiver); the owner has not chosen the final notation (gap `R2-A5-02`).

## Table of contents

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

- **Comparable**: a type is `Comparable` when it implements the `$std::concepts` `Ord` trait (`cmp(&self, &T) -> Ordering`, a *strict weak order* on the sort key). A comparator closure `fn(T, T) -> bool less` MUST satisfy irreflexivity (`less(a,a) == false`), asymmetry, transitivity, and transitivity of incomparability. `debug` profile spot-checks `less(a,a)` and `less(a,b) && less(b,a)` and raises `ERR_ALGO_COMPARATOR_INCONSISTENT`.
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
        fn(&Order o) -> (u32, u64) {
            # cached key: (inverted priority, order-preserving f64 bits)
            $ret (0xFFFF_FFFFu32 - o.priority, total_order_bits(o.total_eur));
        }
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

Provides industrial-grade routing, topological analysis, and flow optimization over sparse and dense graphs. The `Graph[V, E]` class here is the *lightweight adjacency-list kernel* used by routing code; the richer property-graph containers (multigraphs, attribute maps, `.vgr` I/O) and the algorithms below Edmonds/Dinic/Louvain are specified in [`std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md).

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

`k_nearest_neighbors` keeps a bounded max-heap of size `k` and prunes any subtree whose splitting hyperplane distance exceeds the current k-th best: O(log n + k) average for `D <= 8`; beyond `D ~ 16` the pruning ratio collapses and the cost approaches O(n) (use the approximate indexes of [`std-ml-library`](../ml-dl/std-ml-library.md) instead). Results are ordered by increasing distance, ties by insertion order. A query point whose dimension differs from `D` is a *compile-time* error when `D` is a const parameter; for runtime-dimension wrappers it is `Err(ERR_ALGO_DIMENSION_MISMATCH)`.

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
| Heap ops | - | `make_heap`, `push_heap` | `heapq` | `BinaryHeap` | `PriorityQueue` | [`BinaryHeap`](std-collections-library.md) |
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

**Not provided (N-A):** Python GIL-bound `multiprocessing` pools (replaced by `par_*`); Java `Collections.synchronizedList` sorting (use `RwLock`); C `qsort_s` runtime-constraint handlers (errors are `Result`); `std::sort` on non-random-access ranges (Vetra sorts `$list`/`$buf` slices only, linked structures are sorted through `merge`-based `Sorter`-free routines in [`std-collections-library.md`](std-collections-library.md)).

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
    Sorter.radix_sort_by_key[u64](&mut a, fn(&u64 x) -> u64 { $ret *x; });
    Sorter.pdqsort[u64](&mut b);
    assert_eq(a, b);
}
```
