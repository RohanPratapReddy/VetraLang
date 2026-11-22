# execution engine: status

Rigorous tests: written (tests/platform/vvm/executor/rigorous_*: known answers, tables, seeded differential runs, mutation.sh); remaining gaps are the blocked rows below.

| Section | Status | Notes |
| :-- | :-- | :-- |
| 1.2 boot lifecycle | subset | `exec_boot` maps a six region tier arena and reads the cpu mask (sched_getaffinity); no NUMA binding, no MPK, no `$pu` binding |
| 2.2 tiers, 2.4 page_migrate | subset | design points and price; `exec_page_migrate` copies the pages between tier regions of the arena and releases the source (madvise); no move_pages across real NUMA nodes (the host has one) |
| 3 models SISE SIME MISE MIME | subset | selection and vote logic; `exec_dispatch` runs a task on the real worker pool: one stream (SISE, SIME), three voted streams (MISE), one per worker (MIME); no vector kernels, no handles |
| 4 traffic controller | subset | watermark and clone policy; no rings, no telemetry sampling, no DMA arbitration |
| 5 cache controllers (CAT, flush) | blocked | needs hardware |
| 17 ExecEngineError | done | 9440..9457 plus 9459; 9459 stays registered but no function answers it any more (9458 free) |
| worker pools | subset | kernel threads over clone and futex (`exec_pool_start/stop`), at most 64 workers, 256 KiB stacks with a guard page; GIL, DLPack, foreign libs: blocked, not part of this host |
| checkpoint | subset | `exec_checkpoint` copies the arena into a memory file with a checksummed header, floor of 250 ms between two; `exec_restore` verifies and reads it back; not wired to the interpreter image or the runtime options |
| typed part (level 8) | done | `ExecHost` trait with `LocalHost` (the host functions), `exec_bring_up`, `exec_migrate`, floating tolerance vote `exec_vote_float` (float64), `exec_fill_ratio`, `ExecJob` poll future |
