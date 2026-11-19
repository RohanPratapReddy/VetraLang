# swarm_fabric_and_dcompute: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in the matching folder under `tests/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 engines | subset | engine ids; frame, fencing and lease lifecycle reused from std/sysdesign |
| 2 fabric | subset | HLC with drift bound, dedup window; no codec, JCS, signatures |
| 3 9x9 matrix | subset | index only; the interaction labels are not tabulated |
| 4 dcompute | subset | lease tally, handoff commit; no fat binary, no checkpointing |
| transports | blocked | stubs |
