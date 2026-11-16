# regex_parser engine

Regex engine configuration, divergence rules and a flat DFA scanner. Implemented in Vetra from `docs/engines/regex-parser-engine.md`: error band, configuration and id tables, pure integer logic, and stubs that answer the registered not-implemented status where floats, sockets, SIMD, async or hardware are required.

| Path | Content |
| :-- | :-- |
| `src/regex_parser.vtra` | facade; parts in `src/regex_parser/` |
| `src/regex_parser/INTERFACES.md`, `GAPS.md` | function lists and conventions; status per document section |
| `src/regex_parser/pipeline.tbl` | pipeline and state table (name, execution class, built or stub) |

Smoke test: `sh tests/engines/regex_parser/run.sh` (import root `er`).
