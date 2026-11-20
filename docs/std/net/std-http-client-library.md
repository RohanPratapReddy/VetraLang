# STANDARD HTTP CLIENTS, CONNECTION POOLS & TLS-FINGERPRINT LIBRARY ($std::http, $std::requests, $std::httpx, $std::urllib3, $std::curl_cffi)

- **NOTE**: This specification defines **`$std::http`** (the native, builder-based HTTP/1.1, HTTP/2 and HTTP/3 client every facade is layered on: pooling, redirects, retries, proxies, cookies, HSTS, caching, decompression, auth, interceptors, tracing), **`$std::requests`** (Python `requests` parity), **`$std::httpx`** (sync/async HTTP/1.1 & HTTP/2 `httpx` parity), **`$std::urllib3`** (`PoolManager`, `ProxyManager`, `Retry`, thread-safe connection pools), and **`$std::curl_cffi`** (browser TLS/JA3/JA4/HTTP/2 fingerprint impersonation & WebSockets), registered natively in **`$default`** (spec `#110`).
- **NOTE**: Reuses TLS/SSL contexts from [`$std::ssl`](../crypto/std-ssl-tls-library.md) and [`$std::openssl`](../crypto/std-ssl-tls-library.md), raw sockets and QUIC from [`$std::net`](std-net-library.md), structured errors (`E7201`–`E7204`) from [`$std::errors`](../core/std-errors-and-exceptions-library.md), and the `O(1)` Swiss-table connection pool + SIMD zero-copy HTTP frame scanner from [`network-engine.md`](../../engines/network-engine.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$async`, `$const_time`). Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (E4001).
- **NOTE (execution model)**: every operation that opens a socket, resolves a name, performs a TLS/QUIC handshake, sends a request or reads a body is **ASYNC** (returns `$handle[Result[T, E]]`, completes through `$intr`/`$intr_cycle`). The Python-shaped *synchronous* facades (`requests`, `httpx.Client`, `urllib3.PoolManager`, `CurlCffiSession`) keep their call shape; each blocking-looking method is an ASYNC operation awaited at the call site (awaited form of [`std-db-library.md`](../db/std-db-library.md) section 8.1, R2-F4-02), never an OS-thread park. **COMPUTE** covers URL parsing/joining, header and cookie algebra, cache freshness arithmetic, redirect/retry decisions, multipart/form encoding and digest computation. **SYNC-GATE** is limited to constant-time zeroization of credentials, tokens, TLS session secrets and proxy passwords on drop.
- **NOTE (memory tiers)**: request/response buffers and the pool live on `$tier2_dram`; the HTTP cache may spill bodies to `$tier5_storage` (`HttpCacheConfig::disk`) and keep metadata on `$tier2_dram`; credentials and TLS session tickets never leave `$tier1_secure_sram`/mlock-ed `$tier2_dram`.
- **NOTE**: the pre-existing facade code blocks carry no explicit receiver (R3-1: the instance is reached through `$cslf`) and keep their `Box[dyn ...]`/`&dyn` trait-object forms (R2-F4-01, R2-A5-02); new blocks follow the same dominant forms.

## Table of contents

1. Sub-Module Architecture, Upstream Parity Matrix & Defaults
2. HTTP Semantics Reference (RFC 9110, 9111, 9112, 9113, 9114): methods, status codes, framing, connections
3. Native `$std::http`: Builder, Requests, Bodies, Responses, Policies, Interceptors, Events
4. `$std::requests` Parity (existing surface, additions, status-code table)
5. `$std::httpx` Parity (existing surface, additions)
6. `$std::urllib3` & `$std::curl_cffi` Parity (existing surface, additions)
7. Shared Services: Redirects, Retries, Proxies, Cookies (RFC 6265), HSTS (RFC 6797), Caching (RFC 9111), Auth, Compression, Multipart, URLs, Happy Eyeballs, HTTP/2 & HTTP/3, WebSocket upgrade
8. Connection Pool & Fingerprint State Machine (`$stmac`)
9. End-to-End Worked Examples
10. Error Taxonomy (`HttpClientError`)
11. Ownership, Thread-Safety, Complexity & Resource Limits
12. HTTP Edge Cases & Normative Behaviours
13. Security Notes
14. Known-Answer Vectors, Tests & Benchmarks
15. Cross-Language Equivalence & Migration Map
16. Complete `$export` Manifest
17. Cross-References

---

# 1. SUB-MODULE ARCHITECTURE, UPSTREAM PARITY MATRIX & DEFAULTS

| Sub-Namespace | Python Library | Primary Capabilities | Memory Tier Binding |
| :--- | :--- | :--- | :--- |
| **`$std::http`** | (native) | `HttpClient`, `HttpClientBuilder`, `HttpRequest`, `HttpResponse`, `Body`, redirect/retry/proxy/TLS/pool policies, interceptors, cookie store, HSTS store, HTTP cache, events | `$vmem.$tier2_dram` (cache spill `$tier5_storage`) |
| **`$std::requests`** | `requests` | `Session`, `Request`, `PreparedRequest`, `RequestsResponse`, `HTTPAdapter`, `RequestsCookieJar`, Basic/Digest/Proxy auth, auto JSON/charset decode | `$vmem.$tier2_dram` |
| **`$std::httpx`** | `httpx` | `HttpxClient`, `AsyncClient` (`$async`), HTTP/2 multiplexing, `Limits`, `Timeout`, `URL`, `Headers`, `QueryParams`, `WSGITransport`/`ASGITransport`/`MockTransport`, streaming | `$vmem.$tier2_dram` / `$routine` |
| **`$std::urllib3`** | `urllib3` | `PoolManager`, `ProxyManager`, `HTTPConnectionPool`, `HTTPSConnectionPool`, `Retry` exponential backoff, thread-safe pool eviction, multipart encoding | `$vmem.$tier2_dram` |
| **`$std::curl_cffi`** | `curl_cffi` | `BrowserType` impersonation (`chrome*`, `safari*`, `firefox*`, `edge*`), `Ja3Fingerprint`, `Http2Settings`, `ExtraFp` (GREASE/ALPS/Brotli cert), `CurlCffiSession`/`AsyncSession`, `CurlWebsocket` | `$vmem.$tier2_dram` / `$routine` |

Upstream surfaces triaged: `requests`, `httpx`, `urllib3` (v2), `aiohttp` (`ClientSession`, `TCPConnector`, `ClientTimeout`, `TraceConfig`), `curl_cffi`, libcurl (`CURLOPT_*` families, easy/multi/share), Rust `reqwest` and `hyper`, Java `java.net.http.HttpClient`, `OkHttp`, Apache HttpClient 5, C++ `cpr`/Boost.Beast, Go `net/http`. The decisive differences are the *defaults*; Vetra's native defaults follow the safest column:

| Setting | requests | httpx | urllib3 2 | aiohttp | reqwest | java.net.http | OkHttp | Apache HC5 | libcurl | **`$std::http` default** |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Timeouts | none (can hang forever) | 5 s each (connect/read/write/pool) | none | total 300 s, sock_connect 30 s | none | none | connect/read/write 10 s | none | none (`CONNECTTIMEOUT` 300 s) | connect 10 s, tls 10 s, first-byte 30 s, read-idle 30 s, total none, pool-acquire 30 s |
| Follow redirects | yes (30 hops) | **no** | yes (3 on `Retry`) | yes (10) | yes (10) | **never** | yes (20) | yes (50) | no (`FOLLOWLOCATION`), max unlimited | yes, **10** hops, same-scheme-or-upgrade only |
| Pool | 10 pools x 10 conns | 100 total, 20 keepalive, 5 s expiry | 10 pools x 1 conn | limit 100, per-host unlimited | idle 90 s, unlimited per host | HTTP/2 multiplex, pool unbounded | 5 idle conns, 5 min | 25 total, 5 per route | `MAXCONNECTS` 5 | 100 total, 10 idle per host, idle 90 s, lifetime 10 min |
| Retries | 0 (adapter) | 0 (transport) | 3 | none | none | none | retry once on connection failure | 1 for idempotent | none | 0 by default (opt-in `RetryPolicy`) |
| HTTP version | 1.1 | 1.1 (h2 opt-in) | 1.1 | 1.1 | h1+h2 via ALPN | h2 with h1.1 fallback | h2 via ALPN | 1.1 / h2 | per `HTTP_VERSION` | ALPN h2/h1.1; h3 opt-in |
| Cookies | session jar | opt-in jar | none | `CookieJar` | opt-in | `CookieHandler` none | none | yes | `COOKIEFILE` | **off** (explicit `CookieStore`) |
| Decompression | gzip, deflate (+br, zstd if installed) | gzip, deflate (+br, zstd) | yes | yes | feature flags | none | gzip transparently | yes | `ACCEPT_ENCODING ""` | gzip, deflate, br, zstd (bomb-limited) |
| Cert verification | on | on | on | on | on | on | on | on | on | on (no silent `verify=false` fallback) |

---

# 2. HTTP SEMANTICS REFERENCE

## 2.1 Method Properties (RFC 9110 section 9)

| Method | Safe | Idempotent | Cacheable | Request body | Notes |
| :--- | :-: | :-: | :-: | :-: | :--- |
| `GET` | yes | yes | yes | no semantics | |
| `HEAD` | yes | yes | yes | no | response has no body but same headers as `GET` |
| `OPTIONS` | yes | yes | no | optional | `*` form allowed (`OPTIONS * HTTP/1.1`) |
| `TRACE` | yes | yes | no | no | disabled by default (XST) |
| `PUT` | no | yes | no | yes | |
| `DELETE` | no | yes | no | optional | |
| `POST` | no | no | only with explicit freshness | yes | |
| `PATCH` (RFC 5789) | no | no | no | yes | |
| `CONNECT` | no | no | no | tunnel | `authority-form` target; used for proxies |

Retry and redirect-replay decisions use *idempotent* (retry without user opt-in only for `GET HEAD OPTIONS TRACE PUT DELETE`) and *replayable body* (a streaming body that cannot be rewound is not replayed: `ERR_HTTP_BODY_REPLAY`).

## 2.2 Status Codes and Client Behaviour (IANA registry)

| Class / code | Meaning | Client behaviour in `$std::http` |
| :--- | :--- | :--- |
| `100 Continue` | interim | sent only after `Expect: 100-continue` on bodies >= `expect_continue_threshold` (default 1 MiB); client waits `expect_continue_timeout` (default 1 s) then sends body anyway |
| `101 Switching Protocols` | upgrade | WebSocket/h2c upgrade only when requested; otherwise `ERR_HTTP_PROTOCOL` |
| `103 Early Hints` | interim `Link: <..>; rel=preload` | surfaced to `on_informational`; never treated as final |
| `200 OK`, `203`, `204 No Content`, `205 Reset Content`, `206 Partial Content`, `207`, `208`, `226` | success | `204`/`205`/`304`/`1xx`/HEAD responses have no body; `206` only valid for range requests |
| `300 Multiple Choices` | | no automatic follow |
| `301 Moved Permanently`, `308 Permanent Redirect` | permanent redirect | `301`: `POST` becomes `GET` (historic); `308` preserves method/body; both cacheable |
| `302 Found`, `303 See Other` | temporary redirect | `303` always becomes `GET` (except `HEAD`); `302`: `POST` becomes `GET` (historic) |
| `307 Temporary Redirect` | | preserves method and body (body must be replayable) |
| `304 Not Modified` | revalidation success | cache updates stored headers; without cache it is returned as-is |
| `305 Use Proxy`, `306` | obsolete | never followed |
| `400 Bad Request`, `404 Not Found`, `405`, `406`, `410 Gone`, `411`, `412`, `413 Content Too Large`, `414 URI Too Long`, `415`, `416 Range Not Satisfiable`, `417 Expectation Failed`, `421 Misdirected Request`, `422`, `423`, `424`, `426 Upgrade Required`, `428`, `431`, `451` | client error | returned; `421` on a coalesced HTTP/2 connection triggers one retry on a fresh connection to that origin; `417` retried once without `Expect` |
| `401 Unauthorized` | challenge | auth schemes answer once per challenge (`ERR_HTTP_AUTH_FAILED` on a second 401 with the same credentials) |
| `407 Proxy Authentication Required` | proxy challenge | `Proxy-Authorization` once |
| `408 Request Timeout` | server gave up on idle connection | retried automatically on a *reused* connection when the request was not yet processed (RFC 9110 15.5.9) |
| `425 Too Early` | 0-RTT replay rejected | retried once outside early data |
| `429 Too Many Requests`, `503 Service Unavailable` | back-pressure | `Retry-After` (delta-seconds or HTTP-date) honoured by `RetryPolicy`; capped by `retry_after_max` (default 120 s) |
| `500`, `501`, `502 Bad Gateway`, `504 Gateway Timeout`, `505`, `506`, `507`, `508`, `510`, `511` | server error | `502`/`503`/`504` are the default `retry_on_status` set for idempotent methods when retries are enabled |
| `418` | "unused" (RFC 9110) | returned as ordinary 4xx |

Heuristically cacheable status codes (RFC 9110 section 15.1): `200 203 204 206 300 301 308 404 405 410 414 501`.

## 2.3 Message Framing (RFC 9112 section 6) and Smuggling Defences

Body length is determined in this order: (1) response to `HEAD`, any `1xx`, `204`, `304`, or a `2xx` response to `CONNECT`: no body; (2) `Transfer-Encoding` present: `chunked` must be the final coding, the body is the chunked stream and **`Content-Length` is ignored (and the message rejected when received from a server over HTTP/1.1 together with TE on a reused connection under `strict_framing`)**; (3) otherwise a single valid `Content-Length` (multiple differing values, a list, a sign or non-digit characters are `ERR_HTTP_PROTOCOL`); (4) otherwise the response body runs until the server closes the connection (such a connection is never reused). Chunked decoding: `chunk-size` hex digits, optional `;ext`, CRLF, data, CRLF, terminated by `0` chunk, optional trailer fields, final CRLF; chunk-size above 2^63 or non-hex is `ERR_HTTP_PROTOCOL`. Header names are tokens (`!#$%&'*+-.^_`|~` and alphanumerics); obs-fold (line folding) is rejected; bare `LF` line endings are rejected in strict mode; a request line or header containing NUL, CR or LF in a *value* supplied by the caller is `ERR_HTTP_INVALID_HEADER` (header injection defence).

## 2.4 Connection Management

HTTP/1.1 connections are persistent by default; reuse requires the previous response fully consumed or drained within `drain_limit` (default 64 KiB; beyond it the connection is closed). `Connection: close` in either direction, HTTP/1.0 without `keep-alive`, or an undelimited body ends reuse. A reused idle connection can race with a server-side close: a request that fails *before any response byte* on a reused connection is replayed once on a fresh connection if the method is idempotent or the body is replayable-and-the-request-was-never-written (the client tracks "request bytes fully flushed"). HTTP/2 (RFC 9113) multiplexes streams on one connection per origin (or per coalesced origin set sharing a certificate and resolving to the same IP); HTTP/3 (RFC 9114) does the same over QUIC. See section 7.9-7.10 for protocol details.

---

# 3. NATIVE `$std::http`

```vetra
$enum: HttpVersion { Http10, Http11, Http2, Http3 }
$enum: HttpVersionPolicy { Http11Only, Http2PriorKnowledge, Auto, PreferHttp3 }       # Auto = ALPN h2 then http/1.1; PreferHttp3 = Alt-Svc / HTTPS RR driven with TCP fallback
$enum: HttpMethod { Get, Head, Post, Put, Delete, Patch, Options, Trace, Connect, Custom(str) }
$enum: Jitter { None, Full, Equal, Decorrelated }                                    # AWS backoff taxonomy
$enum: VerifyMode { Full, HostnameOnly, None }                                       # None emits $warn(insecure_tls_request) per request and is refused under the `fips_only` profile
$enum: ProxyKind { Http, Https, Socks4, Socks4a, Socks5, Socks5h }

$struct: HttpTimeouts {
    $field: Option[f64] dns_secs;            # default 5
    $field: Option[f64] connect_secs;        # per address attempt budget, default 10 (overall bounded by Happy Eyeballs)
    $field: Option[f64] tls_handshake_secs;  # default 10
    $field: Option[f64] write_secs;          # whole request write, default 60
    $field: Option[f64] first_byte_secs;     # time to first response byte, default 30
    $field: Option[f64] read_idle_secs;      # max gap between body chunks, default 30
    $field: Option[f64] total_secs;          # whole call including redirects/retries, default None
    $field: Option[f64] pool_acquire_secs;   # wait for a pool slot, default 30
}

$struct: RedirectPolicy {
    $field: u32 max_redirects;               # default 10; 0 disables following
    $field: bool allow_https_downgrade;      # https -> http, default false (ERR_HTTP_REDIRECT_BLOCKED)
    $field: bool keep_auth_cross_origin;     # default false: Authorization/Proxy-Authorization/Cookie stripped on origin change
    $field: bool rewrite_post_to_get;        # 301/302 historic behaviour, default true
    $field: bool referer;                    # add Referer, default false
    $field: $list[str] allowed_schemes;      # default ["http", "https"]
}

$struct: Backoff { $field: f64 base_secs; $field: f64 factor; $field: f64 max_secs; $field: Jitter jitter; }
$struct: RetryPolicy {
    $field: u32 max_attempts;                # total attempts including the first; default 1 (no retry)
    $field: Backoff backoff;                 # default base 0.2 s, factor 2.0, max 30 s, Full jitter
    $field: $list[u16] retry_on_status;      # default [429, 502, 503, 504]
    $field: bool retry_on_connect_error;     # default true when max_attempts > 1
    $field: bool retry_on_timeout;           # default false (a timed-out request may have executed)
    $field: bool retry_non_idempotent;       # default false
    $field: bool honor_retry_after;          # default true, capped by retry_after_max_secs
    $field: f64 retry_after_max_secs;        # default 120
    $field: f64 budget_ratio;                # retries may not exceed this fraction of recent requests (token bucket), default 0.2
}

$struct: PoolConfig {
    $field: u32 max_total;                   # default 100
    $field: u32 max_idle_per_host;           # default 10
    $field: f64 idle_timeout_secs;           # default 90
    $field: f64 max_lifetime_secs;           # default 600
    $field: u32 h2_max_concurrent_streams;   # client-side cap; effective = min(this, server SETTINGS_MAX_CONCURRENT_STREAMS)
    $field: f64 h2_keepalive_interval_secs;  # PING interval while idle, default 30
    $field: f64 h2_keepalive_timeout_secs;   # default 10
    $field: bool h2_adaptive_window;         # BDP-based flow-control window growth
    $field: usize max_header_bytes;          # response header limit, default 64 KiB
}

$struct: ProxyConfig {
    $field: ProxyKind kind;
    $field: str url;
    $field: Option[($secret str, $secret str)] auth;
    $field: $list[str] no_proxy;             # hosts, domain suffixes (".example.com"), IP/CIDR, "*", optional ":port"
    $field: Option[$list[(str, str)]] connect_headers;
    $field: bool from_env;                   # read HTTP_PROXY/HTTPS_PROXY/ALL_PROXY/NO_PROXY (and lowercase)
}

$struct: TlsClientConfig {
    $field: VerifyMode verify;
    $field: Option[str] min_version;         # "1.2" default, "1.3" under strict profile
    $field: $list[str] alpn;                 # default ["h2", "http/1.1"]
    $field: Option[str] ca_bundle_path;
    $field: Option[(str, $secret str)] client_cert;   # (cert chain PEM path, key path/password)
    $field: $list[$buf[u8, 32]] pinned_spki_sha256;   # SPKI pins (RFC 7469 style), any match passes; mismatch -> ERR_HTTP_PIN_MISMATCH
    $field: Option[str] sni_override;
    $field: bool require_ocsp_staple;
    $field: bool session_resumption;         # default true (tickets in secure memory)
    $field: bool early_data;                 # 0-RTT: only for safe methods, default false
}

$struct: HttpClientBuilder {
    $field: HttpVersionPolicy version;
    $field: HttpTimeouts timeouts;
    $field: RedirectPolicy redirects;
    $field: RetryPolicy retry;
    $field: PoolConfig pool;
    $field: Option[ProxyConfig] proxy;
    $field: TlsClientConfig tls;
    $field: Option[str] user_agent;          # default "vetra-http/<version>"
    $field: $list[(str, str)] default_headers;
    $field: bool decompress;                 # default true
    $field: usize max_response_bytes;        # default 256 MiB buffered; streaming unlimited
    $field: usize max_decompressed_ratio;    # default 100 (decompression-bomb guard)
    $field: bool strict_framing;
    $field: bool https_only;                 # reject http:// URLs
    $field: bool block_private_addresses;    # SSRF defence: loopback/link-local/RFC 1918/ULA after DNS resolution and after every redirect
    $field: Option[CookieStore] cookies;
    $field: Option[HstsStore] hsts;
    $field: Option[HttpCacheConfig] cache;
    $field: u16 local_port_hint;             # 0 = ephemeral
    $field: Option[str] bind_interface_or_addr;
    $field: bool tcp_nodelay;                # default true
    $field: Option[f64] tcp_keepalive_secs;  # default 60
}

$cls: "HttpClientBuilderOps" {
    $static $method: "new"() -> HttpClientBuilder;                                   # COMPUTE; defaults as in section 1
    $static $method: "build"(HttpClientBuilder b) -> Result[HttpClient, HttpClientError];    # validates (e.g. Http2PriorKnowledge + proxy Http is rejected)
    $static $method: "add_interceptor"(&mut HttpClientBuilder b, Box[dyn Interceptor] i) -> void;
    $static $method: "add_listener"(&mut HttpClientBuilder b, Box[dyn HttpEventListener] l) -> void;
    $static $method: "resolver"(&mut HttpClientBuilder b, Box[dyn Resolver] r) -> void;            # custom DNS (DoH, static map, SRV)
    $static $method: "connector"(&mut HttpClientBuilder b, Box[dyn Connector] c) -> void;          # custom transport (unix socket, vsock, test pipe)
}

$enum: Body {
    Empty,
    Bytes($buf[u8]),
    Text(str),
    Form($list[(str, str)]),                                   # application/x-www-form-urlencoded
    Json(str),                                                 # pre-serialized JSON text; sets Content-Type
    Multipart(MultipartForm),
    File(str path, u64 offset, Option[u64] len),               # streamed from disk, replayable
    Stream($stream[$buf[u8]], Option[u64] len)                 # chunked when len is None; not replayable ($stream per R2-G2-01)
}

$struct: HttpRequest {
    $field: HttpMethod method;
    $field: str url;
    $field: $list[(str, str)] headers;                         # multi-valued, order preserved, names case-insensitive
    $field: Body body;
    $field: Option[HttpTimeouts] timeouts;                     # per-request override
    $field: Option[HttpVersion] version;
    $field: Option[Box[dyn AuthBase]] auth;
    $field: $dict[str, str] extensions;                        # opaque per-request tags for interceptors/listeners
}

$struct: HttpTimings { $field: f64 dns; $field: f64 connect; $field: f64 tls; $field: f64 request_sent; $field: f64 first_byte; $field: f64 body; $field: f64 total; $field: u32 redirects; $field: u32 retries; }
$struct: TlsInfo { $field: str version; $field: str cipher; $field: str alpn; $field: bool resumed; $field: bool early_data_accepted; $field: $buf[u8, 32] peer_spki_sha256; $field: str peer_subject; }

$struct: HttpResponse {
    $field: u16 status;
    $field: str reason;
    $field: HttpVersion version;
    $field: $list[(str, str)] headers;
    $field: str url;                                            # final URL after redirects
    $field: $list[HttpResponse] history;                        # redirect chain (bodies dropped)
    $field: Option[str] remote_addr;
    $field: Option[TlsInfo] tls;
    $field: HttpTimings timings;
    $field: bool from_cache;
}

$cls: "HttpClient" {
    $mtd:"execute"(HttpRequest req) -> $handle[Result[HttpResponse, HttpClientError]];                 # ASYNC; body streamed lazily
    $mtd:"send_buffered"(HttpRequest req) -> $handle[Result[(HttpResponse, $buf[u8]), HttpClientError]];   # ASYNC; reads body up to max_response_bytes
    $mtd:"get"(str url) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"head"(str url) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"post_json"(str url, str json_text) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"post_form"(str url, $list[(str, str)] fields) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"put_bytes"(str url, $buf[u8] data) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"delete"(str url) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"download_to_file"(str url, str path, bool resume) -> $handle[Result[u64, HttpClientError]];   # ASYNC; Range resume with If-Range validator, atomic rename on success
    $mtd:"upload_file"(HttpMethod method, str url, str path) -> $handle[Result[HttpResponse, HttpClientError]];
    $mtd:"ws_connect"(str url, $list[str] subprotocols) -> $handle[Result[WebSocketConn, HttpClientError]];   # RFC 6455 over h1, RFC 8441 over h2
    $mtd:"pool_stats"() -> PoolStats;                                                                    # COMPUTE
    $mtd:"close_idle"() -> u32;
    $mtd:"close"() -> $handle[Result[$void, HttpClientError]];                                       # graceful: GOAWAY / close_notify
}

$cls: "HttpResponseBody" {
    $mtd:"bytes"() -> $handle[Result[$buf[u8], HttpClientError]];                       # ASYNC; honours max_response_bytes
    $mtd:"text"() -> $handle[Result[str, HttpClientError]];                             # charset: Content-Type param > BOM > UTF-8; legacy text/* ISO-8859-1 only with legacy_latin1_text
    $mtd:"json_text"() -> $handle[Result[str, HttpClientError]];                        # validates application/json or +json suffix when strict_content_type
    $mtd:"chunks"() -> $stream[$buf[u8]];                                               # ASYNC per chunk, decompressed unless raw
    $mtd:"lines"() -> $stream[str];
    $mtd:"sse_events"() -> $stream[SseEvent];                                           # text/event-stream parser (data/event/id/retry fields)
    $mtd:"drain"() -> $handle[Result[$void, HttpClientError]];                          # return connection to pool if cheap, else close
    $mtd:"trailers"() -> $list[(str, str)];
}

$struct: SseEvent { $field: Option[str] event; $field: str data; $field: Option[str] id; $field: Option[u64] retry_ms; }
$struct: PoolStats { $field: u32 active; $field: u32 idle; $field: u32 waiting; $field: u32 h2_connections; $field: u32 h2_streams_open; $field: u64 total_requests; $field: u64 reused_connections; }

$trait: Interceptor {                                                 # OkHttp/reqwest-middleware style chain
    $async $fn:"intercept"(HttpRequest req, &mut NextHandler next) -> Result[HttpResponse, HttpClientError];
}
$cls: "NextHandler" { $async $mtd:"proceed"(HttpRequest req) -> Result[HttpResponse, HttpClientError]; }

$enum: HttpEvent {                                                    # OkHttp EventListener / libcurl CURLINFO timing parity
    CallStart, DnsStart(str host), DnsEnd(str host, $list[str] addrs), ConnectStart(str addr), ConnectEnd(str addr, str proto), ConnectFailed(str addr, str err),
    TlsStart, TlsEnd(TlsInfo info), ConnectionAcquired(bool reused), RequestHeadersEnd, RequestBodyEnd(u64 bytes), ResponseHeadersStart,
    ResponseHeadersEnd(u16 status), ResponseBodyEnd(u64 bytes), Redirect(str from, str to, u16 status), Retry(u32 attempt, f64 delay_secs), CacheHit(bool revalidated), CallEnd, CallFailed(str err)
}
$trait: HttpEventListener { $fn:"on_event"(&str call_id, HttpEvent ev) -> void; }       # must not block; COMPUTE budget 50 microseconds
$trait: Resolver { $async $fn:"resolve"(str host, u16 port) -> Result[$list[str], HttpClientError]; }
$trait: Connector { $async $fn:"connect"(str addr, &TlsClientConfig tls) -> Result[Box[dyn HttpTransportStream], HttpClientError]; }
$trait: HttpTransportStream { $async $fn:"read"(&mut $buf[u8] dst) -> Result[usize, HttpClientError]; $async $fn:"write"(&$buf[u8] src) -> Result[usize, HttpClientError]; $fn:"close"() -> void; }

$cls: "WebSocketConn" {
    $async $mtd:"recv"() -> Result[(WsOpcode, $buf[u8]), HttpClientError];
    $async $mtd:"send"(WsOpcode op, &$buf[u8] payload) -> Result[$void, HttpClientError];
    $async $mtd:"close"(u16 code, str reason) -> Result[$void, HttpClientError];
    $mtd:"subprotocol"() -> Option[str];
}
$enum: WsOpcode : u8 { Continuation = 0x0, Text = 0x1, Binary = 0x2, Close = 0x8, Ping = 0x9, Pong = 0xA }
```

Semantics: `execute` resolves the URL (IDNA, default ports), consults HSTS (upgrade `http` to `https` for known hosts), checks the cache, picks or opens a connection (pool key = scheme, host, port, proxy, TLS config hash, version), applies interceptors in order (outermost first), writes the request, reads response headers, then runs redirect/retry/auth/cache logic; the returned `HttpResponse` owns the live body, which must be consumed, drained or dropped (`$drop` closes or returns the connection). `total_secs` is a deadline for the entire call, enforced with a single timer cancelled on completion; per-phase timeouts are enforced by the same timer wheel (no thread per timeout).

Worked example (typed JSON GET with retries, explicit limits and an interceptor adding a request id):

```vetra
$struct: RequestIdInterceptor { $field: str prefix; }
$cls: "RequestIdInterceptorImpl" $impl Interceptor {
    $async $mtd:"intercept"(HttpRequest req, &mut NextHandler next) -> Result[HttpResponse, HttpClientError] {
        req.headers.push(("x-request-id", new_request_id()));
        $ret next.proceed(req).await;
    }
}

$async $fn:"fetch_user"(HttpClient client, str base, u64 id) -> Result[str, HttpClientError] {
    $var: HttpRequest req <- HttpRequest { method: HttpMethod::Get, url: base + "/v1/users/" + id.to_str(), headers: [("accept", "application/json")],
                                           body: Body::Empty, timeouts: None, version: None, auth: None, extensions: {} };
    $var: (HttpResponse resp, $buf[u8] bytes) <-- client.send_buffered(req).await?;
    $if (resp.status >= 400u16) { $ret Err(HttpClientError::ERR_HTTP_STATUS); }
    $ret Ok(utf8_decode(&bytes)?);
}
```

---

# 4. `$std::requests` PARITY

Semantics follow `requests` 2.3x: `Session` merges per-request settings with session defaults (`headers` dict-merge with `None` removing a key; `params`, `cookies`, `auth`, `proxies`, `verify`, `cert`, `hooks`); `trust_env` reads proxy variables, `.netrc` credentials and `REQUESTS_CA_BUNDLE`/`CURL_CA_BUNDLE`; default `max_redirects = 30`; **no default timeout in `requests`**, but the Vetra facade applies the native defaults of section 1 unless `timeout = None` is passed *explicitly* (then only `total` is unbounded and a `$warn(no_timeout)` is emitted); redirect handling rewrites the method per `rebuild_method` (`303` non-HEAD to `GET`, `302` non-HEAD to `GET`, `301` `POST` to `GET`) and `rebuild_auth` strips `Authorization` when the host or port changes (an `http` to `https` upgrade on the same host with default ports keeps it); `Response.text` uses `encoding` from `Content-Type`, falling back to `ISO-8859-1` for `text/*` without charset (RFC 2616 legacy) **only** when `legacy_latin1_text` is set (default: `apparent_encoding` detection, then UTF-8); `Response.json()` raises `JSONDecodeError`-equivalent as `RequestException` with `ERR_HTTP_DECODE`.

```vetra
$struct: RequestsCodes {
    u16 ok <- 200u16;
    u16 created <- 201u16;
    u16 no_content <- 204u16;
    u16 moved_permanently <- 301u16;
    u16 found <- 302u16;
    u16 temporary_redirect <- 307u16;
    u16 permanent_redirect <- 308u16;
    u16 bad_request <- 400u16;
    u16 unauthorized <- 401u16;
    u16 forbidden <- 403u16;
    u16 not_found <- 404u16;
    u16 too_many_requests <- 429u16;
    u16 internal_server_error <- 500u16;
    u16 bad_gateway <- 502u16;
    u16 service_unavailable <- 503u16;
    u16 gateway_timeout <- 504u16;
}

$trait: AuthBase {
    $fn:"apply_auth"(&mut PreparedRequest req) -> void;
}

$cls: "HTTPBasicAuth" $impl AuthBase {
    $static $method: "new"(str username, str password) -> HTTPBasicAuth;
    $mtd:"apply_auth"(&mut PreparedRequest req) -> void;
}

$cls: "HTTPDigestAuth" $impl AuthBase {
    $static $method: "new"(str username, str password) -> HTTPDigestAuth;
    $mtd:"apply_auth"(&mut PreparedRequest req) -> void;
}

$cls: "HTTPProxyAuth" $impl AuthBase {
    $static $method: "new"(str username, str password) -> HTTPProxyAuth;
    $mtd:"apply_auth"(&mut PreparedRequest req) -> void;
}

$cls: "RequestsCookieJar" {
    $static $method: "new"() -> RequestsCookieJar;
    $mtd:"set"(str name, str value, Option[str] domain <- None, str path <- "/", bool secure <- false, Option[i64] expires <- None) -> void;
    $mtd:"get"(str name, Option[str] default_val <- None, Option[str] domain <- None, Option[str] path <- None) -> Option[str];
    $mtd:"get_dict"(Option[str] domain <- None, Option[str] path <- None) -> $dict[str, str];
    $mtd:"clear"(Option[str] domain <- None, Option[str] path <- None, Option[str] name <- None) -> void;
    $mtd:"update"(&RequestsCookieJar other) -> void;
}

$cls: "Request" {
    $field: str method;
    $field: str url;
    $field: $dict[str, str] headers;
    $field: $dict[str, str] params;
    $field: Option[$buf[u8]] data;
    $field: Option[Any] json;
    $field: Option[RequestsCookieJar] cookies;
    $field: Option[Box[dyn AuthBase]] auth;
    $static $method: "new"(str method, str url) -> Request;
    $mtd:"prepare"() -> PreparedRequest;
}

$cls: "PreparedRequest" {
    $field: str method;
    $field: str url;
    $field: $dict[str, str] headers;
    $field: Option[$buf[u8]] body;
    $mtd:"prepare_url"(str url, &$dict[str, str] params) -> void;
    $mtd:"prepare_headers"(&$dict[str, str] headers) -> void;
    $mtd:"prepare_body"(Option[$buf[u8]] data, Option[Any] json) -> void;
    $mtd:"prepare_auth"(&dyn AuthBase auth) -> void;
    $mtd:"prepare_cookies"(&RequestsCookieJar cookies) -> void;
}

$cls: "RequestsResponse" {
    $field: u16 status_code;
    $field: str reason;
    $field: str url;
    $field: $dict[str, str] headers;
    $field: RequestsCookieJar cookies;
    $field: Option[str] encoding;
    $field: str apparent_encoding;
    $field: f64 elapsed_secs;
    $field: $list[RequestsResponse] history;
    $field: PreparedRequest request;

    $mtd:"ok"() -> bool;
    $mtd:"is_redirect"() -> bool;
    $mtd:"content"() -> $buf[u8];
    $mtd:"text"() -> str;
    $mtd:"json"() -> Result[Any, RequestException];
    $mtd:"raise_for_status"() -> Result[void, HttpStatusError];
    $mtd:"iter_content"(usize chunk_size <- 8192usize, bool decode_unicode <- false) -> $list[$buf[u8]];
    $mtd:"iter_lines"(usize chunk_size <- 512usize, bool decode_unicode <- true) -> $list[str];
    $mtd:"close"() -> void;
}

$cls: "HTTPAdapter" {
    $static $method: "new"(u32 pool_connections <- 10u32, u32 pool_maxsize <- 10u32, Option[Retry] max_retries <- None, bool pool_block <- false) -> HTTPAdapter;
    $mtd:"send"(&PreparedRequest request, bool stream <- false, f64 timeout_secs <- 30.0, Option[SSLContext] verify <- None, Option[str] cert <- None, Option[$dict[str, str]] proxies <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"get_connection_with_tls_context"(&PreparedRequest request, bool verify <- true) -> Result[HTTPSConnectionPool, RequestException];
    $mtd:"close"() -> void;
}

$cls: "Session" {
    $field: $dict[str, str] headers;
    $field: RequestsCookieJar cookies;
    $field: $dict[str, str] proxies;
    $field: $dict[str, str] params;
    $field: bool stream;
    $field: bool trust_env;
    $field: u32 max_redirects;
    $field: Option[SSLContext] ssl_context;

    $static $method: "new"() -> Session;
    $mtd:"mount"(str prefix, HTTPAdapter adapter) -> void;
    $mtd:"prepare_request"(&Request req) -> PreparedRequest;
    $mtd:"send"(&PreparedRequest request, Option[f64] timeout <- None, bool allow_redirects <- true, bool stream <- false) -> Result[RequestsResponse, RequestException];
    $mtd:"request"(str method, str url, Option[$dict[str, str]] params <- None, Option[$buf[u8]] data <- None, Option[Any] json <- None, Option[$dict[str, str]] headers <- None, Option[f64] timeout <- None, bool allow_redirects <- true) -> Result[RequestsResponse, RequestException];
    $mtd:"get"(str url, Option[$dict[str, str]] params <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"options"(str url) -> Result[RequestsResponse, RequestException];
    $mtd:"head"(str url) -> Result[RequestsResponse, RequestException];
    $mtd:"post"(str url, Option[$buf[u8]] data <- None, Option[Any] json <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"put"(str url, Option[$buf[u8]] data <- None, Option[Any] json <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"patch"(str url, Option[$buf[u8]] data <- None, Option[Any] json <- None) -> Result[RequestsResponse, RequestException];
    $mtd:"delete"(str url) -> Result[RequestsResponse, RequestException];
    $mtd:"close"() -> void;
}

$fn:"requests_request"(str method, str url, Option[$dict[str, str]] params <- None, Option[$buf[u8]] data <- None, Option[Any] json <- None, Option[$dict[str, str]] headers <- None, Option[f64] timeout <- None) -> Result[RequestsResponse, RequestException];
$fn:"requests_get"(str url, Option[$dict[str, str]] params <- None, Option[$dict[str, str]] headers <- None, Option[f64] timeout <- None) -> Result[RequestsResponse, RequestException];
$fn:"requests_post"(str url, Option[$buf[u8]] data <- None, Option[Any] json <- None, Option[$dict[str, str]] headers <- None, Option[f64] timeout <- None) -> Result[RequestsResponse, RequestException];
$fn:"requests_put"(str url, Option[$buf[u8]] data <- None, Option[Any] json <- None) -> Result[RequestsResponse, RequestException];
$fn:"requests_patch"(str url, Option[$buf[u8]] data <- None, Option[Any] json <- None) -> Result[RequestsResponse, RequestException];
$fn:"requests_delete"(str url) -> Result[RequestsResponse, RequestException];
$fn:"requests_head"(str url) -> Result[RequestsResponse, RequestException];
$fn:"requests_options"(str url) -> Result[RequestsResponse, RequestException];
```

Additions (all `$std::requests`, each ASYNC in awaited form unless COMPUTE):

```vetra
$struct: RequestsHooks { $field: $list[fn(&mut RequestsResponse) -> void] response; }            # only the `response` hook exists upstream

$cls: "SessionExt" {
    $mtd:"merge_environment_settings"(str url, &$dict[str, str] proxies, Option[bool] stream, Option[bool] verify, Option[str] cert) -> $dict[str, Any];   # COMPUTE: env proxies, NO_PROXY, CA bundle env vars
    $mtd:"get_adapter"(str url) -> Option[&HTTPAdapter];                                 # longest-prefix mount match
    $mtd:"rebuild_auth"(&mut PreparedRequest prepared, &RequestsResponse response) -> void;
    $mtd:"rebuild_proxies"(&PreparedRequest prepared, &$dict[str, str] proxies) -> $dict[str, str];
    $mtd:"rebuild_method"(&mut PreparedRequest prepared, &RequestsResponse response) -> void;
    $mtd:"resolve_redirects"(&RequestsResponse resp, &PreparedRequest req, bool stream, Option[f64] timeout, bool yield_requests) -> Result[$list[RequestsResponse], RequestException];
    $mtd:"should_strip_auth"(str old_url, str new_url) -> bool;
    $mtd:"get_redirect_target"(&RequestsResponse resp) -> Option[str];
}
$cls: "RequestsResponseExt" {
    $mtd:"links"() -> $dict[str, $dict[str, str]];                                         # parsed RFC 8288 Link header keyed by rel
    $mtd:"next"() -> Option[PreparedRequest];                                              # prepared follow-up when allow_redirects=false
    $mtd:"is_permanent_redirect"() -> bool;                                               # 301 or 308
    $mtd:"raw"() -> Box[dyn SyncByteStream];                                               # un-decoded stream (stream=true)
    $mtd:"num_bytes_downloaded"() -> u64;
}
$fn:"requests_dict_from_cookiejar"(&RequestsCookieJar jar) -> $dict[str, str];
$fn:"requests_cookiejar_from_dict"(&$dict[str, str] d) -> RequestsCookieJar;
$fn:"requests_get_netrc_auth"(str url, Option[str] netrc_path) -> Option[(str, str)];            # ~/.netrc or _netrc; only when trust_env
$fn:"requests_get_environ_proxies"(str url, Option[str] no_proxy) -> $dict[str, str];
$fn:"requests_should_bypass_proxies"(str url, Option[str] no_proxy) -> bool;                      # NO_PROXY suffix / CIDR / '*' rules
$fn:"requests_requote_uri"(str uri) -> str;                                                       # unquote unreserved, quote illegal, keep reserved
$fn:"requests_parse_dict_header"(str value) -> $dict[str, str];                                   # key="v", key=v lists (digest challenge parsing)
$fn:"requests_default_headers"() -> $dict[str, str];                                               # User-Agent, Accept-Encoding, Accept: */*, Connection: keep-alive
$fn:"requests_codes_name"(u16 status) -> str;                                                      # reason phrase from the table below
```

`HTTPAdapter` also exposes `pool_connections` (number of pools = distinct hosts) and `pool_maxsize` (connections per pool); `pool_block = true` makes an exhausted pool wait up to `pool_acquire_secs` rather than open a throw-away connection (the `requests` default of `false` discards the excess connection after use; Vetra instead returns `ERR_HTTP_POOL_TIMEOUT` semantics through the existing `PoolTimeout` variant). `Retry` is shared with `$std::urllib3` (section 6).

## 4.1 Complete Status-Code Table (`requests.codes` / `httpx.codes` names)

| Code | Reason phrase (IANA) | Aliases (`codes.<name>`) |
| :-: | :--- | :--- |
| 100 | Continue | `continue` |
| 101 | Switching Protocols | `switching_protocols` |
| 102 | Processing | `processing` |
| 103 | Early Hints | `early_hints` |
| 200 | OK | `ok`, `okay`, `all_ok`, `all_okay`, `all_good` |
| 201 | Created | `created` |
| 202 | Accepted | `accepted` |
| 203 | Non-Authoritative Information | `non_authoritative_info` |
| 204 | No Content | `no_content` |
| 205 | Reset Content | `reset_content`, `reset` |
| 206 | Partial Content | `partial_content`, `partial` |
| 207 | Multi-Status | `multi_status`, `multiple_status`, `multi_stati`, `multiple_stati` |
| 208 | Already Reported | `already_reported` |
| 226 | IM Used | `im_used` |
| 300 | Multiple Choices | `multiple_choices` |
| 301 | Moved Permanently | `moved_permanently`, `moved` |
| 302 | Found | `found` |
| 303 | See Other | `see_other`, `other` |
| 304 | Not Modified | `not_modified` |
| 305 | Use Proxy | `use_proxy` |
| 307 | Temporary Redirect | `temporary_redirect`, `temporary_moved`, `temporary` |
| 308 | Permanent Redirect | `permanent_redirect` |
| 400 | Bad Request | `bad_request`, `bad` |
| 401 | Unauthorized | `unauthorized` |
| 402 | Payment Required | `payment_required`, `payment` |
| 403 | Forbidden | `forbidden` |
| 404 | Not Found | `not_found` |
| 405 | Method Not Allowed | `method_not_allowed`, `not_allowed` |
| 406 | Not Acceptable | `not_acceptable` |
| 407 | Proxy Authentication Required | `proxy_authentication_required`, `proxy_auth`, `proxy_authentication` |
| 408 | Request Timeout | `request_timeout`, `timeout` |
| 409 | Conflict | `conflict` |
| 410 | Gone | `gone` |
| 411 | Length Required | `length_required` |
| 412 | Precondition Failed | `precondition_failed`, `precondition` |
| 413 | Content Too Large | `request_entity_too_large`, `payload_too_large` |
| 414 | URI Too Long | `request_uri_too_large`, `uri_too_long` |
| 415 | Unsupported Media Type | `unsupported_media_type`, `unsupported_media` |
| 416 | Range Not Satisfiable | `requested_range_not_satisfiable`, `range_not_satisfiable` |
| 417 | Expectation Failed | `expectation_failed` |
| 418 | I'm a Teapot (unused) | `im_a_teapot`, `teapot`, `i_am_a_teapot` |
| 421 | Misdirected Request | `misdirected_request` |
| 422 | Unprocessable Content | `unprocessable_entity`, `unprocessable_content`, `unprocessable` |
| 423 | Locked | `locked` |
| 424 | Failed Dependency | `failed_dependency`, `dependency` |
| 425 | Too Early | `too_early` |
| 426 | Upgrade Required | `upgrade_required`, `upgrade` |
| 428 | Precondition Required | `precondition_required` |
| 429 | Too Many Requests | `too_many_requests`, `too_many` |
| 431 | Request Header Fields Too Large | `header_fields_too_large`, `request_header_fields_too_large` |
| 451 | Unavailable For Legal Reasons | `unavailable_for_legal_reasons`, `legal_reasons` |
| 500 | Internal Server Error | `internal_server_error`, `server_error` |
| 501 | Not Implemented | `not_implemented` |
| 502 | Bad Gateway | `bad_gateway` |
| 503 | Service Unavailable | `service_unavailable`, `unavailable` |
| 504 | Gateway Timeout | `gateway_timeout` |
| 505 | HTTP Version Not Supported | `http_version_not_supported`, `http_version` |
| 506 | Variant Also Negotiates | `variant_also_negotiates` |
| 507 | Insufficient Storage | `insufficient_storage` |
| 508 | Loop Detected | `loop_detected` |
| 510 | Not Extended | `not_extended` |
| 511 | Network Authentication Required | `network_authentication_required`, `network_auth`, `network_authentication` |

The `RequestsCodes` struct above holds the most-used subset as constants; the full table is available as `requests_codes_name`. `requests.codes` also defines `\o/` and `✓` for 200 (not provided: non-identifier aliases are N-A).

---

# 5. `$std::httpx` PARITY

Semantics follow `httpx` 0.27+: default timeout 5 s for each of connect/read/write/pool (the facade applies this default; the native client's different defaults are used only through `HttpClientBuilder`), `follow_redirects = false` by default (opposite of `requests`), `max_redirects = 20`, `Limits(max_connections = 100, max_keepalive_connections = 20, keepalive_expiry = 5.0)`; redirect method rewriting follows `requests` (`303` and `302` non-HEAD to `GET`, `301` `POST` to `GET`); `Client.stream(...)` yields a response whose body is read lazily; `Response.encoding` is taken from `Content-Type`, else decoded as UTF-8 with detection fallback; `Response.json()` accepts any JSON; `raise_for_status()` raises on `4xx/5xx` only, `1xx/3xx` are returned (`redirect` statuses raise `HttpStatusError` when `follow_redirects = false` *and* `raise_for_status` is called, matching httpx's "Redirect response" message); `AsyncClient` shares the connection pool across tasks and multiplexes HTTP/2 streams on one connection per origin.

```vetra
$cls: "HttpxURL" {
    $field: str scheme;
    $field: str host;
    $field: Option[u16] port;
    $field: str path;
    $field: str query;
    $field: str fragment;
    $static $method: "new"(str url) -> Result[HttpxURL, RequestException];
    $mtd:"copy_with"(Option[str] path <- None, Option[str] query <- None, Option[u16] port <- None) -> HttpxURL;
    $mtd:"join"(str relative_url) -> HttpxURL;
    $mtd:"to_str"() -> str;
}

$cls: "HttpxHeaders" {
    $static $method: "new"(Option[$dict[str, str]] init <- None) -> HttpxHeaders;
    $mtd:"get"(str key, Option[str] default_val <- None) -> Option[str];
    $mtd:"get_list"(str key, bool split_commas <- false) -> $list[str];
    $mtd:"set"(str key, str value) -> void;
    $mtd:"multi_items"() -> $list[(str, str)];
}

$cls: "QueryParams" {
    $static $method: "new"(Option[$dict[str, str]] init <- None) -> QueryParams;
    $mtd:"get"(str key) -> Option[str];
    $mtd:"get_list"(str key) -> $list[str];
    $mtd:"set"(str key, str value) -> QueryParams;
    $mtd:"merge"(&QueryParams other) -> QueryParams;
}

$cls: "HttpxCookies" {
    $static $method: "new"() -> HttpxCookies;
    $mtd:"set"(str name, str value, str domain <- "", str path <- "/") -> void;
    $mtd:"get"(str name, Option[str] domain <- None, Option[str] path <- None) -> Option[str];
    $mtd:"clear"() -> void;
}

$struct: HttpxLimits {
    Option[u32] max_connections;
    Option[u32] max_keepalive_connections;
    Option[f64] keepalive_expiry;
}

$struct: HttpxTimeout {
    Option[f64] connect;
    Option[f64] read;
    Option[f64] write;
    Option[f64] pool;
}

$struct: HttpxProxy {
    str url;
    Option[(str, str)] auth;
    Option[HttpxHeaders] headers;
    Option[SSLContext] ssl_context;
}

$trait: HttpxAuth {
    $fn:"auth_flow"(&mut HttpxRequest req) -> void;
}

$cls: "HttpxBasicAuth"  $impl HttpxAuth { $static $method: "new"(str username, str password) -> HttpxBasicAuth; $mtd:"auth_flow"(&mut HttpxRequest req) -> void; }
$cls: "HttpxDigestAuth" $impl HttpxAuth { $static $method: "new"(str username, str password) -> HttpxDigestAuth; $mtd:"auth_flow"(&mut HttpxRequest req) -> void; }
$cls: "NetRCAuth"       $impl HttpxAuth { $static $method: "new"(Option[str] file <- None) -> NetRCAuth; $mtd:"auth_flow"(&mut HttpxRequest req) -> void; }
$cls: "FunctionAuth"    $impl HttpxAuth { $static $method: "new"(fn(&mut HttpxRequest) -> void func) -> FunctionAuth; $mtd:"auth_flow"(&mut HttpxRequest req) -> void; }

$trait: SyncByteStream  { $fn:"iter_bytes"() -> $list[$buf[u8]]; $fn:"close"() -> void; }
$trait: AsyncByteStream { $async $fn:"aiter_bytes"() -> $list[$buf[u8]]; $async $fn:"aclose"() -> void; }

$trait: BaseTransport {
    $fn:"handle_request"(&HttpxRequest request) -> Result[HttpxResponse, RequestException];
    $fn:"close"() -> void;
}

$trait: AsyncBaseTransport {
    $async $fn:"handle_async_request"(&HttpxRequest request) -> Result[HttpxResponse, RequestException];
    $async $fn:"aclose"() -> void;
}

$cls: "HTTPTransport"      $impl BaseTransport      { $static $method: "new"(bool http2 <- false, u32 retries <- 0u32, Option[HttpxLimits] limits <- None, Option[SSLContext] verify <- None) -> HTTPTransport; $mtd:"handle_request"(&HttpxRequest req) -> Result[HttpxResponse, RequestException]; $mtd:"close"() -> void; }
$cls: "AsyncHTTPTransport" $impl AsyncBaseTransport { $static $method: "new"(bool http2 <- false, u32 retries <- 0u32, Option[HttpxLimits] limits <- None, Option[SSLContext] verify <- None) -> AsyncHTTPTransport; $async $mtd:"handle_async_request"(&HttpxRequest req) -> Result[HttpxResponse, RequestException]; $async $mtd:"aclose"() -> void; }
$cls: "MockTransport"      $impl BaseTransport, AsyncBaseTransport { $static $method: "new"(fn(&HttpxRequest) -> HttpxResponse handler) -> MockTransport; $mtd:"handle_request"(&HttpxRequest req) -> Result[HttpxResponse, RequestException]; $async $mtd:"handle_async_request"(&HttpxRequest req) -> Result[HttpxResponse, RequestException]; $mtd:"close"() -> void; $async $mtd:"aclose"() -> void; }
$cls: "WSGITransport"      $impl BaseTransport      { $static $method: "new"(Any wsgi_app) -> WSGITransport; $mtd:"handle_request"(&HttpxRequest req) -> Result[HttpxResponse, RequestException]; $mtd:"close"() -> void; }
$cls: "ASGITransport"      $impl AsyncBaseTransport { $static $method: "new"(Any asgi_app, str root_path <- "") -> ASGITransport; $async $mtd:"handle_async_request"(&HttpxRequest req) -> Result[HttpxResponse, RequestException]; $async $mtd:"aclose"() -> void; }

$cls: "HttpxRequest" {
    $field: str method;
    $field: HttpxURL url;
    $field: HttpxHeaders headers;
    $field: $buf[u8] content;
    $static $method: "new"(str method, str url, Option[HttpxHeaders] headers <- None, Option[$buf[u8]] content <- None) -> Result[HttpxRequest, RequestException];
    $mtd:"read"() -> $buf[u8];
    $async $mtd:"aread"() -> $buf[u8];
}

$cls: "HttpxResponse" {
    $field: u16 status_code;
    $field: str reason_phrase;
    $field: str http_version;
    $field: HttpxURL url;
    $field: HttpxHeaders headers;
    $field: HttpxCookies cookies;
    $field: bool is_success;
    $field: bool is_error;
    $field: bool is_redirect;
    $field: f64 elapsed_secs;
    $field: $list[HttpxResponse] history;

    $mtd:"read"() -> Result[$buf[u8], RequestException];
    $async $mtd:"aread"() -> Result[$buf[u8], RequestException];
    $mtd:"text"() -> str;
    $mtd:"json"() -> Result[Any, RequestException];
    $mtd:"raise_for_status"() -> Result[void, HttpStatusError];
    $mtd:"iter_bytes"(Option[usize] chunk_size <- None) -> $list[$buf[u8]];
    $mtd:"iter_text"(Option[usize] chunk_size <- None) -> $list[str];
    $mtd:"iter_lines"() -> $list[str];
    $async $mtd:"aiter_bytes"(Option[usize] chunk_size <- None) -> $list[$buf[u8]];
    $async $mtd:"aiter_lines"() -> $list[str];
    $mtd:"close"() -> void;
    $async $mtd:"aclose"() -> void;
}

$cls: "HttpxClient" {
    $static $method: "new"(Option[str] base_url <- None, bool http2 <- false, Option[HttpxTimeout] timeout <- None, Option[HttpxLimits] limits <- None, Option[Box[dyn BaseTransport]] transport <- None, bool follow_redirects <- false) -> HttpxClient;
    $mtd:"build_request"(str method, str url, Option[Any] json <- None, Option[QueryParams] params <- None) -> Result[HttpxRequest, RequestException];
    $mtd:"send"(&HttpxRequest request, bool stream <- false) -> Result[HttpxResponse, RequestException];
    $mtd:"request"(str method, str url, Option[Any] json <- None, Option[QueryParams] params <- None, bool stream <- false) -> Result[HttpxResponse, RequestException];
    $mtd:"get"(str url, Option[QueryParams] params <- None) -> Result[HttpxResponse, RequestException];
    $mtd:"post"(str url, Option[Any] json <- None, Option[$buf[u8]] content <- None) -> Result[HttpxResponse, RequestException];
    $mtd:"stream"(str method, str url) -> Result[HttpxResponse, RequestException];
    $mtd:"close"() -> void;
}

$cls: "AsyncClient" {
    $static $method: "new"(Option[str] base_url <- None, bool http2 <- true, Option[HttpxTimeout] timeout <- None, Option[HttpxLimits] limits <- None, Option[Box[dyn AsyncBaseTransport]] transport <- None, bool follow_redirects <- false) -> AsyncClient;
    $async $mtd:"send"(&HttpxRequest request, bool stream <- false) -> Result[HttpxResponse, RequestException];
    $async $mtd:"request"(str method, str url, Option[Any] json <- None, Option[QueryParams] params <- None, bool stream <- false) -> Result[HttpxResponse, RequestException];
    $async $mtd:"get"(str url, Option[QueryParams] params <- None) -> Result[HttpxResponse, RequestException];
    $async $mtd:"post"(str url, Option[Any] json <- None, Option[$buf[u8]] content <- None) -> Result[HttpxResponse, RequestException];
    $async $mtd:"put"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
    $async $mtd:"patch"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
    $async $mtd:"delete"(str url) -> Result[HttpxResponse, RequestException];
    $async $mtd:"stream"(str method, str url) -> Result[HttpxResponse, RequestException];
    $async $mtd:"aclose"() -> void;
}

$fn:"httpx_request"(str method, str url, Option[HttpxTimeout] timeout <- None, Option[bool] follow_redirects <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_get"(str url, Option[QueryParams] params <- None, Option[$dict[str, str]] headers <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_post"(str url, Option[Any] json <- None, Option[$buf[u8]] content <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_put"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_patch"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
$fn:"httpx_delete"(str url) -> Result[HttpxResponse, RequestException];
```

Additions:

```vetra
$struct: HttpxEventHooks { $field: $list[fn(&mut HttpxRequest) -> void] request; $field: $list[fn(&mut HttpxResponse) -> void] response; }
$struct: HttpxMultipartField { $field: str name; $field: Option[str] filename; $field: Option[str] content_type; $field: $buf[u8] data; }

$cls: "HttpxResponseExt" {
    $static $method: "json"(u16 status_code, Any value) -> HttpxResponse;                       # test/mocking constructors
    $static $method: "bytes"(u16 status_code, $buf[u8] body) -> HttpxResponse;
    $static $method: "text"(u16 status_code, str body) -> HttpxResponse;
    $mtd:"num_bytes_downloaded"() -> u64;
    $mtd:"next_request"() -> Option[HttpxRequest];
    $mtd:"has_redirect_location"() -> bool;
    $mtd:"links"() -> $dict[str, $dict[str, str]];
    $mtd:"charset_encoding"() -> Option[str];
    $mtd:"iter_raw"(Option[usize] chunk_size <- None) -> $list[$buf[u8]];             # without Content-Encoding decoding
    $async $mtd:"aiter_raw"(Option[usize] chunk_size <- None) -> $list[$buf[u8]];
}
$cls: "HttpxClientExt" {
    $static $method: "with_transport"(Box[dyn BaseTransport] t) -> HttpxClient;
    $static $method: "with_event_hooks"(HttpxEventHooks hooks) -> HttpxClient;
    $mtd:"put"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
    $mtd:"patch"(str url, Option[Any] json <- None) -> Result[HttpxResponse, RequestException];
    $mtd:"delete"(str url) -> Result[HttpxResponse, RequestException];
    $mtd:"head"(str url) -> Result[HttpxResponse, RequestException];
    $mtd:"options"(str url) -> Result[HttpxResponse, RequestException];
    $mtd:"mounts"() -> $list[(str, str)];                                                   # URL-pattern -> transport routing ("all://*.example.com", "https://")
    $mtd:"mount"(str pattern, Box[dyn BaseTransport] t) -> void;
}
$cls: "HttpxURLExt" {
    $mtd:"raw_path"() -> str;
    $mtd:"netloc"() -> str;
    $mtd:"userinfo"() -> Option[(str, str)];
    $mtd:"is_absolute_url"() -> bool;
    $mtd:"is_relative_url"() -> bool;
    $mtd:"copy_add_param"(str key, str value) -> HttpxURL;
    $mtd:"copy_merge_params"(&QueryParams p) -> HttpxURL;
    $mtd:"copy_remove_param"(str key) -> HttpxURL;
    $mtd:"host_idna"() -> str;                                                         # punycode form
}
```

`HttpxTimeout` semantics: `connect` covers TCP + TLS, `read` is the max wait for a chunk, `write` the max wait to send a chunk, `pool` the wait for a free connection; `None` disables that phase. The `HttpxProxy` fields map to `ProxyConfig`; `HttpxTransport` mounts use the `all://`, `http://`, `https://` and `scheme://host:port` patterns with `*.example.com` (subdomain only) and `*example.com` (domain and subdomains) wildcards, most specific pattern first.

---

# 6. `$std::urllib3` & `$std::curl_cffi` PARITY

`urllib3` 2.x semantics preserved by this facade: `Retry` defaults `total = 10`, `connect = None`, `read = None`, `redirect = None`, `other = None`, `status = None`; `allowed_methods = {HEAD, GET, PUT, DELETE, OPTIONS, TRACE}` (so `POST` and `PATCH` are *not* retried); `RETRY_AFTER_STATUS_CODES = {413, 429, 503}`; `DEFAULT_BACKOFF_MAX = 120`; `REMOVE_HEADERS_ON_REDIRECT = {Cookie, Authorization, Proxy-Authorization}`; backoff sleeps `backoff_factor * 2^(n-1)` for the n-th consecutive error, with **no sleep before the first retry** (`n <= 1 -> 0`) so a factor of 0.1 sleeps `[0.0, 0.2, 0.4, 0.8, ...]`, capped by `backoff_max`; `respect_retry_after_header = true`; `raise_on_status = true` raises `MaxRetryError` (`ERR_HTTP_RETRY_EXHAUSTED`) when the status is exhausted, `false` returns the last response. `PoolManager(num_pools = 10)` keeps an LRU of pools keyed by (scheme, host, port, TLS settings); each pool defaults to `maxsize = 1`, `block = false` (excess connections opened and discarded). The Vetra facade keeps those *defaults for source compatibility* but raises the pool default to the native `PoolConfig` only through the explicit `PoolManager::with_pool_config`.

```vetra
# ==========================================
# A. urllib3 Thread-Safe Connection Pooling & Retries
# ==========================================
$struct: Urllib3Timeout {
    Option[f64] connect;
    Option[f64] read;
    Option[f64] total;
}

$cls: "Retry" {
    $field: u32 total;
    $field: u32 connect;
    $field: u32 read;
    $field: u32 redirect;
    $field: u32 status;
    $field: f64 backoff_factor;
    $field: f64 backoff_max;
    $field: $list[str] allowed_methods;
    $field: $list[u16] status_forcelist;
    $field: bool respect_retry_after_header;
    $field: bool raise_on_status;

    $static $method: "new"(u32 total <- 10u32, u32 connect <- 3u32, u32 read <- 3u32, f64 backoff_factor <- 0.5, Option[$list[u16]] status_forcelist <- None) -> Retry;
    $mtd:"get_backoff_time"() -> f64;
    $mtd:"is_retry"(str method, u16 status_code, bool has_retry_after <- false) -> bool;
    $mtd:"increment"(Option[str] method <- None, Option[str] url <- None) -> Result[Retry, RequestException];
}

$cls: "BaseHTTPResponse" {
    $field: u16 status;
    $field: str reason;
    $field: $dict[str, str] headers;
    $mtd:"data"() -> $buf[u8];
    $mtd:"json"() -> Result[Any, RequestException];
}

$cls: "Urllib3HTTPResponse" {
    $field: u16 status;
    $field: str reason;
    $field: $dict[str, str] headers;
    $mtd:"read"(Option[usize] amt <- None, bool decode_content <- true) -> $buf[u8];
    $mtd:"stream"(usize amt <- 65536usize, bool decode_content <- true) -> $list[$buf[u8]];
    $mtd:"release_conn"() -> void;
    $mtd:"drain_conn"() -> void;
}

$cls: "RequestField" {
    $static $method: "from_tuples"(str fieldname, str value) -> RequestField;
    $mtd:"make_multipart"(Option[str] content_disposition <- None, Option[str] content_type <- None) -> void;
}

$cls: "HTTPConnectionPool" {
    $static $method: "new"(str host, u16 port <- 80u16, u32 maxsize <- 10u32, bool block <- false, Option[Urllib3Timeout] timeout <- None) -> HTTPConnectionPool;
    $mtd:"request"(str method, str url, Option[$dict[str, str]] fields <- None, Option[$dict[str, str]] headers <- None, Option[Retry] retries <- None) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"close"() -> void;
}

$cls: "HTTPSConnectionPool" {
    $static $method: "new"(str host, u16 port <- 443u16, u32 maxsize <- 10u32, Option[SSLContext] ssl_context <- None, Option[str] assert_hostname <- None) -> HTTPSConnectionPool;
    $mtd:"request"(str method, str url, Option[$dict[str, str]] fields <- None, Option[$dict[str, str]] headers <- None, Option[Retry] retries <- None) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"close"() -> void;
}

$cls: "PoolManager" {
    $static $method: "new"(u32 num_pools <- 10u32, Option[SSLContext] ssl_context <- None, Option[Retry] retries <- None) -> PoolManager;
    $mtd:"connection_from_url"(str url) -> Result[HTTPSConnectionPool, RequestException];
    $mtd:"request"(str method, str url, Option[$dict[str, str]] fields <- None, Option[$buf[u8]] body <- None, Option[$dict[str, str]] headers <- None, bool preload_content <- true) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"clear"() -> void;
}

$cls: "ProxyManager" {
    $static $method: "new"(str proxy_url, u32 num_pools <- 10u32, Option[$dict[str, str]] proxy_headers <- None, Option[SSLContext] proxy_ssl_context <- None) -> Result[ProxyManager, RequestException];
    $mtd:"request"(str method, str url, Option[$dict[str, str]] headers <- None) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"clear"() -> void;
}

$fn:"encode_multipart_formdata"(&$dict[str, str] fields, Option[str] boundary <- None) -> ($buf[u8], str);
$fn:"make_headers"(bool keep_alive <- false, bool accept_encoding <- false, Option[str] user_agent <- None, Option[str] basic_auth <- None, Option[str] proxy_basic_auth <- None, bool disable_cache <- false) -> $dict[str, str];

# ==========================================
# B. curl_cffi Browser TLS/JA3/HTTP2 Fingerprint Impersonation & WebSockets
# ==========================================
$enum: BrowserType {
    chrome99, chrome100, chrome101, chrome104, chrome107, chrome110, chrome116, chrome119, chrome120, chrome124, chrome131,
    edge99, edge101,
    safari15_3, safari15_5, safari17_0, safari17_2_ios, safari18_0,
    firefox120, firefox133, firefox135
}

$enum: CurlOpt  { TIMEOUT, FOLLOWLOCATION, MAXREDIRS, PROXY, SSLVERSION, HTTPHEADER, JA3, AKAMAI, HTTP2_PSEUDO_HEADER_ORDER }
$enum: CurlInfo { EFFECTIVE_URL, RESPONSE_CODE, TOTAL_TIME, SPEED_DOWNLOAD, PRIMARY_IP, HTTP_VERSION }

$struct: Ja3Fingerprint {
    u16 tls_version;
    $list[u16] ciphers;
    $list[u16] extensions;
    $list[u16] elliptic_curves;
    $list[u8] ec_point_formats;
}

$struct: Http2Settings {
    u32 header_table_size;
    bool enable_push;
    u32 max_concurrent_streams;
    u32 initial_window_size;
    u32 max_frame_size;
    u32 max_header_list_size;
    $list[str] pseudo_header_order;
}

$struct: ExtraFp {
    bool tls_grease;
    bool tls_alps_new;
    bool tls_permute_extensions;
    str cert_compression;              # "brotli" | "zlib" | "zstd" | "none"
    $list[str] sig_algs;
    bool http2_stream_weight_exclusive;
}

$cls: "CurlMime" {
    $static $method: "new"() -> CurlMime;
    $mtd:"addpart"(str name, Option[str] content_type <- None, Option[str] filename <- None, Option[$buf[u8]] data <- None) -> void;
}

$cls: "CurlWebsocket" {
    $mtd:"recv"() -> Result[($buf[u8], u8), CurlFingerprintError];
    $async $mtd:"arecv"() -> Result[($buf[u8], u8), CurlFingerprintError];
    $mtd:"send"(&$buf[u8] payload, u8 flags <- 1u8) -> Result[void, CurlFingerprintError];
    $async $mtd:"asend"(&$buf[u8] payload, u8 flags <- 1u8) -> Result[void, CurlFingerprintError];
    $mtd:"close"(u16 code <- 1000u16, str reason <- "") -> void;
}

$cls: "CurlCffiResponse" {
    $field: u16 status_code;
    $field: str url;
    $field: $dict[str, str] headers;
    $field: $buf[u8] content;
    $field: str text;
    $field: RequestsCookieJar cookies;
    $field: f64 elapsed;
    $mtd:"json"() -> Result[Any, RequestException];
    $mtd:"raise_for_status"() -> Result[void, HttpStatusError];
}

$cls: "CurlCffiSession" {
    $static $method: "new"(Option[BrowserType] impersonate <- None, Option[Ja3Fingerprint] ja3 <- None, Option[str] akamai <- None, Option[ExtraFp] extra_fp <- None, bool verify <- true) -> CurlCffiSession;
    $mtd:"request"(str method, str url, Option[$dict[str, str]] params <- None, Option[$buf[u8]] data <- None, Option[Any] json <- None, Option[$dict[str, str]] headers <- None, Option[CurlMime] multipart <- None, Option[BrowserType] impersonate <- None, Option[f64] timeout <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"get"(str url) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"post"(str url, Option[Any] json <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"ws_connect"(str url) -> Result[CurlWebsocket, CurlFingerprintError];
    $mtd:"close"() -> void;
}

$cls: "CurlCffiAsyncSession" {
    $static $method: "new"(Option[BrowserType] impersonate <- None, Option[ExtraFp] extra_fp <- None, u32 max_clients <- 16u32) -> CurlCffiAsyncSession;
    $async $mtd:"request"(str method, str url, Option[$dict[str, str]] headers <- None, Option[Any] json <- None, Option[BrowserType] impersonate <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $async $mtd:"get"(str url) -> Result[CurlCffiResponse, CurlFingerprintError];
    $async $mtd:"post"(str url, Option[Any] json <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $async $mtd:"ws_connect"(str url) -> Result[CurlWebsocket, CurlFingerprintError];
    $async $mtd:"aclose"() -> void;
}

$fn:"curl_requests_request"(str method, str url, Option[BrowserType] impersonate <- None, Option[$dict[str, str]] headers <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
$fn:"curl_requests_get"(str url, Option[BrowserType] impersonate <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
$fn:"curl_requests_post"(str url, Option[Any] json <- None, Option[BrowserType] impersonate <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
```

Additions:

```vetra
$cls: "RetryExt" {
    $static $method: "default_retry"() -> Retry;                                                  # Retry.DEFAULT: total 3
    $mtd:"new_with"(Option[u32] total, Option[u32] connect, Option[u32] read, Option[u32] redirect, Option[u32] status, Option[u32] other) -> Retry;
    $mtd:"sleep_for_retry"(Option[&BaseHTTPResponse] response) -> $handle[bool];       # ASYNC; honours Retry-After; true if it slept
    $mtd:"parse_retry_after"(str value) -> Result[f64, RequestException];                # delta-seconds or HTTP-date; negative -> 0
    $mtd:"is_exhausted"() -> bool;
    $mtd:"remove_headers_on_redirect"() -> $list[str];
}
$cls: "PoolManagerExt" {
    $static $method: "with_pool_config"(PoolConfig cfg, Option[SSLContext] ssl_context <- None, Option[Retry] retries <- None) -> PoolManager;
    $mtd:"urlopen"(str method, str url, bool redirect <- true, Option[Retry] retries <- None, Option[Urllib3Timeout] timeout <- None, bool preload_content <- true) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"request_encode_url"(str method, str url, Option[&$dict[str, str]] fields <- None) -> Result[Urllib3HTTPResponse, RequestException];
    $mtd:"request_encode_body"(str method, str url, Option[&$dict[str, str]] fields <- None, bool encode_multipart <- true) -> Result[Urllib3HTTPResponse, RequestException];
}
$cls: "Urllib3HTTPResponseExt" {
    $mtd:"geturl"() -> Option[str];
    $mtd:"retries"() -> Option[Retry];
    $mtd:"get_redirect_location"() -> Option[str];                                       # None when status is not 301/302/303/307/308
    $mtd:"read_chunked"(Option[usize] amt <- None) -> $list[$buf[u8]];
    $mtd:"length_remaining"() -> Option[u64];
    $mtd:"version_string"() -> str;                                                       # "HTTP/1.1"
}
$cls: "Urllib3Url" {
    $static $method: "parse"(str url) -> Result[Urllib3Url, RequestException];                    # parse_url: scheme, auth, host, port, path, query, fragment (RFC 3986)
    $mtd:"url"() -> str;
    $mtd:"netloc"() -> str;
    $mtd:"request_uri"() -> str;                                                          # path?query for the request line
}
$fn:"urllib3_disable_warnings"() -> void;                                                            # N-A (no warnings subsystem); retained as a no-op that returns an `InsecureRequestWarning` count in debug builds
$fn:"urllib3_proxy_from_url"(str url, Option[$dict[str, str]] proxy_headers) -> Result[ProxyManager, RequestException];
$fn:"urllib3_make_headers_basic"(str user, str password) -> str;                                      # Basic base64(user:pass)
```

`curl_cffi` semantics preserved: `impersonate` selects a built-in profile (TLS ClientHello with the browser's cipher order, extension order or permutation, GREASE values, ALPS, certificate-compression list, supported groups incl. the X25519MLKEM768 hybrid for current Chrome profiles, ALPN, HTTP/2 SETTINGS, window update, pseudo-header order, header order/default headers), `ja3` and `akamai` accept explicit fingerprint strings (JA3 = `TLSVersion,Ciphers,Extensions,EllipticCurves,EllipticCurvePointFormats` hashed with MD5; Akamai HTTP/2 fingerprint = `SETTINGS|WINDOW_UPDATE|PRIORITY|pseudo-header order`), `extra_fp` tunes GREASE/ALPS/permutation/signature algorithms. Fingerprint impersonation exists to keep **interoperability** with servers that reject unknown TLS stacks; it is subject to the usage constraints of section 13 (no use to evade abuse or rate-limit controls; recorded in `$audit` when enabled).

```vetra
$cls: "CurlCffiSessionExt" {
    $mtd:"put"(str url, Option[Any] json <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"patch"(str url, Option[Any] json <- None) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"delete"(str url) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"head"(str url) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"options"(str url) -> Result[CurlCffiResponse, CurlFingerprintError];
    $mtd:"set_curl_option"(CurlOpt opt, Any value) -> Result[$void, CurlFingerprintError];   # restricted to the CurlOpt enum; an option the active TLS backend cannot honour -> ERR_HTTP_FINGERPRINT_MISMATCH
    $mtd:"get_info"(CurlInfo info) -> Option[Any];
    $mtd:"ja3_string"() -> Option[str];                                                          # the effective JA3 of the last handshake
    $mtd:"ja3_hash"() -> Option[str];                                                            # lowercase hex MD5 of the JA3 string
    $mtd:"akamai_string"() -> Option[str];
    $mtd:"ja4_string"() -> Option[str];                                                          # JA4 (sorted, hashed form; stable under extension permutation)
    $mtd:"stream"(str method, str url) -> Result[CurlCffiResponse, CurlFingerprintError];
}
$fn:"curl_ja3_from_client_hello"(&$buf[u8] client_hello_record) -> Result[(str, str), CurlFingerprintError];   # (ja3 string, ja3 md5 hex); GREASE values removed per the JA3 definition
```

JA3 rule: GREASE values (`0x0a0a`, `0x1a1a`, ..., `0xfafa`, i.e. both bytes equal with low nibble `a`) are dropped from each of the five lists; fields are decimal values joined by `-`, the five fields joined by `,`, then MD5 hex. JA3 is not stable for browsers that permute extensions (Chrome 110+): `ExtraFp::tls_permute_extensions` reproduces that, and the newer JA4 form (sorted, hashed) is exposed by `ja4_string`.

---

# 7. SHARED SERVICES

## 7.1 Redirects

Decision order for a response with status `301 302 303 307 308` and a `Location`: (1) resolve `Location` against the request URL (RFC 3986 section 5, fragment inherited if absent); (2) enforce `max_redirects`, `allowed_schemes`, HTTPS-downgrade and SSRF checks (`ERR_HTTP_TOO_MANY_REDIRECTS` / `ERR_HTTP_REDIRECT_BLOCKED` / `ERR_HTTP_SSRF_BLOCKED`); (3) pick the method per section 2.2 (`303` -> `GET`, `301`/`302` `POST` -> `GET` when `rewrite_post_to_get`, `307`/`308` keep); (4) a method change to `GET` drops the body and `Content-Length`/`Content-Type`/`Transfer-Encoding`; keeping the method requires a replayable body (`ERR_HTTP_BODY_REPLAY` otherwise); (5) when the origin (scheme, host, effective port) differs, strip `Authorization`, `Proxy-Authorization`, `Cookie` (and any header in `sensitive_headers`) unless `keep_auth_cross_origin`; the `Cookie` header is rebuilt from the cookie store for the new origin; (6) loop detection: the same (method, URL) pair visited three times is `ERR_HTTP_TOO_MANY_REDIRECTS`; (7) `Referer` per policy; (8) the response chain is recorded in `history`.

## 7.2 Retries

A failed attempt is retried iff the `RetryPolicy` allows it *and* it is safe: the error happened before any request byte reached the wire (connect failure, DNS failure, TLS handshake failure, pool reset of a reused connection, HTTP/2 `REFUSED_STREAM` or a `GOAWAY` with `last_stream_id` below the stream id, HTTP/3 `H3_REQUEST_REJECTED`), **or** the method is idempotent (or `retry_non_idempotent`) **and** the failure is a retryable status/timeout per policy. Delays: `Jitter::None` `min(max, base * factor^(n-1))`; `Full` uniform in `[0, that]`; `Equal` `that/2 + uniform[0, that/2]`; `Decorrelated` `min(max, uniform[base, previous_delay * 3])`; a `Retry-After` header takes precedence when larger than the computed delay (up to `retry_after_max_secs`). The `budget_ratio` token bucket (refill 1 token per request, each retry costs 1/ratio) prevents retry storms. Each attempt emits `HttpEvent::Retry`; exhaustion returns `ERR_HTTP_RETRY_EXHAUSTED` carrying the last error/response.

## 7.3 Proxies

Environment: `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY`, `NO_PROXY` and lowercase forms (lowercase wins, as in curl; `HTTP_PROXY` uppercase is ignored when `REQUEST_METHOD` is set, the CGI "httpoxy" mitigation). `NO_PROXY` entries: `*` (everything), exact host, `.suffix` / `suffix` (domain and subdomains), IP literal, CIDR (`10.0.0.0/8`), optional `:port`; matching is case-insensitive on hosts. Proxy kinds: **HTTP** forward proxy for `http://` URLs (absolute-form request target, `Proxy-Authorization`); **HTTP CONNECT** tunnel for `https://` (`CONNECT host:443 HTTP/1.1`, `Host`, optional `Proxy-Authorization`, success is any `2xx`, body ignored, then TLS inside the tunnel; a proxy that responds `407` is answered once with credentials); **SOCKS4/4a**; **SOCKS5** (RFC 1928; methods `0x00` none, `0x02` username/password RFC 1929; `CONNECT` command; address types IPv4 `0x01`, domain `0x03`, IPv6 `0x04`) with `Socks5h` meaning the proxy resolves names. HTTPS proxies (TLS to the proxy) are supported for `ProxyKind::Https` with separate `TlsClientConfig`. Pool keys include the proxy, so a request never reuses a direct connection through a proxy.

## 7.4 Cookies (RFC 6265 / 6265bis)

```vetra
$enum: SameSite { Strict, Lax, None, Unspecified }
$struct: Cookie { $field: str name; $field: str value; $field: str domain; $field: bool host_only; $field: str path; $field: Option[i64] expires_unix; $field: bool secure; $field: bool http_only; $field: SameSite same_site; $field: i64 created_unix; $field: i64 last_access_unix; }
$struct: CookiePolicy { $field: bool use_public_suffix_list; $field: bool enforce_prefixes; $field: usize max_per_domain; $field: usize max_total; $field: usize max_cookie_bytes; $field: bool block_third_party; }   # defaults: true, true, 50, 3000, 4096, false

$cls: "CookieStore" {
    $static $method: "new"(CookiePolicy policy) -> CookieStore;
    $mtd:"store_response_cookies"(&str request_url, &$list[str] set_cookie_headers, i64 now_unix) -> $list[Result[$void, HttpClientError]];   # per header; ERR_HTTP_COOKIE_REJECTED with reason
    $mtd:"cookie_header"(&str request_url, bool is_top_level_navigation, i64 now_unix) -> Option[str];     # "a=1; b=2"
    $mtd:"remove_expired"(i64 now_unix) -> usize;
    $mtd:"clear"(Option[str] domain) -> void;
    $mtd:"to_netscape_file"() -> str;                                                                         # curl cookies.txt (tab-separated, #HttpOnly_ prefix)
    $static $method: "from_netscape_file"(str text, CookiePolicy policy) -> Result[CookieStore, HttpClientError];
    $mtd:"persistent"() -> $list[Cookie];                                                                     # session cookies (no Expires/Max-Age) excluded
}
```

Rules: `Max-Age` wins over `Expires`; `Max-Age <= 0` deletes; a `Domain` attribute must domain-match the request host and must not be a public suffix (unless it equals the host); no `Domain` = host-only; default `Path` is the request path up to (excluding) the last `/` (`/` if only one); path-match: cookie path equals request path, or is a prefix ending in `/`, or the next request-path char is `/`; `Secure` cookies are only sent/stored over secure schemes (a `Secure` cookie from an insecure origin is rejected, 6265bis); `__Secure-` prefix requires `Secure`, `__Host-` requires `Secure`, no `Domain`, `Path=/`; `SameSite` is enforced only when `is_top_level_navigation` info is supplied (libraries are not browsers: default is send); ordering in the `Cookie` header: longer paths first, then earlier creation time; a cookie larger than `max_cookie_bytes`, or when the per-domain/total cap is hit (oldest-by-last-access evicted), follows the RFC 6265 section 6.1 minimum capacities (4096 bytes, 50 per domain, 3000 total).

## 7.5 HSTS (RFC 6797)

`Strict-Transport-Security: max-age=<seconds>[; includeSubDomains][; preload]` is honoured **only on responses received over validated TLS**; `max-age=0` removes the entry; the host is stored normalized (lowercase, IDNA); lookups match the host and, for `includeSubDomains`, any parent; an `http://` URL (or `ws://`) for a known host is rewritten to `https://` (default port 443) before connecting, with no port translation for explicit non-default ports beyond the scheme change per RFC 6797 section 8.3; a certificate error on an HSTS host is never overridable (`VerifyMode::None` is ignored for HSTS hosts); IP-literal hosts are never stored; an optional bundled preload list seeds the store.

```vetra
$struct: HstsEntry { $field: str host; $field: i64 expires_unix; $field: bool include_subdomains; }
$cls: "HstsStore" {
    $static $method: "new"(bool use_preload_list) -> HstsStore;
    $mtd:"observe"(&str host, &str header_value, bool over_secure_transport, i64 now_unix) -> Result[$void, HttpClientError];
    $mtd:"must_upgrade"(&str host, i64 now_unix) -> bool;
    $mtd:"entries"() -> $list[HstsEntry];
    $mtd:"to_file"() -> str;
    $static $method: "from_file"(str text) -> Result[HstsStore, HttpClientError];
}
```

## 7.6 HTTP Caching (RFC 9111)

```vetra
$struct: HttpCacheConfig { $field: bool shared; $field: usize max_memory_bytes; $field: Option[str] disk_path; $field: usize max_disk_bytes; $field: usize max_entry_bytes; $field: bool heuristic_freshness; $field: f64 heuristic_fraction; $field: bool serve_stale_on_error; }   # shared=false (private cache), 64 MiB mem, heuristic 0.1
$cls: "HttpCache" {
    $static $method: "new"(HttpCacheConfig cfg) -> HttpCache;
    $mtd:"lookup"(&HttpRequest req, i64 now_unix) -> CacheLookup;                          # COMPUTE
    $mtd:"store"(&HttpRequest req, &HttpResponse resp, &$buf[u8] body, i64 request_time, i64 response_time) -> bool;
    $mtd:"invalidate_for_unsafe_method"(&HttpRequest req, &HttpResponse resp) -> u32;
    $mtd:"freshness_lifetime"(&HttpResponse resp) -> Option[i64];
    $mtd:"current_age"(&HttpResponse resp, i64 request_time, i64 response_time, i64 now_unix) -> i64;
}
$enum: CacheLookup { Miss, Fresh(HttpResponse, $buf[u8]), Stale(HttpResponse, $buf[u8], Option[str] etag, Option[str] last_modified), MustRevalidate(Option[str] etag, Option[str] last_modified) }
```

Algorithms: *storing* requires a cacheable method (`GET`/`HEAD`; `POST` only with explicit freshness and `Content-Location`), a final status that is understood and (heuristically) cacheable or has explicit freshness, no `no-store`, and (shared cache) no `private` / `Authorization` unless `public`/`s-maxage`/`must-revalidate`; `Vary` selects the stored variant (`Vary: *` never matches); *freshness lifetime* = `s-maxage` (shared only) else `max-age` else `Expires - Date` else heuristic `heuristic_fraction * (Date - Last-Modified)` (cap 24 h unless the response is `immutable`); *current age*: `apparent_age = max(0, response_time - Date)`, `corrected_age = Age + (response_time - request_time)`, `corrected_initial_age = max(apparent_age, corrected_age)`, `current_age = corrected_initial_age + (now - response_time)`; a response is fresh when `current_age < freshness_lifetime`; `no-cache` requires revalidation on every use; `must-revalidate` forbids serving stale; `stale-while-revalidate=N` serves stale for N seconds while an async revalidation runs; `stale-if-error=N` serves stale on 5xx/network errors (RFC 5861); revalidation sends `If-None-Match` (strong ETag preferred; weak comparison for `GET`) and/or `If-Modified-Since`, a `304` refreshes stored headers (merged per RFC 9111 section 4.3.4), `Range` requests bypass the cache (partial storage is not provided); a non-error response to `POST/PUT/DELETE/PATCH` invalidates the target URI and `Location`/`Content-Location` URIs of the same origin.

## 7.7 Authentication

| Scheme | Spec | Behaviour |
| :--- | :--- | :--- |
| Basic | RFC 7617 | `Authorization: Basic base64(userid ":" password)` with UTF-8 (`charset="UTF-8"` challenge parameter honoured); `Aladdin:open sesame` encodes to `QWxhZGRpbjpvcGVuIHNlc2FtZQ==`; sent preemptively only when `preemptive_basic` is set (default: only after a `401` challenge, except when credentials come from the URL userinfo or `HTTPBasicAuth` explicitly) |
| Digest | RFC 7616 | algorithms `MD5`, `MD5-sess`, `SHA-256`, `SHA-256-sess`, `SHA-512-256`; `qop` `auth` (and `auth-int` when the body is replayable); `HA1 = H(user:realm:password)`, `HA2 = H(method:digest-uri)`, `response = H(HA1:nonce:nc:cnonce:qop:HA2)` (no-qop form `H(HA1:nonce:HA2)`); `nc` is 8 lowercase hex digits incremented per nonce reuse; `cnonce` random 16 hex; `stale=true` retries with the new nonce silently; `userhash` supported; `MD5` offered only when `allow_md5_digest` (default true for compatibility, warned) |
| Bearer | RFC 6750 | `Authorization: Bearer <token>`; token never logged (`$secret`); `TokenProvider` trait refreshes on `401` with `WWW-Authenticate: Bearer error="invalid_token"` once |
| Negotiate / NTLM | RFC 4559 | pluggable `AuthScheme` provider (SSPI/GSSAPI) outside the core; the core defines the multi-round-trip state (`WWW-Authenticate: Negotiate <b64>`) only |
| Proxy auth | RFC 9110 11.7 | same schemes with `Proxy-Authorization` / `Proxy-Authenticate`, answered once per proxy challenge |
| `.netrc` | curl/ftp format | `machine`, `login`, `password`, `default`; only with `trust_env`; file mode must be `0600` or credentials are ignored with a warning |

```vetra
$trait: TokenProvider { $async $fn:"token"(bool force_refresh) -> Result[$secret str, HttpClientError]; }
$struct: DigestChallenge { $field: str realm; $field: str nonce; $field: Option[str] opaque; $field: Option[str] algorithm; $field: $list[str] qop; $field: bool stale; $field: Option[str] charset; $field: bool userhash; }
$cls: "DigestComputer" {
    $static $method: "parse_challenge"(str www_authenticate) -> Result[DigestChallenge, HttpClientError];                          # COMPUTE
    $static $method: "authorization"(&DigestChallenge c, str user, &$secret str pass, str method, str uri, Option[&$buf[u8]] body, u32 nc, str cnonce) -> Result[str, HttpClientError];   # COMPUTE
}
```

## 7.8 Compression, Charset, Multipart, URLs

*Content-Encoding*: `gzip` (RFC 1952), `deflate` (RFC 1950 zlib-wrapped; raw RFC 1951 tolerated as many servers send it), `br` (RFC 7932), `zstd` (RFC 8878); `identity` pass-through; stacked encodings applied in reverse order; unknown encoding on a response the caller requested raw is passed through, otherwise `ERR_HTTP_UNSUPPORTED_ENCODING`; **bomb guard**: decoded size is bounded by `max_response_bytes` and by `max_decompressed_ratio` x compressed bytes consumed (default 100x) -> `ERR_HTTP_BODY_TOO_LARGE`; `Content-Length` and `Content-Encoding` of a decoded response are removed from the user-visible headers (`raw_headers` keeps them). `Accept-Encoding` default: `gzip, deflate, br, zstd` (as supported at build time), omitted when a `Range` request is made (to keep byte offsets meaningful).

*Charset for `text()`*: `Content-Type` `charset` parameter, else BOM, else UTF-8 (with invalid sequences replaced and flagged `text_lossy = true`), `legacy_latin1_text` restores the RFC 2616 `text/*` => ISO-8859-1 default for Python-compat.

*Multipart (RFC 7578)*: boundary 1-70 chars of `[0-9A-Za-z'()+_,-./:=?]` (not ending in space); each part `Content-Disposition: form-data; name="x"[; filename="y"]` plus optional `Content-Type` (default `application/octet-stream` for files, none for plain fields); name/filename escaping per the HTML living standard (`"` -> `%22`, CR -> `%0D`, LF -> `%0A`), non-ASCII sent as raw UTF-8; the boundary must not occur in any part body (random 24-hex boundary; collision check on in-memory parts); files streamed with known total length when all parts are sized, chunked otherwise.

```vetra
$struct: MultipartPart { $field: str name; $field: Option[str] filename; $field: Option[str] content_type; $field: MultipartSource source; $field: $list[(str, str)] extra_headers; }
$enum: MultipartSource { Bytes($buf[u8]), Text(str), File(str path) }
$struct: MultipartForm { $field: str boundary; $field: $list[MultipartPart] parts; }
$cls: "MultipartBuilder" {
    $static $method: "new"() -> MultipartForm;
    $static $method: "text"(&mut MultipartForm f, str name, str value) -> void;
    $static $method: "bytes"(&mut MultipartForm f, str name, str filename, str content_type, $buf[u8] data) -> void;
    $static $method: "file"(&mut MultipartForm f, str name, str path, Option[str] content_type) -> Result[$void, HttpClientError];    # content type guessed from extension when None
    $static $method: "content_length"(&MultipartForm f) -> Option[u64];                                                      # None when a part has unknown size
    $static $method: "encode_to_buffer"(&MultipartForm f) -> Result[($buf[u8], str), HttpClientError];                      # (body, content-type header value)
}
```

*URLs*: parsing follows RFC 3986 with WHATWG-compatible leniency where servers expect it (backslash in path normalized only in `lenient_url` mode); scheme and host lower-cased; host IDNA 2008 (UTS #46 processing, punycode `xn--`) with rejection of mixed-script confusables in `strict_idna`; default ports (80/443) elided; dot segments removed (RFC 3986 section 5.2.4); percent-encoding: normalizes hex case to uppercase, decodes unreserved characters, never decodes `%2F` in paths; query encoding of `QueryParams`: `application/x-www-form-urlencoded` (space -> `+`) by default, `%20` with `space_as_percent20`; list values repeat the key (`a=1&a=2`), `None` values omitted; fragments are never sent; userinfo in the URL is converted to a Basic `Authorization` and removed from the request target and logs. IPv6 literals in brackets; zone ids rejected.

## 7.9 HTTP/2 (RFC 9113)

Connection preface `PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n` followed by `SETTINGS`. Client defaults: `SETTINGS_ENABLE_PUSH = 0`, `SETTINGS_INITIAL_WINDOW_SIZE` 65535 (raised to 1 MiB-16 MiB per stream with adaptive windows) plus connection `WINDOW_UPDATE`, `SETTINGS_MAX_FRAME_SIZE` 16384 (valid range 16384..16777215), `SETTINGS_HEADER_TABLE_SIZE` 4096, `SETTINGS_MAX_HEADER_LIST_SIZE` 64 KiB advertised. Frame types: `DATA 0x0, HEADERS 0x1, PRIORITY 0x2, RST_STREAM 0x3, SETTINGS 0x4, PUSH_PROMISE 0x5, PING 0x6, GOAWAY 0x7, WINDOW_UPDATE 0x8, CONTINUATION 0x9`. Error codes: `NO_ERROR 0x0, PROTOCOL_ERROR 0x1, INTERNAL_ERROR 0x2, FLOW_CONTROL_ERROR 0x3, SETTINGS_TIMEOUT 0x4, STREAM_CLOSED 0x5, FRAME_SIZE_ERROR 0x6, REFUSED_STREAM 0x7, CANCEL 0x8, COMPRESSION_ERROR 0x9, CONNECT_ERROR 0xa, ENHANCE_YOUR_CALM 0xb, INADEQUATE_SECURITY 0xc, HTTP_1_1_REQUIRED 0xd`. Requests use pseudo-headers `:method :scheme :authority :path` first, lowercase header names, no connection-specific headers (`Connection`, `Keep-Alive`, `Proxy-Connection`, `Transfer-Encoding`, `Upgrade`), `TE: trailers` only; client stream ids are odd and increase monotonically (limit 2^31-1: open a new connection before exhausting). HPACK (RFC 7541) with dynamic-table size capped by the peer; sensitive headers (`Authorization`, `Cookie`, `Set-Cookie`) are encoded *never-indexed*. `GOAWAY(last_stream_id)`: streams above the id were not processed and are retried per section 7.2; the connection is drained then closed. `RST_STREAM(REFUSED_STREAM)` is safe to retry; `HTTP_1_1_REQUIRED` re-issues over HTTP/1.1 once. Connection coalescing: a connection may serve another origin when the DNS result intersects and the certificate covers the host (RFC 9110 section 4.3.3); a `421 Misdirected Request` un-coalesces. Abuse limits (rapid reset CVE-2023-44487, CONTINUATION flood CVE-2024-27316, PING/SETTINGS floods): at most 100 `RST_STREAM` per second per connection counted from the *peer*, header block continuation capped at `max_header_bytes`, empty-frame floods and unsolicited `PING` rate limited, violations close with `ENHANCE_YOUR_CALM` (`ERR_HTTP_H2_GOAWAY`).

## 7.10 HTTP/3 (RFC 9114) and Alternative Services

HTTP/3 runs on QUIC (RFC 9000/9001, [`std-net-library.md`](std-net-library.md)); frames `DATA 0x0, HEADERS 0x1, CANCEL_PUSH 0x3, SETTINGS 0x4, PUSH_PROMISE 0x5, GOAWAY 0x7, MAX_PUSH_ID 0xd`; header compression is QPACK (RFC 9204, encoder/decoder streams, `QPACK_MAX_TABLE_CAPACITY` default 0 for clients unless enabled, blocked-streams limit 16). Discovery: `Alt-Svc: h3=":443"; ma=86400` (RFC 7838) cached per origin, or the HTTPS DNS record (`alpn=h3`, RFC 9460); first contact uses TCP, later requests race HTTP/3 against TCP with a 250 ms head start for QUIC (Happy Eyeballs style) and a persisted "h3 broken" mark (5 minutes, doubling) on failure so firewalls dropping UDP do not slow every request. 0-RTT is used only when `early_data` is enabled and the method is safe; `425 Too Early` forces a retry outside early data. Error codes: `H3_NO_ERROR 0x0100`, `H3_GENERAL_PROTOCOL_ERROR 0x0101`, `H3_INTERNAL_ERROR 0x0102`, `H3_STREAM_CREATION_ERROR 0x0103`, `H3_CLOSED_CRITICAL_STREAM 0x0104`, `H3_FRAME_UNEXPECTED 0x0105`, `H3_FRAME_ERROR 0x0106`, `H3_EXCESSIVE_LOAD 0x0107`, `H3_ID_ERROR 0x0108`, `H3_SETTINGS_ERROR 0x0109`, `H3_MISSING_SETTINGS 0x010a`, `H3_REQUEST_REJECTED 0x010b`, `H3_REQUEST_CANCELLED 0x010c`, `H3_REQUEST_INCOMPLETE 0x010d`, `H3_MESSAGE_ERROR 0x010e`, `H3_CONNECT_ERROR 0x010f`, `H3_VERSION_FALLBACK 0x0110` (mapped to `ERR_HTTP_H3_ERROR`).

## 7.11 Happy Eyeballs (RFC 8305), DNS, Connection Establishment

Resolution queries `AAAA` and `A` (and `HTTPS`/`SVCB` for ALPN/ECH hints) in parallel; the client starts connecting as soon as the first answer arrives, preferring IPv6 but waiting up to the **resolution delay of 50 ms** for `AAAA` when `A` arrives first; address list interleaves families (first IPv6, then IPv4, ...); each next attempt starts after the **connection attempt delay of 250 ms** (clamped to 100 ms..2 s, adaptively) or immediately when the previous attempt fails; the first successful TCP+TLS handshake wins and the losers are cancelled; negative results are cached per `dns_negative_ttl` (default 30 s); resolved addresses honour DNS TTL clamped to `[5 s, 300 s]`; a custom `Resolver` can supply DoH/DoT/static maps; SSRF screening (`block_private_addresses`) applies to *every* resolved address and again after each redirect and before reusing a pooled connection to a different address (DNS rebinding defence: the connection is pinned to the screened IP).

## 7.12 WebSocket Upgrade

Handshake (RFC 6455): `GET` with `Upgrade: websocket`, `Connection: Upgrade`, `Sec-WebSocket-Key` (16 random bytes, base64), `Sec-WebSocket-Version: 13`, optional `Sec-WebSocket-Protocol`, `Sec-WebSocket-Extensions: permessage-deflate`; the server's `Sec-WebSocket-Accept` must equal `base64(SHA-1(key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"))` (key `dGhlIHNhbXBsZSBub25jZQ==` yields `s3pPLMBiTxaQ9kYGzzhZRbK+xOo=`); client frames are always masked with a fresh 4-byte key; control frames (`Close`, `Ping`, `Pong`) are at most 125 bytes and unfragmented; invalid UTF-8 in a text message closes with 1007; `Close` handshake codes 1000, 1001, 1002, 1003, 1007, 1008, 1009, 1011; over HTTP/2 the extended CONNECT of RFC 8441 (`:protocol = websocket`) is used when the server sent `SETTINGS_ENABLE_CONNECT_PROTOCOL = 1`. Message and fragment size limits default to 16 MiB.

---

# 8. CONNECTION POOL & FINGERPRINT STATE MACHINE (`$stmac`)

```vetra
$struct: $state_http_pool_idle      { $id: 0; u32 idle_conns; }
$struct: $state_http_tls_fp_shaped  { $id: 1; str ja3_hash; str akamai_h2_fp; }
$struct: $state_http_inflight       { $id: 2; u32 active_streams; }
$struct: $state_http_retry_backoff  { $id: 3; u32 attempt; f64 sleep_secs; }
$struct: $state_http_closed         { $id: 4; u64 total_requests; }

$stmac: ($name <- "http_client_pool_and_fingerprint_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_http_pool_idle;
    $transition: ($from <- &$state_http_pool_idle, $to <- &$state_http_tls_fp_shaped, $guard <- (impersonate_set == true)) { $current_state <- &$state_http_tls_fp_shaped; }
    $transition: ($from <- &$state_http_tls_fp_shaped, $to <- &$state_http_inflight, $guard <- (tls_handshake_ok == true)) { $current_state <- &$state_http_inflight; }
    $transition: ($from <- &$state_http_inflight, $to <- &$state_http_retry_backoff, $guard <- (retryable_status_or_reset == true)) { $current_state <- &$state_http_retry_backoff; }
    $transition: ($from <- &$state_http_retry_backoff, $to <- &$state_http_inflight, $guard <- (backoff_elapsed == true)) { $current_state <- &$state_http_inflight; }
    $transition: ($from <- &$state_http_inflight, $to <- &$state_http_pool_idle, $guard <- (keepalive_reusable == true)) { $current_state <- &$state_http_pool_idle; }
    $transition: ($from <- &$state_http_pool_idle, $to <- &$state_http_closed, $guard <- (pool_closed == true)) { $current_state <- &$state_http_closed; }
}
```

The pool state machine models one connection lifecycle (`idle -> [tls fingerprint shaped] -> in-flight -> retry/backoff | idle -> closed`); per-stream HTTP/2 and HTTP/3 states are internal to the transport and not exported. Additional per-call states needed by interceptors (`redirecting`, `revalidating`, `authenticating`) are tracked in the call context (`HttpEvent` stream) rather than as exported `$state_*` structs.

---

# 9. END-TO-END WORKED EXAMPLES

```vetra
at $env:$path::$default <- "std.curl_cffi" get { "CurlCffiSession", "BrowserType" }

$fn:"fetch_with_chrome_tls_fp"(str url) -> Result[Any, RequestException] {
    $var: CurlCffiSession sess <- CurlCffiSession.new(Some(BrowserType::chrome124), None, None, None, true);
    $var: CurlCffiResponse resp <- sess.get(url)?;
    resp.raise_for_status()?;
    $ret resp.json();
}
```

Worked example: resumable, validated download with progress and bounded retries.

```vetra
$async $fn:"download_resumable"(HttpClient client, str url, str dest, fn(u64, Option[u64]) -> void progress) -> Result[u64, HttpClientError] {
    $var: u64 have <- file_size_or_zero(&dest);                                # caller-defined; 0 when the file is absent
    $var: $list[(str, str)] hdrs <- [];
    $if (have > 0u64) { hdrs.push(("range", "bytes=" + have.to_str() + "-")); }    # If-Range with the stored validator would be added by download_to_file
    $var: HttpRequest req <- HttpRequest { method: HttpMethod::Get, url: url, headers: hdrs, body: Body::Empty, timeouts: None, version: None, auth: None, extensions: {} };
    $var: HttpResponse resp <- client.execute(req).await?;
    $match resp.status {
        206u16 => { },                                                           # server honoured the range: append
        200u16 => { have <- 0u64; },                                             # server ignored Range: restart from zero
        416u16 => { $ret Ok(have); },                                            # already complete
        _      => { $ret Err(HttpClientError::ERR_HTTP_STATUS); }
    }
    $var: u64 total <- 0u64;
    $for chunk in resp.body_stream() {
        append_to_file(&dest, &chunk?, have == 0u64 && total == 0u64).await?;    # truncates on the first chunk of a restart
        total <- total + chunk_len();
        progress(have + total, resp_content_length(&resp));
    }
    $ret Ok(have + total);
}
```

Worked example: API client with cache, cookies, HSTS and bounded retries.

```vetra
$async $fn:"build_api_client"() -> Result[HttpClient, HttpClientError] {
    $var: HttpClientBuilder b <- HttpClientBuilderOps::new();
    b.version <- HttpVersionPolicy::Auto;
    b.retry <- RetryPolicy { max_attempts: 3u32, backoff: Backoff { base_secs: 0.2, factor: 2.0, max_secs: 10.0, jitter: Jitter::Full },
                             retry_on_status: [429u16, 503u16], retry_on_connect_error: true, retry_on_timeout: false,
                             retry_non_idempotent: false, honor_retry_after: true, retry_after_max_secs: 60.0, budget_ratio: 0.2 };
    b.cookies <- Some(CookieStore::new(CookiePolicy { use_public_suffix_list: true, enforce_prefixes: true, max_per_domain: 50usize, max_total: 3000usize, max_cookie_bytes: 4096usize, block_third_party: false }));
    b.hsts <- Some(HstsStore::new(true));
    b.cache <- Some(HttpCacheConfig { shared: false, max_memory_bytes: 67_108_864usize, disk_path: None, max_disk_bytes: 0usize, max_entry_bytes: 8_388_608usize, heuristic_freshness: true, heuristic_fraction: 0.1, serve_stale_on_error: true });
    b.https_only <- true;
    b.block_private_addresses <- true;
    HttpClientBuilderOps::add_interceptor(&mut b, Box::new(RequestIdInterceptorImpl { prefix: "api" }));
    $ret HttpClientBuilderOps::build(b);
}
```

---

# 10. ERROR TAXONOMY (`HttpClientError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `HttpClientError` -> `@error_band("E7230..E7259")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start (absolute discriminants); band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is now 30 of 30 used (the first eleven variants were previously spelled `InvalidUrl`, `ConnectTimeout`, ..., `FingerprintMismatch`; codes and meanings are unchanged); further variants need a registry band extension (gap R2-B-11). The Python-shaped exception structs of the legacy set (`RequestException` `E7201`, `HttpStatusError` `E7202`, `TooManyRedirects` `E7203`, `CurlFingerprintError` `E7204`) remain the types returned by the facades; each carries the symbolic `HttpClientError` as `kind()`. `ERR_NETE_SSRF_BLOCKED` of the network engine maps to `ERR_HTTP_SSRF_BLOCKED`.

```vetra
@error_band("E7230..E7259")
$enum: HttpClientError : u16 {
    ERR_HTTP_INVALID_URL          = 7230,   # Missing scheme, malformed host/port, or invalid percent-encoding
    ERR_HTTP_CONNECT_TIMEOUT      = 7231,   # TCP/QUIC connect exceeded HttpxTimeout.connect
    ERR_HTTP_READ_TIMEOUT         = 7232,   # Socket read stalled past HttpxTimeout.read
    ERR_HTTP_WRITE_TIMEOUT        = 7233,   # Socket write stalled past HttpxTimeout.write
    ERR_HTTP_POOL_TIMEOUT         = 7234,   # Connection pool exhausted past HttpxTimeout.pool
    ERR_HTTP_TOO_MANY_REDIRECTS   = 7235,   # Redirect hops > max_redirects (default 30), or redirect loop detected
    ERR_HTTP_STATUS               = 7236,   # 4xx/5xx raised by raise_for_status()
    ERR_HTTP_TLS_VERIFY           = 7237,   # Certificate or hostname verification failed
    ERR_HTTP_PROXY                = 7238,   # CONNECT tunnel or SOCKS5 handshake failed
    ERR_HTTP_DECODE               = 7239,   # Invalid gzip/br/zstd stream or UTF-8/JSON parse failure
    ERR_HTTP_FINGERPRINT_MISMATCH = 7240,   # Requested JA3/HTTP2 profile unsupported by TLS backend
    ERR_HTTP_DNS_FAILED           = 7241,   # name resolution failed or returned only blocked addresses
    ERR_HTTP_PROTOCOL             = 7242,   # malformed response, invalid framing (CL/TE conflict), unexpected 101/1xx, HTTP/2 PROTOCOL_ERROR
    ERR_HTTP_BODY_TOO_LARGE       = 7243,   # max_response_bytes or decompression ratio exceeded
    ERR_HTTP_HEADER_TOO_LARGE     = 7244,   # response header block over max_header_bytes
    ERR_HTTP_UNSUPPORTED_ENCODING = 7245,   # Content-Encoding / Transfer-Encoding not supported
    ERR_HTTP_RETRY_EXHAUSTED      = 7246,   # RetryPolicy / urllib3 Retry exhausted (last error attached)
    ERR_HTTP_REDIRECT_BLOCKED     = 7247,   # https->http downgrade, disallowed scheme, or cross-origin policy violation
    ERR_HTTP_CANCELLED            = 7248,   # call cancelled by the caller or by total timeout cancellation
    ERR_HTTP_H2_GOAWAY            = 7249,   # peer GOAWAY with error / ENHANCE_YOUR_CALM abuse close / stream ids exhausted
    ERR_HTTP_H2_RST_STREAM        = 7250,   # peer reset the stream (error code attached)
    ERR_HTTP_H3_ERROR             = 7251,   # QUIC/HTTP/3 connection or stream error (H3_* code attached)
    ERR_HTTP_COOKIE_REJECTED      = 7252,   # Set-Cookie rejected (public suffix, prefix rules, size, domain mismatch)
    ERR_HTTP_PIN_MISMATCH         = 7253,   # peer SPKI hash matches none of pinned_spki_sha256
    ERR_HTTP_AUTH_FAILED          = 7254,   # repeated 401/407, unsupported scheme, or credential provider failure
    ERR_HTTP_MULTIPART            = 7255,   # invalid multipart form (boundary collision, unreadable file, bad name)
    ERR_HTTP_BODY_REPLAY          = 7256,   # redirect/retry needs a replayable body but the body was a one-shot stream
    ERR_HTTP_INVALID_HEADER       = 7257,   # illegal header name/value (CR/LF/NUL injection attempt, obs-fold)
    ERR_HTTP_SSRF_BLOCKED         = 7258,   # destination resolves to a blocked (private/loopback/link-local) address
    ERR_HTTP_CACHE                = 7259    # cache storage failure or corrupt entry (entry is dropped; request proceeds uncached)
}
```

---

# 11. OWNERSHIP, THREAD-SAFETY, COMPLEXITY & RESOURCE LIMITS

| Type / Class | Ownership & Pool Lifecycle | Thread-Safety | Complexity / Notes |
| :--- | :--- | :--- | :--- |
| `HttpClient` / `Session` / `HttpxClient` | Owns the pool + cookies/HSTS/cache stores; closes idle sockets on `$drop` | Thread-safe connection pool; cookie jar/HSTS/cache synchronized internally (`Send + Sync`) | Reuses TCP+TLS+HTTP/2 sessions (amortized 0-RTT/1-RTT); pool lookup O(1) (Swiss table keyed by origin) |
| `AsyncClient` / `CurlCffiAsyncSession` | Owns async `$netpoller` pool (`max_clients` / `HttpxLimits`) | `Send`; multiplexes HTTP/2 streams over 1 TLS conn | O(1) stream open on warm H2 connection |
| `RequestsResponse` / `HttpxResponse` / `HttpResponse` | Owns body buffer (or streaming `SyncByteStream` / `AsyncByteStream`) | Immutable once buffered; streaming reader is mutating operations | Streaming mode is O(1) memory for arbitrary payload sizes |
| `MockTransport` | Owns closure handler; zero network I/O | `Send + Sync` | Deterministic unit testing |
| `CookieStore` / `HstsStore` / `HttpCache` | Owned by the builder, shared by `Arc`-style handle | internally locked (per-domain sharded) | cookie lookup O(log n + matches); cache lookup O(1) |
| `Interceptor` chain | ordered, immutable after `build` | handlers must be `Send + Sync` | each interceptor adds O(1) per call |

Resource limits (all configurable): response headers 64 KiB (`ERR_HTTP_HEADER_TOO_LARGE`), header count 200, request line / URL 64 KiB, buffered body 256 MiB, decompression ratio 100x, redirects 10, retry attempts per call 10, cookies per `Set-Cookie` header 100 values, pool 100 connections / 10 idle per host, HTTP/2 streams per connection min(peer limit, 250), concurrent in-flight calls per client 10 000 (excess queue on `pool_acquire_secs`), WebSocket message 16 MiB.

---

# 12. HTTP EDGE CASES & NORMATIVE BEHAVIOURS

| Case | Required Behavior |
| :--- | :--- |
| Cross-origin `3xx` redirect | Strips `Authorization`, `Proxy-Authorization`, and `Cookie` headers unless explicitly preserved |
| `301`/`302`/`303` vs `307`/`308` | `303` (and `301`/`302` for `POST`) rewrites method to `GET` and drops body; `307`/`308` preserve method and body |
| `Retry` backoff | Retries only idempotent methods (`GET`, `HEAD`, `OPTIONS`, `PUT`, `DELETE`, `TRACE`) by default; `POST` requires explicit `allowed_methods` / `retry_non_idempotent` |
| `raise_for_status()` | Returns `Ok(())` for `1xx..3xx`, `Err(HttpStatusError)` for `400..599` |
| `stream = true` | Defers body read until `.iter_bytes()` / `.iter_lines()` / `.read()`; caller must `.close()` or `$drop` to return socket to pool |
| `verify = false` | Disables X.509 verification and emits `$warn(insecure_tls_request)`; ignored for HSTS hosts and under `fips_only` |
| Both `Transfer-Encoding` and `Content-Length` in a response | `Content-Length` ignored per RFC 9112; under `strict_framing` the message is `ERR_HTTP_PROTOCOL` and the connection closed |
| Duplicate/conflicting `Content-Length` values | `ERR_HTTP_PROTOCOL`; identical duplicates (`5, 5`) tolerated and collapsed |
| `Content-Length` shorter body (connection closed early) | `ERR_HTTP_PROTOCOL` (incomplete message), connection not reused; partial data discarded unless `allow_partial` |
| Response to `HEAD` with `Content-Length` | no body read; length is metadata only |
| `100-continue` rejected with 4xx before body sent | body not sent; response returned; connection closed if the request body would desynchronize it |
| Reused connection closed by server (`ECONNRESET` before first response byte) | one transparent retry on a fresh connection when safe (section 2.4) |
| `Set-Cookie` with `Domain=com` | rejected (public suffix) unless host equals the domain |
| `Location` relative with `..` beyond root | resolved per RFC 3986 (extra `..` dropped), not an error |
| `Location` pointing to `file://`, `ftp://`, `gopher://` | `ERR_HTTP_REDIRECT_BLOCKED` (not in `allowed_schemes`) |
| URL userinfo + redirect to another host | credentials not forwarded |
| Request header value with `\r\n` | `ERR_HTTP_INVALID_HEADER` (never sent) |
| Chunked response with trailers | trailers available via `trailers()` after the body is drained; `Content-Length` trailer ignored |
| HTTP/2 server sends `SETTINGS_MAX_CONCURRENT_STREAMS = 0` | no streams opened; requests queue then open a new connection after `pool_acquire_secs` |
| HTTP/2 `GOAWAY` mid-flight | in-flight streams <= last_stream_id complete; others retried per policy; new requests use a new connection |
| `Retry-After` HTTP-date in the past | treated as 0 s |
| Cache `Vary: Accept-Encoding` with different `Accept-Encoding` | separate cached variants |
| Conditional request `304` without validators stored | treated as `ERR_HTTP_PROTOCOL` (unsolicited) |
| Proxy returns `200` to `CONNECT` with a body | body ignored; bytes after the headers belong to the tunnel |
| `NO_PROXY=*` | no proxy for any URL |
| IPv6 literal URL `http://[::1]:8080/` | brackets stripped for connect, kept in `Host`; zone id rejected |
| `Accept-Encoding` with `Range` | `identity` only, so byte ranges address the representation |
| JSON body decode error | `ERR_HTTP_DECODE` including byte offset |

---

# 13. SECURITY NOTES

- **TLS**: certificate chain and hostname verification are always on (`verify = false` is explicit, warned, never persistent, and ignored for HSTS hosts); minimum TLS 1.2 (1.3 under `strict` profile); SPKI pinning via `pinned_spki_sha256` (base64 form of RFC 7469 hashes accepted by the parser); session tickets stored in secure memory and zeroized; hostname for verification is the URL host (or `sni_override` only when explicitly set); post-quantum hybrid key exchange `X25519MLKEM768` is offered by default when the TLS backend supports it ([`std-crypto-pq-protocols-library.md`](../crypto/std-crypto-pq-protocols-library.md)).
- **SSRF**: `block_private_addresses` (default on for server-side builds) blocks loopback (`127.0.0.0/8`, `::1`), link-local (`169.254.0.0/16` incl. cloud metadata `169.254.169.254`, `fe80::/10`), RFC 1918, CGNAT `100.64.0.0/10`, ULA `fc00::/7`, multicast and unspecified addresses, IPv4-mapped IPv6 forms of those, after DNS resolution *and after every redirect*; connection is pinned to the screened address (DNS rebinding); `ERR_HTTP_SSRF_BLOCKED`.
- **Header injection / request smuggling**: caller-supplied header names/values are validated (token / visible ASCII + obs-text without CR, LF, NUL); outgoing messages never contain both `Content-Length` and `Transfer-Encoding`; response parsing follows the strict rules of section 2.3; HTTP/2 downgrades never copy illegal characters.
- **Credential hygiene**: `Authorization`, `Proxy-Authorization`, `Cookie`, `Set-Cookie`, tokens and proxy passwords are `$secret` in `Debug`/events/`$audit` output; stripped on cross-origin redirects; never put in URLs by the library; Basic over plain `http://` emits `$warn(basic_over_http)`; `.netrc` must be mode `0600`.
- **Decompression bombs and slow-loris**: bounded ratio and absolute size; `read_idle_secs` and `first_byte_secs` bound slow responders; header/trailer limits; HTTP/2 rapid-reset and CONTINUATION-flood defences (section 7.9).
- **Cookies**: public-suffix and prefix enforcement; `Secure` only over TLS; no cookie jar by default (explicit opt-in avoids cross-request ambient authority); third-party blocking optional.
- **Fingerprint impersonation**: `curl_cffi` profiles exist for interoperability testing and for talking to services that gate on client TLS shape; the library records impersonation use in `$audit`, never rotates profiles automatically, and refuses to combine impersonation with `block_private_addresses = false` in server profiles. It must not be used to evade rate limits, bot defences or terms of service.
- **Cache poisoning**: shared caches key on method, URL and `Vary` request headers; `Host`, `X-Forwarded-*` are not cache keys; responses with `Set-Cookie` are not stored by shared caches; the unkeyed-input hazard is documented for `Vary` omission; cached entries from different `TlsClientConfig`/proxy contexts are not mixed.
- **Redirect/URL confusion**: userinfo (`http://good.com@evil.com/`) is parsed per RFC 3986 and the real host used for policy decisions; backslash and Unicode-dot host tricks are normalized before checks; IDN homograph warning in `strict_idna`.
- **Logging**: URLs are logged without userinfo and with sensitive query keys (`token`, `key`, `signature`, `password`, `access_token`, `X-Amz-Signature`) masked.

---

# 14. KNOWN-ANSWER VECTORS, TESTS & BENCHMARKS

| Component | Input | Expected |
| :--- | :--- | :--- |
| Basic (RFC 7617) | `Aladdin` / `open sesame` | `Authorization: Basic QWxhZGRpbjpvcGVuIHNlc2FtZQ==` |
| Digest MD5 (RFC 2617 section 3.5 example) | user `Mufasa`, password `Circle Of Life`, realm `testrealm@host.com`, nonce `dcd98b7102dd2f0e8b11d0f600bfb0c093`, `GET /dir/index.html`, `qop=auth`, `nc=00000001`, cnonce `0a4f113b` | `response="6629fae49393a05397450978507c4ef1"` |
| URL resolution (RFC 3986 section 5.4, base `http://a/b/c/d;p?q`) | `g` / `../g` / `//g` / `?y` / `g?y#s` / `../../../g` / `./g/.` / `g;x=1/../y` | `http://a/b/c/g` / `http://a/b/g` / `http://g` / `http://a/b/c/d;p?y` / `http://a/b/c/g?y#s` / `http://a/g` / `http://a/b/c/g/` / `http://a/b/c/y` |
| Chunked (RFC 9112 7.1) | `4\r\nWiki\r\n5\r\npedia\r\n0\r\n\r\n` | body `Wikipedia` |
| HPACK (RFC 7541 C.2.4 / C.3.1) | `:method: GET` indexed | `82`; request `GET http://www.example.com/` first-request block `82 86 84 41 0f 77 77 77 2e 65 78 61 6d 70 6c 65 2e 63 6f 6d` |
| WebSocket accept (RFC 6455 1.3) | key `dGhlIHNhbXBsZSBub25jZQ==` | `s3pPLMBiTxaQ9kYGzzhZRbK+xOo=` |
| urllib3 backoff | `backoff_factor = 0.1`, five consecutive errors | sleeps `0.0, 0.2, 0.4, 0.8` seconds then `1.6` (first retry immediate) |
| Cache age (RFC 9111 4.2.3) | `Date` = T, `Age` = 10, request_time = T+1, response_time = T+3, now = T+13 | `apparent_age = 0`, `corrected_age = 10 + 2 = 12`, `current_age = 12 + 10 = 22` |
| Cookie ordering | cookies `a` (path `/x`, created 1), `b` (path `/`, created 0) for `/x/y` | `Cookie: a=...; b=...` (longer path first) |
| Retry-After | `Retry-After: 120` / HTTP-date in the past | 120 s / 0 s |
| JA3 | JA3 string `771,4865-4866-4867,0-23-65281-10-11,29-23-24,0` | MD5 of that exact ASCII string (computed in `$test`, GREASE entries excluded) |

Required corpora: the `h2spec` (HTTP/2) and `h3spec` conformance suites, the `httpwg` cache/redirect tests, Web Platform Tests `fetch` subset relevant to non-browser clients, `curl`'s test suite cases for proxies/cookies/redirects (`tests/data`), `urllib3`/`requests`/`httpx` test vectors for retry, redirect and cookie semantics, Project Wycheproof is not applicable here, the Public Suffix List test file for cookie domains, and the HTTP request-smuggling corpus of `PortSwigger`/`http-garden`.

```vetra
$test: "httpx_mock_transport_redirect_and_json" {
    $var: MockTransport mock <- MockTransport::new(|&HttpxRequest req| -> HttpxResponse {
        $ret HttpxResponse::json(200u16, { "ok": true, "path": req.url.path });
    });
    $var: HttpxClient client <- HttpxClient::with_transport(mock);
    $var: HttpxResponse resp <- client.get("https://api.vetra.local/v1/health")?;
    assert_eq(resp.status_code, 200u16);
}

$test: "basic_and_digest_known_answers" {
    assert_eq(urllib3_make_headers_basic("Aladdin", "open sesame"), "Basic QWxhZGRpbjpvcGVuIHNlc2FtZQ==");
    $var: DigestChallenge c <- DigestChallenge { realm: "testrealm@host.com", nonce: "dcd98b7102dd2f0e8b11d0f600bfb0c093", opaque: Some("5ccc069c403ebaf9f0171e9517f40e41"), algorithm: Some("MD5"), qop: ["auth"], stale: false, charset: None, userhash: false };
    $var: str h <- DigestComputer::authorization(&c, "Mufasa", &"Circle Of Life", "GET", "/dir/index.html", None, 1u32, "0a4f113b")?;
    assert_true(h.contains("response=\"6629fae49393a05397450978507c4ef1\""));
}

$test: "redirect_policy_methods_and_auth_stripping" {
    $var: HttpClient client <- scripted_client([
        resp(303u16, [("location", "https://other.example/next")]),
        resp(200u16, [])
    ]);
    $var: (HttpResponse r, $buf[u8] _b) <-- client.send_buffered(post_with_auth("https://a.example/start")).await?;
    assert_eq(r.history.len(), 1usize);
    assert_eq(recorded_request(1).method, HttpMethod::Get);                     # 303 -> GET
    assert_false(recorded_request(1).has_header("authorization"));              # cross-origin: stripped
}

$test: "urllib3_backoff_schedule_and_allowed_methods" {
    $var: Retry r <- Retry::new(10u32, 3u32, 3u32, 0.1, None);
    assert_false(r.is_retry("POST", 503u16, false));                             # POST not in allowed_methods
    assert_true(r.is_retry("GET", 503u16, false));
}

$test: "cache_age_and_freshness_arithmetic" {
    $var: HttpCache cache <- HttpCache::new(HttpCacheConfig { shared: false, max_memory_bytes: 1_048_576usize, disk_path: None, max_disk_bytes: 0usize, max_entry_bytes: 65_536usize, heuristic_freshness: true, heuristic_fraction: 0.1, serve_stale_on_error: false });
    $var: HttpResponse resp <- test_response(200u16, [("date", "Mon, 01 Jan 2024 00:00:00 GMT"), ("age", "10"), ("cache-control", "max-age=30")]);
    $var: i64 t <- 1704067200i64;                                                # 2024-01-01T00:00:00Z
    assert_eq(cache.current_age(&resp, t + 1i64, t + 3i64, t + 13i64), 22i64);
    assert_eq(cache.freshness_lifetime(&resp), Some(30i64));
}

$test: "cookie_domain_path_and_prefix_rules" {
    $var: CookieStore s <- CookieStore::new(CookiePolicy { use_public_suffix_list: true, enforce_prefixes: true, max_per_domain: 50usize, max_total: 3000usize, max_cookie_bytes: 4096usize, block_third_party: false });
    $var: $list[Result[$void, HttpClientError]] r <- s.store_response_cookies("https://www.example.com/x/", ["a=1; Path=/x", "b=2; Domain=com", "__Host-c=3; Secure; Path=/", "__Host-d=4; Domain=example.com; Secure; Path=/"], 0i64);
    assert_true(r[0].is_ok());
    assert_eq(r[1].unwrap_err(), HttpClientError::ERR_HTTP_COOKIE_REJECTED);     # public suffix
    assert_true(r[2].is_ok());
    assert_eq(r[3].unwrap_err(), HttpClientError::ERR_HTTP_COOKIE_REJECTED);     # __Host- must not carry Domain
}

$test: "header_injection_and_ssrf_are_rejected" {
    $var: HttpClient client <- HttpClientBuilderOps::build(HttpClientBuilderOps::new())?;
    assert_eq(client.get("https://example.com/\r\nHost: evil").await.unwrap_err(), HttpClientError::ERR_HTTP_INVALID_URL);
    $var: HttpClient strict <- strict_server_client()?;                             # block_private_addresses = true
    assert_eq(strict.get("http://169.254.169.254/latest/meta-data/").await.unwrap_err(), HttpClientError::ERR_HTTP_SSRF_BLOCKED);
}

$test: "framing_cl_te_conflict_and_chunked" {
    assert_eq(decode_chunked(b"4\r\nWiki\r\n5\r\npedia\r\n0\r\n\r\n")?, b"Wikipedia");
    assert_eq(parse_response_strict(b"HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\nContent-Length: 4\r\n\r\n").unwrap_err(), HttpClientError::ERR_HTTP_PROTOCOL);
}

$test: "websocket_accept_key" {
    assert_eq(ws_accept_key("dGhlIHNhbXBsZSBub25jZQ=="), "s3pPLMBiTxaQ9kYGzzhZRbK+xOo=");
}

$bench: "httpx_mock_throughput" {
    $var: MockTransport mock <- MockTransport::new($lambda(&_req): HttpxResponse::bytes(200u16, b"pong"));
    $var: HttpxClient client <- HttpxClient::with_transport(mock);
    $var: HttpxResponse _ <- client.get("https://bench.local/ping")?;
}

$bench: "h2_multiplexed_get_1k_streams"(iterations: 20, warmup: 3) {
    $measure: [ "req_per_s", "p99_latency_ms", "streams_per_conn" ];
    $var: $list[$handle[Result[HttpResponse, HttpClientError]]] hs <- [];
    $for i in 0u32..1000u32 { hs.push(bench_client.get(bench_url_n(i))); }       # one TLS connection, up to min(peer MAX_CONCURRENT_STREAMS, 250) in flight
    join_all(hs).await;
}

$bench: "pool_lookup_and_header_encode"(iterations: 1_000_000, warmup: 10_000) {
    $measure: [ "ns_per_op", "allocs" ];
    black_box(bench_client.pool_stats());
    black_box(hpack_encode_request(&bench_req));
}
```

Platform notes: HTTP/1.x header scanning uses SIMD (SSE4.2 `pcmpestri`, AVX2/AVX-512 `vpcmpeqb`, ARM NEON/SVE2) to locate `\r\n` and `:`; HPACK Huffman decoding uses table-driven 8-bit lookups with AVX2 shuffles where available; TLS record AEAD uses AES-NI/VAES or ARMv8 crypto extensions ([`std-crypto-symmetric-library.md`](../crypto/std-crypto-symmetric-library.md)); decompression (gzip/zstd/brotli) is worker-pool offloaded for bodies above 64 KiB so the `$netpoller` stays latency-bound; none of the paths use GPU/TPU. Results are bit-identical across backends.

---

# 15. CROSS-LANGUAGE EQUIVALENCE & MIGRATION MAP

| Concept | Vetra (`$std::http` / `requests` / `httpx` / `curl_cffi`) | C (`libcurl`) | C++ (`cpr` / `Beast`) | Python (`requests` / `httpx` / `aiohttp`) | Rust (`reqwest` / `hyper`) | Java (`java.net.http` / `OkHttp` / Apache HC5) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Pooled client | `HttpClient`, `Session`, `HttpxClient` | `CURLM*` + `CURLSH*` | `cpr::Session` | `requests.Session`, `httpx.Client`, `aiohttp.ClientSession` | `reqwest::blocking::Client` | `HttpClient` / `OkHttpClient` / `CloseableHttpClient` |
| Async client | `AsyncClient`, `CurlCffiAsyncSession`, `HttpClient::execute` | `curl_multi_socket_action` | `Beast` async | `httpx.AsyncClient`, `aiohttp` | `reqwest::Client` | `HttpClient.sendAsync` / `OkHttp enqueue` |
| Retry & pool | `Retry`, `PoolManager`, `RetryPolicy`, `PoolConfig` | Custom / `CURLOPT_MAXCONNECTS` | Custom | `urllib3.Retry`, `PoolManager`, `TCPConnector(limit)` | `tower::retry`, `pool_max_idle_per_host` | `OkHttp` `RetryAndFollowUp`, `PoolingHttpClientConnectionManager` |
| Timeouts | `HttpTimeouts`, `HttpxTimeout`, `Urllib3Timeout` | `CURLOPT_CONNECTTIMEOUT`, `TIMEOUT`, `LOW_SPEED_*` | `cpr::Timeout` | `timeout=` / `Timeout` / `ClientTimeout` | `ClientBuilder::timeout/connect_timeout/read_timeout` | `HttpClient.connectTimeout`, `HttpRequest.timeout`, OkHttp `callTimeout` |
| Redirects | `RedirectPolicy` | `FOLLOWLOCATION`, `MAXREDIRS`, `POSTREDIR` | `cpr::Redirect` | `allow_redirects`, `follow_redirects`, `max_redirects` | `redirect::Policy` | `HttpClient.Redirect`, `followRedirects` |
| Proxy | `ProxyConfig` | `CURLOPT_PROXY*`, `NOPROXY` | `cpr::Proxies` | `proxies=`, `trust_env` | `Proxy::all/http/https`, `NoProxy` | `ProxySelector`, `Proxy` |
| Cookies | `CookieStore` | `COOKIEFILE/COOKIEJAR` | `cpr::Cookies` | `RequestsCookieJar`, `httpx.Cookies`, `CookieJar` | `reqwest::cookie::Jar` | `CookieHandler`, `CookieJar` |
| HSTS | `HstsStore` | `CURLOPT_HSTS` | N/A | N/A (browsers) | `reqwest` N/A | OkHttp N/A |
| HTTP cache | `HttpCache` | N/A | N/A | `cachecontrol`, `hishel` | `http-cache-reqwest` | OkHttp `Cache`, Apache `CachingHttpClient` |
| TLS pinning | `pinned_spki_sha256` | `CURLOPT_PINNEDPUBLICKEY` | N/A | `ssl.SSLContext` hooks | `rustls` verifier | `CertificatePinner` (OkHttp) |
| Interceptors | `Interceptor` | callbacks | N/A | transports/auth flows, event hooks | `reqwest-middleware` | OkHttp `Interceptor`, Apache `HttpRequestInterceptor` |
| Tracing | `HttpEventListener` | `CURLOPT_DEBUGFUNCTION`, `CURLINFO_*_TIME` | N/A | `aiohttp.TraceConfig` | `tracing` spans | OkHttp `EventListener` |
| TLS fingerprint | `CurlCffiSession(impersonate)` | `curl-impersonate` | N/A | `curl_cffi.Session` | `rquest` | N/A |
| HTTP/3 | `HttpVersionPolicy::PreferHttp3` | `CURL_HTTP_VERSION_3` | N/A | `httpx` (no), `aioquic` | `reqwest` (unstable h3) | OkHttp (no), JDK 24 `HttpClient` (no) |

Migration notes: `requests.get(url)` without a timeout hangs forever in CPython; the Vetra facade bounds it (pass `timeout=None` explicitly to opt out); `requests.post(url, json=obj)` -> `Body::Json` (set `Content-Type: application/json`, UTF-8, no ASCII-escape); `httpx.Client()` defaults (`follow_redirects=False`) are preserved in `$std::httpx` but the native client follows 10 redirects; `urllib3.PoolManager().request("POST", ...)` is *not* retried (`allowed_methods`); `aiohttp.ClientSession` maps to `HttpClient` with `PoolConfig::max_total = limit`; `OkHttp` interceptors map to `Interceptor` (application) while network interceptors have no equivalent (the chain runs once per logical call; use `HttpEventListener` for per-attempt events); `libcurl` `CURLOPT_SSL_VERIFYPEER = 0` has no one-line equivalent: use `VerifyMode::None` and accept the warning; `java.net.http` `HttpClient.Redirect.NORMAL` = `RedirectPolicy { allow_https_downgrade: false }`.

---

# 16. COMPLETE `$export` MANIFEST

```vetra
$export: {
    HttpVersion, HttpVersionPolicy, HttpMethod, Jitter, VerifyMode, ProxyKind, WsOpcode, SameSite, CacheLookup, Body, HttpEvent, MultipartSource,
    HttpTimeouts, RedirectPolicy, Backoff, RetryPolicy, PoolConfig, ProxyConfig, TlsClientConfig, HttpClientBuilder, HttpRequest, HttpTimings, TlsInfo, HttpResponse,
    SseEvent, PoolStats, Cookie, CookiePolicy, HstsEntry, HttpCacheConfig, DigestChallenge, MultipartPart, MultipartForm,
    Interceptor, NextHandler, HttpEventListener, Resolver, Connector, HttpTransportStream, TokenProvider,
    HttpClientBuilderOps, HttpClient, HttpResponseBody, WebSocketConn, CookieStore, HstsStore, HttpCache, DigestComputer, MultipartBuilder,
    RequestIdInterceptorImpl, RequestIdInterceptor, build_api_client, fetch_user, download_resumable,
    RequestsCodes, AuthBase, HTTPBasicAuth, HTTPDigestAuth, HTTPProxyAuth,
    RequestsCookieJar, Request, PreparedRequest, RequestsResponse, HTTPAdapter, Session,
    RequestsHooks, SessionExt, RequestsResponseExt,
    requests_request, requests_get, requests_post, requests_put, requests_patch, requests_delete, requests_head, requests_options,
    requests_dict_from_cookiejar, requests_cookiejar_from_dict, requests_get_netrc_auth, requests_get_environ_proxies, requests_should_bypass_proxies,
    requests_requote_uri, requests_parse_dict_header, requests_default_headers, requests_codes_name,
    HttpxURL, HttpxHeaders, QueryParams, HttpxCookies, HttpxLimits, HttpxTimeout, HttpxProxy,
    HttpxAuth, HttpxBasicAuth, HttpxDigestAuth, NetRCAuth, FunctionAuth,
    SyncByteStream, AsyncByteStream, BaseTransport, AsyncBaseTransport,
    HTTPTransport, AsyncHTTPTransport, MockTransport, WSGITransport, ASGITransport,
    HttpxRequest, HttpxResponse, HttpxClient, AsyncClient,
    HttpxEventHooks, HttpxMultipartField, HttpxResponseExt, HttpxClientExt, HttpxURLExt,
    httpx_request, httpx_get, httpx_post, httpx_put, httpx_patch, httpx_delete,
    Urllib3Timeout, Retry, BaseHTTPResponse, Urllib3HTTPResponse, RequestField,
    HTTPConnectionPool, HTTPSConnectionPool, PoolManager, ProxyManager,
    RetryExt, PoolManagerExt, Urllib3HTTPResponseExt, Urllib3Url,
    encode_multipart_formdata, make_headers, urllib3_disable_warnings, urllib3_proxy_from_url, urllib3_make_headers_basic,
    BrowserType, CurlOpt, CurlInfo, Ja3Fingerprint, Http2Settings, ExtraFp,
    CurlMime, CurlWebsocket, CurlCffiResponse, CurlCffiSession, CurlCffiAsyncSession, CurlCffiSessionExt,
    curl_requests_request, curl_requests_get, curl_requests_post, curl_ja3_from_client_hello,
    $state_http_pool_idle, $state_http_tls_fp_shaped, $state_http_inflight,
    $state_http_retry_backoff, $state_http_closed,
    http_client_pool_and_fingerprint_fsm,
    HttpClientError
};
```

---

# 17. CROSS-REFERENCES

- [`std-net-library.md`](std-net-library.md) - sockets, QUIC, DNS, `NetError`; [`std-net-automation-library.md`](std-net-automation-library.md) - SSH/NAPALM clients; [`std-browser-scraping-library.md`](std-browser-scraping-library.md) - scraping frameworks built on this client.
- [`std-ssl-tls-library.md`](../crypto/std-ssl-tls-library.md) - TLS contexts and verification; [`std-crypto-x509-pki-library.md`](../crypto/std-crypto-x509-pki-library.md) - chain validation, OCSP; [`std-crypto-pq-protocols-library.md`](../crypto/std-crypto-pq-protocols-library.md) - hybrid key exchange and the TLS 1.3 FSM.
- [`std-compress-library.md`](../core/std-compress-library.md) - gzip/deflate/brotli/zstd; [`std-file-json-jsonl-library.md`](../file/std-file-json-jsonl-library.md) - JSON bodies; [`std-file-text-markdown-library.md`](../file/std-file-text-markdown-library.md) - charset handling.
- [`network-engine.md`](../../engines/network-engine.md) - `$netpoller`, io_uring/IOCP/kqueue back-ends, SSRF screening; [`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md) - legacy `E7201`-`E7204` structs and retry/circuit-breaker primitives; [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.

---

# 18. PYTHON `http.client` AND `http.cookiejar` GAPS (ADD-ONLY EXTENSION)

Names missing from the sections above. Status/method enums are defined in [`std-http-servers-library.md`](../core/std-http-servers-library.md) section 2. Timeouts are `Duration`.

## 18.1 `http.client`

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `HTTPConnection(host, port=None, timeout, source_address=None, blocksize=8192)` | `HttpConnection` (`$cls`) | `new(&str host, Option[uint16] port, Option[Duration] timeout, Option[SocketAddr] source, uint32 blocksize) -> Result[HttpConnection, HttpClientError]` | single-connection API under the pool |
| `HTTPSConnection(..., context, check_hostname)` | `HttpsConnection` | adds `Option[TlsContext] context` | |
| `connect()`, `close()` | `connect`, `close` | `() -> $handle[Result[$void, HttpClientError]]` / `() -> $void` | |
| `request(method, url, body=None, headers={}, *, encode_chunked=False)` | `request` | `(&str method, &str url, Option[HttpBody] body, HeaderMap headers, bool encode_chunked) -> $handle[Result[$void, HttpClientError]]` | `HttpBody = uint8[] \| Reader \| str` |
| `getresponse()` | `getresponse` | `() -> $handle[Result[HttpResponseHandle, HttpClientError]]` | `ERR_HTTP_RESPONSE_NOT_READY` order errors |
| `set_tunnel(host, port=None, headers=None)` | `set_tunnel` | `(&str host, Option[uint16] port, Option[HeaderMap] headers) -> Result[$void, HttpClientError]` | |
| `set_debuglevel(level)` | `set_debuglevel` | `(uint8 level) -> $void` | |
| `putrequest(method, url, skip_host=False, skip_accept_encoding=False)`, `putheader`, `endheaders(message_body=None, *, encode_chunked=False)`, `send(data)` | `putrequest`, `putheader`, `endheaders`, `send` | stepwise request API; `ERR_HTTP_CANNOT_SEND`, `ERR_HTTP_REQUEST_STATE` | |
| `auto_open`, `debuglevel`, `default_port`, `response_class`, `timeout`, `host`, `port`, `sock` | same fields | | |
| `HTTPResponse` | `HttpResponseHandle` | `read(Option[uint64] n)`, `read1`, `readinto`, `readinto1`, `readline`, `peek`, `fileno`, `getheader(name, default)`, `getheaders`, `get_url`, `geturl`, `getcode`, `info`, `isclosed` as `is_closed`, `status`, `reason`, `version`, `msg`, `headers`, `closed`, `chunked`, `length`, `will_close`, iteration, `__enter__/__exit__` | |
| `HTTPMessage` | `HttpMessage` | `get_all(name, failobj)`, `getallmatchingheaders`, and `HeaderMap` methods | |
| `parse_headers(fp, _class)` | `parse_headers` | `(&mut Reader fp) -> Result[HttpMessage, HttpClientError]` | caps `_MAXLINE` 65536, `_MAXHEADERS` 100 |
| `responses` | `RESPONSES` | `$map[uint16, str]` | |
| `HTTP_PORT`, `HTTPS_PORT` | `HTTP_PORT`, `HTTPS_PORT` | `uint16` 80, 443 | |
| status constants (`OK`, `NOT_FOUND`, ...; 3.5 and earlier export names) | `HTTP_STATUS_*` aliases of `HttpStatus` | | |
| `HTTPException`, `NotConnected`, `InvalidURL`, `UnknownProtocol`, `UnknownTransferEncoding`, `UnimplementedFileMode`, `IncompleteRead`, `ImproperConnectionState`, `CannotSendRequest`, `CannotSendHeader`, `ResponseNotReady`, `BadStatusLine`, `LineTooLong`, `RemoteDisconnected` | `ERR_HTTP_NOT_CONNECTED`, `ERR_HTTP_INVALID_URL`, `ERR_HTTP_UNKNOWN_PROTOCOL`, `ERR_HTTP_UNKNOWN_TRANSFER_ENCODING`, `ERR_HTTP_INCOMPLETE_READ` (carries `partial`, `expected`), `ERR_HTTP_IMPROPER_STATE`, `ERR_HTTP_CANNOT_SEND`, `ERR_HTTP_CANNOT_SEND_HEADER`, `ERR_HTTP_RESPONSE_NOT_READY`, `ERR_HTTP_BAD_STATUS_LINE`, `ERR_HTTP_LINE_TOO_LONG`, `ERR_HTTP_REMOTE_DISCONNECTED` | numbers PENDING; any already defined in section 10 are reused |

## 18.2 `http.cookiejar`

Existing `CookieStore`/`CookiePolicy` map onto the Python names; the Python-named surface is added as a facade.

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `CookieJar(policy=None)` | `CookieJar` | `new(Option[CookiePolicyDyn] policy)` | wraps `CookieStore` |
| `CookieJar.add_cookie_header(request)` | `add_cookie_header` | `(&mut HttpRequest r) -> $void` | |
| `extract_cookies(response, request)` | `extract_cookies` | `(&HttpResponse r, &HttpRequest q) -> $void` | |
| `set_policy(policy)`, `make_cookies(response, request)`, `set_cookie_if_ok(cookie, request)`, `set_cookie(cookie)`, `clear(domain, path, name)`, `clear_session_cookies()`, `clear_expired_cookies()`, `__iter__`, `__len__` | `set_policy`, `make_cookies`, `set_cookie_if_ok`, `set_cookie`, `clear`, `clear_session_cookies`, `clear_expired_cookies`, `iter`, `len` | `clear` errors `ERR_HTTP_COOKIE_NOT_FOUND` | |
| `FileCookieJar(filename=None, delayload=False, policy=None)` | `FileCookieJar` (`$trait`) | `filename`, `delayload`, `save(Option[&str] f, bool ignore_discard, bool ignore_expires)`, `load(...)`, `revert(...)` | `ERR_HTTP_COOKIE_FILE` |
| `MozillaCookieJar` | `MozillaCookieJar` | Netscape format (`from_netscape_file` exists); `header`, `magic_re` | |
| `LWPCookieJar` | `LwpCookieJar` | `Set-Cookie3` format; `as_lwp_str(ignore_discard, ignore_expires)` | |
| `LoadError` | `ERR_HTTP_COOKIE_LOAD` | | |
| `CookiePolicy` (base) | `CookiePolicyDyn` (`$trait`) | `set_ok(cookie, request)`, `return_ok(cookie, request)`, `domain_return_ok(domain, request)`, `path_return_ok(path, request)`, attributes `netscape`, `rfc2965`, `hide_cookie2` | existing struct `CookiePolicy` is the default policy data |
| `DefaultCookiePolicy(blocked_domains, allowed_domains, netscape, rfc2965, rfc2109_as_netscape, hide_cookie2, strict_domain, strict_rfc2965_unverifiable, strict_ns_unverifiable, strict_ns_domain, strict_ns_set_initial_dollar, strict_ns_set_path, secure_protocols, ...)` | `DefaultCookiePolicy` | `blocked_domains() -> str[]`, `set_blocked_domains`, `is_blocked(domain)`, `allowed_domains()`, `set_allowed_domains`, `is_not_allowed(domain)`, `DomainStrictNoDots`, `DomainStrictNonDomain`, `DomainRFC2965Match`, `DomainLiberal`, `DomainStrict` as `DOMAIN_STRICT_NO_DOTS`, `DOMAIN_STRICT_NON_DOMAIN`, `DOMAIN_RFC_MATCH`, `DOMAIN_LIBERAL`, `DOMAIN_STRICT` flag constants (`uint8`) | `rfc2965` default false |
| `Cookie(version, name, value, port, port_specified, domain, domain_specified, domain_initial_dot, path, path_specified, secure, expires, discard, comment, comment_url, rest, rfc2109=False)` | `Cookie` (`$struct`) | all fields; `has_nonstandard_attr`, `get_nonstandard_attr`, `set_nonstandard_attr`, `is_expired(Option[int64] now)` | |
| `time2isoz(t)`, `time2netscape(t)` | `time_to_isoz`, `time_to_netscape` | `(Option[int64] unix_secs) -> str` | |

## 18.3 New error names (add-only, numbers PENDING)

`ERR_HTTP_COOKIE_NOT_FOUND`, `ERR_HTTP_COOKIE_FILE`, `ERR_HTTP_COOKIE_LOAD`, plus the `ERR_HTTP_*` connection-state names in 18.1.

## 18.4 Test list

1. `HttpConnection` stepwise API order errors; `getresponse` before `request`; pipelined misuse.
2. Chunked request body with `encode_chunked`; `IncompleteRead` carries partial data.
3. `parse_headers` caps, folded headers.
4. `CookieJar` add/extract with `DefaultCookiePolicy` flags; each `DOMAIN_*` mode.
5. Mozilla and LWP save/load round trip, `ignore_discard`, `ignore_expires`, bad file.


## Additional source libraries: http client (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `cpp-httplib` | single header http client and server | http client module and the http servers module |
| `ureq` | blocking http client for Rust | http client module (blocking calls) |
| `Retrofit` | typed http client from interfaces for Java | http client module typed endpoints (trait per api) |
| `axios` | promise based http client for JavaScript | http client module requests with interceptors (middleware list) |
| `undici` | fast http client for Node | http client module connection pool |
