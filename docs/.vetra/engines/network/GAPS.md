# network engine: status of the document sections

`done`, `subset`, `blocked` (needs hardware, the operating system or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property and fuzz tests; the smoke cases in `tests/engines/<engine>/` are small known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 18.1 errors E9800..E9820 | done | constants plus local not-implemented 9821 |
| 8 backend selection and fallback chain | subset | table and chain only (net_backend_*) |
| 3.2 timing wheel | subset | wheel.vtra: hierarchical wheel with intrusive slot lists, add, cancel, advance with cascade; tick granularity only, no SIMD |
| 11.1 HTTP/1.1 | subset | request line, response line, header block with smuggling and limit rules, chunk sizes, chunked body decode with trailer validation; no obs-text checks |
| 11.2 HPACK, H2 frames | subset | prefix integers (decode and encode), frame header read and write; no Huffman, no dynamic table, no frame state machine |
| congestion control | subset | CUBIC and BBR window models and a token bucket in float64 (congestion.vtra); no pacing timers, no ECN, no BBR windowed filters |
| 3 reactor, sockets | subset | sim.vtra simulated loopback stream sockets and readiness poll over a slab (net_socket_*, net_reactor_poll); net_reactor_open stays a stub because it would open a real descriptor |
| SSRF policy, decompression bomb and flood budgets | subset | IPv4 only |
| SwissTable pool, DOM arena, cuckoo filter, 9 socket options, 10 TLS, 11.3 H3, 12 QUIC, 13 DNS, proxies, WebSocket, DMA, bpf | blocked | stubs answer ERR_NETE_NOT_IMPLEMENTED (real sockets, rings, crypto) |

Rigorous tests (tests/engines/network): HTTP/1.1 request line, headers, chunk size, chunked decode (every prefix of a valid body is partial) and response line against a Python reference with mutated inputs, HTTP/2 frame header and HPACK integers with independent encoders, SSRF policy against Python ipaddress, backend chain, timing wheel against a Python model (exact fire tick, deferral when the output array is small), simulated sockets against a Python model, congestion and token bucket models, mutation_check.sh. Known limit: a wheel advance with a zero length output array makes no progress.
