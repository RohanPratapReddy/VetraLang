# net_edge: status of the document sections

Rigorous tests still to write: decisions against reference limiters over generated arrival sequences, sliding window error bound, DNS corpus with compression loops and truncation, selection fairness over long runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 DNS client, cache, DoH, DNSSEC | subset | name encode and decode, flags; resolver, transport, cache, DNSSEC blocked (sockets) |
| 3 load balancing | subset | round robin, least connections, hash start; weighted, maglev, ring hash, health check loop, circuit breaker blocked |
| 4 API gateway reverse proxy | blocked | routing, JWT, retries not built |
| 5 rate limiting | subset | token bucket, gcra, fixed window; leaky bucket, sliding window counter, keyed shards, distributed limiter blocked |
| 6 CDN cache | blocked | not built |
| 7 firewall and VPN controller | blocked | netlink, WireGuard (host features) |
| 8 state machine, 9 pipelines | blocked | no `$stmac`, `$pl` |
| 12 errors | done | band constants and http status table |

Added in `rich.vtra` (`$lang: 9`): leaky bucket and sliding window counter (floats), smooth weighted round robin, circuit breaker, `EdgeResolver` trait with `edge_resolve_cached`, closure retry `edge_retry_with`, typed results. Still blocked: DNS and DoH transport, DNSSEC, gateway, JWT, CDN, firewall and VPN. Stubs removed: 5.
