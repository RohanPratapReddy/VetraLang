# VETRA EXHAUSTIVE DSA CONTAINERS & ALGORITHMS CONVENTIONS (`$std::dsa`)

- **NOTE**: This convention specification defines the complete Data Structures and Algorithms (DSA) structural rules, taxonomy, cross-language container equivalences (C++ STL through C++26, Python, Java, Rust), asymptotic time/space complexity & iterator-invalidation contracts, hardware cache/memory selection rules, production-grade `$struct` + `$impl` + `$cls` container architectures, and algorithmic execution standards for **`$std::dsa`** (derived end-to-end from [`dsa.pdf`](../../.dmp/.oth/.docs/dsa.pdf)).
- **NOTE**: All container and algorithm implementations MUST strictly adhere to Vetra's **`$xxx`** conventions:
  - **Rule `R3-1` (Implicit Receiver):** Methods inside `$impl: <Name>` declare **no explicit `self` parameter**; instance fields are accessed through the compiler-injected `$cslf` receiver (see [`struct,classes-and-functions.md`](struct,classes-and-functions.md)).
  - **Canonical Three-Block Composition:** Every container and stateful algorithm cleanly decomposes data layout (`$struct`), method behavior (`$impl`), and instantiable type synthesis (`$cls`).
  - **Square-Bracket Fixed Arrays & Generics:** Fixed/inline arrays use `Arr[dtype:size]` (e.g., `Arr[ElimSlot:64]`, `Arr[uint64:2]`); parameterized types use square brackets (`$list[T]`, `Option[T]`, `Result[T, E]`).
  - **Virtual Memory Ownership (`$vmem`):** Dynamic slabs bind explicitly to `$vmem` tiers (`$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`) via `&$vmem.<dtype>`.
  - **Internal / Engine Sigils:** Top-level Phase-0 engine configuration uses `__dsae_*__` pre-AST dunders ONLY at module top level; traditional dunders (`__xxx__`) inside functions, classes, or structs are strictly forbidden (`$_..._$`, `$_`, `_$` used instead).
  - **Hyper-Async Execution Taxonomy:** Every operation explicitly classifies as `COMPUTE`, `ASYNC` (`*_async` returning `$handle[T]` woken via `$intr` / `$intr_cycle`), or `SYNC-GATE` (engine-owned TLB/page-table or `__pipeline__` atomic gate).

---

## Table of Contents

1. [Exhaustive Theoretical DSA Container Taxonomy & Vetra Layout Rules](#1-exhaustive-theoretical-dsa-container-taxonomy--vetra-layout-rules)
2. [Cross-Language Standard Container Equivalences (C++ / Python / Java / Rust)](#2-cross-language-standard-container-equivalences-c--python--java--rust)
3. [Time & Space Complexities and Iterator / Reference Invalidation Rules](#3-time--space-complexities-and-iterator--reference-invalidation-rules)
4. [Hardware-Aware Decision Guide & Scenario Selection Matrix](#4-hardware-aware-decision-guide--scenario-selection-matrix)
5. [Production-Grade Foundational Container Reference Architectures (`$struct` + `$impl` + `$cls`)](#5-production-grade-foundational-container-reference-architectures-struct--impl--cls)
6. [Exhaustive Algorithmic Taxonomy & Execution Conventions](#6-exhaustive-algorithmic-taxonomy--execution-conventions)

---

## 1. Exhaustive Theoretical DSA Container Taxonomy & Vetra Layout Rules

Every container in `$std::dsa` follows the canonical three-part composition:

```vetra
$struct: <ContainerName>($_dtype, ...params) {
    # Contiguous slab or node descriptors backed by &$vmem.*
}

$impl: <ContainerName> {
    # Pure COMPUTE and ASYNC methods using implicit `$cslf` receiver (no `self` param)
}

$cls: <ContainerName>(*args, **kwargs) {
    $struct: <ContainerName>($_dtype, ...params);
    $impl:   <ContainerName>;
}
```

### 1.1 Linear (Sequential) Containers

| Theoretical Container | Vetra Type / Canonical Binding | Underlying Structure & Layout Rule | Core Complexity |
| :--- | :--- | :--- | :--- |
| **Static Array** | `Arr[T:N]` / `StaticArray[T, N]` | Fixed-size contiguous block inline on stack or pinned `$tier0_cache`/`$tier2_dram`; `0` heap metadata overhead. | $O(1)$ random index |
| **Dynamic Array (Resizable Array / Vector)** | `$list[T]` / `DynamicArray[T]` | Contiguous resizable slab (`data_ptr`, `size`, `capacity`); geometric $2\times$ expansion, shrink when `0 < size <= capacity / 4` (floor `8`). | $O(1)$ random access; $O(1)$ amortized append |
| **Singly Linked List** | `ForwardList[T]` | Forward-only chain (`next` pointer `8 B` overhead/node) allocated from slab/node pool. | $O(1)$ head insert/erase; $O(n)$ forward scan |
| **Doubly Linked List** | `$linked_list[T]` / `DoublyLinkedList[T]` | Circular sentinel `NodeBase` (`prev`, `next`, `16 B` overhead/node) avoiding dummy `T` construction. | $O(1)$ head/tail & iterator/node splice/unlink; $O(n)$ linear scan |
| **Circular Linked List** | `CircularLinkedList[T]` | Singly or doubly linked ring where tail `next` links directly to head node (`tail` cursor optional for $O(1)$ push_back). | $O(1)$ rotation / boundary advance |
| **Unrolled Linked List** | `UnrolledLinkedList[T, B]` | Linked nodes each packing a small contiguous `Arr[T:B]` block sized to CPU cache lines (`64 B`–`256 B`). | Amortized $O(n / B)$ cache-friendly scan; fewer allocations |
| **Skip List** | `SkipList[K, V, MAX_LVL]` | Probabilistic multi-layered sorted linked list using forward tower `Arr[NodePtr:lvl]` per node. | $O(\log n)$ expected search, insert, delete |
| **XOR Linked List** | `XorLinkedList[T]` | Memory-efficient doubly linked list storing bitwise `prev_addr ^ next_addr` in a single `uintptr` link field per node (`1x` pointer overhead). | $O(1)$ boundary/adjacent traversal given `(prev, curr)` pair |

### 1.2 Restricted-Access (Adapter) Containers

| Theoretical Container | Vetra Type / Canonical Binding | Constraint & Backing Strategy | Core Complexity |
| :--- | :--- | :--- | :--- |
| **Stack (LIFO)** | `$stack[T]` (`Stack[T, $_mode]`) | Last-In, First-Out at top cursor; see [`stack-container-and-operations.md`](stack-container-and-operations.md). Modes: `local`, `fixed`, `mpmc`, `arena_mark`. | $O(1)$ push / pop / top-peek |
| **Queue (FIFO)** | `$queue[T]` (`Queue[T]`) | First-In, First-Out wrapping chunked deque or contiguous ring buffer. | $O(1)$ enqueue (rear) / dequeue (front) |
| **Double-Ended Queue (Deque)** | `$deque[T]` (`ChunkedDeque[T]`) | Generalized queue over block map + fixed-size blocks (or growable ring buffer) supporting $O(1)$ insertion/removal at both ends without invalidating element pointers on end-growth. | $O(1)$ amortized push/pop front & back |
| **Input- / Output-Restricted Deque** | `InputRestrictedDeque[T]`, `OutputRestrictedDeque[T]` | Specialized deque constraining either insertions to one end (`Output` allowed at both ends) or deletions to one end (`Input` allowed at both ends). | $O(1)$ permitted end ops |
| **Circular Buffer (Ring Buffer)** | `RingBuffer[T, N]` (`$chan_ring`) | Fixed-capacity array indexed modulo $N$ via head/tail cursors (`& (N - 1)` when power-of-two); zero heap allocation for lock-free SPSC / streaming pipelines. | Exact $O(1)$ enqueue / dequeue |
| **Priority Queue** | `PriorityQueue[T, Cmp]` | Adapter over `BinaryHeap` / `DAryHeap` extracting extremal priority key first. | $O(1)$ peek; $O(\log n)$ push / pop |
| **Monotonic Stack & Monotonic Queue** | `MonotonicStack[T, Cmp]`, `MonotonicQueue[T, Cmp]` | Restricted adapters maintaining strict monotonic order invariant (popping dominated elements upon push) for $O(n)$ Next-Greater-Element, Histogram, and Sliding-Window Extrema queries. | Amortized $O(1)$ push; $O(1)$ window extremum |

### 1.3 Tree-Based & Hierarchical Containers

| Theoretical Container | Vetra Type | Invariant / Structural Contract | Core Complexity |
| :--- | :--- | :--- | :--- |
| **Binary Tree** | `BinaryTree[T]` | Unordered hierarchical node structure (`left`, `right`, optional `parent`). | $O(n)$ traversals |
| **Binary Search Tree (BST)** | `BinarySearchTree[K, V]` | Ordered left-subtree $< \text{parent} <$ right-subtree property without balancing. | $O(h)$ search / insert / delete |
| **AVL Tree** | `AvlTree[K, V]` | Strictly height-balanced BST maintaining $|h_L - h_R| \le 1$ per node. | Strict $O(\log n)$ search / insert / delete |
| **Red-Black Tree** | `RedBlackTree[K, V]` | Self-balancing BST with 1-bit Red/Black color maintaining black-height equality and no adjacent Red nodes. | $O(\log n)$ worst-case; $O(1)$ amortized hint-insert & iterator erase |
| **Splay Tree** | `SplayTree[K, V]` | Self-adjusting BST splaying recently accessed nodes to root via Zig/Zig-Zig/Zig-Zag rotations. | $O(\log n)$ amortized; working-set optimality |
| **Treap (Tree + Heap) & Implicit Treap** | `Treap[K, V]`, `ImplicitTreap[T]` | Randomized BST key + random max-heap priority (or subtree-size implicit index key for sequence ropes). | $O(\log n)$ expected split / merge / range reverse |
| **Scapegoat Tree** | `ScapegoatTree[K, V]` | Weight-balanced ($\alpha$-weight-balanced) BST rebuilding unbalanced subtrees in-place with zero per-node height/color metadata. | $O(\log n)$ amortized insert/delete; $O(\log n)$ worst search |
| **B-Tree** | `BTree[K, V, B]` | Multi-way balanced search tree with fanout $B$ tuned to `$vmem` cache lines / disk blocks. | $O(\log_B n)$ |
| **B+ Tree** | `BPlusTree[K, V, B]` | Internal routing keys only; all values reside in doubly-linked leaf nodes for sequential SIMD range scans. | $O(\log_B n + k)$ range scan |
| **B\* Tree** | `BStarTree[K, V, B]` | High-utilization B-Tree redistributing keys with siblings before splitting (`>= 2/3` full invariant). | $O(\log_B n)$, $\ge 66.7\%$ space utilization |
| **2-3 Tree & 2-3-4 Tree** | `TwoThreeTree[K, V]`, `TwoThreeFourTree[K, V]` | Perfectly balanced multi-way search trees (isomorphic to Red-Black Trees). | $O(\log n)$ worst-case |
| **Segment Tree** | `SegmentTree[T, Monoid]` | Binary interval tree storing monoid aggregates over array segments, supporting lazy tag propagation. | $O(\log n)$ range query & point/range update |
| **Fenwick Tree (Binary Indexed Tree / BIT)** | `FenwickTree[T]` | Compact flat array indexed via lowest-set-bit `i & -i` for prefix aggregates and point deltas (`1D` / `2D`). | $O(\log n)$ query & update; exact $O(n)$ array footprint |
| **Interval Tree** | `IntervalTree[K, V]` | Augmented Red-Black/AVL BST keyed by interval low endpoint storing `subtree_max_high` for overlap queries. | $O(\log n + k)$ stabbing / interval intersection |
| **Range Tree** | `RangeTree[K, D]` | Multi-level balanced BST supporting orthogonal range reporting/counting across $d$ dimensions. | $O(\log^d n + k)$ ($O(\log^{d-1} n + k)$ w/ fractional cascading) |
| **Order Statistic Tree** | `OrderStatisticTree[K, V]` | Balanced BST augmented with subtree `size` field supporting `select(k)` ($k$-th smallest) and `rank(key)`. | $O(\log n)$ `select`, `rank`, insert, delete |
| **Cartesian Tree** | `CartesianTree[T]` | Unique binary tree derived from sequence satisfying heap-order on values and in-order traversal on original indices. | $O(n)$ stack construction; bridges RMQ & LCA |
| **Wavelet Tree** | `WaveletTree[Sigma]` | Succinct bitvector tree recursively partitioning alphabet $\Sigma$ to answer range quantile (`kth_smallest`), `rank`, and range frequency queries. | $O(\log |\Sigma|)$ query; $O(n \log |\Sigma|)$ bits |
| **Merkle Tree (Hash Tree)** | `MerkleTree[HashFn]` | Authenticated tree storing leaf data hashes and internal parent hashes of child digests for cryptographic inclusion proofs. | $O(\log n)$ proof size & verification |

### 1.4 Heap Containers

| Theoretical Container | Vetra Type | Ordering / Merge Mechanism | Core Complexity |
| :--- | :--- | :--- | :--- |
| **Binary Heap (Min-Heap / Max-Heap)** | `BinaryHeap[T, Cmp]` | Complete binary tree packed contiguously (`parent = (i - 1) >> 1`, `left = (i << 1) + 1`) with Floyd bottom-up heapify. | $O(n)$ build; $O(1)$ peek; $O(\log n)$ push/pop/replace |
| **$d$-ary Heap** | `DAryHeap[T, D, Cmp]` | Complete $d$-way tree reducing tree depth to $\log_d n$ and maximizing cache-line fill per parent-child hop. | $O(\log_d n)$ sift-up; $O(d \log_d n)$ sift-down |
| **Binomial Heap** | `BinomialHeap[T, Cmp]` | Forest of heap-ordered binomial trees $B_k$ enabling carry-addition heap union. | $O(\log n)$ merge (union) & extract-min |
| **Fibonacci Heap** | `FibonacciHeap[T, Cmp]` | Lazy forest of heap-ordered trees with cascading cuts and marked nodes. | $O(1)$ amortized insert, merge, decrease-key; $O(\log n)$ amortized extract-min |
| **Pairing Heap** | `PairingHeap[T, Cmp]` | Multi-way heap tree with two-pass right-to-left sibling linking on extract-min; lowest constant-factor pointer heap. | $O(1)$ insert/merge/find-min; $O(\log n)$ amortized delete-min; $o(\log n)$ decrease-key |
| **Leftist Heap & Skew Heap** | `LeftistHeap[T, Cmp]`, `SkewHeap[T, Cmp]` | Pointer-based mergeable heaps maintaining short right spine via rank (`null_path_len` in Leftist) or unconditional recursive right/left swap (`Skew`). | $O(\log n)$ worst-case (Leftist) / amortized (Skew) merge |
| **Min-Max Heap & Deap** | `MinMaxHeap[T, Cmp]`, `Deap[T, Cmp]` | Array-backed double-ended priority queue with alternating min/max even-odd levels (`MinMaxHeap`) or left-min/right-max twin subheaps (`Deap`). | $O(1)$ peek-min & peek-max; $O(\log n)$ remove-min & remove-max |
| **Soft Heap** | `SoftHeap[T, Eps]` | Approximate priority queue allowing at most $\varepsilon N$ inserted keys to become intentionally corrupted (elevated key) to bypass $\Omega(\log n)$ comparison lower bound. | $O(1)$ amortized insert, merge, corrupt-extract (for constant $\varepsilon$) |
| **van Emde Boas (vEB) Tree** | `VanEmdeBoasTree[U]` | Recursive $\sqrt{U}$-cluster universe decomposition over bounded integer keys $[0, U - 1]$. | $O(\log \log U)$ insert, delete, successor, predecessor |
| **X-Fast Trie & Y-Fast Trie** | `XFastTrie[U]`, `YFastTrie[U]` | Bitwise binary prefix trie + level hash tables (`X-Fast`) or balanced-BST representative bucketing (`Y-Fast`, splitting at size $\Theta(\log U)$). | $O(\log \log U)$ predecessor/successor in $O(n)$ space (`Y-Fast`) |

### 1.5 Hash-Based & Probabilistic Containers

| Theoretical Container | Vetra Type | Probing / Sketch Strategy | Core Complexity & Space |
| :--- | :--- | :--- | :--- |
| **Hash Table (Separate Chaining)** | `SeparateChainingHashTable[K, V, H]` | Bucket array with intrusively chained lists/vectors per slot; guarantees reference/pointer stability across rehashes. | $O(1)$ avg / $O(n)$ worst |
| **Hash Table (Open Addressing)** | `OpenAddressingHashTable[K, V, Probe]` | Contiguous slot array using configurable probe sequences: **Linear Probing**, **Quadratic Probing**, or **Double Hashing**. | $O(1)$ avg cache-local probe |
| **Robin Hood Hash Table** | `RobinHoodHashMap[K, V, H]` | Open-addressed linear probing swapping entries when `existing.dist < curr_dist`, enabling early exit (`curr_dist > slot.dist`) and **tombstone-free backward-shift deletion**. | $O(1)$ avg lookup, $O(\log \log n)$ expected max probe length |
| **Cuckoo Hash Table** | `CuckooHashTable[K, V, H1, H2]` | Two or more independent hash functions/tables kicking conflicting residents to alternate candidate slots. | **$O(1)$ worst-case lookup**; $O(1)$ amortized insert |
| **Hopscotch Hash Table** | `HopscotchHashTable[K, V, H, W]` | Constrains colliding items within a fixed $W$-slot neighborhood bitmap (`32`/`64` bits) around their home bucket for high concurrency & L1 locality. | $O(1)$ worst/avg lookup with high load factors ($\approx 0.90$) |
| **Swiss Table (Abseil / Rust HashBrown)** | `SwissTable[K, V, H]` | Open-addressed table storing 1-byte `ctrl` H2-fingerprint metadata per slot aligned to 16-byte SSE2/NEON control groups for parallel SIMD tag matching. | $O(1)$ SIMD group probe (16 slots/instruction) |
| **Extendible & Linear Hash Tables** | `ExtendibleHashTable[K, V]`, `LinearHashTable[K, V]` | Disk/`$vmem`-page-oriented hash tables splitting overflowing buckets incrementally via global/local directory depth (`Extendible`) or round-robin split pointer (`Linear`). | Bounded 1–2 page I/Os per lookup without global rehash freeze |
| **Bloom Filter** | `BloomFilter[T]` | Compact bit-array indexed by $k$ hashes testing set membership: zero false negatives, tunable false-positive rate $p \approx (1 - e^{-kn/m})^k$. | $O(k)$ insert/test; bit-level space |
| **Counting Bloom Filter & Cuckoo Filter** | `CountingBloomFilter[T]`, `CuckooFilter[T]` | Adds reference counters per bucket (`Counting`) or compact stored fingerprints in cuckoo buckets (`Cuckoo`) to support safe element **deletion**. | $O(k)$ / $O(1)$ insert, lookup, delete |
| **Count-Min Sketch** | `CountMinSketch[T]` | $d \times w$ frequency matrix of counter lanes returning $\min_i \text{count}[i, h_i(x)]$ point-frequency overestimates in sublinear streaming space. | $O(d)$ update & estimate |
| **HyperLogLog** | `HyperLogLog[T]` | Stochastic register array tracking maximum leading-zero run lengths + harmonic mean bias correction for massive cardinality ($|\text{unique}|$) estimation. | $O(1)$ add & merge; kilobyte footprint for billions of keys |

### 1.6 String & Prefix Containers

| Theoretical Container | Vetra Type | Structural Invariant & Advantage | Core Complexity |
| :--- | :--- | :--- | :--- |
| **Trie (Prefix Tree)** | `PrefixTrie[Char, V]` | Edge-per-character tree supporting prefix enumeration and autocomplete. | $O(L)$ lookup/insert ($L$ = string length) |
| **Radix Tree (Patricia Trie / Compact Prefix Tree)** | `RadixTree[V]` | Path-compressed trie collapsing non-branching single-child chains into labeled multi-byte edges. | $O(L)$ lookup, reduced pointer count |
| **Adaptive Radix Tree (ART)** | `AdaptiveRadixTree[K, V]` | Cache-friendly compressed radix trie dynamically selecting internal node layouts (`Node4`, `Node16`, `Node48`, `Node256`) based on active child fanout. | $O(k)$ bytes, zero hash collisions, SIMD `Node16` scan |
| **Ternary Search Tree (TST)** | `TernarySearchTree[Char, V]` | Space-efficient BST-per-character trie where each node links `(lo, eq, hi)` rather than $|\Sigma|$ child pointers. | $O(L + \log |\Sigma|)$ |
| **Suffix Tree** | `SuffixTree` | Path-compressed trie containing all $n$ suffixes of a string (built online via Ukkonen's algorithm). | $O(n)$ build; $O(m)$ exact substring match |
| **Suffix Array (+ LCP Array)** | `SuffixArray` | Sorted `Arr[uint32:n]` of all suffix start offsets paired with Kasai Longest Common Prefix array; $4\text{–}10\times$ smaller than a Suffix Tree. | $O(n)$ SA-IS / $O(n \log n)$ build; $O(m \log n)$ / $O(m + \log n)$ search |
| **Suffix Automaton (DAWG)** | `SuffixAutomaton` | Minimal Deterministic Acyclic Finite Automaton recognizing every substring of $S$ in $\le 2n - 1$ states and $\le 3n - 4$ transitions. | $O(n)$ online construction; $O(m)$ substring membership |
| **Rope** | `Rope` | Balanced binary tree of immutable leaf string chunks (`Arr[uint8]`) tracking subtree byte/char weights. | $O(\log n)$ concat, split, insert, substring edit on gigabyte texts |
| **Gap Buffer** | `GapBuffer` | Dynamic contiguous byte buffer embedding a single movable cursor gap (`[prefix | GAP | suffix]`). | Amortized $O(1)$ local cursor insert/delete |
| **Piece Table** | `PieceTable` | Editor descriptor sequence referencing immutable `original` buffer + append-only `add` buffer slots `(buf_id, offset, len)`. | $O(1)$ append edit; trivial lossless undo/redo |

### 1.7 Spatial & Multidimensional Containers

| Theoretical Container | Vetra Type | Space-Partitioning Strategy | Core Complexity |
| :--- | :--- | :--- | :--- |
| **$k$-d Tree** | `KdTree[T, K]` | Recursive binary space-partitioning hyperplane tree cycling coordinate axes $(d \bmod K)$ or max-spread axis. | $O(n \log n)$ build; $O(\log n)$ avg NN/range query |
| **Quadtree & Octree** | `QuadTree[T]`, `Octree[T]` | Uniform recursive spatial subdivision into 4 quadrants (2D) or 8 octants (3D). | Depth proportional to geometric resolution |
| **R-Tree & R\* Tree** | `RTree[T]`, `RStarTree[T]` | Disk/`$vmem`-paged balanced hierarchy of Minimum Bounding Rectangles (MBRs); R\* optimizes overlap/margin/area via forced reinsertion. | $O(\log_B n)$ page spatial query |
| **Ball Tree & Metric Tree (`VP-Tree`, `BK-Tree`)** | `BallTree[T]`, `VpTree[T]`, `BkTree[T]` | Nested hyperspheres (`BallTree`, `VP-Tree` vantage-point balls) and discrete edit-distance edge buckets (`BK-Tree`) relying solely on metric triangle inequality. | Sublinear pruning in high dimensions & Levenshtein metric spaces |
| **BVH (Bounding Volume Hierarchy)** | `BvhTree[T]` | AABB/OBB hierarchy over geometric primitives ordered via Surface Area Heuristic (SAH) for SIMD/GPU ray tracing & collision culling. | $O(\log n)$ expected ray intersection |

### 1.8 Graph, Set-Partition & Sparse Matrix Containers

| Theoretical Container | Vetra Type | Physical Memory Representation | Core Complexity |
| :--- | :--- | :--- | :--- |
| **Disjoint-Set / Union-Find (DSU)** | `DisjointSetUnion` (`$parent`, `$rank_or_size`) | Flat $2N$ integer arrays using iterative/path-halving path compression + union by rank/size. | $O(\alpha(n))$ amortized find & union |
| **Adjacency List (Dynamic & Static CSR)** | `AdjacencyListGraph[V, E]`, `StaticCsrGraph[V, E]` | Vertex vector of edge lists (mutable) or compressed flat `row_ptr[V+1]` + `col_idx[E]` (CSR, cache-optimal read). | $O(V + E)$ space; $O(\deg(v))$ neighbor iteration |
| **Adjacency Matrix** | `AdjacencyMatrixGraph[V, W]` | Contiguous $V \times V$ matrix (or bit-packed bitset matrix for unweighted dense graphs). | $O(1)$ edge existence; $O(V^2)$ space |
| **Edge List & Incidence Matrix** | `EdgeListGraph[V, W]`, `IncidenceMatrixGraph[V, E]` | Explicit flat array of `(u, v, w)` tuples (`Kruskal`) or $V \times E$ vertex-edge incidence matrix (`{-1, 0, +1}`). | $O(E)$ Edge List; $O(V \cdot E)$ Incidence Matrix |
| **Sparse Matrix Containers** | `CsrMatrix[T]`, `CscMatrix[T]`, `CooMatrix[T]`, `DokMatrix[T]`, `LilMatrix[T]` | **CSR** (Compressed Sparse Row: fast row slicing & SpMV), **CSC** (Compressed Sparse Column: fast column slice & solver factorization), **COO** (Coordinate triples `(r, c, val)`: fast incremental append), **DOK** (Dictionary of Keys: $O(1)$ random point insertion), **LIL** (List of Lists: incremental row construction). | $O(\text{nnz})$ storage instead of $O(R \cdot C)$ |

---

## 2. Cross-Language Standard Container Equivalences (C++ / Python / Java / Rust)

### 2.1 Exhaustive C++ STL Containers (C++98 through C++26)

| Category | C++ STL Container | Header | Underlying Structure | Typical Access / Search | Vetra `$std::dsa` Equivalent |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Sequence** | `std::array<T, N>` | `<array>` | Fixed-size static contiguous array | $O(1)$ random access | `Arr[T:N]` / `StaticArray[T, N]` |
| **Sequence** | `std::vector<T>` | `<vector>` | Dynamic contiguous array | $O(1)$ random access | `$list[T]` / `DynamicArray[T]` |
| **Sequence** | `std::deque<T>` | `<deque>` | Array of fixed-size memory blocks | $O(1)$ random access | `$deque[T]` / `ChunkedDeque[T]` |
| **Sequence** | `std::list<T>` | `<list>` | Doubly linked list | $O(n)$ linear scan | `$linked_list[T]` / `DoublyLinkedList[T]` |
| **Sequence** | `std::forward_list<T>` | `<forward_list>` | Singly linked list | $O(n)$ forward scan | `ForwardList[T]` |
| **Sequence** | `std::inplace_vector<T, N>` *(C++26)* | `<inplace_vector>` | Fixed-capacity inline contiguous array | $O(1)$ random access | `InplaceVector[T, N]` |
| **Ordered Associative** | `std::set<K>` | `<set>` | Red-Black Tree (unique keys) | $O(\log n)$ | `OrderedSet[K]` (`RedBlackTree`) |
| **Ordered Associative** | `std::multiset<K>` | `<set>` | Red-Black Tree (duplicate keys) | $O(\log n)$ | `OrderedMultiSet[K]` |
| **Ordered Associative** | `std::map<K, V>` | `<map>` | Red-Black Tree (unique key-value) | $O(\log n)$ | `OrderedMap[K, V]` |
| **Ordered Associative** | `std::multimap<K, V>` | `<map>` | Red-Black Tree (duplicate key-value) | $O(\log n)$ | `OrderedMultiMap[K, V]` |
| **Unordered Associative** | `std::unordered_set<K>` | `<unordered_set>` | Chained Hash Table (unique keys) | $O(1)$ avg, $O(n)$ worst | `UnorderedSet[K]` / `SeparateChainingHashTable` |
| **Unordered Associative** | `std::unordered_multiset<K>` | `<unordered_set>` | Chained Hash Table (duplicate keys) | $O(1)$ avg, $O(n)$ worst | `UnorderedMultiSet[K]` |
| **Unordered Associative** | `std::unordered_map<K, V>` | `<unordered_map>` | Chained Hash Table (unique key-value) | $O(1)$ avg, $O(n)$ worst | `UnorderedMap[K, V]` / `$dict[K, V]` |
| **Unordered Associative** | `std::unordered_multimap<K, V>` | `<unordered_map>` | Chained Hash Table (duplicate key-value) | $O(1)$ avg, $O(n)$ worst | `UnorderedMultiMap[K, V]` |
| **Container Adaptor** | `std::stack<T>` | `<stack>` | Wraps deque (default), vector, or list | $O(1)$ top only | `$stack[T]` / `StackAdaptor[T, Ctr]` |
| **Container Adaptor** | `std::queue<T>` | `<queue>` | Wraps deque (default) or list | $O(1)$ front/back only | `$queue[T]` / `QueueAdaptor[T, Ctr]` |
| **Container Adaptor** | `std::priority_queue<T>` | `<queue>` | Binary heap over vector (default) or deque | $O(1)$ top, $O(\log n)$ push/pop | `PriorityQueue[T, Ctr, Cmp]` |
| **Container Adaptor** | `std::flat_set<K>` *(C++23)* | `<flat_set>` | Sorted contiguous vector (unique keys) | $O(\log n)$ binary search | `FlatOrderedSet[K]` |
| **Container Adaptor** | `std::flat_multiset<K>` *(C++23)* | `<flat_set>` | Sorted contiguous vector (duplicate keys) | $O(\log n)$ binary search | `FlatOrderedMultiSet[K]` |
| **Container Adaptor** | `std::flat_map<K, V>` *(C++23)* | `<flat_map>` | Two sorted contiguous vectors (keys, values) | $O(\log n)$ binary search | `FlatOrderedMap[K, V]` |
| **Container Adaptor** | `std::flat_multimap<K, V>` *(C++23)* | `<flat_map>` | Two sorted contiguous vectors (duplicate keys) | $O(\log n)$ binary search | `FlatOrderedMultiMap[K, V]` |

#### C++ Pseudo-Containers, Non-Owning Views & Algebraic Single-Value Containers

| C++ Construct | Architecture & Purpose | Vetra Mapping |
| :--- | :--- | :--- |
| `std::basic_string` / `std::string` | Contiguous character sequence supporting Short String Optimization (SSO) | `$str($_char_dtype)` ([`string-dtype-and-operations.md`](string-dtype-and-operations.md)) |
| `std::bitset<N>` | Fixed-size sequence of $N$ bits supporting compact bitwise word operations | `BitSet[N]` |
| `std::vector<bool>` | Space-optimized specialization packing booleans as individual bits | `PackedBoolVec` (explicit name; `$list[bool]` may bit-pack in `$vmem`) |
| `std::valarray<T>` | Numeric array container optimized for element-wise math and strided slice operations | `ValArray[T]` / `$vec[T]` |
| `std::span<T, E>` *(C++20)* & `std::mdspan<T, Ext>` *(C++23)* | Non-owning 1D and multidimensional views over contiguous/strided memory sequences | `Span[T]`, `MdSpan[T, Rank]` (`&[$dtype]`) |
| `std::string_view` *(C++17)* | Non-owning read-only reference `(ptr, byte_len)` to contiguous characters | `StrView` (`&$str`) |
| `std::pair<A, B>` & `std::tuple<Ts...>` | Heterogeneous fixed-size compile-time product containers (`2` or $N$ elements) | `$tuple[A, B]` / `$tuple[Ts...]` |
| `std::optional<T>`, `std::variant<Ts...>`, `std::any` *(C++17)* | Single-value algebraic containers: nullable, sum-type tagged union, or type-erased box | `Option[T]`, `Variant[Ts...]`, `AnyBox` |

### 2.2 Python, Java, and Rust Container Parity Table

| Ecosystem | Module / Package | Containers Covered in `$std::dsa::polyglot` |
| :--- | :--- | :--- |
| **Python Built-ins** | `builtins` | `list` (dynamic pointer array), `tuple` (immutable fixed array), `dict` (insertion-ordered compact hash table), `set` & `frozenset` (open-addressing hash sets), `str`, `bytes`, `bytearray`, `memoryview` |
| **Python `collections`** | `collections` | `deque` (doubly linked block queue), `Counter` (multiset hash map), `defaultdict` (auto-initializing dict), `OrderedDict` (doubly linked dict), `ChainMap` (multi-dict view), `namedtuple` |
| **Python `heapq` / `bisect` / `queue` / `array`** | stdlib | `heapq` (min-heap ops on list), `bisect` (binary search on list), `queue.Queue` (FIFO), `LifoQueue` (Stack), `PriorityQueue`, `SimpleQueue`, `array.array` (compact typed C-style contiguous array) |
| **Java `java.util` & `java.util.concurrent`** | Collections Framework | **Lists:** `ArrayList`, `LinkedList`, `Vector`, `Stack`, `CopyOnWriteArrayList`<br/>**Queues/Deques:** `ArrayDeque`, `PriorityQueue`, `ConcurrentLinkedQueue`, `LinkedBlockingQueue`, `ArrayBlockingQueue`, `PriorityBlockingQueue`, `DelayQueue`, `SynchronousQueue`<br/>**Sets:** `HashSet`, `LinkedHashSet`, `TreeSet`, `EnumSet`, `CopyOnWriteArraySet`, `ConcurrentSkipListSet`<br/>**Maps:** `HashMap` (treeified bins), `LinkedHashMap` (insertion/LRU order), `TreeMap`, `EnumMap`, `WeakHashMap`, `IdentityHashMap`, `ConcurrentHashMap`, `ConcurrentSkipListMap` |
| **Rust `std::collections`** | `alloc` / `std` | **Sequences:** `Vec<T>`, `VecDeque<T>`, `LinkedList<T>`<br/>**Maps:** `HashMap<K, V>` (SwissTable), `BTreeMap<K, V>`<br/>**Sets:** `HashSet<T>` (SwissTable), `BTreeSet<T>`<br/>**Misc:** `BinaryHeap<T>` (max-heap priority queue) |

---

## 3. Time & Space Complexities and Iterator / Reference Invalidation Rules

### 3.1 Sequence Containers

| Container | Access (`[]` / `at`) | Front Insert / Erase | Back Insert / Erase | Middle Insert / Erase | Space Overhead |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `StaticArray[T, N]` (`std::array`) | $\Theta(1)$ | N/A | N/A | N/A | `0 bytes` (stack/inline) |
| `InplaceVector[T, N]` (`std::inplace_vector`) | $\Theta(1)$ | $\Theta(n)$ | $\Theta(1)$ | $\Theta(n)$ | $\Theta(1)$ size counter |
| `DynamicArray[T]` / `$list[T]` (`std::vector`) | $\Theta(1)$ | $\Theta(n)$ | $\Theta(1)$ amort, $O(n)$ worst | $\Theta(n)$ | `3 pointers (24B)` + slack capacity |
| `ChunkedDeque[T]` (`std::deque`) | $\Theta(1)$ | $\Theta(1)$ amort | $\Theta(1)$ amort | $O(\min(i, n - i))$ | Map array + block pointers |
| `DoublyLinkedList[T]` (`std::list`) | $\Theta(n)$ | $\Theta(1)$ | $\Theta(1)$ | $\Theta(1)$ at iterator | `2 pointers (16B)` per node |
| `ForwardList[T]` (`std::forward_list`) | $\Theta(n)$ | $\Theta(1)$ | $\Theta(n)$ (no tail ptr) | $\Theta(1)$ after iterator | `1 pointer (8B)` per node |

* **Search Complexity (`find` vs `binary_search`):** Unsorted linear scan is $O(n)$ average and worst-case across all sequence containers ($O(1)$ best-case at index `0`). Sorted binary search runs in $O(\log n)$ on random-access containers (`StaticArray`, `InplaceVector`, `DynamicArray`, `ChunkedDeque`).
* **Iterator & Reference Invalidation Guarantees:**
  1. **`DynamicArray[T]` (`std::vector`):** Reallocation (`size == capacity`) invalidates **all** iterators, pointers, and references. Insertion/erasure without reallocation invalidates only iterators/references at or after the modification index.
  2. **`ChunkedDeque[T]` (`std::deque`):** Insertion at either front or back invalidates **all iterators**, but **never invalidates pointers or references** to existing elements. Middle insert/erase invalidates all iterators, pointers, and references.
  3. **`DoublyLinkedList[T]` & `ForwardList[T]`:** Insertion and splicing **never** invalidate any iterators or references. Erasure invalidates only iterators and references pointing directly to the erased node.

### 3.2 Ordered Associative Containers (Red-Black Trees)

| Container | Search (`find` / `count`) | Insert (`insert` / `emplace`) | Erase (by Key) | Erase (by Iterator) | Space Overhead (per Node) |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `OrderedSet[K]` (`std::set`) | $O(\log n)$ | $O(\log n)$ | $O(\log n)$ | $\Theta(1)$ amort | `3 pointers + color (28–32B)` |
| `OrderedMultiSet[K]` (`std::multiset`) | $O(\log n + c)$ | $O(\log n)$ | $O(\log n + c)$ | $\Theta(1)$ amort | `3 pointers + color (28–32B)` |
| `OrderedMap[K, V]` (`std::map`) | $O(\log n)$ | $O(\log n)$ | $O(\log n)$ | $\Theta(1)$ amort | `3 pointers + color (28–32B)` |
| `OrderedMultiMap[K, V]` (`std::multimap`) | $O(\log n + c)$ | $O(\log n)$ | $O(\log n + c)$ | $\Theta(1)$ amort | `3 pointers + color (28–32B)` |

* $c$ denotes matching duplicate key count.
* **Hinted Insertion & Zero-Allocation Node Splicing:** Supplying an accurate iterator hint `insert(hint, val)` runs in **$\Theta(1)$ amortized time** when the element lands immediately adjacent to `hint`. Node handle operations `extract(key_or_it)` and `merge(other)` transfer nodes across compatible ordered trees with **zero `$vmem` allocations or element moves**.

### 3.3 Unordered Associative Containers (Chained Hash Tables)

| Container | Search (Avg / Worst) | Insert (Avg / Worst) | Erase by Key (Avg / Worst) | Erase by Iterator | Space Overhead |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `UnorderedSet[K]` | $\Theta(1)$ / $O(n)$ | $\Theta(1)$ / $O(n)$ | $\Theta(1)$ / $O(n)$ | $\Theta(1)$ | Bucket array + `8–16B / node` |
| `UnorderedMultiSet[K]` | $\Theta(c)$ / $O(n)$ | $\Theta(1)$ / $O(n)$ | $\Theta(c)$ / $O(n)$ | $\Theta(1)$ | Bucket array + `8–16B / node` |
| `UnorderedMap[K, V]` | $\Theta(1)$ / $O(n)$ | $\Theta(1)$ / $O(n)$ | $\Theta(1)$ / $O(n)$ | $\Theta(1)$ | Bucket array + `8–16B / node` |
| `UnorderedMultiMap[K, V]` | $\Theta(c)$ / $O(n)$ | $\Theta(1)$ / $O(n)$ | $\Theta(c)$ / $O(n)$ | $\Theta(1)$ | Bucket array + `8–16B / node` |

* **Worst-Case Trigger:** $O(n)$ degradation occurs on rehashing (`load_factor > max_load_factor`) or when adversarial inputs collide into a single bucket.
* **Rehash Invalidation Contract:** Rehashing invalidates **all iterators**, whereas pointers and references to elements inside chained `Unordered*` / `SeparateChainingHashTable` containers **never invalidate** across rehashes or insertions. (By contrast, open-addressed `SwissTable` / `RobinHoodHashMap` invalidate references upon rehash or Robin-Hood/backward-shift slot displacement.)

### 3.4 Container Adaptors & Flat Associative Containers

| Adaptor / Flat Container | Peek / Lookup | Insert (`push` / `insert`) | Remove (`pop` / `erase`) | Bulk Construction ($n$) | Space Overhead |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `$stack[T]` / `StackAdaptor[T]` | $\Theta(1)$ (top) | $\Theta(1)$ amort | $\Theta(1)$ | $\Theta(n)$ | Underlying deque/vector |
| `$queue[T]` / `QueueAdaptor[T]` | $\Theta(1)$ (front/back) | $\Theta(1)$ amort | $\Theta(1)$ | $\Theta(n)$ | Underlying deque |
| `PriorityQueue[T]` (`std::priority_queue`) | $\Theta(1)$ (top) | $O(\log n)$ | $O(\log n)$ | $\Theta(n)$ (Floyd heapify) | Underlying vector |
| `FlatOrderedSet[K]` (`std::flat_set`) | $O(\log n)$ | $O(n)$ | $O(n)$ | $O(n \log n)$, $\Theta(n)$ if sorted | `1` contiguous vector |
| `FlatOrderedMultiSet[K]` (`std::flat_multiset`) | $O(\log n)$ | $O(n)$ | $O(n)$ | $O(n \log n)$, $\Theta(n)$ if sorted | `1` contiguous vector |
| `FlatOrderedMap[K, V]` (`std::flat_map`) | $O(\log n)$ | $O(n)$ | $O(n)$ | $O(n \log n)$, $\Theta(n)$ if sorted | `2` contiguous vectors (keys, values) |
| `FlatOrderedMultiMap[K, V]` (`std::flat_multimap`) | $O(\log n)$ | $O(n)$ | $O(n)$ | $O(n \log n)$, $\Theta(n)$ if sorted | `2` contiguous vectors (keys, values) |

---

## 4. Hardware-Aware Decision Guide & Scenario Selection Matrix

```text
                         [ START: Choose a Container ]
                                       |
         +-----------------------------+-----------------------------+
         |                                                           |
[ Sequential / Positional ]                               [ Associative / Key-Based ]
         |                                                           |
  Need LIFO / FIFO / Priority?                                Need Sorted Order / Range Queries?
  |-- LIFO -----------> $stack[T] / DynamicArray              |-- YES: Read-heavy, static/batched writes?
  |-- FIFO -----------> $queue[T] / ChunkedDeque              |    |-- YES -> FlatOrderedMap / FlatOrderedSet
  |-- Priority -------> PriorityQueue / BinaryHeap            |    |-- NO  -> OrderedMap / OrderedSet (RB-Tree)
  |-- General Sequence:                                       |
      |-- Size known at compile time? -> Arr[T:N]             |-- NO (Point lookups only):
      |-- Frequent front & back push/pop? -> $deque[T]             |-- Need pointer stability? -> UnorderedMap (Chained)
      |-- Need O(1) splice / middle erase +                        |-- Max speed / cache locality? -> SwissTable / RobinHoodHashMap
          strict iterator stability? -> DoublyLinkedList
      |-- Everything else (DEFAULT) -> $list[T] / DynamicArray
```

### 4.1 Hardware Realities: Why Big-$O$ Asymptotics Mislead for Small-to-Medium $N$

1. **CPU 64-Byte Cache Lines & Prefetching (`~1–4 ns`):** Contiguous containers (`DynamicArray`, `Arr[T:N]`, `FlatOrderedMap`, `$list`) pack elements sequentially in `$tier0_cache` / `$tier2_dram`, enabling hardware stream prefetchers to load upcoming elements before instruction issue.
2. **Pointer-Chasing Latency Penalty (`~50–100 ns` per hop):** Node-based structures (`DoublyLinkedList`, `RedBlackTree`, `SeparateChainingHashTable`) scatter heap/pool nodes across non-contiguous addresses, stalling the CPU reorder buffer on dependent DRAM loads. Linear scan or contiguous shifting in `DynamicArray` routinely outperforms `DoublyLinkedList` / `RedBlackTree` up to **$N \approx 1,000\text{–}10,000$ elements**.
3. **Allocator Contention (`~16 B` metadata/alloc):** Every discrete heap node allocation pays allocator metadata + multithreaded lock/arena overhead. `$std::dsa` eliminates this inside `DsaEngine` via per-core slab pools (`SlabNodePool`) in `$vmem`.

### 4.2 Scenario-by-Scenario Selection Rules

| Workload / Problem Pattern | Canonical Vetra Selection | Critical Engineering / Anti-Pattern Rule |
| :--- | :--- | :--- |
| **Default Sequence Storage** | `$list[T]` / `DynamicArray[T]` | Call `reserve(n)` upfront when size bounds are known to eliminate reallocation copies. |
| **Sliding Window / BFS / Work-Stealing Queue** | `$deque[T]` / `ChunkedDeque[T]` (`$deque[work_steal]`) | **Never** pop from index `0` of a `DynamicArray` / `$list` in a loop ($O(n)$ per shift turns an $O(n)$ BFS into $O(n^2)$). |
| **LRU / LFU Cache & Intrusive Task Scheduler** | `RobinHoodHashMap[K, NodePtr]` + `DoublyLinkedList[CacheEntry]` | Combine hash lookup with $O(1)$ sentinel `move_to_front` / `splice` (zero reallocations, strict pointer stability). |
| **Fast Point Key-Value Lookup & Adversarial Hash Guard** | `SwissTable[K, V]` / `RobinHoodHashMap[K, V]` (or chained `UnorderedMap` if pointer stability needed) | For public network / untrusted inputs, **always seed** hashers with a randomized 64-bit mixing function (`splitmix64(high_res_clock_ns())`) to block algorithmic-complexity hash-flooding DoS ($O(n^2)$). |
| **Predecessor, Successor, Floor/Ceiling & Intervals** | Batched/Static: sorted `DynamicArray` / `FlatOrderedMap` (`lower_bound`); Interleaved dynamic: `RedBlackTree` / `IntervalTree` | Binary search over sorted contiguous memory incurs zero pointer chasing. |
| **Dynamic Top-$K$, Dijkstra & Streaming Median** | `BinaryHeap` / `DAryHeap`; **Two-Heap Median:** Max-Heap (lower half) + Min-Heap (upper half) | Supports $O(\log n)$ streaming insert & $O(1)$ median; for arbitrary delete/`decrease_key`, use `IndexedBinaryHeap` or `(Priority, Id)` in `OrderedSet`. |
| **Dynamic Prefix Sums & Range Queries w/ Updates** | Point update + prefix sum: `FenwickTree[T]` ($O(\log n)$, exact $N$-element footprint); Range update + range min/max/sum: `SegmentTree[T]` w/ Lazy Propagation | Avoid full pointer segment tree when a flat BIT suffices. |
| **Dynamic Connectivity & Kruskal's MST** | `DisjointSetUnion` (path compression + union by rank/size) | Achieves $O(\alpha(n))$ time ($\le 4$ ops practically $\Theta(1)$) using a flat $2N$ integer array footprint. |

---

## 5. Production-Grade Foundational Container Reference Architectures (`$struct` + `$impl` + `$cls`)

All four foundational container architectures from `dsa.pdf` Part 3 are standardized in Vetra using `$struct` + `$impl` + `$cls` (implicit `$cslf`, `$vmem` ownership, explicit `COMPUTE` / `SYNC-GATE` transitions):

### 5.1 `DynamicArray[T]` (Contiguous `$vmem` Vector with Placement Construct/Move & Quarter-Shrink)

* **Growth/Shrink Invariant:** Lazy or pre-reserved allocation in `$vmem.$tier2_dram`; geometric `capacity == 0 ? 8 : capacity * 2` expansion using move-if-noexcept / placement construct; shrinks capacity via `max(8, capacity / 2)` when `0 < size <= capacity / 4` upon `pop()`. Supports Python-style negative indexing normalization (`idx < 0 => idx += size`).

```vetra
$struct: DynamicArray($_dtype) {
    &$vmem.$_dtype data_ptr;
    uint64         size_len;
    uint64         cap_len;
}

$impl: DynamicArray {
    $static $fn: "with_capacity"(uint64 cap <- 8u64) -> Result[DynamicArray[$_dtype], DsaError];
    $mtd: "len"() -> uint64 { $ret $cslf.size_len; }
    $mtd: "capacity"() -> uint64 { $ret $cslf.cap_len; }
    $mtd: "is_empty"() -> bool { $ret $cslf.size_len == 0u64; }
    $mtd: "_check_bounds"(int64 index) -> Result[uint64, DsaError];     # handles index < 0 -> index += size_len
    $mtd: "_resize"(uint64 new_cap) -> Result[void, DsaError];           # SYNC-GATE on slab grow/shrink
    $mtd: "reserve"(uint64 new_cap) -> Result[void, DsaError];
    $mtd: "emplace_back"(*args, **kwargs) -> Result[&mut $_dtype, DsaError];
    $mtd: "push_back"($_dtype value) -> Result[void, DsaError];
    $mtd: "insert"(int64 index, $_dtype value) -> Result[void, DsaError];
    $mtd: "pop"(int64 index <- -1i64) -> Result[$_dtype, DsaError];      # auto-shrinks if 0 < size <= cap/4 && cap > 8
    $mtd: "clear"() -> void;
    $mtd: "get"(int64 index) -> Result[&$_dtype, DsaError];
    $mtd: "set"(int64 index, $_dtype value) -> Result[void, DsaError];
}

$cls: DynamicArray(*args, **kwargs) {
    $struct: DynamicArray($_dtype);
    $impl:   DynamicArray;
}
```

### 5.2 `DoublyLinkedList[T]` (Circular Sentinel `NodeBase` without Dummy `T` Construction)

* **Zero Dummy `T` Invariant:** The sentinel head is purely a `NodeBase { prev: NodeBasePtr, next: NodeBasePtr }` (`prev = next = &sentinel` when empty), requiring **zero construction of `T` even if `T` is non-default-constructible**. Supports `O(1)` `_insert_between`, `_unlink`, `push_front`, `push_back`, `pop_front`, `pop_back`, `erase`/`remove_node`, and **`move_to_front(node_handle)`** for $O(1)$ LRU splice without reallocating nodes.

```vetra
$struct: _DllNodeBase {
    &$vmem._DllNodeBase prev;
    &$vmem._DllNodeBase next;
}

$struct: DoublyLinkedList($_dtype) {
    _DllNodeBase sentinel;       # stack/inline 16B sentinel; self-linked when size_len == 0
    uint64       size_len;
}

$impl: DoublyLinkedList {
    $mtd: "len"() -> uint64 { $ret $cslf.size_len; }
    $mtd: "is_empty"() -> bool { $ret $cslf.size_len == 0u64; }
    $mtd: "emplace"(DllNodePtr pos, *args, **kwargs) -> Result[DllNodePtr, DsaError];
    $mtd: "push_front"($_dtype val) -> Result[DllNodePtr, DsaError];
    $mtd: "push_back"($_dtype val) -> Result[DllNodePtr, DsaError];
    $mtd: "pop_front"() -> Result[$_dtype, DsaError];
    $mtd: "pop_back"() -> Result[$_dtype, DsaError];
    $mtd: "move_to_front"(DllNodePtr node) -> void;             # O(1) splice without node allocation
    $mtd: "remove_node"(DllNodePtr node) -> Result[$_dtype, DsaError];
    $mtd: "clear"() -> void;
}

$cls: DoublyLinkedList(*args, **kwargs) {
    $struct: DoublyLinkedList($_dtype);
    $impl:   DoublyLinkedList;
}
```

### 5.3 `RobinHoodHashMap[K, V, Hash]` (Tombstone-Free Backward-Shift Deletion)

* **Probing & Deletion Invariant:**
  - Capacity is always a power of two ($\ge 8$), using fast bitmask `bucket = hash(k) & (cap - 1)`.
  - Max load factor threshold `_MAX_LOAD_FACTOR = 0.75`.
  - **Robin Hood Swap (`insert_or_assign`):** Each occupied slot stores its probe distance `dist >= 0` (`-1` means empty). While probing, if `slot.dist < curr_dist`, the incoming entry swaps places with the richer resident (`key`, `value`, `dist`) before continuing linearly.
  - **Early Exit (`find_slot`):** Search aborts immediately with `not found` the moment `curr_dist > slot.dist` (guaranteed mathematically impossible for the target key to exist further along).
  - **Tombstone-Free Backward-Shift Deletion (`erase`):** Eliminates tombstone degradation completely by shifting subsequent displaced items left (`slot = next_slot`, decrementing `dist -= 1`) until encountering an empty slot (`dist == -1`) or home-positioned item (`dist == 0`).

```vetra
$struct: _RhSlot($_ktype, $_vtype) {
    $_ktype key;
    $_vtype value;
    int64   dist;                # -1 == empty slot; >= 0 == displacement from home bucket
}

$struct: RobinHoodHashMap($_ktype, $_vtype, $_hash = SplitMix64Hasher) {
    &$vmem._RhSlot[$_ktype, $_vtype] table_ptr;
    uint64                           cap_pow2;   # always power of 2 >= 8
    uint64                           size_len;
    float64                          max_load_factor; # default 0.75
    $_hash                           hasher;
}

$impl: RobinHoodHashMap {
    $mtd: "_bucket"(&$_ktype key) -> uint64 { $ret $cslf.hasher.hash(key) & ($cslf.cap_pow2 - 1u64); }
    $mtd: "rehash"(uint64 new_cap) -> Result[void, DsaError];
    $mtd: "insert_or_assign"($_ktype key, $_vtype value) -> Result[bool, DsaError];
    $mtd: "find"(&$_ktype key) -> Option[&mut $_vtype];
    $mtd: "contains"(&$_ktype key) -> bool;
    $mtd: "erase"(&$_ktype key) -> bool;                          # backward-shift deletion (0 tombstones)
    $mtd: "len"() -> uint64 { $ret $cslf.size_len; }
}

$cls: RobinHoodHashMap(*args, **kwargs) {
    $struct: RobinHoodHashMap($_ktype, $_vtype, $_hash);
    $impl:   RobinHoodHashMap;
}
```

### 5.4 `BinaryHeap[T, Compare]` ($O(n)$ Floyd Heapify & Single-Pass `replace`)

* **Heap Invariant:** Complete binary tree backed by contiguous `$list[T]` / `$vmem` buffer; bulk construction runs **Floyd's bottom-up `sift_down` pass** from index `(n // 2) - 1` down to `0` in exact **$O(n)$** comparisons. Provides single-pass $O(\log n)$ `replace(item)` (pop top + insert new item with one `sift_down(0)`, halving heap work versus `pop()` + `push()`).

```vetra
$struct: BinaryHeap($_dtype, $_cmp = LessThanCmp) {
    &$vmem.$_dtype data_ptr;
    uint64         size_len;
    uint64         cap_len;
    $_cmp          cmp;
}

$impl: BinaryHeap {
    $static $fn: "from_vec"($list[$_dtype] items, $_cmp cmp <- $_cmp::default()) -> BinaryHeap[$_dtype, $_cmp]; # O(n) Floyd build
    $mtd: "push"($_dtype value) -> Result[void, DsaError];       # O(log n) _sift_up
    $mtd: "pop"() -> Result[$_dtype, DsaError];                  # O(log n) swap tail -> _sift_down(0)
    $mtd: "replace"($_dtype item) -> Result[$_dtype, DsaError];  # O(log n) single-pass pop+push
    $mtd: "peek"() -> Result[&$_dtype, DsaError];                # O(1) data_ptr[0]
    $mtd: "_sift_up"(uint64 idx) -> void;
    $mtd: "_sift_down"(uint64 idx) -> void;
    $mtd: "len"() -> uint64 { $ret $cslf.size_len; }
    $mtd: "is_empty"() -> bool { $ret $cslf.size_len == 0u64; }
}

$cls: BinaryHeap(*args, **kwargs) {
    $struct: BinaryHeap($_dtype, $_cmp);
    $impl:   BinaryHeap;
}
```

---

## 6. Exhaustive Algorithmic Taxonomy & Execution Conventions

Vetra's `$std::dsa` covers **every algorithmic domain, paradigm, and STL `<algorithm>`/`<numeric>` primitive** from `dsa.pdf`:

| Domain | Sub-Namespace | Exhaustive Algorithm Coverage | Execution Class & Quantum Rule |
| :--- | :--- | :--- | :--- |
| **1. Searching & Order Statistics** | `$std::dsa::search` | Linear, Sentinel Linear, Binary (`lower_bound`/`upper_bound`), Meta Binary, Ternary, Jump, Interpolation, Exponential, Fibonacci, Ubiquitous Binary Search + Fractional Cascading; Quickselect, Median of Medians (BFPRT), Introselect, Floyd-Rivest, Boyer-Moore Majority Vote, Misra-Gries Heavy Hitters. | `COMPUTE` (sequential), `ASYNC` (`*_async` / parallel threshold scan) |
| **2. Sorting Algorithms** | `$std::dsa::sort` | Elementary (Bubble/Opt, Cocktail Shaker, Comb, Selection/Double Selection, Insertion/Binary Insertion, Shell w/ Shell/Hibbard/Knuth/Sedgewick/Ciura/Tokuda gaps, Gnome, Odd-Even Brick, Cycle); Efficient/Hybrid (Merge Top-Down/Bottom-Up/Natural/In-Place, Quicksort Lomuto/Hoare/3-Way Dutch Flag, Dual-Pivot Yaroslavskiy, Heapsort/Smoothsort, Introsort, Pdqsort, Timsort/Powersort, Tree Sort, Patience Sort, Block Sort WikiSort/GrailSort, Tournament Sort, Library Sort); Non-Comparison (Counting, Pigeonhole, Radix LSD/MSD, Bucket, Spreadsort, American Flag, Flashsort, Bead/Gravity, Burstsort); Parallel/External (Bitonic Merge, Batcher Odd-Even Merge, Sample Sort, External $k$-Way Merge Sort w/ Min-Heap or Loser Tree). | `COMPUTE` (`$yield` every `2^14` steps for long sorts); `ASYNC` (`par_*`, external NVMe `$tier5_storage` sort) |
| **3. Graph & Network Algorithms** | `$std::dsa::graph_algo` | Traversal/SCC/Cut (BFS, 0-1 BFS, Bidirectional BFS, DFS, IDDFS, Kosaraju, Tarjan SCC, Gabow Path-Based SCC, Bridges & Articulation Points, Hopcroft-Tarjan Biconnected Components, 2-SAT); Topo/DAG (Kahn, DFS Post-Order Reversal, Lexicographically Smallest TopoSort, CPM Longest DAG Path); Shortest Path (Dijkstra Binary/Fibonacci Heap, Dial Bucketed, A\*, IDA\*, Jump Point Search, D\* Lite, Bellman-Ford, SPFA, Yen $k$-Shortest Loopless, Eppstein, Floyd-Warshall, Johnson, Suurballe); MST/Steiner (Kruskal, Prim, Boruvka, Reverse-Delete, Edmonds Chu-Liu Arborescence, Karger-Klein-Tarjan Randomized MST, Dreyfus-Wagner Steiner); Flow/Cuts/Matching (Ford-Fulkerson, Edmonds-Karp, Dinic, Push-Relabel FIFO & Highest-Label, ISAP, MPM, Min-Cut Max-Flow / Stoer-Wagner / Karger-Stein, Gomory-Hu Tree, MCMF Successive Shortest Path & Cycle Canceling, Hopcroft-Karp, Kuhn, Hungarian Kuhn-Munkres, Edmonds Blossom, Gale-Shapley); Cycles/Coloring/Isomorphism (Hierholzer, Fleury, Floyd Tortoise-Hare, Brent, Johnson Elementary Cycles, Karp Min Mean Cycle, Welsh-Powell, DSatur, Bron-Kerbosch w/ Pivoting, Prufer Encode/Decode, AHU Tree Isomorphism); Tree Queries (Binary Lifting LCA, Euler Tour + RMQ / Farach-Colton-Bender LCA, Tarjan Offline LCA, Heavy-Light Decomposition, Centroid Decomposition, DSU on Tree / Sack Small-to-Large, Link-Cut Tree & Euler Tour Tree). | `COMPUTE` + `ASYNC` (`dijkstra_async`, `maxflow_async`, `apsp_async`) |
| **4. String, Pattern & Compression** | `$std::dsa::string_algo` | Exact Matching (Naive, KMP, Z-Algorithm, Boyer-Moore & Horspool, Rabin-Karp, Aho-Corasick, Bitap Shift-Or/Shift-And/Baeza-Yates-Gonnet, Two-Way); Palindromes/Suffixes/Lex (Manacher, Palindromic Tree / Eertree, Ukkonen Suffix Tree, SA-IS & DC3/Skew Suffix Array, Kasai LCP, Booth Min Rotation & Duval Lyndon Factorization); Approx/Phonetic/Compression (Needleman-Wunsch, Smith-Waterman, Hirschberg linear-space alignment, Myers Diff & Bit-Parallel Edit Distance, Soundex, Metaphone, Jaro-Winkler, Huffman, Arithmetic Coding, ANS, LZ77/LZ78/LZW/LZSS/LZMA, Burrows-Wheeler Transform BWT & Move-to-Front MTF). | `COMPUTE` + `ASYNC` (large file compression / SA-IS build > `2^20` bytes) |
| **5. Algorithmic Design Paradigms** | `$std::dsa::paradigm` | Divide & Conquer (Master Theorem & Akra-Bazzi solver, Karatsuba, Toom-Cook, Schonhage-Strassen / Harvey-Hoeven, Strassen & Coppersmith-Winograd Matrix Mul, Cooley-Tukey FFT & NTT, FWHT & SOS DP, CDQ Divide & Conquer); DP Catalog & Optimizations (Kadane, LIS, LCS, Edit Distance, Egg Dropping, Word Break, Interleaving Strings, 0/1 & Unbounded & Bounded Knapsack, Subset Sum, Fractional Knapsack, MCM, Optimal BST, Burst Balloons, Min Polygon Triangulation, Palindrome Partitioning, Tree DP & Rerooting, Held-Karp TSP Bitmask & Broken Profile DP, Digit DP; Optimizations: Convex Hull Trick & Li Chao Tree, Divide & Conquer DP, Knuth-Yao Quadrangle Inequality, Aliens Trick / WQS Binary Search, Slope Trick); Greedy (Activity Selection, Interval Scheduling & Partitioning, Job Sequencing w/ Deadlines, Matroid & Greedoid Optimization); Exact/Backtracking (N-Queens, Sudoku, Knight's Tour, Algorithm X & Dancing Links DLX, Meet-in-the-Middle, Branch-and-Bound, Alpha-Beta Minimax, Monte Carlo Tree Search MCTS). | `COMPUTE` + `ASYNC` (`mcts_async`, parallel branch-and-bound) |
| **6. Math, Number Theory, LinAlg & Streaming** | `$std::dsa::math_nt` | Number Theory/Crypto (Euclidean & Extended Euclidean, Binary GCD Stein, Sieves of Eratosthenes / Euler Linear / Atkin + $\phi, \mu$, Binary Exponentiation & Montgomery Mul, CRT & Garner, Miller-Rabin / Solovay-Strassen / AKS Primality, Pollard's Rho / $p-1$ / Dixon / Quadratic Sieve Factorization, BSGS / Pollard Rho Log / Pohlig-Hellman Discrete Log, Tonelli-Shanks & Cipolla Modular Sqrt); LinAlg/Numerical (Gaussian & Gauss-Jordan over Real/Mod/`GF(2)` XOR Basis, LU/Cholesky/QR/SVD, Newton-Raphson/Secant/Bisection, Simpson/Adaptive Simpson/Gaussian Quadrature, Simplex & Interior-Point LP); Randomized/Streaming/Offline (Fisher-Yates Shuffle, Reservoir Sampling R & L, Freivalds Verification, Schwartz-Zippel PIT, Simulated Annealing, Genetic Algorithms, Square-Root Decomposition & Mo's Algorithm + Mo w/ Updates + Mo on Trees). | `COMPUTE` + `ASYNC` (parallel sieves / factorization / LP) |
| **7. Computational Geometry** | `$std::dsa::geo` | Orientation Test (CCW Cross Product), Line Segment Intersection & Bentley-Ottmann Sweep-Line; Convex Hulls (Graham Scan, Andrew Monotone Chain, Jarvis March, Quickhull, Chan's Optimal Output-Sensitive); Rotating Calipers (Shamos); Closest Pair of Points (D&C / Plane Sweep); Point-in-Polygon (Ray Casting Even-Odd & Winding Number) + Shoelace Formula; Fortune's Sweep-Line Voronoi & Bowyer-Watson Delaunay Triangulation; Ear Clipping, Seidel/Monotone Polygon Triangulation & Welzl Expected-$O(n)$ Minimum Enclosing Circle; Minkowski Sum & Half-Plane Intersection. | `COMPUTE` + `ASYNC` (large Fortune/Delaunay meshing) |
| **8. C++ STL `<algorithm>` & `<numeric>`** | `$std::dsa::stl_algo` | All 10 categories: Non-Modifying Sequence (19 fns), Modifying Sequence (26 fns), Partitioning (5 fns), Sorting (7 fns), Binary Search (4 fns), Set & Merge (7 fns), Heap Operations (6 fns), Min/Max/Comparison (11 fns), Permutations (3 fns), Numeric `<numeric>` (19 fns including C++17/20/23 scans, reductions, `gcd`, `lcm`, `midpoint`). | `COMPUTE` (sequential) / `ASYNC` (parallel execution policy) |

### 6.1 Ordering, Floating-Point & Determinism Contracts

* **Strict Weak Ordering:** Comparison-based structures/algorithms require `Ord` (`cmp(&T) -> Ordering`) or closure `less(a, b) -> bool` satisfying irreflexivity (`less(a, a) == false`), asymmetry, transitivity, and transitivity of incomparability.
* **IEEE-754 Total Order:** Sorting/indexing floating-point keys uses `totalOrder` (`-NaN < -inf < ... < -0.0 < +0.0 < ... < +inf < +NaN`); shortest-path/heap weight comparisons reject `NaN` at insertion time (`Err(ERR_DSA_NAN_WEIGHT)`).
* **Cooperative Preemption (`$yield`):** Sequential `COMPUTE` algorithms whose complexity exceeds the thread quantum automatically insert compiler-generated `$yield` safepoints every `2^14` element steps (e.g., partition pivots, graph relaxations, DP table rows).



---

## Compressed `$vmem` Containers and Succinct Structures (add-only, 2026-11-20)

`WaveletTree` is the `wavelet_matrix` frame (with rank directories and `select`), the FM index and compressed suffix array the `fm_index` frame, `$tree` the `louds` frame, `$graph` the `csr_delta` frame; maps and sets are key columns plus an uncompressed id index; heaps stay uncompressed ([`../platform/vvm/17-compression-codec-catalog-and-frame-formats.md`](../platform/vvm/17-compression-codec-catalog-and-frame-formats.md) Section 6, [`../platform/vvm/18-compression-stores-and-selection-policy.md`](../platform/vvm/18-compression-stores-and-selection-policy.md) Sections 3, 4 and 7).

- **Storage format `.vgr`**: graphs and trees are stored by the binary format of [`std-graphs-vgr-format.md`](std-graphs-vgr-format.md) (struct nodes and edges, search-order levels, inode form in memory, LOUDS/BP/delta-CSR only as storage and transport encoding); module `vetra/std/graphs/vgr`.
