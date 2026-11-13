# STANDARD BACKEND, FULL-STACK, API, ORM & DESKTOP FRAMEWORKS PACKAGE ($std::backend / pkg: std-backend)

- **NOTE**: This specification defines the **`std-backend` (`$std::backend`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.backend" get .` or `$import: $std::backend;`).
- **NOTE**: **`std-backend`** is structured as a modular **6-file Standard Library Package Collection** delivering complete web application servers, React/Next.js-style RSC/SSR meta-framework tooling, FastAPI-style typed OpenAPI/GraphQL/gRPC/WebSocket routers, Django-style ORM/Migrations/Auth/Auto-Admin, Celery/Temporal-style durable background workers/cache/OTel, and Tauri/Electron-class Desktop Application Backend bridges.
- **NOTE**: Integrates seamlessly with [`$std::net`](../net/std-net-library.md), [`$std::http`](../net/std-http-client-library.md) (`Requests`/`HTTPX`/`urllib3`/`curl_cffi` client & `ASGITransport`/`WSGITransport` testing), [`$std::browser`](../net/std-browser-scraping-library.md) (`Playwright`/`Selenium` E2E verification), [`$std::db`](../db/std-db-library.md) (`Psycopg2/3`, `asyncpg`, `PyMySQL`, `mysqlclient`, `oracledb`, `pyodbc`), [`$std::sqlalchemy`](../db/std-db-sqlalchemy-library.md), [`$std::orm`](../db/std-db-orm-library.md) (`Peewee`/`Tortoise`/`Pony`/`SQLObject`), [`$std::nosql`](../db/std-db-nosql-library.md) (`PyMongo`/`MongoEngine`/`Redis`/`Cassandra`/`Neo4j`), [`$std::devtools::webui`](../devtools/std-devtools-webui-library.md), [`$std::devtools::gui`](../devtools/std-devtools-gui-library.md), [`$std::daemon`](../systems/std-daemon-library.md), [`$std::crypto`](../crypto/std-crypto-library.md) (7-file TLS 1.3, AEAD, JWT/EdDSA/ES256, Argon2id, PQ KEMs), [`$std::$file::json`](../file/std-file-json-jsonl-library.md), and [`$std::$file::binaryfmt`](../file/std-file-sqlite-hdf5-binary-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (round 2)**: Types are spelled in the conventions form: `str`, `u8..u64`, `f64`, `$void`, `Option[T]`, `Result[T, E]`, with the angle `$list<T>`/`$map<K, V>`/`json<T>` forms of this package retained (as in the sibling api/fullstack documents). Receivers use the dominant `&self`/`&mut self` form (gap `R2-A5-02`). **Execution classes**: everything that can wait (listening, accepting, body streaming, DI async factories, ACME, proxy forwarding, lifespan hooks) is `ASYNC` and returns `$handle[...]`; header/cookie/JSON accessors, limiter acquire/release, DI cached resolves and config constructors are `COMPUTE`. This package has no `SYNC-GATE` of its own; the only gates reached through it are the TLS key-material zeroization and the durability fence of certificate persistence, both owned by `$std::crypto` / `$std::fs`. All former `Result[T, string]` signatures are `Result[T, BackendError]`.

## Table of contents

1. Package manifest (`$pkg`), member collection & `$default` registration
2. Core HTTP/1.1–3 server, middleware pipeline, DI, listener and lifespan (`http`, `middleware`, `di`)
3. Server lifecycle state machine (`$stmac`)
4. Package-wide end-to-end worked examples
5. ACME automatic TLS, HTTP/2-3 configuration & adaptive load shedding
6. Typed error model, reverse proxy, static files & server limits
7. Thread-safety, ownership & complexity summary
8. Equivalent features in other standard libraries (migration tables)
9. Performance & platform notes
10. Testing & benchmark guidance
11. Export declarations (`$export`)

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION

```text
+-------------------------------------------------------------------------------------------------------------+
|  std-backend Package ($default Scope -> Core HTTP/DI + 5 Full-Stack, API, ORM, Worker & Desktop Specs)     |
|                                                                                                             |
|  [std-backend-library.md]                     Umbrella $pkg: "std-backend", HTTP/1.1-3 + TLS, Middleware,  |
|   │                                           DiContainer, $stmac: backend_server_lifecycle_fsm, $export    |
|   ├── std-backend-fullstack-library.md        ::fullstack (App Router, RSC Flight, $@ServerAction, ISR/PPR) |
|   ├── std-backend-api-library.md              ::api       (FastAPI Extractors, OpenAPI 3.1, GraphQL, gRPC)  |
|   ├── std-backend-orm-auth-library.md         ::orm/auth/admin (Django Models, QuerySet, Migrations, RBAC)  |
|   ├── std-backend-workers-library.md          ::workers   (TaskQueue/DAGs/DLQ, Cron, Cache/BM25, Test/OTel) |
|   └── std-backend-desktop-library.md          ::desktop   (Webview IPC, Capability ACL, Keyring, Updater)   |
+-------------------------------------------------------------------------------------------------------------+
```

## 1.1 Package File Collection Layout (`std-backend`)

| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-backend-library.md`](std-backend-library.md) | Umbrella (`$std::backend`), `http`, `middleware`, `di` | `$pkg: "std-backend"`, HTTP/1.1–3 + TLS 1.3 ALPN/SNI, composable `Middleware` stack (CORS/CSRF/CSP/Compression/RateLimit/CircuitBreaker), `DiContainer` (`Singleton`/`Scoped`/`Transient`), `$stmac: backend_server_lifecycle_fsm`, `$export`, 4 full-stack worked examples |
| **2** | [`std-backend-fullstack-library.md`](std-backend-fullstack-library.md) | `fullstack` | Next.js/React-class App & Pages File-System Router (`[slug]`, `[...catchAll]`, `(groups)`, `@slots`, `(.)intercept`), **React Server Components (`RSC` Flight Stream)**, **`$@ServerAction`** signed RPC boundary, `SSG` / `ISR` (`revalidate_tag`/`path`) / **Partial Prerendering (`PPR`)** / Streaming SSR, Edge Middleware, `cookies()`/`headers()`/`draft_mode()` |
| **3** | [`std-backend-api-library.md`](std-backend-api-library.md) | `api` | FastAPI-class `$@Get`/`$@Post`/`$@WebSocket`, `Path`/`Query`/`Header`/`JsonBody`/`Multipart`/`Depends` extractors, Pydantic-style `$@Schema` validator -> RFC 9457 `ProblemDetails`, zero-config **OpenAPI 3.1 + Swagger/ReDoc**, Radix Router, `BackgroundTasks`, GraphQL + `DataLoader` + WS Subscriptions, gRPC HTTP/2 + Reflection, `WsHub`, `SseStream`, HMAC Webhooks |
| **4** | [`std-backend-orm-auth-library.md`](std-backend-orm-auth-library.md) | `orm`, `auth`, `admin` | Django-class `$@Model` ORM (`PostgreSQL`/`MySQL`/`SQLite`), Async `QuerySet<M>` (`select_related`, `prefetch_related`, `annotate`, `F`, `Q`, keyset pagination, `SAVEPOINT`), AST `makemigrations`/`MigrationStep`, `Argon2id`/`JWT`/`OAuth2`/`OIDC` PKCE/Passkeys/Sessions/TOTP/**RBAC+ABAC**, `$@AdminModel` CRUD + Audit Log |
| **5** | [`std-backend-workers-library.md`](std-backend-workers-library.md) | `workers` | Celery/Temporal-style Durable `TaskQueue` (`DLQ`, backoff, `chain`/`group`/`chord` DAGs), `$stmac: workflow_execution_fsm`, Distributed-Lock Cron, Transactional Outbox/CDC, `SingleflightCache` + Bloom, BM25 Full-Text Search, Email Templates, Zero-Socket `BackendTestClient`, OpenTelemetry/Prometheus/K8s Probes |
| **6** | [`std-backend-desktop-library.md`](std-backend-desktop-library.md) | `desktop` | Tauri/Electron-class `$@DesktopCommand` Typed Webview <-> Native IPC Bridge, Scoped Capability ACL (`fs:scope`, `net:allowlist`), AppDirs + SQLite/SQLCipher + OS `KeychainVault`, CRDT Offline-First Sync, Managed Sidecars, Single-Instance + Deep-Link (`myapp://`) Router, Signed Ed25519 Auto-Updater (`desktop_updater_fsm`), Offload Workers |

## 1.2 Declarative `$pkg` Manifest & Prelude Registration

```vetra
$pkg: {
    $name: "std-backend",
    $version: "1.0.0",
    $edition: "2026",
    $scope: "$default",
    $authors: ["Core Language, Web Frameworks & Desktop Backend Group"],
    $license: "Apache-2.0",

    $workspace: {
        $members: [
            "std-backend-fullstack-library.md",
            "std-backend-api-library.md",
            "std-backend-orm-auth-library.md",
            "std-backend-workers-library.md",
            "std-backend-desktop-library.md"
        ]
    },

    $dependencies: {
        "std-net":            "$default",
        "std-crypto":         "$default",
        "std-io":             "$default",
        "std-fs":             "$default",
        "std-concurrency":    "$default",
        "std-routines":       "$default",
        "std-process":        "$default",   # signals, subprocess, affinity (../systems/std-process-library.md)
        "std-daemon":         "$default",
        "std-profiler":       "$default",
        "std-devtools":       "$default",
        "std-file-json":      "$default",
        "std-file-config":    "$default",
        "std-file-markup":    "$default",
        "std-file-binaryfmt": "$default"
    },

    $features: {
        "default":   ["http", "middleware", "di", "fullstack", "api", "orm", "auth", "admin", "workers", "desktop"],
        "edge_tiny": ["http", "middleware", "api", "fullstack_edge"],
        "desktop":   ["desktop", "orm_sqlite", "workers_local", "crypto"]
    }
}

at $env:$path::$default <- "std.backend" get .
at $env:$path::$default <- "std.backend.fullstack" get { "AppRouter", "RscFlightStream", "RevalidateTag", "PartialPrerender" }
at $env:$path::$default <- "std.backend.api" get { "ApiRouter", "ProblemDetails", "OpenApiBuilder", "GraphQlEngine", "GrpcRouter" }
at $env:$path::$default <- "std.backend.orm" get { "QuerySet", "MigrationRunner", "AdminSite" }
at $env:$path::$default <- "std.backend.auth" get { "JwtCodec", "PasswordHasher", "OidcClient", "RbacPolicy" }
at $env:$path::$default <- "std.backend.workers" get { "TaskQueue", "SingleflightCache", "BackendTestClient" }
at $env:$path::$default <- "std.backend.desktop" get { "DesktopApp", "CapabilityManifest", "KeychainVault", "AutoUpdater" }
```

---

# 2. CORE HTTP/1.1–3 SERVER, MIDDLEWARE PIPELINE & DI (`http`, `middleware`, `di`)

## 2.1 Unified HTTP/1.1, HTTP/2, HTTP/3 (`QUIC`) Request/Response & TLS Engine

```vetra
$enum: HttpMethod  { GET, POST, PUT, PATCH, DELETE, HEAD, OPTIONS, TRACE, CONNECT }
$enum: HttpVersion { Http11, Http2, Http3Quic }

$struct: TlsServerConfig {
    str cert_pem_path;
    str key_pem_path;
    $list<str> alpn_protocols; # ["h3", "h2", "http/1.1"]
    bool enable_0rtt_quic;
    bool enable_hot_cert_reload;
    Option[SSLContext] ssl_context;       # Python stdlib `ssl.SSLContext` bridge ($std::ssl)
    Option[OpenSslContext] openssl_ctx;   # `pyOpenSSL` SNI/OCSP/ALPN callback bridge ($std::openssl)
    Option[str] client_ca_pem_path;       # mutual TLS: verify client certificates against this CA bundle
    ClientAuth client_auth <- ClientAuth::None;
    bool ocsp_stapling <- true;           # staple a cached OCSP response (refreshed asynchronously)
    $list<str> min_version_and_ciphers;   # default: TLS 1.2+ AEAD suites only, TLS 1.3 preferred
}

$enum: ClientAuth { None, Request, Require }

$struct: HttpRequest {
    HttpMethod method;
    HttpVersion version;
    str path;
    str raw_query;
    $map<str, str> headers;
    $map<str, str> path_params;
    $buf[u8] body_bytes;
    str trace_id;
    Option[str] client_ip;

    $fn:"header"(&self, str name) -> Option[str];                       # COMPUTE: case-insensitive; repeated headers joined with ", " (except Set-Cookie)
    $fn:"header_all"(&self, str name) -> $list<str>;                    # COMPUTE: every occurrence in arrival order
    $fn:"cookie"(&self, str name) -> Option[str];                       # COMPUTE
    $fn:"json<T>"(&self) -> Result[T, BackendError];                    # COMPUTE over the buffered body (ERR_BACKEND_PROTOCOL_VIOLATION on malformed JSON is mapped to 400 by the router)
    $fn:"query_pairs"(&self) -> $list<(str, str)>;                      # COMPUTE: percent-decoded, order preserved, repeated keys kept
    $fn:"body_stream"(&mut self) -> BodyStream;                         # COMPUTE: switches to streaming mode; `body_bytes` stays empty
    $fn:"remote_addr"(&self) -> Option[SocketAddress];                  # COMPUTE: transport peer (not the X-Forwarded value)
    $fn:"is_upgrade"(&self, str protocol) -> bool;                      # COMPUTE: `Connection: upgrade` + `Upgrade: websocket|h2c`
    $fn:"extension<T>"(&self) -> Option[T];                             # COMPUTE: typed request-scoped state set by middleware (Express `req.locals`, Axum Extensions)
}

$struct: HttpResponse {
    u16 status_code;
    $map<str, str> headers;
    $buf[u8] body;

    $fn:"ok_json<T>"(T &payload) -> HttpResponse;
    $fn:"html"(str markup) -> HttpResponse;
    $fn:"text"(str plain) -> HttpResponse;
    $fn:"status"(u16 code, str body_str) -> HttpResponse;
    $fn:"redirect"(str location, u16 code) -> HttpResponse;
    $fn:"set_cookie"(&mut self, str name, str val, bool http_only, bool secure, str same_site) -> $void;
    $fn:"stream"(u16 code, BodyProducer producer) -> HttpResponse;       # chunked / HTTP/2 DATA streaming; `producer.next()` is ASYNC
    $fn:"with_trailer"(self, str name, str value) -> HttpResponse;       # HTTP trailers (gRPC status, checksums); HTTP/1.1 requires `TE: trailers`
    $fn:"informational"(u16 code, $map<str, str> headers) -> $void;      # 103 Early Hints / 100 Continue emitted before the final response
}

$class: "HttpServer" {
    $fn:"bind"(str addr_port) -> HttpServer;                                                    # COMPUTE: records the listener; the socket is opened by `serve`
    $fn:"with_tls"(self, TlsServerConfig tls) -> HttpServer;
    $fn:"with_http3_quic"(self, bool enabled) -> HttpServer;
    $fn:"layer"(self, Middleware mw) -> HttpServer;
    $fn:"with_graceful_shutdown"(self, u64 drain_timeout_ms) -> HttpServer;
    $fn:"with_limits"(self, ServerLimits limits) -> HttpServer;                                 # Section 6.2
    $fn:"with_listener"(self, ListenerConfig cfg) -> HttpServer;                                # Section 2.3
    $fn:"serve"(self, $fn(HttpRequest) -> HttpResponse root_handler) -> $handle[Result[$void, BackendError]];   # ASYNC: completes after drain
}
```

### Status codes and reason phrases

`HttpStatus` is a closed `$enum: HttpStatus : u16` with every code registered in RFC 9110 / 6585 / 7538 / 8297 (e.g. `Continue = 100`, `EarlyHints = 103`, `Ok = 200`, `NoContent = 204`, `PartialContent = 206`, `MovedPermanently = 301`, `NotModified = 304`, `PermanentRedirect = 308`, `BadRequest = 400`, `Unauthorized = 401`, `Forbidden = 403`, `NotFound = 404`, `MethodNotAllowed = 405`, `RequestTimeout = 408`, `Conflict = 409`, `Gone = 410`, `PreconditionFailed = 412`, `PayloadTooLarge = 413`, `UriTooLong = 414`, `UnsupportedMediaType = 415`, `RangeNotSatisfiable = 416`, `ExpectationFailed = 417`, `MisdirectedRequest = 421`, `UnprocessableContent = 422`, `TooEarly = 425`, `UpgradeRequired = 426`, `PreconditionRequired = 428`, `TooManyRequests = 429`, `RequestHeaderFieldsTooLarge = 431`, `InternalServerError = 500`, `NotImplemented = 501`, `BadGateway = 502`, `ServiceUnavailable = 503`, `GatewayTimeout = 504`, `HttpVersionNotSupported = 505`); `HttpResponse::status(code: u16, ...)` accepts any `u16` in `100..=599` and rejects other values with a panic in debug builds and `500` in release builds.

### HTTP/1.1 parsing rules (security-relevant, normative)

| Rule | Behaviour |
| :--- | :--- |
| Request smuggling | a request carrying both `Content-Length` and `Transfer-Encoding`, duplicate differing `Content-Length`, a non-`chunked`-final `Transfer-Encoding`, or whitespace before the header colon is rejected `400` and the connection closed (`ERR_BACKEND_PROTOCOL_VIOLATION`) |
| Header limits | `max_header_bytes` total, `max_headers` (default `100`) fields, obs-fold rejected; exceeding -> `431` (`ERR_BACKEND_HEADER_TOO_LARGE`) |
| Request target | origin-form, absolute-form, authority-form (`CONNECT`) and `*` (only `OPTIONS`); dot-segments and `%2e%2e` are normalised **before** routing; encoded `/` (`%2F`) is preserved inside a segment; NUL or raw control characters -> `400` |
| `Host` | exactly one `Host` (HTTP/1.1) or `:authority` (h2/h3) equal after normalisation; missing/duplicate -> `400`; `allowed_hosts` list mismatch -> `421` (`ERR_BACKEND_HOST_INVALID`) |
| `Expect: 100-continue` | the server sends `100 Continue` only after routing and `max_body_bytes` pre-check (via `Content-Length`); a body over the limit is refused with `413` **without** reading it |
| Pipelining | responses are written in request order; a handler error closes the connection after the error response |
| Trailers | accepted only with `chunked` and a declared `Trailer:` header; trailer fields forbidden by RFC 9110 5.6.1 (`Content-Length`, `Host`, ...) are dropped |

### HTTP/2 and HTTP/3 protections

| Attack | Mitigation (default) | Error |
| :--- | :--- | :--- |
| Rapid reset (CVE-2023-44487) | cap of `max_reset_streams_per_sec = 200` client-initiated `RST_STREAM`; excess -> `GOAWAY(ENHANCE_YOUR_CALM)` | `ERR_BACKEND_HTTP2_RESET_FLOOD` |
| CONTINUATION flood (CVE-2024-27983 class) | header block bytes bounded by `max_header_list_size` (default 64 KiB) across HEADERS+CONTINUATION frames | `ERR_BACKEND_HEADER_TOO_LARGE` |
| HPACK/QPACK bombs | dynamic table capped at `4096` (HPACK) / `16384` (QPACK) bytes; header list size accounted *after* decoding (`name+value+32` per RFC 9113 6.5.2) | `ERR_BACKEND_HEADER_TOO_LARGE` |
| Settings / PING / empty-frame floods | per-connection frame-rate budgets, `max_concurrent_streams = 256` | `ERR_BACKEND_PROTOCOL_VIOLATION` |
| Slow-read (Slowloris/RUDY) | `header_read_timeout_ms`, minimum body rate `min_body_rate_bps` (default `1024`) | `ERR_BACKEND_REQUEST_TIMEOUT` |
| QUIC amplification / replay | address validation (Retry) on cold clients; 0-RTT only for idempotent methods when `enable_0rtt_quic` | `TooEarly (425)` |

## 2.2 Composable Middleware Stack & Dependency Injection (`DiContainer`)

```vetra
$enum: CompressionAlg { Zstd, Brotli, Gzip }
$enum: DiLifetime     { Singleton, ScopedPerRequest, Transient }

$struct: CorsPolicy {
    $list<str> allow_origins;
    $list<HttpMethod> allow_methods;
    $list<str> allow_headers;
    bool allow_credentials;
    u32 max_age_secs;
    $list<str> expose_headers;
    bool allow_private_network <- false;     # Access-Control-Allow-Private-Network
}

$class: "Middleware" {
    $fn:"cors"(CorsPolicy policy) -> Middleware;
    $fn:"csrf_double_submit"(str cookie_name, str header_name) -> Middleware;
    $fn:"security_headers"(str csp_policy, bool hsts_preload) -> Middleware;
    $fn:"compression"($list<CompressionAlg> priority_order, u32 min_bytes) -> Middleware;
    $fn:"rate_limit_token_bucket"(u32 max_tokens, f64 refill_per_sec) -> Middleware;
    $fn:"circuit_breaker"(u32 failure_threshold, u64 open_window_ms) -> Middleware;
    $fn:"request_timeout"(u64 timeout_ms) -> Middleware;
    $fn:"otel_access_log"(bool log_headers) -> Middleware;
    $fn:"request_id"(str header_name, bool trust_incoming) -> Middleware;                      # sets/propagates `X-Request-Id`, stored as `HttpRequest.trace_id`
    $fn:"trace_context"() -> Middleware;                                                       # W3C `traceparent`/`tracestate` extract + inject
    $fn:"body_limit"(u64 max_bytes) -> Middleware;                                             # per-route override of ServerLimits.max_body_bytes
    $fn:"decompress_request"(u64 max_ratio, u64 max_output_bytes) -> Middleware;               # `Content-Encoding: gzip|br|zstd`; zip-bomb guard
    $fn:"trusted_proxies"($list<str> cidrs, ForwardedMode mode) -> Middleware;                 # RFC 7239 `Forwarded` / `X-Forwarded-*` / PROXY protocol v1/v2
    $fn:"catch_panic"() -> Middleware;                                                         # $recover at the request boundary: panic -> 500 ProblemDetails, connection stays usable
    $fn:"normalize_path"(TrailingSlash policy) -> Middleware;                                  # redirect / strip / append trailing slash
    $fn:"static_files"(str url_prefix, str root_dir, StaticOptions opts) -> Middleware;        # see Section 6.2
    $fn:"health"(str live_path, str ready_path, str startup_path) -> Middleware;               # k8s probes; checks registered by DiContainer `HealthCheck` providers
    $fn:"from_fn"($fn(HttpRequest, Next) -> $handle[HttpResponse] f) -> Middleware;            # custom async middleware (Express `use`, Axum `from_fn`)
}

$enum: ForwardedMode { Rfc7239, XForwarded, ProxyProtocol, Auto }
$enum: TrailingSlash { Strip, Append, Redirect }
$struct: StaticOptions {
    bool precompressed <- true; bool index_html <- true; u32 cache_max_age_secs <- 3600; bool immutable_fingerprinted <- true; bool follow_symlinks <- false;
    bool etag_strong <- true; bool last_modified <- true; $map<str, str> mime_overrides; bool directory_listing <- false;
}

$struct: Next { $fn:"run"(self, HttpRequest req) -> $handle[HttpResponse]; }                   # the rest of the chain: ASYNC, call at most once

$class: "DiContainer" {
    $fn:"new"() -> DiContainer;
    $fn:"register<T>"(&mut self, DiLifetime lifetime, $fn(&DiContainer) -> T factory) -> $void;
    $fn:"register_async<T>"(&mut self, DiLifetime lifetime, $fn(&DiContainer) -> $handle[Result[T, BackendError]] factory) -> $void;   # async factories (pool open, config fetch)
    $fn:"register_named<T>"(&mut self, str key, DiLifetime lifetime, $fn(&DiContainer) -> T factory) -> $void;
    $fn:"override_for_test<T>"(&mut self, T mock_instance) -> $void;
    $fn:"resolve<T>"(&self) -> Result[T, BackendError];                                         # COMPUTE for cached/sync providers
    $fn:"resolve_async<T>"(&self) -> $handle[Result[T, BackendError]];                          # ASYNC for async factories
    $fn:"resolve_all<T>"(&self) -> $list<T>;                                                    # multi-binding (every provider of T, registration order)
    $fn:"verify_acyclic"(&self) -> Result[$void, BackendError];
    $fn:"verify_lifetimes"(&self) -> Result[$void, BackendError];                               # captive-dependency check (Singleton -> Scoped is illegal)
    $fn:"begin_scope"(&self) -> DiScope;                                                        # one scope per request; `Drop` runs scoped disposers in reverse creation order
}
```

- **Middleware model**: onion order. `HttpServer::layer` calls are applied outermost-first (the first `layer` sees the request first and the response last). A middleware that short-circuits (returns without calling `Next::run`) skips every inner layer; calling `Next::run` twice is an error (`ERR_BACKEND_LIFECYCLE_HOOK_FAILED`). All middleware runs as `$routine`-scheduled async code; per-layer overhead is `O(1)` and allocation-free for the built-ins (state lives in a request-arena in `$tier2_dram`).
- **Recommended order** (outer -> inner): `catch_panic`, `trusted_proxies`, `request_id`, `trace_context`, `otel_access_log`, `request_timeout`, `rate_limit_token_bucket`, `security_headers`, `cors`, `compression`, `decompress_request`, `body_limit`, `csrf_double_submit`, `normalize_path`, `static_files`, router. CORS must precede auth so preflight `OPTIONS` never needs credentials; compression must be outside any layer that sets `ETag` from the body hash only if the ETag is recomputed (weak ETag `W/` is emitted for compressed variants).
- **CORS rules** (Fetch standard): `Vary: Origin` is always added when the response depends on `Origin`; `allow_credentials` with `allow_origins = ["*"]` is rejected at construction (`ERR_BACKEND_CONFIG_INVALID`); preflight (`OPTIONS` + `Access-Control-Request-Method`) is answered by the middleware and never reaches the router; `max_age_secs` is capped at `7200` for Chromium and `86400` for Firefox.
- **DI lifetimes**: `Singleton` (one instance for the process, created lazily and thread-safely, disposed in reverse creation order at shutdown), `ScopedPerRequest` (one per `DiScope`), `Transient` (new per resolve). A `Singleton` that depends on a `ScopedPerRequest` provider is a *captive dependency* and fails `verify_lifetimes` (`ERR_BACKEND_DI_CAPTIVE_DEPENDENCY`) at startup. Disposal is `$drop`; asynchronous disposal (`close().await`) runs through the drain phase.

## 2.3 Listener, socket and process-level configuration

```vetra
$struct: ListenerConfig {
    SocketAddress addr;                      # tcp://, unix:// (UDS), or an inherited socket-activation fd name
    u32 backlog <- 4096;                     # listen(2) backlog (clamped to net.core.somaxconn)
    bool reuse_port <- false;                # SO_REUSEPORT: one acceptor per core, kernel load-balances
    bool tcp_fastopen <- true;               # TCP_FASTOPEN queue length 256
    bool tcp_nodelay <- true;
    bool keepalive <- true;
    u32 keepalive_idle_s <- 60;
    Option[str] socket_activation_name;      # LISTEN_FDNAMES entry, see `$std::daemon::listen_fds` (std-daemon-library.md 3.2)
    Option[u32] unix_mode;                   # chmod for unix:// listeners (default 0o660)
    bool defer_accept <- true;               # TCP_DEFER_ACCEPT: wake only when data is ready
}
```

- Acceptors are `$micro_routine`s pinned by `reuse_port` to the `$tc` worker affinity of their core ([`std-process-library.md`](../systems/std-process-library.md) Section 4); each accepted connection becomes one `$routine` owning its buffers. Connection state is `O(1)` per idle HTTP/2 stream.
- `bind` failure maps to `ERR_BACKEND_BIND_FAILED` (`EADDRINUSE`, `EACCES`, `EADDRNOTAVAIL`); a privileged port (`< 1024`) under an unprivileged user requires `CAP_NET_BIND_SERVICE` or socket activation (the daemon library drops privileges *after* binding, Section 4 there).

## 2.4 Lifespan hooks, configuration and graceful lifecycle

```vetra
$class: "Lifespan" {
    $fn:"on_startup"(&mut self, str name, $fn() -> $handle[Result[$void, BackendError]] hook) -> $void;    # ASGI lifespan.startup / Spring SmartLifecycle.start
    $fn:"on_shutdown"(&mut self, str name, $fn() -> $handle[Result[$void, BackendError]] hook) -> $void;   # reverse registration order; each bounded by `hook_timeout_ms`
    $fn:"hook_timeout_ms"(&mut self, u64 ms) -> $void;
}

$struct: AppConfig {
    str profile <- "default";                  # `VETRA_PROFILE` (Spring `spring.profiles.active`, Django settings module)
    $map<str, str> values;                     # layered: defaults < config file (`$std::file` TOML/YAML) < `.env` < environment < CLI flags
}

$fn:"load_config"(str base_path, str profile) -> $handle[Result[AppConfig, BackendError]];                     # ASYNC (reads files); layering mirrors std-devtools-cli-library.md `ConfigLayers`
```

- Startup order: `load_config` -> `DiContainer::verify_acyclic` + `verify_lifetimes` -> `on_startup` hooks (registration order; first failure aborts, remaining hooks are skipped and shutdown hooks of the already-started ones run) -> migrations check (the FSM `booting` guard) -> bind listeners -> `Ready` (to the service manager through `$std::daemon::SystemdNotifier` if present).
- Shutdown order: stop accepting -> `GOAWAY` on h2/h3 -> wait for in-flight (bounded by `drain_timeout_ms`) -> `on_shutdown` hooks -> close pools -> flush telemetry. See the FSM in Section 3 and the drain pipeline in [`std-daemon-library.md`](../systems/std-daemon-library.md) Section 6.

---

# 3. SERVER LIFECYCLE STATE MACHINE (`$stmac`) & UNIFIED `$export`

- **CRITICAL INVARIANT**: Every individual state inside `$stmac` MUST strictly be declared as an individual `$struct: $state_*`.

```vetra
$struct: $state_srv_booting    { $id: 0; u32 di_providers_verified; bool migrations_checked; }
$struct: $state_srv_listening  { $id: 1; str bind_addr; u64 active_conns; bool http3_enabled; }
$struct: $state_srv_degraded   { $id: 2; str circuit_name; f64 error_rate_pct; }
$struct: $state_srv_draining   { $id: 3; u64 inflight_requests; u64 deadline_remaining_ms; }
$struct: $state_srv_stopped    { $id: 4; i32 exit_code; u64 total_requests_served; }
$struct: $state_srv_tls_acme_renewing { $id: 5; str domain_san; u64 cert_expiry_unix; bool alpn01_challenge_active; }
$struct: $state_srv_overload_shedding { $id: 6; f64 ewma_latency_ms; u32 concurrency_limit; u64 shed_requests_total; }

$stmac: ($name <- "backend_server_lifecycle_fsm"; $model <- "deterministic-finite-automaton") {
    $current_state: &$state_srv_booting;

    $transition: ($from <- &$state_srv_booting, $to <- &$state_srv_listening, $guard <- (migrations_checked == true)) {
        $current_state <- &$state_srv_listening;
    }
    $transition: ($from <- &$state_srv_listening, $to <- &$state_srv_degraded, $guard <- (circuit_tripped == true)) {
        $current_state <- &$state_srv_degraded;
    }
    $transition: ($from <- &$state_srv_degraded, $to <- &$state_srv_listening, $guard <- (error_rate_pct < 1.0)) {
        $current_state <- &$state_srv_listening;
    }
    $transition: ($from <- &$state_srv_listening, $to <- &$state_srv_tls_acme_renewing, $guard <- (cert_renewal_window_open == true)) {
        $current_state <- &$state_srv_tls_acme_renewing;
    }
    $transition: ($from <- &$state_srv_tls_acme_renewing, $to <- &$state_srv_listening, $guard <- (cert_hot_swapped == true || acme_failed_keep_old == true)) {
        $current_state <- &$state_srv_listening;
    }
    $transition: ($from <- &$state_srv_listening, $to <- &$state_srv_overload_shedding, $guard <- (ewma_latency_ms > latency_slo_ms)) {
        $current_state <- &$state_srv_overload_shedding;
    }
    $transition: ($from <- &$state_srv_overload_shedding, $to <- &$state_srv_listening, $guard <- (ewma_latency_ms <= 0.8 * latency_slo_ms)) {
        $current_state <- &$state_srv_listening;
    }
    $transition: ($from <- &$state_srv_listening, $to <- &$state_srv_draining, $guard <- (sigterm_or_shutdown == true)) {
        $current_state <- &$state_srv_draining;
    }
    $transition: ($from <- &$state_srv_degraded, $to <- &$state_srv_draining, $guard <- (sigterm_or_shutdown == true)) {
        $current_state <- &$state_srv_draining;
    }
    $transition: ($from <- &$state_srv_overload_shedding, $to <- &$state_srv_draining, $guard <- (sigterm_or_shutdown == true)) {
        $current_state <- &$state_srv_draining;
    }
    $transition: ($from <- &$state_srv_draining, $to <- &$state_srv_stopped, $guard <- (inflight_requests == 0u || drain_timeout == true)) {
        $current_state <- &$state_srv_stopped;
    }
}
```

- The two additional states (`tls_acme_renewing`, `overload_shedding`) were previously exported but not wired into the machine. `acme_failed_keep_old` returns to `listening` with the old certificate and raises `ERR_BACKEND_ACME_FAILED` as a diagnostic, never taking the server down; the renewal retries on the schedule of Section 5.1. `overload_shedding` uses hysteresis (`0.8 * latency_slo_ms`) to avoid flapping.

The authoritative export manifest of the package umbrella is the single block in Section 11.

---

# 4. PACKAGE-WIDE END-TO-END WORKED EXAMPLES

## 4.1 Example 1 — Next.js-Style App Router + Server Action + On-Demand ISR Revalidation
```vetra
at $env:$path::$default <- "std.backend.fullstack" get .

$@ServerAction
$async $fn:"publish_article"(str slug, str markdown_body) -> Result[$void, BackendError] {
    await save_article_to_db(slug, markdown_body)?;
    RevalidateTag::purge("articles-list");
    RevalidateTag::purge_path(format("/blog/{}", slug));
    $ret Ok(());
}
```

## 4.2 Example 2 — FastAPI-Style Typed Extractor + Schema Validation + OpenAPI 3.1
```vetra
at $env:$path::$default <- "std.backend.api" get .

$@Schema
$struct: CreateOrderReq {
    $@Field(min_len <- 3, max_len <- 40) str sku;
    $@Field(ge <- 1, le <- 1000) u32 quantity;
}

$@Post(path <- "/orders", status <- 201, tags <- ["Orders"])
$async $fn:"create_order"(JsonBody<CreateOrderReq> payload, Depends<OrderService> svc) -> Result[HttpResponse, ProblemDetails] {
    $ret Ok(HttpResponse::ok_json(&(await svc.place_order(&payload.data))?));
}
```

## 4.3 Example 3 — Django-Style Async ORM `select_related` Query + Migration + RBAC
```vetra
at $env:$path::$default <- "std.backend.orm" get .

$@Model(table <- "invoices")
$struct: Invoice {
    $@PrimaryKey u64 id;
    $@ForeignKey(target <- "Account", on_delete <- CASCADE) u64 account_id;
    i64 amount_cents;
    str status;
}

$async $fn:"overdue_invoices"() -> Result[$list<Invoice>, OrmError] {
    $var: $list<Invoice> overdue <- await Invoice::objects()
        .filter(Q::eq("status", "OVERDUE") & Q::gt("amount_cents", 0))
        .select_related(["account"])
        .order_by("-id")
        .limit(50u)
        .fetch_all()?;
    $ret Ok(overdue);
}
```

## 4.4 Example 4 — Desktop Tauri-Style Scoped `$@DesktopCommand` + Encrypted SQLite + Keyring
```vetra
at $env:$path::$default <- "std.backend.desktop" get .

$@DesktopCommand(capability <- "vault:read")
$async $fn:"unlock_workspace_secret"(str key_name, KeychainVault &vault) -> Result[str, DesktopError] {
    $ret await vault.get_secret("com.registrar.studio", key_name);
}
```

## 4.5 Example 5 — Full server: layers, DI, lifespan, health, TLS+HTTP/3, graceful drain
```vetra
at $env:$path::$default <- "std.backend" get { "HttpServer", "Middleware", "DiContainer", "DiLifetime", "TlsServerConfig", "ServerLimits", "Lifespan", "ForwardedMode", "CorsPolicy", "BackendError", "HttpMethod" }

$async $fn:"main_server"() -> Result[$void, BackendError] {
    $var: AppConfig cfg <- await load_config("/etc/shop/config", "prod")?;

    $var: DiContainer di <- DiContainer::new();
    di.register_async<PgPool>(DiLifetime::Singleton, ($fn(&DiContainer c) -> $handle[Result[PgPool, BackendError]] { $ret open_pool(cfg.values["db_url"]); }));
    di.register<OrderService>(DiLifetime::ScopedPerRequest, ($fn(&DiContainer c) -> OrderService { $ret OrderService::new(c.resolve<PgPool>().unwrap()); }));
    di.verify_acyclic()?;
    di.verify_lifetimes()?;

    $var: Lifespan life <- Lifespan::new();
    life.on_startup("warm-cache", ($fn() -> $handle[Result[$void, BackendError]] { $ret warm_catalog_cache(); }));
    life.on_shutdown("flush-metrics", ($fn() -> $handle[Result[$void, BackendError]] { $ret flush_metrics(); }));

    $var: HttpServer server <- HttpServer::bind("0.0.0.0:443")
        .with_tls(TlsServerConfig {
            cert_pem_path: "/etc/shop/tls/fullchain.pem", key_pem_path: "/etc/shop/tls/privkey.pem",
            alpn_protocols: ["h3", "h2", "http/1.1"], enable_0rtt_quic: false, enable_hot_cert_reload: true,
            ssl_context: None, openssl_ctx: None, client_ca_pem_path: None, client_auth: ClientAuth::None,
            ocsp_stapling: true, min_version_and_ciphers: [] })
        .with_http3_quic(true)
        .with_limits(ServerLimits { max_body_bytes: 2u64 * 1048576u64, ..ServerLimits::default() })
        .layer(Middleware::catch_panic())
        .layer(Middleware::trusted_proxies(["10.0.0.0/8"], ForwardedMode::Auto))
        .layer(Middleware::request_id("x-request-id", true))
        .layer(Middleware::trace_context())
        .layer(Middleware::request_timeout(15000u))
        .layer(Middleware::rate_limit_token_bucket(200u, 100.0))
        .layer(Middleware::security_headers("default-src 'self'", true))
        .layer(Middleware::cors(CorsPolicy { allow_origins: ["https://shop.example"], allow_methods: [HttpMethod::GET, HttpMethod::POST],
                                             allow_headers: ["content-type"], allow_credentials: true, max_age_secs: 600u,
                                             expose_headers: [], allow_private_network: false }))
        .layer(Middleware::compression([CompressionAlg::Zstd, CompressionAlg::Brotli, CompressionAlg::Gzip], 1024u))
        .layer(Middleware::health("/livez", "/readyz", "/startupz"))
        .with_graceful_shutdown(20000u);
    $ret await server.serve(shop_router(di));
}
```

---

# 5. ACME AUTOMATIC TLS RENEWAL, ADAPTIVE LOAD SHEDDING & ZERO-COPY `sendfile` PIPELINE (`$std::backend::http`)

## 5.1 Automated RFC 8555 ACME TLS Provisioning & Little's Law Adaptive Concurrency Limiters
- **Zero-Downtime ACME TLS-ALPN-01 / HTTP-01 (`$state_srv_tls_acme_renewing`)**: Automatically negotiates and hot-swaps X.509/Ed25519 certificates in `$tier0_cache` without dropping active HTTP/2 or HTTP/3 QUIC streams.
- **Gradient2 / Little's Law Adaptive Load Shedding (`$state_srv_overload_shedding`)**: Monitors smoothed RTT queuing delay `L = λ·W` and sheds excess low-priority requests with `503 Service Unavailable` + `Retry-After` before thread/routine queues saturate.

```vetra
$struct: Http2FlowControlConfig {
    u32 initial_stream_window_bytes <- 1048576u;
    u32 initial_conn_window_bytes   <- 16777216u;
    u32 max_concurrent_streams      <- 256u;
    bool enable_adaptive_window     <- true;
    u32 max_frame_size              <- 16384u;       # SETTINGS_MAX_FRAME_SIZE (RFC 9113: 2^14 .. 2^24-1)
    u32 max_header_list_size        <- 65536u;       # SETTINGS_MAX_HEADER_LIST_SIZE
    u32 max_reset_streams_per_sec   <- 200u;         # rapid-reset guard
    bool enable_connect_protocol    <- false;        # RFC 8441 extended CONNECT (WebSocket over h2)
}

$struct: Http3Config {
    u32 qpack_max_table_capacity <- 16384u;
    u32 qpack_blocked_streams    <- 16u;
    u64 max_idle_timeout_ms      <- 30000u;
    bool enable_datagrams        <- false;            # RFC 9297 HTTP Datagrams (WebTransport)
    bool enable_webtransport     <- false;
}

# State structs `$state_srv_tls_acme_renewing` and `$state_srv_overload_shedding` are declared in Section 3.
```

### 5.1.1 ACME client (`$std::backend::http::acme`)

```vetra
$enum: AcmeChallenge { Http01, TlsAlpn01, Dns01 }
$enum: AcmeKeyType   { EcdsaP256, EcdsaP384, Rsa2048, Rsa3072, Ed25519 }

$struct: AcmeConfig {
    str directory_url <- "https://acme-v02.api.letsencrypt.org/directory";
    $list<str> domains;                                   # SAN list; wildcard names require Dns01
    $list<str> contact_emails;
    AcmeChallenge challenge <- AcmeChallenge::TlsAlpn01;
    AcmeKeyType key_type <- AcmeKeyType::EcdsaP256;
    Option[AcmeExternalAccount] eab;                      # External Account Binding (RFC 8555 7.3.4) for commercial CAs
    u32 renew_before_expiry_days <- 30;
    bool use_renewal_info <- true;                        # ARI (RFC 9773): CA-suggested renewal window
    str account_key_path;                                 # ACME account key (persisted, mode 0600)
    str cert_store_dir;                                   # fullchain.pem / privkey.pem atomic writes
}

$struct: AcmeExternalAccount { str kid; $buf[u8] hmac_key; }

$class: "AcmeClient" {
    $fn:"new"(AcmeConfig cfg) -> Result[AcmeClient, BackendError];                                     # COMPUTE
    $fn:"ensure_certificate"(&mut self) -> $handle[Result[CertBundle, BackendError]];                  # ASYNC: new-account (idempotent), new-order, authorizations, challenge, finalize (CSR), download chain
    $fn:"renewal_due"(&self) -> $handle[Result[Option[u64], BackendError]];                            # ASYNC: unix time at which to renew (ARI window or expiry - renew_before_expiry_days)
    $fn:"revoke"(&mut self, CertBundle cert, u8 reason_code) -> $handle[Result[$void, BackendError]];  # ASYNC: RFC 8555 7.6
    $fn:"challenge_responder"(&self) -> AcmeResponder;                                                 # plugs into HttpServer: serves /.well-known/acme-challenge/<token> or the acme-tls/1 ALPN cert
}
```

- Flow: JWS over `POST-as-GET` with `Replay-Nonce`; `badNonce` retried once; rate-limit responses (`urn:ietf:params:acme:error:rateLimited`) honour `Retry-After`; the CA's order of operations is followed exactly (`pending -> ready -> processing -> valid`) with bounded polling (`1s` doubling to `30s`, total `10 min`) -> `ERR_BACKEND_ACME_FAILED` / `ERR_BACKEND_ACME_CHALLENGE_FAILED`.
- The new certificate is validated (chain to a trusted root, SAN set equals `domains`, key matches the CSR) and written atomically (`$std::fs::atomic_write`, directory fsync) before `TlsServerConfig` hot reload swaps it; in-flight connections keep the old session keys. Private keys live only in `$tier0_cache`-pinned secret pages (non-swappable, zeroised on drop by the constant-time zeroization gate).
- DNS-01 uses a pluggable `DnsProvider` trait (`set_txt(name, value)`, `clear_txt(name)`), both `ASYNC`; propagation wait is bounded (`dns_propagation_timeout_ms`, default `120000`).

### 5.1.2 Adaptive concurrency limiter (Gradient2)

```vetra
$struct: LimiterConfig {
    u32 initial_limit <- 20u;
    u32 min_limit     <- 4u;
    u32 max_limit     <- 4096u;
    f64 smoothing     <- 0.2;           # EWMA weight for the limit update
    u32 rtt_tolerance_x100 <- 150;      # tolerated queueing: rtt_current / rtt_noload up to 1.5 before the gradient < 1
    u64 long_window_samples <- 600;     # window for the no-load RTT estimate
}

$class: "AdaptiveLimiter" {
    $fn:"new"(LimiterConfig cfg) -> AdaptiveLimiter;
    $fn:"acquire"(&self, Priority prio) -> Result[LimiterPermit, BackendError];     # COMPUTE: atomic counter vs limit; Err(ERR_BACKEND_OVERLOADED(retry_after_ms)) when full for this priority
    $fn:"release"(&self, LimiterPermit permit, u64 rtt_us, bool dropped) -> $void;  # COMPUTE: feeds the estimator
    $fn:"limit"(&self) -> u32;                                                       # COMPUTE: current concurrency limit
}

$enum: Priority { Critical, High, Normal, Low, Background }
```

- Update rule (Netflix concurrency-limits Gradient2): `gradient = clamp(tolerance * rtt_noload / rtt_current, 0.5, 1.0)`; `new_limit = limit * gradient + queue_size` with `queue_size = sqrt(limit)`; `limit <- (1 - smoothing) * limit + smoothing * new_limit`. A `dropped` sample (timeout) halves the limit multiplicatively (AIMD fallback).
- Shedding order: `Background` first at `limit * 0.6`, `Low` at `0.8`, `Normal` at `0.95`, `High`/`Critical` at `1.0` (critical health probes are never shed); the response is `503` with `Retry-After: ceil(ewma_latency_ms / 1000)` and `ERR_BACKEND_OVERLOADED(retry_after_ms)`.

```vetra
$fn: "execute_http_middleware_pipeline"(HttpRequest req, $fn(HttpRequest) -> HttpResponse handler) -> HttpResponse {
    # Request-scoped state is allocated from the per-connection arena in $tier2_dram.
    $pl: ($name <- "http_request_pipeline"; $pipelining <- "serial"; $parallelism <- "SISE") {
        $stage: "verify_tls_alpn_and_rate_limit" {
            # Token-bucket rate limit + W3C traceparent extraction
        }
        $stage: "dispatch_di_scoped_handler" {
            # Resolve scoped DiContainer dependencies and invoke route handler
        }
    }
    $ret handler(req);
}
```

---

# 6. TYPED ERROR MODEL, REVERSE PROXY & ZERO-COPY SENDFILE (`$std::backend::http`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `BackendError` -> `@error_band("E10380..E10409")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 6.1 Typed `BackendError` Enum & Helpers

```vetra
@error_band("E10380..E10409")
$enum: BackendError : uint16 {
    ERR_BACKEND_BIND_FAILED(str),            # 10380: port in use (EADDRINUSE) or permission denied (EACCES) (legacy ErrBindFailed)
    ERR_BACKEND_TLS_CONFIG_INVALID(str),     # 10381: invalid PEM cert/key, expired cert, or ALPN mismatch (legacy ErrTlsConfigInvalid)
    ERR_BACKEND_HEADER_TOO_LARGE = 10382,    # request headers exceeded max_header_bytes / max_header_list_size (HTTP 431)
    ERR_BACKEND_BODY_TOO_LARGE = 10383,      # payload exceeded max_body_bytes (HTTP 413)
    ERR_BACKEND_REQUEST_TIMEOUT = 10384,     # handler or client read exceeded deadline (HTTP 408/504)
    ERR_BACKEND_CIRCUIT_OPEN(str),           # 10385: circuit breaker open for upstream/dependency (HTTP 503)
    ERR_BACKEND_RATE_LIMITED(u64),           # 10386: token bucket exhausted; carries retry_after_ms (HTTP 429)
    ERR_BACKEND_DI_CYCLE_DETECTED(str),      # 10387: DiContainer::verify_acyclic() found dependency cycle
    ERR_BACKEND_DI_MISSING_PROVIDER(str),    # 10388: requested type T not registered in DiContainer
    ERR_BACKEND_UPSTREAM_UNREACHABLE(str),   # 10389: ReverseProxyUpstream connection refused/reset (HTTP 502)
    ERR_BACKEND_DRAIN_TIMEOUT = 10390,       # graceful shutdown exceeded drain_timeout_ms
    ERR_BACKEND_DI_CAPTIVE_DEPENDENCY(str),  # 10391: Singleton depends on ScopedPerRequest (verify_lifetimes)
    ERR_BACKEND_ACME_FAILED(str),            # 10392: ACME order/account/finalize failure (carries the problem `type`)
    ERR_BACKEND_ACME_CHALLENGE_FAILED = 10393, # authorization invalid after challenge
    ERR_BACKEND_PROTOCOL_VIOLATION(str),     # 10394: smuggling vector, malformed framing, bad JSON/HPACK (HTTP 400)
    ERR_BACKEND_HTTP2_RESET_FLOOD = 10395,   # rapid-reset / frame-flood guard tripped (GOAWAY)
    ERR_BACKEND_OVERLOADED(u64),             # 10396: adaptive limiter shed this request; carries retry_after_ms (HTTP 503)
    ERR_BACKEND_PATH_TRAVERSAL = 10397,      # resolved path escaped the served root (HTTP 403)
    ERR_BACKEND_RANGE_NOT_SATISFIABLE = 10398, # unsatisfiable Range (HTTP 416)
    ERR_BACKEND_UNSUPPORTED_MEDIA_TYPE = 10399, # request Content-Type/Content-Encoding not accepted (HTTP 415)
    ERR_BACKEND_PROXY_LOOP = 10400,          # Via/X-Forwarded loop or hop budget (`Max-Forwards`) exhausted (HTTP 508)
    ERR_BACKEND_HOST_INVALID = 10401,        # missing/duplicate/unlisted Host (HTTP 400/421)
    ERR_BACKEND_CONFIG_INVALID(str),         # 10402: ServerLimits/CorsPolicy/AcmeConfig/AppConfig invalid at construction
    ERR_BACKEND_LIFECYCLE_HOOK_FAILED(str),  # 10403: startup/shutdown hook failed, or Next::run called twice
    ERR_BACKEND_CANCELLED = 10404,           # handle dropped / CancelToken fired
    ERR_BACKEND_DECOMPRESSION_LIMIT = 10405, # request body expanded beyond max_ratio / max_output_bytes
    ERR_BACKEND_CLIENT_DISCONNECTED = 10406, # peer closed while a response was being produced (HTTP 499 in logs only)
    ERR_BACKEND_UNSUPPORTED_VERSION = 10407, # HTTP version / protocol not enabled or negotiated (HTTP 505)
    ERR_BACKEND_IO_ERRNO(i32),               # 10408: any other errno (payload)
    ERR_BACKEND_INTERNAL = 10409             # invariant violation; always HTTP 500 and logged with a backtrace
}

$fn:"backend_error_message"(BackendError err) -> str;
$fn:"backend_error_http_status"(BackendError err) -> u16;
$fn:"backend_error_to_problem"(BackendError err, str instance) -> ProblemDetails;     # RFC 9457 mapping, `type` = "https://vetra.dev/errors/E10xxx"
```

| Variant | HTTP status | Connection |
| :--- | :-: | :--- |
| `ERR_BACKEND_BODY_TOO_LARGE` | 413 | closed after response when the body was not drained |
| `ERR_BACKEND_HEADER_TOO_LARGE` | 431 | closed |
| `ERR_BACKEND_REQUEST_TIMEOUT` | 408 (read) / 504 (handler/upstream) | closed for 408 |
| `ERR_BACKEND_RATE_LIMITED(ms)` | 429 + `Retry-After` | kept |
| `ERR_BACKEND_OVERLOADED(ms)` / `ERR_BACKEND_CIRCUIT_OPEN` | 503 + `Retry-After` | kept |
| `ERR_BACKEND_UPSTREAM_UNREACHABLE` | 502 | kept |
| `ERR_BACKEND_PROTOCOL_VIOLATION` / `ERR_BACKEND_HOST_INVALID` | 400 / 421 | closed |
| `ERR_BACKEND_PATH_TRAVERSAL` | 403 | kept |
| `ERR_BACKEND_RANGE_NOT_SATISFIABLE` | 416 + `Content-Range: bytes */len` | kept |
| `ERR_BACKEND_UNSUPPORTED_MEDIA_TYPE` | 415 | kept |
| `ERR_BACKEND_PROXY_LOOP` | 508 | kept |
| `ERR_BACKEND_UNSUPPORTED_VERSION` | 505 | closed |
| `ERR_BACKEND_INTERNAL`, others at request time | 500 | kept |

Legacy `ErrXxx(..)` spellings remain accepted aliases for one migration cycle.

## 6.2 Reverse Proxy, Zero-Copy `sendfile`, Static Files & Server Limits APIs

```vetra
$struct: ServerLimits {
    u32 max_header_bytes <- 32768u;
    u64 max_body_bytes   <- 10485760u; # 10 MiB default
    u64 keepalive_idle_ms <- 60000u;
    u64 header_read_timeout_ms <- 5000u;
    u32 max_connections <- 100000u;
    u32 max_headers <- 100u;
    u64 min_body_rate_bps <- 1024u;
    u64 write_timeout_ms <- 30000u;
    u64 max_requests_per_connection <- 10000u;     # HTTP/1.1 keep-alive recycle
}

$enum: LbPolicy { RoundRobin, LeastConnections, PowerOfTwoChoices, ConsistentHash, Random, Weighted }

$struct: UpstreamTarget { str url; u32 weight <- 1; bool backup <- false; }

$class: "ReverseProxyUpstream" {
    $fn:"new"(str upstream_base_url, u64 timeout_ms) -> Result[ReverseProxyUpstream, BackendError];
    $fn:"forward"(&ReverseProxyUpstream self, HttpRequest req) -> $handle[Result[HttpResponse, BackendError]];          # ASYNC
    $fn:"with_health_check"(&mut ReverseProxyUpstream self, str path, u64 interval_ms) -> $void;
    $fn:"with_targets"(&mut self, $list<UpstreamTarget> targets, LbPolicy policy) -> $void;
    $fn:"with_retries"(&mut self, u32 max_retries, f64 retry_budget_ratio) -> $void;                                     # retry only idempotent methods, budget = 20 % of recent requests
    $fn:"with_websocket_passthrough"(&mut self, bool enabled) -> $void;                                                  # Upgrade: both directions pumped as raw bytes
}

$class: "ZeroCopySendfileHandler" {
    $fn:"serve_file"(str file_path, &HttpRequest req, bool enable_range_requests) -> $handle[Result[HttpResponse, BackendError]];   # ASYNC
    $fn:"serve_static_dir"(str url_prefix, str root_dir, u32 cache_max_age_secs) -> $fn(HttpRequest) -> HttpResponse;
}
```

- **Proxy semantics** (RFC 9110 7.6, 9112): hop-by-hop headers (`Connection` and every header it names, `Keep-Alive`, `Proxy-Authenticate`, `Proxy-Authorization`, `TE`, `Trailer`, `Transfer-Encoding`, `Upgrade`) are removed in both directions; `Via` appended; `X-Forwarded-For/Proto/Host` and `Forwarded` set from the transport peer unless `trusted_proxies` already vouched for an upstream value; `Max-Forwards` honoured on `TRACE`/`OPTIONS`; request bodies are streamed (never fully buffered unless a retry is configured, in which case up to `retry_buffer_bytes`, default 1 MiB, are kept). Health: passive (consecutive failures eject a target for an exponentially growing window) plus the active probe of `with_health_check`.
- **Load balancing**: `PowerOfTwoChoices` picks two random targets and takes the lower in-flight count (`O(1)`); `ConsistentHash` uses Maglev table size `65537` keyed by a request attribute so target churn remaps `~1/N` keys.
- **Static files**: strong `ETag` is a content hash only for files `<= 1 MiB` (computed once and cached against `mtime+size`), else weak (`W/"<size>-<mtime>"`); `Accept-Encoding` selects a precompressed sibling (`.zst`, `.br`, `.gz`) when present, `Vary: Accept-Encoding` is always added; fingerprinted names (`app.<hash>.js`) get `Cache-Control: public, max-age=31536000, immutable`; `Range` supports a single range natively and multipart/byteranges up to 16 ranges (more -> full `200`); symlinks are not followed unless `follow_symlinks` and the resolved target stays under `root_dir` (verified with `openat2(RESOLVE_BENEATH)` on Linux 5.6+, component-wise on other platforms).

**Edge cases**:
- `ZeroCopySendfileHandler::serve_file` canonicalizes `file_path` and rejects `..` path traversal outside `root_dir` with `403 Forbidden` (`ERR_BACKEND_PATH_TRAVERSAL`); supports `If-None-Match` (`ETag`) returning `304 Not Modified` and `Range: bytes=start-end` returning `206 Partial Content` (unsatisfiable -> `416`).
- `HttpServer::serve` runs `DiContainer::verify_acyclic()` and `verify_lifetimes()` before binding the socket, failing fast at startup on circular `Singleton`/`ScopedPerRequest` graphs or captive dependencies rather than panicking on the first request.
- `Middleware::csrf_double_submit` skips safe idempotent methods (`GET`, `HEAD`, `OPTIONS`, `TRACE`) and enforces constant-time comparison (`$std::crypto`) between cookie and header on `POST`/`PUT`/`PATCH`/`DELETE`; cookies are `__Host-` prefixed (`Secure; Path=/; no Domain`) by default.
- A handler that panics is isolated by `catch_panic` (`$recover` boundary): the `$routine` stack unwinds, the connection is answered with `500` and remains reusable; without the layer the connection is reset.
- Response streaming back-pressure: `BodyProducer::next()` is only polled when the peer's flow-control window (h2/h3) or socket send buffer has room; a slow reader holds at most `write_buffer_bytes` (default 256 KiB) per stream.
- `Content-Length` and `Transfer-Encoding` are never both emitted; `HEAD` responses carry the headers of the equivalent `GET` but no body; `204`/`304` carry no body or `Content-Length`.

---

# 7. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `HttpServer` | yes | no (builder) | Owns listener socket & TLS ctx | `O(1)` per accepted connection |
| `HttpRequest` / `HttpResponse` | yes | no | Owns header map & `body_bytes` | `O(1)` header/cookie lookup |
| `Middleware` | yes | yes (immutable config + atomics) | Shared across worker `$routine`s | `O(1)` per middleware layer |
| `DiContainer` | yes | yes (lock-free singleton cache) | Owns singleton instances | `O(1)` cached resolve; `O(V + E)` cycle check |
| `DiScope` | yes | no | Owns scoped instances (disposed in reverse order) | `O(S)` dispose (`S` scoped instances) |
| `ReverseProxyUpstream` | yes | yes (pooled HTTP/2 client) | Owns upstream connection pool | `O(1)` pool checkout; `O(1)` P2C pick |
| `AcmeClient` | yes | no (one order at a time) | Owns account key & order state | network-bound (5–30 RTTs per issuance) |
| `AdaptiveLimiter` | yes | yes (atomics + sampled estimator) | Shared | `O(1)` acquire/release |

---

# 8. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES (MIGRATION TABLES)

| Capability | C | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| HTTP/1.1–3 Server | `libmicrohttpd` / `nghttp2` | Boost.Beast | `uvicorn` / `hypercorn` | `hyper` / `axum` / `actix-web` | Netty / Jetty / `HttpServer` / Spring WebFlux | `HttpServer` |
| Middleware pipeline | nginx modules | Boost.Beast | ASGI / Starlette / Django middleware | `tower::Layer` / `axum::middleware::from_fn` | Servlet `Filter` / Spring `WebFilter` | `Middleware`, `Middleware::from_fn` |
| DI container | none | `Boost.DI` | `FastAPI Depends` / `dependency-injector` | `axum::State` / `shaku` | Spring IoC / Guice / CDI / Micronaut / Quarkus ArC | `DiContainer` |
| Lifespan / startup hooks | none | none | ASGI `lifespan`, Django `AppConfig.ready` | `axum::serve(...).with_graceful_shutdown` | Spring `SmartLifecycle`, `@PostConstruct` | `Lifespan` |
| Config profiles | `getenv` | none | Django settings modules, `pydantic-settings` | `config` / `figment` | Spring profiles / `@ConfigurationProperties` / MicroProfile Config | `AppConfig`, `load_config` |
| Static `sendfile` | `sendfile(2)` | `asio` + `sendfile` | `os.sendfile`, `whitenoise` | `tower_http::ServeDir` | `FileChannel.transferTo` | `ZeroCopySendfileHandler` |
| Reverse proxy / LB | nginx / HAProxy | Envoy (C++) | `httpx` + custom | `pingora`, `hyper-reverse-proxy` | Spring Cloud Gateway / Zuul | `ReverseProxyUpstream` |
| Request ID / tracing | none | OpenTelemetry C++ | `starlette-context`, OTel | `tower-http::request_id`, `tracing` | Micrometer Tracing | `request_id`, `trace_context` |
| Compression / decompression | `zlib` | none | `starlette GZipMiddleware` | `tower_http::compression` | Servlet filters, Spring `server.compression` | `compression`, `decompress_request` |
| CORS | none | none | `django-cors-headers`, Starlette | `tower_http::cors` | Spring `@CrossOrigin` | `cors` |
| Panic / exception boundary | `setjmp` | `try/catch` | ASGI `ServerErrorMiddleware` | `tower_http::catch_panic` | `@ControllerAdvice` | `catch_panic` |
| ACME / auto-TLS | `certbot` (external) | none | `certbot`, `acme` | `rustls-acme`, `instant-acme` | `acme4j`, Caddy-style (external) | `AcmeClient` |
| Adaptive concurrency limit | none | none | none | `tower::limit`, `concurrency-limit` | Netflix `concurrency-limits`, Resilience4j `Bulkhead` | `AdaptiveLimiter` |
| Health probes | none | none | `fastapi-health`, Django health-check | `axum-healthcheck` | Spring Actuator `/actuator/health` | `Middleware::health` |

---

# 9. PERFORMANCE & PLATFORM NOTES

- **Zero-Copy `sendfile` / `io_uring`**: On Linux, `ZeroCopySendfileHandler` uses `sendfile(2)` (or `SPLICE` / `io_uring` over TLS kTLS) to stream large static assets without copying file pages into userspace.
- **HTTP/3 QUIC**: Uses `$std::net::quic` UDP GSO/GRO batching on Linux and supports `0-RTT` resumption when `enable_0rtt_quic == true` (disable on non-idempotent routes to prevent replay).
- **Graceful Drain**: On `SIGTERM`, `HttpServer` transitions `backend_server_lifecycle_fsm` to `$state_srv_draining`, sends `GOAWAY` on HTTP/2 & HTTP/3, and waits up to `drain_timeout_ms` for in-flight requests.
- **Accept path**: `SO_REUSEPORT` per-core acceptors + `TCP_DEFER_ACCEPT` remove the accept-lock hot spot; one connection costs `~1.5 KiB` of routine state + buffers (`4 KiB` read buffer from the per-core slab, grown on demand to `max_header_bytes`).
- **Header map**: `HttpRequest.headers` uses a perfect-hash table of the 64 most common header names (no hashing of the name bytes) and a SipHash-1-3 fallback with a per-process random key (hash-flooding resistant).
- **Throughput targets** (reference hardware: 16-core x86-64, 25 GbE, kTLS): plaintext HTTP/1.1 keep-alive `> 1.2M req/s`, HTTP/2 `> 900k req/s`, TLS 1.3 `> 600k req/s`, HTTP/3 `> 350k req/s` for 128 B responses; p99 latency `< 1 ms` at 50 % load. Static files: line rate with `sendfile`/kTLS.
- **Memory tiers**: request arenas and header maps live in `$tier2_dram`; TLS session tickets and ACME private keys in pinned secret pages; response caches optionally in `$tier1_vram`-resident staging for GPU-rendered content; large uploads spill to `$tier5_storage` (see `MultipartLimits.spill_to_disk_over`).
- **Platform notes**: Windows uses IOCP + `TransmitFile`; macOS uses `kqueue` + `sendfile(2)` (no kTLS, no `SO_REUSEPORT` load balancing: a single acceptor fans out); `AF_UNIX` listeners need `unlink` hygiene (stale sockets are removed only with `reclaim_stale`).

---

# 10. TESTING & BENCHMARK GUIDANCE

- Test middleware chains, DI overrides (`DiContainer::override_for_test`), and route handlers without opening TCP sockets using `BackendTestClient` in [`std-backend-workers-library.md`](std-backend-workers-library.md).
- Mandatory test matrix: (1) DI cycle detection at startup, (2) `413` body-size enforcement, (3) `429` rate-limit + `Retry-After`, (4) `503` circuit-breaker open/half-open recovery, (5) `sendfile` path-traversal rejection & `206` Range responses, (6) `SIGTERM` graceful drain, (7) request-smuggling corpus (CL.TE, TE.CL, TE.TE, duplicate CL, header-colon whitespace) all rejected, (8) HTTP/2 rapid-reset and CONTINUATION-flood corpora, (9) CORS preflight matrix (credentials, wildcard, private-network), (10) captive-dependency detection, (11) ACME against a Pebble test CA (`HTTP-01`, `TLS-ALPN-01`, `DNS-01`, badNonce retry, rate-limit), (12) limiter convergence under synthetic RTT inflation, (13) `catch_panic` leaves the connection reusable.

```vetra
$test: "di_detects_cycle_and_captive_dependency" {
    $var: DiContainer di <- DiContainer::new();
    di.register<ServiceA>(DiLifetime::Singleton, ($fn(&DiContainer c) -> ServiceA { $ret ServiceA::new(c.resolve<ServiceB>().unwrap()); }));
    di.register<ServiceB>(DiLifetime::Singleton, ($fn(&DiContainer c) -> ServiceB { $ret ServiceB::new(c.resolve<ServiceA>().unwrap()); }));
    assert_eq(di.verify_acyclic().err().map(backend_error_http_status), Some(500u16));

    $var: DiContainer d2 <- DiContainer::new();
    d2.register<ReqCtx>(DiLifetime::ScopedPerRequest, ($fn(&DiContainer c) -> ReqCtx { $ret ReqCtx::new(); }));
    d2.register<Cache>(DiLifetime::Singleton, ($fn(&DiContainer c) -> Cache { $ret Cache::new(c.resolve<ReqCtx>().unwrap()); }));
    $match (d2.verify_lifetimes()) {
        Err(BackendError::ERR_BACKEND_DI_CAPTIVE_DEPENDENCY(_)) => {},
        other => { $panic("expected captive dependency, got {other}"); }
    }
}

$test: "request_smuggling_cl_te_rejected" {
    $var: BackendTestClient c <- BackendTestClient::new(test_server());
    $var: HttpResponse r <- c.raw_http11("POST / HTTP/1.1\r\nHost: t\r\nContent-Length: 4\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\n").await_blocking_in_test().unwrap();
    assert_eq(r.status_code, 400u16);
    assert(c.connection_closed());
}

$test: "adaptive_limiter_sheds_background_first" {
    $var: AdaptiveLimiter l <- AdaptiveLimiter::new(LimiterConfig { initial_limit: 10u, ..LimiterConfig::default() });
    $var: $list<LimiterPermit> held <- [];
    for (i in 0..6) { held.push(l.acquire(Priority::Normal).unwrap()); }
    assert(l.acquire(Priority::Background).is_err());       # background cut at 0.6 * limit
    assert(l.acquire(Priority::Critical).is_ok());
}

$bench: "middleware_chain_8_layers"(iterations: 100, warmup: 10) {
    $var: BackendTestClient c <- BackendTestClient::new(eight_layer_server());
    for (i in 0..100000) { black_box(c.get("/ping").await_blocking_in_test()); }
}
```

- Benchmark requests/sec, p50/p99 latency (µs), and tail memory footprint under `wrk`/`oha` across HTTP/1.1, HTTP/2, and HTTP/3.

---

# 11. EXPORT DECLARATIONS ($export)

This is the single authoritative `$export` block of the umbrella module (it merges the former Section 3 manifest and the addendum block):

```vetra
$export: {
    $enum: {
        HttpMethod, HttpVersion, HttpStatus, ClientAuth, CompressionAlg, DiLifetime, ForwardedMode,
        TrailingSlash, LbPolicy, AcmeChallenge, AcmeKeyType, Priority, BackendError
    };
    $struct: {
        TlsServerConfig, HttpRequest, HttpResponse, CorsPolicy, StaticOptions,
        Next, ListenerConfig, AppConfig, Http2FlowControlConfig, Http3Config, AcmeConfig,
        AcmeExternalAccount, LimiterConfig, ServerLimits, UpstreamTarget,
        $state_srv_booting, $state_srv_listening, $state_srv_degraded, $state_srv_draining,
        $state_srv_stopped, $state_srv_tls_acme_renewing, $state_srv_overload_shedding
    };
    $obj: {
        HttpServer, Middleware, DiContainer, Lifespan, AcmeClient, AdaptiveLimiter,
        ReverseProxyUpstream, ZeroCopySendfileHandler
    };
    $fn: { load_config, backend_error_message, backend_error_http_status, backend_error_to_problem };
    $stmac: { backend_server_lifecycle_fsm };
    $pl: { http_request_pipeline };
    $obj: {   # re-exported member namespaces (a second `$obj` list merges with the first)
        $std::backend::fullstack, $std::backend::api, $std::backend::orm, $std::backend::auth,
        $std::backend::admin, $std::backend::workers, $std::backend::desktop
    }
}
```
