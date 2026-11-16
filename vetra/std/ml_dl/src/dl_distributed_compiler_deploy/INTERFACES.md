# dl_distributed_compiler_deploy module: interfaces and conventions

Facade `../dl_distributed_compiler_deploy.vtra`, parts `core` and `coll`. Import `$import: $sm::dl_distributed_compiler_deploy;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 6200..6239). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

dist_group_check, dist_chunk_bounds, dist_ring_send_peer/recv_peer/chunk, dist_tp_shard, dist_pp_stage, dist_all_reduce replaced by real functions (level six, float64).

Float part `coll` (language level 6): in process ring all_reduce, broadcast, reduce, all_gather, ddp average over float64 rank buffers.
