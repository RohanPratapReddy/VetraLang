# autograd_engine engine

Weights update rules in Q16 fixed point (clipping, SGD, scaler, schedules, checkpoint segments). Implemented in Vetra from `docs/adv-math-calc/calculus/grad/autograd-engine.md`: error band, configuration and id tables, pure integer logic, and stubs that answer the registered not-implemented status where floats, sockets, SIMD, async or hardware are required.

| Path | Content |
| :-- | :-- |
| `src/autograd_engine.vtra` | facade; parts in `src/autograd_engine/` |
| `src/autograd_engine/INTERFACES.md`, `GAPS.md` | function lists and conventions; status per document section |
| `src/autograd_engine/pipeline.tbl` | pipeline and state table (name, execution class, built or stub) |

Smoke test: `sh tests/engines/autograd_engine/run.sh` (import root `eb`).
