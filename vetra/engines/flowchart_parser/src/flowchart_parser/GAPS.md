# flowchart_parser engine: status of the document sections

`done`, `subset`, `blocked` (needs a language feature, hardware or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property tests, the `$stmac` state tables; the smoke case in `tests/engines/flowchart_parser/` is a few known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 8.2 errors E9270..E9289 and overflow variants | done | overflow numbers kept as 927000000 + n |
| 3.4.1 header and direction, 3.4.2 shapes, 3.4.3 links | subset | recognisers over a byte buffer (fpe_parse_header, fpe_shape_open, fpe_shape_closes, fpe_link_scan); no labels, groups, subgraphs, styling, frontmatter |
| 3.4.5 limits | done | FpeLimits defaults and Mermaid profile |
| 5.1 Tarjan SCC, 5.2 dominators | subset | transitive closure forms up to 32 nodes (cubic); O(V+E) Tarjan and Lengauer-Tarjan blocked on recursion and dynamic arrays |
| 5.3 borrow check, 5.4 ports, 5.5 and 5.6 passes, 5.7 code nodes | blocked | stubs |
| 3.1 SIMD prescan, 4 EBNF parser and recovery, 6 lowering and Sugiyama layout, 7 and 7A state machines, 8.1 incremental reparse | blocked | stubs answer ERR_FPE_NOT_IMPLEMENTED (local 9299, the last classic slot is taken by no variant) |
| rules tables (docs/others/flowchart-rules.md) | blocked | not transcribed; rules/ folder not created |
