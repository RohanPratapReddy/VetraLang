# STANDARD `std::dsa` ALGORITHMS & STL `<algorithm>`/`<numeric>` LIBRARY SPECIFICATION (`$std::dsa::algorithms`)

- **NOTE**: Member #3 of the **`std::dsa`** package ([`std-dsa-library.md`](std-dsa-library.md)). Provides complete, exhaustive Vetra APIs (`$struct` + `$impl` + `$cls` stateful engines and `$fn` pure kernels), asymptotic time/space complexities, and `COMPUTE` / `ASYNC` Hyper-Async variants for every algorithm, design paradigm, mathematical/number-theoretic method, geometry solver, and C++ STL `<algorithm>`/`<numeric>` primitive in [`dsa.pdf`](../../../.dmp/.oth/dsa.pdf).
- **NOTE**: All methods adhere to Rule `R3-1` (implicit `$cslf` receiver inside `$impl`), strict weak ordering (`Ord`) / IEEE-754 `totalOrder` for floats (`NaN` rejected on graph/heap weights with `ERR_DSA_NAN_WEIGHT`), cooperative `$yield` every `2^14` element-steps in long sequential `COMPUTE` calls, and `$deque[work_steal]` execution for `*_async` / parallel variants.

---

## Table of Contents

1. [Searching & Order-Statistic Algorithms (`$std::dsa::search`)](#1-searching--order-statistic-algorithms-stddsasearch)
2. [Sorting Algorithms (`$std::dsa::sort`)](#2-sorting-algorithms-stddsasort)
3. [Graph & Network Algorithms (`$std::dsa::graph_algo`)](#3-graph--network-algorithms-stddsagraph_algo)
4. [String, Pattern Matching & Compression Algorithms (`$std::dsa::string_algo`)](#4-string-pattern-matching--compression-algorithms-stddsastring_algo)
5. [Algorithmic Design Paradigms & DP Optimizations (`$std::dsa::paradigm`)](#5-algorithmic-design-paradigms--dp-optimizations-stddsaparadigm)
6. [Mathematical, Number-Theoretic, Numerical & Randomized Algorithms (`$std::dsa::math_nt`)](#6-mathematical-number-theoretic-numerical--randomized-algorithms-stddsamath_nt)
7. [Computational Geometry Algorithms (`$std::dsa::geo`)](#7-computational-geometry-algorithms-stddsageo)
8. [Exhaustive C++ STL `<algorithm>` & `<numeric>` Reference (`$std::dsa::stl_algo`)](#8-exhaustive-c-stl-algorithm--numeric-reference-stddsastl_algo)

---

## 1. Searching & Order-Statistic Algorithms (`$std::dsa::search`)

### 1.1 Linear & Interval Search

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

### 1.2 Selection & Order Statistics

| Algorithm / Vetra API | Time Complexity | Space | Description & Mechanics |
| :--- | :---: | :---: | :--- |
| `quickselect[T: Ord](s: &mut [T], k: uint64) -> &T` | $O(n)$ avg, $O(n^2)$ worst | $O(1)$ | Hoare's partitioning algorithm selecting $k$-th smallest element in-place. |
| `median_of_medians[T: Ord](s: &mut [T], k: uint64) -> &T` | Worst $O(n)$ | $O(n)$ / $O(\log n)$ | BFPRT algorithm splitting arrays into groups of 5 to guarantee deterministic linear-time pivot. |
| `introselect[T: Ord](s: &mut [T], k: uint64) -> &T` | Worst $O(n)$ | $O(1)$ | Hybrid Quickselect falling back to Median-of-Medians (`BFPRT`) or Heapselect upon recursion depth limit. |
| `floyd_rivest_select[T: Ord](s: &mut [T], k: uint64) -> &T` | $n + \min(k, n-k) + o(n)$ cmp | $O(1)$ | Statistically sampled pivot bounds minimizing comparison count on large arrays. |
| `boyer_moore_majority[T: Eq](s: &[T]) -> Option[&T]` | $O(n)$ | $O(1)$ | Locates candidate occurring $> \lfloor n/2 \rfloor$ times via streaming counter cancellation. |
| `misra_gries_heavy_hitters[T: Eq](s: &[T], k: uint64) -> $list[(T, u64)]` | $O(n)$ | $O(k)$ | Generalizes Boyer-Moore to track all elements occurring $> n/k$ times in a stream. |

---

## 2. Sorting Algorithms (`$std::dsa::sort`)

### 2.1 Comparison-Based Elementary Sorts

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

### 2.2 Comparison-Based Efficient & Hybrid Sorts ($O(n \log n)$)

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

### 2.3 Non-Comparison, Parallel & External Sorting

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

## 3. Graph & Network Algorithms (`$std::dsa::graph_algo`)

### 3.1 Traversal, Connectivity, SCC & DAG / Topological Sort

* **Traversal & Connectivity:**
  - `bfs(g, src)`, `zero_one_bfs(g, src)` ($O(V + E)$ using `$queue` or `$deque` for `{0, 1}` weights)
  - `bidirectional_bfs(g, src, dst)` ($O(b^d) \to O(b^{d/2})$ simultaneous meet-in-the-middle)
  - `dfs(g, src)` (classifies `tree`, `back`, `forward`, `cross` edges in $O(V + E)$) & `iterative_deepening_dfs` (`IDDFS`: DFS $O(d)$ space + BFS $O(b^d)$ completeness)
  - `kosaraju_scc(g)` (two DFS passes + transpose), `tarjan_scc(g)` (single DFS + low-link `$stack`), `gabow_scc(g)` (path-based dual `$stack` without explicit low-link) — all $O(V + E)$
  - `tarjan_bridges_and_articulation_points(g)` ($O(V + E)$ cut edges & cut vertices), `hopcroft_tarjan_biconnected_components(g)` ($O(V + E)$ edge stack partitioning), `solve_2sat(clauses)` (Implication Graph + SCC in $O(V + E)$)
* **Topological Sort & DAGs:**
  - `kahn_toposort(g)` (in-degree queue + cycle detection in $O(V + E)$), `dfs_postorder_toposort(g)`, `lex_smallest_toposort(g)` (Min-Heap in $O(V \log V + E)$), `critical_path_method(dag)` (Longest Path in DAG in $O(V + E)$).

### 3.2 Shortest Path Algorithms

| Algorithm / API | Edge Constraint | Time Complexity | Mechanics |
| :--- | :--- | :---: | :--- |
| `dijkstra(g, src)` *(+ `dijkstra_async`)* | Non-negative $w \ge 0$ | $O((V + E) \log V)$ (Binary Heap) / $O(E + V \log V)$ (Fib Heap) | Greedy priority-queue relaxation. |
| `dial_shortest_path(g, src, max_w)` | Integer $0 \le w \le W$ | $O(E + V \cdot W)$ | Circular bucketed queues avoiding log-factor heap overhead. |
| `astar_search(g, src, dst, h)` | Admissible/consistent heuristic $h$ | Best-first $f(n)=g(n)+h(n)$ | Informed heuristic search (w/ `ida_star`, `jump_point_search` symmetry breaking, `dstar_lite` incremental replanning). |
| `bellman_ford(g, src)` | Arbitrary signed $w$ | $O(V \cdot E)$ | Supports negative weights + detects reachable negative cycles (`ERR_DSA_NEGATIVE_CYCLE`). |
| `spfa(g, src)` | Arbitrary signed $w$ | $O(E)$ avg, $O(V \cdot E)$ worst | Queue-optimized Shortest Path Faster Algorithm. |
| `yen_k_shortest_paths(g, s, t, k)` & `eppstein(g, s, t, k)` | Non-negative | $O(k V (E + V \log V))$ / $O(E + V \log V + k)$ | Top $k$ loopless (`Yen`) or arbitrary (`Eppstein`) shortest paths. |
| `floyd_warshall(g)` | Negative edges allowed | $\Theta(V^3)$ time, $O(V^2)$ space | Dynamic programming All-Pairs Shortest Paths (APSP). |
| `johnson_apsp(g)` | Sparse w/ negative edges | $O(V^2 \log V + V E)$ | Reweights via Bellman-Ford potentials then runs $V$ Dijkstras. |
| `suurballe(g, s, t)` | Non-negative | $O((V + E) \log V)$ | Finds two edge-disjoint or vertex-disjoint paths of minimum combined cost. |

### 3.3 Minimum Spanning Trees, Directed Arborescences, Network Flows & Matching

* **MST & Steiner Trees:** `kruskal_mst(g)` ($O(E \log E)$ w/ DSU), `prim_mst(g)` ($O(E \log V)$ / $O(E + V \log V)$), `boruvka_mst(g)` ($O(E \log V)$ data-parallel), `reverse_delete_mst(g)`, `edmonds_chu_liu_arborescence(g, root)` (directed MST in $O(VE)$ or $O(E + V \log V)$), `karger_klein_tarjan_mst(g)` (expected linear $O(E)$ randomized MST), `dreyfus_wagner_steiner(g, terminals)` ($O(3^k V + 2^k V^2 + V E)$ Minimum Steiner Tree).
* **Network Flow, Cuts & Matching:**
  - `ford_fulkerson(g, s, t)` ($O(E \cdot |f^*|)$), `edmonds_karp(g, s, t)` ($O(V E^2)$), `dinic_maxflow(g, s, t)` ($O(V^2 E)$, $O(E \sqrt{V})$ unit nets), `push_relabel(g, s, t)` (Goldberg-Tarjan: $O(V^2 E)$ general, $O(V^3)$ FIFO, $O(V^2 \sqrt{E})$ Highest-Label), `isap_maxflow` & `mpm_maxflow`
  - **Min-Cut:** $s$-$t$ Min-Cut (Max-Flow Min-Cut theorem), `stoer_wagner_mincut(g)` (deterministic global min-cut $O(V E + V^2 \log V)$), `karger_stein_mincut(g)` (randomized $O(V^2 \log^3 V)$), `gomory_hu_tree(g)` ($V - 1$ max-flows encoding all $\binom{V}{2}$ cuts)
  - **Min-Cost Max-Flow (MCMF):** `successive_shortest_path_mcmf` (SPFA / Johnson potentials + Dijkstra) & `cycle_canceling_mcmf`
  - **Matching & Stable Marriage:** `hopcroft_karp(bip_g)` ($O(E \sqrt{V})$), `kuhn_bipartite(bip_g)` ($O(V E)$), `hungarian_assignment(cost_mat)` (Kuhn-Munkres $O(V^3)$), `edmonds_blossom(general_g)` ($O(V^2 E)$ general non-bipartite matching via odd-cycle blossom contraction), `gale_shapley_stable_matching(prefs)` ($O(V^2)$).

### 3.4 Cycles, Coloring, Tree Isomorphism & Advanced Tree Queries

* **Cycles, Tours & Coloring:** `hierholzer_eulerian(g)` ($O(E)$), `fleury_eulerian(g)` ($O(E^2)$), `floyd_cycle_detect` & `brent_cycle_detect` ($O(n)$ time, $O(1)$ space), `johnson_elementary_cycles(g)` ($O((V + E)(c + 1))$), `karp_min_mean_cycle(g)` ($O(V E)$), `welsh_powell_coloring`, `dsatur_coloring`, `bron_kerbosch_cliques(g)` (w/ pivoting), `prufer_encode` / `prufer_decode`, `ahu_tree_isomorphism(t1, t2)` ($O(V)$).
* **Advanced Tree Queries:**
  - `BinaryLiftingLca` ($O(n \log n)$ build, $O(\log n)$ query), `EulerTourRmqLca` / `FarachColtonBenderLca` ($O(n)$ build, $O(1)$ query), `tarjan_offline_lca` ($O(n \alpha(n))$ w/ DSU)
  - `HeavyLightDecomposition` (`HLD`, $O(\log^2 n)$ path queries/updates), `CentroidDecomposition` ($O(n \log n)$ path counting), `dsu_on_tree_sack` ($O(n \log n)$ offline small-to-large subtree queries), `LinkCutTree` (Sleator-Tarjan) & `EulerTourTree` ($O(\log n)$ amortized dynamic trees).

---

## 4. String, Pattern Matching & Compression Algorithms (`$std::dsa::string_algo`)

| Category | Algorithm / API | Complexity | Notes & Mechanics |
| :--- | :--- | :---: | :--- |
| **Exact Match** | `naive_match`, `kmp_search`, `z_algorithm`, `boyer_moore`, `boyer_moore_horspool`, `rabin_karp`, `aho_corasick_match`, `bitap_match`, `two_way_match` | $O(nm)$ naive; $\Theta(n+m)$ KMP/Z/Two-Way; $O(n+m+z)$ Aho-Corasick; sublinear $O(n/m)$ avg BM/BMH | `Bitap` supports bit-parallel $k$-mismatch queries; `Two-Way` matches in $O(n+m)$ time & $O(1)$ space (glibc `strstr`/Rust). |
| **Palindromes, Suffixes & Lex** | `manacher_palindromes`, `PalindromicTree` (`Eertree`), `ukkonen_suffix_tree`, `sais_suffix_array` / `dc3_skew`, `kasai_lcp`, `booth_min_rotation`, `duval_lyndon` | $\Theta(n)$ Manacher/Ukkonen/SA-IS/Kasai/Booth/Duval; $O(n \log \|\Sigma\|)$ Eertree | Linear-time suffix tree/array, LCP construction, minimal cyclic rotation, and Lyndon factorization. |
| **Approx, Phonetics & Compression** | `needleman_wunsch`, `smith_waterman`, `hirschberg_lcs_edit`, `myers_diff`, `soundex`, `metaphone`, `jaro_winkler`, `huffman_codec`, `arithmetic_codec`, `ans_codec`, `lz77`/`lz78`/`lzw`/`lzss`/`lzma`, `bwt_transform`, `mtf_transform` | $O(nm)$ / $O(\min(n,m))$ space (`Hirschberg`); $O((n+m)D)$ (`Myers`) / bit-parallel $O(\lceil m/w \rceil n)$ | Sequence alignment (`NW`/`SW`), linear-space diff (`Hirschberg`/`Myers`), phonetic/fuzzy metrics, entropy (`Huffman`/`Arithmetic`/`ANS` powering Zstd/LZFSE), Lempel-Ziv compressors, `BWT` + `MTF` (`bzip2`/FM-index). |

---

## 5. Algorithmic Design Paradigms & DP Optimizations (`$std::dsa::paradigm`)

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

## 6. Mathematical, Number-Theoretic, Numerical & Randomized Algorithms (`$std::dsa::math_nt`)

* **Number Theory & Cryptography:** Euclidean & Extended Euclidean (`gcd_euclid`, `extended_euclid` $ax + by = \gcd(a,b)$), Binary GCD / Stein's Algorithm (`binary_gcd_stein`); Sieve of Eratosthenes (`sieve_eratosthenes` $O(N \log \log N)$), Linear Sieve / Euler's Sieve (`linear_sieve_euler` $O(N)$ + $\phi(n), \mu(n)$), Sieve of Atkin (`sieve_atkin`); Binary Exponentiation & Montgomery Multiplication (`mod_pow_binary` $a^b \bmod m$, `montgomery_mul`); Chinese Remainder Theorem & Garner's Algorithm (`chinese_remainder`, `garner_crt`); Miller-Rabin, Solovay-Strassen & AKS Primality (`is_prime_miller_rabin`, `solovay_strassen`, `aks_primality`); Pollard's Rho, Pollard's $p-1$, Dixon's & Quadratic Sieve Factorization (`pollard_rho_factor`, `pollard_p_minus_1`, `dixon_factor`, `quadratic_sieve`); Baby-Step Giant-Step (Shanks), Pollard's Rho for Logarithms & Pohlig-Hellman (`bsgs_discrete_log`, `pollard_rho_log`, `pohlig_hellman`); Tonelli-Shanks & Cipolla's Modular Square Root (`tonelli_shanks_sqrt`, `cipolla_mod_sqrt` $x^2 \equiv n \pmod p$).
* **Linear Algebra & Numerical Methods:** `gaussian_elimination` / `gauss_jordan` (Real, Modular, and **`gf2_xor_basis`**), `lu_decomp`, `cholesky_decomp`, `qr_gram_schmidt` / `qr_householder`, `svd_decomp`; `newton_raphson`, `secant_method`, `bisection_root`; `simpson_integrate`, `adaptive_simpson`, `gaussian_quadrature`; `simplex_lp` (Dantzig) & `interior_point_lp`.
* **Randomized, Streaming & Offline Range:** `fisher_yates_shuffle` ($\Theta(n)$), `reservoir_sampling_r` ($O(n)$) & `reservoir_sampling_l` ($O(k(1 + \log(n/k)))$); `freivalds_matmul_verify` ($O(n^2)$), `schwartz_zippel_pit`, `simulated_annealing`, `genetic_algorithm`; `sqrt_decomposition`, `mo_algorithm`, `mo_with_updates`, `mo_on_trees` ($O((N + Q)\sqrt{N})$ offline block query reordering).

---

## 7. Computational Geometry Algorithms (`$std::dsa::geo`)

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

## 8. Exhaustive C++ STL `<algorithm>` & `<numeric>` Reference (`$std::dsa::stl_algo`)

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
