# cache: status of the document sections

`done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in the matching folder under `tests/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 3 general cache | subset | LRU, LFU, FIFO, TTL over a slab by linear scan; boundary to std/cache (its vpi.vtra was absent when built: import it when it lands); disk, HTTP, Redis stubbed |
| 4 model state | subset | page pool, copy on write, crop and prefix guards; no kernels, no quantization, no offload |
| 5 FSM | done | transition function |
