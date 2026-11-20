# cache_model_state_and_prompt gaps
| Section | Status |
| :--- | :--- |
| 1.1 schema | done (names of numbered formats spell digits) |
| 1.2 ModelStateCache, builder | subset: counters, no tensors, 4 x 4 slots |
| 2 presets, 3.1 concrete caches | subset: eight presets plus paged cache; offloaded and quantized storage are flags only |
| 4 ten operations | done on the counter model; async offload and prefetch blocked (stubs) |
| 5 patterns, 6 pitfalls | subset: boundary check, prefix length, mutation guard, rope guard; disk save and load blocked |
Rigorous tests later: crop vs recompute equivalence, ring rollback depth, reorder permutations.
