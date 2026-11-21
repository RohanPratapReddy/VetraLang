# agentic_chain_and_graph: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in the matching folder under `tests/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 3 LCEL and RAG | subset | reciprocal rank fusion only; pipe fusion, vector and BM search stubbed |
| 4 Pregel loop | subset | mask based superstep loop, reducers, checkpoint ring; no Send fan-out, no streaming |
| 5 FSM | done | transition function |
| LLM, tools, durable checkpoints | blocked | stubs |
