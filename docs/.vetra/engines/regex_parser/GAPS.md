# regex_parser engine: status of the document sections

`done`, `subset`, `blocked` (needs hardware, the operating system or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in `tests/engines/<engine>/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 12 errors E9290..E9299 | done | constants plus local not-implemented 9309 (no registry slot yet) |
| 2.1 divergence rule, 3.1 counters, 5.3 persistence, 4 partition, 8.1 dispatch | subset | integer rules (config.vtra) |
| 2 lexer and parser | subset | regex.vtra: literals, classes, escapes d w s, anchors, groups, alternation, counted and lazy quantifiers; backreferences, lookaround, word boundaries, possessive: ERR_RGX_UNSUPPORTED_FEATURE; no Unicode classes, no flags |
| matching | subset | backtracking matcher with captures and step budget, NFA longest match, Option and Result entry points (RgxOpt, RgxRes) |
| 11 flat DFA | subset | subset construction (rgx_dfa_build, no anchors) feeding the existing table scanner; streaming feed over the table; literal prefix prefilter |
| 7 recurrent memory, 9 arbitration, 10 state machine, 14 streaming windows, SIMD, GPU, worker pools, D-FSA build, regex sets | blocked | stubs rgx_compile (legacy placeholder kept for the smoke) ... rgx_worker_pool_scan answer ERR_RGX_NOT_IMPLEMENTED |
| rules tables (docs/others/regex-rules.md) | blocked | not transcribed; rules/ folder not created |

Rigorous tests (tests/engines/regex_parser): differential against Python `re` over fixed-seed random patterns (leftmost match and group one captures), against exact leftmost-longest for the NFA and the flat DFA, empty-iteration loops, every error code and limit, integer rules, mutation_check.sh. Known limits: a pattern that needs more than the program capacity answers ERR_RGX_SIZE_LIMIT; nested depth above one hundred groups answers ERR_RGX_NEST_LIMIT (alternation chains count as depth too).
