# STANDARD TREE CONTAINERS, SPATIAL, PERSISTENT, CRYPTOGRAPHIC & TREE ALGORITHMS ($std::tree::*)

- **NOTE**: Member #2 of the **`std-graph-tree`** (`$std::graph` / `$std::tree`) Standard Library Package ([`std-graph-tree-library.md`](std-graph-tree-library.md), `$default` scope).
- **NOTE**: Provides exhaustive Vetra native parity across **balanced BSTs**, **cache-conscious multiway/integer B-Trees & van Emde Boas / Wavelet trees**, **string Prefix/Radix/Suffix trees**, **mergeable Fibonacci/Pairing/Radix heaps**, **Segment/Fenwick/Link-Cut/Euler-Tour/HLD/Centroid range & dynamic trees**, **KD/Ball/VP/Quad/Octree/R*/BVH/Range/Interval spatial trees**, **Merkle/Sparse-Merkle/Verkle/MPT/Rope/Finger/Rose/Disjoint-Set immutable & cryptographic trees**, and **classical linear/log-linear tree algorithms**.
- **NOTE**: Bridges cleanly without duplication to `DbEngine` (`SimdBPlusPageIndex`, `AdaptiveRadixTree` in [`database-engine.md`](../../engines/database-engine.md)), [`$std::algo`](../core/std-algo-library.md), [`$std::crypto::hash`](../crypto/std-crypto-hash-kdf-library.md), and `E8101..E8116` exceptions in [`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Traditional dunder syntax is strictly forbidden in runtime scopes.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (execution model, Hyper-Async)**: every container operation (`insert`, `get`, `remove`, `range_scan`, `query_*`, `link`/`cut`, `find`/`union_sets`, proofs, traversals) is class `COMPUTE`: it runs on the calling routine, never parks it, and takes `O(log N)`-class time. `ASYNC` (each with an `*_async` twin returning `$handle[Result[T, TreeContainerError]]`): bulk `build_*_async` for inputs above `2^20` elements (`SuffixTree`, `SuffixArrayLcpTree`, `WaveletTree`/`WaveletMatrix`, `BvhTree`, `BallTree`, `MerkleTree` leaf hashing fans out on the `$worker_pool` in fixed 4096-leaf blocks), every `save_async`/`load_async` (snapshot to `.vtree`), and `bridge_*` calls that hand pages to the database engine. **No call in this document is a `SYNC-GATE`**; the engine-owned gates touched indirectly are the TLB/page-table commit when a node slab grows and the atomic `__pipeline__` slot commit when a bulk build is scheduled on a `$pl`. Section 11.2 tabulates the classes.
- **NOTE (error band)**: new fallible APIs return `TreeContainerError` (`@error_band("E8180..E8199")`, prefix `ERR_TREE_`, claimed in `band-claims.txt`, inside the `E8100..E8199` graphs/trees band). The legacy named errors (`TreeBalanceViolation`, `HeapUnderflowError`, `DisjointSetOutOfBounds`, `MerkleProofVerificationError`, `CycleDetectedError`, `EdgeNotFound`, `GraphError`, i.e. the reserved set `E8101..E8116`) keep their meaning and remain the return types where printed below. See Section 11.1.
- **NOTE (generics, receivers)**: `Option[T]` / `Result[T, E]` replace the earlier angle forms; `$list<T>` / `$list<(A, B)>` keep the form already used in this file (brief rule); `&self` / `&mut self` / `$self_ref` receivers are kept as written (gap `R2-A5-02`); closures and `fn(&T, &T) -> f64` parameter types follow dominant usage (gap `R2-A3-12`). Opaque `u64` handles returned by heaps are `(generation << 32) | slot_index`; a handle whose generation no longer matches yields `ERR_TREE_STALE_HANDLE` (gap `R2-E5-02` records the newtype alternative).

---

# 1. SUB-NAMESPACE ARCHITECTURE & ASYMPTOTIC COMPLEXITY OVERVIEW

| Sub-Namespace | Tree Family | Representative Containers | Key Time Complexity | Key Space |
| :--- | :--- | :--- | :--- | :--- |
| **`$std::tree::bst`** | Self-Balancing & Randomized BSTs | `AVLTree`, `RedBlackTree`, `SplayTree`, `Treap`, `ImplicitTreap`, `ScapegoatTree`, `AATree`, `WeightBalancedTree`, `OrderStatisticTree` | $O(\log N)$ search/insert/erase/split/merge | $O(N)$ |
| **`$std::tree::btree`** | Multiway, Integer & Succinct | `BTree`, `BPlusTree`, `BStarTree`, `VanEmdeBoasTree`, `XFastTrie`, `YFastTrie`, `WaveletTree`, `WaveletMatrix` | $O(\log_B N)$, $O(\log \log U)$, $O(\log \sigma)$ | $O(N)$, $O(N \log \sigma)$ bits |
| **`$std::tree::trie`** | String, Radix & Suffix Indexes | `PrefixTrie`, `CompressedRadixTree`, `TernarySearchTree`, `BurstTrie`, `SuffixTree`, `SuffixArrayLcpTree` | $O(L)$ key op / $O(N)$ Ukkonen & SA-IS build | $O(\text{chars})$ / $O(N)$ |
| **`$std::tree::heap`** | Mergeable & Monotone Heaps | `DAryHeap`, `BinomialHeap`, `FibonacciHeap`, `PairingHeap`, `LeftistHeap`, `SkewHeap`, `MinMaxHeap`, `RadixHeap` | $O(1)$ Fibonacci merge/dec-key; $O(\log N)$ pop | $O(N)$ |
| **`$std::tree::range`** | Range, Persistent & Dynamic Link-Cut | `SegmentTree`, `SegmentTreeBeats`, `DynamicSparseSegmentTree`, `PersistentSegmentTree`, `FenwickTree1D`, `FenwickTree2D`, `LinkCutTree`, `EulerTourTree`, `HeavyLightDecomposition`, `CentroidDecomposition`, `SparseTableRmq`, `CartesianTree` | $O(\log N)$ / $O(1)$ RMQ / $O(\log N)$ amortized link-cut | $O(N)$ / $O(Q \log N)$ persistent |
| **`$std::tree::spatial`** | Metric, Spatial & Ray-Tracing | `KDTree`, `BallTree`, `VPTree`, `CoverTree`, `QuadTree`, `Octree`, `RTree`, `RStarTree`, `BspTree`, `BvhTree`, `IntervalTree`, `FractionalCascadingRangeTree2D` | $O(\log N)$ avg query / $O(\log N + k)$ | $O(N)$ / $O(N \log N)$ |
| **`$std::tree::immutable`** | Crypto, Functional, Ropes & DSU | `MerkleTree`, `SparseMerkleTree`, `VerkleTree`, `MerklePatriciaTrie`, `RopeTree`, `FingerTree`, `RoseTree`, `DisjointSetForest`, `RollbackDisjointSet` | $O(\log N)$ proof/concat; $O(\alpha(N))$ DSU | Persistent version sharing |
| **`$std::tree::ordered`** | Navigable Map Trait & Extra Containers (Section 10) | `OrderedMap`, `SegmentTree[T, F]`, `IntervalTree`, `AdaptiveRadixTree`, `SkipList`, `ConcurrentSkipList`, `SortedList`, `AhoCorasick`, `SpatialIndex` | $O(\log N)$; $O(\text{text}+\text{matches})$ Aho-Corasick | $O(N)$ |
| **`$std::tree::algo`** | Structural & Offline Algorithms | `morris_inorder_o1`, `tree_diameter`, `binary_lifting_lca`, `euler_rmq_lca`, `tarjan_offline_lca`, `ahu_tree_isomorphism`, `prufer_encode/decode`, `kirchhoff_spanning_tree_count` | $O(N)$ to $O(N \log N)$ | $O(1)$ Morris; $O(N \log N)$ LCA |

---

# 2. SELF-BALANCING & ORDER-STATISTIC TREES (`$std::tree::bst`)

```vetra
$enum: TreeBalanceStrategy : u8 { AvlHeight = 0, RedBlackColor = 1, SplayMoveToRoot = 2, RandomizedHeapPriority = 3, ScapegoatAlpha = 4, AaLevel = 5, WeightBalancedBB = 6 }

$cls: "BinarySearchTree"[K: Comparable, V] {
    $static $method: "new"() -> BinarySearchTree[K, V];
    $mtd:"insert"(&mut self, K key, V val) -> Option[V];
    $mtd:"get"($self_ref, &K key) -> Option[&V];
    $mtd:"remove"(&mut self, &K key) -> Option[V];
    $mtd:"lower_bound"($self_ref, &K key) -> Option[(&K, &V)];
    $mtd:"upper_bound"($self_ref, &K key) -> Option[(&K, &V)];
}

$cls: "AVLTree"[K: Comparable, V] {
    $field: u64 $_len_$;
    $static $method: "new"() -> AVLTree[K, V];
    $mtd:"insert"(&mut self, K key, V val) -> Option[V];
    $mtd:"remove"(&mut self, &K key) -> Option[V];
    $mtd:"get"($self_ref, &K key) -> Option[&V];
    $mtd:"height"($self_ref) -> u32;
    $mtd:"verify_avl_invariant"($self_ref) -> Result[void, TreeBalanceViolation];
}

$cls: "RedBlackTree"[K: Comparable, V] {
    $field: u64 $_len_$;
    $static $method: "new"() -> RedBlackTree[K, V];
    $mtd:"insert"(&mut self, K key, V val) -> Option[V];
    $mtd:"remove"(&mut self, &K key) -> Option[V];
    $mtd:"split_at"(&mut self, &K pivot) -> (RedBlackTree[K, V], RedBlackTree[K, V]);
    $mtd:"join_disjoint"(&mut self, RedBlackTree[K, V] right) -> RedBlackTree[K, V];
}

$cls: "SplayTree"[K: Comparable, V] {
    $static $method: "new"() -> SplayTree[K, V];
    $mtd:"find_and_splay"(&mut self, &K key) -> Option[&mut V];    # Working-set theorem / O(log N) amortized
    $mtd:"insert"(&mut self, K key, V val) -> void;
    $mtd:"split"(&mut self, &K key) -> (SplayTree[K, V], SplayTree[K, V]);
    $mtd:"join"(&mut self, SplayTree[K, V] right) -> SplayTree[K, V];
}

$cls: "Treap"[K: Comparable, V] {
    $static $method: "new"(u64 seed <- 0x9E37_79B9_7F4A_7C15u64) -> Treap[K, V];
    $mtd:"insert"(&mut self, K key, V val) -> void;
    $mtd:"erase"(&mut self, &K key) -> bool;
    $static $method: "split_by_key"(Treap[K, V] root, &K key) -> (Treap[K, V], Treap[K, V]);
    $static $method: "merge"(Treap[K, V] left, Treap[K, V] right) -> Treap[K, V];
}

# Sequence Rope / Array with O(log N) range reverse, split, insert-at-index
$cls: "ImplicitTreap"[T] {
    $static $method: "from_slice"(&$list[T] items) -> ImplicitTreap[T];
    $mtd:"insert_at"(&mut self, u64 idx, T val) -> void;
    $mtd:"reverse_range"(&mut self, u64 l, u64 r) -> void;             # Lazy reversal flag
    $mtd:"split_at"(self, u64 idx) -> (ImplicitTreap[T], ImplicitTreap[T]);
    $mtd:"merge_with"(self, ImplicitTreap[T] right) -> ImplicitTreap[T];
}

$cls: "ScapegoatTree"[K: Comparable, V] {
    $static $method: "with_alpha"(f64 alpha <- 0.70) -> ScapegoatTree[K, V];
    $mtd:"insert"(&mut self, K key, V val) -> void;                    # Worst-case partial rebuild O(log N) amortized
}

$cls: "AATree"[K: Comparable, V] {
    $static $method: "new"() -> AATree[K, V];
    $mtd:"insert"(&mut self, K key, V val) -> void;
    $mtd:"remove"(&mut self, &K key) -> Option[V];
}

$cls: "WeightBalancedTree"[K: Comparable, V] {
    $static $method: "with_ratio"(f64 alpha <- 0.29) -> WeightBalancedTree[K, V];
    $mtd:"insert"(&mut self, K key, V val) -> void;
}

$cls: "OrderStatisticTree"[K: Comparable, V] {
    $static $method: "new"() -> OrderStatisticTree[K, V];
    $mtd:"insert"(&mut self, K key, V val) -> void;
    $mtd:"select_kth"($self_ref, u64 k_zero_based) -> Option[(&K, &V)]; # O(log N)
    $mtd:"rank_of"($self_ref, &K key) -> u64;                           # Count of keys strictly < key
    $mtd:"count_range"($self_ref, &K low, &K high) -> u64;
}
```

---

# 3. CACHE-CONSCIOUS B-TREES, VAN EMDE BOAS & WAVELET TREES (`$std::tree::btree`)

```vetra
$cls: "BTree"[K: Comparable, V] {
    $field: u32 $_min_degree_t_$;
    $static $method: "with_degree"(u32 min_degree_t <- 32u) -> BTree[K, V];
    $mtd:"insert"(&mut self, K key, V val) -> Option[V];
    $mtd:"get"($self_ref, &K key) -> Option[&V];
    $mtd:"delete"(&mut self, &K key) -> Option[V];
}

$cls: "BPlusTree"[K: Comparable, V] {
    $field: u32 $_order_m_$;
    $static $method: "with_order"(u32 order_m <- 128u) -> BPlusTree[K, V];
    $mtd:"insert"(&mut self, K key, V val) -> Option[V];
    $mtd:"range_scan"($self_ref, &K low, &K high) -> $list<(&K, &V)>;  # Walks linked leaf pages directly
    $mtd:"bridge_db_engine_page_index"($self_ref) -> SimdBPlusPageIndex;
}

$cls: "BStarTree"[K: Comparable, V] {
    $static $method: "new"(u32 order <- 64u) -> BStarTree[K, V];        # >= 2/3 full page invariant + 2-to-3 split
    $mtd:"insert"(&mut self, K key, V val) -> void;
}

# Integer Universe Trees: O(log log U) Operations
$cls: "VanEmdeBoasTree" {
    $field: u64 $_universe_u_$;
    $static $method: "with_universe"(u64 u_pow2) -> VanEmdeBoasTree;
    $mtd:"insert"(&mut self, u64 x) -> void;
    $mtd:"delete"(&mut self, u64 x) -> void;
    $mtd:"successor"($self_ref, u64 x) -> Option[u64];                  # O(log log U)
    $mtd:"predecessor"($self_ref, u64 x) -> Option[u64];                # O(log log U)
    $mtd:"min_elem"($self_ref) -> Option[u64];
    $mtd:"max_elem"($self_ref) -> Option[u64];
}

$cls: "XFastTrie" {
    $static $method: "new"(u8 word_bits <- 64u8) -> XFastTrie;          # O(w) space per elem; O(log w) query
    $mtd:"insert"(&mut self, u64 x) -> void;
    $mtd:"successor"($self_ref, u64 x) -> Option[u64];
}

$cls: "YFastTrie" {
    $static $method: "new"(u8 word_bits <- 64u8) -> YFastTrie;          # O(n) space; O(log log U) query
    $mtd:"insert"(&mut self, u64 x) -> void;
    $mtd:"delete"(&mut self, u64 x) -> bool;
    $mtd:"successor"($self_ref, u64 x) -> Option[u64];
}

# Succinct Bit-Parallel Sequence Indexes (O(log sigma))
$cls: "WaveletTree"[T: Integral] {
    $static $method: "build"(&$list[T] sequence) -> WaveletTree[T];
    $mtd:"access"($self_ref, u64 idx) -> T;
    $mtd:"rank"($self_ref, T symbol, u64 upto_idx) -> u64;
    $mtd:"select"($self_ref, T symbol, u64 kth_occurrence) -> Option[u64];
    $mtd:"range_quantile"($self_ref, u64 l, u64 r, u64 k_zero_based) -> T; # K-th smallest in [l, r) in O(log sigma)
    $mtd:"range_freq"($self_ref, u64 l, u64 r, T min_v, T max_v) -> u64;
}

$cls: "WaveletMatrix"[T: Integral] {
    $static $method: "build"(&$list[T] sequence) -> WaveletMatrix[T];
    $mtd:"range_quantile"($self_ref, u64 l, u64 r, u64 k) -> T;
    $mtd:"range_freq"($self_ref, u64 l, u64 r, T lo, T hi) -> u64;
}
```

---

# 4. STRING PREFIX, RADIX & SUFFIX TREES (`$std::tree::trie`)

```vetra
$cls: "PrefixTrie"[V] {
    $static $method: "new"() -> PrefixTrie[V];
    $mtd:"insert"(&mut self, str key, V val) -> Option[V];
    $mtd:"get"($self_ref, str key) -> Option[&V];
    $mtd:"starts_with_keys"($self_ref, str prefix) -> $list<str>;
    $mtd:"longest_common_prefix"($self_ref, str query) -> str;
}

$cls: "CompressedRadixTree"[V] {                                       # Patricia Trie (compact edge labels)
    $static $method: "new"() -> CompressedRadixTree[V];
    $mtd:"insert"(&mut self, &$buf[u8] key, V val) -> Option[V];
    $mtd:"longest_prefix_match"($self_ref, &$buf[u8] key) -> Option[(u64 matched_len, &V)];
    $mtd:"to_db_engine_art"($self_ref) -> AdaptiveRadixTree;            # Bridge to DbEngine ART
}

$cls: "TernarySearchTree"[V] {
    $static $method: "new"() -> TernarySearchTree[V];
    $mtd:"insert"(&mut self, str key, V val) -> void;
    $mtd:"near_search"($self_ref, str query, u32 max_hamming) -> $list<(str, &V)>;
}

$cls: "BurstTrie"[V] {
    $static $method: "with_threshold"(u32 bucket_limit <- 64u) -> BurstTrie[V];
    $mtd:"insert"(&mut self, str key, V val) -> void;
    $mtd:"sorted_items"($self_ref) -> $list<(str, &V)>;
}

# Ukkonen's Linear-Time O(N) Suffix Tree & SA-IS Suffix Array + LCP
$cls: "SuffixTree" {
    $field: u64 $_text_len_$;
    $static $method: "build_ukkonen"(str text) -> SuffixTree;           # O(N) time & O(N) space
    $mtd:"contains_substring"($self_ref, str pattern) -> bool;          # O(|pattern|)
    $mtd:"count_occurrences"($self_ref, str pattern) -> u64;
    $mtd:"longest_repeated_substring"($self_ref) -> str;
    $static $method: "longest_common_substring"(str a, str b) -> str;   # Generalized Suffix Tree O(|a|+|b|)
}

$cls: "SuffixArrayLcpTree" {
    $field: $arr[u32] sa;
    $field: $arr[u32] lcp;
    $static $method: "build_sa_is"(str text) -> SuffixArrayLcpTree;     # Linear O(N) SA-IS + Kasai LCP + RMQ
    $mtd:"lcp_of_suffixes"($self_ref, u32 i, u32 j) -> u32;             # O(1) RMQ over LCP array
    $mtd:"count_distinct_substrings"($self_ref) -> u64;                 # O(N)
}
```

---

# 5. PRIORITY & MERGEABLE HEAP TREES (`$std::tree::heap`)

```vetra
$cls: "DAryHeap"[T: Comparable, D: u32 <- 4u] {
    $static $method: "new_min"() -> DAryHeap[T, D];
    $mtd:"push"(&mut self, T val) -> void;
    $mtd:"pop"(&mut self) -> Result[T, HeapUnderflowError];
    $mtd:"peek"($self_ref) -> Option[&T];
}

$cls: "BinomialHeap"[T: Comparable] {
    $static $method: "new"() -> BinomialHeap[T];
    $mtd:"insert"(&mut self, T val) -> void;
    $mtd:"meld"(&mut self, BinomialHeap[T] other) -> void;              # O(log N) worst-case merge
    $mtd:"extract_min"(&mut self) -> Result[T, HeapUnderflowError];
}

$cls: "FibonacciHeap"[T: Comparable] {
    $static $method: "new"() -> FibonacciHeap[T];
    $mtd:"insert"(&mut self, T val) -> u64;                             # Returns opaque handle; O(1) amortized
    $mtd:"decrease_key"(&mut self, u64 handle, T new_val) -> Result[void, TreeContainerError]; # O(1) amortized; ERR_TREE_STALE_HANDLE / ERR_TREE_KEY_INCREASE
    $mtd:"meld"(&mut self, FibonacciHeap[T] other) -> void;             # O(1)
    $mtd:"extract_min"(&mut self) -> Result[T, HeapUnderflowError];     # O(log N) amortized
}

$cls: "PairingHeap"[T: Comparable] {
    $static $method: "new"() -> PairingHeap[T];
    $mtd:"insert"(&mut self, T val) -> u64;
    $mtd:"decrease_key"(&mut self, u64 handle, T new_val) -> Result[void, TreeContainerError];
    $mtd:"meld"(&mut self, PairingHeap[T] other) -> void;
    $mtd:"extract_min"(&mut self) -> Result[T, HeapUnderflowError];
}

$cls: "LeftistHeap"[T: Comparable] {
    $mtd:"meld"(self, LeftistHeap[T] other) -> LeftistHeap[T];
    $mtd:"pop_min"(&mut self) -> Result[T, HeapUnderflowError];
}

$cls: "SkewHeap"[T: Comparable] {
    $mtd:"meld"(self, SkewHeap[T] other) -> SkewHeap[T];
    $mtd:"pop_min"(&mut self) -> Result[T, HeapUnderflowError];
}

$cls: "MinMaxHeap"[T: Comparable] {
    $mtd:"push"(&mut self, T val) -> void;
    $mtd:"pop_min"(&mut self) -> Result[T, HeapUnderflowError];
    $mtd:"pop_max"(&mut self) -> Result[T, HeapUnderflowError];
}

$cls: "RadixHeap"[K: UnsignedIntegral, V] {                             # Monotone integer priority queue O(1) amortized
    $mtd:"push"(&mut self, K key, V val) -> void;                       # Requires key >= last_popped_key (aborts with ERR_TREE_NOT_MONOTONE otherwise)
    $mtd:"try_push"(&mut self, K key, V val) -> Result[void, TreeContainerError];   # non-aborting form
    $mtd:"pop_min"(&mut self) -> Result[(K, V), HeapUnderflowError];
}
```

---

# 6. RANGE QUERY, PERSISTENT, DYNAMIC LINK-CUT & HLD TREES (`$std::tree::range`)

```vetra
$cls: "SegmentTreeBeats"[T: Numeric] {
    $static $method: "from_slice"(&$list[T] values) -> SegmentTreeBeats[T];
    $mtd:"range_chmin"(&mut self, u64 l, u64 r, T cap_val) -> void;     # a[i] = min(a[i], cap_val)
    $mtd:"range_chmax"(&mut self, u64 l, u64 r, T floor_val) -> void;   # a[i] = max(a[i], floor_val)
    $mtd:"range_add"(&mut self, u64 l, u64 r, T delta) -> void;
    $mtd:"range_sum"($self_ref, u64 l, u64 r) -> T;
}

$cls: "DynamicSparseSegmentTree"[T: Numeric] {
    $static $method: "with_bounds"(i64 min_coord, i64 max_coord) -> DynamicSparseSegmentTree[T];
    $mtd:"point_add"(&mut self, i64 idx, T delta) -> void;              # Allocates nodes lazily along O(log Range) path
    $mtd:"range_sum"($self_ref, i64 l, i64 r) -> T;
}

$cls: "PersistentSegmentTree"[T: Numeric] {
    $field: u32 $_version_count_$;
    $static $method: "from_slice"(&$list[T] values) -> PersistentSegmentTree[T];
    $mtd:"update_version"(&mut self, u32 base_version, u64 idx, T new_val) -> u32; # Returns new version_id; O(log N) space
    $mtd:"query_version"($self_ref, u32 version_id, u64 l, u64 r) -> T;
    $static $method: "kth_smallest_in_subarray"(&$list[T] arr, u64 l, u64 r, u64 k) -> T; # Online O(log N) query!
}

$cls: "FenwickTree1D"[T: Numeric] {
    $static $method: "new"(u64 n) -> FenwickTree1D[T];
    $mtd:"add"(&mut self, u64 idx, T delta) -> void;
    $mtd:"prefix_sum"($self_ref, u64 idx) -> T;
    $mtd:"lower_bound_prefix"($self_ref, T target_sum) -> u64;          # Binary lifting on BIT in O(log N)
}

$cls: "FenwickTree2D"[T: Numeric] {
    $static $method: "new"(u64 rows, u64 cols) -> FenwickTree2D[T];
    $mtd:"add"(&mut self, u64 r, u64 c, T delta) -> void;
    $mtd:"rect_sum"($self_ref, u64 r1, u64 c1, u64 r2, u64 c2) -> T;
}

# Sleator-Tarjan Dynamic Link-Cut Tree: O(log N) Amortized Dynamic Forests
$cls: "LinkCutTree"[T: Numeric] {
    $static $method: "with_nodes"(u64 n) -> LinkCutTree[T];
    $mtd:"make_root"(&mut self, u32 u) -> void;
    $mtd:"link"(&mut self, u32 u, u32 v) -> Result[void, CycleDetectedError]; # Connects u to v
    $mtd:"cut"(&mut self, u32 u, u32 v) -> Result[void, EdgeNotFound];
    $mtd:"connected"(&mut self, u32 u, u32 v) -> bool;
    $mtd:"lca_rooted"(&mut self, u32 root, u32 u, u32 v) -> Option[u32];
    $mtd:"path_aggregate"(&mut self, u32 u, u32 v) -> T;
    $mtd:"set_node_value"(&mut self, u32 u, T val) -> void;
}

$cls: "EulerTourTree" {
    $static $method: "with_nodes"(u64 n) -> EulerTourTree;
    $mtd:"link"(&mut self, u32 u, u32 v) -> Result[void, CycleDetectedError];
    $mtd:"cut"(&mut self, u32 u, u32 v) -> Result[void, EdgeNotFound];
    $mtd:"subtree_sum"(&mut self, u32 root, u32 u) -> i64;
}

$cls: "HeavyLightDecomposition"[T: Numeric] {
    $static $method: "build"(&Graph[u32, f64] tree, u32 root) -> HeavyLightDecomposition[T];
    $mtd:"lca"($self_ref, u32 u, u32 v) -> u32;
    $mtd:"path_update"(&mut self, u32 u, u32 v, T delta) -> void;
    $mtd:"path_query"($self_ref, u32 u, u32 v) -> T;
    $mtd:"subtree_query"($self_ref, u32 u) -> T;
}

$cls: "CentroidDecomposition" {
    $static $method: "build"(&Graph[u32, f64] tree) -> CentroidDecomposition;
    $mtd:"centroid_parent"($self_ref, u32 u) -> Option[u32];            # Depth guaranteed <= ceil(log2 N)
    $mtd:"centroid_tree_root"($self_ref) -> u32;
}

$cls: "SparseTableRmq"[T: Comparable] {
    $static $method: "build"(&$list[T] arr) -> SparseTableRmq[T];       # O(N log N) build
    $mtd:"query_min"($self_ref, u64 l, u64 r) -> T;                     # O(1) idempotent query
}

$cls: "CartesianTree"[T: Comparable] {
    $static $method: "build"(&$list[T] arr) -> CartesianTree[T];        # Linear O(N) stack build (min-heap + inorder = arr)
    $mtd:"root_index"($self_ref) -> Option[u64];
}
```

---

# 7. SPATIAL, METRIC, BOUNDING-VOLUME & RANGE TREES (`$std::tree::spatial`)

Extends `$std::algo::tree`'s core `KDTree`, `RTree`, and `IntervalTree` with full metric, octree, ray-tracing BVH, and 2D fractional-cascading range trees:

```vetra
$cls: "BallTree" {
    $static $method: "build"(&Mat[f64] points, u32 leaf_size <- 40u) -> BallTree;
    $mtd:"query_knn"($self_ref, &$arr[f64] q, u32 k) -> ($arr[u64], $arr[f64]);
    $mtd:"query_radius"($self_ref, &$arr[f64] q, f64 r) -> $list[u64];
}

$cls: "VPTree"[T] {                                                     # Vantage-Point Tree for arbitrary metric spaces
    $static $method: "build"($list[(T, f64)] items, fn(&T, &T) -> f64 dist_fn) -> VPTree[T];
    $mtd:"knn"($self_ref, &T query, u32 k) -> $list<(u64 idx, f64 dist)>;
}

$cls: "CoverTree"[T] {                                                  # Beygelzimer et al. O(c^12 log N) doubling-dim metric tree
    $static $method: "new"(fn(&T, &T) -> f64 dist_fn) -> CoverTree[T];
    $mtd:"insert"(&mut self, T item) -> void;
    $mtd:"nearest"($self_ref, &T query) -> Option[(&T, f64)];
}

$cls: "QuadTree"[T] {
    $static $method: "with_bounds"(BoundingBox2D world_box, u32 max_depth <- 12u) -> QuadTree[T];
    $mtd:"insert"(&mut self, f64 x, f64 y, T payload) -> void;
    $mtd:"query_rect"($self_ref, BoundingBox2D region) -> $list<T>;
}

$cls: "Octree"[T] {
    $static $method: "with_bounds"(f64 min_x, f64 min_y, f64 min_z, f64 max_x, f64 max_y, f64 max_z) -> Octree[T];
    $mtd:"insert"(&mut self, f64 x, f64 y, f64 z, T payload) -> void;
    $mtd:"query_aabb"($self_ref, f64 x0, f64 y0, f64 z0, f64 x1, f64 y1, f64 z1) -> $list<T>;
}

$cls: "RStarTree"[T] {                                                  # R*-Tree w/ forced reinsertion
    $static $method: "new"(u32 max_entries <- 16u) -> RStarTree[T];
    $mtd:"insert"(&mut self, BoundingBox2D bbox, T payload) -> void;
    $mtd:"query_overlapping"($self_ref, BoundingBox2D region) -> $list<T>;
    $mtd:"nearest_k"($self_ref, f64 x, f64 y, u32 k) -> $list<T>;
}

$cls: "BspTree" {                                                       # Binary Space Partitioning planes (3D CSG / visibility)
    $static $method: "build_from_planes"(&$list[(f64, f64, f64, f64)] planes) -> BspTree;
    $mtd:"classify_point"($self_ref, f64 x, f64 y, f64 z) -> i8;
}

$cls: "BvhTree" {                                                       # SAH Bounding Volume Hierarchy (Ray-Tracing & Collision)
    $static $method: "build_sah"(&$list[BoundingBox2D] leaf_boxes) -> BvhTree;
    $mtd:"ray_intersect_first"($self_ref, f64 ox, f64 oy, f64 dx, f64 dy) -> Option[u32];
}

$cls: "FractionalCascadingRangeTree2D" {                                # O(log N + k) orthogonal 2D window reporting
    $static $method: "build"(&$list[(f64, f64)] pts) -> FractionalCascadingRangeTree2D;
    $mtd:"report_window"($self_ref, f64 x1, f64 x2, f64 y1, f64 y2) -> $list<(f64, f64)>;
}
```

---

# 8. CRYPTOGRAPHIC, IMMUTABLE, ROPE, GENERAL & DISJOINT-SET TREES (`$std::tree::immutable`)

Integrates cryptographic hashers from [`$std::crypto::hash`](../crypto/std-crypto-hash-kdf-library.md):

```vetra
$struct: MerkleInclusionProof {
    $arr[u8] root_hash;
    $list[(bool, $arr[u8])] sibling_path;  # bool = is_right_sibling
    u64 leaf_index;
}

$cls: "MerkleTree" {
    $static $method: "build_sha256"(&$list[$buf[u8]] leaves) -> MerkleTree;
    $static $method: "build_blake3"(&$list[$buf[u8]] leaves) -> MerkleTree;
    $mtd:"root"($self_ref) -> $arr[u8];
    $mtd:"generate_proof"($self_ref, u64 leaf_idx) -> MerkleInclusionProof;
    $static $method: "verify_proof"(&$buf[u8] leaf_data, &MerkleInclusionProof proof) -> Result[void, MerkleProofVerificationError];
}

$cls: "SparseMerkleTree" {                                              # 256-bit key space w/ inclusion AND non-membership proofs
    $static $method: "new"() -> SparseMerkleTree;
    $mtd:"update"(&mut self, &$arr[u8] key_32b, &$buf[u8] value) -> $arr[u8];
    $mtd:"verify_exclusion"($self_ref, &$arr[u8] key_32b, &MerkleInclusionProof proof) -> Result[void, MerkleProofVerificationError];
}

$cls: "VerkleTree" {                                                    # Vector commitment KZG/IPA wide-branching tree
    $static $method: "with_width"(u32 branch_width <- 256u) -> VerkleTree;
    $mtd:"insert"(&mut self, &$buf[u8] key, &$buf[u8] val) -> void;
    $mtd:"commitment_root"($self_ref) -> $arr[u8];
}

$cls: "MerklePatriciaTrie" {                                            # Hex-nibbles Branch/Extension/Leaf state trie
    $static $method: "new"() -> MerklePatriciaTrie;
    $mtd:"put"(&mut self, &$buf[u8] key, &$buf[u8] val) -> void;
    $mtd:"get"($self_ref, &$buf[u8] key) -> Option[$buf[u8]];
    $mtd:"state_root"($self_ref) -> $arr[u8];
}

$cls: "RopeTree" {                                                      # O(log N) immutable text/byte editing rope
    $static $method: "from_str"(str text) -> RopeTree;
    $mtd:"concat"(self, RopeTree other) -> RopeTree;
    $mtd:"split_at"(self, u64 char_idx) -> (RopeTree, RopeTree);
    $mtd:"slice_str"($self_ref, u64 l, u64 r) -> str;
    $mtd:"char_len"($self_ref) -> u64;
}

$cls: "FingerTree"[T] {                                                 # Hinze-Paterson 2-3 persistent deque / indexed sequence
    $static $method: "empty"() -> FingerTree[T];
    $mtd:"push_front"(self, T val) -> FingerTree[T];                    # O(1) amortized persistent
    $mtd:"push_back"(self, T val) -> FingerTree[T];                     # O(1) amortized persistent
    $mtd:"concat"(self, FingerTree[T] right) -> FingerTree[T];          # O(log min(|A|, |B|))
}

$cls: "RoseTree"[T] {                                                   # Arbitrary branching AST / DOM / Phylo N-ary tree
    $field: T value;
    $field: Option[f64] branch_length;
    $field: $list[RoseTree[T]] children;
    $static $method: "leaf"(T val, Option[f64] len <- None) -> RoseTree[T];
    $mtd:"add_child"(&mut self, RoseTree[T] child) -> void;
    $mtd:"node_count"($self_ref) -> u64;
    $mtd:"depth"($self_ref) -> u32;
}

# Disjoint-Set Forest (Union-Find) & Rollback DSU for Offline Dynamic Connectivity
$cls: "DisjointSetForest" {
    $static $method: "with_size"(u64 n) -> DisjointSetForest;
    $mtd:"find"(&mut self, u64 x) -> Result[u64, DisjointSetOutOfBounds];   # Path compression O(alpha(N))
    $mtd:"union_sets"(&mut self, u64 a, u64 b) -> Result[bool, DisjointSetOutOfBounds]; # Union by rank/size
    $mtd:"same_set"(&mut self, u64 a, u64 b) -> Result[bool, DisjointSetOutOfBounds];
    $mtd:"component_size"(&mut self, u64 x) -> Result[u64, DisjointSetOutOfBounds];
    $mtd:"num_components"($self_ref) -> u64;
}

$cls: "RollbackDisjointSet" {                                           # Path-halving-free Union-by-Rank for Segment-Tree Time Travel
    $static $method: "with_size"(u64 n) -> RollbackDisjointSet;
    $mtd:"snapshot"($self_ref) -> u64;
    $mtd:"union_sets"(&mut self, u64 a, u64 b) -> bool;
    $mtd:"rollback_to"(&mut self, u64 snap_id) -> void;
}
```

---

# 9. CLASSICAL & STRUCTURAL TREE ALGORITHMS (`$std::tree::algo`)

```vetra
$struct: TreeLcaTable {
    u32 root;
    u32 max_log2;
    $arr[u32] depth;
    $arr[u32] up_flat;        # Flattened [node * max_log2 + k] in $tier2_dram
}

$fn: "preorder_traversal"[T](&RoseTree[T] root) -> $list<&T>;
$fn: "inorder_traversal"[K: Comparable, V](&BinarySearchTree[K, V] bst) -> $list<(&K, &V)>;
$fn: "postorder_traversal"[T](&RoseTree[T] root) -> $list<&T>;
$fn: "levelorder_bfs"[T](&RoseTree[T] root) -> $list[$list<&T>];
$fn: "morris_inorder_o1_space"[K: Comparable, V](&mut BinarySearchTree[K, V] bst) -> $list[K]; # True O(1) extra space!
$fn: "euler_tour_flatten"[T](&RoseTree[T] root) -> ($list[u32] tin, $list[u32] tout, $list[u32] flat_order);
$fn: "tree_diameter"(&Graph[u32, f64] tree) -> (f64 diameter_len, u32 end_u, u32 end_v);
$fn: "tree_centers"(&Graph[u32, f64] tree) -> $list[u32];                 # 1 or 2 topological centers
$fn: "binary_lifting_lca_build"(&Graph[u32, f64] tree, u32 root) -> TreeLcaTable;
$fn: "binary_lifting_lca_query"(&TreeLcaTable tbl, u32 u, u32 v) -> u32;  # O(log N)
$fn: "euler_rmq_lca_query"(&Graph[u32, f64] tree, u32 root, &$list[(u32, u32)] queries) -> $list[u32]; # O(1) per query!
$fn: "tarjan_offline_lca"(&Graph[u32, f64] tree, u32 root, &$list[(u32, u32)] queries) -> $list[u32];  # O(N + Q * alpha(N))
$fn: "ahu_tree_isomorphism"[T](&RoseTree[T] a, &RoseTree[T] b) -> bool;  # O(N log N) AHU canonical tuple encoding
$fn: "canonical_tree_hash"(&RoseTree[u32] root) -> u64;
$fn: "prufer_encode"(&Graph[u32, f64] labeled_tree) -> Result[$list[u32], GraphError]; # O(N) / O(N log N)
$fn: "prufer_decode"(&$list[u32] prufer_seq) -> Result[Graph[u32, f64], GraphError];
$fn: "kirchhoff_spanning_tree_count"(&Graph[u32, f64] g) -> u128;      # Cofactor of graph Laplacian Matrix
```

---

# 10. NAVIGABLE ORDERED-MAP INTERFACE & ADDITIONAL CONTAINERS

## 10.1 `OrderedMap[K, V]` interface implemented by every `$std::tree::bst` and `$std::tree::btree` container

Sections 2-3 declare per-container operations; the navigation, view and bulk surface of `std::map`, `__gnu_pbds::tree`, `java.util.NavigableMap`, `sortedcontainers.SortedDict` and `BTreeMap` is one shared trait so code is container-agnostic:

```vetra
$trait: OrderedMap[K: Comparable, V] {
    # lookup & mutation (COMPUTE, O(log N) unless noted)
    $fn:"len"(&self) -> u64;                                                   # O(1)
    $fn:"is_empty"(&self) -> bool;
    $fn:"contains_key"(&self, &K key) -> bool;
    $fn:"get"(&self, &K key) -> Option[&V];
    $fn:"get_mut"(&mut self, &K key) -> Option[&mut V];
    $fn:"insert"(&mut self, K key, V val) -> Option[V];                         # replaces value, returns old (Rust/Java put)
    $fn:"insert_if_absent"(&mut self, K key, V val) -> bool;                    # std::map::insert / try_emplace
    $fn:"remove"(&mut self, &K key) -> Option[V];
    $fn:"remove_entry"(&mut self, &K key) -> Option[(K, V)];
    $fn:"entry_or_insert_with"(&mut self, K key, Fn[V()] make) -> &mut V;      # Rust entry().or_insert_with
    $fn:"update"(&mut self, &K key, Fn[Option[V](Option[&V])] f) -> void;        # Java compute(): f(None) inserts, returning None removes
    $fn:"clear"(&mut self) -> void;                                             # O(N) node release, tier slab returned in one free

    # navigation (java.util.NavigableMap / C++ lower_bound family / Rust BTreeMap range endpoints)
    $fn:"first"(&self) -> Option[(&K, &V)];
    $fn:"last"(&self) -> Option[(&K, &V)];
    $fn:"pop_first"(&mut self) -> Option[(K, V)];
    $fn:"pop_last"(&mut self) -> Option[(K, V)];
    $fn:"floor"(&self, &K key) -> Option[(&K, &V)];                              # greatest key <= key       (Java floorEntry)
    $fn:"ceiling"(&self, &K key) -> Option[(&K, &V)];                            # least key >= key          (== lower_bound)
    $fn:"lower"(&self, &K key) -> Option[(&K, &V)];                              # greatest key <  key       (Java lowerEntry)
    $fn:"higher"(&self, &K key) -> Option[(&K, &V)];                             # least key >  key          (== upper_bound)
    $fn:"equal_range"(&self, &K key) -> (Option[(&K, &V)], Option[(&K, &V)]);    # (ceiling, higher); multimap flavours return all

    # ranges, iteration, order statistics
    $fn:"range"(&self, Bound[K] low, Bound[K] high) -> $iter[(&K, &V)];          # ascending; no allocation, borrows the tree
    $fn:"range_rev"(&self, Bound[K] low, Bound[K] high) -> $iter[(&K, &V)];
    $fn:"iter"(&self) -> $iter[(&K, &V)];
    $fn:"keys"(&self) -> $iter[&K];
    $fn:"values"(&self) -> $iter[&V];
    $fn:"nth"(&self, u64 rank) -> Option[(&K, &V)];                             # O(log N) when the container maintains subtree sizes (OrderStatisticTree, BTree with counts); else O(N)
    $fn:"rank"(&self, &K key) -> u64;                                           # #keys strictly < key (pbds order_of_key)

    # bulk
    $fn:"split_off"(&mut self, &K key) -> Self;                                  # keys >= key move to the result (Rust BTreeMap::split_off) O(log N) for Treap/RB/AVL/Splay, O(N) otherwise
    $fn:"append"(&mut self, Self other) -> void;                                 # other's keys overwrite on conflict; O(N + M) or O(log N) when ranges are disjoint
    $fn:"retain"(&mut self, Fn[bool(&K, &mut V)] keep) -> u64;                   # returns number removed
    $fn:"extract_if"(&mut self, Fn[bool(&K, &mut V)] pred) -> $iter[(K, V)];     # lazily removes matching entries
    $fn:"from_sorted_iter"($iter[(K, V)] items) -> Result[Self, TreeContainerError];   # O(N) bulk build; ERR_TREE_NOT_SORTED when keys not strictly increasing
    $fn:"verify_invariants"(&self) -> Result[void, TreeBalanceViolation];        # AVL height, RB colour/black-height, B-tree fill, size fields
}

$enum: Bound[K] { Included(K), Excluded(K), Unbounded }
```

Iterator invalidation rule: iterators and `range` views borrow the container (`&self`), so any `&mut self` method statically conflicts with a live iterator; there is no iterator-invalidation hazard (C++ `std::map` erase-during-iterate is expressed with `extract_if` / `retain`). `Comparable` keys must implement a strict weak order; a `NaN` float key is `ERR_TREE_KEY_NOT_ORDERED` rather than UB.

### Migration of ordered-container calls

| C++ `std::map` / pbds | Java `NavigableMap` | Python `SortedDict` / `SortedList` | Rust `BTreeMap` | Vetra |
| :--- | :--- | :--- | :--- | :--- |
| `lower_bound(k)` | `ceilingEntry(k)` | `bisect_left` + index | `range(k..).next()` | `ceiling(&k)` |
| `upper_bound(k)` | `higherEntry(k)` | `bisect_right` | `range((Excluded(k), Unbounded)).next()` | `higher(&k)` |
| `prev(lower_bound(k))` | `lowerEntry(k)` / `floorEntry(k)` | `bisect_left - 1` | `range(..k).next_back()` | `lower(&k)` / `floor(&k)` |
| `order_of_key(k)` / `find_by_order(i)` | n/a | `bisect_left` / `[i]` | n/a | `rank(&k)` / `nth(i)` |
| `m.erase(it)` in loop | `entrySet().removeIf` | `del d[k]` | `retain` / `extract_if` | `retain` / `extract_if` |
| `m.merge(o)` / `extract` | `putAll` | `update` | `append` | `append` |
| `m.extract(k)` + reinsert | n/a | n/a | `remove_entry` | `remove_entry` + `insert` |
| `std::set` | `TreeSet` | `SortedSet` | `BTreeSet` | `OrderedSet[K]` = `OrderedMap[K, ()]` |
| `std::multimap` | `TreeMap<K, List<V>>` | `SortedKeyList` | `BTreeMap<K, Vec<V>>` | `OrderedMap[K, $list[V]]` (explicit) |

## 10.2 Additional containers listed in Section 1 but not yet specified

```vetra
# Segment tree with lazy propagation and a monoid (the generic container behind SegmentTreeBeats / Dynamic / Persistent variants)
$trait: Monoid[T] { $fn:"identity"() -> T; $fn:"combine"(&T a, &T b) -> T; }                 # associative; combine need not be commutative
$trait: LazyAction[T, F] { $fn:"apply"(&F f, &T v, u64 len) -> T; $fn:"compose"(&F outer, &F inner) -> F; $fn:"id"() -> F; }

$cls: "SegmentTree"[T, F] {
    $static $method: "build"(&$list[T] values, Monoid[T] m, LazyAction[T, F] act) -> SegmentTree[T, F];           # O(N) iterative bottom-up
    $mtd:"point_set"(&mut self, u64 idx, T val) -> Result[void, TreeContainerError];
    $mtd:"range_apply"(&mut self, u64 l, u64 r, F f) -> Result[void, TreeContainerError];                        # [l, r) lazy, O(log N)
    $mtd:"range_fold"(&mut self, u64 l, u64 r) -> Result[T, TreeContainerError];                                 # [l, r) O(log N)
    $mtd:"max_right"(&mut self, u64 l, Fn[bool(&T)] pred) -> u64;                                                # largest r with pred(fold[l, r)) (AtCoder-style descent) O(log N)
    $mtd:"min_left"(&mut self, u64 r, Fn[bool(&T)] pred) -> u64;
}

# Augmented interval tree (CLRS): stores max endpoint per subtree
$struct: Interval[T: Comparable] { T lo; T hi; }                   # closed [lo, hi]; lo <= hi else ERR_TREE_BOUNDS_INVALID
$cls: "IntervalTree"[T: Comparable, V] {
    $static $method: "new"() -> IntervalTree[T, V];
    $mtd:"insert"(&mut self, Interval[T] iv, V val) -> u64;                                    # returns handle; O(log N)
    $mtd:"remove"(&mut self, u64 handle) -> Result[V, TreeContainerError];
    $mtd:"stab"(&self, &T point) -> $list<(&Interval[T], &V)>;                                 # all intervals containing point, O(log N + k)
    $mtd:"overlapping"(&self, &Interval[T] q) -> $list<(&Interval[T], &V)>;                    # O(log N + k)
    $mtd:"any_overlap"(&self, &Interval[T] q) -> Option[(&Interval[T], &V)];                   # O(log N)
}

# Adaptive Radix Tree (Leis et al.): Node4/16/48/256 with path compression and lazy expansion; ordered, byte-comparable keys
$cls: "AdaptiveRadixTree"[V] {
    $static $method: "new"() -> AdaptiveRadixTree[V];
    $mtd:"insert"(&mut self, &$buf[u8] key, V val) -> Option[V];
    $mtd:"get"(&self, &$buf[u8] key) -> Option[&V];
    $mtd:"remove"(&mut self, &$buf[u8] key) -> Option[V];
    $mtd:"range"(&self, Bound[$buf[u8]] low, Bound[$buf[u8]] high) -> $iter[(&$buf[u8], &V)];
    $mtd:"prefix_iter"(&self, &$buf[u8] prefix) -> $iter[(&$buf[u8], &V)];
    $mtd:"memory_bytes"(&self) -> u64;                                                         # Node4=52B .. Node256=2064B headers+children
}

# Skip lists (Pugh): probabilistic ordered map; the concurrent variant is lock-free (java.util.concurrent.ConcurrentSkipListMap parity)
$cls: "SkipList"[K: Comparable, V] {
    $static $method: "new"(u8 max_level <- 32u8, f64 p <- 0.25, u64 seed <- 0x9E37_79B9_7F4A_7C15u64) -> SkipList[K, V];       # implements OrderedMap
}
$cls: "ConcurrentSkipList"[K: Comparable, V] {
    $static $method: "new"() -> ConcurrentSkipList[K, V];
    $mtd:"get"(&self, &K key) -> Option[V];                                                    # V cloned: node may be unlinked concurrently
    $mtd:"insert"(&self, K key, V val) -> Option[V];                                           # &self: internally CAS-linked, linearizable
    $mtd:"remove"(&self, &K key) -> Option[V];
    $mtd:"range_snapshot"(&self, Bound[K] low, Bound[K] high) -> $list<(K, V)>;                # weakly consistent (may or may not see concurrent inserts)
}

# Sorted sequence (sortedcontainers.SortedList / SortedSet): contiguous load-balanced buckets, O(sqrt N) worst, ~O(log N) practical, cache friendly
$cls: "SortedList"[T: Comparable] {
    $static $method: "new"(u32 load_factor <- 1000u32) -> SortedList[T];
    $mtd:"add"(&mut self, T val) -> void;
    $mtd:"remove"(&mut self, &T val) -> Result[void, TreeContainerError];                      # ERR_TREE_KEY_NOT_FOUND
    $mtd:"bisect_left"(&self, &T val) -> u64;
    $mtd:"bisect_right"(&self, &T val) -> u64;
    $mtd:"irange"(&self, Bound[T] lo, Bound[T] hi) -> $iter[&T];
    $mtd:"islice"(&self, u64 start, u64 stop) -> $iter[&T];
    $mtd:"at"(&self, u64 index) -> Option[&T];
}

# Aho-Corasick automaton (trie + failure links): multi-pattern search in O(text + matches)
$cls: "AhoCorasick" {
    $static $method: "build"(&$list[str] patterns, bool ascii_case_insensitive <- false) -> Result[AhoCorasick, TreeContainerError];
    $mtd:"find_iter"(&self, &$buf[u8] haystack) -> $iter[(u64 pattern_id, u64 start, u64 end)];       # overlapping matches in end order
    $mtd:"find_leftmost_longest"(&self, &$buf[u8] haystack) -> $list<(u64, u64, u64)>;                # non-overlapping, regex-alternation semantics
    $mtd:"replace_all"(&self, &$buf[u8] haystack, &$list[str] replacements) -> Result[$buf[u8], TreeContainerError];
}

# KDTree and RTree are the $std::algo::tree containers (std-algo-library.md); this document adds only their Ordered/query-trait integration:
$trait: SpatialIndex[P] {
    $fn:"insert"(&mut self, P point, u64 id) -> void;
    $fn:"nearest_k"(&self, &P query, u32 k) -> $list<(u64, f64)>;                     # (id, distance), ascending
    $fn:"within_radius"(&self, &P query, f64 r) -> $list<u64>;
    $fn:"within_box"(&self, &P lo, &P hi) -> $list<u64>;
}
```

Notes: `SegmentTree` is the container that `SegmentTreeBeats` (Ji driver segment tree: `chmin`/`chmax` with amortised `O((N + Q) log N)` for sums, `O((N + Q) log^2 N)` with `range_add`) specialises; its lazy tags compose by `LazyAction::compose` and must satisfy `apply(compose(f, g), v) == apply(f, apply(g, v))`, checked by `verify_invariants` in debug builds. `AdaptiveRadixTree` is the user-level twin of the database engine's ART (`CompressedRadixTree::to_db_engine_art` converts without copying values). `IntervalTree` stores closed intervals; half-open `[lo, hi)` callers pass `hi - 1` on integer domains. `ConcurrentSkipList` memory is reclaimed with epoch-based reclamation (nodes retire after every pinned reader epoch advances), so a `get` never reads freed memory.

## 10.3 Persistent snapshots and bulk build

```vetra
$cls: "TreeSnapshot" {
    $static $method: "save_async"[K: Comparable, V](&OrderedMap[K, V] map, str path) -> $handle[Result[void, TreeContainerError]];     # sorted-run .vtree with per-4KiB-page CRC32C; ASYNC
    $static $method: "load_async"[K: Comparable, V](str path) -> $handle[Result[BPlusTree[K, V], TreeContainerError]];               # bulk-loads bottom-up at 90% fill
}

$cls: "BulkBuild" {
    $static $method: "suffix_tree_async"(&$buf[u8] text) -> $handle[Result[SuffixTree, TreeContainerError]];
    $static $method: "sa_is_async"(&$buf[u8] text) -> $handle[Result[SuffixArrayLcpTree, TreeContainerError]];
    $static $method: "wavelet_async"[T: Integral](&$list[T] seq) -> $handle[Result[WaveletMatrix[T], TreeContainerError]];
    $static $method: "merkle_blake3_async"(&$list[$buf[u8]] leaves) -> $handle[Result[MerkleTree, TreeContainerError]];       # 4096-leaf blocks hashed on the $worker_pool; root deterministic
}
```

# 11. ERRORS & EXECUTION CLASSES

## 11.1 Error enum (`TreeContainerError`, `E8180..E8199`)

```vetra
@error_band("E8180..E8199")
$enum: TreeContainerError : uint16 {
    ERR_TREE_INDEX_OUT_OF_RANGE = 8180,    # position/rank/range endpoint >= len (SegmentTree, WaveletTree, SortedList::at)
    ERR_TREE_INVALID_PARAM = 8181,         # degree t < 2, alpha outside (0.5, 1), fan-out == 0, load_factor == 0
    ERR_TREE_EMPTY = 8182,                 # pop/first/peek on an empty structure where Option is not returned
    ERR_TREE_NOT_MONOTONE = 8183,          # RadixHeap::push key < last popped key
    ERR_TREE_STALE_HANDLE = 8184,          # heap/interval-tree handle generation mismatch (already removed)
    ERR_TREE_KEY_INCREASE = 8185,          # decrease_key given a larger key
    ERR_TREE_KEY_NOT_ORDERED = 8186,       # NaN or otherwise incomparable key
    ERR_TREE_KEY_NOT_FOUND = 8187,         # SortedList::remove / IntervalTree::remove on absent element
    ERR_TREE_NOT_SORTED = 8188,            # from_sorted_iter input not strictly increasing
    ERR_TREE_VERSION_NOT_FOUND = 8189,     # PersistentSegmentTree version id beyond version_count
    ERR_TREE_UNIVERSE_OVERFLOW = 8190,     # vEB/x-fast key >= universe size
    ERR_TREE_SYMBOL_OUT_OF_ALPHABET = 8191,# WaveletTree symbol not representable at build
    ERR_TREE_PATTERN_INVALID = 8192,       # empty pattern set / pattern > 2^32 bytes in AhoCorasick
    ERR_TREE_METRIC_VIOLATION = 8193,      # dist_fn returned NaN, negative, or asymmetric value (VPTree/CoverTree debug check)
    ERR_TREE_DIMENSION_MISMATCH = 8194,    # point/query dimensionality differs from the index
    ERR_TREE_BOUNDS_INVALID = 8195,        # Interval lo > hi, world box with min >= max
    ERR_TREE_NOT_A_TREE = 8196,            # input Graph is not a tree/forest where a tree is required (HLD, Prufer)
    ERR_TREE_SNAPSHOT_CORRUPT = 8197,      # .vtree CRC32C mismatch / version drift
    ERR_TREE_CAPACITY_EXCEEDED = 8198,     # node count would exceed u32 index space or the tier budget
    ERR_TREE_CANCELLED = 8199              # *_async handle dropped at a block boundary
}
```

Mapping to legacy errors: `HeapUnderflowError` (`E8111`) remains the error of `pop`/`extract_min` on an empty heap; `ERR_TREE_EMPTY` is used only by APIs that previously had no error channel (`first`, `peek` on structures returning plain values). `CycleDetectedError` / `EdgeNotFound` stay on `LinkCutTree`/`EulerTourTree`.

## 11.2 Execution classes

| API | Class | Notes |
| :--- | :--- | :--- |
| `OrderedMap` methods, heap ops, range-tree ops, spatial queries, `MerkleTree::generate_proof` / `verify_proof`, DSU, traversal functions | `COMPUTE` | `O(log N)` or documented; `Morris` traversal `O(1)` space |
| `build` / `from_slice` / `from_sorted_iter` for `N <= 2^20` | `COMPUTE` | yields to the `$tc` every 64k elements |
| `BulkBuild::*_async`, `MerkleTree::build_*` for `N > 2^20`, `TreeSnapshot::*_async` | `ASYNC` | `$worker_pool` fan-out / storage I/O |
| `ConcurrentSkipList` operations | `COMPUTE` (lock-free, linearizable) | no parking; contention retries bounded by CAS |
| `CompressedRadixTree::to_db_engine_art`, `BPlusTree::bridge_db_engine_page_index` | `COMPUTE` | pointer-level conversion, no copy |

`SYNC-GATE`: none. Cancellation: dropping a `$handle` stops the build at the next block; the partially built structure is freed and never observable.

---

# 12. FORMAL STATE MACHINE (`$stmac`): TREE REBALANCE & PERSISTENCE (`tree_rebalance_and_persistence_fsm`)

```vetra
$struct: $state_tree_empty               { $id: 0; u64 node_count; }
$struct: $state_tree_balanced            { $id: 1; u32 height; u64 active_version; }
$struct: $state_tree_skew_detected       { $id: 2; i8 balance_factor; u64 pivot_node_id; }
$struct: $state_tree_rotating            { $id: 3; u8 rotation_kind; }
$struct: $state_tree_split_merging       { $id: 4; u32 promoted_keys; }
$struct: $state_tree_persistent_snapshot { $id: 5; u32 snapshot_version; u64 shared_nodes; }
$struct: $state_tree_compacting          { $id: 6; u64 reclaimed_nodes; }

$stmac: ($name <- "tree_rebalance_and_persistence_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_tree_empty;

    $transition: ($from <- &$state_tree_empty,         $to <- &$state_tree_balanced,            $guard <- (root_inserted == true))          { $current_state <- &$state_tree_balanced; }
    $transition: ($from <- &$state_tree_balanced,      $to <- &$state_tree_skew_detected,       $guard <- (balance_invariant_broken == true)){ $current_state <- &$state_tree_skew_detected; }
    $transition: ($from <- &$state_tree_skew_detected, $to <- &$state_tree_rotating,            $guard <- (rotation_plan_ready == true))    { $current_state <- &$state_tree_rotating; }
    $transition: ($from <- &$state_tree_rotating,      $to <- &$state_tree_balanced,            $guard <- (rotations_finished == true))     { $current_state <- &$state_tree_balanced; }
    $transition: ($from <- &$state_tree_balanced,      $to <- &$state_tree_split_merging,       $guard <- (btree_page_overflow_or_underflow == true)) { $current_state <- &$state_tree_split_merging; }
    $transition: ($from <- &$state_tree_split_merging, $to <- &$state_tree_balanced,            $guard <- (page_split_complete == true))    { $current_state <- &$state_tree_balanced; }
    $transition: ($from <- &$state_tree_balanced,      $to <- &$state_tree_persistent_snapshot, $guard <- (path_copy_committed == true))    { $current_state <- &$state_tree_persistent_snapshot; }
    $transition: ($from <- &$state_tree_persistent_snapshot, $to <- &$state_tree_compacting,    $guard <- (gc_epoch_triggered == true))     { $current_state <- &$state_tree_compacting; }
    $transition: ($from <- &$state_tree_compacting,    $to <- &$state_tree_balanced,            $guard <- (compaction_done == true))        { $current_state <- &$state_tree_balanced; }
}
```

---

# 13. COMPLETE EXPORT DECLARATIONS (`$export`) & WORKED EXAMPLE

```vetra
$export: {
    $enum:   { TreeBalanceStrategy, Bound, TreeContainerError },
    $struct: { MerkleInclusionProof, TreeLcaTable, Interval, $state_tree_empty, $state_tree_balanced, $state_tree_skew_detected, $state_tree_rotating, $state_tree_split_merging, $state_tree_persistent_snapshot, $state_tree_compacting },
    $obj:    { BinarySearchTree, AVLTree, RedBlackTree, SplayTree, Treap, ImplicitTreap, ScapegoatTree, AATree, WeightBalancedTree, OrderStatisticTree, BTree, BPlusTree, BStarTree, VanEmdeBoasTree, XFastTrie, YFastTrie, WaveletTree, WaveletMatrix, PrefixTrie, CompressedRadixTree, TernarySearchTree, BurstTrie, SuffixTree, SuffixArrayLcpTree, DAryHeap, BinomialHeap, FibonacciHeap, PairingHeap, LeftistHeap, SkewHeap, MinMaxHeap, RadixHeap, SegmentTreeBeats, DynamicSparseSegmentTree, PersistentSegmentTree, FenwickTree1D, FenwickTree2D, LinkCutTree, EulerTourTree, HeavyLightDecomposition, CentroidDecomposition, SparseTableRmq, CartesianTree, BallTree, VPTree, CoverTree, QuadTree, Octree, RStarTree, BspTree, BvhTree, FractionalCascadingRangeTree2D, MerkleTree, SparseMerkleTree, VerkleTree, MerklePatriciaTrie, RopeTree, FingerTree, RoseTree, DisjointSetForest, RollbackDisjointSet, SegmentTree, IntervalTree, AdaptiveRadixTree, SkipList, ConcurrentSkipList, SortedList, AhoCorasick, TreeSnapshot, BulkBuild },
    $trait:  { OrderedMap, Monoid, LazyAction, SpatialIndex },
    $fn:     { preorder_traversal, inorder_traversal, postorder_traversal, levelorder_bfs, morris_inorder_o1_space, euler_tour_flatten, tree_diameter, tree_centers, binary_lifting_lca_build, binary_lifting_lca_query, euler_rmq_lca_query, tarjan_offline_lca, ahu_tree_isomorphism, canonical_tree_hash, prufer_encode, prufer_decode, kirchhoff_spanning_tree_count },
    $stmac:  { tree_rebalance_and_persistence_fsm }
};
```

```vetra
at $env:$path::$default <- "std.tree" get { "LinkCutTree", "WaveletTree", "MerkleTree", "SuffixTree" }

$fn:"tree_showcase"() -> Result[u64, MerkleProofVerificationError] {
    $var: LinkCutTree[i64] lct <- LinkCutTree[i64]::with_nodes(8u64);
    lct.set_node_value(0u32, 10i64);
    lct.set_node_value(3u32, 25i64);
    lct.link(0u32, 1u32).unwrap();
    lct.link(1u32, 3u32).unwrap();
    $var: i64 path_sum <- lct.path_aggregate(0u32, 3u32);

    $var: WaveletTree[u32] wt <- WaveletTree[u32]::build(&[5u32, 1u32, 9u32, 3u32, 7u32]);
    $var: u32 median_val <- wt.range_quantile(0u64, 5u64, 2u64);     # 5

    $var: SuffixTree st <- SuffixTree::build_ukkonen("mississippi");
    $var: str lrs <- st.longest_repeated_substring();               # "issi"
    $ret Ok((path_sum as u64) + (median_val as u64) + (lrs.len() as u64));
}
```

---

# 14. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 14.1 Cross-Language Parity Map

| Capability | C / C++ (STL / Abseil / Boost.Intrusive) | Python (`sortedcontainers` / `bisect` / `heapq`) | Rust (`BTreeMap` / `rstar` / `rs_merkle`) | Java (`TreeMap` / `PriorityQueue`) | Vetra `$std::tree::*` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Balanced & order-stat BSTs | `std::map` (RB), `__gnu_pbds::tree` | `SortedDict`, `SortedList` | `BTreeMap` | `TreeMap`, `TreeSet` | `AVLTree`, `RedBlackTree`, `SplayTree`, `Treap`, `OrderStatisticTree` |
| Cache-conscious B-Trees & succinct | `absl::btree_map`, `sdsl::wt_huff` | custom | `BTreeMap` | custom | `BTree`, `BPlusTree`, `BStarTree`, `VanEmdeBoasTree`, `WaveletTree`, `WaveletMatrix` |
| Tries & Suffix trees | `marisa-trie`, `sdsl::cst_sct3` | `pygtrie` | `radix_trie`, `suffix` | `PatriciaTrie` | `PrefixTrie`, `CompressedRadixTree`, `SuffixTree` (Ukkonen), `SuffixArrayLcpTree` (SA-IS) |
| Heaps & priority queues | `std::priority_queue`, `boost::heap::fibonacci_heap` | `heapq` | `BinaryHeap` | `PriorityQueue` | `DAryHeap`, `FibonacciHeap`, `PairingHeap`, `MinMaxHeap`, `RadixHeap` |
| Range & dynamic trees | custom | custom | custom | custom | `SegmentTreeBeats`, `PersistentSegmentTree`, `FenwickTree1D/2D`, `LinkCutTree`, `HeavyLightDecomposition` |
| Ordered-map navigation (floor/ceiling/rank/split) | `std::map::lower_bound`, `pbds::order_of_key` | `SortedDict.peekitem`, `bisect` | `BTreeMap::range`, `split_off` | `NavigableMap` | `OrderedMap` trait (Section 10.1) |
| Skip lists / concurrent ordered maps | `folly::ConcurrentSkipList` | none | `crossbeam-skiplist` | `ConcurrentSkipListMap` | `SkipList`, `ConcurrentSkipList` |
| Interval & lazy segment trees | `boost::icl::interval_map`, ACL `lazy_segtree` | `intervaltree` | `rust-lapper`, ACL-rs | `IntervalTree` (Guava `RangeMap`) | `IntervalTree`, `SegmentTree[T, F]` |
| Multi-pattern matching | `ahocorasick` (C), `hyperscan` | `pyahocorasick` | `aho-corasick` | `ahocorasick` | `AhoCorasick` |
| Adaptive radix | `libart`, ART in DuckDB | none | `art-tree` | `ConcurrentRadixTree` | `AdaptiveRadixTree` |
| Spatial & cryptographic | `boost::geometry::rtree`, `CGAL` | `scipy.spatial.KDTree`, `rtree` | `rstar`, `kiddo`, `rs_merkle` | `KDTree` | `BallTree`, `VPTree`, `RStarTree`, `BvhTree`, `MerkleTree`, `SparseMerkleTree`, `VerkleTree` |

## 14.2 Tree Family Contract Matrix

| Container | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `AVLTree` / `RedBlackTree` / `OrderStatisticTree` | `O(log N)` insert/remove/select/rank | Owns balanced nodes in `$tier2_dram` | Concurrent `&self` reads; `&mut self` exclusive | `TreeBalanceViolation` |
| `BPlusTree` (`order_m = 128`) | `O(log_B N)` lookup; `O(log_B N + k)` range scan | Cache-line packed leaf pages; bridges `SimdBPlusPageIndex` | Concurrent reads safe | — |
| `WaveletTree` / `WaveletMatrix` | `O(N log sigma)` build; `O(log sigma)` rank/select/quantile | `O(N log sigma)` bits (succinct) | Immutable after `build`; concurrent reads safe | — |
| `SuffixTree` / `SuffixArrayLcpTree` | `O(N)` Ukkonen / SA-IS build; `O(\|P\|)` query | `O(N)` contiguous `$arr[u32]` | Immutable after `build`; concurrent reads safe | — |
| `FibonacciHeap` / `RadixHeap` | `O(1)` amortized insert/meld/decrease-key; `O(log N)` pop | Owns handle-indexed nodes | Exclusive `&mut self` | `HeapUnderflowError`, `ERR_TREE_STALE_HANDLE`, `ERR_TREE_NOT_MONOTONE` |
| `SegmentTree` (lazy) | `O(log N)` apply/fold, `O(N)` build | node array `2N` in `$tier2_dram` (`$tier0_cache` when `N * sizeof(T) <= L2`) | Exclusive `&mut self` (lazy push-down on reads) | `ERR_TREE_INDEX_OUT_OF_RANGE` |
| `IntervalTree` | `O(log N + k)` stab/overlap | augmented AVL nodes | Concurrent `&self` reads | `ERR_TREE_BOUNDS_INVALID`, `ERR_TREE_STALE_HANDLE` |
| `AhoCorasick` | `O(sum patterns)` build; `O(text + matches)` search | dense DFA `states x 256` or sparse by pattern-set size | Immutable after build; concurrent reads safe | `ERR_TREE_PATTERN_INVALID` |
| `ConcurrentSkipList` | `O(log N)` expected | CAS-linked towers; epoch reclamation | lock-free, linearizable | none |
| `PersistentSegmentTree` | `O(log N)` per version update/query | Path-copied nodes (`O(Q log N)`) | Old versions immutable; `update_version` `&mut self` | — |
| `LinkCutTree` | `O(log N)` amortized `link`/`cut`/`path_aggregate` | Splay-forest nodes | Exclusive `&mut self` (even queries splay) | `CycleDetectedError`, `EdgeNotFound` |
| `MerkleTree::verify_proof` | `O(log N)` hashes | Pure verification over `&MerkleInclusionProof` | Pure; thread-safe | `MerkleProofVerificationError` |
| `DisjointSetForest` | `O(alpha(N))` amortized `find`/`union_sets` | Flat parent/rank arrays in `$tier0_cache`/`$tier2_dram` | Exclusive `&mut self` (`find` path-compresses) | `DisjointSetOutOfBounds` |

## 14.3 Edge Cases & Invariants

1. **`RadixHeap` monotonicity**: `RadixHeap::push(key, val)` requires `key >= last_popped_key`; pushing a smaller key violates the monotone bucket invariant and fails—use `DAryHeap` or `FibonacciHeap` for non-monotone priorities.
2. **`LinkCutTree::link(u, v)` cycle guard**: linking two vertices already in the same tree returns `Err(CycleDetectedError)`; always check `connected(u, v)` or handle the `Result`.
3. **`LinkCutTree` `&mut self` on queries**: `connected`, `lca_rooted`, and `path_aggregate` take `&mut self` because Sleator–Tarjan `access()` restructures preferred splay paths.
4. **`DisjointSetForest` vs `RollbackDisjointSet`**: `DisjointSetForest` uses path compression (`O(alpha(N))`), which is incompatible with `O(1)` undo; use `RollbackDisjointSet` (union-by-rank without path compression, `O(log N)`) when `snapshot()`/`rollback_to()` is needed.
5. **`MerkleTree` empty leaf list & odd leaf count**: building a `MerkleTree` with `0` leaves or verifying a tampered `sibling_path` returns `Err(MerkleProofVerificationError)`; odd-sized layers duplicate or promote the trailing node deterministically per spec.
6. **`ImplicitTreap::reverse_range(l, r)`**: lazy reversal tags are pushed down on `split_at` and element access; `l >= r` is a no-op.
7. **`FibonacciHeap::decrease_key` after `extract_min`**: the handle of the extracted element is stale (`ERR_TREE_STALE_HANDLE`); slots are recycled with a bumped generation, so reuse of an old handle can never touch a different element.
8. **Float keys**: `OrderedMap[f64, V]` requires a total order; use `TotalOrdF64` (IEEE `totalOrder`: `-NaN < -inf < ... < -0 < +0 < ... < inf < NaN`) or reject NaN at the boundary (`ERR_TREE_KEY_NOT_ORDERED`).
9. **`BPlusTree::range_scan` while mutating**: the returned `$list` is a copy; use `range` (borrowing iterator) for zero-copy scans, which statically excludes mutation.
10. **`WaveletTree::range_quantile(l, r, k)`**: `k` is 0-based within `[l, r)`; `k >= r - l` or `r > len` is `ERR_TREE_INDEX_OUT_OF_RANGE`, never a clamped result.
11. **`SuffixTree` alphabet**: byte alphabet with an implicit unique terminator; texts containing the byte `0x00` are handled (terminator is out-of-band, not a character).

## 14.4 Worked Example — `PersistentSegmentTree` + `MerkleTree` + `DisjointSetForest`

```vetra
$import: { $std::tree::range; $std::tree::immutable; }

$fn: persistent_and_crypto_tree_demo() -> Result[void, MerkleProofVerificationError] {
    # 1. Persistent Segment Tree: k-th smallest in subarray [1, 4)
    $var: u32 kth <- PersistentSegmentTree[u32]::kth_smallest_in_subarray(&[40u32, 10u32, 30u32, 20u32, 50u32], 1u64, 4u64, 1u64);
    assert_eq(kth, 20u32);

    # 2. MerkleTree SHA-256 inclusion proof
    $var: $list[$buf[u8]] leaves <- [b"tx0", b"tx1", b"tx2", b"tx3"];
    $var: MerkleTree mt <- MerkleTree::build_sha256(&leaves);
    $var: MerkleInclusionProof proof <- mt.generate_proof(2u64);
    MerkleTree::verify_proof(&b"tx2", &proof)?;

    # 3. Disjoint-Set Forest
    $var: DisjointSetForest dsu <- DisjointSetForest::with_size(4u64);
    dsu.union_sets(0u64, 1u64).unwrap();
    assert_eq(dsu.num_components(), 3u64);
    $ret Ok(());
}
```

## 14.5 Performance, Platform & Test Guidance

- **Cache-Line & HugePage Placement**: `BPlusTree` (`order_m = 128`) aligns internal nodes to 64B cache lines; `DisjointSetForest` and `FenwickTree1D` pin hot prefix arrays in `$vmem.$tier0_cache` when sizes fit.
- **Testing & Benchmarks**:
  - **BST invariant checks**: run `AVLTree::verify_avl_invariant()` and `OrderStatisticTree::select_kth`/`rank_of` randomized fuzzing against a sorted reference list.
  - **Dynamic forest stress test**: fuzz `LinkCutTree` `link`/`cut`/`path_aggregate` against naive DFS on small trees (`N <= 50`).
  - **Benchmarks**: measure `BPlusTree::range_scan` vs `AVLTree`, `WaveletTree::range_quantile` latency, and `MerkleTree::build_blake3` throughput (`MB/s`).
  - **OrderedMap conformance**: one generic suite runs against every `OrderedMap` implementation (AVL, RB, Splay, Treap, Scapegoat, AA, WB, BTree, BPlusTree, SkipList, SortedList) comparing `floor/ceiling/lower/higher/range/rank/nth/split_off/append/retain` with a sorted-`$list` oracle on 10^5 random operations and `verify_invariants()` after each 1000.
  - **Concurrent skip list linearizability**: Wing-Gong checker over 8 threads x 10^4 ops.
  - **AhoCorasick**: cross-check `find_iter` with naive multi-pattern search on random binary alphabets; compare `find_leftmost_longest` with the regex engine alternation.

```vetra
$test: "ordered_map_navigation_matches_oracle" {
    $var: AVLTree[i64, u32] t <- AVLTree[i64, u32]::new();
    for k in [10, 20, 30, 40, 50] { t.insert(k, 0u32); }
    assert_eq(t.floor(&25).map(|e| *e.0), Some(20));
    assert_eq(t.ceiling(&25).map(|e| *e.0), Some(30));
    assert_eq(t.lower(&30).map(|e| *e.0), Some(20));
    assert_eq(t.higher(&30).map(|e| *e.0), Some(40));
    assert_eq(t.rank(&30), 2u64);
    assert_eq(t.nth(4u64).map(|e| *e.0), Some(50));
    $var: AVLTree[i64, u32] hi <- t.split_off(&30);
    assert_eq(t.len(), 2u64);  assert_eq(hi.len(), 3u64);
    t.verify_invariants().unwrap();  hi.verify_invariants().unwrap();
}

$test: "radix_heap_rejects_non_monotone_push" {
    $var: RadixHeap[u64, u32] h <- RadixHeap[u64, u32]::new();
    h.push(10u64, 1u32);  h.pop_min().unwrap();
    $match: h.try_push(5u64, 2u32) {
        Err(e) => assert_eq(e, TreeContainerError::ERR_TREE_NOT_MONOTONE),
        Ok(_)  => $fail("monotone invariant must be enforced"),
    }
}

$bench: "interval_tree_stab_1e6"(iterations: 50, warmup: 5) {
    black_box(itree_1e6.stab(&500_000i64));
}
```

> **PENDING CONVENTION (R2-A3-12)**: the `|e| *e.0` closure literal and `RadixHeap::try_push` (the `Result`-returning twin of `push`, whose printed `-> void` form aborts on violation) follow dominant sibling usage; closures are not yet defined in conventions.
- **Cross-links**: [`std-graph-tree-library.md`](std-graph-tree-library.md), [`std-graphs-algorithms-library.md`](std-graphs-algorithms-library.md), [`database-engine.md`](../../engines/database-engine.md), [`std-algo-library.md`](../core/std-algo-library.md), [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

