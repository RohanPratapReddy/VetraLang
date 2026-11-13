# STANDARD API SERVER, FASTAPI EXTRACTORS, OPENAPI, GRAPHQL & gRPC LIBRARY ($std::backend::api)

- **NOTE**: This specification defines **`$std::backend::api`** (a member module of the [`std-backend`](std-backend-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.backend.api" get .`).
- **NOTE**: Provides Python FastAPI / Axum-class typed API engineering: declarative route decorators (`$@Get`, `$@Post`, `$@Put`, `$@Patch`, `$@Delete`, `$@WebSocket`), zero-boilerplate extractors (`Path<T>`, `Query<T>`, `Header<T>`, `Cookie<T>`, `JsonBody<T>`, `MultipartUpload`, `Depends<T>`), Pydantic-grade `$@Schema` validator emitting **RFC 9457 `ProblemDetails`**, automatic **OpenAPI 3.1 JSON/YAML + Swagger UI / ReDoc / Scalar** docs, radix router, `BackgroundTasks`, **GraphQL + `DataLoader` + Subscriptions**, **gRPC HTTP/2 + Reflection + gRPC-Web**, **WebSocket Rooms (`WsHub`)**, **Server-Sent Events (`SseStream`)**, and HMAC-signed **Webhook Dispatcher**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. TYPED EXTRACTORS, `$@Schema` VALIDATION & RFC 9457 `ProblemDetails` (`api::schema`)

```vetra
$struct: Path<T>       { T value; }
$struct: Query<T>      { T params; }
$struct: Header<T>     { T value; }
$struct: Cookie<T>     { string raw_value; }
$struct: JsonBody<T>   { T data; }
$struct: Depends<T>    { T instance; }

$struct: MultipartPart { string field_name; Option<string> filename; string content_type; $buf[u8] bytes; }
$struct: MultipartUpload { $list<MultipartPart> parts; u64 total_bytes; }

$struct: ValidationIssue {
    string json_pointer; # e.g., "/body/items/0/quantity"
    string constraint;   # "ge(1)", "email", "min_len(3)"
    string message;
}

# RFC 9457 Standardized HTTP Error Response
$struct: ProblemDetails {
    string type_uri;     # "https://errors.internal/validation"
    string title;
    u16 status;
    string detail;
    string instance;
    $list<ValidationIssue> errors;

    $fn:"unprocessable_entity"($list<ValidationIssue> issues) -> ProblemDetails;
    $fn:"to_http_response"($self_ref) -> HttpResponse; # application/problem+json
}
```

---

# 2. RADIX ROUTER, BACKGROUND TASKS & OPENAPI 3.1 GENERATOR (`api::rest`, `api::openapi`)

```vetra
$struct: OpenApiInfo {
    string title;
    string version;
    string description;
    $list<string> servers;
}

$class: "OpenApiBuilder" {
    $fn:"from_router"(OpenApiInfo info, &ApiRouter router) -> OpenApiBuilder;
    $fn:"add_bearer_jwt_security"(&mut $self, string scheme_name) -> void;
    $fn:"to_openapi_3_1_json"($self_ref) -> string;
    $fn:"to_openapi_3_1_yaml"($self_ref) -> string;
    $fn:"mount_swagger_ui"(&mut $router, string docs_path) -> void; # e.g., "/docs"
    $fn:"mount_redoc"(&mut $router, string redoc_path) -> void;     # e.g., "/redoc"
}

$class: "BackgroundTasks" {
    # Enqueues work that executes asynchronously immediately after HTTP response bytes flush
    $fn:"spawn"(&mut $self, string task_label, $fn() -> void work_fn) -> void;
}

$class: "ApiRouter" {
    $fn:"new"() -> ApiRouter;
    $fn:"nest"(string prefix, ApiRouter child) -> ApiRouter; # e.g., "/api/v1"
    $fn:"route"(HttpMethod method, string path, $fn(HttpRequest) -> HttpResponse handler) -> ApiRouter;
    $fn:"serve_static_dir"(string url_prefix, string local_dir, bool support_range_206) -> ApiRouter;
    $fn:"dispatch"($self_ref, HttpRequest req) -> HttpResponse;
}
```

---

# 3. GRAPHQL ENGINE & gRPC HTTP/2 SERVER (`api::graphql`, `api::grpc`)

## 1. GraphQL Query/Mutation/Subscription & `DataLoader` Batching

```vetra
$struct: GraphQlRequest {
    string query;
    Option<string> operation_name;
    Option<string> variables_json;
}

$struct: GraphQlBudget {
    u16 max_depth;       # Guards against deeply nested DoS queries
    u32 max_complexity;
    bool introspection_enabled;
}

$class: "DataLoader<K, V>" {
    $fn:"new"($fn($list<K> keys) -> $map<K, V> batch_fn) -> DataLoader<K, V>;
    $fn:"load"(&mut $self, K key) -> Option<V>; # Coalesces per-request keys into single IN(...) query
}

$class: "GraphQlEngine" {
    $fn:"from_sdl"(string schema_graphql, GraphQlBudget budget) -> Result[GraphQlEngine, $list<Diagnostic>];
    $fn:"execute"(&self_ref, GraphQlRequest req) -> HttpResponse;
    $fn:"mount_subscription_ws"(&mut $self, &mut ApiRouter router, string ws_path) -> void; # graphql-transport-ws
}
```

## 2. gRPC HTTP/2 Streaming & Reflection

```vetra
@error_band("E13460..E13479", discr: "external")
$enum: GrpcStatusCode { Ok <- 0, Cancelled <- 1, InvalidArgument <- 3, NotFound <- 5, PermissionDenied <- 7, Unauthenticated <- 16 }

$enum: GrpcMethodMode { Unary, ServerStreaming, ClientStreaming, BidiStreaming }

$class: "GrpcRouter" {
    $fn:"new"(bool enable_reflection, bool enable_grpc_web) -> GrpcRouter;
    $fn:"register_service"(&mut $self, string proto_service_fqn, GrpcMethodMode mode, $fn($buf[u8]) -> Result[$buf[u8], GrpcStatusCode] handler) -> void;
    $fn:"mount_health_service"(&mut $self) -> void; # grpc.health.v1.Health
}
```

---

# 4. WEBSOCKETS (`WsHub`), SSE (`SseStream`) & HMAC WEBHOOKS (`api::realtime`)

```vetra
$class: "WsHub" {
    $fn:"new"() -> WsHub;
    $fn:"join_room"(&mut $self, u64 conn_id, string room_name) -> void;
    $fn:"leave_room"(&mut $self, u64 conn_id, string room_name) -> void;
    $fn:"broadcast_room"(&$self, string room_name, string text_or_json) -> u32;
}

$class: "SseStream" {
    $fn:"new"(Option<string> last_event_id) -> SseStream;
    $fn:"send_event"(&mut $self, string event_id, string event_type, string data_json) -> Result[void, string];
}

$class: "WebhookDispatcher" {
    $fn:"sign_hmac_sha256"(string secret, u64 timestamp_unix, &$buf[u8] body) -> string;
    $fn:"verify_incoming"(string secret, string header_sig, u64 timestamp_unix, &$buf[u8] body, u64 max_skew_secs) -> bool;
    $fn:"deliver_with_retry"(string target_url, string idempotency_key, string payload_json, u8 max_attempts) -> Result[u16, string];
}

$test: "api_openapi_and_hmac_webhook_smoke" {
    $var: ApiRouter r <- ApiRouter::new().route(HttpMethod::GET, "/ping", |req| { HttpResponse::text("pong") });
    $var: OpenApiBuilder spec <- OpenApiBuilder::from_router(OpenApiInfo { title: "Demo", version: "1.0.0", .. }, &r);
    assert_true(spec.to_openapi_3_1_json().contains("/ping"));

    $var: string sig <- WebhookDispatcher::sign_hmac_sha256("sec", 1700000000u64, b"{\"ok\":true}");
    assert_true(WebhookDispatcher::verify_incoming("sec", sig, 1700000000u64, b"{\"ok\":true}", 300u64));
}
```

---

# 5. API REQUEST EXTRACTION & VALIDATION STATE MACHINE (`$stmac`) & `$export` MANIFEST

```vetra
$struct: $state_api_route_matching {
    HttpMethod method;
    string raw_path;
}

$struct: $state_api_extractor_validating {
    u32 validated_fields;
    u64 body_bytes_parsed;
}

$struct: $state_api_depends_resolving {
    u32 di_dependencies_resolved;
    bool auth_guard_passed;
}

$struct: $state_api_handler_executing {
    string handler_symbol;
    u64 start_timestamp_ns;
}

$struct: $state_api_response_serializing {
    u16 status_code;
    u32 background_tasks_queued;
}

$struct: $state_api_problem_422_rejected {
    ProblemDetails rfc9457_problem;
}

$stmac: ($name <- "ApiRequestPipelineStateMachine"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_api_route_matching,
        $struct:$state_api_extractor_validating,
        $struct:$state_api_depends_resolving,
        $struct:$state_api_handler_executing,
        $struct:$state_api_response_serializing,
        $struct:$state_api_problem_422_rejected
    ];
    $init: $struct:$state_api_route_matching;
    $transition: (from: $state_api_route_matching,       to: $state_api_extractor_validating, on: radix_route_matched);
    $transition: (from: $state_api_extractor_validating, to: $state_api_problem_422_rejected, on: schema_constraint_failed);
    $transition: (from: $state_api_extractor_validating, to: $state_api_depends_resolving,    on: payload_valid);
    $transition: (from: $state_api_depends_resolving,    to: $state_api_handler_executing,    on: di_graph_injected);
    $transition: (from: $state_api_handler_executing,    to: $state_api_response_serializing, on: handler_returned_ok);
}

$export: {
    Path, Query, Header, Cookie, JsonBody, Depends,
    MultipartPart, MultipartUpload, ValidationIssue, ProblemDetails,
    OpenApiInfo, OpenApiBuilder, BackgroundTasks, ApiRouter,
    GraphQlRequest, GraphQlBudget, DataLoader, GraphQlEngine,
    GrpcStatusCode, GrpcMethodMode, GrpcRouter, WsHub, SseStream,
    WebhookDispatcher, ApiRequestPipelineStateMachine,
    $state_api_route_matching, $state_api_extractor_validating,
    $state_api_depends_resolving, $state_api_handler_executing,
    $state_api_response_serializing, $state_api_problem_422_rejected
};
```

---

# 6. TYPED ERROR MODEL, OPENAPI SCHEMA EXTENSIONS & EDGE CASES (`$std::backend::api`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ApiError` -> `@error_band("E10410..E10429")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10410..E10429")
$enum: ApiError {
    ErrValidationFailed(ProblemDetails), # HTTP 422 RFC 9457
    ErrUnsupportedMediaType,             # HTTP 415 (non-JSON/multipart)
    ErrPayloadTooLarge,                  # HTTP 413
    ErrGraphQlDepthExceeded(u16),        # Query exceeded GraphQlBudget.max_depth
    ErrGraphQlComplexityExceeded(u32),   # Query exceeded GraphQlBudget.max_complexity
    ErrGrpcStatus(GrpcStatusCode, string),
    ErrWebhookSignatureInvalid,
    ErrWebhookReplayTimestampSkew,       # Timestamp outside max_skew_secs
    ErrRouteNotFound                     # HTTP 404
}

$class: "OpenApiBuilderExt" {
    $fn:"add_api_key_header"(&mut OpenApiBuilder self, string scheme_name, string header_name) -> void;
    $fn:"add_oauth2_pkce"(&mut OpenApiBuilder self, string scheme_name, string auth_url, string token_url) -> void;
    $fn:"mount_scalar_ui"(&mut ApiRouter router, string scalar_path) -> void;
}

$fn:"api_error_to_problem"(ApiError err) -> ProblemDetails;
```

**Edge cases**:
- `JsonBody<T>` requires `Content-Type: application/json` (or `+json` suffix); missing/mismatched `Content-Type` returns `415 Unsupported Media Type` before parsing.
- `DataLoader<K, V>.load(key)` coalesces keys within a single GraphQL execution tick and preserves 1-to-1 ordering; missing keys from `batch_fn` resolve to `None` rather than failing the entire batch.
- `WebhookDispatcher.verify_incoming` checks `abs(now - timestamp_unix) <= max_skew_secs` *before* verifying HMAC-SHA256 in constant time, preventing replay attacks.
- `SseStream` sets `Cache-Control: no-cache` and `Content-Type: text/event-stream` and honours `Last-Event-ID` on reconnect.

---

# 7. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `ApiRouter` | yes | yes (immutable radix trie post-build) | Owns route tree | `O(L)` path match (`L` = URL length) |
| `OpenApiBuilder` | yes | no | Owns OpenAPI AST | `O(R)` where `R` = registered routes |
| `DataLoader<K, V>` | yes | no (per-request batcher) | Owns per-request memo map | `O(1)` amortized per `load()` |
| `GraphQlEngine` | yes | yes (immutable parsed SDL) | Owns executable schema | `O(Q)` query AST walk |
| `GrpcRouter` | yes | yes | Owns service dispatch map | `O(1)` method lookup |
| `WsHub` | yes | yes (sharded RwLock room map) | Owns active room memberships | `O(M)` broadcast (`M` = room members) |

---

# 8. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Typed extractors + OpenAPI | `oatpp` / `drogon` | `FastAPI` + `Pydantic` | `axum` + `utoipa` | Spring Boot + SpringDoc | `ApiRouter`, `$@Schema`, `OpenApiBuilder` |
| RFC 9457 ProblemDetails | custom | `fastapi-problem` | `problem_details` | `ProblemDetail` (Spring 6) | `ProblemDetails` |
| GraphQL + DataLoader | `cppgraphqlgen` | `Strawberry` / `Ariadne` | `async-graphql` | `graphql-java` | `GraphQlEngine`, `DataLoader<K, V>` |
| gRPC HTTP/2 | `grpc` C++ | `grpcio` | `tonic` | `grpc-java` | `GrpcRouter` |

---

# 9. PERFORMANCE & PLATFORM NOTES

- **Radix Router**: `ApiRouter` compiles static and `:param` routes into a compressed radix trie with zero heap allocations on route match.
- **gRPC & HTTP/2**: `GrpcRouter` streams length-prefixed 5-byte Protobuf frames directly over `HttpServer` HTTP/2 `DATA` frames with optional `application/grpc-web` base64 translation for browsers.

---

# 10. TESTING & BENCHMARK GUIDANCE

- Validate generated OpenAPI 3.1 JSON against the OpenAPI 3.1 JSON Schema in CI; assert every `$@Schema` constraint (`min_len`, `ge`, `regex`) produces a `422` `ProblemDetails` with accurate `json_pointer`.
- Test `DataLoader` N+1 batching by asserting `batch_fn` is called exactly once for 50 nested GraphQL items.
- Benchmark `ApiRouter.dispatch` throughput (req/s) and `GraphQlEngine.execute` p99 latency under `BackendTestClient`.

---

# 11. PRACTICAL EXAMPLE: TYPED REST + OPENAPI + BACKGROUND TASK

```vetra
at $env:$path::$default <- "std.backend.api" get {
    "ApiRouter", "OpenApiBuilder", "OpenApiInfo", "BackgroundTasks", "ProblemDetails"
}

$fn:"mount_orders_api"() -> ApiRouter {
    $var: ApiRouter api <- ApiRouter::new()
        .route(HttpMethod::POST, "/orders", ($fn(HttpRequest req) -> HttpResponse {
            $var: BackgroundTasks bg <- BackgroundTasks();
            bg.spawn("send_receipt_email", ($fn() -> void { }));
            ret HttpResponse::status(202, "{\"queued\":true}");
        }));
    $var: OpenApiBuilder spec <- OpenApiBuilder::from_router(
        OpenApiInfo(title: "Orders", version: "1.0.0", description: "Order API", servers: ["/"]),
        &api
    );
    spec.mount_swagger_ui(&mut api, "/docs");
    $ret api;
}
```

---

# 12. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { ApiError };
    $obj: { OpenApiBuilderExt };
    $fn: { api_error_to_problem }
}
```
