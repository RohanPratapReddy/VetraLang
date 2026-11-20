# sys_storage_distrib: status

Rigorous tests still to write: CRC16 and slot corpus against Redis, snowflake layout and rollback table, quorum matrix, multipart part order and range tables, vector index recall, replicated log corpus.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 two tier cache | blocked | needs generics, clocks, threads; stub answers unavailable |
| 3.1 sharding router | subset | hash slot routing and epoch check; range and directory strategies, scatter gather blocked |
| 3.2 id generators | subset | snowflake and tsid packing; uuid v7, ulid generation blocked (clock, random) |
| 4 vector index | blocked | floats |
| 4A blob multipart | subset | range and part order checks; transport, etag blocked |
| 4B replicated log | subset | quorum arithmetic; log, WAL, snapshots blocked |
| 5 state machine | blocked | not built |
| 8 error model | done | codes as status constants |

Added in `rich.vtra` (`$lang: 9`): flat vector index with euclidean distance (floats), `StoreBackend` trait with a direct mapped cache tier, `store_commit_index`, `store_ewma`, typed results. Still blocked: threaded two tier cache, blob transport, WAL and snapshots, range sharding. Stubs removed: 3 (vector index, cache interface, commit index).
