# tensor engine

Tensor shape algebra, einsum grammar, integer and float kernels and Philox RNG. Implemented in Vetra from `docs/engines/tensor-engine.md`: error band, configuration and id tables, pure integer logic, and stubs that answer the registered not-implemented status where floats, sockets, SIMD, async or hardware are required.

| Path | Content |
| :-- | :-- |
| `src/tensor.vtra` | facade; parts in `src/tensor/` |
| `src/tensor/INTERFACES.md`, `GAPS.md` | function lists and conventions; status per document section |
| `src/tensor/pipeline.tbl` | pipeline and state table (name, execution class, built or stub) |

Smoke test: `sh tests/engines/tensor/run.sh` (import root `et`).
