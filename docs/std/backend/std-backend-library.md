# STANDARD BACKEND, FULL-STACK, API, ORM & DESKTOP FRAMEWORKS PACKAGE ($std::backend / pkg: std-backend)

- **NOTE**: This specification defines the **`std-backend` (`$std::backend`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.backend" get .` or `$import: $std::backend;`).
- **NOTE**: **`std-backend`** is structured as a modular **6-file Standard Library Package Collection** delivering complete web application servers, React/Next.js-style RSC/SSR meta-framework tooling, FastAPI-style typed OpenAPI/GraphQL/gRPC/WebSocket routers, Django-style ORM/Migrations/Auth/Auto-Admin, Celery/Temporal-style durable background workers/cache/OTel, and Tauri/Electron-class Desktop Application Backend bridges.
- **NOTE**: Integrates seamlessly with [`$std::net`](../net/std-net-library.md), [`$std::http`](../net/std-http-client-library.md) (`Requests`/`HTTPX`/`urllib3`/`curl_cffi` client & `ASGITransport`/`WSGITransport` testing), [`$std::browser`](../net/std-browser-scraping-library.md) (`Playwright`/`Selenium` E2E verification), [`$std::db`](../db/std-db-library.md) (`Psycopg2/3`, `asyncpg`, `PyMySQL`, `mysqlclient`, `oracledb`, `pyodbc`), [`$std::sqlalchemy`](../db/std-db-sqlalchemy-library.md), [`$std::orm`](../db/std-db-orm-library.md) (`Peewee`/`Tortoise`/`Pony`/`SQLObject`), [`$std::nosql`](../db/std-db-nosql-library.md) (`PyMongo`/`MongoEngine`/`Redis`/`Cassandra`/`Neo4j`), [`$std::devtools::webui`](../devtools/std-devtools-webui-library.md), [`$std::devtools::gui`](../devtools/std-devtools-gui-library.md), [`$std::daemon`](../systems/std-daemon-library.md), [`$std::crypto`](../crypto/std-crypto-library.md) (7-file TLS 1.3, AEAD, JWT/EdDSA/ES256, Argon2id, PQ KEMs), [`$std::$file::json`](../file/std-file-json-jsonl-library.md), and [`$std::$file::binaryfmt`](../file/std-file-sqlite-hdf5-binary-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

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

## 1. Package File Collection Layout (`std-backend`)

| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-backend-library.md`](std-backend-library.md) | Umbrella (`$std::backend`), `http`, `middleware`, `di` | `$pkg: "std-backend"`, HTTP/1.1–3 + TLS 1.3 ALPN/SNI, composable `Middleware` stack (CORS/CSRF/CSP/Compression/RateLimit/CircuitBreaker), `DiContainer` (`Singleton`/`Scoped`/`Transient`), `$stmac: backend_server_lifecycle_fsm`, `$export`, 4 full-stack worked examples |
| **2** | [`std-backend-fullstack-library.md`](std-backend-fullstack-library.md) | `fullstack` | Next.js/React-class App & Pages File-System Router (`[slug]`, `[...catchAll]`, `(groups)`, `@slots`, `(.)intercept`), **React Server Components (`RSC` Flight Stream)**, **`$@ServerAction`** signed RPC boundary, `SSG` / `ISR` (`revalidate_tag`/`path`) / **Partial Prerendering (`PPR`)** / Streaming SSR, Edge Middleware, `cookies()`/`headers()`/`draft_mode()` |
| **3** | [`std-backend-api-library.md`](std-backend-api-library.md) | `api` | FastAPI-class `$@Get`/`$@Post`/`$@WebSocket`, `Path`/`Query`/`Header`/`JsonBody`/`Multipart`/`Depends` extractors, Pydantic-style `$@Schema` validator -> RFC 9457 `ProblemDetails`, zero-config **OpenAPI 3.1 + Swagger/ReDoc**, Radix Router, `BackgroundTasks`, GraphQL + `DataLoader` + WS Subscriptions, gRPC HTTP/2 + Reflection, `WsHub`, `SseStream`, HMAC Webhooks |
| **4** | [`std-backend-orm-auth-library.md`](std-backend-orm-auth-library.md) | `orm`, `auth`, `admin` | Django-class `$@Model` ORM (`PostgreSQL`/`MySQL`/`SQLite`), Async `QuerySet<M>` (`select_related`, `prefetch_related`, `annotate`, `F`, `Q`, keyset pagination, `SAVEPOINT`), AST `makemigrations`/`MigrationStep`, `Argon2id`/`JWT`/`OAuth2`/`OIDC` PKCE/Passkeys/Sessions/TOTP/**RBAC+ABAC**, `$@AdminModel` CRUD + Audit Log |
| **5** | [`std-backend-workers-library.md`](std-backend-workers-library.md) | `workers` | Celery/Temporal-style Durable `TaskQueue` (`DLQ`, backoff, `chain`/`group`/`chord` DAGs), `$stmac: workflow_execution_fsm`, Distributed-Lock Cron, Transactional Outbox/CDC, `SingleflightCache` + Bloom, BM25 Full-Text Search, Email Templates, Zero-Socket `BackendTestClient`, OpenTelemetry/Prometheus/K8s Probes |
| **6** | [`std-backend-desktop-library.md`](std-backend-desktop-library.md) | `desktop` | Tauri/Electron-class `$@DesktopCommand` Typed Webview <-> Native IPC Bridge, Scoped Capability ACL (`fs:scope`, `net:allowlist`), AppDirs + SQLite/SQLCipher + OS `KeychainVault`, CRDT Offline-First Sync, Managed Sidecars, Single-Instance + Deep-Link (`myapp://`) Router, Signed Ed25519 Auto-Updater (`desktop_updater_fsm`), Offload Workers |

## 2. Declarative `$pkg` Manifest & Prelude Registration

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
        "std-process":        "$default",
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

## 1. Unified HTTP/1.1, HTTP/2, HTTP/3 (`QUIC`) Request/Response & TLS Engine

```vetra
$enum: HttpMethod  { GET, POST, PUT, PATCH, DELETE, HEAD, OPTIONS, TRACE, CONNECT }
$enum: HttpVersion { Http11, Http2, Http3Quic }

$struct: TlsServerConfig {
    string cert_pem_path;
    string key_pem_path;
    $list<string> alpn_protocols; # ["h3", "h2", "http/1.1"]
    bool enable_0rtt_quic;
    bool enable_hot_cert_reload;
    Option<SSLContext> ssl_context;       # Python stdlib `ssl.SSLContext` bridge ($std::ssl)
    Option<OpenSslContext> openssl_ctx;   # `pyOpenSSL` SNI/OCSP/ALPN callback bridge ($std::openssl)
}

$struct: HttpRequest {
    HttpMethod method;
    HttpVersion version;
    string path;
    string raw_query;
    $map<string, string> headers;
    $map<string, string> path_params;
    $buf[u8] body_bytes;
    string trace_id;
    Option<string> client_ip;

    $fn:"header"($self_ref, string name) -> Option<string>;
    $fn:"cookie"($self_ref, string name) -> Option<string>;
    $fn:"json<T>"($self_ref) -> Result<T, string>;
}

$struct: HttpResponse {
    u16 status_code;
    $map<string, string> headers;
    $buf[u8] body;

    $fn:"ok_json<T>"(T &payload) -> HttpResponse;
    $fn:"html"(string markup) -> HttpResponse;
    $fn:"text"(string plain) -> HttpResponse;
    $fn:"status"(u16 code, string body_str) -> HttpResponse;
    $fn:"redirect"(string location, u16 code) -> HttpResponse;
    $fn:"set_cookie"(&mut $self, string name, string val, bool http_only, bool secure, string same_site) -> void;
}

$class: "HttpServer" {
    $fn:"bind"(string addr_port) -> HttpServer;
    $fn:"with_tls"($self, TlsServerConfig tls) -> HttpServer;
    $fn:"with_http3_quic"($self, bool enabled) -> HttpServer;
    $fn:"layer"($self, Middleware mw) -> HttpServer;
    $fn:"with_graceful_shutdown"($self, u64 drain_timeout_ms) -> HttpServer;
    $fn:"serve"($self, $fn(HttpRequest) -> HttpResponse root_handler) -> Result<void, string>;
}
```

## 2. Composable Middleware Stack & Dependency Injection (`DiContainer`)

```vetra
$enum: CompressionAlg { Zstd, Brotli, Gzip }
$enum: DiLifetime     { Singleton, ScopedPerRequest, Transient }

$struct: CorsPolicy {
    $list<string> allow_origins;
    $list<HttpMethod> allow_methods;
    $list<string> allow_headers;
    bool allow_credentials;
    u32 max_age_secs;
}

$class: "Middleware" {
    $fn:"cors"(CorsPolicy policy) -> Middleware;
    $fn:"csrf_double_submit"(string cookie_name, string header_name) -> Middleware;
    $fn:"security_headers"(string csp_policy, bool hsts_preload) -> Middleware;
    $fn:"compression"($list<CompressionAlg> priority_order, u32 min_bytes) -> Middleware;
    $fn:"rate_limit_token_bucket"(u32 max_tokens, float64 refill_per_sec) -> Middleware;
    $fn:"circuit_breaker"(u32 failure_threshold, u64 open_window_ms) -> Middleware;
    $fn:"request_timeout"(u64 timeout_ms) -> Middleware;
    $fn:"otel_access_log"(bool log_headers) -> Middleware;
}

$class: "DiContainer" {
    $fn:"new"() -> DiContainer;
    $fn:"register<T>"(&mut $self, DiLifetime lifetime, $fn(&DiContainer) -> T factory) -> void;
    $fn:"override_for_test<T>"(&mut $self, T mock_instance) -> void;
    $fn:"resolve<T>"($self_ref) -> Result<T, string>;
    $fn:"verify_acyclic"($self_ref) -> Result<void, string>;
}
```

---

# 3. SERVER LIFECYCLE STATE MACHINE (`$stmac`) & UNIFIED `$export`

- **CRITICAL INVARIANT**: Every individual state inside `$stmac` MUST strictly be declared as an individual `$struct: $state_*`.

```vetra
$struct: $state_srv_booting    { u32 di_providers_verified; bool migrations_checked; }
$struct: $state_srv_listening  { string bind_addr; u64 active_conns; bool http3_enabled; }
$struct: $state_srv_degraded   { string circuit_name; float64 error_rate_pct; }
$struct: $state_srv_draining   { u64 inflight_requests; u64 deadline_remaining_ms; }
$struct: $state_srv_stopped    { i32 exit_code; u64 total_requests_served; }

$stmac: ($name <- "backend_server_lifecycle_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_srv_booting, $struct:$state_srv_listening,
        $struct:$state_srv_degraded, $struct:$state_srv_draining,
        $struct:$state_srv_stopped
    ];
    $init: $struct:$state_srv_booting;
    $transition: (from: $state_srv_booting,   to: $state_srv_listening, on: ready, if: $state_srv_booting.migrations_checked === true);
    $transition: (from: $state_srv_listening, to: $state_srv_degraded,  on: circuit_tripped);
    $transition: (from: $state_srv_degraded,  to: $state_srv_listening, on: recovered, if: $state_srv_degraded.error_rate_pct < 1.0);
    $transition: (from: $state_srv_listening, to: $state_srv_draining,  on: sigterm_or_shutdown);
    $transition: (from: $state_srv_degraded,  to: $state_srv_draining,  on: sigterm_or_shutdown);
    $transition: (from: $state_srv_draining,  to: $state_srv_stopped,   on: drained, if: $state_srv_draining.inflight_requests === 0u);
    $transition: (from: $state_srv_draining,  to: $state_srv_stopped,   on: drain_timeout);
}

$export: {
    HttpMethod, HttpVersion, TlsServerConfig, HttpRequest,
    HttpResponse, HttpServer, CompressionAlg, DiLifetime,
    CorsPolicy, Middleware, DiContainer, backend_server_lifecycle_fsm,
    $std::backend::fullstack, $std::backend::api, $std::backend::orm, $std::backend::auth,
    $std::backend::admin, $std::backend::workers, $std::backend::desktop, Http2FlowControlConfig,
    ReverseProxyUpstream, ZeroCopySendfileHandler, $state_srv_tls_acme_renewing, $state_srv_overload_shedding
};
```

---

# 4. PACKAGE-WIDE END-TO-END WORKED EXAMPLES

## 1. Example 1 — Next.js-Style App Router + Server Action + On-Demand ISR Revalidation
```vetra
at $env:$path::$default <- "std.backend.fullstack" get .

$@ServerAction
$fn:"publish_article"(string slug, string markdown_body) -> Result<void, string> {
    save_article_to_db(slug, markdown_body)?;
    RevalidateTag::purge("articles-list");
    RevalidateTag::purge_path(format("/blog/{}", slug));
    ret Ok(());
}
```

## 2. Example 2 — FastAPI-Style Typed Extractor + Schema Validation + OpenAPI 3.1
```vetra
at $env:$path::$default <- "std.backend.api" get .

$@Schema
$struct: CreateOrderReq {
    $@Field(min_len <- 3, max_len <- 40) string sku;
    $@Field(ge <- 1, le <- 1000) u32 quantity;
}

$@Post(path <- "/orders", status <- 201, tags <- ["Orders"])
$fn:"create_order"(JsonBody<CreateOrderReq> payload, Depends<OrderService> svc) -> Result<HttpResponse, ProblemDetails> {
    ret Ok(HttpResponse::ok_json(&svc.place_order(&payload.data)?));
}
```

## 3. Example 3 — Django-Style Async ORM `select_related` Query + Migration + RBAC
```vetra
at $env:$path::$default <- "std.backend.orm" get .

$@Model(table <- "invoices")
$struct: Invoice {
    $@PrimaryKey u64 id;
    $@ForeignKey(target <- "Account", on_delete <- CASCADE) u64 account_id;
    i64 amount_cents;
    string status;
}

$var: $list<Invoice> overdue <- Invoice::objects()
    .filter(Q::eq("status", "OVERDUE") & Q::gt("amount_cents", 0))
    .select_related(["account"])
    .order_by("-id")
    .limit(50u)
    .fetch_all()?;
```

## 4. Example 4 — Desktop Tauri-Style Scoped `$@DesktopCommand` + Encrypted SQLite + Keyring
```vetra
at $env:$path::$default <- "std.backend.desktop" get .

$@DesktopCommand(capability <- "vault:read")
$fn:"unlock_workspace_secret"(string key_name, KeychainVault &vault) -> Result<string, string> {
    ret vault.get_secret("com.registrar.studio", key_name);
}
```

---

# 5. ACME AUTOMATIC TLS RENEWAL, ADAPTIVE LOAD SHEDDING & ZERO-COPY `sendfile` PIPELINE (`$std::backend::http`)

## 1. Automated RFC 8555 ACME TLS Provisioning & Little's Law Adaptive Concurrency Limiters
- **Zero-Downtime ACME TLS-ALPN-01 / HTTP-01 (`$state_srv_tls_acme_renewing`)**: Automatically negotiates and hot-swaps X.509/Ed25519 certificates in `$tier0_cache` without dropping active HTTP/2 or HTTP/3 QUIC streams.
- **Gradient2 / Little's Law Adaptive Load Shedding (`$state_srv_overload_shedding`)**: Monitors smoothed RTT queuing delay $L = \lambda W$ and sheds excess low-priority requests with `503 Service Unavailable` + `Retry-After` before thread/routine queues saturate.

```vetra
$struct: Http2FlowControlConfig {
    u32 initial_stream_window_bytes <- 1048576u;
    u32 initial_conn_window_bytes   <- 16777216u;
    u32 max_concurrent_streams      <- 256u;
    bool enable_adaptive_window     <- true;
}

$struct: $state_srv_tls_acme_renewing {
    string domain_san;
    u64 cert_expiry_unix;
    bool alpn01_challenge_active;
}

$struct: $state_srv_overload_shedding {
    float64 ewma_latency_ms;
    u32 concurrency_limit;
    u64 shed_requests_total;
}

$@Hod: "vmem_tier"($tier2_ram)
$fn: "execute_http_middleware_pipeline"(HttpRequest req, $fn(HttpRequest) -> HttpResponse handler) -> HttpResponse {
    $pl: (serial, SISE) {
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
