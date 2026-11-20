# trees_containers: coverage of std-trees-containers-library

Compiled at language level eight; callers build with `--lang 8`.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 balanced and order statistic trees | subset | sorted array ordered map; AVL (avl_*, verify_avl_invariant) and treap (treap_*) over index node tables; red black, splay, rope stubs |
| 3 B-tree, van Emde Boas, wavelet | stub | |
| 4 tries, suffix structures | subset | a..z prefix trie; radix, ternary, suffix tree and array stubs |
| 5 heaps | subset | d-ary heap, decrease key, heapify, sort; binomial, Fibonacci, pairing, radix stubs |
| 6 range trees | subset | Fenwick, iterative segment tree (sum and min), sparse table, rollback disjoint set; lazy, persistent, link cut, HLD stubs |
| 7 spatial | subset | two dimensional float64 kd tree (kd_build, kd_nearest, kd_knn, kd_query_rect, kd_query_radius); R tree, octree, BVH stubs |
| 8 Merkle, immutable, disjoint set | subset | disjoint set forest with rollback; Merkle needs the hash module (stub) |
| 9 tree algorithms | subset | depth, subtree size, lca, height over parent arrays |
| generic containers | subset | Option and Result enums, gstack_*, gsorted_* (Result and Option signatures), gfold and gcount_if with closure callbacks (instances named explicitly) |
| 11 errors | done | 8180..8199 |

Every other documented class or method exists as a stub answering ERR_TREE_NOT_IMPLEMENTED (parts/stubs.vtra); the spatial and balanced tree functions use prefixed names (kd_, avl_, treap_).
Later (rigorous): model comparison against a sorted list, heap property checks, range query oracle, trie corpus, kd tree versus brute force on random sets, generic instances for float64 and uint64.
