# system_design_mesh_and_nodes: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in the matching folder under `tests/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 engines | subset | engine ids |
| 2 components | subset | plane of each of the 21, cache slot, shard owner, erasure overhead, SWIM suspicion time |
| 3 roles | subset | reused from std/sysdesign nodes |
| 4 process plane | subset | lane epochs and orphan check; storage and daemons stubbed |
| 6 node FSM | done | in std/sysdesign fsm |
