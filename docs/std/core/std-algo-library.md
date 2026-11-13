# STANDARD ALGORITHMS & COMPUTATIONAL GEOMETRY LIBRARY SPECIFICATION ($std::algo)

- **NOTE**: This specification defines the complete Standard Algorithms Library (`$std::algo`, aliased as `$std::algorithm`). It encompasses high-throughput sorting, searching, selection, graph routing, tree indexing, multi-pattern string automata, dynamic programming, and computational geometry. For the full **NetworkX/igraph/Boost-parity graph & tree containers, advanced algorithms (Dinic, Edmonds Blossom, Boykov-Kolmogorov, Louvain/Leiden, Boyer-Myrvold planarity, VF2/Bliss, Link-Cut/Persistent/Merkle/Suffix/vEB/Wavelet trees), and store formats** (`.vgr`, `GraphML`, `DOT`, `Newick`), see the [`std-graph-tree`](../graphs/std-graph-tree-library.md) package ([`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md), [`std-graphs-algorithms-library.md`](../graphs/std-graphs-algorithms-library.md)).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::algo` is organized into modular algorithmic domains designed for maximum instruction-level parallelism, zero-allocation iterators, and cache-line locality:

| Sub-Namespace | Algorithmic Scope | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::algo::sort`** | Dual-Pivot Quicksort, Timsort, RadixSort (LSD/MSD), SIMD BlockSort, Heapsort, In-place MergeSort | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |
| **`$std::algo::search`** | Binary Search, Exponential Search, Interpolation Search, `lower_bound`, `upper_bound`, QuickSelect, Median-of-Medians | `$vmem.$tier0_cache` |
| **`$std::algo::graph`** | Dijkstra (Fibonacci/4-ary Heap), A* Heuristic, Tarjan SCC, Kahn Topological Sort, Bellman-Ford, Kruskal/Prim MST, Hopcroft-Karp | `$vmem.$tier2_dram` |
| **`$std::algo::tree`** | KD-Tree ($k$-NN search), R-Tree (spatial bounding boxes), Interval Tree, Fenwick (BIT), Segment Tree (lazy propagation) | `$vmem.$tier2_dram` |
| **`$std::algo::string`** | Aho-Corasick Multi-Pattern Automaton, Knuth-Morris-Pratt (KMP), Boyer-Moore-Horspool, Rabin-Karp, Levenshtein Distance, LCS | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |
| **`$std::algo::geo`** | Graham Scan Convex Hull, Monotone Chain, Simplex Linear Programming, Nelder-Mead Optimization | `$vmem.$tier0_cache` |

---

# 2. HIGH-PERFORMANCE SORTING & SELECTION ($std::algo::sort & $std::algo::search)

## 1. Supported Sorting Paradigms
1. **Timsort (`timsort`)**: Adaptive, stable hybrid sort identifying natural monotonic runs in $O(N)$ best case and $O(N \log N)$ worst case.
2. **Dual-Pivot Quicksort (`quicksort`)**: Cache-optimized recursive partitioner utilizing Yaroslavskiy's dual-pivot strategy with insertion sort fallback at $N \le 32$.
3. **RadixSort (`radix_sort`)**: Non-comparative LSD/MSD linear-time sort ($O(N \cdot \frac{W}{B})$) for integer and floating-point arrays using 8-bit or 11-bit histogram bins.
4. **SIMD BlockSort (`simd_sort`)**: AVX-512/AVX2 accelerated sorting network for short contiguous vectors (up to 128 elements per pass without branch mispredictions).

## 2. Selection & Range Search Paradigms
1. **QuickSelect (`quickselect`)**: In-place $O(N)$ average selection of the $k$-th smallest element with Floyd-Rivest sampling acceleration.
2. **Median-of-Medians (`select_deterministic`)**: Worst-case $O(N)$ deterministic order statistics for adversarial workloads.
3. **Interpolation Search (`interpolation_search`)**: $O(\log \log N)$ expected search time on uniformly distributed sorted arrays.

```vetra
$struct: SortMetrics {
    u64 element_count;
    u64 comparisons;
    u64 swaps;
    u64 elapsed_nanoseconds;
}

$class: "Sorter" {
    $fn:"timsort"[T: Comparable](&mut $list[T] data) -> SortMetrics;
    $fn:"quicksort"[T: Comparable](&mut $list[T] data) -> SortMetrics;
    $fn:"radix_sort"(mut $buf[u64] data) -> void;
    $fn:"simd_sort_f32"(mut $buf[f32] data) -> void;
    $fn:"heapsort"[T: Comparable](&mut $list[T] data) -> void;
}

$class: "Searcher" {
    $fn:"binary_search"[T: Comparable](&$list[T] data, T key) -> Option<u64>;
    $fn:"lower_bound"[T: Comparable](&$list[T] data, T key) -> u64;
    $fn:"upper_bound"[T: Comparable](&$list[T] data, T key) -> u64;
    $fn:"quickselect"[T: Comparable](&mut $list[T] data, u64 k) -> T;
    $fn:"interpolation_search"(mut $buf[u64] data, u64 key) -> Option<u64>;
}
```

---

# 3. GRAPH & NETWORK ROUTING ALGORITHMS ($std::algo::graph)

Provides industrial-grade routing, topological analysis, and flow optimization over sparse and dense graphs:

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

$class: "Graph"[V: Hashable, E: Numeric] {
    $field: $dict[V, $list[Edge[V, E]]]: adjacency_list;

    $fn:"new"() -> Graph[V, E];
    $fn:"add_node"(V node) -> void;
    $fn:"add_edge"(V src, V dst, E weight) -> void;

    # Shortest path & traversal
    $fn:"dijkstra"(V start, V goal) -> PathResult[V];
    $fn:"a_star"(V start, V goal, fn(V, V) -> f64 heuristic) -> PathResult[V];
    $fn:"bellman_ford"(V start) -> Result[$dict[V, f64], string]; # Detects negative cycles

    # Structural decomposition
    $fn:"tarjan_scc"() -> $list<$list[V]>;                       # Strongly connected components
    $fn:"topological_sort"() -> Result[$list[V], string];        # Kahn's algorithm
    $fn:"kruskal_mst"() -> $list[Edge[V, E]];                    # Minimum Spanning Tree
    $fn:"hopcroft_karp"() -> u64;                                # Maximum bipartite matching
}
```

---

# 4. SPATIAL & RANGE QUERY DATA STRUCTURES ($std::algo::tree)

Multi-dimensional spatial queries and dynamic range operations:

## 1. KD-Tree (Multi-Dimensional Nearest Neighbors)
```vetra
$struct: SpatialPoint[D: u32] {
    $arr[f64, D]: coordinates;
}

$class: "KDTree"[T, D: u32] {
    $fn:"build"($list[(SpatialPoint[D], T)] points) -> KDTree[T, D];
    $fn:"nearest_neighbor"(SpatialPoint[D] query_point) -> Option<(SpatialPoint[D], T, f64)>;
    $fn:"k_nearest_neighbors"(SpatialPoint[D] query_point, u32 k) -> $list<(SpatialPoint[D], T, f64)>;
    $fn:"range_search"(SpatialPoint[D] min_bounds, SpatialPoint[D] max_bounds) -> $list<T>;
}
```

## 2. Segment Tree with Lazy Propagation
```vetra
$class: "SegmentTree"[T: Numeric] {
    $field: $buf[T]: tree_buffer;
    $field: $buf[T]: lazy_buffer;
    $field: u64 length;

    $fn:"build"($list[T] initial_values) -> SegmentTree[T];
    $fn:"range_query"(u64 start_idx, u64 end_idx) -> T;
    $fn:"range_update"(u64 start_idx, u64 end_idx, T add_val) -> void;
}
```

---

## 3. R-Tree Spatial Bounding Hierarchy, Interval Tree & Fenwick BIT (`$std::algo::tree`)
Implements `RTree`, `IntervalTree`, and `FenwickTree` (Binary Indexed Tree) promised in Section 1:
```vetra
$struct: BoundingBox2D {
    f64 min_x; f64 min_y;
    f64 max_x; f64 max_y;
}

$class: "RTree"[T] {
    $fn:"new"(u32 max_entries_per_node) -> RTree[T];
    $fn:"insert"(BoundingBox2D bbox, T payload) -> void;
    $fn:"query_intersecting"(BoundingBox2D region) -> $list<T>;
}

$class: "IntervalTree"[T] {
    $fn:"new"() -> IntervalTree[T];
    $fn:"insert"(i64 low, i64 high, T payload) -> void;
    $fn:"query_overlapping"(i64 low, i64 high) -> $list<T>;
}

$class: "FenwickTree"[T: Numeric] {
    $field: $buf[T]: bit_array;
    $fn:"new"(u64 size) -> FenwickTree[T];
    $fn:"add"(u64 idx, T delta) -> void;
    $fn:"prefix_sum"(u64 idx) -> T;
    $fn:"range_sum"(u64 left, u64 right) -> T;
}
```

---

# 5. STRING AUTOMATA & PATTERN MATCHING ($std::algo::string)

Provides multi-pattern string matching and edit distance computations:

```vetra
$struct: MatchSpan {
    u32 pattern_index;
    u64 start_offset;
    u64 end_offset;
    string matched_text;
}

$class: "AhoCorasick" {
    $field: *void automaton_trie_root;

    $fn:"compile"($list[string] patterns) -> AhoCorasick;
    $fn:"find_all"(string text) -> $list<MatchSpan>;
    $fn:"stream_search"(&mut $buf[u8] stream_chunk) -> $list<MatchSpan>;
}

$fn:"kmp_search"(string pattern, string text) -> $list<u64>;
$fn:"boyer_moore"(string pattern, string text) -> Option<u64>;
$fn:"levenshtein_distance"(string s1, string s2) -> u64;
$fn:"longest_common_subsequence"(string s1, string s2) -> string;
```

---

# 6. COMPUTATIONAL GEOMETRY & OPTIMIZATION ($std::algo::geo)

```vetra
$struct: Point2D {
    f64 x;
    f64 y;
}

$struct: ConvexHullResult {
    $list[Point2D]: hull_vertices;
    f64 perimeter;
    f64 area;
}

$fn:"graham_scan"($list[Point2D] points) -> ConvexHullResult;
$fn:"simplex_optimize"(mut $buf[f64] objective, mut $buf[f64] constraints_matrix, mut $buf[f64] rhs) -> Result[$list<f64>, string];

# Decision-Tree Histogram Split & Manifold Affinity Graph Kernels (backing $std::ml)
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

---

# 7. FORMAL STATE MACHINE: GRAPH PATHFINDING LIFECYCLE ($stmac)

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

# 8. PARALLEL WORK-STEALING ALGORITHMS (`$std::algo::parallel`)

Provides high-throughput parallel divide-and-conquer and streaming algorithms accelerated across `$worker_pool` `$micro_routine` and `$nano_routine` workers under `$tc` work-stealing governance:

| Algorithm | Execution Mode | Pipelining | Worker Decomposition |
| :--- | :--- | :--- | :--- |
| **`par_sort`** | `MIME` + `SIME` leaf sort | `parallel` | Sample-sort pivot partitioning via Chase-Lev `$micro_routine` forks + AVX-512 bitonic leaf `$pico_routine` |
| **`par_map`** | `SIME` / `MIME` | `parallel` | Adaptive work-stealing range splitting (`$par_for`) + SIMD chunk vectorization |
| **`par_reduce`** | Tree reduction | `serial` / `parallel` | Per-worker cache-padded partial accumulators combined via `$chan` tree |
| **`par_scan`** | Blelloch parallel prefix | `parallel` | Up-sweep / down-sweep staged across synchronized `$worker_pool` barriers |
| **`par_filter`** | Compaction pipeline | `parallel` | Parallel predicate evaluation (`$nano_routine`) |> prefix-sum scatter write |

```vetra
$class: "ParallelPoolRunner" {
    $attr: pool_name: string;
    $attr: min_split_grain: uint32;
}

$fn:"par_sort"[T]($mut_ref slice: Arr[T:N], string tc_name) -> void {}
$fn:"par_map"[T, U](Arr[T:N] src, $nano_routine f, string tc_name) -> Arr[U:N] {}
$fn:"par_reduce"[T](Arr[T:N] src, T identity, $nano_routine op) -> T {}
$fn:"par_scan"[T](Arr[T:N] src, $nano_routine op) -> Arr[T:N] {}
$fn:"par_filter"[T](Arr[T:N] src, $nano_routine pred) -> $list<T> {}
```


---

# 9. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        Sorter,
        Searcher,
        Graph,
        KDTree,
        RTree,
        IntervalTree,
        FenwickTree,
        SegmentTree,
        AhoCorasick,
        ParallelPoolRunner
    };
    $fn: {
        kmp_search,
        boyer_moore,
        levenshtein_distance,
        longest_common_subsequence,
        graham_scan,
        simplex_optimize,
        par_sort,
        par_map,
        par_reduce,
        par_scan,
        par_filter,
        FeatureHistogramSplitter,
        AffinityGraphBuilder
    };
    $struct: {
        SortMetrics,
        Edge,
        PathResult,
        SpatialPoint,
        SegmentTree,
        MatchSpan,
        Point2D,
        ConvexHullResult,
        $state_path_uninit,
        $state_path_frontier_queued,
        $state_path_relaxing_edges,
        $state_path_goal_reached,
        $state_path_exhausted,
        $state_path_negative_cycle
    };
    $stmac: {
        graph_pathfinding_fsm
    }
}
```

---

# 10. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. High-Performance Multi-Pattern Matching (Aho-Corasick)
```vetra
at $env:$path::$default <- "std.algo" get { "AhoCorasick", "MatchSpan" }

$fn:"scan_security_tokens"(string source_code) -> void {
    $var: $list<string> threat_signatures <- [
        "AWS_SECRET_ACCESS_KEY",
        "PRIVATE_KEY",
        "BEGIN_RSA_PRIVATE_KEY",
        "DATABASE_PASSWORD"
    ];

    $var: AhoCorasick matcher <- AhoCorasick.compile(threat_signatures);
    $var: $list<MatchSpan> hits <- matcher.find_all(source_code);

    for (h in hits) {
        $std::io::println("Security Alert: Found token '{h.matched_text}' at offset [{h.start_offset}:{h.end_offset}]");
    }
}
```

## 2. A* Pathfinding Over a Spatial Waypoint Network
```vetra
at $env:$path::$default <- "std.algo" get { "Graph", "PathResult" }

$fn:"calculate_fastest_route"() -> void {
    $class: Graph[string, f64] network <- Graph[string, f64].new();
    network.add_edge("Station_Alpha", "Station_Beta", 14.5);
    network.add_edge("Station_Beta", "Station_Gamma", 22.0);
    network.add_edge("Station_Alpha", "Station_Gamma", 40.0);

    $var: PathResult[string] result <- network.dijkstra("Station_Alpha", "Station_Gamma");
    if (result.found) {
        $std::io::println("Optimal route found: Total cost = {result.total_cost}");
        for (node in result.path_nodes) {
            $std::io::println(" -> {node}");
        }
    }
}
```

---

# 11. EXTENDED API REFERENCE: COMPLEXITY, ERRORS, SAFETY & PARITY (`$std::algo`)

## 1. Complexity & Stability Matrix

| API | Time (avg / worst) | Extra space | Stable | Notes |
| :--- | :--- | :-: | :-: | :--- |
| `Sorter.timsort` | O(n log n) / O(n log n) | O(n/2) | Yes | Run-detecting merge sort; O(n) on presorted input (C++ `std::stable_sort`, Python `list.sort`, Java `Arrays.sort(Object[])`) |
| `Sorter.quicksort` | O(n log n) / O(n log n) (introsort fallback to `heapsort` at depth 2·⌊log₂ n⌋) | O(log n) | No | C++ `std::sort` |
| `Sorter.heapsort` | O(n log n) / O(n log n) | O(1) | No | |
| `Sorter.radix_sort` | O(w·n) | O(n) | Yes | LSD, 8-bit digits |
| `Sorter.simd_sort_f32` | O(n log n) | O(1) | No | NaNs ordered last (total order) |
| `Searcher.binary_search` / `lower_bound` / `upper_bound` | O(log n) | O(1) | – | C++ `std::lower_bound`, Rust `slice::binary_search`, Java `Arrays.binarySearch` |
| `Searcher.quickselect` | O(n) / O(n²) (median-of-medians fallback gives O(n)) | O(1) | No | C++ `std::nth_element` |
| `Graph.dijkstra` | O((V+E) log V) | O(V) | – | requires non-negative weights |
| `Graph.bellman_ford` | O(V·E) | O(V) | – | detects negative cycles |
| `Graph.tarjan_scc` / `topological_sort` | O(V+E) | O(V) | – | |
| `Graph.kruskal_mst` | O(E log E) | O(V) | – | |
| `Graph.hopcroft_karp` | O(E √V) | O(V) | – | |
| `KDTree.build` / `nearest_neighbor` | O(n log n) / O(log n) avg | O(n) | – | degrades toward O(n) in high D |
| `SegmentTree.range_query` / `range_update` | O(log n) | O(n) | – | lazy propagation |
| `FenwickTree.add` / `prefix_sum` | O(log n) | O(n) | – | |
| `AhoCorasick.compile` / `find_all` | O(Σ\|pattern\|) / O(\|text\| + matches) | O(Σ\|pattern\|) | – | |
| `kmp_search` / `boyer_moore` | O(n+m) / O(n/m) best, O(nm) worst | O(m) | – | |
| `levenshtein_distance` / `longest_common_subsequence` | O(n·m) | O(min(n,m)) | – | two-row DP |
| `graham_scan` | O(n log n) | O(n) | – | |

## 2. Preconditions & Edge Cases

- **Comparator contract**: a user comparator MUST define a strict weak ordering. A violating comparator produces a deterministic but unspecified permutation and, in `debug` profile, raises `ERR_ALGO_002`.
- **Empty and single-element input**: every sort and search returns immediately; `binary_search` on an empty slice returns `Err(insertion_point = 0)`.
- **`lower_bound` / `upper_bound`** return indices in `[0, len]`; `len` means "past the end".
- **NaN handling**: floating-point keys use IEEE-754 `totalOrder`; `-0.0 < +0.0`, NaN sorts last.
- **Graphs**: `dijkstra` on a graph with a negative edge returns `Err(ERR_ALGO_003)`; unreachable vertices report `PathResult.reachable == false` rather than an infinite sentinel; self-loops are permitted and parallel edges keep the minimum weight for shortest paths.
- **Overflow**: path sums use saturating arithmetic for integer weights and raise `ERR_ALGO_004` instead of wrapping.
- **Cancellation**: all `par_*` entry points observe the enclosing `$routine` stop token between chunks; a cancelled call returns `Err(ERR_ALGO_007)` and leaves the output range in a valid-but-unspecified order.

## 3. Error Codes (`ERR_ALGO_001`–`ERR_ALGO_010`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_ALGO_001` | `RANGE_OUT_OF_BOUNDS` | query range exceeds container length or `lo > hi` |
| `ERR_ALGO_002` | `COMPARATOR_INCONSISTENT` | detected non-strict-weak ordering (debug profile) |
| `ERR_ALGO_003` | `NEGATIVE_EDGE_WEIGHT` | `dijkstra` / `a_star` / `kruskal` with invalid weights |
| `ERR_ALGO_004` | `PATH_COST_OVERFLOW` | integer path accumulation overflow |
| `ERR_ALGO_005` | `NEGATIVE_CYCLE` | `bellman_ford` found a reachable negative cycle |
| `ERR_ALGO_006` | `GRAPH_HAS_CYCLE` | `topological_sort` on a cyclic graph |
| `ERR_ALGO_007` | `CANCELLED` | cooperative cancellation of a parallel algorithm |
| `ERR_ALGO_008` | `DIMENSION_MISMATCH` | `KDTree` query point dimension ≠ `D` |
| `ERR_ALGO_009` | `PATTERN_SET_EMPTY` | `AhoCorasick.compile` given no patterns |
| `ERR_ALGO_010` | `LP_INFEASIBLE_OR_UNBOUNDED` | `simplex_optimize` has no finite optimum |

## 4. Thread-Safety & Memory Ownership

- Free functions (`kmp_search`, `levenshtein_distance`, …) are pure and re-entrant.
- Immutable structures after `build` / `compile` (`KDTree`, `AhoCorasick`) are `Send + Sync`; mutating structures (`SegmentTree.range_update`, `FenwickTree.add`, `Graph.add_edge`) are `Send` only and require external synchronisation (`$std::sync::RwLock`).
- Sorting is **in-place** over a `&mut` slice borrow; scratch buffers are taken from the thread-local `$std::mem` arena and released before return.
- Result types (`PathResult`, `ConvexHullResult`, `MatchSpan` vectors) are **owned** by the caller.

## 5. Parity with Other Standard Libraries

| Feature | C | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Sort | `qsort` | `std::sort`, `stable_sort`, `partial_sort` | `sorted`, `list.sort` | `sort`, `sort_unstable` | `Arrays.sort`, `Collections.sort` | `Sorter.*` |
| Binary search | `bsearch` | `lower_bound`, `binary_search` | `bisect` | `binary_search` | `Arrays.binarySearch` | `Searcher.*` |
| n-th element | – | `nth_element` | `heapq.nsmallest` | `select_nth_unstable` | – | `Searcher.quickselect` |
| Heap ops | – | `make_heap`, `push_heap` | `heapq` | `BinaryHeap` | `PriorityQueue` | [`BinaryHeap`](std-collections-library.md) |
| Shortest path | – | Boost.Graph | `networkx` (3rd-party) | `petgraph` (3rd-party) | JGraphT (3rd-party) | `Graph.dijkstra` |
| Parallel algorithms | – | `std::execution::par` | `multiprocessing.Pool.map` | `rayon` (3rd-party) | `parallelStream` | `par_*` |

## 6. Test & Benchmark Guidance

- **Differential testing**: compare `timsort`, `quicksort`, `heapsort`, `radix_sort` outputs on 10⁶ random keys; stable sorts must preserve original index order for equal keys.
- **Adversarial inputs**: sorted, reverse-sorted, all-equal, organ-pipe, and median-of-3 killer sequences must stay within 2× the random-input time for `quicksort` (introsort guard).
- **Benchmark protocol**: warm up 3 iterations, report the median of 11; pin to one core with `$std::concurrency` affinity; report cycles/element using [`$std::time::cycle`](std-time-library.md).

```vetra
at $env:$path::$default <- "std.algo" get { "Sorter", "Searcher" }

$fn:"verify_sorted_and_searchable"(&mut $list<i64> data) -> Result[bool, string] {
    Sorter.timsort[i64](data);
    $var: u64 i <- 1u;
    while (i < data.len()) {
        if (data[i - 1u] > data[i]) { $ret Err("order violated at index {i}"); }
        i <- i + 1u;
    }
    $var: Result[u64, u64] hit <- Searcher.binary_search[i64](data, data[data.len() / 2u]);
    $ret Ok(hit.is_ok());
}
```
