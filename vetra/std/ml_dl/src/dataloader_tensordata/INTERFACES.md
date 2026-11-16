# dataloader_tensordata module: interfaces and conventions

Facade `../dataloader_tensordata.vtra`, parts `core` and `generic`. Import `$import: $sm::dataloader_tensordata;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 8400..8499). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

tdl_num_batches, tdl_batch_bounds, tdl_iota, tdl_shuffle, tdl_shard_bounds, tdl_bucket_of, tdl_worker_spawn (stub).

Float part `generic` (language level 8): generic tdl_gather, tdl_map, tdl_filter, tdl_fold, tdl_batch_map over closures, collation, weighted sampling; the module compiles at level eight (importers too); tdl_worker_spawn stays a stub.
