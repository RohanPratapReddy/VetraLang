# backprop_wube engine

Weights update rules in Q16 fixed point (clipping, SGD, scaler, schedules, checkpoint segments). Implemented in Vetra from `docs/engines/weights-update-and-backpropagation-engine.md`: error band, configuration and id tables, pure integer logic, and stubs that answer the registered not-implemented status where floats, sockets, SIMD, async or hardware are required.

| Path | Content |
| :-- | :-- |
| `src/backprop_wube.vtra` | facade; parts in `src/backprop_wube/` |
| `src/backprop_wube/INTERFACES.md`, `GAPS.md` | function lists and conventions; status per document section |
| `src/backprop_wube/pipeline.tbl` | pipeline and state table (name, execution class, built or stub) |

Smoke test: `sh tests/engines/backprop_wube/run.sh` (import root `eb`).
