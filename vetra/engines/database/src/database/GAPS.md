# database engine: status of the document sections

`done`, `subset`, `blocked` (needs a language feature, hardware or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property tests, the `$stmac` state tables; the smoke case in `tests/engines/database/` is a few known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 12 errors E8560..E8575 | done | constants plus local not-implemented 8576 |
| 8.1 page layout, 8.2 WAL header | done | little-endian encode and decode, CRC32C seal and verify (std/core hash), slot array insert and lookup; no compaction, no FSM tree, no encryption |
| 9 MVCC visibility, isolation, SSI test, retry backoff, locks, deadlock | subset | pure rules; no version store, no wait-for graph by Tarjan (repeated reachability up to 16 transactions), no jitter |
| 11.2 SQL type sizes | subset | fixed-size types only |
| 3 B+Tree, ART, LSM, buffer pool, 10 SQL parser, optimizer, executor, 11 wire protocols, 7 async I/O, group commit, recovery, 2PC | blocked | stubs dbe_open ... dbe_prepare_transaction answer ERR_DBE_NOT_IMPLEMENTED |
