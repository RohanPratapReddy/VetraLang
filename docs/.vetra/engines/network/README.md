# network engine

Network engine policies, strict HTTP/1.1 scanning and HPACK integers. Implemented in Vetra from `docs/engines/network-engine.md`: error band, configuration and id tables, pure integer logic, and stubs that answer the registered not-implemented status where floats, sockets, SIMD, async or hardware are required.

| Path | Content |
| :-- | :-- |
| `src/network.vtra` | facade; parts in `src/network/` |
| `src/network/INTERFACES.md`, `GAPS.md` | function lists and conventions; status per document section |
| `src/network/pipeline.tbl` | pipeline and state table (name, execution class, built or stub) |

Smoke test: `sh tests/engines/network/run.sh` (import root `en`).
