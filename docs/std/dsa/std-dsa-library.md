# STANDARD DATA STRUCTURES & ALGORITHMS LIBRARY SPECIFICATION (`std::dsa` / `$std::dsa`)

- **NOTE**: This master umbrella specification defines Vetra's **`std::dsa`** (**`$std::dsa`**) Standard Library — providing exhaustive native parity across all theoretical DSA containers, C++ STL (C++98–C++26), Python (`builtins`, `collections`, `heapq`, `bisect`, `queue`, `array`), Java (`java.util` & `java.util.concurrent`), and Rust (`std::collections`) container ecosystems, plus every classical, advanced, parallel, and competitive algorithmic family and the complete C++ STL `<algorithm>` & `<numeric>` function library (per [`dsa.pdf`](../../../.dmp/.oth/dsa.pdf)).
- **NOTE (Modular Package Split):**
  - **[`std-dsa-library.md`](std-dsa-library.md)** *(this document)*: Package architecture (20 sub-namespaces), Hyper-Async execution rules, `DsaError` band (`E14500..E14599`), Hardware Container Selection Matrix, Full `$struct`+`$impl`+`$cls` Reference Implementations of the 4 core architectures (`DynamicArray`, `DoublyLinkedList`, `RobinHoodHashMap`, `BinaryHeap`), Iterator Invalidation `$stmac`, and `$export` declarations.
  - **[`std-dsa-containers-library.md`](std-dsa-containers-library.md)**: Complete definitions and API surfaces for all Linear, Adapter, Tree, Heap, Hash, Probabilistic, String/Prefix, Spatial, Graph/Sparse-Matrix, and Cross-Language (`stl` / `polyglot`) containers.
  - **[`std-dsa-algorithms-library.md`](std-dsa-algorithms-library.md)**: Complete definitions and API surfaces for all Searching/Order-Statistic, Sorting, Graph/Flow/Matching/Tree-Query, String/Alignment/Compression, Paradigm (D&C/DP/Greedy/Backtracking/DLX/Game-Search), Math/NT/LinAlg/Randomized/Streaming/Mo, Computational Geometry, and STL `<algorithm>`/`<numeric>` routines.
- **NOTE (Conventions & Execution Engine):** Backed by `DsaEngine` ([`dsa-engine.md`](../../engines/dsa-engine.md)) and governed by [`dsa-containers-and-algorithms-conventions.md`](../../conventions/dsa-containers-and-algorithms-conventions.md). Uses canonical `$struct` + `$impl` + `$cls` decomposition with implicit `$cslf` receiver (Rule `R3-1`), square-bracket generics (`Type[T]`) & arrays (`Arr[T:N]`), `$vmem` tier placement (`$tier0_cache`..`$tier5_storage`), and v2 `$stmac` state machines.

---

## 1. Sub-Namespace Architecture (`std::dsa`)

| Sub-Namespace | Scope | Companion Document |
| :--- | :--- | :--- |
| **`$std::dsa::linear`** | Static & Dynamic arrays, Singly/Doubly/Circular/Unrolled/XOR Linked Lists, Skip Lists | [`std-dsa-containers-library.md`](std-dsa-containers-library.md) |
| **`$std::dsa::adaptor`** | `$stack`, `$queue`, `Deque`, Input/Output-Restricted Deque, Circular/Ring Buffer, Priority Queue, Monotonic Stack/Queue | [`std-dsa-containers-library.md`](std-dsa-containers-library.md) |
| **`$std::dsa::tree`** | Binary Tree, BST, AVL, Red-Black, Splay, Treap, Implicit Treap, Scapegoat, B/B+/B\*, 2-3/2-3-4, Segment (Lazy), Fenwick (BIT), Interval, Range, Order Statistic, Cartesian, Wavelet, Merkle | [`std-dsa-containers-library.md`](std-dsa-containers-library.md) |
| **`$std::dsa::heap`** | Binary (Min/Max), $d$-ary, Binomial, Fibonacci, Pairing, Leftist, Skew, Min-Max, Deap, Soft Heap, van Emde Boas, X-Fast Trie, Y-Fast Trie | [`std-dsa-containers-library.md`](std-dsa-containers-library.md) |
| **`$std::dsa::hash`** | Separate Chaining, Open Addressing (Linear/Quadratic/Double Hash), Robin Hood, Cuckoo, Hopscotch, Swiss Table, Extendible & Linear Hash Tables | [`std-dsa-containers-library.md`](std-dsa-containers-library.md) |
| **`$std::dsa::prob`** | Bloom Filter, Counting Bloom Filter, Cuckoo Filter, Count-Min Sketch, HyperLogLog | [`std-dsa-containers-library.md`](std-dsa-containers-library.md) |
| **`$std::dsa::string_ds`** | Prefix Trie, Radix/Patricia Trie, Adaptive Radix Tree (ART 4/16/48/256), Ternary Search Tree (TST), Suffix Tree, Suffix Array+LCP, Suffix Automaton (DAWG), Rope, Gap Buffer, Piece Table | [`std-dsa-containers-library.md`](std-dsa-containers-library.md) |
| **`$std::dsa::spatial`** | $k$-d Tree, Quadtree, Octree, R-Tree, R\* Tree, Ball Tree, Metric Tree (VP-Tree, BK-Tree), BVH | [`std-dsa-containers-library.md`](std-dsa-containers-library.md) |
| **`$std::dsa::graph_ds`** | Disjoint-Set Union (DSU), Adjacency List, Static CSR, Adjacency Matrix, Edge List, Incidence Matrix | [`std-dsa-containers-library.md`](std-dsa-containers-library.md) |
| **`$std::dsa::sparse`** | CSR, CSC, COO, DOK, LIL Sparse Matrix containers | [`std-dsa-containers-library.md`](std-dsa-containers-library.md) |
| **`$std::dsa::stl`** | Full C++98–C++26 container parity (`array`, `vector`, `deque`, `list`, `forward_list`, `inplace_vector`, `set`/`map`/multi, `unordered_*`, `flat_*`, adaptors, `bitset`, `valarray`, `span`, `mdspan`, `string_view`, `optional`/`variant`/`any`) | [`std-dsa-containers-library.md`](std-dsa-containers-library.md) |
| **`$std::dsa::polyglot`** | Python (`collections`/`heapq`/`bisect`/`queue`/`array`), Java (`java.util`/`concurrent`), and Rust (`std::collections`) idiomatic parity aliases | [`std-dsa-containers-library.md`](std-dsa-containers-library.md) |
| **`$std::dsa::search`** | Linear, Sentinel Linear, Binary, Meta Binary, Ternary, Jump, Interpolation, Exponential, Fibonacci, Ubiquitous/Fractional Cascading; Quickselect, BFPRT, Introselect, Floyd-Rivest, Boyer-Moore, Misra-Gries | [`std-dsa-algorithms-library.md`](std-dsa-algorithms-library.md) |
| **`$std::dsa::sort`** | Elementary (Bubble..Cycle), Efficient/Hybrid (Merge, Quick, Dual-Pivot, Heap/Smooth, Intro, Pdq, Tim/Power, Tree, Patience, WikiSort/GrailSort, Tournament, Library), Distribution (Counting, Pigeonhole, Radix LSD/MSD, Bucket, Spreadsort, American Flag, Flashsort, Bead, Burstsort), Parallel/External (Bitonic, Batcher, Sample, External $k$-Way) | [`std-dsa-algorithms-library.md`](std-dsa-algorithms-library.md) |
| **`$std::dsa::graph_algo`** | BFS/0-1/Bidir, DFS/IDDFS, Kosaraju/Tarjan/Gabow SCC, Bridges/Cut/BCC/2-SAT, Kahn/DFS/Lex TopoSort/CPM, Dijkstra/Dial/A\*/IDA\*/JPS/D\*Lite/Bellman-Ford/SPFA/Yen/Eppstein/Floyd-Warshall/Johnson/Suurballe, Kruskal/Prim/Boruvka/Reverse-Delete/Edmonds/KKT/Steiner, Flow/Cuts/Matching, Euler/Hamilton/Cycles/Coloring/Bron-Kerbosch/Prufer/AHU, LCA/HLD/Centroid/Sack/Link-Cut/Euler-Tour | [`std-dsa-algorithms-library.md`](std-dsa-algorithms-library.md) |
| **`$std::dsa::string_algo`** | Naive, KMP, Z, Boyer-Moore/Horspool, Rabin-Karp, Aho-Corasick, Bitap, Two-Way; Manacher, Eertree, Ukkonen, SA-IS/DC3, Kasai, Booth/Duval; Needleman-Wunsch, Smith-Waterman, Hirschberg, Myers Diff, Soundex/Metaphone/Jaro-Winkler, Huffman/Arithmetic/ANS, LZ77..LZMA, BWT/MTF | [`std-dsa-algorithms-library.md`](std-dsa-algorithms-library.md) |
| **`$std::dsa::paradigm`** | Divide & Conquer (Master/Akra-Bazzi, Karatsuba..Harvey-Hoeven, Strassen/CW, FFT/NTT, FWHT/SOS, CDQ), Full DP Catalog + 5 DP Opts (CHT/LiChao, D&C, Knuth-Yao, Aliens WQS, Slope Trick), Greedy/Matroid, Backtracking/DLX/MITM/Alpha-Beta/MCTS | [`std-dsa-algorithms-library.md`](std-dsa-algorithms-library.md) |
| **`$std::dsa::math_nt`** | Euclid/Stein, Sieves + $\phi,\mu$, PowMod/Montgomery, CRT/Garner, Primality, Factoring, Discrete Log, Mod Sqrt; Gaussian/GF(2)/LU/Cholesky/QR/SVD/Roots/Quad/Simplex/IPM; Fisher-Yates, Reservoir R/L, Randomized Checks, Sqrt/Mo's | [`std-dsa-algorithms-library.md`](std-dsa-algorithms-library.md) |
| **`$std::dsa::geo`** | CCW/Bentley-Ottmann, Convex Hulls (Graham/Andrew/Jarvis/Quickhull/Chan), Rotating Calipers, Closest Pair, Point-in-Polygon & Shoelace, Fortune Voronoi & Bowyer-Watson Delaunay, Triangulation/Welzl MEC, Minkowski Sum & Half-Plane | [`std-dsa-algorithms-library.md`](std-dsa-algorithms-library.md) |
| **`$std::dsa::stl_algo`** | All 107 C++ STL `<algorithm>` and `<numeric>` function templates across 10 categories | [`std-dsa-algorithms-library.md`](std-dsa-algorithms-library.md) |

---

## 2. Hyper-Async Execution Model, Contracts & Error Band (`DsaError`)

### 2.1 Execution Classes

| Class | Scope in `std::dsa` | Runtime Semantics |
| :--- | :--- | :--- |
| **`COMPUTE`** | Every sequential container method (`push`, `pop`, `find`, `insert`, `erase`, `peek`) and sequential algorithm | Runs strictly inline on the calling routine with zero locks or waits; long loops auto-insert cooperative `$yield` every `2^14` element-steps. |
| **`ASYNC`** | `*_async` variants (`par_sort_async`, `external_sort_async`, `dijkstra_async`, `maxflow_async`, `build_sais_async`, `save_snapshot_async`, `load_snapshot_async`, `reserve_async`) | Immediately returns `$handle[Result[T, DsaError]]`; executes on `$deque[work_steal]` worker pool or NVMe DMA and notifies via `$intr` / `$intr_cycle`. |
| **`SYNC-GATE`** | Engine-owned `$vmem` TLB/page-table commits on slab reallocation (`reserve`, `rehash`) and atomic `__pipeline__` async completion commit | Managed exclusively by `DsaEngine` / `$vmem` kernel; never exposed as a blocking user lock. |

### 2.2 Error Band (`DsaError`: `@error_band("E14500..E14599")`)

```vetra
@error_band("E14500..E14599")
$enum: DsaError : uint32 {
    ERR_DSA_OUT_OF_RANGE          <- 14500u32,  # Negative/out-of-bounds index or empty pop/peek
    ERR_DSA_KEY_NOT_FOUND         <- 14501u32,  # Missing key in map/set/find_slot
    ERR_DSA_CAPACITY_OVERFLOW     <- 14502u32,  # Growth exceeds address-space or fixed bound
    ERR_DSA_VMEM_ALLOC            <- 14503u32,  # $vmem slab allocation / hugepage commit failed
    ERR_DSA_STALE_ITER_OR_HANDLE  <- 14504u32,  # Iterator invalidated by reallocate/rehash or stale node gen
    ERR_DSA_NEGATIVE_CYCLE        <- 14505u32,  # Graph contains reachable negative-weight cycle
    ERR_DSA_CYCLE_DETECTED        <- 14506u32,  # Topological sort invoked on cyclic graph
    ERR_DSA_NAN_WEIGHT            <- 14507u32,  # NaN weight rejected at heap/graph insertion
    ERR_DSA_INVALID_ARGUMENT      <- 14508u32,  # Bad comparator, invalid mark, or mismatched dimensions
    ERR_DSA_ASYNC_TIMEOUT         <- 14509u32,  # Watchdog expired inside $stmac async state
    ERR_DSA_DISCONNECTED_OR_NOFLOW <- 14510u32, # Unreachable target / infeasible circulation
    ERR_DSA_SINGULAR_MATRIX       <- 14511u32   # Singular matrix in Gaussian / LU / Simplex pivot
}
```

---

## 3. Container Selection Guide & Hardware Cost Rules (`$std::dsa`)

`std::dsa` enforces three hardware-calibrated engineering rules (see [`dsa-containers-and-algorithms-conventions.md`](../../conventions/dsa-containers-and-algorithms-conventions.md) Section 4):
1. **CPU Cache Lines (`64 B`, `~1–4 ns`) vs. Pointer Chasing (`~50–100 ns`):** Prefer contiguous layouts (`$list`/`DynamicArray`, `StaticArray`, `FlatOrderedMap`/`Set`) over node-based structures for $N \lesssim 10,000$.
2. **Eliminating Allocator Contention (`~16 B` overhead):** All node-based containers (`DoublyLinkedList`, `RedBlackTree`, `AvlTree`, `FibonacciHeap`, `SkipList`) draw nodes from `DsaSlabPool` rather than raw OS `malloc`.
3. **Anti-DoS Randomization:** Every open-addressed or chained hash container defaults to a `splitmix64` seed mixed with a monotonic high-resolution clock unless an explicit deterministic seed is requested for reproducible benchmarks/tests.

---

## 4. Reference Implementations of the 4 Foundational Custom Containers

Full end-to-end Vetra `$struct` + `$impl` + `$cls` implementations (corresponding directly to both Python 3 and Modern C++20 implementations in [`dsa.pdf`](../../../.dmp/.oth/dsa.pdf) Part 3):

### 4.1 `DynamicArray[T]` (Raw `$vmem` Contiguous Buffer w/ Quarter-Shrink)

```vetra
$struct: DynamicArray($_dtype) {
    &$vmem.$_dtype data_ptr;
    uint64         size_len;
    uint64         cap_len;
}

$impl: DynamicArray {
    $static $fn: "new"(uint64 initial_cap <- 8u64) -> Result[DynamicArray[$_dtype], DsaError] {
        $var: uint64 cap = max(1u64, initial_cap);
        $var: &$vmem.$_dtype buf = $vmem::alloc_aligned[$_dtype](cap, alignof($_dtype))?;
        $ret Ok(DynamicArray[$_dtype] { data_ptr: buf, size_len: 0u64, cap_len: cap });
    }

    $mtd: "len"() -> uint64      { $ret $cslf.size_len; }
    $mtd: "capacity"() -> uint64 { $ret $cslf.cap_len; }

    $mtd: "_check_bounds"(int64 index) -> Result[uint64, DsaError] {
        $var: int64 idx = index;
        if (idx < 0i64) { idx = idx + ($cslf.size_len $as int64); }
        if (idx < 0i64 || (idx $as uint64) >= $cslf.size_len) {
            $ret Err(DsaError::ERR_DSA_OUT_OF_RANGE);
        }
        $ret Ok(idx $as uint64);
    }

    $mtd: "_resize"(uint64 new_cap) -> Result[void, DsaError] {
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

    $mtd: "append"($_dtype value) -> Result[void, DsaError] {
        if ($cslf.size_len == $cslf.cap_len) {
            $cslf._resize($cslf.cap_len == 0u64 ? 8u64 : $cslf.cap_len * 2u64)?;
        }
        $mem::construct_at($cslf.data_ptr + $cslf.size_len, $move(value));
        $cslf.size_len += 1u64;
        $ret Ok(void);
    }

    $mtd: "insert"(int64 index, $_dtype value) -> Result[void, DsaError] {
        $var: int64 s = $cslf.size_len $as int64;
        $var: uint64 pos = (index < 0i64 ? max(0i64, index + s) : min(index, s)) $as uint64;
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

    $mtd: "pop"(int64 index <- -1i64) -> Result[$_dtype, DsaError] {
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

    $mtd: "get"(int64 index) -> Result[&$_dtype, DsaError] {
        $var: uint64 idx = $cslf._check_bounds(index)?;
        $ret Ok(&$cslf.data_ptr[idx]);
    }

    $mtd: "set"(int64 index, $_dtype value) -> Result[void, DsaError] {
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

### 4.2 `DoublyLinkedList[T]` (Circular Sentinel `NodeBase` w/ LRU `move_to_front`)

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

    $mtd: "_insert_between"($_dtype value, &$vmem._DllNodeBase prev_n, &$vmem._DllNodeBase next_n) -> Result[DllNodePtr[$_dtype], DsaError] {
        $var: DllNodePtr[$_dtype] node = $slab::alloc_node[$_dtype]($move(value))?;
        node.prev = prev_n;
        node.next = next_n;
        prev_n.next = node;
        next_n.prev = node;
        $cslf.size_len += 1u64;
        $ret Ok(node);
    }

    $mtd: "_unlink"(DllNodePtr[$_dtype] node) -> Result[$_dtype, DsaError] {
        if ((node $as &_DllNodeBase) == &$cslf.sentinel) {
            $ret Err(DsaError::ERR_DSA_OUT_OF_RANGE);
        }
        node.prev.next = node.next;
        node.next.prev = node.prev;
        $var: $_dtype val = $move(node.value);
        $slab::free_node(node);
        $cslf.size_len -= 1u64;
        $ret Ok(val);
    }

    $mtd: "push_front"($_dtype value) -> Result[DllNodePtr[$_dtype], DsaError] {
        $ret $cslf._insert_between($move(value), &$cslf.sentinel, $cslf.sentinel.next);
    }

    $mtd: "push_back"($_dtype value) -> Result[DllNodePtr[$_dtype], DsaError] {
        $ret $cslf._insert_between($move(value), $cslf.sentinel.prev, &$cslf.sentinel);
    }

    $mtd: "pop_front"() -> Result[$_dtype, DsaError] { $ret $cslf._unlink($cslf.sentinel.next $as DllNodePtr[$_dtype]); }
    $mtd: "pop_back"()  -> Result[$_dtype, DsaError] { $ret $cslf._unlink($cslf.sentinel.prev $as DllNodePtr[$_dtype]); }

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

    $mtd: "remove_node"(DllNodePtr[$_dtype] node) -> Result[$_dtype, DsaError] {
        $ret $cslf._unlink(node);
    }
}

$cls: DoublyLinkedList(*args, **kwargs) {
    $struct: DoublyLinkedList($_dtype);
    $impl:   DoublyLinkedList;
}
```

### 4.3 `RobinHoodHashMap[K, V, Hash]` (Backward-Shift Tombstone-Free Deletion)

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

    $mtd: "insert_or_assign"($_ktype key, $_vtype value) -> Result[void, DsaError] {
        if ((($cslf.size_len + 1u64) $as float64) > (($cslf.cap_pow2 $as float64) * $cslf.max_load_factor)) {
            $cslf.rehash($cslf.cap_pow2 * 2u64)?;
        }
        $var: uint64 idx  = $cslf._bucket(&key);
        $var: uint64 mask = $cslf.cap_pow2 - 1u64;
        $var: $_ktype ck  = $move(key);
        $var: $_vtype cv  = $move(value);
        $var: int64   cd  = 0i64;

        while (true) {
            $var: &mut _RhSlot[$_ktype, $_vtype] slot = &$cslf.table_ptr[idx];
            if (slot.dist == -1i64) {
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
            cd += 1i64;
        }
    }

    $mtd: "erase"(&$_ktype key) -> bool {
        $var: int64 found = $cslf._find_slot(key);
        if (found == -1i64) { $ret false; }
        $var: uint64 slot      = found $as uint64;
        $var: uint64 mask      = $cslf.cap_pow2 - 1u64;
        $var: uint64 next_slot = (slot + 1u64) & mask;
        while ($cslf.table_ptr[next_slot].dist > 0i64) {
            $cslf.table_ptr[slot] = $move($cslf.table_ptr[next_slot]);
            $cslf.table_ptr[slot].dist -= 1i64;
            slot      = next_slot;
            next_slot = (slot + 1u64) & mask;
        }
        $cslf.table_ptr[slot].dist = -1i64;
        $cslf.size_len -= 1u64;
        $ret true;
    }
}

$cls: RobinHoodHashMap(*args, **kwargs) {
    $struct: RobinHoodHashMap($_ktype, $_vtype, $_hash);
    $impl:   RobinHoodHashMap;
}
```

### 4.4 `BinaryHeap[T, Compare]` ($O(n)$ Floyd Heapify & Single-Pass `replace`)

```vetra
$struct: BinaryHeap($_dtype, $_cmp = LessThanCmp) {
    &$vmem.$_dtype data_ptr;
    uint64         size_len;
    uint64         cap_len;
    $_cmp          cmp;
}

$impl: BinaryHeap {
    $mtd: "push"($_dtype item) -> Result[void, DsaError] {
        $cslf._ensure_cap($cslf.size_len + 1u64)?;
        $cslf.data_ptr[$cslf.size_len] = $move(item);
        $cslf.size_len += 1u64;
        $cslf._sift_up($cslf.size_len - 1u64);
        $ret Ok(void);
    }

    $mtd: "pop"() -> Result[$_dtype, DsaError] {
        if ($cslf.size_len == 0u64) { $ret Err(DsaError::ERR_DSA_OUT_OF_RANGE); }
        $var: $_dtype top_val = $move($cslf.data_ptr[0u64]);
        $cslf.size_len -= 1u64;
        if ($cslf.size_len > 0u64) {
            $cslf.data_ptr[0u64] = $move($cslf.data_ptr[$cslf.size_len]);
            $cslf._sift_down(0u64);
        }
        $ret Ok(top_val);
    }

    $mtd: "replace"($_dtype item) -> Result[$_dtype, DsaError] {
        if ($cslf.size_len == 0u64) { $ret Err(DsaError::ERR_DSA_OUT_OF_RANGE); }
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

## 5. Formal Iterator & Reference Stability State Machine (`$stmac`)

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
            uint32 err_code;              # ERR_DSA_STALE_ITER_OR_HANDLE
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

## 6. Export Declarations (`$export`)

```vetra
$export namespace "$std::dsa" {
    # Sub-namespace modules
    $export: linear, adaptor, tree, heap, hash, prob, string_ds, spatial, graph_ds, sparse;
    $export: stl, polyglot;
    $export: search, sort, graph_algo, string_algo, paradigm, math_nt, geo, stl_algo;

    # Foundational flagship exports at root $std::dsa::*
    $export: DynamicArray, DoublyLinkedList, RobinHoodHashMap, BinaryHeap;
    $export: DsaError, DsaEngineConfig;
}
```

