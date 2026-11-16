# network engine: status of the document sections

`done`, `subset`, `blocked` (needs a language feature, hardware or another module). Rigorous tests still to write: every error code, boundary and limit cases, comparison against reference implementations, property tests, the `$stmac` state tables; the smoke case in `tests/engines/network/` is a few known answers only.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 18.1 errors E9800..E9820 | done | constants plus local not-implemented 9821 |
| 8 backend selection and fallback chain | subset | table and chain only (net_backend_*) |
| 3.2 timing wheel | subset | slot placement math (net_wheel_place); no intrusive lists; span from levels and bits (the doc span of 2.8 days is not matched exactly) |
| 11.1 HTTP/1.1 strict scan, chunk sizes | subset | request line, header block with smuggling and limit rules, chunk size line; no trailers, no obs-text checks, no SIMD |
| 11.2 HPACK | subset | prefix integers only; no Huffman, no dynamic table |
| SSRF policy, decompression bomb and flood budgets | subset | IPv4 only |
| 3 reactor, SwissTable pool, DOM arena, cuckoo filter, 9 socket options, 10 TLS, 11.2 H2 frames, 11.3 H3, 12 QUIC, 13 DNS, proxies, WebSocket, DMA, `$stmac` | blocked | stubs answer ERR_NETE_NOT_IMPLEMENTED (sockets, rings, floats, async missing) |
