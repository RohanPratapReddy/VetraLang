# airllm: status of the document

Rigorous tests still to write: ring state machine over all transitions, KV tier and size tables, crc32c against reference vectors.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 motivation, 2 bootstrap and topology directives | blocked | `$vmem`, `$pu`, `$store`, `$tc` directives |
| 3 shard manifest and succinct store | subset | layer byte sizes, budget check, crc32c; split and store IO stub |
| 4 vmem ring arena | subset | slot table with epochs; HugePage memory blocked |
| 5 compression and fused dequant gemm | subset | sizes only; kernels blocked (GPU) |
| 6 streaming pipeline | blocked | `$pl` `$ppl` directives, DMA |
| 7 model zoo and MoE | subset | arch range check, expert check; model classes blocked |
| 8 tiered KV cache | subset | page and byte math, tier choice, tail crop rule |
| 9 layer wise training | stub | `alm_train_layerwise` |
| 10 swarm | stub | `alm_swarm_dispatch` |
| 11 state machine, errors, exports | subset | table state machine, error band; `$export` surface blocked |
| 12 examples and tests | blocked | need hardware |
