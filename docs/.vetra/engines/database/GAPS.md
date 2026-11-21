# database engine: status of the document sections

`done`, `subset`, `blocked` (needs hardware, the operating system or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in `tests/engines/<engine>/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 12 errors E8560..E8575 | done | constants plus local not-implemented 8576 |
| 8.1 page layout, 8.2 WAL header | done | little-endian encode and decode, CRC32C seal and verify, slot array; no compaction, no FSM tree, no encryption |
| 9 MVCC visibility, isolation, SSI test, retry backoff, locks | subset | pure rules; no jitter |
| 9 version store | subset | store.vtra: versions per key with begin and end timestamps, first committer wins, vacuum by horizon; flat array scan, no undo chains |
| 9 deadlock | subset | optimizer.vtra dbe_wfg_victim: transitive closure over an edge list, up to 64 transactions, youngest victim; not Tarjan |
| 3 B+Tree | subset | dbe_btree_*: order 8 tree in a caller slab, top-down split, leaf chain range scan; delete without rebalancing, no ART, no page I/O |
| 3 LSM | subset | dbe_lsm_*: sorted memtable plus one run, tombstones, flush and compact; single level, no bloom filters |
| 3 buffer pool | subset | clock sweep with pins over a slab; no I/O, no dirty tracking |
| 10 optimizer cost | subset | float64 unit costs, scan and join choice, histogram range selectivity; no join ordering search, no statistics collection |
| 11.2 SQL type sizes | subset | fixed-size types only |
| 10 SQL parser, executor, 11 wire protocols, 7 async I/O, group commit, WAL flush, recovery, checkpoint, 2PC, graph traversal | blocked | stubs dbe_open ... dbe_prepare_transaction answer ERR_DBE_NOT_IMPLEMENTED |

Rigorous tests (tests/engines/database): page and WAL layout with independent CRC32C vectors and bit flip fuzz, B+tree, LSM, version store and buffer pool against Python models over fixed-seed operation streams, wait-for graph closure, lock matrix against the PostgreSQL table, float cost model against Python math (the ln and log2 series are accurate to about 2e-7), mutation_check.sh.
