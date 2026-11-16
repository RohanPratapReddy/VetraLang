# regex_parser engine: status of the document sections

`done`, `subset`, `blocked` (needs a language feature, hardware or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property tests, the `$stmac` state tables; the smoke case in `tests/engines/regex_parser/` is a few known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 12 errors E9290..E9299 | done | constants plus local not-implemented 9309 (no registry slot yet) |
| 2.1 divergence rule, 3.1 counters, 5.3 persistence | subset | integer rules only (rgx_is_div, rgx_catch_next, rgx_persistence_step); node structs with hash tables and vector stores blocked on generics |
| 4 greedy partition, 8.1 dispatch | subset | rgx_group_size, rgx_dispatch_model; no worker pools |
| 11 flat DFA scan | subset | single-thread table scan (longest match, find, count); no SIMD, no prefilter |
| 2 lexer, parser, D-FSA build, 7 recurrent memory, 9 arbitration, 10 state machine, 14 streaming | blocked | stubs rgx_compile ... rgx_worker_pool_scan answer ERR_RGX_NOT_IMPLEMENTED; std/core regex remains the matcher until the builder exists |
| rules tables (docs/others/regex-rules.md) | blocked | not transcribed; rules/ folder not created |
