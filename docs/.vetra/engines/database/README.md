# database engine

Storage engine formats (page, WAL), MVCC rules and error band. Implemented in Vetra from `docs/engines/database-engine.md`: error band, configuration and id tables, pure integer logic, and stubs that answer the registered not-implemented status where floats, sockets, SIMD, async or hardware are required.

| Path | Content |
| :-- | :-- |
| `src/database.vtra` | facade; parts in `src/database/` |
| `src/database/INTERFACES.md`, `GAPS.md` | function lists and conventions; status per document section |
| `src/database/pipeline.tbl` | pipeline and state table (name, execution class, built or stub) |

Smoke test: `sh tests/engines/database/run.sh` (import root `ed`).
