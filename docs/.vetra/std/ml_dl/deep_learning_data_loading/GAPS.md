# deep_learning_data_loading: gaps

## data loading (parts `data_loading_core`, `data_loading_generic`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 datasets and containers | subset | generic gather, map, filter, fold over slices with closures (generic.vtra, level eight); container classes and traits not built |
| 3 samplers, bucketed batching | subset | index shuffle, batch and shard bounds, length bucket id; weighted and distributed samplers beyond shard bounds not built |
| 4 DataLoader workers, collation, prefetch | blocked | threads and `$vmem` prefetch; `tdl_worker_spawn` is not built (needs threads) |
| 5 tf.data parity | subset | map, filter, fold, batch map through closures; no prefetch, cache, interleave |
| 6 storage backends, DataPipe | blocked | OS and float tensor payloads |
| 7 lifecycle and checkpoints | blocked | state machine directive and storage |
