# Debug module: status per section of std-debug-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 3 interactive stepping, breakpoint hook, REPL map | blocked | design only: engine integration (`vetra debug`), link only |
| 4.1 show | subset | printer functions with caller supplied source text; `show_all`, `$release` identity and the span intrinsic need compiler support (requests table) |
| 4.2 pretty | subset | flat node tree, width layout, limits and omitted counts; `<cycle>` only by depth; no generic `Debug` dispatch, no 5 ms formatter budget |
| 5 rich tracebacks | blocked | needs the frame table of the runtime |
| 6 tracing | subset | events, ring sink (both drop policies), filters (level, tag glob, kinds), session machine; no probe installation, no file sinks |
| 7 remote agent, DAP | blocked | design only |
| 8 post-mortem | subset | policy, non re-entrant state, record, report text, dump names; the panic hook and dump file belong to the runtime |
| 9 core and checkpoint inspection | blocked | links only |
| 10 assert and log helpers | subset | `debug_assert_true`, `debug_assert_eq_int`, `RateLimit`; no build profile control |
| 11 replay hooks | subset | scopes, marks (4 KiB cap), nondeterminism log with divergence detection; the TTD engine is outside |
| 12 redaction | subset | name, type, value shape (JWT, AWS key id, GitHub token, PEM), region rule table; fail closed; no regex engine rules |
| 13 state machine | done | seven transitions, probes removed before CLOSED |
| 14 errors | done | all statuses declared, the ones the code can raise are used |

Tests still needed (final pass): redaction fuzz with secrets in every position (X7), pretty printer width properties, ring wrap property, filter grammar table, replay log round trip with hostile sizes, golden outputs for show.
