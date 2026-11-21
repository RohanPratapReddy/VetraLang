# STANDARD DATA STRUCTURES LIBRARY SPECIFICATION (`$std::data_structures`; the sub-namespaces below are spelled `$std::dsa::*`, `$std::graph::*` and `$std::tree::*`)

- **NOTE (merged document)**: this document holds four former documents as one library, `$std::dsa` (sub-namespace spellings kept below) / `vetra/std/core/data_structures/`. Sections 1 to 6 are the foundational containers (former `std-dsa-library.md`); section 7 and the sections 8 to 16 are the linear, adapter, tree, heap, hash, probabilistic, string, spatial, graph and STL parity containers (former `std-dsa-containers-library.md`, offset 7, its sections 1 to 9); section 17 and the sections 18 to 30 are the graph, tree, property store and serialization format package (former `std-graph-tree-library.md`, offset 17, its sections 1 to 13); section 31 and the sections 32 to 45 are the tree containers, spatial, persistent and tree algorithms (former `std-trees-containers-library.md`, offset 31, its sections 1 to 14; the unnumbered catalog addendum keeps its title). The algorithms over these containers are in [`std-algorithms-library.md`](std-algorithms-library.md). Headings of the former dsa documents were moved up one level so every numbered section is a top level section.
- **NOTE (code layout)**: the facade is `vetra/std/core/data_structures/vpi.vtra` (`$import: $sc::data_structures;`). Parts: `errors dynamic_array linked_list hash_map binary_heap iterator_state` (first document), `adaptors closure_range_trees probabilistic container_stubs` (second), `graph_store_errors graph_csr graph_dag graph_algebra graph_formats` (third), `tree_errors d_ary_heap ordered_map balanced_tree spatial_tree tree_generic range_trees trie tree_parent_array tree_stubs` (fourth). The error band `DsaError` is `DataStructureError` (`ERR_DATA_STRUCTURE_*`, numbers `E14500..E14599` unchanged); the closure forms of the segment tree and the disjoint set are `closure_seg_*` and `disjoint_*`. The graph format `.vgr` has its own module `vetra/std/graphs/vgr/` (document `std-graphs-vgr-format.md`).

- **NOTE**: This master umbrella specification defines Vetra's **`std::dsa`** (**`$std::dsa`**) Standard Library — providing exhaustive native parity across all theoretical DSA containers, C++ STL (C++98–C++26), Python (`builtins`, `collections`, `heapq`, `bisect`, `queue`, `array`), Java (`java.util` & `java.util.concurrent`), and Rust (`std::collections`) container ecosystems, plus every classical, advanced, parallel, and competitive algorithmic family and the complete C++ STL `<algorithm>` & `<numeric>` function library (per [`dsa.pdf`](../../../.dmp/.oth/.docs/dsa.pdf)).
- **NOTE (Modular Package Split):**
  - **[`std-data-structures-library.md`](std-data-structures-library.md)** *(this document)*: Package architecture (20 sub-namespaces), Hyper-Async execution rules, `DataStructureError` band (`E14500..E14599`), Hardware Container Selection Matrix, Full `$struct`+`$impl`+`$cls` Reference Implementations of the 4 core architectures (`DynamicArray`, `DoublyLinkedList`, `RobinHoodHashMap`, `BinaryHeap`), Iterator Invalidation `$stmac`, and `$export` declarations.
  - **[`std-data-structures-library.md`](std-data-structures-library.md)**: Complete definitions and API surfaces for all Linear, Adapter, Tree, Heap, Hash, Probabilistic, String/Prefix, Spatial, Graph/Sparse-Matrix, and Cross-Language (`stl` / `polyglot`) containers.
  - **[`std-algorithms-library.md`](std-algorithms-library.md)**: Complete definitions and API surfaces for all Searching/Order-Statistic, Sorting, Graph/Flow/Matching/Tree-Query, String/Alignment/Compression, Paradigm (D&C/DP/Greedy/Backtracking/DLX/Game-Search), Math/NT/LinAlg/Randomized/Streaming/Mo, Computational Geometry, and STL `<algorithm>`/`<numeric>` routines.
- **NOTE (Conventions & Execution Engine):** Backed by `DsaEngine` ([`dsa-engine.md`](../../engines/dsa-engine.md)) and governed by [`dsa-containers-and-algorithms-conventions.md`](../../conventions/dsa-containers-and-algorithms-conventions.md). Uses canonical `$struct` + `$impl` + `$cls` decomposition with implicit `$cslf` receiver (Rule `R3-1`), square-bracket generics (`Type[T]`) & arrays (`Arr[T:N]`), `$vmem` tier placement (`$tier0_cache`..`$tier5_storage`), and v2 `$stmac` state machines.

---

# 1. Sub-Namespace Architecture (`std::dsa`)

| Sub-Namespace | Scope | Companion Document |
| :--- | :--- | :--- |
| **`$std::dsa::linear`** | Static & Dynamic arrays, Singly/Doubly/Circular/Unrolled/XOR Linked Lists, Skip Lists | [`std-data-structures-library.md`](std-data-structures-library.md) |
| **`$std::dsa::adaptor`** | `$stack`, `$queue`, `Deque`, Input/Output-Restricted Deque, Circular/Ring Buffer, Priority Queue, Monotonic Stack/Queue | [`std-data-structures-library.md`](std-data-structures-library.md) |
| **`$std::dsa::tree`** | Binary Tree, BST, AVL, Red-Black, Splay, Treap, Implicit Treap, Scapegoat, B/B+/B\*, 2-3/2-3-4, Segment (Lazy), Fenwick (BIT), Interval, Range, Order Statistic, Cartesian, Wavelet, Merkle | [`std-data-structures-library.md`](std-data-structures-library.md) |
| **`$std::dsa::heap`** | Binary (Min/Max), $d$-ary, Binomial, Fibonacci, Pairing, Leftist, Skew, Min-Max, Deap, Soft Heap, van Emde Boas, X-Fast Trie, Y-Fast Trie | [`std-data-structures-library.md`](std-data-structures-library.md) |
| **`$std::dsa::hash`** | Separate Chaining, Open Addressing (Linear/Quadratic/Double Hash), Robin Hood, Cuckoo, Hopscotch, Swiss Table, Extendible & Linear Hash Tables | [`std-data-structures-library.md`](std-data-structures-library.md) |
| **`$std::dsa::prob`** | Bloom Filter, Counting Bloom Filter, Cuckoo Filter, Count-Min Sketch, HyperLogLog | [`std-data-structures-library.md`](std-data-structures-library.md) |
| **`$std::dsa::string_ds`** | Prefix Trie, Radix/Patricia Trie, Adaptive Radix Tree (ART 4/16/48/256), Ternary Search Tree (TST), Suffix Tree, Suffix Array+LCP, Suffix Automaton (DAWG), Rope, Gap Buffer, Piece Table | [`std-data-structures-library.md`](std-data-structures-library.md) |
| **`$std::dsa::spatial`** | $k$-d Tree, Quadtree, Octree, R-Tree, R\* Tree, Ball Tree, Metric Tree (VP-Tree, BK-Tree), BVH | [`std-data-structures-library.md`](std-data-structures-library.md) |
| **`$std::dsa::graph_ds`** | Disjoint-Set Union (DSU), Adjacency List, Static CSR, Adjacency Matrix, Edge List, Incidence Matrix | [`std-data-structures-library.md`](std-data-structures-library.md) |
| **`$std::dsa::sparse`** | CSR, CSC, COO, DOK, LIL Sparse Matrix containers | [`std-data-structures-library.md`](std-data-structures-library.md) |
| **`$std::dsa::stl`** | Full C++98–C++26 container parity (`array`, `vector`, `deque`, `list`, `forward_list`, `inplace_vector`, `set`/`map`/multi, `unordered_*`, `flat_*`, adaptors, `bitset`, `valarray`, `span`, `mdspan`, `string_view`, `optional`/`variant`/`any`) | [`std-data-structures-library.md`](std-data-structures-library.md) |
| **`$std::dsa::polyglot`** | Python (`collections`/`heapq`/`bisect`/`queue`/`array`), Java (`java.util`/`concurrent`), and Rust (`std::collections`) idiomatic parity aliases | [`std-data-structures-library.md`](std-data-structures-library.md) |
| **`$std::dsa::search`** | Linear, Sentinel Linear, Binary, Meta Binary, Ternary, Jump, Interpolation, Exponential, Fibonacci, Ubiquitous/Fractional Cascading; Quickselect, BFPRT, Introselect, Floyd-Rivest, Boyer-Moore, Misra-Gries | [`std-algorithms-library.md`](std-algorithms-library.md) |
| **`$std::dsa::sort`** | Elementary (Bubble..Cycle), Efficient/Hybrid (Merge, Quick, Dual-Pivot, Heap/Smooth, Intro, Pdq, Tim/Power, Tree, Patience, WikiSort/GrailSort, Tournament, Library), Distribution (Counting, Pigeonhole, Radix LSD/MSD, Bucket, Spreadsort, American Flag, Flashsort, Bead, Burstsort), Parallel/External (Bitonic, Batcher, Sample, External $k$-Way) | [`std-algorithms-library.md`](std-algorithms-library.md) |
| **`$std::dsa::graph_algo`** | BFS/0-1/Bidir, DFS/IDDFS, Kosaraju/Tarjan/Gabow SCC, Bridges/Cut/BCC/2-SAT, Kahn/DFS/Lex TopoSort/CPM, Dijkstra/Dial/A\*/IDA\*/JPS/D\*Lite/Bellman-Ford/SPFA/Yen/Eppstein/Floyd-Warshall/Johnson/Suurballe, Kruskal/Prim/Boruvka/Reverse-Delete/Edmonds/KKT/Steiner, Flow/Cuts/Matching, Euler/Hamilton/Cycles/Coloring/Bron-Kerbosch/Prufer/AHU, LCA/HLD/Centroid/Sack/Link-Cut/Euler-Tour | [`std-algorithms-library.md`](std-algorithms-library.md) |
| **`$std::dsa::string_algo`** | Naive, KMP, Z, Boyer-Moore/Horspool, Rabin-Karp, Aho-Corasick, Bitap, Two-Way; Manacher, Eertree, Ukkonen, SA-IS/DC3, Kasai, Booth/Duval; Needleman-Wunsch, Smith-Waterman, Hirschberg, Myers Diff, Soundex/Metaphone/Jaro-Winkler, Huffman/Arithmetic/ANS, LZ77..LZMA, BWT/MTF | [`std-algorithms-library.md`](std-algorithms-library.md) |
| **`$std::dsa::paradigm`** | Divide & Conquer (Master/Akra-Bazzi, Karatsuba..Harvey-Hoeven, Strassen/CW, FFT/NTT, FWHT/SOS, CDQ), Full DP Catalog + 5 DP Opts (CHT/LiChao, D&C, Knuth-Yao, Aliens WQS, Slope Trick), Greedy/Matroid, Backtracking/DLX/MITM/Alpha-Beta/MCTS | [`std-algorithms-library.md`](std-algorithms-library.md) |
| **`$std::dsa::math_nt`** | Euclid/Stein, Sieves + $\phi,\mu$, PowMod/Montgomery, CRT/Garner, Primality, Factoring, Discrete Log, Mod Sqrt; Gaussian/GF(2)/LU/Cholesky/QR/SVD/Roots/Quad/Simplex/IPM; Fisher-Yates, Reservoir R/L, Randomized Checks, Sqrt/Mo's | [`std-algorithms-library.md`](std-algorithms-library.md) |
| **`$std::dsa::geo`** | CCW/Bentley-Ottmann, Convex Hulls (Graham/Andrew/Jarvis/Quickhull/Chan), Rotating Calipers, Closest Pair, Point-in-Polygon & Shoelace, Fortune Voronoi & Bowyer-Watson Delaunay, Triangulation/Welzl MEC, Minkowski Sum & Half-Plane | [`std-algorithms-library.md`](std-algorithms-library.md) |
| **`$std::dsa::stl_algo`** | All 107 C++ STL `<algorithm>` and `<numeric>` function templates across 10 categories | [`std-algorithms-library.md`](std-algorithms-library.md) |

---

# 2. Hyper-Async Execution Model, Contracts & Error Band (`DataStructureError`)

## 2.1 Execution Classes

| Class | Scope in `std::dsa` | Runtime Semantics |
| :--- | :--- | :--- |
| **`COMPUTE`** | Every sequential container method (`push`, `pop`, `find`, `insert`, `erase`, `peek`) and sequential algorithm | Runs strictly inline on the calling routine with zero locks or waits; long loops auto-insert cooperative `$yield` every `2^14` element-steps. |
| **`ASYNC`** | `*_async` variants (`par_sort_async`, `external_sort_async`, `dijkstra_async`, `maxflow_async`, `build_sais_async`, `save_snapshot_async`, `load_snapshot_async`, `reserve_async`) | Immediately returns `$handle[Result[T, DataStructureError]]`; executes on `$deque[work_steal]` worker pool or NVMe DMA and notifies via `$intr` / `$intr_cycle`. |
| **`SYNC-GATE`** | Engine-owned `$vmem` TLB/page-table commits on slab reallocation (`reserve`, `rehash`) and atomic `__pipeline__` async completion commit | Managed exclusively by `DsaEngine` / `$vmem` kernel; never exposed as a blocking user lock. |

## 2.2 Error Band (`DataStructureError`: `@error_band("E14500..E14599")`)

```vetra
@error_band("E14500..E14599")
$enum: DataStructureError : uint32 {
    ERR_DATA_STRUCTURE_OUT_OF_RANGE          <- 14500u32,  # Negative/out-of-bounds index or empty pop/peek
    ERR_DATA_STRUCTURE_KEY_NOT_FOUND         <- 14501u32,  # Missing key in map/set/find_slot
    ERR_DATA_STRUCTURE_CAPACITY_OVERFLOW     <- 14502u32,  # Growth exceeds address-space or fixed bound
    ERR_DATA_STRUCTURE_VMEM_ALLOC            <- 14503u32,  # $vmem slab allocation / hugepage commit failed
    ERR_DATA_STRUCTURE_STALE_ITER_OR_HANDLE  <- 14504u32,  # Iterator invalidated by reallocate/rehash or stale node gen
    ERR_DATA_STRUCTURE_NEGATIVE_CYCLE        <- 14505u32,  # Graph contains reachable negative-weight cycle
    ERR_DATA_STRUCTURE_CYCLE_DETECTED        <- 14506u32,  # Topological sort invoked on cyclic graph
    ERR_DATA_STRUCTURE_NAN_WEIGHT            <- 14507u32,  # NaN weight rejected at heap/graph insertion
    ERR_DATA_STRUCTURE_INVALID_ARGUMENT      <- 14508u32,  # Bad comparator, invalid mark, or mismatched dimensions
    ERR_DATA_STRUCTURE_ASYNC_TIMEOUT         <- 14509u32,  # Watchdog expired inside $stmac async state
    ERR_DATA_STRUCTURE_DISCONNECTED_OR_NOFLOW <- 14510u32, # Unreachable target / infeasible circulation
    ERR_DATA_STRUCTURE_SINGULAR_MATRIX       <- 14511u32   # Singular matrix in Gaussian / LU / Simplex pivot
}
```

---

# 3. Container Selection Guide & Hardware Cost Rules (`$std::dsa`)

`std::dsa` enforces three hardware-calibrated engineering rules (see [`dsa-containers-and-algorithms-conventions.md`](../../conventions/dsa-containers-and-algorithms-conventions.md) Section 4):
1. **CPU Cache Lines (`64 B`, `~1–4 ns`) vs. Pointer Chasing (`~50–100 ns`):** Prefer contiguous layouts (`$list`/`DynamicArray`, `StaticArray`, `FlatOrderedMap`/`Set`) over node-based structures for $N \lesssim 10,000$.
2. **Eliminating Allocator Contention (`~16 B` overhead):** All node-based containers (`DoublyLinkedList`, `RedBlackTree`, `AvlTree`, `FibonacciHeap`, `SkipList`) draw nodes from `DsaSlabPool` rather than raw OS `malloc`.
3. **Anti-DoS Randomization:** Every open-addressed or chained hash container defaults to a `splitmix64` seed mixed with a monotonic high-resolution clock unless an explicit deterministic seed is requested for reproducible benchmarks/tests.

---

# 4. Reference Implementations of the 4 Foundational Custom Containers

Full end-to-end Vetra `$struct` + `$impl` + `$cls` implementations (corresponding directly to both Python 3 and Modern C++20 implementations in [`dsa.pdf`](../../../.dmp/.oth/.docs/dsa.pdf) Part 3):

## 4.1 `DynamicArray[T]` (Raw `$vmem` Contiguous Buffer w/ Quarter-Shrink)

```vetra
$struct: DynamicArray($_dtype) {
    &$vmem.$_dtype data_ptr;
    uint64         size_len;
    uint64         cap_len;
}

$impl: DynamicArray {
    $static $fn: "new"(uint64 initial_cap <- 8u64) -> Result[DynamicArray[$_dtype], DataStructureError] {
        $var: uint64 cap = max(1u64, initial_cap);
        $var: &$vmem.$_dtype buf = $vmem::alloc_aligned[$_dtype](cap, alignof($_dtype))?;
        $ret Ok(DynamicArray[$_dtype] { data_ptr: buf, size_len: 0u64, cap_len: cap });
    }

    $mtd: "len"() -> uint64      { $ret $cslf.size_len; }
    $mtd: "capacity"() -> uint64 { $ret $cslf.cap_len; }

    $mtd: "_check_bounds"(int64 index) -> Result[uint64, DataStructureError] {
        $var: int64 idx = index;
        if (idx < 0I64) { idx = idx + ($cslf.size_len $as int64); }
        if (idx < 0I64 || (idx $as uint64) >= $cslf.size_len) {
            $ret Err(DataStructureError::ERR_DATA_STRUCTURE_OUT_OF_RANGE);
        }
        $ret Ok(idx $as uint64);
    }

    $mtd: "_resize"(uint64 new_cap) -> Result[void, DataStructureError] {
        $var: &$vmem.$_dtype new_buf = $vmem::alloc_aligned[$_dtype](new_cap, alignof($_dtype))?;
        for (uint64 i in 0u64 .. $cslf.size_len) {
            $mem::move_construct(new_buf + i, $cslf.data_ptr + i);
            $mem::destroy_at($cslf.data_ptr + i);
        }
        $vmem::free_aligned($cslf.data_ptr);
        $cslf.data_ptr = new_buf;
        $cslf.cap_len  = new_cap;
        $ret Ok(void);
    }

    $mtd: "append"($_dtype value) -> Result[void, DataStructureError] {
        if ($cslf.size_len == $cslf.cap_len) {
            $cslf._resize($cslf.cap_len == 0u64 ? 8u64 : $cslf.cap_len * 2u64)?;
        }
        $mem::construct_at($cslf.data_ptr + $cslf.size_len, $move(value));
        $cslf.size_len += 1u64;
        $ret Ok(void);
    }

    $mtd: "insert"(int64 index, $_dtype value) -> Result[void, DataStructureError] {
        $var: int64 s = $cslf.size_len $as int64;
        $var: uint64 pos = (index < 0I64 ? max(0I64, index + s) : min(index, s)) $as uint64;
        if ($cslf.size_len == $cslf.cap_len) {
            $cslf._resize($cslf.cap_len == 0u64 ? 8u64 : $cslf.cap_len * 2u64)?;
        }
        for (uint64 i = $cslf.size_len; i > pos; i -= 1u64) {
            $mem::move_construct($cslf.data_ptr + i, $cslf.data_ptr + (i - 1u64));
            $mem::destroy_at($cslf.data_ptr + (i - 1u64));
        }
        $mem::construct_at($cslf.data_ptr + pos, $move(value));
        $cslf.size_len += 1u64;
        $ret Ok(void);
    }

    $mtd: "pop"(int64 index <- -1I64) -> Result[$_dtype, DataStructureError] {
        $var: uint64 idx = $cslf._check_bounds(index)?;
        $var: $_dtype val = $mem::move_read($cslf.data_ptr + idx);
        for (uint64 i in idx .. ($cslf.size_len - 1u64)) {
            $mem::move_construct($cslf.data_ptr + i, $cslf.data_ptr + (i + 1u64));
            $mem::destroy_at($cslf.data_ptr + (i + 1u64));
        }
        $cslf.size_len -= 1u64;
        if (0u64 < $cslf.size_len && $cslf.size_len <= ($cslf.cap_len / 4u64) && $cslf.cap_len > 8u64) {
            $cslf._resize(max(8u64, $cslf.cap_len / 2u64))?;
        }
        $ret Ok(val);
    }

    $mtd: "get"(int64 index) -> Result[&$_dtype, DataStructureError] {
        $var: uint64 idx = $cslf._check_bounds(index)?;
        $ret Ok(&$cslf.data_ptr[idx]);
    }

    $mtd: "set"(int64 index, $_dtype value) -> Result[void, DataStructureError] {
        $var: uint64 idx = $cslf._check_bounds(index)?;
        $cslf.data_ptr[idx] = $move(value);
        $ret Ok(void);
    }
}

$cls: DynamicArray(*args, **kwargs) {
    $struct: DynamicArray($_dtype);
    $impl:   DynamicArray;
}
```

## 4.2 `DoublyLinkedList[T]` (Circular Sentinel `NodeBase` w/ LRU `move_to_front`)

```vetra
$struct: _DllNodeBase {
    &$vmem._DllNodeBase prev;
    &$vmem._DllNodeBase next;
}

$struct: DoublyLinkedList($_dtype) {
    _DllNodeBase sentinel;
    uint64       size_len;
}

$impl: DoublyLinkedList {
    $static $fn: "new"() -> DoublyLinkedList[$_dtype] {
        $var: DoublyLinkedList[$_dtype] list;
        list.sentinel.prev = &list.sentinel;
        list.sentinel.next = &list.sentinel;
        list.size_len = 0u64;
        $ret list;
    }

    $mtd: "len"() -> uint64      { $ret $cslf.size_len; }
    $mtd: "is_empty"() -> bool   { $ret $cslf.size_len == 0u64; }

    $mtd: "_insert_between"($_dtype value, &$vmem._DllNodeBase prev_n, &$vmem._DllNodeBase next_n) -> Result[DllNodePtr[$_dtype], DataStructureError] {
        $var: DllNodePtr[$_dtype] node = $slab::alloc_node[$_dtype]($move(value))?;
        node.prev = prev_n;
        node.next = next_n;
        prev_n.next = node;
        next_n.prev = node;
        $cslf.size_len += 1u64;
        $ret Ok(node);
    }

    $mtd: "_unlink"(DllNodePtr[$_dtype] node) -> Result[$_dtype, DataStructureError] {
        if ((node $as &_DllNodeBase) == &$cslf.sentinel) {
            $ret Err(DataStructureError::ERR_DATA_STRUCTURE_OUT_OF_RANGE);
        }
        node.prev.next = node.next;
        node.next.prev = node.prev;
        $var: $_dtype val = $move(node.value);
        $slab::free_node(node);
        $cslf.size_len -= 1u64;
        $ret Ok(val);
    }

    $mtd: "push_front"($_dtype value) -> Result[DllNodePtr[$_dtype], DataStructureError] {
        $ret $cslf._insert_between($move(value), &$cslf.sentinel, $cslf.sentinel.next);
    }

    $mtd: "push_back"($_dtype value) -> Result[DllNodePtr[$_dtype], DataStructureError] {
        $ret $cslf._insert_between($move(value), $cslf.sentinel.prev, &$cslf.sentinel);
    }

    $mtd: "pop_front"() -> Result[$_dtype, DataStructureError] { $ret $cslf._unlink($cslf.sentinel.next $as DllNodePtr[$_dtype]); }
    $mtd: "pop_back"()  -> Result[$_dtype, DataStructureError] { $ret $cslf._unlink($cslf.sentinel.prev $as DllNodePtr[$_dtype]); }

    $mtd: "move_to_front"(DllNodePtr[$_dtype] node) -> void {
        if ((node $as &_DllNodeBase) == &$cslf.sentinel || (node $as &_DllNodeBase) == $cslf.sentinel.next) {
            $ret;
        }
        node.prev.next = node.next;
        node.next.prev = node.prev;
        $var: &$vmem._DllNodeBase first = $cslf.sentinel.next;
        node.prev = &$cslf.sentinel;
        node.next = first;
        $cslf.sentinel.next = node;
        first.prev = node;
    }

    $mtd: "remove_node"(DllNodePtr[$_dtype] node) -> Result[$_dtype, DataStructureError] {
        $ret $cslf._unlink(node);
    }
}

$cls: DoublyLinkedList(*args, **kwargs) {
    $struct: DoublyLinkedList($_dtype);
    $impl:   DoublyLinkedList;
}
```

## 4.3 `RobinHoodHashMap[K, V, Hash]` (Backward-Shift Tombstone-Free Deletion)

```vetra
$struct: _RhSlot($_ktype, $_vtype) {
    $_ktype key;
    $_vtype value;
    int64   dist;                # -1 = empty
}

$struct: RobinHoodHashMap($_ktype, $_vtype, $_hash = SplitMix64Hasher) {
    &$vmem._RhSlot[$_ktype, $_vtype] table_ptr;
    uint64                           cap_pow2;
    uint64                           size_len;
    float64                          max_load_factor; # 0.75
    $_hash                           hasher;
}

$impl: RobinHoodHashMap {
    $mtd: "_bucket"(&$_ktype key) -> uint64 {
        $ret $cslf.hasher.hash(key) & ($cslf.cap_pow2 - 1u64);
    }

    $mtd: "insert_or_assign"($_ktype key, $_vtype value) -> Result[void, DataStructureError] {
        if ((($cslf.size_len + 1u64) $as float64) > (($cslf.cap_pow2 $as float64) * $cslf.max_load_factor)) {
            $cslf.rehash($cslf.cap_pow2 * 2u64)?;
        }
        $var: uint64 idx  = $cslf._bucket(&key);
        $var: uint64 mask = $cslf.cap_pow2 - 1u64;
        $var: $_ktype ck  = $move(key);
        $var: $_vtype cv  = $move(value);
        $var: int64   cd  = 0I64;

        while (true) {
            $var: &mut _RhSlot[$_ktype, $_vtype] slot = &$cslf.table_ptr[idx];
            if (slot.dist == -1I64) {
                slot.key   = $move(ck);
                slot.value = $move(cv);
                slot.dist  = cd;
                $cslf.size_len += 1u64;
                $ret Ok(void);
            }
            if (slot.key == ck) {
                slot.value = $move(cv);
                $ret Ok(void);
            }
            if (slot.dist < cd) {
                swap(ck, slot.key);
                swap(cv, slot.value);
                swap(cd, slot.dist);
            }
            idx = (idx + 1u64) & mask;
            cd += 1I64;
        }
    }

    $mtd: "erase"(&$_ktype key) -> bool {
        $var: int64 found = $cslf._find_slot(key);
        if (found == -1I64) { $ret false; }
        $var: uint64 slot      = found $as uint64;
        $var: uint64 mask      = $cslf.cap_pow2 - 1u64;
        $var: uint64 next_slot = (slot + 1u64) & mask;
        while ($cslf.table_ptr[next_slot].dist > 0I64) {
            $cslf.table_ptr[slot] = $move($cslf.table_ptr[next_slot]);
            $cslf.table_ptr[slot].dist -= 1I64;
            slot      = next_slot;
            next_slot = (slot + 1u64) & mask;
        }
        $cslf.table_ptr[slot].dist = -1I64;
        $cslf.size_len -= 1u64;
        $ret true;
    }
}

$cls: RobinHoodHashMap(*args, **kwargs) {
    $struct: RobinHoodHashMap($_ktype, $_vtype, $_hash);
    $impl:   RobinHoodHashMap;
}
```

## 4.4 `BinaryHeap[T, Compare]` ($O(n)$ Floyd Heapify & Single-Pass `replace`)

```vetra
$struct: BinaryHeap($_dtype, $_cmp = LessThanCmp) {
    &$vmem.$_dtype data_ptr;
    uint64         size_len;
    uint64         cap_len;
    $_cmp          cmp;
}

$impl: BinaryHeap {
    $mtd: "push"($_dtype item) -> Result[void, DataStructureError] {
        $cslf._ensure_cap($cslf.size_len + 1u64)?;
        $cslf.data_ptr[$cslf.size_len] = $move(item);
        $cslf.size_len += 1u64;
        $cslf._sift_up($cslf.size_len - 1u64);
        $ret Ok(void);
    }

    $mtd: "pop"() -> Result[$_dtype, DataStructureError] {
        if ($cslf.size_len == 0u64) { $ret Err(DataStructureError::ERR_DATA_STRUCTURE_OUT_OF_RANGE); }
        $var: $_dtype top_val = $move($cslf.data_ptr[0u64]);
        $cslf.size_len -= 1u64;
        if ($cslf.size_len > 0u64) {
            $cslf.data_ptr[0u64] = $move($cslf.data_ptr[$cslf.size_len]);
            $cslf._sift_down(0u64);
        }
        $ret Ok(top_val);
    }

    $mtd: "replace"($_dtype item) -> Result[$_dtype, DataStructureError] {
        if ($cslf.size_len == 0u64) { $ret Err(DataStructureError::ERR_DATA_STRUCTURE_OUT_OF_RANGE); }
        $var: $_dtype top_val = $move($cslf.data_ptr[0u64]);
        $cslf.data_ptr[0u64]  = $move(item);
        $cslf._sift_down(0u64);
        $ret Ok(top_val);
    }

    $mtd: "_sift_up"(uint64 idx_in) -> void {
        $var: uint64 idx = idx_in;
        $var: $_dtype item = $move($cslf.data_ptr[idx]);
        while (idx > 0u64) {
            $var: uint64 parent = (idx - 1u64) >> 1u64;
            if ($cslf.cmp(item, $cslf.data_ptr[parent])) {
                $cslf.data_ptr[idx] = $move($cslf.data_ptr[parent]);
                idx = parent;
            } else { break; }
        }
        $cslf.data_ptr[idx] = $move(item);
    }

    $mtd: "_sift_down"(uint64 idx_in) -> void {
        $var: uint64 idx  = idx_in;
        $var: uint64 n    = $cslf.size_len;
        $var: uint64 half = n >> 1u64;
        $var: $_dtype item = $move($cslf.data_ptr[idx]);
        while (idx < half) {
            $var: uint64 child = (idx << 1u64) + 1u64;
            $var: uint64 right = child + 1u64;
            if (right < n && $cslf.cmp($cslf.data_ptr[right], $cslf.data_ptr[child])) {
                child = right;
            }
            if ($cslf.cmp($cslf.data_ptr[child], item)) {
                $cslf.data_ptr[idx] = $move($cslf.data_ptr[child]);
                idx = child;
            } else { break; }
        }
        $cslf.data_ptr[idx] = $move(item);
    }
}

$cls: BinaryHeap(*args, **kwargs) {
    $struct: BinaryHeap($_dtype, $_cmp);
    $impl:   BinaryHeap;
}
```

---

# 5. Formal Iterator & Reference Stability State Machine (`$stmac`)

```vetra
$stmac: "DsaContainerInvalidationFSM" {

    $state:: $struct: {
        $state_valid_borrowed {
            uint64 active_iterators;
            uint64 container_epoch;
        }
        $state_reallocated_or_rehashed {
            uint64 new_epoch;
            bool   pointers_preserved;    # true for UnorderedMap chaining & DoublyLinkedList
        }
        $state_partially_invalidated {
            uint64 invalidated_from_idx;
        }
        $state_invalidated_fault {
            uint32 err_code;              # ERR_DATA_STRUCTURE_STALE_ITER_OR_HANDLE
        }
    };

    $stdef: $n = 4;

    $stvar: {
        uint64 container_kind_tag;        # 0=Vector, 1=Deque, 2=List, 3=RBTree, 4=ChainedHash
        bool   rehash_preserves_refs;
    }

    $stmtd: {
        $mtd: keeps_pointers() -> bool { $ret $cslf.container_kind_tag == 2u64 || $cslf.container_kind_tag == 4u64; }
    }

    $stev: {
        ev_slab_reallocate;
        ev_rehash;
        ev_middle_mutate(pos: uint64);
        ev_deref_stale_iter;
        ev_reborrow_epoch;
    }

    $stinit: $state_valid_borrowed;
    $stend:  $state_invalidated_fault;

    $stgph: {
        $state_valid_borrowed          -> $state_reallocated_or_rehashed on ev_slab_reallocate;
        $state_valid_borrowed          -> $state_reallocated_or_rehashed on ev_rehash;
        $state_valid_borrowed          -> $state_partially_invalidated   on ev_middle_mutate;
        $state_reallocated_or_rehashed -> $state_invalidated_fault       on ev_deref_stale_iter;
        $state_partially_invalidated   -> $state_invalidated_fault       on ev_deref_stale_iter;
        *                              -> $state_valid_borrowed          on ev_reborrow_epoch;
        *                              -> *                              on ev_reborrow_epoch;
    }

    $sterr: { on_invalid_event: error(14504u32); }
}
```

---

# 6. Export Declarations (`$export`)

```vetra
$export namespace "$std::dsa" {
    # Sub-namespace modules
    $export: linear, adaptor, tree, heap, hash, prob, string_ds, spatial, graph_ds, sparse;
    $export: stl, polyglot;
    $export: search, sort, graph_algo, string_algo, paradigm, math_nt, geo, stl_algo;

    # Foundational flagship exports at root $std::dsa::*
    $export: DynamicArray, DoublyLinkedList, RobinHoodHashMap, BinaryHeap;
    $export: DataStructureError, DsaEngineConfig;
}
```

---

# 7. STANDARD `std::dsa` CONTAINERS LIBRARY SPECIFICATION (`$std::dsa::containers`)

- **NOTE**: Member #2 of the **`std::dsa`** package ([`std-data-structures-library.md`](std-data-structures-library.md)). Provides the complete `$struct` + `$impl` + `$cls` specifications, complexity bounds, and iterator/reference invalidation contracts for every theoretical DSA container and every C++ STL (C++98–C++26), Python, Java, and Rust container listed in [`dsa.pdf`](../../../.dmp/.oth/.docs/dsa.pdf).
- **NOTE**: All methods adhere to Rule `R3-1` (implicit `$cslf` receiver, no explicit `self` param), square-bracket arrays `Arr[T:N]`, `$vmem` tier affinity, `COMPUTE` / `ASYNC` Hyper-Async taxonomy, and randomized `splitmix64` hash defense.

---

## 7.0 Table of Contents

8. [Linear (Sequential) Containers (`$std::dsa::linear`)](#8-linear-sequential-containers-stddsalinear)
9. [Restricted-Access Adapter Containers (`$std::dsa::adaptor`)](#9-restricted-access-adapter-containers-stddsaadaptor)
10. [Tree-Based & Hierarchical Containers (`$std::dsa::tree`)](#10-tree-based--hierarchical-containers-stddsatree)
11. [Heap & Universe-Bounded Priority Containers (`$std::dsa::heap`)](#11-heap--universe-bounded-priority-containers-stddsaheap)
12. [Hash-Based & Probabilistic Containers (`$std::dsa::hash`, `$std::dsa::prob`)](#12-hash-based--probabilistic-containers-stddsahash-stddsaprob)
13. [String, Prefix & Text-Editor Containers (`$std::dsa::string_ds`)](#6-string--prefix--text-editor-containers-stddsastring_ds)
14. [Spatial & Multidimensional Containers (`$std::dsa::spatial`)](#14-spatial--multidimensional-containers-stddsaspatial)
15. [Graph, Set-Partition & Sparse Matrix Containers (`$std::dsa::graph_ds`, `$std::dsa::sparse`)](#15-graph-set-partition--sparse-matrix-containers-stddsagraph_ds-stddsasparse)
16. [Exhaustive C++ STL (C++98–C++26) & Polyglot Parity (`$std::dsa::stl`, `$std::dsa::polyglot`)](#16-exhaustive-c-stl-c98c26--polyglot-parity-stddsastl-stddsapolyglot)

---

# 8. Linear (Sequential) Containers (`$std::dsa::linear`)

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

# 9. Restricted-Access Adapter Containers (`$std::dsa::adaptor`)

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

# 10. Tree-Based & Hierarchical Containers (`$std::dsa::tree`)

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

# 11. Heap & Universe-Bounded Priority Containers (`$std::dsa::heap`)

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

# 12. Hash-Based & Probabilistic Containers (`$std::dsa::hash`, `$std::dsa::prob`)

## 12.1 Hash-Based Containers (`$std::dsa::hash`)

| Container | Mechanism & Method Surface | Time / Load Factor |
| :--- | :--- | :--- |
| **`SeparateChainingHashTable[K, V, H]`** | Bucket array of pooled linked chains/lists; **pointer/reference stable across rehashes**. | $\Theta(1)$ avg / $O(n)$ worst |
| **`OpenAddressingHashTable[K, V, Probe]`** | Contiguous table supporting selectable probe policies: `Probe::Linear`, `Probe::Quadratic`, `Probe::DoubleHash`. | $\Theta(1)$ avg cache-local |
| **`RobinHoodHashMap[K, V, H]`** | Probe-distance equalization + early exit + tombstone-free backward-shift deletion (`_MAX_LOAD_FACTOR = 0.75`). | $\Theta(1)$ avg / $O(\log \log n)$ max probe |
| **`CuckooHashTable[K, V, H1, H2]`** | Multi-table (`>= 2` hashes) cuckoo kicking + cycle-triggered rehash/stash. | **$O(1)$ worst-case lookup**; $\le 0.5$ (`2`-table) or $> 0.9$ (`4`-way bucketed) load |
| **`HopscotchHashTable[K, V, H, W]`** | Fixed $W=64$-bit hop bitmap constraining keys within local cache neighborhood. | $O(1)$ lookup at $\approx 0.90$ load; concurrent stripe-friendly |
| **`SwissTable[K, V, H]`** | SIMD 16-byte `ctrl` group metadata (`0x80` EMPTY, `0xFE` DELETED, `0x00..0x7F` H2 tag) matching Abseil / Rust `hashbrown`. | $O(1)$ vectorized probing (`~87.5%` max load) |
| **`ExtendibleHashTable[K, V]`** & **`LinearHashTable[K, V]`** | Dynamic page-directory hash containers for `$tier5_storage` / `$vmem` DB storage splitting overflowing buckets incrementally without full-table stop-the-world stalls. | $O(1)$–$O(2)$ page I/Os |

## 12.2 Probabilistic Containers (`$std::dsa::prob`)

| Container | Guarantees & Key APIs | Complexity & Space |
| :--- | :--- | :--- |
| **`BloomFilter[T]`** | Zero false negatives, tunable FP rate $p$: `with_fpr(n_est, fpr)`, `insert(&T)`, `might_contain(&T)`, `union_with(&Self)` | $O(k)$ ops; bit array |
| **`CountingBloomFilter[T]`** & **`CuckooFilter[T]`** | Approximate set membership supporting **`remove(&T)`**: `insert(&T)`, `might_contain(&T)`, `remove(&T)` | $O(k)$ / $O(1)$; $4$-bit counters or compact cuckoo fingerprints |
| **`CountMinSketch[T]`** | Frequency table estimator ($d \times w$ matrix, $\varepsilon$ error, $\delta$ confidence): `add(&T, delta <- 1u64)`, `estimate(&T) -> uint64`, `merge(&Self)` | $O(d)$ update & min-query |
| **`HyperLogLog[T]`** | Massive cardinality ($\|\text{unique}\|$) estimator using $2^b$ max-leading-zero registers ($b \in [4..18]$): `add(&T)`, `cardinality() -> uint64`, `merge(&Self)` | $\Theta(1)$ update; $\sim 1.04 / \sqrt{m}$ std error |

---

# 13. String, Prefix & Text-Editor Containers (`$std::dsa::string_ds`)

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

# 14. Spatial & Multidimensional Containers (`$std::dsa::spatial`)

| Container | Strategy & Key APIs | Time / Application |
| :--- | :--- | :--- |
| **`KdTree[T, K]`** *(k-d Tree)* | Cycling/max-variance $K$-Dimensional hyperplane split tree: `build(&[Point[K]])`, `nearest(&Point[K])`, `k_nearest(k)`, `range_box(lo, hi)`, `range_radius(center, r)` | $O(n \log n)$ build; $O(\log n)$ avg low-$K$ query |
| **`QuadTree[T]`** & **`Octree[T]`** | Recursive 4-quadrant (2D Quadtree) & 8-octant (3D Octree) decomposition: `insert(pt, v)`, `query_aabb(box)`, `query_frustum(...)` | Adaptive spatial resolution |
| **`RTree[T]`** *(R-Tree)* & **`RStarTree[T]`** *(R* Tree)* | Balanced MBR hierarchy (R* Tree uses forced reinsertion minimizing area/margin/overlap): `insert(mbr, v)`, `remove`, `intersects(mbr)`, `knn(pt, k)` | $O(\log_B n)$ GIS / Spatial index |
| **`BallTree[T]`** & **`MetricTree`** (`VpTree`, `BkTree`) | Hypersphere partitions (`BallTree`), Vantage-Point metric splits (`VpTree`), Discrete edit-distance rings (`BkTree`): `knn(q, k, dist_fn)`, `within_distance(q, eps)` | Metric spaces & fuzzy edit-distance lookup |
| **`BvhTree[T]`** | Surface Area Heuristic (SAH) Bounding Volume Hierarchy in `$tier2_dram`/`$tier1_vram`: `build_sah(&[Aabb])`, `ray_cast(ray)`, `any_hit(ray)`, `refit()` | $O(\log n)$ ray tracing & broad-phase collision |

---

# 15. Graph, Set-Partition & Sparse Matrix Containers (`$std::dsa::graph_ds`, `$std::dsa::sparse`)

| Container | Internal Storage & Key APIs | Complexities |
| :--- | :--- | :--- |
| **`DisjointSetUnion`** (`DSU`) | Flat $2N$ `parent: &$vmem.uint32`, `rank_or_size: &$vmem.uint32`: `find(x)` (path compression), `union(x, y)` (union by rank/size), `connected(x, y)`, `component_size(x)`, `rollback()` (for rollback DSU) | $O(\alpha(n))$ amort ($\Theta(1)$ practical) |
| **`AdjacencyListGraph[V, E]`** & **`StaticCsrGraph[V, E]`** | Dynamic per-vertex `$list[(V, E)]` or immutable compressed `row_ptr[V+1]`, `col_idx[E]`, `weights[E]`: `neighbors(u)`, `add_edge(u, v, w)`, `freeze_to_csr()` | $O(V + E)$ space; $O(\deg(u))$ scan |
| **`AdjacencyMatrixGraph[V, W]`** | Dense $V \times V$ matrix (or bit-packed rows for transitive closure): `has_edge(u, v)`, `weight(u, v)`, `set_edge(u, v, w)` | $\Theta(1)$ edge check; $O(V^2)$ space |
| **`EdgeListGraph[V, W]`** & **`IncidenceMatrixGraph[V, E]`** | Explicit `(u, v, w)` triple array (`EdgeList`) or $V \times E$ signed incidence matrix (`{-1, 0, +1}`) | $O(E)$ (`EdgeList`), $O(V \cdot E)$ (`Incidence`) |
| **Sparse Matrices:** `CsrMatrix[T]`, `CscMatrix[T]`, `CooMatrix[T]`, `DokMatrix[T]`, `LilMatrix[T]` | **CSR** (`indptr`, `indices`, `data`), **CSC** (`col_ptr`, `row_idx`, `data`), **COO** (`rows`, `cols`, `vals`), **DOK** (`RobinHoodHashMap[(r,c), T]`), **LIL** (`$list[$list[(c, T)]]`): `spmv(vec)`, `transpose()`, `to_csr()`, `to_csc()`, `to_coo()` | $O(\text{nnz})$ memory; zero-copy `COO -> CSR -> CSC` |

---

# 16. Exhaustive C++ STL (C++98–C++26) & Polyglot Parity (`$std::dsa::stl`, `$std::dsa::polyglot`)

## 16.1 Complete C++ STL Container Mapping (`$std::dsa::stl`)

* **Sequence:** `std::array` -> `StlArray[T, N]` (`Arr[T:N]`), `std::vector` -> `StlVector[T]` (`DynamicArray[T]`), `std::deque` -> `StlDeque[T]` (`ChunkedDeque[T]`), `std::list` -> `StlList[T]` (`DoublyLinkedList[T]`), `std::forward_list` -> `StlForwardList[T]` (`SinglyLinkedList[T]`), `std::inplace_vector` *(C++26)* -> `InplaceVector[T, N]` (`$tier0_cache` / stack-inline fixed-cap array with `try_push_back`).
* **Ordered Associative:** `std::set` -> `OrderedSet[K]`, `std::multiset` -> `OrderedMultiSet[K]`, `std::map` -> `OrderedMap[K, V]`, `std::multimap` -> `OrderedMultiMap[K, V]` (all backed by `RedBlackTree` supporting $O(1)$ hinted `insert` and zero-alloc `extract`/`merge`).
* **Unordered Associative:** `std::unordered_set` -> `UnorderedSet[K]`, `std::unordered_multiset` -> `UnorderedMultiSet[K]`, `std::unordered_map` -> `UnorderedMap[K, V]`, `std::unordered_multimap` -> `UnorderedMultiMap[K, V]` (chained hash buckets preserving **pointer/reference stability** across rehashes).
* **Container Adaptors & C++23 Flat Containers:** `std::stack` -> `StackAdaptor[T, Ctr]`, `std::queue` -> `QueueAdaptor[T, Ctr]`, `std::priority_queue` -> `PriorityQueue[T, Ctr, Cmp]`, `std::flat_set` *(C++23)* -> `FlatOrderedSet[K]`, `std::flat_multiset` *(C++23)* -> `FlatOrderedMultiSet[K]`, `std::flat_map` *(C++23)* -> `FlatOrderedMap[K, V]`, `std::flat_multimap` *(C++23)* -> `FlatOrderedMultiMap[K, V]`.
* **Pseudo-Containers, Non-Owning Views & Algebraic Single-Value Types:**
  - `std::basic_string` / `std::string` (SSO string `$str`), `std::bitset<N>` (`BitSet[N]`), `std::vector<bool>` (`PackedBoolVec`), `std::valarray<T>` (`ValArray[T]` slice/stride math vector), `std::span<T>` *(C++20)* & `std::mdspan<T, Ext>` *(C++23)* (`Span[T]`, `MdSpan[T, Rank]`), `std::string_view` *(C++17)* (`StrView`), `std::pair` & `std::tuple` (`$tuple`), `std::optional` (`Option[T]`), `std::variant` (`Variant[Ts...]`), `std::any` *(C++17)* (`AnyBox`).

## 16.2 Python, Java & Rust Polyglot Container Parity (`$std::dsa::polyglot`)

| Language | Exposed Type Aliases & Shims in `$std::dsa::polyglot` |
| :--- | :--- |
| **Python** | **Built-ins:** `PyList`, `PyTuple`, `PyDict` (insertion-ordered compact hash table), `PySet`, `PyFrozenSet`, `PyStr`, `PyBytes`, `PyByteArray`, `PyMemoryView`<br/>**`collections`:** `PyDeque`, `Counter`, `DefaultDict`, `OrderedDict`, `ChainMap`, `NamedTuple`<br/>**`heapq` / `bisect` / `queue` / `array`:** `heapq` functions (`heapify`, `heappush`, `heappop`, `heapreplace`), `bisect` (`bisect_left`, `bisect_right`, `insort`), `SyncQueue` (FIFO), `LifoQueue` (Stack), `SyncPriorityQueue`, `SimpleQueue`, `TypedArray` (`array.array`) |
| **Java** | **List:** `JavaArrayList`, `JavaLinkedList`, `JavaVector`, `JavaStack`, `CopyOnWriteArrayList`<br/>**Queue & Deque:** `ArrayDeque`, `JavaPriorityQueue`, `ConcurrentLinkedQueue`, `LinkedBlockingQueue`, `ArrayBlockingQueue`, `PriorityBlockingQueue`, `DelayQueue`, `SynchronousQueue`<br/>**Set:** `JavaHashSet`, `LinkedHashSet`, `TreeSet`, `EnumSet`, `CopyOnWriteArraySet`, `ConcurrentSkipListSet`<br/>**Map:** `JavaHashMap` (w/ treeified bucket threshold `8`), `LinkedHashMap` (insertion/LRU order), `TreeMap`, `EnumMap`, `WeakHashMap`, `IdentityHashMap`, `ConcurrentHashMap`, `ConcurrentSkipListMap` |
| **Rust** | **Sequences:** `RustVec[T]`, `RustVecDeque[T]`, `RustLinkedList[T]`<br/>**Maps:** `RustHashMap[K, V]` (`SwissTable`), `RustBTreeMap[K, V]` (cache-aware `B=11` B-Tree)<br/>**Sets:** `RustHashSet[T]` (`SwissTable`), `RustBTreeSet[T]`<br/>**Misc:** `RustBinaryHeap[T]` (max-heap) |

---

# 17. STANDARD GRAPHS, TREES, PROPERTY STORES & SERIALIZATION FORMATS PACKAGE ($std::graph / pkg: std-graph-tree)

- **NOTE**: This specification defines **`std-graph-tree`** (`$std::graph` / `$std::tree` / `$std::graph::io` / `$std::tree::io`, plus `$default` aliases **`$std::networkx`**, **`$std::igraph`**, and **`$std::graphs`**) — Vetra's compiler-embedded **`$default`** standard library package providing exhaustive graph and tree containers, zero-copy views, and all canonical graph/tree store & interchange formats.
- **NOTE**: Package Members:
  1. **Member #1 (`std-data-structures-library.md` — this doc)**: Graph/Property-Graph/Dynamic-CSR containers, Zero-Copy Graph Views, Graph & Tree Store/Wire/File Formats (`.vgr`, Arrow/Parquet Graph, Matrix Market `.mtx`, DIMACS, LGF, EdgeList/AdjList, GraphML, GEXF, GML, DOT, Pajek NET, LEDA, Node-Link/Cytoscape/Tree JSON, Newick/NHX, NEXUS, PhyloXML, Merkle Proof CBOR), `$vmem` Tier Topology, and `graph_storage_lifecycle_fsm`.
  2. **Member #2 ([`std-data-structures-library.md`](std-data-structures-library.md))**: Exhaustive Tree Containers & Algorithms (`AVL`, `RedBlack`, `Splay`, `Treap`, `ImplicitTreap`, `Scapegoat`, `AA`, `OrderStatistic`, `BTree`, `BPlusTree`, `BStarTree`, `VanEmdeBoas`, `XFastTrie`, `YFastTrie`, `WaveletTree`/`Matrix`, `PrefixTrie`, `CompressedRadixTree`, `TernarySearchTree`, `BurstTrie`, Ukkonen `SuffixTree`, `SA-IS` `SuffixArrayLcpTree`, `DAry`/`Binomial`/`Fibonacci`/`Pairing`/`Leftist`/`Skew`/`MinMax`/`Radix` heaps, `SegmentTree`/`Beats`/`PersistentSegmentTree`, `FenwickTree1D/2D`, `LinkCutTree`, `EulerTourTree`, `HLD`, `CentroidDecomposition`, `SparseTableRmq`, `CartesianTree`, `KDTree`, `BallTree`, `VPTree`, `CoverTree`, `QuadTree`, `Octree`, `RStarTree`, `BspTree`, `BvhTree`, `IntervalTree`, `FractionalCascadingRangeTree2D`, `MerkleTree`, `SparseMerkleTree`, `VerkleTree`, `MerklePatriciaTrie`, `RopeTree`, `FingerTree`, `RoseTree`, `DisjointSetForest`, `RollbackDisjointSet`, plus all classical tree algorithms).
  3. **Member #3 ([`std-algorithms-library.md`](std-algorithms-library.md))**: Exhaustive Graph Algorithms & Generators (BFS/DFS/Bidirectional/IDDFS/Beam/LexBFS, Dijkstra/A*/0-1/Dial/Bellman-Ford/SPFA/Floyd-Warshall/Johnson/Yen/Eppstein/Contraction Hierarchies/ALT, Kruskal/Prim/Boruvka/Chu-Liu Edmonds Directed MST, Kahn/All-Topo/SimpleCycles/CycleBasis/TransitiveReduction, Tarjan/Kosaraju SCC/Articulation/Bridges/BlockCut/SPQR/KCore/KTruss/StoerWagner/KargerStein/GomoryHu/LengauerTarjan Dominators/Treewidth, EdmondsKarp/Dinic/HLPP PushRelabel/BoykovKolmogorov/MCMF/NetworkSimplex/HopcroftKarp/Edmonds Blossom/Hungarian/JonkerVolgenant/GaleShapley, PageRank/PPR/HITS/Brandes/Closeness/Harmonic/Eigenvector/Katz/Wiener, Louvain/Leiden/GirvanNewman/LPA/Infomap/MCL, DSATUR Coloring/BoyerMyrvold Planarity/VF2/Bliss/WL-Hash/GED/BronKerbosch/HeldKarp/Christofides/Hierholzer/ChinesePostman/LinkPrediction, and Synthetic Graph/Tree Generators).
- **NOTE**: Non-duplicating delegation: Dense/sparse linear-algebraic `scipy.sparse.csgraph` matrices live in [`$std::linalg::csgraph`](../math/std-linalg-vectors-matrices-library.md); kernel-level CSR `$vmem` HugePage paging lives in `CsrGraphEngine` ([`database-engine.md`](../../engines/database-engine.md)); XML/JSON/Parquet low-level codecs delegate to [`$std::$file::markup`](../file/std-file-xml-html-library.md), [`$std::$file::json`](../file/std-file-json-jsonl-library.md), and [`$std::$file::columnar`](../file/std-file-parquet-arrow-library.md); unified `$std::model` save/load/transfer for `.vgr`/`.vtr` bridges [`std-deep-learning-library.md`](../ml-dl/std-deep-learning-library.md); and graph/tree exceptions `E8101..E8116` live in [`std-errors-library.md`](../core/std-errors-library.md).
- **NOTE (execution model)**: container operations are in-lane `COMPUTE`; every file, mmap and bulk-build API is `ASYNC` (`*_async` twin returning `$handle[Result[T, GraphStoreError]]`); the only `SYNC-GATE` is the optional strict durability fence of `write_vgr(durable <- true)` (Section 9.1). New errors of this document are the `GraphStoreError` enum (`@error_band("E8160..E8179")`, Section 9.2).
- **NOTE (contents)**: 1 Architecture; 2 Core containers; 3 CSR/PMA/bit-matrix stores; 4 Views; 5 Formats (5.3 additional formats); 6 `GraphRead`/`GraphWrite` traits & attribute views; 7 Operators, products, relabel, conversions; 8 Extra stores & upstream mapping; 9 Execution model & errors; 10 `$vmem` tier matrix; 11 Lifecycle FSM; 12 Exports; 13 Addendum (parity, contracts, edge cases, tests).

> **PENDING CONVENTION (R2-A5-02)**: method signatures carry no explicit receiver; read-only versus mutating behaviour is stated in each method's contract text.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Traditional dunder syntax is strictly forbidden in runtime scopes.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

## 17.0 Table of contents

18. Package Architecture & Sub-Namespace Layout
19. Core Graph, Multigraph, Dag, Bipartite, Hypergraph & Property Containers
20. HIGH-SPEED CSR, PACKED-MEMORY DYNAMIC CSR & BIT-MATRIX STORES (`$std::graph::store`)
21. ZERO-COPY GRAPH & TREE VIEWS (`$std::graph::view`)
22. EXHAUSTIVE GRAPH & TREE STORE / FILE / WIRE FORMATS (`$std::graph::io` & `$std::tree::io`)
23. COMPLETE CORE CONTRACT: `GraphCore` TRAIT, ATTRIBUTE VIEWS & SHARED METHOD SURFACE
24. GRAPH OPERATORS, PRODUCTS, RELABELING, CONTRACTION & CONVERSIONS (`$std::graph::ops`, `$std::graph::convert`)
25. Additional Stores, Node Order, Property Maps & External-Library Mapping
26. EXECUTION MODEL, ERRORS (`GraphStoreError`, `E8160..E8179`) & LEGACY CODE MAP
27. VETRA `$vmem` TIER OPTIMIZATION MATRIX FOR GRAPHS & TREES
28. FORMAL STATE MACHINE (`$stmac`): GRAPH STORE LIFECYCLE (`graph_storage_lifecycle_fsm`)
29. COMPLETE EXPORT DECLARATIONS (`$export`) & WORKED EXAMPLE
30. Reference Addendum: Api Contracts, Parity Map, Edge Cases & Test Guidance

---

# 18. PACKAGE ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Namespace / Alias | Scope | Primary Containers / Capabilities | Hardware / `$vmem` Tier |
| :--- | :--- | :--- | :--- |
| **`$std::graph`** (`$std::networkx`, `$std::igraph`) | Mutable & frozen graphs | `Graph`, `DiGraph`, `MultiGraph`, `MultiDiGraph`, `DAG`, `BipartiteGraph`, `HyperGraph`, `PropertyGraph` | `$tier2_dram` / `$tier3_cxl` |
| **`$std::graph::store`** | High-speed storage backends | `StaticCsrGraph`, `DirectedCsrGraph`, `PackedMemoryGraph` (PMA), `DenseAdjMatrixGraph`, `BitPackedAdjGraph`, `CsrBuilder` | `$tier0_cache` + `$tier2_dram` + `$tier3_cxl` |
| **`$std::graph::view`** | Zero-copy virtual views | `SubgraphView`, `EdgeSubgraphView`, `ReversedDiGraphView`, `UndirectedView`, `RestrictedView`, `EgoGraphView`, `LineGraph`, `ComplementGraph`, `QuotientGraph`, `CondensationDag` | $O(1)$ borrow wrapper |
| **`$std::graph::io`** | Graph interchange & binary mmap | `.vgr`, Arrow/Parquet, `.mtx`, DIMACS, `.lgf`, EdgeList, AdjList, GraphML, GEXF, GML, DOT, Pajek `.net`, LEDA `.gw`, Cytoscape/Node-Link JSON | `$tier2_dram` / `$tier5_storage` |
| **`$std::tree::io`** | Tree, taxonomy & proof serialization | Newick (`.nwk`), Extended Newick (`.nhx`), NEXUS (`.nex`), PhyloXML (`.xml`), S-Expression (`.sexp`), JSON `tree_data`, Merkle Proof CBOR | `$tier2_dram` / `$tier5_storage` |
| **`$std::tree`** | All tree structures & tree algos | See Member #2 [`std-data-structures-library.md`](std-data-structures-library.md) | `$tier0_cache` / `$tier2_dram` |
| **`$std::graph::algo` & `gen`** | All graph algos & generators | See Member #3 [`std-algorithms-library.md`](std-algorithms-library.md) | `$tier0_cache` / `$tier2_dram` / `$worker_pool` |

---

# 19. CORE GRAPH, MULTIGRAPH, DAG, BIPARTITE, HYPERGRAPH & PROPERTY CONTAINERS

All containers track O(1) vertex/edge cardinality, enforce strict `$borrow_checker` ownership over node/edge attribute views, and convert zero-copy into CSR/CSC representations for batch algorithms.

```vetra
$enum: GraphDirectionality : u8 { Undirected = 0, Directed = 1 }
$enum: MultiEdgePolicy     : u8 { SimpleNoParallel = 0, AllowParallelMultiEdges = 1 }
$enum: SelfLoopPolicy      : u8 { AllowSelfLoops = 0, ForbidSelfLoops = 1 }
$enum: StoreBackingKind    : u8 { DynamicHashAdj = 0, FrozenCsrCsc = 1, PackedMemoryPma = 2, DenseBitMatrix = 3, MmapReadOnlyVgr = 4 }

$struct: GraphEdgeRef[V, E] {
    u64 edge_id;
    V u;
    V v;
    Option[u64] multi_key;
    E attr;
}

$struct: GraphProperties {
    bool is_directed;
    bool is_multigraph;
    bool allow_self_loops;
    StoreBackingKind backing;
    str name;
}

# 1. Canonical NetworkX-Parity Undirected, Directed & Multi Graphs
$cls: "Graph"[V: Hashable + Equatable, E <- f64] {
    $field: u64 $_node_count_$;
    $field: u64 $_edge_count_$;
    $field: GraphProperties $_meta_$;

    $static $method: "new"(str name <- "") -> Graph[V, E];
    $static $method: "from_edges"(&$list[(V, V, E)] edges) -> Graph[V, E];
    $mtd:"add_node"(V node) -> void;
    $mtd:"add_nodes_from"(&$list[V] nodes) -> void;
    $mtd:"remove_node"(&V node) -> Result[void, NodeNotFound];
    $mtd:"add_edge"(V u, V v, E weight) -> u64;
    $mtd:"add_edges_from"(&$list[(V, V, E)] edges) -> void;
    $mtd:"remove_edge"(&V u, &V v) -> Result[void, EdgeNotFound];
    $mtd:"has_node"(&V node) -> bool;
    $mtd:"has_edge"(&V u, &V v) -> bool;
    $mtd:"degree"(&V node) -> Result[u64, NodeNotFound];
    $mtd:"neighbors"(&V node) -> Result[$list[V], NodeNotFound];
    $mtd:"number_of_nodes"() -> u64;
    $mtd:"number_of_edges"() -> u64;
    $mtd:"to_directed"() -> DiGraph[V, E];
    $mtd:"freeze_to_csr"() -> StaticCsrGraph[V, E];
}

$cls: "DiGraph"[V: Hashable + Equatable, E <- f64] {
    $field: u64 $_node_count_$;
    $field: u64 $_edge_count_$;

    $static $method: "new"(str name <- "") -> DiGraph[V, E];
    $mtd:"add_node"(V node) -> void;
    $mtd:"add_edge"(V u, V v, E weight) -> u64;
    $mtd:"in_degree"(&V node) -> Result[u64, NodeNotFound];
    $mtd:"out_degree"(&V node) -> Result[u64, NodeNotFound];
    $mtd:"predecessors"(&V node) -> Result[$list[V], NodeNotFound];
    $mtd:"successors"(&V node) -> Result[$list[V], NodeNotFound];
    $mtd:"reverse_view"() -> ReversedDiGraphView[V, E];
    $mtd:"to_undirected"() -> Graph[V, E];
    $mtd:"freeze_to_csr"() -> DirectedCsrGraph[V, E];
}

$cls: "MultiGraph"[V: Hashable + Equatable, K: Hashable + Equatable, E <- f64] {
    $static $method: "new"(str name <- "") -> MultiGraph[V, K, E];
    $mtd:"add_edge_keyed"(V u, V v, K key, E attr) -> u64;
    $mtd:"get_edge_data"(&V u, &V v, &K key) -> Option[&E];
    $mtd:"number_of_edges_between"(&V u, &V v) -> u64;
    $mtd:"remove_edge_keyed"(&V u, &V v, &K key) -> Result[E, EdgeNotFound];
}

$cls: "MultiDiGraph"[V: Hashable + Equatable, K: Hashable + Equatable, E <- f64] {
    $static $method: "new"(str name <- "") -> MultiDiGraph[V, K, E];
    $mtd:"add_edge_keyed"(V u, V v, K key, E attr) -> u64;
    $mtd:"in_edges"(&V node) -> Result[$list[GraphEdgeRef[V, E]], NodeNotFound];
    $mtd:"out_edges"(&V node) -> Result[$list[GraphEdgeRef[V, E]], NodeNotFound];
}

# 2. Cycle-Free Enforced DAG, Bipartite, HyperGraph & SoA PropertyGraph
$cls: "DAG"[V: Hashable + Equatable, E <- f64] {
    $field: DiGraph[V, E] $_inner_$;
    $static $method: "new"() -> DAG[V, E];
    $mtd:"add_edge_checked"(V u, V v, E weight) -> Result[u64, CycleDetectedError]; # Incremental cycle guard O(V+E) worst, O(1) avg via PK order
    $mtd:"add_edges_batch"(&$list[(V, V, E)] edges) -> Result[void, CycleDetectedError];
    $mtd:"topological_order"() -> $list[V];
    $mtd:"ancestors"(&V node) -> Result[$set[V], NodeNotFound];
    $mtd:"descendants"(&V node) -> Result[$set[V], NodeNotFound];
    $mtd:"lowest_common_ancestor"(&V a, &V b) -> Option[V];
}

$cls: "BipartiteGraph"[U: Hashable + Equatable, V: Hashable + Equatable, E <- f64] {
    $static $method: "new"() -> BipartiteGraph[U, V, E];
    $mtd:"add_left"(U u) -> void;
    $mtd:"add_right"(V v) -> void;
    $mtd:"add_bipartite_edge"(U u, V v, E weight) -> u64;
    $mtd:"left_nodes"() -> $list[U];
    $mtd:"right_nodes"() -> $list[V];
    $mtd:"project_left"() -> Graph[U, f64];
    $mtd:"biadjacency_sparse"() -> SparseMat[f64];
}

$cls: "HyperGraph"[V: Hashable + Equatable, E <- f64] {
    $static $method: "new"() -> HyperGraph[V, E];
    $mtd:"add_hyperedge"(&$list[V] members, E weight) -> u64;
    $mtd:"incident_hyperedges"(&V node) -> Result[$list[u64], NodeNotFound];
    $mtd:"hyperedge_members"(u64 hedge_id) -> Result[$list[V], EdgeNotFound];
    $mtd:"clique_expansion"() -> Graph[V, f64];
    $mtd:"bipartite_star_expansion"() -> BipartiteGraph[V, u64, E];
}

$cls: "PropertyGraph"[V: Hashable + Equatable, E] {
    $field: u64 $_vertex_capacity_$;
    $field: u64 $_edge_capacity_$;
    # SoA columnar attributes backed by $tier2_dram / $tier3_cxl
    $static $method: "new"() -> PropertyGraph[V, E];
    $mtd:"define_vertex_column"(str col_name, str dtype_tag) -> void;
    $mtd:"define_edge_column"(str col_name, str dtype_tag) -> void;
    $mtd:"set_vertex_attr"(&V node, str col_name, Any val) -> Result[void, NodeNotFound];
    $mtd:"get_vertex_attr"(&V node, str col_name) -> Result[Any, NodeNotFound];
    $mtd:"filter_vertices_by_label"(str label) -> $list[u32];
    $mtd:"to_arrow_tables"() -> Result[($dict[str, ArrowArray], $dict[str, ArrowArray]), GraphError];
}
```

---

# 20. HIGH-SPEED CSR, PACKED-MEMORY DYNAMIC CSR & BIT-MATRIX STORES (`$std::graph::store`)

When graphs scale from millions to billions of edges, hash-of-lists adjacency suffers heavy pointer-chasing and heap fragmentation. `$std::graph::store` exposes contiguous `$vmem` store layouts powered by `CsrGraphEngine` ([database-engine.md](../../engines/database-engine.md)):

| Store Container | Internal Layout | Insert / Update Edge | Neighbor Scan (`deg(v)`) | Space per Graph | Optimal Workload |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`StaticCsrGraph[V, E]`** | `row_ptr[V+1]` (`u64`) + `col_idx[E]` (`u32`) + optional `weights[E]` | Batch rebuild $O(V + E)$ | **$O(\text{deg}(v))$** pure L1/L2 stream | $8V + 4E$ B (+`E` weights) | PageRank, BFS, Louvain, SSSP, HITS |
| **`DirectedCsrGraph[V, E]`** | Dual CSR (outgoing) + CSC (incoming) `$vmem` buffers | Batch rebuild $O(V + E)$ | **$O(\text{out}(v))$** & **$O(\text{in}(v))$** | $16V + 8E$ B | SCC, Bidirectional Dijkstra, Dinic, Dominators |
| **`PackedMemoryGraph[V, E]`** | Cache-oblivious PMA (gapped sorted edge blocks w/ density rebalancer) | **$O(\log^2 E)$ amortized** | **$O(\text{deg}(v))$** contiguous SIMD | $\approx 1.4\times$ CSR | Streaming dynamic edges + fast traversals |
| **`DenseAdjMatrixGraph[V, W]`** | Contiguous matrix aligned to 64B cache lines | **$O(1)$** | **$O(V / W)$** SIMD row scan | $V^2 \cdot \text{sizeof}(W)$ | Floyd-Warshall, dense spectral / cuts |
| **`BitPackedAdjGraph`** | 1 bit per potential edge ($V^2 / 8$ bytes) + hardware `POPCNT` / `TZCNT` | **$O(1)$ bitwise set** | **$O(V / 64)$** `ctz` bitset loop | $V^2 / 8$ B | Dense clique / Bron-Kerbosch / isomorphism (`VF2`) |

```vetra
$cls: "StaticCsrGraph"[V: Hashable + Equatable, E <- f64] {
    $field: $arr[u64] row_offsets;         # Length V + 1
    $field: $arr[u32] col_indices;         # Length E (or 2E for undirected)
    $field: $arr[E]   edge_weights;
    $field: $arr[V]   id_to_vertex;

    $static $method: "from_edge_list"(u64 num_v, &$list[(u32, u32, E)] edges, bool undirected <- true) -> StaticCsrGraph[V, E];
    $mtd:"neighbors_slice"(u32 vid) -> Span[u32];             # O(1) zero-copy contiguous borrow view
    $mtd:"weights_slice"(u32 vid) -> Span[E];
    $mtd:"degree_u32"(u32 vid) -> u32 { $ret ($cslf.row_offsets[vid + 1u64] - $cslf.row_offsets[vid]) as u32; }
    $mtd:"has_edge_binary"(u32 u, u32 v) -> bool;              # O(log deg(u)) on sorted CSR
    $mtd:"to_scipy_csgraph"() -> SparseMat[f64];                 # Zero-copy bridge to $std::linalg::csgraph
}

$cls: "DirectedCsrGraph"[V: Hashable + Equatable, E <- f64] {
    $field: StaticCsrGraph[V, E] out_csr;
    $field: StaticCsrGraph[V, E] in_csc;

    $mtd:"out_neighbors_slice"(u32 vid) -> Span[u32];
    $mtd:"in_neighbors_slice"(u32 vid) -> Span[u32];
    $mtd:"transpose_zero_copy"() -> DirectedCsrGraph[V, E];
}

$cls: "PackedMemoryGraph"[V: Hashable + Equatable, E <- f64] {
    $static $method: "with_vertex_count"(u64 num_v) -> PackedMemoryGraph[V, E];
    $mtd:"insert_edge_pma"(u32 u, u32 v, E weight) -> Result[void, GraphError]; # O(log^2 E) amortized
    $mtd:"erase_edge_pma"(u32 u, u32 v) -> Result[E, EdgeNotFound];
    $mtd:"scan_neighbors_pma"(u32 u, &mut $list[(u32, E)] out_edges) -> u32;
    $mtd:"compact_to_static_csr"() -> StaticCsrGraph[V, E];
}

$cls: "DenseAdjMatrixGraph"[V, W <- f64] {
    $field: u32 vertex_count;
    $static $method: "new"(u32 n, W inf_sentinel) -> DenseAdjMatrixGraph[V, W];
    $mtd:"set"(u32 u, u32 v, W val) -> void;
    $mtd:"get"(u32 u, u32 v) -> W;
}

$cls: "BitPackedAdjGraph" {
    $field: u32 vertex_count;
    $field: u32 words_per_row;
    $static $method: "new"(u32 n) -> BitPackedAdjGraph;
    $mtd:"set_edge"(u32 u, u32 v) -> void;
    $mtd:"has_edge"(u32 u, u32 v) -> bool;
    $mtd:"common_neighbors_popcnt"(u32 u, u32 v) -> u32;        # Hardware SIMD/POPCNT intersection O(V/64)
}

$cls: "CsrBuilder" {
    $static $method: "new"(u64 est_v, u64 est_e) -> CsrBuilder;
    $mtd:"push_raw_edge"(u32 u, u32 v, f64 weight) -> void;
    $mtd:"build_sorted_dedup"(bool undirected <- true) -> StaticCsrGraph[u32, f64];
}
```

---

# 21. ZERO-COPY GRAPH & TREE VIEWS (`$std::graph::view`)

Mirroring NetworkX lazy read-only views with `$borrow_checker` lifetime safety (`$O(1)` construction without cloning edge buffers):

```vetra
$cls: "SubgraphView"[V, E] {
    $mtd:"node_count"() -> u64;
    $mtd:"contains_node"(&V node) -> bool;
    $mtd:"materialize"() -> Graph[V, E];
}

$cls: "EdgeSubgraphView"[V, E] { $mtd:"materialize"() -> Graph[V, E]; }
$cls: "ReversedDiGraphView"[V, E] { $mtd:"materialize"() -> DiGraph[V, E]; }
$cls: "UndirectedView"[V, E] { $mtd:"materialize"() -> Graph[V, E]; }
$cls: "RestrictedView"[V, E] { $mtd:"materialize"() -> Graph[V, E]; }
$cls: "EgoGraphView"[V, E] { $mtd:"radius"() -> u32; $mtd:"materialize"() -> Graph[V, E]; }

# Derived algebraic graph transforms
$fn: "subgraph_view"[V, E](&Graph[V, E] g, &$set[V] nodes) -> SubgraphView[V, E];
$fn: "edge_subgraph_view"[V, E](&Graph[V, E] g, &$set[(V, V)] edges) -> EdgeSubgraphView[V, E];
$fn: "restricted_view"[V, E](&Graph[V, E] g, &$set[V] hide_nodes, &$set[(V, V)] hide_edges) -> RestrictedView[V, E];
$fn: "ego_graph"[V, E](&Graph[V, E] g, &V center, u32 radius <- 1u, bool undirected <- false) -> EgoGraphView[V, E];
$fn: "line_graph"[V, E](&Graph[V, E] g) -> Graph[(V, V), f64];
$fn: "complement"[V, E](&Graph[V, E] g) -> Graph[V, f64];
$fn: "quotient_graph"[V, E](&Graph[V, E] g, &$list[$set[V]] partition) -> Graph[u64, f64];
$fn: "condensation_dag"[V, E](&DiGraph[V, E] g) -> DAG[u64, f64]; # Collapses every SCC into a single vertex
```

---

# 22. EXHAUSTIVE GRAPH & TREE STORE / FILE / WIRE FORMATS (`$std::graph::io` & `$std::tree::io`)

Every format includes streaming parsers (zero unbounded memory spikes) and strict security validation (`GraphFormatParseError` / `TreeSerializationError`, XXE lockouts via `$std::$file::markup`).

## 22.1 Format Matrix

| Format | Extensions | Schema / Features | Backing Codec | Complexity |
| :--- | :--- | :--- | :--- | :--- |
| **Vetra `.vgr` graph and tree storage** ([`std-graphs-vgr-format.md`](std-graphs-vgr-format.md)) | `.vgr` | binary only; struct nodes, struct/dtype/union edges; search-order levels (Dijkstra, A\*) or bfs/dfs; inode form in memory; louds/bp/delta-CSR/column codecs as transport coding; SHA-256 core and full hash | Native `$vmem` mmap (plain) or loader decode (compressed) | **$O(1)$ mount of plain files**, $O(N)$ decode of compressed |
| **Arrow / Parquet Graph** | `.parquet`, `.feather` | Separate vertex/edge tables + partition pruning | `$std::$file::columnar` | $O(N)$ vectorized |
| **GraphML (+ Zlib)** | `.graphml`, `.graphmlz` | Arbitrary typed `<key>`/`<data>`, nested `<graph>` ports, XXE locked | `$std::$file::markup` + `$std::compress` | $O(V+E)$ StAX pull |
| **GEXF** | `.gexf` | Dynamic temporal `<spells>`, `<viz:position>`, Gephi attributes | `$std::$file::markup` | $O(V+E)$ |
| **GML** | `.gml` | Structured hierarchical `[ id label graphics ]` text | Native recursive-descent | $O(V+E)$ |
| **Graphviz DOT** | `.dot`, `.gv` | `graph`/`digraph`, `subgraph cluster_*`, ports, rank, styles | Native lexer | $O(V+E)$ |
| **Pajek NET / LEDA** | `.net`, `.gw` | `*Vertices`, `*Arcs`, `*Edges` / LEDA typed node+edge headers | Native fast scanner | $O(V+E)$ |
| **Matrix Market** | `.mtx` | Coordinate / array, `general` / `symmetric` / `skew-symmetric` | `$std::linalg::sparse` | $O(\text{nnz})$ |
| **DIMACS / SNAP / LGF** | `.gr`, `.col`, `.max`, `.snap`, `.lgf` | 1-based / 0-based `p sp`/`p max` / LEMON `@nodes`/`@arcs` | SIMD line scanner | $O(V+E)$ |
| **EdgeList / AdjList** | `.edgelist`, `.adjlist`, `.csv` | Streaming weighted/multi/attributed edge & adjacency lists | Native SWAR scanner | $O(V+E)$ |
| **JSON Graph Models** | `.json` | `node_link`, `adjacency`, `cytoscape`, `jit`, `tree_data` | `$std::$file::json` | $O(V+E)$ |
| **Newick / NHX / NEXUS / PhyloXML** | `.nwk`, `.nhx`, `.nex`, `.xml` | Phylogenetic trees, branch lengths, bootstrap confidence, `[&&NHX:...]` | Native stack / StAX | **$O(N)$ linear** |
| **Lisp S-Expr & Merkle CBOR** | `.sexp`, `.cbor` | AST/RoseTree bracketed trees & verifiable Merkle inclusion proofs | Native / `$std::encoding` | $O(N)$ / $O(\log N)$ proof |

## 22.2 Reader & Writer Signatures (`$std::graph::io` & `$std::tree::io`)

```vetra
$enum: JsonGraphSchema : u8 { NodeLink = 0, Adjacency = 1, Cytoscape = 2, Jit = 3, TreeData = 4 }

$struct: VgrFileHeader {
    u32 magic;             # 0x5647_5231 ('VGR1')
    u16 version;
    bool directed;
    bool sorted_neighbors;
    u64 vertex_count;
    u64 edge_count;
    u64 row_ptr_offset;
    u64 col_idx_offset;
    u64 weight_offset;
    u32 header_crc32c;
}

$cls: "GraphIo" {
    # Zero-Copy Binary & Columnar Stores
    $static $method: "write_vgr"[V, E](&StaticCsrGraph[V, E] g, str path) -> Result[u64, GraphFormatParseError];
    $static $method: "mmap_read_vgr"[V, E](str path) -> Result[StaticCsrGraph[V, E], GraphFormatParseError];
    $static $method: "write_parquet_graph"[V, E](&PropertyGraph[V, E] g, str nodes_path, str edges_path) -> Result[void, GraphFormatParseError];
    $static $method: "read_parquet_graph"(str nodes_path, str edges_path) -> Result[PropertyGraph[str, Any], GraphFormatParseError];

    # Standard Graph Interchange Formats (NetworkX & igraph Parity)
    $static $method: "read_edgelist"(str path, bool directed <- false, str delimiter <- " ") -> Result[Graph[str, f64], GraphFormatParseError];
    $static $method: "write_edgelist"[V, E](&Graph[V, E] g, str path, str delimiter <- " ") -> Result[void, GraphFormatParseError];
    $static $method: "read_adjlist"(str path, bool directed <- false) -> Result[Graph[str, f64], GraphFormatParseError];
    $static $method: "write_adjlist"[V, E](&Graph[V, E] g, str path) -> Result[void, GraphFormatParseError];
    $static $method: "read_graphml"(str path) -> Result[PropertyGraph[str, Any], GraphFormatParseError];
    $static $method: "write_graphml"[V, E](&PropertyGraph[V, E] g, str path, bool compress_z <- false) -> Result[void, GraphFormatParseError];
    $static $method: "read_gexf"(str path) -> Result[PropertyGraph[str, Any], GraphFormatParseError];
    $static $method: "write_gexf"[V, E](&PropertyGraph[V, E] g, str path) -> Result[void, GraphFormatParseError];
    $static $method: "read_gml"(str path) -> Result[PropertyGraph[str, Any], GraphFormatParseError];
    $static $method: "write_gml"[V, E](&PropertyGraph[V, E] g, str path) -> Result[void, GraphFormatParseError];
    $static $method: "read_dot"(str path) -> Result[PropertyGraph[str, Any], GraphFormatParseError];
    $static $method: "write_dot"[V, E](&Graph[V, E] g, str path, str graph_name <- "G") -> Result[void, GraphFormatParseError];
    $static $method: "read_pajek"(str path) -> Result[Graph[str, f64], GraphFormatParseError];
    $static $method: "write_pajek"[V, E](&Graph[V, E] g, str path) -> Result[void, GraphFormatParseError];
    $static $method: "read_leda"(str path) -> Result[PropertyGraph[str, Any], GraphFormatParseError];
    $static $method: "read_dimacs"(str path) -> Result[DiGraph[u64, f64], GraphFormatParseError];
    $static $method: "read_lgf"(str path) -> Result[DiGraph[u64, f64], GraphFormatParseError];
    $static $method: "read_mtx"(str path) -> Result[StaticCsrGraph[u32, f64], GraphFormatParseError];
    $static $method: "to_json"[V, E](&PropertyGraph[V, E] g, JsonGraphSchema schema <- JsonGraphSchema::NodeLink) -> Result[str, GraphFormatParseError];
    $static $method: "from_json"(str json_text, JsonGraphSchema schema <- JsonGraphSchema::NodeLink) -> Result[PropertyGraph[str, Any], GraphFormatParseError];
}

$cls: "TreeIo" {
    $static $method: "parse_newick"(str nwk_or_nhx) -> Result[RoseTree[str], TreeSerializationError];
    $static $method: "to_newick"[T](&RoseTree[T] root, bool include_lengths <- true, bool nhx_tags <- false) -> str;
    $static $method: "parse_nexus"(str nexus_text) -> Result[$list[RoseTree[str]], TreeSerializationError];
    $static $method: "parse_phyloxml"(str xml_text) -> Result[RoseTree[str], TreeSerializationError];
    $static $method: "to_sexpr"[T](&RoseTree[T] root) -> str;
    $static $method: "from_sexpr"(str sexp) -> Result[RoseTree[str], TreeSerializationError];
    $static $method: "export_merkle_proof_cbor"(&$list[(bool, $arr[u8])] siblings, &$arr[u8] root) -> $buf[u8];
}
```

## 22.3 Additional Formats, Reader Contracts & Streaming Rules

```vetra
$enum: Graph6Variant : u8 { Graph6 = 0, Sparse6 = 1, Digraph6 = 2 }

$cls: "GraphIoExt" {
    # nauty / networkx compact formats (ASCII, 6 bits per char, offset 63)
    $static $method: "read_graph6"(&str text) -> Result[$list[Graph[u64, f64]], GraphFormatParseError];      # one graph per line; header ">>graph6<<" optional
    $static $method: "write_graph6"(&Graph[u64, f64] g, Graph6Variant variant <- Graph6Variant::Graph6) -> Result[str, GraphFormatParseError];
    # multi-line adjacency list and weighted edge list (networkx read_multiline_adjlist / read_weighted_edgelist)
    $static $method: "read_multiline_adjlist"(str path, bool directed <- false, str delimiter <- " ") -> Result[Graph[str, f64], GraphFormatParseError];
    $static $method: "write_multiline_adjlist"[V, E](&Graph[V, E] g, str path, str delimiter <- " ") -> Result[void, GraphFormatParseError];
    $static $method: "read_weighted_edgelist"(str path, bool directed <- false, str delimiter <- " ", str comments <- "#") -> Result[Graph[str, f64], GraphFormatParseError];
    # SNAP / KONECT whitespace edge lists with '#' or '%' comment lines
    $static $method: "read_snap"(str path, bool directed <- true) -> Result[StaticCsrGraph[u32, f64], GraphFormatParseError];
    # JGraphT-style CSV importers: edge list, adjacency list, matrix
    $static $method: "read_csv_edgelist"(str path, u8 delimiter <- 44u8, bool header <- true) -> Result[Graph[str, f64], GraphFormatParseError];
    $static $method: "read_csv_matrix"(str path, u8 delimiter <- 44u8) -> Result[DenseAdjMatrixGraph[u64, f64], GraphFormatParseError];
    # human-readable tree/forest rendering (nx.write_network_text / generate_network_text)
    $static $method: "to_text_forest"[V, E](&DiGraph[V, E] g, u32 max_depth <- 64u) -> str;
    # Graphviz DOT: writer for views and subgraph clusters
    $static $method: "write_dot_clustered"[V, E](&Graph[V, E] g, &$list[$set[V]] clusters, str path) -> Result[void, GraphFormatParseError];
}
```

| Format | Detail | Bound / rule |
| :--- | :--- | :--- |
| graph6 / sparse6 / digraph6 | `N(n)` header: 1 byte for `n <= 62`, `~` + 3 bytes for `n <= 258047`, `~~` + 6 bytes beyond; upper-triangle bit vector (graph6), `(b,x)` run-length pairs (sparse6), full matrix row-major (digraph6) | `n > 2^36-1` -> `GraphFormatParseError` (`format_name = "graph6"`); a trailing `\n` is not data; non-ASCII-63..126 byte rejected with its `line_num` |
| multiline adjlist | `node degree` then `degree` lines `neighbor [attrs]` | degree line count verified; truncated block -> `E8115` |
| SNAP / KONECT | lines starting `#` or `%` skipped; ids may be sparse -> remapped to dense `u32` via a `PropertyMap[u32, u64]` returned in `id_map` | > `u32::MAX` distinct ids -> `ERR_GRAPH_STORE_INDEX_WIDTH_OVERFLOW` |
| CSV | RFC 4180 quoting through [`$std::$file::csv`](../file/std-file-csv-tsv-library.md) | |
| DOT | the lexer accepts `strict`, `node [..]` defaults, HTML-like labels (stored verbatim), `\` line continuation; **never** shells out to Graphviz (rendering is `std-flowchart`/external) | recursion depth for nested `subgraph` capped at 256 |

**Streaming rules (all readers).** Parsers pull fixed 64 KiB chunks from an `$io` async reader, hold at most one logical record plus the output builder in memory, and feed a `CsrBuilder` or `PropertyGraph` incrementally; peak extra memory is `O(max_line_len)` for line formats and `O(depth)` for DOT/GML/Newick. Line length is bounded (`max_line_bytes`, default 16 MiB) to defeat unterminated-line bombs.

**Worked example: SNAP file to frozen `.vgr` with id map.**

```vetra
$import: { $std::graph::io; }

$fn:"ingest_snap"(str src, str dst) -> Result[u64, GraphFormatParseError] {
    $var: StaticCsrGraph[u32, f64] g <- GraphIoExt::read_snap(src, true)?;
    $var: u64 n <- GraphIo::write_vgr(&g, dst)?;
    $ret Ok(n);
}

$test: "graph6_k4_round_trip" {
    $var: Graph[u64, f64] k4 <- Graph[u64, f64]::from_edges([(0u64,1u64,1.0),(0u64,2u64,1.0),(0u64,3u64,1.0),(1u64,2u64,1.0),(1u64,3u64,1.0),(2u64,3u64,1.0)]);
    $var: str enc <- GraphIoExt::write_graph6(&k4, Graph6Variant::Graph6)?;
    assert_eq(enc, "C~");                                  # nauty canonical string of K4
    assert_eq(GraphIoExt::read_graph6(&enc)?[0].number_of_edges(), 6u64);
}
```

---

# 23. COMPLETE CORE CONTRACT: `GraphCore` TRAIT, ATTRIBUTE VIEWS & SHARED METHOD SURFACE

Sections 2 and 3 list the type-specific entry points. The NetworkX `Graph` API, igraph `Graph`/`VertexSeq`/`EdgeSeq`, JGraphT `Graph<V,E>`, Guava `Graph`/`ValueGraph`/`Network` and `petgraph` visit traits all expose a much larger *shared* surface. Vetra specifies it once, as the `GraphCore` family of traits, and every mutable container (`Graph`, `DiGraph`, `MultiGraph`, `MultiDiGraph`, `DAG`, `PropertyGraph`) implements it; frozen stores (`StaticCsrGraph`, `DirectedCsrGraph`, `PackedMemoryGraph`) implement only `GraphRead` (plus `GraphWrite` for `PackedMemoryGraph`).

## 23.1 Traits

```vetra
$trait: GraphRead[V, E] {
    $mtd:"order"() -> u64;                                           # |V|  (nx.Graph.order, igraph vcount)
    $mtd:"size"(Option[str] weight <- None) -> f64;                # |E| or sum of attr `weight` (nx size(weight=))
    $mtd:"is_directed"() -> bool;
    $mtd:"is_multigraph"() -> bool;
    $mtd:"is_frozen"() -> bool;
    $mtd:"contains"(&V node) -> bool;                              # `node in G`
    $mtd:"nodes"() -> NodeView[V, E];                                # live view, O(1) construction
    $mtd:"edges"() -> EdgeView[V, E];
    $mtd:"degree_view"(Option[str] weight <- None) -> DegreeView[V];
    $mtd:"adjacency"() -> $iter[(V, AdjView[V, E])];                 # nx.Graph.adjacency
    $mtd:"get_edge_data"(&V u, &V v) -> Option[&E];
    $mtd:"nbunch_iter"(&$list[V] nbunch) -> Result[$iter[V], GraphStoreError]; # silently skips absent nodes only when `lenient`, else ERR_GRAPH_STORE_NODE_ABSENT_IN_BUNCH
    $mtd:"selfloop_edges"() -> $iter[GraphEdgeRef[V, E]];
    $mtd:"nodes_with_selfloops"() -> $iter[V];
    $mtd:"number_of_selfloops"() -> u64;
    $mtd:"graph_attrs"() -> &$dict[str, Any];                        # graph-level attribute dict (G.graph)
    $mtd:"copy"(bool as_view <- false) -> Self;                    # deep copy; as_view=true -> read-only view (nx G.copy / as_view)
    $mtd:"subgraph"(&$set[V] nodes) -> SubgraphView[V, E];
    $mtd:"edge_subgraph"(&$set[(V, V)] edges) -> EdgeSubgraphView[V, E];
    $mtd:"to_undirected"(bool as_view <- false) -> Graph[V, E];
    $mtd:"to_directed"(bool as_view <- false) -> DiGraph[V, E];
}

$trait: GraphWrite[V, E] {
    $mtd:"add_weighted_edges_from"(&$list[(V, V, f64)] edges, str weight <- "weight") -> void;
    $mtd:"remove_nodes_from"(&$list[V] nodes) -> void;             # absent nodes ignored (nx semantics)
    $mtd:"remove_edges_from"(&$list[(V, V)] edges) -> void;
    $mtd:"clear"() -> void;                                          # drops nodes, edges, graph attrs
    $mtd:"clear_edges"() -> void;                                    # keeps nodes
    $mtd:"update"(&Graph[V, E] other) -> void;                     # union-in-place, attrs of `other` win
    $mtd:"freeze"() -> void;                                         # all later writes -> ERR_GRAPH_STORE_FROZEN_MUTATION
    $mtd:"set_node_attr"(&V node, str key, Any val) -> Result[void, NodeNotFound];
    $mtd:"set_edge_attr"(&V u, &V v, str key, Any val) -> Result[void, EdgeNotFound];
    $mtd:"set_graph_attr"(str key, Any val) -> void;
}

$trait: GraphObserver[V, E] {                       # JGraphT `ListenableGraph` / `GraphListener` parity
    $mtd:"on_vertex_added"(&V node) -> void;
    $mtd:"on_vertex_removed"(&V node) -> void;
    $mtd:"on_edge_added"(&GraphEdgeRef[V, E] edge) -> void;
    $mtd:"on_edge_removed"(&GraphEdgeRef[V, E] edge) -> void;
    $mtd:"on_weight_changed"(&GraphEdgeRef[V, E] edge, f64 old_weight) -> void;
}
```

`nbunch` is the NetworkX term for "a node, or an iterable of nodes"; Vetra has no overloaded single-or-iterable parameter, so every `nbunch` parameter takes `&$list[V]` and a one-node bunch is spelled `&[v]`.

## 23.2 Live attribute views (`NodeView`, `EdgeView`, `DegreeView`, `AdjView`)

All four are `O(1)` to create, borrow the parent through `$borrow_checker` (see Section 13.3 invariant 4), never copy buffers and iterate in the container's insertion order.

| View | Produced by | Operations | Notes |
| :--- | :--- | :--- | :--- |
| `NodeView[V, E]` | `nodes()` | `len`, `contains`, `iter`, `get_attrs(&V) -> Option[&$dict[str, Any]]`, `data(str key, Any default) -> $iter[(V, Any)]`, set algebra (`union`, `intersection`, `difference`, `symmetric_difference`) returning `$set[V]` | `nodes()[v]` raises `ERR_GRAPH_STORE_NODE_ABSENT` as `NodeNotFound` |
| `EdgeView[V, E]` | `edges()` | `len`, `contains(&V, &V)`, `iter`, `data(str key, Any default)`, `nbunch(&$list[V])` (edges incident to a bunch), `keys()` (multigraphs: yields `(u, v, key)`) | undirected edges are yielded once, with `u` the earlier-inserted endpoint |
| `DegreeView[V]` | `degree_view(weight)` | `get(&V) -> Result[f64, NodeNotFound]`, `iter -> (V, f64)`, `max`, `min`, `histogram() -> $list[u64]` | a self-loop counts twice in undirected degree (NetworkX/igraph convention); `weight` sums that attribute |
| `AdjView[V, E]` | `adjacency()`, `adj(&V)` | `neighbors`, `get(&V) -> Option[&E]`, `len` | structurally read-only; to mutate use `GraphWrite` on the parent |

## 23.3 Per-container notes

| Container | Extra semantics beyond `GraphRead`/`GraphWrite` |
| :--- | :--- |
| `Graph` | Parallel `add_edge(u, v, w)` on an existing pair **overwrites** the weight (NetworkX), returns the same `edge_id`. A self-loop is stored once and counted twice in `degree`. |
| `DiGraph` | `add_edge` on an existing ordered pair overwrites; `(u, v)` and `(v, u)` are distinct. `reverse(copy <- true)` returns a new graph; `reverse_view()` is `O(1)`. |
| `MultiGraph` / `MultiDiGraph` | Edge identity is `(u, v, key)`. `add_edge_keyed` with an existing key **replaces** the attribute; `add_edge` auto-allocates key = smallest unused non-negative integer for that pair (NetworkX rule), so `K` must be an integer type for the auto form (`ERR_GRAPH_STORE_KEY_TYPE_MISMATCH` otherwise). |
| `DAG` | Maintains a Pearce-Kelly online topological order `ord: $arr[u32]`; `topological_order` is `O(V)` from the maintained order. |
| `BipartiteGraph` | The two sides are disjoint by construction; `add_bipartite_edge(u, v)` auto-adds missing endpoints to the right side. |
| `HyperGraph` | Edge ids are stable across member edits; `remove_hyperedge` frees the id for reuse only after `compact()`. |
| `PropertyGraph` | Column dtypes are fixed at `define_*_column`; `set_*_attr` with the wrong dtype tag fails `ERR_GRAPH_STORE_ATTR_TYPE_MISMATCH`. |

## 23.4 Worked example: attribute views and set algebra

```vetra
$import: { $std::graph; }

$fn:"hub_report"() -> Result[$list[(str, f64)], GraphStoreError] {
    $var: Graph[str, f64] g <- Graph[str, f64]::new("flights");
    g.add_weighted_edges_from([("AMS", "JFK", 7.2), ("AMS", "LHR", 1.1), ("LHR", "JFK", 7.0), ("JFK", "JFK", 0.0)], "weight");
    g.set_node_attr(&"AMS", "country", "NL")?;

    # weighted degree via live view, no copy of the adjacency
    $var: DegreeView[str] dv <- g.degree_view(Some("weight"));
    $var: $list[(str, f64)] ranked <- $list[(str, f64)]::new();
    $for (node, d) in dv.iter() { ranked.push((node, d)); }
    ranked.sort_by($lambda(a, b): b.1.total_cmp(&a.1));

    # NodeView set algebra
    $var: $set[str] hubs <- g.nodes().intersection(&$set[str]::from(["AMS", "JFK", "XXX"]));
    assert_eq(hubs.len(), 2u);
    assert_eq(g.number_of_selfloops(), 1u64);
    $ret Ok(ranked);
}
```

---

# 24. GRAPH OPERATORS, PRODUCTS, RELABELING, CONTRACTION & CONVERSIONS (`$std::graph::ops`, `$std::graph::convert`)

All operators are pure (inputs `&`), return a freshly owned graph in `$tier2_dram` and run `COMPUTE` on the calling lane; results above 2^22 edges chunk across `$worker_pool` lanes and are exposed through `*_async` twins returning `$handle[Result[T, GraphStoreError]]`.

## 24.1 Binary operators and products

| Function | Semantics (NetworkX / igraph / JGraphT / Boost equivalent) | Complexity | Failure |
| :--- | :--- | :--- | :--- |
| `union(&G, &H, str rename_g <- "", str rename_h <- "")` | node-disjoint required after renaming (`nx.union`, `Graph.union`) | `O(V+E)` | `ERR_GRAPH_STORE_NODE_SETS_NOT_DISJOINT` |
| `disjoint_union(&G, &H)` | relabel to integers `0..|G|+|H|` first (`nx.disjoint_union`, `Graph.disjoint_union`) | `O(V+E)` | - |
| `compose(&G, &H)` | node/edge union, attrs of `H` win (`nx.compose`) | `O(V+E)` | - |
| `compose_all(&$list[Graph])` | left fold of `compose` | `O(sum)` | empty list -> `ERR_GRAPH_STORE_EMPTY_ARGUMENT` |
| `intersection(&G, &H)` | edges present in both over the common node set (`nx.intersection`) | `O(min)` | - |
| `difference(&G, &H)` | edges of `G` not in `H`; same node set required (`nx.difference`) | `O(E)` | `ERR_GRAPH_STORE_NODE_SETS_DIFFER` |
| `symmetric_difference(&G, &H)` | edges in exactly one; same node set required | `O(E)` | `ERR_GRAPH_STORE_NODE_SETS_DIFFER` |
| `full_join(&G, &H)` | union plus all `G x H` edges (`nx.full_join`) | `O(V_G V_H)` | - |
| `cartesian_product(&G, &H)` | `(u,x)~(v,y)` iff `u=v & x~y` or `x=y & u~v` (`nx.cartesian_product`, `Graph.product`) | `O(V_G E_H + V_H E_G)` | - |
| `tensor_product` (a.k.a. categorical) | `(u,x)~(v,y)` iff `u~v & x~y` | `O(E_G E_H)` | - |
| `strong_product` | cartesian OR tensor edges | `O(...)` | - |
| `lexicographic_product` | `(u,x)~(v,y)` iff `u~v` or `u=v & x~y` | `O(E_G V_H^2 + V_G E_H)` | - |
| `rooted_product(&G, &H, &V root)` | copy of `H` hung at `root` of every node of `G` | `O(V_G V_H)` | `ERR_GRAPH_STORE_ROOT_NOT_FOUND` |
| `corona_product(&G, &H)` | one copy of `H` per node of `G`, node joined to every vertex of its copy | `O(V_G (V_H + E_H))` | - |
| `power(&G, u32 k)` | edge `u~v` iff `dist(u,v) <= k` (`nx.power`) | `O(V (V+E))` | `k = 0` -> `ERR_GRAPH_STORE_EMPTY_ARGUMENT` |
| `transitive_closure(&DiGraph, bool reflexive <- false)` | reachability closure (`nx.transitive_closure`) | `O(V (V+E))` via bitset BFS on `BitPackedAdjGraph` | - |
| `reverse(&DiGraph, bool copy <- true)` | edge reversal | `O(E)` | - |

Node labels of products are tuples `(V, V2)`, so the result type is `Graph[(V, V2), f64]`.

## 24.2 Relabeling, contraction, line graphs

```vetra
$fn:"relabel_nodes"[V, W, E](&Graph[V, E] g, Fn[W(&V)] mapping, bool copy <- true) -> Result[Graph[W, E], GraphStoreError];
$fn:"convert_node_labels_to_integers"[V, E](&Graph[V, E] g, u64 first_label <- 0u64, NodeOrder ordering <- NodeOrder::Default, bool label_attribute <- false) -> Graph[u64, E];
$fn:"contracted_nodes"[V, E](&Graph[V, E] g, &V u, &V v, bool self_loops <- true) -> Result[Graph[V, E], GraphStoreError];
$fn:"contracted_edge"[V, E](&Graph[V, E] g, &V u, &V v, bool self_loops <- true) -> Result[Graph[V, E], GraphStoreError];
$fn:"identified_nodes"[V, E](&Graph[V, E] g, &V u, &V v) -> Result[Graph[V, E], GraphStoreError];   # alias of contracted_nodes
$fn:"induced_subgraph"[V, E](&Graph[V, E] g, &$set[V] nodes) -> Graph[V, E];                          # materialized (igraph induced_subgraph)
$fn:"edge_boundary"[V, E](&Graph[V, E] g, &$set[V] s, Option[&$set[V]] t <- None) -> $iter[GraphEdgeRef[V, E]];
$fn:"node_boundary"[V, E](&Graph[V, E] g, &$set[V] s, Option[&$set[V]] t <- None) -> $set[V];
```

- `relabel_nodes` with `copy <- false` rewrites in place only for the `Graph`/`DiGraph` hash-adjacency stores; if the mapping is not injective (two old labels -> one new label) it **fails** with `ERR_GRAPH_STORE_RELABEL_COLLISION` instead of silently merging (NetworkX merges; use `contracted_nodes` for the merging semantics). Cyclic relabel chains (`a->b, b->a`) are resolved by the copy path only.
- `NodeOrder` is `$enum: NodeOrder : u8 { Default = 0, Sorted = 1, IncreasingDegree = 2, DecreasingDegree = 3 }`; `Sorted` requires `V: Orderable`.
- `contracted_nodes` merges `v` into `u`; edges of `v` are redirected, parallel edges collapse for simple graphs (weights summed under `merge_weight <- Sum` in the `GraphContractOptions` struct) and are kept for multigraphs. The `contraction` attribute stores the absorbed node's attribute dict.

## 24.3 Conversions (`$std::graph::convert`)

| Direction | Function | Notes |
| :--- | :--- | :--- |
| to dense | `to_matrix(&Graph, Option[&$list[V]] nodelist <- None, str weight <- "weight", f64 nonedge <- 0.0) -> Mat[f64]` | `nx.to_numpy_array`; `nodelist` fixes the row order, `nonedge` fills absent entries (`+inf` for shortest-path use) |
| from dense | `from_matrix(&Mat[f64] m, bool directed <- false, f64 nonedge <- 0.0) -> Graph[u64, f64]` | `nx.from_numpy_array`; rectangular -> `ERR_GRAPH_STORE_MATRIX_NOT_SQUARE` |
| to sparse | `to_sparse(&Graph, ...) -> SparseMat[f64]` (CSR) and `StaticCsrGraph::to_scipy_csgraph` | zero-copy when `V = u32` |
| from sparse | `from_sparse(&SparseMat[f64], bool directed <- false) -> StaticCsrGraph[u32, f64]` | `scipy.sparse.csgraph`/`nx.from_scipy_sparse_array` |
| dicts | `to_dict_of_dicts`, `from_dict_of_dicts`, `to_dict_of_lists`, `from_dict_of_lists`, `to_edgelist`, `from_edgelist` | NetworkX `convert` module |
| dataframes | `from_dataframe_edgelist(&DataFrame df, str source, str target, Option[$list[str]] edge_attrs <- None) -> PropertyGraph[str, Any]` / `to_dataframe_edgelist` | `nx.from_pandas_edgelist`; delegates to [`std-dataframe-library.md`](../db/std-dataframe-library.md) |
| igraph | `from_incidence`, `from_adjacency(&Mat, AdjMode mode)` with `$enum: AdjMode : u8 { Directed = 0, Undirected = 1, Max = 2, Min = 3, Upper = 4, Lower = 5, Plus = 6 }` | `Graph.Adjacency(matrix, mode=...)` |
| Boost/Guava | `Graph::from_edges`, `Graph::from_endpoint_pairs(&$list[EndpointPair[V]])` | `EndpointPair` is `$struct: EndpointPair[V] { V u; V v; bool ordered; }` |
| Arrow | `PropertyGraph::to_arrow_tables` (Section 2) and `from_arrow_tables` | zero-copy column adoption |

`SparseMat` and `Mat` are the containers from [`std-linalg-vectors-matrices-library.md`](../math/std-linalg-vectors-matrices-library.md). No conversion pickles anything: `nx.write_gpickle`/`read_gpickle` have no Vetra equivalent (N-A: arbitrary-code deserialization is forbidden, see `.vgr`).

## 24.4 Worked example: product, closure and relabel round trip

```vetra
$import: { $std::graph; $std::graph::ops; $std::graph::convert; }

$test: "graph_ops_grid_via_cartesian_product" {
    $var: Graph[u64, f64] path3 <- Graph[u64, f64]::from_edges([(0u64, 1u64, 1.0), (1u64, 2u64, 1.0)]);
    $var: Graph[(u64, u64), f64] grid <- cartesian_product(&path3, &path3);
    assert_eq(grid.number_of_nodes(), 9u64);
    assert_eq(grid.number_of_edges(), 12u64);                 # 2 * 3 * 2

    $var: Graph[u64, f64] ints <- convert_node_labels_to_integers(&grid, 0u64, NodeOrder::Sorted, true);
    $var: Mat[f64] a <- to_matrix(&ints, None, "weight", 0.0);
    assert_eq(a.rows(), 9u);
    assert_true(a.is_symmetric(0.0));

    $var: DiGraph[u64, f64] chain <- DiGraph[u64, f64]::new("chain");
    chain.add_edge(0u64, 1u64, 1.0); chain.add_edge(1u64, 2u64, 1.0);
    assert_true(transitive_closure(&chain, false).has_edge(&0u64, &2u64));
}
```

---

# 25. ADDITIONAL STORES, NODE ORDER, PROPERTY MAPS & EXTERNAL-LIBRARY MAPPING

## 25.1 Stable-index graph, edge-list store, property maps

```vetra
$enum: NodeOrder_Policy : u8 { InsertionOrder = 0, SortedByKey = 1, Unordered = 2 }   # Guava ElementOrder; default InsertionOrder (makes nx.OrderedGraph N-A)

$cls: "SlotGraph"[N, E] {                    # petgraph StableGraph: indices stay valid after removals
    $static $method: "new"() -> SlotGraph[N, E];
    $mtd:"add_node"(N weight) -> u32;                                   # returns slot index; reuses freed slots LIFO
    $mtd:"remove_node"(u32 slot) -> Result[N, GraphStoreError];         # ERR_GRAPH_STORE_SLOT_FREE if already free
    $mtd:"add_edge"(u32 a, u32 b, E weight) -> Result[u32, GraphStoreError];
    $mtd:"node_weight"(u32 slot) -> Option[&N];
    $mtd:"slot_count"() -> u32;                                           # high-water mark, not live count
    $mtd:"compact"() -> $dict[u32, u32];                                  # returns old->new remap; invalidates outstanding slots
}

$cls: "EdgeListStore"[V, E] {                # Boost edge_list / SNAP-style flat (u, v, w) array, 12 B/edge for u32+f32
    $static $method: "from_sorted"(&$arr[(u32, u32)] pairs, Option[&$arr[E]] w) -> Result[EdgeListStore[V, E], GraphStoreError];
    $mtd:"iter"() -> $iter[(u32, u32, E)];
    $mtd:"to_csr"(bool undirected <- true) -> StaticCsrGraph[V, E];     # O(E) counting sort
}

$cls: "PropertyMap"[K, T] {                  # Boost property_map: typed side table keyed by vertex/edge index
    $static $method: "new"(u64 capacity, T default_val) -> PropertyMap[K, T];
    $mtd:"get"(K key) -> T;
    $mtd:"put"(K key, T val) -> void;
    $mtd:"as_span"() -> Span[T];                                          # contiguous, SIMD-friendly, 64B aligned
}

$struct: GraphContractOptions { str merge_weight <- "sum"; bool keep_contraction_attr <- true; }
```

`PropertyMap[u32, T]` over a `StaticCsrGraph` is a flat `$arr[T]` in `$tier0_cache`/`$tier2_dram`; algorithms in [`std-algorithms-library.md`](std-algorithms-library.md) take their working arrays (distance, color, parent, low-link) as `PropertyMap`s so callers can reuse buffers between runs (zero allocation in steady state).

## 25.2 Mapping of upstream containers

| Upstream | Vetra | Notes |
| :--- | :--- | :--- |
| networkx `Graph/DiGraph/MultiGraph/MultiDiGraph` | same names | 1:1 |
| networkx `OrderedGraph` family | N-A | every container iterates in insertion order |
| networkx `GraphMatrix`, `to_numpy_array` | `DenseAdjMatrixGraph`, `to_matrix` | |
| networkx `nx.freeze`, `is_frozen` | `GraphWrite::freeze`, `GraphRead::is_frozen` | |
| networkx `subgraph_view`, `reverse_view`, `restricted_view` | Section 4 | |
| igraph `Graph(n, edges, directed)` | `Graph::from_edges` (Section 7.3 `from_edgelist`) | vertex ids dense `u32` -> use `StaticCsrGraph[u32, E]` |
| igraph `VertexSeq` / `EdgeSeq` selectors | `NodeView` / `EdgeView` `.data()` and `PropertyGraph::filter_vertices_by_label` | no string-eval selector language |
| Boost `adjacency_list<vecS,vecS>` | `PackedMemoryGraph` or `StaticCsrGraph` | |
| Boost `adjacency_matrix` | `DenseAdjMatrixGraph` / `BitPackedAdjGraph` | |
| Boost `compressed_sparse_row_graph` | `StaticCsrGraph` | |
| Boost `edge_list`, `filtered_graph`, `reverse_graph`, `labeled_graph` | `EdgeListStore`, `SubgraphView`/`RestrictedView`, `ReversedDiGraphView`, `Graph[Label, E]` | |
| Boost `subgraph<>` (hierarchical) | N-A | use nested `SubgraphView`s |
| petgraph `Graph`, `StableGraph`, `GraphMap`, `MatrixGraph`, `Csr` | `DiGraph`, `SlotGraph`, `Graph[V,E]` (hashable V), `DenseAdjMatrixGraph`, `StaticCsrGraph` | |
| petgraph visit traits (`IntoNeighbors`, `Visitable`) | `GraphRead` + `PropertyMap` | |
| JGraphT `Graph`, builders, `AsUnmodifiableGraph`, `AsUndirectedGraph`, `AsWeightedGraph`, `AsSubgraph`, `EdgeReversedGraph` | `Graph`, `from_edges`, `freeze`/`copy(as_view)`, `UndirectedView`, weights via `PropertyMap`, `SubgraphView`, `ReversedDiGraphView` | |
| JGraphT `ListenableGraph` | `GraphObserver` | observers run on the mutating lane before the call returns |
| JGraphT `Specifics` strategy | `StoreBackingKind` | |
| Guava `Graph`, `ValueGraph`, `Network` | `Graph[V, ()]`, `Graph[V, E]`, `MultiGraph` | `Network` edges are first-class objects: `GraphEdgeRef.edge_id` |
| Guava `ElementOrder`, `EndpointPair` | `NodeOrder_Policy`, `EndpointPair` | |
| Guava `Graphs.transitiveClosure/reachableNodes/inducedSubgraph/transpose/copyOf` | `transitive_closure`, algorithms doc `descendants`, `induced_subgraph`, `reverse`, `copy` | |

---

# 26. EXECUTION MODEL, ERRORS (`GraphStoreError`, `E8160..E8179`) & LEGACY CODE MAP

## 26.1 Execution classes

| API group | Class | Rationale |
| :--- | :--- | :--- |
| Container mutation/query (`add_edge`, `neighbors`, views) | in-lane `COMPUTE`, no scheduling point | pure memory operations on an exclusive/shared borrow |
| `freeze_to_csr`, `compact_to_static_csr`, `CsrBuilder::build_sorted_dedup`, operators of Section 7 above 2^22 edges | `ASYNC` via `*_async` twins -> `$handle[Result[T, GraphStoreError]]`, completes through `$intr_cycle`; the plain form is the `$await`-ed convenience twin | long loops yield to `$tc` every 64K edges |
| `GraphIo::*read*`, `*write*`, `mmap_read_vgr`, `to_json`/`from_json` | `ASYNC` (file/DMA completion through `$intr`; `mmap` first-touch faults handled by the `$vmem` pager) | no blocking syscalls on the lane |
| `.vgr` header CRC32C verification | part of the mount, not a SYNC-GATE | |
| Strict durability (`write_vgr(..., durable <- true)`) | **SYNC-GATE** only for the final `fdatasync`-class durability fence; everything before it is async | one of the permitted minimal gates |

The signatures printed in Sections 2-5 are the `$await`-ed twins; the async twins add a `_async` suffix and wrap the return type in `$handle[...]`. This keeps the tables short without hiding the class.

## 26.2 `GraphStoreError`

```vetra
@error_band("E8160..E8179")
$enum: GraphStoreError : u16 {
    ERR_GRAPH_STORE_FROZEN_MUTATION        = 8160,   # write to a frozen graph / mmap-readonly store
    ERR_GRAPH_STORE_NODE_ABSENT_IN_BUNCH   = 8161,   # nbunch contains a node not in the graph (strict mode)
    ERR_GRAPH_STORE_KEY_TYPE_MISMATCH      = 8162,   # auto-keyed add_edge on a non-integer key type
    ERR_GRAPH_STORE_ATTR_TYPE_MISMATCH     = 8163,   # PropertyGraph column dtype mismatch
    ERR_GRAPH_STORE_RELABEL_COLLISION      = 8164,   # non-injective relabel_nodes
    ERR_GRAPH_STORE_NODE_SETS_NOT_DISJOINT = 8165,   # union() on overlapping node sets
    ERR_GRAPH_STORE_NODE_SETS_DIFFER       = 8166,   # difference/symmetric_difference on different node sets
    ERR_GRAPH_STORE_ROOT_NOT_FOUND         = 8167,
    ERR_GRAPH_STORE_EMPTY_ARGUMENT         = 8168,   # compose_all([]), power(g, 0)
    ERR_GRAPH_STORE_MATRIX_NOT_SQUARE      = 8169,
    ERR_GRAPH_STORE_SLOT_FREE              = 8170,   # SlotGraph slot already free / out of range
    ERR_GRAPH_STORE_INDEX_WIDTH_OVERFLOW   = 8171,   # u32 col_idx cannot address > 2^32-1 vertices; use the u64 store variant
    ERR_GRAPH_STORE_UNSORTED_INPUT         = 8172,   # EdgeListStore::from_sorted on unsorted pairs
    ERR_GRAPH_STORE_FORMAT_VERSION         = 8173,   # unknown major .vgr version
    ERR_GRAPH_STORE_TIER_UNAVAILABLE       = 8174,   # requested $vmem tier not provisioned (e.g. $tier3_cxl absent)
    ERR_GRAPH_STORE_PMA_DENSITY            = 8175,   # PMA rebalancer cannot satisfy density bounds under quota
    ERR_GRAPH_STORE_VERTEX_ABSENT          = 8176,   # dense index out of range in a Csr/PMA store
    ERR_GRAPH_STORE_OBSERVER_PANIC         = 8177    # GraphObserver callback failed; mutation is rolled back
}
```

> **Convention (`ERR-RANGE`)**: `GraphStoreError` carries `@error_band("E8160..E8179")` inside the `E8100`-`E8199` graph block of [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8; members 8178-8179 are free. Container errors that already have a legacy code keep it: `NodeNotFound` (`E8105`), `EdgeNotFound` (`E8106`), `CycleDetectedError` (`E8108`), `GraphFormatParseError` (`E8115`), `TreeSerializationError` (`E8116`), `GraphError` (`E8101`) from [`std-errors-library.md`](../core/std-errors-library.md) Section 13.6; algorithm errors (`NetworkXNoPath`, `NegativeCycleError`, ...) are returned by the algorithms package and `GraphAlgoError` (`E8130..E8159`). Registry row for §8.12 pending (post-pass).

## 26.3 Legacy code to API map

| Legacy struct (code) | Raised by in this document |
| :--- | :--- |
| `GraphError` (`E8101`) | generic container invariant violation |
| `NodeNotFound` (`E8105`) | any node lookup on a missing key; `NodeView[v]`; `degree`, `neighbors` |
| `EdgeNotFound` (`E8106`) | `remove_edge`, `remove_edge_keyed`, `erase_edge_pma`, `hyperedge_members` |
| `CycleDetectedError` (`E8108`) | `DAG::add_edge_checked`, `add_edges_batch` |
| `MerkleProofVerificationError` (`E8113`) | `export_merkle_proof_cbor` / `.vgr` Merkle root (Section 5) |
| `GraphFormatParseError` (`E8115`) | every `GraphIo` reader/writer; carries `format_name`, `line_num` |
| `TreeSerializationError` (`E8116`) | every `TreeIo` function |

---

# 27. VETRA `$vmem` TIER OPTIMIZATION MATRIX FOR GRAPHS & TREES

| Workload / Structure | Target `$vmem` Tier | Mechanism & Complexity Benefit |
| :--- | :--- | :--- |
| **Frontier Bitsets, Small B-Tree Roots, Fenwick BIT Roots, `DisjointSetForest` top ranks** | **`$tier0_cache`** | 64B cache-line aligned arrays eliminate DRAM latency during BFS frontiers and Dijkstra/A* inner loops |
| **Hot `StaticCsrGraph` / `DirectedCsrGraph` / `BPlusTree` / `PropertyGraph` index** | **`$tier2_dram`** (2MB HugePages) | Eliminates 4KB OS TLB thrashing on random vertex `row_offsets[u]` probes ($O(1)$ TLB hit) |
| **Billion-Edge Web/Social Graphs & Compressed Sparse Columns** | **`$tier3_cxl`** | Disaggregated CXL expansion keeps high-fanout graph topologies addressable without OOM |
| **Cold Historical Edge Attributes & Temporal Graph Snapshots** | **`$tier4_zram`** | Transparent LZ4 compression shrinks idle property columns by ~2–4x |
| **Zero-Copy `.vgr` Mmap & Parquet Property Stores** | **`$tier5_storage`** | Direct page-cache / NVMe DMA slice mount with **$O(1)$** startup load |

---

# 28. FORMAL STATE MACHINE (`$stmac`): GRAPH STORE LIFECYCLE (`graph_storage_lifecycle_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_graph_empty         { $id: 0; u64 allocated_bytes; }
$struct: $state_graph_building      { $id: 1; u64 dynamic_nodes; u64 dynamic_edges; }
$struct: $state_graph_csr_frozen    { $id: 2; u64 vertex_count; u64 edge_count; bool sorted_csr; }
$struct: $state_graph_mutating_pma  { $id: 3; f32 fill_density; u64 rebalances; }
$struct: $state_graph_mmap_readonly { $id: 4; u32 crc32c_tag; u64 mapped_bytes; }
$struct: $state_graph_corrupted     { $id: 5; str error_code; str detail; }

$stmac: ($name <- "graph_storage_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_graph_empty;

    $transition: ($from <- &$state_graph_empty,        $to <- &$state_graph_building,      $guard <- (first_node_or_edge_added == true)) { $current_state <- &$state_graph_building; }
    $transition: ($from <- &$state_graph_building,     $to <- &$state_graph_csr_frozen,    $guard <- (freeze_to_csr_called == true))     { $current_state <- &$state_graph_csr_frozen; }
    $transition: ($from <- &$state_graph_building,     $to <- &$state_graph_mutating_pma,  $guard <- (pma_streaming_enabled == true))    { $current_state <- &$state_graph_mutating_pma; }
    $transition: ($from <- &$state_graph_mutating_pma, $to <- &$state_graph_csr_frozen,    $guard <- (compact_requested == true))        { $current_state <- &$state_graph_csr_frozen; }
    $transition: ($from <- &$state_graph_empty,        $to <- &$state_graph_mmap_readonly, $guard <- (mmap_vgr_opened == true))          { $current_state <- &$state_graph_mmap_readonly; }
    $transition: ($from <- &$state_graph_mmap_readonly,$to <- &$state_graph_corrupted,     $guard <- (crc_mismatch_detected == true))    { $current_state <- &$state_graph_corrupted; }
}
```

---

# 29. COMPLETE EXPORT DECLARATIONS (`$export`) & WORKED EXAMPLE

```vetra
$export: {
    $enum:   { GraphDirectionality, MultiEdgePolicy, SelfLoopPolicy, StoreBackingKind, JsonGraphSchema, Graph6Variant, NodeOrder, NodeOrder_Policy, AdjMode, GraphStoreError },
    $struct: { GraphEdgeRef, GraphProperties, VgrFileHeader, EndpointPair, GraphContractOptions, $state_graph_empty, $state_graph_building, $state_graph_csr_frozen, $state_graph_mutating_pma, $state_graph_mmap_readonly, $state_graph_corrupted },
    $obj:    { Graph, DiGraph, MultiGraph, MultiDiGraph, DAG, BipartiteGraph, HyperGraph, PropertyGraph, StaticCsrGraph, DirectedCsrGraph, PackedMemoryGraph, DenseAdjMatrixGraph, BitPackedAdjGraph, CsrBuilder, SubgraphView, EdgeSubgraphView, ReversedDiGraphView, UndirectedView, RestrictedView, EgoGraphView, GraphIo, TreeIo, GraphIoExt, SlotGraph, EdgeListStore, PropertyMap, NodeView, EdgeView, DegreeView, AdjView },
    $trait:  { GraphRead, GraphWrite, GraphObserver },
    $fn:     { subgraph_view, edge_subgraph_view, restricted_view, ego_graph, line_graph, complement, quotient_graph, condensation_dag,
               union, disjoint_union, compose, compose_all, intersection, difference, symmetric_difference, full_join,
               cartesian_product, tensor_product, strong_product, lexicographic_product, rooted_product, corona_product, power,
               transitive_closure, reverse, relabel_nodes, convert_node_labels_to_integers, contracted_nodes, contracted_edge,
               identified_nodes, induced_subgraph, edge_boundary, node_boundary,
               to_matrix, from_matrix, to_sparse, from_sparse, to_dict_of_dicts, from_dict_of_dicts, to_dict_of_lists,
               from_dict_of_lists, to_edgelist, from_edgelist, from_dataframe_edgelist, to_dataframe_edgelist },
    $stmac:  { graph_storage_lifecycle_fsm }
};
```

```vetra
at $env:$path::$default <- "std.graph" get { "DiGraph", "StaticCsrGraph", "GraphIo", "condensation_dag" }

$fn:"build_freeze_and_persist_graph"() -> Result[u64, GraphFormatParseError] {
    $var: DiGraph[str, f64] net <- DiGraph[str, f64]::new("service_mesh");
    net.add_edge("gateway", "auth", 1.2);
    net.add_edge("auth", "ledger", 0.8);
    net.add_edge("gateway", "ledger", 2.5);

    # Collapse cycles to condensation DAG & freeze to cache-optimal CSR binary .vgr store
    $var: StaticCsrGraph[str, f64] csr <- net.freeze_to_csr();
    $var: u64 bytes_written <- GraphIo::write_vgr(&csr, "./service_mesh.vgr")?;
    $ret Ok(bytes_written);
}
```

---

# 30. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 30.1 Cross-Language Parity Map

| Capability | C / C++ (Boost Graph / LEMON / igraph) | Python (NetworkX / graph-tool / Bio.Phylo) | Rust (`petgraph` / `graph_builder`) | Java (JGraphT / Guava `Graph`) | Vetra `$std::graph` / `store` / `io` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Mutable graphs & multigraphs | `adjacency_list`, `ListDigraph` | `nx.Graph`, `DiGraph`, `MultiGraph`, `MultiDiGraph` | `UnGraph`, `DiGraph`, `GraphMap` | `SimpleGraph`, `DirectedMultigraph` | `Graph`, `DiGraph`, `MultiGraph`, `MultiDiGraph`, `DAG`, `BipartiteGraph`, `HyperGraph` |
| High-speed CSR / PMA | `compressed_sparse_row_graph` | `scipy.sparse.csgraph`, `graph-tool` | `Csr` (`petgraph`), `graph_builder` | `CSRGraph` | `StaticCsrGraph`, `DirectedCsrGraph`, `PackedMemoryGraph`, `BitPackedAdjGraph` |
| Lazy zero-copy views | `filtered_graph`, `reverse_graph` | `nx.subgraph`, `reverse`, `ego_graph` | `Reversed`, `EdgeFiltered` | `AsSubgraph`, `EdgeReversedGraph` | `SubgraphView`, `EdgeSubgraphView`, `ReversedDiGraphView`, `EgoGraphView` |
| Graph interchange I/O | `read_graphviz`, `read_graphml` | `read_graphml`, `read_gexf`, `read_gml`, `read_edgelist` | `dot`, `graphml` crates | `GraphMLExporter`, `DOTImporter` | `GraphIo` (`.vgr`, Parquet, GraphML, GEXF, GML, DOT, Pajek, MTX, DIMACS, JSON) |
| Phylogenetic / tree I/O | custom | `Bio.Phylo` Newick / NEXUS / PhyloXML | `newick` | `Forester` | `TreeIo` (Newick, NHX, NEXUS, PhyloXML, S-Expr, Merkle CBOR) |
| Operators & products | igraph `union`, `product` | `nx.union`, `compose`, `cartesian_product`, `power` | `petgraph::algo` (partial) | JGraphT `GraphUnion` | Section 7 (`union`..`power`, `transitive_closure`) |
| Attribute views | igraph `VertexSeq` | `G.nodes(data=True)`, `G.degree(weight=)` | `node_weight` | `Graph.nodes()` | `NodeView`, `EdgeView`, `DegreeView`, `AdjView` (Section 6.2) |
| Graph observers | Boost visitors | n/a | n/a | JGraphT `ListenableGraph` | `GraphObserver` |
| Compact text formats | nauty `geng` | `read_graph6`, `read_sparse6` | n/a | JGraphT `Graph6Sparse6Importer` | `GraphIoExt::read_graph6` (Section 5.3) |

## 30.2 Container & I/O Contract Matrix

| Component | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `Graph` / `DiGraph` | `O(1)` avg `add_node`/`add_edge`; `O(deg(v))` `remove_node` | Owns adjacency hash tables in `$tier2_dram` | Concurrent read-only operations safe; mutating operations exclusive | `NodeNotFound`, `EdgeNotFound` |
| `DAG::add_edge_checked` | `O(1)` avg, `O(V + E)` worst (Pearce–Kelly) | Owns `DiGraph` + topological order | Exclusive (mutating operation) | `CycleDetectedError` |
| `StaticCsrGraph::neighbors_slice` | `O(1)` slice borrow | Returns zero-copy `Span[u32]` into `$tier2_dram`/`$tier3_cxl` | Concurrent reads safe (read-only operation) | — |
| `PackedMemoryGraph::insert_edge_pma` | `O(log² E)` amortized | Gapped sorted `$vmem` slabs (~1.4× CSR) | Exclusive (mutating operation) | `GraphError` |
| `BitPackedAdjGraph::common_neighbors_popcnt` | `O(V / 64)` (`POPCNT`) | `V² / 8` bytes aligned to 64B cache lines | Concurrent reads safe | — |
| `GraphIo::mmap_read_vgr` | `O(1)` mount (`mmap`) + CRC32C header check | Read-only `$tier5_storage` `$vmem` map | Concurrent reads safe across processes | `GraphFormatParseError` |
| `TreeIo::parse_newick` | `O(N)` linear stack parser | Owns `RoseTree[str]` | Pure; thread-safe | `TreeSerializationError` |

## 30.3 Edge Cases & Security Invariants

1. **XXE & entity-expansion lockout**: `GraphIo::read_graphml`, `read_gexf`, and `TreeIo::parse_phyloxml` disable external DTDs and entity expansion (`$std::$file::markup`), rejecting XML bombs with `GraphFormatParseError` / `TreeSerializationError`.
2. **Corrupt `.vgr` header (`CRC32C`)**: `GraphIo::mmap_read_vgr` verifies `VgrFileHeader::header_crc32c` and bounds-checks `row_ptr_offset`, `col_idx_offset`, and `weight_offset` against file length before mapping, transitioning `graph_storage_lifecycle_fsm` to `$state_graph_corrupted` on mismatch.
3. **Self-loops in `DAG` and `BipartiteGraph`**: `DAG::add_edge_checked(u, u, w)` always fails with `CycleDetectedError`; `BipartiteGraph` enforces disjoint left/right vertex sets.
4. **View lifetime safety**: `SubgraphView`, `ReversedDiGraphView`, and `Span[u32]` from `neighbors_slice` borrow the underlying graph via `$borrow_checker`—mutating the parent graph while a view is live is rejected at compile time.
5. **Duplicate edges in `CsrBuilder::build_sorted_dedup`**: sorts neighbor lists per vertex and deduplicates parallel `(u, v)` edges deterministically.
6. **Self-loop degree**: an undirected self-loop contributes `2` to `degree`; in `StaticCsrGraph` built with `undirected <- true` a self-loop `(v, v)` is stored **once** (not mirrored) so `col_indices` length is `2E - L` for `L` loops.
7. **Weights and NaN**: containers accept a NaN weight (attribute semantics) but `CsrBuilder::build_sorted_dedup` rejects it with `ERR_GRAPH_STORE_ATTR_TYPE_MISMATCH` because NaN breaks the dedup tie-break; `+inf` is a legal "non-edge" sentinel only in `DenseAdjMatrixGraph`.
8. **Index width**: `StaticCsrGraph[V, E]` uses `u32` column ids and `u64` `row_offsets`. A graph with more than `2^32 - 1` vertices must use the `u64` store variant selected by `CsrBuilder::new(est_v, ..)` with `est_v > 4294967295`, otherwise `ERR_GRAPH_STORE_INDEX_WIDTH_OVERFLOW`.
9. **Observers and views**: a `GraphObserver` callback that mutates the graph it observes is rejected at compile time (the exclusive borrow of the graph by the mutating operation is already held); a failing callback rolls back the mutation (`ERR_GRAPH_STORE_OBSERVER_PANIC`).
10. **Determinism**: iteration order is insertion order for hash-adjacency containers and ascending vertex id for CSR/PMA, so `GraphIo` writers and `to_text_forest` are byte-deterministic for identical build sequences.

## 30.4 Worked Example — `DAG` Cycle Guard + `PackedMemoryGraph` + `.vgr` Mmap + `TreeIo`

```vetra
$import: { $std::graph; $std::graph::store; $std::graph::io; $std::tree::io; }

$fn: dag_pma_and_tree_io_demo() -> Result[void, GraphError] {
    # 1. Cycle-enforced DAG
    $var: DAG[str, f64] dag <- DAG[str, f64]::new();
    dag.add_edge_checked("a", "b", 1.0)?;
    $match: dag.add_edge_checked("b", "a", 1.0) {
        Err(_cyc) => { /? CycleDetectedError caught deterministically ?/ },
        Ok(_)     => $fail("back-edge in DAG must fail"),
    }

    # 2. Streaming PMA -> StaticCsrGraph -> .vgr mmap
    $var: PackedMemoryGraph[u32, f64] pma <- PackedMemoryGraph[u32, f64]::with_vertex_count(4u64);
    pma.insert_edge_pma(0u32, 1u32, 2.5)?;
    $var: StaticCsrGraph[u32, f64] csr <- pma.compact_to_static_csr();
    GraphIo::write_vgr(&csr, "./tmp_pma.vgr")?;
    $var: StaticCsrGraph[u32, f64] mapped <- GraphIo::mmap_read_vgr("./tmp_pma.vgr")?;
    assert_eq(mapped.degree_u32(0u32), 1u32);

    # 3. Newick phylogenetic tree round-trip
    $var: RoseTree[str] phylo <- TreeIo::parse_newick("(A:0.1,B:0.2)Root;")?;
    assert_true(TreeIo::to_newick(&phylo, true, false).len() > 0u);
    $ret Ok(());
}
```

## 30.5 Performance, Platform & Test Guidance

- **2MB HugePages & `$tier0_cache`**: `StaticCsrGraph` and `DirectedCsrGraph` allocate `row_offsets` and `col_indices` on 2MB HugePages in `$tier2_dram` to avoid 4KB TLB misses on large random-access graph traversals.
- **Testing & Benchmarks**:
  - **Format round-trips**: test `GraphIo` write→read round-trips for `.vgr`, GraphML, GEXF, GML, DOT, Pajek, and JSON schemas, plus fuzzing malformed headers for `GraphFormatParseError`.
  - **PMA vs CSR equivalence**: insert/erase random edges in `PackedMemoryGraph`, compact to `StaticCsrGraph`, and assert identical sorted adjacency lists.
  - **Benchmarks**: measure `mmap_read_vgr` startup latency (`us`), `CsrBuilder::build_sorted_dedup` throughput (`M edges/s`), and `BitPackedAdjGraph::common_neighbors_popcnt` speed.
- **Property tests**: `relabel_nodes` with an injective map preserves `number_of_edges` and the degree multiset; `to_matrix(from_matrix(m)) == m` for symmetric `m`; `union(G, H)` has `|V_G| + |V_H|` nodes for disjoint inputs; `write_graph6(read_graph6(s)) == s` for canonical `s`.

```vetra
$test: "graph_freeze_rejects_mutation" {
    $var: Graph[str, f64] g <- Graph[str, f64]::new("t");
    g.add_edge("a", "b", 1.0);
    g.freeze();
    assert_true(g.is_frozen());
    $match: g.try_add_edge("b", "c", 1.0) {
        Err(e) => assert_eq(e, GraphStoreError::ERR_GRAPH_STORE_FROZEN_MUTATION),
        Ok(_)  => $fail("write to frozen graph must fail"),
    }
}

$bench: "csr_build_dedup_10m_edges"(iterations: 5, warmup: 1) {
    $var: CsrBuilder b <- CsrBuilder::new(1_000_000u64, 10_000_000u64);
    $for i in 0u32..10_000_000u32 { b.push_raw_edge(i % 1_000_000u32, (i * 2654435761u32) % 1_000_000u32, 1.0); }
    black_box(b.build_sorted_dedup(true));
}
```

> **PENDING CONVENTION (R2-E3-01)**: `try_add_edge` (fallible twin returning `Result[u64, GraphStoreError]`) is introduced here; the base `add_edge` of Section 2 returns a bare `u64` and is the infallible form (it aborts on a frozen graph). Proposed convention: every mutator has a `try_` twin.

### 30.5.1 Not provided (parity table)

| Upstream | Reason |
| :--- | :--- |
| `nx.write_gpickle` / `read_gpickle`, igraph `Graph.Read_Pickle`, Java `ObjectOutputStream` graph dumps | arbitrary-code deserialization is forbidden; use `.vgr` |
| `nx.OrderedGraph` | all containers are insertion-ordered |
| Boost hierarchical `subgraph<>` | use nested `SubgraphView` |
| NetworkX `nx.drawing.*` (matplotlib/pyvis layout and drawing) | rendering is out of this package; layouts live in the algorithms package and drawing in [`std-flowchart-library.md`](../core/std-flowchart-library.md)/[`$std::graphics`](../graphics-flow/std-graphics-library.md) |
| NetworkX shapefile I/O, `nx.to_latex` | GIS/LaTeX-specific; out of scope (text output via `to_text_forest`) |
| Python `__getitem__` dict-of-dict protocol | replaced by typed `get_edge_data`, `AdjView` |

- **Cross-links**: [`std-data-structures-library.md`](std-data-structures-library.md), [`std-algorithms-library.md`](std-algorithms-library.md), [`database-engine.md`](../../engines/database-engine.md), [`std-deep-learning-library.md`](../ml-dl/std-deep-learning-library.md) (`save_graph`/`mmap_graph` bridge).

---

# 31. STANDARD TREE CONTAINERS, SPATIAL, PERSISTENT, CRYPTOGRAPHIC & TREE ALGORITHMS ($std::tree::*)

- **NOTE**: Member #2 of the **`std-graph-tree`** (`$std::graph` / `$std::tree`) Standard Library Package ([`std-data-structures-library.md`](std-data-structures-library.md), `$default` scope).
- **NOTE**: Provides exhaustive Vetra native parity across **balanced BSTs**, **cache-conscious multiway/integer B-Trees & van Emde Boas / Wavelet trees**, **string Prefix/Radix/Suffix trees**, **mergeable Fibonacci/Pairing/Radix heaps**, **Segment/Fenwick/Link-Cut/Euler-Tour/HLD/Centroid range & dynamic trees**, **KD/Ball/VP/Quad/Octree/R*/BVH/Range/Interval spatial trees**, **Merkle/Sparse-Merkle/Verkle/MPT/Rope/Finger/Rose/Disjoint-Set immutable & cryptographic trees**, and **classical linear/log-linear tree algorithms**.
- **NOTE**: Bridges cleanly without duplication to `DbEngine` (`SimdBPlusPageIndex`, `AdaptiveRadixTree` in [`database-engine.md`](../../engines/database-engine.md)), [`$std::algo`](std-algorithms-library.md), [`$std::crypto::hash`](../crypto/std-crypto-primitives-library.md), and `E8101..E8116` exceptions in [`std-errors-library.md`](../core/std-errors-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Traditional dunder syntax is strictly forbidden in runtime scopes.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (execution model, Hyper-Async)**: every container operation (`insert`, `get`, `remove`, `range_scan`, `query_*`, `link`/`cut`, `find`/`union_sets`, proofs, traversals) is class `COMPUTE`: it runs on the calling routine, never parks it, and takes `O(log N)`-class time. `ASYNC` (each with an `*_async` twin returning `$handle[Result[T, TreeContainerError]]`): bulk `build_*_async` for inputs above `2^20` elements (`SuffixTree`, `SuffixArrayLcpTree`, `WaveletTree`/`WaveletMatrix`, `BvhTree`, `BallTree`, `MerkleTree` leaf hashing fans out on the `$worker_pool` in fixed 4096-leaf blocks), every `save_async`/`load_async` (snapshot to `.vtree`), and `bridge_*` calls that hand pages to the database engine. **No call in this document is a `SYNC-GATE`**; the engine-owned gates touched indirectly are the TLB/page-table commit when a node slab grows and the atomic `__pipeline__` slot commit when a bulk build is scheduled on a `$pl`. Section 11.2 tabulates the classes.
- **NOTE (error band)**: new fallible APIs return `TreeContainerError` (`@error_band("E8180..E8199")`, prefix `ERR_TREE_`, claimed in `band-claims.txt`, inside the `E8100..E8199` graphs/trees band). The legacy named errors (`TreeBalanceViolation`, `HeapUnderflowError`, `DisjointSetOutOfBounds`, `MerkleProofVerificationError`, `CycleDetectedError`, `EdgeNotFound`, `GraphError`, i.e. the reserved set `E8101..E8116`) keep their meaning and remain the return types where printed below. See Section 11.1.
- **NOTE (generics, receivers)**: `Option[T]` / `Result[T, E]` replace the earlier angle forms; `$list[T]` / `$list[(A, B)]` use square-bracket generics; methods carry no explicit receiver parameter; closures are written as `$lambda`; `fn(&T, &T) -> f64` parameter types follow dominant usage. Opaque `u64` handles returned by heaps are `(generation << 32) | slot_index`; a handle whose generation no longer matches yields `ERR_TREE_STALE_HANDLE` (gap `R2-E5-02` records the newtype alternative).

---

# 32. SUB-NAMESPACE ARCHITECTURE & ASYMPTOTIC COMPLEXITY OVERVIEW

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

# 33. SELF-BALANCING & ORDER-STATISTIC TREES (`$std::tree::bst`)

```vetra
$enum: TreeBalanceStrategy : u8 { AvlHeight = 0, RedBlackColor = 1, SplayMoveToRoot = 2, RandomizedHeapPriority = 3, ScapegoatAlpha = 4, AaLevel = 5, WeightBalancedBB = 6 }

$cls: "BinarySearchTree"[K: Comparable, V] {
    $static $method: "new"() -> BinarySearchTree[K, V];
    $mtd:"insert"(K key, V val) -> Option[V];
    $mtd:"get"(&K key) -> Option[&V];
    $mtd:"remove"(&K key) -> Option[V];
    $mtd:"lower_bound"(&K key) -> Option[(&K, &V)];
    $mtd:"upper_bound"(&K key) -> Option[(&K, &V)];
}

$cls: "AVLTree"[K: Comparable, V] {
    $field: u64 $_len_$;
    $static $method: "new"() -> AVLTree[K, V];
    $mtd:"insert"(K key, V val) -> Option[V];
    $mtd:"remove"(&K key) -> Option[V];
    $mtd:"get"(&K key) -> Option[&V];
    $mtd:"height"() -> u32;
    $mtd:"verify_avl_invariant"() -> Result[void, TreeBalanceViolation];
}

$cls: "RedBlackTree"[K: Comparable, V] {
    $field: u64 $_len_$;
    $static $method: "new"() -> RedBlackTree[K, V];
    $mtd:"insert"(K key, V val) -> Option[V];
    $mtd:"remove"(&K key) -> Option[V];
    $mtd:"split_at"(&K pivot) -> (RedBlackTree[K, V], RedBlackTree[K, V]);
    $mtd:"join_disjoint"(RedBlackTree[K, V] right) -> RedBlackTree[K, V];
}

$cls: "SplayTree"[K: Comparable, V] {
    $static $method: "new"() -> SplayTree[K, V];
    $mtd:"find_and_splay"(&K key) -> Option[&mut V];    # Working-set theorem / O(log N) amortized
    $mtd:"insert"(K key, V val) -> void;
    $mtd:"split"(&K key) -> (SplayTree[K, V], SplayTree[K, V]);
    $mtd:"join"(SplayTree[K, V] right) -> SplayTree[K, V];
}

$cls: "Treap"[K: Comparable, V] {
    $static $method: "new"(u64 seed <- 0x9E37_79B9_7F4A_7C15u64) -> Treap[K, V];
    $mtd:"insert"(K key, V val) -> void;
    $mtd:"erase"(&K key) -> bool;
    $static $method: "split_by_key"(Treap[K, V] root, &K key) -> (Treap[K, V], Treap[K, V]);
    $static $method: "merge"(Treap[K, V] left, Treap[K, V] right) -> Treap[K, V];
}

# Sequence Rope / Array with O(log N) range reverse, split, insert-at-index
$cls: "ImplicitTreap"[T] {
    $static $method: "from_slice"(&$list[T] items) -> ImplicitTreap[T];
    $mtd:"insert_at"(u64 idx, T val) -> void;
    $mtd:"reverse_range"(u64 l, u64 r) -> void;             # Lazy reversal flag
    $mtd:"split_at"(u64 idx) -> (ImplicitTreap[T], ImplicitTreap[T]);
    $mtd:"merge_with"(ImplicitTreap[T] right) -> ImplicitTreap[T];
}

$cls: "ScapegoatTree"[K: Comparable, V] {
    $static $method: "with_alpha"(f64 alpha <- 0.70) -> ScapegoatTree[K, V];
    $mtd:"insert"(K key, V val) -> void;                    # Worst-case partial rebuild O(log N) amortized
}

$cls: "AATree"[K: Comparable, V] {
    $static $method: "new"() -> AATree[K, V];
    $mtd:"insert"(K key, V val) -> void;
    $mtd:"remove"(&K key) -> Option[V];
}

$cls: "WeightBalancedTree"[K: Comparable, V] {
    $static $method: "with_ratio"(f64 alpha <- 0.29) -> WeightBalancedTree[K, V];
    $mtd:"insert"(K key, V val) -> void;
}

$cls: "OrderStatisticTree"[K: Comparable, V] {
    $static $method: "new"() -> OrderStatisticTree[K, V];
    $mtd:"insert"(K key, V val) -> void;
    $mtd:"select_kth"(u64 k_zero_based) -> Option[(&K, &V)]; # O(log N)
    $mtd:"rank_of"(&K key) -> u64;                           # Count of keys strictly < key
    $mtd:"count_range"(&K low, &K high) -> u64;
}
```

---

# 34. CACHE-CONSCIOUS B-TREES, VAN EMDE BOAS & WAVELET TREES (`$std::tree::btree`)

```vetra
$cls: "BTree"[K: Comparable, V] {
    $field: u32 $_min_degree_t_$;
    $static $method: "with_degree"(u32 min_degree_t <- 32u) -> BTree[K, V];
    $mtd:"insert"(K key, V val) -> Option[V];
    $mtd:"get"(&K key) -> Option[&V];
    $mtd:"delete"(&K key) -> Option[V];
}

$cls: "BPlusTree"[K: Comparable, V] {
    $field: u32 $_order_m_$;
    $static $method: "with_order"(u32 order_m <- 128u) -> BPlusTree[K, V];
    $mtd:"insert"(K key, V val) -> Option[V];
    $mtd:"range_scan"(&K low, &K high) -> $list[(&K, &V)];  # Walks linked leaf pages directly
    $mtd:"bridge_db_engine_page_index"() -> SimdBPlusPageIndex;
}

$cls: "BStarTree"[K: Comparable, V] {
    $static $method: "new"(u32 order <- 64u) -> BStarTree[K, V];        # >= 2/3 full page invariant + 2-to-3 split
    $mtd:"insert"(K key, V val) -> void;
}

# Integer Universe Trees: O(log log U) Operations
$cls: "VanEmdeBoasTree" {
    $field: u64 $_universe_u_$;
    $static $method: "with_universe"(u64 u_pow2) -> VanEmdeBoasTree;
    $mtd:"insert"(u64 x) -> void;
    $mtd:"delete"(u64 x) -> void;
    $mtd:"successor"(u64 x) -> Option[u64];                  # O(log log U)
    $mtd:"predecessor"(u64 x) -> Option[u64];                # O(log log U)
    $mtd:"min_elem"() -> Option[u64];
    $mtd:"max_elem"() -> Option[u64];
}

$cls: "XFastTrie" {
    $static $method: "new"(u8 word_bits <- 64u8) -> XFastTrie;          # O(w) space per elem; O(log w) query
    $mtd:"insert"(u64 x) -> void;
    $mtd:"successor"(u64 x) -> Option[u64];
}

$cls: "YFastTrie" {
    $static $method: "new"(u8 word_bits <- 64u8) -> YFastTrie;          # O(n) space; O(log log U) query
    $mtd:"insert"(u64 x) -> void;
    $mtd:"delete"(u64 x) -> bool;
    $mtd:"successor"(u64 x) -> Option[u64];
}

# Succinct Bit-Parallel Sequence Indexes (O(log sigma))
$cls: "WaveletTree"[T: Integral] {
    $static $method: "build"(&$list[T] sequence) -> WaveletTree[T];
    $mtd:"access"(u64 idx) -> T;
    $mtd:"rank"(T symbol, u64 upto_idx) -> u64;
    $mtd:"select"(T symbol, u64 kth_occurrence) -> Option[u64];
    $mtd:"range_quantile"(u64 l, u64 r, u64 k_zero_based) -> T; # K-th smallest in [l, r) in O(log sigma)
    $mtd:"range_freq"(u64 l, u64 r, T min_v, T max_v) -> u64;
}

$cls: "WaveletMatrix"[T: Integral] {
    $static $method: "build"(&$list[T] sequence) -> WaveletMatrix[T];
    $mtd:"range_quantile"(u64 l, u64 r, u64 k) -> T;
    $mtd:"range_freq"(u64 l, u64 r, T lo, T hi) -> u64;
}
```

---

# 35. STRING PREFIX, RADIX & SUFFIX TREES (`$std::tree::trie`)

```vetra
$cls: "PrefixTrie"[V] {
    $static $method: "new"() -> PrefixTrie[V];
    $mtd:"insert"(str key, V val) -> Option[V];
    $mtd:"get"(str key) -> Option[&V];
    $mtd:"starts_with_keys"(str prefix) -> $list[str];
    $mtd:"longest_common_prefix"(str query) -> str;
}

$cls: "CompressedRadixTree"[V] {                                       # Patricia Trie (compact edge labels)
    $static $method: "new"() -> CompressedRadixTree[V];
    $mtd:"insert"(&$buf[u8] key, V val) -> Option[V];
    $mtd:"longest_prefix_match"(&$buf[u8] key) -> Option[(u64 matched_len, &V)];
    $mtd:"to_db_engine_art"() -> AdaptiveRadixTree;            # Bridge to DbEngine ART
}

$cls: "TernarySearchTree"[V] {
    $static $method: "new"() -> TernarySearchTree[V];
    $mtd:"insert"(str key, V val) -> void;
    $mtd:"near_search"(str query, u32 max_hamming) -> $list[(str, &V)];
}

$cls: "BurstTrie"[V] {
    $static $method: "with_threshold"(u32 bucket_limit <- 64u) -> BurstTrie[V];
    $mtd:"insert"(str key, V val) -> void;
    $mtd:"sorted_items"() -> $list[(str, &V)];
}

# Ukkonen's Linear-Time O(N) Suffix Tree & SA-IS Suffix Array + LCP
$cls: "SuffixTree" {
    $field: u64 $_text_len_$;
    $static $method: "build_ukkonen"(str text) -> SuffixTree;           # O(N) time & O(N) space
    $mtd:"contains_substring"(str pattern) -> bool;          # O(|pattern|)
    $mtd:"count_occurrences"(str pattern) -> u64;
    $mtd:"longest_repeated_substring"() -> str;
    $static $method: "longest_common_substring"(str a, str b) -> str;   # Generalized Suffix Tree O(|a|+|b|)
}

$cls: "SuffixArrayLcpTree" {
    $field: $arr[u32] sa;
    $field: $arr[u32] lcp;
    $static $method: "build_sa_is"(str text) -> SuffixArrayLcpTree;     # Linear O(N) SA-IS + Kasai LCP + RMQ
    $mtd:"lcp_of_suffixes"(u32 i, u32 j) -> u32;             # O(1) RMQ over LCP array
    $mtd:"count_distinct_substrings"() -> u64;                 # O(N)
}
```

---

# 36. PRIORITY & MERGEABLE HEAP TREES (`$std::tree::heap`)

```vetra
$cls: "DAryHeap"[T: Comparable, D: u32 <- 4u] {
    $static $method: "new_min"() -> DAryHeap[T, D];
    $mtd:"push"(T val) -> void;
    $mtd:"pop"() -> Result[T, HeapUnderflowError];
    $mtd:"peek"() -> Option[&T];
}

$cls: "BinomialHeap"[T: Comparable] {
    $static $method: "new"() -> BinomialHeap[T];
    $mtd:"insert"(T val) -> void;
    $mtd:"meld"(BinomialHeap[T] other) -> void;              # O(log N) worst-case merge
    $mtd:"extract_min"() -> Result[T, HeapUnderflowError];
}

$cls: "FibonacciHeap"[T: Comparable] {
    $static $method: "new"() -> FibonacciHeap[T];
    $mtd:"insert"(T val) -> u64;                             # Returns opaque handle; O(1) amortized
    $mtd:"decrease_key"(u64 handle, T new_val) -> Result[void, TreeContainerError]; # O(1) amortized; ERR_TREE_STALE_HANDLE / ERR_TREE_KEY_INCREASE
    $mtd:"meld"(FibonacciHeap[T] other) -> void;             # O(1)
    $mtd:"extract_min"() -> Result[T, HeapUnderflowError];     # O(log N) amortized
}

$cls: "PairingHeap"[T: Comparable] {
    $static $method: "new"() -> PairingHeap[T];
    $mtd:"insert"(T val) -> u64;
    $mtd:"decrease_key"(u64 handle, T new_val) -> Result[void, TreeContainerError];
    $mtd:"meld"(PairingHeap[T] other) -> void;
    $mtd:"extract_min"() -> Result[T, HeapUnderflowError];
}

$cls: "LeftistHeap"[T: Comparable] {
    $mtd:"meld"(LeftistHeap[T] other) -> LeftistHeap[T];
    $mtd:"pop_min"() -> Result[T, HeapUnderflowError];
}

$cls: "SkewHeap"[T: Comparable] {
    $mtd:"meld"(SkewHeap[T] other) -> SkewHeap[T];
    $mtd:"pop_min"() -> Result[T, HeapUnderflowError];
}

$cls: "MinMaxHeap"[T: Comparable] {
    $mtd:"push"(T val) -> void;
    $mtd:"pop_min"() -> Result[T, HeapUnderflowError];
    $mtd:"pop_max"() -> Result[T, HeapUnderflowError];
}

$cls: "RadixHeap"[K: UnsignedIntegral, V] {                             # Monotone integer priority queue O(1) amortized
    $mtd:"push"(K key, V val) -> void;                       # Requires key >= last_popped_key (aborts with ERR_TREE_NOT_MONOTONE otherwise)
    $mtd:"try_push"(K key, V val) -> Result[void, TreeContainerError];   # non-aborting form
    $mtd:"pop_min"() -> Result[(K, V), HeapUnderflowError];
}
```

---

# 37. RANGE QUERY, PERSISTENT, DYNAMIC LINK-CUT & HLD TREES (`$std::tree::range`)

```vetra
$cls: "SegmentTreeBeats"[T: Numeric] {
    $static $method: "from_slice"(&$list[T] values) -> SegmentTreeBeats[T];
    $mtd:"range_chmin"(u64 l, u64 r, T cap_val) -> void;     # a[i] = min(a[i], cap_val)
    $mtd:"range_chmax"(u64 l, u64 r, T floor_val) -> void;   # a[i] = max(a[i], floor_val)
    $mtd:"range_add"(u64 l, u64 r, T delta) -> void;
    $mtd:"range_sum"(u64 l, u64 r) -> T;
}

$cls: "DynamicSparseSegmentTree"[T: Numeric] {
    $static $method: "with_bounds"(i64 min_coord, i64 max_coord) -> DynamicSparseSegmentTree[T];
    $mtd:"point_add"(i64 idx, T delta) -> void;              # Allocates nodes lazily along O(log Range) path
    $mtd:"range_sum"(i64 l, i64 r) -> T;
}

$cls: "PersistentSegmentTree"[T: Numeric] {
    $field: u32 $_version_count_$;
    $static $method: "from_slice"(&$list[T] values) -> PersistentSegmentTree[T];
    $mtd:"update_version"(u32 base_version, u64 idx, T new_val) -> u32; # Returns new version_id; O(log N) space
    $mtd:"query_version"(u32 version_id, u64 l, u64 r) -> T;
    $static $method: "kth_smallest_in_subarray"(&$list[T] arr, u64 l, u64 r, u64 k) -> T; # Online O(log N) query!
}

$cls: "FenwickTree1D"[T: Numeric] {
    $static $method: "new"(u64 n) -> FenwickTree1D[T];
    $mtd:"add"(u64 idx, T delta) -> void;
    $mtd:"prefix_sum"(u64 idx) -> T;
    $mtd:"lower_bound_prefix"(T target_sum) -> u64;          # Binary lifting on BIT in O(log N)
}

$cls: "FenwickTree2D"[T: Numeric] {
    $static $method: "new"(u64 rows, u64 cols) -> FenwickTree2D[T];
    $mtd:"add"(u64 r, u64 c, T delta) -> void;
    $mtd:"rect_sum"(u64 r1, u64 c1, u64 r2, u64 c2) -> T;
}

# Sleator-Tarjan Dynamic Link-Cut Tree: O(log N) Amortized Dynamic Forests
$cls: "LinkCutTree"[T: Numeric] {
    $static $method: "with_nodes"(u64 n) -> LinkCutTree[T];
    $mtd:"make_root"(u32 u) -> void;
    $mtd:"link"(u32 u, u32 v) -> Result[void, CycleDetectedError]; # Connects u to v
    $mtd:"cut"(u32 u, u32 v) -> Result[void, EdgeNotFound];
    $mtd:"connected"(u32 u, u32 v) -> bool;
    $mtd:"lca_rooted"(u32 root, u32 u, u32 v) -> Option[u32];
    $mtd:"path_aggregate"(u32 u, u32 v) -> T;
    $mtd:"set_node_value"(u32 u, T val) -> void;
}

$cls: "EulerTourTree" {
    $static $method: "with_nodes"(u64 n) -> EulerTourTree;
    $mtd:"link"(u32 u, u32 v) -> Result[void, CycleDetectedError];
    $mtd:"cut"(u32 u, u32 v) -> Result[void, EdgeNotFound];
    $mtd:"subtree_sum"(u32 root, u32 u) -> i64;
}

$cls: "HeavyLightDecomposition"[T: Numeric] {
    $static $method: "build"(&Graph[u32, f64] tree, u32 root) -> HeavyLightDecomposition[T];
    $mtd:"lca"(u32 u, u32 v) -> u32;
    $mtd:"path_update"(u32 u, u32 v, T delta) -> void;
    $mtd:"path_query"(u32 u, u32 v) -> T;
    $mtd:"subtree_query"(u32 u) -> T;
}

$cls: "CentroidDecomposition" {
    $static $method: "build"(&Graph[u32, f64] tree) -> CentroidDecomposition;
    $mtd:"centroid_parent"(u32 u) -> Option[u32];            # Depth guaranteed <= ceil(log2 N)
    $mtd:"centroid_tree_root"() -> u32;
}

$cls: "SparseTableRmq"[T: Comparable] {
    $static $method: "build"(&$list[T] arr) -> SparseTableRmq[T];       # O(N log N) build
    $mtd:"query_min"(u64 l, u64 r) -> T;                     # O(1) idempotent query
}

$cls: "CartesianTree"[T: Comparable] {
    $static $method: "build"(&$list[T] arr) -> CartesianTree[T];        # Linear O(N) stack build (min-heap + inorder = arr)
    $mtd:"root_index"() -> Option[u64];
}
```

---

# 38. SPATIAL, METRIC, BOUNDING-VOLUME & RANGE TREES (`$std::tree::spatial`)

Extends `$std::algo::tree`'s core `KDTree`, `RTree`, and `IntervalTree` with full metric, octree, ray-tracing BVH, and 2D fractional-cascading range trees:

```vetra
$cls: "BallTree" {
    $static $method: "build"(&Mat[f64] points, u32 leaf_size <- 40u) -> BallTree;
    $mtd:"query_knn"(&$arr[f64] q, u32 k) -> ($arr[u64], $arr[f64]);
    $mtd:"query_radius"(&$arr[f64] q, f64 r) -> $list[u64];
}

$cls: "VPTree"[T] {                                                     # Vantage-Point Tree for arbitrary metric spaces
    $static $method: "build"($list[(T, f64)] items, fn(&T, &T) -> f64 dist_fn) -> VPTree[T];
    $mtd:"knn"(&T query, u32 k) -> $list[(u64 idx, f64 dist)];
}

$cls: "CoverTree"[T] {                                                  # Beygelzimer et al. O(c^12 log N) doubling-dim metric tree
    $static $method: "new"(fn(&T, &T) -> f64 dist_fn) -> CoverTree[T];
    $mtd:"insert"(T item) -> void;
    $mtd:"nearest"(&T query) -> Option[(&T, f64)];
}

$cls: "QuadTree"[T] {
    $static $method: "with_bounds"(BoundingBox2D world_box, u32 max_depth <- 12u) -> QuadTree[T];
    $mtd:"insert"(f64 x, f64 y, T payload) -> void;
    $mtd:"query_rect"(BoundingBox2D region) -> $list[T];
}

$cls: "Octree"[T] {
    $static $method: "with_bounds"(f64 min_x, f64 min_y, f64 min_z, f64 max_x, f64 max_y, f64 max_z) -> Octree[T];
    $mtd:"insert"(f64 x, f64 y, f64 z, T payload) -> void;
    $mtd:"query_aabb"(f64 x0, f64 y0, f64 z0, f64 x1, f64 y1, f64 z1) -> $list[T];
}

$cls: "RStarTree"[T] {                                                  # R*-Tree w/ forced reinsertion
    $static $method: "new"(u32 max_entries <- 16u) -> RStarTree[T];
    $mtd:"insert"(BoundingBox2D bbox, T payload) -> void;
    $mtd:"query_overlapping"(BoundingBox2D region) -> $list[T];
    $mtd:"nearest_k"(f64 x, f64 y, u32 k) -> $list[T];
}

$cls: "BspTree" {                                                       # Binary Space Partitioning planes (3D CSG / visibility)
    $static $method: "build_from_planes"(&$list[(f64, f64, f64, f64)] planes) -> BspTree;
    $mtd:"classify_point"(f64 x, f64 y, f64 z) -> i8;
}

$cls: "BvhTree" {                                                       # SAH Bounding Volume Hierarchy (Ray-Tracing & Collision)
    $static $method: "build_sah"(&$list[BoundingBox2D] leaf_boxes) -> BvhTree;
    $mtd:"ray_intersect_first"(f64 ox, f64 oy, f64 dx, f64 dy) -> Option[u32];
}

$cls: "FractionalCascadingRangeTree2D" {                                # O(log N + k) orthogonal 2D window reporting
    $static $method: "build"(&$list[(f64, f64)] pts) -> FractionalCascadingRangeTree2D;
    $mtd:"report_window"(f64 x1, f64 x2, f64 y1, f64 y2) -> $list[(f64, f64)];
}
```

---

# 39. CRYPTOGRAPHIC, IMMUTABLE, ROPE, GENERAL & DISJOINT-SET TREES (`$std::tree::immutable`)

Integrates cryptographic hashers from [`$std::crypto::hash`](../crypto/std-crypto-primitives-library.md):

```vetra
$struct: MerkleInclusionProof {
    $arr[u8] root_hash;
    $list[(bool, $arr[u8])] sibling_path;  # bool = is_right_sibling
    u64 leaf_index;
}

$cls: "MerkleTree" {
    $static $method: "build_sha256"(&$list[$buf[u8]] leaves) -> MerkleTree;
    $static $method: "build_blake3"(&$list[$buf[u8]] leaves) -> MerkleTree;
    $mtd:"root"() -> $arr[u8];
    $mtd:"generate_proof"(u64 leaf_idx) -> MerkleInclusionProof;
    $static $method: "verify_proof"(&$buf[u8] leaf_data, &MerkleInclusionProof proof) -> Result[void, MerkleProofVerificationError];
}

$cls: "SparseMerkleTree" {                                              # 256-bit key space w/ inclusion AND non-membership proofs
    $static $method: "new"() -> SparseMerkleTree;
    $mtd:"update"(&$arr[u8] key_32b, &$buf[u8] value) -> $arr[u8];
    $mtd:"verify_exclusion"(&$arr[u8] key_32b, &MerkleInclusionProof proof) -> Result[void, MerkleProofVerificationError];
}

$cls: "VerkleTree" {                                                    # Vector commitment KZG/IPA wide-branching tree
    $static $method: "with_width"(u32 branch_width <- 256u) -> VerkleTree;
    $mtd:"insert"(&$buf[u8] key, &$buf[u8] val) -> void;
    $mtd:"commitment_root"() -> $arr[u8];
}

$cls: "MerklePatriciaTrie" {                                            # Hex-nibbles Branch/Extension/Leaf state trie
    $static $method: "new"() -> MerklePatriciaTrie;
    $mtd:"put"(&$buf[u8] key, &$buf[u8] val) -> void;
    $mtd:"get"(&$buf[u8] key) -> Option[$buf[u8]];
    $mtd:"state_root"() -> $arr[u8];
}

$cls: "RopeTree" {                                                      # O(log N) immutable text/byte editing rope
    $static $method: "from_str"(str text) -> RopeTree;
    $mtd:"concat"(RopeTree other) -> RopeTree;
    $mtd:"split_at"(u64 char_idx) -> (RopeTree, RopeTree);
    $mtd:"slice_str"(u64 l, u64 r) -> str;
    $mtd:"char_len"() -> u64;
}

$cls: "FingerTree"[T] {                                                 # Hinze-Paterson 2-3 persistent deque / indexed sequence
    $static $method: "empty"() -> FingerTree[T];
    $mtd:"push_front"(T val) -> FingerTree[T];                    # O(1) amortized persistent
    $mtd:"push_back"(T val) -> FingerTree[T];                     # O(1) amortized persistent
    $mtd:"concat"(FingerTree[T] right) -> FingerTree[T];          # O(log min(|A|, |B|))
}

$cls: "RoseTree"[T] {                                                   # Arbitrary branching AST / DOM / Phylo N-ary tree
    $field: T value;
    $field: Option[f64] branch_length;
    $field: $list[RoseTree[T]] children;
    $static $method: "leaf"(T val, Option[f64] len <- None) -> RoseTree[T];
    $mtd:"add_child"(RoseTree[T] child) -> void;
    $mtd:"node_count"() -> u64;
    $mtd:"depth"() -> u32;
}

# Disjoint-Set Forest (Union-Find) & Rollback DSU for Offline Dynamic Connectivity
$cls: "DisjointSetForest" {
    $static $method: "with_size"(u64 n) -> DisjointSetForest;
    $mtd:"find"(u64 x) -> Result[u64, DisjointSetOutOfBounds];   # Path compression O(alpha(N))
    $mtd:"union_sets"(u64 a, u64 b) -> Result[bool, DisjointSetOutOfBounds]; # Union by rank/size
    $mtd:"same_set"(u64 a, u64 b) -> Result[bool, DisjointSetOutOfBounds];
    $mtd:"component_size"(u64 x) -> Result[u64, DisjointSetOutOfBounds];
    $mtd:"num_components"() -> u64;
}

$cls: "RollbackDisjointSet" {                                           # Path-halving-free Union-by-Rank for Segment-Tree Time Travel
    $static $method: "with_size"(u64 n) -> RollbackDisjointSet;
    $mtd:"snapshot"() -> u64;
    $mtd:"union_sets"(u64 a, u64 b) -> bool;
    $mtd:"rollback_to"(u64 snap_id) -> void;
}
```

---

# 40. CLASSICAL & STRUCTURAL TREE ALGORITHMS (`$std::tree::algo`)

```vetra
$struct: TreeLcaTable {
    u32 root;
    u32 max_log2;
    $arr[u32] depth;
    $arr[u32] up_flat;        # Flattened [node * max_log2 + k] in $tier2_dram
}

$fn: "preorder_traversal"[T](&RoseTree[T] root) -> $list[&T];
$fn: "inorder_traversal"[K: Comparable, V](&BinarySearchTree[K, V] bst) -> $list[(&K, &V)];
$fn: "postorder_traversal"[T](&RoseTree[T] root) -> $list[&T];
$fn: "levelorder_bfs"[T](&RoseTree[T] root) -> $list[$list[&T]];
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

# 41. NAVIGABLE ORDERED-MAP INTERFACE & ADDITIONAL CONTAINERS

## 41.1 `OrderedMap[K, V]` interface implemented by every `$std::tree::bst` and `$std::tree::btree` container

Sections 2-3 declare per-container operations; the navigation, view and bulk surface of `std::map`, `__gnu_pbds::tree`, `java.util.NavigableMap`, `sortedcontainers.SortedDict` and `BTreeMap` is one shared trait so code is container-agnostic:

```vetra
$trait: OrderedMap[K: Comparable, V] {
    # lookup & mutation (COMPUTE, O(log N) unless noted)
    $fn:"len"() -> u64;                                                   # O(1)
    $fn:"is_empty"() -> bool;
    $fn:"contains_key"(&K key) -> bool;
    $fn:"get"(&K key) -> Option[&V];
    $fn:"get_mut"(&K key) -> Option[&mut V];
    $fn:"insert"(K key, V val) -> Option[V];                         # replaces value, returns old (Rust/Java put)
    $fn:"insert_if_absent"(K key, V val) -> bool;                    # std::map::insert / try_emplace
    $fn:"remove"(&K key) -> Option[V];
    $fn:"remove_entry"(&K key) -> Option[(K, V)];
    $fn:"entry_or_insert_with"(K key, Fn[V()] make) -> &mut V;      # Rust entry().or_insert_with
    $fn:"update"(&K key, Fn[Option[V](Option[&V])] f) -> void;        # Java compute(): f(None) inserts, returning None removes
    $fn:"clear"() -> void;                                             # O(N) node release, tier slab returned in one free

    # navigation (java.util.NavigableMap / C++ lower_bound family / Rust BTreeMap range endpoints)
    $fn:"first"() -> Option[(&K, &V)];
    $fn:"last"() -> Option[(&K, &V)];
    $fn:"pop_first"() -> Option[(K, V)];
    $fn:"pop_last"() -> Option[(K, V)];
    $fn:"floor"(&K key) -> Option[(&K, &V)];                              # greatest key <= key       (Java floorEntry)
    $fn:"ceiling"(&K key) -> Option[(&K, &V)];                            # least key >= key          (== lower_bound)
    $fn:"lower"(&K key) -> Option[(&K, &V)];                              # greatest key <  key       (Java lowerEntry)
    $fn:"higher"(&K key) -> Option[(&K, &V)];                             # least key >  key          (== upper_bound)
    $fn:"equal_range"(&K key) -> (Option[(&K, &V)], Option[(&K, &V)]);    # (ceiling, higher); multimap flavours return all

    # ranges, iteration, order statistics
    $fn:"range"(Bound[K] low, Bound[K] high) -> $iter[(&K, &V)];          # ascending; no allocation, borrows the tree
    $fn:"range_rev"(Bound[K] low, Bound[K] high) -> $iter[(&K, &V)];
    $fn:"iter"() -> $iter[(&K, &V)];
    $fn:"keys"() -> $iter[&K];
    $fn:"values"() -> $iter[&V];
    $fn:"nth"(u64 rank) -> Option[(&K, &V)];                             # O(log N) when the container maintains subtree sizes (OrderStatisticTree, BTree with counts); else O(N)
    $fn:"rank"(&K key) -> u64;                                           # #keys strictly < key (pbds order_of_key)

    # bulk
    $fn:"split_off"(&K key) -> Self;                                  # keys >= key move to the result (Rust BTreeMap::split_off) O(log N) for Treap/RB/AVL/Splay, O(N) otherwise
    $fn:"append"(Self other) -> void;                                 # other's keys overwrite on conflict; O(N + M) or O(log N) when ranges are disjoint
    $fn:"retain"(Fn[bool(&K, &mut V)] keep) -> u64;                   # returns number removed
    $fn:"extract_if"(Fn[bool(&K, &mut V)] pred) -> $iter[(K, V)];     # lazily removes matching entries
    $fn:"from_sorted_iter"($iter[(K, V)] items) -> Result[Self, TreeContainerError];   # O(N) bulk build; ERR_TREE_NOT_SORTED when keys not strictly increasing
    $fn:"verify_invariants"() -> Result[void, TreeBalanceViolation];        # AVL height, RB colour/black-height, B-tree fill, size fields
}

$enum: Bound[K] { Included(K), Excluded(K), Unbounded }
```

Iterator invalidation rule: iterators and `range` views borrow the container (read-only), so any mutating method statically conflicts with a live iterator; there is no iterator-invalidation hazard (C++ `std::map` erase-during-iterate is expressed with `extract_if` / `retain`). `Comparable` keys must implement a strict weak order; a `NaN` float key is `ERR_TREE_KEY_NOT_ORDERED` rather than UB.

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

## 41.2 Additional containers listed in Section 1 but not yet specified

```vetra
# Segment tree with lazy propagation and a monoid (the generic container behind SegmentTreeBeats / Dynamic / Persistent variants)
$trait: Monoid[T] { $fn:"identity"() -> T; $fn:"combine"(&T a, &T b) -> T; }                 # associative; combine need not be commutative
$trait: LazyAction[T, F] { $fn:"apply"(&F f, &T v, u64 len) -> T; $fn:"compose"(&F outer, &F inner) -> F; $fn:"id"() -> F; }

$cls: "SegmentTree"[T, F] {
    $static $method: "build"(&$list[T] values, Monoid[T] m, LazyAction[T, F] act) -> SegmentTree[T, F];           # O(N) iterative bottom-up
    $mtd:"point_set"(u64 idx, T val) -> Result[void, TreeContainerError];
    $mtd:"range_apply"(u64 l, u64 r, F f) -> Result[void, TreeContainerError];                        # [l, r) lazy, O(log N)
    $mtd:"range_fold"(u64 l, u64 r) -> Result[T, TreeContainerError];                                 # [l, r) O(log N)
    $mtd:"max_right"(u64 l, Fn[bool(&T)] pred) -> u64;                                                # largest r with pred(fold[l, r)) (AtCoder-style descent) O(log N)
    $mtd:"min_left"(u64 r, Fn[bool(&T)] pred) -> u64;
}

# Augmented interval tree (CLRS): stores max endpoint per subtree
$struct: Interval[T: Comparable] { T lo; T hi; }                   # closed [lo, hi]; lo <= hi else ERR_TREE_BOUNDS_INVALID
$cls: "IntervalTree"[T: Comparable, V] {
    $static $method: "new"() -> IntervalTree[T, V];
    $mtd:"insert"(Interval[T] iv, V val) -> u64;                                    # returns handle; O(log N)
    $mtd:"remove"(u64 handle) -> Result[V, TreeContainerError];
    $mtd:"stab"(&T point) -> $list[(&Interval[T], &V)];                                 # all intervals containing point, O(log N + k)
    $mtd:"overlapping"(&Interval[T] q) -> $list[(&Interval[T], &V)];                    # O(log N + k)
    $mtd:"any_overlap"(&Interval[T] q) -> Option[(&Interval[T], &V)];                   # O(log N)
}

# Adaptive Radix Tree (Leis et al.): Node4/16/48/256 with path compression and lazy expansion; ordered, byte-comparable keys
$cls: "AdaptiveRadixTree"[V] {
    $static $method: "new"() -> AdaptiveRadixTree[V];
    $mtd:"insert"(&$buf[u8] key, V val) -> Option[V];
    $mtd:"get"(&$buf[u8] key) -> Option[&V];
    $mtd:"remove"(&$buf[u8] key) -> Option[V];
    $mtd:"range"(Bound[$buf[u8]] low, Bound[$buf[u8]] high) -> $iter[(&$buf[u8], &V)];
    $mtd:"prefix_iter"(&$buf[u8] prefix) -> $iter[(&$buf[u8], &V)];
    $mtd:"memory_bytes"() -> u64;                                                         # Node4=52B .. Node256=2064B headers+children
}

# Skip lists (Pugh): probabilistic ordered map; the concurrent variant is lock-free (java.util.concurrent.ConcurrentSkipListMap parity)
$cls: "SkipList"[K: Comparable, V] {
    $static $method: "new"(u8 max_level <- 32u8, f64 p <- 0.25, u64 seed <- 0x9E37_79B9_7F4A_7C15u64) -> SkipList[K, V];       # implements OrderedMap
}
$cls: "ConcurrentSkipList"[K: Comparable, V] {
    $static $method: "new"() -> ConcurrentSkipList[K, V];
    $mtd:"get"(&K key) -> Option[V];                                                    # V cloned: node may be unlinked concurrently
    $mtd:"insert"(K key, V val) -> Option[V];                                           # read-only receiver access: internally CAS-linked, linearizable
    $mtd:"remove"(&K key) -> Option[V];
    $mtd:"range_snapshot"(Bound[K] low, Bound[K] high) -> $list[(K, V)];                # weakly consistent (may or may not see concurrent inserts)
}

# Sorted sequence (sortedcontainers.SortedList / SortedSet): contiguous load-balanced buckets, O(sqrt N) worst, ~O(log N) practical, cache friendly
$cls: "SortedList"[T: Comparable] {
    $static $method: "new"(u32 load_factor <- 1000u32) -> SortedList[T];
    $mtd:"add"(T val) -> void;
    $mtd:"remove"(&T val) -> Result[void, TreeContainerError];                      # ERR_TREE_KEY_NOT_FOUND
    $mtd:"bisect_left"(&T val) -> u64;
    $mtd:"bisect_right"(&T val) -> u64;
    $mtd:"irange"(Bound[T] lo, Bound[T] hi) -> $iter[&T];
    $mtd:"islice"(u64 start, u64 stop) -> $iter[&T];
    $mtd:"at"(u64 index) -> Option[&T];
}

# Aho-Corasick automaton (trie + failure links): multi-pattern search in O(text + matches)
$cls: "AhoCorasick" {
    $static $method: "build"(&$list[str] patterns, bool ascii_case_insensitive <- false) -> Result[AhoCorasick, TreeContainerError];
    $mtd:"find_iter"(&$buf[u8] haystack) -> $iter[(u64 pattern_id, u64 start, u64 end)];       # overlapping matches in end order
    $mtd:"find_leftmost_longest"(&$buf[u8] haystack) -> $list[(u64, u64, u64)];                # non-overlapping, regex-alternation semantics
    $mtd:"replace_all"(&$buf[u8] haystack, &$list[str] replacements) -> Result[$buf[u8], TreeContainerError];
}

# KDTree and RTree are the $std::algo::tree containers (std-algorithms-library.md); this document adds only their Ordered/query-trait integration:
$trait: SpatialIndex[P] {
    $fn:"insert"(P point, u64 id) -> void;
    $fn:"nearest_k"(&P query, u32 k) -> $list[(u64, f64)];                     # (id, distance), ascending
    $fn:"within_radius"(&P query, f64 r) -> $list[u64];
    $fn:"within_box"(&P lo, &P hi) -> $list[u64];
}
```

Notes: `SegmentTree` is the container that `SegmentTreeBeats` (Ji driver segment tree: `chmin`/`chmax` with amortised `O((N + Q) log N)` for sums, `O((N + Q) log^2 N)` with `range_add`) specialises; its lazy tags compose by `LazyAction::compose` and must satisfy `apply(compose(f, g), v) == apply(f, apply(g, v))`, checked by `verify_invariants` in debug builds. `AdaptiveRadixTree` is the user-level twin of the database engine's ART (`CompressedRadixTree::to_db_engine_art` converts without copying values). `IntervalTree` stores closed intervals; half-open `[lo, hi)` callers pass `hi - 1` on integer domains. `ConcurrentSkipList` memory is reclaimed with epoch-based reclamation (nodes retire after every pinned reader epoch advances), so a `get` never reads freed memory.

## 41.3 Persistent snapshots and bulk build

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

# 42. ERRORS & EXECUTION CLASSES

## 42.1 Error enum (`TreeContainerError`, `E8180..E8199`)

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

## 42.2 Execution classes

| API | Class | Notes |
| :--- | :--- | :--- |
| `OrderedMap` methods, heap ops, range-tree ops, spatial queries, `MerkleTree::generate_proof` / `verify_proof`, DSU, traversal functions | `COMPUTE` | `O(log N)` or documented; `Morris` traversal `O(1)` space |
| `build` / `from_slice` / `from_sorted_iter` for `N <= 2^20` | `COMPUTE` | yields to the `$tc` every 64k elements |
| `BulkBuild::*_async`, `MerkleTree::build_*` for `N > 2^20`, `TreeSnapshot::*_async` | `ASYNC` | `$worker_pool` fan-out / storage I/O |
| `ConcurrentSkipList` operations | `COMPUTE` (lock-free, linearizable) | no parking; contention retries bounded by CAS |
| `CompressedRadixTree::to_db_engine_art`, `BPlusTree::bridge_db_engine_page_index` | `COMPUTE` | pointer-level conversion, no copy |

`SYNC-GATE`: none. Cancellation: dropping a `$handle` stops the build at the next block; the partially built structure is freed and never observable.

---

# 43. FORMAL STATE MACHINE (`$stmac`): TREE REBALANCE & PERSISTENCE (`tree_rebalance_and_persistence_fsm`)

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

# 44. COMPLETE EXPORT DECLARATIONS (`$export`) & WORKED EXAMPLE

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
    lct.set_node_value(0u32, 10I64);
    lct.set_node_value(3u32, 25I64);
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

# 45. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 45.1 Cross-Language Parity Map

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

## 45.2 Tree Family Contract Matrix

| Container | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `AVLTree` / `RedBlackTree` / `OrderStatisticTree` | `O(log N)` insert/remove/select/rank | Owns balanced nodes in `$tier2_dram` | Concurrent read-only operations; mutating operations exclusive | `TreeBalanceViolation` |
| `BPlusTree` (`order_m = 128`) | `O(log_B N)` lookup; `O(log_B N + k)` range scan | Cache-line packed leaf pages; bridges `SimdBPlusPageIndex` | Concurrent reads safe | — |
| `WaveletTree` / `WaveletMatrix` | `O(N log sigma)` build; `O(log sigma)` rank/select/quantile | `O(N log sigma)` bits (succinct) | Immutable after `build`; concurrent reads safe | — |
| `SuffixTree` / `SuffixArrayLcpTree` | `O(N)` Ukkonen / SA-IS build; `O(\|P\|)` query | `O(N)` contiguous `$arr[u32]` | Immutable after `build`; concurrent reads safe | — |
| `FibonacciHeap` / `RadixHeap` | `O(1)` amortized insert/meld/decrease-key; `O(log N)` pop | Owns handle-indexed nodes | Exclusive (mutating operation) | `HeapUnderflowError`, `ERR_TREE_STALE_HANDLE`, `ERR_TREE_NOT_MONOTONE` |
| `SegmentTree` (lazy) | `O(log N)` apply/fold, `O(N)` build | node array `2N` in `$tier2_dram` (`$tier0_cache` when `N * sizeof(T) <= L2`) | Exclusive (mutating operation) (lazy push-down on reads) | `ERR_TREE_INDEX_OUT_OF_RANGE` |
| `IntervalTree` | `O(log N + k)` stab/overlap | augmented AVL nodes | Concurrent read-only operations | `ERR_TREE_BOUNDS_INVALID`, `ERR_TREE_STALE_HANDLE` |
| `AhoCorasick` | `O(sum patterns)` build; `O(text + matches)` search | dense DFA `states x 256` or sparse by pattern-set size | Immutable after build; concurrent reads safe | `ERR_TREE_PATTERN_INVALID` |
| `ConcurrentSkipList` | `O(log N)` expected | CAS-linked towers; epoch reclamation | lock-free, linearizable | none |
| `PersistentSegmentTree` | `O(log N)` per version update/query | Path-copied nodes (`O(Q log N)`) | Old versions immutable; `update_version` mutating | — |
| `LinkCutTree` | `O(log N)` amortized `link`/`cut`/`path_aggregate` | Splay-forest nodes | Exclusive (mutating operation) (even queries splay) | `CycleDetectedError`, `EdgeNotFound` |
| `MerkleTree::verify_proof` | `O(log N)` hashes | Pure verification over `&MerkleInclusionProof` | Pure; thread-safe | `MerkleProofVerificationError` |
| `DisjointSetForest` | `O(alpha(N))` amortized `find`/`union_sets` | Flat parent/rank arrays in `$tier0_cache`/`$tier2_dram` | Exclusive (mutating operation) (`find` path-compresses) | `DisjointSetOutOfBounds` |

## 45.3 Edge Cases & Invariants

1. **`RadixHeap` monotonicity**: `RadixHeap::push(key, val)` requires `key >= last_popped_key`; pushing a smaller key violates the monotone bucket invariant and fails—use `DAryHeap` or `FibonacciHeap` for non-monotone priorities.
2. **`LinkCutTree::link(u, v)` cycle guard**: linking two vertices already in the same tree returns `Err(CycleDetectedError)`; always check `connected(u, v)` or handle the `Result`.
3. **`LinkCutTree` mutating queries**: `connected`, `lca_rooted`, and `path_aggregate` are mutating operations because Sleator–Tarjan `access()` restructures preferred splay paths.
4. **`DisjointSetForest` vs `RollbackDisjointSet`**: `DisjointSetForest` uses path compression (`O(alpha(N))`), which is incompatible with `O(1)` undo; use `RollbackDisjointSet` (union-by-rank without path compression, `O(log N)`) when `snapshot()`/`rollback_to()` is needed.
5. **`MerkleTree` empty leaf list & odd leaf count**: building a `MerkleTree` with `0` leaves or verifying a tampered `sibling_path` returns `Err(MerkleProofVerificationError)`; odd-sized layers duplicate or promote the trailing node deterministically per spec.
6. **`ImplicitTreap::reverse_range(l, r)`**: lazy reversal tags are pushed down on `split_at` and element access; `l >= r` is a no-op.
7. **`FibonacciHeap::decrease_key` after `extract_min`**: the handle of the extracted element is stale (`ERR_TREE_STALE_HANDLE`); slots are recycled with a bumped generation, so reuse of an old handle can never touch a different element.
8. **Float keys**: `OrderedMap[f64, V]` requires a total order; use `TotalOrdF64` (IEEE `totalOrder`: `-NaN < -inf < ... < -0 < +0 < ... < inf < NaN`) or reject NaN at the boundary (`ERR_TREE_KEY_NOT_ORDERED`).
9. **`BPlusTree::range_scan` while mutating**: the returned `$list` is a copy; use `range` (borrowing iterator) for zero-copy scans, which statically excludes mutation.
10. **`WaveletTree::range_quantile(l, r, k)`**: `k` is 0-based within `[l, r)`; `k >= r - l` or `r > len` is `ERR_TREE_INDEX_OUT_OF_RANGE`, never a clamped result.
11. **`SuffixTree` alphabet**: byte alphabet with an implicit unique terminator; texts containing the byte `0x00` are handled (terminator is out-of-band, not a character).

## 45.4 Worked Example — `PersistentSegmentTree` + `MerkleTree` + `DisjointSetForest`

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

## 45.5 Performance, Platform & Test Guidance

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
    assert_eq(t.floor(&25).map($lambda(e): *e.0), Some(20));
    assert_eq(t.ceiling(&25).map($lambda(e): *e.0), Some(30));
    assert_eq(t.lower(&30).map($lambda(e): *e.0), Some(20));
    assert_eq(t.higher(&30).map($lambda(e): *e.0), Some(40));
    assert_eq(t.rank(&30), 2u64);
    assert_eq(t.nth(4u64).map($lambda(e): *e.0), Some(50));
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
    black_box(itree_1e6.stab(&500_000I64));
}
```

> **PENDING CONVENTION (R2-A3-12)**: the `$lambda(e): *e.0` lambda and `RadixHeap::try_push` (the `Result`-returning twin of `push`, whose printed `-> void` form aborts on violation) follow dominant sibling usage; lambdas follow conventions Section 30.1.
- **Cross-links**: [`std-data-structures-library.md`](std-data-structures-library.md), [`std-algorithms-library.md`](std-algorithms-library.md), [`database-engine.md`](../../engines/database-engine.md), [`std-algorithms-library.md`](std-algorithms-library.md), [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.


---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advanced-math-library.md`](std-advanced-math-library.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `$std::tree::<name>` lookup/hot-patch for all catalog containers | key | rule program | `MissingRule` | linear scan | [index](../math/std-advanced-math-library.md); errors `E12600`..`E12979` PENDING |

- **Storage format `.vgr`**: graphs and trees are stored by the binary format of [`std-graphs-vgr-format.md`](std-graphs-vgr-format.md) (struct nodes and edges, search-order levels, inode form in memory, LOUDS/BP/delta-CSR only as storage and transport encoding); module `vetra/std/graphs/vgr`.

---

# 46. STANDARD ADVANCED COLLECTIONS & DATA STRUCTURES LIBRARY ($std::collections)

- **NOTE**: This specification defines the complete Standard Collections Library (`$std::collections`, aliased as `$std::container`). It provides high-performance, cache-conscious data structures including SwissTable `HashMap` (open addressing with SIMD control-byte group probing), `BTreeMap`, inline `SmallVec`, `Deque`, `BinaryHeap`, and concurrent lock-free channels. For full **graph containers, balanced/spatial/persistent/cryptographic trees, graph algorithms, and graph/tree store formats** (`.vgr`, `GraphML`, `DOT`, `Newick`, `LinkCutTree`, `SuffixTree`, `MerkleTree`), see the [`std-graph-tree`](std-data-structures-library.md) package ([`std-data-structures-library.md`](std-data-structures-library.md), [`std-algorithms-library.md`](std-algorithms-library.md)). For **high-level containers & `$std::collections::abc` abstract collection traits** (`Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `BoundedDeque`, `UserDict`, `UserList`, `UserString`, and all 26 ABC traits), see [`std-data-structures-library.md`](std-data-structures-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (execution model)**: container operations are pure-local `COMPUTE` (no blocking, no SYNC-GATE). The only `ASYNC` operations are tier migration / reservation on far tiers (`reserve_async`, `place_async`, `bulk_load_async`) and the `BoundedQueue` wait forms (`push_wait`, `pop_wait`), which return `$handle[...]` and complete via `$intr`. Lock-free containers never park a thread. `$vmem` has six canonical tiers (`$tier0_cache` .. `$tier5_storage`); aliases resolve per [`containers-and-constants.md`](../../conventions/containers-and-constants.md).
- **NOTE (errors)**: recoverable failures use `CollectionError` (conventions, `E13260..E13279`) and `StdCollectionError` (this file, `E13280..E13299`); both are `Result[T, E]`-style with `try_*` forms, programming errors `$panic`.

## Table of Contents

1. Architecture & sub-namespace layout
2. Contiguous & inline containers: `SmallVec`, `Deque` (48.1-48.3), `ArrayVec`/`FlatMap`/`FlatSet`/`Slab`/`EnumMap` (48.3.1)
3. SwissTable `HashMap` (49), full method surface + `Entry` (49.1), hashers & DoS resistance (49.2)
4. B-Tree map (50), sets (50.0), `BTreeMap` full surface (50.1), set algebra (50.2)
5. Priority queues & concurrent containers: heap (51.1, 51.3), ring (51.2), concurrent catalogue (51.4), selection guide (51.5)
6. Formal state machine: hash-map resize
7. Work-stealing & channel stubs (superseded in detail by 51.4)
8. `$export`
9. Practical examples
10. Extended reference: signatures, complexity, errors, thread-safety, parity, migration, tests

---

# 47. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::collections` provides memory-efficient, cache-aligned containers optimized for predictable latency:

| Sub-Namespace | Core Data Structures | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::collections::vec`** | `Vector[T]`, `SmallVec[T, N]` (inline stack storage with heap fallback) | `$vmem.$tier2_dram` |
| **`$std::collections::deque`** | `Deque[T]` (circular ring-buffer double-ended queue) | `$vmem.$tier2_dram` |
| **`$std::collections::map`** | `HashMap[K, V]` (SwissTable SIMD 16-group probing), `BTreeMap[K, V]` (B-Tree cache lines) | `$vmem.$tier2_dram` |
| **`$std::collections::set`** | `HashSet[T]`, `BTreeSet[T]` | `$vmem.$tier2_dram` |
| **`$std::collections::heap`** | `BinaryHeap[T]` (4-ary cache-friendly max/min priority queue) | `$vmem.$tier0_cache` |
| **`$std::collections::concurrent`** | `ConcurrentHashMap[K, V]`, `LockFreeQueue[T]` (Michael-Scott atomic CAS), `RingBuffer[T]`, `ConcurrentSkipListMap[K, V]`, `CopyOnWriteList[T]`, `BoundedQueue[T]`, `ChaseLevWorkStealingDeque[T]` | `$vmem.$tier0_cache` / `$vmem.$tier2_dram` |
| **`$std::collections::flat`** | `FlatMap[K, V]`, `FlatSet[T]`, `ArrayVec[T, N]`, `Slab[T]`, `EnumMap[E, V]` | `$vmem.$tier2_dram` |

---

# 48. CONTIGUOUS & INLINE CONTAINERS ($std::collections::vec & deque)

## 48.1 Zero-Allocation `SmallVec[T, N]`
Provides inline stack allocation for $N$ elements, automatically migrating to heap DRAM if capacity exceeds $N$:

```vetra
$class: "SmallVec"[T, N: u32] {
    $field: $arr[T, N]: inline_buffer;
    $field: *mut T: heap_buffer;
    $field: u32 length;
    $field: u32 capacity;
    $field: bool is_heap_allocated;

    $fn:"new"() -> SmallVec[T, N];
    $fn:"push"(T item) -> void;
    $fn:"pop"() -> Option[T];
    $fn:"get"(u32 index) -> Option[&T];
    $fn:"get_mut"(u32 index) -> Option[&mut T];
    $fn:"len"() -> u32;
    $fn:"clear"() -> void;
}
```

## 48.2 Double-Ended Ring-Buffer `Deque[T]`
Provides $O(1)$ push/pop at both head and tail using circular buffer indexing:

```vetra
$class: "Deque"[T] {
    $field: $buf[T]: ring_buffer;
    $field: u64 head_idx;
    $field: u64 tail_idx;
    $field: u64 length;
    $field: u64 capacity;

    $fn:"new"(u64 initial_capacity) -> Deque[T];
    $fn:"push_front"(T item) -> void;
    $fn:"push_back"(T item) -> void;
    $fn:"pop_front"() -> Option[T];
    $fn:"pop_back"() -> Option[T];
    $fn:"peek_front"() -> Option[&T];
    $fn:"peek_back"() -> Option[&T];
}
```

## 48.3 `SmallVec[T, N]` and `Deque[T]` full method surface

Execution class of every method in this section: pure-local `COMPUTE` (no blocking, no gates) unless a row says `ASYNC`. All `$vmem` allocation goes through the container's allocator parameter (default `$vmem_default`, tier `$tier2_dram`); a spill to the heap is the only allocation `SmallVec` ever performs.

| Group | `SmallVec[T, N]` signature | Returns / errors | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Construct | `new() -> SmallVec[T, N]` | no allocation, `is_heap_allocated == false` | `O(1)` | `N * size_of[T]` bytes live in the object itself |
| Construct | `with_capacity(u64 cap) -> SmallVec[T, N]` | heap-allocates only if `cap > N` | `O(1)` | |
| Construct | `from_slice(&[T] s) -> SmallVec[T, N]` (`T: Clone`), `from_array($arr[T, M] a)` | spills iff `len > N` | `O(len)` | |
| Size | `len() -> u64`, `is_empty() -> bool`, `capacity() -> u64`, `inline_size() -> u64` (= `N`), `spilled() -> bool` | | `O(1)` | `capacity() == N` while inline |
| Access | `get(u64 i) -> Option[&T]`, `get_mut(u64 i) -> Option[&mut T]`, `first()`, `last()`, `as_slice() -> &[T]`, `as_mut_slice() -> &mut [T]` | `None` out of range | `O(1)` | |
| Add | `push(T item)`, `insert(u64 i, T item)`, `extend[I: $iter[T]](I it)`, `insert_many(u64 i, I it)` | `push` past `N` triggers one spill (copy to heap slab of `2 * N`) | amort. `O(1)` / `O(len - i)` | after a spill, borrows from the inline buffer are invalidated (borrow checker rejects them) |
| Add | `try_push(T item) -> Result[$void, CollectionError]` | `ERR_COLL_ALLOC` | | no panic on OOM |
| Remove | `pop() -> Option[T]`, `remove(u64 i) -> T`, `swap_remove(u64 i) -> T`, `truncate(u64 n)`, `clear()`, `drain(range r) -> $iter[T]`, `retain(pred)`, `dedup()` | panics if `i >= len` | as `$list` | semantics identical to `$list[T]` (see [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md) 1.1.2) |
| Capacity | `reserve(u64 additional)`, `try_reserve(u64) -> Result[$void, CollectionError]`, `shrink_to_fit()` | `shrink_to_fit` moves the data back inline when `len <= N` and frees the slab | `O(len)` | demotion is the inverse of the spill |
| Convert | `into_vec() -> Vector[T]` (moves the heap slab when spilled, otherwise allocates), `into_inner() -> Result[$arr[T, N], SmallVec[T, N]]` (only when `len == N`) | | `O(1)` / `O(len)` | |
| Compare | `eq`, `cmp`, `hash` lexicographic | | `O(len)` | |

| Group | `Deque[T]` signature | Returns / errors | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Construct | `new(u64 initial_capacity) -> Deque[T]`, `from_vec(Vector[T] v) -> Deque[T]` (adopts the slab, `O(1)`), `from_iter[I: $iter[T]](I it)` | capacity is rounded up to a power of two so `idx & (cap - 1)` wraps | `O(1)` / `O(n)` | |
| Size | `len()`, `is_empty()`, `capacity()` | | `O(1)` | |
| Ends | `push_front`, `push_back`, `pop_front`, `pop_back`, `peek_front -> Option[&T]`, `peek_back`, `front_mut`, `back_mut` | `push_*` grows geometrically (x2) when full | amort. `O(1)` | growth re-linearises the ring: `head_idx` becomes `0` |
| Index | `get(u64 i) -> Option[&T]`, `get_mut`, `swap(u64 i, u64 j)`, `index(u64 i) -> &T` (panics out of range) | logical index `0` = front | `O(1)` | |
| Middle | `insert(u64 i, T v)`, `remove(u64 i) -> Option[T]`, `swap_remove_front(u64 i)`, `swap_remove_back(u64 i)`, `split_off(u64 at) -> Deque[T]`, `append(&mut Deque[T] other)` | moves the shorter side | `O(min(i, len - i))` | |
| Views | `as_slices() -> (&[T], &[T])` (front part, wrapped part), `as_mut_slices()`, `make_contiguous() -> &mut [T]` (rotates in place, `O(len)`), `range(range r) -> $iter[&T]`, `iter()`, `iter_mut()`, `drain(range r)` | slices alias the ring | `O(1)` | `make_contiguous` invalidates borrows |
| Order | `rotate_left(u64 k)`, `rotate_right(u64 k)`, `truncate(u64 n)`, `retain(pred)`, `resize(u64 n, T v)`, `binary_search(&T) -> Result[u64, u64]` (sorted deque), `partition_point(pred)` | `rotate_*` panics if `k > len` | `O(min(k, len - k))` | |
| Capacity | `reserve`, `try_reserve`, `shrink_to_fit`, `clear` | | `O(len)` | `clear` drops front-to-back |

### 48.3.1 Additional contiguous containers

```vetra
# Fixed-capacity vector: never allocates, never spills. Equivalent of arrayvec::ArrayVec / C++26 std::inplace_vector.
$class: "ArrayVec"[T, N: u32] {
    $field: $arr[T, N]: storage;
    $field: u32 length;

    $fn:"new"() -> ArrayVec[T, N];
    $fn:"push"(T item) -> void;                                         # $panic if full
    $fn:"try_push"(T item) -> Result[$void, CollectionError];           # ERR_COLL_FULL
    $fn:"pop"() -> Option[T];
    $fn:"len"() -> u32;
    $fn:"capacity"() -> u32;                                            # == N, const
    $fn:"as_slice"() -> &[T];
    $fn:"remove"(u32 index) -> T;
    $fn:"swap_remove"(u32 index) -> T;
    $fn:"clear"() -> void;
}

# Sorted-vector map and set: O(log n) lookup, O(n) insert, contiguous iteration, no per-node allocation.
# Equivalent of C++23 std::flat_map / std::flat_set and Boost flat_map; best for read-mostly data < 4096 entries.
$class: "FlatMap"[K: Comparable, V] {
    $field: Vector[K] keys;
    $field: Vector[V] values;

    $fn:"new"() -> FlatMap[K, V];
    $fn:"from_sorted_unique"(Vector[K] keys, Vector[V] values) -> Result[FlatMap[K, V], CollectionError];   # ERR_COLL_NOT_SORTED
    $fn:"insert"(K key, V value) -> Option[V];
    $fn:"get"(&K key) -> Option[&V];
    $fn:"remove"(&K key) -> Option[V];
    $fn:"range"(&K lo, &K hi) -> $iter[(&K, &V)];
    $fn:"lower_bound"(&K key) -> u64;
}

$class: "FlatSet"[T: Comparable] {
    $field: Vector[T] items;
    $fn:"new"() -> FlatSet[T];
    $fn:"insert"(T value) -> bool;
    $fn:"contains"(&T value) -> bool;
    $fn:"remove"(&T value) -> bool;
}

# Generational slab: stable u64 keys (index + generation), O(1) insert/remove/get, freed slots are reused.
# Equivalent of the Rust slab / slotmap crates and the "handle" pattern used by game engines.
$struct: SlabKey { $field: u32 index; $field: u32 generation; }
$struct: SlabEntry[T] { $field: Option[T] value; $field: u32 generation; $field: u32 next_free; }

$class: "Slab"[T] {
    $field: Vector[SlabEntry[T]] entries;
    $field: u32 free_head;
    $field: u64 live;

    $fn:"new"() -> Slab[T];
    $fn:"insert"(T value) -> SlabKey;
    $fn:"get"(SlabKey k) -> Option[&T];            # None for a stale generation (ABA-safe)
    $fn:"get_mut"(SlabKey k) -> Option[&mut T];
    $fn:"remove"(SlabKey k) -> Option[T];
    $fn:"len"() -> u64;
    $fn:"iter"() -> $iter[(SlabKey, &T)];
}

# Enum-indexed dense map: one array slot per enum variant (EnumMap / EnumSet of Java, enum_map of Rust).
$class: "EnumMap"[E: $enum, V] {
    $field: $arr[Option[V], E::VARIANT_COUNT]: slots;
    $fn:"new"() -> EnumMap[E, V];
    $fn:"insert"(E key, V value) -> Option[V];
    $fn:"get"(E key) -> Option[&V];
    $fn:"remove"(E key) -> Option[V];
    $fn:"iter"() -> $iter[(E, &V)];                 # variant (discriminant) order, deterministic
}
```

```vetra
# Worked example: bounded packet scratch list that must never touch the heap in the ISR bottom half.
$fn:"collect_vlan_stack"(&[u8] frame) -> Result[ArrayVec[u16, 4], CollectionError] {
    $var: ArrayVec[u16, 4] tags <- ArrayVec[u16, 4]::new();
    $var: u64 off <- 12u;
    while (off + 4u <= frame.len()) {
        $var: u16 tpid <- (frame[off] as u16 << 8) | frame[off + 1u] as u16;
        if (tpid != 0x8100 && tpid != 0x88A8) { break; }
        $try: tags.try_push((frame[off + 2u] as u16 << 8) | frame[off + 3u] as u16)?;   # ERR_COLL_FULL on a 5th tag
        off <- off + 4u;
    }
    $ret Ok(tags);
}
```

Memory and tier behaviour of the section-2 types: `ArrayVec`, `EnumMap` and the inline buffer of `SmallVec` live wherever their owner lives (stack = `$tier0_cache`-resident frame, or inside a heap object on `$tier2_dram`); `FlatMap`, `FlatSet`, `Slab` and a spilled `SmallVec` own `$vmem` slabs that may be placed with `place($tier3_cxl)` / `place_async($tier5_storage)` (ASYNC, logical addresses unchanged, see conventions Section 59). Thread-safety: all are `Send` if their elements are, `Sync` for shared reads only; none is internally synchronised.


---

# 49. SWISSTABLE SIMD-ACCELERATED HASH MAP ($std::collections::map)

The primary associative container is modeled after Google's SwissTable architecture:
1. **Control Byte Table**: 1 byte of metadata per bucket storing top 7 bits of hash or special states (`EMPTY`, `DELETED`).
2. **SIMD 16-Group Probing**: Evaluates 16 control bytes simultaneously in a single CPU cycle using AVX2/SSE/NEON vector instructions.
3. **High Load Factor**: Operates efficiently up to 87.5% capacity before resizing.

```vetra
$struct: SwissTableControlByte {
    u8 tag; # 0x80 = Empty, 0xFE = Deleted, 0x00..0x7F = H2 hash bits
}

$class: "HashMap"[K: Hashable + Equatable, V] {
    $field: $buf[SwissTableControlByte]: control_table;
    $field: $buf[(K, V)]: slot_table;
    $field: u64 capacity;
    $field: u64 active_count;
    $field: u64 growth_threshold;

    $fn:"new"() -> HashMap[K, V];
    $fn:"with_capacity"(u64 capacity) -> HashMap[K, V];
    $fn:"insert"(K key, V value) -> Option[V];
    $fn:"get"(&K key) -> Option[&V];
    $fn:"get_mut"(&K key) -> Option[&mut V];
    $fn:"remove"(&K key) -> Option[V];
    $fn:"contains_key"(&K key) -> bool;
    $fn:"len"() -> u64;
    $fn:"clear"() -> void;
}
```

## 49.1 `HashMap[K, V, H]` full method surface and the `Entry` API

`HashMap[K, V, H <- DefaultHasher]` is the `$std::collections` counterpart of the language-level `$hash_table[K, V, H]` / `$dict` (conventions 3.1-3.2): same SwissTable engine, but a plain library class usable from code that does not import the container keywords. Execution class: every method is pure-local `COMPUTE`; only `reserve_async`/`place_async` are `ASYNC`. Rehash (resize at load factor `> 0.875`) is performed inline by the inserting call, `O(n)` for that call, amortised `O(1)`; it invalidates all borrows of keys and values.

| Group | Signature | Returns / errors | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Construct | `new()`, `with_capacity(u64 n)`, `with_hasher(H h)`, `with_capacity_and_hasher(u64 n, H h)`, `from_iter[I: $iter[(K, V)]](I it)` | `with_capacity` allocates `ceil_pow2(n * 8 / 7)` buckets | `O(1)` / `O(n)` | no allocation for `new()` |
| Construct | `try_with_capacity(u64 n) -> Result[HashMap[K, V, H], CollectionError]` | `ERR_COLL_CAPACITY_OVERFLOW`, `ERR_COLL_ALLOC` | `O(1)` | |
| Query | `get(&K k) -> Option[&V]`, `get_key_value(&K k) -> Option[(&K, &V)]`, `contains_key(&K k) -> bool`, `len()`, `is_empty()`, `capacity()` | | `O(1)` avg | key may be any `Q` with `K: Borrow[Q]` (e.g. `str` lookup in `HashMap[String, V]`) |
| Query | `get_many_mut[M: u32]([&K; M] ks) -> Option[[&mut V; M]]` | `None` if any key missing or two keys are equal | `O(M^2)` | disjoint exclusive borrows |
| Mutate | `insert(K k, V v) -> Option[V]` | returns the displaced value; the *old key is kept* | amort. `O(1)` | |
| Mutate | `try_insert(K k, V v) -> Result[&mut V, OccupiedError[K, V]]` | `Err` when present, value not moved in | | |
| Mutate | `remove(&K k) -> Option[V]`, `remove_entry(&K k) -> Option[(K, V)]` | tombstone (`0xFE`) unless the group still has an `EMPTY` byte, then the slot is reset to `EMPTY` directly | `O(1)` avg | |
| Mutate | `get_mut(&K k) -> Option[&mut V]`, `retain(Fn(&K, &mut V) -> bool)`, `clear()`, `drain() -> $iter[(K, V)]`, `extend[I: $iter[(K, V)]](I it)` | `clear` keeps capacity; `drain` empties even if dropped early | `O(capacity)` | |
| Capacity | `reserve(u64 n)`, `try_reserve(u64 n) -> Result[$void, CollectionError]`, `shrink_to_fit()`, `shrink_to(u64 n)`, `reserve_async(u64 n) -> $handle[Result[$void, CollectionError]]` | `reserve_async` is `ASYNC`, required when the table sits on `$tier3_cxl`/`$tier4_zram`/`$tier5_storage` | `O(n)` | |
| Iterate | `iter() -> $iter[(&K, &V)]`, `iter_mut()`, `keys()`, `values()`, `values_mut()`, `into_keys()`, `into_values()`, `into_iter()` | order = bucket order, hash-seeded, NOT stable across runs | `O(capacity)` | `vetra test --deterministic` fixes the seed |
| Entry | `entry(K k) -> Entry[K, V]` | see below | `O(1)` avg, one probe | |
| Hasher | `hasher() -> &H` | | | |
| Compare | `eq` (same key set and equal values; order-insensitive), `hash` is NOT provided (no canonical order) | | `O(n)` | |

```vetra
$enum: Entry[K, V] {
    Occupied(OccupiedEntry[K, V]),
    Vacant(VacantEntry[K, V])
}

# Entry methods (one hash computation + one probe sequence for the whole chain)
#   or_insert(V default) -> &mut V
#   or_insert_with(Fn() -> V f) -> &mut V
#   or_insert_with_key(Fn(&K) -> V f) -> &mut V
#   or_default() -> &mut V                       (V: Default)
#   and_modify(Fn(&mut V) f) -> Entry[K, V]
#   key() -> &K
#   OccupiedEntry: get(), get_mut(), into_mut(), insert(V) -> V, remove() -> V, remove_entry() -> (K, V)
#   VacantEntry:   insert(V) -> &mut V, into_key() -> K

$fn:"word_histogram"(&[str] words) -> HashMap[str, u64] {
    $var: HashMap[str, u64] counts <- HashMap[str, u64]::with_capacity(words.len());
    for (w in words.iter()) {
        counts.entry(*w).and_modify($lambda(c): *c <- *c + 1u).or_insert(1u);
    }
    $ret counts;
}
```

## 49.2 Hashers, DoS resistance and key requirements

- **`Hasher` / `BuildHasher` traits**: `$trait: Hasher { write(&[u8] bytes); write_u64(u64 v); finish() -> u64 }`, `$trait: BuildHasher { type H: Hasher; build_hasher() -> H }`. Keys implement `Hashable`, derived by `@derive(Hashable)` (field-wise, order-sensitive) and consistent with `Equatable` (`a == b => hash(a) == hash(b)`; violating it is a logic error that loses entries, never UB).
- **Default hasher** `DefaultHasher`: SipHash-1-3 keyed with a per-table 128-bit seed drawn from the CSPRNG at `new()` (HashDoS resistant). Seed failure raises `ERR_STDCOL_HASH_SEED`. `FoldHasher` (non-keyed-per-key fast path, 8 B/cycle) and `Xxh3Hasher` (see [`std-hash-library.md`](std-hash-library.md)) are opt-in via the `H` parameter; `IdentityHasher` is for already-hashed keys (`u64` ids from `Slab`).
- **Float keys**: `float32/float64` are not `Hashable`; wrap in `OrderedFloat[F]` (total order, all NaNs equal, `-0.0 == +0.0`) or `$frozen`-quantise before use (conventions 16.4).
- **Iteration + mutation**: mutation of structure during iteration is rejected at compile time; there is no `ConcurrentModificationException` in single-owner containers. `ERR_STDCOL_CONCURRENT_MODIFICATION` exists only for the dynamic (`$any`/FFI) path where the borrow checker cannot see the aliasing.
- **SIMD probing**: control group width is 16 B on SSE2/NEON, 32 B with AVX2, 64 B with AVX-512BW and SVE2 `match` when the vector length allows it; the scalar fallback (`riscv64`, `wasm32` without simd128) uses 8-byte SWAR (`0x80808080_80808080` high-bit mask). All variants produce identical iteration order for the same seed.


---

# 50. CACHE-CONSCIOUS B-TREE MAP ($std::collections::map::btree)

Provides sorted, deterministic ordered traversals with nodes sized to match 64-byte or 128-byte cache lines:

```vetra
$class: "BTreeMap"[K: Comparable, V] {
    $field: *void root_node_ptr;
    $field: u64 length;

    $fn:"new"() -> BTreeMap[K, V];
    $fn:"insert"(K key, V value) -> Option[V];
    $fn:"get"(&K key) -> Option[&V];
    $fn:"remove"(&K key) -> Option[V];
    $fn:"range"(Bound[K] lo, Bound[K] hi) -> $iter[(&K, &V)];
    $fn:"try_range"(Bound[K] lo, Bound[K] hi) -> Result[$iter[(&K, &V)], StdCollectionError];   # ERR_STDCOL_INVALID_RANGE
    $fn:"range_query"(&K start_bound, &K end_bound) -> $list[(&K, &V)];   # legacy allocating form, kept for compatibility
    $fn:"min_entry"() -> Option[(&K, &V)];
    $fn:"max_entry"() -> Option[(&K, &V)];
}
```

---

## 50.0 SwissTable `HashSet[T]` & Cache-Line `BTreeSet[T]` (`$std::collections::set`)
Implements the `$std::collections::set` sub-namespace promised in Section 47 for unique membership sets and ordered range sets:
```vetra
$class: "HashSet"[T: Hashable + Equatable] {
    $field: HashMap[T, $void] inner_map;   # zero-sized value, see 4.2
    $fn:"new"() -> HashSet[T];
    $fn:"insert"(T value) -> bool;
    $fn:"contains"(&T value) -> bool;
    $fn:"remove"(&T value) -> bool;
    $fn:"len"() -> u64;
}

$class: "BTreeSet"[T: Comparable] {
    $field: BTreeMap[T, $void] inner_tree;
    $fn:"new"() -> BTreeSet[T];
    $fn:"insert"(T value) -> bool;
    $fn:"contains"(&T value) -> bool;
    $fn:"range"(Bound[T] lo, Bound[T] hi) -> $iter[&T];
}
```

## 50.1 `BTreeMap[K, V]` full method surface (cursor, range and bulk operations)

Nodes hold `B = 11` keys (`2B - 1 = 21` max, ~64 B-aligned key array + child array), so a lookup touches `ceil(log_12 n)` cache-line groups. Iteration order is key order and deterministic. Execution class: `COMPUTE` throughout; `bulk_load_async` is `ASYNC`.

| Group | Signature | Returns / errors | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Construct | `new()`, `from_sorted_iter[I: $iter[(K, V)]](I it) -> Result[BTreeMap[K, V], CollectionError]` | bottom-up bulk load, `ERR_COLL_NOT_SORTED` if the input is not strictly increasing | `O(n)` | 100% leaf fill option: `with_fill(percent)` |
| Query | `get(&K)`, `get_key_value(&K)`, `contains_key(&K)`, `len()`, `is_empty()` | | `O(log n)` | |
| Query | `first_key_value() -> Option[(&K, &V)]`, `last_key_value()`, `first_entry()`, `last_entry()` | | `O(log n)` | min/max |
| Query | `range(Bound[K] lo, Bound[K] hi) -> $iter[(&K, &V)]` (double-ended), `range_mut(...)` | **`$panic`** if `lo > hi` or both bounds are `Excluded` and equal (use `try_range` for `ERR_STDCOL_INVALID_RANGE`) | `O(log n + k)` | replaces the legacy `range_query(&K, &K) -> $list` which allocated |
| Mutate | `insert(K, V) -> Option[V]`, `remove(&K) -> Option[V]`, `remove_entry(&K)`, `pop_first() -> Option[(K, V)]`, `pop_last()`, `retain(Fn(&K, &mut V) -> bool)`, `clear()` | | `O(log n)` | |
| Mutate | `entry(K) -> BTreeEntry[K, V]` | same chain as `HashMap::entry` | `O(log n)` | |
| Bulk | `append(&mut BTreeMap[K, V] other)` (other wins on duplicate keys, left empty), `split_off(&K key) -> BTreeMap[K, V]` (keys `>= key`), `extend` | | `O(n + m)` / `O(log n)` | |
| Cursor | `lower_bound(Bound[K]) -> Cursor[K, V]`, `upper_bound(Bound[K])`, `Cursor::{peek_next, peek_prev, move_next, move_prev, key, value}`, `CursorMut::{insert_before, insert_after, remove_current}` | cursors borrow the map; `insert_*` errors if order would break (`ERR_COLL_NOT_SORTED`) | `O(1)` per step | |
| Iterate | `iter()`, `iter_mut()`, `keys()`, `values()`, `values_mut()`, `into_iter()`, `rev()` | key order | `O(n)` | |
| Persist | `bulk_load_async(path) -> $handle[Result[BTreeMap[K, V], CollectionError]]` | `ASYNC`, streams sorted runs from a `$tier5_storage` file | `O(n)` | |

`Bound[K]` is the enum `Included(K) | Excluded(K) | Unbounded`; range literals `a..b`, `a..=b`, `..b`, `a..` convert to it.

```vetra
# Worked example: time-window scan over an event index, then eviction of everything older than the window.
$fn:"scan_and_evict"(&mut BTreeMap[u64, Event] index, u64 now, u64 window_ms) -> u64 {
    $var: u64 cutoff <- now - window_ms;
    $var: u64 recent <- 0u;
    for ((ts, ev) in index.range(cutoff..=now)) {
        if (ev.severity >= Severity::Warn) { recent <- recent + 1u; }
    }
    $var: BTreeMap[u64, Event] keep <- index.split_off(&cutoff);   # keep = keys >= cutoff, index = keys < cutoff
    $var: u64 evicted <- index.len();
    index.clear();
    index.append(&mut keep);                                        # O(n + m) re-merge of the retained suffix
    $std::io::println("evicted {evicted} events, {recent} warnings in window");
    $ret recent;
}
```

## 50.2 `HashSet[T]` / `BTreeSet[T]` full method surface and set algebra

`HashSet[T, H]` wraps `HashMap[T, $void, H]` (zero-sized value, no per-slot payload); `BTreeSet[T]` wraps `BTreeMap[T, $void]`. The earlier `HashMap[T, bool]` representation is replaced: `$void` values occupy 0 bytes, so a `HashSet[u64]` costs `1 B + 8 B` per bucket, not `1 B + 16 B`.

| Group | `HashSet` / `BTreeSet` signature | Returns | Complexity |
| :--- | :--- | :--- | :--- |
| Mutate | `insert(T v) -> bool` (true if newly inserted), `replace(T v) -> Option[T]`, `remove(&T v) -> bool`, `take(&T v) -> Option[T]`, `retain(Fn(&T) -> bool)`, `clear()`, `drain()`, `extend(it)` | | `O(1)` avg / `O(log n)` |
| Query | `contains(&T v)`, `get(&T v) -> Option[&T]`, `len()`, `is_empty()`, `is_subset(&Self)`, `is_superset(&Self)`, `is_disjoint(&Self)` | `bool` | `O(min(n, m))` hash / `O(n + m)` ordered |
| Algebra (lazy) | `union(&Self) -> $iter[&T]`, `intersection(&Self)`, `difference(&Self)`, `symmetric_difference(&Self)` | lazy iterators; `BTreeSet` variants yield in sorted order and merge in `O(n + m)` | `O(n + m)` |
| Algebra (operators) | `a \| b`, `a & b`, `a - b`, `a ^ b` on `&HashSet`/`&BTreeSet` return a new owned set | owned set, allocates | `O(n + m)` |
| BTreeSet only | `range(Bound[T], Bound[T])`, `first()`, `last()`, `pop_first()`, `pop_last()`, `split_off(&T)`, `append(&mut Self)` | | `O(log n)` |

Operators `|`, `&`, `-`, `^` on sets are the library `BitOr/BitAnd/Sub/BitXor` trait implementations; they are not new operators.


---

# 51. PRIORITY QUEUES & CONCURRENT CONTAINERS

## 51.1 4-ary Cache-Aligned `BinaryHeap[T]`
Provides max/min priority queue operations with branch-free indexing:
```vetra
$class: "BinaryHeap"[T: Comparable] {
    $field: $buf[T]: heap_data;
    $field: bool is_min_heap;

    $fn:"new_max"() -> BinaryHeap[T];
    $fn:"new_min"() -> BinaryHeap[T];
    $fn:"push"(T item) -> void;
    $fn:"pop"() -> Option[T];
    $fn:"peek"() -> Option[&T];
}
```

## 51.2 Lock-Free Atomic Multi-Producer Multi-Consumer `RingBuffer[T]`
```vetra
$class: "RingBuffer"[T] {
    $field: $buf[T]: storage;
    $field: u64 capacity;
    $field: $atomic[u64]: write_cursor;
    $field: $atomic[u64]: read_cursor;

    $fn:"new"(u64 power_of_two_capacity) -> Result[RingBuffer[T], StdCollectionError];   # ERR_STDCOL_CAPACITY_NOT_POW2
    $fn:"new_spsc"(u64 power_of_two_capacity) -> Result[RingBuffer[T], StdCollectionError];   # wait-free single-producer single-consumer mode
    $fn:"push_checked"(T item) -> Result[$void, CollectionError];   # ERR_COLL_FULL
    $fn:"capacity"() -> u64;
    $fn:"try_push"(T item) -> bool;
    $fn:"try_pop"() -> Option[T];
    $fn:"available_read"() -> u64;
    $fn:"available_write"() -> u64;
}
```

## 51.3 `BinaryHeap[T]` full method surface

The heap is an implicit 4-ary array heap (children of `i` at `4i+1 .. 4i+4`), so a sift touches `log_4 n` levels and each level's four children share one 64-byte line for 8-byte elements. `new_max()` / `new_min()` choose the ordering at construction; `is_min_heap` is fixed for the life of the heap. Execution class: `COMPUTE`.

| Group | Signature | Returns / errors | Complexity |
| :--- | :--- | :--- | :--- |
| Construct | `new_max()`, `new_min()`, `with_capacity(u64 n, bool min)`, `from_vec(Vector[T])` (Floyd heapify), `from_iter(it)`, `with_cmp(Fn(&T, &T) -> Ordering)` | | `O(1)` / `O(n)` |
| Query | `peek() -> Option[&T]`, `len()`, `is_empty()`, `capacity()`, `iter() -> $iter[&T]` (arbitrary order), `as_slice() -> &[T]` | | `O(1)` |
| Mutate | `push(T)`, `pop() -> Option[T]`, `push_pop(T) -> T` (fused, one sift), `replace_top(T) -> Option[T]`, `peek_mut() -> Option[PeekMut[T]]` (sifts down on drop of the guard if the top was mutated), `append(&mut BinaryHeap[T])`, `retain(pred)`, `clear()`, `drain() -> $iter[T]` | `append` uses rebuild when the other heap is large (`O(n + m)`) else repeated push | `O(log n)` |
| Convert | `into_vec() -> Vector[T]` (heap order), `into_sorted_vec() -> Vector[T]` (ascending, in place heapsort), `into_iter_sorted() -> $iter[T]` (lazy, pops one by one) | | `O(1)` / `O(n log n)` |
| Capacity | `reserve`, `try_reserve`, `shrink_to_fit` | `ERR_COLL_ALLOC` | `O(n)` |

- The comparison must be a strict weak ordering consistent over the heap's lifetime; changing a key through interior mutability while it is in the heap is a logic error (the heap stays memory-safe, ordering becomes unspecified). For float priorities use `OrderedFloat[F]`.
- **Not provided**: decrease-key / indexed heaps (use `Slab` keys with lazy deletion, or a `BTreeMap[(Priority, SlabKey), V]`), pairing/Fibonacci heaps (`$std::graphs` provides them with graph algorithms).

```vetra
# Worked example: k-way merge of sorted runs with a min-heap (external merge sort inner loop).
$struct: RunHead { $field: u64 key; $field: u32 run; $field: u32 pos; }

$fn:"k_way_merge"(&[Vector[u64]] runs) -> Vector[u64] {
    $var: BinaryHeap[RunHead] heap <- BinaryHeap[RunHead]::with_cmp($lambda(a, b): b.key.cmp(&a.key));   # reversed => min-heap
    $var: u64 total <- 0u;
    for ((i, r) in runs.iter().enumerate()) {
        total <- total + r.len();
        if (!r.is_empty()) { heap.push(RunHead { key: r[0], run: i as u32, pos: 0u32 }); }
    }
    $var: Vector[u64] out <- Vector[u64]::with_capacity(total);
    while (!heap.is_empty()) {
        $var: RunHead h <- heap.pop().unwrap();
        out.push(h.key);
        $var: u32 nxt <- h.pos + 1u32;
        if (nxt as u64 < runs[h.run].len()) {
            heap.push(RunHead { key: runs[h.run][nxt], run: h.run, pos: nxt });
        }
    }
    $ret out;
}
```

## 51.4 Concurrent containers: full specification

Execution classes: `LockFreeQueue`, `RingBuffer`, `ChaseLevWorkStealingDeque`, `ConcurrentHashMap`, `ConcurrentSkipListMap` are lock-free or wait-free and perform no blocking; their `try_*` methods are pure-local atomic sequences (not SYNC-GATEs: the only SYNC-GATE-class atomic is the engine's `__pipeline__` slot commit, which these containers do not use). The blocking-looking forms (`push_wait`, `pop_wait`, `recv`) exist only on `BoundedQueue` and are `ASYNC`: they return `$handle[T]` and complete through `$intr` / `$intr_cycle` when a slot or item becomes available; there is no thread parking.

| Type | Algorithm | Progress | Key operations | Memory reclamation | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `RingBuffer[T]` | Vyukov bounded MPMC ring, per-slot sequence number, power-of-two capacity | lock-free (wait-free SPSC mode via `new_spsc`) | `try_push`, `try_pop`, `available_read`, `available_write`, `capacity` | none (slots reused) | `try_push` on full returns `false`; `push_checked` returns `Err(ERR_COLL_FULL)` |
| `LockFreeQueue[T]` | Michael-Scott linked queue | lock-free (MPMC), wait-free enqueue in MPSC mode | `enqueue`, `try_dequeue`, `is_empty`, `approx_len` | epoch-based reclamation (EBR); hazard pointers selectable via `new_hp()` | unbounded: enqueue allocates a node (`$tier2_dram`), failure -> `ERR_COLL_ALLOC` through `try_enqueue` |
| `ChaseLevWorkStealingDeque[T]` | Chase-Lev dynamic circular deque | owner ops wait-free, `steal_top` lock-free | `push_bottom`, `pop_bottom`, `steal_top -> StealResult[T]` (`Empty`, `Success(T)`, `Retry`), `len_hint` | grown buffers retired through EBR | owner thread only for `*_bottom`; used by `$tc` worker pools |
| `ConcurrentHashMap[K, V]` | `shard_count` independent SwissTables, each guarded by a sharded reader-writer spin word, resize per shard | lock-free reads (optimistic version check), blocking-free writers (CAS the shard word; contended writers retry, never park) | `insert`, `get` (returns a clone: `Option[V]`, `V: Clone`), `get_with(&K, Fn(&V) -> R) -> Option[R]`, `remove`, `entry_and_modify`, `compute_if_absent(K, Fn() -> V)`, `len_approx`, `iter_snapshot()` | per-shard epoch | `shard_count` default `next_pow2(4 * core_count)`; `iter_snapshot` is weakly consistent (never sees a torn entry) |
| `ConcurrentSkipListMap[K, V]` | lock-free skip list (Fraser/Herlihy), probabilistic level `p = 1/4`, max level 32 | lock-free | `insert`, `get`, `remove`, `range(lo, hi) -> $iter[(K, V)]`, `first_entry`, `pop_first` | EBR | sorted concurrent map; Java `ConcurrentSkipListMap` / Rust `crossbeam-skiplist` |
| `CopyOnWriteList[T]` | immutable snapshot swapped via one `$atomic` pointer | reads wait-free, writes copy `O(n)` | `snapshot() -> $arc[[T]]`, `push`, `set`, `remove`, `iter()` (over a snapshot) | `$arc` refcount | for read-mostly listener lists |
| `BoundedQueue[T]` | ring + two async wait lists (`$chan_ring` parity) | lock-free fast path; slow path registers a waker | `push_wait(T) -> $handle[Result[$void, CollectionError]]`, `pop_wait() -> $handle[Result[T, CollectionError]]`, `try_push`, `try_pop`, `close()` | n/a | `ERR_COLL_CLOSED` after `close()` and drain; replaces Java `ArrayBlockingQueue`/`LinkedBlockingQueue`/`SynchronousQueue` (capacity `0` = rendezvous) and Python `queue.Queue` |

```vetra
$enum: StealResult[T] { Empty, Success(T), Retry }

$async $fn:"drain_pipeline"(&BoundedQueue[Frame] q, &ConcurrentHashMap[u64, FlowStats] flows) -> Result[u64, CollectionError] {
    $var: u64 handled <- 0u;
    loop {
        $match: q.pop_wait().await {
            Ok(frame) => {
                flows.entry_and_modify(frame.flow_id, $lambda(s): s.bytes <- s.bytes + frame.len as u64);
                handled <- handled + 1u;
            },
            Err(e) => { if (e == CollectionError::ERR_COLL_CLOSED) { break; } $ret Err(e); }
        }
    }
    $ret Ok(handled);
}
```

- **Memory ordering** (see [`std-concurrency-library.md`](std-concurrency-library.md) for `MemoryOrder`): producers publish with `Release`, consumers observe with `Acquire`; `RingBuffer` slot sequence numbers use `Acquire` loads / `Release` stores, cursor CAS uses `AcqRel`. `Consume` is treated as `Acquire` (conventions alias).
- **ABA**: `LockFreeQueue` and `ChaseLevWorkStealingDeque` are ABA-immune under EBR (a node address is not reused while any pinned reader can still see it); `Slab` keys carry a generation for the same reason.
- **Linearizability**: all of the above are linearizable except `iter_snapshot` and `len_approx`/`approx_len`/`len_hint`, which are explicitly approximate.
- **False sharing**: producer cursor, consumer cursor and each `ConcurrentHashMap` shard word sit on separate `@align(64)` lines (`@align(128)` on Apple-silicon-class targets).

## 51.5 Container selection guide

| Need | First choice | Why | Alternative |
| :--- | :--- | :--- | :--- |
| Sequential, push at end | `Vector[T]` | contiguous, `O(1)` amortised | `SmallVec[T, N]` when length is usually `<= N` |
| Fixed upper bound, no heap | `ArrayVec[T, N]` | never allocates | `$arr[T, N]` + length |
| Queue (single owner) | `Deque[T]` | `O(1)` both ends | `$queue[T]` (concurrent) |
| Lookup by hashable key | `HashMap[K, V]` | `O(1)` avg | `FlatMap` if `< 4096` entries and read-mostly |
| Sorted iteration / range | `BTreeMap[K, V]` | `O(log n)` + ordered | `ConcurrentSkipListMap` if shared |
| Priority scheduling | `BinaryHeap[T]` | 4-ary, cache-friendly | `BTreeMap` when you need removal by key |
| Stable handles | `Slab[T]` | generational keys | `$hash_table[u64, T]` |
| Small dense enum-keyed table | `EnumMap[E, V]` | array, no hashing | |
| Cross-routine hand-off | `BoundedQueue[T]` | async backpressure | `RingBuffer[T]` for busy-poll |
| Read-mostly shared list | `CopyOnWriteList[T]` | wait-free reads | `$frozen $list[T]` |


---

# 52. FORMAL STATE MACHINE: HASH MAP RESIZING & MIGRATION ($stmac)

The lifecycle of an associative hash map encountering load factor thresholding is modeled by **`hash_map_rehash_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_map_idle {
    $id: 0;
    $name: "MAP_IDLE_OPERATION";
    $desc: "Table serving read/write probes within safe capacity limits";
}

$struct: $state_map_probing {
    $id: 1;
    $name: "MAP_SIMD_PROBING";
    $desc: "AVX2 SIMD 16-group vector scanning for matching control tag";
}

$struct: $state_map_load_exceeded {
    $id: 2;
    $name: "LOAD_FACTOR_EXCEEDED";
    $desc: "Active elements exceeded 87.5% capacity; triggering geometric resize";
}

$struct: $state_map_allocating_table {
    $id: 3;
    $name: "ALLOCATING_NEW_TABLE";
    $desc: "Allocating 2x capacity control table and slot table memory buffer";
}

$struct: $state_map_migrating_keys {
    $id: 4;
    $name: "MIGRATING_KEYS";
    $desc: "Rehashing existing keys into newly allocated larger bucket arrays";
}

$struct: $state_map_complete {
    $id: 5;
    $name: "REHASH_COMPLETED";
    $desc: "All slots migrated; old memory released; back to operational state";
}

# State machine declaration
$stmac: ($name <- "hash_map_rehash_fsm"; $model <- "collection-lifecycle") {
    $current_state: &$state_map_idle;

    $transition: ($from <- &$state_map_idle, $to <- &$state_map_probing, $guard <- (lookup_or_insert_called == true)) {
        $current_state <- &$state_map_probing;
    }

    $transition: ($from <- &$state_map_probing, $to <- &$state_map_idle, $guard <- (operation_completed == true)) {
        $current_state <- &$state_map_idle;
    }

    $transition: ($from <- &$state_map_probing, $to <- &$state_map_load_exceeded, $guard <- (load_factor_gt_87_5 == true)) {
        $current_state <- &$state_map_load_exceeded;
    }

    $transition: ($from <- &$state_map_load_exceeded, $to <- &$state_map_allocating_table, $guard <- (memory_available == true)) {
        $current_state <- &$state_map_allocating_table;
    }

    $transition: ($from <- &$state_map_allocating_table, $to <- &$state_map_migrating_keys, $guard <- (buffer_ready == true)) {
        $current_state <- &$state_map_migrating_keys;
    }

    $transition: ($from <- &$state_map_migrating_keys, $to <- &$state_map_complete, $guard <- (migration_done == true)) {
        $current_state <- &$state_map_complete;
    }

    $transition: ($from <- &$state_map_complete, $to <- &$state_map_idle, $guard <- (ready == true)) {
        $current_state <- &$state_map_idle;
    }
}
```

---

# 53. CONCURRENT WORK-STEALING & CHANNEL COLLECTIONS (`$std::collections::concurrent`)

> Section 51.4 is the authoritative algorithm, progress and reclamation specification of these types; this section keeps the original class stubs and their `$tc` integration notes.

High-concurrency wait-free and lock-free containers designed for H-T-W-R multi-scale `$routine`, `$micro_routine`, and `$nano_routine` worker pools under `$tc` schedulers:

- **`ChaseLevWorkStealingDeque[T]`**: Cache-padded dynamic circular deque allowing O(1) wait-free owner LIFO push/pop and lock-free FIFO remote thief steals across SMT hyperthreads.
- **`LockFreeChannelRing[T]`**: Bounded MPMC sequence-tagged ring buffer powering `$chan[T]` and `$tc` `$p0`/`$p1`/`$p2` priority lanes for asynchronous routine pools.
- **`CachePaddedWorkerArray[T]`**: Forces 64-byte hardware cache line alignment (`@align(64)`) per worker slot to eliminate cross-core false sharing when scaling `$micro_routine` and `$nano_routine` execution.

```vetra
$class: "ChaseLevWorkStealingDeque"[T] {
    $attr: capacity: uint64;
    $method: "push_bottom"(T item) -> void {}
    $method: "pop_bottom"() -> Option[T] { $ret None; }
    $method: "steal_top"() -> Option[T] { $ret None; }
}

$class: "LockFreeChannelRing"[T] {
    $attr: capacity: uint64;
    $method: "try_enqueue"(T item) -> bool { $ret true; }
    $method: "try_dequeue"() -> Option[T] { $ret None; }
}

$class: "CachePaddedWorkerArray"[T] {
    $attr: worker_slots: uint32;
}

$class: "ConcurrentSkipListMap"[K: Comparable, V] {
    $attr: max_level: uint32;
    $method: "insert"(K key, V value) -> Option[V] { $ret None; }
    $method: "get"(&K key) -> Option[V] { $ret None; }
    $method: "remove"(&K key) -> Option[V] { $ret None; }
    $method: "pop_first"() -> Option[(K, V)] { $ret None; }
}

$class: "CopyOnWriteList"[T] {
    $attr: version: uint64;
    $method: "snapshot"() -> $arc[[T]] { $ret $arc::new([]); }
    $method: "push"(T item) -> void {}
}

$class: "BoundedQueue"[T] {
    $attr: capacity: uint64;
    $method: "try_push"(T item) -> Result[$void, CollectionError] { $ret Ok(()); }
    $method: "try_pop"() -> Option[T] { $ret None; }
    $method: "close"() -> void {}
}

$class: "ConcurrentHashMap"[K: Hashable + Equatable, V] {
    $attr: shard_count: uint32;
    $method: "insert"(K key, V value) -> Option[V] { $ret None; }
    $method: "get"(&K key) -> Option[V] { $ret None; }
    $method: "remove"(&K key) -> Option[V] { $ret None; }
}
```


---

# 54. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        SmallVec,
        Deque,
        HashMap,
        BTreeMap,
        HashSet,
        BTreeSet,
        BinaryHeap,
        ConcurrentHashMap,
        RingBuffer,
        ChaseLevWorkStealingDeque,
        LockFreeChannelRing,
        CachePaddedWorkerArray,
        ConcurrentSkipListMap,
        CopyOnWriteList,
        BoundedQueue,
        Vector,
        LockFreeQueue,
        ArrayVec,
        FlatMap,
        FlatSet,
        Slab,
        EnumMap
    };
    $enum: {
        Entry,
        StealResult,
        Bound,
        StdCollectionError
    };
    $struct: {
        SlabKey,
        SlabEntry,
        SwissTableControlByte,
        $state_map_idle,
        $state_map_probing,
        $state_map_load_exceeded,
        $state_map_allocating_table,
        $state_map_migrating_keys,
        $state_map_complete
    };
    $stmac: {
        hash_map_rehash_fsm
    }
}
```

---

# 55. PRACTICAL INGESTION & USAGE EXAMPLES

## 55.1 Zero-Allocation Stack Operations with `SmallVec`
```vetra
at $env:$path::$default <- "std.collections" get { "SmallVec" }

$fn:"compute_packet_headers"() -> void {
    # 8 elements allocated directly on CPU stack; no heap overhead
    $var: SmallVec[u32, 8] header_tags <- SmallVec[u32, 8].new();
    header_tags.push(0x8100);
    header_tags.push(0x8847);
    header_tags.push(0x0800);

    for (i in 0..header_tags.len()) {
        $std::io::println("Header tag #{i}: 0x{header_tags.get(i).unwrap():X}");
    }
}
```

## 55.2 High-Throughput Thread-Safe Lock-Free RingBuffer
```vetra
at $env:$path::$default <- "std.collections" get { "RingBuffer" }

$fn:"producer_consumer_stream"() -> void {
    $var: RingBuffer[u64] ring <- RingBuffer[u64].new(1024).unwrap();

    # Producer thread pushes data
    ring.try_push(42001);
    ring.try_push(42002);

    # Consumer thread reads data
    $var: Option[u64] item <- ring.try_pop();
    $match: item {
        Some(val) => { $std::io::println("Popped ring value: {val}"); },
        None      => { $std::io::println("Ring empty"); }
    }
}
```

---

# 56. EXTENDED API REFERENCE: MISSING TYPES, COMPLEXITY, ERRORS & PARITY (`$std::collections`)

## 56.1 Complete `Vector[T]`, `LockFreeQueue[T]` & Extended Container Signatures

```vetra
$class: "Vector"[T] {
    $field: $buf[T]: data;
    $field: u64 length;
    $field: u64 capacity;

    $fn:"new"() -> Vector[T];
    $fn:"with_capacity"(u64 cap) -> Vector[T];
    $fn:"push"(T item) -> void;
    $fn:"pop"() -> Option[T];
    $fn:"insert"(u64 index, T item) -> Result[void, CollectionError];
    $fn:"remove"(u64 index) -> Result[T, CollectionError];
    $fn:"swap_remove"(u64 index) -> Result[T, CollectionError];
    $fn:"reserve"(u64 additional) -> void;
    $fn:"shrink_to_fit"() -> void;
    $fn:"as_slice"() -> &[T];
    $fn:"as_mut_slice"() -> &mut [T];
    $fn:"len"() -> u64;
    $fn:"clear"() -> void;
}

$class: "LockFreeQueue"[T] {
    $field: *void head;
    $field: *void tail;
    $field: $atomic[u64]: approx_len;

    $fn:"new"() -> LockFreeQueue[T];
    $fn:"enqueue"(T item) -> void;             # Michael-Scott lock-free CAS push; wait-free on MPSC mode
    $fn:"try_dequeue"() -> Option[T];          # Atomic CAS pop with EBR hazard-pointer reclamation
    $fn:"is_empty"() -> bool;
}
```

- **Additional `HashMap` / `BTreeMap` / `HashSet` / `BinaryHeap` methods**:
  - `HashMap`: `reserve(u64 additional)`, `shrink_to_fit()`, `entry(K key) -> Entry[K, V]` (`or_insert`, `or_insert_with`, `and_modify`), `iter() -> Iterator[(&K, &V)]`.
  - `BTreeMap`: `remove(&K key) -> Option[V]`, `split_off(&K key) -> BTreeMap[K, V]`, `first_key_value()`, `last_key_value()`.
  - `HashSet` / `BTreeSet`: `union(&Self)`, `intersection(&Self)`, `difference(&Self)`, `symmetric_difference(&Self)`, `is_subset(&Self)`.
  - `BinaryHeap`: `from_vec(Vector[T]) -> BinaryHeap[T]` (O(n) Floyd heapify), `into_sorted_vec() -> Vector[T]` (O(n log n)).

## 56.2 Complexity & Memory Overhead Matrix

| Container | Lookup | Insert (avg / worst) | Delete | Space Overhead | `$vmem` Backing |
| :--- | :-: | :-: | :-: | :--- | :--- |
| `Vector[T]` | O(1) | O(1) amort / O(n) | O(n) / O(1) `swap_remove` | `24 B` header | `$tier2_dram` |
| `SmallVec[T, N]` | O(1) | O(1) amort / O(n) | O(n) | `N*sizeof(T) + 24 B` inline | Stack → `$tier2_dram` |
| `Deque[T]` | O(1) | O(1) amort ends | O(1) ends | `32 B` header | `$tier2_dram` |
| `HashMap[K, V]` | O(1) avg | O(1) amort / O(n) | O(1) avg | `1 B` ctrl + slot per bucket (~87.5% max LF) | `$tier2_dram` |
| `BTreeMap[K, V]` | O(log n) | O(log n) | O(log n) | ~1.3× payload (cache-line nodes `B=11`) | `$tier2_dram` |
| `BinaryHeap[T]` | O(1) peek | O(log n) | O(log n) pop | `0 B` per element (4-ary array) | `$tier0_cache` / `$tier2_dram` |
| `RingBuffer[T]` | – | O(1) wait-free (SPSC) / CAS (MPMC) | O(1) | `64 B` cache-padded cursors | `$tier0_cache` |
| `ChaseLevWorkStealingDeque[T]` | – | O(1) wait-free owner | O(1) CAS thief | `128 B` padded `top`/`bottom` | `$tier0_cache` |
| `ConcurrentHashMap[K, V]` | O(1) avg | O(1) sharded | O(1) sharded | `64 * shard_count` B | `$tier2_dram` |
| `ArrayVec[T, N]` | O(1) | O(1) / `ERR_COLL_FULL` | O(n) / O(1) `swap_remove` | `4 B` length + `N*sizeof(T)` inline | owner's tier |
| `FlatMap[K, V]` | O(log n) | O(n) | O(n) | 2 vectors, no per-entry overhead | `$tier2_dram` |
| `Slab[T]` | O(1) | O(1) | O(1) | `8 B` per entry (generation + next-free) | `$tier2_dram` |
| `EnumMap[E, V]` | O(1) | O(1) | O(1) | `(1 + size_of[V])` per variant | owner's tier |
| `ConcurrentSkipListMap[K, V]` | O(log n) exp. | O(log n) exp. | O(log n) exp. | ~1.33 pointers/entry (p=1/4) | `$tier2_dram` |
| `CopyOnWriteList[T]` | O(1) | O(n) copy | O(n) copy | one snapshot per live reader | `$tier2_dram` |
| `BoundedQueue[T]` | – | O(1) / ASYNC wait | O(1) / ASYNC wait | ring + 2 wait lists | `$tier0_cache` / `$tier2_dram` |

## 56.3 Error codes (`StdCollectionError`, extending the conventions `CollectionError`)

Recoverable allocation, capacity, full/closed and ordering failures reuse the `CollectionError` variants of [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md) Section 14 (`ERR_COLL_ALLOC`, `ERR_COLL_CAPACITY_OVERFLOW`, `ERR_COLL_FULL`, `ERR_COLL_CLOSED`, `ERR_COLL_KEY_MISSING`, `ERR_COLL_TIER_PIN`, `ERR_COLL_FROZEN`, `ERR_COLL_NOT_SORTED`; band `E13260..E13279`). The library-specific failures below are the legacy `ERR_COL_101`-`ERR_COL_108` set, re-homed into their own enum so the conventions band stays closed:

```vetra
@error_band("E13280..E13299")
$enum: StdCollectionError : u16 {
    ERR_STDCOL_INDEX_OUT_OF_BOUNDS      = 13280,   # legacy ERR_COL_101
    ERR_STDCOL_CAPACITY_NOT_POW2        = 13281,   # legacy ERR_COL_102
    ERR_STDCOL_HASH_SEED                = 13282,   # legacy ERR_COL_105
    ERR_STDCOL_INVALID_RANGE            = 13283,   # legacy ERR_COL_106
    ERR_STDCOL_CONCURRENT_MODIFICATION  = 13284,   # legacy ERR_COL_107
    ERR_STDCOL_STALE_KEY                = 13285,   # Slab / generational handle with old generation
    ERR_STDCOL_BAD_SHARD_COUNT          = 13286,   # ConcurrentHashMap shard_count == 0 or not a power of two
    ERR_STDCOL_ORDER_VIOLATION          = 13287    # CursorMut::insert_* / FlatMap::from_sorted_unique break key order
}
```

| Legacy code | Now | Trigger | Panics or returns |
| :--- | :--- | :--- | :--- |
| `ERR_COL_101` | `ERR_STDCOL_INDEX_OUT_OF_BOUNDS` | `Vector.insert/remove/swap_remove`, `Deque.index`, `SmallVec.remove` with `index >= len` | `try_*` returns it; plain forms `$panic` |
| `ERR_COL_102` | `ERR_STDCOL_CAPACITY_NOT_POW2` | `RingBuffer::new(cap)` / `ChaseLevWorkStealingDeque::new(cap)` with `cap == 0` or not a power of two | returns `Err` (the ring constructors are fallible: `-> Result[RingBuffer[T], StdCollectionError]`); `Deque::new` rounds up instead |
| `ERR_COL_103` | `ERR_COLL_CAPACITY_OVERFLOW` | `reserve()` / geometric growth beyond `isize::MAX` bytes | `try_reserve` returns; `reserve` `$panic`s |
| `ERR_COL_104` | `ERR_COLL_ALLOC` | `$vmem` slab / page allocation failure | `try_*` returns; infallible forms `$panic` |
| `ERR_COL_105` | `ERR_STDCOL_HASH_SEED` | CSPRNG seed read failed at table creation | constructors `$panic` (`HashMap::try_new` returns) |
| `ERR_COL_106` | `ERR_STDCOL_INVALID_RANGE` | `BTreeMap::try_range(lo, hi)` with `lo > hi` | `Result`; `range` itself `$panic`s |
| `ERR_COL_107` | `ERR_STDCOL_CONCURRENT_MODIFICATION` | structural mutation observed through a dynamic (`$any`/FFI) iterator | `Result` |
| `ERR_COL_108` | `ERR_COLL_FULL` | `RingBuffer::push_checked`, `ArrayVec::try_push` on a full container | `Result`; plain `try_push` on `RingBuffer` returns `false` |

The legacy spellings `ERR_COL_101`-`ERR_COL_108` are still quoted by [`containers-and-constants.md`](../../conventions/containers-and-constants.md) Section 5; they are documentation aliases of the members in the table above (same meaning, no separate numeric code).

Registry follow-up: both `StdCollectionError` (`E13280..E13299`) and the sibling bands `E13300..E13399` used by the other `std/core` libraries in this wave are logged as `R2-C3-01` for the registrar (Section 8.12 rows).

## 56.4 Thread-Safety, Memory Ownership & Platform Notes

- **Ownership**: all containers own their elements and invoke `$drop` on each element in reverse/slot order when cleared or dropped. `get(&K)` returns a borrow-checked `Option[&V]` tied to the lifetime of the container borrow.
- **Thread-safety**: `Vector`, `SmallVec`, `Deque`, `HashMap`, `BTreeMap`, `HashSet`, `BTreeSet`, and `BinaryHeap` are `Send` (if `T`/`K`/`V` are `Send`) and `Sync` for read-only operations. `RingBuffer`, `LockFreeQueue`, and `ConcurrentHashMap` are `Send + Sync` for concurrent mutation. `ChaseLevWorkStealingDeque` requires single-owner `push_bottom`/`pop_bottom` and allows multi-thread `steal_top`.
- **SIMD & Cache-Line Notes**: `HashMap` uses AVX2 (`_mm256_cmpeq_epi8` / 32-slot) or SSE2/NEON (`16`-slot) group probing; on scalar targets it falls back to SWAR 8-byte bit-twiddling (`0x80` high-bit mask). `RingBuffer` aligns `write_cursor` and `read_cursor` to 64-byte (`@align(64)`) boundaries to prevent false sharing.

## 56.5 Parity with Other Standard Libraries

| Feature | C | C++ (STL) | Python | Rust (`std`) | Java (`java.util`) | Vetra (`$std::collections`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Growable array | – | `std::vector` | `list` | `Vec<T>` | `ArrayList<E>` | `Vector[T]` |
| Small-buffer vector | – | `llvm::SmallVector` | – | `smallvec::SmallVec` | – | `SmallVec[T, N]` |
| Double-ended queue | – | `std::deque` | `collections.deque` | `VecDeque<T>` | `ArrayDeque<E>` | `Deque[T]` |
| SwissTable / Hash map | – | `absl::flat_hash_map` | `dict` | `hashbrown::HashMap` | `HashMap[K, V]` | `HashMap[K, V]` |
| Ordered B-Tree map | – | `std::map` (RB-Tree) | – | `BTreeMap[K, V]` | `TreeMap<K, V>` | `BTreeMap[K, V]` |
| Priority queue | – | `std::priority_queue` | `heapq` | `BinaryHeap[T]` | `PriorityQueue<E>` | `BinaryHeap[T]` |
| Concurrent map | – | `tbb::concurrent_hash_map` | – | `dashmap::DashMap` | `ConcurrentHashMap` | `ConcurrentHashMap[K, V]` |
| Sorted concurrent map | – | `tbb` (none) | – | `crossbeam-skiplist` | `ConcurrentSkipListMap` | `ConcurrentSkipListMap[K, V]` |
| Flat sorted map | – | `std::flat_map` (C++23) | `sortedcontainers` | `vec_map`/`BTreeMap` | – | `FlatMap[K, V]` |
| Stable-handle arena | – | `std::hive` (C++26) | – | `slab` / `slotmap` | – | `Slab[T]` |
| Fixed-capacity vector | – | `std::inplace_vector` (C++26) | – | `arrayvec` | – | `ArrayVec[T, N]` |
| Blocking bounded queue | – | `tbb::concurrent_bounded_queue` | `queue.Queue` | `crossbeam::bounded` | `ArrayBlockingQueue` | `BoundedQueue[T]` (ASYNC, no thread parking) |
| Copy-on-write list | – | – | – | `arc-swap` + `Vec` | `CopyOnWriteArrayList` | `CopyOnWriteList[T]` |
| Enum-indexed map / set | – | `std::array` indexed by enum | `enum.Flag` | `enum_map` | `EnumMap` / `EnumSet` | `EnumMap[E, V]` |

## 56.6 Test & Benchmark Guidance

- **Differential & property tests**: compare `HashMap` and `BTreeMap` against a reference associative array across 10⁵ random `insert`/`remove`/`get` sequences including high-collision keys (`hash % 16 == 0`) to exercise tombstone (`0xFE`) recycling.
- **Concurrency stress**: run `RingBuffer` and `LockFreeQueue` under 8 producers + 8 consumers verifying strict FIFO per-producer ordering and zero lost or duplicated items.
- **Benchmarking**: measure L1-resident `SmallVec[u64, 8]` vs heap `Vector[u64]` allocation latency and SwissTable probe throughput at 85% load factor.

```vetra
at $env:$path::$default <- "std.collections" get { "HashMap", "BTreeMap", "BinaryHeap" }

$fn:"ordered_top_k"() -> void {
    $var: HashMap[string, u64] scores <- HashMap[string, u64].with_capacity(16u);
    scores.insert("alpha", 42u);
    scores.insert("beta", 99u);
    scores.insert("gamma", 17u);

    $var: BTreeMap[u64, string] by_score <- BTreeMap[u64, string].new();
    $var: BinaryHeap[u64] max_heap <- BinaryHeap[u64].new_max();
    max_heap.push(42u);
    max_heap.push(99u);
    max_heap.push(17u);
    $assert(max_heap.pop() == Some(99u));
}
```

## 56.7 Migration table: C / C++ / Java / Python / Rust to Vetra `$std::collections`

| Upstream | Symbol | Vetra | Status |
| :--- | :--- | :--- | :--- |
| C++ | `std::vector` (all members) | `Vector[T]` / `$list[T]` | covered 10.1 |
| C++ | `std::deque` (`push_*`, `emplace_*`, `insert`, `erase`, `shrink_to_fit`) | `Deque[T]` 2.3 | covered |
| C++ | `std::map` / `std::set` (RB-tree), `lower_bound/upper_bound/equal_range` | `BTreeMap`/`BTreeSet` 4.1-4.2 (`range(Bound, Bound)` replaces the iterator pair) | covered |
| C++ | `std::multimap` / `multiset` | `BTreeMap[K, Vector[V]]` | N-A as a type (documented replacement) |
| C++ | `std::unordered_map` bucket interface (`bucket_count`, `load_factor`, `max_load_factor`, `rehash`) | `capacity()`, `reserve`; load factor fixed 0.875 (not user tunable: tuning it would break SIMD group invariants) | N-A with reason |
| C++ | `std::flat_map`, `std::flat_set` (C++23) | `FlatMap`, `FlatSet` 2.3.1 | added |
| C++ | `std::inplace_vector` (C++26), `boost::static_vector` | `ArrayVec[T, N]` | added |
| C++ | `std::hive` (C++26), `plf::colony` | `Slab[T]` (stable handles; no pointer stability guarantee across `Slab` growth because handles, not pointers, are stable) | added (different guarantee) |
| C++ | `std::priority_queue`, `make_heap/push_heap/pop_heap/sort_heap` | `BinaryHeap[T]` 5.3; free functions in [`std-algorithms-library.md`](std-algorithms-library.md) | covered |
| C++ | `std::list` / `forward_list` | `$linked_list[T]` (conventions 2.1) | covered elsewhere |
| C++ | `std::bitset`, `vector<bool>` | `$set[uintN]` dense form / `BitVec` in `$std::bits` | covered elsewhere |
| C++ | `tbb::concurrent_hash_map`, `tbb::concurrent_queue`, `tbb::concurrent_bounded_queue` | `ConcurrentHashMap`, `LockFreeQueue`, `BoundedQueue` 5.4 | covered |
| Java | `ArrayList`, `LinkedList`, `ArrayDeque`, `Stack`, `Vector` | `Vector`, `$linked_list`, `Deque`; `Stack`/`Vector` N-A (legacy synchronized) | covered / N-A |
| Java | `HashMap`, `LinkedHashMap`, `TreeMap`, `IdentityHashMap`, `WeakHashMap`, `Hashtable` | `HashMap`, `$dict` (insertion order), `BTreeMap`; `IdentityHashMap` = `HashMap[usize, V]` over `addr()`; `WeakHashMap` N-A (no GC, use `$weak`) | covered / N-A |
| Java | `EnumMap`, `EnumSet` | `EnumMap[E, V]`; `EnumSet[E]` = `$set[uintN]` bitmask | added |
| Java | `PriorityQueue` | `BinaryHeap` | covered |
| Java | `ConcurrentHashMap`, `ConcurrentSkipListMap`, `ConcurrentLinkedQueue`, `CopyOnWriteArrayList` | 5.4 | covered |
| Java | `ArrayBlockingQueue`, `LinkedBlockingQueue`, `SynchronousQueue`, `DelayQueue`, `LinkedTransferQueue` | `BoundedQueue[T]` (rendezvous at capacity 0); `DelayQueue` = `BinaryHeap` keyed by deadline + `$timer` | covered |
| Java | `Collections.unmodifiableList`, `List.of`, `Map.of` | `$frozen` qualifier (conventions 11.3) | covered elsewhere |
| Python | `list`, `dict`, `set`, `frozenset`, `collections.deque` | `Vector`/`$list`, `$dict`, `$set`, `$frozen_set`, `Deque` | covered |
| Python | `heapq` (`heappush`, `heappop`, `heapify`, `nlargest`, `nsmallest`, `merge`) | `BinaryHeap`, `into_iter_sorted().take(k)`, `k_way_merge` example | covered |
| Python | `bisect`, `sortedcontainers.SortedDict/SortedList` | `Vector::binary_search`, `BTreeMap`, `FlatMap` | covered |
| Python | `queue.Queue/LifoQueue/PriorityQueue/SimpleQueue` | `BoundedQueue`, `Vector` as stack, `BinaryHeap` | covered |
| Rust | `Vec`, `VecDeque`, `HashMap`, `HashSet`, `BTreeMap`, `BTreeSet`, `BinaryHeap`, `LinkedList` | as table above | covered |
| Rust | `smallvec`, `arrayvec`, `slab`, `slotmap`, `indexmap`, `hashbrown`, `dashmap`, `crossbeam::{ArrayQueue, SegQueue, deque, skiplist}` | `SmallVec`, `ArrayVec`, `Slab`, `$dict`, `HashMap`, `ConcurrentHashMap`, `RingBuffer`/`LockFreeQueue`/`ChaseLevWorkStealingDeque`/`ConcurrentSkipListMap` | covered / added |
| Rust | `im`/`rpds` persistent collections | graph/persistent trees: [`std-data-structures-library.md`](std-data-structures-library.md) | cross-link |

## 56.8 Tests and benchmarks (`$test:` / `$bench:`)

```vetra
$test: "hashmap_matches_btreemap_reference_100k_ops" {
    $var: HashMap[u64, u64] h <- HashMap[u64, u64]::new();
    $var: BTreeMap[u64, u64] b <- BTreeMap[u64, u64]::new();
    $var: u64 seed <- 0x9E3779B97F4A7C15u;
    for (i in 0..100000u) {
        seed <- seed * 6364136223846793005u + 1442695040888963407u;
        $var: u64 k <- (seed >> 33) % 4096u;           # heavy collisions, exercises tombstone recycling
        $match: (seed >> 62) {
            0 => { $assert(h.insert(k, i) == b.insert(k, i)); },
            1 => { $assert(h.remove(&k) == b.remove(&k)); },
            _ => { $assert(h.get(&k) == b.get(&k)); }
        }
    }
    $assert(h.len() == b.len());
}

$test: "deque_wraparound_keeps_order" {
    $var: Deque[u32] d <- Deque[u32]::new(4u);
    for (i in 0..3u32) { d.push_back(i); }
    $assert(d.pop_front() == Some(0u32));
    d.push_back(3u32); d.push_back(4u32);                 # head wraps, then growth re-linearises
    $assert(d.make_contiguous() == [1u32, 2u32, 3u32, 4u32]);
}

$test: "ring_rejects_non_power_of_two" {
    $assert(RingBuffer[u64]::new(1000u).is_err());
    $assert(RingBuffer[u64]::new(1024u).is_ok());
}

$test: "slab_stale_key_is_none" {
    $var: Slab[str] s <- Slab[str]::new();
    $var: SlabKey k <- s.insert("a");
    s.remove(k);
    $var: SlabKey k2 <- s.insert("b");                    # reuses the slot, new generation
    $assert(s.get(k).is_none() && s.get(k2) == Some(&"b"));
}

$bench: "swiss_probe_hit_85pct_load"(iterations: 100, warmup: 5) {
    $var: HashMap[u64, u64] m <- HashMap[u64, u64]::with_capacity(1u << 20);
    for (i in 0..(((1u << 20) * 85u) / 100u)) { m.insert(i * 2654435761u, i); }
    $var: u64 acc <- 0u;
    for (i in 0..1000000u) { acc <- acc + *m.get(&((i % 900000u) * 2654435761u)).unwrap(); }
    black_box(acc);
}

$bench: "mpmc_ring_8p8c_throughput"(iterations: 20, warmup: 2) {
    $var: RingBuffer[u64] r <- RingBuffer[u64]::new(1u << 16).unwrap();
    black_box(run_8_producers_8_consumers(&r, 10_000_000u));
}
```

Additional guidance: run concurrency stress under `vetra test --sanitize=thread`; verify EBR safety with `--sanitize=address` (freed node must not be touched after the epoch advances); the HashDoS test feeds colliding keys for `FoldHasher` and asserts `DefaultHasher` keeps `get` at `<= 3x` the random-key probe count.


---

# ADDENDUM: `array` MODULE PARITY (add-only)

Python `array` public names: variables `typecodes`, `ArrayType`; class `array`. Vetra: `TypedArray[T]` over a typecode enum, contiguous, `T` a fixed-width primitive. Errors use `StdCollectionError` names with PENDING numbers (`ERR_ARRAY_BAD_TYPECODE`, `ERR_ARRAY_BAD_LENGTH`, `ERR_ARRAY_FROM_LIST_TYPE`, `ERR_ARRAY_EMPTY_POP`, `ERR_ARRAY_VALUE_NOT_FOUND`, `ERR_ARRAY_UNICODE_UNSUPPORTED_TYPECODE`); the three typecode-dependent names below are the ones missing before this addendum.

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `typecodes` | `$const ARRAY_TYPECODES: str` | `"bBuwhHiIlLqQfd"`; float codes `f d` need the float gate |
| `ArrayType` | alias of `TypedArray` | |
| `array(typecode, initializer)` | `TypedArray[T]::new(ArrayTypecode tc) -> Result[TypedArray[T], StdCollectionError]` | `tc` enum: `SignedChar UnsignedChar WideChar Short UnsignedShort Int UnsignedInt Long UnsignedLong LongLong UnsignedLongLong Float Double` (`b B u h H i I l L q Q f d`, `w` = `Utf32Char`) |
| `.typecode` | `$method: "typecode"() -> ArrayTypecode` | missing before |
| `.itemsize` | `$method: "itemsize"() -> uint32` | |
| `.fromlist(list)` | `$method: "from_list"(&[T] items) -> Result[void, StdCollectionError]` | all-or-nothing: no partial append on type error; missing before |
| `.buffer_info()` | `$method: "buffer_info"() -> (uint64, uint64)` | (address, length in items); missing before |
| `.append .extend .insert .pop .remove .reverse .count .index` | `append extend insert pop remove reverse count index` | `pop` returns `Result` |
| `.byteswap` | `byteswap() -> void` | item sizes 1,2,4,8 |
| `.frombytes .tobytes` | `from_bytes(&[uint8]) -> Result[void, ...]`, `to_bytes() -> $list[uint8]` | length must be a multiple of `itemsize` |
| `.fromfile .tofile` | `from_file(&Read f, uint64 n)`, `to_file(&Write f)` | std-io |
| `.fromunicode .tounicode` | `from_str(str s)`, `to_str() -> str` | only `WideChar`/`Utf32Char` arrays |
| `.tolist` | `to_list() -> $list[T]` | |
| slicing, `+`, `*`, `==`, ordering | operators via traits | |

Tests: typecode table round trip, `from_list` atomicity on a bad item, `buffer_info` length, `byteswap` twice is identity, `from_bytes` length guard.

> **RESOLVED (owner decision 2026-11-19): `$stack` and growth rules.** `$stack[T]` (see [`stack-container-and-operations.md`](../../conventions/stack-container-and-operations.md)) lives in `std/dsa`, not here; this library's `Vector[T]` growth must follow the container rules in `.dmp/.fmt/vetra-containers.md` §9 (lazy empty, geometric growth). No signature changes found.

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.

# 57. ORDERED CONTAINERS AND ABSTRACT INTERFACES ($std::collections, $std::collections::abstract_interfaces)

- **NOTE**: This specification extends `std-data-structures-library.md` (this document, sections 47 to 56) (`$pkg: "std-collections"`, registered in `$default` scope) with Vetra's high-level associative/sequence containers (`Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `BoundedDeque`, `UserDict`, `UserList`, `UserString`) and all 26 **`$std::collections::abstract_interfaces`** abstract base traits/protocols, backed by `$vmem` arenas and the SwissTable / ring-buffer primitives of `std-data-structures-library.md` (this document, sections 47 to 56).
- **NOTE**: For low-level systems containers (`Vector`, `SmallVec`, `Deque`, `HashMap`, `BTreeMap`, `BinaryHeap`, `ConcurrentHashMap`, `LockFreeQueue`), see `std-data-structures-library.md` (this document, sections 47 to 56). The language-level container conventions (`$list`, `$dict`, `$set`, `$deque`, tuples) are in [`collections-and-data-structures.md`](../../conventions/collections-and-data-structures.md); iterator vocabulary (`Iterator`, `DoubleEndedIterator`, `FromIterator`, `Extend`, `IntoIterator`) is owned by [`std-algorithms-library.md`](std-algorithms-library.md) and is reused here, not redefined.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx__`) is **strictly forbidden** (`E0801`-`E0808`). Collection protocol hooks map to Vetra `$trait` methods (`iter()`, `next()`, `len()`, `contains()`, `get_item()`, `set_item()`, `del_item()`, `missing()`, `reversed()`, `hash()`, `call()`). Inside classes the anti-dunder forms `$_x` / `x_$` are used for private members.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: the 18 legacy ordinal ids `ERR_COL_001`..`ERR_COL_018` are retired as *codes*. Recoverable failures that already exist in the shared collection vocabulary are reported with [`CollectionError`](../../conventions/collections-and-data-structures.md) (`E13260..E13279`) or [`StdCollectionError`](std-data-structures-library.md) (`E13280..E13299`); the remaining abstract interface-protocol failures are the typed `$enum` [`CollectionInterfaceError`](#134-error-enum-collectioninterfaceerror-e13371e13376) (`E13371..E13376`). The legacy ordinals survive only as the mapping table of section 59.4. Signature tables carry no receiver parameter (the instance is reached through `$cslf` in bodies); read-only versus mutating operations are stated in each contract.

## 57.0 Sub-table of contents

12. Architecture & `$vmem` backing, execution classes
13. `$std::collections` high-level containers (`Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `BoundedDeque`, `UserDict`/`UserList`/`UserString`)
14. `$std::collections::abstract_interfaces` abstract base traits (26) + registration, mixin methods, virtual subclassing
15. Coroutine / generator state machines (`$stmac`)
16. Export surface
17. Full signature reference for every container (6.1-6.8)
18. Worked examples
19. Mapping of the abstract interface set to C++ concepts, Java interfaces and Rust traits
20. Mutation during iteration, ordering and equality rules
21. Memory, tiers and thread-safety
22. Platform / numerics notes
23. Migration tables (C / C++ / Java / Python / Rust -> Vetra)
24. Extended API reference: complexity, errors (`CollectionInterfaceError`), tests & benchmarks

---

# 58. ARCHITECTURE & `$vmem` BACKING (`$pkg: "std-collections"`)

| Sub-Namespace | Domain | Core Constructs | `$vmem` Backing |
| :--- | :--- | :--- | :--- |
| **`$std::collections`** | High-Level Containers | `Counter[K]`, `OrderedDict[K, V]`, `defaultdict[K, V]`, `ChainMap[K, V]`, `namedtuple`, `BoundedDeque[T]`, `UserDict[K, V]`, `UserList[T]`, `UserString` | `$vmem.$tier2_dram` (SwissTable + intrusive linked ring) |
| **`$std::collections::abstract_interfaces`** | Abstract Collection Traits | All 26 abstract interface traits (`Container`, `Hashable`, `Iterable`, `Iterator`, `Reversible`, `Generator`, `Sized`, `Callable`, `Collection`, `Sequence`, `MutableSequence`, `ByteString`, `Buffer`, `Set`, `MutableSet`, `Mapping`, `MutableMapping`, `MappingView`, `KeysView`, `ItemsView`, `ValuesView`, `Awaitable`, `Coroutine`, `AsyncIterable`, `AsyncIterator`, `AsyncGenerator`) + `register()` | Zero-overhead `$trait` static dispatch + optional `$dyn` vtable (a `.rodata` table; no heap) |

## 58.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** (synchronous, never parks) | every container method of section 48 and 52 on data resident in `$tier0_cache`..`$tier2_dram` | pure CPU work on the calling `$routine`; no lock, no `SYNC-GATE`; operations that may touch many elements (`Counter.elements`, `rotate`, `most_common`) insert `$yield` points every `2^14` element-steps so a `$tc` quantum is never starved |
| **ASYNC** | `AsyncIterable`/`AsyncIterator`/`AsyncGenerator`/`Awaitable`/`Coroutine` protocol methods; `*_async` variants of the tier-migrating operations (`place_async`) | return `$handle[T]` / `Awaitable[T]` immediately; completion via `$intr_cycle` |
| **SYNC-GATE** | none | the library owns no ISR ack, page-table commit, ECC trap or durability fence; slab growth reaches the TLB commit through the allocator, which is the allocator's gate, not this library's |

Nothing in this library blocks the OS thread: the only suspension points are explicit (`await`, `$yield`). A container located in a slow tier (`$tier3_cxl`, `$tier4_zram`, `$tier5_storage`) is accessed only through the `*_async` placement API of `std-data-structures-library.md`; the high-level containers here are always `$tier2_dram` resident (BoundedDeque with `maxlen <= 4096` elements of at most 16 bytes may be placed in `$tier0_cache` by the allocator hint `place_hint($tier0_cache)`).

---

# 59. `$std::collections` — HIGH-LEVEL CONTAINERS

## 59.1 `Counter[K]` (Multiset / Bag)
Hashable-key tally mapping returning `0` on missing keys without inserting them (Python `collections.Counter`, Guava `Multiset`, C++ `std::unordered_map<K, size_t>` + helpers):
- **Constructors**: `Counter()`, `Counter(iterable)`, `Counter(mapping)`, `Counter(**kwargs)`.
- **Methods**:
  - `elements() -> Iterator[K]`: Yields each element repeated as many times as its count (ignores counts `<= 0`); order is first-insertion order of the keys.
  - `most_common(n: Optional[int64] = $none) -> List[Tuple[K, int64]]`: Returns top-`n` `(elem, count)` pairs in descending order (or all if `n == $none`) using an O(N log n) heap select; ties keep first-insertion order (stable).
  - `subtract(iterable_or_mapping) -> void`: Subtracts counts in-place (negative and zero counts allowed).
  - `update(iterable_or_mapping) -> void`: Adds counts in-place.
  - `total() -> int64`: Sum of all counts (may be negative if negative counts were stored).
  - `clear()`, `copy()`, `fromkeys(...)` (fails with `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT`; legacy `ERR_COL_009`).
- **Multiset Operators**: `c1 + c2`, `c1 - c2`, `c1 & c2` (min), `c1 | c2` (max), unary `+c`, unary `-c`, `==`, `!=`, `<=` / `<` / `>=` / `>` (multiset inclusion, counts compared per key; Python 3.10 semantics) plus the in-place forms `+=`, `-=`, `&=`, `|=`.

## 59.2 `OrderedDict[K, V]`
Insertion-ordered SwissTable with an intrusive doubly-linked node ring in `$vmem.$tier2_dram` for O(1) reordering:
- `move_to_end(key: K, last: bool = true) -> void`: Moves existing `key` to the right (`last=true`) or left (`last=false`) in O(1); fails with `ERR_COLL_KEY_MISSING` if missing (legacy `ERR_COL_003`).
- `popitem(last: bool = true) -> Tuple[K, V]`: Removes and returns `(key, value)` in LIFO (`last=true`) or FIFO (`last=false`) order; fails with `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER` if empty.
- `reversed() -> Iterator[K]`: Reverse key iteration in O(1) per step.
- **Order-Sensitive Equality**: `od1 == od2` is `true` iff keys, values, **and insertion order** match. `|` / `|=` merge (Python 3.9): right operand wins on conflict, ordering follows the left operand then new keys.

## 59.3 `defaultdict[K, V]`
- **Fields**: `default_factory: Optional[Callable[[], V]]`.
- **Behavior**: On `d[key]` lookup miss, invokes `missing(key)`: if `default_factory != $none`, calls `default_factory()`, inserts `d[key] = val`, and returns `val`; if `default_factory == $none`, fails with `ERR_COLL_KEY_MISSING`. `get(key)` and `contains(key)` never invoke the factory.
- **Methods**: `copy() -> defaultdict[K, V]` (shares the factory, shallow-copies the entries).

## 59.4 `ChainMap[K, V]`
Multi-scope layered mapping view without copying underlying dictionaries:
- **Fields**: `maps: List[MutableMapping[K, V]]`.
- **Properties & Methods**: `new_child(m: Optional[MutableMapping[K, V]] = $none, **kwargs) -> ChainMap[K, V]`, `parents -> ChainMap[K, V]`. Reads search `maps[0] -> maps[1] -> ...` in priority order; writes/deletes affect **only `maps[0]`**. `len()` is the size of the union of key sets; iteration order is the reverse of `maps` order of first appearance (Python semantics).

## 59.5 `namedtuple` Factory
```vetra eol
$fn: namedtuple(
    typename: string,
    field_names: Union[string, Sequence[string]],
    rename: bool = false,
    defaults: Optional[Iterable[Any]] = $none,
    module: Optional[string] = $none
) -> Type[Tuple]
```
Generates an immutable `$cls` backed by a packed tuple record with positional/keyword constructors, `make(iterable)`, `asdict()`, `replace(**kwargs)`, `fields`, and `field_defaults` (fails with `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` on invalid/duplicate names when `rename=false`; legacy `ERR_COL_010`). Because Vetra resolves types at compile time, the factory is `$comptime`: `field_names` MUST be a compile-time constant and the generated type is an ordinary nominal `$struct`-layout record (field order = declaration order, no padding beyond natural alignment). For static code prefer `$struct` with `$derive(Eq, Ord, Hash, Copy)`; `namedtuple` exists for Python-parity data-driven schemas and for `UserDict`-style dynamic field lists.

## 59.6 `BoundedDeque[T]` (Bounded Double-Ended Ring Buffer)
Backed by `$std::collections::deque::Deque[T]` in `$vmem.$tier2_dram` with optional `maxlen: Optional[int64]`:
- **O(1) Ends**: `append(x)`, `appendleft(x)`, `pop()`, `popleft()`. When `len == maxlen`, appending at one end atomically evicts the opposite end.
- **Bulk & Index Ops**: `extend(iterable)`, `extendleft(iterable)` (reverses input order, Python semantics), `rotate(n: int64 = 1)`, `clear()`, `copy()`, `count(x)`, `index(x, start=0, stop=$none)`, `insert(i, x)` (fails with `ERR_COLL_FULL` if `len == maxlen`), `remove(value)`, `reverse()`, `maxlen` read-only property.

## 59.7 `UserDict[K, V]`, `UserList[T]`, `UserString`
Subclass-friendly wrapper classes exposing `.data` (`Dict[K, V]`, `List[T]`, `string`) so user subclasses can override `get_item`, `set_item`, `append`, etc. cleanly. They implement `MutableMapping[K, V]`, `MutableSequence[T]` and `Sequence[char32]` respectively purely through the abstract interface mixin methods, so overriding the five required abstract methods changes the behaviour of every derived method (`update`, `setdefault`, `extend`, `pop`, ...). `UserString` additionally forwards the full `str` method set (`upper`, `split`, `format`, ...) to `.data` and re-wraps results in the subclass type.

---

# 60. `$std::collections::abstract_interfaces` — ALL 26 ABSTRACT BASE TRAITS

Every abstract interface is defined as a Vetra `$trait` with structural satisfaction, virtual `register(subclass)` support, and default mixin methods:

| Abstract Interface Trait | Required Abstract Methods | Provided Mixin Methods | Inherits From |
| :--- | :--- | :--- | :--- |
| **`Container[T]`** | `contains(x: Any) -> bool` | — | — |
| **`Hashable`** | `hash() -> int64` | — | — |
| **`Iterable[T]`** | `iter() -> Iterator[T]` | — | — |
| **`Iterator[T]`** | `next() -> T`, `iter() -> Iterator[T]` | `iter() -> $cslf` | `Iterable[T]` |
| **`Reversible[T]`** | `reversed() -> Iterator[T]` | — | `Iterable[T]` |
| **`Generator[Y, S, R]`** | `send(val: S) -> Y`, `throw(exc) -> Y` | `iter()`, `next()`, `close()` | `Iterator[Y]` |
| **`Sized`** | `len() -> int64` | — | — |
| **`Callable[P, R]`** | `call(*args) -> R` | — | — |
| **`Collection[T]`** | `contains`, `iter`, `len` | — | `Sized`, `Iterable[T]`, `Container[T]` |
| **`Sequence[T]`** | `get_item(index)`, `len()` | `contains`, `iter`, `reversed`, `index(val, start, stop)`, `count(val)` | `Reversible[T]`, `Collection[T]` |
| **`MutableSequence[T]`** | `get_item`, `set_item`, `del_item`, `len`, `insert(i, val)` | `append`, `clear`, `reverse`, `extend`, `pop`, `remove`, `iadd` | `Sequence[T]` |
| **`ByteString`** | `get_item`, `len` | `Sequence[uint8]` mixins | `Sequence[uint8]` |
| **`Buffer`** | `buffer(flags: int32) -> memoryview`, `release_buffer(view)` | — | — |
| **`Set[T]`** | `contains`, `iter`, `len` | `le`, `lt`, `eq`, `ne`, `gt`, `ge`, `and`, `or`, `sub`, `xor`, `isdisjoint` | `Collection[T]` |
| **`MutableSet[T]`** | `contains`, `iter`, `len`, `add(v)`, `discard(v)` | `clear`, `pop`, `remove`, `ior`, `iand`, `ixor`, `isub` | `Set[T]` |
| **`Mapping[K, V]`** | `get_item(k)`, `iter`, `len` | `contains`, `keys()`, `items()`, `values()`, `get(k, default)`, `eq`, `ne` | `Collection[K]` |
| **`MutableMapping[K, V]`** | `get_item`, `set_item`, `del_item`, `iter`, `len` | `pop`, `popitem`, `clear`, `update`, `setdefault` | `Mapping[K, V]` |
| **`MappingView`** | — | `len()` | `Sized` |
| **`KeysView[K]`** | — | `contains`, `iter` | `MappingView`, `Set[K]` |
| **`ItemsView[K, V]`** | — | `contains`, `iter` | `MappingView`, `Set[Tuple[K, V]]` |
| **`ValuesView[V]`** | — | `contains`, `iter` | `MappingView`, `Collection[V]` |
| **`Awaitable[T]`** | `await() -> Generator[Any, $none, T]` | — | — |
| **`Coroutine[Y, S, R]`** | `send(val: S) -> Y`, `throw(exc) -> Y` | `await()`, `close()` | `Awaitable[R]` |
| **`AsyncIterable[T]`** | `aiter() -> AsyncIterator[T]` | — | — |
| **`AsyncIterator[T]`** | `anext() -> Awaitable[T]`, `aiter()` | `aiter() -> $cslf` | `AsyncIterable[T]` |
| **`AsyncGenerator[Y, S]`** | `asend(val: S) -> Awaitable[Y]`, `athrow(exc) -> Awaitable[Y]` | `aiter()`, `anext()`, `aclose()` | `AsyncIterator[Y]` |

## 60.1 Trait declarations (normative signatures)

```vetra
$trait: Container[T]      { $fn:"contains"(&T x) -> bool; }
$trait: Hashable          { $fn:"hash"() -> int64; }
$trait: Sized             { $fn:"len"() -> int64; }
$trait: Iterable[T]       { $fn:"iter"() -> Iterator[T]; }
$trait: Reversible[T]: Iterable[T] { $fn:"reversed"() -> Iterator[T]; }
$trait: Callable[P, R]    { $fn:"call"(P args) -> R; }

$trait: Collection[T]: Sized + Iterable[T] + Container[T] {}

$trait: Sequence[T]: Reversible[T] + Collection[T] {
    $fn:"get_item"(int64 index) -> Result[T, CollectionInterfaceError];     # negative index counts from the end
    $fn:"get_slice"(int64 start, int64 stop, int64 step = 1) -> Result[$list[T], CollectionInterfaceError];
    # mixins (defaulted, may be overridden for speed)
    $fn:"contains"(&T x) -> bool;                                    # O(n) linear scan through iter()
    $fn:"index"(&T val, int64 start = 0, Option[int64] stop = $none) -> Result[int64, CollectionInterfaceError];
    $fn:"count"(&T val) -> int64;
    $fn:"reversed"() -> Iterator[T];                                    # indexes len-1 .. 0 through get_item
}

$trait: MutableSequence[T]: Sequence[T] {
    $fn:"set_item"(int64 index, T val) -> Result[void, CollectionInterfaceError];
    $fn:"del_item"(int64 index) -> Result[void, CollectionInterfaceError];
    $fn:"insert"(int64 index, T val) -> Result[void, CollectionError];
    $fn:"append"(T val) -> Result[void, CollectionError];         # insert(len, val)
    $fn:"clear"() -> void;                                          # repeated pop() until empty
    $fn:"reverse"() -> void;                                        # swaps through get_item/set_item
    $fn:"extend"[I: Iterable[T]](I values) -> Result[void, CollectionError];
    $fn:"pop"(int64 index = -1) -> Result[T, CollectionInterfaceError]; # ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER if empty
    $fn:"remove"(&T val) -> Result[void, CollectionInterfaceError];     # ERR_COLLECTION_INTERFACE_VALUE_NOT_FOUND
    $fn:"iadd"[I: Iterable[T]](I values) -> Result[void, CollectionError];
}

$trait: Set[T]: Collection[T] {
    $fn:"le"(&Set[T] other) -> bool;       $fn:"lt"(&Set[T] other) -> bool;
    $fn:"ge"(&Set[T] other) -> bool;       $fn:"gt"(&Set[T] other) -> bool;
    $fn:"eq"(&Set[T] other) -> bool;       $fn:"ne"(&Set[T] other) -> bool;
    $fn:"and"(&Set[T] other) -> $set[T];   $fn:"or"(&Set[T] other) -> $set[T];
    $fn:"sub"(&Set[T] other) -> $set[T];   $fn:"xor"(&Set[T] other) -> $set[T];
    $fn:"isdisjoint"(&Set[T] other) -> bool;
}

$trait: MutableSet[T]: Set[T] {
    $fn:"add"(T v) -> Result[void, CollectionError];
    $fn:"discard"(&T v) -> void;                                   # never fails
    $fn:"remove"(&T v) -> Result[void, CollectionInterfaceError];        # ERR_COLLECTION_INTERFACE_VALUE_NOT_FOUND
    $fn:"pop"() -> Result[T, CollectionInterfaceError];                    # ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER
    $fn:"clear"() -> void;
    $fn:"ior"(&Set[T] other) -> void;  $fn:"iand"(&Set[T] other) -> void;
    $fn:"ixor"(&Set[T] other) -> void; $fn:"isub"(&Set[T] other) -> void;
}

$trait: Mapping[K, V]: Collection[K] {
    $fn:"get_item"(&K key) -> Result[&V, CollectionError];             # ERR_COLL_KEY_MISSING
    $fn:"get"(&K key, V default) -> V;                                 # never fails
    $fn:"keys"() -> KeysView[K];
    $fn:"items"() -> ItemsView[K, V];
    $fn:"values"() -> ValuesView[V];
}

$trait: MutableMapping[K, V]: Mapping[K, V] {
    $fn:"set_item"(K key, V val) -> Result[void, CollectionError];
    $fn:"del_item"(&K key) -> Result[void, CollectionError];       # ERR_COLL_KEY_MISSING
    $fn:"pop"(&K key) -> Result[V, CollectionError];
    $fn:"popitem"() -> Result[Tuple[K, V], CollectionInterfaceError];      # ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER
    $fn:"clear"() -> void;
    $fn:"update"[I: Iterable[Tuple[K, V]]](I other) -> Result[void, CollectionError];
    $fn:"setdefault"(K key, V default) -> Result[&V, CollectionError];
}

$trait: Buffer {
    $fn:"buffer"(int32 flags) -> Result[memoryview, CollectionInterfaceError];
    $fn:"release_buffer"(memoryview view) -> Result[void, CollectionInterfaceError];
}

$trait: Generator[Y, S, R]: Iterator[Y] {
    $fn:"send"(S val) -> Result[Option[Y], CollectionInterfaceError];
    $fn:"throw"(AnyError exc) -> Result[Option[Y], CollectionInterfaceError];
    $fn:"close"() -> void;
}
```

`Iterator.next()` is declared in the abstract table as `next() -> T` for Python parity; the Vetra iterators doc (`std-algorithms-library.md`) defines the concrete `Iterator[T]` as returning `Option[T]` (exhaustion = `$none`), and a generator `$fn` returning `$iter[T]` lowers to exactly this protocol. Therefore **exhaustion is not an error code**: the legacy `ERR_COL_001` (`StopIteration`) and `ERR_COL_002` (`StopAsyncIteration`) are retired and map to the value `$none` / `Poll::Done`; they never carry a number. Code that ported a Python `except StopIteration` writes `$match it.next() { Some(x) -> ..., $none -> ... }`.

## 60.2 Mixin contracts (what an implementer gets for free)

| Mixin | Defined in terms of | Complexity | Override when |
| :--- | :--- | :-: | :--- |
| `Sequence.contains` | `iter()` linear scan with `==` | O(n) | the container has an index or hash |
| `Sequence.index` / `count` | `iter()` with early exit (`index`) | O(n) | sorted or hashed storage |
| `Sequence.reversed` | `get_item(len()-1 .. 0)` | O(1) per step | contiguous or doubly-linked storage |
| `MutableSequence.append` | `insert(len(), v)` | amortised by `insert` | always (O(1) tail push) |
| `MutableSequence.extend` | repeated `append` | O(m) | bulk reserve |
| `MutableSequence.reverse` | pairwise `get_item`/`set_item` swap | O(n/2) | contiguous storage (`memswap`) |
| `MutableSequence.pop` | `get_item` then `del_item` | O(n) shift | tail pop of `$list` |
| `MutableSet.pop` | first element of `iter()` then `discard` | O(1) typical | n/a |
| `Mapping.get` | `get_item` catching `ERR_COLL_KEY_MISSING` | O(lookup) | n/a |
| `Mapping.keys/items/values` | zero-copy views holding a shared borrow of the mapping (borrow-checked) | O(1) construct | n/a |
| `MutableMapping.update` | repeated `set_item` | O(m) | bulk reserve |
| `MutableMapping.setdefault` | `get_item` then `set_item` | 2 lookups | single-probe entry API |
| `Set.and/or/sub/xor` | `contains` + `iter` of `$cslf`/`other` | O(min(n,m)) for `and` with O(1) contains | n/a |
| `Set.le/lt/ge/gt/eq` | cardinality check then subset scan | O(n) | n/a |

## 60.3 Virtual subclassing: `register`
> **PENDING CONVENTION (R2-C5-04)**: `$dyn_register`, `is_random_access[T]()` and `is_mapping[T]()` are proposed library names (compile-time predicates in the style of `std-generic-programming-library.md`); the `$dyn` registry itself is defined in the conventions only by `$dyn` dispatch, not by a registration API.

`Trait.register[ImplT]() -> void` records that `ImplT` structurally satisfies the abstract interface without inheriting from it (Python `ABCMeta.register`, C++ concept satisfaction, Rust blanket `impl`). Registration is **compile-time**: the compiler checks that every required abstract method exists with a compatible signature; a missing one is the compile diagnostic `E_INTERFACE_ABSTRACT_MISSING` (symbolic; legacy `ERR_COL_011`, see gap `R2-C5-03`). Registration only populates the static `$dyn` vtable registry (`.rodata`); it does **not** import mixin methods (unlike inheritance), so a registered type that wants `Sequence.index` must implement it. Dynamic registration at run time (plugin load) is performed through `$dyn_register` of the `$dyn` registry and fails with `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` if the vtable is already frozen (`$release` seals the registry after `$init`).

---

# 61. COROUTINE / GENERATOR STATE MACHINES (`$stmac`)

## 61.1 `$GeneratorFSM` & `$CoroutineFSM`
```vetra
$struct: $state_created { $var: frame_ptr: $tny-ptr; }
$struct: $state_running { $var: worker_id: uint32; }
$struct: $state_suspended { $var: resume_pc: uint64; }
$struct: $state_closed { $var: exit_reason: uint32; }

$stmac: ($name <- "GeneratorFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_created, $struct:$state_running, $struct:$state_suspended, $struct:$state_closed];
    $init: $struct:$state_created;
    $transition: (from: $state_created, to: $state_running, on: trigger);
    $transition: (from: $state_running, to: $state_suspended, on: trigger);
    $transition: (from: $state_suspended, to: $state_running, on: trigger);
    $transition: (from: $state_running, to: $state_closed, on: trigger);
    $transition: (from: $state_created, to: $state_closed, on: trigger);
    $transition: (from: $state_suspended, to: $state_closed, on: trigger);
}

$stmac: ($name <- "CoroutineFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_created, $struct:$state_running, $struct:$state_suspended, $struct:$state_closed];
    $init: $struct:$state_created;
    $transition: (from: $state_created, to: $state_running, on: trigger);
    $transition: (from: $state_running, to: $state_suspended, on: trigger);
    $transition: (from: $state_suspended, to: $state_running, on: trigger);
    $transition: (from: $state_running, to: $state_closed, on: trigger);
    $transition: (from: $state_created, to: $state_closed, on: trigger);
    $transition: (from: $state_suspended, to: $state_closed, on: trigger);
}
```

## 61.2 Protocol-state table (`Generator` / `Coroutine`)

| Call | `$state_created` | `$state_running` | `$state_suspended` | `$state_closed` |
| :--- | :--- | :--- | :--- | :--- |
| `next()` / `send($none)` | runs to first `$yld` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` (already executing) | resumes after the `$yld` | `Ok($none)` (exhausted) |
| `send(non_none)` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` (must prime with `$none`) | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | resumes; the `$yld` expression evaluates to the value | `Ok($none)` |
| `throw(exc)` | transitions to `$state_closed`, returns `Err(exc)` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | raises `exc` at the suspended `$yld`; handler may yield again | returns `Err(exc)` |
| `close()` | to `$state_closed` without running | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | injects a cancellation at `$yld`, runs `$defer` blocks, to `$state_closed` | no-op (idempotent) |
| `await()` (Coroutine) | drives as `Awaitable` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | resumes | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` (awaited after close; legacy `ERR_COL_018`) |

A generator never owns an OS thread: its frame is a heap record (`frame_ptr`, `$tier2_dram`, 64 byte aligned, size known at compile time per generator `$fn`), resumed on whichever `$routine` calls `next()`. `AsyncGenerator.asend/athrow/aclose` return `Awaitable` and complete through `$intr_cycle` (ASYNC); the sync generator methods are COMPUTE.

---

# 62. FULL `$export` SURFACE & USAGE EXAMPLE

```vetra
$import: { $std::collections; $std::collections::abstract_interfaces; }

$fn: main() -> void {
    $var: counts = $std::collections::Counter(["a", "b", "a", "c", "a"]);
    $var: top = counts.most_common(1);   # [("a", 3)]

    $var: dq = $std::collections::BoundedDeque[int64]([1, 2, 3], maxlen: 3);
    dq.append(4);                        # evicts 1 -> [2, 3, 4]
    dq.rotate(1);                        # [4, 2, 3]

    $var: od = $std::collections::OrderedDict[string, int64]({"x": 1, "y": 2});
    od.move_to_end("x", last: true);
}

$export: {
    # $std::collections (high-level)
    Counter, OrderedDict, defaultdict, ChainMap, namedtuple, BoundedDeque, UserDict, UserList, UserString,
    # $std::collections::abstract_interfaces
    Container, Hashable, Iterable, Iterator, Reversible, Generator, Sized, Callable, Collection,
    Sequence, MutableSequence, ByteString, Buffer,
    Set, MutableSet, Mapping, MutableMapping, MappingView, KeysView, ItemsView, ValuesView,
    Awaitable, Coroutine, AsyncIterable, AsyncIterator, AsyncGenerator,
    # errors
    CollectionInterfaceError,
    # FSMs
    $GeneratorFSM, $CoroutineFSM, $state_created, $state_running, $state_suspended, $state_closed
}
```

---

# 63. FULL SIGNATURE REFERENCE FOR EVERY CONTAINER

All methods are COMPUTE (section 47.1) unless marked otherwise. `K: Hash + Eq` for hashed containers; an unhashable key type is rejected at compile time (`E1000`-range trait-bound diagnostic) and, for dynamic (`$any`) keys, at run time with `ERR_COLLECTION_INTERFACE_UNHASHABLE` (legacy `ERR_COL_005`).

## 63.1 `Counter[K]`

```vetra
$class: "Counter"[K: Hash + Eq] impl MutableMapping[K, int64] {
    $fn:"new"() -> Counter[K];
    $fn:"from_iter"[I: Iterable[K]](I it) -> Counter[K];
    $fn:"from_map"(&Mapping[K, int64] m) -> Counter[K];
    $fn:"with_capacity"(int64 n) -> Result[Counter[K], CollectionError];     # ERR_COLL_ALLOC / ERR_COLL_CAPACITY_OVERFLOW
    $fn:"get_item"(&K key) -> int64;                                  # missing -> 0, never inserts
    $fn:"set_item"(K key, int64 count) -> void;
    $fn:"del_item"(&K key) -> void;                               # missing key is a no-op (Python semantics)
    $fn:"elements"() -> Iterator[K];
    $fn:"most_common"(Option[int64] n = $none) -> $list[Tuple[K, int64]];
    $fn:"least_common"(Option[int64] n = $none) -> $list[Tuple[K, int64]];   # Vetra addition, same cost
    $fn:"update"[S: Iterable[K] | Mapping[K, int64]](S src) -> void;
    $fn:"subtract"[S: Iterable[K] | Mapping[K, int64]](S src) -> void;
    $fn:"total"() -> int64;
    $fn:"positive"() -> Counter[K];                                     # unary +c
    $fn:"negated_nonpositive"() -> Counter[K];                          # unary -c
    $fn:"copy"() -> Counter[K];
    $fn:"clear"() -> void;
    $fn:"len"() -> int64;                                               # number of distinct keys (incl. zero/negative counts)
    $fn:"fromkeys"(Iterable[K] it, int64 v) -> Result[Counter[K], CollectionInterfaceError];  # always Err(ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT)
}
```
Counts are `int64` with **checked** arithmetic in `update`/`+`: overflow is a `$panic` in the `debug` profile and saturates at `INT64_MAX` in `release` (section 57); `subtract` saturates symmetrically at `INT64_MIN`. `most_common(n)` with `n <= 0` returns the empty list; `n >= len()` is a full sort of the entries by `(-count, first_insertion_index)`.

## 63.2 `OrderedDict[K, V]`

```vetra
$class: "OrderedDict"[K: Hash + Eq, V] impl MutableMapping[K, V] + Reversible[K] {
    $fn:"new"() -> OrderedDict[K, V];
    $fn:"from_pairs"[I: Iterable[Tuple[K, V]]](I it) -> OrderedDict[K, V];
    $fn:"move_to_end"(K key, bool last = true) -> Result[void, CollectionError];
    $fn:"popitem"(bool last = true) -> Result[Tuple[K, V], CollectionInterfaceError];
    $fn:"first"() -> Option[Tuple[&K, &V]];                             # Vetra addition (Java 21 SequencedMap.firstEntry)
    $fn:"last"() -> Option[Tuple[&K, &V]];
    $fn:"put_first"(K key, V val) -> void;                        # Java 21 SequencedMap.putFirst
    $fn:"put_last"(K key, V val) -> void;
    $fn:"reversed"() -> Iterator[K];
    $fn:"eq_ordered"(&OrderedDict[K, V] other) -> bool;               # the == operator for two OrderedDict
    $fn:"merge"(&Mapping[K, V] other) -> OrderedDict[K, V];           # the | operator
}
```
Layout: SwissTable control bytes (16 byte SIMD group) + per-entry `{key, value, prev: u32, next: u32}` arena indices; `move_to_end` rewires four indices (O(1), no rehash). `==` between two `OrderedDict` is O(N) in insertion order; `OrderedDict == Dict` ignores order.

## 63.3 `defaultdict[K, V]`

```vetra
$class: "defaultdict"[K: Hash + Eq, V] impl MutableMapping[K, V] {
    $field: Option[Fn[() -> V]] default_factory;
    $fn:"new"(Option[Fn[() -> V]] factory) -> defaultdict[K, V];
    $fn:"get_item"(K key) -> Result[&mut V, CollectionError];     # miss: factory() inserted; no factory -> ERR_COLL_KEY_MISSING
    $fn:"missing"(K key) -> Result[&mut V, CollectionError];      # hook called by get_item on miss; overridable in subclasses
    $fn:"copy"() -> defaultdict[K, V];
}
```
Factories that panic leave the dictionary unchanged (the insert happens after the factory returns). A factory is invoked at most once per miss; with `$std::sync` wrappers, concurrent misses of the same key from two routines each call the factory once and the second insert is discarded (use `ConcurrentHashMap.entry().or_insert_with` for exactly-once).

## 63.4 `ChainMap[K, V]`

```vetra
$class: "ChainMap"[K: Hash + Eq, V] impl MutableMapping[K, V] {
    $field: $list[MutableMapping[K, V]] maps;
    $fn:"new"($list[MutableMapping[K, V]] maps) -> ChainMap[K, V];
    $fn:"new_child"(Option[MutableMapping[K, V]] m = $none) -> ChainMap[K, V];   # prepends m (or a fresh empty map)
    $fn:"parents"() -> ChainMap[K, V];                                  # maps[1:]
    $fn:"get_item"(&K key) -> Result[&V, CollectionError];
    $fn:"set_item"(K key, V val) -> Result[void, CollectionInterfaceError];  # writes maps[0]; ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER if maps empty
    $fn:"del_item"(&K key) -> Result[void, CollectionInterfaceError];   # only maps[0]
    $fn:"flatten"() -> $dict[K, V];                                     # Vetra addition: one materialised dict, O(total)
}
```
`ChainMap` holds *borrowed* layers (`&mut` reborrow through `$rc`/`$arc` handles when layers are shared); mutating a layer through another handle while a `ChainMap` iterator is live is rejected statically for `&mut` borrows and detected dynamically for shared handles via `mod_epoch` (section 55).

## 63.5 `BoundedDeque[T]`

```vetra
$class: "BoundedDeque"[T] impl MutableSequence[T] {
    $fn:"new"(Option[int64] maxlen = $none) -> Result[BoundedDeque[T], CollectionInterfaceError];  # negative maxlen -> ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT
    $fn:"append"(T x) -> void;                 $fn:"appendleft"(T x) -> void;
    $fn:"pop"() -> Result[T, CollectionInterfaceError];   $fn:"popleft"() -> Result[T, CollectionInterfaceError];
    $fn:"extend"[I: Iterable[T]](I it) -> void;    $fn:"extendleft"[I: Iterable[T]](I it) -> void;
    $fn:"rotate"(int64 n = 1) -> void;
    $fn:"insert"(int64 i, T x) -> Result[void, CollectionError];  # ERR_COLL_FULL when len == maxlen
    $fn:"remove"(&T v) -> Result[void, CollectionInterfaceError];
    $fn:"index"(&T v, int64 start = 0, Option[int64] stop = $none) -> Result[int64, CollectionInterfaceError];
    $fn:"count"(&T v) -> int64;                    $fn:"reverse"() -> void;
    $fn:"maxlen"() -> Option[int64];                 $fn:"copy"() -> BoundedDeque[T];
    $fn:"as_slices"() -> Tuple[&[T], &[T]];          # the two contiguous halves of the ring (zero-copy)
    $fn:"make_contiguous"() -> &mut [T];         # O(n) rotate so the ring is one slice
}
```
`maxlen == 0` is valid and discards every append. With a power-of-two `maxlen` the ring index is `head & (maxlen-1)`; otherwise a conditional subtract (no division).

## 63.6 `namedtuple` records

Generated type members (all COMPUTE): `new(positional..., keyword...)`, `make(iterable) -> Result[Self, CollectionInterfaceError]` (arity mismatch is `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT`), `asdict() -> OrderedDict[string, Any]`, `replace(**kwargs) -> Self`, `fields() -> [string; N]`, `field_defaults() -> $dict[string, Any]`, `get_item(i)`, `len()`, `iter()`, `eq/hash/cmp` derived lexicographically. `rename=true` replaces illegal names by `f_<index>` (Vetra identifiers cannot begin with `_` in tier-1 rules; Python would use `_0`).

## 63.7 `UserDict` / `UserList` / `UserString`

```vetra
$class: "UserDict"[K: Hash + Eq, V] impl MutableMapping[K, V] {
    $field: $dict[K, V] data;
    $fn:"new"(Option[Mapping[K, V]] initial = $none) -> UserDict[K, V];
    $fn:"copy"() -> UserDict[K, V];                                     # re-wraps via the subclass constructor
    $fn:"fromkeys"[I: Iterable[K]](I keys, V value) -> UserDict[K, V];
}
$class: "UserList"[T] impl MutableSequence[T] {
    $field: $list[T] data;
    $fn:"new"(Option[Iterable[T]] initial = $none) -> UserList[T];
    $fn:"copy"() -> UserList[T];     $fn:"sort"(Option[Fn[(&T) -> Any]] key = $none, bool reverse = false) -> void;
}
$class: "UserString" impl Sequence[char32] + Hashable {
    $field: string data;
    $fn:"new"(string seq) -> UserString;
    # forwards every `string` method of std-strings-and-format-library.md, wrapping `string` results in UserString
}
```
`.data` is a public field by design (the Python contract); the anti-dunder rule forbids `$_`-prefixed members being overridden by subclasses.

## 63.8 Views and `ByteString` / `Buffer`

`KeysView[K]`, `ItemsView[K, V]`, `ValuesView[V]` are zero-copy borrows of the parent mapping (a shared `$borrow` of the mapping); they are *live*: reflecting later mutations is a borrow error for `&mut` parents (so a view cannot outlive a mutation) and defined for `$arc`-shared parents (views observe the current state, iteration detects mutation by `mod_epoch`). `KeysView` and `ItemsView` implement the full `Set` algebra (`keys() & other`, `keys() - other`, `items() | other` ...) producing `$set` values; `ValuesView` is a plain `Collection` (values need not be hashable). `ByteString` is `Sequence[uint8]` whose `get_item(slice)` returns the same byte-string type; `Buffer.buffer(flags)` returns a `memoryview` pinned against reallocation until `release_buffer`; `flags` use the PEP 3118 bit meanings (`WRITABLE = 1`, `FORMAT = 2`, `ND = 4`, `STRIDES = 8`, `C_CONTIGUOUS = 16`, `F_CONTIGUOUS = 32`, `ANY_CONTIGUOUS = 64`).

---

# 64. WORKED EXAMPLES

## 64.1 Word-frequency report with `Counter` (streaming, no full sort)

```vetra
$import: { $std::collections::Counter; $std::io; $std::fs; $std::strings; }

$fn:"top_words"(string path, int64 n) -> Result[$list[Tuple[string, int64]], IoError] {
    $var: Counter[string] freq <- Counter::new();
    $var: $list[string] lines <- $std::fs::read_lines(path)?;                 # ASYNC: awaited by `?` inside an $async caller
    for (line in lines) {
        for (w in line.to_lowercase().split_whitespace()) {
            freq.update([w.trim_matches(is_punct)]);
        }
    }
    $ret Ok(freq.most_common(Some(n)));                                       # heap select, O(N log n)
}

$test: "top_words_counts_and_ties" {
    $var: Counter[string] c <- Counter::from_iter(["b", "a", "b", "a", "c"]);
    assert_eq(c.most_common(Some(2)), [("b", 2), ("a", 2)]);                  # tie keeps first-insertion order
    assert_eq(c.get_item("zzz"), 0);                                          # missing -> 0
    assert_eq(c.len(), 3);                                                    # lookup of "zzz" did NOT insert
    c.subtract(["a", "a", "a"]);
    assert_eq(c.get_item("a"), -1);                                           # negative counts are kept
    assert_eq(c.positive().get_item("a"), 0);                                 # +c drops non-positive
}
```

## 64.2 LRU cache from `OrderedDict`

```vetra
$class: "LruCache"[K: Hash + Eq, V] {
    $field: OrderedDict[K, V] map;
    $field: int64 capacity;

    $fn:"new"(int64 capacity) -> LruCache[K, V] { $ret LruCache { map: OrderedDict::new(), capacity: capacity }; }

    $fn:"get"(&K key) -> Option[&V] {
        if ($cslf.map.move_to_end(key.clone(), true).is_err()) { $ret $none; }   # absent: ERR_COLL_KEY_MISSING ignored
        $ret $cslf.map.last().map($lambda(e): e.1);
    }

    $fn:"put"(K key, V val) -> void {
        $cslf.map.put_last(key, val);
        if ($cslf.map.len() > $cslf.capacity) { $var: _ <- $cslf.map.popitem(false); }   # evict least-recent (FIFO end)
    }
}

$bench: "lru_get_hit_1m"(iterations: 10, warmup: 2) {
    $var: LruCache[u64, u64] c <- LruCache::new(65536);
    for (i in 0..65536u64) { c.put(i, i); }
    for (i in 0..1_000_000u64) { black_box(c.get(&(i % 65536))); }
}
```

## 64.3 Sliding-window `Sequence` + layered configuration

```vetra
$import: { $std::collections::BoundedDeque; $std::collections::ChainMap; $std::collections::abstract_interfaces::Sequence; }

$cls: $name <- "RingWindow" impl Sequence[f64] {
    $var: BoundedDeque[f64] buf;
    $mtd: $init(int64 cap) { $cslf.buf <- BoundedDeque[f64]::new(Some(cap)).unwrap(); }
    $mtd: $name <- "push"(f64 v) -> void { $cslf.buf.append(v); }
    $mtd: $name <- "get_item"(int64 idx) -> Result[f64, CollectionInterfaceError] { $ret $cslf.buf.get_item(idx); }
    $mtd: $name <- "len"() -> int64 { $ret $cslf.buf.len(); }
}

$fn:"test_chain_and_window"() -> void {
    $var: $dict[string, string] defaults <- {"host": "localhost", "port": "8080"};
    $var: $dict[string, string] cli_overrides <- {"port": "9090"};
    $var: ChainMap[string, string] cfg <- ChainMap::new([cli_overrides, defaults]);
    assert_eq(cfg.get_item("port").unwrap(), "9090");
    assert_eq(cfg.get_item("host").unwrap(), "localhost");
    cfg.set_item("host", "example.org");                                      # lands in maps[0] only
    assert_eq(defaults.get("host", ""), "localhost");                         # parent layer untouched
    $var: RingWindow w <- RingWindow::new(3);
    for (x in [1.0, 2.0, 3.0, 4.0]) { w.push(x); }
    assert_eq(w.index(&2.0, 0, $none).unwrap(), 0);                           # window is [2.0, 3.0, 4.0]
    assert_eq(w.index(&1.0, 0, $none).unwrap_err(), CollectionInterfaceError::ERR_COLLECTION_INTERFACE_VALUE_NOT_FOUND);   # 1.0 was evicted
}
```


## 64.4 Implementing a custom `Mapping` and getting the mixins

```vetra
$cls: $name <- "SortedPairs" impl Mapping[string, i64] {
    $var: $list[Tuple[string, i64]] rows;                                      # sorted by key
    $mtd: $init($list[Tuple[string, i64]] sorted_rows) { $cslf.rows <- sorted_rows; }
    $mtd: $name <- "len"() -> int64 { $ret $cslf.rows.len(); }
    $mtd: $name <- "iter"() -> Iterator[string] { $ret $cslf.rows.iter().map($lambda(r): r.0.clone()); }
    $mtd: $name <- "get_item"(&string k) -> Result[&i64, CollectionError] {
        $match $cslf.rows.binary_search_by_key(k, $lambda(r): &r.0) {
            Ok(i)  => { $ret Ok(&$cslf.rows[i].1); },
            Err(_) => { $ret Err(CollectionError::ERR_COLL_KEY_MISSING); }
        }
    }
}
# free mixins: keys(), values(), items(), get(k, default), contains(k), eq/ne
```

---

# 65. MAPPING OF THE abstract interface SET TO C++ CONCEPTS, JAVA INTERFACES AND RUST TRAITS

| Vetra abstract interface | C++23 (named requirement / concept) | Java 21 (`java.util`) | Rust (`std`) | Python (`collections.abc`) |
| :--- | :--- | :--- | :--- | :--- |
| `Container`/`Collection` | Container named requirement; `std::ranges::range` | `Collection<E>` | `IntoIterator` + `len()` (no single trait) | `Container`, `Collection` |
| `Sized` | `std::ranges::sized_range` | `Collection.size()` | `ExactSizeIterator::len` | `Sized` |
| `Iterable`/`Iterator` | `std::ranges::input_range` / `std::input_iterator` | `Iterable<T>` / `Iterator<E>` | `IntoIterator` / `Iterator` | `Iterable` / `Iterator` |
| `Reversible` | `std::ranges::bidirectional_range` | `SequencedCollection.reversed()` (21) | `DoubleEndedIterator` | `Reversible` |
| `Sequence` | SequenceContainer; `random_access_range` | `List<E>` (read-only part) | `Index<usize>` + slice | `Sequence` |
| `MutableSequence` | `std::vector`/`std::deque` surface | `List<E>` | `Vec<T>` inherent + `Extend` | `MutableSequence` |
| `Set`/`MutableSet` | AssociativeContainer (`set`) | `Set<E>` | `HashSet`/`BTreeSet` inherent + `BitAnd/BitOr/Sub/BitXor` | `Set`/`MutableSet` |
| `Mapping`/`MutableMapping` | AssociativeContainer (`map`) | `Map<K, V>` | `HashMap`/`BTreeMap` inherent + `Index<&Q>` | `Mapping`/`MutableMapping` |
| `KeysView`/`ItemsView`/`ValuesView` | `std::views::keys/values`; map views | `Map.keySet()/entrySet()/values()` | `HashMap::keys()/values()` iterators | the three views |
| `Hashable` | `std::hash<T>` specialisation | `Object.hashCode` | `Hash` | `Hashable` |
| `Callable` | `std::invocable` | `java.util.function.*` | `Fn`/`FnMut`/`FnOnce` | `Callable` |
| `Generator`/`Coroutine`/`Awaitable` | C++20 coroutines (`std::generator`, awaiter) | none (virtual threads) | `Future`/`Coroutine` (unstable) | the three abstract interfaces |
| `AsyncIterable`/`AsyncIterator`/`AsyncGenerator` | `std::generator` over awaitables (library) | `Flow.Publisher` (partial) | `Stream` (futures crate) | the three abstract interfaces |
| `Buffer`/`ByteString` | `std::span<std::byte>` | `ByteBuffer`/`CharSequence` | `AsRef<[u8]>` | `Buffer`/`ByteString` |

Java `AbstractList`/`AbstractMap` correspond to inheriting the mixins; `RandomAccess` is the marker `$trait: RandomAccess {}` implied by `Sequence` whose `get_item` is O(1) (a compile-time property `is_random_access[T]()` of `std-generic-programming-library.md`). Not provided: Python `ABCMeta` metaclass machinery (registration is compile-time), `__subclasshook__` (structural satisfaction replaces it), Java `Collections.synchronizedX` wrappers (use `$std::sync`), C++ allocator-aware container requirements (the allocator is the `$vmem` tier of the container).

---

# 66. MUTATION DURING ITERATION, ORDERING AND EQUALITY RULES

- **Iterator invalidation**: `OrderedDict`, `BoundedDeque`, `ChainMap`, `Counter` and the views keep a 64-bit structural `mod_epoch` that is incremented by every insert/remove/clear/rehash/rotate (not by value-only `set_item` on an existing key). A live iterator stores the epoch seen at creation; `next()` compares and, on mismatch, ends the iteration with the *dynamic* error `CollectionError`-class `ERR_STDCOL_CONCURRENT_MODIFICATION` (the same variant used by `std-data-structures-library.md`, legacy `ERR_COL_008`). For plain `&mut` single-owner use the borrow checker already rejects the mutation at compile time (`E2000`-range), so this check exists for `$arc`/`$any` aliasing only; in `$release` with `$fast_iter` the check is compiled out.
- **Ordering**: `Counter` and `defaultdict` iterate in SwissTable slot order unless built on top of `OrderedDict` (`Counter` documents *insertion order of first appearance* because it stores a parallel dense entry array like CPython 3.7+). Hash seeds are per-table random; **iteration order of `Set`/`Dict` is therefore not stable across runs** except for `OrderedDict` and `Counter`; `vetra test` fixes the seed (`0x5EED_C0DE_5EED_C0DE`) so tests are reproducible.
- **Equality**: `Mapping.eq` is key-set equality plus per-key value equality, independent of order; `Set.eq` requires equal `len()` and mutual containment; `Sequence` equality is element-wise with equal `len()`; `OrderedDict == OrderedDict` additionally compares order. Float values use `==` (so `NaN != NaN` and a `Counter` of float keys containing NaN never finds its entry: NaN keys are rejected with `ERR_COLLECTION_INTERFACE_UNHASHABLE` at insertion, matching the `$dict` rule in the conventions).
- **Hashing contract**: `a == b` implies `a.hash() == b.hash()`; mutable containers are not `Hashable` (compile error); `namedtuple` is hashable iff every field type is.

---

# 67. MEMORY, TIERS AND THREAD-SAFETY

- **Single-writer / shared-reader**: `Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `BoundedDeque`, `UserDict`, `UserList`, and `UserString` are `Send` when their `K`/`V`/`T` elements are `Send`, and `Sync` for shared read-only operations only. Concurrent mutation requires `$std::sync::Mutex` or `$std::sync::RwLock` (see [`std-sync-library.md`](std-sync-library.md)). There is **no GIL** and no implicit locking (unlike CPython `collections.deque`, whose individual operations are atomic under the GIL); `BoundedDeque.append`/`popleft` from two routines without a lock is a data race and rejected by the borrow/`Send` rules unless wrapped.
- **`$vmem` arena placement**: all backing nodes and ring buffers are allocated in `$vmem.$tier2_dram` via the thread-local slab allocator; `BoundedDeque` with `maxlen != None` pre-allocates a single contiguous circular buffer of `maxlen * size_of[T]()` bytes with zero reallocations after construction. Memory per entry: `OrderedDict` = `size_of[K] + size_of[V] + 8` (two `u32` links) + 1 control byte (7/8 max load, so ~1.14x slots); `Counter` = `size_of[K] + 8` + 1; `ChainMap` = one pointer + handle per layer, no entry copies.
- **Ownership**: `namedtuple` records are immutable value types (`Copy` if all fields are `Copy`); `ChainMap` holds borrowed or reference-counted handles to underlying `MutableMapping` layers without cloning their entries; views borrow their parent.
- **Allocation failure**: constructors with an explicit capacity are fallible (`Result[..., CollectionError]`: `ERR_COLL_ALLOC`, `ERR_COLL_CAPACITY_OVERFLOW`); growth in mutators (`update`, `append` on an unbounded deque) `$panic`s on OOM exactly as `$list.push` does, with a `try_*` twin where the conventions define one.
- **Ordering of eviction** (`BoundedDeque`): an `append` on a full deque evicts the opposite end *before* the new element becomes visible; observers on other routines (through a lock) never see `len > maxlen`.

---

# 68. PLATFORM / NUMERICS NOTES

- **Counts**: 64-bit platforms use `int64` counts in `Counter`; on 32-bit embedded targets `total()` and `update` use the same `int64` (software-emulated add-with-carry) and check overflow: `debug` profile `$panic`s, `release` saturates. `BoundedDeque` indices are `usize` internally; `maxlen` above `isize::MAX / size_of[T]` is `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT`.
- **SIMD**: SwissTable group probing uses SSE2 (`pcmpeqb`/`pmovmskb`, 16 slots) on x86-64, NEON (`vceqq_u8` + shrn) on ARM64, SWAR 8-byte on scalar targets; `Counter.most_common` uses `std::algo::select` (introselect for `n > 64`, partial heap for small `n`).
- **Endianness**: `namedtuple` records and `Buffer` views expose native-endian memory; serialization goes through `std-serialization-and-marshal-library.md`.
- **GPU/TPU**: none of these containers exists device-side; device code uses fixed `$arr`/`$fenced_ring` structures (see `std-data-structures-library.md` Section 51).
- **Determinism**: all operations are deterministic given the table seed (section 55); with the fixed test seed output order of `Dict`-based types is reproducible bit-for-bit across x86-64 and ARM64.

---

# 69. MIGRATION TABLES (C / C++ / JAVA / PYTHON / RUST -> VETRA)

| Source | Idiom | Vetra equivalent |
| :--- | :--- | :--- |
| Python | `Counter(words).most_common(10)` | `Counter::from_iter(words).most_common(Some(10))` |
| Python | `d = defaultdict(list); d[k].append(v)` | `d.get_item(k)?.push(v)` with `defaultdict[K, $list[V]](Some(|| $list::new()))` |
| Python | `OrderedDict.move_to_end(k)` | `od.move_to_end(k, true)?` |
| Python | `deque(maxlen=N)` | `BoundedDeque[T]::new(Some(N))?` |
| Python | `ChainMap(a, b)`; `.new_child()` | `ChainMap::new([a, b])`; `.new_child($none)` |
| Python | `namedtuple("P", "x y")` | `$struct: P { f64 x; f64 y; }` with `$derive(Eq, Hash, Copy)` or `namedtuple("P", "x y")` |
| Python | `isinstance(x, Mapping)` | `is_mapping[T]()` (`$comptime`) or `x is Mapping` for `$dyn` values |
| Python | `class M(MutableMapping): ...` | `$cls: $name <- "M" impl MutableMapping[K, V] {...}` (5 abstract methods) |
| C++ | `std::map<K, int> counts; ++counts[k];` | `counts.update([k])` |
| C++ | `boost::circular_buffer<T>` | `BoundedDeque[T]` |
| C++ | `std::flat_map`, `std::mdspan` | `FlatMap` of `std-data-structures-library.md`; `Mapping` implementors |
| Java | `LinkedHashMap(cap, lf, true)` (access-order LRU) | `OrderedDict` + `move_to_end` (section 53.2) |
| Java | `ArrayDeque`, `Collections.unmodifiableList` | `BoundedDeque` (unbounded); `$frozen` slab wrapper |
| Java | `AbstractMap` subclass | `impl Mapping[K, V]` with 3 abstract methods |
| Rust | `HashMap<K, V>::entry().or_default()` | `defaultdict` or `Entry` API of `std-data-structures-library.md` |
| Rust | `indexmap::IndexMap` | `OrderedDict` |
| Rust | `impl IntoIterator for X` | `impl Iterable[T] for X` (`iter()` returns an `Iterator[T]`) |
| C | hand-rolled hash tables, `qsort` + counts | `Counter`, `$std::algo::Sorter` |

---

# 70. EXTENDED API REFERENCE: COMPLEXITY, ERRORS, TESTS & BENCHMARKS

## 70.1 Container Signature & Complexity Matrix

| Type / Method | Signature | Returns | Errors | Complexity |
| :--- | :--- | :--- | :--- | :-: |
| `Counter.new` | `Counter[K].new()` / `.from_iter(Iterable[K])` / `.from_map(Mapping[K, int64])` | `Counter[K]` | `ERR_COLLECTION_INTERFACE_UNHASHABLE` (dynamic keys) | O(n) |
| `Counter.elements` | `elements() -> Iterator[K]` | `Iterator[K]` | – | O(1) per step; O(total) full |
| `Counter.most_common` | `most_common(n: Option[int64] = $none) -> $list[Tuple[K, int64]]` | `$list[Tuple[K, int64]]` | – | O(N log n) / O(N log N) if `$none` |
| `Counter.update` / `subtract` | `update(src)` / `subtract(src)` | `void` | `ERR_COLLECTION_INTERFACE_UNHASHABLE` | O(m) |
| `Counter.total` | `total() -> int64` | `int64` | – | O(N) |
| `OrderedDict.move_to_end` | `move_to_end(key: K, last: bool = true) -> Result[void, CollectionError]` | `Result[void, CollectionError]` | `ERR_COLL_KEY_MISSING` | O(1) |
| `OrderedDict.popitem` | `popitem(last: bool = true) -> Result[Tuple[K, V], CollectionInterfaceError]` | `Result[Tuple[K, V], CollectionInterfaceError]` | `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER` | O(1) |
| `OrderedDict.reversed` | `reversed() -> Iterator[K]` | `Iterator[K]` | `ERR_STDCOL_CONCURRENT_MODIFICATION` on `next()` after mutation | O(1) per step |
| `defaultdict.get_item` | `get_item(key: K) -> Result[&mut V, CollectionError]` | `Result[&mut V, CollectionError]` | `ERR_COLL_KEY_MISSING`, `ERR_COLLECTION_INTERFACE_UNHASHABLE` | O(1) avg |
| `ChainMap.new_child` | `new_child(m: Option[MutableMapping[K, V]] = $none) -> ChainMap[K, V]` | `ChainMap[K, V]` | – | O(L) (L = number of maps) |
| `ChainMap.parents` | `parents() -> ChainMap[K, V]` | `ChainMap[K, V]` | – | O(L) |
| `ChainMap.get_item` | as `Mapping` | `Result[&V, CollectionError]` | `ERR_COLL_KEY_MISSING` | O(L) |
| `BoundedDeque.append` / `appendleft` | `append(x: T)` / `appendleft(x: T)` | `void` | – | O(1) |
| `BoundedDeque.pop` / `popleft` | `pop() -> Result[T, CollectionInterfaceError]` / `popleft(...)` | `Result[T, CollectionInterfaceError]` | `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER` | O(1) |
| `BoundedDeque.rotate` | `rotate(n: int64 = 1) -> void` | `void` | – | O(min(\|n\|, len)) |
| `BoundedDeque.insert` | `insert(i: int64, x: T) -> Result[void, CollectionError]` | `Result[void, CollectionError]` | `ERR_COLL_FULL` | O(n) |
| `BoundedDeque.index` / `remove` | as `Sequence` | `Result[int64 \| void, CollectionInterfaceError]` | `ERR_COLLECTION_INTERFACE_VALUE_NOT_FOUND`, `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` (bad `start`/`stop`; legacy `ERR_COL_017`) | O(n) |
| `AbstractInterface.register` | `Trait.register[ImplT]() -> void` | `void` | `E_INTERFACE_ABSTRACT_MISSING` (compile) | O(1) compile/init |
| `Buffer.release_buffer` | `release_buffer(view) -> Result[void, CollectionInterfaceError]` | `Result[void, CollectionInterfaceError]` | `ERR_COLLECTION_INTERFACE_BUFFER_LOCKED` | O(1) |
| `Generator.send` / `throw` / `close` | section 50.2 | `Result[Option[Y], CollectionInterfaceError]` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | O(resume) |

## 70.2 Edge Cases & Behavioral Invariants

- **`Counter` arithmetic vs. `subtract`**: binary `+`, `-`, `&`, `|` drop entries whose resulting count is `<= 0`; unary `+c` drops non-positive counts; unary `-c` keeps negated negative counts as positive. `subtract()` and `update()` mutate in-place and preserve zero and negative counts.
- **`OrderedDict` equality**: `od1 == od2` compares `(key, value)` pairs in exact insertion order (`O(N)`); comparing an `OrderedDict` against an unordered `Dict` ignores order.
- **`ChainMap` empty-map guard**: if `ChainMap.maps` is empty, `get_item` fails with `ERR_COLL_KEY_MISSING`, while `set_item` / `del_item` fail with `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER` (legacy `ERR_COL_013` `EMPTY_CHAINMAP_WRITE`).
- **`BoundedDeque(maxlen=0)`**: valid configuration; every `append` / `appendleft` immediately discards the pushed element so `len() == 0` always. Negative `maxlen` fails with `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` (legacy `ERR_COL_007`).
- **`namedtuple` field sanitization**: when `rename=true`, invalid identifiers, Vetra keywords, duplicate names, or leading-underscore names are deterministically renamed to `f_<index>` (`f_0`, `f_1`, ... where Python would produce `_0`, `_1`, ...) to obey tier-1 identifier rules.
- **Virtual abstract interface registration (`register`)**: registering a `$cls` with an abstract interface `$trait` records structural conformance in the static `$dyn` vtable registry; failing to implement a required abstract method is a compile-time diagnostic (`E_INTERFACE_ABSTRACT_MISSING`); a dynamic-dispatch call to a method that a late-registered type does not implement returns `Err(ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT)` (legacy `ERR_COL_015` semantics for dispatch failure).
- **Read-only mutation**: a mutating call through a `&Sequence`/`&Mapping`/`&Set` is a compile-time borrow error; through an `$any`/`$dyn` handle to a `$frozen` slab it returns `Err(ERR_COLL_FROZEN)` (legacy `ERR_COL_012`).
- **Slicing**: `get_slice` clamps `start`/`stop` Python-style (negative from end, out-of-range clamped) and `step == 0` fails with `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT`.

## 70.3 Partial-order and total-order guarantees

`Set.le/lt/ge/gt` implement the **subset partial order** (two incomparable sets give `false` for all four), so `Set` is not `Ord`; `Counter` inclusion is also a partial order. `Sequence` comparison (`<`) is lexicographic when `T: Ord`. `sort`-style APIs on `UserList` use the stable `Sorter.timsort` of `std-algorithms-library.md` and are COMPUTE.

## 70.4 Error enum `CollectionInterfaceError` (`E13371..E13376`)

> **Registry note (was R2-C5-01)**: band `E13371..E13376` (`CollectionInterfaceError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

```vetra
@error_band("E13371..E13376")
$enum: CollectionInterfaceError : u16 {
    ERR_COLLECTION_INTERFACE_UNHASHABLE        = 13371,
    ERR_COLLECTION_INTERFACE_VALUE_NOT_FOUND   = 13372,
    ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER   = 13373,
    ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT  = 13374,
    ERR_COLLECTION_INTERFACE_PROTOCOL_STATE    = 13375,
    ERR_COLLECTION_INTERFACE_BUFFER_LOCKED     = 13376
}
```

| Legacy ordinal | Now | Trigger |
| :--- | :--- | :--- |
| `ERR_COL_001` | none (value `$none`) | `Iterator.next()` exhausted; not an error |
| `ERR_COL_002` | none (`Poll::Done`) | `AsyncIterator.anext()` exhausted; not an error |
| `ERR_COL_003` | `CollectionError::ERR_COLL_KEY_MISSING` | missing key in `OrderedDict`, `defaultdict` (no factory), `ChainMap.del_item`, `Mapping.get_item` |
| `ERR_COL_004` | `ERR_COLLECTION_INTERFACE_VALUE_NOT_FOUND` | `index()` / `remove()` value absent in `BoundedDeque` / `Sequence` / `MutableSet` |
| `ERR_COL_005` | `ERR_COLLECTION_INTERFACE_UNHASHABLE` | unhashable (incl. NaN) key inserted into `Counter`, `OrderedDict`, `defaultdict` or `Set` through a dynamic handle |
| `ERR_COL_006` | `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER` (pop on empty) / `CollectionError::ERR_COLL_FULL` (insert into full bounded deque) | `pop()` / `popleft()` / `popitem()` on empty; `insert()` at `maxlen` |
| `ERR_COL_007` | `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` | negative `maxlen` |
| `ERR_COL_008` | `StdCollectionError::ERR_STDCOL_CONCURRENT_MODIFICATION` | container mutated during active iteration |
| `ERR_COL_009` | `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` | `Counter.fromkeys()` |
| `ERR_COL_010` | `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` | invalid or duplicate `namedtuple` field name with `rename=false` |
| `ERR_COL_011` | `E_INTERFACE_ABSTRACT_MISSING` (compile diagnostic, symbolic) | `$cls` registered to an abstract interface lacks a required method |
| `ERR_COL_012` | `CollectionError::ERR_COLL_FROZEN` | mutation through read-only/frozen `Sequence` / `Mapping` / `Set` |
| `ERR_COL_013` | `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER` | write/delete on a `ChainMap` with `maps.len() == 0` |
| `ERR_COL_014` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | `Generator.send(non_none)` on an unprimed generator |
| `ERR_COL_015` | `ERR_COLLECTION_INTERFACE_BUFFER_LOCKED` | `Buffer.release_buffer` on an invalid/double-released view or an active export pin |
| `ERR_COL_016` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | `Generator` / `Coroutine` already executing |
| `ERR_COL_017` | `ERR_COLLECTION_INTERFACE_INVALID_ARGUMENT` | `index(x, start, stop)` / `remove(val)` with invalid bounds |
| `ERR_COL_018` | `ERR_COLLECTION_INTERFACE_PROTOCOL_STATE` | coroutine awaited after reaching `$state_closed` |

The ordinals are names only (error document section 8.9): they never appear as numeric codes. `E_INTERFACE_ABSTRACT_MISSING` is a compile-stage diagnostic id with no numeric code yet (registry post-pass decision shared with the control-flow diagnostics of gap `R2-A1-10`).

## 70.5 Thread-Safety & Memory Ownership
See sections 55 and 56.

## 70.6 Parity with Other Standard Libraries

| Feature | C | C++ (STL) | Python (`collections`) | Rust (`std::collections`) | Java (`java.util`) | Vetra (`$std::collections`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Multiset / Tally | – | `std::multiset` | `collections.Counter` | `HashMap<K, usize>` | Guava `Multiset` | `Counter[K]` |
| Insertion-ordered map | – | `boost::multi_index` | `collections.OrderedDict` | `indexmap::IndexMap` | `LinkedHashMap` | `OrderedDict[K, V]` |
| Default-on-miss map | – | `operator[]` default | `collections.defaultdict` | `entry().or_insert_with()` | `computeIfAbsent` | `defaultdict[K, V]` |
| Layered scope map | – | – | `collections.ChainMap` | – | – | `ChainMap[K, V]` |
| Bounded ring deque | – | `std::deque` (unbounded) | `collections.deque(maxlen=N)` | `VecDeque` (unbounded) | `ArrayDeque` | `BoundedDeque[T]` |
| Named record | – | `std::tuple` / struct | `collections.namedtuple` | tuple struct | `record` (16+) | `namedtuple` / `$struct` |
| Subclassable wrappers | – | – | `UserDict`/`UserList`/`UserString` | – | `AbstractMap`/`AbstractList` | `UserDict`/`UserList`/`UserString` |
| Collection abstract interfaces | – | C++20 Ranges concepts | `collections.abc` (26 abstract interfaces) | `Iterator`, `IntoIterator` | `Collection`, `Map`, `Set` | `$std::collections::abstract_interfaces` |
| Not provided | – | allocator-aware containers | GIL-atomic `deque` ops, `ABCMeta` | `BTreeMap` entry cursors here (see `std-data-structures-library.md`) | `Collections.synchronized*` | – |

## 70.7 Performance, Platform Notes & Test Guidance

- **Performance**: `OrderedDict` stores its SwissTable control bytes (`16B` SIMD group) alongside `prev`/`next` 32-bit arena indices in `$vmem.$tier2_dram`, avoiding pointer-chasing cache misses during `move_to_end` and iteration. `BoundedDeque` uses power-of-two masking when `maxlen` is a power of two. Targets: `Counter.update` of one short string key <= 60 ns, `OrderedDict.move_to_end` <= 15 ns, `BoundedDeque.append` <= 3 ns (reference core, hot cache).
- **Platform notes**: see section 57.
- **Test guidance**: verify `OrderedDict` insertion-order equality vs `Dict` unordered equality; fuzz `BoundedDeque` with `maxlen = 0, 1, 7, 64` across interleaved `append`/`appendleft`/`pop`/`popleft`/`rotate`; test `ChainMap` write-isolation so mutations never leak into `parents`; property tests: `Counter(a) + Counter(b) == Counter(a ++ b)` for non-negative counts, `sorted(c.elements()) == sorted(a)`, `c - c == Counter()`.

```vetra
$test: "bounded_deque_ring_matches_model" {
    $var: BoundedDeque[i64] dq <- BoundedDeque::new(Some(4)).unwrap();
    $var: $list[i64] model <- $list::new();
    $var: Rng rng <- Rng::seeded(0x5EED);
    for (step in 0..10_000) {
        $var: i64 v <- rng.next_i64();
        match (rng.range(0, 4)) {
            0 -> { dq.append(v);     model.push(v);     if (model.len() > 4) { model.remove(0); } }
            1 -> { dq.appendleft(v); model.insert(0, v); if (model.len() > 4) { model.pop(); } }
            2 -> { assert_eq(dq.pop().ok(),     model.pop()); }
            _ -> { assert_eq(dq.popleft().ok(), if (model.is_empty()) { $none } else { Some(model.remove(0)) }); }
        }
        assert_eq(dq.len() as usize, model.len());
    }
}

$test: "generator_protocol_states" {
    $var: g <- first_n_squares(2);                          # $fn returning $iter[u32]
    assert_eq(g.send($none).unwrap(), Some(0u32));          # primed
    # sending a non-none value into a generator that is not suspended at a $yld is a protocol error:
    $var: g2 <- first_n_squares(2);
    assert_eq(g2.send(Some(7)).unwrap_err(), CollectionInterfaceError::ERR_COLLECTION_INTERFACE_PROTOCOL_STATE);
    g.close();
    assert_eq(g.next(), $none);                             # closed generators are exhausted, not errors
}

$bench: "counter_update_1m_keys"(iterations: 5, warmup: 1) {
    $var: Counter[u64] c <- Counter::new();
    for (i in 0..1_000_000u64) { c.update([i % 4096]); }
    black_box(c.total());
}
```

---

# 71. STL-ALIGNED GENERIC CONTAINERS & ADAPTERS STANDARD LIBRARY ($std::data_structures)

- **NOTE**: This specification defines the complete STL-aligned Standard Containers Library (`$std::data_structures`, aliased as `$std::containers::stl`) providing idiomatic native equivalents of C++ Standard Library sequence containers (`<vector>`, `<list>`, `<forward_list>`, `<deque>`, `<array>`), ordered associative containers (`<map>`, `<set>`, `multimap`, `multiset`), unordered associative containers (`<unordered_map>`, `<unordered_set>`), flat associative containers (`<flat_map>`, `<flat_set>`), container adaptors (`<stack>`, `<queue>`, `priority_queue`), and specialized bit/view containers (`<bitset>`, `<span>`, `<mdspan>` mapping).
- **NOTE (execution model)**: container operations are pure-local `COMPUTE`: no blocking and no SYNC-GATE. The only `ASYNC` operations are far-tier reservation and migration (`reserve_async`, `place_async`), which return `$handle[...]` and complete via `$intr` / `$intr_cycle`. There are no locks inside any container; concurrent mutation needs external synchronisation (Section 80.4).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden in user-facing code.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE**: Bridges cleanly with hardware-native containers in [`std-data-structures-library.md`](std-data-structures-library.md) and [`containers-and-constants.md`](../../conventions/containers-and-constants.md), adding full iterator/allocator/comparator generics, `$borrow_checker` safety, and `$@` decorator compatibility. For specialized **graphs, CSR stores, dynamic/persistent/spatial/cryptographic trees, and graph/tree file formats**, see [`std-data-structures-library.md`](std-data-structures-library.md) and [`std-data-structures-library.md`](std-data-structures-library.md). Iterator categories, algorithms (`sort`, `binary_search`, `make_heap`, `rotate`, ...) and ranges live in [`std-algorithms-library.md`](std-algorithms-library.md).
- **NOTE (receivers)**: methods carry no receiver parameter (owner rule R3-1); read-only and mutating operations are stated in each contract. Fallible forms return `Result[T, ContainerUsageError]` (Section 80.2); out-of-contract plain forms `$panic`.

## TABLE OF CONTENTS

1. Architecture & Sub-Namespace Layout
2. Sequence Containers (`Vector`, `StaticArray`, `DoublyList`, `ForwardList`, `ChunkedDeque`)
3. Ordered Associative Containers (`OrderedMap`, `OrderedMultiMap`, `OrderedSet`, `OrderedMultiSet`, node handles)
4. Unordered Associative Containers (`UnorderedMap`, `UnorderedMultiMap`, `UnorderedSet`, `UnorderedMultiSet`, `UnorderedNodeMap`)
5. Flat Associative Containers (`FlatOrderedMap`, `FlatOrderedSet`)
6. Container Adaptors (`StackAdaptor`, `FifoQueue`, `PriorityQueue`)
7. Bitset, Span and Multidimensional View (`BitSet`, `Span`, `Mdspan`)
8. Allocators, Comparators & Hashers (`Alloc`, `LessCmp`, `DefaultHash`, transparent lookup)
9. Formal State Machine: Iterator Invalidation (`$stmac`)
10. Export Declarations (`$export`)
11. Extended API Reference: Complexity, Invalidation, Errors, Thread-Safety
12. Worked Examples
13. Parity & Migration (C++ / Java / Python / Rust -> Vetra)
14. Tests & Benchmarks (`$test:` / `$bench:`)

---

# 72. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Data Structures Provided | Memory Tier & Backing |
| :--- | :--- | :--- | :--- |
| **`$std::data_structures::seq`** | `<vector>`, `<list>`, `<forward_list>`, `<deque>`, `<array>` | `Vector[T, A]`, `DoublyList[T, A]`, `ForwardList[T, A]`, `ChunkedDeque[T, A]`, `StaticArray[T, N]` | Stack / `$vmem.$tier2_dram` |
| **`$std::data_structures::ordered`** | `<map>`, `<set>` (`multimap`, `multiset`) | `OrderedMap[K, V, Cmp, A]`, `OrderedMultiMap`, `OrderedSet[T, Cmp, A]`, `OrderedMultiSet`, `NodeHandle` | `$vmem.$tier2_dram` (red-black tree with intrusive nodes) |
| **`$std::data_structures::unordered`** | `<unordered_map>`, `<unordered_set>` | `UnorderedMap[K, V, H, Eq, A]`, `UnorderedMultiMap`, `UnorderedSet[T, H, Eq, A]`, `UnorderedMultiSet`, `UnorderedNodeMap` | `$vmem.$tier2_dram` (SwissTable SIMD; node-based variant) |
| **`$std::data_structures::flat`** | `<flat_map>`, `<flat_set>` (C++23) | `FlatOrderedMap[K, V, Cmp, A]`, `FlatOrderedSet[T, Cmp, A]` | two sorted contiguous `Vector`s |
| **`$std::data_structures::adaptor`** | `<stack>`, `<queue>` (`priority_queue`) | `StackAdaptor[T, Ctr]`, `FifoQueue[T, Ctr]`, `PriorityQueue[T, Ctr, Cmp]` | Adapted Container Tier |
| **`$std::data_structures::special`** | `<bitset>`, `<span>`, `<mdspan>` | `BitSet[N]` (bit-packed `bool`/`$bool`), `Span[T, Extent]`, `Mdspan[T, Rank]` | Stack / Borrowed Fat Slice |
| **`$std::data_structures::alloc`** | `<memory_resource>`, `<functional>` | `DefaultAllocator`, `ArenaAllocator`, `PoolAllocator`, `LessCmp`, `GreaterCmp`, `EqualTo`, `DefaultHash` | `$vmem` slabs |

Memory and tiers: every owning container takes an allocator type parameter `A` (default `DefaultAllocator[T]` = `$vmem_default`, tier `$tier2_dram`). `$vmem` has six canonical tiers (`$tier0_cache` .. `$tier5_storage`; aliases per the conventions alias table). A container's slabs can be moved with `place(tier)` (ASYNC, logical addresses unchanged). Inline storage (`StaticArray`, `BitSet`) lives wherever its owner lives.

**Relationship to the `std::collections` types**: `Vector[T]` here and `Vector[T]` in `std::collections` are the same type re-exported; `OrderedMap` (stable nodes, C++ iterator-invalidation rules) is distinct from `BTreeMap` (cache-efficient, invalidates on mutation); `UnorderedMap` (iterator-invalidation rules of `std::unordered_map`, flat SwissTable) is the library-level name of the engine behind `$dict`/`HashMap`.

---

# 73. SEQUENCE CONTAINERS (`$std::data_structures::seq`)

## 73.1 Dynamic Contiguous Array: `Vector[T, Alloc]` (`<vector>`)
Contiguous heap-backed array with geometric `2x` reallocation (growth factor fixed at 2.0; first allocation 4 elements for `size_of[T]() <= 256 B`, else 1), small-buffer awareness, `$borrow_checker` slice safety, and amortized $O(1)$ tail push. Header is 24 bytes (`data_ptr`, `size_len`, `cap_len`) plus the allocator (zero-sized for `DefaultAllocator`):

```vetra
$class: "Vector"[T, Alloc <- DefaultAllocator[T]] {
    $field: *mut T data_ptr;
    $field: u64 size_len;
    $field: u64 cap_len;
    $field: Alloc allocator;

    # Construction & Capacity
    $fn:"new"() -> Vector[T, Alloc];
    $fn:"with_capacity"(u64 count) -> Vector[T, Alloc];
    $fn:"with_allocator"(Alloc alloc) -> Vector[T, Alloc];
    $fn:"from_fill"(u64 count, T val) -> Vector[T, Alloc];
    $fn:"from_range"[I: Iterator[Item: T]](I it) -> Vector[T, Alloc];        # C++23 from_range
    $fn:"reserve"(u64 new_cap) -> void;                              # ContainerUsageError::ERR_CONTAINER_USAGE_LENGTH_ERROR beyond max_size() ($panic)
    $fn:"try_reserve"(u64 new_cap) -> Result[$void, ContainerUsageError];
    $fn:"reserve_async"(u64 new_cap) -> $handle[Result[$void, ContainerUsageError]];   # ASYNC: required when slabs sit on tier3..tier5
    $fn:"shrink_to_fit"() -> void;
    $fn:"resize"(u64 new_size, T fill_val) -> void;
    $fn:"resize_with"(u64 new_size, $fn() -> T make) -> void;
    $fn:"size"() -> u64;
    $fn:"capacity"() -> u64;
    $fn:"max_size"() -> u64;                                               # (isize::MAX) / size_of[T]
    $fn:"empty"() -> bool;

    # Element Access & Mutators
    $fn:"at"(u64 idx) -> Result[&T, ContainerUsageError];                           # ERR_CONTAINER_USAGE_OUT_OF_RANGE
    $fn:"at_mut"(u64 idx) -> Result[&mut T, ContainerUsageError];
    $fn:"front"() -> Option[&T];
    $fn:"back"() -> Option[&T];
    $fn:"data"() -> *const T;
    $fn:"push_back"(T value) -> void;
    $fn:"emplace_back"(*args) -> &mut T;
    $fn:"pop_back"() -> Option[T];
    $fn:"insert"(u64 pos, T value) -> u64;                           # returns pos; pos > size -> ERR_CONTAINER_USAGE_OUT_OF_RANGE ($panic)
    $fn:"insert_n"(u64 pos, u64 count, T value) -> u64;
    $fn:"insert_range"[I: Iterator[Item: T]](u64 pos, I it) -> u64;  # C++23 insert_range
    $fn:"append_range"[I: Iterator[Item: T]](I it) -> void;          # C++23 append_range
    $fn:"erase"(u64 pos) -> u64;
    $fn:"erase_range"(u64 first, u64 last) -> u64;                   # first > last -> ERR_CONTAINER_USAGE_INVALID_ITERATOR_RANGE ($panic); try_erase_range returns it
    $fn:"try_erase_range"(u64 first, u64 last) -> Result[u64, ContainerUsageError];
    $fn:"swap_remove"(u64 pos) -> T;                                 # O(1), does not preserve order
    $fn:"assign"(u64 count, T value) -> void;
    $fn:"assign_range"[I: Iterator[Item: T]](I it) -> void;
    $fn:"swap"(&mut Vector[T, Alloc] other) -> void;                 # O(1) pointer exchange; allocators must compare equal
    $fn:"clear"() -> void;                                             # drops elements, keeps capacity

    # Iterator & View Interop
    $fn:"begin"() -> ContiguousIter[T];
    $fn:"end"() -> ContiguousIter[T];
    $fn:"rbegin"() -> ReverseIter[ContiguousIter[T]];
    $fn:"rend"() -> ReverseIter[ContiguousIter[T]];
    $fn:"as_span"() -> Span[T, dynamic_extent];
    $fn:"as_bytes"() -> Span[u8, dynamic_extent];                          # only for T: Plain (no padding, no pointers)
    $fn:"place"($vmem_tier tier) -> $handle[Result[$void, ContainerUsageError]]; # ASYNC tier migration
}
```

**`vector<bool>`**: not provided. The C++ proxy-reference specialisation is a known design error; `Vector[bool]` is an ordinary byte-per-element vector, and dense bit storage is `BitSet[N]` (static) or `BitVec` in [`std-data-structures-library.md`](std-data-structures-library.md) (dynamic).

**Semantics**: moving a `Vector` is a three-word copy (the source becomes empty and unusable per ownership rules; no moved-from state exists in `$own` code). Growth moves elements by bitwise relocation when `T` is `Relocatable` (default for every type without a self-referential address), otherwise by move-construct plus drop. If a user `clone`/move panics mid-reallocation the vector keeps its old buffer (strong exception guarantee for `push_back`, `reserve`, `resize`); `insert` in the middle gives the basic guarantee (no leaks, invariants hold, contents unspecified).

## 73.2 Stack / Fixed-Size Sequence: `StaticArray[T, N: u64]` (`<array>`)
Zero-allocation fixed-capacity sequence stored inline on the stack or inside `$struct`s with compile-time bounds visibility:

```vetra
$struct: StaticArray[T, N: u64] {
    $arr[T, N]: elems;

    $fn:"fill"(T val) -> void;
    $fn:"size"() -> u64 { $ret N; }
    $fn:"empty"() -> bool { $ret N == 0; }
    $fn:"at"(u64 idx) -> Result[&T, ContainerUsageError];
    $fn:"front"() -> &T;                                     # compile error for N == 0 (E1000-range const-eval failure)
    $fn:"back"() -> &T;
    $fn:"data"() -> *const T;
    $fn:"swap"(&mut StaticArray[T, N] other) -> void;  # O(N) element-wise
    $fn:"as_span"() -> Span[T, N];
    $fn:"to_array_ref"[M: u64](u64 offset) -> Result[&StaticArray[T, M], ContainerUsageError];   # C++ subspan::as_array analogue
    $fn:"map"[U]($fn(&T) -> U f) -> StaticArray[U, N];
}
```
Equality, ordering (`<=>` lexicographic) and `Hashable` are derived when `T` provides them.

## 73.3 Doubly-Linked & Singly-Linked Lists: `DoublyList[T, Alloc]` (`<list>`) & `ForwardList[T, Alloc]` (`<forward_list>`)
Pointer-stable bidirectional and forward node lists supporting constant-time $O(1)$ mid-list splice without moving active elements. Node = `{prev, next, payload}` (16 B overhead per element; 8 B for `ForwardList`); nodes come from the allocator, so a `PoolAllocator` removes per-node `malloc` cost:

```vetra
$struct: ListNode[T] {
    *mut ListNode[T] prev_ptr;
    *mut ListNode[T] next_ptr;
    T payload;
}

$class: "DoublyList"[T, Alloc <- DefaultAllocator[T]] {
    $field: *mut ListNode[T] head;
    $field: *mut ListNode[T] tail;
    $field: u64 count;

    $fn:"new"() -> DoublyList[T, Alloc];
    $fn:"push_front"(T val) -> void;
    $fn:"push_back"(T val) -> void;
    $fn:"pop_front"() -> Option[T];
    $fn:"pop_back"() -> Option[T];
    $fn:"front"() -> Option[&T];
    $fn:"back"() -> Option[&T];
    $fn:"insert"(BidirIter[T] pos, T val) -> BidirIter[T];      # O(1)
    $fn:"erase"(BidirIter[T] pos) -> BidirIter[T];              # O(1); only the erased iterator is invalidated
    $fn:"splice"(BidirIter[T] pos, &mut DoublyList[T, Alloc] other) -> void;                 # whole list, O(1)
    $fn:"splice_one"(BidirIter[T] pos, &mut DoublyList[T, Alloc] other, BidirIter[T] it) -> void;   # O(1)
    $fn:"splice_range"(BidirIter[T] pos, &mut DoublyList[T, Alloc] other, BidirIter[T] first, BidirIter[T] last) -> void;   # O(1), or O(count) if size tracking is on
    $fn:"merge"(&mut DoublyList[T, Alloc] other) -> void;       # both sorted; stable; O(n + m)
    $fn:"reverse"() -> void;
    $fn:"unique"() -> u64;                                        # removes consecutive duplicates, returns removed count
    $fn:"sort"() -> void;                                         # stable merge sort, O(n log n), no allocation, iterators remain valid
    $fn:"remove"(T value) -> u64;
    $fn:"remove_if"($fn(&T) -> bool pred) -> u64;
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
    $fn:"clear"() -> void;
}

$struct: ForwardNode[T] {
    *mut ForwardNode[T] next_ptr;
    T payload;
}

$class: "ForwardList"[T, Alloc <- DefaultAllocator[T]] {
    $field: *mut ForwardNode[T] before_head;

    $fn:"new"() -> ForwardList[T, Alloc];
    $fn:"push_front"(T val) -> void;
    $fn:"pop_front"() -> Option[T];
    $fn:"front"() -> Option[&T];
    $fn:"insert_after"(ForwardIter[T] pos, T val) -> ForwardIter[T];
    $fn:"erase_after"(ForwardIter[T] pos) -> ForwardIter[T];
    $fn:"splice_after"(ForwardIter[T] pos, &mut ForwardList[T, Alloc] other) -> void;
    $fn:"reverse"() -> void;
    $fn:"sort"() -> void;
    $fn:"remove_if"($fn(&T) -> bool pred) -> u64;
    $fn:"empty"() -> bool;
}
```
`ForwardList` deliberately has no `size()` (C++ parity; counting is `O(n)` via `iter().count()`).

## 73.4 Segmented Double-Ended Queue: `ChunkedDeque[T, Alloc]` (`<deque>`)
Fixed 64-byte/page block directory offering pointer stability on head/tail growth alongside $O(1)$ indexed random access (block size `max(1, 512 / size_of[T]())` elements; the directory is a growable ring of block pointers):

```vetra
$class: "ChunkedDeque"[T, Alloc <- DefaultAllocator[T]] {
    $field: *mut *mut T block_map;
    $field: u64 map_capacity;
    $field: u64 start_offset;
    $field: u64 total_size;

    $fn:"new"() -> ChunkedDeque[T, Alloc];
    $fn:"push_front"(T val) -> void;
    $fn:"push_back"(T val) -> void;
    $fn:"pop_front"() -> Option[T];
    $fn:"pop_back"() -> Option[T];
    $fn:"front"() -> Option[&T];
    $fn:"back"() -> Option[&T];
    $fn:"at"(u64 idx) -> Result[&T, ContainerUsageError];
    $fn:"insert"(u64 pos, T val) -> u64;                # O(min(pos, n - pos)); invalidates all iterators and references
    $fn:"erase"(u64 pos) -> u64;
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
    $fn:"clear"() -> void;
    $fn:"shrink_to_fit"() -> void;                         # releases empty blocks
}
```

---

# 74. ORDERED ASSOCIATIVE CONTAINERS (`$std::data_structures::ordered` — `<map>`, `<set>`)

Balanced tree-backed containers preserving strict weak ordering (`LessCmp[K]` by default) with logarithmic $O(\log N)$ bounds, lower/upper range queries, and bidirectional iteration. Implementation: red-black tree with intrusive nodes `{parent, left, right, color_bit packed in parent pointer, payload}` (24 B overhead + payload; node address never changes, which is what gives C++ pointer/iterator stability). Rebalancing performs at most 2 rotations on insert and 3 on erase.

| Container | Uniqueness | Value Type | Core Methods |
| :--- | :---: | :--- | :--- |
| **`OrderedMap[K, V, Cmp, A]`** | Unique Keys | `(const K, V)` | `insert`, `insert_or_assign`, `try_emplace`, `emplace_hint`, `find`, `lower_bound`, `upper_bound`, `equal_range`, `erase`, `extract`, `contains`, `merge`, `first_key_value`, `last_key_value`, `pop_first`, `pop_last` |
| **`OrderedMultiMap[K, V, Cmp, A]`** | Duplicate Keys Allowed | `(const K, V)` | `emplace`, `equal_range`, `count`, `lower_bound`, `upper_bound`, `erase`, `extract` |
| **`OrderedSet[T, Cmp, A]`** | Unique Keys | `const T` | `insert`, `emplace`, `find`, `contains`, `lower_bound`, `upper_bound`, `erase`, `extract`, `merge` |
| **`OrderedMultiSet[T, Cmp, A]`** | Duplicate Keys Allowed | `const T` | `insert`, `count`, `equal_range`, `lower_bound`, `upper_bound`, `erase` |

```vetra
$enum: RbColor : uint8 {
    Red   = 0,
    Black = 1
}

$struct: NodeHandle[K, V] { *mut void node; }                    # owning, detached node: C++17 node_type

$class: "OrderedMap"[K, V, Cmp <- LessCmp[K], Alloc <- DefaultAllocator[(K, V)]] {
    $field: *void root_node;
    $field: u64 node_count;
    $field: Cmp comparator;

    $fn:"new"() -> OrderedMap[K, V, Cmp, Alloc];
    $fn:"with_comparator"(Cmp cmp) -> OrderedMap[K, V, Cmp, Alloc];
    $fn:"insert"(K key, V value) -> (BidirIter[(K, V)], bool);              # bool: inserted; existing mapping left untouched
    $fn:"insert_or_assign"(K key, V value) -> (BidirIter[(K, V)], bool);
    $fn:"try_emplace"(K key, *args) -> (BidirIter[(K, V)], bool);           # args evaluated only if inserted
    $fn:"emplace_hint"(BidirIter[(K, V)] hint, K key, V value) -> BidirIter[(K, V)];   # amortised O(1) when hint is correct
    $fn:"find"(&K key) -> Option[&V];
    $fn:"find_mut"(&K key) -> Option[&mut V];
    $fn:"find_by"[Q](&Q key) -> Option[&V];                  # heterogeneous lookup when Cmp is transparent (Section 79.3)
    $fn:"contains"(&K key) -> bool;
    $fn:"count"(&K key) -> u64;                              # 0 or 1
    $fn:"lower_bound"(&K key) -> BidirIter[(K, V)];
    $fn:"upper_bound"(&K key) -> BidirIter[(K, V)];
    $fn:"equal_range"(&K key) -> (BidirIter[(K, V)], BidirIter[(K, V)]);
    $fn:"erase"(&K key) -> u64;
    $fn:"erase_iter"(BidirIter[(K, V)] it) -> BidirIter[(K, V)];           # amortised O(1)
    $fn:"extract"(&K key) -> Option[NodeHandle[K, V]];                      # detach without moving: key may be mutated via NodeHandle::key_mut
    $fn:"insert_node"(NodeHandle[K, V] nh) -> (BidirIter[(K, V)], bool);
    $fn:"merge"(&mut OrderedMap[K, V, Cmp, Alloc] source) -> void;          # moves non-conflicting nodes, no allocation
    $fn:"first_key_value"() -> Option[(&K, &V)];
    $fn:"last_key_value"() -> Option[(&K, &V)];
    $fn:"pop_first"() -> Option[(K, V)];
    $fn:"pop_last"() -> Option[(K, V)];
    $fn:"extract_if"($fn(&K, &mut V) -> bool pred) -> $list[(K, V)];
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
    $fn:"clear"() -> void;
    $fn:"swap"(&mut OrderedMap[K, V, Cmp, Alloc] other) -> void;           # O(1)
}

$class: "OrderedSet"[T, Cmp <- LessCmp[T], Alloc <- DefaultAllocator[T]] {
    $field: *void root_node;
    $field: u64 node_count;

    $fn:"new"() -> OrderedSet[T, Cmp, Alloc];
    $fn:"insert"(T key) -> (BidirIter[T], bool);
    $fn:"contains"(&T key) -> bool;
    $fn:"find"(&T key) -> Option[&T];
    $fn:"lower_bound"(&T key) -> BidirIter[T];
    $fn:"upper_bound"(&T key) -> BidirIter[T];
    $fn:"equal_range"(&T key) -> (BidirIter[T], BidirIter[T]);
    $fn:"erase"(&T key) -> u64;
    $fn:"extract"(&T key) -> Option[NodeHandle[T, $void]];
    $fn:"merge"(&mut OrderedSet[T, Cmp, Alloc] source) -> void;
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
}

$class: "OrderedMultiMap"[K, V, Cmp <- LessCmp[K], Alloc <- DefaultAllocator[(K, V)]] {
    $fn:"insert"(K key, V value) -> BidirIter[(K, V)];          # always inserts, after existing equal keys (stable)
    $fn:"equal_range"(&K key) -> (BidirIter[(K, V)], BidirIter[(K, V)]);
    $fn:"count"(&K key) -> u64;                                     # O(log n + count)
    $fn:"erase"(&K key) -> u64;                                 # removes all equal keys
}
$class: "OrderedMultiSet"[T, Cmp <- LessCmp[T], Alloc <- DefaultAllocator[T]] {
    $fn:"insert"(T key) -> BidirIter[T];
    $fn:"count"(&T key) -> u64;
    $fn:"equal_range"(&T key) -> (BidirIter[T], BidirIter[T]);
    $fn:"erase"(&T key) -> u64;
}
```

**Comparator contract**: `Cmp` must be a strict weak ordering. A violating comparator is a logic error that is memory-safe (no out-of-bounds, no double drop); lookups may then miss and the debug profile reports `ERR_ITER_BAD_COMPARATOR` (see the iterators doc). Float keys require `total_cmp` (`LessCmp[OrderedFloat[f64]]`); `f64` itself is not `Comparable`. **Key mutation**: keys are immutable through iterators (`const K`); only `extract` plus `NodeHandle::key_mut` allows changing a key without reallocation.

---

# 75. UNORDERED ASSOCIATIVE CONTAINERS (`$std::data_structures::unordered`)

High-throughput SIMD-probed SwissTable containers implementing `<unordered_map>` and `<unordered_set>` with average $O(1)$ lookup, configurable `max_load_factor` (default `0.875`), and bucket inspection interfaces. A "bucket" is a 16-slot control group; `bucket_count()` is a power of two times 16 (not a chain count as in libstdc++), and the bucket interface (`bucket`, `bucket_size`) exists for source parity and returns group indices. Hashing defaults to `DefaultHash[K]` = SipHash-1-3 with a per-table random key ([`std-hash-library.md`](std-hash-library.md) `DefaultBuildHasher`): iteration order is therefore unspecified and differs between runs, as in Rust and Python 3.3+ for `str` keys.

```vetra
$class: "UnorderedMap"[K: Hashable + Equatable, V, HashFn <- DefaultHash[K], Eq <- EqualTo[K], Alloc <- DefaultAllocator[(K, V)]] {
    $field: $buf[SwissTableControlByte] ctrl_bytes;
    $field: $buf[(K, V)] slots;
    $field: u64 bucket_cnt;
    $field: u64 elem_cnt;
    $field: f32 max_load;

    $fn:"new"() -> UnorderedMap[K, V, HashFn, Eq, Alloc];
    $fn:"with_buckets"(u64 n) -> UnorderedMap[K, V, HashFn, Eq, Alloc];
    $fn:"with_hasher"(HashFn h) -> UnorderedMap[K, V, HashFn, Eq, Alloc];
    $fn:"insert"(K key, V value) -> (ForwardIter[(K, V)], bool);
    $fn:"insert_or_assign"(K key, V value) -> (ForwardIter[(K, V)], bool);
    $fn:"try_emplace"(K key, *args) -> (ForwardIter[(K, V)], bool);
    $fn:"find"(&K key) -> Option[&V];
    $fn:"find_mut"(&K key) -> Option[&mut V];
    $fn:"find_by"[Q](&Q key) -> Option[&V];                  # heterogeneous lookup (transparent hasher + eq)
    $fn:"contains"(&K key) -> bool;
    $fn:"count"(&K key) -> u64;
    $fn:"erase"(&K key) -> u64;
    $fn:"extract"(&K key) -> Option[(K, V)];
    $fn:"merge"(&mut UnorderedMap[K, V, HashFn, Eq, Alloc] source) -> void;
    $fn:"reserve"(u64 count) -> void;
    $fn:"reserve_async"(u64 count) -> $handle[Result[$void, ContainerUsageError]];     # ASYNC for far-tier tables
    $fn:"rehash"(u64 count) -> void;
    $fn:"load_factor"() -> f32;
    $fn:"max_load_factor"() -> f32;
    $fn:"set_max_load_factor"(f32 ml) -> void;                              # 0.1..=0.95 else ERR_CONTAINER_USAGE_INVALID_ARGUMENT
    $fn:"bucket_count"() -> u64;
    $fn:"bucket"(&K key) -> u64;
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
    $fn:"clear"() -> void;                                                    # keeps capacity
}

$class: "UnorderedMultiMap"[K: Hashable + Equatable, V] {
    $fn:"insert"(K key, V value) -> ForwardIter[(K, V)];
    $fn:"equal_range"(&K key) -> (ForwardIter[(K, V)], ForwardIter[(K, V)]);    # equal keys are contiguous in iteration
    $fn:"count"(&K key) -> u64;
    $fn:"erase"(&K key) -> u64;
}

$class: "UnorderedSet"[T: Hashable + Equatable] {
    $fn:"insert"(T key) -> (ForwardIter[T], bool);
    $fn:"contains"(&T key) -> bool;
    $fn:"erase"(&T key) -> u64;
    $fn:"rehash"(u64 count) -> void;
    $fn:"reserve"(u64 count) -> void;
    $fn:"union_with"(&UnorderedSet[T] other) -> UnorderedSet[T];
    $fn:"intersection"(&UnorderedSet[T] other) -> UnorderedSet[T];
    $fn:"difference"(&UnorderedSet[T] other) -> UnorderedSet[T];
    $fn:"is_subset"(&UnorderedSet[T] other) -> bool;
}

$class: "UnorderedMultiSet"[T: Hashable + Equatable] {
    $fn:"insert"(T key) -> ForwardIter[T];
    $fn:"count"(&T key) -> u64;
}

$class: "UnorderedNodeMap"[K: Hashable + Equatable, V] {      # reference/pointer-stable alternative (node-based: libstdc++/MSVC behaviour)
    $fn:"insert"(K key, V value) -> (ForwardIter[(K, V)], bool);
    $fn:"find"(&K key) -> Option[&V];
    $fn:"erase"(&K key) -> u64;
}
```

`UnorderedNodeMap` allocates one node per element (16 B overhead plus allocation) and guarantees that references to elements survive rehash; use it only when pointer stability is a contract (intrusive indexes, `Span`s into values). Insertion into a flat `UnorderedMap` may rehash: at load factor `> max_load` the table doubles, `O(n)` for that call, amortised `O(1)`; a rehash invalidates all iterators, references and pointers.

---

# 76. FLAT ASSOCIATIVE CONTAINERS (`$std::data_structures::flat` — `<flat_map>`, `<flat_set>`)

Sorted-vector associative containers (C++23 `std::flat_map` / `flat_set`): keys and values in two contiguous `Vector`s (`FlatOrderedMap`) or one (`FlatOrderedSet`). Lookup `O(log n)` with excellent cache behaviour; insert/erase `O(n)` (memmove); iterators and references are invalidated by any mutation. Ideal for small, read-mostly tables and for `from_sorted_unique` bulk loads.

```vetra
$class: "FlatOrderedMap"[K, V, Cmp <- LessCmp[K], Alloc <- DefaultAllocator[K]] {
    $fn:"new"() -> FlatOrderedMap[K, V, Cmp, Alloc];
    $fn:"from_sorted_unique"($list[K] keys, $list[V] values) -> Result[FlatOrderedMap[K, V, Cmp, Alloc], ContainerUsageError];   # ERR_CONTAINER_USAGE_INVALID_ARGUMENT on unsorted/dup
    $fn:"insert"(K key, V value) -> (u64, bool);
    $fn:"find"(&K key) -> Option[&V];
    $fn:"lower_bound"(&K key) -> u64;                       # index
    $fn:"erase"(&K key) -> u64;
    $fn:"keys"() -> Span[K, dynamic_extent];
    $fn:"values"() -> Span[V, dynamic_extent];
    $fn:"extract"() -> ($list[K], $list[V]);              # moves the containers out (C++23 extract())
    $fn:"replace"($list[K] keys, $list[V] values) -> Result[$void, ContainerUsageError];
}
$class: "FlatOrderedSet"[T, Cmp <- LessCmp[T], Alloc <- DefaultAllocator[T]] {
    $fn:"new"() -> FlatOrderedSet[T, Cmp, Alloc];
    $fn:"from_sorted_unique"($list[T] items) -> Result[FlatOrderedSet[T, Cmp, Alloc], ContainerUsageError];
    $fn:"insert"(T key) -> (u64, bool);
    $fn:"contains"(&T key) -> bool;
    $fn:"erase"(&T key) -> u64;
}
```
Not provided: `flat_multimap`/`flat_multiset` aliases are available as `FlatOrderedMap::new_multi()` constructors (duplicate keys allowed, insertion after the equal range).

---

# 77. CONTAINER ADAPTORS (`$std::data_structures::adaptor` — `<stack>`, `<queue>`)

Policy-restricted wrappers layered atop sequence containers (`ChunkedDeque`, `Vector`, `DoublyList`) enforcing LIFO, FIFO, or Heap Priority order. The wrapped container is public through `inner()`/`into_inner()` for bulk inspection (C++ exposes it only through inheritance hacks):

```vetra
# LIFO Stack Adaptor (<stack>)
$class: "StackAdaptor"[T, Container <- ChunkedDeque[T]] {
    $field: Container c;

    $fn:"new"() -> StackAdaptor[T, Container];
    $fn:"from_container"(Container c) -> StackAdaptor[T, Container];
    $fn:"push"(T value) -> void;
    $fn:"pop"() -> Option[T];
    $fn:"try_pop"() -> Result[T, ContainerUsageError];                # ERR_CONTAINER_USAGE_EMPTY_ADAPTOR_POP
    $fn:"top"() -> Option[&T];
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
    $fn:"swap"(&mut StackAdaptor[T, Container] other) -> void;
}

# FIFO Queue Adaptor (<queue>)
$class: "FifoQueue"[T, Container <- ChunkedDeque[T]] {
    $field: Container c;

    $fn:"new"() -> FifoQueue[T, Container];
    $fn:"push"(T value) -> void;
    $fn:"pop"() -> Option[T];
    $fn:"try_pop"() -> Result[T, ContainerUsageError];                # ERR_CONTAINER_USAGE_EMPTY_ADAPTOR_POP
    $fn:"front"() -> Option[&T];
    $fn:"back"() -> Option[&T];
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
}

# Binary Heap Priority Queue (<queue>::priority_queue)
$class: "PriorityQueue"[T, Container <- Vector[T], Cmp <- LessCmp[T]] {
    $field: Container c;
    $field: Cmp comp;

    $fn:"new"() -> PriorityQueue[T, Container, Cmp];                # max-heap for LessCmp (C++ default); use GreaterCmp for a min-heap
    $fn:"from_vec"(Container items) -> PriorityQueue[T, Container, Cmp];     # O(n) bottom-up heapify (Floyd)
    $fn:"push"(T value) -> void;                         # O(log n) sift-up
    $fn:"pop"() -> Option[T];                              # O(log n) sift-down (Floyd hole technique: ~log n comparisons)
    $fn:"try_pop"() -> Result[T, ContainerUsageError];
    $fn:"top"() -> Option[&T];
    $fn:"peek_mut"() -> Option[PeekMut[T, Container, Cmp]];        # guard: re-sifts on drop
    $fn:"into_sorted_vec"() -> Container;                       # ascending, O(n log n) heapsort
    $fn:"append"(&mut PriorityQueue[T, Container, Cmp] other) -> void;
    $fn:"size"() -> u64;
    $fn:"empty"() -> bool;
}
```
`PriorityQueue` is **not stable** (equal-priority items pop in unspecified order); pair the priority with a monotone sequence number if FIFO tie-breaking is needed. Adaptors over `FlatOrderedSet`-style `flat_*` containers are not adaptors in Vetra: they are the types of Section 76.

---

# 78. BITSET, SPAN & MULTIDIMENSIONAL VIEW (`$std::data_structures::special`)

## 78.1 Dense Boolean Bit Vector: `BitSet[N: u64]` (`<bitset>`)
Compresses `N` boolean values (`bool`/`$bool`) at **1 bit per element** (`ceil(N / 64)` `u64` words) with hardware `POPCNT`, `TZCNT`, and AVX-512 bitwise ops. Bits above `N` in the last word are always zero (invariant maintained by every mutator):

```vetra
$struct: BitSet[N: u64] {
    $arr[u64, ((N + 63) // 64)]: words;

    $fn:"new"() -> BitSet[N];
    $fn:"from_u64"(u64 mask) -> BitSet[N];
    $fn:"from_string"(&str s, char8 zero_ch <- '0', char8 one_ch <- '1') -> Result[BitSet[N], ContainerUsageError];   # ERR_CONTAINER_USAGE_INVALID_ARGUMENT (bad char / length > N)
    $fn:"test"(u64 pos) -> Result[bool, ContainerUsageError];           # ERR_CONTAINER_USAGE_OUT_OF_RANGE for pos >= N
    $fn:"get"(u64 pos) -> bool;                              # unchecked in release, debug assert
    $fn:"all"() -> bool;
    $fn:"any"() -> bool;
    $fn:"none"() -> bool;
    $fn:"count"() -> u64;                # Hardware POPCNT sum of true bits
    $fn:"size"() -> u64 { $ret N; }
    $fn:"set"(u64 pos, bool value <- true) -> &$cslf;
    $fn:"reset"(u64 pos) -> &$cslf;
    $fn:"reset_all"() -> &$cslf;
    $fn:"flip"(u64 pos) -> &$cslf;
    $fn:"flip_all"() -> &$cslf;
    $fn:"and_with"(&BitSet[N] o) -> &$cslf;      # operators & | ^ ~ << >> are overloaded: `a & b`, `a << 3`
    $fn:"or_with"(&BitSet[N] o) -> &$cslf;
    $fn:"xor_with"(&BitSet[N] o) -> &$cslf;
    $fn:"shift_left"(u64 n) -> &$cslf;
    $fn:"shift_right"(u64 n) -> &$cslf;
    $fn:"find_first"() -> Option[u64];                         # TZCNT scan, like libstdc++ _Find_first
    $fn:"find_next"(u64 pos) -> Option[u64];                 # first set bit > pos
    $fn:"iter_ones"() -> BitIter;
    $fn:"to_u64"() -> Result[u64, ContainerUsageError];                   # ERR_CONTAINER_USAGE_BITSET_OVERFLOW if N > 64 and a bit >= 64 is set
    $fn:"to_string"(char8 zero_ch <- '0', char8 one_ch <- '1') -> string;      # MSB first
}
```

## 78.2 Non-Owning Contiguous Borrow View: `Span[T, Extent: u64 <- dynamic_extent]` (`<span>`)
Zero-allocation `{ ptr, len }` slice validated statically by `$borrow_checker` (static-extent spans are a bare pointer):

```vetra
$const: u64 dynamic_extent <- 0xFFFFFFFF_FFFFFFFF;

$struct: Span[T, Extent: u64 <- dynamic_extent] {
    $field: *const T data_ptr;
    $field: u64 elem_count;

    $fn:"size"() -> u64;
    $fn:"size_bytes"() -> u64;
    $fn:"empty"() -> bool;
    $fn:"front"() -> Option[&T];
    $fn:"back"() -> Option[&T];
    $fn:"at"(u64 idx) -> Result[&T, ContainerUsageError];
    $fn:"first"(u64 count) -> Span[T, dynamic_extent];
    $fn:"last"(u64 count) -> Span[T, dynamic_extent];
    $fn:"subspan"(u64 offset, u64 count <- dynamic_extent) -> Result[Span[T, dynamic_extent], ContainerUsageError];   # ERR_CONTAINER_USAGE_OUT_OF_RANGE
    $fn:"as_bytes"() -> Span[u8, dynamic_extent];              # T: Plain
    $fn:"as_writable_bytes"() -> Span[u8, dynamic_extent];
    $fn:"iter"() -> ContiguousIter[T];
}
```
A `Span` is `Copy`; lifetime is tied to the owner by the borrow checker (a `Vector` cannot be resized while a `Span` into it is live: `E0502`).

## 78.3 `Mdspan[T, Rank]` (`<mdspan>`)
Multidimensional non-owning view with a layout policy (`LayoutRight` = row-major default, `LayoutLeft` = column-major, `LayoutStride`): `Mdspan[T, 2]::new(&data, [rows, cols])`, `at([i, j])`, `extent(k)`, `stride(k)`, `submdspan`. It is the same view type that `$mat`/`$tensor` expose as `as_mdspan()` ([`containers-vector,matrix,tensor-and-polynomials.md`](../../conventions/containers-vector,matrix,tensor-and-polynomials.md)); out-of-range indices return `ERR_CONTAINER_USAGE_OUT_OF_RANGE`.

---

# 79. ALLOCATORS, COMPARATORS & HASHERS (`$std::data_structures::alloc`)

## 79.1 Allocator model
`Alloc[T]` is a trait `{ $fn:"allocate"(u64 n) -> Result[*mut T, CollectionError]; $fn:"deallocate"(*mut T p, u64 n) -> void; $fn:"is_equal"(&Self other) -> bool; }`. `DefaultAllocator[T]` is the zero-sized `$vmem_default` (tier `$tier2_dram`) adaptor. `ArenaAllocator` (bump, frees everything at once) and `PoolAllocator[T]` (fixed-size free list, `O(1)` allocate/deallocate) cover the C++ `pmr::monotonic_buffer_resource` / `pool_resource` use cases. Allocator propagation follows the rule: allocators propagate on move, never on copy-assign/swap; two containers with unequal allocators cannot be swapped/spliced/merged in `O(1)` (`ERR_CONTAINER_USAGE_ALLOCATOR_MISMATCH` for `try_*` forms).

## 79.2 Comparators and equality
`LessCmp[T]`, `GreaterCmp[T]`, `EqualTo[T]`, `Reverse[Cmp]`; `Cmp` is any `$fn(&T, &T) -> bool` strict weak order or a type implementing `Comparator[T]`. `TotalCmp` orders floats by `total_cmp` (`-NaN < -inf < ... -0 < +0 < ... < inf < +NaN`).

## 79.3 Transparent (heterogeneous) lookup
A comparator or hasher marked `$transparent` makes `find_by[Q]` / `contains_by[Q]` accept a borrowed key type `Q` without constructing a `K` (e.g. look up `OrderedMap[string, V]` by `&str`, avoiding a heap allocation). Requirement: `Q: Comparable[K]` (ordered) or `Q: Hashable + Equatable[K]` with hash equality `hash(Q) == hash(K)` for equal values; a violation is a logic error (lookup misses), not memory-unsafe.

---

# 80. FORMAL STATE MACHINE: STL ITERATOR INVALIDATION & REALLOCATION ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.
- The FSM is the debug-profile model behind the iterator-epoch check: each container carries an `iter_epoch: u64` bumped on every invalidating operation; iterators copy the epoch at creation and compare on use (`ERR_ITER_INVALIDATED`, see the iterators doc). It costs one load and compare in `dev`, nothing in `release`.

```vetra
$struct: $state_container_empty          { $id: 0; $name: "STL_CONTAINER_EMPTY"; }
$struct: $state_container_populated      { $id: 1; $name: "STL_CONTAINER_POPULATED"; $iter_epoch: uint64; }
$struct: $state_container_reallocating   { $id: 2; $name: "STL_CAPACITY_REALLOCATING"; }
$struct: $state_container_it_invalidated { $id: 3; $name: "STL_ITERATORS_INVALIDATED"; }
$struct: $state_container_moved_from     { $id: 4; $name: "STL_MOVED_FROM_EMPTY"; }
$struct: $state_container_span_borrowed  { $id: 5; $name: "STL_SPAN_BORROW_LOCKED"; }

$stmac: ($name <- "container_iterator_invalidation_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_container_empty;

    $transition: ($from <- &$state_container_empty, $to <- &$state_container_populated, $guard <- (elem_inserted == true)) {
        $current_state <- &$state_container_populated;
    }
    $transition: ($from <- &$state_container_populated, $to <- &$state_container_reallocating, $guard <- (size_eq_capacity == true)) {
        $current_state <- &$state_container_reallocating;
    }
    $transition: ($from <- &$state_container_reallocating, $to <- &$state_container_it_invalidated, $guard <- (contig_ptr_changed == true)) {
        $current_state <- &$state_container_it_invalidated;
    }
    $transition: ($from <- &$state_container_it_invalidated, $to <- &$state_container_populated, $guard <- (epoch_bumped == true)) {
        $current_state <- &$state_container_populated;
    }
    $transition: ($from <- &$state_container_populated, $to <- &$state_container_moved_from, $guard <- (ownership_moved == true)) {
        $current_state <- &$state_container_moved_from;
    }
    $transition: ($from <- &$state_container_populated, $to <- &$state_container_span_borrowed, $guard <- (as_span_borrowed == true)) {
        $current_state <- &$state_container_span_borrowed;
    }
}
```

---

# 81. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $const: { dynamic_extent },
    $enum:  { RbColor, ContainerUsageError },
    $struct: { StaticArray, BitSet, Span, Mdspan, NodeHandle, ListNode, ForwardNode, $state_container_empty, $state_container_populated, $state_container_reallocating, $state_container_it_invalidated, $state_container_moved_from, $state_container_span_borrowed },
    $obj:   { Vector, DoublyList, ForwardList, ChunkedDeque, OrderedMap, OrderedMultiMap, OrderedSet, OrderedMultiSet, UnorderedMap, UnorderedMultiMap, UnorderedSet, UnorderedMultiSet, UnorderedNodeMap, FlatOrderedMap, FlatOrderedSet, StackAdaptor, FifoQueue, PriorityQueue, ArenaAllocator, PoolAllocator, DefaultAllocator },
    $trait: { Alloc, Comparator },
    $stmac: { container_iterator_invalidation_fsm }
}
```

---

# 82. EXTENDED API REFERENCE: COMPLEXITY, INVALIDATION, ERRORS & THREAD-SAFETY

## 82.1 Complexity summary

| Operation | `Vector` | `ChunkedDeque` | `DoublyList` | `OrderedMap` | `UnorderedMap` | `FlatOrderedMap` |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: |
| index / `at` | O(1) | O(1) | O(n) | - | - | O(1) by position |
| push/pop back | O(1) amort. | O(1) | O(1) | - | - | - |
| push/pop front | O(n) | O(1) | O(1) | - | - | - |
| insert at middle | O(n) | O(min(i, n-i)) | O(1) given iterator | O(log n) | - | O(n) |
| find by key | O(n) | O(n) | O(n) | O(log n) | O(1) avg | O(log n) |
| iterate | O(n) contiguous | O(n) | O(n) pointer chase | O(n) in order | O(capacity/16 + n) | O(n) contiguous |
| memory / element | 0 B | ~0 B + block slack | 16 B | 24 B + alloc | ~1 B ctrl + load slack | 0 B |

## 82.2 Iterator & Reference Invalidation Matrix

| Container | On Insert / Push (no rehash/realloc) | On Realloc / Rehash | On Erase | Pointer Stability? |
| :--- | :--- | :--- | :--- | :---: |
| `Vector[T]` | Iterators `>= pos` invalidated | All iterators & refs invalidated | Iterators `>= pos` invalidated | No |
| `StaticArray[T, N]` | Never reallocates | n/a | n/a | Yes |
| `DoublyList[T]` / `ForwardList[T]` | None invalidated | n/a | Only erased element | Yes |
| `ChunkedDeque[T]` | End push: iterators invalidated, **refs valid**; middle insert invalidates all | n/a | End erase: only erased; middle erase invalidates all | Yes (ends) |
| `OrderedMap` / `OrderedSet` (+multi) | None invalidated | n/a | Only erased element | Yes |
| `UnorderedMap` / `UnorderedSet` | None invalidated (no growth) | All iterators invalidated (**refs invalidated on flat SwissTable**) | Only erased element | No (flat) |
| `UnorderedNodeMap` | None invalidated | iterators invalidated, **refs valid** | Only erased element | Yes |
| `FlatOrderedMap` / `Set` | All at/after pos | all | All at/after pos | No |

## 82.3 Edge Cases & the `ContainerUsageError` enum

The legacy ordinals `ERR_CONTAINER_USAGE_001`..`ERR_CONTAINER_USAGE_006` are named variants of one registered enum (ordinals are names only, error doc 8.9):

```vetra
@error_band("E14080..E14099")
$enum: ContainerUsageError : u16 {
    ERR_CONTAINER_USAGE_OUT_OF_RANGE            = 14080,   # legacy ERR_CONTAINER_USAGE_001
    ERR_CONTAINER_USAGE_LENGTH_ERROR            = 14081,   # legacy ERR_CONTAINER_USAGE_002
    ERR_CONTAINER_USAGE_BITSET_OVERFLOW         = 14082,   # legacy ERR_CONTAINER_USAGE_003
    ERR_CONTAINER_USAGE_INVALID_ITERATOR_RANGE  = 14083,   # legacy ERR_CONTAINER_USAGE_004
    ERR_CONTAINER_USAGE_ALLOCATOR_MISMATCH      = 14084,   # legacy ERR_CONTAINER_USAGE_005
    ERR_CONTAINER_USAGE_EMPTY_ADAPTOR_POP       = 14085,   # legacy ERR_CONTAINER_USAGE_006
    ERR_CONTAINER_USAGE_INVALID_ARGUMENT        = 14086    # bad load factor, bitset string char, unsorted from_sorted_unique, rank mismatch
}
```

| Legacy | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_CONTAINER_USAGE_001` | `ERR_CONTAINER_USAGE_OUT_OF_RANGE` | `at(idx)`, `Span.subspan`, `BitSet.test`, `Mdspan.at` beyond bounds |
| `ERR_CONTAINER_USAGE_002` | `ERR_CONTAINER_USAGE_LENGTH_ERROR` | `reserve()` / `resize()` exceeds `max_size()` |
| `ERR_CONTAINER_USAGE_003` | `ERR_CONTAINER_USAGE_BITSET_OVERFLOW` | `BitSet[N].to_u64()` called with high bits set (`>= 64`) |
| `ERR_CONTAINER_USAGE_004` | `ERR_CONTAINER_USAGE_INVALID_ITERATOR_RANGE` | `erase_range(first, last)` with `first > last` or foreign iterator |
| `ERR_CONTAINER_USAGE_005` | `ERR_CONTAINER_USAGE_ALLOCATOR_MISMATCH` | `DoublyList.splice` / `merge` with unequal stateful allocators |
| `ERR_CONTAINER_USAGE_006` | `ERR_CONTAINER_USAGE_EMPTY_ADAPTOR_POP` | `try_pop` on empty `StackAdaptor` / `FifoQueue` / `PriorityQueue` |

- **`BitSet[N].to_u64()`**: returns `Err(ERR_CONTAINER_USAGE_BITSET_OVERFLOW)` if `N > 64` and any bit at index `>= 64` is `1`.
- **`Span[T, Extent]`**: `at(idx)` and `subspan(offset, count)` validate `offset <= size()` and `offset + count <= size()` (`ERR_CONTAINER_USAGE_OUT_OF_RANGE` on OOB); `$borrow_checker` statically forbids mutating the owning `Vector` while a `Span` borrow is live.
- **`DoublyList.splice`**: `O(1)` pointer relink when `$cslf` and `other` share an equal allocator (`is_equal == true`); falls back to element-wise move or `ERR_CONTAINER_USAGE_ALLOCATOR_MISMATCH` (`try_splice`) if allocators differ.
- **Allocation failure** in infallible forms follows the process OOM policy (error doc 2.8: `$panic` with `CollectionError::ERR_COLL_ALLOC`); `try_reserve`/`try_*` forms return it as `Err`.
- **Zero-sized `T`**: `Vector[()]` never allocates; `capacity()` is `u64::MAX`; `StaticArray[(), N]` has size 0.

## 82.4 Thread-Safety, Parity & Test Guidance

- **Thread-safety**: all `$std::data_structures` containers are `Send` (when `T`/`K`/`V`/`Alloc` are `Send`) and `Sync` for shared read-only operations; concurrent mutation requires external synchronization. Lock-free alternatives live in [`std-data-structures-library.md`](std-data-structures-library.md) (`ConcurrentHashMap`, `RingBuffer`).
- **Determinism**: ordered containers iterate in key order (deterministic); `UnorderedMap`/`Set` iteration order is unspecified and randomised per table unless built with `with_hasher(DefaultBuildHasher::with_key(k0, k1))` (reproducible tests).

---

# 83. WORKED EXAMPLES

## 83.1 Basic usage
```vetra
at $env:$path::$default <- "std.data_structures" get { "Vector", "UnorderedMap", "BitSet", "Span", "PriorityQueue" }

$fn:"container_usage_demo"() -> void {
    $var: Vector[i32] nums <- Vector[i32].with_capacity(64);
    nums.push_back(42);
    nums.push_back(7);

    $var: Span[i32] view <- nums.as_span();
    $var: BitSet[128] feature_flags <- BitSet[128].new();
    feature_flags.set(3, true);
    feature_flags.set(17, true);
    $var: u64 enabled_cnt <- feature_flags.count();  # 2

    $var: UnorderedMap[string, u32] routes <- UnorderedMap[string, u32].new();
    routes.insert("/health", 200);
}
```

## 83.2 O(1) LRU cache: `UnorderedMap` index over a `DoublyList` with `splice`
```vetra
at $env:$path::$default <- "std.data_structures" get { "DoublyList", "UnorderedMap", "ContainerUsageError" }

$struct: LruCache[K: Hashable + Equatable + Clone, V] {
    DoublyList[(K, V)] order;                       # front = most recent
    UnorderedMap[K, BidirIter[(K, V)]] index;       # list iterators stay valid across splice (pointer-stable nodes)
    u64 cap;
}

$fn:"lru_get"[K: Hashable + Equatable + Clone, V](&mut LruCache[K, V] c, &K key) -> Option[&V] {
    $match: (c.index.find(key)) {
        Some(it) => {
            c.order.splice_one(c.order.begin(), &mut c.order, *it);    # same-list splice: O(1) move to front
            $ret Some(&c.order.front().unwrap().1);
        },
        None => { $ret None; }
    }
}

$fn:"lru_put"[K: Hashable + Equatable + Clone, V](&mut LruCache[K, V] c, K key, V val) -> void {
    $if (c.index.contains(&key)) { c.index.erase(&key); }      # simplified: erase stale list node via stored iterator in real code
    c.order.push_front((key.clone(), val));
    c.index.insert(key, c.order.begin());
    $if (c.order.size() > c.cap) {
        $var: (K, V) old <- c.order.pop_back().unwrap();
        c.index.erase(&old.0);
    }
}
```

## 83.3 Interval lookup with `OrderedMap.lower_bound`
```vetra
at $env:$path::$default <- "std.data_structures" get { "OrderedMap" }

# Non-overlapping [start, end) intervals keyed by start; returns the owner of `point`.
$fn:"owner_of"(&OrderedMap[u64, (u64, u32)] ivs, u64 point) -> Option[u32] {
    $var: BidirIter[(u64, (u64, u32))] it <- ivs.upper_bound(&point);       # first start > point
    $if (it == ivs.begin()) { $ret None; }
    it.prev();                                                               # candidate interval starting at or before point
    $var: (u64, u32) v <- it.value();                                        # (end, owner)
    if (point < v.0) { $ret Some(v.1); }
    $ret None;
}
```

## 83.4 Dijkstra with `PriorityQueue` as a min-heap
```vetra
at $env:$path::$default <- "std.data_structures" get { "PriorityQueue", "GreaterCmp", "Vector" }

$fn:"dijkstra"(&Vector[Vector[(u32, u64)]] adj, u32 src) -> Vector[u64] {
    $var: Vector[u64] dist <- Vector[u64].from_fill(adj.size(), 0xFFFFFFFFFFFFFFFFu64);
    $var: PriorityQueue[(u64, u32), Vector[(u64, u32)], GreaterCmp[(u64, u32)]] pq <- PriorityQueue.new();
    *dist.at_mut(src as u64).unwrap() <- 0u64;
    pq.push((0u64, src));
    while (!pq.empty()) {
        $var: (u64, u32) top <- pq.pop().unwrap();
        $if (top.0 > *dist.at(top.1 as u64).unwrap()) { continue; }      # stale entry (lazy deletion)
        for (e in adj.at(top.1 as u64).unwrap().iter()) {
            $var: u64 nd <- top.0 + e.1;
            $if (nd < *dist.at(e.0 as u64).unwrap()) {
                *dist.at_mut(e.0 as u64).unwrap() <- nd;
                pq.push((nd, e.0));
            }
        }
    }
    $ret dist;
}
```

## 83.5 Sieve of Eratosthenes with `BitSet`
```vetra
at $env:$path::$default <- "std.data_structures" get { "BitSet" }

$fn:"count_primes_below_1m"() -> u64 {
    $var: BitSet[1000000] composite <- BitSet[1000000].new();
    for ($var: u64 i <- 2u; i * i < 1000000u; i++) {
        $if (!composite.get(i)) {
            for ($var: u64 j <- i * i; j < 1000000u; j <- j + i) { composite.set(j, true); }
        }
    }
    $ret 1000000u - 2u - composite.count();           # 78498
}
```

---

# 84. PARITY & MIGRATION (C++ / JAVA / PYTHON / RUST -> VETRA)

| Feature | C++ STL | Python | Rust | Java | Vetra (`$std::data_structures`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Dynamic array | `std::vector` | `list` | `Vec<T>` | `ArrayList` | `Vector[T, A]` |
| Fixed array | `std::array` | `tuple` / `array.array` | `[T; N]` | `T[]` | `StaticArray[T, N]` |
| Node list / Deque | `std::list`, `std::deque` | `collections.deque` | `LinkedList`, `VecDeque` | `LinkedList`, `ArrayDeque` | `DoublyList`, `ChunkedDeque` |
| Singly-linked list | `std::forward_list` | - | - | - | `ForwardList` |
| Ordered tree map | `std::map`, `std::set`, `multimap`, `multiset` | `sortedcontainers` | `BTreeMap`, `BTreeSet` | `TreeMap`, `TreeSet` | `OrderedMap`, `OrderedSet` (+multi) |
| Hash map | `std::unordered_map` | `dict`, `set` | `HashMap`, `HashSet` | `HashMap`, `HashSet` | `UnorderedMap`, `UnorderedSet` (+multi, node-based) |
| Flat map/set | `std::flat_map` (C++23) | - | `Vec<(K,V)>` sorted | - | `FlatOrderedMap`, `FlatOrderedSet` |
| Adaptors | `stack`, `queue`, `priority_queue` | `queue.LifoQueue`, `heapq` | `BinaryHeap` | `ArrayDeque`, `PriorityQueue` | `StackAdaptor`, `FifoQueue`, `PriorityQueue` |
| Bitset & Span | `std::bitset`, `std::span` | `int` bitmask, `memoryview` | `bitvec`, `&[T]` | `BitSet`, `MemorySegment` | `BitSet[N]`, `Span[T]` |
| mdspan | `std::mdspan` (C++23) | `numpy` views | `ndarray` views | - | `Mdspan[T, R]` |
| `vector<bool>` | proxy specialisation | `list[bool]` | `Vec<bool>` | `BitSet` | `Vector[bool]` (byte each), `BitSet[N]`, `BitVec` |
| Node handles | `extract` / `insert(node_type&&)` | - | `entry` API | - | `extract` / `insert_node` |
| `std::valarray`, `std::hive`, `std::inplace_vector` | `<valarray>`, `<hive>`, `<inplace_vector>` | - | `smallvec`/`arrayvec` | - | N-A here: `ArrayVec`/`SmallVec` in [`std-data-structures-library.md`](std-data-structures-library.md), `Slab` for hive-like stable-handle storage, numerics in the math docs |

---

# 85. TESTS & BENCHMARKS (`$test:` / `$bench:`)

- **Invalidation tests**: for each row of the invalidation matrix, take an iterator/reference, perform the operation, and assert (`dev` profile) that the matrix prediction (`ERR_ITER_INVALIDATED` or still valid) holds; run under `--sanitize=address` so a missed invalidation is caught as use-after-free.
- **Reference model**: drive `OrderedMap` and `UnorderedMap` against each other for 1e6 random operations and compare after each step.
- **Edge cases**: verify `OrderedMap` lower/upper_bound/equal_range on duplicate-adjacent keys and `OrderedMultiMap`; test `BitSet[256]` `count()` (`POPCNT`) and `to_u64()` overflow boundary at bit 64.

```vetra
at $env:$path::$default <- "std.data_structures" get { "Vector", "OrderedMultiMap", "BitSet", "ContainerUsageError", "PriorityQueue" }

$test: "vector_growth_doubles_and_preserves_content" {
    $var: Vector[u32] v <- Vector[u32].new();
    for (i in 0..1000u32) { v.push_back(i); }
    $assert(v.size() == 1000u && v.capacity() >= 1000u && v.capacity() <= 2048u);
    $assert(*v.at(999u).unwrap() == 999u32);
    $assert(v.at(1000u) == Err(ContainerUsageError::ERR_CONTAINER_USAGE_OUT_OF_RANGE));
}

$test: "multimap_equal_range_is_stable" {
    $var: OrderedMultiMap[u32, u32] m <- OrderedMultiMap[u32, u32].new();
    m.insert(1u, 10u); m.insert(1u, 11u); m.insert(2u, 20u); m.insert(1u, 12u);
    $var: $list[u32] vals <- m.equal_range(&1u).collect_values();
    $assert(vals == [10u32, 11u32, 12u32]);
    $assert(m.count(&1u) == 3u);
}

$test: "bitset_to_u64_overflow" {
    $var: BitSet[128] b <- BitSet[128].new();
    b.set(63, true);
    $assert(b.to_u64().is_ok());
    b.set(64, true);
    $assert(b.to_u64() == Err(ContainerUsageError::ERR_CONTAINER_USAGE_BITSET_OVERFLOW));
}

$test: "priority_queue_pops_in_order" {
    $var: PriorityQueue[u32, Vector[u32], LessCmp[u32]] q <- PriorityQueue.from_vec(Vector[u32].from_list([3u32, 9u32, 1u32, 7u32]));
    $assert(q.pop() == Some(9u32) && q.pop() == Some(7u32));
    $assert(q.try_pop().is_ok());
    $assert(q.try_pop().is_ok());
    $assert(q.try_pop() == Err(ContainerUsageError::ERR_CONTAINER_USAGE_EMPTY_ADAPTOR_POP));
}

$bench: "vector_push_back_1m"(iterations: 20, warmup: 3) {
    $var: Vector[u64] v <- Vector[u64].new();
    for (i in 0..1_000_000u64) { v.push_back(i); }
    black_box(v.size());
}

$bench: "unordered_map_insert_find_1m"(iterations: 10, warmup: 2) {
    $var: UnorderedMap[u64, u64] m <- UnorderedMap[u64, u64].with_buckets(1u << 21);
    for (i in 0..1_000_000u64) { m.insert(i * 2654435761u, i); }
    $var: u64 acc <- 0u;
    for (i in 0..1_000_000u64) { acc <- acc + *m.find(&(i * 2654435761u)).unwrap(); }
    black_box(acc);
}
```

---

# 86. HEAP QUEUE LIBRARY ($std::data_structures, heap queue part)

- **NOTE**: Covers Python `heapq` (public constants, functions, classes only). Pure `COMPUTE`: no blocking, no allocation beyond the caller's container, wait-free. The bisection half of the former heap queue and bisection document is section 46 of [`std-algorithms-library.md`](std-algorithms-library.md).
- **NOTE**: Snake_case, no dunder names. Comparison uses `T: Ord`. The heap functions carry the prefix `sequence_` (heap over a slice) because `heap_push` and `heap_pop` are the d-ary heap functions of the tree containers of this library.

# 87. Purpose and dependencies

Binary min-heap operations over a mutable slice. Depends on `std-algorithms-library.md` (`make_heap`, `push_heap`, `pop_heap`) and its iterator section (`Iterator`). `heapq` is a min-heap (algorithm heaps are max-heaps); every function here is defined on the min order and implemented with the inverted comparator.

# 88. Python-to-Vetra mapping

## 88.1 heapq (functions)

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `heappush(heap, item)` | `sequence_heap_push[T: Ord](&$list[T] heap, T item) -> void` | `O(log n)` |
| `heappop(heap)` | `sequence_heap_pop[T: Ord](&$list[T] heap) -> Result[T, HeapQueueError]` | `ERR_HEAP_EMPTY` when empty |
| `heappushpop(heap, item)` | `sequence_heap_push_pop[T: Ord](&$list[T] heap, T item) -> T` | push then pop, one sift |
| `heapreplace(heap, item)` | `sequence_heap_replace[T: Ord](&$list[T] heap, T item) -> Result[T, HeapQueueError]` | pop then push; `ERR_HEAP_EMPTY` |
| `heapify(x)` | `sequence_heapify[T: Ord](&[T] x) -> void` | `O(n)` in place |
| `merge(*iterables, key, reverse)` | `sequence_heap_merge[T: Ord](slice[Iterator[T]] its, Option[Fn] key, bool reverse) -> Iterator[T]` | lazy k-way merge, stable |
| `nlargest(n, iterable, key)` | `n_largest[T: Ord](uint64 n, Iterable[T] it, Option[Fn] key) -> $list[T]` | descending order |
| `nsmallest(n, iterable, key)` | `n_smallest[T: Ord](uint64 n, Iterable[T] it, Option[Fn] key) -> $list[T]` | ascending order |
| `heappush_max` `heappop_max` `heappushpop_max` `heapreplace_max` `sequence_heapify_max` | `sequence_heap_push_max sequence_heap_pop_max sequence_heap_push_pop_max sequence_heap_replace_max sequence_heapify_max` | max-heap variants (public since Python 3.14) |
| `_heapify_max`, `_siftup`, `_siftdown` and other underscore names | none | internal, not public |

## 88.2 heapq (variables/classes)

No public variables or classes in Python. Vetra adds the typed wrapper:

```vetra
$class: "MinHeap"[T: Ord] {
    $fn:"new"() -> MinHeap[T];
    $fn:"from_slice"(&[T] s) -> MinHeap[T];          # heapify (floyd)
    $method: "push"(T item) -> void;
    $method: "pop"() -> Result[T, HeapQueueError];
    $method: "peek"() -> Option[&T];
    $method: "len"() -> uint64;
    $method: "is_empty"() -> bool;
    $method: "into_sorted"() -> $list[T];
}
```

# 89. Error band

Band `HeapQueueError`: numbers PENDING.

| Name | Meaning |
| :--- | :--- |
| `ERR_HEAP_EMPTY` | pop/replace on an empty heap |
| `ERR_HEAP_NOT_ORDERED` | debug check: slice is not a heap when `--check-invariants` |

# 90. Decisions

| Item | Decision |
| :--- | :--- |
| underscore helpers (`_siftup` ...) | not exposed |
| `key` on `sequence_heap_*` push/pop | not supported (Python does not either); use `n_largest`/`n_smallest`/`sequence_heap_merge` for key use |
| mixed-type items | rejected at compile time by `T: Ord` |
| float elements | allowed only when the float gate is open; NaN ordering follows total order of std-numerics |

# 91. Examples

```vetra
$var: $list[int64] h <- $list::new();
sequence_heap_push(&h, 5); sequence_heap_push(&h, 1); sequence_heap_push(&h, 3);
assert_eq(sequence_heap_pop(&h).unwrap(), 1);
```

# 92. Tests

1. `sequence_heap_push`/`sequence_heap_pop` returns sorted order for 1000 random items (fixed seed).
2. `sequence_heapify` equals push-all invariant; `sequence_heap_push_pop` and `sequence_heap_replace` edge cases (empty heap, smaller/larger item).
3. `n_largest`/`n_smallest` with `n` zero, over length, and with `key`; stability on ties.
4. `sequence_heap_merge` of three sorted iterators, with `reverse` and `key`.
5. Max-heap variants mirror the min-heap results.
