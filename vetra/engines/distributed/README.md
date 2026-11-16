# distributed engine

Raft rules, logical clocks and partitioning. Implemented in Vetra from `docs/engines/networking-and-distributed.md`: error band, configuration and id tables, pure integer logic, and stubs that answer the registered not-implemented status where floats, sockets, SIMD, async or hardware are required.

| Path | Content |
| :-- | :-- |
| `src/distributed.vtra` | facade; parts in `src/distributed/` |
| `src/distributed/INTERFACES.md`, `GAPS.md` | function lists and conventions; status per document section |
| `src/distributed/pipeline.tbl` | pipeline and state table (name, execution class, built or stub) |

Smoke test: `sh tests/engines/distributed/run.sh` (import root `ex`).
