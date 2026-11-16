# dataloader_tensordata: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 datasets and containers | blocked | generics and traits for `Dataset[T]` |
| 3 samplers, bucketed batching | subset | index shuffle, batch and shard bounds, length bucket id; weighted and distributed samplers beyond shard bounds not built |
| 4 DataLoader workers, collation, prefetch | blocked | threads and `$vmem` prefetch; `tdl_worker_spawn` stub |
| 5 tf.data parity | blocked | closures and generic datasets |
| 6 storage backends, DataPipe | blocked | OS and float tensor payloads |
| 7 lifecycle and checkpoints | blocked | state machine directive and storage |
