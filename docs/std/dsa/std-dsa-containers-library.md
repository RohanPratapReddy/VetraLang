# STANDARD `std::dsa` CONTAINERS LIBRARY SPECIFICATION (`$std::dsa::containers`)

- **NOTE**: Member #2 of the **`std::dsa`** package ([`std-dsa-library.md`](std-dsa-library.md)). Provides the complete `$struct` + `$impl` + `$cls` specifications, complexity bounds, and iterator/reference invalidation contracts for every theoretical DSA container and every C++ STL (C++98–C++26), Python, Java, and Rust container listed in [`dsa.pdf`](../../../.dmp/.oth/dsa.pdf).
- **NOTE**: All methods adhere to Rule `R3-1` (implicit `$cslf` receiver, no explicit `self` param), square-bracket arrays `Arr[T:N]`, `$vmem` tier affinity, `COMPUTE` / `ASYNC` Hyper-Async taxonomy, and randomized `splitmix64` hash defense.

---

## Table of Contents

1. [Linear (Sequential) Containers (`$std::dsa::linear`)](#1-linear-sequential-containers-stddsalinear)
2. [Restricted-Access Adapter Containers (`$std::dsa::adaptor`)](#2-restricted-access-adapter-containers-stddsaadaptor)
3. [Tree-Based & Hierarchical Containers (`$std::dsa::tree`)](#3-tree-based--hierarchical-containers-stddsatree)
4. [Heap & Universe-Bounded Priority Containers (`$std::dsa::heap`)](#4-heap--universe-bounded-priority-containers-stddsaheap)
5. [Hash-Based & Probabilistic Containers (`$std::dsa::hash`, `$std::dsa::prob`)](#5-hash-based--probabilistic-containers-stddsahash-stddsaprob)
6. [String, Prefix & Text-Editor Containers (`$std::dsa::string_ds`)](#6-string--prefix--text-editor-containers-stddsastring_ds)
7. [Spatial & Multidimensional Containers (`$std::dsa::spatial`)](#7-spatial--multidimensional-containers-stddsaspatial)
8. [Graph, Set-Partition & Sparse Matrix Containers (`$std::dsa::graph_ds`, `$std::dsa::sparse`)](#8-graph-set-partition--sparse-matrix-containers-stddsagraph_ds-stddsasparse)
9. [Exhaustive C++ STL (C++98–C++26) & Polyglot Parity (`$std::dsa::stl`, `$std::dsa::polyglot`)](#9-exhaustive-c-stl-c98c26--polyglot-parity-stddsastl-stddsapolyglot)

---

## 1. Linear (Sequential) Containers (`$std::dsa::linear`)

| Container | Definition & Layout (`$struct` + `$impl` + `$cls`) | Key Method Surface (`COMPUTE` / `ASYNC`) | Time / Space |
| :--- | :--- | :--- | :--- |
| **`StaticArray[T, N]`** | Fixed-size contiguous block `Arr[T:N]` inline on stack or `$tier0_cache`. | `at(i)`, `unchecked(i)`, `front()`, `back()`, `fill(v)`, `data()`, `as_slice()`, `len() -> N` | $\Theta(1)$ access; `0 B` heap overhead |
| **`DynamicArray[T]`** | `{ data_ptr: &$vmem.T, size_len: u64, cap_len: u64 }`; geometric `2x` grow, `1/4` shrink (floor `8`). | `append(v)`, `emplace_back(*)`, `insert(i, v)`, `pop(i <- -1)`, `reserve(c)`, `resize(n)`, `clear()`, `get(i)`, `set(i, v)`, `reserve_async(c)` | $\Theta(1)$ index & amort back; `24–32 B` hdr |
| **`SinglyLinkedList[T]`** (`ForwardList`) | `{ head: NodePtr[T] }`; `1 pointer (8 B)` per pooled node. | `push_front(v)`, `pop_front()`, `insert_after(pos, v)`, `erase_after(pos)`, `splice_after(...)`, `front()`, `reverse()` | $O(1)$ front/after-iter; $O(n)$ scan |
| **`DoublyLinkedList[T]`** | Circular `NodeBase` sentinel (`prev`, `next`) without dummy `T`; `2 pointers (16 B)` per pooled node. | `push_front(v)`, `push_back(v)`, `pop_front()`, `pop_back()`, `emplace(pos, *)`, `erase(pos)`, `move_to_front(node)`, `remove_node(node)`, `splice(...)` | $\Theta(1)$ ends, splice, iterator erase |
| **`CircularLinkedList[T]`** | Singly or doubly linked ring (`tail_ptr` -> `head` cycle); zero null tail pointers. | `push_front(v)`, `push_back(v)`, `rotate_cw(k)`, `rotate_ccw(k)`, `head()`, `tail()`, `josephus_step(k)` | $O(1)$ push ends & step |
| **`UnrolledLinkedList[T, B]`** | Node carries `Arr[T:B]` (`B` sized to `64–256 B` cache lines), `uint16 count`, `next`/`prev`. | `push_back(v)`, `insert_at(i, v)`, `remove_at(i)`, `at(i)` | $O(n / B)$ index, cache-prefetch friendly |
| **`SkipList[K, V, MAX_LVL]`** | Randomized multi-level tower (`Arr[NodePtr:lvl]`), `float32 p <- 0.5`. | `find(&K)`, `insert(K, V)`, `erase(&K)`, `lower_bound(&K)`, `range_scan(&K, &K)` | $O(\log n)$ expected search/insert/erase |
| **`XorLinkedList[T]`** | Node stores single bitwise `uintptr link <- prev_addr ^ next_addr` (`8 B` vs `16 B`). | `push_front(v)`, `push_back(v)`, `step(prev_ptr, curr_ptr)`, `iter_forward()`, `iter_reverse()` | $50\%$ link overhead reduction |

---

## 2. Restricted-Access Adapter Containers (`$std::dsa::adaptor`)

| Container | Specification & Constraint | Method Surface (`COMPUTE` / `ASYNC`) | Complexity |
| :--- | :--- | :--- | :--- |
| **`Stack[T, $_mode]`** (`$stack[T]`) | LIFO adapter (`local`, `fixed`, `mpmc`, `arena_mark`); see [`stack-container-and-operations.md`](../../conventions/stack-container-and-operations.md). | `push`, `pop`, `peek`/`top`, `emplace`, `mark`, `rollback_to`, `push_monotonic_*`, `push_async`, `pop_async` | $\Theta(1)$ top ops |
| **`Queue[T]`** (`$queue[T]`) | FIFO adapter wrapping `ChunkedDeque` / `DoublyLinkedList` / lock-free queue. | `enqueue`/`push(v)`, `dequeue`/`pop()`, `front()`, `back()`, `push_async`, `pop_async` | $\Theta(1)$ front/back |
| **`Deque[T]`** (`ChunkedDeque`) | Array of fixed-size memory blocks (`Arr[T:BLK]`) preserving pointers on front/back growth. | `push_front`, `push_back`, `pop_front`, `pop_back`, `front`, `back`, `at(i)`, `insert`, `erase` | $\Theta(1)$ ends & random index; $O(\min(i,n-i))$ mid |
| **`InputRestrictedDeque[T]`** & **`OutputRestrictedDeque[T]`** | Input-Restricted Deque allows insertions at rear only (`push_back`) + deletions at both ends (`pop_front`, `pop_back`). Output-Restricted Deque allows insertions at both ends (`push_front`, `push_back`) + deletion at front only (`pop_front`). | Constraint-enforced compile/runtime subset of `Deque[T]` | Exact $\Theta(1)$ permitted ends |
| **`CircularBuffer[T, N]`** (`RingBuffer`) | Fixed-capacity array wrapping via `head`/`tail` indices (`(idx + 1) & (N - 1)` when power of 2). | `try_push`, `try_pop`, `push_overwrite(v)`, `peek()`, `is_full()`, `is_empty()`, `drain_slice()` | Exact $\Theta(1)$, zero heap alloc |
| **`PriorityQueue[T, Ctr, Cmp]`** | Adapter over `BinaryHeap` (default) or `ChunkedDeque` extracting extremum priority. | `push(v)`, `emplace(*)`, `pop()`, `top()`, `len()`, `is_empty()` | $\Theta(1)$ top; $O(\log n)$ push/pop |
| **`MonotonicStack[T, Cmp]`** & **`MonotonicQueue[T, Cmp]`** | Maintains strictly non-increasing/non-decreasing order via tail eviction on push; ideal for sliding-window max/min (`O(n)` total) and nearest-smaller/greater bounds. | `push_evict(val) -> $list[T]`, `push_indexed(idx, val)`, `pop_expired(min_idx)`, `extremum() -> Option[&T]` | Amortized $\Theta(1)$ push; $\Theta(1)$ query |

---

## 3. Tree-Based & Hierarchical Containers (`$std::dsa::tree`)

```vetra
$struct: RedBlackNode($_ktype, $_vtype) {
    $_ktype key;
    $_vtype value;
    uint8   color;               # 0 = BLACK, 1 = RED
    NodePtr parent;
    NodePtr left;
    NodePtr right;
}
```

| Container | Definition & Core Operations | Complexity |
| :--- | :--- | :--- |
| **`BinaryTree[T]`** | Hierarchical node (`left`, `right`, optional `parent`): `preorder()`, `inorder()`, `postorder()`, `level_order()`, `height()`, `morris_inorder()`. | $O(n)$ |
| **`BinarySearchTree[K, V]`** | Ordered BST (`left < parent < right`): `insert(K, V)`, `find(&K)`, `remove(&K)`, `min()`, `max()`, `predecessor(&K)`, `successor(&K)`. | $O(h)$ |
| **`AvlTree[K, V]`** | Strictly height-balanced ($|h_L - h_R| \le 1$) w/ `height` field & LL/RR/LR/RL rotations. | Worst $O(\log n)$ |
| **`RedBlackTree[K, V]`** | Color-balanced BST guaranteeing black-height invariant: `insert`, `insert_with_hint`, `remove`, `erase_iter`, `extract(key)`, `merge(other)`. | $O(\log n)$; $\Theta(1)$ hint-insert & iter-erase |
| **`SplayTree[K, V]`** | Self-adjusting BST moving queried node to root via Zig/Zig-Zig/Zig-Zag: `find_and_splay`, `split(&K)`, `join(right)`. | Amortized $O(\log n)$ |
| **`Treap[K, V]`** & **`ImplicitTreap[T]`** | Key + random `u64` heap priority (`Treap`); implicit sequence index + lazy reverse/add propagation (`ImplicitTreap`). | Expected $O(\log n)$ `split`, `merge`, `reverse(l, r)` |
| **`ScapegoatTree[K, V]`** | $\alpha$-weight-balanced ($0.5 < \alpha < 1$); zero per-node height/color overhead (`rebuild_subtree` via flattened array). | Amortized $O(\log n)$ insert/del; worst $O(\log n)$ find |
| **`BTree[K, V, B]`**, **`BPlusTree[K, V, B]`**, **`BStarTree[K, V, B]`** | Multi-way search trees: B-Tree (`BTree`, keys+vals in internal/leaf), B+ Tree (`BPlusTree`, linked leaf chains for fast range scan), and B* Tree (`BStarTree`, $\ge 2/3$ node fill via sibling key redistribution before split). | $O(\log_B n)$, $O(\log_B n + k)$ scan |
| **`TwoThreeTree[K, V]`** & **`TwoThreeFourTree[K, V]`** | Balanced 2-3 and 2-3-4 multi-way trees (direct structural isomorphs of Red-Black trees). | Worst $O(\log n)$ |
| **`SegmentTree[T, Monoid]`** | Point & Lazy Range Propagation interval tree: `build(slice)`, `query(l, r)`, `update_point(i, v)`, `update_range(l, r, tag)`. Supports **Segment Tree Beats** (`chmin`/`chmax`). | $O(n)$ build; $O(\log n)$ query/update |
| **`FenwickTree[T]`** (`BIT`, 1D & 2D) | Array-backed `i + (i & -i)` / `i - (i & -i)` prefix sums, point delta updates, and $O(\log n)$ binary lifting `lower_bound_prefix(sum)`. | $O(\log n)$ (`1D`), $O(\log n \log m)$ (`2D`) |
| **`IntervalTree[K, V]`** | Augmented RB-Tree keyed by `low` storing `max_high`: `insert(lo, hi, v)`, `find_overlaps(lo, hi)`, `stab(point)`. | $O(\log n + k)$ |
| **`RangeTree[K, D]`** | $d$-dimensional nested BST w/ optional Fractional Cascading on last two coordinates: `query_box(mins, maxs) -> $list[&T]`. | $O(\log^d n + k)$ / $O(\log^{d-1} n + k)$ |
| **`OrderStatisticTree[K, V]`** | Balanced BST augmented w/ subtree `count`: `select(k: u64)` ($k$-th smallest), `rank(&K)` (# of keys $< K$). | $O(\log n)$ |
| **`CartesianTree[T]`** | Min/Max heap on `val` + in-order on `index`: `from_slice_linear(&[T])` via monotone `$stack`. | $O(n)$ construct |
| **`WaveletTree[Sigma]`** | Succinct rank/select bitvector tree partitioning alphabet $[0, \Sigma)$: `rank_at(c, pos)`, `quantile(l, r, k)`, `range_freq(l, r, lo, hi)`. | $O(\log \|\Sigma\|)$ per query |
| **`MerkleTree[HashFn]`** | Authenticated binary hash tree (`sha256` / `blake3`): `build_async(leaves)`, `root_hash()`, `prove_inclusion(idx)`, `verify_proof(leaf, proof, root)`. | $O(n)$ build; $O(\log n)$ proof/verify |

---

## 4. Heap & Universe-Bounded Priority Containers (`$std::dsa::heap`)

| Container | Core Operations | Complexities |
| :--- | :--- | :--- |
| **`BinaryHeap[T, Cmp]`** | `from_vec(items)` (Floyd $O(n)$), `push`, `pop`, `replace`, `peek` | $O(n)$ build, $\Theta(1)$ peek, $O(\log n)$ ops |
| **`DAryHeap[T, D, Cmp]`** | Generalized d-ary Heap (`parent=(i-1)/d`, `child_0=d*i+1`) reducing tree height to $\log_d n$: `push`, `pop`, `decrease_key(handle, v)` | $O(\log_d n)$ up, $O(d \log_d n)$ down |
| **`BinomialHeap[T, Cmp]`** | Roots of binomial trees $B_k$: `insert`, `find_min`, `extract_min`, `merge(other)`, `decrease_key` | $O(\log n)$ merge & extract |
| **`FibonacciHeap[T, Cmp]`** | Lazy forest w/ cascading cuts: `insert -> NodeHandle`, `merge`, `find_min`, `decrease_key(handle, v)`, `extract_min` | **$O(1)$ amort insert/merge/dec-key**; $O(\log n)$ amort extract |
| **`PairingHeap[T, Cmp]`** | Multi-way node tree w/ two-pass sibling link: `insert`, `merge`, `find_min`, `delete_min`, `decrease_key` | $O(1)$ insert/merge/min; $O(\log n)$ amort extract |
| **`LeftistHeap[T, Cmp]`** & **`SkewHeap[T, Cmp]`** | `merge(a, b)` merging right spines (`rank`/NPL invariant in `Leftist`; unconditional swap in `Skew`), `push`, `pop`, `peek` | $O(\log n)$ worst (`Leftist`) / amort (`Skew`) |
| **`MinMaxHeap[T, Cmp]`** & **`Deap[T, Cmp]`** | Double-ended priority queue (`MinMaxHeap`: alternating min/max depths; `Deap`: min-heap left / max-heap right w/ correspondence): `peek_min`, `peek_max`, `pop_min`, `pop_max`, `push` | $\Theta(1)$ both extrema; $O(\log n)$ insert/pop |
| **`SoftHeap[T, Eps]`** | Car-list corruption priority queue parameterized by error rate $\varepsilon \in (0, 0.5)$ bounding corrupted keys $\le \varepsilon n$: `create`, `insert`, `meld`, `findmin`, `deletemin` | $O(1)$ amort ops for constant $\varepsilon$ (Chazelle) |
| **`VanEmdeBoasTree[U]`** | Universe-bounded $[0, U-1]$ integer container (`min`, `max`, `summary`, `clusters`): `insert`, `delete`, `member`, `successor`, `predecessor` | $O(\log \log U)$ |
| **`XFastTrie[U]`** & **`YFastTrie[U]`** | Bitwise prefix hash tables (`XFast`) & $\Theta(\log U)$-bucketed balanced-BST representatives (`YFast`): `insert`, `delete`, `predecessor`, `successor` | $O(\log \log U)$ (`XFast` $O(n \log U)$ space; **`YFast` $O(n)$ space**) |

---

## 5. Hash-Based & Probabilistic Containers (`$std::dsa::hash`, `$std::dsa::prob`)

### 5.1 Hash-Based Containers (`$std::dsa::hash`)

| Container | Mechanism & Method Surface | Time / Load Factor |
| :--- | :--- | :--- |
| **`SeparateChainingHashTable[K, V, H]`** | Bucket array of pooled linked chains/lists; **pointer/reference stable across rehashes**. | $\Theta(1)$ avg / $O(n)$ worst |
| **`OpenAddressingHashTable[K, V, Probe]`** | Contiguous table supporting selectable probe policies: `Probe::Linear`, `Probe::Quadratic`, `Probe::DoubleHash`. | $\Theta(1)$ avg cache-local |
| **`RobinHoodHashMap[K, V, H]`** | Probe-distance equalization + early exit + tombstone-free backward-shift deletion (`_MAX_LOAD_FACTOR = 0.75`). | $\Theta(1)$ avg / $O(\log \log n)$ max probe |
| **`CuckooHashTable[K, V, H1, H2]`** | Multi-table (`>= 2` hashes) cuckoo kicking + cycle-triggered rehash/stash. | **$O(1)$ worst-case lookup**; $\le 0.5$ (`2`-table) or $> 0.9$ (`4`-way bucketed) load |
| **`HopscotchHashTable[K, V, H, W]`** | Fixed $W=64$-bit hop bitmap constraining keys within local cache neighborhood. | $O(1)$ lookup at $\approx 0.90$ load; concurrent stripe-friendly |
| **`SwissTable[K, V, H]`** | SIMD 16-byte `ctrl` group metadata (`0x80` EMPTY, `0xFE` DELETED, `0x00..0x7F` H2 tag) matching Abseil / Rust `hashbrown`. | $O(1)$ vectorized probing (`~87.5%` max load) |
| **`ExtendibleHashTable[K, V]`** & **`LinearHashTable[K, V]`** | Dynamic page-directory hash containers for `$tier5_storage` / `$vmem` DB storage splitting overflowing buckets incrementally without full-table stop-the-world stalls. | $O(1)$–$O(2)$ page I/Os |

### 5.2 Probabilistic Containers (`$std::dsa::prob`)

| Container | Guarantees & Key APIs | Complexity & Space |
| :--- | :--- | :--- |
| **`BloomFilter[T]`** | Zero false negatives, tunable FP rate $p$: `with_fpr(n_est, fpr)`, `insert(&T)`, `might_contain(&T)`, `union_with(&Self)` | $O(k)$ ops; bit array |
| **`CountingBloomFilter[T]`** & **`CuckooFilter[T]`** | Approximate set membership supporting **`remove(&T)`**: `insert(&T)`, `might_contain(&T)`, `remove(&T)` | $O(k)$ / $O(1)$; $4$-bit counters or compact cuckoo fingerprints |
| **`CountMinSketch[T]`** | Frequency table estimator ($d \times w$ matrix, $\varepsilon$ error, $\delta$ confidence): `add(&T, delta <- 1u64)`, `estimate(&T) -> uint64`, `merge(&Self)` | $O(d)$ update & min-query |
| **`HyperLogLog[T]`** | Massive cardinality ($\|\text{unique}\|$) estimator using $2^b$ max-leading-zero registers ($b \in [4..18]$): `add(&T)`, `cardinality() -> uint64`, `merge(&Self)` | $\Theta(1)$ update; $\sim 1.04 / \sqrt{m}$ std error |

---

## 6. String, Prefix & Text-Editor Containers (`$std::dsa::string_ds`)

| Container | Structure & Key APIs | Time / Space |
| :--- | :--- | :--- |
| **`PrefixTrie[Char, V]`** | Multi-way character-edge tree: `insert(&str, V)`, `get(&str)`, `starts_with(&str)`, `keys_with_prefix(&str)` | $O(L)$ per op |
| **`RadixTree[V]`** (`PatriciaTrie` / Compact Prefix) | Compressed path-merged trie collapsing unary edge chains: `insert`, `get`, `longest_common_prefix(&str)` | $O(L)$ lookup, compact nodes |
| **`AdaptiveRadixTree[K, V]`** (`ART`) | Adaptive internal nodes (`Node4`, `Node16` SIMD, `Node48`, `Node256`) + path compression: `get`, `insert`, `remove`, `range_scan` | $O(k)$ key bytes; sorted |
| **`TernarySearchTree[Char, V]`** (`TST`) | Node `(lo, eq, hi)` binary-search trie per character: `insert`, `get`, `wildcard_match(&str)`, `near_search(&str, dist)` | $O(L + \log \|\Sigma\|)$ |
| **`SuffixTree`** | Path-compressed suffix trie (Ukkonen online build): `build(&str)`, `contains(&str)`, `count_occurrences(&str)`, `longest_repeated_substr()` | $O(n)$ build; $O(m)$ search |
| **`SuffixArray` (+ `LcpArray`)** | Sorted `Arr[uint32:n]` suffix indices + Kasai LCP array: `build_sais(&[u8])`, `lower_bound(&[u8])`, `lcp(i, j)` | $O(n)$ build; $O(m + \log n)$ query |
| **`SuffixAutomaton` (`DAWG`)** | Minimal DAG recognizing all substrings ($\le 2n - 1$ states): `extend(ch)`, `contains(&str)`, `distinct_substrings_count()` | $O(n)$ build; $O(m)$ check |
| **`Rope`** | Weight-balanced binary tree of string slabs (`Arr[uint8]`): `concat(Rope)`, `split(idx)`, `insert(idx, &str)`, `delete(lo, hi)`, `substr(lo, hi)` | $O(\log n)$ edit/split/concat |
| **`GapBuffer`** | `[prefix | GAP | suffix]` array tracking cursor edits: `move_cursor(pos)`, `insert_char(c)`, `delete_backward(k)` | Amortized $\Theta(1)$ local edit |
| **`PieceTable`** | `(original_buf, append_only_add_buf, piece_descriptors)`: `insert(pos, &str)`, `delete(pos, len)`, `undo()`, `redo()`, `materialize()` | $O(\log P)$ / $O(P)$ pieces |

---

## 7. Spatial & Multidimensional Containers (`$std::dsa::spatial`)

| Container | Strategy & Key APIs | Time / Application |
| :--- | :--- | :--- |
| **`KdTree[T, K]`** *(k-d Tree)* | Cycling/max-variance $K$-Dimensional hyperplane split tree: `build(&[Point[K]])`, `nearest(&Point[K])`, `k_nearest(k)`, `range_box(lo, hi)`, `range_radius(center, r)` | $O(n \log n)$ build; $O(\log n)$ avg low-$K$ query |
| **`QuadTree[T]`** & **`Octree[T]`** | Recursive 4-quadrant (2D Quadtree) & 8-octant (3D Octree) decomposition: `insert(pt, v)`, `query_aabb(box)`, `query_frustum(...)` | Adaptive spatial resolution |
| **`RTree[T]`** *(R-Tree)* & **`RStarTree[T]`** *(R* Tree)* | Balanced MBR hierarchy (R* Tree uses forced reinsertion minimizing area/margin/overlap): `insert(mbr, v)`, `remove`, `intersects(mbr)`, `knn(pt, k)` | $O(\log_B n)$ GIS / Spatial index |
| **`BallTree[T]`** & **`MetricTree`** (`VpTree`, `BkTree`) | Hypersphere partitions (`BallTree`), Vantage-Point metric splits (`VpTree`), Discrete edit-distance rings (`BkTree`): `knn(q, k, dist_fn)`, `within_distance(q, eps)` | Metric spaces & fuzzy edit-distance lookup |
| **`BvhTree[T]`** | Surface Area Heuristic (SAH) Bounding Volume Hierarchy in `$tier2_dram`/`$tier1_vram`: `build_sah(&[Aabb])`, `ray_cast(ray)`, `any_hit(ray)`, `refit()` | $O(\log n)$ ray tracing & broad-phase collision |

---

## 8. Graph, Set-Partition & Sparse Matrix Containers (`$std::dsa::graph_ds`, `$std::dsa::sparse`)

| Container | Internal Storage & Key APIs | Complexities |
| :--- | :--- | :--- |
| **`DisjointSetUnion`** (`DSU`) | Flat $2N$ `parent: &$vmem.uint32`, `rank_or_size: &$vmem.uint32`: `find(x)` (path compression), `union(x, y)` (union by rank/size), `connected(x, y)`, `component_size(x)`, `rollback()` (for rollback DSU) | $O(\alpha(n))$ amort ($\Theta(1)$ practical) |
| **`AdjacencyListGraph[V, E]`** & **`StaticCsrGraph[V, E]`** | Dynamic per-vertex `$list[(V, E)]` or immutable compressed `row_ptr[V+1]`, `col_idx[E]`, `weights[E]`: `neighbors(u)`, `add_edge(u, v, w)`, `freeze_to_csr()` | $O(V + E)$ space; $O(\deg(u))$ scan |
| **`AdjacencyMatrixGraph[V, W]`** | Dense $V \times V$ matrix (or bit-packed rows for transitive closure): `has_edge(u, v)`, `weight(u, v)`, `set_edge(u, v, w)` | $\Theta(1)$ edge check; $O(V^2)$ space |
| **`EdgeListGraph[V, W]`** & **`IncidenceMatrixGraph[V, E]`** | Explicit `(u, v, w)` triple array (`EdgeList`) or $V \times E$ signed incidence matrix (`{-1, 0, +1}`) | $O(E)$ (`EdgeList`), $O(V \cdot E)$ (`Incidence`) |
| **Sparse Matrices:** `CsrMatrix[T]`, `CscMatrix[T]`, `CooMatrix[T]`, `DokMatrix[T]`, `LilMatrix[T]` | **CSR** (`indptr`, `indices`, `data`), **CSC** (`col_ptr`, `row_idx`, `data`), **COO** (`rows`, `cols`, `vals`), **DOK** (`RobinHoodHashMap[(r,c), T]`), **LIL** (`$list[$list[(c, T)]]`): `spmv(vec)`, `transpose()`, `to_csr()`, `to_csc()`, `to_coo()` | $O(\text{nnz})$ memory; zero-copy `COO -> CSR -> CSC` |

---

## 9. Exhaustive C++ STL (C++98–C++26) & Polyglot Parity (`$std::dsa::stl`, `$std::dsa::polyglot`)

### 9.1 Complete C++ STL Container Mapping (`$std::dsa::stl`)

* **Sequence:** `std::array` -> `StlArray[T, N]` (`Arr[T:N]`), `std::vector` -> `StlVector[T]` (`DynamicArray[T]`), `std::deque` -> `StlDeque[T]` (`ChunkedDeque[T]`), `std::list` -> `StlList[T]` (`DoublyLinkedList[T]`), `std::forward_list` -> `StlForwardList[T]` (`SinglyLinkedList[T]`), `std::inplace_vector` *(C++26)* -> `InplaceVector[T, N]` (`$tier0_cache` / stack-inline fixed-cap array with `try_push_back`).
* **Ordered Associative:** `std::set` -> `OrderedSet[K]`, `std::multiset` -> `OrderedMultiSet[K]`, `std::map` -> `OrderedMap[K, V]`, `std::multimap` -> `OrderedMultiMap[K, V]` (all backed by `RedBlackTree` supporting $O(1)$ hinted `insert` and zero-alloc `extract`/`merge`).
* **Unordered Associative:** `std::unordered_set` -> `UnorderedSet[K]`, `std::unordered_multiset` -> `UnorderedMultiSet[K]`, `std::unordered_map` -> `UnorderedMap[K, V]`, `std::unordered_multimap` -> `UnorderedMultiMap[K, V]` (chained hash buckets preserving **pointer/reference stability** across rehashes).
* **Container Adaptors & C++23 Flat Containers:** `std::stack` -> `StackAdaptor[T, Ctr]`, `std::queue` -> `QueueAdaptor[T, Ctr]`, `std::priority_queue` -> `PriorityQueue[T, Ctr, Cmp]`, `std::flat_set` *(C++23)* -> `FlatOrderedSet[K]`, `std::flat_multiset` *(C++23)* -> `FlatOrderedMultiSet[K]`, `std::flat_map` *(C++23)* -> `FlatOrderedMap[K, V]`, `std::flat_multimap` *(C++23)* -> `FlatOrderedMultiMap[K, V]`.
* **Pseudo-Containers, Non-Owning Views & Algebraic Single-Value Types:**
  - `std::basic_string` / `std::string` (SSO string `$str`), `std::bitset<N>` (`BitSet[N]`), `std::vector<bool>` (`PackedBoolVec`), `std::valarray<T>` (`ValArray[T]` slice/stride math vector), `std::span<T>` *(C++20)* & `std::mdspan<T, Ext>` *(C++23)* (`Span[T]`, `MdSpan[T, Rank]`), `std::string_view` *(C++17)* (`StrView`), `std::pair` & `std::tuple` (`$tuple`), `std::optional` (`Option[T]`), `std::variant` (`Variant[Ts...]`), `std::any` *(C++17)* (`AnyBox`).

### 9.2 Python, Java & Rust Polyglot Container Parity (`$std::dsa::polyglot`)

| Language | Exposed Type Aliases & Shims in `$std::dsa::polyglot` |
| :--- | :--- |
| **Python** | **Built-ins:** `PyList`, `PyTuple`, `PyDict` (insertion-ordered compact hash table), `PySet`, `PyFrozenSet`, `PyStr`, `PyBytes`, `PyByteArray`, `PyMemoryView`<br/>**`collections`:** `PyDeque`, `Counter`, `DefaultDict`, `OrderedDict`, `ChainMap`, `NamedTuple`<br/>**`heapq` / `bisect` / `queue` / `array`:** `heapq` functions (`heapify`, `heappush`, `heappop`, `heapreplace`), `bisect` (`bisect_left`, `bisect_right`, `insort`), `SyncQueue` (FIFO), `LifoQueue` (Stack), `SyncPriorityQueue`, `SimpleQueue`, `TypedArray` (`array.array`) |
| **Java** | **List:** `JavaArrayList`, `JavaLinkedList`, `JavaVector`, `JavaStack`, `CopyOnWriteArrayList`<br/>**Queue & Deque:** `ArrayDeque`, `JavaPriorityQueue`, `ConcurrentLinkedQueue`, `LinkedBlockingQueue`, `ArrayBlockingQueue`, `PriorityBlockingQueue`, `DelayQueue`, `SynchronousQueue`<br/>**Set:** `JavaHashSet`, `LinkedHashSet`, `TreeSet`, `EnumSet`, `CopyOnWriteArraySet`, `ConcurrentSkipListSet`<br/>**Map:** `JavaHashMap` (w/ treeified bucket threshold `8`), `LinkedHashMap` (insertion/LRU order), `TreeMap`, `EnumMap`, `WeakHashMap`, `IdentityHashMap`, `ConcurrentHashMap`, `ConcurrentSkipListMap` |
| **Rust** | **Sequences:** `RustVec[T]`, `RustVecDeque[T]`, `RustLinkedList[T]`<br/>**Maps:** `RustHashMap[K, V]` (`SwissTable`), `RustBTreeMap[K, V]` (cache-aware `B=11` B-Tree)<br/>**Sets:** `RustHashSet[T]` (`SwissTable`), `RustBTreeSet[T]`<br/>**Misc:** `RustBinaryHeap[T]` (max-heap) |
