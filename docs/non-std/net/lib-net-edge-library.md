# UNIVERSAL EDGE INGRESS, TRAFFIC ROUTING & GATEWAY LIBRARY ($lib::net::edge)

- **NOTE**: This specification defines the complete Universal Edge Ingress, Traffic Management & Gateway Library (`$lib::net::edge`). It encompasses high-throughput DNS resolution (UDP/TCP, DoT, DoH, DNSSEC validation, negative caching, serve-stale), CDN edge caching (`Cache-Control`/`Vary`/`stale-while-revalidate`), Layer 4 / Layer 7 load balancing (round-robin, least-request, ring hash, Maglev, IP hash, outlier ejection, circuit breaking), API Gateway reverse proxying, token/leaky/GCRA/sliding-window rate limiting, packet-filtering firewalls (nftables/XDP) and encrypted WireGuard mesh VPN tunneling.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution model, round 2)**: Vetra is Hyper-Async. This library adds **no synchronous gates of its own**. `ASYNC` (returns `$handle[Result[T, EdgeError]]`, completes via `$intr`/`$intr_cycle`): every DNS network resolution, upstream proxying (`ApiGateway::handle_request`), cache fills/revalidation, active health probes, netlink/nftables commits, WireGuard configuration. `COMPUTE` (pure computation or an atomic operation on the caller's routine, never parks): `LoadBalancer::select_target`, `RateLimiter::acquire`, `DnsResolver::lookup_cached`, route matching, Maglev table lookup, cache key derivation. The only synchronous gate involved anywhere is the capability/ECC trap owned by the engine; it is not part of this API.
- **NOTE (receivers)**: `&self` / `&mut self` receivers follow the dominant sibling spelling (owner receiver decision pending, `R2-A3-09`). Generic spellings `$list<T>` / `$dict<K, V>` keep this file's existing angle form; `Option[T]` / `Result[T, E]` use brackets.
- **NOTE (error model)**: former `Result[T, string]` signatures are `Result[T, EdgeError]`; PascalCase `ErrXxx` members are retained as migration aliases of the `ERR_EDGE_*` members for one cycle (Section 12).

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::net::edge`, package `"lib.net.edge"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.net.edge" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: transport, sockets, TLS and HTTP: [`$std::net`](../../std/net/std-net-library.md), [`$std::http`](../../std/net/std-http-client-library.md), [`$std::ssl`](../../std/crypto/std-ssl-tls-library.md); X.509 / SNI certificate material: [`std-crypto-x509-pki-library.md`](../../std/crypto/std-crypto-x509-pki-library.md); stateful translation behind the firewall: [`lib-net-nat-library.md`](lib-net-nat-library.md); upstream cluster membership and service discovery that feeds `LoadBalancer`: [`lib-sys-cluster-library.md`](../sys/lib-sys-cluster-library.md); telemetry/audit for ingress decisions: [`lib-sys-observability-security-library.md`](../sys/lib-sys-observability-security-library.md); engine-level networking: [`network-engine.md`](../../engines/network-engine.md), [`networking-and-distributed.md`](../../engines/networking-and-distributed.md).

---

## Table of contents

1. Architecture & sub-namespace layout
2. DNS resolution & recursive client (`dns`)
3. Layer 4 / Layer 7 load balancing (`lb`)
4. API gateway reverse proxy (`gateway`)
5. High-performance rate limiting (`ratelimit`)
6. CDN edge cache (`cache`)
7. Edge firewall & VPN controller (`firewall`)
8. Formal state machine: edge traffic ingress lifecycle (`$stmac`)
9. Pipelined edge ingress & hardware decorators (`$pl` / `$tc`)
10. Export declarations (`$export`)
11. Practical ingestion & usage examples
12. Typed error model & extended edge APIs
13. Thread-safety, ownership, execution class & complexity summary
14. Equivalent features in other languages / systems (migration table)
15. Performance & platform notes
16. Testing & benchmark guidance
17. Addendum export declarations (`$export`)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::net::edge` handles ingress traffic boundary protection, layer 4/7 routing, and connection policy enforcement:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$lib::net::edge::dns`** | Recursive DNS queries (UDP/TCP, DoT RFC 7858, DoH RFC 8484), DNSSEC validation, round-robin record rotation, TTL cache with negative caching (RFC 2308) and serve-stale (RFC 8767), Happy Eyeballs v2 (RFC 8305) | `$vmem.$tier0_cache` (hot entries) / `$vmem.$tier2_dram` (cache body) |
| **`$lib::net::edge::lb`** | Layer 4 / Layer 7 load balancing (weighted Round-Robin, Least-Request P2C, Least-Connections, Ring Hash, Maglev, IP-Hash), passive outlier ejection, active health checks, circuit breaking, retry budgets | `$vmem.$tier0_cache` |
| **`$lib::net::edge::gateway`** | API Gateway reverse proxying, exact/prefix/regex route matching, header rewrite, redirects, CORS, JWT authentication hook, TLS termination via [`$std::ssl`](../../std/crypto/std-ssl-tls-library.md) & [`$std::openssl`](../../std/crypto/std-ssl-tls-library.md), upstream pooling via [`$std::http`](../../std/net/std-http-client-library.md), request mirroring | `$vmem.$tier2_dram` |
| **`$lib::net::edge::ratelimit`** | Token Bucket, Leaky Bucket, GCRA, Fixed Window, and Sliding Window Counter rate limiters; local (lock-free) and distributed quota leases | `$vmem.$tier0_cache` (Atomic Registers) |
| **`$lib::net::edge::cache`** | CDN-style shared HTTP cache: key derivation, `Vary`, conditional revalidation, stale-while-revalidate / stale-if-error, request coalescing, tag/URL purge | `$vmem.$tier2_dram` (index + small bodies) / `$vmem.$tier5_storage` (large bodies) |
| **`$lib::net::edge::firewall`** | Packet filtering firewalls (nftables rule/set compiler, XDP drop path), NAT masquerading, WireGuard mesh VPN tunnels, and L2-L4 packet inspection/crafting via [`$std::net`](../../std/net/std-net-library.md) (`Scapy`-style) | Network Interface Kernel Rings |

- Ordering of the standard ingress chain is fixed: **firewall -> rate limit -> (cache lookup) -> route match -> load-balance -> upstream -> response mutate** (Section 8). `ratelimit` always runs *before* routing so that unrouted/garbage traffic is shed at `O(1)` cost.

---

# 2. DNS RESOLUTION & RECURSIVE CLIENT ($lib::net::edge::dns)

Provides asynchronous non-blocking DNS resolution with local TTL cache, DNS-over-TLS / DNS-over-HTTPS transports, optional DNSSEC validation and stale-serving on upstream failure.

```vetra
$enum: DnsRecordType : uint16 {
    A = 1,
    NS = 2,
    CNAME = 5,
    SOA = 6,
    PTR = 12,
    MX = 15,
    TXT = 16,
    AAAA = 28,
    SRV = 33,
    DS = 43,
    RRSIG = 46,
    DNSKEY = 48,
    SVCB = 64,
    HTTPS = 65,
    CAA = 257
}

$enum: DnsTransport {
    UdpWithTcpFallback,    # RFC 1035; TC=1 or response > EDNS0 payload size triggers TCP retry
    Tcp,                   # RFC 7766 (pipelined, connection reuse)
    DoT,                   # RFC 7858, TLS 1.3 over 853/tcp
    DoH                    # RFC 8484, HTTP/2 POST application/dns-message over 443/tcp
}

$enum: DnssecMode {
    Off,
    Opportunistic,         # validate when chain exists; insecure answers accepted
    Strict                 # bogus or unsigned-under-signed-parent => ERR_EDGE_DNS_DNSSEC_BOGUS
}

$struct: DnsRecord {
    string name;
    DnsRecordType record_type;
    u32 ttl_seconds;
    string rdata;
    u64 expires_at_timestamp;
}

$struct: DnsResolverConfig {
    $list<string> upstream_nameservers;   # "ip", "ip:port", or "https://host/dns-query" for DoH
    DnsTransport transport;               # default UdpWithTcpFallback
    u32 timeout_ms;                       # per attempt; default 2000
    u8 attempts;                          # default 3, round-robin across upstreams
    u16 edns_udp_payload;                 # default 1232 (DNS flag day 2020)
    DnssecMode dnssec;                    # default Off
    u32 min_ttl_seconds;                  # clamp lower bound, default 5
    u32 max_ttl_seconds;                  # clamp upper bound, default 86400
    u32 negative_ttl_cap_seconds;         # cap of SOA MINIMUM for NXDOMAIN/NODATA, default 300
    u32 serve_stale_max_seconds;          # RFC 8767: 0 disables; default 86400
    u32 cache_max_entries;                # default 65536
    bool prefetch;                        # refresh entries in the last 10% of their TTL
    bool enable_doh;                      # legacy switch: equals transport == DoH
    bool randomize_case_0x20;             # 0x20 query-name case randomisation for spoofing resistance
    Option[string] client_subnet;         # EDNS Client Subnet (RFC 7871) prefix, e.g. "198.51.100.0/24"
}

$class: "DnsResolver" {
    $field: $list<string>: upstream_nameservers;
    $field: u32 timeout_ms;
    $field: bool enable_doh;
    $field: DnsResolverConfig config;

    $fn:"new"($list<string> nameservers) -> DnsResolver;                                        # COMPUTE: builds config with defaults, empty cache
    $fn:"with_config"(DnsResolverConfig config) -> Result[DnsResolver, EdgeError];              # COMPUTE: validates upstream list / TTL clamps (ERR_EDGE_INVALID_CONFIG)
    $fn:"resolve_a"(string hostname) -> $handle[Result[$list<string>, EdgeError]];             # ASYNC
    $fn:"resolve_aaaa"(string hostname) -> $handle[Result[$list<string>, EdgeError]];          # ASYNC
    $fn:"resolve_srv"(string service_name) -> $handle[Result[$list<DnsRecord>, EdgeError]];    # ASYNC: sorted by priority, weighted-random within priority (RFC 2782)
    $fn:"resolve"(string name, DnsRecordType rtype) -> $handle[Result[$list<DnsRecord>, EdgeError]]; # ASYNC: generic query (MX/TXT/CAA/HTTPS/...)
    $fn:"resolve_dual_stack"(string hostname, u16 port) -> $handle[Result[$list<string>, EdgeError]]; # ASYNC: Happy Eyeballs v2 ordering, Section 2.3
    $fn:"lookup_cached"(string name, DnsRecordType rtype) -> Option[$list<DnsRecord>];         # COMPUTE: fresh entries only
    $fn:"flush_cache"() -> void;                                                                # COMPUTE
    $fn:"flush_name"(string name) -> u32;                                                       # COMPUTE: returns evicted entries (all types, incl. negative)
    $fn:"stats"(&self) -> DnsCacheStats;                                                        # COMPUTE
}

$struct: DnsCacheStats {
    u64 hits;
    u64 negative_hits;
    u64 stale_served;
    u64 misses;
    u64 upstream_queries;
    u64 upstream_timeouts;
    u64 dnssec_bogus;
    u32 entries;
}
```

## 2.1 Cache semantics

| Case | Stored TTL | Behaviour |
| :--- | :--- | :--- |
| Positive answer | `clamp(min_ttl, ttl, max_ttl)`; for RRsets the **minimum** TTL of the set (RFC 2181 §5.2) | served until `expires_at_timestamp` |
| `NXDOMAIN` / `NODATA` | `min(SOA.MINIMUM, SOA.TTL, negative_ttl_cap_seconds)` (RFC 2308 §5) | served as `ERR_EDGE_DNS_NXDOMAIN` / empty list from cache; counted in `negative_hits` |
| `SERVFAIL` / timeout | not cached (a 5 s "failure memo" suppresses retry storms) | stale entry served if `serve_stale_max_seconds > 0` (RFC 8767: answer TTL set to `30`) |
| CNAME chain | chain followed up to depth `8`; a loop -> `ERR_EDGE_DNS_SERVFAIL` | each hop is cached independently |
| Wildcard / synthesized answers | with DNSSEC `Strict`, NSEC/NSEC3 proofs are verified before caching | aggressive negative caching (RFC 8198) when proofs are valid |

- Query deduplication: concurrent `resolve*` calls for the same `(name, type)` share one upstream query (in-flight map), so a thundering herd of `N` callers costs one network round trip.
- Prefetch: when `prefetch` is set and a hit lands in the last 10% of the TTL, a background `$micro_routine` refreshes the entry; the caller still gets the cached answer immediately.
- `0x20` case randomisation: the response must echo the exact mixed-case QNAME, otherwise it is treated as spoofed and dropped (adds ~ 8 bits of entropy per label letter).

## 2.2 Transports and fallback ladder

| Transport | Port | Privacy | Notes |
| :--- | :-: | :-: | :--- |
| `UdpWithTcpFallback` | 53 | none | EDNS0 payload `1232` avoids IP fragmentation; `TC=1` -> retry on TCP |
| `Tcp` | 53 | none | RFC 7766 connection reuse + pipelining, idle timeout 10 s |
| `DoT` | 853 | TLS 1.3 | SPKI pin or system trust anchors via `$std::ssl`; ALPN `dot` |
| `DoH` | 443 | TLS 1.3 + HTTP/2 | POST with `application/dns-message`; `ID` is set to `0` for cache friendliness (RFC 8484 §4.1) |

Ladder: configured transport -> (on `ERR_EDGE_DNS_TIMEOUT`) next upstream in round-robin order -> after `attempts` exhausted: DoH-fallback endpoint if configured, else stale cache, else `ERR_EDGE_DNS_TIMEOUT`.

## 2.3 Happy Eyeballs v2 (`resolve_dual_stack`)

`AAAA` and `A` queries are launched together; `AAAA` is preferred, but if `A` finishes first the resolver waits at most **50 ms** (Resolution Delay, RFC 8305 §3) for `AAAA`. The returned list interleaves families (`AAAA, A, AAAA, A, ...`) so a connection attempt scheduler can start each next attempt after the **250 ms** Connection Attempt Delay. Sorting uses RFC 6724 destination address selection.

```vetra
at $env:$path::$installed <- "lib.net.edge" get { "DnsResolver", "DnsResolverConfig", "DnsTransport", "DnssecMode", "EdgeError" }

$async $fn:"resolve_origin_pool"(string host) -> Result[$list<string>, EdgeError] {
    $var: DnsResolverConfig cfg <- DnsResolverConfig(
        upstream_nameservers: ["9.9.9.9:853", "149.112.112.112:853"],
        transport: DnsTransport.DoT,
        timeout_ms: 1500,
        attempts: 3,
        edns_udp_payload: 1232,
        dnssec: DnssecMode.Strict,
        min_ttl_seconds: 5,
        max_ttl_seconds: 3600,
        negative_ttl_cap_seconds: 120,
        serve_stale_max_seconds: 3600,
        cache_max_entries: 100000,
        prefetch: true,
        enable_doh: false,
        randomize_case_0x20: true,
        client_subnet: None
    );
    $var: DnsResolver resolver <- DnsResolver.with_config(cfg)?;
    $var: $list<string> addrs <- await resolver.resolve_dual_stack(host, 443)?;   # ASYNC, Happy-Eyeballs ordered
    $match (resolver.lookup_cached(host, DnsRecordType.AAAA)) {
        Some(records) -> $std::io::println("cached AAAA records: {records.len()}"),
        None -> $std::io::println("no AAAA cached (A-only origin)")
    }
    $ret addrs;
}
```

---

# 3. LAYER 4 / LAYER 7 LOAD BALANCING ($lib::net::edge::lb)

Provides deterministic load distribution algorithms across dynamic upstream targets, with health feedback and failure containment.

## 3.1 Supported Load Balancing Algorithms
1. **Weighted Round-Robin (`RoundRobin`)**: Proportional cyclic assignment across upstream node weights using smooth weighted round-robin (nginx algorithm: `current += weight; pick max; picked.current -= total`), so a `5:1:1` pool never emits 5 consecutive picks to the heavy node.
2. **Least Connections (`LeastConnections`)**: Directs traffic to the instance with the lowest `active_connections / weight`; `O(T)` scan.
3. **Least Request, power of two choices (`LeastRequest`)**: samples two random healthy targets and picks the one with fewer in-flight requests (Envoy `LEAST_REQUEST`, `choice_count = 2`); `O(1)` with near-optimal tail (max load `ln ln T / ln 2 + O(1)`).
4. **Maglev Consistent Hash (`Maglev`)**: Generates an invariant lookup table of size $M$ (where $M$ is prime) ensuring minimal packet disruption upon target failure or addition (Google Maglev, NSDI 2016).
5. **Ring Hash (`RingHash`)**: ketama-style ring with `min_ring_size` virtual nodes (default `1024`) per `weight` unit; lookup is a binary search; better than Maglev for frequent weight changes, worse for build time and balance.
6. **IP-Hash (`IpHash`)**: Binds source IP hashes (`xxh3_64(client_ip) % total_weight`) to specific upstreams for sticky sessions.
7. **Random (`Random`)**: weighted uniform choice, no state; baseline for very large fan-out.
8. **Header/cookie hash (`KeyHash`)**: Maglev or Ring over an arbitrary key (header, cookie, query param, TLS SNI) for session affinity at layer 7.

```vetra
$enum: LoadBalancingAlgorithm {
    RoundRobin,
    LeastConnections,
    Maglev,
    IpHash,
    LeastRequest,
    RingHash,
    Random,
    KeyHash
}

$struct: UpstreamTarget {
    string host;
    u16 port;
    u32 weight;
    $atomic[u32]: active_connections;
    bool is_healthy;
    u64 latency_ema_micros;
    $atomic[u32]: inflight_requests;
    $atomic[u32]: consecutive_5xx;
    u64 ejected_until_ms;               # outlier ejection (0 = not ejected)
    u32 ejection_count;                 # drives exponential back-off
}

$struct: HealthCheckPolicy {
    string path;                        # "/healthz"; empty = TCP connect check
    u32 interval_ms;                    # default 5000, +-10% jitter
    u32 timeout_ms;                     # default 1000
    u32 healthy_threshold;              # consecutive successes to re-admit, default 2
    u32 unhealthy_threshold;            # consecutive failures to eject, default 3
    $list<u16> expected_statuses;       # default [200..299] expanded
}

$struct: OutlierPolicy {
    u32 consecutive_5xx;                # eject after N, default 5
    u32 consecutive_gateway_failures;   # 502/503/504, default 5
    f64 success_rate_stdev_factor;      # eject if success rate < mean - factor*stdev (Envoy: 1.9)
    u32 base_ejection_ms;               # default 30000; ejection_time = base * ejection_count
    u32 max_ejection_percent;           # never eject more than this share of the pool, default 50
}

$struct: CircuitBreakerPolicy {
    u32 max_connections;                # default 1024
    u32 max_pending_requests;           # default 1024
    u32 max_requests;                   # in-flight, default 1024
    u32 max_retries;                    # concurrent retries, default 3
    f64 retry_budget_percent;           # retries <= this % of active requests, default 20.0
}

$class: "LoadBalancer" {
    $field: LoadBalancingAlgorithm algorithm;
    $field: $list<UpstreamTarget>: targets;

    $fn:"new"(LoadBalancingAlgorithm algorithm) -> LoadBalancer;                                  # COMPUTE
    $fn:"add_target"(string host, u16 port, u32 weight) -> void;                                  # COMPUTE: Maglev/Ring tables rebuilt lazily on next select (double-buffered)
    $fn:"remove_target"(string host, u16 port) -> void;                                           # COMPUTE
    $fn:"select_target"(&$std::net::SocketAddr client_addr) -> Option[&UpstreamTarget];           # COMPUTE: O(1) RR/Maglev/P2C
    $fn:"select_target_keyed"(&$buf[u8] key) -> Option[&UpstreamTarget];                          # COMPUTE: KeyHash algorithm
    $fn:"report_health"(string host, u16 port, bool healthy) -> void;                             # COMPUTE: external health feed
    $fn:"report_result"(string host, u16 port, u16 http_status, u64 latency_micros) -> void;      # COMPUTE: feeds EMA + passive outlier detection
    $fn:"set_health_check"(HealthCheckPolicy policy) -> void;
    $fn:"set_outlier_policy"(OutlierPolicy policy) -> void;
    $fn:"set_circuit_breaker"(CircuitBreakerPolicy policy) -> void;
}
```

## 3.2 Maglev construction

For `N` targets and prime `M >= 100 * N`, each target `i` has `offset_i = h1(name_i) mod M` and `skip_i = h2(name_i) mod (M-1) + 1`; its preference permutation is `perm_i[j] = (offset_i + j * skip_i) mod M`. The table `entry[0..M)` is filled round-robin: target `i` (weighted: target `i` takes `weight_i` turns per round) claims the next unclaimed slot of `perm_i`. Lookup is `entry[hash(key) mod M]`. Properties: near-perfect balance (each target gets `M/N +- 1` slots for equal weights), disruption on removing one target is `~ 1/N` plus a small second-order churn (<= 2%, Section 16 test). Build cost is `O(M log M)` worst-case (`O(M)` expected); the new table is built off to the side and swapped with one atomic pointer store, so lookups never block.

## 3.3 Passive and active health

- **Active**: `HealthCheckPolicy` probes run as `$micro_routine`s with deterministic jitter (`+-10%` of `interval_ms`) to avoid synchronized probe bursts; a target flips unhealthy after `unhealthy_threshold` consecutive failures and healthy after `healthy_threshold` successes (hysteresis).
- **Passive** (`OutlierPolicy`): `report_result` increments `consecutive_5xx`; at the threshold the target is ejected for `base_ejection_ms * ejection_count`, capped so at most `max_ejection_percent` of the pool is ejected at once (panic threshold: when fewer than 50% of targets are healthy, selection ignores health and spreads over all targets, as Envoy does, rather than melting the survivors).
- **Circuit breaker**: exceeding `max_pending_requests` / `max_requests` fails fast with `ERR_EDGE_CIRCUIT_OPEN`; retries must pass the **retry budget** (`retries_inflight <= retry_budget_percent * active_requests`, minimum 3) or fail with `ERR_EDGE_RETRY_BUDGET_EXHAUSTED`.

---

# 4. API GATEWAY REVERSE PROXY ($lib::net::edge::gateway)

Performs path routing, header transformation, authentication hooks, and upstream forwarding.

```vetra
$enum: RouteMatchKind {
    Exact,         # "/v1/ping"
    Prefix,        # "/v1/" (longest-prefix wins)
    Regex,         # RE2-semantics via $std::regex (linear time, no backtracking)
    Template       # "/users/{id}/orders/{oid}" -> captured path params
}

$struct: JwtPolicy {
    string issuer;
    $list<string> audiences;
    string jwks_uri;                    # fetched via $std::http, cached per Cache-Control, rotated on kid miss
    u32 clock_skew_seconds;             # default 60
    $list<string> required_scopes;
}

$struct: CorsPolicy {
    $list<string> allowed_origins;      # exact origins or "*" (never combined with allow_credentials)
    $list<string> allowed_methods;
    $list<string> allowed_headers;
    $list<string> exposed_headers;
    bool allow_credentials;
    u32 max_age_seconds;                # Access-Control-Max-Age, default 600
}

$struct: RetryPolicy {
    u32 max_attempts;                   # default 2 (1 try + 1 retry)
    $list<u16> retry_on_statuses;       # default [502, 503, 504]
    bool retry_on_connect_failure;
    bool retry_non_idempotent;          # default false: POST/PATCH never retried unless true
    u32 per_try_timeout_ms;
    u32 backoff_base_ms;                # full jitter: sleep = rand(0, min(cap, base * 2^n))
    u32 backoff_cap_ms;
}

$struct: GatewayRoute {
    string path_pattern;
    $list<string>: allowed_methods;
    string target_cluster;
    bool strip_prefix;
    $dict<string, string>: header_mutations;
    u32 timeout_ms;
    RouteMatchKind match_kind;
    Option[string] host_match;          # SNI / Host header, supports "*.example.com"
    Option[JwtPolicy] jwt;
    Option[CorsPolicy] cors;
    Option[RetryPolicy] retry;
    Option[string] rewrite_path;        # template using captured params, e.g. "/internal/orders/{oid}"
    Option[string] mirror_cluster;      # fire-and-forget shadow traffic (responses discarded)
    u64 max_request_body_bytes;         # 0 = unlimited; exceeding -> 413 before upstream connect
    u32 priority;                       # lower first when two routes tie on specificity
}

$class: "ApiGateway" {
    $field: $list<GatewayRoute>: routes;
    $field: $dict<string, LoadBalancer>: cluster_balancers;

    $fn:"new"() -> ApiGateway;                                                                          # COMPUTE
    $fn:"register_route"(GatewayRoute route) -> Result[void, EdgeError];                                # COMPUTE: ERR_EDGE_ROUTE_CONFLICT on identical (host, method, pattern)
    $fn:"bind_cluster"(string cluster_name, LoadBalancer balancer) -> void;                             # COMPUTE
    $fn:"match_route"(&self, &$std::net::HttpRequest request) -> Option[&GatewayRoute];                 # COMPUTE: O(R) linear; O(log R) via compiled radix index after freeze()
    $fn:"freeze"(&mut self) -> void;                                                                    # COMPUTE: builds radix/regex-set index; later register_route is rejected
    $fn:"handle_request"(&mut $std::net::HttpRequest request) -> $handle[$std::net::HttpResponse];      # ASYNC: failures become 4xx/5xx responses, see 4.2
}
```

## 4.1 Route precedence

1. Host-specific beats host-less. 2. `Exact` > `Template` > longest `Prefix` > `Regex`. 3. A method mismatch on an otherwise matching route yields `405` with `Allow:` (not a fall-through to a shorter prefix). 4. `priority` breaks remaining ties; an unresolved tie is rejected at `register_route`.

## 4.2 Request pipeline and failure mapping

| Step | Action | Failure -> HTTP |
| :--- | :--- | :--- |
| 1 | normalise path (collapse `//`, resolve `.`/`..`, reject `%00`, decode `%2F` only if route opts in) | `400` |
| 2 | `match_route` | no route: `404` + `ERR_EDGE_GATEWAY_ROUTE_NOT_FOUND` |
| 3 | CORS preflight short-circuit (`OPTIONS` + `Origin` + `Access-Control-Request-Method`) | `204` with `Access-Control-Allow-*` |
| 4 | `JwtPolicy` verification (signature via JWKS, `exp`/`nbf` with skew, `iss`, `aud`, scopes) | `401`/`403` + `ERR_EDGE_JWT_REJECTED` |
| 5 | body limit check from `Content-Length` (and while streaming for chunked) | `413` |
| 6 | select target via `LoadBalancer` for `target_cluster` | `503` + `ERR_EDGE_NO_HEALTHY_UPSTREAMS` / `ERR_EDGE_CIRCUIT_OPEN` |
| 7 | apply `header_mutations` (`+Name: v` add, `-Name` remove, `Name: v` set), hop-by-hop header strip (RFC 9110 §7.6.1), `Forwarded`/`X-Forwarded-For` append, `Via` | n/a |
| 8 | proxy with per-try timeout and `RetryPolicy`; response streamed through (no full buffering) | `504` + `ERR_EDGE_UPSTREAM_TIMEOUT`; `502` for invalid upstream response |
| 9 | optional mirror: request body tee to `mirror_cluster`, result ignored | none |

- TLS termination: SNI selects the certificate from a `CertStore`; minimum TLS 1.2, 1.3 preferred; OCSP stapling and session tickets are rotated every 12 h with a 2-key window. HTTP/2 and HTTP/3 (QUIC) ingress are supported via [`$std::net`](../../std/net/std-net-library.md); upstream HTTP/1.1 keep-alive pools are per-target with idle timeout `60 s`.
- `Expect: 100-continue` is forwarded only after route/auth success, so rejected uploads cost no upstream bytes.

---

# 5. HIGH-PERFORMANCE RATE LIMITING ($lib::net::edge::ratelimit)

Protects services from traffic spikes and Denial-of-Service attacks using lock-free atomic counters.

```vetra
$enum: RateLimitStrategy {
    TokenBucket,
    LeakyBucket,
    SlidingWindowCounter,
    Gcra,
    FixedWindow
}

$struct: RateLimitPolicy {
    RateLimitStrategy strategy;
    u64 max_tokens_or_requests;
    u64 refill_rate_per_second;
    u64 window_duration_ms;
}

$struct: RateLimitDecision {
    bool allowed;
    u64 remaining;
    u64 retry_after_ms;        # 0 when allowed
    u64 reset_after_ms;        # time until the bucket is full again
}

$class: "RateLimiter" {
    $field: RateLimitPolicy policy;
    $field: $dict<string, $atomic[u64]>: key_buckets;

    $fn:"new"(RateLimitPolicy policy) -> RateLimiter;                                         # COMPUTE: allocates 2^k shards sized from expected key cardinality
    $fn:"acquire"(string client_key, u64 tokens) -> bool;                                     # COMPUTE: one CAS loop, wait-free in the uncontended case
    $fn:"acquire_detailed"(string client_key, u64 tokens) -> RateLimitDecision;               # COMPUTE: same, plus RateLimit-* header values
    $fn:"time_until_available"(string client_key) -> u64; # In milliseconds                   # COMPUTE
    $fn:"reset_key"(string client_key) -> void;                                               # COMPUTE
    $fn:"evict_idle"(u64 idle_ms) -> u64;                                                     # COMPUTE: returns evicted keys; also runs from a background $nano_routine tick
}

$class: "DistributedRateLimiter" {
    $fn:"new"(RateLimitPolicy policy, string quota_service_uri, u32 lease_size) -> DistributedRateLimiter;  # COMPUTE
    $fn:"acquire"(string client_key, u64 tokens) -> $handle[Result[RateLimitDecision, EdgeError]];        # ASYNC: local lease first (COMPUTE path), refills a lease from the quota service when empty
}
```

## 5.1 Algorithms (exact semantics)

| Strategy | State per key | Admit rule | Burst | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `TokenBucket` | `(tokens: u64 x 1000, last_refill_ns)` packed in one 128-bit atomic | `tokens >= cost`; refill `min(max, tokens + elapsed * rate)` | `max_tokens_or_requests` | milli-token fixed point avoids float drift |
| `LeakyBucket` (as a meter) | `(level, last_leak_ns)` | `level + cost <= max`; level drains at `refill_rate_per_second` | none beyond `max` | produces smooth output rate |
| `Gcra` | one `u64`: theoretical arrival time `TAT` | `now >= TAT - burst_tolerance` then `TAT = max(TAT, now) + cost * T` (`T = 1/rate`) | `burst_tolerance` | single word, exactly one CAS; as used by Redis-cell / Stripe |
| `FixedWindow` | `(window_id, count)` | `count + cost <= max` | up to `2x` at window edges | cheapest; documented edge effect |
| `SlidingWindowCounter` | `(prev_count, cur_count, window_start)` | `prev * (1 - elapsed/window) + cur + cost <= max` | smoothed | approximation error < 1% vs sliding log |

- `acquire` is a CAS loop with exponential spin back-off (max 16 retries, then `$yield`) so concurrent `$nano_routine`s never drop or double-count tokens.
- Cost model: `tokens` can weigh requests (e.g. `POST` = 5, `GET` = 1); `tokens > max_tokens_or_requests` can never succeed -> `acquire` returns `false` and `retry_after_ms = u64::MAX`.
- Response headers (IETF `draft-ietf-httpapi-ratelimit-headers`): `RateLimit-Limit`, `RateLimit-Remaining`, `RateLimit-Reset` (seconds), and on deny `Retry-After` (seconds, rounded up) with status `429`.
- Key choice: client IP is keyed by `/32` (IPv4) or `/64` (IPv6) to stop address-rotation inside a delegated prefix; authenticated routes key on the JWT `sub`.
- Memory bound: `key_buckets` entries are 24 B; the table is sharded `2^k` ways (default `k = 8`), idle keys older than `2 * window_duration_ms` are evicted.

---

# 6. CDN EDGE CACHE ($lib::net::edge::cache)

Shared (public) HTTP cache per RFC 9111, sitting between route matching and the load balancer.

```vetra
$struct: CachePolicy {
    u64 max_memory_bytes;                  # $tier2_dram budget
    u64 max_disk_bytes;                    # $tier5_storage budget (0 = memory only)
    u32 default_ttl_seconds;               # applied when no freshness info and heuristic disabled
    bool heuristic_freshness;              # RFC 9111 §4.2.2: 10% of (Date - Last-Modified)
    u32 stale_while_revalidate_seconds;    # default from response directive, overridable
    u32 stale_if_error_seconds;
    bool coalesce_requests;                # request collapsing, default true
    u64 max_object_bytes;                  # bigger objects stream through uncached
    $list<string> vary_ignore;             # headers never part of the secondary key
}

$enum: CacheOutcome { Hit, Miss, Stale, Revalidated, Bypass, Expired, Coalesced }

$struct: CacheLookup {
    CacheOutcome outcome;
    u32 age_seconds;
    Option[$std::net::HttpResponse] response;
}

$class: "EdgeCache" {
    $fn:"new"(CachePolicy policy) -> EdgeCache;                                                                       # COMPUTE
    $fn:"derive_key"(&$std::net::HttpRequest request) -> u64;                                                         # COMPUTE: xxh3_64(method, host, normalized path+query), secondary key from Vary
    $fn:"lookup"(&$std::net::HttpRequest request) -> CacheLookup;                                                     # COMPUTE: index probe in tier2
    $fn:"fetch_or_fill"(&$std::net::HttpRequest request, &mut ApiGateway upstream) -> $handle[Result[$std::net::HttpResponse, EdgeError]]; # ASYNC: conditional GET (If-None-Match / If-Modified-Since), coalesced
    $fn:"purge_url"(string url) -> u32;                                                                               # COMPUTE: returns objects removed
    $fn:"purge_tag"(string surrogate_key) -> u32;                                                                     # COMPUTE: Surrogate-Key / Cache-Tag index
    $fn:"stats"(&self) -> CacheStats;                                                                                 # COMPUTE
}

$struct: CacheStats { u64 hits; u64 misses; u64 stale; u64 revalidated; u64 coalesced; u64 bytes_resident; u64 evictions; }
```

- Storable: `GET`/`HEAD` with status `200, 203, 204, 206, 300, 301, 308, 404, 405, 410, 414, 501` and no `no-store`; `private` and `Authorization`-bearing responses are not stored in a shared cache unless `public`/`s-maxage` says so (otherwise `ERR_EDGE_CACHE_UNCACHEABLE` is the internal classification; it is not surfaced to clients).
- Freshness: `s-maxage` > `max-age` > `Expires` > heuristic. `Age` header is generated. `stale-while-revalidate=N`: serve stale up to `N` s while one background revalidation runs; `stale-if-error=N`: serve stale on upstream `5xx`/timeout.
- Request collapsing: concurrent misses for one key produce exactly one upstream fetch; waiters get `CacheOutcome.Coalesced`.
- Eviction: segmented LRU (SLRU, 20% probation / 80% protected) with TinyLFU admission, byte-weighted.
- Safety: `Vary: *` is never stored; `Set-Cookie` responses are stored only when the route marks them cacheable and the header is stripped on replay.

---

# 7. EDGE GATEWAY FIREWALL & VPN CONTROLLER ($lib::net::edge::firewall)

Kernel-bypass and system firewall controller managing packet filter rules and encrypted tunnels.

```vetra
$enum: FirewallAction {
    Accept,
    Drop,
    Reject,
    Log
}

$enum: ConnState : u8 { New = 1, Established = 2, Related = 4, Invalid = 8 }   # conntrack bit set, ORed

$struct: FirewallRule {
    u32 priority;
    string source_cidr;
    string dest_cidr;
    Option[u16] dest_port;
    string protocol;
    FirewallAction action;
    u8 ct_state_mask;                  # 0 = any; e.g. Established|Related (6)
    Option[string] ingress_interface;
    Option[u32] rate_limit_pps;        # nft "limit rate"; excess matched packets fall through to the next rule
    Option[string] set_ref;            # named nft set of CIDRs/ports/ports-per-CIDR (O(1)/O(log n) lookup)
}

$struct: WireGuardPeer {
    $arr[u8, 32] public_key;
    Option[$arr[u8, 32]] preshared_key;
    $list<string> allowed_ips;         # cryptokey routing table entries
    Option[string] endpoint;           # "host:port"
    u16 persistent_keepalive_s;        # 0 = off; 25 recommended behind NAT
}

$class: "EdgeGatewayController" {
    $fn:"apply_firewall_rules"($list<FirewallRule> rules) -> $handle[Result[void, EdgeError]];                       # ASYNC: one atomic nftables transaction (netlink batch), all-or-nothing
    $fn:"enable_nat_masquerade"(string egress_interface) -> $handle[Result[void, EdgeError]];                        # ASYNC
    $fn:"configure_wireguard_tunnel"(string interface_name, string private_key, u16 listen_port, $list<string> peers) -> $handle[Result[void, EdgeError]]; # ASYNC (legacy peer-string form)
    $fn:"configure_wireguard"(string interface_name, &$arr[u8, 32] private_key, u16 listen_port, $list<WireGuardPeer> peers) -> $handle[Result[void, EdgeError]]; # ASYNC: typed form
    $fn:"validate_rules"(&self, &$list<FirewallRule> rules) -> Result[void, EdgeError];                              # COMPUTE: conflict + CIDR syntax check
    $fn:"install_xdp_blocklist"(string interface_name, $list<string> cidrs) -> $handle[Result[u32, EdgeError]];     # ASYNC: eBPF LPM-trie map; returns entries loaded
    $fn:"flush"() -> $handle[Result[void, EdgeError]];                                                              # ASYNC
}
```

- **Rule compilation**: rules are sorted by `priority` (ties by insertion order), validated (`validate_rules`: CIDR parse, port range, duplicate `(priority, match)` -> `ERR_EDGE_FIREWALL_RULE_CONFLICT(priority)`), then emitted as a single nftables `add table/chain/rule` batch inside one netlink `NFNL_MSG_BATCH_BEGIN..END` transaction; a failed rule rolls the whole batch back.
- **Default policy**: input chain policy `drop`; the first two compiled rules are always `ct state established,related accept` and `ct state invalid drop`.
- **XDP path**: `install_xdp_blocklist` attaches an XDP program at the driver hook with a longest-prefix-match trie; drop cost is ~ `10-25 ns`/packet vs ~ `1 us` for the full netfilter stack, for volumetric floods.
- **WireGuard**: Noise_IKpsk2 with Curve25519, ChaCha20-Poly1305, BLAKE2s; handshake rekey every 120 s or `2^60` messages; the private key never leaves `$vmem.$tier1_secure_sram` secure memory (zeroized on drop using constant-time zeroization); `allowed_ips` is the cryptokey routing table (a peer may only source addresses it owns). The legacy `peers: $list<string>` form accepts `"<base64-pubkey>,<allowed-ips>[,<endpoint>]"` and fails with `ERR_EDGE_WIREGUARD_KEY_INVALID` when a key is not 32 bytes of Curve25519 base64.

---

# 8. FORMAL STATE MACHINE: EDGE TRAFFIC INGRESS LIFECYCLE ($stmac)

The lifecycle of an inbound connection traversing the edge pipeline is modeled by **`edge_traffic_ingress_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_edge_ingress_received {
    $id: 0;
    $name: "INGRESS_RECEIVED";
    $desc: "New connection handshake or datagram received at external interface";
}

$struct: $state_edge_firewall_filtered {
    $id: 1;
    $name: "FIREWALL_FILTERED";
    $desc: "Packet validated against CIDR and port firewall policies";
}

$struct: $state_edge_rate_limit_checked {
    $id: 2;
    $name: "RATE_LIMIT_CHECKED";
    $desc: "Client token bucket evaluated; rate capacity confirmed within limits";
}

$struct: $state_edge_route_matched {
    $id: 3;
    $name: "ROUTE_MATCHED";
    $desc: "HTTP method and path matched against API gateway route table";
}

$struct: $state_edge_upstream_forwarded {
    $id: 4;
    $name: "UPSTREAM_FORWARDED";
    $desc: "Load balancer selected healthy upstream; connection proxied";
}

$struct: $state_edge_response_relayed {
    $id: 5;
    $name: "RESPONSE_RELAYED";
    $desc: "Upstream response processed, header mutated, and returned to client";
}

$struct: $state_edge_traffic_dropped {
    $id: 6;
    $name: "TRAFFIC_DROPPED";
    $desc: "Connection blocked due to firewall violation or rate limit overflow";
}

# State machine declaration
$stmac: ($name <- "edge_traffic_ingress_fsm"; $model <- "traffic-gateway") {
    $current_state: &$state_edge_ingress_received;

    $transition: ($from <- &$state_edge_ingress_received, $to <- &$state_edge_firewall_filtered, $guard <- (ip_allowed == true)) {
        $current_state <- &$state_edge_firewall_filtered;
    }

    $transition: ($from <- &$state_edge_ingress_received, $to <- &$state_edge_traffic_dropped, $guard <- (ip_blocked == true)) {
        $current_state <- &$state_edge_traffic_dropped;
    }

    $transition: ($from <- &$state_edge_firewall_filtered, $to <- &$state_edge_rate_limit_checked, $guard <- (rate_within_budget == true)) {
        $current_state <- &$state_edge_rate_limit_checked;
    }

    $transition: ($from <- &$state_edge_firewall_filtered, $to <- &$state_edge_traffic_dropped, $guard <- (rate_exceeded == true)) {
        $current_state <- &$state_edge_traffic_dropped;
    }

    $transition: ($from <- &$state_edge_rate_limit_checked, $to <- &$state_edge_route_matched, $guard <- (route_found == true)) {
        $current_state <- &$state_edge_route_matched;
    }

    $transition: ($from <- &$state_edge_route_matched, $to <- &$state_edge_upstream_forwarded, $guard <- (upstream_ready == true)) {
        $current_state <- &$state_edge_upstream_forwarded;
    }

    $transition: ($from <- &$state_edge_upstream_forwarded, $to <- &$state_edge_response_relayed, $guard <- (reply_received == true)) {
        $current_state <- &$state_edge_response_relayed;
    }
}
```

- Terminal handling: `$state_edge_traffic_dropped` and `$state_edge_response_relayed` are terminal per connection; the controller recycles the per-connection `$stmac` instance from a pool (no allocation on the fast path).
- Not-modelled outcomes (no route, upstream timeout, circuit open) are not additional states: they are *responses* emitted from `$state_edge_route_matched` / `$state_edge_upstream_forwarded` with `EdgeError` codes, so the FSM stays an ingress-pipeline model rather than an HTTP error taxonomy.

---

# 9. PIPELINED EDGE INGRESS & HARDWARE DECORATORS (`$pl` / `$tc`)

```vetra
$pl: EdgeIngressPipeline ($mode: $serial, $topology: $SIME, $tc: "edge_ingress_tc") {
    $stage: FirewallStage ($routine: $nano_routine) -> FirewallAction;
    $stage: RateLimitStage ($routine: $nano_routine) -> bool;
    $stage: GatewayRouteStage ($routine: $micro_routine) -> GatewayRoute;
    $stage: UpstreamProxyStage ($routine: $routine) -> $std::net::HttpResponse;
}
```

- `$tc: "edge_ingress_tc"` is the traffic controller that applies back-pressure: when `UpstreamProxyStage` queue depth crosses `$high_watermark`, `RateLimitStage` tightens admission (returns `false` for new keys) until `$low_watermark`, so overload sheds load at the cheapest stage instead of queueing.
- Stage budgets (p99, single core): `FirewallStage` `< 200 ns`, `RateLimitStage` `< 150 ns`, `GatewayRouteStage` `< 2 us` (radix index), proxy stage network-bound.

---

# 10. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        DnsResolver,
        LoadBalancer,
        ApiGateway,
        RateLimiter,
        DistributedRateLimiter,
        EdgeCache,
        EdgeGatewayController,
        EdgeIngressPipeline
    };
    $struct: {
        DnsRecord,
        DnsResolverConfig,
        DnsCacheStats,
        UpstreamTarget,
        HealthCheckPolicy,
        OutlierPolicy,
        CircuitBreakerPolicy,
        GatewayRoute,
        JwtPolicy,
        CorsPolicy,
        RetryPolicy,
        RateLimitPolicy,
        RateLimitDecision,
        CachePolicy,
        CacheLookup,
        CacheStats,
        FirewallRule,
        WireGuardPeer,
        $state_edge_ingress_received,
        $state_edge_firewall_filtered,
        $state_edge_rate_limit_checked,
        $state_edge_route_matched,
        $state_edge_upstream_forwarded,
        $state_edge_response_relayed,
        $state_edge_traffic_dropped
    };
    $enum: {
        DnsRecordType,
        DnsTransport,
        DnssecMode,
        LoadBalancingAlgorithm,
        RouteMatchKind,
        RateLimitStrategy,
        CacheOutcome,
        FirewallAction,
        ConnState
    };
    $stmac: {
        edge_traffic_ingress_fsm
    }
}
```

---

# 11. PRACTICAL INGESTION & USAGE EXAMPLES

## 11.1 Maglev Consistent Hash Load Balancer Setup
```vetra
at $env:$path::$installed <- "lib.net.edge" get { "LoadBalancer", "LoadBalancingAlgorithm" }

$fn:"initialize_edge_balancer"() -> LoadBalancer {
    $var: LoadBalancer lb <- LoadBalancer.new(LoadBalancingAlgorithm.Maglev);
    lb.add_target("10.0.1.10", 8080, 100);
    lb.add_target("10.0.1.11", 8080, 100);
    lb.add_target("10.0.1.12", 8080, 200); # Higher weight capacity

    $ret lb;
}
```

## 11.2 Token Bucket Rate Limiting for API Endpoints
```vetra
at $env:$path::$installed <- "lib.net.edge" get { "RateLimiter", "RateLimitPolicy", "RateLimitStrategy" }

$fn:"enforce_client_rate_limit"(string client_ip) -> bool {
    # 1000 requests per second burst, 500 refill rate
    $var: RateLimitPolicy policy <- RateLimitPolicy(
        strategy: RateLimitStrategy.TokenBucket,
        max_tokens_or_requests: 1000,
        refill_rate_per_second: 500,
        window_duration_ms: 1000
    );

    $var: RateLimiter limiter <- RateLimiter.new(policy);
    $ret limiter.acquire(client_ip, 1);
}
```

Note: a real service constructs the `RateLimiter` once (it owns the bucket table); the example builds one inline only to keep the snippet self-contained.

## 11.3 Full ingress: gateway with JWT, retry, mirror and cache
```vetra
at $env:$path::$installed <- "lib.net.edge" get {
    "ApiGateway", "GatewayRoute", "LoadBalancer", "LoadBalancingAlgorithm", "JwtPolicy",
    "RetryPolicy", "RouteMatchKind", "EdgeCache", "CachePolicy", "OutlierPolicy", "EdgeError"
}

$fn:"build_orders_gateway"() -> Result[ApiGateway, EdgeError] {
    $var: LoadBalancer orders_lb <- LoadBalancer.new(LoadBalancingAlgorithm.LeastRequest);
    orders_lb.add_target("orders-1.internal", 8443, 100);
    orders_lb.add_target("orders-2.internal", 8443, 100);
    orders_lb.set_outlier_policy(OutlierPolicy(
        consecutive_5xx: 5, consecutive_gateway_failures: 5,
        success_rate_stdev_factor: 1.9, base_ejection_ms: 30000, max_ejection_percent: 50
    ));

    $var: ApiGateway gw <- ApiGateway.new();
    gw.bind_cluster("orders", orders_lb);

    gw.register_route(GatewayRoute(
        path_pattern: "/v1/orders/{oid}",
        allowed_methods: ["GET", "PUT"],
        target_cluster: "orders",
        strip_prefix: false,
        header_mutations: { "+X-Edge": "vetra", "-Cookie": "" },
        timeout_ms: 3000,
        match_kind: RouteMatchKind.Template,
        host_match: Some("api.example.com"),
        jwt: Some(JwtPolicy(
            issuer: "https://id.example.com", audiences: ["orders-api"],
            jwks_uri: "https://id.example.com/.well-known/jwks.json",
            clock_skew_seconds: 60, required_scopes: ["orders:read"]
        )),
        cors: None,
        retry: Some(RetryPolicy(
            max_attempts: 2, retry_on_statuses: [502, 503, 504], retry_on_connect_failure: true,
            retry_non_idempotent: false, per_try_timeout_ms: 1200, backoff_base_ms: 25, backoff_cap_ms: 250
        )),
        rewrite_path: Some("/internal/orders/{oid}"),
        mirror_cluster: None,
        max_request_body_bytes: 1048576,
        priority: 10
    ))?;
    gw.freeze();
    $ret Ok(gw);
}
```

## 11.4 Edge cache with coalescing (ASYNC)
```vetra
$async $fn:"serve_cached"($std::net::HttpRequest req, EdgeCache cache, ApiGateway gw) -> Result[$std::net::HttpResponse, EdgeError] {
    $var: CacheLookup hit <- cache.lookup(&req);                      # COMPUTE
    $match (hit.outcome) {
        CacheOutcome.Hit -> { $ret Ok(hit.response.unwrap()); },
        CacheOutcome.Stale -> {
            # serve stale now, revalidate in the background (stale-while-revalidate)
            $var: $handle[Result[$std::net::HttpResponse, EdgeError]] bg <- cache.fetch_or_fill(&req, &mut gw);
            $ret Ok(hit.response.unwrap());
        },
        other -> { $ret await cache.fetch_or_fill(&req, &mut gw); }   # ASYNC, coalesced across concurrent misses
    }
}
```

---

# 12. TYPED ERROR MODEL & EXTENDED EDGE APIS (`$lib::net::edge`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `EdgeError` -> `@error_band("E10660..E10679")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is full (20 of 20); further variants require a new claim in `band-claims.txt`.

```vetra
@error_band("E10660..E10679")
$enum: EdgeError : uint16 {
    ERR_EDGE_DNS_NXDOMAIN(string),         # 10660: name does not exist (legacy ErrDnsNxDomain)
    ERR_EDGE_DNS_TIMEOUT(string),          # 10661: all upstreams timed out (legacy ErrDnsTimeout)
    ERR_EDGE_NO_HEALTHY_UPSTREAMS(string), # 10662: cluster has 0 healthy targets (legacy ErrNoHealthyUpstreams)
    ERR_EDGE_RATE_LIMIT_EXCEEDED(u64),     # 10663: retry_after_ms (legacy ErrRateLimitExceeded)
    ERR_EDGE_FIREWALL_RULE_CONFLICT(u32),  # 10664: priority of the conflicting rule (legacy ErrFirewallRuleConflict)
    ERR_EDGE_WIREGUARD_KEY_INVALID,        # 10665: not a 32-byte Curve25519 key (legacy ErrWireguardKeyInvalid)
    ERR_EDGE_GATEWAY_ROUTE_NOT_FOUND(string), # 10666: no route for host+path (legacy ErrGatewayRouteNotFound)
    ERR_EDGE_UPSTREAM_TIMEOUT(string),     # 10667: per-try or total timeout (legacy ErrUpstreamTimeout)
    ERR_EDGE_DNS_SERVFAIL(string),         # 10668: SERVFAIL, CNAME loop, malformed response
    ERR_EDGE_DNS_DNSSEC_BOGUS(string),     # 10669: validation failed in DnssecMode.Strict
    ERR_EDGE_DNS_DOH_FAILED(string),       # 10670: DoH/DoT transport or TLS failure
    ERR_EDGE_CIRCUIT_OPEN(string),         # 10671: circuit breaker limit exceeded for cluster
    ERR_EDGE_RETRY_BUDGET_EXHAUSTED(string), # 10672: retry budget or max_attempts reached
    ERR_EDGE_ROUTE_CONFLICT(string),       # 10673: duplicate/ambiguous route at register_route
    ERR_EDGE_JWT_REJECTED(string),         # 10674: signature/exp/aud/scope failure (reason text, never the token)
    ERR_EDGE_CACHE_UNCACHEABLE,            # 10675: response not storable (internal classification)
    ERR_EDGE_NETLINK_FAILED(i32),          # 10676: nftables/WireGuard/XDP netlink errno
    ERR_EDGE_NOT_SUPPORTED,                # 10677: non-Linux host for firewall/WireGuard/XDP
    ERR_EDGE_INVALID_CONFIG(string),       # 10678: bad CIDR, TTL clamp, empty upstream list, ...
    ERR_EDGE_CANCELLED                     # 10679: handle dropped / deadline propagated
}

$class: "LoadBalancerExt" {
    $fn:"active_health_check_loop"(&mut LoadBalancer self, string path, u32 interval_ms) -> $handle[Result[void, EdgeError]]; # ASYNC: runs until cancelled
    $fn:"healthy_target_count"(&LoadBalancer self) -> u32;                                                                      # COMPUTE
}

$fn:"edge_error_message"(EdgeError err) -> string;
$fn:"edge_error_http_status"(EdgeError err) -> u16;          # ROUTE_NOT_FOUND 404, RATE_LIMIT 429, JWT 401, NO_HEALTHY/CIRCUIT 503, UPSTREAM_TIMEOUT 504, others 502/500
$fn:"edge_error_is_retryable"(EdgeError err) -> bool;        # true: DNS_TIMEOUT, UPSTREAM_TIMEOUT, NETLINK_FAILED(EAGAIN); false: JWT, ROUTE_NOT_FOUND, CONFIG
```

**Edge cases**:
- `LoadBalancer.select_target` with `Maglev` skips unhealthy targets (`is_healthy == false`) by probing the next slot in the prime-sized `M` permutation table without rebuilding the entire table; returns `None` if all targets are unhealthy (and the gateway maps `None` to `503`).
- `RateLimiter.acquire` uses atomic compare-and-swap (`CAS`) on `$atomic[u64]` buckets so concurrent `$nano_routine`s never drop or double-count tokens.
- `DnsResolver` respects negative-caching SOA `MINIMUM` TTL on `NXDOMAIN` responses and serves stale records briefly if upstream nameservers time out.
- Weights of `0` are legal and mean "drain": no new selections, existing connections finish; Maglev/Ring tables exclude the target.
- A route table that has been `freeze()`d is immutable and is swapped atomically (RCU-style) by building a replacement `ApiGateway` and calling `swap_gateway` on the ingress listener; in-flight requests keep the old table until they finish.
- IPv6 client keys are truncated to `/64` for rate limiting and `IpHash` so privacy-extension address churn does not defeat stickiness or limits.
- `Forwarded`/`X-Forwarded-For` from untrusted peers is discarded unless the peer address is inside `trusted_proxies`, preventing client-IP spoofing against `IpHash`/rate-limit keys.

---

# 13. THREAD-SAFETY, OWNERSHIP, EXECUTION CLASS & COMPLEXITY SUMMARY

| Type | Send | Sync | Exec class | Ownership | Time Complexity |
| :--- | :-: | :-: | :-: | :--- | :--- |
| `DnsResolver` | yes | yes (thread-safe TTL cache, sharded) | ASYNC miss / COMPUTE hit | Owns UDP/TCP/DoT/DoH socket pool & cache | `O(1)` cache hit; network-bound miss |
| `LoadBalancer` | yes | yes (atomic target stats; table swap by pointer) | COMPUTE | Owns target list & Maglev/Ring table | `O(1)` Maglev/RR/P2C; `O(T)` LeastConn (`T` targets); `O(log V)` Ring (`V` vnodes) |
| `ApiGateway` | yes | yes | ASYNC | Owns route table & cluster map | `O(R)` route match; `O(log R)` after `freeze()` |
| `RateLimiter` | yes | yes (lock-free atomic buckets) | COMPUTE | Owns sharded key bucket map | `O(1)` `acquire()` |
| `DistributedRateLimiter` | yes | yes | COMPUTE local / ASYNC refill | Owns lease + quota-service client | `O(1)` amortised |
| `EdgeCache` | yes | yes (sharded index, per-key fill lock-free via single-flight) | COMPUTE lookup / ASYNC fill | Owns index (tier2) + body store (tier5) | `O(1)` lookup, `O(1)` amortised SLRU eviction |
| `EdgeGatewayController` | yes | no | ASYNC | OS netlink / nftables / WireGuard handle | `O(F)` rule apply (`F` rules) |

---

# 14. EQUIVALENT FEATURES IN OTHER LANGUAGES / SYSTEMS (MIGRATION TABLE)

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Async DNS + DoH | `c-ares` / `unbound` / `getaddrinfo_a` | `dnspython` / `aiodns` | `hickory-dns` | `dnsjava` | `DnsResolver` |
| DoT / DoH / DNSSEC validation | `unbound`, `getdns` | `dnspython` (`dns.dnssec`) | `hickory-resolver` (dnssec feature) | `dnsjava` `ValidatingResolver` | `DnsTransport`, `DnssecMode` |
| Happy Eyeballs v2 | `curl` `CURLOPT_HAPPY_EYEBALLS_TIMEOUT_MS` | `asyncio.open_connection(happy_eyeballs_delay=...)` | `hyper-util` `HttpConnector` | `java.net.http` (partial) | `resolve_dual_stack` |
| Maglev / L4-L7 LB | Envoy / IPVS / HAProxy | none | `pingora` | Netty | `LoadBalancer` |
| Least-request P2C, outlier detection, circuit breaker | Envoy | none | `tower` `p2c`, `tower-balance` | Resilience4j | `LeastRequest`, `OutlierPolicy`, `CircuitBreakerPolicy` |
| Reverse proxy / routes / CORS / JWT | nginx / Envoy / Caddy | `starlette` middleware | `axum`+`tower-http` | Spring Cloud Gateway | `ApiGateway` |
| Lock-free RateLimiter (GCRA, token bucket) | nginx `limit_req`, Redis-cell | `limits` | `governor` | Bucket4j | `RateLimiter` |
| Shared HTTP cache (RFC 9111) | Varnish / nginx `proxy_cache` / Squid | `cachecontrol`, `requests-cache` | `http-cache`, `moka` | Caffeine + `CacheControl` | `EdgeCache` |
| nftables / XDP firewall | `libnftnl` / `libbpf` | `pyroute2`, `nftables` module | `rustables`, `aya` | none | `EdgeGatewayController` |
| WireGuard | `wireguard-tools`, `libmnl` | `pyroute2` | `boringtun`, `defguard_wireguard_rs` | none | `configure_wireguard` |

Not provided: general-purpose WAF rule engines (ModSecurity/Coraza CRS), HTTP/3 server push, and an in-process BGP speaker; these are separate packages built on the same pipeline stages.

---

# 15. PERFORMANCE & PLATFORM NOTES

- **Maglev Table Size**: Choose prime `M = 65537` for <= 500 backends to keep disruption `< 0.5%` on node churn while fitting the lookup table in `256 KiB` L2 cache (`u32` entries; use `u16` entries when `N < 65536` to halve it to `128 KiB`).
- **Rate-limit shard layout**: bucket slots are padded to 64-byte cache lines in `$vmem.$tier0_cache` hot shards to avoid false sharing; on ARM64 the CAS loop uses LSE `CASP` when available, else `LDXP/STXP`; on x86-64 `lock cmpxchg16b` for the 128-bit token-bucket word.
- **DNS**: one `$micro_routine` per in-flight query; sockets are `SO_REUSEPORT`-sharded per core with randomized source ports (`>= 16 bits` of entropy) to resist Kaminsky-style poisoning.
- **Platforms**: `EdgeGatewayController` binds to Linux `nftables` netlink and kernel WireGuard (`AF_NETLINK` `wg`); on non-Linux hosts, `apply_firewall_rules` returns `ERR_EDGE_NOT_SUPPORTED` (BSD `pf` and Windows WFP backends are out of scope).
- **Memory tiers**: DNS and rate-limit hot state live in `$tier0_cache`/`$tier2_dram`; cache bodies above `64 KiB` spill to `$tier5_storage` with `O_DIRECT`-style async I/O.

---

# 16. TESTING & BENCHMARK GUIDANCE

- Test `LoadBalancer` Maglev key distribution uniformity (`chi-squared`) and minimal key movement (`< 2%`) when removing 1 of 10 targets.
- Test `RateLimiter` burst + steady refill under 16 concurrent `$routine`s.
- Benchmark `EdgeIngressPipeline` p99 latency (us) and RPS across `FirewallStage -> RateLimitStage -> GatewayRouteStage`.
- Mandatory matrix: (1) DNS negative caching + serve-stale on timeout, (2) DNSSEC `Strict` rejection of an unsigned answer under a signed parent, (3) route precedence + `405` behaviour, (4) retry never replays a `POST`, (5) circuit breaker + retry budget, (6) outlier ejection respects `max_ejection_percent`, (7) cache request collapsing (100 concurrent misses -> 1 upstream fetch), (8) atomic nftables batch rollback on a bad rule.

```vetra
$test: "gcra_denies_burst_and_reports_retry_after" {
    $var: RateLimiter rl <- RateLimiter.new(RateLimitPolicy(
        strategy: RateLimitStrategy.Gcra, max_tokens_or_requests: 5,
        refill_rate_per_second: 10, window_duration_ms: 1000));
    for (i in 0..5) { assert(rl.acquire("k", 1)); }
    $var: RateLimitDecision d <- rl.acquire_detailed("k", 1);
    assert_eq(d.allowed, false);
    assert(d.retry_after_ms > 0 && d.retry_after_ms <= 100);   # 1/rate = 100 ms
}

$test: "maglev_removal_moves_less_than_two_percent" {
    $var: LoadBalancer lb <- LoadBalancer.new(LoadBalancingAlgorithm.Maglev);
    for (i in 0..10) { lb.add_target("10.0.0.{i}", 80, 100); }
    $var: $list<string> before <- sample_assignments(&lb, 100000);
    lb.remove_target("10.0.0.3", 80);
    $var: $list<string> after <- sample_assignments(&lb, 100000);
    assert(moved_fraction(&before, &after, "10.0.0.3") < 0.02);
}

$bench: "ratelimiter_acquire_contended"(iterations: 1000, warmup: 100) {
    $var: RateLimiter rl <- RateLimiter.new(RateLimitPolicy(
        strategy: RateLimitStrategy.TokenBucket, max_tokens_or_requests: 1000000,
        refill_rate_per_second: 1000000, window_duration_ms: 1000));
    black_box(rl.acquire("hot-key", 1));
}
```

---

# 17. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { EdgeError };
    $obj: { LoadBalancerExt };
    $fn: { edge_error_message, edge_error_http_status, edge_error_is_retryable }
}
```
