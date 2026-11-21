# data_structures: status of std-data-structures-library.md

One section per merged module; section numbers are those of the merged document (`docs/std/core/std-data-structures-library.md`). `done`, `subset`, `blocked` as in the former lists.

## Foundational containers (formerly std-dsa-library, offset 0)

| Part | Status |
| :--- | :--- |
| 2.2 error band | done |
| 4.1 DynamicArray | subset: caller buffer, no $vmem growth |
| 4.2 DoublyLinkedList | subset: int64 values, 32 node pool |
| 4.3 RobinHoodHashMap | subset: uint64 keys, int64 values, 64 slots, no resize |
| 4.4 BinaryHeap | done over slices |
| 5 stmac, 6 export | subset: generation check only |
| 2.1 async classes, 3 selection guide, $vmem | blocked: stubs/none |
Rigorous tests later: map vs reference model fuzz, heap property fuzz, handle reuse.

## Adapter, range and probabilistic containers (formerly std-dsa-containers-library, offset 7)

| Section | Status |
| :--- | :--- |
| 8 linear (arrays, lists, skip, xor, unrolled) | blocked: core lists are in dsa; rest stub |
| 9 adaptors | subset: Stack, Queue, Deque, CircularBuffer, MonotonicStack; priority queue is dsa heap |
| 10 trees | subset: Fenwick 1D, SegmentTree, others stub |
| 11 heaps | stub except BinaryHeap (dsa) |
| 12 hash and probabilistic | subset: Bloom, CountMinSketch, HyperLogLog; others stub (RobinHood is dsa) |
| 13 to 9 string, spatial, graph containers, STL and polyglot maps | DSU done; rest stub |
Rigorous tests later: false positive rate, sketch error bounds, segment tree vs brute force.

## Graph stores (formerly std-graph-tree-library, offset 17)

Status: `done`, `subset`, `blocked`, `later` (rigorous work for a later pass).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 19 containers (Graph, DiGraph, Multi, DAG, Bipartite, Hyper, PropertyGraph) | subset | dense id CSR store plus DAG cycle guard and topological order; attribute maps, multigraph, hypergraph blocked (generics, dicts) |
| 20 stores (CSR, PMA, bit matrix) | subset | static CSR build, degree, neighbor, has_edge, transpose; PMA and bit matrix later |
| 21 views | later | |
| 22 formats | subset | edge list, csv, adjacency list (read and write) and dot (write) done, `graph_format_id` names them; vgr, graphml, gml, gexf, pajek, json, sparse6 and graph6 are not provided (no function exists for them; blocked: mmap and markup parsing) |
| 23 GraphCore trait, attribute views | blocked | traits, generics |
| 24 operators | subset | relabel check and rewrite, disjoint check, line graph and complement sizes; products, contraction later |
| 26 errors | done | 8160..8177 plus 8178 capacity, 8179 not implemented (own additions) |
| 27 vmem tiers, 11 state machine | blocked | compiler request |

Later (rigorous): CSR round trips against a model, malformed edge list corpus, DAG cycle guard properties, error code coverage.

## Tree containers (formerly std-trees-containers-library, offset 31)

Compiled at language level eight; callers build with `--lang 8`.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 33 balanced and order statistic trees | subset | built (tree/search_tree, red_black, splay, sequence_treap, weight_balanced, order_statistic): BinarySearchTree bounds, AVL, RedBlackTree (insert, erase, O(n) split_at and join_disjoint, invariant checker), SplayTree (find_and_splay, insert, split, join), Treap split_by_key and merge, ImplicitTreap (from_slice, insert_at, reverse_range, split_at, merge_with, at), ScapegoatTree (with_alpha), AATree, WeightBalancedTree (with_ratio), OrderStatisticTree (select_kth, rank_of, count_range); int64 keys and values only, no generic key type, no Option/Result signatures, no iterators; no async twins |
| 41.2 SkipList, IntervalTree, SortedList | subset | built (tree/skip_list, interval, sorted_list): SkipList with a seeded deterministic level generator (max level 16), IntervalTree (insert, remove, stab, overlapping, any_overlap), SortedList over a sorted slice (bisect_left, bisect_right, add, remove, at, irange, islice; O(n) shifts, no bucket storage); ConcurrentSkipList and AdaptiveRadixTree not built |
| 34 B-tree, van Emde Boas, wavelet | built (flat table forms) | tree/page_tree: BTree over the allocator tree (with_degree, insert, get, delete with Option), BPlusTree and BStarTree over caller page tables (with_order / new, insert, get, range_scan over the leaf chain, page index export, validators; B* shifts into a sibling and splits 2 to 3; no delete); tree/integer_universe: recursive VanEmdeBoasTree (bits 1 .. 24, ERR_TREE_UNIVERSE_OVERFLOW), XFastTrie and YFastTrie (keys 0 .. 2^62 - 1, sorted array buckets); tree/wavelet: WaveletTree and WaveletMatrix (access, rank, select, range_quantile, range_freq; per-level word rank tables, not bit packed). Not built: the DbEngine `SimdBPlusPageIndex` object (the bridge exports leaf ranges and sorted entries as slices), 64 bit unsigned keys for the x-fast and y-fast tries (int64 keys), generic key and value types (uint64 / int64 only), `$list` and tuple result shapes, the `*_async` twins and `load_async` / `save_async` (see docs/std/language-feature-requests.md: no `$handle[T]`, no worker pool) |
| 35 tries, suffix structures | built (flat table forms) | a..z prefix trie plus tree/prefix (general byte PrefixTrie: insert, get, starts_with_keys, longest_common_prefix, from_str, prefix iterator), tree/radix (CompressedRadixTree: insert, get, longest_prefix_match, ART export for the DbEngine bridge), tree/ternary (TernarySearchTree with Hamming near_search), tree/burst (BurstTrie: with_threshold, insert, get, sorted_items), tree/suffix (SuffixTree by Ukkonen: contains, count, longest repeated, generalized longest common substring, distinct count; SuffixArrayLcpTree by SA-IS with Kasai LCP and O(1) RMQ), tree/automaton (AhoCorasick: find_all, find_leftmost_longest, replace_all, ASCII case folding; duplicate patterns keep the first id). Byte keys, int64 values, no delete on the radix, ternary, burst and prefix tries. Not built: `str` / `$list` result shapes (results go to caller byte tables with offsets), the AdaptiveRadixTree object of the engine, `suffix_tree_async` / `sa_is_async` (blocker as above) |
| 36 heaps | subset | built: `DAryHeap` generic (tree/array_heap: dary_*, Option/Result signatures, runtime arity), BinomialHeap, FibonacciHeap and PairingHeap (insert returns a generation and slot handle, decrease_key with `ERR_TREE_STALE_HANDLE` / `ERR_TREE_KEY_INCREASE`), LeftistHeap, SkewHeap (tree/mergeable_heap: shared node pool, meld between two headers of one pool), MinMaxHeap (tree/array_heap), RadixHeap (tree/monotone_heap: rheap_try_push with `ERR_TREE_NOT_MONOTONE`); int64 keys except `DAryHeap`; heap-sort and int64 d-ary stay in heap/d_ary; not built: the aborting `RadixHeap.push` (no trap operation in the language), a generic payload or key type on the mergeable heaps, melding heaps that own separate pools, async twins |
| 37 range trees | subset | built: SegmentTreeBeats (chmin, chmax, add, sum, max; int64), lazy segment tree (generic over value and tag types with closures: range_apply, range_fold, max_right, min_left), DynamicSparseSegmentTree, PersistentSegmentTree with kth_smallest (tree/lazy_range, persistent_range), FenwickTree1D (lower_bound, set) and FenwickTree2D (tree/fenwick_range), LinkCutTree, EulerTourTree (tree/dynamic_forest), HeavyLightDecomposition, CentroidDecomposition (tree/decomposition), index sparse table and CartesianTree (tree/rmq), plus the older Fenwick, segment, sparse table and rollback disjoint set; sums are int64, the decompositions take a parent array instead of `Graph[u32, f64]`, the link cut path aggregate is a sum, `ett_subtree_sum` walks over the child return arcs of the vertex; range_scan, range_snapshot and async twins are not in the doc listing or need `$async` |
| 38 spatial | done (flat table forms) | kd tree (kd_*), BallTree (ball_*), VPTree (vp_*, any T with a distance fn), CoverTree (cover_*), QuadTree (quad_*), Octree (oct_*), BspTree (bsp_*; convex solid meaning chosen because the doc defines no classify_point semantics), R*-tree with forced reinsertion (rstar_*), SAH BVH (bvh_*), fractional cascading range tree (frt_*); all compared with brute force oracles (tests/stdlib/core/data_structures/tree_spatial). Not built: `$list`/tuple/Option result shapes, `Mat[f64]`, `BoundingBox2D`, generic payload T (payload is int64), default arguments; R*-tree and quad/octree have no delete; BVH is 2D rectangles only |
| 39 Merkle, immutable, disjoint set | subset | built (tree/merkle, rope_finger, rose, disjoint_set): MerkleTree sha256, SparseMerkleTree, MerklePatriciaTrie (sha256 encoding, no RLP/keccak), RopeTree, FingerTree (int64), RoseTree, DisjointSetForest, RollbackDisjointSet. Not built: build_blake3 (no blake3 in the crypto package), VerkleTree with_width / commitment_root (needs KZG or IPA group arithmetic, none in std/core; the stub remains) |
| 40 tree algorithms | subset | built (tree/traversal, lca, structure_algo): traversals incl. Morris, Euler flatten, diameter, centers, binary lifting / Euler RMQ / Tarjan LCA, AHU, canonical hash, Prufer, Kirchhoff (int64, checked). Not built: tree_showcase (needs LinkCutTree, WaveletTree, SuffixTree; stub remains) |
| generic containers | subset | Option and Result enums, gstack_*, gsorted_* (Result and Option signatures), gfold and gcount_if with closure callbacks (instances named explicitly) |
| 42 errors | done | 8180..8199 |

There are no stub functions in the tree family: every documented class has real prefixed functions (see tree/*/INTERFACES.md). Documented items with no function: the async twins, VerkleTree, tree_showcase, ART, ConcurrentSkipList, aborting RadixHeap.push (reasons in the rows above).
Later (rigorous): model comparison against a sorted list, heap property checks, range query oracle, trie corpus, kd tree versus brute force on random sets, generic instances for float64 and uint64.

## Collections (formerly collections, documents std-data-structures-library offset 46 and std-data-structures-library offset 71)

Status words: `done` (the available subset of the section is built and tested), `subset` (part built, the rest named), `blocked-by-rung` (needs a language feature the bootstrap compiler lacks), `not-built` (writable at the current rung, not built yet), `informative`. Rungs are those of the language ladder (`2a` payload enums and `$match`, `2f` floating point, `3a` generics and traits, `3b` Option/Result and `?`, `5` classes and ownership, `6` closures, `7` `$stmac`, `8` atomics, threads and `$async`). Level 2 (payload enums, `$match`, method calls) is available in the bootstrap compiler but the module stays at `$lang: 1;` so it compiles at every level; payload enums would turn the status-plus-out-parameter forms into `Option`/`Result` style enums (`Bound`, `Entry`, `StealResult`) as thin wrappers over the present functions.

Generic spellings (`Vector[T]`, `HashMap[K, V, H]`, `OrderedMap[K, V, Cmp, A]`, ...) are **blocked by rung 3a** (generics): until then every container exists as stamped concrete instances for `uint64 int64 uint32 uint8` elements and keys (`collections/stamp.list`) and `str` keys (`StrMap`); map values are 64 bit words.

### std-data-structures-library.md

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-data-structures-library#47 | architecture, sub-namespaces | informative | the parts of this folder mirror the sub-namespaces (vec, deque, map, set, heap, flat; concurrent is not built) |
| std-data-structures-library#48 | contiguous and inline containers (heading) | subset | see 2.1 to 2.3.1 |
| std-data-structures-library#48.1 | `SmallVec[T, N]` | done | `SmallVec_<s>` with N = 8 (`COL_SMALLVEC_INLINE`), spill to twice N, demotion by `shrink_to_fit`; a variable N needs generics |
| std-data-structures-library#48.2 | `Deque[T]` | done | `Deque_<s>`, power of two ring |
| std-data-structures-library#48.3 | `SmallVec` and `Deque` full method surface | subset | built: new, with_capacity, len, get/set, first/last, push/try_push, pop, insert, remove, swap_remove, truncate, clear, reserve, shrink_to_fit, as_slice, swap, rotate, make_contiguous, front/back slices (the doc's `as_slices`), find, resize. Not built: `from_slice`, `from_array`, `from_vec`, `from_iter`, `extend` with iterators (slices are accepted), `insert_many`, `drain`, `retain` and `dedup` on `SmallVec`, `into_vec`, `into_inner`, `eq/cmp/hash`, `split_off`, `append`, `range`, `iter_mut`, `binary_search`, `partition_point`, `swap_remove_front/back` |
| std-data-structures-library#48.3.1 | `ArrayVec`, `FlatMap`, `FlatSet`, `Slab`, `EnumMap` | subset | `ArrayVec_<s>` (capacity 32), `FlatMap_<s>`, `FlatSet_<s>` done (`from_sorted_unique` answers `ERR_COLL_NOT_SORTED`, the doc's signature comment; the document names `ERR_STDCOL_ORDER_VIOLATION` for the same case in 10.3 and `ERR_CONTAINER_USAGE_INVALID_ARGUMENT` in the STL document: the three statements conflict, the signature comment is followed). `Slab` (generational handles) and `EnumMap` (needs `E::VARIANT_COUNT`) are not built (`Slab` is integer only and writable; deferred) |
| std-data-structures-library#49 | SwissTable `HashMap` | subset | `HashMap_<s>`: control bytes, 7 bit tags, load factor 0.875, triangular probing with a group width of one (the scalar fallback shape of the doc); SIMD group probing is not built (no vector types, rung 10) |
| std-data-structures-library#49.1 | `HashMap` full surface, `Entry` | subset | built: new, with_capacity, with_hasher, insert, get, get_mut, contains_key, remove, try_insert, reserve, try_reserve, shrink_to_fit, clear, iter (cursor), retain, eq, extend (`extend_from`), drain (`drain_next`), `entry_or_insert`, `and_modify`. Not built: `get_key_value`, `get_many_mut`, `remove_entry`, `reserve_async`, `or_insert_with*`, `or_default`, `keys/values` views, `from_iter`, the `Entry` enum itself (rung 2a), `Borrow` lookup |
| std-data-structures-library#49.2 | hashers, DoS resistance | subset | hasher function and seed are parameters; the per-table CSPRNG seed (`ERR_STDCOL_HASH_SEED`) needs `$std::random` (not built); `FoldHasher`, `Xxh3Hasher`, `IdentityHasher` are expressible through `with_hasher` (the hash module provides the functions); `OrderedFloat` needs floats |
| std-data-structures-library#50 | B-tree map | subset | `BTreeMap_<s>` over a B-tree of minimum degree 2 to 64 (default 11, the doc's `B = 11`) |
| std-data-structures-library#50.0 | `HashSet`, `BTreeSet` | subset | `HashSet_<s>` and `BTreeSet_<s>`; the set stores 64 bit slots (the doc's zero sized `$void` value needs generics) |
| std-data-structures-library#50.1 | `BTreeMap` full surface | subset | built: new, new_with_degree, insert, get, get_mut, contains_key, remove, first/last, pop_first/pop_last, next/prev/lower_bound/upper_bound (replace the cursors), range and try_range (copy into slices, both bounds with inclusive and exclusive forms), append, split_off, entry_or_insert, from_sorted (`ERR_COLL_NOT_SORTED`), validate. Not built: `Cursor`, `CursorMut`, `range_mut`, `retain`, `extend`, `with_fill`, `bulk_load_async`, `BTreeEntry` chain |
| std-data-structures-library#50.2 | set algebra | subset | `union`, `intersection`, `difference`, `symmetric_difference`, `is_subset`, `is_superset`, `is_disjoint` write into an initialised output set (eager, not lazy iterators); operators `\| & - ^` need traits |
| std-data-structures-library#51 | priority queues and concurrent containers (heading) | subset | see 5.1 to 5.5 |
| std-data-structures-library#51.1 | `BinaryHeap` | done | `Heap_<s>` |
| std-data-structures-library#51.2 | `RingBuffer` | subset | `RingBuffer_<s>`: Vyukov layout and algorithm with plain loads and stores (one thread); `new_spsc` accepted; the atomic operations are rung 8 |
| std-data-structures-library#51.3 | `BinaryHeap` full surface | subset | built: new_max, new_min, with_capacity, with_cmp, over, peek, len, push, pop, push_pop, replace_top, append, retain, clear, iter (`iter_get`), as_slice, from_slice (Floyd), into_sorted (the doc's `into_sorted_vec`). Not built: `peek_mut` guard (needs drop), `drain`, `into_iter_sorted`, `into_vec` (use `as_slice`) |
| std-data-structures-library#51.4 | concurrent containers | blocked-by-rung | `LockFreeQueue`, `ChaseLevWorkStealingDeque`, `ConcurrentHashMap`, `ConcurrentSkipListMap`, `CopyOnWriteList`, `BoundedQueue`, `LockFreeChannelRing`, `CachePaddedWorkerArray` need atomics, epoch reclamation and `$async` handles (rung 8); `RingBuffer` is the one member available |
| std-data-structures-library#51.5 | selection guide | informative | |
| std-data-structures-library#52 | `hash_map_rehash_fsm` | blocked-by-rung | `$stmac` is rung 7; the resize it models is built (`hm_resize`) and tested through the growth checks |
| std-data-structures-library#53 | concurrent stubs | blocked-by-rung | rung 8 |
| std-data-structures-library#54 | `$export` declarations | blocked-by-rung | export lists are rung 4a; every function of the module is visible to importers. The exported names are accounted here: `Vector` is `Vec_<s>`, `SmallVec` is `SmallVec_<s>`, `ArrayVec`, `Deque`, `HashMap`, `HashSet`, `BTreeMap`, `BTreeSet`, `FlatMap`, `FlatSet`, `RingBuffer` carry the suffix, `BinaryHeap` is `Heap_<s>`, `Slab`, `SlabKey`, `SlabEntry`, `EnumMap`, `Entry`, `Bound`, `StealResult`, `SwissTableControlByte`, `ConcurrentHashMap`, `ConcurrentSkipListMap`, `CopyOnWriteList`, `BoundedQueue`, `ChaseLevWorkStealingDeque`, `LockFreeChannelRing`, `CachePaddedWorkerArray`, `LockFreeQueue` and the six `$state_map_*` structs with `hash_map_rehash_fsm` are not built (see their sections) |
| std-data-structures-library#55 | practical examples | blocked-by-rung | use generic spellings, `at $env:`, format strings; their behaviour is covered by `tests/stdlib/data/structures/known_answers` |
| std-data-structures-library#56 | extended reference (heading) | subset | |
| std-data-structures-library#56.1 | `Vector`, `LockFreeQueue` | subset | `Vec_<s>` done (growable and over mode, sort, dedup, retain, binary_search additions); `LockFreeQueue` blocked (rung 8) |
| std-data-structures-library#56.2 | complexity matrix | informative | the model tests exercise the stated costs only functionally |
| std-data-structures-library#56.3 | error codes | done | `CollectionError` 13260..13267, `StdCollectionError` 13280..13287, numbers and names checked against the documents (`error_codes`); `ERR_STDCOL_CONCURRENT_MODIFICATION`, `_BAD_SHARD_COUNT`, `_STALE_KEY`, `_HASH_SEED`, `ERR_COLL_TIER_PIN`, `ERR_COLL_FROZEN`, `ERR_COLL_KEY_MISSING`, `ERR_COLL_CLOSED` are registered but no built function produces them (they belong to unbuilt types) |
| std-data-structures-library#56.4 | thread safety, ownership | informative | `$drop` of elements is not applicable to the integer element types |
| std-data-structures-library#56.5 | parity table | informative | |
| std-data-structures-library#56.6 | tests and benchmarks | subset | the differential tests against awk reference models run 700 to 1500 random operations per container and type including a hasher that sends every key into 4 chains (tombstone recycling); the 8 producer 8 consumer stress needs threads; benchmarks need `$bench` (rung 6) |

### std-data-structures-library.md

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-data-structures-library#47 | architecture, execution classes | informative | |
| std-data-structures-library#48.1 | `Counter` | not-built | needs an insertion ordered table (`most_common` ties keep first insertion order); writable on `HashCore` plus a key `Vec`; deferred |
| std-data-structures-library#48.2 | `OrderedDict` | not-built | an index table plus a linked arena; deferred (`DoublyList` and `HashMap` exist as the parts) |
| std-data-structures-library#48.3 | `defaultdict` | not-built | `entry_or_insert` is the building block; the factory is a function pointer |
| std-data-structures-library#48.4 | `ChainMap` | not-built | layers of maps; deferred |
| std-data-structures-library#48.5 | `namedtuple` | blocked-by-rung | `$comptime` type factory (rung 4b) |
| std-data-structures-library#48.6 | `BoundedDeque` | done | `BoundedDeque_<s>`: append, appendleft, pop, popleft, extend, extendleft, insert, rotate, remove, index, count, reverse, maxlen 0 and negative maxlen; `as_slices`/`make_contiguous` through the `Deque` functions; `copy` is not built |
| std-data-structures-library#48.7 | `UserDict`, `UserList`, `UserString` | blocked-by-rung | inheritance and overriding (rung 5) |
| std-data-structures-library#49 | the 26 abstract base traits | blocked-by-rung | traits and `$dyn` (rung 5a); the concrete containers of this module have the methods the ABCs name (`len`, `contains`, `get`, `iter_next`) under suffixed names |
| std-data-structures-library#50 | generator and coroutine state machines | blocked-by-rung | rung 7 and 8 |
| std-data-structures-library#51 | `$export` and usage example | blocked-by-rung | rung 4a |
| std-data-structures-library#52 | signature reference (heading) | subset | see 6.5 for `BoundedDeque`; the others are not built (2.1 to 2.4, 2.7) |
| std-data-structures-library#53 | worked examples | blocked-by-rung | generics, classes |
| std-data-structures-library#54 to #12 | mapping tables, rules, migration | informative | |
| std-data-structures-library#59 | extended reference (heading) | subset | |
| std-data-structures-library#59.2 | edge cases | subset | `BoundedDeque` edge cases built (maxlen 0, negative maxlen, full insert); the `Counter`, `ChainMap` rules wait for those types |
| std-data-structures-library#59.4 | `CollectionInterfaceError` | done | 13371..13376 numbers and names tested; the codes produced: `ERR_COLLECTION_INTERFACE_EMPTY_CONTAINER`, `_INVALID_ARGUMENT`, `_VALUE_NOT_FOUND` |
| std-data-structures-library#59.5 to #13.7 | thread safety, parity, performance | informative | |

### std-data-structures-library.md

| Section id | Topic | Status | Notes |
| :--- | :--- | :--- | :--- |
| std-data-structures-library#72 | architecture | informative | the doc says the STL `Vector` is the collections `Vector`: both are `Vec_<s>` here |
| std-data-structures-library#73.1 | `Vector[T, Alloc]` | subset | `Vec_<s>`: new, with_capacity, reserve, try_reserve, shrink_to_fit, resize, push/pop (the doc's `push_back`, `pop_back`), get (`at`), front/back (`first`/`last`), insert, erase (`remove`), swap_remove, assign (via `clear` and `extend`), swap, clear, as_slice. Not built: allocator parameter beyond the `Allocator` value, `emplace_back`, `insert_n`, `insert_range`, `append_range`, `erase_range`, `begin/end` iterators, `as_bytes`, `place` |
| std-data-structures-library#73.2 | `StaticArray` | subset | the native `Arr[T:N]` is the type; helper functions are not built |
| std-data-structures-library#73.3 | `DoublyList`, `ForwardList` | done | nodes from an `Allocator`, O(1) insert, erase, splice (whole list, one node, range), merge, reverse, unique, sort (stable merge sort), remove, remove_if; `ForwardList` without size. The allocator check answers 14084 |
| std-data-structures-library#73.4 | `ChunkedDeque` | not-built | the segmented block directory; `Deque_<s>` provides the same interface over one ring |
| std-data-structures-library#74 | ordered containers | subset | `BTreeMap_<s>`, `BTreeSet_<s>` serve as `OrderedMap` and `OrderedSet` (find, contains, lower_bound, upper_bound, erase, first/last, pop_first/last, merge through append). Not built: the red-black tree with stable nodes and the C++ invalidation guarantees, `OrderedMultiMap`, `OrderedMultiSet`, `NodeHandle`/`extract`, `equal_range`, transparent lookup |
| std-data-structures-library#75 | unordered containers | subset | `HashMap_<s>`, `HashSet_<s>` serve as `UnorderedMap` and `UnorderedSet`; `UnorderedMultiMap`, `UnorderedMultiSet`, `UnorderedNodeMap`, `rehash`, `load_factor` are not built |
| std-data-structures-library#76 | flat containers | subset | `FlatMap_<s>`, `FlatSet_<s>` serve as `FlatOrderedMap` and `FlatOrderedSet`; `extract`, `replace`, multi constructors not built |
| std-data-structures-library#77 | adaptors | done | `StackAdaptor_<s>`, `FifoQueue_<s>`, `PriorityQueue_<s>` (max heap, `new_min` for a min heap); the container type parameter is fixed (`Vec`, `Deque`, `Heap`); `peek_mut`, `append` not built |
| std-data-structures-library#78.1 | `BitSet` | done | `Bitset` with a size chosen at run time (`N` of the doc), all of the section except the operators and `iter_ones` (use `find_first`/`find_next`) |
| std-data-structures-library#78.2 | `Span` | subset | the native slice `&[T]` is the view; `first/last/subspan` helpers are not built |
| std-data-structures-library#78.3 | `Mdspan` | not-built | rank 2 row major view would be a stamped struct; deferred |
| std-data-structures-library#79 | allocators, comparators, hashers | blocked-by-rung | traits (rung 5a); the allocator model is the `std::mem` `Allocator` table, comparators are `less` function pointers (`Heap_<s>_with_cmp`), hashers are `hasher(key, seed)` function pointers |
| std-data-structures-library#80 | iterator invalidation state machine | blocked-by-rung | rung 7. Names: `container_iterator_invalidation_fsm`, the six `$state_container_*` structs |
| std-data-structures-library#81 | `$export` declarations | blocked-by-rung | rung 4a. Names accounted: `Vector` is `Vec_<s>`; `DoublyList`, `ForwardList`, `StackAdaptor`, `FifoQueue`, `PriorityQueue` carry the suffix; `BitSet` is `Bitset`; `FlatOrderedMap`, `FlatOrderedSet`, `OrderedMap`, `OrderedSet`, `UnorderedMap`, `UnorderedSet` map as in sections 3 to 5; `OrderedMultiMap`, `OrderedMultiSet`, `UnorderedMultiMap`, `UnorderedMultiSet`, `UnorderedNodeMap`, `NodeHandle`, `ListNode`, `ForwardNode`, `RbColor`, `ChunkedDeque`, `StaticArray`, `Span`, `Mdspan`, `dynamic_extent`, `Alloc`, `DefaultAllocator`, `ArenaAllocator`, `PoolAllocator` (the allocators live in `std::mem`), `Comparator` are not built (see their sections) |
| std-data-structures-library#82 | complexity, invalidation, `ContainerUsageError` | subset | `ContainerUsageError` 14080..14086 numbers and names tested; produced by built functions: out of range (14080), bitset overflow (14082), allocator mismatch (14084), empty adaptor pop (14085), invalid argument (14086); 14081 and 14083 belong to unbuilt functions (`max_size`, `erase_range`) |
| std-data-structures-library#83 | worked examples | blocked-by-rung | generics and classes; Dijkstra with the priority queue, the sieve with the bit set and the k-way merge are reproduced concretely in `known_answers` |
| std-data-structures-library#84 | parity and migration | informative | |
| std-data-structures-library#85 | tests and benchmarks | subset | the doc's own `$test` blocks (vector growth, bitset overflow, priority queue order) are reproduced as known answers; `$test` and `$bench` items are rung 6 |

Doc example census for these documents: `tests/stdlib/data/structures/doc_census.sh` (the same tool and classes as the other groups; almost every block uses classes, `Result[...]`, `Option[...]`, generics or `$stmac` and is therefore `gated`).

Beyond the documents: `Heap_<s>_is_heap`, `BTreeMap_<s>_validate`, `HashMap` `hm_tombstones`, `Vec_<s>_sort/dedup/binary_search/lower_bound` exist for the tests and as small conveniences; the sort is a heap sort (not stable); `DoublyList` and `ForwardList` sorts are stable.

State machine struct names of the documents (all blocked-by-rung 7, not built): $state_map_idle, $state_map_probing, $state_map_load_exceeded, $state_map_allocating_table, $state_map_migrating_keys, $state_map_complete, $state_container_empty, $state_container_populated, $state_container_reallocating, $state_container_it_invalidated, $state_container_moved_from, $state_container_span_borrowed.

Filled with the ladder (level 8): generic containers `GVec[T]` and `GRing[T]` over caller buffers with closure find, retain and sort_by are in `collection_generic.vtra`; the growable and hashed containers keep the stamped instances (allocation and traits on generic instances are not built).

### Ordered containers and abstract interfaces (parts `ordered`, `containers`, `abstract_table`, `abstract_traits`)

This section is the status list formerly kept for the separate ordered and abstract interface module, now parts of this module; it supersedes the `not-built` rows of std-data-structures-library for the same sections (2.1 to 2.4 and 3 of the former abstract collections document, now sections 12 to 15 of std-data-structures-library.md).

Rigorous tests still to write: differential tests of OrdTable against an awk model under random operations, saturation edges of Counter, Python parity vectors for Counter operators and ChainMap iteration order.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 Counter | subset | update, subtract, total, elements, most and least common (quadratic selection, stable), unary plus and minus, intersect, union, sub, subset, fromkeys error; operators and iterables are function forms |
| 2.2 OrderedDict | subset | put, put_first, remove, move_to_end, popitem, first/last ids, equality, merge; `reversed` is the id walk backwards |
| 2.3 defaultdict | subset | factory function pointer over uint64 |
| 2.4 ChainMap | subset | four layers, new_child, parents, flatten |
| 2.5 namedtuple, 2.7 User* | blocked | `$comptime` type factory, inheritance |
| 2.6 BoundedDeque | done | in `collections` |
| 3 abstract interface traits | subset | `$trait` Sized, Container, Mapping with impls for OrdTable, Counter, DefaultDict and bounded helpers (`abstract_traits`, level 8); data tables, conformance, inference, registration; traits and `$dyn` dispatch blocked |
| 4 generator and coroutine machines | blocked | `$stmac`, async |
| `str` keys | not-built | OrdTable keys are words (collections has `StrMap`) |
| 13.4 errors | done | in `collection_errors` |

## Fixed capacity standard style containers (formerly the standard style container package, offset 71)

Rigorous tests still to write: differential tests of the multi containers against awk models, hash collision stress for UMultiStr (a hasher forced to few buckets), arena exhaustion and erase leaks (erased string bytes are not reclaimed).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 73.1, 73.3, 74 to 77, 78.1 | done in the collection parts | see the collections section of this file |
| 73.2 StaticArray | subset | fill, at, front, back, swap, map, eq, cmp, hash; `to_array_ref` blocked |
| 73.4 ChunkedDeque | not-built | `Deque` covers the interface |
| 74 OrderedMultiMap, OrderedMultiSet | subset | sorted array, uint64 keys; no NodeHandle, no red-black tree |
| 75 UnorderedMultiMap, UnorderedMultiSet | subset | uint64 and byte string keys; UnorderedNodeMap not built |
| 78.2 Span, 78.3 Mdspan | subset | checked views, rank 2, three layouts |
| 79, 80, 81, 83 | blocked | traits, `$stmac`, export lists, generics |

| std-data-structures-library#78.2 generic | done (`span_view_generic`, level 8) | `span_first`, `span_last`, `span_subspan`, `static_array_fill`, `static_array_fill_by`, `static_array_swap_with`, `mdspan_at`, `mdspan_set` over any element type |

## Stack (formerly the stack package; no std document, the convention document is the specification)

Rigorous tests still to write: every error word, fixed mode, growth, marks, monotonic pushes with structs, comparison with a reference.

| Item | Status | Notes |
| :--- | :--- | :--- |
| header, modes, capacity policy, push, pop, peek, swap, dup, rot, over, batch, mark, rollback, frames, monotonic inc and dec | done | caller buffers |
| with_tier, push_async, pop_async, close, mpmc elimination array, 128 bit CAS, drain and iterators, from_list, into_list, monotonic_by closure, emplace | blocked | need allocator, async, atomics, closures |
| merge into data_structures | done | parts `stack_header` and `stack_ops` |

## Heap queue (formerly the heap part of std-data-structures-library, offset 86)

| Doc section | Status | Note |
| :--- | :--- | :--- |
| 88.1 heapq functions | subset | int64 in `sequence_heap`; any element type with a `less` closure in `sequence_heap_generic` (`sequence_heap_push_by`, `sequence_heap_pop_by`, `sequence_heapify_by`, `sequence_heap_sort_by`); `sequence_heap_merge` takes two slices, not k iterators; a closure cannot capture a closure parameter (compiler request) |
| 88.2 MinHeap | subset | record + functions; `into_sorted` drains into a slice |
| 89 errors | subset | local codes (band numbers pending); `ERR_HEAP_NOT_ORDERED` not built |

Rigorous tests later: 1000 item random drains, ties stability, k-way merge, bounds.

Compiler request noted: a closure body cannot call a captured closure parameter (`called value is not a function pointer`), so `sequence_heap_sort_by` uses a dedicated max sift.
