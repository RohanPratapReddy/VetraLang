# trees_containers: coverage of std-trees-containers-library

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 balanced and order statistic trees | subset | sorted array ordered map (insert, find, erase, rank, select, floor, ceiling); AVL, red black, splay, treap, rope stubs (blocked: generics, pointer nodes) |
| 3 B-tree, van Emde Boas, wavelet | stub | |
| 4 tries, suffix structures | subset | a..z prefix trie; radix, ternary, suffix tree and array stubs |
| 5 heaps | subset | d-ary heap, decrease key, heapify, sort; binomial, Fibonacci, pairing, radix stubs |
| 6 range trees | subset | Fenwick, iterative segment tree (sum and min), sparse table, rollback disjoint set; lazy, persistent, link cut, HLD stubs |
| 7 spatial | stub | floats |
| 8 Merkle, immutable, disjoint set | subset | disjoint set forest with rollback; Merkle needs the hash module (stub) |
| 9 tree algorithms | subset | depth, subtree size, lca, height over parent arrays |
| 11 errors | done | 8180..8199 |

Every other documented class or method exists as a stub answering ERR_TREE_NOT_IMPLEMENTED (parts/stubs.vtra).
Later (rigorous): model comparison against a sorted list, heap property checks, range query oracle, trie corpus.
