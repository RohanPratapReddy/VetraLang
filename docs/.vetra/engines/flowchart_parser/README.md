# flowchart_parser engine

Flowchart lexical recognisers, limits and CFG checks. Implemented in Vetra from `docs/engines/flowchart-parser-engine.md`: error band, configuration and id tables, pure integer logic, and stubs that answer the registered not-implemented status where floats, sockets, SIMD, async or hardware are required.

| Path | Content |
| :-- | :-- |
| `src/flowchart_parser.vtra` | facade; parts in `src/flowchart_parser/` |
| `src/flowchart_parser/INTERFACES.md`, `GAPS.md` | function lists and conventions; status per document section |
| `src/flowchart_parser/pipeline.tbl` | pipeline and state table (name, execution class, built or stub) |

Smoke test: `sh tests/engines/flowchart_parser/run.sh` (import root `ef`).
