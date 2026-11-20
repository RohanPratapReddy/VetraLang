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
| 12 hash and probabilistic | subset: Bloom, CountMin, HyperLogLog; others stub (RobinHood is dsa) |
| 13 to 9 string, spatial, graph containers, STL and polyglot maps | DSU done; rest stub |
Rigorous tests later: false positive rate, sketch error bounds, segment tree vs brute force.

## Graph stores (formerly std-graph-tree-library, offset 17)

Status: `done`, `subset`, `blocked`, `later` (rigorous work for a later pass).

| Section | Status | Notes |
| :--- | :--- | :--- |
| 19 containers (Graph, DiGraph, Multi, DAG, Bipartite, Hyper, PropertyGraph) | subset | dense id CSR store plus DAG cycle guard and topological order; attribute maps, multigraph, hypergraph blocked (generics, dicts) |
| 20 stores (CSR, PMA, bit matrix) | subset | static CSR build, degree, neighbor, has_edge, transpose; PMA and bit matrix later |
| 21 views | later | |
| 22 formats | subset | edge list reader and writer done; every other format answers ERR_GRAPH_STORE_NOT_IMPLEMENTED (blocked: floats, strings, mmap) |
| 23 GraphCore trait, attribute views | blocked | traits, generics |
| 24 operators | subset | relabel check and rewrite, disjoint check, line graph and complement sizes; products, contraction later |
| 26 errors | done | 8160..8177 plus 8178 capacity, 8179 not implemented (own additions) |
| 27 vmem tiers, 11 state machine | blocked | compiler request |

Later (rigorous): CSR round trips against a model, malformed edge list corpus, DAG cycle guard properties, error code coverage.

## Tree containers (formerly std-trees-containers-library, offset 31)

Compiled at language level eight; callers build with `--lang 8`.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 33 balanced and order statistic trees | subset | sorted array ordered map; AVL (avl_*, verify_avl_invariant) and treap (treap_*) over index node tables; red black, splay, rope stubs |
| 34 B-tree, van Emde Boas, wavelet | stub | |
| 35 tries, suffix structures | subset | a..z prefix trie; radix, ternary, suffix tree and array stubs |
| 36 heaps | subset | d-ary heap, decrease key, heapify, sort; binomial, Fibonacci, pairing, radix stubs |
| 37 range trees | subset | Fenwick, iterative segment tree (sum and min), sparse table, rollback disjoint set; lazy, persistent, link cut, HLD stubs |
| 38 spatial | subset | two dimensional float64 kd tree (kd_build, kd_nearest, kd_knn, kd_query_rect, kd_query_radius); R tree, octree, BVH stubs |
| 39 Merkle, immutable, disjoint set | subset | disjoint set forest with rollback; Merkle needs the hash module (stub) |
| 40 tree algorithms | subset | depth, subtree size, lca, height over parent arrays |
| generic containers | subset | Option and Result enums, gstack_*, gsorted_* (Result and Option signatures), gfold and gcount_if with closure callbacks (instances named explicitly) |
| 42 errors | done | 8180..8199 |

Every other documented class or method exists as a stub answering ERR_TREE_NOT_IMPLEMENTED (parts/stubs.vtra); the spatial and balanced tree functions use prefixed names (kd_, avl_, treap_).
Later (rigorous): model comparison against a sorted list, heap property checks, range query oracle, trie corpus, kd tree versus brute force on random sets, generic instances for float64 and uint64.
