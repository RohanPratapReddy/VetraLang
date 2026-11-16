# flowchart_parser engine: status of the document sections

`done`, `subset`, `blocked` (needs hardware, the operating system or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in `tests/engines/<engine>/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 8.2 errors E9270..E9289 and overflow variants | done | overflow numbers kept as 927000000 + n |
| 3.4 header, shapes, links, limits | done | recognisers plus the statement parser fpe_parse_graph (parse.vtra): chains, `A & B`, labels (pipe and dash forms), quoted labels, subgraph counting, skipped style lines; subgraph membership and styling are not modeled; fpe_parse stays a placeholder stub for the smoke |
| 5.1 SCC, 5.2 dominators | done | linear Tarjan and Cooper Harvey Kennedy over edge arrays, iterative (scc.vtra); closure forms up to 32 nodes remain in graph.vtra |
| 6 layout | subset | layered layout with DFS back-edge removal, barycenter sweeps, float64 coordinates, four directions (layout.vtra); no dummy nodes for long edges, no crossing minimization beyond four sweeps, no edge routing |
| 6 render | subset | DOT and SVG text (render.vtra); no ANSI, no styling |
| 5.3 borrow check, 5.4 ports, 5.5 and 5.6 passes, 5.7 code nodes | blocked | stubs |
| 3.1 SIMD prescan, 4 EBNF parser and recovery, 6 lowering, 7 and 7A state machines, 8.1 incremental reparse | blocked | stubs answer ERR_FPE_NOT_IMPLEMENTED (local 9299) |
| rules tables (docs/others/flowchart-rules.md) | blocked | not transcribed; rules/ folder not created |

Rigorous tests (tests/engines/flowchart_parser): Mermaid text generated from a model and parsed back (nodes, labels, shapes, links, groups, comments, CRLF), lexer tables, closure SCC and dominator forms against Python reachability, Tarjan and dominator tree on random graphs, layout invariants and DAG layer counts against longest path, exact DOT and SVG text, output truncation, limits, mutation_check.sh. Known limit: for the horizontal directions (LR, RL) the layer gap is fixed at fifty units, so wide labels of adjacent layers can overlap in the rendered boxes.
