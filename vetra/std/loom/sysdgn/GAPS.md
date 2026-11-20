# sysdesign: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in the matching folder under `tests/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 3 scopes and ids | subset | scope rules, snowflake pack and unpack, UUIDv7 pack; no generator state objects, no clock |
| 4 error band | done | constants plus local not-implemented |
| 5 stack FSM | subset | transition functions without guards or actions |
| hash | subset | mix (not xxh64), jump hash, HRW, ring, Bloom; no vector verification against swarm-hash |
| components | subset | bucket, three layer limiter, p2c, WRR, queue, shard, backoff, autoscale target; no broker, cache cluster, scheduler, CDN, DNS, database, object store, observability, search, logging, proxy bodies |
| nodes | subset | 40 role numbers, domain, default port; no daemon registry strings |
| dcompute and fabric | subset | 14 message codes, L3 frame, fence, hop, replay, lease lifecycle; no codec, signing, transport |
| process, sim_pipeline, templates, hub-ipc | blocked | stubs answering ERR_SD_NOT_IMPLEMENTED |
